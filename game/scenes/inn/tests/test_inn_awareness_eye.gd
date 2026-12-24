extends SceneTree
## The awareness eye in the Flagon, where a purse can be lifted (InnHud; the valley's is test_awareness_eye):
##   IA1  on his feet there is none; crouched beside a patron it stands, and the patron is not counted among the eyes
##   IA2  the purse lifted with the key: it says who saw it, the deed's own witnesses
##   IA3  PLANTED FAULT: an eye that counts the robbed one is caught by IA1's own look
##   godot --headless --path game --script res://scenes/inn/tests/test_inn_awareness_eye.gd   (exit = failures)

var _p := 0
var _f := 0
var sc: Node = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _until(what: Callable, n := 400) -> bool:
	for _i in n:
		if bool(what.call()):
			return true
		await _frames(1)
	return false


## Who may see a purse lifted from `victim` now, by the witness rule itself, `skip` left out.
func _eyes(victim: int, skip: int) -> int:
	var b: Variant = sc.bubble
	var at := (b.npcs[victim] as Node3D).global_position + Vector3(0.0, 0.8, 0.0)
	return (Awareness.people(b.store, sc.pc.actor.actor_id, skip, at, b.observers(), b._los).who as Array).size()


func _run() -> void:
	root.size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	sc = load("res://scenes/inn/inn_evening.tscn").instantiate()
	sc.local_preset = "sellsword"
	root.add_child(sc)
	await _frames(16)
	while not sc.mview.stream.complete():
		await _frames(5)
	var a: RigActor = sc.pc.actor
	var eye: AwarenessEye = sc.hud._aware
	await _frames(20)
	_ok("IA1", not eye.visible, "on his feet there is no eye")
	var who := 0
	for id: int in sc.bubble.npcs:
		var n: RigActor = sc.bubble.npcs[id]
		if n.is_present() and not n.is_down() and int(sc.bubble.store.persons[id].wealth) >= 65536:
			for k in 8:
				var to := Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0))
				a.global_position = n.global_position + to * 1.1
				a.velocity = Vector3.ZERO
				sc.bubble.teleported(a)
				var look := n.global_position + Vector3(0.0, 1.2, 0.0) - a.global_position - Vector3(0.0, 1.1, 0.0)
				sc.pc.cam_yaw = atan2(-look.x, -look.z)
				sc.pc.cam_pitch = clampf(atan2(look.y, Vector2(look.x, look.z).length()), -0.6, 0.6)
				Input.action_press(&"crouch")
				await _frames(12)
				var it: Dictionary = sc.interaction()
				if String(it.get("kind", "")) == "npc" and _eyes(int(it.id), int(it.id)) > 0:
					who = int(it.id)
					break
		if who != 0:
			break
	var nm := String(sc.bubble.store.first_name(who)) if who != 0 else "?"
	var up := who != 0 and await _until(func() -> bool: return eye.visible and eye.level > 0)
	_ok("IA1", up and not eye.words().contains(nm), "crouched beside %s it stands, and does not count them" % nm, eye.words())
	_ok("IA3", who != 0 and _eyes(who, 0) > _eyes(who, who), "PLANTED: the robbed one counted would be one more pair of eyes")
	var n0: int = sc.bubble.deed_log.size()
	var ev := InputEventAction.new()
	ev.action = &"steal"
	ev.pressed = true
	root.push_input(ev)
	await _until(func() -> bool: return sc.bubble.deed_log.size() > n0)
	var wit: Array = sc.bubble.deed_log.back().witnesses if sc.bubble.deed_log.size() > n0 else [-1]
	await _until(func() -> bool: return eye.words().contains("saw"))
	_ok("IA2", eye.level == (0 if wit.is_empty() else 4) and (eye.words().begins_with("Nobody saw") if wit.is_empty() else eye.words().begins_with(String(sc.bubble.store.first_name(int(wit[0]))))),
		"the purse lifted: the deed's own witnesses", "'%s' %s" % [eye.words(), str(wit)])
	Input.action_release(&"crouch")
	print("INN AWARENESS EYE: %d passed, %d failed" % [_p, _f])
	quit(_f)
