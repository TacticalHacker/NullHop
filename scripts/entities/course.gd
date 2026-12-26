class_name Course
extends Node2D
## Builds the playable course from CourseLayout and runs attempts.
##
## Floor top is at y = 0 and the course runs along +x from x = 0. Failing (hazard or fall) restarts the scene after a short delay; no checkpoints yet.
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
const FLOOR_THICKNESS_PX: float = 36.0
const START_OFFSET_TILES: int = 2
## Engine metadata key that keeps the attempt count across scene reloads.
const ATTEMPTS_META: StringName = &"nullhop_attempts"

const _BACKGROUND_COLOR: Color = Color(0.81, 0.36, 0.61, 1.0)
## Space between the top-left corner of the safe area and the attempt message, in game units.
const _HUD_MARGIN: Vector2 = Vector2(8.0, 4.0)

# World art, all original pixel art drawn in code: the scenery comes from tools/make_scenery_art.py
# and the spikes from tools/make_world_art.py. One art pixel is one world pixel, so it is drawn
# unscaled with the project's default nearest filtering, like the player.
const _ART: String = "res://assets/sprites/scenery/"
const _ISLAND_MID: Texture2D = preload(_ART + "island_mid.png")
const _ISLAND_CAP: Texture2D = preload(_ART + "island_cap.png")
const _BAR: Texture2D = preload(_ART + "bar.png")
const _TREE: Texture2D = preload(_ART + "tree.png")
const _TREE_SMALL: Texture2D = preload(_ART + "tree_small.png")
const _SIGNPOST: Texture2D = preload(_ART + "signpost.png")
const _GRASS: Texture2D = preload(_ART + "grass.png")
const _RUINS: Texture2D = preload(_ART + "ruins.png")
const _COLUMN: Texture2D = preload(_ART + "column.png")
const _ROCK: Texture2D = preload(_ART + "rock.png")
const _SPIKES: Texture2D = preload("res://assets/sprites/world/spikes.png")
## Island art is drawn at this many px per tile: it is one tile thick (FLOOR_THICKNESS_PX).
const _ISLAND_TILE_PX: float = 36.0
## The art's walkable surface is its third row (row 2); lift it so feet meet the moss.
const _ISLAND_LIFT_PX: float = 2.0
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
	_build_decor()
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

	# Drawn inside a holder scaled to the tile size (1.0 for the pixel art): tiled middle, then a cap at each end.
	var scale_factor: float = _ISLAND_TILE_PX / float(_ISLAND_MID.get_height())
	var holder := Node2D.new()
	holder.scale = Vector2(scale_factor, scale_factor)
	holder.position = Vector2(-width * 0.5, -FLOOR_THICKNESS_PX * 0.5 - _ISLAND_LIFT_PX)
	var cap_width: float = float(_ISLAND_CAP.get_width())
	var mid := TextureRect.new()
	mid.texture = _ISLAND_MID
	mid.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mid.stretch_mode = TextureRect.STRETCH_TILE
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A whole number of middle tiles, stretched a touch so the last one is not cut off mid-picture.
	var mid_width: float = maxf(width / scale_factor - cap_width * 2.0, 0.0)
	var mid_tile: float = float(_ISLAND_MID.get_width())
	var mid_copies: int = maxi(1, roundi(mid_width / mid_tile))
	mid.position = Vector2(cap_width, 0.0)
	mid.size = Vector2(float(mid_copies) * mid_tile, float(_ISLAND_MID.get_height()))
	mid.scale = Vector2(mid_width / (float(mid_copies) * mid_tile), 1.0)
	holder.add_child(mid)
	var left_cap := Sprite2D.new()
	left_cap.texture = _ISLAND_CAP
	left_cap.centered = false
	left_cap.flip_h = true
	holder.add_child(left_cap)
	var right_cap := Sprite2D.new()
	right_cap.texture = _ISLAND_CAP
	right_cap.centered = false
	right_cap.position = Vector2(width / scale_factor - cap_width, 0.0)
	holder.add_child(right_cap)
	body.add_child(holder)
	add_child(body)


## Scenery: cube trees, a sign, ruins and crystal tufts. Purely visual, drawn behind the player.
func _build_decor() -> void:
	var tile: int = settings.tile_size
	var x_tile: int = 0
	for i in _layout.size():
		if _layout.kind_at(i) == CourseLayout.Kind.FLOOR:
			# A crystal tuft on roughly every third tile, spread by a fixed pattern.
			for t in _layout.tiles_at(i):
				if ((x_tile + t) * 7) % 3 == 0:
					_add_decor(_GRASS, float((x_tile + t) * tile) + tile * 0.5, 13.0)
		x_tile += _layout.tiles_at(i)
	# Start area: a signpost pointing the way and a tree.
	_add_decor(_SIGNPOST, float(4 * tile), 30.0)
	_add_decor(_TREE, float(8 * tile), 70.0)
	_add_decor(_ROCK, float(9 * tile) + 6.0, 12.0)
	# End area: old columns around the goal portal.
	var end_start: int = _layout.total_tiles() - _layout.tiles_at(_layout.size() - 1)
	_add_decor(_RUINS, float((end_start + 4) * tile), 48.0)
	_add_decor(_COLUMN, float((end_start + 5) * tile) + 8.0, 40.0)
	_add_decor(_TREE_SMALL, float((end_start + 6) * tile) + 8.0, 58.0)


## A bottom-centred, non-colliding picture standing on the floor line at world x.
## height matches the art's own height, so pixel art stays unscaled.
func _add_decor(texture: Texture2D, x: float, height: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	var factor: float = height / float(texture.get_height())
	sprite.scale = Vector2(factor, factor)
	sprite.position = Vector2(x - float(texture.get_width()) * factor * 0.5, -height + 1.0)
	sprite.z_index = -1
	add_child(sprite)


func _build_obstacles() -> void:
	var tile: int = settings.tile_size
	var x: int = 0
	for i in _layout.size():
		var width: float = float(_layout.tiles_at(i) * tile)
		var centre_x: float = float(x * tile) + width * 0.5
		match _layout.kind_at(i):
			CourseLayout.Kind.SPIKES:
				var height: float = CourseLayout.SPIKE_HEIGHT_PX
				_add_hazard(Vector2(centre_x, -height * 0.5), Vector2(width, height), _SPIKES, 1.0, Color.WHITE, _SPIKE_HITBOX_INSET)
			CourseLayout.Kind.OVERHEAD:
				var thickness: float = CourseLayout.OVERHEAD_THICKNESS_PX
				var centre_y: float = -(CourseLayout.OVERHEAD_CLEARANCE_PX + thickness * 0.5)
				_add_hazard(Vector2(centre_x, centre_y), Vector2(width, thickness), _BAR, thickness / float(_BAR.get_height()), Color.WHITE, Vector2.ZERO, true)
		x += _layout.tiles_at(i)

	# The end zone sits two tiles into the final floor segment.
	var last: int = _layout.size() - 1
	var end_x: float = float((_layout.total_tiles() - _layout.tiles_at(last) + START_OFFSET_TILES) * tile)
	var end_zone: EndZone = END_ZONE_SCENE.instantiate()
	end_zone.position = Vector2(end_x, -end_zone.size.y * 0.5)
	add_child(end_zone)


func _add_hazard(centre: Vector2, size: Vector2, texture: Texture2D, texture_scale: float, tint: Color, inset: Vector2, fit_tiles: bool = false) -> void:
	var hazard: Hazard = HAZARD_SCENE.instantiate()
	hazard.size = size
	hazard.texture = texture
	hazard.texture_scale = texture_scale
	hazard.tint = tint
	hazard.hitbox_inset = inset
	hazard.fit_whole_tiles = fit_tiles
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
	_message.text = "Attempt %d" % attempts
	_message.add_theme_font_size_override("font_size", 18)
	_message.add_theme_color_override("font_color", Color.WHITE)
	_message.add_theme_color_override("font_outline_color", Color(0.27, 0.12, 0.39, 1.0))
	_message.add_theme_constant_override("outline_size", 5)
	layer.add_child(_message)
	add_child(layer)
	get_viewport().size_changed.connect(_place_hud)
	_place_hud()


## Keeps the message in the top-left corner of the safe area, clear of notches and rounded corners.
func _place_hud() -> void:
	var safe: Rect2 = ScreenSafeArea.safe_area_in_units(get_viewport().get_visible_rect().size)
	_message.position = safe.position + _HUD_MARGIN
