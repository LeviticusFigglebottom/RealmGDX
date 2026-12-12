extends SceneTree
## M4 Living Valley GDExtension DLL verification (SIM_CONTRACT v0.4 + GAME_PLAN §6 M4).
## Runs headless via chronicle/tests/godot_site against chronicle/build/gdx/chronicle.windows.template_debug.x86_64.dll:
##   godot --headless --path chronicle/tests/godot_site -s res://m4_check.gd -- --out=<file>
func _init() -> void:
	var data := ProjectSettings.globalize_path("res://").path_join("../../../data/config").simplify_path()
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	if not ClassDB.class_exists("Chronicle") or not ClassDB.class_exists("ChronicleView"):
		_finish(out_path, "ERROR: Chronicle or ChronicleView not registered", 2)
		return

	var lines: Array[String] = []
	var ok := true
	var s1: int = (3 << 56) | 1

	# 1. Create world (Old Empire seed 1), capture y0 & y5 hashes for Linux CLI parity.
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	if not ch.create(data.path_join("presets/old_empire.json"), 1, data.path_join("schema.json")):
		_finish(out_path, "ERROR create: " + ch.get_error(), 2)
		return
	var h0: String = ch.state_hash()
	lines.append("HASH y0 " + h0)

	# Read-only ChronicleView facade: must NOT expose world_seed / get_seed!
	var v: Object = ch.view()
	var no_seed_leak: bool = (v != null) and (not v.has_method("get_seed")) and (not v.has_method("world_seed"))
	lines.append("VIEW no_seed_leak=%s" % [str(no_seed_leak)])
	ok = ok and no_seed_leak

	# 2. ANML v1 view & animal_head_seed determinism / bounds
	var s1_anmls: PackedInt64Array = v.animals_in_settlement(s1)
	var at_anmls: PackedInt64Array = v.animals_at(s1)
	var anml_ok: bool = s1_anmls.size() > 0 and s1_anmls.size() == at_anmls.size()
	var a0: Dictionary = v.animal(s1_anmls[0]) if s1_anmls.size() > 0 else {}
	var hs0: int = v.animal_head_seed(s1_anmls[0], 0) if s1_anmls.size() > 0 else 0
	var hs1: int = v.animal_head_seed(s1_anmls[0], 1) if s1_anmls.size() > 0 else 0
	var hs_oob: int = v.animal_head_seed(s1_anmls[0], 999) if s1_anmls.size() > 0 else -1
	var hs_neg: int = v.animal_head_seed(s1_anmls[0], -1) if s1_anmls.size() > 0 else -1
	var hs_hi32: int = v.animal_head_seed(s1_anmls[0], 4294967296) if s1_anmls.size() > 0 else -1
	anml_ok = anml_ok and a0.has("species") and a0.has("plan_seed") and int(a0["plan_seed"]) == hs0 and hs0 > 0
	if int(a0.get("count", 0)) >= 2:
		anml_ok = anml_ok and hs1 > 0 and hs1 != hs0
	anml_ok = anml_ok and hs_oob == 0 and hs_neg == 0 and hs_hi32 == 0 and (not a0.has("world_seed"))
	lines.append("ANML ok=%s s1_count=%d id=%d species=%s count=%d plan_seed=%d head1=%d oob=%d neg=%d hi32=%d" % [
		str(anml_ok), s1_anmls.size(), int(a0.get("id", 0)), str(a0.get("species", "")),
		int(a0.get("count", 0)), hs0, hs1, hs_oob, hs_neg, hs_hi32
	])
	ok = ok and anml_ok

	# 3. Advance to y2: check prices(), caravans/party(), schedule_of(), situations()
	ch.run_years(2)
	var pb: Dictionary = v.prices(s1)
	var pb2: Dictionary = v.get_settlement_prices(s1)
	var goods: Array = pb.get("goods", [])
	var nbs: Array = pb.get("neighbours", [])
	var price_ok: bool = (pb.size() > 0 and pb == pb2 and str(pb.get("goods_set", "")) == "basic8" and goods.size() == 8 and nbs.size() > 0)
	if price_ok:
		var g0: Dictionary = goods[0]
		for req_k in ["index", "core_token", "tags", "base", "price", "price_smoothed", "index_ratio", "trend", "band", "stock", "demand", "last_shock_event"]:
			price_ok = price_ok and g0.has(req_k)
	lines.append("PRICES ok=%s goods=%d neighbours=%d grain_price=%.2f band=%s" % [
		str(price_ok), goods.size(), nbs.size(), float(goods[0].get("price", 0.0)) if goods.size() > 0 else 0.0,
		str(goods[0].get("band", "")) if goods.size() > 0 else ""
	])
	ok = ok and price_ok

	var cars: Array = v.get_active_caravans()
	var car_ok: bool = cars.size() > 0
	var c0: Dictionary = cars[0] if cars.size() > 0 else {}
	var c0_by_id: Dictionary = v.party(int(c0.get("id", 0))) if car_ok else {}
	var near: Array = v.parties_near(Vector2i(int(c0.get("x", 0)), int(c0.get("z", 0))), 64) if car_ok else []
	car_ok = car_ok and c0_by_id.size() > 0 and int(c0_by_id["id"]) == int(c0["id"]) and near.size() >= 1
	car_ok = car_ok and c0.has("origin") and c0.has("destination") and c0.has("progress") and c0.has("guard_strength") and c0.has("status")
	car_ok = car_ok and (c0.get("cargo", PackedFloat32Array()).size() == 8)
	lines.append("CARAVANS ok=%s count=%d near=%d sample_status=%s progress=%d" % [
		str(car_ok), cars.size(), near.size(), str(c0.get("status", "")), int(c0.get("progress", -1))
	])
	ok = ok and car_ok

	var nots: Array = ch.get_notables(5)
	var sch: Dictionary = v.schedule_of(int(nots[0]["id"]), ch.get_tick()) if nots.size() > 0 else {}
	var sch_ok: bool = sch.size() > 0 and sch.has("phase") and sch.has("phase_token") and sch.has("slot_kind") and sch.has("jitter_vox")
	lines.append("SCHEDULE ok=%s phase=%s room=%s slot=%s" % [
		str(sch_ok), str(sch.get("phase_token", "")), str(sch.get("room_kind", "")), str(sch.get("slot_kind", ""))
	])
	ok = ok and sch_ok

	ch.run_years(3) # now at y5
	var h5: String = ch.state_hash()
	lines.append("HASH y5 " + h5)

	# 4. End-to-end M4 Deeds via GDExtension (burn granary -> deliver grain vs un-deeded control!)
	var ch_ctl: Object = ClassDB.instantiate("Chronicle")
	var ch_burn: Object = ClassDB.instantiate("Chronicle")
	var ch_deliv: Object = ClassDB.instantiate("Chronicle")
	for inst in [ch_ctl, ch_burn, ch_deliv]:
		inst.set_threads(4)
		if not inst.create(data.path_join("presets/old_empire.json"), 1, data.path_join("schema.json")):
			_finish(out_path, "ERROR create deed world", 2)
			return
		inst.run_years(2)
		inst.player_join(0, s1, 0)
	# Advance 1 day so player slot is active and agent id is visible
	for inst in [ch_ctl, ch_burn, ch_deliv]:
		inst.advance_days(1)
	var pid: int = int(ch_burn.players()[0]["person"])
	var burn_deed := {
		"slot": 0, "bubble_seq": 1, "agent": pid, "place": s1, "target": s1,
		"action": "DEED_BURN_BUILDING", "good": "grain", "amount": 90, "witnesses": [pid]
	}
	var b_ok1: bool = ch_burn.submit_deed(burn_deed)
	var b_ok2: bool = ch_deliv.submit_deed(burn_deed)
	for inst in [ch_ctl, ch_burn, ch_deliv]:
		inst.advance_days(2)
	var deliv_deed := {
		"slot": 0, "bubble_seq": 2, "agent": pid, "place": s1, "target": s1,
		"action": "DEED_DELIVER_GOODS", "good": "grain", "amount": 4000, "witnesses": [pid]
	}
	var d_ok: bool = ch_deliv.submit_deed(deliv_deed)
	for inst in [ch_ctl, ch_burn, ch_deliv]:
		inst.advance_days(3)

	var p_ctl: float = float(ch_ctl.view().prices(s1)["goods"][0]["price"])
	var p_burn: float = float(ch_burn.view().prices(s1)["goods"][0]["price"])
	var p_deliv: float = float(ch_deliv.view().prices(s1)["goods"][0]["price"])
	var sits_burn: Array = ch_burn.view().get_active_situations(s1)
	var sits_deliv_all: Array = ch_deliv.view().get_all_situations(s1)
	var sits_ctl_all: Array = ch_ctl.view().get_all_situations(s1)

	var burn_short_open := false
	var burn_why_depth := 0
	for s in sits_burn:
		if str(s["kind_token"]) == "shortage" and bool(s["player_linked"]):
			burn_short_open = true
			burn_why_depth = ch_burn.view().why_events(int(s["event"])).size()
	var deliv_short_res := false
	var deliv_why_depth := 0
	for s in sits_deliv_all:
		if str(s["kind_token"]) == "shortage" and str(s["state_token"]) == "resolved" and bool(s["player_linked"]):
			deliv_short_res = true
			deliv_why_depth = ch_deliv.view().why_events(int(s["close_event"])).size()
	var ctl_plr_short := false
	for s in sits_ctl_all:
		if str(s["kind_token"]) == "shortage" and bool(s["player_linked"]):
			ctl_plr_short = true

	var deed_ok: bool = (b_ok1 and b_ok2 and d_ok and
		p_burn > p_ctl * 1.5 and p_deliv < p_burn * 0.75 and
		burn_short_open and burn_why_depth >= 2 and
		deliv_short_res and deliv_why_depth >= 2 and
		(not ctl_plr_short) and
		ch_burn.state_hash() != ch_ctl.state_hash() and
		ch_deliv.state_hash() != ch_burn.state_hash())
	lines.append("DEEDS ok=%s price_ctl=%.2f price_burn=%.2f price_deliv=%.2f burn_open=%s(why=%d) deliv_res=%s(why=%d) ctl_plr=%s" % [
		str(deed_ok), p_ctl, p_burn, p_deliv, str(burn_short_open), burn_why_depth,
		str(deliv_short_res), deliv_why_depth, str(ctl_plr_short)
	])
	ok = ok and deed_ok

	lines.append("M4_GODOT_DLL: " + ("ALL PASS" if ok else "FAIL"))
	_finish(out_path, "\n".join(lines), 0 if ok else 1)

func _finish(out_path: String, text: String, code: int) -> void:
	print(text)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		if fa:
			fa.store_string(text + "\n")
			fa.close()
	quit(code)
