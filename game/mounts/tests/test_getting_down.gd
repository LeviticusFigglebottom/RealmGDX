extends "res://mounts/tests/test_getting_on.gd"
## Getting off the horse in the real valley, with the interact key:
##   FEET    off either way he got on: one foot stands in the iron until the other is on the floor, and his hips do not jump
##   STILL   a step and a look aside asked for on the way: he stays by her as he is until both feet are down, and then he walks
##   ELSE    both her sides walled up: he comes down before or behind her, by the plain clip, and stands free
##   CLOTH   the bodies a cloak lies on are under him as he sits, and go with her
##   PLANT   a foot that is not in the iron is seen
## Exit code = failures. Run: godot --headless --path game --script res://mounts/tests/test_getting_down.gd


func _sits() -> void:
	await _place_him(1.2, -0.1)
	vm.mount(lv.local_slot, "bramble")
	await _ticks(130)
	_mark()


func _foot_up(sfx: String) -> float:
	var p := (a.rig.bones[StringName("foot" + sfx)] as Node3D).global_position
	return p.y - vm._floor_at(p, spot.y) - a.anim.ankle_rest


func _off_iron(sd: String) -> float:
	var p := (a.rig.bones[StringName("foot_" + sd)] as Node3D).global_position
	var tread := hb.rig.global_transform * hb.rig.point("stirrup_" + sd)
	return p.distance_to(tread)


func _wall(x: float) -> StaticBody3D:
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, 2.4, 2.0)
	cs.shape = box
	wall.add_child(cs)
	lv.add_child(wall)
	wall.global_position = spot + Vector3(x, 1.0, 0.0)
	return wall


func _run() -> void:
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.enable_autosave = false
	root.add_child(lv)
	await _ticks_plain(20)
	vm = ValleyMounts.of(lv)
	a = lv.player_actor
	var slot := lv.local_slot
	vm.grant_horse(slot, "bramble", "bought")
	vm.saddle_horse(slot)
	hb = vm.body(slot, "bramble")
	_ok("SPOT", "there is an open place by the stable", _find_spot(), str(spot))
	for what: String in ["he stands still", "a step is asked for"]:
		await _sits()
		if what == "he stands still":
			var seat := hb.seat_world()
			var under := INF                     # (her back is a saddle's thickness, 2.6 voxels, under where he sits)
			var most := 0.0
			for c: Dictionary in hb.cloth_bodies():
				var q := Geometry3D.get_closest_point_to_segment(seat, c.a as Vector3, c.b as Vector3)
				under = minf(under, q.distance_to(seat) - float(c.r))
				most = maxf(most, maxf((c.a as Vector3).distance_to(hb.global_position), (c.b as Vector3).distance_to(hb.global_position)))
			_ok("CLOTH", "three bodies lie under him and behind him", hb.cloth_bodies().size() == 3 and under < 0.18 and under > -0.35 and most < 1.9, "%d, %.2f m from his seat, %.2f m from her feet at most" % [hb.cloth_bodies().size(), under, most])
		vm.dismount(slot)
		if what != "he stands still":
			lv.player_ctrl.cam_yaw = -PI * 0.5           # away from her: she has her head to +z, he is at +x
			Input.action_press(&"move_forward")
		var looked := a.rotation.y
		var turned := 0.0
		var by_iron := a.anim.getting_down != null
		var near := "l" if by_iron and a.anim.getting_down.near > 0.0 else "r"
		var far := "_r" if near == "l" else "_l"
		var held := _off_iron(near)               # his ankle over the tread, as he stands in it
		var stood := a.global_position
		var lands := -1
		var leaves := -1
		var went := 0.0
		for i in 80:
			await _ticks(1)
			if a.anim.down_u() > GettingOn.LANDED:
				went = maxf(went, a.global_position.distance_to(stood))
				turned = maxf(turned, absf(angle_difference(looked, a.rotation.y)))
			if lands < 0 and _foot_up(far) < 0.03:
				lands = i
			if leaves < 0 and absf(_off_iron(near) - held) > 0.09:
				leaves = i
		Input.action_release(&"move_forward")
		_ok("FEET", "%s: the far foot is on the floor before the near one leaves the iron" % what, by_iron and lands > 10 and leaves > lands and _free_again(), "the far one lands at tick %d, the near one leaves at %d" % [lands, leaves])
		if what == "he stands still":
			_ok("FEET", "his hips do not jump", _most < 0.09, "longest step %.3f m" % _most)
			_ok("PLANT", "a foot beside the iron is seen", absf(_off_iron(near) - held) > 0.09, "%.2f m" % absf(_off_iron(near) - held))
		else:
			_ok("STILL", "he stays by her until both feet are down, and then he walks", went < 0.03 and turned < 0.02 and a.global_position.distance_to(stood) > 0.3, "%.3f m and %.3f rad before, %.2f m after" % [went, turned, a.global_position.distance_to(stood)])
	await _sits()
	var walls: Array[StaticBody3D] = [_wall(1.35), _wall(-1.35)]
	await _ticks(3)
	var r := vm.dismount(slot)
	var plain := a.anim.getting_down == null and a.anim.mount_active()
	await _ticks(90)
	_ok("ELSE", "no room beside her: he comes down where there is, and stands free", bool(r["ok"]) and plain and _free_again() and absf(a.global_position.x - spot.x) < 0.9 and absf(a.global_position.y - vm._floor_at(a.global_position, spot.y)) < 0.12,
		"%s, plain %s, at %s" % [r["error"], plain, a.global_position - spot])
	for w in walls:
		w.free()
	lv.prepare_for_teardown()
	lv.queue_free()
	await _ticks_plain(4)
	print("GETTING DOWN: %d checks, %d failed" % [_n, _bad])
	quit(_bad)
