extends "res://tests/qa/pt2/pt_guide.gd"
## QA, the notes' last line: the neighbouring villages. part=begin pick=N: New Journey, "Choose Where You Begin", the Nth card, begun by
## its pages; what the place is called, who is there, what is offered. part=hamlet: F7, Depart for Hamlet, what is there, talk, back.

var pick := 2


func _run() -> void:
	var part := "begin"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			part = s.trim_prefix("part=")
		if s.begins_with("pick="):
			pick = int(s.trim_prefix("pick="))
	p = PT.new(self, "vil_%s%d" % [part, pick])
	if part == "theme" or part == "iron":
		await worlds_and_iron(part)
	elif part == "begin":
		if not await begin_elsewhere():
			quit(1)
			return
		await about()
	else:
		if not await p.boot_clicks("", 1):
			quit(1)
			return
		if part == "decree":
			await decree()
		elif part == "quest":
			await quest()
		else:
			await hamlet()
	print("[vil] errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)


func begin_elsewhere() -> bool:
	var tmp := OS.get_user_data_dir().path_join("qa3_" + p.tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = preload("res://tests/slice_ws2/test_flagon_door.gd").make_launcher(self, tmp, p.tag)
	for _i in 4:
		await process_frame
	var menu := la.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	for _i in 4:
		await process_frame
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = 1
	(menu.find_child("WizardNextButton", true, false) as Button).pressed.emit()
	for _i in 60:
		await process_frame
	print("[vil] the places offered: %s" % visible_text(menu).left(900))
	var ch: Array = menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.text == "Choose" and not b.disabled)
	if pick >= ch.size():
		print("[vil] only %d places" % ch.size())
		return false
	(ch[pick] as Button).pressed.emit()
	for _i in 10:
		await process_frame
	for _page in 3:
		if la.active_world is LivingValley:
			break
		var nx := menu.find_child("WizardNextButton", true, false) as Button
		if nx != null and nx.is_visible_in_tree() and not nx.disabled:
			nx.pressed.emit()
			for _i in 40:
				await process_frame
			continue
		var last := menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and b.text.containsn("begin"))
		if last.is_empty():
			break
		(last[-1] as Button).pressed.emit()
		for _i in 40:
			await process_frame
	for _i in 40:
		await physics_frame
	p.v = la.active_world as LivingValley
	p.j = {"ok": p.v != null, "launcher": la, "v": p.v, "tmp": tmp}
	if p.v == null:
		print("[vil] no valley: %s" % visible_text(menu).left(300))
		return false
	p.t0_tick = p.tick()
	await p.frames(90)
	return true


func about() -> void:
	var s := p.v.session
	print("[vil] record '%s', town shown '%s', anchors flagon %s board %s" % [s.settlement_name(), str(p.v.get(&"_town_name")), str(p.v.world.anchors.get("tavern_door")), str(ValleyDeeds.NOTICE_BOARD_POS)])
	await p.idle(2.0)
	print("[vil] arrival: %s | %s" % [JSON.stringify(p.body_state()), visible_text(p.v.hud).left(700)])
	for at: Array in [["the board", ValleyDeeds.NOTICE_BOARD_POS], ["the Flagon", FlagonDoor.of(p.v).entry()["door"]], ["the barrow", p.v.world.world_pos(Vector3(p.v.world.anchors.barrow_mouth))]]:
		await p.teleport(at[1] + Vector3(0, 0, 6))
		await p.walk_keys(at[1], 1.0, 5.0)
		p.look_at(at[1])
		await p.idle(0.4)
		var hud := p.hud_prompt()
		await p.key("E")
		await p.idle(0.8)
		print("[vil] %s: HUD '%s'; E: %s" % [at[0], hud, visible_text(p.v.hud_orchestrator.interaction_card).left(420)])
		await p.close_all()
		if p.v._in_dungeon:
			print("[vil] below ground")
			await p.key("E")
			await p.idle(2.0)
	for o: Dictionary in p.v._deeds_presenter().observers().slice(0, 3):
		await p.go(o.pos, 1.5)
		p.look_at(o.pos)
		await p.idle(0.3)
		if p.hud_prompt().containsn("talk"):
			print("[vil] %s" % p.hud_prompt())
			await p.key("E")
			await p.idle(1.2)
			print("[vil]   %s" % p.screen_text(300))
			await p.close_all()
	print("[vil] F5 %s, F9 %s" % [await p.save_key(), await p.load_key()])
	await p.idle(1.5)
	print("[vil] after F9 town '%s', %s" % [str(p.v.get(&"_town_name")), JSON.stringify(p.body_state())])


func hamlet() -> void:
	var la: RealmLauncher = p.j.launcher
	await p.key("F7")
	await p.idle(1.0)
	var dep: Button = null
	for b: Button in root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text.containsn("depart for hamlet"):
			dep = b
	print("[vil] F7: %s" % ("no way to the hamlet" if dep == null else dep.text))
	if dep == null:
		return
	var purse := p.purse()
	var clock := p.clock_str()
	p.v = null
	dep.pressed.emit()
	var t := Time.get_ticks_msec()
	while la.active_scene_id != "hamlet" and Time.get_ticks_msec() - t < 90000:
		await process_frame
	await create_timer(4.0).timeout
	print("[vil] scene '%s' after %d s (purse %d, %s before)" % [la.active_scene_id, (Time.get_ticks_msec() - t) / 1000, purse, clock])
	print("[vil] on the screen: %s" % visible_text(root).left(1200))
	for kc: int in [KEY_J, KEY_M, KEY_F5, KEY_F9]:
		p.raw_key(kc, true)
		await create_timer(0.1).timeout
		p.raw_key(kc, false)
		await create_timer(1.5).timeout
		print("[vil] %s there: %s" % [OS.get_keycode_string(kc as Key), visible_text(root).left(420)])
		p.raw_key(KEY_ESCAPE, true)
		await create_timer(0.1).timeout
		p.raw_key(KEY_ESCAPE, false)
		await create_timer(0.8).timeout
	p.raw_key(KEY_F7, true)
	await create_timer(0.1).timeout
	p.raw_key(KEY_F7, false)
	await create_timer(1.0).timeout
	var back: Array = root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and b.text.containsn("depart"))
	print("[vil] F7 there: %s" % str(back.map(func(b: Button) -> String: return b.text)))
	for b: Button in back:
		if b.text.containsn("valley"):
			b.pressed.emit()
			break
	t = Time.get_ticks_msec()
	while not (la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done) and Time.get_ticks_msec() - t < 120000:
		await process_frame
	await create_timer(3.0).timeout
	p.v = la.active_world as LivingValley
	if p.v == null:
		print("[vil] not back: scene '%s'" % la.active_scene_id)
		return
	print("[vil] back: %s, purse %d, %s" % [p.clock_str(), p.purse(), JSON.stringify(p.body_state())])


## What the board's far errand asks, and whether any way there is offered: the journal's words, the waystones', the carters'.
func quest() -> void:
	await p.go(ValleyDeeds.NOTICE_BOARD_POS, 1.4)
	p.look_at(ValleyDeeds.NOTICE_BOARD_POS)
	await p.idle(0.4)
	await p.key("E")
	await p.idle(0.8)
	print("[quest] the board: %s | ids %s" % [visible_text(p.v.hud_orchestrator.interaction_card).left(600), str(p.card_ids())])
	for id: String in p.card_ids():
		if id.containsn("accept") or id.containsn("take") or id.containsn("quest") or id.containsn("sit"):
			await p.press_card(id)
			await p.idle(0.8)
			break
	await p.close_all()
	print("[quest] taken: %s" % str(p.quests()))
	await p.key("J")
	await p.idle(0.8)
	for b: Button in root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text.containsn("Fenarfell") or b.text.containsn("Bread")):
			b.pressed.emit()
			await p.idle(0.6)
			break
	print("[quest] the journal: %s" % p.screen_text(2200))
	await p.close_all()
	await give_grain()
	for r: Dictionary in ValleyEconomyBinding.of(p.v).rehost_points(p.v.player_actor.global_position):
		if String(r.id) != "admiralty_wayfarer_post":
			continue
		await p.teleport(r.pos + Vector3(6, 0, 0))
		await p.walk_keys(r.pos, 0.9, 5.0)
		p.look_at(r.pos)
		await p.idle(0.4)
		await p.key("E")
		await p.idle(0.8)
		print("[quest] waystone %s: %s" % [r.id, visible_text(p.v.hud_orchestrator.interaction_card).left(700)])
		await p.close_all()
	await p.key("M")
	await p.idle(1.0)
	print("[quest] the map: %s" % p.screen_text(900))
	await p.close_all()


## The one thing he can do with grain here: buy it at the stall till the purse is nearly empty, and give it at the tithe granary.
func give_grain() -> void:
	p.v.session.surfaces.buy(p.v.local_slot, &"grain", 1) if p.v.session.surfaces.has_method(&"buy") else null
	for o: Dictionary in p.v._deeds_presenter().observers():
		if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
			continue
		await p.go(o.pos, 1.8)
		if p.hud_prompt().containsn("trade"):
			for _k in 3:
				await p.key("E")
				await p.idle(0.6)
				await p.press_card("buy_grain")
				await p.idle(0.6)
				await p.close_all()
			break
	print("[quest] after the stall: purse %d, pack %s" % [p.purse(), str(p.items().keys().filter(func(k: String) -> bool: return k.containsn("grain")))])
	await p.go(ValleyDeeds.GRANARY_POS, 4.0)
	p.look_at(ValleyDeeds.GRANARY_POS)
	await p.idle(0.4)
	await p.key("E")
	await p.idle(0.8)
	print("[quest] the granary: %s | ids %s" % [visible_text(p.v.hud_orchestrator.interaction_card).left(500), str(p.card_ids())])
	var n0 := p.toasts.size()
	for id: String in p.card_ids():
		if id.containsn("give") or id.containsn("grain") or id.containsn("deliver"):
			await p.press_card(id)
			break
	await p.idle(1.5)
	print("[quest] given: %s, purse %d, said %s | %s" % [str(p.quests()), p.purse(), str(said_since(n0)), p.card_text()])
	await p.close_all()


## A newcomer of the first evening at the war council table: may he tax the realm?
func decree() -> void:
	var at := Vector3(-31.5, 0, -23.7)
	await p.teleport(at + Vector3(0, 0, 6))
	await p.walk_keys(at, 0.9, 5.0)
	p.look_at(at)
	await p.idle(0.4)
	await p.key("E")
	await p.idle(0.8)
	for depth in 3:
		print("[decree] %s | ids %s" % [visible_text(p.v.hud_orchestrator.interaction_card).left(700), str(p.card_ids())])
		var n0 := p.toasts.size()
		var pressed := ""
		for id: String in p.card_ids():
			if (depth == 0 and id.containsn("decree")) or (depth > 0 and not id.containsn("back") and not id.containsn("leave")):
				if await p.press_card(id):
					pressed = id
					break
		await p.idle(1.0)
		print("[decree] pressed '%s', said %s" % [pressed, str(said_since(n0))])
		if pressed == "":
			break


## part=theme name=Prehistoric: the button beside Fantasy on New Journey, begun as it stands. part=iron: Ironman, and whether a second
## Ironman journey on the same seed leaves the first one its file (HARNESS: the rule is set in the menu's model, not clicked).
func worlds_and_iron(part: String) -> void:
	var name := "Prehistoric"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("name="):
			name = s.trim_prefix("name=")
	var tmp := OS.get_user_data_dir().path_join("qa3_" + p.tag + name)
	DirAccess.make_dir_recursive_absolute(tmp)
	for round_n in (2 if part == "iron" else 1):
		var la: RealmLauncher = preload("res://tests/slice_ws2/test_flagon_door.gd").make_launcher(self, tmp, "th")
		for _i in 4:
			await process_frame
		var menu := la.menu_node
		(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
		for _i in 6:
			await process_frame
		(menu.find_child("SeedSpin", true, false) as SpinBox).value = 1
		if part == "theme":
			for b: Button in menu.find_children("*", "Button", true, false):
				if b.is_visible_in_tree() and b.text == name:
					print("[theme] clicks '%s' (disabled %s, tooltip '%s')" % [b.text, b.disabled, b.tooltip_text])
					b.pressed.emit()
					break
			for _i in 20:
				await process_frame
			print("[theme] the page now: %s" % visible_text(menu).left(900))
		else:
			print("[iron] rule set: %s" % str(menu.schema_config.set_knob("combat.permadeath", true)))
		(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
		for _i in 3000:
			await process_frame
			if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done:
				break
		p.v = la.active_world as LivingValley
		p.j = {"ok": p.v != null, "launcher": la, "v": p.v, "tmp": tmp}
		if p.v == null:
			print("[%s] no valley: %s" % [part, visible_text(menu).left(300)])
			return
		p.t0_tick = p.tick()
		await p.frames(60)
		if part == "iron":
			print("[iron] round %d: ironman %s, closed %s; F5 says %s" % [round_n + 1, p.v.session.game_session.ironman, p.v.autosave_manager.is_ironman_closed(p.v.session.game_session.world_id), await p.save_key()])
			var r := p.v.save_before_leaving()
			print("[iron] Save and leave: ok %s %s" % [str(r.get("ok")), str(r.get("path", r.get("error", "")))])
			await p.idle(1.5)
			for d: String in DirAccess.get_directories_at(tmp.path_join("th_saves")):
				for f: String in DirAccess.get_files_at(tmp.path_join("th_saves").path_join(d)):
					print("[iron]   %s/%s %s" % [d, f, FileAccess.get_sha256(tmp.path_join("th_saves").path_join(d).path_join(f)).left(10)])
			p.v = null
			la.queue_free()
			for _i in 8:
				await process_frame
		else:
			print("[theme] arrived: %s | %s" % [JSON.stringify(p.body_state()), visible_text(p.v.hud).left(600)])
			for o: Dictionary in p.v._deeds_presenter().observers().slice(0, 2):
				await p.go(o.pos, 1.5)
				p.look_at(o.pos)
				await p.idle(0.3)
				var h := p.hud_prompt()
				await p.key("E")
				await p.idle(1.0)
				print("[theme] %s: %s" % [h, p.screen_text(300)])
				await p.close_all()
			for k: String in ["I", "J", "SEMICOLON"]:
				await p.key(k)
				await p.idle(0.7)
				print("[theme] page %s: %s" % [k, p.screen_text(500)])
				await p.close_all()
			print("[theme] F5 %s F9 %s" % [await p.save_key(), await p.load_key()])
