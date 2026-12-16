class_name TestCourseValidator
extends GdUnitTestSuite
## Proves a course can be passed (FR-014, FR-015). Each check is tested on its own.

var _settings: MovementSettings


func before_test() -> void:
	_settings = MovementSettings.new()


## A small layout that satisfies checks 1 to 5.
func _good() -> CourseLayout:
	return CourseLayout.new().ground(8).spikes(2).ground(3).gap(3).ground(3).overhead(3).ground(4)


# --- check 1: start and end -----------------------------------------------------------

func test_good_layout_has_a_valid_start_and_end() -> void:
	assert_array(CourseValidator.check_start_and_end(_good())).is_empty()


func test_empty_layout_is_reported() -> void:
	assert_array(CourseValidator.check_start_and_end(CourseLayout.new())).is_not_empty()


func test_a_short_start_area_is_reported() -> void:
	var layout := CourseLayout.new().ground(4).spikes(2).ground(4)
	assert_array(CourseValidator.check_start_and_end(layout)).is_not_empty()


func test_starting_on_an_obstacle_is_reported() -> void:
	var layout := CourseLayout.new().spikes(2).ground(10)
	assert_array(CourseValidator.check_start_and_end(layout)).is_not_empty()


func test_a_short_end_area_is_reported() -> void:
	var layout := CourseLayout.new().ground(8).spikes(2).ground(2)
	assert_array(CourseValidator.check_start_and_end(layout)).is_not_empty()


func test_a_zero_length_segment_is_reported() -> void:
	var layout := CourseLayout.new().ground(8).spikes(0).ground(4)
	assert_array(CourseValidator.check_start_and_end(layout)).is_not_empty()


# --- check 2: gaps -------------------------------------------------------------------------

func test_gaps_within_double_jump_reach_pass() -> void:
	var layout := CourseLayout.new().ground(8).gap(7).ground(4)
	assert_array(CourseValidator.check_gaps(layout, _settings)).is_empty()


func test_a_gap_wider_than_the_double_jump_reach_is_reported() -> void:
	var layout := CourseLayout.new().ground(8).gap(9).ground(4)
	assert_array(CourseValidator.check_gaps(layout, _settings)).is_not_empty()


func test_two_gaps_in_a_row_are_reported() -> void:
	var layout := CourseLayout.new().ground(8).gap(3).gap(3).ground(4)
	assert_array(CourseValidator.check_gaps(layout, _settings)).is_not_empty()


func test_a_gap_at_the_edge_of_the_course_is_reported() -> void:
	var layout := CourseLayout.new().gap(3).ground(8)
	assert_array(CourseValidator.check_gaps(layout, _settings)).is_not_empty()


func test_slowing_the_player_down_makes_a_wide_gap_impossible() -> void:
	var layout := CourseLayout.new().ground(8).gap(7).ground(4)
	assert_array(CourseValidator.check_gaps(layout, _settings)).is_empty()
	_settings.run_speed = 150.0
	assert_array(CourseValidator.check_gaps(layout, _settings)).is_not_empty()


# --- check 3: spikes ---------------------------------------------------------------------------

func test_short_spikes_can_be_jumped() -> void:
	var layout := CourseLayout.new().ground(8).spikes(2).ground(4)
	assert_array(CourseValidator.check_spikes(layout, _settings)).is_empty()


func test_spikes_too_long_to_clear_are_reported() -> void:
	var layout := CourseLayout.new().ground(8).spikes(3).ground(4)
	assert_array(CourseValidator.check_spikes(layout, _settings)).is_not_empty()


# --- check 4: overhead bars -----------------------------------------------------------------------

func test_a_normal_overhead_bar_can_be_ducked_under() -> void:
	var layout := CourseLayout.new().ground(8).overhead(3).ground(4)
	assert_array(CourseValidator.check_overheads(layout, _settings)).is_empty()


func test_a_one_tile_overhead_bar_is_reported() -> void:
	var layout := CourseLayout.new().ground(8).overhead(1).ground(4)
	assert_array(CourseValidator.check_overheads(layout, _settings)).is_not_empty()


func test_a_standing_body_that_fits_under_the_bar_is_reported() -> void:
	var layout := CourseLayout.new().ground(8).overhead(3).ground(4)
	_settings.standing_height = 15.0
	assert_array(CourseValidator.check_overheads(layout, _settings)).is_not_empty()


func test_a_ducked_body_that_still_hits_the_bar_is_reported() -> void:
	var layout := CourseLayout.new().ground(8).overhead(3).ground(4)
	_settings.ducking_height = 17.0
	assert_array(CourseValidator.check_overheads(layout, _settings)).is_not_empty()


func test_a_bar_that_can_be_jumped_over_is_reported() -> void:
	var layout := CourseLayout.new().ground(8).overhead(3).ground(4)
	_settings.jump_velocity = 480.0
	assert_array(CourseValidator.check_overheads(layout, _settings)).is_not_empty()


func test_overhead_settings_are_ignored_when_the_course_has_no_bars() -> void:
	var layout := CourseLayout.new().ground(8).spikes(2).ground(4)
	_settings.standing_height = 15.0
	assert_array(CourseValidator.check_overheads(layout, _settings)).is_empty()


# --- check 5: spacing -------------------------------------------------------------------------------

func test_two_floor_tiles_between_obstacles_is_enough() -> void:
	var layout := CourseLayout.new().ground(8).spikes(2).ground(2).gap(3).ground(4)
	assert_array(CourseValidator.check_spacing(layout)).is_empty()


func test_one_floor_tile_between_obstacles_is_reported() -> void:
	var layout := CourseLayout.new().ground(8).spikes(2).ground(1).gap(3).ground(4)
	assert_array(CourseValidator.check_spacing(layout)).is_not_empty()


func test_obstacles_touching_each_other_are_reported() -> void:
	var layout := CourseLayout.new().ground(8).spikes(2).overhead(3).ground(4)
	assert_array(CourseValidator.check_spacing(layout)).is_not_empty()


func test_floor_split_into_several_segments_still_counts() -> void:
	var layout := CourseLayout.new().ground(8).spikes(2).ground(1).ground(1).gap(3).ground(4)
	assert_array(CourseValidator.check_spacing(layout)).is_empty()


# --- check 6: variety and size -----------------------------------------------------------

## A layout with the given number of copies of an obstacle pattern, each followed by 4 floor tiles.
func _repeated(pattern: Array, copies: int) -> CourseLayout:
	var layout := CourseLayout.new().ground(8)
	for n in copies:
		for kind in pattern:
			match kind:
				CourseLayout.Kind.SPIKES:
					layout.spikes(2)
				CourseLayout.Kind.GAP:
					layout.gap(3)
				CourseLayout.Kind.OVERHEAD:
					layout.overhead(3)
			layout.ground(4)
	return layout


func test_a_course_with_all_kinds_and_enough_obstacles_passes_variety() -> void:
	var layout := _repeated([CourseLayout.Kind.SPIKES, CourseLayout.Kind.GAP, CourseLayout.Kind.OVERHEAD], 4)
	assert_array(CourseValidator.check_variety(layout)).is_empty()


func test_too_few_obstacles_are_reported() -> void:
	var layout := _repeated([CourseLayout.Kind.SPIKES, CourseLayout.Kind.GAP, CourseLayout.Kind.OVERHEAD], 2)
	assert_array(CourseValidator.check_variety(layout)).is_not_empty()


func test_a_missing_obstacle_kind_is_reported() -> void:
	var layout := _repeated([CourseLayout.Kind.SPIKES, CourseLayout.Kind.GAP], 8)
	assert_array(CourseValidator.check_variety(layout)).is_not_empty()


# --- check 7: the difficulty ramp --------------------------------------------------------------

func test_a_course_that_gets_tighter_and_more_mixed_passes_the_ramp() -> void:
	var layout := CourseLayout.new().ground(10)
	# First third: lots of room, one kind. Last third: little room, several kinds.
	layout.spikes(2).ground(8).spikes(2).ground(8).spikes(2).ground(7).spikes(2)
	layout.ground(5).spikes(2).ground(5).spikes(2).ground(4).spikes(2)
	layout.ground(3).gap(3).ground(2).overhead(3).ground(2).spikes(2).ground(6)
	assert_array(CourseValidator.check_ramp(layout)).is_empty()


func test_a_course_that_does_not_get_tighter_is_reported() -> void:
	var layout := CourseLayout.new().ground(10)
	for n in 6:
		layout.spikes(2).ground(4).gap(3).ground(4).overhead(3).ground(4)
	assert_array(CourseValidator.check_ramp(layout)).is_not_empty()


func test_a_last_third_of_one_kind_is_reported() -> void:
	var layout := CourseLayout.new().ground(10)
	layout.gap(3).ground(8).spikes(2).ground(8).overhead(3).ground(7).gap(3)
	layout.ground(5).spikes(2).ground(3).spikes(2).ground(2).spikes(2)
	layout.ground(2).spikes(2).ground(2).spikes(2).ground(2).spikes(2).ground(6)
	assert_array(CourseValidator.check_ramp(layout)).is_not_empty()


func test_too_few_obstacles_to_judge_the_ramp_is_reported() -> void:
	var layout := CourseLayout.new().ground(10).spikes(2).ground(6)
	assert_array(CourseValidator.check_ramp(layout)).is_not_empty()


# --- the real course ------------------------------------------------------------------------------

func test_the_default_course_passes_every_check() -> void:
	assert_array(CourseValidator.validate(CourseLayout.default_course(), _settings)).is_empty()


func test_the_default_course_has_thirteen_obstacles() -> void:
	assert_int(CourseLayout.default_course().obstacle_indices().size()).is_equal(13)


func test_the_default_course_stops_being_valid_if_the_player_is_slowed_too_much() -> void:
	# Proves the validator guards the course: retuning can no longer silently break it.
	_settings.run_speed = 120.0
	assert_array(CourseValidator.validate(CourseLayout.default_course(), _settings)).is_not_empty()
