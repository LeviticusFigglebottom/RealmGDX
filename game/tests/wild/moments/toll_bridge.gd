extends RefCounted
## He minds the bar. Looked away from, nobody says more; looked at to the last, they go home; the third is let over when they have told it.
const END := "over"
const END_2 := "back"
const HOUR := 10.0


static func _comes(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	return await t.until(p, func() -> bool: return m.mode == m.TALKS, 40.0)


## Looks at whoever stands there until they have said so many things.
static func _look(t: Variant, p: Variant, m: PlaceMoment, n: int) -> bool:
	for i in 40:
		p.look_at(m.at_)
		if m.said_n >= n or m.mode != m.TALKS:
			break
		await t.until(p, func() -> bool: return m.said_n >= n or m.mode != m.TALKS, 1.0)
	return m.said_n >= n


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 23.0)
	await t.do(p, m, "mind")
	var night: bool = m.mode == m.IDLE and m.num("bar") == 0
	await t.to_hour(p, HOUR)
	await t.do(p, m, "mind")
	await p.walk_keys(m.stand(), 0.5, 6.0)
	var came := await _comes(t, p, m)
	p.look_at(m.me() * 2.0 - m.at_)
	await t.until(p, func() -> bool: return m._away < -1.0, 12.0)
	var mute: bool = m.said_n == 0
	t._gate("TB1", night and came and mute, "by night he sleeps; whoever is not looked at says no more", str(m.pm.said.slice(-1)))
	await _look(t, p, m, 99)
	var home: bool = m.mode == m.HOME and m.num("took") == 0
	await t.until(p, func() -> bool: return m.num("passed") == 1, 20.0)
	t._gate("TB2", home and m.num("passed") == 1 and m.ended() == 0, "looked at too long they go home, and the box is empty", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _comes(t, p, m)
	await _look(t, p, m, 2)
	await t.do(p, m, "lift")
	await t.until(p, func() -> bool: return m.num("passed") == 2, 20.0)
	t._gate("TB3", m.num("took") == 3, "lifted in time they pay by what they have told", "%d copper; %s" % [m.num("took"), str(m.pm.said.slice(-1))])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "mind")
	await p.walk_keys(m.stand(), 0.5, 6.0)
	await _comes(t, p, m)
	await _look(t, p, m, 1)
	await t.do(p, m, "lift")
	var again: bool = m._again
	await t.until(p, func() -> bool: return m.mode == m.WAITS or m.mode == m.COMES, 25.0)
	await _comes(t, p, m)
	t._gate("TB4", again and m.ended() == 0 and m.mode == m.TALKS, "let over before it is told, they come again", str(m.pm.said.slice(-2)))
	await _look(t, p, m, 3)
	await t.do(p, m, "lift")
	await t.until(p, func() -> bool: return m.ended() != 0, 12.0)


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("line") and m.has_thing("bar")


## The third is looked at until they have said all, and the longest silence after it.
static func right_2(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "mind")
	await p.walk_keys(m.stand(), 0.5, 6.0)
	await _comes(t, p, m)
	await _look(t, p, m, 99)
	await t.until(p, func() -> bool: return m.ended() != 0, 12.0)
