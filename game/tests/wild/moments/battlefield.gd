extends RefCounted
## They waited for my word: by day the pole is set and nobody comes; by night an order without the words moves nobody; the night is broken off
## by a load and begins again with captains one has not heard; both heard, both words said, and they go home.
const END := "home"
const END_2 := "finish"
const PICK_2 := {"home": "finish"}
const HOUR := 11.0
const WAY := [[0.0, 15.0]]


static func _order(t: Variant, p: Variant, m: PlaceMoment, what: String, a: int, b: int) -> void:
	await t.do(p, m, "order")
	await p.press_card(what)
	await p.frames(4)
	await p.press_card("w0%d" % a)
	await p.frames(4)
	await p.press_card("w1%d" % b)
	await p.frames(6)


static func _stands(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	return await t.until(p, func() -> bool: return m.mode == m.STAND, 20.0)


static func _count(m: PlaceMoment) -> int:
	return (m.host_rows("host0") + m.host_rows("host1")).filter(func(r: Dictionary) -> bool: return bool(r.get("shown", true))).size()


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "take")
	var up: bool = m.carries
	await t.do(p, m, "set")
	var cut: String = t.card_words(p)
	await p.press_card("leave")
	await p.close_all()
	await p.frames(60)
	t._gate("BF1", up and m.num("pole") == 1 and m.mode == m.DAY and cut.contains(".....") and m.host_rows("host0").is_empty(), "by day the pole stands, the stone tells two words with a gap, and nobody comes", cut.right(150))
	if t.has_method("step"):                     # on the stage a Chronicle that knows it, and one that knows nobody who fell
		t.pl.lore = {"battle": {"dead": 412, "year": 203, "sides": "Arn against Velm", "story": ""}}
		var knows: String = m.battle()
		t.pl.lore = {"battle": {"dead": 0, "year": 203, "sides": "", "story": ""}}
		t._gate("BF1b", knows.contains("412") and knows.contains("203") and knows.contains("Arn against Velm") and not knows.contains("{") and m.battle() == m.word("nobody_knows"), "the stone counts the Chronicle's own dead, and is silent when there are none", knows)
		t.pl.lore = {}
	print("    the Chronicle of it: %s" % m.pm.pl.lore_facts(m.lv, m.pm.pl.plan_row(m.id)).get("battle", "nothing"))
	await t.to_hour(p, 21.5)
	var stood := await _stands(t, p, m)
	await _order(t, p, m, "home", 2, 2)
	t._gate("BF2", stood and _count(m) == 200 and m.host_rows("captains").size() == 2 and m.mode == m.STAND and m.pm.said.has(m.word("no_word")), "two hundred stand and two before them; an order without the words moves nobody", "%d stand" % _count(m))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "captain1")
	t._gate("BF3", m._heard[1] and not m._heard[0], "one captain has told him what he waits for")
	await p.press_card("leave")
	await p.close_all()


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await p.walk_keys(m.by_stone() + Vector3(0, 0, 9).rotated(Vector3.UP, m.yaw), 1.0, 40.0)
	var stood := await _stands(t, p, m)
	t._gate("BF4", stood and not m._heard[0] and not m._heard[1] and _count(m) == 200, "broken off by the load, the night begins again from its beginning")
	for round_ in 2 if int(m.rule("paper")) == 1 else 1:
		for i: int in [1, 0]:
			await t.do(p, m, "captain%d" % i)
			await p.press_card("leave")
			await p.close_all()
		if round_ == 0 and int(m.rule("paper")) == 1:
			await t.do(p, m, "order")                  # the cap of the pole
			t._gate("BF5", m.num("paper") == 1 and m.mode == m.STAND, "they want a paper, and it is in the pole's cap")
			await p.press_card("leave")
			await p.close_all()
	var r: Array = m.tale_row()["right"]
	await _order(t, p, m, "home", int(r[0]), int(r[1]))
	var goes: bool = m.mode == (m.FINISH if t.second() else m.HOME)
	var a: Dictionary = m.host_rows("host0")[0]
	var stood_at: Vector3 = m.at(m.man_at(0, 0).x, m.man_at(0, 0).y)
	var off: bool = await t.until(p, func() -> bool: return m.flat(a["pos"], stood_at) > 1.5, 8.0)      # by the clock: frames run as fast as the machine can
	t._gate("BF6", goes and off, "with both words they turn about, and go" if not t.second() else "with both words they end it", "%.1f m" % m.flat(a["pos"], stood_at))
	await t.until(p, func() -> bool: return m.ended() != 0, 25.0 if not t.second() else 90.0)


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("pole") and m.lies("poppies0").size() > 0 and m.lies("poppies1").size() > 0 and m.host_rows("host0").is_empty() and "mo_home" in PlaceMoments.body_marks(m.kind, m.state())


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("pole") and m.host_rows("host0").is_empty() and m.spots().is_empty()
