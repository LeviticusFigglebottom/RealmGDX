class_name SquarePaving
extends RefCounted
## Paving with a reason, for the ground of a square (docs/cloud/dg/COMMON_GROUND.md; its materials: lands/common_things.json, paving).
## Stone lies in one piece under the wheels; a kerb parts them from the feet; the gutter runs along the kerb on the low side to its
## lowest point, where a mouth takes it (thing `gutter_mouth`); beside the paving the earth is worn. No stone lies alone in the grass.
##
## lay({poly, ways: [{points, half_width}], stalls: [{pos, dir, half}]}, size, wealth, height) -> {
##   rects:  [[Rect2, material (a name of VoxelTerrainField.Mat, "" the land's own), why], ..]   they cover the ground once, none twice
##   gutter: PackedVector2Array, mouths: [[where, facing the gutter], ..], kerb_m, wheel_m2 }
## `height` is asked at a place (Vector2) and answers metres; the ground itself is not moved. Pure.

const S := 0.5                         # a cell, metres
enum { OUT, OWN, WORN, FEET, KERB, WHEEL }
const WHY := ["", "the land's own", "worn beside the stone", "feet", "the kerb", "wheels"]
const DIP_M := 0.08                    # a dip deeper than this along the gutter holds water: it has a mouth of its own
const HARD := ["COBBLE", "COBBLE_Z", "FLAG", "KERB", "GRAVEL"]


static func rule(size: String, r: Dictionary) -> Dictionary:
	var p: Dictionary = r["paving"]
	return p["village"] if ["farmstead", "hamlet", "village"].has(size) else p["town"]


static func lay(ground: Dictionary, size: String, wealth: int, height: Callable, r: Dictionary = CommonRules.table()) -> Dictionary:
	var ru := rule(size, r)
	var ww := clampi(wealth, 0, 3)
	var poly: PackedVector2Array = ground["poly"]
	var rc := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		rc = rc.expand(p)
	var lo := (rc.position / S).floor()
	var n := Vector2i(((rc.end / S).ceil() - lo).max(Vector2.ONE))
	var cls := PackedByteArray()
	cls.resize(n.x * n.y)
	var feet := String(ru["feet"][ww])
	var wheel_m := float(ru["wheel_m"])
	var worn := float(ru["worn_m"])
	for z in n.y:
		for x in n.x:
			var c := (lo + Vector2(x, z) + Vector2(0.5, 0.5)) * S
			if not Geometry2D.is_point_in_polygon(c, poly):
				continue
			var off := INF
			for w: Dictionary in ground.get("ways", []):
				off = minf(off, SettlementPlanner.poly_dist(c, w["points"]) - float(w["half_width"]) - wheel_m)
			var k := WHEEL if off <= 0.0 else (WORN if off <= worn else OWN)
			if k != WHEEL and feet != "":
				for st: Dictionary in ground.get("stalls", []):          # where buyers stand
					var d: Vector2 = c - (st["pos"] as Vector2)
					var f: Vector2 = st["dir"]
					var h: Vector2 = st["half"]
					if d.dot(f) > -h.y - 0.4 and d.dot(f) < h.y + 3.0 and absf(d.dot(Vector2(f.y, -f.x))) < h.x + 0.6:
						k = FEET
			cls[z * n.x + x] = k
	var least := int(float(ru["least_m2"]) / (S * S))
	for part: PackedInt32Array in _parts(cls, n, [WHEEL]):               # a way that only cuts a corner lays no scrap of stone there
		if part.size() < least:
			for i in part:
				cls[i] = WORN
	for part2: PackedInt32Array in _parts(cls, n, [WHEEL, FEET]):         # nor do feet walk on an island of it
		if not Array(part2).any(func(i2: int) -> bool: return cls[i2] == WHEEL):
			for i3 in part2:
				cls[i3] = WORN
	var kerbs := 0
	if ww >= int(ru["kerb_from"]):
		var was := cls.duplicate()
		for z2 in n.y:
			for x2 in n.x:
				var i4 := z2 * n.x + x2
				if was[i4] == OUT or was[i4] == WHEEL:
					continue
				for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q := Vector2i(x2, z2) + o
					if q.x >= 0 and q.y >= 0 and q.x < n.x and q.y < n.y and was[q.y * n.x + q.x] == WHEEL:
						cls[i4] = KERB
						kerbs += 1
						break
	var out := {"rects": _rects(cls, n, lo, ru, ww), "gutter": PackedVector2Array(), "mouths": [], "kerb_m": kerbs * S, "wheel_m2": cls.count(WHEEL) * S * S}
	if ww >= int(ru["gutter_from"]) and cls.count(WHEEL) > 0:
		_gutter(out, ground, cls, n, lo, wheel_m, height)
	return out


## Along the longest way's lower side.
static func _gutter(out: Dictionary, ground: Dictionary, cls: PackedByteArray, n: Vector2i, lo: Vector2, wheel_m: float, height: Callable) -> void:
	var sides: Array = [[], []]            # places, plain arrays: a packed one would be copied at every append
	for w: Dictionary in ground["ways"]:
		var pts: PackedVector2Array = w["points"]
		var pair: Array = [[], []]
		var m := 0.0
		var far := SettlementPlanner.poly_len(pts)
		while m <= far:
			var a: Vector2 = SettlementPlanner.poly_at(pts, maxf(m - 0.5, 0.0))[0]
			var b: Vector2 = SettlementPlanner.poly_at(pts, minf(m + 0.5, far))[0]
			var c := (a + b) * 0.5
			var t := (b - a).normalized()
			for s in 2:
				var at := c + Vector2(-t.y, t.x) * (float(w["half_width"]) + wheel_m - 0.25) * (1.0 if s == 0 else -1.0)
				var cell := Vector2i((at / S - lo).floor())
				if cell.x >= 0 and cell.y >= 0 and cell.x < n.x and cell.y < n.y and cls[cell.y * n.x + cell.x] == WHEEL:
					(pair[s] as Array).append(at)
			m += 1.0
		if (pair[0] as Array).size() + (pair[1] as Array).size() > (sides[0] as Array).size() + (sides[1] as Array).size():
			sides = pair
	var mean: Array[float] = [INF, INF]
	for s2 in 2:
		var sum := 0.0
		for p: Vector2 in sides[s2]:
			sum += float(height.call(p))
		if (sides[s2] as Array).size() > 4:
			mean[s2] = sum / float((sides[s2] as Array).size())
	var low := 0 if mean[0] <= mean[1] else 1
	if mean[low] == INF:
		return
	var best := PackedVector2Array(sides[low])
	out["gutter"] = best
	var hs := PackedFloat64Array()
	for p2 in best:
		hs.append(float(height.call(p2)))
	# where the water stands: every lowest point that is a dip on both hands, the ends too
	var i := 0
	while i < hs.size():
		var j := i
		while j + 1 < hs.size() and absf(hs[j + 1] - hs[i]) < 0.001:
			j += 1
		var left := 0.0
		var k := i
		while k > 0 and left < DIP_M and hs[k - 1] >= hs[i]:
			k -= 1
			left = maxf(left, hs[k] - hs[i])
		var right := 0.0
		k = j
		while k + 1 < hs.size() and right < DIP_M and hs[k + 1] >= hs[i]:
			k += 1
			right = maxf(right, hs[k] - hs[i])
		if (left >= DIP_M or i == 0) and (right >= DIP_M or j == hs.size() - 1):
			var g := best[(i + j) / 2]
			var t2 := (best[mini((i + j) / 2 + 1, best.size() - 1)] - best[maxi((i + j) / 2 - 1, 0)]).normalized()
			var side := Vector2(-t2.y, t2.x) * (1.0 if low == 0 else -1.0)
			(out["mouths"] as Array).append([g + side * 0.75, -side])
		i = j + 1


## Connected pieces of these classes.
static func _parts(cls: PackedByteArray, n: Vector2i, of: Array) -> Array:
	var seen := PackedByteArray()
	seen.resize(cls.size())
	var out: Array = []
	for i in cls.size():
		if seen[i] == 1 or not of.has(int(cls[i])):
			continue
		var part := PackedInt32Array([i])
		seen[i] = 1
		var head := 0
		while head < part.size():
			var c := part[head]
			head += 1
			var x := c % n.x
			for q: int in [c - 1 if x > 0 else -1, c + 1 if x < n.x - 1 else -1, c - n.x, c + n.x]:
				if q >= 0 and q < cls.size() and seen[q] == 0 and of.has(int(cls[q])):
					seen[q] = 1
					part.append(q)
		out.append(part)
	return out


static func _mat(k: int, ru: Dictionary, ww: int) -> String:
	match k:
		WHEEL:
			return String(ru["wheels"][ww])
		KERB:
			return "KERB"
		FEET:
			return String(ru["feet"][ww])
		WORN:
			var own := String(ru["own"][ww])
			return "DIRT" if own == "" else own
	return String(ru["own"][ww])


## The cells as few upright rectangles: runs along x, equal runs below one another joined.
static func _rects(cls: PackedByteArray, n: Vector2i, lo: Vector2, ru: Dictionary, ww: int) -> Array:
	var out: Array = []
	var open := {}                       # [x0, x1, class] -> the row its rectangle began in
	for z in n.y + 1:
		var now := {}
		var x := 0
		while z < n.y and x < n.x:
			var k := cls[z * n.x + x]
			var x0 := x
			while x < n.x and cls[z * n.x + x] == k:
				x += 1
			if k != OUT:
				var key := Vector3i(x0, x, k)
				now[key] = open.get(key, z)
		for key2: Vector3i in open:
			if not now.has(key2):
				var z0 := int(open[key2])
				out.append([Rect2((lo + Vector2(key2.x, z0)) * S, Vector2(key2.y - key2.x, z - z0) * S), _mat(key2.z, ru, ww), WHY[key2.z]])
		open = now
	return out


## What is wrong with a paving, in words: a scrap of stone, stone beside nothing that explains it, two rectangles on one place, a dry mouth.
static func faults(laid: Dictionary, size: String, r: Dictionary = CommonRules.table()) -> Array[String]:
	var out: Array[String] = []
	var cells := {}
	for q: Array in laid["rects"]:
		var rc: Rect2 = q[0]
		for z in range(roundi(rc.position.y / S), roundi(rc.end.y / S)):
			for x in range(roundi(rc.position.x / S), roundi(rc.end.x / S)):
				if cells.has(Vector2i(x, z)):
					out.append("two grounds at (%.1f, %.1f)" % [x * S, z * S])
					return out
				cells[Vector2i(x, z)] = q
	var seen := {}
	for c: Vector2i in cells:
		if seen.has(c) or not HARD.has(String(cells[c][1])):
			continue
		var part: Array[Vector2i] = [c]
		seen[c] = true
		var head := 0
		var wheels := false
		while head < part.size():
			var a := part[head]
			head += 1
			wheels = wheels or cells[a][2] == WHY[WHEEL]
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if cells.has(a + o) and not seen.has(a + o) and HARD.has(String(cells[a + o][1])):
					seen[a + o] = true
					part.append(a + o)
		if part.size() * S * S < float(rule(size, r)["least_m2"]):
			out.append("a scrap of paving, %.1f m2, at %s" % [part.size() * S * S, Vector2(c) * S])
		elif not wheels:
			out.append("paving no wheel goes on at %s" % (Vector2(c) * S))
	if (laid["gutter"] as PackedVector2Array).size() > 0 and (laid["mouths"] as Array).is_empty():
		out.append("a gutter without an end")
	return out
