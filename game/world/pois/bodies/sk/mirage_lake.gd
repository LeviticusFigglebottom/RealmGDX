extends Node3D
## The mirage pool's lake: a sheet of sky lying on hot air, never nearer than KEEP_M to whoever looks at it. It lies on the far side
## of its dry bed; walk on and it goes on before you; stand in the bed and it is behind you as often as before. By night there is
## none (no hot air). When he sat and waited (`came`) it is here, thin, and stays a while.

const KEEP_M := 34.0
const LONG_M := 26.0
const DEEP_M := 11.0
const DAY := [9.0, 18.0]                 # the hours the sand is hot enough

var came := false
var _sheet: MeshInstance3D = null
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
	_sheet.visible = h >= float(DAY[0]) and h < float(DAY[1]) and eye.length() < 160.0


## Where it lies for an eye at `eye` (x, z of its own place): {at, way}. `way` is the way he looked for it last, kept while he stands
## in the very middle.
static func place(eye: Vector2, way: Vector2, p_came := false) -> Dictionary:
	if p_came:
		return {"at": Vector2.ZERO, "way": Vector2(0, -1)}
	var to := -eye
	if to.length() > 1.5:
		way = to.normalized()
	return {"at": eye + way * maxf(to.length() + DEEP_M * 0.5, KEEP_M), "way": way}
