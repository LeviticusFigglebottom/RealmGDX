extends SceneTree
## talk-face gate in the real LivingValley (headless): a resident stops, faces the player while talking, and goes
## back to their schedule afterwards (docs/slice/talk-face/README.md). The hold is ValleyResidents.external_hold;
## ValleyTalk writes the held body's facing.
##   V1  a walking resident stops within STOP_FRAMES of the talk opening (speed 0, no movement)
##   V2  they turn smoothly (no frame turns more than FACE_TURN_RAD_S * dt) and face the player within FACE_DEG
##       after FACE_S seconds
##   V3  they stay put while the panel is open (HOLD_S seconds, under 2 cm)
##   V4  after the panel shuts they go back to their schedule within RESUME_FRAMES: walking again, from where they
##       stood (no step longer than a stride), closer to their next waypoint
##   V5  per player slot: slot 1 (a second player body) holds a second resident facing that player while slot 0
##       holds its own; closing slot 0 lets only slot 0's resident go
##   V6  two slots talking to one resident share the hold: it ends only when both have closed
##   V7  zero script errors and zero orphan nodes after teardown
##   godot --headless --path game --script res://tests/talk_face/test_talk_face_valley.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const U := preload("res://people/tests/t_util.gd")
const STOP_FRAMES := 3
const RESUME_FRAMES := 10
const FACE_S := 1.5
const FACE_DEG := 10.0
const HOLD_S := 2.0

var _log: Logger = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _stand(lv: LivingValley, body: Node3D, at: Vector3, look_at: Vector3) -> void:
	var y := float(lv.world.landscape.ground_y_at(at.x, at.z)) + 0.1
	body.global_position = Vector3(at.x, y, at.z)
	if body is CharacterBody3D:
		(body as CharacterBody3D).velocity = Vector3.ZERO
	body.set(&"face_yaw", atan2(look_at.x - at.x, look_at.z - at.z))


## A resident walking a long way, out of doors, with no other resident within `apart` of `away_from`.
func _walker(res: ValleyResidents, skip: Array, away_from: Vector3, apart: float) -> ValleyResidents.Agent:
	var best: ValleyResidents.Agent = null
	var best_left := 0.0
	for a: ValleyResidents.Agent in res.agents:
		if a.phase != ValleyResidents.PH_WALK or a.key in skip or res.external_hold.has(a.eid):
			continue
		if a.speed_now < 0.5:
			continue                     # only just setting off: people ease into their walk (ai/path_walk.gd)
		if away_from != Vector3.INF and a.pos.distance_to(away_from) < apart:
			continue
		var spot := _beside(a)               # the talk goes to whoever is nearest the player: nobody else may be
		if res.agents.any(func(o: ValleyResidents.Agent) -> bool:
				return o != a and (o.phase == ValleyResidents.PH_WALK or o.phase == ValleyResidents.PH_AT) and o.pos.distance_to(spot) < 2.5):
			continue
		var left := 0.0
		var here := Vector2(a.pos.x, a.pos.z)
		for i in range(a.path_i, a.path.size()):
			left += here.distance_to(a.path[i])
			here = a.path[i]
		if left > best_left and left > 8.0:
			best_left = left
			best = a
	return best


## The spot 1.8 m to the walker's right, where a player stands facing them (they must turn about a quarter).
static func _beside(a: ValleyResidents.Agent) -> Vector3:
	var f := Vector3(sin(a.yaw), 0.0, cos(a.yaw))
	return a.pos + Vector3(f.z, 0.0, -f.x) * 1.8


static func _face_err_deg(a: ValleyResidents.Agent, p: Vector3) -> float:
	return rad_to_deg(absf(angle_difference(a.yaw, ResidentTalk.yaw_toward(a.pos, p))))


static func _next_wp_dist(a: ValleyResidents.Agent) -> float:
	if a.path_i >= a.path.size():
		return Vector2(a.pos.x, a.pos.z).distance_to(a.target)
	return Vector2(a.pos.x, a.pos.z).distance_to(a.path[a.path_i])


func _close(t: ResidentTalk) -> void:
	t.close()
	await _settle(1)


func _run() -> void:
	var u = U.new("talk_face_valley")
	_log = _Log.new()
	OS.add_logger(_log)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var tmp := OS.get_user_data_dir().path_join("talk_face_valley_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(8)
	var talk := ValleyTalk.of(lv)
	var res := talk._residents()
	u.check(res != null, "setup the valley's residents are up")
	if res == null:
		quit(u.finish())
		return

	# ---- V1: a walking resident stops when the talk opens.
	var a: ValleyResidents.Agent = null
	for _i in 1200:
		a = _walker(res, [], Vector3.INF, 0.0)
		if a != null:
			break
		await _settle(1)
	u.check(a != null, "setup a resident is walking a long way", a.key if a != null else "")
	if a == null:
		quit(u.finish())
		return
	var before := a.pos
	await _settle(2)
	var walked := a.pos.distance_to(before)
	_stand(lv, lv.player_actor, _beside(a), a.pos)
	var start_err := _face_err_deg(a, lv.player_actor.global_position)
	var opened := talk.interact_from_player()
	var p0 := lv.player_actor.global_position
	var stop_frame := -1
	var last := a.pos
	for f in STOP_FRAMES + 4:
		await process_frame
		if stop_frame < 0 and a.speed_now == 0.0 and a.pos.distance_to(last) < 0.001:
			stop_frame = f + 1
		last = a.pos
	print("  talking to %s (%s, walked %.2f m in 2 frames before; start %.0f deg off)" % [a.key, a.speaker, walked, start_err])
	u.check(opened and talk.is_open() and talk.talking_key == a.key and talk.held_key == a.key and res.external_hold.has(a.eid),
		"V1 the talk opens on the walking resident and holds them (external_hold)", [talk.talking_key, talk.held_key])
	u.check(walked > 0.005 and stop_frame >= 1 and stop_frame <= STOP_FRAMES,
		"V1 a walking resident stops within %d frames of the talk opening" % STOP_FRAMES, "stopped on frame %d" % stop_frame)

	# ---- V2: a smooth turn to face the player.
	var max_step := 0.0
	var over := 0
	var t0 := Time.get_ticks_msec()
	var yaw_prev := a.yaw
	var first_step := -1.0
	var dt_prev := lv.get_process_delta_time()
	while Time.get_ticks_msec() - t0 < int(FACE_S * 1000.0):
		await process_frame
		var step := absf(angle_difference(yaw_prev, a.yaw))
		if first_step < 0.0:
			first_step = step
		# process_frame fires before the nodes run, so the step just measured used this frame's or the last one's dt.
		var dt := lv.get_process_delta_time()
		if step > ResidentTalk.FACE_TURN_RAD_S * maxf(dt, dt_prev) + 0.001:
			over += 1
		dt_prev = dt
		max_step = maxf(max_step, step)
		yaw_prev = a.yaw
	# The player body settles on the ground after the stand (it can slide a little): face where it is now.
	p0 = lv.player_actor.global_position
	var err := _face_err_deg(a, p0)
	u.check(start_err > 45.0 and first_step < deg_to_rad(start_err) * 0.5 and over == 0,
		"V2 the turn is smooth (no frame turns faster than %.1f rad/s; not a snap)" % ResidentTalk.FACE_TURN_RAD_S,
		"start %.0f deg, first frame %.1f deg, largest step %.1f deg, %d over" % [start_err, rad_to_deg(first_step), rad_to_deg(max_step), over])
	u.check(err <= FACE_DEG, "V2 the resident faces the player within %.0f deg after %.1f s" % [FACE_DEG, FACE_S], "%.2f deg" % err)

	# ---- V3: stays put while open.
	var held_at := a.pos
	var t1 := Time.get_ticks_msec()
	var max_off := 0.0
	var max_err := 0.0
	while Time.get_ticks_msec() - t1 < int(HOLD_S * 1000.0):
		await process_frame
		max_off = maxf(max_off, a.pos.distance_to(held_at))
		max_err = maxf(max_err, _face_err_deg(a, p0))
	u.check(talk.is_open() and max_off < 0.02 and a.speed_now == 0.0 and max_err <= FACE_DEG,
		"V3 the resident stays put, facing the player, while the panel is open (%.1f s)" % HOLD_S,
		"moved %.3f m, worst facing %.1f deg" % [max_off, max_err])

	# ---- V4: resumes the schedule from where they stood.
	var wp_before := _next_wp_dist(a)
	var stood := a.pos
	talk.close()
	var resume_frame := -1
	var max_jump := 0.0
	last = a.pos
	for f in RESUME_FRAMES + 20:
		await process_frame
		max_jump = maxf(max_jump, a.pos.distance_to(last))
		if resume_frame < 0 and a.speed_now > 0.0 and a.pos.distance_to(last) > 0.0005:
			resume_frame = f + 1
		last = a.pos
	var wp_after := _next_wp_dist(a)
	u.check(not talk.is_open() and talk.held_key == "" and not res.external_hold.has(a.eid), "V4 the panel shut lets the resident go (hold released)")
	u.check(resume_frame >= 1 and resume_frame <= RESUME_FRAMES and max_jump < 0.25 and stood.distance_to(a.pos) < 3.0
		and (wp_after < wp_before or a.path_i > 0),
		"V4 they walk on within %d frames, from where they stood, toward their next waypoint (no teleport)" % RESUME_FRAMES,
		"moving on frame %d, largest step %.3f m, next waypoint %.2f -> %.2f m, phase %s" % [resume_frame, max_jump, wp_before, wp_after, a.phase])

	# ---- V5: per player slot.
	var p1 := RigActor.new()
	p1.name = "TalkFaceSlot1"
	p1.slot = 1
	lv.world.add_child(p1)
	lv.world.players.append(p1)
	var talk1 := ValleyTalk.new()
	talk1.name = "ValleyTalkSlot1"
	talk1.host = lv
	lv.add_child(talk1)
	talk1.mount(1, null, null, "hearthfolk")
	var b0: ValleyResidents.Agent = null
	var b1: ValleyResidents.Agent = null
	for _i in 1200:
		b0 = _walker(res, [], Vector3.INF, 0.0)
		b1 = _walker(res, [b0.key] if b0 != null else [], b0.pos if b0 != null else Vector3.INF, 8.0)
		if b0 != null and b1 != null:
			break
		await _settle(1)
	u.check(b0 != null and b1 != null, "setup two residents walking apart", [b0.key if b0 != null else "", b1.key if b1 != null else ""])
	if b0 != null and b1 != null:
		_stand(lv, lv.player_actor, _beside(b0), b0.pos)
		_stand(lv, p1, _beside(b1), b1.pos)
		var near1 := []
		for o: ValleyResidents.Agent in res.agents:
			if o != b1 and (o.phase == ValleyResidents.PH_WALK or o.phase == ValleyResidents.PH_AT) and o.pos.distance_to(p1.global_position) < 3.0:
				near1.append("%s %.2f m (theirs %.2f m)" % [o.key, o.pos.distance_to(p1.global_position), b1.pos.distance_to(p1.global_position)])
		var o0 := talk.interact_from_player()
		var o1 := talk1.try_interact(p1.global_position, Vector3(sin(p1.face_yaw), 0.0, cos(p1.face_yaw)))
		var q0 := lv.player_actor.global_position
		var q1 := p1.global_position
		var t2 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t2 < int(FACE_S * 1000.0):
			await process_frame
		var e0 := _face_err_deg(b0, q0)
		var e1 := _face_err_deg(b1, q1)
		u.check(o0 and o1 and talk.held_key == b0.key and talk1.held_key == b1.key and b0.speed_now == 0.0 and b1.speed_now == 0.0
			and e0 <= FACE_DEG and e1 <= FACE_DEG,
			"V5 two players talk to two residents: each is held and faces their own player", "%.1f / %.1f deg, opened %s %s, holding %s, %s; others near the second: %s" % [e0, e1, o0, o1, talk.held_key, talk1.held_key,
			str(near1)])
		await _close(talk)
		for _i in RESUME_FRAMES:
			await process_frame
		u.check(not res.external_hold.has(b0.eid) and res.external_hold.has(b1.eid) and talk1.is_open() and b1.speed_now == 0.0,
			"V5 closing slot 0 lets only slot 0's resident go; slot 1's stays held")
		await _close(talk1)
		u.check(not res.external_hold.has(b1.eid), "V5 closing slot 1 lets slot 1's resident go")

		# ---- V6: two slots, one resident.
		var c: ValleyResidents.Agent = null
		for _i in 1200:
			c = _walker(res, [], Vector3.INF, 0.0)
			if c != null:
				break
			await _settle(1)
		if c != null:
			_stand(lv, lv.player_actor, _beside(c), c.pos)
			var other := c.pos + (c.pos - _beside(c))
			_stand(lv, p1, other, c.pos)
			var s0 := talk.interact_from_player()
			var s1 := talk1.try_interact(p1.global_position, Vector3(sin(p1.face_yaw), 0.0, cos(p1.face_yaw)))
			await _settle(2)
			var both := s0 and s1 and talk.held_key == c.key and talk1.held_key == c.key
			await _close(talk)
			var still := res.external_hold.has(c.eid) and c.speed_now == 0.0
			await _close(talk1)
			u.check(both and still and not res.external_hold.has(c.eid),
				"V6 two slots talking to one resident share the hold; it ends when both have closed", [both, still])
		else:
			u.check(false, "V6 a resident walking for the shared hold")
	lv.world.players.erase(p1)
	p1.queue_free()
	talk1.queue_free()
	await _settle(2)

	# ---- V7: teardown.
	root.remove_child(lv)
	lv.free()
	for _i in 6:
		await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	var errs := _log.call(&"error_count") as int
	u.check(errs == 0 and orphans <= 0, "V7 zero script errors and zero orphan nodes after teardown",
		"errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	quit(u.finish())
