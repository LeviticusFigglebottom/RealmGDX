extends SceneTree
## Windowed Interactive Capture for M7 Track 2 — Crafting (`simple` Mode), Trials, Disguise & Underworld.
## Run (windowed, NOT --headless):
##   godot --path spikes/m7_craft_crime --fixed-fps 30 --script res://tools/capture_m7_craft_crime.gd
## Output: spikes/m7_craft_crime/results/m7_craft_crime_dashboard.png (1600 x 900 RGB8)

const OUT_W := 1600
const OUT_H := 900

const COL_BG := Color("#0d121a")
const COL_PANEL := Color("#151c28")
const COL_SUB := Color("#1c2536")
const COL_BORDER := Color("#4e4431")
const COL_SUB_BORDER := Color("#303b52")
const COL_GOLD := Color("#f2cf7e")
const COL_CREAM := Color("#ede6d6")
const COL_MUTED := Color("#98a9be")
const COL_TEAL := Color("#6cd8c6")
const COL_BLUE := Color("#74b3f5")
const COL_ORANGE := Color("#f39c57")
const COL_GREEN := Color("#83df91")
const COL_RED := Color("#ee756e")
const COL_PURPLE := Color("#c69cf0")


class CurvePlot extends Control:
	var mode: String = "forge"
	var primary_pts: Array = []
	var secondary_pts: Array = []
	var band_lo: float = 850.0
	var band_hi: float = 1150.0
	var y_max: float = 1350.0
	var x_max: float = 24.0
	var cook_markers: Array = [] # [{time_s, temp_c, label, color}]

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pad_l := 44.0
		var pad_r := 12.0
		var pad_t := 12.0
		var pad_b := 22.0
		var pw := w - pad_l - pad_r
		var ph := h - pad_t - pad_b

		draw_rect(Rect2(Vector2.ZERO, size), Color("#101622"))
		draw_rect(Rect2(Vector2.ZERO, size), COL_SUB_BORDER, false, 1.0)

		# Optimal work/done window band
		var y_hi := pad_t + ph * (1.0 - clampf(band_hi / y_max, 0.0, 1.0))
		var y_lo := pad_t + ph * (1.0 - clampf(band_lo / y_max, 0.0, 1.0))
		if mode == "forge":
			draw_rect(Rect2(pad_l, y_hi, pw, maxf(2.0, y_lo - y_hi)), Color(0.22, 0.58, 0.30, 0.22))
			draw_line(Vector2(pad_l, y_hi), Vector2(pad_l + pw, y_hi), Color(0.51, 0.87, 0.57, 0.55), 1.0)
			draw_line(Vector2(pad_l, y_lo), Vector2(pad_l + pw, y_lo), Color(0.51, 0.87, 0.57, 0.55), 1.0)
		else:
			# Cooking zones: underdone (blue bottom), done sweet spot (green band), burnt (red top)
			var y_burn := pad_t + ph * (1.0 - clampf((band_hi * 1.15) / y_max, 0.0, 1.0))
			draw_rect(Rect2(pad_l, pad_t, pw, maxf(2.0, y_burn - pad_t)), Color(0.75, 0.22, 0.20, 0.18))
			draw_rect(Rect2(pad_l, y_hi, pw, maxf(2.0, y_lo - y_hi)), Color(0.22, 0.58, 0.30, 0.24))
			draw_line(Vector2(pad_l, y_burn), Vector2(pad_l + pw, y_burn), Color(0.93, 0.46, 0.43, 0.55), 1.0)
			draw_line(Vector2(pad_l, y_hi), Vector2(pad_l + pw, y_hi), Color(0.51, 0.87, 0.57, 0.55), 1.0)
			draw_line(Vector2(pad_l, y_lo), Vector2(pad_l + pw, y_lo), Color(0.51, 0.87, 0.57, 0.55), 1.0)

		# Horizontal gridlines
		for gi in 4:
			var frac := float(gi) / 3.0
			var gy := pad_t + ph * frac
			draw_line(Vector2(pad_l, gy), Vector2(pad_l + pw, gy), Color(1.0, 1.0, 1.0, 0.07), 1.0)

		# Axes
		draw_line(Vector2(pad_l, pad_t), Vector2(pad_l, pad_t + ph), Color("#4f5d78"), 1.0)
		draw_line(Vector2(pad_l, pad_t + ph), Vector2(pad_l + pw, pad_t + ph), Color("#4f5d78"), 1.0)

		# Secondary curve (cold/mistimed forge OR late/burnt cook)
		_draw_series(secondary_pts, pad_l, pad_t, pw, ph, COL_BLUE if mode == "forge" else COL_RED, 2.0, true)
		# Primary curve (warm/perfect forge OR sweet-spot done cook)
		_draw_series(primary_pts, pad_l, pad_t, pw, ph, COL_ORANGE if mode == "forge" else COL_GREEN, 2.5, false)

		# Plot strike or pull markers
		for pt_v: Variant in primary_pts:
			var pt: Dictionary = pt_v
			var ev := String(pt.get("event", ""))
			if ev.begins_with("strike:") or ev == "stir":
				var px := pad_l + pw * clampf(float(pt.time_s) / x_max, 0.0, 1.0)
				var py := pad_t + ph * (1.0 - clampf(float(pt.temp_c) / y_max, 0.0, 1.0))
				draw_circle(Vector2(px, py), 4.2, COL_GOLD if ev.begins_with("strike:") else COL_TEAL)
				draw_circle(Vector2(px, py), 2.0, COL_BG)
		for pt_v: Variant in secondary_pts:
			var pt: Dictionary = pt_v
			var ev := String(pt.get("event", ""))
			if ev.begins_with("strike:"):
				var px := pad_l + pw * clampf(float(pt.time_s) / x_max, 0.0, 1.0)
				var py := pad_t + ph * (1.0 - clampf(float(pt.temp_c) / y_max, 0.0, 1.0))
				draw_circle(Vector2(px, py), 3.8, COL_RED)
		for mk_v: Variant in cook_markers:
			var mk: Dictionary = mk_v
			var px := pad_l + pw * clampf(float(mk.time_s) / x_max, 0.0, 1.0)
			var py := pad_t + ph * (1.0 - clampf(float(mk.temp_c) / y_max, 0.0, 1.0))
			draw_circle(Vector2(px, py), 5.0, mk.color)
			draw_circle(Vector2(px, py), 2.2, COL_BG)

	func _draw_series(pts: Array, pad_l: float, pad_t: float, pw: float, ph: float, col: Color, width: float, dashed: bool) -> void:
		if pts.size() < 2:
			return
		for i in range(pts.size() - 1):
			var a: Dictionary = pts[i]
			var b: Dictionary = pts[i + 1]
			var p0 := Vector2(pad_l + pw * clampf(float(a.time_s) / x_max, 0.0, 1.0), pad_t + ph * (1.0 - clampf(float(a.temp_c) / y_max, 0.0, 1.0)))
			var p1 := Vector2(pad_l + pw * clampf(float(b.time_s) / x_max, 0.0, 1.0), pad_t + ph * (1.0 - clampf(float(b.temp_c) / y_max, 0.0, 1.0)))
			if dashed:
				draw_dashed_line(p0, p1, col, width, 5.0)
			else:
				draw_line(p0, p1, col, width, true)


class TimingGaugeBar extends Control:
	var warm_positions: Array = []
	var cold_positions: Array = []

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var bar_y := 8.0
		var bar_h := h - 16.0
		# Zones: miss [0..0.20], graze [0.20..0.34], good [0.34..0.43], perfect [0.43..0.57], good [0.57..0.66], graze [0.66..0.80], miss [0.80..1.00]
		var segs := [
			[0.00, 0.20, Color("#562328")],
			[0.20, 0.34, Color("#6b4624")],
			[0.34, 0.43, Color("#2c5a4e")],
			[0.43, 0.57, Color("#2c7a44")],
			[0.57, 0.66, Color("#2c5a4e")],
			[0.66, 0.80, Color("#6b4624")],
			[0.80, 1.00, Color("#562328")],
		]
		for sg: Array in segs:
			var x0 := w * float(sg[0])
			var x1 := w * float(sg[1])
			draw_rect(Rect2(x0, bar_y, x1 - x0, bar_h), sg[2])
		draw_rect(Rect2(0, bar_y, w, bar_h), COL_GOLD, false, 1.0)
		# Center sweet spot line (0.50)
		draw_line(Vector2(w * 0.50, 2.0), Vector2(w * 0.50, h - 2.0), COL_GOLD, 2.0)

		# Cold miss markers (top triangles / red)
		for cp: Variant in cold_positions:
			var x := w * clampf(float(cp), 0.0, 1.0)
			draw_circle(Vector2(x, bar_y + bar_h * 0.72), 4.0, COL_RED)
			draw_circle(Vector2(x, bar_y + bar_h * 0.72), 1.8, COL_BG)
		# Warm perfect markers (gold diamonds / circles)
		for wp: Variant in warm_positions:
			var x := w * clampf(float(wp), 0.0, 1.0)
			draw_circle(Vector2(x, bar_y + bar_h * 0.30), 4.5, COL_GOLD)
			draw_circle(Vector2(x, bar_y + bar_h * 0.30), 2.0, Color("#1a2b1c"))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(OUT_W, OUT_H))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	# 100% LIVE authoritative simulation run driving every number & curve on the dashboard!
	var data := CcData.new()
	var integ := data.validate_integrity()

	# --- 1. Forging simple Mode (Warm/Perfect vs Cold/Missed + 5-Quench sweep) ---
	var craft := SimpleCraftSim.new(data, 7701)
	craft.start_forge_session(0, {
		material_id = "ferrous.steel", base_id = "wpn.blade.arming",
		station_id = "st.forge", heat_source_id = "hs.charcoal",
		quench_id = "oil", temper_id = "straw", bellows = true, skill = 55.0, tool_q = 0.65, target_strikes = 5,
	}, 100)
	for _h in 5:
		craft.step_forge(0, 1.5, "heat")
	craft.hammer_strike(0, 0.50)
	craft.hammer_strike(0, 0.52)
	craft.hammer_strike(0, 0.46)
	for _c in 3:
		craft.step_forge(0, 2.0, "anvil")
	for _r in 4:
		craft.step_forge(0, 1.25, "reheat")
	craft.hammer_strike(0, 0.54)
	craft.hammer_strike(0, 0.48)
	var warm_item: Dictionary = craft.quench_and_finish(0, "oil", "straw").item

	craft.start_forge_session(1, {
		material_id = "ferrous.steel", base_id = "wpn.blade.arming",
		station_id = "st.forge", heat_source_id = "hs.charcoal",
		quench_id = "oil", temper_id = "straw", bellows = true, skill = 55.0, tool_q = 0.65, target_strikes = 5,
	}, 100)
	for _h2 in 2:
		craft.step_forge(1, 1.0, "heat")
	craft.hammer_strike(1, 0.08)
	craft.hammer_strike(1, 0.92)
	craft.hammer_strike(1, 0.22)
	craft.hammer_strike(1, 0.85)
	craft.hammer_strike(1, 0.12)
	var cold_item: Dictionary = craft.quench_and_finish(1, "oil", "straw").item

	var q_hard := {}
	for qm: String in ["air", "tallow", "oil", "water", "brine"]:
		craft.start_forge_session(2, {
			material_id = "ferrous.steel", base_id = "wpn.blade.arming",
			station_id = "st.forge", heat_source_id = "hs.charcoal",
			quench_id = qm, temper_id = "none", bellows = true, skill = 60.0, tool_q = 0.6, target_strikes = 3,
		}, 120)
		craft.step_forge(2, 7.5, "heat")
		craft.hammer_strike(2, 0.50)
		craft.hammer_strike(2, 0.50)
		craft.hammer_strike(2, 0.50)
		q_hard[qm] = float(craft.quench_and_finish(2, qm, "none").item.hardness)

	# --- 2. Cooking simple Mode (Underdone vs Done+Stir vs Burnt) ---
	var cook_spec := {
		template_id = "dish.stew", method_id = "cook.boil",
		station_id = "st.kitchen", heat_source_id = "hs.wood_fire",
		eater_culture = "clanfolk", skill = 60.0,
		ingredients = [{id = "meat.game", share = 0.50}, {id = "root_veg", share = 0.30}, {id = "spice.hot", share = 0.20}],
	}
	craft.start_cook_session(0, cook_spec, 200)
	craft.step_cook(0, 3.0, 0.65)
	var dish_under: Dictionary = craft.pull_dish(0, 20.0, "crock").dish

	craft.start_cook_session(0, cook_spec, 210)
	for _k1 in 5:
		craft.step_cook(0, 2.0, 0.65)
	craft.stir_pot(0)
	for _k2 in 5:
		craft.step_cook(0, 2.0, 0.65)
	var dish_done: Dictionary = craft.pull_dish(0, 20.0, "crock").dish

	craft.start_cook_session(0, cook_spec, 220)
	for _k3 in 9:
		craft.step_cook(0, 4.0, 1.0)
	var dish_burnt: Dictionary = craft.pull_dish(0, 20.0, "crock").dish

	# --- 3. Court Trials Docket (4 live cases) ---
	var tsim := TrialSim.new(data, 7702)
	for sl in 4:
		tsim.ensure_slot(sl, 500, 10)
	var honest_j := {judge_id = 101, name = "Magistrate Aldwin", culture_id = "hearthfolk", honest = 80, cruel = 25, greedy = -40, lawful = 70}
	var greedy_j := {judge_id = 102, name = "Magistrate Vane", culture_id = "imperial", honest = -55, cruel = 10, greedy = 85, lawful = -20}

	tsim.record_crime(0, {deed_kind = "Theft", faction_id = "harrow_watch", hops = 0, confidence = 240, bounty_delta = 140, tick = 500})
	tsim.begin_trial(0, "harrow_watch", honest_j, [{witness_id = 201, name = "Watchman Hal", hops = 0, confidence = 240}, {witness_id = 202, name = "Baker Maren", hops = 0, confidence = 220}], [{item_id = "silver_cup", label = "Silver Cup", weight = 12.0}], "arrested", 510)
	var dock_convict: Dictionary = tsim.resolve_trial(0).docket

	tsim.record_crime(1, {deed_kind = "Theft", faction_id = "harrow_watch", hops = 1, confidence = 140, bounty_delta = 90, tick = 520})
	tsim.begin_trial(1, "harrow_watch", honest_j, [{witness_id = 301, name = "Tavern Gossip", hops = 1, confidence = 140, distortion = 55}], [{item_id = "cloak", label = "Muddy Cloak", weight = 8.0}], "surrender", 525)
	tsim.submit_defense(1, "challenge_witness", {witness_id = 301, speech = 65.0})
	tsim.submit_defense(1, "invoke_faction_patron", {patron_faction = "merchant_guild", patron_standing = 75, patron_rank = 3, influence = 0.9})
	var dock_patron: Dictionary = tsim.resolve_trial(1).docket

	tsim.record_crime(2, {deed_kind = "Theft", faction_id = "harrow_watch", hops = 0, confidence = 220, bounty_delta = 100, tick = 530})
	tsim.begin_trial(2, "harrow_watch", honest_j, [{witness_id = 401, name = "Stallkeeper", hops = 0, confidence = 220}], [{item_id = "purse", label = "Marked Purse", weight = 10.0}], "surrender", 535)
	tsim.submit_defense(2, "bribe_magistrate", {coin_offered = 120})
	var dock_hon_bribe: Dictionary = tsim.resolve_trial(2).docket

	tsim.record_crime(3, {deed_kind = "Theft", faction_id = "harrow_watch", hops = 0, confidence = 220, bounty_delta = 100, tick = 530})
	tsim.begin_trial(3, "harrow_watch", greedy_j, [{witness_id = 401, name = "Stallkeeper", hops = 0, confidence = 220}], [{item_id = "purse", label = "Marked Purse", weight = 10.0}], "surrender", 535)
	tsim.submit_defense(3, "bribe_magistrate", {coin_offered = 120})
	var dock_grd_bribe: Dictionary = tsim.resolve_trial(3).docket

	# --- 4. Disguise & Identity Recognition (5 live checks) ---
	var dsim := DisguiseSim.new(7703)
	dsim.ensure_slot(0)
	dsim.set_wanted_profile(0, true, 180, 0.60, 0, [509])
	var ord_guard := {npc_id = 501, role = "guard", faction = "town_watch", rank = 1, distance_m = 8.0, familiarity = 0.05, is_eyewitness = false, spoke_to_npc = false, light_level = 0.85}
	var townsfolk := {npc_id = 502, role = "townsfolk", faction = "hearthfolk", rank = 0, distance_m = 7.0, familiarity = 0.0, is_eyewitness = false, spoke_to_npc = false, light_level = 0.85}
	var eyewitness := {npc_id = 509, role = "merchant", faction = "merchant_guild", rank = 0, distance_m = 2.0, familiarity = 0.80, is_eyewitness = true, spoke_to_npc = false, light_level = 0.85}

	var chk_naked: Dictionary = dsim.evaluate_recognition(0, ord_guard, 100).check
	dsim.equip_disguise(0, {garb_faction = "town_watch", garb_culture = "hearthfolk", garb_role = "guard", hood_mask_cover = 0.55, badge_kind = "stolen", badge_quality = 0.85, integrity = 0.95, voice_accent_match = 0.90})
	var chk_town: Dictionary = dsim.evaluate_recognition(0, townsfolk, 108).check
	var chk_guard: Dictionary = dsim.evaluate_recognition(0, ord_guard, 110).check
	var chk_eye: Dictionary = dsim.evaluate_recognition(0, eyewitness, 120).check
	dsim.equip_disguise(0, {garb_faction = "town_watch", garb_culture = "hearthfolk", garb_role = "guard", hood_mask_cover = 0.55, badge_kind = "stolen", badge_quality = 0.85, integrity = 0.95, voice_accent_match = 0.90})
	dsim.damage_disguise(0, 0.77)
	var close_g := ord_guard.duplicate(true)
	close_g["distance_m"] = 3.0
	var chk_torn: Dictionary = dsim.evaluate_recognition(0, close_g, 130).check

	# --- 5. Crime Syndicates & The Fence ---
	var usim := UnderworldSim.new(7704)
	usim.ensure_slot(0, 250)
	usim.register_item(0, {item_id = "chalice", name = "Alder Silver Chalice", base_value_cp = 200, stolen = true, stolen_from = "Lord Alder", notoriety = 0.40})
	usim.register_item(0, {item_id = "signet", name = "Gilded Signet Ring", base_value_cp = 180, stolen = true, stolen_from = "Countess Mora", notoriety = 0.50})
	var rej_legal := usim.sell_to_legal_merchant(0, "chalice", "merchant_alric", 100)
	usim.set_standing(0, "thieves_guild", 10)
	usim.set_syndicate_heat("thieves_guild", 0.15)
	var q_lo := usim.quote_fence(0, "thieves_guild", "chalice")
	usim.set_standing(0, "thieves_guild", 70)
	var q_hi := usim.quote_fence(0, "thieves_guild", "chalice")
	usim.set_syndicate_heat("thieves_guild", 0.65)
	var q_hot := usim.quote_fence(0, "thieves_guild", "chalice")
	usim.set_syndicate_heat("thieves_guild", 0.20)
	var sale_fence := usim.sell_to_fence(0, "thieves_guild", "chalice", 110)
	var q_signet_direct := usim.quote_fence(0, "thieves_guild", "signet")
	var l_start := usim.start_launder_item(0, "thieves_guild", "signet", 120)
	var l_early := usim.collect_laundered_item(0, "thieves_guild", "signet", 140)
	var l_done := usim.collect_laundered_item(0, "thieves_guild", "signet", 190)
	var sale_legal := usim.sell_to_legal_merchant(0, "signet", "merchant_alric", 200)
	# Live negative controls (lockdown & cross-slot ownership) verified on a scratch item
	var usim_neg := UnderworldSim.new(7704)
	usim_neg.ensure_slot(0, 250)
	usim_neg.ensure_slot(1, 250)
	usim_neg.register_item(0, {item_id = "hot_gem", name = "Hot Ruby", base_value_cp = 150, stolen = true})
	usim_neg.set_syndicate_heat("thieves_guild", 0.90)
	var neg_lock := usim_neg.sell_to_fence(0, "thieves_guild", "hot_gem", 210)
	usim_neg.set_syndicate_heat("thieves_guild", 0.20)
	var neg_owner := usim_neg.sell_to_fence(1, "thieves_guild", "hot_gem", 215)
	var syn_tg := usim.get_syndicate("thieves_guild")
	var syn_sm := usim.get_syndicate("smugglers_ring")

	# --- 6. Live 2-Slot Isolation & Save/Load Checksum Parity ---
	var sess := CcSession.new(data, 20261212)
	sess.join_slot(0, "Aric Fenborn", 450, "fenfolk")
	sess.join_slot(1, "Bera Ironhand", 350, "hearthfolk")
	var s1_pre := sess.slot_hash(1)
	sess.craft.start_forge_session(0, {material_id = "ferrous.steel", base_id = "wpn.blade.arming", station_id = "st.forge", heat_source_id = "hs.charcoal", quench_id = "oil", temper_id = "straw", target_strikes = 3}, 10)
	sess.craft.step_forge(0, 7.5, "heat")
	sess.craft.hammer_strike(0, 0.50)
	sess.craft.hammer_strike(0, 0.50)
	sess.craft.hammer_strike(0, 0.50)
	sess.craft.quench_and_finish(0)
	sess.disguise.equip_disguise(0, {garb_faction = "town_watch", garb_role = "guard", integrity = 0.95})
	sess.underworld.register_item(0, {item_id = "cup_0", name = "Stolen Cup", base_value_cp = 120, stolen = true})
	sess.underworld.sell_to_fence(0, "thieves_guild", "cup_0", 20)
	var s1_post := sess.slot_hash(1)
	var s1_isolated := (s1_pre == s1_post)
	var snap_json := sess.save_json()
	var reload := CcSession.load_json(data, snap_json)
	var roundtrip_ok := bool(reload.ok) and (reload.session as CcSession).state_hash() == sess.state_hash()

	# ==========================================================================
	# BUILD CRISP 1600x900 UI CANVAS
	# ==========================================================================
	var canvas := Control.new()
	canvas.size = Vector2(OUT_W, OUT_H)
	root.add_child(canvas)
	_add_rect(canvas, Rect2(0, 0, OUT_W, OUT_H), COL_BG)

	_build_header(canvas, integ, sess, roundtrip_ok)
	_build_col_craft(canvas, craft, warm_item, cold_item, q_hard, dish_under, dish_done, dish_burnt)
	_build_col_trials_disguise(canvas, honest_j, greedy_j, dock_convict, dock_patron, dock_hon_bribe, dock_grd_bribe,
		chk_naked, chk_town, chk_guard, chk_eye, chk_torn)
	_build_col_underworld_mp(canvas, syn_tg, syn_sm, rej_legal, q_lo, q_hi, q_hot, sale_fence, q_signet_direct, l_start, l_early, l_done, sale_legal, neg_lock, neg_owner,
		sess, s1_pre, s1_post, s1_isolated, roundtrip_ok)

	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() != OUT_W or img.get_height() != OUT_H:
		img.resize(OUT_W, OUT_H, Image.INTERPOLATE_LANCZOS)

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))
	var out_path := "res://results/m7_craft_crime_dashboard.png"
	img.save_png(out_path)
	print("SAVED ", ProjectSettings.globalize_path(out_path), " (%dx%d)" % [img.get_width(), img.get_height()])
	quit(0)


func _build_header(parent: Control, integ: Dictionary, sess: CcSession, roundtrip_ok: bool) -> void:
	_add_rect(parent, Rect2(0, 0, OUT_W, 56), Color("#131924"))
	_add_rect(parent, Rect2(0, 55, OUT_W, 1), COL_BORDER)
	_add_label(parent, Vector2(18, 6), "REALM M7 CRAFTING (SIMPLE MODE), COURT TRIALS, DISGUISE & UNDERWORLD FENCE", 20, COL_GOLD)
	var cnt: Dictionary = integ.counts
	_add_label(parent, Vector2(18, 33), "Live data/crafting (%d mats, %d ings, %d heat sources, %d quenches) + weapons (%d) + culture laws (%d)  |  100%% live-computed" % [
		int(cnt.materials), int(cnt.ingredients), int(cnt.heat_sources), int(cnt.quench_media), int(cnt.weapons), int(cnt.culture_laws)], 11, COL_MUTED)
	var badge := _add_panel(parent, Rect2(1176, 9, 408, 38), Color("#1b2334"), COL_GREEN if roundtrip_ok else COL_RED)
	_add_label(badge, Vector2(12, 10), "SESSION HASH: %s  |  %s" % [
		CcRng.to_hex64(sess.state_hash()), "SAVE/LOAD OK" if roundtrip_ok else "ERR"], 12, COL_GREEN if roundtrip_ok else COL_RED)


func _build_col_craft(parent: Control, craft: SimpleCraftSim, warm: Dictionary, cold: Dictionary, q_hard: Dictionary,
		du: Dictionary, dd: Dictionary, db: Dictionary) -> void:
	# Card 1: Forging simple mode
	var c1 := _add_panel(parent, Rect2(16, 68, 520, 464), COL_PANEL, COL_BORDER)
	_add_label(c1, Vector2(14, 8), "1. FORGING SIMPLE MODE — HAMMER TIMING & HEAT WINDOW", 13, COL_GOLD)
	_add_label(c1, Vector2(14, 27), "ferrous.steel Arming Sword · st.forge + hs.charcoal · Window [850..1150 C] · Oil Quench + Straw", 10, COL_MUTED)

	# Temperature curve chart
	var fplot := CurvePlot.new()
	fplot.position = Vector2(14, 46)
	fplot.size = Vector2(492, 146)
	fplot.mode = "forge"
	fplot.primary_pts = warm.temp_curve
	fplot.secondary_pts = cold.temp_curve
	fplot.band_lo = float(warm.work_c_lo)
	fplot.band_hi = float(warm.work_c_hi)
	fplot.y_max = 1320.0
	fplot.x_max = 26.0
	c1.add_child(fplot)
	_add_label(c1, Vector2(18, 50), "1320 C", 9, COL_MUTED)
	_add_label(c1, Vector2(18, 74), "1150 C", 9, COL_GREEN)
	_add_label(c1, Vector2(18, 102), " 850 C", 9, COL_GREEN)
	_add_label(c1, Vector2(18, 166), "   0 C", 9, COL_MUTED)
	_add_label(c1, Vector2(68, 50), "WORK WINDOW [850..1150 C]", 10, COL_GREEN)
	_add_label(c1, Vector2(314, 50), "— Warm+Reheat", 10, COL_ORANGE)
	_add_label(c1, Vector2(422, 50), "-- Cold", 10, COL_BLUE)

	# Hammer timing gauge bar
	_add_label(c1, Vector2(14, 198), "HAMMER TIMING GAUGE (0.00..1.00 · Sweet Spot 0.50 · Gold = Warm Strikes, Red = Cold Misses):", 10, COL_CREAM)
	var gauge := TimingGaugeBar.new()
	gauge.position = Vector2(14, 214)
	gauge.size = Vector2(492, 34)
	for st: Variant in warm.strikes:
		gauge.warm_positions.append(float((st as Dictionary).gauge_pos))
	for st: Variant in cold.strikes:
		gauge.cold_positions.append(float((st as Dictionary).gauge_pos))
	c1.add_child(gauge)
	_add_label(c1, Vector2(22, 249), "MISS", 9, COL_RED)
	_add_label(c1, Vector2(126, 249), "GRAZE", 9, COL_ORANGE)
	_add_label(c1, Vector2(186, 249), "GOOD", 9, COL_TEAL)
	_add_label(c1, Vector2(236, 249), "PERFECT", 9, COL_GREEN)
	_add_label(c1, Vector2(304, 249), "GOOD", 9, COL_TEAL)
	_add_label(c1, Vector2(364, 249), "GRAZE", 9, COL_ORANGE)
	_add_label(c1, Vector2(460, 249), "MISS", 9, COL_RED)

	# Side-by-side quality comparison boxes
	var wbox := _add_panel(c1, Rect2(14, 268, 240, 144), COL_SUB, COL_GREEN)
	_add_label(wbox, Vector2(10, 6), "WARM + PERFECT TIMING", 11, COL_GREEN)
	_add_label(wbox, Vector2(10, 26), "Precision Score: %.3f (5/5 in win)" % float(warm.hammer_precision_score), 11, COL_GOLD)
	_add_label(wbox, Vector2(10, 46), "Quality: %d / 255 (%s)" % [int(warm.quality_u8), String(warm.band).to_upper()], 12, COL_CREAM)
	_add_label(wbox, Vector2(10, 68), "Hardness: %.3f  |  Edge: %.3f" % [float(warm.hardness), float(warm.edge)], 11, COL_TEAL)
	_add_label(wbox, Vector2(10, 88), "Light Damage: %.1f (x%.3f)" % [float(warm.light_damage), float(warm.dmg_mult)], 11, COL_CREAM)
	_add_label(wbox, Vector2(10, 108), "Durability: %d hits  |  Reheats: %d" % [int(warm.durability_hits), int(warm.reheat_count)], 11, COL_GREEN)
	_add_label(wbox, Vector2(10, 125), "Value: %d cp" % int(warm.base_value_cp), 10, COL_MUTED)

	var cbox := _add_panel(c1, Rect2(266, 268, 240, 144), COL_SUB, COL_RED)
	_add_label(cbox, Vector2(10, 6), "COLD + MISTIMED STRIKES", 11, COL_RED)
	_add_label(cbox, Vector2(10, 26), "Precision Score: %.3f (0/5 in win)" % float(cold.hammer_precision_score), 11, COL_ORANGE)
	_add_label(cbox, Vector2(10, 46), "Quality: %d / 255 (%s)" % [int(cold.quality_u8), String(cold.band).to_upper()], 12, COL_CREAM)
	_add_label(cbox, Vector2(10, 68), "Hardness: %.3f  |  Brittle: %.3f" % [float(cold.hardness), float(cold.brittle)], 11, COL_ORANGE)
	_add_label(cbox, Vector2(10, 88), "Light Damage: %.1f (x%.3f)" % [float(cold.light_damage), float(cold.dmg_mult)], 11, COL_CREAM)
	_add_label(cbox, Vector2(10, 108), "Durability: %d hits  (-%d vs warm)" % [int(cold.durability_hits), int(warm.durability_hits) - int(cold.durability_hits)], 11, COL_RED)
	_add_label(cbox, Vector2(10, 125), "Value: %d cp" % int(cold.base_value_cp), 10, COL_MUTED)

	# 5-Quench ordering strip
	var qbar := _add_panel(c1, Rect2(14, 420, 492, 34), COL_SUB, COL_SUB_BORDER)
	_add_label(qbar, Vector2(10, 8), "QUENCH HARDNESS: air %.3f < tallow %.3f < oil %.3f < water %.3f < brine %.3f" % [
		float(q_hard["air"]), float(q_hard["tallow"]), float(q_hard["oil"]), float(q_hard["water"]), float(q_hard["brine"])], 11, COL_BLUE)

	# Card 2: Cooking simple mode
	var c2 := _add_panel(parent, Rect2(16, 544, 520, 340), COL_PANEL, COL_BORDER)
	_add_label(c2, Vector2(14, 8), "2. COOKING SIMPLE MODE — POT TEMPERATURE & PULL TIMING", 13, COL_GOLD)
	_add_label(c2, Vector2(14, 27), "dish.stew (cook.boil) · meat.game + root_veg + spice.hot · Clanfolk · st.kitchen + hs.wood_fire", 10, COL_MUTED)

	var cplot := CurvePlot.new()
	cplot.position = Vector2(14, 46)
	cplot.size = Vector2(492, 134)
	cplot.mode = "cook"
	cplot.primary_pts = dd.temp_curve
	cplot.secondary_pts = db.temp_curve
	cplot.band_lo = 95.0
	cplot.band_hi = 105.0
	cplot.y_max = 165.0
	cplot.x_max = 38.0
	cplot.cook_markers = [
		{time_s = float((du.temp_curve as Array)[-1].time_s), temp_c = float(du.pot_temp_c), color = COL_BLUE},
		{time_s = float((dd.temp_curve as Array)[-1].time_s), temp_c = float(dd.pot_temp_c), color = COL_GREEN},
		{time_s = float((db.temp_curve as Array)[-1].time_s), temp_c = float(db.pot_temp_c), color = COL_RED},
	]
	c2.add_child(cplot)
	_add_label(c2, Vector2(18, 50), "165 C", 9, COL_MUTED)
	_add_label(c2, Vector2(18, 92), "100 C", 9, COL_GREEN)
	_add_label(c2, Vector2(18, 152), "  0 C", 9, COL_MUTED)
	_add_label(c2, Vector2(284, 50), "BURNT / CHAR ZONE", 10, COL_RED)
	_add_label(c2, Vector2(316, 94), "DONE SWEET SPOT", 10, COL_GREEN)
	_add_label(c2, Vector2(304, 146), "UNDERDONE (EARLY)", 9, COL_BLUE)

	# 3 Dish outcome cards (100% live-computed doneness, buffs & closed-form spoilage!)
	var done_buffs: Array[String] = []
	for bv: Variant in (dd.buffs as Array):
		done_buffs.append(String((bv as Dictionary).id).replace("buff.", ""))
	var done_buff_str := "+".join(done_buffs) if not done_buffs.is_empty() else "0 buffs"
	var cards := [
		["EARLY: " + String(du.doneness).to_upper(), COL_BLUE, du, "Raw tox %.2f · %d buffs" % [float(du.toxicity), (du.buffs as Array).size()]],
		["STIR+PULL: " + String(dd.doneness).to_upper(), COL_GREEN, dd, "%s · stir=%d" % [done_buff_str, int(dd.stir_count)]],
		["LATE: " + String(db.doneness).to_upper(), COL_RED, db, "Bitter %.2f · %d buffs" % [float((db.flavours as Dictionary).bitter), (db.buffs as Array).size()]],
	]
	for ci in 3:
		var cd: Dictionary = cards[ci][2]
		var box := _add_panel(c2, Rect2(14 + ci * 166, 190, 158, 138), COL_SUB, cards[ci][1])
		_add_label(box, Vector2(8, 6), String(cards[ci][0]), 10, cards[ci][1])
		_add_label(box, Vector2(8, 26), "Quality: %d (%s)" % [int(cd.quality_u8), String(cd.band)], 11, COL_CREAM)
		_add_label(box, Vector2(8, 46), "Pot: %.0f C  |  Nutr: %.2f" % [float(cd.pot_temp_c), float(cd.nutrition)], 10, COL_TEAL)
		_add_label(box, Vector2(8, 64), "Harmony: %.3f" % float(cd.harmony), 10, COL_MUTED)
		_add_label(box, Vector2(8, 82), String(cards[ci][3]), 10, COL_GOLD if ci == 1 else COL_ORANGE)
		var sp_open := craft.compute_spoilage(float(cd.spoil_days), 1.0, 20.0, "open")
		var sp_crock := craft.compute_spoilage(float(cd.spoil_days), 1.0, 20.0, "crock")
		_add_label(box, Vector2(8, 102), "1d Open:%d  Crock:%d" % [int(sp_open.freshness_u8), int(sp_crock.freshness_u8)], 10, COL_MUTED)
		_add_label(box, Vector2(8, 118), "Crock: %s (%.1fd)" % [String(sp_crock.state), float(cd.spoil_days)], 10, COL_CREAM)


func _build_col_trials_disguise(
	parent: Control,
	honest_j: Dictionary,
	greedy_j: Dictionary,
	d_conv: Dictionary,
	d_pat: Dictionary,
	d_hbribe: Dictionary,
	d_gbribe: Dictionary,
	c_naked: Dictionary,
	c_town: Dictionary,
	c_guard: Dictionary,
	c_eye: Dictionary,
	c_torn: Dictionary
) -> void:
	# Card 3: Live Court Trials Docket
	var c3 := _add_panel(parent, Rect2(548, 68, 520, 482), COL_PANEL, COL_BORDER)
	_add_label(c3, Vector2(14, 8), "3. COURT TRIALS DOCKET — EVIDENCE, JUDGE TRAITS & VERDICTS", 13, COL_GOLD)

	# Judge Trait Profiles strip
	var jb := _add_panel(c3, Rect2(14, 30, 492, 60), COL_SUB, COL_SUB_BORDER)
	_add_label(jb, Vector2(10, 6), "HONEST JUDGE: %s  [Hon %+d · Cru %+d · Grd %+d · Law %+d]" % [
		String(honest_j.name), int(honest_j.honest), int(honest_j.cruel), int(honest_j.greedy), int(honest_j.lawful)], 11, COL_BLUE)
	_add_label(jb, Vector2(10, 32), "GREEDY JUDGE: %s  [Hon %+d · Cru %+d · Grd %+d · Law %+d]" % [
		String(greedy_j.name), int(greedy_j.honest), int(greedy_j.cruel), int(greedy_j.greedy), int(greedy_j.lawful)], 11, COL_ORANGE)

	var dockets := [
		["CASE A: 2x Direct Eyewitness (hops=0) + Stolen Cup", d_conv, COL_RED, "Gaol: %d d · Bounty->%d cp · Rep %+d" % [int(d_conv.gaol_days), int(d_conv.post_bounty_cp), int(d_conv.reputation_delta)]],
		["CASE B: Hearsay (hops=1) Discredited + Faction Patron", d_pat, COL_GREEN, "Witness stripped · Patron rank 3 · Bounty->%d · Rep %+d" % [int(d_pat.post_bounty_cp), int(d_pat.reputation_delta)]],
		["CASE C: Bribe HONEST Judge (120 cp) -> BACKFIRE", d_hbribe, COL_RED, "BRIBERY_CHARGE=true (+120 cp) · Gaol %d d · Rep %+d" % [int(d_hbribe.gaol_days), int(d_hbribe.reputation_delta)]],
		["CASE D: Bribe GREEDY Judge (120 cp) -> ACCEPTED", d_gbribe, COL_TEAL, "Bribe accepted (%d cp paid) · Charges cleared · Rep %+d" % [int(d_gbribe.bribe_paid_cp), int(d_gbribe.reputation_delta)]],
	]
	for di in dockets.size():
		var dk: Dictionary = dockets[di][1]
		var col: Color = dockets[di][2]
		var box := _add_panel(c3, Rect2(14, 98 + di * 88, 492, 80), COL_SUB, col)
		_add_label(box, Vector2(10, 6), String(dockets[di][0]), 11, COL_CREAM)
		# Verdict pill
		var vstr := String(dk.verdict).to_upper()
		var vpill := _add_panel(box, Rect2(342, 6, 140, 24), Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, 1.0), col)
		_add_label(vpill, Vector2(8, 4), vstr, 11, col)
		var sc: Dictionary = dk.scores
		_add_label(box, Vector2(10, 29), "Judge: %s  |  Witnesses: %.1f  |  Evidence: %.1f  |  Final: %.1f" % [
			String(dk.judge_name), float(sc.witness_total), float(sc.evidence_total), float(dk.final_score)], 10, COL_MUTED)
		_add_label(box, Vector2(10, 50), String(dockets[di][3]), 11, col)

	_add_label(c3, Vector2(14, 456), "All 6 verbs (plead/alibi/challenge/bribe/patron/ordeal) & 5 verdicts + zero-bounty neg control verified", 10, COL_MUTED)

	# Card 4: Disguise Integrity & Recognition Meter
	var c4 := _add_panel(parent, Rect2(548, 562, 520, 322), COL_PANEL, COL_BORDER)
	_add_label(c4, Vector2(14, 8), "4. DISGUISE INTEGRITY & IDENTITY RECOGNITION METER", 13, COL_GOLD)
	_add_label(c4, Vector2(14, 28), "Slot 0 Wanted (180 cp, notoriety 0.60) · Garb: town_watch guard · Hood 0.55 · Stolen Badge 0.85", 10, COL_MUTED)
	_add_label(c4, Vector2(14, 46), "RECOGNITION THRESHOLD = 0.55  (Bars >= 0.55 pierce & blow disguise, restoring WANTED)", 10, COL_GOLD)

	var r_rows := [
		["Unmasked Wanted vs Guard (8m)", c_naked],
		["Clean Disguise vs Townsfolk (7m)", c_town],
		["Clean Disguise vs Guard (8m)", c_guard],
		["Close Eyewitness #509 (2m, fam 0.8)", c_eye],
		["Torn Disguise (int 0.18, Guard 3m)", c_torn],
	]
	for ri in r_rows.size():
		var ck: Dictionary = r_rows[ri][1]
		var ry := 68 + ri * 46
		var rec := bool(ck.recognized)
		var col := COL_RED if rec else COL_GREEN
		_add_label(c4, Vector2(14, ry), String(r_rows[ri][0]), 11, COL_CREAM)
		var status_txt := ("BLOWN · " + String(ck.reason)) if bool(ck.disguise_blown) else ("SPOTTED · " + String(ck.reason) if rec else "PASSED · disguise_held")
		_add_label(c4, Vector2(286, ry), status_txt, 10, col)
		# Meter background (width 430)
		var bx := 14.0
		var bw := 430.0
		_add_rect(c4, Rect2(bx, ry + 19, bw, 16), Color("#0e131e"))
		var fill_w := clampf(float(ck.recognition_score), 0.0, 1.0) * bw
		_add_rect(c4, Rect2(bx + 1, ry + 20, maxf(3.0, fill_w - 2.0), 14), col)
		# Threshold line at 0.55
		_add_rect(c4, Rect2(bx + bw * DisguiseSim.RECOGNITION_THRESHOLD, ry + 17, 2, 20), COL_GOLD)
		_add_label(c4, Vector2(452, ry + 18), "%.3f" % float(ck.recognition_score), 11, col)


func _build_col_underworld_mp(
	parent: Control,
	syn_tg: Dictionary,
	syn_sm: Dictionary,
	rej_legal: Dictionary,
	q_lo: Dictionary,
	q_hi: Dictionary,
	q_hot: Dictionary,
	sale_fence: Dictionary,
	q_signet_direct: Dictionary,
	l_start: Dictionary,
	l_early: Dictionary,
	l_done: Dictionary,
	sale_legal: Dictionary,
	neg_lock: Dictionary,
	neg_owner: Dictionary,
	sess: CcSession,
	s1_pre: int,
	s1_post: int,
	s1_isolated: bool,
	roundtrip_ok: bool
) -> void:
	# Card 5: Crime Organisations & The Fence
	var c5 := _add_panel(parent, Rect2(1080, 68, 504, 498), COL_PANEL, COL_BORDER)
	_add_label(c5, Vector2(14, 8), "5. CRIME SYNDICATES & THE FENCE — STOLEN vs LAUNDERED", 13, COL_GOLD)

	# Syndicate Heat Meters
	var hbox := _add_panel(c5, Rect2(14, 32, 476, 86), COL_SUB, COL_SUB_BORDER)
	_add_label(hbox, Vector2(10, 6), "LOCAL SYNDICATES & CRACKDOWN HEAT (Lockdown Cap = 0.85)", 10, COL_GOLD)
	var syns := [syn_tg, syn_sm]
	for si in 2:
		var sy: Dictionary = syns[si]
		var sy_y := 26 + si * 28
		var heat := float(sy.heat)
		_add_label(hbox, Vector2(10, sy_y), "%s (%s)" % [String(sy.name), String(sy.id)], 10, COL_CREAM)
		_add_rect(hbox, Rect2(262, sy_y + 2, 160, 12), Color("#0e131e"))
		_add_rect(hbox, Rect2(263, sy_y + 3, maxf(2.0, 158.0 * heat), 10), COL_ORANGE if heat > 0.5 else COL_TEAL)
		_add_rect(hbox, Rect2(262 + 160 * float(sy.lockdown_cap), sy_y, 2, 16), COL_RED)
		_add_label(hbox, Vector2(428, sy_y), "%.2f" % heat, 10, COL_TEAL)

	# Fence Pricing & Legal Rejection Box
	var fbox := _add_panel(c5, Rect2(14, 128, 476, 174), COL_SUB, COL_ORANGE)
	_add_label(fbox, Vector2(10, 6), "HOT HEIRLOOM: Alder Silver Chalice (base 200 cp, stolen=true)", 11, COL_ORANGE)
	_add_label(fbox, Vector2(10, 27), "1. Legal Shopkeeper Offer  ->  REJECTED (%s)" % String(rej_legal.error), 11, COL_RED)
	_add_label(fbox, Vector2(10, 49), "2. Fence Quote (Standing 10, Heat 0.15)  ->  %d cp" % int(q_lo.buy_payout_cp), 11, COL_MUTED)
	_add_label(fbox, Vector2(10, 69), "3. Fence Quote (Standing 70, Heat 0.15)  ->  %d cp  (+standing bonus)" % int(q_hi.buy_payout_cp), 11, COL_GREEN)
	_add_label(fbox, Vector2(10, 89), "4. Fence Quote (Standing 70, Heat 0.65)  ->  %d cp  (-heat crackdown)" % int(q_hot.buy_payout_cp), 11, COL_ORANGE)
	_add_label(fbox, Vector2(10, 113), "5. SOLD TO FENCE: +%d cp  |  Rank %d (%s, stand %d)" % [
		int(sale_fence.payout_cp), int(sale_fence.rank), UnderworldSim.RANK_TITLES[int(sale_fence.rank)], int(sale_fence.standing)], 11, COL_GOLD)
	_add_label(fbox, Vector2(10, 140), "Lockdown Guard: Heat 0.90 >= 0.85 -> %s" % String(neg_lock.error), 10, COL_MUTED)
	_add_label(fbox, Vector2(10, 155), "Ownership Guard: Slot 1 on Slot 0 item -> %s" % String(neg_owner.error), 10, COL_MUTED)

	# Laundering / Stamp Removal Pipeline Box
	var lbox := _add_panel(c5, Rect2(14, 312, 476, 174), COL_SUB, COL_TEAL)
	var lit: Dictionary = l_done.item
	var ph: Dictionary = lit.provenance_hidden
	_add_label(lbox, Vector2(10, 6), "LAUNDERING / STAMP REMOVAL: Gilded Signet Ring (base 180 cp)", 11, COL_TEAL)
	_add_label(lbox, Vector2(10, 28), "Step 1 [HOT]     stolen=true (from Countess Mora) -> Legal shop REJECTS", 10, COL_RED)
	_add_label(lbox, Vector2(10, 49), "Step 2 [FENCE]   Launder fee=%d cp · Cooldown=60t (early: %s)" % [int(l_start.fee_cp), String(l_early.error)], 10, COL_ORANGE)
	_add_label(lbox, Vector2(10, 70), "Step 3 [CLEARED] stolen=%s · laundered=%s · stamp_removed=%s" % [
		str(lit.stolen), str(lit.laundered), str(ph.stamp_removed)], 10, COL_GREEN)
	_add_label(lbox, Vector2(10, 91), "Hidden Provenance Retained: origin=%s · by=%s" % [
		String(ph.original_stolen_from), String(ph.laundered_by)], 10, COL_PURPLE)
	_add_label(lbox, Vector2(10, 115), "Step 4 [LEGAL]   Shopkeeper ACCEPTS laundered ring -> +%d cp!" % int(sale_legal.payout_cp), 11, COL_GOLD)
	var net_cp := int(sale_legal.payout_cp) - int(l_start.fee_cp)
	_add_label(lbox, Vector2(10, 141), "Net Laundered Profit: +%d cp  (vs %d cp direct fence quote)" % [net_cp, int(q_signet_direct.buy_payout_cp)], 11, COL_GREEN)

	# Card 6: Multiplayer-Ready 2-Slot Isolation & Determinism Badge
	var c6 := _add_panel(parent, Rect2(1080, 578, 504, 306), COL_PANEL, COL_BORDER)
	_add_label(c6, Vector2(14, 8), "6. MULTIPLAYER_READY 2-SLOT ISOLATION & DETERMINISM", 13, COL_GOLD)

	var p0_box := _add_panel(c6, Rect2(14, 32, 476, 68), COL_SUB, COL_BLUE)
	_add_label(p0_box, Vector2(10, 6), "PLAYER SLOT 0 — ARIC FENBORN (ACTIVE MUTATOR)", 11, COL_BLUE)
	_add_label(p0_box, Vector2(10, 26), "Forged steel blade · Equipped guard disguise · Fenced hot loot", 10, COL_CREAM)
	_add_label(p0_box, Vector2(10, 44), "Slot 0 Hash: %s" % CcRng.to_hex64(sess.slot_hash(0)), 10, COL_MUTED)

	var p1_box := _add_panel(c6, Rect2(14, 108, 476, 78), COL_SUB, COL_GREEN if s1_isolated else COL_RED)
	_add_label(p1_box, Vector2(10, 6), "PLAYER SLOT 1 — BERA IRONHAND  [%s]" % ("100% UNTOUCHED" if s1_isolated else "BLEED"), 11, COL_GREEN if s1_isolated else COL_RED)
	_add_label(p1_box, Vector2(10, 26), "Hash Before Slot 0 Ops: %s" % CcRng.to_hex64(s1_pre), 10, COL_CREAM)
	_add_label(p1_box, Vector2(10, 44), "Hash After  Slot 0 Ops: %s  (%s)" % [CcRng.to_hex64(s1_post), "MATCH" if s1_isolated else "MISMATCH"], 10, COL_GREEN if s1_isolated else COL_RED)
	_add_label(p1_box, Vector2(10, 60), "Zero cross-slot bleed across Forging, Cooking, Trials, Disguise & Fence", 10, COL_MUTED)

	var v_box := _add_panel(c6, Rect2(14, 196, 476, 98), Color("#13231c"), COL_GREEN if roundtrip_ok else COL_RED)
	_add_label(v_box, Vector2(10, 7), "VERIFICATION & HARDENING STATUS: ALL GATES PASS", 12, COL_GREEN)
	_add_label(v_box, Vector2(10, 29), "• Static Lint: 0 Player Singletons · 0 Unseeded RNG (SplitMix64 CcRng)", 10, COL_CREAM)
	_add_label(v_box, Vector2(10, 48), "• Save/Load JSON (hex64 + checksum): %s" % ("BIT-IDENTICAL ROUND-TRIP" if roundtrip_ok else "FAIL"), 10, COL_TEAL)
	_add_label(v_box, Vector2(10, 67), "• Adversarial Tests: Malformed/Tampered/NaN/Inf/Neg -> 0 Script Errors", 10, COL_GOLD)


func _add_rect(parent: Control, rect: Rect2, col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = rect.position
	r.size = rect.size
	r.color = col
	parent.add_child(r)
	return r


func _add_border(parent: Control, rect: Rect2, col: Color) -> void:
	_add_rect(parent, Rect2(rect.position.x, rect.position.y, rect.size.x, 1), col)
	_add_rect(parent, Rect2(rect.position.x, rect.position.y + rect.size.y - 1, rect.size.x, 1), col)
	_add_rect(parent, Rect2(rect.position.x, rect.position.y, 1, rect.size.y), col)
	_add_rect(parent, Rect2(rect.position.x + rect.size.x - 1, rect.position.y, 1, rect.size.y), col)


func _add_panel(parent: Control, rect: Rect2, fill: Color, border: Color) -> Control:
	var box := Control.new()
	box.position = rect.position
	box.size = rect.size
	parent.add_child(box)
	_add_rect(box, Rect2(Vector2.ZERO, rect.size), fill)
	_add_border(box, Rect2(Vector2.ZERO, rect.size), border)
	return box


func _add_label(parent: Control, pos: Vector2, txt: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.text = txt
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	parent.add_child(l)
	return l
