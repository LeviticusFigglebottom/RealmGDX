extends RefCounted
## It is led: he looks round and it lies in the pit again; a glance is forgiven; not looked at, it comes to the stone.
const END := "led"
const HOUR := 22.0
const WAY := [[0.0, 8.0], [0.0, 2.0]]     # in over the boards


## Out over the boards and on, till it goes behind him.
static func _set_out(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.do(p, m, "cord")
	var up: bool = m.mode == m.RISES
	for q: Vector3 in [m.at(0.0, 3.0), m.at(0.0, 8.5), m._stone]:
		await p.walk_keys(q, 0.8 if q != m._stone else m._from * 0.62, 20.0)
	return up and m.mode == m.WALKS


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 12.0)
	await t.do(p, m, "cord")
	t._gate("BB1", m.mode == m.LIES and m.num("tries") == 0, "by day he is a man in the peat", str(m.pm.said.slice(-1)))
	await t.to_hour(p, HOUR)
	var goes: bool = await _set_out(t, p, m)
	p.look_at(m.it)
	var warned: bool = await t.until(p, func() -> bool: return m._done.has("glance"), 3.0)      # by its own clock: a slow machine makes a long glance out of a few frames
	p.look_at(m._stone)
	await p.frames(60)
	var goes_on: bool = m.mode == m.WALKS and m.num("tries") == 0
	t._gate("BB2", goes and warned and goes_on, "a glance is warned of and forgiven", "tells %d, looked %.2f s" % [m._told, m._saw])
	p.look_at(m.it)
	await t.until(p, func() -> bool: return m.mode == m.LIES, 5.0)
	t._gate("BB3", goes_on and m.mode == m.LIES and m.num("tries") == 1 and m.ended() == 0, "he looks round, and it lies in the pit again", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var goes: bool = await _set_out(t, p, m)
	t._gate("BB4", goes, "it stands up a second time (and a load in the middle of the way lets it lie down)")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var lies: bool = m.mode == m.LIES
	var goes: bool = await _set_out(t, p, m)
	await p.walk_keys(m._hand(), 0.6, 40.0)      # straight on: by the way in he would have to look round
	await t.to_spot(p, m, "stone")
	var all: bool = m._told == (m.tale_row()["story"] as Array).size()
	t._gate("BB5", lies and goes and m.mode == m.WALKS and all, "led, it has told its story and stands behind him at the stone", "%d told, %.1f m" % [m._told, m.flat(m.it, m.me())])
	await p.key("E")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("mound") and m.has_thing("slid")
