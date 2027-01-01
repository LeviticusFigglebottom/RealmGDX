extends RefCounted
## Four things out of the house: every one costs a piece of it from the back. What can be had is worked out first; he goes for what was dear, or for what is worth something.
const END := "dear"
const END_2 := "worth"
const FIRST := "talk"
const HOUR := 14.0


## Four things in an order in which each can still be had, three or more of them (not) worth something.
static func _plan(m: PlaceMoment, worth: int, has: Array = []) -> Array:
	var rows: Array = m.things()
	return m.plan(func(s: Array) -> bool:
		return s.size() == 4 and s.slice(0, has.size()) == has and s.filter(func(i: int) -> bool: return int(rows[i]["worth"]) == worth).size() >= 3)


static func _carry(t: Variant, p: Variant, m: PlaceMoment, i: int) -> void:
	if await t.do(p, m, "take%d" % i):
		await t.do(p, m, "lay")
		await p.frames(20)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var a := _plan(m, 1)
	var b := _plan(m, 0)
	t._gate("SI1", a.size() == 4 and b.size() == 4 and m.verdict(a, m.things()) == "worth" and m.verdict(b, m.things()) == "dear", "four things can be had either way", "%s %s" % [a, b])
	t._gate("SI1p", m.plan(func(s: Array) -> bool: return s.has(0) and s.has(1)).is_empty(), "planted: both things from the very back cannot be had")
	var two_two: Array = m.plan(func(s: Array) -> bool: return s.size() == 4 and s.filter(func(i: int) -> bool: return int(m.things()[i]["worth"]) == 1).size() == 2)
	t._gate("SI2", two_two.size() == 4 and m.verdict(two_two, m.things()) == ("worth" if int(m.things()[int(two_two[0])]["worth"]) == 1 else "dear"), "two and two, and the first decides", str(two_two))
	await t.do(p, m, "talk")
	await p.close_all()
	for n in 2:
		await t.do(p, m, "take4")
		t._gate("SI3", m.has == 4 and m.spots().size() == 2, "he has one thing in his arms, and can take no second")
		await t.do(p, m, "back")
	t._gate("SI4", m.steps() == 0 and m.has == -1 and m.pm.said.has(m.word("back2")), "put back twice, nothing is lost, and he is told how it goes")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _carry(t, p, m, _plan(m, 0)[0])
	t._gate("SI5", m.steps() == 1 and not m.has_thing("strip0") or m._falls.has("strip0"), "one thing out, and the back of the house goes", str(m.pm.said.slice(-1)))
	t._gate("SI6", m.spots().size() == 5, "what stood there cannot be had any more", str(m.spots().size()))


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for i: int in _plan(m, 0, m.out()).slice(m.steps()):
		await _carry(t, p, m, i)
	await t.until(p, func() -> bool: return m.ended() != 0, 6.0)


static func right_2(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var way := _plan(m, 1, m.out())
	for i: int in way.slice(m.steps()):
		await _carry(t, p, m, i)
	await t.until(p, func() -> bool: return m.ended() != 0, 6.0)


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("smooth") and m.has_thing("cover") and not m.has_thing("strip3") and m.out().all(func(i: int) -> bool: return m.has_thing("it%d" % i))


## For the picture tool.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var b := Basis(Vector3.UP, m.yaw)
	var c: Vector3 = m.mid_
	await t.view(m, "whole", c + b * Vector3(4.5, 4.2, 9.5), c + Vector3(0.0, 0.8, 0.0))
	await t.view(m, "eye", c + b * Vector3(-0.6, 1.75, 6.2), c + b * Vector3(0.0, 0.9, -1.0))
	m.put("met", 1)
	await t.view(m, "in", c + b * Vector3(0.3, 1.9, 2.4), c + b * Vector3(0.0, 0.5, -1.6))
	await _carry(t, p, m, _plan(m, 1)[0])
	await p.frames(110)
	await _carry(t, p, m, _plan(m, 1)[1])
	await p.frames(8)
	await t.view(m, "goes", c + b * Vector3(3.8, 3.6, 7.5), c + b * Vector3(0.0, 0.6, -0.5))
	await p.frames(120)
	await t.view(m, "hole", c + b * Vector3(1.2, 2.6, 4.6), c + b * Vector3(0.0, 0.0, -2.0))
	for e: String in ["worth", "dear"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 15.0)
		m.end(e)
		if e == "dear":
			m.put("end_day", m.day() - 5)
			m.again()
		await t.view(m, "after_" + e, c + b * Vector3(2.6, 2.6, 8.0), c + b * Vector3(0.0, 0.7, 1.2))
