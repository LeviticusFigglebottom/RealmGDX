extends "res://world/nature/fine_mesh.gd"
## The set pieces of the woods and meadows, each grown from its own seed so no two are alike: fallen giants, root
## arches a rider passes under, mushroom rings, old wells and walls, standing stones, pools, ant hills, orchards,
## hedgerows, bones and burnt ground. Real metres, y 0 on the ground, turned and placed by NaturePlaces.
## `solids` gathers what a body cannot walk through: [centre, size, yaw].

const FineFlora := preload("res://world/nature/fine_flora.gd")
const PAL := {
	"bark": ["#4a3a2a", "#574534", "#3e3024", "#665240"], "dead": ["#8a8272", "#9a917e", "#746c5e"], "char": ["#1e1916", "#2a2320", "#15110f"],
	"moss": ["#4e7430", "#648a3a", "#7c9a44", "#416428"], "leaf": ["#3f6a2c", "#4e7c34", "#5e8c3c", "#355a28"], "fern": ["#3a6a30", "#4c7e3a", "#649448"],
	"stone": ["#7e7c74", "#8c8a80", "#6e6c66", "#98958a"], "dark": ["#4c4c4a", "#5a5956", "#403f3e"], "capred": ["#b83424", "#c84430"], "capbrown": ["#8a5a36", "#a0703f"],
	"stem": ["#e4d8c0", "#d6c8ac"], "spot": ["#f8f0de", "#f0e6cc"], "glow": ["#58c8d8", "#80e8e0", "#3aa8c8"], "bone": ["#d8d0b8", "#c8bea2", "#e4dcc8"],
	"wood": ["#8a6844", "#9a7850", "#765638"], "plank": ["#6e5238", "#7c5e42", "#5e452e"], "needle": ["#7a5232", "#8a6038", "#684428"], "iron": ["#4a4846", "#5c5650", "#6a4a38"],
	"cloth": ["#7a2e2a", "#8a3a30", "#5e2422"], "blue": ["#34486e", "#425a84"], "straw": ["#c09a4e", "#d0ac5e", "#a88442"], "blossom": ["#f2c8d8", "#fae4ec", "#e8a8c0"],
	"apple": ["#c03824", "#d8582e", "#d8a83a"], "white": ["#f4f0e8", "#ffffff"], "earth": ["#5e4832", "#6c543a", "#503c2a"], "thorn": ["#3a2a2a", "#4a3634", "#2c2020"],
	"water": ["#1c3a40", "#20444a"], "lily": ["#4a7a3a", "#5c8c44"], "gold": ["#e0b040", "#f0c858"],
}
const KINDS := ["mushroom_ring", "fallen_giant", "boulders", "root_arch", "old_tree", "stump_ring", "ant_hill", "old_well", "old_wall", "standing_stones", "pool",
	"camp_ashes", "cairn", "orchard", "hives", "hedgerow", "bones", "burnt", "battle", "thorn_arch", "glow_ring", "blossom_ring", "shrine", "dolmen", "brook"]

var solids: Array = []
var water := PackedVector3Array()      # triangles of still or slow water, drawn with nature_pool.gdshader


## {arrays, glow?, solids, water?: [centre, radius]} of one piece. Any thread.
static func make(kind: String, key: int, level := NEAR) -> Dictionary:
	var m: RefCounted = (load("res://world/nature/nature_pieces.gd") as GDScript).new()
	m.set(&"sd", key)
	m.set(&"lod", level)
	m.call(&"set_groups", PAL)
	m.call(&"_piece", kind)
	var out: Dictionary = m.call(&"result")
	out["solids"] = m.get(&"solids")
	out["water"] = m.get(&"water")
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
		var cc := col("moss" if mossy else role, r(), tone * (1.12 if nm.y > 0.5 else 0.95))
		cc.a = 0.95 if nm.y > 0.5 else 0.8
		tri(p8[f[0]], p8[f[1]], p8[f[2]], nm, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)
		tri(p8[f[0]], p8[f[2]], p8[f[3]], nm, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)


func _mushroom(o: Vector3, h: float, rad: float, role: String, spots := false, lit := false) -> void:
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
		var cg := col("stem", float(s % 2) * 0.9, 0.8)
		tri(tip + e1, tip + e2, tip, Vector3.DOWN, cg, cg, cg, Vector3.ZERO, STONE, Vector2.ZERO)


func _fern(o: Vector3, s: float) -> void:
	for k in 9:
		var a := TAU * float(k) / 9.0 + r() * 0.4
		var u := _ring_pt(a, 1.0)
		var mid := o + u * 0.30 * s + Vector3(0, 0.34 * s, 0)
		leaf(o, mid - o, 0.46 * s, 0.13 * s, Vector3.UP, col("fern", r(), 0.75), col("fern", r(), 1.0), 0.3)
		leaf(mid, u + Vector3(0, -0.25, 0), 0.36 * s, 0.15 * s, (Vector3.UP + u * 0.5).normalized(), col("fern", r(), 0.95), col("fern", r(), 1.3), 0.6)


## A whole tree from FineFlora set into the piece, scaled.
func _tree(o: Vector3, yaw: float, scale: float, form: String, key: int, params: Dictionary, groups: Dictionary, trunk_w := 0.6) -> void:
	var gg := {}
	for role: String in groups:
		gg[role] = PAL[groups[role]]
	gg["moss"] = PAL["moss"]
	var t: Dictionary = FineFlora.build(form, key, params, gg, {}, lod)
	var a: Array = t["arrays"]
	var base := v.size()
	var b := Basis(Vector3.UP, yaw)
	for q: Vector3 in a[Mesh.ARRAY_VERTEX]:
		v.append(b * (q * scale) + o)
	for q2: Vector3 in a[Mesh.ARRAY_NORMAL]:
		n.append(b * q2)
	c.append_array(a[Mesh.ARRAY_COLOR])
	uv.append_array(a[Mesh.ARRAY_TEX_UV])
	for q3: Vector2 in a[Mesh.ARRAY_TEX_UV2]:
		var w := b * Vector3(q3.x * scale, 0, q3.y * scale) + o
		uv2.append(Vector2(w.x, w.z))
	for i: int in a[Mesh.ARRAY_INDEX]:
		ix.append(base + i)
	if trunk_w > 0.0:
		_solid(o + Vector3(0, 1.5, 0), Vector3(trunk_w, 3.0, trunk_w))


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
		if fey and i % 4 == 0:
			var h := rr(1.1, 2.3)
			_mushroom(o * 1.18, h, h * 0.42, "glow", false, true)
			_solid(o * 1.18 + Vector3(0, h * 0.5, 0), Vector3(0.35, h, 0.35))
			continue
		var s := rr(0.55, 1.35)
		_mushroom(o, 0.20 * s, 0.15 * s, "glow" if fey else ("capred" if i % 3 != 0 else "capbrown"), not fey, fey)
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
	for i in 13:                                       # the root plate: a wheel of torn roots and earth
		var a := TAU * (float(i) + rr(-0.3, 0.3)) / 13.0
		var u := Vector3(rr(-0.45, 0.05), cos(a), sin(a))
		var to := pts[0] + u * rad * rr(2.1, 3.3)
		to.y = maxf(to.y, -0.1)
		bough(pts[0], to, rad * 0.30, 0.03, "bark", 5, rr(-0.1, 0.1), 3, 0.7)
	mass(pts[0] + Vector3(-0.15, 0, 0), Vector3(0.45, rad * 1.7, rad * 1.7), "earth", 0.35, 1.0, 0.0, 0.8, STONE)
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
			_fern(Vector3(o.x, 0, (rad + rr(0.3, 0.7)) * (1.0 if i % 2 == 0 else -1.0)), rr(0.9, 1.3))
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
		_tree(_ring_pt(r() * TAU, big * 0.95), 0.0, 0.85, "birch", sd, {"height": 60, "marks": 12}, {"bark": "white", "mark": "char", "leaf": "leaf"}, 0.25)


## Two old trees whose roots grew over a bank long gone: an arch 3.4 m wide and 3.2 m high, a way through for a rider.
func _root_arch() -> void:
	for side: float in [-1.0, 1.0]:
		var o := Vector3(side * 2.7, 0, 0)
		_tree(o, r() * TAU, 1.55, "round", sd + int(side) * 5, {"height": 66, "crown": 24, "limbs": 5, "girth": 0.24, "kink": 0.7, "moss": 1.0, "roots": 7}, {"bark": "bark", "leaf": "leaf"}, 1.0)
	for i in 7:
		var z := rr(-0.55, 0.55)
		var h := rr(3.1, 3.9)
		var pts := PackedVector3Array([Vector3(-2.5, 1.2 + r(), z * 0.4), Vector3(-1.75, h * 0.82, z), Vector3(-0.6, h, z + rr(-0.2, 0.2)), Vector3(0.6, h * rr(0.95, 1.03), z + rr(-0.2, 0.2)), Vector3(1.75, h * 0.8, z), Vector3(2.5, 1.1 + r(), z * 0.4)])
		limb(pts, PackedFloat32Array([0.24, 0.20, 0.15, 0.14, 0.19, 0.24]), "bark", 6, 0.25, 1.4)
	for i in 14:                                       # moss and rootlets hang from it, above a rider's hat
		var x := rr(-1.5, 1.5)
		leaf(Vector3(x, 3.2, rr(-0.5, 0.5)), Vector3(0, -1, 0), rr(0.2, 0.42), 0.10, Vector3(0, 0.3, 1), col("moss", r(), 0.8), col("moss", r(), 1.2), 0.8)
	for i in 6:
		_fern(Vector3((2.0 + r()) * (1.0 if i % 2 == 0 else -1.0), 0, rr(-1.6, 1.6)), rr(0.7, 1.1))


## One great tree, hollow at the foot, older than the road.
func _old_tree() -> void:
	_tree(Vector3.ZERO, r() * TAU, 2.05, "round", sd, {"height": 70, "crown": 34, "limbs": 7, "girth": 0.30, "kink": 0.9, "moss": 0.9, "roots": 9, "flat": 0.62, "dens": 17.0}, {"bark": "bark", "leaf": "leaf"}, 1.7)
	for i in 9:                                        # the dark mouth of the hollow
		var a := lerpf(-0.36, 0.36, float(i) / 8.0)
		var hh := 1.5 * cos(a * 3.2) + 0.12
		var u := Vector3(sin(a), 0, cos(a)) * 1.02
		var u2 := Vector3(sin(a + 0.09), 0, cos(a + 0.09)) * 1.02
		var cc := col("char", 0.1, 0.6)
		cc.a = 0.2
		tri(u, u + Vector3(0, hh, 0), u2, Vector3(sin(a), 0, cos(a)), cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO)
		tri(u + Vector3(0, hh, 0), u2 + Vector3(0, hh * 0.97, 0), u2, Vector3(sin(a), 0, cos(a)), cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO)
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
	leaf(Vector3(-0.02, h - 0.03, -0.02), Vector3(0.35, 0.55, 0.05), 0.22, 0.14, Vector3(0, 0.2, 1), col("iron", 0.5, 1.4), col("iron", 0.5, 2.0), 0.0)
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
			if course == 2 and i % 4 == 1:
				continue
			var a := TAU * (float(i) + 0.5 * float(course % 2)) / 9.0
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
				var ce := Vector3(x + 0.31 * float(k % 2), 0.13 + 0.29 * float(k), 0) if leg == 0 else Vector3(0, 0.13 + 0.29 * float(k), x + 0.31 * float(k % 2) + 0.4)
				_block(ce, Vector3(0.60, 0.30, w) if leg == 0 else Vector3(w, 0.30, 0.60), rr(-0.05, 0.05), "stone", 0.45 if k == courses - 1 else 0.25)
			var h := 0.29 * float(courses)
			if h > 0.3:
				_solid(Vector3(x, h * 0.5, 0) if leg == 0 else Vector3(0, h * 0.5, x + 0.4), Vector3(0.62, h, w) if leg == 0 else Vector3(w, h, 0.62))
	for i in 9:
		_block(Vector3(rr(0.8, 4.2), 0.07, rr(0.7, 3.0)), Vector3(0.45, 0.26, 0.35) * rr(0.7, 1.0), r() * TAU, "stone", 0.7, rr(-0.4, 0.4))
	for i in 46:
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
		if i % 5 == 3:
			_block(o + Vector3(0, 0.22, 0), Vector3(h, 0.44, 0.85), a + 0.6, "stone", 0.8)
			_solid(o + Vector3(0, 0.22, 0), Vector3(h, 0.44, 0.85), a + 0.6)
			continue
		var tilt := rr(-0.14, 0.14)
		_block(o + Vector3(0, h * 0.45, 0), Vector3(0.44, h * 1.1, 0.95), -a, "stone", 0.35, tilt)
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
		if i % 3 == 0:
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
		bough(Vector3(x, 0, -2.9), Vector3(x + rr(-0.05, 0.05), 1.35, -1.75), 0.035, 0.022, "dead" if i % 3 == 0 else "bark", 4, 0.0, 1)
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
		leaf(Vector3(0.21, y + 0.85 - 0.1 * float(i), 0.05), Vector3(1.0, -0.25 - 0.1 * float(i), 0.15), 0.55, 0.10, Vector3(0, 0.3, 1), col(["cloth", "blue", "gold"][i], 0.5, 0.9), col(["cloth", "blue", "gold"][i], 0.5, 1.2), 1.1)


## Apple trees in their old rows, windfalls in the grass, a ladder nobody took in.
func _orchard() -> void:
	for j in 3:
		for i in 3:
			if (i * 3 + j * 5 + sd) % 7 == 3:
				continue
			var o := Vector3((float(i) - 1.0) * 6.2 + rr(-0.4, 0.4), 0, (float(j) - 1.0) * 6.2 + rr(-0.4, 0.4))
			_tree(o, r() * TAU, 1.15, "round", sd + i * 7 + j, {"height": 40, "crown": 22, "limbs": 5, "girth": 0.19, "kink": 0.8, "berries": 0.06, "flat": 0.78, "dens": 13.0}, {"bark": "bark", "leaf": "leaf", "berry": "apple"}, 0.45)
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
		crown(Vector3(x, 0.72 + rr(-0.08, 0.1), rr(-0.1, 0.1)), Vector3(q, 0.80, 0.62), "leaf", 40.0, 0.17, 0.0, 0.55, 0.35, rr(0.85, 1.12))
		for j in 9:
			if r() < 0.75:
				var a := r() * TAU
				leaf(Vector3(x + cos(a) * q, 0.75 + rr(-0.2, 0.75), sin(a) * 0.66), Vector3(cos(a), 0.5, sin(a)), 0.07, 0.07, Vector3(cos(a), 0.4, sin(a)), col("white", r(), 0.95), col("blossom", r(), 1.0), 0.4)


func _hedgerow() -> void:
	_hedge(13.0)
	for i in 5:
		_solid(Vector3((float(i) - 2.0) * 2.6, 0.75, 0), Vector3(2.6, 1.5, 1.1))
	_tree(Vector3(rr(-3.0, 3.0), 0, 0), 0.0, 1.3, "round", sd, {"height": 58, "crown": 21, "tall": 1.1}, {"bark": "bark", "leaf": "leaf"}, 0.5)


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
			if (i + int(s) + sd) % 6 == 2:
				continue
			var o := along(pts, 0.25 + 0.09 * float(i))
			var h := rr(0.75, 1.05)
			limb(PackedVector3Array([o, o + Vector3(0.05, h * 0.55, 0.62 * s), o + Vector3(0.12, h * 0.30, 0.88 * s), o + Vector3(0.16, -o.y - 0.05, 0.66 * s)]), PackedFloat32Array([0.05, 0.045, 0.038, 0.02]), "bone", 5, 0.1)
	mass(Vector3(2.35, 0.24, 0.15), Vector3(0.42, 0.27, 0.27), "bone", 0.25, 1.0, 0.0, 1.0, STONE)
	for s2: float in [-1.0, 1.0]:
		limb(PackedVector3Array([Vector3(2.25, 0.42, 0.15 + 0.18 * s2), Vector3(2.1, 0.72, 0.15 + 0.50 * s2), Vector3(2.4, 0.98, 0.15 + 0.62 * s2)]), PackedFloat32Array([0.06, 0.045, 0.01]), "bone", 5)
	_solid(Vector3(0, 0.45, 0), Vector3(3.2, 0.9, 1.2))


## A stand that burnt: black poles, ash, the first fireweed.
func _burnt() -> void:
	for i in 7:
		var o := _ring_pt(2.4 * float(i) + r(), rr(0.8, 5.2))
		_tree(o, r() * TAU, rr(0.9, 1.5), "snag", sd + i, {"height": rr(40, 84), "roots": 4}, {"bark": "char"}, 0.4)
	for i in 6:
		mass(_ring_pt(r() * TAU, rr(0.5, 4.5)) + Vector3(0, 0.02, 0), Vector3(rr(0.6, 1.2), 0.07, rr(0.5, 1.1)), "char", 0.3, rr(0.9, 2.2), 0.0, 1.0, STONE, -0.2)
	for i in 3:
		var o2 := _ring_pt(r() * TAU, rr(1.0, 4.0)) + Vector3(0, 0.13, 0)
		var d := _ring_pt(r() * TAU, rr(0.8, 1.6))
		limb(PackedVector3Array([o2 - d, o2, o2 + d]), PackedFloat32Array([0.15, 0.14, 0.09]), "char", 6, 0.2)


## Where a fight ended: spears, split shields, a wheel, crows' work done.
func _battle() -> void:
	for i in 11:
		var o := _ring_pt(r() * TAU, rr(0.5, 4.8))
		var lean_v := Vector3(rr(-0.6, 0.6), rr(1.2, 2.0), rr(-0.6, 0.6))
		bough(o - Vector3(0, 0.1, 0), o + lean_v, 0.02, 0.016, "wood", 4, 0.0, 1)
		if i % 2 == 0:
			leaf(o + lean_v, lean_v, 0.24, 0.07, Vector3(0, 0.2, 1), col("iron", r(), 1.2), col("iron", r(), 1.8), 0.0)
		elif i % 3 == 0:
			for k in 3:
				leaf(o + lean_v * (0.95 - 0.12 * float(k)), Vector3(0.9, -0.6, 0.2), rr(0.4, 0.75), 0.16, Vector3(0, 0.2, 1), col("cloth", r(), 0.8), col("cloth", r(), 1.2), 1.0)
	for i in 5:
		var o2 := _ring_pt(r() * TAU, rr(0.8, 4.2)) + Vector3(0, 0.08, 0)
		_put(o2, r() * TAU, func() -> void:
			var role := "cloth" if r() < 0.5 else "blue"
			for s in 9:
				var a1 := TAU * float(s) / 9.0
				var a2 := TAU * float(s + 1) / 9.0
				var cc := col(role if s % 3 != 0 else "plank", r(), 1.0)
				var nm := Vector3(0.2, 1.0, 0.1).normalized()
				tri(Vector3(0, 0.10, 0), Vector3(cos(a1) * 0.42, 0.10 * cos(a1), sin(a1) * 0.42), Vector3(cos(a2) * 0.42, 0.10 * cos(a2), sin(a2) * 0.42), nm, cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO, true))
	_put(Vector3(rr(-2, 2), 0.02, rr(-2, 2)), r() * TAU, func() -> void:
		for s in 12:
			var a3 := TAU * float(s) / 12.0
			var a4 := TAU * float(s + 1) / 12.0
			bough(Vector3(cos(a3) * 0.62, 0.62 + sin(a3) * 0.60, 0.2 * sin(a3)), Vector3(cos(a4) * 0.62, 0.62 + sin(a4) * 0.60, 0.2 * sin(a4)), 0.045, 0.045, "plank", 4, 0.0, 1)
			if s % 2 == 0 and s != 4:
				bough(Vector3(0, 0.62, 0), Vector3(cos(a3) * 0.6, 0.62 + sin(a3) * 0.58, 0.2 * sin(a3)), 0.025, 0.025, "wood", 4, 0.0, 1))
	mass(Vector3(0.5, 0.05, -0.6), Vector3(1.7, 0.42, 1.0), "earth", 0.25, 1.0, 0.0, 1.0, STONE, -0.2, "moss", 0.75)


## A tunnel of thorn over the path: 3.2 m wide, 3 m high.
func _thorn_arch() -> void:
	for ring in 5:
		var z := (float(ring) - 2.0) * 1.05
		for i in 3:
			var h := rr(3.05, 3.6)
			var w := rr(1.9, 2.4)
			var pts := PackedVector3Array([Vector3(-w, -0.1, z + rr(-0.2, 0.2)), Vector3(-w * 0.92, h * 0.62, z + rr(-0.2, 0.2)), Vector3(-w * 0.40, h, z + rr(-0.3, 0.3)), Vector3(w * 0.40, h * rr(0.96, 1.04), z + rr(-0.3, 0.3)), Vector3(w * 0.92, h * 0.6, z + rr(-0.2, 0.2)), Vector3(w, -0.1, z + rr(-0.2, 0.2))])
			limb(pts, PackedFloat32Array([0.10, 0.08, 0.055, 0.055, 0.08, 0.10]), "thorn", 5, 0.2)
			for k in 12:
				var o := along(pts, rr(0.12, 0.88))
				var out := Vector3(o.x, maxf(o.y - 1.2, 0.0), 0).normalized()
				var d := (out + Vector3(rr(-0.7, 0.7), rr(-0.3, 0.7), rr(-0.7, 0.7))).normalized()
				var cc := col("thorn", r(), 1.6)
				tri(o - Vector3(0, 0.02, 0), o + Vector3(0, 0.02, 0), o + d * 0.22, d.cross(Vector3.RIGHT).normalized(), cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO, true)
				if k % 3 == 0:
					leaf(o, d, 0.20, 0.10, out, col("leaf", r(), 0.45), col("cloth", r(), 0.9), 0.3)
	for s: float in [-1.0, 1.0]:
		_solid(Vector3(2.3 * s, 1.2, 0), Vector3(0.8, 2.4, 4.6))


func _blossom_ring() -> void:
	for i in 6:
		var a := TAU * float(i) / 6.0
		_tree(_ring_pt(a, 6.0), r() * TAU, rr(1.05, 1.35), "round", sd + i, {"height": 46, "crown": 23, "limbs": 5, "girth": 0.17, "kink": 0.8, "tall": 0.95, "dens": 18.0, "leaf_m": 0.24}, {"bark": "bark", "leaf": "blossom"}, 0.45)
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
	_block(Vector3(0, 0.95, -0.25), Vector3(0.95, 1.3, 0.42), 0.0, "stone", 0.3)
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
			leaf(o2, Vector3(cos(b), 0.5, sin(b)), 0.055, 0.04, Vector3.UP, col(["blossom", "gold", "blue"][i % 3], 0.4, 1.0), col(["blossom", "gold", "white"][i % 3], 0.8, 1.1), 0.0)
	_solid(Vector3(0, 0.7, -0.15), Vector3(1.4, 1.4, 0.9))
	for i in 3:
		_fern(_ring_pt(rr(3.4, 6.0), rr(1.1, 1.7)), rr(0.7, 1.0))


## Three uprights and a capstone, a room for the dead with the door gone.
func _dolmen() -> void:
	for q: Array in [[Vector3(-1.15, 0.95, 0), Vector3(0.45, 2.1, 1.7)], [Vector3(1.15, 0.95, 0), Vector3(0.45, 2.1, 1.7)], [Vector3(0, 0.95, -0.95), Vector3(1.9, 2.0, 0.42)]]:
		_block(q[0], q[1], rr(-0.06, 0.06), "stone", 0.4)
		_solid(q[0], q[1])
	_stone(Vector3(0, 2.28, -0.05), Vector3(1.95, 0.42, 1.55), 0.9)
	for i in 5:
		_stone(_ring_pt(r() * TAU, rr(2.1, 3.2)) + Vector3(0, 0.12, 0), Vector3(0.45, 0.3, 0.38), 0.8, false)


## A brook that wells up among stones, winds some 15 m through moss and sinks away again, with a log bridge over it.
func _brook() -> void:
	const N := 16
	var mids := PackedVector3Array()
	var wide := PackedFloat32Array()
	for i in N + 1:
		var t := float(i) / float(N)
		mids.append(Vector3(1.5 * sin(t * 6.0 + float(sd % 7)) * sin(PI * t), 0.05, lerpf(-7.5, 7.5, t)))
		wide.append(0.95 * pow(sin(PI * lerpf(0.06, 0.94, t)), 0.6))
	for i in N:
		var a := mids[i] - Vector3(wide[i], 0, 0)
		var b := mids[i] + Vector3(wide[i], 0, 0)
		var e := mids[i + 1] - Vector3(wide[i + 1], 0, 0)
		var f := mids[i + 1] + Vector3(wide[i + 1], 0, 0)
		water.append_array([a, b, e, b, f, e])
	for i in 46:
		var t2 := rr(0.0, 1.0)
		var s := 1.0 if i % 2 == 0 else -1.0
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
			_fern(o3 + Vector3(rr(1.3, 1.9) * (1.0 if i % 2 == 0 else -1.0), 0, 0), rr(0.7, 1.2))
	for i in 40:
		var o4 := along(mids, rr(0.1, 0.95)) + Vector3(rr(0.75, 1.1) * (1.0 if i % 2 == 0 else -1.0), 0, 0)
		if absf(o4.z) > 1.2:
			leaf(o4, Vector3(rr(-0.2, 0.2), 1.0, rr(-0.2, 0.2)), rr(0.4, 0.9), 0.035, Vector3(0, 0.5, 1), col("fern", r(), 0.75), col("fern", r(), 1.3), 0.8)
	var mid := along(mids, 0.5)
	for s2: float in [-0.42, 0.0, 0.42]:
		limb(PackedVector3Array([mid + Vector3(-2.3, 0.0, s2), mid + Vector3(0, 0.10, s2), mid + Vector3(2.3, 0.0, s2)]), PackedFloat32Array([0.20, 0.20, 0.19]), "bark", 7, 0.12, 0.8)
	_solid(mid + Vector3(0, 0.12, 0), Vector3(4.2, 0.30, 1.2))
	for x: float in [-1.8, 0.0, 1.8]:
		bough(mid + Vector3(x, 0, 0.72), mid + Vector3(x, 1.1, 0.76), 0.05, 0.04, "bark", 4, 0.0, 1)
	bough(mid + Vector3(-2.0, 1.05, 0.76), mid + Vector3(2.0, 1.03, 0.76), 0.045, 0.04, "bark", 5, 0.0, 2)
