class_name PoiFine
extends RefCounted
## What a hand holds or has made with care is too small for a place's voxels of an eighth of a metre: arms, helms, shields, banners, wheels,
## barrels, baskets. They are carved here in real measures, with bevels, rims, spokes and folds, in the place's own shades, and stand in
## the same mesh. A kind says `PoiFine.put(c, "sword", at, basis)` while it draws; PoiGem carries it along where a canvas is turned,
## mirrored or stamped, and calls `carve` when the mesh is made. Any thread; nothing here is a voxel (a digest does not know of it:
## what a card's act changes is shown in voxels too, or beside it).
##   put(c, what, at, basis, more)   `at` in metres from the canvas's middle and floor; `more`: {role.., size.., "solid": false}

const S := PoiCanvas.S
const FAR := ["banner", "wheel", "coat", "barrel", "hurdle", "cresset", "lantern", "rower", "shroud", "guardian", "guardian_head", "dry_wall"]          # what is still made out from far off

var c: PoiCanvas
const NECK := 0.768                                            # where the guardian's body ends and its head begins

var b: PoiGem.Heap
var t := Transform3D.IDENTITY
var key := 0                                                   # this one's own numbers
var coarse := false
var _n := 0
var _cols: Dictionary[String, Color] = {}
var _tally: Array = []                                         # [middle, size, turn] of its stops, asked for instead of walls
var _telling := false


static func put(on: PoiCanvas, what: String, at: Vector3, turn := Basis.IDENTITY, more := {}, ids := PackedInt32Array(), cells := PackedInt32Array()) -> void:
	if not on.has_meta(PoiGem.META):
		return
	var gem := {"form": "fine", "what": what, "xf": Transform3D(turn, at), "more": more, "ids": ids,
		"key": hash([what, int(at.x * 50.0), int(at.z * 50.0)]) & 0xFFFF}
	PoiGem.told(on, gem, cells)


## Whether a canvas takes them: a place of the country does, an old set piece keeps its voxels.
static func on(canvas: PoiCanvas) -> bool:
	return canvas.has_meta(PoiGem.META)


## A thing carved is no voxel, so what is laid on it would hang in the air and be swept away (a board on two casks), and whoever measures a
## place by its voxels would not find it. So each solid one that has none of its own stands in the canvas as its stops, where nothing else is;
## PoiGem.lay takes them away again when it is drawn. After all is drawn, before the sweep.
static func stand_in(canvas: PoiCanvas) -> void:
	if not canvas.has_meta(PoiGem.META):
		return
	var d := canvas.vol.get_data()
	for gem: Dictionary in canvas.get_meta(PoiGem.META):
		var more: Dictionary = gem.get("more", {})
		if String(gem["form"]) != "fine" or not (gem["cells"] as PackedInt32Array).is_empty() or not bool(more.get("solid", true)):
			continue
		var f := PoiFine.new()
		f.c = canvas
		f._telling = true
		f._stop(String(gem["what"]), more)
		var xf: Transform3D = gem["xf"]
		var id: int = canvas.ids("plank")[0]
		var cells := PackedInt32Array()
		for one: Array in f._tally:
			var size: Vector3 = one[1]
			var turn: Basis = one[2]
			var n := Vector3i(maxi(ceili(size.x / 0.09), 1), maxi(ceili(size.y / 0.09), 1), maxi(ceili(size.z / 0.09), 1))
			for y in n.y + 1:
				for z in n.z + 1:
					for x in n.x + 1:
						var p := Vector3(float(x) / float(n.x) - 0.5, float(y) / float(n.y) - 0.5, float(z) / float(n.z) - 0.5) * 0.98 * size
						var at := xf * ((one[0] as Vector3) + turn * p) * PoiCanvas.INV
						var q := PoiGem.cell(canvas, canvas.cx + int(floorf(at.x)), canvas.gy + int(floorf(at.y)), canvas.cz + int(floorf(at.z)))
						if q >= 0 and d[q] == 0:
							d[q] = id
							cells.append(q)
		gem["cells"] = cells
		gem["ids"] = PackedInt32Array([id])
	canvas.vol.set_data(d)


## Upright, turned by `yaw`, leaning by `lean` (radians) toward its own +z.
static func stood(yaw: float, lean := 0.0) -> Basis:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean)


## One thing into the heaps: as it is seen, as it is seen from far off, as it is walked against.
static func carve(on: PoiCanvas, gem: Dictionary, seen: PoiGem.Heap, far: PoiGem.Heap, walls: PoiGem.Heap) -> void:
	var f := PoiFine.new()
	f.c = on
	f.t = gem["xf"]
	f.key = int(gem["key"])
	var what := String(gem["what"])
	var more: Dictionary = gem["more"]
	if seen:
		f.b = seen
		f._shape(what, more)
		if what in FAR or more.has("draw"):
			f.b = far
			f.coarse = true
			f._n = 0
			f._shape(what, more)
	if bool(more.get("solid", true)):
		f.b = walls
		f.coarse = true
		f._stop(what, more)


func _shape(what: String, more: Dictionary) -> void:
	match what:
		"spear": _spear(more)
		"hurdle": _hurdle(more)
		"cresset": _cresset(more)
		"lantern": _lantern(more)
		"crank": _crank(more)
		"rower": _rower(more)
		"shroud": _shroud(more)
		"guardian": _guardian(more, 0.0, NECK, 30, 28)
		"guardian_head": _guardian(more, NECK, 1.0, 30, 36)
		"sword": _sword(more)      # theme-lint: ok (a form of PoiFine)
		"axe": _axe(more)
		"arrow": _arrow(more)
		"helm": _helm(more)      # theme-lint: ok (a form of PoiFine)
		"round_shield": _round_shield(more)
		"kite_shield": _kite_shield(more)
		"banner": _banner(more)
		"coat": _coat(more)
		"wheel": _wheel(more)
		"barrel": _barrel(more)
		"basket": _basket(more)
		"skull": _skull(more)
		"spade": _spade(more)
		"bones": _bones(more)
		"cross": _cross(more)
		"find": (load("res://world/pois/bodies/poi_finds.gd") as GDScript).call(&"carve", self, more)
		"dry_wall": _dry_wall(more)
		_:                                                       # another's own form, carved with this chisel (WaysideThings)
			if more.has("draw"):
				(more["draw"] as Callable).call(self, more)


## (A banner is stopped at by its pole.)
## The least that stops a man: a post round what stands, a box round what is broad.
func _stop(what: String, more: Dictionary) -> void:
	match what:
		"spear", "sword", "axe", "spade", "cross":      # theme-lint: ok (a form of PoiFine)
			box(Vector3(0, 0.45, 0), Vector3(0.10, 0.9, 0.10), "plank")
		"banner":
			var pole_m := float(more.get("h", 4.4))
			box(Vector3(0, pole_m * 0.5, 0), Vector3(0.10, pole_m, 0.10), "plank")
		"wheel":
			var r := float(more.get("r", 0.5))
			box(Vector3.ZERO, Vector3(r * 1.7, r * 1.7, 0.12), "plank")
		"dry_wall":
			var wl := float(more.get("long", 2.6))
			for q in 4:
				var up := _wall_top(more, (float(q) + 0.5) * 0.25)
				box(Vector3((float(q) - 1.5) * wl * 0.25, up * 0.5 - 0.1, 0), Vector3(wl * 0.25, up + 0.2, 0.36), "stone")
		"hurdle":
			var high := float(more.get("h", 1.0))
			box(Vector3(0, high * 0.5, 0), Vector3(float(more.get("w", 1.0)), high, 0.10), "plank")
		"barrel":
			box(Vector3(0, 0.42, 0), Vector3(0.52, 0.84, 0.52), "plank")
		"guardian":
			var tall := float(more.get("high", 3.0))
			box(Vector3(0, tall * 0.4, 0), Vector3(tall * 0.36, tall * 0.8, tall * 0.2), "stone")
		"guardian_head":
			var tall2 := float(more.get("high", 3.0))
			box(Vector3(0, tall2 * 0.9, 0), Vector3(tall2 * 0.2, tall2 * 0.2, tall2 * 0.2), "stone")
		"crank":
			box(Vector3(0, 0.0, 0.03), Vector3(0.5, 0.5, 0.08), "timber")
		"rower":
			var low := -0.86 if bool(more.get("stands", false)) else 0.0
			box(Vector3(0, (0.9 + low) * 0.5, 0), Vector3(0.46, 0.9 - low, 0.34), "hide")
		"shroud":
			box(Vector3(0, 0.12, 0), Vector3(0.42, 0.24, 1.8), "canvas")
		"cresset":
			box(Vector3(0, 1.1, 0), Vector3(0.18, 2.2, 0.18), "plank")
		"basket":
			var r2 := float(more.get("r", 0.4))
			var h := float(more.get("h", 0.8))
			box(Vector3(0, h * 0.5, 0), Vector3(r2 * 1.7, h, r2 * 1.7), "plank")
		"coat":
			box(Vector3(0, 0.75, 0), Vector3(0.55, 1.5, 0.35), "plank")
		_:
			for one: Array in more.get("stops", []):
				box(one[0], one[1], "plank")


# ------------------------------------------------------------------ the chisel

func r01() -> float:
	_n += 1
	return c.h(key, _n, 311)


func rr(lo: float, hi: float) -> float:
	return lerpf(lo, hi, r01())


## A role's shade: the same for one piece of a thing, `tone` lighter or darker, worn by streaks (`at`, metres on the thing).
func shade(role: String, at: Vector3, tone := 1.0, which := 0) -> Color:
	var col := _base(role, which)
	var k := tone * (0.9 + 0.2 * VoxelVolume.value_noise(at.x * 17.0 + at.y * 9.0, at.z * 17.0 + at.y * 5.0, key))
	return Color(minf(col.r * k, 1.0), minf(col.g * k, 1.0), minf(col.b * k, 1.0), 1.0)


func _base(role: String, which: int) -> Color:
	var id := role + str(which) if which != 0 else role
	if not _cols.has(id):
		var ids := c.ids(role)
		_cols[id] = c.pal.color_of(ids[posmod(key + which, ids.size())]).srgb_to_linear()
	return _cols[id]


func _uv(role: String) -> Vector2:
	return Vector2(0.0, float(c.pal.surface_of(c.ids(role)[0])))


## A face of three corners of the thing, turned away from `core`.
func tri(p: Vector3, q: Vector3, r: Vector3, core: Vector3, cp: Color, cq: Color, cr: Color, uv: Vector2) -> void:
	PoiGem._tri3(b, t * p, t * q, t * r, t * core, cp, cq, cr, uv)


## A box whose edges are worn: `taper` how wide its upper end is to its lower.
func box(mid: Vector3, size: Vector3, role: String, tone := 1.0, turn := Basis.IDENTITY, taper := 1.0) -> void:
	if _telling:
		_tally.append([mid, size, turn])
		return
	var h := size * 0.5
	var uv := _uv(role)
	var p := PackedVector3Array()
	var cl := PackedColorArray()
	for q in 8:
		var s := Vector3(1.0 if q & 1 else -1.0, 1.0 if q & 2 else -1.0, 1.0 if q & 4 else -1.0)
		var k := taper if s.y > 0.0 else 1.0
		var at := mid + turn * Vector3(s.x * h.x * k, s.y * h.y, s.z * h.z * k)
		p.append(at)
		cl.append(shade(role, at, tone * (0.8 if s.y < 0.0 else 1.04)))
	for f: PackedInt32Array in [PackedInt32Array([0, 1, 2, 3]), PackedInt32Array([4, 5, 6, 7]), PackedInt32Array([0, 1, 4, 5]), PackedInt32Array([2, 3, 6, 7]), PackedInt32Array([0, 2, 4, 6]), PackedInt32Array([1, 3, 5, 7])]:
		tri(p[f[0]], p[f[1]], p[f[2]], mid, cl[f[0]], cl[f[1]], cl[f[2]], uv)
		tri(p[f[1]], p[f[3]], p[f[2]], mid, cl[f[1]], cl[f[3]], cl[f[2]], uv)


## Turned on a lathe about +y: `prof` (radius, height) from its foot up the outside, and down again inside where it is hollow. `squash`: how
## deep to how wide. `mark(u, v)`: how light, round it (0..1) and along the profile.
func lathe(prof: PackedVector2Array, sides: int, role: String, tone := 1.0, squash := 1.0, at := Transform3D.IDENTITY, mark := Callable(), which := 0) -> void:
	var uv := _uv(role)
	var n := maxi(sides / 2, 4) if coarse else sides
	for v in prof.size() - 1:
		var lo := prof[v]
		var hi := prof[v + 1]
		var d := hi - lo
		if d.length_squared() < 1.0e-9:
			continue
		var out := Vector2(d.y, -d.x).normalized() * 0.01
		for q in n:
			var a0 := TAU * float(q) / float(n)
			var a1 := TAU * float(q + 1) / float(n)
			var e0 := Vector3(cos(a0), 0, sin(a0) * squash)
			var e1 := Vector3(cos(a1), 0, sin(a1) * squash)
			var p := at * (e0 * lo.x + Vector3.UP * lo.y)
			var p1 := at * (e1 * lo.x + Vector3.UP * lo.y)
			var r := at * (e0 * hi.x + Vector3.UP * hi.y)
			var r1 := at * (e1 * hi.x + Vector3.UP * hi.y)
			var way := at.basis * ((e0 + e1).normalized() * out.x + Vector3.UP * out.y)
			var core := (p + p1 + r + r1) * 0.25 - way
			var k0 := tone
			var k1 := tone
			if mark.is_valid():
				var m0: float = mark.call((float(q) + 0.5) / float(n), float(v) / float(prof.size() - 1))
				var m1: float = mark.call((float(q) + 0.5) / float(n), float(v + 1) / float(prof.size() - 1))
				k0 *= m0
				k1 *= m1
			tri(p, p1, r, core, shade(role, p, k0, which), shade(role, p1, k0, which), shade(role, r, k1, which), uv)
			tri(p1, r1, r, core, shade(role, p1, k0, which), shade(role, r1, k1, which), shade(role, r, k1, which), uv)


## A shaft from a to b, not quite round and not quite straight.
func pole(p: Vector3, q: Vector3, r0: float, r1: float, role: String, tone := 1.0, sides := 6) -> void:
	var y := (q - p).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.BACK).normalized()
	var at := Transform3D(Basis(x, y, x.cross(y)), p)
	var l := p.distance_to(q)
	lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(r0, 0.0), Vector2(lerpf(r0, r1, 0.4) * 1.05, l * 0.4), Vector2(r1, l), Vector2(0.0, l)]), sides, role, tone, 1.0, at)


## A blade of four faces, a ridge down its middle: `half` its half width by height (x, y), `thick` at the ridge.
func blade(half: PackedVector2Array, thick: float, role: String, at := Transform3D.IDENTITY, tone := 1.0) -> void:
	var uv := _uv(role)
	for v in half.size() - 1:
		var lo := half[v]
		var hi := half[v + 1]
		var mid := at * Vector3(0, (lo.y + hi.y) * 0.5, 0)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var e0 := at * Vector3(sx * lo.x, lo.y, 0)
				var e1 := at * Vector3(sx * hi.x, hi.y, 0)
				var m0 := at * Vector3(0, lo.y, sz * thick * minf(lo.x * 30.0, 1.0))
				var m1 := at * Vector3(0, hi.y, sz * thick * minf(hi.x * 30.0, 1.0))
				var edge := shade(role, e0, tone * 1.25)               # ground bright, dark in the fuller
				var fuller := shade(role, m0, tone * (0.78 if sx * sz > 0.0 else 0.9))
				tri(e0, m0, e1, mid, edge, fuller, edge, uv)
				tri(m0, m1, e1, mid, fuller, fuller, edge, uv)


## Cloth, a corner a point of `at(u, v)`, seen from both sides: `keep(u, v)` false where it is torn away.
func cloth(nu: int, nv: int, at: Callable, role: Callable, keep := Callable()) -> void:
	var us := maxi(nu / 3, 2) if coarse else nu
	var vs := maxi(nv / 3, 2) if coarse else nv
	for v in vs:
		for u in us:
			var u0 := float(u) / float(us)
			var u1 := float(u + 1) / float(us)
			var v0 := float(v) / float(vs)
			var v1 := float(v + 1) / float(vs)
			if keep.is_valid():
				var there: bool = keep.call((u0 + u1) * 0.5, (v0 + v1) * 0.5)
				if not there:
					continue
			var p: Vector3 = at.call(u0, v0)
			var q: Vector3 = at.call(u1, v0)
			var r: Vector3 = at.call(u0, v1)
			var s: Vector3 = at.call(u1, v1)
			var ro: String = role.call((u0 + u1) * 0.5, (v0 + v1) * 0.5)
			var nm := (q - p).cross(r - p).normalized()
			var uv := _uv(ro)
			for side: float in [-1.0, 1.0]:
				var core := (p + q + r + s) * 0.25 + nm * side * 0.05
				var k := 0.94 + 0.35 * nm.x * side                      # its folds hold light and shade
				tri(p, q, r, core, shade(ro, p, k), shade(ro, q, k), shade(ro, r, k * 0.92), uv)
				tri(q, s, r, core, shade(ro, q, k), shade(ro, s, k * 0.92), shade(ro, r, k * 0.92), uv)


# ------------------------------------------------------------------ the things

func _metal(more: Dictionary) -> String:
	return String(more.get("metal", "iron"))                      # theme-lint: ok (a palette role of PoiStyle)


## Upright, its butt in the ground at the origin: `long` metres, a leaf of iron on a socket; broken short with `snapped`.
func _spear(more: Dictionary) -> void:
	var l := float(more.get("long", 2.1))
	var wood := String(more.get("wood", "deadwood"))
	if bool(more.get("snapped", false)):
		l *= rr(0.35, 0.6)
		pole(Vector3(0, -0.15, 0), Vector3(0, l, 0), 0.019, 0.017, wood)
		for q in 3:                                              # splinters
			var a := TAU * r01()
			pole(Vector3(cos(a) * 0.008, l - 0.02, sin(a) * 0.008), Vector3(cos(a) * 0.012, l + rr(0.04, 0.12), sin(a) * 0.012), 0.008, 0.001, wood, 1.25, 4)
		return
	pole(Vector3(0, -0.15, 0), Vector3(0, l, 0), 0.020, 0.015, wood)
	lathe(PackedVector2Array([Vector2(0.023, l - 0.06), Vector2(0.017, l + 0.07)]), 6, _metal(more))
	blade(PackedVector2Array([Vector2(0.012, l + 0.05), Vector2(0.042, l + 0.13), Vector2(0.030, l + 0.22), Vector2(0.0, l + 0.36)]), 0.011, _metal(more))
	if bool(more.get("pennon", false)):
		var w := rr(0.32, 0.5)
		var ph := r01() * TAU
		cloth(8, 3, func(u: float, v: float) -> Vector3: return Vector3(0.015 + u * w, l - 0.10 - v * 0.24 * (1.0 - u * 0.75) - u * u * 0.22, sin(u * 7.0 + ph) * 0.035 * u),
			func(_u: float, _v: float) -> String: return "cloth", func(u: float, v: float) -> bool: return u < 0.7 or c.h(key, int(u * 8.0), int(v * 3.0)) < 0.7)


## Point down in the ground at the origin, hilt up.
func _sword(more: Dictionary) -> void:
	var m := _metal(more)
	var l := float(more.get("long", 0.82))
	blade(PackedVector2Array([Vector2(0.018, -0.06), Vector2(0.024, l * 0.5), Vector2(0.027, l)]), 0.006, m)
	box(Vector3(0, l + 0.012, 0), Vector3(0.21, 0.026, 0.028), m, 0.82)
	for e: float in [-1.0, 1.0]:
		box(Vector3(e * 0.108, l + 0.002, 0), Vector3(0.022, 0.040, 0.032), m, 0.95)
	lathe(PackedVector2Array([Vector2(0.014, l + 0.025), Vector2(0.018, l + 0.075), Vector2(0.013, l + 0.13)]), 6, "hide", 0.8, 0.8)
	lathe(PackedVector2Array([Vector2(0.0, l + 0.125), Vector2(0.026, l + 0.135), Vector2(0.030, l + 0.155), Vector2(0.020, l + 0.178), Vector2(0.0, l + 0.183)]), 8, m, 0.95, 0.6)


## Its head bitten into the ground or a log at the origin, the haft slanting up along +y.
func _axe(more: Dictionary) -> void:
	var m := _metal(more)
	pole(Vector3(0, -0.06, 0), Vector3(0, 0.74, 0), 0.016, 0.019, String(more.get("wood", "deadwood")))
	box(Vector3(0, 0.0, 0), Vector3(0.055, 0.075, 0.042), m, 0.8)
	blade(PackedVector2Array([Vector2(0.034, 0.02), Vector2(0.045, 0.08), Vector2(0.075, 0.15)]), 0.010, m, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3.ZERO))


## A shaft in the ground, its feathers up.
func _arrow(_more: Dictionary) -> void:
	pole(Vector3(0, -0.05, 0), Vector3(0, 0.62, 0), 0.0055, 0.0055, "plank", 1.0, 4)
	for q in 3:
		var a := TAU * float(q) / 3.0
		box(Vector3(cos(a) * 0.014, 0.54, sin(a) * 0.014), Vector3(0.022, 0.12, 0.0025), "canvas", 1.1, Basis(Vector3.UP, -a), 0.6)


## A helm standing on its rim: a ridged skull of four plates, a brow band, a nasal, the dark where a face was.
func _helm(more: Dictionary) -> void:
	var m := _metal(more)
	var band := func(u: float, v: float) -> float: return (0.72 if absf(fposmod(u * 4.0, 1.0) - 0.5) > 0.42 else 1.0) * (0.86 + 0.3 * v)
	lathe(PackedVector2Array([Vector2(0.118, 0.0), Vector2(0.122, 0.10), Vector2(0.108, 0.17), Vector2(0.070, 0.235), Vector2(0.022, 0.275), Vector2(0.0, 0.282)]), 16, m, 1.0, 1.18, Transform3D.IDENTITY, band)
	lathe(PackedVector2Array([Vector2(0.124, 0.088), Vector2(0.129, 0.092), Vector2(0.129, 0.120), Vector2(0.122, 0.124)]), 16, m, 1.18, 1.18)
	lathe(PackedVector2Array([Vector2(0.108, 0.0), Vector2(0.110, 0.09)]), 12, "dark", 0.7, 1.18)
	box(Vector3(0, 0.055, 0.146), Vector3(0.082, 0.052, 0.012), "dark", 0.6)                 # the eyes
	box(Vector3(0, 0.050, 0.152), Vector3(0.020, 0.105, 0.012), m, 1.1)
	if r01() < 0.4:                                               # cheek plates, one of them hanging
		for e: float in [-1.0, 1.0]:
			box(Vector3(e * 0.108, -0.045, 0.072), Vector3(0.010, 0.10, 0.075), m, 0.9, Basis(Vector3.BACK, e * rr(0.02, 0.4)), 1.1)


## A round of planks with a rim and a boss, its face up along +y. `cut`: hewn by a blade.
func _round_shield(more: Dictionary) -> void:
	var r := float(more.get("r", 0.40))
	var two := "cloth" if r01() < 0.6 else "hide"
	var quarters := r01() < 0.5
	var uv := _uv("plank")
	var gone := int(r01() * 20.0) if bool(more.get("cut", r01() < 0.4)) else -9
	var n := 20
	for q in n:
		if absi(q - gone) <= 1 or coarse and q % 2 == 1:
			continue
		var a0 := TAU * float(q) / float(n)
		var a1 := TAU * float(q + (2 if coarse else 1)) / float(n)
		var e0 := Vector3(cos(a0), 0, sin(a0))
		var e1 := Vector3(cos(a1), 0, sin(a1))
		var role := two if (int(float(q) / 5.0) % 2 == 0 if quarters else false) else "plank"
		var up := Vector3(0, 0.055, 0)                            # it is dished: the boss stands highest
		for ring in 2:
			var lo := (0.12 if ring == 0 else 0.6) * r
			var hi := (0.6 if ring == 0 else 1.0) * r
			var y0 := up * (1.0 - lo / r)
			var y1 := up * (1.0 - hi / r)
			var ro := role if ring == 1 or quarters else "plank"
			for side: float in [-1.0, 1.0]:
				var off := Vector3(0, 0.007 * side, 0)
				var core := (e0 + e1) * 0.25 * (lo + hi) + (y0 + y1) * 0.5
				var k := 1.0 if side > 0.0 else 0.62
				var seam := 0.72 if int((e0.x * hi + r) / 0.09) % 2 == 0 else 1.0       # its planks, laid side by side
				tri(e0 * lo + y0 + off, e1 * lo + y0 + off, e0 * hi + y1 + off, core, shade(ro, e0 * lo, k * seam), shade(ro, e1 * lo, k), shade(ro, e0 * hi, k * seam * 0.9), uv)
				tri(e1 * lo + y0 + off, e1 * hi + y1 + off, e0 * hi + y1 + off, core, shade(ro, e1 * lo, k), shade(ro, e1 * hi, k * 0.9), shade(ro, e0 * hi, k * seam * 0.9), uv)
		var rim := (e0 + e1).normalized() * r
		box(rim, Vector3(0.018, 0.026, TAU * r / float(n) * (2.1 if coarse else 1.06)), _metal(more), 0.9, Basis(Vector3.UP, -(a0 + a1) * 0.5))
	lathe(PackedVector2Array([Vector2(0.090, 0.046), Vector2(0.088, 0.058), Vector2(0.066, 0.064), Vector2(0.058, 0.092), Vector2(0.030, 0.114), Vector2(0.0, 0.120)]), 12, _metal(more), 1.05)


## A long shield standing on its point at the origin, its face to +z, bowed about the arm.
func _kite_shield(more: Dictionary) -> void:
	var h := float(more.get("h", 0.95))
	var w := 0.27
	var at := func(u: float, v: float) -> Vector3:
		var x := (u * 2.0 - 1.0) * w * (1.0 - pow(1.0 - v, 1.9)) * (1.0 if v < 0.8 else sqrt(maxf(1.0 - pow((v - 0.8) / 0.215, 2.0), 0.02)))
		return Vector3(x, v * h, -x * x * 1.1)
	var cross := r01() < 0.5
	cloth(8, 9, at, func(u: float, v: float) -> String: return "cloth" if (absf(u - 0.5) < 0.13 or absf(v - 0.62) < 0.07) == cross else "plank")
	for e in 9:
		for s: float in [0.0, 1.0]:
			var p: Vector3 = at.call(s, float(e) / 9.0)
			var q: Vector3 = at.call(s, float(e + 1) / 9.0)
			pole(p, q, 0.012, 0.012, _metal(more), 0.95, 4)
	lathe(PackedVector2Array([Vector2(0.055, 0.0), Vector2(0.050, 0.020), Vector2(0.025, 0.045), Vector2(0.0, 0.050)]), 10, _metal(more), 1.05, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, h * 0.62, 0.0)))


## A pole with a cross-bar and the lord's colours, their folds blown toward +x, the hem in tatters with `torn`.
func _banner(more: Dictionary) -> void:
	var h := float(more.get("h", 4.4))
	var w := float(more.get("w", 1.25))
	var drop := float(more.get("drop", 1.9))
	var torn := float(more.get("torn", 0.5))
	pole(Vector3(0, -0.35, 0), Vector3(0, h, 0), 0.045, 0.032, String(more.get("wood", "timber")), 1.0, 8)
	lathe(PackedVector2Array([Vector2(0.034, h - 0.02), Vector2(0.058, h + 0.03), Vector2(0.040, h + 0.09), Vector2(0.0, h + 0.24)]), 8, _metal(more), 1.1)
	pole(Vector3(-0.12, h - 0.16, 0.03), Vector3(w + 0.10, h - 0.13, 0.03), 0.022, 0.019, String(more.get("wood", "timber")))
	for q in 5:                                                  # it hangs by rings of cord
		var x := 0.10 + (w - 0.12) * float(q) / 4.0
		box(Vector3(x, h - 0.16, 0.03), Vector3(0.018, 0.085, 0.056), "hide", 0.8)
	var ph := r01() * TAU
	var at := func(u: float, v: float) -> Vector3:
		var sway := v * v * 0.35
		return Vector3(0.06 + u * w * (1.0 - 0.06 * v) + sway * 0.4, h - 0.2 - v * drop, 0.03 + sin(u * 11.0 + ph + v * 1.7) * (0.03 + 0.09 * v) + sway * 0.5)
	var tatter := func(u: float, v: float) -> bool:
		var deep := 0.5 * VoxelVolume.value_noise(u * 6.0 + ph * 9.0, 2.0, key) + 0.5 * c.h(key, int(u * 9.0), 5)
		return v < 1.0 - torn * deep * 0.75 and not (torn > 0.3 and c.h(key, int(u * 9.0), int(v * 7.0)) < torn * 0.05)
	var field := func(u: float, v: float) -> String:
		return "hide" if u < 0.07 or u > 0.93 or v < 0.05 else ("canvas" if absf(u - 0.5) + absf(v - 0.42) * 1.3 < 0.20 and absf(u - 0.5) + absf(v - 0.42) * 1.3 > 0.11 else "cloth")
	cloth(18, 16, at, field, tatter)


## A coat of mail on a cross of poles, a helm over it, as a trophy stands: at the origin, its face to +z.
func _coat(more: Dictionary) -> void:
	var m := _metal(more)
	var wood := String(more.get("wood", "deadwood"))
	pole(Vector3(0, -0.4, 0), Vector3(0, 1.78, 0), 0.048, 0.040, wood, 1.0, 8)
	pole(Vector3(-0.62, 1.40, 0), Vector3(0.62, 1.44, 0), 0.030, 0.027, wood, 0.95)
	var links := func(u: float, v: float) -> float: return 0.80 + 0.32 * float((int(u * 26.0) + int(v * 40.0)) % 2)
	# (the skirt hangs open, in folds: no barrel)
	var hem := rr(0.0, TAU)
	var body: Array[Vector3] = [Vector3(0.27, 0.62, 0.16), Vector3(0.24, 0.80, 0.14), Vector3(0.205, 1.00, 0.125), Vector3(0.225, 1.20, 0.14), Vector3(0.25, 1.38, 0.125), Vector3(0.17, 1.47, 0.095), Vector3(0.075, 1.52, 0.075)]
	var n := 10 if coarse else 26
	var uv := _uv(m)
	for v in body.size() - 1:
		for q in n:
			var p: Array[Vector3] = []
			for e in 4:
				var ring: Vector3 = body[v + (e >> 1)]
				var a := TAU * float(q + (e & 1)) / float(n)
				var fold := 1.0 + 0.09 * sin(a * 7.0 + hem) * maxf(1.0 - float(v + (e >> 1)) * 0.3, 0.0)
				var low := ring.y - (0.07 * absf(sin(a * 5.0 + hem)) if v + (e >> 1) == 0 else 0.0)
				p.append(Vector3(cos(a) * ring.x * fold, low, sin(a) * ring.z * fold))
			var k0: float = links.call(float(q) / 26.0, float(v) * 0.17)
			var k1: float = links.call(float(q + 1) / 26.0, float(v) * 0.17 + 0.03)
			var core := Vector3(0, body[v].y, 0)
			tri(p[0], p[1], p[2], core, shade(m, p[0], k0), shade(m, p[1], k1), shade(m, p[2], k1), uv)
			tri(p[1], p[3], p[2], core, shade(m, p[1], k1), shade(m, p[3], k0), shade(m, p[2], k1), uv)
	for e: float in [-1.0, 1.0]:                                  # sleeves over the cross-piece, their cuffs hanging
		var arm := Transform3D(Basis(Vector3.BACK, -e * (PI * 0.5 + 0.28)), Vector3(e * 0.17, 1.42, 0))
		lathe(PackedVector2Array([Vector2(0.092, 0.0), Vector2(0.082, 0.16), Vector2(0.094, 0.33), Vector2(0.076, 0.34)]), 12, m, 0.95, 1.0, arm, links)
	lathe(PackedVector2Array([Vector2(0.226, 0.965), Vector2(0.232, 0.985), Vector2(0.226, 1.005)]), 16, "hide", 0.8, 0.60)       # the belt, let out
	box(Vector3(0.03, 0.985, 0.142), Vector3(0.055, 0.05, 0.012), m, 1.25)
	if not bool(more.get("bare", false)):
		var had := t
		t = t * Transform3D(Basis(Vector3.UP, rr(-0.25, 0.25)) * Basis(Vector3.RIGHT, 0.14) * Basis(Vector3.BACK, rr(-0.12, 0.12)), Vector3(0, 1.60, 0.0))
		_helm(more)
		t = had


## A cart's wheel about +z at the origin: nave, spokes, six felloes, an iron tyre. `gone`: so many spokes broken out.
func _wheel(more: Dictionary) -> void:
	var r := float(more.get("r", 0.5))
	var wood := String(more.get("wood", "timber"))
	var gone := int(more.get("gone", 0))
	var lie := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	var joint := func(u: float, _v: float) -> float: return 0.62 if absf(fposmod(u * 6.0, 1.0) - 0.5) > 0.45 else 1.0
	lathe(PackedVector2Array([Vector2(r * 0.84, -0.032), Vector2(r * 0.965, -0.036), Vector2(r * 0.965, 0.036), Vector2(r * 0.84, 0.032), Vector2(r * 0.84, -0.032)]), 24, wood, 1.0, 1.0, lie, joint)
	lathe(PackedVector2Array([Vector2(r * 0.965, -0.030), Vector2(r, -0.028), Vector2(r, 0.028), Vector2(r * 0.965, 0.030)]), 24, _metal(more), 0.9, 1.0, lie)
	lathe(PackedVector2Array([Vector2(0.0, -0.10), Vector2(r * 0.10, -0.10), Vector2(r * 0.17, -0.05), Vector2(r * 0.18, 0.05), Vector2(r * 0.10, 0.11), Vector2(0.0, 0.11)]), 10, wood, 0.85, 1.0, lie)
	lathe(PackedVector2Array([Vector2(r * 0.112, 0.085), Vector2(r * 0.120, 0.100), Vector2(r * 0.105, 0.115)]), 10, _metal(more), 0.9, 1.0, lie)
	var n := 10
	for q in n:
		var a := TAU * (float(q) + 0.5) / float(n)
		var dir := Vector3(cos(a), sin(a), 0)
		var to := 0.86
		if posmod(q * 7 + key, n) < gone:
			to = rr(0.25, 0.6)
		pole(dir * r * 0.14, dir * r * to, 0.026, 0.020, wood, 1.05, 5)


## Staves, bellied, held by four hoops, a lid sunk in its chime; standing at the origin.
func _barrel(more: Dictionary) -> void:
	var h := float(more.get("h", 0.86))
	var r := float(more.get("r", 0.29))
	var staves := func(u: float, _v: float) -> float: return 0.60 if fposmod(u * 18.0, 1.0) < 0.01 or int(u * 36.0) % 2 == 0 and absf(fposmod(u * 18.0, 1.0) - 0.25) < 0.26 and int(u * 18.0) % 5 == 0 else 0.86 + 0.24 * c.h(key, int(u * 18.0), 9)
	lathe(PackedVector2Array([Vector2(r * 0.80, 0.0), Vector2(r * 0.93, h * 0.2), Vector2(r, h * 0.5), Vector2(r * 0.93, h * 0.8), Vector2(r * 0.80, h), Vector2(r * 0.73, h), Vector2(r * 0.73, h - 0.05), Vector2(0.0, h - 0.05)]), 18, String(more.get("wood", "plank")), 1.0, 1.0, Transform3D.IDENTITY, staves)
	for q: float in [0.06, 0.27, 0.73, 0.94]:
		var at := r * lerpf(0.80, 1.0, 1.0 - pow(absf(q - 0.5) * 2.0, 1.8)) + 0.004
		lathe(PackedVector2Array([Vector2(at - 0.004, h * q - 0.024), Vector2(at + 0.006, h * q - 0.022), Vector2(at + 0.006, h * q + 0.022), Vector2(at - 0.004, h * q + 0.024)]), 18, _metal(more), 0.85)


## A basket of wicker, rods woven over and under upright stakes; `full`: earth heaped in it.
func _basket(more: Dictionary) -> void:
	var r := float(more.get("r", 0.40))
	var h := float(more.get("h", 0.80))
	var role := String(more.get("role", "straw"))
	var uv := _uv(role)
	var stakes := 12
	var rows := 4 if coarse else maxi(int(h / 0.075), 3)
	for v in rows:
		var y0 := h * float(v) / float(rows)
		var y1 := h * float(v + 1) / float(rows)
		for q in stakes:
			var bulge := 0.014 if (q + v) % 2 == 0 else -0.010            # over one stake, under the next
			var a0 := TAU * float(q) / float(stakes)
			var a1 := TAU * float(q + 1) / float(stakes)
			var am := (a0 + a1) * 0.5
			var wide := r * (1.0 + 0.06 * sin(float(v) / float(rows) * PI))
			var e0 := Vector3(cos(a0), 0, sin(a0)) * wide
			var e1 := Vector3(cos(a1), 0, sin(a1)) * wide
			var em := Vector3(cos(am), 0, sin(am)) * (wide + bulge)
			var core := Vector3(0, (y0 + y1) * 0.5, 0)
			var k := 1.08 if bulge > 0.0 else 0.72
			for half: Array in [[e0, em], [em, e1]]:
				var p: Vector3 = half[0]
				var q1: Vector3 = half[1]
				var u := Vector3.UP
				tri(p + u * y0, q1 + u * y0, p + u * y1, core, shade(role, p, k * 0.66), shade(role, q1, k * 0.66), shade(role, p, k * 1.05), uv)
				tri(q1 + u * y0, q1 + u * y1, p + u * y1, core, shade(role, q1, k * 0.66), shade(role, q1, k * 1.05), shade(role, p, k * 1.05), uv)
	if not coarse:
		for q in stakes:
			var a := TAU * float(q) / float(stakes)
			var at := Vector3(cos(a), 0, sin(a)) * r
			pole(at + Vector3(0, h - 0.04, 0), at + Vector3(0, h + rr(0.05, 0.13), 0), 0.013, 0.010, "bark", 1.0, 4)
	if bool(more.get("full", false)):
		lathe(PackedVector2Array([Vector2(r * 0.98, h - 0.03), Vector2(r * 0.6, h + 0.07), Vector2(0.0, h + 0.12)]), 10, "soil")
	else:
		lathe(PackedVector2Array([Vector2(r * 0.93, h), Vector2(r * 0.90, h * 0.2), Vector2(0.0, h * 0.18)]), stakes, "dark", 1.4)


## A hewn stone figure, `high` metres, facing +z: a robe to the ground, both hands at a cup, a belt and a long knife, a braid down its back, and a
## face the weather has taken, or, `clean`, one washed free of lichen. One surface round it, pushed out and in.
## (Told as two things, its body and from NECK up its head, which wants the finer cuts.)
func _guardian(more: Dictionary, from: float, to: float, rows_n: int, sides_n: int) -> void:
	var high := float(more.get("high", 3.0))
	var clean := bool(more.get("clean", false))
	var rows := rows_n / 4 if coarse else rows_n
	var sides := 12 if coarse else sides_n
	var uv := _uv("stone")
	var was := PackedVector3Array()
	var was_c := PackedColorArray()
	for v in rows + 1:
		var y := lerpf(from, to, float(v) / float(rows))
		var ring := PackedVector3Array()
		var tones := PackedColorArray()
		for q in sides + 1:
			var a := TAU * float(posmod(q, sides)) / float(sides) - PI
			a -= 0.5 * sin(a)                            # more of its cuts lie in front
			var r := _figure_wide(y)
			var up := _carving(a, y, r, clean) * (0.6 if coarse else 1.0)
			var e := Vector2(sin(a), cos(a))
			var round_r := 1.0 / pow(pow(absf(e.x) / r.x, 2.6) + pow(absf(e.y) / r.y, 2.6), 1.0 / 2.6)       # rounder than a block, squarer than a man
			var grain := (VoxelVolume.value_noise(a * 6.0 + 30.0, y * 34.0, key) - 0.5) * 0.010
			var p := Vector3(e.x, 0, e.y) * (round_r + up + grain) * high + Vector3.UP * y * high
			ring.append(p)
			var lichen := 0.0 if clean else VoxelVolume.value_noise(a * 2.2 + 9.0, y * 11.0, key + 5)
			var k := clampf(1.0 + up * 9.0, 0.62, 1.25) * (0.86 + 0.24 * y)
			var tone := shade("stone", p, k)
			if lichen > 0.62:
				tone = tone.lerp(shade("moss" if c.roles.has("moss") else "stone2", p, 1.05), 0.55)
			tones.append(tone)
		if v > 0:
			for q in sides:
				var mid := (was[q] + ring[q + 1]) * 0.5
				var core := Vector3(0, mid.y, 0) + (mid - Vector3(0, mid.y, 0)) * 0.3
				tri(was[q], was[q + 1], ring[q], core, was_c[q], was_c[q + 1], tones[q], uv)
				tri(was[q + 1], ring[q + 1], ring[q], core, was_c[q + 1], tones[q + 1], tones[q], uv)
		was = ring
		was_c = tones
	for q in (sides if to >= 1.0 else 0):                         # its crown
		tri(was[q], was[q + 1], Vector3(0, high * 1.006, 0), Vector3(0, high * 0.9, 0), was_c[q], was_c[q + 1], was_c[q], uv)


## Half its breadth and half its depth at a height, both in shares of its whole height.
static func _figure_wide(y: float) -> Vector2:
	const AT: Array[Vector3] = [Vector3(0.0, 0.205, 0.115), Vector3(0.10, 0.185, 0.108), Vector3(0.36, 0.160, 0.098), Vector3(0.40, 0.158, 0.098), Vector3(0.62, 0.188, 0.108),
		Vector3(0.70, 0.190, 0.105), Vector3(0.745, 0.150, 0.092), Vector3(0.768, 0.078, 0.074), Vector3(0.785, 0.080, 0.080), Vector3(0.82, 0.096, 0.096), Vector3(0.88, 0.102, 0.102),
		Vector3(0.925, 0.098, 0.100), Vector3(0.930, 0.118, 0.120), Vector3(0.955, 0.115, 0.117), Vector3(0.975, 0.085, 0.088), Vector3(1.0, 0.040, 0.042)]
	for q in AT.size() - 1:
		if y <= AT[q + 1].x:
			var t := (y - AT[q].x) / (AT[q + 1].x - AT[q].x)
			return Vector2(lerpf(AT[q].y, AT[q + 1].y, t), lerpf(AT[q].z, AT[q + 1].z, t))
	return Vector2(AT[AT.size() - 1].y, AT[AT.size() - 1].z)


## How far the mason left the stone standing, or cut it in: `a` round it from the front, `y` its height, in shares of the whole height.
static func _carving(a: float, y: float, r: Vector2, clean: bool) -> float:
	var x := a * lerpf(r.x, r.y, 0.4)                              # over the surface from the middle of the front
	var side := absf(x)
	var out := 0.0
	var p := Vector2(side, y)
	if y > 0.38 and y < 0.76:
		out += 0.026 * _ridge(p, Vector2(0.235, 0.70), Vector2(0.215, 0.545), 0.032)                       # arms, hands
		out += 0.026 * _ridge(p, Vector2(0.215, 0.545), Vector2(0.045, 0.565), 0.026)
		out += 0.040 * _ridge(p, Vector2(0.0, 0.548), Vector2(0.0, 0.612), 0.028)                          # the cup
		out -= 0.010 * _ridge(p, Vector2(0.0, 0.625), Vector2(0.02, 0.625), 0.014)
		out += 0.010 * _ridge(p, Vector2(0.10, 0.735), Vector2(0.0, 0.665), 0.012)                         # the collar
	if y > 0.08 and y < 0.42:
		out += 0.016 * clampf((0.016 - absf(y - 0.385)) * 160.0, 0.0, 1.0)                                  # belt, buckle, knife
		out += 0.014 * _ridge(Vector2(x, y), Vector2(0.0, 0.385), Vector2(0.012, 0.385), 0.020)
		out += 0.018 * _ridge(Vector2(x, y), Vector2(0.10, 0.37), Vector2(0.075, 0.20), 0.014)
		out += 0.007 * sin(x * 95.0) * clampf((0.33 - y) * 8.0, 0.0, 1.0)                                    # the robe's folds
	if y > 0.03 and y < 0.075:
		out += 0.007 * sin(x * 160.0 + y * 90.0)                                                           # a hem of knots
	if a > 2.75 or a < -2.75:
		var back := (PI - absf(a)) * 0.10
		if y > 0.42 and y < 0.92:                                                                          # the braid
			out += 0.030 * clampf((0.022 - back) * 90.0, 0.0, 1.0) * (0.75 + 0.25 * sin(y * 150.0))
	if y > 0.775 and y < 0.93:
		var k := 1.0 if clean else 0.34
		var f := 0.0
		f += 0.036 * _ridge(p, Vector2(0.0, 0.896), Vector2(0.0, 0.862), 0.011)                            # nose
		f += 0.018 * _ridge(p, Vector2(0.008, 0.862), Vector2(0.014, 0.862), 0.009)
		f += 0.020 * _ridge(p, Vector2(0.008, 0.898), Vector2(0.066, 0.892), 0.010)                        # brows
		f -= 0.024 * _ridge(p, Vector2(0.026, 0.879), Vector2(0.050, 0.879), 0.010)                        # eyes in their hollows, lidded
		f += 0.015 * _ridge(p, Vector2(0.030, 0.878), Vector2(0.046, 0.878), 0.005)
		f += 0.012 * _ridge(p, Vector2(0.050, 0.856), Vector2(0.056, 0.846), 0.016)                        # cheeks
		f += 0.013 * _ridge(p, Vector2(0.004, 0.848), Vector2(0.040, 0.836), 0.006)                        # a moustache, a mouth
		f -= 0.016 * _ridge(p, Vector2(0.0, 0.833), Vector2(0.020, 0.834), 0.005)
		f += 0.014 * _ridge(p, Vector2(0.0, 0.806), Vector2(0.014, 0.806), 0.014)                          # chin
		out += f * k
		out += 0.016 * _ridge(p, Vector2(0.150, 0.885), Vector2(0.148, 0.855), 0.012)                      # ears
	return out


## 1 on the line from `p0` to `p1`, 0 a `wide` beside it, round between.
static func _ridge(p: Vector2, p0: Vector2, p1: Vector2, wide: float) -> float:
	var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, p0, p1)) / wide
	return 0.0 if d >= 1.0 else (1.0 - d * d) * (1.0 - d * d)


## The cage that goes round a lighthouse's lamp, hung by its middle at the origin: rings and ribs, and on its back a curved shutter of plates
## riveted together, a mirror within. The light goes out by its open side, +z.
func _lantern(more: Dictionary) -> void:
	var m := _metal(more)
	var r := float(more.get("r", 0.86))
	var high := float(more.get("h", 1.45))
	pole(Vector3(0, -0.12, 0), Vector3(0, 0.02, 0), 0.05, 0.05, m, 1.0, 8)
	for q in 4:
		var a := PI * 0.25 + PI * 0.5 * float(q)
		pole(Vector3(0, -0.10, 0), Vector3(cos(a) * r, -0.16, sin(a) * r), 0.020, 0.016, m, 0.95, 5)
	for y: float in [-0.16, -0.16 - high * 0.5, -0.16 - high]:
		lathe(PackedVector2Array([Vector2(r - 0.02, y - 0.025), Vector2(r + 0.02, y - 0.025), Vector2(r + 0.02, y + 0.025), Vector2(r - 0.02, y + 0.025), Vector2(r - 0.02, y - 0.025)]), 24, m, 1.05)
	var uv := _uv(m)
	var plates := 4 if coarse else 12
	for q in plates:                                              # the shutter: a third of the way round and more
		var a0 := PI * 1.5 + (float(q) / float(plates) - 0.5) * 3.4
		var a1 := PI * 1.5 + (float(q + 1) / float(plates) - 0.5) * 3.4
		var tone := rr(0.82, 1.06)
		for inner: float in [0.0, 1.0]:
			var rad := r - 0.015 * inner
			var role := PoiCanvas.BRIGHT if inner > 0.5 else m
			var p := Vector3(cos(a0) * rad, -0.18, sin(a0) * rad)
			var p1 := Vector3(cos(a1) * rad, -0.18, sin(a1) * rad)
			var d := Vector3(0, -high + 0.04, 0)
			var core := (p + p1) * (0.5 if inner < 0.5 else 0.8) * Vector3(1, 0, 1) + Vector3(0, -high * 0.5, 0)
			tri(p, p1, p + d, core, shade(role, p, tone), shade(role, p1, tone), shade(role, p + d, tone * 0.85), uv)
			tri(p1, p1 + d, p + d, core, shade(role, p1, tone), shade(role, p1 + d, tone * 0.85), shade(role, p + d, tone * 0.85), uv)
		if not coarse:
			for y2: float in [0.08, 0.36, 0.64, 0.92]:            # rivets
				box(Vector3(cos(a0) * (r + 0.004), -0.18 - high * y2, sin(a0) * (r + 0.004)), Vector3.ONE * 0.022, m, 1.25, Basis(Vector3.UP, -a0))
	for q in 5:                                                   # ribs over the open side
		var a := PI * 0.5 + (float(q) - 2.0) * 0.55
		pole(Vector3(cos(a) * r, -0.16, sin(a) * r), Vector3(cos(a) * r, -0.16 - high, sin(a) * r), 0.013, 0.013, m, 1.0, 5)


## A crank wheel, its axle along +z from the origin: six spokes, a rim worn bright, a handle of wood.
func _crank(more: Dictionary) -> void:
	var m := _metal(more)
	var r := float(more.get("r", 0.24))
	pole(Vector3(0, 0, -0.14), Vector3(0, 0, 0.05), 0.028, 0.028, m, 0.9, 8)
	lathe(PackedVector2Array([Vector2(r - 0.018, -0.016), Vector2(r + 0.016, -0.016), Vector2(r + 0.016, 0.016), Vector2(r - 0.018, 0.016), Vector2(r - 0.018, -0.016)]), 20, m, 1.2, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	for q in 6:
		var a := TAU * float(q) / 6.0
		pole(Vector3(cos(a) * 0.02, sin(a) * 0.02, 0), Vector3(cos(a) * r, sin(a) * r, 0), 0.014, 0.011, m, 1.0, 5)
	pole(Vector3(r, 0, 0.01), Vector3(r, 0, 0.17), 0.020, 0.024, "timber", 1.15, 8)


## One surface along a line: `ring(t, a)` gives its corner at the share t of the line and the angle a round it, `tone(t, a)` its shade.
func skin(rows: int, sides: int, role: String, ring: Callable, tone: Callable) -> void:
	var uv := _uv(role)
	var was := PackedVector3Array()
	var was_c := PackedColorArray()
	for v in rows + 1:
		var f := float(v) / float(rows)
		var now := PackedVector3Array()
		var now_c := PackedColorArray()
		var mid := Vector3.ZERO
		for q in sides + 1:
			var a := TAU * float(posmod(q, sides)) / float(sides)
			var p: Vector3 = ring.call(f, a)
			var k: float = tone.call(f, a)
			now.append(p)
			now_c.append(shade(role, p, k))
			if q < sides:
				mid += p / float(sides)
		if v > 0:
			var core := (mid + was[0] * 0.5 + was[sides / 2] * 0.5) * 0.5
			for q in sides:
				tri(was[q], was[q + 1], now[q], core, was_c[q], was_c[q + 1], now_c[q], uv)
				tri(was[q + 1], now[q + 1], now[q], core, was_c[q + 1], now_c[q + 1], now_c[q], uv)
		was = now
		was_c = now_c


## A man of the frozen crew on his bench at the origin, looking to +z, bent over the loom of his oar with both hands on it: hood or iron cap, rime on
## his shoulders and in his beard. `cloak` its role; `bent` radians; `face`: 0 none is shown, 1 rimed, 2 as he was; `covered`: a cloth over it.
func _rower(more: Dictionary) -> void:
	var cloak := String(more.get("cloak", "hide"))
	var bent := float(more.get("bent", 0.3))
	var face := int(more.get("face", 1))
	var fold := rr(0.0, TAU)
	var lean := func(y: float) -> float: return sin(bent) * y * (0.6 + 0.7 * y)       # his back is round
	var hem := -0.42 if bool(more.get("stands", false)) else -0.06
	skin(4 if coarse else 11, 7 if coarse else 20, cloak, func(f: float, a: float) -> Vector3:
		var y := lerpf(hem, 0.70, f)
		var wide := lerpf(0.27, 0.215, f) if f < 0.72 else lerpf(0.235, 0.075, pow((f - 0.72) / 0.28, 1.6))
		wide *= 1.0 + 0.07 * sin(a * 8.0 + fold) * (1.0 - f)
		return Vector3(cos(a) * wide, y - 0.05 * maxf(sin(a * 4.0 + fold), 0.0) * (1.0 - f), sin(a) * wide * 0.70 + float(lean.call(maxf(y, 0.0)))),
		func(f: float, a: float) -> float: return 0.72 + 0.34 * f + 0.14 * sin(a * 8.0 + fold))
	var stands := bool(more.get("stands", false))                 # he at the helm: his feet 0.86 under the origin, his hands low before him
	for e: float in [-1.0, 1.0]:                                  # thighs, shins, boots
		if stands:
			pole(Vector3(e * 0.10, 0.02, 0.0), Vector3(e * 0.13, -0.80, 0.02), 0.092, 0.060, "dark", 1.4, 7)
			box(Vector3(e * 0.13, -0.82, 0.07), Vector3(0.10, 0.08, 0.25), "hide", 0.6)
			var past := float(lean.call(0.55))
			var bend := Vector3(e * 0.29, 0.34, past + 0.10)
			pole(Vector3(e * 0.19, 0.60, past), bend, 0.072, 0.056, cloak, 0.95, 7)
			pole(bend, Vector3(e * 0.12, 0.20, 0.36), 0.055, 0.036, cloak, 1.05, 7)
			box(Vector3(e * 0.12, 0.20, 0.38), Vector3(0.062, 0.078, 0.070), "ice" if c.roles.has("ice") and face < 2 else "hide", 1.0)
			continue
		pole(Vector3(e * 0.11, 0.04, 0.06), Vector3(e * 0.15, 0.05, 0.44), 0.082, 0.066, "dark", 1.5, 7)
		pole(Vector3(e * 0.15, 0.05, 0.43), Vector3(e * 0.15, -0.34, 0.50), 0.062, 0.048, "hide", 0.8, 7)
		box(Vector3(e * 0.15, -0.37, 0.56), Vector3(0.09, 0.075, 0.22), "hide", 0.6)
		var z := float(lean.call(0.55))
		var elbow := Vector3(e * 0.29, 0.40, z + 0.20)
		var hand := Vector3(e * 0.10, 0.58, 0.52)
		pole(Vector3(e * 0.19, 0.60, z), elbow, 0.072, 0.056, cloak, 0.95, 7)
		pole(elbow, hand, 0.055, 0.036, cloak, 1.05, 7)
		box(hand + Vector3(0, 0.0, 0.03), Vector3(0.062, 0.078, 0.070), "ice" if c.roles.has("ice") and face < 2 else "hide", 1.0)
	var top := Vector3(0, 0.70, float(lean.call(0.70)))
	var head := Transform3D(Basis(Vector3.RIGHT, bent * 1.5), top)
	var skin_role := "flesh" if face == 2 and c.roles.has("flesh") else ("ice" if c.roles.has("ice") else "canvas")
	lathe(PackedVector2Array([Vector2(0.050, -0.04), Vector2(0.052, 0.03), Vector2(0.086, 0.08), Vector2(0.092, 0.15), Vector2(0.080, 0.22), Vector2(0.0, 0.27)]), 14, skin_role, 0.95, 1.16, head)
	if not coarse and face > 0:
		var had := t
		t = had * head
		box(Vector3(0, 0.135, 0.112), Vector3(0.024, 0.052, 0.030), skin_role, 1.1, Basis(Vector3.RIGHT, -0.2), 0.6)      # nose, brow, eyes
		box(Vector3(0, 0.172, 0.098), Vector3(0.110, 0.014, 0.022), skin_role, 0.85)
		for e: float in [-1.0, 1.0]:
			box(Vector3(e * 0.034, 0.152, 0.100), Vector3(0.026, 0.014, 0.010), "dark", 0.7)
		for q in 9:                                              # the beard, frozen in locks
			var x := (float(q) - 4.0) * 0.019
			pole(Vector3(x, 0.10 - absf(x) * 0.1, 0.092 - absf(x) * 0.5), Vector3(x * 0.8, rr(-0.10, -0.03), 0.125 - absf(x) * 0.3), 0.016, 0.004, "ice" if q % 2 == 0 and c.roles.has("ice") else "canvas", rr(0.85, 1.1), 4)
		t = had
	if bool(more.get("covered", false)):
		var over := head * Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0.0))
		cloth(6, 6, func(u: float, v: float) -> Vector3: return over * Vector3((u - 0.5) * 0.24, 0.26 - v * 0.30, 0.125 - 0.10 * pow(absf(u - 0.5) * 2.0, 2.0) + 0.01 * sin(u * 14.0)), func(_u: float, _v: float) -> String: return "canvas")
	if r01() < 0.5:                                                # an iron cap, or the hood up
		lathe(PackedVector2Array([Vector2(0.100, 0.165), Vector2(0.104, 0.19), Vector2(0.090, 0.245), Vector2(0.045, 0.292), Vector2(0.0, 0.312)]), 14, _metal(more), 0.95, 1.16, head)
	else:
		skin(3 if coarse else 6, 7 if coarse else 14, cloak, func(f: float, a: float) -> Vector3:
			var r := 0.125 - 0.10 * pow(f, 2.4)
			var open := 0.30 * clampf(sin(a), 0.0, 1.0) * (1.0 - f)     # drawn back from the face
			return head * Vector3(cos(a) * r, 0.02 + 0.29 * f + open * 0.55 * (1.0 - f), sin(a) * r * 1.14 * (1.0 - open) - 0.012),
			func(f: float, _a: float) -> float: return 0.8 + 0.3 * f)
	if c.roles.has("ice"):                                         # what fell on him and stayed
		skin(2 if coarse else 4, 7 if coarse else 16, "ice", func(f: float, a: float) -> Vector3:
			var r := lerpf(0.235, 0.09, f) * (1.0 + 0.06 * sin(a * 5.0 + fold))
			return Vector3(cos(a) * r, 0.515 + 0.165 * pow(f, 0.7) - 0.03 * maxf(sin(a * 3.0 + fold), 0.0) * (1.0 - f), sin(a) * r * 0.74 + float(lean.call(0.53 + 0.15 * f))),
			func(_f: float, a: float) -> float: return 0.95 + 0.1 * sin(a * 3.0))


## Somebody sewn into cloth, lying along z, the head to -z: what is under it shows, and the cords draw it in.
func _shroud(more: Dictionary) -> void:
	var role := String(more.get("role", "canvas"))
	const LIES: Array[Vector3] = [Vector3(0.0, 0.02, 0.02), Vector3(0.05, 0.095, 0.19), Vector3(0.12, 0.10, 0.20), Vector3(0.17, 0.07, 0.11), Vector3(0.24, 0.215, 0.17), Vector3(0.36, 0.23, 0.20),
		Vector3(0.48, 0.18, 0.15), Vector3(0.56, 0.19, 0.16), Vector3(0.72, 0.13, 0.12), Vector3(0.88, 0.09, 0.09), Vector3(0.95, 0.085, 0.20), Vector3(1.0, 0.03, 0.10)]
	const TIES: Array[float] = [0.17, 0.50, 0.80]
	var wave := rr(0.0, TAU)
	var wide := func(f: float) -> Vector2:
		var out := Vector2(LIES[LIES.size() - 1].y, LIES[LIES.size() - 1].z)
		for q in LIES.size() - 1:
			if f <= LIES[q + 1].x:
				var k := smoothstep(LIES[q].x, LIES[q + 1].x, f)
				out = Vector2(lerpf(LIES[q].y, LIES[q + 1].y, k), lerpf(LIES[q].z, LIES[q + 1].z, k))
				break
		for tie in TIES:
			out *= 1.0 - 0.17 * clampf(1.0 - absf(f - tie) * 30.0, 0.0, 1.0)
		return out
	skin(6 if coarse else 30, 7 if coarse else 18, role, func(f: float, a: float) -> Vector3:
		var w: Vector2 = wide.call(f)
		var pull := 1.0 + 0.05 * sin(a * 6.0 + f * 40.0 + wave)
		return Vector3(cos(a) * w.x * pull, maxf(sin(a), -0.05) * w.y * pull + 0.01, -0.88 + 1.76 * f),
		func(f: float, a: float) -> float: return 0.86 + 0.16 * sin(a * 6.0 + f * 40.0 + wave) + 0.10 * sin(a))
	if coarse:
		return
	for tie in TIES:
		var w: Vector2 = wide.call(tie)
		skin(1, 14, "rope", func(f: float, a: float) -> Vector3: return Vector3(cos(a) * (w.x + 0.012), maxf(sin(a), -0.05) * (w.y + 0.012) + 0.01, -0.88 + 1.76 * tie + (f - 0.5) * 0.03), func(_f: float, a: float) -> float: return 0.8 + 0.2 * sin(a * 9.0))


## A beacon's basket of iron straps on a post of oak, rusted open on one side: `high` to its rim, `lit` or cold.
func _cresset(more: Dictionary) -> void:
	var high := float(more.get("high", 2.4))
	var metal := _metal(more)
	var foot := high - 0.62
	pole(Vector3(0, -0.4, 0), Vector3(0, foot, 0), 0.085, 0.07, "timber", 1.0, 8)
	for q in 3:
		var a := TAU * float(q) / 3.0 + 0.4
		var f := Vector3(cos(a), 0, sin(a))
		pole(f * 0.62 + Vector3.DOWN * 0.1, f * 0.06 + Vector3.UP * foot * 0.55, 0.05, 0.045, "timber", 0.9)
	lathe(PackedVector2Array([Vector2(0.09, foot - 0.16), Vector2(0.10, foot), Vector2(0.0, foot)]), 10, metal)
	var straps := 5 if coarse else 10
	for q in straps:
		var a := TAU * float(q) / float(straps)
		var f := Vector3(cos(a), 0, sin(a))
		var bent := 0.16 if q == 0 and not coarse else 0.0          # the side it came open at
		pole(f * 0.06 + Vector3.UP * foot, f * (0.24 + bent * 0.4) + Vector3.UP * (foot + 0.28), 0.014, 0.014, metal, rr(0.8, 1.1), 4)
		if q != 0:
			pole(f * 0.24 + Vector3.UP * (foot + 0.28), f * 0.34 + Vector3.UP * (high + rr(0.0, 0.05)), 0.014, 0.010, metal, rr(0.8, 1.1), 4)
	for ring: Vector2 in ([Vector2(0.27, 0.30), Vector2(0.33, 0.54)] if not coarse else [Vector2(0.33, 0.54)]):
		var r := ring.x
		var y := foot + ring.y
		lathe(PackedVector2Array([Vector2(r, y - 0.02), Vector2(r + 0.012, y - 0.02), Vector2(r + 0.012, y + 0.02), Vector2(r, y + 0.02), Vector2(r, y - 0.02)]), 16, metal, 0.9)
	if not coarse:                                                 # what is left of the last fire
		for q in 7:
			var a := rr(0.0, TAU)
			var f := Vector3(cos(a), 0, sin(a))
			pole(f * rr(0.02, 0.14) + Vector3.UP * (foot + 0.04), f * -rr(0.02, 0.16) + Vector3.UP * (foot + rr(0.12, 0.3)), 0.03, 0.02, "char", 1.0, 5)


## A panel of split rods woven round stakes: along x, its foot at y 0. `drop`: how much lower its far end stands.
## How high a dry wall stands so far along it (0 to 1): broken down toward its far end.
static func _wall_top(more: Dictionary, u: float) -> float:
	return float(more.get("h", 1.0)) * pow(1.0 - 0.82 * u, 0.8) + 0.12


## A length of field wall laid without mortar: courses of stones of every length, no joint over a joint, each a little askew, and stones on edge along
## its top where it still has one.
func _dry_wall(more: Dictionary) -> void:
	var l := float(more.get("long", 2.6))
	if coarse:
		for q in 5:
			var up := _wall_top(more, (float(q) + 0.5) * 0.2)
			box(Vector3((float(q) - 2.0) * l * 0.2, up * 0.5 - 0.1, 0), Vector3(l * 0.2, up + 0.2, 0.34), "stone", 0.9)
		return
	var y := -0.14
	while y < _wall_top(more, 0.0):
		var h := rr(0.11, 0.19)
		var x := -l * 0.5 - rr(0.0, 0.16)
		while x < l * 0.5:
			var w := rr(0.16, 0.42)
			var u := clampf((x + w * 0.5) / l + 0.5, 0.0, 1.0)
			if y + h * 0.6 < _wall_top(more, u):
				var deep := 0.36 - 0.05 * y + rr(-0.03, 0.03)
				box(Vector3(x + w * 0.5, y + h * 0.5, rr(-0.015, 0.015)), Vector3(w - 0.012, h - 0.008, deep), "stone" if r01() < 0.8 else "rubble", rr(0.82, 1.12), Basis(Vector3.UP, rr(-0.05, 0.05)) * Basis(Vector3.BACK, rr(-0.03, 0.03)), rr(0.93, 1.0))
			x += w
		y += h
	var s := -l * 0.5
	while s < l * 0.5 and s < l * 0.05:                         # its coping, where it is whole
		var w2 := rr(0.08, 0.14)
		box(Vector3(s + w2 * 0.5, _wall_top(more, s / l + 0.5) + 0.12, 0), Vector3(w2 - 0.01, rr(0.2, 0.28), 0.34), "stone", rr(0.8, 1.1), Basis(Vector3.BACK, rr(0.1, 0.3)), 0.9)
		s += w2
	for q in 4:                                                  # what has come off it
		var r := rr(0.09, 0.17)
		box(Vector3(l * rr(0.2, 0.6), r * 0.3, rr(-0.5, 0.5)), Vector3(r * 1.7, r, r * 1.3), "stone", rr(0.85, 1.1), Basis(Vector3.UP, rr(0.0, 3.0)) * Basis(Vector3.RIGHT, rr(-0.3, 0.3)), 0.85)


func _hurdle(more: Dictionary) -> void:
	var w := float(more.get("w", 1.0))
	var h := float(more.get("h", 1.0))
	var drop := float(more.get("drop", 0.0))
	var role := String(more.get("role", "straw"))
	if coarse:
		box(Vector3(0, h * 0.5, 0), Vector3(w, h, 0.08), role, 0.8)
		return
	var stakes := maxi(roundi(w / 0.27), 2)
	var rows := maxi(int(h / 0.07), 3)
	var uv := _uv(role)
	var gone := int(more.get("gone", 0))                         # rods broken out of it
	for v in rows:
		var tone := rr(0.82, 1.12)
		var y := h * (float(v) + 0.5) / float(rows)
		var high := h / float(rows) * 0.47
		var ends := Vector2(-0.5, 0.5) * w + Vector2(-rr(0.0, 0.05), rr(0.0, 0.05))
		if v < gone:
			ends.y = lerpf(ends.x, ends.y, rr(0.3, 0.8))
		for q in stakes * 2:
			var x0 := -w * 0.5 + w * float(q) / float(stakes * 2)
			var x1 := x0 + w / float(stakes * 2)
			if q == 0:
				x0 = ends.x
			if q == stakes * 2 - 1 and v >= gone:
				x1 = ends.y
			if x1 > ends.y + 0.001:
				break
			var way := 0.021 if v % 2 == 0 else -0.021                # over one stake, under the next
			var z0 := way * (0.0 if q % 2 == 0 else (1.0 if (q / 2) % 2 == 0 else -1.0))
			var z1 := way * (0.0 if q % 2 == 1 else (1.0 if (q / 2) % 2 == 0 else -1.0))
			var d0 := Vector3(0, -drop * (x0 / w + 0.5), 0)
			var d1 := Vector3(0, -drop * (x1 / w + 0.5), 0)
			for s: float in [1.0, -1.0]:
				var a := Vector3(x0, y - high, z0 + s * 0.004) + d0
				var b := Vector3(x1, y - high, z1 + s * 0.004) + d1
				var a1 := Vector3(x0, y + high * 0.2, z0 + s * 0.015) + d0
				var b1 := Vector3(x1, y + high * 0.2, z1 + s * 0.015) + d1
				var a2 := Vector3(x0, y + high, z0 + s * 0.004) + d0
				var b2 := Vector3(x1, y + high, z1 + s * 0.004) + d1
				var core := (a + b2) * 0.5 - Vector3(0, 0, s * 0.08)
				tri(a, b, a1, core, shade(role, a, tone * 0.62), shade(role, b, tone * 0.62), shade(role, a1, tone), uv)
				tri(b, b1, a1, core, shade(role, b, tone * 0.62), shade(role, b1, tone), shade(role, a1, tone), uv)
				tri(a1, b1, a2, core, shade(role, a1, tone), shade(role, b1, tone), shade(role, a2, tone * 0.94), uv)
				tri(b1, b2, a2, core, shade(role, b1, tone), shade(role, b2, tone * 0.94), shade(role, a2, tone * 0.94), uv)
	for q in stakes:
		var x := -w * 0.5 + w * (float(q) + 0.5) / float(stakes)
		var low := -drop * (x / w + 0.5)
		pole(Vector3(x, low - 0.25, 0), Vector3(x + rr(-0.015, 0.015), low + h + rr(0.06, 0.20), rr(-0.01, 0.01)), 0.017, 0.012, "bark", 1.0, 5)


func _skull(more: Dictionary) -> void:
	var role := String(more.get("role", "bone"))
	lathe(PackedVector2Array([Vector2(0.0, 0.035), Vector2(0.055, 0.045), Vector2(0.074, 0.090), Vector2(0.066, 0.140), Vector2(0.036, 0.168), Vector2(0.0, 0.174)]), 10, role, 1.0, 1.22)
	box(Vector3(0, 0.028, 0.055), Vector3(0.078, 0.056, 0.058), role, 0.92, Basis.IDENTITY, 1.15)
	for e: float in [-1.0, 1.0]:
		box(Vector3(e * 0.030, 0.088, 0.083), Vector3(0.032, 0.030, 0.016), "dark", 0.7)
	box(Vector3(0, 0.060, 0.086), Vector3(0.014, 0.020, 0.010), "dark", 0.7)


## A man's bones as they came to lie, on his back, his head to -z.
func _bones(more: Dictionary) -> void:
	var role := String(more.get("role", "bone"))
	var had := t
	t = had * Transform3D(Basis(Vector3.UP, PI + rr(-0.7, 0.7)) * Basis(Vector3.RIGHT, -1.2), Vector3(rr(-0.05, 0.05), 0.08, -0.72))
	_skull(more)
	t = had
	for q in 7:                                                   # the spine, knuckle by knuckle
		box(Vector3(rr(-0.012, 0.012), 0.022, -0.52 + 0.095 * float(q)), Vector3(0.040, 0.036, 0.058), role, 0.95)
	for q in 5:
		var z := -0.46 + 0.078 * float(q)
		for e: float in [-1.0, 1.0]:
			if r01() < 0.18:
				continue
			var w := (0.125 + 0.022 * sin(float(q) * 0.8)) * e
			pole(Vector3(0.018 * e, 0.03, z), Vector3(w, 0.095, z + 0.03), 0.008, 0.009, role, 1.0, 4)
			pole(Vector3(w, 0.095, z + 0.03), Vector3(w * 0.72, rr(0.10, 0.15), z + 0.07), 0.009, 0.006, role, 1.0, 4)
	box(Vector3(0, 0.035, 0.17), Vector3(0.21, 0.05, 0.10), role, 0.92)
	for e: float in [-1.0, 1.0]:
		var knee := Vector3(e * rr(0.10, 0.20), 0.035, 0.58)
		_long_bone(Vector3(e * 0.085, 0.035, 0.20), knee, role)
		_long_bone(knee + Vector3(0, 0, 0.03), knee + Vector3(e * rr(-0.06, 0.10), -0.01, 0.40), role)
		var elbow := Vector3(e * rr(0.20, 0.32), 0.025, -0.20)
		_long_bone(Vector3(e * 0.15, 0.04, -0.46), elbow, role)
		_long_bone(elbow + Vector3(0, 0, 0.02), elbow + Vector3(e * rr(-0.18, 0.12), 0.0, 0.24), role)


func _long_bone(p: Vector3, q: Vector3, role: String) -> void:
	pole(p, q, 0.015, 0.013, role, 1.0, 5)
	for at: Vector3 in [p, q]:
		box(at, Vector3(0.042, 0.032, 0.036), role, 1.04)


## A grave's cross of two pales lashed together, leaning as the ground has settled; `helm`: his helm hung on it.
func _cross(more: Dictionary) -> void:
	var wood := String(more.get("wood", "deadwood"))
	var h := float(more.get("h", 0.95))
	pole(Vector3(0, -0.3, 0), Vector3(0, h, 0), 0.036, 0.028, wood)
	pole(Vector3(-0.26, h * 0.72, 0.03), Vector3(0.26, h * 0.74 + rr(-0.05, 0.05), 0.03), 0.025, 0.022, wood)
	for q in 3:
		box(Vector3(0, h * 0.70 + 0.022 * float(q), 0.012), Vector3(0.082, 0.014, 0.078), "hide", 0.9, Basis(Vector3.BACK, 0.35 * (-1.0 if q % 2 == 0 else 1.0)))
	if bool(more.get("helm", false)):      # theme-lint: ok (a form of PoiFine)
		var had := t
		t = had * Transform3D(Basis(Vector3.BACK, rr(-0.25, 0.25)), Vector3(0, h - 0.12, 0))
		_helm(more)
		t = had


## A digger's spade, its iron shoe in the ground at the origin.
func _spade(more: Dictionary) -> void:
	pole(Vector3(0, 0.16, 0), Vector3(0, 1.02, 0), 0.017, 0.016, "timber")
	pole(Vector3(-0.07, 1.02, 0), Vector3(0.07, 1.02, 0), 0.015, 0.015, "timber")
	box(Vector3(0, 0.14, 0), Vector3(0.17, 0.20, 0.022), "plank")
	box(Vector3(0, -0.02, 0), Vector3(0.18, 0.14, 0.016), _metal(more), 0.95, Basis.IDENTITY, 1.03)
