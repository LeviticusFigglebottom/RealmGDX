extends SceneTree
## M10 Second-Theme Gate (Native in `game/themes/`) — deterministic headless gate suite.
## Proves that BOTH `fantasy` AND `prehistoric` run unchanged on the exact same:
##   - `ThemeRegistry`, `ThemeOpRegistry`, `ThemePlannerCore`, `BarterPriceEngine`
##   - C++ `Chronicle` GDExtension + `realm_voxel` DLL (`VoxelVolume` + `VoxelWorld`)
##   - `RealmRng`, `DataRoot`, `Masonry`, `VoxelPalette`, `UiSkin`, `CommandBus`/`CommandOps`/`PlayerSlots`,
##     `SaveGame` Format-3 envelope, and `RigActor` walkability physics!
##
## Run twice for bit-identical determinism:
##   godot --headless --fixed-fps 60 --path game --script res://themes/tests/test_m10_second_theme_gate.gd
## Exit code = number of failed gates.

const WORLD_SEED := 1
const PLAN_SEED := 4242
const VOX := 1.0 / 16.0
const LOT_MARGIN := 12

const CORE_FILES := [
	"res://themes/theme_registry.gd",
	"res://themes/theme_op_registry.gd",
	"res://themes/barter_price_engine.gd",
	"res://themes/planner_core.gd",
]

const CORE_OPS := ["canopy_tree", "ground_pad", "rock_outcrop", "storage_cache"]

const FANTASY_EXTRA := [
	"fantasy", "cottage", "timber_cottage", "market_tavern", "stone_chapel", "framed_cottage",
	"masonry_chapel", "market town", "penny", "pennies", "crowns", "reeve", "bailiff", "monarchy",
	"belfry", "nave", "lantern", "chimney", "parish", "guild", "guildhall",
]

const PREHISTORIC_EXTRA := [
	"prehistoric", "clan", "clans", "taboo", "taboos", "shaman", "shamanism", "bone-shaman",
	"mammoth", "ochre", "jerky", "rib_arch", "hearth_stones", "flint_knap_pit", "bone_lodge",
	"pit_dwelling_shell", "totem_ring", "mammoth_bone_lodge", "pit_dwelling", "totem_hearth_ring",
	"chieftain", "chiefdom", "elder", "totem", "flint", "obsidian", "aurochs", "peat", "amber",
	"camp", "camps", "tipi", "megalith", "trilithon", "pigment", "bone", "hide",
]

var gates: Array[Dictionary] = []
var digest_parts: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func gate(id: String, ok: bool, msg: String) -> void:
	gates.append({"id": id, "ok": ok, "msg": msg})
	print(("  [PASS] " if ok else "  [FAIL] ") + id + " " + msg)


func _run() -> void:
	print("=== M10 SECOND-THEME GATE (NATIVE game/themes/) ===")
	var reg := ThemeRegistry.new()
	var ops := ThemeOpRegistry.new()

	var disc := reg.discover_packs_in_dir(DataRoot.path("themes/prehistoric"))   # the data theme folder (B5)
	var rf := reg.register_pack(FantasyThemeAdapter.build_pack())
	var pre := reg.get_pack("prehistoric")
	var fan := reg.get_pack("fantasy")

	# ------------------------------------------------------------------ A. Zero-core-fork & Hygiene
	print("-- A. Zero-core-fork & hygiene audits --")
	var fantasy_terms := _fantasy_terms(pre)
	var prehistoric_terms := _prehistoric_terms(pre)
	var all_theme_terms := fantasy_terms.duplicate()
	all_theme_terms.append_array(prehistoric_terms)
	var zcf := ThemeRegistry.verify_zero_core_fork(
		CORE_FILES,
		all_theme_terms,
		["res://themes/fantasy/", "res://themes/prehistoric/", "FantasyThemeAdapter", "PrehistoricThemePack", "PrehistoricOps"]
	)
	gate("A1", int(zcf["files_scanned"]) == 4 and bool(zcf["ok"]),
		"zero-core-fork: %d core files, %d theme nouns -> %d hits, %d pack-import hits %s" % [
			int(zcf["files_scanned"]), all_theme_terms.size(), int(zcf["term_violation_count"]),
			int(zcf["import_violation_count"]), _first_zcf(zcf)])

	# Hygiene audit across ALL scripts in game/themes/**
	var all_gd := ThemeRegistry.list_gd_files("res://themes", true)
	var hygiene_hits: Array[String] = []
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	for fpath: String in all_gd:
		var lines := FileAccess.get_file_as_string(fpath).split("\n")
		for li in lines.size():
			var ln := lines[li]
			if ln.strip_edges().begins_with("#"):
				continue
			if rx_rng.search(ln) != null:
				hygiene_hits.append("rng:%s:%d" % [fpath.get_file(), li + 1])
			if rx_raw.search(ln) != null and not fpath.contains("/tests/"):      # a test's hands press keys: that is what they are for
				hygiene_hits.append("raw_input:%s:%d" % [fpath.get_file(), li + 1])
			if rx_ser.search(ln) != null:
				hygiene_hits.append("forbidden_ser:%s:%d" % [fpath.get_file(), li + 1])
	gate("A2", all_gd.size() >= 8 and hygiene_hits.is_empty(),
		"hygiene across %d scripts in game/themes/**: 0 raw RNG, 0 raw keys/mouse, 0 forbidden serialization (hits=%s)" % [
			all_gd.size(), hygiene_hits])

	# ------------------------------------------------------------------ B. Discovery, Validation & Active Switching
	print("-- B. ThemeRegistry discovery, validation & switching --")
	var sw1 := reg.switch_theme("fantasy")
	var active1 := reg.get_active_theme_id()
	var sw2 := reg.switch_theme("prehistoric")
	var active2 := reg.get_active_theme_id()
	var sw_bad := reg.switch_theme("nonexistent_theme")
	var bad_cur: Dictionary = pre.duplicate(true)
	bad_cur.erase("currency")
	var bad_tok: Dictionary = pre.duplicate(true)
	((bad_tok["goods"] as Dictionary)["items"] as Array)[2]["core_token"] = "METAL"
	var bad_struct: Dictionary = pre.duplicate(true)
	((bad_struct["structures"] as Dictionary)["role_to_type"] as Dictionary)["shrine"] = "no_such_type"
	var v_bc := reg.validate_pack(bad_cur)
	var v_bt := reg.validate_pack(bad_tok)
	var v_bs := reg.validate_pack(bad_struct)
	gate("B1", bool(disc["ok"]) and bool(rf["ok"]) and (disc["registered"] as Array).has("prehistoric")
			and bool(sw1["ok"]) and active1 == "fantasy" and bool(sw2["ok"]) and active2 == "prehistoric"
			and not bool(sw_bad["ok"]) and reg.get_active_theme_id() == "prehistoric",
		"discovered prehistoric JSON + registered DataRoot fantasy (%d repo files); switching fantasy<->prehistoric ok; bad theme rejected (%s)" % [
			(fan.get("repo_files_loaded", []) as Array).size(), sw_bad.get("error", "")])
	gate("B2", not bool(v_bc["ok"]) and not bool(v_bt["ok"]) and not bool(v_bs["ok"])
			and _has(v_bc["errors"], "missing_domain:currency")
			and _has(v_bt["errors"], "good_core_token_mismatch:2:METAL")
			and _has(v_bs["errors"], "structure_role_missing_blueprint:shrine->no_such_type"),
		"validation negative controls rejected: %s | %s | %s" % [v_bc["errors"], v_bt["errors"], v_bs["errors"]])

	# ------------------------------------------------------------------ C. Live Chronicle Economy & BarterPriceEngine
	print("-- C. Live Chronicle prices & coin vs pure barter --")
	var ch: Object = ClassDB.instantiate("Chronicle")
	var created: bool = ch.create(DataRoot.preset_path("old_empire"), WORLD_SEED, DataRoot.schema_path())
	ch.advance_days(30)
	var setts: Array = ch.get_settlements()
	var sid: int = int((setts[0] as Dictionary)["id"]) if not setts.is_empty() else 0
	var live := BarterPriceEngine.snapshot_from_chronicle(ch, sid)
	var sim_hash_before := String(ch.state_hash())
	var mk_f := BarterPriceEngine.present_market(live, fan)
	var mk_p := BarterPriceEngine.present_market(live, pre)
	var sim_hash_after := String(ch.state_hash())

	var tok_ok := true
	for i in 8:
		var ct := String((live["goods"] as Array)[i]["core_token"])
		if ct != String(ThemeRegistry.resolve_good_by_index(pre, i).get("core_token", "")) or ct != String(ThemeRegistry.resolve_good_by_index(fan, i).get("core_token", "")):
			tok_ok = false
	var named_barter_ok := true
	for gid: String in ["smoked_meat", "flint", "obsidian", "mammoth_hide", "amber"]:
		if ThemeRegistry.resolve_good_by_id(pre, gid).is_empty():
			named_barter_ok = false
	gate("C1", created and bool(live["ok"]) and tok_ok and named_barter_ok,
		"Chronicle live settlement=%d tick=%d; 8/8 core_tokens aligned; all 5 barter goods (smoked_meat/flint/obsidian/mammoth_hide/amber) resolved" % [sid, int(live["tick"])])

	var raw_same := (mk_f["raw_prices"] as Array) == (mk_p["raw_prices"] as Array)
	gate("C2", raw_same and not bool(mk_f["is_barter"]) and bool(mk_p["is_barter"])
			and int(mk_p["minted_units"]) == 0 and not bool(mk_p["currency_minted"])
			and sim_hash_before == sim_hash_after,
		"identical Chronicle price vector under fantasy (coin) & prehistoric (barter, minted=0); Chronicle hash untouched %s" % sim_hash_after)

	var self_ok := true
	var inv_err := 0.0
	var trans_err := 0.0
	var mat: Array = mk_p["ratio_matrix"]
	for a in 8:
		if float((mat[a] as Array)[a]) != 1.0:
			self_ok = false
		for b in 8:
			inv_err = maxf(inv_err, absf(float((mat[a] as Array)[b]) * float((mat[b] as Array)[a]) - 1.0))
			for c in 8:
				var lhs := float((mat[a] as Array)[b]) * float((mat[b] as Array)[c])
				var rhs := float((mat[a] as Array)[c])
				trans_err = maxf(trans_err, absf(lhs - rhs) / rhs)
	gate("C3", self_ok and inv_err < 1e-12 and trans_err < 1e-12,
		"barter math: self=1, reciprocity err=%s, 512-triple transitivity err=%s (zero arbitrage)" % [inv_err, trans_err])

	var food_idx := int(mk_p["numeraire_index"])
	var formula_err := 0.0
	for i in 8:
		var cq := float((mk_f["entries"] as Array)[i]["quote_value"])
		var cf := float((mk_f["entries"] as Array)[food_idx]["quote_value"])
		var bq := float((mk_p["entries"] as Array)[i]["quote_value"])
		formula_err = maxf(formula_err, absf(bq - cq / cf) / maxf(1e-12, cq / cf))
	var q_by_id := BarterPriceEngine.quote_trade_by_id(mk_p, pre, "mammoth_hide", 2.0, "obsidian")
	gate("C4", food_idx == 0 and String(mk_p["numeraire_good_id"]) == "smoked_meat"
			and formula_err < 1e-12 and bool(q_by_id["ok"]) and float(q_by_id["currency_exchanged"]) == 0.0,
		"numeraire equivalence err=%s; direct barter quote: %s" % [formula_err, q_by_id.get("summary", "")])

	# Scarcity shock + +30 live Chronicle days
	var base_step := BarterPriceEngine.step_daily_prices(live, {}, {}, WORLD_SEED, int(live["tick"]) + 1, 0.0)
	var food_stock := float((live["goods"] as Array)[0]["stock"])
	var shock_step := BarterPriceEngine.step_daily_prices(live, {0: food_stock * 0.05}, {}, WORLD_SEED, int(live["tick"]) + 1, 0.0)
	var b_f := BarterPriceEngine.present_market(base_step, fan)
	var s_f := BarterPriceEngine.present_market(shock_step, fan)
	var b_p := BarterPriceEngine.present_market(base_step, pre)
	var s_p := BarterPriceEngine.present_market(shock_step, pre)
	var shock_ok := true
	for i in range(1, 8):
		if not (float((s_p["entries"] as Array)[i]["quote_value"]) < float((b_p["entries"] as Array)[i]["quote_value"])):
			shock_ok = false
		if float((s_f["entries"] as Array)[i]["quote_value"]) != float((b_f["entries"] as Array)[i]["quote_value"]):
			shock_ok = false
	ch.advance_days(30)
	var live2 := BarterPriceEngine.snapshot_from_chronicle(ch, sid)
	var mk_p2 := BarterPriceEngine.present_market(live2, pre)
	gate("C5", shock_ok and (s_f["raw_prices"] as Array) == (s_p["raw_prices"] as Array)
			and (mk_p2["raw_prices"] as Array) != (mk_p["raw_prices"] as Array) and int(live2["tick"]) > int(live["tick"]),
		"food scarcity shock lowers all other goods in meat-bundles while coin quotes stay isolated; live Chronicle +30d moved tick %d->%d" % [
			int(live["tick"]), int(live2["tick"])])

	# ------------------------------------------------------------------ D. ThemeOpRegistry Pluggable Ops
	print("-- D. ThemeOpRegistry pluggable ops & negative controls --")
	var core_ops_before := _str_list(ops.list_ops())
	var fan_mod := ops.register_pack_module(fan)
	var fan_hashes_before := _build_roles(fan, ops)
	var pre_mod := ops.register_pack_module(pre)
	var all_ops := _str_list(ops.list_ops())
	var pre_ops_ok := true
	for oid: String in ["rib_arch", "hearth_stones", "flint_knap_pit", "bone_lodge", "pit_dwelling_shell", "totem_ring", "cave_paint"]:
		if String(ops.get_op_meta(StringName(oid)).get("pack_id", "")) != "prehistoric":
			pre_ops_ok = false
	# B5: the theme also declares ops as data (data/themes/prehistoric/structures/ops.json), post_ring among them.
	var data_ops := ((DataRoot.load_json("themes/prehistoric/structures/ops.json") as Dictionary)["ops"] as Dictionary).size()
	var post_meta := ops.get_op_meta(&"post_ring")
	pre_ops_ok = pre_ops_ok and String(post_meta.get("pack_id", "")) == "prehistoric" and bool(post_meta.get("data_defined", false))
	gate("D1", core_ops_before == CORE_OPS and bool(fan_mod["ok"]) and bool(pre_mod["ok"]) and pre_ops_ok and all_ops.size() == 6 + 7 + data_ops and data_ops > 0,
		"core=%d neutral ops; fantasy +2, prehistoric +7 script + its data ops (rib_arch, ..., post_ring) -> total %d ops" % [
			core_ops_before.size(), all_ops.size()])

	var bogus_plan := {
		"ok": true, "type_id": "bogus", "seed": 1, "lot_size": Vector3i(32, 32, 32),
		"rotated_lot_size": Vector3i(32, 32, 32), "facing": Vector3i(0, 0, 1),
		"ops": [{"op": "ground_pad", "params": {"sx": 32, "sz": 32}}, {"op": "bogus_op", "params": {}}],
	}
	var bogus := ThemePlannerCore.build_structure_in_volume(null, bogus_plan, pre, ops)
	var r_empty := ops.register_op(&"", Callable(self, "gate"))
	var r_badc := ops.register_op(&"x_op", Callable())
	var miss_mod := ops.register_pack_module({"id": "ghost", "ops_module": "res://themes/ghost/none.gd"})
	gate("D2", not bool(bogus["ok"]) and String(bogus["error"]) == "unknown_op:bogus_op"
			and not bool(r_empty["ok"]) and not bool(r_badc["ok"]) and not bool(miss_mod["ok"]),
		"negative controls: unknown_op=%s, empty=%s, bad_callable=%s, missing_mod=%s" % [
			bogus.get("error", ""), r_empty.get("error", ""), r_badc.get("error", ""), miss_mod.get("error", "")])

	# ------------------------------------------------------------------ E. VoxelVolume / VoxelWorld Builds, 0 Floaters, 0 Lot Overflow, 4-Way Facing
	print("-- E. VoxelVolume/Masonry/VoxelWorld builds: 0 floaters, 0 lot overflow, 4-way facing --")
	var pre_builds: Dictionary = {}
	var expect := {
		"shelter": ["mammoth_bone_lodge", "bone_ivory"],
		"dwelling": ["pit_dwelling", "flint"],
		"shrine": ["totem_hearth_ring", "pigment_ochre"],
	}
	var e_ids := {"shelter": "E1", "dwelling": "E2", "shrine": "E3"}
	for role: String in ["shelter", "dwelling", "shrine"]:
		var plan := ThemePlannerCore.plan_building(pre, role, PLAN_SEED, Vector3i(0, 0, 1))
		var padded := _make_padded_volume(plan)
		var b := ThemePlannerCore.build_structure_in_volume(padded["vol"], plan, pre, ops, padded["origin"])
		pre_builds[role] = b
		var flt := _check_floating(b)
		var ovf := _check_lot_overflow(b)
		var sig_role := String((expect[role] as Array)[1])
		var sig_n := int((b.get("role_counts", {}) as Dictionary).get(sig_role, 0))
		var mesh_ok := _check_mesh_build(b)
		gate(String(e_ids[role]),
			bool(b["ok"]) and String(plan["type_id"]) == String((expect[role] as Array)[0])
			and int(b["live_voxels"]) > 20000 and int(flt["floating"]) == 0
			and int(ovf["outside"]) == 0 and int(b["out_of_bounds_attempts"]) == 0
			and sig_n >= 100 and bool(mesh_ok["ok"]),
			"%s -> %s: %d live vox, floaters=%d %s, overflow=%d (oob=%d), %s=%d, mesh surfaces=%d, hash=%s" % [
				role, plan["type_id"], int(b["live_voxels"]), int(flt["floating"]),
				str(flt.get("samples", [])) if int(flt["floating"]) > 0 else "",
				int(ovf["outside"]), int(b["out_of_bounds_attempts"]), sig_role, sig_n,
				int(mesh_ok["surfaces"]), String(b["voxel_hash"]).substr(0, 16)])
		digest_parts.append(["pre_" + role, String(b["voxel_hash"])])

	# Standalone rib_arch + hearth_stones + flint_knap_pit verification + Fantasy 3/3 zero-floater/overflow check
	var fan_ok := true
	var fan_summary: Array[String] = []
	for role: String in ["shelter", "dwelling", "shrine"]:
		var fplan := ThemePlannerCore.plan_building(fan, role, PLAN_SEED, Vector3i(0, 0, 1))
		var fpad := _make_padded_volume(fplan)
		var fb := ThemePlannerCore.build_structure_in_volume(fpad["vol"], fplan, fan, ops, fpad["origin"])
		var fflt := _check_floating(fb)
		var fovf := _check_lot_overflow(fb)
		if not bool(fb["ok"]) or int(fflt["floating"]) != 0 or int(fovf["outside"]) != 0 or int(fb["out_of_bounds_attempts"]) != 0:
			fan_ok = false
		fan_summary.append("%s(flt=%d,ovf=%d)" % [fplan["type_id"], int(fflt["floating"]), int(fovf["outside"])])
	gate("E4", fan_ok, "Fantasy 3/3 structures on unchanged ThemePlannerCore: %s" % ", ".join(fan_summary))

	# 4-way cardinal facing rotation test across all 3 Prehistoric structures
	var facings: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(-1, 0, 0)]
	var rot_ok := true
	var rot_notes: Array[String] = []
	for role: String in ["shelter", "dwelling", "shrine"]:
		var counts: Dictionary = {}
		var rhashes: Dictionary = {}
		var dirs: Array[Vector3i] = []
		for f: Vector3i in facings:
			var rplan := ThemePlannerCore.plan_building(pre, role, PLAN_SEED, f)
			var rpad := _make_padded_volume(rplan)
			var rb := ThemePlannerCore.build_structure_in_volume(rpad["vol"], rplan, pre, ops, rpad["origin"])
			var rflt := _check_floating(rb)
			var rovf := _check_lot_overflow(rb)
			if not bool(rb["ok"]) or int(rflt["floating"]) != 0 or int(rovf["outside"]) != 0 or Vector3i(rb["door_facing"]) != f:
				rot_ok = false
			counts[int(rb["live_voxels"])] = true
			rhashes[String(rb["voxel_hash"])] = true
			dirs.append(rb["door_facing"])
		if counts.size() != 1 or rhashes.size() != 4:
			rot_ok = false
		rot_notes.append("%s(4_facings,same_count=%s,4_hashes=%d)" % [role, str(counts.size() == 1), rhashes.size()])
	gate("E5", rot_ok, "4-way cardinal facing (+Z/+X/-Z/-X), 0 floaters & 0 overflow on all 12 builds: %s" % ", ".join(rot_notes))

	# Determinism + VoxelWorld import/extract round-trip
	var rebuild := ThemePlannerCore.build_structure_in_volume(null, ThemePlannerCore.plan_building(pre, "shelter", PLAN_SEED), pre, ops)
	var rebuild2 := ThemePlannerCore.build_structure_in_volume(null, ThemePlannerCore.plan_building(pre, "shelter", PLAN_SEED), pre, ops)
	var other_seed := ThemePlannerCore.build_structure_in_volume(null, ThemePlannerCore.plan_building(pre, "shelter", PLAN_SEED + 1), pre, ops)
	var vw: Object = ClassDB.instantiate("VoxelWorld")
	var wb := ThemePlannerCore.build_structure_in_world(vw, ThemePlannerCore.plan_building(pre, "shelter", PLAN_SEED), pre, ops, Vector3i(0, 0, 0))
	var ex: Dictionary = vw.call("extract_volume", Vector3i.ZERO, wb["rotated_lot_size"])
	var ex_vol: VoxelVolume = ex.get("volume", null)
	var ex_nz := _count_nonzero(ex_vol) if ex_vol != null else -1
	gate("E6", String(rebuild["voxel_hash"]) == String(rebuild2["voxel_hash"])
			and String(other_seed["voxel_hash"]) != String(rebuild["voxel_hash"])
			and bool(wb["ok"]) and ex_nz == int(wb["live_voxels"]),
		"determinism identical (%s), seed+1 differs; VoxelWorld import/extract round-trip %d/%d non-air vox" % [
			String(rebuild["voxel_hash"]).substr(0, 16), ex_nz, int(wb["live_voxels"])])

	# Unload prehistoric ops: prehistoric fails cleanly while fantasy stays bit-identical
	var removed := ops.unregister_pack_module(pre)
	var after_unload := ThemePlannerCore.build_structure_in_volume(null, ThemePlannerCore.plan_building(pre, "shelter", PLAN_SEED), pre, ops)
	var fan_hashes_after := _build_roles(fan, ops)
	gate("D3", removed == 7 + data_ops and not ops.has_op(&"rib_arch") and not ops.has_op(&"post_ring") and not bool(after_unload["ok"])
			and fan_hashes_after == fan_hashes_before and fan_hashes_before.size() == 3,
		"unload prehistoric removed %d ops; mammoth_bone_lodge fails '%s'; fantasy 3/3 hashes bit-identical" % [
			removed, after_unload.get("error", "")])
	digest_parts.append(["fantasy_hashes", fan_hashes_after])
	ops.register_pack_module(pre)

	# ------------------------------------------------------------------ F. Real RigActor Walkability Gate (CommandBus)
	print("-- F. Real RigActor walkability gate (all 3 Prehistoric buildings) --")
	for role: String in ["shelter", "dwelling", "shrine"]:
		var b: Dictionary = pre_builds[role]
		var wr: Dictionary = await _test_rig_actor_walk(b)
		var fid := "F1" if role == "shelter" else ("F2" if role == "dwelling" else "F3")
		gate(fid, bool(wr["arrived"]) and int(wr["falls"]) == 0 and int(wr["air_steps"]) == 0,
			"%s RigActor walk (%s -> %s): arrived=%s, dist=%.2fm, falls=%d, ground_steps=%d, air_steps=%d" % [
				b["type_id"], wr["start"], wr["end"], str(wr["arrived"]),
				float(wr["dist_m"]), int(wr["falls"]), int(wr["ground_steps"]), int(wr["air_steps"])])

	# ------------------------------------------------------------------ G. UiSkin Prehistoric Reskin (WCAG >= 4.5:1)
	print("-- G. UiSkin Prehistoric reskin & WCAG >= 4.5:1 --")
	var ui_val := PrehistoricThemePack.validate_ui_skin(1080, 1.0)
	var ui_theme := PrehistoricThemePack.build_ui_theme(1.0, 1080)
	var fan_ui_val := UiSkin.validate_skin_spec(fan["ui_skin"], 1080, 1.0)
	gate("G1", bool(ui_val["ok"]) and float(ui_val["contrast"]) >= 4.5 and float(ui_val["muted_contrast"]) >= 4.5
			and ui_theme != null and String(ui_theme.get_meta("skin_id", "")) == "prehistoric_ochre"
			and bool(ui_theme.get_meta("upright_text", false)) and bool(fan_ui_val["ok"]),
		"Prehistoric UiSkin passes WCAG AA: body=%.2f:1, muted=%.2f:1, margin=%dpx, material=%s, frame=%s (fantasy=%.2f:1)" % [
			float(ui_val["contrast"]), float(ui_val["muted_contrast"]), int(ui_val["min_margin"]),
			String(ui_theme.get_meta("material", "")), String(ui_theme.get_meta("frame", "")),
			float(fan_ui_val["contrast"])])

	# ------------------------------------------------------------------ H. Rules, Shamanism, Clans & Zero-Leak Text
	print("-- H. Rules/taboos, shamanism, migration & generated text --")
	var rules := ["rule_hearth_sanctity", "rule_seasonal_harvest", "rule_kin_oath"]
	var sf := ThemePlannerCore.evaluate_rule_surfaces(rules, fan)
	var sp := ThemePlannerCore.evaluate_rule_surfaces(rules, pre)
	var mech_same := RealmRng.hash_variant(sf["mechanics"]) == RealmRng.hash_variant(sp["mechanics"])
	gate("H1", mech_same and String(sp["rule_term"]) == "taboo" and String(sf["rule_term"]) == "policy"
			and String((sp["surfaced_rules"] as Array)[0]["title"]) != String((sf["surfaced_rules"] as Array)[0]["title"]),
		"identical core rule mechanics hash; surfaced as '%s' (taboo) vs '%s' (policy)" % [
			(sp["surfaced_rules"] as Array)[0]["title"], (sf["surfaced_rules"] as Array)[0]["title"]])

	var shaman_ok := true
	var denied: Array[String] = []
	for sub: String in ["sanctity", "mind"]:
		if not bool(ThemePlannerCore.evaluate_ritual_cast("Substance." + sub, "ward", pre).get("allowed", false)):
			shaman_ok = false
	for sub: String in ["heat", "cold", "charge", "water", "earth"]:
		var rr := ThemePlannerCore.evaluate_ritual_cast("Substance." + sub, "bolt", pre)
		if bool(rr.get("allowed", true)):
			shaman_ok = false
		else:
			denied.append(sub)
	var fan_heat := ThemePlannerCore.evaluate_ritual_cast("Substance.heat", "bolt", fan)
	gate("H2", shaman_ok and denied.size() == 5 and bool(fan_heat["allowed"]),
		"Shamanism allows sanctity+mind, denies 5 elemental substances %s; fantasy still casts heat (%s)" % [
			denied, fan_heat.get("school_name", "")])

	var mig_p := ThemePlannerCore.step_polity_migration(ThemePlannerCore.create_polities(pre, WORLD_SEED, 4), pre, WORLD_SEED, 12)
	var mig_f := ThemePlannerCore.step_polity_migration(ThemePlannerCore.create_polities(fan, WORLD_SEED, 4), fan, WORLD_SEED, 12)
	var set_p := ThemePlannerCore.plan_settlement(pre, WORLD_SEED)
	var set_f := ThemePlannerCore.plan_settlement(fan, WORLD_SEED)
	gate("H3", int(mig_p["total_relocations"]) > 2 * int(mig_f["total_relocations"])
			and bool(set_p["ok"]) and bool(set_f["ok"]) and (set_p["lots"] as Array).size() == 3,
		"data-driven migration: clans %d relocations (fissions=%d) vs kingdoms %d; settlement plans 3/3 lots both themes" % [
			int(mig_p["total_relocations"]), int(mig_p["total_fissions"]), int(mig_f["total_relocations"])])
	digest_parts.append(["migration", int(mig_p["total_relocations"]), int(mig_f["total_relocations"])])

	var lines_p := _gen_lines(pre, mk_p)
	var lines_f := _gen_lines(fan, mk_f)
	var lint_p := ThemeRegistry.lint_texts_for_terms(lines_p, fantasy_terms)
	var lint_f := ThemeRegistry.lint_texts_for_terms(lines_f, fantasy_terms)
	var planted := lines_p.duplicate()
	planted[4] = String(planted[4]) + " The king wants coin."
	var lint_planted := ThemeRegistry.lint_texts_for_terms(planted, fantasy_terms)
	var unresolved := 0
	for s: String in lines_p:
		if s.contains("{") or s.contains("}"):
			unresolved += 1
	gate("H4", lines_p.size() == 20 and bool(lint_p["ok"]) and unresolved == 0
			and int(lint_f["violation_count"]) >= 5 and int(lint_planted["violation_count"]) == 2,
		"20 prehistoric lines: 0 fantasy hits, 0 unresolved tokens; negatives: fantasy=%d hits, planted=%d hits" % [
			int(lint_f["violation_count"]), int(lint_planted["violation_count"])])
	digest_parts.append(["lines", lines_p])

	# ------------------------------------------------------------------ I. 2-Player Barter Isolation & SaveGame Format-3 Envelope
	print("-- I. 2-player CommandBus barter isolation & SaveGame Format-3 round-trip --")
	var ses_a := _make_session()
	var snap0 := ses_a.export_snapshot()
	_submit_barter_script(ses_a, false)
	var res_a := ses_a.flush_tick(mk_p)
	var p0 := ses_a.get_player_state(0)
	var p1 := ses_a.get_player_state(1)
	var all_res_ok := true
	var coins := 0.0
	for r: Dictionary in res_a:
		if not bool(r.get("ok", false)):
			all_res_ok = false
		if r.has("quote"):
			coins += absf(float((r["quote"] as Dictionary)["currency_exchanged"]))
	var p1_inv_same := RealmRng.hash_variant(p1["inventory"]) == RealmRng.hash_variant((snap0["slots"] as Dictionary)["1"]["inventory"])
	var conserve := 0.0
	for th: Dictionary in (p0["trade_history"] as Array):
		var rp_arr: Array = mk_p["raw_prices"]
		conserve = maxf(conserve, absf(float(th["offer_qty"]) * float(rp_arr[int(th["offer_index"])]) - float(th["receive_qty"]) * float(rp_arr[int(th["request_index"])])))
	gate("I1", all_res_ok and coins == 0.0 and float(p0["currency_balance"]) == 0.0 and float(p1["currency_balance"]) == 0.0
			and (p0["trade_history"] as Array).size() == 2 and conserve < 1e-9
			and p1_inv_same and (p1["active_quests"] as Array).size() == 1 and (p0["active_quests"] as Array).is_empty(),
		"2-player CommandBus barter isolation: 2 zero-coin swaps on slot 0 (err=%s), slot 1 inventory untouched, quest isolated" % conserve)

	var ses_b := _make_session()
	_submit_barter_script(ses_b, true)
	ses_b.flush_tick(mk_p)
	var spoof := ses_a.submit_command(1, 1001, 3, &"theme_observe_rule", {"rule_id": "rule_hearth_sanctity"})
	var stale := ses_a.submit_command(0, 1001, 1, &"theme_observe_rule", {"rule_id": "rule_hearth_sanctity"})
	var unk_slot := ses_a.submit_command(5, 1005, 1, &"theme_observe_rule", {"rule_id": "rule_hearth_sanctity"})
	gate("I2", ses_a.state_hash() == ses_b.state_hash() and not spoof.is_empty() and not stale.is_empty() and not unk_slot.is_empty(),
		"arrival-order invariance (%s); CommandBus rejected spoof (%s), stale seq (%s), unknown slot (%s)" % [
			ses_a.state_hash().substr(0, 16), spoof, stale, unk_slot])

	# Canonical SaveGame Format-3 RLMSAVE envelope round-trip (ZERO var_to_bytes!)
	var env_build := ses_a.save_to_envelope(reg, mk_p)
	var env_bytes: PackedByteArray = env_build.get("bytes", PackedByteArray())
	var save_path := "user://m10_prehistoric_test.rlmsav"
	var fw := FileAccess.open(save_path, FileAccess.WRITE)
	fw.store_buffer(env_bytes)
	fw.close()
	var disk_bytes := FileAccess.get_file_as_bytes(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var restored := ThemePlannerCore.ThemeSession.restore_from_envelope(disk_bytes)
	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 5] = bad_crc[bad_crc.size() - 5] ^ 0xFF
	var r_bad_magic := ThemePlannerCore.ThemeSession.restore_from_envelope(bad_magic)
	var r_bad_crc := ThemePlannerCore.ThemeSession.restore_from_envelope(bad_crc)
	gate("I3", bool(env_build["ok"]) and bool(restored["ok"])
			and String((restored["header"] as Dictionary)["theme_id"]) == "prehistoric"
			and String(restored["state_hash"]) == ses_a.state_hash()
			and bool((restored["econ_shared"] as Dictionary).get("is_barter", false))
			and not bool(r_bad_magic["ok"]) and not bool(r_bad_crc["ok"]),
		"SaveGame Format-3 RLMSAVE round-trip (%d bytes): theme_id='prehistoric', state_hash %s == live; corrupt magic/CRC rejected" % [
			env_bytes.size(), String(restored.get("state_hash", "?")).substr(0, 16)])
	digest_parts.append(["session", ses_a.state_hash()])

	# ------------------------------------------------------------------ Summary
	var digest := RealmRng.hash_variant(digest_parts)
	var fails := 0
	for g: Dictionary in gates:
		if not bool(g["ok"]):
			fails += 1
	print("M10 DIGEST %s" % digest)
	print("=== M10 SECOND-THEME GATE RESULT: %d/%d PASS ===" % [gates.size() - fails, gates.size()])

	var out_dir := ProjectSettings.globalize_path("res://themes/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var fo := FileAccess.open(out_dir.path_join("m10_prehistoric_gates.json"), FileAccess.WRITE)
	fo.store_string(JSON.stringify({
		"suite": "m10_second_theme_gate",
		"pass": gates.size() - fails,
		"total": gates.size(),
		"digest": digest,
		"gates": gates,
	}, "  ", false) + "\n")
	fo.close()
	quit(fails)


# ===================================================================== Voxel, Physics & Test Helpers

func _make_padded_volume(plan: Dictionary) -> Dictionary:
	var rot_lot: Vector3i = plan["rotated_lot_size"]
	var origin := Vector3i(LOT_MARGIN, 4, LOT_MARGIN)
	var vsize := Vector3i(rot_lot.x + LOT_MARGIN * 2, rot_lot.y + 8, rot_lot.z + LOT_MARGIN * 2)
	var vol := VoxelVolume.new()
	vol.create(vsize)
	return {"vol": vol, "origin": origin, "size": vsize}


func _check_lot_overflow(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["origin"]
	var rot_lot: Vector3i = b["rotated_lot_size"]
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var x0 := origin.x
	var x1 := origin.x + rot_lot.x
	var y0 := origin.y
	var y1 := origin.y + rot_lot.y
	var z0 := origin.z
	var z1 := origin.z + rot_lot.z
	for y in range(sz.y):
		var y_in := y >= y0 and y < y1
		var vy := y * szz
		for z in range(sz.z):
			var yz_in := y_in and z >= z0 and z < z1
			var row_v := sx * (z + vy)
			if yz_in:
				for x in range(0, x0):
					if data[x + row_v] != 0:
						outside += 1
				for x in range(x1, sx):
					if data[x + row_v] != 0:
						outside += 1
			else:
				for x in range(0, sx):
					if data[x + row_v] != 0:
						outside += 1
	return {"outside": outside}


## Strict 6-connected BFS from ground layers (y <= ground_y) verifying ZERO floating voxels.
func _check_floating(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["origin"]
	var rot_lot: Vector3i = b["rotated_lot_size"]
	var ground_y := int(b["ground_y"])
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := origin.x
	var x1 := origin.x + rot_lot.x
	var y0 := origin.y
	var y1 := origin.y + rot_lot.y
	var z0 := origin.z
	var z1 := origin.z + rot_lot.z
	var lx := x1 - x0
	var ly := y1 - y0
	var lz := z1 - z0
	var n := lx * ly * lz
	var stride_z := lx
	var stride_y := lx * lz

	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var q := PackedInt32Array()
	q.resize(n)
	var q_tail := 0
	var total := 0

	for y in range(y0, y1):
		var vy := y * sz.z
		var ly_off := (y - y0) * stride_y
		var grounded := y <= ground_y
		for z in range(z0, z1):
			var row_v := sz.x * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				if data[x + row_v] != 0:
					var idx := lz_off + (x - x0)
					is_s[idx] = 1
					total += 1
					if grounded:
						visited[idx] = 1
						q[q_tail] = idx
						q_tail += 1

	var head := 0
	while head < q_tail:
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var cy := idx / stride_y
		var cz := rem / stride_z
		var cx := rem % stride_z
		if cx > 0 and visited[idx - 1] == 0 and is_s[idx - 1] == 1:
			visited[idx - 1] = 1; q[q_tail] = idx - 1; q_tail += 1
		if cx + 1 < lx and visited[idx + 1] == 0 and is_s[idx + 1] == 1:
			visited[idx + 1] = 1; q[q_tail] = idx + 1; q_tail += 1
		if cz > 0 and visited[idx - stride_z] == 0 and is_s[idx - stride_z] == 1:
			visited[idx - stride_z] = 1; q[q_tail] = idx - stride_z; q_tail += 1
		if cz + 1 < lz and visited[idx + stride_z] == 0 and is_s[idx + stride_z] == 1:
			visited[idx + stride_z] = 1; q[q_tail] = idx + stride_z; q_tail += 1
		if cy > 0 and visited[idx - stride_y] == 0 and is_s[idx - stride_y] == 1:
			visited[idx - stride_y] = 1; q[q_tail] = idx - stride_y; q_tail += 1
		if cy + 1 < ly and visited[idx + stride_y] == 0 and is_s[idx + stride_y] == 1:
			visited[idx + stride_y] = 1; q[q_tail] = idx + stride_y; q_tail += 1

	var flt_samples: Array = []
	for idx in range(n):
		if is_s[idx] == 1 and visited[idx] == 0 and flt_samples.size() < 12:
			var rem := idx % stride_y
			flt_samples.append(Vector3i(rem % stride_z, idx / stride_y, rem / stride_z))
	return {"total": total, "grounded": q_tail, "floating": total - q_tail, "samples": flt_samples}


func _check_mesh_build(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var sz := vol.get_size()
	vol.bake_sky()
	var m := vol.build_mesh(Vector2i(0, 0), Vector2i(sz.x, sz.z), VOX, Vector3.ZERO)
	return {"ok": m != null and m.get_surface_count() >= 1, "surfaces": m.get_surface_count() if m != null else 0}


func _count_nonzero(vol: VoxelVolume) -> int:
	var nz := 0
	for v: int in vol.get_data():
		if v != 0:
			nz += 1
	return nz


## Real RigActor physics walk test through CommandBus + ActorHost (zero player singletons!).
func _test_rig_actor_walk(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["origin"]
	var rot_lot: Vector3i = b["rotated_lot_size"]
	var scene := Node3D.new()
	root.add_child(scene)

	var step := 64
	for z in range(origin.z, origin.z + rot_lot.z, step):
		for x in range(origin.x, origin.x + rot_lot.x, step):
			var faces := vol.build_collision(
				Vector2i(x, z),
				Vector2i(mini(x + step, origin.x + rot_lot.x), mini(z + step, origin.z + rot_lot.z)),
				VOX, Vector3.ZERO)
			RigWorld.add_collision(scene, faces)

	var host := ActorHost.new()
	host.paused = true
	scene.add_child(host)

	var w_start_v: Vector3i = b["walk_start_world"]
	var w_target_v: Vector3i = b["walk_target_world"]
	var start_pos := Vector3((float(w_start_v.x) + 0.5) * VOX, (float(w_start_v.y) + 0.5) * VOX, (float(w_start_v.z) + 0.5) * VOX)
	var target_pos := Vector3((float(w_target_v.x) + 0.5) * VOX, (float(w_target_v.y) + 0.5) * VOX, (float(w_target_v.z) + 0.5) * VOX)

	var mat := StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	var actor := RigWorld.spawn_actor(scene, start_pos, PI, mat, glow, RigParts.villager(RigWorld.look(0)), &"", 0x0001_0000_0000_0777)
	actor.step_over = true
	var slot := host.join_player(actor)
	var src := host.source_for(slot)

	await physics_frame
	await physics_frame
	for _s in 12:
		host.step(1.0 / 60.0)
		await physics_frame

	var walk_vec := Vector3(target_pos.x - start_pos.x, 0.0, target_pos.z - start_pos.z).normalized()
	src.send(&"move", {"dir": walk_vec})

	var arrived := false
	var falls := 0
	var kill_y := float(origin.y - 2) * VOX
	for _f in 180:
		host.step(1.0 / 60.0)
		await physics_frame
		if actor.global_position.y < kill_y:
			falls += 1
			break
		var flat_dist := Vector2(actor.global_position.x - target_pos.x, actor.global_position.z - target_pos.z).length()
		if flat_dist <= 0.35:
			arrived = true
			break

	var dist_m := Vector2(actor.global_position.x - start_pos.x, actor.global_position.z - start_pos.z).length()
	var end_pos := actor.global_position
	var gs := actor.ground_steps
	var asteps := actor.air_steps

	scene.queue_free()
	await physics_frame
	await physics_frame
	return {
		"arrived": arrived,
		"falls": falls,
		"dist_m": dist_m,
		"ground_steps": gs,
		"air_steps": asteps,
		"start": "(%.2f,%.2f,%.2f)" % [start_pos.x, start_pos.y, start_pos.z],
		"end": "(%.2f,%.2f,%.2f)" % [end_pos.x, end_pos.y, end_pos.z],
	}


func _build_roles(pack: Dictionary, ops: ThemeOpRegistry) -> Array:
	var out: Array = []
	for role: String in ["shelter", "dwelling", "shrine"]:
		var b := ThemePlannerCore.build_structure_in_volume(null, ThemePlannerCore.plan_building(pack, role, PLAN_SEED), pack, ops)
		out.append(String(b.get("voxel_hash", "FAIL:" + String(b.get("error", "")))))
	return out


func _gen_lines(pack: Dictionary, market: Dictionary) -> Array:
	var out: Array = []
	var ratio := "%.2f" % float((market["entries"] as Array)[5]["quote_value"])
	var k := 0
	for topic: String in ["greeting", "trade", "policy", "rumour"]:
		for j in 3:
			out.append(ThemePlannerCore.generate_dialogue_line(pack, topic, {"ratio": ratio}, WORLD_SEED, k * 7 + j))
			k += 1
	var kinds := ["shortage", "feud", "threat", "lost_item"]
	var roles := ["food", "tools", "textile", "prestige", "fuel", "fare", "build", "ore"]
	for q in 8:
		var qb := ThemePlannerCore.generate_quest_brief(pack, kinds[q % 4], roles[q], {}, WORLD_SEED, q)
		out.append("%s: %s" % [qb["title"], qb["brief"]])
	return out


func _make_session() -> ThemePlannerCore.ThemeSession:
	var s := ThemePlannerCore.ThemeSession.new(WORLD_SEED, "prehistoric")
	s.join_player(1001, "prehistoric", {0: 40.0, 6: 12.0}, 0)
	s.join_player(1002, "prehistoric", {7: 3.0}, 1)
	return s


func _submit_barter_script(s: ThemePlannerCore.ThemeSession, reversed: bool) -> void:
	# Submit slot 0 and slot 1 commands interleaved in forward or reversed order; per-slot seq stays 1,2,3.
	var s0_cmds := [
		[0, 1001, 1, &"theme_trade", {"offer_index": 0, "offer_qty": 12.0, "request_index": 5}],
		[0, 1001, 2, &"theme_trade", {"offer_index": 6, "offer_qty": 4.0, "request_index": 7}],
		[0, 1001, 3, &"theme_observe_rule", {"rule_id": "rule_hearth_sanctity"}],
	]
	var s1_cmds := [
		[1, 1002, 1, &"theme_accept_quest", {"quest_id": "q_shortage_0"}],
		[1, 1002, 2, &"theme_break_rule", {"rule_id": "rule_kin_oath"}],
	]
	var order: Array = [s1_cmds, s0_cmds] if reversed else [s0_cmds, s1_cmds]
	for batch: Array in order:
		for c: Array in batch:
			var err := s.submit_command(int(c[0]), int(c[1]), int(c[2]), c[3] as StringName, c[4] as Dictionary)
			if not err.is_empty():
				push_error("Unexpected submit error: %s" % err)


func _fantasy_terms(pre: Dictionary) -> Array:
	var out: Array = []
	for t: Variant in (pre.get("forbidden_fantasy_terms", []) as Array):
		out.append(String(t))
	out.append_array(FANTASY_EXTRA)
	return out


func _prehistoric_terms(pre: Dictionary) -> Array:
	var out: Array = PREHISTORIC_EXTRA.duplicate()
	var pdom: Dictionary = pre["polities"]
	for key: String in ["polity_names", "leader_names", "place_names"]:
		for n: Variant in (pdom.get(key, []) as Array):
			out.append(String(n))
	for row: Variant in ((pre["goods"] as Dictionary)["items"] as Array):
		out.append(String((row as Dictionary)["id"]))
	for tid: Variant in ((pre["structures"] as Dictionary)["types"] as Dictionary).keys():
		out.append(String(tid))
	return out


static func _first_zcf(z: Dictionary) -> String:
	var tvs: Array = z.get("term_violations", [])
	if not tvs.is_empty():
		var v: Dictionary = tvs[0]
		return "first_term: %s:%d '%s'" % [String(v["file"]).get_file(), int(v["line"]), v["term"]]
	var ivs: Array = z.get("import_violations", [])
	if not ivs.is_empty():
		var iv: Dictionary = ivs[0]
		return "first_import: %s:%d '%s'" % [String(iv["file"]).get_file(), int(iv["line"]), iv["needle"]]
	return ""


static func _has(arr: Array, s: String) -> bool:
	for v: Variant in arr:
		if String(v) == s:
			return true
	return false


static func _str_list(arr: Array) -> Array:
	var out: Array = []
	for v: Variant in arr:
		out.append(String(v))
	return out
