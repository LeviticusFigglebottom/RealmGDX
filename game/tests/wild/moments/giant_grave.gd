extends RefCounted
## He counts: a wrong number begins it anew; the right ones, round after round, and he turns over.
const END := "counted"


static func _answer(t: Variant, p: Variant, m: PlaceMoment, off := 0) -> void:
	await t.until(p, func() -> bool: return m.mode == m.WAITS, 12.0)
	var n := int(m.rounds()[m.round_no][1]) + off
	for i in n:
		await p.key("E")
		await p.frames(16)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "ear")
	await _answer(t, p, m)
	await t.until(p, func() -> bool: return m.round_no == 1, 5.0)
	var one: int = m.round_no
	await _answer(t, p, m, 1)
	await t.until(p, func() -> bool: return m.round_no == 0, 5.0)
	t._gate("GG1", one == 1 and m.round_no == 0, "a wrong number begins it anew")
	await p.walk_keys(m.ear() + Vector3(0, 0, 9).rotated(Vector3.UP, m.yaw), 1.0, 12.0)
	t._gate("GG2", one == 1 and m.mode == m.STILL, "he goes away, and it is still")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "ear")
	for i in m.rounds().size():
		await _answer(t, p, m)
		var now: int = i
		await t.until(p, func() -> bool: return m.round_no > now or m.ended() != 0, 5.0)


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("knuckle")
