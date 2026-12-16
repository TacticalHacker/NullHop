class_name TouchTracker
extends RefCounted
## Fingers in, pressed actions out.
##
## Remembers where each finger is and works out which buttons are pressed from the current
## layout. That makes sliding between buttons, two fingers on one button, and a layout that
## changes under a held finger all fall out without special cases (specs/002-touch-controls).
## Pure logic with no scene-tree dependency.

## Hit area of each button: action name -> Rect2.
var _rects: Dictionary = {}
## Finger index -> its last position.
var _fingers: Dictionary = {}
## Actions already reported as pressed by pop_changes().
var _reported: Dictionary = {}


## Sets the touchable area of each button. Fingers that are still down are re-evaluated.
func set_rects(rects: Dictionary) -> void:
	_rects = rects.duplicate()


## A finger went down or moved to this position.
func touch(index: int, position: Vector2) -> void:
	_fingers[index] = position


## A finger lifted (or the system cancelled it). Unknown fingers are ignored.
func release(index: int) -> void:
	_fingers.erase(index)


## Forgets every finger, for example when the app is interrupted.
func clear() -> void:
	_fingers.clear()


## The action whose button is under the position, or an empty name if none.
func action_at(position: Vector2) -> StringName:
	for action: StringName in _rects:
		if (_rects[action] as Rect2).has_point(position):
			return action
	return &""


## Every action with at least one finger on its button.
func pressed_actions() -> Array[StringName]:
	var pressed: Array[StringName] = []
	for position: Vector2 in _fingers.values():
		var action: StringName = action_at(position)
		if action != &"" and not pressed.has(action):
			pressed.append(action)
	return pressed


func is_pressed(action: StringName) -> bool:
	return pressed_actions().has(action)


## What changed since the last call: {"pressed": [...], "released": [...]}.
## Each press and each release is reported exactly once, so the caller can apply it as-is.
func pop_changes() -> Dictionary:
	var now: Array[StringName] = pressed_actions()
	var pressed: Array[StringName] = []
	var released: Array[StringName] = []
	for action in now:
		if not _reported.has(action):
			pressed.append(action)
	for action: StringName in _reported:
		if not now.has(action):
			released.append(action)
	_reported.clear()
	for action in now:
		_reported[action] = true
	return {"pressed": pressed, "released": released}
