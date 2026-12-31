extends RefCounted
## Set down beside the line, she calls and stands off, and he is told to which side; set down on the rock itself, two lights are one. Where her
## light stands over the gap, she comes in.
const END := "one"
const HOUR := 22.0


static func _set_at(t: Variant, p: Variant, m: PlaceMoment, to: Vector3) -> void:
	if m.mode == m.STANDS:
		await t.do(p, m, "take")
		await p.press_card("go")
	await p.walk_keys(to, 0.3, 20.0)
	p.look_at(m.me() - m.inland * 20.0)
	await p.frames(8)
	await p.key("E")
	await p.frames(6)


## Nothing of it takes the key from the place's own spot.
static func _clear(m: PlaceMoment) -> bool:
	return m.spots().all(func(s: Dictionary) -> bool: return PlaceMoment.flat(s["at"], m.spot()) >= 3.5)


static func _how_near(m: PlaceMoment) -> String:
	return str(m.spots().map(func(s: Dictionary) -> String: return "%s %.1f m" % [s["key"], PlaceMoment.flat(s["at"], m.spot())]))


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	t._gate("WL0", _clear(m), "its key keeps clear of the spot where the place's own card is opened", _how_near(m))
	await t.to_hour(p, 12.0)
	await t.do(p, m, "take")
	var by_day: bool = m.mode == m.STANDS and m.num("met") == 0
	await t.to_hour(p, HOUR)
	var off: Vector3 = m._right() * 2.4
	if m.beside(m.lamp_at) < 0.0:
		off = -off
	await _set_at(t, p, m, m._land(m.on_line(13.5) + off))
	t._gate("WL1", by_day and m.num("tries") == 1 and m.num("in") == 0 and m.mode == m.STANDS, "by day there is nobody out there; set down beside the line, she stands off", "%.1f m beside; %s" % [m.beside(m.lamp_at), m.pm.said.slice(-1)])
	await _set_at(t, p, m, m._land(m.on_line(15.5) + off * 0.8))
	var said := String(m.pm.said[-1])
	t._gate("WL2", m.num("tries") == 2 and m.num("in") == 0 and m.ended() == 0 and said.contains(" %d " % roundi(absf(m.beside(m.me())) / 0.8)), "the second time he is told how far, and to which side", said)


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 4:
		await _set_at(t, p, m, m.on_line(14.0 + float(tries)))
		if m.mode == m.COMES:
			break
	var on: bool = m.mode == m.COMES
	await t.until(p, func() -> bool: return m.num("in") != 0, 30.0)
	t._gate("WL3", on and m.num("in") == 1 and m.ended() == 0 and absf(m.beside(m.lamp_at)) < 0.1, "where her light stands over the gap, the ship comes in", str(m.pm.said.slice(-1)))
	await p.press_card("leave")
	await p.close_all()


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	t._gate("WL0", _clear(m), "half way too its key keeps clear of the spot where the place's own card is opened", _how_near(m))
	await t.do(p, m, "ashore")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("lantern") and m.has_thing("hers") and m.has_thing("glim") and m.spots().is_empty() and not m.has_thing("ship")


## For moment_shots.gd: what he sees with the lantern in his hand, beside the line and in it, near and far; she comes; what stays.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var up := Vector3(0.0, 1.65, 0.0)
	await t.view(m, "first", m.first_place() + m.inland * 3.0 + up, m.gap + Vector3(0.0, 1.0, 0.0))
	m.put("met", 1)
	m._take()
	m._drift = 9.0                             # she stands well to one side of the gap
	for a: Array in [["wrong_left", 14.0, -3.2], ["wrong_right", 14.0, 3.2], ["right", 14.0, 0.0], ["right_far", 22.0, 0.0]]:
		await p.walk_keys(m._land(m.on_line(a[1]) + m._right() * float(a[2])), 0.15, 20.0)
		p.look_at(m.gap)
		await t.view(m, String(a[0]), m.me() + up, m.gap + Vector3(0.0, 2.0, 0.0))
	await p.walk_keys(m.on_line(14.0), 0.15, 20.0)
	p.look_at(m.gap)
	await p.frames(4)
	m._set_down()
	await p.frames(420)
	await t.view(m, "comes", m.on_line(16.0) + m._right() * 1.5 + up, m.gap + Vector3(0.0, 2.0, 0.0))
	await t.until(p, func() -> bool: return m.num("in") != 0, 30.0)
	await t.view(m, "in", m.on_line(16.0) + m._right() * 1.5 + up, m.rock + Vector3(0.0, 1.0, 0.0))
	for e in 2:
		m.put("end", e + 1)
		m.again()
		await t.view(m, "after%d" % (e + 1), m.on_line(18.0) + m._right() * 1.5 + up, m.on_line(4.0) + Vector3(0.0, 1.0, 0.0))
