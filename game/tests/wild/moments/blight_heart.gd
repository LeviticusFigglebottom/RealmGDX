extends RefCounted
## The ring of salt: too wide a round and the sack is empty, a ring round nothing is no ring; by the shortest round that the walkthrough reckons
## from where the three things stand they are all in it, and a round of the near one alone is the second end.
const END := "all"
const END_2 := "kept"
const FIRST := "take"
const HOUR := 15.0


static func _take(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.do(p, m, "take")
	if "go" in p.card_ids():
		await p.press_card("go")
	return m.mode == m.WALKS


## Along `way`, as far as the sack and the ring let him.
static func _walk(p: Variant, m: PlaceMoment, way: PackedVector2Array) -> void:
	for q in way:
		for tries in 3:
			if m.mode != m.WALKS:
				return
			await p.walk_keys(m.here(q), 0.35, 12.0)
			if PlaceMoment.flat(m.me(), m.here(q)) < 0.8:
				break


static func _round(mid: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 17:
		out.append(mid + Vector2.from_angle(-PI * 0.5 + TAU * float(i) / 12.0) * r)
	return out


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var sack: float = m.rule("sack_m")
	var near: float = m.long(m.round_of([0], 1.2))
	var two: float = m.long(m.round_of([0, 1], 1.2))
	var all: float = m.long(m.round_of([0, 1, 2], 1.2))
	t._gate("BH1", near < sack * 0.45 and near > m.rule("least_m") and two > near * 1.3 and all > sack * 0.8 and all < sack * 0.93, "the near one is easy, all three want nearly the whole sack", "%.1f, %.1f, %.1f of %.0f m" % [near, two, all, sack])
	var off: float = m.long(m.shortest(m.sack_at(), [Vector2(-2.2, 3.0), Vector2(5.0, -1.2), Vector2(-3.6, -12.0)], 1.2))
	t._gate("BH1p", off > sack, "planted: with the third thing twice as far off the reckoning says that no sack is enough", "%.1f m" % off)
	var on: bool = await _take(t, p, m)
	await _walk(p, m, PackedVector2Array([Vector2(7.6, 6.4), Vector2(7.6, -7.4), Vector2(-7.4, -7.4), Vector2(-7.4, 4.0), Vector2(-7.4, 7.4)]))
	t._gate("BH2", on and m.num("lost") == 1 and m.pm.said.has(m.word("half")) and m.pm.said.has(m.word("low")) and m.pm.said[-1] == m.word("empty"), "too wide a round, and the sack is empty before it meets", str(m.pm.said.slice(-1)))
	on = await _take(t, p, m)
	await _walk(p, m, _round(m.sack_at() + Vector2(-1.0, 1.9), 1.8))
	t._gate("BH3", on and m.num("lost") == 2 and m.pm.said.has(m.word("nothing")) and m.pm.said[-1] == m.word("more") and m.has_thing("wands"), "a ring round nothing saves nothing; after the second time wands show a way", str(m.pm.said.slice(-2)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var on: bool = await _take(t, p, m)
	await _walk(p, m, m.round_of([0, 1, 2], 1.2).slice(1, 6))
	t._gate("BH4", on and m.mode == m.WALKS and m.pts.size() > 5, "a line half walked is not kept; a load puts the sack back", "%d pinches" % m.pts.size())


static func _ring(t: Variant, p: Variant, m: PlaceMoment, which: Array) -> void:
	for tries in 3:
		if m.num("won") != 0:
			break
		await _take(t, p, m)
		var way: PackedVector2Array = m.round_of(which, 1.2)
		way.append(m.pts[0] if not m.pts.is_empty() else way[0])      # back to where he took it up
		await _walk(p, m, way.slice(1))
	t._gate("BH5", m.num("won") == 1 and m.inside(m.ring()).size() == which.size(), "the ring meets itself, and is kept as he walked it", "%s in it, %d corners, %.1f m left" % [m.inside(m.ring()), m.num("n"), m.left])
	await t.until(p, func() -> bool: return m.ended() != 0, 8.0)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _ring(t, p, m, [0, 1, 2])


static func right_2(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _ring(t, p, m, [0])


static func _stays(m: PlaceMoment) -> bool:
	return m.has_thing("line") and m.has_thing("green") and m.has_thing("black") and not m.folks.has_person("warden") and m.spots().is_empty()


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return _stays(m) and m.inside(m.ring()).size() == 3


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return _stays(m) and m.inside(m.ring()).size() < 3


## For the picture tool.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var from: Vector3 = m.here(Vector2(4.5, 11.5)) + Vector3(0.0, 4.6, 0.0)
	var to: Vector3 = m.here(Vector2(0.0, -1.0)) + Vector3(0.0, 0.3, 0.0)
	await t.view(m, "before", from, to)
	await t.view(m, "eye", m.here(Vector2(0.2, 8.6)) + Vector3(0.0, 1.7, 0.0), m.here(Vector2(0.0, 1.0)) + Vector3(0.0, 0.7, 0.0))
	for i in 3:
		var at: Vector3 = m.here(m._v(m.things()[i]["at"]))
		await t.view(m, "thing%d" % i, at + Vector3(1.0, 1.7, 2.6).rotated(Vector3.UP, m.yaw), at + Vector3(0.0, 0.9, 0.0))
	m.put("lost", 2)
	m.again()
	await _take(t, p, m)
	await _walk(p, m, m.round_of([0, 1, 2], 1.2).slice(1, 9))
	await t.view(m, "walks", m.me() + Vector3(2.5, 2.6, 3.5).rotated(Vector3.UP, m.yaw), m.here(Vector2(1.5, 2.0)))
	for e: String in ["all", "kept"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 15.0)
		m.end(e)
		await t.view(m, "after_" + e, from, to)
