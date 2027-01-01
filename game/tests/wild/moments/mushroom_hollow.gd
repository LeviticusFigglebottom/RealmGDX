extends RefCounted
## A town as high as his boot. Straight over the houses he breaks four of them and is sent out; through the gate in the one wall, along the
## street and through the gate in the other he comes to the square and breaks none.
const END := "one"
const HOUR := 11.0


## Round the outside, or along the street, from one angle to another, the shorter way.
static func _round(p: Variant, m: PlaceMoment, from: float, to: float, r: float) -> void:
	var by := angle_difference(from, to)
	var n := maxi(1, ceili(absf(by) / 0.4))
	for q in range(1, n + 1):
		await p.walk_keys(m.foot(m.pt(from + by * float(q) / float(n), r)), 0.3, 8.0)


static func _angle(m: PlaceMoment) -> float:
	return atan2(m.me().x - m.mid_.x, m.me().z - m.mid_.z)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.close_all()
	await t.do(p, m, "take")
	var took: bool = m.carries
	for a: float in [0.0, 0.5, 1.0]:             # in over the houses, and out, and in: a wall is a wall
		if not m.carries:
			break
		await p.walk_keys(m.foot(m.pt(m.home_way() + a, 3.5)), 0.3, 6.0)
		await p.walk_keys(m.foot(m.pt(m.home_way() + a + 0.3, m.rule("outer_m") + 0.7)), 0.3, 6.0)
	t._gate("MH1", took and not m.carries and m.num("stopped") == 1 and m.broken() >= 4 and m.ended() == 0, "over the houses he breaks four, and is sent out", "%d broken; %s" % [m.broken(), m.pm.said.slice(-1)])
	var lay: int = m.flat_now.size()
	await p.walk_keys(m.foot(m.pt(_angle(m), m.rule("outer_m") + 2.2)), 0.4, 6.0)
	await p.frames(10)
	t._gate("MH2", lay >= 4 and m.flat_now.is_empty(), "when he is out they mend it", "%d lay flat" % lay)


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(10)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 4:
		if not m.carries:
			await _round(p, m, _angle(m), m.home_way(), m.rule("outer_m") + 1.6)
			await t.do(p, m, "take")
		var was: int = m.broken()
		await _round(p, m, m.home_way(), m.gate(m.OUT), m.rule("outer_m") + 1.6)
		await p.walk_keys(m.foot(m.pt(m.gate(m.OUT), m.street_m())), 0.25, 8.0)
		await _round(p, m, m.gate(m.OUT), m.gate(m.IN), m.street_m())
		await p.walk_keys(m.mid_, 0.5, 8.0)
		if m.carries and m.trip == 0:
			t._gate("MH3", m.broken() == was, "through both gates and along the street he breaks nothing", "at try %d; gates at %.1f and %.1f, she stands at %.1f" % [tries + 1, m.gate(m.OUT), m.gate(m.IN), m.home_way()])
			break
		print("    broke %d on try %d" % [m.trip, tries + 1])
		await p.walk_keys(m.foot(m.pt(m.gate(m.IN), m.street_m())), 0.4, 6.0)
		await _round(p, m, m.gate(m.IN), m.gate(m.OUT), m.street_m())
		await p.walk_keys(m.foot(m.pt(m.gate(m.OUT), m.rule("outer_m") + 1.6)), 0.4, 6.0)
	await t.do(p, m, "set")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	var lane := true
	if int(m.end_row().get("lane", 0)) != 0:
		lane = not m.stands(m.OUT, roundi(fposmod(m.home_way(), TAU) / TAU * float(m.houses(m.OUT))) % m.houses(m.OUT))
	return lane and m.has_thing("middle") and m.lies("wall0").size() == m.houses(m.OUT)
