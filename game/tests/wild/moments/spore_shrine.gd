extends RefCounted
## He stands on one, and what hangs on it goes out; taken up it is refused. The one that does otherwise he finds with his feet, and lays it over.
const END := "one"
const HOUR := 22.0


static func _stand(t: Variant, p: Variant, m: PlaceMoment, i: int) -> bool:
	await p.walk_keys(m.clear_of_others(i), 0.2, 15.0)
	return await t.until(p, func() -> bool: return m.on.size() == 1 and int(m.on[0]) == i and m.stood >= m.rule("sure_s") + 0.2, 6.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	t._gate("SS9", PlaceMoment.flat(m.spots()[0]["at"], m.spot()) >= 3.5, "the first thing to do leaves the place's own spot its own key", "%.1f m" % PlaceMoment.flat(m.spots()[0]["at"], m.spot()))
	await t.do(p, m, "look")
	await p.close_all()
	var i: int = (m.who() + 2) % 7
	var burnt: float = m.burns(i)
	var stood: bool = await _stand(t, p, m, i)
	t._gate("SS1", stood and burnt > 0.0 and m.burns(i) == 0.0 and m.pm.said.has(m.word("tread", {"what": m.what(i)})), "he stands on one, and what hangs on it goes out", "%s; %.2f m from another; %s" % [m.on, _next_to(m, i), m.pm.said.slice(-1)])
	await t.do(p, m, "lay")
	await t.do(p, m, "lay")
	t._gate("SS2", m.num("wrong") == 2 and m.ended() == 0 and m.burns(m.DARK) == 0.0, "taken up it helps nobody, and twice wrong he is told the sign", str(m.pm.said.slice(-1)))


static func _next_to(m: PlaceMoment, i: int) -> float:
	var d := INF
	for o in 7:
		if o != i:
			d = minf(d, m._off(o, m.clear_of_others(i)))
	return d


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(10)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var led := true
	for i in 7:                                  # each of them, as one who does not know would do it; from outside, not along one
		await p.walk_keys(m.hub, 0.5, 15.0)
		var ok: bool = await _stand(t, p, m, i)
		led = led and ok and (i == m.who() or m.burns(i) == 0.0)
		if i == m.who():
			var other: float = m.burns((i + 1) % 7)
			var sign_: String = String(m.tale_row().get("sign", m.doc["sign"]))
			led = led and m.pm.said.has(m.word("found", {"what": m.what(i)})) and {"takes": other > 1.0 and m.burns(i) == 0.0, "gives": other < 0.9 and m.burns(i) > 1.0, "his": other == 0.9}[sign_]
	t._gate("SS3", led, "each of the seven can be told by standing on it, and one does otherwise", "the %dth, %s" % [m.who() + 1, m.what(m.who())])
	if m.his():
		await p.walk_keys(m.hub + Vector3(0.0, 0.0, 2.0), 0.3, 10.0)
		await p.frames(20)
		t._gate("SS4", m.flat(m.paths[m.who()][m.SEGS], m.me()) < 0.4, "the seventh ends at him, wherever he stands")
	await p.walk_keys(m.hub, 0.5, 15.0)
	await _stand(t, p, m, m.who())
	await t.do(p, m, "lay")
	await p.press_card("one")


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.to_hour(p, 22.0)
	await p.frames(20)
	return m.flat(m.paths[m.who()][m.SEGS], m.end_at(m.DARK)) < 1.2 and m.burns(m.DARK) > 1.0 and m._awake


## What the picture tool shows of it (moment_shots.gd, views=1).
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.close_all()
	var o: Vector3 = m._way(m._out)
	await t.view(m, "threads", m.hub - o * 0.5 + Vector3(0.0, 1.75, 0.0), m.hub + o * 4.5, 90.0)
	await t.view(m, "above", m.hub - o * 4.0 + Vector3(0.0, 6.5, 0.0), m.hub + o * 4.5, 75.0)
	for q: int in [(m.who() + 2) % 7, m.who()]:
		await _stand(t, p, m, q)
		await t.view(m, "stood%d" % int(q == m.who()), m.hub - o * 3.0 + Vector3(0.0, 4.0, 0.0), m.hub + o * 4.5, 80.0)
	for e: String in ["one", "other"]:
		m.state().clear()
		m.state()[PlaceMoments.TALE] = m.told
		m.end(e)
		m.pm.pl.card = {}
		await p.frames(20)
		await t.view(m, "after_" + e, m.hub - o * 3.0 + Vector3(0.0, 4.0, 0.0), m.hub + o * 4.5, 80.0)
		await t.view(m, "small_" + e, m.end_at(m.DARK) + (m.hub - m.end_at(m.DARK)).normalized() * 3.4 + o * 1.2 + Vector3(0.0, 1.7, 0.0), m.end_at(m.DARK) + Vector3(0.0, 0.6, 0.0))
