extends Node3D
## The smugglers' queen's chain, and her rope with its hook: they hang from her fists wherever MOTION's poses put them
## (docs/cloud/db/LORDS_THREE.md). A row of data/monsters/people.json with `line` has one; it is laid anew every time he is
## posed. chain: in the left fist, lies trailing, flies out level at the blow and is dragged back. hook: the coil in the left, whirled
## over her head by the right and thrown over the water; after the throw the right hand is open and the rope runs from the coil.
## hook_stuck: caught, and the rope tight as she pulls. swings_over: the rope comes down from the roof into both fists.

const KINDS := {"chain": "chain", "hook": "rope", "hook_stuck": "rope", "swings_over": "rope", "hangs": ""}
const LINK_M := 0.075                 # from one link of the chain to the next; a turn of the rope is as long
const MOST := 150
const CHAIN_M := 2.7
## Her hands are empty in these (PersonActs), or are till so late in it: no cutlass in them.
const BARE := {"sits": 1.0, "gets_up": 0.88, "hangs": 1.0, "pulled_up": 0.9, "lets_go": 1.0}
const WHIRL_M := 0.62                 # so far from her hand the hook goes round, twice till TURNED (PersonActs hook)
const TURNED := 0.42
const LANDS := 0.55                   # the moment of a sign at which its blow lands (DungeonBestiary)
const IRON := Color(0.27, 0.27, 0.29)
const HEMP := Color(0.55, 0.45, 0.29)

var reach_m := 2.6                    # how far off the hook has caught, and how high over her feet
var caught_up_m := 0.45
var roof_m := 3.6                     # how high over her feet the rope hangs from
var points := PackedVector3Array()    # as it lies now, in the world
var _links: MultiMeshInstance3D = null
var _hook: MeshInstance3D = null
var _made := ""


static func _mat(c: Color, metal: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.7 if metal else 0.0
	m.roughness = 0.5 if metal else 0.95
	return m


## Boxes [middle, size] as one mesh.
static func _boxes(rows: Array, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in rows:
		var b := BoxMesh.new()
		b.size = q[1]
		st.append_from(b, 0, Transform3D(Basis(), q[0] as Vector3))
	st.set_material(mat)
	return st.commit()


func _make(kind: String) -> void:
	if _links == null:
		_links = MultiMeshInstance3D.new()
		_links.top_level = true
		add_child(_links)
		_hook = MeshInstance3D.new()
		_hook.top_level = true
		_hook.mesh = _boxes([[Vector3(0, 0, 0), Vector3(0.05, 0.05, 0.16)], [Vector3(0.07, 0, 0.08), Vector3(0.14, 0.035, 0.035)], [Vector3(-0.07, 0, 0.08), Vector3(0.14, 0.035, 0.035)],
			[Vector3(0, -0.07, 0.08), Vector3(0.035, 0.14, 0.035)], [Vector3(0.13, 0, 0.03), Vector3(0.03, 0.03, 0.1)], [Vector3(-0.13, 0, 0.03), Vector3(0.03, 0.03, 0.1)], [Vector3(0, -0.13, 0.03), Vector3(0.03, 0.03, 0.1)]], _mat(IRON, true))
		add_child(_hook)
	if kind == _made:
		return
	_made = kind
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if kind == "chain":                    # an open link, every other one turned
		mm.mesh = _boxes([[Vector3(0.022, 0, 0), Vector3(0.014, 0.014, 0.1)], [Vector3(-0.022, 0, 0), Vector3(0.014, 0.014, 0.1)], [Vector3(0, 0, 0.045), Vector3(0.05, 0.014, 0.014)], [Vector3(0, 0, -0.045), Vector3(0.05, 0.014, 0.014)]], _mat(IRON, true))
	else:
		mm.mesh = _boxes([[Vector3.ZERO, Vector3(0.03, 0.03, LINK_M * 1.15)]], _mat(HEMP, false))
	mm.instance_count = MOST
	_links.multimesh = mm


## Where it lies while `clip` is at `phase`: from her fists (world), her feet at `body`, `ahead` the way she looks.
func lay(clip: String, phase: float, left: Vector3, right: Vector3, body: Vector3, ahead: Vector3) -> PackedVector3Array:
	var fly := smoothstep(LANDS - 0.16, LANDS, phase) * (1.0 - smoothstep(LANDS + 0.12, 1.0, phase))      # 0 at her side .. 1 all the way out
	match clip:
		"chain":
			var rest := left - ahead * 1.1 + Vector3.DOWN * 1.3
			var far := left + ahead * CHAIN_M + Vector3.DOWN * 0.35
			var end := rest.lerp(far, fly) + Vector3.UP * sin(fly * PI) * 0.7
			return _sag([left], end, CHAIN_M, body.y)
		"hook":
			var by := TAU * 2.0 * phase / TURNED
			var round_ := smoothstep(0.06, 0.16, phase) * (1.0 - smoothstep(0.30, TURNED, phase))
			var rest_h := right + (Vector3.DOWN * 0.55 + ahead * 0.12).lerp((ahead * sin(by) - Vector3.UP.cross(ahead) * cos(by)) * WHIRL_M + Vector3.UP * 0.18, round_)
			var out := smoothstep(LANDS - 0.16, LANDS, phase)
			var at := body + ahead * reach_m + Vector3.UP * caught_up_m
			var end := rest_h.lerp(at, out) + Vector3.UP * sin(out * PI) * 0.6
			var gone := smoothstep(LANDS - 0.05, LANDS + 0.08, phase)           # out of the open hand
			return _sag([left, right.lerp(left.lerp(end, 0.4), gone)], end, 0.0, body.y)
		"hook_stuck":                      # the left before, the right at her hip
			return _sag([right, left], body + ahead * reach_m + Vector3.UP * caught_up_m, 0.0, body.y)
		"swings_over":
			var up := right if right.y > left.y else left
			var low := left if right.y > left.y else right
			var top := Vector3(body.x, body.y + roof_m, body.z) + ahead * lerpf(1.1, -1.1, clampf(phase, 0.0, 1.0))
			return _sag([top, up, low], low + Vector3.DOWN * 0.7, 0.0, body.y)
	return PackedVector3Array()


## A line through `through` to `end`; `long` > 0: that long, so what is not needed hangs through between the last two. Never
## under the floor.
func _sag(through: Array, end: Vector3, long: float, floor_y: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in through.size() - 1:
		_run(out, through[i], through[i + 1], 0.0)
	var a: Vector3 = through[through.size() - 1]
	var d := a.distance_to(end)
	_run(out, a, end, sqrt(maxf(0.0, long * long - d * d)) * 0.5 if long > 0.0 else 0.02 * d)
	for i in out.size():
		out[i].y = maxf(out[i].y, floor_y + 0.02)
	return out


static func _run(out: PackedVector3Array, a: Vector3, b: Vector3, deep: float) -> void:
	for i in 17:
		var t := i / 16.0
		if i > 0 or out.is_empty():
			out.append(a.lerp(b, t) + Vector3.DOWN * deep * 4.0 * t * (1.0 - t))


## Lays it for this moment, and puts the blade away while both hands are on the rope. A clip without a line: nothing is seen.
func follow(rig: VoxelRig, clip: String, phase: float) -> void:
	var kind := String(KINDS.get(clip, ""))
	var r := rig.sockets.get(&"weapon_r") as Node3D
	var l := rig.sockets.get(&"weapon_l") as Node3D
	visible = kind != "" and r != null and l != null
	if r != null:
		for c: Node in r.get_children():
			if c is Node3D:
				(c as Node3D).visible = kind != "rope" and phase >= float(BARE.get(clip, -1.0))
	if not visible:
		if _links != null:
			_links.visible = false
			_hook.visible = false
		return
	_make(kind)
	points = lay(clip, phase, l.global_position, r.global_position, rig.global_position, rig.global_basis.z.normalized())
	var mm := _links.multimesh
	var n := 0
	var over := 0.0
	for i in points.size() - 1:
		var a := points[i]
		var d := points[i + 1] - a
		var len := d.length()
		if len < 0.0001:
			continue
		var way := d / len
		var b := Basis.looking_at(way, Vector3.RIGHT if absf(way.y) > 0.95 else Vector3.UP)
		while over < len and n < MOST:
			mm.set_instance_transform(n, Transform3D(b * Basis(Vector3.BACK, PI * 0.5 * (n % 2) if kind == "chain" else 0.0), a + way * over))
			n += 1
			over += LINK_M
		over -= len
	mm.visible_instance_count = n
	_links.visible = true
	_hook.visible = clip in ["hook", "hook_stuck"]
	if _hook.visible:
		var e := points[points.size() - 1]
		_hook.global_transform = Transform3D(Basis.looking_at(points[points.size() - 2] - e, Vector3.UP), e)
