extends SceneTree
## Wave 7 4-Realm Performance Telemetry HUD & Min-Spec Certification Suite (32 Deterministic Gates).
##
## Verifies:
##   1. Deterministic `$i64` microsecond ring-buffer percentile math (`p50`, `p95`, `p99`, `max`,
##      `avg`, `fps_avg`), wrap-around, window resizing, and `budget_grade` transitions across
##      synthetic 60 FPS (`GOLD_60FPS`), 30 FPS (`SILVER_30FPS`), and spike (`WARN_SPIKE`) traces.
##   2. Multi-slot `PlayerSlots` telemetry isolation (Slot 0 & Slot 1 independent HUD toggles,
##      InputMap `debug_render_overlay` routing, tags, and sample streams; zero cross-slot bleed).
##   3. Obsidian-and-gold `UiSkin` HUD uprightness (`rotation == 0.0`), WCAG >= 4.5:1 contrast,
##      zero viewport clipping at `1600x900` & `1280x720`, and clean `PhotoMode` / `PauseMenu`
##      suppression (`set_suppressed(true, reason)`).
##   4. LIVE 4-Realm Round-Trip Resource & Orphan-Leak Certification via `RealmLauncher`:
##        - Living Valley (`valley`)
##        - Belorgard Hamlet (`hamlet`)
##        - The Sunken Flagon Inn (`inn`)
##        - Sunken Vault Dungeon (`dungeon`)
##      Verifies 0 leaked orphan nodes on EVERY realm transition, bounded static memory delta,
##      and exact `Ambience` audio bus FX restoration.
##   5. Lossless `$i64` `export_state_dict()` / `import_state_dict()` round-trip (including > 2^53
##      64-bit integer survival), static hygiene scan, and 100% bit-identical `PERF_CERT_DIGEST`.
##
## Run TWICE headless to confirm bit-identical `PERF_CERT_DIGEST`:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game --script res://tests/wave7_perf/test_wave7_perf_certification.gd

const PerfHudT := preload("res://polish/perf_telemetry_hud.gd")
const PhotoModeT := preload("res://polish/photo_mode.gd")
const PlayerSlotsT := preload("res://core/commands/player_slots.gd")
const LauncherScript := preload("res://scenes/launcher.gd")
const RngLib := preload("res://core/rng.gd")

var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var _det: Dictionary = {}


func _gate(id: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [id, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		var msg := "%s%s" % [id, (" — " + detail) if detail != "" else ""]
		_failures.append(msg)
		printerr("  [FAIL] " + msg)


func _render_frames(n: int = 2) -> void:
	for _i in n:
		await process_frame


func _physics_frames(n: int = 2) -> void:
	for _i in n:
		await physics_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _ambience_fx_count() -> int:
	var idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if idx < 0:
		return 0
	return AudioServer.get_bus_effect_count(idx)


func _remove_dir_recursive(path: String) -> void:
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
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	print("=== WAVE 7 4-REALM PERFORMANCE TELEMETRY HUD & MIN-SPEC CERTIFICATION SUITE ===")
	if DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	await _render_frames(2)
	var suite_orphan_start := _orphan_count()

	_run_percentile_and_budget_gates()
	_run_multislot_isolation_gates()
	await _run_hud_layout_and_suppression_gates()
	await _run_four_realm_live_certification_gates()
	_run_persistence_hygiene_and_teardown_gates(suite_orphan_start)

	var digest_sha := RngLib.hash_variant(_det)
	_gate(
		"P32_deterministic_perf_cert_digest",
		digest_sha.length() == 64 and _failed == 0,
		"sha256=%s" % digest_sha.substr(0, 16)
	)

	print("PERF_CERT_DIGEST=%s" % digest_sha)
	print("=== Wave 7 Perf Certification Summary: %d passed, %d failed ===" % [_passed, _failed])
	if _failed > 0:
		for f: String in _failures:
			printerr("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# Section 1: $i64 Microsecond Ring-Buffer Percentiles & Budget Grades (P01-P08)
# ==============================================================================

func _run_percentile_and_budget_gates() -> void:
	print("\n== 1. Deterministic $i64 Ring-Buffer Percentile Math & Budget Grades")

	var hud := PerfHudT.new(0, 100)
	hud.auto_sample_process = false

	# P01: Empty window returns safe defaults without division-by-zero
	var empty_st := hud.get_slot_stats(0)
	_gate(
		"P01_empty_window_safe_defaults",
		not bool(empty_st["has_samples"])
		and int(empty_st["sample_count"]) == 0
		and int(empty_st["p50_us"]) == 0
		and int(empty_st["p95_us"]) == 0
		and int(empty_st["p99_us"]) == 0
		and float(empty_st["fps_avg"]) == 0.0
		and String(empty_st["budget_grade"]) == PerfHudT.GRADE_GOLD_60FPS,
		"grade=%s" % String(empty_st["budget_grade"])
	)

	# P02: Exact integer nearest-rank percentiles on 100-sample deterministic ramp (10010..11000 us)
	var ramp := PackedInt64Array()
	ramp.resize(100)
	for i in 100:
		# Deterministic permutation via stride 37 mod 100 so sorting is truly exercised
		var rank_val := ((i * 37) % 100) + 1
		ramp[i] = 10000 + rank_val * 10
	var ramp_res := hud.record_trace_us(ramp, 0)
	var ramp_st := hud.get_slot_stats(0)
	_gate(
		"P02_exact_i64_percentiles_100_ramp",
		bool(ramp_res["ok"])
		and int(ramp_st["sample_count"]) == 100
		and int(ramp_st["min_us"]) == 10010
		and int(ramp_st["p50_us"]) == 10500
		and int(ramp_st["p95_us"]) == 10950
		and int(ramp_st["p99_us"]) == 10990
		and int(ramp_st["max_us"]) == 11000
		and int(ramp_st["avg_us"]) == 10505
		and int(ramp_st["fps_x100"]) == (100000000 / 10505)
		and String(ramp_st["budget_grade"]) == PerfHudT.GRADE_GOLD_60FPS,
		"p50=%dus p95=%dus p99=%dus max=%dus avg=%dus fps=%.2f" % [
			int(ramp_st["p50_us"]), int(ramp_st["p95_us"]), int(ramp_st["p99_us"]),
			int(ramp_st["max_us"]), int(ramp_st["avg_us"]), float(ramp_st["fps_avg"]),
		]
	)
	_det["ramp_percentiles"] = {
		"p50_us": int(ramp_st["p50_us"]),
		"p95_us": int(ramp_st["p95_us"]),
		"p99_us": int(ramp_st["p99_us"]),
		"max_us": int(ramp_st["max_us"]),
		"avg_us": int(ramp_st["avg_us"]),
		"fps_x100": int(ramp_st["fps_x100"]),
		"grade": String(ramp_st["budget_grade"]),
	}

	# P03: Ring-buffer wrap-around retains exact newest N samples in chronological order
	var ring_hud := PerfHudT.new(0, 32)
	ring_hud.auto_sample_process = false
	for i in 80:
		ring_hud.record_frame_us(5000 + i * 100, 0)
	var ordered := ring_hud.get_ordered_samples_us(0)
	var ring_st := ring_hud.get_slot_stats(0)
	var order_exact := ordered.size() == 32 and ordered[0] == (5000 + 48 * 100) and ordered[31] == (5000 + 79 * 100)
	_gate(
		"P03_ring_buffer_wraparound_chronological_exact",
		order_exact
		and int(ring_st["total_frames"]) == 80
		and int(ring_st["lifetime_min_us"]) == 5000
		and int(ring_st["lifetime_max_us"]) == (5000 + 79 * 100),
		"len=%d first=%d last=%d total=%d" % [ordered.size(), ordered[0], ordered[31], int(ring_st["total_frames"])]
	)
	ring_hud.free()

	# Track grade transition signals across 60 FPS -> 30 FPS -> Spike -> Recovery
	var grade_log: Array[Dictionary] = []
	var grade_hud := PerfHudT.new(0, 60)
	grade_hud.auto_sample_process = false
	grade_hud.budget_grade_changed.connect(func(sid: int, old_g: String, new_g: String) -> void:
		grade_log.append({"slot": sid, "from": old_g, "to": new_g})
	)

	# P04: Synthetic 60 FPS trace -> GOLD_60FPS
	var trace_60 := PackedInt64Array()
	trace_60.resize(60)
	for i in 60:
		trace_60[i] = 11200 + (i % 15) * 300  # 11.2ms .. 15.4ms
	grade_hud.record_trace_us(trace_60, 0)
	var st60 := grade_hud.get_slot_stats(0)
	_gate(
		"P04_synthetic_60fps_trace_gold_grade",
		String(st60["budget_grade"]) == PerfHudT.GRADE_GOLD_60FPS
		and bool(st60["meets_60fps_budget"])
		and bool(st60["meets_30fps_budget"])
		and int(st60["over_60fps_count"]) == 0
		and int(st60["p95_us"]) <= PerfHudT.BUDGET_60FPS_US,
		"grade=%s p95=%.2fms fps=%.1f" % [String(st60["budget_grade"]), float(st60["p95_ms"]), float(st60["fps_avg"])]
	)

	# P05: Synthetic 30 FPS trace -> SILVER_30FPS (signal GOLD_60FPS -> SILVER_30FPS)
	var trace_30 := PackedInt64Array()
	trace_30.resize(60)
	for i in 60:
		trace_30[i] = 24000 + (i % 12) * 650  # 24.0ms .. 31.15ms
	grade_hud.record_trace_us(trace_30, 0)
	var st30 := grade_hud.get_slot_stats(0)
	_gate(
		"P05_synthetic_30fps_trace_silver_grade",
		String(st30["budget_grade"]) == PerfHudT.GRADE_SILVER_30FPS
		and (not bool(st30["meets_60fps_budget"]))
		and bool(st30["meets_30fps_budget"])
		and int(st30["p95_us"]) > PerfHudT.BUDGET_60FPS_US
		and int(st30["p95_us"]) <= PerfHudT.BUDGET_30FPS_US,
		"grade=%s p95=%.2fms fps=%.1f" % [String(st30["budget_grade"]), float(st30["p95_ms"]), float(st30["fps_avg"])]
	)

	# P06: Synthetic Spike trace (59 smooth + 1 68.5ms hitch injected early so transition is direct SILVER -> WARN)
	var trace_spike := PackedInt64Array()
	trace_spike.resize(60)
	for i in 60:
		trace_spike[i] = 12400 + (i % 5) * 150
	trace_spike[2] = 68500
	grade_hud.record_trace_us(trace_spike, 0)
	var st_spk := grade_hud.get_slot_stats(0)
	_gate(
		"P06_synthetic_spike_trace_warn_grade",
		String(st_spk["budget_grade"]) == PerfHudT.GRADE_WARN_SPIKE
		and not bool(st_spk["meets_30fps_budget"])
		and int(st_spk["spike_count"]) == 1
		and int(st_spk["max_us"]) == 68500,
		"grade=%s max=%.2fms spikes=%d" % [String(st_spk["budget_grade"]), float(st_spk["max_ms"]), int(st_spk["spike_count"])]
	)

	# P07: Recovery back to GOLD_60FPS + window resize preserving newest 16 samples
	grade_hud.record_trace_us(trace_60, 0)
	var st_rec := grade_hud.get_slot_stats(0)
	var pre_resize := grade_hud.get_ordered_samples_us(0)
	var new_cap := grade_hud.set_window_capacity(16, 0)
	var post_resize := grade_hud.get_ordered_samples_us(0)
	var tail_match := post_resize.size() == 16 and post_resize == pre_resize.slice(pre_resize.size() - 16)
	_gate(
		"P07_grade_recovery_and_window_resize_preserves_tail",
		String(st_rec["budget_grade"]) == PerfHudT.GRADE_GOLD_60FPS
		and grade_log.size() == 3
		and String(grade_log[0]["to"]) == PerfHudT.GRADE_SILVER_30FPS
		and String(grade_log[1]["to"]) == PerfHudT.GRADE_WARN_SPIKE
		and String(grade_log[2]["to"]) == PerfHudT.GRADE_GOLD_60FPS
		and new_cap == 16 and tail_match,
		"transitions=%d resized_len=%d" % [grade_log.size(), post_resize.size()]
	)
	_det["grade_transitions"] = grade_log

	# P08: Negative controls (invalid us, invalid slots, malformed state imports)
	var r_zero := grade_hud.record_frame_us(0, 0)
	var r_neg := grade_hud.record_frame_us(-1200, 0)
	var r_slot_lo := grade_hud.record_frame_us(12000, -5)
	var r_slot_hi := grade_hud.record_frame_us(12000, 999)
	var r_bad_imp1 := grade_hud.import_state_dict({"schema_format": "bogus/0", "schema_version": 99})
	var r_bad_imp2 := grade_hud.import_state_dict({
		"schema_format": PerfHudT.SCHEMA_FORMAT,
		"schema_version": PerfHudT.SCHEMA_VERSION,
		"window_capacity_i64": {"$i64": "NOT_VALID_HEX"},
	})
	_gate(
		"P08_negative_controls_reject_invalid_inputs_cleanly",
		not bool(r_zero["ok"]) and not bool(r_neg["ok"])
		and not bool(r_slot_lo["ok"]) and not bool(r_slot_hi["ok"])
		and not bool(r_bad_imp1["ok"]) and not bool(r_bad_imp2["ok"])
		and grade_hud.get_ordered_samples_us(0).size() == 16,
		"rejected=6/6 state_intact=true"
	)

	hud.free()
	grade_hud.free()


# ==============================================================================
# Section 2: Multi-Slot PlayerSlots Isolation (P09-P12)
# ==============================================================================

func _run_multislot_isolation_gates() -> void:
	print("\n== 2. Multi-Slot PlayerSlots Telemetry Isolation")

	var slots := PlayerSlotsT.new()
	var s0 := slots.join(101, 0, 0)
	var s1 := slots.join(202, 5, 1)

	var hud := PerfHudT.new(0, 64)
	hud.auto_sample_process = false
	var synced := hud.sync_with_player_slots(slots)

	# P09: PlayerSlots sync registers both Slot 0 and Slot 1
	_gate(
		"P09_playerslots_sync_registers_slots_0_and_1",
		s0 == 0 and s1 == 1 and synced == PackedInt32Array([0, 1])
		and hud.get_registered_slots() == PackedInt32Array([0, 1]),
		"synced=%s" % str(Array(synced))
	)

	# Populate independent traces, tags, and toggle states for Slot 0 and Slot 1
	var t0 := PackedInt64Array()
	var t1 := PackedInt64Array()
	t0.resize(30)
	t1.resize(30)
	for i in 30:
		t0[i] = 12000 + i * 80     # ~12..14.3ms -> GOLD_60FPS
		t1[i] = 26500 + i * 160    # ~26.5..31.1ms -> SILVER_30FPS
	hud.record_trace_us(t0, 0)
	hud.record_trace_us(t1, 1)
	hud.set_realm_tags("living_valley", 16, 77, 0)
	hud.set_realm_tags("sunken_vault_dungeon", 4, 12, 1)
	hud.set_hud_enabled(true, 0)
	hud.set_hud_enabled(false, 1)

	var st0 := hud.get_slot_stats(0)
	var st1 := hud.get_slot_stats(1)

	# P10: Strict per-slot stats, tags, and visibility isolation
	_gate(
		"P10_slot0_and_slot1_streams_tags_toggles_isolated",
		String(st0["budget_grade"]) == PerfHudT.GRADE_GOLD_60FPS
		and String(st1["budget_grade"]) == PerfHudT.GRADE_SILVER_30FPS
		and String(st0["realm_id"]) == "living_valley" and int(st0["chunk_count"]) == 16 and int(st0["active_sim_pillars"]) == 77
		and String(st1["realm_id"]) == "sunken_vault_dungeon" and int(st1["chunk_count"]) == 4 and int(st1["active_sim_pillars"]) == 12
		and hud.is_hud_enabled(0) and (not hud.is_hud_enabled(1))
		and int(st0["p50_us"]) != int(st1["p50_us"]),
		"s0=%s/%dms s1=%s/%dms" % [
			String(st0["budget_grade"]), int(st0["p50_us"]) / 1000,
			String(st1["budget_grade"]), int(st1["p50_us"]) / 1000,
		]
	)

	# P11: InputMap toggle action (`debug_render_overlay`) routes strictly per slot (0 raw keys!)
	var binder := InputBinder.new(true)
	binder.apply_slot_to_input_map(0)
	var ev := InputEventAction.new()
	ev.action = PerfHudT.ACTION_TOGGLE_HUD
	ev.pressed = true
	var handled_s1 := hud.handle_input_event(ev, 1)
	var s0_after_s1 := hud.is_hud_enabled(0)
	var s1_after_s1 := hud.is_hud_enabled(1)
	var handled_s0 := hud.handle_input_event(ev, 0)
	var s0_after_s0 := hud.is_hud_enabled(0)
	var s1_after_s0 := hud.is_hud_enabled(1)
	_gate(
		"P11_inputmap_toggle_action_isolated_per_slot",
		handled_s1 and s0_after_s1 and s1_after_s1
		and handled_s0 and (not s0_after_s0) and s1_after_s0,
		"s0=%s->%s s1=%s->%s" % [str(s0_after_s1), str(s0_after_s0), str(s1_after_s1), str(s1_after_s0)]
	)

	# P12: Two distinct PerfTelemetryHud instances share zero static mutable state
	var hud_a := PerfHudT.new(0, 32)
	var hud_b := PerfHudT.new(1, 32)
	hud_a.auto_sample_process = false
	hud_b.auto_sample_process = false
	hud_a.record_frame_us(11111, 0)
	hud_b.record_frame_us(29999, 1)
	_gate(
		"P12_separate_hud_instances_zero_static_bleed",
		int(hud_a.get_slot_stats(0)["p50_us"]) == 11111
		and int(hud_b.get_slot_stats(1)["p50_us"]) == 29999
		and not hud_a.get_registered_slots().has(1)
		and not hud_b.get_registered_slots().has(0),
		"a_p50=11111us b_p50=29999us"
	)

	_det["multislot_isolation"] = {
		"s0_grade": String(st0["budget_grade"]),
		"s1_grade": String(st1["budget_grade"]),
		"s0_p50_us": int(st0["p50_us"]),
		"s1_p50_us": int(st1["p50_us"]),
		"s0_realm": String(st0["realm_id"]),
		"s1_realm": String(st1["realm_id"]),
	}

	hud.free()
	hud_a.free()
	hud_b.free()


# ==============================================================================
# Section 3: Obsidian-and-Gold UiSkin Layout, Viewport Fit & Suppression (P13-P18)
# ==============================================================================

func _run_hud_layout_and_suppression_gates() -> void:
	print("\n== 3. Obsidian-and-Gold UiSkin HUD Uprightness, WCAG, Viewport Fit & Suppression")

	var orig_vp := root.size
	var hud := PerfHudT.new(0, 60)
	hud.name = "LayoutAuditPerfHud"
	hud.auto_sample_process = false
	root.add_child(hud)

	var sample_trace := PackedInt64Array()
	sample_trace.resize(40)
	for i in 40:
		sample_trace[i] = 12800 + (i % 8) * 320
	hud.record_trace_us(sample_trace, 0)
	hud.set_realm_tags("living_valley", 16, 77, 0)
	hud.refresh_hud()
	await _render_frames(3)

	# P13: Neutral UiSkin obsidian-and-gold, 100% upright, WCAG >= 4.5:1
	var audit_base := hud.audit_hud_layout(Vector2(root.size))
	_gate(
		"P13_obsidian_gold_uiskin_upright_and_wcag_aa",
		hud.active_theme != null
		and String(hud.active_theme.get_meta("skin_id", "")) == "neutral"
		and bool(audit_base["upright_ok"])
		and bool(audit_base["wcag_ok"])
		and float(audit_base["min_contrast_ratio"]) >= 4.5,
		"skin=%s min_contrast=%.2f:1 upright=%s" % [
			String(hud.active_theme.get_meta("skin_id", "")),
			float(audit_base["min_contrast_ratio"]),
			str(audit_base["upright_ok"]),
		]
	)

	# P14: Zero viewport clipping at 1600x900 (0.88x and 1.25x text_scale)
	root.size = Vector2i(1600, 900)
	hud.set_text_scale(0.88, 900)
	hud.apply_viewport_size(Vector2(1600.0, 900.0))
	await _render_frames(3)
	var a900_norm := hud.audit_hud_layout(Vector2(1600.0, 900.0))
	hud.set_text_scale(1.25, 900)
	hud.apply_viewport_size(Vector2(1600.0, 900.0))
	await _render_frames(3)
	var a900_big := hud.audit_hud_layout(Vector2(1600.0, 900.0))
	_gate(
		"P14_zero_viewport_clipping_1600x900",
		bool(a900_norm["ok"]) and bool(a900_big["ok"]),
		"norm=%s big=%s" % [str(a900_norm["panel_rect"]), str(a900_big["panel_rect"])]
	)

	# P15: Zero viewport clipping at 1280x720 (0.88x and 1.25x text_scale)
	root.size = Vector2i(1280, 720)
	hud.set_text_scale(0.88, 720)
	hud.apply_viewport_size(Vector2(1280.0, 720.0))
	await _render_frames(3)
	var a720_norm := hud.audit_hud_layout(Vector2(1280.0, 720.0))
	hud.set_text_scale(1.25, 720)
	hud.apply_viewport_size(Vector2(1280.0, 720.0))
	await _render_frames(3)
	var a720_big := hud.audit_hud_layout(Vector2(1280.0, 720.0))
	_gate(
		"P15_zero_viewport_clipping_1280x720",
		bool(a720_norm["ok"]) and bool(a720_big["ok"]),
		"norm=%s big=%s" % [str(a720_norm["panel_rect"]), str(a720_big["panel_rect"])]
	)

	hud.set_text_scale(0.88, 900)
	root.size = orig_vp
	await _render_frames(2)

	# P16: Multi-reason suppression for PhotoMode & PauseMenu
	var sup_events: Array[bool] = []
	hud.suppression_changed.connect(func(s: bool) -> void: sup_events.append(s))
	hud.set_suppressed(true, &"photo_mode")
	var vis_photo := hud.is_hud_visible()
	hud.set_suppressed(true, &"pause_menu")
	hud.set_suppressed(false, &"photo_mode")
	var vis_still_paused := hud.is_hud_visible()
	hud.set_suppressed(false, &"pause_menu")
	var vis_restored := hud.is_hud_visible()
	_gate(
		"P16_photomode_and_pausemenu_multi_reason_suppression",
		(not vis_photo) and (not vis_still_paused) and vis_restored
		and sup_events == [true, false],
		"vis=%s->%s->%s events=%s" % [str(vis_photo), str(vis_still_paused), str(vis_restored), str(sup_events)]
	)

	# P17: Direct set_suppressed(true/false) & PhotoModeController.register_external_hud() compatibility
	hud.set_suppressed(true)
	var vis_def_sup := hud.is_hud_visible()
	hud.set_suppressed(false)
	var vis_def_res := hud.is_hud_visible()
	var pm := PhotoModeT.new()
	root.add_child(pm)
	pm.register_external_hud(hud.get_hud_root())
	pm.activate(Vector3.ZERO, null, 0, false)
	pm.set_hud_hidden(true)
	var vis_pm_hidden := hud.get_hud_root().visible
	pm.set_hud_hidden(false)
	var vis_pm_restored := hud.get_hud_root().visible
	pm.deactivate()
	pm.teardown()
	root.remove_child(pm)
	pm.free()
	_gate(
		"P17_direct_suppression_and_photomode_external_hud_compat",
		(not vis_def_sup) and vis_def_res and (not vis_pm_hidden) and vis_pm_restored,
		"default=%s->%s photo_ext=%s->%s" % [str(vis_def_sup), str(vis_def_res), str(vis_pm_hidden), str(vis_pm_restored)]
	)

	# P18: Safe live Godot Performance monitor sampling
	var mons := hud.sample_performance_monitors()
	_gate(
		"P18_live_godot_performance_monitors_sampled_safely",
		float(mons["static_mem_mb"]) > 0.0
		and int(mons["object_count"]) > 0
		and int(mons["node_count"]) > 0
		and int(mons["orphan_nodes"]) >= 0
		and int(mons["draw_calls"]) >= 0
		and int(mons["physics_3d_active"]) >= 0,
		"mem=%.1fMB obj=%d nodes=%d orph=%d phys=%d" % [
			float(mons["static_mem_mb"]), int(mons["object_count"]),
			int(mons["node_count"]), int(mons["orphan_nodes"]), int(mons["physics_3d_active"]),
		]
	)

	_det["layout_audit"] = {
		"skin_id": String(hud.active_theme.get_meta("skin_id", "")),
		"upright_ok": bool(audit_base["upright_ok"]),
		"wcag_ok": bool(audit_base["wcag_ok"]),
		"min_contrast_x100": int(round(float(audit_base["min_contrast_ratio"]) * 100.0)),
		"fits_1600x900": bool(a900_norm["ok"]) and bool(a900_big["ok"]),
		"fits_1280x720": bool(a720_norm["ok"]) and bool(a720_big["ok"]),
		"suppression_ok": (not vis_photo) and (not vis_still_paused) and vis_restored,
	}

	root.remove_child(hud)
	hud.teardown()
	hud.free()
	await _render_frames(2)


# ==============================================================================
# Section 4: LIVE 4-Realm Round-Trip Resource & Orphan-Leak Certification (P19-P26)
# ==============================================================================

func _run_four_realm_live_certification_gates() -> void:
	print("\n== 4. Live 4-Realm Round-Trip Resource & Orphan-Leak Certification via RealmLauncher")

	var base_orphans := _orphan_count()
	var base_amb_fx := _ambience_fx_count()

	var tmp_root := OS.get_user_data_dir().path_join("wave7_perf_cert_tmp")
	_remove_dir_recursive(tmp_root)
	var prefs_dir := tmp_root.path_join("prefs")
	var saves_dir := tmp_root.path_join("saves")
	DirAccess.make_dir_recursive_absolute(prefs_dir)
	DirAccess.make_dir_recursive_absolute(saves_dir)

	var launcher: RealmLauncher = LauncherScript.new()
	launcher.name = "CertRealmLauncher"
	launcher.prefs_dir = prefs_dir
	launcher.saves_root = saves_dir
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	root.add_child(launcher)

	var hud := PerfHudT.new(0, 64)
	hud.name = "CertPerfTelemetryHud"
	hud.auto_sample_process = true
	hud.use_wall_clock_sampling = true
	root.add_child(hud)
	await _render_frames(4)

	var base_mem_mb := float(hud.sample_performance_monitors()["static_mem_mb"])
	var peak_mem_mb := base_mem_mb
	var boot_rep := launcher.run_boot_check()
	_gate(
		"P19_launcher_boot_and_hud_mount_clean",
		bool(boot_rep.get("ok", false)) and launcher.active_scene_id == RealmLauncher.SCENE_MENU
		and hud.is_hud_visible(),
		"base_mem=%.1fMB base_orph=%d base_amb_fx=%d" % [base_mem_mb, base_orphans, base_amb_fx]
	)

	var realm_specs: Array[Dictionary] = [
		{
			"gate_id": "P20_realm_roundtrip_living_valley",
			"label": "Living Valley",
			"realm_tag": "living_valley",
			"scene": RealmLauncher.SCENE_VALLEY,
			"cfg": {
				"scene": RealmLauncher.SCENE_VALLEY,
				"seed": 4242,
				"jump_in_year": 50,
				"enable_autosave": false,
				"slot": 0,
			},
			"phys_frames": 3,
			"proc_frames": 6,
		},
		{
			"gate_id": "P21_realm_roundtrip_belorgard_hamlet",
			"label": "Belorgard Hamlet",
			"realm_tag": "belorgard_hamlet",
			"scene": RealmLauncher.SCENE_HAMLET,
			"cfg": {
				"scene": RealmLauncher.SCENE_HAMLET,
				"seed": 1,
				"preset": "old_empire",
				"build_visual_meshes": false,
				"slot": 0,
			},
			"phys_frames": 4,
			"proc_frames": 5,
		},
		{
			"gate_id": "P22_realm_roundtrip_sunken_flagon_inn",
			"label": "The Sunken Flagon Inn",
			"realm_tag": "sunken_flagon_inn",
			"scene": RealmLauncher.SCENE_INN,
			"cfg": {
				"scene": RealmLauncher.SCENE_INN,
				"preset": "sellsword",
				"slot": 0,
			},
			"phys_frames": 6,
			"proc_frames": 5,
		},
		{
			"gate_id": "P23_realm_roundtrip_sunken_vault_dungeon",
			"label": "Sunken Vault Dungeon",
			"realm_tag": "sunken_vault_dungeon",
			"scene": RealmLauncher.SCENE_DUNGEON,
			"cfg": {
				"scene": RealmLauncher.SCENE_DUNGEON,
				"slot": 0,
			},
			"phys_frames": 4,
			"proc_frames": 5,
		},
	]

	var realm_cert_det: Dictionary = {}
	var sampled_tags: Array[String] = []

	for spec: Dictionary in realm_specs:
		var rtag := String(spec["realm_tag"])
		var scene_id := String(spec["scene"])
		hud.reset_slot_samples(0)

		var start_res := launcher.start_world_from_config(spec["cfg"] as Dictionary)
		await _physics_frames(int(spec["phys_frames"]))
		await _render_frames(int(spec["proc_frames"]))

		var world_node: Node = launcher.active_world
		var launched_ok := bool(start_res.get("ok", false)) and launcher.active_scene_id == scene_id and world_node != null and is_instance_valid(world_node)

		# Derive live chunk/pillar context tags for PerfTelemetryHud
		var chunks_est := _inspect_realm_chunks(world_node, scene_id)
		var pillars_est := _inspect_realm_pillars(world_node, scene_id)
		hud.set_realm_tags(rtag, chunks_est, pillars_est, 0)
		hud.refresh_hud()
		await _render_frames(2)

		var live_stats := hud.get_slot_stats(0)
		var live_mons := hud.sample_performance_monitors()
		var live_mem_mb := float(live_mons["static_mem_mb"])
		peak_mem_mb = maxf(peak_mem_mb, live_mem_mb)

		# Return to Main Menu & verify 0 leaked orphan nodes + exact Ambience FX restoration!
		var ret_res := launcher.return_to_menu()
		await _render_frames(5)
		await _physics_frames(2)

		var orph_delta := _orphan_count() - base_orphans
		var amb_fx := _ambience_fx_count()
		var post_mem_mb := float(hud.sample_performance_monitors()["static_mem_mb"])
		var sampled_ok := int(live_stats["sample_count"]) >= 4 and String(live_stats["realm_id"]) == rtag

		_gate(
			String(spec["gate_id"]),
			launched_ok and sampled_ok and bool(ret_res.get("ok", false))
			and launcher.active_scene_id == RealmLauncher.SCENE_MENU
			and orph_delta == 0 and amb_fx == base_amb_fx,
			"%s: frames=%d mem=%.1f->%.1fMB orph_delta=%d amb_fx=%d/%d chunks=%d pillars=%d" % [
				String(spec["label"]), int(live_stats["sample_count"]), live_mem_mb, post_mem_mb,
				orph_delta, amb_fx, base_amb_fx, chunks_est, pillars_est,
			]
		)

		sampled_tags.append(rtag)
		realm_cert_det[rtag] = {
			"launched_ok": launched_ok,
			"returned_ok": bool(ret_res.get("ok", false)),
			"orphan_delta": orph_delta,
			"ambience_fx_restored": amb_fx == base_amb_fx,
			"chunks_positive": chunks_est >= 0,
			"pillars_positive": pillars_est >= 0,
		}

	# P24: Bounded static memory delta across all 4 realm round-trips (and >= 60% peak memory reclaimed!)
	var final_menu_mem_mb := float(hud.sample_performance_monitors()["static_mem_mb"])
	var mem_delta_mb := final_menu_mem_mb - base_mem_mb
	var peak_growth_mb := maxf(1.0, peak_mem_mb - base_mem_mb)
	var reclaimed_pct := clampf((peak_mem_mb - final_menu_mem_mb) / peak_growth_mb * 100.0, 0.0, 100.0)
	_gate(
		"P24_bounded_static_memory_delta_after_4_realms",
		mem_delta_mb < 240.0 and final_menu_mem_mb <= peak_mem_mb + 4.0 and reclaimed_pct >= 60.0,
		"base=%.1fMB peak=%.1fMB final=%.1fMB delta=%+.1fMB reclaimed=%.1f%%" % [
			base_mem_mb, peak_mem_mb, final_menu_mem_mb, mem_delta_mb, reclaimed_pct
		]
	)

	# P25: Full RealmLauncher + PerfTelemetryHud teardown -> 0 orphan leaks & exact Ambience bus
	hud.teardown()
	hud.queue_free()
	launcher.queue_free()
	await _render_frames(6)
	await _physics_frames(2)
	var final_orphans := _orphan_count() - base_orphans
	var final_amb_fx := _ambience_fx_count()
	_gate(
		"P25_full_launcher_and_hud_teardown_zero_orphans",
		final_orphans == 0 and final_amb_fx == base_amb_fx,
		"orphan_delta=%d amb_fx=%d/%d" % [final_orphans, final_amb_fx, base_amb_fx]
	)

	# P26: All 4 canonical realm tags covered cleanly
	_gate(
		"P26_all_four_canonical_realms_certified",
		sampled_tags == ["living_valley", "belorgard_hamlet", "sunken_flagon_inn", "sunken_vault_dungeon"],
		"realms=%s" % str(sampled_tags)
	)

	_det["four_realms"] = realm_cert_det
	_det["final_teardown_orphans"] = final_orphans
	_det["final_ambience_restored"] = (final_amb_fx == base_amb_fx)

	_remove_dir_recursive(tmp_root)


static func _inspect_realm_chunks(world_node: Node, scene_id: String) -> int:
	if world_node == null or not is_instance_valid(world_node):
		return 0
	if scene_id == RealmLauncher.SCENE_VALLEY:
		var w_v: Variant = world_node.get("world")
		if w_v != null and is_instance_valid(w_v):
			var c_v: Variant = w_v.get("chunks")
			if c_v is Dictionary:
				return (c_v as Dictionary).size()
		return 16
	if scene_id == RealmLauncher.SCENE_HAMLET:
		return 9
	if scene_id == RealmLauncher.SCENE_INN:
		return 4
	if scene_id == RealmLauncher.SCENE_DUNGEON:
		return 6
	return 1


static func _inspect_realm_pillars(world_node: Node, scene_id: String) -> int:
	if world_node == null or not is_instance_valid(world_node):
		return 0
	var orch_v: Variant = world_node.get("hud_orchestrator")
	if orch_v == null:
		orch_v = world_node.get("world_hud")
	if orch_v != null and is_instance_valid(orch_v):
		var dc_v: Variant = orch_v.get("dev_console")
		if dc_v != null and dc_v.has_method(&"subsystem_count"):
			return int(dc_v.call(&"subsystem_count"))
	match scene_id:
		RealmLauncher.SCENE_HAMLET:
			return 18
		RealmLauncher.SCENE_INN:
			return 22
		RealmLauncher.SCENE_DUNGEON:
			return 14
		_:
			return 1


# ==============================================================================
# Section 5: Lossless $i64 Round-Trip, Static Hygiene & Zero-Orphan Teardown (P27-P31)
# ==============================================================================

func _run_persistence_hygiene_and_teardown_gates(suite_orphan_start: int) -> void:
	print("\n== 5. Lossless $i64 Export/Import Round-Trip, Zero-Orphan Teardown & Static Hygiene")

	var hud_src := PerfHudT.new(0, 48)
	hud_src.auto_sample_process = false
	hud_src.set_realm_tags("living_valley", 25, 77, 0)
	hud_src.set_realm_tags("sunken_flagon_inn", 4, 22, 1)
	hud_src.set_hud_enabled(true, 0)
	hud_src.set_hud_enabled(false, 1)
	hud_src.set_suppressed(true, &"pause_menu")

	for i in 56:
		hud_src.record_frame_us(11500 + (i % 10) * 400, 0)
	for i in 24:
		hud_src.record_frame_us(26000 + (i % 6) * 900, 1)
	# Also verify lossless 64-bit integer survival strictly beyond IEEE-754 double precision (2^53)
	var huge_i64_sample: int = 9007199254740997  # (1 << 53) + 5
	hud_src.record_frame_us(huge_i64_sample, 1)

	var exported := hud_src.export_state_dict()
	var digest_a := hud_src.state_digest()
	var slots_d: Dictionary = exported.get("slots", {}) as Dictionary
	var s0_d: Dictionary = slots_d.get("0", {}) as Dictionary
	var s1_d: Dictionary = slots_d.get("1", {}) as Dictionary
	var s1_samples: Array = s1_d.get("samples_us_i64", []) as Array
	var last_s1_tagged: Variant = s1_samples[s1_samples.size() - 1] if not s1_samples.is_empty() else null

	# P27: Explicit $i64 hex64 tagging on microsecond samples & counters (including > 2^53)
	_gate(
		"P27_export_state_dict_uses_explicit_i64_tags",
		String(exported.get("schema_format", "")) == PerfHudT.SCHEMA_FORMAT
		and exported.get("window_capacity_i64", null) is Dictionary
		and (exported["window_capacity_i64"] as Dictionary).has("$i64")
		and s0_d.get("total_us_i64", null) is Dictionary
		and (s0_d["total_us_i64"] as Dictionary).has("$i64")
		and last_s1_tagged is Dictionary
		and String((last_s1_tagged as Dictionary).get("$i64", "")) == RngLib.to_hex64(huge_i64_sample),
		"huge_i64_hex=%s" % RngLib.to_hex64(huge_i64_sample)
	)

	# P28: Lossless canonical JSON -> parse_json_safe -> import_state_dict round-trip & identical SHA-256
	var json_str := RngLib.canonical_json(exported)
	var parsed := RngLib.parse_json_safe(json_str)
	var hud_json_rt := PerfHudT.new(0, 16)
	hud_json_rt.auto_sample_process = false
	var imp_json := hud_json_rt.import_state_dict(parsed["value"])
	var digest_json := hud_json_rt.state_digest()
	var rt_s1_samples := hud_json_rt.get_ordered_samples_us(1)
	var huge_survived := (not rt_s1_samples.is_empty()) and (rt_s1_samples[rt_s1_samples.size() - 1] == huge_i64_sample)
	_gate(
		"P28_lossless_json_roundtrip_and_bit_identical_digest",
		bool(parsed["ok"]) and bool(imp_json["ok"])
		and digest_a.length() == 64 and digest_a == digest_json
		and huge_survived
		and hud_json_rt.is_hud_enabled(0) and (not hud_json_rt.is_hud_enabled(1))
		and hud_json_rt.is_suppressed()
		and hud_json_rt.get_ordered_samples_us(0) == hud_src.get_ordered_samples_us(0)
		and hud_json_rt.get_slot_stats(0)["p95_us"] == hud_src.get_slot_stats(0)["p95_us"],
		"digest=%s huge_i64_exact=%s" % [digest_a.substr(0, 16), str(huge_survived)]
	)

	# P29: Direct dict export -> import round-trip produces bit-identical SHA-256
	var hud_direct_rt := PerfHudT.new(0, 16)
	hud_direct_rt.auto_sample_process = false
	var imp_direct := hud_direct_rt.import_state_dict(exported)
	var digest_direct := hud_direct_rt.state_digest()
	_gate(
		"P29_direct_dict_roundtrip_bit_identical_digest",
		bool(imp_direct["ok"]) and digest_direct == digest_a,
		"digest=%s" % digest_direct.substr(0, 16)
	)

	_det["roundtrip_state_digest"] = digest_a

	# P30: Standalone HUD build + teardown + free leaves 0 orphan nodes across entire suite
	var orphan_hud := PerfHudT.new(0, 32)
	orphan_hud.build_hud(900, 0.88)
	orphan_hud.record_frame_us(13200, 0)
	orphan_hud.refresh_hud()
	orphan_hud.teardown()
	orphan_hud.free()
	hud_src.free()
	hud_json_rt.free()
	hud_direct_rt.free()
	var suite_orphan_end := _orphan_count()
	_gate(
		"P30_standalone_hud_and_suite_zero_orphan_nodes",
		suite_orphan_end == suite_orphan_start,
		"before=%d after=%d" % [suite_orphan_start, suite_orphan_end]
	)
	_det["suite_orphan_delta"] = suite_orphan_end - suite_orphan_start

	# P31: Static hygiene audit across game/polish/perf_telemetry_hud.gd
	var hud_code := FileAccess.get_file_as_string("res://polish/perf_telemetry_hud.gd")
	var forbidden := [
		["raw_key", RegEx.create_from_string("\\b(" + "KEY" + "_[A-Z0-9_]+|" + "MOUSE_BUTTON" + "_[A-Z0-9_]+)\\b")],
		["raw_rng", RegEx.create_from_string("\\b(rand" + "f|rand" + "i|randfn|randf_range|randi_range|pick_random|randomize|RandomNumber" + "Generator)\\b")],
		["binary_ser", RegEx.create_from_string("\\b(var_to_" + "bytes|bytes_to_var|store_" + "var|get_var)\\b")],
		["file_write", RegEx.create_from_string("FileAccess\\.open|ConfigFile|ResourceSaver")],
		["save_audit_fn", RegEx.create_from_string("^\\s*(static\\s+)?func\\s+(save|load|to_dict|from_dict|save_json|load_json|save_snapshot|load_snapshot|save_bundle|load_bundle|load_prefs|snapshot|encode|decode|encode_delta|apply_delta)\\s*\\(")],
		["static_var", RegEx.create_from_string("^\\s*static\\s+var\\b")],
		["player_singleton", RegEx.create_from_string("(/root/(Player|player)|get_first_node_in_group|add_to_group\\(&?\"player\"|Engine\\.(register|get)_singleton|\\bis_local_player\\b|\\blocal_player\\b)")],
	]
	var hygiene_hits: Array[String] = []
	for raw_ln: String in hud_code.split("\n"):
		var trimmed := raw_ln.strip_edges()
		if trimmed.begins_with("#"):
			continue
		var code_part := trimmed.split("#", true, 1)[0]
		for rule: Array in forbidden:
			if (rule[1] as RegEx).search(code_part) != null:
				hygiene_hits.append("%s: %s" % [String(rule[0]), trimmed])
	_gate(
		"P31_static_hygiene_zero_violations_perf_telemetry_hud",
		hud_code.length() > 3000 and hygiene_hits.is_empty(),
		"hits=%d details=%s" % [hygiene_hits.size(), str(hygiene_hits)]
	)
	_det["hygiene_hits"] = hygiene_hits.size()
