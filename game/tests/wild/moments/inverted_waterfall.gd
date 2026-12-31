extends RefCounted
## Ballast. With four stones he stands; with fewer he hangs the higher. At the wrong height, and at the right one with his back to it, there is
## nothing to take. Without a stone in his arms he is not stuck: they come by, and each he catches lets him down.
const END := "one"
const HOUR := 10.0


static func _in(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	if not m._aloft:
		await t.do(p, m, "take")
	return m._aloft


static func _look(p: Variant, m: PlaceMoment, a: float) -> void:
	p.look_at(m.me() + Vector3(sin(a), 0.0, cos(a)) * 5.0)
	await p.frames(2)


## Lets go of stones, looking away from what hangs there and from what floats by, until he is so high.
static func _up_to(t: Variant, p: Variant, m: PlaceMoment, stage: int) -> void:
	for tries in 40:
		if m.stage() >= stage:
			break
		await _look(p, m, m.goal_yaw() + PI)
		if t.spot_of(m, "drop").is_empty():
			await p.frames(10)
			continue
		await p.key("E")
	await t.until(p, func() -> bool: return m.settled(), 8.0)


static func _catch(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	var had: int = m.stones
	for tries in 400:
		if m.stones > had:
			return true
		if m._float >= 0.0:
			await _look(p, m, m._float_a)
			if not t.spot_of(m, "catch").is_empty():
				await p.key("E")
				continue
		await p.frames(6)
	return false


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var first: Vector3 = m.spots()[0]["at"]
	t._gate("IW0", m.flat(first, m.spot()) >= 3.5, "the place's own card can be opened: the first thing to do lies aside from its spot", "%.1f m" % m.flat(first, m.spot()))
	await t.do(p, m, "look")
	await p.close_all()
	var goal: int = m.goal_stage()
	var in_it := await _in(t, p, m)
	await _look(p, m, m.goal_yaw())
	var low: bool = t.spot_of(m, "reach").is_empty()
	await _up_to(t, p, m, goal)
	var at_h: float = m.me().y - m._base.y
	await _look(p, m, m.goal_yaw() + PI)
	var back: bool = t.spot_of(m, "reach").is_empty()
	await _up_to(t, p, m, m.FULL)
	await _look(p, m, m.goal_yaw())
	var high: bool = t.spot_of(m, "reach").is_empty()
	t._gate("IW1", in_it and low and back and high and m.num("got") == 0 and absf(at_h - float(goal) * m._stage_m) < 0.4, "too low, too high, and at the height with his back to it there is nothing to take", "%.1f m up at the thing, %.1f m at the top; said %s" % [at_h, m.me().y - m._base.y, str(m.pm.said.slice(-1))])
	var all := true
	var n := 0
	while m.stones < m.FULL and all:                              # not a stone left, and down he gets all the same
		all = await _catch(t, p, m)
		n += 1
	await t.until(p, func() -> bool: return m.settled(), 12.0)
	t._gate("IW2", all and n == m.FULL and m.stones == m.FULL and m.me().y - m._base.y < 0.4, "with no stone left he is not stuck: he catches them as they come, and stands again", "%d caught" % n)
	if p.v.player_actor is RigActor:
		await p.walk_keys(m.bank(), 0.6, 8.0)                    # he wades out
	else:
		m._leave()
		m.again()
	await p.frames(30)
	if not p.v.player_actor is RigActor:
		await _borne(t, m)
	t._gate("IW3", not m._aloft and m.flat(m.me(), m._base) > 1.5 and absf(m.me().y - m.foot(m.me()).y) < 0.3, "out of the water he stands on the bank")


## What bears him, with a body of flesh in it: when the moment is gone it lets him down to the bank and never drops him; set down somewhere
## else (a load) he is let go of at once; what a save writes is the bank.
static func _borne(t: Variant, m: PlaceMoment) -> void:
	var mat := StandardMaterial3D.new()
	var how_: Array[String] = []
	for why: String in ["gone", "dead", "load"]:
		var home: Vector3 = m.bank() + Vector3(0.0, 0.05, 0.0)
		var up: Vector3 = m._base + Vector3(0.0, 5.0, 0.0)
		var a: RigActor = RigWorld.spawn_actor(t.root, up, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
		a.standalone = false
		var own := Node3D.new()
		t.root.add_child(own)
		var lift: Node = m.Lift.new()
		lift.owner_node = own
		lift.rider = a
		lift.home = home
		lift.at = up
		t.root.add_child(lift)
		a.carrier = lift
		for i in 20:
			a.tick(1.0 / 60.0)
		if a.global_position.distance_to(up) > 0.05 or a.stand_place().distance_to(home) > 0.01:
			how_.append(why + ": he does not hang there, or a save would leave him in the air")
		match why:
			"gone":
				own.free()
			"dead":
				a.dead = true
			"load":
				a.global_position = home + Vector3(0.0, 0.0, 4.0)
		var fast := 0.0
		for i in 400:
			var was: float = a.global_position.y
			a.tick(1.0 / 60.0)
			if a.carrier == null:
				break
			fast = maxf(fast, was - a.global_position.y)
		var want: Vector3 = home if why != "load" else home + Vector3(0.0, 0.0, 4.0)
		if a.carrier != null or a.global_position.distance_to(want) > 0.3 or fast > 0.06:
			how_.append("%s: carrier %s, %.2f m off, %.3f m a frame" % [why, a.carrier, a.global_position.distance_to(want), fast])
		a.queue_free()
		if is_instance_valid(own):
			own.queue_free()
	t._gate("IW6", how_.is_empty(), "whatever takes the moment away, he is let down to the bank and not dropped", str(how_))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _in(t, p, m)
	await _up_to(t, p, m, 2)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.until(p, func() -> bool: return p.v.player_actor.get(&"carrier") == null, 10.0)
	t._gate("IW4", not m._aloft and m.me().y - m.foot(m.me()).y < 0.6, "a load out of the air leaves him on the ground", "%.2f m over it" % (m.me().y - m.foot(m.me()).y))
	await _in(t, p, m)
	await _up_to(t, p, m, m.goal_stage())
	await _look(p, m, m.goal_yaw())
	var there: bool = not t.spot_of(m, "reach").is_empty()
	await p.key("E")
	var from: float = m.me().y
	var since: float = m.time                                    # by the game's own time: a slow machine makes a second out of three frames
	await p.frames(12)
	var mps: float = (from - m.me().y) / maxf(m.time - since, 0.01)
	var slow: bool = mps < 1.4
	await t.until(p, func() -> bool: return "one" in p.card_ids(), 20.0)
	t._gate("IW5", there and m.num("got") == 1 and slow and not m._aloft, "level with it and looking at it he has it, and is let down at a walk", "%.2f m a second; there %s, got %d, borne %s" % [mps, there, m.num("got"), m._aloft])
	await p.close_all()
	await t.until(p, func() -> bool: return p.v.player_actor.get(&"carrier") == null, 10.0)
	await t.do(p, m, "answer")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("basket") and not m.has_thing("pile")


## What it looks like while it goes on (tools/moment_shots.gd, play=1).
static func pictures(t: Variant, p: Variant, m: PlaceMoment, name: String) -> void:
	m.put("met", 1)
	await t.snap(m, name + "_bank", m.bank() + Vector3(0.6, 1.8, -3.0).rotated(Vector3.UP, m.in_yaw()), m._base + Vector3(0.0, 1.6, 0.0))
	await _in(t, p, m)
	await _look(p, m, m.in_yaw())
	await t.snap(m, name + "_in")
	await _up_to(t, p, m, 1)
	await t.until(p, func() -> bool: return m._float >= 0.0 and m.time - m._float > 2.0, 12.0)
	await _look(p, m, m._float_a)
	await t.snap(m, name + "_stone")
	await _up_to(t, p, m, m.goal_stage())
	await _look(p, m, m.goal_yaw())
	await t.snap(m, name + "_there")
	await t.snap(m, name + "_near", m.goal_at() - Vector3(sin(m.goal_yaw()), -0.2, cos(m.goal_yaw())) * 2.2, m.goal_at())
	await t.snap(m, name + "_from_below", m.bank() + Vector3(1.5, 1.7, -2.0).rotated(Vector3.UP, m.in_yaw()), m.goal_at())
