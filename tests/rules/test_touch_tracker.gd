class_name TestTouchTracker
extends GdUnitTestSuite
## Fingers in, pressed actions out (FR-003 to FR-008, SC-003 of specs/002-touch-controls).

const SIZE: float = 60.0

var _tracker: TouchTracker
var _rects: Dictionary


func before_test() -> void:
	# Four square buttons along the bottom: left, right ... jump, duck.
	_rects = {
		TouchLayout.LEFT: Rect2(Vector2(10.0, 280.0), Vector2(SIZE, SIZE)),
		TouchLayout.RIGHT: Rect2(Vector2(70.0, 280.0), Vector2(SIZE, SIZE)),
		TouchLayout.DUCK: Rect2(Vector2(600.0, 280.0), Vector2(SIZE, SIZE)),
		TouchLayout.JUMP: Rect2(Vector2(660.0, 280.0), Vector2(SIZE, SIZE)),
	}
	_tracker = TouchTracker.new()
	_tracker.set_rects(_rects)


func _centre(action: StringName) -> Vector2:
	return (_rects[action] as Rect2).get_center()


func _sorted(names: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for n in names:
		out.append(String(n))
	out.sort()
	return out


# --- pressing and releasing -----------------------------------------------------------------------------------------

func test_a_touch_presses_the_button_under_it() -> void:
	_tracker.touch(0, _centre(TouchLayout.RIGHT))
	assert_bool(_tracker.is_pressed(TouchLayout.RIGHT)).is_true()
	assert_bool(_tracker.is_pressed(TouchLayout.LEFT)).is_false()


func test_lifting_the_finger_releases_the_button() -> void:
	_tracker.touch(0, _centre(TouchLayout.RIGHT))
	_tracker.release(0)
	assert_bool(_tracker.is_pressed(TouchLayout.RIGHT)).is_false()


func test_every_button_can_be_pressed() -> void:
	for action in _rects:
		_tracker.touch(5, _centre(action))
		assert_bool(_tracker.is_pressed(action)).is_true()
		_tracker.release(5)
		assert_bool(_tracker.is_pressed(action)).is_false()


# --- FR-005, FR-006: sliding ----------------------------------------------------------------------------------------------

func test_sliding_from_one_button_to_another_swaps_them() -> void:
	_tracker.touch(0, _centre(TouchLayout.LEFT))
	_tracker.touch(0, _centre(TouchLayout.RIGHT))
	assert_bool(_tracker.is_pressed(TouchLayout.LEFT)).is_false()
	assert_bool(_tracker.is_pressed(TouchLayout.RIGHT)).is_true()


func test_sliding_off_a_button_releases_it() -> void:
	_tracker.touch(0, _centre(TouchLayout.LEFT))
	_tracker.touch(0, Vector2(300.0, 100.0))
	assert_bool(_tracker.is_pressed(TouchLayout.LEFT)).is_false()


func test_a_touch_that_starts_off_the_buttons_then_slides_on_presses_the_button() -> void:
	_tracker.touch(0, Vector2(300.0, 100.0))
	assert_array(_tracker.pressed_actions()).is_empty()
	_tracker.touch(0, _centre(TouchLayout.JUMP))
	assert_bool(_tracker.is_pressed(TouchLayout.JUMP)).is_true()


# --- FR-008: touches away from the buttons ---------------------------------------------------------------------------------

func test_touches_away_from_the_buttons_do_nothing() -> void:
	_tracker.touch(0, Vector2(300.0, 100.0))
	_tracker.touch(1, Vector2(5.0, 5.0))
	assert_array(_tracker.pressed_actions()).is_empty()


# --- FR-004: several fingers ------------------------------------------------------------------------------------------------

func test_three_fingers_press_three_buttons() -> void:
	_tracker.touch(0, _centre(TouchLayout.RIGHT))
	_tracker.touch(1, _centre(TouchLayout.JUMP))
	_tracker.touch(2, _centre(TouchLayout.DUCK))
	assert_array(_sorted(_tracker.pressed_actions())).is_equal(["duck", "jump", "move_right"])


func test_two_fingers_on_one_button_keep_it_pressed_until_the_last_lifts() -> void:
	_tracker.touch(0, _centre(TouchLayout.JUMP))
	_tracker.touch(1, _centre(TouchLayout.JUMP))
	_tracker.release(0)
	assert_bool(_tracker.is_pressed(TouchLayout.JUMP)).is_true()
	_tracker.release(1)
	assert_bool(_tracker.is_pressed(TouchLayout.JUMP)).is_false()


func test_left_and_right_can_be_held_together() -> void:
	_tracker.touch(0, _centre(TouchLayout.LEFT))
	_tracker.touch(1, _centre(TouchLayout.RIGHT))
	assert_bool(_tracker.is_pressed(TouchLayout.LEFT)).is_true()
	assert_bool(_tracker.is_pressed(TouchLayout.RIGHT)).is_true()


func test_releasing_an_unknown_finger_changes_nothing() -> void:
	_tracker.touch(0, _centre(TouchLayout.RIGHT))
	_tracker.release(99)
	assert_bool(_tracker.is_pressed(TouchLayout.RIGHT)).is_true()


# --- FR-007: interruptions -----------------------------------------------------------------------------------------------------

func test_clear_releases_every_button() -> void:
	_tracker.touch(0, _centre(TouchLayout.RIGHT))
	_tracker.touch(1, _centre(TouchLayout.JUMP))
	_tracker.clear()
	assert_array(_tracker.pressed_actions()).is_empty()


func test_a_finger_that_is_released_after_a_clear_is_harmless() -> void:
	_tracker.touch(0, _centre(TouchLayout.RIGHT))
	_tracker.clear()
	_tracker.release(0)
	assert_array(_tracker.pressed_actions()).is_empty()


# --- layout changes (the screen turns) -------------------------------------------------------------------------------------------

func test_a_new_layout_re_evaluates_fingers_that_are_still_down() -> void:
	_tracker.touch(0, _centre(TouchLayout.RIGHT))
	var moved: Dictionary = {TouchLayout.LEFT: Rect2(Vector2(500.0, 100.0), Vector2(SIZE, SIZE))}
	_tracker.set_rects(moved)
	assert_bool(_tracker.is_pressed(TouchLayout.RIGHT)).is_false()
	assert_bool(_tracker.is_pressed(TouchLayout.LEFT)).is_false()
	_tracker.touch(0, Vector2(520.0, 120.0))
	assert_bool(_tracker.is_pressed(TouchLayout.LEFT)).is_true()


# --- reporting changes so each is applied once ------------------------------------------------------------------------------------

func test_a_press_is_reported_once() -> void:
	_tracker.touch(0, _centre(TouchLayout.JUMP))
	var first: Dictionary = _tracker.pop_changes()
	assert_array(first["pressed"]).has_size(1)
	assert_array(first["released"]).is_empty()
	_tracker.touch(0, _centre(TouchLayout.JUMP) + Vector2(2.0, 2.0))
	var second: Dictionary = _tracker.pop_changes()
	assert_array(second["pressed"]).is_empty()
	assert_array(second["released"]).is_empty()


func test_a_release_is_reported_once() -> void:
	_tracker.touch(0, _centre(TouchLayout.JUMP))
	_tracker.pop_changes()
	_tracker.release(0)
	var changes: Dictionary = _tracker.pop_changes()
	assert_array(changes["released"]).has_size(1)
	assert_array(_tracker.pop_changes()["released"]).is_empty()


func test_each_new_touch_on_jump_is_a_fresh_press() -> void:
	# Three quick taps must be three presses, never one long hold.
	var presses: int = 0
	for tap in 3:
		_tracker.touch(0, _centre(TouchLayout.JUMP))
		presses += (_tracker.pop_changes()["pressed"] as Array).size()
		_tracker.release(0)
		_tracker.pop_changes()
	assert_int(presses).is_equal(3)


func test_sliding_between_buttons_reports_one_release_and_one_press() -> void:
	_tracker.touch(0, _centre(TouchLayout.LEFT))
	_tracker.pop_changes()
	_tracker.touch(0, _centre(TouchLayout.RIGHT))
	var changes: Dictionary = _tracker.pop_changes()
	assert_array(_sorted(changes["released"])).is_equal(["move_left"])
	assert_array(_sorted(changes["pressed"])).is_equal(["move_right"])
