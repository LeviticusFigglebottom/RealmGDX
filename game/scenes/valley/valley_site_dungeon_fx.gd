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
	var zzt := Time.get_ticks_usec()
	name = "SiteFx"
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:26")
	var an: Dictionary = built.get("anchors", {})
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:27")
	var field := VoxelFlameField.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:28")
	add_child(field)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:29")
	if mood.has("flame"):                  # a light that is not an honest fire
		var c := Color.html(String(mood.flame))
		var fm := (field.multimesh.mesh as BoxMesh).material as ShaderMaterial
		fm.set_shader_parameter(&"heat_a", Vector3(c.r, c.g, c.b).lerp(Vector3.ONE, 0.45) * 1.2)
		fm.set_shader_parameter(&"heat_b", Vector3(c.r, c.g, c.b) * 1.15)
		fm.set_shader_parameter(&"heat_c", Vector3(c.r * c.r, c.g * c.g, c.b * c.b) * 0.8)
		fm.set_shader_parameter(&"heat_d", Vector3(c.r * c.r, c.g * c.g, c.b * c.b) * 0.2)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:36")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:37")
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
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:50")
	for p: Vector3 in an.get("shaft", []):
		_shaft((p + off) * S, float((built.volume as VoxelVolume).get_size().y) * S)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:52")
	for p: Vector3 in an.get("spout", []):
		_spout((p + off) * S)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:54")
	for p: Vector3 in an.get("steam", []) + an.get("vents", []):
		_steam((p + off) * S)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:56")
	_cloths(an.get("cloths", []), off)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:57")
	_nets(an.get("nets", []), off)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:58")
	_chains(an.get("chains", []), off)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:59")
	var air: Array = mood.get("air", [])
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd setup:60")
	if air.size() == 3:
		_air = _air_of(String(air[0]), Color.html(String(air[1])), int(air[2]))
		add_child(_air)


static var _soft := {}                 # cloth / web materials, the quad grid, the link: one of each for every level


static func _soft_mat(kind: int) -> ShaderMaterial:
	var zzt := Time.get_ticks_usec()
	if not _soft.has(kind):
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/valley/dungeon_soft.gdshader")
		m.set_shader_parameter(&"kind", kind)
		_soft[kind] = m
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _soft_mat:74")
	return _soft[kind]


func _hang_all(what: String, mesh: Mesh, mat: Material, xfs: Array, dyes: Array) -> void:
	var zzt := Time.get_ticks_usec()
	if xfs.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:80")
	var mm := MultiMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:81")
	mm.transform_format = MultiMesh.TRANSFORM_3D
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:82")
	mm.use_custom_data = true
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:83")
	mm.use_colors = true
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:84")
	mm.mesh = mesh
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:85")
	mm.instance_count = xfs.size()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:86")
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, dyes[i] if i < dyes.size() else Color.WHITE)
		var p: Vector3 = (xfs[i] as Transform3D).origin
		var s := roundi(p.x * 16.0) * 131 + roundi(p.z * 16.0)
		mm.set_instance_custom_data(i, Color(VoxelVolume.hash3(s, 1, 3), VoxelVolume.hash3(s, 2, 3), VoxelVolume.hash3(s, 3, 3), VoxelVolume.hash3(s, 4, 3)))
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:92")
	var mi := MultiMeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:93")
	mi.name = what
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:94")
	mi.multimesh = mm
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:95")
	mi.material_override = mat
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:96")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _hang_all:97")
	add_child(mi)


## Banners: a cloth on its rod, falling in folds and stirred by the air of the place.
func _cloths(list: Array, off: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	if not _soft.has("cloth"):
		var q := PlaneMesh.new()
		q.orientation = PlaneMesh.FACE_Z
		q.size = Vector2.ONE
		q.subdivide_width = 11
		q.subdivide_depth = 13
		_soft["cloth"] = q
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cloths:109")
	var xfs: Array = []
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cloths:110")
	var dyes: Array = []
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cloths:111")
	for c: Dictionary in list:
		var out: Vector3 = c.out
		var side := Vector3.UP.cross(out)
		xfs.append(Transform3D(Basis(side * float(c.w) * S, Vector3.UP * float(c.h) * S, out), ((c.pos as Vector3) + off - Vector3.UP * float(c.h) * 0.5) * S))
		dyes.append(Color(c.dye))
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cloths:116")
	_hang_all("Cloths", _soft["cloth"], _soft_mat(0), xfs, dyes)


## Webs: three sheets across a corner, one under another, each leaning its own way.
func _nets(list: Array, off: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _nets:135")
	var xfs: Array = []
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _nets:136")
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
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _nets:146")
	_hang_all("Webs", _soft["net"], _soft_mat(1), xfs, [])


## Chains: iron links, every second one turned a quarter.
func _chains(list: Array, off: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _chains:163")
	var xfs: Array = []
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _chains:164")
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
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _chains:174")
	_hang_all("Chains", _soft["link"], _soft["iron"], xfs, [])


## Takes a light of the level: a fire's is stirred each frame.
func add_light(o: OmniLight3D, kind: String) -> void:
	var zzt := Time.get_ticks_usec()
	o.set_meta(&"kind", kind)         # (SitePostsLive puts a level's fires out)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd add_light:180")
	add_child(o)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd add_light:181")
	if kind in FIRE_KINDS:
		_fires.append([o, o.light_energy, RealmRng.draw_f01(1, roundi(o.position.x * 16.0) * 4099 + roundi(o.position.z * 16.0), RealmRng.STREAM_FIRE_SPREAD, 7, 0) * TAU])


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_t += dt
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _process:187")
	var cam := get_viewport().get_camera_3d()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _process:188")
	if cam == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _process:190")
	var eye := cam.global_position
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _process:191")
	if _air != null:
		_air.global_position = eye
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _process:193")
	for f: Array in _fires:
		var o: OmniLight3D = f[0]
		if o.global_position.distance_squared_to(eye) > 900.0:
			continue
		var ph: float = f[2]
		o.light_energy = float(f[1]) * (1.0 + 0.10 * sin(_t * 9.1 + ph) + 0.07 * sin(_t * 17.3 + ph * 2.0))


## Daylight through a hole in the roof: a soft standing beam and a lamp from above, brightest on the floor.
func _shaft(foot: Vector3, top_y: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _beam_shader == null:
		_beam_shader = Shader.new()
		_beam_shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;\n" \
			+ "uniform vec3 tint : source_color = vec3(0.8, 0.88, 0.9);\nvarying float h;\nvoid vertex() { h = UV.y; }\n" \
			+ "void fragment() {\n\tfloat rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);\n" \
			+ "\tALBEDO = tint * rim * (0.055 + 0.075 * (1.0 - h));\n}\n"
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:209")
	var h := top_y - foot.y
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:210")
	var cyl := CylinderMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:211")
	cyl.top_radius = 0.42
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:212")
	cyl.bottom_radius = 0.95
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:213")
	cyl.height = h
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:214")
	cyl.radial_segments = 20
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:215")
	cyl.cap_top = false
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:216")
	cyl.cap_bottom = false
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:217")
	var m := ShaderMaterial.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:218")
	m.shader = _beam_shader
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:219")
	cyl.material = m
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:220")
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:221")
	mi.mesh = cyl
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:222")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:223")
	mi.position = foot + Vector3(0.0, h * 0.5, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:224")
	mi.rotation.z = 0.06
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:225")
	add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:226")
	var sp := SpotLight3D.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:227")
	sp.position = foot + Vector3(0.0, h - 0.3, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:228")
	sp.rotation.x = -PI * 0.5
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:229")
	sp.light_color = Color(0.86, 0.93, 0.96)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:230")
	sp.light_energy = 9.0
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:231")
	sp.spot_range = h + 2.0
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:232")
	sp.spot_angle = 24.0
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:233")
	sp.spot_angle_attenuation = 0.8
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:234")
	sp.shadow_enabled = false
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _shaft:235")
	add_child(sp)


func _cubes(amount: int, life: float, size: float, col: Color, glow: bool) -> GPUParticles3D:
	var zzt := Time.get_ticks_usec()
	var p := GPUParticles3D.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:240")
	p.amount = amount
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:241")
	p.lifetime = life
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:242")
	p.preprocess = life
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:243")
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:244")
	var box := BoxMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:245")
	box.size = Vector3.ONE * size
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:246")
	var m := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:247")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:248")
	m.vertex_color_use_as_albedo = true
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:249")
	m.albedo_color = col
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:250")
	box.material = m
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:251")
	p.draw_pass_1 = box
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _cubes:252")
	return p


static func _swell() -> CurveTexture:
	var zzt := Time.get_ticks_usec()
	var c := Curve.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _swell:257")
	c.add_point(Vector2(0.0, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _swell:258")
	c.add_point(Vector2(0.2, 1.0))
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _swell:259")
	c.add_point(Vector2(0.75, 0.9))
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _swell:260")
	c.add_point(Vector2(1.0, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _swell:261")
	var t := CurveTexture.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _swell:262")
	t.curve = c
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _swell:263")
	return t


func _spout(at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var p := _cubes(46, 0.62, 0.045, Color(0.42, 0.52, 0.46), false)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:268")
	var pm := ParticleProcessMaterial.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:269")
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:270")
	pm.emission_box_extents = Vector3(0.10, 0.02, 0.10)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:271")
	pm.direction = Vector3.DOWN
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:272")
	pm.spread = 6.0
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:273")
	pm.initial_velocity_min = 0.3
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:274")
	pm.initial_velocity_max = 0.7
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:275")
	pm.gravity = Vector3(0.0, -4.2, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:276")
	pm.scale_min = 0.6
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:277")
	pm.scale_max = 1.3
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:278")
	p.process_material = pm
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:279")
	p.position = at
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _spout:280")
	add_child(p)


func _steam(at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var p := _cubes(12, 2.6, 0.034, Color(2.6, 0.8, 0.2), true)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:285")
	var pm := ParticleProcessMaterial.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:286")
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:287")
	pm.emission_sphere_radius = 0.15
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:288")
	pm.direction = Vector3.UP
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:289")
	pm.spread = 14.0
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:290")
	pm.initial_velocity_min = 0.5
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:291")
	pm.initial_velocity_max = 1.2
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:292")
	pm.gravity = Vector3(0.0, 0.2, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:293")
	pm.scale_min = 0.4
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:294")
	pm.scale_max = 1.0
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:295")
	pm.scale_curve = _swell()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:296")
	p.process_material = pm
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:297")
	p.position = at
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _steam:298")
	add_child(p)


func _air_of(kind: String, col: Color, amount: int) -> GPUParticles3D:
	var zzt := Time.get_ticks_usec()
	var glow := kind in ["spore", "ember", "mote"]
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:303")
	var size: float = {"dust": 0.012, "spore": 0.022, "ember": 0.026, "mist": 0.016, "mote": 0.02}.get(kind, 0.014)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:304")
	var gain: float = {"spore": 1.5, "ember": 2.6, "mote": 1.8}.get(kind, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:305")
	var p := _cubes(amount, 9.0, size, Color(col.r * gain, col.g * gain, col.b * gain), glow)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:306")
	p.name = "Air"
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:307")
	p.local_coords = false
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:308")
	p.visibility_aabb = AABB(-AIR_BOX, AIR_BOX * 2.0)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:309")
	var pm := ParticleProcessMaterial.new()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:310")
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:311")
	pm.emission_box_extents = AIR_BOX * 0.5
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:312")
	pm.direction = Vector3.UP
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:313")
	pm.spread = 180.0 if kind != "ember" else 40.0
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:314")
	pm.initial_velocity_min = 0.02
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:315")
	pm.initial_velocity_max = 0.10 if kind != "ember" else 0.45
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:316")
	pm.gravity = Vector3(0.0, {"ember": 0.12, "spore": 0.015, "mote": 0.02}.get(kind, -0.008), 0.0)
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:317")
	pm.turbulence_enabled = true
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:318")
	pm.turbulence_noise_scale = 3.0
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:319")
	pm.turbulence_influence_min = 0.02
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:320")
	pm.turbulence_influence_max = 0.07
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:321")
	pm.scale_min = 0.5
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:322")
	pm.scale_max = 1.2
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:323")
	pm.scale_curve = _swell()
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:324")
	p.process_material = pm
	zzt = LoadTrace.zz(zzt, "valley_site_dungeon_fx.gd _air_of:325")
	return p
