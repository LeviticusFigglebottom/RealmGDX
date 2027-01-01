extends RefCounted
## What he lays in at one hour is answered at the next: the wrong thing comes back, to the right one there is a new message. The body comes
## and goes meanwhile. While he stands in its place it does not come.
const END := "one"
const HOUR := 10.0


## It stands in its hour and not out of it; only from under his feet it does not go.
static func _so(m: PlaceMoment) -> bool:
	return m.stands() == m.there() or (m.stands() and m._within(m.me()))


## The body grown for the hour that it is. In the country it does that by itself; on a stage nobody tends it.
static func _comes(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	if t.has_method("step"):
		for i in 4000:
			m.pm.pl.bodies.tend([m.me()] as Array[Vector3], m.hour(), 0.0)
			if _so(m) and m.pm.pl.bodies.is_settled(m.id):
				break
			OS.delay_msec(2)
			await t.process_frame
		await t.physics_frame
		await t.physics_frame
	else:
		await t.until(p, func() -> bool: return _so(m), 25.0)
	await p.frames(30)
	return _so(m)


static func _sleep(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.do(p, m, "blanket")
	var in_: int = mini(posmod(m.minute() - 360, 1440), posmod(m.minute() - 1080, 1440))      # so many minutes into its hour
	var up: bool = await _comes(t, p, m)
	print("    woken %d minutes into its hour; it stands: %s" % [in_, up])
	return up and m.stands() and in_ <= 15


static func _give(t: Variant, p: Variant, m: PlaceMoment, i: int) -> void:
	await t.do(p, m, "take%d" % i)
	await t.do(p, m, "lay")


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	t._gate("MS9", PlaceMoment.flat(m.spots()[0]["at"], m.spot()) >= 3.5, "the first thing to do leaves the place's own spot its own key", "%.1f m" % PlaceMoment.flat(m.spots()[0]["at"], m.spot()))
	var comes: Array[int] = [360, 1080]
	var bad: Array[int] = []
	for now in range(0, 1440, 7):             # begun at whatever minute, he wakes in one of its hours, and early in it
		var wakes: int = posmod(now + m.until_next(now, comes, 6), 1440)
		if not (wakes in [366, 1086]) or m.until_next(now, comes, 6) < 7:
			bad.append(now)
	t._gate("MS0", bad.is_empty() and m.until_next(420, comes, 6) == 666 and m.until_next(1119, comes, 6) == 687, "slept from any minute of the day he wakes six minutes after it has come", str(bad))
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


## Sleeps begun at several hours, by the clock that the country has: each ends in the hour, and the bowl can be got at.
static func _sleeps(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var got: Array[bool] = []
	for h: float in [5.8, 7.2, 12.5, 17.9, 19.4]:
		await t.to_hour(p, h)
		await _comes(t, p, m)
		got.append(await _sleep(t, p, m))
	t._gate("MS5", not false in got, "whenever he lies down, he wakes and it stands there", str(got))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await p.walk_keys(m.blanket(), 0.5, 30.0)
	await _sleeps(t, p, m)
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


## What the picture tool shows of it (moment_shots.gd, views=1).
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var o := Vector3(sin(m.yaw), 0.0, cos(m.yaw))
	await t.view(m, "front", m.at(0.6, m.half.y + 6.5) + Vector3(0.0, 1.8, 0.0), m.at(-0.6, m.half.y + 1.0) + Vector3(0.0, 0.4, 0.0), 80.0)
	await t.do(p, m, "look")
	await p.close_all()
	for i in 3:
		await t.view(m, "source%d" % i, m.thing_at(i) + o * 1.5 + Vector3(0.0, 1.5, 0.0), m.thing_at(i) + Vector3(0.0, 0.2, 0.0))
	await p.walk_keys(m.blanket(), 0.4, 20.0)
	await t.to_hour(p, 18.2)
	for q: int in [1, 2, 3, 0]:
		m.put("lies", q if q > 0 else 1)
		m.put("since", m.slot() + (1 if q > 0 else 0))
		await _comes(t, p, m)
		m._in_bowl()
		var b := m.over(0.0, 1.4, 0.0)
		await t.view(m, "bowl%d" % q, m.bowl() + Vector3(0.0, 1.65, 0.0) + o * 0.35, b)
	for e: String in ["one", "other"]:
		m.state().clear()
		m.state()[PlaceMoments.TALE] = m.told
		m.end(e)
		m.pm.pl.card = {}
		await p.frames(20)
		await t.view(m, "after_" + e, m.board() + o * 3.4 + Vector3(-0.8, 1.7, 0.0), m.board() + Vector3(0.0, 0.5, 0.0))
