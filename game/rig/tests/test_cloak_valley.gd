extends "res://rig/tests/tools/probe_cloak_lab.gd"
## Measuring only, in the living valley by keys: cloak, arming sword and heater, as he starts; what jerks the hem, what goes through it.
var lv: LivingValley
var _high := -INF
var _hem_top := 0.0
var quick := true
var _exact: Array = []
var _cells := 0.0
var _met := 0
var _edge := 0.0
var flat := false


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s == "old":
			VoxelRig.cloak_by_ankle = true
			VoxelRig.cloak_jerks = true
			VoxelRig.cloak_flies = true
		if s == "short":
			FigureBody.CLOAK_BELOW = 0.0
		quick = quick or s == "quick"
		flat = flat or s == "flat"
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("cloak_valley")
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	while not lv._ready_done:
		await process_frame
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
	var a := lv.player_actor
	var g := lv.valley_gear.gear
	for base: String in ["clo.cloak", "wpn.blade.arming", "shd.heater"]:
		var it := GearMaker.make(g.ledger.data, base, GearMaker.context(lv.session, 0, "middling", 700))
		print("  ", base, " ", str(g.equip(int(g.ledger.add_item(0, it).get("item_id", 0)))).left(80))
	for i in 1800:
		await process_frame
		if a.rig._full and a.rig._job == null and a.rig._sway.has(VoxelRig.CLOAK_LOW):
			break
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space
	var out := a.global_position
	for i in 160:             # open, level ground
		var p := out + Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * (90.0 + i * 0.8)
		p.y = lv.world.ground_y_at(p.x, p.z)
		var bad := 0.0
		for k in 12:
			for far: float in [6.0, 20.0, 35.0]:
				var q := p + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 12.0) * far
				bad = maxf(bad, absf(lv.world.ground_y_at(q.x, q.z) - p.y) / far)
		if bad < 0.12:
			lv.world.teleport_player(a, p + Vector3.UP * 0.1)
			print("  he stands at %s, grade %.2f" % [p, bad])
			break
	lv.player_ctrl.set_view(&"tp")
	if quick:
		for go: Array in [["walks", [&"move_forward"], 300, 0.0], ["walks, turning", [&"move_forward"], 300, 1.6], ["runs", [&"move_forward", &"sprint"], 240, 0.0], ["back", [&"move_back"], 240, 0.0], ["left", [&"move_left"], 240, 0.0], ["right", [&"move_right"], 240, 0.0]]:
			if flat and not String(go[0]) in ["walks", "runs"]:
				continue
			for again in (1 if flat else 2):
				await _look_at(a, "stands", [], 60, 0.0)
				await _look_at(a, go[0], go[1], go[2], go[3])
		flat = true
		for go: Array in [["walks", [&"move_forward"]], ["runs", [&"move_forward", &"sprint"]]]:
			await _look_at(a, "stands", [], 60, 0.0)
			await _look_at(a, go[0], go[1], 240, 0.0)
		a.rig._skeleton = RID()
		print("CLOAK MEASURED")
		quit(1)
		return
	await _look_at(a, "stands", [], 120, 0.0)
	await _look_at(a, "walks", [&"move_forward"], 300, 0.0)
	await _look_at(a, "walks, turning", [&"move_forward"], 300, 1.6)
	await _look_at(a, "runs", [&"move_forward", &"sprint"], 240, 0.0)
	await _look_at(a, "runs, turning", [&"move_forward", &"sprint"], 300, 1.6)
	await _look_at(a, "back", [&"move_back"], 150, 0.0)
	await _look_at(a, "right", [&"move_right"], 150, 0.0)
	await _look_at(a, "left", [&"move_left"], 150, 0.0)
	await _look_at(a, "blows", [], 500, 0.0, 60)
	await _look_at(a, "walks and strikes", [&"move_forward"], 300, 0.0, 60)
	await _look_at(a, "guard, walking", [&"block", &"move_forward"], 200, 0.0)
	await _look_at(a, "after it, walks", [&"move_forward"], 300, 0.0)
	await _look_at(a, "walks, turns about", [&"move_forward"], 300, 0.0, 0, 60)
	await _look_at(a, "runs, turns about", [&"move_forward", &"sprint"], 300, 0.0, 0, 60)
	lv.set_live_weather("storm")
	lv.session.weather_sim.wind_speed_dkts = 350
	lv.session.weather_sim._recompute_wind_vector()
	await _look_at(a, "gale: stands", [], 200, 0.0)
	await _look_at(a, "gale: walks", [&"move_forward"], 240, 0.0)
	await _look_at(a, "gale: walks round", [&"move_forward"], 300, 1.6)
	await _look_at(a, "gale: runs round", [&"move_forward", &"sprint"], 300, 1.6)
	lv.set_live_weather("clear")
	lv.session.weather_sim.wind_speed_dkts = 0
	lv.session.weather_sim._recompute_wind_vector()
	var f := Vector3(-sin(lv.player_ctrl.cam_yaw), 0.0, -cos(lv.player_ctrl.cam_yaw))
	var here := a.global_position
	var stairs := StaticBody3D.new()
	for k in 24:                      # twelve steps up, twelve down
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		var high := 0.25 * (k + 1 if k < 12 else 24 - k)
		b.size = Vector3(4.0, high + 2.0, 0.4)
		cs.shape = b
		cs.position = Vector3(0.0, high * 0.5 - 1.0, -2.0 - 0.4 * k)
		stairs.add_child(cs)
	lv.add_child(stairs)
	stairs.global_transform = Transform3D(Basis.looking_at(f), Vector3(here.x, lv.world.ground_y_at(here.x, here.z), here.z))
	await _look_at(a, "stairs, walking", [&"move_forward"], 420, 0.0)
	lv.world.teleport_player(a, here + Vector3.UP * 0.1)
	await _look_at(a, "stairs, running", [&"move_forward", &"sprint"], 200, 0.0)
	print("  highest on the stairs %.1f" % (_high - here.y))
	stairs.queue_free()
	var m := ValleyMounts.of(lv)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	var hb := m.body(0)
	var vs := lv.find_child(ValleySaddle.NODE_NAME, true, false) as ValleySaddle
	vs.owned[0] = ["war_saddle"]
	vs.fit(0, "war_saddle")
	hb.place(a.global_position + Vector3(1.5, 0.1, 0.0), lv.player_ctrl.cam_yaw)
	for i in 20:
		await physics_frame
	print("  mount ", m.mount(0))
	await _look_at(a, "getting on", [], 80, 0.0)
	print("    highest %.0f mm" % (_hem_top * 1000.0))
	for i in 70:
		await physics_frame
	if a.is_riding():
		await _look_at(a, "sits the horse", [], 120, 0.0)
		await _look_at(a, "rides, turning", [&"move_forward"], 300, 0.8)
		await _look_at(a, "gallops, turning", [&"move_forward", &"sprint"], 400, 0.8)
		await _look_at(a, "strikes riding", [&"move_forward"], 300, 0.0, 60)
	for i in 200:
		await physics_frame
	print("  down ", m.dismount(0) if m.has_method(&"dismount") else null)
	await _look_at(a, "getting off", [], 70, 0.0)
	print("    highest %.0f mm" % (_hem_top * 1000.0))
	a.rig._skeleton = RID()
	print("CLOAK MEASURED")
	quit()


func _look_at(a: RigActor, what: String, keys: Array, frames: int, turn: float, blow := 0, about := 0) -> void:
	var was := NAN
	var was_corners: Array = []
	var most := 0.0
	var over := 0
	var thr := [0.0, 0, 0]
	var told := 0
	var worst := []
	var fast := 0.0
	for k: StringName in keys:
		Input.action_press(k)
	for f in frames:
		lv.player_ctrl.cam_yaw += turn / 60.0
		if about > 0 and f % about == about - 1:
			lv.player_ctrl.cam_yaw += PI
		_high = maxf(_high, a.global_position.y)
		a.vitals.reset()
		if blow > 0 and f % blow == 0:
			Input.action_press(&"attack")
		elif blow > 0 and f % blow == (4 if (f / blow) % 2 == 0 else 40):
			Input.action_release(&"attack")
		await physics_frame
		await process_frame
		var hem := a.rig._cloak_off.x
		fast = maxf(fast, a.velocity.length())
		_hem_top = maxf(_hem_top, hem) if f > 0 else hem
		var c := _hung(a.rig)
		if not is_nan(was) and was >= 0.0 and hem >= 0.0:
			var j := absf(hem - was)
			most = maxf(most, j)
			if j > HEM_FRAME:
				over += 1
				if told < 5:
					told += 1
					print("    %s, frame %d: %.0f -> %.0f mm (wanted %.0f), %.1f m/s, stowed %s, %s, blow %.2f, twist %.2f; without what hangs %.0f\n      before %s\n      now    %s" % [what, f, was * 1000, hem * 1000, a.rig._cloak_want.x * 1000,
						a.velocity.length(), a.rig.stowed, ActionFSM.State.keys()[a.fsm.state], a.rig._blow, _twist(a.rig), _bare(a.rig) * 1000, _near(was_corners), _near(c)])
		was = hem
		was_corners = c
		if f % (3 if quick else 6) == 0:
			var t := through(a.rig)
			if quick:
				if _exact.is_empty():
					_exact = cloth_and_boots(a.rig)
				var e := _faces(a.rig)
				_cells = maxf(_cells, e[3])
				t = [e[0], e[1], 11]
				_met += int(e[2])
				_edge = maxf(_edge, e[4])
			thr[1] += 1
			thr[2] += int(t[0] > 1.0)
			if quick and t[0] > 1.0:
				var fl := a.rig.drawn_bone(1).affine_inverse() * a.rig.drawn_bone(int(t[2]) if int(t[2]) in [11, 14] else 11)
				print("      %s f%d: %.1f cm at %s bone %d; hem %.0f wanted %.0f mm, carried %.0f of %.0f; ankle %s, cloth ends %.1f" % [what, f, t[0], t[1], t[2], hem * 1000, a.rig._cloak_want.x * 1000, a.rig._cloak_off.y * 1000, a.rig._cloak_want.y * 1000, (fl.origin * 16.0).snapped(Vector3.ONE * 0.1), (a.rig._sway[VoxelRig.CLOAK_LOW]["tip"] as Vector3).y * 16.0])
			if t[0] > thr[0]:
				thr[0] = t[0]
				worst = [f, t[1], t[2], hem * 1000]
	if quick:
		print("  [FAIL] EXACT %s%s: %.1f cm past its outer face; %.1f by the old count, those %.1f cm below that face at most; %d corners met cloth" % ["(planted, the cloth hangs flat) " if flat else "", what, thr[0], _cells, _edge, _met])
		_edge = 0.0
		_cells = 0.0
		_met = 0
	for k: StringName in keys:
		Input.action_release(k)
	Input.action_release(&"attack")
	print("%-20s %.1f m/s at most, eye %.1f: hem %.0f mm in a frame at most, %d of %d over 45; through it %.1f cm, in %d of %d looks; worst (frame, place, bone, hem) %s" % [what, fast, a.rig._eye_m, most * 1000, over, frames, thr[0], thr[2], thr[1], worst])


func _twist(rig: VoxelRig) -> float:
	var f := rig.drawn_bone(0).basis.orthonormalized().inverse() * rig.drawn_bone(1).basis.z
	return atan2(f.x, f.z)


static func _near(c: Array) -> Array:
	return c.filter(func(v: Vector3) -> bool: return absf(v.x) < 7.0 and v.z < 2.0)


## What it would stand off with nothing at his belt.
func _bare(rig: VoxelRig) -> float:
	var kept: Array = []
	for h: StringName in VoxelRig.HUNG:
		var on := rig.sockets.get(h) as Node3D
		if on != null:
			for it: Node in on.get_children():
				kept.append([on, it])
				on.remove_child(it)
	var want := rig._cloak_want
	var off := rig._cloak_off
	var now := rig._cloak_now
	rig._cloak_hangs(0.0)
	var out := rig._cloak_want.x
	for k: Array in kept:
		(k[0] as Node).add_child(k[1])
	rig._cloak_want = want
	rig._cloak_off = off
	rig._cloak_now = now
	return out


## [past the outer face (cm), where, corners met, by the count of boots_through, how far the outer face's edge is above such a corner at most (cm)]
func _faces(rig: VoxelRig) -> Array:
	var inv := rig.drawn_bone(1).affine_inverse()
	var xf: Array[Transform3D] = []
	for i in FigureOps.bone_count():
		xf.append(inv * rig.drawn_bone(i))
	xf[VoxelRig.CLOAK_LOW] = (rig._sway[VoxelRig.CLOAK_LOW]["x"] as Transform3D) if flat else inv * rig._cloak_now
	var at := PackedVector3Array()
	for c: Array in _exact[0]:
		at.append(_skinned(c, xf))
	var faces := PackedVector3Array()
	for i: int in _exact[1]:
		faces.append(at[i])
	var cloth := TriangleMesh.new()
	cloth.create_from_faces(faces)
	var out := [0.0, Vector3.ZERO, 0, 0.0, 0.0]
	for c: Array in _exact[2]:
		var p := _skinned(c, xf)
		if p.z > 0.0:
			continue
		if not cloth.intersect_ray(p, Vector3.FORWARD).is_empty():
			out[2] += 1
			continue
		var before := cloth.intersect_ray(p, Vector3.BACK)
		if before.is_empty() or (before["position"] as Vector3).z > 0.0:
			continue
		out[2] += 1
		var deep := ((before["position"] as Vector3).z - p.z) * 100.0
		out[3] = maxf(out[3], deep)
		if absf((before["normal"] as Vector3).z) > 0.5:
			if deep > float(out[0]):
				out[0] = deep
				out[1] = (p * 16.0).snapped(Vector3.ONE * 0.1)
			continue
		var up := 99.0
		for k in 40:                      # up from here to where the outer face begins
			var h := cloth.intersect_ray(Vector3(p.x, p.y + k * 0.0025, -2.0), Vector3.BACK)
			if not h.is_empty() and absf((h["normal"] as Vector3).z) > 0.5:
				up = k * 0.25
				break
		out[4] = maxf(out[4], up)
	return out
