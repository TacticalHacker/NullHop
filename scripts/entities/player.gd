class_name Player
extends CharacterBody2D
## Thin adapter between the engine and PlayerMotion.
##
## Reads the four input actions, asks PlayerMotion for the velocity, applies it, keeps the
## collision shape at the body height PlayerMotion reports, and shows the matching sprite pose.
## The node origin is at the character's feet, so ducking only changes the height.
## Physics layers: 1 = world, 2 = player, 3 = hazards, 4 = end zone.

## Tuning values. Leave empty to use the defaults in MovementSettings.
@export var settings: MovementSettings

const _SHEET: Texture2D = preload("res://assets/sprites/player.png")
const _FRAME_SIZE: Vector2i = Vector2i(16, 24)

# Layers 1 (world) and 3 (hazards): what can stop the character from standing up.
const _HEADROOM_MASK: int = 1 | 4

var _motion: PlayerMotion
var _shape: RectangleShape2D = RectangleShape2D.new()
var _headroom_shape: RectangleShape2D = RectangleShape2D.new()
var _headroom_query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
var _dust: CPUParticles2D
var _was_on_floor: bool = false
var _fall_speed: float = 0.0

@onready var _collision: CollisionShape2D = $CollisionShape2D
@onready var _sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	if settings == null:
		settings = MovementSettings.new()
	_motion = PlayerMotion.new(settings)
	_collision.shape = _shape

	# Slightly smaller than the standing body so the floor and walls beside it do not count.
	_headroom_shape.size = Vector2(settings.body_width - 2.0, settings.standing_height - 2.0)
	_headroom_query.shape = _headroom_shape
	_headroom_query.collision_mask = _HEADROOM_MASK
	_headroom_query.collide_with_areas = true
	_headroom_query.collide_with_bodies = true
	var excluded: Array[RID] = [get_rid()]
	_headroom_query.exclude = excluded

	_apply_height(settings.standing_height)
	_build_animations()
	_dust = _make_burst(8, 0.35, 25.0, 55.0, 60.0, Color(1.0, 1.0, 1.0, 0.85), 1.5)
	_dust.gravity = Vector2(0.0, 90.0)
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(5.0, 1.0)


func _physics_process(delta: float) -> void:
	# get_axis is 0 when left and right are held together.
	var axis: float = Input.get_axis(&"move_left", &"move_right")
	# just_pressed: a held button never repeats, even through a restart.
	var jump_pressed: bool = Input.is_action_just_pressed(&"jump")
	var duck_held: bool = Input.is_action_pressed(&"duck")

	velocity = _motion.step(axis, jump_pressed, duck_held, is_on_floor(), _has_headroom(), delta)
	var launched: bool = _was_on_floor and velocity.y < 0.0
	_fall_speed = velocity.y
	move_and_slide()
	_apply_height(_motion.body_height())
	_update_sprite(axis)
	# Little puffs of dust when jumping off and when landing hard.
	var on_floor: bool = is_on_floor()
	if launched or (on_floor and not _was_on_floor and _fall_speed > 150.0):
		_dust.restart()
	_was_on_floor = on_floor


## The attempt ended: stop, burst apart and shake the screen.
func defeat() -> void:
	set_physics_process(false)
	_sprite.visible = false
	var burst: CPUParticles2D = _make_burst(18, 0.7, 70.0, 170.0, 180.0, Color(1.0, 0.45, 0.4, 1.0), 2.5)
	burst.position = Vector2(0.0, -12.0)
	burst.restart()
	_shake(7.0, 8)


## The course was completed: stop and shower the player in confetti.
func celebrate() -> void:
	set_physics_process(false)
	_sprite.play(PlayerAnimation.IDLE)
	var confetti: CPUParticles2D = _make_burst(30, 1.1, 60.0, 150.0, 90.0, Color(1.0, 0.85, 0.25, 1.0), 2.5)
	confetti.position = Vector2(0.0, -26.0)
	confetti.color_ramp = _rainbow()
	confetti.restart()


## A one-shot particle burst parented to this node.
func _make_burst(amount: int, lifetime: float, speed_min: float, speed_max: float, spread: float, color: Color, size: float) -> CPUParticles2D:
	var burst := CPUParticles2D.new()
	burst.amount = amount
	burst.lifetime = lifetime
	burst.one_shot = true
	burst.explosiveness = 0.9
	burst.emitting = false
	burst.direction = Vector2(0.0, -1.0)
	burst.spread = spread
	burst.initial_velocity_min = speed_min
	burst.initial_velocity_max = speed_max
	burst.gravity = Vector2(0.0, 380.0)
	burst.scale_amount_min = size * 0.6
	burst.scale_amount_max = size
	burst.color = color
	add_child(burst)
	return burst


func _rainbow() -> Gradient:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1.0, 0.35, 0.4), Color(1.0, 0.85, 0.25), Color(0.3, 0.9, 0.6), Color(0.4, 0.7, 1.0)])
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	return gradient


## Rattles the camera for a moment.
func _shake(strength: float, steps: int) -> void:
	var camera: Camera2D = $Camera2D
	var home: Vector2 = camera.offset
	var tween: Tween = create_tween()
	for i in steps:
		var fade: float = 1.0 - float(i) / float(steps)
		var jitter := Vector2(randf_range(-strength, strength), randf_range(-strength, strength)) * fade
		tween.tween_property(camera, "offset", home + jitter, 0.03)
	tween.tween_property(camera, "offset", home, 0.03)


## True when a standing-height body would fit where the character is now.
func _has_headroom() -> bool:
	var centre: Vector2 = global_position + Vector2(0.0, -settings.standing_height * 0.5)
	_headroom_query.transform = Transform2D(0.0, centre)
	var hits: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(_headroom_query, 1)
	return hits.is_empty()


func _apply_height(height: float) -> void:
	_shape.size = Vector2(settings.body_width, height)
	_collision.position = Vector2(0.0, -height * 0.5)


## Cuts the sprite sheet into the animations listed in PlayerAnimation.
func _build_animations() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for animation: StringName in PlayerAnimation.FRAMES:
		frames.add_animation(animation)
		frames.set_animation_loop(animation, true)
		frames.set_animation_speed(animation, PlayerAnimation.FPS[animation])
		for index: int in PlayerAnimation.FRAMES[animation]:
			var texture := AtlasTexture.new()
			texture.atlas = _SHEET
			texture.region = Rect2(index * _FRAME_SIZE.x, 0, _FRAME_SIZE.x, _FRAME_SIZE.y)
			frames.add_frame(animation, texture)
	_sprite.sprite_frames = frames
	_sprite.play(PlayerAnimation.IDLE)


## Faces the direction of travel and shows the pose for what the character is doing.
func _update_sprite(axis: float) -> void:
	if axis != 0.0:
		_sprite.flip_h = axis < 0.0
	var animation: StringName = PlayerAnimation.pick(is_on_floor(), velocity, _motion.ducking)
	if _sprite.animation != animation:
		_sprite.play(animation)
