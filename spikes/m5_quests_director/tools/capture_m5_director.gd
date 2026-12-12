extends SceneTree
## Windowed M5 Track 5 UI Capture (1600 x 900).
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path spikes/m5_quests_director --fixed-fps 30 --script res://tools/capture_m5_director.gd
## Output:
##   spikes/m5_quests_director/results/m5_director_and_resolutions.png (1600x900 RGB8)

const _DataRoot = preload("res://core/data_root.gd")
const _Catalog = preload("res://quests/m5_quest_catalog.gd")
const _Director = preload("res://quests/density_director.gd")

const CAP_W := 1600
const CAP_H := 900


class _PacingChart extends Control:
	var paced_series: Array = []
	var bypass_series: Array = []
	var valley_cap: int = 6
	var paced_peak: int = 0
	var paced_cap_viols: int = 0
	var crisis_day: int = 61
	var bypass_peak: int = 20
	var bypass_cap_viols: int = 0

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color("#111722"), true)
		draw_rect(rect, Color("#2f3e54"), false, 1.0)

		var pad_l := 44.0
		var pad_r := 16.0
		var pad_t := 24.0
		var pad_b := 28.0
		var pw := maxf(40.0, size.x - pad_l - pad_r)
		var ph := maxf(40.0, size.y - pad_t - pad_b)

		var max_y_raw := maxi(valley_cap + 6, bypass_peak + 2)
		var y_step := 4 if max_y_raw <= 24 else (5 if max_y_raw <= 35 else 10)
		var y_max := float(((max_y_raw + y_step - 1) / y_step) * y_step)
		var total_days := maxi(2, paced_series.size())

		var x_for_day := func(d: int) -> float:
			return pad_l + (float(d - 1) / float(total_days - 1)) * pw
		var y_for_val := func(v: float) -> float:
			return pad_t + ph - clampf(v / y_max, 0.0, 1.0) * ph

		# Shaded Calm (D1..60) vs Crisis Surge (D61..120) bands
		var x_crisis: float = x_for_day.call(crisis_day)
		draw_rect(Rect2(pad_l, pad_t, x_crisis - pad_l, ph), Color(0.11, 0.22, 0.30, 0.25), true)
		draw_rect(Rect2(x_crisis, pad_t, pad_l + pw - x_crisis, ph), Color(0.42, 0.14, 0.16, 0.24), true)
		draw_line(Vector2(x_crisis, pad_t), Vector2(x_crisis, pad_t + ph), Color("#d96b52"), 1.5)

		# Horizontal gridlines & Y ticks
		var font := ThemeDB.fallback_font
		var yv := 0
		while yv <= int(y_max):
			var yy: float = y_for_val.call(float(yv))
			draw_line(Vector2(pad_l, yy), Vector2(pad_l + pw, yy), Color("#233044"), 1.0)
			draw_string(font, Vector2(6.0, yy + 4.0), "%2d" % yv, HORIZONTAL_ALIGNMENT_LEFT, 32.0, 11, Color("#8ea2bd"))
			yv += y_step

		# Vertical X gridlines & day labels
		for xd: int in [1, 20, 40, 60, 80, 100, 120]:
			if xd <= total_days:
				var xx: float = x_for_day.call(xd)
				draw_line(Vector2(xx, pad_t), Vector2(xx, pad_t + ph), Color("#1e293b"), 1.0)
				draw_string(font, Vector2(xx - 14.0, pad_t + ph + 16.0), "D%d" % xd, HORIZONTAL_ALIGNMENT_LEFT, 36.0, 11, Color("#8ea2bd"))

		# Phase zone labels at top of chart
		draw_string(font, Vector2(pad_l + 8.0, pad_t + 14.0), "CALM PHASE (Days 1-60, low world stress)", HORIZONTAL_ALIGNMENT_LEFT, 320.0, 11, Color("#8ec7e6"))
		draw_string(font, Vector2(x_crisis + 8.0, pad_t + 14.0), "CRISIS SURGE (Days 61-120: Famine + War + Lair Overflow)", HORIZONTAL_ALIGNMENT_LEFT, 420.0, 11, Color("#f4a393"))

		# Hard Valley Concurrent Cap dashed line (Y = valley_cap)
		var y_cap: float = y_for_val.call(float(valley_cap))
		var dash_x := pad_l
		while dash_x < pad_l + pw:
			var seg_end := minf(dash_x + 8.0, pad_l + pw)
			draw_line(Vector2(dash_x, y_cap), Vector2(seg_end, y_cap), Color("#f5b841"), 2.0)
			dash_x += 13.0

		# Uncapped Bypass Negative Control polyline + above-cap violation shading
		if bypass_series.size() >= 2:
			var b_pts := PackedVector2Array()
			for i in bypass_series.size():
				var row: Dictionary = bypass_series[i]
				var bx: float = x_for_day.call(int(row["sim_day"]))
				var bv := float(row["active_count"])
				var by: float = y_for_val.call(bv)
				b_pts.append(Vector2(bx, by))
				if bv > float(valley_cap):
					draw_line(Vector2(bx, y_cap), Vector2(bx, by), Color(0.92, 0.28, 0.28, 0.22), maxf(2.0, pw / float(total_days)))
			draw_polyline(b_pts, Color("#ef5350"), 2.0, true)

		# Director-Paced Active Count polyline + subtle area fill
		if paced_series.size() >= 2:
			var p_pts := PackedVector2Array()
			for i in paced_series.size():
				var row: Dictionary = paced_series[i]
				var px: float = x_for_day.call(int(row["sim_day"]))
				var pv := float(row["active_count"])
				var py: float = y_for_val.call(pv)
				p_pts.append(Vector2(px, py))
				draw_line(Vector2(px, y_for_val.call(0.0)), Vector2(px, py), Color(0.20, 0.83, 0.60, 0.16), maxf(2.0, pw / float(total_days)))
			draw_polyline(p_pts, Color("#34d399"), 2.6, true)

		# Hard Cap label pill drawn cleanly on top of curves with dark backdrop
		var cap_lbl_rect := Rect2(pad_l + 8.0, y_cap - 22.0, 146.0, 17.0)
		draw_rect(cap_lbl_rect, Color(0.07, 0.10, 0.16, 0.92), true)
		draw_rect(cap_lbl_rect, Color("#b88a28"), false, 1.0)
		draw_string(font, Vector2(cap_lbl_rect.position.x + 6.0, cap_lbl_rect.position.y + 12.0), "HARD VALLEY CAP = %d" % valley_cap, HORIZONTAL_ALIGNMENT_LEFT, 138.0, 10, Color("#fbd376"))

		# Callout annotation box in upper-left calm region
		var callout_rect := Rect2(pad_l + 8.0, pad_t + 22.0, 405.0, 24.0)
		draw_rect(callout_rect, Color(0.07, 0.10, 0.16, 0.90), true)
		draw_rect(callout_rect, Color("#3b4d68"), false, 1.0)
		draw_string(font, Vector2(callout_rect.position.x + 8.0, callout_rect.position.y + 16.0),
			"Paced Peak: %d/%d (%d viol.)   |   Bypass Peak: %d (%d cap viol.)" % [paced_peak, valley_cap, paced_cap_viols, bypass_peak, bypass_cap_viols],
			HORIZONTAL_ALIGNMENT_LEFT, 392.0, 11, Color("#e6eef8"))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))

	var catalog := _Catalog.new()
	catalog.load_all()
	var cat_val := catalog.validate_catalog()

	# 1. Run live 120-day Director pacing simulation + tone comparisons + bypass negative control
	var dir_norm := _Director.new(catalog, 101)
	dir_norm.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "kind_cooldown_days": 3, "dark_events": 1.0, "gore_tier": "low"})
	dir_norm.join_player(0, 1001, "Aldric")
	dir_norm.join_player(1, 1004, "Maren")
	var rep_norm := dir_norm.simulate_valley_days(120, 61)

	var dir_zero := _Director.new(catalog, 101)
	dir_zero.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "kind_cooldown_days": 3, "dark_events": 0.0})
	dir_zero.join_player(0, 1001, "Aldric")
	var rep_zero := dir_zero.simulate_valley_days(120, 61)

	var dir_high := _Director.new(catalog, 101)
	dir_high.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "kind_cooldown_days": 3, "dark_events": 2.0})
	dir_high.join_player(0, 1001, "Aldric")
	var rep_high := dir_high.simulate_valley_days(120, 61)

	var dir_bypass := _Director.new(catalog, 101)
	dir_bypass.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "kind_cooldown_days": 3, "dark_events": 1.0, "director_bypass": true})
	dir_bypass.join_player(0, 1001, "Aldric")
	dir_bypass.join_player(1, 1004, "Maren")
	var rep_bypass := dir_bypass.simulate_valley_days(120, 61)

	# Live gore invariance proof (SIM_CONTRACT §14.4)
	var dir_goff := _Director.new(catalog, 101)
	dir_goff.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "dark_events": 1.5, "gore_tier": "off"})
	dir_goff.join_player(0, 1001, "Aldric")
	dir_goff.simulate_valley_days(60, 31)
	var dir_gfull := _Director.new(catalog, 101)
	dir_gfull.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "dark_events": 1.5, "gore_tier": "full"})
	dir_gfull.join_player(0, 1001, "Aldric")
	dir_gfull.simulate_valley_days(60, 31)
	var gore_invariant := dir_goff.sim_pacing_hash() == dir_gfull.sim_pacing_hash()

	# Live 2-player isolation & shared-world MOOT proof (MULTIPLAYER_READY.md)
	var mp_dir := _Director.new(catalog, 202)
	mp_dir.join_player(0, 1001, "Aldric")
	mp_dir.join_player(1, 1004, "Maren")
	var mp_qa := String((mp_dir.try_spawn_situation("shortage", 1001, "hidden_culprit")["quest"] as Dictionary)["quest_id"])
	var mp_qc := String((mp_dir.try_spawn_situation("threat", 1002, "sympathetic_target")["quest"] as Dictionary)["quest_id"])
	var mp_s1_pre := mp_dir.slot_hash(1)
	mp_dir.accept_quest(0, mp_qa)
	mp_dir.advance_quest_beat(0, mp_qa)
	mp_dir.resolve_quest_branch(0, mp_qa, "deliver_relief")
	var mp_isolated := mp_dir.slot_hash(1) == mp_s1_pre
	mp_dir.accept_quest(0, mp_qc)
	mp_dir.accept_quest(1, mp_qc)
	mp_dir.resolve_quest_branch(0, mp_qc, "slay_captain")
	var mp_shared_status := String(((mp_dir.get_slot_state(1)["accepted_quests"] as Dictionary)[mp_qc] as Dictionary).get("status", ""))

	# 2. Run live 3+1 generated Quest Multi-Resolution Playthroughs
	var pdir := _Director.new(catalog, 42)
	pdir.configure({"dark_events": 1.5, "twist_rate": 1.0, "complication_rate": 1.0})
	pdir.join_player(0, 1001, "Aldric of Draidor")

	var q1_id := String((pdir.try_spawn_situation("succession", 1001, "the_last_heir", "third_party_opposes")["quest"] as Dictionary)["quest_id"])
	pdir.accept_quest(0, q1_id)
	pdir.advance_quest_beat(0, q1_id)
	pdir.advance_quest_beat(0, q1_id)
	pdir.resolve_quest_branch(0, q1_id, "broker_accord")
	var q1 := pdir.beat_engine.get_quest(q1_id)

	var q2_id := String((pdir.try_spawn_situation("siege", 1002, "siege_supply", "inside_man")["quest"] as Dictionary)["quest_id"])
	pdir.accept_quest(0, q2_id)
	pdir.advance_quest_beat(0, q2_id)
	pdir.advance_quest_beat(0, q2_id)
	pdir.resolve_quest_branch(0, q2_id, "lead_dawn_sally")
	var q2 := pdir.beat_engine.get_quest(q2_id)

	var q3_id := String((pdir.try_spawn_situation("plot_forming", 1003, "the_quiet_cult", "the_informant")["quest"] as Dictionary)["quest_id"])
	pdir.accept_quest(0, q3_id)
	pdir.advance_quest_beat(0, q3_id)
	pdir.advance_quest_beat(0, q3_id)
	pdir.resolve_quest_branch(0, q3_id, "join_plot_dark")
	var q3 := pdir.beat_engine.get_quest(q3_id)

	var q4_id := String((pdir.try_spawn_situation("lost_item", 1004, "relic_chain", "cursed_item")["quest"] as Dictionary)["quest_id"])
	pdir.accept_quest(0, q4_id)
	pdir.advance_quest_beat(0, q4_id)
	pdir.resolve_quest_moot(q4_id, "the Uliias watch", "The watch seized the stolen heirloom behind the tavern before you arrived.")
	var q4 := pdir.beat_engine.get_quest(q4_id)

	var surface_leaks := 0
	for qx: Dictionary in [q1, q2, q3, q4]:
		var sv := _Catalog.validate_quest_surface(qx)
		surface_leaks += (sv["token_leaks"] as Array).size() + (sv["doc_leaks"] as Array).size() + (sv["missing"] as Array).size()

	# 3. Render native 1600x900 SubViewport
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.transparent_bg = false
	root.add_child(svp)

	var canvas := Control.new()
	canvas.position = Vector2.ZERO
	canvas.size = Vector2(CAP_W, CAP_H)
	canvas.clip_contents = true
	svp.add_child(canvas)

	var bg := ColorRect.new()
	bg.color = Color("#0c111a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", 14)
	margin.add_theme_constant_override(&"margin_right", 14)
	margin.add_theme_constant_override(&"margin_top", 10)
	margin.add_theme_constant_override(&"margin_bottom", 10)
	canvas.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override(&"separation", 9)
	margin.add_child(root_vb)

	# TOP HEADER BAR
	var hdr_panel := _panel(Color("#151e2d"), Color("#3e5474"), 8)
	root_vb.add_child(hdr_panel)
	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override(&"separation", 8)
	hdr_panel.add_child(hdr_hb)
	hdr_hb.add_child(_lbl("REALM M5 — ALL 12 SITUATION KINDS, 40 BEAT TEMPLATES & SITUATION DENSITY DIRECTOR", 16, Color("#f6e4bc")))
	var sp_hdr := Control.new()
	sp_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hb.add_child(sp_hdr)
	var core_n := int(cat_val["core_12_count"])
	var ext_n := int(cat_val["total_situation_kinds"]) - core_n
	hdr_hb.add_child(_badge("%d/12 CORE KINDS (+%d EXT)" % [core_n, ext_n], Color("#1f5a44"), Color("#e8fff5")))
	hdr_hb.add_child(_badge("%d STORY + %d DARK = %d TPLS" % [
		int(cat_val["story_template_count"]),
		int(cat_val["dark_template_count"]),
		int(cat_val["total_template_count"]),
	], Color("#3b2f63"), Color("#efe9ff")))
	hdr_hb.add_child(_badge("%d LEAKS / %s" % [surface_leaks, "MP ISOLATED" if mp_isolated else "MP DRIFT"], Color("#1e4668"), Color("#e3f3ff")))
	hdr_hb.add_child(_lbl("H=%s" % String(rep_norm["state_hash"]).substr(0, 12), 11, Color("#9bb0cc")))

	# MAIN 2-COLUMN SPLIT
	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override(&"separation", 12)
	root_vb.add_child(split)

	# LEFT COLUMN: 12-Kind Matrix + Director Invariants
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 0.47
	left_col.add_theme_constant_override(&"separation", 9)
	split.add_child(left_col)

	left_col.add_child(_build_12_kind_matrix(catalog, cat_val, rep_norm))
	left_col.add_child(_build_telemetry_panel(rep_norm, rep_zero, rep_high, rep_bypass, gore_invariant, mp_isolated, mp_shared_status))

	# RIGHT COLUMN: 120-Day Pacing Chart + 3 Multi-Resolution Playthrough Cards + Organic MOOT Bar
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.0
	right_col.add_theme_constant_override(&"separation", 9)
	split.add_child(right_col)

	right_col.add_child(_build_chart_panel(rep_norm, rep_bypass))
	right_col.add_child(_build_resolutions_panel(q1, q2, q3, q4))

	var img := await _grab_frame(svp)
	var out_path := "res://results/m5_director_and_resolutions.png"
	img.save_png(out_path)
	print("SAVED ", ProjectSettings.globalize_path(out_path))

	svp.queue_free()
	await process_frame
	await process_frame
	print("M5 DIRECTOR UI CAPTURE: DONE")
	quit(0)


func _build_12_kind_matrix(catalog: _Catalog, cat_val: Dictionary, rep_norm: Dictionary) -> PanelContainer:
	var panel := _panel(Color("#131b28"), Color("#334763"), 9)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 4)
	panel.add_child(vb)

	var title_hb := HBoxContainer.new()
	vb.add_child(title_hb)
	title_hb.add_child(_lbl("ALL 12 CORE SITUATION KINDS — MATRIX & 120-DAY DISTRIBUTION", 13, Color("#f2cf84")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_lbl("n=%d spawns" % int(rep_norm["total_spawned"]), 11, Color("#9bb0cc")))

	# Table column headers
	var th := HBoxContainer.new()
	th.add_theme_constant_override(&"separation", 6)
	vb.add_child(th)
	th.add_child(_fixed_lbl("SITUATION KIND", 132, 10, Color("#7e94b3")))
	th.add_child(_fixed_lbl("LADDER", 66, 10, Color("#7e94b3")))
	th.add_child(_fixed_lbl("TPLS", 56, 10, Color("#7e94b3")))
	th.add_child(_fixed_lbl("120-DAY VALLEY SHARE", 142, 10, Color("#7e94b3")))
	th.add_child(_fixed_lbl("STATE", 52, 10, Color("#7e94b3")))

	var kinds_map: Dictionary = cat_val.get("kinds", {})
	var k_counts: Dictionary = rep_norm.get("kind_counts", {})
	var max_kc := 1
	for k: String in _Catalog.CORE_12_SITUATION_KINDS:
		max_kc = maxi(max_kc, int(k_counts.get(k, 0)))

	for idx in _Catalog.CORE_12_SITUATION_KINDS.size():
		var sk: String = _Catalog.CORE_12_SITUATION_KINDS[idx]
		var info: Dictionary = kinds_map.get(sk, {})
		var ladder := String(info.get("ladder", "standard"))
		var st_c := int(info.get("story_templates", 0))
		var dk_c := int(info.get("dark_templates", 0))
		var sp_c := int(k_counts.get(sk, 0))

		var row_bg := Color("#192232") if idx % 2 == 0 else Color("#151d2b")
		var row_p := _panel(row_bg, Color("#243248"), 4)
		vb.add_child(row_p)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override(&"separation", 6)
		row_p.add_child(hb)

		var nice_name := sk.replace("_", " ").capitalize()
		var is_m5_new := idx >= 5 and sk != "caravan_missing"
		hb.add_child(_fixed_lbl("%02d. %s" % [idx + 1, nice_name], 132, 11, Color("#ffe9b8") if is_m5_new else Color("#dbe7f5")))

		var lad_col := Color("#2a4f6e") if ladder == "standard" else (Color("#693927") if ladder == "recurring" else Color("#4a3668"))
		var lad_short := "STD" if ladder == "standard" else ("REC" if ladder == "recurring" else "SLOW")
		var lad_box := _badge(lad_short, lad_col, Color("#eef6ff"))
		lad_box.custom_minimum_size = Vector2(62, 0)
		hb.add_child(lad_box)

		hb.add_child(_fixed_lbl("%2dS/%dD" % [st_c, dk_c], 56, 11, Color("#c3d3e8")))

		# Spawn distribution bar
		var bar_hb := HBoxContainer.new()
		bar_hb.custom_minimum_size = Vector2(142, 16)
		bar_hb.add_theme_constant_override(&"separation", 6)
		hb.add_child(bar_hb)

		var track := ColorRect.new()
		track.color = Color("#0f1520")
		track.custom_minimum_size = Vector2(104, 12)
		track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar_hb.add_child(track)

		var fill := ColorRect.new()
		fill.color = Color("#f5b841") if is_m5_new else Color("#34d399")
		fill.position = Vector2(1, 1)
		fill.size = Vector2(maxf(4.0, 102.0 * (float(sp_c) / float(max_kc))), 10.0)
		track.add_child(fill)

		bar_hb.add_child(_fixed_lbl("%2d" % sp_c, 28, 11, Color("#e2edf8")))

		hb.add_child(_badge("READY", Color("#1e5b42"), Color("#e8fff4")))

	# Extended contract kinds footer (computed dynamically from catalog) + color legend
	var ext_sep := HBoxContainer.new()
	ext_sep.add_theme_constant_override(&"separation", 6)
	vb.add_child(ext_sep)
	ext_sep.add_child(_lbl("EXTENDED CONTRACT KINDS (situation_kinds.json #13-#%d):" % int(cat_val["total_situation_kinds"]), 10, Color("#7e94b3")))

	var ext_notes := {
		"fire": {"label": "Fire (Contract)", "note": "Hostage-ladder blaze"},
		"opportunity": {"label": "Opportunity (Ext)", "note": "Contests & treasure lures"},
	}
	for ei in _Catalog.EXTENDED_SITUATION_KINDS.size():
		var ek: String = _Catalog.EXTENDED_SITUATION_KINDS[ei]
		var eladder := catalog.get_clock_ladder_id(ek)
		var elad_short := "HST" if eladder == "hostage" else ("STD" if eladder == "standard" else ("REC" if eladder == "recurring" else "SLOW"))
		var elad_col := Color("#7c2d12") if eladder == "hostage" else (Color("#2a4f6e") if eladder == "standard" else Color("#4a3668"))
		var est_c := catalog.templates_for_situation(ek, "", false).size()
		var edk_c := catalog.templates_for_situation(ek, "", true).size() - est_c
		var meta: Dictionary = ext_notes.get(ek, {"label": ek.capitalize(), "note": "Extended kind"})
		var er := _panel(Color("#141b27"), Color("#29384f"), 4)
		vb.add_child(er)
		var ehb := HBoxContainer.new()
		ehb.add_theme_constant_override(&"separation", 6)
		er.add_child(ehb)
		ehb.add_child(_fixed_lbl("%02d. %s" % [13 + ei, String(meta["label"])], 132, 10, Color("#b9cce3")))
		var elad := _badge(elad_short, elad_col, Color("#eef6ff"))
		elad.custom_minimum_size = Vector2(62, 0)
		ehb.add_child(elad)
		ehb.add_child(_fixed_lbl("%dS/%dD" % [est_c, edk_c], 56, 10, Color("#a5b8d0")))
		ehb.add_child(_fixed_lbl(String(meta["note"]), 142, 10, Color("#8ea2bd")))
		ehb.add_child(_badge("LIVE", Color("#1d4f6e"), Color("#e3f3ff")))

	var leg_sp := Control.new()
	leg_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(leg_sp)
	vb.add_child(_lbl("Gold = 6 New M5 Core Kinds  |  Green = 6 M4 Core Kinds  |  %d Beat Templates (%d beats)" % [
		int(cat_val["total_template_count"]),
		int(cat_val["total_beats"]),
	], 10, Color("#8ea2bd")))

	return panel


func _build_telemetry_panel(rep_norm: Dictionary, rep_zero: Dictionary, rep_high: Dictionary, rep_bypass: Dictionary, gore_invariant: bool, mp_isolated: bool, mp_shared_status: String) -> PanelContainer:
	var panel := _panel(Color("#131b28"), Color("#334763"), 9)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	panel.add_child(vb)

	vb.add_child(_lbl("DIRECTOR INVARIANTS, DARK TONE KNOB & 2-PLAYER ISOLATION", 12, Color("#f2cf84")))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 6)
	vb.add_child(grid)

	grid.add_child(_stat_tile("HARD CONCURRENT CAP", "%d / %d  (%d viol.)" % [int(rep_norm["max_concurrent"]), int(rep_norm["valley_cap"]), int(rep_norm["cap_violations"])], "Per-settlement max: %d / %d  |  Cooldown viol: %d" % [int(rep_norm["max_per_settlement"]), int(rep_norm["settlement_cap"]), int(rep_norm["cooldown_violations"])], Color("#34d399")))
	grid.add_child(_stat_tile("VARIETY ENTROPY", "%.2f bits  (%.1f%%)" % [float(rep_norm["entropy_bits"]), float(rep_norm["normalized_entropy"]) * 100.0], "%d/12 core kinds active  |  Max share: %.1f%%" % [int(rep_norm["distinct_core_kinds"]), float(rep_norm["max_kind_share"]) * 100.0], Color("#38bdf8")))
	grid.add_child(_stat_tile("CALM -> CRISIS RESPONSE", "%.2f -> %.2f avg" % [float(rep_norm["calm_avg_active"]), float(rep_norm["crisis_avg_active"])], "Bypass negative control peaked at %d (%d viol.)" % [int(rep_bypass["max_concurrent"]), int(rep_bypass["cap_violations"])], Color("#f5b841")))
	grid.add_child(_stat_tile("DARK TONE KNOB SCALING", "0.0->%d  |  1.0->%d  |  2.0->%d" % [int(rep_zero["dark_spawned"]), int(rep_norm["dark_spawned"]), int(rep_high["dark_spawned"])], "SIM_CONTRACT §14.4 gore off==full %s" % ("hash exact" if gore_invariant else "MISMATCH"), Color("#c084fc")))

	var mp_bar := _panel(Color("#16232e"), Color("#2c506b"), 5)
	vb.add_child(mp_bar)
	mp_bar.add_child(_lbl("MULTIPLAYER_READY: Slot 0 <-> Slot 1 %s  |  Shared Sub -> %s  |  SplitMix64 (0x0A01..0x0A08)" % [
		"Bit-Isolated" if mp_isolated else "DRIFT",
		mp_shared_status.to_upper(),
	], 10, Color("#bae6fd")))

	return panel


func _build_chart_panel(rep_norm: Dictionary, rep_bypass: Dictionary) -> PanelContainer:
	var panel := _panel(Color("#131b28"), Color("#334763"), 9)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 0.80
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	panel.add_child(vb)

	var vcap := int(rep_norm["valley_cap"])
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 8)
	vb.add_child(top)
	top.add_child(_lbl("120-DAY SITUATION DENSITY DIRECTOR PACING (5-SETTLEMENT VALLEY)", 13, Color("#f2cf84")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_badge("— PACED ACTIVE (<=%d)" % vcap, Color("#164a39"), Color("#5ef0b8")))
	top.add_child(_badge("— BYPASS CONTROL", Color("#591c22"), Color("#ff8d8a")))
	top.add_child(_badge("-- HARD CAP (%d)" % vcap, Color("#574014"), Color("#ffd36e")))

	var chart := _PacingChart.new()
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart.custom_minimum_size = Vector2(0, 238)
	chart.paced_series = rep_norm["daily_series"]
	chart.bypass_series = rep_bypass["daily_series"]
	chart.valley_cap = vcap
	chart.paced_peak = int(rep_norm["max_concurrent"])
	chart.paced_cap_viols = int(rep_norm["cap_violations"])
	chart.crisis_day = int(rep_norm["crisis_start_day"])
	chart.bypass_peak = int(rep_bypass["max_concurrent"])
	chart.bypass_cap_viols = int(rep_bypass["cap_violations"])
	vb.add_child(chart)

	return panel


func _build_resolutions_panel(q1: Dictionary, q2: Dictionary, q3: Dictionary, q4: Dictionary) -> PanelContainer:
	var panel := _panel(Color("#131b28"), Color("#334763"), 9)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.08
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 7)
	panel.add_child(vb)

	var uniq_hashes: Dictionary = {}
	for qx: Dictionary in [q1, q2, q3]:
		uniq_hashes[String(qx.get("branch_hash", ""))] = true

	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 8)
	vb.add_child(top)
	top.add_child(_lbl("OWNER PLAYTHROUGH PROOF — 3 GENERATED M5 QUESTS WITH DIFFERENT RESOLUTIONS", 13, Color("#f2cf84")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_badge("%d DISTINCT BRANCH HASHES" % uniq_hashes.size(), Color("#254569"), Color("#e2f1ff")))

	var cards_hb := HBoxContainer.new()
	cards_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_hb.add_theme_constant_override(&"separation", 9)
	vb.add_child(cards_hb)

	cards_hb.add_child(_build_resolution_card(q1, "DIPLOMATIC / MEDIATED", Color("#17342e"), Color("#34d399"), Color("#195944")))
	cards_hb.add_child(_build_resolution_card(q2, "VIOLENT / COMBAT", Color("#331d1d"), Color("#f97316"), Color("#7c2d12")))
	cards_hb.add_child(_build_resolution_card(q3, "DARK / DECEPTIVE", Color("#291a38"), Color("#c084fc"), Color("#581c87")))

	# Bottom compact Organic MOOT footer strip
	var moot_bar := _panel(Color("#1b212c"), Color("#6b7a91"), 6)
	vb.add_child(moot_bar)
	var mhb := HBoxContainer.new()
	mhb.add_theme_constant_override(&"separation", 8)
	moot_bar.add_child(mhb)
	mhb.add_child(_badge("4TH PLAYTHROUGH: ORGANIC MOOT", Color("#475569"), Color("#f1f5f9")))
	var q4_surf: Dictionary = q4.get("surfaces", {})
	mhb.add_child(_lbl("%s (%s @ %s): %s" % [
		String(q4_surf.get("title", "")),
		String(q4.get("situation_kind", "")).replace("_", " ").capitalize(),
		String(q4.get("settlement_name", "")),
		String(q4.get("moot_cause", "")),
	], 11, Color("#d4deec")))
	var spm := Control.new()
	spm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mhb.add_child(spm)
	mhb.add_child(_lbl("Hash=%s" % String(q4.get("branch_hash", "")).substr(0, 10), 10, Color("#94a3b8")))

	return panel


func _build_resolution_card(q: Dictionary, branch_tag: String, bg_col: Color, accent_col: Color, badge_bg: Color) -> PanelContainer:
	var card := _panel(bg_col, accent_col, 9)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	card.add_child(vb)

	var surf: Dictionary = q.get("surfaces", {})
	var res: Dictionary = q.get("resolution", {})
	var comp: Dictionary = q.get("active_complication", {})
	var beats: Array = q.get("beats", [])

	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 5)
	vb.add_child(top)
	top.add_child(_badge(branch_tag, badge_bg, Color("#ffffff")))
	if bool(q.get("is_dark", false)):
		top.add_child(_badge("DARK TPL", Color("#6b1b4a"), Color("#ffd6ee")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_lbl("@ " + String(q.get("settlement_name", "")), 11, Color("#cbd5e1")))

	vb.add_child(_lbl(String(surf.get("title", "")), 14, Color("#fff3d1")))
	var frame_lbl := String(q.get("frame_template_id", "")).replace("_", " ").capitalize()
	var twist_lbl := String(q.get("twist_template_id", "")).replace("_", " ").capitalize()
	vb.add_child(_lbl("Kind: %s  |  Frame: %s  |  Twist: %s" % [
		String(q.get("situation_kind", "")).replace("_", " ").capitalize(),
		frame_lbl,
		twist_lbl if not twist_lbl.is_empty() else "None",
	], 10, Color("#b8c7dc")))

	# Beat snippet (Beat 1)
	if not beats.is_empty():
		var b0: Dictionary = beats[0]
		vb.add_child(_lbl("Beat 1 (%s): \"%s\"" % [String(b0.get("id", "")).capitalize(), _trim(String(b0.get("text", "")), 145)], 11, Color("#dce7f5"), true))

	# Complication callout
	if not comp.is_empty():
		var cbox := _panel(Color(0.08, 0.09, 0.13, 0.72), Color("#b45309"), 5)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 2)
		cbox.add_child(cvb)
		cvb.add_child(_lbl("COMPLICATION — %s" % String(comp.get("title", "")), 10, Color("#fbbf24")))
		cvb.add_child(_lbl(_trim(String(comp.get("summary", "")), 145), 10, Color("#f1e4cf"), true))
		vb.add_child(cbox)

	# Chosen Resolution & Outcome
	vb.add_child(_lbl("CHOICE: %s (%s)" % [String(res.get("label", "")), String(res.get("deed_kind", ""))], 11, accent_col, true))
	vb.add_child(_lbl("Chronicle: \"%s\"" % _trim(String(res.get("chronicle_line", "")), 160), 11, Color("#e8f0fa"), true))

	var sp_v := Control.new()
	sp_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp_v)

	# Outcome stat chips
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 5)
	vb.add_child(foot)
	foot.add_child(_badge("+%d Coin" % int(res.get("coin_reward", 0)), Color("#3b3014"), Color("#fde68a")))
	var fam := float(res.get("fame_delta", 0.0))
	var inf := float(res.get("infamy_delta", 0.0))
	if inf >= fam and inf > 0.0:
		foot.add_child(_badge("+%.2f Infamy" % inf, Color("#521b38"), Color("#fbcfe8")))
	else:
		foot.add_child(_badge("+%.2f Fame" % fam, Color("#184534"), Color("#a7f3d0")))
	var rep := int(res.get("reputation_delta", 0))
	foot.add_child(_badge("%+d Rep" % rep, Color("#1f3a5f") if rep >= 0 else Color("#5c1f24"), Color("#e0f2fe") if rep >= 0 else Color("#fecaca")))
	var spf := Control.new()
	spf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spf)
	foot.add_child(_lbl("#%s" % String(q.get("branch_hash", "")).substr(0, 8), 10, Color("#94a3b8")))

	return card


func _stat_tile(title: String, value: String, sub: String, accent: Color) -> PanelContainer:
	var p := _panel(Color("#192232"), Color("#2c3c55"), 6)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 2)
	p.add_child(vb)
	vb.add_child(_lbl(title, 10, Color("#8ea2bd")))
	vb.add_child(_lbl(value, 13, accent))
	vb.add_child(_lbl(sub, 10, Color("#b9c8dc"), true))
	return p


func _grab_frame(svp: SubViewport) -> Image:
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


static func _trim(s: String, max_len: int) -> String:
	if s.length() <= max_len:
		return s
	return s.substr(0, max_len - 1).strip_edges() + "…"


static func _panel(bg: Color, bdr: Color, pad: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = bdr
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(pad)
	p.add_theme_stylebox_override(&"panel", sb)
	return p


static func _badge(txt: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override(&"panel", sb)
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", 10)
	l.add_theme_color_override(&"font_color", fg)
	p.add_child(l)
	return p


static func _lbl(txt: String, sz: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func _fixed_lbl(txt: String, w: float, sz: int, col: Color) -> Label:
	var l := _lbl(txt, sz, col, false)
	l.custom_minimum_size = Vector2(w, 0)
	l.clip_text = true
	return l
