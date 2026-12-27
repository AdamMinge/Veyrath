class_name EnvironmentReader
extends RefCounted
## Reads typed settings from environment variables.
##
## Unset or empty variables yield the default. Invalid values also yield the
## default and are recorded in [member errors]; an application must refuse to
## start when that list is not empty.

var errors: PackedStringArray = []

var _lookup: Callable


## [param lookup] maps a variable name to its value ("" when unset).
func _init(lookup: Callable = OS.get_environment) -> void:
	_lookup = lookup


func read_string(variable: String, default_value: String) -> String:
	var value: String = _lookup.call(variable)
	value = value.strip_edges()
	return default_value if value.is_empty() else value


func read_int(variable: String, default_value: int, minimum: int, maximum: int) -> int:
	var text := read_string(variable, str(default_value))
	if not text.is_valid_int() or text.to_int() < minimum or text.to_int() > maximum:
		_reject(variable, text, "an integer from %d to %d" % [minimum, maximum])
		return default_value
	return text.to_int()


func read_http_url(variable: String, default_value: String) -> String:
	var text := read_string(variable, default_value).trim_suffix("/")
	var pattern := RegEx.create_from_string("^https?://[^\\s/]+(/\\S*)?$")
	if pattern.search(text) == null:
		_reject(variable, text, "an http:// or https:// URL")
		return default_value
	return text


func read_log_level(variable: String, default_value: AppLog.Level) -> AppLog.Level:
	var default_name: String = AppLog.LEVELS_BY_NAME.find_key(default_value)
	var text := read_string(variable, default_name).to_lower()
	if not AppLog.LEVELS_BY_NAME.has(text):
		_reject(variable, text, "one of " + ", ".join(AppLog.LEVELS_BY_NAME.keys()))
		return default_value
	return AppLog.LEVELS_BY_NAME[text]


func _reject(variable: String, text: String, expectation: String) -> void:
	errors.append('%s must be %s, got "%s"' % [variable, expectation, text])
