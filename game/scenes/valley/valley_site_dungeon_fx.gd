class_name ValleySiteDungeonFx
extends Node3D
## What moves in a site dungeon level: flames on its torches, bowls, hearths and candles (one MultiMesh, VoxelFlameField),
## daylight standing in the shafts where the roof fell in, water falling from the culverts, steam and sparks over the
## vents, and what hangs in the air (dust, spores, mist, embers; the kind's mood, themes/.../moods.json `air`) round the
## camera. Built from the level's light anchors; nothing here casts a shadow or touches the simulation.
## The lights themselves are SiteDungeonLights'; flicker() moves the fires' energy a little, as fire does.

const S := 1.0 / 16.0
const AIR_BOX := Vector3(14.0, 5.0, 14.0)
const MAX_FLAMES := 120
## anchor kind -> [flame size, cubes, lift in voxels]
const FLAME := {"bowls": [1.35, 16, 0.0], "braziers": [0.8, 11, 0.0], "torches": [0.55, 9, 0.0], "hearth": [1.05, 14, 0.0], "candles": [0.24, 4, 0.6]}
const FIRE_KINDS := ["bowls", "braziers", "torches", "hearth", "candles", "wisps", "vents", "lava"]

var _fires: Array = []                # [OmniLight3D, base energy, phase]
var _air: GPUParticles3D
var _t := 0.0

static var _beam_shader: Shader


## `built`: the level; `off`: its local offset (voxels); `mood`: SiteDungeonPlanner.mood of its kind.
func setup(built: Dictionary, off: Vector3, mood: Dictionary) -> void:
	name = "SiteFx"
	var an: Dictionary = built.get("anchors", {})
	var field := VoxelFlameField.new()
	add_child(field)
	if mood.has("flame"):                  # a light that is not an honest fire
		var c := Color.html(String(mood.flame))
		var fm := (field.multimesh.mesh as BoxMesh).material as ShaderMaterial
		fm.set_shader_parameter(&"heat_a", Vector3(c.r, c.g, c.b).lerp(Vector3.ONE, 0.45) * 1.2)
		fm.set_shader_parameter(&"heat_b", Vector3(c.r, c.g, c.b) * 1.15)
		fm.set_shader_parameter(&"heat_c", Vector3(c.r * c.r, c.g * c.g, c.b * c.b) * 0.8)
		fm.set_shader_parameter(&"heat_d", Vector3(c.r * c.r, c.g * c.g, c.b * c.b) * 0.2)
	var n := 0
	for k: String in FLAME:
		var f: Array = FLAME[k]
		for p_v: Variant in an.get(k, []):
			if n >= MAX_FLAMES or not (p_v is Vector3 or p_v is Vector3i):
				break
			var fl := VoxelFlame.new()
			fl.size = float(f[0])
			fl.cubes = int(f[1])
			fl.voxel = S
			fl.position = (Vector3(p_v) + off + Vector3(0.0, float(f[2]) - 0.5, 0.0)) * S
			fl.field = field
			add_child(fl)
			n += 1
	for p: Vector3 in an.get("shaft", []):
		_shaft((p + off) * S, float((built.volume as VoxelVolume).get_size().y) * S)
	for q: Dictionary in an.get("rays", []):
		_ray(((q.foot as Vector3) + off) * S, float(q.r) * S, float(q.high) * S, float(q.lean))
	for p: Vector3 in an.get("crater", []):
		_open_roof((p + off) * S, float((built.volume as VoxelVolume).get_size().y) * S)
	for p: Vector3 in an.get("spout", []):
		_spout((p + off) * S)
	for p: Vector3 in an.get("steam", []) + an.get("vents", []):
		_steam((p + off) * S)
	_cloths(an.get("cloths", []), off)
	_nets(an.get("nets", []), off)
	_chains(an.get("chains", []), off)
	var air: Array = mood.get("air", [])
	if air.size() == 3:
		_air = _air_of(String(air[0]), Color.html(String(air[1])), int(air[2]))
		add_child(_air)


static var _soft := {}                 # cloth / web materials, the quad grid, the link: one of each for every level


static func _soft_mat(kind: int) -> ShaderMaterial:
	if not _soft.has(kind):
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/valley/dungeon_soft.gdshader")
		m.set_shader_parameter(&"kind", kind)
		_soft[kind] = m
	return _soft[kind]


func _hang_all(what: String, mesh: Mesh, mat: Material, xfs: Array, dyes: Array) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, dyes[i] if i < dyes.size() else Color.WHITE)
		var p: Vector3 = (xfs[i] as Transform3D).origin
		var s := roundi(p.x * 16.0) * 131 + roundi(p.z * 16.0)
		mm.set_instance_custom_data(i, Color(VoxelVolume.hash3(s, 1, 3), VoxelVolume.hash3(s, 2, 3), VoxelVolume.hash3(s, 3, 3), VoxelVolume.hash3(s, 4, 3)))
	var mi := MultiMeshInstance3D.new()
	mi.name = what
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Banners: a cloth on its rod, falling in folds and stirred by the air of the place.
func _cloths(list: Array, off: Vector3) -> void:
	if not _soft.has("cloth"):
		var q := PlaneMesh.new()
		q.orientation = PlaneMesh.FACE_Z
		q.size = Vector2.ONE
		q.subdivide_width = 11
		q.subdivide_depth = 13
		_soft["cloth"] = q
	var xfs: Array = []
	var dyes: Array = []
	for c: Dictionary in list:
		var out: Vector3 = c.out
		var side := Vector3.UP.cross(out)
		xfs.append(Transform3D(Basis(side * float(c.w) * S, Vector3.UP * float(c.h) * S, out), ((c.pos as Vector3) + off - Vector3.UP * float(c.h) * 0.5) * S))
		dyes.append(Color(c.dye))
	_hang_all("Cloths", _soft["cloth"], _soft_mat(0), xfs, dyes)


## Webs: three sheets across a corner, one under another, each leaning its own way.
func _nets(list: Array, off: Vector3) -> void:
	if not _soft.has("net"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for y in 7:
			for x in 7:
				st.set_uv(Vector2(x, y) / 6.0)
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(x / 6.0, y / 6.0, 0.0))
		for y in 6:
			for x in 6:
				var a := y * 7 + x
				for i: int in [a, a + 1, a + 7, a + 1, a + 8, a + 7]:
					st.add_index(i)
		_soft["net"] = st.commit()
	var xfs: Array = []
	for w: Dictionary in list:
		var ax := Vector3(float(w.x), 0.0, 0.0)
		var az := Vector3(0.0, 0.0, float(w.z))
		var at := ((w.pos as Vector3) + off) * S
		for k in 3:
			var big := 1.35 - 0.3 * k
			var dip := 0.25 + 0.22 * k
			var x := (ax - Vector3.UP * dip).normalized() * big
			var z := (az - Vector3.UP * (0.62 - dip * 0.6)).normalized() * big
			xfs.append(Transform3D(Basis(x, z, x.cross(z).normalized()), at + Vector3.UP * (0.16 - 0.22 * k)))
	_hang_all("Webs", _soft["net"], _soft_mat(1), xfs, [])


## Chains: iron links, every second one turned a quarter.
func _chains(list: Array, off: Vector3) -> void:
	if not _soft.has("link"):
		var t := TorusMesh.new()
		t.inner_radius = 0.016
		t.outer_radius = 0.031
		t.rings = 10
		t.ring_segments = 5
		_soft["link"] = t
		var im := StandardMaterial3D.new()
		im.albedo_color = Color(0.16, 0.15, 0.15)
		im.metallic = 0.65
		im.roughness = 0.6
		_soft["iron"] = im
	var xfs: Array = []
	for c: Dictionary in list:
		var a := ((c.a as Vector3) + off) * S
		var b := ((c.b as Vector3) + off) * S
		var n := maxi(1, roundi(a.distance_to(b) / 0.058))
		var up := (b - a).normalized()
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()
		for i in n:
			var s := side.rotated(up, PI * 0.5 * (i % 2))
			# the torus lies in its own xz plane: long along the chain, narrow across it
			xfs.append(Transform3D(Basis(up * 1.35, s, up.cross(s) * 0.8), a.lerp(b, (i + 0.5) / n)))
	_hang_all("Chains", _soft["link"], _soft["iron"], xfs, [])


## Takes a light of the level: a fire's is stirred each frame.
func add_light(o: OmniLight3D, kind: String) -> void:
	o.set_meta(&"kind", kind)         # (SitePostsLive puts a level's fires out)
	add_child(o)
	if kind in FIRE_KINDS:
		_fires.append([o, o.light_energy, RealmRng.draw_f01(1, roundi(o.position.x * 16.0) * 4099 + roundi(o.position.z * 16.0), RealmRng.STREAM_FIRE_SPREAD, 7, 0) * TAU])


func _process(dt: float) -> void:
	_t += dt
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	if _air != null:
		_air.global_position = eye
	for f: Array in _fires:
		var o: OmniLight3D = f[0]
		if o.global_position.distance_squared_to(eye) > 900.0:
			continue
		var ph: float = f[2]
		o.light_energy = float(f[1]) * (1.0 + 0.10 * sin(_t * 9.1 + ph) + 0.07 * sin(_t * 17.3 + ph * 2.0))


## Daylight through a hole in the roof: a soft standing beam and a lamp from above, brightest on the floor.
static func _shaft_shader() -> void:
	_beam_shader = Shader.new()
	_beam_shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;\n" \
		+ "uniform vec3 tint : source_color = vec3(0.8, 0.88, 0.9);\nvarying float h;\nvoid vertex() { h = UV.y; }\n" \
		+ "void fragment() {\n\tfloat rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);\n" \
		+ "\tALBEDO = tint * rim * (0.055 + 0.075 * (1.0 - h));\n}\n"


func _shaft(foot: Vector3, top_y: float) -> void:
	if _beam_shader == null:
		_shaft_shader()
	var h := top_y - foot.y
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.42
	cyl.bottom_radius = 0.95
	cyl.height = h
	cyl.radial_segments = 20
	cyl.cap_top = false
	cyl.cap_bottom = false
	var m := ShaderMaterial.new()
	m.shader = _beam_shader
	cyl.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = foot + Vector3(0.0, h * 0.5, 0.0)
	mi.rotation.z = 0.06
	add_child(mi)
	var sp := SpotLight3D.new()
	sp.position = foot + Vector3(0.0, h - 0.3, 0.0)
	sp.rotation.x = -PI * 0.5
	sp.light_color = Color(0.86, 0.93, 0.96)
	sp.light_energy = 9.0
	sp.spot_range = h + 2.0
	sp.spot_angle = 24.0
	sp.spot_angle_attenuation = 0.8
	sp.shadow_enabled = false
	add_child(sp)


## Day through a broken roof: one leaning body of light as wide as the hole, dust turning in it, and the sun's patch on the floor.
func _ray(foot: Vector3, r: float, high: float, lean: float) -> void:
	if _beam_shader == null:
		_shaft_shader()
	for k: float in [1.0, 0.62]:                                 # (two, one in the other: it is denser in the middle)
		var cyl := CylinderMesh.new()
		cyl.top_radius = r * 0.8 * k
		cyl.bottom_radius = r * 1.05 * k
		cyl.height = high / cos(lean) + r
		cyl.radial_segments = 24
		cyl.cap_top = false
		cyl.cap_bottom = false
		var m := ShaderMaterial.new()
		m.shader = _beam_shader
		m.set_shader_parameter(&"tint", Color(1.0, 0.93, 0.8))
		cyl.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = cyl
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation.z = lean
		mi.position = foot + Basis(Vector3.BACK, lean) * Vector3(0.0, high * 0.5 / cos(lean), 0.0)
		add_child(mi)
	var sp := SpotLight3D.new()
	sp.position = foot + Basis(Vector3.BACK, lean) * Vector3(0.0, (high - 0.4) / cos(lean), 0.0)
	sp.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	sp.basis = Basis(Vector3.BACK, lean) * sp.basis
	sp.light_color = Color(1.0, 0.94, 0.82)
	sp.light_energy = 16.0
	sp.spot_range = high * 1.5
	sp.spot_angle = rad_to_deg(atan2(r * 1.05, high)) + 3.0
	sp.spot_angle_attenuation = 0.35
	sp.shadow_enabled = true
	add_child(sp)
	var p := _cubes(90, 11.0, 0.011, Color(1.5, 1.38, 1.15), true)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(r * 0.8, high * 0.45, r * 0.8)
	pm.direction = Vector3.DOWN
	pm.spread = 180.0
	pm.initial_velocity_min = 0.01
	pm.initial_velocity_max = 0.07
	pm.gravity = Vector3(0.0, -0.006, 0.0)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.scale_curve = _swell()
	p.process_material = pm
	p.position = foot + Basis(Vector3.BACK, lean) * Vector3(0.0, high * 0.5, 0.0)
	p.rotation.z = lean
	add_child(p)


const ROOF_AIR_M := 18.0               # from its floor to the sky over it
const ROOF_M := 12.5                   # half the piece of sky that stands over a fallen roof
static var _sky_shader: Shader


## The roof of a roost is gone: day over the hole (blocks of cloud drifting), and its light falling in on the floor.
func _open_roof(at: Vector3, top_y: float) -> void:
	if _sky_shader == null:
		_sky_shader = Shader.new()
		_sky_shader.code = (   # l10n: ok (a shader's code)
			"shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;\n"
			+ "float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\n"
			+ "float n(vec2 p) { vec2 i = floor(p); vec2 f = smoothstep(0.0, 1.0, fract(p)); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }\n"
			+ "void fragment() {\n\tvec2 q = floor(UV * 96.0 + vec2(TIME * 0.6, 0.0)) / 96.0 * 7.0;\n\tfloat c = n(q) * 0.62 + n(q * 2.7) * 0.38;\n"
			+ "\tALBEDO = mix(vec3(0.30, 0.50, 0.78), vec3(0.88, 0.92, 0.96), smoothstep(0.42, 0.62, c));\n}\n")
	var pl := PlaneMesh.new()
	pl.orientation = PlaneMesh.FACE_Y
	pl.size = Vector2.ONE * ROOF_M * 2.0
	var m := ShaderMaterial.new()
	m.shader = _sky_shader
	pl.material = m
	var mi := MeshInstance3D.new()
	mi.name = "OpenRoof"
	mi.mesh = pl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(at.x, top_y + 0.4, at.z)
	add_child(mi)
	var sp := SpotLight3D.new()
	sp.position = Vector3(at.x + 2.0, top_y + 6.0, at.z + 1.5)
	sp.rotation = Vector3(-PI * 0.5 + 0.06, 0.0, 0.08)
	sp.light_color = Color(1.0, 0.96, 0.88)
	# day is as bright under the hole as on the floor: falling off from the lamp, it burned a raised wing white
	sp.light_energy = 3.3
	sp.spot_range = 60.0
	sp.spot_attenuation = 0.0
	sp.spot_angle = 38.0
	sp.spot_angle_attenuation = 1.4
	sp.shadow_enabled = true
	add_child(sp)
	for up: float in [3.0, 9.0]:               # what the lit floor and the sky throw back on the walls
		var day := OmniLight3D.new()
		day.position = Vector3(at.x, top_y - ROOF_AIR_M + up, at.z)
		day.light_color = Color(0.80, 0.87, 0.95) if up > 5.0 else Color(0.93, 0.86, 0.72)
		day.light_energy = 0.8
		day.light_specular = 0.1
		day.omni_range = 34.0
		day.omni_attenuation = 0.0       # they hang in the open air of the hall: what flies past one is lit like the walls
		add_child(day)


func _cubes(amount: int, life: float, size: float, col: Color, glow: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := BoxMesh.new()
	box.size = Vector3.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.vertex_color_use_as_albedo = true
	m.albedo_color = col
	box.material = m
	p.draw_pass_1 = box
	return p


static func _swell() -> CurveTexture:
	var c := Curve.new()
	c.add_point(Vector2(0.0, 0.0))
	c.add_point(Vector2(0.2, 1.0))
	c.add_point(Vector2(0.75, 0.9))
	c.add_point(Vector2(1.0, 0.0))
	var t := CurveTexture.new()
	t.curve = c
	return t


func _spout(at: Vector3) -> void:
	var p := _cubes(46, 0.62, 0.045, Color(0.42, 0.52, 0.46), false)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.10, 0.02, 0.10)
	pm.direction = Vector3.DOWN
	pm.spread = 6.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.7
	pm.gravity = Vector3(0.0, -4.2, 0.0)
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	p.process_material = pm
	p.position = at
	add_child(p)


func _steam(at: Vector3) -> void:
	var p := _cubes(12, 2.6, 0.034, Color(2.6, 0.8, 0.2), true)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.15
	pm.direction = Vector3.UP
	pm.spread = 14.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.2
	pm.gravity = Vector3(0.0, 0.2, 0.0)
	pm.scale_min = 0.4
	pm.scale_max = 1.0
	pm.scale_curve = _swell()
	p.process_material = pm
	p.position = at
	add_child(p)


func _air_of(kind: String, col: Color, amount: int) -> GPUParticles3D:
	var glow := kind in ["spore", "ember", "mote"]
	var size: float = {"dust": 0.012, "spore": 0.022, "ember": 0.026, "mist": 0.016, "mote": 0.02}.get(kind, 0.014)
	var gain: float = {"spore": 1.5, "ember": 2.6, "mote": 1.8}.get(kind, 1.0)
	var p := _cubes(amount, 9.0, size, Color(col.r * gain, col.g * gain, col.b * gain), glow)
	p.name = "Air"
	p.local_coords = false
	p.visibility_aabb = AABB(-AIR_BOX, AIR_BOX * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = AIR_BOX * 0.5
	pm.direction = Vector3.UP
	pm.spread = 180.0 if kind != "ember" else 40.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.10 if kind != "ember" else 0.45
	pm.gravity = Vector3(0.0, {"ember": 0.12, "spore": 0.015, "mote": 0.02}.get(kind, -0.008), 0.0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.07
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pm.scale_curve = _swell()
	p.process_material = pm
	return p
