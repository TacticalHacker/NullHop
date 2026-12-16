class_name Backdrop
extends CanvasLayer
## Sky and a drifting cloud layer behind the course, with parallax so the world feels deep.
## Drawn on a canvas layer behind the world; follows the active camera.
## Art: Sky Ruins by CraftPix, see assets/third_party/craftpix/sky_ruins/NOTICE.md.

const SKY: Texture2D = preload("res://assets/third_party/craftpix/sky_ruins/sky.png")
const CLOUDS: Texture2D = preload("res://assets/third_party/craftpix/sky_ruins/clouds.png")

## How much of the camera's movement the clouds follow (smaller is further away).
const _CLOUD_FOLLOW: float = 0.1
## Cloud drift in px per second.
const _CLOUD_DRIFT: float = 6.0

## Pixels trimmed from each side of the cloud art; its outermost columns are faint and show as a line.
const _CLOUD_TRIM: int = 3
## Copies of the cloud art laid side by side, every other one mirrored so the joins never show.
const _CLOUD_COPIES: int = 4

var _cloud_strip: Node2D
var _cloud_scale: float = 1.0
var _time: float = 0.0


func _ready() -> void:
	layer = -10
	var sky := TextureRect.new()
	sky.texture = SKY
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)

	# The cloud art is drawn at the viewport's height and repeated sideways. Mirroring every
	# other copy hides the seam where the picture's left and right edges do not match.
	_cloud_scale = 360.0 / float(CLOUDS.get_height())
	_cloud_strip = Node2D.new()
	_cloud_strip.scale = Vector2(_cloud_scale, _cloud_scale)
	_cloud_strip.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var trimmed_width: float = float(CLOUDS.get_width() - _CLOUD_TRIM * 2)
	for copy in _CLOUD_COPIES:
		var sprite := Sprite2D.new()
		sprite.texture = CLOUDS
		sprite.centered = false
		sprite.region_enabled = true
		sprite.region_rect = Rect2(float(_CLOUD_TRIM), 0.0, trimmed_width, float(CLOUDS.get_height()))
		sprite.flip_h = copy % 2 == 1
		sprite.position = Vector2(float(copy) * trimmed_width, 0.0)
		_cloud_strip.add_child(sprite)
	add_child(_cloud_strip)


func _process(delta: float) -> void:
	_time += delta
	var camera: Camera2D = get_viewport().get_camera_2d()
	var camera_x: float = camera.get_screen_center_position().x if camera != null else 0.0
	# One mirrored pair is the repeating unit.
	var period: float = float(CLOUDS.get_width() - _CLOUD_TRIM * 2) * _cloud_scale * 2.0
	var scroll: float = camera_x * _CLOUD_FOLLOW + _time * _CLOUD_DRIFT
	_cloud_strip.position = Vector2(-fposmod(scroll, period), 0.0)
