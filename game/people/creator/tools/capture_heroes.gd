extends SceneTree
## Renders the creator's heroes through HeroPreview (the real rig, the same body the valley spawns):
##   faces_<preset>.png   head-and-shoulders, three turns each, for every preset
##   lineup.png           every preset side by side, full figure
##   dresses.png          one appearance in each dress
##   face_grid.png        every preset's face (columns) in the lightest, a middle and the darkest skin (rows)
##   body_grid.png        the same 8 x 3, full figure
##   pregens.png          the six ready-made characters as the creator shows them, in the dress their discipline gives
##                        them: front, back, face and profile (only when asked for: only=pregens)
##   lineup_back.png, lineup_side.png   the lineup from behind (the third-person view) and in profile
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


## Four pictures of each ready-made character through the creator's own preview.
func _pregens(p: HeroPreview) -> void:
	var cw := 320
	var hs: Array[int] = [560, 560, 320, 320]
	var all := CreatorRules.pregens()
	var sheet := Image.create(cw * all.size(), 1760, false, Image.FORMAT_RGBA8)
	p.size = Vector2(1600, 900)
	for i in all.size():
		var c := CreatorRules.pregen_creator(String((all[i] as Dictionary).id))
		p.set_appearance(c.appearance, HeroLook.dress_for(c))
		var y := 0
		for k in 4:
			p.framing = &"body" if k < 2 else &"face"
			p.set_yaw([0.35, PI + 0.35, 0.0, -PI * 0.5][k])
			p._rigs[0].rotation.y = p.yaw
			p._cam_t = 1.0
			p._cam.transform = p._framing_transform()
			for n in 60:                    # the full body comes in over some frames; and no blink
				await process_frame
				if n > 24 and p._rigs[0]._full and p._rigs[0]._shown.get(&"eyes", &"eyes_open") == &"eyes_open":
					break
			await RenderingServer.frame_post_draw
			var im := p.picture()
			im.convert(Image.FORMAT_RGBA8)
			var part := im.get_region(Rect2i(im.get_width() / 2 - 257, 0, 514, 900) if k < 2 else Rect2i(im.get_width() / 2 - 330, 120, 660, 660))
			part.resize(cw, hs[k], Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(cw * i, y))
			y += hs[k]
	sheet.save_png(out_dir.path_join("pregens.png"))
	print("saved pregens.png")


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
	if "pregens" in only:
		await _pregens(p)
	if _want("grid"):
		p.queue_free()
		await process_frame
		var skins := ["porcelain", "tan", "ebony"]
		var presets := HeroLook.presets()
		var cw := 220
		var chh := 260
		var grid := Image.create(cw * presets.size(), chh * skins.size(), false, Image.FORMAT_RGBA8)
		for si in skins.size():
			var row := HBoxContainer.new()
			row.add_theme_constant_override(&"separation", 0)
			root.add_child(row)
			var pv: Array[HeroPreview] = []
			for k in presets.size():
				var q := HeroPreview.new()
				q.custom_minimum_size = Vector2(cw, chh)
				row.add_child(q)
				pv.append(q)
			await process_frame
			for k in presets.size():
				var a: Dictionary = (presets[k] as Dictionary).appearance.duplicate(true)
				a.skin = skins[si]
				pv[k].set_appearance(a, "plain")
				pv[k].framing = &"face"
				pv[k].set_yaw(0.3)
				pv[k]._cam_t = 1.0
				pv[k]._cam.transform = pv[k]._framing_transform()
			for i in 12:
				await process_frame
			await RenderingServer.frame_post_draw
			for k in presets.size():
				var im := pv[k].picture()
				if im != null:
					im.convert(Image.FORMAT_RGBA8)
					grid.blit_rect(im, Rect2i(Vector2i.ZERO, Vector2i(cw, chh)), Vector2i(cw * k, chh * si))
			row.queue_free()
			await process_frame
		grid.save_png(out_dir.path_join("face_grid.png"))
		print("saved face_grid.png")
		p = HeroPreview.new()
		p.size = Vector2(1600, 900)
		root.add_child(p)
		await process_frame
		var bgrid := Image.create(1600, 600 * skins.size(), false, Image.FORMAT_RGBA8)
		for si in skins.size():
			var entries: Array = []
			for k in presets.size():
				var a: Dictionary = (presets[k] as Dictionary).appearance.duplicate(true)
				a.skin = skins[si]
				entries.append([a, ["man_at_arms", "ranger", "hedge_mage", "spellblade"][k % 4]])
			p.set_lineup(entries)
			for i in 10:
				await process_frame
			await RenderingServer.frame_post_draw
			var im := p.picture()
			if im != null:
				im.convert(Image.FORMAT_RGBA8)
				bgrid.blit_rect(im, Rect2i(Vector2i(0, 170), Vector2i(1600, 600)), Vector2i(0, 600 * si))
		bgrid.save_png(out_dir.path_join("body_grid.png"))
		print("saved body_grid.png")
	if _want("lineup"):
		var entries: Array = []
		for pr: Dictionary in HeroLook.presets():
			entries.append([pr.appearance, ["man_at_arms", "ranger", "hedge_mage", "spellblade"][entries.size() % 4]])
		p.set_lineup(entries)
		await _shot(p, "lineup.png")
	for turned: Array in [["lineup_back", PI], ["lineup_side", -PI * 0.5]]:
		if not _want(String(turned[0])):
			continue
		var entries: Array = []
		for pr: Dictionary in HeroLook.presets():
			entries.append([pr.appearance, ["man_at_arms", "ranger", "hedge_mage", "spellblade"][entries.size() % 4]])
		p.set_lineup(entries)
		p.lineup_turn = float(turned[1])
		await _shot(p, "%s.png" % turned[0])
		p.lineup_turn = 0.0
	if _want("dresses"):
		var entries: Array = []
		for d: String in HeroLook.DRESSES:
			entries.append([HeroLook.preset("drover"), d])
		p.set_lineup(entries)
		await _shot(p, "dresses.png")
	quit(0)
