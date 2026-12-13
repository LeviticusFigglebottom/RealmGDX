extends SceneTree
## Integrated Headless 27-Gate Verification Suite for Water-Powered Rag-Paper Mills,
## Calfskin Vellum Makers, Oak-Gall Ink Alchemy, Gilded Bookbinding & Watermark Forgery Audits
## natively inside `game/crafting/papermills/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://crafting/papermills/tests/test_papermill_vellum_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8383838383838383  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX WATER RAG-PAPER MILLS, CALFSKIN VELLUM, OAK-GALL INK & WATERMARK AUDIT GATE SUITE ===")

	PapermillVellumSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_hydropower_press_cut_and_weather_guards()
	_gate_g3_vellum_stretching_and_oak_gall_ink_alchemy()
	_gate_g4_watermark_authentication_codices_and_forgery_bust()
	_gate_g5_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== PAPERMILLS, VELLUM & BOOKBINDING GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 137) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Papermill CommandOps & 4 Papermill/Bindery Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in PapermillVellumSim.PAPERMILL_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"papermill_stamp_rag_paper", {"mill_id": 1})
	_check(cmds_ok and PapermillVellumSim.PAPERMILL_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Papermill CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [PapermillVellumSim.PAPERMILL_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var arms_rot_ok := true

	for i in PapermillVellumVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = PapermillVellumVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := PapermillVellumVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8300 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], PapermillVellumVoxelBuilder.GROUND_PAD_DEPTH)
			var res := PapermillVellumVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			var arm_val := HeraldryGenerator.validate_arms(res.get("arms", {}))
			if not bool(arm_val.get("rule_of_tincture_ok", false)):
				arms_rot_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := PapermillVellumVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8300 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], PapermillVellumVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := PapermillVellumVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], PapermillVellumVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := PapermillVellumVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-35s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and arms_rot_ok,
		"G1.6: All 16 papermill/bindery builds verified — shared palette < 255, 100% RoT heraldry & matte non-swaying paper/cloth (§3.4)",
		"builds=%d max_pal=%d/255 matte_paper=%s rot_heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(arms_rot_ok)])

	# Negative Controls: injected floating voxel, lot overflow & swaying hanging rag-paper sheet MUST be caught!
	var nc_p := PapermillVellumVoxelBuilder.plan_for({"assembly_id": &"louvered_paper_drying_loft", "seed": 8399})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], PapermillVellumVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := PapermillVellumVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var paper_id: int = pal.groups[&"rag_paper_ivory"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 32, nc_o.y + 72, nc_o.z + 94, paper_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 14, nc_o.z + 36, paper_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	(bad_entries[paper_id] as Array)[1] = 0.42
	var cloth_neg := PapermillVellumVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying hanging rag_paper_ivory sheet caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle, Hydropower, -45% Press Cut & Weather Guards

func _gate_g2_chronicle_hydropower_press_cut_and_weather_guards() -> void:
	print("\n[Gate G2] Live Chronicle River Mills, HydropowerMillsSim Rag Stamping, -45% Press/University Cut, Muddy Flood & Loft Mildew Guards")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 5, 116, 2880)
	ledger.join_player(0, 88001, "Master Papermaker Chiara", "Fabriano", "imperial", 6000)
	ledger.join_player(1, 88002, "Negligent Stationer Gervase", "Fabriano", "hearthfolk", 5000)

	# Live HydropowerMillsSim overshot waterwheel facility!
	var hydro := HydropowerMillsSim.new(WORLD_SEED + 5, 2880, 116)
	hydro.bind_chronicle(ch)
	hydro.join_slot(0, 88001, "Master Papermaker Chiara", 4000, "imperial")
	var hydro_fac := hydro.construct_facility(0, 0, "gristmill", 2)
	var hydro_fid := int(hydro_fac["facility_id"])

	# Live Clear Weather vs Humid Storm Weather!
	var w_clear := WeatherClimateSim.new(8311, "temperate_meadow", 720, true)
	w_clear.set_weather_override("clear", "Spring", 12, 80, 180, 175, 0, 800, 0)
	var w_storm := WeatherClimateSim.new(8312, "temperate_meadow", 720, true)
	w_storm.set_weather_override("storm", "Autumn", 18, 220, 200, 120, 9400, 110, 0)

	# Live LibraryPressSim & UniversityScholasticSim!
	var lsim := LibraryPressSim.new(WORLD_SEED + 5, 2880, 116)
	lsim.sync_from_chronicle(ch)
	lsim.register_slot(0, "Master Papermaker Chiara", "Royal Stationer", "imperial", 8000, 88001)
	var usim := UniversityScholasticSim.new(WORLD_SEED + 5, 2880, 116)
	usim.sync_from_chronicle(ch)
	usim.register_slot(0, "Master Papermaker Chiara", "imperial", 4000, 88001)
	var uid0 := usim.list_university_ids()[0]
	var univ_cost_pre := int(usim.get_university(uid0)["textbook_copy_cost_cp"])

	var sim := PapermillVellumSim.new(WORLD_SEED + 5, 2880, 116)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_hydropower_sim(hydro)
	sim.attach_weather_sim(w_clear)
	sim.attach_library_sim(lsim)
	sim.attach_university_sim(usim)
	var b_res := sim.bind_chronicle(ch)

	var mids := sim.list_mill_ids()
	var mid0 := mids[0]
	var all_rot := not sim.chronicle_realms.is_empty()
	for rr: Dictionary in sim.chronicle_realms:
		if not bool(rr.get("rule_of_tincture_ok", false)):
			all_rot = false
	_check(bool(b_res["ok"]) and mids.size() >= 3 and int(b_res["clean_river_mill_count"]) >= 1 \
			and int(b_res["press_supply_town_count"]) >= 1 and all_rot,
		"G2.1: Live Chronicle bound across clean-water river mills & university/press towns with 100% RoT Crown Watermarks",
		"mills=%d clean_rivers=%d press_towns=%d realms=%d" % [mids.size(), int(b_res["clean_river_mill_count"]), int(b_res["press_supply_town_count"]), sim.chronicle_realms.size()])

	sim.join_slot(0, 88001, "Master Papermaker Chiara", 6000, "imperial")
	sim.join_slot(1, 88002, "Negligent Stationer Gervase", 5000, "hearthfolk")

	# Slot 0 stamps clean Watermarked Crown Rag-Paper via live HydropowerMillsSim (5x cheaper than vellum!)
	var rag_ok := sim.submit_command(0, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 10, "water_mode": "clear_stream", "ventilate_loft": true,
		"watermark_mode": "crown_licensed", "hydro_facility_id": hydro_fid,
	})
	var ream_iid := int(rag_ok["ledger_item_id"])
	var ream_obj: ItemModel = ledger.get_item(0, ream_iid)
	_check(bool(rag_ok["ok"]) and bool(rag_ok["hydro_bridge_verified"]) and int(rag_ok["units_available"]) == 10 \
			and int(rag_ok["unit_cost_cp"]) == 36 and PapermillVellumSim.VELLUM_PACK_COST_CP == int(rag_ok["unit_cost_cp"]) * 5 \
			and ream_obj != null and ream_obj.promoted and ream_iid > (1 << 53),
		"G2.2: Live HydropowerMillsSim waterwheel stamps Watermarked Crown Rag-Paper (5x cheaper than vellum) -> promoted $i64 Ream",
		"torque=%d bp cost=%d cp vs vellum=%d cp item=0x%s" % [
			int(rag_ok["wheel_torque_bp"]), int(rag_ok["unit_cost_cp"]), PapermillVellumSim.VELLUM_PACK_COST_CP, RealmRng.to_hex64(ream_iid).substr(0, 12)])

	# Supply Watermarked Rag-Paper + Archival Iron-Gall Ink to live LibraryPressSim & UniversityScholasticSim -> EXACT -45% cut!
	var ink0 := sim.submit_command(0, &"papermill_brew_ink", {"mill_id": mid0, "ink_kind": "archival_iron_gall", "batches": 6})
	var sup0 := sim.submit_command(0, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "supply_press_reams",
		"substrate_batch_id": int(rag_ok["batch_id"]), "ink_batch_id": int(ink0["ink_batch_id"]),
		"target_kind": "both", "target_id": uid0, "copies": 250, "genre": "chronicle_history",
	})
	var univ_cost_post := int(usim.get_university(uid0)["textbook_copy_cost_cp"])
	var lib_cut_ok := int(sup0["library_cost_after_cp"]) == (int(sup0["library_cost_before_cp"]) * 5500) / 10000
	var univ_cut_ok := univ_cost_post == (univ_cost_pre * 5500) / 10000
	_check(bool(sup0["ok"]) and bool(sup0["library_bridge_verified"]) and bool(sup0["university_bridge_verified"]) \
			and int(sup0["discount_bp"]) == 4500 and lib_cut_ok and univ_cut_ok,
		"G2.3: Watermarked Rag-Paper slashes live LibraryPressSim & UniversityScholasticSim print costs by exact -45%!",
		"lib %d->%d cp (-45%%) univ %d->%d cp (-45%%)" % [
			int(sup0["library_cost_before_cp"]), int(sup0["library_cost_after_cp"]), univ_cost_pre, univ_cost_post])

	# NegControl: Muddy floodwater intake triggers `muddy_water_stained` (-70% brown paper, blocked from press!)
	sim.attach_weather_sim(w_storm)
	var mud_res := sim.submit_command(1, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 8, "water_mode": "flood_intake", "ventilate_loft": true, "watermark_mode": "guild_standard",
	})
	var ink1 := sim.submit_command(1, &"papermill_brew_ink", {"mill_id": mid0, "ink_kind": "archival_iron_gall", "batches": 2})
	var mud_sup := sim.submit_command(1, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "supply_press_reams",
		"substrate_batch_id": int(mud_res["batch_id"]), "ink_batch_id": int(ink1["ink_batch_id"]),
		"target_kind": "library_press", "target_id": 0,
	})
	_check((not bool(mud_res["ok"])) and String(mud_res["error"]) == "muddy_water_stained" \
			and bool(mud_res["muddy_water_stained"]) and int(mud_res["water_clarity_bp"]) <= 3200 \
			and (not bool(mud_sup["ok"])) and String(mud_sup["error"]) == "muddy_water_stained_rejected",
		"G2.4 NegControl: Muddy floodwater triggers muddy_water_stained (brown paper rejected by Press & Chancery)",
		"clarity=%d bp bind_err=%s" % [int(mud_res["water_clarity_bp"]), String(mud_sup["error"])])

	# NegControl: Humid storm inside unventilated drying loft triggers `paper_mildew_foxing` vs ventilated storm OK!
	var mil_res := sim.submit_command(1, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 12, "water_mode": "filtered_clear", "ventilate_loft": false, "watermark_mode": "guild_standard",
	})
	var vent_res := sim.submit_command(0, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 12, "water_mode": "filtered_clear", "ventilate_loft": true, "watermark_mode": "crown_licensed",
	})
	_check((not bool(mil_res["ok"])) and String(mil_res["error"]) == "paper_mildew_foxing" \
			and bool(mil_res["paper_mildew_foxing"]) and int(mil_res["units_spoiled"]) == 9 \
			and bool(vent_res["ok"]) and (not bool(vent_res["paper_mildew_foxing"])) and int(vent_res["units_available"]) == 12,
		"G2.5 NegControl: Storm in unventilated loft causes paper_mildew_foxing (75% ruined) vs charcoal-ventilated loft 100% crisp!",
		"unvent_spoiled=%d/12(RH=%d%%) vent_clean=%d/12(RH=%d%%)" % [
			int(mil_res["units_spoiled"]), int(mil_res["loft_humidity_bp"]) / 100,
			int(vent_res["units_available"]), int(vent_res["loft_humidity_bp"]) / 100])

	_digest_parts.append(["g2_hydro_press", int(sup0["library_cost_after_cp"]), univ_cost_post, int(mil_res["units_spoiled"]), sim.state_hash()])


# ===================================================================== Gate G3: Calfskin Vellum & Oak-Gall Ink Alchemy

func _gate_g3_vellum_stretching_and_oak_gall_ink_alchemy() -> void:
	print("\n[Gate G3] Calfskin Royal Vellum Stretching & Live Botany/Mining Oak-Gall Ink (350+ yr) vs Washable Soot-Water Rejection")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 11, 116, 4320)
	ledger.join_player(0, 88001, "Master Binder Chiara", "Fabriano", "imperial", 6000)
	ledger.join_player(1, 88002, "Cheap Scribe Gervase", "Fabriano", "hearthfolk", 5000)

	# Live HerbalismSim (Botanical Oak-Galls & Resin) + MiningFoundrySim (Iron Vitriol Copperas)!
	var herb := HerbalismSim.new(WORLD_SEED + 11, 4320, true)
	herb.join_slot(0, 88001, "Master Binder Chiara")
	var h_patch := herb.spawn_patch("sunbloom", "temperate_meadow", 12, 14)
	herb.forage_specimen(0, int(h_patch["patch_id"]), "root_sparing")
	herb.dry_herb(0, "sunbloom")

	var mine := MiningFoundrySim.new(WORLD_SEED + 11, 4320, 116)
	mine.bind_chronicle(ch)
	mine.join_slot(0, 88001, "Master Binder Chiara", 4000, "imperial")
	var m_claim := mine.prospect_and_stake(0, 0, "shallow_drift", "hematite_iron")
	mine.excavate_shift(0, int(m_claim["claim_id"]), 6)
	mine.stamp_ore(0, int(m_claim["claim_id"]), "hematite_iron", 4)

	var sim := PapermillVellumSim.new(WORLD_SEED + 11, 4320, 116)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_herbalism_sim(herb)
	sim.attach_mining_sim(mine)
	sim.bind_chronicle(ch)
	var mid0 := sim.list_mill_ids()[0]
	sim.join_slot(0, 88001, "Master Binder Chiara", 6000, "imperial")
	sim.join_slot(1, 88002, "Cheap Scribe Gervase", 5000, "hearthfolk")

	# 1. Calfskin Royal Vellum stretching (24h+ lime soak + pumice polish -> 500yr) vs under-soaked rejection!
	var v_ok := sim.submit_command(0, &"papermill_stretch_vellum", {
		"mill_id": mid0, "calfskins": 4, "lime_soak_hours": 30, "pumice_polish": true,
	})
	var v_bad := sim.submit_command(1, &"papermill_stretch_vellum", {
		"mill_id": mid0, "calfskins": 2, "lime_soak_hours": 6, "pumice_polish": false,
	})
	_check(bool(v_ok["ok"]) and int(v_ok["archival_years"]) == 500 and int(v_ok["rag_vs_vellum_ratio"]) == 5 \
			and (not bool(v_bad["ok"])) and String(v_bad["error"]) == "hide_unscraped_rejected",
		"G3.1: Calfskin Royal Vellum lime-stretching (500yr, 5x rag cost) + NegControl under-soaked hide rejected",
		"vellum_q=%d archival=%dyr ratio=%d:1 bad_err=%s" % [int(v_ok["quality"]), int(v_ok["archival_years"]), int(v_ok["rag_vs_vellum_ratio"]), String(v_bad["error"])])

	# 2. Live Botany (`HerbalismSim`) + Mining (`MiningFoundrySim`) Archival Iron-Gall Ink (>= 300yr, discounted!)
	var ig_res := sim.submit_command(0, &"papermill_brew_ink", {
		"mill_id": mid0, "ink_kind": "archival_iron_gall", "batches": 4,
	})
	_check(bool(ig_res["ok"]) and bool(ig_res["botany_bridge_verified"]) and bool(ig_res["mining_bridge_verified"]) \
			and int(ig_res["archival_years"]) >= 300 and int(ig_res["waterproof_bp"]) >= 9800 and bool(ig_res["chancery_approved"]),
		"G3.2: Live HerbalismSim + MiningFoundrySim brew permanent Archival Iron-Gall Ink (>= 300yr, Chancery-approved)",
		"archival=%dyr waterproof=%d bp botany=%s mining=%s cost=%d cp" % [
			int(ig_res["archival_years"]), int(ig_res["waterproof_bp"]),
			str(ig_res["botany_bridge_verified"]), str(ig_res["mining_bridge_verified"]), int(ig_res["total_cost_cp"])])

	# 3. NegControl: Cheap washable soot-water ink fails Royal Chancery assay -> `ink_smudged_rejected`!
	var soot_res := sim.submit_command(1, &"papermill_brew_ink", {
		"mill_id": mid0, "ink_kind": "washable_soot_water", "batches": 3,
	})
	var v1_ok := sim.submit_command(1, &"papermill_stretch_vellum", {
		"mill_id": mid0, "calfskins": 2, "lime_soak_hours": 28, "pumice_polish": true,
	})
	var smudge_res := sim.submit_command(1, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "gilded_royal_vellum_codex",
		"substrate_batch_id": int(v1_ok["batch_id"]), "ink_batch_id": int(soot_res["ink_batch_id"]),
		"target_kind": "chancery", "target_id": 0,
	})
	_check((not bool(smudge_res["ok"])) and String(smudge_res["error"]) == "ink_smudged_rejected" \
			and bool(smudge_res.get("chancery_rejected", false)) and int(smudge_res["waterproof_bp"]) <= 1500 \
			and nf.get_toasts(1).size() >= 1,
		"G3.3 NegControl: Cheap washable soot-water ink washes away -> ink_smudged_rejected by Royal Chancery!",
		"waterproof=%d bp archival=%dyr notices=%d" % [int(smudge_res["waterproof_bp"]), int(smudge_res["archival_years"]), nf.get_toasts(1).size()])

	# 4. Exact 0 cp copper-pence conservation across vellum & ink alchemy!
	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G3.4: Vellum stretching & Oak-Gall ink alchemy accounting exact (0 cp drift)",
		"vendor_sink=%d cp drift=%d cp" % [int(acct["vendor_sink_cp"]), int(acct["drift_cp"])])

	_digest_parts.append(["g3_vellum_ink", int(v_ok["quality"]), int(ig_res["archival_years"]), int(smudge_res["waterproof_bp"]), sim.state_hash()])


# ===================================================================== Gate G4: Wire-Sieve Watermark Auth, $i64 Codices & Forgery Bust

func _gate_g4_watermark_authentication_codices_and_forgery_bust() -> void:
	print("\n[Gate G4] Live HeraldryGenerator Crown Watermark Auth, Promoted $i64 Gilded Codices & Counterfeit Forgery Bust (TrialSim + NoticeFeed)")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, WORLD_SEED + 17)
	tsim.notice_feed = nf

	var ledger := ItemLedger.new(null, WORLD_SEED + 17, 117, 5760)
	ledger.join_player(0, 88001, "Master Binder Chiara", "Fabriano", "imperial", 6000)
	ledger.join_player(1, 88002, "Counterfeit Stationer Gervase", "Fabriano", "hearthfolk", 5000)

	var sim := PapermillVellumSim.new(WORLD_SEED + 17, 5760, 117)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_trial_sim(tsim)
	sim.bind_chronicle(ch)
	var mid0 := sim.list_mill_ids()[0]
	sim.join_slot(0, 88001, "Master Binder Chiara", 6000, "imperial")
	sim.join_slot(1, 88002, "Counterfeit Stationer Gervase", 5000, "hearthfolk")

	# 1. Authentic Crown Watermark light-box authentication!
	var rag0 := sim.submit_command(0, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 8, "water_mode": "clear_stream", "ventilate_loft": true, "watermark_mode": "crown_licensed",
	})
	var auth0 := sim.submit_command(0, &"papermill_inspect_watermark", {
		"mill_id": mid0, "substrate_batch_id": int(rag0["batch_id"]), "inspector_slot": 0,
	})
	_check(bool(auth0["ok"]) and bool(auth0["authentic"]) and String(auth0["verdict"]) == "watermark_authenticated",
		"G4.1: Backlit light-box authenticates live HeraldryGenerator wire-sieve Crown Watermark",
		"code=%s blazon=%s" % [String(auth0["watermark_code"]), String(auth0["blazon"])])

	# 2. Mint promoted $i64 Gilded Royal Vellum Codex AND Brass-Clasp Chancery Ledger!
	var vel0 := sim.submit_command(0, &"papermill_stretch_vellum", {"mill_id": mid0, "calfskins": 3, "lime_soak_hours": 30, "pumice_polish": true})
	var ink0 := sim.submit_command(0, &"papermill_brew_ink", {"mill_id": mid0, "ink_kind": "archival_iron_gall", "batches": 4})
	var codex0 := sim.submit_command(0, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "gilded_royal_vellum_codex",
		"substrate_batch_id": int(vel0["batch_id"]), "ink_batch_id": int(ink0["ink_batch_id"]),
		"target_kind": "chancery", "target_id": 0,
	})
	var ledg0 := sim.submit_command(0, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "brass_clasp_chancery_ledger",
		"substrate_batch_id": int(rag0["batch_id"]), "ink_batch_id": int(ink0["ink_batch_id"]),
		"target_kind": "chancery", "target_id": 0,
	})
	var c_iid := int(codex0["ledger_item_id"])
	var l_iid := int(ledg0["ledger_item_id"])
	var c_obj: ItemModel = ledger.get_item(0, c_iid)
	var l_obj: ItemModel = ledger.get_item(0, l_iid)
	_check(bool(codex0["ok"]) and c_obj != null and c_obj.promoted and c_iid > (1 << 53) \
			and bool(ledg0["ok"]) and l_obj != null and l_obj.promoted and l_iid > (1 << 53),
		"G4.2: Promoted $i64 Gilded Royal Vellum Codex & Brass-Clasp Chancery Ledger minted in ItemLedger",
		"codex=0x%s(q=%d) ledger=0x%s(q=%d)" % [
			RealmRng.to_hex64(c_iid).substr(0, 12), int(codex0["quality"]),
			RealmRng.to_hex64(l_iid).substr(0, 12), int(ledg0["quality"])])

	# 3. NegControl: Forging counterfeit Crown Watermark -> Chancery Audit `watermark_forgery_seized` (TrialSim + NoticeFeed!)
	var fake1 := sim.submit_command(1, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 6, "water_mode": "clear_stream", "ventilate_loft": true, "watermark_mode": "counterfeit_crown",
	})
	var bust1 := sim.submit_command(0, &"papermill_inspect_watermark", {
		"mill_id": mid0, "substrate_batch_id": int(fake1["batch_id"]), "inspector_slot": 0,
	})
	var t_st1 := tsim.get_slot_status(1)
	var t_st0 := tsim.get_slot_status(0)
	_check((not bool(bust1["ok"])) and String(bust1["error"]) == "watermark_forgery_seized" \
			and bool(bust1["mould_confiscated"]) and int(bust1["reams_seized"]) == 6 \
			and int(bust1["fine_collected_cp"]) == PapermillVellumSim.FORGERY_FELONY_FINE_CP \
			and bool(bust1["trial_bridge_verified"]) and bool(t_st1["wanted"]) \
			and int(t_st1["bounty_cp"]) == PapermillVellumSim.FORGERY_FELONY_FINE_CP \
			and (not bool(t_st0["wanted"])) and nf.get_toasts(1).size() >= 1,
		"G4.3 NegControl: Counterfeit Crown Watermark triggers watermark_forgery_seized (TrialSim felony + mould seizure + NoticeFeed)",
		"fine=%d cp reams_seized=%d trial_crime=%d s1_wanted=%s s0_wanted=%s" % [
			int(bust1["fine_collected_cp"]), int(bust1["reams_seized"]), int(bust1["trial_crime_id"]), str(t_st1["wanted"]), str(t_st0["wanted"])])

	# 4. NegControl: Seized counterfeit paper blocked cleanly from bindery + exact 0 cp conservation!
	var ink1 := sim.submit_command(1, &"papermill_brew_ink", {"mill_id": mid0, "ink_kind": "archival_iron_gall", "batches": 2})
	var use_seized := sim.submit_command(1, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "brass_clasp_chancery_ledger",
		"substrate_batch_id": int(fake1["batch_id"]), "ink_batch_id": int(ink1["ink_batch_id"]),
		"target_kind": "chancery", "target_id": 0,
	})
	var acct := sim.verify_accounting_balance()
	_check((not bool(use_seized["ok"])) and String(use_seized["error"]) == "substrate_seized_by_chancery" \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G4.4 NegControl: Seized counterfeit paper strictly blocked from bindery & accounting exact (0 cp drift)",
		"err=%s fines_treasury=%d cp drift=%d cp" % [String(use_seized["error"]), int(acct["chancery_fines_treasury_cp"]), int(acct["drift_cp"])])

	_digest_parts.append(["g4_watermark", int(bust1["fine_collected_cp"]), int(codex0["net_cp"]), sim.state_hash()])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Master Papermaker vs Slot 1 Counterfeit Stationer — Zero Bleed)")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, WORLD_SEED + 29)
	tsim.notice_feed = nf
	var w_storm := WeatherClimateSim.new(8329, "temperate_meadow", 720, true)
	w_storm.set_weather_override("storm", "Autumn", 18, 220, 200, 120, 9400, 110, 0)

	var ledger := ItemLedger.new(null, WORLD_SEED + 29, 117, 7200)
	ledger.join_player(0, 88101, "Slot0 Master Papermaker", "Fabriano", "imperial", 6000)
	ledger.join_player(1, 88102, "Slot1 Counterfeit Stationer", "Fabriano", "hearthfolk", 6000)

	var sim := PapermillVellumSim.new(WORLD_SEED + 29, 7200, 117)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_trial_sim(tsim)
	sim.attach_weather_sim(w_storm)
	sim.bind_chronicle(ch)
	var mid0 := sim.list_mill_ids()[0]
	sim.join_slot(0, 88101, "Slot0 Master Papermaker", 6000, "imperial")
	sim.join_slot(1, 88102, "Slot1 Counterfeit Stationer", 6000, "hearthfolk")

	# Slot 0: Master Papermaker & Royal Binder runs filtered clear water, ventilates loft, brews iron-gall ink, binds Gilded Codex!
	var s0_rag := sim.submit_command(0, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 10, "water_mode": "filtered_clear", "ventilate_loft": true, "watermark_mode": "crown_licensed",
	})
	var s0_vel := sim.submit_command(0, &"papermill_stretch_vellum", {"mill_id": mid0, "calfskins": 2, "lime_soak_hours": 30, "pumice_polish": true})
	var s0_ink := sim.submit_command(0, &"papermill_brew_ink", {"mill_id": mid0, "ink_kind": "archival_iron_gall", "batches": 4})
	var s0_cod := sim.submit_command(0, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "gilded_royal_vellum_codex",
		"substrate_batch_id": int(s0_vel["batch_id"]), "ink_batch_id": int(s0_ink["ink_batch_id"]),
		"target_kind": "chancery", "target_id": 0,
	})
	var s0_pre := sim.get_slot_state(0)

	# Slot 1: Counterfeit Stationer lets sheets mildew, smudges with soot-water ink & forges Crown Watermark -> busted!
	sim.submit_command(1, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 8, "water_mode": "filtered_clear", "ventilate_loft": false, "watermark_mode": "guild_standard",
	})
	var s1_soot := sim.submit_command(1, &"papermill_brew_ink", {"mill_id": mid0, "ink_kind": "washable_soot_water", "batches": 2})
	var s1_vel := sim.submit_command(1, &"papermill_stretch_vellum", {"mill_id": mid0, "calfskins": 1, "lime_soak_hours": 28, "pumice_polish": true})
	sim.submit_command(1, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "gilded_royal_vellum_codex",
		"substrate_batch_id": int(s1_vel["batch_id"]), "ink_batch_id": int(s1_soot["ink_batch_id"]),
		"target_kind": "chancery", "target_id": 0,
	})
	var s1_fake := sim.submit_command(1, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 6, "water_mode": "filtered_clear", "ventilate_loft": true, "watermark_mode": "counterfeit_crown",
	})
	sim.submit_command(1, &"papermill_inspect_watermark", {
		"mill_id": mid0, "substrate_batch_id": int(s1_fake["batch_id"]), "inspector_slot": 0,
	})

	var s0_post := sim.get_slot_state(0)
	var s1_post := sim.get_slot_state(1)
	var zero_bleed := int(s0_post["coin_cp"]) == int(s0_pre["coin_cp"]) \
		and int(s0_post["mildew_foxing_incidents"]) == 0 and int(s0_post["ink_smudge_rejections"]) == 0 \
		and int(s0_post["watermark_forgeries_seized"]) == 0 and int(s0_post["forgery_fines_paid_cp"]) == 0 \
		and (not bool(tsim.get_slot_status(0)["wanted"])) and bool(s0_cod["ok"]) \
		and int(s1_post["mildew_foxing_incidents"]) == 1 and int(s1_post["ink_smudge_rejections"]) == 1 \
		and int(s1_post["watermark_forgeries_seized"]) == 1 and int(s1_post["moulds_seized"]) == 1 \
		and bool(tsim.get_slot_status(1)["wanted"])
	_check(zero_bleed,
		"G5.1: Slot 1 mildew foxing, soot-ink rejection & counterfeit watermark seizure cause ZERO bleed into Slot 0!",
		"s0_coin=%d(unchanged) s0_defects=0 s1_mildew=%d s1_smudge=%d s1_forgery=%d" % [
			int(s0_post["coin_cp"]), int(s1_post["mildew_foxing_incidents"]),
			int(s1_post["ink_smudge_rejections"]), int(s1_post["watermark_forgeries_seized"])])

	# Cross-slot hijack attempts MUST fail cleanly!
	var steal_sub := sim.submit_command(1, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "brass_clasp_chancery_ledger",
		"substrate_batch_id": int(s0_rag["batch_id"]), "ink_batch_id": int(s1_soot["ink_batch_id"]),
		"target_kind": "chancery", "target_id": 0,
	})
	var steal_ink := sim.submit_command(1, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "gilded_royal_vellum_codex",
		"substrate_batch_id": int(s1_vel["batch_id"]), "ink_batch_id": int(s0_ink["ink_batch_id"]),
		"target_kind": "chancery", "target_id": 0,
	})
	var acct := sim.verify_accounting_balance()
	_check((not bool(steal_sub["ok"])) and String(steal_sub["error"]) == "substrate_not_owned_by_slot" \
			and (not bool(steal_ink["ok"])) and String(steal_ink["error"]) == "ink_not_owned_by_slot" \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.2: Cross-slot hijack attempts rejected cleanly & 2P accounting exact (0 cp drift)",
		"sub=%s ink=%s drift=%d cp" % [String(steal_sub["error"]), String(steal_ink["error"]), int(acct["drift_cp"])])

	_digest_parts.append(["g5_2p", int(s0_post["coin_cp"]), int(s1_post["coin_cp"]), sim.state_hash()])


# ===================================================================== Gate G6: Format-3 .rlmsav Lossless $i64 & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict()/import_state_dict(), Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(137)
	var ledger := ItemLedger.new(null, WORLD_SEED + 53, 118, 8640)
	ledger.join_player(0, 88201, "Master Binder Chiara", "Fabriano", "imperial", 6000)

	var sim := PapermillVellumSim.new(WORLD_SEED + 53, 8640, 118)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	var mid0 := sim.list_mill_ids()[0]
	sim.join_slot(0, 88201, "Master Binder Chiara", 6000, "imperial")

	var r0 := sim.submit_command(0, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 8, "water_mode": "clear_stream", "ventilate_loft": true, "watermark_mode": "crown_licensed",
	})
	var v0 := sim.submit_command(0, &"papermill_stretch_vellum", {"mill_id": mid0, "calfskins": 2, "lime_soak_hours": 30, "pumice_polish": true})
	var i0 := sim.submit_command(0, &"papermill_brew_ink", {"mill_id": mid0, "ink_kind": "archival_iron_gall", "batches": 4})
	var c0 := sim.submit_command(0, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "gilded_royal_vellum_codex",
		"substrate_batch_id": int(v0["batch_id"]), "ink_batch_id": int(i0["ink_batch_id"]),
		"target_kind": "chancery", "target_id": 0,
	})
	var l0 := sim.submit_command(0, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "brass_clasp_chancery_ledger",
		"substrate_batch_id": int(r0["batch_id"]), "ink_batch_id": int(i0["ink_batch_id"]),
		"target_kind": "chancery", "target_id": 0,
	})
	var ream_iid := int(r0["ledger_item_id"])
	var codex_iid := int(c0["ledger_item_id"])
	var ledger_iid := int(l0["ledger_item_id"])
	var orig_hash := sim.state_hash()

	# 1. Lossless $i64 JSON round-trip via export_state_dict() / import_state_dict()
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := PapermillVellumSim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()
	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash and sim_json.world_seed == WORLD_SEED + 53 \
			and sim_json.bound_codices.has(int(c0["codex_id"])) and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "papermill_vellum_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_papermill_vellum_test.rlmsav")
	if tmp_path == "realmgdx_papermill_vellum_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://papermill_vellum_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 53, 118, 8640)
	var unp := PapermillVellumSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: PapermillVellumSim = unp.get("sim", null)
	var ream_rt: ItemModel = restored_ledger.get_item(0, ream_iid)
	var codex_rt: ItemModel = restored_ledger.get_item(0, codex_iid)
	var ledg_rt: ItemModel = restored_ledger.get_item(0, ledger_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := PapermillVellumSim.unpack_format3_envelope(bad_magic)
	var r_bc := PapermillVellumSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and ream_rt != null and ream_rt.item_id == ream_iid and ream_rt.promoted \
		and codex_rt != null and codex_rt.item_id == codex_iid and codex_rt.promoted \
		and ledg_rt != null and ledg_rt.item_id == ledger_iid and ledg_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/crafting/papermills/**!
	var files := _list_gd_files("res://crafting/papermills")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\(")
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
		"G6.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g6_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(ream_iid),
		RealmRng.to_hex64(codex_iid),
		RealmRng.to_hex64(ledger_iid),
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
	var pad_depth := int(b.get("ground_pad_depth", 8))
	var sz := vol.get_size()
	var data := vol.get_data()
	var nz := 0
	for y in range(origin.y - pad_depth, origin.y + lot.y):
		var vy := y * sz.z
		for z in range(origin.z, origin.z + lot.z):
			var row := sz.x * (z + vy)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row] != 0:
					nz += 1
	return nz


func _check_floating(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var ground_y := int(b.get("ground_y", origin.y - 1))
	var pad_depth := int(b.get("ground_pad_depth", 8))
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var total := sx * sz.y * szz
	var visited := PackedByteArray()
	visited.resize(total)
	var queue := PackedInt32Array()

	var x0 := origin.x
	var x1 := origin.x + lot.x
	var z0 := origin.z
	var z1 := origin.z + lot.z
	var y_min := maxi(0, origin.y - pad_depth)
	var y_max := mini(sz.y, origin.y + lot.y)

	for y in range(y_min, mini(ground_y + 1, y_max)):
		var yb := y * szz
		for z in range(z0, z1):
			var row := sx * (z + yb)
			for x in range(x0, x1):
				var idx := x + row
				if data[idx] != 0 and visited[idx] == 0:
					visited[idx] = 1
					queue.append(idx)

	var head := 0
	var stride_y := sx * szz
	while head < queue.size():
		var cur := queue[head]
		head += 1
		var rem := cur
		var y := rem / stride_y
		rem -= y * stride_y
		var z := rem / sx
		var x := rem - z * sx
		if x > x0:
			var n := cur - 1
			if data[n] != 0 and visited[n] == 0:
				visited[n] = 1
				queue.append(n)
		if x + 1 < x1:
			var n := cur + 1
			if data[n] != 0 and visited[n] == 0:
				visited[n] = 1
				queue.append(n)
		if z > z0:
			var n := cur - sx
			if data[n] != 0 and visited[n] == 0:
				visited[n] = 1
				queue.append(n)
		if z + 1 < z1:
			var n := cur + sx
			if data[n] != 0 and visited[n] == 0:
				visited[n] = 1
				queue.append(n)
		if y > y_min:
			var n := cur - stride_y
			if data[n] != 0 and visited[n] == 0:
				visited[n] = 1
				queue.append(n)
		if y + 1 < y_max:
			var n := cur + stride_y
			if data[n] != 0 and visited[n] == 0:
				visited[n] = 1
				queue.append(n)

	var floating := 0
	for y in range(origin.y, y_max):
		var yb := y * szz
		for z in range(z0, z1):
			var row := sx * (z + yb)
			for x in range(x0, x1):
				var idx := x + row
				if data[idx] != 0 and visited[idx] == 0:
					floating += 1
	return {"floating": floating}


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
	for y in range(0, sz.y):
		var yb := y * szz
		var in_y := y >= y0 and y < y1
		for z in range(0, szz):
			var row := sx * (z + yb)
			var in_yz := in_y and z >= z0 and z < z1
			for x in range(0, sx):
				if data[x + row] != 0:
					if not (in_yz and x >= x0 and x < x1):
						outside += 1
	return {"outside": outside}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	vol.bake_sky()
	var chunks := vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var surfs := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null:
			surfs += m.get_surface_count()
	return {"ok": chunks.size() > 0 and surfs > 0, "chunks": chunks.size(), "surfaces": surfs}
