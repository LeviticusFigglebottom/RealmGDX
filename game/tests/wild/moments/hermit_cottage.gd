extends RefCounted
## The goat is followed: run at, she is home again; from six steps off she leads him there, and the hermit is told.
const END := "tell"
const END_2 := "keep"
const PICK_2 := {"tell": "keep"}
const HOUR := 10.0


## After her at a goat's distance, till she stands.
static func _follow(t: Variant, p: Variant, m: PlaceMoment, off := 7.0) -> void:
	await t.do(p, m, "goat")
	for i in 60:
		if m.mode != m.LEADS:
			break
		var at: Vector3 = m.she["pos"]
		if m.flat(at, m.me()) > off + 1.0:
			await p.walk_keys(at, off, 2.0)
		else:
			await p.frames(20)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "goat")
	var went: bool = m.mode == m.LEADS
	for i in 90:
		if m.mode != m.LEADS:
			break
		await p.walk_keys(m.she["pos"], 1.0, 2.0, true)
		await p.frames(10)                    # he may stand at her side already: time goes on all the same
	t._gate("HE1", went and m.mode == m.WAITS and m.num("frights") == 1 and m.num("found") == 0, "run after, she is home again", str(m.pm.said.slice(-2)))
	await t.do(p, m, "goat")
	var from: Vector3 = m.she["pos"]
	await t.until(p, func() -> bool: return m._warned, 40.0)
	var at: Vector3 = m.she["pos"]
	await p.frames(60)
	t._gate("HE2", m._warned and m.mode == m.LEADS and m.flat(from, at) > 6.0 and m.flat(at, m.she["pos"]) < 0.1, "left alone she stops, and calls", "%.0f m off" % m.flat(at, m.me()))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _follow(t, p, m)
	var stands: bool = m.mode == m.STANDS
	await t.do(p, m, "look")
	await p.press_card("leave")
	t._gate("HE3", stands and m.num("found") == 1 and m.ended() == 0, "from six steps off she leads him there", "%.0f m from the yard, frights %d" % [m.flat(m.end_at, m._start), m.fright])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "him")
	await p.press_card("tell")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("second")


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return not m.has_thing("second") and m.spots().is_empty()
