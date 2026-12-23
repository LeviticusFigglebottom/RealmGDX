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
const STUB_DIR := "themes/prehistoric"   # the shipped theme folder data/themes/prehistoric (DataRoot-relative)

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
	_check(QuestNamesT.rival_names().size() == 6 and str(QuestNamesT.rival_names()[0]) == "Baldwin Longstride",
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

	# A theme without the file falls back to the default theme's copy. Asked of a theme id with no folder at all
	# (data/themes/prehistoric/ ships its own quests now, so it is no longer the "missing pack").
	gs.theme_id = "zz_folderless"
	var has_pre := DirAccess.dir_exists_absolute(DataRoot.path("themes/zz_folderless"))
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
		gs.theme_id = "zz_folderless"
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
	out["work_knapper"] = str(HamletThemeT.work_order(&"knapper", ["default"]))
	out["work_farmer"] = str(HamletThemeT.work_order(&"farmer", ["default"]))
	out["furnish_pit"] = String(StructureRegistry.furnish_archetypes().get(&"pit_dwelling", &""))
	out["furnish_tavern"] = String(StructureRegistry.furnish_archetypes().get(&"tavern", &""))
	var bh: Dictionary = RumourContractEngine.archetype_specs().get("bounty_hunt", {})
	out["bounty_badge"] = String(bh.get("badge", ""))
	out["bounty_escrow"] = "%s:%d" % [type_string(typeof(bh.get("base_escrow_cp"))), int(bh.get("base_escrow_cp", -1))]
	out["n_archetypes"] = RumourContractEngine.archetype_specs().size()
	out["unworded_24"] = ChronicleFormat.unworded_event(24)
	out["unworded_other"] = ChronicleFormat.unworded_event(99)
	out["prose_kind_25"] = ChronicleFormat.prose("EVENT", "kind 25")
	out["due_day"] = ChronicleFormat.format_due_day(ChronicleFormat.TICKS_PER_MONTH * 11 + ChronicleFormat.TICKS_PER_DAY * 11)
	out["calendar_tick"] = ChronicleFormat.format_calendar_tick(ChronicleFormat.TICKS_PER_YEAR + ChronicleFormat.TICKS_PER_DAY)
	out["site_outskirts"] = String(QuestDirector._prose("bindings").get("site_outskirts", "")) % "Ashford"
	out["m5_site_ridge"] = String(M5BeatEngine.beat_prose().get("site_wolf_ridge", "")) % "Ashford"
	out["svc_buy"] = SettlementServices.word("buy") % ["salt", 3]
	out["svc_bed"] = SettlementServices.word("bed_title")
	out["svc_material"] = String(SettlementServices._with_material({}).get("realm_material", ""))
	out["settlement_inn"] = HamletThemeT.settlement_lodging_type()
	out["settlement_homes"] = str([HamletThemeT.settlement_types("homes"), HamletThemeT.settlement_types("rich_homes"),
		HamletThemeT.settlement_types("poor_drop")])
	out["settlement_lodging_kinds"] = str(HamletThemeT.settlement_types("lodging_kinds"))
	out["gather_halls"] = str(HamletThemeT.building_group("gather_hall"))
	return out


func _second_theme_stub(gs: GameSession) -> void:
	_check(DirAccess.dir_exists_absolute(DataRoot.path(STUB_DIR)), "second-theme folder data/themes/prehistoric exists")
	var fan := _snapshot()
	var fan_words := _fantasy_words(_moved_table_output())
	var distinct := {}
	for h in fan_words:
		distinct[h.get_slice("\t", 0)] = true
	_check(fan_words.size() >= 20, "the fantasy-word scan is live: %d hits, %d words in the same output under fantasy (%s...)" % [
		fan_words.size(), distinct.size(), ", ".join(PackedStringArray(distinct.keys().slice(0, 10)))])
	# Fantasy values: what the code used to hardcode.
	_check(fan["crown_label"] == "Crown" and fan["fealty_label"] == "Fealty" and fan["recognise_label"] == "Treaty",
		"fantasy chronicle tag labels unchanged (Crown, Fealty, Treaty)")
	_check(fan["n_options"] == 4 and fan["option0"] == "Deliver Relief Grain at Fair Price" and fan["option0_coin"] == 75,
		"fantasy shortage resolutions unchanged (4 branches, first 'Deliver Relief Grain at Fair Price', 75)")
	_check(fan["prize"] == "a purse", "fantasy contest prize binding is X's one money word (a purse; it was silver, VOICE.md 4)")
	_check(fan["smithy_role"] == "smith" and fan["knapper_role"] != "smith", "fantasy: a smithy is a smith's, a knapper_hut is not a known type")
	_check(fan["work_farmer"] == str(["barn", "farm", "yard", "stall"]) and fan["work_knapper"] == str(["default"]),
		"fantasy work-site order unchanged (farmer: barn, farm, yard, stall)")
	_check(fan["furnish_tavern"] == "tavern_common" and fan["furnish_pit"] == "", "fantasy furnish table has tavern, no pit_dwelling")
	_check(fan["bounty_badge"] == "BOUNTY WARRANT" and fan["bounty_escrow"] == "int:240" and fan["n_archetypes"] == 6,
		"fantasy contract archetypes unchanged (6, BOUNTY WARRANT, escrow int 240)")
	_check(fan["unworded_24"] == "an army is raised" and fan["unworded_other"] == "something the annals do not name"
		and fan["prose_kind_25"].to_lower().contains("an army goes home"),
		"fantasy words for the chronicle's unworded event kinds unchanged (%s)" % fan["prose_kind_25"])
	_check(fan["settlement_inn"] == "tavern" and fan["settlement_homes"] == str([["cottage"], ["townhouse"], ["townhouse", "shop_house"]]),
		"fantasy settlement types unchanged (lodging tavern, homes cottage, rich townhouse, poor drops townhouse and shop_house)")
	_check(fan["gather_halls"] == str(["tavern", "tavern_hall", "longhouse"]), "fantasy dusk gathering halls unchanged")
	_check(fan["settlement_lodging_kinds"] == str(["tavern", "inn", "wayside_inn"]), "fantasy plan lodging kinds unchanged (tavern, inn, wayside_inn)")
	_check(fan["due_day"] == "12th of Snowend, Year 0" and fan["calendar_tick"] == "Day 2 of Firstthaw, Year 1",
		"fantasy month names in chronicle dates unchanged (%s; %s)" % [fan["due_day"], fan["calendar_tick"]])
	_check(fan["site_outskirts"] == "Ashford Outskirts" and fan["m5_site_ridge"] == "The Wolf Ridge above Ashford",
		"fantasy threat-quest site names unchanged (%s; %s)" % [fan["site_outskirts"], fan["m5_site_ridge"]])
	_check(fan["svc_buy"] == "Buy salt for 3 cp" and fan["svc_bed"] == "The Inn" and fan["svc_material"] == "forge_iron",
		"fantasy settlement stall and bed card words unchanged (%s, %s, %s)" % [fan["svc_buy"], fan["svc_bed"], fan["svc_material"]])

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
	_check(pre["work_knapper"] == str(["craft", "yard"]) and pre["work_farmer"] == str(["default"]),
		"stub theme: HamletSchedule work-site order comes from the theme (knapper -> craft, yard)")
	_check(pre["furnish_pit"] == "cottage_living" and pre["furnish_tavern"] == "",
		"stub theme: StructureRegistry furnish table comes from the theme")
	_check(pre["bounty_badge"] == "BLOOD-DEBT MARK" and pre["bounty_escrow"] == "int:7" and pre["n_archetypes"] == 1,
		"stub theme: RumourContractEngine archetypes come from the theme (integers stay ints)")
	_check(pre["unworded_24"] == "the hunters gather" and pre["unworded_other"] == "a thing the elders do not tell"
		and pre["prose_kind_25"].to_lower().contains("the hunters disperse"),
		"stub theme: ChronicleFormat words for unworded event kinds come from the theme (%s)" % pre["prose_kind_25"])
	_check(pre["settlement_inn"] == "guest_hut" and pre["settlement_homes"] == str([["pit_dwelling"], ["hide_lodge"], ["hide_lodge"]]),
		"stub theme: SettlementPlanner's rule-added building types come from the theme")
	_check(pre["gather_halls"] == str(["fire_lodge"]), "stub theme: HamletSchedule's gathering halls come from the theme")
	_check(pre["settlement_lodging_kinds"] == str(["guest_hut"]), "stub theme: SettlementPlanner's lodging kinds come from the theme")
	_check(pre["due_day"] == "12th of Crust Moon, Year 0" and pre["calendar_tick"] == "Day 2 of Melt Moon, Year 1",
		"stub theme: ChronicleFormat month names come from the theme")
	_check(pre["site_outskirts"] == "the hunting grounds of Ashford" and pre["m5_site_ridge"] == "the wolf rocks above Ashford",
		"stub theme: QuestDirector and M5BeatEngine threat site names come from the theme")
	_check(pre["svc_buy"] == "Swap for salt (3 shells)" and pre["svc_bed"] == "The Guest Hut" and pre["svc_material"] == "hide_bone",
		"stub theme: SettlementServices card words and material come from the theme")
	_theme_words_check(_moved_table_output(), "stub theme")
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


## The fantasy words of tools/theme_lint/terms.json (the theme lint's list), as one whole-word pattern.
func _terms_regex() -> RegEx:
	var path := DataRoot.dir().get_base_dir().path_join("tools/theme_lint/terms.json")
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var words: Array[String] = []
	if doc is Dictionary:
		for g: Variant in ((doc as Dictionary).get("groups", {}) as Dictionary).values():
			for w: Variant in (g as Dictionary).get("terms", []):
				words.append(String(w).to_lower())
	words.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var esc: Array[String] = []
	for w in words:
		esc.append(w.replace(".", "\\.").replace("-", "\\-"))
	var rx := RegEx.new()
	rx.compile("(?<![a-z])(" + "|".join(esc) + ")(?![a-z])")
	return rx


## Each "word<TAB>text" hit of a fantasy word in the strings.
func _fantasy_words(texts: Array[String]) -> Array[String]:
	var rx := _terms_regex()
	var out: Array[String] = []
	for t in texts:
		for m in rx.search_all(t.to_lower()):
			out.append("%s\t%s" % [m.get_string(1), t])
	return out


func _theme_words_check(texts: Array[String], label: String) -> void:
	var hits := _fantasy_words(texts)
	for h in hits.slice(0, 12):
		print("       fantasy word under %s: %s" % [label, h])
	_check(texts.size() >= 150 and hits.is_empty(),
		"%s: no fantasy word in %d strings the planners and quest directors make from theme tables" % [label, texts.size()])


## What the callers make from the tables this lane moved to theme data, through the callers' own code paths:
## QuestDirector complications, fallback beats and world-settled causes; M5BeatEngine resolution options, moot
## solvers and callback lines; RumourContractEngine archetype text, clues, rumour line and issuer fallback;
## chronicle tag labels; quest names; hamlet role and building groups; furnish table. Place and person names come
## from the test's own context, so they carry no theme.
func _moved_table_output() -> Array[String]:
	var out: Array[String] = []
	var qdata := QuestDataT.new()
	qdata.load_all()
	var ctx := {
		"settlement_names": {101: "Riverbend", 102: "Stonecliff", 103: "Ashmoor"},
		"settlements_by_id": {101: {"id": 101, "name": "Riverbend", "famine": true, "unrest": 0.35, "ruined": 1}},
		"notables_by_id": {201: {"id": 201, "name": "Tor", "role": "official", "residence": 101},
			202: {"id": 202, "name": "Ochra", "role": "merchant", "residence": 101},
			203: {"id": 203, "name": "Ash-Hand", "role": "farmer", "residence": 101}},
		"notables_by_settlement": {101: [{"id": 201, "name": "Tor", "role": "official", "residence": 101},
			{"id": 202, "name": "Ochra", "role": "merchant", "residence": 101},
			{"id": 203, "name": "Ash-Hand", "role": "farmer", "residence": 101}]},
		"caravans_by_id": {301: {"id": 301, "origin": 102, "destination": 101, "status": "trade", "progress": 420}},
	}
	var kinds := [["shortage", [101]], ["threat", [101, 203]], ["caravan_missing", [301]], ["feud", [202, 203]],
		["debt", [203, 202]], ["missing_person", [203]]]
	for seed_i in range(1, 4):
		var dir := QuestDirector.new(qdata, seed_i)
		for ki in kinds.size():
			for st: String in ["open", "moot"]:
				var q := dir.materialize_situation({"id": 7000 + seed_i * 20 + ki * 2 + (1 if st == "moot" else 0),
					"kind_token": kinds[ki][0], "state_token": st, "place": 101, "created": 1000000,
					"clock_start": 1000000, "due": 1008640, "days_remaining": 3, "ticks_remaining": 4320,
					"ladder_token": "standard", "clock_stage_token": "crisis", "urgency": 0.7, "subkind": 0,
					"wanting": [201], "subjects": kinds[ki][1]}, ctx, 1005760)
				for c: Variant in q.get("complications", []):
					for k: String in ["title", "summary", "beat_line"]:
						out.append(String((c as Dictionary).get(k, "")))
				if st == "moot":
					out.append(String(q.get("moot_cause", "")))
	for k: Variant in ["shortage", "threat", "feud", "debt", "missing_person", "caravan_missing", "heresy"]:
		out.append(QuestDirector._extract_cause_summary([], "moot", String(k), "Riverbend"))
	for v: Variant in (QuestDirector._prose("fallback_beat_prose") as Dictionary).values():
		out.append(String(v))
	out.append(String(QuestDirector._prose("bindings").get("prize", "")))
	# M5: resolution options for every kind, and quests the world settles alone.
	var cat := M5QuestCatalog.new()
	cat.load_all()
	var m5_ctx := {"settlement_names": {1001: "Riverbend", 1002: "Stonecliff"}, "notables_by_id": {}, "notables_by_settlement": {}}
	var all_kinds: Array[String] = []
	all_kinds.append_array(M5QuestCatalog.CORE_12_SITUATION_KINDS)
	all_kinds.append_array(M5QuestCatalog.EXTENDED_SITUATION_KINDS)
	for seed_i in range(1, 4):
		var eng := M5BeatEngine.new(cat, seed_i)
		for ki in all_kinds.size():
			var opts: Array = eng.call("_build_resolution_options", all_kinds[ki], 300 + ki,
				{"place": "Riverbend", "giver": "Tor", "rival": "Ash-Hand", "tavern": "Long Fire"}, {})
			for o: Variant in opts:
				out.append(String((o as Dictionary).get("label", "")))
				out.append(String((o as Dictionary).get("hook", "")))
			eng.materialize_quest({"id": 400000 + seed_i * 100 + ki, "kind_token": all_kinds[ki], "place": 1001,
				"state_token": "open", "created": 1440 * 30, "stakes": 0.6}, m5_ctx, 1440 * 32)
		for q: Dictionary in eng.get_all_quests():
			eng.tick_quest(String(q["quest_id"]), 1440 * 400)
		for q: Dictionary in eng.get_all_quests():
			if String(q.get("state", "")) == "moot":
				out.append(String(q.get("moot_cause", "")))
				out.append(String((q.get("resolution", {}) as Dictionary).get("callback_summary", "")))
	# Rumour contracts: every archetype's shown text, its clues, the rumour line and the issuer fallback.
	var b := {"place": "Riverbend", "faction": "the River Kin", "issuer": "Tor", "culprit": "Ochra", "herring": "Ash-Hand",
		"inn2": "Tor", "inn3": "Ochra"}  # theme-lint: ok (clue binding keys)
	for spec: Variant in RumourContractEngine.archetype_specs().values():
		var sd: Dictionary = spec
		for k: String in ["badge", "reward_title"]:
			out.append(String(sd.get(k, "")))
		for k: String in ["headline_tpl", "brief_tpl"]:
			out.append(RumourContractEngine._render_tpl(String(sd.get(k, "")), b))
		for k: String in ["motive_pool", "alibi_pool"]:
			for line: Variant in sd.get(k, []):
				out.append(RumourContractEngine._render_tpl(String(line), b))
	for clues: Variant in RumourContractEngine.archetype_clue_templates().values():
		for cl: Variant in (clues as Dictionary).values():
			out.append(String((cl as Dictionary).get("title", "")))
			out.append(String((cl as Dictionary).get("loc", "")))
			out.append(RumourContractEngine._render_tpl(String((cl as Dictionary).get("tpl", "")), b))
	var rp: Dictionary = RumourContractEngine.archetype_text("prose")
	out.append(String(rp.get("rumour_line", "%s %s")) % ["Riverbend", "a raid"])
	out.append(String(rp.get("issuer_fallback", "%s")) % "Riverbend")
	# Chronicle tag labels, quest names, hamlet groups, furnish table.
	for tag: String in ChronicleFormat.CLI_TAGS:
		out.append(String(ChronicleFormat.parse_event_line("%s Riverbend" % tag).get("tag_label", "")))
	for k: int in [24, 25, 26, 99]:
		out.append(ChronicleFormat.unworded_event(k))
	out.append(HamletThemeT.settlement_lodging_type())
	for g: String in ["homes", "rich_homes", "poor_drop", "lodging_kinds"]:
		for t: Variant in HamletThemeT.settlement_types(g):
			out.append(String(t))
	out.append_array(ChronicleFormat.month_names())
	for k: String in ["site_outskirts", "site_wolf_ridge"]:
		out.append(String(QuestDirector._prose("bindings").get(k, "%s")) % "Riverbend")
		out.append(String(M5BeatEngine.beat_prose().get(k, "%s")) % "Riverbend")
	var sw: Variant = ThemeData.table(SettlementServices.WORDS_REL).get("text", {})
	for k: Variant in sw:
		out.append(SettlementServices.word(String(k)))
	for lst: Array in [QuestNamesT.meeting_house_names(), QuestNamesT.rival_names(), QuestNamesT.male_given_names(),
			QuestNamesT.female_given_names()]:
		for n: Variant in lst:
			out.append(String(n))
	for g: String in ["cottage", "spouse", "rank_up", "bench", "shrine_keeper"]:
		for r: Variant in HamletThemeT.resident_roles(g):
			out.append(String(r))
	for g: String in ["smith", "merchant", "farm", "workplace", "workplace_first", "notable_home_fallback", "gather_hall"]:
		for t: Variant in HamletThemeT.building_group(g):
			out.append(String(t))
	var fa := StructureRegistry.furnish_archetypes()
	for k: Variant in fa:
		out.append("%s %s" % [String(k), String(fa[k])])
	var kept: Array[String] = []
	for t in out:
		if not t.strip_edges().is_empty():
			kept.append(t)
	return kept
