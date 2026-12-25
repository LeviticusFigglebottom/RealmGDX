extends SceneTree
## QA, the lead's order of 07:10 ET: the first minutes only LOOKED at. The title, New Journey, the arrival, the hero from
## behind, both sides and the front, standing; the goal and the compass; the map, the pack, the character; the street,
## a talk, the Flagon's door. One picture each into out=<folder>.
##   xvfb-run -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --resolution 1600x900 --path game --script res://tests/qa/pt2/pt_look.gd -- out=...
## llvmpipe / Compatibility renderer, NOT GPU-verified: shapes, places, words and layout only; never colour or light.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
var p: PT
var out := ""
var n := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func shot(name: String) -> void:
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	n += 1
	var f := out.path_join("%02d_%s.png" % [n, name])
	root.get_texture().get_image().save_png(f)
	print("[look] %s" % f.get_file())


func _run() -> void:
	var seed_v := 1
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	p = PT.new(self, "look")
	var tmp := OS.get_user_data_dir().path_join("look")
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "look")
	for _i in 30:
		await process_frame
	await shot("title")
	var menu := la.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	for _i in 20:
		await process_frame
	await shot("new_journey")
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = seed_v
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	for _i in 4000:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done:
			break
	p.v = la.active_world as LivingValley
	p.j = {"ok": p.v != null, "launcher": la, "v": p.v, "tmp": tmp}
	if p.v == null:
		print("[look] no valley")
		quit(1)
		return
	p.t0_tick = p.tick()
	await p.frames(40)
	if OS.get_cmdline_user_args().has("part=2"):
		n = 10
		await p.idle(8.0)
		await p.close_all()
		await second()
		return
	await shot("arrival")
	await p.close_all()
	await p.idle(4.0)
	await shot("behind")
	var pc := p.v.player_ctrl
	for side: Array in [["his_right", PI * 0.5], ["front", PI], ["his_left", PI * 1.5]]:
		var y0 := pc.cam_yaw
		pc.cam_yaw = y0 + float(side[1])
		await p.idle(1.5)
		await shot(side[0])
		pc.cam_yaw = y0
	await p.idle(0.5)
	for k: Array in [["M", "map"], ["I", "pack"], ["K", "character"]]:
		await p.key(k[0])
		await p.idle(1.5)
		await shot(k[1])
		await p.close_all()
		await p.idle(0.5)
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(500)])
	quit(0)


func second() -> void:
	for k: Array in [["J", "journal"], ["F1", "help"]]:
		await p.key(k[0])
		await p.idle(1.5)
		await shot(k[1])
		await p.close_all()
		await p.idle(0.5)
	var door: Dictionary = FlagonDoor.of(p.v).entry()
	await p.teleport((door["door"] as Vector3) + (door["out_dir"] as Vector3) * 14.0)      # HARNESS: a step takes a second here
	p.look_at(door["door"])
	await p.idle(1.0)
	await shot("before_the_flagon")
	await p.teleport((door["door"] as Vector3) + (door["out_dir"] as Vector3) * 2.0)
	p.look_at(door["door"])
	await p.idle(0.6)
	await shot("at_the_door")
	await p.teleport(Vector3(8, 0, -12))
	await p.idle(1.0)
	await shot("the_market")
	await p.key("V")
	await p.idle(1.0)
	await shot("through_his_eyes")
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(500)])
	quit(0)
