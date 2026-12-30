extends Node3D
## The fire a great beast breathes over the floor of its hall, and the light of it. `fire` in its file: {clip, bone, lips}: the clip
## it breathes in and its mouth, from that bone at rest (voxels), from which it is seen where its mouth is at each moment.
##
## Who runs the hall says that it breathes: `breathes` {from, s, far, deg, stays} in its record (metres from its middle, the whole
## fan in degrees, the seconds that the floor glows on where it lay). What stands in the way holds it off (`open`, asked once for each ray at the start), and one sees it: behind a stone it
## is dark. Draws only; hurts nobody.

const RAYS := 24
const CUBES := 5000
const STEPS := 24                        # places of the mouth kept from its clip
const OUT_S := 2.9                       # after the last of it its sparks are out
const STAYS_S := 4.0                     # and the floor has been hot so long
const FAR_M := 14.0
const DEG := 60.0

var _mat: ShaderMaterial = null
var _mouths: PackedVector3Array = []
var _near: OmniLight3D = null            # before its mouth: it throws the shadows of what stands in the fire
var _floor: OmniLight3D = null           # over the floor where it lies
var _from := -INF
var _s := 0.0
var _far := FAR_M
var _stays := STAYS_S
var rays := PackedFloat32Array()
var t := -1.0


## Where the mouth of `spec`'s body is through the clip it breathes in: metres, in the body's own frame.
static func mouths_of(spec: Dictionary) -> PackedVector3Array:
	var f := spec["fire"] as Dictionary
	var mo := CreatureMotion.new(spec)
	var b := int(mo.index[String(f["bone"])])
	var p := f["lips"] as Array
	var rest := Vector3(float(p[0]), float(p[1]), float(p[2])) / 16.0
	var out := PackedVector3Array()
	for i in STEPS:
		mo.begin()
		mo.add(mo.clips[String(f["clip"])], float(i) / float(STEPS - 1))
		mo.solve()
		out.append(mo.xf[b] * rest)
	return out


func build(spec: Dictionary) -> void:
	name = "LordFire"
	_mouths = mouths_of(spec)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://creatures/lord_fire.gdshader")
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = box
	mm.instance_count = CUBES
	for i in CUBES:                      # a fixed spread, so that the same breath looks the same
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.754877666, 1.0), fposmod(i * 0.569840291, 1.0), fposmod(i * 0.438579021 + 0.31, 1.0), fposmod(i * 0.618033988, 1.0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-FAR_M, -1.0, -2.0), Vector3(FAR_M * 2.0, 9.0, FAR_M + 4.0))
	mi.layers |= InteriorView.BODY_LAYER
	add_child(mi)
	_near = _lamp(13.0, true)
	_floor = _lamp(11.0, false)
	visible = false


func _lamp(reach_m: float, shadow: bool) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.56, 0.2)
	l.omni_range = reach_m
	l.omni_attenuation = 1.1
	l.shadow_enabled = shadow
	l.light_energy = 0.0
	add_child(l)
	return l


## This moment of it. `at`: the body as it is drawn, in the world; `now`: the fight's time; `row`: `breathes` in its record ({}: it
## has shut its mouth, what is in the air goes out); `open`: metres free from its middle, func(dir: Vector3, far: float) -> float.
func blow(at: Transform3D, row: Dictionary, now: float, open: Callable) -> void:
	if not row.is_empty() and float(row.get("from", 0.0)) != _from:
		_from = float(row.get("from", 0.0))
		_s = maxf(float(row.get("s", 2.5)), 0.1)
		_far = float(row.get("far", FAR_M))
		_stays = maxf(float(row.get("stays", STAYS_S)), 0.05)
		var half := deg_to_rad(float(row.get("deg", DEG)) * 0.5)
		global_transform = Transform3D(Basis(Vector3.UP, atan2(at.basis.z.x, at.basis.z.z)), at.origin)
		rays.resize(RAYS)
		for i in RAYS:
			var a := lerpf(-half, half, float(i) / float(RAYS - 1))
			rays[i] = clampf(float(open.call(global_basis * Vector3(sin(a), 0.0, cos(a)), _far)), 0.5, _far)
		_mat.set_shader_parameter(&"reach", rays)
		_mat.set_shader_parameter(&"half_fan", half)
		_mat.set_shader_parameter(&"far", _far)
		_mat.set_shader_parameter(&"stays", _stays)
	if _from == -INF:
		return
	t = now - _from
	if row.is_empty() and t < _s:        # broken off
		_s = maxf(t, 0.0)
	if t < 0.0 or t > _s + maxf(OUT_S, _stays):
		visible = false
		_from = -INF
		return
	visible = true
	var f := clampf(t / _s, 0.0, 1.0) * float(STEPS - 1)
	var i := mini(int(f), STEPS - 2)
	var mouth := global_transform.affine_inverse() * (at * _mouths[i].lerp(_mouths[i + 1], f - float(i)))
	_mat.set_shader_parameter(&"mouth", mouth)
	_mat.set_shader_parameter(&"t", t)
	_mat.set_shader_parameter(&"for_s", _s)
	var on := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(_s, _s + 0.7, t))
	var left := 0.12 * smoothstep(0.3, 0.8, t) * (1.0 - smoothstep(_s, _s + _stays, t))     # of the hot floor
	var licks := 0.86 + 0.09 * sin(t * 23.0) + 0.07 * sin(t * 37.0 + 1.0)
	_near.position = mouth.lerp(Vector3(0.0, 0.9, _far * 0.62), 0.35)
	_near.light_energy = 12.0 * on * licks
	_floor.position = Vector3(0.0, 1.1, _far * 0.74)
	_floor.light_energy = 9.0 * maxf(on * (1.72 - licks), left)
	_near.visible = _near.light_energy > 0.01
	_floor.visible = _floor.light_energy > 0.01
