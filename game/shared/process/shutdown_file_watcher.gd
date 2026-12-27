class_name ShutdownFileWatcher
extends Node
## Requests a graceful shutdown when a file appears.
##
## Godot does not expose SIGTERM or SIGINT to scripts and terminates without
## cleanup. tools/graceful-godot.sh traps those signals and creates this file.

signal shutdown_requested

const FILE_VARIABLE := "VEYRATH_SHUTDOWN_FILE"
const POLL_INTERVAL_SECONDS := 0.2

var _path: String


func _init(path: String) -> void:
	_path = path


func _ready() -> void:
	if _path.is_empty():
		return
	var timer := Timer.new()
	timer.wait_time = POLL_INTERVAL_SECONDS
	timer.autostart = true
	timer.timeout.connect(_poll.bind(timer))
	add_child(timer)


func _poll(timer: Timer) -> void:
	if FileAccess.file_exists(_path):
		timer.stop()
		shutdown_requested.emit()
