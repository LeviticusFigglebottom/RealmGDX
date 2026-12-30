extends RefCounted
## They come by: by day the tusk is a tusk; blown by night and he walks off, they look and are bones; blown and he stands, and the last one stops.
const END := "still"
const HOUR := 21.0
const WAY := [[0.0, 12.0]]


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	m.pm.said.clear()                            # nothing told at another place counts
	await t.to_hour(p, 11.0)
	await t.do(p, m, "blow")
	await p.frames(30)
	t._gate("MG1", m.mode == m.QUIET and m.pm.said.has(m.word("by_day")), "by day nobody comes")
	await t.to_hour(p, 21.0)
	await t.do(p, m, "blow")
	var came: bool = await t.until(p, func() -> bool: return m.mode == m.COME, 8.0)
	await p.frames(150)
	var stood: bool = m.mode == m.COME
	await p.walk_keys(m.mouth() + Vector3(0, 0, 3).rotated(Vector3.UP, m.yaw), 0.5, 3.0)
	t._gate("MG2", came and stood and m.mode == m.LOOK and m.pm.said.has(m.word("noticed")), "he stands and they come; he moves, and is noticed")
	var bones: bool = await t.until(p, func() -> bool: return m.mode == m.QUIET, 6.0)
	t._gate("MG3", bones and m.ended() == 0 and not m.has_thing("track0"), "they are bones again, and he can blow again")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "blow")
	var last: bool = await t.until(p, func() -> bool: return m.mode == m.GREET, 40.0)
	t._gate("MG4", last and m.spots().size() == 1 and m.ended() == 0, "he has not moved; the last one stops, and he may put out his hand")
	await t.until(p, func() -> bool: return m.ended() != 0, 8.0)


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	var there: bool = m.has_thing("track0") and m.has_thing("track11")
	if t.has_method("step"):                     # on the stage the other end too: he puts out his hand
		m.put("end", 0)
		m.again()
		await t.do(p, m, "blow")
		await t.until(p, func() -> bool: return m.mode == m.GREET, 40.0)
		await p.key("E")
		t._gate("MG5", m.ended() == 2 and String(m.end_row()["id"]) == "hand", "the hand put out is another end")
		m.put("end", 1)
		await p.close_all()
	return there
