extends "res://tools/creatures/creature_frames.gd"
## The ridden gaits at their speeds, in the real valley: trot, canter and gallop on the level, up a hill and down it. For each eight
## frames from her side, a thirtieth of a second apart, and one as the player's own camera shows it.
## turn: at the gallop into a bend of 60 degrees, and asked right about: from beside, and as the player sees it, five frames a second.
## yard: up into the saddle and down again, from beside him, seven and a half frames a second. (The sword and the lance: SADDLE_FILM
## of scenes/valley/n/tests/test_valley_saddle.gd.)
##   godot --path game --fixed-fps 30 --script res://tools/motion/ride_film.gd -- out=<dir> only=gaits,change,turn,yard
## change: from the walk through trot and canter to the gallop and back, on the level, uphill and across a slope: low from her side, every
## frame, and a red mark on the ground under each hoof that is down.

const RUN_M := 40.0


## [from, heading] of the straightest run of RUN_M metres whose rise per metre stays near `grade`, with nothing standing in it.
func _run_of(grade: float, across := 0.0) -> Array:
	var space := lv.get_world_3d().direct_space_state
	var trunks: Array[Vector2] = []
	for cells: Dictionary in (lv.world.overworld.get(&"_tree_hash") as Dictionary).values():
		for list: Array in cells.values():
			for xf: Transform3D in list:
				trunks.append(Vector2(xf.origin.x, xf.origin.z))
	var best := []
	var best_c := INF
	for xi in range(-18, 19):
		for zi in range(-18, 19):
			var a := Vector2(xi * 12.0, zi * 12.0)
			for h in 8:
				var d := Vector2.from_angle(TAU * h / 8.0)
				var b := a + d * RUN_M
				if maxf(absf(b.x), absf(b.y)) > 225.0:
					continue
				var c := 0.0
				var y0 := lv.world.ground_y_at(a.x, a.y)
				for k in range(1, 11):
					var q := a + d * RUN_M * k / 10.0
					var y1 := lv.world.ground_y_at(q.x, q.y)
					c = maxf(c, absf((y1 - y0) / (RUN_M / 10.0) - grade))
					if across > 0.0:
						var s := d.orthogonal() * 2.0
						c = maxf(c, absf(absf(lv.world.ground_y_at(q.x + s.x, q.y + s.y) - lv.world.ground_y_at(q.x - s.x, q.y - s.y)) / 4.0 - across))
					if is_finite(lv.world.query_water_y(Vector3(q.x, y1, q.y))):
						c = INF
					y0 = y1
				if c >= best_c:
					continue
				var from := Vector3(a.x, lv.world.ground_y_at(a.x, a.y) + 1.2, a.y)
				var to := Vector3(b.x, lv.world.ground_y_at(b.x, b.y) + 1.2, b.y)
				if absf(grade) < 0.05 and not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty():
					continue
				var hb := ValleyMounts.of(lv).body(lv.local_slot)      # (by her own word: a cart, a fence, a ledge)
				var free := true
				for k in 21:
					var q := a + d * RUN_M * k / 20.0
					free = free and hb._blocked_along(Vector3(d.x, 0.0, d.y), 1.0, Vector3(q.x, lv.world.ground_y_at(q.x, q.y), q.y)) == &""
				if not free:
					continue
				if trunks.any(func(t: Vector2) -> bool: return t.distance_to(Geometry2D.get_closest_point_to_segment(t, a, b)) < 2.2):
					continue
				best_c = c
				best = [a, atan2(d.x, d.y), c]
	return best


## Her standing hooves over the ground (cm): as the game reckons it, and as a ray finds it.
func _hooves(hb: HorseBody) -> String:
	var clip: CreatureMotion.Clip = hb.rig.motion.clips[String(HorseBody.CLIP_OF[hb.gait])]
	var space := lv.get_world_3d().direct_space_state
	var out: Array[String] = []
	for l in hb.rig.motion.legs.size():
		var s := fposmod(hb.stride_phase() - clip.contact[l], 1.0)
		if s > clip.duty * pow(hb.rig.stretch, -0.7) * 0.7:
			continue
		var at := hb.global_transform * hb.rig.motion.sole_at(l)
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.8, at + Vector3.DOWN * 1.5, 1)
		q.exclude = hb.exclude
		var hit := space.intersect_ray(q)
		out.append("%d: %+.1f / %s" % [l, (at.y - lv.world.ground_y_at(at.x, at.z)) * 100.0, "%+.1f" % ((at.y - (hit.position as Vector3).y) * 100.0) if not hit.is_empty() else "-"])
	return ", ".join(out)


func _gaits() -> void:
	var vm := ValleyMounts.of(lv)
	var hb := _bramble()
	await _mount(hb)
	for ground: Array in [["level", 0.0], ["up", 0.27], ["down", -0.27]]:
		var way := _run_of(float(ground[1]))
		print("%s: %s" % [ground[0], str(way)])
		if way.is_empty():
			continue
		for g: String in ["trot", "canter", "gallop"]:
			var a: Vector2 = way[0]
			hb.stamina = 60.0 if g == "gallop" else 100.0
			hb.winded = g == "canter"                        # (so that she canters on for as long as the key is held)
			if g == "canter":
				hb.stamina = 45.0
			hb.place(_ground(a.x, a.y), float(way[1]))
			hb.speed = MountData.gait_speed(StringName(g))
			_keys([&"move_forward"] if g == "trot" else [&"move_forward", &"sprint"])
			hb.sprint_t = 5.0
			for i in 34:
				lv.player_ctrl.cam_yaw = float(way[1]) + PI
				await process_frame
			var side := _clear(hb.global_position + hb.forward() * 5.0 + Vector3(0, 1.3, 0), hb.heading + PI * 0.5 - 0.15, 5.6, 0.2)
			for i in 8:
				lv.player_ctrl.cam_yaw = float(way[1]) + PI
				_look(hb.global_position + Vector3(0, 1.3, 0), side, 5.6, 0.2, 45.0)
				await process_frame
				await _shot("ride_%s_%s_%d" % [ground[0], g, i])
				print("    %d hooves over the ground, cm (reckoned / met): %s; she herself %+.1f" % [i, _hooves(hb), (hb.global_position.y - lv.world.ground_y_at(hb.global_position.x, hb.global_position.z)) * 100.0])
			print("  %s %s: %s %.1f m/s, stretch %.2f, pitch %.1f deg, at %s" % [ground[0], g, hb.gait, hb.speed, hb.rig.stretch, rad_to_deg(hb._pitch), str(hb.global_position.snapped(Vector3.ONE * 0.1))])
			lv.player_ctrl.cam.make_current()
			await process_frame
			await _shot("ride_%s_%s_player" % [ground[0], g])
	_keys([])
	vm.dismount(lv.local_slot, true)
	await _frames(10)


func _change() -> void:
	var vm := ValleyMounts.of(lv)
	var hb := _bramble()
	await _mount(hb)
	var marks: Array[MeshInstance3D] = []
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(1.0, 0.08, 0.05)
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for l in 4:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.3, 0.012, 0.3)
		m.mesh = b
		m.material_override = red
		lv.add_child(m)
		marks.append(m)
	for ground: Array in [["level", 0.0, 0.0], ["up", 0.27, 0.0], ["across", 0.0, 0.27]]:
		var way := _run_of(float(ground[1]), float(ground[2]))
		print("change %s: %s" % [ground[0], str(way)])
		if way.is_empty():
			continue
		var a: Vector2 = way[0]
		var yaw := float(way[1])
		hb.stamina = 100.0
		hb.winded = false
		hb.place(_ground(a.x, a.y), yaw)
		hb.speed = MountData.gait_speed(&"walk")
		var side := INF
		var was := &""
		for i in 190:
			if i == 0:
				_keys([&"crouch", &"move_forward"])
			elif i == 25:
				_keys([&"move_forward"])
			elif i == 65:
				_keys([&"move_forward", &"sprint"])
			elif i == 160:
				_keys([&"move_forward"])
			lv.player_ctrl.cam_yaw = yaw + PI
			if side == INF or i % 40 == 0:
				side = _clear(hb.global_position + hb.forward() * 2.0 + Vector3(0, 0.6, 0), hb.heading + PI * 0.5, 4.2, 0.1)
			_look(hb.global_position + Vector3(0, 0.75, 0), side, 4.2, -0.3, 45.0)
			await process_frame
			var says: Array[String] = []
			for l in 4:
				var s := hb.rig.stance(l)
				var at := hb.global_transform * hb.rig.motion.sole_at(l)
				var y := lv.world.ground_y_at(at.x, at.z)
				marks[l].visible = s >= 0.0
				marks[l].global_position = Vector3(at.x, y + 0.006, at.z)
				says.append("%+.0f" % ((at.y - y) * 100.0) if s >= 0.0 and s <= 0.7 else "-")
			if hb.gait != was:
				print("  %s frame %d: %s at %.1f m/s" % [ground[0], i, hb.gait, hb.speed])
				was = hb.gait
			print("    %s %d %s cm %s" % [ground[0], i, hb.gait, " ".join(says)])
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(_out.path_join("change_%s_%03d.jpg" % [ground[0], i]), 0.88)
	_keys([])
	for m in marks:
		m.queue_free()
	vm.dismount(lv.local_slot, true)
	await _frames(10)


func _turn() -> void:
	var vm := ValleyMounts.of(lv)
	var hb := _bramble()
	await _mount(hb)
	var way := _run_of(0.0)
	print("turn: %s" % str(way))
	for what: Array in [["bend", deg_to_rad(60.0)], ["about", PI]]:
		for view: String in ["side", "player"]:
			var a: Vector2 = way[0]
			var yaw := float(way[1])
			hb.stamina = 100.0
			hb.winded = false
			hb.place(_ground(a.x, a.y), yaw)
			hb.speed = MountData.gait_speed(&"gallop")
			_keys([&"move_forward", &"sprint"])
			hb.sprint_t = 5.0
			for i in 34:
				lv.player_ctrl.cam_yaw = yaw + PI
				await process_frame
			var from := hb.global_position + hb.forward() * 7.0 + Vector3(0.0, 1.0, 0.0)
			var side := _clear(from, yaw + PI * 0.5, 11.0, 3.5)
			var said: Array[String] = []
			for i in 108:
				lv.player_ctrl.cam_yaw = yaw + float(what[1]) + PI
				if view == "side":
					_look(from, side, 11.0, 3.5, 50.0)
				else:
					lv.player_ctrl.cam.make_current()
				await process_frame
				if i % 6 == 0:
					await _shot("%s_%s_%02d" % [what[0], view, i / 6])
					said.append("%.1f" % hb.speed)
			print("  %s %s: m/s %s" % [what[0], view, " ".join(said)])
	_keys([])
	vm.dismount(lv.local_slot, true)
	await _frames(10)


## swing: up into the saddle of a horse that faced him: what the view and his hips turn in each frame (run it with --fixed-fps 60).
func _swing() -> void:
	var vm := ValleyMounts.of(lv)
	var hb := _bramble()
	var pc: PlayerController = lv.player_ctrl
	var hips := lv.player_actor.rig.bones[&"hips"] as Node3D
	for view: StringName in [&"tp", &"fp"]:
		if vm.is_mounted(lv.local_slot):
			vm.dismount(lv.local_slot, true)
		pc.set_view(view)
		hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 12.0), PI)
		_stand(hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3)
		pc.input_enabled = true
		await _frames(75)
		pc.cam_yaw = hb.heading
		pc.cam.make_current()
		print("swing %s: %s" % [view, str(vm.mount(lv.local_slot, "bramble"))])
		var was := pc.cam_yaw
		var was_hips := hips.global_rotation.y
		var turned: Array[String] = []
		var hipped: Array[String] = []
		for i in 108:
			await process_frame
			turned.append("%.3f" % absf(angle_difference(was, pc.cam_yaw)))
			hipped.append("%.3f" % absf(angle_difference(was_hips, hips.global_rotation.y)))
			was = pc.cam_yaw
			was_hips = hips.global_rotation.y
			if i % 12 == 0 or i >= 42 and i < 54:
				await _shot("swing_%s_%03d" % [view, i])
		print("  view, rad a frame: %s" % " ".join(turned))
		print("  hips, rad a frame: %s" % " ".join(hipped))
	vm.dismount(lv.local_slot, true)
	await _frames(10)


## geton: up into the saddle from her left, from her right and through his own eyes; low from his side, so that the iron and the floor
## are seen (run it with --fixed-fps 60: a picture every third frame).
func _geton() -> void:
	var vm := ValleyMounts.of(lv)
	var hb := _bramble()
	var pc: PlayerController = lv.player_ctrl
	var way := _run_of(0.0)
	var a: Vector2 = way[0]
	for what: Array in [["left", 1.0, &"tp"], ["right", -1.0, &"tp"], ["eyes", 1.0, &"fp"]] if _height == "" else [[_height, 1.0, &"tp"], ["off", 1.0, &"tp"], ["offeyes", 1.0, &"fp"], ["right", -1.0, &"tp"]]:
		if vm.is_mounted(lv.local_slot):
			vm.dismount(lv.local_slot, true)
		pc.set_view(what[2])
		hb.place(_ground(a.x, a.y), float(way[1]))
		var side := float(what[1])
		_stand(hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3 * side)
		lv.player_actor.face_yaw = hb.heading - PI * 0.5 * side
		pc.cam_yaw = hb.heading + PI * 0.5 * side
		await _frames(80)
		var at := hb.global_position + Vector3(0.0, 0.95, 0.0)
		var yaw := _clear(at, hb.heading + (PI * 0.5 + (0.55 if side < 0.0 else -0.55)) * side, 3.6, -0.3)
		var gets_off := String(what[0]).begins_with("off")
		if gets_off:
			vm.mount(lv.local_slot, "bramble")
			await _frames(170)
		for i in 111:
			if i == 9:
				if gets_off:
					print("getoff: %s" % str(vm.dismount(lv.local_slot)))
					continue
				print("geton %s: %s, hips %.3f m, leg %.3f m" % [what[0], str(vm.mount(lv.local_slot, "bramble")), lv.player_actor.anim.hips_rest, lv.player_actor.anim.leg_long.x + lv.player_actor.anim.leg_long.y])
			if what[2] == &"fp":
				pc.cam.make_current()
			else:
				_look(at, yaw, 3.6, -0.3, 45.0)
			await process_frame
			if i % 3 == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(_out.path_join("geton_%s_%02d.jpg" % [what[0], i / 3]), 0.88)
	pc.set_view(&"tp")
	vm.dismount(lv.local_slot, true)
	await _frames(10)


## cloak: he wears a cloak, his shield on his back: on foot, up into the saddle, trot, gallop, halt, from beside and from behind
## (with --fixed-fps 60: thirty pictures a second, <out>/cloak_<view>/0000.jpg ...).
func _cloak() -> void:
	const Sheet := preload("res://tools/motion/stand_sheet.gd")
	var rig: VoxelRig = lv.player_actor.rig
	var kit := {"pieces": {}}
	WornLook._lay(kit, GearCatalog.doc().get("body", {}))
	for base: String in Sheet.WORN["cloak"]:
		WornLook._lay(kit, (GearCatalog.doc().get("gear_look", {}) as Dictionary).get(base, {}))
	var bare := rig.figure
	while not WornLook.dress(rig, kit):
		await process_frame
	for i in 600:
		await process_frame
		if rig.figure != bare and rig._job == null and rig._full:
			break
	lv.call("action_equip_weapon_in_slot", 2, "arming_sword", "steel", "heater_shield")
	lv.call("action_select_weapon_slot", 1)
	await _frames(20)
	lv.call("action_select_weapon_slot", 2)
	await _frames(90)
	var vm := ValleyMounts.of(lv)
	var hb := _bramble()
	var way := _run_of(0.0)
	var a: Vector2 = way[0]
	var yaw := float(way[1])
	for view: Array in [["side", PI * 0.5, 5.2, 0.5], ["behind", PI - 0.35, 5.2, 1.0]]:
		if vm.is_mounted(lv.local_slot):
			vm.dismount(lv.local_slot, true)
		hb.place(_ground(a.x, a.y), yaw)
		_stand(hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3)
		lv.player_actor.face_yaw = yaw - PI * 0.5
		await _frames(60)
		DirAccess.make_dir_recursive_absolute(_out.path_join("cloak_%s" % view[0]))
		var n := 0
		for i in 560:
			if i == 10:
				print("cloak %s: %s" % [view[0], str(vm.mount(lv.local_slot, "bramble"))])
			elif i == 170:
				_keys([&"move_forward"])
			elif i == 300:
				hb.stamina = 100.0
				_keys([&"move_forward", &"sprint"])
			elif i == 430:
				_keys([])
			if i % 60 == 59:
				print("  %d %s %.1f m/s: links %s, touching %s" % [i, hb.gait, hb.speed, rig._cloak_a, rig._cloak_touch.size()])
			lv.player_ctrl.cam_yaw = yaw + PI
			_look(lv.player_actor.global_position + Vector3(0.0, 1.2, 0.0), yaw + float(view[1]), view[2], view[3], 38.0)
			await process_frame
			if i % 2 == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(_out.path_join("cloak_%s/%04d.jpg" % [view[0], n]), 0.88)
				n += 1
	_keys([])
	vm.dismount(lv.local_slot, true)
	await _frames(10)


func _yard() -> void:
	var vm := ValleyMounts.of(lv)
	var hb := _bramble()
	var way := _run_of(0.0)
	var a: Vector2 = way[0]
	hb.place(_ground(a.x, a.y), float(way[1]))
	_stand(hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3)
	await _frames(20)
	for what: String in ["up", "down"]:
		var r: Dictionary = vm.mount(lv.local_slot, "bramble") if what == "up" else vm.dismount(lv.local_slot)
		print("yard %s: %s" % [what, str(r)])
		var at := hb.global_position + Vector3(0.0, 1.2, 0.0)
		var side := _clear(at, hb.heading + PI * 0.5 - 0.5, 4.6, 0.6)
		for i in 72:
			_look(at, side, 4.6, 0.6, 45.0)
			await process_frame
			if i % 4 == 0:
				await _shot("%s_%02d" % [what, i / 4])
		await _frames(30)
