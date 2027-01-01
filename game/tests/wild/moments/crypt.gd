extends RefCounted
## The will: laid out as it stands it does not come out; with one spoon of his own, with two heaps of eight, with the fourth child it does. What the
## right shares are is reckoned here from what the will and the heirs say.
const END := "one"
const END_2 := "other"
const FIRST := "table"
const HOUR := 18.5


static func _take(_t: Variant, p: Variant, m: PlaceMoment, what: Variant) -> void:
	await _t.do(p, m, "table")
	if "leave" in p.card_ids() and p.card_ids().size() == 1:      # the will, the first time
		await p.press_card("leave")
		await _t.do(p, m, "table")
	if m.house():
		for i: int in what:
			await p.press_card("p%d" % i)
	else:
		var n := int(what)
		while n > 0:
			var k: int = 5 if n >= 5 else (2 if n >= 2 else 1)
			await p.press_card("n%d" % k)
			n -= k
	if "leave" in p.card_ids():
		await p.press_card("leave")


static func _clear(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "table")
	if "clear" in p.card_ids():
		await p.press_card("clear")
	if "leave" in p.card_ids():
		await p.press_card("leave")


static func _bits(mask: int, n: int) -> Array:
	return range(n).filter(func(i: int) -> bool: return mask >> i & 1)


static func _out(t: Variant, p: Variant, m: PlaceMoment, parts: Array) -> void:
	for i in parts.size():
		if parts[i] is Array and not (parts[i] as Array).is_empty() or parts[i] is int and int(parts[i]) > 0:
			await _take(t, p, m, parts[i])
			await t.do(p, m, "lay%d" % i)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "table")
	t._gate("CR1", "leave" in p.card_ids() and m.num("met") == 1, "the first key has the will read out", t.card_words(p).left(90))
	await p.press_card("leave")
	match m.tale:
		0:
			t._gate("CR2", m.lent(17, [2, 3, 9]) == 1 and m.lent(16, [2, 3, 9]) == -1, "one spoon lent makes seventeen come out; planted: sixteen never do")
			await _out(t, p, m, [9, 5, 3])
			await _clear(t, p, m)
			await _out(t, p, m, [8, 6, 2])                # and now he leaves one lying and has it counted
			await t.do(p, m, "table")
			await p.press_card("count")
		1:
			var worth: Array = m.tale_row()["worth"]
			t._gate("CR2", m.halves(worth) != 0 and m.halves([3, 3, 2, 2, 1]) == 0, "the house can be halved as she counts; planted: one that is worth eleven cannot", str(_bits(m.halves(worth), 11)))
			await _out(t, p, m, [[0, 1, 2, 3], [4, 5, 6, 7, 8, 9, 10]])
			await t.do(p, m, "lift1")                     # he takes it up again and lays it down as it was
			await t.do(p, m, "lay1")
		2:
			await _out(t, p, m, [5, 4, 3])
			await _clear(t, p, m)
			await _out(t, p, m, [4, 4, 4])
			t._gate("CR2", "more" in p.card_ids() and "other" in p.card_ids() and m.num("won") == 0, "laid out in three it comes out, and the card does not hide the fourth lamp", t.card_words(p).left(60))
			await p.press_card("more")
			await _clear(t, p, m)
			await _out(t, p, m, [6, 6, 0])
	t._gate("CR3", m.num("tries") == 2 and m.num("won") == 0 and m.pm.said.size() >= 2 and m.pm.said[-1] != m.pm.said[-2] and not m.pm.said[-1].contains("{"), "twice in vain, and the second time he is told more", str(m.pm.said.slice(-2)))
	p.close_all()


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _clear(t, p, m)
	if m.tale == 0:
		await t.do(p, m, "own")
		await _take(t, p, m, 9)
		await t.do(p, m, "lay0")
		await _take(t, p, m, 3)                          # and with three in his hand
	elif m.tale == 1:
		await _take(t, p, m, _bits(m.halves(m.tale_row()["worth"]), 11))
	else:
		await _out(t, p, m, [3, 3])
	p.close_all()


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	match m.tale:
		0:
			if m.num("own") == 0:
				await t.do(p, m, "own")
			if m.num("hand") > 0:
				await _take(t, p, m, 3)
				await t.do(p, m, "lay1")
				await _take(t, p, m, 2)
				await t.do(p, m, "lay2")
			else:
				await _clear(t, p, m)
				await _out(t, p, m, [9, 6, 2])
			t._gate("CR4", m.on_table() == 1, "nine, six and two, and one is left on the table")
		1:
			if m.num("hand") == 0:
				await _clear(t, p, m)
				await _take(t, p, m, _bits(m.halves(m.tale_row()["worth"]), 11))
			await t.do(p, m, "lay0")
			await _take(t, p, m, _bits(m.on_table(), 11))
			await t.do(p, m, "lay1")
		2:
			if m.laid(0) != 3:
				await _clear(t, p, m)
				await _out(t, p, m, [3, 3])
			await _take(t, p, m, 3)
			await t.do(p, m, "lay2")
			await _take(t, p, m, 3)
			await t.do(p, m, "lay3")
	t._gate("CR5", m.num("won") == 1 and "one" in p.card_ids() and "other" in p.card_ids(), "it comes out, and he may say how it is to be", t.card_words(p).left(60))
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.spots().is_empty() and m.has_thing("niche1") and m.has_thing("lamp1") and not m.folks.has_person("heir0") and (m.tale != 1 or m.has_thing("piece3")) and (m.tale != 2 or m.has_thing("goods"))


## For the picture tool.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.view(m, "whole", m.pt(2.6, 6.6) + Vector3(0.0, 2.7, 0.0), m.pt(-0.5, -0.8) + Vector3(0.0, 0.9, 0.0))
	await t.view(m, "table", m.pt(-0.9, 2.9) + Vector3(0.0, 1.75, 0.0), m.pt(-3.0, 1.4) + Vector3(0.0, 0.9, 0.0))
	m.put("met", 1)
	if m.tale == 0:
		m.put("own", 1)
	await _out(t, p, m, [[9, 4], [[0, 1, 5, 7, 10], [2, 8]], [3, 3, 3, 1]][m.tale])
	p.close_all()
	await _take(t, p, m, [3, [3, 9], 2][m.tale])
	await p.walk_keys(m.pt(0.3, 0.3), 0.2, 8.0)
	await t.view(m, "laid", m.stand(0) + (m.stand(0) - m._seats[0].origin) * 0.5 + Vector3(0.0, 1.75, 0.0), m._seats[0].origin + Vector3(0.0, 0.7, 0.0))
	await t.view(m, "niche", m.stand(1) + (m.stand(1) - m._seats[1].origin) * 0.9 + Vector3(0.0, 1.7, 0.0), m._seats[1].origin + Vector3(0.0, 1.2, 0.0))
	for e: String in ["one", "other"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 19.5)
		m.end(e)
		await t.view(m, "after_" + e, m.pt(1.4, 4.6) + Vector3(0.0, 2.0, 0.0), m.pt(-0.8, -0.8) + Vector3(0.0, 0.9, 0.0))


## The second end: the heirs are gone; the sisters' house stands again in one piece; in the third tale the fourth lamp is out.
static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.spots().is_empty() and m.has_thing("niche1") and not m.folks.has_person("heir0") and m.has_thing("whole") == (m.tale == 1) and (m.tale != 2 or not m.has_thing("lamp3"))
