extends RefCounted
## The farthest one does not hold on the step, held too long it is water, and there is no fourth in his hands; taken from near to far they
## freeze fast one after another, and with the seventh she has said it.
const END := "lay"
const HOUR := 11.0


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.close_all()
	var out := true
	for i in range(1, 7):
		out = out and m.flat(m.at_word[i], m.step_m()) > m.flat(m.at_word[i - 1], m.step_m()) + 0.8
	t._gate("IS0", out and m.spots().size() == 7, "each stands farther out than the one before", str(m.at_word.map(func(q: Vector3) -> float: return snappedf(m.flat(q, m.step_m()), 0.1))))
	for i: int in [6, 3]:
		await t.do(p, m, "take%d" % i)
		await t.do(p, m, "lay")
	t._gate("IS1", m.num("laid") == 0 and m.num("slid") == 2 and m.hand.is_empty() and not t.spot_of(m, "take6").is_empty() and m.pm.said[-1] == m.word("slides2"), "what was not said first slides off, and stands where it was; twice, and he is told which comes first", str(m.pm.said.slice(-1)))
	for i in 4:
		await t.do(p, m, "take%d" % i)
	var three: bool = m.hand.size() == 3 and m.pm.said.has(m.word("full"))
	var gone: bool = await t.until(p, func() -> bool: return m.hand.is_empty(), 80.0)
	t._gate("IS2", three and gone and m.num("laid") == 0 and not t.spot_of(m, "take0").is_empty(), "three at a time and no more; held too long they are water, and have grown again", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for i in 3:
		await t.do(p, m, "take%d" % i)
	for i in 3:
		await t.do(p, m, "lay")
	t._gate("IS3", m.num("laid") == 3 and m.pm.said[-1].contains(m.part(0) + " " + m.part(1)), "in their order they freeze fast, and one can read them", str(m.pm.said.slice(-1)))


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for trip: Array in [[3, 4], [5, 6]]:
		for i: int in trip:
			await t.do(p, m, "take%d" % i)
		for i: int in trip:
			await t.do(p, m, "lay")
	var six: bool = t.card_words(p).contains(m.row(6)) and (m.tale != 2 or m.has_thing("sitter"))
	t._gate("IS4", six and m.ended() == 0, "six lie fast, and he is asked about the seventh", t.card_words(p).left(120))
	await p.press_card("one")
	await p.frames(6)
	t._gate("IS5", t.card_words(p).contains(m.row(7)) and not t.card_words(p).contains("{"), "she says all of it", m.row(7))


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.laid() == 7 and m.spots().is_empty() and m.lies("hollows").size() == 7 and (m.tale != 2 or m.has_thing("scythe") and not m.has_thing("sitter"))
