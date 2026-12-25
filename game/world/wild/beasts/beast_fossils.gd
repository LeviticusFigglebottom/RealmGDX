extends "res://world/wild/beasts/beast_dens.gd"
## The fossil bed: a hill of old sea floor the weather has broken open, its beds lying clean one on another, and the thing in it that nobody
## has seen alive: half of it still in the rock. Which hill, which beast and which way it lies fall by the seed.

const BED_ROLES := ["bedrust", "bedcream", "bedslate", "bedochre", "beddust", "beddark", "bedcream", "bedrose", "bedslate"]


## The beds of this hill up to `high`. The one the beast lies in is pale and thick; soft ones between are worn back.
func _sea_beds(high: float) -> Array:
	var out: Array = [[rr(0.42, 0.62), "bedrust", 0.06], [rr(0.16, 0.26), "beddark", -0.10]]
	# the pale one is many summers of silt: thin darker leaves run through it, and through behind the bones
	for w: Array in [[0.40, "bedcream", 0.10], [0.07, "bedochre", 0.09], [0.46, "bedcream", 0.12], [0.10, "bedslate", 0.08], [0.30, "bedcream", 0.11], [0.06, "bedrust", 0.09], [0.26, "bedcream", 0.10]]:
		out.append([float(w[0]) * rr(0.85, 1.12), w[1], w[2]])
	var y := 2.35
	var k := posmod(sd / 3, BED_ROLES.size())
	while y < high:
		var hard := posmod(k, 2) == 0
		var t := rr(0.45, 0.85) if hard else rr(0.18, 0.34)
		out.append([t, BED_ROLES[posmod(k, BED_ROLES.size())], rr(0.04, 0.20) if hard else rr(-0.30, -0.12)])
		y += t
		k += 1
	return out


func _fossil_bed() -> void:
	var s := 1.0 if posmod(sd, 2) == 0 else -1.0
	var beds: Array = []
	var cx := 0.0                                       # the middle of the scholar's cut, how wide it is, and how far back
	var half := 4.7
	var face := -5.0
	var high := 0.0
	var dip := rr(0.025, 0.06) * s
	var hill := Vector2(0.0, -8.0)                      # where its brow is, for the kite
	var tent := Vector2(-s * 6.4, 0.6)
	sunk = face
	drawn = 0.5
	var deep := rr(2.8, 4.3)                            # how far the hill reaches back into the land (half of it), its front where the cut is
	match _plan(4):
		0:                                              # a long terrace across the back
			high = rr(2.9, 5.3)
			beds = _sea_beds(high)
			cx = s * rr(-0.6, 1.4)
			var w := rr(6.4, 9.4)
			var x1 := rr(-1.4, 1.4) * clampf(9.4 - w, 0.0, 1.0)      # a shorter one lies more to one hand
			cx = clampf(cx, x1 - w + half, x1 + w - half)             # the cut stays within the rock
			stack(Vector2(x1, -4.2 - deep), Vector2(w, deep), 0.0, beds, 41 + sd, 0.34, dip, _cutter(cx, half, face), 0.5)
			var x2 := -s * rr(3.0, 5.0) * (1.0 if posmod(sd / 7, 3) > 0 else -1.0)
			var w2 := rr(3.0, 4.0)
			var h2 := high + rr(0.6, 1.4)
			stack(Vector2(x2, -5.6 - deep), Vector2(w2, 2.2), rr(-0.2, 0.2), _sea_beds(h2), 83 + sd, 0.20, dip, Callable(), 0.4)
			_lap([[Vector2(x1, -4.2 - deep), Vector2(w, deep), high], [Vector2(x2, -5.6 - deep), Vector2(w2, 2.2), h2]], 0.86, Vector2(cx, half))
			hill = Vector2(x2, -5.6 - deep)
		1:                                              # a corner: the hill comes round on one hand
			high = rr(2.8, 4.6)
			beds = _sea_beds(high)
			cx = -s * rr(0.6, 1.8)
			var w := rr(5.7, 8.2)
			var x1 := -s * rr(0.3, 1.2)
			cx = clampf(cx, x1 - w + half, x1 + w - half)
			stack(Vector2(x1, -4.4 - deep), Vector2(w, deep), 0.0, beds, 41 + sd, 0.26, dip, _cutter(cx, half, face), 0.5)
			var fore := rr(-2.8, 1.6)                          # how far it comes forward, and from how far back
			var aft := rr(-10.4, -7.6)
			var c2 := Vector2(s * rr(6.3, 7.2), (fore + aft) * 0.5)
			var r2 := Vector2(rr(2.2, 3.0), (fore - aft) * 0.5)
			var side := beds.slice(0, maxi(beds.size() - posmod(sd / 5, 4), 3))      # the same layers, worn down further by the seed
			var h3 := 0.0
			for b: Array in side:
				h3 += float(b[0])
			stack(c2, r2, 0.0, side, 83 + sd, 0.22, dip, Callable(), 0.5)
			var all := [[Vector2(x1, -4.4 - deep), Vector2(w, deep), high], [c2, r2, h3]]
			hill = Vector2(s * 3.0, -4.7 - deep)
			if posmod(sd / 7, 2) == 0:                         # some have a higher step behind
				var c3 := Vector2(-s * rr(-1.5, 4.5), -5.8 - deep)
				var r3 := Vector2(rr(2.4, 3.8), 2.1)
				var h4 := high + rr(0.6, 1.6)
				stack(c3, r3, rr(-0.2, 0.2), _sea_beds(h4), 127 + sd, 0.20, dip, Callable(), 0.4)
				all.append([c3, r3, h4])
				hill = c3
			_lap(all, 0.86, Vector2(cx, half))
			tent = Vector2(-s * rr(7.2, 8.2), rr(0.4, 1.6))
		2:                                              # it stands alone, all else washed away from about it
			high = rr(4.8, 6.2)
			beds = _sea_beds(high)
			cx = s * rr(1.0, 3.0)
			half = 4.3
			drawn = 0.34
			var w := rr(5.2, 6.0)
			stack(Vector2(cx, -4.1 - deep), Vector2(w, deep), 0.0, beds, 41 + sd, 0.13, dip, _cutter(cx, half, face), 0.5)
			_lap([[Vector2(cx, -4.1 - deep), Vector2(w, deep), high]], 0.62, Vector2(cx, half))
			for i in 1 + posmod(sd / 7, 3):                    # needles, each with its hard cap
				var tall := rr(1.8, 4.2)
				var few := _sea_beds(tall)
				few.append([0.34, "beddark", 0.42])
				stack(Vector2(-s * (4.8 + 2.3 * float(i)) + rr(-0.4, 0.4), rr(-10.5, -6.8)), Vector2(rr(0.95, 1.5), rr(0.9, 1.4)), r(), few, 127 + sd + i * 7, 0.10, dip, Callable(), 0.24)
			hill = Vector2(cx, -4.3 - deep)
		_:                                              # two hills with a gully washed out between
			high = rr(3.2, 5.8)
			beds = _sea_beds(high)
			cx = s * rr(3.4, 4.3)
			half = 4.1
			drawn = 0.36
			var w := rr(5.0, 5.5)
			stack(Vector2(cx, -4.2 - deep), Vector2(w, deep), 0.0, beds, 41 + sd, 0.24, dip, _cutter(cx, half, face), 0.5)
			var h2 := rr(2.4, high)                              # the lesser one is as high as it likes
			var fore := rr(-6.4, -3.3)
			var r2 := Vector2(rr(1.9, 3.4), minf(rr(1.8, 3.8), (fore + 12.8) * 0.5))        # a stump or a long back, level with the great one or left behind it
			var c2 := Vector2(-s * maxf(rr(6.0, 7.6), 3.4 + r2.x), fore - r2.y)
			stack(c2, r2, rr(-0.3, 0.3), _sea_beds(h2), 83 + sd, 0.30, dip, Callable(), 0.5)
			_lap([[Vector2(cx, -4.2 - deep), Vector2(w, deep), high], [c2, r2, h2]], 0.86, Vector2(cx, half))
			patch(-s * 1.8, -5.4, 1.7, 4.6, "bedrose", 0.03, 4, 24, 0.25)
			fallen(Vector2(-s * 1.8, -9.0), Vector2(-s * 1.8, -1.6), 9, 0.6, ["bedcream", "bedslate"])
			hill = Vector2(cx, -4.4 - deep)
	sunk = NAN
	drawn = 0.0
	# what it was
	var f := func(u: float, up: float) -> Vector3: return on(cx + s * u * half / 4.7, face - 0.015, up)
	match posmod(sd / 13, 4):
		0: _beast_longneck(f)
		1: _beast_fishlizard(f)
		2: _beast_snail(f)
		_: _beast_hunter(f)
	# some of it is covered still: rock left standing over it, and the chisel's marks round that
	for i in 3 + posmod(sd / 17, 2):
		var u: float = [-3.5, 1.5, 3.9, -1.2][i]
		var q: Vector3 = f.call(u + rr(-0.3, 0.3), rr(0.75, 1.9))
		for k in 3:                                     # ragged, thick in the middle, running out into the face
			mass(q + Vector3(rr(-0.5, 0.5), rr(-0.22, 0.22), -0.03), Vector3(rr(0.35, 0.75), rr(0.22, 0.42), rr(0.10, 0.20)), "bedcream", 0.55, rr(0.90, 0.99), 0.0, 0.9, STONE)
	# the foot of the cut, swept; what came out of it, in a heap to one side
	patch(cx, face + 1.5, half * 1.05, 1.9, "beddust", 0.035, 4, 30, 0.14)
	var spoil := on(cx + s * (half + 0.7), face + 1.5)
	if absf(spoil.x) < 10.6:
		for i in 9:
			var a := TAU * float(i) / 9.0
			mass(spoil + Vector3(cos(a) * rr(0.2, 0.9), rr(0.05, 0.35), sin(a) * rr(0.2, 0.8)), Vector3(rr(0.3, 0.6), rr(0.2, 0.42), rr(0.3, 0.5)), String(BED_ROLES[posmod(i, 5)]), 0.45, 1.0, 0.0, 0.9, STONE)
		_solid(spoil + Vector3(0, 0.3, 0), Vector3(1.5, 0.7, 1.3))
	fallen(Vector2(-9.0, face + 0.9), Vector2(9.0, face + 0.9), 12, 0.8, ["bedcream", "bedrust", "bedslate", "bedochre"], func(q: Vector2) -> bool: return absf(q.x - cx) < half + 0.4 or absf(q.x) > 8.6)
	# snail stones as big as wheels, washed out and rolled to the foot
	for i in 4:
		var x := cx + s * (half + 0.8 + rr(0.2, 1.6)) * (1.0 if posmod(i, 2) == 0 else -1.0)
		_put(on(clampf(x, -9.8, 9.8), face + rr(1.4, 3.2), 0.18), r() * TAU, _snail_stone.bind(rr(0.26, 0.6), rr(0.5, 1.2)))
	# a ladder against the cut, and boards on trestles where they work the neck
	var lx := cx - s * (half - 0.9)
	for e: float in [-0.2, 0.2]:
		limb(PackedVector3Array([on(lx + e, face + 0.95, -0.05), on(lx + e, face + 0.16, minf(high * 0.8, 3.2))]), PackedFloat32Array([0.035, 0.03]), "wood", 5)
	for k in 7:
		var t := (float(k) + 0.7) / 7.6
		bough(on(lx - 0.2, lerpf(face + 0.95, face + 0.16, t), minf(high * 0.8, 3.2) * t), on(lx + 0.2, lerpf(face + 0.95, face + 0.16, t), minf(high * 0.8, 3.2) * t), 0.02, 0.02, "wood", 4)
	_solid(on(lx, face + 0.55, 0.8), Vector3(0.5, 1.6, 0.8))
	# the dig: pegs and string over the floor before it
	var dug := bool(state.get("looted", false))
	var from := cx - s * rr(0.4, 0.9)                    # on the hand away from where a visitor digs
	var cols := 3 + posmod(sd / 19, 2)
	for i in cols:
		for j in 3:
			var q := on(from - 1.0 * float(i) * s, face + 0.75 + 0.85 * float(j))
			limb(PackedVector3Array([q - Vector3(0, 0.1, 0), q + Vector3(0, 0.42, 0)]), PackedFloat32Array([0.025, 0.02]), "wood", 4)
			if i > 0:
				rope(q + Vector3(1.0 * s, 0.36, 0), q + Vector3(0, 0.36, 0), 0.03, 0.007, "linen", 3)
			if j > 0:
				rope(q + Vector3(0, 0.36, -0.85), q + Vector3(0, 0.36, 0), 0.02, 0.007, "linen", 3)
	_scholar(on(tent.x, tent.y), s, dug)
	tufts(0.0, -1.0, 12.5, 9.5, 120, "drygrass", 0.4, "", 6.4)
	# lizards sun themselves on what fell; a kite has its nest at the brow
	for i in 3:
		beast("wild_lizard", Vector3(cx + rr(-4.0, 4.0), 0.03, face + rr(0.9, 2.8)), r() * TAU, "stand", "old", rr(0.8, 1.1))
	var top := _over(hill)
	for i in 16:
		var a := TAU * float(i) / 16.0 + r()
		curve(Vector3(hill.x + cos(a) * 0.45, top + 0.08 + 0.1 * r(), hill.y + sin(a) * 0.45), Vector3(hill.x + cos(a + 1.5) * 0.5, top + 0.14 + 0.1 * r(), hill.y + sin(a + 1.5) * 0.5), Vector3.ZERO, 0.022, 0.012, "dead", 3, 2)
	beast("wild_kite", Vector3(hill.x, top - gy(hill.x, hill.y) + 0.2, hill.y), 0.4, "stand", "old", 1.0)
	hooks["use"] = Vector3.ZERO
	hooks["dig"] = on(cx + s * (half - 1.6), face + 2.6)
	hooks["pray"] = on(cx + s * (half - 3.6), face + 3.0)
	hooks["read"] = on(tent.x, tent.y + 0.55)
	_done(on(cx + s * (half - 1.6), face + 1.5), on(cx + s * (half - 3.6), face + 2.2), on(tent.x + s * 0.45, tent.y - 0.45, 0.82), 0.0)


## The scholar's cut: over its width the hill stands in one clean face as high as he could reach from a ladder, and above that it is
## taken back in two steps so that nothing comes down on him.
## The land the hill comes out of: earth and turf against the back and the ends of its rocks ([[middle, half extents, how high], ...]), up to
## `k` of their height behind, falling away toward the front, where the beds lie bare.
func _lap(rocks: Array, k: float, cut: Vector2) -> void:
	var ph := float(posmod(sd, 13))
	# the land about it is another by the seed: the hill runs on at one hand and is broken off short at the other, long or steep behind
	var tall := [0.0, 0.0, rr(0.65, 1.05)]                   # at its left end, its right end, behind
	var runs := [0.0, 0.0, rr(2.0, 4.4)]
	for e in 2:                                              # at each end the land either goes up with the hill and far out, or is broken off low
		var up_with_it := posmod(sd / (3 + 8 * e), 2) == 0
		tall[e] = rr(0.72, 1.05) if up_with_it else rr(0.16, 0.42)
		runs[e] = rr(2.8, 4.8) if up_with_it else rr(1.0, 2.2)
	var spur := [1.9, 1.9]                                   # how far the land comes round each end: an arm of it, away from the tent
	spur[0 if posmod(sd, 2) == 1 else 1] = rr(0.8, 5.6)
	var h := func(x: float, z: float) -> float:
		var best := 0.0
		for a: Array in rocks:
			var c: Vector2 = a[0]
			var e: Vector2 = a[1]
			var d := Vector2(absf(x - c.x) - e.x + 0.6, c.y - e.y - z + 0.6)      # past its end, past its back
			if maxf(d.x, d.y) < -2.8:
				continue                                         # within the rock
			var side := 0 if x < c.x else 1
			var round_it := smoothstep(-0.6, 0.6, d.x - d.y)         # 0: behind it, 1: past its end
			var run := lerpf(float(runs[2]), float(runs[side]), round_it) + 0.6 * sin(x * 0.6 + ph) + 0.4 * sin(z * 0.8 - ph)
			# as high as it can be and still run out before the place ends: a slope with turf on it, no heap of earth
			var room := minf(12.0 - absf(c.x + (e.x - 0.6) * (-1.0 if side == 0 else 1.0)), 99.0) if round_it > 0.5 else c.y - e.y + 0.6 + 15.0
			var up := minf(float(a[2]) * k * lerpf(float(tall[2]), float(tall[side]), round_it), maxf(room, 0.8) * 0.95)
			run = minf(maxf(run, up * 1.2), maxf(room, 0.8))
			var out := Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length()
			var from := c.y + e.y - 0.6 + (float(spur[side]) if c.y + e.y > sunk - 0.8 else 0.0) * smoothstep(-1.2, 0.8, d.x)      # bare in front; round the ends it comes to the foot of the face, but not of a rock behind another
			var back := smoothstep(from, from - 2.6, z + 0.4 * sin(x * 1.3 + ph))
			var top := _foot(x, z) + up * (0.92 + 0.10 * sin(x * 0.55 + ph) + 0.05 * sin(x * 1.7 + z)) - gy(x, z)
			back *= 1.0 - smoothstep(cut.y + 0.9, cut.y - 0.1, absf(x - cut.x)) * smoothstep(sunk - 0.6, sunk + 0.2, z)      # none before what lies in the rock, also not from the hill round the corner
			best = maxf(best, top * back * (1.0 - smoothstep(0.0, 1.0, out / run)))
		return best if best > 0.05 else 0.0
	bank(-11.9, -14.9, 11.9, 2.4, 0.62 if lod == NEAR else 1.3, h, _top(), "trodden", 0.56)


func _cutter(cx: float, half: float, face: float) -> Callable:
	return func(x: float, z: float, y: float) -> Vector2:
		if absf(x - cx) < half + 0.3 and z > face - 2.4 and y < 2.75:
			return Vector2(x, face)
		if absf(x - cx) < half + 0.1:
			return Vector2(x, minf(z, face - (0.75 if y < 3.8 else 1.45)))
		return Vector2(x, z)


## How high the highest thing one could stand on lies at `q`.
func _over(q: Vector2) -> float:
	var y := gy(q.x, q.y)
	for i in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(q.x, 60, q.y), Vector3.DOWN, faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			y = maxf(y, (hit as Vector3).y)
	return y


# What lies in the face: `f` (u, up) -> a point on it; u from -4.7, up over the ground. Each bone is sunk by half in the rock.

## A backbone along `pts`: one drum against the next, a blade on each.
func _column(f: Callable, pts: Array, steps: int, thin: float, thick: float, blade: float) -> PackedVector3Array:
	var flat := PackedVector3Array()
	for p: Vector2 in pts:
		flat.append(Vector3(p.x, p.y, 0))
	var line := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in steps * 2 + 1:
		var t := float(i) / float(steps * 2)
		var q := _bend(flat, t)
		var h := VoxelVolume.hash3(i / 2, 5, sd + 71)
		var rad := lerpf(thin, thick, sin(PI * clampf(0.06 + t * 0.94, 0.0, 1.0))) * (0.86 + 0.26 * h if posmod(i, 2) == 0 else 0.62)
		line.append(f.call(q.x, q.y) + Vector3(0, (h - 0.5) * 0.045, -rad * 0.28))      # the rock has more than half of it
		rs.append(rad)
	# a stretch of the tail is gone: only its print is left in the stone, and past that a few last drums
	var a := steps * 2 * (9 + posmod(sd / 23, 5)) / 100
	var b := a + maxi(6, steps * 2 * 12 / 100)
	limb(line.slice(0, a + 1), rs.slice(0, a + 1), "fossil", 8, 0.05)
	limb(line.slice(b, line.size()), rs.slice(b, rs.size()), "fossil", 8, 0.05)
	for i in range(a + 2, b, 2):
		_print_of(line[i], Vector2(rs[i] * 1.05, rs[i] * 0.85))
	if blade > 0.0:
		for i in range(1, steps):
			var h := VoxelVolume.hash3(i, 9, sd + 73)
			if (i * 2 > a and i * 2 < b) or h < 0.14:
				continue
			var q := line[i * 2]
			var d := (line[i * 2 + 1] - line[i * 2 - 1]).normalized()
			var up := Vector3(-d.y, d.x, 0) * (1.0 if d.x >= 0.0 else -1.0)
			var l := blade * (0.45 if h < 0.30 else 1.0) * sin(PI * clampf(0.08 + 0.84 * float(i) / float(steps), 0.0, 1.0))
			curve(q, q + up * (l + rs[i * 2]) - d * l * 0.35 + Vector3(0, 0, 0.02), Vector3.ZERO, 0.055, 0.03, "fossil", 5, 2)
	return line


## A point of the curve through `pts`.
func _bend(pts: PackedVector3Array, t: float) -> Vector3:
	var x := clampf(t, 0.0, 1.0) * float(pts.size() - 1)
	var i := mini(int(x), pts.size() - 2)
	return pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], x - float(i))


## Where a bone lay that is gone: a shallow shape of it in the face, dark at its edge.
func _print_of(at_p: Vector3, size: Vector2) -> void:
	var q := Vector3(at_p.x, at_p.y, 0)
	q.z = at_p.z + size.x * 0.32
	mass(q, Vector3(size.x, size.y, 0.035), "beddark", 0.12, 1.0, 0.0, 0.7, STONE)
	mass(q + Vector3(0.012, -0.012, 0.018), Vector3(size.x * 0.78, size.y * 0.74, 0.03), "beddust", 0.12, 0.74, 0.0, 0.8, STONE)


func _ribs_down(line: PackedVector3Array, from: float, to: float, count: int, length: float, back: float) -> void:
	for i in count:
		var t := float(i) / float(maxi(count - 1, 1))
		var q := along(line, lerpf(from, to, t))
		var l := length * lerpf(0.55, 1.0, sin(PI * lerpf(0.18, 0.86, t)))
		var e := q + Vector3(back * l * 0.55, -minf(l, q.y - gy(q.x, q.z) - 0.08), 0.0)
		var bow := Vector3(-back * l * 0.26, 0, 0.045)
		var h := VoxelVolume.hash3(i, 13, sd + 77)
		var whole := curve(q + Vector3(0, -0.05, 0.0), e, bow, 0.078, 0.044, "fossil", 5, 5) if h > 0.36 else PackedVector3Array()
		if whole.is_empty():                           # broken off short, and the rest of it a print
			var m := q.lerp(e, 0.42 + h * 0.4)
			curve(q + Vector3(0, -0.05, 0.0), m + bow * 0.8, bow * 0.35, 0.078, 0.062, "fossil", 5, 3)
			var groove := Vector3(0, 0, -0.022)            # one shallow run of dark stone, no deeper than a finger
			curve(q.lerp(e, 0.60) + bow * 0.85 + groove, e + groove, bow * 0.35, 0.052, 0.034, "beddark", 5, 4, 0.02)


## A chain of bones thrown out from a joint: arm, two bones, a hand of `fingers`.
func _limb_of(a: Vector3, b: Vector3, c2: Vector3, fingers: int, spread: float, rad: float, reach: float) -> void:
	bone(a, b, rad, "fossil", 6)
	var o := Vector3(0.05, 0.05, 0)
	bone(b + o, c2 + o, rad * 0.62, "fossil", 5)
	bone(b - o, c2 - o, rad * 0.55, "fossil", 5)
	var d := (c2 - b).normalized()
	for i in fingers:
		var u := d.rotated(Vector3.BACK, (float(i) - float(fingers - 1) * 0.5) * spread)
		var q := c2
		for k in 3:
			var e := q + u * reach * (0.42 - 0.08 * float(k))
			e.y = maxf(e.y, gy(e.x, e.z) + 0.06)
			bone(q, e, rad * (0.42 - 0.08 * float(k)), "fossil", 5)
			q = e


func _skull_flat(at_p: Vector3, d: Vector3, long: float, deep: float, teeth: int, gape: float) -> void:
	var up := Vector3(-d.y, d.x, 0)
	if up.y < 0.0:
		up = -up
	# half freed: it stands out of the face on the block they left under it, chiselled round, the back of it still fast
	var mid := at_p + d * long * 0.38
	for k in 4:
		mass(mid + d * long * (0.28 * float(k) - 0.42) - up * deep * 0.65 + Vector3(0, 0, 0.02), Vector3(long * 0.22, deep * 0.62, deep * 0.62 + 0.10), "bedcream", 0.42, 0.93, 0.0, 0.9, STONE)
	mass(at_p - d * long * 0.20 + up * deep * 0.15, Vector3(deep * 0.75, deep * 0.95, deep * 0.72), "bedcream", 0.45, 0.96, 0.0, 0.9, STONE)
	at_p.z += deep * 0.42
	limb(PackedVector3Array([at_p - d * long * 0.18, at_p, at_p + d * long * 0.30, at_p + d * long * 0.72, at_p + d * long]),
		PackedFloat32Array([deep * 0.55, deep, deep * 0.72, deep * 0.42, deep * 0.22]), "fossil", 8, 0.10)
	var jaw := (d - up * gape).normalized()
	var hinge := at_p - up * deep * 0.75 - d * long * 0.05
	limb(PackedVector3Array([hinge, hinge + jaw * long * 0.5, hinge + jaw * long * 0.98]), PackedFloat32Array([deep * 0.42, deep * 0.30, deep * 0.14]), "fossil", 6, 0.10)
	mass(at_p + up * deep * 0.22 + Vector3(0, 0, deep * 0.66), Vector3(deep * 0.34, deep * 0.34, deep * 0.22), "hollow", 0.1, 0.8, 0.0, 0.2, STONE)
	for i in teeth:
		var t := lerpf(0.30, 0.95, float(i) / float(maxi(teeth - 1, 1)))
		var q := at_p + d * long * t - up * deep * lerpf(0.55, 0.16, t) + Vector3(0, 0, 0.05)
		curve(q, q - up * deep * 0.34, Vector3.ZERO, 0.028, 0.006, "tooth", 4, 1)
		var w := hinge + jaw * long * t + up * deep * lerpf(0.24, 0.10, t) + Vector3(0, 0, 0.05)
		curve(w, w + up * deep * 0.28, Vector3.ZERO, 0.024, 0.006, "tooth", 4, 1)


## A neck as long as a house, four paddles.
func _beast_longneck(f: Callable) -> void:
	var line := _column(f, [Vector2(-5.2, 0.55), Vector2(-3.6, 1.05), Vector2(-2.0, 1.55), Vector2(-0.4, 1.70), Vector2(0.9, 1.75), Vector2(2.1, 2.20), Vector2(3.1, 2.30), Vector2(3.7, 1.75), Vector2(3.6, 1.15)], 34, 0.075, 0.185, 0.24)
	var sg := signf((f.call(1.0, 1.0) as Vector3).x - (f.call(0.0, 1.0) as Vector3).x)
	_ribs_down(line, 0.30, 0.52, 11, 1.15, -sg)
	for k: float in [0.29, 0.52]:
		var q := along(line, k)
		_limb_of(q + Vector3(0, -0.15, 0.04), q + Vector3(-sg * 0.25, -0.62, 0.05), q + Vector3(-sg * 0.55, -0.88, 0.05), 4, 0.20, 0.11, 0.95)
	var hd: Vector3 = f.call(3.55, 0.98)
	_skull_flat(hd, Vector3(sg * 0.72, -0.69, 0).normalized(), 0.72, 0.21, 6, 0.30)


## Half fish and half lizard, with an eye like a plate and a beak full of teeth.
func _beast_fishlizard(f: Callable) -> void:
	var sg := signf((f.call(1.0, 1.0) as Vector3).x - (f.call(0.0, 1.0) as Vector3).x)
	var line := _column(f, [Vector2(2.3, 1.35), Vector2(1.0, 1.72), Vector2(-0.6, 1.85), Vector2(-2.2, 1.62), Vector2(-3.4, 1.38), Vector2(-4.2, 0.85), Vector2(-4.9, 0.30)], 36, 0.07, 0.20, 0.30)
	_ribs_down(line, 0.04, 0.46, 17, 1.05, -sg)
	for k in 7:                                            # the tail's fin, a sickle
		var t := float(k) / 6.0
		curve(f.call(-3.9 - 0.4 * t, 1.05 - 0.2 * t), f.call(-4.35 - 0.35 * t, 2.15 - 0.55 * t), Vector3(-sg * 0.10, 0, 0.02), 0.035, 0.015, "fossil", 4, 3)
	var p: Vector3 = f.call(1.55, 0.95)
	for i in 5:                                            # a paddle paved with round bones
		for j in 5 - posmod(i, 2):
			mass(p + Vector3(-sg * (0.10 + 0.17 * float(i)), -0.10 * float(i) + 0.11 * (float(j) - 2.0), 0.02), Vector3(0.075, 0.055, 0.07), "fossil", 0.15, 1.0, 0.0, 1.0, STONE)
	var hd: Vector3 = f.call(2.95, 1.28)
	_skull_flat(hd, Vector3(sg, -0.10, 0).normalized(), 1.85, 0.33, 13, 0.13)
	var ring := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 13:
		var a := TAU * float(i) / 12.0
		ring.append(hd + Vector3(cos(a) * 0.21, 0.08 + sin(a) * 0.21, 0.39))
		rs.append(0.05 if posmod(i, 2) == 0 else 0.038)
	limb(ring, rs, "fossil", 5, 0.05)


## The great snail: a coil higher than a man, and its lesser kin about it.
func _beast_snail(f: Callable) -> void:
	for q: Array in [[0.1, 1.55, 1.28], [-2.5, 1.0, 0.62], [2.55, 0.95, 0.72], [3.75, 1.85, 0.40], [-3.7, 1.75, 0.46], [-1.75, 2.25, 0.30], [1.9, 2.15, 0.34]]:
		var o: Vector3 = f.call(float(q[0]), float(q[1]))
		var rad := float(q[2])
		var pts := PackedVector3Array()
		var rs := PackedFloat32Array()
		var steps := 64 if rad > 1.0 else 34
		for i in steps + 1:
			var t := float(i) / float(steps)
			var a := t * TAU * 3.1 + rad * 7.0
			var d := rad * lerpf(0.05, 0.86, pow(t, 1.25))
			var w := rad * lerpf(0.03, 0.165, t) * (1.10 if posmod(i, 2) == 0 else 0.86)
			pts.append(o + Vector3(cos(a) * d, sin(a) * d, -w * 0.25))
			rs.append(w)
		if rad < 1.0 and posmod(int(rad * 100.0) + sd, 3) == 0:      # one is only a print
			for i in range(6, steps + 1, 2):
				_print_of(pts[i], Vector2(rs[i] * 0.8, rs[i] * 0.8))
			continue
		limb(pts, rs, "fossil" if posmod(int(rad * 100.0), 3) != 0 else "beddark", 7, 0.03)
	for i in 4:                                            # straight ones, like horns, with chambers in them
		var a: Vector3 = f.call(-3.2 + 1.7 * float(i) + rr(-0.3, 0.3), rr(0.4, 0.7))
		curve(a, a + Vector3(rr(0.5, 0.9), rr(-0.12, 0.2), 0), Vector3.ZERO, 0.085, 0.012, "fossil", 6, 5, 0.10)


## It ran on two legs, and died with its head thrown back.
func _beast_hunter(f: Callable) -> void:
	var sg := signf((f.call(1.0, 1.0) as Vector3).x - (f.call(0.0, 1.0) as Vector3).x)
	var line := _column(f, [Vector2(-5.0, 1.75), Vector2(-3.4, 1.25), Vector2(-1.7, 1.45), Vector2(-0.3, 1.68), Vector2(1.1, 1.58), Vector2(2.0, 1.80), Vector2(2.2, 2.30), Vector2(1.75, 2.62)], 34, 0.075, 0.18, 0.27)
	_ribs_down(line, 0.42, 0.62, 10, 1.05, -sg)
	var hip := along(line, 0.34)
	mass(hip + Vector3(0, -0.12, 0.0), Vector3(0.46, 0.24, 0.13), "fossil", 0.2, 1.0, 0.0, 1.0, STONE)
	_limb_of(hip + Vector3(0, -0.2, 0.05), hip + Vector3(sg * 0.75, -0.62, 0.05), hip + Vector3(sg * 0.20, -1.12, 0.05), 3, 0.34, 0.125, 0.95)
	_limb_of(hip + Vector3(-sg * 0.1, -0.2, 0.0), hip + Vector3(-sg * 0.45, -0.75, 0.0), hip + Vector3(-sg * 1.15, -1.02, 0.0), 3, 0.34, 0.115, 0.9)
	var sh := along(line, 0.62)
	_limb_of(sh + Vector3(0, -0.45, 0.05), sh + Vector3(sg * 0.35, -0.72, 0.05), sh + Vector3(sg * 0.70, -0.58, 0.05), 3, 0.40, 0.06, 0.5)
	_skull_flat(f.call(1.45, 2.52), Vector3(-sg * 0.98, -0.18, 0).normalized(), 1.35, 0.32, 10, 0.34)


## His table under an awning, crates in straw, drawings.
func _scholar(at_p: Vector3, s: float, dug: bool) -> void:
	_put(at_p, 0.25 * s, func() -> void:
		for q: Vector3 in [Vector3(-1.2, 0, -0.9), Vector3(1.2, 0, -0.9), Vector3(-1.35, 0, 1.35), Vector3(1.35, 0, 1.35)]:      # room to walk in before the table and out at either hand
			limb(PackedVector3Array([q - Vector3(0, 0.2, 0), q + Vector3(0, 2.05 if q.z > 0 else 2.35, 0)]), PackedFloat32Array([0.045, 0.04]), "wood", 5)
			_solid(q + Vector3(0, 1.0, 0), Vector3(0.16, 2.0, 0.16))
		cloth(Vector3(1.45, 2.38, -1.1), Vector3(-1.45, 2.38, -1.1), Vector3(-1.62, 2.02, 1.65), Vector3(1.62, 2.02, 1.65), "linen", -0.12, 8, 0.12)
		box(Vector3(0, 0.76, -0.55), Vector3(1.7, 0.06, 0.8), "plank")
		for e: float in [-0.75, 0.75]:
			box(Vector3(e, 0.37, -0.55), Vector3(0.08, 0.74, 0.6), "wood")
		_solid(Vector3(0, 0.4, -0.6), Vector3(2.4, 0.8, 0.8))      # to the posts behind it: no gap
		box(Vector3(-0.35, 0.80, -0.55), Vector3(0.6, 0.012, 0.42), "linen", 0.1)
		if not dug:
			skull(Vector3(0.45, 0.80, -0.55), 0.6, 0.55, "fossil", 0.0)
		for k in 3:
			box(Vector3(-s * (1.25 + 0.1 * float(k)), 0.25 + (0.5 if k == 2 else 0.0), -0.75 + 0.68 * float(posmod(k, 2))), Vector3(0.62, 0.48, 0.62), "plank", rr(-0.2, 0.2))
		_solid(Vector3(-s * 1.4, 0.4, -0.4), Vector3(1.0, 0.9, 1.4))      # hard by the table, away from the dig: no gap to be caught in
		bough(Vector3(s * 1.55, 0.0, -0.75), Vector3(s * 1.28, 1.1, -0.85), 0.03, 0.03, "wood", 5))


## A snail of the old sea: a coil of ribs, lying or half on its edge.
func _snail_stone(rad: float, tip: float) -> void:
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 26:
		var t := float(i) / 25.0
		var a := t * TAU * 2.6
		var d := rad * lerpf(0.10, 1.0, pow(t, 1.1))
		pts.append(Vector3(cos(a) * d, sin(a) * d * sin(tip) + rad * 0.55 * sin(tip), sin(a) * d * cos(tip)))
		rs.append(rad * lerpf(0.05, 0.24, t) * (1.12 if posmod(i, 2) == 0 else 0.90))
	limb(pts, rs, "fossil", 6, 0.05)
