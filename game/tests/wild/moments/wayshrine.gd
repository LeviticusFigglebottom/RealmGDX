extends RefCounted
## The light: carried at a run it goes out; at a walk it comes to the other lamp (here: the lamp by the way, or the next shrine).
const END := "lit"
const WAY := [[0.0, 7.0], [0.0, 3.2]]


static func _goal(m: PlaceMoment) -> Vector3:
	var to: Dictionary = m.dark_one()
	return to["pos"] if not to.is_empty() else m.post_at()


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "take")
	var took: bool = m.pm.carried.has("what")
	t._gate("WS1", took, "he has the light in his hand")
	await p.walk_keys(_goal(m), 2.0, 8.0, true)
	t._gate("WS2", took and m.pm.carried.is_empty(), "at a run it goes out", str(m.pm.said.slice(-1)))


static func right(t: Variant, p: Variant, m: PlaceMoment) -> String:
	await t.do(p, m, "take")
	var to: Dictionary = m.dark_one()
	if to.is_empty():
		await t.do(p, m, "lamp", 90.0)
		return m.id
	print("    the next shrine lies %d m off" % roundi(m.flat(to["pos"], m.spot())))
	for _i in 12:
		if await p.walk_keys(to["pos"], 3.0, 60.0) <= 3.5:
			break
	var m2: PlaceMoment = await t.moment(p, String(to["id"]))
	if m2 == null:
		t._gate("WS3", false, "he comes to the other shrine")
		return m.id
	await t.do(p, m2, "set")
	return m2.id
