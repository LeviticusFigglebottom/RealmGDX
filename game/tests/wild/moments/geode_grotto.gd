extends RefCounted
## Hand it on: a stone without light turns for nothing, a beam on the boulder is lost; turned as the search finds it the light comes to the egg,
## and by another way to the window.
const END := "egg"
const END_2 := "window"
const FIRST := "look"
const HOUR := 11.0


static func _turn(t: Variant, p: Variant, m: PlaceMoment, i: int) -> void:
	await t.do(p, m, "stone%d" % i)
	await p.frames(20)


## The fewest turns that bring the light to `goal`, tried out blindly: which stones, in which order.
static func _search(m: PlaceMoment, goal: String) -> Array:
	var start: Array = []
	for i in m.N:
		start.append(m.faces(i))
	var them: Array[Vector2i] = m.stones()
	var b: Vector2i = m.place("boulder")
	var g: Dictionary = m.goals()
	return preload("res://world/wild/moments/moment_board.gd").search(start, [0, 1, 2, 3, 4], func(s: Array, i: int) -> Variant:
		var lit: Array = m.trace(s, them, b, g)[0]
		if not lit.has(i):                        # (to turn one that has no light helps nobody yet)
			return null
		var to := s.duplicate()
		to[i] = (int(to[i]) + 1) % 8
		return to, func(s: Array) -> bool: return m.trace(s, them, b, g)[1] == goal, 14)


static func _gates(t: Variant, m: PlaceMoment) -> void:
	var g: Dictionary = m.goals()
	var egg: Array = m.ways_to(m.stones(), m.place("boulder"), g, "egg")
	var window: Array = m.ways_to(m.stones(), m.place("boulder"), g, "window")
	var a := _search(m, "egg")
	var b := _search(m, "window")
	t._gate("GE1", egg.size() == 1 and window.size() == 1 and a.size() >= 4 and b.size() >= 4, "there is one way to the egg and one to the window, and each wants four turns or more", "%s %d turns, %s %d turns" % [egg, a.size(), window, b.size()])
	var open: Array = m.ways_to(m.stones(), Vector2i(9, 9), g, "egg")
	var least := 99
	for w: Dictionary in open:
		least = mini(least, w.size())
	var them: Array[Vector2i] = m.stones()
	for i in range(1, them.size()):
		them[i] = Vector2i(9 + i, 9)
	t._gate("GE1p", least < (egg[0] as Dictionary).size() and m.ways_to(them, m.place("boulder"), g, "egg").is_empty(), "without the boulder there is a shorter way; planted: with the first stone by itself it is told that there is none")


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.close_all()
	_gates(t, m)
	var dark := -1
	for i in m.N:
		if not m.lit.has(i):
			dark = i
	await _turn(t, p, m, dark)
	var one: bool = m.num("off") == 1 and m.pm.said[-1] == m.word("dark")
	for q in 7:                                   # and round once, so that it stands as it stood
		await _turn(t, p, m, dark)
	t._gate("GE2", one and m.pm.said.has(m.word("more")) and m.ended() == 0, "a stone without light has none to hand on, and the second time he is told how one goes about it")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var todo := _search(m, "egg")
	for q in todo.size() - 2:
		await _turn(t, p, m, int(todo[q]))
	t._gate("GE3", m.lit.size() >= 2 and m.num("turns") >= 8, "the light goes from stone to stone", "%s, it ends on %s" % [m.lit, m.lands])


static func _to(t: Variant, p: Variant, m: PlaceMoment, goal: String) -> void:
	for i: int in _search(m, goal):
		await _turn(t, p, m, i)
	await t.until(p, func() -> bool: return goal in p.card_ids(), 6.0)
	t._gate("GE4", m.lands == goal and goal in p.card_ids(), "turned as the search has it the light lies there, and he may leave it", "%s over %s" % [m.lands, m.lit])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _to(t, p, m, "window")                  # first the other one, and on
	await p.press_card("leave")
	await _to(t, p, m, "egg")
	await p.press_card("egg")


static func right_2(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _to(t, p, m, "window")
	await p.press_card("window")


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.to_hour(p, 11.0)
	await p.frames(90)
	return m.lands == "egg" and m.has_thing("beam0_0") and m.spots().is_empty() and not m.folks.has_person("asks")


static func after_2(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.to_hour(p, 11.0)
	await p.frames(90)
	return m.lands == "window" and m.has_thing("beam0_0") and m.spots().is_empty()


## For the picture tool.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var from: Vector3 = m.here(Vector2(2.0, 9.5)) + Vector3(0.0, 4.4, 0.0)
	var to: Vector3 = m.here(Vector2(0.0, -0.5)) + Vector3(0.0, 0.5, 0.0)
	await t.view(m, "before", from, to)
	var s: Vector3 = m.at_cell(m.stones()[0])
	await t.view(m, "first", s + Vector3(1.6, 1.8, 2.2).rotated(Vector3.UP, m.yaw), s + Vector3(0.0, 0.9, 0.0))
	var e: Vector3 = m.at_cell(m.place("egg"))
	await t.view(m, "egg", e + Vector3(0.8, 1.7, 3.0).rotated(Vector3.UP, m.yaw), e + Vector3(0.0, 0.6, 0.0))
	var w: Vector3 = m.at_cell(m.place("window"))
	var side := -signf(float(m.place("window").x))
	await t.view(m, "window", w + Vector3(3.2 * side, 1.8, 1.6).rotated(Vector3.UP, m.yaw), w + Vector3(0.0, 1.2, 0.0))
	for g: String in ["egg", "window"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 11.0)
		m.end(g)
		await p.frames(200)
		await t.view(m, "after_" + g, from, to)
		var c: Vector3 = m.at_cell(m.place(g))
		await t.view(m, "near_" + g, c + Vector3(1.8 if g == "egg" else 3.2 * side, 1.8, 2.6 if g == "egg" else 1.6).rotated(Vector3.UP, m.yaw), c + Vector3(0.0, 0.8, 0.0))
		if m.has_thing("chick"):
			var k: Vector3 = m.get_thing("chick").global_position
			await t.view(m, "chick", k + Vector3(0.9, 0.5, 1.3).rotated(Vector3.UP, m.yaw), k + Vector3(0.0, 0.1, 0.0))
