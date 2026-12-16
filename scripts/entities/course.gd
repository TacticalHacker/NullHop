class_name Course
extends Node2D
## Builds the playable course from CourseLayout and runs attempts.
##
## Floor top is at y = 0 and the course runs along +x from x = 0. Placeholder rectangles stand in
## for art. Failing (hazard or fall) restarts the scene after a short delay; no checkpoints yet.
## Physics layers: 1 = world, 2 = player, 3 = hazards, 4 = end zone.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const HAZARD_SCENE: PackedScene = preload("res://scenes/hazards/hazard.tscn")
const END_ZONE_SCENE: PackedScene = preload("res://scenes/levels/end_zone.tscn")

## Seconds before the course restarts after a failure (SC-008: under 1 s).
const RESTART_DELAY: float = 0.6
## Seconds the "course complete" message stays up before restarting.
const COMPLETE_DELAY: float = 2.0
## How far below the floor the character may fall before the attempt ends.
const FALL_LIMIT_PX: float = 240.0
const FLOOR_THICKNESS_PX: float = 54.0
const START_OFFSET_TILES: int = 2
## Engine metadata key that keeps the attempt count across scene reloads.
const ATTEMPTS_META: StringName = &"nullhop_attempts"

const _BACKGROUND_COLOR: Color = Color(0.26, 0.63, 1.0, 1.0)

# World art (see tools/make_world_art.py). Floors are floating islands: grass, dirt, rocky underside.
const _GRASS_TOP: Texture2D = preload("res://assets/sprites/world/grass_top.png")
const _DIRT: Texture2D = preload("res://assets/sprites/world/dirt.png")
const _ROCK_BOTTOM: Texture2D = preload("res://assets/sprites/world/rock_bottom.png")
const _SPIKES: Texture2D = preload("res://assets/sprites/world/spikes.png")
const _BARRIER: Texture2D = preload("res://assets/sprites/world/barrier.png")
## Spikes only hurt where they look sharp: shrink the touchable area (px per side, top).
const _SPIKE_HITBOX_INSET: Vector2 = Vector2(2.0, 1.5)

## Tuning values. Leave empty to use the defaults in MovementSettings.
@export var settings: MovementSettings

var _layout: CourseLayout
var _attempt: AttemptRules = AttemptRules.new()
var _player: Player
var _message: Label


func _ready() -> void:
	if settings == null:
		settings = MovementSettings.new()
	_layout = CourseLayout.default_course()
	for problem in settings.validate() + CourseValidator.validate(_layout, settings):
		push_error("Course problem: %s" % problem)

	RenderingServer.set_default_clear_color(_BACKGROUND_COLOR)
	add_child(Backdrop.new())
	_build_floors()
	_build_obstacles()
	_build_walls()
	_spawn_player()
	_build_hud()

	EventBus.attempt_failed.connect(_on_attempt_failed)
	EventBus.attempt_completed.connect(_on_attempt_completed)


func _physics_process(_delta: float) -> void:
	if _attempt.is_over() or _player == null:
		return
	if AttemptRules.is_out_of_bounds(_player.global_position.y, FALL_LIMIT_PX):
		EventBus.attempt_failed.emit(&"fell")


func _on_attempt_failed(_reason: StringName) -> void:
	if not _attempt.fail():
		return
	_player.defeat()
	await get_tree().create_timer(RESTART_DELAY).timeout
	get_tree().reload_current_scene()


func _on_attempt_completed() -> void:
	if not _attempt.complete():
		return
	_player.celebrate()
	_message.text = "COURSE COMPLETE!"
	await get_tree().create_timer(COMPLETE_DELAY).timeout
	get_tree().reload_current_scene()


## One solid floor per run of floor-bearing segments, so there are no seams to catch on.
func _build_floors() -> void:
	var tile: int = settings.tile_size
	var run_start: int = -1
	var x: int = 0
	for i in _layout.size():
		var has_floor: bool = _layout.kind_at(i) != CourseLayout.Kind.GAP
		if has_floor and run_start < 0:
			run_start = x
		if not has_floor and run_start >= 0:
			_add_floor(run_start * tile, x * tile)
			run_start = -1
		x += _layout.tiles_at(i)
	if run_start >= 0:
		_add_floor(run_start * tile, x * tile)


func _add_floor(from_x: int, to_x: int) -> void:
	var width: float = float(to_x - from_x)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(float(from_x) + width * 0.5, FLOOR_THICKNESS_PX * 0.5)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, FLOOR_THICKNESS_PX)
	collision.shape = shape
	body.add_child(collision)
	# Three tile rows stacked: grass top, dirt, rocky underside.
	var rows: Array[Texture2D] = [_GRASS_TOP, _DIRT, _ROCK_BOTTOM]
	for i in rows.size():
		var row := TextureRect.new()
		row.texture = rows[i]
		row.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		row.stretch_mode = TextureRect.STRETCH_TILE
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.size = Vector2(width, float(rows[i].get_height()))
		row.position = Vector2(-width * 0.5, -FLOOR_THICKNESS_PX * 0.5 + float(i * rows[0].get_height()))
		body.add_child(row)
	add_child(body)


func _build_obstacles() -> void:
	var tile: int = settings.tile_size
	var x: int = 0
	for i in _layout.size():
		var width: float = float(_layout.tiles_at(i) * tile)
		var centre_x: float = float(x * tile) + width * 0.5
		match _layout.kind_at(i):
			CourseLayout.Kind.SPIKES:
				var height: float = CourseLayout.SPIKE_HEIGHT_PX
				_add_hazard(Vector2(centre_x, -height * 0.5), Vector2(width, height), _SPIKES, _SPIKE_HITBOX_INSET)
			CourseLayout.Kind.OVERHEAD:
				var thickness: float = CourseLayout.OVERHEAD_THICKNESS_PX
				var centre_y: float = -(CourseLayout.OVERHEAD_CLEARANCE_PX + thickness * 0.5)
				_add_hazard(Vector2(centre_x, centre_y), Vector2(width, thickness), _BARRIER, Vector2.ZERO)
		x += _layout.tiles_at(i)

	# The end zone sits two tiles into the final floor segment.
	var last: int = _layout.size() - 1
	var end_x: float = float((_layout.total_tiles() - _layout.tiles_at(last) + START_OFFSET_TILES) * tile)
	var end_zone: EndZone = END_ZONE_SCENE.instantiate()
	end_zone.position = Vector2(end_x, -end_zone.size.y * 0.5)
	add_child(end_zone)


func _add_hazard(centre: Vector2, size: Vector2, texture: Texture2D, inset: Vector2) -> void:
	var hazard: Hazard = HAZARD_SCENE.instantiate()
	hazard.size = size
	hazard.texture = texture
	hazard.hitbox_inset = inset
	hazard.position = centre
	add_child(hazard)


## Invisible walls so the character cannot leave either end of the course.
func _build_walls() -> void:
	var length: float = float(_layout.total_tiles() * settings.tile_size)
	for x in [-10.0, length + 10.0]:
		var wall := StaticBody2D.new()
		wall.collision_layer = 1
		wall.collision_mask = 0
		wall.position = Vector2(x, -150.0)
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(20.0, 500.0)
		collision.shape = shape
		wall.add_child(collision)
		add_child(wall)


func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate()
	_player.settings = settings
	_player.position = Vector2(float(START_OFFSET_TILES * settings.tile_size), -1.0)
	add_child(_player)


func _build_hud() -> void:
	var attempts: int = int(Engine.get_meta(ATTEMPTS_META, 0)) + 1
	Engine.set_meta(ATTEMPTS_META, attempts)
	var layer := CanvasLayer.new()
	_message = Label.new()
	_message.position = Vector2(8.0, 4.0)
	_message.text = "Attempt %d" % attempts
	_message.add_theme_font_size_override("font_size", 18)
	_message.add_theme_color_override("font_color", Color.WHITE)
	_message.add_theme_color_override("font_outline_color", Color(0.08, 0.16, 0.35, 1.0))
	_message.add_theme_constant_override("outline_size", 5)
	layer.add_child(_message)
	add_child(layer)
