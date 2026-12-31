extends RefCounted
## One howls; five answer, and one quarter stays empty. Howled at somebody who has answered, he only answers again; howled to where nobody
## was, the sixth is heard, and lies out there.
const END := "one"
const HOUR := 22.0


static func _round(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	if not await t.do(p, m, "sit"):
		return false
	await p.press_card("go")
	return await t.until(p, func() -> bool: return m.mode == m.LISTENS, 40.0)


static func _howl(t: Variant, p: Variant, m: PlaceMoment, q: int) -> void:
	if PlaceMoment.flat(m.me(), m.stand()) > 1.4:
		await p.walk_keys(m.stand(), 0.6, 8.0)
	p.look_at(m.me() + m.way_of(q) * 20.0)
	await p.frames(8)
	await p.key("E")
	await t.until(p, func() -> bool: return m.mode != m.HEARS, 8.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 12.0)
	await t.do(p, m, "sit")
	var by_day: bool = m.mode == m.SITS and m.num("quarter") == 0
	await t.to_hour(p, HOUR)
	var five := await _round(t, p, m)
	var eyes: int = m.lies("eyes").filter(func(x: Transform3D) -> bool: return x.origin.y > m.floor_y - 30.0).size()
	var free := true
	for r: Dictionary in m.host_rows("pack"):
		free = free and int(r["q"]) != m.empty_n
	t._gate("WD1", by_day and five and m.said_n == 5 and eyes == 5 and free, "by day nobody counts; by night five answer, and one quarter stays empty", str(m.pm.said.slice(-1)))
	await _howl(t, p, m, m.empty_n + 2)
	await _howl(t, p, m, m.empty_n + 5)
	t._gate("WD2", m.num("wrong") == 2 and m.num("heard") == 0 and m.ended() == 0, "howled at those who have answered they only answer again, and he is told more", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if m.mode != m.LISTENS:
		await _round(t, p, m)
	await _howl(t, p, m, m.empty_n)
	var d: float = PlaceMoment.flat(m.there, m.stone)
	t._gate("WD3", m.num("heard") == 1 and m.ended() == 0 and d > 20.0 and PlaceMoment.flat(m.there, m.at(0.0, 0.0)) > 22.0, "howled to where nobody was, somebody answers, far from the den", "%.0f m out; %s" % [d, m.pm.said.slice(-1)])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "find", 40.0)
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("stone") and m.has_thing("bed") and m.spots().is_empty() and not m.host_rows("stays").is_empty()
