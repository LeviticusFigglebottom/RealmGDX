class_name WeLandCap
extends Node3D
## Cloud WE: the weather of another land seen from outside it (ValleyOpenSky.ahead): fog that lies on that land, a dark deck with rain
## under it, a wall of blowing sand, a shimmer of heat. One box of air (we_land_cap.gdshader), one draw: the eye's way through it is
## walked in a few steps, so it is one bank with torn edges in the colour of the sky at that hour. It fades in and out over a few
## seconds; it stands where that land lies.

const SIZE_M := Vector2(260.0, 160.0)      # how far it reaches along x and z from its middle
const FADE_S := 6.0
## state -> [colour, how high over the ground its middle is, half its thickness (m), how solid, what a metre of it hides, what falls out of it 0..1]
const LOOK := {
	"fog": [Color("#e4e8e8"), 0.0, 20.0, 0.85, 0.016, 0.0], "rain": [Color("#8f9aa5"), 105.0, 30.0, 0.8, 0.016, 0.30], "storm": [Color("#525a68"), 115.0, 44.0, 0.92, 0.024, 0.45],
	"snow": [Color("#cdd5dd"), 100.0, 32.0, 0.7, 0.014, 0.40], "blizzard": [Color("#c4ced9"), 45.0, 80.0, 0.88, 0.014, 0.6],
	"sandstorm": [Color("#c2a064"), 0.0, 75.0, 0.9, 0.016, 0.0], "heatwave": [Color("#f0e2c0"), 0.0, 9.0, 0.2, 0.012, 0.0]}

var state := ""
var shown := 0.0

var _air: MeshInstance3D = null
var _mat: ShaderMaterial = null
var _tint := Color(1, 1, 1, 0)


func put(at: Vector3, p_state: String) -> void:
	if p_state == state and (state == "" or at.distance_to(global_position) < 120.0):
		return
	state = p_state
	if state == "":
		return
	global_position = at
	_build()
	shown = 0.0
	var l: Array = LOOK.get(state, LOOK["rain"])
	_tint = Color(l[0] as Color, 0.0)
	_mat.set_shader_parameter(&"tint", _tint)
	_mat.set_shader_parameter(&"bank", Vector4(at.y + float(l[1]), float(l[2]), float(l[4]), float(l[5])))
	_mat.set_shader_parameter(&"strands", 1.0 if state in ["rain", "storm"] else 0.0)
	_mat.set_shader_parameter(&"middle", Vector4(at.x, at.z, SIZE_M.x, SIZE_M.y))
	# The box holds the bank and what falls from it down to the ground, and some of the land under it: that land is not level.
	var top := float(l[1]) + float(l[2]) * 1.4
	(_air.mesh as BoxMesh).size = Vector3(SIZE_M.x * 2.4, top + 40.0, SIZE_M.y * 2.4)
	_air.position.y = (top - 40.0) * 0.5


func _build() -> void:
	if _air != null:
		return
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scenes/valley/we/we_land_cap.gdshader")
	var box := BoxMesh.new()
	box.material = _mat
	_air = MeshInstance3D.new()
	_air.mesh = box
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_air)


func _process(dt: float) -> void:
	if _air == null:
		return
	shown = move_toward(shown, 0.0 if state == "" else 1.0, dt / FADE_S)
	_air.visible = shown > 0.0
	var a := shown * float((LOOK.get(state, LOOK["rain"]) as Array)[3]) if state != "" else minf(_tint.a, shown)
	if a != _tint.a:
		_tint.a = a
		_mat.set_shader_parameter(&"tint", _tint)
