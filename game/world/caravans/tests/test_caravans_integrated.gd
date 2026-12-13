extends SceneTree
## Integrated Headless Gate Suite for Physical Caravan Parties, Escort Contracts,
## Bandit Ambushes & Living Trade-Route Economy Coupling (`game/world/caravans/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/caravans/tests/test_caravans_integrated.gd

const VOX := 1.0 / 16.0
const LOT_MARGIN := 10
const WORLD_SEED := 4848484848484848  # > 2^51, exercises lossless $i64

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
	print("=== REALMGDX PHYSICAL CARAVANS & LIVING TRADE-ROUTE INTEGRATED GATE SUITE ===")

	CaravanRouteSim.ensure_commands_registered()

	_gate_c1_commands_and_4way_voxel_assemblies()
	await _gate_c2_rig_actor_walkability_and_collision()
	_gate_c3_chronicle_road_dispatch_and_economy_coupling()
	_gate_c4_two_player_escort_vs_raid_and_negative_controls()
	_gate_c5_weather_laager_toll_and_road_encounters()
	_gate_c6_format3_save_roundtrip_i64_and_tamper()
	_gate_c7_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== CARAVANS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate C1: CommandOps + 4x4=16 Voxel Assemblies

func _gate_c1_commands_and_4way_voxel_assemblies() -> void:
	print("\n[Gate C1] Slot-Scoped CommandOps & 4 Caravan Assemblies x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in CaravanRouteSim.CARAVAN_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	_check(cmds_ok and CaravanRouteSim.CARAVAN_COMMANDS.size() == 5,
		"C1.1: All 5 slot-scoped Caravan CommandOps registered cleanly",
		"ops=%d" % CaravanRouteSim.CARAVAN_COMMANDS.size())

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0

	for i in CaravanVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = CaravanVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := CaravanVoxelBuilder.plan_for({"assembly_id": aid, "seed": 2100 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], CaravanVoxelBuilder.GROUND_PAD_DEPTH)
			var res := CaravanVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["c1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := CaravanVoxelBuilder.plan_for({"assembly_id": aid, "seed": 2100 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], CaravanVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := CaravanVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], CaravanVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := CaravanVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "C1 4-way %-24s" % aid, "flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
			flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255, "C1 Total 4x4=16 caravan builds verified",
		"builds=%d max_pal=%d/255" % [total_builds, max_pal])

	# Negative Controls: injected floater & lot overflow MUST be caught!
	var nc_p := CaravanVoxelBuilder.plan_for({"assembly_id": &"covered_trade_wagon", "seed": 2199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], CaravanVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := CaravanVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var stone_id: int = (nc_res["palette"] as VoxelPalette).groups[&"stone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]
	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 50, nc_o.y + 52, nc_o.z + 48, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "C1 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 3, nc_o.y + 4, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "C1 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))


# ===================================================================== Gate C2: Real RigActor Collision & Walkability

func _gate_c2_rig_actor_walkability_and_collision() -> void:
	print("\n[Gate C2] Real RigActor Walkability & Collision Check Around All 4 Caravan Assemblies")
	for i in CaravanVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = CaravanVoxelBuilder.ALL_ASSEMBLIES[i]
		var plan := CaravanVoxelBuilder.plan_for({"assembly_id": aid, "seed": 3200 + i * 19})
		var pad := _make_padded_volume(plan["lot_size"], CaravanVoxelBuilder.GROUND_PAD_DEPTH)
		var res := CaravanVoxelBuilder.build(plan, pad["vol"], pad["origin"])
		var wps: Array[Vector3i] = res["walk_waypoints_world"]
		var sw: Dictionary = await _test_rig_actor_route(res, wps, true, 280)
		var ok := bool(sw["arrived"]) and int(sw["falls"]) == 0 and int(sw["missing_cols"]) == 0
		_check(ok, "C2 RigActor %-24s" % aid, "arrived=%s dist=%.2fm falls=%d cov=%d/%d" % [
			str(sw["arrived"]), float(sw["dist_m"]), int(sw["falls"]),
			int(sw["cols_tested"]) - int(sw["missing_cols"]), int(sw["cols_tested"])])
		_digest_parts.append(["c2_walk_%s" % aid, bool(sw["arrived"]), int(sw["falls"]), int(sw["missing_cols"])])

	# Negative control: omitting collision MUST fail coverage & cause fall!
	var nc_p := CaravanVoxelBuilder.plan_for({"assembly_id": &"roadside_camp_laager", "seed": 3299})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], CaravanVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_r := CaravanVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var sw_nc: Dictionary = await _test_rig_actor_route(nc_r, nc_r["walk_waypoints_world"], false, 90)
	_check(int(sw_nc["missing_cols"]) > 0 and int(sw_nc["falls"]) > 0,
		"C2 NegControl: omitting collision fails coverage & triggers fall",
		"missing_cols=%d falls=%d" % [int(sw_nc["missing_cols"]), int(sw_nc["falls"])])


# ===================================================================== Gate C3: Live Chronicle Road Graph & Economy Coupling

func _make_live_chronicle() -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 7, DataRoot.schema_path(), {"world.size": "small"}))
	if ok:
		ch.call(&"advance_days", 15)
	return ch


func _gate_c3_chronicle_road_dispatch_and_economy_coupling() -> void:
	print("\n[Gate C3] Live C++ Chronicle Road Graph Dispatch, Physical Movement & Economy Price Coupling")
	var ch := _make_live_chronicle()
	var sim := CaravanRouteSim.new(WORLD_SEED, 2880)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.join_slot(0, 41001, "GuildFactor_0", 400)
	sim.join_slot(1, 41002, "RoadScout_1", 400)

	var sync_res := sim.sync_from_chronicle(ch)
	var sids := CaravanRouteSim._sorted_int_keys(sim.settlements)
	_check(bool(sync_res["ok"]) and bool(sync_res["chronicle_bound"]) and sids.size() >= 3 and int(sync_res["road_edge_count"]) >= 2,
		"C3.1: Live C++ Chronicle road graph & settlement markets synced cleanly",
		"setls=%d edges=%d active_ch_caravans=%d" % [sids.size(), int(sync_res["road_edge_count"]), int(sync_res["chronicle_active_caravans_seen"])])

	var s_a := sids[0]
	var s_b := sids[1]
	var s_c := sids[2]
	# Disable random tolls/ambushes on delivery route so we test pure delivery vs pure ambush destruction cleanly
	for ek: String in sim.road_edges.keys():
		var e: Dictionary = sim.road_edges[ek]
		sim.set_road_conditions(int(e["from_id"]), int(e["to_id"]), 95, "clear", false, 0, "none")

	var pre_b_grain_bps := sim.get_good_price_bps(s_b, "grain")
	var pre_b_salt_bps := sim.get_good_price_bps(s_b, "salt")
	var pre_a_wealth := int((sim.settlements[s_a] as Dictionary)["merchant_wealth_cp"])

	# Dispatch 3 concurrent physical caravans along real Chronicle routes
	var d1 := sim.dispatch_caravan(s_a, s_b, "covered_trade_wagon", ["grain", "salt", "cloth", "ale"], 25)
	var d2 := sim.dispatch_caravan(s_a, s_c, "armoured_bullion_cart", ["iron", "spices", "tools"], 4)
	var d3 := sim.dispatch_caravan(s_b, s_c, "pack_mule_train", ["timber", "grain", "salt"], 20)
	var cid1 := int(d1["caravan_id"])
	var cid2 := int(d2["caravan_id"])
	var cid3 := int(d3["caravan_id"])

	# Force a lethal bandit ambush on undefended caravan 2's first road segment!
	var c2_edges: Array = (d2["caravan"] as Dictionary)["route_edges"]
	var c2_first_edge: Dictionary = sim.road_edges[String(c2_edges[0])]
	var pre_c_spices_bps := sim.get_good_price_bps(s_c, "spices")
	var pre_c_iron_bps := sim.get_good_price_bps(s_c, "iron")
	sim.set_road_conditions(int(c2_first_edge["from_id"]), int(c2_first_edge["to_id"]), 5, "clear", false, 0, "bandit_ambush")

	# Step tick-by-tick and verify physical progression before arrival!
	var pos0: Array = (sim.get_caravan(cid1)["world_pos_m"] as Array).duplicate()
	sim.step_ticks(2, ch)
	var c1_mid := sim.get_caravan(cid1)
	var pos1: Array = c1_mid["world_pos_m"] as Array
	var moved_ok: bool = int(c1_mid["traveled_m"]) > 0 and (pos1 != pos0 or String(c1_mid["status"]) == "delivered")
	_check(moved_ok and cid1 > RealmRng.MAX_JSON_SAFE_INT and cid2 > RealmRng.MAX_JSON_SAFE_INT,
		"C3.2: Concurrent physical caravans traverse Chronicle roads tick-by-tick with $i64 IDs",
		"cid1_traveled=%dm status=%s" % [int(c1_mid["traveled_m"]), String(c1_mid["status"])])

	# Advance until Caravan 1 delivers and Caravan 2 is destroyed by bandits
	for _step in 60:
		sim.step_ticks(2, ch)
		if String(sim.get_caravan(cid1)["status"]) == "delivered" and String(sim.get_caravan(cid2)["status"]) == "destroyed":
			break

	var c1_end := sim.get_caravan(cid1)
	var c2_end := sim.get_caravan(cid2)
	var post_b_grain_bps := sim.get_good_price_bps(s_b, "grain")
	var post_b_salt_bps := sim.get_good_price_bps(s_b, "salt")
	var post_a_wealth := int((sim.settlements[s_a] as Dictionary)["merchant_wealth_cp"])
	var post_c_spices_bps := sim.get_good_price_bps(s_c, "spices")
	var post_c_iron_bps := sim.get_good_price_bps(s_c, "iron")

	var deliv_ok := String(c1_end["status"]) == "delivered" \
		and post_b_grain_bps < pre_b_grain_bps and post_b_salt_bps < pre_b_salt_bps \
		and post_a_wealth > pre_a_wealth
	_check(deliv_ok, "C3.3: Safe caravan delivery lowers destination prices & credits merchant wealth",
		"grain_bps=%d->%d salt_bps=%d->%d wealth=%d->%d" % [
			pre_b_grain_bps, post_b_grain_bps, pre_b_salt_bps, post_b_salt_bps, pre_a_wealth, post_a_wealth])

	# Verify destroyed caravan spiked destination prices, created PoiRegistry-schema loss record & NoticeFeed rumours!
	var loss_ok := String(c2_end["status"]) == "destroyed" \
		and post_c_spices_bps > pre_c_spices_bps + 2000 \
		and post_c_iron_bps > pre_c_iron_bps + 2000 \
		and CaravanRouteSim.price_band_for_bps(post_c_spices_bps) in ["dear", "scarce"] \
		and sim.caravan_loss_records.size() >= 1
	var lrec: Dictionary = sim.caravan_loss_records[0] if not sim.caravan_loss_records.is_empty() else {}
	var poi_schema_ok := bool(lrec.get("ok", false)) \
		and int(lrec.get("caravan_id", 0)) == cid2 \
		and int(lrec.get("poi_instance_id", 0)) > RealmRng.MAX_JSON_SAFE_INT \
		and (lrec.get("cargo_rows", []) as Array).size() == 3 \
		and bool(lrec.get("chronicle_bound", false)) \
		and lrec.has("reachable_chest_ids") and lrec.has("dune_bury_depth")
	var nf_s0_digest := nf.pop_arrival_digest(0, s_c, 10)
	var nf_s0_toasts: Array = (nf._get_slot_state(0) as Dictionary).get("toasts", [])
	var nf_ok := (not nf_s0_digest.is_empty()) or (not nf_s0_toasts.is_empty())
	_check(loss_ok and poi_schema_ok and nf_ok,
		"C3.4: Destroyed caravan triggers genuine price spike, PoiRegistry loss manifest & NoticeFeed rumour",
		"spices_bps=%d->%d(%s) poi_rows=%d notices(digest=%d,toasts=%d)" % [
			pre_c_spices_bps, post_c_spices_bps, CaravanRouteSim.price_band_for_bps(post_c_spices_bps),
			(lrec.get("cargo_rows", []) as Array).size(), nf_s0_digest.size(), nf_s0_toasts.size()])

	_digest_parts.append(["c3_econ", post_b_grain_bps, post_b_salt_bps, post_a_wealth, post_c_spices_bps, post_c_iron_bps, RealmRng.to_hex64(cid1), RealmRng.to_hex64(cid3)])


# ===================================================================== Gate C4: 2-Player Isolated Escort vs Raid + Negative Controls

func _gate_c4_two_player_escort_vs_raid_and_negative_controls() -> void:
	print("\n[Gate C4] 2-Player Isolated Escort Contract vs Highway Raid, En-Route Trade & Negative Controls")
	var ch := _make_live_chronicle()
	var sim := CaravanRouteSim.new(WORLD_SEED + 1, 3600)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 1, 100, 3600)
	ledger.join_player(0, 51001, "EscortCaptain_0", "Harrow Ford", "hearthfolk", 250)
	ledger.join_player(1, 51002, "HighwayRaider_1", "Redmere", "hearthfolk", 250)
	sim.join_slot(0, 51001, "EscortCaptain_0", 400)
	sim.join_slot(1, 51002, "HighwayRaider_1", 400)

	var sids := CaravanRouteSim._sorted_int_keys(sim.settlements)
	var s0 := sids[0]
	var s1 := sids[1]
	var s2 := sids[2]
	for ek: String in sim.road_edges.keys():
		var e: Dictionary = sim.road_edges[ek]
		sim.set_road_conditions(int(e["from_id"]), int(e["to_id"]), 80, "clear", false, 0, "none")

	# Dispatch Caravan A (for Slot 0 escort)
	var da := sim.dispatch_caravan(s0, s1, "covered_trade_wagon", ["grain", "salt", "cloth", "ale"], 10)
	var cid_a := int(da["caravan_id"])

	# Force bandit_ambush on Caravan A's first road segment!
	var a_edge: Dictionary = sim.road_edges[String((da["caravan"] as Dictionary)["route_edges"][0])]
	sim.set_road_conditions(int(a_edge["from_id"]), int(a_edge["to_id"]), 15, "clear", false, 0, "bandit_ambush")

	# 1. Slot 0 accepts escort contract on Caravan A via CommandOps; Slot 1 hijack attempt MUST FAIL!
	var acc0 := sim.submit_command(0, &"caravan_accept_escort", {"caravan_id": cid_a, "added_strength": 18}, ledger, ch)
	var hijack1 := sim.submit_command(1, &"caravan_accept_escort", {"caravan_id": cid_a}, ledger, ch)
	_check(bool(acc0["ok"]) and (not bool(hijack1["ok"])) and String(hijack1["error"]) == "caravan_already_escorted",
		"C4.1: Slot 0 accepts escort contract; unaffiliated Slot 1 cannot hijack active contract",
		"escrow=%dcp hijack_err=%s" % [int(acc0.get("escrow_cp", 0)), String(hijack1.get("error", ""))])

	# 2. En-route trade: Slot 0 buys 2 units of ale from Caravan A into ItemLedger!
	var tr0 := sim.submit_command(0, &"caravan_trade_enroute", {"caravan_id": cid_a, "good_id": "ale", "qty": 2}, ledger, ch)
	var s0_comms: Dictionary = ledger.slot_state(0)["commodities"]
	var s1_comms_pre: Dictionary = ledger.slot_state(1)["commodities"]
	_check(bool(tr0["ok"]) and s0_comms.has("caravan_ale|dry|common") and s1_comms_pre.is_empty(),
		"C4.2: Slot 0 en-route cargo trade credits Slot 0 ItemLedger only (0 leak to Slot 1)",
		"bought_ale=%d cost=%dcp" % [int((s0_comms.get("caravan_ale|dry|common", {}) as Dictionary).get("count", 0)), int(tr0.get("total_cost_cp", 0))])

	# 3. Advance Caravan A until bandit_ambush triggers; unaffiliated Slot 1 CANNOT defend contracted caravan; Slot 0 defends & wins!
	for _t in 35:
		sim.step_ticks(1, ch)
		var ca := sim.get_caravan(cid_a)
		if String(ca["status"]) == "encounter_pending" and String((ca["pending_encounter"] as Dictionary).get("kind", "")) == "bandit_ambush":
			break
	var ca_amb := sim.get_caravan(cid_a)
	var bad_def1 := sim.submit_command(1, &"caravan_defend_ambush", {"caravan_id": cid_a}, ledger, ch)
	var good_def0 := sim.submit_command(0, &"caravan_defend_ambush", {"caravan_id": cid_a, "defense_bonus": 20}, ledger, ch)
	_check(String(ca_amb["status"]) == "encounter_pending" \
			and (not bool(bad_def1["ok"])) and String(bad_def1["error"]) == "not_contracted_escort" \
			and bool(good_def0["ok"]) and bool(good_def0["won"]),
		"C4.3: Bandit ambush pauses for contracted escort; Slot 0 routes bandits & saves cargo",
		"def=%d vs bandits=%d spoils=%dcp bad_slot1=%s" % [
			int(good_def0.get("total_defense", 0)), int(good_def0.get("bandit_strength", 0)),
			int(good_def0.get("spoils_cp", 0)), String(bad_def1.get("error", ""))])

	# Clear forced ambush & finish Caravan A's safe delivery to s1 (defending any organic ambush along remaining hops)!
	var pre_s1_salt := sim.get_good_price_bps(s1, "salt")
	var pre_s0_coin := int(sim.get_slot_state(0)["coin_cp"])
	sim.set_road_conditions(int(a_edge["from_id"]), int(a_edge["to_id"]), 95, "clear", false, 0, "none")
	for _t in 80:
		var ca_cur := sim.get_caravan(cid_a)
		if String(ca_cur["status"]) == "delivered":
			break
		if String(ca_cur["status"]) == "encounter_pending":
			var pk := String((ca_cur["pending_encounter"] as Dictionary).get("kind", ""))
			if pk == "bandit_ambush":
				sim.submit_command(0, &"caravan_defend_ambush", {"caravan_id": cid_a, "defense_bonus": 20}, ledger, ch)
			elif pk == "toll_house_checkpoint":
				sim.submit_command(0, &"caravan_pay_toll", {"caravan_id": cid_a}, ledger, ch)
		sim.step_ticks(2, ch)

	var post_s1_salt := sim.get_good_price_bps(s1, "salt")
	var s0_after := sim.get_slot_state(0)
	var s0_standing := sim.get_slot_standing(0, int((sim.settlements[s0] as Dictionary)["owner_faction"]))
	# Negative Control: unaffiliated Slot 1 CANNOT collect Slot 0's escort payout!
	var bad_payout1 := sim.claim_escort_payout(1, cid_a)
	# Negative Control: already-delivered Caravan A CANNOT be raided!
	var bad_raid_delivered := sim.submit_command(1, &"caravan_raid_cargo", {"caravan_id": cid_a}, ledger, ch)

	_check(String(sim.get_caravan(cid_a)["status"]) == "delivered" \
			and int(s0_after["coin_cp"]) > pre_s0_coin \
			and int(s0_after["completed_escorts"]) == 1 \
			and s0_standing > 0 \
			and post_s1_salt < pre_s1_salt \
			and (not bool(bad_payout1["ok"])) and String(bad_payout1.get("error", "")) == "not_contracted_escort" \
			and (not bool(bad_raid_delivered["ok"])) and String(bad_raid_delivered.get("error", "")) == "caravan_not_raidable",
		"C4.4: Escort delivery pays Slot 0 + standing + lowers prices; NegControls block Slot 1 payout & raid on delivered",
		"coin=%d->%d standing=%+d salt_bps=%d->%d bad_pay=%s bad_raid=%s" % [
			pre_s0_coin, int(s0_after["coin_cp"]), s0_standing, pre_s1_salt, post_s1_salt,
			String(bad_payout1.get("error", "")), String(bad_raid_delivered.get("error", ""))])

	# 4. Dispatch rival Caravan B onto open highway & step 2 ticks, then Slot 1 raids it -> physical loot into Slot 1 ItemLedger + unlawful Deed + witness bounty + price spike!
	var db := sim.dispatch_caravan(s0, s2, "armoured_bullion_cart", ["spices", "tools", "iron"], 14)
	var cid_b := int(db["caravan_id"])
	sim.step_ticks(2, ch)
	var pre_s2_spices := sim.get_good_price_bps(s2, "spices")
	var raid1 := sim.submit_command(1, &"caravan_raid_cargo", {"caravan_id": cid_b}, ledger, ch)
	var post_s2_spices := sim.get_good_price_bps(s2, "spices")
	var trophy_id := int(raid1.get("minted_item_id", 0))
	var trophy_item: ItemModel = ledger.get_item(1, trophy_id)
	var s1_comms_post: Dictionary = ledger.slot_state(1)["commodities"]
	var s0_bounty := sim.get_slot_total_bounty(0)
	var s1_bounty := sim.get_slot_total_bounty(1)
	var s1_standing := sim.get_slot_standing(1, int((sim.settlements[s0] as Dictionary)["owner_faction"]))

	var raid_ok := bool(raid1["ok"]) \
		and String(sim.get_caravan(cid_b)["status"]) == "looted" \
		and trophy_id > RealmRng.MAX_JSON_SAFE_INT \
		and trophy_item != null and trophy_item.promoted \
		and ledger.get_item(0, trophy_id) == null \
		and s1_comms_post.has("caravan_spices|dry|common") \
		and (not (ledger.slot_state(0)["commodities"] as Dictionary).has("caravan_spices|dry|common")) \
		and s1_bounty > 0 and s0_bounty == 0 \
		and s1_standing < 0 and s0_standing > 0 \
		and post_s2_spices > pre_s2_spices + 2000 \
		and (raid1.get("deeds", []) as Array).size() == 2 \
		and sim.caravan_loss_records.size() == 1
	_check(raid_ok,
		"C4.5: Slot 1 highway raid mints loot+trophy into Slot 1 ItemLedger, emits unlawful Deeds & bounty (strict 2P isolation)",
		"bounty(s0/s1)=%d/%d standing(s0/s1)=%+d/%+d spices_bps=%d->%d item=%s" % [
			s0_bounty, s1_bounty, s0_standing, s1_standing, pre_s2_spices, post_s2_spices,
			trophy_item.display_name if trophy_item != null else "?"])

	_digest_parts.append(["c4_2p", int(s0_after["coin_cp"]), s0_standing, s1_bounty, s1_standing, post_s1_salt, post_s2_spices, RealmRng.to_hex64(trophy_id)])


# ===================================================================== Gate C5: Weather Laager, Toll-House & All 5 Encounters

func _gate_c5_weather_laager_toll_and_road_encounters() -> void:
	print("\n[Gate C5] Weather Storm Camp Laager Halt, Toll-House Blocking & Road Encounter Resolvers")
	var ch := _make_live_chronicle()
	var sim := CaravanRouteSim.new(WORLD_SEED + 2, 4320)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 61001, "Wagonmaster_0", 500)

	var sids := CaravanRouteSim._sorted_int_keys(sim.settlements)
	var s0 := sids[0]
	var s1 := sids[1]
	var s2 := sids[2]
	for ek: String in sim.road_edges.keys():
		var e: Dictionary = sim.road_edges[ek]
		sim.set_road_conditions(int(e["from_id"]), int(e["to_id"]), 85, "clear", false, 0, "none")

	# 1. Storm -> forces `roadside_camp_laager` halt, freezes progress, then resumes when weather clears!
	var d_st := sim.dispatch_caravan(s0, s1, "covered_trade_wagon", ["grain", "timber"], 18)
	var cid_st := int(d_st["caravan_id"])
	var st_edge: Dictionary = sim.road_edges[String((d_st["caravan"] as Dictionary)["route_edges"][0])]
	sim.set_road_conditions(int(st_edge["from_id"]), int(st_edge["to_id"]), 85, "storm", false, 0, "none")

	sim.step_ticks(3, ch)
	var c_storm := sim.get_caravan(cid_st)
	var storm_ok := String(c_storm["status"]) == "camped" \
		and String(c_storm["active_assembly"]) == "roadside_camp_laager" \
		and String(c_storm["halted_reason"]) == "storm_camp_halt" \
		and int(c_storm["traveled_m"]) == 0

	# Clear storm -> caravan breaks camp back to `covered_trade_wagon` and advances!
	sim.set_road_conditions(int(st_edge["from_id"]), int(st_edge["to_id"]), 85, "clear", false, 0, "none")
	sim.step_ticks(2, ch)
	var c_clear := sim.get_caravan(cid_st)
	var resume_ok := String(c_clear["status"]) == "in_transit" \
		and String(c_clear["active_assembly"]) == "covered_trade_wagon" \
		and int(c_clear["traveled_m"]) > 0
	_check(storm_ok and resume_ok,
		"C5.1: Storm weather forces roadside_camp_laager halt (0m moved); clearing resumes covered_trade_wagon",
		"storm=(%s,%s,%dm) clear=(%s,%s,%dm)" % [
			String(c_storm["status"]), String(c_storm["active_assembly"]), int(c_storm["traveled_m"]),
			String(c_clear["status"]), String(c_clear["active_assembly"]), int(c_clear["traveled_m"])])

	# 2. Toll-house checkpoint blocks passage until `caravan_pay_toll` pays the toll!
	var d_tl := sim.dispatch_caravan(s0, s2, "pack_mule_train", ["salt", "cloth"], 16)
	var cid_tl := int(d_tl["caravan_id"])
	var tl_edge: Dictionary = sim.road_edges[String((d_tl["caravan"] as Dictionary)["route_edges"][0])]
	sim.set_road_conditions(int(tl_edge["from_id"]), int(tl_edge["to_id"]), 85, "clear", true, 32, "toll_house_checkpoint")

	for _i in 25:
		sim.step_ticks(1, ch)
		if bool(sim.get_caravan(cid_tl)["blocked_by_toll"]):
			break
	var c_blk1 := sim.get_caravan(cid_tl)
	var prog_before_wait := int(c_blk1["traveled_m"])
	# Advancing additional ticks while unpaid MUST keep caravan halted!
	sim.step_ticks(4, ch)
	var c_blk2 := sim.get_caravan(cid_tl)
	var blocked_ok := bool(c_blk2["blocked_by_toll"]) and int(c_blk2["traveled_m"]) == prog_before_wait

	# Pay toll via CommandOps -> unblocks & advances!
	var pay_res := sim.submit_command(0, &"caravan_pay_toll", {"caravan_id": cid_tl})
	sim.step_ticks(2, ch)
	var c_paid := sim.get_caravan(cid_tl)
	var unblocked_ok := bool(pay_res["ok"]) and int(pay_res["toll_paid_cp"]) == 32 \
		and (not bool(c_paid["blocked_by_toll"])) and int(c_paid["traveled_m"]) > prog_before_wait
	_check(blocked_ok and unblocked_ok,
		"C5.2: Unpaid toll_house_checkpoint blocks passage; caravan_pay_toll unblocks & resumes",
		"blocked_at=%dm paid=%dcp resumed_to=%dm" % [prog_before_wait, int(pay_res.get("toll_paid_cp", 0)), int(c_paid["traveled_m"])])

	# 3. Verify broken_axle_repair & rival_merchant_parley deterministic triggers
	var d_ax := sim.dispatch_caravan(s1, s2, "covered_trade_wagon", ["grain", "ale"], 15)
	var cid_ax := int(d_ax["caravan_id"])
	var ax_edge: Dictionary = sim.road_edges[String((d_ax["caravan"] as Dictionary)["route_edges"][0])]
	sim.set_road_conditions(int(ax_edge["from_id"]), int(ax_edge["to_id"]), 85, "clear", false, 0, "broken_axle_repair")
	var saw_axle := false
	for _i in 25:
		sim.step_ticks(1, ch)
		if String(sim.get_caravan(cid_ax)["halted_reason"]) == "broken_axle_repair":
			saw_axle = true
			break
	var d_pa := sim.dispatch_caravan(s2, s1, "pack_mule_train", ["spices", "cloth"], 15)
	var pa_edge: Dictionary = sim.road_edges[String((d_pa["caravan"] as Dictionary)["route_edges"][0])]
	sim.set_road_conditions(int(pa_edge["from_id"]), int(pa_edge["to_id"]), 85, "clear", false, 0, "rival_merchant_parley")
	for _i in 25:
		sim.step_ticks(1, ch)
	var saw_parley := false
	for ev: Dictionary in sim.encounter_log:
		if String(ev.get("kind", "")) == "rival_merchant_parley":
			saw_parley = true
			break
	_check(saw_axle and saw_parley,
		"C5.3: broken_axle_repair & rival_merchant_parley encounters resolve deterministically",
		"axle=%s parley=%s total_encounters=%d" % [str(saw_axle), str(saw_parley), sim.encounter_log.size()])

	_digest_parts.append(["c5_enc", int(c_clear["traveled_m"]), int(c_paid["traveled_m"]), saw_axle, saw_parley, sim.encounter_log.size()])


# ===================================================================== Gate C6: Format-3 .rlmsav $i64 Round-Trip & Tamper Rejection

func _gate_c6_format3_save_roundtrip_i64_and_tamper() -> void:
	print("\n[Gate C6] Lossless $i64 Serialization (export_state_dict/import_state_dict) & Format-3 .rlmsav")
	var ch := _make_live_chronicle()
	var sim := CaravanRouteSim.new(WORLD_SEED + 3, 5760)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 3, 100, 5760)
	ledger.join_player(0, 71001, "Factor_0")
	ledger.join_player(1, 71002, "Raider_1")
	sim.join_slot(0, 71001, "Factor_0", 400)
	sim.join_slot(1, 71002, "Raider_1", 400)

	var sids := CaravanRouteSim._sorted_int_keys(sim.settlements)
	var d0 := sim.dispatch_caravan(sids[0], sids[1], "covered_trade_wagon", ["grain", "salt", "cloth"], 14)
	var d1 := sim.dispatch_caravan(sids[0], sids[2], "armoured_bullion_cart", ["spices", "tools"], 12)
	var cid0 := int(d0["caravan_id"])
	var cid1 := int(d1["caravan_id"])
	sim.submit_command(0, &"caravan_accept_escort", {"caravan_id": cid0})
	sim.step_ticks(2, ch)
	var raid_res := sim.submit_command(1, &"caravan_raid_cargo", {"caravan_id": cid1}, ledger, ch)
	var trophy_id := int(raid_res.get("minted_item_id", 0))

	# 1. Direct export_state_dict / import_state_dict round-trip + tamper rejection
	var snap := sim.export_state_dict(true)
	var sim_rt_dict := CaravanRouteSim.new(1, 0)
	var imp_ok := sim_rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_tick"] = 9999999
	var imp_bad := CaravanRouteSim.new(1, 0).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and sim_rt_dict.state_hash() == sim.state_hash() and sim_rt_dict.world_seed == WORLD_SEED + 3 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"C6.1: export_state_dict / import_state_dict exact round-trip + checksum tamper rejection",
		"hash=%s tamper=%s" % [sim_rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip (PSLT + LDGR + TRVL + END_) with literal $i64 tags!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://caravans_format3_test.rlmsav"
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 3, 100, 5760)
	var unp := CaravanRouteSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: CaravanRouteSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := CaravanRouteSim.unpack_format3_envelope(bad_magic)
	var r_bc := CaravanRouteSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and sim_rt.state_hash() == sim.state_hash() \
		and sim_rt.world_seed == WORLD_SEED + 3 \
		and sim_rt.caravans.has(cid0) and sim_rt.caravans.has(cid1) \
		and restored_ledger.get_item(1, trophy_id) != null \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "C6.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["c6_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(cid0), RealmRng.to_hex64(trophy_id)])


# ===================================================================== Gate C7: Static Hygiene Scan

func _gate_c7_static_hygiene_scan() -> void:
	print("\n[Gate C7] Static Hygiene Scan Across game/world/caravans/**")
	var files := _list_gd_files("res://world/caravans")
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
		"C7 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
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


## Real RigActor multi-waypoint physics walk & collision coverage test via ActorHost + CommandBus.
func _test_rig_actor_route(b: Dictionary, waypoints_vox: Array[Vector3i], enable_collision: bool, max_frames_per_leg: int = 260) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var scene := Node3D.new()
	root.add_child(scene)

	if enable_collision:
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
	var actor := RigWorld.spawn_actor(scene, start_pos, PI, mat, glow, RigParts.villager(RigWorld.look(0)), &"", 0x0001_0000_0000_3036)
	actor.step_over = true
	var slot := host.join_player(actor)
	var src := host.source_for(slot)

	await physics_frame
	await physics_frame

	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var cols_tested := 0
	var missing_cols := 0
	var top_y := float(origin.y + lot.y + 4) * VOX
	var bot_y := float(origin.y - CaravanVoxelBuilder.GROUND_PAD_DEPTH - 8) * VOX
	for z in range(origin.z + 4, origin.z + lot.z - 4, 8):
		for x in range(origin.x + 4, origin.x + lot.x - 4, 8):
			cols_tested += 1
			var from := Vector3((x + 0.5) * VOX, top_y, (z + 0.5) * VOX)
			var to := Vector3((x + 0.5) * VOX, bot_y, (z + 0.5) * VOX)
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty():
				missing_cols += 1

	for _s in 12:
		host.step(1.0 / 60.0)
		await physics_frame

	var arrived := true
	var falls := 0
	var kill_y := float(origin.y - 8) * VOX
	var total_dist := 0.0
	var prev_p := actor.global_position
	if actor.global_position.y < kill_y:
		falls += 1
		arrived = false

	if falls == 0:
		for wi in range(1, waypoints_vox.size()):
			var tv: Vector3i = waypoints_vox[wi]
			var target_pos := Vector3((float(tv.x) + 0.5) * VOX, (float(tv.y) + 0.5) * VOX, (float(tv.z) + 0.5) * VOX)
			var leg_ok := false
			for _f in max_frames_per_leg:
				var diff := Vector3(target_pos.x - actor.global_position.x, 0.0, target_pos.z - actor.global_position.z)
				if diff.length() <= 0.45:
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

	scene.queue_free()
	await physics_frame
	await physics_frame
	return {
		"arrived": arrived,
		"falls": falls,
		"dist_m": total_dist,
		"cols_tested": cols_tested,
		"missing_cols": missing_cols,
	}
