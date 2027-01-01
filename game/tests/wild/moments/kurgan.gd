extends RefCounted
## He held a second horse for me: the face washed and the first stone found by day; by night he gets up, leaves a stone out and it does not
## count, gets down and it is broken off; a load, and the lord comes out again; then all nine, and he lets the lord be home first.
const END := "beaten"
const HOUR := 10.0


## Along the ground or in the saddle: some seconds without coming nearer and he goes round.
static func _to(p: Variant, to: Vector3, stop := 5.0) -> bool:
	for i in 5:
		if await p.walk_keys(to, stop, 60.0, true) <= stop + 0.5:
			return true
		var q: Vector3 = p.v.player_actor.global_position
		var aside := (to - q).normalized().rotated(Vector3.UP, 1.2 if i % 2 == 0 else -1.2) * 14.0
		await p.walk_keys(q + aside, 2.0, 6.0)
	return false


static func _meet(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await _to(p, m.goal(), 2.5)
	return await t.until(p, func() -> bool: return m.mode == m.MEET, 25.0)


static func _up(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.do(p, m, "speak")
	await p.press_card("ride")
	await p.frames(100)
	return m.mode == m.RACE


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for i in 3:
		await t.do(p, m, "wash")
	t._gate("KU1", m.num("seen") == 1 and m._pts.size() == 10 and m.lies("stones").size() == 9, "washed three times she has a face, and looks at the first of nine stones", "%s m out" % str(range(9).map(func(i: int) -> int: return m.num("s%d" % i))))
	await _to(p, m._pts[0], 2.0)
	await t.do(p, m, "stone")
	await p.press_card("leave")
	await p.close_all()
	await t.to_hour(p, 21.5)
	var met := await _meet(t, p, m)
	var rode := await _up(t, p, m)
	var lent: bool = t.has_method("step") or p.v.player_actor.carrier == m._lent and m._lent != null
	await _to(p, m._pts[1])
	t._gate("KU2", met and rode and lent and m.next == 0 and m._wrong == 1, "he is lent a horse; a stone left out, and the next does not count", "next %d" % m.next)
	await _to(p, m._pts[0])
	var one: int = m.next
	await p.key("E")
	await p.frames(20)
	var down: bool = t.has_method("step") or p.v.player_actor.carrier == null and p.v.player_actor.collision_layer != 0
	t._gate("KU3", one == 1 and m.mode != m.RACE and down and m.ended() == 0, "he gets down: broken off, and he has his own feet again")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _meet(t, p, m)
	await _up(t, p, m)
	await _to(p, m._pts[0])


## The nine, and whoever waits for a hand.
static func _round(p: Variant, t: Variant, m: PlaceMoment) -> void:
	for i in 9:
		if m.mode != m.RACE:
			return
		if m._halt >= 0 and m.next > m._halt:            # the empty horse waits for a hand
			await _to(p, m.lord_at(m.lord_s), 4.0)
			await p.key("E")
		if i == 8:                                        # he is a guest
			await t.until(p, func() -> bool: return m.lord_home or m._halt >= 0, 120.0)
		await _to(p, m._pts[i])
	for i in 2:
		if m._halt >= 0:
			await _to(p, m.lord_at(m.lord_s), 4.0)
			await p.key("E")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var a: Node3D = p.v.player_actor
	var feet: bool = t.has_method("step") or a.get(&"carrier") == null and int(a.get(&"collision_layer")) != 0
	t._gate("KU4", feet and m._lent == null and m.mode in [m.WAIT, m.COMES, m.MEET] and m.next == 0 and m.num("found") == 1, "a load in the middle of the ride: on his feet, the horse gone, and the night begins again")
	await _meet(t, p, m)
	for night in 3:                                       # on bad ground a ride may end late: the next one is less strict
		await _up(t, p, m)
		await _round(p, t, m)
		if m.next == 9:
			break
		print("    ride %d: %d stones, %s" % [night + 1, m.next, "over" if m.mode != m.RACE else "still riding"])
		await t.until(p, func() -> bool: return m.mode != m.RACE, 260.0)
		await t.to_hour(p, 21.5)
		await _meet(t, p, m)
	t._gate("KU5", m.next == 9, "all nine, in their order", "next %d, the lord %s, %.0f s" % [m.next, "home" if m.lord_home else "at %.0f m" % m.lord_s, m.time - m.began])
	await t.until(p, func() -> bool: return m.lord_home, 60.0)
	await _to(p, m.goal(), 3.0)
	await t.until(p, func() -> bool: return m.ended() != 0, 3.0)


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	var there: bool = m.has_thing("saddle") and m.lies("stones").size() == 9 and m.host_rows("lord").is_empty() and "mo_seen" in PlaceMoments.body_marks(m.kind, m.state())
	if t.has_method("step"):                              # on the stage the other end too: the grey comes to whoever won on her
		m.next = 9
		m.lord_home = false
		var won: bool = m.outcome() == "won"
		m.put("end", 1)
		m.again()
		await t.to_hour(p, 23.0)
		await p.walk_keys(m.at(0.0, 17.0), 0.5, 40.0)
		await p.frames(600)
		var r: Dictionary = m.host_rows("grey")[0]
		t._gate("KU6", won and bool(r["shown"]) and m.flat(r["pos"], m.me()) < 3.4, "whoever is home before the lord has won, and by night the grey comes down to him", "%.1f m off" % m.flat(r["pos"], m.me()))
		m.put("end", 2)
		m.again()
	else:
		await p.frames(2)
	return there
