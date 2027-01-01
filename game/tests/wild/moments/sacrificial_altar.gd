extends RefCounted
## As he does: they go as he goes, and by the way that the search finds they all stand where they belong.
const END := "rite"
const END_2 := "home"
const PICK_2 := {"rite": "home"}
const FIRST := "begin"
const HOUR := 22.0


static func _begin(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	if m.mode == m.PLAYS:
		await _off(t, p, m)
	await t.do(p, m, "begin")
	if "play" in p.card_ids():
		await p.press_card("play")
	await p.walk_keys(m.board.at(m.home), 0.2, 3.0)
	await p.frames(3)
	return m.mode == m.PLAYS and m._steady


static func _go(t: Variant, p: Variant, m: PlaceMoment, way: Vector2i) -> bool:
	var to: Vector2i = m.king + way
	await p.walk_keys(m.board.at(to), 0.25, 6.0)
	return await t.until(p, func() -> bool: return m.king == to, 1.5)


## Off the floor, by a row where no stone stands.
static func _off(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await p.walk_keys(m.board.at(m.home), 0.3, 12.0)
	for f: Vector2i in [m.home + Vector2i(0, 1 if m.altar.y < 0 else 0), Vector2i(-6, m.home.y + (1 if m.altar.y < 0 else 0))]:
		await p.walk_keys(m.board.at(f), 0.4, 12.0)
	await t.until(p, func() -> bool: return m.mode != m.PLAYS, 2.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var best: Array = m.way_to_it()
	t._gate("SA1", best.size() >= 6 and best.size() <= 12 and best.size() == m.rule_word("way").length(), "it can be done, in six to twelve steps, and the way in the file is one of the shortest", "%s, %s" % [best, m.rule_word("way")])
	var k: Variant = [m.king, m.hoods]
	for c in m.rule_word("way"):
		k = m.play(k, m.LETTERS[c], m.stones, m.has_goat(), m.by_water()) if k != null else null
	t._gate("SA2", k != null and m.stands_right(k[1], m.hollows, m.has_goat(), m.by_water()), "by the way in the file they stand right")
	var one: Array[Vector2i] = [Vector2i(0, -2)]
	var shut: Array[Vector2i] = [Vector2i(-1, -2), Vector2i(1, -2), Vector2i(0, -1), Vector2i(0, -3)]
	var pit: Array[Vector2i] = [Vector2i(3, 3)]
	t._gate("SA1p", m.Board.search([Vector2i(0, 1), one], m.Board.WAYS, func(s: Array, w: Vector2i) -> Variant: return m.play(s, w, shut, false, false), func(s: Array) -> bool: return m.stands_right(s[1], pit, false, false), 12).is_empty(),
		"planted: one with a stone on every side is told never to come to his hollow")
	for n in 2:
		var on: bool = await _begin(t, p, m)
		var were: Array = m.hoods.duplicate()
		var way: Vector2i = m.LETTERS[m.rule_word("way")[0]]
		var went: bool = await _go(t, p, m, way)
		var moved := 0
		for i in were.size():
			moved += int(m.hoods[i] != were[i])
		t._gate("SA3", on and went and moved >= 1 and m.hoods == (m.play([m.home, were], way, m.stones, m.has_goat(), m.by_water()) as Array)[1], "he goes a flag, and they go one", "%d of %d" % [moved, were.size()])
		await _off(t, p, m)
		t._gate("SA4", m.mode == m.QUIET and m.num("lost") == n + 1 and m.num("won") == 0, "he goes off, and they go back to their places", str(m.pm.said.slice(-1)))
	t._gate("SA5", m.pm.said.has(m.word("rule")), "after the second time he is told what the stones are for")


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(10)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 3:
		if not await _begin(t, p, m):
			continue
		for w: Vector2i in m.way_to_it():
			if not await _go(t, p, m, w):
				break
		if m.num("won") != 0:
			break
	await t.until(p, func() -> bool: return "rite" in p.card_ids(), 5.0)
	t._gate("SA6", m.num("won") == 1 and "rite" in p.card_ids() and "home" in p.card_ids(), "by the way that the search finds they stand where they belong, and want to know what comes next")
	await p.press_card("rite")
	if m.num("won") == 2 and m.ended() == 0:              # the second end: he goes on ahead
		await p.walk_keys(m.board.at(Vector2i(m.king.x, 9)), 0.4, 20.0)
		await p.walk_keys(m.board.at(Vector2i(-9, 9)), 0.4, 20.0)


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("folded") and not m.has_thing("hoods") and m.spots().is_empty()


static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var out: Vector3 = (m.board.at(Vector2i(0, 3)) - m.board.at(Vector2i(0, -3))).normalized()
	var side: Vector3 = out.cross(Vector3.UP)
	await p.walk_keys(m.board.at(m.home), 0.2, 30.0)
	await t.view(m, "floor", m.board.mid + out * 8.5 + side * 3.0 + Vector3(0.0, 4.6, 0.0), m.board.mid)
	await t.view(m, "eye", m.board.at(m.home) + out * 2.2 + Vector3(0.0, 1.75, 0.0), m.board.at(m.altar) + Vector3(0.0, 0.9, 0.0))
	await t.view(m, "hood", m.board.at(m.hoods[1]) + (m.board.at(m.home) - m.board.at(m.hoods[1])).normalized() * 1.9 + Vector3(0.0, 1.5, 0.0), m.board.at(m.hoods[1]) + Vector3(0.0, 1.1, 0.0), 55.0)
	m.put("met", 1)
	m.put("lost", 3)
	await _begin(t, p, m)
	for w: Vector2i in m.way_to_it():
		await _go(t, p, m, w)
	await p.frames(50)
	await t.view(m, "right", m.board.mid + out * 7.5 - side * 2.0 + Vector3(0.0, 4.0, 0.0), m.board.mid)
	for e: String in ["rite", "home"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 22.0)
		m.end(e)
		await t.view(m, "after_" + e, m.board.mid + out * 4.9 + side * 2.0 + Vector3(0.0, 2.4, 0.0), m.board.mid)


## The second end: they have gone home, and candle ends stand where they stood.
static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("ends") and not m.has_thing("hoods") and not m.has_thing("folded") and m.spots().is_empty()
