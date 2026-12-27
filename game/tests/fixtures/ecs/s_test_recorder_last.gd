extends "res://tests/fixtures/ecs/s_test_recorder.gd"
## Synthetic system: declares that it runs after every other system in its group.


func deps() -> Dictionary[int, Array]:
	return {Runs.After: [ECS.wildcard]}
