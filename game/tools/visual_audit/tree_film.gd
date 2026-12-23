extends SceneTree
## A tree felled by the hero's own axe in the open country, in both views: the bite, the cut half through, the fall in six
## pictures, how it lies, the first length gone, the stump.
## godot --path game --script res://tools/visual_audit/tree_film.gd -- out=C:/dir      (needs a window)

const TreeStock := preload("res://world/nature/tree_stock.gd")

var lv: LivingValley
var a: RigActor
var tf: TreeFelling
var out := OS.get_user_data_dir()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, nm], 0.9)


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(out)
	OS.set_environment("REALM_REGION", "1")
	var tmp := OS.get_user_data_dir().path_join("tree_film")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(20)
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	a = lv.player_actor
	tf = TreeFelling.of(lv)
	var g := PlayerGear.of(lv.session, lv.local_slot)
	var it := GearMaker.make(g.ledger.data, "wpn.heavy.woodaxe", GearMaker.context(lv.session, int(g.ledger.slot_state(lv.local_slot)["person_id"])))
	g.equip(int(g.take_new(it)["item_id"]))
	lv.valley_gear.sync()
	var at := Vector3(-480.0, 0.0, -440.0)
	at.y = lv.world.ground_y_at(at.x, at.z)
	lv.world.teleport_player(a, at)
	for i in 1800:
		await process_frame
		if lv.world.region.ground_live(at.x, at.z) and TreeStock.near(lv.world, at, 90.0).size() > 3 and lv.world.overworld.field_nodes.settled():
			break
	var done := {}
	for view: StringName in [&"tp", &"fp"]:
		await _one(view, done)
	print("TREE FILM done")
	quit()


func _one(view: StringName, done: Dictionary) -> void:
	var t := {}
	for c: Dictionary in TreeStock.near(lv.world, a.global_position, 110.0):
		if done.has(String(c["id"])) or float(c["radius_m"]) < 0.16 or float(c["radius_m"]) > 0.4 or float(c["height_m"]) < 5.0:
			continue
		for i in 12:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
			var p := (c["pos"] as Vector3) - d * (float(c["radius_m"]) + 1.0)
			p.y = lv.world.ground_y_at(p.x, p.z)
			if absf(p.y - (c["pos"] as Vector3).y) < 0.25 and tf._free(c["pos"], -d, 3.5) and tf.lane(c, d).is_finite():
				t = c
				t["stand"] = p
				break
		if not t.is_empty():
			break
	if t.is_empty():
		print("TREE FILM %s: no tree" % view)
		return
	var id := String(t["id"])
	done[id] = true
	lv.world.teleport_player(a, (t["stand"] as Vector3) + Vector3.UP * 0.05)
	lv.player_ctrl.set_view(view)
	var mark: Vector3 = (t["pos"] as Vector3) + Vector3.UP * 0.9
	await _look(mark, 90)
	await _shot("%s_1_before" % view)
	var n := 0
	while n < 40 and not tf.lying.has(id):
		a.vitals.reset()
		a.command(&"attack_press", {"dir": &"auto"})
		await _look(mark, 2)
		a.command(&"attack_release")
		for i in 150:
			await _look(mark, 1)
			if tf.lying.has(id):
				break
			if (n == 1 or n == 4) and i % 5 == 0 and i < 45:
				await _shot("%s_2_blow%d_%02d" % [view, n + 1, i])
			if i > 20 and a.fsm.state == ActionFSM.State.IDLE:
				break
		n += 1
	await _shot("%s_3_cut" % view)
	if not tf.lying.has(id):
		print("TREE FILM %s: it stands after %d blows, %s" % [view, n, tf.last_words])
		return
	var rec: Dictionary = tf.lying[id]
	var i2 := 0
	while bool(rec.falling) and i2 < 900:
		await _look(mark + (rec.way as Vector3) * 2.0 + Vector3.UP * (1.8 - 2.0 * minf(1.0, float(rec.angle))), 1)
		if i2 % 18 == 0 or rec.has("landed") and i2 % 6 == 0:
			await _shot("%s_4_fall_%03d" % [view, i2])
		i2 += 1
	var b := (rec.pivot as Node3D).global_transform
	var mid := b * Vector3(0.0, tf.keep_m(rec) * 0.5, 0.0)
	await _look(mid, 20)
	await _shot("%s_5_lies" % view)
	var side := (rec.way as Vector3).cross(Vector3.UP)
	var by := b * Vector3(0.0, 1.5, 0.0) + side * 1.4
	by.y = lv.world.ground_y_at(by.x, by.z) + 0.05
	lv.world.teleport_player(a, by)
	await _look(mid, 60)
	await _shot("%s_6_beside" % view)
	print("TREE FILM %s: \"%s\"" % [view, lv.interact_prompt()])
	a.vitals.reset()
	tf.interact({"ref": id})
	await _look(mid, 60)
	await _shot("%s_7_a_length_off" % view)
	while int(rec.left) > 0:
		a.vitals.reset()
		if not tf.interact({"ref": id}):
			break
		await _frames(20)
	await _look((t["pos"] as Vector3) + Vector3.UP * 0.4, 60)
	await _shot("%s_8_stump" % view)
	print("TREE FILM %s: %s, bole %.2f m, %.1f m tall, %d blows, fell in %.1f s" % [view, id, t["radius_m"], t["height_m"], n, float(i2) / 60.0])


func _look(c: Vector3, n: int) -> void:
	for _i in n:
		var to := c - (a.global_position + Vector3.UP * 1.6)
		lv.player_ctrl.cam_yaw = wrapf(atan2(to.x, to.z) + PI, -PI, PI)
		lv.player_ctrl.cam_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.9, 0.5)
		a.face_yaw = atan2(to.x, to.z)
		await physics_frame
