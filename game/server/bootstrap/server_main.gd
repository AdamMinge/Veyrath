extends Node
## Entry point of the dedicated game server.
##
## Composes the server's modules; this is the only place where simulation,
## networking and backend access meet.

## Main-loop iterations per simulation tick. Polling faster than the tick rate
## keeps tick timing and network latency tight; without a cap, a headless server
## would busy-loop.
const LOOP_ITERATIONS_PER_TICK := 4

var _log: AppLog
var _simulation: Simulation
var _network: NetworkServer
var _backend: BackendMonitor


func _ready() -> void:
	var reader := EnvironmentReader.new()
	var config := ServerConfig.from_environment(reader)
	_log = AppLog.new("server", config.log_level)
	if not reader.errors.is_empty():
		for message in reader.errors:
			_log.error("invalid configuration", {"error": message})
		get_tree().quit(1)
		return
	_log.info(
		"server starting",
		{
			"version": ProjectSettings.get_setting("application/config/version"),
			"protocol": Handshake.PROTOCOL_VERSION
		}
	)
	Engine.max_fps = config.tick_rate * LOOP_ITERATIONS_PER_TICK

	_simulation = Simulation.new(config.tick_rate, _log)
	_simulation.name = "Simulation"
	add_child(_simulation)
	_network = NetworkServer.new(_log)
	_network.name = "Network"
	add_child(_network)
	_backend = BackendMonitor.new(config.backend_url, config.backend_check_interval_seconds, _log)
	_backend.name = "Backend"
	add_child(_backend)
	var watcher := ShutdownFileWatcher.new(OS.get_environment(ShutdownFileWatcher.FILE_VARIABLE))
	watcher.shutdown_requested.connect(_shut_down)
	add_child(watcher)

	# Clients are only admitted once the simulation is running.
	var error := _simulation.start()
	if error == OK:
		error = _network.start(
			config.bind_address, config.port, config.max_clients, config.handshake_timeout_seconds
		)
	if error != OK:
		_log.error("server failed to start", {"error": error_string(error), "port": config.port})
		_simulation.stop()
		get_tree().quit(1)
		return
	_backend.start()
	_log.info("server ready")


func _shut_down() -> void:
	_log.info("server shutting down")
	_network.stop()
	_backend.stop()
	_simulation.stop()
	_log.info("server stopped")
	get_tree().quit()
