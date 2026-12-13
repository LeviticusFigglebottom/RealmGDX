extends SceneTree
## Integrated Headless Gate Suite for Mercenary Companies, Standing Armies, Banner Regiments &
## Warband Supply Logistics (`game/combat/mercenaries/`) for REALM: Living World (`RealmGDX`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://combat/mercenaries/tests/test_mercenaries_integrated.gd

const VOX := 1.0 / 16.0
const LOT_MARGIN := 10
const WORLD_SEED := 6464646464646464  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX MERCENARY COMPANIES & WARBAND LOGISTICS INTEGRATED GATE SUITE ===")

	MercenaryCompanySim.ensure_commands_registered()

	_gate_m1_commands_and_16_camp_voxel_builds()
	_gate_m2_chronicle_anchoring_and_heraldry_rot()
	_gate_m3_slot0_victory_winter_battle_and_siege_arc()
	_gate_m4_mutiny_turncoat_and_2p_isolation()
	_gate_m5_format3_save_i64_and_tamper_rejection()
	_gate_m6_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== MERCENARIES GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate M1: 5 CommandOps & 4x4=16 Military Camp Voxel Dioramas

func _gate_m1_commands_and_16_camp_voxel_builds() -> void:
	print("\n[Gate M1] 5 Slot-Scoped CommandOps & 4 Military Camp Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in MercenaryCompanySim.MERC_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	_check(cmds_ok and MercenaryCompanySim.MERC_COMMANDS.size() == 5,
		"M1.1: All 5 slot-scoped Mercenary CommandOps registered cleanly",
		"ops=%d" % MercenaryCompanySim.MERC_COMMANDS.size())

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var hero_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 900101, "imperial", {
		"entity_kind": "free_company",
		"entity_name": "The Iron Pike of Morunias",
		"division": "chevron",
		"field_primary": "gules",
		"field_secondary": "or",
		"charge": "lion",
		"charge_tincture": "sable",
		"banner_shape": "swallowtail",
	})

	for i in MercCampVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = MercCampVoxelBuilder.ALL_DIORAMAS[i]
		var hashes := {}
		var counts := {}
		var flt_sum := 0
		var ovf_sum := 0
		var mesh_ok := true
		var pal_ok := true
		var cloth_ok := true
		var fac_ok := true
		var p_sz := 0

		for fac: Vector3i in facings:
			total_builds += 1
			var plan := MercCampVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 6100 + i * 41,
				"facing": fac,
				"arms": hero_arms,
			})
			var pad := _make_padded_volume(plan["lot_size"], MercCampVoxelBuilder.GROUND_PAD_DEPTH)
			var res := MercCampVoxelBuilder.build(plan, pad["vol"], pad["origin"])

			var flt := _check_floating(res)
			var ovf := _check_lot_overflow(res)
			var msh := _check_mesh(res)
			var paud: Dictionary = res["palette_audit"]
			flt_sum += int(flt["floating"])
			ovf_sum += int(ovf["outside"])
			if not bool(msh["ok"]):
				mesh_ok = false
			p_sz = int(res["palette_size"])
			max_pal = maxi(max_pal, p_sz)
			if p_sz >= 255:
				pal_ok = false
			if not bool(paud["ok"]) or int(paud["sway_violations"]) != 0 or int(paud["glow_violations"]) != 0 or int(paud["surface_violations"]) != 0:
				cloth_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["m1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := MercCampVoxelBuilder.plan_for({"diorama_id": did, "seed": 6100 + i * 41, "arms": hero_arms})
		var pad_a := _make_padded_volume(p_a["lot_size"], MercCampVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := MercCampVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], MercCampVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := MercCampVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and cloth_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "M1 4-way %-30s" % did, "flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 cloth_ok=%s det=%s" % [
			flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(cloth_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255, "M1 Total 4x4=16 camp builds verified",
		"builds=%d max_pal=%d/255" % [total_builds, max_pal])

	# Negative Controls: injected floater, lot overflow, and forged swaying/glowing cloth MUST be caught!
	var nc_p := MercCampVoxelBuilder.plan_for({"diorama_id": &"free_company_command_pavilion", "seed": 6199, "arms": hero_arms})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], MercCampVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := MercCampVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var stone_id: int = (nc_res["palette"] as VoxelPalette).groups[&"stone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]
	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 8, nc_o.y + 72, nc_o.z + 8, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "M1 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 4, nc_o.y + 6, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "M1 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := MercCampVoxelBuilder.make_camp_palette()
	var bad_entries: Array = bad_pal.get("_entries")
	var canvas_id: int = int((bad_pal.groups[&"canvas"] as Array)[0])
	bad_entries[canvas_id] = [(bad_entries[canvas_id] as Array)[0], 0.45, true, VoxelPalette.Surface.CLOTH]
	var bad_paud := MercCampVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_paud["ok"])) and int(bad_paud["sway_violations"]) == 1 and int(bad_paud["glow_violations"]) == 1,
		"M1 NegControl: STYLE_RULES §3.4 swaying/glowing cloth audit violation caught",
		"sway_bad=%d glow_bad=%d" % [int(bad_paud["sway_violations"]), int(bad_paud["glow_violations"])])


# ===================================================================== Gate M2: Live C++ Chronicle & 100% Rule-of-Tincture Heraldry

func _make_live_chronicle() -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 11, DataRoot.schema_path(), {"world.size": "small"}))
	if ok:
		ch.call(&"advance_days", 25)
	return ch


func _gate_m2_chronicle_anchoring_and_heraldry_rot() -> void:
	print("\n[Gate M2] Live C++ Chronicle War-Contract Anchoring & 100% Rule-of-Tincture HeraldryGenerator Banners")
	var ch := _make_live_chronicle()
	var sim := MercenaryCompanySim.new(WORLD_SEED, 2880)
	var nf := NoticeFeed.new(true)
	sim.attach_subsystems(nf)
	sim.join_slot(0, 71001, "Captain Aldric", 9000)
	sim.join_slot(1, 71002, "Captain Corvus", 9000)

	var sync_res := sim.sync_from_chronicle(ch)
	var all_cons := sim.list_contracts("open")
	var seen_types := {}
	var all_i64_ok := true
	for c: Dictionary in all_cons:
		seen_types[String(c["contract_type"])] = true
		if int(c["contract_id"]) <= RealmRng.MAX_JSON_SAFE_INT:
			all_i64_ok = false
	_check(bool(sync_res["ok"]) and bool(sync_res["chronicle_bound"]) \
			and int(sync_res["realm_count"]) >= 2 and all_cons.size() >= 8 \
			and seen_types.size() == 4 and all_i64_ok,
		"M2.1: Live C++ Chronicle synced realms/settlements & generated all 4 contract types with $i64 IDs",
		"realms=%d setls=%d contracts=%d types=%d/4" % [
			int(sync_res["realm_count"]), int(sync_res["settlement_count"]), all_cons.size(), seen_types.size()])

	# Charter 4 distinct Free Companies across different cultures and verify 100% Rule-of-Tincture & distinct shield PNG hashes!
	var charter_specs := [
		[0, "The Iron Pike of Morunias", "imperial"],
		[0, "The Gilded Halberdiers", "hearthfolk"],
		[1, "The Black Ravens", "fjordfolk"],
		[1, "The Red Wyvern Guard", "clanfolk"],
	]
	var rot_pass := 0
	var shield_hashes := {}
	for row: Array in charter_specs:
		var cr := sim.submit_command(int(row[0]), &"merc_charter_company", {
			"company_name": String(row[1]),
			"culture_id": String(row[2]),
			"pikemen": 10,
			"crossbowmen": 6,
			"heavy_lancers": 4,
			"sappers": 4,
		})
		if bool(cr.get("ok", false)):
			var comp: Dictionary = cr["company"]
			var arms: Dictionary = comp["arms"]
			var val := HeraldryGenerator.validate_arms(arms)
			if bool(val["rule_of_tincture_ok"]) and int(comp["company_id"]) > RealmRng.MAX_JSON_SAFE_INT:
				rot_pass += 1
			var sh_bundle := HeraldryGenerator.render_shield_bundle(arms, 64, 76, false)
			shield_hashes[String(sh_bundle["sha256"])] = true
			_digest_parts.append(["m2_arms_%s" % String(row[1]), String(arms["blazon"]), String(sh_bundle["sha256"])])

	_check(rot_pass == 4 and shield_hashes.size() == 4,
		"M2.2: All 4 chartered Free Companies pass 100% Rule-of-Tincture & render distinct deterministic banners",
		"rot=%d/4 unique_shields=%d/4" % [rot_pass, shield_hashes.size()])


# ===================================================================== Gate M3: Full Slot 0 Victory Campaign Arc

func _gate_m3_slot0_victory_winter_battle_and_siege_arc() -> void:
	print("\n[Gate M3] Slot 0 Victory Campaign: Winter Resupply (WeatherClimateSim), WarbandBattle, Promotion & Siege")
	var ch := _make_live_chronicle()
	var sim := MercenaryCompanySim.new(WORLD_SEED + 1, 2880)
	var nf := NoticeFeed.new(true)
	var wsim := WeatherClimateSim.new(WORLD_SEED + 1, "alpine", 270 * WeatherClimateSim.TICKS_PER_DAY + 720, true)
	wsim.set_weather_override("blizzard", "Winter", 12, 260, 315, -135, 9600, 24, 0)
	var dsim := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, WORLD_SEED + 1, null, nf)
	var wb := WarbandBattle.new(WORLD_SEED + 1)
	wb.attach_notice_feed(nf)
	var csim := CaravanRouteSim.new(WORLD_SEED + 1, 2880)
	csim.sync_from_chronicle(ch)

	# Build a real M8EconomySiege instance so siege_assault bombards actual walls!
	var ws := WorldSilhouettes.new(WORLD_SEED + 1)
	ws.seed_from_chronicle(ch)
	var esiege := M8EconomySiege.new(ws, WORLD_SEED + 1)
	esiege.attach_notice_feed(nf)

	sim.attach_subsystems(nf, wsim, dsim, wb, esiege, csim)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 81001, "Captain Aldric", 8000)

	# 1. Charter Slot 0's Free Company
	var ch0 := sim.submit_command(0, &"merc_charter_company", {
		"company_name": "The Iron Pike of Morunias",
		"culture_id": "imperial",
		"pikemen": 14,
		"crossbowmen": 10,
		"heavy_lancers": 6,
		"sappers": 6,
		"initial_ration_days": 5,
		"arms_options": {
			"division": "chevron",
			"field_primary": "gules",
			"field_secondary": "or",
			"charge": "lion",
			"charge_tincture": "sable",
		},
	})
	var comp0_id := int(ch0["company_id"])
	var daily_rat := int((ch0["company"] as Dictionary)["daily_rations"])

	# 2. Pick a live Chronicle `pitched_battle` contract and sign it
	var pitched_cid := 0
	var siege_cid := 0
	for c: Dictionary in sim.list_contracts("open"):
		if String(c["contract_type"]) == "pitched_battle" and pitched_cid == 0:
			pitched_cid = int(c["contract_id"])
		elif String(c["contract_type"]) == "siege_assault" and siege_cid == 0:
			siege_cid = int(c["contract_id"])

	var sign0 := sim.submit_command(0, &"merc_sign_contract", {"company_id": comp0_id, "contract_id": pitched_cid})
	_check(bool(sign0["ok"]) and int(sign0["advance_retainer_cp"]) > 0,
		"M3.1: Slot 0 signed live Chronicle pitched_battle contract",
		"employer=%s vs %s retainer=%dcp" % [String(sign0["employer_realm_name"]), String(sign0["enemy_realm_name"]), int(sign0["retainer_cp"])])

	# 3. March 3 days through WeatherClimateSim Winter Blizzard WITH ration resupply + medical field hospital supplies!
	var march0 := sim.submit_command(0, &"merc_march_resupply", {
		"company_id": comp0_id,
		"days": 3,
		"buy_rations": daily_rat * 6,
		"medical_supplies": true,
		"pay_wages": true,
	})
	var expected_winter_burn := daily_rat * 2 * 3  # 2x winter blizzard burn!
	var m3_winter_ok := bool(march0["ok"]) \
		and String(march0["weather_state"]) == "blizzard" \
		and String(march0["season"]) == "Winter" \
		and int(march0["ration_mult_bp"]) == 20000 \
		and int(march0["rations_consumed"]) == expected_winter_burn \
		and (not bool(march0["camp_pox_active"])) \
		and (not bool(march0["mutiny_triggered"])) \
		and int(march0["supply_convoy_id"]) > RealmRng.MAX_JSON_SAFE_INT
	_check(m3_winter_ok,
		"M3.2: Winter Blizzard doubles ration burn (2x); resupply + medical supplies prevent camp_pox & dispatch baggage convoy",
		"burn=%d/%d mult=%dbp pox=%s convoy_i64=%s" % [
			int(march0["rations_consumed"]), expected_winter_burn, int(march0["ration_mult_bp"]),
			str(march0["camp_pox_active"]), str(int(march0["supply_convoy_id"]) > RealmRng.MAX_JSON_SAFE_INT)])

	# 4. Fight WarbandBattle-coupled pitched engagement using FLANK order -> victory + veterancy promotion!
	var bat0 := sim.submit_command(0, &"merc_fight_engagement", {
		"company_id": comp0_id,
		"tactical_order": "FLANK",
	})
	var comp0_post_bat := sim.get_company(comp0_id)
	_check(bool(bat0["ok"]) and bool(bat0["won"]) and bool(bat0["promoted"]) \
			and int(comp0_post_bat["veterancy_tier"]) >= 1 \
			and int(bat0["spoils_awarded_cp"]) > 0,
		"M3.3: WarbandBattle-coupled pitched battle won -> veterancy promoted & spoils awarded",
		"outcome=%s tier=%d(%s) xp=%d spoils=%dcp" % [
			String(bat0["warband_outcome"]), int(comp0_post_bat["veterancy_tier"]),
			String(comp0_post_bat["veterancy_label"]), int(comp0_post_bat["veterancy_xp"]), int(bat0["spoils_awarded_cp"])])

	# 5. Collect retainer & victory spoils via `merc_pay_and_collect` -> treasury rises & contract completes!
	var treas_pre := int(sim.get_slot_state(0)["treasury_cp"])
	var col0 := sim.submit_command(0, &"merc_pay_and_collect", {"company_id": comp0_id, "action": "settle_all"})
	var treas_post := int(sim.get_slot_state(0)["treasury_cp"])
	var tsid0 := int(sim.get_contract(pitched_cid)["target_settlement_id"])
	var digest0 := nf.pop_arrival_digest(0, tsid0, 10)
	var toasts0 := nf.get_toasts(0)
	var pending0 := nf.get_pending_toasts(0)
	var all_n0: Array = []
	all_n0.append_array(toasts0)
	all_n0.append_array(pending0)
	all_n0.append_array(digest0)
	var saw_battle_glory := false
	var saw_promotion := false
	for t: Dictionary in all_n0:
		var ek := String(t.get("entry_key", ""))
		if ek == "event.Battle" or ek == "deed.Defeat":
			saw_battle_glory = true
		if ek == "event.TechniqueLearned" or String(t.get("text", "")).contains("promoted to"):
			saw_promotion = true
	_check(bool(col0["ok"]) and bool(col0["contract_completed"]) \
			and treas_post > treas_pre + 800 \
			and int(sim.get_slot_state(0)["contracts_completed"]) == 1 \
			and saw_battle_glory and saw_promotion,
		"M3.4: Retainer & victory spoils collected, contract completed & NoticeFeed glory/promotion surfaced",
		"treasury=%d->%d (+%dcp) toasts=%d digest=%d" % [treas_pre, treas_post, treas_post - treas_pre, toasts0.size(), digest0.size()])

	# 6. Sign & execute a `siege_assault` contract to verify M8EconomySiege sapper synergy!
	var sign_siege := sim.submit_command(0, &"merc_sign_contract", {"company_id": comp0_id, "contract_id": siege_cid})
	var bat_siege := sim.submit_command(0, &"merc_fight_engagement", {"company_id": comp0_id, "tactical_order": "FLANK"})
	var comp0_end := sim.get_company(comp0_id)
	_check(bool(sign_siege["ok"]) and bool(bat_siege["ok"]) and bool(bat_siege["won"]) and int(comp0_end["veterancy_tier"]) >= 2,
		"M3.5: Siege assault contract executed cleanly -> Seasoned Veterans tier reached",
		"tier=%d(%s) xp=%d" % [int(comp0_end["veterancy_tier"]), String(comp0_end["veterancy_label"]), int(comp0_end["veterancy_xp"])])

	_digest_parts.append([
		"m3_victory", treas_post, int(comp0_end["veterancy_xp"]), int(comp0_end["morale_bp"]),
		String(bat0["warband_battle_hash"]), RealmRng.to_hex64(comp0_id)
	])


# ===================================================================== Gate M4: Mutiny/Desertion, Turncoat Bribe & Strict 2P Isolation

func _gate_m4_mutiny_turncoat_and_2p_isolation() -> void:
	print("\n[Gate M4] Mutiny/Desertion Negative Control, Loyal vs Turncoat Bribe & Strict 2-Player Isolation")
	var ch := _make_live_chronicle()
	var sim := MercenaryCompanySim.new(WORLD_SEED + 2, 4320)
	var nf := NoticeFeed.new(true)
	var wsim := WeatherClimateSim.new(WORLD_SEED + 2, "tundra", 280 * WeatherClimateSim.TICKS_PER_DAY + 720, true)
	wsim.set_weather_override("blizzard", "Winter", 12, 270, 300, -150, 9600, 20, 0)
	var dsim := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, WORLD_SEED + 2, null, nf)
	var wb := WarbandBattle.new(WORLD_SEED + 2)
	wb.attach_notice_feed(nf)

	sim.attach_subsystems(nf, wsim, dsim, wb)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 91001, "Captain Aldric", 8500)
	sim.join_slot(1, 91002, "Captain Corvus", 8500)

	# Slot 0 charters well-supplied Iron Pike; Slot 1 charters starving/unpaid Black Ravens + secondary Grey Wolves
	var c0 := sim.submit_command(0, &"merc_charter_company", {
		"company_name": "The Iron Pike of Morunias",
		"culture_id": "imperial",
		"pikemen": 12, "crossbowmen": 8, "heavy_lancers": 4, "sappers": 4,
		"initial_ration_days": 8,
	})
	var c1 := sim.submit_command(1, &"merc_charter_company", {
		"company_name": "The Black Ravens",
		"culture_id": "fjordfolk",
		"pikemen": 10, "crossbowmen": 6, "heavy_lancers": 4, "sappers": 2,
		"initial_ration_days": 1,
	})
	var c1_turncoat := sim.submit_command(1, &"merc_charter_company", {
		"company_name": "The Grey Wolves",
		"culture_id": "clanfolk",
		"pikemen": 8, "crossbowmen": 6, "heavy_lancers": 2, "sappers": 2,
		"initial_ration_days": 2,
	})
	var id0 := int(c0["company_id"])
	var id1 := int(c1["company_id"])
	var id1_tc := int(c1_turncoat["company_id"])

	var open_cons := sim.list_contracts("open")
	var con0_id := int(open_cons[0]["contract_id"])
	var con1_id := int(open_cons[1]["contract_id"])
	var con2_id := int(open_cons[2]["contract_id"])

	sim.submit_command(0, &"merc_sign_contract", {"company_id": id0, "contract_id": con0_id})
	sim.submit_command(1, &"merc_sign_contract", {"company_id": id1, "contract_id": con1_id})
	sim.submit_command(1, &"merc_sign_contract", {"company_id": id1_tc, "contract_id": con2_id})

	# 1. Strict 2-Player Isolation: Slot 1 CANNOT command, resupply, fight, or collect on Slot 0's company!
	var x_resupply := sim.submit_command(1, &"merc_march_resupply", {"company_id": id0, "days": 1})
	var x_fight := sim.submit_command(1, &"merc_fight_engagement", {"company_id": id0, "tactical_order": "HOLD"})
	var x_pay := sim.submit_command(1, &"merc_pay_and_collect", {"company_id": id0, "action": "settle_all"})
	var iso_ok := (not bool(x_resupply["ok"])) and String(x_resupply["error"]) == "not_company_captain" \
		and (not bool(x_fight["ok"])) and String(x_fight["error"]) == "not_company_captain" \
		and (not bool(x_pay["ok"])) and String(x_pay["error"]) == "not_company_captain"
	_check(iso_ok, "M4.1: Strict 2-player isolation blocks Slot 1 from commanding Slot 0's Free Company",
		"errs=[%s,%s,%s]" % [String(x_resupply["error"]), String(x_fight["error"]), String(x_pay["error"])])

	# 2. Negative Control — Mutiny / Desertion: Slot 1 marches through winter blizzard with NO resupply & skips payroll!
	var skip1 := sim.submit_command(1, &"merc_pay_and_collect", {"company_id": id1, "action": "skip_payroll"})
	var starve1 := sim.submit_command(1, &"merc_march_resupply", {
		"company_id": id1,
		"days": 4,
		"buy_rations": 0,
		"medical_supplies": false,
		"pay_wages": false,
	})
	var comp1_after := sim.get_company(id1)
	var con1_after := sim.get_contract(con1_id)
	var d1_state := dsim.state_of(1)
	var d0_state := dsim.state_of(0)
	var post_mutiny_cmd := sim.submit_command(1, &"merc_fight_engagement", {"company_id": id1, "tactical_order": "CHARGE"})
	var s1_toasts := nf.get_toasts(1)
	var saw_mutiny_notice := false
	for t: Dictionary in s1_toasts:
		if String(t.get("entry_key", "")) in ["event.ArmyDisbanded", "event.Revolt", "deed.Betray"]:
			saw_mutiny_notice = true
			break

	var mutiny_ok := bool(skip1["ok"]) and bool(starve1["ok"]) \
		and bool(comp1_after["company_mutinied"]) and bool(comp1_after["deserted"]) \
		and String(comp1_after["allegiance"]) == "brigand" \
		and int(comp1_after["rations_units"]) == 0 \
		and bool(comp1_after["camp_pox_active"]) \
		and (d1_state.get("diseases", {}) as Dictionary).has("camp_pox") \
		and (not (d0_state.get("diseases", {}) as Dictionary).has("camp_pox")) \
		and String(con1_after["status"]) == "voided_mutiny" \
		and saw_mutiny_notice \
		and (not bool(post_mutiny_cmd["ok"])) and String(post_mutiny_cmd["error"]) == "company_mutinied"
	_check(mutiny_ok,
		"M4.2: NegControl — Skipping payroll + 0 rations triggers camp_pox & Mercenary Mutiny (contract voided, NoticeFeed scandal, Slot 0 isolated)",
		"morale=%dbp status=%s allegiance=%s con=%s pox_s1=%s pox_s0=%s post_err=%s" % [
			int(comp1_after["morale_bp"]), String(comp1_after["status"]), String(comp1_after["allegiance"]),
			String(con1_after["status"]),
			str((d1_state.get("diseases", {}) as Dictionary).has("camp_pox")),
			str((d0_state.get("diseases", {}) as Dictionary).has("camp_pox")),
			String(post_mutiny_cmd["error"])])

	# 3. Negative Control — Well-Paid Loyal Veteran Rejects Turncoat Bribe (`loyal_company_refused`)!
	var rival_rid := int((sim.get_contract(con0_id))["enemy_realm_id"])
	var loyal_bribe := sim.attempt_turncoat_bribe(id0, rival_rid, 450, 1)
	var comp0_still := sim.get_company(id0)
	_check((not bool(loyal_bribe["ok"])) and (not bool(loyal_bribe["accepted"])) \
			and String(loyal_bribe["reason"]) == "loyal_company_refused" \
			and int(comp0_still["active_contract_id"]) == con0_id \
			and int(comp0_still["bribes_refused"]) == 1,
		"M4.3: NegControl — Well-paid loyal Slot 0 Free Company rejects turncoat bribe (`loyal_company_refused`)",
		"reason=%s loyalty=%dbp vs pressure=%dbp" % [
			String(loyal_bribe["reason"]), int(loyal_bribe["loyalty_score_bp"]), int(loyal_bribe["bribe_pressure_bp"])])

	# 4. Underpaid secondary company accepts turncoat bribe (`turncoat_defected`)!
	sim.submit_command(1, &"merc_pay_and_collect", {"company_id": id1_tc, "action": "skip_payroll"})
	var tc_rival_rid := int((sim.get_contract(con2_id))["enemy_realm_id"])
	var tc_bribe := sim.attempt_turncoat_bribe(id1_tc, tc_rival_rid, 950, 0)
	var comp_tc_after := sim.get_company(id1_tc)
	var con2_after := sim.get_contract(con2_id)
	_check(bool(tc_bribe["ok"]) and bool(tc_bribe["accepted"]) \
			and String(tc_bribe["reason"]) == "turncoat_defected" \
			and String(comp_tc_after["allegiance"]) == "turncoat" \
			and String(con2_after["status"]) == "betrayed_turncoat" \
			and int(sim.get_slot_state(0)["bounty_cp"]) == 0 and int(sim.get_slot_state(1)["bounty_cp"]) > 0,
		"M4.4: Underpaid company defects on turncoat bribe (`turncoat_defected`), strictly isolated to Slot 1",
		"allegiance=%s con=%s bounty(s0/s1)=%d/%d" % [
			String(comp_tc_after["allegiance"]), String(con2_after["status"]),
			int(sim.get_slot_state(0)["bounty_cp"]), int(sim.get_slot_state(1)["bounty_cp"])])

	_digest_parts.append([
		"m4_2p", int(comp0_still["morale_bp"]), int(comp1_after["morale_bp"]),
		int(sim.get_slot_state(0)["treasury_cp"]), int(sim.get_slot_state(1)["treasury_cp"]),
		int(sim.get_slot_state(1)["bounty_cp"]), String(tc_bribe["reason"])
	])


# ===================================================================== Gate M5: Lossless $i64 Serialization & Format-3 .rlmsav

func _gate_m5_format3_save_i64_and_tamper_rejection() -> void:
	print("\n[Gate M5] Lossless $i64 Persistence (export_state_dict/import_state_dict) & SaveGame Format-3 .rlmsav")
	var ch := _make_live_chronicle()
	var sim := MercenaryCompanySim.new(WORLD_SEED + 3, 5760)
	var nf := NoticeFeed.new(true)
	sim.attach_subsystems(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 95001, "Captain Aldric", 6000)
	sim.join_slot(1, 95002, "Captain Corvus", 6000)

	var c0 := sim.submit_command(0, &"merc_charter_company", {"company_name": "The Iron Pike of Morunias", "culture_id": "imperial"})
	var c1 := sim.submit_command(1, &"merc_charter_company", {"company_name": "The Gilded Halberdiers", "culture_id": "hearthfolk"})
	var id0 := int(c0["company_id"])
	var id1 := int(c1["company_id"])
	var open_cons := sim.list_contracts("open")
	sim.submit_command(0, &"merc_sign_contract", {"company_id": id0, "contract_id": int(open_cons[0]["contract_id"])})
	sim.submit_command(0, &"merc_fight_engagement", {"company_id": id0, "tactical_order": "FLANK"})

	# 1. Direct export_state_dict / import_state_dict round-trip + tamper rejection
	var snap := sim.export_state_dict(true)
	var rt_dict := MercenaryCompanySim.new(1, 0)
	var imp_ok := rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["campaign_day"] = 999999
	var imp_bad := MercenaryCompanySim.new(1, 0).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and rt_dict.state_hash() == sim.state_hash() \
			and rt_dict.world_seed == WORLD_SEED + 3 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"M5.1: export_state_dict / import_state_dict lossless round-trip + checksum tamper rejection",
		"hash=%s tamper=%s" % [rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip (`KNOB`, `PSLT`, `PLYR`, `WARB`, `END_`) + literal $i64
	var env_res := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://mercenaries_format3_test.rlmsav"
	var fw := FileAccess.open(save_path, FileAccess.WRITE)
	fw.store_buffer(env_bytes)
	fw.close()
	var disk_bytes := FileAccess.get_file_as_bytes(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break

	var unp := MercenaryCompanySim.unpack_format3_envelope(disk_bytes)
	var sim_rt: MercenaryCompanySim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := MercenaryCompanySim.unpack_format3_envelope(bad_magic)
	var r_bc := MercenaryCompanySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null and found_i64 \
		and sim_rt.state_hash() == sim.state_hash() \
		and sim_rt.world_seed == WORLD_SEED + 3 \
		and sim_rt.companies.has(id0) and sim_rt.companies.has(id1) \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "M5.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["m5_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(id0), RealmRng.to_hex64(id1)])


# ===================================================================== Gate M6: Static Hygiene Scan

func _gate_m6_static_hygiene_scan() -> void:
	print("\n[Gate M6] Static Hygiene Scan Across game/combat/mercenaries/**")
	var files := _list_gd_files("res://combat/mercenaries")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(" + "KEY" + "_[A-Z0-9_]+|" + "MOUSE" + "_BUTTON_[A-Z0-9_]+)")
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
		"M6 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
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

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var sz := vol.get_size()
	vol.bake_sky()
	var m := vol.build_mesh(Vector2i(0, 0), Vector2i(sz.x, sz.z), VOX, Vector3.ZERO)
	return {"ok": m != null and m.get_surface_count() >= 1}
