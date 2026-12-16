class_name TestPlayerMotion
extends GdUnitTestSuite
## Rules for run speed, jump, double jump and duck.
## Covers FR-001 to FR-009 and SC-001 to SC-003 of specs/001-player-movement-obstacles.

const DT: float = 1.0 / 240.0

var _settings: MovementSettings
var _motion: PlayerMotion


func before_test() -> void:
	_settings = MovementSettings.new()
	_motion = PlayerMotion.new(_settings)


# --- helpers ----------------------------------------------------------------

## One step on the floor with room to stand, no jump, duck or movement unless given.
func _floor_step(axis: float = 0.0, duck: bool = false, headroom: bool = true) -> Vector2:
	return _motion.step(axis, false, duck, true, headroom, DT)


## One airborne step.
func _air_step(jump: bool = false, duck: bool = false) -> Vector2:
	return _motion.step(0.0, jump, duck, false, true, DT)


## Presses jump on the floor and returns the velocity of that frame.
func _ground_jump() -> Vector2:
	return _motion.step(0.0, true, false, true, true, DT)


## Advances airborne frames without input.
func _fall_frames(frames: int) -> void:
	for i in frames:
		_air_step()


## Runs one full jump from the floor with a held axis and returns the apex height in px.
func _jump_apex(axis: float) -> float:
	var height: float = 0.0
	var apex: float = 0.0
	var velocity: Vector2 = _motion.step(axis, true, false, true, true, DT)
	for i in 4000:
		height -= velocity.y * DT
		apex = maxf(apex, height)
		if height <= 0.0 and velocity.y > 0.0:
			break
		velocity = _motion.step(axis, false, false, false, true, DT)
	# Touch down so the next jump starts from a landed character.
	_motion.step(0.0, false, false, true, true, DT)
	return apex


# --- FR-001, FR-002, SC-001: fixed run speed ---------------------------------

func test_holding_a_direction_moves_at_exactly_run_speed() -> void:
	assert_float(_floor_step(1.0).x).is_equal(_settings.run_speed)
	assert_float(_floor_step(-1.0).x).is_equal(-_settings.run_speed)


func test_releasing_the_direction_stops_at_once() -> void:
	_floor_step(1.0)
	assert_float(_floor_step(0.0).x).is_equal(0.0)


func test_speed_never_depends_on_how_long_or_how_far_the_input_is_held() -> void:
	var first: float = _floor_step(1.0).x
	for i in 500:
		_floor_step(1.0)
	assert_float(_floor_step(1.0).x).is_equal(first)
	# A half-pushed stick or partial touch still gives the full fixed speed.
	assert_float(_floor_step(0.3).x).is_equal(_settings.run_speed)


# --- FR-006, FR-007: ducking ---------------------------------------------------

func test_holding_duck_on_the_floor_ducks_and_uses_duck_speed() -> void:
	var velocity: Vector2 = _floor_step(1.0, true)
	assert_bool(_motion.ducking).is_true()
	assert_float(velocity.x).is_equal(_settings.duck_speed)
	assert_float(_motion.body_height()).is_equal(_settings.ducking_height)


func test_releasing_duck_with_room_stands_up() -> void:
	_floor_step(0.0, true)
	_floor_step(0.0, false, true)
	assert_bool(_motion.ducking).is_false()
	assert_float(_motion.body_height()).is_equal(_settings.standing_height)


func test_duck_in_the_air_is_ignored() -> void:
	_ground_jump()
	_air_step(false, true)
	assert_bool(_motion.ducking).is_false()


func test_duck_held_through_a_jump_lands_ducked() -> void:
	_floor_step(0.0, true)
	_motion.step(0.0, true, true, true, true, DT)
	_air_step(false, true)
	assert_bool(_motion.ducking).is_false()
	# Fall until moving downward, then land with duck still held.
	_fall_frames(200)
	_motion.step(0.0, false, true, true, true, DT)
	assert_bool(_motion.ducking).is_true()


# --- FR-008: no standing up without room ----------------------------------------

func test_stays_ducked_while_there_is_no_room_to_stand() -> void:
	_floor_step(0.0, true)
	_floor_step(0.0, false, false)
	assert_bool(_motion.ducking).is_true()
	_floor_step(0.0, false, true)
	assert_bool(_motion.ducking).is_false()


func test_jump_is_ignored_while_ducked_without_room() -> void:
	_floor_step(0.0, true)
	var velocity: Vector2 = _motion.step(0.0, true, false, true, false, DT)
	assert_float(velocity.y).is_equal(0.0)
	assert_int(_motion.jumps_left).is_equal(_settings.max_jumps)


func test_jump_from_a_duck_with_room_stands_and_jumps() -> void:
	_floor_step(0.0, true)
	var velocity: Vector2 = _motion.step(0.0, true, true, true, true, DT)
	assert_float(velocity.y).is_less(-300.0)
	assert_bool(_motion.ducking).is_false()


# --- FR-003, SC-002: fixed jump height --------------------------------------------

func test_every_jump_reaches_the_same_height() -> void:
	var first: float = _jump_apex(0.0)
	var second: float = _jump_apex(0.0)
	var while_running: float = _jump_apex(1.0)
	assert_float(second).is_equal_approx(first, 0.001)
	assert_float(while_running).is_equal_approx(first, 0.001)


func test_jump_height_matches_the_settings() -> void:
	# v^2 / 2g = 36.1 px for the defaults; the 240 Hz step loses under 1 px.
	var expected: float = (_settings.jump_velocity * _settings.jump_velocity) / (2.0 * _settings.gravity)
	assert_float(_jump_apex(0.0)).is_equal_approx(expected, 1.0)


# --- FR-004, FR-005, SC-003: two jumps, restored on landing ---------------------------

func test_a_second_press_in_the_air_jumps_again() -> void:
	_ground_jump()
	_fall_frames(20)
	var velocity: Vector2 = _air_step(true)
	assert_float(velocity.y).is_less(-250.0)
	assert_int(_motion.jumps_left).is_equal(0)


func test_a_third_press_in_the_same_airtime_does_nothing() -> void:
	_ground_jump()
	_fall_frames(20)
	_air_step(true)
	_fall_frames(20)
	var before: float = _motion.velocity_y
	var velocity: Vector2 = _air_step(true)
	# Only gravity acted: no impulse.
	assert_float(velocity.y).is_equal_approx(before + _settings.gravity * DT, 0.001)
	assert_int(_motion.jumps_left).is_equal(0)


func test_pressing_jump_every_frame_never_gives_more_than_two_jumps() -> void:
	# Stress case: jump "pressed" on every airborne frame.
	var impulses: int = 1  # the ground jump
	_ground_jump()
	var jumps_left: int = _motion.jumps_left
	var spent_at_frame: int = -1
	var previous: float = _motion.velocity_y
	for frame in 1000:
		var velocity: Vector2 = _motion.step(0.0, true, false, false, true, DT)
		if _motion.jumps_left < jumps_left:
			impulses += 1
			jumps_left = _motion.jumps_left
			spent_at_frame = frame
		elif spent_at_frame >= 0:
			# After the last jump only gravity may change the vertical speed.
			assert_float(velocity.y).is_greater_equal(previous)
		previous = velocity.y
	assert_int(impulses).is_equal(_settings.max_jumps)


func test_both_jumps_return_on_landing() -> void:
	_ground_jump()
	_fall_frames(20)
	_air_step(true)
	assert_int(_motion.jumps_left).is_equal(0)
	# Fall until moving downward, then touch the floor.
	_fall_frames(200)
	_motion.step(0.0, false, false, true, true, DT)
	assert_int(_motion.jumps_left).is_equal(_settings.max_jumps)


# --- FR-009: grace period after leaving a ledge --------------------------------------

func test_jump_still_works_just_after_leaving_a_ledge() -> void:
	_floor_step()
	for i in 5:  # about 0.02 s, inside the 0.10 s grace period
		_air_step()
	var velocity: Vector2 = _air_step(true)
	# A full ground jump, not the weaker air jump.
	assert_float(velocity.y).is_less(-320.0)


func test_the_grace_period_ends() -> void:
	_floor_step()
	_fall_frames(int(_settings.grace_time / DT) + 10)
	var velocity: Vector2 = _air_step(true)
	# Only the air jump is left.
	assert_float(velocity.y).is_greater(-310.0)
	assert_float(velocity.y).is_less(-250.0)


func test_walking_off_a_ledge_never_allows_more_than_two_jumps() -> void:
	_floor_step()
	_fall_frames(int(_settings.grace_time / DT) + 10)
	_air_step(true)
	assert_int(_motion.jumps_left).is_equal(0)
	_fall_frames(20)
	var before: float = _motion.velocity_y
	var velocity: Vector2 = _air_step(true)
	assert_float(velocity.y).is_equal_approx(before + _settings.gravity * DT, 0.001)


# --- gravity ------------------------------------------------------------------------

func test_fall_speed_is_capped() -> void:
	_air_step()
	for i in 4000:
		_air_step()
	assert_float(_motion.velocity_y).is_equal(_settings.max_fall_speed)


# --- settings -------------------------------------------------------------------------

func test_default_settings_are_consistent() -> void:
	assert_array(_settings.validate()).is_empty()


func test_inconsistent_settings_are_reported() -> void:
	_settings.duck_speed = _settings.run_speed
	assert_array(_settings.validate()).is_not_empty()
