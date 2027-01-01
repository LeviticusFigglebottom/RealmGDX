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
## walk to it or the piece itself, and KEEP_M and `r` from where the key goes in. `r`: how wide each way. Cheap questions first (road, slope, height,
## what somebody else holds), then the walk there, the rays only for the best of them. `aside`: another one of this place lies there already, 2 * r
## off or more. A mouth stands in a hill more often than not: what lies on top of it is as near as the crow flies and nobody gets there.
const ROUND := 20
const WALK_M := 2.2                       # half the walk from the road to the mouth, and a step
const OUTS: Array[float] = [1.5, 4.0, 7.0, 11.0, 16.0, 22.0]
const CLIMB := 0.75                       # metres up or down in a metre that one still walks
static var planted_flat := false          # planted fault: the height is not asked, and the basin stands on the cliff (1 January, seed 5)

static func beside(m: PlaceMoment, r: float, aside: Array = []) -> Vector3:
	var land: WildPlaces.Terrain = m.pm.pl.bodies.terrain
	var mouth := m.spot()
	var all: Array = []
	for o_: float in OUTS:
		var out := r + o_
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
			if not planted_flat:
				bad += maxf(absf(c.y - m.floor_y) - 1.0 - 0.1 * out, 0.0) * 2.0
			bad += uneven(m, c, r) * 3.0
			all.append([bad, c])
	all.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	if not planted_flat:
		for i in mini(24, all.size()):                                      # can he walk there at all?
			all[i][0] = float(all[i][0]) + maxf(steep_to(m, all[i][1]) - CLIMB, 0.0) * 14.0
		all = all.slice(0, 24)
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


## How far the ground of that round is from lying even: over what a gentle slope may have, all its eight ends and halfway there, in metres.
static func uneven(m: PlaceMoment, c: Vector3, r: float) -> float:
	var out := 0.0
	for k in 8:
		var v := Vector3(sin(TAU * float(k) / 8.0), 0.0, cos(TAU * float(k) / 8.0)) * r
		out += maxf(absf(PlaceMoments.ground(m.lv, c + v) - c.y) - 0.12 * r, 0.0)
		out += maxf(absf(PlaceMoments.ground(m.lv, c + v * 0.5) - c.y) - 0.08 * r, 0.0)
	return out


## His walk from before the mouth to `c`, round the piece on that side (-1 or 1): through it he would stand in its stair.
static func round_to(m: PlaceMoment, c: Vector3, side: float) -> Array[Vector3]:
	var front := m.half.y + 2.0
	var way: Array[Vector3] = [m.at(0.0, front)]
	var l := m.local(c)
	if l.y < front:
		way.append(m.at(side * (m.half.x + 2.0), front))
		if l.y < -m.half.y and l.x * side < m.half.x + 2.0:
			way.append(m.at(side * (m.half.x + 2.0), -front))
	way.append(c)
	return way


## The steepest metre on that walk.
static func steepest(m: PlaceMoment, way: Array[Vector3]) -> float:
	var worst := 0.0
	for i in range(1, way.size()):
		var n := maxi(ceili(PlaceMoment.flat(way[i - 1], way[i])), 1)
		var was := PlaceMoments.ground(m.lv, way[i - 1])
		for k in range(1, n + 1):
			var y := PlaceMoments.ground(m.lv, way[i - 1].lerp(way[i], float(k) / float(n)))
			worst = maxf(worst, absf(y - was))
			was = y
	return worst


## ... by whichever side is easier; on even ground the nearer one.
static func steep_to(m: PlaceMoment, c: Vector3) -> float:
	return minf(steepest(m, round_to(m, c, -1.0)), steepest(m, round_to(m, c, 1.0)))


static func side_to(m: PlaceMoment, c: Vector3) -> float:
	var near_ := 1.0 if m.local(c).x >= 0.0 else -1.0
	return near_ if steepest(m, round_to(m, c, near_)) <= CLIMB else (near_ if steepest(m, round_to(m, c, near_)) <= steepest(m, round_to(m, c, -near_)) else -near_)
