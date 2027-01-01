extends RefCounted
## The chain of barter: the way from the pebble to what the small hand wants is found by search from what each hand holds and has drawn, for
## every tale; what is not wanted comes back; who takes the other turning has the pebble again; whoever runs finds the hatches shut.
const END := "one"
const END_2 := "other"
const FIRST := "small"
const HOUR := 21.0


static func _trade(t: Variant, p: Variant, m: PlaceMoment, hatches: Array) -> void:
	for i: int in hatches:
		await t.until(p, func() -> bool: return not m.spots().is_empty(), 12.0)
		await t.do(p, m, "hatch%d" % i)
		await p.frames(3)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var hs: Array = m.hatches()
	var best: Array = m.way(0, hs, m.wanted())
	var cut := hs.duplicate()
	cut[int(best[-1])] = [0, 0]
	t._gate("BC1", best.size() == 5 and m.way(0, cut, m.wanted()).is_empty(), "five hatches from the pebble to what is wanted; planted: without the last of them the search finds no way", str(best))
	var forks := 0
	for g in 13:
		forks += int(hs.filter(func(h: Array) -> bool: return int(h[1]) == g).size() == 2)
	t._gate("BC2", forks == 1 and hs.filter(func(h: Array) -> bool: return int(h[0]) == 0).size() == 1, "at one place of the chain two hands want the same, and one hand gives the pebble back")
	await t.do(p, m, "small")
	t._gate("BC3", m.num("met") == 1 and m.mine() == 0 and "leave" in p.card_ids(), "he is told who asks for what, and has the pebble", t.card_words(p).left(70))
	await p.press_card("leave")
	var no := -1
	for i in 7:
		if int(hs[i][1]) != 0:
			no = i
	await _trade(t, p, m, [no, no])
	t._gate("BC4", m.mine() == 0 and m.num("missed") == 2 and m._hint == int(best[0]) and m.pm.said[-1].contains("Who was it"), "twice where it is not wanted: he has it back, and is shown where it is", str(m.pm.said.slice(-1)))
	var round_: Array = []                                # the other turning: back to the pebble
	var has := 0
	while round_.is_empty() or has != 0:
		var ways := range(7).filter(func(i: int) -> bool: return int(hs[i][1]) == has)
		var i: int = ways[-1]
		round_.append(i)
		has = int(hs[i][0])
	await _trade(t, p, m, round_)
	t._gate("BC5", m.mine() == 0 and m.pm.said.has(m.word("round")), "once round the block", str(round_))
	await p.walk_keys(m._feet[0], 0.4, 8.0)
	await p.walk_keys(m._feet[3], 0.4, 4.0, true)
	await p.walk_keys(m._feet[6], 0.4, 4.0, true)
	t._gate("BC6", m.spots().is_empty() and m.pm.said.has(m.word("ran")), "he runs over their roofs, and they shut")
	await t.until(p, func() -> bool: return not m.spots().is_empty() and m._open.min() > 0.9, 12.0)
	t._gate("BC7", not m.spots().is_empty(), "and open again")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _trade(t, p, m, m.way(m.mine(), m.hatches(), m.wanted()).slice(0, 2))


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if m.num("met") == 0:
		await t.do(p, m, "small")
		await p.press_card("leave")
	await _trade(t, p, m, m.way(m.mine(), m.hatches(), m.wanted()))
	t._gate("BC8", m.mine() == m.wanted(), "he has what the small hand wants", m.good(m.mine()))
	await t.do(p, m, "small")
	t._gate("BC9", "one" in p.card_ids() and "other" in p.card_ids(), "and may give it, or keep it", t.card_words(p).left(50))
	await p.press_card("one")


static func after(_t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await p.frames(60)
	return m.spots().is_empty() and m.has_thing("shine7") and m._open.min() > 0.9 and not m.has_thing("arm0") and m.has_thing("door") == (m.tale == 2)


## For the picture tool.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.view(m, "whole", m.pt(0.6, 7.2) + Vector3(0.0, 3.0, 0.0), m.pt(0.0, -0.4) + Vector3(0.0, 0.3, 0.0))
	await t.view(m, "small", m.pt(0.2, 1.7) + Vector3(0.0, 1.6, 0.0), m.pt(0.0, 0.0) + Vector3(0.0, 0.4, 0.0))
	m.put("met", 1)
	m.put("mine", 1)
	m._hold()
	for i in 7:
		var s: Transform3D = m._seats[i]
		if i in [0, 1, 3, 4, 6]:
			await t.view(m, "hatch%d" % i, s * Vector3(0.1, 1.55, 1.75), s * Vector3(0.0, 0.5, 0.0), 55.0)
	m.put("mine", m.wanted() + 1)
	m._hold()
	await p.walk_keys(m._feet[7], 0.3, 20.0)
	await p.frames(20)
	await t.view(m, "held", m.pt(1.5, 3.4) + Vector3(0.0, 1.8, 0.0), m._feet[7] + Vector3(0.0, 0.8, 0.0))
	for e: String in ["one", "other"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 21.5)
		await p.frames(60)
		m.end(e)
		await p.frames(700)
		await t.view(m, "after_" + e, m.pt(1.2, 6.0) + Vector3(0.0, 2.2, 0.0), m.pt(0.0, -0.6) + Vector3(0.0, 0.5, 0.0))


## The second end: every hatch is shut and dark, also by night.
static func after_2(_t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await _t.until(p, func() -> bool: return m._open.max() < 0.1, 25.0)      # one after another
	return m.spots().is_empty() and m._open.max() < 0.1 and not m.has_thing("shine7") and not m.has_thing("arm0")
