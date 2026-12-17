class_name MatterView
extends Node3D
## The look of a live MatterRegion, using the game's rendering conventions (slice.gd):
##   - solid cells: VoxelVolume.build_mesh chunks with res://shaders/voxel.gdshader, surface "glow" with
##     voxel_glow.gdshader (hot shades registered by MatterRegistry glow like embers);
##   - liquids: MatterSim.build_liquid_mesh with matter/shaders/matter_liquid.gdshader (charged water flickers);
##   - gases: MatterSim.build_gas_mesh, surface "blend" (smoke, steam, mist) with matter_gas.gdshader,
##     surface "add" (flames, ember motes) with matter_gas_add.gdshader -- steam is a real gas, not a decal;
##   - fire light: up to FIRE_LIGHTS OmniLights tuned from LightPool.LOOK[FIRE], placed on the sim's hottest
##     spots (MatterSim.get_lights), flickering like the pool's fires;
##   - embers: one GPUParticles3D emitter that follows the biggest fire (slice.gd `_particles` look);
##   - arcs: MatterActors.arc -> a jagged ImmediateMesh bolt for 0.12 s; MagicSystem bolts -> a glowing mote
##     along bolt_moved, a flash on impact, a hand glow on `tell`.
## Remeshing is time-budgeted by MatterRegion.pump_remesh (remesh_ms / fluid_ms), nearest chunks first.
## Usage: var v := MatterView.new(); add_child(v); v.bind(region); v.watch_actors(actors); v.watch_magic(magic)
## then v.update(camera_pos, delta) each frame (or let _process do it with `auto = true`).

const FIRE_LIGHTS := 6
const ARC_LIFE_S := 0.12

var region: MatterRegion = null
var auto := true
var mat_voxel: ShaderMaterial
var mat_glow: ShaderMaterial
var mat_liquid: ShaderMaterial
var mat_gas: ShaderMaterial
var mat_gas_add: ShaderMaterial
var stats := {}

var _voxel := {}     # chunk -> MeshInstance3D
var _fluid := {}     # chunk -> MeshInstance3D (liquid + gas surfaces)
var _lights: Array[OmniLight3D] = []
var _embers: GPUParticles3D
var _arcs: Array = []   # [MeshInstance3D, age]
var _bolts := {}        # bolt id -> MeshInstance3D
var _time := 0.0
var _rng := RealmRng.Cursor.new(1, 0, RealmRng.STREAM_MAG_SURGE, RealmRng.hash_string("matter_view"))


func _init() -> void:
	mat_voxel = _shader("res://shaders/voxel.gdshader")
	mat_glow = _shader("res://shaders/voxel_glow.gdshader")
	mat_liquid = _shader("res://matter/shaders/matter_liquid.gdshader")
	mat_gas = _shader("res://matter/shaders/matter_gas.gdshader")
	mat_gas_add = _shader("res://matter/shaders/matter_gas_add.gdshader")


func _shader(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


## Builds every chunk once (call after MatterRegion.create_*), then keeps them current through update().
func bind(r: MatterRegion) -> void:
	region = r
	var off := _off()
	var g: Vector2i = region.sim.get_chunk_grid()
	var meshes := _wants_chunk_meshes()   # P1 perf: a subclass drawing its own tiles skips 56 unused meshes
	for c in g.x * g.y:
		var rc := region.chunk_rect(c)
		if meshes:
			_set_voxel(c, region.volume.build_mesh(rc.position, rc.end, region.voxel_m, off))
		_build_fluid(c, rc)
	region.sim.take_dirty_chunks()
	region.sim.take_fluid_chunks()
	var look: Dictionary = LightPool.LOOK[LightPool.Kind.FIRE]
	for i in FIRE_LIGHTS:
		var o := OmniLight3D.new()
		o.light_color = look.color
		o.omni_range = look.range
		o.omni_attenuation = look.atten
		o.light_size = look.size
		o.light_specular = look.specular
		o.shadow_enabled = i == 0
		o.visible = false
		add_child(o)
		_lights.append(o)
	_embers = _make_embers()


## Whether bind() meshes every chunk for _set_voxel (a subclass drawing the region its own way says false).
func _wants_chunk_meshes() -> bool:
	return true


func watch_actors(actors: MatterActors) -> void:
	actors.arc.connect(add_arc)


func watch_magic(magic: Object) -> void:
	magic.bolt_moved.connect(_on_bolt)
	magic.impact.connect(func(_a: int, _s: String, p: Vector3, _h: int, sub: String) -> void: _flash(p, sub))
	magic.tell.connect(func(_k: StringName, p: Vector3, sub: String) -> void: _flash(p, sub, 0.4))


func _off() -> Vector3:
	return Vector3(region.origin) + region.voxel_offset


func _process(delta: float) -> void:
	if auto and region != null:
		var cam := get_viewport().get_camera_3d()
		update(cam.global_position if cam else Vector3.ZERO, delta)


func update(eye: Vector3, delta: float) -> void:
	_time += delta
	var off := _off()
	stats = region.pump_remesh(eye,
		func(c: int, rc: Rect2i) -> void: _set_voxel(c, region.volume.build_mesh(rc.position, rc.end, region.voxel_m, off)),
		func(c: int, rc: Rect2i) -> void: _build_fluid(c, rc))
	_update_fire()
	for i in range(_arcs.size() - 1, -1, -1):
		_arcs[i][1] += delta
		if _arcs[i][1] > ARC_LIFE_S:
			_arcs[i][0].queue_free()
			_arcs.remove_at(i)


func _set_voxel(c: int, mesh: ArrayMesh) -> void:
	var mi: MeshInstance3D = _voxel.get(c)
	if mesh.get_surface_count() == 0:
		if mi:
			mi.queue_free()
			_voxel.erase(c)
		return
	if mi == null:
		mi = MeshInstance3D.new()
		add_child(mi)
		_voxel[c] = mi
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, mat_glow if mesh.surface_get_name(i) == "glow" else mat_voxel)


func _build_fluid(c: int, _rc: Rect2i) -> void:
	var off := _off()
	var liq: ArrayMesh = region.sim.build_liquid_mesh(c, region.voxel_m, off)
	var gas: ArrayMesh = region.sim.build_gas_mesh(c, region.voxel_m, off)
	var mi: MeshInstance3D = _fluid.get(c)
	if liq.get_surface_count() + gas.get_surface_count() == 0:
		if mi:
			mi.queue_free()
			_fluid.erase(c)
		return
	if mi == null:
		mi = MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_fluid[c] = mi
	# one mesh holding both: liquid surfaces then gas surfaces
	var m := ArrayMesh.new()
	var mats := []
	for src: ArrayMesh in [liq, gas]:
		for i in src.get_surface_count():
			m.add_surface_from_arrays(src.surface_get_primitive_type(i), src.surface_get_arrays(i))
			var n := src.surface_get_name(i)
			mats.append(mat_liquid if src == liq else (mat_gas_add if n == "add" else mat_gas))
	mi.mesh = m
	for i in mats.size():
		mi.set_surface_override_material(i, mats[i])


func _update_fire() -> void:
	var look: Dictionary = LightPool.LOOK[LightPool.Kind.FIRE]
	var spots: Array = region.hot_spots(FIRE_LIGHTS)
	for i in _lights.size():
		var o := _lights[i]
		if i < spots.size():
			var s: Dictionary = spots[i]
			o.visible = true
			o.position = s.pos + Vector3(0, 0.25, 0)
			var col: Color = s.color
			o.light_color = look.color.lerp(col, 0.35)
			var fl := 1.0 + float(look.flicker) * (sin(_time * 13.0 + i * 2.1) * 0.6 + sin(_time * 23.7 + i) * 0.4)
			o.light_energy = clampf(float(s.w), 0.2, 2.0) * float(look.energy) * fl
		else:
			o.visible = false
	_embers.emitting = not spots.is_empty()
	if not spots.is_empty():
		_embers.position = spots[0].pos


func _make_embers() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 2.2
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.6
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0.15, 0.35, 0.0)
	pm.turbulence_enabled = true
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.75, 0.3, 1.0) * 3.0)
	ramp.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * region.voxel_m * 0.5
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	p.draw_pass_1 = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p


func add_arc(from: Vector3, to: Vector3) -> void:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var n := 7
	var side := (to - from).cross(Vector3.UP).normalized()
	if side == Vector3.ZERO:
		side = Vector3.RIGHT
	for k in n + 1:
		var t := float(k) / n
		var jit := 0.0 if k == 0 or k == n else _rng.next_range(-0.08, 0.08)
		im.surface_add_vertex(from.lerp(to, t) + side * jit + Vector3.UP * _rng.next_range(-0.04, 0.04) * float(k % n != 0))
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.7, 0.85, 1.0) * 4.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_arcs.append([mi, 0.0])


func _color_of(substance: String) -> Color:
	if region.registry and region.registry.has(substance):
		var c: Color = region.registry.props(substance).get("color", Color(1, 0.8, 0.5))
		return Color(c.r, c.g, c.b)
	return Color(1.0, 0.8, 0.5)


func _on_bolt(id: int, _from: Vector3, to: Vector3, substance: String) -> void:
	var mi: MeshInstance3D = _bolts.get(id)
	if mi == null:
		mi = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.07
		s.height = 0.14
		mi.mesh = s
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = _color_of(substance) * 3.0
		mi.material_override = m
		add_child(mi)
		_bolts[id] = mi
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if is_instance_valid(mi):
				mi.queue_free()
			_bolts.erase(id))
	mi.position = to


func _flash(p: Vector3, substance: String, scale := 1.0) -> void:
	var o := OmniLight3D.new()
	o.light_color = _color_of(substance)
	o.light_energy = 3.0 * scale
	o.omni_range = 4.0 * scale
	o.position = p
	add_child(o)
	var tw := create_tween()
	tw.tween_property(o, "light_energy", 0.0, 0.35)
	tw.tween_callback(o.queue_free)
