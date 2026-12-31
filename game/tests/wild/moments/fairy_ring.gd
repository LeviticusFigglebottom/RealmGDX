extends RefCounted
## Whoever holds out his hand to a light that has nothing is laughed at; whoever watches which of them ducks finds it, three times out of five.
const END := "one"
const HOUR := 22.0


## He stands in the middle until the bells have stopped, and sees who ducks: {has: who sat lower at the last, liars}.
static func _watch(t: Variant, p: Variant, m: PlaceMoment) -> int:
	await p.walk_keys(m.mid_, 0.5, 10.0)
	await t.until(p, func() -> bool: return m.mode == m.PLAYS, 6.0)
	var low := -1
	for i in 2400:
		if m.mode == m.ASKS and m._show <= 0.0:
			break
		if m.mode == m.QUIET:
			return -1
		if i % 3 == 0:                            # what one sees: which warm light sits lowest
			var y := INF
			for x: Transform3D in m.lies("warm"):
				if x.basis.x.length() < 0.05:
					continue
				for k in m.N:
					if m.flat(x.origin, m._seats[k]) < 0.2 and x.origin.y - m._seats[k].y < y:
						y = x.origin.y - m._seats[k].y
						low = k
		await p.frames(1)
	return low


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "middle")
	await p.press_card("play")
	for r in 5:
		if m.mode == m.QUIET:
			break
		var has: int = await _watch(t, p, m)
		if r == 0:
			t._gate("FR1", has == m.holder() and m.liars.is_empty(), "who ducks has it", "%d, and it is %d" % [has, m.holder()])
		elif r == 2:
			t._gate("FR2", has == m.holder() and m.liars.size() == 2 and not m.holder() in m.liars, "two are warm that have nothing, and do not duck", str(m.liars))
		await t.do(p, m, "light%d" % posmod(has + 5, 12), 10.0)
		await p.frames(5)
	t._gate("FR3", m.ended() == 0 and m.num("won") == 0 and m.num("lost") == 1 and m.num("wrongs") == 3 and m.found == 0, "three wrong ones and the game is lost, and nothing else", str(m.pm.said.slice(-2)))


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(10)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 3:
		if m.num("won") != 0:
			break
		await t.do(p, m, "middle")
		for r in 5:
			if m.num("won") != 0 or m.mode == m.QUIET:
				break
			var has: int = await _watch(t, p, m)
			if has >= 0:
				await t.do(p, m, "light%d" % has, 10.0)
			await p.frames(5)
	t._gate("FR4", m.num("won") == 1 and m.found == 3, "three that ducked, and it is his", "%d found" % m.found)
	if not "one" in p.card_ids():
		await t.do(p, m, "prize")
	await p.press_card("one")


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await p.close_all()
	await p.walk_keys(m.mid_ + Vector3(0.9, 0.0, 0.0), 0.3, 20.0)
	await p.frames(90)
	var over: float = m.flat(m.get_thing("one").global_position, m.mid_)
	t._gate("FR5", over > 0.3 and not m.has_thing("cool"), "one has stayed, and moves over", "%.2f m" % over)
	return m.has_thing("one") and m.has_thing("stays")


## For the picture tool: from his own eyes in the middle, who has it, and in the third round with two who lie; the prize, and what stays.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "middle")
	await p.press_card("play")
	var up := Vector3(0.0, 1.6, 0.0)
	for r in 3:
		await p.walk_keys(m.mid_, 0.3, 8.0)
		await t.until(p, func() -> bool: return m.mode == m.PLAYS and m.step >= m.path.size() - 3, 30.0)
		var at: Vector3 = m._seats[m.holder()]
		if r != 1:
			await t.view(m, "round%d" % (r + 1), m.mid_ + up - (at - m.mid_).normalized() * 1.2, at + Vector3(0.0, 0.3, 0.0), 75.0)
			await t.view(m, "ring%d" % (r + 1), m.mid_ + Vector3(0.0, 3.4, 8.0).rotated(Vector3.UP, m.yaw), m.mid_)
		await t.until(p, func() -> bool: return m.mode == m.ASKS and m._show <= 0.0, 20.0)
		await t.do(p, m, "light%d" % (m.holder() if r == 0 else posmod(m.holder() + 5, 12)), 10.0)
	for e: String in ["one", "other"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 11.0)
		m.end(e)
		await t.view(m, "after_" + e, m.mid_ + Vector3(0.5, 1.3, 2.2).rotated(Vector3.UP, m.yaw), m.mid_ + Vector3(0.0, 0.2, 0.0))
