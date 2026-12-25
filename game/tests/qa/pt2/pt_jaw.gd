extends SceneTree
## QA, the lead's question of 07:40 ET: which rule keeps a wolf's blow off a rider? The jaw's own segment in every frame of
## its spring against the nearest hurtbox of the hero: on foot and in the saddle, 25 s each. seed 11.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func round_of(label: String, ride: bool) -> void:
	var m := ValleyMounts.of(p.v)
	var a := p.v.player_actor
	var ce: ValleyCombatEncounters = p.v.combat_encounters
	var w0: Dictionary = ce._wolves[0]
	await p.teleport(Vector3((w0["pos"] as Vector3).x + 6.0, 0, (w0["pos"] as Vector3).z - 2.0))
	if ride:
		m.body(0).place(a.global_position + Vector3(1.5, 0, 0), 0.0)
		await p.idle(1.0)
		await p.key("E")
		await p.idle(1.5)
	a.vitals.hp = 100.0
	a.hp = 100.0
	var hits := [0]
	var cb := func(_i: Dictionary) -> void: hits[0] += 1
	a.hit_taken.connect(cb)
	var boxes := a._hurt_areas()
	var low := INF
	var low_name := ""
	for hb: Hurtbox in boxes:
		if hb.global_position.y - a.global_position.y < low:
			low = hb.global_position.y - a.global_position.y
			low_name = str(hb.get_parent().name)
	var g := float(p.v.world.landscape.ground_y_at(a.global_position.x, a.global_position.z))
	var springs := {}
	var touched := {}
	var blocked := {}
	var by := {}
	var best := INF
	var jaw_lo := INF
	var jaw_hi := -INF
	var at_best := ""
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 25000 and not a.is_down():
		await physics_frame
		for w: Dictionary in ce._wolves:
			if String(w["state"]) != "active":
				continue
			var st: Variant = w.get("striker")
			if st == null:
				continue
			var key := "%s%d" % [w["id"], st.fsm.swing_id]
			springs[key] = true
			var seg: Array = st.jaw(w["pos"], float(w["yaw"]))
			var cc := HitSweeper.contact(a._hurt_areas(), seg[0], seg[1], seg[0], seg[1], st.JAW_RADIUS)
			if not cc.is_empty():
				touched[key] = true
				var space := p.v.get_world_3d().direct_space_state
				if HitSweeper.world_blocks(space, (w["pos"] as Vector3) + Vector3(0, 0.6, 0), cc.point):
					blocked[key] = true
					var q := PhysicsRayQueryParameters3D.create((w["pos"] as Vector3) + Vector3(0, 0.6, 0), cc.point)
					var r := space.intersect_ray(q)
					if r.has("collider"):
						by[str((r["collider"] as Node).get_path()).right(70)] = true
			for q: Vector3 in seg:
				jaw_lo = minf(jaw_lo, q.y - g)
				jaw_hi = maxf(jaw_hi, q.y - g)
			for hb: Hurtbox in a._hurt_areas():
				var d := float(RigActor._seg_hb_dist(seg, hb)[0])
				if d < best:
					best = d
					at_best = "%s, box %.2f m and jaw %.2f m over the ground" % [hb.get_parent().name, hb.global_position.y - g, (seg[1] as Vector3).y - g]
	a.hit_taken.disconnect(cb)
	print("[jaw] %s: his feet %.2f m over the ground, his lowest box '%s' %.2f m over it; springs %d, of them the jaw touched a box of his in %d, and something solid stood between in %d %s, blows on him %d; the jaw travels %.2f to %.2f m over the ground; nearest it came to any box %.2f m (%s); hp %.0f" % [label, a.global_position.y - g, low_name, low + a.global_position.y - g, springs.size(), touched.size(), blocked.size(), str(by.keys()), hits[0], jaw_lo, jaw_hi, best, at_best, a.hp])
	for _w in 60:
		if not a.is_down():
			break
		await p.idle(0.5)


func _run() -> void:
	p = PT.new(self, "jaw")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await p.idle(1.0)
	await round_of("in the saddle", true)
	if m.is_mounted(0):
		m.dismount(0, true)
		await p.idle(1.0)
	await round_of("on foot", false)
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(500)])
	quit(0)
