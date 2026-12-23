extends "res://world/settlement/tools/settlement_photos.gd"
## Two texts of one shader in the same frame of the real game: is the picture the same, and what does each cost the card?
##   REALM_REGION=1 godot --path game --script res://tools/perf/shader_ab.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir> hours=12 only=hamlet_1 [views=...] old=<res path of the shader>=<file with the older text>...
## far=1: the old side also draws the far woods whole, the new one in squares (FloraField.far_tile_m). turn=1: at the last view, from
## the eye, the saddle, 55 m up and the hill near by, the lens is turned through eight ways, old against new each time.
## ride=1: nothing but a gallop from the last view out into the land, the lens swinging right and left, and the eight ways from the eye and the
## saddle; the hero is taken out of the picture. Old, new, old again, then the new without what throws the woods' shade: that one must differ.
## The world stands still (tree paused, time at 0). Prints AB lines: pixels that differ and by how much, old against new and new
## against new (what the world itself still moves), and the card's middle ms of old and new in turn, five times each.

var _new := {}          # Shader -> its text
var _old := {}          # Shader -> the older text
var _far := false
var _turn := false
var _what := ""


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		_far = _far or a == "far=1"
		_turn = _turn or a == "turn=1"
		if a.begins_with("old="):
			var sh := load(a.get_slice("=", 1)) as Shader
			_new[sh] = sh.code
			_old[sh] = FileAccess.get_file_as_string(a.get_slice("=", 2))
	await super()


func _save(name: String) -> void:
	if DisplayServer.get_name() != "headless":              # a trial without a window draws nothing
		await super(name)
	var vr := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vr, true)
	if not "ride=1" in OS.get_cmdline_user_args():          # there at once: the running clock soon puts the sun back to its own hour
		await _seconds(2.0)
	paused = true
	Engine.time_scale = 0.0
	if "ride=1" in OS.get_cmdline_user_args():
		if name.ends_with("b_square"):
			await _ridden(name)
		Engine.time_scale = 1.0
		paused = false
		return
	var a := await _look(_new)
	var b := await _look(_old)
	var c := await _look(_new)
	print("AB %s: old against new %s; new against new %s" % [name, _diff(a, b), _diff(a, c)])
	b.save_png(_out.path_join(name + "_old.png"))
	a.save_png(_out.path_join(name + "_new.png"))
	var ms: Array = [[], []]
	for r in 5:
		for k in 2:
			await _look([_old, _new][k])
			ms[k].append(await _med())
	print("AB %s: card, old %s, new %s ms" % [name, str(ms[0]), str(ms[1])])
	if _turn and name.ends_with("b_square"):
		if "again=1" in OS.get_cmdline_user_args():
			await _again()
		else:
			await _turned()
	Engine.time_scale = 1.0
	paused = false


## Old against new all round, in the very first frame after each turn (what a fast turn could show at the edge of the view), from
## the eye, from the saddle, from high above and from the highest ground near. Then the old once more: what differs there too is
## not the change's doing.
func _turned() -> void:
	var cam := root.get_viewport().get_camera_3d()
	var home := cam.global_transform
	var spots: Array = [["at the eye", home.origin, 0.0], ["1 m up", home.origin + Vector3.UP, 0.0], ["55 m up", home.origin + Vector3.UP * 55.0, -0.35]]
	var rg: RegionPager = (_valley().get("world") as ValleyWorld).region
	var hill := Vector3(0.0, -INF, 0.0)
	for r in range(120, 361, 20):
		for k in 24:
			var q := home.origin + Vector3(cos(TAU * k / 24.0), 0.0, sin(TAU * k / 24.0)) * r
			var y := rg.ground_y(q.x, q.z)
			if y > hill.y:
				hill = Vector3(q.x, y, q.z)
	spots.append(["on the hill at (%.0f, %.0f), %.0f m over the town" % [hill.x, hill.z, hill.y - home.origin.y], hill + Vector3.UP * 1.8, -0.1])
	var first := {}
	var second := {}
	for side in 3:
		await _look([_old, _new, _old][side])
		for sp: Array in spots:
			cam.global_transform = Transform3D(Basis(Vector3.RIGHT, float(sp[2])), sp[1])
			for i in 20:
				await process_frame
			for k in 8:
				cam.global_transform = Transform3D(Basis(Vector3.UP, TAU * ((k * 3) % 8) / 8.0) * Basis(Vector3.RIGHT, float(sp[2])), sp[1])
				var img := await _picture()
				var key := "%s, %d degrees" % [sp[0], ((k * 3) % 8) * 45]
				if side == 0:
					first[key] = img
				elif side == 1:
					second[key] = img
				else:
					print("AB turned %s: old against new %s; OLD AGAINST OLD %s" % [key, _diff(first[key], second[key]), _diff(first[key], img)])
					if str(sp[0]).begins_with("on the hill"):
						(second[key] as Image).save_png(_out.path_join("hill_%d.png" % (((k * 3) % 8) * 45)))
	cam.global_transform = home


func _ridden(name: String) -> void:
	var cam := root.get_viewport().get_camera_3d()
	var home := cam.global_transform
	var rg: RegionPager = (_valley().get("world") as ValleyWorld).region
	var plants: Array = []                                # [name, the text that must show]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("from="):                        # x,z,metres over the ground: there, and the ride from there
			var q := a.get_slice("=", 1).split_floats(",")
			var vw := _valley().get("world") as ValleyWorld
			var who := _valley().get("player_actor") as Node3D
			Engine.time_scale = 1.0
			paused = false
			vw.arrive(who, Vector3(q[0], vw.ground_y_at(q[0], q[1]) + 0.3, q[1]))
			var till := Time.get_ticks_msec() + 60000
			while vw.is_held(who) and Time.get_ticks_msec() < till:
				await process_frame
			home = Transform3D(Basis.IDENTITY, Vector3(q[0], vw.ground_y_at(q[0], q[1]) + q[2], q[1]))
			# The lens goes along while the world still runs: Belorgard's own ground is drawn for a lens within reach only, and from
			# the last view, frozen, its coarse stand-in was all there was.
			var t1 := Time.get_ticks_msec() + 4000
			while Time.get_ticks_msec() < t1:
				cam.global_transform = home
				await process_frame
			paused = true
			Engine.time_scale = 0.0
			print("AB from %s, held still %s" % [home.origin, vw.is_held(who)])
		elif a.begins_with("planted="):                   # name@file, a text with something left out: the pictures must show it
			var text := _new.duplicate()
			text[text.keys()[0]] = FileAccess.get_file_as_string(a.get_slice("@", 1))
			plants.append(["planted " + a.trim_prefix("planted=").get_slice("@", 0), text])
	(_valley().get("player_actor") as Node3D).visible = false
	print("AB %s: the light stands %.0f degrees high" % [name, _sun_height()])
	var casts: Array[GeometryInstance3D] = []
	var ff: FloraField = (_valley().get("world") as ValleyWorld).overworld.field_nodes
	for mi: GeometryInstance3D in (ff.find_children("*", "GeometryInstance3D", true, false) if ff != null else []):
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and mi.visible:
			casts.append(mi)
	var t0 := Time.get_ticks_msec()
	print("AB %s: %d nodes throw the woods' shade" % [name, casts.size()])
	var kept := {}          # what is looked at -> [old, new]
	var worst := {"old against new": "", "old against old": "", "new without the woods' shade": ""}
	var most := {}
	var n := {}
	var shots := 0
	for side in 4 + plants.size():
		_what = plants[side - 4][0] if side > 3 else ["", "old against new", "old against old", "new without the woods' shade"][side]
		await _look([_old, _new, _old, _new][side] if side < 4 else plants[side - 4][1])
		for mi: GeometryInstance3D in casts:
			mi.visible = side != 3
		for i in 20:
			await process_frame
		for up: float in [0.0, 1.0]:
			for k in 8:
				cam.global_transform = Transform3D(Basis(Vector3.UP, TAU * ((k * 3) % 8) / 8.0), home.origin + Vector3.UP * up)
				await _held(kept, "%.0f m up, %d degrees" % [up, ((k * 3) % 8) * 45], side, most, worst, n)
		for f in (451 if side != 3 else 0):           # 15 s at 14 m/s, thirty frames a second, every one drawn, one in 12 kept
			var at := home.origin + Vector3(0.0, 0.0, -14.0 / 30.0 * f)
			at.y = rg.ground_y(at.x, at.z) + 2.6
			cam.global_transform = Transform3D(Basis(Vector3.UP, 1.9 * sin(f / 30.0 * 1.6)), at)
			if f % 12 == 0:
				await _held(kept, "%.0f m on at a gallop" % (14.0 / 30.0 * f), side, most, worst, n)
			else:
				await process_frame
		shots = kept.size()
		if side == 1:            # to be looked at: the old left, the new right
			for key: String in ["0 m up, 0 degrees", "1 m up, 180 degrees", "0 m up, 90 degrees", "67 m on at a gallop", "140 m on at a gallop"]:
				var two: Array = kept.get(key, [])
				if two.size() == 2:
					var a0: Image = two[0]
					var pair := Image.create_empty(a0.get_width() * 2 + 8, a0.get_height(), false, Image.FORMAT_RGB8)
					pair.blit_rect(a0, Rect2i(Vector2i.ZERO, a0.get_size()), Vector2i.ZERO)
					pair.blit_rect(two[1], Rect2i(Vector2i.ZERO, a0.get_size()), Vector2i(a0.get_width() + 8, 0))
					pair.save_png(_out.path_join("pair_%s.png" % key.replace(" ", "_").replace(",", "")))
		print("AB %s: pass %d through after %.0f s" % [name, side, (Time.get_ticks_msec() - t0) / 1000.0])
	for what: String in worst:
		print("AB ride %s, %s: %d of %d pictures differ by more than 2 of 255; the most pixels in one: %d %s" % [name, what, n.get(what, 0), shots, most.get(what, 0), worst[what]])
	for mi: GeometryInstance3D in casts:
		mi.visible = true
	(_valley().get("player_actor") as Node3D).visible = true
	cam.global_transform = home


func _sun_height() -> float:
	var sun: DirectionalLight3D = null
	for l: DirectionalLight3D in root.find_children("*", "DirectionalLight3D", true, false):
		if l.visible and l.shadow_enabled and (sun == null or l.light_energy > sun.light_energy):
			sun = l
	return rad_to_deg(asin(sun.global_basis.z.y)) if sun != null else 0.0


func _held(kept: Dictionary, key: String, side: int, most: Dictionary, worst: Dictionary, n: Dictionary) -> void:
	var img := await _picture()
	img.convert(Image.FORMAT_RGB8)
	if side < 2:
		(kept.get_or_add(key, []) as Array).append(img)
	if side == 0:
		return
	var what := _what
	if not worst.has(what):
		worst[what] = ""
	var from: Image = kept[key][1 if side >= 3 else 0]
	var over := _over(from, img)
	if over == 0:
		return
	n[what] = int(n.get(what, 0)) + 1
	if over > int(most.get(what, 0)):
		most[what] = over
		worst[what] = "(%s)" % key
		from.save_png(_out.path_join("ride_%d_from.png" % side))
		img.save_png(_out.path_join("ride_%d_to.png" % side))


## The pixels that differ by more than 2 of 255.
static func _over(a: Image, b: Image) -> int:
	var x := a.get_data()
	var y := b.get_data()
	if x == y or float(a.compute_image_metrics(b, false).get("max", 255.0)) <= 2.0:
		return 0
	var over := 0
	for i in range(0, x.size(), 3):
		if maxi(absi(x[i] - y[i]), maxi(absi(x[i + 1] - y[i + 1]), absi(x[i + 2] - y[i + 2]))) > 2:
			over += 1
	return over


## Old and new in turn, six times, at the eye: which pixels are not the same in every pass, where they lie, and in which passes.
## What changes among passes of ONE text is the world's own.
func _again() -> void:
	var cam := root.get_viewport().get_camera_3d()
	var home := cam.global_transform
	var seen := {}
	for side in 6:
		await _look([_old, _new][side % 2])
		cam.global_transform = Transform3D(Basis.IDENTITY, home.origin)
		for i in 20:
			await process_frame
		for k in 8:
			var deg := ((k * 3) % 8) * 45
			cam.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(deg)), home.origin)
			(seen.get_or_add(deg, []) as Array).append(await _picture())
	for deg: int in seen:
		var im: Array = seen[deg]
		for side in range(1, 6):
			var a: Image = im[0]
			var b: Image = im[side]
			var box := Rect2i()
			var n := 0
			for y in a.get_height():
				for x in a.get_width():
					var p := a.get_pixel(x, y)
					var q := b.get_pixel(x, y)
					if maxf(absf(p.r - q.r), maxf(absf(p.g - q.g), absf(p.b - q.b))) > 0.01:
						box = Rect2i(x, y, 1, 1) if n == 0 else box.merge(Rect2i(x, y, 1, 1))
						n += 1
			print("AB again %d degrees, pass %d (%s) against pass 0 (old): %d pixels by more than 2, in %s" % [deg, side, ["old", "new"][side % 2], n, box])
			if n > 0:
				var g := box.grow(40).intersection(Rect2i(Vector2i.ZERO, a.get_size()))
				a.get_region(g).save_png(_out.path_join("again_%d_0.png" % deg))
				b.get_region(g).save_png(_out.path_join("again_%d_%d.png" % [deg, side]))
	cam.global_transform = home


func _look(text: Dictionary) -> Image:
	if _far:
		_woods(0.0 if text == _old else 512.0)
	for sh: Shader in text:
		if sh.code != text[sh]:
			sh.code = text[sh]
	var until := Time.get_ticks_msec() + 1500             # the pipelines of the new text are made meanwhile
	while Time.get_ticks_msec() < until:
		await process_frame
	return await _picture()


## The far woods built again in squares of `m`, by hand: the tree stands still.
func _woods(m: float) -> void:
	var ff: FloraField = (_valley().get("world") as ValleyWorld).overworld.field_nodes
	if ff == null:
		print("AB: NO WOODS HERE: this picture has no field of plants, so nothing of the far woods is compared")
		return
	if ff.far_tile_m == m and not ff._far_nodes.is_empty() and ff.has_meta(&"ab"):
		return
	ff.set_meta(&"ab", true)
	for id: Variant in ff._far_nodes:
		(ff._far_nodes[id] as Node).free()
	ff._far_nodes = {}
	ff.far_tile_m = m
	for sp: String in ff._far:
		for key: Vector2i in ff._far[sp]:
			ff._far_dirty[[ff._far_shape[sp][0], ff._tile_of(key)]] = true
	while not ff.far_settled():
		ff._far_step()
	print("AB: far woods built in %s: %d sets, %d trees" % ["one piece" if m == 0.0 else "squares of %.0f m" % m, ff._far_nodes.size(), ff._far_nodes.values().reduce(func(n: int, mi: MultiMeshInstance3D) -> int: return n + mi.multimesh.instance_count, 0)])


func _diff(a: Image, b: Image) -> String:
	var x := a.get_data()
	var y := b.get_data()
	if x == y:
		return "every pixel the same"
	var w := x.size() / (a.get_width() * a.get_height())
	var n := 0
	var most := 0
	var over := 0
	for i in range(0, x.size(), w):
		var d := maxi(absi(x[i] - y[i]), maxi(absi(x[i + 1] - y[i + 1]), absi(x[i + 2] - y[i + 2])))
		if d > 0:
			n += 1
			most = maxi(most, d)
			if d > 2:
				over += 1
	return "%d pixels differ (%.3f %%), by up to %d of 255, %d by more than 2" % [n, n * 100.0 * w / x.size(), most, over]


func _med() -> float:
	var g: Array = []
	for i in 90:
		await process_frame
		if i > 9:
			g.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	g.sort()
	return snappedf(g[g.size() / 2], 0.01)


func _picture() -> Image:
	if DisplayServer.get_name() == "headless":
		return Image.create_empty(16, 9, false, Image.FORMAT_RGB8)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
