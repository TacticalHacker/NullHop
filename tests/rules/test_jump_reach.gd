class_name TestJumpReach
extends GdUnitTestSuite
## How high and how far a jump goes, derived from MovementSettings (SC-002, FR-015).

var _settings: MovementSettings


func before_test() -> void:
	_settings = MovementSettings.new()


func test_apex_height_with_default_settings_is_about_two_tiles() -> void:
	assert_float(JumpReach.apex_height(_settings)).is_equal_approx(36.1, 0.1)


func test_single_jump_reach_with_default_settings() -> void:
	assert_float(JumpReach.single_jump_reach(_settings)).is_equal_approx(85.0, 0.5)


func test_double_jump_goes_further_than_a_single_jump() -> void:
	assert_float(JumpReach.double_jump_reach(_settings)).is_greater(JumpReach.single_jump_reach(_settings))


func test_best_timed_double_jump_reach_with_default_settings() -> void:
	assert_float(JumpReach.double_jump_reach(_settings)).is_equal_approx(160.0, 2.0)


func test_with_one_allowed_jump_the_double_jump_adds_nothing() -> void:
	_settings.max_jumps = 1
	assert_float(JumpReach.double_jump_reach(_settings)).is_equal(JumpReach.single_jump_reach(_settings))


func test_reach_grows_with_run_speed() -> void:
	var before: float = JumpReach.double_jump_reach(_settings)
	_settings.run_speed = 260.0
	assert_float(JumpReach.double_jump_reach(_settings)).is_greater(before)


func test_clear_length_over_a_low_spike() -> void:
	assert_float(JumpReach.clear_length_over(_settings, 12.0)).is_equal_approx(69.5, 0.3)


func test_clear_length_shrinks_as_the_height_rises() -> void:
	var low: float = JumpReach.clear_length_over(_settings, 6.0)
	var high: float = JumpReach.clear_length_over(_settings, 30.0)
	assert_float(high).is_less(low)


func test_nothing_is_cleared_above_the_apex() -> void:
	assert_float(JumpReach.clear_length_over(_settings, JumpReach.apex_height(_settings) + 1.0)).is_equal(0.0)
