extends "res://mounts/tests/test_horse_bitten.gd"
## Wolves at a rider, to be looked at: how she stands with them round her, the spring and the bite from her side and from the
## game's own two views, the throw, and how she bolts. The pack's own fight, nothing posed.
##   godot --path game --script res://tools/visual_audit/horse_bite_film.gd -- out=C:/dir      (needs a window)

var out := OS.get_user_data_dir()
var cam: Camera3D
var _n := 0


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	root.size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute(out)
	OS.set_environment("REALM_REGION", "1")
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("horse_film_tmp")
	lv.valley_seed = 11
	lv.autosave_root = tmp.path_join("saves")
	lv.prefs_dir = tmp.path_join("prefs")
	lv.enable_autosave = false
	root.add_child(lv)
	await _ticks(20)
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	a = lv.player_actor
	ce = lv.combat_encounters
	vm = ValleyMounts.of(lv)
	vm.grant_horse(0, "bramble", "earned")
	vm.saddle_horse(0)
	hb = vm.body(0)
	cam = Camera3D.new()
	cam.fov = 50.0
	root.add_child(cam)
	await _ticks(10)
	lv.world.teleport_player(a, (ce._wolves[0]["pos"] as Vector3) + Vector3(6.0, 1.0, -2.0))
	for i in 1500:
		await process_frame
		if lv.world.region.ground_live(a.global_position.x, a.global_position.z) and lv.world.overworld.field_nodes.settled():
			break
	print("HORSE FILM leap clip: ", (CreatureLibrary.spec_of("wolf")["clips"] as Dictionary).has("leap"))
	for view: String in ["side", "tp", "fp"]:
		await _fight(view)
	print("HORSE FILM done")
	quit()


func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, nm], 0.9)


func _lens(view: String, at: Vector3) -> void:
	if view != "side":
		var pc := lv.player_ctrl
		var to := at - a.global_position
		var look := atan2(to.x, to.z)
		if view == "fp" and thrown_n == 0:                      # her neck and ears stay in the picture
			look = hb.heading + clampf(angle_difference(hb.heading, look), -0.7, 0.7)
		pc.cam_yaw = lerp_angle(pc.cam_yaw, look + PI, 0.15)
		pc.cam_pitch = lerpf(pc.cam_pitch, -0.35 if view == "fp" else -0.2, 0.15)
		return
	# from the side the wolf comes from, a little before them, looking at the two
	var mid := (hb.global_position + at) * 0.5 + Vector3.UP * 1.0
	var line := (at - hb.global_position) * Vector3(1, 0, 1)
	var off := line.normalized().cross(Vector3.UP) if line.length() > 0.1 else hb.forward()
	var p := mid + off * 4.6 + Vector3.UP * 0.5
	p.y = maxf(p.y, lv.world.ground_y_at(p.x, p.z) + 1.0)
	cam.global_position = p
	cam.look_at(mid)


func _fight(view: String) -> void:
	await _meet(true)
	thrown_n = 0
	if not vm.thrown.is_connected(_was_thrown):
		vm.thrown.connect(_was_thrown)
		vm.horse_bitten.connect(func(_s: int, _h: String, _l: float) -> void: _n += 1)
	_n = 0
	if view != "side":
		lv.player_ctrl.set_view(StringName(view))
	cam.current = view == "side"
	if view != "side":
		cam.clear_current(true)
	var springs := 0
	var seen := {}
	for i in 2400:
		await physics_frame
		var w := _springing()
		_lens(view, (w["pos"] as Vector3) if not w.is_empty() else hb.global_position + hb.forward() * 3.0)
		if i == 40:
			await _shot("%s_0_round_her" % view)
		if not w.is_empty() and String(w["state"]) == "active" and springs < 2:
			var u := float(w["state_t"]) / maxf(0.05, float(w["active_sec"]))
			var k := "%d_%d" % [springs, int(u * 5.0)]
			if not seen.has(k):
				seen[k] = true
				await _shot("%s_1_spring%d_%02d_bites%d" % [view, springs + 1, int(u * 100.0), _n])
				var rel := (w["pos"] as Vector3) - hb.global_position
				print("HORSE FILM %s spring %d %.2f: the wolf %.2f m before her middle, %.2f m beside; the view %.0f degrees off her line" % [view, springs + 1, u, rel.dot(hb.forward()), absf(rel.dot(Vector3(hb.forward().z, 0.0, -hb.forward().x))), rad_to_deg(angle_difference(hb.heading, lv.player_ctrl.cam_yaw + PI))])
		elif not seen.is_empty() and w.is_empty():
			springs += 1 if seen.keys().any(func(q: String) -> bool: return q.begins_with("%d_" % springs)) else 0
		if thrown_n > 0:
			break
		if springs >= 2 and hb.wounds.share() > 0.35 and i > 600:
			hb.wounds.hp = HorseWounds.most() * 0.33                    # (the rest of the fight is the same again)
	for i in 150:
		if i in [0, 8, 18, 32, 60, 100, 149]:
			await _shot("%s_2_thrown_%03d" % [view, i])
		_lens(view, hb.global_position)
		await physics_frame
	print("HORSE FILM %s: %d bites, thrown %d, \"%s\"; %s" % [view, _n, thrown_n, vm.last_toast, hb.refusals])


var thrown_n := 0
func _was_thrown(_s: int, _h: String) -> void:
	thrown_n += 1


func _springing() -> Dictionary:
	for w: Dictionary in ce._wolves:
		if bool(w["alive"]) and String(w["state"]) in ["active", "windup"]:
			return w
	return {}
