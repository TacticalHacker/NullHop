class_name Hazard
extends Area2D
## Anything that ends an attempt on touch: spikes and overhead bars share this scene.
## The node sits at the centre of the hazard. Physics layer 3, detects layer 2 (the player).

## Emitted locally when the player's body enters.
signal player_touched

## Size in px. The course sets this before adding the node.
@export var size: Vector2 = Vector2(18.0, 12.0)
## Tiled across the hazard.
@export var texture: Texture2D
## Shrinks the touchable area on each side so the art's corners are not deadly (px).
@export var hitbox_inset: Vector2 = Vector2.ZERO

@onready var _collision: CollisionShape2D = $CollisionShape2D
@onready var _visual: TextureRect = $Visual


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size - hitbox_inset * 2.0
	_collision.shape = shape
	# Keep the touchable area sitting on the floor side: only the top and sides shrink.
	_collision.position = Vector2(0.0, hitbox_inset.y)
	_visual.texture = texture
	_visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_visual.stretch_mode = TextureRect.STRETCH_TILE
	_visual.size = size
	_visual.position = -size * 0.5
	body_entered.connect(_on_body_entered)


func _on_body_entered(_body: Node2D) -> void:
	player_touched.emit()
	EventBus.attempt_failed.emit(&"hazard")
