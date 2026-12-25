class_name SwimWake
extends Node3D
## What a swimmer does to the water's face (lane prod-motion): a ring where a hand goes in, at the very tick it does
## (RigActor.stroked), a few drops with a hard stroke, white water at the feet, and the V behind his shoulders while he makes
## way. Two multimeshes and one strip over the surface; made the first time somebody swims and asleep whenever nobody does.

const RINGS := 56
const DROPS := 96
const RING_S := 1.5
const DROP_S := 0.7

var _rings := MultiMeshInstance3D.new()
var _drops := MultiMeshInstance3D.new()
var _ring: Array[Vector4] = []           # x, y, z, age (< 0 = none)
var _size := PackedFloat32Array()
var _white := PackedFloat32Array()
var _drop: Array[Vector4] = []
var _fly := PackedVector3Array()
var _next_r := 0
var _next_d := 0
var _live := 0
const VEE_S := 1.9                       # how long the V stands on the water
const VEE_STEP := 0.10                   # m between two points of it
const VEE_OPENS := 0.34                  # m to the side for a metre of way
var _vee := MeshInstance3D.new()
var _vee_mesh := ImmediateMesh.new()
var _trail := {}                         # swimmer -> [{at, side, speed, age}], the newest last


static func of(host: Node) -> SwimWake:
	var have := host.get_node_or_null(^"SwimWake") as SwimWake
	if have == null:
		have = SwimWake.new()
		have.name = "SwimWake"
		host.add_child(have)
	return have


func _ready() -> void:
	top_level = true
	var sheet := QuadMesh.new()
	sheet.orientation = PlaneMesh.FACE_Y
	sheet.size = Vector2.ONE * 2.0
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/swim_ring.gdshader")
	sheet.material = mat
	var bead := BoxMesh.new()
	bead.size = Vector3.ONE * 0.008
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.66, 0.78, 0.84)
	wet.roughness = 0.15
	bead.material = wet
	var vee := ShaderMaterial.new()
	vee.shader = preload("res://shaders/swim_vee.gdshader")
	vee.render_priority = 1
	mat.render_priority = 1
	_vee.mesh = _vee_mesh
	_vee.material_override = vee
	_vee.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vee)
	for row: Array in [[_rings, sheet, RINGS, _ring], [_drops, bead, DROPS, _drop]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = row[1]
		mm.instance_count = row[2]
		var n: MultiMeshInstance3D = row[0]
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-20000, -500, -20000), Vector3(40000, 2000, 40000))
		add_child(n)
		for i in int(row[2]):
			(row[3] as Array[Vector4]).append(Vector4(0, 0, 0, -1.0))
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_size.resize(RINGS)
	_white.resize(RINGS)
	_fly.resize(DROPS)
	set_process(false)


## A foot beats the surface: a small patch of white, a few low drops thrown back.
func kick(at: Vector3, strength: float) -> void:
	_ring_at(at, lerpf(0.24, 0.34, strength), lerpf(0.45, 1.0, strength))
	_throw(at, int(7.0 * strength), 0.45)


func hand_in(at: Vector3, strength: float) -> void:
	_ring_at(at, lerpf(0.16, 0.60, strength))
	if strength >= 0.45:
		_throw(at, int(5.0 + 9.0 * strength), 0.5 + 0.5 * strength)


## A drop off somebody who has come out of the water: it only falls.
func drip(at: Vector3) -> void:
	_drop[_next_d] = Vector4(at.x, at.y, at.z, 0.0)
	_fly[_next_d] = Vector3.ZERO
	_next_d = (_next_d + 1) % DROPS
	set_process(true)


func _throw(at: Vector3, count: int, strength: float) -> void:
	for i in count:
		var way := Vector2.from_angle(float(i * 137) * 0.0175 + at.x * 3.0)
		_drop[_next_d] = Vector4(at.x, at.y + 0.02, at.z, 0.0)
		_fly[_next_d] = Vector3(way.x * 0.55, 0.9 + 0.8 * strength * absf(sin(float(i) * 2.3)), way.y * 0.55)
		_next_d = (_next_d + 1) % DROPS


## Every tick for one who makes way at the surface: `at` between his shoulders, `way` his velocity over the ground.
func goes(who: int, at: Vector3, way: Vector2) -> void:
	var speed := way.length()
	if speed < 0.5:
		return
	if not _trail.has(who):
		_trail[who] = [] as Array[Dictionary]
	var t: Array[Dictionary] = _trail[who]
	if not t.is_empty() and at.distance_to(t[-1].at) > 2.0:            # (put elsewhere)
		t.clear()
	if t.is_empty() or at.distance_to(t[-1].at) >= VEE_STEP:
		t.append({at = at, side = Vector3(-way.y, 0.0, way.x) / speed, speed = speed, age = 0.0})
		set_process(true)


## Two strips a swimmer, from his shoulders outward and back, rebuilt a frame while there is one.
func _draw_vee(dt: float) -> void:
	_vee_mesh.clear_surfaces()
	for who: int in _trail.keys():
		var t: Array[Dictionary] = _trail[who]
		for p in t:
			p.age += dt
		while not t.is_empty() and float(t[0].age) > VEE_S:
			t.remove_at(0)
		if t.is_empty():
			_trail.erase(who)
			continue
		_live += 1
		if t.size() < 2:
			continue
		for hand: float in [1.0, -1.0]:
			_vee_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			var along := 0.0
			for i in t.size():
				var p := t[i]
				if i > 0:
					along += (p.at as Vector3).distance_to(t[i - 1].at)
				var age := float(p.age)
				var u := age / VEE_S
				var off := 0.20 + VEE_OPENS * float(p.speed) * age
				var half := 0.10 + 0.20 * u
				var high := (1.0 - u) * smoothstep(0.0, 0.10, age) * clampf(float(p.speed) * 0.38, 0.0, 1.0) * smoothstep(0.0, 3.0, float(i))
				for edge: float in [1.0, -1.0]:
					_vee_mesh.surface_set_color(Color(1.0, 1.0, 1.0, high))
					_vee_mesh.surface_set_uv(Vector2(0.5 - 0.5 * edge, along))
					_vee_mesh.surface_add_vertex((p.at as Vector3) + (p.side as Vector3) * hand * (off + half * edge) + Vector3(0.0, 0.018, 0.0))
			_vee_mesh.surface_end()


func _ring_at(at: Vector3, size: float, white := 0.0) -> void:
	_ring[_next_r] = Vector4(at.x, at.y + 0.015, at.z, 0.0)
	_size[_next_r] = size
	_white[_next_r] = white
	_next_r = (_next_r + 1) % RINGS
	set_process(true)


func _process(dt: float) -> void:
	_live = 0
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else Vector3.INF
	for i in RINGS:
		var r := _ring[i]
		if r.w < 0.0:
			continue
		r.w += dt
		var u := r.w / RING_S
		if u >= 1.0:
			r.w = -1.0
			_rings.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		else:
			_live += 1
			_rings.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * _size[i] * (lerpf(0.25, 0.6, _white[i]) + lerpf(0.95, 0.6, _white[i]) * sqrt(u))), Vector3(r.x, r.y, r.z)))
			_rings.multimesh.set_instance_custom_data(i, Color(u, _size[i], _white[i], smoothstep(0.35, 2.2, eye.distance_to(Vector3(r.x, r.y, r.z)))))
		_ring[i] = r
	for i in DROPS:
		var d := _drop[i]
		if d.w < 0.0:
			continue
		d.w += dt
		_fly[i] += Vector3(0.0, -9.0 * dt, 0.0)
		var p := Vector3(d.x, d.y, d.z) + _fly[i] * dt
		if d.w > DROP_S or (_fly[i].y < 0.0 and d.w > 0.35):
			d.w = -1.0
			_drops.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		else:
			_live += 1
			_drops.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale((Vector3(0.55, 1.0 + 0.8 * minf(d.w * 9.0, 3.0), 0.55) if _fly[i].x == 0.0 else Vector3.ONE) * clampf(eye.distance_to(p) / 1.6, 0.25, 1.0)), p))      # (before his own eyes a drop is no die)
		_drop[i] = Vector4(p.x, p.y, p.z, d.w)
	_draw_vee(dt)
	if _live == 0:
		set_process(false)
