extends "res://tests/qa/pt2/pt_look.gd"
## QA AUDIT_8: is it another world to the EYE? One New Journey with the world's own card clicked, seed 1, then the same places,
## looked at the same way, whatever the world: where he arrives, the market, the board, from the roofs over the town to the four
## winds, the road out of town, three people from the front. One sheet a world, and one line of plain counts.
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game --script res://tests/qa/pt8/ps_world.gd -- out=<dir> preset=dark_age [seed=1]
## HARNESS: he is set down at each place; the pictures are taken with a camera of my own. llvmpipe, NOT GPU-verified.
const W := 640
const H := 400
var vp: SubViewport
var cam: Camera3D
var preset := "old_empire"
var cells: Array = []


func grab(eye: Vector3, at: Vector3, name: String, fov := 60.0) -> void:
	cam.fov = fov
	cam.global_transform = Transform3D(Basis.looking_at(at - eye), eye)
	cam.force_update_transform()
	RenderingServer.camera_set_transform(cam.get_camera_rid(), cam.global_transform)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw(false)
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	cells.append(im)
	print("[world] %s picture %d: %s, %s, from %s" % [preset, cells.size(), name, p.clock_str(), str(eye.snappedf(0.1))])


func at_place(w: Vector3, wait := 4.0) -> Vector3:
	await p.teleport(w)
	await p.idle(wait)
	return p.v.player_actor.global_position


func _run() -> void:
	var seed_v := 1
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		match kv[0]:
			"out": out = kv[1]
			"seed": seed_v = int(kv[1])
			"preset": preset = kv[1]
	DirAccess.make_dir_recursive_absolute(out)
	root.scaling_3d_scale = 0.3
	p = PT.new(self, "world_" + preset)
	var tmp := OS.get_user_data_dir().path_join("world_" + preset)
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "world")
	for _i in 30:
		await process_frame
	var menu := la.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	for _i in 20:
		await process_frame
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = seed_v
	var pb := menu._preset_cards_buttons.get(preset) as Button
	print("[world] the card '%s': %s of %s" % [preset, pb != null, str(menu._preset_cards_buttons.keys())])
	if pb == null:
		quit(1)
		return
	pb.pressed.emit()
	for _i in 10:
		await process_frame
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 500000:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done and not la.is_veiled() and not la.loading_veil().visible:
			break
	p.v = la.active_world as LivingValley
	if p.v == null:
		print("[world] no valley")
		quit(1)
		return
	p.j = {"ok": true, "launcher": la, "v": p.v, "tmp": tmp}
	p.t0_tick = p.tick()
	print("[world] in the valley after %d ms" % (Time.get_ticks_msec() - t))
	RenderingServer.render_loop_enabled = false
	ValleyOrientation.of(p.v).ask_road_choice()
	await p.idle(1.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	root.disable_3d = true
	vp = SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.world_3d = root.world_3d
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	cam = Camera3D.new()
	cam.far = 600.0
	vp.add_child(cam)
	cam.current = true
	await p.idle(4.0)
	var a := p.v.player_actor.global_position
	var g: Variant = p.v.hud.get(&"goal")
	var to: Vector3 = (g as Dictionary).get("pos", a + Vector3(0, 0, -20)) if g is Dictionary else a + Vector3(0, 0, -20)
	var f := (Vector3(to.x, a.y, to.z) - a).normalized()
	grab(a + Vector3(0, 2.2, 0) - f * 3.0, a + f * 12.0 + Vector3(0, 1.4, 0), "where he arrives")
	var m := await at_place(Vector3(8, 0, -12))
	grab(m + Vector3(0, 2.4, 0), m + Vector3(-10, 1.0, 14), "the market")
	var b: Vector3 = ValleyDeeds.NOTICE_BOARD_POS
	var nb := await at_place(b + Vector3(6, 0, 6))
	grab(nb + Vector3(0, 2.0, 0), Vector3(b.x, nb.y + 1.2, b.z), "the board")
	for w: Array in [["north", Vector3(0, 0, -1)], ["east", Vector3(1, 0, 0)], ["south", Vector3(0, 0, 1)], ["west", Vector3(-1, 0, 0)]]:
		grab(nb + Vector3(0, 26, 0), nb + (w[1] as Vector3) * 60.0 + Vector3(0, 4, 0), "over the roofs, " + str(w[0]), 75.0)
	var rd := await at_place(Vector3(120, 0, 0), 8.0)
	grab(rd + Vector3(0, 2.2, 0), rd + Vector3(30, 3, 0), "out of town, east", 75.0)
	var n_p := 0
	for o: Dictionary in p.v._deeds_presenter().observers():
		if n_p == 3:
			break
		await at_place((o.pos as Vector3) + Vector3(2, 0, 2), 1.5)
		var now := Vector3.INF
		for q: Dictionary in p.v._deeds_presenter().observers():
			if str(q.id) == str(o.id):
				now = q.pos
		if now == Vector3.INF:
			continue
		n_p += 1
		var mine := p.v.player_actor.global_position
		var d := Vector3(mine.x - now.x, 0, mine.z - now.z).normalized()
		grab(now + d * 2.6 + Vector3(0, 1.5, 0), now + Vector3(0, 1.0, 0), "somebody of the town: " + str(o.get("name", o.id)), 50.0)
	var folk := p.v._deeds_presenter().observers().size()
	print("[world] %s: people about %d, goal '%s'" % [preset, folk, p.goal()])
	var rows := ceili(cells.size() / 3.0)
	var im := Image.create(W * 3, H * rows, false, Image.FORMAT_RGB8)
	for i in cells.size():
		im.blit_rect(cells[i], Rect2i(0, 0, W, H), Vector2i(i % 3 * W, i / 3 * H))
	im.save_jpg(out.path_join("%s.jpg" % preset), 0.85)
	print("[world] errors %d %s" % [p.trap.count, str(p.trap.lines).left(900)])
	quit(0)
