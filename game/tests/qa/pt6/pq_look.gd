extends "res://tests/qa/pt2/pt_look.gd"
## QA AUDIT_6, the owner's five points of 23 December, each as he would meet it: every replay begins with a minute of only
## looking, third and first person. Pictures into out=<folder>, one line of facts beside each (goal on the compass and its
## distance; where the arms are; the guard). seed=N way=<experience> part=a|b|c
##   a  title, New Journey, arrival; the compass from the first second, turned to the goal, 90 degrees off it, behind him; the map
##   b  the body: at ease from four sides and through his eyes; walking, running; the first blow, sword and shield out, standing,
##      walking, running with them; the shield raised and let go; put away again; the pack
##   c  towards the Flagon by keys: the sign over the door, the two verbs, the market, the people
var seed_v := 1
var way := ""
var part := "a"
var preset := ""         # the world's own card in New Journey


func fact(what: String) -> void:
	var a := p.v.player_actor
	var h: Variant = p.v.hud
	var cam := root.get_camera_3d()
	print("[fact] %s | %s | goal '%s' | compass %s | sign in the world seen %s | stowed %s ready %s fsm %s guard_held %s | view %s | cam %s | prompt '%s' | %s" % [what, p.clock_str(), p.goal(),
		str(h.get(&"goal")).left(220), str(h.get(&"_goal_seen")), str(a.rig.stowed), str(a.anim.ready), str(a.fsm.state) if a.fsm != null else "-", str(Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)),
		str(p.v.player_ctrl.view), str(cam.global_position.snappedf(0.1)) if cam != null else "-", p.hud_prompt(), str(a.global_position.snappedf(0.1))])


## Every text on the screen now, whatever draws it.
func seen() -> String:
	var o: Array = []
	for c: Node in root.find_children("*", "Control", true, false):
		if not (c as Control).is_visible_in_tree():
			continue
		var t := ""
		if c is Label or c is Button:
			t = String(c.get("text"))
		elif c is RichTextLabel:
			t = (c as RichTextLabel).get_parsed_text()
		t = t.strip_edges().replace("\n", " ")
		if t.length() > 1 and not o.has(t):
			o.append(t)
	return " | ".join(o).left(1800)


func pic(name: String) -> void:
	fact(name)
	await shot(name)


func turn(name: String, off: float, wait := 1.2) -> void:
	var pc := p.v.player_ctrl
	var y0 := pc.cam_yaw
	pc.cam_yaw = y0 + off
	await p.idle(wait)
	await pic(name)
	pc.cam_yaw = y0


func four(tag: String) -> void:
	for s: Array in [["behind", 0.0], ["right", PI * 0.5], ["front", PI], ["left", PI * 1.5]]:
		await turn("%s_%s" % [tag, s[0]], s[1])


func moving(tag: String, sprint: bool) -> void:
	var pc := p.v.player_ctrl
	Input.action_press(&"move_forward")
	if sprint:
		Input.action_press(&"sprint")
	await p.idle(1.6)
	await pic(tag + "_behind")
	Input.action_release(&"move_forward")
	var y0 := pc.cam_yaw                          # seen from the side: the camera to his right, he goes left on the screen
	pc.cam_yaw = y0 + PI * 0.5
	Input.action_press(&"move_right")
	await p.idle(1.6)
	await pic(tag + "_side")
	Input.action_release(&"move_right")
	Input.action_release(&"sprint")
	pc.cam_yaw = y0


func goal_pos() -> Vector3:
	var g: Variant = p.v.hud.get(&"goal")
	return (g as Dictionary).get("pos", Vector3.INF) if g is Dictionary and not (g as Dictionary).is_empty() else Vector3.INF


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		match kv[0]:
			"out": out = kv[1]
			"seed": seed_v = int(kv[1])
			"way": way = kv[1]
			"part": part = kv[1]
			"preset": preset = kv[1]
	DirAccess.make_dir_recursive_absolute(out)
	root.scaling_3d_scale = 0.6            # the software renderer's time; page and HUD stay sharp
	p = PT.new(self, "pq_look")
	var tmp := OS.get_user_data_dir().path_join("look_" + part)
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "look")
	for _i in 30:
		await process_frame
	var menu := la.menu_node
	if part == "a":
		await shot("title")
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	for _i in 20:
		await process_frame
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = seed_v
	if way != "":
		var eb := menu.find_child("Experience_" + way, true, false) as Button
		print("[look] the way '%s': %s" % [way, eb != null])
		if eb != null:
			eb.pressed.emit()
	for _i in 10:
		await process_frame
	if preset != "":
		var pb := menu._preset_cards_buttons.get(preset) as Button
		print("[look] the world '%s': %s of %s" % [preset, pb != null, str(menu._preset_cards_buttons.keys())])
		if pb != null:
			pb.pressed.emit()
			for _i in 10:
				await process_frame
	if part == "a":
		await shot("new_journey")
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	for _i in 4000:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done:
			break
	p.v = la.active_world as LivingValley
	p.j = {"ok": p.v != null, "launcher": la, "v": p.v, "tmp": tmp}
	if p.v == null:
		print("[look] no valley")
		quit(1)
		return
	p.t0_tick = p.tick()
	var tv := Time.get_ticks_msec()
	while la.is_veiled() or la.loading_veil().visible:            # the curtain
		await process_frame
	print("[look] the curtain rose %d ms after the world was ready" % (Time.get_ticks_msec() - tv))
	await p.frames(8)
	match part:
		"a": await part_a()
		"b": await part_b()
		"c": await part_c()
		"b2": await part_b2()
	print("[look] errors %d %s" % [p.trap.count, str(p.trap.lines).left(900)])
	quit(0)


func part_a() -> void:
	await pic("arrival_first_frames")
	await p.idle(6.0)
	await pic("arrival_after_6_s")
	print("[look] on the screen: %s" % seen())
	await answer()
	await p.idle(1.0)
	await pic("closed")
	var g := goal_pos()
	if g != Vector3.INF:
		p.look_at(g)
		await p.idle(1.0)
		await pic("turned_to_the_goal")
		await turn("goal_90_right_of_him", PI * 0.5)
		await turn("goal_behind_him", PI)
	else:
		print("[look] NO GOAL on the compass in the first minute")
	await p.key("M")
	await p.idle(2.0)
	await pic("map")
	print("[look] the map says: %s" % seen())
	await p.close_all()
	await p.key("J")
	await p.idle(1.5)
	await pic("journal")
	await p.close_all()


## The arrival's question comes some seconds after the curtain and stays until it is answered.
func answer() -> void:
	var t := Time.get_ticks_msec()
	if part != "a":
		ValleyOrientation.of(p.v).ask_road_choice()       # HARNESS: at one frame a second the arrival's camera takes ten minutes
	while not ValleyOrientation.is_asking(p.v) and Time.get_ticks_msec() - t < 600000:
		Input.action_press(&"move_forward")          # somebody who walks on hurries the arrival's camera
		await p.idle(0.3)
		Input.action_release(&"move_forward")
		await p.idle(0.2)
	print("[look] the question came at %s, %d ms after he began to look, asking %s: %s" % [p.clock_str(), Time.get_ticks_msec() - t, str(ValleyOrientation.is_asking(p.v)), seen().left(700)])
	await pic("the_question")
	await p.key("ENTER")
	await p.idle(1.0)
	print("[look] answered by Enter, asking still %s" % str(ValleyOrientation.is_asking(p.v)))


func part_b() -> void:
	await answer()
	await p.close_all()
	var pc := p.v.player_ctrl
	await moving("walk", false)
	await moving("run", true)
	await p.click_left()
	await p.idle(0.25)
	await pic("first_blow")
	await p.idle(1.2)
	await four("drawn")
	await p.click_left()
	await p.idle(0.8)
	await moving("walk_drawn", false)
	await p.click_left()
	await p.idle(0.8)
	await moving("run_drawn", true)
	await drawn_rest()


func part_b2() -> void:
	await answer()
	await p.close_all()
	await p.click_left()
	await p.idle(1.0)
	await moving("run_drawn", true)
	await drawn_rest()


func drawn_rest() -> void:
	var pc := p.v.player_ctrl
	await p.idle(8.0)
	await turn("drawn_waiting_front", PI)
	p.mouse(MOUSE_BUTTON_RIGHT, true)
	await p.idle(0.8)
	await turn("guard_front", PI)
	await turn("guard_left", PI * 1.5)
	p.mouse(MOUSE_BUTTON_RIGHT, false)
	await p.idle(0.7)
	await turn("guard_let_go_front", PI, 0.5)
	await p.key("V")
	await p.idle(0.6)
	await pic("eyes_drawn")
	await p.key("V")
	var t := Time.get_ticks_msec()
	while not p.v.player_actor.rig.stowed and Time.get_ticks_msec() - t < 40000:
		await p.idle(0.2)
	print("[look] arms away %d ms after the last blow or guard: %s" % [Time.get_ticks_msec() - t, str(p.v.player_actor.rig.stowed)])
	await p.idle(1.0)
	await turn("away_again_left", PI * 1.5)
	pc.cam_yaw += 0.0
	await p.key("I")
	await p.idle(1.5)
	await pic("pack")
	await p.close_all()


func part_c() -> void:
	await answer()
	var e: Dictionary = FlagonDoor.of(p.v).entry()
	var dr: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	print("[look] the goal %s, the Flagon's door %s" % [str(goal_pos()), str(dr)])
	await p.go(dr + od * 14.0, 0.8, true)
	await pic("before_the_flagon_14m")
	for m: float in [6.0, 2.5, 1.2]:
		await p.walk_keys(dr + od * m, 0.3, 20.0)
		p.look_at(dr)
		await p.idle(0.5)
		await pic("door_%.1fm" % m)
	await p.go(Vector3(8, 0, -12), 1.0, false)
	await turn("market_a", 0.0)
	await turn("market_b", PI)
	var near: Array = p.v._deeds_presenter().observers().filter(func(o: Dictionary) -> bool: return p.v.player_actor.global_position.distance_to(o.pos) < 40.0)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return p.v.player_actor.global_position.distance_to(a.pos) < p.v.player_actor.global_position.distance_to(b.pos))
	var k := 0
	for o: Dictionary in near:
		if k >= 3:
			break
		await p.go(o.pos, 1.5, false)
		p.look_at(o.pos)
		await p.idle(0.8)
		if not p.hud_prompt().containsn("talk"):
			continue
		k += 1
		await p.key("E")
		await p.idle(1.5)
		await pic("talk_%d" % k)
		print("[look] he hears: %s" % seen())
		await p.close_all()
