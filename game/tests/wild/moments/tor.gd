extends RefCounted
## The rocking stone: a push against the swing stops it; seven with it, and he reaches in while the gap stands open.
const END := "reached"
const WAY := [[0.0, 9.5], [0.0, 5.4]]      # the cleft worn into steps


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var up: Dictionary = m.hook("act:ritual")
	t._gate("TO0", absf(m.get_thing("stone").global_position.y - (up["pos"] as Vector3).y) < 1.0, "the stone lies on the seat before him, not behind it", str(m.get_thing("stone").global_position))
	await t.do(p, m, "push")
	var went: bool = m.swing == 1.0
	await t.until(p, func() -> bool: return not m.is_right(), 4.0)
	await p.key("E")
	await p.frames(6)
	t._gate("TO1", went and m.swing == 0.0, "a push against the swing stops the stone")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "push")
	for i in 30:
		if m.gapes():
			break
		await t.until(p, func() -> bool: return m.is_right() and m.phase() < 0.1, 6.0)
		await p.key("E")
		await t.until(p, func() -> bool: return not m.is_right(), 4.0)
	t._gate("TO2", m.gapes(), "seven pushes with the swing open the gap", "swing %.0f" % m.swing)
	await t.until(p, func() -> bool: return m.open_now(), 4.0)
	await p.key("E")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:      # on the seat still, not in the air over it
	return absf(m.get_thing("stone").global_position.y - (m.hook("act:ritual")["pos"] as Vector3).y) < 1.0
