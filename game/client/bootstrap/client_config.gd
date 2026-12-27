class_name ClientConfig
extends RefCounted
## Game-client settings. See docs/DEVELOPMENT.md for the full reference.

var server_host: String
var server_port: int
var connect_timeout_seconds: int
var log_level: AppLog.Level


static func from_environment(reader: EnvironmentReader) -> ClientConfig:
	var config := ClientConfig.new()
	config.server_host = reader.read_string("VEYRATH_CLIENT_SERVER_HOST", "127.0.0.1")
	config.server_port = reader.read_int("VEYRATH_CLIENT_SERVER_PORT", 7777, 1, 65535)
	config.connect_timeout_seconds = reader.read_int(
		"VEYRATH_CLIENT_CONNECT_TIMEOUT_SECONDS", 5, 1, 60
	)
	config.log_level = reader.read_log_level("VEYRATH_CLIENT_LOG_LEVEL", AppLog.Level.INFO)
	return config
