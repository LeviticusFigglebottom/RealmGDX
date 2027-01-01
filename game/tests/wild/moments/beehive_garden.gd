extends RefCounted
## Tell the bees: he runs among them and begins again; then from stand to stand at a walk, the truth at each, and the silent one last.
const END := "told"
const WAY := [[0.0, 13.0], [0.0, 6.2]]     # the gate
const HOUR := 10.0


## Up or down the middle walk to the height of a stand, then to it.
static func _to(t: Variant, p: Variant, m: PlaceMoment, i: int) -> bool:
	var l := PoiBody.turn(Vector2(m.stands[i].x, m.stands[i].z) - m.mid, -m.yaw)
	var me := PoiBody.turn(Vector2(m.me().x, m.me().z) - m.mid, -m.yaw)
	await p.walk_keys(m.at(0.0, me.y), 0.5, 6.0)
	await p.walk_keys(m.at(0.0, l.y), 0.5, 12.0)
	await p.walk_keys(m.stands[i], 1.2, 6.0)       # (from two metres off `to_spot` would go round by the gate again, and into the beds)
	return await t.to_spot(p, m, "h%d" % i)


static func _tell(t: Variant, p: Variant, m: PlaceMoment, i: int, row := "true") -> void:
	if not await _to(t, p, m, i):
		return
	await p.key("E")
	await p.frames(6)
	if row in p.card_ids():
		await p.press_card(row)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "ask")
	await p.frames(6)
	await p.close_all()
	var i: int = 0 if m.silent() != 0 else 1
	await _tell(t, p, m, i, "kind")
	var told: bool = m.told_count() == 1 and m.num("said") == m.KIND
	await _to(t, p, m, m.silent())
	await p.key("E")
	await p.frames(6)
	var early: bool = m.told_count() == 1 and m.ended() == 0
	await p.walk_keys(m.at(0.0, 5.0), 1.0, 12.0)
	await p.walk_keys(m.at(0.0, -5.0), 0.5, 6.0, true)
	await p.frames(6)
	t._gate("BG1", told and early and m.told_count() == 0 and m.num("said") == 0 and m.num("ribbons") == 1, "the silent one waits for the others; he runs, and has to begin again", "%s" % [m.pm.said.slice(-2)])


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var n := 0
	for i in m.STANDS:
		if i != m.silent() and n < 2:
			await _tell(t, p, m, i)
			n += 1


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for i in m.STANDS:
		if i != m.silent() and not m.num("told") & (1 << i):
			await _tell(t, p, m, i)
	t._gate("BG2", m.told_count() == 4 and m.num("said") == m.TRUE and m.ended() == 0, "four have been told, and one is silent")
	await _to(t, p, m, m.silent())
	await p.key("E")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("ribbon0") and m.has_thing("skep") and m.has_thing("bees")
