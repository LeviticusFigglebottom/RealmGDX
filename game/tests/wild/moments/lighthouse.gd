extends RefCounted
## The night the lamp fails: a can spilt by running, a can carried up; the lamp goes out after nine; a turn too soon slips; at the third turn a
## ship stands there, and a load sends her out again; then the crank and the shutter by turns until she comes round.
const END := "saved"
const HOUR := 14.0
const FIRST := "oil"


## The body's own way in, from the yard to the gallery.
static func _way(m: PlaceMoment) -> Array:
	var out: Array = []
	for h: Dictionary in m.pm.pl.bodies.hooks_of(m.id, "way"):
		out.append(h["pos"])
	out.append(m.hook("inside")["pos"])
	return out


static func _up(p: Variant, m: PlaceMoment, fast := false) -> void:
	for q: Vector3 in _way(m):
		await p.walk_keys(q, 0.45, 15.0, fast)


static func _down(p: Variant, m: PlaceMoment) -> void:
	await _round(p, m, m.hook("inside")["pos"])
	var w := _way(m)
	w.reverse()
	for q: Vector3 in w:
		await p.walk_keys(q, 0.45, 15.0)


static func _high(m: PlaceMoment) -> bool:
	return m.me().y > m.lamp_mid().y - 1.5


## Along the gallery, round the lamp and not through it, the shorter way.
static func _round(p: Variant, m: PlaceMoment, to: Vector3) -> void:
	var c: Vector3 = m.lamp_mid()
	var a := atan2(m.me().z - c.z, m.me().x - c.x)
	var by := angle_difference(a, atan2(to.z - c.z, to.x - c.x))
	var n := int(absf(by) / 0.4) + 1
	for i in range(1, n + 1):
		var b := a + by * float(i) / float(n)
		await p.walk_keys(c + Vector3(cos(b), 0.0, sin(b)) * m.DECK_R, 0.35, 5.0)


static func _bring(t: Variant, p: Variant, m: PlaceMoment, fast := false) -> void:
	await t.do(p, m, "oil")
	await p.close_all()
	await _up(p, m, fast)


static func _crank(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _round(p, m, m.crank_at())
	await t.until(p, func() -> bool: return m.turns == 0 or m.due(), 4.0)
	await t.do(p, m, "crank")


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "oil")
	await p.close_all()
	var had: bool = m.carries
	for q: Vector3 in _way(m).slice(0, 1):
		await p.walk_keys(q, 0.45, 10.0, true)
	for i in 3:                            # to and fro in the yard, at a run
		await p.walk_keys(m.can_at(), 1.0, 8.0, true)
		await p.walk_keys(_way(m)[0], 1.0, 8.0, true)
	t._gate("LH1", had and not m.carries and m.num("oil") == 0, "run, and the oil is on the ground; there is more", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _bring(t, p, m)
	await _round(p, m, m.crank_at())
	await t.do(p, m, "pour")
	await p.close_all()
	var by_day: bool = m.num("oil") == 1 and m.num("dark") == 0
	await t.to_hour(p, 21.5)
	await t.until(p, func() -> bool: return m.num("dark") == 1, 4.0)
	await p.frames(150)                    # the body grows again without its fire
	await _crank(t, p, m)
	await p.key("E")                       # at once again: too soon
	var slipped: bool = m.turns == 1 and m.glim < 0.3
	await _crank(t, p, m)
	await _crank(t, p, m)
	t._gate("LH2", by_day and m.num("dark") == 1 and slipped and m.turns == 3 and m.ship >= 0.0, "the lamp fails after nine; a turn too soon slips; at the third good one a ship stands there",
		"turns %d, light %.2f, ship %.2f, %s" % [m.turns, m.glim, m.ship, m.pm.said.slice(-2)])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	t._gate("LH3", m.num("dark") == 1 and m.ship < 0.0 and m.turns == 0 and m.ended() == 0, "after the load she is out there again, and it begins from the first turn")
	if not _high(m):
		await _up(p, m)
	for i in 3:
		await _crank(t, p, m)
	var name := ""
	var does: Dictionary = m.tale_row().get("beam", m.doc["beam"])
	for k: String in does:
		if does[k] == "saved":
			name = k
	var far: float = m.flat(m.ship_pos(), m.lamp_mid())
	var lit := ""
	for i in 8:
		if m.over_at >= 0.0 or m.ended() != 0:
			break
		await _round(p, m, m.swing_at())
		await t.to_spot(p, m, "swing")
		p.look_at(m.target(name))
		await p.frames(3)
		await p.key("E")
		await p.frames(3)
		if m.lit_thing() != "":
			lit = m.lit_thing()
		if name == "bow":                  # she moves: the light has to go with her
			await p.frames(200)
		else:
			await _crank(t, p, m)
			await _crank(t, p, m)
	t._gate("LH4", lit == name and far > 200.0 and m.how_it_goes() == "saved", "the light lies where he looks, she sees it and comes round", "on '%s', she was %.0f m off, water under her: %s" % [lit, far, m._wet])
	await t.until(p, func() -> bool: return m.ended() != 0, 8.0)


static func after(_t: Variant, p: Variant, m: PlaceMoment) -> bool:
	if _high(m):
		await _down(p, m)
	if not m._wet:                         # no sea here: she and what the reef would keep of her are drawn once all the same
		m._wet = true
		m._ship("ship_whole", m.over(0.0, 0.0, -40.0), 0.0)
		m.thing("wreck_whole", m.over(0.0, 0.0, -40.0), 0.0, Vector2(2.8, 7.0), 5.0, m._draw_wreck)
		m.gone("ship_whole")
		m.gone("wreck_whole")
		m._wet = false
	return m.has_thing("board") and not m.has_thing("ship") and m.num("dark") == 0
