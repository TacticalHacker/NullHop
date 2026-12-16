class_name Player
extends CharacterBody2D
## Thin adapter between the engine and PlayerMotion.
##
## Reads the four input actions, asks PlayerMotion for the velocity, applies it, and keeps
## the collision shape and visual at the body height PlayerMotion reports.
## The node origin is at the character's feet, so ducking only changes the height.
## Physics layers: 1 = world, 2 = player, 3 = hazards, 4 = end zone.

## Tuning values. Leave empty to use the defaults in MovementSettings.
@export var settings: MovementSettings

# Layers 1 (world) and 3 (hazards): what can stop the character from standing up.
const _HEADROOM_MASK: int = 1 | 4

var _motion: PlayerMotion
var _shape: RectangleShape2D = RectangleShape2D.new()
var _headroom_shape: RectangleShape2D = RectangleShape2D.new()
var _headroom_query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()

@onready var _collision: CollisionShape2D = $CollisionShape2D
@onready var _body: ColorRect = $Body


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


func _physics_process(delta: float) -> void:
	# get_axis is 0 when left and right are held together.
	var axis: float = Input.get_axis(&"move_left", &"move_right")
	# just_pressed: a held button never repeats, even through a restart.
	var jump_pressed: bool = Input.is_action_just_pressed(&"jump")
	var duck_held: bool = Input.is_action_pressed(&"duck")

	velocity = _motion.step(axis, jump_pressed, duck_held, is_on_floor(), _has_headroom(), delta)
	move_and_slide()
	_apply_height(_motion.body_height())


## True when a standing-height body would fit where the character is now.
func _has_headroom() -> bool:
	var centre: Vector2 = global_position + Vector2(0.0, -settings.standing_height * 0.5)
	_headroom_query.transform = Transform2D(0.0, centre)
	var hits: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(_headroom_query, 1)
	return hits.is_empty()


func _apply_height(height: float) -> void:
	_shape.size = Vector2(settings.body_width, height)
	_collision.position = Vector2(0.0, -height * 0.5)
	_body.position = Vector2(-settings.body_width * 0.5, -height)
	_body.size = Vector2(settings.body_width, height)
