extends SceneTree
## ThemeData (game/themes/theme_data.gd): theme-relative data paths follow the active theme, stay the exact
## old literals under the default theme, and fall back to the default theme's file when a pack lacks one
## (docs/prod/theme/AUDIT.md findings 1-5).
##   godot --headless --path game --script res://themes/tests/test_theme_data.gd
## Exit code = number of failed checks.

const QuestDataT := preload("res://quests/quest_data.gd")
const QuestCatalogT := preload("res://quests/m5_quest_catalog.gd")
const QuestNamesT := preload("res://quests/quest_names.gd")

var _fails := 0
var _checks := 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if ok:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _init() -> void:
	print("== test_theme_data")
	ThemeData.set_active("")

	# Default theme: byte-identical to the literals the callers used to spell.
	_check(ThemeData.active_id() == "fantasy", "default active id is fantasy")
	_check(ThemeData.rel("structures/heraldry.json") == "themes/fantasy/structures/heraldry.json", "rel() under fantasy")
	_check(ThemeData.resolve_rel("monsters/tribes.json") == "themes/fantasy/monsters/tribes.json", "resolve_rel() under fantasy")
	_check(ThemeData.dir_path("ui") == DataRoot.path("themes/fantasy/ui"), "dir_path(ui) == old UiSkin.default_skin_dir()")
	_check(UiSkin.default_skin_dir() == DataRoot.path("themes/fantasy/ui"), "UiSkin.default_skin_dir() unchanged")
	_check(ThemeData.rel("", "Prehistoric") == "themes/prehistoric", "rel('') with an explicit id")
	var her_f: Variant = ThemeData.load_json("structures/heraldry.json")
	_check(her_f is Dictionary and str(her_f) == str(DataRoot.load_json("themes/fantasy/structures/heraldry.json")),
		"load_json() == DataRoot.load_json(old path)")

	# Planner tables moved into fantasy theme data keep their exact content and order.
	var fa := StructureRegistry.furnish_archetypes()
	_check(fa.size() == 24 and fa.get(&"tavern") == &"tavern_common" and fa.get(&"palace") == &"noble_solar"
		and fa.get(&"longhouse") == &"cottage_living" and fa.keys()[0] == &"cottage",
		"StructureRegistry.furnish_archetypes(): 24 rows from structures/furnish_archetypes.json")
	_check(QuestNamesT.meeting_house_names().size() == 6 and str(QuestNamesT.meeting_house_names()[0]) == "The Hearth & Barrel"
		and str(QuestNamesT.meeting_house_names_bare()[5]) == "Red Goose", "QuestNames meeting houses (order kept)")
	_check(QuestNamesT.rival_names().size() == 6 and str(QuestNamesT.rival_names()[0]) == "Aldric Longstride",
		"QuestNames rivals (order kept)")
	_check(QuestNamesT.male_given_names().size() == 23 and QuestNamesT.female_given_names().size() == 17
		and str(QuestNamesT.male_given_names()[22]) == "Hal" and str(QuestNamesT.female_given_names()[0]) == "Brana",
		"QuestNames given names (23 + 17, order kept)")

	# Normalisation guards the folder name.
	_check(ThemeData.normalize(" Prehistoric ") == "prehistoric", "normalize trims and lowercases")
	_check(ThemeData.normalize("../etc") == "fantasy", "normalize rejects path characters")
	_check(ThemeData.normalize("") == "fantasy", "normalize empty -> default")

	# GameSession.theme_id drives the active theme.
	var gs := GameSession.new(1, "theme-data-test", false)
	_check(gs.theme_id == "fantasy" and ThemeData.active_id() == "fantasy", "new session keeps the default")
	gs.theme_id = "prehistoric"
	_check(ThemeData.active_id() == "prehistoric", "session theme_id setter sets ThemeData")
	_check(ThemeData.rel("monsters/tribes.json") == "themes/prehistoric/monsters/tribes.json", "rel() follows the active theme")

	# A pack without the file falls back to the default theme's copy (no data/themes/prehistoric/ yet).
	var has_pre := DirAccess.dir_exists_absolute(DataRoot.path("themes/prehistoric/structures"))
	if not has_pre:
		_check(ThemeData.resolve_rel("structures/heraldry.json") == "themes/fantasy/structures/heraldry.json",
			"resolve_rel() falls back to fantasy for a missing file")
		var her_p: Variant = ThemeData.load_json("structures/heraldry.json")
		_check(str(her_p) == str(her_f), "load_json() falls back to fantasy for a missing file")
		var q_pre := QuestDataT.new()
		var ok_pre := q_pre.load_all()
		ThemeData.set_active("fantasy")
		var q_fan := QuestDataT.new()
		var ok_fan := q_fan.load_all()
		_check(ok_pre == ok_fan and str(q_pre.nouns) == str(q_fan.nouns) and str(q_pre.text_kinds) == str(q_fan.text_kinds),
			"QuestData.load_all() under a missing pack == fantasy")
		var q_explicit := QuestDataT.new()
		q_explicit.load_all("", "fantasy")
		_check(str(q_explicit.nouns) == str(q_fan.nouns), "QuestData.load_all(theme 'fantasy') == default")
		var c_fan := QuestCatalogT.new()
		c_fan.load_all()
		_check(not c_fan.nouns.is_empty(), "M5QuestCatalog.load_all() reads the active theme's quests")
		gs.theme_id = "prehistoric"
		var her_cat_p := HeraldryGenerator.read_heraldry_catalog()
		gs.theme_id = "fantasy"
		var her_cat_f := HeraldryGenerator.read_heraldry_catalog()
		_check(str(her_cat_p.get("source_files", [])) == str(her_cat_f.get("source_files", [])),
			"heraldry catalog falls back to the fantasy heraldry file")
	else:
		print("  note: data/themes/prehistoric/structures exists; fallback checks skipped")

	gs.theme_id = "fantasy"
	gs = null
	ThemeData.set_active("")
	print("test_theme_data: %d/%d passed" % [_checks - _fails, _checks])
	quit(_fails)
