extends SceneTree
## A horse gains him something, in the running game and by keys: the same 2 km of the country's roads twice, once on foot and once
## on the mare, with Forward and Sprint held the whole way as a newcomer holds them and the view turned along the road.
##   BOOT  New Journey boots the valley with the region on, and its roads hold a way of WAY_M from home
##   FOOT  he runs it to the end; ROAD he keeps to the road
##   MARE  she carries him to the end of it; she keeps to the road, and stands on the ground
##   WINS  she needs less than WIN of his time (he has the untrained man's legs)
##   PLANT with plant=1 she is given a walk's top speed: WINS must fail
## Time is the game's own (physics ticks); ticks in which the world holds the body for ground still coming are counted apart.
## Exit code = failures.
## Run: godot --headless --path game --script res://mounts/tests/test_ride_beats_running.gd   -- way_m=2000

const LJ := preload("res://tests/life/life_journey.gd")
const RR := preload("res://tests/roadlife/test_region_ride.gd")

const WIN := 0.66
const REACH_M := 6.0           # a point of the road is passed when he is this near it, or ...
const REACH_S := 0.8           # ... as near as he comes in this time: who goes faster looks further down the road
const OFF_ROAD_M := 4.0        # he never leaves the road's line by more
const STUCK_S := 6.0           # no point passed for so long: he is stuck, and it is said where

var way_m := 2000.0
var plant := false
var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, what: String, ok: bool, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("  [%s] %s :: %s%s" % ["PASS" if ok else "FAIL", gate, what, (" -- " + detail) if detail != "" else ""])


## The road from the node nearest him out to the settlements, one after another, until it is `way_m` long.
func _road(dz: RegionDesign) -> PackedVector2Array:
	var rr: Object = RR.new()                    # (for its shortest ways; it never runs)
	rr.set(&"v", v)
	var h := v.player_actor.global_position
	var here := ""
	var best := INF
	for rd: Dictionary in (dz.plan["roads"] as Array):
		if not dz.road_splines.has(String(rd["id"])):
			continue
		var sp: PackedVector2Array = dz.road_splines[String(rd["id"])]
		for e: Array in [[String(rd["from"]), sp[0]], [String(rd["to"]), sp[sp.size() - 1]]]:
			var d := (e[1] as Vector2).distance_to(Vector2(h.x, h.z))
			if d < best:
				best = d
				here = String(e[0])
	var left: Array = (rr.call(&"_settlement_nodes", dz) as Dictionary).keys()
	left.sort()
	left.erase(here)
	var pts := PackedVector2Array()
	var length := 0.0
	while length < way_m and not left.is_empty():
		var ways: Dictionary = rr.call(&"_ways", dz, here)
		var next := ""
		for id: String in left:
			if ways.has(id) and (next == "" or float(ways[id]["d"]) < float(ways[next]["d"])):
				next = id
		if next == "":
			break
		left.erase(next)
		for q: Vector2 in RR._points(dz, ways[next]["legs"]):
			if not pts.is_empty():
				length += pts[pts.size() - 1].distance_to(q)
			pts.append(q)
			if length >= way_m:
				break
		here = next
	rr.free()
	print("  the way: %.0f m, %d points, from %s" % [length, pts.size(), str(pts[0]) if not pts.is_empty() else "-"])
	return pts if length >= way_m else PackedVector2Array()


func _look(to: Vector2) -> void:
	var a := v.player_actor.global_position
	v.player_ctrl.cam_yaw = atan2(-(to.x - a.x), -(to.y - a.z))
	v.player_actor.face_yaw = atan2(to.x - a.x, to.y - a.z)


## Along `pts` with the keys held. {s, held_s, m, off, end, stuck, gaits, float_m}
func _go(pts: PackedVector2Array, hb: HorseBody) -> Dictionary:
	var a := v.player_actor
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var r := {"s": 0.0, "held_s": 0.0, "m": 0.0, "off": 0.0, "end": false, "stuck": "", "gaits": {}, "float_m": 0.0}
	var i := 1
	var since := 0.0
	var track: Array[String] = []        # his last four seconds, for the worst place
	var near_it := 0
	var last := Vector2(a.global_position.x, a.global_position.z)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	while i < pts.size():
		var at := Vector2(a.global_position.x, a.global_position.z)
		var reach := maxf(REACH_M, (hb.speed if hb != null else 0.0) * REACH_S)
		while i < pts.size() and at.distance_to(pts[i]) < reach:
			i += 1
			since = 0.0
		if i >= pts.size():
			r["end"] = true
			break
		_look(pts[i])
		await physics_frame
		if v.world.is_held(a) or (hb != null and v.world.is_held(hb)):
			r["held_s"] = float(r["held_s"]) + dt
			if float(r["held_s"]) > 600.0:
				r["stuck"] = "held by the world for ten minutes"
				break
			continue
		r["s"] = float(r["s"]) + dt
		since += dt
		at = Vector2(a.global_position.x, a.global_position.z)
		r["m"] = float(r["m"]) + at.distance_to(last)
		last = at
		var off := INF                       # (from the road where he is, not from the point he makes for)
		for k in range(maxi(1, i - 14), i + 1):
			off = minf(off, at.distance_to(Geometry2D.get_closest_point_to_segment(at, pts[k - 1], pts[k])))
		if off > float(r["off"]):
			r["off"] = off
			r["off_at"] = "at (%.0f, %.0f), %.1f m/s" % [at.x, at.y, hb.speed if hb != null else 0.0]
			if off > OFF_ROAD_M * 0.6:
				near_it = 90
		if Engine.get_physics_frames() % 12 == 0:
			track.append("%.1f,%.1f v%.1f %.0f>%.0f y%.1f%s%s" % [at.x, at.y, hb.speed if hb != null else 0.0, rad_to_deg(hb.heading if hb != null else a.face_yaw), rad_to_deg(a.face_yaw),
				a.global_position.y, (" " + String(hb.refusal)) if hb != null else "", " wet" if hb != null and hb.water_depth > 0.1 else ""])
			if track.size() > 20:
				track.pop_front()
		if near_it > 0:
			near_it -= 1
			if near_it == 0:
				r["track"] = track.duplicate()
				r["pts"] = Array(pts.slice(maxi(0, i - 14), mini(pts.size(), i + 4))).map(func(q: Vector2) -> String: return "%.0f,%.0f" % [q.x, q.y])
		if hb != null:
			var g := String(hb.gait)
			(r["gaits"] as Dictionary)[g] = float((r["gaits"] as Dictionary).get(g, 0.0)) + dt
			r["float_m"] = maxf(float(r["float_m"]), absf(hb.global_position.y - float(v.world.ground_y_at(at.x, at.y))))
		if since > STUCK_S:
			r["stuck"] = "%.0f m along, at (%.1f, %.1f)%s" % [float(r["m"]), at.x, at.y, (", refused: %s" % hb.refusal) if hb != null else ""]
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	return r


## His track and the road's points about the place he left it furthest.
func _tell_track(who: String, r: Dictionary) -> void:
	if r.has("track") and float(r["off"]) >= OFF_ROAD_M:
		print("  [FAIL] TRACK %s: the road %s" % [who, " ".join(r["pts"])])
		for q in range(0, (r["track"] as Array).size(), 7):
			print("  [FAIL] TRACK %s: %s" % [who, " | ".join((r["track"] as Array).slice(q, q + 7))])


func _say(r: Dictionary) -> String:
	return "%.0f m in %.0f s (%.1f m/s), held %.1f s, furthest off the road %.1f m%s" % [float(r["m"]), float(r["s"]), float(r["m"]) / maxf(0.01, float(r["s"])),
		float(r["held_s"]), float(r["off"]), (", STUCK " + String(r["stuck"])) if String(r["stuck"]) != "" else ""]


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("way_m="):
			way_m = float(s.trim_prefix("way_m="))
		elif s == "plant=1":
			plant = true
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "ride_beats_running")
	v = j.get("v")
	var up := bool(j.get("ok", false)) and v.world.region != null and v.world.region.design != null
	_ok("BOOT", "New Journey boots the valley with the region on", up, String(j.get("error", "")))
	if not up:
		await _end(j)
		return
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0      # nobody waylays him: this is about the way
	LJ.dry_sky(v)
	var pts := _road(v.world.region.design)
	_ok("BOOT", "the country's roads hold a way of %.0f m from home" % way_m, not pts.is_empty())
	if pts.is_empty():
		await _end(j)
		return
	var start := Vector3(pts[0].x, 0.0, pts[0].y)
	LJ.stand(v, start, Vector3(pts[4].x, 0.0, pts[4].y))
	for _k in 120:
		await physics_frame
	var foot := await _go(pts, null)
	_ok("FOOT", "he runs it to the end", bool(foot["end"]), _say(foot))
	_ok("ROAD", "on foot he keeps to the road", float(foot["off"]) < OFF_ROAD_M, "%.1f m" % float(foot["off"]))

	LJ.stand(v, start, Vector3(pts[4].x, 0.0, pts[4].y))
	for _k in 120:
		await physics_frame
	var vm := ValleyMounts.of(v)
	vm.grant_horse(0, "bramble", "earned")
	var hb := vm.body(0)
	hb.mode = &"idle"
	var side := (pts[4] - pts[0]).normalized().orthogonal() * 1.4
	hb.place(Vector3(start.x + side.x, 0.0, start.z + side.y), atan2(pts[4].x - pts[0].x, pts[4].y - pts[0].y))
	for _k in 30:
		await physics_frame
	var got := vm.mount(0)
	_ok("MARE", "he is in the saddle", vm.is_mounted(0), str(got))
	if vm.is_mounted(0):
		for _k in 90:
			await physics_frame
		if plant:
			for g: String in ["trot", "canter", "gallop"]:
				MountData.gait(g)["speed"] = 1.7
		var mare := await _go(pts, hb)
		_ok("MARE", "she carries him to the end of it", bool(mare["end"]), "%s; gaits %s; wind %.0f at the end" % [_say(mare), str(mare["gaits"]), hb.stamina])
		_tell_track("mare", mare)
		_ok("ROAD", "she keeps to the road", float(mare["off"]) < OFF_ROAD_M, "%.1f m %s" % [float(mare["off"]), str(mare.get("off_at", ""))])
		_ok("MARE", "she stands on the ground all the way", float(mare["float_m"]) < 0.6, "%.2f m at the worst" % float(mare["float_m"]))
		_ok("WINS", "she needs less than %.0f %% of his time" % (WIN * 100.0), bool(mare["end"]) and bool(foot["end"]) and float(mare["s"]) < float(foot["s"]) * WIN,
			"%.0f s against %.0f s" % [float(mare["s"]), float(foot["s"])])
	await _end(j)


func _end(j: Dictionary) -> void:
	OS.set_environment("REALM_REGION", "")
	await LJ.finish(self, j)
	print("RIDE BEATS RUNNING: %d checks, %d failed" % [checks, fails])
	quit(fails)
