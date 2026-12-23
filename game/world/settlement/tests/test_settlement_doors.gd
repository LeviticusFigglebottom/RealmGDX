extends SceneTree
## Gates for SettlementDoors (docs/slice/b1/SETTLEMENTS.md section 16), seeds 1 and 2, region on:
##   D every home and inn of every settlement has a door from its grown prefab (not the planner's footprint edge),
##     facing its street, with a clear way at knee height from the step before it to the street, and its doorway open
##     in the collision (a ray from the step out to the step in hits nothing);
##   O the doors open and lock by the cast and the hour (stranger, household, keeper; night; nobody home), and by the
##     data (`doors` in settlement_rules.json: moving `night_from` opens a home at that hour);
##   W the player's body (RigActor, the game's step-up) walks from the step before every home's and inn's door through
##     the doorway and stands inside on the floor, the building's collision as RegionSites.build makes it;
##   C residents go home and to the inn by the door: their indoors spot is the door's threshold, and the walk there
##     passes the step before it;
##   R region off: no doors, no settlement crowd.
## godot --headless --fixed-fps 60 --path game --script res://world/settlement/tests/test_settlement_doors.gd [-- seeds=1,2]

const D := preload("res://world/region/region_design.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")
const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")

## Through the doorway: the body's centre this far past the door's outer plane (its back clear of a 3-voxel wall).
const MIN_DEPTH_M := 0.55

var fails := 0
var checks := 0
var _mat := StandardMaterial3D.new()


class FakeRegion extends RefCounted:
	var design: RegionDesign = null
	var sites_kit: Object = null


class FakeWorld extends Node3D:
	var region: Object = null
	var players: Array = []
	var culture_id := &"hearthfolk"

	func ground_y_at(x: float, z: float) -> float:
		var reg := region as FakeRegion
		return reg.design.sample_height(x, z) if reg != null and reg.design != null else 0.0


class Viewer extends Node3D:
	var crouched := false
	var sprint := false
	var velocity := Vector3.ZERO
	var slot := 0
	var face_yaw := 0.0


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _design(seed: int) -> RegionDesign:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(seed)
	var d := RegionDesign.new()
	var setl := Inputs.demo_settlements()
	d.setup(bel, seed, D.make_plan(seed, setl, int(setl[0]["id"])), true)
	return d


func _run() -> void:
	var seeds: Array = [1, 2]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = Array(a.substr(6).split(",")).map(func(x: String) -> int: return int(x))
	for seed: int in seeds:
		await _seed(seed)
	_region_off()
	print("SETTLEMENT DOORS: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)


## Every part of the design's settlements grown as the region grows it (VoxelCraftJob._grow, on the worker pool):
## {part id -> [part, prefab]}; every doorway learnt.
func _grow(d: RegionDesign) -> Dictionary:
	var parts: Array = []
	for st: Dictionary in d.sites:
		if String(st.get("kind", "")) == "settlement":
			parts.append_array(st["parts"])
	var t0 := Time.get_ticks_msec()
	var job := CraftJob.new()
	job.start(parts)
	job.wait()
	var by_key := {}
	for i in job.keys.size():
		by_key[job.keys[i]] = job.built[i]
	var out := {}
	for p: Dictionary in parts:
		var pf: Dictionary = by_key[CraftJob.key_of(p)]
		out[String(p["id"])] = [p, pf]
		if String(p["kind"]) == "structure":
			SettlementDoors.learn(p, pf)
	print("     grew %d parts (%d unique) in %d ms" % [parts.size(), job.keys.size(), Time.get_ticks_msec() - t0])
	return out


func _body(parent: Node3D, part: Dictionary, pf: Dictionary) -> void:
	var cf: PackedVector3Array = pf.get("col", PackedVector3Array())
	if cf.is_empty():
		return
	var pos: Vector2 = part["pos"]
	var xf := RegionSites.part_xf(part)
	var n0 := parent.get_child_count()
	RigWorld.add_collision(parent, xf * cf)
	for c in range(n0, parent.get_child_count()):
		parent.get_child(c).set_meta(&"part", "%s %s at %s" % [String(part.get("kind", "")), String(part.get("type", "")), str(pos)])


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	return root.get_world_3d().direct_space_state.intersect_ray(q)


## The dressing near a point (the blocked-way message): the nearest fence cell and prop of the settlement.
func _near_dress(rec: Dictionary, p: Vector2) -> String:
	var best := "nothing of the dressing within 1.5 m"
	var bd := 1.5
	var sm: Dictionary = rec.get("dress", {})
	for key: String in ["yards", "fronts"]:
		for y: Dictionary in sm.get(key, []):
			var runs: Array = y["runs"] if key == "fronts" else [y["cells"]]
			for run: PackedVector2Array in runs:
				for c: Vector2 in run:
					if c.distance_to(p) < bd:
						bd = c.distance_to(p)
						best = "%s cell of %s %.2f m off" % [key, String(y["building"]), bd]
	return best


static func _nearest_on(pts: PackedVector2Array, p: Vector2) -> Vector2:
	var best := pts[0]
	for i in range(1, pts.size()):
		var q := Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i])
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best


func _seed(seed: int) -> void:
	print("-- seed %d" % seed)
	SettlementDoors.clear_cache()
	var d := _design(seed)
	var grown := _grow(d)
	# ---- D: doors from the prefab, toward the street, a clear way, an open doorway.
	var space := Node3D.new()
	root.add_child(space)
	for k: String in grown:
		_body(space, grown[k][0], grown[k][1])
	for _i in 3:
		await physics_frame
	var n := 0
	var from_prefab := 0
	var facing := 0
	var clear := 0
	var open_way := 0
	var inns := 0
	var inn_blocked := 0
	var moved := 0.0
	var bad: Array = []
	var homes_inns: Array = []
	for rec: Dictionary in d.settlement_recs:
		for dr: Dictionary in SettlementDoors.doors_of(d, rec):
			if String(dr["kind"]) not in ["house", "inn"]:
				continue
			n += 1
			homes_inns.append([rec, dr])
			var b: Dictionary = {}
			for bb: Dictionary in rec["buildings"]:
				if String(bb["id"]) == String(dr["id"]):
					b = bb
			if String(dr["source"]) == "prefab" and bool(dr["walk_in"]):
				from_prefab += 1
			var door: Vector3 = dr["door"]
			var od: Vector3 = dr["out_dir"]
			moved = maxf(moved, Vector2(door.x, door.z).distance_to(b["door"]))
			var st: Dictionary = rec["streets"][int(b["street"])]
			var o3: Vector3 = dr["outside"]
			var sp := _nearest_on(st["points"], Vector2(o3.x, o3.z))
			var to_st := sp - Vector2(door.x, door.z)
			if to_st.normalized().dot(Vector2(od.x, od.z)) >= 0.5:
				facing += 1
			else:
				bad.append("%s faces %s, street at %s" % [dr["id"], od, to_st])
			var gy := float(dr["ground_y"])
			var hit := _ray(Vector3(o3.x, gy + 0.6, o3.z), Vector3(sp.x, gy + 0.6, sp.y))
			if hit.is_empty():
				clear += 1
			else:
				bad.append("%s: the way to the street is blocked at %s (%.1f m out of %.1f; door %s, outside %s, sill %.2f m over the ground)" % [dr["id"], str(hit["position"]),
					Vector2(o3.x, o3.z).distance_to(Vector2(hit["position"].x, hit["position"].z)), Vector2(o3.x, o3.z).distance_to(sp), str(door), str(o3),
					float(dr["floor_y"]) - gy])
				var o_l := o3 + od * 2.5
				var l_way := _ray(Vector3(o3.x, gy + 0.6, o3.z), Vector3(o_l.x, gy + 0.6, o_l.z)).is_empty() and _ray(Vector3(o_l.x, gy + 0.6, o_l.z), Vector3(sp.x, gy + 0.6, sp.y)).is_empty()
				bad.append("    straight out 2.5 m, then to the street: %s" % ("clear" if l_way else "blocked too"))
				bad.append("    what stands there: %s; the collider: %s" % [_near_dress(rec, Vector2(hit["position"].x, hit["position"].z)),
					str((hit["collider"] as Object).get_meta(&"part", "?")) if hit.get("collider") is Node else "?"])
			var fy := float(dr["floor_y"]) + 1.0
			var i3: Vector3 = dr["inside"]
			if _ray(Vector3(o3.x, fy, o3.z), Vector3(i3.x, fy, i3.z)).is_empty():
				open_way += 1
			if String(dr["kind"]) == "inn":
				# The walk test's point, 0.8 m past the inside step: nothing at knee or hip height on the way there
				# (a bench or table straight in from the door stopped the walker, SETTLEMENTS.md 18, settle round three).
				var deep := i3 + (i3 - o3).normalized() * 0.8
				for hh: float in [0.35, 0.7]:
					var hk := _ray(Vector3(i3.x, float(dr["floor_y"]) + hh, i3.z), Vector3(deep.x, float(dr["floor_y"]) + hh, deep.z))
					if not hk.is_empty():
						inn_blocked += 1
						bad.append("%s (%s): the way in from the inn's door is blocked at %.2f m up, %.2f m past the inside step, at %s" % [dr["id"], String(b.get("model", b.get("type", ""))), hh,
							Vector2(i3.x, i3.z).distance_to(Vector2(hk["position"].x, hk["position"].z)), str(hk["position"])])
						break
				inns += 1
			else:
				bad.append("%s: the doorway is shut" % dr["id"])
	for s: String in bad.slice(0, 6):
		print("       " + s)
	_ok(n > 0 and from_prefab == n, "seed %d: %d homes and inns, %d with the grown prefab's doorway (walk-in); the planner door was up to %.1f m off it" % [seed, n, from_prefab, moved])
	_ok(facing == n, "seed %d: %d of %d doors face their street" % [seed, facing, n])
	_ok(clear == n, "seed %d: %d of %d have a clear way at knee height from the step before the door to the street" % [seed, clear, n])
	_ok(open_way == n, "seed %d: %d of %d doorways are open in the collision (step out to step in at 1 m)" % [seed, open_way, n])
	_ok(inns > 0 and inn_blocked == 0, "seed %d: %d of %d inns have a clear way 0.8 m past the inside step at knee and hip height" % [seed, inns - inn_blocked, inns])
	space.queue_free()
	await process_frame
	# ---- O: open or locked.
	_open_rules(d, seed)
	# ---- W: walk in.
	var walked := 0
	var worst := 0.0
	var slowest := 0
	var shallow := INF
	var said := 0
	for pair: Array in homes_inns:
		var rec2: Dictionary = pair[0]
		var dr2: Dictionary = pair[1]
		var g: Array = grown[String(dr2["id"])]
		var r := await _walk_in(g[0], g[1], dr2)
		if bool(r["ok"]):
			walked += 1
			worst = maxf(worst, float(r["off"]))
			shallow = minf(shallow, float(r["depth"]))
			slowest = maxi(slowest, int(r["frames"]))
		elif said < 6:
			said += 1
			print("       %s (%s, %s): %s; door %s outside %s inside %s" % [dr2["id"], (rec2["id"]), g[0]["type"], r, dr2["door"], dr2["outside"], dr2["inside"]])
	_ok(walked == homes_inns.size(), "seed %d: the player's body walks in through %d of %d doorways and stands on the floor inside, at least %.2f m in (worst %.2f m off the floor line, slowest %d frames)" % [seed, walked, homes_inns.size(), shallow, worst, slowest])
	# ---- C: residents go in by the door.
	_crowd(d, seed)


## The player's body from the step before the door to the step in; {ok, frames, off}.
func _walk_in(part: Dictionary, pf: Dictionary, dr: Dictionary) -> Dictionary:
	var host := Node3D.new()
	root.add_child(host)
	_body(host, part, pf)
	var o3: Vector3 = dr["outside"]
	var gy := float(dr["ground_y"])
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 2, 40)
	cs.shape = box
	ground.add_child(cs)
	host.add_child(ground)
	ground.global_position = Vector3(o3.x, gy - 1.0, o3.z)
	for _i in 2:
		await physics_frame
	var od: Vector3 = dr["out_dir"]
	var a := RigWorld.spawn_actor(host, o3 + Vector3(0, 0.05, 0), atan2(-od.x, -od.z), _mat, _mat)
	a.slot = 0
	a.step_over = true
	var target: Vector3 = dr["inside"]
	var door: Vector3 = dr["door"]
	var res := {"ok": false, "frames": 0, "off": INF, "depth": 0.0}
	var best := INF
	var still := 0
	for f in 420:
		var p := a.global_position
		var to := Vector2(target.x - p.x, target.z - p.z)
		if to.length() < best - 0.01:
			best = to.length()
			still = 0
		else:
			still += 1
		# There, or stopped by something inside (a bench or a stair past the step in): judge where the body stands.
		if to.length() < 0.3 or still > 45:
			a.move_dir = Vector3.ZERO
			for _j in 20:
				await physics_frame
			var q := a.global_position
			var depth := -Vector2(q.x - door.x, q.z - door.z).dot(Vector2(od.x, od.z))
			var off := absf(q.y - float(dr["floor_y"]))
			res = {"ok": a.is_on_floor() and off < 0.15 and depth >= MIN_DEPTH_M, "frames": f, "off": off, "depth": depth, "at": q}
			break
		a.move_dir = Vector3(to.x, 0.0, to.y).normalized()
		await physics_frame
		res["frames"] = f
		res["at"] = a.global_position
	host.queue_free()
	await process_frame
	return res


func _open_rules(d: RegionDesign, seed: int) -> void:
	var night_shut := 0
	var night_key := 0
	var day_homes_open := 0
	var day_homes_shut := 0
	var day_ok := true
	var inns_morning := 0
	var inns_open := 0
	var homes := 0
	var data_moved := 0
	var data_try := 0
	var rules: Dictionary = SettlementPlanner.rules()["doors"]
	var empty := 0               # cloud X roles: houses for sale: shut to a stranger too, and nobody's own
	for rec: Dictionary in d.settlement_recs:
		var cast := SettlementPeople.cast(rec, d.seed_val)
		empty += (cast["vacant"] as Array).size()
		for dr: Dictionary in SettlementDoors.doors_of(d, rec):
			var kind := String(dr["kind"])
			if kind not in ["house", "inn"]:
				continue
			var own := ""
			for r: Dictionary in cast["residents"]:
				if String(r["home"]) == String(dr["id"]):
					own = String(r["id"])
					break
			if not bool(SettlementDoors.open_for(dr, cast, 3)["open"]):
				night_shut += 1
			if own != "" and bool(SettlementDoors.open_for(dr, cast, 3, own)["open"]):
				night_key += 1
			if kind == "inn":
				inns_morning += 1
				if bool(SettlementDoors.open_for(dr, cast, 8)["open"]) and bool(SettlementDoors.open_for(dr, cast, 20)["open"]):
					inns_open += 1
				continue
			homes += 1
			# By day a home is open exactly when one of its household is scheduled home.
			var someone := false
			for r: Dictionary in cast["residents"]:
				if String(r["home"]) == String(dr["id"]) and SettlementDoors.place_at(r, 14) == ["home", String(dr["id"])]:
					someone = true
			var o10 := bool(SettlementDoors.open_for(dr, cast, 14)["open"])
			day_ok = day_ok and o10 == someone
			if o10:
				day_homes_open += 1
			else:
				day_homes_shut += 1
			# The data: a later night opens a home at 22 when one of its household is home then.
			var home22 := false
			for r: Dictionary in cast["residents"]:
				if String(r["home"]) == String(dr["id"]) and SettlementDoors.place_at(r, 22) == ["home", String(dr["id"])]:
					home22 = true
			if home22:
				data_try += 1
				var was := bool(SettlementDoors.open_for(dr, cast, 22)["open"])
				rules["night_from"] = 23
				var now := bool(SettlementDoors.open_for(dr, cast, 22)["open"])
				rules["night_from"] = 21
				if not was and now:
					data_moved += 1
	var total := homes + inns_morning
	_ok(night_shut == total and night_key == total - empty, "seed %d: at 03:00 all %d homes and inns are locked to a stranger and open to their own (%d, %d; %d for sale)" % [seed, total, night_shut, night_key, empty])
	_ok(inns_open == inns_morning and inns_morning > 0, "seed %d: %d of %d inns open to a stranger at 08:00 and 20:00 (the keeper is in)" % [seed, inns_open, inns_morning])
	_ok(day_ok and day_homes_open > 0, "seed %d: at 14:00 a home is open exactly when one of its household is in: %d open, %d shut (nobody home)" % [seed, day_homes_open, day_homes_shut])
	_ok(data_try > 0 and data_moved == data_try, "seed %d: the data moves the hours: night_from 23 opens %d of %d homes at 22:00 whose household is in" % [seed, data_moved, data_try])


func _crowd(d: RegionDesign, seed: int) -> void:
	var w := FakeWorld.new()
	var reg := FakeRegion.new()
	reg.design = d
	w.region = reg
	root.add_child(w)
	var v := Viewer.new()
	w.add_child(v)
	w.players = [v]
	var rec: Dictionary = d.settlement_recs[0]
	v.position = Vector3((rec["pos"] as Vector2).x, float(rec["ground_y"]) + 1.7, (rec["pos"] as Vector2).y)
	var dir := AiDirector.new()
	root.add_child(dir)
	dir.setup(null, w, {"world_seed": seed, "visuals": false, "threaded_rigs": false, "fixed_minute": 10.0 * 60.0,
		"ai_residents": false, "ai_traffic": false, "ai_wildlife": false, "ai_yard": false})
	dir.tick(0.05)
	var sc: SettlementCrowd = dir.settlements
	var tw: SettlementCrowd.Town = sc.live_towns()[0] if sc != null and not sc.live_towns().is_empty() else null
	_ok(tw != null, "seed %d: the first settlement's people are live" % seed)
	if tw == null:
		return
	var spots := 0
	var at_door := 0
	var routes := 0
	var via_step := 0
	for a: SettlementCrowd.Agent in tw.agents:
		for i in a.spots.size():
			var s: Dictionary = a.spots[i]
			if not bool(s["indoors"]):
				continue
			var bid := String(s["anchor"]).substr(2)
			var dr: Dictionary = tw.doors.get(bid, {})
			spots += 1
			var t3: Vector3 = dr.get("threshold", Vector3.INF)
			if (s["pt"] as Vector2).distance_to(Vector2(t3.x, t3.z)) < 0.01:
				at_door += 1
			var prev := posmod(i - 1, a.spots.size())
			if prev == i or String(a.spots[prev]["anchor"]) == String(s["anchor"]):
				continue
			var rt: Dictionary = sc._route(a, prev, i, false)
			var pts: PackedVector2Array = rt["pts"]
			routes += 1
			var o3: Vector3 = dr["outside"]
			if pts.size() >= 2 and pts[pts.size() - 2].distance_to(Vector2(o3.x, o3.z)) < 0.05:
				via_step += 1
	_ok(spots > 0 and at_door == spots, "seed %d: %d of %d home and inn spots are the door's threshold (not the planner's door in the yard)" % [seed, at_door, spots])
	_ok(routes > 0 and via_step == routes, "seed %d: %d of %d walks home or to the inn pass the step before the door last" % [seed, via_step, routes])
	var night := sc.roster_at(3.0 * 60.0)
	_ok(night.filter(func(r: Dictionary) -> bool: return r["phase"] != "indoors").is_empty(), "seed %d: at 03:00 all %d are indoors" % [seed, night.size()])
	dir.teardown()
	dir.get_parent().remove_child(dir)
	dir.free()
	w.get_parent().remove_child(w)
	w.free()


func _region_off() -> void:
	print("-- region off")
	SettlementDoors.clear_cache()
	_ok(SettlementDoors.doors_of(null, {"id": "x", "buildings": []}).is_empty() and SettlementDoors.find(null, "x").is_empty(), "region off: no doors")
	var w := FakeWorld.new()
	root.add_child(w)
	var dir := AiDirector.new()
	root.add_child(dir)
	dir.setup(null, w, {"world_seed": 1, "visuals": false, "ai_residents": false, "ai_traffic": false, "ai_wildlife": false, "ai_yard": false})
	_ok(dir.settlements == null, "region off: no settlement crowd")
	dir.teardown()
	dir.get_parent().remove_child(dir)
	dir.free()
	w.get_parent().remove_child(w)
	w.free()
