extends SceneTree
## The far city looked at by the clock, as he who stands on its square has it: a plain day and a market day at 8, 13, 19 and 23 o'clock.
## test_n_city_day.gd asks the plan of a day; this asks the living city: who has come, what is open, what lies on the boards.
##   CH1  the square has people by day and in the evening, more of them on a market day, and only the watch and its like in the night
##   CH2  a stall is laid out only with its own keeper behind it, and every stall whose keeper is there and near is laid out
##   CH3  a house of business that is open has somebody in it: at work, or at home in a house that never shuts
##   REALM_REGION=1 godot --headless --path game --script res://world/region/tests/test_city_hours.gd -- [preset=old_empire] [seed=1] [days=plain,market] [plant=lit]
## plant=lit: a stall once laid out stays so (SettlementStall.planted); CH2 red. plant=alone: CityDay's; CH3 red.

const LJ := preload("res://tests/life/life_journey.gd")
const HOURS := [8, 13, 19, 23]
const NEAR_M := 100.0
const GRACE_MIN := 30

var v: LivingValley = null
var tl: TownLife = null
var rec := {}
var sid := ""
var passed := 0
var failed := 0
var in_square := {}


func _ok(c: bool, what: String, detail := "") -> void:
	passed += 1 if c else 0
	failed += 0 if c else 1
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	OS.set_environment("REALM_COUNTRY", "wide")
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _town() -> SettlementCrowd.Town:
	var sc := SettlementTalk.crowd_of(v)
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if TownCity.sid_of(t) == sid:
			return t
	return null


## The clock to `day` and minute `m` of it, as a sleeper's or a waiter's goes, and the people given time to be where they are due.
func _to(day: int, m: int) -> void:
	for _i in 200:
		var left := day * 1440.0 + m - TownLife.now_min(v)
		if left <= 0.5:
			break
		ValleyOrientation.pass_minutes(v, mini(360, ceili(left)))
		await _frames(3)
	await _frames(150)


func _day(from: int, market: bool) -> int:
	for d in range(from, from + 40):
		var st := TownCity.state(tl, v, sid, d, tl.crises_at(v, sid))
		if bool(st["market"]) == market and not st["rest"] and not st["feast"]:
			return d
	return -1


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	SettlementStall.planted = "lit" if args.get("plant", "") == "lit" else ""
	CityDay.planted = "alone" if args.get("plant", "") == "alone" else ""
	var j := await LJ.begin(self, "city_hours_%d" % OS.get_process_id(), String(args.get("preset", "old_empire")), int(args.get("seed", "1")))
	v = j.get("v")
	var there := bool(j.get("ok", false)) and v.world.region != null and v.world.region.design.plan.has("wide")
	if there:
		v.world.arrival_timeout_s = 300.0
		v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
		var orient := ValleyOrientation.of(v)
		if orient != null:
			orient.choose("skip")
		await _frames(20)
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		for h: Dictionary in v.session.valley_map.hamlets:
			if String(h.get("part", "")) == "city":
				for r: Dictionary in v.world.region.design.settlement_recs:
					if String(r["hamlet_id"]) == String(h.get("plan_id", "")):
						rec = r
	if rec.is_empty():
		_ok(false, "the journey has a far city", String(j.get("error", "")))
		quit(1)
		return
	sid = "s%d" % int(rec["settlement_id"])
	var c: Vector2 = rec["pos"]
	LJ.stand(v, Vector3(c.x, 0, c.y))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 300000 and (v.world.is_held(v.player_actor) or _town() == null or not _town().live or not v.world.region.site_prefabs_ready()):
		await physics_frame
	LJ.stand(v, Vector3(c.x, 0, c.y))
	await _frames(90)
	var types := {}
	for p: Dictionary in rec.get("centre_pieces", []):
		types[String(p["type"])] = int(types.get(String(p["type"]), 0)) + 1
	print("NOTE %s (%s), square %s, %d ms; on it: %s" % [rec["name"], rec["tier"], str(rec.get("square")), Time.get_ticks_msec() - t0, str(types)])
	_ok(_town() != null and _town().live, "%s is awake" % rec["name"], "%d people" % (_town().agents.size() if _town() != null else 0))
	print("| Day | Hour | On the square | In the streets | Within | Stalls laid out / with a keeper / in all | Houses open / open with nobody / shut with somebody |")
	print("|---|---|---|---|---|---|---|")
	for what: String in String(args.get("days", "plain,market")).split(","):
		var d := _day(TownLife.today(v) + 1, what == "market")
		if d < 0:
			_ok(false, "the city has a %s day within 40" % what)
			continue
		for hh: Variant in (Array(String(args["hours"]).split(",")) if args.has("hours") else HOURS):
			var h := int(hh)
			for m: int in [0, GRACE_MIN]:
				await _to(d, h * 60 + m)
				_look(what, h, m)
	if in_square.has("plain 13") and in_square.has("market 13"):
		_ok(int(in_square["market 13"]) > int(in_square["plain 13"]), "CH1 a market day fills the square more than a plain one", "%d and %d at one o'clock" % [in_square["market 13"], in_square["plain 13"]])
	print("CITY_HOURS_SUMMARY: passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _boards() -> Array:
	var sq: Vector2 = rec["pos"]
	return get_nodes_in_group(SettlementStall.GROUP).filter(func(n: Node) -> bool:
		return Vector2((n as Node3D).global_position.x, (n as Node3D).global_position.z).distance_to(sq) < NEAR_M * 2.0)


func _look(day: String, h: int, m: int) -> void:
	var tw := _town()
	var sq: Rect2 = rec.get("square", Rect2())
	var when := "%s day %02d:%02d" % [day, h, m]
	var kinds := {}
	var square := 0
	var street := 0
	var within := 0
	var who := {}
	for a: SettlementCrowd.Agent in tw.agents:
		if a.phase == &"indoors":
			within += 1
			continue
		if String((a.spots[a.entry] as Dictionary)["kind"]) == "away" and a.phase == &"at":
			continue
		if sq.has_point(a.pos2):
			square += 1
			var k := String((a.spots[a.entry] as Dictionary)["kind"])
			kinds[k] = int(kinds.get(k, 0)) + 1
			who[String(a.r.get("role", ""))] = int(who.get(String(a.r.get("role", "")), 0)) + 1
		else:
			street += 1
	if m == 0:
		in_square["%s %d" % [day, h]] = square
	if h in [8, 13]:
		_ok(square > 0 and street + square >= 12, "CH1 %s: the city is about" % when, "%d on the square, %d in the streets" % [square, street])
	elif h == 23:
		var up: Array = tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool:
			var s := String((a.spots[a.entry] as Dictionary)["kind"])
			return a.phase == &"at" and not (s in ["post", "away", "work", "inside", "inn"]))
		_ok(up.is_empty(), "CH1 %s: nobody stands about but the watch and who has work" % when, str(up.slice(0, 6).map(func(a: SettlementCrowd.Agent) -> String: return "%s %s" % [a.name, (a.spots[a.entry] as Dictionary)["kind"]])))
	# ---- the stalls
	var kept := {}
	for a: SettlementCrowd.Agent in tw.agents:
		if SettlementCrowd.at_stall(a):
			kept[a.stall] = a
	var laid := 0
	var wrong := PackedStringArray()
	var boards := _boards()
	for n: SettlementStall in boards:
		var at := Vector2(n.global_position.x, n.global_position.z)
		var piece := -1
		for i in (rec["centre_pieces"] as Array).size():
			var p: Dictionary = rec["centre_pieces"][i]
			if String(p["type"]) == SettlementStall.TYPE and (p["pos"] as Vector2).distance_to(at) < 1.0:
				piece = i
		laid += int(n.laid)
		var a2: SettlementCrowd.Agent = kept.get(piece)
		if n.laid and a2 == null:
			wrong.append("%s laid out, nobody there" % str(at.round()))
		elif not n.laid and a2 != null and a2.dist < NEAR_M:
			wrong.append("%s covered, %s behind it" % [str(at.round()), a2.name])
	_ok(wrong.is_empty() and boards.size() > 0, "CH2 %s: stalls and their keepers agree" % when, "%d boards, %d laid out %s" % [boards.size(), laid, str(wrong.slice(0, 5))])
	# ---- the houses of business
	var open := 0
	var empty := PackedStringArray()
	var late := PackedStringArray()
	var open_kinds := {}
	for b: Dictionary in tl.businesses(v):
		if String(b["sid"]) != sid:
			continue
		var bid := String(b.get("building_id", ""))
		var is_open := tl.is_open_now(v, b)
		var inside := 0
		var coming := 0
		for a: SettlementCrowd.Agent in tw.agents:
			var s: Dictionary = a.spots[a.entry]
			if String(s["anchor"]) == "b:" + bid or (CityDay.work_of(a.r, tw.ctx) == bid and String(s["kind"]) in ["work", "inside", "post"]):      # (who lives there is there too: a door to knock at)
				inside += int(a.phase != &"walk")
				coming += int(a.phase == &"walk")
		if is_open:
			open += 1
			open_kinds[String(b["kind"])] = int(open_kinds.get(String(b["kind"]), 0)) + 1
			if inside == 0:
				empty.append("%s %s (%d on the way)" % [b["kind"], bid, coming])
				for a: SettlementCrowd.Agent in tw.agents:
					if CityDay.work_of(a.r, tw.ctx) == bid or String(a.r.get("home", "")) == bid:
						print("  EMPTY %s %s: %s %s hand %s stall %d, %s now, home %s: %s" % [b["kind"], bid.get_slice("_", 3), a.name, a.r.get("role", ""), str((tw.ctx["hand"] as Dictionary).get(String(a.r["id"]), "-")), a.stall, a.phase,
							"here" if String(a.r.get("home", "")) == bid else "elsewhere", " ".join(range(24).map(func(x: int) -> String: return String((a.spots[a.hours[x]] as Dictionary)["kind"]).left(3)))])
		elif m > 0 and tw.agents.any(func(a: SettlementCrowd.Agent) -> bool: return a.phase != &"walk" and String((a.spots[a.entry] as Dictionary)["kind"]) in ["work", "inside"] and String((a.spots[a.entry] as Dictionary)["anchor"]) == "b:" + bid):
			late.append("%s %s" % [b["kind"], bid])
	print("| %s | %02d:%02d | %d %s | %d | %d | %d / %d / %d | %d / %d / %d |" % [day, h, m, square, str(kinds), street, within, laid, kept.size(), boards.size(), open, empty.size(), late.size()])
	print("NOTE %s: sky %s, asks '%s'; day %s" % [when, str(v.session.weather_sim.state if &"state" in v.session.weather_sim else "?"), SettlementTalk.crowd_of(v).sky_asks, str(tw.day.get("market"))])
	print("NOTE %s: open %s; on the square by role %s; shut with somebody in it: %s" % [when, str(open_kinds), str(who), str(late.slice(0, 8))])
	_ok(empty.is_empty(), "CH3 %s: whoever goes in at an open door finds somebody" % when, "%d open %s" % [open, str(empty.slice(0, 8))])
