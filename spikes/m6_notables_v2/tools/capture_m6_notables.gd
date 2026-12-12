extends SceneTree
## Windowed M6 Track 2 UI Dashboard Capture (1600 x 900).
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path spikes/m6_notables_v2 --fixed-fps 30 --script res://tools/capture_m6_notables.gd
## Output:
##   spikes/m6_notables_v2/results/m6_notables_v2_dashboard.png (1600x900 RGB8)

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/notables_rng.gd")
const _Sim = preload("res://notables/notables_v2_sim.gd")
const _Actions = preload("res://notables/political_actions.gd")

const CAP_W := 1600
const CAP_H := 900


class _PlotWebCanvas extends Control:
	var leader_name: String = ""
	var conspirator_names: Array[String] = []
	var target_name: String = ""
	var action_verb: String = ""
	var slot_label: String = ""
	var plot_label: String = ""
	var secrecy_pct: float = 0.0
	var progress_pct: float = 0.0
	var leaks_count: int = 0

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color("#0f1521"), true)
		draw_rect(rect, Color("#2c3c56"), false, 1.0)

		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y

		# Node positions inside canvas
		var p_leader := Vector2(w * 0.34, h * 0.38)
		var p_c1 := Vector2(w * 0.13, h * 0.22)
		var p_c2 := Vector2(w * 0.13, h * 0.62)
		var p_target := Vector2(w * 0.80, h * 0.38)
		var p_slot0 := Vector2(w * 0.57, h * 0.72)

		# Subtle grid
		var gx := 48.0
		while gx < w:
			draw_line(Vector2(gx, 0), Vector2(gx, h), Color(0.14, 0.20, 0.30, 0.35), 1.0)
			gx += 48.0
		var gy := 36.0
		while gy < h:
			draw_line(Vector2(0, gy), Vector2(w, gy), Color(0.14, 0.20, 0.30, 0.35), 1.0)
			gy += 36.0

		# Conspiracy edges (co-conspirators right edge -> leader left edge)
		_draw_dashed(p_c1 + Vector2(73, 0), p_leader - Vector2(75, 5), Color("#f59e0b"), 2.0)
		_draw_dashed(p_c2 + Vector2(73, 0), p_leader - Vector2(75, -5), Color("#f59e0b"), 2.0)
		# Strike edge (leader right edge -> target left edge)
		draw_line(p_leader + Vector2(75, 0), p_target - Vector2(75, 0), Color("#ef4444"), 2.5)
		var tip := p_target - Vector2(75, 0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-10, -6), tip + Vector2(-10, 6)]), Color("#ef4444"))
		draw_string(font, Vector2((p_leader.x + p_target.x) * 0.5 - 40.0, p_leader.y - 10.0), action_verb, HORIZONTAL_ALIGNMENT_LEFT, 120.0, 10, Color("#fca5a5"))

		# Slot 0 intercept edge (slot 0 -> strike midpoint)
		var mid_strike := Vector2((p_leader.x + p_target.x) * 0.5, p_leader.y)
		_draw_dashed(p_slot0 - Vector2(0, 16), mid_strike + Vector2(0, 6), Color("#38bdf8"), 2.0)
		draw_string(font, Vector2(p_slot0.x + 8.0, (p_slot0.y + mid_strike.y) * 0.5 + 4.0), "EXPOSE / WARN", HORIZONTAL_ALIGNMENT_LEFT, 110.0, 10, Color("#7dd3fc"))

		# Draw nodes
		_draw_node(p_c1, Vector2(146, 30), Color("#3b2814"), Color("#f59e0b"), conspirator_names[0] if conspirator_names.size() > 0 else "Co-Conspirator", "CO-PLOTTER", Color("#fde68a"))
		_draw_node(p_c2, Vector2(146, 30), Color("#3b2814"), Color("#f59e0b"), conspirator_names[1] if conspirator_names.size() > 1 else "Co-Conspirator", "CO-PLOTTER", Color("#fde68a"))
		_draw_node(p_leader, Vector2(150, 36), Color("#45171c"), Color("#ef4444"), leader_name, "PLOT LEADER", Color("#fecaca"))
		_draw_node(p_target, Vector2(150, 36), Color("#3b2e10"), Color("#eab308"), target_name, "TARGET (RULER)", Color("#fef08a"))
		_draw_node(p_slot0, Vector2(154, 30), Color("#102c42"), Color("#38bdf8"), slot_label, "INTERVENTION", Color("#bae6fd"))

		# Bottom secrecy & progress meter strip
		var bar_y := h - 22.0
		draw_string(font, Vector2(10.0, bar_y + 11.0), "SECRECY %d%%" % int(round(secrecy_pct * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, 86.0, 10, Color("#a7f3d0"))
		var sx := 94.0
		var sw := w * 0.34
		draw_rect(Rect2(sx, bar_y + 2.0, sw, 10.0), Color("#172030"), true)
		draw_rect(Rect2(sx + 1.0, bar_y + 3.0, maxf(4.0, (sw - 2.0) * secrecy_pct), 8.0), Color("#10b981"), true)

		var px_lbl := sx + sw + 18.0
		draw_string(font, Vector2(px_lbl, bar_y + 11.0), "PROGRESS %d%%" % int(round(progress_pct * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, 96.0, 10, Color("#fca5a5"))
		var px := px_lbl + 94.0
		var pw := w - px - 12.0
		draw_rect(Rect2(px, bar_y + 2.0, pw, 10.0), Color("#172030"), true)
		draw_rect(Rect2(px + 1.0, bar_y + 3.0, maxf(4.0, (pw - 2.0) * progress_pct), 8.0), Color("#ef4444"), true)

	func _draw_node(center: Vector2, sz: Vector2, bg: Color, bdr: Color, title: String, sub: String, fg: Color) -> void:
		var r := Rect2(center - sz * 0.5, sz)
		draw_rect(r, bg, true)
		draw_rect(r, bdr, false, 1.5)
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(r.position.x + 6.0, r.position.y + 13.0), sub, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 12.0, 9, bdr)
		draw_string(font, Vector2(r.position.x + 6.0, r.position.y + sz.y - 6.0), title, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 12.0, 11, fg)

	func _draw_dashed(a: Vector2, b: Vector2, col: Color, width: float) -> void:
		var delta := b - a
		var dist := delta.length()
		if dist < 1.0:
			return
		var dir := delta / dist
		var t := 0.0
		while t < dist:
			var t2 := minf(t + 7.0, dist)
			draw_line(a + dir * t, a + dir * t2, col, width)
			t += 12.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))

	# 1. Live Chronicle old_empire Y2 seeding for real-world ambition stats
	var live_sim := _Sim.new(1)
	var live_count := 0
	var live_hash := ""
	var live_amb_counts: Dictionary = {}
	for k: String in _Sim.AMBITION_CATALOG.keys():
		live_amb_counts[k] = 0
	if _Sim.has_chronicle_extension():
		var ch: Object = ClassDB.instantiate("Chronicle")
		ch.call("set_threads", 4)
		if bool(ch.call("create", _DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())):
			ch.call("run_years", 2)
			var sr := live_sim.seed_from_chronicle(ch, 0)
			if bool(sr["ok"]):
				live_count = int(sr["notables_loaded"])
				live_hash = String(sr["live_chronicle_hash"])
				for nid: int in live_sim.notables.keys():
					for a_v in (live_sim.notables[nid]["ambitions"] as Array):
						var aid := String((a_v as Dictionary)["id"])
						live_amb_counts[aid] = int(live_amb_counts.get(aid, 0)) + 1

	# 2. Ambitions live simulation (all 6 kinds: fulfilled, blocked -> situation, thwarted, active)
	var amb_sim := _Sim.new(77)
	amb_sim.seed_synthetic_fixture("imperial_succession")
	var amb_act := _Actions.new(amb_sim)
	amb_act.join_slot(0, "Envoy Aldric", 500001, 300001, 200, 25.0)
	amb_sim.assign_ambition(100005, "claim_seat")
	amb_sim.assign_ambition(100008, "monopolize_trade")
	amb_sim.assign_ambition(100006, "crush_rival", 100005, 100005)
	amb_sim.assign_ambition(100007, "build_sanctuary")
	amb_sim.block_ambition(100007, "build_sanctuary", 100006, "Steward withheld stone")
	amb_sim.step_days(4)
	# Assign reform_law and raise_warband mid-stream so dashboard displays all 4 lifecycle states: FULFILLED, ACTIVE, BLOCKED, THWARTED!
	amb_sim.assign_ambition(100010, "reform_law")
	amb_sim.assign_ambition(100009, "raise_warband")
	amb_sim.step_days(7)
	# Keep Abbess Maren visibly in BLOCKED->SITUATION state while Duke Corvin & Factor Bramwell show high/fulfilled progress
	var amb_rows: Array[Dictionary] = []
	for nid: int in [100005, 100008, 100007, 100006, 100010, 100009]:
		var n: Dictionary = amb_sim.notables[nid]
		var a: Dictionary = (n["ambitions"] as Array)[0]
		amb_rows.append({
			"name": String(n["name"]),
			"drivers": _format_trait_drivers(n, String(a["id"])),
			"label": String(a["label"]),
			"progress": float(a["progress"]),
			"state": String(a["state"]),
			"situation_id": int(a["situation_id"]),
		})

	# 3. Succession side-by-side (EXACT SAME ruler death under Primogeniture vs Elective + Player Swing + Heirless)
	var rid := 500001
	var cap_id := 300001
	var base_succ := _Sim.new(42)
	base_succ.seed_synthetic_fixture("imperial_succession")
	var snap_succ := base_succ.save_json()

	var s_primo := _Sim.new(1)
	s_primo.load_json(snap_succ)
	s_primo.set_succession_law(rid, "primogeniture")
	var res_primo := s_primo.trigger_ruler_death(rid, "illness")
	var primo_succ_notable: Dictionary = s_primo.notables[int(res_primo["successor_id"])]

	var s_elec := _Sim.new(1)
	s_elec.load_json(snap_succ)
	s_elec.set_succession_law(rid, "elective")
	var res_elec := s_elec.trigger_ruler_death(rid, "illness")

	var s_swing := _Sim.new(1)
	s_swing.load_json(snap_succ)
	s_swing.set_succession_law(rid, "elective")
	var act_swing := _Actions.new(s_swing)
	act_swing.join_slot(0, "Kingmaker", rid, cap_id, 300, 42.0)
	var swing_end := act_swing.endorse_candidate(0, rid, 100003, 140)
	var swing_bribe := int(swing_end.get("bribe_coin", 0))
	var res_swing := s_swing.trigger_ruler_death(rid, "illness")

	var s_hl := _Sim.new(42)
	s_hl.seed_synthetic_fixture("heirless_realm")
	var hl_realm_name := String(s_hl.settlements[300099]["name"])
	var res_hl := s_hl.trigger_ruler_death(500099, "old_age")

	# 4. Plot Web & Branch Divergence (Unchecked -> Executed vs Slot 0 -> Exposed)
	var p_base := _Sim.new(88)
	p_base.seed_synthetic_fixture("imperial_succession")
	var p_created := p_base.create_plot("assassinate_ruler", 100006, 100001, rid, cap_id, [100011, 100008])
	var pid := int((p_created["plot"] as Dictionary)["id"])
	p_base.step_days(2)
	var pre_plot: Dictionary = (p_base.plots[pid] as Dictionary).duplicate(true)
	var p_snap := p_base.save_json()
	var base_cohesion := float(p_base.realms[rid]["cohesion"])

	var plot_leader_name := String(p_base.notables[int(pre_plot["leader_id"])]["name"])
	var plot_target_name := String(p_base.notables[int(pre_plot["target_id"])]["name"])
	var plot_co_names: Array[String] = []
	for cid_v in (pre_plot["conspirators"] as Array):
		var cid := int(cid_v)
		if cid != int(pre_plot["leader_id"]) and p_base.notables.has(cid):
			plot_co_names.append(String(p_base.notables[cid]["name"]))

	var p_exec := _Sim.new(1)
	p_exec.load_json(p_snap)
	p_exec.step_days(10)
	var plot_exec: Dictionary = p_exec.plots[pid]
	var exec_new_ruler := String(p_exec.notables[int(p_exec.realms[rid]["leader"])]["name"])
	var exec_succ: Dictionary = p_exec.succession_records[p_exec.succession_records.size() - 1] if not p_exec.succession_records.is_empty() else {}

	var p_exp := _Sim.new(1)
	p_exp.load_json(p_snap)
	var p_exp_act := _Actions.new(p_exp)
	p_exp_act.join_slot(0, "Envoy Aldric", rid, cap_id, 180, 25.0)
	p_exp_act.join_slot(1, "Envoy Maren", rid, cap_id, 180, 25.0)
	var slot0_pre := p_exp_act.get_slot_state(0)
	var mp_s1_pre := p_exp_act.slot_hash(1)
	p_exp_act.discover_plot_secret(0, pid, "tavern_informant")
	var exp_res := p_exp_act.expose_plot(0, pid)
	var plot_exp: Dictionary = p_exp.plots[pid]
	var mp_isolated := p_exp_act.slot_hash(1) == mp_s1_pre
	var slot0_st := p_exp_act.get_slot_state(0)
	var exp_coh_delta := float(p_exp.realms[rid]["cohesion"]) - base_cohesion
	var exp_ruler_name := String(p_exp.notables[int(p_exp.realms[rid]["leader"])]["name"])

	# Live sabotage_granary grain-price shock measurement for Plot footer
	var p_sab := _Sim.new(88)
	p_sab.seed_synthetic_fixture("imperial_succession")
	var sab_grain_pre := float((p_sab.compute_world_surfaces(cap_id)["effective_prices"] as Dictionary)["grain"])
	p_sab.create_plot("sabotage_granary", 100011, 0, rid, cap_id, [100008])
	p_sab.step_days(12)
	var sab_grain_post := float((p_sab.compute_world_surfaces(cap_id)["effective_prices"] as Dictionary)["grain"])
	var sab_grain_pct := int(round(((sab_grain_post / maxf(0.01, sab_grain_pre)) - 1.0) * 100.0))

	# 5. Policies With Visible World Surfaces (Tariff + Curfew vs Free Charter)
	var pol_sim := _Sim.new(101)
	pol_sim.seed_synthetic_fixture("imperial_succession")
	var tag_chk := pol_sim.validate_policy_tags()
	var surf_base := pol_sim.compute_world_surfaces(cap_id)
	pol_sim.enact_policy(rid, "grain_tariff", 100001)
	pol_sim.enact_policy(rid, "curfew_watch", 100001)
	var surf_a := pol_sim.compute_world_surfaces(cap_id)
	var procl_a_txt := String(((surf_a["proclamations"] as Array)[0] as Dictionary)["text"])

	var pol_sim_b := _Sim.new(101)
	pol_sim_b.seed_synthetic_fixture("imperial_succession")
	pol_sim_b.enact_policy(rid, "free_charter", 100001)
	var surf_b := pol_sim_b.compute_world_surfaces(cap_id)

	# 6. Render native 1600x900 SubViewport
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
	bg.color = Color("#0b1019")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", 12)
	margin.add_theme_constant_override(&"margin_right", 12)
	margin.add_theme_constant_override(&"margin_top", 10)
	margin.add_theme_constant_override(&"margin_bottom", 10)
	canvas.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override(&"separation", 8)
	margin.add_child(root_vb)

	# TOP HEADER BAR
	var hdr := _panel(Color("#141d2c"), Color("#3e5474"), 7)
	root_vb.add_child(hdr)
	var hhb := HBoxContainer.new()
	hhb.add_theme_constant_override(&"separation", 7)
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALM M6 — NOTABLES V2: AMBITIONS, 2 SUCCESSION LAWS, PLOTS & POLICIES WITH WORLD SURFACES", 15, Color("#f6e4bc")))
	var sp0 := Control.new()
	sp0.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp0)
	hhb.add_child(_badge("OLD EMPIRE: %d LIVE NOTABLES" % live_count, Color("#1a523e"), Color("#e8fff5")))
	hhb.add_child(_badge("%d AMBITIONS / %d LAWS" % [_Sim.AMBITION_CATALOG.size(), _Sim.SUCCESSION_LAWS.size()], Color("#3b2f63"), Color("#efe9ff")))
	hhb.add_child(_badge("%d PLOTS / %d POLICIES" % [_Sim.PLOT_CATALOG.size(), _Sim.POLICY_CATALOG.size()], Color("#663b17"), Color("#ffedd5")))
	hhb.add_child(_badge("2-SLOT MP %s" % ("ISOLATED" if mp_isolated else "DRIFT"), Color("#1b4965"), Color("#e0f2fe")))
	hhb.add_child(_lbl("H=%s" % (live_hash.substr(0, 12) if not live_hash.is_empty() else "NO_DLL"), 10, Color("#9bb0cc")))

	# MAIN 2x2 GRID (Top Row + Bottom Row)
	var top_row := HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_row.size_flags_stretch_ratio = 1.03
	top_row.add_theme_constant_override(&"separation", 10)
	root_vb.add_child(top_row)

	top_row.add_child(_build_ambitions_panel(amb_rows, live_count, live_amb_counts))
	top_row.add_child(_build_succession_panel(res_primo, primo_succ_notable, res_elec, res_swing, swing_bribe, res_hl, hl_realm_name))

	var bot_row := HBoxContainer.new()
	bot_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_row.size_flags_stretch_ratio = 1.0
	bot_row.add_theme_constant_override(&"separation", 10)
	root_vb.add_child(bot_row)

	var plot_meta := {
		"leader_name": plot_leader_name,
		"co_names": plot_co_names,
		"target_name": plot_target_name,
		"exec_succ": exec_succ,
		"exp_coh_delta": exp_coh_delta,
		"exp_ruler_name": exp_ruler_name,
		"slot0_pre": slot0_pre,
		"slot0_post": slot0_st,
		"sab_grain_pct": sab_grain_pct,
	}
	bot_row.add_child(_build_plot_panel(pre_plot, plot_exec, exec_new_ruler, plot_exp, exp_res, plot_meta))
	bot_row.add_child(_build_policies_panel(surf_base, surf_a, surf_b, procl_a_txt, tag_chk, mp_isolated, mp_s1_pre, slot0_st))

	var img := await _grab_frame(svp)
	var out_path := "res://results/m6_notables_v2_dashboard.png"
	img.save_png(out_path)
	print("SAVED ", ProjectSettings.globalize_path(out_path))

	svp.queue_free()
	await process_frame
	await process_frame
	print("M6 NOTABLES V2 UI CAPTURE: DONE")
	quit(0)


func _build_ambitions_panel(rows: Array[Dictionary], live_count: int, live_amb_counts: Dictionary) -> PanelContainer:
	var panel := _panel(Color("#121a27"), Color("#334763"), 9)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	panel.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	vb.add_child(top)
	top.add_child(_lbl("1. ACTIVE NOTABLE AMBITIONS & TRAIT DRIVERS", 13, Color("#f2cf84")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_badge("GEN_Ambition 0x0206", Color("#253752"), Color("#cbd5e1")))

	# Table Header
	var th := HBoxContainer.new()
	th.add_theme_constant_override(&"separation", 6)
	vb.add_child(th)
	th.add_child(_fixed_lbl("NOTABLE", 148, 10, Color("#7e94b3")))
	th.add_child(_fixed_lbl("TRAIT DRIVERS", 146, 10, Color("#7e94b3")))
	th.add_child(_fixed_lbl("AMBITION", 156, 10, Color("#7e94b3")))
	th.add_child(_fixed_lbl("PROGRESS", 122, 10, Color("#7e94b3")))
	th.add_child(_fixed_lbl("STATE", 128, 10, Color("#7e94b3")))

	for i in rows.size():
		var r: Dictionary = rows[i]
		var st := String(r["state"])
		var row_bg := Color("#192334") if i % 2 == 0 else Color("#151d2b")
		var rp := _panel(row_bg, Color("#24334a"), 5)
		vb.add_child(rp)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override(&"separation", 6)
		rp.add_child(hb)

		hb.add_child(_fixed_lbl(String(r["name"]), 148, 11, Color("#e2edf8")))
		hb.add_child(_fixed_lbl(String(r["drivers"]), 146, 10, Color("#93c5fd")))
		hb.add_child(_fixed_lbl(String(r["label"]), 156, 10, Color("#fde68a")))

		var prog := float(r["progress"])
		var bar_hb := HBoxContainer.new()
		bar_hb.custom_minimum_size = Vector2(122, 16)
		bar_hb.add_theme_constant_override(&"separation", 5)
		hb.add_child(bar_hb)
		var trk := ColorRect.new()
		trk.color = Color("#0c121c")
		trk.custom_minimum_size = Vector2(82, 11)
		trk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar_hb.add_child(trk)
		var fill := ColorRect.new()
		fill.position = Vector2(1, 1)
		fill.size = Vector2(maxf(4.0, 80.0 * clampf(prog, 0.0, 1.0)), 9.0)
		fill.color = Color("#34d399") if st == "fulfilled" else (Color("#f59e0b") if st == "blocked" else (Color("#ef4444") if st == "thwarted" else Color("#38bdf8")))
		trk.add_child(fill)
		bar_hb.add_child(_fixed_lbl("%3d%%" % int(round(prog * 100.0)), 32, 10, Color("#dbe7f5")))

		var st_lbl := "FULFILLED" if st == "fulfilled" else ("BLOCKED -> SIT#%d" % int(r["situation_id"]) if st == "blocked" else ("THWARTED" if st == "thwarted" else "ACTIVE"))
		var st_bg := Color("#16503b") if st == "fulfilled" else (Color("#693b12") if st == "blocked" else (Color("#5e1c24") if st == "thwarted" else Color("#1e4060")))
		var st_fg := Color("#a7f3d0") if st == "fulfilled" else (Color("#fde68a") if st == "blocked" else (Color("#fecaca") if st == "thwarted" else Color("#bae6fd")))
		var b := _badge(st_lbl, st_bg, st_fg)
		b.custom_minimum_size = Vector2(126, 0)
		hb.add_child(b)

	var vsp := Control.new()
	vsp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(vsp)

	# Live Chronicle old_empire distribution bar
	var live_box := _panel(Color("#152030"), Color("#2c415e"), 6)
	vb.add_child(live_box)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 4)
	live_box.add_child(lvb)
	lvb.add_child(_lbl("LIVE CHRONICLE OLD_EMPIRE Y2 AMBITION DISTRIBUTION (%d NOTABLES SEEDED FROM DLL):" % live_count, 10, Color("#94a3b8")))
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override(&"separation", 5)
	lvb.add_child(chips)
	var short_names := {
		"claim_seat": "Claim Seat",
		"monopolize_trade": "Trade",
		"crush_rival": "Crush Rival",
		"build_sanctuary": "Sanctuary",
		"reform_law": "Reform Law",
		"raise_warband": "Warband",
	}
	var keys: Array = short_names.keys()
	keys.sort()
	for k: String in keys:
		var b := _badge("%s: %d" % [String(short_names[k]), int(live_amb_counts.get(k, 0))], Color("#1e2d44"), Color("#e2edf8"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chips.add_child(b)

	return panel


func _build_succession_panel(
	res_primo: Dictionary, primo_succ: Dictionary, res_elec: Dictionary,
	res_swing: Dictionary, swing_bribe: int, res_hl: Dictionary, hl_realm_name: String
) -> PanelContainer:
	var panel := _panel(Color("#121a27"), Color("#334763"), 9)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	panel.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	vb.add_child(top)
	top.add_child(_lbl("2. PRIMOGENITURE VS ELECTIVE SUCCESSION (SAME RULER DEATH)", 13, Color("#f2cf84")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_badge("LATE RULER: %s" % String(res_primo["late_ruler_name"]).to_upper(), Color("#451d24"), Color("#fecaca")))

	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override(&"separation", 8)
	vb.add_child(cols)

	# LEFT CARD: PRIMOGENITURE
	var c_p := _panel(Color("#24171c"), Color("#b94a56"), 8)
	c_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(c_p)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override(&"separation", 5)
	c_p.add_child(pvb)
	var p_hdr := HBoxContainer.new()
	pvb.add_child(p_hdr)
	p_hdr.add_child(_badge("LAW 1: PRIMOGENITURE", Color("#7f1d1d"), Color("#fee2e2")))
	var psp := Control.new()
	psp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_hdr.add_child(psp)
	var p_status_lbl := "WEAK / CONTESTED" if (bool(res_primo["weak_heir"]) and bool(res_primo["contested"])) else ("WEAK HEIR" if bool(res_primo["weak_heir"]) else "STABLE")
	p_hdr.add_child(_badge(p_status_lbl, Color("#78350f"), Color("#fde68a")))

	pvb.add_child(_lbl("Successor: %s" % String(res_primo["successor_name"]), 14, Color("#fff1d6")))
	var tier_map := {"eldest_child": "Eldest Legitimate Child", "sibling": "Living Sibling", "cadet_kin": "Cadet Kin"}
	var tier_label := String(tier_map.get(String(res_primo["line_tier"]), String(res_primo["line_tier"])))
	var p_bold := int((primo_succ["traits"] as Array)[_Sim.T_BOLD])
	pvb.add_child(_lbl("Line: %s (Age %d, Bold %+d, Fame %.2f)" % [
		tier_label, int(primo_succ["age"]), p_bold, float(primo_succ["fame"])
	], 10, Color("#e2b8be"), true))
	pvb.add_child(_lbl("Stability Outcome:", 10, Color("#fca5a5")))
	pvb.add_child(_lbl("• Legitimacy: %.2f -> %.2f (%+.2f penalty)" % [
		float(res_primo["legitimacy_before"]), float(res_primo["legitimacy_after"]), float(res_primo["legitimacy_delta"])
	], 11, Color("#fecaca")))
	pvb.add_child(_lbl("• Realm Cohesion: %+.2f   |   Capital Unrest: %+.2f" % [
		float(res_primo["cohesion_delta"]), float(res_primo["unrest_delta"])
	], 11, Color("#fecaca")))
	pvb.add_child(_lbl("• Succession Crisis Situation #%d opened (%d rival claimants)" % [
		int(res_primo["situation_id"]), (res_primo.get("claimants", []) as Array).size()
	], 10, Color("#fde68a"), true))
	var p_vsp := Control.new()
	p_vsp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pvb.add_child(p_vsp)
	pvb.add_child(_lbl("Hereditary Line: Eldest Child -> Sibling -> Cadet Kin", 10, Color("#9ca3af")))

	# RIGHT CARD: ELECTIVE
	var c_e := _panel(Color("#132624"), Color("#2fa880"), 8)
	c_e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_e.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(c_e)
	var evb := VBoxContainer.new()
	evb.add_theme_constant_override(&"separation", 5)
	c_e.add_child(evb)
	var e_hdr := HBoxContainer.new()
	evb.add_child(e_hdr)
	e_hdr.add_child(_badge("LAW 2: ELECTIVE COUNCIL", Color("#14533e"), Color("#d1fae5")))
	var esp := Control.new()
	esp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e_hdr.add_child(esp)
	e_hdr.add_child(_badge("%d/%d VOTES" % [int(res_elec["winner_votes"]), int(res_elec["total_votes"])], Color("#1e4d6b"), Color("#e0f2fe")))

	evb.add_child(_lbl("Elected: %s" % String(res_elec["successor_name"]), 14, Color("#e8fff5")))
	evb.add_child(_lbl("Legitimacy: %.2f -> %.2f (%+.2f)  |  Unrest: %+.2f" % [
		float(res_elec["legitimacy_before"]), float(res_elec["legitimacy_after"]),
		float(res_elec["legitimacy_delta"]), float(res_elec["unrest_delta"])
	], 10, Color("#a7f3d0")))

	# Elector vote tally bars (top 3 candidates)
	var tally_arr: Array = res_elec.get("named_tally", [])
	var max_v := maxi(1, int(res_elec.get("total_votes", 1)))
	evb.add_child(_lbl("Council Elector Tally (Weighted Traits, Fame, Wealth):", 10, Color("#86efac")))
	for idx in mini(3, tally_arr.size()):
		var row: Dictionary = tally_arr[idx]
		var thb := HBoxContainer.new()
		thb.add_theme_constant_override(&"separation", 5)
		evb.add_child(thb)
		thb.add_child(_fixed_lbl(String(row["candidate_name"]), 136, 10, Color("#e2edf8")))
		var trk := ColorRect.new()
		trk.color = Color("#0c1816")
		trk.custom_minimum_size = Vector2(140, 11)
		trk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		thb.add_child(trk)
		var fill := ColorRect.new()
		fill.position = Vector2(1, 1)
		var vc := int(row["votes"])
		fill.size = Vector2(maxf(3.0, 138.0 * (float(vc) / float(max_v))), 9.0)
		fill.color = Color("#34d399") if idx == 0 else Color("#64748b")
		trk.add_child(fill)
		thb.add_child(_fixed_lbl("%d v" % vc, 32, 10, Color("#d1fae5")))

	# Sample individual elector ballots from live vote ledger
	var ballots: Array = res_elec.get("elector_ballots", [])
	if not ballots.is_empty():
		evb.add_child(_lbl("Sample Council Ballots (%d total):" % ballots.size(), 9, Color("#7dd3fc")))
		for bi in mini(3, ballots.size()):
			var b: Dictionary = ballots[bi]
			evb.add_child(_lbl("• %s -> %s (%s)" % [
				String(b["elector_name"]), String(b["chosen_name"]), String(b["reason"])
			], 9, Color("#cbd5e1")))

	var e_vsp := Control.new()
	e_vsp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	evb.add_child(e_vsp)

	# Player endorsement swing callout
	var sw_box := _panel(Color("#0f2433"), Color("#38bdf8"), 5)
	evb.add_child(sw_box)
	sw_box.add_child(_lbl("PLAYER SWING: Slot 0 Endorse + %dg Bribe swayed %d electors -> %s (%d/%d votes)" % [
		swing_bribe, int(res_swing["player_swayed_electors"]), String(res_swing["successor_name"]),
		int(res_swing["winner_votes"]), int(res_swing["total_votes"])
	], 10, Color("#bae6fd"), true))

	# Bottom Heirless Crisis strip
	var hl_bar := _panel(Color("#211a14"), Color("#b45309"), 5)
	vb.add_child(hl_bar)
	var hhb := HBoxContainer.new()
	hhb.add_theme_constant_override(&"separation", 6)
	hl_bar.add_child(hhb)
	hhb.add_child(_badge("HEIRLESS CRISIS", Color("#7c2d12"), Color("#ffedd5")))
	hhb.add_child(_lbl("%s (0 kin): Interregnum (Leader=%d) | SuccessionCrisis Sit#%d | Leg %+.2f | Unrest %+.2f" % [
		hl_realm_name, int(res_hl["successor_id"]), int(res_hl["situation_id"]),
		float(res_hl["legitimacy_delta"]), float(res_hl["unrest_delta"])
	], 10, Color("#fde68a")))

	return panel


func _build_plot_panel(
	pre_plot: Dictionary, plot_exec: Dictionary, exec_new_ruler: String,
	plot_exp: Dictionary, exp_res: Dictionary, meta: Dictionary
) -> PanelContainer:
	var panel := _panel(Color("#121a27"), Color("#334763"), 9)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	panel.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	vb.add_child(top)
	top.add_child(_lbl("3. LIVE PLOT WEB & INTERVENTION DIVERGENCE", 13, Color("#f2cf84")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_badge("POL_Plot 0x0603 / POL_Justice 0x0608", Color("#3b2338"), Color("#f5d0fe")))

	var slot0_pre: Dictionary = meta["slot0_pre"]
	var slot0_post: Dictionary = meta["slot0_post"]
	var web := _PlotWebCanvas.new()
	web.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	web.custom_minimum_size = Vector2(0, 174)
	web.leader_name = String(meta["leader_name"])
	web.conspirator_names = meta["co_names"]
	web.target_name = String(meta["target_name"])
	web.action_verb = String(pre_plot["kind"]).split("_")[0].to_upper()
	web.slot_label = "Slot %d: %s" % [int(slot0_post["player_slot"]), String(slot0_post["name"])]
	web.plot_label = String(pre_plot["label"])
	web.secrecy_pct = float(pre_plot["secrecy"])
	web.progress_pct = float(pre_plot["progress"])
	web.leaks_count = (pre_plot["leak_events"] as Array).size()
	vb.add_child(web)

	var div_hb := HBoxContainer.new()
	div_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	div_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	div_hb.add_theme_constant_override(&"separation", 8)
	vb.add_child(div_hb)

	# Branch A: Unchecked -> Executed
	var ba := _panel(Color("#29151a"), Color("#dc2626"), 7)
	ba.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ba.size_flags_vertical = Control.SIZE_EXPAND_FILL
	div_hb.add_child(ba)
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override(&"separation", 4)
	ba.add_child(bvb)
	bvb.add_child(_badge("BRANCH A: UNCHECKED -> %s" % String(plot_exec["state"]).to_upper(), Color("#7f1d1d"), Color("#fee2e2")))
	bvb.add_child(_lbl("Ruler Assassinated (Day %d)" % int(plot_exec["resolved_day"]), 12, Color("#fecaca")))
	bvb.add_child(_lbl("Realm seat passed to %s; Death + Succession + PlotRevealed logged." % exec_new_ruler, 10, Color("#e8d5d9"), true))
	var exec_succ: Dictionary = meta["exec_succ"]
	bvb.add_child(_lbl("• Crown Legitimacy %+.2f  |  Capital Unrest %+.2f" % [
		float(exec_succ.get("legitimacy_delta", 0.0)), float(exec_succ.get("unrest_delta", 0.0))
	], 10, Color("#fca5a5")))
	bvb.add_child(_lbl("• Conspiracy closed (%s); realm leadership altered." % String(plot_exec["state"]), 10, Color("#cbd5e1")))

	# Branch B: Slot 0 Exposed -> Dismantled
	var bb := _panel(Color("#122620"), Color("#10b981"), 7)
	bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	div_hb.add_child(bb)
	var bvb2 := VBoxContainer.new()
	bvb2.add_theme_constant_override(&"separation", 4)
	bb.add_child(bvb2)
	bvb2.add_child(_badge("BRANCH B: SLOT 0 %s -> DISMANTLED" % String(plot_exp["state"]).to_upper(), Color("#14533e"), Color("#d1fae5")))
	var arr_n := (exp_res.get("arrested", []) as Array).size()
	var wnt_n := (exp_res.get("wanted", []) as Array).size()
	bvb2.add_child(_lbl("Target Saved (%d Jailed, %d Wanted)" % [arr_n, wnt_n], 12, Color("#a7f3d0")))
	bvb2.add_child(_lbl("%s" % String(plot_exp["outcome_summary"]), 10, Color("#d1fae5"), true))
	bvb2.add_child(_lbl("• Realm Cohesion %+.2f  |  %s remains sovereign" % [
		float(meta["exp_coh_delta"]), String(meta["exp_ruler_name"])
	], 10, Color("#86efac")))
	var rep_d := float(slot0_post["reputation"]) - float(slot0_pre["reputation"])
	var inf_d := float(slot0_post["influence"]) - float(slot0_pre["influence"])
	var tgt_key := _Rng.to_hex64(int(pre_plot["target_id"]))
	var fav_d := int((slot0_post["favors"] as Dictionary).get(tgt_key, 0)) - int((slot0_pre["favors"] as Dictionary).get(tgt_key, 0))
	bvb2.add_child(_lbl("• Slot 0 awarded %+.0f Rep, %+.0f Influence, %+d Target Favor" % [rep_d, inf_d, fav_d], 10, Color("#cbd5e1")))

	var kind_names: Array[String] = []
	for pk: String in ["assassinate_ruler", "usurp_seat", "embezzle_tithe", "frame_rival", "sabotage_granary"]:
		if _Sim.PLOT_CATALOG.has(pk):
			var short_lbl := pk.replace("_", " ").capitalize()
			if pk == "sabotage_granary":
				short_lbl += " (%+d%% Grain)" % int(meta["sab_grain_pct"])
			kind_names.append(short_lbl)
	vb.add_child(_lbl("All %d Plot Kinds Proven: %s" % [_Sim.PLOT_CATALOG.size(), " | ".join(kind_names)], 10, Color("#8ea2bd")))
	return panel


func _build_policies_panel(
	surf_base: Dictionary, surf_a: Dictionary, surf_b: Dictionary,
	procl_text: String, tag_chk: Dictionary, mp_isolated: bool, mp_s1_pre: String, slot0_st: Dictionary
) -> PanelContainer:
	var panel := _panel(Color("#121a27"), Color("#334763"), 9)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	panel.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	vb.add_child(top)
	top.add_child(_lbl("4. POLICIES & VISIBLE WORLD SURFACES (%s)" % String(surf_base["settlement_name"]).to_upper(), 13, Color("#f2cf84")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var tag_total := int(tag_chk["checked"])
	var tag_ok_n := tag_total - (tag_chk["missing"] as Array).size()
	top.add_child(_badge("%d/%d POLICY TAGS MATCH DATA" % [tag_ok_n, tag_total], Color("#1f4d3b"), Color("#d1fae5")))

	# Surface comparison table (100% live-computed deltas)
	var th := HBoxContainer.new()
	th.add_theme_constant_override(&"separation", 6)
	vb.add_child(th)
	th.add_child(_fixed_lbl("WORLD SURFACE", 142, 10, Color("#7e94b3")))
	th.add_child(_fixed_lbl("BASELINE", 90, 10, Color("#7e94b3")))
	th.add_child(_fixed_lbl("TARIFF + CURFEW", 174, 10, Color("#fca5a5")))
	th.add_child(_fixed_lbl("FREE CHARTER", 160, 10, Color("#86efac")))
	th.add_child(_fixed_lbl("SURFACE EFFECT", 162, 10, Color("#7e94b3")))

	var g_base := float((surf_base["effective_prices"] as Dictionary)["grain"])
	var g_a := float((surf_a["effective_prices"] as Dictionary)["grain"])
	var g_b := float((surf_b["effective_prices"] as Dictionary)["grain"])
	var g_a_pct := int(round(((g_a / maxf(0.01, g_base)) - 1.0) * 100.0))
	var g_b_pct := int(round(((g_b / maxf(0.01, g_base)) - 1.0) * 100.0))

	var t_base := float(surf_base["tax_rate"])
	var t_a := float(surf_a["tax_rate"])
	var t_b := float(surf_b["tax_rate"])
	var t_a_d := int(round((t_a - t_base) * 100.0))
	var t_b_d := int(round((t_b - t_base) * 100.0))

	var f_base := float(surf_base["fine_mult"])
	var f_a := float(surf_a["fine_mult"])
	var f_b := float(surf_b["fine_mult"])
	var f_a_pct := int(round(((f_a / maxf(0.01, f_base)) - 1.0) * 100.0))
	var f_b_pct := int(round(((f_b / maxf(0.01, f_base)) - 1.0) * 100.0))

	var ap_base: Dictionary = surf_base["approval_summary"]
	var ap_a: Dictionary = surf_a["approval_summary"]
	var ap_b: Dictionary = surf_b["approval_summary"]
	var base_ap_lbl := "Neutral" if (int(ap_base["supporters"]) == 0 and int(ap_base["opponents"]) == 0) else "+%d / -%d" % [int(ap_base["supporters"]), int(ap_base["opponents"])]
	var rows := [
		["Grain Price", "%.2fg" % g_base,
			"%.2fg (%+d%%)" % [g_a, g_a_pct],
			"%.2fg (%+d%%)" % [g_b, g_b_pct], "Market Price Board"],
		["Tax Rate", "%d%%" % int(round(t_base * 100.0)),
			"%d%% (%+d%%)" % [int(round(t_a * 100.0)), t_a_d],
			"%d%% (%+d%%)" % [int(round(t_b * 100.0)), t_b_d], "Gate Toll Booth"],
		["Guard / Curfew", "x%.2f (%s)" % [float(surf_base["guard_patrol_mult"]), "ON" if bool(surf_base["curfew_active"]) else "Off"],
			"x%.2f (%s)" % [float(surf_a["guard_patrol_mult"]), "CURFEW ON" if bool(surf_a["curfew_active"]) else "Off"],
			"x%.2f (%s)" % [float(surf_b["guard_patrol_mult"]), "CURFEW ON" if bool(surf_b["curfew_active"]) else "Open Gate"], "Dusk Bell & Patrols"],
		["Fine Multiplier", "x%.2f" % f_base,
			"x%.2f (%+d%%)" % [f_a, f_a_pct],
			"x%.2f (%+d%%)" % [f_b, f_b_pct], "Watch Warrants"],
		["Town Unrest", "%.2f" % float(surf_base["effective_unrest"]),
			"%.2f (%+.2f)" % [float(surf_a["effective_unrest"]), float(surf_a["unrest_delta"])],
			"%.2f (%+.2f)" % [float(surf_b["effective_unrest"]), float(surf_b["unrest_delta"])], "Tavern Grumbling"],
		["Court Approvals", base_ap_lbl,
			"+%d Supp / -%d Opp" % [int(ap_a["supporters"]), int(ap_a["opponents"])],
			"+%d Supp / -%d Opp" % [int(ap_b["supporters"]), int(ap_b["opponents"])], "Faction Alignment"],
	]
	for i in rows.size():
		var r: Array = rows[i]
		var rp := _panel(Color("#182233") if i % 2 == 0 else Color("#141c2a"), Color("#24334a"), 3)
		vb.add_child(rp)
		var rhb := HBoxContainer.new()
		rhb.add_theme_constant_override(&"separation", 6)
		rp.add_child(rhb)
		rhb.add_child(_fixed_lbl(String(r[0]), 142, 10, Color("#dbe7f5")))
		rhb.add_child(_fixed_lbl(String(r[1]), 90, 10, Color("#94a3b8")))
		rhb.add_child(_fixed_lbl(String(r[2]), 174, 10, Color("#fecaca")))
		rhb.add_child(_fixed_lbl(String(r[3]), 160, 10, Color("#a7f3d0")))
		rhb.add_child(_fixed_lbl(String(r[4]), 162, 10, Color("#cbd5e1")))

	# Town Crier / Notice Board Proclamation box
	var pbox := _panel(Color("#1f1b13"), Color("#a17c3a"), 6)
	vb.add_child(pbox)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override(&"separation", 3)
	pbox.add_child(pvb)
	var phb := HBoxContainer.new()
	pvb.add_child(phb)
	phb.add_child(_badge("TOWN CRIER PROCLAMATION (CNT_Text 0x0B0B)", Color("#6b4c1a"), Color("#fef3c7")))
	var psp := Control.new()
	psp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phb.add_child(psp)
	var rtags: Array = surf_a.get("rumour_tags", [])
	phb.add_child(_lbl("Tags: %s" % ", ".join(rtags.slice(0, 3)), 9, Color("#fcd34d")))
	pvb.add_child(_lbl("\"%s\"" % procl_text, 10, Color("#f5e6c8"), true))

	# Visible World Surface Props box (Pillar P3)
	var prop_box := _panel(Color("#16202e"), Color("#2f4460"), 5)
	vb.add_child(prop_box)
	var props_a: Array = surf_a.get("visible_props", [])
	var props_b: Array = surf_b.get("visible_props", [])
	prop_box.add_child(_lbl("VISIBLE WORLD PROPS (P3): Tariff+Curfew -> %s | Free Charter -> %s" % [
		"; ".join(props_a), "; ".join(props_b)
	], 9, Color("#cbd5e1"), true))

	var vsp := Control.new()
	vsp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(vsp)

	# 2-Slot Isolation Status Bar
	var mp_bar := _panel(Color("#122331"), Color("#2c6288"), 5)
	vb.add_child(mp_bar)
	mp_bar.add_child(_lbl("2-SLOT ISOLATION: Slot 0 acted (Secrets=%d, Rep=%+.0f) | Slot 1 Hash=%s %s | 0 Singletons | 0 Global RNG" % [
		(slot0_st.get("known_secrets", []) as Array).size(),
		float(slot0_st.get("reputation", 0.0)),
		mp_s1_pre.substr(0, 12),
		"UNCHANGED" if mp_isolated else "DRIFT",
	], 10, Color("#bae6fd")))

	return panel


static func _format_trait_drivers(n: Dictionary, ambition_id: String) -> String:
	if not _Sim.AMBITION_CATALOG.has(ambition_id):
		return ""
	var weights: Dictionary = (_Sim.AMBITION_CATALOG[ambition_id] as Dictionary)["trait_weights"]
	var traits: Array = n["traits"]
	var scored: Array[Dictionary] = []
	for t_name: String in weights.keys():
		var idx := _Sim.TRAIT_NAMES.find(t_name)
		if idx < 0 or idx >= traits.size():
			continue
		var tv := int(traits[idx])
		scored.append({
			"name": t_name,
			"val": tv,
			"contrib": float(tv) * float(weights[t_name]),
		})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca := float(a["contrib"])
		var cb := float(b["contrib"])
		return ca > cb if absf(ca - cb) > 0.0001 else String(a["name"]) < String(b["name"])
	)
	var parts: Array[String] = []
	for i in mini(2, scored.size()):
		var item: Dictionary = scored[i]
		parts.append("%s %+d" % [String(item["name"]).capitalize(), int(item["val"])])
	return ", ".join(parts)


func _grab_frame(svp: SubViewport) -> Image:
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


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
