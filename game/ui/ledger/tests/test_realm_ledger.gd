extends SceneTree
## The Realm Ledger (game/ui/ledger/) over a live 2-slot ValleySession: every page binds to its panel model and draws
## by the UI_STYLE rules, and its verbs go through the model (CommandBus) for the right slot only.
##
##   L1  every page of every chapter builds with a model and at least one card or designed empty state
##   L2  every status badge carries a mark and a word (colour never alone), and the mark is not the word
##   L3  every line of text on a page reads at >= 4.5:1 on the ground it sits on (cards, wells, notice)
##   L4  no text is clipped: labels on the pages wrap, none clip or trim
##   L5  the window keeps one rectangle on every page and chapter, centred in the safe frame, at 16:9 and 21:9
##   L6  keyboard and pad reach: every verb takes focus, a page opens with focus on it, chapter turn and close
##       actions work through PadNav (InputMap actions only)
##   L7  verbs act through the model for their own slot: muster, work a shift, pitch camp, sharpen, write a spell,
##       choose a discipline, a realm-house verb; slot 1 is untouched by slot 0's verbs
##   L8  zero orphan nodes after the hosts are freed
##   L9  the game's ways in: ValleyHUD.toggle_realm_ledger opens and closes it as a HUD overlay, and the hub window's
##       Realm Ledger header button shows while a scene listens and asks for it for its own slot
## Headless: godot --headless --path game --script res://ui/ledger/tests/test_realm_ledger.gd   (exit = failed checks)

const ValleySessionT := preload("res://scenes/valley/valley_session.gd")
const Specs := preload("res://ui/ledger/ledger_specs.gd")
const HostT := preload("res://ui/ledger/realm_ledger_host.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const Card := preload("res://ui/ledger/ledger_card.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")

const SHAPES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1080)]

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % msg)
	else:
		_failed += 1
		print("  FAIL: %s" % msg)


func _run() -> void:
	print("=== test_realm_ledger ===")
	var baseline := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var strings := UiStrings.new(true, "en", UiStrings.DEFAULT_BASE_DIR, true)
	var session := ValleySessionT.new()
	var boot := session.boot({"seed": 14042, "preset": "old_empire", "jump_in_year": 2, "player_slots": [0, 1],
		"starting_coin": 800, "advance_join_day": false})
	_ok(bool(boot.get("ok", false)), "boot a live 2-slot valley session")
	if not bool(boot.get("ok", false)):
		session.release()
		quit(1)
		return
	for shape: Vector2i in SHAPES:
		await _check_shape(shape, session, strings)
	await _check_verbs(session, strings)
	await _check_game_paths(session)
	session.release()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - baseline
	_ok(orphans <= 0, "L8 zero orphan nodes (delta=%d)" % orphans)
	print("REALM_LEDGER_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


func _viewport(shape: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = shape
	vp.size_2d_override = Vector2i(roundi(900.0 * float(shape.x) / float(shape.y)), 900)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.gui_disable_input = false
	root.add_child(vp)
	return vp


func _new_host(vp: SubViewport, session: Object, strings: UiStrings, slot: int) -> RealmLedgerHost:
	var host: RealmLedgerHost = HostT.new()
	host.player_slot = slot
	host.manage_mouse_mode = false
	host.input_enabled = false
	host.include_out_of_play = true   # this suite tests every page's model and verbs, the out-of-play ones too
	vp.add_child(host)
	host.bind({"session": session, "strings": strings})
	return host


func _check_shape(shape: Vector2i, session: Object, strings: UiStrings) -> void:
	var vp := _viewport(shape)
	var host := _new_host(vp, session, strings, 0)
	await process_frame
	var tag := "%dx%d" % [shape.x, shape.y]
	var canvas := Vector2(vp.size_2d_override)
	var safe := Metrics.safe_rect(canvas)
	var first_rect := Rect2()
	var same_rect := true
	var worst_rect := ""
	for pid: StringName in Specs.page_ids():
		host.open(pid)
		await process_frame
		await process_frame
		var page := host.get_page(pid)
		_ok(page != null and page.model != null, "L1 %s page %s binds a model" % [tag, pid])
		if page == null:
			continue
		var cards := page.all_cards()
		var drawn := _count_named(page, "Card_") + _count_empty(page)
		_ok(drawn > 0, "L1 %s page %s draws cards or a designed empty state" % [tag, pid])
		for c: Dictionary in cards:
			var st: Dictionary = c.get("status", {}) if c.get("status") is Dictionary else {}
			var mark := String(st.get("mark", ""))
			var word := String(st.get("word", ""))
			if mark == "" or word == "" or mark == word:
				_ok(false, "L2 %s %s card %s badge mark=%s word=%s" % [tag, pid, String(c.get("id", "")), mark, word])
		_check_text(page, "%s %s" % [tag, pid])
		var r := host.window().window_rect()
		if first_rect == Rect2():
			first_rect = r
		elif not r.is_equal_approx(first_rect):
			same_rect = false
			worst_rect = "%s: %s vs %s" % [pid, str(r), str(first_rect)]
		for b: Button in page.verb_buttons():
			if b.focus_mode != Control.FOCUS_ALL:
				_ok(false, "L6 %s %s verb %s takes focus" % [tag, pid, b.name])
	_ok(same_rect, "L5 %s window keeps one rectangle on every page %s" % [tag, worst_rect])
	_ok(safe.encloses(first_rect), "L5 %s window inside the safe frame (%s in %s)" % [tag, str(first_rect), str(safe)])
	var centre_off := absf(first_rect.get_center().x - canvas.x * 0.5)
	_ok(centre_off < 2.0, "L5 %s window centred (off by %.1f du)" % [tag, centre_off])
	_ok(first_rect.size.x < canvas.x - 2.0 * Metrics.SAFE or first_rect.size.y < canvas.y - 2.0 * Metrics.SAFE,
		"L5 %s the world stays visible round the window" % tag)
	await _check_pad(host, tag)
	host.queue_free()
	vp.queue_free()
	await process_frame


func _count_named(n: Node, prefix: String) -> int:
	var k := 1 if String(n.name).begins_with(prefix) else 0
	for ch in n.get_children():
		k += _count_named(ch, prefix)
	return k


func _count_empty(n: Node) -> int:
	var k := 1 if (n is Label and String(n.name).begins_with("Empty")) else 0
	for ch in n.get_children():
		k += _count_empty(ch)
	return k


func _ground_for(c: Control) -> Variant:
	var n: Node = c.get_parent()
	while n != null:
		if n is PanelContainer:
			var pc := n as PanelContainer
			var sb := pc.get_theme_stylebox(&"panel")
			var g: Variant = Card.ground_of(sb) if sb != null else null
			if g != null:
				return g
		n = n.get_parent()
	return null


func _check_text(page: Control, tag: String) -> void:
	var worst := 99.0
	var worst_txt := ""
	var clipped := 0
	var seen := 0
	var measured := 0
	var stack: Array[Node] = [page]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if not (n is Label) or not (n as Label).is_visible_in_tree() or (n as Label).text.strip_edges() == "":
			continue
		var lbl := n as Label
		seen += 1
		if lbl.clip_text or lbl.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
			clipped += 1
		var g: Variant = _ground_for(lbl)
		if g == null:
			continue
		measured += 1
		var ratio := Page.contrast(lbl.get_theme_color(&"font_color"), g as Color)
		if ratio < worst:
			worst = ratio
			worst_txt = lbl.text.substr(0, 40)
	_ok(worst >= 4.5, "L3 %s text contrast >= 4.5:1 (worst %.2f on '%s'; %d of %d lines measured)" % [tag, worst, worst_txt, measured, seen])
	_ok(seen == 0 or measured * 10 >= seen * 9, "L3 %s nearly every line has a measurable ground (%d of %d)" % [tag, measured, seen])
	_ok(clipped == 0, "L4 %s no clipped or trimmed text (%d)" % [tag, clipped])


func _press(host: RealmLedgerHost, action: StringName) -> bool:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	var nav: Node = host.get("_nav")
	return bool(nav.call(&"handle_event", ev))


func _check_pad(host: RealmLedgerHost, tag: String) -> void:
	# The game registers these from data/input/actions.json (InputBinder); a bare test tree has only ui_*.
	for a: StringName in [&"menu_tab_next", &"menu_tab_prev"]:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
	host.open(&"war_band")
	await process_frame
	await process_frame
	var f := host.get_viewport().gui_get_focus_owner()
	_ok(f != null and host.window().is_ancestor_of(f), "L6 %s the page opens with focus inside the window" % tag)
	var before := host.active_chapter()
	_ok(_press(host, &"menu_tab_next"), "L6 %s menu_tab_next is handled" % tag)
	_ok(host.active_chapter() != before, "L6 %s menu_tab_next turns the chapter (%s -> %s)" % [tag, before, host.active_chapter()])
	_press(host, &"menu_tab_prev")
	_ok(host.active_chapter() == before, "L6 %s menu_tab_prev turns back" % tag)
	_ok(_press(host, &"ui_cancel") and not host.is_open(), "L6 %s ui_cancel closes the ledger" % tag)


func _invoke_first(host: RealmLedgerHost, pid: StringName, verb: String) -> Dictionary:
	var page := host.get_page(pid)
	for c: Dictionary in page.all_cards():
		for b: Button in page.verb_buttons():
			if String(b.get_meta(&"verb_id", "")) == verb and not b.disabled:
				var n: Node = b
				while n != null and not n.has_meta(&"card_id"):
					n = n.get_parent()
				if n != null and String(n.get_meta(&"card_id")) == String(c.get("id", "")):
					return page.invoke(String(c.get("id", "")), verb)
	return {"ok": false, "message": "no enabled %s verb on %s" % [verb, pid]}


func _check_verbs(session: Object, strings: UiStrings) -> void:
	var vp := _viewport(Vector2i(1920, 1080))
	var h0 := _new_host(vp, session, strings, 0)
	var h1 := _new_host(vp, session, strings, 1)
	await process_frame
	for pid: StringName in [&"war_band", &"market", &"camp", &"spells", &"new_journey", &"artisans"]:
		h0.open(pid)
		h1.open(pid)
	await process_frame
	# A newcomer has met nothing yet: no homestead, craft, court or house page in the short index until they do.
	var early: Array = Specs.page_ids().filter(func(p: StringName) -> bool: return RealmLedgerHost.WhoMay.met(p, {}, h1.model_of))
	# Nine pages in play (data/ui/out_of_play.json); five of them are met on the first day.
	_ok(early.size() >= 4 and not early.any(
		func(p: StringName) -> bool: return String(p) in ["homestead", "workshop", "court", "depth", "heist", "institutions", "artisans"]),
		"L10 a newcomer's index is short: %s" % str(early))
	var band0: WarBandModel = h0.model_of(&"war_band")
	var band1: WarBandModel = h1.model_of(&"war_band")
	var b1_before: Dictionary = band1.summary_card()
	var r := _invoke_first(h0, &"war_band", "hire")
	_ok(bool(r.get("ok", false)) and String(r.get("message", "")) != "", "L7 hire through the war band page (%s)" % str(r.get("message", "")))
	_ok(int(band0.summary_card().get("living", 0)) >= 1, "L7 slot 0 now leads a fighter")
	_ok(int(band1.summary_card().get("living", 0)) == int(b1_before.get("living", 0)), "L7 slot 1's band is untouched")
	r = h0.get_page(&"war_band").invoke("warband.summary", "muster")
	_ok(String(r.get("message", "")) != "", "L7 muster answers in the player's words")

	var mkt: MarketTradeModel = h0.model_of(&"market")
	var coin_before := mkt.coin()
	r = _invoke_first(h0, &"market", "work_shift")
	_ok(bool(r.get("ok", false)), "L7 work a shift through the market page (%s)" % str(r.get("message", "")))
	_ok(mkt.coin() > coin_before, "L7 the shift's wage reaches slot 0's purse (%d -> %d)" % [coin_before, mkt.coin()])

	r = _invoke_first(h0, &"camp", "pitch")
	_ok(bool(r.get("ok", false)), "L7 pitch a shelter through the camp page (%s)" % str(r.get("message", "")))
	r = h0.get_page(&"camp").invoke("camp.summary", "sharpen")
	_ok(String(r.get("message", "")) != "", "L7 sharpen answers in the player's words")

	var craft := (session.get(&"game_session") as GameSession).get_subsystem(SpellCraft.SUB_NAME) as SpellCraft
	if craft != null:
		(craft._st(0)["schools"] as Array).append("cold")          # (the page offers what he was taught)
	h0.get_page(&"spells").refresh()
	r = h0.get_page(&"spells").invoke("spell.school.cold", "choose")
	_ok(bool(r.get("ok", false)) and (h0.model_of(&"spells") as SpellComposerModel).school == "cold", "L7 choose a school on the spell page")
	_ok((h1.model_of(&"spells") as SpellComposerModel).school == "heat", "L7 slot 1's spell choice is its own")
	var preview: Dictionary = (h0.model_of(&"spells") as SpellComposerModel).preview()
	r = h0.get_page(&"spells").invoke(String(preview.get("id", "")), "inscribe")
	_ok(bool(r.get("ok", false)), "L7 write the spell in the book (%s)" % str(r.get("message", "")))
	_ok(not (h0.model_of(&"spells") as SpellComposerModel).book().is_empty(), "L7 the spell is in slot 0's book")

	r = _invoke_first(h0, &"new_journey", "choose")
	_ok(bool(r.get("ok", false)), "L7 choose a discipline on the new journey page")

	var art: Object = h0.model_of(&"artisans")
	var acted := false
	for c: Dictionary in h0.get_page(&"artisans").all_cards():
		var ad: Variant = c.get("action_details", [])
		if ad is Array and not (ad as Array).is_empty():
			var op := String(((ad as Array)[0] as Dictionary).get("op", ""))
			r = h0.get_page(&"artisans").invoke(String(c.get("id", "")), "op_%s" % op)
			acted = String(r.get("message", "")) != ""
			break
	_ok(art != null and acted, "L7 a realm-house verb answers through its page (%s)" % str(r.get("message", "")))
	h0.queue_free()
	h1.queue_free()
	vp.queue_free()
	await process_frame


func _check_game_paths(session: Object) -> void:
	var hud: ValleyHUD = load("res://scenes/valley/valley_hud.gd").new()
	root.add_child(hud)
	await process_frame
	_ok(hud.toggle_realm_ledger(session), "L9 ValleyHUD opens the Realm Ledger")
	_ok(hud.is_any_overlay_open() and hud.realm_ledger() != null and hud.realm_ledger().is_open(), "L9 the ledger counts as a HUD overlay")
	hud.close_all_overlays()
	_ok(not hud.realm_ledger().is_open() and not hud.is_any_overlay_open(), "L9 closing the overlays closes the ledger")
	_ok(hud.toggle_realm_ledger(session, &"market") and hud.realm_ledger().active_page_id() == &"market", "L9 the HUD opens it at a named page")
	_ok(not hud.toggle_realm_ledger(session), "L9 a second toggle closes it")
	hud.queue_free()
	var host: PlayerScreensHost = load("res://ui/screens/player_screens_host.gd").new()
	host.manage_mouse_mode = false
	host.input_enabled = false
	host.player_slot = 1
	root.add_child(host)
	await process_frame
	_ok(not host.request_ledger(), "L9 the hub asks for nothing while no scene listens")
	var asked: Array[int] = []
	host.ledger_requested.connect(func(slot: int) -> void: asked.append(slot))
	host.open_screen(&"books")
	await process_frame
	var btn: Button = host.find_child("HubLedgerButton", true, false)
	_ok(btn != null and btn.visible and btn.text != "" and btn.focus_mode == Control.FOCUS_ALL, "L9 the shelf of books has a focusable line for the Realm Ledger")
	if btn != null:
		btn.pressed.emit()
	_ok(asked == [1], "L9 the hub button asks for the ledger of its own slot (%s)" % str(asked))
	host.queue_free()
	await process_frame
