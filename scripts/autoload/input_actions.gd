extends Node
## Registers the game's input actions with keyboard defaults.
## See specs/001-player-movement-obstacles/contracts/input-actions.md.
##
## Game code reads only these action names. Touch buttons (a later feature) call
## Input.action_press() / Input.action_release() with the same names.

const BINDINGS: Dictionary = {
	&"move_left": [KEY_LEFT, KEY_A],
	&"move_right": [KEY_RIGHT, KEY_D],
	&"jump": [KEY_SPACE, KEY_UP, KEY_W],
	&"duck": [KEY_DOWN, KEY_S],
}


func _ready() -> void:
	register_defaults()


## Adds each action that is missing from the input map. Safe to call twice.
func register_defaults() -> void:
	for action: StringName in BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for keycode: int in BINDINGS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode as Key
			InputMap.action_add_event(action, event)
