extends RefCounted
## The dog goes the round; done in another order nobody has seen anything; done as the dog did it he is asked to sit, and asked.
const END := "one"
const HOUR := 10.0


static func _watch(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.do(p, m, "dog")
	return await t.until(p, func() -> bool: return m.mode == m.WATCHES, 90.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var seen: bool = await _watch(t, p, m)
	var told: int = m.pm.said.filter(func(s: String) -> bool: return m.STATIONS.any(func(k: String) -> bool: return s == m.word("dog_" + k))).size()
	t._gate("NC1", seen and told == 4 and m.step == 0, "the dog goes four stations, and waits at each", "%d told" % told)
	await t.do(p, m, String(m.round_()[0]))
	var one: int = m.step
	await t.do(p, m, String(m.round_()[2]))
	t._gate("NC2", one == 1 and m.step == 0 and m.num("slips") == 1 and m.num("manners") == 0, "out of order nobody has seen anything", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var seen: bool = await _watch(t, p, m)
	for s: String in m.round_():
		await t.do(p, m, s)
	t._gate("NC3", seen and m.num("manners") == 1 and m.ended() == 0, "as the dog did it: he may sit down")
	await p.press_card("leave")
	await p.close_all()


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "sit")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("cushion")
