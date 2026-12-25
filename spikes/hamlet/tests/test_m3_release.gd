extends SceneTree
## M3 Release Verification Suite (portable data root, fail-fast, Pause/Help UX, F5 history rebuild, auto_hamlet).
## Each gate pairs a positive assertion with a negative control that FAILS before/with the bad state.
##
## Run:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path spikes/hamlet --script res://tests/test_m3_release.gd

const HamletData := preload("res://core/hamlet_data_root.gd")
const LegacyDataRoot := preload("res://core/data_root.gd")
const PauseMenuT := preload("res://scenes/hamlet_pause_menu.gd")

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(id: String, ok: bool, detail: String, neg_ok: bool, neg_detail: String) -> void:
	var both := ok and neg_ok
	if not both:
		_fails += 1
	print("[%s] %-30s | %s | negctl: %s (%s)" % [
		"PASS" if both else "FAIL", id, detail, "CAUGHT" if neg_ok else "MISSED", neg_detail
	])


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("=== M3 RELEASE FEATURE & NEGATIVE-CONTROL SUITE ===")

	# ---- R1: Portable HamletDataRoot & unified loader resolution + missing/incomplete negative controls ----
	HamletData.reset("")
	var default_dir := HamletData.dir()
	var default_err := HamletData.missing_error()
	var unified_ok := (
		default_err == ""
		and LegacyDataRoot.dir() == default_dir
		and SiteSource.data_dir() == default_dir.path_join("config")
		and CottageGrammar.data_dir() == default_dir
		and CultureDress.data_dir().trim_suffix("/") == default_dir.path_join("cultures")
	)

	# Negative control 1a: nonexistent directory
	var fake_missing := default_dir.get_base_dir().path_join("__nonexistent_m3_data__")
	HamletData.reset(fake_missing)
	var err_missing := HamletData.missing_error()
	var site_missing := SiteSource.data_dir() == fake_missing.path_join("config")
	var gram_missing := CottageGrammar.data_dir() == fake_missing
	var cult_missing := CultureDress.data_dir().trim_suffix("/") == fake_missing.path_join("cultures")

	# Negative control 1b: incomplete data/ directory (has config/ & cultures/ but lacks biomes/)
	var tmp_incomplete := ProjectSettings.globalize_path("user://_tmp_incomplete_data_m3").simplify_path()
	DirAccess.make_dir_recursive_absolute(tmp_incomplete.path_join("config"))
	DirAccess.make_dir_recursive_absolute(tmp_incomplete.path_join("cultures"))
	HamletData.reset(tmp_incomplete)
	var err_incomplete := HamletData.missing_error()
	DirAccess.remove_absolute(tmp_incomplete.path_join("config"))
	DirAccess.remove_absolute(tmp_incomplete.path_join("cultures"))
	DirAccess.remove_absolute(tmp_incomplete)
	HamletData.reset("")
	CottageGrammar.reset_cache()

	var r1_neg_ok := (
		err_missing.contains("missing data/")
		and site_missing and gram_missing and cult_missing
		and err_incomplete.contains("biomes/")
	)
	_check("R1_portable_data_root", unified_ok,
			"dir=%s err='%s' unified=true" % [default_dir, default_err],
			r1_neg_ok, "missing='%s' incomplete='%s'" % [err_missing.left(48), err_incomplete.left(54)])

	# ---- R2: HamletDemo Esc Pause Menu, Time Cycle, Camera Toggle, F5 CTL<->IGN Rebuild & Fail-Fast ----
	var packed: PackedScene = load("res://scenes/hamlet_demo.tscn")
	var demo: HamletDemo = packed.instantiate()
	demo.build_visual_meshes = false
	demo.live_clock = false
	root.add_child(demo)
	await physics_frame
	await physics_frame

	var ctl_pop := demo.npc_actors.size()
	var slot_ok := demo.player_actor != null and demo.player_actor.slot == 0

	# Attach pause menu explicitly in headless test so we exercise its exact open/close/pause/input state machine!
	var pm: HamletPauseMenu = PauseMenuT.new()
	pm.demo = demo
	demo.pause_menu = pm
	demo.add_child(pm)
	await process_frame

	pm.open()
	var open_ok := pm.visible and paused and (not demo.player_ctrl.input_enabled)
	var cam_before := demo.player_ctrl.view
	demo.toggle_camera_view()
	var cam_after := demo.player_ctrl.view
	var t_before := demo.npc_actors[0].day_t
	demo.cycle_time_of_day()
	var t_after := demo.npc_actors[0].day_t
	pm.close(false)
	var close_ok := (not pm.visible) and (not paused) and demo.player_ctrl.input_enabled

	# Toggle CTL (-1, 31 pop) -> IGN (20, 18 pop) via load_history + verify slot 0 & population contrast.
	var ign_ok := demo.load_history(20)
	await physics_frame
	var ign_pop := demo.npc_actors.size()
	var ign_slot_ok := demo.player_actor != null and demo.player_actor.slot == 0

	# Negative control: forcing nodata causes _check_startup_prereqs() to reject startup cleanly!
	demo._control_nodata = true
	var neg_prereq := demo._check_startup_prereqs()
	HamletData.reset("")
	CottageGrammar.reset_cache()

	demo.queue_free()
	await physics_frame
	await physics_frame

	var r2_ok := (
		slot_ok and ctl_pop == 31 and open_ok and close_ok
		and cam_before != cam_after and absf(t_after - t_before) > 0.05
		and ign_ok and ign_pop == 18 and ign_slot_ok
	)
	var r2_neg_ok := neg_prereq.contains("missing data/")
	_check("R2_demo_ux_pause_and_history", r2_ok,
			"CTL=%d->IGN=%d slot0=%s pause_open=%s close=%s cam=%s->%s dt=%.2f->%.2f" % [
				ctl_pop, ign_pop, str(slot_ok and ign_slot_ok), str(open_ok), str(close_ok),
				str(cam_before), str(cam_after), t_before, t_after
			],
			r2_neg_ok, "nodata prereq='%s'" % neg_prereq.left(54))

	# ---- R3: Alternate seed auto_hamlet selection vs explicit oversized settlement negative control ----
	var s2_auto := SiteSource.from_chronicle({preset = "old_empire", seed = 2, settlement = 4, years = 40, auto_hamlet = true})
	var s2_raw := SiteSource.from_chronicle({preset = "old_empire", seed = 2, settlement = 4, years = 40, auto_hamlet = false})
	var raw_stamp := HamletStamper.new().stamp(s2_raw)
	var r3_ok := (
		not s2_auto.is_empty()
		and int(s2_auto.get("settlement_serial", 0)) != 4
		and SiteSource._estimate_volume_voxels(s2_auto) <= HamletStamper.MAX_VOLUME_VOXELS
		and int(s2_auto.get("population", 0)) > 0
	)
	var r3_neg_ok := bool(raw_stamp.get("refused", false))
	_check("R3_alt_seed_auto_hamlet", r3_ok,
			"seed2 auto=%s(s%d, pop=%d, bldgs=%d)" % [
				str(s2_auto.get("name", "")), int(s2_auto.get("settlement_serial", 0)),
				int(s2_auto.get("population", 0)), (s2_auto.get("buildings", []) as Array).size()
			],
			r3_neg_ok, "seed2 raw s4 (%s) refused=%s" % [str(s2_raw.get("name", "")), str(r3_neg_ok)])

	print("=== M3 RELEASE SUITE: %s (%d/3 passed) ===" % ["ALL PASS" if _fails == 0 else "FAIL", 3 - _fails])
	quit(0 if _fails == 0 else 1)
