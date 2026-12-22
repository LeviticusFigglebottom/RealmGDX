extends SceneTree
## Leaving asks before play is lost, and the save keys answer over an open page (QA AUDIT_PLAYTEST_2, "Return to Title asks
## nothing"; the lead's point 6). New Journey by the wizard's buttons, real key events, the menus' own buttons.
##   LA1  after some play "Return to Title" and "Quit to Desktop" ask; Esc and Stay give the menu back, nothing has left
##   LA2  Save and leave: the title, and Continue has the journey as it was left (his health, the minute)
##   LA3  just saved: no question, the title at once
##   LA4  Leave: the title, and the save is the older one
##   LA5  a save that fails says so, and he is still there; Stay
##   LA6  inside the Flagon the same question; Save and leave
##   LA7  F5 over a talk and every page writes the save and says so; F9 there says what to do, and loads nothing
##   LA8  the vault, which keeps no save: Leave or Stay only
##   LA9  a fight folds the first day's card to its line, and it stays folded; a step begun in the fight is shown after it
##   LA10 planted: a scene that does not answer is left without a question (what every menu did)
##   godot --headless --path game --script res://tests/ui/test_leaving_asks.gd

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const ScenePauseMenuT := preload("res://ui/hud/scene_pause_menu.gd")
const PAGES := {"I": KEY_I, "J": KEY_J, "K": KEY_K, "L": KEY_L, "M": KEY_M}

var _passed := 0
var _failed := 0
var la: RealmLauncher
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String, detail: Variant = "") -> bool:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gid, what, str(detail)])
	return cond


func _frames(n := 6) -> void:
	for _i in n:
		await process_frame


func _key(kc: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)
	await _frames(6)


func _play(s: float) -> void:
	var t0 := v.unsaved_play_s()
	while v.unsaved_play_s() < t0 + s:
		await process_frame


func _press(menu: Node, node_name: String) -> void:
	(menu.find_child(node_name, true, false) as Button).pressed.emit()
	await _frames(3)


func _titled() -> bool:
	return la.active_world == null and la.menu_node != null and la.menu_node.visible


func _continue(path: String) -> bool:
	la.load_world_from_save(path)
	await _frames(20)
	v = la.active_world as LivingValley
	return v != null


func _run() -> void:
	await _frames(2)
	var tmp := OS.get_user_data_dir().path_join("leaving_asks")
	DirAccess.make_dir_recursive_absolute(tmp)
	la = FD.make_launcher(self, tmp, "la")
	await _frames(3)
	var j: Dictionary = FD.wizard_journey(la, "old_empire", 11, 0, "market_craft")
	await _frames(4)
	v = la.active_world as LivingValley
	if not _ok("LA0", bool(j.get("ok", false)) and v != null, "New Journey boots the valley", j.get("error", "")):
		quit(1)
		return
	var ori := ValleyOrientation.of(v)
	if ori.line().offer_pending(0):
		ori.choose("begin")
	await _frames(40)

	# ---- LA9 the card in a fight
	var ov: OnboardingOverlay = v.hud_orchestrator.onboarding_overlay
	var full0: bool = not ov.compact_quest and ov._body_lbl.visible
	var foe: Dictionary = v.combat_encounters._fighters[0]
	foe["aggro"] = true
	foe["target_slot"] = 0
	ori._sync_card()
	var folded: bool = ov.compact_quest and not ov._body_lbl.visible and ov._title_lbl.text.contains("1 of 8")
	var line_said := ov._title_lbl.text
	foe["aggro"] = false
	ori._sync_card()
	await _frames(3)
	var stays: bool = ov.compact_quest and not ov._body_lbl.visible
	foe["aggro"] = true
	ori._sync_card()
	ori.line().record(0, "at_flagon")
	ori._sync_card()
	var new_folded: bool = ov.compact_quest
	foe["aggro"] = false
	ori._sync_card()
	_ok("LA9", full0 and folded and stays and new_folded and not ov.compact_quest and ov._body_lbl.visible, "in a fight the card is one line; a new step waits for its end",
		[full0, folded, line_said, stays, new_folded, ov.compact_quest])

	# ---- LA1
	await _play(3.0)
	var pm := v.pause_menu
	var q: LeaveQuestion = pm._leave_q
	await _key(KEY_ESCAPE)
	await _press(pm, "MainMenuButton")
	var asked1 := q.visible and not pm._main_view.visible and not _titled() and q.save_btn.visible
	var words := q.words.text
	await _key(KEY_ESCAPE)
	var back1: bool = not q.visible and pm._main_view.visible and pm.visible
	await _press(pm, "QuitDesktopButton")
	var asked2 := q.visible
	await _press(pm, "StayButton")
	var fits: bool = pm.fits_viewport()
	_ok("LA1", asked1 and back1 and asked2 and not q.visible and pm.visible and fits and not _titled(), "both ways out ask, Esc and Stay go back to the menu", [asked1, back1, asked2, fits, words])
	pm.close()

	# ---- LA7 the keys over pages
	var bad: Array = []
	var path := v.quick_save_path()
	await _key(KEY_F5)
	var opened := 0
	var places: Array[String] = ["talk", "board", "codex", "ledger", "book"]
	places.append_array(PAGES.keys())
	for w: String in places:
		match w:
			"talk":
				for k: String in v.ai_director.residents.by_key:
					var npc: int = v.session.deeds.person_by_key(k)
					if npc != 0 and not ValleyTalk.of(v).talk_to(npc).is_empty() and ValleyTalk.of(v).is_open():
						break
			"board":
				v.deeds_presenter.open_board()
			"codex":
				v.action_open_codex()
			"ledger":
				v.action_toggle_realm_ledger()
			"book":
				v.action_toggle_book()
			_:
				await _key(PAGES[w])
		await _frames()
		if not (v._is_any_modal_open() or ValleyTalk.of(v).is_open()):
			bad.append([w, "did not open"])
			continue
		opened += 1
		if v._over_page != null:
			v._over_page.visible = false
		var before := FileAccess.get_md5(path)
		v.player_actor.vitals.hp = 40.0 + opened
		await _key(KEY_F5)
		var saved: bool = FileAccess.get_md5(path) != before and v._over_page != null and v._over_page.visible and v._over_page.words.text == "Journey saved."
		var body := v.player_actor
		await _key(KEY_F9)
		var held: bool = v.player_actor == body and v._over_page != null and v._over_page.words.text.begins_with("Close this first. Then F9")
		if not (saved and held):
			bad.append([w, saved, held, v._over_page.words.text if v._over_page != null else "nothing said"])
		for _i in 4:
			if ValleyTalk.of(v).is_open():
				ValleyTalk.of(v).close()
			v.deeds_presenter.close_card() if v.deeds_presenter.has_method(&"close_card") else null
			if v.hud_orchestrator.is_interaction_card_open():
				await _key(KEY_ESCAPE)
			v.hud_orchestrator.close_screens()
			v.hud_orchestrator.close_codex()
			v.hud.close_all_overlays()
			v.sync_modal_input_state(true)
			await _frames(2)
	_ok("LA7", bad.is_empty() and opened == places.size(), "F5 and F9 answer over %d open things" % opened, bad)

	# ---- LA2 save and leave, LA3 nothing to ask, LA4 leave
	await _play(3.0)
	v.player_actor.vitals.hp = 37.0
	await _key(KEY_ESCAPE)
	await _press(v.pause_menu, "MainMenuButton")
	await _press(v.pause_menu, "SaveAndLeaveButton")
	await _frames(6)
	var titled2 := _titled()
	var back := await _continue(path)
	_ok("LA2", titled2 and back and is_equal_approx(v.player_actor.vitals.hp, 37.0), "Save and leave: the title, and Continue has it as it was", [titled2, back, v.player_actor.vitals.hp if back else -1.0])
	await _frames(30)
	v.action_quick_save(true)
	v.pause_menu.open()
	await _press(v.pause_menu, "MainMenuButton")
	await _frames(6)
	_ok("LA3", _titled(), "just saved: the title at once")
	await _continue(path)
	v.player_actor.vitals.hp = 12.0
	await _play(3.0)
	v.pause_menu.open()
	await _press(v.pause_menu, "MainMenuButton")
	var asked4: bool = v.pause_menu._leave_q.visible
	await _press(v.pause_menu, "LeaveButton")
	await _frames(6)
	var titled4 := _titled()
	await _continue(path)
	_ok("LA4", asked4 and titled4 and is_equal_approx(v.player_actor.vitals.hp, 37.0), "Leave: the save is the older one", [asked4, titled4, v.player_actor.vitals.hp])

	# ---- LA5
	await _play(3.0)
	v.quick_save_base = tmp.path_join("a_file").path_join("under_it.rlmsav")
	var fa := FileAccess.open(tmp.path_join("a_file"), FileAccess.WRITE)
	fa.store_string("not a folder")
	fa.close()
	v.pause_menu.open()
	await _press(v.pause_menu, "MainMenuButton")
	await _press(v.pause_menu, "SaveAndLeaveButton")
	var q5: LeaveQuestion = v.pause_menu._leave_q
	_ok("LA5", not _titled() and q5.visible and q5.words.text.contains("could not be saved"), "a save that fails says so and does not leave", q5.words.text)
	await _press(v.pause_menu, "StayButton")
	v.pause_menu.close()
	v.quick_save_base = ""

	# ---- LA6 the Flagon
	await _frames(10)
	var door := FlagonDoor.of(v)
	var e := door.entry()
	v.world.teleport_player(v.player_actor, (e["outside"] as Vector3) + Vector3(0.0, 0.1, 0.0))
	await _frames(20)
	la.enter_interior("sunken_flagon")
	var n := 0
	while la.active_scene_id != "inn" and n < 900:
		await process_frame
		n += 1
	var inn: Node = la.active_world
	await _frames(20)
	inn.menu.open()
	inn.set(&"_unsaved_s", 200.0)
	await _press(inn.menu, "ArchTitle")
	var q6: LeaveQuestion = inn.menu._leave_q
	var asked6 := q6.visible and q6.words.text.begins_with("The last 3 minutes of play are not saved.")
	await _press(inn.menu, "SaveAndLeaveButton")
	await _frames(6)
	_ok("LA6", asked6 and _titled(), "inside the Flagon the same question, and Save and leave writes the journey", [la.active_scene_id, asked6, _titled()])

	# ---- LA8, LA10
	var host := ScenePauseMenuT.Host.new()
	var left := [0]
	host.on_return = func() -> void: left[0] += 1
	var vp: ValleyPauseMenu = ScenePauseMenuT.new().setup(host, "The Sunken Vault", "Under the hill", true)
	root.add_child(vp)
	await _frames(2)
	vp.open()
	await _press(vp, "MainMenuButton")
	var q8: LeaveQuestion = vp._leave_q
	var only_two: bool = q8.visible and not q8.save_btn.visible and q8.words.text.contains("kept from the hour you set out") and left[0] == 0
	await _press(vp, "LeaveButton")
	_ok("LA8", only_two and left[0] == 1, "the vault asks too, with nothing to save", [only_two, left[0], q8.words.text])
	paused = false
	var deaf := LeaveQuestion.new()
	_ok("LA10", not deaf.ask(Node.new(), Control.new(), Callable()), "planted: a scene without an answer is left as before")
	deaf.free()
	vp.queue_free()
	la.queue_free()
	await _frames(4)
	print("LEAVING ASKS: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _passed + _failed, _failed])
	quit(1 if _failed > 0 else 0)
