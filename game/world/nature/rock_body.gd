extends RefCounted
## The body of rock on steep ground. A bank of a few metres stands in low beds, block beside block, that sink into the turf toward their
## ends. A crag or a mountain's side is built from great to small: it stands in a few thick beds: each ends in one wall that runs along the hill, rises out of the ground, stands highest where the face
## is steep and sinks into it again. The wall jumps forward and back where joints part it into buttresses; a soft bed under its brow is
## weathered out and casts a shadow along the whole of it. The higher the face the thicker its beds. Between the walls lies the hill's own
## ground. What has fallen lies at the foot. Under that slope there is none, but for a few outcrops.
##
## It reads the ground and changes none of it. Everything is one mesh a block of the country in the ground's own material, so that body
## and skin are one stone; the walls and their tops are walked on and run into as they are drawn, a fallen stone higher than a knee has a convex shape.
## A place, a road, a way through and the water's edge stay clear. No state and no nodes: any worker may call `build`.

const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const VLB := preload("res://scenes/valley/valley_landscape_builder.gd")

const NODE := 0.5                      # metres between the heights
const STEEP := 1.0                     # rise over run where rock begins
const FALL_M := 2.0                    # ... and the least height it falls
const BED_M := 0.9                     # an outcrop's height goes by such beds
const STEP_M := 1.0                    # one try for what has fallen, and for an outcrop, in every such square
const LAY_M := 2.0                     # the land's lie is read on this lattice (`lay`), laid over the world ...
const FALL_R := 2                      # ... the fall is taken over so many nodes either way ...
const LAY_OUT := 11                    # ... so many nodes beyond the square: a joint's column near the border has its middle, and that one's fall, out there
const FACE_M: Array[float] = [7.6, 9.8]       # a crag, a mountain's side: the land's fall within four metres either way ...
const RISE_M: Array[float] = [6.0, 14.0, 2.6]      # ... how far one thick bed lies over the next ...
const WALL_M: Array[float] = [4.0, 10.0, 3.0]      # ... how high its wall stands out of the hill at the most ...
const MASS_M: Array[float] = [5.0, 9.0, 3.0]       # ... and how far one joint is from the next
const BROKEN_M := 26.0                 # the third measure: on a sheer face one broken place in every such square, ledges a man can stand on and niches
const BANK_M := 8.4                    # what falls further is no bank
const NET := 4                         # nodes: a bank's beds are laid square by square of two metres, every other bed half a square on
const SEAM := 128                      # nodes: 64 m, the country's blocks are twice that
const LAYER_M := 0.95                  # its beds' thickness in the mean ...
const LAYER_VARY := 1.0                # ... and how far their tops wander, in metres
const THIN_M := 0.35                   # a thinner one goes with the bed above
const PATCH_M := 13.0                  # beds run on for so far, then a fault shifts them
const OUT_M := 0.60                    # a block's upper edge stands so far before the face at the most, square to it
const ROOT_M := 0.45                   # so deep in the hill is a block's back
const DIP := Vector2(0.125, -0.07)     # the beds lean: rise a metre along x and z; over 0.12 in all, or the ground's shader keeps turf off their tops
const LEAN := 0.10                     # a wall leans back: what stands plumb the ground's shader draws as a wall of voxels
const BACK_M := 0.6                    # a bed's top goes on into the hill until it lies so deep
const FOOT_IN := 3.0                   # so far into the ground a wall goes on
const FACE_TILE_M := 16.0              # what is walked on comes in squares of this size
const FOOT_M := 3.2                    # fallen stones lie so far from the foot
const SUNK_M := 0.03                   # so deep at least lies every corner of a fallen stone's foot, so high at least stands its top
const BED_MET_M := 0.10                # the face passes the bed's height this closely, or there is no ledge
const LEDGE_OUT_M := 0.12              # a ledge that shows less is none
const FIRM_M := 0.45                   # higher than this it holds a man
const ROAD_M := 2.5
const WATER_M := 0.7                   # above the water
static var on := true                  # false: the ground stays a bare skin (measurements, pictures side by side)
static var marks_thin := true          # false: the test plants the fault
const ROCK := 12                       # F.Mat.ROCK


const BEHIND_M := 3.0                  # so far behind a bed's front the hill stands over its top
const DEEP_M := 1.5                    # deeper under the ground no block goes
const BODY_KIND := 0.06                # added to its faces' kind: the ground's shader knows real rock by it, with edges of its own
const BARE_KIND := 0.067               # ... and by this one a strip of rock too narrow to hold snow
const SNOW_M := 0.3                    # a wall's top that goes less deep than this before the hill comes out of it is such a strip
const COVER_M := 0.35                  # rock that stands higher over the ground than this bars the way


class Buf:
	var spots := PackedVector3Array()      # (x, z, radius) of every stone that lies loose
	var cover := PackedByteArray()         # by the square metre: 1 where rock stands over the ground (who walks without a body asks it)
	var wide := 0                          # its cells a side
	var origin := Vector2.ZERO
	var fallen: Array = []                 # [place, breadth, hash, hash]: what has broken off a wall
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var sound := false                     # its soft beds are not weathered out (`build`)
	var thin := PackedInt32Array()         # [from, to) of `v`, pair by pair: narrow strips, on which no snow lies
	var faces := {}                       # Vector2i square of FACE_TILE_M -> PackedVector3Array, the walls' triangles


## The rock of the square `rect`. `col`: its heights by the half metre, `side` nodes a side (RegionPager._collision_heights).
## `fld` may be null (then only `keep` and `clear` bar it). `keep` rectangles, `clear` circles (x, z, radius): what stays free. Gives {} or {arrays, shapes: [[size, transform, corners]] of
## the loose stones, faces: [triangles] of the walls, walls (their parts, the mesh's first `walled` corners), ledges (a bank's blocks), stones, outcrops}; the arrays are world metres in the ground's vertex form.
static func build(fld: F, rect: Rect2, col: PackedFloat32Array, side: int, keep: Array, clear: Array, seed_v: int, lay := PackedFloat32Array(), sound := false) -> Dictionary:
	var o := rect.position
	var buf := Buf.new()
	buf.sound = sound
	var shapes: Array = []
	var got := [0, 0, 0, 0]
	buf.wide = int(ceilf(rect.size.x))
	buf.cover.resize(buf.wide * buf.wide)
	buf.origin = o
	var t0 := Time.get_ticks_usec()
	var falls := _walls(fld, rect, col, side, lay_of(fld, rect, col, side) if lay.is_empty() else lay, keep, clear, seed_v, buf, got)
	var walled := buf.v.size()
	_bank(fld, rect, col, side, falls, keep, clear, seed_v, buf, got)
	var t1 := Time.get_ticks_usec()
	for f: Array in buf.fallen:
		_lay_stone(fld, rect, col, side, keep, clear, seed_v, f[0], f[1], f[2], f[3], 1.3, buf, shapes, got)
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
	return {"arrays": _arrays(buf), "shapes": shapes, "faces": buf.faces.values(), "ledges": got[0], "stones": got[1], "outcrops": got[2], "walls": got[3], "walled": walled, "cover": buf.cover, "spots": buf.spots, "ms": [(t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0]}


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
			if is_nan(h):                                 # the square ends and the face goes on: taken to go on as it came
				var on_ := absf(last - ground(rect, col, side, p.x + down.x * way * float(k - 2) * 0.5, p.y + down.y * way * float(k - 2) * 0.5)) if k > 1 else STEEP * 0.5
				if way > 0.0:
					bot -= on_ * float(25 - k)
				else:
					top += on_ * float(25 - k)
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
	var u := _h(kx, kz, seed_v + 3)
	if u > 0.10 and u < 0.80:             # nothing on any slope (below): most tries end here, before the ground is asked
		return
	var f := fall_at(rect, col, side, p)
	var slope: float = f[1]
	if slope < 0.55:
		return
	if u < 0.80 if slope >= STEEP else u > 0.10:         # most tries come to nothing: before the noise is asked
		return
	# Rock breaks in places and lies sheer in others: some metres of steps, then some metres of plain face.
	var broken := smoothstep(0.28, 0.62, VLB._vnoise(p.x * 0.16 + 3.0, p.y * 0.16 - 8.0, seed_v + 7711))
	var down: Vector2 = f[0]
	if slope < STEEP:
		# A few outcrops where the ground is nearly as steep: one small knot of stone in some thirty metres of slope.
		if u > 0.10 or VLB._vnoise(p.x * 0.09 - 4.0, p.y * 0.09 + 6.0, seed_v + 7712) < 0.80 or not _clear(fld, p, keep, clear, 1.0):
			return
		_count(got, 2, int(_ledge(rect, col, side, p, down, slope, kx, kz, seed_v, buf, shapes)))
		return
	if u < 1.0 - 0.20 * broken:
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
		_lay_stone(fld, rect, col, side, keep, clear, seed_v, at, size, kx + k, kz - k * 5, 0.7, buf, shapes, got)


## As `ground`; off the square the land is taken to go on as it lies at the rim.
static func ground_on(rect: Rect2, col: PackedFloat32Array, side: int, x: float, z: float) -> float:
	var u := clampf((x - rect.position.x) / NODE, 0.0, float(side - 1))
	var w := clampf((z - rect.position.y) / NODE, 0.0, float(side - 1))
	var i := mini(int(u), side - 2)
	var j := mini(int(w), side - 2)
	var k := j * side + i
	var h := lerpf(lerpf(col[k], col[k + 1], u - i), lerpf(col[k + side], col[k + side + 1], u - i), w - j)
	var ox := x - rect.position.x - u * NODE
	var oz := z - rect.position.y - w * NODE
	if ox == 0.0 and oz == 0.0:
		return h
	const B := 6                          # nodes: over three metres, so that one step in the ground does not run away with it
	var i0 := clampi(i, 0, side - 1 - B)
	var j0 := clampi(j, 0, side - 1 - B)
	return h + ox * (col[j * side + i0 + B] - col[j * side + i0]) / (B * NODE) + oz * (col[(j0 + B) * side + i] - col[j0 * side + i]) / (B * NODE)


## The land's height on the world's lattice of LAY_M over `rect` and LAY_OUT nodes round it: the country's design where there is one (a page that
## stands has let go of its own copy), the same whichever block asks.
static func lay_of(fld: F, rect: Rect2, col: PackedFloat32Array, side: int) -> PackedFloat32Array:
	var n := lay_side(rect)
	var out := PackedFloat32Array()
	out.resize(n * n)
	var o := rect.position - Vector2(LAY_OUT, LAY_OUT) * LAY_M
	var page := fld as RegionPageField
	var land: RegionDesign = null
	if page:
		land = page.landscape as RegionDesign
	var known := is_instance_valid(land)
	var ask: Array[int] = []
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	for j in n:
		for i in n:
			var x := o.x + float(i) * LAY_M
			var z := o.y + float(j) * LAY_M
			if not known:
				out[j * n + i] = ground_on(rect, col, side, x, z)
			elif maxf(absf(x), absf(z)) <= RegionDesign.HALF_B:
				out[j * n + i] = land.design_height(x, z)
			else:                                 # the many in one call
				ask.append(j * n + i)
				xs.append(x)
				zs.append(z)
	if not ask.is_empty():
		var hs := land.design_heights(xs, zs)
		for k in ask.size():
			out[ask[k]] = hs[k]
	return out


static func lay_side(rect: Rect2) -> int:
	return int(roundf(rect.size.x / LAY_M)) + 1 + LAY_OUT * 2


static func _count(got: Array, what: int, more: int) -> void:
	var n: int = got[what]
	got[what] = n + more


## The top of thick bed `k` of measure `c`, before the dip.
static func bed_y(k: int, c: int, seed_v: int) -> float:
	return RISE_M[c] * (float(k) + (_h(k, 31 + c, seed_v + 50) - 0.5) * 0.7)


## How much of its wall bed `k` has: every other bed is a strong one and carries the face, those between them are ledges.
static func bed_share(k: int, c: int, seed_v: int) -> float:
	var u := _h(k, 57 + c, seed_v + 51)
	if c == 2:                            # in a broken place some beds have broken out and others not, never more than two one over the other
		if u < 0.5 or (_h(k - 1, 59, seed_v + 51) >= 0.5 and _h(k - 2, 59, seed_v + 51) >= 0.5):
			return 0.0
		return lerpf(0.6, 1.0, u * 2.0 - 1.0)
	return 1.0 if posmod(k, 2) == 0 else lerpf(0.30, 0.85, u)


## How much room is left between `p` and what stays free, metres.
static func _room(fld: F, p: Vector2, h: float, keep: Array, clear: Array) -> float:
	var room := INF
	for rc: Rect2 in keep:
		room = minf(room, Vector2(maxf(rc.position.x - p.x, p.x - rc.end.x), maxf(rc.position.y - p.y, p.y - rc.end.y)).clampf(0.0, 1.0e6).length())
	for c: Vector3 in clear:
		room = minf(room, Vector2(c.x, c.y).distance_to(p) - c.z)
	if fld:
		room = minf(room, fld.road_edge_at(p.x, p.y) - ROAD_M)
		var page := fld as RegionPageField
		if page and page.water_at(p.x, p.y) > h - WATER_M:
			room = 0.0
	return room


## Which column of the joints' net a point lies in.
static func _column(p: Vector2, m: float, seed_v: int) -> Vector2i:
	var a := int(floorf(p.x / m))
	var b := int(floorf(p.y / m))
	var near := INF
	var got := Vector2i(a, b)
	for db in range(-1, 2):
		for da in range(-1, 2):
			var id := Vector2i(a + da, b + db)
			var d := _middle(id, m, seed_v).distance_squared_to(p)
			if d < near:
				near = d
				got = id
	return got


static func _middle(id: Vector2i, m: float, seed_v: int) -> Vector2:
	return Vector2(float(id.x) + 0.1 + 0.8 * _h(id.x, id.y, seed_v + 81), float(id.y) + 0.1 + 0.8 * _h(id.x, id.y, seed_v + 85)) * m


## The walls of the whole square; gives the land's fall at every node of the lattice. All they go by is the lattice `lay` and the place in the world, the same from both sides of a border.
static func _walls(fld: F, rect: Rect2, col: PackedFloat32Array, side: int, lay: PackedFloat32Array, keep: Array, clear: Array, seed_v: int, buf: Buf, got: Array) -> PackedFloat32Array:
	var n := lay_side(rect)
	var o := rect.position - Vector2(LAY_OUT, LAY_OUT) * LAY_M
	var gx := int(roundf(o.x / LAY_M))
	var gz := int(roundf(o.y / LAY_M))
	# The land's fall within FALL_R nodes either way, first along the rows, then along the columns.
	var lo1 := lay.duplicate()
	var hi1 := lay.duplicate()
	for j in n:
		for i in range(FALL_R, n - FALL_R):
			for q in range(-FALL_R, FALL_R + 1):
				var h := lay[j * n + i + q]
				lo1[j * n + i] = minf(lo1[j * n + i], h)
				hi1[j * n + i] = maxf(hi1[j * n + i], h)
	var walls: Array[PackedFloat32Array] = []       # by measure: how high the wall stands at a node
	var some: Array[bool] = [false, false, false]
	for c in 3:
		var w := PackedFloat32Array()
		w.resize(n * n)
		walls.append(w)
	var falls := PackedFloat32Array()
	falls.resize(n * n)
	var down := PackedVector2Array()
	down.resize(n * n)
	for j in range(FALL_R, n - FALL_R):
		for i in range(FALL_R, n - FALL_R):
			var at := j * n + i
			var lo := INF
			var hi := -INF
			for q in range(-FALL_R, FALL_R + 1):
				lo = minf(lo, lo1[at + q * n])
				hi = maxf(hi, hi1[at + q * n])
			var fall := hi - lo
			falls[at] = fall
			if fall < FACE_M[0] * 0.8:
				continue
			var g := Vector2(lay[at - 1] - lay[at + 1], lay[at - n] - lay[at + n]) / (2.0 * LAY_M)
			var slope := g.length()
			down[at] = g / slope if slope > 0.001 else Vector2.RIGHT
			if slope < STEEP * 0.55:
				continue
			var p := o + Vector2(float(i), float(j)) * LAY_M
			var room := _room(fld, p, lay[at], keep, clear)
			if room <= 0.0:
				continue
			for c in 2:
				var m := MASS_M[c]
				var h := smoothstep(FACE_M[c] * 0.8, FACE_M[c] * 1.15, fall)
				if c < 1:
					h *= 1.0 - smoothstep(FACE_M[c + 1] * 0.8, FACE_M[c + 1] * 1.15, fall)
				h *= smoothstep(STEEP * 0.55, STEEP * 1.25, slope)
				if h <= 0.0:
					continue
				# Along the hill it stands higher and lower, and in places the hill lies bare.
				h *= smoothstep(0.16, 0.55, VLB._vnoise(p.x * 0.14 / m + 3.0, p.y * 0.14 / m - 8.0, seed_v + 7711 + c)) * smoothstep(0.0, 0.7 * m, room)
				if h < 0.13:
					continue
				# ... and never over the brow of the hill: with no ground behind it, it stood there like a castle. Behind it is straight uphill: asked
				# all round, the higher ground along a ridge let a pillar stand on its tip.
				var bi := clampf(float(i) - down[at].x * float(FALL_R), 0.0, float(n - 1) - 0.001)
				var bj := clampf(float(j) - down[at].y * float(FALL_R), 0.0, float(n - 1) - 0.001)
				var b0 := int(bj) * n + int(bi)
				var back := lerpf(lerpf(lay[b0], lay[b0 + 1], bi - floorf(bi)), lerpf(lay[b0 + n], lay[b0 + n + 1], bi - floorf(bi)), bj - floorf(bj))
				walls[c][at] = maxf(minf(WALL_M[c] * (h * 1.14 - 0.14), (back - lay[at]) * 1.15), 0.0)
				some[c] = true
			var may := smoothstep(FACE_M[1] * 0.9, FACE_M[1] * 1.15, fall) * smoothstep(0.0, 2.0, room)
			if may <= 0.13:                       # (asked first: the search for a place is dear. A great wall's field covers nearly all of a face and
				# shows only near its own beds, fourteen metres apart: it keeps no broken place out, where it stands before one it hides it)
				continue
			var broken := may * _broken(p, down[at], seed_v)
			if broken > 0.13:
				walls[2][at] = WALL_M[2] * broken
				some[2] = true
	for c in 3:
		if some[c]:
			# A steep spot alone in gentle ground is no cliff: a wall stands no higher than its neighbours bear out, so it also dies away at its ends.
			var raw := walls[c].duplicate()
			for j in range(FALL_R + 1, n - FALL_R - 1):
				for i in range(FALL_R + 1, n - FALL_R - 1):
					var at := j * n + i
					if raw[at] > 0.0 and c < 2:      # (a broken place does stand alone)
						var ring := (raw[at - 1] + raw[at + 1] + raw[at - n] + raw[at + n]) * 0.17 + (raw[at - n - 1] + raw[at - n + 1] + raw[at + n - 1] + raw[at + n + 1]) * 0.08
						walls[c][at] = minf(raw[at], ring * smoothstep(0.30, 0.85, ring / raw[at]))
			_beds(rect, col, side, lay, walls[c], down, c, gx, gz, seed_v, buf, got)
	return falls


## 1 in the middle of a broken place, 0 outside one. It runs along the face: round on the map it was four storeys high on a sheer one, a pagoda.
static func _broken(p: Vector2, down: Vector2, seed_v: int) -> float:
	var a := int(floorf(p.x / BROKEN_M))
	var b := int(floorf(p.y / BROKEN_M))
	var most := 0.0
	for db in range(-1, 2):
		for da in range(-1, 2):
			var mid := Vector2(float(a + da) + 0.15 + 0.7 * _h(a + da, b + db, seed_v + 131), float(b + db) + 0.15 + 0.7 * _h(a + da, b + db, seed_v + 132)) * BROKEN_M
			var r := lerpf(4.5, 8.0, _h(a + da, b + db, seed_v + 133))
			var d := p - mid
			most = maxf(most, 1.0 - smoothstep(r * 0.55, r, Vector2(d.dot(down) * 1.5, d.cross(down) * 0.7).length()))
	return most


## All beds of one measure, lattice square by square.
static func _beds(rect: Rect2, col: PackedFloat32Array, side: int, lay: PackedFloat32Array, wall: PackedFloat32Array, down: PackedVector2Array, c: int, gx: int, gz: int, seed_v: int, buf: Buf, got: Array) -> void:
	var n := lay_side(rect)
	var m := MASS_M[c]
	# Between two joints the rock breaks along one plane: a column's part of the wall goes by the land's lie at the column's middle, not at every
	# step, so its face is flat and it meets the next one in an edge. Along the land's every swell the wall bent like rubber.
	var jut := PackedFloat32Array()                      # what that lays the wall's line higher or lower than the land's own, metres
	jut.resize(n * n)
	var stands := wall.duplicate()
	var known := {}
	for j in range(LAY_OUT - 1, n - LAY_OUT + 1):
		for i in range(LAY_OUT - 1, n - LAY_OUT + 1):
			var at := j * n + i
			if wall[at] <= 0.0:
				continue
			var p := Vector2(float(gx + i), float(gz + j)) * LAY_M
			var id := _column(p, m, seed_v + c * 9)
			if not known.has(id):
				var q := _middle(id, m, seed_v + c * 9)
				var qi := clampi(int(roundf(q.x / LAY_M)) - gx, 2, n - 3)
				var qj := clampi(int(roundf(q.y / LAY_M)) - gz, 2, n - 3)
				var qa := qj * n + qi
				var u := _h(id.x, id.y, seed_v + c * 9 + 87)
				var gone := 0.40 if _h(id.x, id.y, seed_v + c * 9 + 88) < 0.16 else 0.0      # a block has fallen out
				known[id] = [Vector2(float(gx + qi), float(gz + qj)) * LAY_M, lay[qa], Vector2(lay[qa + 2] - lay[qa - 2], lay[qa + 2 * n] - lay[qa - 2 * n]) / (4.0 * LAY_M), wall[qa], (u - 0.5) * (0.5 if c < 2 else 0.9) - gone]
			var k: Array = known[id]
			var w := minf(maxf(float(k[3]), wall[at] * 0.6), wall[at] * 1.25)
			var flat := float(k[1]) + (p - (k[0] as Vector2)).dot(k[2] as Vector2) - lay[at]
			stands[at] = w
			# The whole of it no higher than the hill behind it bears out: a column higher than its neighbours stood on the ridge like a chimney.
			var bi := clampf(float(i) - down[at].x * float(FALL_R), 0.0, float(n - 1) - 0.001)
			var bj := clampf(float(j) - down[at].y * float(FALL_R), 0.0, float(n - 1) - 0.001)
			var b0 := int(bj) * n + int(bi)
			var back := lerpf(lerpf(lay[b0], lay[b0 + 1], bi - floorf(bi)), lerpf(lay[b0 + n], lay[b0 + n + 1], bi - floorf(bi)), bj - floorf(bj))
			jut[at] = minf(clampf(flat, -0.45 * w, 0.45 * w) + float(k[4]) * w, maxf((back - lay[at]) * 1.05, 0.0) - w)
	wall = stands
	# The way out of the hill is asked of the wall's own line, its jumps at the joints included: leant along the land's fall alone the face of
	# such a jump stood plumb, and the ground's shader drew it as a wall of voxels.
	var way := PackedVector2Array()
	way.resize(n * n)
	for j in range(LAY_OUT, n - LAY_OUT):
		for i in range(LAY_OUT, n - LAY_OUT):
			var at := j * n + i
			var g := Vector2(lay[at - 1] + wall[at - 1] + jut[at - 1] - lay[at + 1] - wall[at + 1] - jut[at + 1], lay[at - n] + wall[at - n] + jut[at - n] - lay[at + n] - wall[at + n] - jut[at + n])
			way[at] = g.normalized() if g.length_squared() > 0.01 else down[at]
	var ks: Array[int] = [0, 1, n + 1, n]
	for j in range(LAY_OUT, n - LAY_OUT - 1):
		for i in range(LAY_OUT, n - LAY_OUT - 1):
			var at := j * n + i
			if maxf(maxf(wall[at], wall[at + 1]), maxf(wall[at + n], wall[at + n + 1])) <= 0.0:
				continue
			var pts := PackedVector2Array()
			var land := PackedFloat32Array()                # the ground, the dip taken off
			var over := PackedFloat32Array()                # ... and as high as a bed's top may lie over it
			var lo := INF
			var hi := -INF
			for q in 4:
				var a := at + ks[q]
				var p := Vector2(float(gx + i + (ks[q] & 1 if q < 2 else int(q == 2))), float(gz + j + int(q >= 2))) * LAY_M
				pts.append(p)
				land.append(lay[a] - p.dot(DIP))
				over.append(land[q] + wall[a] + jut[a])
				lo = minf(lo, land[q])
				hi = maxf(hi, over[q])
			for k in range(int(floorf(lo / RISE_M[c])) - 1, int(ceilf(hi / RISE_M[c])) + 2):
				var y := bed_y(k, c, seed_v)
				if y > lo - BACK_M and y < hi:
					var part := over.duplicate()
					var share := bed_share(k, c, seed_v)
					for q in 4:
						# Where the wall dies away its top dives into the ground: the lattice knows the ground only roughly, and it ended in the air.
						part[q] = land[q] + (over[q] - land[q]) * share - BACK_M * (1.0 - smoothstep(0.0, BACK_M * 1.5, wall[at + ks[q]] * share))
					_square(rect, col, side, pts, part, at, ks, way, wall, c, k, y, gx + i, gz + j, seed_v, buf, got)


## A bed's part in one square of the lattice: its top where it lies over the ground by no more than the wall is high, and the wall below the line
## where that ends.
static func _square(rect: Rect2, col: PackedFloat32Array, side: int, pts: PackedVector2Array, over: PackedFloat32Array, at: int, ks: Array[int], down: PackedVector2Array, wall: PackedFloat32Array, c: int, k: int, y: float, gx: int, gz: int, seed_v: int, buf: Buf, got: Array) -> void:
	var m := MASS_M[c]
	var rim := PackedVector2Array()
	var out := PackedVector2Array()                      # at a point of the wall's line: the way out of the hill
	var high := PackedFloat32Array()
	var worn := PackedFloat32Array()
	var on_line := PackedByteArray()
	for q in 4:
		var q1 := (q + 1) & 3
		var v0 := over[q] - y
		var v1 := over[q1] - y
		if v0 >= 0.0:
			rim.append(pts[q])
			out.append(down[at + ks[q]])
			high.append(wall[at + ks[q]] * bed_share(k, c, seed_v))
			worn.append(0.5)
			on_line.append(0)
		if (v0 >= 0.0) != (v1 >= 0.0):
			# From the edge's lower end in the world, so that the square beyond finds the very same point.
			var back := q >= 2
			var va := v1 if back else v0
			var vb := v0 if back else v1
			var t := va / (va - vb)
			var ia := q1 if back else q
			var ib := q if back else q1
			rim.append(pts[ia].lerp(pts[ib], t))
			out.append(down[at + ks[ia]].lerp(down[at + ks[ib]], t).normalized())
			high.append(lerpf(wall[at + ks[ia]], wall[at + ks[ib]], t) * bed_share(k, c, seed_v))
			var id := _column(rim[rim.size() - 1], m, seed_v + c * 9)
			worn.append(_h(id.x, id.y, seed_v + c * 9 + 96))
			on_line.append(1 if v1 < 0.0 else 2)             # 1: the line goes from here, 2: comes in here
	var n := rim.size()
	if n < 3:
		return
	var from := buf.v.size()
	var top := PackedVector3Array()
	var ground_ := PackedFloat32Array()
	var bare := false
	for q in n:
		var p := rim[q]
		if on_line[q] != 0:
			p -= out[q] * minf(high[q] * 0.12, 0.02 * m + 0.07 * m * worn[q])
		top.append(Vector3(p.x, y + p.dot(DIP) + (_h(int(p.x * 3.0), int(p.y * 3.0), seed_v + 97) - 0.5) * 0.03 * m * float(on_line[q] == 0), p.y))
		ground_.append(ground_on(rect, col, side, p.x, p.y))
		if on_line[q] == 0:                       # in rising ground its back end goes no deeper than need be
			top[q].y = maxf(top[q].y, ground_[q] - DEEP_M - 1.0)
		bare = bare or top[q].y > ground_[q] - BACK_M
	if bare:
		for q in range(1, n - 1):
			_tri(buf, top[0], top[q], top[q + 1], top[0] - Vector3(0.0, 5.0, 0.0))
		if marks_thin and buf.v.size() > from and not _holds_snow(rect, col, side, top, out, on_line):
			buf.thin.append_array([from, buf.v.size()])
	for q in n:
		if on_line[q] == 1:
			var q1 := posmod(q + 1, n)
			var a := _profile(rect, col, side, rim[q], out[q], high[q], worn[q], top[q], y, c, k, seed_v, buf.sound)
			var b := _profile(rect, col, side, rim[q1], out[q1], high[q1], worn[q1], top[q1], y, c, k, seed_v, buf.sound)
			var o3 := Vector3(out[q].x + out[q1].x, 0.0, out[q].y + out[q1].y).normalized()
			for e in a.size() - 1:
				if a[e].y - a[e + 1].y < 0.001 and b[e].y - b[e + 1].y < 0.001:
					continue
				var step := a[e + 1] - a[e] + b[e + 1] - b[e]      # (of both ends: at one it may have no height, and which side is out went by chance)
				var face := o3 * -step.y + Vector3.UP * step.dot(o3)      # the wall's front here: out, and up or down as the step goes
				var mid := (a[e] + b[e] + a[e + 1] + b[e + 1]) * 0.25 - face.normalized() * 3.0
				# Cut from corner to corner so that neither half stands plumb, where the wall turns a sharp corner.
				if minf(_lies(a[e], b[e], b[e + 1]), _lies(a[e], b[e + 1], a[e + 1])) >= minf(_lies(a[e], b[e], a[e + 1]), _lies(b[e], b[e + 1], a[e + 1])):
					_tri(buf, a[e], b[e], b[e + 1], mid)
					_tri(buf, a[e], b[e + 1], a[e + 1], mid)
				else:
					_tri(buf, a[e], b[e], a[e + 1], mid)
					_tri(buf, b[e], b[e + 1], a[e + 1], mid)
			_count(got, 3, 1)
	if buf.v.size() == from:
		return
	for e in 16:                                # every half metre of its top
		var fx := 0.125 + 0.25 * float(e & 3)
		var fz := 0.125 + 0.25 * float(e >> 2)
		var at_ := pts[0] + Vector2(fx, fz) * LAY_M
		if y + at_.dot(DIP) > ground_on(rect, col, side, at_.x, at_.y) + COVER_M and Geometry2D.is_point_in_polygon(at_, rim):
			_bar(buf, at_)
	for q in n:
		if on_line[q] == 1 and top[q].y > ground_[q] + COVER_M:
			# ... and of the wall before it, which leans out to its foot.
			var to := posmod(q + 1, n)
			for e in 5:
				var t := float(e) * 0.25
				var at_ := rim[q].lerp(rim[to], t)
				var stands := lerpf(top[q].y - ground_[q], top[to].y - ground_[to], t)
				for s: float in [0.0, 0.3, 0.6, 0.9]:
					if stands - s / LEAN > COVER_M:
						_bar(buf, at_ + out[q] * s)
			var u := _h(gx * 3 + k, gz * 5 - k, seed_v + 120)
			if top[q].y > ground_[q] + 1.2 and u < 0.42:
				for e in 1 + int(u * 7.0):                 # what has broken off lies before it, the great ones nearest
					var big := _h(gx + e * 13, gz + k * 7, seed_v + 121)
					var size := lerpf(0.35, 1.0, big) if big < 0.8 else lerpf(1.0, 1.9, (big - 0.8) * 5.0)
					var away := 0.5 + size * 0.5 + 2.6 * pow(_h(gx - e * 7, gz + k, seed_v + 122), 1.5) + LEAN * high[q]
					buf.fallen.append([rim[q] + out[q] * away + Vector2(-out[q].y, out[q].x) * (_h(gx, gz + e * 11, seed_v + 123) - 0.5) * 2.0, size, gx * 5 + e, gz * 3 + k])
	var sq := Vector2i(int(floorf(pts[0].x / FACE_TILE_M)), int(floorf(pts[0].y / FACE_TILE_M)))
	var had: PackedVector3Array = buf.faces.get(sq, PackedVector3Array())
	buf.faces.erase(sq)                   # else every part would copy the square's whole list
	had.append_array(buf.v.slice(from))
	buf.faces[sq] = had


## Whether a wall's top shows a ledge SNOW_M deep anywhere along its front, before the hill comes out of it. Snow on a strip a hand wide
## under a slope too steep to hold any was a white scratch across the whole face.
static func _holds_snow(rect: Rect2, col: PackedFloat32Array, side: int, top: PackedVector3Array, out: PackedVector2Array, on_line: PackedByteArray) -> bool:
	var n := top.size()
	var any := false
	for q in n:
		if on_line[q] != 1:
			continue
		any = true
		var q1 := posmod(q + 1, n)
		for e in 3:
			var t := float(e) * 0.5
			var at := top[q].lerp(top[q1], t)
			var back := out[q].lerp(out[q1], t).normalized() * -SNOW_M
			if at.y + back.dot(DIP) > ground_on(rect, col, side, at.x + back.x, at.z + back.y):
				return true
	return not any                        # (no front in this square: it is the back of a ledge)


## The wall from its worn brow down into the ground at one point of its line.
static func _profile(rect: Rect2, col: PackedFloat32Array, side: int, p: Vector2, out: Vector2, high: float, worn: float, top: Vector3, y: float, c: int, k: int, seed_v: int, sound := false) -> PackedVector3Array:
	var m := MASS_M[c]
	var brow := y + p.dot(DIP) - minf(high * 0.25, m * lerpf(0.03, 0.15, worn))
	var full := WALL_M[c]
	var foot := ground_on(rect, col, side, p.x, p.y) - FOOT_IN      # (at its own place only: a step out may lie in the next square of the country, whose ground is not here)
	var soft := y + p.dot(DIP) - full * lerpf(0.26, 0.42, _h(k, 7, seed_v + 94))
	# From one joint to the next it has gone deep, or hardly, or not at all: an even dark line along a whole face looked drawn.
	var bite := clampf(worn * 1.8 - 0.65, 0.0, 1.0) * smoothstep(0.30, 0.65, VLB._vnoise(p.x * 0.07 + float(k) * 5.1, p.y * 0.07 - 3.0, seed_v + 7715))
	if c == 2:                            # a broken place is a niche, whatever the noise says: that is what it is for
		bite = lerpf(0.45, 1.0, clampf(worn * 0.6 + _h(k, 11, seed_v + 95) * 0.5, 0.0, 1.0))      # ... each bed's of its own depth
	var thick := full * (0.02 + (0.09 if c < 2 else 0.24) * bite)
	# The soft bed is weathered out where the wall goes on well below it, and closes toward the wall's ends.
	var in_ := 0.0 if c < 2 and bed_share(k, c, seed_v) < 0.7 else full * (0.14 if c < 2 else 0.30) * bite * smoothstep(0.0, full * 0.3, high - (y + p.dot(DIP) - soft) - thick * 1.6)      # (by its height as laid: the ground's own nodes end at the square's border)
	if sound or in_ < 0.02 * full:                 # hardly any: between a lip and none lies a face that stands plumb
		in_ = 0.0
	var ys: Array[float] = [brow, soft + 0.08 * thick, soft - 0.5 * thick, soft - thick, soft - thick * 1.6, foot]
	var outs: Array[float] = [0.0, 0.02 * full * float(in_ > 0.0), -in_, -in_, 0.0, 0.0]
	var ring := PackedVector3Array([top])
	var last := top.y
	for q in ys.size():
		var h := clampf(ys[q], foot, last)
		last = h
		var e := p + out * (outs[q] + (brow - h) * LEAN)
		ring.append(Vector3(e.x, h, e.y))
	return ring


## One stone that lies where it fell, `size` across, on ground no steeper than `steepest`.
static func _lay_stone(fld: F, rect: Rect2, col: PackedFloat32Array, side: int, keep: Array, clear: Array, seed_v: int, at: Vector2, size: float, kx: int, kz: int, steepest: float, buf: Buf, shapes: Array, got: Array) -> void:
	var y := ground(rect, col, side, at.x, at.y)
	if is_nan(y) or float(fall_at(rect, col, side, at)[1]) > steepest or not _clear(fld, at, keep, clear, size):
		return
	var lie := Basis(Vector3.UP, _h(kx, kz, seed_v + 8) * TAU)
	var tip := Vector3(_h(kx, kz + 1, seed_v + 9) - 0.5, 0.0, _h(kx + 1, kz, seed_v + 10) - 0.5) * 0.5
	lie = Basis.from_euler(tip) * lie
	var high := size * lerpf(0.5, 0.8, _h(kx, kz + 3, seed_v + 11))
	var half := Vector3(size * lerpf(0.42, 0.62, _h(kx, kz + 5, seed_v + 12)), high * 0.5, size * 0.5)
	# A third of it is in the ground: a stone that has lain there has sunk, and none stands on a corner over the grass (_seat).
	var xf := Transform3D(lie, Vector3(at.x, y + high * 0.14, at.y))
	var own := _cut(half, 0.72, kx * 7, kz, seed_v)
	xf.origin.y -= maxf(_highest_foot(rect, col, side, own, xf) + SUNK_M, 0.0)
	if _stands_out(rect, col, side, own, xf) < SUNK_M:
		return
	_stone(buf, shapes, xf, half, own, false)
	if high > COVER_M * 2.0:
		_bar(buf, at)
	buf.spots.append(Vector3(at.x, at.y, size * 0.62))
	_count(got, 1, 1)


static func _bar(buf: Buf, p: Vector2) -> void:
	var i := int(floorf(p.x - buf.origin.x))
	var j := int(floorf(p.y - buf.origin.y))
	if i >= 0 and j >= 0 and i < buf.wide and j < buf.wide:
		buf.cover[j * buf.wide + i] = 1


## The top of bed `k`, before dip and fault.
static func layer_y(k: int, seed_v: int) -> float:
	return LAYER_M * float(k) + (_h(k, 17, seed_v + 50) - 0.5) * LAYER_VARY


## The beds of a bank. Each square of the net asks where its rim passes a bed's height, on the ground's own nodes: the same two points its
## neighbours find, so the beds run on through them and over the border to the next block of the country.
static func _bank(fld: F, rect: Rect2, col: PackedFloat32Array, side: int, falls: PackedFloat32Array, keep: Array, clear: Array, seed_v: int, buf: Buf, got: Array) -> void:
	var n := lay_side(rect)               # (four of the ground's nodes to one of the lattice)
	for odd in 2:
		var cz := _cuts(int(roundf(rect.position.y / NODE)), side, odd)
		var cx := _cuts(int(roundf(rect.position.x / NODE)), side, odd)
		for b in cz.size() - 1:
			for a in cx.size() - 1:
				var ti := cx[a]
				var ti1 := cx[a + 1]
				var tj := cz[b]
				var tj1 := cz[b + 1]
				var fall := falls[(((tj + tj1) >> 3) + LAY_OUT) * n + ((ti + ti1) >> 3) + LAY_OUT]
				if fall >= FALL_M and fall < BANK_M:
					_bank_square(fld, rect, col, side, fall, keep, clear, seed_v, Rect2i(ti, tj, ti1 - ti, tj1 - tj), odd, buf, got)


## Where the net is cut along one side of the square that begins at the world's node `from`: every NET nodes, for the odd beds half a square on;
## and at the lines of the country's blocks, which no block of stone may cross.
static func _cuts(from: int, side: int, odd: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for q in side:
		if posmod(from + q, NET) == (NET >> 1) * odd or posmod(from + q, SEAM) == 0 or q == 0 or q == side - 1:
			out.append(q)
	return out


## The beds of one square of the net, the odd or the even ones: so no joint stands over the joint of the bed below.
static func _bank_square(fld: F, rect: Rect2, col: PackedFloat32Array, side: int, fall: float, keep: Array, clear: Array, seed_v: int, sq: Rect2i, odd: int, buf: Buf, got: Array) -> void:
	var k0 := sq.position.y * side + sq.position.x
	var h0 := col[k0]
	var h1 := col[k0 + sq.size.x]
	var h2 := col[k0 + sq.size.y * side + sq.size.x]
	var h3 := col[k0 + sq.size.y * side]
	var lo := minf(minf(h0, h1), minf(h2, h3))
	var hi := maxf(maxf(h0, h1), maxf(h2, h3))
	var g := Vector2((h0 + h3 - h1 - h2) / (2.0 * float(sq.size.x) * NODE), (h0 + h1 - h2 - h3) / (2.0 * float(sq.size.y) * NODE))
	var slope := g.length()
	if slope < STEEP * 0.85:
		return
	var down := g / slope
	var mid := rect.position + (Vector2(sq.position) + Vector2(sq.size) * 0.5) * NODE
	if not _clear(fld, mid, keep, clear, 1.4):
		return
	var cx := int(floorf(mid.x))
	var cz := int(floorf(mid.y))
	var sound := VLB._vnoise(mid.x * 0.13 + 3.0, mid.y * 0.13 - 8.0, seed_v + 7711)
	# Toward the ends of an outcrop its beds sink back into the hill: full blocks to the last stood there like drawers pulled out.
	var bold := smoothstep(STEEP * 0.8, STEEP + 0.12, slope) * smoothstep(FALL_M, FALL_M * 1.6, fall) * lerpf(0.5, 1.0, smoothstep(0.1, 0.4, sound))
	var px := int(floorf((mid.x + 4.0 * VLB._vnoise(mid.y * 0.1, 1.0, seed_v)) / PATCH_M))
	var pz := int(floorf((mid.y + 4.0 * VLB._vnoise(mid.x * 0.1, 2.0, seed_v)) / PATCH_M))
	var fault := (_h(px, pz, seed_v + 51) - 0.5) * 0.6
	var lean := fault + mid.dot(DIP)
	for k in range(int(floorf((lo - lean) / LAYER_M)) - 2, int(ceilf((hi - lean) / LAYER_M)) + 3):
		if posmod(k, 2) != odd:
			continue
		var y := layer_y(k, seed_v) + fault
		var y0 := layer_y(k - 1, seed_v) + fault
		if y - y0 < THIN_M:
			continue
		_course(rect, col, side, sq, lerpf(0.25, 1.0, bold), down, slope, y, y0, k, cx, cz, seed_v, buf, got)


## Where the rim of a net's square passes the height `y` (the dip taken off), going round it: no or two points, else there is none.
static func _passes(rect: Rect2, col: PackedFloat32Array, side: int, sq: Rect2i, y: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for e in 4:
		var i0 := sq.position.x + (sq.size.x if e == 1 else 0)
		var j0 := sq.position.y + (sq.size.y if e == 2 else 0)
		var di := 1 if e == 0 or e == 2 else 0
		var dj := 1 - di
		var last := 0.0
		for s in (sq.size.x if di == 1 else sq.size.y) + 1:
			var i := i0 + di * s
			var j := j0 + dj * s
			var p := rect.position + Vector2(float(i), float(j)) * NODE
			var h := col[j * side + i] - p.dot(DIP) - y
			if s > 0 and (last < 0.0) != (h < 0.0):
				out.append(p - Vector2(float(di), float(dj)) * NODE * (h / (h - last)))
				break
			last = h
	return out if out.size() == 2 else PackedVector2Array()


## How far bed `k` comes out of the hill at a place along it: 1 where it stands whole, nought where it has sunk into the turf.
static func _runs(p: Vector2, k: int, seed_v: int) -> float:
	return smoothstep(0.26, 0.52, VLB._vnoise(p.x * 0.17 + float(k) * 7.3, p.y * 0.17 - float(k) * 3.1, seed_v + 7716))


## The blocks of one bed in one square of the net: its top at `y`, the bed below it at `y0`.
static func _course(rect: Rect2, col: PackedFloat32Array, side: int, sq: Rect2i, bold: float, down: Vector2, slope: float, y: float, y0: float, k: int, cx: int, cz: int, seed_v: int, buf: Buf, got: Array) -> void:
	var ends := _passes(rect, col, side, sq, y)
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
	# Few and unequal: one to three blocks, their joints nowhere over those of the bed below.
	var parts := clampi(int(long / lerpf(0.9, 2.6, _h(cx - k, cz + k * 3, seed_v + 53))), 1, 3)
	var cuts: Array[float] = [0.0]
	for q in range(1, parts):
		cuts.append((float(q) + (_h(cx + k * 3, cz + q, seed_v + 54) - 0.5) * 0.7) / float(parts) * long)
	cuts.append(long)
	var juts := 0.55 + 0.6 * _h(k, 3, seed_v + 55)
	for part in parts:
		var kx := cx * 31 + k * 7 + part
		var kz := cz * 17 + k
		var s0 := cuts[part] - 0.10 * _h(kx, kz, seed_v + 61)
		var s1 := cuts[part + 1] + 0.10 * _h(kx, kz, seed_v + 62)
		var m := a + al * (s0 + s1) * 0.5
		var hm := ground(rect, col, side, m.x, m.y) - m.dot(DIP)
		var high := y - y0
		var chipped := _h(kx, kz, seed_v + 63)
		var top := y - (0.16 * _h(kx, kz, seed_v + 64) if chipped > 0.7 else 0.0)
		var full := clampf(high / slope, 0.12, 0.8) * juts * bold * lerpf(0.8, 1.2, _h(kx, kz, seed_v + 65))
		var most := OUT_M * sqrt(1.0 + slope * slope) / slope
		# At either end as far as the bed stands there: it comes out of the hill and goes back into it, and shows no cut side where it ends.
		var r0 := minf(full * _runs(a + al * cuts[part], k, seed_v) + (hm - y) / slope, most)
		var r1 := minf(full * _runs(a + al * cuts[part + 1], k, seed_v) + (hm - y) / slope, most)
		if is_nan(r0) or maxf(r0, r1) < 0.10:
			continue
		# On a narrow back there is no hill to come out of: the beds lay along it like kerbstones.
		var behind := ground(rect, col, side, m.x - out.x * BEHIND_M, m.y - out.y * BEHIND_M) - (m - out * BEHIND_M).dot(DIP)
		if behind < y + 0.5:                  # (one alone along a small brow is a kerbstone too: behind a bed the hill goes on rising)
			continue
		_count(got, 0, int(_bed_block(rect, col, side, buf, m, al, out, (s1 - s0) * 0.5, maxf(r0, -0.1), maxf(r1, -0.1), top, y0, kx, kz, seed_v)))


## One block: its back in the hill, its front broken in three faces, their upper edges worn. Down to the bed below and a hand into it.
static func _bed_block(rect: Rect2, col: PackedFloat32Array, side: int, buf: Buf, m: Vector2, al: Vector2, out: Vector2, half: float, r0: float, r1: float, top: float, y0: float, kx: int, kz: int, seed_v: int) -> bool:
	var reach := maxf(r0, r1)
	var u: Array[float] = [-1.0, -lerpf(0.1, 0.7, _h(kx, kz, seed_v + 69)), lerpf(0.1, 0.6, _h(kx, kz, seed_v + 68)), 1.0, 1.0, -1.0]
	var v: Array[float] = [r0 * 0.94 - 0.08 * _h(kx, kz, seed_v + 71) * reach, 0.0, 0.0, r1 * 0.94 - 0.08 * _h(kx, kz, seed_v + 67) * reach, -ROOT_M, -ROOT_M]
	v[1] = lerpf(r0, r1, u[1] * 0.5 + 0.5) + (0.05 - 0.1 * _h(kx, kz, seed_v + 70)) * minf(reach * 2.0, 1.0)
	v[2] = lerpf(r0, r1, u[2] * 0.5 + 0.5) + 0.05 * minf(reach * 2.0, 1.0)
	const N := 6
	for i in range(4, N):                 # at the foot of a sheer step its back need not go in under it
		var rp := m + al * u[i] * half - out * ROOT_M
		var hr := ground(rect, col, side, rp.x, rp.y)
		if not is_nan(hr) and hr > rp.dot(DIP) + top + DEEP_M:
			v[i] = -0.12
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
		var low := p0.dot(DIP) + y0 - 0.12
		var h0 := ground(rect, col, side, p0.x, p0.y)
		pts[i] = Vector3(p0.x, low if is_nan(h0) else maxf(low, minf(h0 - DEEP_M, low + high * 0.5)), p0.y)
		pts[N + i] = Vector3(p1.x, p1.dot(DIP) + top + tilt * u[i] - high * (lerpf(0.10, 0.38, c * c) if front else 0.02), p1.y)
		pts[N * 2 + i] = Vector3(p2.x, p2.dot(DIP) + top + tilt * u[i] - (0.05 * c if front else -0.02), p2.y)
		var h := ground(rect, col, side, p2.x, p2.y)
		if not is_nan(h):
			shows = maxf(shows, pts[N * 2 + i].y - h)
	if shows < 0.08:                      # the ground swells over it
		return false
	if shows > COVER_M:
		for e in 5:
			var s := float(e) * 0.5 - 1.0
			for q: float in [0.15, 0.55, 0.95]:
				_bar(buf, m + al * s * half + out * lerpf(r0, r1, s * 0.5 + 0.5) * q)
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
	var behind := ground(rect, col, side, at.x - down.x * BEHIND_M, at.y - down.y * BEHIND_M)
	if is_nan(behind) or behind < bed + 0.5:      # on a narrow back it stood like a kerbstone, on a skyline like a chimney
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
	if not is_instance_valid(fld):
		return true
	if fld.road_edge_at(p.x, p.y) < ROAD_M + r:
		return false
	var ci := int(floor((p.x - fld.x0) * F.INV_CELL))
	var cj := int(floor((p.y - fld.z0) * F.INV_CELL))
	var m := fld.cell_m(ci, cj) >> 2
	if m != ROCK and not m in F.BENDS or m == F.Mat.GRAVEL:
		return false
	var page := fld as RegionPageField
	return not is_instance_valid(page) or page.water_at(p.x, p.y) < fld.surface_at(p.x, p.y) - WATER_M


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
## How far from plumb a face stands: 0 plumb, 1 level.
static func _lies(a: Vector3, b: Vector3, c: Vector3) -> float:
	var nr := (c - a).cross(b - a)
	return 1.0 if nr.length_squared() < 1e-6 else absf(nr.y) / nr.length()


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
	uv.fill(Vector2(float(MS), float(M._kind[ROCK]) + BODY_KIND))
	for q in range(0, buf.thin.size(), 2):
		for k in range(buf.thin[q], buf.thin[q + 1]):
			uv[k].y = float(M._kind[ROCK]) + BARE_KIND
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = buf.v
	arr[Mesh.ARRAY_NORMAL] = buf.n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	return arr
