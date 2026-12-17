extends SceneTree
## ThemeData (game/themes/theme_data.gd): theme-relative data paths follow the active theme, stay the exact
## old literals under the default theme, and fall back to the default theme's file when a pack lacks one
## (docs/prod/theme/AUDIT.md findings 1-5).
##   godot --headless --path game --script res://themes/tests/test_theme_data.gd
## Exit code = number of failed checks.

const QuestDataT := preload("res://quests/quest_data.gd")
const QuestCatalogT := preload("res://quests/m5_quest_catalog.gd")
const QuestNamesT := preload("res://quests/quest_names.gd")
const HamletThemeT := preload("res://world/hamlet/hamlet_theme.gd")
## A test-only stub of a second theme: a few theme documents laid out like data/themes/prehistoric/.
const STUB_DIR := "res://themes/tests/fixtures/prehistoric"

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
	_second_theme_stub(gs)
	gs.theme_id = "fantasy"
	gs = null
	ThemeData.set_active("")
	print("test_theme_data: %d/%d passed" % [_checks - _fails, _checks])
	quit(_fails)


## Callers that read theme data change their output under a second theme with no code edit: the same calls,
## once under fantasy and once under the stub served through ThemeData's pack root (audit findings 19, 20, 24,
## 25, 31, 32).
func _snapshot() -> Dictionary:
	StructureRegistry.clear_cache()
	var out := {}
	var ev := ChronicleFormat.parse_event_line("CROWN Hedda takes the staff of Belmere")
	out["crown_label"] = String(ev.get("tag_label", ""))
	out["fealty_label"] = String(ChronicleFormat.parse_event_line("FEALTY Belmere swears to Ost").get("tag_label", ""))
	out["recognise_label"] = String(ChronicleFormat.parse_event_line("RECOGNISE Ost and Belmere").get("tag_label", ""))
	var cat := M5QuestCatalog.new()
	cat.load_all()
	var eng := M5BeatEngine.new(cat, 7)
	var opts: Array = eng.call("_build_resolution_options", "shortage", 11, {"place": "Ashford", "good": "grain"}, {})
	out["n_options"] = opts.size()
	out["option0"] = String((opts[0] as Dictionary).get("label", "")) if not opts.is_empty() else ""
	out["option0_coin"] = int((opts[0] as Dictionary).get("coin_reward", -1)) if not opts.is_empty() else -1
	out["prize"] = String(QuestDirector._prose("bindings").get("prize", ""))
	out["meeting_house"] = str(QuestNamesT.meeting_house_names())
	var rd := HamletResidents._ResDraw.new(5)
	out["knapper_role"] = String(HamletResidents._household_role({"type": "knapper_hut"}, null, rd))
	out["smithy_role"] = String(HamletResidents._household_role({"type": "smithy"}, null, HamletResidents._ResDraw.new(5)))
	out["cottage_roles"] = str(HamletThemeT.resident_roles("cottage"))
	out["ochra_sex"] = String(HamletResidents._guess_sex("Ochra Flint", 2))
	out["furnish_pit"] = String(StructureRegistry.furnish_archetypes().get(&"pit_dwelling", &""))
	out["furnish_tavern"] = String(StructureRegistry.furnish_archetypes().get(&"tavern", &""))
	var bh: Dictionary = RumourContractEngine.archetype_specs().get("bounty_hunt", {})
	out["bounty_badge"] = String(bh.get("badge", ""))
	out["bounty_escrow"] = "%s:%d" % [type_string(typeof(bh.get("base_escrow_cp"))), int(bh.get("base_escrow_cp", -1))]
	out["n_archetypes"] = RumourContractEngine.archetype_specs().size()
	return out


func _second_theme_stub(gs: GameSession) -> void:
	_check(DirAccess.dir_exists_absolute(STUB_DIR), "second-theme stub fixture exists")
	var fan := _snapshot()
	# Fantasy values: what the code used to hardcode.
	_check(fan["crown_label"] == "Crown" and fan["fealty_label"] == "Fealty" and fan["recognise_label"] == "Treaty",
		"fantasy chronicle tag labels unchanged (Crown, Fealty, Treaty)")
	_check(fan["n_options"] == 4 and fan["option0"] == "Deliver Relief Grain at Fair Price" and fan["option0_coin"] == 75,
		"fantasy shortage resolutions unchanged (4 branches, first 'Deliver Relief Grain at Fair Price', 75)")
	_check(fan["prize"] == "silver", "fantasy contest prize binding unchanged (silver)")
	_check(fan["smithy_role"] == "smith" and fan["knapper_role"] != "smith", "fantasy: a smithy is a smith's, a knapper_hut is not a known type")
	_check(fan["furnish_tavern"] == "tavern_common" and fan["furnish_pit"] == "", "fantasy furnish table has tavern, no pit_dwelling")
	_check(fan["bounty_badge"] == "BOUNTY WARRANT" and fan["bounty_escrow"] == "int:240" and fan["n_archetypes"] == 6,
		"fantasy contract archetypes unchanged (6, BOUNTY WARRANT, escrow int 240)")

	ThemeData.set_pack_root("prehistoric", STUB_DIR)
	gs.theme_id = "prehistoric"
	var pre := _snapshot()
	_check(pre["crown_label"] == "Chief's Staff" and pre["fealty_label"] == "Kin-Bond",
		"stub theme: ChronicleFormat tag labels come from the theme (%s, %s)" % [pre["crown_label"], pre["fealty_label"]])
	_check(pre["recognise_label"] == "Recognise", "stub theme: a tag its table lacks shows capitalised")
	_check(pre["n_options"] == 2 and pre["option0"] == "Share the Winter Cache With Ashford" and pre["option0_coin"] == 3,
		"stub theme: M5BeatEngine resolution options come from the theme (%d, '%s')" % [pre["n_options"], pre["option0"]])
	_check(pre["prize"] == "red ochre", "stub theme: QuestDirector prize binding comes from the theme")
	_check(pre["meeting_house"] == str(["The Long Fire"]), "stub theme: QuestNames come from the theme")
	_check(pre["knapper_role"] == "smith" and pre["smithy_role"] != "smith",
		"stub theme: HamletResidents reads the theme's building groups (knapper_hut is the toolmaker's)")
	_check(pre["cottage_roles"] == str([&"gatherer", &"hunter", &"knapper"]), "stub theme: cottage role draws come from the theme")
	_check(pre["ochra_sex"] == "f", "stub theme: given-name hints come from the theme")
	_check(pre["furnish_pit"] == "cottage_living" and pre["furnish_tavern"] == "",
		"stub theme: StructureRegistry furnish table comes from the theme")
	_check(pre["bounty_badge"] == "BLOOD-DEBT MARK" and pre["bounty_escrow"] == "int:7" and pre["n_archetypes"] == 1,
		"stub theme: RumourContractEngine archetypes come from the theme (integers stay ints)")
	var changed := 0
	for k: String in fan:
		if str(fan[k]) != str(pre[k]):
			changed += 1
	_check(changed >= 15, "stub theme changes %d of %d caller outputs with no code edit" % [changed, fan.size()])

	ThemeData.set_pack_root("prehistoric", "")
	gs.theme_id = "fantasy"
	var back := _snapshot()
	_check(str(back) == str(fan), "back under fantasy every caller output is as before")
	StructureRegistry.clear_cache()
