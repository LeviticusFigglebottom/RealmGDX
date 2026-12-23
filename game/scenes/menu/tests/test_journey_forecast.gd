extends SceneTree
## The forecast of New Journey (docs/GAME_PLAN.md 5.4 item 2; SPEC_LEDGER P112), in the real launcher's menu:
##   JF1  New Journey opened: the page says it looks ahead, year by year, and then tells twenty years in words; the menu
##        keeps drawing all the while (no frame waits for the run)
##   JF2  every realm's own rules: the numbers are the Chronicle's own twenty years, reckoned apart, and the words follow
##        them: none of the six starves or falls apart, and one is called still only where the years apart are still
##        (ten seeds each, 2026-12-23: 4 of 60 stand still, Frontier Colonies from seed 1 with no war at all among them)
##   JF3  rules changed on the Advanced page: it looks ahead again by itself, and the words change
##   JF4  a realm that stands still, one that starves and one that falls apart are each flagged in words
##   JF5  leaving the page lets go of the run: its worker stops early; coming back tells it anew
##   JF6  the journey that begins is the same with the forecast and without it (Chronicle hash)
##   JF8  Begin while it runs: the journey starts, the run is let go, nothing of it is left; the game closed while it runs
##        ends clean (a second process)
##   JF7  PLANTED FAULTS: a forecast that runs on the menu's own frame is caught by JF1's look, one that steps the
##        journey's world by JF6's
##   godot --headless --path game --script res://scenes/menu/tests/test_journey_forecast.gd   (exit = failures)

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const JourneyKnobs := preload("res://core/journey_knobs.gd")

var _p := 0
var _f := 0
var launcher: RealmLauncher
var menu: MainMenu
var worst_ms := 0
var turns := 0           # wars, risings, falls and towns taken in the years last reckoned apart


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


## Waits on a state; the longest frame met on the way is `worst_ms`.
func _until(what: Callable, frames := 60000) -> bool:
	worst_ms = 0
	var t := Time.get_ticks_msec()
	for _i in frames:
		if bool(what.call()):
			return true
		await process_frame
		worst_ms = maxi(worst_ms, Time.get_ticks_msec() - t)
		t = Time.get_ticks_msec()
	return false


## The forecast on the page that is open now.
func _line() -> JourneyForecast:
	for n: Node in menu.find_children("RealmForecast", "VBoxContainer", true, false):
		if n is JourneyForecast and (n as JourneyForecast).is_visible_in_tree() and not n.is_queued_for_deletion():
			return n as JourneyForecast
	return null


func _told() -> bool:
	var f := _line()
	return f != null and f.state == "told"


## Twenty years of the realm, reckoned here on the main thread in one go.
func _apart() -> Dictionary:
	var sc := menu.schema_config
	var before := JourneyKnobs.prologue_years(sc)
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.set_threads(4)
	ch.create_with(sc.get_preset_path(sc.active_preset_id), sc.active_seed, sc.schema_path, sc.build_chronicle_sets())
	ch.run_years(before)
	var s0: Dictionary = ch.get_summary()
	var from := int(ch.event_count())
	ch.run_years(20)
	var s1: Dictionary = ch.get_summary()
	turns = 0
	for e: Dictionary in ch.events_since(from, 0.0, false):
		turns += int(["WarDeclared", "Revolt", "RealmFell", "SettlementCaptured"].has(String(PeopleEnums.EVENT_KINDS[int(e["kind"])])))
	return {"realms_from": s0.realms, "people_from": s0.population, "realms": s1.realms, "people": s1.population}


## The hash of the world the journey begins in.
func _begun() -> String:
	var booted := menu.start_watch_world(JourneyKnobs.prologue_years(menu.schema_config))
	return String(booted.get("state_hash", ""))


func _pad(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame
		await process_frame


## The second process of JF8: New Journey is opened and the game closed in the middle of the run.
func _close_midway() -> void:
	await _until(func() -> bool: return _line() != null and _line().state == "running" and _line()._job.year >= 1)
	print("CLOSED MIDWAY at year %d" % _line()._job.year)
	quit(0)


## The game closed while the forecast runs, in a process of its own (first of all, while this one is still small).
func _closed_midway() -> void:
	var out: Array = []
	var rc := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", get_script().resource_path, "--", "close-midway"], out, true)
	var text := String(out[0]) if not out.is_empty() else ""
	var wrong_lines: Array = Array(text.split("\n")).filter(func(l: String) -> bool: return l.contains("SCRIPT ERROR") or l.contains("crash") or l.contains("Forecast") and l.contains("ERROR") or l.to_lower().contains("thread"))
	_ok("JF8", rc == 0 and text.contains("CLOSED MIDWAY") and wrong_lines.is_empty(), "the game closed while it runs ends clean", "exit %d %s" % [rc, str(wrong_lines.slice(0, 4))])


func _run() -> void:
	if not OS.get_cmdline_user_args().has("close-midway"):
		_closed_midway()
	root.size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var tmp := OS.get_user_data_dir().path_join("forecast")
	launcher = FD.make_launcher(self, tmp, "forecast")
	await create_timer(0.5).timeout
	menu = launcher.menu_node
	var plaque: Button = null
	for b: Node in menu.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and (b as Button).text == "New Journey":
			plaque = b as Button
	plaque.grab_focus()
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_A
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame
	await _until(func() -> bool: return _line() != null, 600)
	if OS.get_cmdline_user_args().has("close-midway"):
		await _close_midway()
		return
	var waited := await _until(func() -> bool: return _line().state == "running")
	var looking := _line().words()
	var years := {}
	await _until(_told)
	_ok("JF1", waited and looking.contains("Looking ahead") and _told(), "opened by the pad: it says it looks ahead, then tells", "%s (%s ms)" % [_line().words(), str(_line().result.get("ms"))])
	menu.select_preset("daggerfall_classic")      # the largest realm: the longest run
	await _until(func() -> bool: return _line().state == "running")
	var told := await _until(func() -> bool:
		var f := _line()
		if f.state == "running":
			years[f._body.text] = true
		return f.state == "told")
	var worst := worst_ms
	_ok("JF1", years.size() >= 2 and told, "the wait counts the years", "%d steps seen" % years.size())
	_ok("JF1", worst < 400 and worst < int(_line().result.ms), "the menu draws on", "longest frame %d ms of a run of %d ms" % [worst, int(_line().result.ms)])
	var t0 := Time.get_ticks_msec()
	var mine := _apart()
	var on_frame := Time.get_ticks_msec() - t0
	_ok("JF7", on_frame > worst and on_frame >= 400, "PLANTED: the same run on the menu's frame would stop it", "%d ms" % on_frame)

	var wrong: Array = []
	var verdicts := {}
	for pid: String in menu.schema_config.preset_order:
		menu.select_preset(pid)
		await _until(func() -> bool: return _line() != null and _line().state != "told", 600)
		await _until(_told)
		var r := _line().result
		mine = _apart()
		for k: String in mine:
			if int(mine[k]) != int(r[k]):
				wrong.append("%s %s %s/%s" % [pid, k, str(r[k]), str(mine[k])])
		verdicts[pid] = [JourneyForecast.verdict(r), turns]
		print("    %s: %s" % [pid, _line().words()])
	_ok("JF2", wrong.is_empty(), "the numbers are the Chronicle's", str(wrong))
	_ok("JF2", verdicts.values().all(func(s: Array) -> bool: return s[0] == "lively" and int(s[1]) >= 4 or s[0] == "still" and int(s[1]) < 5), "the words follow the years reckoned apart, and none starves or falls", str(verdicts))
	_ok("JF2", verdicts.values().filter(func(s: Array) -> bool: return s[0] == "lively").size() >= 5, "nearly every realm keeps moving")

	# the rules changed on the Advanced page, by its own row
	menu.select_preset("old_empire")
	await _until(_told)
	var was := _line().words()
	menu.set_wizard_step(menu.STEP_RULES)
	await _until(func() -> bool: return _line() != null, 600)
	menu.schema_config.set_knob("politics.war_frequency", "constant")
	menu.schema_config.set_knob("sim.dynamism", "chaotic")
	var again := await _until(func() -> bool: return _line().state == "running")
	await _until(_told)
	_ok("JF3", again and _line().words() != was, "rules changed: it looks again, and says something else", _line().words())

	var calm := {"ok": true, "years": 20, "realms_from": 5, "realms": 5, "people_from": 9000, "people": 9400, "wars": 0, "falls": 0, "taken": 1, "hungry_share": 0.0}
	var said := {}
	for t: Array in [["still", {}], ["still", {"realms": 1, "wars": 9}], ["hungry", {"wars": 6, "hungry_share": 0.4}], ["collapse", {"wars": 6, "people": 4000}], ["lively", {"wars": 6}]]:
		var r2 := calm.duplicate()
		r2.merge(t[1], true)
		var v := JourneyForecast.verdict(r2)
		said[v] = String(JourneyForecast.Words.w("menu.forecast.verdict_" + v))
		if v != t[0]:
			wrong.append([t, v])
	_ok("JF4", wrong.is_empty() and ["still", "hungry", "collapse"].all(func(k: String) -> bool: return String(said[k]).contains("take care")) and not String(said["lively"]).contains("take care"),
		"still, starving and falling apart are flagged in words", str(said))

	menu.select_preset("free_cities")
	menu.schema_config.set_knob("politics.war_frequency", "none")
	menu.schema_config.set_knob("sim.dynamism", "calm")
	await _until(func() -> bool: return _line().state != "told", 600)
	await _until(_told)
	_ok("JF4", _line().words().contains("stands still"), "peaceful free cities with no war allowed: the page says the realm stands still", _line().words())

	# leaving lets go
	menu.schema_config.set_knob("sim.dynamism", "high")
	await _until(func() -> bool: return _line().state == "running")
	var job := _line()._job
	for _i in 4:                                 # Back: the Advanced page, then New Journey
		if menu.current_screen == menu.SCREEN_TITLE:
			break
		await _pad(JOY_BUTTON_B)
	await _until(func() -> bool: return JourneyForecast._running == 0)
	_ok("JF5", menu.current_screen == menu.SCREEN_TITLE, "the pad's Back leaves the page")
	_ok("JF5", job.cancelled and job.done and job.year < JourneyForecast.YEARS and job.out.get("ok") == null, "left: the worker stops", "at year %d" % job.year)

	# the journey is the same
	JourneyForecast._known.clear()
	menu.schema_config.reset_overrides()
	var bare := _begun()
	menu.show_screen(menu.SCREEN_NEW_GAME)
	menu.set_wizard_step(menu.STEP_REALM)
	await _until(func() -> bool: return _line() != null and _line().state == "running")
	var during := _begun()
	await _until(_told)
	var after := _begun()
	_ok("JF6", bare != "" and bare == during and bare == after, "the same world begins without it, beside it and after it", bare)
	menu.watch_mode.step_years(1)
	_ok("JF7", String(menu.watch_mode.ch.state_hash()) != bare, "PLANTED: a forecast that stepped the journey's world would show")

	menu.show_screen(menu.SCREEN_NEW_GAME)
	menu.select_preset("daggerfall_classic")
	menu.schema_config.set_knob("sim.dynamism", "low")
	await _until(func() -> bool: return _line() != null and _line().state == "running")
	job = _line()._job
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).grab_focus()
	await _pad(JOY_BUTTON_A)
	var began := await _until(func() -> bool: return launcher.active_world is LivingValley and (launcher.active_world as LivingValley).session != null)
	await _until(func() -> bool: return JourneyForecast._running == 0)
	var left := root.find_children("RealmForecast", "VBoxContainer", true, false).filter(func(n: Node) -> bool: return (n as CanvasItem).is_visible_in_tree()).size()
	# Begin grows the journey's world before the page goes, so the run may come to its own end meanwhile.
	_ok("JF8", began and job.done and (job.cancelled or job.year == JourneyForecast.YEARS) and JourneyForecast._running == 0 and left == 0, "Begin while it runs: the journey starts and the run is let go", "at year %d" % job.year)
	launcher.queue_free()
	await create_timer(0.3).timeout
	print("JOURNEY FORECAST: %d passed, %d failed" % [_p, _f])
	quit(_f)
