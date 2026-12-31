extends RefCounted
## A wrong glass and they all go dark, and twice wrong he is told which it was; walked in the order in which the wind played it a line holds;
## the last three notes are his own, and on which side of the ring he ends is the end.
const END := "rest"
const HOUR := 10.0


static func _to(p: Variant, m: PlaceMoment, i: int) -> void:      # across the middle, so that he passes no other
	await p.walk_keys(m.mid_, 0.6, 10.0)
	await p.walk_keys(m.glass_at(i), 0.45, 10.0)
	await p.frames(4)


static func _listen(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await p.walk_keys(m.mid_, 0.5, 12.0)
	await t.until(p, func() -> bool: return m.mode == m.WALKS, 40.0)


static func _line(t: Variant, p: Variant, m: PlaceMoment, notes: String) -> void:
	await _listen(t, p, m)
	for q in notes:
		await _to(p, m, int(q))


static func _song(m: PlaceMoment, line: int) -> String:
	return String((m.tale_row().get("song", m.doc["song"]) as Array)[line])


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "listen")
	await p.close_all()
	var s := _song(m, 0)
	await _line(t, p, m, s.left(2))
	var bright: int = m._bright.size()
	await _to(p, m, int(s[4]))               # (right would be the third)
	t._gate("GG1", bright == 2 and m._bright.is_empty() and m.num("fails") == 1 and m.num("line") == 0, "two right ones stay bright, a wrong one and all go dark", str(m.pm.said.slice(-1)))
	await _line(t, p, m, s[0] + s[2])
	t._gate("GG2", m.num("fails") == 2 and m.num("line") == 0 and m.pm.said[-1].contains(String((m.doc["glasses"] as Array)[int(s[1])])), "wrong a second time he is told which one it is", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _line(t, p, m, _song(m, 0))
	t._gate("GG3", m.num("line") == 1, "walked as it was played, the first line holds", str(m.pm.said.slice(-1)))


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _line(t, p, m, _song(m, 1))
	var two: bool = m.num("line") == 2
	await _line(t, p, m, _song(m, 2))
	var open: bool = m.ended() == 0
	for q: int in ([5, 2, 0] if int(_song(m, 2)[-1]) != 5 else [6, 2, 0]):      # his own
		await _to(p, m, q)
	t._gate("GG4", two and open and m.num("own") % 100 == 20, "the wind's four, and then three of his own; it ends on the tallest", "own %d" % m.num("own"))


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.to_hour(p, 19.0)
	await p.walk_keys(m.mid_, 5.0, 25.0)
	var plays: bool = await t.until(p, func() -> bool: return m.mode == m.PLAYS and m._seq.ends_with(m.own_notes()), 60.0)
	return plays and m.own_notes().ends_with("20") and m.pm.said.has(m.word("evening"))
