extends SceneTree
## Real talks in the real scenes, the faces answering the words: the inn at evening and Belorgard by day. The player goes
## up to people, opens the talk as the interact key does and asks; whenever a line is meant in a mood that is still wanted
## (DialogueService's `feel`), the frame is saved with the panel's words in it: through the talk's own lens, and once each
## from the player's own first- and third-person view. Nothing is staged but who is walked up to and what is asked.
##   godot --path game --script res://rig/figure/tools/talk_moods.gd -- out=<dir> [scene=inn|valley|both] [want=joy,angry,afraid,lying,grief,sly]
## Headless it walks the same talks and prints which moods it met.

const ASK: Array[String] = ["attitude:charm", "topic:rumours", "people", "topic:self", "topic:your_deeds", "attitude:bribe", "attitude:threaten", "attitude:threaten"]

var _out := "user://talk_moods"
var _scene := "both"
var _want := PackedStringArray(["joy", "angry", "afraid", "lying", "grief", "sly", "stern", "laugh"])
var _met := {}
var _views := {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("scene="):
			_scene = a.substr(6)
		elif a.begins_with("want="):
			_want = a.substr(5).split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _seconds(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(s * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	if _headless():
		return
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg(_out.path_join(name + ".jpg"), 0.92)


func _run() -> void:
	if not _headless():
		DisplayServer.window_set_size(Vector2i(1920, 1080))
	FigureModel.enabled = true
	if _scene != "valley":
		await _inn()
	if _scene != "inn":
		await _valley()
	print("TALK MOODS met: %s; own views: %s; not met: %s" % [_met.keys(), _views.keys(), Array(_want).filter(func(m: String) -> bool: return not _all_met(m))])
	quit()


func _all_met(m: String) -> bool:
	return _met.keys().any(func(k: String) -> bool: return k.ends_with(m))


## `ask` (choice) -> response, `rig` who speaks; `own` puts the player's own camera on for one frame, `lens` the talk's back.
func _talk(where: String, name: String, ask: Callable, rig: Callable, own: Callable, lens: Callable) -> void:
	var resp: Dictionary = await ask.call("open")
	var asked: Array[String] = ["open"]
	var todo: Array[String] = ASK.duplicate()
	while true:
		await _heed(where, name, asked[-1], resp, rig, own, lens)
		if resp.is_empty() or bool(resp.get("closed", false)) or todo.is_empty():
			break
		var next: String = todo.pop_front()
		var menu: Array = resp.get("menu", [])
		if next == "people":
			var list: Dictionary = await ask.call("topic:people")
			for m: Dictionary in list.get("menu", []):
				if String(m.id).begins_with("people:"):
					resp = await ask.call(String(m.id))
					await _heed(where, name, String(m.id), resp, rig, own, lens)
			continue
		if not menu.is_empty() and not menu.any(func(m: Dictionary) -> bool: return String(m.id) == next):
			continue
		asked.append(next)
		resp = await ask.call(next)


func _heed(where: String, name: String, choice: String, resp: Dictionary, rig: Callable, own: Callable, lens: Callable) -> void:
	var before := 0.0
	for l: Dictionary in resp.get("lines", []):
		if int(l.get("who", 0)) != int(resp.get("npc", 0)):
			continue
		var feel := String(l.get("feel", ""))
		var key := "%s_%s" % [where, feel]
		if feel in _want and not _met.has(key):
			_met[key] = [name, choice, String(l.text)]
			print("TALK %s: %s, asked %s: \"%s\"" % [key, name, choice, String(l.text)])
			await _seconds(0.1 if _headless() else before + 1.1)
			var r: VoxelRig = rig.call()
			if r != null and not _headless():
				for i in 60:
					if r.face.blink < 0.05:
						break
					await process_frame
			print("  the face: %s" % (String(r._mood) if r != null else "no rig"))
			await _shot(key)
			for v: String in ["fp", "tp"]:
				if not _views.has(where + "_" + v) and r != null:
					_views[where + "_" + v] = true
					await own.call(v)
					await _shot("%s_own_%s_%s" % [where, v, feel])
					await lens.call()
		before += VoxelRig.speech_secs(String(l.text))


func _inn() -> void:
	var sc: Node = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	await _seconds(10.0 if not _headless() else 4.0)
	var b: Object = sc.bubble
	var last := [{}]
	b.dialogue_response.connect(func(_pid: int, r: Dictionary) -> void: last[0] = r)
	var me: RigActor = sc.pc.actor
	for id: int in b.npcs:
		var n: RigActor = b.npcs[id]
		if n == null or not n.visible:
			continue
		var side := Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)) * 1.3
		me.global_position = n.global_position + side + Vector3.UP * 0.05
		me.velocity = Vector3.ZERO
		me.face_yaw = atan2(-side.x, -side.z)
		await _frames(8)
		var ask := func(choice: String) -> Dictionary:
			last[0] = {}
			sc.send(&"dialogue_choice", {"npc": id, "choice": choice})
			for i in 40:
				await process_frame
				if not (last[0] as Dictionary).is_empty():
					break
			return last[0]
		var own := func(v: String) -> void:
			sc.set_process(false)                 # the scene would take the talk's lens again
			sc.panel.offset = Vector2(0, 9000)
			(sc.dialogue_cam as TalkLens).leave(sc.pc.cam)
			sc.pc.set_view(StringName(v))
			await _frames(12)
		var lens := func() -> void:
			sc.panel.offset = Vector2.ZERO
			sc.set_process(true)
			await _frames(6)
		await _talk("inn", String(b.store.first_name(id)), ask, func() -> VoxelRig: return n.rig, own, lens)
		sc.panel.close()
		await _frames(6)
		if Array(_want).all(func(m: String) -> bool: return _met.has("inn_" + m)):
			break
	sc.queue_free()
	await _frames(6)


func _valley() -> void:
	var tmp := OS.get_user_data_dir().path_join("talk_moods_valley")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(240)
	if lv.atmosphere_rig != null:
		lv.atmosphere_rig.set_hour(10.5, true)
	await _seconds(2.0)
	var talk := ValleyTalk.of(lv)
	var done := {}
	print("TALK valley: %d people, %d drawn" % [talk._residents().agents.size(), talk._residents().agents.filter(func(c: ValleyResidents.Agent) -> bool: return c.drawn).size()])
	for round_i in 24:
		var a: ValleyResidents.Agent = null
		for c: ValleyResidents.Agent in talk._residents().agents:
			if c.drawn and c.rig != null and not done.has(c.key) and (a == null or c.pos.distance_to(lv.player_actor.global_position) < a.pos.distance_to(lv.player_actor.global_position)):
				a = c
		if a == null:
			break
		done[a.key] = true
		var side := Vector3(sin(a.yaw), 0, cos(a.yaw)) * 1.7
		var at := a.pos + side
		lv.world.teleport_player(lv.player_actor, Vector3(at.x, float(lv.world.landscape.ground_y_at(at.x, at.z)) + 0.1, at.z))
		lv.player_actor.face_yaw = atan2(-side.x, -side.z)
		await _frames(20)
		var id := talk._person_for({"key": a.key, "name": a.speaker, "role": String(a.person.get("role", "")), "age": a.age})
		print("TALK valley, to %s (%s)" % [a.speaker, "person %d" % id])
		if id == 0:
			continue
		var ask := func(choice: String) -> Dictionary:
			if choice == "open":
				talk.talking_key = a.key
				talk.talk_to(id)
				await _seconds(0.1 if _headless() else 0.9)
			else:
				talk.choose(choice)
				await _frames(2)
			return talk.last_response
		var own := func(v: String) -> void:
			talk.set_process(false)
			talk.panel.offset = Vector2(0, 9000)
			if talk.lens != null:
				talk.lens.leave(talk._own_camera())
			lv.player_ctrl.set_view(StringName(v))
			await _frames(12)
		var lens := func() -> void:
			talk.panel.offset = Vector2.ZERO
			if talk.lens != null:
				talk.lens.enter(talk._own_camera(), lv.player_actor)
			talk.set_process(true)
			await _frames(6)
		await _talk("valley", a.speaker, ask, func() -> VoxelRig: return a.rig, own, lens)
		talk.close()
		await _frames(6)
		if Array(_want).all(func(m: String) -> bool: return _met.has("valley_" + m)):
			break
	lv.queue_free()
	await _frames(6)
