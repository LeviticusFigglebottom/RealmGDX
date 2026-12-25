extends RefCounted
## The crevasses of a glacier: lens-shaped cuts across the fall of open ice, in sets of three to seven side by side, their ends
## staggered so that a rider can go round them or between. Pure numbers from the design and its seed: any thread, any page.
##   find(design)          every cut of the country, laid once when the design is set up (after its sites, places and wayside things)
##   depth(cut, x, z)      how far the ground lies under the ice's own height there, 0 outside
##   distance(cuts, x, z)  metres from a point to the nearest cut's edge (under 0: in it), FAR when none is near
## A cut is [x, z, dir x, dir z, half length, half width, depth, bow, end of the ramp (1, -1; 0 both), bridge along it (INF none), half the bridge]:
## `dir` runs along it; downhill is `down(cut)`.

const D := preload("res://world/region/region_design.gd")
const BIOME := "glacier"
const FAR := 1.0e9
const FALL := Vector2(0.0875, 0.364)      # tan 5 and 20 degrees
const CLEAR_M := 25.0                     # from a road, a site, a place, a wayside thing, water
const WHOLE_M := 100.0                    # whole ice between two sets
const CELL_M := 70.0                      # one try for a set in every square of this size
const LEN := Vector2(20.0, 60.0)
const WIDE := Vector2(1.5, 5.0)
const DEEP := Vector2(6.0, 14.0)
const APART := Vector2(8.0, 15.0)         # from one cut's middle line to the next one's
const RAMP := 0.4                         # rise over run of its floor where it climbs out
const RAMP_HALF_M := 0.9                  # the way out is as wide as a man needs, however the lens closes
const BRIDGED := 0.5                      # of the cuts long enough (six in ten): three in ten of all
const BRIDGED_LONG := 18.0

enum { X, Z, DX, DZ, LONG, HALF, DEPTH, BOW, WAY_OUT, BRIDGE, SPAN, N }


static func down(c: PackedFloat64Array) -> Vector2:
	return Vector2(-c[DZ], c[DX])


## [along it, across it from its own bowed middle line], metres.
static func _own(c: PackedFloat64Array, x: float, z: float) -> Vector2:
	var u := (x - c[X]) * c[DX] + (z - c[Z]) * c[DZ]
	var v := -(x - c[X]) * c[DZ] + (z - c[Z]) * c[DX]
	var t := clampf(u / c[LONG], -1.0, 1.0)
	return Vector2(u, v - c[BOW] * (1.0 - t * t))


static func _ramps(c: PackedFloat64Array, u: float) -> bool:
	return c[WAY_OUT] == 0.0 or u * c[WAY_OUT] > 0.0


static func half_at(c: PackedFloat64Array, u: float) -> float:
	var t := absf(u) / c[LONG]
	if t >= 1.0:
		return 0.0
	var w := c[HALF] * pow(1.0 - t * t, 0.7)
	return maxf(w, RAMP_HALF_M) if _ramps(c, u) else w


static func depth(c: PackedFloat64Array, x: float, z: float) -> float:
	var q := _own(c, x, z)
	if absf(q.x) >= c[LONG] or absf(q.x - c[BRIDGE]) < c[SPAN]:
		return 0.0
	var inside := half_at(c, q.x) - absf(q.y)
	if inside <= 0.0:
		return 0.0
	var deep := c[DEPTH]
	if _ramps(c, q.x):
		deep = minf(deep, (c[LONG] - absf(q.x)) * RAMP)
	return deep * minf(1.0, 0.75 + inside)            # nearly upright: the foot of the wall stands a hand out


## The distance to one cut's edge, exact enough for what keeps off it (never more than the true one by over a metre).
static func distance_to(c: PackedFloat64Array, x: float, z: float) -> float:
	var q := _own(c, x, z)
	var past := absf(q.x) - c[LONG]
	if past > 0.0:
		return Vector2(past, q.y).length()
	return absf(q.y) - half_at(c, q.x)


static func distance(cuts: Array, x: float, z: float) -> float:
	var best := FAR
	for c: PackedFloat64Array in cuts:
		if maxf(absf(x - c[X]), absf(z - c[Z])) - c[LONG] - c[HALF] - absf(c[BOW]) < best:
			best = minf(best, distance_to(c, x, z))
	return best


static func find(d: D) -> Array:
	var out: Array = []
	var bi := d.biome_ids.find(BIOME)
	if bi < 0:
		return out
	var keep := _keeps(d)
	var n := int(ceil(d.half / CELL_M))
	for j in range(-n, n):
		for i in range(-n, n):
			var r := func(k: int) -> float: return d._hash2(i * 31 + k, j * 37 - k * 5, d.seed_val + 7411)
			var at := Vector2((float(i) + 0.2 + 0.6 * float(r.call(1))) * CELL_M, (float(j) + 0.2 + 0.6 * float(r.call(2))) * CELL_M)
			if maxf(absf(at.x), absf(at.y)) > d.half - 60.0 or d.biome_weights(at.x, at.y)[bi] < 0.8:
				continue
			var fall := fall_at(d, at, 24.0)
			if fall.length() < FALL.x or fall.length() > FALL.y:
				continue
			var set_of := _set(d, bi, at, fall.normalized(), keep, r)
			if set_of.size() < 3:
				continue
			if set_of.any(func(c: PackedFloat64Array) -> bool: return _near_a_set(out, c)):
				continue
			out.append_array(set_of)
	return out


## Downhill, as steep as the ground falls (rise over run), measured over `reach` metres each way.
static func fall_at(d: D, at: Vector2, reach: float) -> Vector2:
	return Vector2(d.design_height(at.x - reach, at.y) - d.design_height(at.x + reach, at.y),
		d.design_height(at.x, at.y - reach) - d.design_height(at.x, at.y + reach)) / (2.0 * reach)


static func _near_a_set(have: Array, c: PackedFloat64Array) -> bool:
	for k in 5:
		var u := c[LONG] * (float(k) * 0.5 - 1.0)
		if distance(have, c[X] + c[DX] * u, c[Z] + c[DZ] * u) < WHOLE_M:
			return true
	return false


## Three to seven cuts one below the other from `at`, downhill `dn`; a cut that finds no room ends the set there.
static func _set(d: D, bi: int, at: Vector2, dn: Vector2, keep: Array, r: Callable) -> Array:
	var out: Array = []
	var along := Vector2(dn.y, -dn.x)
	var want := 3 + int(float(r.call(3)) * 4.999)
	var v := 0.0
	for k in want:
		var q := 10 + k * 8
		var long := lerpf(LEN.x, LEN.y, float(r.call(q))) * 0.5
		var c := PackedFloat64Array()
		c.resize(N)
		var side := (-1.0 if k % 2 == 0 else 1.0) * (0.25 + 0.3 * float(r.call(q + 1))) * long      # staggered ends
		var p := at + dn * v + along * side
		c[X] = snappedf(p.x, 0.25)
		c[Z] = snappedf(p.y, 0.25)
		c[DX] = along.x
		c[DZ] = along.y
		c[LONG] = long
		c[HALF] = lerpf(WIDE.x, WIDE.y, float(r.call(q + 2)) * (long * 2.0 / LEN.y) ** 0.5) * 0.5
		c[BOW] = long * (0.06 + 0.08 * float(r.call(q + 3)))
		c[BRIDGE] = INF
		var bridged := long >= BRIDGED_LONG and float(r.call(q + 4)) < BRIDGED
		c[WAY_OUT] = 0.0 if bridged else (-1.0 if float(r.call(q + 5)) < 0.5 else 1.0)
		if bridged:                                            # it parts the floor in two: both parts have their way out
			c[BRIDGE] = long * 0.3 * (float(r.call(q + 6)) - 0.5)
			c[SPAN] = 1.5 + 0.5 * float(r.call(q + 6))
		# as deep as its floor can climb out of within the lens
		c[DEPTH] = minf(lerpf(DEEP.x, DEEP.y, float(r.call(q + 7))), long * (0.85 if bridged else 1.5) * RAMP)
		if c[DEPTH] >= DEEP.x and _fits(d, bi, c, keep):
			out.append(c)
		elif not out.is_empty():
			break
		v += lerpf(APART.x, APART.y, float(r.call(q + 6)))
	return out


static func _fits(d: D, bi: int, c: PackedFloat64Array, keep: Array) -> bool:
	var o := PackedFloat64Array()
	o.resize(D.O_N)
	for k in 9:
		var u := c[LONG] * (float(k) * 0.25 - 1.0)
		var p := Vector2(c[X] + c[DX] * u, c[Z] + c[DZ] * u)
		if maxf(absf(p.x), absf(p.y)) > d.half - 20.0 or d.biome_weights(p.x, p.y)[bi] < 0.7:
			return false
		var f := fall_at(d, p, 12.0).length()
		if f < FALL.x or f > FALL.y:
			return false
		d.node(p.x, p.y, o)
		if o[D.O_ROAD] < CLEAR_M + c[HALF] or o[D.O_EDGE] < CLEAR_M + c[HALF] or o[D.O_PAD] > 0.0:
			return false
		for a: Array in keep:
			if (a[0] as Vector2).distance_to(p) < float(a[1]) + CLEAR_M + c[HALF]:
				return false
	return true


## What stands in the country, as [middle, how far it reaches].
static func _keeps(d: D) -> Array:
	var out: Array = []
	for h: Dictionary in d.hamlets:
		out.append([h["pos"], float(h.get("radius_m", 60.0))])
	for g: Dictionary in d.grounds():
		if not (g["pos"] as Vector2).is_finite():
			continue
		var reach := 12.0
		for rc: Rect2 in g.get("keep_rects", []):
			for p: Vector2 in [rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y)]:
				reach = maxf(reach, p.distance_to(g["pos"]))
		out.append([g["pos"], reach])
	return out
