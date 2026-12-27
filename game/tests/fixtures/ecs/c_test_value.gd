extends Component
## Synthetic component used only by tests.

@export var value: int = 0


func _init(initial_value: int = 0) -> void:
	value = initial_value
