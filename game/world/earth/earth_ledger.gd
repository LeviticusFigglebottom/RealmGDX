class_name EarthLedger
extends RefCounted
## Every cell of ground that a hand has changed, and nothing else (lane DG). Main thread only; workers get a copy
## (`plot_copy`). A cell is a 0.25 m cube on the world's own grid (VoxelTerrainField's), so it means the same in
## Belorgard and on every page of the country, loaded or not.
##
## Edits lie by plot (8 m x 8 m, 32 x 32 columns). In a save a plot is a string of runs, about a byte a cell.

const CELL := 0.25
const PLOT := 32                      # cells a side
const PLOT_M := 8.0
const Y0 := 2048
const Y_MAX := 4095
const FORMAT := 1

var seed_val := 1
## (x, z) in metres -> VoxelTerrainField or null. A column with no field answers from `height_fn`.
var field_fn := Callable()
var height_fn := Callable()           # (x, z) -> float, the ground's height where no field is built yet
var plots := {}                       # Vector2i -> {int key: int material}
var tops := {}                        # Vector2i column -> int: first air cell above the highest ground open to the sky
var _has_tops := false                # fast check under _lock updates: zero mutex lock when no column is altered
var _top_plots := {}                  # Vector2i plot (8 m) -> int count of altered columns (main thread reads)
var _top_x0 := INF                    # world-metre AABB of all altered columns (main thread reads)
var _top_x1 := -INF
var _top_z0 := INF
var _top_z1 := -INF
## Rises whenever the ground's height changes anywhere, in any ledger: whoever keeps a height keeps this beside it.
static var ground_rev := 0            # op_lint: static ok, a count that only rises
var _top_ver := 0                     # bumped whenever _top_plots gains/loses a plot or resets
var count := 0
var lodes := {}                       # Vector2i plot -> Array[EarthLode]: the ore bodies near it (set_lodes)
var live := {}                        # Vector2i plot -> EarthSnap: what plot_copy hands out, kept up to date cell by cell
var outcrop := {}                     # Vector2i column -> true: a lode lies bare there
const NONE := -(1 << 30)
var _lock := Mutex.new()              # over `tops`: walkers' workers ask for the ground's height while a hand changes it


static func cell_of(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CELL), floori(p.y / CELL), floori(p.z / CELL))


static func centre(c: Vector3i) -> Vector3:
	return (Vector3(c) + Vector3(0.5, 0.5, 0.5)) * CELL


static func plot_of(cx: int, cz: int) -> Vector2i:
	return Vector2i(cx >> 5, cz >> 5)


static func key_of(cx: int, cy: int, cz: int) -> int:
	return ((cy + Y0) << 10) | ((cz & 31) << 5) | (cx & 31)


static func cell_of_key(p: Vector2i, k: int) -> Vector3i:
	return Vector3i(p.x * PLOT + (k & 31), (k >> 10) - Y0, p.y * PLOT + ((k >> 5) & 31))


func _field(cx: int, cz: int) -> VoxelTerrainField:
	return field_fn.call((float(cx) + 0.5) * CELL, (float(cz) + 0.5) * CELL) as VoxelTerrainField if field_fn.is_valid() else null


## The natural ground's height (cells: the first air cell) and material in a column.
func base_top(cx: int, cz: int) -> int:
	var f := _field(cx, cz)
	if is_instance_valid(f):
		return f.cell_h(cx - roundi(f.x0 / CELL), cz - roundi(f.z0 / CELL))
	return roundi(float(height_fn.call((float(cx) + 0.5) * CELL, (float(cz) + 0.5) * CELL)) / CELL) if height_fn.is_valid() else 0


func base_mat(cx: int, cz: int) -> int:
	var f := _field(cx, cz)
	return f.cell_m(cx - roundi(f.x0 / CELL), cz - roundi(f.z0 / CELL)) >> 2 if f != null else 0


func natural(c: Vector3i) -> int:
	return EarthStrata.natural(c.x, c.y, c.z, base_top(c.x, c.z), base_mat(c.x, c.z), seed_val, lodes_near(plot_of(c.x, c.z)))


static var _none: Array[EarthLode] = []   # op_lint: static ok, empty for good

func lodes_near(p: Vector2i) -> Array[EarthLode]:
	var l: Variant = lodes.get(p)
	return l as Array[EarthLode] if l != null else _none


## The ore bodies of this world, before the first cell is changed or read back.
func set_lodes(all: Array[EarthLode]) -> void:
	lodes = {}
	outcrop = {}
	live = {}
	for l: EarthLode in all:
		for p: Vector2i in l.plots():
			for q in 9:                         # a plot's copy has a ring of its neighbours' cells
				var r := p + Vector2i(q % 3 - 1, q / 3 - 1)
				var at: Array[EarthLode] = lodes_near(r).duplicate()
				if not at.has(l):
					at.append(l)
				lodes[r] = at
		for z in range(floori(l.c.z - l.reach), ceili(l.c.z + l.reach) + 1):
			for x in range(floori(l.c.x - l.reach), ceili(l.c.x + l.reach) + 1):
				if l.at(x, base_top(x, z) - 1, z) > 0:
					outcrop[Vector2i(x, z)] = true


func material(c: Vector3i) -> int:
	var pl: Variant = plots.get(plot_of(c.x, c.z))
	if pl is Dictionary:
		var m: int = (pl as Dictionary).get(key_of(c.x, c.y, c.z), -1)
		if m >= 0:
			return m
	return natural(c)


func solid(c: Vector3i) -> bool:
	var pl: Variant = plots.get(plot_of(c.x, c.z))
	if pl is Dictionary:
		var m: int = (pl as Dictionary).get(key_of(c.x, c.y, c.z), -1)
		if m >= 0:
			return m != EarthStrata.AIR
	return c.y < base_top(c.x, c.z)


## Sets a cell. A cell put back as nature had it is forgotten, so filling a hole makes the save small again.
func set_cell(c: Vector3i, m: int) -> bool:
	if c.y < -Y0 or c.y > Y_MAX - Y0 or m < 0 or m > EarthStrata.MAX_ID or material(c) == m:
		return false
	var p := plot_of(c.x, c.z)
	var k := key_of(c.x, c.y, c.z)
	var pl: Dictionary = plots.get(p, {})
	var back := natural(c) == m
	if back:
		if pl.erase(k):
			count -= 1
		if pl.is_empty():
			plots.erase(p)
	else:
		if not pl.has(k):
			count += 1
		pl[k] = m
		plots[p] = pl
	_retop(c.x, c.z)
	if not live.is_empty():
		_to_live(c, -1 if back else m)
	return true


## First air cell above the highest ground open to the sky.
func top(cx: int, cz: int) -> int:
	var t := changed_top(cx, cz)
	return t if t > NONE else base_top(cx, cz)


## `top` where a hand has changed it, else NONE. Any thread may ask.
func changed_top(cx: int, cz: int) -> int:
	if not _has_tops:
		return NONE
	_lock.lock()
	var t: int = tops.get(Vector2i(cx, cz), NONE)
	_lock.unlock()
	return t


## True where the ground's surface is no longer nature's (a tunnel under whole turf does not count).
func altered(cx: int, cz: int) -> bool:
	return _has_tops and tops.has(Vector2i(cx, cz))


## Main thread: true when no altered column lies in the 8 m plot containing world point (x, z).
func clear_at(x: float, z: float) -> bool:
	if not _has_tops:
		return true
	if x < _top_x0 or x > _top_x1 or z < _top_z0 or z > _top_z1:
		return true
	return not _top_plots.has(Vector2i(floori(x * 0.125), floori(z * 0.125)))


## Main thread: exact L-inf clearance (metres) from (px, pz) to the nearest altered 8 m plot (INF when none).
## Returns >= need_r immediately when outside the global altered AABB by more than need_r.
func clearance_from(px: float, pz: float, need_r: float) -> float:
	if not _has_tops:
		return INF
	var d_aabb := maxf(maxf(_top_x0 - px, px - _top_x1), maxf(_top_z0 - pz, pz - _top_z1))
	if d_aabb > need_r:
		return d_aabb
	var best := INF
	for p: Vector2i in _top_plots:
		var x0 := float(p.x) * PLOT_M
		var z0 := float(p.y) * PLOT_M
		var d := maxf(maxf(x0 - px, px - (x0 + PLOT_M)), maxf(z0 - pz, pz - (z0 + PLOT_M)))
		if d < best:
			best = d
			if best <= 0.0:
				return best
	return best


func _retop(cx: int, cz: int) -> void:
	var col := Vector2i(cx, cz)
	var bt := base_top(cx, cz)
	var pl: Dictionary = plots.get(plot_of(cx, cz), {})
	var y := bt - 1
	var up := 0                           # placed blocks above nature's top: look a little way up, past gaps
	while up < 48:
		var m: int = pl.get(key_of(cx, bt + up, cz), 0)
		if m != 0:
			y = bt + up
		up += 1
	while y > -Y0:
		var m2: int = pl.get(key_of(cx, y, cz), -1)
		if m2 > 0 or (m2 < 0 and y < bt):
			break
		y -= 1
	# A block set down in the place of nature's own top cell is an altered surface too.
	var whole := y + 1 == bt and not pl.has(key_of(cx, bt - 1, cz))
	var p := plot_of(cx, cz)
	_lock.lock()
	var had := tops.has(col)
	if whole:
		if had:
			tops.erase(col)
			var cnt := int(_top_plots.get(p, 0)) - 1
			if cnt <= 0:
				_top_plots.erase(p)
				_top_ver += 1
			else:
				_top_plots[p] = cnt
			if tops.is_empty():
				_top_x0 = INF
				_top_x1 = -INF
				_top_z0 = INF
				_top_z1 = -INF
	else:
		tops[col] = y + 1
		if not had:
			var cnt2 := int(_top_plots.get(p, 0))
			if cnt2 == 0:
				_top_ver += 1
			_top_plots[p] = cnt2 + 1
			var wx0 := float(cx) * CELL
			var wz0 := float(cz) * CELL
			_top_x0 = minf(_top_x0, wx0)
			_top_x1 = maxf(_top_x1, wx0 + CELL)
			_top_z0 = minf(_top_z0, wz0)
			_top_z1 = maxf(_top_z1, wz0 + CELL)
	_has_tops = not tops.is_empty()
	ground_rev += 1
	_lock.unlock()


func retop_all() -> void:
	live.clear()
	_lock.lock()
	tops.clear()
	_top_plots.clear()
	_top_x0 = INF
	_top_x1 = -INF
	_top_z0 = INF
	_top_z1 = -INF
	_top_ver += 1
	ground_rev += 1
	_has_tops = false
	_lock.unlock()
	count = 0
	for p: Vector2i in plots:
		var cols := {}
		for k: int in plots[p]:
			cols[k & 1023] = true
			count += 1
		for c: int in cols:
			_retop(p.x * PLOT + (c & 31), p.y * PLOT + (c >> 5))


# ------------------------------------------------------------------ the save

static func _put(out: PackedByteArray, v: int) -> void:
	while v >= 128:
		out.push_back((v & 127) | 128)
		v >>= 7
	out.push_back(v)


## {"format", "plots": [[x, z, runs as base64]]}. Runs go along x, then z, then up: skip, length * 32 + material.
func to_dict() -> Dictionary:
	var rows: Array = []
	var ps := plots.keys()
	ps.sort()
	for p: Vector2i in ps:
		var ks: Array = (plots[p] as Dictionary).keys()
		ks.sort()
		var out := PackedByteArray()
		var at := 0
		var i := 0
		while i < ks.size():
			var k0: int = ks[i]
			var m: int = plots[p][k0]
			var n := 1
			while i + n < ks.size() and int(ks[i + n]) == k0 + n and int(plots[p][ks[i + n]]) == m:
				n += 1
			_put(out, k0 - at)
			_put(out, n * 32 + m)
			at = k0 + n
			i += n
		rows.append([p.x, p.y, Marshalls.raw_to_base64(out)])
	return {"format": FORMAT, "plots": rows}


## Reads what `to_dict` wrote. "" or what is wrong with it; a refused record leaves the ledger as it was.
func from_dict(d: Dictionary) -> String:
	if int(d.get("format", 0)) != FORMAT:
		return "unknown format"
	if not (d.get("plots") is Array):
		return "no plots"
	var got := {}
	for row: Variant in d["plots"]:
		if not (row is Array) or (row as Array).size() != 3 or not (row[2] is String):
			return "a plot is not a row"
		var p := Vector2i(int(row[0]), int(row[1]))
		if got.has(p):
			return "a plot stands twice"
		var raw := Marshalls.base64_to_raw(row[2])
		var pl := {}
		var at := 0
		var i := 0
		while i < raw.size():
			var vals: Array[int] = [0, 0]
			for q in 2:
				var sh := 0
				while true:
					if i >= raw.size() or sh > 28:
						return "a run is cut short"
					var b := raw[i]
					i += 1
					vals[q] |= (b & 127) << sh
					sh += 7
					if b < 128:
						break
			var n := vals[1] >> 5
			var m := vals[1] & 31
			at += vals[0]
			if n < 1 or m > EarthStrata.MAX_ID or at + n > (Y_MAX + 1) << 10:
				return "a run is out of bounds"
			for q in n:
				pl[at + q] = m
			at += n
		if pl.is_empty():
			return "an empty plot"
		got[p] = pl
	plots = got
	retop_all()
	return ""


# ------------------------------------------------------------------ for the workers

## All a worker needs to mesh plot `p`: the natural columns and the edits of the plot and one cell round it, on a
## 34 x 34 grid. Nothing in it is shared with the ledger. The first copy of a plot reads its edits; from then on `live`
## holds them and every change is written there too, so a copy costs the main thread one duplicate however much is dug.
## Nature's columns are read once, by the worker itself (EarthSnap.fill) where the plot and its ring lie on one field.
func plot_copy(p: Vector2i, whole := true) -> EarthSnap:
	const W := EarthSnap.W
	if not live.has(p):
		live[p] = _read_plot(p)
	var l: EarthSnap = live[p]
	var s := EarthSnap.new()
	s.plot = p
	s.seed_val = seed_val
	s.lodes = lodes_near(p)
	s.e = l.e.duplicate()
	s.t = l.t
	if l.h.is_empty():
		var ox := p.x * PLOT - 1
		var oz := p.y * PLOT - 1
		var f := _field(ox, oz)
		if f != null and f == _field(ox + W - 1, oz) and f == _field(ox, oz + W - 1) and f == _field(ox + W - 1, oz + W - 1):
			s.field = f
			if whole:
				s.fill()
		else:
			s.h.resize(W * W)
			s.m.resize(W * W)
			s.r.resize(W * W)
			s.b.resize((W + 1) * (W + 1))
			s.b.fill(NAN)
			s.n.resize(17 * 17)
			for j in W:
				for i in W:
					s.h[j * W + i] = base_top(ox + i, oz + j)
					var g := _field(ox + i, oz + j)
					if g != null:
						var gi := ox + i - roundi(g.x0 / CELL)
						var gj := oz + j - roundi(g.z0 / CELL)
						s.m[j * W + i] = g.cell_m(gi, gj)
						if not g.bends.is_empty() and g.cell_bends(gi, gj):
							s.slope(g, i, j, gi - i, gj - j)
						if i > 0 and j > 0 and (i & 1) == 1 and (j & 1) == 1:
							s.n[(j >> 1) * 17 + (i >> 1)] = g.node_height(gi / 2, gj / 2)
			s.bare()
	else:
		s.h = l.h
		s.m = l.m
		s.o = l.o
		s.n = l.n
		s.b = l.b
		s.r = l.r
	return s


func _read_plot(p: Vector2i) -> EarthSnap:
	const W := EarthSnap.W
	var s := EarthSnap.new()
	s.t.resize(W * W)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var q := p + Vector2i(dx, dz)
			if not plots.has(q):
				continue
			var pl: Dictionary = plots[q]
			for k2: int in pl:
				var i2 := (k2 & 31) + dx * PLOT + 1
				var j2 := ((k2 >> 5) & 31) + dz * PLOT + 1
				if i2 < 0 or j2 < 0 or i2 >= W or j2 >= W:
					continue
				s.e[((k2 >> 10) << 12) | (j2 << 6) | i2] = pl[k2]
				if tops.has(Vector2i(q.x * PLOT + (k2 & 31), q.y * PLOT + ((k2 >> 5) & 31))):
					s.t[j2 * W + i2] = 1
	return s


## A changed cell in every live copy it lies in (its plot's, and a neighbour's ring). `m` -1: nature's again.
func _to_live(c: Vector3i, m: int) -> void:
	const W := EarthSnap.W
	for dz: int in [-1, 1]:
		for dx: int in [-1, 1]:
			var p := plot_of(c.x + dx, c.z + dz)
			var s: EarthSnap = live.get(p)
			if s == null:
				continue
			var i := c.x - p.x * PLOT + 1
			var j := c.z - p.y * PLOT + 1
			var k := ((c.y + Y0) << 12) | (j << 6) | i
			if m < 0:
				s.e.erase(k)
			else:
				s.e[k] = m
			s.t[j * W + i] = 1 if tops.has(Vector2i(c.x, c.z)) else 0


## Nature's part of a plot a worker has read, for the next copy.
func keep_base(s: EarthSnap) -> void:
	var l: EarthSnap = live.get(s.plot)
	if l != null and l.h.is_empty():
		l.h = s.h
		l.m = s.m
		l.o = s.o
		l.n = s.n
		l.b = s.b
		l.r = s.r
