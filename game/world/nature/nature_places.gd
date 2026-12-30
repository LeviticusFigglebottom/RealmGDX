class_name NaturePlaces
extends RefCounted
## Which set piece stands where in the open country (nature_pieces.gd): one per glade of NatureDesign, chosen by the
## biome there (lands/nature_places.json), its woods and its own number, and kept off roads, water, settlements, points
## of interest, the roadside's own props and steep ground. Trees keep out of it (`keep_clear`), the ground plants grow
## through it, and the small life gathers by its kind.
##
## Pure of the design and seed; a cell's answer is worked out once and kept (any thread asks).

const REL := "lands/nature_places.json"
const Pieces := preload("res://world/nature/nature_pieces.gd")
const RANGE_M := 190.0

var design: RegionDesign = null
var roadside: RegionRoadside = null
var nature: NatureDesign = null
var data := {}
var moods := {}                        # ground_plants.json `moods`
var snow: RefCounted = null            # RegionFlora, asked where snow lies
var _known := {}                       # Vector2i lattice cell -> item or {}
var _held: Array[Vector3] = []         # (x, z, radius): ground a form of its own stands on (lane Y's scenic places)
var _held_bare: Array = []             # ... and where no blade grows on it, as `bare` gives it
var _lock := Mutex.new()


func setup(p_design: RegionDesign, p_seed: int, p_roadside: RegionRoadside) -> void:
	design = p_design
	roadside = p_roadside
	nature = NatureDesign.new(p_seed)
	var raw: Variant = ThemeData.load_json(REL)
	data = raw if raw is Dictionary else {}
	snow = (load("res://world/region/region_flora.gd") as GDScript).new(design, ThemeData.load_json("lands/biome_flora.json"), p_seed)
	var gp: Variant = ThemeData.load_json("lands/ground_plants.json")
	moods = (gp as Dictionary).get("moods", {}) if gp is Dictionary else {}


## Lane Y: ground kept for a form that is not ours (ValleyPlaces, once the country is planned and before its blocks are near):
## no piece, no tree there; `floors`: [centre, yaw, half extents] of water and trodden ground.
func hold(circles: Array[Vector3], floors: Array) -> void:
	_lock.lock()
	_held = circles.duplicate()
	_held_bare = floors.duplicate()
	_known.clear()
	_lock.unlock()


func held() -> Array[Vector3]:
	_lock.lock()
	var out := _held                      # never changed in place: hold() puts a new one there
	_lock.unlock()
	return out


func _is_held(q: Vector2, rad: float) -> bool:
	for h: Vector3 in held():
		if Vector2(h.x, h.y).distance_to(q) < h.z + rad:
			return true
	return false


## Is a piece of dead ground within so many metres of a settlement's edge that its people would look on it (data `far_from_homes`)?
func _too_near_homes(kind: String, q: Vector2, rad: float) -> bool:
	var way := float((data.get("far_from_homes", {}) as Dictionary).get(kind, 0.0))
	if way <= 0.0 or not bool(snow.get(&"late")):          # an older journey keeps the pieces it was begun with
		return false
	for rec: Dictionary in design.settlement_recs:
		if (rec["pos"] as Vector2).distance_to(q) < float(rec.get("radius", 0.0)) + way + rad:
			return true
	return false


static func _draw(w: Dictionary, u: float) -> String:
	var ks := w.keys()
	ks.sort()
	var tot := 0.0
	for k: String in ks:
		tot += float(w[k])
	var at := u * tot
	for k2: String in ks:
		at -= float(w[k2])
		if at < 0.0:
			return k2
	return ks[ks.size() - 1] if not ks.is_empty() else ""


## The piece of lattice cell (i, j): {kind, pos, yaw, radius, key, biome}, {} for none.
func at_cell(i: int, j: int) -> Dictionary:
	var ck := Vector2i(i, j)
	_lock.lock()
	if _known.has(ck):
		var had: Dictionary = _known[ck]
		_lock.unlock()
		return had
	_lock.unlock()
	var it := _choose(i, j)
	_lock.lock()
	_known[ck] = it
	_lock.unlock()
	return it


func _choose(i: int, j: int) -> Dictionary:
	var g := nature.glade_of(i, j)
	if g.is_empty() or data.is_empty():
		return {}
	var p: Vector2 = g["pos"]
	if maxf(absf(p.x), absf(p.y)) > design.half - 20.0:
		return {}
	var b := design.biome_pick(p.x, p.y, 9)
	var id := String(design.biome_ids[b]) if b >= 0 else ""
	var tabs: Dictionary = (data["biomes"] as Dictionary).get(id, data["default"])
	var u := float(g["u"])
	var table: Dictionary = (data["tables"] as Dictionary)[_draw(tabs, NatureDesign.h2(i, j, nature.sd + 8601))]
	var md := nature.mood(p.x, p.y)
	if md.x > 0.4 and (moods.get("fey_in", []) as Array).has(id):
		table = (data["tables"] as Dictionary)["fey"]
	elif md.y > 0.4 and (moods.get("stark_in", []) as Array).has(id):
		table = (data["tables"] as Dictionary)["stark"]
	# The first kind drawn that fits the ground; a small one if the ground is broken.
	for t in 7:
		var kind := _draw(table, fposmod(u + 0.382 * float(t), 1.0))
		var rad := float((data["radius"] as Dictionary).get(kind, 4.0))
		var q := p
		if _too_near_homes(kind, q, rad):
			continue
		if _is_held(q, rad) or roadside.spot_refusal(q, rad) != "" or not _even(q, rad):
			continue
		return {"kind": kind, "pos": q, "yaw": NatureDesign.h2(i, j, nature.sd + 8603) * TAU, "radius": rad, "key": int(g["key"]), "biome": id, "dress": _dress(id, q)}
	return {}


## What the land makes of a piece (Pieces.make): its biome's stone, and snow on it where the ground is white.
func _dress(id: String, p: Vector2) -> String:
	var own := String((data.get("dress", {}) as Dictionary).get(id, ""))
	if own != "" or not is_instance_valid(snow):
		return own
	return "white" if float(snow.call(&"snow_share", p.x, p.y, design.design_heights(PackedFloat64Array([p.x]), PackedFloat64Array([p.y]))[0])) > 0.4 else ""


## Ground within a hand's breadth of level where the piece stands.
func _even(p: Vector2, rad: float) -> bool:
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	for k in 9:
		var d := 0.0 if k == 0 else rad * (0.9 if posmod(k, 2) == 0 else 0.5)
		xs.append(p.x + cos(TAU * float(k) / 8.0) * d)
		zs.append(p.y + sin(TAU * float(k) / 8.0) * d)
	var hs := design.design_heights(xs, zs)
	var lo := INF
	var hi := -INF
	for h in hs:
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return hi - lo < 0.30 + 0.09 * rad


func items_in(r: Rect2) -> Array:
	var out: Array = []
	for j in range(int(floor(r.position.y / NatureDesign.GLADE_M)), int(floor(r.end.y / NatureDesign.GLADE_M)) + 1):
		for i in range(int(floor(r.position.x / NatureDesign.GLADE_M)), int(floor(r.end.x / NatureDesign.GLADE_M)) + 1):
			var it := at_cell(i, j)
			if not it.is_empty() and r.has_point(it["pos"]):
				out.append(it)
	return out


## Circles the scattered trees and shrubs keep out of: a piece's own ground.
func keep_clear(r: Rect2) -> Array:
	var out: Array = []
	for it: Dictionary in items_in(r.grow(14.0)):
		var p: Vector2 = it["pos"]
		out.append(Vector3(p.x, p.y, float(it["radius"]) - 0.6))
	for h: Vector3 in held():
		if r.grow(h.z).has_point(Vector2(h.x, h.y)):
			out.append(h)
	return out


## Where no blade grows: [centre, yaw, half extents (x, z)] of the water, the stone floors and the ash of the pieces near.
const BARE := {"pool": Vector2(2.7, 2.7), "brook": Vector2(1.15, 7.4), "ant_hill": Vector2(0.8, 0.8), "old_well": Vector2(1.1, 1.1), "dolmen": Vector2(1.3, 1.0),
	"camp_ashes": Vector2(0.7, 0.7), "cairn": Vector2(0.7, 0.7), "shrine": Vector2(0.75, 0.55), "burnt": Vector2(2.6, 2.6), "old_tree": Vector2(0.8, 0.8)}


func bare(r: Rect2) -> Array:
	var out: Array = []
	for it: Dictionary in items_in(r.grow(9.0)):
		if BARE.has(it["kind"]):
			out.append([it["pos"], float(it["yaw"]), BARE[it["kind"]]])
	_lock.lock()
	var floors := _held_bare
	_lock.unlock()
	for f: Array in floors:
		if r.grow(9.0).has_point(f[0] as Vector2):
			out.append(f)
	return out


const TUFTS := 0.46


static func in_bare(list: Array, x: float, z: float) -> bool:
	for b: Array in list:
		var q := Vector3(x - (b[0] as Vector2).x, 0.0, z - (b[0] as Vector2).y).rotated(Vector3.UP, -float(b[1]))
		var h: Vector2 = b[2]
		if absf(q.x) < h.x and absf(q.z) < h.y:
			if b.size() > 3 and bool(b[3]) and VoxelVolume.value_noise(x / 2.6, z / 2.6, 611) > TUFTS:      # an old field: tufts between the trodden earth
				continue
			return true
	return false


## The pieces' own trees of a block, added to its flora's buckets (VoxelOverworld._scatter_flora's keys), so near, middle
## and far, shade and collision come as for every tree. The block's task and the far quad's ask alike.
func add_trees(buckets: Dictionary, r: Rect2, ground: Callable) -> void:
	for it: Dictionary in items_in(r):
		if not String(it["kind"]) in WOODED:
			continue
		var p: Vector2 = it["pos"]
		var b := Basis(Vector3.UP, float(it["yaw"]))
		for t: Array in Pieces.make(String(it["kind"]), int(it["key"]), Pieces.NEAR, String(it["dress"]))["trees"]:
			var o := b * (t[1] as Vector3)
			var at := Vector3(p.x + o.x, 0.0, p.y + o.z)
			at.y = RegionRoadside.stand_y(ground, Vector2(at.x, at.z), 0.7) - 0.05
			var key := "0|0|" + String(t[0])
			if not buckets.has(key):
				buckets[key] = []
			(buckets[key] as Array).append(Transform3D(Basis().scaled(Vector3.ONE * 1.36 * float(t[2])), at))      # VoxelFloraBank.TREE_SCALE


const WOODED := ["root_arch", "old_tree", "orchard", "hedgerow", "burnt", "blossom_ring", "boulders", "dead_tree"]
const DRESS_TREES := {"sand": ["juniper_snag", "oak_dead"], "red": ["juniper_snag", "oak_dead"], "ash": ["charred_snag"], "white": ["birch_bare", "oak_dead"]}      # ... of the lands that wear it
const TREES := ["birch_young", "oak_b", "oak_old", "apple_wild", "charred_snag", "blossom"]


## Builds the pieces of a block off the tree: {kids: [Node3D], boxes: [[key, size, Transform3D]]}. `ground`: (x, z) ->
## height. One mesh a block for the pieces and one for their water.
func build_block(r: Rect2, ground: Callable, visuals: bool, mat: Material, glow_mat: Material, pool_mat: Material) -> Dictionary:
	var its := items_in(r)
	if its.is_empty():
		return {}
	var boxes: Array = []
	var a := {}
	var gl := {}
	var wv := PackedVector3Array()
	var wu := PackedVector2Array()
	var origin := Vector3(r.get_center().x, 0.0, r.get_center().y)
	for it: Dictionary in its:
		var p: Vector2 = it["pos"]
		var kind := String(it["kind"])
		var y := float(ground.call(p.x, p.y)) if kind == "pool" or kind == "brook" else RegionRoadside.stand_y(ground, p, minf(float(it["radius"]) * 0.5, 2.5))
		var yaw := float(it["yaw"])
		var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y, p.y))
		var made := Pieces.make(kind, int(it["key"]), Pieces.NEAR, String(it["dress"]))
		var k := 0
		for s: Array in made["solids"]:
			boxes.append(["piece_%d_%d|%d" % [int(p.x), int(p.y), k], s[1], xf * Transform3D(Basis(Vector3.UP, float(s[2])), s[0])])
			k += 1
		if not visuals:
			continue
		var rel := Transform3D(xf.basis, xf.origin - origin)
		if not (made["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():      # an old tree in snow is its tree and nothing else
			_join(a, made["arrays"], rel)
		if made.has("glow"):
			_join(gl, made["glow"], rel)
		var wt: PackedVector3Array = made["water"]
		for q in wt:
			wv.append(rel * q)
			var e := 1.0 - q.length() / 2.9 if kind == "pool" else 0.55
			wu.append(Vector2(clampf(e, 0.0, 1.0), 1.0 if kind == "brook" else 0.0))
	var kids: Array = []
	if visuals and not a.is_empty():
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _packed(a))
		mesh.surface_set_material(0, mat)
		if not gl.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _packed(gl))
			mesh.surface_set_material(1, glow_mat)
		var mi := MeshInstance3D.new()
		mi.name = "NaturePieces"
		mi.mesh = mesh
		mi.position = origin
		mi.visibility_range_end = RANGE_M + 90.0
		mi.set_instance_shader_parameter(&"tree_like", 2.0)
		kids.append(mi)
	if not wv.is_empty():
		var w: Array = []
		w.resize(Mesh.ARRAY_MAX)
		var wn := PackedVector3Array()
		wn.resize(wv.size())
		wn.fill(Vector3.UP)
		for t in range(0, wv.size(), 3):
			if (wv[t + 1] - wv[t]).cross(wv[t + 2] - wv[t]).y > 0.0:      # front faces are clockwise
				var h := wv[t + 1]
				wv[t + 1] = wv[t + 2]
				wv[t + 2] = h
				var hu := wu[t + 1]
				wu[t + 1] = wu[t + 2]
				wu[t + 2] = hu
		w[Mesh.ARRAY_VERTEX] = wv
		w[Mesh.ARRAY_NORMAL] = wn
		w[Mesh.ARRAY_TEX_UV] = wu
		var wm := ArrayMesh.new()
		wm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, w)
		wm.surface_set_material(0, pool_mat)
		var wi := MeshInstance3D.new()
		wi.name = "NaturePools"
		wi.mesh = wm
		wi.position = origin
		wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wi.visibility_range_end = RANGE_M + 90.0
		kids.append(wi)
	return {"kids": kids, "boxes": boxes, "count": its.size()}


static func _join(into: Dictionary, a: Array, xf: Transform3D) -> void:
	if into.is_empty():
		into.merge({"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "w": PackedVector2Array(), "i": PackedInt32Array()})
	var base: int = (into["v"] as PackedVector3Array).size()
	var vs: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var turn := Transform3D(xf.basis, Vector3.ZERO)
	into["v"].append_array(vs)
	into["n"].append_array(turn * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	into["c"].append_array(a[Mesh.ARRAY_COLOR])
	into["u"].append_array(a[Mesh.ARRAY_TEX_UV])
	var w := PackedVector2Array()
	for q: Vector2 in a[Mesh.ARRAY_TEX_UV2]:
		var t := xf * Vector3(q.x, 0, q.y)
		w.append(Vector2(t.x, t.z))
	into["w"].append_array(w)
	var ii := PackedInt32Array()
	for i: int in a[Mesh.ARRAY_INDEX]:
		ii.append(base + i)
	into["i"].append_array(ii)


static func _packed(d: Dictionary) -> Array:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d["v"]
	a[Mesh.ARRAY_NORMAL] = d["n"]
	a[Mesh.ARRAY_COLOR] = d["c"]
	a[Mesh.ARRAY_TEX_UV] = d["u"]
	a[Mesh.ARRAY_TEX_UV2] = d["w"]
	a[Mesh.ARRAY_INDEX] = d["i"]
	return a
