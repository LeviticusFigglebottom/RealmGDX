class_name ScenicStand
extends Node3D
## The scenic places' forms standing in the country (scenic_forms.gd): each is shaped on a worker when a player comes within
## BUILD_M, set down in the pieces a frame can bear, and let go beyond DROP_M. What a body cannot walk through stands without a
## display too, so a walk without pictures meets the same place. ValleyPlaces owns it and calls `tend` twice a second.

const Forms := preload("res://world/wild/places/scenic_forms.gd")
const BUILD_M := 260.0
const DROP_M := 330.0
const LIGHT_M := 60.0
const GAP_R := 2.3                       # half the gap the woods leave from the road to a form, metres
const GAP_LONGEST_M := 230.0
const GAP_FAR_M := 60.0

var world: Object = null                 # ground_y_at(x, z)
var visuals := true
var rows: Array[Dictionary] = []         # {id, form, at: Vector3 (where one stands to use it), yaw}
var stats := {"built": 0, "dropped": 0, "make_ms_max": 0.0, "set_ms_max": 0.0}
var _up: Dictionary = {}                 # id -> Node3D
var _busy: Dictionary = {}               # id -> {task, out: Array}
var _mat: ShaderMaterial = null
var _pool: ShaderMaterial = null
var _lights: Array[Dictionary] = []
var _night := 0.0
var _t := 0.0


## `list`: ValleyPlaces.country_list rows; the ones whose scenic place has a form are kept. `key`: the world's seed.
func setup(p_world: Object, list: Array, key: int, p_visuals: bool) -> void:
	world = p_world
	visuals = p_visuals
	Forms.warm()
	for r: Dictionary in list:
		var f := String(r["poi"]).trim_prefix(WildPlaces.SCENIC)
		if String(r["poi"]).begins_with(WildPlaces.SCENIC) and Forms.has_form(f):
			rows.append({"id": String(r["id"]), "form": f, "at": r["pos"], "yaw": float(r.get("yaw", 0.0)), "key": (hash(f) ^ key) & 0xFFFFF, "road": r.get("road", Vector2.INF)})


## How much level ground a scenic place asks for, metres round it (a place without a form: a little).
static func radius_of(poi: String) -> float:
	return float((Forms.forms().get(poi.trim_prefix(WildPlaces.SCENIC), {}) as Dictionary).get("radius", 3.0))


## How far off a scenic place is made out, metres (0: no form, the common rule).
static func seen_m(poi: String) -> float:
	return float((Forms.forms().get(poi.trim_prefix(WildPlaces.SCENIC), {}) as Dictionary).get("seen", 0.0)) if poi.begins_with(WildPlaces.SCENIC) else 0.0


static func tall_m(poi: String) -> float:
	return float((Forms.forms().get(poi.trim_prefix(WildPlaces.SCENIC), {}) as Dictionary).get("tall", 0.0)) if poi.begins_with(WildPlaces.SCENIC) else 0.0


## The ground the forms stand on, for the woods to keep out of: [circles (x, z, radius), floors [centre, yaw, half extents]].
func ground_held() -> Array:
	var circles: Array[Vector3] = []
	var floors: Array = []
	for r in rows:
		var f: Dictionary = Forms.forms()[r["form"]]
		var yaw := float(r["yaw"])
		var mid := middle(r["at"], yaw, String(r["form"]))
		circles.append(Vector3(mid.x, mid.z, float(f["radius"]) + 1.0))
		circles.append(Vector3((r["at"] as Vector3).x, (r["at"] as Vector3).z, 2.5))
		# Nothing grows between it and whoever stands at its spot and steps back to see it whole (a birch stood before the stump school).
		var back := Vector2((r["at"] as Vector3).x - mid.x, (r["at"] as Vector3).z - mid.z)
		if back.length() > 1.0:
			back = back.normalized() * 4.5
			circles.append(Vector3((r["at"] as Vector3).x + back.x, (r["at"] as Vector3).z + back.y, 3.0))
		# The gap from the road: whoever goes by looks up it and sees something at its end; a horse goes through.
		var road: Vector2 = r["road"]
		var here := Vector2((r["at"] as Vector3).x, (r["at"] as Vector3).z)
		if road.is_finite():
			var m := road.distance_to(here)
			var long := m if m < GAP_LONGEST_M else GAP_FAR_M          # too far for a sight line: the last of the way is kept open all the same
			var n := int(long / 3.0)
			for k in n:
				var c0 := here.move_toward(road, long * float(k + 1) / float(n + 1))
				circles.append(Vector3(c0.x, c0.y, GAP_R))
		# A form that names no floor of its own: most of its ground, or it drowns in the high grass (QA).
		var side := float(f["radius"]) * 0.6
		var b: Rect2 = f["bare"] if f.has("bare") else Rect2(-side, -side, side * 2.0, side * 2.0)
		var c := mid + Vector3(b.get_center().x, 0.0, b.get_center().y).rotated(Vector3.UP, yaw)
		floors.append([Vector2(c.x, c.z), yaw, b.size * 0.5, true])      # no lawn: tufts between the trodden earth
	return [circles, floors]


func is_up(id: String) -> bool:
	return _up.has(id)


func node_of(id: String) -> Node3D:
	return _up.get(id) as Node3D


## Where the middle of a form stands, given where its visitor does.
static func middle(at: Vector3, yaw: float, form: String) -> Vector3:
	var spot: Vector3 = Forms.forms()[form]["spot"]
	return at - spot.rotated(Vector3.UP, yaw)


func tend(eyes: Array[Vector3], night: float) -> void:
	_night = night
	for id: String in _up:
		var dark := (_up[id] as Node3D).get_node_or_null(ScenicView.NIGHT_PART) as Node3D
		if dark != null:
			dark.visible = night > 0.4
	for r in rows:
		var id := String(r["id"])
		var at: Vector3 = r["at"]
		var d := INF
		for e in eyes:
			d = minf(d, Vector2(e.x - at.x, e.z - at.z).length())
		if d < BUILD_M and not _up.has(id) and not _busy.has(id):
			_start(r)
		elif d > DROP_M and _up.has(id):
			_drop(id)
		elif d < BUILD_M and _up.has(id) and not _busy.has(id) and _ground_moved(r):
			_start(r)                                 # shaped on the plan's heights: now the ground itself is in, and it lies a step off
	for id: String in _busy.keys():
		var b: Dictionary = _busy[id]
		if WorkerThreadPool.is_task_completed(int(b["task"])):
			WorkerThreadPool.wait_for_task_completion(int(b["task"]))
			_busy.erase(id)
			_set_down(b["row"], (b["out"] as Array)[0])
			break                                     # one a call


## Does the ground lie elsewhere than when the form was shaped (then it was still the plan's answer)?
func _ground_moved(r: Dictionary) -> bool:
	var m: Vector3 = r["mid"]
	return is_instance_valid(world) and absf(float(world.call(&"ground_y_at", m.x, m.z)) - m.y) > 0.03


func _start(r: Dictionary) -> void:
	var form := String(r["form"])
	var yaw := float(r["yaw"])
	var mid := middle(r["at"], yaw, form)
	var y0 := float(world.call(&"ground_y_at", mid.x, mid.z)) if is_instance_valid(world) else mid.y
	var g := PackedFloat32Array()
	g.resize(Forms.GRID * Forms.GRID + 1)
	var reach := float((Forms.forms()[form] as Dictionary)["reach"])
	g[Forms.GRID * Forms.GRID] = reach
	for j in Forms.GRID:
		for i in Forms.GRID:
			var q := Vector3((float(i) / float(Forms.GRID - 1) * 2.0 - 1.0) * reach, 0.0, (float(j) / float(Forms.GRID - 1) * 2.0 - 1.0) * reach).rotated(Vector3.UP, yaw)
			g[j * Forms.GRID + i] = (float(world.call(&"ground_y_at", mid.x + q.x, mid.z + q.z)) - y0) if is_instance_valid(world) else 0.0
	var out: Array = [{}]
	r["mid"] = Vector3(mid.x, y0, mid.z)
	var task := WorkerThreadPool.add_task(_shape.bind(form, int(r["key"]), g, out, visuals), false, "scenic form")
	_busy[String(r["id"])] = {"task": task, "row": r, "out": out}


static func _shape(form: String, key: int, g: PackedFloat32Array, out: Array, p_visuals := false) -> void:
	var t0 := Time.get_ticks_usec()
	var made := Forms.make_form(form, key, g)
	if p_visuals and made.has("kit"):
		ScenicView.grow_trees(made)
	made["ms"] = float(Time.get_ticks_usec() - t0) / 1000.0
	out[0] = made


func _set_down(r: Dictionary, made: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	if _up.has(String(r["id"])):
		_drop(String(r["id"]))
	var node := build(made, visuals, material(), pool_material(), _woods_mats() if made.has("kit") and visuals else [])
	node.name = "Scenic_" + String(r["form"])
	add_child(node)
	node.global_transform = Transform3D(Basis(Vector3.UP, float(r["yaw"])), r["mid"])
	if visuals:
		for l: Dictionary in made["lights"]:
			var om := OmniLight3D.new()
			om.light_color = l["color"]
			om.omni_range = float(l["range"])
			om.light_energy = 0.0
			om.visible = false
			om.distance_fade_enabled = true
			om.distance_fade_begin = LIGHT_M
			om.distance_fade_length = 15.0
			node.add_child(om)
			om.position = l["at"]
			_lights.append({"light": om, "energy": float(l["energy"]), "beat": bool(l["beat"]), "of": String(r["id"])})
		if (made["beasts"] as Array).size() > 0:
			var si := StandIns.make(self, "Beasts")
			si.host = get_parent()
			si.reparent(node, false)
			for b: Dictionary in made["beasts"]:
				si.beast(String(b["species"]), node.global_transform * (b["at"] as Vector3), float(r["yaw"]) + float(b["yaw"]), String(b["clip"]), absi(hash(b["at"])))
	_up[String(r["id"])] = node
	stats["built"] = int(stats["built"]) + 1
	stats["make_ms_max"] = maxf(float(stats["make_ms_max"]), float(made["ms"]))
	stats["set_ms_max"] = maxf(float(stats["set_ms_max"]), float(Time.get_ticks_usec() - t0) / 1000.0)


## The form's node: its mesh, its water, its walls. Used by the studio as well.
static func build(made: Dictionary, p_visuals: bool, mat: Material, pool_mat: Material, woods: Array = []) -> Node3D:
	var node := Node3D.new()
	if p_visuals and made.has("kit"):
		ScenicView.dress(node, made, woods[0], woods[1], pool_mat)
		ScenicView.stand_trees(node, made, woods[0])
	elif p_visuals:
		var a: Array = made["arrays"]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.name = "Form"
		mi.mesh = mesh
		mi.set_instance_shader_parameter(&"swing", made["swing"])
		mi.set_instance_shader_parameter(&"ride", made["ride"])
		mi.set_instance_shader_parameter(&"lamp", made["lamp"])
		mi.extra_cull_margin = 2.0
		node.add_child(mi)
		var wv: PackedVector3Array = made["water"]
		if not wv.is_empty():
			var wn := PackedVector3Array()
			var wu := PackedVector2Array()
			wn.resize(wv.size())
			wn.fill(Vector3.UP)
			var mid := Vector3.ZERO
			var far := 0.01
			for q in wv:
				mid += q
			mid /= float(wv.size())
			for q in wv:
				far = maxf(far, q.distance_to(mid))
			for q in wv:
				wu.append(Vector2(clampf(1.0 - q.distance_to(mid) / far, 0.0, 1.0), 0.0))
			for t in range(0, wv.size(), 3):
				if (wv[t + 1] - wv[t]).cross(wv[t + 2] - wv[t]).y > 0.0:
					var h := wv[t + 1]
					wv[t + 1] = wv[t + 2]
					wv[t + 2] = h
					var hu := wu[t + 1]
					wu[t + 1] = wu[t + 2]
					wu[t + 2] = hu
			var w: Array = []
			w.resize(Mesh.ARRAY_MAX)
			w[Mesh.ARRAY_VERTEX] = wv
			w[Mesh.ARRAY_NORMAL] = wn
			w[Mesh.ARRAY_TEX_UV] = wu
			var wm := ArrayMesh.new()
			wm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, w)
			wm.surface_set_material(0, pool_mat)
			var wi := MeshInstance3D.new()
			wi.name = "Water"
			wi.mesh = wm
			wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(wi)
	var body := StaticBody3D.new()
	body.name = "Walls"
	for s: Array in made["solids"]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = s[1]
		cs.shape = bx
		cs.transform = Transform3D(Basis(Vector3.UP, float(s[2])), s[0])
		body.add_child(cs)
	node.add_child(body)
	return node


## The country's own materials for trees and for what glows (the second kit's forms wear them).
func _woods_mats() -> Array:
	var ow: Object = world.get(&"overworld")
	return [ow.call(&"tree_material"), ow.call(&"glow_material")]


func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/scenic_form.gdshader")
		_mat.set_shader_parameter(&"albedo_gain", VoxelOverworld.ALBEDO_GAIN)
	return _mat


func pool_material() -> ShaderMaterial:
	if _pool == null:
		_pool = ShaderMaterial.new()
		_pool.shader = load("res://shaders/nature_pool.gdshader")
	return _pool


func _drop(id: String) -> void:
	(_up[id] as Node).queue_free()
	_up.erase(id)
	_lights = _lights.filter(func(l: Dictionary) -> bool: return String(l["of"]) != id)
	stats["dropped"] = int(stats["dropped"]) + 1


func _process(dt: float) -> void:
	if _lights.is_empty():
		return
	_t = float(Time.get_ticks_msec()) / 1000.0
	for l in _lights:
		var om := l["light"] as OmniLight3D
		if not is_instance_valid(om):
			continue
		om.visible = _night > 0.02
		var k := pow(0.5 + 0.5 * sin(_t * 3.4), 3.0) if bool(l["beat"]) else 0.85 + 0.15 * sin(_t * 9.0 + om.position.x * 5.0)
		om.light_energy = float(l["energy"]) * _night * k


func _exit_tree() -> void:
	for id: String in _busy:
		WorkerThreadPool.wait_for_task_completion(int((_busy[id] as Dictionary)["task"]))
	_busy.clear()
