extends "res://tests/qa/pt2/pt_starts.gd"
## QA for SP's V15 and V13. part=life who=beggar|noble: New Journey, "Choose Where You Begin", the card of somebody who lives there
## (the first whose trade holds the word), begun; the evening as that person: pages, people, who knows him. part=open: "The Open
## World": from the arrival he goes where his eyes lead (the marks on the map, then the places round the town), and uses what has words.

func _run() -> void:
	var part := "life"
	var who := "beggar"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			part = s.trim_prefix("part=")
		if s.begins_with("who="):
			who = s.trim_prefix("who=")
	p = PT.new(self, "life_" + part + who)
	if part == "open":
		if await p.boot_clicks("sandbox", 1):
			await open_world()
	elif await live_as(who):
		look("on arrival")
		print("[start] body %s | items %s" % [JSON.stringify(p.body_state()), JSON.stringify(p.items())])
		for k: String in ["J", "K", "I", "P", "O"]:
			await p.key(k)
			await p.idle(0.7)
			look("page %s" % k, 900)
			await p.close_all()
			await p.idle(0.2)
		await folk(5)
		print("[start] F5 %s, F9 %s" % [await p.save_key(), await p.load_key()])
		await p.idle(1.5)
		print("[start] after F9 %s" % JSON.stringify(p.body_state()))
		await p.key("J")
		await p.idle(0.7)
		look("page J after F9 (only what is new)", 500)
		await p.close_all()
	print("[start] errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)


func live_as(who: String) -> bool:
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
	var hit: Button = null
	var trades: Array = []
	for round_n in 12:                                  # the page's list, and "more" where it has one
		for b: Button in menu.find_children("*", "Button", true, false):
			if not b.is_visible_in_tree() or b.disabled or not (b.toggle_mode or b.name == "Choose"):
				continue
			var card := b.get_parent()
			var words: Array = []
			for l: Node in card.find_children("*", "Label", true, false):
				words.append((l as Label).text)
			var t := " / ".join(words)
			if t != "" and not trades.has(t.left(60)):
				trades.append(t.left(60))
			if hit == null and t.containsn(who) and not t.begins_with("Who you are"):
				hit = b
				print("[start] takes: %s" % t.left(300))
		if hit != null:
			break
		var more: Button = null
		for b2: Button in menu.find_children("*", "Button", true, false):
			if b2.is_visible_in_tree() and not b2.disabled and (b2.text.containsn("more") or b2.text.containsn("other")):
				more = b2
		if more == null:
			break
		more.pressed.emit()
		for _i in 20:
			await process_frame
	print("[start] lives offered: %s" % str(trades).left(1500))
	if hit == null:
		return false
	hit.pressed.emit()
	for _i in 20:
		await process_frame
	for _page in 5:
		var bs := menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and (b.text.containsn("begin") or b.name == "WizardNextButton"))
		if bs.is_empty() or la.active_world is LivingValley:
			break
		print("[start] presses '%s'" % (bs[-1] as Button).text)
		(bs[-1] as Button).pressed.emit()
		for _i in 60:
			await process_frame
	for _i in 30:
		await physics_frame
	p.v = la.active_world as LivingValley
	p.j = {"ok": p.v != null, "launcher": la, "v": p.v, "tmp": tmp}
	if p.v == null:
		return false
	p.t0_tick = p.tick()
	await p.frames(90)
	return true


func open_world() -> void:
	look("on arrival")
	p.tried_prompts.clear()
	var spots: Array = []
	for m: Variant in p.markers():
		print("[start] on his map: %s" % str(m).left(120))
	for r: float in [35.0, 90.0, 150.0]:
		for k in 6:
			spots.append(Vector3(sin(k * TAU / 6.0 + r) * r, 0, cos(k * TAU / 6.0 + r) * r))
	var found: Array = []
	for s: Vector3 in spots:
		if p.clock_str().begins_with("d2") or p.played_min() > 480:
			break
		await p.go(s, 3.0)
		var h := p.hud_prompt()
		if h == "" or found.has(h) or h.containsn("Talk to"):
			continue
		found.append(h)
		await p.key("E")
		await p.idle(1.0)
		look("found '%s' at %s" % [h, str(s.snappedf(1.0))], 420)
		await p.close_all()
	print("[start] found by walking: %s, %s, purse %d" % [str(found), p.clock_str(), p.purse()])
	print("[start] told: %s" % str(p.toasts.map(func(x: Dictionary) -> String: return String(x.text))).left(1800))
