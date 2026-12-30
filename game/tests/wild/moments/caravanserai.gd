extends RefCounted
## What he tells goes from mouth to mouth. Set right once and let go three times it is neither, and is sent back; set right four times it
## goes out of the gate as it was; never set right it goes out grown, and that is asked as well.
const END := "true"
const HOUR := 18.0
const WAY := [[0.0, 14.5], [0.0, 5.0]]


## Follows it round, and at the first `n` mouths says how it was. Gives how often he was in time.
static func _follow(t: Variant, p: Variant, m: PlaceMoment, n: int) -> int:
	if not await t.do(p, m, "tell"):
		return -1
	await p.close_all()
	var was: int = m.right
	for i in 4:
		if i < n:
			await p.walk_keys(m.hub(), 1.6, 8.0)
			await p.walk_keys(m.before(m.order[i]), 0.6, 10.0)
			p.look_at(m.seat(m.order[i]))
		await t.until(p, func() -> bool: return m.step > i or (m.mode == m.HEARD and m.step == i) or m.mode == m.QUIET, 20.0)
		if i < n and m.mode == m.HEARD:
			await p.key("E")
		await t.until(p, func() -> bool: return m.step > i or m.mode == m.QUIET, 20.0)
	await t.until(p, func() -> bool: return m.mode == m.QUIET, 20.0)
	return m.right - was


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 11.0)
	await t.do(p, m, "tell")
	t._gate("CS1", m.mode == m.QUIET and not m._here, "by day there is nobody to tell it to", str(m.pm.said.slice(-1)))
	await t.to_hour(p, HOUR)
	await p.frames(10)
	var apart := INF
	for a: String in m._seats:
		for b: String in m._seats:
			if a != b:
				apart = minf(apart, m.flat(m.seat(a), m.seat(b)))
	t._gate("CS2", m._here and m._seats.size() == 5 and apart > 2.9, "five sit in the court, apart", "the nearest two %.1f m" % apart)
	await _follow(t, p, m, 1)
	t._gate("CS3", m.num("sent") == 1 and m.num("got") == 0 and m.ended() == 0, "set right once and three times not, it is sent back", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _follow(t, p, m, 0)
	t._gate("CS4", m.num("got") == 1, "never set right it comes to the gate grown", str(m.pm.said.slice(-2)))
	var n := 0
	for tries in 4:                       # (somebody may be in his way in the living court)
		n = await _follow(t, p, m, 4)
		if m.num("got") == 5:
			break
	t._gate("CS5", m.num("got") == 5, "set right at four mouths it comes to the gate as it was", "in time at %d" % n)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "gate")
	await p.press_card("true")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("board") and not m.folks.has_person("gate")
