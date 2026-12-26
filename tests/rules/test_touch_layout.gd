class_name TestTouchLayout
extends GdUnitTestSuite
## Where the four touch buttons sit, how big they are, and when they show
## (FR-001, FR-009, FR-010, FR-013 to FR-015, SC-005, SC-007 of specs/002-touch-controls).

const UNITS_PER_MM: float = 5.6  # a typical phone: 360 game units for about 64 mm of screen height
const VIEW: Vector2 = Vector2(800.0, 360.0)  # a 20:9 phone, in game units

var _safe: Rect2


func before_test() -> void:
	_safe = Rect2(Vector2.ZERO, VIEW)


func _actions() -> Array[StringName]:
	return [TouchLayout.LEFT, TouchLayout.RIGHT, TouchLayout.JUMP, TouchLayout.DUCK]


# --- FR-001, FR-009: four buttons, left pair on the left, right pair on the right -----------

func test_there_are_exactly_four_buttons() -> void:
	var rects: Dictionary = TouchLayout.button_rects(_safe, UNITS_PER_MM)
	assert_int(rects.size()).is_equal(4)
	for action in _actions():
		assert_bool(rects.has(action)).is_true()


func test_direction_buttons_are_on_the_left_and_jump_duck_on_the_right() -> void:
	var rects: Dictionary = TouchLayout.button_rects(_safe, UNITS_PER_MM)
	var middle: float = VIEW.x * 0.5
	assert_float((rects[TouchLayout.LEFT] as Rect2).end.x).is_less(middle)
	assert_float((rects[TouchLayout.RIGHT] as Rect2).end.x).is_less(middle)
	assert_float((rects[TouchLayout.JUMP] as Rect2).position.x).is_greater(middle)
	assert_float((rects[TouchLayout.DUCK] as Rect2).position.x).is_greater(middle)


func test_buttons_sit_along_the_bottom_corners() -> void:
	var rects: Dictionary = TouchLayout.button_rects(_safe, UNITS_PER_MM)
	for action in _actions():
		assert_float((rects[action] as Rect2).position.y).is_greater(VIEW.y * 0.5)


func test_jump_is_the_outermost_button_on_the_right() -> void:
	var rects: Dictionary = TouchLayout.button_rects(_safe, UNITS_PER_MM)
	assert_float((rects[TouchLayout.JUMP] as Rect2).position.x).is_greater((rects[TouchLayout.DUCK] as Rect2).position.x)


# --- FR-010: size and overlap --------------------------------------------------------------------

func test_every_button_is_at_least_nine_millimetres() -> void:
	var rects: Dictionary = TouchLayout.button_rects(_safe, UNITS_PER_MM)
	for action in _actions():
		var rect: Rect2 = rects[action]
		assert_float(minf(rect.size.x, rect.size.y)).is_greater_equal(TouchLayout.MIN_BUTTON_MM * UNITS_PER_MM)


func test_buttons_are_square() -> void:
	var rects: Dictionary = TouchLayout.button_rects(_safe, UNITS_PER_MM)
	for action in _actions():
		var rect: Rect2 = rects[action]
		assert_float(rect.size.x).is_equal_approx(rect.size.y, 0.001)


func test_no_two_buttons_overlap() -> void:
	var rects: Dictionary = TouchLayout.button_rects(_safe, UNITS_PER_MM)
	var names: Array[StringName] = _actions()
	for i in names.size():
		for j in range(i + 1, names.size()):
			assert_bool((rects[names[i]] as Rect2).intersects(rects[names[j]])).is_false()


func test_a_tiny_screen_still_gets_nine_millimetre_buttons() -> void:
	var small: Rect2 = Rect2(Vector2.ZERO, Vector2(320.0, 100.0))
	var rects: Dictionary = TouchLayout.button_rects(small, UNITS_PER_MM)
	for action in _actions():
		assert_float((rects[action] as Rect2).size.x).is_greater_equal(TouchLayout.MIN_BUTTON_MM * UNITS_PER_MM)


func test_buttons_shrink_to_leave_room_on_a_short_screen() -> void:
	var short: Rect2 = Rect2(Vector2.ZERO, Vector2(640.0, 160.0))
	var tall: Dictionary = TouchLayout.button_rects(_safe, UNITS_PER_MM)
	var squat: Dictionary = TouchLayout.button_rects(short, UNITS_PER_MM)
	assert_float((squat[TouchLayout.JUMP] as Rect2).size.x).is_less_equal((tall[TouchLayout.JUMP] as Rect2).size.x)


# --- FR-013: screens of different shapes, notches and rounded corners -----------------------------------------

func test_all_buttons_stay_inside_the_safe_area() -> void:
	var notched: Rect2 = Rect2(Vector2(48.0, 0.0), Vector2(704.0, 340.0))
	var rects: Dictionary = TouchLayout.button_rects(notched, UNITS_PER_MM)
	for action in _actions():
		var rect: Rect2 = rects[action]
		assert_bool(notched.encloses(rect)).is_true()


func test_buttons_do_not_overlap_from_16_9_to_20_9() -> void:
	for width in [640.0, 693.0, 720.0, 800.0]:
		var rects: Dictionary = TouchLayout.button_rects(Rect2(Vector2.ZERO, Vector2(width, 360.0)), UNITS_PER_MM)
		var names: Array[StringName] = _actions()
		for i in names.size():
			assert_bool(Rect2(Vector2.ZERO, Vector2(width, 360.0)).encloses(rects[names[i]])).is_true()
			for j in range(i + 1, names.size()):
				assert_bool((rects[names[i]] as Rect2).intersects(rects[names[j]])).is_false()


# --- hit areas ---------------------------------------------------------------------------------------------

func test_hit_areas_contain_their_buttons() -> void:
	var rects: Dictionary = TouchLayout.button_rects(_safe, UNITS_PER_MM)
	var hits: Dictionary = TouchLayout.hit_rects(rects, UNITS_PER_MM)
	for action in _actions():
		assert_bool((hits[action] as Rect2).encloses(rects[action])).is_true()


func test_hit_areas_never_overlap() -> void:
	var hits: Dictionary = TouchLayout.hit_rects(TouchLayout.button_rects(_safe, UNITS_PER_MM), UNITS_PER_MM)
	var names: Array[StringName] = _actions()
	for i in names.size():
		for j in range(i + 1, names.size()):
			# Neighbours touch along an edge; allow for the last float digit.
			var shared: Rect2 = (hits[names[i]] as Rect2).intersection(hits[names[j]])
			assert_float(shared.get_area()).is_less(0.01)


func test_the_gap_between_left_and_right_belongs_to_one_of_them() -> void:
	var rects: Dictionary = TouchLayout.button_rects(_safe, UNITS_PER_MM)
	var hits: Dictionary = TouchLayout.hit_rects(rects, UNITS_PER_MM)
	var left: Rect2 = rects[TouchLayout.LEFT]
	var right: Rect2 = rects[TouchLayout.RIGHT]
	var gap: float = right.position.x - left.end.x
	# A point nearer the left button, and one nearer the right: each belongs to exactly one.
	for fraction in [0.25, 0.75]:
		var in_gap: Vector2 = Vector2(left.end.x + gap * fraction, left.get_center().y)
		var owners: int = 0
		for action in _actions():
			if (hits[action] as Rect2).has_point(in_gap):
				owners += 1
		assert_int(owners).is_equal(1)


func test_a_point_far_from_every_button_hits_nothing() -> void:
	var hits: Dictionary = TouchLayout.hit_rects(TouchLayout.button_rects(_safe, UNITS_PER_MM), UNITS_PER_MM)
	for action in _actions():
		assert_bool((hits[action] as Rect2).has_point(Vector2(VIEW.x * 0.5, 40.0))).is_false()


# --- units and safe area --------------------------------------------------------------------------------------

func test_units_per_millimetre_from_density() -> void:
	# 254 dpi is 10 px per mm; at 2 screen px per game unit that is 5 units per mm.
	assert_float(TouchLayout.units_per_mm(254.0, 2.0)).is_equal_approx(5.0, 0.001)


func test_units_per_millimetre_survives_bad_input() -> void:
	assert_float(TouchLayout.units_per_mm(0.0, 2.0)).is_greater(0.0)
	assert_float(TouchLayout.units_per_mm(254.0, 0.0)).is_greater(0.0)


func test_safe_area_is_converted_to_game_units() -> void:
	var safe: Rect2 = TouchLayout.safe_area_in_units(Rect2(150.0, 0.0, 2100.0, 1080.0), 3.0, VIEW)
	assert_float(safe.position.x).is_equal_approx(50.0, 0.001)
	assert_float(safe.size.x).is_equal_approx(700.0, 0.001)
	assert_float(safe.size.y).is_equal_approx(360.0, 0.001)


func test_an_empty_safe_area_falls_back_to_the_whole_screen() -> void:
	var safe: Rect2 = TouchLayout.safe_area_in_units(Rect2(), 3.0, VIEW)
	assert_bool(safe.is_equal_approx(Rect2(Vector2.ZERO, VIEW))).is_true()


func test_a_safe_area_larger_than_the_window_is_clipped_to_it() -> void:
	var safe: Rect2 = TouchLayout.safe_area_in_units(Rect2(-100.0, -50.0, 5000.0, 3000.0), 3.0, VIEW)
	assert_bool(Rect2(Vector2.ZERO, VIEW).encloses(safe)).is_true()


# --- Web build on phones (iPhone web app): density and safe area from the browser ---------------

func test_mobile_web_density_follows_the_pixel_ratio() -> void:
	# An iPhone reports 3 screen px per CSS px; at 160 CSS px per inch that is 480 dpi.
	assert_float(TouchLayout.mobile_web_dpi(3.0)).is_equal_approx(480.0, 0.001)


func test_mobile_web_density_survives_a_missing_pixel_ratio() -> void:
	assert_float(TouchLayout.mobile_web_dpi(0.0)).is_equal_approx(TouchLayout.MOBILE_WEB_CSS_PX_PER_INCH, 0.001)


func test_mobile_web_buttons_keep_their_size_in_millimetres() -> void:
	# iPhone landscape: 2532 x 1170 screen px at a pixel ratio of 3, game view 780 x 360 units.
	var px_per_unit: float = 1170.0 / 360.0
	var per_mm: float = TouchLayout.units_per_mm(TouchLayout.mobile_web_dpi(3.0), px_per_unit)
	var rects: Dictionary = TouchLayout.button_rects(Rect2(0.0, 0.0, 780.0, 360.0), per_mm)
	var size_mm: float = (rects[TouchLayout.JUMP] as Rect2).size.x / per_mm
	assert_float(size_mm).is_equal_approx(TouchLayout.BUTTON_MM, 0.01)


func test_browser_insets_become_a_safe_area_in_window_pixels() -> void:
	# Landscape iPhone with the notch on the left: 47 CSS px left and right, 21 at the bottom.
	var safe: Rect2 = TouchLayout.safe_area_from_insets(Vector2(2532.0, 1170.0), [47, 0, 47, 21], 3.0)
	assert_float(safe.position.x).is_equal_approx(141.0, 0.001)
	assert_float(safe.position.y).is_equal_approx(0.0, 0.001)
	assert_float(safe.size.x).is_equal_approx(2532.0 - 282.0, 0.001)
	assert_float(safe.size.y).is_equal_approx(1170.0 - 63.0, 0.001)


func test_missing_or_odd_browser_insets_fall_back_to_the_whole_window() -> void:
	var whole := Rect2(0.0, 0.0, 2532.0, 1170.0)
	assert_bool(TouchLayout.safe_area_from_insets(whole.size, [], 3.0).is_equal_approx(whole)).is_true()
	assert_bool(TouchLayout.safe_area_from_insets(whole.size, [0, 0, 0, 0], 0.0).is_equal_approx(whole)).is_true()
	assert_bool(TouchLayout.safe_area_from_insets(whole.size, [2000, 0, 2000, 0], 3.0).is_equal_approx(whole)).is_true()


func test_negative_browser_insets_count_as_none() -> void:
	var safe: Rect2 = TouchLayout.safe_area_from_insets(Vector2(1000.0, 500.0), [-5, -5, 0, 0], 2.0)
	assert_bool(safe.is_equal_approx(Rect2(0.0, 0.0, 1000.0, 500.0))).is_true()


# --- FR-014, FR-015: when the buttons show --------------------------------------------------------------------

func test_buttons_show_on_a_touchscreen() -> void:
	assert_bool(TouchLayout.should_show(true, false, false)).is_true()


func test_buttons_show_on_a_mobile_build_even_if_no_touchscreen_is_reported() -> void:
	assert_bool(TouchLayout.should_show(false, true, false)).is_true()


func test_buttons_are_hidden_on_a_computer() -> void:
	assert_bool(TouchLayout.should_show(false, false, false)).is_false()


func test_the_testing_option_forces_the_buttons_on() -> void:
	assert_bool(TouchLayout.should_show(false, false, true)).is_true()
