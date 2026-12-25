class_name ValleySparks
extends MultiMeshInstance3D
## Sparks blowing from a burning roof to the one downwind (cloud WE): glowing cubes on low arcs, one MultiMesh, posed
## from a clock (no state per spark). ValleyWeatherFire says from where to where.

const PER_ROW := 26
const FLIGHT_S := 1.7

var _t := 0.0


func _init() -> void:
	var zzt := Time.get_ticks_usec()
	var cube := BoxMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:14")
	cube.size = Vector3.ONE / 24.0
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:15")
	var m := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:16")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:17")
	m.vertex_color_use_as_albedo = true
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:18")
	cube.material = m
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:19")
	multimesh = MultiMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:20")
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:21")
	multimesh.use_colors = true
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:22")
	multimesh.mesh = cube
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:23")
	multimesh.instance_count = PER_ROW * 2
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:24")
	multimesh.visible_instance_count = 0
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:25")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd _init:26")
	custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)


## `rows`: [{from, to}] in world metres; the first two are drawn.
func fly(dt: float, rows: Array) -> void:
	var zzt := Time.get_ticks_usec()
	_t += dt
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd fly:32")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd fly:33")
	for r: Dictionary in rows.slice(0, 2):
		var a: Vector3 = r["from"]
		var b: Vector3 = r["to"]
		var side := (b - a).cross(Vector3.UP).normalized() if (b - a).length() > 0.1 else Vector3.RIGHT
		for k in PER_ROW:
			var own := fposmod(float(k) * 0.618034, 1.0)
			var u := fposmod(_t / (FLIGHT_S * (0.7 + 0.6 * own)) + own, 1.0)
			var p := a.lerp(b, u) + side * (own - 0.5) * 2.4 + Vector3.UP * (sin(u * PI) * (0.8 + 1.6 * own) + 0.25 * sin(_t * 9.0 + own * 40.0))
			multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * (1.25 - 0.8 * u)), p))
			multimesh.set_instance_color(n, Color(2.4, 1.1, 0.25).lerp(Color(0.8, 0.12, 0.02), u))
			n += 1
	zzt = LoadTrace.zz(zzt, "valley_sparks.gd fly:44")
	multimesh.visible_instance_count = n
