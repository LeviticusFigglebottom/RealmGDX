extends SceneTree
## Cloud PR gate (QA WORLDS_1): a newcomer who reads no notice board can tell which world he chose on the first evening.
## New Journey as the menu grows it (the prologue, the wait for a war), seed 11, three worlds.
##   FE01 the card he begins with says one thing of this world, before it asks its question; the three differ
##   FE02 the first stranger he speaks to says who rules or what is wrong
##   FE03 people come in from the next town in a Dark Age and in a war, by name; nobody in a quiet empire
##   FE04 the night outside costs more in a Dark Age: hungrier wolves that follow farther, busier roads after dark
##   FE05 a loaded journey is not given the first day's refugees again
##   FE07 a notice whose trouble has struck says so, instead of days that run backwards
##   FE08 in the feuding land the war is his own realm's in the journey itself, at the minute he arrives; The Old Empire is
##        one vast realm then (since it opens after 100 years, 2026-12-23, it may be at war as well: FE01 and FE03 allow it)
##   FE09 a chosen way to begin has the same sentence on its own card; the road greets by night as by night
##   FE10 by night in a Dark Age waiting beside a feeding pack is a risk; by day, or in The Old Empire, it is not
##   FE06 planted fault: with the old hand-over (no rules told) the Dark Age's wolves and nights are The Old Empire's
##
##   godot --headless --path game --script res://tests/pr/test_first_evening.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const WORLDS: Array[String] = ["old_empire", "shattered_provinces", "dark_age"]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _begin(preset: String) -> Array:
	var tmp := OS.get_user_data_dir().path_join("pr_eve_" + preset)
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, preset)
	for _i in 3:
		await process_frame
	la.menu_node.select_preset(preset)
	la.menu_node.set_world_seed(11)
	var cfg: Dictionary = la.menu_node.launch_new_world()
	if not bool(cfg.get("ok", false)):
		push_error("journey: " + String(cfg.get("error", "")))
	for _i in 40:
		await process_frame
	return [la, la.active_world as LivingValley]


func _go() -> void:
	await process_frame
	var u = U.new("first_evening")
	var got := {}
	for p: String in WORLDS:
		var a := await _begin(p)
		var v: LivingValley = a[1]
		var o := ValleyOrientation.of(v)
		v.session.deeds.ensure()
		var dlg: Object = v.session.deeds.dialogue
		var st: Object = v.session.deeds.store
		var pid := int(v.session.deeds.join_slot(v.local_slot))
		var ids: Array = st.persons.keys().filter(func(i: int) -> bool: return i != pid and String(st.token(int(st.persons[i].get("role", 0)))).begins_with("role."))
		ids.sort()
		var lines: Array = (dlg.choose(pid, int(ids[0]), "open") as Dictionary).get("lines", [])
		var rc := RealmCollectors.of(v.session)
		var ce: ValleyCombatEncounters = null
		for n: Node in v.find_children("*", "", true, false):
			if n is ValleyCombatEncounters:
				ce = n
		var wolf0 := float(ce._wolves[0]["attack_damage"])
		for w: Dictionary in ce._wolves:
			ce._brain_init(w)                       # as in play: the strikes' base is set before the pack is roused
		var hunger := ce.wolf_hunger()
		ce._wolves[0]["attack_damage"] = float(ce._wolves[0]["base_damage"])      # what the next strike is reckoned from
		var had: Variant = v.session.journey.get("experience", {})
		v.session.journey["experience"] = {"id": "sandbox", "road": "sandbox"}
		var chosen := String(o.way_words().get("body", ""))
		v.session.journey["experience"] = had
		got[p] = {"card": String(o.road_offer().get("body", "")), "seen": o.world_seen(), "chosen": chosen, "first": lines.map(func(l: Dictionary) -> String: return "%s: %s" % [l.get("kind", ""), l.get("text", "")]),
			"refugees": rc.refugees.map(func(g: Dictionary) -> String: return "%s from %s" % [", ".join(PackedStringArray(g["names"])), g["place"]]), "hunger": hunger, "wolf": [wolf0, float(ce._wolves[0]["attack_damage"])],
			"day": WildEncounters.rate_of(v.session), "world": st.settlement_info.get("world", {}), "date": String(v.session.chronicle.call(&"get_date"))}
		var ch: Object = v.session.chronicle
		ch.call(&"run_to_tick", (int(ch.call(&"get_tick")) / 1440) * 1440 + 23 * 60)
		got[p]["night"] = WildEncounters.rate_of(v.session)
		print("%s: %s" % [p, str(got[p])])
		if p == "dark_age":
			var path := OS.get_user_data_dir().path_join("pr_eve.rlmsav")
			var n0 := rc.refugees.size()
			var sv := v.session.save_valley(path)
			var ld := v.session.load_valley(path)
			var again: Dictionary = v.session.realm_watch.update(true)
			got["loaded"] = [bool(sv.get("ok", false)) and bool(ld.get("ok", false)), n0, RealmCollectors.of(v.session).refugees.size(), int(again.get("refugees", 0))]
			v.session.game_session.config_overrides = {}
			ce._wolf_hunger = 0.0
			got["planted"] = [ce.wolf_hunger(), WildEncounters.rate_of(v.session)]
		(a[0] as Node).queue_free()
		for _i in 5:
			await process_frame
	var oe: Dictionary = got["old_empire"]
	var sp: Dictionary = got["shattered_provinces"]
	var da: Dictionary = got["dark_age"]
	u.check(WORLDS.all(func(p: String) -> bool: return got[p]["seen"] != "" and String(got[p]["card"]).contains(got[p]["seen"]) and String(got[p]["card"]).ends_with("?"))
		and oe["seen"] != sp["seen"] and sp["seen"] != da["seen"] and oe["seen"] != da["seen"], "FE01 the card says one thing of this world", [oe["seen"], sp["seen"], da["seen"]])
	u.check(WORLDS.all(func(p: String) -> bool: return str(got[p]["first"]).contains("town: ")) and str(oe["first"]) != str(da["first"]), "FE02 the first stranger speaks of it", [oe["first"], sp["first"], da["first"]])
	u.check((oe["refugees"] as Array).is_empty() == (int(oe["world"].get("wars", 0)) == 0) and (sp["refugees"] as Array).size() == 1 and (da["refugees"] as Array).size() == 1, "FE03 people come in", [oe["refugees"], sp["refugees"], da["refugees"]])
	u.check(is_equal_approx(oe["hunger"], 1.0) and oe["wolf"][0] == oe["wolf"][1] and da["hunger"] > 1.5 and da["wolf"][1] > da["wolf"][0]
		and is_equal_approx(oe["day"], oe["night"]) and da["night"] > da["day"] and da["day"] > oe["day"], "FE04 a night outside costs more", [oe["night"], da["day"], da["night"]])
	u.check(bool(got["loaded"][0]) and got["loaded"][1] == got["loaded"][2] and got["loaded"][3] == 0, "FE05 not again on a load", got["loaded"])
	u.check(is_equal_approx(got["planted"][0], 1.0) and is_equal_approx(got["planted"][1], oe["night"]), "FE06 planted fault: untold rules, the same night", got["planted"])
	var now := ValleyQuestBoard.clock_text({"state": "active", "clock": {"days_remaining": 1, "stage": "boil", "strikes": 0}})
	var after := ValleyQuestBoard.clock_text({"state": "active", "clock": {"days_remaining": 3, "stage": "simmer", "strikes": 1}})
	u.check(now == "1 day left, and it grows worse" and after == "it has happened once already, and may again within 3 days", "FE07 a blow that fell is said", [now, after])
	u.check(not RegEx.create_from_string("(?i)plenty for|everyone's buying|best harvest").search(str(oe["first"]) + str(sp["first"])), "FE02b a good season does not come first", [oe["first"], sp["first"]])
	u.check(int(sp["world"].get("wars", 0)) > 0 and String(sp["world"].get("rule", "")) != "vast" and String(oe["world"].get("rule", "")) == "vast", "FE08 the war is his own", [sp["date"], sp["world"], oe["world"]])
	var rl := RoadLife.new()
	var by := {}
	for n: float in [0.0, 1.0]:
		rl._facts = {"night": n}
		by[n] = range(4).map(func(i: int) -> String: return rl._greet_line({"id": i}))
	u.check(WORLDS.all(func(p: String) -> bool: return String(got[p]["chosen"]).contains(got[p]["seen"])) and str(by[0.0]).contains("Morning") and not str(by[1.0]).contains("Morning"),
		"FE09 a chosen way says it too; no good morning by night", [da["chosen"], by])
	var spec: Dictionary = ((DataRoot.load_json("surfacing/wild_encounters.json") as Dictionary)["kinds"] as Dictionary)["beast_on_kill"]
	var wait := func(wn: float) -> Dictionary: return WildEncounters.choices_of(spec, {"facts": {"wild_night": wn}}).filter(func(c: Dictionary) -> bool: return c["id"] == "wait")[0]
	var dark: Dictionary = wait.call(1.0)
	u.check(dark.has("odds") and int(dark["lose"]["hp"]) < -15 and not (wait.call(0.0) as Dictionary).has("odds") and not WildEncounters._base_effects(wait.call(0.0)).has("hungry"),
		"FE10 waiting is a risk in the dark of a dark age", dark)
	quit(u.finish())
