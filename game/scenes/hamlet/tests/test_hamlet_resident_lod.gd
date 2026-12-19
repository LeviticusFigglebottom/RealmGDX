extends SceneTree
## Lane scenes: the hamlet's resident simulation tiers keep a physics tick cheap (headless, about a minute).
##   godot --headless --path game --script res://scenes/hamlet/tests/test_hamlet_resident_lod.gd
## The hamlet ran at 4-5 FPS: each of its ~50 residents ran a full RigActor physics tick (move_and_slide over the
## trimesh collision, ~0.6 ms), ~27 ms a tick, and the engine's catch-up steps spiralled. Now only the nearest
## HamletShadowCasters.SIM_CAP within SIM_RADIUS of a player run it; the rest walk their schedule kinematically.
## Gates are counts and ratios, never raw milliseconds, so a loaded machine does not flake them:
## - count: residents on the full tick <= SIM_CAP, and the LOD pass agrees with the residents' own flags;
## - ratio: one tick of every resident, in units of one player tick, is at most RATIO_MAX, and at most half of the
##   same measure with every resident forced back to the full tick (the negative control, measured in this run);
## - alive: residents whose schedule walks them over 3 s have moved, and far ones are still posed;
## - talk: a resident held by HamletTalk is on the full tick whatever its distance.
## - work: no work site (a barn, a stall, a yard) takes more than HamletSchedule.WORK_SITE_CAP residents, and at least
##   five sites are used (before: every working adult at the nearest of three barns, 15, 18 and 7 in rows);
## - dress: residents are of the scene's people (the culture the session and the talk use) and wear at least six
##   different tunic-and-overgarment pairs, none on more than a quarter of them.

const RATIO_MAX := 16.0
const SAMPLES := 24

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(tag: String, cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, msg])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, msg])
		print("  [FAIL][%s] %s" % [tag, msg])


func _casters(h: Node) -> Node:
	for n: Node in h.find_children("HamletShadowCasters", "", true, false):
		return n
	return null


## Median over SAMPLES of (sum of every resident's tick) / (the player's tick), each a direct call.
func _ratio(npcs: Array, player: Node) -> float:
	var rs: Array[float] = []
	for k in SAMPLES:
		var t0 := Time.get_ticks_usec()
		player.call(&"tick", 1.0 / 60.0)
		var tp := maxi(1, Time.get_ticks_usec() - t0)
		t0 = Time.get_ticks_usec()
		for n: Node in npcs:
			n.call(&"tick", 1.0 / 60.0)
		var tn := Time.get_ticks_usec() - t0
		rs.append(float(tn) / float(tp))
		await physics_frame
	rs.sort()
	return rs[rs.size() / 2]


func _run() -> void:
	print("== test_hamlet_resident_lod ==")
	var h: Node = load("res://scenes/hamlet/hamlet_demo.tscn").instantiate()
	root.add_child(h)
	# The hamlet stamps and peoples itself before the pass runs: wait on that (a cap, not a clock), then settle.
	var t_wait := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_wait < 90000:
		var nv: Variant = h.get("npc_actors")
		if nv is Array and not (nv as Array).is_empty() and h.get("player_actor") != null and _casters(h) != null:
			break
		await process_frame
	for i in 90:
		await process_frame
	var npcs: Array = h.get("npc_actors")
	var player: Node3D = h.get("player_actor")
	var lod: Node = _casters(h)
	_ok("setup", npcs.size() >= 30 and player != null and lod != null, "%d residents, a player and the LOD pass" % npcs.size())
	if lod == null or npcs.is_empty():
		_finish(h)
		return
	var cap := int(lod.get_script().get_script_constant_map().get("SIM_CAP", 0))
	var n_full := 0
	var n_far_posed := 0
	for n: Node in npcs:
		if bool(n.get(&"full_sim")):
			n_full += 1
		if float(n.get(&"pose_every")) > 0.0:
			n_far_posed += 1
	_ok("count", n_full <= cap and n_full == int(lod.get(&"full_sim")),
		"%d of %d residents on the full physics tick (cap %d; the pass says %d)" % [n_full, npcs.size(), cap, int(lod.get(&"full_sim"))])
	_ok("tiers", n_far_posed > 0, "%d residents stepped at a reduced rate" % n_far_posed)

	# work: spread over sites, no site over the cap.
	var sched: Dictionary = h.get("schedule_info")
	var site_n := {}
	for pl: Dictionary in sched.get("schedules", []):
		var lab := String(pl.get("work_label", ""))
		if lab.begins_with("barn_") or lab.begins_with("stall_") or lab.begins_with("farm_") or lab.begins_with("craft_"):
			site_n[lab] = int(site_n.get(lab, 0)) + 1
	var worst := 0
	for k: String in site_n:
		worst = maxi(worst, int(site_n[k]))
	_ok("work_spread", worst <= HamletSchedule.WORK_SITE_CAP and site_n.size() >= 5,
		"%d work sites in use, the busiest has %d (cap %d): %s" % [site_n.size(), worst, HamletSchedule.WORK_SITE_CAP, str(site_n)])

	# keep_out (round ten): no stand (home, work, gathering, seat) inside the forge's, the hearth's or another prop's
	# keep-out circle; planted fault: a gathering stand put on the forge is caught by the check and moved by keep_clear.
	var zones: Array = h.call(&"keep_out_zones")
	var in_fire := func() -> Array:
		var bad: Array = []
		for pl: Dictionary in sched.get("schedules", []):
			for k: String in ["home_pos", "work_pos", "market_pos"]:
				if pl.get(k) is Vector3 and HamletSchedule.in_zone(pl[k] as Vector3, zones) >= 0:
					bad.append("%s.%s" % [String(pl.get("name", "")), k])
			if bool(pl.get("market_sitting", false)) and pl.get("market_seat_pos") is Vector3 \
					and HamletSchedule.in_zone(pl.market_seat_pos as Vector3, zones) >= 0:
				bad.append("%s.seat" % String(pl.get("name", "")))
		return bad
	var forge: Dictionary = {}
	for z: Dictionary in zones:
		if String(z.id) == "hamlet_blacksmith_anvil":
			forge = z
	var bad0: Array = in_fire.call()
	_ok("keep_out", zones.size() >= 4 and not forge.is_empty() and bad0.is_empty(),
		"%d keep-out zones (forge %s); stands inside one: %s (moved at load: %d)" % [zones.size(), str(not forge.is_empty()), str(bad0), int(h.get(&"stands_moved_clear"))])
	if not forge.is_empty():
		var victim: Dictionary = (sched.get("schedules", []) as Array)[3]
		var was: Vector3 = victim.market_pos
		var fc: Vector2 = forge.centre
		victim["market_pos"] = Vector3(fc.x + 6.0, was.y, fc.y)
		var caught: Array = in_fire.call()
		var n_moved := HamletSchedule.keep_clear(sched, zones, (h.get("nav_info") as Dictionary).nav)
		var after: Array = in_fire.call()
		var legs: Array = victim.get("legs", [])
		var joined: bool = legs.size() >= 3 and (legs[1].raw_points as PackedVector3Array)[-1] == victim.market_pos \
			and (legs[2].raw_points as PackedVector3Array)[0] == victim.market_pos
		_ok("keep_out_planted", caught.size() == 1 and n_moved == 1 and after.is_empty() and joined,
			"a gathering stand planted 0.4 m from the forge: caught %s, keep_clear moved %d, after %s, its legs still join (%s)" % [str(caught), n_moved, str(after), str(joined)])

	# gather_spread (round ten): the evening gathering is spread: at most GATHER_CELL_CAP per 4 m cell, and some of it
	# at doorsteps or the hall, not all on the green. Planted: a cell already holding the cap counts as full.
	var cells := {}
	var areas := {}
	var n_door := 0
	for pl: Dictionary in sched.get("schedules", []):
		var mp: Vector3 = pl.market_pos
		var key := "%d,%d" % [floori(mp.x / HamletSchedule.GATHER_CELL), floori(mp.z / HamletSchedule.GATHER_CELL)]
		cells[key] = int(cells.get(key, 0)) + 1
		var akey := "%d,%d" % [floori(mp.x / HamletSchedule.GATHER_AREA), floori(mp.z / HamletSchedule.GATHER_AREA)]
		areas[akey] = int(areas.get(akey, 0)) + 1
		if String(pl.get("market_label", "")) in ["doorstep", "hall"]:
			n_door += 1
	var crowd := 0
	for k: String in cells:
		crowd = maxi(crowd, int(cells[k]))
	var crowd8 := 0
	for k: String in areas:
		crowd8 = maxi(crowd8, int(areas[k]))
	# planted: eight stands spread over four cells of one 8 m area (two each: no cell full) fill the area.
	var eight: Array = []
	for i in 8:
		eight.append(Vector3(10 + (i % 2) * 64 + i, 50, 10 + ((i / 2) % 2) * 64))
	var four: Array = [Vector3(1, 50, 1), Vector3(20, 50, 5), Vector3(40, 50, 60), Vector3(63, 50, 63)]
	_ok("gather_spread", crowd <= HamletSchedule.GATHER_CELL_CAP and crowd8 <= HamletSchedule.GATHER_AREA_CAP and n_door >= 3 and cells.size() >= 8
		and HamletSchedule.gather_full(Vector3(100, 50, 100), eight) and not HamletSchedule.gather_full(Vector3(100, 50, 100), eight.slice(0, 7))
		and HamletSchedule.gather_cell_count(Vector3(30, 50, 30), four) == 4 and HamletSchedule.gather_cell_count(Vector3(70, 50, 30), four) == 0,
		"evening stands over %d cells, the fullest holds %d (cap %d); the fullest 8 m area %d (cap %d); %d at doorsteps or the hall" % [cells.size(), crowd, HamletSchedule.GATHER_CELL_CAP, crowd8, HamletSchedule.GATHER_AREA_CAP, n_door])

	# homeward (round twelve): the walk home at dusk fans out round the green's rim instead of one road across it.
	# Measure: the most homeward legs passing through one 4 m cell of the green's middle (HOMEWARD_CORE; the first 4 m
	# from one's own spot not counted), against the same day
	# planned with homeward_spread off (the negative control, planned here).
	var gcv: Vector3i = (h.get("hamlet") as Dictionary).anchors.green_centre
	var busiest := func(si: Dictionary) -> Array:
		var cell_legs := {}
		var n_legs := 0
		for pl: Dictionary in si.get("schedules", []):
			var legs: Array = pl.get("legs", [])
			if legs.size() < 3:
				continue
			n_legs += 1
			var seen := {}
			var lp: PackedVector3Array = legs[2].points
			for q: Vector3 in lp:
				# (through traffic: the first 4 m from one's own spot on the green is leaving it, not crossing it)
				if Vector2(q.x - gcv.x, q.z - gcv.z).length() < HamletSchedule.HOMEWARD_CORE and q.distance_to(lp[0]) > 64.0:
					seen["%d,%d" % [floori(q.x / 64.0), floori(q.z / 64.0)]] = true
			for k: String in seen:
				cell_legs[k] = int(cell_legs.get(k, 0)) + 1
		var top := 0
		for k: String in cell_legs:
			top = maxi(top, int(cell_legs[k]))
		return [top, n_legs]
	var now_b: Array = busiest.call(sched)
	var off_sched := HamletSchedule.plan_day(h.get("hamlet"), h.get("residents_info"), h.get("nav_info"), 4, {"homeward_spread": false})
	var off_b: Array = busiest.call(off_sched)
	_ok("homeward_spread", int(now_b[0]) * 2 <= int(off_b[0]) and int(sched.get("stuck", 0)) == 0,
		"homeward legs passing through the busiest 4 m cell of the green's middle: %d of %d (without the spread: %d of %d)" % [now_b[0], now_b[1], off_b[0], off_b[1]])

	# dress: the scene's people, varied clothes.
	var ri: Dictionary = h.get("residents_info")
	var want := StringName(String(h.get("active_culture_id")))
	var pairs := {}
	var n_res := 0
	var n_people := 0
	for r: Dictionary in ri.get("residents", []):
		if String(r.get("resident_id", "")).begins_with("notable_"):
			continue
		n_res += 1
		if StringName(String(r.culture)) == CultureDress.resolve_id(want):
			n_people += 1
		var lk: NpcLook = r.look
		var k := "%s/%s" % [String(lk.slots.get(&"tunic", "")), String(lk.slots.get(&"over", ""))]
		pairs[k] = int(pairs.get(k, 0)) + 1
	var top := 0
	for k: String in pairs:
		top = maxi(top, int(pairs[k]))
	_ok("dress_people", n_res > 0 and n_people == n_res, "%d of %d household residents are %s" % [n_people, n_res, want])
	_ok("dress_varied", pairs.size() >= 6 and top * 4 <= n_res,
		"%d tunic/overgarment pairs over %d residents, the commonest on %d" % [pairs.size(), n_res, top])

	# alive: who the schedule walks during the next 3 s moves; far residents' bones still change.
	var p0: Array = []
	var walking: Array = []
	var far_pose0: Dictionary = {}
	for n: Node3D in npcs:
		p0.append(n.global_position)
		var plan: Dictionary = n.get(&"schedule_plan")
		var t := float(n.get(&"day_t"))
		var rate := float(n.get(&"day_rate"))
		var a := HamletSchedule.sample_at(plan, t)
		var b := HamletSchedule.sample_at(plan, t + rate * 3.0)
		walking.append(bool(a.moving) and bool(b.moving) and (a.pos as Vector3).distance_to(b.pos as Vector3) > 8.0)
		if float(n.get(&"pose_every")) > 0.0 and bool(a.moving):
			var rig: VoxelRig = n.get(&"rig")
			far_pose0[n] = (rig.bones[&"upper_leg_r"] as Node3D).transform if rig.bones.has(&"upper_leg_r") else Transform3D()
	for i in 180:
		await physics_frame
	var n_walk := 0
	var n_moved := 0
	for i in npcs.size():
		if walking[i]:
			n_walk += 1
			if (npcs[i] as Node3D).global_position.distance_to(p0[i]) > 0.3:
				n_moved += 1
	_ok("alive_walk", n_walk == 0 or n_moved >= n_walk - 1, "%d of %d residents the schedule walks moved" % [n_moved, n_walk])
	var n_far := 0
	var n_far_changed := 0
	for n: Node in far_pose0:
		n_far += 1
		var rig: VoxelRig = n.get(&"rig")
		if not (rig.bones[&"upper_leg_r"] as Node3D).transform.is_equal_approx(far_pose0[n]):
			n_far_changed += 1
	_ok("alive_pose", n_far == 0 or n_far_changed >= n_far - 1, "%d of %d far walking residents re-posed" % [n_far_changed, n_far])

	# ratio, then the negative control: everyone forced back to the full tick.
	var r_lod := await _ratio(npcs, player)
	lod.process_mode = Node.PROCESS_MODE_DISABLED
	for n: Node in npcs:
		n.set(&"full_sim", true)
		n.set(&"pose_every", 0.0)
	var r_all := await _ratio(npcs, player)
	lod.process_mode = Node.PROCESS_MODE_INHERIT
	lod.call(&"refresh")
	_ok("ratio", r_lod <= RATIO_MAX, "every resident's tick = %.1f player ticks (max %.0f)" % [r_lod, RATIO_MAX])
	_ok("ratio_vs_all", r_lod * 2.0 <= r_all, "tiers %.1f vs everyone on the full tick %.1f player ticks" % [r_lod, r_all])

	# talk: a far resident held by a talker runs the full tick.
	var far_n: Node = null
	var best := 0.0
	for n: Node3D in npcs:
		var d := n.global_position.distance_to(player.global_position)
		if d > best:
			best = d
			far_n = n
	(far_n.get(&"external_hold") as Dictionary)["talk:0"] = true
	lod.call(&"refresh")
	_ok("talk_full", bool(far_n.get(&"full_sim")), "a resident held for talk %.0f m away runs the full tick" % best)
	(far_n.get(&"external_hold") as Dictionary).erase("talk:0")
	lod.call(&"refresh")
	_ok("talk_release", not bool(far_n.get(&"full_sim")), "and goes back to the kinematic tier when released")

	# hurtboxes: past 15 m one body capsule (zone torso) instead of the bones' eleven; inside, the full set.
	lod.call(&"refresh")
	await physics_frame
	await physics_frame
	var far_r: Node3D = null
	var near_r: Node3D = null
	for n: Node3D in npcs:
		var d := n.global_position.distance_to(player.global_position)
		if d > 18.0 and far_r == null and not bool(n.get(&"full_sim")):
			far_r = n
		if d < 13.0 and near_r == null:
			near_r = n
	var live := func(r: Node3D) -> Array:          # [bone boxes enabled, capsule enabled]
		var bones := 0
		var capsule := 0
		for hb: Node in r.find_children("Hurt_*", "", true, false):
			if hb is Hurtbox and hb.get_child_count() > 0 and not (hb.get_child(0) as CollisionShape3D).disabled:
				if hb.name == &"Hurt_body_far":
					capsule += 1
				else:
					bones += 1
		return [bones, capsule]
	var lf: Array = live.call(far_r) if far_r != null else [-1, -1]
	var ln: Array = live.call(near_r) if near_r != null else [-1, -1]
	_ok("hurt_far", far_r != null and int(lf[0]) == 0 and int(lf[1]) == 1, "a resident past 15 m: %d bone boxes, %d body capsule" % [int(lf[0]), int(lf[1])])
	_ok("hurt_near", near_r != null and int(ln[0]) >= 5 and int(ln[1]) == 0, "a resident inside 15 m: %d bone boxes, %d body capsule" % [int(ln[0]), int(ln[1])])
	var hit_zone := ""
	if far_r != null:
		var chest := far_r.global_position + Vector3(0, 1.1, 0)
		var from := chest + (player.global_position - far_r.global_position).normalized() * 2.0
		var q := PhysicsRayQueryParameters3D.create(from, chest - (from - chest), HitSweeper.HURT_LAYER)
		q.collide_with_areas = true
		q.collide_with_bodies = false
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.has("collider") and hit.collider is Hurtbox and (hit.collider as Hurtbox).actor == far_r:
			hit_zone = String((hit.collider as Hurtbox).zone)
	_ok("hurt_far_hit", hit_zone == "torso", "a shot at the far resident's chest hits its capsule (zone %s)" % hit_zone)
	# unseen: past 25 m, one no player looks toward is stepped once a second; one in view keeps its band's rate.
	var unseen_every := float(lod.get_script().get_script_constant_map().get("UNSEEN_EVERY_S", 1.0))
	var look: Vector3 = lod.call(&"_look_of", player)
	var n_unseen := 0
	var n_wrong := 0
	for n: Node3D in npcs:
		if bool(n.get(&"full_sim")) or n.global_position.distance_to(player.global_position) <= 26.0:
			continue
		var seen: bool = lod.get_script().call(&"_seen", n.global_position, [player.global_position] as Array[Vector3], [look] as Array[Vector3])
		var slow := is_equal_approx(float(n.get(&"pose_every")), unseen_every)
		if not seen:
			n_unseen += 1
		if slow == seen:
			n_wrong += 1
	_ok("unseen_slow", n_wrong == 0, "past 25 m: %d unseen residents stepped once a second, %d on the wrong rate" % [n_unseen, n_wrong])
	_finish(h)


func _finish(h: Node) -> void:
	if h.has_method(&"prepare_for_teardown"):
		h.call(&"prepare_for_teardown")
	h.queue_free()
	await process_frame
	await process_frame
	print("test_hamlet_resident_lod: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
