class_name FixedTimestep
extends RefCounted
## Converts variable elapsed time into whole, fixed-length simulation steps.

## Upper bound on the steps run at once after a stall. Without it, a server that
## falls behind would do ever more work per frame and never recover.
const MAX_STEPS_PER_ADVANCE := 5

const USEC_PER_SECOND := 1_000_000

var tick_rate: int
var step_seconds: float

## Steps skipped so far because of [constant MAX_STEPS_PER_ADVANCE].
var dropped_steps := 0

# Elapsed microseconds multiplied by the tick rate: one step is exactly
# USEC_PER_SECOND units, so rates such as 30 Hz accumulate no rounding error.
var _accumulated := 0


func _init(steps_per_second: int) -> void:
	assert(steps_per_second > 0, "The tick rate must be positive.")
	tick_rate = steps_per_second
	step_seconds = 1.0 / steps_per_second


## Adds [param elapsed_usec] and returns how many steps are now due.
func advance(elapsed_usec: int) -> int:
	_accumulated += maxi(elapsed_usec, 0) * tick_rate
	@warning_ignore("integer_division")
	var due := _accumulated / USEC_PER_SECOND
	_accumulated %= USEC_PER_SECOND
	var steps := mini(due, MAX_STEPS_PER_ADVANCE)
	dropped_steps += due - steps
	return steps
