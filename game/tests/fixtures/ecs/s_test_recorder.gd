extends System
## Synthetic system: appends its label to a shared journal whenever it runs.

var label: String
var journal: Array[String]


func _init(system_label: String, system_group: String, shared_journal: Array[String]) -> void:
	label = system_label
	group = system_group
	journal = shared_journal
	process_empty = true


func process(_entities: Array[Entity], _components: Array, _delta: float) -> void:
	journal.append(label)
