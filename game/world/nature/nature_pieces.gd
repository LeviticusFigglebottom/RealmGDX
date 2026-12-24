extends "res://world/nature/fine_mesh.gd"
## The set pieces of the woods and meadows, each grown from its own seed so no two are alike: fallen giants, root
## arches a rider passes under, mushroom rings, old wells and walls, standing stones, pools, ant hills, orchards,
## hedgerows, bones and burnt ground. Real metres, y 0 on the ground, turned and placed by NaturePlaces.
## `solids` gathers what a body cannot walk through: [centre, size, yaw].

const Plants := preload("res://world/nature/plant_meshes.gd")   # its palette() is the theme's: lands/nature_palette.json `pieces`
const KINDS := ["mushroom_ring", "fallen_giant", "boulders", "root_arch", "old_tree", "stump_ring", "ant_hill", "old_well", "old_wall", "standing_stones", "pool",
	"camp_ashes", "cairn", "orchard", "hives", "hedgerow", "bones", "burnt", "battle", "thorn_arch", "glow_ring", "blossom_ring", "shrine", "dolmen", "brook",
	"rock_arch", "great_bones", "dead_tree"]

var solids: Array = []
var dress := ""
var trees: Array = []                  # [variant, where, size]: the piece's own trees, drawn with the rest of the flora
var water := PackedVector3Array()      # triangles of still or slow water, drawn with nature_pool.gdshader


## {arrays, glow?, solids, water?: [centre, radius]} of one piece. Any thread.
## `p_dress`: what the land makes of it (lands/nature_places.json `dress`): dry and frozen lands grow no fern, moss or mushroom on it.
static func make(kind: String, key: int, level := NEAR, p_dress := "") -> Dictionary:
	var m: RefCounted = (load("res://world/nature/nature_pieces.gd") as GDScript).new()
	m.set(&"sd", key)
	m.set(&"lod", level)
	m.set(&"dress", p_dress)
	var pal: Dictionary = Plants.palette()["pieces"]
	if p_dress != "":
		pal = pal.duplicate()
		pal.merge((Plants.palette()["pieces_dress"] as Dictionary).get(p_dress, {}), true)
	m.call(&"set_groups", pal)
	m.call(&"_piece", kind)
	var out: Dictionary = m.call(&"result")
	out["solids"] = m.get(&"solids")
	out["water"] = m.get(&"water")
	out["trees"] = m.get(&"trees")
	return out


func _solid(ce: Vector3, size: Vector3, yaw := 0.0) -> void:
	solids.append([ce, size, yaw])


func _ring_pt(a: float, d: float) -> Vector3:
	return Vector3(cos(a) * d, 0.0, sin(a) * d)


## Runs `fn` with everything it builds moved to `at_p` and turned by `yaw`.
func _put(at_p: Vector3, yaw: float, fn: Callable) -> void:
	var o0 := org
	var t0 := turn_y
	org = o0 + at_p.rotated(Vector3.UP, t0)
	turn_y = t0 + yaw
	fn.call()
	org = o0
	turn_y = t0


func _stone(ce: Vector3, rad: Vector3, moss := 0.5, solid := true, role := "stone") -> void:
	mass(ce, rad, role, 0.40, 1.0, 0.0, 0.95, STONE, -0.45, "moss", 1.0 - moss * 0.85)
	if solid and rad.y > 0.28:
		_solid(ce, Vector3(rad.x * 1.55, rad.y * 1.7, rad.z * 1.55))


## A squared block of masonry, its corners knocked.
func _block(ce: Vector3, size: Vector3, yaw: float, role := "stone", moss := 0.3, tilt := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt)
	var h := size * 0.5
	var p8: Array[Vector3] = []
	for k in 8:
		var q := Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z)
		p8.append(ce + b * (q * Vector3(rr(0.90, 1.0), rr(0.90, 1.0), rr(0.90, 1.0))))
	var tone := rr(0.82, 1.12)
	for f: Array in [[0, 1, 3, 2, Vector3(0, 0, -1)], [5, 4, 6, 7, Vector3(0, 0, 1)], [4, 0, 2, 6, Vector3(-1, 0, 0)], [1, 5, 7, 3, Vector3(1, 0, 0)], [2, 3, 7, 6, Vector3(0, 1, 0)]]:
		var nm := (b * (f[4] as Vector3)).normalized()
		var hh := r()
		var mossy := has("moss") and hh < moss * (1.4 if nm.y > 0.5 else (0.7 if nm.z < 0.0 else 0.3))
		var cc := col("moss" if mossy else role, r(), tone * (1.05 if nm.y > 0.5 else 0.92) * (0.62 if mossy else 1.0))
		cc.a = 0.95 if nm.y > 0.5 else 0.8
		tri(p8[f[0]], p8[f[1]], p8[f[2]], nm, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)
		tri(p8[f[0]], p8[f[2]], p8[f[3]], nm, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)


func _mushroom(o: Vector3, h: float, rad: float, role: String, spots := false, lit := false) -> void:
	if dress != "" and not lit:
		return
	limb(PackedVector3Array([o - Vector3(0, 0.03, 0), o + Vector3(0, h, 0)]), PackedFloat32Array([rad * 0.34, rad * 0.24]), "stem", 5)
	var sides := 8
	var tip := o + Vector3(0, h, 0)
	for s in sides:
		var a1 := TAU * float(s) / float(sides)
		var a2 := TAU * float(s + 1) / float(sides)
		var e1 := _ring_pt(a1, rad)
		var e2 := _ring_pt(a2, rad)
		var m1 := e1 * 0.62 + Vector3(0, rad * 0.55, 0)
		var m2 := e2 * 0.62 + Vector3(0, rad * 0.55, 0)
		var nm := ((e1 + e2).normalized() + Vector3(0, 0.8, 0)).normalized()
		var c0 := col(role, r(), 0.85)
		var c1 := col("spot" if spots and r() < 0.4 else role, r(), 1.1)
		tri(tip + e1, tip + m1, tip + e2, nm, c0, c1, c0, Vector3.ZERO, STONE, Vector2.ZERO, false, lit)
		tri(tip + m1, tip + m2, tip + e2, nm, c1, c1, c0, Vector3.ZERO, STONE, Vector2.ZERO, false, lit)
		tri(tip + m1, tip + Vector3(0, rad * 0.78, 0), tip + m2, (nm + Vector3.UP).normalized(), c1, c1, c1, Vector3.ZERO, STONE, Vector2.ZERO, false, lit)
		var cg := col("stem", float(posmod(s, 2)) * 0.9, 0.8)
		tri(tip + e1, tip + e2, tip, Vector3.DOWN, cg, cg, cg, Vector3.ZERO, STONE, Vector2.ZERO)


func _fern(o: Vector3, s: float) -> void:
	if dress != "":
		return
	for k in 9:
		var a := TAU * float(k) / 9.0 + r() * 0.4
		var u := _ring_pt(a, 1.0)
		var mid := o + u * 0.30 * s + Vector3(0, 0.34 * s, 0)
		leaf(o, mid - o, 0.46 * s, 0.13 * s, Vector3.UP, col("fern", r(), 0.75), col("fern", r(), 1.0), 0.3)
		leaf(mid, u + Vector3(0, -0.25, 0), 0.36 * s, 0.15 * s, (Vector3.UP + u * 0.5).normalized(), col("fern", r(), 0.95), col("fern", r(), 1.3), 0.6)


## A whole tree of the piece: one of the flora's own variants, so it has its levels, its shade and its collision like any
## other tree (NaturePlaces.add_trees). `k` its size against the usual one.
func _tree(o: Vector3, variant: String, k: float) -> void:
	trees.append([String((DRESSED.get(dress, {}) as Dictionary).get(variant, variant)), org + o.rotated(Vector3.UP, turn_y), k])


const DRESSED := {"sand": {"birch_young": "juniper_snag"}, "red": {"birch_young": "juniper_snag"}, "ash": {"birch_young": "charred_snag"}, "white": {"birch_young": "birch_bare", "oak_old": "oak_dead", "oak_b": "oak_dead", "apple_wild": "birch_bare", "blossom": "birch_bare"}}


func _piece(kind: String) -> void:
	stream(1000)
	match kind:
		"mushroom_ring", "glow_ring": _mushroom_ring(kind == "glow_ring")
		"fallen_giant": _fallen_giant()
		"boulders": _boulders()
		"root_arch": _root_arch()
		"old_tree": _old_tree()
		"stump_ring": _stump_ring()
		"ant_hill": _ant_hill()
		"old_well": _old_well()
		"old_wall": _old_wall()
		"standing_stones": _standing_stones()
		"pool": _pool()
		"camp_ashes": _camp()
		"cairn": _cairn()
		"orchard": _orchard()
		"hives": _hives()
		"hedgerow": _hedgerow()
		"bones": _bones()
		"rock_arch": _rock_arch()
		"great_bones": _great_bones()
		"dead_tree": _dead_tree()
		"burnt": _burnt()
		"battle": _battle()
		"thorn_arch": _thorn_arch()
		"blossom_ring": _blossom_ring()
		"shrine": _shrine()
		"dolmen": _dolmen()
		"brook": _brook()


func _mushroom_ring(fey: bool) -> void:
	var rad := rr(2.0, 3.0)
	var count := 17
	for i in count:
		var a := TAU * (float(i) + rr(-0.25, 0.25)) / float(count)
		var o := _ring_pt(a, rad * rr(0.94, 1.07))
		if fey and posmod(i, 4) == 0:
			var h := rr(1.1, 2.3)
			_mushroom(o * 1.18, h, h * 0.42, "glow", false, true)
			_solid(o * 1.18 + Vector3(0, h * 0.5, 0), Vector3(0.35, h, 0.35))
			continue
		var s := rr(0.9, 2.1)
		_mushroom(o, 0.20 * s, 0.15 * s, "glow" if fey else ("capred" if posmod(i, 3) != 0 else "capbrown"), not fey, fey)
		if r() < 0.6:
			_mushroom(o + Vector3(rr(-0.25, 0.25), 0, rr(-0.25, 0.25)), 0.11 * s, 0.09 * s, "glow" if fey else "capred", not fey, fey)
	_stone(Vector3(0, 0.14, 0), Vector3(0.55, 0.32, 0.45), 1.0)
	for i in 4:
		_fern(_ring_pt(r() * TAU, rad * rr(1.3, 1.6)), rr(0.8, 1.2))


## A forest giant thrown by a storm years ago: its root plate stands higher than a man, moss and ferns ride the trunk,
## and a stretch is hollowed high enough to walk under.
func _fallen_giant() -> void:
	var l := rr(8.5, 11.5)
	var rad := rr(0.55, 0.75)
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 9:
		var t := float(i) / 8.0
		pts.append(Vector3(lerpf(-l * 0.45, l * 0.55, t), lerpf(rad * 1.5, rad * 0.45, t) + rr(-0.05, 0.05), rr(-0.15, 0.15)))
		rs.append(rad * lerpf(1.08, 0.40, t))
	limb(pts, rs, "bark", 10, 0.22, 1.7)
	for i in 8:
		var q := pts[i].lerp(pts[i + 1], 0.5)
		_solid(q, Vector3(l / 8.0, rs[i] * 1.8, rs[i] * 1.7))
	for i in 24:                                       # the root plate: a torn wheel of roots with the earth still in it
		var a := TAU * (float(i) + rr(-0.4, 0.4)) / 24.0
		var l2 := rad * (rr(2.3, 3.4) if posmod(i, 3) == 0 else rr(1.5, 2.2))
		var bend := rr(-0.5, 0.5)
		var u := Vector3(0, cos(a), sin(a))
		var u2 := Vector3(rr(-0.35, 0.15), cos(a + bend), sin(a + bend))
		var mid := pts[0] + u * l2 * 0.55 + Vector3(rr(-0.12, 0.05), 0, 0)
		var to := mid + u2 * l2 * 0.5
		mid.y = maxf(mid.y, 0.05)
		to.y = maxf(to.y, -0.1)
		var q := rad * (0.24 if posmod(i, 3) == 0 else 0.13)
		limb(PackedVector3Array([pts[0], mid, to]), PackedFloat32Array([q, q * 0.6, 0.012]), "bark", 5, 0.3, 0.3)
	for i in 5:
		var a2 := TAU * float(i) / 5.0 + 0.4
		mass(pts[0] + Vector3(-0.10, cos(a2) * rad * 0.95, sin(a2) * rad * 0.95), Vector3(0.20, rad * rr(0.7, 1.0), rad * rr(0.7, 1.0)), "earth", 0.55, rr(0.7, 1.0), 0.0, 0.8, STONE, -1.0, "moss", 0.5)
	_solid(pts[0], Vector3(0.9, rad * 3.6, rad * 3.6))
	for i in 5:
		var f := along(pts, rr(0.4, 0.95))
		bough(f, f + Vector3(rr(0.3, 1.2), rr(0.5, 1.6), rr(-1.3, 1.3)), 0.11, 0.02, "bark", 5, 0.0, 3, 0.4)
	for i in 9:
		var t2 := rr(0.08, 0.92)
		var o := along(pts, t2)
		var on_top := i < 4
		if on_top:
			_fern(o + Vector3(0, rad * lerpf(1.0, 0.42, t2), 0), rr(0.55, 0.85))
		else:
			_fern(Vector3(o.x, 0, (rad + rr(0.3, 0.7)) * (1.0 if posmod(i, 2) == 0 else -1.0)), rr(0.9, 1.3))
	for i in 12:                                       # shelf mushrooms in steps along one flank
		var t3 := rr(0.2, 0.9)
		var o2 := along(pts, t3) + Vector3(0, rr(-0.1, 0.35) * rad, rad * lerpf(1.0, 0.45, t3) * 0.92)
		leaf(o2, Vector3(rr(-0.3, 0.3), 0.05, 1.0), rr(0.2, 0.34), 0.34, Vector3.UP, col("capbrown", r(), 0.9), col("straw", r(), 1.1), 0.0, 1.0, false, 0.04)
	for i in 5:
		_mushroom(Vector3(rr(-l * 0.4, l * 0.4), 0, rr(0.9, 1.6)), rr(0.08, 0.2), rr(0.07, 0.14), "capbrown")


func _boulders() -> void:
	var k := 3 + int(r() * 3.0)
	var big := rr(1.0, 1.9)
	for i in k:
		var q := big * (1.0 if i == 0 else rr(0.30, 0.62))
		var d := 0.0 if i == 0 else big * rr(1.15, 1.7)
		var ce := _ring_pt(2.4 * float(i) + r(), d) + Vector3(0, q * 0.42, 0)
		_stone(ce, Vector3(q * rr(0.95, 1.3), q * rr(0.8, 1.05), q * rr(0.85, 1.15)), rr(0.5, 1.0))
	for i in 5:
		_fern(_ring_pt(r() * TAU, big * rr(1.3, 2.1)), rr(0.7, 1.2))
	if r() > 0.5:                                      # a birch that found a crack
		_tree(_ring_pt(r() * TAU, big * 1.25), "birch_young", 1.0)


## Two old trees whose roots grew over a bank long gone: an arch 3.4 m wide and 3.2 m high, a way through for a rider.
func _root_arch() -> void:
	for side: float in [-1.0, 1.0]:
		var o := Vector3(side * 2.7, 0, 0)
		_tree(o, "oak_b", 1.45)
	for i in 7:
		var z := rr(-0.55, 0.55)
		var h := rr(3.1, 3.9)
		var pts := PackedVector3Array([Vector3(-2.5, 1.2 + r(), z * 0.4), Vector3(-1.75, h * 0.82, z), Vector3(-0.6, h, z + rr(-0.2, 0.2)), Vector3(0.6, h * rr(0.95, 1.03), z + rr(-0.2, 0.2)), Vector3(1.75, h * 0.8, z), Vector3(2.5, 1.1 + r(), z * 0.4)])
		limb(pts, PackedFloat32Array([0.24, 0.20, 0.15, 0.14, 0.19, 0.24]), "bark", 6, 0.25, 1.4)
	for i in 14:                                       # moss and rootlets hang from it, above a rider's hat
		var x := rr(-1.5, 1.5)
		leaf(Vector3(x, 3.2, rr(-0.5, 0.5)), Vector3(0, -1, 0), rr(0.2, 0.42), 0.10, Vector3(0, 0.3, 1), col("moss", r(), 0.8), col("moss", r(), 1.2), 0.8)
	for i in 6:
		_fern(Vector3((2.0 + r()) * (1.0 if posmod(i, 2) == 0 else -1.0), 0, rr(-1.6, 1.6)), rr(0.7, 1.1))


## One great tree, older than the road, ferns and toadstools at its feet.
func _old_tree() -> void:
	_tree(Vector3.ZERO, "oak_old", 1.3)
	for i in 7:
		_fern(_ring_pt(r() * TAU, rr(1.9, 3.4)), rr(0.8, 1.2))
	for i in 6:
		_mushroom(_ring_pt(r() * TAU, rr(1.5, 2.2)), rr(0.10, 0.22), rr(0.08, 0.16), "capred", true)


func _stump(o: Vector3, rad: float, h: float) -> void:
	limb(PackedVector3Array([o - Vector3(0, 0.1, 0), o + Vector3(0, h * 0.3, 0), o + Vector3(0, h, 0)]), PackedFloat32Array([rad * 1.5, rad * 1.1, rad]), "bark", 9, 0.12, 0.9)
	for s in 9:
		var e1 := _ring_pt(TAU * float(s) / 9.0, rad * 0.97)
		var e2 := _ring_pt(TAU * float(s + 1) / 9.0, rad * 0.97)
		var top := o + Vector3(0, h, 0)
		var c0 := col("wood", 0.2, 1.0)
		var c1 := col("wood", 0.7, 1.35)
		tri(top + e1 * 0.55, top + e2 * 0.55, top, Vector3.UP, c1, c1, c0, Vector3.ZERO, WOOD, Vector2.ZERO)
		tri(top + e1, top + e2, top + e1 * 0.55, Vector3.UP, c0, c0, c1, Vector3.ZERO, WOOD, Vector2.ZERO)
		tri(top + e2, top + e2 * 0.55, top + e1 * 0.55, Vector3.UP, c0, c1, c1, Vector3.ZERO, WOOD, Vector2.ZERO)
	if h > 0.3:
		_solid(o + Vector3(0, h * 0.5, 0), Vector3(rad * 1.7, h, rad * 1.7))


## Where the woodcutters worked: stumps, a stacked cord, chips, an axe left in the block.
func _stump_ring() -> void:
	for i in 5:
		_stump(_ring_pt(1.3 * float(i) + r(), 0.0 if i == 0 else rr(2.0, 4.6)), rr(0.26, 0.46), rr(0.28, 0.62))
	var h := 0.62
	bough(Vector3(0.05, h - 0.02, 0), Vector3(0.52, h + 0.42, 0.1), 0.022, 0.018, "wood", 5)
	leaf(Vector3(-0.02, h - 0.03, -0.02), Vector3(0.35, 0.55, 0.05), 0.22, 0.14, Vector3(0, 0.2, 1), col("rust", 0.5, 1.4), col("rust", 0.5, 2.0), 0.0)
	_put(Vector3(rr(2.4, 3.2), 0, rr(-1.5, 1.5)), r() * TAU, func() -> void:
		for row in 3:
			for k in 6 - row:
				var x := (float(k) - float(5 - row) * 0.5) * 0.27
				var y := 0.13 + 0.235 * float(row)
				limb(PackedVector3Array([Vector3(x, y, -0.6), Vector3(x, y, 0.6)]), PackedFloat32Array([0.13, 0.125]), "bark", 6, 0.1)
				for e: float in [-1.0, 1.0]:
					for s in 6:
						var a1 := TAU * float(s) / 6.0
						var a2 := TAU * float(s + 1) / 6.0
						var ce := Vector3(x, y, 0.605 * e)
						var cc := col("wood", r(), 1.4)
						tri(ce, ce + Vector3(cos(a1), sin(a1), 0) * 0.115, ce + Vector3(cos(a2), sin(a2), 0) * 0.115, Vector3(0, 0, e), cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO))
	_solid(Vector3(2.8, 0.35, 0), Vector3(1.5, 0.7, 1.4))


func _ant_hill() -> void:
	mass(Vector3(0, 0.35, 0), Vector3(1.05, 0.95, 0.95), "needle", 0.25, 1.0, 0.0, 1.0, STONE, -0.36)
	_solid(Vector3(0, 0.5, 0), Vector3(1.3, 1.0, 1.2))
	for i in 60:
		var d := Vector3(rr(-1, 1), rr(0.1, 1), rr(-1, 1)).normalized()
		leaf(Vector3(d.x * 1.0, 0.35 + d.y * 0.92, d.z * 0.9), Vector3(rr(-1, 1), rr(-0.4, 0.2), rr(-1, 1)), 0.16, 0.016, d, col("needle", r(), 1.0), col("straw", r(), 1.1), 0.0)
	_stump(Vector3(0.95, 0, 0.5), 0.30, 0.5)
	for i in 3:
		_fern(_ring_pt(r() * TAU, rr(1.5, 2.2)), rr(0.8, 1.1))


## A well nobody draws from: a ring of worn stones, a broken frame, ivy, the bucket on its side.
func _old_well() -> void:
	for course in 3:
		for i in 9:
			if course == 2 and posmod(i, 4) == 1:
				continue
			var a := TAU * (float(i) + 0.5 * float(posmod(course, 2))) / 9.0
			_block(_ring_pt(a, 0.98) + Vector3(0, 0.14 + 0.29 * float(course), 0), Vector3(0.30, 0.30, 0.66), -a, "stone", 0.55)
	for i in 9:
		var cc := col("char", 0.0, 0.5)
		cc.a = 0.1
		tri(_ring_pt(TAU * float(i) / 9.0, 0.88) + Vector3(0, 0.34, 0), _ring_pt(TAU * float(i + 1) / 9.0, 0.88) + Vector3(0, 0.34, 0), Vector3(0, 0.32, 0), Vector3.UP, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)
	_solid(Vector3(0, 0.45, 0), Vector3(2.1, 0.9, 2.1))
	bough(Vector3(-1.15, -0.1, 0), Vector3(-1.10, 2.25, 0.03), 0.085, 0.07, "plank", 4, 0.0, 2, 0.6)
	bough(Vector3(1.15, -0.1, 0), Vector3(1.28, 1.45, 0.10), 0.085, 0.07, "plank", 4, 0.0, 2, 0.6)
	bough(Vector3(-1.12, 2.1, 0), Vector3(1.0, 0.95, 0.5), 0.06, 0.05, "plank", 4, 0.0, 2, 0.4)
	_put(Vector3(1.7, 0.16, 1.0), 0.8, func() -> void:
		limb(PackedVector3Array([Vector3(-0.17, 0, 0), Vector3(0.17, 0.02, 0)]), PackedFloat32Array([0.15, 0.18]), "wood", 8))
	for i in 34:
		var a2 := rr(0.6, 3.6)
		var o := _ring_pt(a2, 1.14) + Vector3(0, rr(0.05, 0.85), 0)
		leaf(o, Vector3(rr(-0.5, 0.5), rr(-0.8, 0.2), rr(-0.5, 0.5)), 0.13, 0.12, _ring_pt(a2, 1.0), col("leaf", r(), 0.7), col("leaf", r(), 1.1), 0.25)
	for i in 3:
		_fern(_ring_pt(r() * TAU, rr(1.6, 2.4)), rr(0.8, 1.1))


## The corner of a house or fold that the wood took back.
func _old_wall() -> void:
	var w := 0.52
	for leg in 2:
		var n_len := 7 if leg == 0 else 5
		for i in n_len:
			var x := 0.62 * float(i)
			var fall := clampf(1.65 - 0.24 * float(i) + rr(-0.25, 0.25), 0.22, 1.8)
			var courses := int(ceil(fall / 0.30))
			for k in courses:
				var ce := Vector3(x + 0.31 * float(posmod(k, 2)), 0.13 + 0.29 * float(k), 0) if leg == 0 else Vector3(0, 0.13 + 0.29 * float(k), x + 0.31 * float(posmod(k, 2)) + 0.4)
				_block(ce, Vector3(0.60, 0.30, w) if leg == 0 else Vector3(w, 0.30, 0.60), rr(-0.05, 0.05), "stone", 0.45 if k == courses - 1 else 0.25)
			var h := 0.29 * float(courses)
			if h > 0.3:
				_solid(Vector3(x, h * 0.5, 0) if leg == 0 else Vector3(0, h * 0.5, x + 0.4), Vector3(0.62, h, w) if leg == 0 else Vector3(w, h, 0.62))
	for i in 9:
		_block(Vector3(rr(0.8, 4.2), 0.07, rr(0.7, 3.0)), Vector3(0.45, 0.26, 0.35) * rr(0.7, 1.0), r() * TAU, "stone", 0.7, rr(-0.4, 0.4))
	for i in (46 if dress == "" else 0):
		var on_a := r() < 0.6
		var t := rr(0.0, 2.6)
		var y := rr(0.0, 1.35)
		var o := Vector3(t, y, 0.30) if on_a else Vector3(0.30, y, t)
		leaf(o, Vector3(rr(-0.6, 0.6), rr(-0.9, 0.1), rr(-0.6, 0.6)), 0.15, 0.14, Vector3(0, 0.2, 1) if on_a else Vector3(1, 0.2, 0), col("leaf", r(), 0.7), col("leaf", r(), 1.1), 0.25)
	for i in 4:
		_fern(Vector3(rr(0.6, 3.6), 0, rr(0.6, 2.8)), rr(0.8, 1.2))


## Stones somebody raised, before the kingdoms. Some lean, some have fallen.
func _standing_stones() -> void:
	var rad := rr(3.6, 5.0)
	var count := 7 + int(r() * 3.0)
	for i in count:
		var a := TAU * float(i) / float(count)
		var o := _ring_pt(a, rad)
		var h := rr(1.7, 2.8)
		if posmod(i, 5) == 3:
			_block(o + Vector3(0, 0.22, 0), Vector3(h, 0.44, 0.85), a + 0.6, "stone", 0.8)
			_solid(o + Vector3(0, 0.22, 0), Vector3(h, 0.44, 0.85), a + 0.6)
			continue
		var tilt := rr(-0.14, 0.14)
		mass(o + Vector3(sin(tilt), h * 0.46, 0), Vector3(0.36, h * 0.62, 0.62), "stone", 0.30, 1.0, 0.0, 0.95, STONE, -0.76, "moss", 0.72)
		_solid(o + Vector3(0, h * 0.5, 0), Vector3(0.6, h, 1.0), -a)
	_block(Vector3(0, 0.24, 0), Vector3(1.6, 0.48, 1.0), r() * TAU, "dark", 0.5)
	_solid(Vector3(0, 0.24, 0), Vector3(1.3, 0.48, 1.3))


## A still pool in a rim of stones, lilies on it, rushes at one end. The water is NaturePlaces' (its mirror).
func _pool() -> void:
	for i in 18:
		water.append_array([Vector3(0, 0.05, 0), _ring_pt(TAU * float(i + 1) / 18.0, 2.9) + Vector3(0, 0.05, 0), _ring_pt(TAU * float(i) / 18.0, 2.9) + Vector3(0, 0.05, 0)])
	for i in 21:
		var a := TAU * (float(i) + rr(-0.2, 0.2)) / 21.0
		var q := rr(0.24, 0.50)
		_stone(_ring_pt(a, rr(2.75, 3.05)) + Vector3(0, q * 0.18, 0), Vector3(q * 1.3, q * 0.7, q), 0.8, false)
	for i in 11:
		var o := _ring_pt(r() * TAU, rr(0.5, 2.3)) + Vector3(0, 0.055, 0)
		var s := rr(0.13, 0.24)
		for k in 7:                                    # a pad with its notch
			var a1 := TAU * float(k) / 8.0
			var a2 := TAU * float(k + 1) / 8.0
			var cc := col("lily", r(), 1.0)
			tri(o, o + _ring_pt(a1, s), o + _ring_pt(a2, s), Vector3.UP, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)
		if posmod(i, 3) == 0:
			for k in 8:
				var b := TAU * float(k) / 8.0
				leaf(o + Vector3(0, 0.01, 0), Vector3(cos(b), 0.9, sin(b)), 0.13, 0.05, Vector3.UP, col("blossom", 0.1, 1.0), col("white", 0.9, 1.0), 0.0)
	for i in 26:
		var a3 := rr(-0.7, 0.7)
		var o2 := _ring_pt(a3, rr(2.4, 3.2))
		leaf(o2, Vector3(rr(-0.15, 0.15), 1.0, rr(-0.15, 0.15)), rr(0.7, 1.4), 0.035, Vector3(0, 0.5, 1), col("fern", r(), 0.7), col("straw", r(), 1.0), 0.8)
	for i in 4:
		_fern(_ring_pt(rr(1.4, 5.0), rr(3.3, 3.9)), rr(0.8, 1.1))


## A traveller's cold camp: a ring of ash, log seats, a lean-to of boughs.
func _camp() -> void:
	for i in 9:
		_stone(_ring_pt(TAU * float(i) / 9.0, 0.55) + Vector3(0, 0.06, 0), Vector3(0.17, 0.12, 0.13), 0.1, false)
	mass(Vector3(0, 0.02, 0), Vector3(0.46, 0.08, 0.46), "char", 0.3, 1.0, 0.0, 1.0, STONE, -0.2)
	for i in 5:
		var a := r() * TAU
		bough(_ring_pt(a, 0.40) + Vector3(0, 0.07, 0), _ring_pt(a + 2.7, 0.22) + Vector3(0, 0.14, 0), 0.045, 0.03, "char", 5, 0.0, 1)
	for i in 2:
		var a2 := 0.9 + 2.2 * float(i)
		var o := _ring_pt(a2, 1.55) + Vector3(0, 0.17, 0)
		var d := _ring_pt(a2 + PI * 0.5, 0.75)
		limb(PackedVector3Array([o - d, o, o + d]), PackedFloat32Array([0.20, 0.19, 0.18]), "bark", 7, 0.15, 0.7)
		_solid(o, Vector3(0.38, 0.38, 1.5), -a2)
	for i in 9:                                        # the lean-to
		var x := lerpf(-1.1, 1.1, float(i) / 8.0)
		bough(Vector3(x, 0, -2.9), Vector3(x + rr(-0.05, 0.05), 1.35, -1.75), 0.035, 0.022, "dead" if posmod(i, 3) == 0 else "bark", 4, 0.0, 1)
	bough(Vector3(-1.25, 1.33, -1.75), Vector3(1.25, 1.33, -1.75), 0.05, 0.045, "bark", 5, 0.0, 2)
	for s: float in [-1.0, 1.0]:
		bough(Vector3(1.2 * s, -0.05, -1.7), Vector3(1.15 * s, 1.42, -1.75), 0.05, 0.04, "bark", 5, 0.0, 1)
	for i in 60:
		var t := r()
		var o2 := Vector3(rr(-1.2, 1.2), lerpf(0.05, 1.38, t), lerpf(-2.92, -1.78, t))
		leaf(o2, Vector3(rr(-0.4, 0.4), -0.8, -0.6), 0.34, 0.12, Vector3(0, 0.7, -0.7), col("fern", r(), 0.6), col("needle", r(), 1.2), 0.1)
	_solid(Vector3(0, 0.6, -2.3), Vector3(2.4, 1.2, 1.1))


func _cairn() -> void:
	var y := 0.0
	for k in 7:
		var q := lerpf(0.85, 0.20, float(k) / 6.0)
		for i in (6 if k < 2 else (3 if k < 4 else 1)):
			var a := 2.4 * float(i) + r()
			var d := q * 0.62 if k < 4 else 0.0
			_stone(_ring_pt(a, d) + Vector3(0, y + q * 0.2, 0), Vector3(q * 0.62, q * 0.34, q * 0.55), 0.35, false)
		y += q * 0.40
	_solid(Vector3(0, y * 0.5, 0), Vector3(1.3, y, 1.3))
	bough(Vector3(0.1, y * 0.6, 0), Vector3(0.22, y + 0.95, 0.05), 0.03, 0.02, "dead", 4, 0.0, 2)
	for i in 3:
		leaf(Vector3(0.21, y + 0.85 - 0.1 * float(i), 0.05), Vector3(1.0, -0.25 - 0.1 * float(i), 0.15), 0.55, 0.10, Vector3(0, 0.3, 1), col(["cloth", "blue", "yolk"][i], 0.5, 0.9), col(["cloth", "blue", "yolk"][i], 0.5, 1.2), 1.1)


## Apple trees in their old rows, windfalls in the grass, a ladder nobody took in.
func _orchard() -> void:
	for j in 3:
		for i in 3:
			if posmod(i * 3 + j * 5 + sd, 7) == 3:
				continue
			var o := Vector3((float(i) - 1.0) * 6.2 + rr(-0.4, 0.4), 0, (float(j) - 1.0) * 6.2 + rr(-0.4, 0.4))
			_tree(o, "apple_wild", 0.95)
			for k in 7:
				gem(o + _ring_pt(r() * TAU, rr(0.6, 2.0)) + Vector3(0, 0.045, 0), 0.045, 0.05, "apple", false)
	for s: float in [-1.0, 1.0]:
		bough(Vector3(1.3 + 0.2 * s, 0, 0.6), Vector3(0.7 + 0.16 * s, 2.5, 0.35), 0.03, 0.026, "wood", 4, 0.0, 1)
	for k in 7:
		var t := (float(k) + 0.7) / 7.6
		bough(Vector3(lerpf(1.1, 0.54, t), 2.5 * t, lerpf(0.6, 0.35, t)), Vector3(lerpf(1.5, 0.86, t), 2.5 * t, lerpf(0.6, 0.35, t)), 0.02, 0.02, "wood", 4, 0.0, 1)


## Straw skeps on a plank by a hedge.
func _hives() -> void:
	_block(Vector3(0, 0.42, 0), Vector3(3.2, 0.07, 0.62), 0.0, "plank", 0.1)
	for x: float in [-1.35, 0.0, 1.35]:
		_block(Vector3(x, 0.19, 0), Vector3(0.14, 0.4, 0.5), 0.0, "plank", 0.2)
	for i in 3:
		var x2 := -1.05 + 1.05 * float(i)
		for k in 6:
			var y := 0.48 + 0.085 * float(k)
			var q := 0.29 * sqrt(maxf(1.0 - pow(float(k) / 6.3, 2.2), 0.02))
			limb(PackedVector3Array([Vector3(x2, y, 0), Vector3(x2, y + 0.095, 0)]), PackedFloat32Array([q, q * 0.95]), "straw", 10, 0.03)
		mass(Vector3(x2, 0.98, 0), Vector3(0.11, 0.07, 0.11), "straw", 0.1, 1.1, 0.0, 1.0, STONE)
		var cc := col("char", 0.0, 0.7)
		tri(Vector3(x2 - 0.05, 0.50, 0.292), Vector3(x2 + 0.05, 0.50, 0.292), Vector3(x2, 0.60, 0.285), Vector3(0, 0, 1), cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO)
	_solid(Vector3(0, 0.5, 0), Vector3(3.2, 1.0, 0.6))
	_put(Vector3(0, 0, -1.6), 0.0, _hedge.bind(6.0))


## A run of old hedge with a standard tree grown out of it.
func _hedge(l: float) -> void:
	var k := int(l / 0.95)
	for i in k:
		var x := (float(i) - float(k - 1) * 0.5) * 0.95
		var q := rr(0.62, 0.85)
		crown(Vector3(x, 0.86 + rr(-0.08, 0.14), rr(-0.1, 0.1)), Vector3(q, 0.98, 0.70), "leaf", 40.0, 0.17, 0.0, 0.55, 0.35, rr(0.42, 0.62))
		for j in 16:
			if r() < 0.75:
				var a := r() * TAU
				leaf(Vector3(x + cos(a) * q, 0.95 + rr(-0.2, 0.85), sin(a) * 0.74), Vector3(cos(a), 0.5, sin(a)), 0.10, 0.10, Vector3(cos(a), 0.4, sin(a)), col("white", r(), 0.95), col("blossom", r(), 1.0), 0.4)


func _hedgerow() -> void:
	_hedge(13.0)
	for i in 5:
		_solid(Vector3((float(i) - 2.0) * 2.6, 0.75, 0), Vector3(2.6, 1.5, 1.1))
	_tree(Vector3(rr(-3.0, 3.0), 0, 0), "oak_b", 0.95)


## What the wolves or the winter left: a great beast's ribs in the grass.
func _bones() -> void:
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 8:
		var t := float(i) / 7.0
		pts.append(Vector3(lerpf(-1.9, 1.7, t), 0.16 + 0.42 * sin(PI * t), rr(-0.06, 0.06)))
		rs.append(0.085)
	limb(pts, rs, "bone", 6, 0.35)
	for i in 6:
		for s: float in [-1.0, 1.0]:
			if posmod(i + int(s) + sd, 6) == 2:
				continue
			var o := along(pts, 0.25 + 0.09 * float(i))
			var h := rr(0.75, 1.05)
			limb(PackedVector3Array([o, o + Vector3(0.05, h * 0.55, 0.62 * s), o + Vector3(0.12, h * 0.30, 0.88 * s), o + Vector3(0.16, -o.y - 0.05, 0.66 * s)]), PackedFloat32Array([0.05, 0.045, 0.038, 0.02]), "bone", 5, 0.1)
	mass(Vector3(2.35, 0.24, 0.15), Vector3(0.42, 0.27, 0.27), "bone", 0.25, 1.0, 0.0, 1.0, STONE)
	for s2: float in [-1.0, 1.0]:
		limb(PackedVector3Array([Vector3(2.25, 0.42, 0.15 + 0.18 * s2), Vector3(2.1, 0.72, 0.15 + 0.50 * s2), Vector3(2.4, 0.98, 0.15 + 0.62 * s2)]), PackedFloat32Array([0.06, 0.045, 0.01]), "bone", 5)
	_solid(Vector3(0, 0.45, 0), Vector3(3.2, 0.9, 1.2))


## What wind left of a wall of rock: a bow of banded stone a rider passes under, the piece that fell last beside it.
func _rock_arch() -> void:
	var half := rr(4.5, 5.1)
	var high := rr(5.6, 7.2)
	var lean_v := rr(-0.7, 0.7)
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	const N := 12
	for i in N + 1:
		var t := float(i) / float(N)
		var a := PI * (1.0 - t)
		var up := pow(sin(a), 0.62)                     # steep legs, a flat back
		pts.append(Vector3(cos(a) * half * lerpf(1.0, 0.86, up), -0.5 + (high + 0.5) * up, lean_v * sin(a) + rr(-0.12, 0.12)))
		rs.append(lerpf(1.55, 0.72, pow(sin(a), 0.8)) * rr(0.90, 1.12) * (1.12 if t < 0.5 else 1.0))
	strata = 0.9
	limb(pts, rs, "stone", 9, 0.30)
	strata = 0.0
	for s2: float in [-1.0, 1.0]:                        # its feet: broad ledges, worn round
		_stone(Vector3(half * s2, 0.35, 0), Vector3(1.75, 0.95, 1.95), 0.25, false)
		_solid(Vector3(half * s2, high * 0.24, 0), Vector3(2.3, high * 0.5, 2.5))
		_solid(Vector3(half * 0.80 * s2, high * 0.62, lean_v * 0.6), Vector3(1.9, high * 0.34, 1.8))
	_solid(Vector3(0, high, lean_v), Vector3(half * 1.35, 1.5, 1.5))
	for i in 5:
		var q := rr(0.35, 0.95)
		_stone(Vector3(rr(2.9, 4.8) * (1.0 if posmod(i, 2) == 0 else -1.0), q * 0.36, rr(2.2, 4.8) * (1.0 if i < 3 else -1.0)), Vector3(q * 1.3, q * 0.8, q), 0.3)


## A beast greater than any that lives now, half in the ground: ribs a rider can look out between, a skull the height of his horse.
func _great_bones() -> void:
	var back := PackedVector3Array()
	var rs := PackedFloat32Array()
	const N := 14
	for i in N:
		var t := float(i) / float(N - 1)
		back.append(Vector3(lerpf(-5.6, 3.6, t), 0.15 + 2.5 * pow(sin(PI * clampf(t * 0.92 + 0.02, 0.0, 1.0)), 0.8) * (0.55 + 0.45 * t), 0.5 * sin(t * 3.2)))
		rs.append(lerpf(0.10, 0.24, sin(PI * t)))
	limb(back, rs, "bone", 7, 0.5)
	for i in N - 2:                                       # the spines on its back
		var o := back[i + 1]
		limb(PackedVector3Array([o, o + Vector3(-0.10, 0.42 * sin(PI * float(i + 1) / float(N)) + 0.12, 0)]), PackedFloat32Array([0.09, 0.03]), "bone", 4)
	for i in 7:
		var t2 := 0.36 + 0.085 * float(i)
		var o2 := along(back, t2)
		var wide := 1.75 * sin(PI * lerpf(0.28, 0.80, float(i) / 6.0))
		for s: float in [-1.0, 1.0]:
			var gone := posmod(i * 2 + (1 if s > 0.0 else 0) + sd, 9)
			if gone == 4:
				continue
			var foot := o2 + Vector3(0.45, -o2.y - 0.15, wide * 0.72 * s)
			var bow := PackedVector3Array([o2, o2 + Vector3(0.05, 0.05, wide * 0.62 * s), o2 + Vector3(0.18, -o2.y * 0.42, wide * 1.08 * s), foot])
			var n := 4 if gone != 7 else 3               # one broke off half way
			limb(bow.slice(0, n), PackedFloat32Array([0.11, 0.10, 0.085, 0.045]).slice(0, n), "bone", 6, 0.12)
			if n == 4:
				_solid(foot.lerp(bow[2], 0.5), Vector3(0.30, bow[2].y + 0.2, 0.30))
	var hd := Vector3(5.1, 0.62, 0.35)
	mass(hd, Vector3(1.05, 0.62, 0.62), "bone", 0.22, 1.0, 0.0, 1.0, STONE, -0.5)
	mass(hd + Vector3(1.15, -0.18, 0.05), Vector3(0.85, 0.36, 0.40), "bone", 0.22, 0.96, 0.0, 1.0, STONE, -0.5)
	for s3: float in [-1.0, 1.0]:
		mass(hd + Vector3(0.42, 0.24, 0.44 * s3), Vector3(0.20, 0.17, 0.12), "dark", 0.15, 0.6, 0.0, 1.0, STONE)
		limb(PackedVector3Array([hd + Vector3(-0.45, 0.34, 0.36 * s3), hd + Vector3(-1.05, 0.95, 0.72 * s3), hd + Vector3(-0.95, 1.75, 0.80 * s3)]), PackedFloat32Array([0.17, 0.12, 0.02]), "bone", 6, 0.1)
		for k in 4:
			limb(PackedVector3Array([hd + Vector3(1.0 + 0.24 * float(k), -0.30, 0.30 * s3), hd + Vector3(1.03 + 0.24 * float(k), -0.62, 0.32 * s3)]), PackedFloat32Array([0.055, 0.01]), "bone", 4)
	_solid(hd + Vector3(0.45, -0.05, 0), Vector3(2.6, 1.15, 1.2))
	_solid(Vector3(-3.6, 0.6, along(back, 0.2).z), Vector3(2.4, 1.1, 0.5))


## One tree that died standing, the only upright thing for a long way: what it dropped lies round it.
func _dead_tree() -> void:
	_tree(Vector3.ZERO, "oak_dead", 1.75)
	for i in 3:
		var o := _ring_pt(2.1 * float(i) + r(), rr(1.6, 2.9)) + Vector3(0, 0.10, 0)
		var d := _ring_pt(r() * TAU, rr(0.5, 1.1))
		limb(PackedVector3Array([o - d, o + Vector3(0, 0.05, 0), o + d]), PackedFloat32Array([0.11, 0.10, 0.05]), "dead", 6, 0.2)
	for i in 4:
		var q := rr(0.20, 0.42)
		_stone(_ring_pt(r() * TAU, rr(1.3, 3.0)) + Vector3(0, q * 0.4, 0), Vector3(q * 1.2, q * 0.8, q), 0.2)


## A stand that burnt: black poles, ash, the first fireweed.
func _burnt() -> void:
	for i in 7:
		var o := _ring_pt(2.4 * float(i) + r(), rr(0.8, 5.2))
		_tree(o, "charred_snag", rr(0.7, 1.3))
	for i in 6:
		mass(_ring_pt(r() * TAU, rr(0.5, 4.5)) + Vector3(0, 0.02, 0), Vector3(rr(0.6, 1.2), 0.07, rr(0.5, 1.1)), "char", 0.3, rr(0.9, 2.2), 0.0, 1.0, STONE, -0.2)
	for i in 3:
		var o2 := _ring_pt(r() * TAU, rr(1.0, 4.0)) + Vector3(0, 0.13, 0)
		var d := _ring_pt(r() * TAU, rr(0.8, 1.6))
		limb(PackedVector3Array([o2 - d, o2, o2 + d]), PackedFloat32Array([0.15, 0.14, 0.09]), "char", 6, 0.2)


## Where a fight ended: spears, split shields, a wheel, crows' work done.
func _battle() -> void:
	for i in 19:
		var o := _ring_pt(r() * TAU, rr(0.5, 4.8))
		var lean_v := Vector3(rr(-0.6, 0.6), rr(1.2, 2.0), rr(-0.6, 0.6))
		bough(o - Vector3(0, 0.1, 0), o + lean_v, 0.02, 0.016, "wood", 4, 0.0, 1)
		if posmod(i, 2) == 0:
			leaf(o + lean_v, lean_v, 0.24, 0.07, Vector3(0, 0.2, 1), col("rust", r(), 1.2), col("rust", r(), 1.8), 0.0)
		elif posmod(i, 3) == 0:
			for k in 3:
				leaf(o + lean_v * (0.95 - 0.12 * float(k)), Vector3(0.9, -0.6, 0.2), rr(0.4, 0.75), 0.16, Vector3(0, 0.2, 1), col("cloth", r(), 0.8), col("cloth", r(), 1.2), 1.0)
	for i in 9:
		var o2 := _ring_pt(r() * TAU, rr(0.8, 4.2)) + Vector3(0, 0.08, 0)
		_put(o2, r() * TAU, func() -> void:
			var role := "cloth" if r() < 0.5 else "blue"
			for s in 9:
				var a1 := TAU * float(s) / 9.0
				var a2 := TAU * float(s + 1) / 9.0
				var cc := col(role if posmod(s, 3) != 0 else "plank", r(), 1.0)
				var nm := Vector3(0.2, 1.0, 0.1).normalized()
				tri(Vector3(0, 0.10, 0), Vector3(cos(a1) * 0.42, 0.10 * cos(a1), sin(a1) * 0.42), Vector3(cos(a2) * 0.42, 0.10 * cos(a2), sin(a2) * 0.42), nm, cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO, true))
	_put(Vector3(rr(-2, 2), 0.02, rr(-2, 2)), r() * TAU, func() -> void:
		for s in 12:
			var a3 := TAU * float(s) / 12.0
			var a4 := TAU * float(s + 1) / 12.0
			bough(Vector3(cos(a3) * 0.62, 0.62 + sin(a3) * 0.60, 0.2 * sin(a3)), Vector3(cos(a4) * 0.62, 0.62 + sin(a4) * 0.60, 0.2 * sin(a4)), 0.045, 0.045, "plank", 4, 0.0, 1)
			if posmod(s, 2) == 0 and s != 4:
				bough(Vector3(0, 0.62, 0), Vector3(cos(a3) * 0.6, 0.62 + sin(a3) * 0.58, 0.2 * sin(a3)), 0.025, 0.025, "wood", 4, 0.0, 1))
	mass(Vector3(0.5, 0.05, -0.6), Vector3(1.7, 0.42, 1.0), "earth", 0.25, 1.0, 0.0, 1.0, STONE, -0.2, "moss", 0.75)


## A tunnel of thorn over the path: 3.2 m wide, 3 m high.
func _thorn_arch() -> void:
	for i in 26:
		var z := rr(-2.5, 2.5)
		var drift := rr(-1.7, 1.7)
		var h := rr(3.05, 4.1)
		var w := rr(1.95, 2.9)
		var rise := rr(0.45, 0.75)
		var from := 1.0 if posmod(i, 2) == 0 else -1.0
		var stop := 5 if r() < 0.55 else 4                  # some canes die back before they come down
		var pts := PackedVector3Array([Vector3(-w * from, -0.1, z), Vector3(-w * 0.95 * from, h * rise, z + drift * 0.2 + rr(-0.2, 0.2)), Vector3(-w * 0.45 * from, h, z + drift * 0.45 + rr(-0.3, 0.3)),
			Vector3(w * 0.35 * from, h * rr(0.93, 1.05), z + drift * 0.7 + rr(-0.3, 0.3)), Vector3(w * 0.95 * from, h * rr(0.62, 0.75), z + drift * 0.9), Vector3(w * rr(1.0, 1.15) * from, rr(-0.1, 0.8), z + drift)]).slice(0, stop + 1)
		var q0 := rr(0.045, 0.10)
		limb(pts, PackedFloat32Array([q0, q0 * 0.85, q0 * 0.65, q0 * 0.5, q0 * 0.35, 0.01]).slice(0, stop + 1), "thorn", 5, 0.3)
		for k in 15:
			var o := along(pts, rr(0.12, 1.0))
			var out := Vector3(o.x, maxf(o.y - 1.2, 0.0), 0).normalized()
			var d := (out + Vector3(rr(-0.7, 0.7), rr(-0.2, 0.7), rr(-0.7, 0.7))).normalized()
			if posmod(k, 3) == 0:
				var cc := col("thorn", r(), 1.7)
				tri(o - Vector3(0, 0.018, 0), o + Vector3(0, 0.018, 0), o + d * 0.17, d.cross(Vector3.RIGHT).normalized(), cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO, true)
			else:
				leaf(o, d, rr(0.16, 0.30), rr(0.09, 0.15), out, col("leaf", r(), 0.45), col("leaf" if posmod(k, 5) != 0 else "cloth", r(), 0.85), 0.35)
	for s: float in [-1.0, 1.0]:
		_solid(Vector3(2.3 * s, 1.2, 0), Vector3(0.8, 2.4, 4.6))


func _blossom_ring() -> void:
	for i in 6:
		var a := TAU * float(i) / 6.0
		_tree(_ring_pt(a, 6.0), "blossom", rr(0.9, 1.15))
	for i in 150:                                      # petals on the grass
		var o := _ring_pt(r() * TAU, 7.5 * sqrt(r())) + Vector3(0, 0.02, 0)
		leaf(o, Vector3(rr(-1, 1), 0.05, rr(-1, 1)), 0.09, 0.07, Vector3.UP, col("blossom", r(), 0.95), col("blossom", r(), 1.0), 0.0)
	_block(Vector3(0, 0.22, 0), Vector3(1.5, 0.12, 0.55), 0.4, "stone", 0.5)
	_block(Vector3(-0.5, 0.08, -0.2), Vector3(0.22, 0.2, 0.45), 0.4, "stone", 0.5)
	_block(Vector3(0.5, 0.08, 0.2), Vector3(0.22, 0.2, 0.45), 0.4, "stone", 0.5)
	_solid(Vector3(0, 0.15, 0), Vector3(1.5, 0.3, 0.6), 0.4)


## A wayside saint older than her name: a niche, candle ends, flowers left yesterday.
func _shrine() -> void:
	_block(Vector3(0, 0.16, 0), Vector3(1.5, 0.34, 1.1), 0.0, "stone", 0.6)
	_block(Vector3(0, 0.95, -0.25), Vector3(0.95, 1.3, 0.42), 0.0, "stone", 0.0)
	for s: float in [-1.0, 1.0]:
		_block(Vector3(0.24 * s, 1.72, -0.12), Vector3(0.70, 0.14, 0.75), 0.0, "dark", 0.7, -0.62 * s)
	var cc := col("char", 0.3, 1.0)
	for k in 6:
		var a1 := PI * float(k) / 6.0
		var a2 := PI * float(k + 1) / 6.0
		tri(Vector3(0, 0.95, -0.03), Vector3(cos(a1) * 0.24, 1.0 + sin(a1) * 0.28, -0.03), Vector3(cos(a2) * 0.24, 1.0 + sin(a2) * 0.28, -0.03), Vector3(0, 0, 1), cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)
	limb(PackedVector3Array([Vector3(0, 0.72, 0.02), Vector3(0, 1.0, 0.02), Vector3(0, 1.13, 0.02)]), PackedFloat32Array([0.11, 0.07, 0.05]), "bone", 6)
	mass(Vector3(0, 1.18, 0.02), Vector3(0.06, 0.075, 0.06), "bone", 0.1, 1.0, 0.0, 1.0, STONE)
	for i in 6:
		var o := Vector3(rr(-0.6, 0.6), 0.33, rr(0.2, 0.48))
		limb(PackedVector3Array([o, o + Vector3(0, rr(0.06, 0.16), 0)]), PackedFloat32Array([0.022, 0.018]), "white", 5)
	for i in 14:
		var o2 := Vector3(rr(-0.65, 0.65), 0.36, rr(0.1, 0.55))
		for k in 5:
			var b := TAU * float(k) / 5.0
			leaf(o2, Vector3(cos(b), 0.5, sin(b)), 0.055, 0.04, Vector3.UP, col(["blossom", "yolk", "blue"][posmod(i, 3)], 0.4, 1.0), col(["blossom", "yolk", "white"][posmod(i, 3)], 0.8, 1.1), 0.0)
	_solid(Vector3(0, 0.7, -0.15), Vector3(1.4, 1.4, 0.9))
	for i in 3:
		_fern(_ring_pt(rr(3.4, 6.0), rr(1.1, 1.7)), rr(0.7, 1.0))


## Three uprights and a capstone, a room for the dead with the door gone.
func _dolmen() -> void:
	for q: Array in [[Vector3(-1.15, 0.95, 0), Vector3(0.45, 2.1, 1.7)], [Vector3(1.15, 0.95, 0), Vector3(0.45, 2.1, 1.7)], [Vector3(0, 0.95, -0.95), Vector3(1.9, 2.0, 0.42)]]:
		_block(q[0], q[1], rr(-0.06, 0.06), "stone", 0.4)
		_solid(q[0], q[1])
	_stone(Vector3(0, 2.32, -0.05), Vector3(1.85, 0.62, 1.50), 0.55)
	for i in 5:
		_stone(_ring_pt(r() * TAU, rr(2.1, 3.2)) + Vector3(0, 0.12, 0), Vector3(0.45, 0.3, 0.38), 0.8, false)


## A brook that wells up among stones, winds some 15 m through moss and sinks away again, with a log bridge over it.
func _brook() -> void:
	const N := 16
	var mids := PackedVector3Array()
	var wide := PackedFloat32Array()
	for i in N + 1:
		var t := float(i) / float(N)
		mids.append(Vector3(1.5 * sin(t * 6.0 + float(posmod(sd, 7))) * sin(PI * t), 0.05, lerpf(-7.5, 7.5, t)))
		wide.append(0.95 * pow(sin(PI * lerpf(0.06, 0.94, t)), 0.6))
	for i in N:
		var a := mids[i] - Vector3(wide[i], 0, 0)
		var b := mids[i] + Vector3(wide[i], 0, 0)
		var e := mids[i + 1] - Vector3(wide[i + 1], 0, 0)
		var f := mids[i + 1] + Vector3(wide[i + 1], 0, 0)
		water.append_array([a, b, e, b, f, e])
	for i in 46:
		var t2 := rr(0.0, 1.0)
		var s := 1.0 if posmod(i, 2) == 0 else -1.0
		var o := along(mids, t2) + Vector3((0.95 * pow(sin(PI * lerpf(0.06, 0.94, t2)), 0.6) + rr(0.0, 0.22)) * s, 0, 0)
		if absf(o.z) < 1.0:
			continue
		var q := rr(0.16, 0.40)
		_stone(Vector3(o.x, q * 0.15, o.z), Vector3(q * 1.2, q * 0.65, q), 0.9, false)
	for i in 5:
		var q2 := rr(0.4, 0.75)
		_stone(Vector3(rr(-0.7, 0.7), q2 * 0.35, -7.7 + rr(-0.5, 0.4)), Vector3(q2 * 1.2, q2, q2), 0.9)
	for i in 9:
		var o3 := along(mids, rr(0.08, 0.92))
		if absf(o3.z) > 1.4:
			_fern(o3 + Vector3(rr(1.3, 1.9) * (1.0 if posmod(i, 2) == 0 else -1.0), 0, 0), rr(0.7, 1.2))
	for i in 40:
		var o4 := along(mids, rr(0.1, 0.95)) + Vector3(rr(0.75, 1.1) * (1.0 if posmod(i, 2) == 0 else -1.0), 0, 0)
		if absf(o4.z) > 1.2:
			leaf(o4, Vector3(rr(-0.2, 0.2), 1.0, rr(-0.2, 0.2)), rr(0.4, 0.9), 0.035, Vector3(0, 0.5, 1), col("fern", r(), 0.75), col("fern", r(), 1.3), 0.8)
	var mid := along(mids, 0.5)
	for s2: float in [-0.42, 0.0, 0.42]:
		limb(PackedVector3Array([mid + Vector3(-2.3, 0.0, s2), mid + Vector3(0, 0.10, s2), mid + Vector3(2.3, 0.0, s2)]), PackedFloat32Array([0.20, 0.20, 0.19]), "bark", 7, 0.12, 0.8)
	_solid(mid + Vector3(0, 0.12, 0), Vector3(4.2, 0.30, 1.2))
	for x: float in [-1.8, 0.0, 1.8]:
		bough(mid + Vector3(x, 0, 0.72), mid + Vector3(x, 1.1, 0.76), 0.05, 0.04, "bark", 4, 0.0, 1)
	bough(mid + Vector3(-2.0, 1.05, 0.76), mid + Vector3(2.0, 1.03, 0.76), 0.045, 0.04, "bark", 5, 0.0, 2)
