extends SceneTree
## combat-anim round two: the rider on Bramble (RigAnimator ride layer, HorseBody ride inputs).
##   RIDER     astride is riding, not sitting: `sitting` stays empty and the sit command is ignored in the saddle
##   SEAT      at a halt the hips are on the saddle's seat
##   CLEAR     at every gait, through a whole stride, no point of the rider's legs is inside her voxels
##   STIRRUP   the feet are at the stirrup irons (both sides)
##   REINS     both fists are before the rider's belly, over the pommel, and give with her head at the canter
##   POST      at the trot the rider rises out of the saddle on one beat and sits on the next
##   GALLOP    the forward seat: the trunk folded forward, the seat off the saddle
##   LEAN      in a bend at the canter the rider leans into it
##   MOUNT     getting on starts where the hips stood beside her, never jumps, and ends on the seat
##   DISMOUNT  getting off starts in the saddle, never jumps, and ends standing
##   WHISTLE   the call: the left hand comes to the mouth, the `whistle` beat is emitted
## Exit code = failures. Run: godot --headless --path game --script res://mounts/tests/test_ride_pose.gd

const DT := 1.0 / 60.0
const S := 1.0 / 16.0

var _passed := 0
var _failed := 0
var _beats: Array = []
var _solid := {}           # horse frame name -> {Vector3i: true}
var _iron := {}            # horse frame name -> [Vector3 left iron, Vector3 right iron] (horse local, m)


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


## The horse's voxels in her own frame (whole voxels from the model origin) and the stirrup irons' centres.
func _frame_voxels(frame: String) -> Dictionary:
	if _solid.has(frame):
		return _solid[frame]
	var m := AiVoxelModels.model("horse_" + frame)
	var o: Array = m.get("origin", [0, 0, 0])
	var mats: Array = m.get("materials", [])
	var iron := -1
	for i in mats.size():
		if String((mats[i] as Dictionary).get("name", "")) == "iron":
			iron = i
	if iron < 0:
		printerr("no iron material in ", mats.map(func(x: Variant) -> String: return String((x as Dictionary).get("name", "?"))))
	var set := {}
	var irons: Array[Vector3] = []
	for v: Array in (m.get("voxels", []) as Array):
		var k := Vector3i(int(v[0]) - int(o[0]), int(v[1]) - int(o[1]), int(v[2]) - int(o[2]))
		if int(v[3]) == iron:
			irons.append(Vector3(k) + Vector3(0.5, 0.5, 0.5))
		else:
			set[k] = true                  # the feet belong in the irons: the irons are not "inside her"
	# The stirrup irons: the iron voxels low on her flanks (the bit is high and forward), grouped by side.
	var sides := {-1: [], 1: []}
	var seat_y := float((m.get("markers", {}) as Dictionary).get("saddle", [0, 28, 0])[1])
	for p: Vector3 in irons:
		if p.y < seat_y - 2.0 and p.z < 8.0 and absf(p.x) > 1.0:
			(sides[1 if p.x > 0.0 else -1] as Array).append(p)
	var out_irons: Array[Vector3] = []
	for sd: int in [1, -1]:
		var arr: Array = sides[sd]
		var c := Vector3.ZERO
		for p: Vector3 in arr:
			c += p
		out_irons.append(c / maxf(1.0, float(arr.size())) * S)
	_solid[frame] = set
	_iron[frame] = out_irons
	return set


## Points on the rider's legs (hips to toes), world space: the bone line and a ring round it a voxel out.
func _leg_points(a: RigActor) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for sd: String in ["_r", "_l"]:
		var hip := (a.rig.bones[StringName("upper_leg" + sd)] as Node3D).global_position
		var knee := (a.rig.bones[StringName("lower_leg" + sd)] as Node3D).global_position
		var foot_n := a.rig.bones[StringName("foot" + sd)] as Node3D
		var ankle := foot_n.global_position
		var toe := foot_n.global_transform * (Vector3(0.0, -1.5, 1.5) * S)
		for seg: Array in [[hip, knee], [knee, ankle], [ankle, toe]]:
			for i in 5:
				out.append((seg[0] as Vector3).lerp(seg[1], (float(i) + 0.5) / 5.0))
	return out


## How many leg points are inside her (in the voxel she has there).
func _inside(a: RigActor, hb: HorseBody) -> int:
	var set := _frame_voxels(hb.frame())
	var inv := hb.global_transform.affine_inverse()
	var n := 0
	var idx := 0
	for p: Vector3 in _leg_points(a):
		var l := inv * p / S
		if set.has(Vector3i(floori(l.x), floori(l.y), floori(l.z))):
			n += 1
			if OS.has_environment("RIDE_TRACE"):
				print("   inside: point %d at %s frame %s phase %.2f gait %s" % [idx, l, hb.frame(), a.anim.ride_phase, a.anim.ride_gait])
		idx += 1
	return n


func _ride(a: RigActor, hb: HorseBody, secs: float, dir: Vector3, sprint := false, collect := false, each := Callable()) -> void:
	a.command(&"move", {"dir": dir, "sprint": sprint})
	a.command(&"crouch", {"on": collect})
	for i in int(round(secs / DT)):
		a.tick(DT)
		hb.tick(DT)
		if each.is_valid():
			each.call()
		if i % 6 == 0:
			await process_frame


func _hips(a: RigActor) -> Vector3:
	return (a.rig.bones[&"hips"] as Node3D).global_position


func _run() -> void:
	print("== combat-anim: the rider ==")
	AudioServer.set_bus_mute(0, true)
	var stage := Node3D.new()
	root.add_child(stage)
	var floor := StaticBody3D.new()
	var fs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400.0, 1.0, 400.0)
	fs.shape = box
	fs.position = Vector3(0.0, -0.5, 0.0)
	floor.add_child(fs)
	stage.add_child(floor)
	var mat := StandardMaterial3D.new()
	var hb := HorseBody.new()
	stage.add_child(hb)
	hb.set_physics_process(false)
	hb.setup("bramble", HorseTerrain.new(), false)
	hb.mode = &"idle"
	hb.place(Vector3.ZERO, PI * 0.5)        # facing +x
	var left := hb.global_basis.x            # her left (the figure frame's +x)
	var a: RigActor = RigWorld.spawn_actor(stage, left * 1.3 + Vector3(0.2, 0.0, 0.0), PI * 0.5, mat, mat, GearLayers.hero_desc(&"soldier"), &"blade")
	a.standalone = false
	a.anim_event.connect(func(kind: StringName, _info: Dictionary) -> void: _beats.append(kind))
	for i in 30:
		a.tick(DT)
	await process_frame

	# ---- MOUNT (what ValleyMounts.mount does, then the clip)
	var stand_hips := _hips(a)
	var hips_before := _hips(a)
	a.command(&"sit", {"pose": &""})
	a.carrier = hb
	hb.rider = a
	hb.mode = &"ridden"
	hb._place_rider()
	a.begin_mount_clip(&"mount", hips_before)
	var prev := hips_before
	var jump := 0.0
	var jerk := 0.0
	var last_step := 0.0
	var first := Vector3.INF
	var peak_y := -INF
	for i in 72:
		a.tick(DT)
		hb.tick(DT)
		var h := _hips(a)
		if first == Vector3.INF:
			first = h
		if OS.has_environment("RIDE_TRACE"):
			print("   mount f%d hips %s actor %s off %s" % [i, h, a.global_position, (a.rig.bones[&"hips"] as Node3D).position])
		jump = maxf(jump, h.distance_to(prev))
		jerk = maxf(jerk, absf(h.distance_to(prev) - last_step))
		last_step = h.distance_to(prev)
		peak_y = maxf(peak_y, h.y)
		prev = h
	var seat := hb.seat_world()
	_ok("MOUNT", "the climb starts where the hips stood beside her", first.distance_to(stand_hips) < 0.06, "%.3f m" % first.distance_to(stand_hips))
	_ok("MOUNT", "the hips never jump: at most 5.4 m/s, and no tick's step differs from the last by 2 cm", jump < 0.09 and jerk < 0.02, "largest step %.3f m, largest change %.3f m" % [jump, jerk])
	_ok("MOUNT", "the hips rise over the seat on the way", peak_y > seat.y + 0.05, "peak %.2f seat %.2f" % [peak_y, seat.y])
	_ok("MOUNT", "mount_start and mount_seated are emitted", _beats.has(&"mount_start") and _beats.has(&"mount_seated"), str(_beats))
	await _ride(a, hb, 0.6, Vector3.ZERO)

	# ---- RIDER / SEAT
	_ok("RIDER", "astride is riding, not sitting", a.is_riding() and a.sitting == &"" and a.anim.ride, "sitting '%s'" % a.sitting)
	a.command(&"sit", {"pose": &"sit_ground"})
	_ok("RIDER", "the sit command is ignored in the saddle", a.sitting == &"")
	seat = hb.seat_world()
	var hp := _hips(a)
	_ok("SEAT", "at a halt the hips sit on the seat (the thighs on the leather)", Vector2(hp.x - seat.x, hp.z - seat.z).length() < 0.15 and hp.y - seat.y > 0.06 and hp.y - seat.y < 0.18,
		"hips %s seat %s" % [hp, seat])

	# ---- STIRRUP / REINS at the halt
	_frame_voxels(hb.frame())
	var irons: Array = _iron[hb.frame()]
	# Control for CLEAR: a point a hand below the seat is inside her.
	var ctl := hb.global_transform.affine_inverse() * (hb.seat_world() - Vector3(0.0, 0.3, 0.0)) / S
	_ok("CLEAR", "control: a point under the saddle reads as inside her", (_solid[hb.frame()] as Dictionary).has(Vector3i(floori(ctl.x), floori(ctl.y), floori(ctl.z))), str(ctl))
	var fl := hb.global_transform * (irons[0] as Vector3)
	var fr := hb.global_transform * (irons[1] as Vector3)
	# The ball of the foot (a voxel and a half under the ankle, a little forward) in the iron.
	var foot_l := (a.rig.bones[&"foot_l"] as Node3D).global_transform * (Vector3(0.0, -1.5, 0.5) * S)
	var foot_r := (a.rig.bones[&"foot_r"] as Node3D).global_transform * (Vector3(0.0, -1.5, 0.5) * S)
	_ok("STIRRUP", "the left foot is in her left iron", foot_l.distance_to(fl) < 0.1, "%.3f m (foot %s iron %s)" % [foot_l.distance_to(fl), foot_l, fl])
	_ok("STIRRUP", "the right foot is in her right iron", foot_r.distance_to(fr) < 0.1, "%.3f m" % foot_r.distance_to(fr))
	var torso := a.rig.bones[&"torso"] as Node3D
	var tinv := torso.global_transform.affine_inverse()
	var hl := tinv * (a.rig.bones[&"hand_l"] as Node3D).global_position / S
	var hr := tinv * (a.rig.bones[&"hand_r"] as Node3D).global_position / S
	_ok("REINS", "both fists are before the belly (torso frame, voxels)", hl.z > 3.6 and hr.z > 3.6 and hl.y < 4.0 and hr.y < 4.0 and absf(hl.x) < 4.5 and absf(hr.x) < 4.5,
		"l %s r %s" % [hl, hr])

	# ---- CLEAR / POST / GALLOP / walk, trot, canter, gallop over whole strides
	var fwd := hb.forward()
	var st := {"post_hi": -INF, "post_lo": INF, "nod_lo": INF, "nod_hi": -INF, "pitch": 0.0, "gap": 0.0, "roll": 0.0}
	for gait: Array in [["walk", false, true, 2.5], ["trot", false, false, 2.5], ["canter", true, false, 0.9], ["gallop", true, false, 2.5]]:
		var name := String(gait[0])
		await _ride(a, hb, float(gait[3]), fwd, bool(gait[1]), bool(gait[2]))
		var bad := [0, 0]
		var stats := {"gait": hb.gait}
		var each := func() -> void:
			bad[0] += _inside(a, hb)
			bad[1] += 1
			var h := _hips(a)
			var sy := hb.seat_world().y
			if name == "trot":
				st.post_hi = maxf(st.post_hi, h.y - sy)
				st.post_lo = minf(st.post_lo, h.y - sy)
			if name == "canter":
				# The fist along her (seat frame: the rider's own torso moves with the rocking seat).
				var hz := hb.global_transform.affine_inverse() * (a.rig.bones[&"hand_l"] as Node3D).global_position
				st.nod_lo = minf(st.nod_lo, hz.z / S)
				st.nod_hi = maxf(st.nod_hi, hz.z / S)
			if name == "gallop":
				var up := (a.rig.bones[&"torso"] as Node3D).global_basis.y.normalized()
				st.pitch = maxf(st.pitch, rad_to_deg(acos(clampf(up.dot(Vector3.UP), -1.0, 1.0))))
				st.gap = maxf(st.gap, h.y - sy)
		await _ride(a, hb, 1.2 if name != "canter" else 0.25, fwd, bool(gait[1]), bool(gait[2]), each)
		_ok("CLEAR", "%s: no point of the legs inside her" % name, int(bad[0]) == 0,
			"%d of %d samples' points inside (gait %s)" % [bad[0], int(bad[1]) * 30, stats.gait])
	_ok("POST", "at the trot the rider rises and sits", st.post_hi - st.post_lo > 0.1 and st.post_lo < 0.18, "hips over the seat %.3f .. %.3f m" % [st.post_lo, st.post_hi])
	_ok("REINS", "at the canter the fists give with her head", st.nod_hi - st.nod_lo > 1.0, "fist z %.2f .. %.2f vox" % [st.nod_lo, st.nod_hi])
	_ok("GALLOP", "the forward seat: trunk folded forward", st.pitch > 25.0, "%.1f deg" % st.pitch)
	_ok("GALLOP", "the forward seat: off the saddle", st.gap > 0.06, "%.3f m" % st.gap)

	# ---- LEAN: a bend at the canter
	await _ride(a, hb, 0.5, fwd, true, false)
	await _ride(a, hb, 0.6, fwd.rotated(Vector3.UP, 1.2), true, false, func() -> void:
		var inv := hb.global_transform.affine_inverse()
		var lean := (inv * (a.rig.bones[&"head"] as Node3D).global_position).x - (inv * _hips(a)).x
		if OS.has_environment("RIDE_TRACE"):
			print("   lean %.3f turn %.2f torso %s" % [lean, a.anim.ride_turn, (a.rig.bones[&"torso"] as Node3D).rotation_degrees])
		st.roll = maxf(st.roll, lean))
	_ok("LEAN", "turning left at speed the rider leans left (head over the hips toward her left)", st.roll > 0.04, "%.3f m (yaw rate %.2f)" % [st.roll, hb.yaw_rate])

	# ---- DISMOUNT (halt, then what ValleyMounts.dismount does)
	await _ride(a, hb, 6.0, Vector3.ZERO)
	var in_saddle := _hips(a)
	var spot := hb.global_position + hb.global_basis.x * 1.2
	a.carrier = null
	hb.rider = null
	hb.mode = &"idle"
	a.global_position = spot
	a.face_yaw = hb.heading
	a.begin_mount_clip(&"dismount", in_saddle)
	prev = in_saddle
	jump = 0.0
	jerk = 0.0
	last_step = 0.0
	first = Vector3.INF
	for i in 60:
		a.tick(DT)
		var h := _hips(a)
		if first == Vector3.INF:
			first = h
		else:
			jerk = maxf(jerk, absf(h.distance_to(prev) - last_step))
		jump = maxf(jump, h.distance_to(prev))
		last_step = h.distance_to(prev)
		prev = h
	await _ride(a, hb, 0.5, Vector3.ZERO)
	var stand := a.global_position
	var hs := _hips(a)
	_ok("DISMOUNT", "the descent starts in the saddle", first.distance_to(in_saddle) < 0.06, "%.3f m" % first.distance_to(in_saddle))
	_ok("DISMOUNT", "the hips never jump: at most 5.4 m/s, no step changes by 2 cm", jump < 0.09 and jerk < 0.02, "largest step %.3f m, largest change %.3f m" % [jump, jerk])
	_ok("DISMOUNT", "it ends standing beside her", absf((hs - stand).y - (stand_hips.y - 0.0)) < 0.08 and not a.anim.mount_active() and a.anim.sit_w < 0.05,
		"hips %.2f m over the feet (standing %.2f)" % [(hs - stand).y, stand_hips.y])
	_ok("DISMOUNT", "dismount_start and dismount_land are emitted", _beats.has(&"dismount_start") and _beats.has(&"dismount_land"))

	# ---- WHISTLE
	_beats.clear()
	a.play_gesture(&"whistle")
	var near := INF
	for i in 60:
		a.tick(DT)
		var head := a.rig.bones[&"head"] as Node3D
		var mouth := head.global_transform * (Vector3(0.0, 2.5, 4.5) * S)
		var hand := a.rig.bones[&"hand_l"] as Node3D
		var fist := hand.global_transform * (Vector3(0.0, -1.5, 0.0) * S)
		near = minf(near, fist.distance_to(mouth))
	_ok("WHISTLE", "the left hand comes to the mouth", near < 0.12, "closest %.3f m" % near)
	_ok("WHISTLE", "the whistle beat is emitted", _beats.has(&"whistle"))

	a.queue_free()
	hb.queue_free()
	stage.queue_free()
	await process_frame
	await process_frame
	_ok("ORPHANS", "no orphan nodes", int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0,
		"orphans=%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
