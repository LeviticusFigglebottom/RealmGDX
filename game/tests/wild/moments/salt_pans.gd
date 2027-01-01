extends RefCounted
## One star too many. A wind goes over the pans and there is nothing to count; in a pan with as many as above he only gets his sleeve wet; in the
## one with one more he has it (at once, or after it has gone on twice, or in his hand). The wind here is the test's own (pm.wind_said): first
## seven metres a second, then half a one; and the sky, where it is not clear, is waited for by the day.
const END := "white"
const HOUR := 23.0


static func _wind(m: PlaceMoment, mps: float) -> void:
	m.pm.wind_said = {"to": Vector2(0.0, 1.0), "mps": mps, "wet": false, "from_deg": 0}


static func _clear(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for d in 12:
		if m.clear_sky() and m.is_night():
			break
		await t.to_hour(p, [22.0, 23.0, 1.0, 3.0][d % 4])
	if not m.clear_sky():
		print("    no clear night in twelve looks: the sky is %s" % m.sky()["state"])


static func _pan(m: PlaceMoment, odd: bool) -> int:
	return m.star_pan() if odd else (m.star_pan() + 1) % m._pans.size()


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _clear(t, p, m)
	_wind(m, 7.0)
	await p.frames(20)
	var i := _pan(m, true)
	await t.do(p, m, "look%d" % i)
	var blurred: bool = m.pm.said.has(m.word("wind")) and m.num("seen") == 0
	_wind(m, 0.5)
	await p.frames(20)
	var j := _pan(m, false)
	await t.do(p, m, "look%d" % j)
	await t.do(p, m, "reach%d" % j)
	t._gate("SP1", blurred and i != j and m.pm.said.has(m.word("picture")) and m.num("hops") + m.num("held") == 0, "in the wind there is nothing to count; a star that is above as well is only its picture", "%d pans; %s" % [m._pans.size(), m.pm.said.slice(-2)])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _clear(t, p, m)
	_wind(m, 0.5)
	await p.frames(20)
	for n in 4:
		if m.ended() != 0 or m.num("held") == 1:
			break
		var i := _pan(m, true)
		await t.do(p, m, "look%d" % i)
		await t.do(p, m, "reach%d" % i)
		await p.frames(6)
	t._gate("SP2", m.num("hops") == int(m.rule("hops")) and m.num("held") == int(m.rule("holds")), "it goes on as often as it likes, or lies in his hand", "hops %d, held %d" % [m.num("hops"), m.num("held")])
	if m.num("held") == 1:
		await t.do(p, m, "look%d" % _pan(m, true))
		await p.press_card("keep")


static func after(_t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await p.frames(10)
	return m.has_thing("sheet%d" % m.star_pan()) and String(m.pm.carried.get("what", "")) == m.GLOW
