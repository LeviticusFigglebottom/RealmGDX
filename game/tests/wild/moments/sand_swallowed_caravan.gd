extends RefCounted
## The twenty-third camel: a hole off the line, a hole on the line by another number, then the book's own paces along the poles. The way he
## goes is taken from the poles that stand there and from the number the card names, not from the moment's own reckoning.
const END := "found"
const WAY := [[0.0, 10.5], [0.0, 4.6]]


## So many paces on from the last pole, as two poles show it, `off` radians beside the line.
static func _out(m: PlaceMoment, n: float, off := 0.0) -> Vector3:
	var a: Vector3 = m.get_thing("pole0").global_position
	var b: Vector3 = m.get_thing("pole2").global_position
	var d := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized().rotated(Vector3.UP, off)
	return b + d * n * 0.75


static func _dig(t: Variant, p: Variant, m: PlaceMoment, to: Vector3) -> void:
	for i in 3:
		if await p.walk_keys(to, 0.5, 25.0) <= 1.2:
			break
	await t.do(p, m, "dig")
	await p.frames(6)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	m.pm.said.clear()                            # nothing told at another place counts
	var before: Array = m.spots().map(func(s: Dictionary) -> String: return s["key"])
	await t.do(p, m, "book")
	var told: String = t.card_words(p)
	await p.close_all()
	var n: int = m.num("paces")
	t._gate("SC1", str(before) == str(["book"]) and told.contains(" " + m.in_words(n) + " paces"), "nobody digs before he has read; the book tells the number", "%d, %d degrees" % [n, m.num("bear")])
	await t.do(p, m, "pole")
	await _dig(t, p, m, _out(m, n, 0.45))
	t._gate("SC2", m.num("holes") == 1 and m.ended() == 0 and m.pm.said.has(m.word("off_line")), "off the line he digs a good hole")
	await _dig(t, p, m, _out(m, n - 9.0))
	t._gate("SC3", m.num("holes") == 2 and m.ended() == 0 and m.pm.said.has(m.word("off_count")) and m.has_thing("hole1"), "in the line, but by another number, another")


static func half(_t: Variant, _p: Variant, _m: PlaceMoment) -> void:
	pass                                     # his holes and the read book are what is kept


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "pole")
	await _dig(t, p, m, _out(m, float(m.num("paces"))))


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("mark") and m.has_thing("hole0") and m.flat(m.get_thing("mark").global_position, _out(m, float(m.num("paces")))) < 1.0
