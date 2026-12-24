extends SceneTree
## Gates for a swimmer at the great water (GreatWater alone: a made-up country behind it, no towns, no river's mouth, no game):
##   SL1  a landing at most 80 m from the next along every shore of the country, also up a fjord's arms;
##   SL2  two landings and more on every island.
## A landing is ground no more than a jump over the water (RigActor.LEAP_OVER), at the water's side, from which one walks, never
## steeper than he can stand on, to where the land is 20 m from the water (on an island to its middle): a low ledge under a cliff is
## none. The ground is read on a lattice of a metre. He may go up to WALK_M along the foot of a cliff to the way up.
##   SL0  the measure itself: a shore with a way up cut every 60 m passes, the same shore with a wall along it has no landing.
## godot --headless --path game --script res://world/region/tests/test_shore_landings.gd -- [seeds=N]

const GW := preload("res://world/region/great_water.gd")
const FAR := 80.0                      # m from one landing to the next, at most
const LEAP := 1.0                      # RigActor.LEAP_OVER
const STEEP := 1.0355                  # tan of 46 degrees, RigActor's floor
const WADE := -0.8                     # m of water he still walks in
const IN_M := 20.0                     # so far from the water he is ashore
const WALK_M := 100                    # strides from the landing to there
const HALF := 1280.0
const LEVEL := -1.6
const BAND := Vector2(-6.0, 26.0)
const HERE := 3.0                      # m from a place on the shore line within which its landing is looked for

var fails := 0
var _w := 0                            # the lattice: nodes a side, and its heights over the water (NAN: not near the shore)
var _h := PackedFloat32Array()
var _e := PackedFloat32Array()


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds := 12
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = int(a.trim_prefix("seeds="))
	_self_check()
	for climate: float in [0.0, 9.0, 25.0]:
		var worst := {}                    # form -> [m, seed, where]
		var most := 0.0
		var isles := 0
		var bare := 0
		var bare_at := ""
		var metres := 0.0
		for s in range(1, seeds + 1):
			var m := _measure(_lay(s, climate), s, "")
			metres += float(m["length"])
			for g: Array in m["gaps"]:
				most = maxf(most, float(g[0]))
				if float(g[0]) > float((worst.get(g[2], [0.0]) as Array)[0]):
					worst[g[2]] = [g[0], s, g[1]]
			for i: Array in m["isles"]:
				isles += 1
				if int(i[0]) < 2:
					bare += 1
					bare_at += " seed %d round %s, %d m of shore, %d of them landing: %d;" % [s, i[1], i[2], i[3], i[0]] if bare <= 4 else ""
		var say := ""
		for f: String in worst:
			say += "; %s %.0f m, seed %d at %s" % [f, worst[f][0], worst[f][1], worst[f][2]]
		_ok(metres > 1000.0 and most <= FAR, "SL1 climate %.0f, %d seeds, %.1f km of shore: the longest stretch without a landing %.0f m (%.0f)%s" % [climate, seeds, metres / 1000.0, most, FAR, say])
		_ok(isles > 0 and bare == 0, "SL2 climate %.0f: %d of %d islands have fewer than two landings%s" % [climate, bare, isles, bare_at])
	print("SHORE LANDINGS: %s" % ("all good" if fails == 0 else "%d failed" % fails))
	quit(1 if fails > 0 else 0)


func _self_check() -> void:
	var rec := _lay(1, 0.0)
	var good := _measure(rec, 1, "cuts")
	var bad := _measure(rec, 1, "wall")
	var far := 0.0
	var fewest := 99
	for g: Array in good["gaps"]:
		far = maxf(far, float(g[0]))
		if float(g[0]) > FAR:
			print("     %.0f m at %s, %s" % g)
	for i: Array in good["isles"]:
		fewest = mini(fewest, int(i[0]))
	_ok(far <= FAR and fewest >= 2 and fewest < 99, "SL0 planted: with a way up every 60 m the longest stretch is %.0f m, the fewest on an island %d" % [far, fewest])
	_ok(int(bad["landings"]) == 0, "SL0 planted: behind a wall there is no landing (%d)" % int(bad["landings"]))


func _lay(s: int, climate: float) -> Dictionary:
	var high := func(x: float, z: float) -> float: return _country(x, z, s)
	return GW.lay(s, HALF, 256.0, climate, Vector2(40.0, 850.0), LEVEL, high)


static func _country(x: float, z: float, s: int) -> float:
	return 2.0 + 26.0 * ValleyLandscapeBuilder._vnoise(x * 0.004, z * 0.004, s)


## {gaps: [[m, where, form]...], isles: [[landings, where]...], length, landings} of a country's shores.
func _measure(rec: Dictionary, s: int, plant: String) -> Dictionary:
	var f := GW.field(rec)
	var g: PackedFloat32Array = f["num"]
	var tab: PackedFloat32Array = f["tab"]
	_ground(g, tab, s)
	var lines := _lines(g, tab)
	if plant == "cuts":
		_cut(g, tab, lines)
	elif plant == "wall":
		for o in _h.size():
			if _e[o] > 1.0 and _e[o] < 4.0:
				_h[o] += 6.0
	var land := _landings()
	var form := PackedFloat64Array()
	form.resize(GW.T_N)
	var out := {"gaps": [], "isles": [], "length": 0.0, "landings": 0}
	for row: Array in lines:
		var line: PackedVector2Array = row[0]
		var ring: bool = row[1]
		var island: bool = row[2]
		var n := line.size()
		var is_landing := PackedByteArray()
		is_landing.resize(n)
		var got := 0
		for i in n:
			is_landing[i] = 1 if _near(land, line[i]) else 0
			got += is_landing[i]
		out["length"] = float(out["length"]) + float(n)
		out["landings"] = int(out["landings"]) + got
		# the stretches between, a metre a place; round a ring from a landing on
		var first := maxi(is_landing.find(1), 0) if ring else 0
		var runs := 0
		var gap := 0
		var before := 0
		for k in n + 1:
			var i := (first + k) % n
			var here := int(is_landing[i]) if k < n else 1
			if here == 1:
				if gap > 0:
					var mid := line[(first + k - 1 - gap / 2) % n]
					GW.edge(g, tab, mid.x, mid.y, form)
					var best := 0
					for q in GW.FORMS:
						if form[GW.T_BEACH + q] > form[GW.T_BEACH + best]:
							best = q
					(out["gaps"] as Array).append([float(gap), mid.round(), "island" if island else GW.FORM_NAMES[best]])
				gap = 0
				if before == 0 and k < n:
					runs += 1
			else:
				gap += 1
			before = here
		if island:
			var mid := Vector2.ZERO
			for p: Vector2 in line:
				mid += p / float(n)
			(out["isles"] as Array).append([maxi(maxi(runs, got / 20), 2 if got == n else 0), mid.round(), n, got])     # (a strand of 40 m is two, and so is a skerry one can land on all round)
	return out


## The heights of the ground near the shore, over the water.
func _ground(g: PackedFloat32Array, tab: PackedFloat32Array, s: int) -> void:
	_w = int(HALF * 2.0) + 1
	_h.resize(_w * _w)
	_h.fill(NAN)
	_e.resize(_w * _w)
	_e.fill(NAN)
	var form := PackedFloat64Array()
	form.resize(GW.T_N)
	var nx := int(g[GW.G_NX])
	var nz := int(g[GW.G_NZ])
	var cell := int(g[GW.G_CELL])
	for j in nz - 1:
		for i in nx - 1:
			var lo := INF
			var hi := -INF
			for o: int in [j * nx + i, j * nx + i + 1, (j + 1) * nx + i, (j + 1) * nx + i + 1]:
				lo = minf(lo, tab[o * GW.T_N])
				hi = maxf(hi, tab[o * GW.T_N])
			if hi < BAND.x or lo > BAND.y:
				continue
			for b in cell:
				var z := g[GW.G_Z0] + float(j * cell + b)
				var c := int(z + HALF)
				if c < 0 or c >= _w:
					continue
				for a in cell:
					var x := g[GW.G_X0] + float(i * cell + a)
					var r := int(x + HALF)
					if r < 0 or r >= _w:
						continue
					var e := GW.edge(g, tab, x, z, form)
					if e < BAND.x or e > BAND.y:
						continue
					var o := c * _w + r
					_e[o] = e
					_h[o] = GW.shape(g, form, LEVEL + _country(x, z, s), e, ValleyLandscapeBuilder._vnoise(x * 0.022 + 6.1, z * 0.022 - 2.9, s + 601),
							ValleyLandscapeBuilder._vnoise(x * 0.09 - 4.4, z * 0.09 + 1.3, s + 603), 1.0) - LEVEL


## Every shore line in the country, a place a metre: [places, whether it is a ring, whether that is an island]. The land is to one side.
func _lines(g: PackedFloat32Array, tab: PackedFloat32Array) -> Array:
	var nx := int(g[GW.G_NX])
	var nz := int(g[GW.G_NZ])
	var cell := float(g[GW.G_CELL])
	var next := {}                        # a crossing of the grid's lines -> the next one along the shore
	var at := {}
	for j in nz - 1:
		for i in nx - 1:
			var c := Vector2(g[GW.G_X0] + i * cell, g[GW.G_Z0] + j * cell)
			if maxf(absf(c.x), absf(c.y)) > HALF - cell - 1.0:
				continue
			var e := [tab[(j * nx + i) * GW.T_N], tab[(j * nx + i + 1) * GW.T_N], tab[((j + 1) * nx + i + 1) * GW.T_N], tab[((j + 1) * nx + i) * GW.T_N]]
			var keys := [(j * nx + i) * 2, (j * nx + i + 1) * 2 + 1, ((j + 1) * nx + i) * 2, (j * nx + i) * 2 + 1]
			var to := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
			for k in 4:
				if e[k] > 0.0 or e[(k + 1) % 4] <= 0.0:
					continue
				at[keys[k]] = c + (to[k] as Vector2).lerp(to[(k + 1) % 4], e[k] / (e[k] - e[(k + 1) % 4])) * cell
				for m in range(1, 4):              # from where the round comes ashore to where it leaves it
					var q := (k + m) % 4
					if e[q] > 0.0 and e[(q + 1) % 4] <= 0.0:
						next[keys[k]] = keys[q]
						at[keys[q]] = c + (to[q] as Vector2).lerp(to[(q + 1) % 4], e[q] / (e[q] - e[(q + 1) % 4])) * cell
						break
	var ends := {}
	for k: int in next:
		ends[next[k]] = true
	var starts: Array = next.keys().filter(func(k: int) -> bool: return not ends.has(k))
	starts.append_array(next.keys())
	var out: Array = []
	var done := {}
	for s: int in starts:
		if done.has(s) or not next.has(s):
			continue
		var pts := PackedVector2Array([at[s]])
		var k := s
		while next.has(k) and not done.has(k):
			done[k] = true
			k = next[k]
			pts.append(at[k])
		var ring := k == s
		var area := 0.0
		for i in pts.size() - 1:
			area += pts[i].cross(pts[i + 1])
		var line := PackedVector2Array()
		var left := 0.0
		for i in pts.size() - 1:
			var long := pts[i].distance_to(pts[i + 1])
			while left < long:
				line.append(pts[i].lerp(pts[i + 1], left / long))
				left += 1.0
			left -= long
		if line.size() >= 20:
			out.append([line, ring, ring and area < 0.0])
	return out


## The lattice's squares at the water's side from which one comes ashore (a square by its first node): the way is sought from the land
## down to the water, over squares no steeper than he can stand on, whichever way he crosses them.
func _landings() -> PackedByteArray:
	var steps := PackedInt32Array()            # -2 no way over it, -1 not reached, else strides from the land
	steps.resize(_h.size())
	steps.fill(-2)
	var open := PackedInt32Array()
	for z in _w - 1:
		for x in _w - 1:
			var o := z * _w + x
			var a := _h[o]
			var b := _h[o + 1]
			var c := _h[o + _w]
			var d := _h[o + _w + 1]
			if is_nan(a) or is_nan(b) or is_nan(c) or is_nan(d) or minf(minf(a, b), minf(c, d)) < WADE:
				continue
			if Vector2(b - a + d - c, c - a + d - b).length() * 0.5 > STEEP:
				continue
			steps[o] = -1
			var goal := _e[o] >= IN_M
			if not goal and _e[o] > 5.0:                  # the middle of narrow land: the water comes nearer to both sides
				for n: int in [4, 4 * _w, 4 * _w + 4, 4 * _w - 4]:
					if o - n >= 0 and o + n < _e.size() and _e[o] - _e[o + n] > 1.5 and _e[o] - _e[o - n] > 1.5:
						goal = true
			if goal:
				steps[o] = 0
				open.append(o)
	_islets(steps, open)
	var head := 0
	while head < open.size():
		var o := open[head]
		head += 1
		if steps[o] >= WALK_M:
			continue
		for n: int in [1, -1, _w, -_w]:
			if o + n >= 0 and o + n < steps.size() and steps[o + n] == -1:
				steps[o + n] = steps[o] + 1
				open.append(o + n)
	var out := PackedByteArray()
	out.resize(_h.size())
	for o: int in open:
		if _h[o] > LEAP or _e[o] > 8.0:
			continue
		for n: int in [0, 1, _w, _w + 1, -1, -_w, -_w - 1, 2, _w + 2, 2 * _w, 2 * _w + 1]:
			if o + n >= 0 and o + n < _h.size() and _h[o + n] < 0.02:
				out[o] = 1
	return out


## Land with no such middle, for it is all narrower than that (an islet of thirty metres): its middle is what lies furthest from the
## water, where he can stand on it.
func _islets(steps: PackedInt32Array, open: PackedInt32Array) -> void:
	var been := PackedByteArray()
	been.resize(_e.size())
	for s in steps.size():
		if steps[s] != -1 or been[s] == 1 or not _e[s] > 0.0:
			continue
		var land := PackedInt32Array([s])
		been[s] = 1
		var most := 0.0
		var whole := true                             # (false: it is a corner of larger land)
		var k := 0
		while k < land.size() and whole:
			var o := land[k]
			k += 1
			most = maxf(most, _e[o])
			whole = steps[o] != 0 and _e[o] < IN_M
			for n: int in [1, -1, _w, -_w]:
				if o + n < 0 or o + n >= _e.size() or not _e[o + n] > 0.0:
					continue
				if been[o + n] == 0:
					been[o + n] = 1
					land.append(o + n)
				elif been[o + n] == 2:
					whole = false
		for o: int in land:
			been[o] = 1 if whole else 2
			if whole and most >= 1.0 and steps[o] == -1 and _e[o] >= most * 0.9:
				steps[o] = 0
				open.append(o)


func _near(land: PackedByteArray, p: Vector2) -> bool:
	for z in range(int(ceilf(p.y + HALF - HERE)), int(floorf(p.y + HALF + HERE)) + 1):
		for x in range(int(ceilf(p.x + HALF - HERE)), int(floorf(p.x + HALF + HERE)) + 1):
			if x >= 0 and z >= 0 and x < _w and z < _w and land[z * _w + x] == 1:
				return true
	return false


## The planted cure: a way up, 6 m wide and 26 degrees steep, every 60 m of shore (four on an island).
func _cut(g: PackedFloat32Array, tab: PackedFloat32Array, lines: Array) -> void:
	var form := PackedFloat64Array()
	form.resize(GW.T_N)
	for row: Array in lines:
		var line: PackedVector2Array = row[0]
		var apart := mini(60, maxi(line.size() / 4, 10))
		for i in range(0, line.size(), apart):
			var p := line[i]
			var n := Vector2(GW.edge(g, tab, p.x + 2.0, p.y, form) - GW.edge(g, tab, p.x - 2.0, p.y, form),
					GW.edge(g, tab, p.x, p.y + 2.0, form) - GW.edge(g, tab, p.x, p.y - 2.0, form)).normalized()
			for a in range(-1, 36):
				for b in range(-4, 5):
					var q := p + n * float(a) + n.orthogonal() * float(b)
					var o := int(roundf(q.y + HALF)) * _w + int(roundf(q.x + HALF))
					if q.x > -HALF and q.x < HALF and q.y > -HALF and q.y < HALF and not is_nan(_h[o]) and _e[o] > 0.0:
						_h[o] = 0.3 + 0.5 * _e[o]
