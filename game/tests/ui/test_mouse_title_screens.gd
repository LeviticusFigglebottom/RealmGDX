extends "res://tests/ui/test_pad_reach_all_screens.gd"
## The Title's screens by the mouse alone (docs/cloud/t/MOUSE_ONLY.md): Title, New Journey's pages with the Advanced
## window, Load Journey, Credits, World Codex, Co-op, Settings on every tab, the Mod Manager, the creator's pages. The
## pointer gets hold of everything on each, and each is reached and left by clicks (MouseReachAudit).
##   godot --headless --path game --script res://tests/ui/test_mouse_title_screens.gd   (exit = failures)

const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")


func _look(tag: String, screen: Control) -> void:
	await _frames(4)
	var r: Dictionary = await Mouse.reach(screen, _vp)
	_ok((r["missed"] as Array).is_empty() and int(r["held"]) > 0, "%s: the pointer gets hold of all %d things%s" % [tag, int(r["held"]),
		": MISSED " + Mouse.summary(r["missed"]) if not (r["missed"] as Array).is_empty() else ""])
	for k: String in r["key_only"]:
		print("  KEYCAP %s | %s" % [tag, k])


func _press(root_c: Node, what: String, tag: String) -> bool:
	var b := Mouse.find_button(root_c, what)
	var why := await Mouse.click(_vp, b)
	await _frames(5)
	return _ok2(why == "", "%s: a click on '%s'%s" % [tag, what, " (%s)" % why if why != "" else ""])


func _ok2(cond: bool, msg: String) -> bool:
	_ok(cond, msg)
	return cond


func _run() -> void:
	print("=== test_mouse_title_screens ===")
	InputBinder.new(true).apply_slot_to_input_map(0)
	_vp = SubViewport.new()
	_vp.size = Vector2i(1600, 900)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.gui_disable_input = false
	root.add_child(_vp)
	var tmp := OS.get_user_data_dir().path_join("mouse_title")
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
	menu.show_screen("title")
	var title := menu.get("_title_view") as Control
	await _look("Title", title)

	# New Journey: there and back by clicks
	if await _press(title, "NewGameButton", "Title"):
		var ng := menu.get("_new_game_view") as Control
		await _look("New Journey / Your realm", ng)
		menu.set_advanced_world_rules_open(true)
		var adv := menu.get("_advanced_view") as Control
		await _look("New Journey / Advanced", adv)
		var out := Mouse.way_out(adv)
		var why := await Mouse.click(_vp, out)
		await _frames(4)
		_ok(why == "" and not adv.is_visible_in_tree(), "New Journey / Advanced: a click on '%s' puts it away %s" % [(out as Button).text if out is Button else "nothing", why])
		menu.set_wizard_step(menu.STEP_ORIGIN)
		await _look("New Journey / Where you begin", ng)
		await _press(ng, "WizardBackButton", "New Journey / Where you begin")
		_ok(menu.current_wizard_step == menu.STEP_REALM, "New Journey: the click steps back to Your realm")
		await _press(ng, "WizardBackButton", "New Journey / Your realm")
		_ok(menu.current_screen == "title", "New Journey: the click goes back to the Title")

	for row: Array in [["load_game", "_load_view", "Load Journey"], ["credits", "_credits_view", "Credits"],
			["codex", "_codex_view", "World Codex"], ["coop", "_coop_view", "Co-op"]]:
		menu.show_screen(String(row[0]))
		var view := menu.get(String(row[1])) as Control
		await _look(String(row[2]), view)
		var out := Mouse.way_out(view)
		var why := await Mouse.click(_vp, out)
		await _frames(4)
		_ok(why == "" and menu.current_screen == "title", "%s: a click on '%s' goes back to the Title %s" % [row[2], (out as Button).text if out is Button else "nothing", why])
		menu.show_screen("title")
		await _frames(3)

	menu.show_screen("settings")
	await _frames(4)
	var sw := menu.settings_window()
	for tab: String in sw.call(&"tab_ids"):
		var tab_b := (sw as Control).find_child("Tab_" + tab, true, false) as Button
		var why := await Mouse.click(_vp, tab_b)
		await _frames(3)
		_ok(why == "" and String(sw.call(&"active_tab")) == tab, "Settings: a click turns to %s %s" % [tab, why])
		await _look("Settings / " + tab, sw)
	await Mouse.click(_vp, Mouse.way_out(sw))
	await _frames(4)
	_ok(not bool(sw.call(&"is_open")) and menu.current_screen == "title", "Settings: a click closes it")

	var mm := menu.open_mod_manager(tmp.path_join("no_mods"))
	await _look("Mod Manager", mm.window())
	await Mouse.click(_vp, Mouse.way_out(mm.window()))
	await _frames(4)
	_ok(not mm.is_open(), "Mod Manager: a click closes it")

	menu.show_screen("creator")
	await _frames(4)
	var cv := menu.get("_creator_view") as Control
	cv.call(&"open", 4242, ["Aldwyn Marsh"])
	await _frames(4)
	var win: Control = cv.get("window") as Control if cv.get("window") is Control else cv
	var seen := {}
	for b: Node in win.find_children("Tab_*", "Button", true, false):
		var nm := String(b.name)
		var tab := win.find_child(nm, true, false) as Button
		var why := await Mouse.click(_vp, tab)
		await _frames(4)
		seen[String(cv.get("page"))] = true
		_ok(why == "", "Character creator: a click on %s %s" % [nm, why])
		await _look("Character creator / %s" % String(cv.get("page")), win)
	_ok(seen.size() >= 4, "Character creator: clicks visit its pages (%s)" % str(seen.keys()))
	menu.queue_free()
	await _frames(3)
	print("MOUSE_TITLE_SCREENS_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)
