extends RefCounted
## Timber: a notch against lean and wind and the tree sits back on the axe; the right side for the wind, five strokes, and away to the side.
const END := "clean"


## A wind towards one of the tree's four sides, with 9 m/s it pushes with all it has.
static func _wind(m: PlaceMoment, side: int, mps: float) -> Dictionary:
	return {"to": m.way_of(side), "mps": mps, "wet": false, "from_deg": 0}


## Round the stump, not through it, to where the key does `key`.
static func _go(t: Variant, p: Variant, m: PlaceMoment, key: String) -> bool:
	var s: Dictionary = t.spot_of(m, key)
	if s.is_empty():
		return false
	var to := Vector2((s["at"] as Vector3).x - m.foot_at.x, (s["at"] as Vector3).z - m.foot_at.z).normalized()
	for i in 4:
		var now: Vector3 = m.me() - m.foot_at
		var from := Vector2(now.x, now.z)
		if from.length() > 5.0 or absf(from.angle_to(to)) < 0.9:
			break
		var on := from.normalized().rotated(clampf(from.angle_to(to), -1.0, 1.0)) * 2.5
		await p.walk_keys(m.foot_at + Vector3(on.x, 0.0, on.y), 0.5, 5.0)
	return await t.to_spot(p, m, key)


static func _strokes(p: Variant, m: PlaceMoment, n: int) -> void:
	for i in n:
		await p.key("E")
		await p.frames(20)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var fair := true                         # whatever the wind, one side at least is good
	for i in 48:
		var w := {"to": Vector2.from_angle(TAU * float(i % 16) / 16.0), "mps": [0.0, 5.0, 20.0][i / 16]}
		fair = fair and [0, 1, 2, 3].any(func(n: int) -> bool: return m.outcome(n, w) == "clean")
	t._gate("WC1", fair and m.outcome(0, _wind(m, 0, 0.0)) == "roof" and m.outcome(1, _wind(m, 1, 0.0)) == "hung", "in every wind there is a good side; towards the lean-to and towards the next tree there is none")
	var lean: int = m.leans()
	var against: int = (lean + 2) % 4
	m.pm.wind_said = _wind(m, lean, 9.0)
	await _go(t, p, m, "n%d" % against)
	await p.key("E")
	var cut: bool = m.num("notch") == against + 1
	await _go(t, p, m, "cut")
	await _strokes(p, m, 5)
	t._gate("WC2", cut and m.num("notch") == 0 and m.num("cuts") == 0 and m.ended() == 0 and m.has_thing("tree"), "against its lean and the wind it sits back on the axe", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var lean: int = m.leans()
	m.pm.wind_said = _wind(m, (lean + 2) % 4, 6.0)      # the wind has gone round: now it helps
	await _go(t, p, m, "n%d" % ((lean + 2) % 4))
	await p.key("E")
	await _go(t, p, m, "cut")
	await _strokes(p, m, 2)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	m.pm.wind_said = _wind(m, (m.leans() + 2) % 4, 6.0)
	await _go(t, p, m, "cut")
	await _strokes(p, m, 3)
	var cracks: bool = m.mode == m.CRACKS
	var v: Vector2 = m.falls.rotated(PI * 0.6)
	await p.walk_keys(m.foot_at + Vector3(v.x, 0.0, v.y) * 7.0, 0.5, 2.2)
	t._gate("WC3", cracks and not m.struck(m.me()), "he is to the side of it when it goes", "%.1f m from its foot" % m.flat(m.me(), m.foot_at))
	await t.until(p, func() -> bool: return m.ended() != 0, 8.0)
	t._gate("WC4", m.num("struck") == 0, "it has not touched him")
	m.pm.wind_said = {}


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return (m.has_thing("log") or m.has_thing("boards")) and not m.has_thing("tree")
