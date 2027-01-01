extends RefCounted
## The eleventh. Struck from the wrong side it breaks; struck from where it flashes a good one comes, three times; then he looks through it.
const END := "keep"
const HOUR := 10.0


static func _side(p: Variant, m: PlaceMoment, a: float) -> void:
	var to: Vector3 = m.block() + Vector3(sin(a), 0.0, cos(a)) * 1.35
	var me: Vector3 = m.me()
	var from: float = StandIns.yaw_to(m.block(), me)
	if m.flat(me, m.block()) > 3.5:                            # up to it first, and then round it, not through it
		await p.walk_keys(m.block() + (me - m.block()).normalized() * 1.9, 0.3, 30.0)
	var turn := angle_difference(from, a)
	for q in range(1, 5):
		var b := from + turn * float(q) / 4.0
		await p.walk_keys(m.block() + Vector3(sin(b), 0.0, cos(b)) * 1.75, 0.3, 6.0)
	await p.walk_keys(to, 0.12, 5.0)
	p.look_at(m.block())
	await p.frames(45)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _side(p, m, m.sides[0] + 1.6)
	var dull: bool = m.k_ < 0.3
	await p.key("E")
	await p.frames(50)
	t._gate("OQ1", dull and m.num("broke") == 1 and m.num("good") == 0, "from a side where it does not flash it breaks", "wink %.2f; %s" % [m.k_, str(m.pm.said.slice(-1))])
	await _side(p, m, m.sides[0])
	t._gate("OQ2", m.k_ > 0.8 and m.has_thing("wink"), "from the right side it winks at him", "wink %.2f, %.0f degrees off" % [m.k_, rad_to_deg(absf(angle_difference(StandIns.yaw_to(m.block(), m.me()), m.sides[0])))])


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 4:
		await _side(p, m, m.sides[0])
		await p.key("E")
		await p.frames(50)
		if m.num("good") > 0:
			break


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 8:
		if m.has_blade():
			break
		await _side(p, m, m.sides[m.num("good")])
		await p.key("E")
		await p.frames(50)
	t._gate("OQ3", m.has_blade() and m.num("good") == 3, "three good ones, and he has the blade", "%d broke; %s" % [m.num("broke"), str(m.pm.said.slice(-1))])
	await t.do(p, m, "up")
	var held: bool = m.glass and m.has_thing("shine") and m._film != null
	var to: Vector3 = m.other()
	for tries in 4:
		var near_it: Vector3 = m.block() + (to - m.block()).normalized() * maxf(m.flat(to, m.block()) - 4.5, 1.6)
		if m.flat(m.me(), to) > 7.5:
			await p.walk_keys(near_it, 0.6, 12.0)
		p.look_at(to)
		await p.frames(20)
		var straight: bool = m.finds()
		p.look_at(m.me() * 2.0 - to)
		await p.frames(20)
		var turned: bool = m.finds()
		if m.tale != 2:
			p.look_at(to)
			await p.frames(20)
		if straight != turned:
			t._gate("OQ4", held and turned == (m.tale == 2) and not t.spot_of(m, "there").is_empty(), "held up it shows somebody, where he looks, or at his back", str(m.pm.said.slice(-1)))
			break
	await p.key("E")
	await p.frames(6)
	await p.press_card(END)


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("row") and not m.has_thing("spark")
