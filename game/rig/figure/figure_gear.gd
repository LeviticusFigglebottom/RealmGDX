class_name FigureGear
extends RefCounted
## Hats, helms and hoods for a FigureHead, and the things a person carries: at the belt, on the back, at the breast.
## Same list, same units as FigureBody. Nothing here moves on its own: a hat rides the head, a belt item the hips, a
## pack the trunk.

const HEAD := &"head"
const TORSO := &"torso"
const HIPS := &"hips"

var o: FigureOps
var s: Dictionary
var b: FigureBody
var hd: FigureHead
var h := 18.0
var tool := ""                         # pick, spade or axe on the back (FigureSculpt._lay_tool)
const HAFT_R := 0.34
var drop := 0.0                        # how much lower along the haft than usual it hangs


func _init(ops: FigureOps, spec: Dictionary, body: FigureBody, head: FigureHead) -> void:
	o = ops
	s = spec
	b = body
	hd = head
	h = body.tt


func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, h + y, z)


func m(role: StringName) -> int:
	return b.m(role)


func _ramp(name: StringName, cols: Array, surf := VoxelPalette.Surface.CLOTH) -> int:
	return o.mat(name, cols.map(func(c: String) -> Color: return Color(c)), surf)


func wood() -> int:
	return _ramp(&"g_wood", ["#8a6440", "#6e4c2e", "#523722", "#3a2617"], VoxelPalette.Surface.WOOD)


func steel() -> int:
	return _ramp(&"g_steel", ["#b8bcc0", "#8e9296", "#686c70", "#484c50"], VoxelPalette.Surface.METAL)


# ---------- headwear ----------

## A dome over the skull: `y0` its rim, `top` its crown, both above the neck.
func _dome(mat: int, y0: float, top: float, r: float, opt := {}) -> void:
	var t := top - y0
	o.loft(HEAD, mat, 0, 2, [[h + y0, 0, -0.35, r, r * 1.07], [h + y0 + t * 0.4, 0, -0.37, r * 0.97, r * 1.03], [h + y0 + t * 0.75, 0, -0.4, r * 0.76, r * 0.8], [h + top, 0, -0.42, r * 0.3, r * 0.32]], opt)


func _ring(mat: int, y0: float, y1: float, r: float, opt := {}) -> void:
	o.loft(HEAD, mat, 0, 2, [[h + y0, 0, -0.35, r, r * 1.07], [h + y1, 0, -0.35, r, r * 1.07]], opt)


## Cloth or mail that wraps the head and leaves the face open.
func _wrap_head(mat: int, thick: float, opt := {}, brow := 5.55, low := -0.6) -> void:
	var op := {mode = FigureOps.SHELL, thick = thick}
	op.merge(opt, true)
	# back and sides: cut round the face from temple to jaw, not off along a line down the cheek
	o.box(HEAD, mat, v(0, 3.9, -1.75), Vector3(6, 3.9 - low, 3.8), 0.0, op)
	o.ell(HEAD, mat, v(0, 3.3, 3.3), Vector3(6, 3.5, 3.0), {mode = FigureOps.CUT, only = mat})
	o.box(HEAD, mat, v(0, brow + 3.0, 0), Vector3(6, 3.0, 6), 0.0, op)             # crown
	o.box(HEAD, mat, v(0, 0.1, 0.6), Vector3(6, 0.75, 6), 0.0, op)                 # under the chin


func headwear() -> void:
	var kind: String = s.hat
	var g := m(&"hat") if b.has(&"hat") else m(&"tunic")
	if FigureGarb.hat(self, kind):
		kind = ""
	match kind:
		"cap":
			_dome(g, 5.5, 8.05, 3.1, {pat = FigureOps.FOLDS, pf = 6.0, ps = 0.3})
			_ring(g, 5.35, 6.1, 3.25, {shade = -0.3})
			if s.lamp:
				o.box(HEAD, m(&"metal"), v(0, 6.2, 3.35), Vector3(0.55, 0.5, 0.35), 0.1)
				o.ell(HEAD, o.mat(&"flame", [Color("#ffd98a"), Color("#f0a040")], VoxelPalette.Surface.MATTE, true), v(0, 6.75, 3.4), Vector3(0.3, 0.45, 0.3))
		"helmet":
			_kettle(g)
		"hood", "pointed_hood":
			_hood(g, kind == "pointed_hood")
		"exec_hood":
			_mask(g)
		"brim", "straw":
			_brim(g, kind == "straw")
		"kerchief", "coif":
			_wrap_head(g, 0.3, {}, 5.5, 1.6 if kind == "kerchief" else 0.6)
			o.box(HEAD, m(&"trim") if b.has(&"trim") and kind == "kerchief" else g, v(0, 5.65, 0), Vector3(7, 0.25, 7), 0.0, {mode = FigureOps.SHELL, thick = 0.14, shade = 0.4})      # the fold over the brow
			if kind == "kerchief":
				o.ell(HEAD, g, v(0, 3.0, -3.45), Vector3(0.6, 0.5, 0.5), {shade = 0.2})
				for sd: int in [-1, 1]:
					o.tube(HEAD, g, [[0, h + 2.9, -3.5, 0.32], [sd * 0.5, h + 1.8, -3.7, 0.38], [sd * 0.7, h + 0.9, -3.5, 0.22]], {shade = 0.15 * sd})
			else:
				for sd: int in [-1, 1]:
					o.tube(HEAD, g, [[sd * 2.35, h + 2.1, 0.8, 0.26], [sd * 1.75, h + 1.0, 1.5, 0.26], [0, h + 0.55, 2.0, 0.28]], {shade = 0.2})
		"circlet":
			o.box(HEAD, g, v(0, 5.625, 0), Vector3(6, 0.25, 6), 0.0, {mode = FigureOps.SHELL, thick = 0.42, shade = -0.3})      # over the hair, whatever hair it is
			o.ell(HEAD, o.mat(&"gem", [Color("#e05a5a"), Color("#a02838"), Color("#6a1624")], VoxelPalette.Surface.GLASS), v(0, 5.75, 3.0), Vector3(0.35, 0.42, 0.3))
			if s.crown:
				for i in 8:
					var a := i * TAU / 8.0
					var c := v(sin(a) * 2.95, 6.3, cos(a) * 3.1 - 0.35)
					o.box(HEAD, g, c, Vector3(0.34, 0.75, 0.34), 0.1, {shade = -0.5, rot = Vector3(0, a, 0)})
					o.ell(HEAD, g, c + Vector3(0, 0.85, 0), Vector3(0.3, 0.3, 0.3), {shade = -0.9})
		"fur_hat":
			_dome(m(&"tunic"), 6.4, 9.0, 2.8, {})
			o.loft(HEAD, g, 0, 2, [[h + 5.2, 0, -0.35, 3.35, 3.55], [h + 5.9, 0, -0.35, 3.65, 3.85], [h + 7.0, 0, -0.35, 3.45, 3.65]], {pat = FigureOps.FUR, pf = 1.2, ps = 0.8, pd = 0.28})
		"wrap":
			_wrap_head(g, 0.28, {}, 5.4, 2.4)
			for i in 5:
				var tilt := (0.22 if i % 2 == 0 else -0.2)
				var y := 5.75 + i * 0.5
				var r := 3.05 - i * i * 0.1
				var pts: Array = []
				for k in 13:
					var a := k * TAU / 12.0
					pts.append([sin(a) * r, h + y + sin(a) * tilt * r * 0.5, cos(a) * r * 1.06 - 0.35, 0.5])
				o.tube(HEAD, g, pts, {shade = 0.25 if i % 2 == 0 else -0.2})
			_dome(g, 6.6, 8.4, 2.3)
			o.ell(HEAD, m(&"metal"), v(0, 6.5, 3.15), Vector3(0.36, 0.42, 0.3), {shade = -0.3})
		"mail_coif":
			_coif()
		"nasal_helm":
			_coif()
			_nasal(m(&"iron"))
		"bascinet":
			_bascinet()
		_:
			FigureFoeGear.wear(self, kind)          # masks and helms of the monsters' humans
	if s.veil:
		# a veil is cloth: under an iron cap (fjordfolk) the cap's own stuff made it a metal wimple, and a dull one
		var vl := m(&"veil") if b.has(&"veil") else (g if int(o._surfaces[g]) % 256 == VoxelPalette.Surface.CLOTH else m(&"linen"))
		o.loft(HEAD, vl, 0, 3, [[h - 1.2, 0, -2.9, 2.9, 0.9], [h + 2.0, 0, -2.9, 3.1, 0.85], [h + 5.6, 0, -2.2, 3.0, 1.3]], {pat = FigureOps.FOLDS, pf = 14.0, ps = 0.5, pd = 0.12})
	if s.pieces.get("half_mask", false):
		# an outlaw's scarf, pulled up over the nose
		var rag := m(&"rag")
		o.box(HEAD, rag, v(0, 1.1, 0), Vector3(6, 2.05, 6), 0.0, {mode = FigureOps.SHELL, thick = 0.32, pat = FigureOps.FOLDS, pf = 8.0, ps = 0.5, pd = 0.08})
		_ring(rag, 2.75, 3.15, 2.6, {mode = FigureOps.SHELL, thick = 0.42, shade = -0.4})
		o.ell(HEAD, rag, v(0, 2.2, -3.2), Vector3(0.6, 0.5, 0.5))


func _coif() -> void:
	var ml := m(&"mail")
	var op := {pat = FigureOps.MAIL, pf = 4.0, ps = 0.6}
	_wrap_head(ml, 0.36, op, 5.5, -0.8)
	o.loft(HEAD, ml, 0, 2, [[h - 1.2, 0, -0.3, 2.75, 2.5], [h + 0.2, 0, -0.35, 2.25, 2.2], [h + 1.4, 0, -0.5, 2.4, 2.4]], op)


func _rivets(y: float, r: float, n: int) -> void:
	for i in n:
		var a := (i + 0.5) * TAU / n
		o.ell(HEAD, m(&"metal"), v(sin(a) * r, y, cos(a) * r * 1.07 - 0.35), Vector3(0.17, 0.17, 0.17), {shade = -0.4})


## Under a helm the mail or leather ends at the rim, or it would come through the steel.
func _under_helm(mat: int, rim: float) -> void:
	o.box(HEAD, mat, v(0, rim + 5.0, 0), Vector3(9, 5.0, 9), 0.0, {mode = FigureOps.CUT, only = mat})


func _nasal(iron: int) -> void:
	_under_helm(m(&"mail"), 5.3)
	_dome(iron, 5.2, 8.9, 3.15)
	_ring(iron, 5.1, 5.75, 3.28, {shade = -0.7})
	for a: float in [0.0, PI * 0.5]:
		# the reinforcing bands, brow to nape and ear to ear
		o.box(HEAD, iron, v(0, 7.2, -0.35), Vector3(0.3, 2.0, 4.0), 0.0, {mode = FigureOps.SHELL, thick = 0.2, shade = -0.6, rot = Vector3(0, a, 0)})
	o.box(HEAD, iron, v(0, 4.2, 3.1), Vector3(0.36, 1.35, 0.22), 0.1, {shade = -0.4, rot = Vector3(-0.08, 0, 0)})
	_rivets(5.42, 3.3, 14)


func _kettle(g: int) -> void:
	if b.has(&"mail"):
		_coif()
	else:
		_wrap_head(m(&"leather"), 0.26, {shade = 0.3}, 5.5, 1.0)
	_under_helm(m(&"mail") if b.has(&"mail") else m(&"leather"), 5.3)
	_dome(g, 5.4, 8.6, 3.0)
	o.loft(HEAD, g, 0, 2, [[h + 5.05, 0, -0.3, 4.35, 4.6], [h + 5.35, 0, -0.3, 4.2, 4.45], [h + 5.95, 0, -0.35, 3.2, 3.45]], {shade = 0.1})
	o.loft(HEAD, g, 0, 2, [[h + 5.0, 0, -0.3, 4.42, 4.68], [h + 5.25, 0, -0.3, 4.42, 4.68]], {shade = -0.7})
	o.box(HEAD, g, v(0, 7.4, -0.4), Vector3(0.22, 1.5, 3.4), 0.0, {mode = FigureOps.SHELL, thick = 0.24, shade = -0.6})
	_rivets(6.15, 3.05, 12)


## A bascinet with its flat visor down. Nothing of the head is drawn inside it (FigureSpec masks the face).
func _bascinet() -> void:
	var iron := m(&"iron")
	var dk := m(&"dark")
	# the mail that hangs from its rim
	o.loft(HEAD, m(&"mail"), 0, 2, [[h - 1.3, 0, -0.3, 2.85, 2.6], [h + 0.2, 0, -0.35, 2.6, 2.6], [h + 1.6, 0, -0.35, 2.8, 2.9]], {pat = FigureOps.MAIL, pf = 4.0, ps = 0.6})
	# the skull, one run of plates from the jaw to its point
	o.loft(HEAD, iron, 0, 8, [[h + 1.1, 0, -0.35, 3.1, 3.3], [h + 5.0, 0, -0.37, 3.1, 3.3], [h + 7.0, 0, -0.5, 2.45, 2.6], [h + 8.6, 0, -0.65, 1.2, 1.3], [h + 9.3, 0, -0.7, 0.3, 0.3]])
	# the visor: two flat cheeks that meet in a keel, flush with the skull at the hinges
	o.loft(HEAD, iron, 0, 9, [[h + 0.9, 0, 0.5, 2.5, 2.35], [h + 2.6, 0, 0.5, 3.1, 3.25], [h + 4.3, 0, 0.4, 3.16, 3.1], [h + 5.4, 0, 0.2, 3.12, 2.85]], {shade = -0.25})
	o.box(HEAD, -1, v(0, 3.2, 0.1), Vector3(9, 2.4, 0.13), 0.0, {mode = FigureOps.PAINT, shade = 1.0})      # the line where the visor shuts
	o.box(HEAD, -1, v(0, 5.4, 2.0), Vector3(9, 0.13, 2.1), 0.0, {mode = FigureOps.PAINT, shade = 1.0})
	for sd: int in [-1, 1]:
		o.box(HEAD, dk, v(sd * 1.3, 4.2, 3.2), Vector3(1.1, 0.14, 1.6), 0.0, {mode = FigureOps.PAINT})           # the sight
		o.box(HEAD, -1, v(sd * 1.3, 4.5, 3.2), Vector3(1.25, 0.15, 1.6), 0.0, {mode = FigureOps.PAINT, shade = -0.7})
		for i in 3:
			o.box(HEAD, dk, v(sd * (0.875 + i * 0.5), 2.5, 3.2), Vector3(0.13, 0.4, 1.8), 0.0, {mode = FigureOps.PAINT})      # the breaths
		o.ell(HEAD, iron, v(sd * 3.1, 4.5, 0.1), Vector3(0.22, 0.4, 0.4), {shade = -0.6})


func _hood(g: int, pointed: bool) -> void:
	var op := {pat = FigureOps.FOLDS, pf = 6.0, ps = 0.35}
	_wrap_head(g, 0.5, op, 5.5, -0.8)
	# the rim stands a little proud of the brow and cheek
	o.box(HEAD, g, v(0, 3.4, 0.75), Vector3(6, 4.5, 0.4), 0.0, {mode = FigureOps.SHELL, thick = 0.5, shade = -0.35})
	_ring(g, 5.6, 6.1, 2.7, {mode = FigureOps.SHELL, thick = 0.7, shade = -0.35})
	# Round the neck the hood is drawn in to it (a hand's breadth of air there was a collar standing off: test_cover); it
	# opens out again only above the jaw, round the face.
	var nr := FigureHead.neck_r(b.fem, b.child, b.st) * float(o.physique.get("neck_k", 1.0))
	o.loft(HEAD, g, 0, 2, [[h - 1.1, 0, -0.3, nr + 0.5, nr + 0.42], [h - 0.2, 0, -0.32, nr + 0.55, nr + 0.46], [h + 0.5, 0, -0.4, 2.35, 2.25]], op)
	o.loft(TORSO, g, 0, 3, [[h - 2.6, 0, -0.15, b.half - 0.7, 2.85], [h - 1.1, 0, -0.2, b.half - 1.4, 2.5], [h + 0.2, 0, -0.3, b.neck() + 0.5, b.neck() + 0.42]], {mode = FigureOps.SHELL, thick = 0.36, pat = FigureOps.FOLDS, pf = 9.0, ps = 0.45})
	if pointed:
		o.tube(HEAD, g, [[0, h + 7.2, -1.2, 1.9], [0, h + 8.3, -2.3, 1.25], [0.2, h + 8.5, -3.6, 0.8], [0.5, h + 7.7, -4.7, 0.5], [0.6, h + 6.6, -5.0, 0.3]], {k = 0.5})
		var tr := m(&"trim") if b.has(&"trim") else g
		for p: Vector3 in [Vector3(1.8, 6.6, 0.4), Vector3(-2.0, 5.3, -1.6), Vector3(0.5, 7.4, -0.2)]:
			o.box(HEAD, tr, v(p.x, p.y, p.z), Vector3(0.7, 0.7, 0.9), 0.0, {mode = FigureOps.PAINT, only = g})
	else:
		o.tube(HEAD, g, [[0, h + 7.0, -1.6, 1.8], [0, h + 6.9, -3.0, 1.1], [0, h + 6.0, -3.9, 0.5]], {k = 0.6})


## The headsman's hood: no face but the eyes.
func _mask(g: int) -> void:
	var op := {mode = FigureOps.SHELL, thick = 0.4, pat = FigureOps.FOLDS, pf = 7.0, ps = 0.3}
	o.box(HEAD, g, v(0, 7.5, 0), Vector3(6, 3.1, 6), 0.0, op)
	o.box(HEAD, g, v(0, 1.0, 0), Vector3(6, 2.35, 6), 0.0, op)
	o.box(HEAD, g, v(0, 3.9, -2.6), Vector3(6, 0.9, 3.8), 0.0, op)
	o.box(HEAD, g, v(0, 3.9, 0), Vector3(0.4, 0.9, 6), 0.0, op)
	for sd: int in [-1, 1]:
		o.box(HEAD, g, v(sd * 4.2, 3.9, 0), Vector3(2.1, 0.9, 6), 0.0, op)
		o.box(HEAD, -1, v(sd * 1.2, 3.9, 2.4), Vector3(0.95, 0.9, 1.2), 0.0, {mode = FigureOps.PAINT, shade = 0.9, only = hd.skin})
	o.loft(TORSO, g, 0, 3, [[h - 2.0, 0, -0.1, b.half - 1.0, 2.75], [h + 0.2, 0, -0.3, 2.4, 2.1]], {mode = FigureOps.SHELL, thick = 0.3})


func _brim(g: int, straw: bool) -> void:
	var pat := {pat = FigureOps.ROWS, pf = 1.6, ps = 0.35} if straw else {}
	var r := 5.1 if straw else 4.7
	var weave := {pat = FigureOps.MAIL, pf = 1.6, ps = 0.35} if straw else {}
	o.loft(HEAD, g, 0, 2, [[h + 5.45, 0, -0.3, r, r], [h + 5.75, 0, -0.3, r - 0.15, r - 0.15], [h + 6.2, 0, -0.35, 3.4, 3.6]], weave)
	o.loft(HEAD, g, 0, 2, [[h + 5.38, 0, -0.3, r + 0.2, r + 0.2], [h + 5.68, 0, -0.3, r + 0.2, r + 0.2]], {shade = -0.4})
	o.loft(HEAD, g, 0, 2, [[h + 5.9, 0, -0.35, 2.95, 3.15], [h + 7.4, 0, -0.35, 2.75, 2.95], [h + 8.4, 0, -0.4, 2.3, 2.5], [h + 8.75, 0, -0.4, 1.5, 1.6]], pat)
	if not straw:
		o.tube(HEAD, g, [[0, h + 8.9, 1.2, 0.4], [0, h + 8.75, -1.8, 0.4]], {mode = FigureOps.CUT, shade = 0.6})
	_ring(m(&"trim") if b.has(&"trim") else m(&"belt"), 6.1, 6.75, 3.24, {shade = 0.1})
	if s.feather:
		var fm := m(&"trim") if b.has(&"trim") else m(&"linen")
		o.tube(HEAD, fm, [[2.7, h + 6.5, -0.4, 0.25], [3.2, h + 8.0, -1.0, 0.55], [3.3, h + 9.6, -2.2, 0.6], [2.9, h + 10.6, -3.6, 0.25]], {fx = 0.4, shade = -0.3, pat = FigureOps.ROWS, pf = 1.8, ps = 0.4})
		o.tube(HEAD, m(&"linen"), [[2.75, h + 6.5, -0.4, 0.16], [3.45, h + 8.0, -1.0, 0.16], [3.5, h + 9.6, -2.3, 0.14]])


# ---------- on the face ----------

func face_items() -> void:
	var my := h + float((s.face.num as Dictionary).mouth_y)      # what is held in the teeth starts behind the lips, wherever this face has them
	for it: String in s.face_items:
		if ["pipe", "straw"].has(it) and ["short", "full", "long", "forked"].has(s.face.get("beard", "")):
			continue                   # lost in a beard it is only a brown scrap
		match it:
			"spectacles":
				var br := _ramp(&"g_rim", ["#6e5238", "#543c28", "#3c2a1c"], VoxelPalette.Surface.METAL)
				for sd: int in [-1, 1]:
					if sd > 0 and s.face.get("eyepatch", false):
						continue
					var pts: Array = []
					for k in 9:
						var a := k * TAU / 8.0
						pts.append([sd * 1.25 + sin(a) * 0.92, h + 3.78 + cos(a) * 0.82, 3.05, 0.16])
					o.tube(HEAD, br, pts)
					o.tube(HEAD, br, [[sd * 2.15, h + 3.95, 2.95, 0.17], [sd * 2.45, h + 3.95, 2.2, 0.17], [sd * 2.5, h + 3.9, 0.2, 0.17]])
				o.tube(HEAD, br, [[-0.4, h + 3.95, 3.1, 0.17], [0.4, h + 3.95, 3.1, 0.17]])
			"pipe":
				# a long pale stem out of the corner of the mouth, down and to the side, and the bowl a hand's breadth out, clear of
				# lips and chin: before the mouth it read as a hole in the face, then as a lump
				var y0 := my - h
				o.tube(HEAD, _ramp(&"g_stem", ["#c4ac82", "#b9a17a", "#ad9570"]), [[0.7, my, 1.9, 0.22], [1.2, my - 0.2, 3.4, 0.22], [2.0, my - 0.95, 5.0, 0.22], [2.5, my - 1.55, 6.0, 0.22]])
				o.cone(HEAD, wood(), v(2.55, y0 - 1.7, 6.15), 0.27, v(2.6, y0 - 0.85, 6.3), 0.36)
				o.ell(HEAD, o.mat(&"ember", [Color("#e8793a"), Color("#8a3018")], VoxelPalette.Surface.MATTE, true), v(2.6, y0 - 0.8, 6.3), Vector3(0.22, 0.12, 0.22))
			"straw":
				o.tube(HEAD, _ramp(&"g_straw", ["#dcc078", "#b89a54", "#8a7038"]), [[0.5, my, 1.9, 0.17], [1.3, my - 0.2, 3.6, 0.17], [1.9, my, 4.6, 0.16]])      # (thinner than a cell it fell into scraps in the air)
			"flower":
				var pk := _ramp(&"g_petal", ["#f0808a", "#d05462", "#a03844"])
				for k in 5:
					var a := k * TAU / 5.0
					o.ell(HEAD, pk, v(-2.95, 4.9 + cos(a) * 0.5, 0.9 + sin(a) * 0.5), Vector3(0.25, 0.36, 0.36), {shade = 0.3 * (k % 2)})
				o.ell(HEAD, _ramp(&"g_yolk", ["#f4cc58", "#cc9830"]), v(-3.15, 4.9, 0.9), Vector3(0.25, 0.25, 0.25))
			"laurel":
				var lf := _ramp(&"g_leaf", ["#7e9448", "#5c7034", "#424e26", "#2c361a"])
				for sd: int in [-1, 1]:
					for k in 6:
						var a := sd * (0.25 + k * 0.4)
						o.ell(HEAD, lf, v(sin(a) * 2.95, 5.75 + 0.25 * (k % 2), cos(a) * 3.1 - 0.35), Vector3(0.3, 0.5, 0.5), {shade = 0.35 * (k % 2) - 0.2, rot = Vector3(0.4, a, 0)})


# ---------- carried ----------

func carried() -> void:
	_back()
	var slot := 0
	for it: String in s.belt_items:
		_belt_item(it, slot)
		slot += 1
	_chest()


func _belt_item(it: String, _slot: int) -> void:
	var y := b.ty + 1.7
	var r := -3.0 * b.kw
	var l := 3.0 * b.kw
	var z := 1.9 + b.st * 0.3
	var strap := m(&"belt") if b.has(&"belt") else m(&"leather")
	match it:
		"hammer":
			o.cone(&"worn_hammer", wood(), Vector3(r, y + 0.2, z + 0.6), 0.22, Vector3(r - 0.1, y - 2.6, z + 0.7), 0.24)
			o.box(&"worn_hammer", steel(), Vector3(r, y + 0.6, z + 0.65), Vector3(0.95, 0.42, 0.42), 0.1)
		"tongs":
			for sd: int in [-1, 1]:
				o.tube(HIPS, steel(), [[r + sd * 0.4, y + 0.6, z + 0.6, 0.18], [r, y - 0.4, z + 0.7, 0.18], [r - sd * 0.35, y - 2.4, z + 0.8, 0.18]], {shade = 0.4})
		"purse":
			o.ell(HIPS, strap, Vector3(l, y - 1.0, z + 0.5), Vector3(0.85, 0.95, 0.7), {shade = -0.2, pat = FigureOps.FOLDS, pf = 5.0, ps = 0.4})
			o.ell(HIPS, strap, Vector3(l, y - 0.1, z + 0.5), Vector3(0.6, 0.3, 0.5), {shade = -0.5})
			o.ell(HIPS, m(&"metal"), Vector3(l, y - 0.35, z + 1.0), Vector3(0.2, 0.2, 0.2), {shade = -0.5})
		"dirk":
			var a := Vector3(r + 0.2, y + 0.2, z + 0.5)
			o.cone(HIPS, strap, a, 0.36, a + Vector3(-0.5, -2.7, 0.3), 0.16, {shade = 0.6})
			o.box(HIPS, m(&"metal"), a + Vector3(0.05, 0.35, 0), Vector3(0.65, 0.16, 0.24), 0.05, {rot = Vector3(0, 0, -0.18)})
			o.cone(HIPS, wood(), a + Vector3(0.08, 0.6, 0), 0.22, a + Vector3(0.25, 1.4, 0), 0.22, {shade = 0.5})
			o.ell(HIPS, m(&"metal"), a + Vector3(0.28, 1.6, 0), Vector3(0.28, 0.26, 0.28))
		"horn":
			var bone := _ramp(&"g_horn", ["#e0d4b4", "#b8a680", "#86724e", "#5a4a32"])
			o.tube(HIPS, bone, [[l + 0.1, y + 0.6, z + 0.2, 0.55], [l + 0.3, y - 0.6, z + 0.8, 0.46], [l - 0.3, y - 1.6, z + 1.1, 0.32], [l - 1.1, y - 1.9, z + 1.1, 0.18]])
			o.ell(HIPS, m(&"metal"), Vector3(l + 0.1, y + 0.7, z + 0.2), Vector3(0.62, 0.2, 0.62))
		"scroll_case":
			o.cone(HIPS, strap, Vector3(l + 0.3, y + 0.6, z - 0.2), 0.46, Vector3(l + 0.3, y - 2.4, z + 0.3), 0.46, {shade = -0.1})
			for k: float in [0.4, -2.2]:
				o.ell(HIPS, m(&"metal"), Vector3(l + 0.3, y + k, z - 0.1 - k * 0.15), Vector3(0.54, 0.2, 0.54))
		"sporran":
			var f := m(&"fur")
			o.ell(HIPS, f, Vector3(0, y - 1.3, 2.75), Vector3(1.15, 1.2, 0.5), {pat = FigureOps.FUR, pf = 1.4, ps = 0.7})
			o.box(HIPS, strap, Vector3(0, y - 0.45, 2.9), Vector3(1.15, 0.36, 0.5), 0.2, {shade = -0.3})
			for sd: int in [-1, 0, 1]:
				o.ell(HIPS, m(&"metal"), Vector3(sd * 0.55, y - 1.5 - 0.2 * absf(sd), 3.25), Vector3(0.17, 0.3, 0.17))


func _chest() -> void:
	var y := b.tt
	var z := 2.75 + b.st * 0.2
	# Everything worn on the breast is laid on the cloth as the sculptor finds it there, so it follows any chest.
	var on := func(mat: int, x: float, yy: float, hx: float, hy: float, thick: float, shade := 0.0) -> void:
		o.box(TORSO, mat, Vector3(x, yy, 3.5), Vector3(hx, hy, 3.0), 0.0, {mode = FigureOps.SHELL, thick = thick, shade = shade})
	match s.chest as String:
		"pendant", "beads":
			var beads: bool = str(s.chest) == "beads"
			var cm := wood() if beads else m(&"metal")
			for sd: int in [-1, 1]:
				for k in 5:
					# no bead overlaps the next: each would stand on the one before it
					on.call(cm, sd * (1.75 - k * 0.375), y - 0.75 - k * 0.5, 0.25, 0.25 if beads else 0.125, 0.26, -0.5 if k % 2 == 0 else 0.1)
			if beads:
				on.call(m(&"metal"), 0.0, y - 4.0, 0.125, 0.75, 0.3)
				on.call(m(&"metal"), 0.0, y - 3.8, 0.375, 0.125, 0.3)
			else:
				on.call(cm, 0.0, y - 3.6, 0.5, 0.5, 0.26, -0.4)
				on.call(o.mat(&"gem", [Color("#e05a5a"), Color("#a02838"), Color("#6a1624")], VoxelPalette.Surface.GLASS), 0.0, y - 3.6, 0.25, 0.25, 0.26)
		"posy":
			var lf := _ramp(&"g_leaf", ["#7e9448", "#5c7034", "#424e26", "#2c361a"])
			o.ell(TORSO, lf, Vector3(1.9, y - 2.9, z - 0.1), Vector3(0.65, 0.8, 0.4), {pat = FigureOps.FUR, pf = 2.0, ps = 0.6})
			for p: Vector2 in [Vector2(1.6, -2.3), Vector2(2.2, -2.45), Vector2(1.95, -2.95)]:
				o.ell(TORSO, _ramp(&"g_yolk", ["#f4cc58", "#cc9830"]), Vector3(p.x, y + p.y, z + 0.25), Vector3(0.27, 0.27, 0.25))
		"brooch":
			on.call(m(&"metal"), -1.75, y - 2.0, 0.5, 0.5, 0.26, -0.4)
			on.call(o.mat(&"gem2", [Color("#6ab0d8"), Color("#2f6a9a"), Color("#1c4060")], VoxelPalette.Surface.GLASS), -1.75, y - 2.0, 0.25, 0.25, 0.26)


## Carried behind the shoulders, clear of a cloak when there is one.
func _back() -> void:
	var kind: String = s.back
	if kind == "":
		return
	var z := -2.6 - b.st * 0.2
	if ["cloak", "fur_cloak"].has(s.over):
		z = -3.5
	var strap := m(&"belt") if b.has(&"belt") else m(&"leather")
	var mid := (b.ty + b.tt) * 0.5 + 0.6
	# what it hangs by
	b.band(strap, 0.36, 1, 0.3, {pat = 0, shade = 0.2}, true)
	match kind:
		"shield":
			var fm := m(&"trim") if b.has(&"trim") else wood()
			for side: int in [0, 1]:
				o.loft(TORSO, fm if side == 1 else wood(), 1, 2, [[z - 0.55 - side * 0.3, 0, mid, 3.9, 3.9], [z - 0.2 - side * 0.3, 0, mid, 4.05, 4.05]], {pat = FigureOps.WOOD, pf = 0.6, ps = 0.5})
			if b.has(&"trim"):
				o.box(TORSO, m(&"linen"), Vector3(0, mid, z - 0.85), Vector3(0.5, 3.9, 0.12), 0.0, {shade = 0.4})
			var rim: Array = []
			for k in 17:
				var a := k * TAU / 16.0
				rim.append([sin(a) * 4.0, mid + cos(a) * 4.0, z - 0.6, 0.34])
			o.tube(TORSO, m(&"metal"), rim)
			o.ell(TORSO, m(&"metal"), Vector3(0, mid, z - 0.9), Vector3(1.1, 1.1, 0.8), {shade = -0.4})
		"sack":
			var cv := _ramp(&"g_canvas", ["#b8a888", "#94866a", "#706450", "#4e4638"])
			o.ell(TORSO, cv, Vector3(0, mid - 0.2, z - 1.2), Vector3(3.0, 3.3, 1.9), {pat = FigureOps.FOLDS, pf = 6.0, ps = 0.5, pd = 0.12})
			o.ell(TORSO, cv, Vector3(0.3, mid + 3.1, z - 0.9), Vector3(1.1, 0.9, 0.9), {k = 0.4, shade = -0.2})
			o.loft(TORSO, strap, 0, 2, [[mid + 2.55, 0.25, z - 0.95, 0.95, 0.85], [mid + 2.95, 0.25, z - 0.95, 0.95, 0.85]])
		"creel":
			var sw := _ramp(&"g_straw", ["#dcc078", "#b89a54", "#8a7038"])
			o.loft(TORSO, sw, 0, 3, [[mid - 3.0, 0, z - 1.3, 2.1, 1.35], [mid + 1.4, 0, z - 1.4, 2.9, 1.7], [mid + 2.6, 0, z - 1.4, 2.6, 1.5]], {pat = FigureOps.MAIL, pf = 1.1, ps = 0.6, pd = 0.07})
			o.loft(TORSO, sw, 0, 3, [[mid + 2.3, 0, z - 1.4, 3.0, 1.85], [mid + 2.75, 0, z - 1.4, 3.0, 1.85]], {shade = 0.6})
		"pick", "spade", "axe":
			wood()                     # (the stuffs are told to the sculptor before the tool is laid on)
			steel()
			tool = kind
		"satchel":
			var lt := m(&"leather")
			o.box(HIPS, lt, Vector3(-3.5 * b.kw, b.ty + 0.6, -0.6), Vector3(0.75, 1.25, 1.35), 0.25, {shade = -0.2})
			o.box(HIPS, lt, Vector3(-3.6 * b.kw, b.ty + 1.3, -0.6), Vector3(0.8, 0.6, 1.42), 0.2, {shade = 0.3})
			o.box(HIPS, m(&"metal"), Vector3(-4.35 * b.kw, b.ty + 0.9, -0.6), Vector3(0.1, 0.2, 0.2), 0.0)
		"lute":
			o.ell(TORSO, wood(), Vector3(0.5, mid - 1.0, z - 0.8), Vector3(2.0, 2.5, 1.2), {shade = -0.2, rot = Vector3(0, 0, -0.25)})
			o.ell(TORSO, m(&"dark"), Vector3(0.4, mid - 0.6, z - 2.0), Vector3(0.6, 0.6, 0.3), {mode = FigureOps.PAINT})
			o.cone(TORSO, wood(), Vector3(0.0, mid + 1.0, z - 0.8), 0.45, Vector3(-1.2, b.tt + 2.6, z - 0.8), 0.36, {shade = 0.8})
			o.box(TORSO, wood(), Vector3(-1.35, b.tt + 3.1, z - 1.1), Vector3(0.5, 0.75, 0.3), 0.1, {shade = 0.9, rot = Vector3(0.6, 0, 0.2)})
		"bow_case":
			var lo := Vector3(2.5, b.ty + 1.3, z - 0.6)
			var hi := Vector3(-2.2, b.tt + 0.3, z - 0.8)
			o.cone(TORSO, strap, lo, 0.75, hi, 1.0, {shade = 0.1})
			o.ell(TORSO, m(&"metal"), hi, Vector3(1.1, 0.35, 1.1), {rot = Vector3(0, 0, 0.45)})
			# The arrows stand out of its mouth, each shaft a cell thick at least and run up into its fletching (thinner, the
			# shafts fell between the cells and a scrap of feather hung in the air beside the head).
			for i in 3:
				var a := hi + Vector3(-0.55 + 0.6 * i, 0.5, -0.35 + 0.5 * float(i % 2))
				var tip := a + Vector3(-0.75, 2.3, 0)
				o.cone(TORSO, wood(), a, 0.2, tip, 0.2)
				o.box(TORSO, m(&"linen"), tip, Vector3(0.36, 0.6, 0.2), 0.0, {shade = -0.2 + 0.4 * (i % 2), rot = Vector3(0, 0, 0.3)})


## The haft from its butt, under the belt, to where the head sits: across the strap, over the right shoulder.
func tool_lo() -> Vector3:
	return Vector3(2.5 + drop * 0.5, b.ty + 0.7 - drop * 0.87, 0.0).lerp(tool_hi(), 0.12 if tool == "spade" else 0.0)


func tool_hi() -> Vector3:
	return Vector3(-2.9 + drop * 0.5, b.tt + 1.7 - drop * 0.87, 0.0)


## Its head hangs behind the shoulder, not beside the ear: a spade's blade is the longest.
func least_drop() -> float:
	return 3.9 if tool == "spade" else 2.6


## The box of its head, seen from behind.
func tool_box() -> AABB:
	var hi := tool_hi()
	match tool:
		"pick":
			return AABB(Vector3(hi.x - 2.6, hi.y - 1.6, 0), Vector3(5.1, 2.7, 0))
		"spade":
			return AABB(Vector3(hi.x - 2.3, hi.y - 0.6, 0), Vector3(3.2, 3.6, 0))
	return AABB(Vector3(hi.x - 2.5, hi.y - 2.2, 0), Vector3(3.0, 3.0, 0))


## The tool, its haft's middle at depth z0 at the butt and z1 at the head. It is held where it is worn: a loop on the
## belt, and a thong round haft and strap where they cross.
func lay_tool(z0: float, z1: float) -> void:
	const BONE := &"worn_tool"
	var lo := tool_lo()
	var hi := tool_hi()
	lo.z = z0
	hi.z = z1
	o.cone(BONE, wood(), lo, HAFT_R, hi, HAFT_R, {shade = -0.9})        # ash, worn pale by hands: no second strap in the shade
	var strap := m(&"belt") if b.has(&"belt") else m(&"leather")
	var mid := (b.tt + b.ty) * 0.5 + 1.2                # the strap's own line (FigureBody.band): x = 0.5 + (y - mid) * tan 0.62
	var cross := 0.5
	for i in 12:
		var p := lo.lerp(hi, cross)
		cross = clampf(cross + (p.x - 0.5 - (p.y - mid) * 0.714) / (lo.x - hi.x + (hi.y - lo.y) * 0.714), 0.1, 0.9)
	var belt := (b.ty + 1.9 - lo.y) / (hi.y - lo.y)
	for t: float in [belt, cross]:
		o.cone(BONE, strap, lo.lerp(hi, t - 0.035), HAFT_R + 0.24, lo.lerp(hi, t + 0.035), HAFT_R + 0.24, {shade = 0.35})
	match tool:
		"pick":
			o.tube(BONE, steel(), [[hi.x - 2.5, hi.y - 1.5, z1, 0.16], [hi.x - 1.3, hi.y - 0.2, z1, 0.38], [hi.x + 0.1, hi.y + 0.3, z1, 0.46], [hi.x + 1.3, hi.y + 0.9, z1, 0.36], [hi.x + 2.4, hi.y + 0.9, z1, 0.16]])
		"spade":
			o.box(BONE, steel(), hi + Vector3(-0.8, 1.2, 0), Vector3(1.15, 1.6, 0.22), 0.2, {rot = Vector3(0, 0, 0.6)})
			o.box(BONE, wood(), hi + Vector3(-0.35, 0.5, 0), Vector3(0.9, 0.7, 0.3), 0.2, {rot = Vector3(0, 0, 0.6)})
		_:
			o.box(BONE, steel(), hi + Vector3(-1.35, -0.55, 0), Vector3(1.0, 1.0, 0.24), 0.1, {rot = Vector3(0, 0, 0.6)})
			o.box(BONE, steel(), hi + Vector3(-2.2, -0.95, 0), Vector3(0.3, 1.45, 0.2), 0.1, {rot = Vector3(0, 0, 0.6), shade = -0.8})


func extras() -> void:
	if s.wounds.get("sling", false):
		b.band(m(&"linen"), 0.7, 1, 0.3, {pat = 0})
	if s.wounds.get("bandage", false) and str(s.hat) == "":
		_ring(m(&"linen"), 5.0, 6.0, 2.8, {mode = FigureOps.SHELL, thick = 0.34, pat = FigureOps.ROWS, pf = 1.4, ps = 0.5})
