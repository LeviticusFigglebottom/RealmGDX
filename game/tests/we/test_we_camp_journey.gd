extends "res://tests/we/test_we_places_journey.gd"
## Cloud WE, ledger A115: the camp of felt tents that moves with the season (CampRounds, docs/cloud/we/camp.md), in the living country from
## New Journey, in autumn with short seasons. Where the country has no camp one of its places is planned as one, and that is written; he is
## set down 30 m off and goes the rest with his own keys.
##   KJ1  he comes on foot to the camp; asked for news they say where they go when winter comes, and it is true
##   KJ2  winter: the camp is gone from there, its ground lies empty, with a prompt and a card of its own; who was by is told
##   KJ3  he reads the tracks by key: the way and the distance; a pin; and where they said stands the same camp, found on foot
##   KJ4  F9 over the change of season: it stands where it stood; F5 and F9 in winter keep it on the winter's ground
##   KJ5  spring: a traveller on the road tells him, once, that it has moved
##   KJ6  (fault) in a journey without seasons it never moves
##   KJ7  no SCRIPT ERROR, never through the floor
## Run: godot --headless --path game --script res://tests/we/test_we_camp_journey.gd    (some minutes)

var _camp := ""


## The camp's rows are planned anew after a load: where this country has none, one of its places becomes one.
func _pitch(v: LivingValley, from: String) -> void:
	var pl := _pl(v)
	pl.ensure_plan(v)
	if from != "":
		for r: Dictionary in pl._country_base:
			if String(r["id"]) == from:
				r["poi"] = CampRounds.KIND
				r.erase("rounds")
		var w := v.world
		CampRounds.plan(int(v.session.world_seed), WildCountry.RegionTerrain.new(w.region.design, w.hamlet_places), pl.wc, pl._country_base)
	pl._plan_key = ""
	pl.ensure_plan(v)


func _row(v: LivingValley) -> Dictionary:
	return _pl(v).plan_row(_camp)


func _go_near(p: Variant, id: String) -> bool:
	var v: LivingValley = p.v
	var pl := _pl(v)
	_id = id
	var yaw := float((pl.bodies.rows[id]["lie"] as Dictionary)["yaw"]) if pl.bodies.rows.has(id) else 0.0
	await _stand_near(p, pl.plan_row(id)["pos"], yaw, 30.0)
	return await _settled(p)


## Opens the card at `at` on foot and presses `choice` on it: what came of it.
func _ask(p: Variant, at: Vector3, choice: String) -> Array:
	await _come(p, at)
	var pr: String = p.hud_prompt()
	await p.key("E")
	await p.frames(6)
	p.press_card(choice)
	await p.frames(6)
	var said := String(_pl(p.v).last_outcome.get("text", ""))
	await p.close_all()
	return [pr, said]


func _run() -> void:
	var p := QP.new(self, "we_camp")
	var booted: bool = await p.boot(true, "old_empire", 5, {"time.start_season": "autumn", "time.days_per_season": 30, "travel.encounter_rate": 0.0})
	var v: LivingValley = p.v if booted else null
	if v == null or v.world == null or v.world.region == null:
		_gate("KJ0", false, "New Journey boots with the country on")
		_end(p)
		return
	var falls := v.world.respawns
	var pl := _pl(v)
	pl.ensure_plan(v)
	var from := ""
	var camps := func() -> Array: return _pl(v).country_list.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == CampRounds.KIND and (r.get("rounds", []) as Array).size() >= 2)
	if (camps.call() as Array).is_empty():
		for r: Dictionary in pl._country_base.filter(func(q: Dictionary) -> bool: return not String(q["poi"]).contains(":")):
			from = String(r["id"])
			var was := String(r["poi"])
			_pitch(v, from)
			if not (camps.call() as Array).is_empty():
				print("  no camp in this country; the place of the %s is planned as one" % was)
				break
			r["poi"] = was
			r.erase("rounds")
	var found: Array = camps.call()
	_gate("KJ0", not found.is_empty(), "a camp with more grounds than one", str(found.map(func(r: Dictionary) -> Variant: return r["rounds"])).left(300))
	if found.is_empty():
		_end(p)
		return
	_camp = String(found[0]["id"])
	ValleyOrientation.pass_minutes(v, posmod(9 * 60 - posmod(p.tick(), 1440), 1440))
	await _autumn(p, from)
	_gate("KJ7", p.trap.count == 0 and v.world.respawns == falls, "no SCRIPT ERROR; never through the floor", "%d %s" % [p.trap.count, str(p.trap.lines.slice(0, 4))])
	print("WE CAMP JOURNEY: %d/%d passed" % [checks - fails, checks])
	await p.finish()
	quit(1 if fails > 0 else 0)


func _autumn(p: Variant, from: String) -> void:
	var v: LivingValley = p.v
	var pl := _pl(v)
	var dirs: Array = pl.wp.data["words"]["dirs"]
	var up := await _go_near(p, _camp)
	var a0: Vector3 = _row(v)["pos"]
	var got := await _ask(p, a0, "news")
	var rs: Array = _row(v)["rounds"]
	var to: Vector3 = rs[CampRounds.at_in(_row(v), "winter")]["pos"]
	var way := CampRounds.way(a0, to, dirs)
	_gate("KJ1", up and String(got[0]).contains("nomad camp") and String(got[1]).contains("winter") and String(got[1]).contains("%s, %d paces" % [way["dir"], way["dist"]]) and pl.is_discovered(v, _camp),
		"he comes on foot, and they say where they go when winter comes", str(got))
	await p.key("F5")
	await p.frames(20)
	# ---- into winter, beside them
	var hook := pl._round_season
	var toasts: Array = []
	v.hud.shown_hook = func(m: String) -> void: toasts.append(m)
	var days := 0
	while days < 40 and pl.season_now(v) != "winter":
		ValleyOrientation.pass_minutes(v, 1440)
		days += 1
		pl.ensure_plan(v)
		await p.frames(4)
	v.hud.shown_hook = Callable()
	var old_id := CampRounds.ground_id(_camp, 0)
	_id = old_id
	await _settled(p)
	_gate("KJ2", hook == "autumn" and (_row(v)["pos"] as Vector3).distance_to(to) < 1.0 and not pl.plan_row(old_id).is_empty() and pl.bodies.is_up(old_id) and not pl.bodies.is_up(_camp),
		"winter: the camp is gone, and its empty ground lies there", "%d days, camp at %s, he at %s" % [days, _row(v)["pos"], v.player_actor.global_position.snappedf(0.1)])
	_gate("KJ2", toasts.has(String(CampRounds.words()["moved"])), "who slept beside it is told that it went", str(toasts.slice(-4)))
	# ---- the tracks
	await _go_near(p, old_id)
	got = await _ask(p, a0, "track")
	var fresh := int((pl.store(v).slot(0)["used"] as Dictionary).get(_camp + ValleyPlaces.TOLD, -1))
	_gate("KJ3", String(got[0]).contains("empty camp ground") and String(got[1]).contains(String(way["dir"])) and String(got[1]).contains(str(way["dist"])) and fresh == pl.today(v), "the tracks tell him the way, and it is on his map", str(got))
	up = await _go_near(p, _camp)
	var left := await _come(p, _row(v)["pos"])
	_gate("KJ3", up and left <= 4.0 and String(p.hud_prompt()).contains("nomad camp"), "and there stands the same camp", "%.1f m short, '%s'" % [left, p.hud_prompt()])
	# ---- saves
	await _back(p, from)
	v = p.v
	pl = _pl(v)
	_gate("KJ4", pl.season_now(v) == "autumn" and (_row(v)["pos"] as Vector3).distance_to(a0) < 1.0 and pl.plan_row(old_id).is_empty(), "F9 over the change of season: it stands where it stood", str(_row(v)["pos"]))
	ValleyOrientation.pass_minutes(v, 1440 * days)
	pl.ensure_plan(v)
	await p.frames(10)
	await p.key("F5")
	await p.frames(20)
	await _back(p, from)
	pl = _pl(v)
	_gate("KJ4", pl.season_now(v) == "winter" and (_row(v)["pos"] as Vector3).distance_to(to) < 1.0, "F5 and F9 in winter: on the winter's ground", str(_row(v)["pos"]))
	# ---- a traveller: what he knows is the autumn's
	var said := ValleyOpenSky.traveller_says(v, 7)
	var again := ValleyOpenSky.traveller_says(v, 7)
	var mark := String(CampRounds.words()["heard"]).get_slice("{", 0)
	_gate("KJ5", said.contains(mark) and not said.contains("{") and not again.contains(mark), "a traveller tells him that it moved, once", said)
	v.session.weather_sim.apply_knobs({"weather.seasons": false})
	var fixed := {}
	for d: int in [5, 40, 70, 100]:
		fixed[pl.season_now(v, d)] = true
	_gate("KJ6", fixed.size() == 1, "(fault) without seasons it would never move: KJ2 would fail", str(fixed.keys()))


func _back(p: Variant, from: String) -> void:
	await p.key("F9")
	await p.frames(60)
	var v: LivingValley = p.v
	await _until(p, func() -> bool: return v._ready_done and not v.world.is_held(v.player_actor), 3000)
	_pitch(v, from)
	await p.frames(30)
