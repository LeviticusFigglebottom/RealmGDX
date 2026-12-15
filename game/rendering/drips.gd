class_name Drips
extends Node3D
## Water dripping from the ceiling: a bead swells on the wet spot, lets go, falls, and lands with a
## little splash and a ring spreading over the puddle beneath. Each drip keeps its own slow rhythm.

const ACTIVE := 24.0                 # metres
const G := 9.8

## A drop has landed (for its plink).
signal landed(at: Vector3)

var _drips: Array[Dictionary] = []
var _beads: MultiMeshInstance3D
var _rings: MultiMeshInstance3D
var _splash: GPUParticles3D
var _player: Callable
var _rng := RealmRng.Cursor.new(1, 0, RealmRng.STREAM_TRV_WEATHER, RealmRng.hash_string("drips"))


func setup(drips: Array, voxel: float, offset: Vector3, player: Callable) -> void:
	_player = player
	for d: Dictionary in drips:
		var top := ((d.top as Vector3) + offset) * voxel
		var bottom: float = ((d.bottom as float) + offset.y) * voxel
		_drips.append({top = top - Vector3(0, 0.004, 0), bottom = bottom, state = 0, t = _rng.next_range(0.0, 3.0),
				period = _rng.next_range(1.8, 5.5), y = top.y, v = 0.0, ring = -1.0})
	var bead := SphereMesh.new()
	bead.radius = 0.006
	bead.height = 0.016
	bead.radial_segments = 6
	bead.rings = 4
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.55, 0.62, 0.66, 0.65)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.roughness = 0.08
	bm.metallic_specular = 1.0
	bead.material = bm
	_beads = _mm(bead, false)
	var ring := QuadMesh.new()
	ring.size = Vector2(0.3, 0.3)
	ring.orientation = PlaneMesh.FACE_Y
	var rm := ShaderMaterial.new()
	rm.shader = preload("res://shaders/ripple_ring.gdshader")
	ring.material = rm
	_rings = _mm(ring, true)
	_splash = _splash_particles()
	add_child(_splash)


func _mm(mesh: Mesh, custom: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = _drips.size()
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


func _process(delta: float) -> void:
	var eye: Vector3 = _player.call()
	var nb := 0
	var nr := 0
	var bmm := _beads.multimesh
	var rmm := _rings.multimesh
	for d: Dictionary in _drips:
		var top: Vector3 = d.top
		if top.distance_to(eye) > ACTIVE:
			continue
		if d.ring >= 0.0:
			d.ring += delta
			if d.ring > 1.4:
				d.ring = -1.0
			else:
				rmm.set_instance_transform(nr, Transform3D(Basis(), Vector3(top.x, d.bottom + 0.003, top.z)))
				rmm.set_instance_custom_data(nr, Color(d.ring / 1.4, 0, 0, 0))
				nr += 1
		d.t += delta
		if d.state == 0:
			# The bead swells, then hangs heavy for a moment.
			var grow := clampf(d.t / d.period, 0.0, 1.0)
			bmm.set_instance_transform(nb, Transform3D(Basis().scaled(Vector3(0.4 + 0.6 * grow, 0.3 + 0.9 * grow * grow, 0.4 + 0.6 * grow)), top - Vector3(0, 0.006 * grow, 0)))
			nb += 1
			if d.t >= d.period:
				d.state = 1
				d.y = top.y - 0.006
				d.v = 0.0
		else:
			d.v += G * delta
			d.y -= d.v * delta
			if d.y <= d.bottom:
				d.state = 0
				d.t = 0.0
				d.period = _rng.next_range(2.0, 6.0)
				d.ring = 0.0
				_burst(Vector3(top.x, d.bottom + 0.01, top.z))
			else:
				var stretch := 1.0 + minf(d.v * 0.25, 1.4)
				bmm.set_instance_transform(nb, Transform3D(Basis().scaled(Vector3(0.8, stretch, 0.8)), Vector3(top.x, d.y, top.z)))
				nb += 1
	bmm.visible_instance_count = nb
	rmm.visible_instance_count = nr


func _burst(at: Vector3) -> void:
	landed.emit(at)
	for i in 4:
		var a := _rng.next_f01() * TAU
		var v := Vector3(cos(a) * _rng.next_range(0.15, 0.35), _rng.next_range(0.5, 0.9), sin(a) * _rng.next_range(0.15, 0.35))
		_splash.emit_particle(Transform3D(Basis(), at), v, Color(1, 1, 1, 1), Color(), GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)


func _splash_particles() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 64
	p.lifetime = 0.45
	p.emitting = true
	p.amount_ratio = 0.0                               # nothing of its own: only what _burst emits
	var pm := ParticleProcessMaterial.new()
	pm.gravity = Vector3(0, -G, 0)
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.0
	p.process_material = pm
	var drop := BoxMesh.new()
	drop.size = Vector3.ONE * 0.006
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.76, 0.8, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.1
	drop.material = m
	p.draw_pass_1 = drop
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
