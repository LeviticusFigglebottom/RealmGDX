class_name WildSmoke
extends MultiMeshInstance3D
## The smoke of wet leaves thrown on a fire (WildArts `smoke`). It comes out of a heap of leaves with embers in it, creeps out over the
## ground as wide as it hides (`radius_m`), dark and thick there, and above that goes up pale and torn and leans with the wind. It wells up
## at once, lies `lasts_s` and blows off. Two draw calls; the way of every puff is the shader's (wild_smoke.gdshader).

const FADE_S := 4.0
const LIFE_S := 5.0
const HEAD_START_S := 1.6              # so far on it is when it is first seen
const PUFFS := 120

var emitting := true:
	set(on):
		if emitting and not on:
			_stops = _age
		emitting = on
var _age := HEAD_START_S
var _stops := INF
var _ends := INF
var _mat: ShaderMaterial = null
var _heap: MultiMeshInstance3D = null


static func make(radius_m: float, lasts_s: float) -> WildSmoke:
	var p := WildSmoke.new()
	p.name = "WildSmoke"
	p._ends = HEAD_START_S + lasts_s
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	p._mat = ShaderMaterial.new()
	p._mat.shader = preload("res://world/wilds/wild_smoke.gdshader")
	p._mat.set_shader_parameter(&"radius_m", radius_m)
	p._mat.set_shader_parameter(&"life_s", LIFE_S)
	q.material = p._mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = PUFFS
	for i in PUFFS:                       # phase, whither, how far, own grain
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.618034, 1.0), fposmod(i * 0.754878, 1.0), fposmod(i * 0.569840, 1.0), fposmod(i * 0.381966, 1.0)))
	p.multimesh = mm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.custom_aabb = AABB(Vector3(-2.6, -0.5, -2.6) * radius_m, Vector3(5.2, 2.6, 5.2) * radius_m)
	p._heap = _leaves()
	p.add_child(p._heap)
	p._tell()
	return p


## What it comes out of: wet leaves in a heap, a few embers between them.
static func _leaves() -> MultiMeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.7
	box.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	mm.instance_count = 90
	var look: Dictionary = ThemeData.table("structures/wild_dress.json").get("smoke", {})
	var tints: Array = (look.get("leaves", ["gray"]) as Array).map(func(h: Variant) -> Color: return Color(String(h)))
	var glows := Color(String(look.get("ember", "gray")))
	for i in 90:
		var a := i * 2.399963
		var d := 0.52 * sqrt((i + 0.5) / 90.0)
		var k := fposmod(i * 0.618034, 1.0)
		var ember := i % 13 == 4
		var at := Vector3(cos(a) * d, 0.26 * (1.0 - pow(d / 0.56, 2.0)) * (0.55 + 0.45 * k) + 0.02, sin(a) * d)
		var turned := Basis.from_euler(Vector3((k - 0.5) * 1.3, a * 1.7, (fposmod(i * 0.7549, 1.0) - 0.5) * 1.3))
		mm.set_instance_transform(i, Transform3D(turned * Basis.from_scale(Vector3(0.1 + 0.07 * k, 0.025, 0.06 + 0.04 * k)), at))
		mm.set_instance_color(i, glows if ember else tints[i % tints.size()])
	var h := MultiMeshInstance3D.new()
	h.name = "Leaves"
	h.multimesh = mm
	return h


func _tell() -> void:
	_mat.set_shader_parameter(&"age", _age)
	_mat.set_shader_parameter(&"stops", minf(_stops, _ends))


func _process(dt: float) -> void:
	_age += dt
	var past := _age - minf(_stops, _ends)
	if past > FADE_S + 1.0:
		queue_free()
		return
	_heap.position.y = -0.4 * smoothstep(FADE_S, FADE_S + 1.0, past)
	_tell()
