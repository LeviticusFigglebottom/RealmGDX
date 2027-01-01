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
