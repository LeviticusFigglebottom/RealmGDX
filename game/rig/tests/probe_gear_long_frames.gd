extends "res://rig/tests/test_gear_on_back.gd"
## What hangs on him at the moment of drawing (after every _process and what TickSmooth puts then), with frames as long as a busy PC makes
## them: how far a shield, a sword and a dagger are drawn from their place on his drawn trunk or hips, on foot and at a gallop, after a
## single long frame, and after his body was drawn anew. Real time: NOT with --fixed-fps. Numbers, no verdict (FAIL lines, or they do not come back).
## Run: godot --headless --path game --script res://rig/tests/probe_gear_long_frames.gd


class Last extends Node:
	var does: Callable

	func _process(_dt: float) -> void:
		does.call()


var _a: RigActor
var _label := ""
var _wait_ms := 0
var _t_frame := 0
var _got := {}                      # label, place -> [most, sum, n, behind at the most, what]


func _at_drawing() -> void:
	var b: TickSmooth.Body = TickSmooth._me._bodies.get(_a.get_instance_id()) if TickSmooth._me != null else null
	if b != null and _label != "" and not _a.rig.skins.is_empty():
		TickSmooth._me._put(b)                 # (what frame_pre_draw does next; headless there is none)
		var rig := _a.rig
		var move := TickSmooth._step(b) * _a.global_transform.affine_inverse()
		var listed := {}
		for e: Array in b.list:
			if is_instance_valid(e[0]):
				listed[(e[0] as Node).get_instance_id()] = int(e[1])
		var skin_there := listed.has(rig.skins[0].get_instance_id())
		var fwd := Vector3(sin(_a.face_yaw), 0.0, cos(_a.face_yaw))
		for place: StringName in PLACES:
			var at := rig.sockets.get(place) as Node3D
			if at == null or not is_instance_valid(at):
				continue
			var bone := at.get_parent() as Node3D
			var i := rig._bone_list.find(bone)
			var skel: Transform3D = rig._put.get(i, rig._fb.call(&"last_set", i) if rig._fb != null else Transform3D.IDENTITY)
			var skin := (move if skin_there else Transform3D.IDENTITY) * rig.skins[0].global_transform * skel
			for m: MeshInstance3D in at.find_children("*", "MeshInstance3D", true, false):
				if m.mesh == null:
					continue
				var mid := m.mesh.get_aabb().get_center()
				var x := m.global_transform
				var there := listed.has(m.get_instance_id())
				if there:
					var on: int = listed[m.get_instance_id()]
					if on >= 0:
						x = rig.global_transform * rig.drawn_bone(on) * rig._bone_list[on].global_transform.affine_inverse() * x
					x = move * x
				var gap := x * mid - skin * (bone.global_transform.affine_inverse() * m.global_transform) * mid
				var w: Array = _got.get_or_add("%s, %s" % [_label, place], [0.0, 0.0, 0, 0.0, ""])
				w[1] += gap.length()
				w[2] += 1
				if gap.length() > w[0]:
					w[0] = gap.length()
					w[3] = -gap.dot(fwd)
					w[4] = "%s%s, %.1f m/s" % ["" if there else "it is not in the list ", "" if skin_there else "his body is not in the list", (_a.carrier.speed if _a.carrier is HorseBody else _a.velocity.length())]
	if _wait_ms > 0:
		var left := _wait_ms * 1000 - (Time.get_ticks_usec() - _t_frame)
		if left > 0:
			OS.delay_usec(left)
	_t_frame = Time.get_ticks_usec()


func _for(secs: float, label: String, ms: int) -> void:
	_label = label
	_wait_ms = ms
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		_steer()
		await process_frame
	_label = ""


var _sprint := false
func _steer() -> void:
	var f := Time.get_ticks_msec() * 0.0004
	_a.command(&"move", {"dir": Vector3(sin(f), 0, cos(f)), "sprint": _sprint})


func _all(how: String) -> void:
	for ms: int in [7, 16, 33, 60, 100]:
		await _for(2.5, "%s, frames of %d ms" % [how, ms], ms)
	for hitch: int in [300, 1000]:
		await _for(1.0, "", 16)
		_wait_ms = hitch
		_steer()
		await process_frame
		_wait_ms = 16
		await _for(0.5, "%s, after a frame of %d ms" % [how, hitch], 16)
	for ms: int in [16, 60, 100]:
		for i in 3:
			_label = ""
			_a.rig.set_part_layers(PlayerController.FP_HIDE_PARTS, PlayerController.FP_HIDE_LAYER)
			await _for(0.6, "%s, hidden for his own eyes, frames of %d ms" % [how, ms], ms)
			_a.rig.set_part_layers(PlayerController.FP_HIDE_PARTS, 1)
			await _for(0.6, "%s, shown again, frames of %d ms" % [how, ms], ms)


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	TickSmooth.on = true
	_floor = StaticBody3D.new()
	var fs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4000.0, 1.0, 4000.0)
	fs.shape = box
	fs.position.y = -0.5
	_floor.add_child(fs)
	root.add_child(_floor)
	_a = Sheet.dressed(root, MAN.merged({shield = "heater_shield"}, true))
	ArmsWorn.hang(_a.rig, [GearHolds.make("rondel_dagger")], _a.weapon)
	TickSmooth.ask(_a)
	var cam := Camera3D.new()
	_a.add_child(cam)
	cam.position = Vector3(0, 1.4, -3)
	cam.make_current()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not _a.rig._full:
		await process_frame
	if not _a.rig._skeleton.is_valid():
		_a.rig._skeleton = root.get_world_3d().space
	var last := Last.new()
	last.process_priority = 1000000
	last.does = _at_drawing
	root.add_child(last)
	_a.standalone = true
	_a.rests_arms = true
	_a.anim.ready = false
	await _for(9.0, "", 16)                     # puts it away
	await _all("runs")
	_sprint = true
	await _all("sprints")
	_a.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
	_horse = HorseBody.new()
	root.add_child(_horse)
	_horse.setup("bramble", HorseTerrain.new(), false)
	_horse.place(_a.global_position + Vector3(1.2, 0, 0), 0.0)
	var hips := (_a.rig.bones[&"hips"] as Node3D).global_position
	_a.carrier = _horse
	_horse.rider = _a
	_horse.mode = &"ridden"
	_horse._place_rider()
	_a.begin_mount_clip(&"mount", hips)
	_sprint = false
	await _for(6.0, "gets on and rides off", 16)
	await _all("canters")
	_sprint = true
	await _for(4.0, "", 16)
	await _all("gallops")
	for k: String in _got:
		var w: Array = _got[k]
		if w[0] > 0.02:
			print("  [FAIL] LONG %s :: at most %.1f cm (%.1f behind), mean %.1f of %d; %s" % [k, w[0] * 100.0, w[3] * 100.0, w[1] / maxf(w[2], 1) * 100.0, w[2], w[4]])
	print("  [FAIL] LONG looked at %d doings and places, the others within 2 cm" % _got.size())
	quit(1)
