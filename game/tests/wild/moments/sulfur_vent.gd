extends RefCounted
## Three mouths. Thrown when one or two breathe the hat comes back and nothing with it; the wrong breath counts for nothing; when all three
## breathe at once it brings up what lay at the bottom.
const END := "hush"
const END_2 := "all"
const PICK_2 := {"hush": "all"}
const HOUR := 10.0


static func _throw(t: Variant, p: Variant, m: PlaceMoment, ok: Callable) -> bool:
	if not await t.to_spot(p, m, "throw") or not await t.until(p, ok, 80.0):
		return false
	await p.key("E")
	return await t.until(p, func() -> bool: return m._flies < 0.0, 12.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var first: Vector3 = m.spots()[0]["at"]
	t._gate("SV0", m.flat(first, m.spot()) >= 3.5, "the place's own card can be opened: the first thing to do lies aside from its spot", "%.1f m" % m.flat(first, m.spot()))
	await t.do(p, m, "look")
	await p.close_all()
	var one := await _throw(t, p, m, func() -> bool: return m.count() == 1)
	var said1: bool = m.pm.said.has(m.word("one"))
	var two := await _throw(t, p, m, func() -> bool: return m.count() == 2)
	t._gate("SV1", one and two and said1 and m.pm.said.has(m.word("two")) and m.num("up") == 0 and m.num("threw") == 2 and m.pm.said.has(m.word("more")),
		"with one mouth or two the hat comes back and nothing else, and after the second time he is told more", str(m.pm.said.slice(-2)))
	var other := -1.0 if not m.turned() else 1.0                 # all three, but the other way round
	await _throw(t, p, m, func() -> bool: return m.breath(0).x == other and m.breath(1).x == other and m.breath(2).x == other)
	t._gate("SV2", m.num("up") == 0 and m.num("threw") == 3 and m.pm.said.has(m.word("none")), "all three at the wrong breath count for nothing", str(m.pm.said.slice(-1)))
	var meets := true                                            # never longer to wait than it says
	for r in 3:
		var k := float(r) * m.rule("joint_s")
		for q in 3:
			meets = meets and absf(fposmod(k + 0.01, float(m.doc["periods"][q])) - 0.01) < 0.001
	t._gate("SV3", meets and m.rule("joint_s") <= 60.0, "all three meet within a minute, every time")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_spot(p, m, "throw")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _throw(t, p, m, func() -> bool: return m.count() == 3)
	t._gate("SV4", m.num("up") == 1 and "hush" in p.card_ids(), "all three at once: it brings it up, or takes it down", "%d mouths" % m._n)
	await p.close_all()
	await p.frames(4)
	await t.do(p, m, "answer")                                   # put away, the question is asked again
	await p.press_card("hush")


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return String(m.end_row().get("id", "")) == END_2 and m.spots().is_empty() and m.num("end_day", -1) >= 0


static func after(_t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await p.frames(5)
	return m.has_thing("pebble") and m.breath(1) == Vector2.ZERO


## What it looks like while it goes on (tools/moment_shots.gd, play=1).
static func pictures(t: Variant, p: Variant, m: PlaceMoment, name: String) -> void:
	m.put("met", 1)
	await p.walk_keys(m.stand(), 0.2, 30.0)
	p.look_at(m._mouths[1])
	await t.until(p, func() -> bool: return m.breath(0).x == 0.0 and m.breath(1).x == 0.0 and m.breath(2).x == 0.0, 60.0)
	await t.snap(m, name + "_rest")
	await t.until(p, func() -> bool: return m.breath(0).x < 0.0 and m.breath(1).x < 0.0 and m.breath(2).x < 0.0 and m.breath(1).y > 0.4, 60.0)
	await t.snap(m, name + "_in")
	await t.until(p, func() -> bool: return m.count() == 3 and m.breath(1).y > (0.4 if m.breath(1).x > 0.0 else 0.0), 60.0)
	await t.snap(m, name + "_out")
	await p.key("E")
	await p.frames(70)
	await t.snap(m, name + "_hat", m.me() + Vector3(2.0, 1.8, 4.0), m.get_thing("hat").global_position if m.has_thing("hat") else m._mouths[1])
