extends SceneTree
## QA, the slice's row 12 ("Drawn in"): after two days without opening a quest page, can the player say what this place
## quarrels about, who stands on which side, and what he could do? New Journey ("The Open World") by button clicks;
## each day he talks to every resident he meets, tries every thing they let him say (up to six), goes to the Flagon in
## the evening and sleeps. No journal, no board, no wanted notices, no map. Every sentence he is told is printed once
## with its speaker: whoever grades reads them.
##   godot --headless --path game --script res://tests/qa2/qa_play_drawnin.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP
var heard := {}
var talks := 0
var opened := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## What stands on the screen now (talk, cards, notices), and what was called out in his hearing since.
func hear(who: String) -> void:
	var vis: Array = []
	_labels(root, vis)
	for t: String in vis + p.new_toasts():
		t = t.strip_edges()
		if not heard.has(t) and t.length() > 14 and t.contains(" "):
			heard[t] = who
			print("[drawn] %s | %s | %s" % [p.clock() if is_instance_valid(p.v) else "inside", who, t.replace("\n", " / ")])


func _labels(n: Node, out: Array) -> void:
	for c: Node in n.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if c is Label:
			out.append((c as Label).text)
		elif c is RichTextLabel:
			out.append((c as RichTextLabel).get_parsed_text())
		elif c is Label3D and (c as Label3D).visible:
			out.append((c as Label3D).text)
		_labels(c, out)


## The things he can say, as buttons on the screen.
func buttons() -> Array:
	return root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and b.text.strip_edges() != "")


func say_all(said: String, n: int) -> void:
	var done := {}
	print("[drawn]    offered: %s" % str(buttons().map(func(b: Button) -> String: return b.text.replace("\n", " ").left(60))))
	for i in n:
		var pick: Button = null
		for b: Button in buttons():
			var t := b.text.to_lower()
			if not done.has(b.text) and not ["farewell", "leave", "close", "esc", "attack", "threat", "steal", "goodbye", "not now", "trade", "buy", "sell", "room", "rest"].any(func(w: String) -> bool: return t.contains(w)):
				pick = b
				break
		if pick == null:
			break
		done[pick.text] = true
		print("[drawn]    he says: %s" % pick.text.replace("\n", " ").left(120))
		pick.pressed.emit()
		for _i in 40:
			await process_frame
		hear(said)


## An evening in the common room: a minute by the door with open ears, then Marta, everything she lets him say; out again.
func evening_inside() -> void:
	var la := p.launcher
	var t := Time.get_ticks_msec()
	while la.active_scene_id != "inn" and Time.get_ticks_msec() - t < 60000:
		await process_frame
	if la.active_scene_id != "inn":
		print("[drawn] the door did not open")
		return
	var sc := la.active_world
	for _i in 200:
		await process_frame
	var b: Variant = sc.bubble
	var calls: Array = []
	b.bark_shown.connect(func(sid: int, tx: String, _pri: int, _at: Vector3) -> void:
		if not heard.has(tx):
			heard[tx] = "the common room"
			calls.append("%s: %s" % [String(b.store.first_name(sid)), tx]))
	t = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 60000:
		await process_frame
	for c: String in calls:
		print("[drawn] evening | the common room | %s" % c)
	var pc: PlayerController = sc.pc
	var marta: RigActor = b.npcs.get(b.store.person_by_key(&"marta"))
	if marta != null and marta.is_present():
		pc.actor.global_position = marta.global_position + Vector3(0, 0, 1.4)     # the harness sets him before her
		for _i in 10:
			await process_frame
		var tm := marta.global_position - pc.actor.global_position
		pc.cam_yaw = atan2(-tm.x, -tm.z)
		for _i in 10:
			await process_frame
		var ev := QP.LJ.action_event(&"interact", true)
		Input.parse_input_event(ev)
		for _i in 40:
			await process_frame
		Input.parse_input_event(QP.LJ.action_event(&"interact", false))
		hear("Marta")
		await say_all("Marta", 11)
		hear("Marta")
	else:
		print("[drawn] Marta is not in the room")
	if la.active_scene_id == "inn":
		la.leave_interior_veiled({})                      # the harness leaves by code
	t = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done:
			break
	p.v = la.active_world as LivingValley
	for _i in 60:
		await process_frame


func talk_to(pt: Dictionary) -> void:
	var said := String(pt.prompt)
	if not await p.go_to_point(pt):
		return
	talks += 1
	await p.press(&"interact")
	await p.frames(20)
	if p.modal_state() == "" and buttons().is_empty():
		return
	opened += 1
	hear(said)
	await say_all(said, 10)
	await p.close_all()


func _run() -> void:
	p = QP.new(self, "drawnin")
	if not bool((await p.boot("sandbox")).get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	for day in int(OS.get_environment("QA_DAYS")) if OS.has_environment("QA_DAYS") else 2:
		print("[drawn] ==== day %d, %s" % [day + 1, p.clock()])
		await p.survey("day %d" % (day + 1))
		var who := p.find(["talk:"])
		who.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.id) < String(b.id))
		for pt: Dictionary in who:
			await talk_to(pt)
			if day == 0 and p.hour() > 21.0:
				break
		hear("notices")
		if p.hour() < 18.0 and p.hour() > 7.0:
			await p.press(&"rest_wait")
			await p.frames(6)
			await p.click_choice(["wait_dusk"])
			await p.close_all()
			hear("notices")
		# inside the Flagon in the evening: by its door's words
		var e := FlagonDoor.of(p.v).entry()
		await p.run_to(e["door"], 0.9)
		QP.LJ.face(p.v, e["door"])
		await p.frames(6)
		print("[drawn] at the Flagon's door the HUD says '%s'" % p.hud_prompt())
		if p.hud_prompt().containsn("Enter"):
			await p.press(&"interact")
			await evening_inside()
		await p.sleep_flagon()
		hear("the morning")
	print("[drawn] END %s: %d walks to a person, %d talks opened, %d different sentences" % [p.clock(), talks, opened, heard.size()])
	quit(0)
