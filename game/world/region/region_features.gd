extends RefCounted
## What a region page's block draws of the design's landform records (docs/cloud/l/LANDFORMS.md), built on the block's
## worker task (RegionPager._block_task) under the block's root, not yet in the tree:
##   falls   RegionDesign.falls: a curved sheet poured over the lip (falls_sheet.gdshader, Belorgard's own falls
##           material), drops thrown up where it lands and a drifting mist (falls_mist.gdshader); the page's water mesh
##           already steps down at the lip (region_water.gd's riser with its white foot);
##   caves   RegionDesign.cave_mouths(): a dark mouth set into the cliff (a recess that runs back into the rock and
##           darkens), a lip of rough rock round it and a scree apron spilling out in front; every mouth of a block is
##           one merged mesh (one draw call). No collision: the mouths are dressing, the dungeons (cloud K) and the
##           points of interest dress the way in.
## Every jitter is a hash of the record's position and the seed. Use: preload("res://world/region/region_features.gd").

const LANDFORMS_REL := "themes/fantasy/lands/landforms.json"
const FALLS_COL_M := 0.5
const FALLS_ROW_M := 0.25

static var _sheet_shader: Shader = null
static var _mist_shader: Shader = null
static var _mutex := Mutex.new()


## Builds the block's falls and cave mouths under `root`. `rect`: the block's world rectangle; `f`: its page field
## (the cells the dressing sits on). Returns {"falls": n, "caves": n}.
static func dress(design: RegionDesign, f: RegionPageField, rect: Rect2, root: Node3D) -> Dictionary:
	var nf := 0
	for fr: Dictionary in design.falls:
		if rect.has_point(fr["pos"]):
			_falls(design, f, fr, root)
			nf += 1
	var mine: Array = []
	for cv: Dictionary in design.cave_mouths():
		if rect.has_point(cv["pos"]):
			mine.append(cv)
	if not mine.is_empty():
		_caves(design, f, mine, root)
	return {"falls": nf, "caves": mine.size()}


static func _shaders() -> void:
	_mutex.lock()
	if _sheet_shader == null:
		_sheet_shader = load("res://world/grammar/falls_sheet.gdshader")
		_mist_shader = load("res://world/grammar/falls_mist.gdshader")
	_mutex.unlock()


static func _h(a: int, b: int, s: int) -> float:
	return ValleyLandscapeBuilder._hash2(a, b, s)


# ------------------------------------------------------------------ falls

## The sheet: from 0.35 m above the lip, bending over it and falling in an arc (t squared) to the pool `throw` metres
## out, a little wider than the river; ragged at its sides (COLOR.b), steep where it falls (COLOR.r), landing (COLOR.g).
static func _falls(design: RegionDesign, f: RegionPageField, fr: Dictionary, root: Node3D) -> void:
	_shaders()
	var p: Vector2 = fr["pos"]
	var d: Vector2 = fr["dir"]
	var sd := Vector2(-d.y, d.x)
	var top := float(fr["top_y"])
	var foot := float(fr["foot_y"])
	var drop := top - foot
	var hw := float(fr["half_width"]) + 0.75
	var throw := clampf(0.45 * sqrt(drop) + 0.6, 0.8, 2.2)
	var cols := int(hw * 2.0 / FALLS_COL_M) + 1
	var a0 := -0.6
	var a1 := throw + 1.2
	var rows := int(ceil((a1 - a0) / FALLS_ROW_M)) + 1
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for layer in 2:
		var base := v.size()
		for i in cols:
			var across := -hw + float(i) * FALLS_COL_M
			var side := float(mini(i, cols - 1 - i)) * FALLS_COL_M
			var wob := (_h(i, 3, int(p.x * 7.0)) - 0.5) * 0.3
			var along_len := 0.0
			var prev_y := top
			for j in rows:
				var al := a0 + float(j) * FALLS_ROW_M
				var y := top + 0.02
				var st := 0.0
				var la := 0.0
				var t := (al - wob) / throw
				if t > 0.0 and t < 1.0:
					y = lerpf(top + 0.02, foot + 0.05, t * t)
					st = clampf(t * 2.2, 0.0, 1.0)
					la = smoothstep(0.72, 1.0, t)
				elif t >= 1.0:
					y = foot + 0.05
					la = clampf(1.0 - (t - 1.0) * 0.8, 0.0, 1.0)
				if j > 0:
					along_len += Vector2(FALLS_ROW_M, y - prev_y).length()
				prev_y = y
				var t2 := (al + FALLS_ROW_M - wob) / throw
				var slope_y := -2.0 * t2 * (drop / throw) if t2 > 0.0 and t2 < 1.0 else 0.0
				var nr := Vector3(d.x * -slope_y, 1.0, d.y * -slope_y).normalized()
				var w2 := p + sd * across + d * al
				v.append(Vector3(w2.x, y, w2.y) + nr * (0.16 * float(layer)))
				n.append(nr)
				c.append(Color(st, la, clampf(side / 1.5, 0.0, 1.0), float(layer)))
				uv.append(Vector2(across + 37.0 * float(layer), along_len))
		for i in cols - 1:
			for j in rows - 1:
				var a := base + i * rows + j
				ix.append_array(PackedInt32Array([a, a + rows, a + rows + 1, a, a + rows + 1, a + 1]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = _sheet_shader
	m.render_priority = 1
	mesh.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.name = "FallsSheet"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 600.0
	root.add_child(mi)
	# Where it lands: drops thrown up and a mist that drifts downstream (Belorgard's falls' own pieces).
	var at := p + d * throw
	var basis := Basis.looking_at(Vector3(d.x, 0.0, d.y), Vector3.UP).rotated(Vector3.UP, PI)   # local +z downstream
	var drops := ParticleProcessMaterial.new()
	drops.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drops.emission_box_extents = Vector3(hw - 0.5, 0.1, 0.4)
	drops.direction = Vector3(0.0, 1.0, 0.5)
	drops.spread = 24.0
	drops.initial_velocity_min = 1.2
	drops.initial_velocity_max = 1.4 + drop * 0.5
	drops.gravity = Vector3(0.0, -6.5, 0.0)
	drops.scale_min = 0.5
	drops.scale_max = 1.2
	drops.color_ramp = VoxelOverworld._fade_ramp(Color(0.95, 0.98, 1.0), 0.0, 0.9)
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.07
	box.material = VoxelOverworld._spray_material()
	var gp := GPUParticles3D.new()
	gp.name = "FallsSpray"
	gp.amount = clampi(int(hw * 30.0), 60, 260)
	gp.lifetime = 0.95
	gp.process_material = drops
	gp.draw_pass_1 = box
	gp.local_coords = false
	gp.visibility_aabb = AABB(Vector3(-hw - 2.0, -1.0, -2.0), Vector3(hw * 2.0 + 4.0, 5.0, 6.0))
	gp.visibility_range_end = 120.0
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.transform = Transform3D(basis, Vector3(at.x, foot + 0.1, at.y))
	root.add_child(gp)
	var cards := clampi(int(hw * 3.0), 10, 40)
	var quad := QuadMesh.new()
	var sm := ShaderMaterial.new()
	sm.shader = _mist_shader
	sm.render_priority = 2
	quad.material = sm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = cards
	var s0 := int(p.x * 13.0) + int(p.y * 7.0)
	for k in cards:
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(lerpf(-hw + 0.5, hw - 0.5, (float(k) + _h(k, 1, s0)) / float(cards)), 0.0, 0.0)))
		mm.set_instance_custom_data(k, Color(_h(k, 2, s0), 0.8 + 0.4 * _h(k, 3, s0), _h(k, 4, s0), _h(k, 5, s0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "FallsMist"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-hw - 6.0, -2.0, -6.0), Vector3(hw * 2.0 + 12.0, 18.0, 20.0))
	mmi.visibility_range_end = 170.0
	mmi.transform = Transform3D(basis, Vector3(at.x, foot + 0.1, at.y))
	root.add_child(mmi)


# ------------------------------------------------------------------ caves

## Every mouth of the block in one mesh: the recess (an arch-shaped opening whose walls run 3 m back into the rock,
## going black), rough rocks round the arch and a fan of scree in front, each on the page's cells.
static func _caves(design: RegionDesign, f: RegionPageField, list: Array, root: Node3D) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var cfg: Dictionary = {}
	var raw: Variant = DataRoot.load_json(LANDFORMS_REL)
	if raw is Dictionary:
		cfg = (raw as Dictionary).get("cave_dress", {})
	var rock := Color(cfg.get("rock", "#6f6558"))
	var scree := Color(cfg.get("scree", "#857a6b"))
	var dark := Color(cfg.get("dark", "#0b0a0a"))
	var n_scree := int(cfg.get("scree_stones", 16))
	for cv: Dictionary in list:
		var p: Vector2 = cv["pos"]
		var fc: Vector2 = cv["facing"]
		var side := Vector2(-fc.y, fc.x)
		var size := float(cv["size"])
		var y0 := f.height_at(p.x, p.y)
		# The opening stands where the ground has risen half a metre over the foot, toward the cliff.
		var d0 := 0.0
		while d0 < 9.0:
			var q := p - fc * d0
			if f.height_at(q.x, q.y) >= y0 + 0.6:
				break
			d0 += 0.25
		var o := p - fc * maxf(d0 - 0.2, 0.0)
		var base := f.height_at(o.x, o.y) - 0.35
		var w := size * 0.55
		var hgt := size * 0.85
		var s0 := int(floorf(p.x * 3.0)) * 31 + int(floorf(p.y * 3.0))
		# The arch's outline, front and back (narrower and lower 3 m in).
		var ring := PackedVector2Array()       # (across, up)
		var segs := 10
		ring.append(Vector2(w, 0.0))
		for k in range(segs + 1):
			var ang := PI * float(k) / float(segs)
			var r := 1.0 + (_h(k, 9, s0) - 0.5) * 0.18
			ring.append(Vector2(cos(ang) * w * r, hgt - w * 0.9 + sin(ang) * w * 0.9 * r))
		ring.append(Vector2(-w, 0.0))
		var front := PackedVector3Array()
		var back := PackedVector3Array()
		for e in ring:
			var fp := o + side * e.x
			front.append(Vector3(fp.x, base + e.y, fp.y))
			var bp := o - fc * 3.0 + side * e.x * 0.75
			back.append(Vector3(bp.x, base + e.y * 0.8, bp.y))
		var nrm := Vector3(fc.x, 0.0, fc.y)
		# Walls of the recess: quads from the front outline to the back one, dim at the mouth, black inside.
		for k in ring.size() - 1:
			var b := v.size()
			v.append_array(PackedVector3Array([front[k], front[k + 1], back[k + 1], back[k]]))
			for _q in 4:
				n.append(nrm)
			c.append_array(PackedColorArray([dark.lightened(0.12), dark.lightened(0.12), dark, dark]))
			ix.append_array(PackedInt32Array([b, b + 2, b + 1, b, b + 3, b + 2]))
			ix.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))     # both sides
		# The back wall, black.
		var cb := v.size()
		var bc := Vector3(0.0, 0.0, 0.0)
		for e in back:
			bc += e
		bc /= float(back.size())
		v.append(bc)
		n.append(nrm)
		c.append(dark.darkened(0.5))
		for k in back.size():
			v.append(back[k])
			n.append(nrm)
			c.append(dark.darkened(0.5))
		for k in back.size() - 1:
			ix.append_array(PackedInt32Array([cb, cb + 1 + k, cb + 2 + k, cb, cb + 2 + k, cb + 1 + k]))
		# A lip of rough rock round the arch.
		for k in range(0, ring.size(), 1):
			var e := ring[k]
			var out := Vector2(e.x, e.y - (hgt - w * 0.9)).normalized() if e.y > 0.01 else Vector2(signf(e.x), 0.0)
			var lp := o + side * (e.x + out.x * 0.45) + fc * 0.15
			var sz := (0.55 + 0.5 * _h(k, 11, s0)) * clampf(size / 4.0, 0.6, 1.4)
			_box(v, n, c, ix, Vector3(lp.x, base + e.y + out.y * 0.45, lp.y), Vector3(sz * 1.2, sz, sz * 0.9), _h(k, 13, s0) * TAU, rock.darkened(_h(k, 15, s0) * 0.25))
		# Scree spilling out in front.
		for k in n_scree:
			var dist := 0.6 + _h(k, 17, s0) * (2.5 + size)
			var spread := (_h(k, 19, s0) - 0.5) * (w * 2.0 + dist * 0.8)
			var sp := o + fc * dist + side * spread
			var sz2 := 0.25 + _h(k, 21, s0) * 0.55
			_box(v, n, c, ix, Vector3(sp.x, f.height_at(sp.x, sp.y) + sz2 * 0.3, sp.y), Vector3(sz2 * 1.3, sz2, sz2), _h(k, 23, s0) * TAU, scree.darkened(_h(k, 25, s0) * 0.3))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mesh.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.name = "CaveMouths"
	mi.mesh = mesh
	mi.visibility_range_end = 700.0
	root.add_child(mi)


## A box (centre, size, turn about y) into the arrays, with flat faces.
static func _box(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, ix: PackedInt32Array, at: Vector3, sz: Vector3, turn: float, col: Color) -> void:
	var b := Basis(Vector3.UP, turn)
	var hx := b.x * sz.x * 0.5
	var hy := b.y * sz.y * 0.5
	var hz := b.z * sz.z * 0.5
	var faces := [[hx, hy, hz], [-hx, hy, -hz], [hz, hy, -hx], [-hz, hy, hx], [hy, hz, hx], [-hy, hz, -hx]]
	for k in faces.size():
		var fn: Vector3 = faces[k][0]
		var u: Vector3 = faces[k][1]
		var w: Vector3 = faces[k][2]
		var ctr := at + fn
		var s := v.size()
		v.append_array(PackedVector3Array([ctr - u - w, ctr - u + w, ctr + u + w, ctr + u - w]))
		var nn := fn.normalized()
		var shade := col.darkened(0.12) if k == 5 else (col.lightened(0.06) if k == 4 else col)
		for _q in 4:
			n.append(nn)
			c.append(shade)
		ix.append_array(PackedInt32Array([s, s + 1, s + 2, s, s + 2, s + 3]))
		ix.append_array(PackedInt32Array([s, s + 2, s + 1, s, s + 3, s + 2]))
