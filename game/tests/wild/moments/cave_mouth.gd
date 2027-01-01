extends RefCounted
## The shadow on the stone: where nothing fits he is told what is wrong, then shown; where the walkthrough reckons that his shadow is as large as an
## outline and where it is, the outline takes it; the middle one only with his arm up.
const END := "hand"
const END_2 := "left"
const PICK_2 := {"hand": "left"}
const FIRST := "look"
const HOUR := 21.0


## Where his shadow is as large as `fig` and lies where it lies, found by trying places, a hand's breadth apart, by the rule alone; INF: nowhere.
static func _where(m: PlaceMoment, fig: Dictionary) -> Vector2:
	var best := Vector2.INF
	var least := INF
	for i in 61:
		for k in 46:
			var q := Vector2(-3.0 + 0.1 * float(i), m.WALL + 0.1 * float(k))
			var c: Vector2 = m.cast(q)
			var bad := absf(c.y / float(fig["size"]) - 1.0) * 3.0 + absf(c.x - float(fig["x"]))
			if c.y > 0.0 and bad < least and bad < 0.5:
				least = bad
				best = q
	return best


static func _light(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if m.mode == m.DARK and m.num("won") == 0:
		await t.do(p, m, "light")


## To a place between the fire and the stone, round the fire and not through it.
static func _stand(t: Variant, p: Variant, m: PlaceMoment, q: Vector2, secs: float) -> void:
	if m.field(m.me()).y > m.FIRE - 0.6:
		await p.walk_keys(m.here(Vector2(1.5 * (1.0 if q.x >= 0.0 else -1.0), m.FIRE - 0.9)), 0.3, 10.0)
	for tries in 3:
		await p.walk_keys(m.here(q), 0.1, 8.0)
		if m.field(m.me()).distance_to(q) < 0.16:
			break
	var was: int = m.num("got")
	await t.until(p, func() -> bool: return m.num("got") != was, secs)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.close_all()
	await _light(t, p, m)
	var figs: Array = m.figures()
	var apart := INF
	for i in 3:
		for k in i:
			apart = minf(apart, _where(m, figs[i]).distance_to(_where(m, figs[k])))
	var mine := true
	for f: Dictionary in figs:
		mine = mine and _where(m, f).distance_to(m.stand_for(f)) < 0.15
	t._gate("CM1", mine and apart > 0.7, "for every outline there is one place, and no two of them are the same", "%.2f m between the nearest two" % apart)
	t._gate("CM1p", not _where(m, {"size": 0.8, "x": 0.0}).is_finite() and not _where(m, {"size": 1.3, "x": 9.0}).is_finite(), "planted: an outline smaller than a man, or off the stone, is told to have no place")
	var c0: Vector2 = m.stand_for(figs[0])
	await _stand(t, p, m, Vector2(c0.x * 0.5, -0.2), 4.0)
	var one: bool = m.num("off") == 1 and m.num("got") == 0
	await _stand(t, p, m, m.stand_for(figs[2]) + Vector2(0.0, 0.75 if float(m.stand_for(figs[2]).y) < 0.3 else -0.75), 4.0)
	t._gate("CM2", one and m.num("off") == 2 and m.pm.said[-1].begins_with("For ") or m.pm.said[-1].begins_with("You would be"), "where nothing fits he is told so, and the second time what is wrong", str(m.pm.said.slice(-2)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _light(t, p, m)
	await _stand(t, p, m, _where(m, m.figures()[0]), 5.0)
	t._gate("CM3", m.num("got") == 1, "standing where it reckons out, the first is filled by keeping still", str(m.pm.said.slice(-1)))


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _light(t, p, m)
	await _stand(t, p, m, _where(m, m.figures()[1]), 4.0)
	var still: bool = m.num("got") == 1 and m.pm.said.has(m.word("arm"))
	for tries in 3:
		if m.fit != 1:
			await _stand(t, p, m, _where(m, m.figures()[1]), 1.0)
		await p.key("E")
		if m.num("got") == 3:
			break
	t._gate("CM4", still and m.num("got") == 3, "the one with the arm up waits until he lifts his", "got %d" % m.num("got"))
	await _stand(t, p, m, _where(m, m.figures()[2]), 5.0)
	await t.until(p, func() -> bool: return "hand" in p.card_ids(), 8.0)
	t._gate("CM5", m.num("won") == 1 and "left" in p.card_ids(), "with the third they all move, and he is asked how it ends")
	await p.press_card("hand")


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await p.frames(60)
	return m.has_thing("line3") and m.has_thing("shade3") and m.has_thing("fire") and not m.folks.has_person("asks") and m.spots().is_empty()


static func after_2(_t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await p.frames(60)
	return not m.has_thing("line3") and not m.has_thing("shade0") and not m.has_thing("fire")


## For the picture tool.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var from: Vector3 = m.here(Vector2(3.0, 6.0)) + Vector3(0.0, 2.3, 0.0)
	var to: Vector3 = m.here(Vector2(0.0, -2.0)) + Vector3(0.0, 1.4, 0.0)
	await t.to_hour(p, 16.0)
	await t.view(m, "day", from, to)
	await t.to_hour(p, 21.0)
	m.put("met", 1)
	await _light(t, p, m)
	await _stand(t, p, m, Vector2(0.9, -0.7), 0.5)
	await t.view(m, "lit", m.here(Vector2(-0.6, 5.2)) + Vector3(0.0, 1.9, 0.0), to)
	m.put("off", 3)
	m._worn()
	await _stand(t, p, m, _where(m, m.figures()[2]), 1.2)
	await t.view(m, "fits", m.here(Vector2(-0.6, 5.2)) + Vector3(0.0, 1.9, 0.0), to)
	m.put("got", 7)
	m.put("won", 1)
	m.again()
	m._hot = true
	m._hearth()
	await p.walk_keys(m.here(Vector2(-3.5, 2.5)), 0.5, 10.0)
	await t.view(m, "all", m.here(Vector2(0.3, 4.6)) + Vector3(0.0, 1.9, 0.0), to)
	for e: String in ["hand", "left"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 21.0 if e == "hand" else 18.0)
		m.end(e)
		await p.frames(60)
		await t.view(m, "after_" + e, m.here(Vector2(0.3, 4.6)) + Vector3(0.0, 1.9, 0.0), to)
