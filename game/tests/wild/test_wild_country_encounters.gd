extends SceneTree
## Encounters fit the ground they stand on, in the country round Belorgard (REALM_REGION=1), and never repeat within an
## hour of play (INBOX_Y 2026-12-22 item 3). Played as a player (docs/cloud/AUDIT1_ORDERS.md rule 1): New Journey
## through the wizard by clicks with the journey's encounter rate at 3 (a journey setting), then keys only (W held with
## the camera turned) along the region's roads, out of Belorgard to an outlying hamlet, and a turn round its streets.
##   CE0  New Journey by clicks boots the valley with the country on (a region design, three or more hamlet places)
##   CE1  the road to an outlying hamlet is walked by keys from Belorgard and the hamlet is reached (no teleport)
##   CE2  walk-ins are drawn on the way: at least one on the road out, two by the time he is home again by the same road
##   CE3  no walk-in is drawn, or set down, inside any town: Belorgard's streets or any hamlet's pad (radius_m), also
##        while walking round the hamlet's own streets after arriving
##   CE4  each drawn walk-in records the ground it stands on as the world has it: the biome
##        (RegionDesign.biome_at there), on a road or not (the plan's and the basin's roads), the nearest town
##        (RegionPlaces.nearest over the world's hamlet places) and the metres to it; the town's name is its words
##   CE5  the country's roads are the director's roads: the walk out is on a country road for most of its checks,
##        with its class (highroad = arterial ...) and the plan's junctions as crossroads
##   CE6  no kind is drawn twice within the hour of play (pacing.repeat_window_play_min), walk-ins and trips alike
##   CE7  no SCRIPT ERROR on the walk
## On the base (before this change) CE3 (hamlet pads were wild), CE4 (no ground recorded; biome from the basin's road
## table) and CE5 (no country roads: every check off-road) fail.
##
## Run: REALM_REGION=1 is set here. godot --headless --path game --script res://tests/wild/test_wild_country_encounters.gd
## (about 10-15 min on a shared box)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const ZJ := preload("res://tests/z/z_journey.gd")
const SEED := 11

var checks := 0
var fails := 0
var _v: LivingValley = null
var _wild: WildEncounters = null
var _seen_ids := {}
var draws: Array = []          # {id, kind, ground, facts, vars, play_s, in_pad_from, in_pad_at}
var checks_seen := 0
var on_country_road := 0
var road_classes := {}
var _asked := ""                      # what the director last answered, and where: printed as it changes
var _last_checks := -1
var checks_in_pad := 0         # director checks made while the player stood inside a hamlet's pad (radius_m)
var pad_where: Array = []


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")       # the country round Belorgard: before the launcher builds anything
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _boot(p: Variant) -> bool:
	var knobs: Dictionary = ZJ.ALL_ON.duplicate()
	knobs["travel.encounter_rate"] = 3.0          # the journey's setting, picked in the wizard
	p.j = await ZJ.begin(self, "qa_y_country_enc", "old_empire", SEED, "market_craft", knobs)
	p.v = p.j.get("v")
	if not bool(p.j.get("ok", false)) or p.v == null:
		print("BOOT FAILED: " + String(p.j.get("error", "")))
		return false
	p.t0_tick = p.tick()
	await p.frames(90)
	p._prev = p.state()
	return true


## Watches every physics frame: a new walk-in on the road is recorded with where the player stood and the ground.
func _watch() -> void:
	if _v == null or _wild == null or not is_instance_valid(_v):
		return
	var slot := _v.local_slot
	var st := WildEncounterLog.of(_v.session).slot(slot)
	var asked := "%s %s" % [String(_wild.last_draw.get("reason", "")), str((_wild.last_draw.get("from", Vector3.ZERO) as Vector3).round())]
	if asked != _asked:
		_asked = asked
		print("  asked: %s, %.0f s of play" % [asked, _played(_v)])
	if int(st["checks"]) != _last_checks:
		_last_checks = int(st["checks"])
		checks_seen += 1
		var from: Vector3 = _wild.last_draw.get("from", _v.player_actor.global_position)
		var inp := _in_pad(_v, from)
		if inp != "":
			checks_in_pad += 1
			pad_where.append("%s at (%.1f, %.1f) %s" % [inp, from.x, from.z, String(_wild.last_draw.get("reason", ""))])
	var e := _wild.live_of(slot)
	if e.is_empty() or _seen_ids.has(int(e["id"])):
		return
	_seen_ids[int(e["id"])] = true
	draws.append({"id": int(e["id"]), "kind": String(e["kind"]), "pos": e["pos"], "ground": (e.get("ground", {}) as Dictionary).duplicate(),
		"facts": (e.get("facts", {}) as Dictionary).duplicate(), "vars": (e.get("vars", {}) as Dictionary).duplicate(),
		"play_s": _played(_v), "player": _v.player_actor.global_position})


## The slot's play clock (WildEncounterLog.play_s; asked by name so the test also runs against the base to show
## which gates fail there).
static func _played(v: LivingValley) -> float:
	var lg: Object = WildEncounterLog.of(v.session)
	return float(lg.call(&"play_s", v.local_slot)) if lg.has_method(&"play_s") else -1.0


## Each place in the country (the session's roster's), pads as the world has them.
static func _places(v: LivingValley) -> Array[Dictionary]:
	return v.world.hamlet_places


static func _in_pad(v: LivingValley, at: Vector3, extra := 0.0) -> String:
	for h: Dictionary in _places(v):
		var r := float(h["radius_m"]) + extra
		if (h["pos"] as Vector2).length() < 1.0:
			r = maxf(r, float(WildEncounterDirector.pacing(WildEncounterDirector.doc()).get("town_clear_m", 85.0)))
		if (h["pos"] as Vector2).distance_to(Vector2(at.x, at.z)) < r:
			return "hamlet %d (sid %d)" % [int(h["idx"]), int(h["settlement_id"])]
	return ""


## The plan's road network as a graph: node id -> [[other node, road points oriented from this node], ...].
static func _graph(plan: Dictionary) -> Dictionary:
	var g := {}
	for rd: Dictionary in plan.get("roads", []):
		var a := String(rd.get("from", ""))
		var b := String(rd.get("to", ""))
		var pts := PackedVector2Array(rd.get("points", PackedVector2Array()))
		if a == "" or b == "" or pts.size() < 2:
			continue
		var rev := pts.duplicate()
		rev.reverse()
		if not g.has(a):
			g[a] = []
		if not g.has(b):
			g[b] = []
		(g[a] as Array).append([b, pts, String(rd["id"])])
		(g[b] as Array).append([a, rev, String(rd["id"])])
	return g


static func _len(pts: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, pts.size()):
		l += pts[i].distance_to(pts[i - 1])
	return l


## The shortest way by road from `start` to any node in `goals`: {node, pts}.
static func _route(g: Dictionary, start: String, goals: Array) -> Dictionary:
	var dist := {start: 0.0}
	var prev := {}
	var open := [start]
	var done := {}
	while not open.is_empty():
		open.sort_custom(func(x: String, y: String) -> bool: return float(dist[x]) < float(dist[y]))
		var n: String = open.pop_front()
		if done.has(n):
			continue
		done[n] = true
		if n in goals:
			var pts := PackedVector2Array()
			var cur := n
			var legs: Array = []
			while prev.has(cur):
				legs.push_front(prev[cur][1])
				cur = String(prev[cur][0])
			for leg: PackedVector2Array in legs:
				pts.append_array(leg)
			return {"node": n, "pts": pts, "len": float(dist[n])}
		for e: Array in g.get(n, []):
			var m := String(e[0])
			var nd := float(dist[n]) + _len(e[1] as PackedVector2Array)
			if not dist.has(m) or nd < float(dist[m]):
				dist[m] = nd
				prev[m] = [n, e[1]]
				open.append(m)
	return {}


## Distance from (x, z) to the nearest road the world has (the plan's country roads and Belorgard's own).
static func _road_dist(v: LivingValley, x: float, z: float) -> float:
	var best := INF
	var q := Vector2(x, z)
	var dz: Object = v.world.region.design
	var spl: Dictionary = dz.get(&"road_splines")
	for id: Variant in spl.keys():
		var pts: PackedVector2Array = spl[id]
		for i in range(1, pts.size()):
			best = minf(best, Geometry2D.get_closest_point_to_segment(q, pts[i - 1], pts[i]).distance_to(q))
	return best


func _run() -> void:
	var p := QP.new(self, "y_country_enc")
	var wall := Time.get_ticks_msec()
	var booted: bool = await _boot(p)
	var v: LivingValley = p.v
	var country: bool = booted and v.world.region != null and v.world.region.design != null and _places(v).size() >= 3
	_gate("CE0", country, "New Journey through the wizard by clicks boots the valley with the country on (encounter rate 3)",
		"places %d" % (_places(v).size() if booted else 0))
	if not country:
		_end(p)
		return
	_v = v
	_wild = ValleyLife.of(v).provider("wild") as WildEncounters
	_last_checks = int(WildEncounterLog.of(v.session).slot(v.local_slot)["checks"])     # only the checks made from here on
	physics_frame.connect(_watch)
	var plan: Dictionary = v.world.region.design.plan
	var slot := v.local_slot
	# ---- CE1 out of Belorgard by the road to the nearest outlying hamlet
	var goals: Array = []
	var by_node := {}
	for h: Dictionary in plan.get("hamlets", []):
		if not bool(h.get("hub", false)):
			goals.append(String(h.get("node", h["id"])))
			by_node[String(h.get("node", h["id"]))] = h
	var route := _route(_graph(plan), "hub", goals)
	if route.is_empty():
		_gate("CE1", false, "a road from Belorgard to an outlying hamlet", "goals %s" % str(goals))
		_end(p)
		return
	var target: Dictionary = by_node[String(route["node"])]
	var tpos: Vector2 = target["pos"]
	var trad := float(target["radius_m"])
	print("route: hub -> %s at %s (r %.0f m), %.0f m by road, %d points; places %s" % [String(route["node"]), str(tpos), trad,
		float(route["len"]), (route["pts"] as PackedVector2Array).size(), str(_places(v).map(func(h: Dictionary) -> String: return "%d@%s r%.0f" % [int(h["idx"]), str(h["pos"]), float(h["radius_m"])]))])
	var pts: PackedVector2Array = route["pts"]
	var last := Vector2(INF, INF)
	var legs := 0
	for i in pts.size():
		var q := pts[i]
		if last.is_finite() and q.distance_to(last) < 18.0 and i < pts.size() - 1:
			continue
		if q.distance_to(tpos) < trad * 0.5:
			break                                   # into the hamlet: its own streets come next
		last = q
		await p.go(Vector3(q.x, 0.0, q.y), 3.0, true)
		legs += 1
		if legs % 10 == 0:
			var me0: Vector3 = v.player_actor.global_position
			print("  leg %d at (%.0f, %.0f), %d drawn, %.0f m walked outside town" % [legs, me0.x, me0.z, draws.size(),
				float(WildEncounterLog.of(v.session).slot(slot)["walked_m"])])
	await p.go(Vector3(tpos.x, 0.0, tpos.y), trad * 0.6, true)
	var me: Vector3 = v.player_actor.global_position
	var reached := Vector2(me.x, me.z).distance_to(tpos) <= trad
	_gate("CE1", reached and p.how["tp"] == 0, "the hamlet is reached by keys along the road from Belorgard (%d legs)" % legs,
		"at (%.0f, %.0f), %.0f m from its centre (r %.0f); keys %d step %d tp %d" % [me.x, me.z, Vector2(me.x, me.z).distance_to(tpos), trad,
		p.how["keys"], p.how["step"], p.how["tp"]])
	var draws_out := draws.size()
	# ---- in the hamlet's streets: back out to the edge of its pad along the road walked in, and in again, twice
	# (ground the walk in has just crossed; some 120 m inside the pad, where the director checked every 15 m before)
	var edge_i := -1
	for i2 in pts.size():
		if pts[i2].distance_to(tpos) < trad * 0.95:
			edge_i = i2
			break
	if edge_i > 0:
		var edge := pts[edge_i]
		for _round in 2:
			await p.go(Vector3(edge.x, 0.0, edge.y), 2.5, true)
			await p.go(Vector3(me.x, 0.0, me.z), 2.5, true)
	# ---- home again by the same road: since the wide country's quiet rules (G137; docs/cloud/y/COUNTRY.md, fourth count: 70 s of play
	# between two meetings even at rate 3, a find holds 25 s more) one way out, 190 s at a run, has room for one or two meetings only
	for i3 in range(pts.size() - 1, -1, -1):
		var q3 := pts[i3]
		if last.is_finite() and q3.distance_to(last) < 18.0 and i3 > 0:
			continue
		if q3.distance_to(tpos) < trad * 0.5:
			continue
		if q3.length() < 60.0:
			break
		last = q3
		await p.go(Vector3(q3.x, 0.0, q3.y), 3.0, true)
	var checks_back := checks_in_pad
	# ---- CE2..CE6
	_gate("CE2", draws_out >= 1 and draws.size() >= 2, "walk-ins are drawn on the road out (%d) and home (%d in all)" % [draws_out, draws.size()], str(draws.map(func(d: Dictionary) -> String: return String(d["kind"]))))
	var bad_town: Array = []
	for d: Dictionary in draws:
		var g: Dictionary = d["ground"]
		var from: Vector3 = g.get("from", d["player"])
		var where_from := _in_pad(v, from)
		var where_at := _in_pad(v, d["pos"] as Vector3)
		if where_from != "" or where_at != "":
			bad_town.append("%s from %s at %s (%s / %s)" % [String(d["kind"]), str(from), str(d["pos"]), where_from, where_at])
	_gate("CE3", bad_town.is_empty() and checks_back == 0, "no walk-in drawn or set down inside a town; no director check at all inside a hamlet's pad",
		"%s; checks inside a pad %d %s" % [str(bad_town), checks_back, str(pad_where.slice(0, 4))])
	var bad_ground: Array = []
	var near_m := float((WildEncounterDirector.doc().get("country", {}) as Dictionary).get("near_town_m", 150.0))
	var road_near := float(WildEncounterDirector.pacing(WildEncounterDirector.doc()).get("road_near_m", 16.0))
	for d2: Dictionary in draws:
		var g2: Dictionary = d2["ground"]
		var at: Vector3 = d2["pos"]
		var why: Array = []
		if g2.is_empty():
			why.append("no ground recorded")
		else:
			var biome := String(v.world.region.design.biome_at(at.x, at.z))
			if String(g2.get("biome", "")) != biome:
				why.append("biome %s, the world says %s" % [String(g2.get("biome", "")), biome])
			if float(d2["facts"].get("biome_" + biome, 0.0)) != 1.0:
				why.append("facts lack biome_%s" % biome)
			var rd := _road_dist(v, at.x, at.z)
			if absf(rd - road_near) > 3.0 and bool(g2.get("on_road", false)) != (rd <= road_near):
				why.append("on_road %s, nearest road %.1f m" % [str(g2.get("on_road", false)), rd])
			var near := RegionPlaces.nearest(_places(v), at.x, at.z)
			var tm := maxf(0.0, (near["pos"] as Vector2).distance_to(Vector2(at.x, at.z)) - float(near["radius_m"]))
			if int(g2.get("town_sid", -1)) != int(near["settlement_id"]) or absf(float(g2.get("town_m", -1.0)) - tm) > 0.5:
				why.append("town %d at %.0f m, the world says %d at %.0f m" % [int(g2.get("town_sid", -1)), float(g2.get("town_m", -1.0)), int(near["settlement_id"]), tm])
			var want_near := clampf(1.0 - tm / near_m, 0.0, 1.0)
			if absf(float(d2["facts"].get("near_town", -1.0)) - want_near) > 0.01:
				why.append("near_town %.2f, want %.2f" % [float(d2["facts"].get("near_town", -1.0)), want_near])
			var home := String(v.session.settlement_name(int(near["settlement_id"])))
			if String(d2["vars"].get("home", "")) != home:
				why.append("home '%s', the nearest town is '%s'" % [String(d2["vars"].get("home", "")), home])
		if not why.is_empty():
			bad_ground.append("%s: %s" % [String(d2["kind"]), "; ".join(PackedStringArray(why))])
	_gate("CE4", draws.size() >= 2 and bad_ground.is_empty(), "every walk-in records the ground it stands on as the world has it",
		str(bad_ground) if not bad_ground.is_empty() else str(draws.map(func(d: Dictionary) -> String:
			return "%s %s road=%s town %d @%.0fm" % [String(d["kind"]), String(d["ground"].get("biome", "")), str(d["ground"].get("on_road", "")),
				int(d["ground"].get("town_sid", 0)), float(d["ground"].get("town_m", 0.0))])))
	# CE5: the director's roads include the country's
	var rds := _wild.roads(v)
	var country_roads := 0
	for id: Variant in rds.keys():
		if String((rds[id] as Dictionary).get("kind", "")) != "":
			country_roads += 1
			road_classes[String((rds[id] as Dictionary)["kind"])] = String((rds[id] as Dictionary)["klass"])
	var on_rd := 0
	for d3: Dictionary in draws:
		if bool(d3["ground"].get("on_road", false)) and String(d3["ground"].get("road_kind", "")) != "":
			on_rd += 1
	var jn := _wild.junctions(v).size()
	_gate("CE5", country_roads >= 3 and on_rd >= 1 and jn >= 1, "the country's roads are the director's (%d roads, classes %s, %d crossroads)" % [country_roads, str(road_classes), jn],
		"walk-ins on a country road %d of %d" % [on_rd, draws.size()])
	# CE6: no repeats within the hour of play
	var win_s := float(WildEncounterDirector.pacing(WildEncounterDirector.doc()).get("repeat_window_play_min", 0.0)) * 60.0
	var reps: Array = []
	var lg := WildEncounterLog.of(v.session).entries(slot)
	for i in draws.size():
		for j in range(0, i):
			if draws[j]["kind"] == draws[i]["kind"] and float(draws[i]["play_s"]) - float(draws[j]["play_s"]) < win_s:
				reps.append(String(draws[i]["kind"]))
	var played := _played(v)
	_gate("CE6", win_s >= 3600.0 and reps.is_empty() and draws.size() >= 2 and played > 0.0,
		"no kind is drawn twice within the hour of play (%.0f s played, %d drawn)" % [played, draws.size()],
		"repeats %s; log %s" % [str(reps), str(lg.map(func(e: Dictionary) -> String: return String(e.get("kind", ""))))])
	_gate("CE7", p.trap.count == 0, "no SCRIPT ERROR on the walk", str(p.trap.lines.slice(0, 3)))
	print("walk: keys %d, step %d, tp %d; checks seen %d; %.0f s" % [p.how["keys"], p.how["step"], p.how["tp"], checks_seen, (Time.get_ticks_msec() - wall) / 1000.0])
	_end(p)


func _end(p: Variant) -> void:
	print("test_wild_country_encounters: %d/%d passed" % [checks - fails, checks])
	if physics_frame.is_connected(_watch):
		physics_frame.disconnect(_watch)
	if p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)
