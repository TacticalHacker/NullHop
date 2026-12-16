class_name TestPlayerAnimation
extends GdUnitTestSuite
## Which pose the player sprite shows.


func test_standing_still_is_idle() -> void:
	assert_str(String(PlayerAnimation.pick(true, Vector2.ZERO, false))).is_equal("idle")


func test_moving_on_the_floor_is_running() -> void:
	assert_str(String(PlayerAnimation.pick(true, Vector2(200.0, 0.0), false))).is_equal("run")
	assert_str(String(PlayerAnimation.pick(true, Vector2(-200.0, 0.0), false))).is_equal("run")


func test_rising_is_a_jump_and_falling_is_a_fall() -> void:
	assert_str(String(PlayerAnimation.pick(false, Vector2(0.0, -150.0), false))).is_equal("jump")
	assert_str(String(PlayerAnimation.pick(false, Vector2(0.0, 150.0), false))).is_equal("fall")


func test_ducking_wins_over_running_and_standing() -> void:
	assert_str(String(PlayerAnimation.pick(true, Vector2.ZERO, true))).is_equal("duck")
	assert_str(String(PlayerAnimation.pick(true, Vector2(100.0, 0.0), true))).is_equal("duck")


func test_every_animation_has_frames_inside_the_sheet_and_a_speed() -> void:
	for name: StringName in PlayerAnimation.FRAMES:
		assert_bool(PlayerAnimation.FPS.has(name)).is_true()
		for frame: int in PlayerAnimation.FRAMES[name]:
			assert_int(frame).is_between(0, PlayerAnimation.SHEET_FRAME_COUNT - 1)
