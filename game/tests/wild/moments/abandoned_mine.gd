extends RefCounted
## The bell of the old mine: what the strokes mean stands on the board, and he does it, order by order. The wrong thing, and it slips back by one.
const END := "one"
const END_2 := "other"
const FIRST := "take"
const HOUR := 11.0
const KEY := {"u": "up", "d": "down", "s": "stop"}


## What the board says of each order in turn, worked out from the strokes alone; "?" where it says nothing.
static func _plan(m: PlaceMoment, orders: Array) -> String:
	var out := ""
	for n: Variant in orders:
		var w: String = m.means(int(n))
		out += w if w != "" else "?"
	return out


static func _hold(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	if m.mode == m.QUIET:
		await t.do(p, m, "take")
		if "play" in p.card_ids():
			await p.press_card("play")
	return m.mode != m.QUIET


static func _rung(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	return await t.until(p, func() -> bool: return m.mode == m.WAITS, 12.0)


## Does what the strokes say, until so many orders are obeyed.
static func _obey(t: Variant, p: Variant, m: PlaceMoment, to: int) -> void:
	for tries in to + 6:
		if m.num("step") >= to or m.num("up") != 0:
			return
		if not await _rung(t, p, m):
			return
		if m.strokes == 4 and m.num("rubbed") == 0:             # not on the board: he looks again, and rubs it
			await t.do(p, m, "read")
			await p.close_all()
		for w in m.means(m.strokes):
			await t.do(p, m, String(KEY[w]), 8.0)
		await p.frames(6)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var plan := _plan(m, m.orders())
	t._gate("MI1", m.orders().size() == 6 and not plan.contains("?") and plan.contains("u") and plan.contains("d") and plan.contains("s") and m._height(6) == 1.0,
		"every order can be read off the board, and the last brings it to the top", plan)
	t._gate("MI1p", _plan(m, [2, 5, 1]).contains("?"), "planted: an order nobody can work at the handle is told")
	await t.do(p, m, "read")
	t._gate("MI2", t.card_words(p).contains(m.word("board_text").left(40)), "the board can be read before anything is touched")
	await p.close_all()
	await _hold(t, p, m)
	await _obey(t, p, m, 1)
	for n in 2:
		await _rung(t, p, m)
		var was: int = m.num("step")
		var is_: String = m.means(m.strokes)
		await t.do(p, m, "stop" if is_ != "s" else "up", 8.0)
		t._gate("MI3", m.num("fails") == n + 1 and m.num("step") == maxi(was - 1, 0) and m.num("up") == 0, "wrong, and the load slips back by one order", "%d to %d: %s" % [was, m.num("step"), str(m.pm.said.slice(-1)).left(60)])
		await t.until(p, func() -> bool: return m.mode != m.ANGRY, 5.0)
	t._gate("MI4", m.pm.said.has(m.word("wrong_rule")), "after the second time he is told the code again")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _hold(t, p, m)
	await _obey(t, p, m, 3)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _hold(t, p, m)
	await _obey(t, p, m, 6)
	t._gate("MI5", m.num("up") == 1, "six orders obeyed, and it is at the top", "step %d, fails %d" % [m.num("step"), m.num("fails")])
	await t.do(p, m, "look")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("lit") and m.has_thing("load") and m.spots().is_empty()


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.spots().is_empty() and m.has_thing("rope")


## For the picture tool.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var b := Basis(Vector3.UP, m.yaw)
	var c: Vector3 = m.mid_
	await t.view(m, "whole", c + b * Vector3(3.2, 2.6, 5.4), c + Vector3(0.0, 1.3, 0.0))
	await t.view(m, "eye", c + b * Vector3(-1.2, 1.7, 3.9), c + b * Vector3(-0.8, 1.3, 0.0))
	await t.view(m, "crank", (m._p["up"] as Vector3) + b * Vector3(0.9, 1.9, 1.4), c + Vector3(0.0, 1.3, 0.0))
	m.put("met", 1)
	m.put("step", 5)
	m.put("rubbed", 1)
	await _hold(t, p, m)
	await _obey(t, p, m, 6)
	await p.frames(40)
	await t.view(m, "up", c + b * Vector3(0.7, 1.9, 2.5), c + Vector3(0.0, 0.8, 0.0))
	for e: String in ["one", "other"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 19.0)
		m.end(e)
		await t.view(m, "after_" + e, c + b * Vector3(2.4, 2.1, 4.4), c + Vector3(0.0, 1.0, 0.0))
