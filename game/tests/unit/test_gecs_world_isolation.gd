extends GutTest
## Documents where GECS 9.3.4 depends on the global ECS.world (ADR 0008).
##
## If one of the "limitation" tests fails after a GECS upgrade, upstream has
## probably removed the restriction: update ADR 0008 and Simulation.

const ValueComponent := preload("res://tests/fixtures/ecs/c_test_value.gd")
const MarkerComponent := preload("res://tests/fixtures/ecs/c_test_marker.gd")


class SetupProbe:
	extends System
	var setup_runs := 0

	func setup() -> void:
		setup_runs += 1


var _active: World
var _inactive: World


func before_each() -> void:
	_inactive = World.new()
	add_child(_inactive)
	_active = World.new()
	add_child(_active)
	ECS.world = _active


func after_each() -> void:
	for world: World in [_inactive, _active]:
		world.purge(false)
		world.free()


func test_entities_and_queries_are_separate() -> void:
	var entity := Entity.new()
	_inactive.add_entity(entity, [ValueComponent.new()])
	assert_eq(_inactive.query.with_all([ValueComponent]).execute(), [entity])
	assert_eq(_active.query.with_all([ValueComponent]).execute(), [])


func test_batch_changes_in_an_inactive_world_stay_correct() -> void:
	var entity := Entity.new()
	_inactive.add_entity(entity)
	entity.add_components([ValueComponent.new(), MarkerComponent.new()])
	var query := _inactive.query.with_all([ValueComponent, MarkerComponent])
	assert_eq(query.execute(), [entity])
	assert_eq(_active.query.with_all([ValueComponent]).execute(), [])

	entity.remove_components([ValueComponent, MarkerComponent])
	assert_eq(_inactive.query.with_all([MarkerComponent]).execute(), [])


func test_limitation_disabling_an_entity_needs_its_world_to_be_active() -> void:
	var entity := Entity.new()
	_inactive.add_entity(entity, [ValueComponent.new()])
	entity.enabled = false
	assert_eq(
		_inactive.query.with_all([ValueComponent]).enabled().execute(), [entity], "stale result"
	)

	entity.enabled = true
	ECS.world = _inactive
	entity.enabled = false
	assert_eq(_inactive.query.with_all([ValueComponent]).enabled().execute(), [])


func test_limitation_system_setup_waits_for_activation() -> void:
	var probe := SetupProbe.new()
	_inactive.add_system(probe)
	assert_eq(probe.setup_runs, 0)
	ECS.world = _inactive
	assert_eq(probe.setup_runs, 1)
