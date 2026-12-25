extends SceneTree
## Cloud U part 1, the region roads end to end (docs/cloud/u/TRAFFIC.md, AUDIT_ITEMS.md): with REALM_REGION=1 a rider
## goes from one settlement of the open country to another by the region plan's roads, the ground streaming in round
## them, and counts the people met (the "roadlife" provider's parties inside MEET_M; again only after REARM_M).
##   RR0  New Journey boots the valley with the region on
##   RR1  the region's roads carry the names of the places they join, never "from the crossroads to the crossroads"
##   RR2  the band judge catches planted results: an empty road, a flood, one kind, a long bare stretch, floating people
##   RR3  the ride: every metre on the road, from the first settlement's node to the second's; the place's banner and the
##        settlement the player stands in at the end are the second's
##   RR4  the people met per km are inside BANDS, of several kinds, on the ground, bound for named places
##   RR5  one of them is talked to on the way: the prompt and the card name where they are bound
##   RR6  live planted fault: the same road with the traffic off (travel.traffic_density 0) fails the bands
##   RR7  planted fault: the ground read from Belorgard's own landscape (what the parties stood on before) is caught as
##        people off the ground
## Headless: the rider's body is stood along the road STEP_M a physics frame, the valley clock moved as a RIDE_MPS rider
## would spend it (as test_measured_ride does); where the ground ahead is not up yet the world holds the body and the
## ride waits, as in play.
## Run: godot --headless --path game --script res://tests/roadlife/test_region_ride.gd   -- fault_km=0.8

const LJ := preload("res://tests/life/life_journey.gd")

const RIDE_MPS := 6.0
const STEP_M := 2.0
const CLOCK_EVERY_M := 100.0
const START_MIN := 600.0       # 10:00
const MEET_M := 30.0
const REARM_M := 60.0
const ROUTE_MIN_M := 900.0     # the shortest road between two settlements that is at least this long is ridden
const HOLD_MAX_MS := 300000

const BANDS := {"met_per_km": [2.5, 30.0], "kinds_min": 3, "empty_max_m": 700.0, "off_ground_max": 0, "unnamed_max": 0}

var checks := 0
var fails := 0
var v: LivingValley = null
var rl: RoadLife = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the ride ran past 1500 s")
		quit(2))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## The bands a ride breaks (empty = a living road).
static func judge(r: Dictionary) -> Array[String]:
	var bad: Array[String] = []
	var b: Array = BANDS["met_per_km"]
	var mpk := float(r["met_per_km"])
	if mpk < float(b[0]):
		bad.append("%.1f met per km < %.1f (an empty road)" % [mpk, float(b[0])])
	if mpk > float(b[1]):
		bad.append("%.1f met per km > %.1f (a crowd)" % [mpk, float(b[1])])
	if int(r["kinds"]) < int(BANDS["kinds_min"]):
		bad.append("%d kinds < %d" % [int(r["kinds"]), int(BANDS["kinds_min"])])
	if float(r["empty_max_m"]) > float(BANDS["empty_max_m"]):
		bad.append("%.0f m with nobody > %.0f" % [float(r["empty_max_m"]), float(BANDS["empty_max_m"])])
	if int(r["off_ground"]) > int(BANDS["off_ground_max"]):
		bad.append("%d parties off the ground" % int(r["off_ground"]))
	if int(r["unnamed"]) > int(BANDS["unnamed_max"]):
		bad.append("%d parties bound nowhere" % int(r["unnamed"]))
	return bad


func _judge_faults() -> void:
	var good := {"met_per_km": 6.0, "kinds": 5, "empty_max_m": 300.0, "off_ground": 0, "unnamed": 0}
	var missed: Array[String] = []
	for f: Array in [["met_per_km", 0.0], ["met_per_km", 90.0], ["kinds", 1], ["empty_max_m", 2000.0], ["off_ground", 4], ["unnamed", 2]]:
		var r := good.duplicate()
		r[f[0]] = f[1]
		if judge(r).is_empty():
			missed.append("%s=%s" % [f[0], str(f[1])])
	_gate("RR2", judge(good).is_empty() and missed.is_empty(), "the judge passes a living road and catches six planted ones", str(missed))


# ------------------------------------------------------------------ the route

## The plan's settlements as {node id: roster index}.
func _settlement_nodes(dz: RegionDesign) -> Dictionary:
	var by_plan := {}
	var roster: Array = v.session.valley_map.hamlets
	for i in roster.size():
		by_plan[String((roster[i] as Dictionary).get("plan_id", ""))] = i
	var out := {}
	for nd: Dictionary in (dz.plan["nodes"] as Array):
		for key: String in [String(nd.get("ref", "")), String(nd["id"])]:
			if key != "" and by_plan.has(key):
				out[String(nd["id"])] = int(by_plan[key])
	return out


## Shortest way from node `from` to every node: {node: {d, legs: [[road, forward]], region_m}}.
func _ways(dz: RegionDesign, from: String) -> Dictionary:
	var best := {from: {"d": 0.0, "legs": [], "region_m": 0.0}}
	var done := {}
	while true:
		var at := ""
		for id: String in best.keys():
			if not done.has(id) and (at == "" or float(best[id]["d"]) < float(best[at]["d"])):
				at = id
		if at == "":
			break
		done[at] = true
		for rd: Dictionary in (dz.plan["roads"] as Array):
			var fwd := String(rd["from"]) == at
			var to := String(rd["to"]) if fwd else (String(rd["from"]) if String(rd["to"]) == at else "")
			if to == "" or done.has(to) or not dz.road_splines.has(String(rd["id"])):
				continue
			var d := float(best[at]["d"]) + float(rd["length_m"])
			if not best.has(to) or d < float(best[to]["d"]):
				best[to] = {"d": d, "legs": (best[at]["legs"] as Array) + [[String(rd["id"]), fwd]],
					"region_m": float(best[at]["region_m"]) + (0.0 if bool(rd["basin"]) else float(rd["length_m"]))}
	return best


## {from, to (roster indices), legs, d}: the shortest way of at least ROUTE_MIN_M between two settlements, all of it on
## the region's own roads (none of Belorgard's basin roads, which the other tests ride).
func _pick_route(dz: RegionDesign) -> Dictionary:
	var nodes := _settlement_nodes(dz)
	var ids: Array = nodes.keys()
	ids.sort()
	var best := {}
	for a: String in ids:
		var w := _ways(dz, a)
		for b: String in ids:
			if b <= a or not w.has(b):
				continue
			var way: Dictionary = w[b]
			print("     %s -> %s: %.0f m, %.0f m of it region road, %d legs" % [_name(int(nodes[a])), _name(int(nodes[b])), float(way["d"]), float(way["region_m"]), (way["legs"] as Array).size()])
			if float(way["region_m"]) < float(way["d"]) - 1.0 or float(way["d"]) < ROUTE_MIN_M:
				continue
			if best.is_empty() or float(way["d"]) < float(best["d"]):
				best = way.duplicate()
				best["from"] = int(nodes[a])
				best["to"] = int(nodes[b])
	return best


func _name(idx: int) -> String:
	return String((v.session.valley_map.hamlets[idx] as Dictionary)["name"])


static func _points(dz: RegionDesign, legs: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for l: Array in legs:
		var p: PackedVector2Array = (dz.road_splines[l[0]] as PackedVector2Array).duplicate()
		if not bool(l[1]):
			p.reverse()
		for i in range(1, p.size()):
			var n := maxi(1, ceili(p[i - 1].distance_to(p[i]) / STEP_M))
			for k in n:
				out.append(p[i - 1].lerp(p[i], float(k) / n))
		out.append(p[p.size() - 1])
	return out


# ------------------------------------------------------------------ the ride

func _set_clock(minute: float) -> void:
	var m := fposmod(minute, 1440.0)
	var ws: Variant = v.session.get(&"weather_sim")
	if ws is Object:
		(ws as Object).set(&"hour", int(m / 60.0))
		(ws as Object).set(&"minute", int(fposmod(m, 60.0)))
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set(&"hour_of_day", m / 60.0)
	if v.ai_director != null and v.ai_director.clock != null:
		v.ai_director.clock.set_minute(m)


## Stands the rider at `q` on the world's own ground, facing `to`; waits while the world holds the body. False when it
## never came.
func _stand(q: Vector2, to: Vector2) -> bool:
	var w := v.world
	w.teleport_player(v.player_actor, Vector3(q.x, w.ground_y_at(q.x, q.y) + 0.1, q.y))
	v.player_actor.velocity = Vector3.ZERO
	LJ.face(v, Vector3(to.x, 0.0, to.y))
	await physics_frame
	var t0 := Time.get_ticks_msec()
	while w.is_held(v.player_actor):
		if Time.get_ticks_msec() - t0 > HOLD_MAX_MS:
			return false
		await physics_frame
	return true


static func _off_ground(y: float, ground: float) -> bool:
	return absf(y - ground) > 1.0


func _ride(pts: PackedVector2Array, limit_m: float, talk: bool) -> Dictionary:
	var w := v.world
	var r := {"ridden": 0.0, "met": 0, "met_per_km": 0.0, "by_kind": {}, "kinds": 0, "empty_max_m": 0.0, "off_ground": 0, "unnamed": 0,
		"old_ground_off": 0, "off_road": 0.0, "stuck": false, "talk": {}, "legs_to": {}, "wall_ms": Time.get_ticks_msec()}
	var armed := {}
	var since := 0.0
	var next_clock := 0.0
	var prev := pts[0]
	for i in pts.size():
		var q := pts[i]
		var step := prev.distance_to(q)
		prev = q
		r["ridden"] = float(r["ridden"]) + step
		since += step
		if float(r["ridden"]) >= next_clock:
			_set_clock(START_MIN + float(r["ridden"]) / RIDE_MPS * RoadLifeMix.time_scale() / 60.0)
			next_clock += CLOCK_EVERY_M
		if not await _stand(q, pts[mini(i + 1, pts.size() - 1)]):
			r["stuck"] = true
			break
		var at := v.player_actor.global_position
		r["off_road"] = maxf(float(r["off_road"]), Vector2(at.x, at.z).distance_to(q))
		var seen := {}
		for p: Dictionary in rl.near():
			var pp: Vector3 = p["pos"]
			var d := Vector2(pp.x - at.x, pp.z - at.z).length()
			if d > REARM_M:
				continue
			var sid := String(p["sid"])
			seen[sid] = true
			if armed.has(sid) or d > MEET_M:
				continue
			armed[sid] = true
			since = 0.0
			r["met"] = int(r["met"]) + 1
			(r["by_kind"] as Dictionary)[String(p["kind"])] = int((r["by_kind"] as Dictionary).get(String(p["kind"]), 0)) + 1
			(r["legs_to"] as Dictionary)["%s -> %s" % [p["from"], p["to"]]] = true
			if _off_ground(pp.y, w.ground_y_at(pp.x, pp.z)):
				r["off_ground"] = int(r["off_ground"]) + 1
			if _off_ground(float(w.landscape.ground_y_at(pp.x, pp.z)), w.ground_y_at(pp.x, pp.z)):
				r["old_ground_off"] = int(r["old_ground_off"]) + 1
			if String(p["to"]) == "" or String(p["to"]) == String(p["from"]):
				r["unnamed"] = int(r["unnamed"]) + 1
			if talk and (r["talk"] as Dictionary).is_empty() and String(p["state"]) == "moving":
				r["talk"] = await _talk(p)
		for sid: String in armed.keys():
			if not seen.has(sid):
				armed.erase(sid)
		r["empty_max_m"] = maxf(float(r["empty_max_m"]), since)
		if float(r["ridden"]) >= limit_m:
			break
	r["met_per_km"] = float(r["met"]) / maxf(0.001, float(r["ridden"]) / 1000.0)
	r["kinds"] = (r["by_kind"] as Dictionary).size()
	r["wall_ms"] = Time.get_ticks_msec() - int(r["wall_ms"])
	return r


## Rides up to party `p`, reads the prompt, presses the interact key, reads the card and takes leave.
func _talk(p: Dictionary) -> Dictionary:
	var out := {"kind": String(p["kind"]), "to": String(p["to"]), "prompt": "", "ids": [], "way": ""}
	for _k in 5:
		var now := rl.party(String(p["sid"]))
		if now.is_empty():
			return out
		var pp: Vector3 = now["pos"]
		await _stand(Vector2(pp.x, pp.z) + Vector2(1.6, 0.0), Vector2(pp.x, pp.z))
		await process_frame
		out["prompt"] = LJ.prompt(v)
		if String(out["prompt"]).begins_with("[@interact] Talk to "):
			break
	await LJ.press(self, v, &"interact")
	out["ids"] = Array(LJ.card_ids(v))
	LJ.press_card(v, "way")
	await process_frame
	out["way"] = String(rl.last_outcome.get("text", ""))
	LJ.press_card(v, "leave")
	await process_frame
	return out


func _run() -> void:
	var fault_m := 800.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("fault_km="):
			fault_m = float(a.get_slice("=", 1)) * 1000.0
	_judge_faults()
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "region_ride")
	v = j.get("v")
	var up := bool(j.get("ok", false)) and v.world.region != null and v.world.region.design != null
	_gate("RR0", up, "New Journey boots the valley with the region on", String(j.get("error", "")))
	if not up:
		await _end(j)
		return
	v.world.arrival_timeout_s = 300.0
	var ov: Dictionary = v.session.game_session.config_overrides
	ov["travel.encounter_rate"] = 0.0           # the staged encounters stay out of the way: people are counted here
	for _i in 10:
		await physics_frame
	rl = ValleyLife.of(v).provider("roadlife") as RoadLife
	var dz := v.world.region.design
	var cross := String((RoadLifeMix.doc()["places"] as Dictionary)["junction_words"])
	var n_region := 0
	var lost: Array[String] = []
	var kind_of := {}
	for nd: Dictionary in (dz.plan["nodes"] as Array):
		kind_of[String(nd["id"])] = String(nd["kind"])
	var ends := {}
	var nameless := 0              # roads neither end of which stands in a named place: said "the crossroads" twice before
	for rd: Dictionary in (dz.plan["roads"] as Array):
		ends[String(rd["id"])] = "%s..%s" % [kind_of.get(String(rd["from"]), "?"), kind_of.get(String(rd["to"]), "?")]
		if not bool(rd["basin"]) and String(ends[String(rd["id"])]) in ["junction..junction", "junction..site", "site..junction"]:
			nameless += 1
	for id: String in rl.roads(v).keys():
		var rec: Dictionary = rl.roads(v)[id]
		if not bool(rec.get("region", false)):
			continue
		n_region += 1
		var to := String(((rec["outer"] as Array)[0] as Dictionary)["words"])
		print("     %s (%s): %s, %.0f m, %s -> %s" % [id, String(ends.get(id, "")), String(rec["klass"]), float(rec["len"]), String(rec["inner_words"]), to])
		if to == "" or String(rec["inner_words"]) == "" or to == String(rec["inner_words"]):
			lost.append(id)
	_gate("RR1", n_region > 0 and lost.is_empty(), "the region's %d roads join two different named places" % n_region, "%s; %d of them run between two nodes with no name of their own ('%s')" % [str(lost), nameless, cross])

	var way := _pick_route(dz)
	if way.is_empty():
		_gate("RR3", false, "two settlements are joined by region road", "")
		await _end(j)
		return
	var pts := _points(dz, way["legs"])
	var a_name := _name(int(way["from"]))
	var b_name := _name(int(way["to"]))
	print("  riding %s -> %s, %.0f m by %s" % [a_name, b_name, float(way["d"]), str(way["legs"])])
	var r := await _ride(pts, INF, true)
	for _i in 40:
		await physics_frame
	var at := v.player_actor.global_position
	v._sync_district_banner()
	_gate("RR3", not bool(r["stuck"]) and float(r["off_road"]) < 1.0 and v.world.hamlet_containing(at) == int(way["to"]) and v.session.settlement_name() == b_name
		and String(v.hud.get(&"_last_district_name")) == b_name, "ridden from %s to %s by road" % [a_name, b_name],
		"%.0f m in %.0f s of wall time, furthest off the road %.2f m, stands in '%s', HUD '%s'" % [float(r["ridden"]), float(r["wall_ms"]) / 1000.0, float(r["off_road"]), v.session.settlement_name(), String(v.hud.get(&"_last_district_name"))])
	var bad := judge(r)
	_gate("RR4", bad.is_empty(), "%d parties met, %.1f per km, %d kinds, longest stretch with nobody %.0f m" % [int(r["met"]), float(r["met_per_km"]), int(r["kinds"]), float(r["empty_max_m"])],
		"%s %s %s" % ["; ".join(bad), str(r["by_kind"]), str((r["legs_to"] as Dictionary).keys())])
	var tk: Dictionary = r["talk"]
	_gate("RR5", String(tk.get("way", "")).contains("the road to ") and String(tk.get("prompt", "")).contains(String(tk.get("to", "-"))) and (tk.get("ids", []) as Array).has("way") and String(tk.get("way", "")).contains(String(tk.get("to", "-"))),
		"a traveller on the region road says where they are bound", str(tk))
	_gate("RR7", int(r["old_ground_off"]) > 0, "planted fault: on the valley landscape's ground, the parties would be caught off the ground", "%d of %d" % [int(r["old_ground_off"]), int(r["met"])])

	ov["travel.traffic_density"] = 0.0
	print("  the same road with the traffic off, %.0f m" % fault_m)
	var dead := await _ride(pts, fault_m, false)
	# The knob is the everyday traffic's. Whom the world itself sends (caravans, hosts, errands, the trade between the towns) still goes.
	var everyday: Array = (dead["by_kind"] as Dictionary).keys().filter(func(k: String) -> bool: return RoadLifeMix.kinds(RoadLifeMix.doc()).has(k))
	_gate("RR6", everyday.is_empty() and not judge(dead).is_empty(), "live planted fault: with the traffic off nobody of every day is met, and the judge says so", "%s; %s" % ["; ".join(judge(dead)), str(dead["by_kind"])])
	await _end(j)


func _end(j: Dictionary) -> void:
	OS.set_environment("REALM_REGION", "")
	await LJ.finish(self, j)
	print("REGION RIDE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
