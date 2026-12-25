extends SceneTree
## Vertical slice WS1, journey continuity, through the real launcher and MainMenu wizard (headless):
##   JC01-JC07  two New Journey runs with a different preset, start settlement and background boot the valley in
##              their own start settlement, on the wizard's own Chronicle, with different OPENING ties.
##   JC08-JC10  a new journey starts at 15:00 on the OPENING start date (N days before a core holiday), and the
##              sky clock shows it.
##   JC18       the journey sets the OPENING date, WS4's living clock sets the hour (no double move).
##   JC17       the start hour travels as the session-config key `start_hour` (wizard -> valley; WS4's clock reads it).
##   JC11-JC16  valley -> F7 inn -> F7 valley keeps the seed, the Chronicle hash, the start settlement and the
##              background; the inn gets the background's OPENING preset, not the world preset.
##
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/slice_ws1/test_journey_continuity.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const JourneyStartT := preload("res://scenes/valley/journey_start.gd")

var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var _tmp_root := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	var line := "[%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		_failures.append(line)
		printerr("  [FAIL] " + line)


func _frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


static func _rm_tree(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _make_launcher(tag: String) -> RealmLauncher:
	var saves := _tmp_root.path_join(tag + "_saves")
	var prefs := _tmp_root.path_join(tag + "_prefs")
	DirAccess.make_dir_recursive_absolute(saves)
	DirAccess.make_dir_recursive_absolute(prefs)
	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = saves
	launcher.prefs_dir = prefs
	launcher.slot = 0
	root.add_child(launcher)
	return launcher


func _free_launcher(launcher: RealmLauncher) -> void:
	if launcher == null or not is_instance_valid(launcher):
		return
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	await _frames(2)


## Drives the wizard: preset, seed, start settlement (index into the roster), background family. Returns the
## wizard's choices and the valley the launcher booted from them.
func _wizard_journey(launcher: RealmLauncher, preset: String, seed_val: int, roster_pick: int, family: String) -> Dictionary:
	var menu := launcher.menu_node
	menu.select_preset(preset)
	menu.set_world_seed(seed_val)
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)):
		return {"ok": false, "error": "watch world: " + String(booted.get("error", ""))}
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	if roster.is_empty():
		return {"ok": false, "error": "empty roster"}
	var sid := int((roster[clampi(roster_pick, 0, roster.size() - 1)] as Dictionary)["id"])
	var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
	var bg_id := ""
	for bg: Dictionary in (gen.get("backgrounds", []) as Array):
		if String(bg.get("archetype", "")) == family:
			bg_id = String(bg["id"])
			break
	if bg_id == "":
		return {"ok": false, "error": "no %s background" % family}
	menu.spawn_picker.select_background(0, bg_id)
	var t0 := Time.get_ticks_msec()
	var cfg := menu.launch_new_world()
	await _frames(4)
	var valley := launcher.active_world as LivingValley
	return {
		"ok": bool(cfg.get("ok", false)) and valley != null,
		"error": String(cfg.get("error", "")),
		"cfg": cfg,
		"sid": sid,
		"bg_id": bg_id,
		"valley": valley,
		"boot_ms": Time.get_ticks_msec() - t0,
	}


func _run() -> void:
	print("==========================================================================")
	print("REALMGDX -- SLICE WS1 JOURNEY CONTINUITY")
	print("==========================================================================")
	_tmp_root = OS.get_user_data_dir().path_join("slice_ws1_journey_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)

	# ---- Run A and run B: different preset, seed, start settlement and background.
	var la := _make_launcher("a")
	await _frames(3)
	var ja: Dictionary = await _wizard_journey(la, "old_empire", 11, 0, "history_forged")
	var a_rec := _journey_record(ja)
	print("  run A: ", JSON.stringify(a_rec))
	await _section_start_time(ja)
	await _section_travel(la, ja)
	await _free_launcher(la)

	var lb := _make_launcher("b")
	await _frames(3)
	var jb: Dictionary = await _wizard_journey(lb, "frontier_colonies", 23, 2, "market_craft")
	var b_rec := _journey_record(jb)
	print("  run B: ", JSON.stringify(b_rec))
	await _free_launcher(lb)

	_gate("JC01", bool(ja.get("ok", false)) and bool(jb.get("ok", false)),
		"both New Journey runs boot the Living Valley through the launcher",
		"A=%s B=%s boot_ms A=%d B=%d" % [String(ja.get("error", "ok")), String(jb.get("error", "ok")), int(ja.get("boot_ms", 0)), int(jb.get("boot_ms", 0))])
	_gate("JC02", int(a_rec.get("spawn_sid", 0)) == int(ja.get("sid", -1)) and int(b_rec.get("spawn_sid", 0)) == int(jb.get("sid", -1)),
		"each valley spawns in the settlement the wizard chose (not settlements[0])",
		"A %d/%d  B %d/%d" % [int(a_rec.get("spawn_sid", 0)), int(ja.get("sid", -1)), int(b_rec.get("spawn_sid", 0)), int(jb.get("sid", -1))])
	_gate("JC03", int(a_rec.get("spawn_sid", 0)) != int(b_rec.get("spawn_sid", 0)),
		"the two runs spawn in different settlement ids",
		"%d vs %d" % [int(a_rec.get("spawn_sid", 0)), int(b_rec.get("spawn_sid", 0))])
	_gate("JC04", bool(a_rec.get("adopted", false)) and bool(b_rec.get("adopted", false)),
		"the valley runs on the wizard's own Chronicle (no second, fresh 2-year world)")
	_gate("JC05", int(a_rec.get("seed", 0)) == 11 and int(b_rec.get("seed", 0)) == 23 and String(a_rec.get("preset", "")) == "old_empire" and String(b_rec.get("preset", "")) == "frontier_colonies",
		"seed and preset are the wizard's",
		"A %d/%s  B %d/%s" % [int(a_rec.get("seed", 0)), String(a_rec.get("preset", "")), int(b_rec.get("seed", 0)), String(b_rec.get("preset", ""))])
	_gate("JC06", String(a_rec.get("bg_id", "")) == String(ja.get("bg_id", "?")) and String(b_rec.get("bg_id", "")) == String(jb.get("bg_id", "?")),
		"the valley keeps the chosen background",
		"A %s  B %s" % [String(a_rec.get("bg_id", "")), String(b_rec.get("bg_id", ""))])
	var tie_a := "%s:%d" % [String(a_rec.get("tie_kind", "")), int(a_rec.get("tie_partner", 0))]
	var tie_b := "%s:%d" % [String(b_rec.get("tie_kind", "")), int(b_rec.get("tie_partner", 0))]
	_gate("JC07", tie_a != tie_b and int(a_rec.get("tie_partner", 0)) != 0 and int(b_rec.get("tie_partner", 0)) != 0
		and String(a_rec.get("opening_preset", "")) != String(b_rec.get("opening_preset", "")),
		"the two runs have different OPENING ties, each with a living partner in the start settlement",
		"A %s (%s, %s)  B %s (%s, %s)" % [tie_a, String(a_rec.get("opening_preset", "")), String(a_rec.get("tie_name", "")),
			tie_b, String(b_rec.get("opening_preset", "")), String(b_rec.get("tie_name", ""))])

	_rm_tree(_tmp_root)
	print("==========================================================================")
	print("SLICE_WS1_JOURNEY_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	for f: String in _failures:
		printerr("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)


func _journey_record(j: Dictionary) -> Dictionary:
	var v: LivingValley = j.get("valley") as LivingValley
	if v == null or not is_instance_valid(v) or v.session == null:
		return {}
	var s := v.session
	var op: Dictionary = s.journey.get("opening", {}) if s.journey.get("opening") is Dictionary else {}
	var bg: Dictionary = s.journey.get("background", {}) if s.journey.get("background") is Dictionary else {}
	return {
		"spawn_sid": s.active_settlement_id,
		"spawn_name": s.settlement_name(s.active_settlement_id),
		"seed": s.world_seed,
		"preset": s.preset_name,
		"adopted": bool(s.journey.get("adopted_wizard_chronicle", false)),
		"bg_id": String(bg.get("id", "")),
		"opening_preset": String(op.get("preset", "")),
		"tie_kind": String(op.get("kind", "")),
		"tie_partner": int(op.get("partner_id", 0)),
		"tie_name": String(op.get("partner_name", "")),
		"hook": String(op.get("hook", "")),
		"tick": int(s.chronicle.call(&"get_tick")),
		"date": String(s.chronicle.call(&"get_date")),
	}


func _section_start_time(j: Dictionary) -> void:
	var v: LivingValley = j.get("valley") as LivingValley
	if v == null or not is_instance_valid(v):
		_gate("JC08", false, "valley for the start-time checks")
		return
	var s := v.session
	var tick := int(s.chronicle.call(&"get_tick"))
	var start: Dictionary = s.journey.get("start", {}) if s.journey.get("start") is Dictionary else {}
	_gate("JC08", posmod(tick, 1440) == 15 * 60 and int(start.get("tick", -1)) == tick,
		"a new journey starts at 15:00 game time (the lead, 22 December: the town still open, the evening ahead)",
		"tick=%d minute_of_day=%d date=%s" % [tick, posmod(tick, 1440), String(s.chronicle.call(&"get_date"))])
	var hols := JourneyStartT.core_holidays(s.settlement_culture(s.active_settlement_id))
	var day_of_year := posmod(floori(float(tick) / 1440.0), 360) + 1
	var holiday_ok := false
	for h: Dictionary in hols:
		if String(h["id"]) == String(start.get("holiday_id", "")) and posmod(int(h["day_of_year"]) - day_of_year, 360) == int(start.get("days_before", -1)):
			holiday_ok = true
	_gate("JC09", holiday_ok and int(start.get("days_before", 0)) == JourneyStartT.DEFAULT_NEAR_HOLIDAY_DAYS,
		"the start date is the OPENING date: %d days before a core holiday of the start culture" % JourneyStartT.DEFAULT_NEAR_HOLIDAY_DAYS,
		"holiday=%s (%s) doy=%d" % [String(start.get("holiday_id", "")), String(start.get("holiday_name", "")), day_of_year])
	var rig_hour := v.atmosphere_rig.get_hour() if v.atmosphere_rig != null else -1.0
	_gate("JC10", absf(rig_hour - 15.0) < 0.25,
		"the sky clock opens in the afternoon with the Chronicle", "rig_hour=%.3f" % rig_hour)
	# WS1 sets the OPENING date, WS4's living clock sets the hour: exactly one of them moves the hour.
	var clock: Node = v.get("living_clock") as Node
	_gate("JC18", String(start.get("hour_set_by", "")) == "living_clock" and clock != null and posmod(tick, 1440) == 15 * 60,
		"the OPENING date comes from the journey, the 15:00 hour from the WS4 living clock (session_config start_hour)",
		"hour_set_by=%s clock=%s" % [String(start.get("hour_set_by", "")), str(clock != null)])
	# The start hour is a session-config key (`start_hour`) that the wizard sets and WS4's living clock also reads.
	var cfg: Dictionary = j.get("cfg", {}) as Dictionary
	var cfg_h := JourneyStartT.start_hour_from_config(cfg)
	var dawn := JourneyStartT.opening_start(0, "hearthfolk", 0, 6.5)
	var dflt := JourneyStartT.opening_start(0, "hearthfolk", 0)
	_gate("JC17", cfg.has(JourneyStartT.START_HOUR_KEY) and is_equal_approx(cfg_h, 15.0)
		and is_equal_approx(JourneyStartT.start_hour_from_config({}), 15.0)
		and int(dawn["tick"]) == 390 and int(dflt["tick"]) == 900,
		"the wizard asks for 15:00 through the shared `start_hour` key; the start moment follows it",
		"cfg start_hour=%.2f, 06:30 -> tick %d, default -> tick %d" % [cfg_h, int(dawn["tick"]), int(dflt["tick"])])


func _section_travel(launcher: RealmLauncher, j: Dictionary) -> void:
	var v: LivingValley = j.get("valley") as LivingValley
	if v == null or not is_instance_valid(v):
		_gate("JC11", false, "valley for the travel checks")
		return
	var seed0 := v.session.world_seed
	var hash0 := String(v.session.chronicle.call(&"state_hash"))
	var sid0 := v.session.active_settlement_id
	var bg0 := String((v.session.journey.get("background", {}) as Dictionary).get("id", ""))
	var op0 := v.session.opening_preset_id()

	# F7 is the signpost's travel_requested: the same path the overlay's Depart button takes.
	launcher.realm_travel_signpost.travel_requested.emit(0, "inn", {"slot": 0, "theme_id": launcher.active_theme_id, "source": "test"})
	await _frames(6)
	var inn := launcher.active_world
	var inn_ok := launcher.active_scene_id == "inn" and inn != null
	var inn_preset := String(inn.get("local_preset")) if inn_ok else ""
	var inn_name := String(inn.get("local_name")) if inn_ok else ""
	_gate("JC11", inn_ok, "valley -> F7 -> the Sunken Flagon", "scene=%s" % launcher.active_scene_id)
	_gate("JC12", inn_preset == op0 and op0 != "" and inn_preset != String(launcher.active_journey.get("preset", "")),
		"the inn gets the background's OPENING preset, not the world preset",
		"local_preset=%s opening=%s world=%s name=%s" % [inn_preset, op0, String(launcher.active_journey.get("preset", "")), inn_name])
	_gate("JC13", int(launcher.active_session_config.get("seed", 0)) == seed0 and String(launcher.active_session_config.get("preset", "")) == v_preset(launcher),
		"realm travel carries seed and preset to the inn",
		"seed=%d preset=%s" % [int(launcher.active_session_config.get("seed", 0)), String(launcher.active_session_config.get("preset", ""))])

	launcher.realm_travel_signpost.travel_requested.emit(0, "valley", {"slot": 0, "theme_id": launcher.active_theme_id, "source": "test"})
	await _frames(6)
	var v2 := launcher.active_world as LivingValley
	var back_ok := v2 != null and v2.session != null
	var seed1 := v2.session.world_seed if back_ok else -1
	var hash1 := String(v2.session.chronicle.call(&"state_hash")) if back_ok else ""
	var sid1 := v2.session.active_settlement_id if back_ok else -1
	var bg1 := String((v2.session.journey.get("background", {}) as Dictionary).get("id", "")) if back_ok else ""
	_gate("JC14", back_ok and seed1 == seed0, "F7 back to the valley keeps the seed", "seed %d -> %d" % [seed0, seed1])
	_gate("JC15", back_ok and hash1 == hash0 and hash0 != "", "F7 back to the valley keeps the Chronicle hash",
		"%s -> %s" % [hash0.substr(0, 16), hash1.substr(0, 16)])
	_gate("JC16", back_ok and sid1 == sid0 and bg1 == bg0 and bg0 != "", "F7 back keeps the start settlement and background",
		"sid %d -> %d, bg %s -> %s" % [sid0, sid1, bg0, bg1])


func v_preset(launcher: RealmLauncher) -> String:
	return String(launcher.active_journey.get("preset", ""))
