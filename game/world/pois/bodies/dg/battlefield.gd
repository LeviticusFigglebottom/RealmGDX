extends RefCounted
## The old battlefield: long grave mounds in rows, a trophy set up where the line broke (a stake in a dead man's mail and helm,
## shields and spears about it, the torn standard behind), broken arms standing thick in the grass, churned ground, a dead tree
## with its crows. By seed the line stood behind sharpened stakes, in a ring of wagons, or before a siege tower that burnt where
## it stuck. `fresh` (the Chronicle's few years): dead under their cloaks, the looters' barrow between them. The barrow is tipped
## when somebody has driven them off; buried, the rows of new graves are drawn; searched, the heap of arms has been turned over.

const D := preload("res://world/pois/bodies/dg/dg_draw_a.gd")
const Own := preload("res://world/pois/bodies/dg/dg_own_a.gd")
const Green := preload("res://world/pois/bodies/poi_green.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var laid := D.used(spec, "laid")
	var looted := D.used(spec, "robbed")
	var gone := D.used(spec, "cleared")
	var years := int((spec.get("facts", {}) as Dictionary).get("years", -1))
	var fresh := years >= 0 and years <= 6 and not laid
	var old := not fresh and D.wear(spec) > 0.25
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var plan := c.rint(0, 2)
	# The mounds: three to five long backs in the grass, none straight.
	var backs: Array[Vector4] = []                           # x, z, half length, turn
	var n := c.rint(3, 5)
	for q in n:
		var x := (float(q) - float(n - 1) * 0.5) * (30.0 / float(n)) + c.rrange(-1.6, 1.6)
		if absf(x) < 3.4:
			x = side * 3.4 if x == 0.0 else signf(x) * 3.4
		backs.append(Vector4(x + c.rrange(-0.8, 0.8), c.rrange(-12.5, -7.5) + absf(x) * 0.25, c.rrange(1.4, 4.0), c.rrange(-0.7, 0.7)))
	var tz := -2.0
	var kx := side * -9.0
	var push := [Vector2(c.rrange(-2.5, 2.5), c.rrange(-2.5, 2.0)), Vector2(c.rrange(-2.5, 2.5), c.rrange(-2.0, 2.5)), Vector2(c.rrange(-3.0, 3.0), c.rrange(-2.0, 3.0))]
	var craters: Array[Vector3] = [Vector3(side * c.rrange(10.5, 15.5), c.rrange(4.5, 11.0), c.rrange(1.1, 2.1)), Vector3(-side * c.rrange(9.5, 15.5), c.rrange(5.5, 11.5), c.rrange(0.9, 1.8))]
	D.land(c, Rect2(-19.0, -15.0, 38.0, 30.0), func(x: float, z: float) -> float:
		var y := 0.0
		for b in backs:
			var p := Vector2(x - b.x, z - b.y).rotated(b.w)
			y = maxf(y, 1.0 - Vector2(p.x / 1.7, maxf(absf(p.y) - b.z, 0.0) / 1.5).length_squared())
		y = maxf(y, 0.8 * (1.0 - Vector2(x / 4.2, (z - tz) / 3.4).length_squared()))
		for cr in craters:
			var d := Vector2(x - cr.x, z - cr.y).length() - cr.z
			y = maxf(y, 0.5 * (1.0 - absf(d) / 0.8))
		return y if y > 0.06 else 0.0, "ground", "soil", "", [], 4, 1, func(x2: float, z2: float) -> bool: return Vector2(x2 / 4.6, (z2 - tz) / 3.8).length() < 1.0)
	for cr2 in craters:
		D.churn(c, "char", cr2.x, cr2.y, cr2.z, cr2.z, 0.3)
	D.churn(c, "soil", side * 6.0, 5.5, 5.2, 3.0)
	D.churn(c, "path", -side * 6.5, 1.5, 3.8, 4.5)
	_trophy(c, 0.0, tz, old, D.used(spec, "names"))
	match plan:
		0: _stakes(c, side)
		1: _wagons(c, side)
		_: _siege_tower(c, side)
	# Kept clear: the ways from the trophy to all there is to do.
	var gx := side * 8.6
	var ways := PackedVector2Array([Vector2(0.0, 16.0), Vector2(0.0, 1.8), Vector2(side * 0.9, 0.5), Vector2(0.0, 1.8), Vector2(side * 2.3, 7.4), Vector2(0.0, 1.8), Vector2(-side * 2.9, 8.2), Vector2(0.0, 1.8), Vector2(gx - side * 1.6, -1.0), Vector2(gx + side * 1.4, 1.3), Vector2(gx - side * 1.7, 0.4)])
	var field := c.vol
	if D.used(spec, "mo_home"):                              # both hosts went home and took them along: thrown as ever, but into another field, so that all else lies where it lay
		c.vol = VoxelVolume.new()
		c.vol.create(Vector3i(c.sx, c.sy, c.sz))
	D.arms(c, side * 5.0 + push[0].x, 3.5 + push[0].y, c.rrange(3.8, 6.0), c.rint(24, 36), old, ways)
	D.arms(c, -side * 5.5 + push[1].x, 1.0 + push[1].y, c.rrange(3.8, 6.0), c.rint(20, 32), old, ways)
	D.arms(c, kx + push[2].x, 8.0 + push[2].y, c.rrange(3.0, 5.0), c.rint(6, 16), old, ways)
	c.vol = field
	var tree := Vector2(-side * c.rrange(12.5, 17.0), c.rrange(-8.0, 2.0))
	D.snag(c, tree.x, tree.y, c.rrange(4.2, 5.2))
	c.take(gx + side * 1.4, 1.3, 0.8, 0.8)
	c.take(gx - side * 1.7, 0.4, 0.9, 0.9)                   # where the spade is to find bare ground
	for q2 in (9 if fresh else (0 if laid else 5)):
		var p2 := Vector2(c.rrange(-11.0, 11.0), c.rrange(-4.0, 10.0))
		if D.near_way(ways, p2) > 1.3 and c.is_free(p2.x, p2.y, 0.5, 0.9):
			D.fallen_man(c, p2.x, p2.y, fresh)
			c.take(p2.x, p2.y, 0.6, 1.0)
	# The rows of those somebody gave a grave of their own.
	for q3 in (12 if laid else 4):
		var at := Vector2(gx + float(q3 % 6) * 1.35 * side, -4.2 + float(q3 / 6) * 3.0)
		D.grave(c, at.x, at.y, laid and q3 >= 4, q3 % 3)
	if laid:
		D.posy(c, gx + side * 1.4, -2.6, 8)
	Own.pick(c, ["tree", "bell", "wheel", "head", "casque", "pyre", "lamp", "ring", "cage"], (side if c.r01() < 0.5 else -side) * c.rrange(11.0, 17.5), c.rrange(9.5, 13.5))
	Own.about(c, Vector2.ZERO, Vector2(11.0, 9.0), Vector2(18.5, 14.5), c.rint(4, 10), ways, 1.8)
	_heap(c, side * 3.6, 7.4, old, looted)
	_barrow(c, -side * 4.7, 8.2, gone, fresh)
	if not gone:                                            # they work by a light of their own
		var li := c.vi(-side * 4.7)
		var lk := c.vk(9.6)
		c.fill("timber", li, c.ground_at(li, lk) - 2, lk, li, c.ground_at(li, lk) + 13, lk)
		c.fill("lamp", li - 1, c.ground_at(li, lk) + 10, lk + 1, li, c.ground_at(li, lk) + 12, lk + 1)
		c.lamp_light("lamp", c.at_m(li, c.ground_at(li, lk) + 12, lk + 3), 0.9, 7.0)
	D.crows(c, tree.x, tree.y, 3, 1.5)
	D.crows(c, 0.0, tz, 1, 0.5)
	_poppies(c, ways, 26 if fresh else 110)
	D.weather(c, spec, 0.3)
	D.hook(c, "act:names", side * 0.9, 0.5, 0.0, PI)              # off the spot, or the place itself takes the key
	D.hook(c, "act:search", side * 2.3, 7.4, 0.0, PI * 0.5 * side)
	D.hook(c, "act:drive", -side * 2.9, 8.2, 0.0, -PI * 0.5 * side)
	D.hook(c, "act:bury", gx - side * 1.6, -1.0, 0.0, PI * 0.5 * side)
	D.hook(c, "dig", gx - side * 1.7, 0.4)
	D.hook(c, "person:seeker", gx + side * 1.4, 1.3, 0.0, PI)


## Poppies, thickest where the ground was opened: they stand in drifts, few on the trodden ways.
static func _poppies(c: PoiCanvas, ways: PackedVector2Array, n: int) -> void:
	for q in n:
		var x := (c.h(q, 401) - 0.5) * 36.0
		var z := (c.h(q, 402) - 0.5) * 28.0
		if VoxelVolume.value_noise(x * 0.33 + 7.0, z * 0.33 + 3.0, c.seed_v + 41) < 0.5 or D.near_way(ways, Vector2(x, z)) < 0.8 or not c.is_free(x, z, 0.2, 0.2):
			continue
		Green.small(c, "poppy", x, z, 0.85 + 0.4 * c.h(q, 403))


## The trophy on its rise: mail and helm on a cross of ash poles, shields hung on it, spears stacked round, the lord's standard.
static func _trophy(c: PoiCanvas, x: float, z: float, old: bool, named: bool) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	var metal := "rust" if old else D.IRON
	if PoiFine.on(c):
		_trophy_carved(c, c.at_m(i, g, k), metal, old, c.rrange(3.8, 6.2))
		c.hook("beast:crow", c.at_m(i, g, k) + Vector3(0.5, 1.48, 0.0), 0.4)
		_names(c, i, k, named)
		return
	c.fill("deadwood", i - 1, g - 3, k - 1, i, g + 22, k)
	c.fill("deadwood", i - 8, g + 17, k - 1, i + 7, g + 18, k)
	c.fill(metal, i - 4, g + 10, k - 2, i + 3, g + 19, k + 1)      # the coat of mail, its sleeves on the cross-piece
	c.fill(metal, i - 7, g + 15, k - 2, i + 6, g + 19, k + 1)
	c.fill("hide", i - 4, g + 12, k + 2, i + 3, g + 12, k + 2)
	c.fill(metal, i - 2, g + 21, k - 2, i + 1, g + 24, k + 1)
	c.fill("dark", i - 2, g + 22, k + 2, i + 1, g + 22, k + 2)
	c.fill(metal, i - 1, g + 25, k - 1, i, g + 26, k)
	for s: int in [-1, 1]:
		var ci := i + s * 9 - (0 if s > 0 else 1)
		c.fill("cloth", ci - 2, g + 8, k + 1, ci + 2, g + 14, k + 1)
		c.fill("cloth", ci - 1, g + 7, k + 1, ci + 1, g + 15, k + 1)
		c.fill(metal, ci, g + 11, k + 2, ci, g + 11, k + 2)
		c.fill("deadwood", ci, g + 14, k, ci, g + 17, k)
	for q in 6:
		var a := PI + float(q) * PI / 5.0
		var f := Vector3(i + cos(a) * 9.0, g - 2, k + sin(a) * 7.0)
		D.line(c, "deadwood", f, Vector3(i + cos(a) * 2.0, g + 25, k + sin(a) * 2.0 - 1.0), 1)
	# The standard, planted behind: the pole broken short of its head on some fields.
	var hv := c.rint(15, 26) * 2
	c.fill("timber", i + 5, g - 3, k - 7, i + 6, g + hv, k - 6)
	c.fill("timber", i + 5, g + hv - 1, k - 7, i + 17, g + hv - 1, k - 7)
	for t in 11:
		var drop := 11 + int(c.h(t, 4) * 6.0) - (int(c.h(t / 2, 9) * 8.0) if old else 0)
		c.fill("cloth", i + 7 + t, g + hv - 1 - drop, k - 7, i + 7 + t, g + hv - 2, k - 7)
	_names(c, i, k, named)


## A dead man's mail and helm on a cross of poles, his men's shields leaning at its foot, spears stacked round, the lord's standard behind.
static func _trophy_carved(c: PoiCanvas, at: Vector3, metal: String, old: bool, high: float) -> void:
	var wood := "deadwood" if old else "timber"
	PoiFine.put(c, "coat", at, Basis.IDENTITY, {"metal": metal, "wood": wood})
	for e: float in [-1.0, 1.0]:
		PoiFine.put(c, "kite_shield", at + Vector3(e * 0.62, 0.02, 0.32), PoiFine.stood(e * 0.35, -0.38), {"metal": metal, "solid": false})
	PoiFine.put(c, "round_shield", at + Vector3(-0.15, 0.36, 0.52), PoiFine.stood(-0.2, PI * 0.5 - 0.35), {"metal": metal, "solid": false})
	for q in 7:                                                   # the spears lean together over it
		var a := PI + (float(q) + c.rrange(-0.2, 0.2)) * PI / 6.0
		var foot := at + Vector3(cos(a) * 1.25, -0.1, sin(a) * 1.0)
		PoiFine.put(c, "spear", foot, PoiFine.stood(atan2(-cos(a), -sin(a)), c.rrange(0.40, 0.50)), {"metal": metal, "wood": wood, "long": c.rrange(2.1, 2.5), "pennon": q in [1, 5]})
	for e2: float in [-1.0, 1.0]:
		PoiFine.put(c, "sword", at + Vector3(e2 * 1.15, 0.0, 0.75), PoiFine.stood(e2 * 0.5, e2 * 0.12), {"metal": metal, "wood": wood})      # theme-lint: ok (a form of PoiFine)
	PoiFine.put(c, "helm", at + Vector3(0.75, 0.04, 0.95), PoiFine.stood(0.9, -0.35), {"metal": metal, "solid": false})      # theme-lint: ok (a form of PoiFine)
	PoiFine.put(c, "banner", at + Vector3(0.35, 0.0, -0.95), PoiFine.stood(-0.12, -0.05), {"metal": metal, "wood": wood, "h": high, "w": 1.5, "drop": minf(high * 0.5, 2.6), "torn": 0.85 if old else 0.3})


## Names scratched in a board at its foot.
static func _names(c: PoiCanvas, i: int, k: int, named: bool) -> void:
	c.fill("plank", i - 5, c.ground_at(i, k + 9), k + 9, i + 4, c.ground_at(i, k + 9) + 4, k + 10)          # low: the arms over it are what one sees
	D.letters(c, i - 4, c.ground_at(i, k + 9) + 3, k + 10, 8, 2, named)


static func _stakes(c: PoiCanvas, side: float) -> void:
	var bend := Vector3(c.rrange(2.4, 5.0), c.rrange(0.15, 0.45), c.rrange(0.0, TAU))
	for q in 26:
		var x := (float(q) - 12.5) * 1.1
		if absf(x) < 1.7 or x * side > 0.0 and x * side < 8.6 or c.h(q, 8, 2) < 0.22:
			continue
		var i := c.vi(x)
		var k := c.vk(bend.x + sin(x * bend.y + bend.z) * 1.6 + absf(x) * 0.12)
		var g := c.ground_at(i, k)
		D.line(c, "deadwood", Vector3(i, g - 2, k - 6), Vector3(i, g + 10 - int(c.h(q, 3) * 4.0), k + 5), 2)


static func _wagons(c: PoiCanvas, side: float) -> void:
	var from := c.rrange(-1.1, 0.1)
	for q in c.rint(3, 5):
		var a := from + float(q) * 0.62
		if absf(cos(a)) * 12.5 < 3.6:                           # the way in goes between them
			continue
		D.broken_cart(c, side * cos(a) * 12.5, 3.0 + sin(a) * 6.8, q % 2 == 0, c.h(q, 12) < 0.4, c.h(q, 13) < 0.6)
	D.broken_cart(c, -side * 8.0, -3.4, true, true, false)


## A siege tower burnt out where it stuck, leaning, three floors of it and a wheel off.
static func _siege_tower(c: PoiCanvas, side: float) -> void:
	var x := side * c.rrange(12.8, 15.8)                     # clear of who searches the field at 10 m
	var z := c.rrange(-4.0, 3.5)
	var g := D.high(c, x, z, 1.8)
	var i := c.vi(x)
	var k := c.vk(z)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			var top := 46 if sx * int(side) > 0 else 30 + int(c.h(sx + 2, sz + 2) * 14.0)
			D.line(c, "char" if sx + sz == 0 else "deadwood", Vector3(i + sx * 12, g - 4, k + sz * 11), Vector3(i + sx * 9 + int(side) * 4, g + top, k + sz * 8), 3)
	for f in 3:
		var y := g + 9 + f * 13
		var off := int(side) * (y - g) / 11
		var hw := 11 - f
		for s in range(-hw, hw + 1, 3):
			if c.h(s, f, 71) < 0.25 + float(f) * 0.18:
				continue
			c.fill("char" if c.h(s, f, 72) < 0.5 else "deadwood", i + s + off, y, k - hw + 1, i + s + off + 1, y, k + hw - 1)
		for e: int in [-1, 1]:
			c.fill("deadwood", i - hw + off, y - 1, k + e * (hw - 1), i + hw + off, y - 1, k + e * (hw - 1) + 1)
			c.fill("deadwood", i + e * hw + off, y - 1, k - hw, i + e * hw + off + 1, y - 1, k + hw)
	# Hides nailed to its face, hanging.
	for h in 5:
		var hx := i - 10 + h * 4
		var top2 := g + 22 + int(c.h(h, 5) * 8.0)
		c.fill("hide", hx + int(side), top2 - 10 + int(c.h(h, 6) * 5.0), k + 10, hx + 3 + int(side), top2, k + 10)
	for e2: int in [-1, 1]:
		D.wheel(c, Vector3(i + e2 * 9, g + 5, k + 13), 5.0, true, "deadwood")
		c.fill("deadwood", i + e2 * 9, g + 5, k + 10, i + e2 * 9, g + 5, k + 13)
	c.take(x, z, 2.2, 2.2)


## Arms thrown together by whoever cleared the field first: turned over, its best gone, when it has been searched.
static func _heap(c: PoiCanvas, x: float, z: float, old: bool, looted: bool) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	var metal := "rust" if old else D.IRON
	if looted:
		D.churn(c, "soil", x, z, 1.3, 1.1, 0.4)
		for q in 5:
			c.fill("plank", i + c.rint(-7, 6), g + 1, k + c.rint(-6, 6), i + c.rint(-2, 2), g + 1, k + c.rint(-1, 1))
		return
	c.vol.fill_cone(Vector3(i, g, k), 5.0, 8.0, 3.0, PackedInt32Array([c.shade(metal, 1)]), 0.1, c.seed_v, false)
	for q2 in 7:
		var a := float(q2) * TAU / 7.0
		c.fill("cloth" if q2 % 2 == 0 else "plank", i + int(cos(a) * 6.0) - 2, g, k + int(sin(a) * 6.0), i + int(cos(a) * 6.0) + 2, g + 4, k + int(sin(a) * 6.0))
		D.line(c, "deadwood", Vector3(i + cos(a) * 3.0, g + 2, k + sin(a) * 3.0), Vector3(i + cos(a) * 9.0, g + 9 + q2 % 3, k + sin(a) * 9.0), 1)
	c.take(x, z, 1.1, 1.1)


## The looters' barrow by the way, sacks on it; tipped over and its load in the mud when they were driven off.
static func _barrow(c: PoiCanvas, x: float, z: float, gone: bool, fresh: bool) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	if gone:
		c.fill("plank", i - 5, g, k - 1, i + 4, g + 5, k)
		D.wheel(c, Vector3(i + 7, g + 3, k), 3.0, true)
		for q in 6:
			c.fill(D.IRON if q % 2 == 0 else "canvas", i - 6 + q * 2, g, k + 3 + q % 3, i - 5 + q * 2, g, k + 6)
		return
	c.fill("plank", i - 5, g + 3, k - 3, i + 4, g + 3, k + 2)
	for s: int in [-3, 2]:
		c.fill("plank", i - 5, g + 4, k + s, i + 4, g + 5, k + s)
		c.fill("timber", i - 10, g + 4, k + s, i - 5, g + 4, k + s)
		c.fill("timber", i - 4, g, k + s, i - 4, g + 2, k + s)
	D.wheel(c, Vector3(i + 6, g + 3, k), 3.0, true)
	c.fill("timber", i + 4, g + 3, k, i + 6, g + 3, k)
	c.fill("canvas", i - 4, g + 4, k - 2, i - 1, g + 7, k + 1)
	c.fill("canvas" if fresh else "hide", i, g + 4, k - 2, i + 3, g + 6, k + 1)
	D.line(c, D.IRON, Vector3(i, g + 6, k), Vector3(i + 5, g + 10, k - 2), 1)
	c.take(x, z, 1.4, 0.8)
