extends RefCounted
## Whoever reaches into plain cloth, or takes a step, hears thirty-one bells, and the last thing goes back; whoever stands and takes what
## stands open before him has five of seven.
const END := "one"
const HOUR := 10.0


static func _begin(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if not m._learns and m.count() < m.WANTS:
		await t.do(p, m, "look")
		await p.press_card("go")
	if PlaceMoment.flat(m.me(), m.stand()) > 0.8:
		await p.walk_keys(m.stand(), 0.4, 6.0)
	p.look_at(m._hang)
	await t.until(p, func() -> bool: return m.stands_s >= m.rule("settle_s") and m._rest <= 0.0, 8.0)


## Takes when one is well before him: `right`, or when there is none.
static func _take(t: Variant, p: Variant, m: PlaceMoment, right_: bool) -> void:
	await _begin(t, p, m)
	await t.until(p, func() -> bool: return (m.before(m.me()) >= 0) == right_ and (not right_ or _middle(m)), 25.0)
	await p.key("E")
	await p.frames(4)


static func _middle(m: PlaceMoment) -> bool:
	var to := atan2(m.me().x - m._hang.x, m.me().z - m._hang.z)
	var q: int = m.before(m.me())
	return absf(angle_difference(m.angle + TAU * float(q) / 7.0, to)) < 0.16


## Nothing of it takes the key from the place's own spot.
static func _clear(m: PlaceMoment) -> bool:
	return m.spots().all(func(s: Dictionary) -> bool: return PlaceMoment.flat(s["at"], m.spot()) >= 3.5)


static func _how_near(m: PlaceMoment) -> String:
	return str(m.spots().map(func(s: Dictionary) -> String: return "%s %.1f m" % [s["key"], PlaceMoment.flat(s["at"], m.spot())]))


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	t._gate("BC0", _clear(m), "its key keeps clear of the spot where the place's own card is opened", _how_near(m))
	await _take(t, p, m, false)
	t._gate("BC1", m.num("rings") == 1 and m.count() == 0, "a hand in plain cloth, and all the bells ring", str(m.pm.said.slice(-1)))
	await _take(t, p, m, true)
	var one: int = m.count()
	await t.until(p, func() -> bool: return m._rest <= 0.0, 4.0)
	await p.walk_keys(m.me() + m._back.cross(Vector3.UP) * 1.2, 0.3, 2.0)
	await p.frames(10)
	t._gate("BC2", one == 1 and m.num("rings") == 2 and m.count() == 0 and m.ended() == 0, "he goes to the pocket: they ring, and what he had goes back", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 14:
		if m.count() >= 3:
			break
		await _take(t, p, m, true)
	t._gate("BC3", m.count() == 3 and m.ended() == 0, "he stands still, and three come to him", "%d rings; %s" % [m.num("rings"), m.pm.said.slice(-1)])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	t._gate("BC0", _clear(m), "half way too its key keeps clear of the spot where the place's own card is opened", _how_near(m))
	for tries in 20:
		if m.count() >= m.WANTS:
			break
		await _take(t, p, m, true)
	await p.press_card("one")
	if m.ended() == 0:
		await t.do(p, m, "five")
		await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("coat") and m.has_thing("post") and m.spots().is_empty()


## For moment_shots.gd: the coat from the road, from where one stands before it, and as it stays.
static func views(t: Variant, _p: Variant, m: PlaceMoment) -> void:
	var up := Vector3(0.0, 1.65, 0.0)
	var side: Vector3 = m._back.cross(Vector3.UP)
	await t.view(m, "road", m._hang - m._back * 5.0 - side * 1.6 + up, m._hang + Vector3(0.0, 1.3, 0.0))
	m.angle = atan2(-m._back.x, -m._back.z)
	await t.view(m, "before", m._hang - m._back * 2.0 - side * 0.5 + up, m._hang + Vector3(0.0, 1.05, 0.0))
	for e in 2:
		m.put("got", 31)
		m.put("end", e + 1)
		m.again()
		await t.view(m, "after%d" % (e + 1), m._hang - m._back * 4.0 - side * 1.2 + up, m._hang + Vector3(0.0, 1.1, 0.0))
