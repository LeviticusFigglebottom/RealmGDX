extends "res://rig/tests/test_gear_on_back.gd"
## The same between two ticks (TickSmooth): where the picture has what hangs on him against where it has his trunk, at 144 frames a
## second and with frames of every length, on foot and in the saddle, while he puts it away, is dressed anew, is set down elsewhere
## and changes view. Nothing of this is seen without a renderer, unless TickSmooth is switched on.
##   GT1  in no frame is a thing drawn further than OFF from where its place on the drawn trunk or hips is
## Run: godot --headless --fixed-fps 144 --path game --script res://rig/tests/test_gear_between_ticks.gd

const OFF := 0.02
var _worst := {}


func _drawn_off(a: RigActor, where: String) -> void:
	var b: TickSmooth.Body = TickSmooth._me._bodies.get(a.get_instance_id()) if TickSmooth._me != null else null
	if b == null:
		return
	TickSmooth._me._put(b)
	var rig := a.rig
	var move := TickSmooth._step(b) * a.global_transform.affine_inverse()
	var listed := {}
	for e: Array in b.list:
		if is_instance_valid(e[0]):
			listed[(e[0] as Node).get_instance_id()] = int(e[1])
	for place: StringName in PLACES:
		var at := rig.sockets.get(place) as Node3D
		if at == null:
			continue
		var i := rig._bone_list.find(at.get_parent())
		var bone := rig._bone_list[i]
		var skel: Transform3D = rig._put.get(i, rig._fb.call(&"last_set", i) if rig._fb != null else Transform3D.IDENTITY)
		var skin := (move if listed.has(rig.skins[0].get_instance_id()) else Transform3D.IDENTITY) * rig.skins[0].global_transform * skel
		for m: MeshInstance3D in at.find_children("*", "MeshInstance3D", true, false):
			var has := bone.global_transform.affine_inverse() * m.global_transform
			var x := m.global_transform
			if listed.has(m.get_instance_id()):
				var on: int = listed[m.get_instance_id()]
				if on >= 0:
					x = rig.global_transform * rig.drawn_bone(on) * rig._bone_list[on].global_transform.affine_inverse() * x
				x = move * x
			var off := (skin * has).origin.distance_to(x.origin)
			var k := "%s, %s" % [where, place]
			if off > float((_worst.get(k, [0.0]) as Array)[0]):
				_worst[k] = [off, "%s%s" % [m.get_parent().name, "" if listed.has(m.get_instance_id()) else ", not in the list"]]


func _frames(a: RigActor, n: int, where: String, each := Callable()) -> void:
	for f in n:
		if each.is_valid():
			each.call(f)
		await process_frame
		_drawn_off(a, where)


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	TickSmooth.on = true
	_floor = StaticBody3D.new()
	var fs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2000.0, 1.0, 2000.0)
	fs.shape = box
	fs.position.y = -0.5
	_floor.add_child(fs)
	root.add_child(_floor)
	var a := Sheet.dressed(root, MAN.merged({shield = "heater_shield", back = "bastard_longsword"}, true))
	TickSmooth.ask(a)
	var cam := Camera3D.new()
	a.add_child(cam)
	cam.position = Vector3(0, 1.4, -3)
	cam.make_current()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:
		await process_frame
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space
	a.standalone = true
	a.rests_arms = true
	a.anim.ready = false
	await _frames(a, 500, "puts it away")
	var go := func(f: int) -> void: a.command(&"move", {"dir": Vector3(sin(f * 0.01), 0, cos(f * 0.01)), "sprint": f > 200})
	await _frames(a, 500, "runs", go)
	await _frames(a, 300, "is dressed anew as he runs", func(f: int) -> void:
		go.call(f)
		if f == 40:
			var kit := {"pieces": {}}
			WornLook._lay(kit, GearCatalog.doc().get("body", {}))
			WornLook._lay(kit, (GearCatalog.doc().get("gear_look", {}) as Dictionary).get("arm.cloak", {}))
			WornLook.dress(a.rig, kit))
	await _frames(a, 200, "his arms change", func(f: int) -> void:
		go.call(f)
		if f == 50:
			ArmsWorn.hang(a.rig, [GearHolds.make("great_dane_axe")], a.weapon))
	await _frames(a, 200, "is set down elsewhere", func(f: int) -> void:
		go.call(f)
		if f == 50:
			a.global_position += Vector3(300, 0, 200)
			TickSmooth.reset(a)
		if f == 120:
			a.global_position += Vector3(-300, 0, 200))
	await _frames(a, 200, "seen through his own eyes and back", func(f: int) -> void:
		go.call(f)
		if f in [30, 100]:
			a.rig.set_part_layers(PlayerController.FP_HIDE_PARTS, PlayerController.FP_HIDE_LAYER if f == 30 else 1))
	a.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
	_horse = HorseBody.new()
	root.add_child(_horse)
	_horse.setup("bramble", HorseTerrain.new(), false)
	_horse.place(a.global_position + Vector3(1.2, 0, 0), 0.0)
	var hips := (a.rig.bones[&"hips"] as Node3D).global_position
	a.carrier = _horse
	_horse.rider = a
	_horse.mode = &"ridden"
	_horse._place_rider()
	a.begin_mount_clip(&"mount", hips)
	await _frames(a, 400, "gets on")
	await _frames(a, 1400, "rides", func(f: int) -> void: a.command(&"move", {"dir": Vector3(sin(f * 0.002), 0, cos(f * 0.002)), "sprint": f > 500}))
	for k: String in _worst:
		var w: Array = _worst[k]
		_ok("GT1", float(w[0]) <= OFF, "%s: %.1f cm off (%s)" % [k, float(w[0]) * 100.0, w[1]])
	_ok("GT0", _worst.size() > 8, "%d places and doings looked at" % _worst.size())
	print("GEAR BETWEEN TICKS: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad > 0 else 0)
