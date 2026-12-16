class_name MovementSettings
extends Resource
## Every number that defines how the character feels.
##
## Tune the game here (or with a .tres override); nothing else needs editing.
## Defaults are derived in specs/001-player-movement-obstacles/research.md (D4).

@export_group("Speed")
## Horizontal speed while standing, in px/s. Fixed: no acceleration.
@export var run_speed: float = 200.0
## Horizontal speed while ducking, in px/s. Must be slower than run_speed.
@export var duck_speed: float = 100.0

@export_group("Jumping")
## Downward acceleration, in px/s^2.
@export var gravity: float = 1600.0
## Terminal fall speed, in px/s.
@export var max_fall_speed: float = 700.0
## Launch speed of the first jump, in px/s. Always the same: no variable height.
@export var jump_velocity: float = 340.0
## Launch speed of the second (air) jump, in px/s.
@export var double_jump_velocity: float = 300.0
## Jumps allowed between landings. The spec fixes this at 2.
@export var max_jumps: int = 2
## How long after leaving a ledge a ground jump still works, in seconds.
@export var grace_time: float = 0.10

@export_group("Body")
@export var body_width: float = 12.0
@export var standing_height: float = 24.0
@export var ducking_height: float = 12.0

@export_group("World")
## Size of one tile in px (Kenney Pixel Platformer is 18 px).
@export var tile_size: int = 18


## Returns a list of problems with these values; empty when they are consistent.
func validate() -> Array[String]:
	var errors: Array[String] = []
	if run_speed <= 0.0:
		errors.append("run_speed must be greater than 0")
	if duck_speed <= 0.0 or duck_speed >= run_speed:
		errors.append("duck_speed must be greater than 0 and slower than run_speed")
	if gravity <= 0.0:
		errors.append("gravity must be greater than 0")
	if max_fall_speed <= 0.0:
		errors.append("max_fall_speed must be greater than 0")
	if jump_velocity <= 0.0 or double_jump_velocity <= 0.0:
		errors.append("jump velocities must be greater than 0")
	if max_jumps < 1:
		errors.append("max_jumps must be at least 1")
	if grace_time < 0.0:
		errors.append("grace_time must not be negative")
	if body_width <= 0.0 or ducking_height <= 0.0 or standing_height <= ducking_height:
		errors.append("body sizes must be positive and standing_height greater than ducking_height")
	if tile_size < 1:
		errors.append("tile_size must be at least 1")
	return errors
