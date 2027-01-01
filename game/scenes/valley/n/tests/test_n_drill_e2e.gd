extends SceneTree
## Lane N, the drill yard of a town elsewhere, lived (docs/cloud/n/DRILL.md): New Journey by its buttons into a country of towns of quarters.
## He is set down outside the yard (code: the road is other suites'); from then on he runs, and E, the talk's rows, the card's buttons, F5 and F9
## are his. The clock is moved to the hour by the wait's own rule.
##   DL1 SEEN    in every town of this world with a yard (two at most): at the hour people with wooden swords are at it, one leads, and each
##               is somebody of the town by name
##   DL2 SPOKEN  E beside the leader opens his talk, E beside one of the line opens that one's
##   DL3 TAUGHT  the leader's talk has the row that asks for a lesson; his own card opens, in his name, with the yard's proof asked first
##   DL4 KEPT    F5 and F9: the same people at the same places
##   DL5 OVER    in the afternoon the yard is empty and the leader is where his own day has him
## Planted: N_DRILL_PLANT=empty: DL1 red.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_drill_e2e.gd [-- preset=free_cities seed=1 most=2]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var passed := 0
var failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	OS.set_environment("REALM_COUNTRY", "towns")
	_run.call_deferred()


func _ok(gate: String, cond: bool, label: String, detail: Variant = "") -> void:
	passed += 1 if cond else 0
	failed += 0 if cond else 1
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gate, label, str(detail).left(900)])


func hour_to(h: float) -> void:
	for _i in 60:
		var d := fposmod(h - TownLife.hour_of(v), 24.0)
		if d < 0.02 or d > 23.9:
			break
		ValleyOrientation.pass_minutes(v, mini(60, maxi(1, roundi(d * 60.0))))
		await D.frames(3)
	await D.frames(120)
	for _i in 900:               # a city of nine hundred takes some seconds to take up a new day after a leap of the clock: who is drawn at once, the others as their turn comes
		if SettlementTalk.crowd_of(v).live_towns().all(func(t: SettlementCrowd.Town) -> bool: return not SettlementTalk.crowd_of(v)._lay_due(t) and t.agents.all(func(a: SettlementCrowd.Agent) -> bool: return a.day_rev == t.day_rev)):
			break
		await D.frames(1)
	await D.frames(60)


func town(sid: int) -> SettlementCrowd.Town:
	return TownEvening._town(v, "s%d" % sid)


## {row: [agents]} of the drill who stand in the yard now.
func yard_now(tw: SettlementCrowd.Town) -> Dictionary:
	var out := {}
	for a: SettlementCrowd.Agent in tw.agents:
		var row := String((a.spots[a.entry] as Dictionary).get("row", ""))
		if row in DrillYard.ROWS and a.phase == SettlementCrowd.PH_AT:
			(out.get_or_add(row, []) as Array).append(a)
	return out


## To a place a step before `a` and E: whose talk opened, "" for nobody's.
func speak(a: SettlementCrowd.Agent) -> String:
	var talk := SettlementTalk.of(v)
	for side: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var d := Vector2(sin(a.yaw + side), cos(a.yaw + side))
		await D.run_to(Vector3(a.pos.x + d.x * 1.3, 0.0, a.pos.z + d.y * 1.3), a.pos)
		await D.frames(8)
		await D.press(&"interact")
		await D.frames(10)
		if talk.talking_key == a.key and not talk.last_response.is_empty():
			return a.key
		if talk.talking_key != "":
			talk.close()
			await D.frames(6)
	return talk.talking_key


## To a day on which they drill, an hour and some minutes after they began.
func to_drill(tw: SettlementCrowd.Town) -> void:
	for _d in 8:
		var hrs := DrillYard.hours(tw.ctx, rest_of(tw))
		if not hrs.is_empty() and TownLife.hour_of(v) < float(hrs[0][0]) + 1.0:
			await hour_to(float(hrs[0][0]) + 1.0)
			return
		await hour_to(5.0)


## How many of the town have a place in its drill, the lookers-on left out.
func men_of(tw: SettlementCrowd.Town) -> int:
	return ((tw.ctx["drill"] as Dictionary).get("rows", {}) as Dictionary).values().filter(func(k: int) -> bool: return String(tw.ctx["parts"][k]["row"]) != DrillYard.WATCH).size()


func sc_bodies() -> bool:
	return SettlementTalk.crowd_of(v).visuals


func rest_of(tw: SettlementCrowd.Town) -> Dictionary:
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	return TownCity.state(tl, v, TownCity.sid_of(tw), TownLife.today(v), tl.crises_at(v, TownCity.sid_of(tw)))


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	DrillYard.planted = OS.get_environment("N_DRILL_PLANT")
	D = TD.new(self, "n_drill_%d" % OS.get_process_id())
	var j: Dictionary = await D.boot("", int(args.get("seed", "1")), {"preset": String(args.get("preset", "free_cities"))})
	v = D.v
	if not bool(j.get("ok", false)) or v.world.region == null:
		_ok("DL0", false, "New Journey opens the valley", j.get("error", ""))
		await _end()
		return
	v.enable_autosave = false
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	LJ.dry_sky(v)
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	var recs: Array = (v.world.region.design.settlement_recs as Array).filter(func(r: Dictionary) -> bool: return not DrillYard.yard_of(r).is_empty())
	_ok("DL0", not recs.is_empty(), "this world has towns with a yard", recs.map(func(r: Dictionary) -> String: return "%s, %s" % [r["name"], r["tier"]]))
	for r: Dictionary in recs.slice(0, int(args.get("most", "2"))):
		await _town(r)
	await _end()


func _end() -> void:
	print("N_DRILL_E2E_SUMMARY: passed=%d failed=%d" % [passed, failed])
	await D.finish()
	quit(0 if failed == 0 and passed > 1 else 1)


func _town(rec: Dictionary) -> void:
	var sid := int(rec["settlement_id"])
	var nm := String(rec["name"])
	var yard := DrillYard.yard_of(rec)
	var out := DrillYard._world(yard, [-2.3, 9.0])
	LJ.stand(v, Vector3(out.x, 0, out.y))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 300000 and (v.world.is_held(v.player_actor) or town(sid) == null or not town(sid).live or town(sid).ctx.is_empty()):
		await physics_frame
	var tw := town(sid)
	if tw == null or not tw.live:
		_ok("DL1", false, "%s wakes" % nm)
		return
	await to_drill(tw)
	LJ.stand(v, Vector3(out.x, 0, out.y))
	await D.frames(150)
	var rows := yard_now(tw)
	var all: Array = []
	for k: String in rows:
		if k != DrillYard.WATCH:
			all.append_array(rows[k])
	# (without a window nobody has a body: then what the crowd is told to put into his hand)
	var armed := all.filter(func(a: SettlementCrowd.Agent) -> bool: return a.drawn and (a.tool_held == &"waster" if a.rig != null else String((a.spots[a.entry] as Dictionary)["tool"]) == "waster")).size()
	_ok("DL1", (rows.get(DrillYard.LEAD, []) as Array).size() == 1 and all.size() == men_of(tw) and armed == all.size() and all.all(func(a: SettlementCrowd.Agent) -> bool: return a.name != ""),
		"%s, %s, at %.1f: they drill, one leads" % [nm, rec["tier"], TownLife.hour_of(v)], ["%d of %d, %d near enough to be drawn, each with a wooden sword%s" % [all.size(), men_of(tw), armed, "" if sc_bodies() else ", no bodies in this run"], rows.keys().map(func(k: String) -> String: return "%s: %s" % [k, ", ".join(PackedStringArray((rows[k] as Array).map(func(a: SettlementCrowd.Agent) -> String: return a.name)))])])
	if (rows.get(DrillYard.LEAD, []) as Array).is_empty():
		return
	var lead: SettlementCrowd.Agent = rows[DrillYard.LEAD][0]
	var talk := SettlementTalk.of(v)
	# ---- one of the line, then the leader
	var g := DrillYard._world(yard, [-2.3, 4.2])
	await D.run_to(Vector3(g.x, 0, g.y))
	var other: SettlementCrowd.Agent = (rows.get(DrillYard.LINE, [lead]) as Array)[0]
	var one := await speak(other)
	talk.close()
	await D.frames(10)
	var two := await speak(lead)
	_ok("DL2", one == other.key and two == lead.key and one != two, "%s: E speaks with one of the line, and with the leader" % nm, [other.name, one, lead.name, two])
	# ---- the lesson
	var sc := ValleySchools.of(v)
	var menu: Array = talk.last_response.get("menu", [])
	var had := menu.any(func(r: Dictionary) -> bool: return String(r["id"]) == ValleySchools.ASK)
	if had:
		talk.choose(ValleySchools.ASK)
	await D.frames(12)
	var spec: Dictionary = sc.last_spec if sc._card != null and is_instance_valid(sc._card) and sc._card.is_open() else {}
	var ids: Array = (spec.get("choices", []) as Array).map(func(c: Dictionary) -> String: return String(c["id"]))
	_ok("DL3", had and String(spec.get("title", "")) == lead.name.replace("~", "") and ids.has("ask"), "%s: he asks the leader to teach him, and is asked for a proof" % nm, [had, spec.get("title", ""), spec.get("subtitle", ""), spec.get("body", ""), ids])
	if not had:
		talk.close()
	sc.close_card()
	await D.frames(10)
	# ---- F5, F9, the next time they drill: the clock has run on by an hour and more while he talked
	await to_drill(tw)
	var was := _places(tw)
	var coming := {}
	for id: String in tw.ctx["drill"]["rows"]:
		if not was.has(id):
			coming[id] = _why(tw, id, yard)
	await D.press(&"quick_save")
	await D.frames(60)
	await hour_to(TownLife.hour_of(v) + 0.3)
	var old := v
	var at_h := TownLife.hour_of(v)
	await D.press(&"quick_load")
	for _i in 9000:
		await physics_frame
		var w: Variant = D.launcher.get(&"active_world")
		if not (w is LivingValley) or not is_instance_valid(w) or (w as LivingValley).world == null or (w as LivingValley).world.region == null:
			continue
		v = w
		D.v = v
		if (v != old or TownLife.hour_of(v) < at_h - 0.2) and town(sid) != null and town(sid).live and not town(sid).ctx.is_empty() and not v.world.is_held(v.player_actor):
			break
	await D.frames(200)
	tw = town(sid)
	var now := _places(tw)
	_ok("DL4", not was.is_empty() and was.keys().all(func(k: String) -> bool: return now.get(k) == was[k]) and now.keys().all(func(k: String) -> bool: return was.has(k) or coming.has(k)), "%s: F5 and F9, and the same people stand at the same places" % nm,
		[was.size(), now.size(), was.keys().filter(func(k: String) -> bool: return now.get(k) != was[k]), "not there at the save: %d" % coming.size()])
	for w: String in coming.values():
		print("NOTE not there at the save: %s" % w)
	for id2: String in was:
		if not now.has(id2):
			print("NOTE gone: %s" % _why(tw, id2, yard))
	# ---- the afternoon
	await hour_to(13.0)          # (and half an hour lived through: when the town's day is laid anew at a leap, whoever stood there walks home from there)
	await hour_to(13.6)
	var left := yard_now(tw)
	var at := SettlementTalk.crowd_of(v).whereabouts(sid, lead.key)
	_ok("DL5", left.is_empty() and String(at.get("kind", "part")) != "part", "%s: at half past one the yard is empty, and %s is at his own day" % [nm, lead.name], [left.keys(), at.get("kind", ""), at.get("building", "")])


## Where one of the drill is who is not in the yard, and what his day has him do.
func _why(tw: SettlementCrowd.Town, id: String, yard: Dictionary) -> String:
	var sc := SettlementTalk.crowd_of(v)
	var c := sc.agent(id)
	var h := int(TownLife.hour_of(v))
	var of := func(hours: PackedInt32Array) -> String: return " ".join(range(h - 2, h + 3).map(func(x: int) -> String: return String((c.spots[hours[posmod(x, 24)]] as Dictionary).get("row", (c.spots[hours[posmod(x, 24)]] as Dictionary)["kind"]))))
	return "%s %s %s, %.0f m off, at %.2f, from %d on: %s; under this sky (%s): %s; ill %s, called %s" % [c.name, c.phase, c.place_kind, c.pos2.distance_to(yard["pos"]), TownLife.hour_of(v), h - 2, of.call(c.by_hour), sc.sky_asks, of.call(c.hours), c.ill, str(tw.called.get(id, ""))]


func _places(tw: SettlementCrowd.Town) -> Dictionary:
	var out := {}
	var rows := yard_now(tw)
	for k: String in rows:
		for a: SettlementCrowd.Agent in rows[k]:
			out[a.key] = str((a.spots[a.entry]["pt"] as Vector2).snapped(Vector2(0.1, 0.1)))
	return out
