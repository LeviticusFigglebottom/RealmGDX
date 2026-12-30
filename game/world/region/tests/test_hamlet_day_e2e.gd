extends SceneTree
## The hamlets' day as he meets it, in the running game from New Journey (docs/cloud/fc/HAMLET_DAY.md). He is set down by code at the hour and
## the place; the walking up, E and F5 and F9 are his keys.
##   HD1  on the road, far from every place: somebody of a village comes along it on foot, drawn, and E has him say where he goes and why
##   HD2  he is not at home meanwhile, and the crowd says of him that he is away
##   HD3  saved and loaded on the road: the same man, on the same stretch of it
##   HD4  where he has gone he stands, and can be spoken to
##   HD5  at his village, at noon, somebody sits by a field and eats; in the morning somebody is with the beasts
##   HD6  in the home town the ways to where such people stand and sleep go through no wall, stall or bench
##   godot --headless --path game --script res://world/region/tests/test_hamlet_day_e2e.gd [-- seed=1] [plant=still]
## Planted: "still": nobody is on any road; HD1 red.

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var launcher: Object = null
var passed := 0
var failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ok(gate: String, cond: bool, label: String, detail := "") -> void:
	passed += int(cond)
	failed += int(not cond)
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, "" if detail == "" else " -- " + detail])


func crowd() -> SettlementCrowd:
	return SettlementTalk.crowd_of(v)


func hour_to(h: float) -> void:
	for _i in 60:
		var d := fposmod(h - TownLife.hour_of(v), 24.0)
		if d < 0.02 or d > 23.9:
			break
		ValleyOrientation.pass_minutes(v, mini(60, maxi(1, roundi(d * 60.0))))
		await D.frames(3)
	await D.frames(60)


func _end() -> void:
	print("HAMLET_DAY_E2E_SUMMARY: passed=%d failed=%d" % [passed, failed])
	VillageDay.planted = ""
	if launcher != null and is_instance_valid(launcher):
		(launcher as Node).queue_free()
	await process_frame
	await process_frame
	quit(0 if failed == 0 else 1)


## Who is on a road now, [town index, id, row, metres], he farthest from any place first.
func on_road() -> Array:
	var out: Array = []
	for tw: SettlementCrowd.Town in crowd().towns:
		for id: String in tw.walks:
			var s := NeighbourWalk.at(tw.walks[id], crowd().clock.minute_f(), crowd()._walk_mpm())
			var l := float(tw.walks[id]["len"])
			if s > 150.0 and s < l - 150.0:
				out.append([-minf(s, l - s), tw.idx, id])
	out.sort()
	return out


func _settled(p: Vector2) -> void:
	LJ.stand(v, Vector3(p.x, 0, p.y))
	var t0 := Time.get_ticks_msec()
	await D.frames(20)
	while Time.get_ticks_msec() - t0 < 200000 and v.world.is_held(v.player_actor):
		await physics_frame
	LJ.stand(v, Vector3(p.x, 0, p.y))
	await D.frames(30)


## Up to `a`, who may walk, by the stick, till E is his.
func _to(a: SettlementCrowd.Agent, seconds := 40.0) -> String:
	var t := 0.0
	while t < seconds and not v.interact_prompt().contains(a.name.get_slice(" ", 0)):
		var from := Vector3.ZERO
		if t > 2.0:                            # somebody else is nearer from here: round him
			from = Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, t * 1.7) * 1.2
			await D.run_to(a.pos + from, a.pos)
		else:
			await D.run_to(Vector3(a.pos.x, a.pos.y, a.pos.z), Vector3.INF, 1.3)
		await D.frames(4)
		t += 0.5
	return v.interact_prompt()


func _shut() -> void:
	for _i in 5:
		if v._is_any_modal_open() or v.back_is_taken():
			await D.press(&"menu_back")
			await D.frames(8)


func _said() -> String:
	var out := PackedStringArray()
	for l: Node in v.find_children("*", "Label", true, false) + v.find_children("*", "RichTextLabel", true, false):
		if (l as Control).is_visible_in_tree():
			out.append(String(l.get(&"text")))
	return " ".join(out)


func _home_ways() -> void:
	var nav: TownNav = v.ai_director.residents.nav
	var hc: Dictionary = NeighbourWalk.cfg()["home"]
	var bad := PackedStringArray()
	var from := Vector2.ZERO
	var ends: Array = (hc["slots"] as Array).map(func(k: float) -> Array: return [hc["zone"], hc["anchor"], hc["off_m"], int(k)])
	ends.append(hc["bed"] + [0])
	var pts: Array[Vector2] = []
	for e: Array in ends:
		var z: Dictionary = AiData.load_doc("belorgard_places")["zones"][String(e[0])]
		pts.append(AiData.v2(z["pos"]) + AiData.v2(z["anchors"][String(e[1])][int(e[3])]) + Vector2(0.0, float(e[2])))
	for i in pts.size():
		for pair: Array in [[from, pts[i]], [pts[i], pts[-1]]]:
			for k in 41:
				var p: Vector2 = (pair[0] as Vector2).lerp(pair[1], k / 40.0)
				if nav.box_index_at(p, 0.2) >= 0:
					bad.append("%s on the way %s to %s" % [str(p.round()), str((pair[0] as Vector2).round()), str((pair[1] as Vector2).round())])
					break
	_ok("HD6", bad.is_empty(), "nobody walks through the home town's walls and stalls", "; ".join(bad))


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	VillageDay.planted = String(args.get("plant", ""))
	D = TD.new(self, "hamlet_day")
	var j := await LJ.begin(self, "hamlet_day", "old_empire", int(args.get("seed", "1")))
	v = j.get("v")
	D.v = v
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_ok("HD0", false, "New Journey lays the country", str(j.get("error", "")))
		await _end()
		return
	v.world.arrival_timeout_s = 200.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	LJ.dry_sky(v)
	_home_ways()
	# ---- the first day on which somebody is well out on the road by day
	var found: Array = []
	for _d in 14:
		await hour_to(9.0)
		found = on_road()
		if not found.is_empty() and -float(found[0][0]) > 200.0:
			break
		await hour_to(11.0)
		found = on_road()
		if not found.is_empty() and -float(found[0][0]) > 200.0:
			break
	if found.is_empty():
		_ok("HD1", false, "somebody of the villages is on the road", "nobody in 14 days")
		await _end()
		return
	var tw: SettlementCrowd.Town = crowd().towns[int(found[0][1])]
	var id := String(found[0][2])
	var row: Dictionary = tw.walks[id]
	var s := NeighbourWalk.at(row, crowd().clock.minute_f(), crowd()._walk_mpm())
	await _settled(NeighbourWalk.point(row, s))
	for _i in 900:
		await process_frame
		if crowd().agent(id) != null and crowd().agent(id).drawn:
			break
	var a := crowd().agent(id)
	if a == null:
		_ok("HD1", false, "his village wakes for him", "town live %s, walks %s, he at %s" % [tw.live, str(tw.walks.keys()), str(v.player_actor.global_position)])
		await _end()
		return
	print("NOTE first seen %.0f m from home, turn %.1f, plan %s, clock %.1f, s %.0f, synced %s walk %s" % [a.pos2.distance_to(tw.rec["pos"]), a.turn, str(crowd()._plan(a, crowd().clock.minute_f(), false).keys()), crowd().clock.minute_f(), s, a.synced, a.walk.s if a.walk != null else -1.0])
	var prompt := await _to(a)
	var at := a.pos2
	await D.press(&"interact")
	var speech := TownCity.guest_line(v, crowd(), a)
	var text := ""
	for _i in 60:                                  # the page comes when it comes; what counts is that his sentence stands on it
		await D.frames(10)
		text = _said()
		if speech != "" and text.contains(speech.trim_prefix("\"").left(24)):
			break
	var says := speech != "" and text.contains(speech.trim_prefix("\"").left(24))
	_ok("HD1", a.drawn and prompt.contains(a.name.get_slice(" ", 0)) and v._is_any_modal_open() and says, "%s of %s is met on the road and says why" % [a.name, tw.rec["name"]],
		"%.0f m from home, %.0f m of way, leg %s, prompt \"%s\", he says %s, on the page %s, a page open %s; ground %.1f under him, %.1f in the world" % [at.distance_to(tw.rec["pos"]), row["len"], row["leg"], prompt, speech, says, v._is_any_modal_open(), a.pos.y, v.world.ground_y_at(a.pos2.x, a.pos2.y)])
	await _shut()
	var where := crowd().whereabouts(int(tw.rec["settlement_id"]), id)
	_ok("HD2", (where["pos"] as Vector2).distance_to(tw.rec["pos"]) > 120.0 and not bool(where["indoors"]), "he is not at home meanwhile", str(where))
	if args.has("short"):
		await _end()
		return
	# ---- saved and loaded
	await D.press(&"quick_save")
	await D.frames(120)
	var was := a.pos2
	var minute := crowd().clock.minute_f()
	await D.press(&"quick_load")
	await D.frames(5)
	for _i in 9000:
		await physics_frame
		var w: Variant = launcher.get(&"active_world")
		if w is LivingValley and (w as LivingValley).world != null and (w as LivingValley).world.region != null:
			v = w
			D.v = v
			if crowd() != null and not v.world.is_held(v.player_actor) and crowd().agent(id) != null and crowd().agent(id).drawn:
				break
	var a2 := crowd().agent(id)
	_ok("HD3", a2 != null and a2.pos2.distance_to(was) < 60.0, "after F9 he is on the same stretch of the road", "%.0f m on, %.0f minutes later" % [a2.pos2.distance_to(was) if a2 != null else -1.0, crowd().clock.minute_f() - minute])
	# ---- where he has gone
	row = (crowd().towns[tw.idx] as SettlementCrowd.Town).walks.get(id, row)
	var leg := String(row["leg"])
	if leg != "home":
		var t_h := (NeighbourWalk._minutes(row, crowd()._walk_mpm()) + float(row["leave"]) * 60.0) / 60.0 + 0.2
		await hour_to(t_h)
		await _settled(NeighbourWalk.point(row, float(row["len"])) + Vector2(1.5, 1.5))
		for _i in 900:
			await process_frame
			if crowd().agent(id) != null and crowd().agent(id).drawn:
				break
		var a3 := crowd().agent(id)
		var pr := await _to(a3) if a3 != null else ""
		var by := INF
		for o: SettlementCrowd.Agent in crowd().drawn_agents():
			if a3 != null and o != a3 and o.phase == SettlementCrowd.PH_AT:
				by = minf(by, o.pos2.distance_to(a3.pos2))
		_ok("HD4", a3 != null and a3.place_kind == "abroad" and a3.phase == SettlementCrowd.PH_AT and pr.contains(a3.name.get_slice(" ", 0)) and by > 0.7, "he stands where his errand took him, and answers", "%s, the next one %.2f m from him, prompt \"%s\", at %.1f h, says %s" % [str(row["place"]), by, pr, TownLife.hour_of(v), TownCity.guest_line(v, crowd(), a3) if a3 != null else ""])
	else:
		print("NOTE HD4 not asked: he was on his way home")
	# ---- the village: beasts and the meal
	var c: Vector2 = tw.rec["pos"]
	tw = crowd().towns[tw.idx]
	await _settled(c)
	await hour_to(6.9)
	await D.frames(240)
	var tends := tw.agents.filter(func(x: SettlementCrowd.Agent) -> bool: return x.place_kind == "beasts")
	await hour_to(12.7)
	await D.frames(120)
	var meal := tw.agents.filter(func(x: SettlementCrowd.Agent) -> bool: return x.place_kind == "meal" and x.phase == SettlementCrowd.PH_AT)
	print("NOTE the day at the village: %s" % str({"season": tw.day.get("season"), "rest": tw.day.get("rest"), "feast": tw.day.get("feast"), "sky": crowd().sky_asks, "crises": tw.day.get("crises")}))
	_ok("HD5", not tends.is_empty() and (not meal.is_empty() or int(tw.day.get("season", 1)) == 3 or bool(tw.day.get("rest", false)) or bool(tw.day.get("feast", false))), "somebody is with the beasts in the morning and eats by the field at noon", "%d and %d" % [tends.size(), meal.size()])
	await _end()
