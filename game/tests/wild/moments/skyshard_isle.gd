extends RefCounted
## Down the chimney. Straight at it, the wind has it, and he is told by how much; with his back to it, it is far off. Allowed for by as much to
## the other side it goes in.
const END := "one"
const HOUR := 10.0


static func way(m: PlaceMoment) -> Array[Vector3]:      # from stone to stone
	var out: Array[Vector3] = []
	for h: Dictionary in m.pm.pl.bodies.hooks_of(m.id, "way"):
		out.append(h["pos"])
	return out


static func _throw(t: Variant, p: Variant, m: PlaceMoment, look: Vector3) -> Vector3:
	p.look_at(m.me() + look * 6.0)
	await p.frames(4)
	await p.key("E")
	await t.until(p, func() -> bool: return m._flies < 0.0, 6.0)
	return m._to


static func _up(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if not m.on_top(m.me()):
		await t.to_spot(p, m, "throw", 60.0)


## Where he looks so that it comes down on the mark, and the point on the turf from where it is just far enough.
static func _aim(m: PlaceMoment) -> Dictionary:
	var to: Vector3 = m.mark_ - m.drift()
	var c: Vector3 = m._mid()
	var d := Vector3(to.x - c.x, 0.0, to.z - c.z).normalized()
	var q := to - d * m.rule("throw_m")
	q.y = m._top
	return {"to": to, "from": q}


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.close_all()
	var wind0: Dictionary = m.pm.wind_said
	await _up(t, p, m)
	await p.frames(20)
	var at_ := Vector3(m.mark_.x - m.me().x, 0.0, m.mark_.z - m.me().z).normalized()
	m.pm.wind_said = {"to": Vector2(-at_.z, at_.x), "mps": 6.0, "wet": false, "from_deg": 0}      # across, to his right
	await _throw(t, p, m, at_)
	var side: float = absf((m._to - m.mark_).dot(Vector3(-at_.z, 0.0, at_.x)))
	t._gate("SI1", m.num("hit") == 0 and m.num("missed") == 1 and side > 2.5 and String(m.pm.said[-1]).contains(m.word("to_right", {"n": "three paces"})), "straight at it, the wind has it, and he is told to which side", str(m.pm.said.slice(-1)))
	await _throw(t, p, m, -at_)
	t._gate("SI2", m.num("hit") == 0 and m.num("missed") == 2 and m.pm.said.has(m.word("more")) and String(m.pm.said[-2]).contains(m.word("behind")), "with his back to it he is told so, and he is told more", str(m.pm.said.slice(-2)))
	m.pm.wind_said = {"to": Vector2.ZERO, "mps": 0.0, "wet": false, "from_deg": 0}
	var calm: float = m.flat(m.lands(m.me(), m.looks()), m.me())
	t._gate("SI3", absf(calm - m.rule("throw_m")) < 0.01 and m.drift().length() < 0.01, "without wind it goes just as far as he throws", "%.1f m" % calm)
	m.pm.wind_said = wind0
	var reach := true                                            # whatever wind there is, there is a place on the turf from where it goes in
	for q in 16:
		m.pm.wind_said = {"to": Vector2.from_angle(TAU * float(q) / 16.0), "mps": 12.0, "wet": false, "from_deg": 0}
		reach = reach and m.flat(_aim(m)["from"], m._mid()) < 3.0 + m.rule("hit_m")
	m.pm.wind_said = wind0
	t._gate("SI4", reach, "in every wind it can be done from the turf")


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(10)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _up(t, p, m)
	for tries in 12:
		if m.num("hit") == 1:
			break
		var a := _aim(m)
		await p.walk_keys(a["from"], 0.3, 6.0)
		if not m.on_top(m.me()):
			await t.to_spot(p, m, "throw", 60.0)
		var to: Vector3 = a["to"]
		await _throw(t, p, m, Vector3(to.x - m.me().x, 0.0, to.z - m.me().z).normalized())
		print("    %s %s" % ["in" if m.num("hit") == 1 else "out", m.pm.said.slice(-1)])
	t._gate("SI5", m.num("hit") == 1, "allowed for the wind it goes in", "%d missed" % m.num("missed"))
	await t.until(p, func() -> bool: return "one" in p.card_ids(), 6.0)
	await p.close_all()
	await t.do(p, m, "answer")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("mark") and not m.has_thing("pole") and (m.has_thing("line") or m.has_thing("tree") or m.has_thing("fire"))
