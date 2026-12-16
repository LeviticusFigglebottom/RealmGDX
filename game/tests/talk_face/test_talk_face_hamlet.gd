extends SceneTree
## talk-face gate in the real HamletDemo (headless, live clock): a hamlet resident stops, faces the player while
## talking, and goes back to their schedule afterwards (docs/slice/talk-face/README.md). The hold is
## HamletNpcActor.external_hold; HamletTalk commands the held body (stand, look at the player).
##   H1  a walking resident stops within STOP_FRAMES physics frames of the talk opening (the body brakes, as a walker
##       does: under STOP_SPEED by then, standing still a few frames later, under 15 cm of slide)
##   H2  they turn smoothly (no snap) and face the player within FACE_DEG after FACE_S seconds
##   H3  they stay put while the panel is open (HOLD_S seconds, under 5 cm)
##   H4  after the panel shuts they go back to their schedule within RESUME_FRAMES: walking again from where they
##       stood (no step longer than a stride: the schedule's clock lags by the time held and catches up, instead of
##       snapping them to where the hour would have them)
##   H5  per player slot: slot 1 holds a second resident facing that player; closing slot 0 lets only its own go
##   H6  zero script errors and zero orphan nodes after teardown
##   godot --headless --path game --script res://tests/talk_face/test_talk_face_hamlet.gd

const HAMLET_SCENE := "res://scenes/hamlet/hamlet_demo.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const U := preload("res://people/tests/t_util.gd")
const STOP_FRAMES := 20           # physics frames (a third of a second) to come under STOP_SPEED: the body's own foot-plant braking
const STOP_SPEED := 0.1
const RESUME_FRAMES := 20
const FACE_S := 1.5
const FACE_DEG := 10.0
const HOLD_S := 2.0

var _log: Logger = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


## `s` seconds of game time: the residents tick on physics frames, so count those (a loaded machine runs fewer of them
## per wall-clock second).
func _seconds(s: float) -> void:
	for _i in _ticks(s):
		await physics_frame


static func _ticks(s: float) -> int:
	return int(ceil(s * float(Engine.physics_ticks_per_second)))


static func _flat_speed(n: HamletNpcActor) -> float:
	return Vector2(n.velocity.x, n.velocity.z).length()


## A resident walking (not seated, not held), away from `away_from`, who is the one the interact key would pick from
## the spot beside them (no other resident nearer).
func _walker(actors: Array, skip: Array, away_from: Vector3, apart: float, talk: ResidentTalk = null) -> HamletNpcActor:
	for a_v: Variant in actors:
		var n := a_v as HamletNpcActor
		if n == null or not n.is_visible_in_tree() or n in skip or not n.external_hold.is_empty() or n.sitting != &"":
			continue
		if away_from != Vector3.INF and n.global_position.distance_to(away_from) < apart:
			continue
		if _flat_speed(n) <= 0.5 or n.make_way_active:
			continue
		if talk != null:
			var f := Vector3(sin(n.rotation.y), 0.0, cos(n.rotation.y))
			var at := n.global_position + Vector3(f.z, 0.0, -f.x) * 1.8
			if String(talk.nearest(at, n.global_position - at).get("key", "")) != String(n.name):
				continue
		return n
	return null


## Stands `body` 1.8 m to the walker's right, facing it (they must turn about a quarter).
static func _stand_beside(body: RigActor, n: HamletNpcActor) -> void:
	var f := Vector3(sin(n.rotation.y), 0.0, cos(n.rotation.y))
	var at := n.global_position + Vector3(f.z, 0.0, -f.x) * 1.8
	body.global_position = at + Vector3(0.0, 0.05, 0.0)
	body.velocity = Vector3.ZERO
	body.face_yaw = atan2(n.global_position.x - at.x, n.global_position.z - at.z)


static func _face_err_deg(n: HamletNpcActor, p: Vector3) -> float:
	return rad_to_deg(absf(angle_difference(n.rotation.y, ResidentTalk.yaw_toward(n.global_position, p))))


func _run() -> void:
	var u = U.new("talk_face_hamlet")
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var hd: Node = (load(HAMLET_SCENE) as PackedScene).instantiate()
	hd.set(&"build_visual_meshes", false)
	root.add_child(hd)
	await _frames(12)
	var talk := HamletTalk.of(hd)
	var actors: Array = hd.get(&"npc_actors")
	var pa: RigActor = hd.get(&"player_actor")
	u.check(bool(hd.get(&"live_clock")) and actors.size() > 0, "setup the hamlet runs its live clock with residents", actors.size())

	# ---- H1: a walking resident stops.
	var n: HamletNpcActor = null
	for _i in 300:
		n = _walker(actors, [], Vector3.INF, 0.0, talk)
		if n != null:
			break
		await _frames(1)
	u.check(n != null, "setup a resident is walking", n.name if n != null else "")
	if n == null:
		quit(u.finish())
		return
	_stand_beside(pa, n)
	var start_err := _face_err_deg(n, pa.global_position)
	var opened := talk.interact_from_player()
	var opened_at := n.global_position
	var stop_frame := -1
	var last := n.global_position
	for f in STOP_FRAMES + 30:
		await physics_frame
		var moved := Vector2(n.global_position.x - last.x, n.global_position.z - last.z).length()
		if stop_frame < 0 and _flat_speed(n) < STOP_SPEED:
			stop_frame = f + 1
		last = n.global_position
	print("  talking to %s (%s; start %.0f deg off)" % [n.name, String(talk.last_response.get("speaker", "")), start_err])
	u.check(opened and talk.is_open() and talk.held_key == String(n.name) and n.external_hold.has("talk:0"),
		"H1 the talk opens on the walking resident and holds them (external_hold)", [talk.talking_key, talk.held_key])
	var slide := Vector2(n.global_position.x - opened_at.x, n.global_position.z - opened_at.z).length()
	u.check(stop_frame >= 1 and stop_frame <= STOP_FRAMES and slide < 0.15 and _flat_speed(n) == 0.0,
		"H1 a walking resident stops within %d frames of the talk opening (under %.1f m/s; a foot-plant stop, then still)" % [STOP_FRAMES, STOP_SPEED],
		"under %.1f m/s on frame %d, slid %.3f m, speed now %.3f" % [STOP_SPEED, stop_frame, slide, _flat_speed(n)])

	# ---- H2: a smooth turn.
	var yaw_prev := n.rotation.y
	var first_step := -1.0
	var max_step := 0.0
	for _i in _ticks(FACE_S):
		await physics_frame
		var step := absf(angle_difference(yaw_prev, n.rotation.y))
		if first_step < 0.0:
			first_step = step
		max_step = maxf(max_step, step)
		yaw_prev = n.rotation.y
	var p0 := pa.global_position
	var err := _face_err_deg(n, p0)
	u.check(start_err > 45.0 and max_step < deg_to_rad(start_err) * 0.25, "H2 the turn is smooth (no frame turns more than a quarter of it)",
		"start %.0f deg, largest step %.1f deg" % [start_err, rad_to_deg(max_step)])
	u.check(err <= FACE_DEG, "H2 the resident faces the player within %.0f deg after %.1f s" % [FACE_DEG, FACE_S], "%.2f deg" % err)

	# ---- H3: stays put.
	var held_at := n.global_position
	var max_off := 0.0
	var max_err := 0.0
	for _i in _ticks(HOLD_S):
		await physics_frame
		max_off = maxf(max_off, Vector2(n.global_position.x - held_at.x, n.global_position.z - held_at.z).length())
		max_err = maxf(max_err, _face_err_deg(n, pa.global_position))
	u.check(talk.is_open() and max_off < 0.05 and max_err <= FACE_DEG and n.hold_lag > 0.0,
		"H3 the resident stays put, facing the player, while the panel is open (%.1f s); their schedule clock waits" % HOLD_S,
		"moved %.3f m, worst facing %.1f deg, lag %.5f day" % [max_off, max_err, n.hold_lag])

	# ---- H4: resumes from where they stood.
	var stood := n.global_position
	var lag_at_close := n.hold_lag
	talk.close()
	var resume_frame := -1
	var max_jump := 0.0
	last = n.global_position
	for f in RESUME_FRAMES + 40:
		await physics_frame
		var step := n.global_position.distance_to(last)
		max_jump = maxf(max_jump, step)
		if resume_frame < 0 and _flat_speed(n) > 0.3 and step > 0.002:
			resume_frame = f + 1
		last = n.global_position
	u.check(not talk.is_open() and talk.held_key == "" and n.external_hold.is_empty(), "H4 the panel shut lets the resident go (hold released)")
	u.check(resume_frame >= 1 and resume_frame <= RESUME_FRAMES and max_jump < 0.25 and n.hold_lag < lag_at_close,
		"H4 they walk on within %d frames from where they stood (no snap); the lag catches up" % RESUME_FRAMES,
		"moving on frame %d, largest step %.3f m, %.2f m from where they stood, lag %.5f -> %.5f" % [resume_frame, max_jump,
			stood.distance_to(n.global_position), lag_at_close, n.hold_lag])

	# ---- H5: per player slot.
	var p1 := RigActor.new()
	p1.name = "TalkFaceSlot1"
	p1.slot = 1
	(hd.get(&"world") as Node).add_child(p1)
	(hd.get(&"world").get(&"players") as Array).append(p1)
	var talk1 := HamletTalk.new()
	talk1.name = "HamletTalkSlot1"
	talk1.host = hd
	hd.add_child(talk1)
	talk1.mount(1, null, null, String(hd.get(&"active_culture_id")))
	talk1.store = talk.store
	talk1.dialogue = talk.dialogue
	talk1.player_person = int(talk.store.call(&"player_join", 1, "the second wayfarer", {"location": talk.store.get(&"venue")}))
	var m0: HamletNpcActor = null
	var m1: HamletNpcActor = null
	for _i in 300:
		m0 = _walker(actors, [], Vector3.INF, 0.0, talk)
		m1 = _walker(actors, [m0], m0.global_position, 8.0, talk1) if m0 != null else null
		if m0 != null and m1 != null:
			break
		await _frames(1)
	u.check(m0 != null and m1 != null, "setup two residents walking apart", [m0.name if m0 != null else "", m1.name if m1 != null else ""])
	if m0 != null and m1 != null:
		_stand_beside(pa, m0)
		_stand_beside(p1, m1)
		var o0 := talk.interact_from_player()
		var o1 := talk1.try_interact(p1.global_position, Vector3(sin(p1.face_yaw), 0.0, cos(p1.face_yaw)))
		await _seconds(FACE_S)
		var e0 := _face_err_deg(m0, pa.global_position)
		var e1 := _face_err_deg(m1, p1.global_position)
		u.check(o0 and o1 and talk.held_key == String(m0.name) and talk1.held_key == String(m1.name) and e0 <= FACE_DEG and e1 <= FACE_DEG
			and m1.external_hold.has("talk:1") and not m1.external_hold.has("talk:0"),
			"H5 two players talk to two residents: each is held and faces their own player", "%.1f / %.1f deg" % [e0, e1])
		talk.close()
		await _frames(2)
		u.check(m0.external_hold.is_empty() and m1.external_hold.has("talk:1") and talk1.is_open(),
			"H5 closing slot 0 lets only slot 0's resident go; slot 1's stays held")
		talk1.close()
		await _frames(2)
		u.check(m1.external_hold.is_empty(), "H5 closing slot 1 lets slot 1's resident go")
	(hd.get(&"world").get(&"players") as Array).erase(p1)
	p1.queue_free()
	talk1.queue_free()
	await _frames(2)

	# ---- H6: teardown.
	root.remove_child(hd)
	hd.free()
	for _i in 6:
		await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	var errs := _log.call(&"error_count") as int
	u.check(errs == 0 and orphans <= 0, "H6 zero script errors and zero orphan nodes after teardown",
		"errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	quit(u.finish())
