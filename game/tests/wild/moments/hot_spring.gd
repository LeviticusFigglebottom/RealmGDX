extends RefCounted
## In his boots nobody sits down; a lie makes it boil, a second one about the first as well; the truth is answered with theirs.
const END := "one"
const HOUR := 11.0
const FIRST := "boots"


static func _boots(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if not m.boots_off:
		await t.do(p, m, "boots", 40.0)


static func _sit(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _boots(t, p, m)
	await t.do(p, m, "sit", 20.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 22.0)
	await t.do(p, m, "boots", 40.0)
	t._gate("HS1", not m.boots_off, "by night nobody is there", str(m.pm.said.slice(-1)))
	await t.to_hour(p, HOUR)
	await _sit(t, p, m)
	var was: String = m.truth(0)
	await p.press_card("a2" if was != "a2" else "a0")
	t._gate("HS2", m.num("lies") == 1 and m.num("round") == 0 and m.cool_s > 0.0, "a lie about his purse, and it boils", "%d copper; %s" % [m.pm.pl._money(m.lv), m.pm.said.slice(-1)])
	await t.do(p, m, "sit", 20.0)
	t._gate("HS3", t.card_words(p).strip_edges() in ["", "|"] or not t.card_words(p).contains(m.word("q_owed")), "nobody sits down in it while it boils", str(m.pm.said.slice(-1)))
	await t.until(p, func() -> bool: return m.cool_s <= 0.0, 20.0)
	await _sit(t, p, m)
	await p.press_card("deny")
	t._gate("HS4", m.num("lies") == 2 and m.ended() == 0, "a lie about the lie, and it boils again")
	await t.until(p, func() -> bool: return m.cool_s <= 0.0, 20.0)


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _sit(t, p, m)
	await p.press_card("own")
	await p.close_all()
	await _sit(t, p, m)
	await p.press_card(m.truth(0))
	var told: bool = t.card_words(p).contains(m.word("truth0"))
	await p.close_all()
	t._gate("HS5", told and m.num("round") == 1 and m.num("owed") == 0, "owned to, and the truth told: he is told one", "%d copper is %s" % [m.pm.pl._money(m.lv), m.word("q0_" + m.truth(0))])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _sit(t, p, m)
	await p.press_card(m.truth(1))
	await p.close_all()
	t._gate("HS6", m.num("round") == 2, "so many things he has brought to an end, and the water knows it", "%d is %s" % [m.deeds(), m.word("q1_" + m.truth(1))])
	await _sit(t, p, m)
	await p.press_card("no")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("pegs") and m.has_thing("box") == (m.tale % 3 == 1)
