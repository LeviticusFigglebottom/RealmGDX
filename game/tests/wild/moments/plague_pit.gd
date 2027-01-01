extends RefCounted
## The names: a slat at a strange stake lies in the grass as soon as he goes away; each where its keepsake lies, and the bell rings.
const END := "named"
const WAY := [[0.0, 9.0], [0.0, 6.6]]     # in by the gap in the hurdles


static func _take(t: Variant, p: Variant, m: PlaceMoment, row: int) -> bool:
	if not await t.do(p, m, "sheet"):
		return false
	await p.frames(4)
	await p.press_card("n%d" % row)
	await p.frames(4)
	return m.holds == row


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var row: int = m.row_at(4)
	var took: bool = await _take(t, p, m, row)
	await t.do(p, m, "stake1")
	var hung: bool = m.num("s1") == row + 1 and m.has_thing("slat1")
	var stays: bool = str(m.pm.said.slice(-1)) == str([m.word("hung", {"who": String(m.dead()[row]["who"])})])      # (it has not slid off yet)
	await p.walk_keys(m._at[1] + Vector3(0, 0, 6).rotated(Vector3.UP, m.yaw), 1.0, 12.0)
	t._gate("PP1", took and hung and stays and m.num("s1") == 0 and not m.has_thing("slat1"), "a name at a strange stake hangs while he looks and has slid off when he goes", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for s in 2:
		await _take(t, p, m, m.row_at(s))
		await t.do(p, m, "stake%d" % s)
	t._gate("PP2", m.is_right(0) and m.is_right(1) and m.ended() == 0, "two hang where they belong, and it is not over")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for s in range(2, 5):
		await _take(t, p, m, m.row_at(s))
		await t.do(p, m, "stake%d" % s)


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return range(5).all(func(i: int) -> bool: return m.has_thing("slat%d" % i) and m.has_thing("posy%d" % i))
