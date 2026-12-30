extends RefCounted
## The ninth bell. The stone is read, the bell freed; rung by day, or into the eight, it brings nothing. The ninth raises the village; whoever
## goes down and stays down when the bell goes again is put on the bank and has it to do again the next evening. An evening broken off by a load
## begins again. Two true answers of three, back up on the boards in time: they know.
const END := "told"
const HOUR := 15.0
const FIRST := "stone"


static func _way(m: PlaceMoment) -> Array:                 # the body's own: before the tower's door, in, corner by corner up to the bell
	return m.pm.pl.bodies.hooks_of(m.id, "way").map(func(h: Dictionary) -> Vector3: return h["pos"])


static func _step(p: Variant, m: PlaceMoment, q: Vector3) -> void:
	await p.walk_keys(q, 0.45, 12.0)
	var a: Vector3 = p.v.player_actor.global_position
	if m.flat(a, q) > 0.8 or absf(a.y - q.y) > 0.8:
		print("    the stair: he is at %s, %.1f over the floor, and should be at %s, %.1f over it" % [m.local(a), a.y - m.floor_y, m.local(q), q.y - m.floor_y])


static func _up(p: Variant, m: PlaceMoment) -> void:
	if p.v.player_actor.global_position.y - m.floor_y < 2.0:
		await p.walk_keys(m.bank(), 0.3, 40.0)                  # the boards are not much wider than he is: from their foot, and along their middle
		var d: Vector2 = m.door()
		var s: Vector2 = PoiBody.spot_of(m.kind)
		if m.flat(m.me(), m.bank()) > 0.5:
			print("    the bank: he is at %s, the place's own spot is %s" % [m.local(m.me()), m.local(m.spot())])
		print("    the foot of the boards, along them: %s" % str(range(14).map(func(i: int) -> String: return "%.2f" % (m.at(lerpf(s.x, d.x, i * 0.025), lerpf(s.y, d.y, i * 0.025)).y - m.floor_y))))
		for k: float in [0.1, 0.25, 0.5, 0.75, 0.95]:
			var q := m.at(lerpf(s.x, d.x, k), lerpf(s.y, d.y, k))
			await p.walk_keys(q, 0.35, 12.0)
			var a: Vector3 = p.v.player_actor.global_position
			if absf(a.y - q.y) > 0.4 or m.flat(a, q) > 0.8:
				print("    the boards: at %.2f he is at %s, %.2f over the floor; there it is %s, %.2f; the land %.2f" % [k, m.local(a), a.y - m.floor_y, m.local(q), q.y - m.floor_y, PlaceMoments.ground(m.lv, a) - m.floor_y])
		for q: Vector3 in _way(m):
			await _step(p, m, q)
	await p.walk_keys(m._belfry(), 0.5, 12.0)


static func _down(p: Variant, m: PlaceMoment) -> void:
	var w := _way(m)
	w.reverse()
	for q: Vector3 in w:
		await _step(p, m, q)


static func _evening(t: Variant, p: Variant, m: PlaceMoment) -> bool:      # listens to the eight, and rings the ninth
	var ok: bool = await t.until(p, func() -> bool: return m._rung >= 8, 60.0)
	await t.do(p, m, "bell")
	return ok and m.on()


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "stone")
	await p.press_card("leave")
	var again: bool = m.spots().any(func(s: Dictionary) -> bool: return s["key"] == "stone")
	await _up(p, m)
	await t.do(p, m, "bell")
	var free := m.num("clear")
	await t.do(p, m, "bell")
	t._gate("DV1", not again and free == 1 and not m.on() and m.pm.said.has(m.word("by_day")), "the stone is read, the bell is free; by day it is a bell", str(m.pm.said.slice(-2)))
	await t.to_hour(p, 19.0)
	await t.until(p, func() -> bool: return m._rung >= 3, 30.0)
	await t.do(p, m, "bell")
	var into: bool = m.pm.said.has(m.word("into")) and m._rung == 0 and not m.on()
	var nine := await _evening(t, p, m)
	await t.until(p, func() -> bool: return m.has_thing("table"), 20.0)
	t._gate("DV2", into and nine and m.folks._people.size() == int(m.rule("people")) and m._y < 0.0 and m._roofs.size() > 0 and m.has_thing("house0"),
		"rung into the eight they begin again; the ninth, and the water is gone, the houses stand, twelve people have come out", "%d people, %d houses, water %.2f" % [m.folks._people.size(), m._roofs.size(), m._y])
	await _down(p, m)
	await t.to_spot(p, m, "sit")
	m._bell = m.time                                          # (nobody waits out the street's three minutes here)
	await t.until(p, func() -> bool: return m._rung >= 4, 20.0)
	var high: float = m._face()
	await t.until(p, func() -> bool: return not m.on(), 30.0)
	t._gate("DV3", m.pm.said.has(m.word("caught")) and high > -0.1 and m.ended() == 0 and m.num("up") == 0 and m.flat(m.me(), m.bank()) < 2.0, "who stays in the street is put on the bank; that evening is spent",
		"%.1f m from there, said %s" % [m.flat(m.me(), m.bank()), str(m.pm.said.slice(-1))])
	t._gate("DV4", not m.calls(), "and it does not call again before tomorrow")
	for q in m.asks().size():                                 # (every word of this tale that a script makes up from two pieces)
		for k: String in ["", "_who", "_text", "_true", "_kind", "_true_a", "_kind_a"]:
			if m.word("q%d%s" % [q, k]) == "":
				t._gate("DV0", false, "no word q%d%s" % [q, k])


## The next evening: the village is up when he saves.
static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 12.0)
	await t.to_hour(p, 19.0)
	await _up(p, m)
	t._gate("DV5", await _evening(t, p, m), "the next evening it calls again")
	m.put("up", 0)                                            # (what a load leaves of it: the test compares the numbers before and after)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	t._gate("DV6", not m.on() and m.num("up") == 0 and not m.has_thing("house0") and m.num("clear") == 1, "broken off by a load it is water again, and the bell is still free")
	m.put("up", 1)                                            # saved in the middle of it, the number says that they stand
	m.again()
	t._gate("DV8", m.num("up") == 0 and not m.on() and not "mo_up" in PlaceMoments.body_marks(m.kind, m.state()), "a save out of the middle does not leave the village standing")
	if m.hour() < 18.5 or m.hour() > 23.0:
		await t.to_hour(p, 19.0)
	await _up(p, m)
	await _evening(t, p, m)
	await t.until(p, func() -> bool: return m.has_thing("table"), 20.0)
	await _down(p, m)
	for q in 3:
		await t.do(p, m, "ask%d" % q)
		await p.press_card("kind" if q == 2 else "true")
		await p.frames(6)
	t._gate("DV7", str(m._asked) == "[1, 1, 2]" and m._bell > 0.0, "three answers are given, and the bell is not far", str(m._asked))
	await p.walk_keys(m.bank(), 0.8, 30.0)
	await t.until(p, func() -> bool: return m.ended() != 0, 60.0)


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	var h: Node3D = m.get_thing("house0")
	if h == null:
		return false
	var inn := h.global_transform * Vector3(0.6, m.FOOTING + 0.1, 0.3)       # in at the open door, and a floor to stand on
	var out := h.global_transform * Vector3(-0.5, m.FOOTING, 3.2)
	var side := signf(m.local(out).x)
	for by: Array in [[[side * 14.5, 11.0], [side * 14.5, m.local(out).y]], [[-side * 14.5, 11.0], [-side * 14.5, -14.5], [side * 14.5, -14.5], [side * 14.5, m.local(out).y]]]:
		for w: Array in by:                                   # round the outside: straight on, the boards lead him up into the loft
			await p.walk_keys(m.at(float(w[0]), float(w[1])), 1.0, 25.0)
		await p.walk_keys(out, 0.4, 20.0)
		if m.flat(m.me(), out) < 0.8:
			break
		print("    to the door: he is at %s, it is at %s" % [m.local(m.me()), m.local(out)])
	await p.walk_keys(h.global_transform * Vector3(-0.5, m.FOOTING + 0.1, 1.4), 0.35, 12.0)
	await p.walk_keys(inn, 0.35, 12.0)
	var a: Vector3 = p.v.player_actor.global_position
	var g := inn.y - 0.1
	var ray := PhysicsRayQueryParameters3D.create(Vector3(inn.x, g + 0.3, inn.z), Vector3(inn.x, g + 1.9, inn.z), 1)      # room for a man (`foot` looks from above the ceiling)
	ray.exclude = [(p.v.player_actor as CollisionObject3D).get_rid()] if p.v.player_actor is CollisionObject3D else []
	var room: bool = p.v.player_actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	t._gate("DV9", m.flat(a, inn) < 0.6 and absf(a.y - g) < 0.3 and room, "one can go into the house that stayed, and stand in it", "he is %.1f m from its middle, %.2f over its floor" % [m.flat(a, inn), a.y - g])
	return m.has_thing("light0") and not m.has_thing("table") and m.spots().is_empty()
