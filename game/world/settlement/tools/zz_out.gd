extends SceneTree
# second ways out of dungeons: how many mouths have a spot for a shaft, a river bank, a robbers' hole. PRESET:SEED:NUMBER ...
const JC := preload("res://world/settlement/tools/journey_country.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var all := {"mouths": 0, "shaft": 0, "river": 0, "hole": 0, "any": 0}
	for a: String in OS.get_cmdline_user_args():
		var d := JC.lay(int(a.get_slice(":", 1)), a.get_slice(":", 0), int(a.get_slice(":", 2)))
		var one := {"mouths": 0, "shaft": 0, "river": 0, "hole": 0, "any": 0}
		for st: Dictionary in d.sites:
			if String(st["kind"]) != "entrance":
				continue
			one["mouths"] += 1
			var got := {}
			for ring: float in [16, 20, 25, 30, 36, 42, 50, 60, 75, 90, 110, 130, 150]:
				for k in 24:
					var p: Vector2 = (st["gate"] as Vector2) + Vector2.from_angle(TAU * k / 24.0) * ring
					for what: String in ["shaft", "river", "hole"]:
						if not got.has(what) and _ok(d, st, p, ring, what):
							got[what] = true
			for w: String in got:
				one[w] += 1
			one["any"] += int(not got.is_empty())
		for w2: String in one:
			all[w2] += one[w2]
		print("OUT ", a, " ", one)
	print("TOTAL ", all)
	quit(0)
func _taken(d: RegionDesign, p: Vector2, m: float) -> bool:
	for s: Dictionary in d.sites:
		for r: Rect2 in s.get("keep_rects", []):
			if r.grow(m).has_point(p):
				return true
	return false
func _road(d: RegionDesign, p: Vector2) -> float:
	var best := 999.0
	for i: int in RegionSites._segments_near(d, p.x - 30, p.y - 30, p.x + 30, p.y + 30, 1.0):
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, Vector2(d._sax[i], d._saz[i]), Vector2(d._sbx[i], d._sbz[i])).distance_to(p) - float(d._shw[i]))
	return best
func _ok(d: RegionDesign, st: Dictionary, p: Vector2, ring: float, what: String) -> bool:
	if (what == "hole") != (ring <= 40.0):
		return false
	var gate: Vector2 = st["gate"]
	var h := d.sample_height(p.x, p.y)
	var up := h - d.sample_height(gate.x, gate.y)
	var water := float(d._query_river_info(p.x, p.y).x)
	if what == "shaft" and up < 2.0 or what == "river" and (water < 3.0 or water > 14.0 or up > -0.25) or what != "river" and water < 6.0:
		return false
	if what == "hole" and (p - gate).dot((st["pos"] as Vector2) - gate) <= 0.0:
		return false
	var lo := h
	var hi := h
	for q: Vector2 in [Vector2(1.5, 1.5), Vector2(-1.5, 1.5), Vector2(1.5, -1.5), Vector2(-1.5, -1.5)]:
		var y := d.sample_height(p.x + q.x, p.y + q.y)
		lo = minf(lo, y)
		hi = maxf(hi, y)
	if hi - lo > 0.75 or d.water_at(p.x, p.y) > lo:
		return false
	if what == "shaft":
		var steep := 0.0
		for q2 in 8:
			var e := p + Vector2.from_angle(TAU * q2 / 8.0) * 10.0
			steep = maxf(steep, absf(d.sample_height(e.x, e.y) - h))
		if steep < 1.5:
			return false
	if _road(d, p) < 4.0 or _taken(d, p, 3.0):
		return false
	# the walk to the mouth, straight or round to one side: no step over 0.7 m in a metre, no water, through nobody's yard
	for side: float in [0.0, 0.35, -0.35, 0.7, -0.7]:
		var mid := (p + gate) * 0.5 + (gate - p).orthogonal() * side
		if _walk(d, p, mid, st) and _walk(d, mid, gate, st):
			return true
	return false
func _walk(d: RegionDesign, a: Vector2, b: Vector2, st: Dictionary) -> bool:
	var n := maxi(int(a.distance_to(b)), 1)
	var was := d.sample_height(a.x, a.y)
	for i in range(1, n + 1):
		var q := a.lerp(b, float(i) / n)
		var y := d.sample_height(q.x, q.y)
		if absf(y - was) > 0.7 or d.water_at(q.x, q.y) > y + 0.3:
			return false
		was = y
		if q.distance_to(st["gate"]) > 6.0 and i % 2 == 0 and _taken(d, q, 0.5):
			return false
	return true
