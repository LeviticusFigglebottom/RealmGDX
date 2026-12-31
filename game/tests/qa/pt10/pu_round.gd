extends "res://tests/qa/pt8/ps_places.gd"
## QA AUDIT_9: a place looked at from four sides at `r` metres and once from above, after its ground, its body and half a minute more:
## for places whose picture showed nothing. kinds=a,b r=6 out=<dir>; a window (llvmpipe, NOT GPU-verified).
var rr := 6.0


func shots(id: String, at: Vector3, _from: Vector3) -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("r="):
			rr = float(s.trim_prefix("r="))
	await p.idle(30.0)
	var w := p.v.world
	var S := Image.create(1920, 1200, false, Image.FORMAT_RGB8)
	for k in 4:
		var e := at + Vector3(sin(k * TAU / 4.0), 0, cos(k * TAU / 4.0)) * rr
		var eye := Vector3(e.x, maxf(w.ground_y_at(e.x, e.z), at.y - 1.0) + 2.4, e.z)
		cam.fov = 70.0
		cam.global_transform = Transform3D(Basis.looking_at(at + Vector3(0, 0.6, 0) - eye), eye)
		cam.force_update_transform()
		RenderingServer.camera_set_transform(cam.get_camera_rid(), cam.global_transform)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		RenderingServer.force_draw(false)
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		S.blit_rect(im, Rect2i(0, 0, 960, 600), Vector2i((k % 2) * 960, (k / 2) * 600))
	S.save_jpg(out.path_join(id.replace(":", "_") + ".jpg"), 0.85)
