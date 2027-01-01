extends RefCounted
## The flood: called from the door. Whoever stands beside it in there is washed out; whoever stands on it rides, and catches hold of one of two.
const END := "left"
const HOUR := 11.0
const WAY := [[0.0, 13.0], [0.0, 9.0]]


static func _floats(t: Variant, m: PlaceMoment, key: String) -> bool:
	return not t.spot_of(m, key).is_empty()


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "listen")
	var hums: bool = m.mode == m.COMES
	await p.walk_keys(m.at(0.0, m.bend + 3.9), 0.3, 6.0)              # off the door, and still in its way
	var had: bool = await t.until(p, func() -> bool: return m.num("wet") > 0, 25.0)
	await t.until(p, func() -> bool: return m._seat == null, 12.0)
	await p.frames(6)
	var l: Vector2 = m.local(m.me())
	t._gate("SC1", hums and had and l.y > 11.0, "beside the door it takes him, and sets him down outside", "%.1f m before the middle, %s" % [l.y, str(m.pm.said.slice(-1))])
	var back: bool = await t.until(p, func() -> bool: return m.mode == m.QUIET, 40.0)
	var stood: Vector3 = m.me()
	await p.walk_keys(m.at(0.0, 10.5), 0.8, 12.0)
	t._gate("SC2b", m.flat(stood, m.me()) > 2.0 and absf(m.me().y - m.foot(m.me()).y) < 0.4, "he can walk where it has set him down", "%.1f m" % m.flat(stood, m.me()))
	t._gate("SC2", back and m.has_thing("door") and m.ended() == 0 and not t.spot_of(m, "listen").is_empty(), "the water runs off, and the door lies where it lay", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var was: int = m.num("floods")
	await t.do(p, m, "listen")
	await p.frames(30)
	t._gate("SC2c", m.num("floods") == was + 1, "he goes in to the door again")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 3:
		await t.do(p, m, "listen")
		var from: Vector3 = m.me()
		var rides: bool = await t.until(p, func() -> bool: return m._on == "door", 25.0)
		var there: bool = await t.until(p, func() -> bool: return _floats(t, m, END), 20.0)
		var far: float = m.flat(from, m.me())
		var sits: bool = m.flat(m.me(), m._raft()) < 0.8
		p.look_at(m.load_at(0) if m.load_at(0) != Vector3.INF else m.me() + Vector3.FORWARD)
		await p.key("E")
		await p.frames(4)
		if m.got == 0:
			t._gate("SC3", rides and there and sits and far > 9.0, "on the door he rides out over the land, and has it with one hand", "%.0f m from where he stood, way %.0f m" % [far, m.long_m])
			break
		await p.close_all()
		await t.until(p, func() -> bool: return m.mode == m.QUIET, 40.0)
	await t.until(p, func() -> bool: return m.ended() != 0, 30.0)
	t._gate("SC4", m._seat == null and m.flat(m.me(), m.door_at()) > 15.0, "it sets him down far out", "%.0f m from the door's place" % m.flat(m.me(), m.door_at()))


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("kept") and m.has_thing("door_up") and not m.has_thing("door")
