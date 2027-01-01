extends SceneTree
## Journeys from before the town's posts could be held by others (HomeCast) go on with the people they had: saves of released
## builds, and of the preview of 1 January 2027 (66d7fd8655; an own hero, and a noble's life), opened in a game that has just
## played a journey with people of its own, and with the switch on.
##   CO1 no cast is laid on it; CO2 every resident and person of the store bears the written name (or the heir's the town's own
##   lives gave them) and the written face; CO3 what is written is read as it was written; CO4 he speaks with one of them, a day goes
##   by, he saves, and the next opening has the same people. CO5 a journey with a cast, closed while an old one is opened, comes
##   back with its own.
## PLANT=1: the cast of the journey before stays when a save is opened (CO1 to CO3 red).

const Lib := preload("res://tests/saves/home_land_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const FIX := "res://tests/saves/fixtures/released/%s_f3.rlmsav.gz"
const SAVES := [["playtest-2026-12-18_valley", 4242], ["playtest-2026-12-21_valley", 4242], ["playtest-2026-12-23_slopes", 7], ["devbuild-2026-12-24_country_well_seed1", 1],
	["preview-2027-01-01_own", 11], ["preview-2027-01-01_noble", 11]]

var fails := 0
var n := 0
var tmp := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String, got: Variant = "") -> void:
	n += 1
	fails += 0 if c else 1
	print("  [%s] %s%s" % ["ok" if c else "FAIL", what, "" if c else " -- " + str(got).left(900)])


func _run() -> void:
	tmp = OS.get_user_data_dir().path_join("home_cast_old")
	DirAccess.make_dir_recursive_absolute(tmp)
	HomeCast.new_journeys = true
	var lv: LivingValley = await Lib.open(self, tmp, {"seed": 7, "experience": {"id": "sandbox", "road": "sandbox"}})
	var own := _names(lv)
	_ok(HomeCast.on() and own != _written(lv), "CO5 a journey of its own people is played first", own)
	lv.quick_save_base = tmp.path_join("own_people.rlmsav")
	_ok(bool(lv.action_quick_save(true).get("ok", false)), "CO5 and saved")
	var kept := lv.quick_save_path()
	await Lib.close(self, lv)
	for s: Array in SAVES:
		await _old(String(s[0]), int(s[1]))
	lv = await Lib.open(self, tmp, {"seed": 7, "save_path": kept})
	_ok(HomeCast.on() and _names(lv) == own, "CO5 after the old ones it opens with its own people", [_names(lv), own])
	await Lib.close(self, lv)
	HomeCast.new_journeys = false
	HomeCast.play({})
	print("TEST home_cast_old_saves %s (%d of %d)" % ["PASS" if fails == 0 else "FAIL", n - fails, n])
	quit(0 if fails == 0 else 1)


## Resident key -> name as drawn in the town.
static func _names(lv: LivingValley) -> Dictionary:
	var out := {}
	for p: Dictionary in lv.ai_director.residents.table.people:
		if HomeCast.hand_names().has(String(p["key"])):
			out[String(p["key"])] = String(p["name"])
	return out


## The same as the files have it, an heir's name where the town's lives put one.
static func _written(lv: LivingValley) -> Dictionary:
	var out := {}
	var hand := HomeCast.hand_names()
	var posts: Dictionary = (lv.session.deeds.store.lives as Dictionary).get("posts", {})
	for p: Dictionary in lv.ai_director.residents.table.people:
		var key := String(p["key"])
		if hand.has(key):
			out[key] = String(posts[key]["name"]) if posts.has(key) else String(hand[key][0])
	return out


func _people(lv: LivingValley, what: String) -> void:
	_ok(not HomeCast.on() and not lv.session.journey.has(HomeCast.KEY), "CO1 %s: no cast is laid on it" % what, lv.session.journey.keys())
	var is_now := _names(lv)
	_ok(is_now.size() >= 15 and is_now == _written(lv), "CO2 %s: %d residents bear the written names" % [what, is_now.size()], is_now)
	var wrong: Array = []
	var posts: Dictionary = (lv.session.deeds.store.lives as Dictionary).get("posts", {})
	for p: Dictionary in lv.ai_director.residents.table.people:
		var key := String(p["key"])
		var id := int(lv.session.deeds.store.person_by_key(StringName(key)))
		if is_now.has(key) and id != 0 and String(lv.session.deeds.store.display_name(id)) != String(is_now[key]):
			wrong.append([key, lv.session.deeds.store.display_name(id)])
		if is_now.has(key) and not posts.has(key) and ValleyResidents.look_of(p, 7, &"hearthfolk")["named"] != key:
			wrong.append([key, "another face"])
	_ok(wrong.is_empty(), "CO2 %s: so do the store and their faces" % what, wrong)
	_ok(HomeCast.told("Ask Marta at the Sunken Flagon.") == "Ask Marta at the Sunken Flagon."
		and String(TownMatters.matter("whose_iron")["a"]["name"]) == "Orin" and str(ValleyErrands.giver_doc()).contains("Odile"), "CO3 %s: what is written is read as written" % what)


func _old(name: String, seed_v: int) -> void:
	var p := tmp.path_join(name + ".rlmsav")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIX % name).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	HomeCast.play({HomeCast.KEY: HomeCast.draw(7, "fjordfolk", "Hallow")})      # as a journey before it left things
	HomeCast.planted_stays = OS.get_environment("PLANT") == "1"
	var lv: LivingValley = await Lib.open(self, tmp, {"seed": seed_v, "save_path": p})
	if lv.session == null or lv.ai_director == null:
		_ok(false, "CO0 %s opens" % name)
		return
	_people(lv, name)
	var day := int(lv.session.chronicle.call(&"get_tick")) / 1440
	_ok(await _speak(lv), "CO4 %s: he speaks with one of them" % name)
	ValleyLawLife.pass_minutes(lv, 1440)
	await create_timer(1.0).timeout
	_ok(int(lv.session.chronicle.call(&"get_tick")) / 1440 > day, "CO4 %s: a day goes by" % name)
	var was := _names(lv)
	lv.quick_save_base = tmp.path_join("again_%s.rlmsav" % name)
	var r := lv.action_quick_save(true)
	var again := lv.quick_save_path()
	_ok(bool(r.get("ok", false)), "CO4 %s: it is saved" % name, r)
	await Lib.close(self, lv)
	HomeCast.play({HomeCast.KEY: HomeCast.draw(7, "fjordfolk", "Hallow")})
	lv = await Lib.open(self, tmp, {"seed": seed_v, "save_path": again})
	_people(lv, name + " opened again")
	_ok(_names(lv) == was, "CO4 %s: the same people as yesterday" % name, [was, _names(lv)])
	HomeCast.planted_stays = false
	await Lib.close(self, lv)


func _speak(lv: LivingValley) -> bool:
	var vt := ValleyTalk.of(lv)
	lv.world.teleport_player(lv.player_actor, TownDuty._spot(lv, {"at": ["well", "stand", 0]}) + Vector3(0.0, 0.05, 0.0))      # STAGED: to the well
	await create_timer(2.0).timeout
	for _round in 12:
		for a: ValleyResidents.Agent in lv.ai_director.residents.agents:
			if a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK:
				continue
			await LJ.walk_to(self, lv, a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.1, 0.0)
			LJ.face(lv, a.pos)
			await LJ.press(self, lv, &"interact")
			for _i in 6:
				await process_frame
			if vt.is_open():
				var said: Array = vt.last_response.get("lines", [])
				print("    ", a.key, ": ", said.map(func(l: Dictionary) -> String: return String(l.get("text", ""))))
				vt.close()
				for _i in 10:
					await process_frame
				return not said.is_empty()
		ValleyLawLife.pass_minutes(lv, 60)
		await create_timer(1.0).timeout
	return false
