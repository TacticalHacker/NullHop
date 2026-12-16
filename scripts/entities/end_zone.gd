class_name EndZone
extends Area2D
## The goal flag. Reaching it ends the course. Physics layer 4, detects layer 2 (the player).
## The node sits at the centre of the zone.

## Emitted locally when the player's body enters.
signal player_touched

const FLAG: Texture2D = preload("res://assets/sprites/world/flag.png")

@export var size: Vector2 = Vector2(24.0, 72.0)

@onready var _collision: CollisionShape2D = $CollisionShape2D
@onready var _visual: TextureRect = $Visual


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	_collision.shape = shape
	_visual.texture = FLAG
	_visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_visual.stretch_mode = TextureRect.STRETCH_SCALE
	_visual.size = size
	_visual.position = -size * 0.5
	body_entered.connect(_on_body_entered)


func _on_body_entered(_body: Node2D) -> void:
	player_touched.emit()
	EventBus.attempt_completed.emit()
