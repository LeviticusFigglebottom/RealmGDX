extends RefCounted
## The three places: gone away too soon he has heard nothing; a wrong name wets the block, and he must hear all three again another day.
const END := "righted"


## To a place: the worn boards and the block by the steps.
static func _to(t: Variant, p: Variant, m: PlaceMoment, key: String) -> bool:
	if key in ["knot", "name", "block", "wet"] and p.v.player_actor.global_position.y < m._deck.y - 0.4:
		for q: Vector3 in m.steps():
			await p.walk_keys(q, 0.5, 20.0)
	elif key in ["rail", "seat"]:                # to the rail from behind, to the stone from before it
		var a: Vector3 = m._where[key]
		var to := Vector3(m._deck.x - a.x, 0.0, m._deck.z - a.z).normalized()
		await p.walk_keys(a - to * 1.6 if key == "rail" else a + to * 1.6, 0.5, 40.0)
	return await t.do(p, m, key)


## A point as the body has it: metres from its middle, +z its front.
static func _own(m: PlaceMoment, q: Vector3) -> Vector3:
	var l := PoiBody.turn(Vector2(q.x, q.z) - m.mid, -m.yaw)
	return Vector3(l.x, q.y - m.floor_y, l.y)


static func _down(p: Variant, m: PlaceMoment) -> void:
	if p.v.player_actor.global_position.y > m._deck.y - 0.4:
		await p.walk_keys(m.steps()[1], 0.5, 10.0)
		await p.walk_keys(m.steps()[0], 0.6, 20.0)


static func _hear(t: Variant, p: Variant, m: PlaceMoment, key: String) -> void:
	if key != "knot":
		await _down(p, m)
	if not await _to(t, p, m, key):
		print("    he stands at %s of the body, %s at %s, the scaffold's front at %s" % [_own(m, p.v.player_actor.global_position), key, _own(m, m._where[key]), _own(m, m._deck)])
	await t.until(p, func() -> bool: return m.heard(key), 60.0)


static func _say(t: Variant, p: Variant, m: PlaceMoment, who: int) -> void:
	await _to(t, p, m, "name")
	await p.frames(4)
	await p.press_card("who%d" % who)
	await p.frames(4)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _to(t, p, m, "rail")
	await p.frames(60)
	var began: bool = m.plays == "rail"
	await p.walk_keys(m.spot(), 0.5, 8.0)
	await p.frames(4)
	t._gate("EX1", began and m.plays == "" and not m.heard("rail"), "he goes away in the middle of it, and has not heard it")
	for key: String in ["rail", "seat", "knot"]:
		await _hear(t, p, m, key)
	var all: bool = m.all_heard()
	await _say(t, p, m, (int(m.tale_row()["truth"]) + 1) % 3)
	var keys: Array = m.spots().map(func(s: Dictionary) -> String: return String(s["key"]))
	t._gate("EX2", all and m.ended() == 0 and m.is_wet() and str(keys) == str(["wet"]), "the wrong name: the block is wet, and nothing is to be heard today", str(m.pm.said.slice(-1)))
	await _down(p, m)
	await t.to_hour(p, 4.0)
	await t.to_hour(p, 10.0)
	t._gate("EX3", all and not m.is_wet() and not m.all_heard() and t.spot_of(m, "name").is_empty(), "the day after it is dry, and he must hear them again")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _hear(t, p, m, "seat")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _hear(t, p, m, "rail")
	await _hear(t, p, m, "knot")
	await _say(t, p, m, int(m.tale_row()["truth"]))


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("cut_name") and not m.has_thing("wet")
