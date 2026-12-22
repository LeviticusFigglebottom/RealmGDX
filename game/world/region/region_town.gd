class_name RegionTown
extends Node3D
## P1 perf, town scale: the houses and walls of one settlement above the hamlet, drawn for the whole place at once.
## (docs/prod/perf/README.md "Town scale".) A city of 250 buildings grows a few dozen prefabs; every one of them is one
## MultiMesh here however many blocks its houses stand in, and a house has three forms, all of the same grown voxels:
##   whole   rooms and all, within WHOLE_M of a player; its mesh is loaded when a player comes near the first house that
##           needs it and let go when none has for a while;
##   shell   the same outside with the rooms closed off (HouseShell), 45 % fewer faces: every other house of the sites near;
##   far     a site whose nearest edge is past FAR_M from every player: its houses as one mesh in voxels twice the size (its wall runs as instances of such).
## Shadows are cast by neither: each site has a plain mesh of its outside faces for that (RegionSites, "ShadowShell").
## Any number of players: a house takes the form its nearest player needs.

const WHOLE_M := 26.0
const WHOLE_KEEP_M := 32.0
const FAR_M := 120.0
const FAR_KEEP_M := 110.0
const MOVE_M := 1.5                  # the forms are looked at again when a player has moved this far
const LET_GO_MS := 8000

var kit: RegionSites = null
var mat: Material = null
var glow_mat: Material = null
var sites := {}                      # site id -> {items: [[key, Transform3D, tint, wear, is wall]], rect: Rect2, near: [Node3D], far: [Node3D], is_far}
var _layers := {}                    # prefab key -> {shell: MultiMeshInstance3D, whole: the same or null}
var _whole := {}                     # prefab key -> {mesh: ArrayMesh, used: ms} once it is on the card
var _load_key := ""
var _load_task := -1
var _load_out: Array = []
var _is_whole := {}                  # [site id, item index] of the houses drawn whole
var _at: Array[Vector3] = []
var _dirty := true
var _drawn := 0                      # hash of the last layout written
## Counts of the last look: {whole, shell, far_sites, layers} (tests, tools).
var counts := {}


func setup(p_kit: RegionSites, p_mat: Material, p_glow: Material) -> void:
	kit = p_kit
	mat = p_mat
	glow_mat = p_glow


func add_site(id: String, town: Dictionary) -> void:
	town["is_far"] = false
	sites[id] = town
	_dirty = true


func drop_site(id: String) -> void:
	if sites.erase(id):
		_dirty = true


func is_empty() -> bool:
	return sites.is_empty()


func _exit_tree() -> void:
	if _load_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_load_task)
		_load_task = -1


## Main thread, each frame: looks again only when somebody moved, a site came or went, or a mesh arrived.
func refresh(focus: Array[Vector3]) -> void:
	if _load_task >= 0 and WorkerThreadPool.is_task_completed(_load_task):
		WorkerThreadPool.wait_for_task_completion(_load_task)
		_load_task = -1
		_whole[_load_key] = {"mesh": _load_out[0], "used": Time.get_ticks_msec()}
		_load_out = []
		_dirty = true
	var moved := focus.size() != _at.size()
	if not moved:
		for i in focus.size():
			moved = moved or focus[i].distance_squared_to(_at[i]) > MOVE_M * MOVE_M
	if not moved and not _dirty:
		return
	_dirty = false
	_at = focus.duplicate()
	_look()


static func _near(p: Vector2, focus: Array[Vector3]) -> float:
	var d := INF
	for f in focus:
		d = minf(d, p.distance_to(Vector2(f.x, f.z)))
	return d


func _look() -> void:
	var want := {}                       # key -> [transforms and colours of the shells], [of the whole ones]
	var wanted_mesh := ""
	var wanted_d := INF
	var now := Time.get_ticks_msec()
	var n_whole := 0
	var n_shell := 0
	var n_far := 0
	var still := {}
	for id: String in sites:
		var s: Dictionary = sites[id]
		var d := INF
		for f in _at:
			d = minf(d, RegionGrid.rect_distance(s["rect"], f.x, f.z))
		var far: bool = d > (FAR_KEEP_M if bool(s["is_far"]) else FAR_M)
		if far != bool(s["is_far"]) or not s.has("shown"):
			s["is_far"] = far
			s["shown"] = true
			for nn: Node3D in s["near"]:
				nn.visible = not far
			for fn: Node3D in s["far"]:
				fn.visible = far
		var items: Array = s["items"]
		if far:
			n_far += 1
			for wi: Array in items:
				if bool(wi[4]):                # the walls: a few prefabs by the dozen, instances in coarse voxels
					(want.get_or_add(String(wi[0]) + "|coarse", [[], []])[0] as Array).append(wi)
			continue
		for i in items.size():
			var it: Array = items[i]
			var key: String = it[0]
			var o := (it[1] as Transform3D).origin
			var hd := _near(Vector2(o.x, o.z), _at)
			var tag := [id, i]
			var whole := hd <= (WHOLE_KEEP_M if _is_whole.has(tag) else WHOLE_M)
			if whole:
				if _whole.has(key):
					(_whole[key] as Dictionary)["used"] = now
				else:
					whole = false
					if hd < wanted_d:
						wanted_d = hd
						wanted_mesh = key
			if not want.has(key):
				want[key] = [[], []]
			(want[key][1 if whole else 0] as Array).append(it)
			if whole:
				still[tag] = true
				n_whole += 1
			else:
				n_shell += 1
	_is_whole = still
	if wanted_mesh != "" and _load_task < 0:
		_load_key = wanted_mesh
		_load_out = [null]
		_load_task = WorkerThreadPool.add_task(_load.bind(wanted_mesh, _load_out), true, "town house whole")
	elif wanted_mesh != "":
		_dirty = true                      # asked for again when the one on its way is in
	for key2: String in _whole.keys():
		if now - int(_whole[key2]["used"]) > LET_GO_MS and not (want.has(key2) and not (want[key2][1] as Array).is_empty()):
			_whole.erase(key2)
	_write(want)
	counts = {"whole": n_whole, "shell": n_shell, "far_sites": n_far, "layers": want.size()}


## Worker: a prefab's whole mesh on the card, its lit surface with it.
func _load(key: String, out: Array) -> void:
	out[0] = kit.whole_mesh(key, mat, glow_mat)


func _write(want: Dictionary) -> void:
	for key: String in _layers.keys():
		if not want.has(key):
			for l: Variant in [_layers[key]["shell"], _layers[key]["whole"]]:
				if l != null:
					(l as Node).queue_free()
			_layers.erase(key)
	for key2: String in want:
		var lay: Dictionary = _layers.get_or_add(key2, {"shell": null, "whole": null, "mark": 0})
		var w: Array = want[key2]
		var mark := hash([w[0].map(func(it: Array) -> Vector3: return (it[1] as Transform3D).origin), w[1].map(func(it: Array) -> Vector3: return (it[1] as Transform3D).origin)])
		if mark == int(lay["mark"]):
			continue
		lay["mark"] = mark
		lay["shell"] = _fill(lay["shell"], w[0], kit.shell_mesh(key2 if key2.ends_with("|coarse") else key2 + "|shell"), "TownShell_")
		lay["whole"] = _fill(lay["whole"], w[1], (_whole[key2]["mesh"] as ArrayMesh) if _whole.has(key2) else null, "TownWhole_")


func _fill(l: Variant, items: Array, mesh: ArrayMesh, prefix: String) -> Variant:
	if items.is_empty() or mesh == null:
		if l != null:
			(l as Node).queue_free()
		return null
	var mmi := l as MultiMeshInstance3D
	if mmi == null:
		mmi = MultiMeshInstance3D.new()
		mmi.name = "%s%d" % [prefix, get_child_count()]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mmi.multimesh = mm
		add_child(mmi)
	var m := mmi.multimesh
	if m.mesh != mesh:
		m.mesh = mesh
	if m.instance_count != items.size():
		m.instance_count = items.size()
	m.buffer = RegionSites.instance_buffer(items)
	return mmi
