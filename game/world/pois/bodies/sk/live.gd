extends RefCounted
## What moves at SK's places and is no voxel: steam, water that climbs, its drops, what hot air shows. Main thread, cheap, bars nobody.

const Shapes := preload("res://world/pois/bodies/sk/shapes.gd")


static func shade(id: String) -> Color:
	return Color(String((PoiStyle._json(Shapes.SHADES).get("live", {}) as Dictionary).get(id, "white")))


## A plume `high` metres, `wide` at its foot: the valley's chimney smoke (voxel_smoke.gdshader), in its own tint.
static func steam(high: float, wide: float, tint: String) -> Node3D:
	const PUFFS := 22
	var card := QuadMesh.new()
	card.size = Vector2.ONE * wide * 1.3
	var sm := ShaderMaterial.new()
	sm.shader = load("res://world/grammar/voxel_smoke.gdshader")
	sm.set_shader_parameter(&"rise", high)
	sm.set_shader_parameter(&"tint", shade(tint))
	card.material = sm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = card
	mm.instance_count = PUFFS
	for k in PUFFS:
		mm.set_instance_transform(k, Transform3D.IDENTITY)
		mm.set_instance_custom_data(k, Color(float(k) / float(PUFFS), 1.0, VoxelVolume.hash3(k, 13, 5), VoxelVolume.hash3(k, 17, 5)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-10, -1, -10), Vector3(20, high + 6.0, 20))
	return mi


## A rope of water from the pool up to `high`: a twisted sheet, its streaks running upwards (rising_water.gdshader).
static func rising(high: float, rad: float, phase: float, swing: float) -> Node3D:
	const SIDES := 12
	const ROWS := 28
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for j in ROWS + 1:
		var t := float(j) / float(ROWS)
		var k := rad * (0.50 + 0.80 * pow(absf(t * 2.0 - 1.0), 2.2))
		var a := phase + t * TAU * 1.2
		var ce := Vector3(cos(a) * swing * sin(PI * t), high * t, sin(a) * swing * sin(PI * t))
		for s in SIDES + 1:
			var b := TAU * float(s) / float(SIDES) + t * 4.0
			var out := Vector3(cos(b), 0, sin(b))
			v.append(ce + out * k * (0.80 + 0.28 * float(posmod(s, 2))))
			n.append(out)
			uv.append(Vector2(float(s) / float(SIDES), t))
	for j in ROWS:
		for s in SIDES:
			var o := j * (SIDES + 1) + s
			ix.append_array(PackedInt32Array([o, o + SIDES + 1, o + 1, o + 1, o + SIDES + 1, o + SIDES + 2]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/rising_water.gdshader")
	mat.set_shader_parameter(&"high", high)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Drops that fall upwards round the rope, slow at first.
static func drops(high: float, wide: float) -> Node3D:
	var bead := BoxMesh.new()
	bead.size = Vector3(0.035, 0.11, 0.035)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(shade("drop"), 0.75)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.roughness = 0.1
	bead.material = bm
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_height = 0.2
	pm.emission_ring_radius = wide
	pm.emission_ring_inner_radius = 0.5
	pm.direction = Vector3.UP
	pm.spread = 4.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.4
	var life := 2.6
	pm.gravity = Vector3(0, 2.0 * (high - life) / (life * life), 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.5
	var gp := GPUParticles3D.new()
	gp.amount = 90
	gp.lifetime = life
	gp.preprocess = life
	gp.process_material = pm
	gp.draw_pass_1 = bead
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.visibility_aabb = AABB(Vector3(-wide - 1.0, -0.5, -wide - 1.0), Vector3(wide * 2.0 + 2.0, high + 3.0, wide * 2.0 + 2.0))
	gp.visibility_range_end = 120.0
	return gp


## The likeness of a thing in hot air: upright, lifted off the ground, and once more on its head below (mirage_image.gdshader).
static func likeness(mesh: Mesh) -> Node3D:
	var n := Node3D.new()
	n.set_script(load("res://world/pois/bodies/sk/mirage_hours.gd"))
	for down: float in [0.0, 1.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/mirage_image.gdshader")
		mat.set_shader_parameter(&"down", down)
		for s in mesh.get_surface_count():
			mi.set_surface_override_material(s, mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	return n
