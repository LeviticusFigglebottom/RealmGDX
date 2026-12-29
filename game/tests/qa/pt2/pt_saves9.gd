extends "res://tests/qa/pt2/pt_firsthour.gd"
## QA, the lead's order of 22 December, 23:45 ET: the mended saves, as a player meets them. One process a step, all on root=<abs folder>.
##   part=begin x=12 [grain=1] [flagon=1] [iron=1]  New Journey as offered; [buys grain]; [into the Flagon by the door, F5 in there, out again]; walks to x; F5 (Ironman: Save and leave)
##   part=continue [by=enter]                       the title's Continue (by=enter: the Enter key on the title, no click); what is there; what the title says if nothing opens
##   part=load n=1                                  Load Journey, the nth Load button
##   part=fall                                      Continue, then beaten to the ground by the crag's outlaws: what is left on the disk
##   part=death                                     Continue, then the game's own close-out of a fallen Ironman journey (HARNESS: nothing in play calls it yet)
## Prints every save with its sum at the end of each step.
var root_dir := ""
var arg := {}


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() > 1 else "1"
	root_dir = String(arg.get("root", ""))
	p = PT.new(self, "s9")
	var part := String(arg.get("part", "continue"))
	disk("before")
	match part:
		"begin":
			await begin()
		_:
			if await open_up(part):
				if part == "fall":
					await fall()
				elif part == "death":
					var am: AutosaveManager = p.v.autosave_manager
					print("[s9] HARNESS close-out of %s: %s" % [p.v.session.game_session.world_id, JSON.stringify(am.on_player_death_ironman(p.v.session.game_session.world_id)).left(400)])
				elif arg.has("f5"):
					print("[s9] F5: %s" % await p.save_key())
	disk("after")
	print("[s9] errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)


func disk(when: String) -> void:
	var sv := root_dir.path_join("j_saves")
	if not DirAccess.dir_exists_absolute(sv):
		return
	for d: String in DirAccess.get_directories_at(sv):
		for f: String in DirAccess.get_files_at(sv.path_join(d)):
			print("[disk %s] %s/%s %s" % [when, d, f, FileAccess.get_sha256(sv.path_join(d).path_join(f)).left(10)])


func title() -> RealmLauncher:
	var la: RealmLauncher = FD.make_launcher(self, root_dir, "j")
	for _i in 8:
		await process_frame
	return la


const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")


func adopt(la: RealmLauncher) -> bool:
	for _i in 4000:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done:
			break
		if _i > 400 and la.menu_node != null and la.menu_node.visible and la.active_world == null:
			break
	p.v = la.active_world as LivingValley
	p.j = {"ok": p.v != null, "launcher": la, "v": p.v, "tmp": root_dir}
	if p.v == null:
		return false
	p.t0_tick = p.tick()
	await p.frames(60)
	return true


func who() -> String:
	return "view %s, world '%s', ironman %s, %s, pack %s" % [str(p.v.player_ctrl.view), p.v.session.game_session.world_id, p.v.session.game_session.ironman, JSON.stringify(p.body_state()), str(p.items().keys())]


func words(n: Node) -> String:
	var out: Array = []
	for c: Node in n.find_children("*", "Control", true, false):
		if (c as Control).is_visible_in_tree() and (c is Label or c is Button) and String(c.get("text")).strip_edges() != "":
			out.append(String(c.get("text")).strip_edges().replace("\n", " ") + (" (grey)" if c is Button and (c as Button).disabled else ""))
	return " | ".join(out).left(700)


func begin() -> void:
	var la := await title()
	var menu := la.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	for _i in 5:
		await process_frame
	print("[s9] New Journey offers seed %d" % int((menu.find_child("SeedSpin", true, false) as SpinBox).value))
	if arg.has("iron"):
		menu.schema_config.set_knob("combat.permadeath", true)          # HARNESS: the switch on the rules page
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	if not await adopt(la):
		print("[s9] no valley: %s" % words(menu))
		return
	if arg.has("grain"):
		for o: Dictionary in p.v._deeds_presenter().observers():
			if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) != 0:
				await p.go(o.pos, 1.8)
				if p.hud_prompt().containsn("trade"):
					await p.key("E")
					await p.idle(0.6)
					await p.press_card("buy_grain")
					await p.idle(0.6)
					await p.close_all()
					break
	if arg.has("flagon"):
		await through_the_flagon(la)
		if p.v == null:
			return
	if arg.has("trip"):
		await trip(la)
		if p.v == null:
			return
	await p.teleport(Vector3(float(arg.get("x", "12")), 0, 30))
	await p.idle(0.8)
	if arg.has("fp") and not arg.has("wounded"):
		await p.key("V")
		await p.idle(0.6)
		print("[s9] V: view %s" % str(p.v.player_ctrl.view))
	if arg.has("wounded"):
		p.v.player_actor.hp = 37.0                        # HARNESS: the wound; the save, the quitting and the Continue are his
		if arg.has("fp"):
			await p.key("V")
		while int(p.v.atmosphere_rig.get_hour() * 60.0) % 60 != 23:
			await p.idle(0.2)
	if arg.has("iron"):
		var r := p.v.save_before_leaving()
		print("[s9] Save and leave: ok %s %s" % [str(r.get("ok")), String(r.get("path", r.get("error", ""))).trim_prefix(root_dir)])
	else:
		print("[s9] F5: %s" % await p.save_key())
	await p.idle(1.5)
	print("[s9] %s" % who())


func through_the_flagon(la: RealmLauncher) -> void:
	var e := FlagonDoor.of(p.v).entry()
	var dr: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await p.go(dr + od * 9.0, 0.8, false)
	for m: float in [5.0, 2.0, 1.2]:                     # straight up to the door
		await p.walk_keys(dr + od * m, 0.3, 6.0)
	p.look_at(dr)
	await p.idle(0.4)
	print("[s9] at the Flagon: '%s'" % p.hud_prompt())
	if p.hud_prompt().containsn("enter"):
		await p.key("E")
	else:                                                # in at the open doorway, as somebody who simply walks on
		await p.walk_keys(dr - od * 1.0, 0.2, 5.0)
		if la.active_scene_id != "inn" and p.hud_prompt().containsn("enter"):
			await p.key("E")
	var t := Time.get_ticks_msec()
	while la.active_scene_id != "inn" and Time.get_ticks_msec() - t < 90000:
		await process_frame
	print("[s9] scene '%s'" % la.active_scene_id)
	if la.active_scene_id == "inn":
		for _i in 200:
			await process_frame
		await p_key("F5")
		for _i in 60:
			await process_frame
		disk("F5 in the Flagon")
		la.leave_interior_veiled({}) if not await out_by_door(la) else null
	t = Time.get_ticks_msec()
	while not (la.active_scene_id == "valley" and la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done) and Time.get_ticks_msec() - t < 90000:
		await process_frame
	p.v = la.active_world as LivingValley
	if p.v != null:
		await p.frames(60)
		print("[s9] back outside: %s" % who())


func out_by_door(la: RealmLauncher) -> bool:
	var sc := la.active_world
	var pc: PlayerController = sc.pc
	var a: RigActor = pc.actor
	var door: Vector3 = sc.bubble.spawn_at
	for off: Vector3 in [Vector3(0, 0, -3), Vector3(0, 0, 3), Vector3.ZERO, Vector3(3, 0, 0), Vector3(-3, 0, 0)]:
		var t := Time.get_ticks_msec()
		Input.action_press(&"move_forward")
		while Time.get_ticks_msec() - t < 4000 and is_instance_valid(a):
			var to := door + off - a.global_position
			if Vector2(to.x, to.z).length() < 0.6:
				break
			pc.cam_yaw = atan2(-to.x, -to.z)
			await physics_frame
		Input.action_release(&"move_forward")
		await p_key("E")
		for _i in 120:
			await process_frame
		if la.active_scene_id != "inn":
			print("[s9] out by the door, by keys")
			return true
	print("[s9] the driver did not find the door: HARNESS leaves")
	return false


func open_up(part: String) -> bool:
	var la := await title()
	var menu := la.menu_node
	print("[s9] the title: %s" % words(menu))
	if part == "load":
		(menu.find_child("LoadGameButton", true, false) as Button).pressed.emit()
		for _i in 40:
			await process_frame
		print("[s9] the Load page: %s" % words(menu))
		var ls: Array = menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.toggle_mode and not b.disabled)
		var n := int(arg.get("n", "0"))
		print("[s9] rows: %s" % str(ls.map(func(b: Button) -> String: return b.name)))
		if n >= ls.size():
			return false
		(ls[n] as Button).button_pressed = true
		(ls[n] as Button).pressed.emit()                       # the row, then the page's Load
		for _i in 10:
			await process_frame
		for b: Button in menu.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and b.text == "Load" and not b.disabled:
				b.pressed.emit()
				break
	elif String(arg.get("by", "")) == "enter":
		var f := menu.get_viewport().gui_get_focus_owner()
		print("[s9] the title's focus: %s" % (f.name if f != null else "nothing"))
		await p_key("ENTER")
	else:
		var c := menu.find_child("ContinueButton", true, false) as Button
		if c == null or c.disabled:
			print("[s9] Continue is %s" % ("missing" if c == null else "grey"))
			return false
		c.pressed.emit()
	if not await adopt(la):
		await create_timer(1.0).timeout
		print("[s9] NOTHING OPENED: scene '%s', the title says: %s" % [la.active_scene_id, words(la.menu_node)])
		return false
	print("[s9] opened: %s" % who())
	return true


## Stands among the crag's outlaws until he is down; then as long again.
func fall() -> void:
	var at: Vector3 = p.v.combat_encounters._bandit_home
	if at == Vector3.ZERO:
		print("[s9] no outlaw found")
		return
	await p.teleport(at + Vector3(0, 0, 3))
	var t := Time.get_ticks_msec()
	while not p.v.player_actor.is_down() and Time.get_ticks_msec() - t < 90000:
		await p.idle(0.3)
	print("[s9] down %s after %d s" % [p.v.player_actor.is_down(), (Time.get_ticks_msec() - t) / 1000])
	disk("as he lies there")
	await p.idle(12.0)
	print("[s9] and then: %s | said %s" % [who(), str(p.toasts.slice(-4).map(func(x: Dictionary) -> String: return String(x.text)))])
	var r := p.v.save_before_leaving()
	print("[s9] Save and leave: ok %s" % str(r.get("ok")))
	await p.idle(1.5)


## F7 to the hamlet and back again by the waypost's own buttons.
func trip(la: RealmLauncher) -> void:
	for want: String in ["hamlet", "valley"]:
		p.raw_key(KEY_F7, true)
		await create_timer(0.1).timeout
		p.raw_key(KEY_F7, false)
		await create_timer(1.0).timeout
		var dep: Button = null
		for b: Button in root.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and not b.disabled and b.text.containsn("depart for " + want):
				dep = b
		if dep == null:
			print("[s9] no way to the %s" % want)
			return
		p.v = null
		dep.pressed.emit()
		var t := Time.get_ticks_msec()
		while la.active_scene_id != want and Time.get_ticks_msec() - t < 150000:
			await process_frame
		await create_timer(4.0).timeout
		print("[s9] F7: scene '%s'" % la.active_scene_id)
	await adopt(la)
	print("[s9] back from the trip: %s" % (who() if p.v != null else "no valley"))
