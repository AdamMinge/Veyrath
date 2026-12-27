class_name ServerConfig
extends RefCounted
## Game-server settings. See docs/DEVELOPMENT.md for the full reference.

var bind_address: String
var port: int
var max_clients: int
var handshake_timeout_seconds: int
var tick_rate: int
var backend_url: String
var backend_check_interval_seconds: int
var log_level: AppLog.Level


static func from_environment(reader: EnvironmentReader) -> ServerConfig:
	var config := ServerConfig.new()
	config.bind_address = reader.read_string("VEYRATH_SERVER_BIND_ADDRESS", "127.0.0.1")
	config.port = reader.read_int("VEYRATH_SERVER_PORT", 7777, 1, 65535)
	config.max_clients = reader.read_int("VEYRATH_SERVER_MAX_CLIENTS", 32, 1, 4095)
	config.handshake_timeout_seconds = reader.read_int(
		"VEYRATH_SERVER_HANDSHAKE_TIMEOUT_SECONDS", 5, 1, 60
	)
	config.tick_rate = reader.read_int("VEYRATH_SERVER_TICK_RATE", 30, 1, 240)
	config.backend_url = reader.read_http_url("VEYRATH_SERVER_BACKEND_URL", "http://127.0.0.1:8080")
	config.backend_check_interval_seconds = reader.read_int(
		"VEYRATH_SERVER_BACKEND_CHECK_INTERVAL_SECONDS", 10, 1, 3600
	)
	config.log_level = reader.read_log_level("VEYRATH_SERVER_LOG_LEVEL", AppLog.Level.INFO)
	return config
