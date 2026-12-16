class_name EndZone
extends Area2D
## The goal portal. Reaching it ends the course. Physics layer 4, detects layer 2 (the player).
## The node sits at the centre of the touchable zone; the portal art stands on the floor behind it.
## Art: Sky Ruins by CraftPix, see assets/third_party/craftpix/sky_ruins/NOTICE.md.

## Emitted locally when the player's body enters.
signal player_touched

const PORTAL: Texture2D = preload("res://assets/third_party/craftpix/sky_ruins/portal.png")

## Touchable zone in px.
@export var size: Vector2 = Vector2(28.0, 66.0)
## How big the portal art is drawn in px.
@export var visual_size: Vector2 = Vector2(62.0, 66.0)

@onready var _collision: CollisionShape2D = $CollisionShape2D
@onready var _visual: TextureRect = $Visual


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	_collision.shape = shape
	_visual.texture = PORTAL
	_visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_visual.stretch_mode = TextureRect.STRETCH_SCALE
	_visual.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_visual.size = visual_size
	# Centred sideways, bottom edge level with the bottom of the zone (the floor).
	_visual.position = Vector2(-visual_size.x * 0.5, size.y * 0.5 - visual_size.y)
	body_entered.connect(_on_body_entered)


func _on_body_entered(_body: Node2D) -> void:
	player_touched.emit()
	EventBus.attempt_completed.emit()
