extends Node
## Entry point of the game client.
##
## Connects on startup and stays connected until the window is closed. There is
## no user interface yet, so a failed or lost connection ends the application
## with exit code 1.

var _log: AppLog
var _network: NetworkClient


func _ready() -> void:
	var reader := EnvironmentReader.new()
	var config := ClientConfig.from_environment(reader)
	_log = AppLog.new("client", config.log_level)
	if not reader.errors.is_empty():
		for message in reader.errors:
			_log.error("invalid configuration", {"error": message})
		get_tree().quit(1)
		return
	_log.info(
		"client starting", {"version": ProjectSettings.get_setting("application/config/version")}
	)

	_network = NetworkClient.new(_log)
	_network.name = "Network"
	_network.connection_failed.connect(func(_reason: String) -> void: get_tree().quit(1))
	_network.disconnected.connect(func() -> void: get_tree().quit(1))
	add_child(_network)
	var watcher := ShutdownFileWatcher.new(OS.get_environment(ShutdownFileWatcher.FILE_VARIABLE))
	watcher.shutdown_requested.connect(get_tree().quit)
	add_child(watcher)

	var error := _network.connect_to_server(
		config.server_host, config.server_port, config.connect_timeout_seconds
	)
	if error != OK:
		_log.error("cannot connect", {"host": config.server_host, "error": error_string(error)})
		get_tree().quit(1)


# Runs on every orderly exit, including closing the window.
func _exit_tree() -> void:
	if _network != null:
		_network.disconnect_from_server()
	_log.info("client stopped")
