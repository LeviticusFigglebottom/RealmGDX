extends RefCounted
## The boat. In the cool nothing comes. On the lake whoever stays where he is, when they move, goes over with them; whoever stands on the wrong
## side goes over sooner. On the other side from their weight each time, she comes to the far shore.
const END := "ashore"
const END_2 := "aboard"
const PICK_2 := {"ashore": "aboard"}
const HOUR := 8.0


static func _along(m: PlaceMoment, x: float) -> Vector3:
	return m._boat + Vector3(x, 0.0, 0.0).rotated(Vector3.UP, m.yaw)


## Which way she is pulled when the first of them moves.
static func _first(m: PlaceMoment) -> float:
	var s: Array = m.tale_row().get("shifts", m.doc["shifts"])[0]
	return signf(float(s[1]))


static func _afloat(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	if m._afloat < 0.0:
		await t.do(p, m, "stand")
	return m._afloat >= 0.0


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var first: Vector3 = m.spots()[0]["at"]
	t._gate("MP0", m.flat(first, m.spot()) >= 3.5, "the place's own card can be opened: the first thing to do lies aside from its spot", "%.1f m" % m.flat(first, m.spot()))
	await t.do(p, m, "look")
	await p.close_all()
	await t.do(p, m, "stand")
	t._gate("MP1", m._afloat < 0.0 and m.pm.said.has(m.word("not_hot")), "in the cool of the morning there is no lake")
	await t.to_hour(p, 12.0)
	var up := await _afloat(t, p, m)
	await p.walk_keys(_along(m, 0.15 * _first(m)), 0.2, 5.0)
	var level: bool = await t.until(p, func() -> bool: return m._n == 1, 12.0)
	await t.until(p, func() -> bool: return m._afloat < 0.0, 25.0)      # they go over, and he stays where he is
	t._gate("MP2", up and level and m.num("wet") == 1 and m.pm.said.has(m.word("tipped")) and not m.has_thing("lake"), "whoever does not move when they do goes over", str(m.pm.said.slice(-2)))
	await _afloat(t, p, m)
	await p.walk_keys(_along(m, 0.0), 0.25, 5.0)
	await t.until(p, func() -> bool: return m._n == 1, 12.0)
	await p.walk_keys(_along(m, 1.1 * signf(m.load_x(m._to))), 0.25, 5.0)      # with them, not against them
	var red: bool = m.load_x(m._to) > 0.0
	await t.until(p, func() -> bool: return m._afloat < 0.0, 25.0)
	t._gate("MP3", m.num("wet") == 2 and m.num("over") == 0 and m.pm.said.has(m.word("red_down" if red else "white_down")) and m.pm.said.has(m.word("more")), "on the side where they are she goes over, and he is told which it was", str(m.pm.said.slice(-3)))
	await _afloat(t, p, m)
	await p.walk_keys(_along(m, 4.0), 0.3, 6.0)
	t._gate("MP4", m._afloat < 0.0 and m.num("wet") == 2 and m.pm.said.has(m.word("stepped")), "over her side is dry clay")
	var asked := true                      # each of their moves asks him to move, and nowhere farther than her boards go
	var here: Array[float] = []
	for r: Dictionary in m.crew():
		here.append(float(r["x"]))
	asked = asked and absf(m.load_x(here)) < 0.1
	for s: Array in m.tale_row().get("shifts", m.doc["shifts"]):
		var was: float = m.load_x(here)
		here[int(s[0])] = float(s[1])
		asked = asked and absf(m.load_x(here) - was) > m.rule("true_m") and absf(m.load_x(here)) <= 1.2
	t._gate("MP5", asked, "every move of theirs asks one of him, and one that he can make")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _afloat(t, p, m)
	await t.until(p, func() -> bool: return m._n == 1, 12.0)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if not m.in_hours():
		await t.to_hour(p, 12.0)
	for tries in 4:
		await _afloat(t, p, m)
		for i in 400:
			if m._afloat < 0.0:
				break
			var to := _along(m, m.wants_x())
			if absf(m.across() - m.wants_x()) > 0.3:
				await p.walk_keys(to, 0.2, 2.0)
			await p.frames(6)
		if m.num("over") == 1:
			break
	t._gate("MP6", m.num("over") == 1 and "ashore" in p.card_ids(), "against their weight each time she comes over", "%d times in the clay" % m.num("wet"))
	await p.press_card("ashore")


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return String(m.end_row().get("id", "")) == END_2 and m.spots().is_empty() and m.num("end_day", -1) >= 0


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("damp") and m.flat(m.get_thing("boat").global_position, m.at(0.0, 0.0)) > 10.0


## What it looks like while it goes on (tools/moment_shots.gd, play=1).
static func pictures(t: Variant, p: Variant, m: PlaceMoment, name: String) -> void:
	m.put("met", 1)
	await t.to_hour(p, 13.0)
	await p.walk_keys(_along(m, 0.0), 0.2, 30.0)
	p.look_at(m._boat + Vector3(0.0, 0.0, -9.0).rotated(Vector3.UP, m.yaw))
	await t.snap(m, name + "_dry")
	m._lift()
	await p.frames(30)
	await t.snap(m, name + "_level")
	for n in 2:
		await t.until(p, func() -> bool: return m._n == n + 1, 12.0)
		await p.frames(100)
		await t.snap(m, name + "_shift%d" % (n + 1))
		await t.snap(m, name + "_shift%d_far" % (n + 1), m._boat + Vector3(3.0, 3.0, 8.0).rotated(Vector3.UP, m.yaw), m._boat, 50.0)
		await p.walk_keys(_along(m, m.wants_x()), 0.2, 3.0)
		p.look_at(m._boat + Vector3(0.0, 0.0, -9.0).rotated(Vector3.UP, m.yaw))


## Where what stays is to be seen (tools/moment_shots.gd, ends=).
static func lasting(m: PlaceMoment) -> Vector3:
	return m._boat
