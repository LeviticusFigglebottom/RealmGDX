extends RefCounted
## By day there are only white marks; whoever goes on where no bird has sat falls no farther than the last step; whoever stands still is
## shown the next; up there he sits down, or does the other thing.
const END := "one"
const HOUR := 18.5
const FIRST := "wait"


## The tower's own way in and up, by its hooks.
static func way(m: PlaceMoment) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for h: Dictionary in m.pm.pl.bodies.hooks_of(m.id, "way"):
		out.append(h["pos"])
	return out


## Up to step `to` (counted from 1), standing still before each; gives how far he got.
static func _climb(t: Variant, p: Variant, m: PlaceMoment, to: int) -> int:
	for i in 60:
		if m._on >= to - 1 or not m.going:
			break
		var next: int = m._on + 1
		await t.until(p, func() -> bool: return m.ready_n > next, 8.0)
		if m.ready_n > next:
			await p.walk_keys(m.way[next], 0.25, 4.0)
			await t.until(p, func() -> bool: return m._on >= next, 1.0)
	return m._on + 1


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 12.0)
	await t.do(p, m, "wait", 60.0)
	t._gate("RT1", not m.going and m.has_thing("marks"), "by day there are only the marks in the air", str(m.pm.said.slice(-1)))
	await t.to_hour(p, HOUR)
	await t.do(p, m, "wait", 60.0)
	var got: int = await _climb(t, p, m, 5)
	t._gate("RT2", got == 5 and m.num("steps") == 5, "where a bird has sat it bears", "%d steps; he %.2f m over the last proper one" % [got, m.me().y - m.start.y])
	for i in 12:                              # on, without waiting for a bird, and not a step farther than it takes
		if m.num("falls") == 0:
			await p.walk_keys(m.way[8] - Vector3(0.0, 9.0, 0.0), 0.2, 0.25)
	await t.until(p, func() -> bool: return m.num("falls") > 0, 3.0)
	await p.frames(20)
	t._gate("RT3", m.num("falls") == 1 and m.flat(m.me(), m.start) < 1.0 and absf(m.me().y - m.start.y) < 0.6 and m.ended() == 0, "where none has sat there is nothing, and he is back on the last proper step", "%d falls, %.2f m off, %.2f m over; %s" % [m.num("falls"), m.flat(m.me(), m.start), m.me().y - m.start.y, m.pm.said.slice(-1)])


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _climb(t, p, m, 7)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var hp: Variant = p.v.player_actor.get("vitals")      # he was saved up there on a step, and the step is there again only when the place is
	if hp != null:
		t._gate("RT5", hp.hp >= hp.max_hp * 0.85, "loaded out on the steps he has come to no great harm", "health %.2f" % (hp.hp / hp.max_hp))
	for tries in 4:
		if not m.going:
			await t.to_hour(p, HOUR)
			await t.do(p, m, "wait", 60.0)
		await _climb(t, p, m, m.way.size())
		if m._on == m.way.size() - 1:
			break
		print("    not up: on %d of %d, bears %d, falls %d" % [m._on, m.way.size(), m.ready_n, m.num("falls")])
	t._gate("RT4", m._on == m.way.size() - 1, "he stands on the last step", "%d falls" % m.num("falls"))
	await t.do(p, m, "up", 6.0)
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("step%d" % (m.way.size() - 1)) and m.has_thing("step0") and not m.has_thing("marks")
