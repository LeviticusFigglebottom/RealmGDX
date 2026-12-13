extends SceneTree
## Integrated Headless Gate Suite for Chronicle-Anchored Ancient Ruins, Archaeological Excavation
## Strata & Lost-Age Artifact Restoration (`game/world/archaeology/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/archaeology/tests/test_archaeology_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 6262626262626262  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX ANCIENT RUINS, ARCHAEOLOGICAL STRATA & ARTIFACT RESTORATION GATE SUITE ===")

	ExcavationSim.ensure_commands_registered()

	_gate_a1_commands_and_16_voxel_dioramas()
	_gate_a2_chronicle_epoch_and_heraldry_dig_sites()
	_gate_a3_careful_brush_vs_hasty_pickaxe_and_voxd()
	_gate_a4_restoration_item_ledger_2p_isolation_and_guards()
	_gate_a5_format3_save_roundtrip_i64_voxd_and_tamper()
	_gate_a6_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== ARCHAEOLOGY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 88) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 4)
	return ch


# ===================================================================== Gate A1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_a1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate A1] Slot-Scoped CommandOps & 4 Archaeology Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in ExcavationSim.ARCHAEOLOGY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"arch_excavate_layer", {"site_id": 1})
	_check(cmds_ok and ExcavationSim.ARCHAEOLOGY_COMMANDS.size() == 5 and bad_args != "",
		"A1.1: All 5 slot-scoped Archaeology CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [ExcavationSim.ARCHAEOLOGY_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in ArchaeologyVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = ArchaeologyVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := ArchaeologyVoxelBuilder.plan_for({"assembly_id": aid, "seed": 4100 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], ArchaeologyVoxelBuilder.GROUND_PAD_DEPTH)
			var res := ArchaeologyVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if not bool(pa["ok"]) or int(pa["sway_violations"]) != 0 or int(pa["glow_violations"]) != 0 or int(pa["surface_violations"]) != 0:
				cloth_all_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["a1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := ArchaeologyVoxelBuilder.plan_for({"assembly_id": aid, "seed": 4100 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], ArchaeologyVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := ArchaeologyVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], ArchaeologyVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := ArchaeologyVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "A1 4-way %-26s" % aid,
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"A1.6: All 16 archaeology diorama builds verified — palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow, and swaying cloth violation MUST be caught!
	var nc_p := ArchaeologyVoxelBuilder.plan_for({"assembly_id": &"stratified_dig_trench", "seed": 4199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], ArchaeologyVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := ArchaeologyVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"ruin_stone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 65, nc_o.y + 58, nc_o.z + 55, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "A1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 10, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "A1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"arch_canvas_cream"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.6  # Inject forbidden cloth sway!
	var cloth_neg := ArchaeologyVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"A1.9 NegControl: injected swaying cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate A2: Live C++ Chronicle + EpochScrubber + HeraldryGenerator Dig Sites

func _gate_a2_chronicle_epoch_and_heraldry_dig_sites() -> void:
	print("\n[Gate A2] Live C++ Chronicle & EpochScrubber Multi-Era Dig Sites + Vanished-House Heraldry Seals")
	var scrubber := EpochScrubber.new(88)
	var ep_res := scrubber.capture_epoch_timeline(88, "old_empire", 30, 10, {"label": "arch_lineage", "world_size": "tiny", "threads": 1})
	var ch: Object = scrubber.last_chronicle()

	var sim := ExcavationSim.new(WORLD_SEED, 2880, 320)
	var gen := sim.generate_sites_from_chronicle(ch, {"max_sites": 3}, scrubber)
	var site_ids: Array = gen.get("site_ids", [])

	var all_3_eras_ok := not site_ids.is_empty()
	var rot_all_ok := true
	var shield_hashes: Array[String] = []
	var chron_ids_valid := true

	for sid_v in site_ids:
		var sid := int(sid_v)
		if sid <= RealmRng.MAX_JSON_SAFE_INT:
			chron_ids_valid = false
		var site := sim.get_site(sid)
		if int(site.get("chronicle_settlement_id", 0)) == 0 or not bool(site.get("chronicle_bound", false)):
			chron_ids_valid = false
		var strata: Dictionary = site.get("strata", {})
		var expected_eras := {1: "war_of_ashes", 2: "old_empire", 3: "first_dawn"}
		var prev_year := 999999
		for depth: int in [1, 2, 3]:
			if not strata.has(str(depth)):
				all_3_eras_ok = false
				continue
			var st_d: Dictionary = strata[str(depth)]
			if String(st_d.get("era_id", "")) != String(expected_eras[depth]):
				all_3_eras_ok = false
			var hy := int(st_d.get("historical_year", 0))
			if hy <= 0 or hy >= prev_year:
				all_3_eras_ok = false  # Deeper strata MUST be older historically!
			prev_year = hy
			var seal: Dictionary = st_d.get("dynasty_seal", {})
			var val := HeraldryGenerator.validate_arms(seal)
			if not bool(val["rule_of_tincture_ok"]) or String(seal.get("blazon", "")).strip_edges() == "":
				rot_all_ok = false
			if shield_hashes.size() < 3:
				var img := HeraldryGenerator.render_shield_image(seal, 64, 76)
				shield_hashes.append(HeraldryGenerator.image_sha256(img))

	_check(bool(ep_res["ok"]) and bool(gen["ok"]) and site_ids.size() == 3 \
			and all_3_eras_ok and chron_ids_valid and rot_all_ok and bool(sim.epoch_lineage["epoch_bound"]),
		"A2.1: 3 Chronicle/Epoch-anchored dig sites generated across all 3 eras (War of Ashes -> Old Empire -> First Dawn) with RoT Heraldry seals",
		"sites=%d epoch_bound=%s rot_ok=%s shield_shas=%d" % [site_ids.size(), str(sim.epoch_lineage["epoch_bound"]), str(rot_all_ok), shield_hashes.size()])

	# Verify vanished-house Heraldry banner builds cleanly on Scholars' Restoration Tent (0 floaters)!
	var first_site := sim.get_site(int(site_ids[0]))
	var dawn_seal: Dictionary = ((first_site["strata"] as Dictionary)["3"] as Dictionary)["dynasty_seal"]
	var tplan := ArchaeologyVoxelBuilder.plan_for({"assembly_id": &"scholars_restoration_tent", "seed": 4411, "dynasty_arms": dawn_seal})
	var tpad := _make_padded_volume(tplan["lot_size"], ArchaeologyVoxelBuilder.GROUND_PAD_DEPTH)
	var tres := ArchaeologyVoxelBuilder.build(tplan, tpad["vol"], tpad["origin"])
	var tflt := _check_floating(tres)
	_check(int(tflt["floating"]) == 0 and bool((tres["palette_audit"] as Dictionary)["ok"]),
		"A2.2: Scholars' Restoration Tent builds cleanly with live vanished-house HeraldryGenerator banner (0 floaters)",
		"blazon=\"%s\" hash=%s" % [String(dawn_seal["blazon"]), String(tres["hash"]).substr(0, 16)])

	_digest_parts.append(["a2_sites", site_ids.size(), shield_hashes, String(tres["hash"]).substr(0, 16)])


# ===================================================================== Gate A3: Careful Brush vs Hasty Pickaxe & VOXD Strata Carving

func _gate_a3_careful_brush_vs_hasty_pickaxe_and_voxd() -> void:
	print("\n[Gate A3] Careful Brush (90..100%% Integrity) vs Hasty Pickaxe (3x VOXD Speed -> Shattered NegControl)")
	var ch := _make_live_chronicle(88)
	var sim := ExcavationSim.new(WORLD_SEED + 7, 4320, 325)
	sim.join_slot(0, 71001, "Archivist_Lyra", 250, "imperial")
	sim.join_slot(1, 71002, "Digger_Krag", 250, "forgefolk")
	var gen := sim.generate_sites_from_chronicle(ch, {"max_sites": 2})
	var sid := int((gen["site_ids"] as Array)[0])

	# Negative Controls: cannot dig before surveying, cannot skip Stratum 1 to dig Stratum 2, cannot use bogus tool!
	var nc_unsurv := sim.submit_command(0, &"arch_excavate_layer", {"site_id": sid, "stratum": 1, "method": "brush"})
	var surv0 := sim.submit_command(0, &"arch_survey_site", {"site_id": sid})
	var surv1 := sim.submit_command(1, &"arch_survey_site", {"site_id": sid})
	var nc_skip := sim.submit_command(0, &"arch_excavate_layer", {"site_id": sid, "stratum": 2, "method": "brush"})
	var nc_tool := sim.submit_command(0, &"arch_excavate_layer", {"site_id": sid, "stratum": 1, "method": "dynamite"})

	_check(String(nc_unsurv.get("error", "")) == "site_not_surveyed" \
			and bool(surv0["ok"]) and bool(surv1["ok"]) \
			and String(nc_skip.get("error", "")) == "upper_stratum_not_cleared" \
			and String(nc_tool.get("error", "")) == "invalid_excavation_method",
		"A3.1 NegControls: unsurveyed dig, deep-stratum skip & invalid method cleanly rejected",
		"errs=[%s,%s,%s]" % [String(nc_unsurv["error"]), String(nc_skip["error"]), String(nc_tool["error"])])

	# Compare 1st pass speed & VOXD carving: Brush (+2500 bp, 3 VOXD cells) vs Pickaxe (+7500 bp = 3x, 9 VOXD cells = 3x)!
	var b1 := sim.submit_command(0, &"arch_excavate_layer", {"site_id": sid, "stratum": 1, "method": "brush"})
	var p1 := sim.submit_command(1, &"arch_excavate_layer", {"site_id": sid, "stratum": 1, "method": "pickaxe"})
	var speed_3x := int(p1["progress_delta_bp"]) == int(b1["progress_delta_bp"]) * 3
	var voxd_3x := int(p1["voxd_cells_carved"]) == int(b1["voxd_cells_carved"]) * 3
	_check(bool(b1["ok"]) and bool(p1["ok"]) and speed_3x and voxd_3x,
		"A3.2: Hasty Pickaxe clears strata 3x faster (+7500 vs +2500 bp) & carves 3x VOXD cells (9 vs 3)",
		"brush=%d bp/%d cells pickaxe=%d bp/%d cells" % [
			int(b1["progress_delta_bp"]), int(b1["voxd_cells_carved"]),
			int(p1["progress_delta_bp"]), int(p1["voxd_cells_carved"])])

	# Finish Stratum 1 on Slot 0 with Careful Brush (3 more passes) -> intact museum-grade 90..100% integrity!
	var b_final := {}
	for _k in 3:
		b_final = sim.submit_command(0, &"arch_excavate_layer", {"site_id": sid, "stratum": 1, "method": "brush"})
	var brush_find: Dictionary = b_final.get("find", {})
	var b_int := int(brush_find.get("integrity_bp", 0))

	# Finish Stratum 1 on Slot 1 with Hasty Pickaxe (1 more pass) -> violently fractured / shattered shards!
	var p_final := sim.submit_command(1, &"arch_excavate_layer", {"site_id": sid, "stratum": 1, "method": "pickaxe"})
	var pick_find: Dictionary = p_final.get("find", {})
	var p_int := int(pick_find.get("integrity_bp", 10000))

	# Negative Control: restoring Slot 1's shattered pickaxe find MUST be rejected!
	var ledger := ItemLedger.new(null, WORLD_SEED + 7, 325, sim.current_tick)
	ledger.join_player(0, 71001, "Archivist_Lyra", "Old Keep", "imperial", 250)
	ledger.join_player(1, 71002, "Digger_Krag", "Old Keep", "forgefolk", 250)
	var nc_shat := sim.submit_command(1, &"arch_restore_artifact", {"find_id": int(pick_find["find_id"])}, ledger)

	_check(bool(b_final["cleared"]) and b_int >= 9000 and b_int <= 10000 and String(brush_find["condition_grade"]) == "museum_grade" \
			and bool(p_final["cleared"]) and p_int < ExcavationSim.MIN_RESTORABLE_INTEGRITY_BP and String(pick_find["condition_grade"]) == "shattered" \
			and (not bool(nc_shat["ok"])) and String(nc_shat.get("error", "")) == "artifact_shattered_unrestorable" \
			and ledger.list_items(1).is_empty(),
		"A3.3: Careful Brush yields museum-grade 90..100%% find; Hasty Pickaxe shatters relic & restoration is rejected",
		"brush_int=%d bp (%s) pickaxe_int=%d bp (%s) err=%s" % [
			b_int, String(brush_find["condition_grade"]), p_int, String(pick_find["condition_grade"]), String(nc_shat.get("error", ""))])

	# Verify live VOXD carved strata apply cleanly to a real Stratified Dig Trench VoxelVolume with 0 floaters!
	var dplan := ArchaeologyVoxelBuilder.plan_for({"assembly_id": &"stratified_dig_trench", "seed": 4301})
	var dpad := _make_padded_volume(dplan["lot_size"], ArchaeologyVoxelBuilder.GROUND_PAD_DEPTH)
	var dres := ArchaeologyVoxelBuilder.build(dplan, dpad["vol"], dpad["origin"])
	var vapp := sim.apply_site_voxd_to_volume(sid, dres["volume"], dres["lot_origin"])
	var dflt := _check_floating(dres)
	_check(bool(vapp["ok"]) and int(vapp["cells_applied"]) >= 24 and int(dflt["floating"]) == 0,
		"A3.4: Live VOXD strata deltas carve cleanly onto Stratified Dig Trench VoxelVolume (0 floaters)",
		"cells_applied=%d floating=%d" % [int(vapp["cells_applied"]), int(dflt["floating"])])

	_digest_parts.append(["a3_brush_vs_pick", b_int, p_int, int(vapp["cells_applied"])])


# ===================================================================== Gate A4: Restoration into ItemLedger + 2-Player Choice & Isolation

func _gate_a4_restoration_item_ledger_2p_isolation_and_guards() -> void:
	print("\n[Gate A4] ItemLedger $i64 Artifact Restoration, 2-Player Museum vs Collector Isolation & Anti-Double Guards")
	var ch := _make_live_chronicle(88)
	var sim := ExcavationSim.new(WORLD_SEED + 19, 5760, 330)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)

	var ledger := ItemLedger.new(null, WORLD_SEED + 19, 330, 5760)
	ledger.join_player(0, 72001, "Magister_Elowen", "Harrow Ford", "imperial", 300)
	ledger.join_player(1, 72002, "Broker_Tarn", "Harrow Ford", "hearthfolk", 300)
	sim.join_slot(0, 72001, "Magister_Elowen", 300, "imperial")
	sim.join_slot(1, 72002, "Broker_Tarn", 300, "hearthfolk")

	var gen := sim.generate_sites_from_chronicle(ch, {"max_sites": 2})
	var sid := int((gen["site_ids"] as Array)[0])
	sim.submit_command(0, &"arch_survey_site", {"site_id": sid})
	sim.submit_command(1, &"arch_survey_site", {"site_id": sid})

	# Slot 0 excavates all 3 strata (1 -> 2 -> 3 First Dawn!) carefully with Brush!
	var s0_finds: Array[Dictionary] = []
	for depth: int in [1, 2, 3]:
		var last_r := {}
		for _p in 4:
			last_r = sim.submit_command(0, &"arch_excavate_layer", {"site_id": sid, "stratum": depth, "method": "brush"})
		s0_finds.append(last_r["find"] as Dictionary)

	# Slot 1 clears Stratum 1 & Stratum 2 (Old Empire) carefully with Brush!
	var s1_find2 := {}
	for depth: int in [1, 2]:
		var last_r := {}
		for _p in 4:
			last_r = sim.submit_command(1, &"arch_excavate_layer", {"site_id": sid, "stratum": depth, "method": "brush"})
		if depth == 2:
			s1_find2 = last_r["find"] as Dictionary

	var dawn_find := s0_finds[2]
	var dawn_fid := int(dawn_find["find_id"])
	var emp_fid := int(s1_find2["find_id"])

	# Negative Control: Cross-slot theft/restoration rejected!
	var nc_xslot := sim.submit_command(1, &"arch_restore_artifact", {"find_id": dawn_fid}, ledger)

	# Slot 0 restores intact First Dawn relic -> verify promoted `$i64` historical artifact in ItemLedger!
	var r0 := sim.submit_command(0, &"arch_restore_artifact", {"find_id": dawn_fid}, ledger)
	var art0: Dictionary = r0.get("artifact", {})
	var art0_id := int(r0.get("artifact_id", 0))
	var liid0 := int(r0.get("ledger_item_id", 0))
	var item0: ItemModel = ledger.get_item(0, liid0)

	# Negative Control: Double-restoration of same find_id MUST be rejected!
	var nc_dbl_rest := sim.submit_command(0, &"arch_restore_artifact", {"find_id": dawn_fid}, ledger)

	var item0_ok := item0 != null \
		and liid0 > RealmRng.MAX_JSON_SAFE_INT \
		and item0.promoted \
		and (String(art0["vanished_dynasty"]) in item0.display_name) \
		and (String(art0["era_name"]) in item0.display_name) \
		and item0.crafted_year == int(art0["historical_year"]) \
		and item0.history.size() >= 3

	_check(bool(r0["ok"]) and item0_ok and String(nc_xslot.get("error", "")) == "not_find_owner" \
			and String(nc_dbl_rest.get("error", "")) == "find_already_restored",
		"A4.1: Restoring First Dawn find mints named promoted $i64 artifact into ItemLedger; cross-slot & double-restore rejected",
		"ledger_i64=%s name=\"%s\" xslot=%s dbl=%s" % [
			RealmRng.to_hex64(liid0), item0.display_name if item0 != null else "?",
			String(nc_xslot.get("error", "")), String(nc_dbl_rest.get("error", ""))])

	# Slot 0 donates restored First Dawn artifact to Great Library / Museum!
	var s0_coin_before := int(sim.get_slot_state(0)["coin_cp"])
	var don0 := sim.submit_command(0, &"arch_donate_museum", {"artifact_id": art0_id}, ledger)
	# Negative Controls: Anti-double-turnin (cannot donate twice, cannot sell after donating, Slot 1 cannot touch it!)
	var nc_dbl_don := sim.submit_command(0, &"arch_donate_museum", {"artifact_id": art0_id}, ledger)
	var nc_sell_after_don := sim.submit_command(0, &"arch_sell_antiquities", {"artifact_id": art0_id}, ledger)
	var nc_xslot_don := sim.submit_command(1, &"arch_donate_museum", {"artifact_id": art0_id}, ledger)

	var s0_after_don := sim.get_slot_state(0)
	var toasts0 := nf.get_toasts(0)
	var board0 := nf.get_notice_board(0, int(art0["chronicle_settlement_id"]))
	_check(bool(don0["ok"]) and int(don0["gold_awarded_cp"]) == 0 \
			and int(s0_after_don["coin_cp"]) == s0_coin_before \
			and int(s0_after_don["scholarly_prestige"]) >= 120 \
			and (s0_after_don["codex_entries"] as Array).size() == 1 \
			and not toasts0.is_empty() and not board0.is_empty() \
			and String(nc_dbl_don.get("error", "")) == "artifact_already_disposed" \
			and String(nc_sell_after_don.get("error", "")) == "artifact_already_disposed" \
			and String(nc_xslot_don.get("error", "")) == "not_artifact_owner",
		"A4.2: Slot 0 Museum donation unlocks Codex lore, permanent prestige & NoticeFeed acclaim; anti-double-turnin enforced",
		"prestige=%d codex=%d toasts=%d board=%d gold=%d" % [
			int(s0_after_don["scholarly_prestige"]), (s0_after_don["codex_entries"] as Array).size(),
			toasts0.size(), board0.size(), int(don0["gold_awarded_cp"])])

	# Snapshot Slot 0 BEFORE Slot 1 restores and sells its Old Empire artifact to private collectors!
	var s0_hash_before_s1 := RealmRng.hash_variant(sim.get_slot_state(0))
	var s1_coin_before := int(sim.get_slot_state(1)["coin_cp"])
	var l1_coin_before := int(ledger.slot_state(1)["coin"])

	var r1 := sim.submit_command(1, &"arch_restore_artifact", {"find_id": emp_fid}, ledger)
	var art1_id := int(r1.get("artifact_id", 0))
	var sell1 := sim.submit_command(1, &"arch_sell_antiquities", {"artifact_id": art1_id}, ledger)
	# Negative Controls: Anti-double-sale & cannot donate after selling!
	var nc_dbl_sell := sim.submit_command(1, &"arch_sell_antiquities", {"artifact_id": art1_id}, ledger)
	var nc_don_after_sell := sim.submit_command(1, &"arch_donate_museum", {"artifact_id": art1_id}, ledger)

	var s1_after := sim.get_slot_state(1)
	var s0_hash_after_s1 := RealmRng.hash_variant(sim.get_slot_state(0))
	var gold_gain := int(sell1.get("gold_paid_cp", 0))
	var iso_ok := s0_hash_before_s1 == s0_hash_after_s1

	_check(bool(r1["ok"]) and bool(sell1["ok"]) and gold_gain >= 300 \
			and int(s1_after["coin_cp"]) == s1_coin_before + gold_gain \
			and int(ledger.slot_state(1)["coin"]) == l1_coin_before + gold_gain \
			and int(s1_after["scholarly_prestige"]) == 0 \
			and (s1_after["codex_entries"] as Array).is_empty() \
			and String(nc_dbl_sell.get("error", "")) == "artifact_already_disposed" \
			and String(nc_don_after_sell.get("error", "")) == "artifact_already_disposed" \
			and iso_ok,
		"A4.3: Slot 1 collector sale awards gold windfall (0 prestige, 0 Codex); Slot 0 100%% isolated & anti-double enforced",
		"s1_gold=+%d cp s1_prestige=%d s0_prestige=%d isolated=%s" % [
			gold_gain, int(s1_after["scholarly_prestige"]), int(sim.get_slot_state(0)["scholarly_prestige"]), str(iso_ok)])

	_digest_parts.append([
		"a4_2p_choice",
		RealmRng.to_hex64(art0_id),
		RealmRng.to_hex64(liid0),
		int(s0_after_don["scholarly_prestige"]),
		RealmRng.to_hex64(art1_id),
		gold_gain,
	])


# ===================================================================== Gate A5: Format-3 .rlmsav $i64 + VOXD Round-Trip & Tamper Rejection

func _gate_a5_format3_save_roundtrip_i64_voxd_and_tamper() -> void:
	print("\n[Gate A5] Lossless $i64 + VOXD Serialization (export_state_dict/import_state_dict) & Format-3 .rlmsav")
	var ch := _make_live_chronicle(88)
	var sim := ExcavationSim.new(WORLD_SEED + 31, 7200, 332)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)

	var ledger := ItemLedger.new(null, WORLD_SEED + 31, 332, 7200)
	ledger.join_player(0, 73001, "Curator_0", "Old Keep", "imperial", 400)
	ledger.join_player(1, 73002, "Dealer_1", "Old Keep", "hearthfolk", 400)
	sim.join_slot(0, 73001, "Curator_0", 400, "imperial")
	sim.join_slot(1, 73002, "Dealer_1", 400, "hearthfolk")

	var gen := sim.generate_sites_from_chronicle(ch, {"max_sites": 2})
	var sid := int((gen["site_ids"] as Array)[0])
	sim.submit_command(0, &"arch_survey_site", {"site_id": sid})
	sim.submit_command(1, &"arch_survey_site", {"site_id": sid})

	# Slot 0 clears Stratum 1 (donated to museum) & Stratum 2 (HELD in ItemLedger during save!)
	var f0_1 := {}
	var f0_2 := {}
	for _p in 4:
		f0_1 = sim.submit_command(0, &"arch_excavate_layer", {"site_id": sid, "stratum": 1, "method": "brush"})
	for _p in 4:
		f0_2 = sim.submit_command(0, &"arch_excavate_layer", {"site_id": sid, "stratum": 2, "method": "brush"})

	# Slot 1 clears Stratum 1 hastily with pickaxe (generating rich pickaxe VOXD deltas!)
	sim.submit_command(1, &"arch_excavate_layer", {"site_id": sid, "stratum": 1, "method": "pickaxe"})
	sim.submit_command(1, &"arch_excavate_layer", {"site_id": sid, "stratum": 1, "method": "pickaxe"})

	var r0_1 := sim.submit_command(0, &"arch_restore_artifact", {"find_id": int((f0_1["find"] as Dictionary)["find_id"])}, ledger)
	sim.submit_command(0, &"arch_donate_museum", {"artifact_id": int(r0_1["artifact_id"])}, ledger)
	var r0_2 := sim.submit_command(0, &"arch_restore_artifact", {"find_id": int((f0_2["find"] as Dictionary)["find_id"])}, ledger)
	var held_art_id := int(r0_2["artifact_id"])
	var held_ledger_id := int(r0_2["ledger_item_id"])

	# 1. Direct export_state_dict / import_state_dict round-trip + tamper rejection
	var snap := sim.export_state_dict(true)
	var sim_rt_dict := ExcavationSim.new(1, 0, 1)
	var imp_ok := sim_rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_year"] = 9999
	var imp_bad := ExcavationSim.new(1, 0, 1).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and sim_rt_dict.state_hash() == sim.state_hash() and sim_rt_dict.world_seed == WORLD_SEED + 31 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"A5.1: export_state_dict / import_state_dict lossless round-trip & checksum tamper rejection",
		"hash=%s tamper=%s" % [sim_rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip (KNOB + PSLT + VOXD + LDGR + RSCH + END_)!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://archaeology_format3_test.rlmsav"
	var fw := FileAccess.open(save_path, FileAccess.WRITE)
	fw.store_buffer(env_bytes)
	fw.close()
	var disk_bytes := FileAccess.get_file_as_bytes(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64_in_bin := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64_in_bin = true
			break

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 31, 332, 7200)
	var unp := ExcavationSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: ExcavationSim = unp.get("sim", null)
	var held_item_rt: ItemModel = restored_ledger.get_item(0, held_ledger_id)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := ExcavationSim.unpack_format3_envelope(bad_magic)
	var r_bc := ExcavationSim.unpack_format3_envelope(bad_crc)

	var voxd_orig_hash := RealmRng.hash_variant(sim.export_voxd_chunk_dict(false))
	var voxd_rt_hash := RealmRng.hash_variant(sim_rt.export_voxd_chunk_dict(false)) if sim_rt != null else ""

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and sim_rt.state_hash() == sim.state_hash() \
		and voxd_rt_hash == voxd_orig_hash \
		and int(unp.get("voxd_cells_total", 0)) >= 40 \
		and sim_rt.world_seed == WORLD_SEED + 31 \
		and sim_rt.dig_sites.has(sid) \
		and sim_rt.restored_artifacts.has(held_art_id) \
		and held_item_rt != null and held_item_rt.promoted and held_item_rt.item_id == held_ledger_id \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "A5.2: SaveGame Format-3 .rlmsav lossless $i64 + VOXD + LDGR round-trip + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s voxd_cells=%d hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), int(unp.get("voxd_cells_total", 0)),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append([
		"a5_format3",
		sim.state_hash(),
		voxd_orig_hash.substr(0, 16),
		env_bytes.size(),
		RealmRng.to_hex64(held_art_id),
		RealmRng.to_hex64(held_ledger_id),
	])


# ===================================================================== Gate A6: Static Hygiene Lint

func _gate_a6_static_hygiene_scan() -> void:
	print("\n[Gate A6] Static Hygiene Scan Across game/world/archaeology/**")
	var files := _list_gd_files("res://world/archaeology")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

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
				hits.append("to_from_dict:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"A6.1 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))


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
	var pad_depth := int(b.get("ground_pad_depth", 8))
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
	var pad_depth := int(b.get("ground_pad_depth", 8))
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
	var pad_depth := int(b.get("ground_pad_depth", 8))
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
	var surfs := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null:
			surfs += m.get_surface_count()
	return {"ok": surfs > 0, "surfaces": surfs, "chunks": chunks.size()}
