extends CanvasLayer
## On-screen touch buttons: left, right, jump and duck.
##
## Autoload. A thin adapter: it turns engine touch events into TouchTracker updates, applies the
## resulting presses as input actions (the same ones the keyboard uses), and draws the buttons.
## Where the buttons sit is TouchLayout; which finger is on which button is TouchTracker.
## It is an autoload so a finger held through an attempt restart stays held.
## See specs/002-touch-controls/plan.md.

## Pass `--touch` after `--` on the command line, or set NULLHOP_TOUCH=1, to show the buttons on a
## computer. Mouse clicks then act as touches (FR-015).
const _FORCE_ARG: String = "--touch"
const _FORCE_ENV: String = "NULLHOP_TOUCH"
## Finger index used for the mouse when it stands in for a touch.
const _MOUSE_FINGER: int = -1

const _FILL: Color = Color(1.0, 1.0, 1.0, 0.22)
const _FILL_DOWN: Color = Color(1.0, 1.0, 1.0, 0.55)
const _RING: Color = Color(1.0, 1.0, 1.0, 0.5)
const _RING_DOWN: Color = Color(1.0, 1.0, 1.0, 0.95)
const _SYMBOL: Color = Color(1.0, 1.0, 1.0, 0.7)
const _SYMBOL_DOWN: Color = Color(1.0, 1.0, 1.0, 1.0)

var _tracker: TouchTracker = TouchTracker.new()
## The drawn squares, by action.
var _button_rects: Dictionary = {}
var _mouse_as_touch: bool = false
var _canvas: Control


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var forced: bool = OS.get_cmdline_user_args().has(_FORCE_ARG) or OS.get_environment(_FORCE_ENV) == "1"
	var has_touchscreen: bool = DisplayServer.is_touchscreen_available()
	visible = TouchLayout.should_show(has_touchscreen, OS.has_feature("mobile"), forced)
	_mouse_as_touch = forced and not has_touchscreen
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_buttons)
	add_child(_canvas)
	if not visible:
		return
	get_viewport().size_changed.connect(_relayout)
	_relayout()


func _exit_tree() -> void:
	_tracker.clear()
	_apply()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_tracker.touch(touch.index, touch.position)
		else:
			_tracker.release(touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_tracker.touch(drag.index, drag.position)
	elif _mouse_as_touch and event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var click := event as InputEventMouseButton
		if click.pressed:
			_tracker.touch(_MOUSE_FINGER, click.position)
		else:
			_tracker.release(_MOUSE_FINGER)
	elif _mouse_as_touch and event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_tracker.touch(_MOUSE_FINGER, (event as InputEventMouseMotion).position)
	else:
		return
	_apply()


## Interruptions (a call, switching apps, locking the screen) release every button (FR-007).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_tracker.clear()
		_apply()


## Applies what changed since the last call as input actions, once each.
func _apply() -> void:
	var changes: Dictionary = _tracker.pop_changes()
	for action: StringName in changes["released"]:
		Input.action_release(action)
	for action: StringName in changes["pressed"]:
		Input.action_press(action)
	if _canvas != null:
		_canvas.queue_redraw()


## Works out where the buttons go for the current screen: size in millimetres from the screen
## density, placed inside the safe area (notches, rounded corners).
func _relayout() -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var window: Vector2 = Vector2(DisplayServer.window_get_size())
	var px_per_unit: float = window.x / view.x if view.x > 0.0 else 1.0
	var safe: Rect2 = TouchLayout.safe_area_in_units(Rect2(DisplayServer.get_display_safe_area()), px_per_unit, view)
	var per_mm: float = TouchLayout.units_per_mm(DisplayServer.screen_get_dpi(), px_per_unit)
	_button_rects = TouchLayout.button_rects(safe, per_mm)
	_tracker.set_rects(TouchLayout.hit_rects(_button_rects, per_mm))
	_apply()


func _draw_buttons() -> void:
	var pressed: Array[StringName] = _tracker.pressed_actions()
	for action: StringName in _button_rects:
		var rect: Rect2 = _button_rects[action]
		var down: bool = pressed.has(action)
		var centre: Vector2 = rect.get_center()
		var radius: float = rect.size.x * 0.5
		_canvas.draw_circle(centre, radius, _FILL_DOWN if down else _FILL)
		_canvas.draw_arc(centre, radius, 0.0, TAU, 48, _RING_DOWN if down else _RING, 2.0, true)
		_canvas.draw_colored_polygon(_arrow(action, centre, radius * 0.42), _SYMBOL_DOWN if down else _SYMBOL)


## A triangle pointing the way the button acts.
func _arrow(action: StringName, centre: Vector2, size: float) -> PackedVector2Array:
	var narrow: float = size * 0.7
	match action:
		TouchLayout.LEFT:
			return PackedVector2Array([centre + Vector2(-size, 0.0), centre + Vector2(narrow, -size), centre + Vector2(narrow, size)])
		TouchLayout.RIGHT:
			return PackedVector2Array([centre + Vector2(size, 0.0), centre + Vector2(-narrow, -size), centre + Vector2(-narrow, size)])
		TouchLayout.JUMP:
			return PackedVector2Array([centre + Vector2(0.0, -size), centre + Vector2(-size, narrow), centre + Vector2(size, narrow)])
		_:
			return PackedVector2Array([centre + Vector2(0.0, size), centre + Vector2(-size, -narrow), centre + Vector2(size, -narrow)])
