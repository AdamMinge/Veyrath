extends System
## Synthetic system: disables every marked entity. Counts its setup calls.

const MarkerComponent := preload("res://tests/fixtures/ecs/c_test_marker.gd")

var setup_runs := 0


func _init() -> void:
	group = SystemGroups.SIMULATION
	safe_iteration = true


func setup() -> void:
	setup_runs += 1


func query() -> QueryBuilder:
	return q.with_all([MarkerComponent]).enabled()


func process(entities: Array[Entity], _components: Array, _delta: float) -> void:
	for entity in entities:
		entity.enabled = false
