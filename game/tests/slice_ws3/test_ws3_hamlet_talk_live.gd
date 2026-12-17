extends SceneTree
## WS3 gate in the real HamletDemo (headless): the hamlet binds its own people and its residents can be talked to.
##   H1  the hamlet's people are bound: one Person per drawn resident, real names (no "House 3 Head")
##   H2  the interact key in front of a resident opens the S09 DialoguePanel on the hamlet's WorldHudOrchestrator
##   H3  a topic answers, two residents' first lines differ, the close key ends it and gives the keys back
##   H4  zero script errors and zero orphan nodes after teardown
##   godot --headless --path game --script res://tests/slice_ws3/test_ws3_hamlet_talk_live.gd

const HAMLET_SCENE := "res://scenes/hamlet/hamlet_demo.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const U := preload("res://people/tests/t_util.gd")

var _log: Logger = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _interact(hd: Node) -> void:
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	hd.call(&"_unhandled_input", ev)


## Stands the player 1.4 m in front of `npc`, facing it.
func _face(hd: Node, npc: Node3D) -> void:
	var pa: RigActor = hd.get(&"player_actor")
	var fwd := -npc.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var at := npc.global_position + fwd * 1.4
	pa.global_position = at + Vector3(0.0, 0.05, 0.0)
	pa.velocity = Vector3.ZERO
	pa.face_yaw = atan2(npc.global_position.x - at.x, npc.global_position.z - at.z)


func _run() -> void:
	var u = U.new("ws3_hamlet_talk_live")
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
	var st: Object = talk.store
	var named := 0
	var house := 0
	for a: Variant in actors:
		var id := int(st.call(&"person_by_key", StringName(String((a as Object).get(&"resident").get("resident_id", "")))))
		if id != 0:
			named += 1
			if String(st.call(&"display_name", id)).begins_with("House"):
				house += 1
	u.check(actors.size() > 0 and named == actors.size() and house == 0, "H1 the hamlet binds its own people (one per resident, real names)",
		"%d residents, %d people, %d 'House' names" % [actors.size(), named, house])
	# H2: walk up to a resident and press the key.
	var whud: WorldHudOrchestrator = hd.get(&"world_hud")
	var firsts: Array = []
	var opened := 0
	for a: Variant in actors:
		if firsts.size() >= 2:
			break
		var npc := a as Node3D
		if not npc.is_visible_in_tree():
			continue
		_face(hd, npc)
		await _frames(1)
		_face(hd, npc)
		if talk.nearest(npc.global_position + Vector3(0.0, 0.0, 0.0), Vector3.ZERO).is_empty():
			continue
		_interact(hd)
		await _frames(2)
		if not talk.is_open():
			# A station nearer than the resident took the key (the nearer thing wins): close its card, try the next.
			var hs: Variant = hd.get(&"hamlet_stations")
			if hs != null and is_instance_valid(hs) and bool((hs as Object).call(&"is_modal_open")):
				(hs as Object).call(&"close_modal", true)
				await _frames(2)
			continue
		opened += 1
		var r: Dictionary = talk.last_response
		firsts.append({"speaker": String(r.get("speaker", "")), "lines": (r.get("lines", []) as Array).map(func(l): return String(l.text)),
			"dialogue_open": whud != null and whud.is_dialogue_open(), "ctrl_off": not bool((hd.get(&"player_ctrl") as Object).get(&"input_enabled"))})
		print("  %s: %s" % [firsts[-1].speaker, str(firsts[-1].lines)])
		if firsts.size() == 1:
			var r2 := talk.choose("topic:smalltalk")
			u.check(not (r2.get("lines", []) as Array).is_empty() and talk.is_open(), "H3 a topic answers in the hamlet",
				(r2.get("lines", []) as Array).map(func(l): return l.text))
		var close_ev := InputEventAction.new()
		close_ev.action = &"dialogue_close"
		close_ev.pressed = true
		talk.panel._unhandled_input(close_ev)
		for _i in 30:
			await create_timer(0.1).timeout
			if not talk.is_open():
				break
		await _frames(2)
		firsts[-1]["closed"] = not talk.is_open() and (whud == null or not whud.is_dialogue_open()) and bool((hd.get(&"player_ctrl") as Object).get(&"input_enabled"))
	u.check(opened >= 1 and bool(firsts[0].dialogue_open) and bool(firsts[0].ctrl_off),
		"H2 the interact key in front of a resident opens the talk panel on the hamlet's HUD orchestrator", firsts[0].speaker if opened > 0 else "")
	u.check(firsts.size() == 2 and str(firsts[0].lines) != str(firsts[1].lines) and firsts.all(func(f): return bool(f.closed))
		and firsts.all(func(f): return not (f.lines as Array).has("*Fidgets*")),
		"H3 two residents' first lines differ, each with a quirk tic of their own; the close key ends the talk and gives the keys back",
		firsts.map(func(f): return f.speaker))
	root.remove_child(hd)
	hd.free()
	for _i in 6:
		await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	var errs := _log.call(&"error_count") as int
	u.check(errs == 0 and orphans <= 0, "H4 zero script errors and zero orphan nodes after teardown",
		"errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	quit(u.finish())
