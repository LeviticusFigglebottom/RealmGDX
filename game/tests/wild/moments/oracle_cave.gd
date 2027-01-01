extends RefCounted
## She is asked, says what he will do, and he does it: the first tale's ring is brought back, the second he stands still, the third he digs.
const END := "true"
const HOUR := 10.0


## The way in by the body's own hooks, from outside to her seat (test_place_moments.to_spot goes by it).
static func way(m: PlaceMoment) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for n: String in ["way:0", "way:1", "way:2", "way:3", "inside"]:
		var h := m.hook(n)
		if not h.is_empty():
			out.append(h["pos"])
	return out


static func _out(p: Variant, m: PlaceMoment, far := 9.0) -> void:
	var w := way(m)
	w.reverse()
	for q: Vector3 in w:
		await p.walk_keys(q, 0.6, 12.0)
	if far > 0.0:
		await p.walk_keys(m.door() + m._outward() * far, 0.8, 12.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "ask")
	await p.press_card("leave")
	t._gate("OR1", m.num("asked") == 0 and not m.abroad(), "nothing asked, nothing said")
	await t.do(p, m, "ask")
	await p.press_card("q3")
	await p.press_card("leave")
	await t.do(p, m, "again")
	t._gate("OR2", m.num("asked") == 3 and m.num("out") == 0 and m.ended() == 0, "she says it once", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if m.tale != 1:
		await _out(p, m)
		t._gate("OR3", m.abroad() and not m.spots().is_empty(), "outside it finds him", str(m.pm.said.slice(-1)))
	else:
		await _out(p, m, 0.0)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	match m.tale:
		0:
			await t.do(p, m, "back")
		1:
			await p.walk_keys(m.door() - m._outward() * 1.5, 0.6, 30.0)
			await p.walk_keys(m.door() + m._outward() * 11.0, 0.5, 20.0)
			var goes: bool = m._walk > 8.0 and m.ended() == 0
			await t.until(p, func() -> bool: return m.ended() != 0, 8.0)
			t._gate("OR4", goes, "while he goes on it is open", "%.0f m" % m._walk)
		2:
			await t.do(p, m, "digger")
			await p.press_card("dig")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing(["bowl", "mark", "bed"][m.tale])
