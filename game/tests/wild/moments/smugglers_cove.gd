extends RefCounted
## The light lies on what it lies on: caught in it he goes back and begins again, and a run is heard and turns it to him. Behind a stone till
## the man is by, and then on, while his back is turned: so it comes up to the cart.
const END := "one"
const HOUR := 22.5


static func _take(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	for tries in 3:
		if m.carries:
			break
		await t.do(p, m, "take")
		await p.press_card("go")
	return m.carries


## Till the man comes towards the path and has gone by a point of the way: his back is to all that lies beyond.
static func _is_by(t: Variant, p: Variant, m: PlaceMoment, a: float) -> void:
	await t.until(p, func() -> bool: return m.man_way < 0.0 and m.man_does == m.WALKS and m.along(m.man) < a - 1.0, 70.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 12.0)
	await t.do(p, m, "take")
	var by_day: bool = not m.carries and m.num("met") == 0
	await t.to_hour(p, HOUR)
	var took := await _take(t, p, m)
	await t.until(p, func() -> bool: return m.man_way > 0.0 and m.along(m.man) > 9.0, 60.0)
	await p.walk_keys(m._land(m.from + m._way * 5.0), 0.5, 4.0, true)
	var ran: bool = m.man_does == m.TURNS or m.num("tries") > 0
	t._gate("SC1", by_day and took and ran, "by day nobody carries anything; a run is heard, and he turns", str(m.pm.said.slice(-1)))
	await t.until(p, func() -> bool: return not m.carries, 60.0)      # he stands about on the open path until the light comes round
	t._gate("SC2", m.num("tries") == 1 and not m.carries and m.num("over") == 0 and m.ended() == 0 and PlaceMoment.flat(m.get_thing("load").global_position, m.from) < 0.5, "in the light he is wished a good evening, and it is back at the path", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var hid := 0
	for tries in 5:
		await t.until(p, func() -> bool: return m.man_way > 0.0 and m.along(m.man) > 11.0 and m.man_does == m.WALKS, 70.0)
		if not await _take(t, p, m):
			continue
		await p.walk_keys(m.behind(0), 0.35, 8.0)
		var had: int = m.num("tries")
		for i in 2400:                         # behind the stone he waits till the man is by
			if not m.carries or m.man_way < 0.0 and m.man_does == m.WALKS and m.along(m.man) < m.along(m.stones[0]) - 1.0:
				break
			if m.lit(m.me()) and m.hidden(m.me()):
				hid += 1
			await p.frames(1)
		if not m.carries or m.num("tries") != had:
			continue
		await p.walk_keys(m._land(m.from + m._way * (m._long * 0.25 - 1.0)), 0.4, 5.0)      # round the stone, by the middle
		await p.walk_keys(m.to - m._way * 0.4, 0.5, 20.0)
		if m.carries:
			break
	await t.do(p, m, "give")
	t._gate("SC3", m.num("over") == 1 and hid > 20 and m.ended() == 0, "behind a stone the light goes over him, and while the man's back is turned it comes up", "%d frames in the light behind the stone; seen %d times" % [hid, m.num("tries")])
	await p.close_all()


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "ride")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("stays") and not m.has_thing("ride") and not m.has_thing("load") and m.spots().is_empty()
