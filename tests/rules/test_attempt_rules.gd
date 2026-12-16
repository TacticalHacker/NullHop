class_name TestAttemptRules
extends GdUnitTestSuite
## One run through the course: running, failed or completed (FR-011, FR-013).


func test_a_new_attempt_is_running() -> void:
	var attempt := AttemptRules.new()
	assert_int(attempt.state).is_equal(AttemptRules.State.RUNNING)
	assert_bool(attempt.is_over()).is_false()


func test_failing_ends_the_attempt() -> void:
	var attempt := AttemptRules.new()
	assert_bool(attempt.fail()).is_true()
	assert_int(attempt.state).is_equal(AttemptRules.State.FAILED)
	assert_bool(attempt.is_over()).is_true()


func test_completing_ends_the_attempt() -> void:
	var attempt := AttemptRules.new()
	assert_bool(attempt.complete()).is_true()
	assert_int(attempt.state).is_equal(AttemptRules.State.COMPLETED)
	assert_bool(attempt.is_over()).is_true()


func test_the_first_outcome_wins_when_failing_then_completing() -> void:
	var attempt := AttemptRules.new()
	attempt.fail()
	assert_bool(attempt.complete()).is_false()
	assert_int(attempt.state).is_equal(AttemptRules.State.FAILED)


func test_the_first_outcome_wins_when_completing_then_failing() -> void:
	var attempt := AttemptRules.new()
	attempt.complete()
	assert_bool(attempt.fail()).is_false()
	assert_int(attempt.state).is_equal(AttemptRules.State.COMPLETED)


func test_failing_twice_only_counts_once() -> void:
	var attempt := AttemptRules.new()
	assert_bool(attempt.fail()).is_true()
	assert_bool(attempt.fail()).is_false()


func test_out_of_bounds_only_below_the_limit() -> void:
	assert_bool(AttemptRules.is_out_of_bounds(300.0, 240.0)).is_true()
	assert_bool(AttemptRules.is_out_of_bounds(240.0, 240.0)).is_false()
	assert_bool(AttemptRules.is_out_of_bounds(-50.0, 240.0)).is_false()
