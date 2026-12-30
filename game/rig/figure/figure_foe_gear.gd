class_name FigureFoeGear
extends RefCounted
## What human foes wear on their heads and the villagers never do (monsters lane; looks in data/monsters/people.json):
## the tyrant's great helms, cult masks, a robber's beaked hat, a captain's tricorne. Same list and units as FigureGear:
## `h` the shoulder row, chin about 0, brow 5.5, crown 8 over it, faces +z.


static func wear(g: FigureGear, kind: String) -> void:
	match kind:
		"great_helm":
			_great_helm(g, false)
		"tyrant_helm":
			_great_helm(g, true)
		"skull_mask":
			g._hood(_cloth(g), false)
			_skull(g)
		"antler_skull":
			_stag(g)
		"serpent_mask":
			g._hood(_cloth(g), false)
			_serpent(g, false)
		"serpent_crown":
			g._wrap_head(_cloth(g), 0.34, {pat = FigureOps.FOLDS, pf = 6.0, ps = 0.35}, 5.5, -0.6)
			_serpent(g, true)
		"beak_mask":
			g._brim(_cloth(g), false)
			_beak(g)
		"tricorne":
			_tricorne(g)
		"plumed_wrap":
			_plumed(g)


static func _cloth(g: FigureGear) -> int:
	return g.m(&"hat") if g.b.has(&"hat") else g.m(&"tunic")


static func _bone(g: FigureGear) -> int:
	return g._ramp(&"g_bone", ["#e4dac0", "#c4b898", "#968a6e", "#625942"], VoxelPalette.Surface.STONE)


## A flat-topped helm, closed: a sight like a cut, a gilt cross on the face, breaths below it. The tyrant's is taller,
## keeled, ringed by the tines of a crown, and something looks out of it.
static func _great_helm(g: FigureGear, crowned: bool) -> void:
	var o := g.o
	var H := FigureGear.HEAD
	var h := g.h
	var iron := g.m(&"iron")
	var gilt := g.m(&"latten")
	var dk := g.m(&"dark")
	var top := 9.2 if crowned else 8.5
	o.loft(H, g.m(&"mail"), 0, 2, [[h - 1.3, 0, -0.3, 2.9, 2.65], [h + 0.4, 0, -0.35, 2.7, 2.7]], {pat = FigureOps.MAIL, pf = 4.0, ps = 0.6})
	# the drum: straight sides, a keel down the face
	o.loft(H, iron, 0, 5, [[h + 0.1, 0, -0.15, 2.95, 3.25], [h + 2.6, 0, -0.25, 3.2, 3.5], [h + 5.4, 0, -0.35, 3.25, 3.45], [h + top - 0.5, 0, -0.4, 3.05, 3.2], [h + top, 0, -0.4, 2.6, 2.7]])
	o.loft(H, iron, 0, 2, [[h + 0.2, 0, 2.1, 0.7, 1.6], [h + 2.6, 0, 2.2, 0.8, 1.75], [h + 5.2, 0, 2.0, 0.6, 1.6]], {shade = -0.3})
	o.box(H, -1, g.v(0, 5.6, 0), Vector3(9, 0.13, 9), 0.0, {mode = FigureOps.PAINT, shade = 1.1, only = iron})      # the seam
	o.box(H, dk, g.v(0, 4.55, 3.4), Vector3(2.35, 0.2, 2.2), 0.0, {mode = FigureOps.PAINT})                         # the sight
	o.box(H, -1, g.v(0, 4.9, 3.4), Vector3(2.5, 0.14, 2.2), 0.0, {mode = FigureOps.PAINT, shade = -0.9})
	for sd: int in [-1, 1]:
		for r in 3:
			for c in 2:
				o.box(H, dk, g.v(sd * (1.05 + c * 0.7), 1.4 + r * 0.75, 3.2), Vector3(0.16, 0.16, 2.2), 0.0, {mode = FigureOps.PAINT})
	o.box(H, gilt, g.v(0, 3.7, 3.9), Vector3(0.28, 3.0, 0.45), 0.06, {shade = -0.3})
	o.box(H, gilt, g.v(0, 5.05, 3.3), Vector3(2.7, 0.2, 0.62), 0.04, {shade = -0.3})
	g._rivets(5.95, 3.3, 12)
	if not crowned:
		return
	var ember := o.mat(&"foe_ember", [Color("#ff9a4a"), Color("#d2481e")], VoxelPalette.Surface.MATTE, true)
	for sd: int in [-1, 1]:
		o.box(H, ember, g.v(sd * 1.25, 4.55, 3.4), Vector3(0.45, 0.12, 2.0), 0.0, {mode = FigureOps.PAINT})          # eyes that find you
	o.loft(H, gilt, 0, 3, [[h + 6.3, 0, -0.38, 3.4, 3.62], [h + 7.2, 0, -0.38, 3.45, 3.66]], {shade = -0.2})
	for i in 7:                            # tines a man can count from across a field: thick, few, the brow's the highest
		var a := i * TAU / 7.0
		var tall: float = [5.2, 3.6, 4.4, 3.4, 3.4, 4.4, 3.6][i]
		var foot := g.v(sin(a) * 3.15, 6.9, cos(a) * 3.35 - 0.38)
		var tip := foot + Vector3(sin(a) * 0.9, tall, cos(a) * 0.9)
		o.cone(H, gilt, foot, 0.85, foot.lerp(tip, 0.55), 0.6, {shade = -0.2})
		o.cone(H, gilt, foot.lerp(tip, 0.5), 0.62, tip, 0.24, {shade = -0.35})
	for i in 5:
		var a2 := i * TAU / 5.0
		o.ell(H, o.mat(&"gem", [Color("#e05a5a"), Color("#a02838"), Color("#6a1624")], VoxelPalette.Surface.GLASS), g.v(sin(a2) * 3.5, 6.75, cos(a2) * 3.7 - 0.38), Vector3(0.32, 0.36, 0.3))


## A man's skull worn as a mask: deep sockets, a hole for a nose, a row of teeth.
static func _skull(g: FigureGear) -> void:
	var o := g.o
	var H := FigureGear.HEAD
	var h := g.h
	var bn := _bone(g)
	var dk := g.m(&"dark")
	o.loft(H, bn, 0, 3, [[h + 0.3, 0, 0.95, 2.1, 2.25], [h + 1.7, 0, 0.9, 2.65, 2.45], [h + 3.2, 0, 0.75, 2.9, 2.6], [h + 4.8, 0, 0.6, 2.95, 2.65], [h + 6.0, 0, 0.4, 2.6, 2.4]])
	for sd: int in [-1, 1]:
		o.ell(H, dk, g.v(sd * 1.12, 3.75, 3.2), Vector3(0.78, 0.72, 1.4), {mode = FigureOps.PAINT})
		o.box(H, bn, g.v(sd * 1.15, 4.65, 3.15), Vector3(0.95, 0.24, 0.3), 0.1, {shade = -0.4, rot = Vector3(0, 0, sd * 0.18)})
		o.ell(H, bn, g.v(sd * 1.75, 2.75, 2.65), Vector3(0.62, 0.42, 0.55), {shade = -0.3})
	o.ell(H, dk, g.v(0, 2.7, 3.3), Vector3(0.34, 0.5, 1.2), {mode = FigureOps.PAINT})
	o.box(H, dk, g.v(0, 1.35, 3.2), Vector3(1.35, 0.1, 1.4), 0.0, {mode = FigureOps.PAINT})
	for i in 7:
		o.box(H, dk, g.v((i - 3) * 0.4, 1.35, 3.2), Vector3(0.05, 0.42, 1.4), 0.0, {mode = FigureOps.PAINT})


## A stag's skull over the whole head, its antlers standing.
static func _stag(g: FigureGear) -> void:
	var o := g.o
	var H := FigureGear.HEAD
	var h := g.h
	var bn := _bone(g)
	var dk := g.m(&"dark")
	g._hood(_cloth(g), false)
	o.loft(H, dk, 0, 2, [[h + 0.6, 0, -0.2, 2.3, 2.5], [h + 5.6, 0, -0.3, 2.6, 2.7]])                  # nobody to see under it
	o.tube(H, bn, [[0, h + 6.2, 0.2, 2.3], [0, h + 5.2, 1.9, 2.0], [0, h + 3.7, 3.7, 1.35], [0, h + 2.4, 5.0, 0.95], [0, h + 1.8, 5.6, 0.7]], {k = 0.4})
	for sd: int in [-1, 1]:
		o.ell(H, dk, g.v(sd * 1.75, 5.1, 2.2), Vector3(0.75, 0.62, 0.8), {mode = FigureOps.PAINT})
		o.ell(H, dk, g.v(sd * 0.42, 2.6, 5.5), Vector3(0.24, 0.5, 0.6), {mode = FigureOps.PAINT})
		o.ell(H, bn, g.v(sd * 1.6, 5.95, 1.9), Vector3(0.7, 0.3, 0.7), {shade = -0.4})
		o.tube(H, bn, [[sd * 1.3, h + 7.2, -0.2, 0.42], [sd * 2.6, h + 9.4, -0.9, 0.36], [sd * 3.9, h + 11.4, -0.6, 0.3], [sd * 4.1, h + 13.8, 0.3, 0.1]])
		o.tube(H, bn, [[sd * 2.6, h + 9.4, -0.9, 0.3], [sd * 2.3, h + 10.8, 0.7, 0.22], [sd * 2.5, h + 12.0, 1.5, 0.08]])
		o.tube(H, bn, [[sd * 3.8, h + 11.2, -0.6, 0.28], [sd * 5.3, h + 12.0, -1.2, 0.2], [sd * 6.0, h + 13.4, -1.2, 0.08]])
	for i in 6:
		o.box(H, dk, g.v(0, 1.75, 3.2 + i * 0.45), Vector3(2.2, 0.36, 0.05), 0.0, {mode = FigureOps.PAINT})


## A cast snake's face; the high one's has a hood of plates that spreads behind it.
static func _serpent(g: FigureGear, high: bool) -> void:
	var o := g.o
	var H := FigureGear.HEAD
	var h := g.h
	var mt := g.m(&"iron")
	var dk := g.m(&"dark")
	o.loft(H, mt, 0, 2, [[h + 0.5, 0, 1.2, 1.9, 2.5], [h + 2.2, 0, 0.9, 2.75, 2.8], [h + 3.8, 0, 0.6, 3.0, 2.75], [h + 5.4, 0, 0.4, 3.0, 2.6], [h + 6.3, 0, 0.2, 2.5, 2.3]], {pat = FigureOps.MAIL, pf = 2.6, ps = 0.35})
	var glow := o.mat(&"foe_snake", [Color("#d8f07a"), Color("#8fb83a")], VoxelPalette.Surface.MATTE, true)
	for sd: int in [-1, 1]:
		o.ell(H, dk, g.v(sd * 1.35, 3.95, 3.0), Vector3(0.7, 0.42, 1.3), {mode = FigureOps.PAINT})
		o.box(H, glow, g.v(sd * 1.35, 3.95, 3.0), Vector3(0.12, 0.34, 1.3), 0.0, {mode = FigureOps.PAINT})
		o.box(H, mt, g.v(sd * 1.4, 4.65, 3.0), Vector3(1.0, 0.2, 0.35), 0.08, {shade = -0.6, rot = Vector3(0, 0, sd * 0.35)})
		o.cone(H, _bone(g), g.v(sd * 0.55, 1.4, 3.6), 0.2, g.v(sd * 0.55, 0.3, 3.75), 0.05)
	if high:
		for i in 9:
			var a := lerpf(-1.75, 1.75, i / 8.0)
			var foot := g.v(sin(a) * 2.6, 5.0 + cos(a) * 1.4, -0.9)
			var tip := g.v(sin(a) * 6.0, 5.4 + cos(a) * 6.0, -1.7)
			o.cone(H, mt, foot, 0.85, tip, 0.32, {shade = -0.4 if i % 2 == 0 else 0.25})
			o.ell(H, glow, g.v(sin(a) * 4.9, 5.3 + cos(a) * 4.7, -1.1), Vector3(0.22, 0.3, 0.3))


## A long leather beak under a wide brim, round glasses in it.
static func _beak(g: FigureGear) -> void:
	var o := g.o
	var H := FigureGear.HEAD
	var h := g.h
	var lt := g._ramp(&"g_beak", ["#4a3a2e", "#362a22", "#251d18", "#171210"], VoxelPalette.Surface.WOOD)
	o.loft(H, lt, 0, 2, [[h + 0.1, 0, 0.7, 2.3, 2.4], [h + 2.6, 0, 0.55, 2.95, 2.6], [h + 5.5, 0, 0.4, 2.95, 2.55]])
	o.tube(H, lt, [[0, h + 3.1, 2.6, 1.15], [0, h + 2.7, 4.4, 0.85], [0, h + 1.8, 6.2, 0.5], [0, h + 0.8, 7.3, 0.14]], {k = 0.4})
	var gl := o.mat(&"foe_glass", [Color("#c9d6c0"), Color("#7f9483"), Color("#3d4b43")], VoxelPalette.Surface.GLASS)
	for sd: int in [-1, 1]:
		o.ell(H, g.m(&"metal"), g.v(sd * 1.3, 4.0, 2.75), Vector3(0.85, 0.85, 0.35))
		o.ell(H, gl, g.v(sd * 1.3, 4.0, 3.0), Vector3(0.62, 0.62, 0.3), {shade = -0.4})


## Three sides of the brim turned up to the crown.
static func _tricorne(g: FigureGear) -> void:
	var o := g.o
	var H := FigureGear.HEAD
	var h := g.h
	var c := _cloth(g)
	var trim := g.m(&"trim") if g.b.has(&"trim") else g.m(&"metal")
	g._dome(c, 5.5, 8.5, 3.05)
	o.loft(H, c, 0, 2, [[h + 5.4, 0, -0.2, 3.9, 4.1], [h + 5.75, 0, -0.2, 3.9, 4.1]])
	for i in 3:
		var a := PI + i * TAU / 3.0                         # one side behind, a point over the nose
		var out := Vector3(sin(a), 0.0, cos(a))
		o.box(H, c, g.v(out.x * 3.75, 6.8, out.z * 3.75 - 0.2), Vector3(3.7, 1.35, 0.26), 0.12, {rot = Vector3(0.28, a, 0)})
		o.box(H, trim, g.v(out.x * 4.1, 8.0, out.z * 4.1 - 0.2), Vector3(3.6, 0.16, 0.3), 0.05, {rot = Vector3(0.28, a, 0), shade = -0.3})
	if g.s.feather:
		o.tube(H, g.m(&"linen"), [[2.7, h + 6.4, -0.6, 0.3], [3.4, h + 8.4, -1.6, 0.75], [3.3, h + 10.2, -3.4, 0.85], [2.5, h + 10.6, -5.4, 0.3]], {fx = 0.4, pat = FigureOps.ROWS, pf = 1.8, ps = 0.4})


static func _plumed(g: FigureGear) -> void:
	var o := g.o
	var h := g.h
	g.s.hat = "wrap"
	g.headwear()
	g.s.hat = "plumed_wrap"
	var pl := g._ramp(&"g_plume", ["#4fa3a0", "#2f7a7c", "#1d5558", "#12383b"])
	for i in 3:
		o.tube(FigureGear.HEAD, pl, [[(i - 1) * 0.3, h + 7.0, 2.9, 0.22], [(i - 1) * 0.9, h + 9.4, 2.6, 0.5], [(i - 1) * 1.5, h + 11.6 - absf(i - 1), 1.2, 0.5], [(i - 1) * 1.9, h + 12.2 - absf(i - 1), -0.4, 0.15]], {fx = 0.4, shade = 0.2 * (i - 1)})
	o.ell(FigureGear.HEAD, g.m(&"metal"), g.v(0, 6.7, 3.4), Vector3(0.55, 0.6, 0.35), {shade = -0.4})
