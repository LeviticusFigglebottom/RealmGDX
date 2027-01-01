extends RefCounted
## The scale: three against three, then one against one, and he knows it, for whichever of the nine it is (reckoned here for all nine, heavier and
## lighter); by the brother's thumb: with the sides changed over the same side sinks, and with nothing in the pans as well.
const END := "one"
const END_2 := "other"
const FIRST := "brother"
const HOUR := 19.0


## What one weighing says about those that were shared out into left, right and shelf: the ones that may still be it.
static func _left_over(three: Array, dip: int, way: int) -> Array:
	return three[2] if dip == 3 else (three[0] if (dip == 1) == (way > 0) else three[1])


static func _reckons(m: PlaceMoment, way: int) -> bool:
	for which in 9:
		var one := _left_over([[0, 1, 2], [3, 4, 5], [6, 7, 8]], m.beam([0, 1, 2], [3, 4, 5], which, way), way)
		var two := _left_over([[one[0]], [one[1]], [one[2]]], m.beam([one[0]], [one[1]], which, way), way)
		if int(two[0]) != which:
			return false
	return true


static func _take(p: Variant, m: PlaceMoment, those: Array) -> void:
	for i: int in those:
		for tries in 6:                                    # until he stands before that very one
			await p.walk_keys(m.stand(i), 0.1, 9.0)
			if m.before(m.me()) == i:
				break
		p.look_at(m._seat(i))
		await p.frames(2)
		await p.key("E")
		if m.where_(i) != m.ARMS:
			print("    the one from %s is not on his arm" % m.mark(i))


static func _fill(t: Variant, p: Variant, m: PlaceMoment, side: int, those: Array) -> void:
	await _take(p, m, those)
	for i: int in those:
		await t.do(p, m, "pan%d" % side)


static func _weigh(t: Variant, p: Variant, m: PlaceMoment, l: Array, r: Array) -> int:
	await _fill(t, p, m, m.LEFT, l)
	await _fill(t, p, m, m.RIGHT, r)
	await t.do(p, m, "beam")
	await p.frames(60)
	return m.num("dip")


static func _empty(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _home(p, m)
	for side: int in [m.LEFT, m.RIGHT]:
		if not m.those(side).is_empty():
			await t.do(p, m, "pan%d" % side)
			await _home(p, m)


static func _home(p: Variant, m: PlaceMoment) -> void:
	if not m.those(m.ARMS).is_empty():
		await p.walk_keys(m.stand(m.those(m.ARMS)[0]), 0.1, 9.0)
		await p.frames(2)
		await p.key("E")


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	t._gate("OS0", m.has_thing("soup") == m.thumb() and m.num("won") == 0, "beside the brother who does not eat stands his supper, before anything is said of him; beside no other")
	t._gate("OS1", _reckons(m, 1) and _reckons(m, -1) and m.beam([], [], -1, 0) == 1 and m.beam([0], [1], -1, 0) == 1 and m.beam([1], [0], -1, 0) == 1,
		"two weighings find any of the nine, heavier or lighter; by the thumb the left sinks whatever lies there")
	t._gate("OS1p", m.beam([0, 1, 2, 3], [4, 5, 6, 7], 2, 1) == m.beam([0, 1, 2, 3], [4, 5, 6, 7], 3, 1) and m.beam([2], [3], 8, 1) == 3, "planted: one weighing does not tell two in the same pan apart")
	await t.do(p, m, "brother")
	t._gate("OS2", m.num("met") == 1 and "leave" in p.card_ids(), "he is told who, what and how", t.card_words(p).left(80))
	await p.press_card("leave")
	for n in 2:
		var not_it := 4 if m.odd() != 4 else 5
		await _take(p, m, [not_it])
		await t.do(p, m, "brother")
	t._gate("OS3", m.num("round") == 2 and m.num("won") == 0 and m.pm.said.has(m.word("vain_more")) and m.those(m.ARMS).is_empty(), "two wrong ones: he counts anew, and tells him how one goes about it", str(m.pm.said.slice(-1)))
	await t.do(p, m, "brother")
	await p.press_card("none" if m.thumb() else "thumb")
	t._gate("OS4", m.num("won") == 0, "a guess at the wrong thing is answered", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _weigh(t, p, m, [0, 1, 2], [3, 4, 5])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if m.num("used") == 0 or m.num("dip") == 0 or m.those(m.LEFT) != [0, 1, 2]:
		await _empty(t, p, m)
		await _weigh(t, p, m, [0, 1, 2], [3, 4, 5])
	var first: int = m.num("dip")
	if m.thumb():
		await _empty(t, p, m)
		await _weigh(t, p, m, [3, 4, 5], [0, 1, 2])
		var second: int = m.num("dip")
		await _empty(t, p, m)
		await t.do(p, m, "beam")
		t._gate("OS5", first == 1 and second == 1 and m.num("dip") == 1, "the sides changed over, and then nothing in them: the left sinks each time", str(m.pm.said.slice(-3)))
		await t.do(p, m, "brother")
		await p.press_card("thumb")
	else:
		var way := int(m.rule("odd"))
		var three := _left_over([[0, 1, 2], [3, 4, 5], [6, 7, 8]], first, way)
		await _empty(t, p, m)
		await _weigh(t, p, m, [three[0]], [three[1]])
		var one: Array = _left_over([[three[0]], [three[1]], [three[2]]], m.num("dip"), way)
		t._gate("OS5", m.num("used") == 2, "after two weighings he knows it, by what the beam did", m.mark(int(one[0])))
		await _empty(t, p, m)
		await _take(p, m, one)
		await t.do(p, m, "brother")
	t._gate("OS6", m.num("won") == 1 and "one" in p.card_ids() and "other" in p.card_ids(), "it is the one, and he may say what is to be written down", t.card_words(p).left(60))
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.spots().is_empty() and m.has_thing("shelf") and m.lies("skulls").size() == (10 if m.tale == 2 else 9) and not m.folks.has_person("brother") and m.has_thing("mug") == (m.tale == 1)


## For the picture tool.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.view(m, "whole", m.pt(-3.4, 6.4) + Vector3(0.0, 2.6, 0.0), m.pt(-0.2, -0.6) + Vector3(0.0, 1.0, 0.0))
	m.put("met", 1)
	await p.walk_keys(m.stand(5), 0.1, 30.0)
	p.look_at(m._seat(5))
	await p.frames(10)
	await t.view(m, "shelf", m.stand(5) + (m.stand(5) - m._seat(5)) * Vector3(0.5, 0.0, 0.5) + Vector3(0.0, 1.7, 0.0), m._seat(5))
	await _weigh(t, p, m, [0, 1, 2], [3, 4, 5])
	await p.frames(200)
	await t.view(m, "beam", m.pt(-0.9, -1.9) + Vector3(0.0, 1.9, 0.0), m.pt(-0.9, 1.5) + Vector3(0.0, 1.2, 0.0), 75.0)
	for e: String in ["one", "other"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 19.5)
		m.end(e)
		await t.view(m, "after_" + e, m.pt(0.4, 1.0) + Vector3(0.0, 1.9, 0.0), m.pt(-0.2, -2.4) + Vector3(0.0, 0.6, 0.0))


## The second end: nobody counts any more, and the row is as the end says (its `stays`), which is not as the first one leaves it.
static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	var first: Dictionary = PlaceMoments.end_of(m.doc, 1, m.tale)
	return m.spots().is_empty() and m.has_thing("shelf") and m.lies("skulls").size() >= 8 and not m.folks.has_person("brother") and (String(m.end_row().get("stays", "")) != String(first.get("stays", "")) or m.has_thing("mug") != (int(first.get("mug", 0)) == 1))
