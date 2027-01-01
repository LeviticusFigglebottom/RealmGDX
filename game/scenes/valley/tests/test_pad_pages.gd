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
	await _key(KEY_TAB)
	u.check(int(sc.selection.get(lv.local_slot, -1)) == 1 and not lv.hud_orchestrator.is_photo_mode_open(),
		"spell select: Tab cycles to the next substance, and opens no photo mode", sc.selection)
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
	u.check(host.active_screen_id() == &"books", "hub: LB wraps back to the last word of the head, the shelf of books", host.active_screen_id())
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_UP)
	u.check(host.has_focus_inside(), "hub: the d-pad keeps focus inside the hub", _fname())
	var realm: Button = host.find_child("HostTab_realm", true, false) as Button
	realm.grab_focus()
	await _pad(JOY_BUTTON_A)
	u.check(host.active_screen_id() == &"market", "hub: A on Realm opens its first page", host.active_screen_id())
	var tab := host.get_tab_button(&"council")
	if tab != null and tab.is_visible_in_tree():
		tab.grab_focus()
	await _pad(JOY_BUTTON_A)
	u.check(host.active_screen_id() == &"council", "hub: A on a focused tab opens that page", host.active_screen_id())
	(host.find_child("HostTab_books", true, false) as Button).grab_focus()
	await _pad(JOY_BUTTON_A)
	var bb: Button = host.find_child("HubBookButton", true, false) as Button
	var wb: Button = host.find_child("HubWorldlineButton", true, false) as Button
	u.check(bb != null and bb.is_visible_in_tree() and wb != null and wb.is_visible_in_tree() and bb.focus_mode == Control.FOCUS_ALL,
		"hub: the Chronicle Book and the Worldline lie on the shelf and take focus")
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


## The focused choice is one the card marks as a crime or an attack.
func _on_harm() -> bool:
	return _focus() != null and bool(_focus().get_meta(&"harm", false))


## Every business of the town after hours: all it offers then is the theft, and the pad does not start on it.
func _shut_shops(lv: LivingValley) -> void:
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	var orch := lv.hud_orchestrator
	var bad: Array[String] = []
	var tempted := 0
	var by_day := lv.atmosphere_rig.get_hour()
	var held := lv.atmosphere_rig.clock_paused
	lv.atmosphere_rig.set_hour(22.0, true)          # a shutter is forced by night only (town_life.json break_in: 21 to 4)
	await _settle(2)
	for b: Dictionary in tl.businesses(lv):
		if String(b["sid"]) != TownLife.VALLEY_SID:
			continue
		if tl.is_open_now(lv, b):
			continue
		tl.open_card(lv, b)
		await _settle(1)
		for i in (orch.interaction_card.call(&"choice_ids") as PackedStringArray).size():
			var cb := orch.interaction_card.call(&"choice_button_at", i) as Button
			if not cb.disabled:
				tempted += 1 if bool(cb.get_meta(&"harm", false)) else 0
				break
		if _on_harm() or not _inside(orch.interaction_card):
			bad.append("%s: %s" % [String(b["name"]), _fname()])
		await _pad(JOY_BUTTON_B)
	lv.atmosphere_rig.set_hour(by_day, held)
	await _settle(2)
	u.check(tempted > 0 and bad.is_empty(), "shut shops: the first open choice is a theft on %d cards, and none starts the pad on it" % tempted, bad)


## Presses the d-pad down, then up, at most once past every choice, until focus is on the choice `id`.
func _dpad_to(card: Control, id: String) -> bool:
	var n: int = (card.call(&"choice_ids") as PackedStringArray).size() + 1
	for dir: JoyButton in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP]:
		for _i in n:
			var f := _focus()
			if f != null and String(f.get_meta(&"choice_id", "")) == id:
				return true
			await _pad(dir)
	return false


## A market stall with its keeper behind it now: {front, keeper, keeper_pos}; {} when none is manned within 30 s.
func _manned_stall(lv: LivingValley) -> Dictionary:
	var dp := lv.deeds_presenter
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000:
		var obs := dp.observers()
		var places: Object = lv.ai_director.residents.get(&"places")
		for i in int(places.call(&"anchor_count", "market", "stall_front")):
			var front := dp.stall_front_at(i, lv.player_actor.global_position.y)
			var keeper := ValleyPeople.stall_keeper_near(lv.session.deeds.ensure(), obs, front, ValleyDeedsPresenter.STALL_REACH_M)
			for o: Dictionary in obs:
				if keeper != 0 and int(o.id) == keeper:
					return {"front": front, "keeper": keeper, "keeper_pos": o.pos}
		await _settle(10)
	return {}


## At the granary, on a side where the key's words are the granary's: who stands nearer (a man of the town lives his day
## there) is spoken to first, so one walks round him.
func _stand_at_granary(lv: LivingValley) -> void:
	var c := ValleyDeeds.GRANARY_POS
	for off: Vector2 in [Vector2(-5, 1), Vector2(-5, -3), Vector2(-3, 5), Vector2(3, 5), Vector2(5, 1), Vector2(5, -3), Vector2(0, -5)]:
		_stand(lv, c.x + off.x, c.z + off.y)
		await _settle(2)
		if lv.interact_prompt().to_lower().contains("granary"):
			return


func _cards(lv: LivingValley) -> void:
	var orch := lv.hud_orchestrator
	var s: ValleySession = lv.session
	# ---- the granary with no grain in the pack: the one act left is a crime, so focus waits on the way out. X then A
	# (the same thumb, a moment later) steps away; the fire is one d-pad step down, and stays the player's own choice.
	await _stand_at_granary(lv)
	u.check(s.deeds.pack_grain(0) == 0, "granary: no grain in the pack", s.deeds.pack_grain(0))
	var close_btn: Button = orch.ensure_interaction_card().get(&"window").close_button
	var log0 := s.deeds.log.size()
	await _pad(JOY_BUTTON_X)
	u.check(orch.is_interaction_card_open(), "granary: X opens the card")
	u.check(_focus() == close_btn and not _on_harm(), "granary: no grain: focus waits on the way out, not on the fire", _fname())
	await _pad(JOY_BUTTON_A)
	u.check(not orch.is_interaction_card_open() and s.deeds.log.size() == log0 and not bool(s.get_structure_state(0).get("granary_burned", false)),
		"granary: X then A leaves; nothing burns and no deed is written", s.deeds.log.size())
	await _pad(JOY_BUTTON_X)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	u.check(_focus() == orch.interaction_card.call(&"choice_button", "burn") and _on_harm(), "granary: the fire is one step down", _fname())
	# PLANTED FAULT: the same card with the act unmarked puts the first focus on the fire again.
	var burn := orch.interaction_card.call(&"choice_button", "burn") as Button
	burn.set_meta(&"harm", false)
	u.check(orch.interaction_card.call(&"focus_first_choice") == burn, "granary: planted: an unmarked fire takes the first focus (the old fault)", _fname())
	await _pad(JOY_BUTTON_B)
	u.check(not orch.is_interaction_card_open(), "granary: B closes the card")
	await _key(KEY_E)
	u.check(orch.is_interaction_card_open() and _focus() == close_btn, "granary: E opens it again, the fire marked again", _fname())
	await _key(KEY_ESCAPE)
	u.check(not orch.is_interaction_card_open() and not lv.pause_menu.visible, "granary: Esc closes the card")
	s.surfaces.credit_goods(0, &"grain", 2)
	if s.deeds.pack_grain(0) > 0 and await _card_nav(lv, "granary with grain", true):
		u.check(_focus() == orch.interaction_card.call(&"choice_button", "deliver"), "granary: with grain, focus is on giving it", _fname())
		await _pad(JOY_BUTTON_B)
	else:
		u.check(false, "granary: grain in the pack", s.deeds.pack_grain(0))
	await _shut_shops(lv)
	# ---- the notice board card: A takes the first notice
	_stand(lv, ValleyDeeds.NOTICE_BOARD_POS.x, ValleyDeeds.NOTICE_BOARD_POS.z + 2.0)
	await _settle(2)
	if await _card_nav(lv, "notice board", true):
		var first: Button = orch.interaction_card.call(&"choice_button_at", 0) as Button
		var qid := String(first.get_meta(&"choice_id", "")).trim_prefix("accept:") if first != null else ""
		await _pad(JOY_BUTTON_A)
		await _settle(2)
		for _i in 180:                  # a story of the town is told to the journal once a second (ValleyStories.POLL_S)
			if String(s.quest_log.get_entry(0, qid).get("status", "")) == "active":
				break
			await _settle(1)
		u.check(qid != "" and String(s.quest_log.get_entry(0, qid).get("status", "")) == "active", "notice board: A takes the focused notice into the journal", qid)
		u.check(orch.is_interaction_card_open() and _inside(orch.interaction_card), "notice board: the card stays open and keeps focus after the choice", _fname())
		await _pad(JOY_BUTTON_DPAD_DOWN)
		u.check(_inside(orch.interaction_card), "notice board: the d-pad moves on the card")
		await _pad(JOY_BUTTON_B)
		u.check(not orch.is_interaction_card_open(), "notice board: B closes the card")
	# ---- a stall: X at a manned stall opens its card; the d-pad walks down to the theft, then A. Where the theft
	# stands on the card is the stall's own business (cloud W's goods come before it): it is found by what it is.
	var dl: ValleyDeeds = s.deeds
	var card: Control = orch.interaction_card
	var st := await _manned_stall(lv)
	u.check(not st.is_empty(), "stall: a keeper stands behind a counter in the market")
	if st.is_empty():
		return
	var kp: Vector3 = st["keeper_pos"]
	var at: Vector3 = (st["front"] as Vector3).lerp(Vector3(kp.x, (st["front"] as Vector3).y, kp.z), 0.35)
	_stand(lv, at.x, at.z)
	lv.player_actor.face_yaw = atan2(kp.x - at.x, kp.z - at.z)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _settle(1)
	if not await _card_nav(lv, "stall", true):
		return
	await _pad(JOY_BUTTON_DPAD_DOWN)
	u.check(_focus() == card.call(&"choice_button_at", 1), "stall: the d-pad moves to the second choice", _fname())
	var steal := card.call(&"choice_button", "steal") as Button
	u.check(steal != null and not steal.disabled, "stall: the card offers the theft", card.call(&"choice_ids"))
	if steal == null:
		return
	# PLANTED FAULT: a theft the pad cannot focus is not found by the same walk.
	steal.focus_mode = Control.FOCUS_NONE
	u.check(not await _dpad_to(card, "steal"), "stall: planted: a mouse-only choice is not reached by the d-pad", _fname())
	steal.focus_mode = Control.FOCUS_ALL
	u.check(await _dpad_to(card, "steal"), "stall: the d-pad reaches the theft among the goods", _fname())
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
	# ---- the arrest: the next morning the watch knows, and a guard walks over. His card is a word with the man at
	# your side (131e15fd: more than 8 m from him it is put away), so it is waited for, not opened from afar.
	dl.advance_to_hour(9)
	u.check(not dl.arrest_goal(lv.local_slot).is_empty(), "arrest: the watch holds a warrant for the thief the next morning (seed 42)")
	u.check(await _arrest_card(lv, 240.0), "arrest: the guard walks up and his card opens", dl.arrest_goal(lv.local_slot))
	if not _is_arrest(card):
		return
	u.check(_focus() == card.call(&"choice_button_at", 0), "arrest: focus lands on the first answer", _fname())
	await _key(KEY_DOWN)
	u.check(_focus() == card.call(&"choice_button_at", 1), "arrest: Down moves to the next answer", _fname())
	await _pad(JOY_BUTTON_B)
	u.check(not orch.is_interaction_card_open(), "arrest: B closes the card")
	# He is still at your side, so he asks again; an answer by A ends it.
	u.check(await _arrest_card(lv, 10.0), "arrest: the guard does not leave without an answer")
	u.check(await _dpad_to(card, "arrest:pay"), "arrest: the d-pad reaches the fine", card.call(&"choice_ids"))
	await _pad(JOY_BUTTON_A)
	await _settle(2)
	u.check(dl.arrest_goal(lv.local_slot).is_empty() and not orch.is_interaction_card_open(), "arrest: A pays the fine, the warrant is closed and the card with it",
		dl.arrest_goal(lv.local_slot))


func _is_arrest(card: Control) -> bool:
	return "arrest:resist" in (card.call(&"choice_ids") as PackedStringArray)


## Waits until the watch's own card is open (the guard has come), at most `timeout_s`.
func _arrest_card(lv: LivingValley, timeout_s: float) -> bool:
	var orch := lv.hud_orchestrator
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout_s * 1000.0):
		if orch.is_interaction_card_open() and _is_arrest(orch.interaction_card):
			await _settle(2)
			return true
		await _settle(2)
	return false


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
	if orphans != 0:      # name them: 2 were seen under heavy load (22 December), never on a quiet machine
		for id: int in Node.get_orphan_node_ids():
			var o := instance_from_id(id) as Node
			if o != null:
				var held: Array = []
				for k: StringName in o.get_meta_list():
					held.append("%s=%s" % [k, str(o.get_meta(k)).left(80)])
				print("ORPHAN %s '%s' script %s children %d meta %s pos %s" % [o.get_class(), o.name, str(o.get_script()), o.get_child_count(), str(held), str((o as Node3D).position) if o is Node3D else "-"])
	u.check(errs == 0 and orphans == 0, "zero script errors and zero orphan nodes after teardown", "errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	quit(u.finish())
