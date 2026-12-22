extends SceneTree
## QA playtest 2: the first hour of somebody who follows the card on the screen, by keys and clicks from New Journey:
## the road in, the Flagon's door, Marta, the night, the market, the yard, the crag, the stable, the barrow. Logs what
## the card says, every notice, prompt and new name, how long nothing happens, and where a step cannot be done as told.
## Run: ... --script res://tests/qa/pt2/pt_firsthour.gd
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT
var step_log: Array = []
var last_step := "~"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func step() -> String:
	return ValleyOrientation.of(p.v).current_step_id()


func card() -> String:
	var b: Dictionary = ValleyOrientation.of(p.v).card_beat()
	return "%s | %s | %s" % [str(b.get("title", "")), str(b.get("objective", b.get("line", ""))), str(b.get("body", "")).left(200)]


func note(what: String, res := "", via := "") -> void:
	var s := step()
	if s != last_step:
		step_log.append({"wall_s": Time.get_ticks_msec() / 1000, "clock": p.clock_str(), "step": s})
		print("    STEP '%s' -> '%s' at %s, %d s of play: %s" % [last_step, s, p.clock_str(), Time.get_ticks_msec() / 1000, card()])
		last_step = s
	p.log_row(what, res, via)


func hall() -> Node:
	return (p.j.launcher as RealmLauncher).active_world


func _run() -> void:
	p = PT.new(self, "firsthour")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	note("arrive", "the card: %s | asking %s | panel '%s' | %s" % [card(), str(ValleyOrientation.is_asking(p.v)), p.panel(), str(p.body_state())])
	await p.idle(8.0)
	note("stand and look for 8 s", "on screen: %s" % p.screen_text(500))
	if ValleyOrientation.is_asking(p.v):
		note("the road choice is open", "")
		await p.key("ENTER")
		await p.idle(1.0)
		note("Enter", "asking %s" % str(ValleyOrientation.is_asking(p.v)))
	for k: String in ["F1", "J", "M", "I", "K", "L"]:
		await p.peek_panel(k)
	var e := FlagonDoor.of(p.v).entry()
	var dr: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var words: Array = []
	var via := await p.go(dr + od * 9.0, 0.8, false)
	for m: float in [7.0, 5.0, 3.0, 2.0, 1.2]:           # straight up to the door: what the words say on the way
		await p.walk_keys(dr + od * m, 0.3, 6.0)
		p.look_at(dr)
		await p.frames(20)
		words.append("%.1f m '%s'" % [p.v.player_actor.global_position.distance_to(dr), p.hud_prompt()])
	note("walk to the Flagon's door", "HUD %s | the door %s, out %s" % [str(words), str(dr), str(od)], via)
	await p.walk_keys(dr - od * 1.0, 0.2, 5.0)            # and in at the open doorway
	var la: RealmLauncher = p.j.launcher
	var t := Time.get_ticks_msec()
	while la.active_scene_id != "inn" and Time.get_ticks_msec() - t < 60000:
		await process_frame
	print("    in at the door: scene '%s' after %d ms" % [la.active_scene_id, Time.get_ticks_msec() - t])
	if la.active_scene_id == "inn":
		await inn(la)
	t = Time.get_ticks_msec()
	while la.active_scene_id != "valley" and Time.get_ticks_msec() - t < 60000:
		await process_frame
	p.v = la.active_world as LivingValley
	if p.v == null:
		print("    NOT BACK in the valley: scene '%s'" % la.active_scene_id)
		quit(1)
		return
	await p.frames(30)
	note("out in the valley again", str(p.body_state()))
	if step() == "rest":
		p.look_at(p.v.player_actor.global_position + (e["out_dir"] as Vector3) * 10.0)
		await p.key("E")
		await p.idle(3.0)
		note("E outside the door for the night", "HUD '%s' panel '%s'" % [p.hud_prompt(), p.panel()])
		await p.close_all()
	var board := ValleyDeeds.NOTICE_BOARD_POS
	via = await p.go(Vector3(board.x, 0, board.z), 1.6)
	note("at the notice board", "HUD '%s'" % p.hud_prompt(), via)
	await p.key("E")
	await p.frames(20)
	note("E at the board", "panel '%s' %s %s" % [p.panel(), p.card_text(), str(p.card_ids())])
	await p.close_all()
	var bought := false
	for o: Dictionary in p.v._deeds_presenter().observers():
		if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
			continue
		via = await p.go(o.pos, 1.8)
		note("at a stall", "HUD '%s'" % p.hud_prompt(), via)
		if p.hud_prompt().containsn("trade"):
			await p.key("E")
			await p.frames(20)
			var ids := p.card_ids()
			note("E at the stall", "panel '%s' %s %s" % [p.panel(), p.card_text(), str(ids)])
			var want := PT.choose(ids, ["buy_grain", "grain", "buy"], ["sell", "steal", "leave", "close"])
			if want != "":
				await p.press_card(want)
				await p.frames(10)
				note("click '%s'" % want, p.card_text())
				bought = true
			await p.close_all()
		if bought:
			break
	var al: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
	via = await p.go(al.get("pos", Vector3.ZERO), 1.8)
	note("at Ser Aldric", "HUD '%s'" % p.hud_prompt(), via)
	for style: String in ["guard", "parry", "guard"]:
		await p.key("E")
		await p.frames(15)
		await p.close_all()
		await p.duel(style, 45.0, "Ser Aldric (start)", 14.0)
		note("after the %s bout" % style, "card: %s" % card())
	var hurt := p.v.player_actor.hp
	await p.idle(20.0)
	note("wait 20 s", "hp %.0f -> %.0f" % [hurt, p.v.player_actor.hp])
	var crag: Vector3 = p.v.world.watchtower_pos
	via = await p.go(Vector3(crag.x, 0, crag.z), 8.0)
	note("up at the crag", "", via)
	for k2 in 5:
		var r := await p.duel("guard", 90.0, "the crag (start)", 40.0)
		note("bout %d at the crag" % (k2 + 1), "downed %s" % str(r.downed))
		if bool(r.downed):
			await p.idle(8.0)
			await p.close_all()
			note("after the fall", str(p.body_state()))
			await p.go(Vector3(crag.x, 0, crag.z), 8.0)
		elif p.nearest_foe(45.0).is_empty():
			break
	note("the crag done", "card: %s" % card())
	var m := ValleyMounts.of(p.v)
	via = await p.go(m.stable_anchor(), 1.5)
	note("at the stable", "HUD '%s'" % p.hud_prompt(), via)
	await p.key("E")
	await p.frames(12)
	note("E", "panel '%s' %s %s" % [p.panel(), p.card_text(), str(p.card_ids())])
	print("\nSTEPS %s" % JSON.stringify(step_log))
	p.print_bins()
	print("toasts %d, repeats %s" % [p.toasts.size(), str(p.summary().toast_repeats)])
	print("prompts %s" % str(p.prompts_seen))
	print("hitches %s" % JSON.stringify(p.hitches))
	print("stuck %s" % JSON.stringify(p.stuck_spots))
	print("errors %d warnings %d %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	p.write_json()
	quit(0)


## Inside: a minute of listening, then Marta by keys, her words, the night, and out by the door.
func inn(la: RealmLauncher) -> void:
	var sc := la.active_world
	for _i in 240:
		await process_frame
	var pc: PlayerController = sc.pc
	var a: RigActor = pc.actor
	var b: Variant = sc.bubble
	var said: Array = []
	b.bark_shown.connect(func(sid: int, tx: String, _pri: int, _at: Vector3) -> void: said.append("%s: %s" % [String(b.store.first_name(sid)), tx]))
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 45000:
		await process_frame
	print("    INN 45 s of standing in the door: %d lines heard: %s" % [said.size(), str(said).left(1500)])
	var marta: RigActor = b.npcs.get(b.store.person_by_key(&"marta"))
	print("    Marta present %s at %.1f m" % [str(marta != null and marta.is_present()), a.global_position.distance_to(marta.global_position) if marta != null else -1.0])
	if marta != null:
		t = Time.get_ticks_msec()
		var off := 0.0
		var best := INF
		var best_t := t
		Input.action_press(&"move_forward")
		while Time.get_ticks_msec() - t < 40000:
			var to := marta.global_position - a.global_position
			var dd := Vector2(to.x, to.z).length()
			if dd < 1.8 and off == 0.0:
				break
			if dd < best - 0.3:
				best = dd
				best_t = Time.get_ticks_msec()
				off = 0.0
			elif Time.get_ticks_msec() - best_t > 1200:
				off = {0.0: 60.0, 60.0: -60.0, -60.0: 110.0, 110.0: -110.0, -110.0: 0.0}[off]
				best = dd + 1.0
				best_t = Time.get_ticks_msec()
			var dir := Vector2(to.x, to.z).rotated(deg_to_rad(off))
			pc.cam_yaw = atan2(-dir.x, -dir.y)
			await physics_frame
		Input.action_release(&"move_forward")
		for _i in 10:
			await process_frame
		var tm := marta.global_position - a.global_position
		pc.cam_yaw = atan2(-tm.x, -tm.z)
		for _i in 5:
			await process_frame
		print("    walked to %.1f m from Marta" % a.global_position.distance_to(marta.global_position))
		await p_key("E")
		for _i in 20:
			await process_frame
		var pn: Variant = sc.panel
		print("    E: the talk panel visible %s: %s" % [str(pn.visible), texts(pn)])
		for k in 5:
			var bs: Array = (pn as Node).find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.is_visible_in_tree() and not x.disabled)
			if bs.is_empty():
				break
			var pick: Button = bs[0]
			for x: Button in bs:
				if x.text.containsn("room") or x.text.containsn("bed") or x.text.containsn("night") or x.text.containsn("sleep"):
					pick = x
			print("    click '%s' of %s" % [pick.text, str(bs.map(func(x: Button) -> String: return x.text))])
			pick.pressed.emit()
			for _i in 30:
				await process_frame
			print("      => %s" % texts(pn))
			if not bool(pn.visible) or la.active_scene_id != "inn":
				break
		if la.active_scene_id == "inn" and bool(pn.visible):
			await p_key("ESC")
	if la.active_scene_id != "inn":
		return
	var minute := int(b.store.tick) % 1440
	print("    inn clock %02d:%02d, %d lines heard in all" % [minute / 60, minute % 60, said.size()])
	# Out: back to where he came in.
	var door: Vector3 = b.spawn_at
	t = Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	while Time.get_ticks_msec() - t < 30000 and la.active_scene_id == "inn":
		var to2 := door + Vector3(0, 0, -3) - a.global_position
		pc.cam_yaw = atan2(-to2.x, -to2.z)
		await physics_frame
		if not is_instance_valid(a) or Vector2(to2.x, to2.z).length() < 0.8:
			break
	Input.action_release(&"move_forward")
	if la.active_scene_id == "inn":
		await p_key("E")
		for _i in 90:
			await process_frame
	print("    leaving: scene '%s'" % la.active_scene_id)
	if la.active_scene_id == "inn":
		print("    the driver could not leave by the door by keys from %s; HARNESS leaves" % str(a.global_position))
		la.leave_interior_veiled({})


func texts(n: Variant) -> String:
	var bits: Array = []
	p._collect_text(n as Node, bits)
	return " | ".join(bits).left(900)


## A key in the inn (the valley's eyes are shut there: no observe()).
func p_key(k: String) -> void:
	for on: bool in [true, false]:
		p.raw_key(int(PT.KEYS[k]), on)
		for _i in 2:
			await process_frame
