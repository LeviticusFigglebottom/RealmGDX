extends SceneTree
## M12 Integrated Headless Gate Suite (`game/world/land_plan/`).
## Covers all 5 M12 native modules + 3-storey interior validation + RigActor capsule walkability
## + 2-player CommandBus isolation + SaveGame Format-3 `.rlmsav` lossless `$i64` round-trip + negative controls!
##
## Run TWICE for bit-identical determinism:
##   godot --headless --fixed-fps 60 --path game --script res://world/land_plan/tests/test_m12_landplan_integrated.gd
## Exit code = number of failed gates.

const WORLD_SEED := 1
const PLAN_SEED := 1212
const VOX := 1.0 / 16.0
const LOT_MARGIN := 10
const BIG_I64_CAMP_ID := 1311768467463790321    # 0x123456789ABCDEF1 (> 2^53)
const BIG_I64_SEED := 4822678189205111          # > 2^51, plus tested alongside BIG_I64_CAMP_ID

var gates: Array[Dictionary] = []
var digest_parts: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func gate(id: String, ok: bool, msg: String) -> void:
	gates.append({"id": id, "ok": ok, "msg": msg})
	print(("  [PASS] " if ok else "  [FAIL] ") + id + " " + msg)


func _run() -> void:
	print("=== M12 LANDPLAN, STAGED CONSTRUCTION, SIGNAGE, MONSTER ARCH & MOBILE SETTLEMENTS ===")

	# ------------------------------------------------------------------ A. Hygiene & Static Audits
	print("-- A. Hygiene audit across game/world/land_plan/** --")
	var gd_files := _list_gd_files("res://world/land_plan")
	var hygiene_hits: Array[String] = []
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player")
	for fpath: String in gd_files:
		var lines := FileAccess.get_file_as_string(fpath).split("\n")
		for li in lines.size():
			var ln := lines[li]
			if ln.strip_edges().begins_with("#"):
				continue
			if rx_rng.search(ln) != null:
				hygiene_hits.append("rng:%s:%d" % [fpath.get_file(), li + 1])
			if rx_raw.search(ln) != null:
				hygiene_hits.append("raw_input:%s:%d" % [fpath.get_file(), li + 1])
			if rx_ser.search(ln) != null:
				hygiene_hits.append("ser:%s:%d" % [fpath.get_file(), li + 1])
			if rx_sing.search(ln) != null:
				hygiene_hits.append("singleton:%s:%d" % [fpath.get_file(), li + 1])
	gate("A1", gd_files.size() >= 6 and hygiene_hits.is_empty(),
		"hygiene across %d scripts in game/world/land_plan/**: 0 raw RNG, 0 raw keys/mouse, 0 var_to_bytes, 0 player singletons (hits=%s)" % [
			gd_files.size(), hygiene_hits])

	# Create live C++ Chronicle instance for integrated settlement/economy/tick binding
	var ch: Object = ClassDB.instantiate("Chronicle")
	var ch_ok: bool = ch.create(DataRoot.preset_path("old_empire"), WORLD_SEED, DataRoot.schema_path())
	var setts: Array = ch.get_settlements()
	var sid0: int = int((setts[0] as Dictionary)["id"]) if not setts.is_empty() else 1

	# ------------------------------------------------------------------ B. LandPlan Fields & Boundaries
	print("-- B. LandPlan rural/peri-urban fields, orchards, pastures & boundaries --")
	var lp_biomes: Array[StringName] = [&"temperate_meadow", &"pine_upland", &"lakeland", &"deepwood"]
	var lp_styles: Dictionary = {}
	var lp_ok := true
	var lp_notes: Array[String] = []
	var lp_meadow_build: Dictionary = {}
	for bi: StringName in lp_biomes:
		var lp_plan := LandPlan.plan_from_chronicle(ch, sid0, {"biome": bi, "seed": PLAN_SEED})
		var pad := _make_padded_volume(lp_plan["lot_size"], LandPlan.GROUND_PAD_DEPTH)
		var b := LandPlan.build(lp_plan, pad["vol"], pad["origin"])
		var flt := _check_floating(b)
		var ovf := _check_lot_overflow(b)
		var mesh := _check_mesh(b)
		if not bool(b["ok"]) or int(flt["floating"]) != 0 or int(ovf["outside"]) != 0 or not bool(mesh["ok"]):
			lp_ok = false
		lp_styles[String(b["boundary_style"])] = true
		lp_notes.append("%s(%s,flt=%d,ovf=%d)" % [bi, b["boundary_style"], int(flt["floating"]), int(ovf["outside"])])
		digest_parts.append(["land_" + String(bi), String(b["hash"])])
		if bi == &"temperate_meadow":
			lp_meadow_build = b
	gate("B1", ch_ok and lp_ok and lp_styles.size() >= 3 and (lp_meadow_build["parcels"] as Array).size() == 4,
		"LandPlan across 4 biomes (3+ boundary styles, 4 parcels, Chronicle-bound): %s" % ", ".join(lp_notes))

	# 4-way facing test on LandPlan
	var lp_rot := _test_4way_facing(func(f: Vector3i) -> Dictionary:
		var p := LandPlan.plan_for({"biome": &"temperate_meadow", "seed": PLAN_SEED, "facing": f})
		var pad := _make_padded_volume(p["lot_size"], LandPlan.GROUND_PAD_DEPTH)
		return LandPlan.build(p, pad["vol"], pad["origin"])
	)
	gate("B2", bool(lp_rot["ok"]), "LandPlan 4-way facing: %s" % lp_rot["summary"])

	# Real RigActor walkability on LandPlan (lane -> across ditch plank bridge -> over wooden stile -> arable strips!)
	var lp_walk: Dictionary = await _test_rig_actor_route(
		lp_meadow_build,
		[lp_meadow_build["walk_start_world"], lp_meadow_build["walk_target_world"]]
	)
	gate("B3", bool(lp_walk["arrived"]) and int(lp_walk["falls"]) == 0 and int(lp_walk["air_steps"]) == 0,
		"LandPlan RigActor walk over plank footbridge & wooden stile: arrived=%s, dist=%.2fm, falls=%d, air_steps=%d" % [
			str(lp_walk["arrived"]), float(lp_walk["dist_m"]), int(lp_walk["falls"]), int(lp_walk["air_steps"])])

	# ------------------------------------------------------------------ C. StagedConstruction & 3-Storey Interiors
	print("-- C. StagedConstruction (5 stages) & 3-storey interior support --")
	var sc_ok := true
	var sc_hashes: Dictionary = {}
	var sc_counts: Array[int] = []
	var sc_notes: Array[String] = []
	var sc_complete_3s: Dictionary = {}
	for stg in range(StagedConstruction.STAGE_SITE_CLEARED, StagedConstruction.STAGE_COMPLETE + 1):
		var sp := StagedConstruction.plan_for({"biome": &"temperate_meadow", "storeys": 3, "stage": stg, "seed": PLAN_SEED})
		var pad := _make_padded_volume(sp["lot_size"], StagedConstruction.GROUND_PAD_DEPTH)
		var b := StagedConstruction.build(sp, pad["vol"], pad["origin"])
		var flt := _check_floating(b)
		var ovf := _check_lot_overflow(b)
		var mesh := _check_mesh(b)
		var nz := _count_nonzero_in_lot(b)
		if not bool(b["ok"]) or int(flt["floating"]) != 0 or int(ovf["outside"]) != 0 or not bool(mesh["ok"]):
			sc_ok = false
		sc_hashes[String(b["hash"])] = true
		sc_counts.append(nz)
		sc_notes.append("s%d:%s(flt=%d,ovf=%d)" % [stg, b["stage_name"], int(flt["floating"]), int(ovf["outside"])])
		digest_parts.append(["stage_%d" % stg, String(b["hash"])])
		if stg == StagedConstruction.STAGE_COMPLETE:
			sc_complete_3s = b
	gate("C1", sc_ok and sc_hashes.size() == 5 and sc_counts[1] > sc_counts[0] and sc_counts[2] > sc_counts[1],
		"5 construction stages (3-storey, 0 floaters, 0 overflow, 5 unique hashes): %s" % ", ".join(sc_notes))

	# Progression tracker driven by Chronicle ticks + 2-player delivered materials + negative controls + $i64 export
	var ch_build: Object = ClassDB.instantiate("Chronicle")
	ch_build.create(DataRoot.preset_path("old_empire"), WORLD_SEED, DataRoot.schema_path())
	var proj := StagedConstruction.ProjectTracker.new(BIG_I64_CAMP_ID + 10, PLAN_SEED, &"townhouse", 3, &"temperate_meadow", &"hearthfolk", int(ch_build.call(&"get_tick")))
	# Negative control 1: advancing Chronicle ticks with ZERO materials MUST stay at STAGE_SITE_CLEARED!
	ch_build.call(&"advance_days", 1)
	var stall_res := proj.sync_with_chronicle(ch_build)
	var stayed_stage0 := proj.stage == StagedConstruction.STAGE_SITE_CLEARED
	# Negative control 2: unknown material & negative qty rejected cleanly
	var bad_mat := proj.deliver_materials({"adamantine": 5, "timber": -3}, 0, 1001)
	var neg_tick := proj.advance_ticks(-10)
	# Negative control 3: delivering materials on a fresh tracker with 0 ticks MUST stay at STAGE_SITE_CLEARED!
	var proj_notick := StagedConstruction.ProjectTracker.new(99, PLAN_SEED, &"townhouse", 3)
	proj_notick.deliver_materials({"timber": 200, "stone": 200, "iron": 100}, 0, 1001)
	var notick_stalled := proj_notick.stage == StagedConstruction.STAGE_SITE_CLEARED
	# Positive: 2-player cooperative deliveries (slot 0 & slot 1) + Chronicle ticks advance smoothly to STAGE_COMPLETE!
	proj.deliver_materials({"timber": 60, "stone": 60, "iron": 12}, 0, 1001)
	var mid_stage := proj.stage
	proj.deliver_materials({"timber": 80, "stone": 60, "iron": 30}, 1, 1002)
	var full_stage := proj.stage
	var c0: Dictionary = proj.contributors.get("0", {})
	var c1: Dictionary = proj.contributors.get("1", {})
	var proj_rt := StagedConstruction.ProjectTracker.import_state_dict(proj.export_state_dict())
	var proj_rt_ok := proj_rt.state_hash() == proj.state_hash() and proj_rt.project_id == proj.project_id
	gate("C2", bool(stall_res["ok"]) and stayed_stage0 and notick_stalled
			and not bool(bad_mat["ok"]) and not bool(neg_tick["ok"])
			and mid_stage == StagedConstruction.STAGE_TIMBER_FRAME_SCAFFOLD
			and full_stage == StagedConstruction.STAGE_COMPLETE
			and int(c0.get("timber", 0)) == 60 and int(c1.get("timber", 0)) == 80
			and proj_rt_ok,
		"Chronicle+material progression: 0-mat stalled@0, 0-tick stalled@0, bad-mat/neg-tick rejected, 2-slot coop reached stage %d (%s), $i64 RT ok" % [
			full_stage, StagedConstruction.stage_name(full_stage)])

	# 3-Storey Interior Floor/Stair Metadata, Headroom Clearance & REAL RigActor 3-Storey Climb!
	var floors_3s: Array = sc_complete_3s["floors"]
	var stairs_3s: Array = sc_complete_3s["stair_links"]
	var clearance_ok := _check_stair_headroom(sc_complete_3s, 26)
	var o3: Vector3i = sc_complete_3s["lot_origin"]
	# Walk route: outside front steps -> Ground foyer -> Foot of Flight 1 -> Up Flight 1 to Floor 2 landing ->
	# Turn south to Foot of Flight 2 -> Up Flight 2 to Floor 3 top landing -> Into 3rd-storey Attic Loft!
	var route_3s: Array[Vector3i] = [
		o3 + Vector3i(62, 0, 106),    # outside south steps
		o3 + Vector3i(62, 6, 62),     # ground foyer clear of stair carriage
		o3 + Vector3i(33, 6, 56),     # west approach aisle
		o3 + Vector3i(33, 6, 36),     # ground foot landing of Stair Flight 1
		o3 + Vector3i(90, 46, 36),    # second-floor top landing of Stair Flight 1!
		o3 + Vector3i(90, 46, 60),    # second-floor foot landing of Stair Flight 2!
		o3 + Vector3i(33, 86, 60),    # third-floor top landing of Stair Flight 2!
		o3 + Vector3i(33, 86, 38),    # third-storey attic loft interior!
	]
	var walk_3s: Dictionary = await _test_rig_actor_route(sc_complete_3s, route_3s, 420)
	var reached_y_vox := float(walk_3s["end_y_m"]) / VOX - float(o3.y)
	gate("C3", floors_3s.size() == 3 and stairs_3s.size() == 2 and bool(clearance_ok["ok"])
			and bool(walk_3s["arrived"]) and int(walk_3s["falls"]) == 0 and int(walk_3s["air_steps"]) == 0
			and reached_y_vox >= 85.0,
		"3-storey interior: 3 floors (y=6/46/86), 2 switchback stairs, min_headroom=%d vox; RigActor climbed Ground->2nd->3rd (end_local_y=%.1f vox, falls=%d, air=%d)" % [
			int(clearance_ok["min_clearance"]), reached_y_vox, int(walk_3s["falls"]), int(walk_3s["air_steps"])])

	var sc_rot := _test_4way_facing(func(f: Vector3i) -> Dictionary:
		var p := StagedConstruction.plan_for({"biome": &"temperate_meadow", "storeys": 3, "stage": StagedConstruction.STAGE_TIMBER_FRAME_SCAFFOLD, "seed": PLAN_SEED, "facing": f})
		var pad := _make_padded_volume(p["lot_size"], StagedConstruction.GROUND_PAD_DEPTH)
		return StagedConstruction.build(p, pad["vol"], pad["origin"])
	)
	gate("C4", bool(sc_rot["ok"]), "StagedConstruction 4-way facing (3-storey scaffold): %s" % sc_rot["summary"])

	# ------------------------------------------------------------------ D. SettlementSignage
	print("-- D. SettlementSignage (4 biome/culture archetypes bound to Chronicle) --")
	var sig_ok := true
	var sig_notes: Array[String] = []
	for stype: StringName in SettlementSignage.ALL_TYPES:
		var sp := SettlementSignage.bind_from_chronicle(ch, sid0, stype, {"biome": &"temperate_meadow", "seed": PLAN_SEED})
		var pad := _make_padded_volume(sp["lot_size"], SettlementSignage.GROUND_PAD_DEPTH)
		var b := SettlementSignage.build(sp, pad["vol"], pad["origin"])
		var flt := _check_floating(b)
		var ovf := _check_lot_overflow(b)
		var mesh := _check_mesh(b)
		if not bool(b["ok"]) or int(flt["floating"]) != 0 or int(ovf["outside"]) != 0 or not bool(mesh["ok"]) or String(b["display_title"]).is_empty():
			sig_ok = false
		sig_notes.append("%s='%s'(flt=%d,ovf=%d)" % [stype, b["display_title"], int(flt["floating"]), int(ovf["outside"])])
		digest_parts.append(["sign_" + String(stype), String(b["hash"])])
	gate("D1", sig_ok and sig_notes.size() == 4, "4 signage archetypes bound to Chronicle: %s" % ", ".join(sig_notes))

	# Culture/biome variation + 4-way facing across all 4 signage types
	var s_meadow := SettlementSignage.build(SettlementSignage.plan_for({"type": &"tavern_heraldic_signboard", "biome": &"temperate_meadow", "seed": PLAN_SEED}), _make_padded_volume(Vector3i(56, 68, 44), 8)["vol"], Vector3i(10, 8, 10))
	var s_pine := SettlementSignage.build(SettlementSignage.plan_for({"type": &"tavern_heraldic_signboard", "biome": &"pine_upland", "seed": PLAN_SEED}), _make_padded_volume(Vector3i(56, 68, 44), 8)["vol"], Vector3i(10, 8, 10))
	var sig_rot_ok := true
	for stype: StringName in SettlementSignage.ALL_TYPES:
		var rr := _test_4way_facing(func(f: Vector3i) -> Dictionary:
			var p := SettlementSignage.plan_for({"type": stype, "biome": &"temperate_meadow", "seed": PLAN_SEED, "facing": f})
			var pad := _make_padded_volume(p["lot_size"], SettlementSignage.GROUND_PAD_DEPTH)
			return SettlementSignage.build(p, pad["vol"], pad["origin"])
		)
		if not bool(rr["ok"]):
			sig_rot_ok = false
	gate("D2", String(s_meadow["hash"]) != String(s_pine["hash"]) and sig_rot_ok,
		"SettlementSignage biome/culture distinct (meadow!=pine) & 4-way facing 0 floaters/overflow across all 4 archetypes")

	# ------------------------------------------------------------------ E. MonsterArchitecture (3 Tribes + content.gore)
	print("-- E. MonsterArchitecture (Goblin Warren, Troll Cairn, Undead Barrow + content.gore) --")
	var e_gate_ids := {
		&"goblin_palisade_warren": "E1",
		&"troll_cairn_bridge_den": "E2",
		&"undead_barrow_camp": "E3",
	}
	for mtype: StringName in MonsterArchitecture.ALL_TYPES:
		var mp := MonsterArchitecture.plan_for({"type": mtype, "seed": PLAN_SEED, "gore_level": &"low"})
		var pad := _make_padded_volume(mp["lot_size"], MonsterArchitecture.GROUND_PAD_DEPTH)
		var b := MonsterArchitecture.build(mp, pad["vol"], pad["origin"])
		var flt := _check_floating(b)
		var ovf := _check_lot_overflow(b)
		var mesh := _check_mesh(b)
		var rot := _test_4way_facing(func(f: Vector3i) -> Dictionary:
			var rp := MonsterArchitecture.plan_for({"type": mtype, "seed": PLAN_SEED, "gore_level": &"low", "facing": f})
			var rpad := _make_padded_volume(rp["lot_size"], MonsterArchitecture.GROUND_PAD_DEPTH)
			return MonsterArchitecture.build(rp, rpad["vol"], rpad["origin"])
		)
		var walk: Dictionary = await _test_rig_actor_route(b, [b["walk_start_world"], b["walk_target_world"]])
		gate(String(e_gate_ids[mtype]),
			bool(b["ok"]) and int(flt["floating"]) == 0 and int(ovf["outside"]) == 0 and bool(mesh["ok"])
			and bool(rot["ok"]) and bool(walk["arrived"]) and int(walk["falls"]) == 0 and int(walk["air_steps"]) == 0,
			"%s: flt=%d, ovf=%d, 4-way=%s, RigActor walk arrived=%s (dist=%.2fm, falls=%d, air=%d)" % [
				mtype, int(flt["floating"]), int(ovf["outside"]), str(rot["ok"]),
				str(walk["arrived"]), float(walk["dist_m"]), int(walk["falls"]), int(walk["air_steps"])])
		digest_parts.append(["mon_" + String(mtype), String(b["hash"])])

	# Strict `content.gore` (off / low / full) isolation audit on undead_barrow_camp!
	var b_off := _build_barrow(&"off")
	var b_low := _build_barrow(&"low")
	var b_full := _build_barrow(&"full")
	var g_off := _count_group_voxels(b_off, &"gore")
	var s_off := _count_group_voxels(b_off, &"stain")
	var g_low := _count_group_voxels(b_low, &"gore")
	var s_low := _count_group_voxels(b_low, &"stain")
	var g_full := _count_group_voxels(b_full, &"gore")
	var s_full := _count_group_voxels(b_full, &"stain")
	var flt_off := int(_check_floating(b_off)["floating"])
	var flt_full := int(_check_floating(b_full)["floating"])
	var leak_low := _count_diffs_outside_dark_anchors(b_off, b_low)
	var leak_full := _count_diffs_outside_dark_anchors(b_off, b_full)
	gate("E4", g_off == 0 and s_off == 0 and g_low == 0 and s_low > 0 and g_full > 0 and s_full > s_low
			and flt_off == 0 and flt_full == 0 and leak_low == 0 and leak_full == 0
			and String(b_off["hash"]) != String(b_low["hash"]) and String(b_low["hash"]) != String(b_full["hash"]),
		"undead_barrow_camp content.gore off(g=%d,s=%d) < low(g=%d,s=%d) < full(g=%d,s=%d); 0 floaters; 0 diffs outside dark_anchors (leaks=%d/%d)" % [
			g_off, s_off, g_low, s_low, g_full, s_full, leak_low, leak_full])
	digest_parts.append(["barrow_gore", String(b_off["hash"]), String(b_low["hash"]), String(b_full["hash"])])

	# ------------------------------------------------------------------ F. MobileSettlement (Yurt Camp + Migration + Format-3)
	print("-- F. MobileSettlement (Steppe Yurt/Wagon Ring, Seasonal Migration, 2-Player & Format-3 .rlmsav) --")
	var ms_plan := MobileSettlement.plan_for({"seed": PLAN_SEED, "season": MobileSettlement.SEASON_SPRING})
	var ms_pad := _make_padded_volume(ms_plan["lot_size"], MobileSettlement.GROUND_PAD_DEPTH)
	var ms_build := MobileSettlement.build(ms_plan, ms_pad["vol"], ms_pad["origin"])
	var ms_flt := _check_floating(ms_build)
	var ms_ovf := _check_lot_overflow(ms_build)
	var ms_mesh := _check_mesh(ms_build)
	var ms_rot := _test_4way_facing(func(f: Vector3i) -> Dictionary:
		var rp := MobileSettlement.plan_for({"seed": PLAN_SEED, "season": MobileSettlement.SEASON_SPRING, "facing": f})
		var rpad := _make_padded_volume(rp["lot_size"], MobileSettlement.GROUND_PAD_DEPTH)
		return MobileSettlement.build(rp, rpad["vol"], rpad["origin"])
	)
	var ms_walk: Dictionary = await _test_rig_actor_route(ms_build, [ms_build["walk_start_world"], ms_build["walk_target_world"]])
	gate("F1", bool(ms_build["ok"]) and int(ms_flt["floating"]) == 0 and int(ms_ovf["outside"]) == 0
			and bool(ms_mesh["ok"]) and bool(ms_rot["ok"])
			and bool(ms_walk["arrived"]) and int(ms_walk["falls"]) == 0 and int(ms_walk["air_steps"]) == 0,
		"Steppe Yurt+Wagon Ring: flt=%d, ovf=%d, 4-way=%s, RigActor walked into Khan's Great Yurt arrived=%s (dist=%.2fm, falls=%d)" % [
			int(ms_flt["floating"]), int(ms_ovf["outside"]), str(ms_rot["ok"]),
			str(ms_walk["arrived"]), float(ms_walk["dist_m"]), int(ms_walk["falls"])])
	digest_parts.append(["mobile_camp", String(ms_build["hash"])])

	# Seasonal migration synchronized with live C++ Chronicle across a full 360-day year!
	var ch_nom: Object = ClassDB.instantiate("Chronicle")
	ch_nom.create(DataRoot.preset_path("old_empire"), WORLD_SEED, DataRoot.schema_path())
	var tracker := MobileSettlement.NomadCampTracker.new(BIG_I64_CAMP_ID, BIG_I64_SEED, Vector2i(200, 200), int(ch_nom.call(&"get_tick")))
	var kurgans_before := RealmRng.hash_variant(tracker.kurgans)
	var visited_seasons: Array[StringName] = [tracker.season]
	var visited_kinds: Array[StringName] = [tracker.current_waypoint()["kind"]]
	var saw_transit := false
	# Advance into Summer transit day (day 91), Summer encamped (day 110), Autumn (day 200), Winter (day 295)
	ch_nom.call(&"advance_days", 91)
	var r_sum_tr := tracker.sync_with_chronicle(ch_nom)
	if r_sum_tr["status"] == &"migrating":
		saw_transit = true
	visited_seasons.append(tracker.season)
	visited_kinds.append(tracker.current_waypoint()["kind"])
	ch_nom.call(&"advance_days", 19)  # day 110 (encamped summer)
	tracker.sync_with_chronicle(ch_nom)
	var pos_summer := tracker.world_pos
	ch_nom.call(&"advance_days", 90)  # day 200 (autumn sheltered valleys)
	tracker.sync_with_chronicle(ch_nom)
	visited_seasons.append(tracker.season)
	visited_kinds.append(tracker.current_waypoint()["kind"])
	var pos_autumn := tracker.world_pos
	ch_nom.call(&"advance_days", 95)  # day 295 (winter river bends)
	tracker.sync_with_chronicle(ch_nom)
	visited_seasons.append(tracker.season)
	visited_kinds.append(tracker.current_waypoint()["kind"])
	var pos_winter := tracker.world_pos
	var kurgans_after := RealmRng.hash_variant(tracker.kurgans)
	# Negative control: tick regression must fail cleanly!
	var reg_err := tracker.advance_to_tick(tracker.current_tick - 100)
	gate("F2", visited_seasons == [&"spring", &"summer", &"autumn", &"winter"]
			and visited_kinds == [&"summer_pastures", &"high_steppe", &"sheltered_valleys", &"river_bends"]
			and saw_transit and tracker.status == &"encamped"
			and pos_summer != pos_autumn and pos_autumn != pos_winter
			and kurgans_before == kurgans_after and tracker.relocations_completed == 3
			and not bool(reg_err["ok"]),
		"Chronicle-synced migration: %s (%s), saw_transit=%s, relocations=%d, kurgans permanent, tick-regression rejected" % [
			visited_seasons, visited_kinds, str(saw_transit), tracker.relocations_completed])

	# 2-player CommandBus isolation & arrival-order invariance on MobileSettlement
	var tr_a := MobileSettlement.NomadCampTracker.new(BIG_I64_CAMP_ID, BIG_I64_SEED, Vector2i(200, 200), tracker.current_tick)
	tr_a.join_player(2001, 0)
	tr_a.join_player(2002, 1)
	tr_a.submit_command(0, 2001, 1, &"nomad_visit_camp", {})
	tr_a.submit_command(0, 2001, 2, &"nomad_trade_mounts", {"qty": 2})
	tr_a.submit_command(1, 2002, 1, &"nomad_offer_fodder", {"qty": 5})
	tr_a.flush_commands()

	var tr_b := MobileSettlement.NomadCampTracker.new(BIG_I64_CAMP_ID, BIG_I64_SEED, Vector2i(200, 200), tracker.current_tick)
	tr_b.join_player(2001, 0)
	tr_b.join_player(2002, 1)
	tr_b.submit_command(1, 2002, 1, &"nomad_offer_fodder", {"qty": 5})
	tr_b.submit_command(0, 2001, 1, &"nomad_visit_camp", {})
	tr_b.submit_command(0, 2001, 2, &"nomad_trade_mounts", {"qty": 2})
	tr_b.flush_commands()

	var r0 := tr_a.get_player_record(0)
	var r1 := tr_a.get_player_record(1)
	var spoof := tr_a.submit_command(1, 2001, 2, &"nomad_visit_camp", {})
	var stale := tr_a.submit_command(0, 2001, 1, &"nomad_visit_camp", {})
	var unk := tr_a.submit_command(5, 2005, 1, &"nomad_visit_camp", {})
	gate("F3", tr_a.state_hash() == tr_b.state_hash()
			and int(r0["visits"]) == 1 and int(r0["mounts_traded"]) == 2 and int(r0["fodder_gifted"]) == 0
			and int(r1["visits"]) == 0 and int(r1["fodder_gifted"]) == 5 and int(r1["standing"]) == 10
			and not spoof.is_empty() and not stale.is_empty() and not unk.is_empty(),
		"2-player CommandBus isolation & arrival invariance (%s); winter fodder 2x standing=%d; spoof/stale/unk rejected" % [
			tr_a.state_hash().substr(0, 16), int(r1["standing"])])

	# SaveGame Format-3 `.rlmsav` round-trip with lossless 64-bit `$i64` (ZERO var_to_bytes!) + corrupt negative controls
	tracker.join_player(2001, 0)
	tracker.join_player(2002, 1)
	tracker.submit_command(0, 2001, 1, &"nomad_trade_mounts", {"qty": 3})
	tracker.submit_command(1, 2002, 1, &"nomad_offer_fodder", {"qty": 4})
	tracker.flush_commands()
	var env_build := tracker.save_to_envelope()
	var env_bytes: PackedByteArray = env_build.get("bytes", PackedByteArray())
	var save_path := "user://m12_mobile_settlement_test.rlmsav"
	var fw := FileAccess.open(save_path, FileAccess.WRITE)
	fw.store_buffer(env_bytes)
	fw.close()
	var disk_bytes := FileAccess.get_file_as_bytes(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var loaded := MobileSettlement.NomadCampTracker.load_from_envelope(disk_bytes)
	var loaded_tr: MobileSettlement.NomadCampTracker = loaded.get("tracker", null)
	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 5] = bad_crc[bad_crc.size() - 5] ^ 0xFF
	var r_bm := MobileSettlement.NomadCampTracker.load_from_envelope(bad_magic)
	var r_bc := MobileSettlement.NomadCampTracker.load_from_envelope(bad_crc)
	gate("F4", bool(env_build["ok"]) and bool(loaded["ok"]) and loaded_tr != null
			and loaded_tr.state_hash() == tracker.state_hash()
			and loaded_tr.camp_id == BIG_I64_CAMP_ID and loaded_tr.world_seed == BIG_I64_SEED
			and loaded_tr.season == MobileSettlement.SEASON_WINTER and loaded_tr.relocations_completed == 3
			and not bool(r_bm["ok"]) and not bool(r_bc["ok"]),
		"SaveGame Format-3 .rlmsav round-trip (%d bytes): lossless $i64 camp_id=%d, hash %s == live; corrupt magic/CRC rejected" % [
			env_bytes.size(), loaded_tr.camp_id if loaded_tr != null else -1, String(loaded.get("state_hash", "?")).substr(0, 16)])
	digest_parts.append(["mobile_session", tracker.state_hash()])

	# ------------------------------------------------------------------ Summary
	var digest := RealmRng.hash_variant(digest_parts)
	var fails := 0
	for g: Dictionary in gates:
		if not bool(g["ok"]):
			fails += 1
	print("M12 DIGEST %s" % digest)
	print("=== M12 LANDPLAN INTEGRATED GATE RESULT: %d/%d PASS ===" % [gates.size() - fails, gates.size()])

	var out_dir := ProjectSettings.globalize_path("res://world/land_plan/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var fo := FileAccess.open(out_dir.path_join("m12_landplan_gates.json"), FileAccess.WRITE)
	fo.store_string(JSON.stringify({
		"suite": "m12_landplan_integrated",
		"pass": gates.size() - fails,
		"total": gates.size(),
		"digest": digest,
		"gates": gates,
	}, "  ", false) + "\n")
	fo.close()
	quit(fails)


# ===================================================================== Shared Verification Helpers

func _list_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for sub: String in d.get_directories():
		out.append_array(_list_gd_files(dir_path.path_join(sub)))
	out.sort()
	return out


func _make_padded_volume(lot_size: Vector3i, pad_depth: int) -> Dictionary:
	var origin := Vector3i(LOT_MARGIN, pad_depth + 4, LOT_MARGIN)
	var vsize := Vector3i(lot_size.x + LOT_MARGIN * 2, lot_size.y + pad_depth + 10, lot_size.z + LOT_MARGIN * 2)
	var vol := VoxelVolume.new()
	vol.create(vsize)
	return {"vol": vol, "origin": origin, "size": vsize}


func _check_lot_overflow(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 12))
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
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


## Strict 6-connected BFS from foundation pad (y <= ground_y) verifying ZERO floating voxels!
func _check_floating(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 12))
	var ground_y := int(b.get("ground_y", origin.y - 1))
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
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
			flt_samples.append(Vector3i(rem % stride_z, idx / stride_y - pad_depth, rem / stride_z))
	return {"total": total, "grounded": q_tail, "floating": total - q_tail, "samples": flt_samples}


func _count_nonzero_in_lot(b: Dictionary) -> int:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 12))
	var sz := vol.get_size()
	var data := vol.get_data()
	var nz := 0
	for y in range(origin.y - pad_depth, origin.y + lot.y):
		var vy := y * sz.z
		for z in range(origin.z, origin.z + lot.z):
			var row_v := sz.x * (z + vy)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row_v] != 0:
					nz += 1
	return nz


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var sz := vol.get_size()
	vol.bake_sky()
	var m := vol.build_mesh(Vector2i(0, 0), Vector2i(sz.x, sz.z), VOX, Vector3.ZERO)
	return {"ok": m != null and m.get_surface_count() >= 1, "surfaces": m.get_surface_count() if m != null else 0}


func _test_4way_facing(builder_fn: Callable) -> Dictionary:
	var facings: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(-1, 0, 0)]
	var counts: Dictionary = {}
	var hashes: Dictionary = {}
	var ok := true
	for f: Vector3i in facings:
		var b: Dictionary = builder_fn.call(f)
		var flt := _check_floating(b)
		var ovf := _check_lot_overflow(b)
		if not bool(b["ok"]) or int(flt["floating"]) != 0 or int(ovf["outside"]) != 0 or Vector3i(b["door_facing"]) != f:
			ok = false
		counts[_count_nonzero_in_lot(b)] = true
		hashes[String(b["hash"])] = true
	if counts.size() != 1 or hashes.size() != 4:
		ok = false
	return {
		"ok": ok,
		"summary": "4 facings (+Z/+X/-Z/-X): same_vox_count=%s, unique_hashes=%d/4" % [str(counts.size() == 1), hashes.size()],
	}


func _check_stair_headroom(b: Dictionary, min_req: int) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var stairs: Array = b["stair_links"]
	var min_clr := 999
	for s: Dictionary in stairs:
		for pt: Vector3i in s["path"]:
			var clr := 0
			for dy in range(0, 36):
				if vol.get_voxel(pt.x, pt.y + dy, pt.z) == 0:
					clr += 1
				else:
					break
			min_clr = mini(min_clr, clr)
	return {"ok": min_clr >= min_req and not stairs.is_empty(), "min_clearance": min_clr}


func _build_barrow(gore_lvl: StringName) -> Dictionary:
	var p := MonsterArchitecture.plan_for({"type": &"undead_barrow_camp", "seed": PLAN_SEED, "gore_level": gore_lvl})
	var pad := _make_padded_volume(p["lot_size"], MonsterArchitecture.GROUND_PAD_DEPTH)
	return MonsterArchitecture.build(p, pad["vol"], pad["origin"])


func _count_group_voxels(b: Dictionary, group: StringName) -> int:
	var pal: VoxelPalette = b["palette"]
	if not pal.groups.has(group):
		return 0
	var target_ids := {}
	for id_v: Variant in pal.groups[group]:
		target_ids[int(id_v)] = true
	var vol: VoxelVolume = b["volume"]
	var c := 0
	for v: int in vol.get_data():
		if target_ids.has(v):
			c += 1
	return c


func _count_diffs_outside_dark_anchors(b_ref: Dictionary, b_cmp: Dictionary) -> int:
	var vol_a: VoxelVolume = b_ref["volume"]
	var vol_b: VoxelVolume = b_cmp["volume"]
	var da: PackedByteArray = vol_a.get_data()
	var db: PackedByteArray = vol_b.get_data()
	var sz := vol_a.get_size()
	var anchors: Array = b_cmp["dark_anchors"]
	var leaks := 0
	for y in range(sz.y):
		var vy := y * sz.z
		for z in range(sz.z):
			var row := sz.x * (z + vy)
			for x in range(sz.x):
				var idx := x + row
				if da[idx] != db[idx]:
					var inside := false
					for an: Dictionary in anchors:
						var mn: Vector3i = an["min"]
						var mx: Vector3i = an["max"]
						if x >= mn.x and x <= mx.x and y >= mn.y and y <= mx.y and z >= mn.z and z <= mx.z:
							inside = true
							break
					if not inside:
						leaks += 1
	return leaks


## Real RigActor multi-waypoint physics walk test through CommandBus + ActorHost (zero player singletons!).
func _test_rig_actor_route(b: Dictionary, waypoints_vox: Array[Vector3i], max_frames_per_leg: int = 240) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var scene := Node3D.new()
	root.add_child(scene)

	var step := 64
	for z in range(origin.z, origin.z + lot.z, step):
		for x in range(origin.x, origin.x + lot.x, step):
			var faces := vol.build_collision(
				Vector2i(x, z),
				Vector2i(mini(x + step, origin.x + lot.x), mini(z + step, origin.z + lot.z)),
				VOX, Vector3.ZERO)
			RigWorld.add_collision(scene, faces)

	var host := ActorHost.new()
	host.paused = true
	scene.add_child(host)

	var start_v: Vector3i = waypoints_vox[0]
	var start_pos := Vector3((float(start_v.x) + 0.5) * VOX, (float(start_v.y) + 0.5) * VOX, (float(start_v.z) + 0.5) * VOX)

	var mat := StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	var actor := RigWorld.spawn_actor(scene, start_pos, PI, mat, glow, RigParts.villager(RigWorld.look(0)), &"", 0x0001_0000_0000_1212)
	actor.step_over = true
	var slot := host.join_player(actor)
	var src := host.source_for(slot)

	await physics_frame
	await physics_frame
	for _s in 12:
		host.step(1.0 / 60.0)
		await physics_frame

	var arrived := true
	var falls := 0
	var kill_y := float(origin.y - 8) * VOX
	var total_dist := 0.0
	var prev_p := actor.global_position

	for wi in range(1, waypoints_vox.size()):
		var tv: Vector3i = waypoints_vox[wi]
		var target_pos := Vector3((float(tv.x) + 0.5) * VOX, (float(tv.y) + 0.5) * VOX, (float(tv.z) + 0.5) * VOX)
		var leg_ok := false
		for _f in max_frames_per_leg:
			var diff := Vector3(target_pos.x - actor.global_position.x, 0.0, target_pos.z - actor.global_position.z)
			if diff.length() <= 0.36:
				leg_ok = true
				break
			src.send(&"move", {"dir": diff.normalized()})
			host.step(1.0 / 60.0)
			await physics_frame
			total_dist += Vector2(actor.global_position.x - prev_p.x, actor.global_position.z - prev_p.z).length()
			prev_p = actor.global_position
			if actor.global_position.y < kill_y:
				falls += 1
				break
		if not leg_ok:
			arrived = false
			break

	var end_y_m := actor.global_position.y
	var gs := actor.ground_steps
	var asteps := actor.air_steps
	scene.queue_free()
	await physics_frame
	await physics_frame
	return {
		"arrived": arrived,
		"falls": falls,
		"dist_m": total_dist,
		"end_y_m": end_y_m,
		"ground_steps": gs,
		"air_steps": asteps,
	}
