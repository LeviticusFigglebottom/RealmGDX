extends RefCounted
## The body of rock on steep ground. Where the land falls more steeply than 45 degrees over more than two metres it is no smooth
## sheet but stands in beds: along the line on which the ground passes a bed's height lies block beside block, each with a level top and
## a broken front that reaches down to the bed below, so that the face climbs in steps of its own stone. Beds are of uneven thickness, they
## dip, some jut and some lie back, and here and there blocks have gone and the bare face shows. What has fallen lies in the grass at the
## foot. Under that slope there is none, but for a few outcrops.
##
## It reads the ground and changes none of it. Everything is one mesh a block of the country in the ground's own material, so that body
## and skin are one stone; the beds are walked on and run into as they are drawn, a fallen stone higher than a knee has a convex shape.
## A place, a road, a way through and the water's edge stay clear. No state and no nodes: any worker may call `build`.

const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const VLB := preload("res://scenes/valley/valley_landscape_builder.gd")

const NODE := 0.5                      # metres between the heights
const STEEP := 1.0                     # rise over run where rock begins
const FALL_M := 2.0                    # ... and the least height it falls
const BED_M := 0.9                     # an outcrop's height goes by such beds
const STEP_M := 1.0                    # one try for what has fallen, and for an outcrop, in every such square
const NET := 4                         # nodes: the beds are laid square by square of two metres, a block ending where the next begins
const LAYER_M := 0.72                  # a bed's thickness in the mean ...
const LAYER_VARY := 0.80               # ... and how far its top wanders, in metres
const THIN_M := 0.30                   # a thinner one goes with the bed above
const DIP := Vector2(0.085, -0.05)     # the beds lean: rise a metre along x and z
const PATCH_M := 13.0                  # beds run on for so far, then a fault shifts them
const OUT_M := 0.62                    # a block's upper edge stands so far before the face at the most, square to it
const LEAN := 0.09                     # a block's sides lean back: what stands plumb the ground's shader draws as a wall of voxels
const ROOT_M := 0.45                   # so deep in the hill is a block's back
const FACE_TILE_M := 16.0              # what is walked on comes in squares of this size
const FOOT_M := 3.2                    # fallen stones lie so far from the foot
const SUNK_M := 0.03                   # so deep at least lies every corner of a fallen stone's foot, so high at least stands its top
const BED_MET_M := 0.10                # the face passes the bed's height this closely, or there is no ledge
const LEDGE_OUT_M := 0.12              # a ledge that shows less is none
const FIRM_M := 0.45                   # higher than this it holds a man
const ROAD_M := 2.5
const WATER_M := 0.7                   # above the water
static var on := true                  # false: the ground stays a bare skin (measurements, pictures side by side)
const ROCK := 12                       # F.Mat.ROCK


class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var faces := {}                       # Vector2i square of FACE_TILE_M -> PackedVector3Array, the beds' triangles


## The rock of the square `rect`. `col`: its heights by the half metre, `side` nodes a side (RegionPager._collision_heights).
## `fld` may be null (then only `keep` and `clear` bar it). `keep` rectangles, `clear` circles (x, z, radius): what stays free. Gives {} or {arrays, shapes: [[size, transform, corners]] of
## the loose stones, faces: [triangles] of the beds, ledges (their blocks), stones, outcrops}; the arrays are world metres in the ground's vertex form.
static func build(fld: F, rect: Rect2, col: PackedFloat32Array, side: int, keep: Array, clear: Array, seed_v: int) -> Dictionary:
	var o := rect.position
	var buf := Buf.new()
	var shapes: Array = []
	var got := [0, 0, 0]
	_beds(fld, rect, col, side, keep, clear, seed_v, buf, got)
	const TILE := 8                                       # nodes: the level country is passed over in squares of 4 m
	for tj in range(0, side - 1, TILE):
		for ti in range(0, side - 1, TILE):
			if not _steep_tile(col, side, ti, tj, TILE):
				continue
			for b in int(TILE * NODE / STEP_M):
				for a in int(TILE * NODE / STEP_M):
					var kx := int(roundf(o.x)) + int(ti * NODE) + a
					var kz := int(roundf(o.y)) + int(tj * NODE) + b
					var x := float(kx) + _h(kx, kz, seed_v + 1) * STEP_M
					var z := float(kz) + _h(kx, kz, seed_v + 2) * STEP_M
					_try(fld, rect, col, side, keep, clear, seed_v, Vector2(x, z), kx, kz, buf, shapes, got)
	if buf.v.is_empty():
		return {}
	return {"arrays": _arrays(buf), "shapes": shapes, "faces": buf.faces.values(), "ledges": got[0], "stones": got[1], "outcrops": got[2]}


static func _h(a: int, b: int, s: int) -> float:
	return NatureDesign.h2(a, b, s + 7700)


static func _steep_tile(col: PackedFloat32Array, side: int, ti: int, tj: int, n: int) -> bool:
	var lo := INF
	var hi := -INF
	for j in range(tj, tj + n + 1, 2):
		for i in range(ti, ti + n + 1, 2):
			var h := col[mini(j, side - 1) * side + mini(i, side - 1)]
			lo = minf(lo, h)
			hi = maxf(hi, h)
	return hi - lo > FALL_M * 0.6


## The ground at a point of the square, straight between its nodes. Off the square: NAN.
static func ground(rect: Rect2, col: PackedFloat32Array, side: int, x: float, z: float) -> float:
	var u := (x - rect.position.x) / NODE
	var w := (z - rect.position.y) / NODE
	if u < 0.0 or w < 0.0 or u > float(side - 1) or w > float(side - 1):
		return NAN
	var i := mini(int(u), side - 2)
	var j := mini(int(w), side - 2)
	var k := j * side + i
	return lerpf(lerpf(col[k], col[k + 1], u - i), lerpf(col[k + side], col[k + side + 1], u - i), w - j)


## [the way down, rise over run there] over a metre and a half; the slope 0 at the square's rim.
static func fall_at(rect: Rect2, col: PackedFloat32Array, side: int, p: Vector2) -> Array:
	const R := 0.75
	var e := ground(rect, col, side, p.x + R, p.y)
	var w := ground(rect, col, side, p.x - R, p.y)
	var s := ground(rect, col, side, p.x, p.y + R)
	var n := ground(rect, col, side, p.x, p.y - R)
	if is_nan(e) or is_nan(w) or is_nan(s) or is_nan(n):
		return [Vector2.RIGHT, 0.0]
	var g := Vector2(w - e, n - s) / (2.0 * R)
	var l := g.length()
	return [g / l if l > 0.001 else Vector2.RIGHT, l]


## Whether the ground falls FALL_M and more in one steep run through `p`: [height of the run, its foot on the way down].
static func run_at(rect: Rect2, col: PackedFloat32Array, side: int, p: Vector2, down: Vector2) -> Array:
	var top := ground(rect, col, side, p.x, p.y)
	var bot := top
	var foot := p
	for way: float in [1.0, -1.0]:
		var last := ground(rect, col, side, p.x, p.y)
		for k in range(1, 25):
			var q := p + down * way * float(k) * 0.5
			var h := ground(rect, col, side, q.x, q.y)
			if is_nan(h):                                 # the square ends and the face goes on: as much again is taken for granted
				if way > 0.0:
					bot -= FALL_M * 0.5
				else:
					top += FALL_M * 0.5
				break
			if (last - h) * way < STEEP * 0.7 * 0.5:
				break
			last = h
			if way > 0.0:
				bot = h
				foot = q
			else:
				top = h
	return [top - bot, foot]


static func _try(fld: F, rect: Rect2, col: PackedFloat32Array, side: int, keep: Array, clear: Array, seed_v: int, p: Vector2, kx: int, kz: int, buf: Buf, shapes: Array, got: Array) -> void:
	var f := fall_at(rect, col, side, p)
	var slope: float = f[1]
	if slope < 0.55:
		return
	var u := _h(kx, kz, seed_v + 3)
	# Rock breaks in places and lies sheer in others: some metres of steps, then some metres of plain face.
	var broken := smoothstep(0.28, 0.62, VLB._vnoise(p.x * 0.16 + 3.0, p.y * 0.16 - 8.0, seed_v + 7711))
	var down: Vector2 = f[0]
	if slope < STEEP:
		# A few outcrops where the ground is nearly as steep: one small knot of stone in some thirty metres of slope.
		if u > 0.10 or VLB._vnoise(p.x * 0.09 - 4.0, p.y * 0.09 + 6.0, seed_v + 7712) < 0.80 or not _clear(fld, p, keep, clear, 1.0):
			return
		got[2] += int(_ledge(rect, col, side, p, down, slope, kx, kz, seed_v, buf, shapes))
		return
	if u < 1.0 - 0.10 * broken:
		return
	var run := run_at(rect, col, side, p, down)
	if float(run[0]) < FALL_M or not _clear(fld, p, keep, clear, 1.0):
		return
	# What broke off lies at the foot: a few stones to a try, small ones most, and fewer the further out.
	var foot: Vector2 = run[1]
	var out := Vector2(-down.y, down.x)
	for k in 1 + int(_h(kx, kz, seed_v + 4) * 4.0):
		var far := _h(kx + k * 31, kz, seed_v + 5)
		var at := foot + down * (0.25 + far * far * FOOT_M) + out * (_h(kx, kz + k * 37, seed_v + 6) - 0.5) * 3.0
		var big := _h(kx + k * 17, kz - k * 11, seed_v + 7)
		var size := lerpf(0.16, 0.42, big) if big < 0.86 else lerpf(0.5, 0.95, (big - 0.86) / 0.14)
		var fq := fall_at(rect, col, side, at)
		var y := ground(rect, col, side, at.x, at.y)
		if is_nan(y) or float(fq[1]) > 0.7 or not _clear(fld, at, keep, clear, size):
			continue
		var lie := Basis(Vector3.UP, _h(kx - k * 5, kz, seed_v + 8) * TAU)
		var tip := Vector3(_h(kx, kz + k, seed_v + 9) - 0.5, 0.0, _h(kx + k, kz, seed_v + 10) - 0.5) * 0.5
		lie = Basis.from_euler(tip) * lie
		var high := size * lerpf(0.5, 0.8, _h(kx + k, kz + 3, seed_v + 11))
		var half := Vector3(size * lerpf(0.42, 0.62, _h(kx + k, kz + 5, seed_v + 12)), high * 0.5, size * 0.5)
		# A third of it is in the ground: a stone that has lain there has sunk, and none stands on a corner over the grass (_seat).
		var xf := Transform3D(lie, Vector3(at.x, y + high * 0.14, at.y))
		var own := _cut(half, 0.72, kx * 7 + k, kz, seed_v)
		xf.origin.y -= maxf(_highest_foot(rect, col, side, own, xf) + SUNK_M, 0.0)
		if _stands_out(rect, col, side, own, xf) < SUNK_M:
			continue
		_stone(buf, shapes, xf, half, own, false)
		got[1] += 1


## The top of bed `k`, before dip and fault.
static func bed_y(k: int, seed_v: int) -> float:
	return LAYER_M * float(k) + (_h(k, 17, seed_v + 50) - 0.5) * LAYER_VARY


## The beds of the whole square. Each square of the net asks where its rim passes a bed's height, on the ground's own nodes: the same two points
## its neighbours find, so the beds run on through them and over the border to the next block of the country.
static func _beds(fld: F, rect: Rect2, col: PackedFloat32Array, side: int, keep: Array, clear: Array, seed_v: int, buf: Buf, got: Array) -> void:
	const C := NET * NODE
	for tj in range(0, side - NET, NET):
		for ti in range(0, side - NET, NET):
			var k0 := tj * side + ti
			var h0 := col[k0]
			var h1 := col[k0 + NET]
			var h2 := col[k0 + NET * side + NET]
			var h3 := col[k0 + NET * side]
			var lo := minf(minf(h0, h1), minf(h2, h3))
			var hi := maxf(maxf(h0, h1), maxf(h2, h3))
			if hi - lo < 0.9:
				continue
			var g := Vector2(h0 + h3 - h1 - h2, h0 + h1 - h2 - h3) / (2.0 * C)
			var slope := g.length()
			if slope < STEEP:
				continue
			var down := g / slope
			var at := rect.position + Vector2(float(ti), float(tj)) * NODE
			var mid := at + Vector2(C, C) * 0.5
			if float(run_at(rect, col, side, mid, down)[0]) < FALL_M or not _clear(fld, mid, keep, clear, 1.4):
				continue
			var cx := int(roundf(at.x / C))
			var cz := int(roundf(at.y / C))
			var often := smoothstep(STEEP - 0.05, STEEP + 0.25, slope) * (0.45 + 0.9 * smoothstep(0.2, 0.5, VLB._vnoise(mid.x * 0.13 + 3.0, mid.y * 0.13 - 8.0, seed_v + 7711)))
			var px := int(floorf((mid.x + 4.0 * VLB._vnoise(mid.y * 0.1, 1.0, seed_v)) / PATCH_M))
			var pz := int(floorf((mid.y + 4.0 * VLB._vnoise(mid.x * 0.1, 2.0, seed_v)) / PATCH_M))
			var fault := (_h(px, pz, seed_v + 51) - 0.5) * 0.6
			var lean := fault + mid.dot(DIP)
			for k in range(int(floorf((lo - lean) / LAYER_M)) - 2, int(ceilf((hi - lean) / LAYER_M)) + 3):
				if _h(cx * 7 + k, cz * 5 - k, seed_v + 52) > often:
					continue
				var y := bed_y(k, seed_v) + fault
				var y0 := bed_y(k - 1, seed_v) + fault
				if y - y0 < THIN_M:
					continue
				if y - y0 < 1.0 and _h((cx >> 1) + k * 3, cz >> 1, seed_v + 56) < 0.33:      # two beds that have not parted
					y0 = bed_y(k - 2, seed_v) + fault
				_course(rect, col, side, ti, tj, down, slope, y, y0, k, cx, cz, seed_v, buf, got)


## Where the rim of a net's square passes the height `y` (the dip taken off), going round it: no or two points, else there is none.
static func _passes(rect: Rect2, col: PackedFloat32Array, side: int, ti: int, tj: int, y: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for e in 4:
		var i0 := ti + (NET if e == 1 else 0)
		var j0 := tj + (NET if e == 2 else 0)
		var di := 1 if e == 0 or e == 2 else 0
		var dj := 1 - di
		var last := 0.0
		for s in NET + 1:
			var i := i0 + di * s
			var j := j0 + dj * s
			var p := rect.position + Vector2(float(i), float(j)) * NODE
			var h := col[j * side + i] - p.dot(DIP) - y
			if s > 0 and (last < 0.0) != (h < 0.0):
				out.append(p - Vector2(float(di), float(dj)) * NODE * (h / (h - last)))
				break
			last = h
	return out if out.size() == 2 else PackedVector2Array()


## The blocks of one bed in one square of the net: its top at `y`, the bed below it at `y0`.
static func _course(rect: Rect2, col: PackedFloat32Array, side: int, ti: int, tj: int, down: Vector2, slope: float, y: float, y0: float, k: int, cx: int, cz: int, seed_v: int, buf: Buf, got: Array) -> void:
	var ends := _passes(rect, col, side, ti, tj, y)
	if ends.is_empty():
		return
	var a := ends[0]
	var b := ends[1]
	var long := a.distance_to(b)
	if long < 0.3:
		return
	var al := (b - a) / long
	var out := Vector2(-al.y, al.x)
	if out.dot(down) < 0.0:
		a = b
		al = -al
		out = -out
	var parts := 1 if long < 1.2 or _h(cx - k, cz + k * 3, seed_v + 53) < 0.45 else 2
	var cut := lerpf(0.35, 0.65, _h(cx + k, cz, seed_v + 54)) * long
	var juts := 0.55 + 0.6 * _h(k, 3, seed_v + 55)
	for part in parts:
		var kx := cx * 31 + k * 7 + part
		var kz := cz * 17 + k
		var s0 := (cut if part == 1 else 0.0) - 0.10 * _h(kx, kz, seed_v + 61)
		var s1 := (cut if part == 0 and parts == 2 else long) + 0.10 * _h(kx, kz, seed_v + 62)
		var m := a + al * (s0 + s1) * 0.5
		var hm := ground(rect, col, side, m.x, m.y) - m.dot(DIP)
		var high := y - y0
		var chipped := _h(kx, kz, seed_v + 63)
		var top := y - (0.16 * _h(kx, kz, seed_v + 64) if chipped > 0.7 else 0.0)
		var reach := clampf(high / slope, 0.12, 0.8) * juts * lerpf(0.75, 1.25, _h(kx, kz, seed_v + 65)) + (hm - y) / slope
		if is_nan(reach) or reach < 0.08:
			continue
		reach = minf(reach, OUT_M * sqrt(1.0 + slope * slope) / slope)
		got[0] += int(_bed_block(rect, col, side, buf, m, al, out, (s1 - s0) * 0.5, reach, top, y0, kx, kz, seed_v))


## One block: its back in the hill, its front broken in three faces, their upper edges worn. Down to the bed below and a hand into it.
static func _bed_block(rect: Rect2, col: PackedFloat32Array, side: int, buf: Buf, m: Vector2, al: Vector2, out: Vector2, half: float, reach: float, top: float, y0: float, kx: int, kz: int, seed_v: int) -> bool:
	var skew := (_h(kx, kz, seed_v + 66) - 0.5) * 0.3 * reach
	var u: Array[float] = [-1.0, -lerpf(0.1, 0.7, _h(kx, kz, seed_v + 69)), lerpf(0.1, 0.6, _h(kx, kz, seed_v + 68)), 1.0, 1.0, -1.0]
	var v: Array[float] = [reach * 0.9 + skew - 0.12 * _h(kx, kz, seed_v + 71), reach + 0.05 - 0.1 * _h(kx, kz, seed_v + 70), reach + 0.06,
		reach * 0.9 - skew - 0.12 * _h(kx, kz, seed_v + 67), -ROOT_M, -ROOT_M]
	const N := 6
	var pts := PackedVector3Array()
	pts.resize(N * 3)
	var high := top - y0
	var tilt := (_h(kx, kz, seed_v + 72) - 0.5) * 0.14 * minf(half, 1.0)      # it has settled to one side
	var shows := -INF
	var mid := Vector3(m.x, m.dot(DIP) + top - high * 0.5, m.y)
	for i in N:
		var front := i < 4
		var c := _h(kx + i * 13, kz, seed_v + 75)
		var p0 := m + al * u[i] * (half + LEAN * high) + out * (v[i] + (LEAN * high if front else 0.0))
		var p1 := m + al * u[i] * half * (1.0 - 0.02 * c) + out * v[i]
		var p2 := m + al * u[i] * half * (1.0 - 0.05 * c) + out * (v[i] - (minf(lerpf(0.03, 0.14, c), reach * 0.5) if front else 0.0))
		pts[i] = Vector3(p0.x, p0.dot(DIP) + y0 - 0.12, p0.y)
		pts[N + i] = Vector3(p1.x, p1.dot(DIP) + top + tilt * u[i] - high * (lerpf(0.10, 0.38, c * c) if front else 0.02), p1.y)
		pts[N * 2 + i] = Vector3(p2.x, p2.dot(DIP) + top + tilt * u[i] - (0.05 * c if front else -0.02), p2.y)
		var h := ground(rect, col, side, p2.x, p2.y)
		if not is_nan(h):
			shows = maxf(shows, pts[N * 2 + i].y - h)
	if shows < 0.08:                      # the ground swells over it
		return false
	var from := buf.v.size()
	for r in 2:
		for i in N:
			if i == 4:                    # its back is in the hill
				continue
			var i1 := posmod(i + 1, N)
			_tri(buf, pts[r * N + i], pts[(r + 1) * N + i], pts[(r + 1) * N + i1], mid)
			_tri(buf, pts[r * N + i], pts[(r + 1) * N + i1], pts[r * N + i1], mid)
	for i in range(1, N - 1):
		_tri(buf, pts[N * 2], pts[N * 2 + i], pts[N * 2 + i + 1], mid)
	var sq := Vector2i(int(floorf(m.x / FACE_TILE_M)), int(floorf(m.y / FACE_TILE_M)))
	var had: PackedVector3Array = buf.faces.get(sq, PackedVector3Array())
	buf.faces.erase(sq)                   # else every block would copy the square's whole list
	had.append_array(buf.v.slice(from))
	buf.faces[sq] = had
	return true


## An outcrop, a bed that stands out of the slope at `p`: its top lies level at the bed's height, its root is in the hill, its broken front 20 to 60 cm
## before the face and never clear of it below.
static func _ledge(rect: Rect2, col: PackedFloat32Array, side: int, p: Vector2, down: Vector2, slope: float, kx: int, kz: int, seed_v: int, buf: Buf, shapes: Array) -> bool:
	var y := ground(rect, col, side, p.x, p.y)
	var bed := (roundf(y / BED_M) + (VLB._vnoise(p.x * 0.05, p.y * 0.05, seed_v + 7713) - 0.5) * 0.9) * BED_M
	# Along the way down to where the face passes that bed's height.
	var at := p
	for k in 6:
		var h := ground(rect, col, side, at.x, at.y)
		if is_nan(h):
			return false
		var gap := h - bed
		if absf(gap) < 0.06:
			break
		at += down * clampf(gap / maxf(slope, 0.6), -0.5, 0.5)
	# The face may end before it comes to that bed, at its foot or its brow: a ledge laid there all the same lay under the turf.
	if at.distance_to(p) > 1.6 or not absf(ground(rect, col, side, at.x, at.y) - bed) < BED_MET_M:
		return false
	var wide := lerpf(0.9, 2.6, pow(_h(kx, kz, seed_v + 13), 1.4))
	var high := lerpf(0.42, BED_M, _h(kx, kz, seed_v + 14))
	var stands := lerpf(0.20, 0.60, _h(kx, kz, seed_v + 15))      # out of the face, square to it
	var reach := minf(stands * sqrt(1.0 + slope * slope) / maxf(slope, 0.3), 0.75)      # ... and on the level
	reach = minf(reach, high * 1.1 / maxf(slope, 0.3))      # its broken front reaches down to the face: no drawer pulled out of the hill
	var deep := reach + maxf(0.55, high / maxf(slope, 0.5))
	var mid := at + down * (reach - deep * 0.5)
	var across := Vector3(-down.y, 0.0, down.x)
	var turn := (_h(kx, kz, seed_v + 16) - 0.5) * 0.4
	var lie := Basis(across, Vector3.UP, across.cross(Vector3.UP)).rotated(Vector3.UP, turn)
	lie = lie * Basis.from_euler(Vector3((_h(kx, kz, seed_v + 17) - 0.5) * 0.12, 0.0, (_h(kx, kz, seed_v + 18) - 0.5) * 0.12))
	# The ledge follows the hill: where the ground at one of its ends stands clear of its foot, it would hang in the air like a drawer.
	for s: float in [-1.0, 1.0]:
		var e := at + Vector2(across.x, across.z) * s * wide * 0.5
		var h := ground(rect, col, side, e.x, e.y)
		if is_nan(h) or h < bed - high * 0.9:
			wide *= 0.55
	var half := Vector3(wide * 0.5, high * 0.5, deep * 0.5)
	var xf := Transform3D(lie, Vector3(mid.x, bed - high * 0.5, mid.y))
	var own := _cut(half, 0.9, kx, kz, seed_v + 40)
	if _stands_out(rect, col, side, own, xf) < LEDGE_OUT_M:
		return false
	_stone(buf, shapes, xf, half, own, true)
	return true


## How far the highest corner of a stone's foot stands over the ground under it (below nought: all are in the ground).
static func _highest_foot(rect: Rect2, col: PackedFloat32Array, side: int, own: PackedVector3Array, xf: Transform3D) -> float:
	var most := -INF
	for k in int(float(own.size()) / 3.0):
		var p := xf * own[k]
		var h := ground(rect, col, side, p.x, p.z)
		if not is_nan(h):
			most = maxf(most, p.y - h)
	return most


## How far the stone stands over the ground where it stands out the most.
static func _stands_out(rect: Rect2, col: PackedFloat32Array, side: int, own: PackedVector3Array, xf: Transform3D) -> float:
	var most := -INF
	for q: Vector3 in own:
		var p := xf * q
		var h := ground(rect, col, side, p.x, p.z)
		if not is_nan(h):
			most = maxf(most, p.y - h)
	return most


## Whether nothing that people have made, no way and no water is within `r` of `p`.
static func _clear(fld: F, p: Vector2, keep: Array, clear: Array, r: float) -> bool:
	for rc: Rect2 in keep:
		if rc.grow(r).has_point(p):
			return false
	for c: Vector3 in clear:
		if Vector2(c.x, c.y).distance_to(p) < c.z + r:
			return false
	if fld == null:
		return true
	if fld.road_edge_at(p.x, p.y) < ROAD_M + r:
		return false
	var ci := int(floor((p.x - fld.x0) * F.INV_CELL))
	var cj := int(floor((p.y - fld.z0) * F.INV_CELL))
	var m := fld.cell_m(ci, cj) >> 2
	if m != ROCK and not m in F.BENDS or m == F.Mat.GRAVEL:
		return false
	var page := fld as RegionPageField
	return page == null or page.water_at(p.x, p.y) < fld.surface_at(p.x, p.y) - WATER_M


## The corners of a broken stone, foot, waist and top one after another: five to seven sides, a waist, a shoulder knocked off and a top
## that lies askew; `trim` is how much of the breadth is left on top.
static func _cut(half: Vector3, trim: float, kx: int, kz: int, seed_v: int) -> PackedVector3Array:
	var n := 5 + int(_h(kx, kz, seed_v + 20) * 2.99)
	var low := PackedVector3Array()
	var waist := PackedVector3Array()
	var top := PackedVector3Array()
	var bent := Vector2(_h(kx, kz, seed_v + 21) - 0.5, _h(kx, kz, seed_v + 22) - 0.5) * 0.35
	for k in n:
		var a := TAU * (float(k) + 0.5 + (_h(kx + k * 13, kz, seed_v + 23) - 0.5) * 0.7) / float(n)
		# Between a circle and a square: what breaks along beds and joints has corners.
		var c := Vector2(cos(a), sin(a))
		c *= lerpf(1.0, 1.0 / maxf(absf(c.x), absf(c.y)), 0.75) * lerpf(0.84, 1.0, _h(kx, kz + k * 13, seed_v + 24))
		var chip := _h(kx + k * 7, kz + k * 3, seed_v + 25)
		var foot := lerpf(0.80, 1.0, chip)
		low.append(Vector3(c.x * foot, -1.0, c.y * foot))
		waist.append(Vector3(c.x, lerpf(0.30, 0.86, chip), c.y))
		var t := trim * lerpf(0.86, 1.0, chip)
		top.append(Vector3(c.x * t, 1.0 + (c.x * bent.x + c.y * bent.y) * 0.5, c.y * t))
	var own := PackedVector3Array()
	for q: Vector3 in low + waist + top:
		own.append(q * half)
	return own


## Draws the stone of the corners `own`. `under`: with its underside, for what stands out over the air.
static func _stone(buf: Buf, shapes: Array, xf: Transform3D, half: Vector3, own: PackedVector3Array, under: bool) -> void:
	var n := int(float(own.size()) / 3.0)
	var pts := PackedVector3Array()
	for q: Vector3 in own:
		pts.append(xf * q)
	for r in 2:
		for k in n:
			var k1 := (k + 1) % n
			_tri(buf, pts[r * n + k], pts[(r + 1) * n + k], pts[(r + 1) * n + k1], xf.origin)
			_tri(buf, pts[r * n + k], pts[(r + 1) * n + k1], pts[r * n + k1], xf.origin)
	for k in range(1, n - 1):
		_tri(buf, pts[2 * n], pts[2 * n + k], pts[2 * n + k + 1], xf.origin)
		if under:
			_tri(buf, pts[0], pts[k], pts[k + 1], xf.origin)
	if half.y * 2.0 >= FIRM_M:
		var corners := PackedVector3Array()
		for q: Vector3 in own:
			corners.append(q / (half * 2.0))
		shapes.append([half * 2.0, xf, corners])


## One flat face, its front away from `mid`.
static func _tri(buf: Buf, a: Vector3, b: Vector3, c: Vector3, mid: Vector3) -> void:
	var nr := (c - a).cross(b - a)
	if nr.length_squared() < 1e-10:
		return
	nr = nr.normalized()
	var turn := nr.dot((a + b + c) / 3.0 - mid) < 0.0
	if turn:
		nr = -nr
	buf.v.append(a)
	buf.v.append(c if turn else b)
	buf.v.append(b if turn else c)
	for k in 3:
		buf.n.append(nr)


static func _arrays(buf: Buf) -> Array:
	M.ensure_tables()
	const MS := ROCK * 4 + 2
	var n := buf.v.size()
	var ix := PackedInt32Array()
	ix.resize(n)
	for k in n:
		ix[k] = k
	var c := PackedColorArray()
	c.resize(n)
	c.fill(M.top_color(MS))
	var uv := PackedVector2Array()
	uv.resize(n)
	uv.fill(Vector2(float(MS), float(M._kind[ROCK])))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = buf.v
	arr[Mesh.ARRAY_NORMAL] = buf.n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	return arr
