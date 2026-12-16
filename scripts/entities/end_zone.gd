class_name EndZone
extends Area2D
## Reaching this ends the course. Physics layer 4, detects layer 2 (the player).
## The node sits at the centre of the zone.

## Emitted locally when the player's body enters.
signal player_touched

@export var size: Vector2 = Vector2(18.0, 90.0)
@export var color: Color = Color(1.0, 0.85, 0.2, 0.6)

@onready var _collision: CollisionShape2D = $CollisionShape2D
@onready var _visual: ColorRect = $ColorRect


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	_collision.shape = shape
	_visual.size = size
	_visual.position = -size * 0.5
	_visual.color = color
	body_entered.connect(_on_body_entered)


func _on_body_entered(_body: Node2D) -> void:
	player_touched.emit()
	EventBus.attempt_completed.emit()
