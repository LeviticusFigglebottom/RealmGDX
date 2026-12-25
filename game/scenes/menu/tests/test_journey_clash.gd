extends SceneTree
## Rules that clash, a realm of one's own, and a realm too large (docs/GAME_PLAN.md 5.2, 5.4; SPEC_LEDGER P111, P103,
## P109/G010), in the real launcher, by the pad:
##   JC1  on the Advanced page one rule is set so that two clash: the page says so in plain words and offers what to set instead
##   JC2  back on New Journey's page the clash is still told, and the realm is called custom, from the one it came from;
##        the advice taken by the pad's A sets the rule and the warning goes; the focus stands somewhere
##   JC3  every rule of the schema that can clash has words of its own, without a key or a file's name in them, and every
##        advice, taken, ends its clash
##   JC4  Dark Age with two rules changed: called custom, begun, and the journey keeps both and calls itself custom in the
##        Chronicle's book; what a way to begin sets by itself is not called the player's change
##   JC5  with the open country on, a size above the tried one is warned of before the journey, and more towns than fit are
##        lowered with both numbers told
##   JC6  the longest of it at text 1.75 on the smallest screen: no cut words
##   JC7  PLANTED FAULTS: the raw report's words are caught by JC3's look; advice that sets nothing leaves the clash
##   godot --headless --path game --script res://scenes/menu/tests/test_journey_clash.gd   (exit = failures)

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const Advice := preload("res://scenes/menu/rule_advice.gd")
const Fit := preload("res://polish/text_fit_audit.gd")
const MainMenuT := preload("res://scenes/menu/main_menu.gd")

## A clash the player can set: rule id -> the rules that make it.
const MAKE := {
	"R01": {"politics.realm_count": [1, 1], "politics.max_realm_share": 0.95, "politics.admin_capacity_mult": 2.0},
	"R02": {"sim.fire_response": "none"},
	"R03": {"settlement.density": 0.3, "monsters.pressure": "very_high", "quests.director_strength": "off"},
	"R11": {"politics.realm_count": [0, 0], "politics.minor_realms": [0, 0], "politics.colony_founding": 0.0},
	"R14": {"sim.dynamism": "calm", "sim.injector_rate": 0.1, "sim.stagnation_guard": false},
	"R15": {"quests.clock_speed": 2.5, "time.travel_compression": 30.0},
	"R16": {"time.day_length_min": 10.0, "player.needs": "full"},
	"R22": {"biomes.dynamic_overlays": true, "sim.injector_set": ["blight_spread"], "magic.prevalence": "rare"},
}

var _p := 0
var _f := 0
var launcher: RealmLauncher
var menu: MainMenu


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _until(what: Callable, frames := 60000) -> bool:
	for _i in frames:
		if bool(what.call()):
			return true
		await process_frame
	return false


## The pad's A on a control that has the focus.
func _press(c: Control) -> void:
	c.grab_focus()
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_A
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _line() -> JourneyForecast:
	for n: Node in menu.find_children("RealmForecast", "VBoxContainer", true, false):
		if n is JourneyForecast and (n as JourneyForecast).is_visible_in_tree() and not n.is_queued_for_deletion():
			return n as JourneyForecast
	return null


func _settled() -> bool:
	var l := _line()
	return l != null and l.state in ["told", "none"]


## The clashes told under `at`: rule id -> words.
func _told(at: Node) -> Dictionary:
	var out := {}
	for n: Node in at.find_children("Clash_*", "VBoxContainer", true, false):
		if not n.is_queued_for_deletion():
			out[String(n.name).trim_prefix("Clash_")] = (n.find_child("ClashWords", false, false) as Label).text
	return out


func _button(at: Node, id: String) -> Button:
	for n: Node in at.find_children("Clash_" + id, "VBoxContainer", true, false):
		if not n.is_queued_for_deletion():
			return n.find_child("TakeAdvice", false, false) as Button
	return null


## Words a player should not meet: a rule's key, a file's name, the report's own terms.
static func _raw(words: String) -> bool:
	return RegEx.create_from_string("[a-z]\\.[a-z]|_|\\{|World tier|overlay|POI|envelope|budget|Situations").search(words) != null


func _status() -> String:
	return (menu.find_child("WizardStatusLabel", true, false) as Label).text


func _hit_ids(sc: M6SchemaConfig) -> Dictionary:
	var out := {}
	for h: Dictionary in sc.run_forecast(11, 0)["hits"]:
		out[String(h["id"]).get_slice("_", 0)] = h
	return out


func _run() -> void:
	root.size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	launcher = FD.make_launcher(self, OS.get_user_data_dir().path_join("clash"), "clash")
	await create_timer(0.5).timeout
	menu = launcher.menu_node
	menu.start_new_game_flow(1)
	menu.select_preset("old_empire")
	await _frames(4)
	var plain := _status()
	_ok("JC2", plain.begins_with("The Old Empire · ") and not (menu.find_child("CustomRealmLine", true, false) as Label).visible, "untouched it goes by its own name", plain)

	# JC1: Advanced, one rule by its own row
	await _press(menu.find_child("AdvancedWorldRulesButton", true, false) as Control)
	await _until(func() -> bool: return menu.schema_ui_handle.has("widget_registry"), 300)
	var panel: Control = menu.schema_ui_handle["forecast_hits_vb"]
	var before := _told(panel)
	var ob: OptionButton = ((menu.schema_ui_handle["widget_registry"] as Dictionary)["sim.fire_response"]["controls"] as Dictionary)["option"]
	ob.grab_focus()
	for _i in 3:                                 # the d-pad steps the rule's choices to the first: nobody fights a fire
		for down: bool in [true, false]:
			var e := InputEventJoypadButton.new()
			e.button_index = JOY_BUTTON_DPAD_LEFT
			e.pressed = down
			Input.parse_input_event(e)
			await _frames(2)
	await _until(func() -> bool: return _told(panel).has("R02"), 6000)
	var said := _told(panel)
	_ok("JC1", String(menu.schema_config.get_value("sim.fire_response")) == "none" and not before.has("R02") and String(said.get("R02", "")).begins_with("Take care: ") and _button(panel, "R02") != null,
		"one rule by the pad, and the page says two now clash", str(said))
	_ok("JC1", _button(panel, "R02") != null and _button(panel, "R02").text == "Set \"How folk answer a fire\" to Basic", "with what to set instead", _button(panel, "R02").text if _button(panel, "R02") != null else "")

	# JC2: back on the page
	menu.set_advanced_world_rules_open(false)
	await _until(_settled)
	var custom := menu.find_child("CustomRealmLine", true, false) as Label
	_ok("JC2", custom.is_visible_in_tree() and custom.text.begins_with("Custom, from The Old Empire: 1 rule changed") and _status().begins_with("Custom, from The Old Empire · "), "a changed realm is called custom", custom.text + " | " + _status())
	_ok("JC2", _told(_line()).has("R02") and _button(_line(), "R02") != null, "the clash is told here too", str(_told(_line())))
	await _press(_button(_line(), "R02"))
	await _until(func() -> bool: return _line().state == "running", 600)
	await _until(_settled)
	var fo := menu.get_viewport().gui_get_focus_owner()
	_ok("JC2", String(menu.schema_config.get_value("sim.fire_response")) == "basic" and not _told(_line()).has("R02"), "the advice taken by the pad: the clash is gone", str(_told(_line())))
	_ok("JC2", fo != null and fo.is_visible_in_tree(), "and the pad stands somewhere", str(fo.get_path()) if fo != null else "nowhere")

	# JC3
	var sc := M6SchemaConfig.new()
	sc.load_all()
	var bad: Array = []
	for r: Dictionary in sc.rules:
		var words := Advice.told(sc, {"id": r["id"], "severity": r["severity"], "message": r["message"], "action": "auto x: settlement.density 3 -> 1.25"})
		if _raw(words) or words.contains(String(r["message"])):
			bad.append(words)
	_ok("JC3", bad.is_empty() and sc.rules.size() >= 24, "every rule that can clash is told in plain words", "%d rules %s" % [sc.rules.size(), str(bad)])
	_ok("JC7", sc.rules.filter(func(r: Dictionary) -> bool: return _raw(String(r["message"]))).size() >= 5, "PLANTED: the report's own words are caught")
	var stuck: Array = []
	for id: String in MAKE:
		sc.apply_preset("old_empire")
		for k: String in MAKE[id]:
			if not bool(sc.set_knob(k, MAKE[id][k], true)["ok"]):
				stuck.append("%s refuses %s" % [id, k])
		var hits := _hit_ids(sc)
		if not hits.has(id):
			stuck.append(id + " does not clash")
			continue
		var fix := Advice.advice(sc, String(hits[id]["id"]))
		if fix.is_empty() or _raw(Advice.advice_words(sc, fix)):
			stuck.append(id + " has no advice: " + Advice.advice_words(sc, fix))
		if id == "R02":
			_ok("JC7", _hit_ids(sc).has(id), "PLANTED: advice that sets nothing leaves the clash")
		for k: String in fix:
			sc.set_knob(k, fix[k], true)
		if _hit_ids(sc).has(id):
			stuck.append(id + " still clashes")
	_ok("JC3", stuck.is_empty(), "each advice, taken, ends its clash", str(stuck))

	# JC5
	sc.region_view = 1
	sc.apply_preset("old_empire")
	sc.set_knob("world.size", "custom")
	sc.set_knob("world.size_km", 12.0)
	var big := _hit_ids(sc)
	var warn := Advice.told(sc, big.get("R04", {}))
	_ok("JC5", big.has("R04") and warn.begins_with("Take care: ") and warn.contains("slowly") and Advice.advice(sc, "R04_massive_world") == {"world.size_km": 8.0}, "twelve kilometres: warned of", warn)
	sc.set_knob("world.size_km", 8.0)
	_ok("JC5", not _hit_ids(sc).has("R04"), "at the tried size nothing is said")
	sc.set_knob("settlement.density", 3.0)
	var many := _hit_ids(sc)
	var low := Advice.told(sc, many.get("R05", {}))
	_ok("JC5", many.has("R05") and low.begins_with("Set right: ") and low.contains("How settled the land is") and low.contains("from 3 to "), "more towns than fit: lowered, both numbers told", low)
	menu.schema_config.region_view = 1
	menu.schema_config.set_knob("world.size", "custom")
	menu.schema_config.set_knob("world.size_km", 12.0)
	await _until(func() -> bool: return _line().state == "running", 600)
	await _until(_settled)
	_ok("JC5", _told(_line()).has("R04"), "and New Journey's own page says it", str(_told(_line())))
	menu.schema_config.region_view = -1

	# JC4
	menu.select_experience("ruler" if not JourneyExperiences.find("ruler").is_empty() else "")
	var by_way: Dictionary = JourneyExperiences.find(menu.experience_id).get("rules", {})
	menu.select_preset("dark_age")
	_ok("JC4", menu.realm_name() == "Dark Age", "what the way to begin sets is no change of the player's", "%s %s" % [menu.experience_id, str(by_way)])
	var book := JourneyRules.entries("dark_age", 1, by_way, by_way)
	var as_mine := JourneyRules.entries("dark_age", 1, by_way, {})
	_ok("JC4", not by_way.is_empty() and String(book[0]["name"]) == "Dark Age" and bool(book[1].get("by_way", false)) and String(as_mine[0]["name"]).begins_with("Custom"), "nor in the book; PLANTED: a book that forgets the way calls it custom", str(book[1]))
	menu.select_experience("")
	menu.select_preset("dark_age")
	menu.schema_config.set_knob("combat.difficulty", "hard")
	menu.schema_config.set_knob("quests.density", 1.6)
	menu._update_preset_forecast_label()
	_ok("JC4", _status().begins_with("Custom, from Dark Age"), "Dark Age with two rules changed", _status())
	await _fit()
	await _press(menu.find_child("WizardQuickBeginButton", true, false) as Control)
	await _until(func() -> bool: return launcher.active_world is LivingValley and (launcher.active_world as LivingValley).session != null, 6000)
	var v := launcher.active_world as LivingValley
	_ok("JC4", v != null and v.session.preset_name == "dark_age", "it begins")
	if v != null:
		var ov: Dictionary = v.session.game_session.config_overrides
		var rows := JourneyRules.of_session(v.session)
		_ok("JC4", String(ov.get("combat.difficulty", "")) == "hard" and is_equal_approx(float(ov.get("quests.density", 0.0)), 1.6), "and keeps both", str(ov))
		_ok("JC4", String(rows[0]["name"]) == "Custom, from Dark Age" and rows.filter(func(r: Dictionary) -> bool: return r.kind == "changed").size() == 2, "and calls itself custom in the book", String(rows[0]["name"]))
	launcher.queue_free()
	await create_timer(0.5).timeout
	print("JOURNEY CLASH: %d passed, %d failed" % [_p, _f])
	quit(_f)


## The page and the Advanced page, with clashes on them, at the largest text on the smallest screen.
func _fit() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(AccessibilityLive.smallest_canvas(1.75))
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var tmp := OS.get_user_data_dir().path_join("clash_fit")
	DirAccess.make_dir_recursive_absolute(tmp)
	var prefs := ClientPrefsStore.new(true, "", tmp)
	prefs.set_pref(0, "accessibility.text_size", 1.75)
	prefs.save_slot(0)
	var m: MainMenu = MainMenuT.new()
	m.saves_root = tmp
	m.prefs_dir = tmp
	vp.add_child(m)
	await _frames(4)
	var mine := menu
	menu = m
	m.start_new_game_flow(1)
	for id: String in ["R02", "R15", "R16"]:
		for k: String in MAKE[id]:
			m.schema_config.set_knob(k, MAKE[id][k], true)
	m._update_preset_forecast_label(true)
	await _until(_settled)
	await _frames(4)
	var rect := Rect2(Vector2.ZERO, Vector2(vp.size))
	var found := Fit.scan(m.get("_new_game_view") as Control, rect)
	_ok("JC6", _told(_line()).size() >= 3 and found.is_empty(), "New Journey's page at 1.75, three clashes and the forecast on it", "%d clashes, %s" % [_told(_line()).size(), Fit.summary(found, m.get("_new_game_view") as Control, 4)])
	m.set_advanced_world_rules_open(true)
	await _until(_settled)
	await _frames(4)
	found = Fit.scan(m.get("_advanced_view") as Control, rect)
	_ok("JC6", found.is_empty(), "and the Advanced page", Fit.summary(found, m.get("_advanced_view") as Control, 4))
	menu = mine
	vp.queue_free()
	await _frames(3)
