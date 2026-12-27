extends GutTest
## Verifies the GECS features the project relies on, against the real addon.

const ValueComponent := preload("res://tests/fixtures/ecs/c_test_value.gd")
const MarkerComponent := preload("res://tests/fixtures/ecs/c_test_marker.gd")

var _world: World


func before_each() -> void:
	_world = World.new()
	add_child(_world)
	ECS.world = _world


func after_each() -> void:
	_world.purge(false)
	_world.free()


func test_runs_headless() -> void:
	assert_eq(DisplayServer.get_name(), "headless")


func test_entity_creation_and_destruction() -> void:
	var entity := Entity.new()
	_world.add_entity(entity)
	var id := entity.id
	assert_true(_world.is_alive(id))
	assert_eq(_world.entities.size(), 1)

	_world.remove_entity(entity)
	assert_false(_world.is_alive(id))
	assert_eq(_world.entities.size(), 0)
	await get_tree().process_frame
	assert_false(is_instance_valid(entity), "the entity node is freed")


func test_component_addition_and_removal() -> void:
	var entity := Entity.new()
	_world.add_entity(entity)

	entity.add_component(ValueComponent.new(7))
	assert_true(entity.has_component(ValueComponent))
	assert_eq((entity.get_component(ValueComponent) as ValueComponent).value, 7)

	entity.remove_component(ValueComponent)
	assert_false(entity.has_component(ValueComponent))
	assert_null(entity.get_component(ValueComponent))


func test_queries_follow_component_changes() -> void:
	var plain := Entity.new()
	var marked := Entity.new()
	_world.add_entity(plain, [ValueComponent.new()])
	_world.add_entity(marked, [ValueComponent.new(), MarkerComponent.new()])

	assert_eq(_world.query.with_all([ValueComponent]).execute().size(), 2)
	assert_eq(_world.query.with_all([ValueComponent, MarkerComponent]).execute(), [marked])
	assert_eq(
		_world.query.with_all([ValueComponent]).with_none([MarkerComponent]).execute(), [plain]
	)

	marked.remove_component(MarkerComponent)
	assert_eq(_world.query.with_all([MarkerComponent]).execute(), [])
