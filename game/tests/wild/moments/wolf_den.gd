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


## Nothing of it takes the key from the place's own spot.
static func _clear(m: PlaceMoment) -> bool:
	return m.spots().all(func(s: Dictionary) -> bool: return PlaceMoment.flat(s["at"], m.spot()) >= 3.5)


static func _how_near(m: PlaceMoment) -> String:
	return str(m.spots().map(func(s: Dictionary) -> String: return "%s %.1f m" % [s["key"], PlaceMoment.flat(s["at"], m.spot())]))


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	t._gate("WD0", _clear(m), "its key keeps clear of the spot where the place's own card is opened", _how_near(m))
	await t.to_hour(p, 12.0)
	await t.do(p, m, "sit")
	var by_day: bool = m.mode == m.SITS and m.num("quarter") == 0
	await t.to_hour(p, HOUR)
	await p.walk_keys(m.stand() + m._in.cross(Vector3.UP) * 17.0, 0.6, 12.0)
	var out_there: bool = not m.peace()
	await p.walk_keys(m.stand(), 0.6, 12.0)
	t._gate("WD4", by_day and out_there and m.peace() and m.fire().is_finite() and m.pm.at_a_fire(m.me()), "at her fire the wood's pack keeps the peace, and no farther off than that")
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
	t._gate("WD0", _clear(m), "half way too its key keeps clear of the spot where the place's own card is opened", _how_near(m))
	await t.do(p, m, "find", 40.0)
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("stone") and m.has_thing("bed") and m.spots().is_empty() and not m.host_rows("stays").is_empty()


## For moment_shots.gd: the stone and who sits there; the five, looked round for from the stone; what lies out there; what stays.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var up := Vector3(0.0, 1.65, 0.0)
	await t.view(m, "stone", m.stand() + m._in * 2.2 + m._in.cross(Vector3.UP) * 0.8 + up, m.stone + Vector3(0.0, 0.7, 0.0))
	await _round(t, p, m)
	await t.view(m, "eyes", m.stand() + up, m.rim(m.empty_n) + Vector3(0.0, 0.7, 0.0), 90.0)
	await t.view(m, "eyes_other", m.stand() + up, m.rim(m.empty_n + 2) + Vector3(0.0, 0.7, 0.0), 90.0)
	m.put("quarter", m.empty_n + 1)
	m.put("heard", 1)
	m.again()
	var to: Vector3 = m.way_of(m.empty_n)
	await p.walk_keys(m._land(m.there - to * 3.0), 0.3, 40.0)
	await t.view(m, "there", m.there - to * 1.9 + m._side() * 0.5 + up, m.there + Vector3(0.0, 0.25, 0.0))
	await t.view(m, "there_from_far", m.there - to * 14.0 + up, m.there + Vector3(0.0, 0.8, 0.0))
	for e in 2:
		m.put("end", e + 1)
		m.again()
		await t.view(m, "after%d" % (e + 1), m.there - to * 3.0 + m._side() * 0.6 + up, m.there + Vector3(0.0, 0.25, 0.0))
	await p.walk_keys(m.stand(), 0.3, 40.0)
	await t.view(m, "after2_stone", m.stand() + m._in * 2.2 + up, m.stone + Vector3(0.0, 0.7, 0.0))
