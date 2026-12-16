extends SceneTree
## Renders the creator's heroes through HeroPreview (the real rig, the same body the valley spawns):
##   faces_<preset>.png   head-and-shoulders, three turns each, for every preset
##   lineup.png           every preset side by side, full figure
##   dresses.png          one appearance in each dress
## godot --path game --script res://people/creator/tools/capture_heroes.gd -- out=<dir> [only=faces,lineup,dresses]

var out_dir := "user://creator_caps"
var only: PackedStringArray = []


func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
		elif a.begins_with("only="):
			only = a.substr(5).split(",")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _want(k: String) -> bool:
	return only.is_empty() or k in only


func _shot(p: HeroPreview, name: String, frames := 8) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := p.picture()
	if img != null:
		img.save_png(out_dir.path_join(name))
		print("saved ", out_dir.path_join(name), " ", img.get_size())


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var p := HeroPreview.new()
	p.size = Vector2(1600, 900)
	root.add_child(p)
	await process_frame
	if _want("faces"):
		# One sheet per preset: three turns of the face, side by side via three previews.
		for pr: Dictionary in HeroLook.presets():
			p.queue_free()
			await process_frame
			var row := HBoxContainer.new()
			row.size = Vector2(1500, 600)
			root.add_child(row)
			var pv: Array[HeroPreview] = []
			for k in 3:
				var q := HeroPreview.new()
				q.custom_minimum_size = Vector2(500, 600)
				row.add_child(q)
				pv.append(q)
			await process_frame
			for k in 3:
				pv[k].set_appearance(pr.appearance, "plain")
				pv[k].framing = &"face"
				pv[k].set_yaw([0.0, 0.6, -1.2][k])
				pv[k]._cam_t = 1.0
				pv[k]._cam.transform = pv[k]._framing_transform()
			for i in 10:
				await process_frame
			await RenderingServer.frame_post_draw
			var sheet := Image.create(1500, 600, false, Image.FORMAT_RGBA8)
			for k in 3:
				var im := pv[k].picture()
				if im != null:
					im.convert(Image.FORMAT_RGBA8)
					sheet.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(500 * k, 0))
			sheet.save_png(out_dir.path_join("faces_%s.png" % pr.id))
			print("saved faces_%s.png" % pr.id)
			row.queue_free()
			await process_frame
			p = HeroPreview.new()
			p.size = Vector2(1600, 900)
			root.add_child(p)
			await process_frame
	if _want("lineup"):
		var entries: Array = []
		for pr: Dictionary in HeroLook.presets():
			entries.append([pr.appearance, ["man_at_arms", "ranger", "hedge_mage", "spellblade"][entries.size() % 4]])
		p.set_lineup(entries)
		await _shot(p, "lineup.png")
	if _want("dresses"):
		var entries: Array = []
		for d: String in HeroLook.DRESSES:
			entries.append([HeroLook.preset("drover"), d])
		p.set_lineup(entries)
		await _shot(p, "dresses.png")
	quit(0)
