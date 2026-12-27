extends GutTest
## Loads every project script and scene, and enforces the module boundaries
## described in docs/PROJECT_STRUCTURE.md.

## Directories that the scripts of each module must not depend on.
const FORBIDDEN_DEPENDENCIES: Dictionary[String, Array] = {
	"res://shared/": ["res://client/", "res://server/", "res://tests/"],
	"res://client/": ["res://server/", "res://tests/"],
	"res://server/": ["res://client/", "res://tests/"],
	"res://server/simulation/": ["res://server/networking/", "res://server/backend/"],
	"res://server/networking/": ["res://server/simulation/", "res://server/backend/"],
	"res://server/backend/": ["res://server/simulation/", "res://server/networking/"],
}


func test_all_scripts_and_scenes_load() -> void:
	var paths := _find_files("res://", [".gd", ".tscn"])
	assert_gt(paths.size(), 20, "the search finds the project files")
	for path in paths:
		var resource := load(path)
		assert_not_null(resource, path)
		if resource is GDScript:
			assert_true((resource as GDScript).can_instantiate(), path + " compiles")


func test_modules_respect_their_boundaries() -> void:
	var directories_by_class: Dictionary[String, String] = {}
	for entry in ProjectSettings.get_global_class_list():
		directories_by_class[entry["class"]] = entry["path"]
	var word := RegEx.create_from_string("[A-Za-z_][A-Za-z0-9_]*")

	for module in FORBIDDEN_DEPENDENCIES:
		for path in _find_files(module, [".gd", ".tscn"]):
			var source := FileAccess.get_file_as_string(path)
			var used_paths: Array[String] = [source]
			for found in word.search_all(source):
				used_paths.append(directories_by_class.get(found.get_string(), ""))
			for forbidden: String in FORBIDDEN_DEPENDENCIES[module]:
				var violated := used_paths.any(
					func(used: String) -> bool: return used.contains(forbidden)
				)
				assert_false(violated, "%s must not depend on %s" % [path, forbidden])


func _find_files(directory: String, extensions: Array[String]) -> PackedStringArray:
	var found: PackedStringArray = []
	for file in DirAccess.get_files_at(directory):
		if extensions.any(func(extension: String) -> bool: return file.ends_with(extension)):
			found.append(directory.path_join(file))
	for child in DirAccess.get_directories_at(directory):
		if child != "addons" and not child.begins_with("."):
			found.append_array(_find_files(directory.path_join(child), extensions))
	return found
