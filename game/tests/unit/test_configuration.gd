extends GutTest


func test_defaults_apply_when_nothing_is_set() -> void:
	var reader := _reader({})
	var server := ServerConfig.from_environment(reader)
	var client := ClientConfig.from_environment(reader)
	assert_eq(reader.errors, PackedStringArray())
	assert_eq(server.tick_rate, 30)
	assert_eq(server.bind_address, "127.0.0.1", "not reachable from outside by default")
	assert_eq(server.port, client.server_port)
	assert_eq(server.log_level, AppLog.Level.INFO)


func test_environment_overrides_defaults() -> void:
	var reader := _reader(
		{
			"VEYRATH_SERVER_TICK_RATE": "60",
			"VEYRATH_SERVER_BIND_ADDRESS": "*",
			"VEYRATH_SERVER_BACKEND_URL": "http://backend:8080/",
			"VEYRATH_SERVER_LOG_LEVEL": "Debug",
			"VEYRATH_CLIENT_SERVER_HOST": " game.example ",
		}
	)
	var server := ServerConfig.from_environment(reader)
	var client := ClientConfig.from_environment(reader)
	assert_eq(reader.errors, PackedStringArray())
	assert_eq(server.tick_rate, 60)
	assert_eq(server.bind_address, "*")
	assert_eq(server.backend_url, "http://backend:8080")
	assert_eq(server.log_level, AppLog.Level.DEBUG)
	assert_eq(client.server_host, "game.example")


func test_every_invalid_value_is_reported() -> void:
	var reader := _reader(
		{
			"VEYRATH_SERVER_TICK_RATE": "0",
			"VEYRATH_SERVER_PORT": "seventy",
			"VEYRATH_SERVER_MAX_CLIENTS": "12.5",
			"VEYRATH_SERVER_BACKEND_URL": "backend:8080",
			"VEYRATH_SERVER_LOG_LEVEL": "loud",
		}
	)
	ServerConfig.from_environment(reader)
	assert_eq(reader.errors.size(), 5)
	assert_string_contains("\n".join(reader.errors), 'from 1 to 240, got "0"')


func test_log_lines_stay_on_one_line() -> void:
	var line := AppLog.format_line(
		"2026-01-01T00:00:00", AppLog.Level.WARNING, "test", "event", {"text": "a\nb", "count": 2}
	)
	assert_eq(line, '2026-01-01T00:00:00Z WARNING [test] event text="a\\nb" count=2')


func test_log_level_filters_messages() -> void:
	var app_log := AppLog.new("test", AppLog.Level.WARNING)
	assert_false(app_log.is_enabled(AppLog.Level.INFO))
	assert_true(app_log.is_enabled(AppLog.Level.WARNING))
	assert_true(app_log.is_enabled(AppLog.Level.ERROR))


func _reader(environment: Dictionary) -> EnvironmentReader:
	return EnvironmentReader.new(
		func(variable: String) -> String: return environment.get(variable, "")
	)
