class_name Backdrop
extends CanvasLayer
## Sky and drifting clouds behind the course, with parallax so the world feels deep.
## Drawn on a canvas layer behind the world; follows the active camera.

const SKY: Texture2D = preload("res://assets/sprites/backdrop/sky.png")
const CLOUDS_FAR: Texture2D = preload("res://assets/sprites/backdrop/clouds_far.png")
const CLOUDS_NEAR: Texture2D = preload("res://assets/sprites/backdrop/clouds_near.png")

## Each cloud layer: texture, how much of the camera's movement it follows (smaller is
## further away), drift speed in px/s, and its top edge on screen in px.
const _CLOUD_LAYERS: Array[Dictionary] = [
	{"texture": CLOUDS_FAR, "follow": 0.08, "drift": 5.0, "top": 20.0},
	{"texture": CLOUDS_NEAR, "follow": 0.22, "drift": 11.0, "top": 150.0},
]

var _clouds: Array[TextureRect] = []
var _time: float = 0.0


func _ready() -> void:
	layer = -10
	var sky := TextureRect.new()
	sky.texture = SKY
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	for spec in _CLOUD_LAYERS:
		var clouds := TextureRect.new()
		var texture: Texture2D = spec["texture"]
		clouds.texture = texture
		clouds.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		clouds.stretch_mode = TextureRect.STRETCH_TILE
		clouds.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(clouds)
		_clouds.append(clouds)


func _process(delta: float) -> void:
	_time += delta
	var camera: Camera2D = get_viewport().get_camera_2d()
	var camera_x: float = camera.get_screen_center_position().x if camera != null else 0.0
	var view: Vector2 = get_viewport().get_visible_rect().size
	for i in _CLOUD_LAYERS.size():
		var spec: Dictionary = _CLOUD_LAYERS[i]
		var texture: Texture2D = spec["texture"]
		var width: float = float(texture.get_width())
		var clouds: TextureRect = _clouds[i]
		clouds.size = Vector2(view.x + width, float(texture.get_height()))
		var scroll: float = camera_x * float(spec["follow"]) + _time * float(spec["drift"])
		clouds.position = Vector2(-fposmod(scroll, width), float(spec["top"]))
