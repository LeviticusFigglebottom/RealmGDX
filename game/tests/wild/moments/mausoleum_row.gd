extends RefCounted
## Somebody is at home. By day nothing burns; whoever runs after the light loses a chain; whoever hangs a chain behind it corners it.
const END := "stay"
const HOUR := 22.0


static func _lit(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	return await t.until(p, func() -> bool: return m.here >= 0, 8.0)


## Down the middle of the street, and in to a gate.
static func _to(p: Variant, m: PlaceMoment, i: int, near_m := 0.6) -> void:
	var z: float = m.local(m.before(i, 1.2)).y
	if absf(m.local(m.me()).x) > 1.6 and absf(m.local(m.me()).y - z) > 2.0:
		await p.walk_keys(m.at(0.0, m.local(m.me()).y), 0.5, 6.0)
	await p.walk_keys(m.at(0.0, z), 0.5, 25.0)
	await p.walk_keys(m.before(i, 1.2), near_m, 6.0)


static func _hang(t: Variant, p: Variant, m: PlaceMoment, i: int) -> bool:
	for tries in 3:
		if m.here == i:                                         # it is in there: near enough, and it goes
			await _to(p, m, i, 1.2)
			await p.frames(10)
		await _to(p, m, i)
		p.look_at(m.gates[i]["pos"])
		await p.frames(12)
		await p.key("E")
		await p.frames(6)
		if m.is_shut(i):
			return true
	return false


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 12.0)
	await t.do(p, m, "chains")
	var day: bool = m.num("chains") == 0 and m.here < 0
	await t.to_hour(p, HOUR)
	await t.do(p, m, "chains")
	var lit := await _lit(t, p, m)
	t._gate("MR1", day and lit and m.num("chains") == 1, "by day there is nobody; by night there is a light", "%d gates, behind the %d. %s" % [m.gates.size(), m.here, str(m.pm.said.slice(-1))])
	var first: int = m.here
	await _hang(t, p, m, first)
	var hung: bool = m.is_shut(first)
	for n in 5:                                                # and now only after it
		await _lit(t, p, m)
		if not m.is_shut(first):
			break
		await _to(p, m, m.here, 1.0)
		await p.frames(10)
	t._gate("MR2", hung and not m.is_shut(first) and m.ended() == 0, "whoever only runs after it loses a chain", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _lit(t, p, m)
	await _hang(t, p, m, m.here)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for n in 12:
		await _lit(t, p, m)
		if m.cornered():
			break
		await _hang(t, p, m, m.here if m.here >= 0 else m.open_ones()[0])
	var i: int = m.here
	await _to(p, m, i)
	await p.frames(60)
	t._gate("MR3", m.cornered() and m.here == i and m.open_ones().size() == 1, "with one gate left it stays where it is", "%d chains of %d gates" % [m.gates.size() - 1, m.gates.size()])
	p.look_at(m.gates[i]["pos"])
	await t.do(p, m, "knock")
	await p.press_card(END)


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("mat") and m.has_thing("light") and m.num("home") > 0
