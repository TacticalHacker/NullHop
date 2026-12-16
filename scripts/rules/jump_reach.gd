class_name JumpReach
extends RefCounted
## How high and how far the character's jumps go, derived from MovementSettings.
##
## Used by CourseValidator to prove every obstacle is passable (FR-015), so a retune
## of the settings can never silently make the course impossible. Distances are in px
## and assume level ground and the fixed run speed. They ignore the fall-speed cap,
## which a jump this short never reaches.

const _TIMING_SAMPLES: int = 2000


## Height of a single jump's highest point above the takeoff level.
static func apex_height(s: MovementSettings) -> float:
	return (s.jump_velocity * s.jump_velocity) / (2.0 * s.gravity)


## Seconds a single jump spends in the air, landing at the takeoff level.
static func single_jump_air_time(s: MovementSettings) -> float:
	return 2.0 * s.jump_velocity / s.gravity


## Horizontal distance of a single jump landing at the takeoff level.
static func single_jump_reach(s: MovementSettings) -> float:
	return s.run_speed * single_jump_air_time(s)


## Largest horizontal distance of a double jump landing at the takeoff level,
## over every moment at which the second jump could be pressed.
static func double_jump_reach(s: MovementSettings) -> float:
	var first_air_time: float = single_jump_air_time(s)
	if s.max_jumps < 2:
		return single_jump_reach(s)
	var best: float = first_air_time
	for i in _TIMING_SAMPLES:
		# Second press at time t1 into the first jump, at height h1.
		var t1: float = first_air_time * float(i) / float(_TIMING_SAMPLES)
		var h1: float = s.jump_velocity * t1 - 0.5 * s.gravity * t1 * t1
		var v2: float = s.double_jump_velocity
		var t2: float = (v2 + sqrt(v2 * v2 + 2.0 * s.gravity * h1)) / s.gravity
		best = maxf(best, t1 + t2)
	return s.run_speed * best


## Horizontal distance over which a single jump stays above the given height.
## Zero when the jump never gets that high.
static func clear_length_over(s: MovementSettings, height: float) -> float:
	var discriminant: float = s.jump_velocity * s.jump_velocity - 2.0 * s.gravity * height
	if discriminant <= 0.0:
		return 0.0
	return s.run_speed * 2.0 * sqrt(discriminant) / s.gravity
