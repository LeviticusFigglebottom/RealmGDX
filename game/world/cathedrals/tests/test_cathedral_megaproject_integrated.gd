extends SceneTree
## Integrated Headless Gate Suite for Grand Cathedral Mason Lodges, Limestone Quarries,
## Flying-Buttress Vaulting, Treadwheel Cranes & Multi-Decade Civic Megaprojects
## (`game/world/cathedrals/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/cathedrals/tests/test_cathedral_megaproject_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 7474747474747474  # > 2^52, exercises lossless $i64 encoding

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


func _make_live_chronicle(seed_val: int = 127) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 2)
	return ch


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX GRAND CATHEDRAL MASON LODGES, QUARRIES & FLYING-BUTTRESS VAULTING GATE SUITE ===")

	CathedralMegaprojectSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_quarry_stages_and_zero_drift()
	_gate_g3_lateral_thrust_physics_and_winter_frost_guard()
	_gate_g4_cross_craft_rose_bell_and_consecration()
	_gate_g5_strict_2p_coop_rival_spire_race()
	_gate_g6_format3_save_roundtrip_i64_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== CATHEDRAL MEGAPROJECT GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Cathedral Masonry Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in CathedralMegaprojectSim.CATHEDRAL_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"cathedral_advance_masonry", {"cathedral_id": 1})
	var bad_type := CommandOps.check_args(&"cathedral_quarry_ashlar", {"cathedral_id": 1, "blocks_requested": "sixty"})
	_check(cmds_ok and CathedralMegaprojectSim.CATHEDRAL_COMMANDS.size() == 5 and bad_args != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Cathedral CommandOps registered & schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [CathedralMegaprojectSim.CATHEDRAL_COMMANDS.size(), bad_args, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true
	var arms_lodge := HeraldryGenerator.generate_arms(WORLD_SEED, 7401, "imperial", {
		"division": "chevron", "field_primary": "azure", "field_secondary": "or",
		"charge": "tower", "charge_tincture": "argent", "entity_name": "Lodge of the High Choir",
	})
	var arms_bishop := HeraldryGenerator.generate_arms(WORLD_SEED, 7402, "imperial", {
		"division": "cross", "field_primary": "gules", "field_secondary": "argent",
		"charge": "crown", "charge_tincture": "or", "entity_name": "Archbishopric of Highminster",
	})
	var arms_quarry := HeraldryGenerator.generate_arms(WORLD_SEED, 7403, "hearthfolk", {
		"division": "quarterly", "field_primary": "sable", "field_secondary": "or",
		"charge": "tower", "charge_tincture": "gules", "entity_name": "Quarrymen of Whitecrag",
	})

	for i in CathedralWorksVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = CathedralWorksVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := CathedralWorksVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 7401 + i * 37,
				"facing": fac,
				"arms": arms_lodge,
				"arms_bishop": arms_bishop,
				"arms_quarry": arms_quarry,
			})
			var pad := _make_padded_volume(plan["lot_size"], CathedralWorksVoxelBuilder.GROUND_PAD_DEPTH)
			var res := CathedralWorksVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if not bool(pa["ok"]):
				all_pal_audit_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		var p_a := CathedralWorksVoxelBuilder.plan_for({
			"diorama_id": did, "seed": 7401 + i * 37,
			"arms": arms_lodge, "arms_bishop": arms_bishop, "arms_quarry": arms_quarry,
		})
		var pad_a := _make_padded_volume(p_a["lot_size"], CathedralWorksVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := CathedralWorksVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], CathedralWorksVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := CathedralWorksVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-32s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	var audit_pal := CathedralWorksVoxelBuilder.audit_palette(CathedralWorksVoxelBuilder.make_cathedral_palette())
	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok \
		and float(audit_pal["cloth_roughness"]) >= 0.85 and float(audit_pal["cloth_metallic"]) == 0.0,
		"G1.6: All 16 cathedral masonry builds verified — shared palette < 255 & matte cloth §3.4",
		"builds=%d max_pal=%d/255 rough=%.2f metal=%.1f cloth_ids=%d" % [
			total_builds, max_pal, float(audit_pal["cloth_roughness"]),
			float(audit_pal["cloth_metallic"]), int(audit_pal["cloth_ids"])])

	# Negative Controls: injected floater, lot overflow, and swaying hemp rope / cloth MUST be caught!
	var nc_p := CathedralWorksVoxelBuilder.plan_for({"diorama_id": &"treadwheel_crane_and_scaffolding", "seed": 7499, "arms": arms_lodge})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], CathedralWorksVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := CathedralWorksVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"cream_ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 10, nc_o.y + 112, nc_o.z + 10, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating limestone voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 14, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var rope_id := int(bad_pal.groups[&"rope"][0])
	(bad_entries[rope_id] as Array)[1] = 0.35
	var bad_audit := CathedralWorksVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"G1.9 NegControl: swaying hemp rope / cloth violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Bishoprics, Quarry Ashlar & Stage Prereqs

func _gate_g2_chronicle_quarry_stages_and_zero_drift() -> void:
	print("\n[Gate G2] Live Chronicle Bishopric Anchoring, CraftGuild Banker-Marks, Quarry Ashlar & 5-Stage Prereqs")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var guild := CraftGuildSim.new(WORLD_SEED)
	guild.anchor_guilds_to_chronicle(ch)
	guild.join_slot(0, 74100, "Master Guillaume of the High Choir", 4000, "imperial")
	var mgid := guild.get_guild_id_by_slug("masons")
	guild.submit_command(0, &"guild_enroll_apprentice", {"guild_id": mgid})

	var sim := CathedralMegaprojectSim.new(WORLD_SEED)
	sim.attach_subsystems(null, guild, null, nf, null, null)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Guillaume of the High Choir", "imperial", 4500, 74100)

	var cids := sim.list_cathedral_ids()
	var rot_ok := true
	var has_quarries := true
	for cid: int in cids:
		var c := sim.get_cathedral(cid)
		if not bool(HeraldryGenerator.validate_arms(c["arms"] as Dictionary)["rule_of_tincture_ok"]):
			rot_ok = false
		if sim.get_quarry(int(c["quarry_id"])).is_empty():
			has_quarries = false

	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and cids.size() >= 4 and rot_ok and has_quarries,
		"G2.1: Bound live Chronicle Great Bishoprics, Limestone Quarries & 100% RoT heraldry",
		"cathedrals=%d quarries=%d realms=%d rot=%s" % [
			int(sync_r["cathedral_count"]), int(sync_r["quarry_count"]), int(sync_r["realm_count"]), str(rot_ok)])

	var cid0 := cids[0]
	var ch_r := sim.submit_command(0, &"cathedral_charter_project", {"cathedral_id": cid0, "action": "charter_lodge"})
	var ind_r := sim.submit_command(0, &"cathedral_charter_project", {"cathedral_id": cid0, "action": "raise_indulgences"})
	var q_r := sim.submit_command(0, &"cathedral_quarry_ashlar", {"cathedral_id": cid0, "blocks_requested": 60})
	_check(bool(ch_r["ok"]) and bool(ch_r["guild_mason_linked"]) and String(ch_r["banker_mark_code"]).begins_with("MAQ-") \
		and bool(ind_r["ok"]) and int(ind_r["grant_cp"]) > 0 and bool(q_r["ok"]) \
		and int(q_r["unit_wage_cp"]) == CathedralMegaprojectSim.GUILD_ASHLAR_WAGE_CP_PER_BLOCK \
		and int(sim.get_cathedral(cid0)["ashlar_stock"]) == 60,
		"G2.2: Freemason Lodge Banker-Mark bound to live CraftGuildSim (masons) & 60 ashlar blocks quarried",
		"mark=%s unit_wage=%d cp stock=%d" % [
			String(ch_r["banker_mark_code"]), int(q_r["unit_wage_cp"]), int(sim.get_cathedral(cid0)["ashlar_stock"])])

	# Negative control: strict 5-stage prerequisite guard MUST reject stage skipping!
	var skip_nave := sim.submit_command(0, &"cathedral_advance_masonry", {
		"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses",
	})
	var skip_spire := sim.submit_command(0, &"cathedral_advance_masonry", {
		"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_CROSSING_SPIRE, "action": "lay_courses",
	})
	var skip_consec := sim.submit_command(0, &"cathedral_consecrate_wonder", {"cathedral_id": cid0})
	_check((not bool(skip_nave["ok"])) and String(skip_nave["error"]) == "stage_prereq_missing" \
		and (not bool(skip_spire["ok"])) and String(skip_spire["error"]) == "stage_prereq_missing" \
		and (not bool(skip_consec["ok"])) and String(skip_consec["error"]) == "stage_prereq_missing",
		"G2.3 NegControl: Strict 5-stage prerequisite guard rejects skipping to Nave, Spire & Consecration",
		"nave=%s spire=%s consec=%s" % [String(skip_nave["error"]), String(skip_spire["error"]), String(skip_consec["error"])])

	# Complete Foundations cleanly and audit exact 0 cp copper drift!
	var f_r := sim.submit_command(0, &"cathedral_advance_masonry", {
		"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_FOUNDATIONS, "action": "lay_courses",
	})
	var acct := sim.audit_copper_accounting()
	_check(bool(f_r["ok"]) and String(sim.get_cathedral(cid0)["stage"]) == CathedralMegaprojectSim.STAGE_FOUNDATIONS \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G2.4: Foundations completed & exact Patron/Fabric/Lodge wage accounting verified (0 cp drift)",
		"stage=%s wages=%d cp grants=%d cp drift=%d" % [
			String(sim.get_cathedral(cid0)["stage"]), int(acct["wages_paid_cp"]), int(acct["patron_grants_cp"]), int(acct["total_drift_cp"])])

	_digest_parts.append(["g2_quarry_stages", sim.state_hash(), String(ch_r["banker_mark_code"])])


# ===================================================================== Gate G3: Lateral-Thrust Vault Physics & Winter Frost Guard

func _gate_g3_lateral_thrust_physics_and_winter_frost_guard() -> void:
	print("\n[Gate G3] Structural Lateral-Thrust Vault Physics (Collapse vs Flying Buttresses) & Live WeatherClimateSim Frost Guard")
	var weather := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 315)
	var nf := NoticeFeed.new(true)
	var sim := CathedralMegaprojectSim.new(WORLD_SEED)
	sim.attach_subsystems(weather, null, null, nf, null, null)
	sim.register_slot(0, "Master Engineer Hugh", "imperial", 6000, 74200)
	sim.register_slot(1, "Hubristic Master Gervase", "hearthfolk", 6000, 74201)

	var cids := sim.list_cathedral_ids()
	var cid0 := cids[0]
	var cid1 := cids[1]

	# Spring construction up through CHOIR_APSE for both projects
	weather.set_weather_override("clear", "Spring", 13, 60, 210, 150, 0)
	for pair: Array in [[0, cid0], [1, cid1]]:
		var sl := int(pair[0])
		var cid := int(pair[1])
		sim.submit_command(sl, &"cathedral_charter_project", {"cathedral_id": cid, "action": "charter_lodge"})
		for _k in 4:
			sim.submit_command(sl, &"cathedral_charter_project", {"cathedral_id": cid, "action": "raise_indulgences"})
		sim.submit_command(sl, &"cathedral_charter_project", {"cathedral_id": cid, "action": "endow_fabric", "amount_cp": 3500})
		sim.submit_command(sl, &"cathedral_quarry_ashlar", {"cathedral_id": cid, "blocks_requested": 330})
		sim.submit_command(sl, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_FOUNDATIONS, "action": "lay_courses"})
		sim.submit_command(sl, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_CHOIR_APSE, "action": "lay_courses"})
		sim.submit_command(sl, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_CHOIR_APSE, "action": "strike_centering"})

	# Now drop live WeatherClimateSim into freezing Winter (-6.5°C snow)!
	weather.set_weather_override("snow", "Winter", 6, 140, 20, -65, 5800)

	# G3.1: Slot 1 builds UNCAPPED wet lime mortar in sub-zero winter -> mortar_frost_spalling (-2200 bp)!
	var stab1_pre := int(sim.get_cathedral(cid1)["wall_stability_bp"])
	var spall_r := sim.submit_command(1, &"cathedral_advance_masonry", {
		"cathedral_id": cid1, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses",
	})
	var stab1_post := int(sim.get_cathedral(cid1)["wall_stability_bp"])
	_check((not bool(spall_r["ok"])) and String(spall_r["error"]) == "mortar_frost_spalling" \
		and (stab1_pre - stab1_post) == CathedralMegaprojectSim.FROST_SPALL_STABILITY_LOSS_BP \
		and int(sim.get_cathedral(cid1)["frost_spall_count"]) == 1 and not nf.get_toasts(1).is_empty(),
		"G3.1: Live WeatherClimateSim (-6.5C) uncapped winter mortar triggers mortar_frost_spalling (-2200 bp)",
		"stab=%d->%d bp toasts=%d" % [stab1_pre, stab1_post, nf.get_toasts(1).size()])

	# G3.2: Slot 0 caps masonry with Winter Straw-Thatch Frost Covers -> pauses cleanly with ZERO damage!
	var stab0_pre := int(sim.get_cathedral(cid0)["wall_stability_bp"])
	var cap0_r := sim.submit_command(0, &"cathedral_advance_masonry", {
		"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "cap_winter_straw",
	})
	var pause0_r := sim.submit_command(0, &"cathedral_advance_masonry", {
		"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses",
	})
	var stab0_post := int(sim.get_cathedral(cid0)["wall_stability_bp"])
	_check(bool(cap0_r["ok"]) and bool(pause0_r["ok"]) and bool(pause0_r["paused_for_frost"]) \
		and (not bool(pause0_r["frost_spalling"])) and stab0_post == stab0_pre \
		and int(sim.get_cathedral(cid0)["frost_spall_count"]) == 0,
		"G3.2: Winter straw-thatch frost cover pauses wet mortar cleanly in -6.5C freeze (0 spalling damage)",
		"stab=%d->%d bp paused=%s" % [stab0_pre, stab0_post, str(pause0_r["paused_for_frost"])])

	# Spring thaw resumes masonry!
	weather.set_weather_override("clear", "Spring", 14, 55, 220, 165, 0)
	sim.submit_command(0, &"cathedral_advance_masonry", {
		"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "uncap_winter_straw",
	})

	# G3.3: Slot 1 raises High Gothic Nave (> 28m, 38m) WITHOUT exterior Flying Buttresses -> vault_centering_collapse!
	sim.submit_command(1, &"cathedral_advance_masonry", {
		"cathedral_id": cid1, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses",
	})
	var coll_r := sim.submit_command(1, &"cathedral_advance_masonry", {
		"cathedral_id": cid1, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "strike_centering",
	})
	_check((not bool(coll_r["ok"])) and String(coll_r["error"]) == "vault_centering_collapse" \
		and bool(coll_r["collapsed"]) and int(coll_r["progress_loss_bp"]) == CathedralMegaprojectSim.COLLAPSE_PROGRESS_LOSS_BP \
		and int(coll_r["injured_masons"]) > 0 and int(coll_r["thrust_kn_bp"]) > int(coll_r["capacity_kn_bp"]),
		"G3.3: Unbuttressed 38m High Gothic vault triggers catastrophic vault_centering_collapse (-3500 bp, injuries)",
		"thrust=%d > cap=%d kN_bp margin=%d bp injured=%d" % [
			int(coll_r["thrust_kn_bp"]), int(coll_r["capacity_kn_bp"]), int(coll_r["safety_margin_bp"]), int(coll_r["injured_masons"])])

	# G3.4: Slot 0 constructs full exterior Flying Buttresses (8 pairs) + Carved Pinnacles (16) -> 52m Spire holds >= 140% safety margin!
	var but0_r := sim.submit_command(0, &"cathedral_advance_masonry", {
		"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES,
		"action": "build_buttresses", "buttress_pairs": 8, "pinnacle_count": 16,
	})
	sim.submit_command(0, &"cathedral_advance_masonry", {
		"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses",
	})
	var str_nave0 := sim.submit_command(0, &"cathedral_advance_masonry", {
		"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "strike_centering",
	})
	sim.submit_command(0, &"cathedral_advance_masonry", {
		"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_CROSSING_SPIRE, "action": "lay_courses",
		"target_height_cm": 5200,
	})
	var str_spire0 := sim.submit_command(0, &"cathedral_advance_masonry", {
		"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_CROSSING_SPIRE, "action": "strike_centering",
	})
	_check(bool(but0_r["ok"]) and bool(str_nave0["ok"]) and bool(str_spire0["ok"]) \
		and (not bool(str_spire0["collapsed"])) and int(str_spire0["height_cm"]) == 5200 \
		and int(str_spire0["safety_margin_bp"]) >= CathedralMegaprojectSim.SAFE_SPIRE_MARGIN_BP \
		and int(sim.get_cathedral(cid0)["collapse_count"]) == 0,
		"G3.4: Counter-buttressed 52m High Gothic Spire stands rock-solid at >= 140% safety margin (0 collapses)",
		"h=%dcm thrust=%d cap=%d kN_bp margin=%d bp" % [
			int(str_spire0["height_cm"]), int(str_spire0["thrust_kn_bp"]), int(str_spire0["capacity_kn_bp"]), int(str_spire0["safety_margin_bp"])])

	_digest_parts.append(["g3_physics_frost", sim.state_hash(), int(str_spire0["safety_margin_bp"]), int(coll_r["thrust_kn_bp"])])


# ===================================================================== Gate G4: Cross-Craft $i64 Rose Window & Bourdon Bell + Consecration

func _gate_g4_cross_craft_rose_bell_and_consecration() -> void:
	print("\n[Gate G4] Live Cross-Craft $i64 Stained-Glass Rose Panel + Bourdon Bell Installation & Grand Consecration")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var weather := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 40)
	weather.set_weather_override("clear", "Spring", 13, 55, 220, 160, 0)

	var ledger := ItemLedger.new(null, WORLD_SEED, 112, 1440 * 40)
	ledger.join_player(0, 74300, "Master Villard of Highminster", "Highminster", "imperial", 8000)

	# Live ForestryGlassworksSim blowing a REAL promoted $i64 Crown Stained-Glass Rose Panel!
	var forestry := ForestryGlassworksSim.new(WORLD_SEED, 1440 * 40, 112)
	forestry.attach_notice_feed(nf)
	forestry.attach_item_ledger(ledger)
	forestry.attach_weather_sim(weather)
	forestry.bind_chronicle(ch)
	forestry.join_slot(0, 74300, "Master Villard of Highminster", 4000, "imperial")
	var fcomp_id := forestry.compartment_order[0]
	forestry.submit_command(0, &"forestry_charter_compartment", {"compartment_id": fcomp_id})
	var glass_r := forestry.blow_stained_glass(0, fcomp_id, "ruby", 6, 3, 3, ledger, true)
	var rose_iid := int(glass_r.get("ledger_item_id", 0))

	# Live MonasticAbbeySim for regional pilgrimage doubling upon Bishopric Grand Consecration!
	var abbey := MonasticAbbeySim.new(WORLD_SEED)
	abbey.attach_subsystems(nf, ledger)
	abbey.sync_from_chronicle(ch)

	var sim := CathedralMegaprojectSim.new(WORLD_SEED)
	sim.attach_subsystems(weather, null, abbey, nf, ledger, forestry)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Villard of Highminster", "imperial", 6000, 74300)
	var cid0 := sim.list_cathedral_ids()[0]

	# Build cathedral cleanly to CROSSING_SPIRE (52m) with full Flying Buttresses + Pinnacles
	sim.submit_command(0, &"cathedral_charter_project", {"cathedral_id": cid0, "action": "charter_lodge"})
	for _k in 5:
		sim.submit_command(0, &"cathedral_charter_project", {"cathedral_id": cid0, "action": "raise_indulgences"})
	sim.submit_command(0, &"cathedral_charter_project", {"cathedral_id": cid0, "action": "endow_fabric", "amount_cp": 3500})
	sim.submit_command(0, &"cathedral_quarry_ashlar", {"cathedral_id": cid0, "blocks_requested": 330})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_FOUNDATIONS, "action": "lay_courses"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_CHOIR_APSE, "action": "lay_courses"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_CHOIR_APSE, "action": "strike_centering"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "build_buttresses", "buttress_pairs": 8, "pinnacle_count": 16})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "strike_centering"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_CROSSING_SPIRE, "action": "lay_courses", "target_height_cm": 5200})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_CROSSING_SPIRE, "action": "strike_centering"})

	# G4.1: Glaze West Facade with real live ForestryGlassworksSim promoted $i64 Crown Stained-Glass Rose Panel!
	var inst_rose := sim.submit_command(0, &"cathedral_install_craftwork", {
		"cathedral_id": cid0, "install_kind": "rose_window", "item_id": rose_iid,
	})
	_check(bool(glass_r["ok"]) and rose_iid > RealmRng.MAX_JSON_SAFE_INT and bool(inst_rose["ok"]) \
		and int(inst_rose["prestige_added_bp"]) == CathedralMegaprojectSim.ROSE_WINDOW_PRESTIGE_BP \
		and bool(sim.get_cathedral(cid0)["rose_window_installed"]),
		"G4.1: Installed live ForestryGlassworksSim promoted $i64 Stained-Glass Rose Panel (+1500 bp)",
		"rose=0x%s label=%s" % [RealmRng.to_hex64(rose_iid), String(inst_rose["item_name"])])

	# G4.2: Hoist HorologyBellSim-compatible promoted $i64 Cathedral Bourdon Bell -> +3000 bp combined craftwork prestige!
	var bell_m := sim.mint_compatible_bourdon_bell(0, "Great Bourdon 'Emmanuel' (4200 kg, F#2)", "Highminster Foundry", 4200.0, "F#2", ledger)
	var bell_iid := int(bell_m.get("item_id", 0))
	var inst_bell := sim.submit_command(0, &"cathedral_install_craftwork", {
		"cathedral_id": cid0, "install_kind": "bourdon_bell", "item_id": bell_iid,
	})
	_check(bool(bell_m["ok"]) and bell_iid > RealmRng.MAX_JSON_SAFE_INT and bool(inst_bell["ok"]) \
		and bool(inst_bell["both_installed"]) \
		and int(inst_bell["craftwork_prestige_bp"]) == CathedralMegaprojectSim.COMBINED_CRAFT_PRESTIGE_BP,
		"G4.2: Hoisted HorologyBellSim-compatible promoted $i64 Bourdon Bell -> +3000 bp combined Wonder Prestige",
		"bell=0x%s craft_prestige=+%d bp" % [RealmRng.to_hex64(bell_iid), int(inst_bell["craftwork_prestige_bp"])])

	# G4.3 NegControl: Trying to install a Rose Panel as a Bourdon Bell (kind mismatch) or non-i64 ID is rejected!
	var bad_id := sim.submit_command(0, &"cathedral_install_craftwork", {
		"cathedral_id": cid0, "install_kind": "bourdon_bell", "item_id": 12345,
	})
	var bad_dup := sim.submit_command(0, &"cathedral_install_craftwork", {
		"cathedral_id": cid0, "install_kind": "bourdon_bell", "item_id": rose_iid,
	})
	_check((not bool(bad_id["ok"])) and (not bool(bad_dup["ok"])),
		"G4.3 NegControl: Non-$i64 ID & mismatched craftwork item rejected cleanly",
		"bad_id=%s bad_kind=%s" % [String(bad_id["error"]), String(bad_dup["error"])])

	# G4.4: Grand Bishopric Consecration Te Deum -> CONSECRATED_WONDER + $i64 Master Mason Charter + 2x Abbey Pilgrims + NoticeFeed!
	var consec_r := sim.submit_command(0, &"cathedral_consecrate_wonder", {"cathedral_id": cid0})
	var charter_iid := int(consec_r.get("charter_item_id", 0))
	var charter_item := ledger.get_item(0, charter_iid)
	_check(bool(consec_r["ok"]) and String(consec_r["stage"]) == CathedralMegaprojectSim.STAGE_CONSECRATED_WONDER \
		and charter_iid > RealmRng.MAX_JSON_SAFE_INT and charter_item != null and charter_item.promoted \
		and bool(consec_r["abbey_linked"]) and int(consec_r["pilgrims_after"]) == int(consec_r["pilgrims_before"]) * 2 \
		and not nf.get_toasts(0).is_empty(),
		"G4.4: Grand Consecration Te Deum -> CONSECRATED_WONDER, $i64 Lodge Charter, 2x Abbey Pilgrims & NoticeFeed",
		"charter=0x%s pilgrims=%d->%d prestige=%d bp" % [
			RealmRng.to_hex64(charter_iid), int(consec_r["pilgrims_before"]), int(consec_r["pilgrims_after"]), int(consec_r["wonder_prestige_bp"])])

	_digest_parts.append(["g4_consecration", sim.state_hash(), RealmRng.to_hex64(rose_iid), RealmRng.to_hex64(bell_iid), RealmRng.to_hex64(charter_iid)])


# ===================================================================== Gate G5: Strict 2P Co-op Rival Bishopric Spire Race

func _gate_g5_strict_2p_coop_rival_spire_race() -> void:
	print("\n[Gate G5] Strict 2P Co-op Rival Bishopric Spire Race (Slot 0 52m Wonder vs Slot 1 Collapsed Vault, 0 Bleed)")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var weather := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 40)
	weather.set_weather_override("clear", "Spring", 13, 55, 220, 160, 0)
	var ledger := ItemLedger.new(null, WORLD_SEED, 112, 1440 * 40)
	ledger.join_player(0, 74500, "Master Mason of the High Choir", "Highminster", "imperial", 8000)
	ledger.join_player(1, 74501, "Hubristic Rival Bishop", "Aurelia", "hearthfolk", 8000)
	var forestry := ForestryGlassworksSim.new(WORLD_SEED, 1440 * 40, 112)
	forestry.attach_item_ledger(ledger)
	forestry.attach_weather_sim(weather)
	forestry.bind_chronicle(ch)
	forestry.join_slot(0, 74500, "Master Mason of the High Choir", 4000, "imperial")
	var fcid := forestry.compartment_order[0]
	forestry.submit_command(0, &"forestry_charter_compartment", {"compartment_id": fcid})
	var glass0 := forestry.blow_stained_glass(0, fcid, "cobalt", 6, 3, 3, ledger, true)
	var abbey := MonasticAbbeySim.new(WORLD_SEED)
	abbey.sync_from_chronicle(ch)

	var sim := CathedralMegaprojectSim.new(WORLD_SEED)
	sim.attach_subsystems(weather, null, abbey, nf, ledger, forestry)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Mason of the High Choir", "imperial", 6000, 74500)
	sim.register_slot(1, "Hubristic Rival Bishop", "hearthfolk", 6000, 74501)

	var cids := sim.list_cathedral_ids()
	var cid0 := cids[0]
	var cid1 := cids[1]

	# Both slots charter rival Bishoprics and finish Choir Apse in Spring
	for pair: Array in [[0, cid0], [1, cid1]]:
		var sl := int(pair[0])
		var cid := int(pair[1])
		sim.submit_command(sl, &"cathedral_charter_project", {"cathedral_id": cid, "action": "charter_lodge"})
		for _k in 5:
			sim.submit_command(sl, &"cathedral_charter_project", {"cathedral_id": cid, "action": "raise_indulgences"})
		sim.submit_command(sl, &"cathedral_charter_project", {"cathedral_id": cid, "action": "endow_fabric", "amount_cp": 3500})
		sim.submit_command(sl, &"cathedral_quarry_ashlar", {"cathedral_id": cid, "blocks_requested": 330})
		sim.submit_command(sl, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_FOUNDATIONS, "action": "lay_courses"})
		sim.submit_command(sl, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_CHOIR_APSE, "action": "lay_courses"})
		sim.submit_command(sl, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_CHOIR_APSE, "action": "strike_centering"})

	# Deep Winter Freeze (-8°C): Slot 0 caps with straw; Slot 1 ignores frost and spalls mortar!
	weather.set_weather_override("blizzard", "Winter", 4, 240, 15, -80, 9200)
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "cap_winter_straw"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses"})
	var s1_frost := sim.submit_command(1, &"cathedral_advance_masonry", {"cathedral_id": cid1, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses"})

	# Spring Thaw: Slot 0 builds 8 Flying Buttress pairs + 16 Pinnacles -> 52m Spire + Rose + Bell + Consecration!
	weather.set_weather_override("clear", "Spring", 13, 50, 215, 160, 0)
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "uncap_winter_straw"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "build_buttresses", "buttress_pairs": 8, "pinnacle_count": 16})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "strike_centering"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_CROSSING_SPIRE, "action": "lay_courses", "target_height_cm": 5200})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_CROSSING_SPIRE, "action": "strike_centering"})
	var bell0 := sim.mint_compatible_bourdon_bell(0, "Great Bourdon 'Aurelius' (4400 kg, E2)", "Highminster Foundry", 4400.0, "E2", ledger)
	sim.submit_command(0, &"cathedral_install_craftwork", {"cathedral_id": cid0, "install_kind": "rose_window", "item_id": int(glass0["ledger_item_id"])})
	sim.submit_command(0, &"cathedral_install_craftwork", {"cathedral_id": cid0, "install_kind": "bourdon_bell", "item_id": int(bell0["item_id"])})
	var s0_consec := sim.submit_command(0, &"cathedral_consecrate_wonder", {"cathedral_id": cid0})

	# Slot 1 skips flying buttresses and strikes centering -> catastrophic vault_centering_collapse!
	sim.submit_command(1, &"cathedral_advance_masonry", {"cathedral_id": cid1, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses"})
	var s1_coll := sim.submit_command(1, &"cathedral_advance_masonry", {"cathedral_id": cid1, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "strike_centering"})

	var c0 := sim.get_cathedral(cid0)
	var c1 := sim.get_cathedral(cid1)
	var st0 := sim.get_slot_state(0)
	var st1 := sim.get_slot_state(1)
	var lb := sim.get_spire_race_leaderboard()

	_check(bool(s0_consec["ok"]) and bool(c0["consecrated"]) and int(c0["height_cm"]) == 5200 \
		and int(c0["collapse_count"]) == 0 and int(c0["frost_spall_count"]) == 0 \
		and int(st0["vault_collapses"]) == 0 and int(st0["frost_spalls_suffered"]) == 0 \
		and int(lb[0]["cathedral_id"]) == cid0,
		"G5.1: Slot 0 consecrates #1 52m Cathedral Wonder with 0 collapses & 0 frost spalls",
		"rank1=%s h=%dcm prestige=%d bp margin=%d bp" % [
			String(lb[0]["cathedral_name"]), int(c0["height_cm"]), int(c0["wonder_prestige_bp"]), int(c0["safety_margin_bp"])])

	_check(String(s1_frost["error"]) == "mortar_frost_spalling" and String(s1_coll["error"]) == "vault_centering_collapse" \
		and int(c1["collapse_count"]) == 1 and int(c1["frost_spall_count"]) == 1 \
		and int(st1["casualties_total"]) > 0 and int(st0["casualties_total"]) == 0 \
		and int(c0["wall_stability_bp"]) == CathedralMegaprojectSim.BPS_SCALE,
		"G5.2: Slot 1 suffers frost spalling & vault collapse with ZERO bleed into Slot 0",
		"s0_stab=%d s0_cas=%d | s1_stab=%d s1_cas=%d" % [
			int(c0["wall_stability_bp"]), int(st0["casualties_total"]), int(c1["wall_stability_bp"]), int(st1["casualties_total"])])

	# G5.3: Cross-slot isolation guard + global copper 0-drift audit!
	var meddle := sim.submit_command(1, &"cathedral_quarry_ashlar", {"cathedral_id": cid0, "blocks_requested": 10})
	var acct := sim.audit_copper_accounting()
	_check((not bool(meddle["ok"])) and String(meddle["error"]) == "not_cathedral_master_mason" \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G5.3: Cross-slot sabotage rejected & global 2P copper accounting strictly 0 cp drift",
		"meddle_err=%s drift=%d cp wages=%d cp grants=%d cp" % [
			String(meddle["error"]), int(acct["total_drift_cp"]), int(acct["wages_paid_cp"]), int(acct["patron_grants_cp"])])

	_digest_parts.append(["g5_2p_race", sim.state_hash(), int(c0["wonder_prestige_bp"]), int(c1["wall_stability_bp"])])


# ===================================================================== Gate G6: Lossless $i64, Format-3 .rlmsav & Static Hygiene

func _gate_g6_format3_save_roundtrip_i64_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 State Persistence, SaveGame Format-3 .rlmsav Round-Trip & Static Hygiene Scan")
	var ch := _make_live_chronicle(127)
	var weather := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 40)
	weather.set_weather_override("clear", "Spring", 13, 55, 220, 160, 0)
	var ledger := ItemLedger.new(null, WORLD_SEED, 112, 1440 * 40)
	ledger.join_player(0, 74600, "Master Mason Etienne", "Highminster", "imperial", 7000)

	var sim := CathedralMegaprojectSim.new(WORLD_SEED)
	sim.attach_subsystems(weather, null, null, null, ledger, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Mason Etienne", "imperial", 6000, 74600)
	sim.register_slot(1, "Rival Bishop", "hearthfolk", 5000, 74601)

	var cid := sim.list_cathedral_ids()[0]
	sim.submit_command(0, &"cathedral_charter_project", {"cathedral_id": cid, "action": "charter_lodge"})
	for _k in 5:
		sim.submit_command(0, &"cathedral_charter_project", {"cathedral_id": cid, "action": "raise_indulgences"})
	sim.submit_command(0, &"cathedral_charter_project", {"cathedral_id": cid, "action": "endow_fabric", "amount_cp": 3500})
	sim.submit_command(0, &"cathedral_quarry_ashlar", {"cathedral_id": cid, "blocks_requested": 330})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_FOUNDATIONS, "action": "lay_courses"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_CHOIR_APSE, "action": "lay_courses"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_CHOIR_APSE, "action": "strike_centering"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "build_buttresses", "buttress_pairs": 8, "pinnacle_count": 16})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "strike_centering"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_CROSSING_SPIRE, "action": "lay_courses", "target_height_cm": 5200})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_CROSSING_SPIRE, "action": "strike_centering"})
	var consec := sim.submit_command(0, &"cathedral_consecrate_wonder", {"cathedral_id": cid})
	var charter_iid := int(consec["charter_item_id"])
	var qid := int(sim.get_cathedral(cid)["quarry_id"])
	var orig_hash := sim.state_hash()

	# G6.1: Lossless $i64 export_state_dict / import_state_dict + tampered checksum rejected!
	var snap := sim.export_state_dict(true)
	var enc_json := RealmRng.canonical_json(snap)
	var parsed_r := RealmRng.parse_json_safe(enc_json)
	var dec_snap: Variant = parsed_r.get("value", {})
	var sim2 := CathedralMegaprojectSim.new(1)
	var imp_r := sim2.import_state_dict(dec_snap, true)

	var bad_snap := snap.duplicate(true)
	bad_snap["total_wages_paid_cp"] = int(bad_snap["total_wages_paid_cp"]) + 999
	var bad_imp := CathedralMegaprojectSim.new(1).import_state_dict(bad_snap, true)

	_check(bool(imp_r["ok"]) and sim2.state_hash() == orig_hash \
		and cid > RealmRng.MAX_JSON_SAFE_INT and qid > RealmRng.MAX_JSON_SAFE_INT and charter_iid > RealmRng.MAX_JSON_SAFE_INT \
		and sim2.cathedrals.has(cid) and int(sim2.get_cathedral(cid)["charter_item_id"]) == charter_iid \
		and (not bool(bad_imp["ok"])) and String(bad_imp["error"]) == "checksum_mismatch",
		"G6.1: Lossless $i64 export_state_dict/import_state_dict bit-identical & tampered checksum rejected",
		"hash=%s cid=0x%s bad_err=%s" % [orig_hash.substr(0, 16), RealmRng.to_hex64(cid), String(bad_imp["error"])])

	# G6.2: SaveGame Format-3 .rlmsav binary envelope round-trip + corrupt magic & corrupt CRC rejected!
	var pack_r := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = pack_r["bytes"]
	var i64_needle := "\"$i64\":".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, env_bytes.size() - i64_needle.size()):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var unp_r := CathedralMegaprojectSim.unpack_format3_envelope(env_bytes)
	var restored: CathedralMegaprojectSim = unp_r.get("sim", null)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := CathedralMegaprojectSim.unpack_format3_envelope(bad_magic)

	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := CathedralMegaprojectSim.unpack_format3_envelope(bad_crc)

	_check(bool(pack_r["ok"]) and bool(unp_r["ok"]) and restored != null \
		and restored.state_hash() == orig_hash and found_i64 \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.2: SaveGame Format-3 .rlmsav binary round-trip lossless ($i64 verified) & corrupt magic/CRC rejected",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G6.3: Static Hygiene Scan across ALL scripts under game/world/cathedrals/**
	var files := _list_gd_files("res://world/cathedrals")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|Engine\\.get_singleton\\(&?\"" + "Player")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var code_part := lines[li].split("#")[0].strip_edges()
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
				hits.append("to_from_dict:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G6.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(cid), RealmRng.to_hex64(charter_iid)])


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


func _check_floating(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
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
		var cur := q[head]
		head += 1
		var rem := cur
		var cy := rem / stride_y
		rem -= cy * stride_y
		var cz := rem / stride_z
		var cx := rem - cz * stride_z

		if cx > 0:
			var ni := cur - 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cx + 1 < lx:
			var ni := cur + 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cz > 0:
			var ni := cur - stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cz + 1 < lz:
			var ni := cur + stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cy > 0:
			var ni := cur - stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cy + 1 < ly:
			var ni := cur + stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	vol.bake_sky()
	var chunks := vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var surf_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null:
			surf_count += m.get_surface_count()
	return {"ok": surf_count > 0, "surfaces": surf_count}
