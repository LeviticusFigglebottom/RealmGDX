class_name WorldlineView
extends Control
## Dev Worldline Divergence Viewer (Step 2b integrated from M4 §6).
## Runs TWO parallel Chronicle instances cloned from the exact same binary baseline snapshot:
##   1. Control Worldline (no player deed)
##   2. Player Worldline (player deed submitted via `submit_deed`, keyed by `player_slot: int`)
## Fast-forwards both identically and computes structured divergence diffs:
##   - Exact 8-good local & valley price deltas
##   - Situation state / moot / clock divergence
##   - Events with `worldline(event_id) == true` and their `why_events()` causal chains
##   - Caravan & settlement state diffs, Chronicle Book diff, and state-hash divergence
## Also renders a crisp side-by-side Dev Worldline UI Control.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _DataRoot = preload("res://core/data_root.gd")
const _QuestDirector = preload("res://quests/quest_director.gd")
const _ChronicleBook = preload("res://ui/chronicle_book.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")

const GOOD_LABELS := {
	"grain": "worldline.grain",
	"meat_fish": "worldline.meat_fish",
	"timber": "worldline.timber",
	"stone": "worldline.stone",
	"iron": "worldline.iron",
	"tools_weapons": "worldline.tools_arms",
	"cloth": "worldline.cloth",
	"luxury": "worldline.luxury",
}

const DEED_LABELS := {
	"burn_granary": "worldline.deed_burn_building_granary",
	"deliver_grain": "worldline.deed_deliver_goods_4_000_grain",
	"raid_caravan": "worldline.deed_raid_caravan_road_ambush",
	"escort_caravan": "worldline.deed_escort_caravan_safe_escort",
	"kill_bandit_captain": "worldline.deed_kill_bandit_captain_clear",
	"none": "worldline.no_op_control_negative_control",
}

var report: Dictionary = {}
var _ui_built := false
var _root_vb: VBoxContainer


func _ready() -> void:
	_ensure_ui()
	if not report.is_empty():
		_render_ui()


func display_report(diff_report: Dictionary) -> void:
	report = diff_report
	if is_inside_tree():
		_ensure_ui()
		_render_ui()


## Executes a Control vs Player-Deed divergence proof from a shared binary baseline snapshot.
## `params`: {preset="old_empire", seed=1, jump_in_year=2, settlement_id=0, deed="burn_granary", forward_days=5, player_slot=0, good="grain", amount=0, baseline_burn=false}
static func run_scenario(params: Dictionary) -> Dictionary:
	var preset := String(params.get("preset", "old_empire"))
	var seed_val := int(params.get("seed", 1))
	var jump_year := int(params.get("jump_in_year", 2))
	var forward_days := int(params.get("forward_days", 5))
	var deed_name := String(params.get("deed", "burn_granary"))
	var player_slot := int(params.get("player_slot", 0))
	var good_name := String(params.get("good", "grain"))
	var req_setl := int(params.get("settlement_id", 0))
	var baseline_burn := bool(params.get("baseline_burn", false))
	var schema_p := _DataRoot.schema_path()
	var preset_p := _DataRoot.preset_path(preset)

	if not ClassDB.class_exists("Chronicle"):
		return {"ok": false, "error": "Chronicle GDExtension class is not loaded (run --headless --import first)"}
	# 1. Build baseline Chronicle world to jump_in_year
	var ch_base: Object = ClassDB.instantiate("Chronicle")
	ch_base.set_threads(4)
	if not ch_base.create(preset_p, seed_val, schema_p):
		return {"ok": false, "error": "Failed to create baseline Chronicle: " + String(ch_base.get_error())}
	if jump_year > 0:
		ch_base.run_years(jump_year)

	var v_base: Object = ch_base.view()
	var target_setl := req_setl
	var target_caravan_id := 0
	var target_sit_id := 0

	# Auto-locate authentic target entity for the chosen deed if settlement_id == 0
	if deed_name == "deliver_grain" and target_setl == 0 and not baseline_burn:
		var best_days := -1
		for s in v_base.get_active_situations(0):
			if s is Dictionary and String(s.get("kind_token", "")) == "shortage":
				var dr := int(s.get("days_remaining", 0))
				if dr > best_days:
					best_days = dr
					target_setl = int(s["place"])
					target_sit_id = int(s["id"])
	elif deed_name == "kill_bandit_captain" and target_setl == 0:
		var best_days := -1
		for s in v_base.get_active_situations(0):
			if s is Dictionary and String(s.get("kind_token", "")) == "threat":
				var dr := int(s.get("days_remaining", 0))
				if dr > best_days:
					best_days = dr
					target_setl = int(s["place"])
					target_sit_id = int(s["id"])
	elif deed_name in ["raid_caravan", "escort_caravan"]:
		var best_cargo := -1.0
		for c in v_base.get_active_caravans():
			if c is Dictionary and String(c.get("status", "idle")) != "idle" and int(c.get("destination", 0)) != 0:
				var csum := _sum_cargo(c.get("cargo", PackedFloat32Array()))
				var pref := (100000.0 if String(c.get("status", "")) == "trade" else 0.0) + csum
				if pref > best_cargo:
					best_cargo = pref
					target_caravan_id = int(c["id"])
					if req_setl == 0:
						target_setl = int(c["destination"])

	if target_setl == 0:
		var setls: Array = ch_base.get_settlements()
		target_setl = int((setls[0] as Dictionary)["id"]) if not setls.is_empty() else ((3 << 56) | 1)

	# Join player slot at target settlement in baseline so BOTH Control and Player share exact slot state!
	# Note: ensure_player_joined advances only 2 ticks so open organic situations stay open at the branch tick!
	var dir_base := _QuestDirector.new(null, seed_val)
	dir_base.ensure_player_joined(ch_base, player_slot, target_setl)
	if deed_name == "burn_granary" or deed_name == "none":
		ch_base.advance_days(1)

	# Re-verify in-transit caravan after the +1d join step
	if deed_name in ["raid_caravan", "escort_caravan"]:
		var found_c := false
		for c in ch_base.view().get_active_caravans():
			if c is Dictionary and String(c.get("status", "idle")) != "idle" and int(c.get("destination", 0)) != 0:
				if target_caravan_id == 0 or int(c["id"]) == target_caravan_id:
					target_caravan_id = int(c["id"])
					target_setl = int(c["destination"])
					found_c = true
					break
		if not found_c:
			for c in ch_base.view().get_active_caravans():
				if c is Dictionary and String(c.get("status", "idle")) != "idle" and int(c.get("destination", 0)) != 0:
					target_caravan_id = int(c["id"])
					target_setl = int(c["destination"])
					break

	# Optional host-ignited baseline shortage if explicitly requested
	if baseline_burn:
		dir_base.deed_burn_building(ch_base, player_slot, target_setl, good_name, 90)
		ch_base.advance_days(2)

	var baseline_tick: int = int(ch_base.get_tick())
	var baseline_date: String = String(ch_base.get_date())
	var baseline_hash: String = String(ch_base.state_hash())
	var baseline_ev_count: int = int(ch_base.event_count())

	# 2. Save exact binary baseline snapshot in OS temp dir (never touching res://results/) & load TWO parallel instances!
	var tmp_dir := OS.get_temp_dir()
	if tmp_dir.is_empty():
		tmp_dir = ProjectSettings.globalize_path("user://")
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var tmp_path := tmp_dir.path_join("realm_tmp_wl_%s_%d_%d_%d.rlmsav" % [deed_name, seed_val, baseline_tick, OS.get_process_id()])
	if not ch_base.save_snapshot(tmp_path):
		return {"ok": false, "error": "Failed to save baseline snapshot: " + tmp_path}

	var ch_ctl: Object = ClassDB.instantiate("Chronicle")
	var ch_plr: Object = ClassDB.instantiate("Chronicle")
	ch_ctl.set_threads(4)
	ch_plr.set_threads(4)
	var load_ok: bool = ch_ctl.load_snapshot(tmp_path, schema_p) and ch_plr.load_snapshot(tmp_path, schema_p)
	DirAccess.remove_absolute(tmp_path)
	if not load_ok:
		return {"ok": false, "error": "Failed to load cloned baseline snapshot into parallel instances"}

	# 3. Submit player deed ONLY to Player Worldline (unless deed == "none" negative control)
	var dir_plr := _QuestDirector.new(null, seed_val)
	var deed_result := {"ok": true, "action": "NONE"}  # l10n: ok (the id of an action)
	match deed_name:
		"burn_granary":
			var pct := int(params.get("amount", 90))
			if pct <= 0:
				pct = 90
			deed_result = dir_plr.deed_burn_building(ch_plr, player_slot, target_setl, good_name, pct)
		"deliver_grain":
			var amt := int(params.get("amount", 4000))
			if amt <= 0:
				amt = 4000
			deed_result = dir_plr.deed_deliver_goods(ch_plr, player_slot, target_setl, good_name, amt)
		"raid_caravan":
			deed_result = dir_plr.deed_raid_caravan(ch_plr, player_slot, target_caravan_id, good_name)
		"escort_caravan":
			deed_result = dir_plr.deed_escort_caravan(ch_plr, player_slot, target_caravan_id)
		"kill_bandit_captain":
			deed_result = dir_plr.deed_kill_bandit_captain(ch_plr, player_slot, target_setl, target_sit_id)
		"none":
			deed_result = {"ok": true, "action": "NONE"}  # l10n: ok (the id of an action)
		_:
			return {"ok": false, "error": "Unknown Worldline deed scenario: " + deed_name}

	if not bool(deed_result.get("ok", false)):
		return {"ok": false, "error": "submit_deed failed for " + deed_name}

	# 4. Fast-forward BOTH timelines identically!
	ch_ctl.advance_days(forward_days)
	ch_plr.advance_days(forward_days)

	# 5. Compute structured divergence diffs
	var v_ctl: Object = ch_ctl.view()
	var v_plr: Object = ch_plr.view()
	var setl_names := _settlement_name_map(ch_plr)
	var focus_name := String(setl_names.get(target_setl, ScreenWords.w("worldline.settlement")))

	var pb_ctl: Dictionary = v_ctl.prices(target_setl)
	var pb_plr: Dictionary = v_plr.prices(target_setl)
	var price_deltas := _diff_price_board(pb_ctl, pb_plr)
	var valley_price_deltas := _diff_all_settlement_prices(ch_ctl, ch_plr, setl_names)
	var sit_diffs := _diff_situations(v_ctl.get_all_situations(0), v_plr.get_all_situations(0), setl_names)
	var wl_events := _collect_worldline_events(ch_plr, v_plr, baseline_ev_count, setl_names)
	var car_diffs := _diff_caravans(v_ctl.get_active_caravans(), v_plr.get_active_caravans(), setl_names)
	var setl_diffs := _diff_settlements(ch_ctl.get_settlements(), ch_plr.get_settlements())

	var book_ctl_data := _ChronicleBook.build_book_data(ch_ctl, target_setl, player_slot)
	var book_plr_data := _ChronicleBook.build_book_data(ch_plr, target_setl, player_slot)
	var book_ctl_txt := _ChronicleBook.export_plain_text_from_data(book_ctl_data)
	var book_plr_txt := _ChronicleBook.export_plain_text_from_data(book_plr_data)
	var book_ctl_hash := book_ctl_txt.sha256_text()
	var book_plr_hash := book_plr_txt.sha256_text()
	var player_only_lines := _diff_text_lines(book_ctl_txt, book_plr_txt)

	var max_abs_delta := 0.0
	var max_pct_change := 0.0
	for pd: Dictionary in price_deltas:
		var ad := absf(float(pd["delta"]))
		var ap := absf(float(pd["pct_change"]))
		if ad > max_abs_delta:
			max_abs_delta = ad
		if ap > max_pct_change:
			max_pct_change = ap
	var max_why_depth := 0
	for we: Dictionary in wl_events:
		var dlen := (we.get("why_events", []) as Array).size()
		if dlen > max_why_depth:
			max_why_depth = dlen

	var h_ctl := String(ch_ctl.state_hash())
	var h_plr := String(ch_plr.state_hash())
	var diverged := (h_ctl != h_plr)

	return {
		"ok": true,
		"scenario": {
			"preset": preset,
			"seed": seed_val,
			"jump_in_year": jump_year,
			"baseline_tick": baseline_tick,
			"baseline_date": baseline_date,
			"baseline_hash": baseline_hash,
			"settlement_id": target_setl,
			"settlement_name": focus_name,
			"caravan_id": target_caravan_id,
			"deed": deed_name,
			"deed_label": ScreenWords.w(DEED_LABELS.get(deed_name, deed_name)),
			"forward_days": forward_days,
			"player_slot": player_slot,
		},
		"control": {
			"tick": int(ch_ctl.get_tick()),
			"date": String(ch_ctl.get_date()),
			"state_hash": h_ctl,
			"event_count": int(ch_ctl.event_count()),
			"prices": pb_ctl,
			"book_hash": book_ctl_hash,
		},
		"player": {
			"tick": int(ch_plr.get_tick()),
			"date": String(ch_plr.get_date()),
			"state_hash": h_plr,
			"event_count": int(ch_plr.event_count()),
			"prices": pb_plr,
			"book_hash": book_plr_hash,
		},
		"diverged": diverged,
		"price_deltas": price_deltas,
		"valley_price_deltas": valley_price_deltas,
		"situation_diffs": sit_diffs,
		"worldline_events": wl_events,
		"caravan_diffs": car_diffs,
		"settlement_diffs": setl_diffs,
		"chronicle_book_diff": {
			"control_book_hash": book_ctl_hash,
			"player_book_hash": book_plr_hash,
			"distinct": book_ctl_hash != book_plr_hash,
			"player_only_lines": player_only_lines,
			"control_annals_excerpt": _annals_excerpt(book_ctl_data, 5),
			"player_annals_excerpt": _annals_excerpt(book_plr_data, 5),
		},
		"summary_metrics": {
			"max_abs_price_delta": max_abs_delta,
			"max_pct_price_change": max_pct_change,
			"worldline_event_count": wl_events.size(),
			"max_why_depth": max_why_depth,
			"situation_diff_count": sit_diffs.size(),
			"caravan_diff_count": car_diffs.size(),
			"settlement_diff_count": setl_diffs.size(),
			"valley_price_diff_count": valley_price_deltas.size(),
		},
	}


# ------------------------------------------------------------------ Diff Helpers
static func _settlement_name_map(ch: Object) -> Dictionary:
	var out := {}
	for s in ch.get_settlements():
		if s is Dictionary:
			out[int(s["id"])] = String(s.get("name", ScreenWords.w("worldline.settlement")))
	return out


static func _diff_price_board(pb_ctl: Dictionary, pb_plr: Dictionary) -> Array[Dictionary]:
	var g_ctl: Array = pb_ctl.get("goods", [])
	var g_plr: Array = pb_plr.get("goods", [])
	var out: Array[Dictionary] = []
	for i in mini(g_ctl.size(), g_plr.size()):
		var c: Dictionary = g_ctl[i]
		var p: Dictionary = g_plr[i]
		var cp := float(c.get("price", 0.0))
		var pp := float(p.get("price", 0.0))
		var delta := pp - cp
		var pct := (delta / cp * 100.0) if cp > 0.0001 else 0.0
		var tid := String(p.get("theme_id", p.get("core_token", "")))
		out.append({
			"good_index": i,
			"theme_id": tid,
			"label": ScreenWords.w(GOOD_LABELS.get(tid, tid.capitalize())),
			"core_token": String(p.get("core_token", "")),
			"base": float(p.get("base", 1.0)),
			"control_price": cp,
			"player_price": pp,
			"delta": delta,
			"pct_change": pct,
			"control_band": String(c.get("band", "fair")),
			"player_band": String(p.get("band", "fair")),
			"control_stock": float(c.get("stock", 0.0)),
			"player_stock": float(p.get("stock", 0.0)),
		})
	return out


static func _diff_all_settlement_prices(ch_ctl: Object, ch_plr: Object, setl_names: Dictionary) -> Array[Dictionary]:
	var v_ctl: Object = ch_ctl.view()
	var v_plr: Object = ch_plr.view()
	var out: Array[Dictionary] = []
	var ids: Array[int] = []
	for k in setl_names.keys():
		ids.append(int(k))
	ids.sort()
	for sid: int in ids:
		var deltas := _diff_price_board(v_ctl.prices(sid), v_plr.prices(sid))
		for d: Dictionary in deltas:
			if absf(float(d["delta"])) >= 0.01:
				var row := d.duplicate(true)
				row["settlement_id"] = sid
				row["settlement_name"] = String(setl_names[sid])
				out.append(row)
	return out


static func _diff_situations(sits_ctl: Array, sits_plr: Array, setl_names: Dictionary) -> Array[Dictionary]:
	# Key semantically by (kind, place, created) + id for pre-branch rows so post-branch serial ID shifts
	# never mismatch two unrelated towns' newly allocated situations!
	var ctl_by_key := {}
	for s in sits_ctl:
		if s is Dictionary:
			var k := "%s|%d|%d" % [String(s.get("kind_token", "")), int(s.get("place", 0)), int(s.get("created", 0))]
			ctl_by_key[k] = s
	var plr_by_key := {}
	for s in sits_plr:
		if s is Dictionary:
			var k := "%s|%d|%d" % [String(s.get("kind_token", "")), int(s.get("place", 0)), int(s.get("created", 0))]
			plr_by_key[k] = s

	var all_keys := {}
	for k in ctl_by_key.keys():
		all_keys[String(k)] = true
	for k in plr_by_key.keys():
		all_keys[String(k)] = true
	var sorted_keys: Array[String] = []
	for k in all_keys.keys():
		sorted_keys.append(String(k))
	sorted_keys.sort()

	var out: Array[Dictionary] = []
	for skey: String in sorted_keys:
		var has_c := ctl_by_key.has(skey)
		var has_p := plr_by_key.has(skey)
		var sc: Dictionary = ctl_by_key.get(skey, {})
		var sp: Dictionary = plr_by_key.get(skey, {})
		var c_state := String(sc.get("state_token", "none")) if has_c else "none"
		var p_state := String(sp.get("state_token", "none")) if has_p else "none"
		var c_days := maxi(0, int(sc.get("days_remaining", 0))) if (has_c and c_state == "open") else -1
		var p_days := maxi(0, int(sp.get("days_remaining", 0))) if (has_p and p_state == "open") else -1
		var p_wl := bool(sp.get("player_linked", false)) if has_p else false
		if c_state == p_state and c_days == p_days and has_c == has_p and not p_wl:
			continue
		var ref_s: Dictionary = sp if has_p else sc
		var diff_kind := "opened_in_player" if (not has_c and has_p) else (
			"only_in_control" if (has_c and not has_p) else (
			"resolved_in_player" if (c_state == "open" and p_state == "resolved") else (
			"moot_diverged" if (c_state != p_state and (c_state == "moot" or p_state == "moot")) else (
			"state_changed" if c_state != p_state else "clock_diverged"))))
		out.append({
			"id": int(ref_s.get("id", 0)),
			"kind": String(ref_s.get("kind_token", "")),
			"place": int(ref_s.get("place", 0)),
			"settlement_name": String(setl_names.get(int(ref_s.get("place", 0)), ScreenWords.w("worldline.valley"))),
			"control_state": c_state,
			"player_state": p_state,
			"control_days": c_days,
			"player_days": p_days,
			"player_linked": p_wl,
			"diff_kind": diff_kind,
			"why": ref_s.get("why", []),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var aw := 1 if bool(a["player_linked"]) else 0
		var bw := 1 if bool(b["player_linked"]) else 0
		if aw != bw:
			return aw > bw
		return int(a["id"]) > int(b["id"])
	)
	return out


static func _collect_worldline_events(ch_plr: Object, v_plr: Object, baseline_ev_count: int, setl_names: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var evs: Array = ch_plr.events_since(baseline_ev_count, 0.0, false)
	for ev in evs:
		if not (ev is Dictionary):
			continue
		var eid := int(ev.get("id", 0))
		if not bool(v_plr.worldline(eid)):
			continue
		var why_txt: Array = v_plr.why(eid)
		var why_ev: Array = v_plr.why_events(eid)
		var place := int(ev.get("place", 0))
		var parsed_ev := _ChronicleFormat.parse_event_line(String(ev.get("text", "")), int(ev.get("tick", -1)))
		out.append({
			"id": eid,
			"tick": int(ev.get("tick", 0)),
			"date": _ChronicleFormat.format_date_short(String(ev.get("date", "")), int(ev.get("tick", -1))),
			"text": String(parsed_ev["display"]),
			"place": place,
			"place_name": String(setl_names.get(place, "")),
			"why": _formatted_why_array(why_txt),
			"why_events": why_ev,
		})
	return out


static func _diff_caravans(cars_ctl: Array, cars_plr: Array, setl_names: Dictionary) -> Array[Dictionary]:
	var cmap := {}
	for c in cars_ctl:
		if c is Dictionary:
			cmap[int(c["id"])] = c
	var out: Array[Dictionary] = []
	for p in cars_plr:
		if not (p is Dictionary):
			continue
		var cid := int(p["id"])
		var c: Dictionary = cmap.get(cid, {})
		var c_st := String(c.get("status", "none"))
		var p_st := String(p.get("status", "none"))
		var c_prog := int(c.get("progress", 0))
		var p_prog := int(p.get("progress", 0))
		var c_dest := int(c.get("destination", 0))
		var p_dest := int(p.get("destination", 0))
		var c_arrive := int(c.get("arrive", 0))
		var p_arrive := int(p.get("arrive", 0))
		var c_cargo_sum := _sum_cargo(c.get("cargo", PackedFloat32Array()))
		var p_cargo_sum := _sum_cargo(p.get("cargo", PackedFloat32Array()))
		if c_st != p_st or c_dest != p_dest or absi(c_prog - p_prog) >= 5 or absf(c_cargo_sum - p_cargo_sum) >= 0.5 or absi(p_arrive - c_arrive) >= 1440:
			@warning_ignore("integer_division")
			var cd_days := int((p_arrive - c_arrive) / 1440)
			out.append({
				"id": cid,
				"control_status": c_st,
				"player_status": p_st,
				"control_dest": c_dest,
				"control_dest_name": String(setl_names.get(c_dest, ScreenWords.w("worldline.home"))),
				"player_dest": p_dest,
				"player_dest_name": String(setl_names.get(p_dest, ScreenWords.w("worldline.home"))),
				"control_progress": c_prog,
				"player_progress": p_prog,
				"cargo_delta": p_cargo_sum - c_cargo_sum,
				"cooldown_delta_days": cd_days,
			})
	# Prioritize visible route/status/cargo shifts before cooldown-only diffs!
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := (4 if (String(a["control_status"]) != String(a["player_status"]) or int(a["control_dest"]) != int(a["player_dest"])) else 0) \
			+ (2 if absf(float(a["cargo_delta"])) >= 0.5 else 0) \
			+ (1 if int(a["cooldown_delta_days"]) != 0 else 0)
		var sb := (4 if (String(b["control_status"]) != String(b["player_status"]) or int(b["control_dest"]) != int(b["player_dest"])) else 0) \
			+ (2 if absf(float(b["cargo_delta"])) >= 0.5 else 0) \
			+ (1 if int(b["cooldown_delta_days"]) != 0 else 0)
		if sa != sb:
			return sa > sb
		return int(a["id"]) < int(b["id"])
	)
	return out


static func _diff_settlements(setls_ctl: Array, setls_plr: Array) -> Array[Dictionary]:
	var cmap := {}
	for s in setls_ctl:
		if s is Dictionary:
			cmap[int(s["id"])] = s
	var out: Array[Dictionary] = []
	for p in setls_plr:
		if not (p is Dictionary):
			continue
		var sid := int(p["id"])
		var c: Dictionary = cmap.get(sid, {})
		if c.is_empty():
			continue
		var df := float(p.get("food_security", 0.0)) - float(c.get("food_security", 0.0))
		var dp := float(p.get("prosperity", 0.0)) - float(c.get("prosperity", 0.0))
		var du := float(p.get("unrest", 0.0)) - float(c.get("unrest", 0.0))
		var dr := int(p.get("ruined", 0)) - int(c.get("ruined", 0))
		var fam_chg := bool(p.get("famine", false)) != bool(c.get("famine", false))
		if absf(df) >= 0.005 or absf(dp) >= 0.005 or absf(du) >= 0.005 or dr != 0 or fam_chg:
			out.append({
				"id": sid,
				"name": String(p.get("name", "")),
				"food_security_control": float(c.get("food_security", 0.0)),
				"food_security_player": float(p.get("food_security", 0.0)),
				"food_security_delta": df,
				"prosperity_delta": dp,
				"unrest_control": float(c.get("unrest", 0.0)),
				"unrest_player": float(p.get("unrest", 0.0)),
				"unrest_delta": du,
				"ruined_delta": dr,
				"famine_control": bool(c.get("famine", false)),
				"famine_player": bool(p.get("famine", false)),
			})
	return out


static func _sum_cargo(arr: Variant) -> float:
	var s := 0.0
	if arr is PackedFloat32Array or arr is Array:
		for x in arr:
			s += float(x)
	return s


static func _diff_text_lines(ctl_txt: String, plr_txt: String) -> Array[String]:
	var ctl_set := {}
	for ln: String in ctl_txt.split("\n"):
		ctl_set[ln] = true
	var out: Array[String] = []
	for ln: String in plr_txt.split("\n"):
		if not ctl_set.has(ln) and not ln.strip_edges().is_empty():
			out.append(ln)
	return out


static func _annals_excerpt(book_data: Dictionary, limit: int) -> Array[String]:
	var out: Array[String] = []
	var annals: Array = (book_data.get("chapters", {}) as Dictionary).get("annals", [])
	for i in mini(limit, annals.size()):
		var e: Dictionary = annals[i]
		var tag := ScreenWords.w("worldline.worldline") if bool(e.get("worldline", false)) else ""
		var date_s := _ChronicleFormat.format_date_short(String(e.get("date", "")), int(e.get("tick", -1)))
		var ev_tag_lbl := String(e.get("tag_label", ""))
		var body_s := String(e.get("body", ""))
		if body_s.is_empty():
			var p := _ChronicleFormat.parse_event_line(String(e.get("text", "")), int(e.get("tick", -1)))
			ev_tag_lbl = String(p["tag_label"])
			body_s = String(p["body"])
		var kind_prefix := "[%s] " % ev_tag_lbl if (not ev_tag_lbl.is_empty() and String(e.get("tag", "")) != "SITUATION") else ""
		out.append("%s — %s%s%s" % [date_s, tag, kind_prefix, body_s])
	return out


static func _formatted_why_array(arr: Variant) -> Array[String]:
	var out: Array[String] = []
	if arr is Array:
		for x in arr:
			out.append(_ChronicleFormat.format_why_line(String(x)))
	return out


static func _str_array(arr: Variant) -> Array[String]:
	var out: Array[String] = []
	if arr is Array:
		for x in arr:
			out.append(String(x).strip_edges())
	return out


# ------------------------------------------------------------------ Dev Worldline UI
func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	var bg := ColorRect.new()
	bg.color = Color("#10141d")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: developer view, fills its own control inside the centred WorldlineModal window
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", 18)
	margin.add_theme_constant_override(&"margin_right", 18)
	margin.add_theme_constant_override(&"margin_top", 14)
	margin.add_theme_constant_override(&"margin_bottom", 14)
	add_child(margin)

	_root_vb = VBoxContainer.new()
	_root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vb.add_theme_constant_override(&"separation", 12)
	margin.add_child(_root_vb)


func _render_ui() -> void:
	if not _ui_built or report.is_empty():
		return
	for c in _root_vb.get_children():
		c.queue_free()

	var sc: Dictionary = report.get("scenario", {})
	var ctl: Dictionary = report.get("control", {})
	var plr: Dictionary = report.get("player", {})
	var metrics: Dictionary = report.get("summary_metrics", {})
	var diverged := bool(report.get("diverged", false))

	# 1. Top Header Banner
	var hdr := _dev_card(Color("#171e2c"), Color("#2f3e59"))
	_root_vb.add_child(hdr)
	var hdr_vb := VBoxContainer.new()
	hdr_vb.add_theme_constant_override(&"separation", 6)
	hdr.add_child(hdr_vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override(&"separation", 12)
	hdr_vb.add_child(top_row)
	top_row.add_child(_lbl(ScreenWords.w("worldline.dev_worldline_divergence_viewer"), 22, Color("#f2e6c8")))
	top_row.add_child(_badge(ScreenWords.w("worldline.diverged") if diverged else ScreenWords.w("worldline.identical"), Color("#9a2c20") if diverged else Color("#2f5a3c"), Color("#fff7e8")))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	var base_date_lbl := _ChronicleFormat.format_date_short(String(sc.get("baseline_date", "")), int(sc.get("baseline_tick", -1)))
	var end_date_lbl := _ChronicleFormat.format_date_short(String(plr.get("date", "")), int(plr.get("tick", -1)))
	top_row.add_child(_lbl(ScreenWords.w("worldline.seed_d", {"preset": JourneyRules.world_name(String(sc.get("preset", ""))), "seed": int(sc.get("seed", 1)), "base_date_lbl": base_date_lbl, "end_date_lbl": end_date_lbl, "forward_days": int(sc.get("forward_days", 0))}), 14, Color("#9eb4d6")))

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override(&"separation", 16)
	hdr_vb.add_child(sub_row)
	sub_row.add_child(_lbl(ScreenWords.w("worldline.focus_player_slot_deed", {"settlement_name": String(sc.get("settlement_name", "")), "player_slot": int(sc.get("player_slot", 0)), "deed_label": String(sc.get("deed_label", ""))}), 14, Color("#ffd17a")))
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_row.add_child(sp2)
	var hash_cmp := "≠" if diverged else "="
	sub_row.add_child(_lbl(ScreenWords.w("worldline.control_h_player_h", {"state_hash": String(ctl.get("state_hash", "")), "hash_cmp": hash_cmp, "state_hash2": String(plr.get("state_hash", ""))}), 13, Color("#7dd3fc") if diverged else Color("#6ee787")))

	# 2. Middle Row: Left = 8-Good Price Delta Table, Right = Situation & Settlement Impact
	var mid_row := HBoxContainer.new()
	mid_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_row.size_flags_stretch_ratio = 1.15
	mid_row.add_theme_constant_override(&"separation", 12)
	_root_vb.add_child(mid_row)

	# Left card: 8-Good Price Deltas
	var price_card := _dev_card(Color("#151b27"), Color("#2a354b"))
	price_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price_card.size_flags_stretch_ratio = 1.25
	mid_row.add_child(price_card)
	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override(&"separation", 8)
	price_card.add_child(p_vb)
	p_vb.add_child(_lbl(ScreenWords.w("worldline.n_8_good_local_price_divergence", {"settlement_name": String(sc.get("settlement_name", "")).to_upper()}), 16, Color("#ffd782")))

	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 6)
	p_vb.add_child(grid)
	for h: String in [ScreenWords.w("worldline.good"), ScreenWords.w("worldline.base"), "Control", ScreenWords.w("worldline.player"), ScreenWords.w("worldline.delta"), ScreenWords.w("worldline.shift"), ScreenWords.w("worldline.band_shift")]:
		grid.add_child(_lbl(h, 13, Color("#94a9c9")))

	for pd in report.get("price_deltas", []):
		var delta := float(pd["delta"])
		var pct := float(pd["pct_change"])
		var is_up := delta > 0.01
		var is_dn := delta < -0.01
		var d_col := Color("#ff7b72") if is_up else (Color("#6ee787") if is_dn else Color("#9aa6b8"))
		grid.add_child(_lbl(String(pd["label"]), 13, Color("#e8edf5")))
		grid.add_child(_lbl("%.2f" % float(pd["base"]), 13, Color("#96a3b6")))
		grid.add_child(_lbl("%.2f" % float(pd["control_price"]), 13, Color("#7dd3fc")))
		grid.add_child(_lbl("%.2f" % float(pd["player_price"]), 13, d_col if (is_up or is_dn) else Color("#e8edf5")))
		grid.add_child(_lbl("%+.2f" % delta, 13, d_col))
		grid.add_child(_lbl("%+.1f%%" % pct, 13, d_col))
		var c_band := String(pd["control_band"]).to_upper()
		var p_band := String(pd["player_band"]).to_upper()
		var band_changed := (c_band != p_band)
		var b_shift := "%s → %s" % [c_band, p_band]
		var band_bg := (Color("#7c241d") if is_up else Color("#1d5c38")) if band_changed else Color("#242d3f")
		grid.add_child(_badge(b_shift, band_bg, Color("#f7f2e8")))

	# Highlight bar for top price mover
	var top_pd := {}
	var best_abs := -1.0
	for pd in report.get("price_deltas", []):
		var a := absf(float(pd["delta"]))
		if a > best_abs:
			best_abs = a
			top_pd = pd
	if not top_pd.is_empty():
		var bar_box := _dev_card(Color("#1b2233"), Color("#364561"))
		p_vb.add_child(bar_box)
		var bvb := VBoxContainer.new()
		bvb.add_theme_constant_override(&"separation", 4)
		bar_box.add_child(bvb)
		var c_stk := _ChronicleFormat.format_int_commas(int(round(float(top_pd["control_stock"]))))
		var p_stk := _ChronicleFormat.format_int_commas(int(round(float(top_pd["player_stock"]))))
		bvb.add_child(_lbl(ScreenWords.w("worldline.peak_price_shock_control_player", {"label": String(top_pd["label"]), "control_price": "%.2f" % [float(top_pd["control_price"])], "player_price": "%.2f" % [float(top_pd["player_price"])], "c_stk": c_stk, "p_stk": p_stk}), 13, Color("#ffdf9e")))
		var max_p := maxf(0.1, maxf(float(top_pd["control_price"]), float(top_pd["player_price"])))
		var top_delta := float(top_pd["delta"])
		var plr_col := Color("#ff7b72") if top_delta > 0.005 else (Color("#6ee787") if top_delta < -0.005 else Color("#58b8ff"))
		bvb.add_child(_bar_row("Control", float(top_pd["control_price"]) / max_p, Color("#58b8ff"), "%.2f" % float(top_pd["control_price"])))
		bvb.add_child(_bar_row(ScreenWords.w("worldline.player_2"), float(top_pd["player_price"]) / max_p, plr_col, "%.2f" % float(top_pd["player_price"])))

	# Right card: Situations, Settlement & Caravan Divergence
	var impact_card := _dev_card(Color("#151b27"), Color("#2a354b"))
	impact_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	impact_card.size_flags_stretch_ratio = 0.95
	mid_row.add_child(impact_card)
	var i_vb := VBoxContainer.new()
	i_vb.add_theme_constant_override(&"separation", 8)
	impact_card.add_child(i_vb)
	i_vb.add_child(_lbl(ScreenWords.w("worldline.situation_settlement_caravan"), 16, Color("#ffd782")))

	i_vb.add_child(_lbl(ScreenWords.w("worldline.summary_max_why_depth", {"worldline_event_coun": _ChronicleFormat.plural(int(metrics.get("worldline_event_count", 0)), ScreenWords.w("worldline.worldline_event")), "max_why_depth": int(metrics.get("max_why_depth", 0)), "situation_diff_count": _ChronicleFormat.plural(int(metrics.get("situation_diff_count", 0)), ScreenWords.w("worldline.situation_diff")), "settlement_diff_coun": _ChronicleFormat.plural(int(metrics.get("settlement_diff_count", 0)), ScreenWords.w("worldline.settlement_diff")), "caravan_diff_count": _ChronicleFormat.plural(int(metrics.get("caravan_diff_count", 0)), ScreenWords.w("worldline.caravan_diff"))}), 12, Color("#9eb4d6"), true))

	var sdiffs: Array = report.get("situation_diffs", [])
	if sdiffs.is_empty():
		i_vb.add_child(_lbl(ScreenWords.w("worldline.no_situation_divergences"), 13, Color("#8b96a8")))
	else:
		for si in mini(4, sdiffs.size()):
			var sd: Dictionary = sdiffs[si]
			var row_card := _dev_card(Color("#1c2436"), Color("#9a3d24") if bool(sd["player_linked"]) else Color("#33415c"))
			var rvb := VBoxContainer.new()
			rvb.add_theme_constant_override(&"separation", 2)
			row_card.add_child(rvb)
			var hdr_s := HBoxContainer.new()
			hdr_s.add_theme_constant_override(&"separation", 6)
			rvb.add_child(hdr_s)
			if bool(sd["player_linked"]):
				hdr_s.add_child(_badge(ScreenWords.w("worldline.worldline_2"), Color("#9a2c20"), Color("#fff7e8")))
			hdr_s.add_child(_badge(String(sd["diff_kind"]).to_upper(), Color("#2e4466"), Color("#d6e6ff")))
			hdr_s.add_child(_lbl("%s @ %s" % [String(sd["kind"]).replace("_", " ").capitalize(), String(sd["settlement_name"])], 13, Color("#f2ead8")))
			var c_st := String(sd["control_state"]).to_upper()
			var p_st := String(sd["player_state"]).to_upper()
			var c_days_i := int(sd["control_days"])
			var p_days_i := int(sd["player_days"])
			var c_days_s := "%dd" % c_days_i if (c_st == "OPEN" and c_days_i >= 0) else "—"
			var p_days_s := "%dd" % p_days_i if (p_st == "OPEN" and p_days_i >= 0) else "—"
			var detail_txt := ScreenWords.w("worldline.state", {"c_st": c_st, "p_st": p_st})
			if c_days_s != "—" or p_days_s != "—":
				detail_txt += ScreenWords.w("worldline.clock_remaining", {"c_days_s": c_days_s, "p_days_s": p_days_s})
			rvb.add_child(_lbl(detail_txt, 12, Color("#c6d2e6")))
			i_vb.add_child(row_card)

	var st_diffs: Array = report.get("settlement_diffs", [])
	for st_d in st_diffs.slice(0, 2):
		var scard := _dev_card(Color("#192130"), Color("#8c3b24") if (bool(st_d.get("famine_player", false)) and not bool(st_d.get("famine_control", false))) else Color("#33415c"))
		var s_parts: Array[String] = []
		s_parts.append(ScreenWords.w("worldline.foodsec", {"food_security_contro": "%.0f" % [float(st_d["food_security_control"]) * 100.0], "food_security_player": "%.0f" % [float(st_d["food_security_player"]) * 100.0]}))
		s_parts.append(ScreenWords.w("worldline.unrest", {"unrest_control": "%.0f" % [float(st_d["unrest_control"]) * 100.0], "unrest_player": "%.0f" % [float(st_d["unrest_player"]) * 100.0]}))
		var fam_c := bool(st_d.get("famine_control", false))
		var fam_p := bool(st_d.get("famine_player", false))
		if fam_c != fam_p:
			s_parts.append(ScreenWords.w("worldline.famine", {"fam_c": "YES" if fam_c else "NO", "fam_p": "YES" if fam_p else "NO"}))
		var r_delta := int(st_d.get("ruined_delta", 0))
		if r_delta != 0:
			s_parts.append(ScreenWords.w("worldline.ruined", {"r_delta": "%+d" % [r_delta]}))
		scard.add_child(_lbl(ScreenWords.w("worldline.settlement_2", {"name": String(st_d["name"]), "join": "  |  ".join(s_parts)}), 12, Color("#d4deee"), true))
		i_vb.add_child(scard)

	var car_limit := 2 if st_diffs.is_empty() else 1
	for cd in (report.get("caravan_diffs", []) as Array).slice(0, car_limit):
		var ccard := _dev_card(Color("#192130"), Color("#33415c"))
		ccard.add_child(_lbl(_format_caravan_diff_line(cd), 12, Color("#b8d4f0"), true))
		i_vb.add_child(ccard)

	# 3. Bottom Row: Left = Worldline Causal Graph (why()), Right = Chronicle Book Side-by-Side Diff
	var bot_row := HBoxContainer.new()
	bot_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_row.size_flags_stretch_ratio = 0.95
	bot_row.add_theme_constant_override(&"separation", 12)
	_root_vb.add_child(bot_row)

	var why_card := _dev_card(Color("#151b27"), Color("#2a354b"))
	why_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	why_card.size_flags_stretch_ratio = 1.05
	bot_row.add_child(why_card)
	var w_vb := VBoxContainer.new()
	w_vb.add_theme_constant_override(&"separation", 6)
	why_card.add_child(w_vb)
	w_vb.add_child(_lbl(ScreenWords.w("worldline.causal_worldline_chain"), 15, Color("#ffae66")))

	var wl_evs: Array = report.get("worldline_events", [])
	# Pick the deepest causal chain event first so the viewer displays the full multi-hop causal tree!
	var sorted_wl := wl_evs.duplicate()
	sorted_wl.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := (a.get("why", []) as Array).size()
		var db := (b.get("why", []) as Array).size()
		if da != db:
			return da > db
		return int(a["id"]) > int(b["id"])
	)
	if sorted_wl.is_empty():
		w_vb.add_child(_lbl(ScreenWords.w("worldline.no_player_linked_worldline"), 13, Color("#8b96a8")))
	else:
		for wi in mini(2, sorted_wl.size()):
			var we: Dictionary = sorted_wl[wi]
			var wc := _dev_card(Color("#1d2436"), Color("#8a3921"))
			var wcv := VBoxContainer.new()
			wcv.add_theme_constant_override(&"separation", 3)
			wc.add_child(wcv)
			var wchain: Array = we.get("why", [])
			wcv.add_child(_lbl(ScreenWords.w("worldline.event_depth_worldline_true", {"id": int(int(we["id"]) & 0xFFFFFFFF), "wchain": wchain.size()}), 12, Color("#ffb370")))
			for hi in mini(4, wchain.size()):
				var prefix := "● " if hi == 0 else ("   ".repeat(hi) + ScreenWords.w("worldline.caused_by"))
				var hcol := Color("#fff0d4") if hi == 0 else (Color("#ff9e78") if hi == wchain.size() - 1 else Color("#c9d4e6"))
				wcv.add_child(_lbl(prefix + _ChronicleFormat.format_why_line(String(wchain[hi])), 12, hcol, true))
			w_vb.add_child(wc)

	var book_card := _dev_card(Color("#151b27"), Color("#2a354b"))
	book_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_card.size_flags_stretch_ratio = 0.95
	bot_row.add_child(book_card)
	var bk_vb := VBoxContainer.new()
	bk_vb.add_theme_constant_override(&"separation", 6)
	book_card.add_child(bk_vb)
	var bdiff: Dictionary = report.get("chronicle_book_diff", {})
	bk_vb.add_child(_lbl(ScreenWords.w("worldline.chronicle_book_annals_diff", {"distinct": (ScreenWords.w("worldline.distinct") if bool(bdiff.get("distinct", false)) else ScreenWords.w("worldline.identical"))}), 15, Color("#8be9fd")))

	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override(&"separation", 8)
	bk_vb.add_child(cols)

	var c_box := _dev_card(Color("#1a2232"), Color("#304c70"))
	c_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(c_box)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override(&"separation", 5)
	c_box.add_child(cv)
	cv.add_child(_lbl(ScreenWords.w("worldline.control_annals_no_deed"), 12, Color("#7dd3fc")))
	for ln in (bdiff.get("control_annals_excerpt", []) as Array).slice(0, 4):
		cv.add_child(_bullet_row(String(ln), 11, Color("#b8c4d8")))

	var p_box := _dev_card(Color("#241d1c"), Color("#8c3b24"))
	p_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(p_box)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override(&"separation", 5)
	p_box.add_child(pv)
	pv.add_child(_lbl(ScreenWords.w("worldline.player_worldline_annals"), 12, Color("#ffb370")))
	for ln in (bdiff.get("player_annals_excerpt", []) as Array).slice(0, 4):
		var s := String(ln)
		pv.add_child(_bullet_row(s, 11, Color("#ffe39e") if s.find("[WORLDLINE]") != -1 else Color("#d2c8be")))


static func _format_caravan_diff_line(cd: Dictionary) -> String:
	var parts: Array[String] = []
	parts.append(ScreenWords.w("worldline.caravan", {"id": int(int(cd["id"]) & 0xFFFFFFFF), "control_status": String(cd["control_status"]).to_upper(), "control_dest_name": String(cd["control_dest_name"]), "player_status": String(cd["player_status"]).to_upper(), "player_dest_name": String(cd["player_dest_name"])}))
	var cdelta := float(cd.get("cargo_delta", 0.0))
	var cd_days := int(cd.get("cooldown_delta_days", 0))
	if absf(cdelta) >= 0.05 or cd_days == 0:
		parts.append(ScreenWords.w("worldline.cargo_delta", {"cdelta": "%+.1f" % [cdelta]}))
	if cd_days != 0:
		var cd_lbl := ScreenWords.w("worldline.rebuild_cooldown") if (String(cd["player_status"]) == "idle" and cd_days > 0) else ScreenWords.w("worldline.schedule")
		parts.append("%s %+dd" % [cd_lbl, cd_days])
	return "  |  ".join(parts)


static func _bullet_row(txt: String, sz: int, col: Color) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override(&"separation", 5)
	var b := _lbl("•", sz, col)
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hb.add_child(b)
	hb.add_child(_lbl(txt, sz, col, true))
	return hb


static func _dev_card(bg: Color, bdr: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = bdr
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override(&"panel", sb)
	return p


static func _badge(txt: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override(&"panel", sb)
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", 12)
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
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func _bar_row(tag: String, frac: float, col: Color, val_txt: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 8)
	var tl := _lbl(tag, 12, Color("#b9c6da"))
	tl.custom_minimum_size = Vector2(58, 0)
	hb.add_child(tl)
	var track := ColorRect.new()
	track.color = Color("#263147")
	track.custom_minimum_size = Vector2(360, 14)
	hb.add_child(track)
	var fill := ColorRect.new()
	fill.color = col
	fill.position = Vector2(2, 2)
	fill.size = Vector2(maxf(4.0, 356.0 * clampf(frac, 0.0, 1.0)), 10.0)
	track.add_child(fill)
	hb.add_child(_lbl(val_txt, 12, col))
	return hb
