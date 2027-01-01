extends RefCounted
## She has not stopped: over the ice by the pushes that the search finds, until he comes to a stand on the white line.
const END := "caught"
const END_2 := "push"
const PICK_2 := {"caught": "push"}
const FIRST := "ask"
const HOUR := 15.0


static func _still(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	return await t.until(p, func() -> bool: return m.mode not in [m.SLIDES, m.RESTS, m.CAUGHT], 8.0)


## In over the trodden snow at the gate: that is a push too.
static func _in(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await p.walk_keys(m.board.at(Vector2i(0, 5)), 0.4, 12.0)
	await t.until(p, func() -> bool: return m.mode == m.OFF and m._out, 2.0)
	await p.walk_keys(m.board.at(Vector2i(0, 3)), 0.3, 2.5)
	await _still(t, p, m)


static func _push(t: Variant, p: Variant, m: PlaceMoment, way: Vector2i) -> void:
	var to: Vector2i = m.slide(m.on, way, m.rocks)
	var n: int = m.pushes
	await p.walk_keys(m.board.at(m.on + way), 0.5, 0.5)
	await t.until(p, func() -> bool: return m.pushes > n, 0.5)
	await _still(t, p, m)
	if m.on != to:
		print("    pushed to %s and stands on %s" % [to, m.on])


## Off over the nearest rim, and round outside to the gate.
static func _off(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if m.mode == m.OFF:
		return
	for w: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		if m.slide(m.on, w, m.rocks) == m.on and not m.rocks.has(m.on + w):
			await p.walk_keys(m.board.at(m.on + w * 2), 0.4, 5.0)
			break
	await t.until(p, func() -> bool: return m.mode == m.OFF, 2.0)
	for f: Vector2i in _round(m.board.field(m.me())):
		await p.walk_keys(m.board.at(f), 0.6, 20.0)


## On his way from outside he goes round the ice, not over it.
static func way(m: PlaceMoment) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for f: Vector2i in _round(m.board.field(m.me())):
		out.append(m.board.at(f))
	return out


static func _round(f: Vector2i) -> Array[Vector2i]:
	if f.y > 4:
		return []
	var side := 5 if f.x >= 0 else -5
	return [Vector2i(side, maxi(f.y, -5)), Vector2i(side, 5)] if absi(f.x) > 3 else [Vector2i(f.x, -5), Vector2i(side, -5), Vector2i(side, 5)]


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _off(t, p, m)
	for at: Vector3 in way(m):
		await p.walk_keys(at, 0.6, 30.0)
	await t.do(p, m, "ask")
	await p.close_all()
	var first: Vector2i = m.slide(Vector2i(0, 3), Vector2i(0, -1), m.rocks)
	var best: Array = m.way_to(first, m.rocks, m.line)
	var least := 99
	for w: Vector2i in m.Board.WAYS:                  # from wherever he comes on, and that is a push as well
		for i in range(-3, 4):
			var f := -w * 3 + Vector2i(absi(w.y), absi(w.x)) * i
			if not m.rocks.has(f):
				var s: Vector2i = m.slide(f, w, m.rocks)
				var way: Array = m.way_to(s, m.rocks, m.line)
				if m.line.has(s) or not way.is_empty():
					least = mini(least, 1 + way.size())
	t._gate("IC1", best.size() >= 2 and best.size() <= 4 and least >= 2, "from the gate it needs three to five pushes, and from nowhere only one", "%s, least %d" % [best, least])
	var ends_ok: bool = m.slide(m.line[0], m.line[1] - m.line[0], m.rocks) == m.line[-1] and m.slide(m.line[-1], m.line[0] - m.line[1], m.rocks) == m.line[0]
	t._gate("IC2", ends_ok, "what goes to and fro there keeps the rule of the ice as well")
	var bare: Array[Vector2i] = []
	t._gate("IC1p", m.way_to(Vector2i(0, -3), bare, [Vector2i(0, 0)] as Array[Vector2i]).is_empty(), "planted: on ice without a boulder nobody comes to a stand in the middle, and the search says so")
	var stage: Variant = t.get(&"pl")                       # (the stage counts what he has lost; in the living country PM2 asks his health)
	var body: float = stage.body if stage != null else 1.0
	for n in 2:
		await _in(t, p, m)
		var was: int = m.num("lost")
		await _off(t, p, m)
		t._gate("IC3", m.num("lost") == was + 1 and m.num("won") == 0, "one push in and off again is nothing done", str(m.pm.said.slice(-1)))
	t._gate("IC4", m.pm.said.has(m.word("rule")) and (stage == null or stage.body == body), "after the second time he is told how one finds it, and it has cost him nothing")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _in(t, p, m)
	await p.frames(10)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 3:
		await _off(t, p, m)
		await _in(t, p, m)
		for i in 9:
			var way: Array = m.way_to(m.on, m.rocks, m.line)
			if way.is_empty() or m.mode == m.WON:
				break
			await _push(t, p, m, way[0])
		if m.num("won") != 0:
			break
	t._gate("IC5", m.num("won") == 1 and "caught" in p.card_ids() and "push" in p.card_ids(), "by the pushes the search finds he stands on the line, and has it in his arms", "on %s" % m.on)
	await p.press_card("caught")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("ice") and m.has_thing("post") and m.spots().is_empty()


static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var out: Vector3 = (m.board.at(Vector2i(0, 3)) - m.board.mid).normalized()
	var side: Vector3 = out.cross(Vector3.UP)
	m._runs = 2.0
	await p.frames(2)
	await t.view(m, "ice", m.board.mid + out * 8.6 + side * 3.4 + Vector3(0.0, 3.6, 0.0), m.board.mid)
	await t.view(m, "eye", m._ask + out * 2.2 + Vector3(0.0, 1.7, 0.0), m.board.mid + Vector3(0.0, 0.4, 0.0))
	await t.view(m, "near", m.it_at() + out * 2.4 + side * 1.2 + Vector3(0.0, 1.5, 0.0), m.it_at() + Vector3(0.0, 0.6, 0.0))
	for e: String in ["caught", "push"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 15.0)
		m.end(e)
		m._runs = 2.0
		await p.frames(2)
		if e == "caught" or m.tale < 2:
			var post: Vector3 = m.get_thing("post").global_position
			await t.view(m, "after_" + e, (post + (m._ask - post).normalized() * 2.6 + out * 0.4 + Vector3(0.0, 1.7, 0.0)) if e == "caught" else m.it_at() + out * 3.4 + side + Vector3(0.0, 1.7, 0.0), post + Vector3(0.0, 1.2, 0.0) if e == "caught" else m.it_at() + Vector3(0.0, 0.6, 0.0))
		else:
			await t.view(m, "after_push", m.board.mid + out * 1.5 + Vector3(0.0, 1.8, 0.0), m.get_thing("bank").global_position + Vector3(0.0, 1.0, 0.0))
