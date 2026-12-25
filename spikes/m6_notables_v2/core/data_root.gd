class_name M6DataRoot
extends RefCounted
## Portable data-root helper locating the repository's `data/` directory from `spikes/m6_notables_v2/`.
## Read-only access to schema, presets, culture policy tags, dialogue documents, and quest registries.

static var _dir := ""


static func reset(override_dir := "") -> void:
	_dir = override_dir


static func dir() -> String:
	if _dir != "":
		return _dir
	var repo := ProjectSettings.globalize_path("res://").path_join("../../data").simplify_path()
	if OS.has_feature("template"):
		var beside := OS.get_executable_path().get_base_dir().path_join("data")
		if DirAccess.dir_exists_absolute(beside):
			_dir = beside
			return _dir
	if not DirAccess.dir_exists_absolute(repo):
		var alt := ProjectSettings.globalize_path("res://").path_join("../data").simplify_path()
		if DirAccess.dir_exists_absolute(alt):
			_dir = alt
			return _dir
	_dir = repo
	return _dir


static func config_dir() -> String:
	return dir().path_join("config")


static func schema_path() -> String:
	return config_dir().path_join("schema.json")


static func preset_path(preset_name: String) -> String:
	var stem := preset_name.trim_suffix(".json")
	return config_dir().path_join("presets").path_join(stem + ".json")


static func cultures_shared_path() -> String:
	return dir().path_join("cultures/_shared.json")


static func dialogue_documents_path() -> String:
	return dir().path_join("dialogue/documents.json")


static func theme_documents_path(theme_name := "fantasy") -> String:
	return dir().path_join("themes").path_join(theme_name).path_join("dialogue/documents.json")


static func situation_kinds_path() -> String:
	return dir().path_join("quests/situation_kinds.json")


static func load_json_file(abs_path: String) -> Dictionary:
	if not FileAccess.file_exists(abs_path):
		return {}
	var raw := FileAccess.get_file_as_string(abs_path)
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		return parsed
	return {}


static func missing_error() -> String:
	var d := dir()
	if not DirAccess.dir_exists_absolute(d):
		return "REALM M6 Notables v2: data folder not found at %s" % d
	for req: String in [
		"config/schema.json",
		"config/presets/old_empire.json",
		"cultures/_shared.json",
		"dialogue/documents.json",
		"themes/fantasy/dialogue/documents.json",
		"quests/situation_kinds.json",
	]:
		var p := d.path_join(req)
		if not FileAccess.file_exists(p):
			return "REALM M6 Notables v2: missing required data file %s" % p
	return ""
