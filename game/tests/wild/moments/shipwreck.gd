extends RefCounted
## As long as the sand runs it is the other day. A wrong door costs sand, and whoever is not quick stands in an old wave; the cook knows where
## it knocks, and three pulls draw the bolt.
const END := "go"
const FIRST := "turn"
const WAY := [[0.0, 12.0], [0.0, 8.0]]


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "old%d" % m.right_one(), 40.0)
	t._gate("SW1", m.mode == m.STILL and m.pm.said.slice(-1)[0] == m.word("old_says"), "today there is only sand behind the small doors", str(m.pm.said.slice(-1)))
	await t.do(p, m, "turn", 40.0)
	var runs: bool = m.mode == m.RUNS and m.folks.has_person("mate") and m.has_thing("lanterns")
	var had: float = m.left_s
	await t.do(p, m, "bolt%d" % ((m.right_one() + 1) % 3), 25.0)
	t._gate("SW2", runs and m.num("bad") == 1 and had - m.left_s > m.rule("wrong_s") and m.ended() == 0, "another door is not it, and costs sand", "%.1f s left; %s" % [m.left_s, m.pm.said.slice(-1)])
	var out: bool = await t.until(p, func() -> bool: return m.mode == m.STILL, 60.0)
	t._gate("SW3", out and m.num("late") == 1 and not m.folks.has_person("mate") and not m.has_thing("lanterns"), "run out, all of it is long ago again", str(m.pm.said.slice(-1)))


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(10)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 4:
		if m.mode == m.STILL:
			await t.do(p, m, "turn", 40.0)
		await t.do(p, m, "cook", 12.0)
		var told: bool = str(m.pm.said.slice(-1)).contains(m.word("where%d" % m.right_one()))
		var pulled := 0
		for q in 3:
			if m.mode != m.RUNS:
				break
			await t.until(p, func() -> bool: return m._pull_s <= 0.0, 4.0)
			if await t.do(p, m, "bolt%d" % m.right_one(), 15.0):
				pulled += 1
		if m.mode == m.HOLDS:
			t._gate("SW4", told and pulled == 3, "the cook knows where, and the third pull draws it", "%.1f s of the sand left" % m.left_s)
			break
	await p.press_card("go")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("left") and m.has_thing("glass") and m.spots().is_empty()
