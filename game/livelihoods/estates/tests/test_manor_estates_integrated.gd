extends SceneTree
## Integrated Headless Gate Suite for Player-Owned Homesteads, Manor Estates, Steward Retainers,
## Room-by-Room Interior Furnishing & Tenant Economy (`game/livelihoods/estates/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://livelihoods/estates/tests/test_manor_estates_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8484848484848484  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX MANOR ESTATES, STEWARD RETAINERS & TENANT ECONOMY GATE SUITE ===")

	ManorEstateSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_deed_furnishing_and_i64_heirlooms()
	_gate_g3_retainers_steward_cook_groom_and_watchman_raid()
	_gate_g4_weather_blizzard_hearth_thermal_mattersim_and_repair()
	_gate_g5_2p_coop_key_permissions_and_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== MANOR ESTATES GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 97) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


func _heirloom_blade_spec() -> Dictionary:
	return {
		"base": "wpn.blade.long",
		"inputs": [
			{"material": "ferrous.bloom", "share": 0.6875},
			{"material": "ferrous.deep", "share": 0.125},
			{"material": "add.carbon", "share": 0.125},
			{"material": "add.lime", "share": 0.0625},
		],
		"process": {
			"hs": "hs.coal",
			"bellows": true,
			"quench": "q.brine",
			"temper": "t.straw",
			"folds": 8,
			"skill": 88,
			"tool_q": 0.90,
			"station": "st.guild_forge",
		},
		"technique": "pattern_weld",
		"culture": "hearthfolk",
	}


# ===================================================================== Gate G1: CommandOps + 4x4=16 Estate Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped Estate CommandOps & 4 Medieval Manor Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in ManorEstateSim.ESTATE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"estate_mount_heirloom", {"estate_id": 1})
	_check(cmds_ok and ManorEstateSim.ESTATE_COMMANDS.size() == 12 and bad_args != "",
		"G1.1: All 12 slot-scoped Manor Estate CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [ManorEstateSim.ESTATE_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in ManorEstateVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = ManorEstateVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := ManorEstateVoxelBuilder.plan_for({"assembly_id": aid, "seed": 6100 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], ManorEstateVoxelBuilder.GROUND_PAD_DEPTH)
			var res := ManorEstateVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := ManorEstateVoxelBuilder.plan_for({"assembly_id": aid, "seed": 6100 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], ManorEstateVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := ManorEstateVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], ManorEstateVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := ManorEstateVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1 4-way %-28s" % aid,
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 manor diorama builds verified — shared palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying cloth violation MUST be caught!
	var nc_p := ManorEstateVoxelBuilder.plan_for({"assembly_id": &"hilltop_manor_great_hall", "seed": 6199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], ManorEstateVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := ManorEstateVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 65, nc_o.y + 68, nc_o.z + 55, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 10, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"tapestry_forest"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.60  # Inject forbidden cloth sway!
	var cloth_neg := ManorEstateVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying tapestry violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Deeds, 6-Room Furnishing & $i64 Heirlooms

func _gate_g2_chronicle_deed_furnishing_and_i64_heirlooms() -> void:
	print("\n[Gate G2] Live Chronicle Deeds (Cottage -> Manor), 6-Room InteriorKitAssembler Furnishing & Real $i64 ItemLedger Heirlooms")
	var ch := _make_live_chronicle(97)
	var sim := ManorEstateSim.new(WORLD_SEED, 2880, 114)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	var b_res := sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED, 114, 2880)
	ledger.join_player(0, 91001, "Lord Cedric Hawthorne", "Oakhaven", "hearthfolk", 4500)
	ledger.join_player(1, 91002, "Lady Isolde Wren", "Oakhaven", "imperial", 1500)
	sim.join_slot(0, 91001, "Lord Cedric Hawthorne", 4500, "hearthfolk")
	sim.join_slot(1, 91002, "Lady Isolde Wren", 1500, "imperial")

	# 1. Purchase rustic_cottage -> upgrade town_merchant_house -> upgrade hilltop_lord_manor!
	var p_res := sim.submit_command(0, &"estate_purchase_deed", {
		"tier_id": "rustic_cottage",
		"settlement_index": 0,
		"estate_name": "Hawthorne Hilltop Manor",
	}, ledger)
	var est_id := int(p_res.get("estate_id", 0))
	var deed_id := int(p_res.get("deed_title_id", 0))
	var up1 := sim.submit_command(0, &"estate_upgrade_tier", {"estate_id": est_id, "target_tier_id": "town_merchant_house"}, ledger)
	var up2 := sim.submit_command(0, &"estate_upgrade_tier", {"estate_id": est_id, "target_tier_id": "hilltop_lord_manor"}, ledger)
	var est := sim.get_estate(est_id)
	var crest: Dictionary = est.get("crest", {})
	var crest_val := HeraldryGenerator.validate_arms(crest)
	var shield_img := HeraldryGenerator.render_shield_image(crest, 64, 76)
	var shield_sha := HeraldryGenerator.image_sha256(shield_img)

	_check(bool(b_res["ok"]) and bool(p_res["ok"]) and bool(up1["ok"]) and bool(up2["ok"]) \
			and est_id > RealmRng.MAX_JSON_SAFE_INT and deed_id > RealmRng.MAX_JSON_SAFE_INT \
			and String(est["tier_id"]) == "hilltop_lord_manor" and int(est["room_slot_cap"]) == 6 \
			and int(est["tenant_holdings"]) == 4 and bool(est["has_dovecote"]) and bool(est["has_gatehouse"]) \
			and int(est["chronicle_settlement_id"]) != 0 and int(est["tax_rate_bp"]) >= 800 \
			and bool(crest_val["rule_of_tincture_ok"]) and shield_sha.length() == 64,
		"G2.1: Live Chronicle deed purchased (rustic_cottage -> town_merchant_house -> hilltop_lord_manor) with $i64 title ID & RoT Estate Crest",
		"town=%s tax=%d bp deed=0x%s blazon=%s" % [
			String(est["settlement_name"]), int(est["tax_rate_bp"]), RealmRng.to_hex64(deed_id).substr(0, 12), String(crest["blazon"])])

	# 2. Furnish ALL 6 room slots with InteriorKitAssembler & FurnitureOps integration + upgrade Hearth Hall & Armoury!
	var comfort_before := int(est["comfort_score"])
	var prestige_before := int(est["prestige_score"])
	var room_plan: Array[String] = ["hearth_hall", "armoury_gallery", "steward_solar", "wine_cellar", "apothecary_lab", "guest_chamber"]
	var all_assigned := true
	for ri in room_plan.size():
		var ar := sim.submit_command(0, &"estate_assign_room", {
			"estate_id": est_id,
			"room_slot_index": ri,
			"room_archetype": room_plan[ri],
		}, ledger)
		if not bool(ar["ok"]):
			all_assigned = false
	var est_l1 := sim.get_estate(est_id)
	var comfort_l1 := int(est_l1["comfort_score"])
	var prestige_l1 := int(est_l1["prestige_score"])

	var ur0 := sim.submit_command(0, &"estate_upgrade_room", {"estate_id": est_id, "room_slot_index": 0}, ledger)
	var ur0b := sim.submit_command(0, &"estate_upgrade_room", {"estate_id": est_id, "room_slot_index": 0}, ledger)
	var ur1 := sim.submit_command(0, &"estate_upgrade_room", {"estate_id": est_id, "room_slot_index": 1}, ledger)
	var est_l3 := sim.get_estate(est_id)
	var r0: Dictionary = (est_l3["room_slots"] as Array)[0]
	var kits_valid := (r0.get("vocab_kits", []) as Array).size() > 0 and int(est_l3["total_furniture_footprint_vox"]) > 300

	_check(all_assigned and bool(ur0["ok"]) and bool(ur0b["ok"]) and bool(ur1["ok"]) \
			and comfort_l1 > comfort_before and prestige_l1 > prestige_before \
			and int(est_l3["comfort_score"]) > comfort_l1 and int(est_l3["prestige_score"]) > prestige_l1 \
			and String(r0["wealth"]) == "wealthy" and kits_valid,
		"G2.2: All 6 room slots furnished & upgraded via InteriorKitAssembler + FurnitureOps (comfort, warmth & prestige scale cleanly)",
		"comfort=%d->%d->%d prestige=%d->%d->%d foot_vox=%d" % [
			comfort_before, comfort_l1, int(est_l3["comfort_score"]),
			prestige_before, prestige_l1, int(est_l3["prestige_score"]), int(est_l3["total_furniture_footprint_vox"])])

	# 3. Forge & promote a REAL $i64 ItemLedger heirloom -> mount to Armoury Rack (custody locked) -> unmount back cleanly!
	var forged := ledger.submit_command(0, "forge_item", _heirloom_blade_spec())
	var heir_id := int(forged.get("item_id", 0))
	ledger.submit_command(0, "name_item", {"item_id": heir_id, "name": "Wyrmbane of Hawthorne"})
	var slay_r := ledger.submit_command(0, "record_slay", {"item_id": heir_id, "victim_name": "Ashscale Wyrm"})
	var heir_before: ItemModel = ledger.get_item(0, heir_id)
	var hash_before := heir_before.item_hash() if heir_before != null else 0
	var prest_pre_mount := int(sim.get_estate(est_id)["prestige_score"])

	var mnt := sim.submit_command(0, &"estate_mount_heirloom", {
		"estate_id": est_id,
		"item_id": heir_id,
		"rack_slot": "great_hall_mantel",
	}, ledger)
	var in_inv_while_mounted := ledger.get_item(0, heir_id) != null
	var prest_mounted := int(sim.get_estate(est_id)["prestige_score"])

	var unmnt := sim.submit_command(0, &"estate_unmount_heirloom", {
		"estate_id": est_id,
		"item_id": heir_id,
	}, ledger)
	var heir_after: ItemModel = ledger.get_item(0, heir_id)
	var prest_unmounted := int(sim.get_estate(est_id)["prestige_score"])

	_check(bool(forged["ok"]) and bool(slay_r["ok"]) and heir_id > RealmRng.MAX_JSON_SAFE_INT \
			and bool(mnt["ok"]) and bool(mnt.get("promoted", false)) and (not in_inv_while_mounted) \
			and prest_mounted > prest_pre_mount + 40 \
			and bool(unmnt["ok"]) and heir_after != null and heir_after.item_id == heir_id \
			and heir_after.promoted and heir_after.display_name == "Wyrmbane of Hawthorne" \
			and prest_unmounted == prest_pre_mount and hash_before != 0,
		"G2.3: Real promoted $i64 ItemLedger heirloom mounted (custody locked & prestige boosted) & cleanly unmounted back to inventory",
		"item=0x%s prestige=%d->%d->%d" % [RealmRng.to_hex64(heir_id).substr(0, 12), prest_pre_mount, prest_mounted, prest_unmounted])

	# 4. NEGATIVE CONTROL: Reject mounting an unowned/other-slot or bogus item ID!
	var s1_forged := ledger.submit_command(1, "forge_item", _heirloom_blade_spec())
	var s1_item_id := int(s1_forged.get("item_id", 0))
	var nc_unowned := sim.submit_command(0, &"estate_mount_heirloom", {
		"estate_id": est_id,
		"item_id": s1_item_id,
		"rack_slot": "armoury_north_1",
	}, ledger)
	var nc_missing := sim.submit_command(0, &"estate_mount_heirloom", {
		"estate_id": est_id,
		"item_id": 999999999999999,
		"rack_slot": "armoury_north_2",
	}, ledger)
	_check((not bool(nc_unowned["ok"])) and String(nc_unowned.get("error", "")) == "item_not_owned" \
			and (not bool(nc_missing["ok"])) and String(nc_missing.get("error", "")) == "item_not_owned" \
			and (sim.get_estate(est_id)["mounted_heirlooms"] as Dictionary).is_empty(),
		"G2.4 NegControl: Mounting unowned Slot-1 item & missing item cleanly rejected with item_not_owned",
		"s1_err=%s missing_err=%s" % [String(nc_unowned.get("error", "")), String(nc_missing.get("error", ""))])

	_digest_parts.append([
		"g2_deed_rooms",
		RealmRng.to_hex64(est_id),
		RealmRng.to_hex64(deed_id),
		shield_sha.substr(0, 16),
		prest_mounted,
		int(est_l3["comfort_score"]),
	])


# ===================================================================== Gate G3: Retainers (Steward, Cook, Watchman, Groom) & Raid Defense

func _gate_g3_retainers_steward_cook_groom_and_watchman_raid() -> void:
	print("\n[Gate G3] Household Retainers (Steward, Cook, Watchman, Groom) — Rent Ledger, Morale, Delivery Discount & Raid Defense")
	var ch := _make_live_chronicle(97)
	var sim := ManorEstateSim.new(WORLD_SEED + 17, 4320, 115)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 17, 115, 4320)
	ledger.join_player(0, 92001, "Baron Alaric", "Oakhaven", "hearthfolk", 5000)
	ledger.join_player(1, 92002, "Squire Baldwin", "Oakhaven", "hearthfolk", 5000)
	sim.join_slot(0, 92001, "Baron Alaric", 5000, "hearthfolk")
	sim.join_slot(1, 92002, "Squire Baldwin", 5000, "hearthfolk")

	# Two identical hilltop manors at the same Chronicle settlement:
	#   Manor A (Slot 0): FULL retainer staff (Steward, Cook, Watchman, Groom)!
	#   Manor B (Slot 1): UNSTAFFED control manor!
	var a_res := sim.submit_command(0, &"estate_purchase_deed", {"tier_id": "hilltop_lord_manor", "settlement_index": 0, "estate_name": "Highwatch Manor"}, ledger)
	var b_res := sim.submit_command(1, &"estate_purchase_deed", {"tier_id": "hilltop_lord_manor", "settlement_index": 0, "estate_name": "Unkept Hall"}, ledger)
	var est_a := int(a_res["estate_id"])
	var est_b := int(b_res["estate_id"])

	# Hire all 4 retainers on Manor A!
	var h_stw := sim.submit_command(0, &"estate_hire_retainer", {"estate_id": est_a, "role": "steward"}, ledger)
	var h_cok := sim.submit_command(0, &"estate_hire_retainer", {"estate_id": est_a, "role": "cook"}, ledger)
	var h_wat := sim.submit_command(0, &"estate_hire_retainer", {"estate_id": est_a, "role": "watchman"}, ledger)
	var h_grm := sim.submit_command(0, &"estate_hire_retainer", {"estate_id": est_a, "role": "groom"}, ledger)
	var dup_stw := sim.submit_command(0, &"estate_hire_retainer", {"estate_id": est_a, "role": "steward"}, ledger)

	_check(bool(h_stw["ok"]) and bool(h_cok["ok"]) and bool(h_wat["ok"]) and bool(h_grm["ok"]) \
			and int(h_stw["retainer_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and String(dup_stw.get("error", "")) == "retainer_role_already_filled",
		"G3.1: All 4 named household retainers hired (Steward, Cook, Watchman, Groom) with $i64 IDs & duplicate role blocked",
		"steward=%s watchman=%s" % [String((h_stw["retainer"] as Dictionary)["name"]), String((h_wat["retainer"] as Dictionary)["name"])])

	# Weekly tick on BOTH manors under identical calm Spring weather!
	var wsim := WeatherClimateSim.new(5501, "temperate_meadow", 720, true)
	wsim.set_weather_override("clear", "Spring", 12, 60, 180, 160, 0, 800, 0)
	var ta := sim.tick_weekly(est_a, wsim)
	var tb := sim.tick_weekly(est_b, wsim)
	var ra: Dictionary = ta["report"]
	var rb: Dictionary = tb["report"]
	var sid0 := int(sim.get_estate(est_a)["chronicle_settlement_id"])
	var s0_board := nf.get_notice_board(0, sid0)
	var has_steward_sheet := false
	for nb: Dictionary in s0_board:
		if String(nb.get("text", "")).contains("Weekly Ledger"):
			has_steward_sheet = true

	_check(bool(ta["ok"]) and bool(tb["ok"]) \
			and int(ra["arrears_loss_cp"]) == 0 and int(rb["arrears_loss_cp"]) > 0 \
			and int(ra["collected_rent_cp"]) > int(rb["collected_rent_cp"]) \
			and int(ra["upkeep_saved_cp"]) > 0 and int(ra["upkeep_cp"]) < int(rb["upkeep_cp"]) \
			and ("steward_balance_sheet" in (ra["notices_emitted"] as Array)) and has_steward_sheet,
		"G3.2: Steward auto-collects rents (0 arrears), cuts upkeep waste (-2000 bp) & posts NoticeFeed Weekly Balance Sheet",
		"stewarded_rent=%d vs unstaffed=%d upkeep=%d (saved %d) vs %d" % [
			int(ra["collected_rent_cp"]), int(rb["collected_rent_cp"]),
			int(ra["upkeep_cp"]), int(ra["upkeep_saved_cp"]), int(rb["upkeep_cp"])])

	# Cook morale & meals + Groom mount recovery (+3500 bp) & caravan delivery discount (-3000 bp)!
	var fee_groomed := sim.compute_caravan_delivery_fee_cp(est_a, 100)
	var fee_ungroomed := sim.compute_caravan_delivery_fee_cp(est_b, 100)
	var rest_a := sim.use_hearth_or_rest(0, est_a)
	var rest_b := sim.use_hearth_or_rest(1, est_b)
	_check(int(ra["meals_served"]) >= 14 and int(ra["household_morale_bp"]) > int(rb["household_morale_bp"]) \
			and fee_groomed == 70 and fee_ungroomed == 100 \
			and int(rest_a["mount_recovery_bp"]) == 13500 and int(rest_b["mount_recovery_bp"]) == 10000,
		"G3.3: Cook serves warm hearth meals & preserves morale; Groom boosts mount recovery (+35%) & cuts caravan delivery fee (-30%)",
		"morale=%d vs %d delivery=%d vs %d mount_rec=%d vs %d" % [
			int(ra["household_morale_bp"]), int(rb["household_morale_bp"]),
			fee_groomed, fee_ungroomed, int(rest_a["mount_recovery_bp"]), int(rest_b["mount_recovery_bp"])])

	# Watchman Night Raid Defense vs Unguarded Theft Loss Negative Control!
	# Mount a real $i64 heirloom on BOTH manors before the night bandit raid strikes!
	var f0 := ledger.submit_command(0, "forge_item", _heirloom_blade_spec())
	var f1 := ledger.submit_command(1, "forge_item", _heirloom_blade_spec())
	ledger.submit_command(0, "record_slay", {"item_id": int(f0["item_id"]), "victim_name": "Fen Stalker"})
	ledger.submit_command(1, "record_slay", {"item_id": int(f1["item_id"]), "victim_name": "Fen Stalker"})
	sim.submit_command(0, &"estate_mount_heirloom", {"estate_id": est_a, "item_id": int(f0["item_id"]), "rack_slot": "armoury_1"}, ledger)
	sim.submit_command(1, &"estate_mount_heirloom", {"estate_id": est_b, "item_id": int(f1["item_id"]), "rack_slot": "armoury_1"}, ledger)

	var raid_guarded := sim.resolve_night_raid(est_a, 65)
	var raid_unguarded := sim.resolve_night_raid(est_b, 65)
	var toasts_0 := nf.get_toasts(0)
	var toasts_1 := nf.get_toasts(1)

	_check(bool(raid_guarded["ok"]) and bool(raid_guarded["repelled"]) \
			and int(raid_guarded["stolen_heirlooms_count"]) == 0 and int(raid_guarded["stolen_coin_cp"]) == 0 \
			and (sim.get_estate(est_a)["mounted_heirlooms"] as Dictionary).size() == 1 \
			and bool(raid_unguarded["ok"]) and (not bool(raid_unguarded["repelled"])) \
			and int(raid_unguarded["stolen_heirlooms_count"]) == 1 and int(raid_unguarded["stolen_coin_cp"]) > 0 \
			and (sim.get_estate(est_b)["mounted_heirlooms"] as Dictionary).is_empty() \
			and toasts_0.size() >= 1 and toasts_1.size() >= 1,
		"G3.4: Watchman repels night raid (0 stolen heirlooms/coin) vs Unguarded NegControl losing heirloom & coin (+ NoticeFeed alerts)",
		"guarded_stolen=%d unguarded_stolen=%d coin_stolen=%d cp" % [
			int(raid_guarded["stolen_heirlooms_count"]), int(raid_unguarded["stolen_heirlooms_count"]), int(raid_unguarded["stolen_coin_cp"])])

	_digest_parts.append([
		"g3_retainers",
		int(ra["collected_rent_cp"]),
		int(rb["collected_rent_cp"]),
		int(ra["upkeep_saved_cp"]),
		int(raid_unguarded["stolen_coin_cp"]),
		sim.state_hash().substr(0, 16),
	])


# ===================================================================== Gate G4: Live WeatherClimateSim Blizzard, Hearth Thermal, C++ MatterSim & Repair

func _gate_g4_weather_blizzard_hearth_thermal_mattersim_and_repair() -> void:
	print("\n[Gate G4] Live WeatherClimateSim Blizzard Roof Wear, Hearth Thermal Loop (Fixed-Point + C++ MatterSim) & Repair")
	var ch := _make_live_chronicle(97)
	var sim := ManorEstateSim.new(WORLD_SEED + 31, 5760, 116)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 31, 116, 5760)
	ledger.join_player(0, 93001, "Lady Freya Frostguard", "Oakhaven", "fjordfolk", 5000)
	sim.join_slot(0, 93001, "Lady Freya Frostguard", 5000, "fjordfolk")

	var p_res := sim.submit_command(0, &"estate_purchase_deed", {"tier_id": "hilltop_lord_manor", "settlement_index": 0, "estate_name": "Frostwatch Keep"}, ledger)
	var est_id := int(p_res["estate_id"])
	sim.submit_command(0, &"estate_assign_room", {"estate_id": est_id, "room_slot_index": 0, "room_archetype": "hearth_hall"}, ledger)
	sim.submit_command(0, &"estate_assign_room", {"estate_id": est_id, "room_slot_index": 1, "room_archetype": "guest_chamber"}, ledger)
	sim.submit_command(0, &"estate_hire_retainer", {"estate_id": est_id, "role": "steward"}, ledger)
	sim.submit_command(0, &"estate_hire_retainer", {"estate_id": est_id, "role": "groom"}, ledger)
	sim.submit_command(0, &"estate_stoke_hearth", {"estate_id": est_id, "firewood_units": 30}, ledger)

	# 1. Calm Spring baseline vs Winter Blizzard (blizzard degrades roof & DOUBLES firewood burn!)
	var wsim := WeatherClimateSim.new(7741, "alpine", 720, true)
	wsim.set_weather_override("clear", "Spring", 12, 65, 180, 145, 0, 800, 0)
	var t_calm := sim.tick_weekly(est_id, wsim)
	var r_calm: Dictionary = t_calm["report"]

	wsim.set_weather_override("blizzard", "Winter", 17, 360, 350, -120, 9600, 22, 0)
	var t_blizz := sim.tick_weekly(est_id, wsim)
	var r_blizz: Dictionary = t_blizz["report"]

	_check(bool(t_calm["ok"]) and bool(t_blizz["ok"]) \
			and int(r_blizz["roof_wear_bp"]) >= 1200 and int(r_blizz["roof_integrity_bp"]) < int(r_calm["roof_integrity_bp"]) \
			and int(r_blizz["firewood_burned"]) == int(r_calm["firewood_burned"]) * 2 \
			and ("storm_damage" in (r_blizz["notices_emitted"] as Array)),
		"G4.1: Live WeatherClimateSim blizzard degrades roof integrity, DOUBLES firewood burn & emits storm_damage alert",
		"calm_wood=%d blizz_wood=%d roof=%d->%d bp" % [
			int(r_calm["firewood_burned"]), int(r_blizz["firewood_burned"]),
			int(r_calm["roof_integrity_bp"]), int(r_blizz["roof_integrity_bp"])])

	# 2. Hearth Thermal Comfort: Lit Sheltered Hearth (>= 18.0°C) vs Unlit Hearth (< 0.0°C) — BOTH Fixed-Point AND Live C++ MatterSim!
	var lit_indoor_dc := int(r_blizz["indoor_temp_dc"])
	var comfort_lit := int(r_blizz["comfort_score"])

	# Extinguish hearth during the same -12.0°C blizzard -> drops below freezing (< 0°C) & lowers comfort!
	sim.set_hearth_lit(0, est_id, false)
	var t_cold := sim.tick_weekly(est_id, wsim)
	var r_cold: Dictionary = t_cold["report"]
	var unlit_indoor_dc := int(r_cold["indoor_temp_dc"])
	var comfort_unlit := int(r_cold["comfort_score"])

	# Live C++ MatterSim thermal chamber probe under the exact same WeatherClimateSim winter blizzard!
	var m_lit := ManorEstateSim.run_hearth_thermal_matter_probe(wsim, true, true)
	var m_unlit := ManorEstateSim.run_hearth_thermal_matter_probe(wsim, false, true)

	_check(lit_indoor_dc >= 180 and unlit_indoor_dc < 0 and comfort_unlit < comfort_lit \
			and ("neglect_warning" in (r_cold["notices_emitted"] as Array)) \
			and bool(m_lit["ok"]) and bool(m_unlit["ok"]) \
			and int(m_lit["indoor_temp_dc"]) >= 180 and int(m_lit["sheltered_fire_cells"]) > 0 \
			and int(m_unlit["indoor_temp_dc"]) < 0,
		"G4.2: Sheltered lit hearth stays warm (>= 18°C) while unlit hearth freezes (< 0°C) in BOTH fixed-point sim & live C++ MatterSim",
		"sim_lit=%.1f°C sim_unlit=%.1f°C | matter_lit=%.1f°C (fire=%d) matter_unlit=%.1f°C" % [
			float(lit_indoor_dc) / 10.0, float(unlit_indoor_dc) / 10.0,
			float(int(m_lit["indoor_temp_dc"])) / 10.0, int(m_lit["sheltered_fire_cells"]),
			float(int(m_unlit["indoor_temp_dc"])) / 10.0])

	# 3. Repair woodwork/masonry -> restores roof integrity to 100%, relights hearth & restores tenant rent yield!
	var rent_damaged := int(r_cold["collected_rent_cp"])
	sim.submit_command(0, &"estate_stoke_hearth", {"estate_id": est_id, "firewood_units": 25}, ledger)
	var rep_r := sim.submit_command(0, &"estate_repair_structure", {
		"estate_id": est_id,
		"timber_units": 8,
		"stone_units": 4,
	}, ledger)
	# Tick one winter week in calm clear frost to verify restored roof integrity lifts tenant rent yield!
	wsim.set_weather_override("clear", "Winter", 12, 50, 180, -30, 0, 800, 0)
	var t_rep := sim.tick_weekly(est_id, wsim)
	var r_rep: Dictionary = t_rep["report"]

	_check(bool(rep_r["ok"]) and int(rep_r["roof_integrity_bp"]) == 10000 and int(rep_r["masonry_integrity_bp"]) == 10000 \
			and int(rep_r["delivery_fee_cp"]) == 21 \
			and int(r_rep["collected_rent_cp"]) > rent_damaged and int(r_rep["indoor_temp_dc"]) >= 180,
		"G4.3: Woodwork/masonry repair restores 100%% roof & masonry integrity (with Groom fee discount) & restores tenant rent yield",
		"rent_damaged=%d -> rent_repaired=%d cp delivery_fee=%d cp indoor=%.1f°C" % [
			rent_damaged, int(r_rep["collected_rent_cp"]), int(rep_r["delivery_fee_cp"]), float(int(r_rep["indoor_temp_dc"])) / 10.0])

	_digest_parts.append([
		"g4_thermal",
		lit_indoor_dc,
		unlit_indoor_dc,
		int(m_lit["indoor_temp_dc"]),
		int(m_unlit["indoor_temp_dc"]),
		rent_damaged,
		int(r_rep["collected_rent_cp"]),
	])


# ===================================================================== Gate G5: Strict 2P Co-op Key Permissions & PlayerSlots Isolation

func _gate_g5_2p_coop_key_permissions_and_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Key Permissions (NONE -> GUEST -> CO_STEWARD vs OWNER) & PlayerSlots Isolation")
	var ch := _make_live_chronicle(97)
	var sim := ManorEstateSim.new(WORLD_SEED + 53, 7200, 117)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 53, 117, 7200)
	ledger.join_player(0, 94001, "Owner Gareth", "Oakhaven", "hearthfolk", 4000)
	ledger.join_player(1, 94002, "Coop Partner Lyra", "Oakhaven", "hearthfolk", 2000)
	sim.join_slot(0, 94001, "Owner Gareth", 4000, "hearthfolk")
	sim.join_slot(1, 94002, "Coop Partner Lyra", 2000, "hearthfolk")

	var p_res := sim.submit_command(0, &"estate_purchase_deed", {"tier_id": "town_merchant_house", "settlement_index": 0, "estate_name": "Gareth's Townhouse"}, ledger)
	var est_id := int(p_res["estate_id"])
	var f1 := ledger.submit_command(1, "forge_item", _heirloom_blade_spec())
	var s1_blade := int(f1["item_id"])

	# 1. Default PERM_NONE: Slot 1 DENIED rest, furnish, repair, mount & deed sale (`access_denied`)!
	var d_rest := sim.use_hearth_or_rest(1, est_id)
	var d_furn := sim.submit_command(1, &"estate_assign_room", {"estate_id": est_id, "room_slot_index": 0, "room_archetype": "hearth_hall"}, ledger)
	var d_mnt := sim.submit_command(1, &"estate_mount_heirloom", {"estate_id": est_id, "item_id": s1_blade, "rack_slot": "hall_1"}, ledger)
	var d_sell := sim.submit_command(1, &"estate_sell_deed", {"estate_id": est_id}, ledger)
	_check(String(d_rest.get("error", "")) == "access_denied" \
			and String(d_furn.get("error", "")) == "access_denied" \
			and String(d_mnt.get("error", "")) == "access_denied" \
			and String(d_sell.get("error", "")) == "access_denied",
		"G5.1: Slot 1 strictly DENIED rest, furnish, vault mount & deed sale before key grant (access_denied)",
		"rest=%s furnish=%s mount=%s sell=%s" % [d_rest["error"], d_furn["error"], d_mnt["error"], d_sell["error"]])

	# 2. Slot 0 grants GUEST key -> Slot 1 allowed rest/hearth ONLY; STILL denied furnish, repair & mount!
	var g_guest := sim.submit_command(0, &"estate_set_key_permission", {
		"estate_id": est_id,
		"target_slot": 1,
		"permission_level": ManorEstateSim.PERM_GUEST,
	})
	var ok_rest := sim.use_hearth_or_rest(1, est_id)
	var no_furn := sim.submit_command(1, &"estate_assign_room", {"estate_id": est_id, "room_slot_index": 0, "room_archetype": "hearth_hall"}, ledger)
	var no_rep := sim.submit_command(1, &"estate_repair_structure", {"estate_id": est_id, "timber_units": 2, "stone_units": 1}, ledger)
	var no_mnt := sim.submit_command(1, &"estate_mount_heirloom", {"estate_id": est_id, "item_id": s1_blade, "rack_slot": "hall_1"}, ledger)
	_check(bool(g_guest["ok"]) and bool(ok_rest["ok"]) and String(ok_rest["permission"]) == "GUEST" \
			and String(no_furn.get("error", "")) == "access_denied" \
			and String(no_rep.get("error", "")) == "access_denied" \
			and String(no_mnt.get("error", "")) == "access_denied",
		"G5.2: Under GUEST key, Slot 1 rests warmly at hearth while furnish, repair & mount remain strictly denied",
		"rest_bonus=%d bp furnish=%s repair=%s" % [int(ok_rest["rest_bonus_bp"]), no_furn["error"], no_rep["error"]])

	# 3. Slot 0 promotes Slot 1 to CO_STEWARD -> Slot 1 allowed furnish, repair & mount, STILL DENIED deed sale & key grant (`owner_only_action`)!
	var g_cos := sim.submit_command(0, &"estate_set_key_permission", {
		"estate_id": est_id,
		"target_slot": 1,
		"permission_level": ManorEstateSim.PERM_CO_STEWARD,
	})
	var ok_furn := sim.submit_command(1, &"estate_assign_room", {"estate_id": est_id, "room_slot_index": 0, "room_archetype": "hearth_hall"}, ledger)
	var ok_rep := sim.submit_command(1, &"estate_repair_structure", {"estate_id": est_id, "timber_units": 1, "stone_units": 1}, ledger)
	var ok_mnt := sim.submit_command(1, &"estate_mount_heirloom", {"estate_id": est_id, "item_id": s1_blade, "rack_slot": "hall_1"}, ledger)
	var no_sell := sim.submit_command(1, &"estate_sell_deed", {"estate_id": est_id}, ledger)
	var no_perm := sim.submit_command(1, &"estate_set_key_permission", {"estate_id": est_id, "target_slot": 0, "permission_level": ManorEstateSim.PERM_NONE})
	_check(bool(g_cos["ok"]) and bool(ok_furn["ok"]) and bool(ok_rep["ok"]) and bool(ok_mnt["ok"]) \
			and String(no_sell.get("error", "")) == "owner_only_action" \
			and String(no_perm.get("error", "")) == "owner_only_action" \
			and (not bool(sim.get_estate(est_id)["sold"])),
		"G5.3: Under CO_STEWARD key, Slot 1 furnishes, repairs & mounts heirlooms, but deed sale & key revocation remain owner_only_action",
		"sell_err=%s perm_err=%s" % [no_sell["error"], no_perm["error"]])

	_digest_parts.append(["g5_2p_keys", sim.state_hash().substr(0, 16), int(ok_rest["rest_bonus_bp"])])


# ===================================================================== Gate G6: Lossless $i64 Format-3 .rlmsav + Static Hygiene Scan

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 Export/Import, SaveGame Format-3 .rlmsav (ECON + LDGR) Tamper Rejection & Static Hygiene")
	var ch := _make_live_chronicle(97)
	var sim := ManorEstateSim.new(WORLD_SEED + 71, 8640, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 71, 118, 8640)
	ledger.join_player(0, 95001, "Countess Rowan", "Oakhaven", "imperial", 5000)
	ledger.join_player(1, 95002, "Steward Owen", "Oakhaven", "hearthfolk", 1500)
	sim.join_slot(0, 95001, "Countess Rowan", 5000, "imperial")
	sim.join_slot(1, 95002, "Steward Owen", 1500, "hearthfolk")

	var p_res := sim.submit_command(0, &"estate_purchase_deed", {"tier_id": "hilltop_lord_manor", "settlement_index": 0, "estate_name": "Rowan Crest Manor"}, ledger)
	var est_id := int(p_res["estate_id"])
	var deed_id := int(p_res["deed_title_id"])
	sim.submit_command(0, &"estate_assign_room", {"estate_id": est_id, "room_slot_index": 0, "room_archetype": "hearth_hall"}, ledger)
	sim.submit_command(0, &"estate_assign_room", {"estate_id": est_id, "room_slot_index": 1, "room_archetype": "armoury_gallery"}, ledger)
	var h_stw := sim.submit_command(0, &"estate_hire_retainer", {"estate_id": est_id, "role": "steward"}, ledger)
	var ret_id := int(h_stw["retainer_id"])
	sim.submit_command(0, &"estate_set_key_permission", {"estate_id": est_id, "target_slot": 1, "permission_level": ManorEstateSim.PERM_CO_STEWARD})

	# Mount a real promoted $i64 heirloom & keep a second blade in player inventory so BOTH ECON vault & LDGR are verified!
	var f_mounted := ledger.submit_command(0, "forge_item", _heirloom_blade_spec())
	var f_carried := ledger.submit_command(0, "forge_item", _heirloom_blade_spec())
	var mounted_id := int(f_mounted["item_id"])
	var carried_id := int(f_carried["item_id"])
	ledger.submit_command(0, "record_slay", {"item_id": mounted_id, "victim_name": "Barrow King"})
	sim.submit_command(0, &"estate_mount_heirloom", {"estate_id": est_id, "item_id": mounted_id, "rack_slot": "trophy_plinth"}, ledger)

	var wsim := WeatherClimateSim.new(8821, "temperate_meadow", 720, true)
	wsim.set_weather_override("clear", "Autumn", 14, 70, 210, 130, 0, 800, 0)
	sim.tick_weekly(est_id, wsim)

	# 1. Direct export_state_dict() / import_state_dict() lossless $i64 JSON round-trip!
	var orig_hash := sim.state_hash()
	var json_str := RealmRng.canonical_json(sim.export_state_dict(), false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := ManorEstateSim.new()
	var imp_r := sim_json.import_state_dict(parsed.get("value", {}))
	_check(bool(parsed["ok"]) and bool(imp_r["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 71 \
			and sim_json.estates.has(est_id) and sim_json.retainers.has(ret_id) \
			and int(sim_json.get_estate(est_id)["deed_title_id"]) == deed_id \
			and sim_json.get_key_permission(1, est_id) == ManorEstateSim.PERM_CO_STEWARD,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + post-restore heirloom unmount + corrupt magic/CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "manor_estates_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_manor_estates_test.rlmsav")
	if tmp_path == "realmgdx_manor_estates_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://manor_estates_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 71, 118, 8640)
	var unp := ManorEstateSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: ManorEstateSim = unp.get("sim", null)
	var carried_rt: ItemModel = restored_ledger.get_item(0, carried_id)
	var unmnt_rt := sim_rt.submit_command(0, &"estate_unmount_heirloom", {"estate_id": est_id, "item_id": mounted_id}, restored_ledger) if sim_rt != null else {"ok": false}
	var mounted_returned: ItemModel = restored_ledger.get_item(0, mounted_id)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := ManorEstateSim.unpack_format3_envelope(bad_magic)
	var r_bc := ManorEstateSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and carried_rt != null and carried_rt.item_id == carried_id \
		and bool(unmnt_rt["ok"]) and mounted_returned != null and mounted_returned.item_id == mounted_id and mounted_returned.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + post-restore unmount + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/livelihoods/estates/**!
	var files := _list_gd_files("res://livelihoods/estates")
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
		RealmRng.to_hex64(mounted_id),
		RealmRng.to_hex64(carried_id),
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
