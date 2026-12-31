class_name GreatWater
extends RefCounted
## The great water some countries have to the south: a sea, or a lake too wide to see over, that the river runs into. The planner
## lays its shore (`lay`): a line across the country with bays and headlands, the kinds of shore along it, a fjord's arms, islands.
## `field` makes of that a grid of true distances to the shoreline, with the kinds and heights of the nearest shore; every height
## near the water is a pure function of the place and that grid (`edge`, `shape`), and the kernel's twin reads the same grid
## (RegionDesignKernel.gw_*). docs/slice/region/PLAN_FORMAT.md, "great_water".
##
## Kinds of shore: BEACH (flat sand, a ridge of dunes, bars), CLIFF (rock that stands in the water, a ledge at its foot), MARSH
## (reeds and creeks; in the hot lands mangrove in shallow water), FJORD (steep land and long narrow arms, in the cold only).

enum { BEACH, CLIFF, MARSH, FJORD, FORMS }
const FORM_NAMES: Array[String] = ["beach", "cliff", "marsh", "fjord"]
enum { G_LEVEL, G_X0, G_Z0, G_CELL, G_NX, G_NZ, G_HOT, G_SEED, G_N }
enum { T_EDGE, T_BEACH, T_CLIFF, T_MARSH, T_FJORD, T_HIGH, T_LAND, T_N }
const STEP_M := 8.0                    # from one station of the shore line to the next
const CELL_M := 12.0                   # and between the nodes of the grid
const HOLD_M := 456.0                  # the grid tells distances up to here, and goes so far past the line
const NEAR_M := 420.0                  # further inland than this no height is changed
const FAR_M := 1.0e6                   # the edge where a country has no great water
const REACH_M := 2600.0                # the table goes on so far past the country's bounds
const RIVER_M := 18.0                  # so far from the river's bank a landing stays, the whole way in
const LANDING_M := 58.0                # round an island a landing every so often
const SPREAD_M := 38.0                 # and along other rock one wherever none is as near as this (so none more than 80 m from the next)
const KEY := 70                        # these draws' keys in the river stream
const WORDS: Array[String] = ["auto", "always", "never"]      # what a journey may say of it; "" none is known of (one from before)


static func known(word: String) -> String:
	return word if WORDS.has(word) else ""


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
## (Callable(x, z) -> metres over the river). `river`: metres from the river's bank there. Returns the plan's record.
static func lay(seed_v: int, half: float, basin_half: float, climate_c: float, mouth: Vector2, level: float, high: Callable, river := Callable()) -> Dictionary:
	var q := (_f01(seed_v, 1, 0) * 2.0 - 1.0) * 0.26           # the shore lies aslant by so much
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

	# The kinds, stretch by stretch: 150 to 420 m each, never the same twice running. High land makes cliffs, low land beach and marsh.
	var kinds := PackedInt32Array()
	kinds.resize(count)
	var highs := PackedFloat32Array()
	highs.resize(count)
	var at := v0
	var last := -1
	var turn := 0
	var k := 0
	while k < count:
		var length := 150.0 + 270.0 * _f01(seed_v, 2, turn)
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

	# How far the land reaches: long bays and headlands, small ones in them; the line stays off the basin.
	var land := PackedFloat32Array()
	land.resize(count)
	for i in count:
		var v := v0 + float(i) * STEP_M
		var d := 150.0 * _along(seed_v, 5, v, 640.0) + 58.0 * _along(seed_v, 6, v, 230.0) + 17.0 * _along(seed_v, 7, v, 84.0) + 4.0 * _along(seed_v, 8, v, 27.0)
		d *= _ss(20.0, 260.0, absf(v))                           # the river's mouth is where it was put
		if kinds[i] == CLIFF:
			d += 9.0 * _along(seed_v, 9, v, 33.0)                   # points and coves
		land[i] = d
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
	for i in count:
		land[i] = floorf(float(land[i]) * 256.0 + 0.5) / 256.0

	# A fjord's arms: long narrow water that winds inland and thins out, some with a second arm.
	var arms: Array = []
	if cold:
		var a := v0 + 200.0
		var arm := 0
		while a < -v0 - 200.0 and arms.size() < 14:
			var i := clampi(int((a - v0) / STEP_M), 0, count - 1)
			arm += 1
			if kinds[i] != FJORD or absf(a) < 170.0 or absf(mx + uz * a) > half + 60.0:
				a += 40.0
				continue
			var from := Vector2(mx + uz * a + ux * land[i], mz - ux * a + uz * land[i])
			var way := Vector2(-ux, -uz)
			_arm(arms, seed_v, 20 + arm * 3, from + Vector2(ux, uz) * 40.0, way, 24.0 + 12.0 * _f01(seed_v, 10, arm), 300.0 + 300.0 * _f01(seed_v, 11, arm), keep, _f01(seed_v, 14, arm) < 0.5)
			a += 250.0 + 200.0 * _f01(seed_v, 12, arm)
	# Islands: a few before the shore, more in the cold.
	var isles := PackedFloat32Array()
	for q2 in (9 if cold else 6):
		if _f01(seed_v, 15, q2) < 0.45:
			continue
		var v2 := (_f01(seed_v, 16, q2) * 2.0 - 1.0) * half * 0.9
		var i2 := clampi(int((v2 - v0) / STEP_M), 0, count - 1)
		var r := 15.0 + 34.0 * _f01(seed_v, 17, q2) * _f01(seed_v, 18, q2)
		var out_m := land[i2] + r + 75.0 + 190.0 * _f01(seed_v, 19, q2)
		if absf(v2) < 150.0:                                      # the river's way out stays open
			continue
		isles.append_array(PackedFloat32Array([_q(mx + uz * v2 + ux * out_m), _q(mz - ux * v2 + uz * out_m), r, 0.55 + 0.45 * _f01(seed_v, 13, 40 + q2), 5.0 + 0.24 * r]))
	var rec := {"level": level, "kind": "lake" if _f01(seed_v, 13, 0) < 0.4 else "sea", "side": "south", "salt": _f01(seed_v, 13, 0) >= 0.4,
		"mouth": mouth, "ux": _q(ux), "uz": _q(uz), "v0": v0, "half": half, "hot": hot, "seed": seed_v % 65521,
		"land": land, "kinds": kinds, "highs": highs, "arms": arms, "isles": isles,
		"landings": PackedFloat32Array()}
	var bare := _base(rec)
	rec["landings"] = _landings(seed_v, bare, isles, river)
	_keep(rec, _with_landings(bare, rec["landings"]))
	return rec


## Where a swimmer or a boat's crew comes ashore along rock (cliffs, fjords and their arms, islands): [x, z, way inland x, z, metres
## it goes in, ...]. A gully or a fan of shingle there runs up at 29 degrees, some nine metres wide (`shape`). Beaches and marshes
## need none. They are read off the shore as it came out, arms, forks and necks of land and all: one wherever none of the same
## bank lies within SPREAD_M, its way in no further than the middle of the land it leads onto. None by the river: there the ground is
## its bank's (`shape`, riv), and a way cut through it broke off in a step.
static func _landings(seed_v: int, bare: Dictionary, isles: PackedFloat32Array, river: Callable) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var own := PackedFloat64Array()
	own.resize(T_N)
	for k in range(0, isles.size(), 5):
		var r := isles[k + 2]
		var sides := maxi(2, int(ceilf(TAU * r / LANDING_M)))
		for q in sides:
			var ang := TAU * (float(q) + 0.5 * _f01(seed_v, 31, k)) / float(sides)
			var c2 := SettlementCity.round24()[int(roundf(ang / TAU * 24.0)) % 24]
			var p2 := Vector2(isles[k] + c2.x * r, isles[k + 1] + c2.y * r * isles[k + 3])
			var in_to := Vector2(isles[k], isles[k + 1]) - p2
			if edge(bare["num"], bare["tab"], p2.x, p2.y, own) < -6.0:      # the land's own shore has taken this side of it
				continue
			_add_landing(out, p2, in_to.normalized(), in_to.length())
	var g: PackedFloat32Array = bare["num"]
	var tab: PackedFloat32Array = bare["tab"]
	var nx := int(g[G_NX])
	var nz := int(g[G_NZ])
	var form := PackedFloat64Array()
	form.resize(T_N)
	var near := {}                          # landings by squares of SPREAD_M
	for j in range(1, nz - 1):
		for c in range(1, nx - 1):
			var e0 := float(tab[(j * nx + c) * T_N])
			for axis in 2:
				var e1 := float(tab[((j * nx + c) + (1 if axis == 0 else nx)) * T_N])
				if (e0 > 0.0) == (e1 > 0.0):
					continue
				var t := e0 / (e0 - e1)
				var p := Vector2(g[G_X0] + (float(c) + (t if axis == 0 else 0.0)) * CELL_M, g[G_Z0] + (float(j) + (t if axis == 1 else 0.0)) * CELL_M)
				edge(g, tab, p.x, p.y, form)
				if form[T_BEACH] + form[T_MARSH] > 0.5 or _on_isle(isles, p):
					continue
				var way := Vector2(edge(g, tab, p.x + 4.0, p.y, form) - edge(g, tab, p.x - 4.0, p.y, form), edge(g, tab, p.x, p.y + 4.0, form) - edge(g, tab, p.x, p.y - 4.0, form))
				if way.length() < 2.0:
					continue
				way = way.normalized()
				var sq := Vector2i(int(floorf(p.x / SPREAD_M)), int(floorf(p.y / SPREAD_M)))
				var had := false
				for w in 9:
					for o: Array in near.get(sq + Vector2i(w % 3 - 1, int(float(w) / 3.0) - 1), []):
						had = had or (p.distance_to(o[0]) < SPREAD_M and way.dot(o[1]) > 0.2)
				if had:
					continue
				var long := 0.0
				var best := 0.0
				for q in range(2, 61, 2):
					var e := edge(g, tab, p.x + way.x * float(q), p.y + way.y * float(q), form)
					if e < best - 1.0:
						break
					if river.is_valid() and float(river.call(p.x + way.x * float(q), p.y + way.y * float(q))) < RIVER_M:
						break
					if q <= 16 and form[T_BEACH] + form[T_MARSH] > 0.4:      # the rock runs out into a beach here: that is the way ashore
						best = 0.0
						break
					if e > best:
						best = e
						long = float(q)
				if best < 5.0:                         # a rib of rock between two waters leads nowhere
					continue
				_add_landing(out, p, way, long)
				if not near.has(sq):
					near[sq] = []
				(near[sq] as Array).append([p, way])
	return out


static func _on_isle(isles: PackedFloat32Array, p: Vector2) -> bool:
	for k in range(0, isles.size(), 5):
		if p.distance_to(Vector2(isles[k], isles[k + 1])) < isles[k + 2] + 14.0:
			return true
	return false


static func _add_landing(out: PackedFloat32Array, p: Vector2, way: Vector2, long: float) -> void:
	out.append_array(PackedFloat32Array([_q(p.x), _q(p.y), _q(way.x), _q(way.y), _q(long)]))


## One arm from `at` along `way`: [x, z, half width, ...] every 12 m, thinner and thinner; it bends, and stays off the basin.
static func _arm(arms: Array, seed_v: int, key: int, at: Vector2, way: Vector2, wide: float, long: float, keep: float, forks: bool) -> void:
	var out := PackedFloat32Array()
	var p := at
	var d := way
	var side := way.orthogonal()
	var steps := int(long / 12.0)
	for k in steps:
		var t := float(k) / float(steps)
		out.append_array(PackedFloat32Array([_q(p.x), _q(p.y), _q(lerpf(wide, 7.0, t))]))
		var lean := 0.95 * _along(seed_v, key, float(k) * 12.0, 130.0) * minf(float(k) / 6.0, 1.0)
		d = (way + side * lean).normalized()
		p += d * 12.0
		if maxf(absf(p.x), absf(p.y)) < keep + 30.0:
			break
		if forks and k == steps / 3:
			_arm(arms, seed_v, key + 1, p, (way + side * (1.1 if _f01(seed_v, key, 5) < 0.5 else -1.1)).normalized(), wide * 0.6, long * 0.45, keep, false)
	if out.size() >= 12:
		arms.append(out)


static var _last := []                # the last fields made: [record's hash, field]   # op_lint: static ok, behind _lock
static var _lock := Mutex.new()


## The grid for a plan's record: {num (G_*), tab (T_N numbers a node)}. Pure; the last few are kept, planner and design ask for the same.
static func field(rec: Dictionary) -> Dictionary:
	var key := _key(rec)
	_lock.lock()
	for row: Array in _last:
		if int(row[0]) == key:
			var had: Dictionary = row[1]
			_lock.unlock()
			return had
	_lock.unlock()
	var made := _with_landings(_base(rec), rec["landings"])
	_keep(rec, made)
	return made


static func _key(rec: Dictionary) -> int:
	return hash([rec["mouth"], rec["level"], rec["land"], rec["kinds"], rec["highs"], rec["arms"], rec["isles"], rec["landings"], rec["half"]])


static func _keep(rec: Dictionary, made: Dictionary) -> void:
	var key := _key(rec)
	_lock.lock()
	_last.push_front([key, made])
	if _last.size() > 3:
		_last.resize(3)
	_lock.unlock()


## The grid without its landings.
static func _base(rec: Dictionary) -> Dictionary:
	var land: PackedFloat32Array = rec["land"]
	var kinds: PackedInt32Array = rec["kinds"]
	var highs: PackedFloat32Array = rec["highs"]
	var arms: Array = rec["arms"]
	var isles: PackedFloat32Array = rec["isles"]
	var mouth: Vector2 = rec["mouth"]
	var ux := float(rec["ux"])
	var uz := float(rec["uz"])
	var v0 := float(rec["v0"])
	var reach := float(rec["half"]) + 420.0
	var count := land.size()
	# the line's stations, and those the grid can see
	var lx := PackedFloat32Array()
	var lz := PackedFloat32Array()
	lx.resize(count)
	lz.resize(count)
	var top := INF
	var i_a := count
	var i_b := 0
	for i in count:
		var v := v0 + float(i) * STEP_M
		lx[i] = mouth.x + uz * v + ux * land[i]
		lz[i] = mouth.y - ux * v + uz * land[i]
		if absf(lx[i]) < reach + 60.0:
			i_a = mini(i_a, i)
			i_b = maxi(i_b, i)
			top = minf(top, lz[i])
	for a: PackedFloat32Array in arms:
		for k in range(1, a.size(), 3):
			top = minf(top, a[k] - 60.0)
	i_b = mini(i_b, count - 2)
	var x0 := -ceilf(reach / CELL_M) * CELL_M
	var z0 := floorf((top - HOLD_M) / CELL_M) * CELL_M
	z0 = maxf(z0, x0)
	var nx := int(-x0 * 2.0 / CELL_M) + 1
	var nz := int((-x0 - z0) / CELL_M) + 1
	var near := PackedInt32Array()
	near.resize(nx * nz)
	near.fill(-1)
	var d2 := PackedFloat32Array()
	d2.resize(nx * nz)
	d2.fill(1.0e12)
	# the nodes beside the line know their piece of it; the others learn it from their neighbours, once down and once up
	for i in range(i_a, i_b + 1):
		var ax := lx[i]
		var az := lz[i]
		var bx := lx[i + 1]
		var bz := lz[i + 1]
		for j in range(maxi(int(floorf((minf(az, bz) - z0) / CELL_M)), 0), mini(int(floorf((maxf(az, bz) - z0) / CELL_M)) + 2, nz)):
			for c in range(maxi(int(floorf((minf(ax, bx) - x0) / CELL_M)), 0), mini(int(floorf((maxf(ax, bx) - x0) / CELL_M)) + 2, nx)):
				var o := j * nx + c
				var dd := _seg2(x0 + float(c) * CELL_M, z0 + float(j) * CELL_M, ax, az, bx, bz)
				if dd < d2[o]:
					d2[o] = dd
					near[o] = i
	for pass_i in 2:
		var down := pass_i == 0
		var beside: Array[int] = [-1, -nx - 1, -nx, -nx + 1]
		if not down:
			beside = [1, nx + 1, nx, nx - 1]
		for jj in nz:
			var j := jj if down else nz - 1 - jj
			var z := z0 + float(j) * CELL_M
			for cc in nx:
				var c := cc if down else nx - 1 - cc
				var o := j * nx + c
				var x := x0 + float(c) * CELL_M
				var best := near[o]
				var bd := d2[o]
				for b: int in beside:
					var o2 := o + b
					if o2 < 0 or o2 >= nx * nz or absi(o2 % nx - c) > 1:
						continue
					var i := near[o2]
					if i < 0 or i == best:
						continue
					var dd := _seg2(x, z, lx[i], lz[i], lx[i + 1], lz[i + 1])
					if dd < bd:
						bd = dd
						best = i
				near[o] = best
				d2[o] = bd
	var tab := PackedFloat32Array()
	tab.resize(nx * nz * T_N)
	for j in nz:
		var z := z0 + float(j) * CELL_M
		for c in nx:
			var o := j * nx + c
			var x := x0 + float(c) * CELL_M
			var rx := x - mouth.x
			var rz := z - mouth.y
			var t := rx * ux + rz * uz
			var p := clampf((rx * uz - rz * ux - v0) / STEP_M, 0.0, float(count) - 1.001)
			var i := int(p)
			var e := minf(sqrt(d2[o]), HOLD_M)
			if t > land[i] + (land[i + 1] - land[i]) * (p - float(i)):
				e = -e
			var b := o * T_N
			var st := maxi(near[o], 0)
			tab[b + T_EDGE] = e
			tab[b + T_BEACH + kinds[st]] = 1.0
			tab[b + T_HIGH] = highs[st]
	# the arms and the islands, each in its own neighbourhood
	for a: PackedFloat32Array in arms:
		for k in range(0, a.size() - 3, 3):
			_stamp(tab, x0, z0, nx, nz, a, k)
	for k in range(0, isles.size(), 5):
		_isle(tab, x0, z0, nx, nz, isles, k)
	# one kind passes into the next over some fifty metres
	for _pass in 3:
		for axis in 2:
			var step := T_N if axis == 0 else nx * T_N
			for q in range(T_BEACH, T_LAND):
				for j in range(0 if axis == 0 else 1, nz if axis == 0 else nz - 1):
					var prev := tab[(j * nx) * T_N + q] if axis == 0 else 0.0
					for c in range(1 if axis == 0 else 0, nx - 1 if axis == 0 else nx):
						var b := (j * nx + c) * T_N + q
						if axis == 0:
							var now := tab[b]
							tab[b] = 0.25 * prev + 0.5 * now + 0.25 * tab[b + step]
							prev = now
						else:
							tab[b] = (tab[b - step] + 2.0 * tab[b] + tab[b + step]) * 0.25
	for o in nx * nz:                                          # shares of a whole again
		var b := o * T_N
		var sum := tab[b + T_BEACH] + tab[b + T_CLIFF] + tab[b + T_MARSH] + tab[b + T_FJORD]
		for f in FORMS:
			tab[b + T_BEACH + f] = tab[b + T_BEACH + f] / sum
	var g := PackedFloat32Array()
	g.resize(G_N)
	g[G_LEVEL] = float(rec["level"])
	g[G_X0] = x0
	g[G_Z0] = z0
	g[G_CELL] = CELL_M
	g[G_NX] = float(nx)
	g[G_NZ] = float(nz)
	g[G_HOT] = 1.0 if bool(rec["hot"]) else 0.0
	g[G_SEED] = float(rec["seed"])
	return {"num": g, "tab": tab}


static func _with_landings(bare: Dictionary, ls: PackedFloat32Array) -> Dictionary:
	var g: PackedFloat32Array = bare["num"]
	var tab: PackedFloat32Array = bare["tab"]
	var x0 := float(g[G_X0])
	var z0 := float(g[G_Z0])
	var nx := int(g[G_NX])
	var nz := int(g[G_NZ])
	# the landings, from a few strokes out up into the land
	for k in range(0, ls.size(), 5):
		var ax := ls[k] - ls[k + 2] * 12.0
		var az := ls[k + 1] - ls[k + 3] * 12.0
		var bx := ls[k] + ls[k + 2] * ls[k + 4]
		var bz := ls[k + 1] + ls[k + 3] * ls[k + 4]
		for j in range(maxi(int((minf(az, bz) - 14.0 - z0) / CELL_M), 0), mini(int((maxf(az, bz) + 14.0 - z0) / CELL_M) + 2, nz)):
			for c in range(maxi(int((minf(ax, bx) - 14.0 - x0) / CELL_M), 0), mini(int((maxf(ax, bx) + 14.0 - x0) / CELL_M) + 2, nx)):
				var b := (j * nx + c) * T_N
				tab[b + T_LAND] = maxf(tab[b + T_LAND], 1.0 - _ss(4.5, 13.0, sqrt(_seg2(x0 + float(c) * CELL_M, z0 + float(j) * CELL_M, ax, az, bx, bz))))
	return {"num": g, "tab": tab}


## The same grid with other landings (RegionDesign._end_landings: some end sooner, some are gone).
static func landed_anew(num: PackedFloat32Array, tab: PackedFloat32Array, ls: PackedFloat32Array) -> PackedFloat32Array:
	var clean := tab.duplicate()
	for b in range(T_LAND, clean.size(), T_N):
		clean[b] = 0.0
	return _with_landings({"num": num, "tab": clean}, ls)["tab"]


static func _seg2(x: float, z: float, ax: float, az: float, bx: float, bz: float) -> float:
	var ex := bx - ax
	var ez := bz - az
	var t := clampf(((x - ax) * ex + (z - az) * ez) / maxf(ex * ex + ez * ez, 0.0001), 0.0, 1.0)
	var qx := x - ax - ex * t
	var qz := z - az - ez * t
	return qx * qx + qz * qz


## An arm's piece `k`: the water within its half width, and its own steep land about it.
static func _stamp(tab: PackedFloat32Array, x0: float, z0: float, nx: int, nz: int, a: PackedFloat32Array, k: int) -> void:
	var ax := a[k]
	var az := a[k + 1]
	var bx := a[k + 3]
	var bz := a[k + 4]
	var far := 230.0
	for j in range(maxi(int((minf(az, bz) - far - z0) / CELL_M), 0), mini(int((maxf(az, bz) + far - z0) / CELL_M) + 2, nz)):
		var z := z0 + float(j) * CELL_M
		for c in range(maxi(int((minf(ax, bx) - far - x0) / CELL_M), 0), mini(int((maxf(ax, bx) + far - x0) / CELL_M) + 2, nx)):
			var x := x0 + float(c) * CELL_M
			var b := (j * nx + c) * T_N
			var e := sqrt(_seg2(x, z, ax, az, bx, bz)) - a[k + 2]
			if e < tab[b + T_EDGE]:
				tab[b + T_EDGE] = e
				for f in FORMS:
					tab[b + T_BEACH + f] = 1.0 if f == FJORD else 0.0
				tab[b + T_HIGH] = 27.0


## An island: a round of rock and turf, longer than wide, never tied to the land.
static func _isle(tab: PackedFloat32Array, x0: float, z0: float, nx: int, nz: int, isles: PackedFloat32Array, k: int) -> void:
	var r := isles[k + 2]
	var flat := isles[k + 3]
	var far := r + 130.0
	for j in range(maxi(int((isles[k + 1] - far - z0) / CELL_M), 0), mini(int((isles[k + 1] + far - z0) / CELL_M) + 2, nz)):
		for c in range(maxi(int((isles[k] - far - x0) / CELL_M), 0), mini(int((isles[k] + far - x0) / CELL_M) + 2, nx)):
			var dx := x0 + float(c) * CELL_M - isles[k]
			var dz := (z0 + float(j) * CELL_M - isles[k + 1]) / flat
			var b := (j * nx + c) * T_N
			# Twenty metres of water stay between it and the land, and its own shore runs along them: it was cut off there in a wall.
			var e := minf((r - sqrt(dx * dx + dz * dz)) * flat, -tab[b + T_EDGE] - 20.0)
			if e > tab[b + T_EDGE]:
				tab[b + T_EDGE] = e
				tab[b + T_BEACH] = 0.35
				tab[b + T_CLIFF] = 0.65
				tab[b + T_MARSH] = 0.0
				tab[b + T_FJORD] = 0.0
				tab[b + T_HIGH] = isles[k + 4]


static func _q(v: float) -> float:
	return floorf(v * 65536.0 + 0.5) / 65536.0


## Metres to the shoreline, over land positive, over water negative (as a river's edge); past the grid the shore goes on as it leaves
## it. Fills `form` (T_N numbers) when it has room.
static func edge(g: PackedFloat32Array, tab: PackedFloat32Array, x: float, z: float, form: PackedFloat64Array) -> float:
	var px := (x - g[G_X0]) / g[G_CELL]
	var pz := (z - g[G_Z0]) / g[G_CELL]
	var qx := clampf(px, 0.0, g[G_NX] - 1.001)
	var qz := clampf(pz, 0.0, g[G_NZ] - 1.001)
	var i := int(floorf(qx))
	var j := int(floorf(qz))
	var fx := qx - float(i)
	var fz := qz - float(j)
	var nx := int(g[G_NX])
	var a := (j * nx + i) * T_N
	var b := a + nx * T_N
	for q in T_N:
		var lo := float(tab[a + q]) + (float(tab[a + T_N + q]) - float(tab[a + q])) * fx
		var hi := float(tab[b + q]) + (float(tab[b + T_N + q]) - float(tab[b + q])) * fx
		form[q] = lo + (hi - lo) * fz
	var e := form[T_EDGE]
	var past := maxf(absf(px - qx), absf(pz - qz)) * g[G_CELL]
	if past > 1.0:                                             # out there it only grows: land behind the land, water behind the water
		if e >= HOLD_M - 60.0:
			e += past
		elif e <= -(HOLD_M - 60.0):
			e -= past
	return e


## How much of a fan of scree lies on a fjord's side where the broad noise is `n1` (see `shape`).
static func scree(n1: float) -> float:
	return 1.0 - _ss(0.26, 0.36, n1)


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
		d += (9.0 + 3.0 * (n1 - 0.5) - d) * _ss(90.0, 230.0, s)      # far out one bottom, whatever the shore is
		d += (minf(d, 0.1 + 0.28 * s) - d) * _ss(0.3, 0.65, form[T_LAND])      # at a landing one feels the ground early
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
	var brow := lv
	if form[T_CLIFF] > 0.0:
		var top := form[T_HIGH] * (0.75 + 0.5 * n1)
		# The face: a ledge of rock at the water here and there, slots the sea has cut into it, and where it is not sheer it goes up
		# in shelves some 4.5 m over each other, wide enough to see from the water.
		var slot := (1.0 - _ss(0.05, 0.2, absf(n2 - 0.5))) * _ss(0.38, 0.5, n1)
		var foot := 1.0 + 3.0 * n2 + 5.0 * slot
		var up := maxf(h, lv + top * (1.0 - _ss(30.0, 210.0, e)))
		up = minf(up, lv + top + 5.0 + maxf(e - 6.0, 0.0) * 0.4)
		brow = up
		var ledge := lv + 0.35 + 0.5 * n2
		var shelf := _ss(0.36, 0.52, n1)
		var rise := maxf(up - ledge, 0.0)
		var p := _ss(foot, foot + 2.5 + shelf * rise * 0.6, e)
		var c := rise * p
		var ck := floorf(c / 4.5)
		c += ((ck + _ss(0.45, 0.95, c / 4.5 - ck)) * 4.5 - c) * shelf * (1.0 - _ss(0.85, 1.0, p))
		hs += (ledge + c) * form[T_CLIFF]
	if form[T_MARSH] > 0.0:
		var m := minf(h, lv + 0.3 + e * 0.006 + maxf(e - 90.0, 0.0) * 0.13 + 0.35 * (n2 - 0.4))
		m = maxf(m, lv + 0.12)
		# creeks a stride or two wide, wandering in from the water
		var creek := 1.0 - _ss(0.018, 0.05, absf(n1 - 0.5))
		m -= creek * (1.0 - _ss(60.0, 95.0, e)) * (m - lv + 0.55)
		hs += m * form[T_MARSH]
	if form[T_FJORD] > 0.0:
		var tall := form[T_HIGH] * (0.8 + 0.4 * n1)
		# rock stands in the water here, and there the slope runs down to it: one wall the whole way made a canal of an arm
		var side := lv + 0.4 + tall * _ss(0.0, 64.0, e) + 3.4 * _ss(0.47, 0.62, n1) * _ss(0.5, 2.0 + 5.0 * n2, e)
		# a fan of scree here and there: an even slope from the water up into the hillside
		var fan := scree(n1) * (1.0 - _ss(26.0, 46.0, e))
		side += (lv + 0.3 + 0.52 * e - side) * fan
		var y := maxf(h, lv + (side - lv) * (1.0 - _ss(110.0, 300.0, e)))
		y = minf(y, side + maxf(e - 40.0, 0.0) * 0.5)
		hs += y * form[T_FJORD]
	# A landing: cut down into the rock, and under a cliff heaped up from the water to its brow as well, for there its foot is a level ledge.
	var ramp := lv + 0.1 + 0.55 * e
	var fill := hs + (maxf(hs, minf(ramp, brow)) - hs) * _ss(0.3, 0.6, form[T_CLIFF])
	var cut := minf(fill, ramp)
	# in a fjord the whole slope is laid: the hillside's own benches lie under a mere cut, and the next one's face is a wall
	cut += (minf(ramp, lv + 0.4 + form[T_HIGH] * _ss(0.0, 64.0, e)) - cut) * _ss(0.3, 0.6, form[T_FJORD])
	hs += (cut - hs) * _ss(0.3, 0.65, form[T_LAND])
	var out := h + (hs - h) * riv
	return out + (h - out) * _ss(NEAR_M - 120.0, NEAR_M, e)
