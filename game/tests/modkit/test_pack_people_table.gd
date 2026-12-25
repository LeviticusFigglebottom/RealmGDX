extends SceneTree
## V174: one table between the Chronicle's culture numbers and the culture ids (CultureRegistry), and a people a mod brings in
## it. The world is New Journey's (WorldSetupModel, then ValleySession.boot); walked: test_pack_country_e2e.gd.
##   PT1  without packs the table is the game's own, for both generators, and everybody who turns a number into a people
##        gives the same one (houses, people, arms, the settlement planner, the picker)
##   PT2  with the kit on the game's numbers stay and the Heathkin come after them (planted: sorted in among them, they move)
##   PT3  a v2 world of New Journey: the Chronicle founds settlements of the Heathkin; the descriptor's number is theirs
##   PT4  the classic world: they have one of its seats
##   PT5  saved, the mod off: the same journey opens, the town keeps its name and its people, the log says what is missing
##        (planted: silent) and the player is told; saved and opened again without the mod it holds
##   PT6  a journey begun without the mod keeps the game's own table when the mod is turned on later
##   PT7  a broken row (a people without a file) is refused in plain words, and the game's own table stands
##   godot --headless --path game --script res://tests/modkit/test_pack_people_table.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const PACK := "heathland_kit"
const PEOPLE := "heathkin"

var u: Object
var _mods := ""


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	u = U.new("pack_people_table")
	_mods = OS.get_user_data_dir().path_join("people_mods")
	OS.set_environment("REALM_MODS_DIR", _mods)
	OS.set_environment("REALM_NO_MODS", "")
	_copy_tree(ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint/examples").path_join(PACK).simplify_path(), _mods.path_join(PACK))
	_run()
	quit(u.finish())


func _copy_tree(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f: String in DirAccess.get_files_at(src):
		DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for s: String in DirAccess.get_directories_at(src):
		_copy_tree(src.path_join(s), dst.path_join(s))


func _next_start(on: Array) -> void:
	_write("enabled.json", {"format": "realm-pack-enabled/1", "enabled": on})
	DataPacks.reset()
	DataRoot.clear_cache()
	ThemeData.clear_cache()
	StructureRegistry.clear_cache()
	SettlementPlanner.clear_cache()
	CultureDress.set_dir("")
	HeraldryGenerator._catalog_cache = {}
	CultureRegistry.begin({})


func _write(rel: String, doc: Variant) -> void:
	var p := _mods.path_join(rel)
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(JSON.stringify(doc))
	f.close()


## What each reader makes of number `i`, as text.
func _readers(i: int) -> Array:
	var sp := M6SpawnPicker.new()
	return [CultureRegistry.id_of(i), String(HamletPlanAdapter.culture_id(i)), String(CottageGrammar._culture_id(i)),
		HeraldryGenerator.culture_id_from_index(i), String(M4BiomeData.resolve_culture_id(i, &"temperate_meadow")), String(sp.call(&"_culture_meta_for", i, 1)["id"])]


func _agree(n: int) -> String:
	for i in n:
		var r := _readers(i)
		if CultureRegistry.id_of(i) == "goblin_warren":      # nobody's origin: the picker names another
			r.pop_back()
		for x: Variant in r:
			if x != r[0]:
				return "%d: %s" % [i, r]
	return ""


## A journey by New Journey's rules: {s, numbers: culture number -> settlements}.
func _journey(rules: Dictionary, seed_v := 4242) -> ValleySession:
	var ws := WorldSetupModel.new(0)
	ws.set_seed(seed_v)
	for k: String in rules:
		var r := ws.set_override(k, rules[k])
		if not bool(r.get("ok", false)):
			u.check(false, "New Journey takes %s" % k, r)
	var opts := ws.build_boot_opts()
	opts["opening_start"] = false
	var s := ValleySession.new()
	var b := s.boot(opts)
	u.check(bool(b.get("ok", false)), "the journey begins (%s)" % rules, b.get("error", ""))
	return s


static func _towns_of(s: ValleySession, id: String) -> Array:
	var out: Array = []
	for st: Dictionary in s.chronicle.call(&"get_settlements"):
		if CultureRegistry.id_of(int((s.chronicle.call(&"get_site_descriptor", int(st["id"])) as Dictionary).get("culture", -1))) == id:
			out.append(st)
	return out


func _run() -> void:
	# PT1
	_next_start([])
	var ids := (DataRoot.load_core_json("cultures/_index.json")["cultures"] as Array).map(func(c: Dictionary) -> String: return String(c.id))
	u.check(CultureRegistry.order() == ids and _agree(ids.size()) == "", "PT1 classic: seat n is row n of the index, for every reader", _agree(ids.size()))
	CultureRegistry.begin(CultureRegistry.plan({"world.generator": "v2"}))
	var by_text := ids.duplicate()
	by_text.sort()
	u.check(CultureRegistry.order() == by_text and _agree(ids.size()) == "", "PT1 v2: the place among the ids sorted by text, as the core counts, for every reader", _agree(ids.size()))
	u.check(CultureRegistry.record().is_empty() and CultureRegistry.schema_path() == DataRoot.schema_path(), "PT1 nothing to save and the core reads the game's own folder")

	# PT2
	_next_start([PACK])
	var pv := CultureRegistry.plan({"world.generator": "v2"})
	u.check(CultureRegistry.order_of(pv) == by_text + [PEOPLE], "PT2 v2: the game's numbers stay, the mod's people come after", CultureRegistry.order_of(pv))
	CultureRegistry.planted = "sorted_in"
	var bad := CultureRegistry.order_of(CultureRegistry.plan({"world.generator": "v2"}))
	u.check(bad.slice(0, by_text.size()) != by_text, "PT2 planted: sorted in among them, the game's numbers move", bad)
	CultureRegistry.planted = ""

	# PT3
	var rules := {"world.generator": "v2", "culture.weights": {PEOPLE: 8.0}, "biomes.enabled": ["ember_heath", "temperate_meadow", "mixed_forest", "highland_moor"]}
	var s := _journey(rules)
	var mine := _towns_of(s, PEOPLE)
	u.check(CultureRegistry.index_of(PEOPLE) == by_text.size() and not mine.is_empty(), "PT3 the Chronicle founded %d settlements of the mod's people (number %d)" % [mine.size(), CultureRegistry.index_of(PEOPLE)])
	u.check(_agree(by_text.size() + 1) == "", "PT3 every reader names them by that number", _agree(by_text.size() + 1))
	if mine.is_empty():
		return
	var town: Dictionary = mine[0]
	var facts: Dictionary = SettlementPlanner.facts_from(s.chronicle, {"inputs": {"settlement_ids": [int(town["id"])]}})
	u.check(String((facts.get(int(town["id"]), {}) as Dictionary).get("culture", "")) == PEOPLE, "PT3 the country's planner builds it as theirs", facts)
	u.check(CultureRegistry.builders_of(PEOPLE) == StringName(PEOPLE) and _is_heath_name(), "PT3 by their own houses' rules, and its children have their names")

	# PT4: read from the plan, then in a world
	var c := _journey({"culture.count": 5}, 7)
	u.check(CultureRegistry.order().slice(0, 4) == ids.slice(0, 4) and CultureRegistry.id_of(4) == PEOPLE and not _towns_of(c, PEOPLE).is_empty(),
		"PT4 classic: the last of the five seats is theirs, with %d settlements" % _towns_of(c, PEOPLE).size(), CultureRegistry.order())
	c.release()

	# PT5
	CultureRegistry.begin(CultureRegistry.plan(s.game_session.config_overrides))
	var dir := OS.get_user_data_dir().path_join("people_saves")
	DirAccess.make_dir_recursive_absolute(dir)
	var hash0 := String(s.chronicle.call(&"state_hash"))
	u.check(bool(s.save_valley(dir.path_join("a.rlmsav")).get("ok", false)), "PT5 saved")
	s.release()
	for round: int in 2:
		_next_start([])
		var off := ValleySession.new()
		off.boot({"seed": 1})
		var got := off.load_valley(dir.path_join("a.rlmsav" if round == 0 else "b.rlmsav"))
		u.check(bool(got.get("ok", false)) and String(off.chronicle.call(&"state_hash")) == hash0, "PT5 the mod off: the journey opens, its world the same (round %d)" % (round + 1), got.get("error", ""))
		if not bool(got.get("ok", false)):
			return
		var there := _towns_of(off, PEOPLE)
		u.check(there.size() == mine.size() and String(there[0]["name"]) == String(town["name"]) and String(town["name"]).length() > 2 and not String(town["name"]).contains(PEOPLE),
			"PT5 the town is still %s, of the same people" % String(town["name"]))
		CultureRegistry.planted = "silent"
		HamletPlanAdapter.culture_id(PEOPLE)
		u.check(CultureRegistry.said().is_empty(), "PT5 planted: silent, nobody would know whose houses these are")
		CultureRegistry.planted = ""
		u.check(HamletPlanAdapter.culture_id(PEOPLE) == CultureRegistry.plain() and HamletPeople.generate(PEOPLE, "given_f", 3, 9) != "" and CultureRegistry.said().size() >= 2,
			"PT5 without its rules it builds and names plainly, and the log says so", CultureRegistry.said())
		u.check(CultureRegistry.off_words().contains("Heathkin") and CultureRegistry.off_words().contains("Heathland") and CultureRegistry.off_words().contains("goes on"), "PT5 the player is told: %s" % CultureRegistry.off_words())
		if round == 0:
			off.chronicle.call(&"run_years", 3)
			hash0 = String(off.chronicle.call(&"state_hash"))
			u.check(bool(off.save_valley(dir.path_join("b.rlmsav")).get("ok", false)), "PT5 three years on it is saved without the mod")
			mine = _towns_of(off, PEOPLE)
			town = mine[0] if not mine.is_empty() else {"name": ""}
		off.release()

	# PT6
	_next_start([])
	var plain := _journey({"world.generator": "v2"}, 9)
	u.check(bool(plain.save_valley(dir.path_join("c.rlmsav")).get("ok", false)), "PT6 a journey begun without the mod is saved")
	plain.release()
	_next_start([PACK])
	var late := ValleySession.new()
	late.boot({"seed": 1})
	var lg := late.load_valley(dir.path_join("c.rlmsav"))
	u.check(bool(lg.get("ok", false)) and CultureRegistry.order() == by_text and CultureRegistry.record().is_empty(), "PT6 opened with the mod on it keeps the game's own table", [lg.get("error", ""), CultureRegistry.order()])
	late.release()

	# PT7
	_write("hollow/pack.json", {"format": "realm-pack/1", "id": "hollow", "name": "Hollow", "version": "1.0.0"})
	_write("hollow/data/cultures/_index.json", {"cultures": [{"id": "hollowfolk", "kind": "people"}]})
	_next_start(["hollow"])
	var why := (DataPacks.report()["events"] as Array).filter(func(e: Dictionary) -> bool: return String(e.severity) == "error").map(func(e: Dictionary) -> String: return String(e.reason))
	u.check(why.size() == 1 and String(why[0]).contains("the people 'hollowfolk' has no file cultures/hollowfolk.json"), "PT7 a people without a file is refused", why)
	u.check(CultureRegistry.pack_peoples().is_empty() and not CultureRegistry.is_told(CultureRegistry.plan({"world.generator": "v2"})), "PT7 and the game's own table stands")


## Its names are of its own making: a family name of the heath's words.
func _is_heath_name() -> bool:
	var own: Dictionary = HamletPeople._rules(PEOPLE).get("rules", {})
	return own.has("heath_a") and not (HamletPeople._rules("hearthfolk").get("rules", {}) as Dictionary).has("heath_a")
