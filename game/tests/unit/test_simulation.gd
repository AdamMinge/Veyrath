extends GutTest

const ValueComponent := preload("res://tests/fixtures/ecs/c_test_value.gd")
const MarkerComponent := preload("res://tests/fixtures/ecs/c_test_marker.gd")
const DisableSystem := preload("res://tests/fixtures/ecs/s_test_disable.gd")
const IncrementSystem := preload("res://tests/fixtures/ecs/s_test_increment.gd")
const RecorderSystem := preload("res://tests/fixtures/ecs/s_test_recorder.gd")
const LastRecorderSystem := preload("res://tests/fixtures/ecs/s_test_recorder_last.gd")

const TICK_RATE := 30

var _simulation: Simulation


func before_each() -> void:
	_simulation = _new_simulation()


func after_each() -> void:
	_simulation.stop()


func test_production_world_starts_empty() -> void:
	assert_eq(_simulation.start(), OK)
	assert_eq(_simulation.world.entities.size(), 0)
	assert_eq(_simulation.world.systems.size(), 0)
	_simulation.step()
	assert_eq(_simulation.tick, 1, "an empty world still ticks")


func test_systems_run_with_the_fixed_step() -> void:
	var system := IncrementSystem.new()
	assert_eq(_simulation.start([system]), OK)
	var entity := Entity.new()
	_simulation.world.add_entity(entity, [ValueComponent.new(10)])
	for i in 3:
		_simulation.step()
	assert_eq((entity.get_component(ValueComponent) as ValueComponent).value, 13)
	assert_eq(system.deltas, [1.0 / TICK_RATE, 1.0 / TICK_RATE, 1.0 / TICK_RATE])


func test_system_order_is_explicit() -> void:
	var journal: Array[String] = []
	# Registered in an order that differs from the expected one on purpose.
	var systems: Array[System] = [
		RecorderSystem.new("post", SystemGroups.POST_SIMULATION, journal),
		LastRecorderSystem.new("last", SystemGroups.SIMULATION, journal),
		RecorderSystem.new("first", SystemGroups.SIMULATION, journal),
		RecorderSystem.new("second", SystemGroups.SIMULATION, journal),
		RecorderSystem.new("pre", SystemGroups.PRE_SIMULATION, journal),
	]
	assert_eq(_simulation.start(systems), OK)
	_simulation.step()
	assert_eq(journal, ["pre", "first", "second", "last", "post"])


func test_system_with_unknown_group_is_refused() -> void:
	var journal: Array[String] = []
	var system: System = autofree(RecorderSystem.new("lost", "no_such_group", journal))
	assert_eq(_simulation.start([system]), ERR_INVALID_PARAMETER)
	assert_null(_simulation.world)


func test_world_lifecycle() -> void:
	assert_eq(_simulation.start(), OK)
	assert_eq(_simulation.start(), ERR_ALREADY_IN_USE)
	var world := _simulation.world
	var entity := Entity.new()
	world.add_entity(entity)

	_simulation.stop()
	assert_null(_simulation.world)
	assert_false(is_instance_valid(world))
	assert_false(is_instance_valid(entity))
	assert_null(ECS.world)
	_simulation.stop()

	assert_eq(_simulation.start(), OK, "a stopped simulation can start again")
	assert_eq(_simulation.tick, 0)
	assert_eq(_simulation.world.entities.size(), 0)


func test_ticks_in_real_time_at_the_configured_rate() -> void:
	assert_eq(_simulation.start(), OK)
	var started := Time.get_ticks_usec()
	await wait_seconds(1.0)
	var expected := (Time.get_ticks_usec() - started) / 1_000_000.0 * TICK_RATE
	assert_almost_eq(float(_simulation.tick), expected, 2.0)


func test_worlds_in_one_process_are_isolated() -> void:
	var other := _new_simulation()
	var system := IncrementSystem.new()
	var other_system := IncrementSystem.new()
	assert_eq(_simulation.start([system]), OK)
	assert_eq(other.start([other_system]), OK)
	assert_ne(_simulation.world, other.world)

	var entity := Entity.new()
	var other_entity := Entity.new()
	_simulation.world.add_entity(entity, [ValueComponent.new()])
	other.world.add_entity(other_entity, [ValueComponent.new(100)])
	assert_eq(_simulation.world.query.with_all([ValueComponent]).execute(), [entity])
	assert_eq(other.world.query.with_all([ValueComponent]).execute(), [other_entity])

	# Interleaved ticks at different paces only affect their own world.
	_simulation.step()
	other.step()
	_simulation.step()
	assert_eq((entity.get_component(ValueComponent) as ValueComponent).value, 2)
	assert_eq((other_entity.get_component(ValueComponent) as ValueComponent).value, 101)

	other.stop()
	_simulation.step()
	assert_eq(
		(entity.get_component(ValueComponent) as ValueComponent).value,
		3,
		"survives the other world"
	)


func test_systems_may_use_global_gecs_state_in_every_world() -> void:
	# Entity.enabled and System.setup() depend on ECS.world; see
	# test_gecs_world_isolation.gd. Simulation must select the right world.
	var simulations: Array[Simulation] = [_simulation, _new_simulation()]
	var systems: Array[DisableSystem] = [DisableSystem.new(), DisableSystem.new()]
	for i in 2:
		assert_eq(simulations[i].start([systems[i]]), OK)
		simulations[i].world.add_entity(Entity.new(), [MarkerComponent.new()])
	for i in 2:
		simulations[i].step()
		var enabled := simulations[i].world.query.with_all([MarkerComponent]).enabled()
		assert_eq(enabled.execute(), [], "world %d" % i)
		assert_eq(systems[i].setup_runs, 1, "world %d" % i)
	simulations[1].stop()


func _new_simulation() -> Simulation:
	var simulation := Simulation.new(TICK_RATE, AppLog.new("test", AppLog.Level.ERROR))
	add_child_autofree(simulation)
	return simulation
