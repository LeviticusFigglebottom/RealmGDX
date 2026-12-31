extends RefCounted
## Down the chimney. Straight at it, the wind has it, and he is told by how much; with his back to it he is told that. Allowed for by as much
## to the other side it goes in, in every wind.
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


## The way he has to look: as far to the other side of the mark as the wind will take it.
static func _aim(m: PlaceMoment, p: Vector3) -> Vector3:
	var d := Vector3(m.mark_.x - p.x, 0.0, m.mark_.z - p.z)
	var f := d.normalized()
	var w: Vector3 = m.drift()
	return (d - (w - f * w.dot(f))).normalized()


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var first: Vector3 = m.spots()[0]["at"]
	t._gate("SI0", m.flat(first, m.spot()) >= 3.5, "the place's own card can be opened: the first thing to do lies aside from its spot", "%.1f m" % m.flat(first, m.spot()))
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
	t._gate("SI3", absf(calm - m.flat(m.mark_, m.me())) < 0.01 and m.drift().length() < 0.01, "without wind it goes just as far as he throws", "%.1f m" % calm)
	m.pm.wind_said = wind0
	var reach := true                                            # in every wind, from the head of the stair and from the edge
	for q in 32:
		m.pm.wind_said = {"to": Vector2.from_angle(TAU * float(q) / 16.0), "mps": 12.0, "wet": false, "from_deg": 0}
		var from: Vector3 = m._rim if q < 16 else m._beside(0.0)
		var f := _aim(m, from)
		reach = reach and m.flat(m.lands(from, Vector2(f.x, f.z)), m.mark_) < m.rule("hit_m")
	m.pm.wind_said = wind0
	t._gate("SI4", reach, "in every wind it can be done from the turf")


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(10)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _up(t, p, m)
	await p.walk_keys(m._beside(0.0), 0.5, 10.0)
	if not m.on_top(m.me()):
		await t.to_spot(p, m, "throw", 60.0)
	for tries in 6:
		if m.num("hit") == 1:
			break
		await _throw(t, p, m, _aim(m, m.me()))
		print("    %s %s" % ["in" if m.num("hit") == 1 else "out", m.pm.said.slice(-1)])
	t._gate("SI5", m.num("hit") == 1, "allowed for the wind it goes in", "%d missed" % m.num("missed"))
	await t.until(p, func() -> bool: return "one" in p.card_ids(), 6.0)
	await p.close_all()
	await t.do(p, m, "answer")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("mark") and not m.has_thing("pole") and (m.has_thing("line") or m.has_thing("tree") or m.has_thing("fire"))


## What it looks like while it goes on (tools/moment_shots.gd, play=1).
static func pictures(t: Variant, p: Variant, m: PlaceMoment, name: String) -> void:
	m.put("met", 1)
	await _up(t, p, m)
	await p.walk_keys(m._beside(0.0), 0.3, 10.0)
	p.look_at(m.mark_)
	await p.frames(10)
	var d := Vector3(m.looks().x, 0.0, m.looks().y)
	await t.snap(m, name + "_edge", m.me() - d * 1.6 + Vector3(0.0, 2.2, 0.0), m.mark_ + Vector3(0.0, 2.0, 0.0))
	await t.snap(m, name + "_top", m.me() + d * 2.5 + Vector3(0.0, 2.6, 0.0), m.me() - d * 1.5 + Vector3(0.0, 0.8, 0.0), 75.0)
	await t.snap(m, name + "_mark", m.mark_ + Vector3(2.5, 2.0, 5.0).rotated(Vector3.UP, m.yaw), m.mark_ + Vector3(0.0, 0.8, 0.0))


## Where what stays is to be seen (tools/moment_shots.gd, ends=).
static func lasting(m: PlaceMoment) -> Vector3:
	return m.mark_
