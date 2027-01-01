extends "res://world/killing/tests/test_beast_alarm.gd"
## Pictures of a wolf among the houses (cloud U, docs/cloud/u/BEASTS.md), no gate: New Journey, seed 5, the nearest village at half past ten.
## Needs a window (not --headless); a software render shows shape and colour only: NOT GPU-verified.
##   godot --path game --script res://world/killing/tests/beast_film.gd -- out=<dir> [size=1280x720] [at=0.5,1.6,3,5,8]


func _shot(cam: Camera3D, path: String) -> void:
	RenderingServer.render_loop_enabled = true
	cam.current = true
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false
	print("SHOT ", path)


func _run() -> void:
	var o := {"out": OS.get_user_data_dir(), "size": "1280x720", "at": "0.5,1.6,3,5,8"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	root.size = Vector2i(int(String(o["size"]).get_slice("x", 0)), int(String(o["size"]).get_slice("x", 1)))
	c = LC.new()
	RenderingServer.render_loop_enabled = false              # nothing is drawn but for a picture (a box without a GPU)
	await c.boot(self, "beast_film")
	if c.v == null:
		quit(1)
		return
	await c.pass_to_hour(10.5)
	rec = c.nearest(["village", "town"])
	await c.into(rec)
	lf = c.v.land_fighters()
	await _wait(4.0)
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	var p := _thick(func(_x: ValleyResidents.Agent) -> bool: return true)
	var mid := p.pos
	_set_down(mid)
	var b := _beast()
	var side := (mid - b).normalized().cross(Vector3.UP)
	var cam := Camera3D.new()
	cam.fov = 65.0
	root.add_child(cam)
	var eye := (mid + b) * 0.5 + side * 11.0
	eye.y = c.v.world.ground_y_at(eye.x, eye.z) + 2.6
	cam.global_position = eye
	cam.look_at((mid + b) * 0.5 + Vector3.UP * 0.9)
	var t := 0.0
	for s: String in String(o["at"]).split(","):
		while t < float(s):
			await _wait(1.0 / 60.0)
			t += 1.0 / 60.0
		var does: Array = lf.beasts.stirred.values().map(func(x: Dictionary) -> String:
			var f: SettlementCrowd.Agent = lf.folk.figures[(x["a"] as ValleyResidents.Agent).key]
			return "%s %s %s %s" % [(x["a"] as ValleyResidents.Agent).speaker, x["st"], f.anim.fear if f.anim != null else &"no body", (x["a"] as ValleyResidents.Agent).pos.snapped(Vector3.ONE * 0.1)])
		print("INFO %.1f s: wolf at %s; %s" % [t, _beast().snapped(Vector3.ONE * 0.1), str(does)])
		await _shot(cam, String(o["out"]).path_join("beast_%s.png" % s.replace(".", "_")))
	quit(await c.end("BEAST FILM"))
