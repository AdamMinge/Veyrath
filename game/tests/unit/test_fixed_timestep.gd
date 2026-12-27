extends GutTest


func test_step_length_follows_the_tick_rate() -> void:
	assert_almost_eq(FixedTimestep.new(30).step_seconds, 1.0 / 30.0, 0.000001)
	assert_almost_eq(FixedTimestep.new(60).step_seconds, 1.0 / 60.0, 0.000001)


func test_partial_steps_accumulate() -> void:
	var timestep := FixedTimestep.new(10)
	assert_eq(timestep.advance(60_000), 0)
	assert_eq(timestep.advance(60_000), 1)
	assert_eq(timestep.advance(80_000), 1)


func test_thirty_hertz_does_not_drift_over_an_hour() -> void:
	var timestep := FixedTimestep.new(30)
	var steps := 0
	for i in 60 * 60 * 60:
		steps += timestep.advance(16_667 if i % 3 else 16_666)
	assert_eq(steps, 30 * 60 * 60)
	assert_eq(timestep.dropped_steps, 0)


func test_catch_up_is_bounded_after_a_stall() -> void:
	var timestep := FixedTimestep.new(30)
	assert_eq(timestep.advance(2_000_000), FixedTimestep.MAX_STEPS_PER_ADVANCE)
	assert_eq(timestep.dropped_steps, 60 - FixedTimestep.MAX_STEPS_PER_ADVANCE)
	assert_eq(timestep.advance(0), 0, "dropped steps are not run later")


func test_negative_elapsed_time_is_ignored() -> void:
	var timestep := FixedTimestep.new(30)
	assert_eq(timestep.advance(-1_000_000), 0)
	assert_eq(timestep.advance(33_334), 1)
