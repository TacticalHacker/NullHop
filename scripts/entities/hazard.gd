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
## How big one texture px is drawn. Use below 1.0 for large art drawn smaller.
@export var texture_scale: float = 1.0
## Fit a whole number of copies of the art across the width (slightly stretching them), so
## no copy is cut off at the end.
@export var fit_whole_tiles: bool = false
## Colour multiplier for the art (white leaves it unchanged).
@export var tint: Color = Color.WHITE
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
	_visual.modulate = tint
	if texture_scale != 1.0:
		_visual.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Sized in unscaled texture px, then scaled down as a whole.
	var scale_x: float = texture_scale
	if fit_whole_tiles and texture != null:
		var copies: int = maxi(1, roundi(size.x / (float(texture.get_width()) * texture_scale)))
		scale_x = size.x / (float(copies) * float(texture.get_width()))
	_visual.scale = Vector2(scale_x, texture_scale)
	_visual.size = Vector2(size.x / scale_x, size.y / texture_scale)
	_visual.position = -size * 0.5
	body_entered.connect(_on_body_entered)


func _on_body_entered(_body: Node2D) -> void:
	player_touched.emit()
	EventBus.attempt_failed.emit(&"hazard")
