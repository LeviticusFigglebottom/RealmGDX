extends "res://tests/qa/pt2/pt_starts.gd"
## QA for SP's P23 and V14. part=makers: a blade bought at the smith's rack, one taken from a fallen outlaw, the one he came with: does
## each card in the pack name who made it? part=watch: New Journey, "Advanced", the history watched first: found, run, stopped, stepped in.

func _run() -> void:
	var part := "makers"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			part = s.trim_prefix("part=")
	p = PT.new(self, "mk_" + part)
	if part == "watch":
		await watch()
	elif part == "hour":
		await hour()
	elif await p.boot_clicks("", 11):
		await makers()
	print("[start] errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)


func pack(label: String) -> void:
	await p.key("I")
	await p.idle(0.8)
	var host: Node = p.v.hud_orchestrator.screens_host
	var got: Array = []
	for i in 40:
		var rows: Array = host.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and b.size.x > 20.0)
		if i >= rows.size():
			break
		var b: Button = rows[i]
		if ["All", "Weapons", "Armour", "Provisions", "Belongings", "Take off", "Put away", "Drop", "Close", "Eat", "Drink", "Hold", "Wear", "Take in hand"].has(b.text) or b.text.containsn("journal") or b.text.containsn("map"):
			continue
		if b.text != "" and not b.toggle_mode:
			continue
		b.pressed.emit()
		for _i in 4:
			await process_frame
		var words: Array = []
		for l: Node in host.find_children("*", "Label", true, false):
			if (l as Label).is_visible_in_tree() and ((l as Label).text.contains("Made by") or (l as Label).text.containsn("weapon,") or (l as Label).text.containsn("taken from")):
				words.append((l as Label).text)
		var one := " / ".join(words)
		if one != "" and not got.has(one):
			got.append(one)
	print("[makers] %s, pack %s\n    %s" % [label, str(p.items().keys()), "\n    ".join(got)])
	await p.close_all()


func makers() -> void:
	await pack("on arrival")
	await p.teleport(Vector3(25, 0, 12))
	var ce := p.v.combat_encounters.get_nearest_interactable(p.v.player_actor.global_position, Vector3.ZERO, 16.0)
	p.v.session.surfaces.call(&"add_coin", 0, 600) if p.v.session.surfaces.has_method(&"add_coin") else null      # HARNESS, where it can
	await p.go(ce.get("pos", Vector3(22, 0, 16)), 1.3)
	p.look_at(ce.get("pos", Vector3(22, 0, 16)))
	await p.idle(0.4)
	await p.key("E")
	await p.idle(1.0)
	var purse := p.purse()
	var bought := ""
	for i in 40:
		var rows: Array = p.v.valley_gear.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not ["Close", "Buy", "Sell", "For sale", "Your pack"].has(b.text))
		if i >= rows.size():
			break
		(rows[i] as Button).pressed.emit()
		for _i in 4:
			await process_frame
		var buy: Button = null
		for b: Button in p.v.valley_gear.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and b.text == "Buy" and not b.disabled:
				buy = b
		if buy != null:
			buy.pressed.emit()
			await p.idle(0.5)
			if p.purse() < purse:
				bought = "for %d" % (purse - p.purse())
				break
	print("[makers] at the rack: bought %s (purse %d)" % [bought if bought != "" else "nothing he can pay", p.purse()])
	await p.key("ESC")
	await p.idle(0.5)
	await p.close_all()
	await pack("after the rack")
	var home: Vector3 = p.v.combat_encounters._bandit_home
	await p.teleport(home + Vector3(0, 0, 9))
	await p.duel("guard", 60.0, "the crag", 25.0)
	for _k in 6:
		if p.hud_prompt() != "":
			await p.key("E")
			await p.idle(1.0)
			for b: Button in p.v.valley_gear.find_children("*", "Button", true, false):
				if b.is_visible_in_tree() and b.text.containsn("take"):
					b.pressed.emit()
					await p.idle(0.4)
					break
			await p.key("ESC")
			await p.idle(0.4)
			await p.close_all()
		await p.walk_keys(home + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)), 0.8, 4.0)
	await pack("after the crag")


func seen_buttons(menu: Node) -> String:
	return " / ".join(menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.text != "").map(func(b: Button) -> String: return b.text.left(34) + (" (grey)" if b.disabled else ""))).left(1300)


func press_word(menu: Node, w: String) -> bool:
	for b: Button in menu.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.text.containsn(w):
			print("[watch] presses '%s'" % b.text)
			b.pressed.emit()
			for _i in 60:
				await process_frame
			return true
	print("[watch] no button with '%s'" % w)
	return false


func watch() -> void:
	var tmp := OS.get_user_data_dir().path_join("qa3_" + p.tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = preload("res://tests/slice_ws2/test_flagon_door.gd").make_launcher(self, tmp, p.tag)
	for _i in 4:
		await process_frame
	var menu := la.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	for _i in 6:
		await process_frame
	await press_word(menu, "advanced")
	print("[watch] the Advanced page: %s" % seen_buttons(menu))
	if not await press_word(menu, "watch"):
		await press_word(menu, "history")
	print("[watch] then: %s" % seen_buttons(menu))
	look("the watched history", 900)
	for _y in 2:
		await press_word(menu, "+10 years")
		await create_timer(1.0).timeout
	look("twenty years on", 700)
	await press_word(menu, "begin here")
	print("[watch] then: %s" % seen_buttons(menu))
	for w: String in ["Next: Who You Are", "Begin Journey"]:
		if not la.active_world is LivingValley:
			await press_word(menu, w)
	if not la.active_world is LivingValley:
		var g := menu.find_child("Pregen_sellsword", true, false) as Button      # his own character: one of the ready ones
		if g != null:
			g.pressed.emit()
		for _k in 6:
			for _i in 30:
				await process_frame
			var c := menu.find_child("CreatorNextButton", true, false) as Button
			if c == null or not c.is_visible_in_tree() or la.active_world is LivingValley:
				break
			print("[watch] presses '%s'" % c.text)
			c.pressed.emit()
	for _i in 2000:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done:
			break
	for _i in 60:
		await process_frame
	p.v = la.active_world as LivingValley
	print("[watch] in the valley: %s" % (p.v != null))
	if p.v != null:
		p.j = {"ok": true, "launcher": la, "v": p.v, "tmp": tmp}
		p.t0_tick = p.tick()
		await p.frames(90)
		look("arrived")
		await p.key("L")
		await p.idle(0.8)
		look("the annals", 900)
		await p.close_all()
		await folk(3)
		print("[watch] F5 %s; %s" % [await p.save_key(), JSON.stringify(p.body_state())])


## The published journey laid in the folder by the shell: Continue, then an hour of what a returning player does.
func hour() -> void:
	var tmp := OS.get_user_data_dir().path_join("qa3_hour")
	var la: RealmLauncher = preload("res://tests/slice_ws2/test_flagon_door.gd").make_launcher(self, tmp, "hour")
	for _i in 6:
		await process_frame
	(la.menu_node.find_child("ContinueButton", true, false) as Button).pressed.emit()
	for _i in 4000:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done:
			break
	p.v = la.active_world as LivingValley
	p.j = {"ok": p.v != null, "launcher": la, "v": p.v, "tmp": tmp}
	p.t0_tick = p.tick()
	await p.frames(60)
	print("[hour] taken up %s, quests %s, pack %s" % [JSON.stringify(p.body_state()), str(p.quests()), str(p.items().keys())])
	for k: String in ["J", "I", "K", "L", "M", "O", "P", "U", "SEMICOLON", "BACKSLASH"]:
		await p.key(k)
		await p.idle(0.5)
		if p.panel() == "" and not p.v._is_any_modal_open():
			print("[hour] page %s does not open" % k)
		await p.close_all()
	await folk(4)
	await p.go(ValleyDeeds.NOTICE_BOARD_POS, 1.4)
	await p.key("E")
	await p.idle(0.8)
	look("the board", 400)
	await p.close_all()
	print("[hour] F5 %s F9 %s" % [await p.save_key(), await p.load_key()])
	while p.played_min() < 60:
		await folk(2)
		await p.idle(5.0)
	print("[hour] an hour later: %s; told %s" % [JSON.stringify(p.body_state()), str(p.toasts.slice(-6).map(func(x: Dictionary) -> String: return String(x.text)))])
