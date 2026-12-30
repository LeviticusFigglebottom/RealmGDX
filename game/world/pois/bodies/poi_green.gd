extends RefCounted
## The green and the loose stone of a place: a body's trees, thorns, bushes and boulders are the country's own (biome_flora.json, grown
## by FineFlora), not blocks of the canvas. A body's `draw` calls `put` on any thread; PoiBody.make hands the list on as made["plants"],
## and PoiBodyStand sets them down: one MultiMesh a kind and distance, and the boxes of the woods for whoever walks into them.

const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const REL := "lands/place_greens.json"
const NEAR_M := 42.0                     # every leaf to here, the middle mesh to PoiBodyStand.NEAR_M, the outline past it

static var _lock := Mutex.new()
static var _set: RefCounted = null
static var _grown := {}                  # kind -> {levels: [arrays...], boxes, high, wide, tree, boughs: PackedVector3Array}
static var _roles := {}


## The kind that `role` is on this canvas's land: the place's seed takes one. A name of biome_flora.json is that kind itself.
static func kind_of(c: PoiCanvas, role: String, n := 0) -> String:
	_lock.lock()
	if _roles.is_empty():
		_roles = (ThemeData.load_json(REL) as Dictionary)["roles"]
	_lock.unlock()
	if not _roles.has(role):
		return role
	var may: Dictionary = _roles[role]
	var list: Array = may.get(String(c.style.get("biome", "")), may["default"])
	return String(list[mini(int(c.h(907 + n, 11, 5) * float(list.size())), list.size() - 1)])


## One plant or stone of `role`, its foot at (x, z) metres on the ground there, `high` metres tall whatever its kind's own size. `foot`: how
## high its foot lies (metres, local); NAN: on the ground. Returns the ends of its low boughs in the canvas's voxels, to hang things on.
static func put(c: PoiCanvas, role: String, x: float, z: float, high: float, foot := NAN, n := 0) -> Array[Vector3]:
	var kind := kind_of(c, role, n)
	var g := grown(kind)
	if g.is_empty():
		return []
	var size := high / maxf(float(g["high"]), 0.1)
	var y := foot if not is_nan(foot) else float(c.ground_at(c.vi(x), c.vk(z)) - c.gy) * PoiCanvas.S
	var yaw := c.h(int(x * 16.0), int(z * 16.0), 77 + n) * TAU
	var at := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), Vector3(x, y - 0.06, z))
	c.plants.append({"kind": kind, "at": at})
	c.count("green:" + role)
	var out: Array[Vector3] = []
	for p: Vector3 in g["boughs"]:
		var q := at * p
		out.append(Vector3(float(c.cx) + q.x * PoiCanvas.INV, float(c.gy) + q.y * PoiCanvas.INV, float(c.cz) + q.z * PoiCanvas.INV))
	return out


## Half the breadth of such a plant when it is `high` metres tall (metres).
static func reach(c: PoiCanvas, role: String, high: float, n := 0) -> float:
	var g := grown(kind_of(c, role, n))
	return 0.0 if g.is_empty() else float(g["wide"]) * high / maxf(float(g["high"]), 0.1)


## A kind, grown once a run. Any thread.
static func grown(kind: String) -> Dictionary:
	_lock.lock()
	if not _grown.has(kind):
		if _set == null:
			_set = (load("res://world/foliage/biome_flora_set.gd") as GDScript).new()
		_grown[kind] = _grow(kind)
	var out: Dictionary = _grown[kind]
	_lock.unlock()
	return out


static func _grow(kind: String) -> Dictionary:
	var lv: Array = _set.call(&"fine_levels", kind)
	if lv.is_empty():
		return {}
	var spec: Dictionary = (_set.get(&"variants") as Dictionary).get(kind, {})
	if spec.is_empty():
		spec = Bank.fine_spec(kind)
	var tree := bool(spec.get("tree", false))
	var levels: Array = []
	for l: Dictionary in lv:
		levels.append(l["arrays"])
	var boxes: Array = Bank.for_shots(kind, Bank.Fine.boxes(levels[1]), (lv[1] as Dictionary).get("stout", [])) if tree else Bank.for_shots(kind, Bank.Fine.solids(levels[0], String(spec["form"])))
	var v: PackedVector3Array = levels[1][Mesh.ARRAY_VERTEX]
	var high := 0.0
	var wide := 0.0
	for q: Vector3 in v:
		high = maxf(high, q.y)
		wide = maxf(wide, Vector2(q.x, q.z).length())
	return {"levels": levels, "boxes": boxes, "high": high, "wide": wide, "tree": tree, "boughs": _boughs(v, high, wide), "autumn": _autumn(kind)}


## The ends of its low boughs: in each of eight directions the lowest of what lies well out from the bole in its upper half, over the heads of those who tie things there.
static func _boughs(v: PackedVector3Array, high: float, wide: float) -> PackedVector3Array:
	var best := {}
	for q: Vector3 in v:
		var r := Vector2(q.x, q.z).length()
		if r < wide * 0.45 or q.y < high * 0.5:
			continue
		var s := int(fposmod(atan2(q.z, q.x), TAU) / TAU * 8.0) % 8
		if not best.has(s) or q.y < (best[s] as Vector3).y:
			best[s] = q
	var out := PackedVector3Array()
	for s: int in best:
		out.append((best[s] as Vector3) * Vector3(0.92, 1.0, 0.92) + Vector3(0.0, high * 0.03, 0.0))
	return out


## Sets them down under `node`: drawn (`fine` is the woods' material) and solid. `seen`: how far the body is drawn.
static func stand(node: Node3D, plants: Array, ribbons: Array, fine: Material, visuals: bool, seen: float) -> void:
	if visuals and fine != null and not ribbons.is_empty():
		_ribbons(node, ribbons, fine)
	if plants.is_empty():
		return
	var by := {}
	for p: Dictionary in plants:
		(by.get_or_add(String(p["kind"]), []) as Array).append(p["at"])
	var wall := StaticBody3D.new()
	wall.name = "Green"
	node.add_child(wall)
	var open := StaticBody3D.new()                                # what a shot flies through
	open.name = "GreenOpen"
	open.set_meta(Bank.SHOTS_PASS, true)
	node.add_child(open)
	for kind: String in by:
		var g := grown(kind)
		for at: Transform3D in by[kind]:
			var size := at.basis.x.length()
			for bx: Array in g["boxes"]:
				if Bank.only_shots(bx):
					continue
				var cs := CollisionShape3D.new()
				cs.shape = Bank.shape_of((bx[1] as Vector3) * size, Bank.is_round(bx), Bank.corners_of(bx))
				cs.transform = Transform3D(at.basis.orthonormalized() * Bank.lie_of(bx), at * (bx[0] as Vector3))
				(open if Bank.lets_through(bx) else wall).add_child(cs)
		if not visuals or fine == null:
			continue
		var levels: Array = g["levels"]
		var ends: Array[float] = [NEAR_M, PoiBodyStand.NEAR_M, maxf(seen, PoiBodyStand.NEAR_M + 1.0)]
		for l in levels.size():
			var last := l == levels.size() - 1
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = Bank.Kit.to_mesh(levels[l], fine)
			mm.instance_count = (by[kind] as Array).size()
			for i in mm.instance_count:
				mm.set_instance_transform(i, by[kind][i])
			var mi := MultiMeshInstance3D.new()
			mi.name = "%s_%d" % [kind, l]
			mi.multimesh = mm
			mi.material_override = fine
			mi.set_instance_shader_parameter(&"tree_like", 1.0 if bool(g["tree"]) else 0.0)
			mi.set_instance_shader_parameter(&"autumn", g["autumn"])
			mi.visibility_range_begin = 0.0 if l == 0 else ends[l - 1]
			mi.visibility_range_end = ends[2] if last else ends[l]
			if l == 2:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(mi)


## A kind's autumn, as VoxelFloraBank.autumn_of has it.
static func _autumn(kind: String) -> Color:
	var e: Variant = ((_set.get(&"data") as Dictionary).get("turns", {}) as Dictionary).get(kind)
	if not (e is Array):
		return Color(0, 0, 0, -1)
	var col := Color(String((e as Array)[0])).srgb_to_linear()
	return Color(col.r, col.g, col.b, float((e as Array)[1]))


## Ties `n` strips of cloth to boughs (`ends` from put): in the colours of `roles`, over a man's head.
static func tie(c: PoiCanvas, ends: Array[Vector3], roles: Array, n: int) -> void:
	if ends.is_empty():
		return
	for q in n:
		var e: Vector3 = ends[q % ends.size()]
		var pos := Vector3(e.x - float(c.cx), e.y - float(c.gy), e.z - float(c.cz)) * PoiCanvas.S + Vector3(c.h(q, 21) - 0.5, 0.0, c.h(q, 23) - 0.5) * 0.5
		var long := minf(0.35 + 0.45 * c.h(q, 25), pos.y - 2.1)
		if long < 0.15:
			continue
		var id_v := c.shade(String(roles[q % roles.size()]), q, 3)
		c.ribbons.append({"pos": pos, "len": long, "color": c.pal._entries[id_v][0], "yaw": c.h(q, 27) * TAU})


## Every ribbon of a body in one mesh. It moves as a leaf does, held at its knot.
static func _ribbons(node: Node3D, list: Array, fine: Material) -> void:
	const EVER := 1.25                                            # FineMesh.EVER: a leaf's motion, no autumn
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var cc := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for r: Dictionary in list:
		var p: Vector3 = r["pos"]
		var way := Vector3(cos(float(r["yaw"])), 0.0, sin(float(r["yaw"])))
		var out := Vector3(-way.z, 0.0, way.x)
		var col: Color = r["color"]
		var from := v.size()
		for s in 4:
			var t := float(s) / 3.0
			var mid := p + Vector3(0.0, -float(r["len"]) * t, 0.0) + out * 0.05 * sin(t * 4.0)
			for e: float in [-1.0, 1.0]:
				v.append(mid + way * e * lerpf(0.022, 0.034, t))
				nm.append((out + Vector3(0, 0.4, 0)).normalized())
				cc.append(Color(col.r, col.g, col.b, 0.9))
				uv.append(Vector2(maxf(t * t * 1.4, 0.002), EVER))
				uv2.append(Vector2(p.x, p.z))
			if s > 0:
				var b := from + s * 2
				ix.append_array([b - 2, b - 1, b, b - 1, b + 1, b])
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nm
	arr[Mesh.ARRAY_COLOR] = cc
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	var mi := MeshInstance3D.new()
	mi.name = "Ribbons"
	mi.mesh = Bank.Kit.to_mesh(arr, fine)
	mi.set_instance_shader_parameter(&"tree_like", 1.0)
	mi.visibility_range_end = PoiBodyStand.NEAR_M
	node.add_child(mi)
