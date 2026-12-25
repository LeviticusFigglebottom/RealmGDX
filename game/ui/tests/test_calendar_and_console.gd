extends SceneTree
## Step 6 CalendarHud (G-48) & DevConsole (G-39) Headless Verification Suite
##
## Run headless from `game/`:
##   Godot_v4.8-beta5_win64_console.exe --headless --path . --script res://ui/tests/test_calendar_and_console.gd

const TEST_SEED := 0x43414C39

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		var msg := "FAIL: %s%s" % [label, (" — " + detail) if detail != "" else ""]
		_failures.append(msg)
		print("  [X] " + msg)


func _initialize() -> void:
	print("=== Step 6 CalendarHud (G-48) & DevConsole (G-39) Test Suite ===")
	var tmp_dir := OS.get_user_data_dir().path_join("ui_cal_console_test_%d" % OS.get_process_id())
	if not DirAccess.dir_exists_absolute(tmp_dir):
		DirAccess.make_dir_recursive_absolute(tmp_dir)

	var gs := GameSession.new(TEST_SEED, "ui-cal-console-world")
	var cw := gs.create_world(TEST_SEED, "old_empire", {"time.days_per_season": 90})
	_check(bool(cw.get("ok", false)), "GameSession.create_world ok", String(cw.get("error", "")))
	if not bool(cw.get("ok", false)):
		_finish(tmp_dir)
		return

	var s0 := gs.join_slot(20001, 1, 0)
	var s1 := gs.join_slot(20002, 2, 1)
	_check(s0 == 0 and s1 == 1, "joined player slots 0 and 1")

	_test_calendar_hud(gs)
	_test_dev_console(gs, tmp_dir)
	_lint_ui_sources()

	_finish(tmp_dir)


# ==============================================================================
# 1. CalendarHud (G-48) Tests
# ==============================================================================

func _test_calendar_hud(gs: GameSession) -> void:
	print("--- Testing CalendarHud (G-48) ---")
	var hud := CalendarHud.new()
	root.add_child(hud)

	var season_events: Array[String] = []
	var phase_events: Array[String] = []
	hud.season_changed.connect(func(old_s: String, new_s: String) -> void:
		season_events.append("%s->%s" % [old_s, new_s])
	)
	hud.phase_changed.connect(func(old_p: String, new_p: String) -> void:
		phase_events.append("%s->%s" % [old_p, new_p])
	)

	# Neutral skin, upright, WCAG AA >= 4.5:1 across all 4 seasonal accents
	_check(hud.active_skin_id == "neutral", "CalendarHud defaults to neutral UiSkin")
	var snap0 := hud.update_from_tick(0, "Alderford", {"festival": "Firstbell", "weather": "Clear"})
	_check(bool(hud.get_snapshot()["upright"]), "CalendarHud all controls upright (rotation == 0)")
	var cr_neutral := hud.get_contrast_report()
	_check(bool(cr_neutral["passes_wcag_aa"]), "neutral skin WCAG AA >= 4.5:1 across all seasons", "min=%.2f" % float(cr_neutral["min_contrast"]))
	_check(int(snap0["year"]) == 0 and String(snap0["season"]) == "Spring" and String(snap0["month_name"]) == "Firstthaw" and int(snap0["day"]) == 1, "tick 0 == Year 0 Spring Firstthaw Day 1")
	_check(String(snap0["time_24h"]) == "00:00" and String(snap0["phase"]) == "Night", "tick 0 == 00:00 Night")
	var ui0 := hud.get_snapshot()
	_check(String(ui0["ui_place_text"]) == "Alderford" and bool(ui0["ui_place_visible"]), "place label displayed when provided")
	_check(String(ui0["ui_tags_text"]).find("FIRSTBELL") >= 0 and String(ui0["ui_tags_text"]).find("CLEAR") >= 0, "festival + weather tags displayed")

	# Empty place/tags hide cleanly
	hud.update_from_tick(0, "", {})
	var ui_clean := hud.get_snapshot()
	_check(not bool(ui_clean["ui_place_visible"]) and not bool(ui_clean["ui_tags_visible"]), "empty place & tags hidden")

	# All 24 hours & 5 phases check
	var expected_phases := {
		0: "Night", 1: "Night", 2: "Night", 3: "Night", 4: "Night",
		5: "Dawn", 6: "Dawn", 7: "Dawn",
		8: "Morning", 9: "Morning", 10: "Morning", 11: "Morning",
		12: "Noon", 13: "Noon", 14: "Noon", 15: "Noon", 16: "Noon",
		17: "Dusk", 18: "Dusk", 19: "Dusk", 20: "Dusk",
		21: "Night", 22: "Night", 23: "Night",
	}
	var phases_ok := true
	for h in 24:
		var st_h := hud.update_from_tick(h * 60 + 15)
		if String(st_h["phase"]) != String(expected_phases[h]) or String(st_h["time_24h"]) != ("%02d:15" % h):
			phases_ok = false
			break
	_check(phases_ok, "all 24 hours map accurately to HH:MM and Dawn/Morning/Noon/Dusk/Night")
	_check(phase_events.size() >= 5, "phase_changed signal emitted across full day cycle", "events=%d" % phase_events.size())

	# All 4 seasons rollover + 360-day Year wrap
	season_events.clear()
	var s_sp := hud.update_from_tick(0)
	var accent_sp := String(hud.get_snapshot()["season_accent_hex"])
	var s_su := hud.update_from_tick(90 * 1440)
	var accent_su := String(hud.get_snapshot()["season_accent_hex"])
	var s_au := hud.update_from_tick(180 * 1440)
	var accent_au := String(hud.get_snapshot()["season_accent_hex"])
	var s_wi := hud.update_from_tick(270 * 1440)
	var accent_wi := String(hud.get_snapshot()["season_accent_hex"])
	_check(String(s_sp["season"]) == "Spring" and String(s_sp["month_name"]) == "Firstthaw", "Day 1 == Spring / Firstthaw")
	_check(String(s_su["season"]) == "Summer" and String(s_su["month_name"]) == "Highsun", "Day 91 == Summer / Highsun")
	_check(String(s_au["season"]) == "Autumn" and String(s_au["month_name"]) == "Ciderfall", "Day 181 == Autumn / Ciderfall")
	_check(String(s_wi["season"]) == "Winter" and String(s_wi["month_name"]) == "Darkmoon", "Day 271 == Winter / Darkmoon")
	_check(accent_sp != accent_su and accent_su != accent_au and accent_au != accent_wi and accent_sp != accent_wi,
		"distinct seasonal accent colors across all 4 seasons")

	# End of Year 0 (Day 360 23:59) -> Start of Year 1 (Day 1 00:00)
	var end_y1 := hud.update_from_tick(360 * 1440 - 1)
	_check(int(end_y1["year"]) == 0 and String(end_y1["season"]) == "Winter" and String(end_y1["month_name"]) == "Snowend" and int(end_y1["day"]) == 30 and String(end_y1["time_24h"]) == "23:59",
		"Year 0 final tick == Year 0 Winter Snowend Day 30 23:59")
	var start_y2 := hud.update_from_tick(360 * 1440)
	_check(int(start_y2["year"]) == 1 and String(start_y2["season"]) == "Spring" and String(start_y2["month_name"]) == "Firstthaw" and int(start_y2["day"]) == 1 and String(start_y2["time_24h"]) == "00:00",
		"Year 1 wrap == Year 1 Spring Firstthaw Day 1 00:00")
	_check(season_events == ["Spring->Summer", "Summer->Autumn", "Autumn->Winter", "Winter->Spring"],
		"season_changed emitted all 4 transitions in order", str(season_events))

	# Alternate days_per_season divisor (45 days/season -> 8 half-seasons cycling 4 seasons twice/year)
	var alt45 := CalendarHud.decompose_tick(45 * 1440, 45, 0)
	_check(String(alt45["season"]) == "Summer" and int(alt45["days_per_season"]) == 45, "days_per_season=45 transitions to Summer on day 46")

	# Leap / intercalary day rollover (leap_interval_years = 4)
	hud.set_calendar_rules(90, 4)
	# Years 0..2 = 1080 days; Year 3 day 360 = day index 1439; Year 3 leap day = day index 1440; Year 4 day 1 = day index 1441
	var y4_d30 := hud.update_from_tick(1439 * 1440 + 12 * 60)
	_check(int(y4_d30["year"]) == 3 and bool(y4_d30["is_leap_year"]) and not bool(y4_d30["is_leap_day"]) and int(y4_d30["day"]) == 30,
		"Year 3 day 360 is Snowend Day 30 (leap year, non-leap day)")
	var y4_leap := hud.update_from_tick(1440 * 1440 + 12 * 60)
	_check(int(y4_leap["year"]) == 3 and bool(y4_leap["is_leap_year"]) and bool(y4_leap["is_leap_day"]) and int(y4_leap["day"]) == 31 and String(y4_leap["leap_day_name"]) == "Yearstide",
		"Year 3 day 361 is intercalary Yearstide leap day")
	_check(String(hud.get_snapshot()["ui_tags_text"]).find("YEARSTIDE") >= 0, "intercalary leap day auto-tags YEARSTIDE")
	var y5_d1 := hud.update_from_tick(1441 * 1440)
	_check(int(y5_d1["year"]) == 4 and not bool(y5_d1["is_leap_year"]) and not bool(y5_d1["is_leap_day"]) and String(y5_d1["season"]) == "Spring" and int(y5_d1["day"]) == 1,
		"Year 4 starts cleanly after leap day on Spring Firstthaw Day 1")
	hud.set_calendar_rules(90, 0)

	# Dark-place override & rot_ground (`dark_rot`) WCAG AA contrast check
	hud.set_skin_context({"place_kind": "dungeon"})
	_check(hud.active_skin_id == "dark" and not hud.use_rot_ground, "dungeon context activates dark HUD override")
	var cr_dark := hud.get_contrast_report()
	_check(bool(cr_dark["passes_wcag_aa"]), "dark skin WCAG AA >= 4.5:1 across all seasons", "min=%.2f" % float(cr_dark["min_contrast"]))

	hud.set_skin_context({"place_kind": "rot_site"})
	_check(hud.active_skin_id == "dark" and hud.use_rot_ground and bool(hud.active_spec.get("rot_ground_active", false)),
		"rot_site context activates dark + rot_ground HUD override")
	var cr_rot := hud.get_contrast_report()
	_check(bool(cr_rot["passes_wcag_aa"]), "dark_rot skin WCAG AA >= 4.5:1 across all seasons", "min=%.2f" % float(cr_rot["min_contrast"]))

	hud.set_dark_override(false)
	_check(hud.active_skin_id == "neutral", "clearing dark override returns to neutral skin")

	# Live Chronicle binding
	var cur_ch_tick := int(gs.chronicle.call(&"get_tick"))
	gs.chronicle.call(&"run_to_tick", cur_ch_tick + 60 * 14 + 35) # +14:35
	var ch_snap := hud.update_from_chronicle(gs.chronicle, "Ironkeep", {"weather": "Overcast"})
	_check(int(ch_snap["tick"]) == int(gs.chronicle.call(&"get_tick")), "CalendarHud synced directly to live Chronicle tick")

	# 2-player HUD isolation (independent slot HUDs with different places & dark overrides)
	var hud_p1 := CalendarHud.new()
	hud_p1.player_slot = 1
	root.add_child(hud_p1)
	hud_p1.set_skin_context({"place_kind": "crypt"})
	hud_p1.update_from_tick(180 * 1440 + 6 * 60, "Deep Vault")
	_check(hud.active_skin_id == "neutral" and String(hud.get_snapshot()["ui_place_text"]) == "Ironkeep",
		"slot 0 CalendarHud unaffected by slot 1 dark-place CalendarHud")
	_check(hud_p1.active_skin_id == "dark" and String(hud_p1.get_snapshot()["ui_place_text"]) == "Deep Vault",
		"slot 1 CalendarHud holds its own dark register & place")

	hud_p1.free()
	hud.free()


# ==============================================================================
# 2. DevConsole (G-39) Tests
# ==============================================================================

func _test_dev_console(gs: GameSession, tmp_dir: String) -> void:
	print("--- Testing DevConsole (G-39) ---")
	var console0 := DevConsole.new()
	var console1 := DevConsole.new()
	root.add_child(console0)
	root.add_child(console1)

	console0.bind_session(gs, 0, tmp_dir)
	console1.bind_session(gs, 1, tmp_dir)

	var skin_cb_log: Array[String] = []
	var tick_cb_log: Array[int] = []
	var deed_cb_log: Array[String] = []
	var notice_cb_log: Array[String] = []
	console0.register_callback("on_skin", func(sid: String, rot: bool) -> void:
		skin_cb_log.append("%s:%s" % [sid, "rot" if rot else "std"])
	)
	console0.register_callback("on_tick", func(delta: int, new_t: int) -> void:
		tick_cb_log.append(delta)
		tick_cb_log.append(new_t)
	)
	console0.register_callback("on_deed", func(sl: int, dk: String, _ctx: Dictionary) -> void:
		deed_cb_log.append("%d:%s" % [sl, dk])
	)
	console0.register_callback("on_notice", func(sl: int, nk: String, _ctx: Dictionary) -> void:
		notice_cb_log.append("%d:%s" % [sl, nk])
	)

	# Styling, upright & WCAG contrast check
	_check(console0.active_skin_id == "neutral", "DevConsole defaults to neutral UiSkin (dark leather + brass)")
	_check(console0.is_all_upright(), "DevConsole all child controls upright (rotation == 0)")
	var c_cr := console0.get_contrast_report()
	_check(bool(c_cr["passes_wcag_aa"]), "DevConsole neutral WCAG AA >= 4.5:1", "body=%.2f" % float(c_cr["body_contrast"]))

	# 1) help & help <cmd>
	var r_help := console0.run_command("help")
	_check(bool(r_help["ok"]) and (r_help.get("commands", []) as Array).size() >= 10, "help lists all 10 built-in commands")
	var r_help_t := console0.run_command("help tick")
	_check(bool(r_help_t["ok"]) and String(r_help_t["target"]) == "tick", "help tick shows command usage")
	var r_help_bad := console0.run_command("help nonexistent")
	_check(not bool(r_help_bad["ok"]), "help rejects unknown command")

	# 2) status
	var r_stat := console0.run_command("status")
	_check(bool(r_stat["ok"]) and bool((r_stat["data"] as Dictionary).get("chronicle_ready", false)), "status reports bound live Chronicle")
	_check(int((r_stat["data"] as Dictionary).get("player_slot", -1)) == 0, "status reports slot 0")

	# 3) knobs [prefix]
	var r_knobs_all := console0.run_command("knobs")
	_check(bool(r_knobs_all["ok"]) and int(r_knobs_all["match_count"]) >= 10, "knobs lists schema knobs", "count=%d" % int(r_knobs_all.get("match_count", 0)))
	var r_knobs_time := console0.run_command("knobs time.")
	_check(bool(r_knobs_time["ok"]) and int(r_knobs_time["match_count"]) >= 1 and ("time.days_per_season" in (r_knobs_time["shown_keys"] as Array)),
		"knobs time. filters schema knobs cleanly")

	# 4) tick <n> (positive + negative controls)
	var pre_tick := int(gs.chronicle.call(&"get_tick"))
	var r_tick := console0.run_command("tick 120")
	_check(bool(r_tick["ok"]) and int(r_tick["tick"]) == pre_tick + 120, "tick 120 advanced live Chronicle by 120 ticks")
	_check(tick_cb_log.size() == 2 and tick_cb_log[0] == 120 and tick_cb_log[1] == pre_tick + 120, "on_tick callback invoked")
	for bad_t: String in ["tick", "tick 0", "tick -5", "tick abc", "tick 999999999", "tick 10 20"]:
		var bt := console0.run_command(bad_t)
		_check(not bool(bt["ok"]), "invalid tick rejected: '%s'" % bad_t)
	_check(int(gs.chronicle.call(&"get_tick")) == pre_tick + 120, "rejected tick commands left Chronicle tick unchanged")

	# 5) deed <kind> [args] + per-slot isolation (slot 0 vs slot 1)
	var s1_feed_snap := RealmRng.hash_variant(gs.notice_feed.to_dict(1))
	var r_deed := console0.run_command("deed Arson witnessed=true settlement_id=1 text=\"Barn set ablaze\"")
	_check(bool(r_deed["ok"]) and String(r_deed["deed"]) == "Arson", "deed Arson pushed to slot 0", String(r_deed.get("error", "")))
	_check(deed_cb_log == ["0:Arson"], "on_deed callback invoked with slot 0")
	var r_deed_bad := console0.run_command("deed NotARealDeed")
	_check(not bool(r_deed_bad["ok"]), "deed rejects unknown deed kind")
	_check(RealmRng.hash_variant(gs.notice_feed.to_dict(1)) == s1_feed_snap, "slot 0 deed did NOT leak into slot 1 NoticeFeed")

	# 6) notice <kind> [args] (event + situation + quoted text + negative control)
	var r_not_ev := console0.run_command("notice Famine settlement_id=1 \"Granaries running bare\"")
	_check(bool(r_not_ev["ok"]) and String(r_not_ev["notice"]) == "event.Famine", "notice Famine pushed to slot 0")
	var r_not_sit := console0.run_command("notice siege:boil settlement_id=1")
	_check(bool(r_not_sit["ok"]) and String(r_not_sit["notice"]) == "situation.siege.boil", "notice siege:boil pushed to slot 0")
	_check(notice_cb_log.size() == 2, "on_notice callback invoked twice")
	var r_not_bad := console0.run_command("notice NotAnEvent")
	_check(not bool(r_not_bad["ok"]), "notice rejects unknown world event")
	var r_not_bad_sit := console0.run_command("notice siege:bogus")
	_check(not bool(r_not_bad_sit["ok"]), "notice rejects unknown situation stage")
	_check(RealmRng.hash_variant(gs.notice_feed.to_dict(1)) == s1_feed_snap, "slot 0 notices did NOT leak into slot 1 NoticeFeed")

	# Slot 1 console pushes to slot 1 ONLY without touching slot 0!
	var s0_feed_snap := RealmRng.hash_variant(gs.notice_feed.to_dict(0))
	var r_s1_not := console1.run_command("notice Battle settlement_id=2")
	_check(bool(r_s1_not["ok"]) and int(r_s1_not["slot"]) == 1, "console1 pushed notice strictly to slot 1")
	_check(RealmRng.hash_variant(gs.notice_feed.to_dict(1)) != s1_feed_snap, "sensitivity control: slot 1 NoticeFeed updated by console1")
	_check(RealmRng.hash_variant(gs.notice_feed.to_dict(0)) == s0_feed_snap, "bidirectional isolation: slot 0 NoticeFeed untouched by console1")

	# 7) save <slot> & load <slot> (with real Format-3 .rlmsav + path traversal rejection)
	var saved_tick := int(gs.chronicle.call(&"get_tick"))
	var r_save := console0.run_command("save dev_test_slot")
	_check(bool(r_save["ok"]), "save dev_test_slot succeeded", String(r_save.get("error", "")))
	var saved_path := String(r_save.get("path", ""))
	_check(FileAccess.file_exists(saved_path) and bool(SaveGame.validate_file(saved_path).get("ok", false)),
		"saved .rlmsav exists and passes SaveGame.validate_file")

	# Advance tick, then load back and verify exact tick restoration!
	console0.run_command("tick 360")
	_check(int(gs.chronicle.call(&"get_tick")) == saved_tick + 360, "tick advanced past saved_tick")
	var r_load := console0.run_command("load dev_test_slot")
	_check(bool(r_load["ok"]), "load dev_test_slot succeeded", String(r_load.get("error", "")))
	_check(int(gs.chronicle.call(&"get_tick")) == saved_tick, "load restored exact Chronicle tick")

	# Path traversal & bad slot name negative controls
	for bad_slot_cmd: String in ["save ../escape", "save sub/dir", "save a\\b", "save con", "load ../escape", "load missing_slot_xyz"]:
		var bs := console0.run_command(bad_slot_cmd)
		_check(not bool(bs["ok"]), "bad save/load slot rejected: '%s'" % bad_slot_cmd)

	# 8) skin <culture> (valid cultures + dark_rot + unknown skin rejection)
	var r_skin1 := console0.run_command("skin fjordfolk")
	_check(bool(r_skin1["ok"]) and console0.active_skin_id == "fjordfolk" and not console0.active_rot_ground, "skin fjordfolk applied")
	_check(bool(console0.get_contrast_report()["passes_wcag_aa"]), "fjordfolk skin passes WCAG AA >= 4.5:1")
	var r_skin2 := console0.run_command("skin dark_rot")
	_check(bool(r_skin2["ok"]) and console0.active_skin_id == "dark" and console0.active_rot_ground, "skin dark_rot applied")
	_check(bool(console0.get_contrast_report()["passes_wcag_aa"]), "dark_rot skin passes WCAG AA >= 4.5:1")
	var r_skin_bad := console0.run_command("skin neon_cyberpunk")
	_check(not bool(r_skin_bad["ok"]) and console0.active_skin_id == "dark" and console0.active_rot_ground,
		"unknown skin rejected without mutating active skin")
	_check(skin_cb_log == ["fjordfolk:std", "dark:rot"], "on_skin callback received valid skin changes only")
	console0.run_command("skin neutral")

	# 9) clear & tokenizer error handling
	var r_unterm := console0.run_command("notice Famine \"unterminated")
	_check(not bool(r_unterm["ok"]), "unterminated quote rejected cleanly")
	var r_unk := console0.run_command("does_not_exist 1 2")
	_check(not bool(r_unk["ok"]), "unknown command rejected cleanly")
	_check(console0.get_log_lines().size() > 5, "console log accumulated entries before clear")
	var r_clr := console0.run_command("clear")
	_check(bool(r_clr["ok"]) and console0.get_log_lines().is_empty(), "clear emptied console log")

	# 10) Command History Up/Down + unsent draft preservation
	var hist_con := DevConsole.new()
	root.add_child(hist_con)
	hist_con.run_command("help")
	hist_con.run_command("clear")
	hist_con.run_command("skin dark")
	hist_con._input_edit.text = "unsent_draft"
	_check(hist_con.history_prev() == "skin dark", "Up 1 -> most recent history entry")
	_check(hist_con.history_prev() == "clear", "Up 2 -> previous history entry")
	_check(hist_con.history_prev() == "help", "Up 3 -> earliest history entry")
	_check(hist_con.history_prev() == "help", "Up past start clamps at earliest entry")
	_check(hist_con.history_next() == "clear", "Down 1 -> next history entry")
	_check(hist_con.history_next() == "skin dark", "Down 2 -> newest history entry")
	_check(hist_con.history_next() == "unsent_draft", "Down past end restores unsent draft")
	hist_con.free()

	# 11) Tab Autocomplete (commands + 2nd token vocabularies)
	var ac_cl := console0.autocomplete("cl")
	_check(String(ac_cl["completed"]) == "clear ", "autocomplete('cl') -> 'clear '")
	var ac_s := console0.autocomplete("s")
	_check((ac_s["candidates"] as Array) == ["save", "skin", "status"], "autocomplete('s') -> save, skin, status")
	var ac_skin := console0.autocomplete("skin fj")
	_check(String(ac_skin["completed"]) == "skin fjordfolk", "autocomplete('skin fj') -> 'skin fjordfolk'")
	var ac_deed := console0.autocomplete("deed Ars")
	_check(String(ac_deed["completed"]) == "deed Arson", "autocomplete('deed Ars') -> 'deed Arson'")
	var ac_not := console0.autocomplete("notice Fam")
	_check(String(ac_not["completed"]) == "notice Famine", "autocomplete('notice Fam') -> 'notice Famine'")
	var ac_knob := console0.autocomplete("knobs time.days_per")
	_check(String(ac_knob["completed"]) == "knobs time.days_per_season", "autocomplete('knobs time.days_per') -> 'knobs time.days_per_season'")

	# 12) Custom command extension & built-in protection
	var reg_ok := console0.register_command("ping", "ping [msg]", "Echo test.", func(a: Array[String], _c: DevConsole) -> Dictionary:
		return {"ok": true, "lines": ["pong: " + " ".join(a)]}
	)
	_check(reg_ok, "register_command('ping') ok")
	var r_ping := console0.run_command("ping hello")
	_check(bool(r_ping["ok"]) and (r_ping["lines"] as Array) == ["pong: hello"], "custom command executed")
	_check(not console0.unregister_command("help"), "built-in command cannot be unregistered")
	_check(console0.unregister_command("ping"), "custom command unregistered cleanly")

	console1.free()
	console0.free()


# ==============================================================================
# 3. Static Architecture & Multiplayer Lint on New UI Modules
# ==============================================================================

func _lint_ui_sources() -> void:
	var ui_files := [
		"res://ui/calendar_hud.gd",
		"res://ui/dev_console.gd",
	]
	var forbidden := [
		"randf(", "randi(", "RandomNumberGenerator",
		"var_to_bytes", "store_var",
		"the_player", "get_player(", "local_player", "/root/",
	]
	var hits: Array[String] = []
	for path: String in ui_files:
		var abs_p := ProjectSettings.globalize_path(path)
		var txt := FileAccess.get_file_as_string(abs_p)
		_check(txt != "", "lint readable: %s" % path)
		for line_raw in txt.split("\n"):
			var trimmed := line_raw.strip_edges()
			if trimmed.begins_with("#"):
				continue
			var code_part := trimmed.split("#")[0]
			for pat: String in forbidden:
				if code_part.find(pat) >= 0:
					hits.append("%s contains '%s'" % [path, pat])
	_check(hits.is_empty(), "CalendarHud & DevConsole static lint (0 singletons / 0 autoloads / 0 raw RNG)", "; ".join(hits))


func _cleanup_dir(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	for fn: String in DirAccess.get_files_at(dir_path):
		DirAccess.remove_absolute(dir_path.path_join(fn))
	DirAccess.remove_absolute(dir_path)


func _finish(tmp_dir: String) -> void:
	_cleanup_dir(tmp_dir)
	print("Summary: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		for f: String in _failures:
			print("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)
