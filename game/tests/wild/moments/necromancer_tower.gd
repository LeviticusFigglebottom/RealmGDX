extends RefCounted
## Literally: told wrong it does it wrong, exactly so; told the list that the search finds it does that.
const END := "done"
const END_2 := "free"
const PICK_2 := {"done": "free"}
const FIRST := "tell"
const HOUR := 16.0


static func _tell(t: Variant, p: Variant, m: PlaceMoment, l: Array) -> void:
	await t.do(p, m, "tell")
	if "tell" in p.card_ids():
		await p.press_card("tell")
	if m.num("orders") != 0:
		await p.press_card("anew")
	for o: int in l:
		await p.press_card("o%d" % o)


static func _now(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await p.press_card("now")
	await t.until(p, func() -> bool: return m.mode != m.WORKS, 60.0)
	await p.frames(3)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var best: Array = m.way_to_it()
	t._gate("NT1", best.size() >= 5 and best.size() <= 8, "there is a list that does it, of five to eight things", "%s" % [best])
	var walled: Array[Vector2i] = [Vector2i(0, 2), Vector2i(1, 3), Vector2i(-1, 3)]
	t._gate("NT1p", m.find([Vector2i(0, 3), 2, false, Vector2i(3, 0)], walled, Vector2i(3, -3), false).is_empty(), "planted: a servant walled in where it stands can be told nothing that helps")
	await _tell(t, p, m, [m.GO, m.TAKE, m.SET, m.BOW])
	t._gate("NT2", str(m.orders()) == "[1, 4, 5, 6]", "the card keeps what it was told, in order", str(m.orders()))
	await p.press_card("undo")
	await _now(t, p, m)
	t._gate("NT3", m.mode == m.STANDS and m.num("fails") == 1 and m.num("won") == 0 and m.num("orders") == 145, "told wrong it has done that, and stands there; the list stays", str(m.pm.said.slice(-2)))
	await _tell(t, p, m, [m.LEFT, m.GO])
	await _now(t, p, m)
	t._gate("NT4", m.num("fails") == 2 and m.pm.said.has(m.word("rule")), "after the second time it says what people forget")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _tell(t, p, m, m.way_to_it().slice(0, 3))
	await p.close_all()


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var best: Array = m.way_to_it()
	t._gate("NT5", str(m.orders()) == str(best.slice(0, 3)), "half a list is kept over a load", str(m.orders()))
	for tries in 2:
		await _tell(t, p, m, best)
		await _now(t, p, m)
		if m.num("won") != 0:
			break
	t._gate("NT6", m.num("won") == 1 and "done" in p.card_ids() and "free" in p.card_ids(), "by the list that the search finds it is done")
	await p.press_card("done")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("body") and m.has_thing("thing") and m.spots().is_empty()


static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var out: Vector3 = (m.board.at(Vector2i(0, 3)) - m.board.mid).normalized()
	var side: Vector3 = out.cross(Vector3.UP)
	await t.view(m, "yard", m.board.mid + out * 9.0 - side * 3.0 + Vector3(0.0, 4.2, 0.0), m.board.mid)
	await t.view(m, "eye", m._tell + out * 1.6 + Vector3(0.0, 1.75, 0.0), m.board.at(Vector2i(0, 1)) + Vector3(0.0, 0.5, 0.0))
	await t.view(m, "face", m.board.at(Vector2i(0, 2)) - out * 0.8 + side * 0.7 + Vector3(0.0, 1.5, 0.0), m.board.at(Vector2i(0, 3)) + Vector3(0.0, 1.05, 0.0), 50.0)
	m.put("met", 1)
	await _tell(t, p, m, m.way_to_it())
	await p.press_card("now")
	await p.frames(330)
	await t.view(m, "works", m.board.at(m.now[0]) + out * 2.3 + side * 1.6 + Vector3(0.0, 1.7, 0.0), m.board.at(m.now[0]) + Vector3(0.0, 0.8, 0.0))
	for e: String in ["done", "free"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 16.0)
		m.end(e)
		var it: Vector3 = m.get_thing("body").global_position
		await t.view(m, "after_" + e, it + out * 2.2 + (side * 1.4 if e == "done" else -side * 2.0) * (-1.0 if m.tale == 1 else 1.0) + Vector3(0.0, 0.6, 0.0), it)
