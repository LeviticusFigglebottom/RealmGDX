extends RefCounted
## Once round the kettle with the sun it is older, against the sun younger, and lifted out at the wrong age it is put in again. He goes round
## until it has the age that she means.
const END := "one"
const HOUR := 10.0


## Round the kettle: `n` times, with the sun (+1) or against it (-1).
static func _round(p: Variant, m: PlaceMoment, way: float, n: float) -> void:
	var from := atan2(m.me().x - m.pot.x, m.me().z - m.pot.z)
	await p.walk_keys(m.foot(m.pot + Vector3(sin(from), 0.0, cos(from)) * 2.1), 0.4, 6.0)
	from = atan2(m.me().x - m.pot.x, m.me().z - m.pot.z)
	for q in range(1, int(n * 12.0) + 2):
		var a := from - way * TAU * float(q) / 12.0
		await p.walk_keys(m.foot(m.pot + Vector3(sin(a), 0.0, cos(a)) * 2.1), 0.3, 4.0)


static func _to_age(p: Variant, m: PlaceMoment, want: int) -> void:
	for tries in 14:
		if m.age() == want:
			return
		await _round(p, m, 1.0 if m.age() < want else -1.0, 1.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.close_all()
	var was: int = m.age()
	await t.do(p, m, "take")
	t._gate("WH1", m.ended() == 0 and m.num("missed") == 0 and m.age() == was, "unturned she will not have it out", str(m.pm.said.slice(-1)))
	await _round(p, m, 1.0, 0.6)
	var part: int = m._q
	await _round(p, m, -1.0, 0.6)
	t._gate("WH2", part >= 1 and m.age() == was, "half a round and back is nothing", "%d quarters" % part)
	await _to_age(p, m, 6)
	var old: int = m.age()
	await _round(p, m, 1.0, 1.2)
	t._gate("WH3", old == was + 1 and m.age() == 6, "with the sun it is older, and no older than that", str(m.pm.said.slice(-2)))
	await t.do(p, m, "take")
	await t.do(p, m, "take")
	t._gate("WH4", m.ended() == 0 and m.num("missed") == 2 and m.age() == 6 and m.pm.said[-1] == m.word("wrong_old"), "the wrong one she puts in again, and says which way", str(m.pm.said.slice(-2)))
	var all := true
	for n in 7:
		all = all and m.word("age%d" % n) != ""
	t._gate("WH5", all and (m.tale_row().get("takes", m.doc["takes"]) as Array).size() == 7, "each of the seven ages is told")


static func half(_t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _round(p, m, -1.0, 1.0)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _to_age(p, m, int(m.rule("want")))
	await t.do(p, m, "take")


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await p.frames(5)
	t._gate("WH6", m.has_thing("sits") and m.spots().is_empty(), "what he chose is at her door", String(m.end_row()["sits"]))
	return m.has_thing("sits") and not m.has_thing("in")


## For the picture tool: the kettle, each of the seven ages, and what stays after each end.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.close_all()
	var up := Vector3(0.0, 1.6, 0.0)
	var to: float = StandIns.yaw_to(m.pot, m.her_place()) + 0.6
	var from := Vector3(sin(to), 0.0, cos(to))
	await t.view(m, "yard", m.pot + Vector3(1.5, 0.0, 6.0).rotated(Vector3.UP, m.yaw) + up, m.pot + up * 0.5)
	for n in 7:
		m.put("age", n + 1)
		m._put_in()
		await t.view(m, "age%d" % n, m.pot + from * 2.4 + up, m.pot + Vector3(0.0, 1.0 if not m.in_it() else 1.25, 0.0), 50.0)
	for e: String in ["one", "other"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, HOUR)
		m.end(e)
		var n_: Node3D = m.get_thing("sits")
		await t.view(m, "after_" + e, n_.global_position + Vector3(0.6, 1.5, 2.6).rotated(Vector3.UP, m.yaw), n_.global_position + Vector3(0.0, 0.3, 0.0))


static func right_2(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _to_age(p, m, (m.tale_row().get("takes", m.doc["takes"]) as Array).find("other"))
	await t.do(p, m, "take")
