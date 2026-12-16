class_name AttemptRules
extends RefCounted
## One run through the course: still running, failed, or completed.
## The first outcome wins; later events are ignored (FR-011, FR-013).

enum State { RUNNING, FAILED, COMPLETED }

var state: State = State.RUNNING


## Ends the attempt as failed. Returns true only if this call changed the state.
func fail() -> bool:
	if state != State.RUNNING:
		return false
	state = State.FAILED
	return true


## Ends the attempt as completed. Returns true only if this call changed the state.
func complete() -> bool:
	if state != State.RUNNING:
		return false
	state = State.COMPLETED
	return true


func is_over() -> bool:
	return state != State.RUNNING


## True when the character has fallen below the bottom of the course.
static func is_out_of_bounds(y: float, limit: float) -> bool:
	return y > limit
