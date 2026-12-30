extends SceneTree
## Post-M14 Steampunk Theme Pack #3 — Deterministic Headless Gate Suite (`game/themes/steampunk/`).
## Verifies:
##   A. 3-way ThemeRegistry coexistence (`fantasy` + `prehistoric` + `steampunk`), zero core forks,
##      zero Fantasy/Prehistoric cross-contamination, and static hygiene across `game/themes/steampunk/**`
##   B. All 6 reusable asymmetric Steampunk ops × 4 cardinal facings (`0` floaters, `0` overflow,
##      palette `< 255`, `rot_diff == 4` distinct hashes)
##   C. All 3 multi-room Steampunk buildings (`boiler_tenement`, `clockwork_foundry`, `airship_mooring_mast`)
##      × 4 facings (`0` floaters, `0` overflow, mesh build, live `RigActor` walkability `0` falls),
##      plus clean unload leaving Fantasy & Prehistoric bit-identical
##   D. Deterministic Steampunk Mechanics (fixed-point int only, zero floats in state/hash):
##      Steam Pressure Network (fuel -> temp -> PSI -> pipe drop -> flywheel torque -> clockwork output),
##      relief venting vs jammed-valve blowback + live C++ `MatterSim` heat/fire/steam reaction,
##      zero-fuel negative control, and wear/oiling maintenance
##   E. Live C++ `Chronicle` Guild Scrip & Brass-Cog exchange via `CommandOps`/`CommandBus`,
##      2-player (`slot 0` vs `slot 1`) isolation & arrival-order invariance,
##      lossless `$i64` export/import & `SaveGame` Format-3 `.rlmsav` round-trip
##   F. Victorian Brass & Soot-Vellum `UiSkin` — WCAG AAA (>= 7.0:1) & Machado (2009) CVD audit
##      via `AccessibilityVerifier`
##
## Run TWICE and assert bit-identical `DETERMINISTIC_DIGEST`:
##   godot --headless --path game --script res://themes/steampunk/tests/test_steampunk_theme_pack.gd
## Exit code = number of failed gates.

const WORLD_SEED := 1
const PLAN_SEED := 7331
const VOX := 1.0 / 16.0
const LOT_MARGIN := 12

const CORE_FILES := [
	"res://themes/theme_registry.gd",
	"res://themes/theme_op_registry.gd",
	"res://themes/barter_price_engine.gd",
	"res://themes/planner_core.gd",
]

const STEAMPUNK_CORE_LEAK_TERMS := [
	"steampunk", "boiler_tenement", "clockwork_foundry", "airship_mooring_mast",
	"riveted_boiler", "pressure_pipe_run", "brass_flywheel", "copper_vent_stack",
	"clockwork_orrery", "gaslamp_post", "anthracite", "chronometer", "dirigible",
	"flywheel", "orrery", "syndicate", "guild_scrip", "brass_cogs",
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
	print("=== POST-M14 STEAMPUNK THEME PACK #3 GATE SUITE ===")
	var reg := ThemeRegistry.new()
	var ops := ThemeOpRegistry.new()

	# Register ALL 3 themes simultaneously on unchanged core!
	var r_fan := reg.register_pack(FantasyThemeAdapter.build_pack())
	var r_fan_ops := ops.register_pack_module(reg.get_pack("fantasy"))
	var r_pre := PrehistoricThemePack.register_into(reg, ops)
	var r_stm := SteampunkPack.register(reg, ops)

	var fan := reg.get_pack("fantasy")
	var pre := reg.get_pack("prehistoric")
	var stm := reg.get_pack("steampunk")

	# ------------------------------------------------------------------ A. 3-Way Coexistence, Zero-Core-Fork, Hygiene
	print("-- A. 3-way ThemeRegistry coexistence, zero-core-fork & hygiene --")
	var ids := reg.list_pack_ids()
	var sw_f := reg.switch_theme("fantasy")
	var sw_p := reg.switch_theme("prehistoric")
	var sw_s := reg.switch_theme("steampunk")
	var all_op_names := _str_list(ops.list_ops())
	var stm_ops_tagged := true
	var expected_stm_ops := [
		"riveted_boiler", "pressure_pipe_run", "brass_flywheel",
		"copper_vent_stack", "clockwork_orrery", "gaslamp_post",
		"boiler_tenement_shell", "clockwork_foundry_shell", "airship_mooring_mast_shell",
	]
	for oid: String in expected_stm_ops:
		if String(ops.get_op_meta(StringName(oid)).get("pack_id", "")) != "steampunk":
			stm_ops_tagged = false
	# Expect 4 core + 2 fantasy + 7 prehistoric (its newest: cave_paint) + 9 steampunk ops in script, and every op the prehistoric theme declares
	# as data (B5: post_ring, then its camp's); 0 collisions.
	var scripted := all_op_names.filter(func(o: String) -> bool: return not bool(ops.get_op_meta(StringName(o)).get("data_defined", false))).size()
	var declared := (DataRoot.load_json("themes/prehistoric/structures/ops.json")["ops"] as Dictionary).size()
	gate("A1",
		bool(r_fan["ok"]) and bool(r_fan_ops["ok"]) and bool(r_pre["ok"]) and bool(r_stm["ok"])
		and ids == ["fantasy", "prehistoric", "steampunk"]
		and bool(sw_f["ok"]) and bool(sw_p["ok"]) and bool(sw_s["ok"])
		and reg.get_active_theme_id() == "steampunk"
		and stm_ops_tagged and scripted == 22 and all_op_names.size() == scripted + declared and bool(ops.get_op_meta(&"post_ring").get("data_defined", false)),
		"3 themes coexisting (%s), switching ok, %d ops registered (%d in script: 4 core + 2 fan + 7 pre + 9 stm; %d declared as data, 0 collisions)" % [
			ids, all_op_names.size(), scripted, declared])
	digest_parts.append(["reg_hashes", fan["registry_hash"], pre["registry_hash"], stm["registry_hash"]])

	var zcf := ThemeRegistry.verify_zero_core_fork(
		CORE_FILES,
		STEAMPUNK_CORE_LEAK_TERMS,
		["res://themes/steampunk/", "SteampunkPack", "SteampunkOps", "SteampunkMechanics"]
	)
	gate("A2", int(zcf["files_scanned"]) == 4 and bool(zcf["ok"]),
		"zero-core-fork across %d core files: %d term hits, %d import hits" % [
			int(zcf["files_scanned"]), int(zcf["term_violation_count"]), int(zcf["import_violation_count"])])

	# Cross-contamination lint across 20 generated Steampunk dialogue & quest lines
	var ch_tmp: Object = ClassDB.instantiate("Chronicle")
	ch_tmp.create(DataRoot.preset_path("old_empire"), WORLD_SEED, DataRoot.schema_path())
	ch_tmp.advance_days(30)
	var setts_tmp: Array = ch_tmp.get_settlements()
	var sid_tmp: int = int((setts_tmp[0] as Dictionary)["id"]) if not setts_tmp.is_empty() else 0
	var live_tmp := BarterPriceEngine.snapshot_from_chronicle(ch_tmp, sid_tmp)
	var mk_stm := BarterPriceEngine.present_market(live_tmp, stm)

	var stm_lines := _gen_lines(stm, mk_stm)
	var forb_fan: Array = stm.get("forbidden_fantasy_terms", [])
	var forb_pre: Array = stm.get("forbidden_prehistoric_terms", [])
	var lint_fan := ThemeRegistry.lint_texts_for_terms(stm_lines, forb_fan)
	var lint_pre := ThemeRegistry.lint_texts_for_terms(stm_lines, forb_pre)
	var planted := stm_lines.duplicate()
	planted[2] = String(planted[2]) + " The king hunts mammoth with flint."
	var lint_p_fan := ThemeRegistry.lint_texts_for_terms(planted, forb_fan)
	var lint_p_pre := ThemeRegistry.lint_texts_for_terms(planted, forb_pre)
	var unresolved := 0
	for ln: String in stm_lines:
		if ln.contains("{") or ln.contains("}"):
			unresolved += 1
	gate("A3",
		stm_lines.size() == 20 and bool(lint_fan["ok"]) and bool(lint_pre["ok"]) and unresolved == 0
		and int(lint_p_fan["violation_count"]) >= 1 and int(lint_p_pre["violation_count"]) >= 2,
		"20 steampunk lines: 0 fantasy leaks, 0 prehistoric leaks, 0 unresolved tokens (planted caught: fan=%d, pre=%d)" % [
			int(lint_p_fan["violation_count"]), int(lint_p_pre["violation_count"])])
	digest_parts.append(["stm_lines", stm_lines])

	# Static hygiene lint across all scripts under game/themes/steampunk/**
	var stm_gd := ThemeRegistry.list_gd_files("res://themes/steampunk", true)
	var hygiene := _run_hygiene_lint(stm_gd)
	gate("A4", stm_gd.size() >= 4 and (hygiene["hits"] as Array).is_empty(),
		"static hygiene across %d steampunk scripts: 0 raw keys, 0 singletons, 0 raw RNG, 0 forbidden ser (hits=%s)" % [
			stm_gd.size(), hygiene["hits"]])

	# ------------------------------------------------------------------ B. 6 Reusable Asymmetric Ops × 4 Facings
	print("-- B. 6 reusable asymmetric Steampunk ops (0 floaters, 0 overflow, rot_diff=4) --")
	var facings: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(-1, 0, 0)]
	var op_configs := [
		["riveted_boiler", {"cx": 32, "cz": 32, "length": 14, "radius": 4}],
		["pressure_pipe_run", {"x0": 22, "z0": 26, "x1": 40, "z1": 26, "pipe_y_off": 14, "z_branch": 40}],
		["brass_flywheel", {"cx": 32, "cz": 32, "radius": 8, "hub_y_off": 14}],
		["copper_vent_stack", {"cx": 32, "cz": 32, "height": 44, "base_r": 4}],
		["clockwork_orrery", {"cx": 32, "cz": 32, "height": 22}],
		["gaslamp_post", {"cx": 32, "cz": 32, "height": 28}],
	]
	var op_idx := 0
	for cfg: Array in op_configs:
		op_idx += 1
		var op_name := String(cfg[0])
		var op_params: Dictionary = cfg[1]
		var flt_sum := 0
		var ovf_sum := 0
		var oob_sum := 0
		var pal_max := 0
		var counts: Dictionary = {}
		var hashes: Dictionary = {}
		var hash_list: Array[String] = []
		var all_ok := true
		for f: Vector3i in facings:
			var plan := {
				"ok": true,
				"type_id": "standalone_" + op_name,
				"role": "prop",
				"seed": PLAN_SEED + op_idx * 13,
				"facing": f,
				"rot_steps": ThemeOpRegistry.facing_to_rot_steps(f),
				"lot_size": Vector3i(64, 64, 64),
				"rotated_lot_size": Vector3i(64, 64, 64),
				"ground_y": ThemeOpRegistry.GROUND_PAD_DEPTH,
				"ops": [
					{"op": "ground_pad", "params": {"sx": 64, "sz": 64, "cleared_radius": 24.0}},
					{"op": op_name, "params": op_params.duplicate(true)},
				],
			}
			var pad := _make_padded_volume(plan)
			var b := ThemePlannerCore.build_structure_in_volume(pad["vol"], plan, stm, ops, pad["origin"])
			if not bool(b["ok"]):
				all_ok = false
				continue
			var flt := _check_floating(b)
			var ovf := _check_lot_overflow(b)
			flt_sum += int(flt["floating"])
			ovf_sum += int(ovf["outside"])
			oob_sum += int(b["out_of_bounds_attempts"])
			var pal: VoxelPalette = b["palette"]
			pal_max = maxi(pal_max, (pal.get("_entries") as Array).size())
			counts[int(b["live_voxels"])] = true
			var vh := String(b["voxel_hash"])
			hashes[vh] = true
			hash_list.append(vh.substr(0, 12))
		gate("B%d" % op_idx,
			all_ok and flt_sum == 0 and ovf_sum == 0 and oob_sum == 0
			and pal_max < 255 and counts.size() == 1 and hashes.size() == 4,
			"op '%s' ×4 facings: floaters=%d, overflow=%d (oob=%d), pal=%d<255, same_vox=%s, rot_diff=%d/4" % [
				op_name, flt_sum, ovf_sum, oob_sum, pal_max, str(counts.size() == 1), hashes.size()])
		digest_parts.append(["op_" + op_name, hash_list])

	# ------------------------------------------------------------------ C. 3 Multi-Room Steampunk Buildings × 4 Facings + RigActor Walkability
	print("-- C. 3 multi-room Steampunk buildings × 4 facings + RigActor walkability --")
	var bldg_specs := [
		["shelter", "boiler_tenement", "C1", "C4"],
		["dwelling", "clockwork_foundry", "C2", "C5"],
		["shrine", "airship_mooring_mast", "C3", "C6"],
	]
	var primary_builds: Dictionary = {}
	for bs: Array in bldg_specs:
		var role := String(bs[0])
		var expect_tid := String(bs[1])
		var gid_build := String(bs[2])
		var flt_tot := 0
		var ovf_tot := 0
		var oob_tot := 0
		var pal_max := 0
		var mesh_ok := true
		var counts: Dictionary = {}
		var hashes: Dictionary = {}
		var b_hashes: Array[String] = []
		var live_vox := 0
		for f: Vector3i in facings:
			var plan := ThemePlannerCore.plan_building(stm, role, PLAN_SEED, f)
			var pad := _make_padded_volume(plan)
			var b := ThemePlannerCore.build_structure_in_volume(pad["vol"], plan, stm, ops, pad["origin"])
			if f == Vector3i(0, 0, 1):
				primary_builds[role] = b
				var mchk := _check_mesh_build(b)
				if not bool(mchk["ok"]):
					mesh_ok = false
				live_vox = int(b["live_voxels"])
			var flt := _check_floating(b)
			var ovf := _check_lot_overflow(b)
			flt_tot += int(flt["floating"])
			ovf_tot += int(ovf["outside"])
			oob_tot += int(b["out_of_bounds_attempts"])
			var pal: VoxelPalette = b["palette"]
			pal_max = maxi(pal_max, (pal.get("_entries") as Array).size())
			counts[int(b["live_voxels"])] = true
			var vh := String(b["voxel_hash"])
			hashes[vh] = true
			b_hashes.append(vh.substr(0, 12))
			if not bool(b["ok"]) or String(plan["type_id"]) != expect_tid or Vector3i(b["door_facing"]) != f:
				mesh_ok = false
		gate(gid_build,
			mesh_ok and live_vox > 30000 and flt_tot == 0 and ovf_tot == 0 and oob_tot == 0
			and pal_max < 255 and counts.size() == 1 and hashes.size() == 4,
			"%s (%s) ×4 facings: %d live vox, floaters=%d, overflow=%d (oob=%d), pal=%d<255, rot_diff=%d/4" % [
				expect_tid, role, live_vox, flt_tot, ovf_tot, oob_tot, pal_max, hashes.size()])
		digest_parts.append(["bldg_" + expect_tid, b_hashes])

	# Live RigActor walkability through all 3 multi-room Steampunk buildings!
	for bs: Array in bldg_specs:
		var role := String(bs[0])
		var gid_walk := String(bs[3])
		var b: Dictionary = primary_builds[role]
		var wr: Dictionary = await _test_rig_actor_walk(b)
		gate(gid_walk, bool(wr["arrived"]) and int(wr["falls"]) == 0 and int(wr["air_steps"]) == 0,
			"%s RigActor multi-room walk (%s -> %s): arrived=%s, dist=%.2fm, falls=%d, g_steps=%d, air=%d" % [
				b["type_id"], wr["start"], wr["end"], str(wr["arrived"]),
				float(wr["dist_m"]), int(wr["falls"]), int(wr["ground_steps"]), int(wr["air_steps"])])

	# Unload Steampunk ops cleanly -> Fantasy & Prehistoric hashes remain 100% bit-identical!
	var fan_pre_before := [_build_role_hash(fan, "shelter", ops), _build_role_hash(pre, "shelter", ops)]
	var removed := ops.unregister_pack_module(stm)
	var op_gone := not ops.has_op(&"riveted_boiler")
	var after_unload := ThemePlannerCore.build_structure_in_volume(null, ThemePlannerCore.plan_building(stm, "shelter", PLAN_SEED), stm, ops)
	var fan_pre_after := [_build_role_hash(fan, "shelter", ops), _build_role_hash(pre, "shelter", ops)]
	ops.register_pack_module(stm)
	gate("C7",
		removed == 9 and op_gone and ops.has_op(&"riveted_boiler") and not bool(after_unload["ok"])
		and fan_pre_before == fan_pre_after,
		"unload removed %d steampunk ops, steampunk build cleanly failed '%s', fantasy+prehistoric bit-identical" % [
			removed, after_unload.get("error", "")])

	# ------------------------------------------------------------------ D. Steam Pressure Network, Clockwork & Live MatterSim
	print("-- D. Deterministic Steampunk mechanics & live C++ MatterSim integration --")
	var mech := SteampunkMechanics.new(WORLD_SEED)
	mech.join_player(2001, 5000, {2: 100, 5: 0}, 0)
	mech.add_boiler("boiler_alpha", 0, {"fuel_coke": 0, "water_ml": 8000, "burn_rate": 2, "heat_per_coke_dc": 260, "cell": [16, 6, 16]})
	mech.add_pipe_node("pipe_1", 0, "boiler_alpha", 2, 8000, 200)
	mech.add_pipe_node("pipe_2", 0, "pipe_1", 3, 8000, 200)
	mech.add_flywheel("fw_main", 0, "pipe_2", {"max_torque_mt": 120000, "inertia_bps": 4500})
	mech.add_clockwork_station("loom_1", 0, "fw_main", {
		"recipe_id": "clockwork_gears", "required_torque_mt": 35000,
		"cycle_work_target": 2400, "base_wear_per_tick": 450,
		"output_good_index": 5, "output_qty_per_batch": 2,
	})

	# Stoke boiler via CommandBus and step 14 ticks
	var err_st := mech.submit_command(0, 2001, 1, &"steam_stoke_boiler", {"boiler_id": "boiler_alpha", "fuel_units": 60})
	for _t in 14:
		mech.step_tick()
	var b_a := mech.get_boiler("boiler_alpha")
	var p_1 := mech.get_pipe("pipe_1")
	var p_2 := mech.get_pipe("pipe_2")
	var fw_m := mech.get_flywheel("fw_main")
	var st_1 := mech.get_station("loom_1")
	var pl_0 := mech.get_player_state(0)
	var pipe_mono := int(b_a["pressure_mpsi"]) > int(p_1["pressure_mpsi"]) and int(p_1["pressure_mpsi"]) > int(p_2["pressure_mpsi"]) and int(p_2["pressure_mpsi"]) > 0
	gate("D1",
		err_st.is_empty() and int(b_a["temp_dc"]) > SteampunkMechanics.BOIL_TEMP_DC
		and pipe_mono and int(fw_m["torque_mt"]) >= 35000
		and int(st_1["batches_completed"]) >= 5 and int((pl_0["inventory"] as Dictionary)["5"]) >= 10
		and int(b_a["vented_mpsi_total"]) > 0 and int(b_a["blowback_count"]) == 0,
		"steam chain: T=%.1fC, PSI=%d>%d>%d mPSI, torque=%d mT, batches=%d (+%d gears), safe_vented=%d" % [
			float(b_a["temp_dc"]) / 10.0, int(b_a["pressure_mpsi"]), int(p_1["pressure_mpsi"]), int(p_2["pressure_mpsi"]),
			int(fw_m["torque_mt"]), int(st_1["batches_completed"]), int((pl_0["inventory"] as Dictionary)["5"]),
			int(b_a["vented_mpsi_total"])])
	digest_parts.append(["mech_happy", mech.state_hash()])

	# D2: Relief venting vs jammed-valve overpressure blowback + LIVE C++ MatterSim combustion & steam reaction!
	var matter_reg := MatterRegistry.new().load_all()
	var m_pal := VoxelPalette.new()
	var m_vol := VoxelVolume.new()
	m_vol.create(Vector3i(32, 32, 32))
	m_pal.apply_to(m_vol)
	m_vol.fill_box(Vector3i(0, 0, 0), Vector3i(31, 3, 31), m_pal.groups[&"dirt"][0])
	# Place flammable timber coal-bunker walls right around boiler cell (16, 6, 16)
	m_vol.fill_box(Vector3i(13, 4, 13), Vector3i(19, 8, 19), m_pal.groups[&"plank"][0])
	m_vol.fill_box(Vector3i(15, 5, 15), Vector3i(17, 7, 17), 0)
	var m_region := MatterRegion.new()
	m_region.create_from_local(m_vol, m_pal, matter_reg)
	m_region.settle(10)

	var mech_blow := SteampunkMechanics.new(WORLD_SEED + 7)
	mech_blow.bind_matter_region(m_region)
	mech_blow.join_player(3001, 2000, {2: 100}, 0)
	mech_blow.add_boiler("boiler_vent", 0, {"fuel_coke": 40, "water_ml": 8000, "valve_jammed": false, "cell": [10, 6, 16]})
	mech_blow.add_boiler("boiler_jam", 0, {"fuel_coke": 40, "water_ml": 8000, "valve_jammed": true, "cell": [16, 6, 16]})
	for _t in 12:
		mech_blow.step_tick()
	var b_vent := mech_blow.get_boiler("boiler_vent")
	var b_jam := mech_blow.get_boiler("boiler_jam")
	# Advance MatterSim a bit more so heat spreads into adjacent timber bunker
	for _s in 40:
		m_region.step_once()
	var hot_scan := m_region.scan(m_region.cell_to_world(Vector3(16, 6, 16)), 0.5, "temperature", 1)
	var burned_or_steam := _count_matter_cells(m_region, Vector3i(8, 4, 10), Vector3i(24, 24, 24), ["fire", "smoke", "steam", "ash", "char"])
	var reacts := mech_blow.get_matter_reactions()
	var saw_vent_react := false
	var saw_blow_react := false
	for r: Dictionary in reacts:
		if String(r["kind"]) == "relief_steam_vent":
			saw_vent_react = true
		elif String(r["kind"]) == "blowback_ignition":
			saw_blow_react = true
	gate("D2",
		int(b_vent["blowback_count"]) == 0 and int(b_vent["vented_mpsi_total"]) > 0
		and int(b_jam["blowback_count"]) >= 1 and int(b_jam["hull_hp"]) < 100
		and saw_vent_react and saw_blow_react
		and float(hot_scan.get("value", 0.0)) > 200.0 and burned_or_steam > 10,
		"unjammed vented=%d (0 blowback) vs jammed blowbacks=%d (hp=%d); live MatterSim max_T=%.1fC, active fire/steam/smoke/char=%d cells" % [
			int(b_vent["vented_mpsi_total"]), int(b_jam["blowback_count"]), int(b_jam["hull_hp"]),
			float(hot_scan.get("value", 0.0)), burned_or_steam])

	# D3: Negative control — zero fuel -> zero pressure -> zero torque -> zero clockwork output!
	var mech_zero := SteampunkMechanics.new(WORLD_SEED)
	mech_zero.join_player(2002, 1000, {2: 0}, 0)
	mech_zero.add_boiler("b_cold", 0, {"fuel_coke": 0, "water_ml": 5000})
	mech_zero.add_pipe_node("p_cold", 0, "b_cold", 2, 8000, 200)
	mech_zero.add_flywheel("fw_cold", 0, "p_cold")
	mech_zero.add_clockwork_station("st_cold", 0, "fw_cold")
	for _t in 20:
		mech_zero.step_tick()
	var bc := mech_zero.get_boiler("b_cold")
	var fwc := mech_zero.get_flywheel("fw_cold")
	var stc := mech_zero.get_station("st_cold")
	gate("D3",
		int(bc["temp_dc"]) == SteampunkMechanics.AMBIENT_TEMP_DC
		and int(bc["pressure_mpsi"]) == 0 and int(fwc["torque_mt"]) == 0
		and int(stc["batches_completed"]) == 0,
		"zero-fuel negative control: temp=%.1fC, psi=%d, torque=%d, batches=%d" % [
			float(bc["temp_dc"]) / 10.0, int(bc["pressure_mpsi"]), int(fwc["torque_mt"]), int(stc["batches_completed"])])

	# D4: Clockwork wear seizure + oiling maintenance recovery!
	# Continue stepping `mech` until loom_1 seizes from wear (>= 9000 bps), then oil it and prove resumption!
	mech.submit_command(0, 2001, 2, &"steam_stoke_boiler", {"boiler_id": "boiler_alpha", "fuel_units": 40})
	for _t in 18:
		mech.step_tick()
	var st_seized := mech.get_station("loom_1")
	var batches_at_seize := int(st_seized["batches_completed"])
	var was_jammed := bool(st_seized["jammed"]) and int(st_seized["wear_bps"]) >= SteampunkMechanics.SEIZE_WEAR_BPS
	# Step 3 ticks while seized -> batches must NOT advance
	for _t in 3:
		mech.step_tick()
	var batches_while_seized := int(mech.get_station("loom_1")["batches_completed"])
	# Oil station via CommandBus!
	var oil_err := mech.submit_command(0, 2001, 3, &"steam_oil_station", {"station_id": "loom_1", "oil_units": 3})
	for _t in 5:
		mech.step_tick()
	var st_oiled := mech.get_station("loom_1")
	gate("D4",
		was_jammed and batches_while_seized == batches_at_seize and oil_err.is_empty()
		and not bool(st_oiled["jammed"]) and int(st_oiled["batches_completed"]) > batches_at_seize
		and int(st_oiled["oiling_count"]) == 1,
		"wear seized at %d bps (stalled=%d); oiled -> wear=%d bps, resumed batches %d->%d" % [
			int(st_seized["wear_bps"]), batches_while_seized, int(st_oiled["wear_bps"]),
			batches_at_seize, int(st_oiled["batches_completed"])])

	# ------------------------------------------------------------------ E. Live Chronicle Guild Scrip, 2-Player Isolation & Format-3 .rlmsav
	print("-- E. Live Chronicle Guild Scrip, 2-player isolation & Format-3 .rlmsav --")
	var ch: Object = ClassDB.instantiate("Chronicle")
	var ch_ok: bool = ch.create(DataRoot.preset_path("old_empire"), WORLD_SEED, DataRoot.schema_path())
	ch.advance_days(30)
	var setts: Array = ch.get_settlements()
	var sid: int = int((setts[0] as Dictionary)["id"]) if not setts.is_empty() else 0
	var cog_feed := SteampunkMechanics.extract_cog_prices_from_chronicle(ch, sid)
	var cogs_map: Dictionary = cog_feed["cogs_by_index"]

	var ses_a := _make_mp_mechanics(cogs_map)
	var p1_init_hash := RealmRng.hash_variant(ses_a.get_player_state(1))
	_submit_mp_commands(ses_a, false)
	var step_a := ses_a.step_tick()
	var p0_after := ses_a.get_player_state(0)
	var p1_after := ses_a.get_player_state(1)

	# Negative controls on slot 0: overspend buy & cross-slot boiler tamper
	var bad_buy_err := ses_a.submit_command(0, 4001, 4, &"steam_exchange_scrip", {"good_index": 7, "qty": 999, "side": "buy"})
	var cross_slot_err := ses_a.submit_command(0, 4001, 5, &"steam_stoke_boiler", {"boiler_id": "b_slot1", "fuel_units": 2})
	var step_neg := ses_a.step_tick()
	var neg_cmds: Array = step_neg["command_results"]
	var neg_rejected := bad_buy_err.is_empty() and cross_slot_err.is_empty() and neg_cmds.size() == 2 and not bool(neg_cmds[0]["ok"]) and not bool(neg_cmds[1]["ok"])

	gate("E1",
		ch_ok and bool(cog_feed["ok"]) and int(p0_after["trades_executed"]) == 2
		and int(p0_after["scrip_fees_paid_cogs"]) > 0 and neg_rejected,
		"Chronicle live settlement=%d cogs[5]=%d (%s); slot0 trades=%d fees=%dc; overspend/cross-slot rejected" % [
			sid, int(cogs_map["5"]), SteampunkMechanics.format_scrip_cogs(int(cogs_map["5"])),
			int(p0_after["trades_executed"]), int(p0_after["scrip_fees_paid_cogs"])])

	# E2: 2-Player slot isolation + arrival-order invariance + spoof/stale/unknown slot rejections
	var ses_a1 := _make_mp_mechanics(cogs_map)
	_submit_mp_commands(ses_a1, false)
	ses_a1.step_tick()
	var ses_b1 := _make_mp_mechanics(cogs_map)
	_submit_mp_commands(ses_b1, true)
	ses_b1.step_tick()

	var spoof := ses_a1.submit_command(1, 4001, 3, &"steam_stoke_boiler", {"boiler_id": "b_slot1", "fuel_units": 1})
	var stale := ses_a1.submit_command(0, 4001, 1, &"steam_stoke_boiler", {"boiler_id": "b_slot0", "fuel_units": 1})
	var unk_slot := ses_a1.submit_command(6, 4006, 1, &"steam_stoke_boiler", {"boiler_id": "b_slot0", "fuel_units": 1})
	var p1_iso := (int(p1_after["brass_cogs"]) == 4000) and (int((p1_after["inventory"] as Dictionary)["5"]) == 6) and p1_init_hash != RealmRng.hash_variant(p1_after)
	gate("E2",
		ses_a1.state_hash() == ses_b1.state_hash() and p1_iso
		and not spoof.is_empty() and not stale.is_empty() and not unk_slot.is_empty(),
		"2-player arrival-order invariance (%s); slot1 wallet untouched (%dc); spoof/stale/unknown rejected" % [
			ses_a1.state_hash().substr(0, 16), int(p1_after["brass_cogs"])])
	digest_parts.append(["mp_session", ses_a1.state_hash()])

	# E3: Zero floats in exported state + lossless $i64 (> 2^53) + Format-3 .rlmsav disk round-trip
	var exported := ses_a1.export_state_dict()
	var float_cnt := _count_floats(exported)
	var nonce_orig := int(exported["ledger_nonce_i64"])
	var json_enc := RealmRng.canonical_json_checked(exported, false)
	var has_i64_tag := bool(json_enc["ok"]) and String(json_enc["text"]).contains("\"$i64\"")

	var env_build := ses_a1.save_to_envelope(reg, sid)
	var env_bytes: PackedByteArray = env_build.get("bytes", PackedByteArray())
	var save_path := "user://steampunk_theme_pack_test.rlmsav"
	var fw := FileAccess.open(save_path, FileAccess.WRITE)
	fw.store_buffer(env_bytes)
	fw.close()
	var disk_bytes := FileAccess.get_file_as_bytes(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var restored := SteampunkMechanics.restore_from_envelope(disk_bytes)
	var rest_mech: SteampunkMechanics = restored.get("mechanics", null)
	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := SteampunkMechanics.restore_from_envelope(bad_magic)
	var r_bc := SteampunkMechanics.restore_from_envelope(bad_crc)

	gate("E3",
		float_cnt == 0 and has_i64_tag and absi(nonce_orig) > RealmRng.MAX_JSON_SAFE_INT
		and bool(env_build["ok"]) and bool(restored["ok"]) and rest_mech != null
		and String((restored["header"] as Dictionary)["theme_id"]) == "steampunk"
		and rest_mech.ledger_nonce_i64 == nonce_orig
		and rest_mech.state_hash() == ses_a1.state_hash()
		and not bool(r_bm["ok"]) and not bool(r_bc["ok"]),
		"Format-3 .rlmsav (%d bytes): 0 floats, lossless $i64=%s, theme_id='steampunk', hash %s == live; corrupt magic/CRC rejected" % [
			env_bytes.size(), RealmRng.to_hex64(nonce_orig), String(restored.get("state_hash", "?")).substr(0, 16)])

	# ------------------------------------------------------------------ F. Victorian Brass & Soot-Vellum UiSkin (WCAG AAA & Machado CVD)
	print("-- F. Victorian Brass UiSkin WCAG AAA & Machado (2009) CVD verification --")
	var ui_val := SteampunkPack.validate_ui_skin(1080, 1.0)
	var ui_theme := SteampunkPack.build_ui_theme(1.0, 1080)
	var a11y := SteampunkPack.audit_accessibility(1080, 1.0)
	var skin_a: Dictionary = a11y["skin"]
	var sem_a: Dictionary = a11y["telemetry_semantics"]
	gate("F1",
		bool(ui_val["ok"]) and ui_theme != null
		and String(ui_theme.get_meta("skin_id", "")) == "steampunk_brass"
		and bool(ui_theme.get_meta("upright_text", false))
		and bool(a11y["ok"]) and bool(a11y["aaa_body"]) and bool(a11y["aaa_cvd_body"])
		and bool(a11y["zero_advisories"]),
		"UiSkin WCAG AAA + Machado CVD: body=%.2f:1 (min_cvd=%.2f:1), muted=%.2f:1, label=%.2f:1 (min_cvd=%.2f:1), advisories=0" % [
			float(skin_a["body_contrast"]), float(skin_a["min_cvd_body"]),
			float(skin_a["muted_contrast"]), float(skin_a["label_contrast"]), float(skin_a["min_cvd_label"])])
	gate("F2",
		bool(sem_a["ok"]) and bool(sem_a["unique_symbols"]) and int(sem_a["item_count"]) == 4,
		"Telemetry semantic indicators CVD-safe: %d states, unique symbols=%s, min_pair_cvd_delta=%.3f" % [
			int(sem_a["item_count"]), str(sem_a["unique_symbols"]), float(sem_a["min_pair_cvd_delta"])])
	digest_parts.append(["a11y_skin", skin_a["body_contrast"], skin_a["min_cvd_body"], skin_a["label_contrast"]])

	# ------------------------------------------------------------------ Summary & Bit-Identical Digest
	var digest := RealmRng.hash_variant(digest_parts)
	var fails := 0
	for g: Dictionary in gates:
		if not bool(g["ok"]):
			fails += 1
	print("DETERMINISTIC_DIGEST %s" % digest)
	print("=== STEAMPUNK THEME PACK #3 GATE RESULT: %d/%d PASS ===" % [gates.size() - fails, gates.size()])

	var out_dir := ProjectSettings.globalize_path("res://themes/steampunk/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var fo := FileAccess.open(out_dir.path_join("steampunk_gates.json"), FileAccess.WRITE)
	fo.store_string(JSON.stringify({
		"suite": "steampunk_theme_pack_3",
		"pass": gates.size() - fails,
		"total": gates.size(),
		"digest": digest,
		"gates": gates,
	}, "  ", false) + "\n")
	fo.close()
	quit(fails)


# ===================================================================== Helpers

func _run_hygiene_lint(files: Array) -> Dictionary:
	var hits: Array[String] = []
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|" + "seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(" + "KEY" + "_[A-Z0-9_]+|" + "MOUSE" + "_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to" + "_bytes|bytes_to" + "_var|store" + "_var|get" + "_var)\\s*\\(")
	var rx_sng := RegEx.new()
	rx_sng.compile("static var (the_)?player\\b|/root/(Player|player)|get_first_node_in_group\\(&?\"player\"\\)|Engine\\.(register|get)_singleton\\(&?\"Player")
	for fpath_v: Variant in files:
		var fpath := String(fpath_v)
		var lines := FileAccess.get_file_as_string(fpath).split("\n")
		for li in lines.size():
			var ln := lines[li]
			if ln.strip_edges().begins_with("#"):
				continue
			if rx_rng.search(ln) != null:
				hits.append("rng:%s:%d" % [fpath.get_file(), li + 1])
			if rx_raw.search(ln) != null:
				hits.append("raw_input:%s:%d" % [fpath.get_file(), li + 1])
			if rx_ser.search(ln) != null:
				hits.append("forbidden_ser:%s:%d" % [fpath.get_file(), li + 1])
			if rx_sng.search(ln) != null:
				hits.append("singleton:%s:%d" % [fpath.get_file(), li + 1])
	return {"ok": hits.is_empty(), "hits": hits}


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
		if is_s[idx] == 1 and visited[idx] == 0 and flt_samples.size() < 8:
			var rem := idx % stride_y
			flt_samples.append(Vector3i(rem % stride_z, idx / stride_y, rem / stride_z))
	return {"total": total, "grounded": q_tail, "floating": total - q_tail, "samples": flt_samples}


func _check_mesh_build(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var sz := vol.get_size()
	vol.bake_sky()
	var m := vol.build_mesh(Vector2i(0, 0), Vector2i(sz.x, sz.z), VOX, Vector3.ZERO)
	return {"ok": m != null and m.get_surface_count() >= 1, "surfaces": m.get_surface_count() if m != null else 0}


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
	var actor := RigWorld.spawn_actor(scene, start_pos, PI, mat, glow, RigParts.villager(RigWorld.look(0)), &"", 0x0001_0000_0000_0888)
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
	for _f in 240:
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


func _build_role_hash(pack: Dictionary, role: String, ops: ThemeOpRegistry) -> String:
	var b := ThemePlannerCore.build_structure_in_volume(null, ThemePlannerCore.plan_building(pack, role, PLAN_SEED), pack, ops)
	return String(b.get("voxel_hash", "FAIL"))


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


func _count_matter_cells(r: MatterRegion, a: Vector3i, b: Vector3i, names: Array) -> int:
	var cnt := 0
	for y in range(a.y, b.y + 1):
		for z in range(a.z, b.z + 1):
			for x in range(a.x, b.x + 1):
				var c := Vector3i(x, y, z)
				if not r.inside_cell(c):
					continue
				if names.has(r.sim.get_material_name(r.sim.get_cell(c))):
					cnt += 1
	return cnt


func _make_mp_mechanics(cogs_map: Dictionary) -> SteampunkMechanics:
	var m := SteampunkMechanics.new(WORLD_SEED + 42)
	m.sync_market_cogs(cogs_map)
	m.join_player(4001, 10000, {0: 20, 2: 40, 5: 10}, 0)
	m.join_player(4002, 4000, {0: 15, 2: 30, 5: 6}, 1)
	m.add_boiler("b_slot0", 0, {"fuel_coke": 0, "water_ml": 5000})
	m.add_boiler("b_slot1", 1, {"fuel_coke": 0, "water_ml": 5000})
	return m


func _submit_mp_commands(m: SteampunkMechanics, reversed: bool) -> void:
	var s0_cmds := [
		[0, 4001, 1, &"steam_exchange_scrip", {"good_index": 2, "qty": 5, "side": "buy"}],
		[0, 4001, 2, &"steam_exchange_scrip", {"good_index": 5, "qty": 3, "side": "sell"}],
		[0, 4001, 3, &"steam_stoke_boiler", {"boiler_id": "b_slot0", "fuel_units": 12}],
	]
	var s1_cmds := [
		[1, 4002, 1, &"steam_stoke_boiler", {"boiler_id": "b_slot1", "fuel_units": 10}],
		[1, 4002, 2, &"steam_refill_water", {"boiler_id": "b_slot1", "water_ml": 1500}],
	]
	var order: Array = [s1_cmds, s0_cmds] if reversed else [s0_cmds, s1_cmds]
	for batch: Array in order:
		for c: Array in batch:
			var err := m.submit_command(int(c[0]), int(c[1]), int(c[2]), c[3] as StringName, c[4] as Dictionary)
			if not err.is_empty():
				push_error("Unexpected submit error: %s" % err)


func _count_floats(v: Variant) -> int:
	if v is float:
		return 1
	if v is Array:
		var n := 0
		for item: Variant in (v as Array):
			n += _count_floats(item)
		return n
	if v is Dictionary:
		var n := 0
		for val: Variant in (v as Dictionary).values():
			n += _count_floats(val)
		return n
	return 0


static func _str_list(arr: Array) -> Array[String]:
	var out: Array[String] = []
	for v: Variant in arr:
		out.append(String(v))
	return out
