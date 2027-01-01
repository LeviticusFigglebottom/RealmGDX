extends RefCounted
## Grandmother: he snatches at a false nod and is in the river; he stirs and she is gone; he waits for the float to go under, and lets her go.
const END := "freed"
const END_2 := "sold"
const PICK_2 := {"free": "sell"}
const WAY := [[0.0, 9.0], [0.0, 4.8]]      # the walk's own steps


static func _earnest(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	return await t.until(p, func() -> bool: return m.under or m.mode == m.STILL, 40.0) and m.under


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "wait")
	var waits: bool = m.mode == m.WAITS
	await t.until(p, func() -> bool: return m.round_no == 1, 15.0)
	var nodded: bool = m.round_no == 1 and not m.under
	await p.key("E")
	await p.frames(6)
	t._gate("FW1", waits and nodded and m.mode == m.STILL and m.num("held") == 0, "a false nod, and he has the river", str(m.pm.said.slice(-1)))
	await t.do(p, m, "wait")
	waits = m.mode == m.WAITS
	await t.until(p, func() -> bool: return m.round_no == 1, 15.0)
	await p.walk_keys(m.stand + (m.at(0.0, 5.0) - m.stand).normalized() * 3.0, 0.5, 4.0)
	await p.frames(10)
	t._gate("FW2", waits and m.mode == m.STILL and m.num("held") == 0, "he stirs, and she is gone", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for i in 3:
		await t.do(p, m, "wait")
		if await _earnest(t, p, m):
			await p.key("E")
			await p.frames(6)
		if m.num("held") == 1:
			break
	var ids: PackedStringArray = p.card_ids()
	t._gate("FW3", m.num("held") == 1 and "free" in ids and "sell" in ids and m.ended() == 0, "when it goes under he has her, and may choose", str(ids))
	await p.close_all()


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.press_card("free")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("back") and not m.has_thing("float")


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("hat") and not m.has_thing("back") and not m.has_thing("float")
