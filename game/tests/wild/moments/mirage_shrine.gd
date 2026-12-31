extends RefCounted
## What he lays in at one hour is answered at the next: the wrong thing comes back, to the right one there is a new message. The body comes
## and goes meanwhile. While he stands in its place it does not come.
const END := "one"
const HOUR := 10.0


## The body grown for the hour that it is. In the country it does that by itself; on a stage nobody tends it.
static func _comes(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	if t.has_method("step"):
		for i in 4000:
			m.pm.pl.bodies.tend([m.me()] as Array[Vector3], m.hour(), 0.0)
			if m.stands() == m.there() and m.pm.pl.bodies.is_settled(m.id):
				break
			OS.delay_msec(2)
			await t.process_frame
		await t.physics_frame
		await t.physics_frame
	else:
		await t.until(p, func() -> bool: return m.stands() == m.there(), 25.0)
	await p.frames(30)
	return m.stands() == m.there()


static func _sleep(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.do(p, m, "blanket")
	return await _comes(t, p, m) and m.there()


static func _give(t: Variant, p: Variant, m: PlaceMoment, i: int) -> void:
	await t.do(p, m, "take%d" % i)
	await t.do(p, m, "lay")


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.close_all()
	await t.do(p, m, "take%d" % ((m.wants() + 1) % 3))
	var by_day: bool = not m.stands() and t.spot_of(m, "lay").is_empty()
	var came: bool = await _sleep(t, p, m)
	var up: float = m.bowl().y - m.floor_y
	await t.do(p, m, "lay")
	var laid: bool = m.num("lies") != 0 and t.spot_of(m, "see").is_empty()      # not in the same hour
	var again: bool = await _sleep(t, p, m)
	t._gate("MS1", by_day and came and up > 0.3 and up < 0.8 and laid and again, "by day there is no bowl; at dusk it stands on its steps, and what he lays in is answered at dawn and not before", "the bowl's floor %.2f m up, hour %.1f, %s" % [up, m.hour(), m.pm.said.slice(-2)])
	await t.do(p, m, "see")
	var told: String = t.card_words(p)
	await p.close_all()
	t._gate("MS2", m.num("step") == 0 and m.num("lies") == 0 and m.num("wrongs") == 1 and told.contains(m.word("back" + str((m.wants() + 1) % 3))), "the wrong thing comes back", told.left(120))
	await _give(t, p, m, (m.wants() + 2) % 3)
	await _sleep(t, p, m)
	await t.do(p, m, "see")
	told = t.card_words(p)
	await p.close_all()
	t._gate("MS3", m.num("step") == 0 and told.contains(m.word("more0")), "twice wrong, and he is told how to read it", told.right(120))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _give(t, p, m, m.wants())
	await _sleep(t, p, m)
	await t.do(p, m, "see")
	t._gate("MS4", m.num("step") == 1 and t.card_words(p).contains(m.word("q1")), "to the right thing there is a new message", t.card_words(p).left(120))
	await p.close_all()
	await t.do(p, m, "take%d" % m.wants())


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _comes(t, p, m)
	for n in 2:
		if m.num("hand") != m.wants() + 1:
			await t.do(p, m, "take%d" % m.wants())
		await t.do(p, m, "lay")
		await _sleep(t, p, m)
		await t.do(p, m, "see")
		if n == 0:
			await p.close_all()
	await p.press_card("one")


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await p.walk_keys(m.blanket(), 0.5, 40.0)
	await t.to_hour(p, 12.0)
	var gone: bool = await _comes(t, p, m) and m.spots().is_empty() and not m.has_thing("in_bowl")
	await t.to_hour(p, 18.2)
	var came: bool = await _comes(t, p, m) and m.has_thing("in_bowl")
	await t.do(p, m, "later")
	return gone and came and m.num("read_on") != 0 and m.has_thing("stays")
