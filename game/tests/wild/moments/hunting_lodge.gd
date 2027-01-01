extends RefCounted
## Whoever stands still with antlers on is had. The hounds go where he went; laid across itself the track holds them up; three ribbons and
## home before them, and he may sit down.
const END := "one"
const HOUR := 10.0
const WAY := [[0.0, 12.0], [0.0, 9.0]]


static func _put_on(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	if not await t.do(p, m, "cap"):
		return false
	await p.press_card("go")
	return m.mode == m.RUNS


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var on: bool = await _put_on(t, p, m)
	await p.walk_keys(m.at(0.0, m.half.y + 1.0), 1.0, 8.0)
	await t.until(p, func() -> bool: return m.mode == m.HANGS, 40.0)
	t._gate("HL1", on and m.num("caught") == 1 and m.num("won") == 0, "who stands still is had, and licked", str(m.pm.said.slice(-1)))


## To the first ribbon, back beside his own track and over it, and on: they have two there.
static func _run(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _put_on(t, p, m)
	await p.walk_keys(m.at(0.0, 10.0), 1.0, 6.0, true)
	var a: Vector3 = m.ribbons[0]
	var b: Vector3 = m.ribbons[1]
	await p.walk_keys(a, 1.2, 20.0, true)
	if m._track.is_empty():                       # they had him before he got there
		return
	var from: Vector3 = m._track[maxi(m._track.size() - 18, 0)]
	var back := Vector3(from.x - a.x, 0.0, from.z - a.z)
	var off := back.normalized().cross(Vector3.UP) * 3.0
	if off.dot(b - a) > 0.0:
		off = -off
	await p.walk_keys(a + off, 0.8, 5.0, true)
	await p.walk_keys(from + off, 0.8, 7.0, true)
	await p.walk_keys(from - off, 0.8, 5.0, true)
	await p.walk_keys(b, 1.2, 25.0, true)
	await p.walk_keys(m.ribbons[2], 1.2, 25.0, true)
	await p.walk_keys(m.at(0.0, 10.0), 1.0, 25.0, true)
	await p.walk_keys(m.before(), 0.8, 8.0, true)


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var held := 0
	for tries in 5:
		await _run(t, p, m)
		held = maxi(held, m.held_up)
		if m.num("won") != 0:
			break
		await t.until(p, func() -> bool: return m.mode == m.HANGS, 30.0)
	t._gate("HL2", m.num("won") == 1 and held >= 1 and m.ended() == 0, "three ribbons and home, and the hounds held up on the way", "held up %d times, had %d times" % [held, m.num("caught")])
	await p.press_card("leave")
	await p.close_all()


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "sit")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("post") and m.spots().is_empty() and m.has_thing({"grave": "grave", "old": "bed", "plates": "plates"}[String(m.tale_row().get("leaves", m.doc["leaves"]))])


## The stag goes free in his own way: in the first tale two hinds graze before the lodge.
static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	var what := String(m.tale_row().get("leaves", m.doc["leaves"]))
	return m.has_thing("post") and m.spots().is_empty() and (m.host_rows("doe").size() == 2 if what == "grave" else m.has_thing({"old": "bed", "plates": "plates"}[what]))
