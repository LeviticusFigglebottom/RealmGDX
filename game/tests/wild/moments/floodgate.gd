extends RefCounted
## The wheel: up it goes and the basin empties; too late he reaches into water; in time he has the wedge, and drives it in where the word on the
## floor asks for it (each tale at another place of the wheel).
const END := "kept"
const FIRST := "look"


static func _up(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for i in 4:
		if m.num("dial") == 3:
			return
		await t.do(p, m, "turn")
		await p.frames(20)


static func _down(p: Variant, m: PlaceMoment) -> void:     # off the wing by its front steps, and to the basin
	await p.walk_keys(m.over(m._side + 0.4, 0.0, 6.4), 0.5, 12.0)


static func _on(p: Variant, m: PlaceMoment) -> void:
	await p.walk_keys(m.over(m._side + 0.4, 0.0, 6.4), 0.4, 12.0)
	await p.walk_keys(m.over(m._side, 1.0, 1.6), 0.6, 12.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await _on(p, m)
	await _up(t, p, m)
	var up: bool = m.num("dial") == 3
	await _down(p, m)
	await t.until(p, func() -> bool: return m.up_for > m.rule("falls_s"), 5.0)      # it takes a moment to run out
	await t.to_spot(p, m, "reach")
	await t.until(p, func() -> bool: return m.rising(), 30.0)
	var late: bool = m.rising()
	await p.key("E")
	await p.frames(6)
	t._gate("FL1", up and late and m.num("shelf") == 0 and m.pm.said.has(m.word("wet")), "who reaches in when the water comes back has a wet arm and no wedge", str(m.pm.said.slice(-2)))
	await t.until(p, func() -> bool: return m.num("dial") == 2, 12.0)
	t._gate("FL2", up and m.num("dial") == 2, "the wheel does not stay up by itself")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _on(p, m)
	await _up(t, p, m)
	await _down(p, m)
	await t.until(p, func() -> bool: return m.up_for > m.rule("falls_s"), 5.0)      # it takes a moment to run out
	await t.to_spot(p, m, "reach")
	await t.until(p, func() -> bool: return m.bare(), 8.0)
	await p.key("E")
	await p.frames(6)
	await p.close_all()
	await t.until(p, func() -> bool: return m.num("dial") == 2, 40.0)
	t._gate("FL3", m.num("shelf") == 1, "on the bare floor he finds the wedge")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _on(p, m)
	for i in 4:
		if m.num("dial") == int(m.rule("right_at")):
			break
		await t.do(p, m, "turn")
		await p.frames(20)
	await t.do(p, m, "wedge")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.num("dial") == int(m.rule("right_at")) and not m.has_thing("shelf") and m.has_thing("run") == (m.num("dial") > 0)
