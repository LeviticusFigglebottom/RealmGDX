extends RefCounted
## The goat is followed: run at, she is home again; from six steps off she leads him there, and the hermit is told.
const END := "tell"
const END_2 := "keep"
const PICK_2 := {"tell": "keep"}
const HOUR := 10.0


## After her at a goat's distance, till she stands. Each people's guide has its own way: see the kind's script.
static func _follow(t: Variant, p: Variant, m: PlaceMoment, off := 7.0) -> void:
	await t.do(p, m, "goat")
	for i in 90:
		if m.mode != m.LEADS:
			break
		if m.walk() in ["driven", "call"]:
			await p.walk_keys(m.end_at, 1.5, 3.0)
			continue
		var at: Vector3 = m.she["pos"]
		if m.flat(at, m.me()) > off + (9.0 if m.walk() == "stands" else 1.0):
			await p.walk_keys(at, off, 2.0)
		else:
			await p.frames(20)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "goat")
	var went: bool = m.mode == m.LEADS
	var away: Vector3 = m.me() + m._back() * 30.0
	for i in 90:
		if m.mode != m.LEADS:
			break
		match m.walk():
			"driven":
				away = m.me() + m._back() * 9.0
				await p.walk_keys(away, 1.0, 2.0)
			"call":
				await p.walk_keys(m.end_at + m._across() * (14.0 if i % 2 == 0 else -14.0) + m._back() * 12.0, 2.0, 2.0, true)
			_:
				await p.walk_keys(m.she["pos"], 1.0, 2.0, true)
		await p.frames(10)                    # he may stand at her side already: time goes on all the same
	t._gate("HE1", went and m.mode == m.WAITS and m.num("frights") == 1 and m.num("found") == 0, "run after (or the wrong way), she is home again", "%s; %s" % [m.walk(), m.pm.said.slice(-2)])
	await t.do(p, m, "goat")
	var from: Vector3 = m.she["pos"]
	match m.walk():
		"follow":
			await t.until(p, func() -> bool: return m._warned, 40.0)
			var at: Vector3 = m.she["pos"]
			await p.frames(60)
			t._gate("HE2", m._warned and m.mode == m.LEADS and m.flat(from, at) > 6.0 and m.flat(at, m.she["pos"]) < 0.1, "left alone she stops, and calls", "%.0f m off" % m.flat(at, m.me()))
		"stands":
			await p.frames(240)
			var at2: Vector3 = m.she["pos"]
			for i in 3:                          # (round about, never near her)
				await p.walk_keys(m.me() + m._across() * (4.0 if i % 2 == 0 else -4.0), 0.5, 2.0)
			t._gate("HE2", m.flat(from, at2) > 4.0 and m.flat(at2, m.she["pos"]) < m.flat(from, at2) * 0.5 + 1.0, "while he stands she goes, while he walks she stands", "%.1f m, then %.1f" % [m.flat(from, at2), m.flat(at2, m.she["pos"])])
		"driven":
			await p.walk_keys(m.me() - m._back() * 12.0, 1.0, 8.0)
			t._gate("HE2", m.mode == m.LEADS and m.fright == 0 and m.flat(m.she["pos"], m.me()) < 7.0 and m.flat(m.she["pos"], m.end_at) > m.flat(m.me(), m.end_at), "the right way it walks behind him", "%.1f m behind" % m.flat(m.she["pos"], m.me()))
		"call":
			var heard: bool = await t.until(p, func() -> bool: return m._warned, 12.0)
			t._gate("HE2", heard and not bool(m.she["shown"]) and m.pm.said[-1].contains(m.pm.pl._dir_word(m.me(), m.end_at)), "it is not seen, and the line says from where it calls", m.pm.said[-1])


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


## The guide before the yard with the people's mark, what lies at the end, and the same after the first end.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var mark := m.get_thing("mark_of_the_land")
	var g: Vector3 = m.she["pos"]
	await t.view(m, "guide", g + (m._back() * -1.0 + m._across() * 0.8).normalized() * 4.0 + Vector3(0.0, 1.7, 0.0), g + Vector3(0.0, 0.7, 0.0))
	if mark != null:
		var q := mark.global_position
		await t.view(m, "mark", q + Vector3(0.7, 1.5, 2.9).rotated(Vector3.UP, m.yaw), q + Vector3(0.0, 0.9, 0.0))
	await t.view(m, "lies", m.end_at + m._back() * 3.2 + m._across() * 1.0 + Vector3(0.0, 1.7, 0.0), m.end_at + Vector3(0.0, 0.6, 0.0))
	m.end("tell")
	t.pl.card = {}
	await p.frames(5)
	if mark != null:
		var q2 := m.get_thing("mark_of_the_land").global_position
		await t.view(m, "mark_after", q2 + Vector3(0.7, 1.5, 2.9).rotated(Vector3.UP, m.yaw), q2 + Vector3(0.0, 0.9, 0.0))
	await t.view(m, "lies_after", m.end_at + m._back() * 3.2 + m._across() * 1.0 + Vector3(0.0, 1.7, 0.0), m.end_at + Vector3(0.0, 0.6, 0.0))
