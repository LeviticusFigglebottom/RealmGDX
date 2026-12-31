extends SceneTree
## B9 full gamepad reach, every player screen reachable from the Title (docs/cloud/t/REACH_B9.md). Real pad events
## only (InputEventJoypadButton through the root viewport, InputMap from data/input/actions.json via InputBinder):
##
##   P1  each Title screen (Title, New Journey's two pages and its Advanced window, Load Journey with a save on the
##       shelf, Settings on every tab, Credits, World Codex, Co-op, the character creator, the Mod Manager) opens with focus on it or
##       takes it on the first d-pad press; every button, slider, option and text field on it is reached by the d-pad
##       from there (PadReachAudit.reach); a window's X is exempt only because B closes the window (checked in P2)
##   P2  each screen closes with B (or steps back a page, as the game's Back does) and focus is not lost
##   P3  the Realm Ledger (the in-game pages: character, journal, codex, market, spells ...) as a HUD overlay: every
##       page of every chapter is d-pad reachable, the shoulders turn chapters, B closes
##   P5  the World Codex's filter words are walked one by one in every chapter, and a pressed word keeps the focus
##       (planted: an unjoined row); A on a line of the contents keeps the pad on it (planted: a list rewritten)
##   P4  planted fault: a window with a mouse-only button (focus_mode NONE) and one boxed off by focus neighbours
##       fails the reach check, naming both
## The in-world pages (hub tabs, Chronicle Book, Worldline, cards, notice board, talk) are gated by test_pad_pages.
## Headless: godot --headless --path game --script res://tests/ui/test_pad_reach_all_screens.gd   (exit = failures)

const MainMenuT := preload("res://scenes/menu/main_menu.gd")
const Reach := preload("res://polish/pad_reach_audit.gd")
const Specs := preload("res://ui/ledger/ledger_specs.gd")
const ValleySessionT := preload("res://scenes/valley/valley_session.gd")
const LeakAudit := preload("res://polish/l10n_leak_audit.gd")

## Controls a pad player does not need, with the reason: a window's own X and New Journey's Back, because B does
## the same and P2 proves it.
const EXEMPT := {"Close": "B closes the window", "WizardBackButton": "B steps back exactly as this button does (P2)"}

var _passed := 0
var _failed := 0
## A sized viewport: the headless root window has size 0, and d-pad focus search there divides by it.
var _vp: SubViewport = null
## B9 localisation: every screen walked here is also read for string-table key leaks (docs/cloud/t/REACH_B9.md).
var _leaks: Object = null
var _leak_hits: Array = []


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


func _frames(n := 3) -> void:
	for _i in n:
		await process_frame


func _pad(btn: JoyButton) -> void:
	Reach.push_pad(_vp, btn)
	await _frames(3)


func _focus_in(c: Node) -> bool:
	var f := _vp.gui_get_focus_owner()
	return f != null and c != null and (f == c or c.is_ancestor_of(f))


func _audit(tag: String, screen: Control) -> Dictionary:
	await _frames(3)
	if _leaks == null:
		_leaks = LeakAudit.new(UiPanelModel.shared_strings())
	_leak_hits.append_array(_leaks.scan_tree(screen, tag))
	var r: Dictionary = await Reach.reach(screen, _vp, EXEMPT)
	var un: Array = r["unreachable"]
	var start: String = r["start"]
	_ok(start != "", "P1 %s: focus is on the screen when it opens or after one d-pad press (%s)" % [tag, start if start != "" else "<none>"])
	var stuck: Array = r["stuck"]
	_ok(stuck.is_empty(), "P1 %s: every slider and option list steps on the d-pad and keeps focus%s" % [tag, (" STUCK: " + Reach.names(stuck, screen)) if not stuck.is_empty() else ""])
	_ok(un.is_empty() and (r["interactive"] as Array).size() > 0,
		"P1 %s: all %d controls reached by the d-pad (%d reached, %d moves; exempt: %s)%s" % [tag, (r["interactive"] as Array).size(),
			(r["reached"] as Array).size(), int(r["edges"]), ", ".join(r["exempted"]), (" UNREACHABLE: " + Reach.names(un, screen)) if not un.is_empty() else ""])
	return r


func _run() -> void:
	print("=== test_pad_reach_all_screens ===")
	var binder := InputBinder.new(true)
	binder.apply_slot_to_input_map(0)
	_vp = SubViewport.new()
	_vp.size = Vector2i(1600, 900)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.gui_disable_input = false
	root.add_child(_vp)
	await _planted()

	var tmp := OS.get_user_data_dir().path_join("b9_pad_reach")
	DirAccess.make_dir_recursive_absolute(tmp.path_join("saves/w1"))
	DirAccess.make_dir_recursive_absolute(tmp.path_join("prefs"))
	var env := SaveGame.build_envelope({
		"world_seed": 42, "tick": 1440 * 2, "theme_id": "fantasy", "registry_hash": 0,
		"game_build": "test", "schema_version": 2, "knob_table": "", "journal_cursor": 0,
		"player_slot_count": 1, "save_serial": 1, "save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "Belorgard", "world_id": "w1",
	}, [SaveGame.make_chunk("KNOB", "{}".to_utf8_buffer()), SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0]))])
	SaveGame.atomic_write(tmp.path_join("saves/w1/manual.rlmsav"), env["bytes"], false)

	var menu: MainMenu = MainMenuT.new()
	menu.saves_root = tmp.path_join("saves")
	menu.prefs_dir = tmp.path_join("prefs")
	_vp.add_child(menu)
	await _frames(4)

	# Title
	menu.show_screen("title")
	await _audit("Title", menu.get("_title_view") as Control)

	# New Journey, page 1 (Your realm) and page 2 (Where you begin), and the Advanced window
	menu.start_new_game_flow(1)
	await _frames(4)
	var ng := menu.get("_new_game_view") as Control
	await _audit("New Journey / Your realm", ng)
	menu.set_advanced_world_rules_open(true)
	await _frames(4)
	var adv := menu.get("_advanced_view") as Control
	if adv != null:
		await _audit("New Journey / Advanced", adv)
		await _pad(JOY_BUTTON_B)
		_ok(not adv.is_visible_in_tree() and menu.current_screen == "new_game", "P2 New Journey / Advanced: B closes the Advanced window, New Journey stays")
	menu.set_wizard_step(menu.STEP_ORIGIN)
	await _frames(4)
	await _audit("New Journey / Where you begin", ng)
	await _pad(JOY_BUTTON_B)
	_ok(menu.current_screen == "new_game" and menu.current_wizard_step == menu.STEP_REALM, "P2 New Journey: B steps back from Where you begin to Your realm")
	await _pad(JOY_BUTTON_B)
	_ok(menu.current_screen == "title", "P2 New Journey: B goes back to the Title")

	# Load Journey, Credits
	for row: Array in [["load_game", "_load_view", "Load Journey"], ["credits", "_credits_view", "Credits"],
			["codex", "_codex_view", "World Codex"], ["coop", "_coop_view", "Co-op"]]:
		menu.show_screen(String(row[0]))
		await _frames(4)
		var v := menu.get(String(row[1])) as Control
		await _audit(String(row[2]), v)
		if String(row[0]) == "codex":
			await _codex_words(v.find_children("*", "WorldCodexScreen", true, false)[0] as WorldCodexScreen)
		await _pad(JOY_BUTTON_B)
		_ok(menu.current_screen == "title", "P2 %s: B goes back to the Title" % String(row[2]))

	# Settings, every tab (the shoulders turn tabs)
	menu.show_screen("settings")
	await _frames(4)
	var sw := menu.settings_window()
	_ok(sw != null and bool(sw.call(&"is_open")), "Settings opens from the Title")
	if sw != null:
		var tabs: PackedStringArray = sw.call(&"tab_ids")
		var seen := {}
		for i in tabs.size():
			var tab := String(sw.call(&"active_tab"))
			seen[tab] = true
			await _audit("Settings / %s" % tab, sw)
			await _pad(JOY_BUTTON_RIGHT_SHOULDER)
		_ok(seen.size() == tabs.size(), "P1 Settings: RB visits every tab (%s of %s)" % [str(seen.keys()), str(tabs)])
		await _pad(JOY_BUTTON_B)
		_ok(not bool(sw.call(&"is_open")) and menu.current_screen == "title", "P2 Settings: B closes it and the Title is back")

	# Mod Manager over the Title
	var mm := menu.open_mod_manager(tmp.path_join("no_mods"))
	await _frames(4)
	await _audit("Mod Manager", mm.window())
	await _pad(JOY_BUTTON_B)
	_ok(not mm.is_open(), "P2 Mod Manager: B closes it")

	# Character creator (Who You Are), every page
	menu.show_screen("creator")
	await _frames(4)
	var cv := menu.get("_creator_view") as Control
	if cv != null and cv.has_method(&"open"):
		cv.call(&"open", 4242, ["Aldwyn Marsh"])
		await _frames(4)
		var pages_seen := {}
		for _i in 5:
			var pg := String(cv.get("page"))
			if pages_seen.has(pg):
				break
			pages_seen[pg] = true
			await _audit("Character creator / %s" % pg, cv.get("window") as Control if cv.get("window") is Control else cv)
			await _pad(JOY_BUTTON_RIGHT_SHOULDER)
		_ok(pages_seen.size() >= 4, "P1 Character creator: RB visits its pages (%s)" % str(pages_seen.keys()))
	menu.show_screen("title")
	await _frames(2)
	menu.queue_free()
	await _frames(2)

	await _ledger()
	_ok(_leak_hits.is_empty(), "L every screen above shows no string-table key ([missing:] or bare key) (%s)" % LeakAudit.summary(_leak_hits))
	print("PAD_REACH_ALL_SCREENS_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


## Presses d-pad right from the first word of `box`; true when it visits every word in reading order.
func _walks_row(box: Control) -> bool:
	(box.get_child(0) as Control).grab_focus()
	for i in box.get_child_count():
		if _vp.gui_get_focus_owner() != box.get_child(i):
			return false
		await _pad(JOY_BUTTON_DPAD_RIGHT)
	return true


## Whether the pad's focus is on the line of the codex's contents that says `text`.
func _on_line(scr: WorldCodexScreen, text: String) -> bool:
	var f := _vp.gui_get_focus_owner() as Button
	return f != null and f.get_parent() == scr._index_vbox and f.text == text


## P5: in every chapter of the World Codex the filter words are walked one by one, and a pressed word keeps the focus.
func _codex_words(scr: WorldCodexScreen) -> void:
	var first := scr.active_chapter
	var bad: Array[String] = []
	var rows := 0
	for cid: String in scr.model.get_chapter_order():
		scr.select_chapter(cid)
		await _frames(3)
		for box: Control in [scr._filter_pills_box, scr._sub_pills_box]:
			if not box.is_visible_in_tree() or box.get_child_count() == 0:
				continue
			rows += 1
			if not await _walks_row(box):
				bad.append("%s/%s" % [cid, box.name])
			var last := box.get_child(box.get_child_count() - 1) as Button
			var said := last.text
			last.grab_focus()
			await _pad(JOY_BUTTON_A)
			var f := _vp.gui_get_focus_owner() as Button
			if f == null or f.get_parent() != box or f.text != said:
				bad.append("%s/%s: A on '%s' loses the focus" % [cid, box.name, said])
			scr.set_filter_mode("all")
	_ok(rows > scr.model.get_chapter_order().size() and bad.is_empty(),
		"P5 World Codex: the d-pad walks every filter row word by word and A keeps its place (%d rows)%s" % [rows, (" BAD " + ", ".join(bad)) if not bad.is_empty() else ""])
	scr.select_chapter(first)
	await _frames(3)
	var row := scr._index_vbox.get_child(3) as Button
	var row_text := row.text
	row.grab_focus()
	await _pad(JOY_BUTTON_A)
	var kept := _on_line(scr, row_text) and _vp.gui_get_focus_owner() != row
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_ok(kept and _on_line(scr, (scr._index_vbox.get_child(4) as Button).text) and scr.get_selected_entry_id() == String(scr._visible_entries[3]["id"]),
		"P5 World Codex: A on a line of the contents opens its page, the pad stays on that line and steps on to the next (%s)" % row_text)
	# Planted fault: the contents written again without giving the line its focus back (as before) loses the place.
	scr._rebuild_index_list()
	_ok(not _on_line(scr, (scr._index_vbox.get_child(4) as Button).text), "P5 planted: a contents list rewritten under the focus loses the pad's place")
	await _frames(3)
	# Planted fault: without the joined words Godot's own search leaves the row (the fault P1 found: 3 words unreached).
	for b: Control in scr._sub_pills_box.get_children():
		b.focus_neighbor_left = NodePath()
		b.focus_neighbor_right = NodePath()
	_ok(not await _walks_row(scr._sub_pills_box), "P5 planted: an unjoined wrapped row of words is not walked by the d-pad")
	scr.select_chapter(first)
	await _frames(3)


func _ledger() -> void:
	var session := ValleySessionT.new()
	var boot := session.boot({"seed": 14042, "preset": "old_empire", "jump_in_year": 2, "player_slots": [0],
		"starting_coin": 800, "advance_join_day": false})
	_ok(bool(boot.get("ok", false)), "P3 boot a live valley session for the Realm Ledger")
	var host := RealmLedgerHost.new()
	host.player_slot = 0
	host.manage_mouse_mode = false
	_vp.add_child(host)
	host.bind({"session": session})
	await _frames(2)
	var bad: Array[String] = []
	var n := 0
	for pid: StringName in Specs.page_ids():
		host.open(pid)
		await _frames(3)
		var r: Dictionary = await Reach.reach(host.window(), _vp, EXEMPT)
		n += 1
		if r["start"] == "" or not (r["unreachable"] as Array).is_empty():
			bad.append("%s (%d of %d): %s" % [pid, (r["unreachable"] as Array).size(), (r["interactive"] as Array).size(), Reach.names(r["unreachable"], host.window(), 2)])
	_ok(bad.is_empty(), "P3 Realm Ledger: all %d pages fully d-pad reachable%s" % [n, (" BAD " + "; ".join(bad)) if not bad.is_empty() else ""])
	host.open(&"war_band")
	await _frames(3)
	var ch0 := host.active_chapter()
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	_ok(host.active_chapter() != ch0, "P3 Realm Ledger: RB turns the chapter (%s -> %s)" % [ch0, host.active_chapter()])
	await _pad(JOY_BUTTON_B)
	_ok(not host.is_open(), "P3 Realm Ledger: B closes it")
	host.queue_free()
	session.release()
	await _frames(2)


func _planted() -> void:
	var win := PanelContainer.new()
	win.size = Vector2(600, 400)
	_vp.add_child(win)
	var vb := VBoxContainer.new()
	win.add_child(vb)
	var a := Button.new()
	a.name = "A"
	a.text = "First"
	vb.add_child(a)
	var b := Button.new()
	b.name = "B"
	b.text = "Second"
	vb.add_child(b)
	var mouse_only := Button.new()
	mouse_only.name = "MouseOnly"
	mouse_only.text = "Mouse only"
	mouse_only.focus_mode = Control.FOCUS_NONE
	vb.add_child(mouse_only)
	var island := Button.new()
	island.name = "Island"
	island.text = "Boxed off"
	vb.add_child(island)
	await _frames(2)
	# Neighbours box the last one off: nothing leads to it.
	b.focus_neighbor_bottom = b.get_path_to(b)
	b.focus_next = b.get_path_to(a)
	a.focus_neighbor_top = a.get_path_to(a)
	for c: Button in [a, b]:
		c.focus_neighbor_left = c.get_path_to(c)
		c.focus_neighbor_right = c.get_path_to(c)
	a.grab_focus()
	var r: Dictionary = await Reach.reach(win, _vp, EXEMPT)
	var un_names: Array[String] = []
	for c: Control in r["unreachable"]:
		un_names.append(String(c.name))
	un_names.sort()
	_ok(un_names == ["Island", "MouseOnly"], "P4 planted: a mouse-only button and a boxed-off button fail the reach check (%s)" % str(un_names))
	_ok((r["stuck"] as Array).is_empty(), "P4 no slider on the planted window yet")
	# A page that writes its first button again while it is walked: the walk still knows where it began.
	b.focus_entered.connect(func() -> void: a.queue_free(), CONNECT_ONE_SHOT)
	a.grab_focus()
	var gone: Dictionary = await Reach.reach(win, _vp, EXEMPT)
	_ok(not is_instance_valid(a) and gone["start"] == "A", "P4 planted: the button the walk began on is written away under it, and the walk still names it (%s)" % gone["start"])
	a = Button.new()
	a.name = "A"
	a.text = "First"
	vb.add_child(a)
	vb.move_child(a, 0)
	await _frames(2)
	b.focus_next = b.get_path_to(a)
	var sl := HSlider.new()
	sl.name = "BareSlider"
	sl.max_value = 2.0
	sl.step = 0.1
	sl.custom_minimum_size = Vector2(200, 24)
	vb.add_child(sl)
	var sl2 := HSlider.new()
	sl2.name = "WiredSlider"
	sl2.max_value = 2.0
	sl2.step = 0.1
	sl2.custom_minimum_size = Vector2(200, 24)
	vb.add_child(sl2)
	(load("res://polish/pad_controls.gd") as GDScript).call(&"wire_slider", sl2)
	await _frames(2)
	sl.grab_focus()
	var r2: Dictionary = await Reach.reach(win, _vp, EXEMPT)
	var stuck_names: Array[String] = []
	for c: Control in r2["stuck"]:
		stuck_names.append(String(c.name))
	_ok(stuck_names == ["BareSlider"], "P4 planted: a slider the d-pad cannot step fails, a wired one passes (%s)" % str(stuck_names))
	for nm: String in ["BareOption", "WiredOption"]:
		var ob := OptionButton.new()
		ob.name = nm
		for it: String in ["One", "Two", "Three"]:
			ob.add_item(it)
		vb.add_child(ob)
		if nm == "WiredOption":
			(load("res://polish/pad_controls.gd") as GDScript).call(&"wire_option", ob)
	await _frames(2)
	sl.grab_focus()
	var r3: Dictionary = await Reach.reach(win, _vp, EXEMPT)
	var stuck3: Array[String] = []
	for c: Control in r3["stuck"]:
		stuck3.append(String(c.name))
	stuck3.sort()
	_ok(stuck3 == ["BareOption", "BareSlider"], "P4 planted: an option list the d-pad cannot step fails, a wired one passes (%s)" % str(stuck3))
	# A on a wired option list steps to the next choice and leaves the list closed (the d-pad cannot drive it).
	var wob := vb.find_child("WiredOption", true, false) as OptionButton
	wob.select(2)
	wob.grab_focus()
	await _frames(2)
	await _pad(JOY_BUTTON_A)
	_ok(wob.selected == 0 and not wob.get_popup().visible, "P4 a wired option list: A steps to the next choice, wrapping, list closed (selected=%d)" % wob.selected)
	win.queue_free()
	await _frames(2)
