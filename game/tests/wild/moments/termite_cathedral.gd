extends RefCounted
## A cold stone goes on the heap, and so does one that has lain too long. A warm one, laid down before they come home over it, goes in, and
## something comes out: five times, the last thing first.
const END := "one"
const HOUR := 10.0


static func _home_front(m: PlaceMoment) -> float:      # how far from the door the first is who comes home; -1: none is on his way home
	var w: Dictionary = m.where(0)
	return float(w["x"]) if bool(w["home"]) and bool(w["out"]) else -1.0


## A stone into the hand, to the road's middle, held as long as it says, and laid down when they are just about to come home.
static func _bring(t: Variant, p: Variant, m: PlaceMoment, held: bool) -> bool:
	await t.until(p, func() -> bool: return m.stone == m.NONE and m._comes <= 0.0, 40.0)
	if m.num("out") >= int(m.rule("wants")) or not await t.do(p, m, "stone"):
		return false
	await p.walk_keys(m.road(3.6, -0.9), 0.3, 10.0)
	if held:
		await t.until(p, func() -> bool: return m.warm, 20.0)
		await t.until(p, func() -> bool: return _home_front(m) > m.along_m(m.me()) + 0.9 and _home_front(m) < m.along_m(m.me()) + 2.9, 40.0)
	await p.key("E")
	await p.frames(2)
	if m.stone == m.HAND:                 # (somebody else had the key)
		await t.do(p, m, "lay", 6.0)
	return m.stone != m.HAND


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "see")
	await p.close_all()
	await _bring(t, p, m, false)
	await t.until(p, func() -> bool: return m.stone == m.NONE, 40.0)
	t._gate("TC1", m.num("cold") == 1 and m.num("out") == 0, "a cold stone is laid on the heap", str(m.pm.said.slice(-1)))
	await p.walk_keys(m.road(3.5), 0.15, 5.0)
	var stood: bool = await t.until(p, func() -> bool: return m._in_the_way(0.0, m.me()), 30.0)
	var was: float = m.head
	await p.frames(30)
	t._gate("TC2", stood and m.head == was, "his boot in the road, and they all stand", str(m.pm.said.slice(-1)))
	await p.walk_keys(m.road(3.5, -1.6), 0.3, 5.0)


static func _until_out(t: Variant, p: Variant, m: PlaceMoment, n: int) -> void:
	for tries in 14:
		if m.num("out") >= n:
			break
		await _bring(t, p, m, true)
		await t.until(p, func() -> bool: return m.stone == m.NONE and m._comes <= 0.0, 40.0)


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _until_out(t, p, m, 2)
	t._gate("TC3", m.num("out") == 2 and m.has_thing("find1"), "for each warm one that goes in one thing comes out", "%d out, %d cold; %s" % [m.num("out"), m.num("cold"), m.pm.said.slice(-1)])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _until_out(t, p, m, int(m.rule("wants")))
	await t.do(p, m, "last")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("stays") and not m.has_thing("find0") and m.has_thing("mound")
