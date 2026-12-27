extends System
## Synthetic system: adds one to every test value on each tick.

const ValueComponent := preload("res://tests/fixtures/ecs/c_test_value.gd")

var deltas: Array[float] = []


func _init() -> void:
	group = SystemGroups.SIMULATION


func query() -> QueryBuilder:
	return q.with_all([ValueComponent])


func process(entities: Array[Entity], _components: Array, delta: float) -> void:
	deltas.append(delta)
	for entity in entities:
		var component: ValueComponent = entity.get_component(ValueComponent)
		component.value += 1
