class_name AppLog
extends RefCounted
## Writes levelled, single-line diagnostics to standard output.

enum Level { DEBUG, INFO, WARNING, ERROR }

## Accepted spellings of each level in configuration.
const LEVELS_BY_NAME: Dictionary[String, Level] = {
	"debug": Level.DEBUG,
	"info": Level.INFO,
	"warning": Level.WARNING,
	"error": Level.ERROR,
}

var _source: String
var _minimum_level: Level


func _init(source: String, minimum_level: Level = Level.INFO) -> void:
	_source = source
	_minimum_level = minimum_level


## Formats one line. Values are JSON-encoded, so a field can never break the
## one-line-per-event format.
static func format_line(
	timestamp: String, level: Level, source: String, message: String, fields: Dictionary
) -> String:
	var level_name: String = Level.find_key(level)
	var line := "%sZ %-7s [%s] %s" % [timestamp, level_name, source, message]
	for key: Variant in fields:
		line += " %s=%s" % [key, JSON.stringify(fields[key])]
	return line


func is_enabled(level: Level) -> bool:
	return level >= _minimum_level


func debug(message: String, fields: Dictionary = {}) -> void:
	_write(Level.DEBUG, message, fields)


func info(message: String, fields: Dictionary = {}) -> void:
	_write(Level.INFO, message, fields)


func warning(message: String, fields: Dictionary = {}) -> void:
	_write(Level.WARNING, message, fields)


func error(message: String, fields: Dictionary = {}) -> void:
	_write(Level.ERROR, message, fields)


func _write(level: Level, message: String, fields: Dictionary) -> void:
	if is_enabled(level):
		var timestamp := Time.get_datetime_string_from_system(true)
		print(format_line(timestamp, level, _source, message, fields))
