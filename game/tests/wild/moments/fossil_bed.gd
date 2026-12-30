extends RefCounted
## Put it together: an end loaded before the middle is propped tips it all; what is on it is kept; the last bone makes it somebody.
const END := "quarrel"
const WAY := [[0.0, 10.5], [0.0, 5.4]]      # between the beast and the tent, to the clay


static func _put(t: Variant, p: Variant, m: PlaceMoment, sort: int, on: int) -> void:
	await p.walk_keys(m.at(0.0, 5.3), 0.5, 10.0)
	await t.do(p, m, "take%d" % sort)
	await t.do(p, m, "set%d" % on)
	await p.frames(6)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "take1")
	var had: int = m.holds
	await t.do(p, m, "set0")
	t._gate("FB1", had == 1 and m.holds == 0 and m.on_it(0) == 0 and m.pm.said.has(m.word("tips")), "an end loaded before the middle is propped, and it tips")
	var names := {}
	for a in 3:
		for b in 3:
			for c in 3:
				names[m.name_of(m.doc, a + 1, b + 1, c + 1)] = true
	t._gate("FB2", names.size() == 27, "27 beasts have 27 names", str(names.keys().slice(0, 3)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _put(t, p, m, 2, 1)
	await _put(t, p, m, 3, 0)
	t._gate("FB3", m.on_it(1) == 2 and m.on_it(0) == 3 and m.ended() == 0, "a leg under it, a fin before it, and it waits for one more")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _put(t, p, m, 1, 2)


## Three days on the scholar has been: the board says the name of what he built.
static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	var early: bool = m.has_thing("board")
	m.put("end_day", m.day() - 3)
	await p.frames(20)
	await t.do(p, m, "board")
	await p.frames(10)
	var told: String = t.card_words(p)
	await p.close_all()
	return not early and m.on_it(2) == 1 and told.contains("Velipodosaurus retrospectans") and m.turned() == (m.tale % 3 == 2)
