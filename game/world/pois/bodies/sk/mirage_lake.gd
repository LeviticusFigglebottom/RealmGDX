extends Node3D
## The mirage pool's lake: a sheet of sky lying on hot air, never nearer than KEEP_M to whoever looks at it. From afar it
## is a bright line with palms over it and under it; it lies on the far side
## of its dry bed; walk on and it goes on before you; stand in the bed and it is behind you as often as before. By night there is
## none (no hot air). When he sat and waited (`came`) it is here, thin, and stays a while.

const KEEP_M := 34.0
const LONG_M := 26.0
const DEEP_M := 11.0
const DAY := [9.0, 18.0]                 # the hours the sand is hot enough

var came := false
var _sheet: MeshInstance3D = null
var _grove: MeshInstance3D = null
var _way := Vector2(0, -1)
var _stand: PoiBodyStand = null


func make(key: int, p_came: bool) -> void:
	came = p_came
	_sheet = MeshInstance3D.new()
	_sheet.name = "Lake"
	var m := PlaneMesh.new()
	m.size = Vector2(LONG_M, DEEP_M) if not came else Vector2(13.0, 10.0)
	m.subdivide_width = 12
	m.subdivide_depth = 6
	_sheet.mesh = m
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/mirage_lake.gdshader")
	mat.set_shader_parameter(&"key", float(key & 1023))
	_sheet.material_override = mat
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sheet)
	if came:
		return
	_grove = MeshInstance3D.new()                            # from afar the lake is a bright line, palms over it and on their heads in it
	_grove.name = "Grove"
	_grove.mesh = _far_shore(key)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/mirage_shore.gdshader")
	_grove.material_override = gm
	_grove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grove.position.z = -DEEP_M * 0.45
	_sheet.add_child(_grove)


## The band the air holds up: water from the ground to WATER_M, palms standing on its upper edge and hanging below it, flat cards all.
static func _far_shore(key: int) -> ArrayMesh:
	const WATER_M := 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var water := Color(0, 0, 0, 0)                           # red: how much of it is palm
	for q in 26:
		var x0 := lerpf(-LONG_M * 0.62, LONG_M * 0.62, float(q) / 26.0)
		var x1 := lerpf(-LONG_M * 0.62, LONG_M * 0.62, float(q + 1) / 26.0)
		for c: Vector2 in [Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, WATER_M), Vector2(x0, 0), Vector2(x1, WATER_M), Vector2(x0, WATER_M)]:
			st.set_color(water)
			st.set_uv(Vector2(c.x / (LONG_M * 0.62), c.y / WATER_M))
			st.add_vertex(Vector3(c.x, c.y, 0))
	for k in 7:
		var x := lerpf(-9.5, 9.5, (float(k) + VoxelVolume.hash3(key, k, 3)) / 7.0)
		var high := lerpf(2.6, 4.6, VoxelVolume.hash3(key, k, 5))
		var lean := lerpf(-0.8, 0.8, VoxelVolume.hash3(key, k, 7))
		for down: float in [1.0, -0.22]:
			_palm(st, x, high, lean, down, WATER_M)
	return st.commit()


static func _palm(st: SurfaceTool, x: float, high: float, lean: float, down: float, foot: float) -> void:
	var put := func(a: Vector2, b: Vector2, c: Vector2) -> void:
		for q: Vector2 in [a, b, c]:
			st.set_color(Color.RED)
			st.set_uv(Vector2((x + q.x) / (LONG_M * 0.62), q.y / high))
			st.add_vertex(Vector3(x + q.x, foot + q.y * down, 0.02))
	var top := Vector2(lean, high)
	put.call(Vector2(-0.13, 0), Vector2(0.13, 0), top + Vector2(0.07, 0))
	put.call(Vector2(-0.13, 0), top + Vector2(0.07, 0), top - Vector2(0.07, 0))
	for l in 7:
		var a := PI * (0.02 + 0.96 * float(l) / 6.0)
		var mid := top + Vector2(cos(a), sin(a) * 0.55) * 0.95
		var tip := top + Vector2(cos(a) * 1.7, sin(a) * 0.55 - 0.55)
		put.call(top, mid + Vector2(0, 0.16), mid - Vector2(0, 0.10))
		put.call(mid + Vector2(0, 0.16), tip, mid - Vector2(0, 0.10))


func _enter_tree() -> void:
	var n := get_parent()
	while n != null and not (n is PoiBodyStand):
		n = n.get_parent()
	_stand = n as PoiBodyStand


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _sheet == null:
		return
	var eye := global_transform.affine_inverse() * cam.global_position
	var put := place(Vector2(eye.x, eye.z), _way, came)
	_way = put["way"]
	var at: Vector2 = put["at"]
	_sheet.position = Vector3(at.x, 0.0, at.y)
	_sheet.rotation.y = atan2(_way.x, _way.y)
	var h := float(_stand.get(&"_hour")) if is_instance_valid(_stand) else 12.0
	_sheet.visible = h >= float(DAY[0]) and h < float(DAY[1]) and eye.length() < 240.0
	if _grove != null:
		_grove.transparency = 1.0 - smoothstep(9.0, 30.0, eye.length())      # he stands in the bed: there is nothing


## Where it lies for an eye at `eye` (x, z of its own place): {at, way}. `way` is the way he looked for it last, kept while he stands
## in the very middle.
static func place(eye: Vector2, way: Vector2, p_came := false) -> Dictionary:
	if p_came:
		return {"at": Vector2.ZERO, "way": Vector2(0, -1)}
	var to := -eye
	if to.length() > 1.5:
		way = to.normalized()
	return {"at": eye + way * maxf(to.length() + DEEP_M * 0.5, KEEP_M), "way": way}
