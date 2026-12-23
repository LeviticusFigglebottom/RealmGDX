extends SceneTree
## Cloud PR gate: a world opens as its words say, and its dangers walk the valley's own roads.
##   WO01 Shattered Provinces opens on a war in every seed tried, the realm he begins in, in most; the same seed the same day
##   WO02 a world of rare wars is not kept waiting (The Old Empire: no day added)
##   WO03 the road's facts: beasts, the dead and outlaws weigh more where the rules bring them, and are as before elsewhere
##   WO04 the roads of a Dark Age are less quiet; a traveller's own rate still counts, and 0 is still none
##   WO05 a colony's share is asked in a colony's words; a crown's collector keeps his
##   WO07 when the war is others', the people can name who fights
##   WO06 planted fault: without the wait the realm he begins in is at peace in more of the same seeds, a third at least
##
##   godot --headless --path game --script res://tests/pr/test_world_opening.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const JK := preload("res://core/journey_knobs.gd")
const JS := preload("res://scenes/valley/journey_start.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const SEEDS: Array[int] = [11, 1, 2, 3, 4, 5, 6, 7]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _grown(sc: M6SchemaConfig, sd: int, years: int) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"create_with", DataRoot.preset_path(sc.active_preset_id), sd, DataRoot.schema_path(), sc.build_chronicle_sets())
	ch.call(&"run_years", years)
	return ch


func _wars(ch: Object) -> Array:
	var roster: Array = _menu._start_roster() if _menu != null and _menu.watch_mode.ch == ch else M6SpawnPicker.new().inspect_settlements(ch)   # what New Journey shows
	var own := 0
	for t: Dictionary in ch.call(&"get_settlements"):
		if int(t["id"]) == int((roster[0] as Dictionary)["id"]):
			own = int(t.get("owner", 0))
			_home_people = int(t["population"])
	var n := 0
	var mine := false
	for r: Dictionary in ch.call(&"get_realms"):
		if bool(r["alive"]) and int(r["wars"]) > 0:
			n += 1
			mine = mine or int(r["id"]) == own
	return [n, mine]


## The Chronicle New Journey hands over for this world, grown by the menu itself.
func _menu_world(preset: String, sd: int) -> Object:
	if _menu == null:
		var tmp := OS.get_user_data_dir().path_join("pr_opening")
		DirAccess.make_dir_recursive_absolute(tmp)
		var la: RealmLauncher = FD.make_launcher(self, tmp, "opening")
		for _i in 3:
			await process_frame
		_menu = la.menu_node
	_menu.select_preset(preset)
	_menu.set_world_seed(sd)
	_menu._grow_prologue()
	return _menu.watch_mode.ch


var _menu: MainMenu = null
var _home_people := 0


func _session(ov: Dictionary, preset := "old_empire") -> ValleySession:
	var vs := ValleySession.new()
	var gs := GameSession.new(11, "", false)
	gs.config_overrides = JK.world_rules(preset, ov)
	vs.game_session = gs
	return vs


func _go() -> void:
	await process_frame
	var u = U.new("world_opening")
	var sc := M6SchemaConfig.new()
	sc.load_all()
	sc.apply_preset("shattered_provinces")
	var open := []
	var peace_before := 0
	for sd in SEEDS:
		# Before: the world as the prologue leaves it, on the day the player would have arrived.
		var old := _grown(sc, sd, 80)
		var town := JK.first_town(old)
		old.call(&"run_to_tick", int(JS.opening_start(int(old.call(&"get_tick")), JK._culture_of(old, int(town["id"])), JS.DEFAULT_NEAR_HOLIDAY_DAYS)["tick"]))
		peace_before += 0 if bool(_wars(old)[1]) else 1
		# Now: what New Journey itself grows, read on the day he does arrive.
		var ch := await _menu_world("shattered_provinces", sd)
		var t0 := int(ch.call(&"get_tick"))
		ch.call(&"run_to_tick", int(JS.opening_start(t0, JK._culture_of(ch, int(JK.first_town(ch)["id"])), _menu._opening_near)["tick"]))
		open.append([sd, "year %d" % int(ch.call(&"get_year")), _wars(ch), (int(ch.call(&"get_tick")) - t0) / 1440, _home_people])
	var again := await _menu_world("shattered_provinces", 11)
	var third := await _menu_world("shattered_provinces", 11)
	print("openings on the day he arrives [seed, year, [realms at war, his own], days run on after the wait, people in his town]: ", open, " | his own at peace before: ", peace_before)
	var own_now := open.filter(func(o: Array) -> bool: return bool(o[2][1])).size()
	u.check(open.all(func(o: Array) -> bool: return int(o[2][0]) > 0 and int(o[3]) == 0) and own_now >= 7
		and String(again.call(&"state_hash")) == String(third.call(&"state_hash")), "WO01 a feuding land opens on a war, on the day itself", open)
	u.check(peace_before > SEEDS.size() - own_now and peace_before * 3 >= SEEDS.size(), "WO06 planted fault: without the wait his realm is more often at peace that day", [peace_before, own_now])
	sc.apply_preset("old_empire")
	u.check(int(JK.wait_for_war(_grown(sc, 11, 5), sc)["tick"]) == 0, "WO02 a world of rare wars is not kept waiting")
	var facts := {}
	for p: String in ["old_empire", "shattered_provinces", "dark_age"]:
		facts[p] = TownWorld.levels(JK.world_rules(p, {}))
	var kinds: Dictionary = (DataRoot.load_json("surfacing/wild_encounters.json") as Dictionary)["kinds"]
	var beast: Dictionary = kinds["beast_on_kill"]["weight"]["add"]
	var hw: Dictionary = kinds["highwaymen"]["weight"]["add"]
	u.check(float(beast.get("wild_world", 0.0)) > 1.0 and float(hw.get("outlaw_world", 0.0)) > 1.0 and int(facts["dark_age"]["wild"]) == 4 and int(facts["dark_age"]["undead"]) == 3
		and int(facts["shattered_provinces"]["bandits"]) == 3 and int(facts["old_empire"]["wild"]) == 1
		and TownWorld.facts(3, {}, 9, JK.world_rules("dark_age", {}))["dread"] and not TownWorld.facts(3, {}, 9, {})["dread"]
		and (DataRoot.load_json("surfacing/wild_encounters.json") as Dictionary)["words"].has("news_wild"), "WO03 the rules weigh on who is met", facts)
	var rate := func(ov: Dictionary, p := "old_empire") -> float: return WildEncounters.rate_of(_session(ov, p))
	var rates := [rate.call({}), rate.call({}, "dark_age"), rate.call({"travel.encounter_rate": 2.0}, "dark_age"), rate.call({"travel.encounter_rate": 0.0}, "dark_age")]
	u.check(is_equal_approx(rates[0], 1.0) and rates[1] > 1.4 and rates[2] > rates[1] and rates[3] == 0.0, "WO04 the roads of a dark age", rates)
	var far := TownWorld.facts(5, {"id": 1, "settlements": 3, "wars": 0}, 9, {}, [{"id": 2, "name": "A", "wars": 1, "settlements": 3, "at_war_with": [3]}, {"id": 3, "name": "B", "wars": 1, "settlements": 3, "at_war_with": [2]}])
	u.check(far.get("far_a") == "A" and far.get("far_b") == "B" and not TownWorld.facts(5, {}, 9, {}).has("far_a"), "WO07 a war of others is named", far)
	var said := {}
	for p: String in ["frontier_colonies", "old_empire"]:
		var vs := ValleySession.new()
		vs.boot({"preset": p, "seed": 11, "jump_in_year": 40 if p == "frontier_colonies" else 5})
		var colony := 0
		for r: Dictionary in vs.chronicle.call(&"get_realms"):
			if bool(r["alive"]) and (String(r["government"]) == "colony") == (p == "frontier_colonies"):
				colony = int(r["id"])
				break
		var rc := RealmCollectors.of(vs)
		rc.visit = {"realm": colony, "realm_name": "R", "collector": "C"}
		said[p] = [colony != 0, rc._title("tithe_card"), rc._line("tithe_coming")]
	u.check(bool(said["frontier_colonies"][0]) and String(said["frontier_colonies"][2]).contains("No crown") and String(said["old_empire"][2]).contains("collector of {realm}"),
		"WO05 a colony's share in a colony's words", said)
	quit(u.finish())
