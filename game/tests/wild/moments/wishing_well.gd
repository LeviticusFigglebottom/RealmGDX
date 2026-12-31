extends RefCounted
## Whoever stands in the light of the lantern with it is seen, and the wish does not count; what was not wished for is laid aside. Round through
## the dark, the right thing on the path and away from it again, and it simply lay there. In the third tale he ought to be seen.
const END := "one"
const HOUR := 18.0


static func _taken(m: PlaceMoment, i: int) -> bool:
	return m.carries == i


## A point beside the path: `k` metres along it, `off` to the side on which he is.
static func _by(m: PlaceMoment, k: float, off: float) -> Vector3:
	var d: Vector3 = (m.way[2] - m.way[1])
	d.y = 0.0
	var side := d.normalized().cross(Vector3.UP)
	if side.dot(m.me() - m.on_way(k)) < 0.0:
		side = -side
	return m.foot(m.on_way(k) + side * off)


## They are on their way home, and he has heard what it is.
static func _hear(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_spot(p, m, "lean")
	if m.num("wished") == 0:
		await t.until(p, func() -> bool: return m.num("wished") != 0, 60.0)
	await t.do(p, m, "lean")
	await p.close_all()


## The thing, and past them in a wide arc, and on to the path in front of them, out of the light. False when he was too late.
static func _ahead(t: Variant, p: Variant, m: PlaceMoment, i: int) -> bool:
	await t.do(p, m, "take%d" % i)
	if not _taken(m, i):
		return false
	await t.until(p, func() -> bool: return m.mode == m.GOES, 40.0)
	await p.walk_keys(_by(m, maxf(m.s, 8.0), 17.0), 1.5, 20.0, true)
	var goal: float = minf(m.s + 34.0, m.long() - 4.0)
	await p.walk_keys(_by(m, goal, 17.0), 1.5, 30.0, true)
	await p.walk_keys(m.on_way(goal), 0.8, 12.0, true)
	return m.mode == m.GOES and not m.spoilt and m.carries == i


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _hear(t, p, m)
	t._gate("WW1", m.num("heard") == 1 and m.ended() == 0, "the well says it once more", str(m.num("wished")))
	var open: bool = int(m.rule("open")) != 0
	var bad := 0
	# What was not wished for, laid before them unseen.
	for tries in 3:
		if await _ahead(t, p, m, bad):
			await t.do(p, m, "lay", 4.0)
			await p.walk_keys(_by(m, m.laid_s, 18.0), 1.0, 12.0, true)
			await t.until(p, func() -> bool: return m.num("missed") > 0 or m.mode == m.NOBODY or m.spoilt, 60.0)
			if m.num("missed") > 0:
				break
		await _hear(t, p, m)
	t._gate("WW2", m.num("missed") == 1 and m.num("seen") == 0 and m.num("given") == 0 and m.ended() == 0, "what was not wished for is laid aside", str(m.pm.said.slice(-1)))
	if open:
		return
	# The right thing, in the light of the lantern.
	await _hear(t, p, m)
	for tries in 3:
		await t.do(p, m, "take%d" % int(m.rule("want")))
		await t.until(p, func() -> bool: return m.mode == m.GOES, 40.0)
		await p.walk_keys(_by(m, m.s + 9.0, 7.0), 1.0, 25.0, true)
		await p.walk_keys(m.on_way(minf(m.s + 7.0, m.long())), 0.8, 8.0, true)
		await t.until(p, func() -> bool: return m.num("seen") > 0, 3.0)
		if m.num("seen") > 0:
			break
		await _hear(t, p, m)
	t._gate("WW3", m.num("seen") == 1 and m.num("given") == 0 and m.carries < 0 and m.ended() == 0, "whoever is seen with it has spoilt the wish", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _hear(t, p, m)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var open: bool = int(m.rule("open")) != 0
	for tries in 4:
		await _hear(t, p, m)
		if open:
			await t.until(p, func() -> bool: return m.mode == m.GOES and m.s > 9.0, 60.0)
			await p.walk_keys(_by(m, m.s + 8.0, 6.0), 1.0, 25.0, true)
			await p.walk_keys(m.on_way(m.s + 6.0), 0.8, 8.0)
			await t.until(p, func() -> bool: return m.num("given") != 0, 4.0)
		elif await _ahead(t, p, m, int(m.rule("want"))):
			await t.do(p, m, "lay", 4.0)
			await p.walk_keys(_by(m, m.laid_s, 18.0), 1.0, 12.0, true)
			await t.until(p, func() -> bool: return m.num("given") != 0 or m.mode == m.NOBODY or m.spoilt, 60.0)
		if m.num("given") != 0:
			break
	t._gate("WW4", m.num("given") == 1 and m.ended() == 0, "stood in the light, and is asked to sit down" if open else "it simply lay there", "seen %d times" % m.num("seen"))
	if not "one" in p.card_ids():
		await t.do(p, m, "last")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("stays") and not m.has_thing("thing0") and m.spots().is_empty()
