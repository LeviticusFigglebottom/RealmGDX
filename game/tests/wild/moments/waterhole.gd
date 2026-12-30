extends RefCounted
## The truce: with the wind at his back they lift their heads, and that was the evening; the next, from the lee, the last one drinks and goes.
const END := "kept"
const HOUR := 18.5
const WAY := [[0.0, 11.5]]


static func _bed(m: PlaceMoment, smelt: bool) -> int:
	for i: int in [2, 0, 1]:
		if m.smelt_at(i) == smelt:
			return i
	return -1


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	m.pm.said.clear()                            # nothing told at another place counts
	var was: Dictionary = m.pm.wind_said
	if _bed(m, true) < 0:                        # today no place is wrong: a wind from the hide to the water
		var v: Vector3 = m.drink() - m.bed(1)
		m.pm.wind_said = {"to": Vector2(v.x, v.z).normalized(), "mps": 4.0, "wet": false, "from_deg": 0}
	await t.do(p, m, "wind")
	var told: String = m.pm.said[-1] if not m.pm.said.is_empty() else ""
	var i := _bed(m, true)
	t._gate("WH1", told.begins_with(m.word("blows").get_slice("{", 0)) and i >= 0 and _bed(m, false) >= 0, "the thread tells the wind; there is a wrong place to lie and a right one", told)
	await t.do(p, m, "lie%d" % i)
	var lay: bool = m.mode == m.LIES
	await t.until(p, func() -> bool: return m.mode == m.FLED, 14.0)
	t._gate("WH2", lay and m.pm.said.has(m.word("lifted")) and not m.pm.said.has(m.word("last")) and m.num("spoilt", -1) == m.day(), "with the wind at his back they lift their heads, and the last one never comes", "bed %d" % i)
	await t.until(p, func() -> bool: return m.mode == m.QUIET, 6.0)
	m.pm.wind_said = was
	await t.do(p, m, "lie%d" % maxi(_bed(m, false), 0))
	await p.frames(20)
	t._gate("WH3", m.mode == m.QUIET and m.pm.said.has(m.word("spoilt")), "nor does anybody come that evening again")


static func half(_t: Variant, _p: Variant, _m: PlaceMoment) -> void:
	pass                                         # what is kept is that this evening is spoilt


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 18.5)
	var there := false
	for tries in 2:
		await t.do(p, m, "lie%d" % _bed(m, false))
		there = await t.until(p, func() -> bool: return m.mode == m.THERE, 24.0)
		if there:
			break
		await t.to_hour(p, 18.4)
	t._gate("WH4", there and m.spots().size() == 1 and m.ended() == 0, "from the lee he sees the last one come, and may break the truce or not")
	await t.until(p, func() -> bool: return m.ended() != 0, 14.0)


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	var there: bool = m.has_thing("prints") and m.num("bed", -1) >= 0
	if t.has_method("step"):                     # on the stage the other end too: he breaks cover
		m.put("end", 0)
		m.again()
		await t.to_hour(p, 18.5)
		await t.do(p, m, "lie%d" % _bed(m, false))
		await t.until(p, func() -> bool: return m.mode == m.THERE, 24.0)
		await p.key("E")
		t._gate("WH5", String(m.end_row().get("id", "")) == "broke" and m.has_thing("spoor") and not m.has_thing("prints"), "the truce broken is another end, and another bank")
		await p.close_all()
		m.put("end", 1)
	return there
