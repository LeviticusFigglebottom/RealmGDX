class_name WeLandCap
extends Node3D
## Cloud WE: the weather of another land seen from outside it (ValleyOpenSky.ahead): a cap of voxel cloud over a wet or
## foggy land, low and white for fog, dark and tall for a storm, a yellow wall for blowing sand, a pale shimmer for heat.
## One MultiMesh of soft boxes (we_land_cap.gdshader: the colour of the air at that hour, as thick as the eye looks through)
## that fades in and out over a few seconds; it stands where that land lies.

const BOXES := 90
const SIZE_M := Vector2(230.0, 130.0)      # how wide it lies along x and z
const FADE_S := 6.0
## state -> [colour, how high over the ground its middle is, how thick (m), how solid]
const LOOK := {
	"fog": [Color("#d9dedd"), 9.0, 12.0, 0.55], "rain": [Color("#7f8b97"), 95.0, 30.0, 0.7], "storm": [Color("#474d59"), 105.0, 55.0, 0.85],
	"snow": [Color("#c3ccd6"), 90.0, 30.0, 0.65], "blizzard": [Color("#aeb9c6"), 60.0, 80.0, 0.8],
	"sandstorm": [Color("#c2a064"), 28.0, 60.0, 0.75], "heatwave": [Color("#f0e2c0"), 4.0, 4.0, 0.2]}

var state := ""
var shown := 0.0

var _mm: MultiMeshInstance3D = null
var _mat: ShaderMaterial = null
var _tint := Color(1, 1, 1, 0)


func put(at: Vector3, p_state: String) -> void:
	var zzt := Time.get_ticks_usec()
	if p_state == state and (state == "" or at.distance_to(global_position) < 120.0):
		return
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd put:28")
	state = p_state
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd put:29")
	if state == "":
		return
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd put:31")
	global_position = at
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd put:32")
	_build()
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd put:33")
	shown = 0.0
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd put:34")
	var l: Array = LOOK.get(state, LOOK["rain"])
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd put:35")
	_tint = Color(l[0] as Color, 0.0)
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd put:36")
	_mat.set_shader_parameter(&"tint", _tint)
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd put:37")
	_mm.position.y = float(l[1])
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd put:38")
	_mm.scale = Vector3(1.0, float(l[2]) / 30.0, 1.0)


func _build() -> void:
	var zzt := Time.get_ticks_usec()
	if _mm != null:
		return
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:44")
	_mat = ShaderMaterial.new()
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:45")
	_mat.shader = load("res://scenes/valley/we/we_land_cap.gdshader")
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:46")
	var box := BoxMesh.new()
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:47")
	box.size = Vector3.ONE
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:48")
	box.material = _mat
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:49")
	var mm := MultiMesh.new()
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:50")
	mm.transform_format = MultiMesh.TRANSFORM_3D
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:51")
	mm.mesh = box
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:52")
	mm.instance_count = BOXES
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:53")
	var eid := RealmRng.hash_string("land_cap")
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:54")
	for i in BOXES:
		var a := RealmRng.draw_f01(1, eid, RealmRng.STREAM_TRV_WEATHER, i, 0) * TAU
		var r := sqrt(RealmRng.draw_f01(1, eid, RealmRng.STREAM_TRV_WEATHER, i, 1))
		var big := lerpf(44.0, 16.0, r)
		var y := (RealmRng.draw_f01(1, eid, RealmRng.STREAM_TRV_WEATHER, i, 2) - 0.5) * 30.0 * (1.0 - r * 0.7)
		var up := clampf(y / 15.0, 0.0, 1.0)      # the upper edge: smaller and flatter, or one of them stands there as a cube
		big *= 1.0 - 0.45 * up
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(big, big * (0.4 - 0.18 * up), big)), Vector3(cos(a) * r * SIZE_M.x, y, sin(a) * r * SIZE_M.y).snapped(Vector3(4.0, 4.0, 4.0))))
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:62")
	_mm = MultiMeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:63")
	_mm.multimesh = mm
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:64")
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _build:65")
	add_child(_mm)


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _mm == null:
		return
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _process:71")
	shown = move_toward(shown, 0.0 if state == "" else 1.0, dt / FADE_S)
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _process:72")
	_mm.visible = shown > 0.0
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _process:73")
	var a := shown * float((LOOK.get(state, LOOK["rain"]) as Array)[3]) if state != "" else minf(_tint.a, shown)
	zzt = LoadTrace.zz(zzt, "we_land_cap.gd _process:74")
	if a != _tint.a:
		_tint.a = a
		_mat.set_shader_parameter(&"tint", _tint)
