extends RefCounted
## In the wrong place he hears it with holes, however long he stands; at the one place it is whole, three times, and then he answers.
const END := "one"
const HOUR := 11.0


## Through the pool and the curtain, by the body's own points.
static func way(m: PlaceMoment) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for h: Dictionary in m.pm.pl.bodies.hooks_of(m.id, "way") + m.pm.pl.bodies.hooks_of(m.id, "inside"):
		out.append(h["pos"])
	return out


static func _in(p: Variant, m: PlaceMoment, to: Vector3) -> void:
	var by := way(m)
	if m.flat(m.me(), to) > 1.6 and by.size() >= 3:
		var in_: bool = m.local(m.me()).y < -2.0
		var deep: bool = m.local(to).y < -2.0
		for q: Vector3 in ([] if in_ and deep else ([by[1]] if in_ else ([by[0], by[1], by[2]] if deep else [by[0]]))):
			await p.walk_keys(q, 0.6, 12.0)
	await p.walk_keys(to, 0.25, 10.0)


## The place in the hollow that is farthest from where it is whole.
static func _far(m: PlaceMoment) -> Vector3:
	var best: Vector3 = m.cells[0]
	for c: Vector3 in m.cells:
		if m.flat(c, m.goal()) > m.flat(best, m.goal()):
			best = c
	return best


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var out: int = m.sentence(0, 1).split(" ").size()
	t._gate("WG0", out < m.sentence(0, 2).split(" ").size() and not m.sentence(0, 4).contains("...") and m.sentence(0, 3).contains("..."), "the nearer the more words, and only at the place all of them", m.sentence(0, 2))
	await t.do(p, m, "listen")
	await p.close_all()
	await _in(p, m, _far(m))
	await t.until(p, func() -> bool: return m._poor >= 4, 40.0)
	t._gate("WG1", m.num("met") == 1 and m._poor >= 4 and m.num("heard") == 0 and m.flat(_far(m), m.goal()) > 2.0 and absf(m.goals[-1].y - m.floor_y - 0.65) < 0.2 and m.spots().is_empty(), "in the wrong place it never is whole, and he is told how to look", "%d places, %d of them in the hollow, the farthest %.1f m off, step %d; %s" % [m.cells.size(), m.dry.size(), m.flat(_far(m), m.goal()), m.step_at(m.me()), m.pm.said.slice(-1)])


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _in(p, m, m.goal())
	await t.until(p, func() -> bool: return m.num("heard") >= 1, 15.0)
	t._gate("WG2", m.num("heard") == 1 and m.pm.said[-1].contains(m.sentence(0, 4)), "at the place he hears all of it", str(m.pm.said.slice(-1)))


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for n in m.wants():
		if m.num("heard") >= m.wants():
			break
		await _in(p, m, m.goal())
		await t.until(p, func() -> bool: return m.num("heard") > n, 15.0)
	t._gate("WG3", m.num("heard") == m.wants(), "each time it is somewhere else, and he finds it", "apart %.1f and %.1f m" % [m.flat(m.goals[0], m.goals[1]), m.flat(m.goals[1], m.goals[2])])
	await t.do(p, m, "answer")
	await p.press_card("one")


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await _in(p, m, m.goals[-1])
	await t.until(p, func() -> bool: return m.pm.said.has(String(m.end_row()["echo"])), 8.0)
	return m.has_thing("stays") and m.pm.said.has(String(m.end_row()["echo"]))
