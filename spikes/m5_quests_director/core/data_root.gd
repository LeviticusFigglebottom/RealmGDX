class_name M5DataRoot
extends RefCounted
## Portable data-root helper locating the repository's `data/` directory from `spikes/m5_quests_director/`.
## Supports exported builds (sibling `data/` next to the executable) and repo runs (`../../data`).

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


static func quests_dir() -> String:
	return dir().path_join("quests")


static func theme_quests_dir(theme_name := "fantasy") -> String:
	return dir().path_join("themes").path_join(theme_name).path_join("quests")


static func missing_error() -> String:
	var d := dir()
	if not DirAccess.dir_exists_absolute(d):
		return "REALM M5 Quests Director: data folder not found at %s" % d
	for req: String in [
		"config/schema.json",
		"config/presets/old_empire.json",
		"quests/situation_kinds.json",
		"quests/story_templates.json",
		"quests/dark_templates.json",
		"quests/quest_kinds_m4.json",
		"quests/clocks.json",
		"quests/approaches.json",
		"quests/consequences.json",
		"quests/job_sources.json",
		"quests/director.json",
		"quests/predicates.json",
		"themes/fantasy/quests/text_kinds.json",
		"themes/fantasy/quests/text_templates.json",
		"themes/fantasy/quests/text_consequences.json",
		"themes/fantasy/quests/nouns.json",
	]:
		var p := d.path_join(req)
		if not FileAccess.file_exists(p):
			return "REALM M5 Quests Director: missing required data file %s" % p
	return ""
