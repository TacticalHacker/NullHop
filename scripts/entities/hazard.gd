class_name Hazard
extends Area2D
## Anything that ends an attempt on touch: spikes and overhead bars share this scene.
## The node sits at the centre of the hazard. Physics layer 3, detects layer 2 (the player).

## Emitted locally when the player's body enters.
signal player_touched

## Size in px. The course sets this before adding the node.
@export var size: Vector2 = Vector2(18.0, 12.0)
## Placeholder colour until real art arrives.
@export var color: Color = Color(0.95, 0.25, 0.3, 1.0)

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
	EventBus.attempt_failed.emit(&"hazard")
