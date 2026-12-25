extends SceneTree
## One person in one pose and what test_cover says of them, point by point. Headless it prints: the points the probe
## along the LIGHTING normals calls skin through cloth (the test's old way), the same points probed along the surface they
## lie on, every triangle of the head probed that way, and what both find when the neck is made thicker step by step.
## Windowed it also draws that: front, side, above, below; the old points marked in the second row; a planted fault in the third.
##   godot --path game --script res://rig/figure/tools/cover_probe.gd -- out=<png> [who=hero_masc_heavy_tall] [pose=death_a] [plain] [at=hand_r]
## plain: only the first row, of anybody in any pose (stand: at rest), round the neck or another bone.

const S := 1.0 / 16.0
const SKIN := VoxelPalette.Surface.SKIN + 1
const TILE := Vector2i(640, 640)
var T: GDScript
var _far := 0.85
var _back := false                   # from behind, behind and beside, the side, and over the nape


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	T = load("res://rig/figure/tests/test_cover.gd")
	var out := ""
	var who := "hero masc heavy tall"
	var pose := &"death_a"
	var plain := OS.get_cmdline_user_args().has("plain")
	var look_at := &"head"
	for a: String in OS.get_cmdline_user_args():
		match a.get_slice("=", 0):
			"out": out = a.get_slice("=", 1)
			"back": _back = true
			"who": who = a.get_slice("=", 1).replace("_", " ")
			"far": _far = float(a.get_slice("=", 1))
			"at": look_at = StringName(a.get_slice("=", 1))
			"pose": pose = StringName(a.get_slice("=", 1))
	var d := {}
	var cast: Array = (load("res://rig/figure/tests/test_body_rules.gd") as GDScript).people()
	if who.begins_with("stranger"):
		# the fixed strangers of test_cover, made as a settlement makes people; a match on the start of the name is enough
		for e: Array in (load("res://rig/figure/tests/test_cover.gd") as GDScript).crowd(6, 1):
			if String(e[0]).replace("_", " ").begins_with(who):
				cast.append([who, e[1]])
	if OS.get_cmdline_user_args().has("cast"):
		for i in cast.size():
			var lk: NpcLook = cast[i][1].get("look")
			print("PROBE %d %s over=%s hat=%s garb=%s" % [i, cast[i][0], lk.acc(&"over", &"") if lk != null else "?", lk.acc(&"hat", &"") if lk != null else "?", lk.acc(&"garb", &"") if lk != null else "?"])
	for e: Array in cast:
		if String(e[0]).replace("_", " ") == who:
			print("PROBE found '%s' with seed %d" % [e[0], (e[1].look as NpcLook).seed])
			d = e[1]
	var f := FigureSculpt.new()
	if not f.plan(d):
		push_error("nobody here is called '%s'" % who)
		quit(1)
		return
	f.sculpt()
	var style := RigStyleDefaults.make(&"default")
	var keys: Dictionary = T._pose(style.poses.get(pose, {}))
	if not style.poses.has(pose) and pose != &"stand":
		# one the animator plays, or a trade's: ride_gallop_2, work_hammer_0.0_3
		var t: SceneTree = T.new()
		t.at_work = style
		var more: Dictionary = T.played(style).merged(t.working(String(f.spec.age)))
		t.free()
		for k: StringName in more:
			if String(k).replace(" ", "_") == pose:
				keys = more[k]
		if keys.is_empty():
			push_error("no pose '%s'" % pose)
	print("PROBE %s in %s; over '%s', collar '%s', garb %s, tunic %s, slots %s" % [who, pose, f.spec.over, f.spec.collar, f.spec.garb, f.spec.mats.has(&"tunic"), [(d.look as NpcLook).seed, (d.look as NpcLook).slots]])
	var rig := VoxelRig.new()
	root.add_child(rig)
	rig.build(d, RigBake.material(), null)
	rig.set_pose(keys)
	var marks: Array[Vector3] = []
	if plain:
		await _draw(rig, d, keys, marks, out, 1, look_at)
		rig.free()
		quit()
		return
	var m := _mesh(f)
	var old := _old(m)
	for i: int in _bad(f, rig, old[0], old[1]):
		var p: Vector3 = old[0][i]
		var near := _nearest(m, p)
		print("PROBE old probe fails at %s from the neck joint; light normal %s, surface %s, %.0f degrees apart" % [p.snapped(Vector3.ONE * 0.01), (old[1][i] as Vector3).snapped(Vector3.ONE * 0.01), near.snapped(Vector3.ONE * 0.01), rad_to_deg((old[1][i] as Vector3).angle_to(near))])
		print("PROBE   the same point probed along its surface: %s" % ("FAILS" if not _bad(f, rig, PackedVector3Array([p]), PackedVector3Array([near])).is_empty() else "clear"))
		marks.append(p * S)
	print("PROBE every triangle of the head along its surface: %d of %d fail" % [_bad(f, rig, m[0], m[1]).size(), m[0].size()])
	for cm: float in [0.5, 1.0]:
		for site: String in ["neck", "nape"]:
			var t: SceneTree = T.new()
			t.stage = root
			print("PROBE %.1f cm of skin outside the cloth at the %s: test_cover says %s" % [cm, site, t._verdict(d, {pose: keys}, site, cm)])
			t.free()
	if out != "" and DisplayServer.get_name() != "headless":
		await _draw(rig, d, keys, marks, out, 3, look_at)
	rig.free()
	quit()


## [centres, outward directions] of the head's skin triangles, in voxels from the neck joint, then the raw arrays.
func _mesh(f: FigureSculpt) -> Array:
	var arr: Array = f.sculptor.call(&"bake", PackedInt32Array([FigureOps.bone_index(&"head")]), 1, PackedInt32Array(), false)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var tri: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var pts := PackedVector3Array()
	var dirs := PackedVector3Array()
	var turn := 0.0
	for t in range(0, tri.size() - 2, 3):
		var p0 := v[tri[t]]
		var face := (v[tri[t + 1]] - p0).cross(v[tri[t + 2]] - p0).normalized()
		turn += face.dot(nn[tri[t]])
		if int(uv[tri[t]].y) == VoxelPalette.Surface.SKIN and face != Vector3.ZERO:
			pts.append((p0 + v[tri[t + 1]] + v[tri[t + 2]]) / 3.0 / S)
			dirs.append(face)
	for i in dirs.size():
		dirs[i] *= signf(turn)
	return [pts, dirs, v, nn, uv]


## The points and directions test_cover used before: every twentieth vertex, along its lighting normal.
func _old(m: Array) -> Array:
	var pts := PackedVector3Array()
	var dirs := PackedVector3Array()
	for i in range(0, m[2].size(), 20):
		if int(m[4][i].y) == VoxelPalette.Surface.SKIN:
			pts.append(m[2][i] / S)
			dirs.append(m[3][i])
	return [pts, dirs]


func _nearest(m: Array, p: Vector3) -> Vector3:
	var best := INF
	var dir := Vector3.UP
	for i in m[0].size():
		var q: float = (m[0][i] as Vector3).distance_squared_to(p)
		if q < best:
			best = q
			dir = m[1][i]
	return dir


## test_cover's own rule, one point at a time, so it can name them.
func _bad(f: FigureSculpt, rig: VoxelRig, pts: PackedVector3Array, dirs: PackedVector3Array) -> Array:
	var t: SceneTree = T.new()
	var out := []
	for i in pts.size():
		if t._through(f, rig, rig.bones[&"head"], [PackedVector3Array([pts[i]]), PackedVector3Array([dirs[i]])], [&"torso"]) > 0:
			out.append(i)
	t.free()
	return out


func _draw(rig: VoxelRig, d: Dictionary, keys: Dictionary, marks: Array[Vector3], out: String, rows: int, look_at: StringName) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	DisplayServer.window_set_size(TILE)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.42, 0.46, 0.5)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.75, 0.82)
	we.environment.ambient_light_energy = 0.9
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.02
	root.add_child(cam)
	cam.make_current()
	var sheet := Image.create_empty(TILE.x * 4, TILE.y * rows, false, Image.FORMAT_RGB8)
	var faulty := VoxelRig.new()
	for row in rows:
		var r := rig
		if row == 2:
			rig.visible = false
			r = faulty
			root.add_child(r)
			r.build(d, RigBake.material(), null)
			r.set_pose(keys)
			var g := FigureSculpt.new()
			g.plan(d)
			T.plant(g, d, "neck", 1.0)
			for c: Node in r.find_children("*", "MeshInstance3D", true, false):
				(c as MeshInstance3D).visible = false
			var parts: Array = RigParts.BONES.duplicate()
			for k: StringName in FigureSculpt.SETS:
				parts.append(FigureSculpt.SETS[k][0])
			for b: StringName in parts:
				var mi := MeshInstance3D.new()
				mi.mesh = _part(g, b)
				mi.material_override = RigBake.material()
				r.bones[b if b in RigParts.BONES else FigureSculpt.parent_of(b)].add_child(mi)
		var head: Node3D = r.bones[&"head"]
		if row == 1:
			for p: Vector3 in marks:
				var dot := MeshInstance3D.new()
				var ball := SphereMesh.new()
				ball.radius = 0.006
				ball.height = 0.012
				dot.mesh = ball
				var red := StandardMaterial3D.new()
				red.albedo_color = Color(1, 0, 0)
				red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				red.no_depth_test = true
				dot.material_override = red
				head.add_child(dot)
				dot.position = p
		var at := (r.bones[look_at] as Node3D).global_position
		var k := 0
		for dir: Vector3 in ([Vector3(0, 0.15, -1), Vector3(-0.8, 0.3, -0.8), Vector3(1, 0.1, -0.15), Vector3(0, 1, -0.5)] if _back else [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0.02), Vector3(0.25, -0.75, 0.8)]):
			cam.look_at_from_position(at + dir.normalized() * _far, at)
			sun.look_at_from_position(dir.normalized() + Vector3(0.5, 0.6, 0.2), Vector3.ZERO)
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 6000 and not rig._full:
				await process_frame
			for i in 12:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i((img.get_size() - TILE) / 2, TILE), Vector2i(TILE.x * k, TILE.y * row))
			k += 1
	sheet.save_png(out)
	faulty.free()
	print("PROBE drawn, full meshes: %s" % rig._full)


func _part(g: FigureSculpt, b: StringName) -> ArrayMesh:
	var arr: Array = g.sculptor.call(&"bake", PackedInt32Array([FigureOps.bone_index(b)]), 1, PackedInt32Array(), false)
	var mesh := ArrayMesh.new()
	if arr.is_empty():
		return mesh
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
