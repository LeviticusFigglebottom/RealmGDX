extends RefCounted
## The lord's game: whoever walks straight for the edge is taken; whoever goes the way that the search finds is out. In the third tale he is to be caught.
const END := "one"
const END_2 := "other"
const FIRST := "begin"
const HOUR := 15.0


static func _walk(t: Variant, p: Variant, m: PlaceMoment, ways: Array) -> void:
	for w: Vector2i in ways:
		if m.mode != m.PLAYS:
			return
		var to: Vector2i = m.king + w
		await p.walk_keys(m.board.at(to), 0.3, 8.0)
		await p.frames(4)
		await t.until(p, func() -> bool: return m.king == to or m.mode != m.PLAYS, 1.0)


static func _start(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.until(p, func() -> bool: return m.mode == m.QUIET, 5.0)
	await t.do(p, m, "begin")
	if "play" in p.card_ids():
		await p.press_card("play")
	return m.mode == m.PLAYS


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var best: Array = m.way_out_of_it()
	var straight := true                          # no straight way out is one, nor is there any shorter one than the search says
	for w: Vector2i in m.Board.WAYS:
		var s: Variant = [m.king, m.men, 0]
		for i in 3:
			s = m.play(s, w, m.small()) if s != null and int(s[2]) == 0 else s
		straight = straight and (s == null or int(s[2]) != 1)
	t._gate("BA1", best.size() >= 4 and best.size() <= 7 and straight, "it can be done, in four to seven steps, and not straight on", "%s" % [best])
	var shut: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	t._gate("BA1p", m.Board.search([Vector2i.ZERO, shut, 0], m.Board.WAYS, func(s: Array, w: Vector2i) -> Variant: return m.play(s, w, false), func(s: Array) -> bool: return int(s[2]) == 1, 9).is_empty(),
		"planted: a king with a raider on every side is told to have no way out")
	for n in 2:
		var on: bool = await _start(t, p, m)
		var lose: Array = [Vector2i(0, 1), Vector2i(0, 1), Vector2i(0, 1)]
		for w: Vector2i in m.Board.WAYS:             # some straight way by which he is taken
			var s: Variant = [m.king, m.men, 0]
			for i in 3:
				s = m.play(s, w, m.small()) if s != null and int(s[2]) == 0 else s
			if s != null and int(s[2]) == 2:
				lose = [w, w, w]
				break
		await _walk(t, p, m, lose)
		t._gate("BA2", on and m.num("lost") == n + 1 and m.num("won") == 0, "straight on he is taken, and it is set up anew", str(m.pm.said.slice(-1)))
	t._gate("BA3", m.pm.said.has(m.word("rule")), "after the second time he is told how they walk")


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(10)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 3:
		if m.num("won") != 0:
			break
		await _start(t, p, m)
		await _walk(t, p, m, m.way_out_of_it())
		await p.frames(5)
	t._gate("BA4", m.num("won") == 1 and "one" in p.card_ids() and "other" in p.card_ids(), "by the way the search finds he has done it, and may say how it ends")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("him") and m.has_thing("man3") and not m.folks.has_person("lord") and m.spots().is_empty()


## For the picture tool.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var out: Vector3 = (m.board.mid - m.lord_at()).normalized()
	var side: Vector3 = out.cross(Vector3.UP)
	await t.view(m, "board", m.board.mid + out * 7.5 + side * 3.0 + Vector3(0.0, 3.2, 0.0), m.board.mid)
	await t.view(m, "eye", m.board.mid + out * 5.2 + Vector3(0.0, 1.7, 0.0), m.lord_at() + Vector3(0.0, 1.0, 0.0))
	m.put("met", 1)
	m.put("lost", 3)
	await _start(t, p, m)
	await _walk(t, p, m, m.way_out_of_it().slice(0, 2))
	await p.frames(40)
	await t.view(m, "plays", m.board.at(m.king) + out * 2.6 + side * 0.8 + Vector3(0.0, 2.0, 0.0), m.board.at(m.king) - out * 1.0)
	for e: String in ["one", "other"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 15.0)
		m.end(e)
		await t.view(m, "after_" + e, m.board.mid + out * 4.6 + side * 2.0 + Vector3(0.0, 1.9, 0.0), m.board.mid)
