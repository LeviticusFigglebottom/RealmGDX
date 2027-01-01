class_name SpellBody
extends RefCounted
## What a cast is made of, school by school: fire is flame with smoke over it, frost is ice that grows and mist that sinks
## from it, storm is a stroke that forks and strikes again, water a jet with a crown where it breaks and a wave that
## rolls, earth is stone thrust up through its own dust, rot is tendrils and a low haze, sanctity shafts of light and rings
## running out. SpellFormVfx's cubes stay as what flies off them (`debris`, data/magic/form_looks.json).
##
## A body is one to four MultiMeshes over three shaders (spell_soft, spell_ribbon, spell_shard), each a draw call moved on
## the GPU; ice and stone have their places dealt here once. dress() hangs them under the cast's own node and adds their
## materials to its `mats`, which SpellFormVfx keeps on the cast's clock.

const SOFT := {"flame": 0, "smoke": 1, "mist": 2, "dust": 3, "haze": 4, "glow": 5, "shaft": 6, "ring": 7}
const SOFT_MODE := {0: 0, 1: 0, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 8: 0}       # form -> spell_soft `mode` (a bolt's lands as a burst)
const WALL_R := 1.6

static var _meshes := {}
static var _shaders := {}


static func _shader(n: String) -> Shader:
	if not _shaders.has(n):
		_shaders[n] = load("res://magic/fx/%s.gdshader" % n)
	return _shaders[n]


## Parts of `school` in `form`: [[what, count, size], ...]. what: a SOFT kind (":trail" along a bolt's flight), or
## "stroke", "jet", "vine", "crown", "wave", "ice", "stone".
static func parts(school: String, form: int) -> Array:
	match school:
		"heat":
			return {0: [["flame", 14, 0.42], ["smoke", 6, 0.4], ["ring", 1, 0.7]], 1: [["flame:trail", 26, 0.42], ["flame", 26, 0.7], ["smoke", 12, 0.75], ["ring", 1, 1.3]],
				2: [["flame", 64, 0.62], ["smoke", 14, 0.7]], 3: [["flame", 84, 0.78], ["smoke", 26, 0.8]], 4: [["flame", 26, 0.34]],
				5: [["flame", 74, 0.52], ["smoke", 10, 0.5]], 6: [["flame", 22, 0.36]], 8: [["flame", 34, 0.95], ["smoke", 18, 1.0], ["ring", 1, 1.6]]}.get(form, [])
		"cold":
			return {0: [["ice", 7, 0.34], ["mist", 8, 0.45]], 1: [["mist:trail", 14, 0.3], ["ice", 13, 0.62], ["mist", 14, 0.8]],
				2: [["ice", 24, 0.5], ["mist", 34, 0.75]], 3: [["ice", 46, 0.85], ["mist", 34, 0.8]], 4: [["ice", 16, 0.16], ["mist", 12, 0.4]],
				5: [["ice", 34, 1.7], ["mist", 16, 0.6]], 6: [["ice", 9, 0.2], ["mist", 18, 0.45]], 8: [["ice", 22, 1.05], ["mist", 22, 1.0]]}.get(form, [])
		"charge":
			return {0: [["stroke", 4, 0.012], ["ring", 1, 0.8]], 1: [["stroke", 6, 0.022], ["crown", 7, 0.012], ["ring", 2, 1.5], ["glow", 2, 1.5]],
				2: [["stroke", 9, 0.013], ["glow", 5, 0.8]], 3: [["stroke", 11, 0.015], ["glow", 6, 0.7]], 4: [["stroke", 6, 0.008]],
				5: [["stroke", 10, 0.012]], 6: [["stroke", 7, 0.009]], 8: [["crown", 13, 0.02], ["ring", 2, 2.0], ["glow", 2, 2.0]]}.get(form, [])
		"water":
			return {0: [["crown", 9, 0.03], ["ring", 2, 0.8]], 1: [["jet", 3, 0.075], ["crown", 15, 0.045], ["ring", 2, 1.5], ["mist", 8, 0.6]],
				2: [["jet", 13, 0.045], ["mist", 18, 0.6]], 3: [["wave", 3, 1.0], ["crown", 12, 0.05], ["mist", 24, 0.6]], 4: [["ring", 1, 0.8]],
				5: [["jet", 26, 0.045], ["mist", 12, 0.4]], 6: [["jet", 4, 0.03], ["mist", 6, 0.35]], 8: [["crown", 20, 0.07], ["ring", 3, 2.0], ["mist", 14, 0.9]]}.get(form, [])
		"earth":
			return {0: [["stone", 6, 0.3], ["dust", 10, 0.5]], 1: [["dust:trail", 12, 0.28], ["stone", 13, 0.62], ["dust", 24, 0.95]],
				2: [["stone", 22, 0.5], ["dust", 40, 0.85]], 3: [["stone", 44, 0.95], ["dust", 48, 0.95]], 4: [["stone", 14, 0.12], ["dust", 8, 0.3]],
				5: [["stone", 26, 1.85], ["dust", 14, 0.5]], 6: [["stone", 9, 0.22], ["dust", 14, 0.4]], 8: [["stone", 18, 1.1], ["dust", 34, 1.2]]}.get(form, [])
		"rot":
			return {0: [["crown", 6, 0.022], ["haze", 7, 0.5]], 1: [["jet", 3, 0.035], ["crown", 13, 0.04], ["haze", 18, 0.95]],
				2: [["jet", 13, 0.03], ["haze", 34, 0.85]], 3: [["jet", 15, 0.045], ["haze", 40, 0.9]], 4: [["jet", 11, 0.022], ["haze", 12, 0.5]],
				5: [["jet", 25, 0.045], ["haze", 18, 0.6]], 6: [["jet", 6, 0.024], ["haze", 18, 0.5]], 8: [["crown", 18, 0.06], ["haze", 26, 1.2]]}.get(form, [])
		_:
			return {0: [["glow", 4, 0.8], ["shaft", 3, 0.6], ["ring", 2, 0.8]], 1: [["glow:trail", 18, 0.42], ["shaft", 7, 1.0], ["glow", 5, 1.5], ["ring", 3, 1.5]],
				2: [["glow", 46, 0.75], ["shaft", 5, 0.5]], 3: [["shaft", 34, 0.8], ["glow", 30, 0.7], ["ring", 4, 0.9]], 4: [["shaft", 8, 0.35], ["glow", 8, 0.4]],
				5: [["shaft", 30, 0.75], ["glow", 14, 0.7]], 6: [["shaft", 10, 0.6], ["glow", 14, 0.45]], 8: [["shaft", 14, 1.3], ["glow", 7, 2.0], ["ring", 3, 2.0]]}.get(form, [])


## Hangs the body of cast `e` (SpellFormVfx's entry) under its node. `p`: {aim, normal, flight, radius, floor_y, life, ring: false for none}.
static func dress(e: Dictionary, look: Dictionary, p: Dictionary, rand: Callable) -> void:
	var form := int(e.form)
	var ramp: Array = look.get("ramp", ["#ffffff", "#ffffff", "#808080", "#202020"])
	var cs: Array = ramp.map(func(c: Variant) -> Color: return Color.html(String(c)))
	var mats: Array = e.mats
	var k := 0
	for part: Array in parts(String(e.school), form):
		k += 1
		var what := String(part[0])
		var trail := what.ends_with(":trail")
		what = what.trim_suffix(":trail")
		if what == "ring" and not bool(p.get("ring", true)):
			continue                         # (something burns: no spell is being cast)
		var m := ShaderMaterial.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		if SOFT.has(what):
			m.shader = _shader("spell_soft")
			m.set_shader_parameter(&"kind", int(SOFT[what]))
			m.set_shader_parameter(&"mode", 1 if trail else int(SOFT_MODE.get(form, 0)))
			m.set_shader_parameter(&"size", float(part[2]))
			var pal: Array = [cs[0], cs[1], cs[2]]
			if what == "smoke":
				pal = [Color("#6a625c"), Color("#3a3430"), Color("#1c1918")]
				m.set_shader_parameter(&"dense", 0.55)
			elif what == "dust":
				pal = [Color("#d8c8a8"), Color("#a8967a"), Color("#6e604c")]
				m.set_shader_parameter(&"dense", 0.6)
			elif what == "mist":
				pal = [Color("#eaf6ff"), cs[1], (cs[1] as Color).lerp(cs[2], 0.4)]
				m.set_shader_parameter(&"dense", 0.34)
			elif what == "haze":
				m.set_shader_parameter(&"dense", 0.42)
			_colour(m, pal, look)
			mm.mesh = _mesh("quad")
		elif what in ["ice", "stone"]:
			m.shader = _shader("spell_shard")
			m.set_shader_parameter(&"kind", 0 if what == "ice" else 1)
			m.set_shader_parameter(&"seam", Color.html(String(look.get("seam", "#ff9a3c"))))
			_colour(m, [cs[0], cs[1], cs[2]], look)
			mm.mesh = _mesh(what)
		else:
			m.shader = _shader("spell_ribbon")
			m.set_shader_parameter(&"kind", {"charge": 0, "water": 1, "rot": 2}.get(String(e.school), 0))
			m.set_shader_parameter(&"mode", 1 if what == "crown" else (7 if what == "wave" else {0: 0, 1: 0, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 8: 1}.get(form, 0)))
			m.set_shader_parameter(&"thick", float(part[2]))
			_colour(m, [cs[0], cs[1], cs[2]], look)
			mm.mesh = _mesh("tube")
		for q: Array in [["aim", p.get("aim", Vector3.BACK)], ["seen_from", p.get("seen_from", Vector3.ZERO)], ["up_n", p.get("normal", Vector3.UP)], ["flight", maxf(0.01, float(p.get("flight", 0.01)))],
				["radius", float(p.get("radius", 1.0))], ["floor_y", float(p.get("floor_y", -1000.0))], ["life", float(p.get("life", -1.0))]]:
			m.set_shader_parameter(StringName(q[0]), q[1])
		var n := int(part[1])
		var shard := what in ["ice", "stone"]
		var deal: Array = _deal(what, form, n, float(part[2]), p, rand, k * 977 + int(e.id) * 31) if shard else []
		mm.instance_count = deal.size() if shard else n
		for i in mm.instance_count:
			var r: Color = rand.call(i + k * 211 + int(e.id) * 131)
			if shard:
				mm.set_instance_transform(i, (deal[i] as Array)[0])
				r.r = float((deal[i] as Array)[1])
			else:
				mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, r)
		if shard and form in [0, 1, 2, 3, 8]:
			m.set_shader_parameter(&"life", float(p.get("flight", 0.0)) + SHARD_S)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-32, -8, -32), Vector3(64, 24, 64))
		(e.node as Node3D).add_child(mi)
		mats.append(m)


const SHARD_S := 2.6                 # how long ice and stone stand after a cast that does not itself stand


static func _colour(m: ShaderMaterial, c: Array, look: Dictionary) -> void:
	for i in 3:
		m.set_shader_parameter(StringName("c%d" % i), c[i])
	m.set_shader_parameter(&"boost", float(look.get("boost", 1.0)))


## Where the ice or stone of a form stands: [[Transform3D, when it rises (s)], ...], in the cast node's own space.
static func _deal(what: String, form: int, n: int, size: float, p: Dictionary, rand: Callable, off: int) -> Array:
	var out: Array = []
	var aim: Vector3 = p.get("aim", Vector3.BACK)
	var up: Vector3 = p.get("normal", Vector3.UP)
	var flight := float(p.get("flight", 0.0))
	var rad := float(p.get("radius", 1.0))
	var flat := Vector3(aim.x, 0.0, aim.z)
	flat = flat.normalized() if flat.length_squared() > 0.0001 else Vector3.BACK
	var side := flat.cross(Vector3.UP).normalized()
	var tx := (Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK)
	tx = (tx - up * tx.dot(up)).normalized()
	var ground := aim.y
	for i in n:
		var r: Color = rand.call(off + i)
		var q: Color = rand.call(off + i + 499)
		var a := r.r * TAU
		var at := Vector3.ZERO
		var way := up                        # which way it points
		var tall := size * (0.45 + 0.75 * r.g)
		var fat := tall * (0.30 if what == "ice" else 0.52) * (0.8 + 0.5 * q.r)
		var when := 0.0
		match form:
			0, 1, 8:
				var d := sqrt(r.b) * rad * (0.34 if form == 0 else 0.62) * (1.0 if form != 8 else 1.25)
				var o := (tx * cos(a) + up.cross(tx) * sin(a))
				at = aim + o * d - up * 0.05
				way = (up + o * (0.35 + 0.75 * d / rad)).normalized()
				when = flight + 0.10 * r.b
				tall *= 1.15 - 0.6 * d / rad
			2:
				var u := 0.25 + 0.75 * sqrt(r.r)
				var w := (r.b - 0.5) * 2.0
				at = flat * aim.length() * u + side * w * u * aim.length() * 0.36 + Vector3(0.0, ground - 0.04, 0.0)
				way = (Vector3.UP + flat * 0.9 + side * w * 0.4).normalized()
				when = u * 0.30
				tall *= 0.5 + 0.8 * u
			3:
				var u := (i + 0.5) / n
				var w := (r.b - 0.5) * 2.0
				at = Vector3(aim.x, 0.0, aim.z) * u + side * w * lerpf(0.4, 1.45, u) + Vector3(0.0, ground * u - 0.05, 0.0)
				way = (Vector3.UP + flat * 0.45 + side * w * 0.35).normalized()
				when = u * flight
				tall *= (1.0 - 0.55 * w * w) * (0.55 + 0.6 * u)
			4:
				var b := TAU * i / n
				at = Vector3(cos(b), 0.0, sin(b)) * 0.86
				way = (Vector3.UP + Vector3(cos(b), 0.0, sin(b)) * 0.4).normalized()
				when = 0.7 * i / n
			5:
				# a wall of them, shoulder to shoulder, lower to the sides, behind the ward's own plates
				var x := (float(i) + 0.5) / n - 0.5
				var yaw := atan2(flat.x, flat.z) + x * 1.78
				at = Vector3(sin(yaw), 0.0, cos(yaw)) * WALL_R - flat * WALL_R + flat * (0.06 if i % 2 else -0.08) - Vector3.UP * 0.05
				way = (Vector3.UP + side * (q.g - 0.5) * 0.22 + flat * (q.b - 0.5) * 0.18).normalized()
				tall = size * (0.72 + 0.38 * r.g) * (1.0 - 1.25 * x * x)
				fat = 0.17 if what == "ice" else 0.25
				when = absf(x) * 0.5
			_:
				var b := TAU * i / n
				at = Vector3(cos(b), 0.0, sin(b)) * 0.98
				way = (Vector3.UP * 1.0 + Vector3(cos(b), 0.0, sin(b)) * 0.5).normalized()
				when = 0.4 * r.b
		var z := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.BACK).normalized().rotated(way, a)
		out.append([Transform3D(Basis(way.cross(z) * fat, way * tall, z * fat * (0.75 + 0.5 * q.b)), at), when])
	return out


static func _mesh(n: String) -> Mesh:
	if _meshes.has(n):
		return _meshes[n]
	var out: Mesh
	match n:
		"quad":
			var q := QuadMesh.new()
			q.size = Vector2.ONE
			out = q
		"tube":
			# 56 along, 8 round; the places are made in the shader from UV
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for v in 57:
				for u in 9:
					st.set_uv(Vector2(u / 8.0, v / 56.0))
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(cos(u / 8.0 * TAU) * 0.05, v / 56.0, sin(u / 8.0 * TAU) * 0.05))
			for v in 56:
				for u in 8:
					var a := v * 9 + u
					for ix: int in [a, a + 1, a + 9, a + 1, a + 10, a + 9]:
						st.add_index(ix)
			out = st.commit()
		"ice":
			out = _prism(6, [[0.0, 0.42], [0.12, 0.50], [0.68, 0.40], [1.0, 0.0]], 0.0)
		_:
			out = _prism(6, [[0.0, 0.50], [0.22, 0.56], [0.55, 0.44], [0.86, 0.27], [1.0, 0.0]], 0.16)
	_meshes[n] = out
	return out


## A faceted spike of `sides`, rings [[height, radius], ...]; `rough` shoves its corners about.
static func _prism(sides: int, rings: Array, rough: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(k: int, s: int) -> Vector3:
		var a := TAU * (s % sides) / sides + k * 0.35 * signf(rough)
		var j := VoxelVolume.hash3(k, s % sides, 7) - 0.5
		var j2 := VoxelVolume.hash3(k, s % sides, 11) - 0.5
		var r := float(rings[k][1]) * (1.0 + j * rough * 3.0)
		return Vector3(cos(a) * r, float(rings[k][0]) + j2 * rough * (0.0 if k == 0 else 0.7), sin(a) * r)
	for k in rings.size() - 1:
		for s in sides:
			for v: Vector3 in [at.call(k, s), at.call(k + 1, s), at.call(k, s + 1), at.call(k, s + 1), at.call(k + 1, s), at.call(k + 1, s + 1)]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()
