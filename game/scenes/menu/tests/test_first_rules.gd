extends SceneTree
## P88 and V02 on the real menu: the eight settings that change a player's life most stand on New Journey's first page,
## each with one plain line of what it changes, and are set there by keys and by pad (cloud T, docs/cloud/t/KNOBS.md).
##   FR1  the page a first timer sees shows eight settings, each with its name, a choice in words and its line, above the
##        Begin Journey button's page end; none of the lines names a file or a key
##   FR2  by pad: the d-pad reaches each of the eight and steps its choice; by keys: Enter opens the list, the arrows and
##        Enter take a choice
##   FR3  what is chosen is what the journey begins with (launch_new_world's overrides), and Advanced shows the same
##   FR4  picking another world keeps what the player chose here and shows that world's own values for the rest; a value
##        no choice names is listed as the world's own
##   FR5  Advanced > World Rules: every row shown carries its line from data/config/journey_words.json
##   FR6  planted: a setting whose line is taken away is caught by FR1's reading; a ninth setting shows as a ninth
##   godot --headless --path game --script res://scenes/menu/tests/test_first_rules.gd   (exit = failures)

const Reach := preload("res://polish/pad_reach_audit.gd")

var _passed := 0
var _failed := 0
var _vp: SubViewport = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, what: String, detail: Variant = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", what, str(detail) if not cond else ""])


func _frames(n := 3) -> void:
	for _i in n:
		await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		_vp.push_input(e)
		await process_frame
	await _frames(2)


func _pad(btn: JoyButton) -> void:
	Reach.push_pad(_vp, btn)
	await _frames(2)


## What stands on the page now, read as a player reads it: [{name, choice, line}], shown rows only.
static func read_rows(page: Control) -> Array:
	var out: Array = []
	for cell: Node in page.find_children("First_*", "Container", true, false):
		if not (cell as Control).is_visible_in_tree():
			continue
		var ob := cell.find_child("Choice", true, false) as OptionButton
		out.append({"name": (cell.find_child("RuleName", true, false) as Label).text, "choice": ob.get_item_text(ob.selected) if ob.selected >= 0 else "",
			"line": (cell.find_child("Line", true, false) as Label).text})
	return out


static func whole(rows: Array) -> bool:
	var names := {}
	for r: Dictionary in rows:
		names[r["name"]] = true
		if String(r["name"]).length() < 4 or String(r["choice"]) == "" or String(r["line"]).length() < 20 or String(r["line"]).contains("_") or String(r["line"]).contains("/"):
			return false
	return names.size() == 8 and rows.size() == 8


func _run() -> void:
	InputBinder.new(true).apply_slot_to_input_map(0)
	_vp = SubViewport.new()                 # a headless window has no size to lay a page out on
	_vp.size = Vector2i(1600, 900)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.gui_embed_subwindows = true
	root.add_child(_vp)
	var menu: MainMenu = (load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate()
	menu.saves_root = OS.get_user_data_dir().path_join("first_rules/saves")
	menu.prefs_dir = OS.get_user_data_dir().path_join("first_rules/prefs")
	menu.auto_quit_on_exit = false
	_vp.add_child(menu)
	await _frames(3)
	menu.start_new_game_flow(1)
	await _frames(5)
	var page := menu.get("_new_game_view") as Control
	var fr := page.find_child("FirstRules", true, false) as FirstRules
	var rows := read_rows(page)
	_ok(fr != null and whole(rows), "FR1 the first page shows eight settings, each with a choice in words and its line", rows)
	for r: Dictionary in rows:
		print("    %-22s %-22s %s" % [r["name"], r["choice"], r["line"]])
	var untouched := menu.schema_config.get_user_overrides()
	_ok(untouched.is_empty(), "FR1 showing them changes no rule", untouched)
	var cfg := menu.schema_config
	var defaults_named := true
	for key: String in JourneyWords.first_keys():
		var row: Dictionary = fr.rows[key]
		defaults_named = defaults_named and (row["values"] as Array).size() == int(row["own"])
	_ok(defaults_named, "FR1 what a journey starts with has its own words in each")

	# FR2 by pad: down from the worlds' cards through all eight.
	var first := (fr.rows[JourneyWords.first_keys()[0]] as Dictionary)["option"] as OptionButton
	var seen := {}
	(menu._preset_cards_buttons["old_empire"] as Button).grab_focus()
	await _frames(2)
	for _i in 30:
		var f := _vp.gui_get_focus_owner()
		for key: String in fr.rows:
			if (fr.rows[key] as Dictionary)["option"] == f:
				seen[key] = true
		if seen.size() == 8:
			break
		await _pad(JOY_BUTTON_DPAD_DOWN)
	_ok(seen.size() == 8 and cfg.get_user_overrides().is_empty(), "FR2 the d-pad goes down through all eight and changes none", seen.keys())
	first.grab_focus()
	await _frames(2)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_ok(String(cfg.get_value("combat.difficulty")) == "hard" and _vp.gui_get_focus_owner() == first, "FR2 by pad: right steps a fight from fair to hard and stays on it", cfg.get_value("combat.difficulty"))
	var needs := (fr.rows["player.needs"] as Dictionary)["option"] as OptionButton
	needs.grab_focus()
	await _frames(2)
	await _key(KEY_ENTER)
	var opened := needs.get_popup().visible
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	_ok(opened and String(cfg.get_value("player.needs")) == "full", "FR2 by keys: Enter opens the list, down and Enter take warmth, food and sleep", [opened, cfg.get_value("player.needs")])

	# FR4 another world keeps what he chose and brings its own for the rest.
	menu.select_preset("dark_age")
	await _frames(3)
	fr = page.find_child("FirstRules", true, false) as FirstRules
	var beasts := (fr.rows["monsters.pressure"] as Dictionary)["option"] as OptionButton
	_ok(String(cfg.get_value("combat.difficulty")) == "hard" and String(cfg.get_value("player.needs")) == "full"
		and String(cfg.get_value("monsters.pressure")) == "very_high" and beasts.get_item_text(beasts.selected) == "Everywhere",
		"FR4 another world: his two choices stay, its own beasts are shown", [cfg.get_value("player.needs"), cfg.get_value("combat.difficulty"), beasts.get_item_text(beasts.selected)])
	menu.select_preset("daggerfall_classic")
	await _frames(3)
	fr = page.find_child("FirstRules", true, false) as FirstRules
	var work := (fr.rows["quests.density"] as Dictionary)["option"] as OptionButton
	_ok(work.get_item_text(work.selected) == "This world's own: 1.5", "FR4 a value no choice names is listed as the world's own", work.get_item_text(work.selected))
	menu.select_preset("old_empire")
	await _frames(3)

	# FR5 and the same setting in Advanced.
	menu.set_advanced_world_rules_open(true)
	await _frames(4)
	var reg: Dictionary = menu.schema_ui_handle["widget_registry"]
	var adv: OptionButton = (reg["combat.difficulty"]["controls"] as Dictionary)["option"]
	_ok(adv.get_item_text(adv.selected) == "Hard", "FR3 Advanced shows the same setting as he left it", adv.get_item_text(adv.selected))
	var bare: Array = []
	for key: String in reg:
		var l := (reg[key]["row"] as Control).find_child("RuleLine", true, false) as Label
		if l == null or JourneyWords.line(key).length() < 20 or not l.text.ends_with(JourneyWords.line(key)):
			bare.append(key)
	_ok(bare.is_empty() and reg.size() > 100, "FR5 every rule of Advanced carries its line (%d)" % reg.size(), bare)
	menu.set_advanced_world_rules_open(false)
	await _frames(3)
	menu.set_wizard_step(1)
	await _frames(3)

	# FR3 the journey begins with them.
	var cap: Array = []
	menu.start_world.connect(func(c: Dictionary) -> void: cap.append(c))
	var res := menu.launch_new_world()
	var ov: Dictionary = (cap[0] as Dictionary).get("overrides", {}) if not cap.is_empty() else {}
	_ok(bool(res.get("ok", false)) and ov.get("combat.difficulty") == "hard" and ov.get("player.needs") == "full" and ov.size() == 2,
		"FR3 the journey begins with the two he chose and no other", [res.get("error", ""), ov])

	_planted()
	menu.show_screen("title")
	_vp.remove_child(menu)
	menu.free()
	await _frames(3)
	print("FIRST_RULES_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


## FR6: the reading above must see a missing line and a ninth setting.
func _planted() -> void:
	var cfg := M6SchemaConfig.new()
	cfg.load_all()
	cfg.apply_preset("old_empire")
	var good := FirstRules.make(cfg)
	root.add_child(good)
	var fine := whole(read_rows(good))
	good.free()
	((JourneyWords.doc()["rules"] as Dictionary)["player.needs"] as Dictionary)["line"] = ""
	var bad := FirstRules.make(cfg)
	root.add_child(bad)
	var caught := not whole(read_rows(bad))
	bad.free()
	JourneyWords.reload()
	(JourneyWords.doc()["first_page"] as Array).append({"key": "content.gore", "name": "Blood", "choices": [{"value": "low", "text": "Some"}, {"value": "off", "text": "None"}]})
	var nine := FirstRules.make(cfg)
	root.add_child(nine)
	var many := not whole(read_rows(nine)) and read_rows(nine).size() == 9
	nine.free()
	JourneyWords.reload()
	_ok(fine and caught and many, "FR6 planted: a line taken away and a ninth setting are both seen", [fine, caught, many])
