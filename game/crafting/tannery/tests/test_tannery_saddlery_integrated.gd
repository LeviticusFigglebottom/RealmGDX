extends SceneTree
## Integrated Headless 29-Gate Verification Suite for Medieval Bark-Tanning Pits,
## Royal Saddlers, Master Cordwainers, Cuir-Bouilli Wax-Boiled Armour & River-Pollution Law
## natively inside `game/crafting/tannery/`.
##
## Run TWICE for 100% bit-identical SHA-256 TANNERY_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://crafting/tannery/tests/test_tannery_saddlery_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8686868686868686  # > 2^52, exercises lossless $i64 JSON encoding

var _passed := 0
var _failed := 0
var _digest_parts: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX BARK-TANNING PITS, CUIR-BOUILLI, ROYAL SADDLERS, CORDWAINERS & RIVER LAW GATE SUITE ===")

	TannerySaddlerySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_fauna_forestry_weather_and_under_tanned_crack()
	_gate_g3_mattersim_cuir_bouilli_and_m9_armour()
	_gate_g4_saddlers_cordwainers_hallmark_and_monopoly_statute()
	_gate_g5_river_pollution_law_mills_medicine_and_trial()
	_gate_g6_strict_2p_coop_gamesession_isolation()
	_gate_g7_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("TANNERY_DIGEST=%s" % digest)
	print("=== TANNERY & SADDLERY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 131) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


func _make_trial_sim(seed_val: int, nf: NoticeFeed = null) -> TrialSim:
	var ccd := CcData.new()
	ccd.load_all()
	var ts := TrialSim.new(ccd, seed_val)
	if nf != null:
		ts.notice_feed = nf
	return ts


func _enroll_journeyman_guild(gsim: CraftGuildSim, ledger: ItemLedger, slot: int, slug: String) -> int:
	var gid := gsim.get_guild_id_by_slug(slug)
	gsim.submit_command(slot, &"guild_enroll_apprentice", {"guild_id": gid}, ledger)
	var tasks: Array = gsim.get_guild(gid).get("tasks", [])
	for ti in range(mini(3, tasks.size())):
		gsim.submit_command(slot, &"guild_complete_task", {"guild_id": gid, "task_id": String(tasks[ti])}, ledger)
	return gid


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Voxel Dioramas (9 Gates)

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Tannery CommandOps & 4 Leathercraft Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in TannerySaddlerySim.TANNERY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"tannery_boil_cuir_bouilli", {"batch_id": 1})
	_check(cmds_ok and TannerySaddlerySim.TANNERY_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Tannery CommandOps registered & strict arg schemas enforced",
		"ops=%d missing_arg_err=%s" % [TannerySaddlerySim.TANNERY_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in TanneryVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = TanneryVoxelBuilder.ALL_ASSEMBLIES[i]
		var hashes := {}
		var counts := {}
		var flt_sum := 0
		var ovf_sum := 0
		var mesh_ok := true
		var pal_ok := true
		var fac_ok := true
		var p_sz := 0

		for fac: Vector3i in facings:
			total_builds += 1
			var plan := TanneryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8600 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], TanneryVoxelBuilder.GROUND_PAD_DEPTH)
			var res := TanneryVoxelBuilder.build(plan, pad["vol"], pad["origin"])

			var flt := _check_floating(res)
			var ovf := _check_lot_overflow(res)
			var msh := _check_mesh(res)
			flt_sum += int(flt["floating"])
			ovf_sum += int(ovf["outside"])
			if not bool(msh["ok"]):
				mesh_ok = false
			p_sz = int(res["palette_size"])
			max_pal = maxi(max_pal, p_sz)
			if p_sz >= 255:
				pal_ok = false
			var pa: Dictionary = res["palette_audit"]
			if not bool(pa["ok"]) or int(pa["sway_violations"]) != 0 or int(pa["glow_violations"]) != 0 \
					or int(pa["surface_violations"]) != 0 or float(pa["cloth_roughness_min"]) < 0.85 \
					or float(pa["cloth_metallic"]) != 0.0:
				cloth_all_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Deterministic rebuild -> bit-identical hash
		var p_a := TanneryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8600 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], TanneryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := TanneryVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], TanneryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := TanneryVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-34s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 tannery/saddlery/cordwainer builds verified — shared palette < 255 & matte non-swaying cloth + hides (§3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# 3 Negative Controls: injected floater, lot overflow & swaying draped-hide cloth MUST be caught!
	var nc_p := TanneryVoxelBuilder.plan_for({"assembly_id": &"riverside_bark_tanning_yard", "seed": 8699})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], TanneryVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := TanneryVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"castle_ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 120, nc_o.y + 68, nc_o.z + 100, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 25, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var hide_id := int((bad_pal.groups[&"hide_cordovan"] as Array)[0])
	(bad_entries[hide_id] as Array)[1] = 0.50
	var cloth_neg := TanneryVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying hide_cordovan cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: FaunaEcologySim + ForestryGlassworksSim + WeatherClimateSim Frost + Short-Tanning Crack (4 Gates)

func _gate_g2_fauna_forestry_weather_and_under_tanned_crack() -> void:
	print("\n[Gate G2] Live Chronicle + FaunaEcologySim Hides + ForestryGlassworksSim Oak Tanbark + Winter Frost (-40%) vs Short-Tanning Crack")
	var ch := _make_live_chronicle(131)
	var sim := TannerySaddlerySim.new(WORLD_SEED, 2880, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	var bind_r := sim.bind_chronicle(ch)

	var rot_ok := not sim.yards.is_empty()
	for yd: Dictionary in sim.yards:
		var hv := HeraldryGenerator.validate_arms(yd["guild_arms"])
		if not (bool(hv.get("valid", false)) and bool(hv.get("rule_of_tincture_ok", false))):
			rot_ok = false
	_check(bool(bind_r["ok"]) and sim.yards.size() >= 3 and String(bind_r["chronicle_state_hash"]) != "" and rot_ok,
		"G2.1: Live C++ Chronicle bound into Riverside Tannery Yards with 100%% Rule-of-Tincture Guild Heraldry",
		"yards=%d first=%s" % [sim.yards.size(), String(sim.yards[0]["yard_name"])])

	var ledger := ItemLedger.new(null, WORLD_SEED, 118, 2880)
	ledger.join_player(0, 86001, "Master Tanner Osric", "Harrow Ford", "hearthfolk", 5000)
	sim.join_slot(0, 86001, "Master Tanner Osric", 5000, "hearthfolk")

	# Live FaunaEcologySim: spawn mixed_forest red_stag & wild_boar herds and hunt real raw hides into ItemLedger!
	var fsim := FaunaEcologySim.new(WORLD_SEED + 3, 2880, true)
	fsim.join_slot(0, 86001, "Master Tanner Osric", 500)
	var stag_h := fsim.spawn_herd("red_stag", "mixed_forest", 10, 0, 0, "exposed", int(sim.yards[0]["chronicle_settlement_id"]))
	var stag_hid := int(stag_h["herd_id"])
	fsim.submit_command(0, &"fauna_track_herd", {"herd_id": stag_hid})
	var hunt_r := fsim.submit_command(0, &"fauna_hunt_harvest", {"herd_id": stag_hid, "take_count": 2}, ledger)

	# Live ForestryGlassworksSim: charter & coppice oak timber + burn turf-sealed charcoal clamp for oak tanbark & potash!
	var wood_sim := ForestryGlassworksSim.new(WORLD_SEED + 5, 2880, 118)
	wood_sim.bind_chronicle(ch)
	wood_sim.join_slot(0, 86001, "Master Tanner Osric", 3000, "hearthfolk")
	var comp_id := wood_sim.list_compartment_ids()[0]
	wood_sim.submit_command(0, &"forestry_charter_compartment", {"compartment_id": comp_id}, ledger)
	wood_sim.submit_command(0, &"forestry_harvest_woodland", {"compartment_id": comp_id, "harvest_mode": "coppice_replant", "tons_requested": 12}, ledger)
	wood_sim.submit_command(0, &"forestry_burn_charcoal_clamp", {"compartment_id": comp_id, "cordwood_tons": 6, "turf_sealed": true, "windbreak_built": true}, ledger)
	var oak_before := int(wood_sim.get_slot_state(0)["oak_timber_tons"])
	var pot_before := int(wood_sim.get_slot_state(0)["potash_stock"])

	var w_mild := WeatherClimateSim.new(8601, "temperate_meadow", 720, true)
	w_mild.set_weather_override("clear", "Spring", 14, 140, 60, 400, 10000, 65, 0)
	var ctx_mild := {"ledger": ledger, "fauna_sim": fsim, "forestry_sim": wood_sim, "weather_sim": w_mild}

	# Lay 12-month Oak-Tanbark Pit pulling BOTH live FaunaEcologySim hide & ForestryGlassworksSim oak bark + potash!
	var b12 := sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "red_stag_buckskin", "tanning_months": 12,
		"pit_hurdles_covered": false, "use_oak_tanbark": true,
	}, ctx_mild)
	var oak_after := int(wood_sim.get_slot_state(0)["oak_timber_tons"])
	var pot_after := int(wood_sim.get_slot_state(0)["potash_stock"])

	_check(bool(hunt_r["ok"]) and bool(b12["ok"]) and String(b12["hide_source"]) == "fauna_ecology_sim" \
			and String(b12["bark_source"]) == "forestry_glassworks_sim" \
			and String(b12["lime_source"]) == "forestry_glassworks_potash" \
			and oak_after == oak_before - 1 and pot_after == pot_before - 1 \
			and int(b12["cost_cp"]) == 0 and not bool(b12["under_tanned_crack"]) \
			and int(b12["tannin_penetration_bp"]) >= 9500,
		"G2.2: Live FaunaEcologySim hide + ForestryGlassworksSim oak tanbark & potash -> 12-mo guild_cured_sound (0 vendor surcharge)",
		"hide=%s bark=%s oak=%d->%d tannin=%d.%02d%%" % [
			String(b12["hide_source"]), String(b12["bark_source"]), oak_before, oak_after,
			int(b12["tannin_penetration_bp"]) / 100, int(b12["tannin_penetration_bp"]) % 100])

	# Winter Frost (-8.0°C Blizzard in live WeatherClimateSim): Uncovered pit slows exact -40% vs Thatched Pit-Hurdles 0% slowdown!
	var w_frost := WeatherClimateSim.new(8602, "alpine", 720, true)
	w_frost.set_weather_override("blizzard", "Winter", -8, -80, 180, 6000, 1800, 82, 0)
	var ctx_frost := {"ledger": ledger, "weather_sim": w_frost}
	var b_uncov := sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "ox_butt", "tanning_months": 10,
		"pit_hurdles_covered": false, "use_oak_tanbark": true,
	}, ctx_frost)
	var b_hurdle := sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "ox_butt", "tanning_months": 10,
		"pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx_frost)
	_check(bool(b_uncov["ok"]) and bool(b_hurdle["ok"]) \
			and bool(b_uncov["frost_slowed"]) and int(b_uncov["pit_cure_rate_bp"]) == 6000 and int(b_uncov["effective_months"]) == 6 \
			and (not bool(b_hurdle["frost_slowed"])) and int(b_hurdle["pit_cure_rate_bp"]) == 10000 and int(b_hurdle["effective_months"]) == 10,
		"G2.3: Live WeatherClimateSim sub-zero frost slows uncovered oak-bark pit exact -40% (6000 bp) vs thatched pit-hurdles (10000 bp)",
		"uncovered=%dmo (rate=%d%%) vs hurdles=%dmo (rate=%d%%)" % [
			int(b_uncov["effective_months"]), int(b_uncov["pit_cure_rate_bp"]) / 100,
			int(b_hurdle["effective_months"]), int(b_hurdle["pit_cure_rate_bp"]) / 100])

	# Negative Control: Rushed Short-Tanning (4 months < 6) -> under_tanned_crack -> rejected by Guild Hall-Mark & splits on campaign!
	var b_rush := sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "ox_butt", "tanning_months": 4,
		"pit_hurdles_covered": false, "use_oak_tanbark": true,
	}, ctx_mild)
	var rush_bid := int(b_rush["batch_id"])
	var hm_rej := sim.submit_command(0, &"tannery_inspect_guild_mark", {
		"target_kind": "batch", "target_id": rush_bid, "request_royal_patent": false, "guild_id": 0,
	}, {"ledger": ledger})
	var craft_split := sim.submit_command(0, &"tannery_craft_saddlery_or_boots", {
		"batch_id": rush_bid, "craft_product": "war_saddle_barding", "gilded_emboss": false, "target_ref_id": 0,
	}, {"ledger": ledger})
	var acct_g2 := sim.verify_accounting_balance()
	_check(bool(b_rush["under_tanned_crack"]) and String(b_rush["leather_status"]) == "under_tanned_crack" \
			and (not bool(hm_rej["ok"])) and String(hm_rej["error"]) == "hallmark_rejected_under_tanned" \
			and (not bool(craft_split["ok"])) and String(craft_split["error"]) == "under_tanned_crack_split" \
			and bool(craft_split.get("splits_on_campaign", false)) \
			and bool(acct_g2["ok"]) and int(acct_g2["drift_cp"]) == 0,
		"G2.4 NegControl: Rushed 4-mo tanning yields brittle under_tanned_crack -> rejected by Guild Hall-Mark & splits on campaign (0 cp drift)",
		"hm_err=%s craft_err=%s drift=%d cp" % [String(hm_rej["error"]), String(craft_split["error"]), int(acct_g2["drift_cp"])])

	_digest_parts.append(["g2_tanning", int(b12["tannin_penetration_bp"]), int(b_uncov["pit_cure_rate_bp"]), int(b_rush["effective_months"])])


# ===================================================================== Gate G3: Live C++ MatterSim Cuir-Bouilli Wax-Boiling & M9ArmourMaterials (4 Gates)

func _gate_g3_mattersim_cuir_bouilli_and_m9_armour() -> void:
	print("\n[Gate G3] Live C++ MatterSim Cuir-Bouilli Wax-Boiling (95°C Hardened vs >=160°C Scorched Char) & M9ArmourMaterials")
	var sim := TannerySaddlerySim.new(WORLD_SEED + 17, 4320, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	var am := M9ArmourMaterials.new()
	var ledger := ItemLedger.new(null, WORLD_SEED + 17, 118, 4320)
	ledger.join_player(0, 86011, "Master Currier Bram", "Harrow Ford", "hearthfolk", 5000)
	sim.join_slot(0, 86011, "Master Currier Bram", 5000, "hearthfolk")
	var ctx := {"ledger": ledger, "armour_sys": am}

	# Lay 2 full 12-month heavy boar armour-hide batches
	var b_good := sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "boar_heavy_hide", "tanning_months": 12,
		"pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx)
	var b_scorch := sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "boar_heavy_hide", "tanning_months": 12,
		"pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx)

	# 1. POSITIVE CONTROL: Controlled 95.0°C (85..110°C) live C++ MatterSim beeswax-resin cauldron -> Cuir-Bouilli Brigandine!
	var c_good := sim.submit_command(0, &"tannery_boil_cuir_bouilli", {
		"batch_id": int(b_good["batch_id"]), "cauldron_temp_dc": 950, "immersion_minutes": 18, "armour_form": "cuir_brigandine",
	}, ctx)
	var mp_good: Dictionary = c_good.get("matter_probe", {})
	var c_lid := int(c_good.get("ledger_item_id", 0))
	var c_item: ItemModel = ledger.get_item(0, c_lid)
	_check(bool(c_good["ok"]) and String(c_good["cuir_status"]) == "cuir_bouilli_hardened" \
			and (not bool(c_good["cuir_scorched_brittle"])) and int(c_good["rigidity_bp"]) >= 9200 \
			and int(mp_good.get("molten_wax_cells", 0)) > 0 and int(mp_good.get("char_cells", 1)) == 0 \
			and bool(mp_good.get("is_optimal_cuir_bouilli", false)) \
			and c_lid > RealmRng.MAX_JSON_SAFE_INT and c_item != null and c_item.promoted,
		"G3.1: Live C++ MatterSim 95°C beeswax-resin bath melts tallow (0 char) -> hardened Cuir-Bouilli Brigandine ($i64 promoted)",
		"molten=%d char=%d rigidity=%d bp item=0x%s" % [
			int(mp_good["molten_wax_cells"]), int(mp_good["char_cells"]), int(c_good["rigidity_bp"]),
			RealmRng.to_hex64(c_lid).substr(0, 10)])

	# 2. Live M9ArmourMaterials Comparison: Cuir-Bouilli cuts & pierces far above raw leather at <50% steel plate mass!
	_check(bool(c_good["m9_equip_ok"]) \
			and int(c_good["m9_cut_red_bp"]) > int(c_good["m9_raw_leather_cut_bp"]) \
			and int(c_good["m9_pierce_red_bp"]) > int(c_good["m9_raw_leather_pierce_bp"]) \
			and int(c_good["weight_vs_plate_bp"]) <= 5000 \
			and int(c_good["frost_insulation_bp"]) >= 5000,
		"G3.2: Live M9ArmourMaterials confirms Cuir-Bouilli beats raw leather cut/pierce at 48% plate weight (+50% frost insulation)",
		"cuir cut=%d%% pierce=%d%% vs raw cut=%d%% pierce=%d%% | mass=%d%% plate" % [
			int(c_good["m9_cut_red_bp"]) / 100, int(c_good["m9_pierce_red_bp"]) / 100,
			int(c_good["m9_raw_leather_cut_bp"]) / 100, int(c_good["m9_raw_leather_pierce_bp"]) / 100,
			int(c_good["weight_vs_plate_bp"]) / 100])

	# 3. NEGATIVE CONTROL: Overheated 180.0°C (>= 160°C) cauldron -> live C++ MatterSim `char` scorch -> cuir_scorched_brittle (0 utility!)
	var c_bad := sim.submit_command(0, &"tannery_boil_cuir_bouilli", {
		"batch_id": int(b_scorch["batch_id"]), "cauldron_temp_dc": 1800, "immersion_minutes": 20, "armour_form": "horse_chanfron",
	}, ctx)
	var mp_bad: Dictionary = c_bad.get("matter_probe", {})
	var hm_scorch := sim.submit_command(0, &"tannery_inspect_guild_mark", {
		"target_kind": "cuir_bouilli", "target_id": int(c_bad["cuir_id"]), "request_royal_patent": false, "guild_id": 0,
	}, ctx)
	var acct_g3 := sim.verify_accounting_balance()
	_check((not bool(c_bad["ok"])) and String(c_bad["error"]) == "cuir_scorched_brittle" \
			and bool(c_bad["cuir_scorched_brittle"]) and int(c_bad["armour_utility_bp"]) == 0 \
			and int(mp_bad.get("char_cells", 0)) > 0 \
			and (not bool(hm_scorch["ok"])) and String(hm_scorch["error"]) == "hallmark_rejected_scorched_brittle" \
			and bool(acct_g3["ok"]) and int(acct_g3["drift_cp"]) == 0,
		"G3.3 NegControl (180°C >= 160°C): Live C++ MatterSim scorch/char -> cuir_scorched_brittle (0% utility, hallmark rejected, 0 cp drift)",
		"char=%d smoke=%d intact=%d/16 utility=%d drift=%d cp" % [
			int(mp_bad["char_cells"]), int(mp_bad["smoke_cells"]), int(mp_bad["intact_leather_cells"]),
			int(c_bad["armour_utility_bp"]), int(acct_g3["drift_cp"])])

	# 4. Thermal Curve Sampler Verification (`50°C..200°C`)
	var curve := TannerySaddlerySim.sample_cuir_bouilli_thermal_curve()
	var hit_opt := false
	var hit_scorch := false
	for row: Dictionary in curve:
		if int(row["temp_c"]) == 90 and String(row["zone"]) == "cuir_bouilli_optimal" and int(row["armour_utility_bp"]) >= 9000:
			hit_opt = true
		if int(row["temp_c"]) == 160 and String(row["zone"]) == "cuir_scorched_brittle" and int(row["armour_utility_bp"]) == 0:
			hit_scorch = true
	_check(curve.size() >= 15 and hit_opt and hit_scorch,
		"G3.4: Pure fixed-point Cuir-Bouilli thermal curve verified (85-110°C optimal vs >=160°C zero-utility char)",
		"pts=%d opt=%s scorch=%s" % [curve.size(), str(hit_opt), str(hit_scorch)])

	_digest_parts.append(["g3_cuir", int(c_good["m9_cut_red_bp"]), int(c_good["m9_pierce_red_bp"]), int(mp_bad["char_cells"])])


# ===================================================================== Gate G4: Royal Saddlers, Master Cordwainers, Hallmark & Guild Boundary Statute (4 Gates)

func _gate_g4_saddlers_cordwainers_hallmark_and_monopoly_statute() -> void:
	print("\n[Gate G4] Live StablesFalconrySim War-Saddle + WildernessExpeditionSim March-Boots + $i64 Masterworks & Guild Monopoly Statute")
	var ch := _make_live_chronicle(131)
	var sim := TannerySaddlerySim.new(WORLD_SEED + 29, 5760, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 29, 118, 5760)
	ledger.join_player(0, 86021, "Royal Saddler & Cordwainer Roland", "Harrow Ford", "hearthfolk", 6000)
	sim.join_slot(0, 86021, "Royal Saddler & Cordwainer Roland", 6000, "hearthfolk")

	var gsim := CraftGuildSim.new(WORLD_SEED + 29, 5760, 118)
	gsim.attach_notice_feed(nf)
	gsim.anchor_guilds_to_chronicle(ch)
	gsim.join_slot(0, 86021, "Royal Saddler & Cordwainer Roland", 1500, "hearthfolk")
	var weavers_gid := _enroll_journeyman_guild(gsim, ledger, 0, "weavers")

	var tsim := _make_trial_sim(WORLD_SEED + 31, nf)

	# Live StablesFalconrySim: Acquire Royal Destrier Warhorse & Arctic Gyrfalcon!
	var ssim := StablesFalconrySim.new(WORLD_SEED + 33, 5760, 118)
	ssim.register_slot(0, "Royal Saddler & Cordwainer Roland", "Royal Valenmere Stud", "hearthfolk", 2000, 86021)
	var dest_r := ssim.acquire_foundation_companion(0, "destrier", "male", "Ironhoof")
	var dest_id := int(dest_r["companion_id"])
	var stam_before := int((ssim.get_companion(dest_id)["traits"] as Dictionary)["stamina_bp"])
	var hawk_r := ssim.acquire_foundation_companion(0, "gyrfalcon", "female", "Frostwing")
	var hawk_id := int(hawk_r["companion_id"])

	# Live WildernessExpeditionSim: Charter Alpine Pass expedition!
	var esim := WildernessExpeditionSim.new(WORLD_SEED + 35, 5760, 118)
	esim.join_slot(0, 86021, "Royal Saddler & Cordwainer Roland", 2500)
	var town_id := esim.list_launch_town_ids()[0]
	var exp_r := esim.charter_expedition(0, "alpine_summit_pass", "Highspire Trek", town_id, "pack_mules")
	var exp_id := int(exp_r["expedition_id"])
	esim.expeditions[exp_id]["thermal_strain_bp"] = 4000  # Simulate wet/cold march strain before boots!

	var ctx := {
		"ledger": ledger, "stables_sim": ssim, "exped_sim": esim, "trial_sim": tsim, "guild_sim": gsim,
	}

	# Lay 4 sound leather batches (ox_butt x2, calf_cordovan oak x1, calf_cordovan alum x1)
	var b_sad := int(sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "ox_butt", "tanning_months": 12, "pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx)["batch_id"])
	var b_boot1 := int(sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "ox_butt", "tanning_months": 12, "pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx)["batch_id"])
	var b_cord := int(sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "calf_cordovan", "tanning_months": 12, "pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx)["batch_id"])
	var b_glov := int(sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "calf_cordovan", "tanning_months": 6, "pit_hurdles_covered": true, "use_oak_tanbark": false,
	}, ctx)["batch_id"])

	# 1. Royal Saddlers: High-Cantle War-Saddle & Embossed Barding -> Live StablesFalconrySim coupling!
	var sad_r := sim.submit_command(0, &"tannery_craft_saddlery_or_boots", {
		"batch_id": b_sad, "craft_product": "war_saddle_barding", "gilded_emboss": true, "target_ref_id": dest_id,
	}, ctx)
	var dest_after := ssim.get_companion(dest_id)
	var sad_lid := int(sad_r["ledger_item_id"])
	_check(bool(sad_r["ok"]) and bool(sad_r["stables_coupled"]) \
			and int(sad_r["lance_shock_retention_bonus_bp"]) == 2200 \
			and int(sad_r["horse_galling_fatigue_reduction_bp"]) == 3000 \
			and int(dest_after["lance_shock_retention_bonus_bp"]) == 2200 \
			and int(dest_after["horse_galling_fatigue_reduction_bp"]) == 3000 \
			and int((dest_after["traits"] as Dictionary)["stamina_bp"]) > stam_before \
			and sad_lid > RealmRng.MAX_JSON_SAFE_INT and bool(sad_r["promoted"]),
		"G4.1: High-Cantle War-Saddle couples live with StablesFalconrySim (+22% shock retention, -30% horse galling, $i64 promoted)",
		"steed=%s shock=+%d%% galling=-%d%% stam=%d->%d" % [
			String(dest_after["name"]), int(sad_r["lance_shock_retention_bonus_bp"]) / 100,
			int(sad_r["horse_galling_fatigue_reduction_bp"]) / 100, stam_before,
			int((dest_after["traits"] as Dictionary)["stamina_bp"])])

	# 2. Master Cordwainers WITHOUT Royal Patent -> Greased Expedition March-Boots couple live with WildernessExpeditionSim
	#    AND trigger medieval Tanner/Cordwainer Guild Boundary Monopoly fine via TrialSim!
	var boot_r := sim.submit_command(0, &"tannery_craft_saddlery_or_boots", {
		"batch_id": b_boot1, "craft_product": "expedition_march_boots", "gilded_emboss": false, "target_ref_id": exp_id,
	}, ctx)
	var exp_after := esim.get_expedition(exp_id)
	var t_st := tsim.get_slot_status(0)
	_check(bool(boot_r["ok"]) and bool(boot_r["exped_coupled"]) \
			and int(boot_r["foot_attrition_reduction_bp"]) == 3500 \
			and int(boot_r["daily_pace_bonus_bp"]) == 1800 \
			and int(exp_after["foot_attrition_reduction_bp"]) == 3500 \
			and int(exp_after["daily_pace_bonus_bp"]) == 1800 \
			and int(exp_after["thermal_strain_bp"]) == 2600,
		"G4.2: Greased Welted Expedition March-Boots couple live with WildernessExpeditionSim (-35% foot attrition, +18% pace)",
		"exped=%s attrition=-%d%% pace=+%d%% strain=4000->%d" % [
			String(exp_after["expedition_name"]), int(boot_r["foot_attrition_reduction_bp"]) / 100,
			int(boot_r["daily_pace_bonus_bp"]) / 100, int(exp_after["thermal_strain_bp"])])

	_check(bool(boot_r["monopoly_statute_breached"]) and (not bool(boot_r["monopoly_exempt_by_patent"])) \
			and int(boot_r["monopoly_fine_cp"]) == TannerySaddlerySim.GUILD_MONOPOLY_FINE_CP \
			and int(t_st["completed_trials"]) >= 1,
		"G4.3: Tanner/Cordwainer Guild Boundary Statute fines unpatented dual-trade via live TrialSim (-140 cp)",
		"verdict=%s fine=%d cp trials=%d" % [String(boot_r["monopoly_trial_verdict"]), int(boot_r["monopoly_fine_cp"]), int(t_st["completed_trials"])])

	# 3. Grant Crown Royal Patent -> craft Gilded Cordovan Court Slippers (0 monopoly fine!) + Alumed Falconry Gauntlets + Guild Hall-Mark!
	var pat_r := sim.submit_command(0, &"tannery_inspect_guild_mark", {
		"target_kind": "patent", "target_id": 0, "request_royal_patent": true, "guild_id": 0,
	}, ctx)
	var slip_r := sim.submit_command(0, &"tannery_craft_saddlery_or_boots", {
		"batch_id": b_cord, "craft_product": "cordovan_court_slippers", "gilded_emboss": true, "target_ref_id": 0,
	}, ctx)
	var glov_r := sim.submit_command(0, &"tannery_craft_saddlery_or_boots", {
		"batch_id": b_glov, "craft_product": "falconry_gauntlets", "gilded_emboss": true, "target_ref_id": hawk_id,
	}, ctx)
	var seal_r := sim.submit_command(0, &"tannery_inspect_guild_mark", {
		"target_kind": "product", "target_id": int(slip_r["product_id"]), "request_royal_patent": false, "guild_id": weavers_gid,
	}, ctx)
	var slip_item: ItemModel = ledger.get_item(0, int(slip_r["ledger_item_id"]))
	var acct_g4 := sim.verify_accounting_balance()
	_check(bool(pat_r["ok"]) and bool(pat_r["has_royal_patent"]) \
			and bool(slip_r["ok"]) and (not bool(slip_r["monopoly_statute_breached"])) and bool(slip_r["monopoly_exempt_by_patent"]) \
			and int(slip_r["monopoly_fine_cp"]) == 0 \
			and bool(glov_r["ok"]) and bool(glov_r["stables_coupled"]) \
			and bool(seal_r["ok"]) and String(seal_r["seal_code"]).begins_with("TGL-SEAL-") \
			and slip_item != null and slip_item.promoted and ("tannery_guild_sealed" in slip_item.quirks) \
			and bool(acct_g4["ok"]) and int(acct_g4["drift_cp"]) == 0,
		"G4.4: Royal Patent exempts dual-trade (0 fine); Cordovan Slippers & Falconry Gauntlets promoted ($i64) & Guild-Sealed (0 cp drift)",
		"seal=%s patent=0x%s drift=%d cp" % [
			String(seal_r["seal_code"]), RealmRng.to_hex64(int(pat_r["royal_patent_id"])).substr(0, 10), int(acct_g4["drift_cp"])])

	_digest_parts.append(["g4_saddlers_cordwainers", String(seal_r["seal_code"]), int(slip_r["net_sale_cp"]), int(acct_g4["guild_treasury_cp"])])


# ===================================================================== Gate G5: River-Pollution Ordinances (HydropowerMills + PlagueMedicine + TrialSim + NoticeFeed) (3 Gates)

func _gate_g5_river_pollution_law_mills_medicine_and_trial() -> void:
	print("\n[Gate G5] Live HydropowerMillsSim + PlagueMedicineSim + TrialSim + NoticeFeed River-Pollution Ordinances")
	var ch := _make_live_chronicle(131)
	var sim := TannerySaddlerySim.new(WORLD_SEED + 43, 7200, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 43, 118, 7200)
	ledger.join_player(0, 86031, "Compliant Downstream Tanner Hugh", "Harrow Ford", "hearthfolk", 4000)
	ledger.join_player(1, 86032, "Polluting Upstream Tanner Snipe", "Harrow Ford", "hearthfolk", 4000)
	sim.join_slot(0, 86031, "Compliant Downstream Tanner Hugh", 4000, "hearthfolk")
	sim.join_slot(1, 86032, "Polluting Upstream Tanner Snipe", 4000, "hearthfolk")

	# Live HydropowerMillsSim: construct Dye/Fulling Mill downstream of river wells
	var hsim := HydropowerMillsSim.new(WORLD_SEED + 45, 7200, 118)
	hsim.bind_chronicle(ch)
	hsim.join_slot(0, 86031, "Compliant Downstream Tanner Hugh", 3000, "hearthfolk")
	var mill_r := hsim.submit_command(0, &"mills_construct_facility", {
		"settlement_index": 0, "facility_kind": "fulling_mill", "river_mile": 3,
	}, ledger)
	var mill_fid := int(mill_r["facility_id"])

	# Live PlagueMedicineSim: bind Chronicle towns & seed waterborne sanitation baseline
	var msim := PlagueMedicineSim.new(WORLD_SEED + 47, 7200, 118)
	msim.bind_trade_network(ch)
	var town_id := msim.list_town_ids()[0]
	msim.towns[town_id]["sanitation_bp"] = 6000
	var r0_clean := int(msim.compute_town_epidemic_rates(town_id, "red_flux")["r0_bp"])

	var tsim := _make_trial_sim(WORLD_SEED + 49, nf)
	var ctx := {
		"ledger": ledger, "mills_sim": hsim, "med_sim": msim, "trial_sim": tsim,
		"target_town_id": town_id, "target_mill_id": mill_fid,
	}

	# 1. POSITIVE CONTROL (Slot 0): Compliant Downstream Settling-Lagoon -> 0 fine, 0 miasma, 0 mill damage, 0 TrialSim charges!
	var lag_r := sim.submit_command(0, &"tannery_discharge_vat_effluent", {
		"yard_index": 0, "river_siting": "downstream", "use_settling_lagoon": true, "effluent_barrels": 10,
	}, ctx)
	var r0_after_clean := int(msim.compute_town_epidemic_rates(town_id, "red_flux")["r0_bp"])
	var mill_after_clean := hsim.get_facility(mill_fid)
	var t0_st := tsim.get_slot_status(0)
	_check(bool(lag_r["ok"]) and bool(lag_r["compliant"]) and int(lag_r["nuisance_fine_cp"]) == 0 \
			and int(lag_r["miasma_delta_bp"]) == 0 and int(lag_r["mill_damage_bp"]) == 0 \
			and (not bool(lag_r["forced_downstream_relocation_order"])) \
			and r0_after_clean == r0_clean and int(mill_after_clean["integrity_bp"]) == 10000 \
			and int(t0_st["completed_trials"]) == 0,
		"G5.1: Compliant downstream settling-lagoon incurs 0 fines, 0 PlagueMedicineSim miasma, 0 HydropowerMillsSim damage & 0 trials",
		"red_flux_R0=%d (unchanged) mill_int=%d bp fine=0 cp" % [r0_after_clean, int(mill_after_clean["integrity_bp"])])

	# 2. NEGATIVE CONTROL (Slot 1): Illegal Upstream Effluent Dumping above wells & dye-mills!
	var dump_r := sim.submit_command(1, &"tannery_discharge_vat_effluent", {
		"yard_index": 0, "river_siting": "upstream", "use_settling_lagoon": false, "effluent_barrels": 12,
	}, ctx)
	var mill_fouled := hsim.get_facility(mill_fid)
	var t1_st := tsim.get_slot_status(1)
	var toasts_s1 := nf.get_toasts(1)
	_check((not bool(dump_r["ok"])) and String(dump_r["error"]) == "upstream_effluent_nuisance_fine" \
			and bool(dump_r["med_coupled"]) and int(dump_r["med_r0_after_bp"]) > int(dump_r["med_r0_before_bp"]) \
			and int(dump_r["med_san_after_bp"]) < int(dump_r["med_san_before_bp"]) \
			and bool(dump_r["mills_coupled"]) and bool(mill_fouled.get("effluent_fouled", false)) \
			and int(mill_fouled["integrity_bp"]) < 10000 \
			and int(dump_r["nuisance_fine_cp"]) == TannerySaddlerySim.UPSTREAM_EFFLUENT_FINE_CP \
			and bool(dump_r["forced_downstream_relocation_order"]) \
			and int(t1_st["completed_trials"]) >= 1 and toasts_s1.size() >= 1,
		"G5.2: Upstream effluent spikes PlagueMedicineSim red_flux R0, fouls HydropowerMillsSim, posts NoticeFeed & convicts via TrialSim + relocation!",
		"red_flux_R0=%d->%d mill_int=10000->%d fine=%d cp verdict=%s" % [
			int(dump_r["med_r0_before_bp"]), int(dump_r["med_r0_after_bp"]),
			int(mill_fouled["integrity_bp"]), int(dump_r["nuisance_fine_cp"]), String(dump_r["trial_verdict"])])

	var acct_g5 := sim.verify_accounting_balance()
	_check(bool(acct_g5["ok"]) and int(acct_g5["drift_cp"]) == 0 \
			and int(acct_g5["municipal_treasury_cp"]) == TannerySaddlerySim.UPSTREAM_EFFLUENT_FINE_CP,
		"G5.3: Municipal river-nuisance fine accounting conserved cleanly (0 cp drift)",
		"municipal_treasury=%d cp drift=%d cp" % [int(acct_g5["municipal_treasury_cp"]), int(acct_g5["drift_cp"])])

	_digest_parts.append(["g5_river_law", int(dump_r["med_r0_after_bp"]), int(mill_fouled["integrity_bp"]), int(dump_r["nuisance_fine_cp"])])


# ===================================================================== Gate G6: Strict 2P Co-op GameSession/PlayerSlots Isolation (2 Gates)

func _gate_g6_strict_2p_coop_gamesession_isolation() -> void:
	print("\n[Gate G6] Strict 2P Co-op GameSession / PlayerSlots Isolation (0 Cross-Slot Leakage)")
	var gs := GameSession.new(WORLD_SEED + 55, "tannery_2p_world", true)
	var sim := TannerySaddlerySim.new(WORLD_SEED + 55, 8640, 118)
	sim.attach_notice_feed(gs.notice_feed)
	gs.register_subsystem("tannery", sim)

	var s0 := gs.join_slot(86041, 9101, 0)
	var s1 := gs.join_slot(86042, 9101, 1)
	var ledger := ItemLedger.new(null, WORLD_SEED + 55, 118, 8640)
	ledger.join_player(s0, 86041, "Master Tanner Alice", "Harrow Ford", "hearthfolk", 4000)
	ledger.join_player(s1, 86042, "Polluter Bob", "Harrow Ford", "hearthfolk", 4000)
	var ctx := {"ledger": ledger}

	# Route command via real GameCommand.make + execute_command for Slot 0!
	var cmd0 := GameCommand.make(86041, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "boar_heavy_hide", "tanning_months": 12,
		"pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, s0, 1)
	var b0_r := sim.execute_command(cmd0, ctx)
	var b0_id := int(b0_r["batch_id"])
	var c0_r := sim.submit_command(s0, &"tannery_boil_cuir_bouilli", {
		"batch_id": b0_id, "cauldron_temp_dc": 950, "immersion_minutes": 18, "armour_form": "cuir_vambrace",
	}, ctx)
	var c0_id := int(c0_r["cuir_id"])
	var s0_before := sim.get_slot_state(s0)

	# Slot 1 commits rushed tanning crack, scorches Cuir-Bouilli at 185°C, and dumps upstream effluent!
	var b1_rush := sim.submit_command(s1, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "ox_butt", "tanning_months": 3, "pit_hurdles_covered": false, "use_oak_tanbark": true,
	}, ctx)
	var b1_ok := sim.submit_command(s1, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "boar_heavy_hide", "tanning_months": 12, "pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx)
	sim.submit_command(s1, &"tannery_boil_cuir_bouilli", {
		"batch_id": int(b1_ok["batch_id"]), "cauldron_temp_dc": 1850, "immersion_minutes": 20, "armour_form": "cuir_brigandine",
	}, ctx)
	sim.submit_command(s1, &"tannery_discharge_vat_effluent", {
		"yard_index": 0, "river_siting": "upstream", "use_settling_lagoon": false, "effluent_barrels": 8,
	}, ctx)

	var s0_after := sim.get_slot_state(s0)
	var s1_after := sim.get_slot_state(s1)
	var acct := sim.verify_accounting_balance()

	_check(s0 == 0 and s1 == 1 and bool(b0_r["ok"]) and bool(c0_r["ok"]) and bool(b1_rush["under_tanned_crack"]) \
			and int(s1_after["under_tanned_cracks_count"]) == 1 and int(s1_after["scorched_cuir_count"]) == 1 \
			and int(s1_after["effluent_violations_count"]) == 1 and bool(s1_after["forced_downstream_relocation"]) \
			and int(s0_after["under_tanned_cracks_count"]) == 0 and int(s0_after["scorched_cuir_count"]) == 0 \
			and int(s0_after["effluent_violations_count"]) == 0 and (not bool(s0_after["forced_downstream_relocation"])) \
			and int(s0_after["coin_cp"]) == int(s0_before["coin_cp"]) \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G6.1: Strict 2P Co-op GameSession/PlayerSlots isolation — Slot 1 cracks/scorch/pollution have ZERO bleed into Slot 0 (0 cp drift)",
		"s0_viol=0 s0_coin=%d | s1_cracks=%d s1_scorch=%d s1_viol=%d drift=%d cp" % [
			int(s0_after["coin_cp"]), int(s1_after["under_tanned_cracks_count"]),
			int(s1_after["scorched_cuir_count"]), int(s1_after["effluent_violations_count"]), int(acct["drift_cp"])])

	# Negative Control: Cross-slot tampering strictly rejected!
	var nc_boil := sim.submit_command(s1, &"tannery_boil_cuir_bouilli", {
		"batch_id": b0_id, "cauldron_temp_dc": 1800, "immersion_minutes": 15, "armour_form": "cuir_vambrace",
	}, ctx)
	var nc_mark := sim.submit_command(s1, &"tannery_inspect_guild_mark", {
		"target_kind": "cuir_bouilli", "target_id": c0_id, "request_royal_patent": false, "guild_id": 0,
	}, ctx)
	_check(String(nc_boil.get("error", "")) == "batch_not_owned" and String(nc_mark.get("error", "")) == "cuir_not_owned",
		"G6.2 NegControl: Cross-slot wax-boiling & hallmark tampering strictly rejected (batch_not_owned / cuir_not_owned)",
		"boil_err=%s mark_err=%s" % [String(nc_boil["error"]), String(nc_mark["error"])])

	_digest_parts.append(["g6_2p_isolation", sim.state_hash().substr(0, 16), int(acct["municipal_treasury_cp"])])


# ===================================================================== Gate G7: Lossless $i64 Export/Import, Format-3 .rlmsav & Static Hygiene (3 Gates)

func _gate_g7_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G7] Lossless $i64 Export/Import, SaveGame Format-3 .rlmsav (ECON + LDGR) Tamper Rejection & Static Hygiene")
	var ch := _make_live_chronicle(131)
	var sim := TannerySaddlerySim.new(WORLD_SEED + 77, 10080, 119)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 77, 119, 10080)
	ledger.join_player(0, 86051, "Grand Cordwainer Dietrich", "Harrow Ford", "hearthfolk", 5500)
	ledger.join_player(1, 86052, "Apprentice Piers", "Harrow Ford", "hearthfolk", 3500)
	sim.join_slot(0, 86051, "Grand Cordwainer Dietrich", 5500, "hearthfolk")
	sim.join_slot(1, 86052, "Apprentice Piers", 3500, "hearthfolk")
	var ctx := {"ledger": ledger}

	sim.submit_command(0, &"tannery_inspect_guild_mark", {
		"target_kind": "patent", "target_id": 0, "request_royal_patent": true, "guild_id": 0,
	}, ctx)
	var b1 := int(sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "boar_heavy_hide", "tanning_months": 12, "pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx)["batch_id"])
	var c1_r := sim.submit_command(0, &"tannery_boil_cuir_bouilli", {
		"batch_id": b1, "cauldron_temp_dc": 950, "immersion_minutes": 18, "armour_form": "cuir_brigandine",
	}, ctx)
	var b2 := int(sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "calf_cordovan", "tanning_months": 12, "pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx)["batch_id"])
	var p1_r := sim.submit_command(0, &"tannery_craft_saddlery_or_boots", {
		"batch_id": b2, "craft_product": "cordovan_court_slippers", "gilded_emboss": true, "target_ref_id": 0,
	}, ctx)
	var cuir_lid := int(c1_r["ledger_item_id"])
	var slip_lid := int(p1_r["ledger_item_id"])

	# 1. export_state_dict() / import_state_dict() lossless $i64 JSON round-trip!
	var orig_hash := sim.state_hash()
	var json_str := RealmRng.canonical_json(sim.export_state_dict(), false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := TannerySaddlerySim.new()
	var imp_r := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()
	_check(bool(parsed["ok"]) and bool(imp_r["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash and sim_json.world_seed == WORLD_SEED + 77 \
			and sim_json.batches.has(b1) and sim_json.cuir_pieces.has(int(c1_r["cuir_id"])) \
			and sim_json.products.has(int(p1_r["product_id"])) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G7.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + bad-magic & bad-CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "tannery_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_tannery_gate_test.rlmsav")
	if tmp_path == "realmgdx_tannery_gate_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://tannery_gate_test.rlmsav")
	var fa := FileAccess.open(tmp_path, FileAccess.WRITE)
	fa.store_buffer(env_bytes)
	fa.close()
	var disk_bytes := FileAccess.get_file_as_bytes(tmp_path)
	DirAccess.remove_absolute(tmp_path)

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64_in_bin := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64_in_bin = true
			break

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 77, 119, 10080)
	var unp := TannerySaddlerySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: TannerySaddlerySim = unp.get("sim", null)
	var c_rt: ItemModel = restored_ledger.get_item(0, cuir_lid)
	var s_rt: ItemModel = restored_ledger.get_item(0, slip_lid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := TannerySaddlerySim.unpack_format3_envelope(bad_magic)
	var r_bc := TannerySaddlerySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and c_rt != null and c_rt.item_id == cuir_lid and c_rt.promoted \
		and s_rt != null and s_rt.item_id == slip_lid and s_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G7.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/crafting/tannery/**!
	var files := _list_gd_files("res://crafting/tannery")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\(")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict|save_" + "state|load_" + "state)\\s*\\(")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var ln := lines[li]
			var code_part := ln.split("#")[0].strip_edges()
			if code_part == "":
				continue
			if rx_rng.search(code_part) != null:
				hits.append("rng:%s:%d" % [fp.get_file(), li + 1])
			if rx_raw.search(code_part) != null:
				hits.append("raw_key:%s:%d" % [fp.get_file(), li + 1])
			if rx_ser.search(code_part) != null:
				hits.append("var_to_bytes:%s:%d" % [fp.get_file(), li + 1])
			if rx_sing.search(code_part) != null:
				hits.append("singleton:%s:%d" % [fp.get_file(), li + 1])
			if rx_tdf.search(code_part) != null:
				hits.append("reserved_save:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G7.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 save_state/to_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g7_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(cuir_lid),
		RealmRng.to_hex64(slip_lid),
	])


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


func _count_nonzero_in_lot(b: Dictionary) -> int:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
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


func _check_lot_overflow(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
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


@warning_ignore("integer_division")
func _check_floating(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
	var ground_y := int(b.get("ground_y", origin.y - 1))
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := origin.x
	var z0 := origin.z
	var y0 := origin.y - pad_depth
	var lx := lot.x
	var lz := lot.z
	var ly := lot.y + pad_depth
	var n := lx * ly * lz
	var visited := PackedByteArray()
	visited.resize(n)
	var queue := PackedInt32Array()
	queue.resize(n)
	var qh := 0
	var qt := 0

	var sx := sz.x
	var szz := sz.z
	var total_solid := 0
	var ground_seed := 0
	var gy_rel := ground_y - y0

	for ry in range(ly):
		var wy := y0 + ry
		var wy_base := wy * szz
		var ry_base := ry * lz
		for rz in range(lz):
			var wz := z0 + rz
			var row_w := sx * (wz + wy_base)
			var row_r := lx * (rz + ry_base)
			for rx in range(lx):
				if data[x0 + rx + row_w] != 0:
					total_solid += 1
					if ry <= gy_rel:
						var idx := rx + row_r
						visited[idx] = 1
						queue[qt] = idx
						qt += 1
						ground_seed += 1

	var stride_z := lx
	var stride_y := lx * lz
	while qh < qt:
		var cur := queue[qh]
		qh += 1
		var ry := cur / stride_y
		var rem := cur - ry * stride_y
		var rz := rem / stride_z
		var rx := rem - rz * stride_z
		var wy := y0 + ry
		var wz := z0 + rz
		var wx := x0 + rx

		if rx > 0:
			var ni := cur - 1
			if visited[ni] == 0 and data[(wx - 1) + sx * (wz + wy * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if rx + 1 < lx:
			var ni := cur + 1
			if visited[ni] == 0 and data[(wx + 1) + sx * (wz + wy * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if rz > 0:
			var ni := cur - stride_z
			if visited[ni] == 0 and data[wx + sx * ((wz - 1) + wy * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if rz + 1 < lz:
			var ni := cur + stride_z
			if visited[ni] == 0 and data[wx + sx * ((wz + 1) + wy * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if ry > 0:
			var ni := cur - stride_y
			if visited[ni] == 0 and data[wx + sx * (wz + (wy - 1) * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if ry + 1 < ly:
			var ni := cur + stride_y
			if visited[ni] == 0 and data[wx + sx * (wz + (wy + 1) * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1

	return {"floating": total_solid - qt, "total_solid": total_solid, "grounded": qt, "ground_seed": ground_seed}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var chunks: Array = vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var non_empty := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null and m.get_surface_count() > 0:
			non_empty += 1
	return {"ok": non_empty > 0, "chunks": chunks.size(), "non_empty": non_empty}
