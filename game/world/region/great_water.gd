class_name GreatWater
extends RefCounted
## The great water some countries have to the south: a sea, or a lake too wide to see over, that the river runs into. Its shore is
## a line across the country, told by a table of stations along it (how far the land reaches there, what kind of shore it is); every
## height near it is a pure function of the place and that table. The planner lays it (`lay`), the design shapes the ground with it
## (`edge`, `shape`), the kernel's twin reads the same numbers (RegionDesignKernel.gw_*). docs/slice/region/PLAN_FORMAT.md, "great_water".
##
## Kinds of shore: BEACH (flat sand, a ridge of dunes, bars), CLIFF (rock that stands in the water, a ledge at its foot), MARSH
## (reeds and creeks; in the hot lands mangrove in shallow water), FJORD (steep land and long narrow arms, in the cold only).

enum { BEACH, CLIFF, MARSH, FJORD, FORMS }
const FORM_NAMES: Array[String] = ["beach", "cliff", "marsh", "fjord"]
enum { G_LEVEL, G_MX, G_MZ, G_UX, G_UZ, G_V0, G_STEP, G_COUNT, G_HOT, G_SEED, G_N }
enum { T_LAND, T_TRUE, T_BEACH, T_CLIFF, T_MARSH, T_FJORD, T_HIGH, T_N }
const STEP_M := 8.0
const NEAR_M := 420.0                  # further inland than this no height is changed
const FAR_M := 1.0e6                   # the edge where a country has no great water
const REACH_M := 2600.0                # the table goes on so far past the country's bounds
const KEY := 70                        # these draws' keys in the river stream


static func _ss(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _f01(seed_v: int, key: int, idx: int) -> float:
	return RealmRng.draw_f01(seed_v, KEY, RealmRng.STREAM_WG_RIVERS, key, idx)


## A smooth wander of -1..1 along the shore, `wl` metres to a turn.
static func _along(seed_v: int, key: int, v: float, wl: float) -> float:
	var p := v / wl
	var i := floorf(p)
	var a := _f01(seed_v, key, int(i) + 4096)
	var b := _f01(seed_v, key, int(i) + 4097)
	return (a + (b - a) * _ss(0.0, 1.0, p - i)) * 2.0 - 1.0


## Lays the water. `mouth_z`: where on the river's way south the shore stands; `river_x_at`: its x there; `at_basin`: the river's
## surface where it leaves the basin, `fall` how far it comes down from there. `high`: how high the land stands behind a place
## (Callable(x, z) -> metres over the river). Returns the plan's record.
static func lay(seed_v: int, half: float, basin_half: float, climate_c: float, mouth: Vector2, level: float, high: Callable) -> Dictionary:
	var q := (_f01(seed_v, 1, 0) * 2.0 - 1.0) * 0.42           # the shore lies aslant by so much
	var l := sqrt(1.0 + q * q)
	var ux := q / l
	var uz := 1.0 / l
	var vmax := half * 1.5 + REACH_M
	var count := int(ceilf(vmax * 2.0 / STEP_M)) + 1
	var v0 := -float((count - 1) / 2) * STEP_M
	var mx := float(mouth.x)
	var mz := float(mouth.y)
	var cold := climate_c < 2.0
	var hot := climate_c >= 23.0

	# The kinds, stretch by stretch: 110 to 300 m each, never the same twice running. High land makes cliffs, low land beach and marsh.
	var kinds := PackedInt32Array()
	kinds.resize(count)
	var highs := PackedFloat32Array()
	highs.resize(count)
	var at := v0
	var last := -1
	var turn := 0
	var k := 0
	while k < count:
		var length := 110.0 + 190.0 * _f01(seed_v, 2, turn)
		var mid := at + length * 0.5
		var hx := mx + uz * mid - ux * 90.0
		var hz := mz - ux * mid - uz * 90.0
		var up := clampf(float(high.call(clampf(hx, -half, half), clampf(hz, -half, half))) / 24.0, 0.0, 1.0)
		var w := PackedFloat32Array([0.55, 0.12 + 0.5 * up, 0.38 * (1.0 - up), 0.0])
		if cold:
			w = PackedFloat32Array([0.26, 0.10 + 0.3 * up, 0.12 * (1.0 - up), 0.30 + 0.35 * up])
		if absf(mid) < 130.0:                                    # the river's mouth: its own mud and sand
			w[CLIFF] = 0.0
			w[FJORD] = 0.0
		if last >= 0:
			w[last] = 0.0
		var sum := w[0] + w[1] + w[2] + w[3]
		var u := _f01(seed_v, 3, turn) * sum
		var kind := BEACH if last != BEACH else MARSH
		for f in FORMS:
			if w[f] > 0.0 and u < w[f]:
				kind = f
				break
			u -= w[f]
		var tall := 8.0 + 14.0 * _f01(seed_v, 4, turn) * (0.4 + 0.6 * up)
		if kind == FJORD:
			tall = 26.0 + 22.0 * _f01(seed_v, 4, turn)
		while k < count and v0 + float(k) * STEP_M < at + length:
			kinds[k] = kind
			highs[k] = tall
			k += 1
		at += length
		last = kind
		turn += 1

	# How far the land reaches: long bays and small ones; a fjord's arms run in; the line stays off the basin.
	var land := PackedFloat32Array()
	land.resize(count)
	for i in count:
		var v := v0 + float(i) * STEP_M
		var d := 95.0 * _along(seed_v, 5, v, 560.0) + 34.0 * _along(seed_v, 6, v, 190.0) + 9.0 * _along(seed_v, 7, v, 62.0) + 2.5 * _along(seed_v, 8, v, 23.0)
		d *= _ss(20.0, 260.0, absf(v))                           # the river's mouth is where it was put
		if kinds[i] == CLIFF:
			d += 6.0 * _along(seed_v, 9, v, 31.0)                   # headlands and coves
		land[i] = d
	if cold:
		var a := v0 + 120.0
		var arm := 0
		while a < -v0 - 120.0:
			var i := clampi(int((a - v0) / STEP_M), 0, count - 1)
			if kinds[i] == FJORD:
				var wide := 34.0 + 26.0 * _f01(seed_v, 10, arm)
				var deep := 170.0 + 170.0 * _f01(seed_v, 11, arm)
				for j in range(maxi(i - 20, 0), mini(i + 21, count)):
					var off := absf(v0 + float(j) * STEP_M - a) / wide
					land[j] -= deep * (1.0 - _ss(0.35, 1.0, off))
				a += 260.0 + 160.0 * _f01(seed_v, 12, arm)
			else:
				a += 60.0
			arm += 1
	var keep := basin_half + 210.0
	for i in count:
		var v := v0 + float(i) * STEP_M
		for _t in 60:
			var x := mx + uz * v + ux * land[i]
			var z := mz - ux * v + uz * land[i]
			if absf(x) > keep or z > keep:
				break
			land[i] += 10.0
	for _pass in 2:
		var src := land.duplicate()
		for i in range(1, count - 1):
			land[i] = 0.25 * src[i - 1] + 0.5 * src[i] + 0.25 * src[i + 1]

	var tab := PackedFloat32Array()
	tab.resize(count * T_N)
	for i in count:
		var b := i * T_N
		var g := (land[mini(i + 1, count - 1)] - land[maxi(i - 1, 0)]) / (2.0 * STEP_M)
		tab[b + T_LAND] = floorf(float(land[i]) * 256.0 + 0.5) / 256.0
		tab[b + T_TRUE] = _q(1.0 / sqrt(1.0 + g * g))
		for f in FORMS:                                          # one kind passes into the next over some fifty metres
			var share := 0
			for j in range(i - 3, i + 4):
				share += 1 if kinds[clampi(j, 0, count - 1)] == f else 0
			tab[b + T_BEACH + f] = float(share) / 7.0
		var tall2 := 0.0
		for j in range(i - 3, i + 4):
			tall2 += highs[clampi(j, 0, count - 1)]
		tab[b + T_HIGH] = _q(tall2 / 7.0)
	var g0 := PackedFloat32Array()
	g0.resize(G_N)
	g0[G_LEVEL] = level
	g0[G_MX] = mx
	g0[G_MZ] = mz
	g0[G_UX] = _q(ux)
	g0[G_UZ] = _q(uz)
	g0[G_V0] = v0
	g0[G_STEP] = STEP_M
	g0[G_COUNT] = float(count)
	g0[G_HOT] = 1.0 if hot else 0.0
	g0[G_SEED] = float(seed_v % 65521)
	return {"level": level, "kind": "lake" if _f01(seed_v, 13, 0) < 0.4 else "sea", "side": "south", "salt": _f01(seed_v, 13, 0) >= 0.4,
		"mouth": mouth, "num": g0, "tab": tab}


static func _q(v: float) -> float:
	return floorf(v * 65536.0 + 0.5) / 65536.0


## Metres to the shoreline, over land positive, over water negative (as a river's edge). Fills `form` (T_N numbers) when it has room.
static func edge(g: PackedFloat32Array, tab: PackedFloat32Array, x: float, z: float, form: PackedFloat64Array) -> float:
	var rx := x - g[G_MX]
	var rz := z - g[G_MZ]
	var t := rx * g[G_UX] + rz * g[G_UZ]
	var v := rx * g[G_UZ] - rz * g[G_UX]
	var p := clampf((v - g[G_V0]) / g[G_STEP], 0.0, g[G_COUNT] - 1.001)
	var i := int(floorf(p))
	var f := p - float(i)
	var a := i * T_N
	var b := a + T_N
	for q in T_N:
		form[q] = float(tab[a + q]) + (float(tab[b + q]) - float(tab[a + q])) * f
	return (form[T_LAND] - t) * form[T_TRUE]


## The ground's height near the water: `h` as it would be, `e` and `form` as `edge` gives them, `n1` and `n2` two noises of 0..1 at
## the place (some 45 m and 11 m to a turn), `riv` how far this is the country's and not the river's own bed (0 in it).
static func shape(g: PackedFloat32Array, form: PackedFloat64Array, h: float, e: float, n1: float, n2: float, riv: float) -> float:
	var lv := g[G_LEVEL]
	if e >= NEAR_M:
		return h
	if e <= 0.0:
		var s := -e
		var bar := _ss(24.0, 38.0, s) * (1.0 - _ss(46.0, 62.0, s)) * _ss(0.45, 0.75, n1)
		var d_beach := (0.15 * s if s < 8.0 else 1.2 + minf((s - 8.0) * 0.115, 6.3)) - 2.2 * bar
		var d_cliff := minf(2.2 + s * 0.45, 8.0)
		var d_marsh := minf(0.25 + s * 0.022 + maxf(s - 28.0, 0.0) * 0.10, 6.0)
		var d_fjord := minf(2.0 + s * 0.9, 14.0)
		var d := d_beach * form[T_BEACH] + d_cliff * form[T_CLIFF] + d_marsh * form[T_MARSH] + d_fjord * form[T_FJORD] - (n2 - 0.5) * 0.4
		var bed := lv - maxf(d, 0.12)
		return bed if riv > 0.0 or h > bed else h                # the river's own deeper bed runs on into it
	var hs := 0.0
	if form[T_BEACH] > 0.0:
		var cap := lv + 0.2 + 0.05 * e if e < 16.0 else lv + 1.0 + maxf(e - 44.0, 0.0) * 0.17
		var b := minf(h, cap)
		var low := lv + 0.2 + 0.05 * minf(e, 16.0)
		b = maxf(b, low)
		# dunes: a ridge with gaps one walks through, a lower one behind it
		var ridge := _ss(13.0, 24.0, e) * (1.0 - _ss(27.0, 42.0, e)) + 0.45 * _ss(40.0, 52.0, e) * (1.0 - _ss(54.0, 70.0, e))
		b += ridge * (1.3 + 1.9 * n2) * _ss(0.34, 0.52, n1)
		hs += b * form[T_BEACH]
	if form[T_CLIFF] > 0.0:
		var top := form[T_HIGH] * (0.75 + 0.5 * n1)
		var foot := 1.0 + 3.0 * n2                                  # a ledge of rock at the water, here and there
		var up := maxf(h, lv + top * (1.0 - _ss(30.0, 210.0, e)))
		up = minf(up, lv + top + 5.0 + maxf(e - 6.0, 0.0) * 0.4)
		var ledge := lv + 0.35 + 0.5 * n2
		hs += (ledge + (up - ledge) * _ss(foot, foot + 2.5, e)) * form[T_CLIFF]
	if form[T_MARSH] > 0.0:
		var m := minf(h, lv + 0.3 + e * 0.006 + maxf(e - 90.0, 0.0) * 0.13 + 0.35 * (n2 - 0.4))
		m = maxf(m, lv + 0.12)
		# creeks a stride or two wide, wandering in from the water
		var creek := 1.0 - _ss(0.018, 0.05, absf(n1 - 0.5))
		m -= creek * (1.0 - _ss(60.0, 95.0, e)) * (m - lv + 0.55)
		hs += m * form[T_MARSH]
	if form[T_FJORD] > 0.0:
		var tall := form[T_HIGH] * (0.8 + 0.4 * n1)
		var side := lv + 0.4 + tall * _ss(1.0, 64.0, e) + 3.0 * _ss(0.5, 3.0, e)
		var y := maxf(h, lv + (side - lv) * (1.0 - _ss(110.0, 300.0, e)))
		y = minf(y, side + maxf(e - 40.0, 0.0) * 0.5)
		hs += y * form[T_FJORD]
	var out := h + (hs - h) * riv
	return out + (h - out) * _ss(NEAR_M - 120.0, NEAR_M, e)
