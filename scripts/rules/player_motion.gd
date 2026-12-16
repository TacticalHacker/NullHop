class_name PlayerMotion
extends RefCounted
## Movement rules for the player: fixed-speed run, jump, double jump, duck.
##
## Pure logic with no scene-tree dependency. The Player scene script feeds it the
## input and physics facts for each physics frame and applies the velocity it returns.
## State machine and rules: specs/001-player-movement-obstacles/data-model.md.

var settings: MovementSettings
## True while the body is at ducking height.
var ducking: bool = false
## Jumps still available before the next landing.
var jumps_left: int = 0
## Time left in which a ground jump still works after leaving the floor.
var grace_left: float = 0.0
## Vertical velocity in px/s. Positive is downward, as in Godot.
var velocity_y: float = 0.0


func _init(p_settings: MovementSettings = null) -> void:
	settings = p_settings if p_settings != null else MovementSettings.new()
	jumps_left = settings.max_jumps
	grace_left = settings.grace_time


## Current body height in px, for sizing the collision shape and the visual.
func body_height() -> float:
	return settings.ducking_height if ducking else settings.standing_height


## Advances one physics frame and returns the velocity to apply.
##
## axis: horizontal input. Only its sign matters: speed is fixed.
## jump_pressed: true on the frame of a fresh press only (never while held).
## duck_held: true while the duck input is held.
## on_floor: whether the body is touching the floor.
## has_headroom: whether there is room to stand at full height.
func step(
	axis: float,
	jump_pressed: bool,
	duck_held: bool,
	on_floor: bool,
	has_headroom: bool,
	delta: float
) -> Vector2:
	# A body still moving upward has not landed, whatever the floor check says.
	var grounded: bool = on_floor and velocity_y >= 0.0

	if grounded:
		jumps_left = settings.max_jumps
		grace_left = settings.grace_time
		velocity_y = 0.0
	else:
		grace_left = maxf(grace_left - delta, 0.0)
		if grace_left <= 0.0 and jumps_left >= settings.max_jumps:
			# Walked off a ledge without jumping: the ground jump is spent, so the
			# character still gets no more than max_jumps jumps between landings.
			jumps_left = settings.max_jumps - 1

	# Ducking only starts on the floor. A ducked body stays ducked until it can stand.
	if grounded:
		ducking = duck_held or (ducking and not has_headroom)
	else:
		ducking = ducking and not has_headroom

	var blocked: bool = ducking and not has_headroom
	if jump_pressed and not blocked:
		if grounded or grace_left > 0.0:
			velocity_y = -settings.jump_velocity
			jumps_left = settings.max_jumps - 1
			grace_left = 0.0
			ducking = false
		elif jumps_left > 0:
			velocity_y = -settings.double_jump_velocity
			jumps_left -= 1

	if not grounded or velocity_y < 0.0:
		velocity_y = minf(velocity_y + settings.gravity * delta, settings.max_fall_speed)

	var speed: float = settings.duck_speed if ducking else settings.run_speed
	return Vector2(signf(axis) * speed, velocity_y)
