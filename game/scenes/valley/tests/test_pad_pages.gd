extends SceneTree
## Lane b-pad gate: every player page added in the slice week is reachable and usable with a gamepad and with the
## keyboard alone, in the real LivingValley, headless, by InputEvents pushed through the root viewport (no direct
## calls to open, move or press, except where the page's open path is the world itself and is gated elsewhere):
##   - spell select: d-pad right cycles Flame / Tide / Storm; 5 / 6 / 7 on the keyboard;
##   - the hub: I or Back opens it with focus on the page; E / Q and the shoulders switch tabs; arrows / d-pad move
##     focus; Enter / A on a tab opens it; Esc / B closes;
##   - the Chronicle Book: F11, or Back then X (the hub's "Chronicle Book"); focus on the open chapter's ribbon;
##     arrows / d-pad move; Enter / A turns to a chapter; E / RB step chapters; Page Down / right stick turn a folio;
##     Esc / B closes;
##   - the Worldline: F8, or Back then Y; focus on the page; Down / right stick read on; Esc / B closes;
##   - the granary, notice board, stall and arrest cards: X / E opens; focus on the first choice; d-pad / arrows move;
##     A / Enter takes a choice; B / Esc closes;
##   - the notice board window (the writs): focus on the writ being read; d-pad moves; B closes;
##   - talk (WS3, the S09 DialoguePanel): X in front of a resident opens it; d-pad moves; A answers; B says farewell.
## Zero script errors, zero orphan nodes.
##   godot --headless --path game --script res://scenes/valley/tests/test_pad_pages.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const U := preload("res://people/tests/t_util.gd")

var _log: Logger = null
var u = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _stand(lv: LivingValley, x: float, z: float) -> void:
	var y := float(lv.world.landscape.ground_y_at(x, z)) + 0.1
	lv.world.teleport_player(lv.player_actor, Vector3(x, y, z))


# ------------------------------------------------------------------ input


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
	await _settle(2)


func _pad(btn: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = btn
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		root.push_input(e)
	await _settle(2)


func _stick(axis: JoyAxis, value: float) -> void:
	for v in [value, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.device = 0
		e.axis = axis
		e.axis_value = v
		root.push_input(e)
	await _settle(2)


func _focus() -> Control:
	return root.gui_get_focus_owner()


func _inside(c: Node) -> bool:
	var f := _focus()
	return f != null and c != null and (f == c or c.is_ancestor_of(f))


func _fname() -> String:
	var f := _focus()
	return String(f.get_path()) if f != null else "<none>"


# ------------------------------------------------------------------ pages


func _spell_select(lv: LivingValley) -> void:
	var sc: ValleySpellCaster = lv._valley_spells()
	lv.action_equip_weapon_in_slot(4, "spell_staff", "steel", "")      # a caster's bar: the staff on 4, his spells on 5 to 7
	for sp: String in ValleyGear.SPELLS:
		lv.valley_gear.gear.quick_spell(sp)
	lv.action_select_spell(0)
	var i0 := int(sc.selection.get(lv.local_slot, -1))
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	var i1 := int(sc.selection.get(lv.local_slot, -1))
	u.check(i0 == 0 and i1 == 1, "spell select: the d-pad right cycles to the next substance (Flame -> Tide)", [i0, i1])
	await _key(KEY_7)
	u.check(int(sc.selection.get(lv.local_slot, -1)) == 2, "spell select: 7 picks Storm", sc.selection)
	await _key(KEY_5)
	u.check(int(sc.selection.get(lv.local_slot, -1)) == 0, "spell select: 5 picks Flame", sc.selection)
	# Tab is not checked here: in the valley the orchestrator's photo mode (debug_freecam_toggle) also sits on Tab
	# and takes it first (README, findings). The keyboard picks spells with 5 / 6 / 7.
	await _key(KEY_6)
	u.check(int(sc.selection.get(lv.local_slot, -1)) == 1, "spell select: 6 picks Tide", sc.selection)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	u.check(int(sc.selection.get(lv.local_slot, -1)) == 0, "spell select: the d-pad right wraps Storm -> Flame", sc.selection)


func _hub(lv: LivingValley) -> void:
	var orch := lv.hud_orchestrator
	var host := orch.screens_host
	# keyboard
	await _key(KEY_I)
	u.check(host.is_open() and host.active_screen_id() == &"inventory", "hub: I opens the inventory page", host.active_screen_id())
	u.check(host.has_focus_inside(), "hub: focus lands inside the hub on open (keyboard)", _fname())
	await _key(KEY_E)
	u.check(host.active_screen_id() == &"map" and host.has_focus_inside(), "hub: E steps to the next tab and focus follows", [host.active_screen_id(), _fname()])
	await _key(KEY_Q)
	u.check(host.active_screen_id() == &"inventory", "hub: Q steps back a tab", host.active_screen_id())
	var f0 := _focus()
	await _key(KEY_DOWN)
	await _key(KEY_RIGHT)
	u.check(host.has_focus_inside(), "hub: arrows keep focus inside the hub", [f0.name if f0 != null else "", _fname()])
	await _key(KEY_ESCAPE)
	u.check(not host.is_open() and not orch.is_any_modal_open(), "hub: Esc closes it")
	# gamepad
	await _pad(JOY_BUTTON_BACK)
	u.check(host.is_open() and host.has_focus_inside(), "hub: Back (View) opens it with focus on the page", [host.active_screen_id(), _fname()])
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	u.check(host.active_screen_id() == &"map" and host.has_focus_inside(), "hub: RB steps to the next tab, focus follows", host.active_screen_id())
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	u.check(host.active_screen_id() == &"crime", "hub: LB wraps back to the Realm group's last tab", host.active_screen_id())
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_UP)
	u.check(host.has_focus_inside(), "hub: the d-pad keeps focus inside the hub", _fname())
	var tab := host.get_tab_button(&"council")
	if tab != null and tab.is_visible_in_tree():
		tab.grab_focus()
	await _pad(JOY_BUTTON_A)
	u.check(host.active_screen_id() == &"council", "hub: A on a focused tab opens that page", host.active_screen_id())
	var bb: Button = host.find_child("HubBookButton", true, false) as Button
	var wb: Button = host.find_child("HubWorldlineButton", true, false) as Button
	u.check(bb != null and bb.is_visible_in_tree() and wb != null and wb.is_visible_in_tree() and bb.focus_mode == Control.FOCUS_ALL,
		"hub: the Chronicle Book and Worldline buttons show in the header and take focus")
	await _pad(JOY_BUTTON_B)
	u.check(not host.is_open(), "hub: B closes it")


func _book(lv: LivingValley) -> void:
	var hud := lv.hud
	var orch := lv.hud_orchestrator
	# gamepad: Back -> X
	await _pad(JOY_BUTTON_BACK)
	await _pad(JOY_BUTTON_X)
	var book: ChronicleBook = hud._book_ctrl
	u.check(hud._book_modal != null and hud._book_modal.visible and not orch.is_screens_open(), "book: Back then X opens the Chronicle Book from the hub")
	u.check(_focus() != null and _focus() == book.focus_target(), "book: focus lands on the open chapter's ribbon (pad)", _fname())
	var ch0 := book.current_chapter
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	u.check(book.current_chapter == posmod(ch0 + 1, ChronicleBook.CHAPTER_KEYS.size()) and _focus() == book.focus_target(),
		"book: RB steps to the next chapter and focus follows its ribbon", [ch0, book.current_chapter])
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	var moved := _focus()
	u.check(moved != null and moved != book.focus_target() and _inside(hud._book_modal), "book: the d-pad moves focus along the ribbons", _fname())
	var want := book._tab_buttons.find(moved)
	await _pad(JOY_BUTTON_A)
	u.check(want >= 0 and book.current_chapter == want, "book: A opens the focused chapter", [want, book.current_chapter])
	book.set_chapter(0)
	var pages := book.get_page_count()
	await _stick(JOY_AXIS_RIGHT_Y, 1.0)
	u.check(book.current_page == mini(1, pages - 1), "book: the right stick turns a folio (%d in this chapter)" % pages, book.current_page)
	await _pad(JOY_BUTTON_B)
	u.check(not hud._book_modal.visible and not hud.is_any_overlay_open(), "book: B closes it")
	# keyboard: F11
	await _key(KEY_F11)
	u.check(hud._book_modal.visible and _focus() == book.focus_target(), "book: F11 opens it with focus on the ribbon", _fname())
	await _key(KEY_RIGHT)
	var k_moved := _focus()
	var k_want := book._tab_buttons.find(k_moved)
	await _key(KEY_ENTER)
	u.check(k_want >= 0 and book.current_chapter == k_want, "book: Right then Enter opens the next chapter", [k_want, book.current_chapter])
	var c1 := book.current_chapter
	await _key(KEY_E)
	u.check(book.current_chapter == posmod(c1 + 1, ChronicleBook.CHAPTER_KEYS.size()), "book: E (next tab) steps the chapter", book.current_chapter)
	book.set_chapter(0)
	await _key(KEY_PAGEDOWN)
	u.check(book.current_page == mini(1, book.get_page_count() - 1), "book: Page Down turns a folio", book.current_page)
	await _key(KEY_ESCAPE)
	u.check(not hud._book_modal.visible and not lv.pause_menu.visible, "book: Esc closes it (and does not open the pause menu)")


func _worldline(lv: LivingValley) -> void:
	var hud := lv.hud
	await _pad(JOY_BUTTON_BACK)
	await _pad(JOY_BUTTON_Y)
	var sc: ScrollContainer = hud._ledger_modal.find_child("WorldlineLedgerScroll", true, false) as ScrollContainer
	u.check(hud._ledger_modal.visible and not lv.hud_orchestrator.is_screens_open(), "worldline: Back then Y opens it from the hub")
	u.check(_focus() == sc, "worldline: focus lands on the page (pad)", _fname())
	var room := sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page
	var v0 := sc.scroll_vertical
	await _stick(JOY_AXIS_RIGHT_Y, 1.0)
	u.check(room <= 0.5 or sc.scroll_vertical > v0, "worldline: the right stick reads on (room %.0f)" % room, [v0, sc.scroll_vertical])
	await _pad(JOY_BUTTON_B)
	u.check(not hud._ledger_modal.visible, "worldline: B closes it")
	await _key(KEY_F8)
	u.check(hud._ledger_modal.visible and _focus() == sc, "worldline: F8 opens it with focus on the page", _fname())
	sc.scroll_vertical = 0
	await _key(KEY_DOWN)
	u.check(room <= 0.5 or sc.scroll_vertical > 0, "worldline: Down reads on", sc.scroll_vertical)
	await _key(KEY_PAGEDOWN)
	u.check(_focus() == sc, "worldline: Page Down keeps focus on the page")
	await _key(KEY_ESCAPE)
	u.check(not hud._ledger_modal.visible and not lv.pause_menu.visible, "worldline: Esc closes it")


func _card_nav(lv: LivingValley, label: String, open_pad: bool) -> bool:
	# Somebody who steps into the way has the key first (ValleyKeyGate's rule): a farewell, a step back to the spot, again.
	var at := lv.player_actor.global_position
	for _t in 6:
		if open_pad:
			await _pad(JOY_BUTTON_X)
		else:
			await _key(KEY_E)
		var talk := ValleyTalk.of(lv)
		if not talk.is_open():
			break
		talk.close()
		await create_timer(1.5).timeout
		_stand(lv, at.x, at.z)
		await _settle(2)
	var card: Control = lv.hud_orchestrator.interaction_card
	var open := lv.hud_orchestrator.is_interaction_card_open()
	u.check(open, "%s: %s opens the card" % [label, "X" if open_pad else "E"])
	if not open:
		return false
	var first: Button = card.call(&"choice_button_at", 0) as Button
	u.check(_inside(card) and (_focus() == first or first == null or first.disabled), "%s: focus lands on the first choice" % label, _fname())
	return true


func _cards(lv: LivingValley) -> void:
	var orch := lv.hud_orchestrator
	var s: ValleySession = lv.session
	# ---- the granary: open by pad, move, close by pad; again by keyboard
	_stand(lv, ValleyDeeds.GRANARY_POS.x - 5.0, ValleyDeeds.GRANARY_POS.z + 1.0)
	await _settle(2)
	if await _card_nav(lv, "granary", true):
		await _pad(JOY_BUTTON_DPAD_DOWN)
		u.check(_inside(orch.interaction_card), "granary: the d-pad keeps focus on the card", _fname())
		await _pad(JOY_BUTTON_B)
		u.check(not orch.is_interaction_card_open(), "granary: B closes the card")
	if await _card_nav(lv, "granary", false):
		await _key(KEY_UP)
		u.check(_inside(orch.interaction_card), "granary: Up keeps focus on the card", _fname())
		await _key(KEY_ESCAPE)
		u.check(not orch.is_interaction_card_open() and not lv.pause_menu.visible, "granary: Esc closes the card")
	# ---- the notice board card: A takes the first notice
	_stand(lv, ValleyDeeds.NOTICE_BOARD_POS.x, ValleyDeeds.NOTICE_BOARD_POS.z + 2.0)
	await _settle(2)
	if await _card_nav(lv, "notice board", true):
		var first: Button = orch.interaction_card.call(&"choice_button_at", 0) as Button
		var qid := String(first.get_meta(&"choice_id", "")).trim_prefix("accept:") if first != null else ""
		await _pad(JOY_BUTTON_A)
		await _settle(2)
		u.check(qid != "" and String(s.quest_log.get_entry(0, qid).get("status", "")) == "active", "notice board: A takes the focused notice into the journal", qid)
		u.check(orch.is_interaction_card_open() and _inside(orch.interaction_card), "notice board: the card stays open and keeps focus after the choice", _fname())
		await _pad(JOY_BUTTON_DPAD_DOWN)
		u.check(_inside(orch.interaction_card), "notice board: the d-pad moves on the card")
		await _pad(JOY_BUTTON_B)
		u.check(not orch.is_interaction_card_open(), "notice board: B closes the card")
	# ---- a stall: down the card by d-pad to the theft, then A
	var dl: ValleyDeeds = s.deeds
	var keeper := int(dl.person_by_key("vela_loom"))
	lv.deeds_presenter.open_stall(keeper)
	await _settle(2)
	var card: Control = orch.interaction_card
	u.check(orch.is_interaction_card_open() and _focus() == card.call(&"choice_button_at", 0), "stall: focus lands on the first choice", _fname())
	await _pad(JOY_BUTTON_DPAD_DOWN)
	u.check(_focus() == card.call(&"choice_button_at", 1), "stall: the d-pad moves to the second choice", _fname())
	for _i in 24:                # the theft, wherever the lanes' own choices put it on the card
		if _focus() != null and String(_focus().get_meta(&"choice_id", "")) == "steal":
			break
		await _pad(JOY_BUTTON_DPAD_DOWN)
	u.check(_focus() != null and String(_focus().get_meta(&"choice_id", "")) == "steal", "stall: the d-pad reaches the theft", _fname())
	# Whether somebody looks just then hangs on where the townsfolk stand (test_crime_seen, test_fix_crime judge that); this
	# suite needs the watch's card, so here the theft is seen.
	dl.store.knobs["player.crime_witnesses"] = "omniscient"
	var thefts_before := s.deeds.log.filter(func(r): return String(r.kind) == "Theft").size()
	await _pad(JOY_BUTTON_A)
	await _settle(2)
	var thefts := s.deeds.log.filter(func(r): return String(r.kind) == "Theft").size()
	u.check(thefts == thefts_before + 1, "stall: A takes the focused choice (a Theft deed)", [thefts_before, thefts])
	if orch.is_interaction_card_open():
		await _pad(JOY_BUTTON_B)
	# ---- the arrest: the next morning the watch knows
	dl.advance_to_hour(9)
	# The card is a word with the guard at his side: with him far off the game puts it away (or he walks up and opens another).
	var wg: Object = lv.ai_director.residents.call(&"agent", String(dl.arrest_goal(lv.local_slot).get("guard_key", "")))
	if wg != null:
		wg.set(&"pos", lv.player_actor.global_position + Vector3(1.2, 0.0, 0.0))
	var ar: Dictionary = lv.deeds_presenter.open_arrest()
	lv.deeds_presenter._resist_grace = 600.0    # and he does not ask twice while the other pages are tried
	await _settle(2)
	if bool(ar.get("ok", false)) and orch.is_interaction_card_open():
		u.check(_focus() == card.call(&"choice_button_at", 0), "arrest: focus lands on the first answer", _fname())
		await _key(KEY_DOWN)
		u.check(_focus() == card.call(&"choice_button_at", 1), "arrest: Down moves to the next answer", _fname())
		await _pad(JOY_BUTTON_B)
		u.check(not orch.is_interaction_card_open(), "arrest: B closes the card")
	else:
		u.check(false, "arrest: the watch comes for the thief the next morning (seed 42)", ar.get("error", ""))


func _notice_window(lv: LivingValley) -> void:
	var orch := lv.hud_orchestrator
	var res := lv.action_open_notice_board()
	await _settle(3)
	var view: Control = orch.notice_board_view
	u.check(bool(res.get("ok", false)) and orch.is_notice_board_open(), "writs: the notice board window opens")
	u.check(_inside(view), "writs: focus lands on the writ being read", _fname())
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	u.check(_inside(view), "writs: the d-pad moves inside the board", _fname())
	var f := _focus()
	if f is Button and not (f as Button).disabled:
		await _pad(JOY_BUTTON_A)
		u.check(orch.is_notice_board_open(), "writs: A works the focused control and the board stays open")
		u.check(_inside(view), "writs: focus comes back to the board after it rebuilds", _fname())
		await _pad(JOY_BUTTON_DPAD_UP)
		u.check(_inside(orch.find_child("NoticeBoardWindow", true, false)), "writs: the d-pad still moves inside the board's window", _fname())
	await _pad(JOY_BUTTON_B)
	u.check(not orch.is_notice_board_open(), "writs: B closes the board")


func _talk(lv: LivingValley) -> void:
	var talk := ValleyTalk.of(lv)
	var orch := lv.hud_orchestrator
	var res := talk._residents()
	var opened := false
	for a: ValleyResidents.Agent in res.agents:
		if a.phase != ValleyResidents.PH_AT or a.activity == "stall_front" or lv.session.deeds.person_by_key(a.key) == 0:
			continue
		var at := a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.5
		var y := float(lv.world.landscape.ground_y_at(at.x, at.z)) + 0.1
		lv.world.teleport_player(lv.player_actor, Vector3(at.x, y, at.z))
		lv.player_actor.face_yaw = atan2(a.pos.x - at.x, a.pos.z - at.z)
		lv.player_actor.rotation.y = lv.player_actor.face_yaw
		lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		await _settle(1)
		await _pad(JOY_BUTTON_X)
		if talk.is_open():
			opened = true
			break
		if orch.is_any_modal_open():   # something else was in reach: put it away and try the next resident
			orch.close_interaction_card()
			orch.close_screens()
			await _settle(1)
	u.check(opened and orch.is_dialogue_open(), "talk: X in front of a resident opens the talk panel")
	if not opened:
		return
	var btns: Array = talk.panel.choice_buttons()
	u.check(not btns.is_empty() and _inside(talk.panel), "talk: focus lands on the panel's choices", _fname())
	var before := _focus()
	await _pad(JOY_BUTTON_DPAD_DOWN)
	u.check(_inside(talk.panel) and (btns.size() < 2 or _focus() != before), "talk: the d-pad moves down the choices", _fname())
	var lines_before := (talk.last_response.get("lines", []) as Array).duplicate()
	await _pad(JOY_BUTTON_A)
	await _settle(2)
	u.check(talk.last_response.get("lines", []) != lines_before or not talk.is_open(), "talk: A says the focused choice")
	if talk.is_open():
		await _pad(JOY_BUTTON_B)
		for _i in 30:
			await create_timer(0.1).timeout
			if not talk.is_open():
				break
		await _settle(2)
	u.check(not talk.is_open() and not orch.is_dialogue_open(), "talk: B says farewell and the panel shuts")


func _run() -> void:
	u = U.new("pad_pages")
	_log = _Log.new()
	OS.add_logger(_log)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var tmp := OS.get_user_data_dir().path_join("b_pad_pages_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(6)
	u.check(InputMap.has_action(&"menu_scroll_up") and InputMap.has_action(&"menu_scroll_down"), "the scroll pair is in the InputMap")
	await _spell_select(lv)
	await _hub(lv)
	await _book(lv)
	await _cards(lv)
	await _worldline(lv)
	await _notice_window(lv)
	await _talk(lv)
	u.check(not lv.pause_menu.visible and not lv.hud.is_any_overlay_open() and not lv.hud_orchestrator.is_any_modal_open(),
		"every page closed again; nothing left open")
	# ---- teardown ----
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(3)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	var errs := _log.call(&"error_count") as int
	u.check(errs == 0 and orphans == 0, "zero script errors and zero orphan nodes after teardown", "errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	quit(u.finish())
