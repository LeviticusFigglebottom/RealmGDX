extends RefCounted
## The fire on the hill: two bundles at once lie on the ground again, one bundle is a flash and gone, three burn; a light answers, and in the
## morning somebody stands by the basket and is asked to stay.
const END := "stays"
const END_2 := "home"
const PICK_2 := {"stay": "home"}
const HOUR := 20.0
const FIRST := "wood"


static func _way(m: PlaceMoment) -> Array:                 # the body's own: gate, middle, foot of the way up, its top (and back)
	var out: Array = []
	for h: Dictionary in m.pm.pl.bodies.hooks_of(m.id, "way"):
		out.append(h["pos"])
		if m.flat(h["pos"], m.view()) < 0.6:
			break
	return out


static func _up(p: Variant, m: PlaceMoment) -> void:
	for q: Vector3 in _way(m):
		await p.walk_keys(q, 0.7, 15.0)


static func _down(p: Variant, m: PlaceMoment) -> void:
	var w := _way(m)
	w.reverse()
	for q: Vector3 in w.slice(1):
		await p.walk_keys(q, 0.7, 15.0)


static func _bring(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "wood")
	await _up(p, m)
	await t.do(p, m, "lay")


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "wood")
	var one: bool = m.carries
	await t.do(p, m, "wood")
	t._gate("HF1", one and not m.carries and m.num("wood") == 0, "with the second bundle he drops the first")
	await _bring(t, p, m)
	var laid := m.num("wood")
	await t.do(p, m, "light")
	t._gate("HF2", laid == 1 and m.num("wood") == 0 and m.num("lit") == 0, "one bundle is a flash, and gone")
	await _down(p, m)


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _bring(t, p, m)
	await _down(p, m)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for i in 2:
		await _bring(t, p, m)
		if i == 0:
			await _down(p, m)
	if not m.in_hours():
		await t.to_hour(p, 21.0)
	await t.do(p, m, "light")
	var dark: bool = m.burning() and not m.has_thing("far")
	await t.until(p, func() -> bool: return m.has_thing("far"), 15.0)
	var far: Node3D = m.get_thing("far")
	var off: float = m.flat(far.global_position, m.me()) if far != null else 0.0
	t._gate("HF3", dark and off > 60.0 and off < 108.0 and not m.came() and m.spots().is_empty(), "after three breaths a light answers from the land's edge; nobody is there yet", "%.0f m off" % off)
	await t.to_hour(p, 9.0)
	await t.do(p, m, "comer")
	await p.press_card("stay")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("basket") and not m.has_thing("pile")
