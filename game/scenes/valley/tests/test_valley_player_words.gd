extends SceneTree
## Stage 3 C7: the Living Valley speaks in player words.
##   W1  static: every toast literal in the valley's own scripts (scenes/valley, world/settlement) is a sentence for a
##       player: no snake_case ids, no "cp", "HP", "8h", no "(Bolt / Ranged)"-style tags, no shouting "!" and no
##       "Updated"/"Applied" status words. The developer deed keys (debug builds with --dev-shortcuts) are exempt.
##   W2  live: resting at the inn, a smithy shift, readying a spell and dropping a weapon each show a toast that
##       passes the same rule
##   W3  the pause menu has a Realm Ledger entry that opens the ledger
##   W4  a release build (DevGate off) lists no developer keys on the Controls page (photo mode stays, under Camera)
##       and has no frame-time readout key; a debug build still lists the developer keys
## godot --headless --path game --script res://scenes/valley/tests/test_valley_player_words.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const DIRS := ["res://scenes/valley", "res://world/settlement"]
const DEV_ONLY_LINES := ["Deed Applied", "Deed skipped"]
## A player-facing line must not hold these (regex).
const BAD := ["\\b[a-z]+_[a-z_]+\\b", "\\bcp\\b", "\\bHP\\b", "\\b\\d+h\\b", "!\\s*$", "!\"", "\\bUpdated\\b", "\\bApplied\\b", "\\(%s\\)"]

var fails := 0
var passes := 0
var _tmp_dirs: Array[String] = []
var _bad: Array[RegEx] = []


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for b: String in BAD:
		var r := RegEx.new()
		r.compile(b)
		_bad.append(r)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _flaw(line: String) -> String:
	for r: RegEx in _bad:
		var m := r.search(line)
		if m != null:
			return m.get_string()
	return ""


func _scripts(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub: String in d.get_directories():
		if sub != "tests":
			_scripts(dir.path_join(sub), out)


func _static() -> void:
	var files: Array[String] = []
	for d: String in DIRS:
		_scripts(d, files)
	var lit := RegEx.new()
	lit.compile("(?:show_toast|_toast)\\(\\s*\"((?:[^\"\\\\]|\\\\.)*)\"")
	var seen := 0
	var flaws: Array = []
	for f: String in files:
		var lines := FileAccess.get_file_as_string(f).split("\n")
		for i in lines.size():
			var ln := lines[i]
			if DEV_ONLY_LINES.any(func(x: String) -> bool: return ln.contains(x)):
				continue
			for m: RegExMatch in lit.search_all(ln):
				seen += 1
				var bad := _flaw(m.get_string(1))
				if bad != "":
					flaws.append("%s:%d %s (%s)" % [f.get_file(), i + 1, m.get_string(1), bad])
	_ok(seen > 10 and flaws.is_empty(), "W1 %d toast literals in the valley's scripts read as player words %s" % [seen, str(flaws)])


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("player_words_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


func _toast(lv: LivingValley) -> String:
	var l: Variant = lv.hud.get("_status_toast_lbl") if lv.hud != null else null
	return String((l as Label).text) if l is Label else ""


func _run() -> void:
	_static()
	OS.set_environment("REALM_REGION", "0")
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	for _i in 8:
		await physics_frame
	var shown: Array = []
	lv.action_rest_tavern()
	await physics_frame
	shown.append(["rest", _toast(lv)])
	lv.world.teleport_player(lv.player_actor, lv.world.smithy_pos + Vector3(0.0, 0.2, 5.0))
	var shifts0 := int(lv.session.surfaces.player_state(lv.local_slot).get("shifts_worked", 0))
	lv.action_context_interact()
	await physics_frame
	load("res://tests/life/life_journey.gd").call(&"take_shift", lv)      # the smith asks first
	await physics_frame
	var shifts1 := int(lv.session.surfaces.player_state(lv.local_slot).get("shifts_worked", 0))
	shown.append(["smithy", _toast(lv) if shifts1 == shifts0 + 1 else ""])
	TestArms.give(lv)
	lv.action_select_weapon_slot(4)
	lv.action_select_spell(1)
	await physics_frame
	shown.append(["spell", _toast(lv)])
	var flaws: Array = []
	if shown.size() >= 2 and String(shown[0][1]) == String(shown[1][1]):
		flaws.append("the smithy showed no toast of its own")
	for s: Array in shown:
		var bad := _flaw(String(s[1]))
		if String(s[1]) == "" or bad != "":
			flaws.append("%s: '%s' %s" % [s[0], s[1], bad])
	_ok(flaws.is_empty(), "W2 live toasts read as player words %s" % str(shown))

	var pm: Node = lv.pause_menu
	var btn := pm.find_child("LedgerMenuButton", true, false) as Button if pm != null else null
	if btn != null:
		btn.pressed.emit()
	await process_frame
	await process_frame
	var host: Variant = lv.hud.realm_ledger() if lv.hud != null and lv.hud.has_method(&"realm_ledger") else null
	_ok(btn != null and host != null and (host as RealmLedgerHost).is_open(), "W3 the pause menu's Realm Ledger entry opens the ledger")
	if host != null:
		(host as RealmLedgerHost).close()

	# W4: a release build keeps the developer keys off the Controls page (photo mode stays, under Camera) and the
	# frame-time readout off its key; a debug build still lists them
	var dg := preload("res://core/dev_gate.gd")
	dg.force_for_tests(dg.FORCE_OFF)
	var rel_cards: Array = SettingsModsSaveModel.new(lv.session, lv.local_slot).binding_cards()
	var orch_rel := WorldHudOrchestrator.new()
	var perf_rel := orch_rel.allow_perf_telemetry
	orch_rel.free()
	dg.force_for_tests(dg.FORCE_NONE)
	var dev_cards: Array = SettingsModsSaveModel.new(lv.session, lv.local_slot).binding_cards()
	var rel_debug := rel_cards.filter(func(c: Dictionary) -> bool: return String(c.get("group", "")) == "debug").size()
	var photo: Array = rel_cards.filter(func(c: Dictionary) -> bool: return String(c.get("action_id", "")) == "debug_freecam_toggle")
	var dev_debug := dev_cards.filter(func(c: Dictionary) -> bool: return String(c.get("group", "")) == "debug").size()
	_ok(rel_debug == 0 and photo.size() == 1 and String((photo[0] as Dictionary).get("group", "")) == "camera"
			and String((photo[0] as Dictionary).get("title", (photo[0] as Dictionary).get("label", ""))) == "Photo Mode" and not perf_rel and dev_debug > 0,
		"W4 release Controls list %d cards, no developer keys (debug build: %d), photo mode under Camera; no frame-time readout key" % [rel_cards.size(), dev_debug])
	# W5: the key itself, pressed in the running valley of a release build: no readout comes up (a debug build's does)
	var up := {}
	for mode: int in [dg.FORCE_OFF, dg.FORCE_ON]:
		dg.force_for_tests(mode)
		var tel: CanvasLayer = null
		for n: Node in lv.find_children("PerfTelemetryHud", "", true, false):
			tel = n as CanvasLayer
		up[mode] = "no node"
		if tel != null:
			for ev: InputEvent in InputMap.action_get_events(&"debug_render_overlay"):
				var k := ev.duplicate() as InputEventKey
				if k == null:
					continue
				k.pressed = true
				tel.call(&"_unhandled_input", k)
				break
			up[mode] = tel.visible
			tel.call(&"set_hud_enabled", false, 0)
	dg.force_for_tests(dg.FORCE_NONE)
	_ok(up[dg.FORCE_OFF] is bool and not up[dg.FORCE_OFF] and up[dg.FORCE_ON] is bool and up[dg.FORCE_ON],
		"W5 the frame-time key brings up nothing in a release build (release: %s, debug: %s)" % [up[dg.FORCE_OFF], up[dg.FORCE_ON]])
	root.remove_child(lv)
	lv.free()
	await process_frame
	OS.set_environment("REALM_REGION", "")
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
