extends RefCounted
## The chain in the sand. In haste it runs back; whoever stays till the water comes is in it to the neck, and that tide is over; at the next low
## water seven pulls, each when the chain lies still, bring all of it.
const END := "all"
const HOUR := 11.02
const FIRST := "pull"


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "pull")
	await t.until(p, func() -> bool: return m.rests(), 8.0)
	await p.key("E")
	await p.frames(8)
	var two: int = m.pulls
	await p.key("E")                                          # it has not come to rest
	await p.frames(4)
	t._gate("PG1", two == 2 and m.pulls == 1, "pulled again too soon, it runs back by a fathom", "%d, then %d" % [two, m.pulls])
	await t.until(p, func() -> bool: return m.num("tide") != 0, 60.0)
	t._gate("PG2", m.pm.said.has(m.word("turns")) and m.pm.said.has(m.word("runs_in")) and m.pm.said.has(m.word("caught")) and m.num("got") == 0, "the water is told twice, then it is there, and has him", str(m.pm.said.slice(-3)))
	await t.until(p, func() -> bool: return m._flood < 0.0, 6.0)
	t._gate("PG3", not m.low() and m.spots().size() == 1 and String(m.spots()[0]["key"]) == "look", "that tide is over")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 23.2)                                  # the next low water
	await t.do(p, m, "pull")
	for i in 12:
		if m.pulls == 0 or m.ended() != 0:
			break
		await t.until(p, func() -> bool: return m.rests(), 8.0)
		await p.key("E")
		await p.frames(4)
	t._gate("PG4", m.num("got") == 7, "seven pulls between two waters", "%d" % m.num("got"))


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("chain") and m._drawn == 7
