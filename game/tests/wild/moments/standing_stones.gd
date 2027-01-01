extends RefCounted
## Counted three times there is one too many. Looked at it stands; not looked at it comes; led backwards over the hole it is home.
const END := "home"
const END_2 := "loose"
const PICK_2 := {"home": "loose"}
const HOUR := 10.0


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for i in 3:
		await t.do(p, m, "count")
	var from: Vector3 = m.at_
	p.look_at(m.at_)
	await p.frames(150)
	var stood: bool = m.seen and m.flat(from, m.at_) < 0.05
	p.look_at(m.me() * 2.0 - m.at_)
	await t.until(p, func() -> bool: return m.num("leant") > 0, 40.0)
	t._gate("ST1", stood and m.num("counts") == 3 and m.flat(from, m.at_) > 4.0, "looked at it stands, not looked at it comes", "%.1f m" % m.flat(from, m.at_))
	t._gate("ST2", m.num("leant") == 1 and m.flat(m.me(), m.at_) > 1.0 and m.ended() == 0, "whoever keeps his back to it is leant on, and no more", str(m.pm.said.slice(-1)))


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(10)


## Inside the way in, his back to the hole: it comes and stands over it.
static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 4:
		await p.walk_keys(m.at(0.0, m.rule("socket_z") + 5.0), 1.0, 20.0)      # out before the way in, and in again, so that it comes after him through it
		var inside: Vector3 = m.at(0.0, m.rule("socket_z") - m.rule("keep_m"))
		p.look_at(m.me() * 2.0 - m.at_)
		await t.until(p, func() -> bool: return m.flat(m.me(), m.at_) < 9.0, 15.0)
		await p.walk_keys(inside, 0.35, 15.0)
		p.look_at(inside + (inside - m.socket()) * 4.0)
		await t.until(p, func() -> bool: return m.at_home(), 25.0)
		p.look_at(m.at_)
		await p.frames(20)
		if m.at_home():
			break
	t._gate("ST3", m.at_home() and m.seen, "led backwards it stands over the hole", "%.2f m from it" % m.flat(m.at_, m.socket()))
	await t.do(p, m, "hold")
	var asked: bool = m.pm._asking == m
	await p.close_all()                              # Esc: he has not made up his mind
	await p.frames(6)
	t._gate("ST4", asked and m.pm._asking == null and m.ended() == 0, "the card put away with Esc, it waits for nobody and goes on")
	await t.do(p, m, "hold")
	await p.press_card("home")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("walker") and not m.has_thing("hole")
