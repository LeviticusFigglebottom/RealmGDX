extends "res://tests/qa/pt10/pu_across.gd"
## SP, grader F, 30 December: what he did is still seen after days, weeks and a season. deed=burn: E at the granary, "Set the thatch alight"; deed=give:
## a sack bought at the stall and given; deed=none: the CONTROL, the same rounds with no deed (whatever is said there too is no answer to him).
## Then on day 1, 3, 7, 21 and 60 the same round: the granary's words and card, the notice board, the market's price of grain, the journal, the
## page of his own deeds (F8), the Chronicle's book (F11) with "Ask why" by arrows and Enter, and four townspeople spoken to by E.
## HARNESS (what no player does): seed set; set down beside each thing, not walked; the days pass by the valley's own clock in one piece
## (as waiting does, without the nights' cards); a watchman's fine is paid from 40 crowns given him; 
const DAYS := [1, 3, 7, 21, 60]
var deed := "burn"
var la: RealmLauncher


func _texts(n: Node, out: Array) -> void:
	if out.size() > 500 or (n is CanvasItem and not (n as CanvasItem).visible) or (n is CanvasLayer and not (n as CanvasLayer).visible):
		return
	if n is Label and (n as Label).text.strip_edges() != "":
		out.append((n as Label).text.strip_edges().replace("\n", " "))
	elif n is RichTextLabel and (n as RichTextLabel).get_parsed_text().strip_edges() != "":
		out.append((n as RichTextLabel).get_parsed_text().strip_edges().replace("\n", " "))
	elif n is Button and (n as Button).text.strip_edges() != "":
		out.append("[" + (n as Button).text.strip_edges() + "]")
	for c: Node in n.get_children():
		_texts(c, out)


func said(n: Node, limit := 1600) -> String:
	var out: Array = []
	if n != null:
		_texts(n, out)
	return " | ".join(out).left(limit)


func beside(at: Vector3, wants: Array, r0 := 2.2) -> bool:
	for r: float in [r0, r0 + 1.4, r0 + 2.8]:
		for k in 8:
			var q := Vector3(at.x + cos(k * TAU / 8.0) * r, 0.0, at.z + sin(k * TAU / 8.0) * r)
			w.teleport_player(p.v.player_actor, Vector3(q.x, w.ground_y_at(q.x, q.z) + 0.1, q.z))
			p.look_at(at)
			await p.frames(12)
			for s: String in wants:
				if p.hud_prompt().containsn(s):
					return true
	return false


func card_of(at: Vector3, wants: Array) -> String:
	if not await beside(at, wants):
		return "(the key never came to it; it said '%s')" % p.hud_prompt()
	var pr := p.hud_prompt()
	await p.key("E")
	await p.idle(0.8)
	return "'%s' >> %s" % [pr, said(p.v.hud_orchestrator.interaction_card)]


func arrows_to(button: String) -> bool:
	for k: String in ["DOWN", "RIGHT", "RIGHT", "RIGHT", "UP", "LEFT", "UP", "RIGHT", "DOWN", "RIGHT", "RIGHT", "UP", "RIGHT"]:
		var f := root.gui_get_focus_owner()
		if f != null and String(f.name) == button:
			return true
		p.raw_key({"DOWN": KEY_DOWN, "RIGHT": KEY_RIGHT, "UP": KEY_UP, "LEFT": KEY_LEFT}[k], true)
		await p.frames(2)
		p.raw_key({"DOWN": KEY_DOWN, "RIGHT": KEY_RIGHT, "UP": KEY_UP, "LEFT": KEY_LEFT}[k], false)
		await p.frames(3)
	return root.gui_get_focus_owner() != null and String(root.gui_get_focus_owner().name) == button


func lines_about(t: String, wants: Array) -> Array:
	var out: Array = []
	for s: String in t.split(" | "):
		for x: String in wants:
			if s.containsn(x):
				out.append(s.left(330))
				break
	return out


func talk_round(day: int) -> void:
	var seen := {}
	for _k in 12:
		if seen.size() >= 5:
			break
		var best := {}
		var h := p.v.player_actor.global_position
		for o: Dictionary in p.v._deeds_presenter().observers():
			if not seen.has(str(o.id)) and (best.is_empty() or h.distance_to(o.pos) < h.distance_to(best.pos)):
				best = o
		if best.is_empty():
			break
		seen[str(best.id)] = true
		if not await beside(best.pos, ["talk", "speak"], 1.5):
			continue
		var pr := p.hud_prompt()
		await p.key("E")
		await p.idle(1.2)
		var t := said(p.v.hud_orchestrator, 1500)
		if not ValleyTalk.of(p.v).is_open() and not bool(p.v.hud_orchestrator.get(&"_dialogue_open")):
			print("[deed d%d] '%s' opened no talk: %s" % [day, pr, p.panel()])
			await p.close_all()
			continue
		print("[deed d%d] TALK %s: %s" % [day, pr, talk_words()])
		for b: Button in root.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and not b.disabled and (b.text.containsn("news") or b.text.containsn("rumour") or b.text.containsn("hear")):
				b.pressed.emit()
				await p.idle(1.0)
				print("[deed d%d]    asked '%s': %s" % [day, b.text if is_instance_valid(b) else "news", talk_words()])
				break
		await p.close_all()


func talk_words() -> String:
	var out: Array = []
	for n: Node in root.find_children("*", "Control", true, false):
		var nm := String(n.name).to_lower()
		if (nm.contains("dialog") or nm.contains("talk")) and (n as Control).is_visible_in_tree():
			_texts(n, out)
			break
	return " | ".join(out).left(1100)


func round_of(day: int) -> void:
	await p.close_all()
	var h := int(p.v.atmosphere_rig.get_hour())
	ValleyOrientation.pass_minutes(p.v, posmod(11 - h, 24) * 60)
	await p.idle(1.5)
	await p.close_all()
	var st: Dictionary = p.v.session.capture_four_surfaces(0)
	var dl := p.v.session.deeds
	print("\n[deed d%d] ===== %s; mood of the town %s, pressure %s, grain %s" % [day, p.clock_str(), str(int(dl.store.town_mood) / 10.0), str(dl.store.town_pressure), str(st.get("surface_1_prices")).left(200)])
	print("[deed d%d] GRANARY %s" % [day, await card_of(ValleyDeeds.GRANARY_POS, ["ranary", "fire", "ash", "ruin"])])
	await p.close_all()
	print("[deed d%d] BOARD %s" % [day, await card_of(ValleyDeeds.NOTICE_BOARD_POS, ["notice", "board"])])
	await p.close_all()
	await p.key("SEMICOLON")
	await p.idle(0.6)
	print("[deed d%d] MARKET %s" % [day, str(lines_about(said(p.v.hud_orchestrator, 9000), ["grain", "bread", "flour", "ration", "short"])).left(700)])
	await p.close_all()
	await p.key("J")
	await p.idle(0.6)
	print("[deed d%d] JOURNAL %s" % [day, said(p.v.hud_orchestrator.screens_host.active_screen(), 1200)])
	await p.close_all()
	await p.key("F8")
	await p.idle(0.6)
	print("[deed d%d] F8 %s" % [day, said(p.v.hud._ledger_modal, 2600)])
	await p.close_all()
	await p.key("F11")
	await p.idle(0.6)
	var words: Array = lines_about(said(p.v.hud._book_modal, 9000), ["granar", "fire", "burn", "grain", "you"])
	print("[deed d%d] BOOK (writer's) %s" % [day, str(words).left(900)])
	if await arrows_to("AskWhyButton"):
		await p.key("ENTER")
		await p.idle(0.4)
		var whys: Array = []
		var book: ChronicleBook = p.v.hud._book_ctrl
		for _i in mini(4, book.get_page_count()):
			var t: Array = []
			_texts(p.v.hud._book_modal, t)
			whys.append_array(t.filter(func(x: String) -> bool: return x.containsn("because") or x.containsn("granary")))
			p.raw_key(KEY_PAGEDOWN, true)
			await p.frames(2)
			p.raw_key(KEY_PAGEDOWN, false)
			await p.frames(4)
		print("[deed d%d] BOOK, asked why: %s" % [day, str(whys).left(1500)])
	else:
		print("[deed d%d] BOOK: the arrows never reach Ask why" % day)
	await p.close_all()
	await talk_round(day)
	print("[deed d%d] told meanwhile: %s" % [day, str(p.toasts.slice(-10).map(func(x: Dictionary) -> String: return String(x.text)))])


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("deed="):
			deed = s.trim_prefix("deed=")
	(preload("res://ui/kit/modal_card.gd") as GDScript).set(&"force", true)
	p = PT.new(self, "f_deed_" + deed)
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	la = p.j.launcher
	w = p.v.world
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	p.v.session.surfaces.credit_coin(0, 4000)
	p.v.session.purse.reconcile(0)
	await round_of(0)
	var there := await card_of(ValleyDeeds.GRANARY_POS, ["ranary"])
	print("[deed] the granary before: %s" % there)
	var did := false
	if deed == "burn":
		did = await p.press_card("burn")
	elif deed == "give":
		await p.close_all()
		for _i in 5:
			p.v.deeds_presenter.buy_grain()               # HARNESS: the stall's own sale, without the walk
		await card_of(ValleyDeeds.GRANARY_POS, ["ranary"])
		did = await p.press_card("deliver")
	await p.idle(4.0)
	print("[deed] DID IT %s (%s); on the screen: %s" % [did, deed, str(p.toasts.slice(-6).map(func(x: Dictionary) -> String: return String(x.text)))])
	await p.close_all()
	for _k in 40:                                          # the watch comes: he pays
		if deed != "burn":
			break
		await p.idle(1.0)
		if p.card_ids().size() > 0:
			print("[deed] a card comes: %s %s" % [p.card_text(), str(p.card_ids())])
			for id: String in p.card_ids():
				if id.contains("pay") or id.contains("fine"):
					await p.press_card(id)
					break
			await p.idle(1.5)
			await p.close_all()
			break
	var was := 0
	for d: int in DAYS:
		for _i in d - was:
			ValleyOrientation.pass_minutes(p.v, 1440)
			await p.frames(20)
			if p.panel() != "":
				var c := p.card_text()
				if c != "":
					print("[deed] on the way to day %d a card: %s %s" % [d, c, str(p.card_ids())])
				await p.close_all()
		was = d
		await round_of(d)
	print("[deed] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	quit(0)
