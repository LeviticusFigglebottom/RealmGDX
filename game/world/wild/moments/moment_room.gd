extends RefCounted
## Room for a moment out before its place: the evenest round of dry ground, `r` metres wide each way, with nothing standing in it. Asked once
## and kept, in `ready`, when the ground has come (as PlaceMoment.way_out). For a kettle one walks round, a ring, a floor to dance on.

const TURNS: Array[float] = [0.0, 0.4, -0.4, 0.8, -0.8]
const KEEP_M := 6.2                       # so far from the place's own spot: there the key opens the place's card, also while the moment is open


## `outs`: so many metres before the body's front edge its middle may lie, the first of them that will do.
static func even(m: PlaceMoment, outs: Array, r: float) -> Vector3:
	var best := m.at(0.0, m.half.y + float(outs[0]))
	var least := INF
	for out: Variant in outs + [float(outs[-1]) + 3.0, float(outs[-1]) + 6.0]:
		for a: float in TURNS:
			var way := PoiBody.turn(Vector2(sin(a), cos(a)), m.yaw)
			var c := m.at(0.0, m.half.y) + Vector3(way.x, 0.0, way.y) * float(out)
			c.y = PlaceMoments.ground(m.lv, c)
			var bad := absf(a) * 0.2 + maxf(KEEP_M - PlaceMoment.flat(c, m.spot()), 0.0) * 20.0
			for q in 8:
				var turn := TAU * float(q) / 8.0
				bad += m.way_cost(c, Vector3(sin(turn), 0.0, cos(turn)), r - 1.0)
			if bad < least:
				least = bad
				best = c
		if least < 1.0:
			break
	return m.foot(best)


## Room beside a dungeon's mouth: the first thing there is his way in, so it lies before the piece, beside it or behind it, never on the road, the
## walk to it or the piece itself, and KEEP_M and `r` from where the key goes in. `r`: how wide each way. Cheap questions first (road, slope, what
## somebody else holds), the rays only for the best of them. `aside`: another one of this place lies there already, 2 * r off or more.
const ROUND := 20
const WALK_M := 2.2                       # half the walk from the road to the mouth, and a step

static func beside(m: PlaceMoment, r: float, aside: Array = []) -> Vector3:
	var land: WildPlaces.Terrain = m.pm.pl.bodies.terrain
	var mouth := m.spot()
	var all: Array = []
	for out: float in [r + 1.5, r + 4.0, r + 7.0, r + 11.0]:
		for q in ROUND:
			var a := TAU * float(q) / float(ROUND)
			var w := Vector2(sin(a), cos(a))
			var edge := minf(m.half.x / maxf(absf(w.x), 0.001), m.half.y / maxf(absf(w.y), 0.001))
			var l := w * (edge + out)
			var c := m.at(l.x, l.y)
			c.y = PlaceMoments.ground(m.lv, c)
			var bad := out * 0.12 + (1.0 - w.y) * 0.9                       # near, and rather before it than behind
			bad += maxf(KEEP_M + r - PlaceMoment.flat(c, mouth), 0.0) * 20.0
			if l.y > 0.0:                                                   # the walk goes out along +z
				bad += maxf(r + WALK_M - absf(l.x), 0.0) * 6.0
			for o: Vector3 in aside:
				bad += maxf(2.0 * r + 1.0 - PlaceMoment.flat(c, o), 0.0) * 20.0
			if land != null:
				bad += maxf(r + 0.8 - land.road_edge(c.x, c.z), 0.0) * 8.0 + maxf(r + 0.5 - land.river_edge(c.x, c.z), 0.0) * 8.0
				if not land.building_clear(c.x, c.z):
					bad += 30.0
			for k in 8:
				var v := Vector3(sin(TAU * float(k) / 8.0), 0.0, cos(TAU * float(k) / 8.0)) * r
				bad += maxf(absf(PlaceMoments.ground(m.lv, c + v) - c.y) - 0.12 * r, 0.0) * 3.0
			all.append([bad, c])
	all.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var best: Vector3 = all[0][1]
	var least := INF
	for i in mini(8, all.size()):
		var bad := float(all[i][0])
		for k in 8:
			bad += m.way_cost(all[i][1], Vector3(sin(TAU * float(k) / 8.0), 0.0, cos(TAU * float(k) / 8.0)), r - 1.0)
		if bad < least:
			least = bad
			best = all[i][1]
		if least < 1.5:
			break
	return Vector3(best.x, PlaceMoments.ground(m.lv, best), best.z)
