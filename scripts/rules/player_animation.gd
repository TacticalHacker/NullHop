class_name PlayerAnimation
extends RefCounted
## Which pose the player sprite shows. Pure logic, so it can be tested without a scene.
## Frame numbers refer to the sheet made by tools/make_player_sprite.py.

const IDLE: StringName = &"idle"
const RUN: StringName = &"run"
const JUMP: StringName = &"jump"
const FALL: StringName = &"fall"
const DUCK: StringName = &"duck"

## Frames of each animation within assets/sprites/player.png (16 x 24 px cells, one row).
const FRAMES: Dictionary = {
	IDLE: [0],
	RUN: [1, 2, 3, 4],
	JUMP: [5],
	FALL: [6],
	DUCK: [7],
}
## Playback speed in frames per second for each animation.
const FPS: Dictionary = {
	IDLE: 1.0,
	RUN: 10.0,
	JUMP: 1.0,
	FALL: 1.0,
	DUCK: 1.0,
}
const SHEET_FRAME_COUNT: int = 8


## Chooses the pose from what the character is doing this frame.
## velocity: the character's actual velocity after movement (px/s, y positive is down).
static func pick(on_floor: bool, velocity: Vector2, ducking: bool) -> StringName:
	if ducking:
		return DUCK
	if not on_floor:
		return JUMP if velocity.y < 0.0 else FALL
	if absf(velocity.x) > 0.0:
		return RUN
	return IDLE
