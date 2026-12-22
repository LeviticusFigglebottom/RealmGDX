class_name RegionTown
extends Node3D
## P1 perf, town scale: the houses and walls of one settlement above the hamlet, drawn for the whole place at once.
## (docs/prod/perf/README.md "Town scale".) A city of 250 buildings grows a few dozen prefabs; every one of them is one
## MultiMesh here however many blocks its houses stand in, and a house has three forms, all of the same grown voxels:
##   whole   rooms and all, within WHOLE_M of a player; its mesh is loaded when a player comes near the first house that
##           needs it and let go when none has for a while;
##   shell   the same outside with the rooms closed off (HouseShell), 45 % fewer faces: every other house of the sites near;
##   far     voxels twice the size, walls and lit panes in one surface (town_far.gdshader): the sites whose nearest edge is
##           past FAR_M from every player, and, whatever its distance, a site that is not live yet.
## The town knows all its houses from the start (`expect`), so from SEE_M in a house stands there in its far form as soon as
## its prefab has grown, whether its block and its site are live or not. The page's stand-in of the site (a coloured height
## field, RegionSites.far_arrays) is only for farther off: RegionPager folds it away where `covers` says so.
## Shadows are cast by none: each live site has a plain mesh of its outside faces for that (RegionSites, "ShadowShell").
## Any number of players: a house takes the form its nearest player needs.

const WHOLE_M := 26.0
const WHOLE_KEEP_M := 32.0
const FAR_M := 120.0
const FAR_KEEP_M := 110.0
const SEE_M := 400.0                 # the far forms of sites not live are fetched and drawn inside this
const NO_FIELD_M := 320.0            # ... and inside this no height field stands for them, fetched or not
const MOVE_M := 1.5                  # the forms are looked at again when a player has moved this far
const LET_GO_MS := 8000
const FAR_AT_ONCE := 4               # far forms fetched by one task

var kit: RegionSites = null
var mat: Material = null
var glow_mat: Material = null
var sites := {}                      # site id -> {items: [[key, Transform3D, tint, wear, is wall]], rect: Rect2, live, is_far, here: all of it is drawn, covered, shells, smoke}
## The cover of some site changed in the last refresh (RegionPager writes its pages' masks).
var cover_changed := false
var _layers := {}                    # prefab key -> {shell, whole, far: MultiMeshInstance3D or null, mark}
var _whole := {}                     # prefab key -> {mesh: ArrayMesh, used: ms} once it is on the card
var _far := {}                       # the same for the far forms
var _load_keys: Array = []
var _load_far := false
var _load_task := -1
var _load_out: Array = []
var _is_whole := {}                  # [site id, item index] of the houses drawn whole
var _at: Array[Vector3] = []
var _dirty := true
var _smoke_due := false
var _made := 0                       # numbers the layers' nodes
var _smoke: Node3D = null            # every live chimney's smoke, one draw
## Counts of the last look: {whole, shell, far, wanted (houses waiting for their prefab or its far form), layers} (tests, tools).
var counts := {}


func setup(p_kit: RegionSites, p_mat: Material, p_glow: Material) -> void:
	kit = p_kit
	mat = p_mat
	glow_mat = p_glow


## A site of this town, before it is live.
func expect(id: String, items: Array) -> void:
	sites[id] = {"items": items, "rect": _rect(items), "live": false, "is_far": true, "here": false, "shells": [], "smoke": PackedVector3Array()}
	_dirty = true


static func _rect(items: Array) -> Rect2:
	if items.is_empty():
		return Rect2()
	var o0 := (items[0][1] as Transform3D).origin
	var box := Rect2(o0.x, o0.z, 0.0, 0.0)
	for it: Array in items:
		var o := (it[1] as Transform3D).origin
		box = box.expand(Vector2(o.x, o.z))
	return box.grow(5.0)


## The site is live: its shells' meshes are on the card (`town`: RegionSites.build).
func add_site(id: String, town: Dictionary) -> void:
	expect(id, town["items"])
	sites[id]["live"] = true
	sites[id]["is_far"] = false
	sites[id]["shells"] = town["shells"]
	sites[id]["smoke"] = town.get("smoke", PackedVector3Array())
	_smoke_due = true


## True while one of these houses, near enough to be drawn whole, has no whole mesh on the card yet: it is loaded (one at a time;
## call it again next frame).
func fetching(items: Array) -> bool:
	for it: Array in items:
		var o := (it[1] as Transform3D).origin
		if _near(Vector2(o.x, o.z), _at) <= WHOLE_M:
			if not _whole.has(it[0]):
				if _load_task < 0:
					_fetch([it[0]], false)
				return true
			(_whole[it[0]] as Dictionary)["used"] = Time.get_ticks_msec()
	return false


## Its block was let go: from here on it is a site expected.
func drop_site(id: String) -> void:
	if sites.has(id):
		expect(id, sites[id]["items"])
		_smoke_due = true


## True where this town draws the site, so its height field may not.
func covers(id: String) -> bool:
	var s: Dictionary = sites.get(id, {})
	return not s.is_empty() and (bool(s["live"]) or bool(s.get("covered", false)))


## True when every house and wall of the sites within `within` of a place stands there, in whatever form (RegionPager.
## houses_stand: a traveller is not set down before).
func stands_round(x: float, z: float, within: float) -> bool:
	for id: String in sites:
		var s: Dictionary = sites[id]
		if not bool(s["here"]) and not bool(s["live"]) and RegionGrid.rect_distance(s["rect"], x, z) <= within:
			return false
	return true


func _exit_tree() -> void:
	if _load_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_load_task)
		_load_task = -1


## A prefab has grown: houses may be waiting for it.
func note_ready() -> void:
	_dirty = true


## Main thread, each frame: looks again only when somebody moved, a site came or went, or a mesh arrived.
func refresh(focus: Array[Vector3]) -> void:
	cover_changed = false
	if _load_task >= 0 and WorkerThreadPool.is_task_completed(_load_task):
		WorkerThreadPool.wait_for_task_completion(_load_task)
		_load_task = -1
		for i in _load_keys.size():
			(_far if _load_far else _whole)[_load_keys[i]] = {"mesh": _load_out[i], "used": Time.get_ticks_msec()}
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
	if _smoke_due:
		_smoke_due = false
		_set_smoke()
	_look()


func _set_smoke() -> void:
	if _smoke != null:
		_smoke.queue_free()
		_smoke = null
	var all := PackedVector3Array()
	for id: String in sites:
		all.append_array(sites[id]["smoke"])
	if not all.is_empty():
		_smoke = SettlementDress.smoke_over(all)
		_smoke.name = "TownSmoke"
		add_child(_smoke)


static func _near(p: Vector2, focus: Array[Vector3]) -> float:
	var d := INF
	for f in focus:
		d = minf(d, p.distance_to(Vector2(f.x, f.z)))
	return d


func _look() -> void:
	var want := {}                       # key -> [the shells' items, the whole ones', the far ones']
	var whole_key := ""
	var whole_d := INF
	var far_d := {}                      # keys whose far form is wanted and not here -> how near the nearest that wants it
	var now := Time.get_ticks_msec()
	var n := [0, 0, 0, 0]
	var still := {}
	for id: String in sites:
		var s: Dictionary = sites[id]
		var d := INF
		for f in _at:
			d = minf(d, RegionGrid.rect_distance(s["rect"], f.x, f.z))
		var live: bool = s["live"]
		s["is_far"] = not live or d > (FAR_KEEP_M if bool(s["is_far"]) else FAR_M)
		var items: Array = s["items"]
		if not live and d > SEE_M:
			if bool(s.get("covered", false)):
				s["covered"] = false
				cover_changed = true
			s["here"] = false
			continue
		var all_here := true
		for i in items.size():
			var it: Array = items[i]
			var key: String = it[0]
			if bool(s["is_far"]):
				if _far.has(key):
					(_far[key] as Dictionary)["used"] = now
					(want.get_or_add(key, [[], [], []])[2] as Array).append(it)
					n[2] += 1
					continue
				if live or kit.key_ready(key):
					far_d[key] = minf(float(far_d.get(key, INF)), d)
				if not live:
					all_here = false
					n[3] += 1
					continue
				(want.get_or_add(key, [[], [], []])[0] as Array).append(it)      # its shell until the far form is in
				n[0] += 1
				continue
			var o := (it[1] as Transform3D).origin
			var hd := _near(Vector2(o.x, o.z), _at)
			var tag := [id, i]
			var whole := hd <= (WHOLE_KEEP_M if _is_whole.has(tag) else WHOLE_M)
			if whole:
				if _whole.has(key):
					(_whole[key] as Dictionary)["used"] = now
				else:
					whole = false
					if hd < whole_d:
						whole_d = hd
						whole_key = key
			(want.get_or_add(key, [[], [], []])[1 if whole else 0] as Array).append(it)
			if whole:
				still[tag] = true
				n[1] += 1
			else:
				n[0] += 1
		s["here"] = live or all_here
		if not live:
			var cov := all_here or d <= NO_FIELD_M
			if cov != bool(s.get("covered", false)):
				s["covered"] = cov
				cover_changed = true
	_is_whole = still
	if _load_task < 0 and whole_key != "":                       # a house he can walk into comes first
		_fetch([whole_key], false)
	elif _load_task < 0 and not far_d.is_empty():
		var ks := far_d.keys()
		ks.sort_custom(func(a: String, b: String) -> bool: return far_d[a] < far_d[b] if far_d[a] != far_d[b] else a < b)
		_fetch(ks.slice(0, FAR_AT_ONCE), true)
	# What is still wanted is asked for again when the one on its way is in (refresh).
	for held: Array in [[_whole, 1], [_far, 2]]:
		for key2: String in (held[0] as Dictionary).keys():
			if now - int(held[0][key2]["used"]) > LET_GO_MS and not (want.has(key2) and not (want[key2][held[1]] as Array).is_empty()):
				(held[0] as Dictionary).erase(key2)
	_write(want)
	counts = {"whole": n[1], "shell": n[0], "far": n[2], "wanted": n[3], "layers": want.size()}


func _fetch(keys: Array, far: bool) -> void:
	_load_keys = keys
	_load_far = far
	_load_out = []
	_load_out.resize(keys.size())
	_load_task = WorkerThreadPool.add_task(_load.bind(keys, far, _load_out), true, "town houses")


## Worker: the meshes on the card.
func _load(keys: Array, far: bool, out: Array) -> void:
	for i in keys.size():
		out[i] = kit.town_far_mesh(keys[i], mat) if far else kit.whole_mesh(keys[i], mat, glow_mat)


func _write(want: Dictionary) -> void:
	for key: String in _layers.keys():
		if not want.has(key):
			for l: Variant in [_layers[key]["shell"], _layers[key]["whole"], _layers[key]["far"]]:
				if l != null:
					(l as Node).queue_free()
			_layers.erase(key)
	for key2: String in want:
		var lay: Dictionary = _layers.get_or_add(key2, {"shell": null, "whole": null, "far": null, "mark": 0})
		var w: Array = want[key2]
		var mark := hash(w.map(func(its: Array) -> Array: return its.map(func(it: Array) -> Vector3: return (it[1] as Transform3D).origin)))
		if mark == int(lay["mark"]):
			continue
		lay["mark"] = mark
		lay["shell"] = _fill(lay["shell"], w[0], kit.shell_mesh(key2 + "|shell"), "TownShell_")
		lay["whole"] = _fill(lay["whole"], w[1], (_whole[key2]["mesh"] as ArrayMesh) if _whole.has(key2) else null, "TownWhole_")
		lay["far"] = _fill(lay["far"], w[2], (_far[key2]["mesh"] as ArrayMesh) if _far.has(key2) else null, "TownFar_")


func _fill(l: Variant, items: Array, mesh: ArrayMesh, prefix: String) -> Variant:
	if items.is_empty() or mesh == null:
		if l != null:
			(l as Node).queue_free()
		return null
	var mmi := l as MultiMeshInstance3D
	if mmi == null:
		mmi = MultiMeshInstance3D.new()
		_made += 1
		mmi.name = "%s%d" % [prefix, _made]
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
