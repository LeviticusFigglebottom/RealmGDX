extends RefCounted
## It runs at whoever stands before the thing. Gone while it still paws, it follows him; there when it comes, he sits in the grass; one step
## aside when its eyes are shut, and it finds the thing. Three times.
const END := "one"
const HOUR := 10.0


static func _stand(p: Variant, m: PlaceMoment) -> void:
	if PlaceMoment.flat(m.me(), m.stand()) > 0.7:
		await p.walk_keys(m.stand(), 0.4, 8.0)


## Waits for it to come round and paw.
static func _paws(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await _stand(p, m)
	return await t.until(p, func() -> bool: return m.mode == m.PAWS, 25.0)


static func _aside(p: Variant, m: PlaceMoment) -> void:
	await p.walk_keys(m.me() + m.lane.cross(Vector3.UP) * 2.4, 0.3, 1.6)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.press_card("go")
	var pawed := await _paws(t, p, m)
	await _aside(p, m)
	t._gate("ML1", pawed and m.num("early") == 1 and m.num("hits") == 0, "gone while it paws, it does not run", str(m.pm.said.slice(-1)))
	await _paws(t, p, m)
	await t.until(p, func() -> bool: return m.num("late") > 0 or m.num("hits") > 0, 8.0)
	t._gate("ML2", m.num("late") == 1 and m.num("hits") == 0 and m.ended() == 0, "still there when it comes, he sits in the grass and the thing is whole", str(m.pm.said.slice(-1)))


static func _once(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	var was: int = m.num("hits")
	for tries in 5:
		if m.mode == m.LIES:
			await t.do(p, m, "look")
		await _paws(t, p, m)
		await t.until(p, func() -> bool: return m.mode == m.RUNS, 6.0)
		await _aside(p, m)
		await t.until(p, func() -> bool: return m.mode != m.RUNS, 5.0)
		if m.num("hits") > was:
			return true
	return false


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var one := await _once(t, p, m)
	var two := await _once(t, p, m)
	t._gate("ML3", one and two and m.num("hits") == 2 and m.ended() == 0, "a step aside while it runs, and it finds the thing", "late %d, early %d; %s" % [m.num("late"), m.num("early"), m.pm.said.slice(-1)])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _once(t, p, m)
	await t.do(p, m, "open")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("target") and m.spots().is_empty() and m.host_rows("young").size() == 1 and (String(m.tale_row().get("thing", "stump")) != "log" or m.has_thing("pit"))
