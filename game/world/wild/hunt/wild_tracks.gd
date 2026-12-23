class_name WildTracks
extends Node3D
## Cloud Y, the hunt: what beasts leave on the ground. Prints (two dark cleaves in a patch of trodden earth, and now and
## then a stalk bent the way they went, so that they show in grass), and a wounded beast's blood. A list a test can read,
## and one MultiMesh a kind when the world is drawn. At most `cap` marks; the oldest go first.

const KINDS: Array[String] = ["print", "stalk", "blood"]

var marks: Array[Dictionary] = []        # {tag, kind, pos, yaw}, oldest first
var cap := 320
var ground := Callable()                 # (x, z) -> y
var visuals := false
var _dirty := false
var _mm: Dictionary = {}                 # kind -> MultiMeshInstance3D


func add(tag: String, kind: String, at: Vector2, yaw: float) -> void:
	marks.append({"tag": tag, "kind": kind, "pos": Vector3(at.x, float(ground.call(at.x, at.y)) if ground.is_valid() else 0.0, at.y), "yaw": yaw})
	while marks.size() > cap:
		marks.remove_at(0)
	_dirty = true


## Prints from `from` to `to`, a stride apart, wandering a little as a beast does.
func trail(tag: String, from: Vector2, to: Vector2, step: float) -> void:
	var way := to - from
	var len := way.length()
	if len < step:
		return
	var dir := way / len
	var side := Vector2(-dir.y, dir.x)
	var n := int(len / step)
	var last := from
	for i in range(1, n + 1):
		var t := float(i) / float(n)
		var at := from + way * t + side * sin(t * PI) * sin(t * 9.0 + from.x) * 2.2
		var yaw := atan2(at.x - last.x, at.y - last.y)
		add(tag, "print", at, yaw)
		if i % 3 == 1:
			add(tag, "stalk", at + side * 0.24, yaw)
		last = at


func drop(tag: String) -> void:
	var kept: Array[Dictionary] = []
	for m: Dictionary in marks:
		if String(m["tag"]) != tag:
			kept.append(m)
	_dirty = _dirty or kept.size() != marks.size()
	marks = kept


func of(tag: String, kind := "") -> Array[Dictionary]:
	return marks.filter(func(m: Dictionary) -> bool: return String(m["tag"]) == tag and (kind == "" or String(m["kind"]) == kind))


func clear() -> void:
	marks.clear()
	_dirty = true


func _process(_dt: float) -> void:
	if not _dirty or not visuals:
		return
	_dirty = false
	for kind: String in KINDS:
		var rows: Array[Dictionary] = marks.filter(func(m: Dictionary) -> bool: return String(m["kind"]) == kind)
		var mi: MultiMeshInstance3D = _mm.get(kind)
		if mi == null:
			mi = MultiMeshInstance3D.new()
			mi.name = "Tracks_" + kind
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.multimesh = MultiMesh.new()
			mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			mi.multimesh.mesh = _mesh(kind)
			add_child(mi)
			_mm[kind] = mi
		mi.multimesh.instance_count = rows.size()
		for i in rows.size():
			mi.multimesh.set_instance_transform(i, _lie(rows[i]["pos"], float(rows[i]["yaw"])))


## On the slope it is on, a finger's breadth over the ground.
func _lie(at: Vector3, yaw: float) -> Transform3D:
	var up := Vector3.UP
	if ground.is_valid():
		var e := 0.35
		var dx := float(ground.call(at.x + e, at.z)) - float(ground.call(at.x - e, at.z))
		var dz := float(ground.call(at.x, at.z + e)) - float(ground.call(at.x, at.z - e))
		up = Vector3(-dx, 2.0 * e, -dz).normalized()
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var right := up.cross(fwd).normalized()
	return Transform3D(Basis(right, up, right.cross(up)), at + up * 0.02)


## A mark's shade, in the theme's data (lands/scenic_palette.json, `tracks`).
static func _shade(what: String) -> Color:
	var own: Dictionary = ThemeData.table("lands/scenic_palette.json").get("tracks", {})
	return Color.html(String(own.get(what, "")))


static func _mesh(kind: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"print":
			_disc(st, Vector3.ZERO, 0.17, 0.27, _shade("earth"))
			for s: float in [-1.0, 1.0]:
				_disc(st, Vector3(0.05 * s, 0.012, 0.03), 0.036, 0.11, _shade("cleave"))
				_disc(st, Vector3(0.05 * s, 0.012, -0.12), 0.022, 0.026, _shade("cleave"))     # the dew claws
		"stalk":
			for s2: float in [-0.05, 0.0, 0.06]:
				var root := Vector3(s2, 0.0, 0.0)
				var knee := root + Vector3(s2 * 0.4, 0.17 + absf(s2), 0.05)
				var tip := knee + Vector3(s2 * 0.5, 0.02, 0.24)
				_blade(st, root, knee)
				_blade(st, knee, tip)
		"blood":
			for d: Array in [[0.0, 0.0, 0.055, 0.10], [0.11, 0.09, 0.022, 0.03], [-0.09, 0.15, 0.026, 0.04], [0.05, -0.17, 0.018, 0.022], [-0.14, -0.06, 0.014, 0.018]]:
				_disc(st, Vector3(float(d[0]), 0.006, float(d[1])), float(d[2]), float(d[3]), _shade("blood"))
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.45 if kind == "blood" else 1.0
	m.surface_set_material(0, mat)
	return m


static func _disc(st: SurfaceTool, c: Vector3, rx: float, rz: float, col: Color) -> void:
	for i in 10:
		for a: float in [-1.0, float(i + 1), float(i)]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(c if a < 0.0 else c + Vector3(cos(a * TAU / 10.0) * rx, 0.0, sin(a * TAU / 10.0) * rz))


static func _blade(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var w := Vector3(0.008, 0.0, 0.0)
	for p: Vector3 in [a - w, b - w, b + w, a - w, b + w, a + w]:
		st.set_color(_shade("straw"))
		st.set_normal(Vector3.UP)
		st.add_vertex(p)
