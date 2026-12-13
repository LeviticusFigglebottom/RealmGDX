extends SceneTree
## Integrated Headless Gate Suite for Maritime Shipping Lanes, Coastal Ports, Ferry Networks,
## Contraband Coves & Sea-Monster Encounters (`game/world/maritime/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/maritime/tests/test_maritime_shipping_integrated.gd

const VOX := 1.0 / 16.0
const LOT_MARGIN := 10
const WORLD_SEED := 5252525252525252  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX MARITIME SHIPPING, PORTS, FERRIES & SEA-ENCOUNTERS GATE SUITE ===")

	MaritimeShippingSim.ensure_commands_registered()

	_gate_m1_commands_and_4way_voxel_dioramas()
	_gate_m2_chronicle_lanes_weather_wind_and_lighthouse()
	_gate_m3_all_five_maritime_encounters()
	_gate_m4_two_player_charter_ferry_smuggling_salvage_and_negatives()
	_gate_m5_format3_save_roundtrip_i64_and_tamper()
	_gate_m6_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== MARITIME GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate M1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_m1_commands_and_4way_voxel_dioramas() -> void:
	print("\n[Gate M1] Slot-Scoped Maritime CommandOps & 4 Coastal Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in MaritimeShippingSim.MARITIME_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	_check(cmds_ok and MaritimeShippingSim.MARITIME_COMMANDS.size() == 5,
		"M1.1: All 5 slot-scoped Maritime CommandOps registered cleanly",
		"ops=%d" % MaritimeShippingSim.MARITIME_COMMANDS.size())

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0

	for i in MaritimeVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = MaritimeVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := MaritimeVoxelBuilder.plan_for({"diorama_id": did, "seed": 4100 + i * 53, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], MaritimeVoxelBuilder.GROUND_PAD_DEPTH)
			var res := MaritimeVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			_digest_parts.append(["m1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := MaritimeVoxelBuilder.plan_for({"diorama_id": did, "seed": 4100 + i * 53})
		var pad_a := _make_padded_volume(p_a["lot_size"], MaritimeVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := MaritimeVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], MaritimeVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := MaritimeVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "M1 4-way %-26s" % did, "flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
			flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255,
		"M1 Total 4x4=16 maritime diorama builds verified",
		"builds=%d max_pal=%d/255" % [total_builds, max_pal])

	# Negative Controls: injected floater & lot overflow MUST be caught!
	var nc_p := MaritimeVoxelBuilder.plan_for({"diorama_id": &"harbor_customs_quay", "seed": 4199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], MaritimeVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := MaritimeVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var stone_id: int = (nc_res["palette"] as VoxelPalette).groups[&"stone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]
	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 60, nc_o.y + 72, nc_o.z + 55, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "M1 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 3, nc_o.y + 8, nc_o.z + 30, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "M1 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))


# ===================================================================== Gate M2: Live Chronicle + WeatherClimateSim + SailingNavalSim + Lighthouse

func _make_live_chronicle() -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 7, DataRoot.schema_path(), {"world.size": "small"}))
	if ok:
		ch.call(&"advance_days", 15)
	return ch


func _gate_m2_chronicle_lanes_weather_wind_and_lighthouse() -> void:
	print("\n[Gate M2] Live C++ Chronicle Coastal Port Lanes, WeatherClimateSim Tailwind & Lit Lighthouse Storm Halving")
	var ch := _make_live_chronicle()
	var sim := MaritimeShippingSim.new(WORLD_SEED, 2880)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.join_slot(0, 61001, "Admiral_0", 2000)

	var sync_res := sim.sync_from_chronicle(ch)
	var pids := MaritimeShippingSim._sorted_int_keys(sim.ports)
	var fids := MaritimeShippingSim._sorted_int_keys(sim.ferries)
	_check(bool(sync_res["ok"]) and bool(sync_res["chronicle_bound"]) and pids.size() >= 3 and int(sync_res["sea_lane_count"]) >= 3 and fids.size() >= 1,
		"M2.1: Live C++ Chronicle coastal port network, shipping lanes & ferry timetables synced",
		"ports=%d lanes=%d ferries=%d" % [pids.size(), int(sync_res["sea_lane_count"]), fids.size()])

	var p_a := pids[0]
	var p_b := pids[1]
	var lk_ab := MaritimeShippingSim.lane_key_for(p_a, p_b)
	var lane_ab: Dictionary = sim.sea_lanes[lk_ab]
	var hdg_ab := int(lane_ab["heading_ab_deg"]) if p_a == int(lane_ab["from_id"]) else int(lane_ab["heading_ba_deg"])
	# Pure tailwind blows FROM (hdg_ab + 180) % 360 -> vessel runs downwind; headwind blows FROM hdg_ab -> in_irons!
	var tailwind_from := posmod(hdg_ab + 180, 360)
	var headwind_from := hdg_ab

	var climate := WeatherClimateSim.new(WORLD_SEED, "lakeland", 2880, true)
	var sailing := SailingNavalSim.new(WORLD_SEED, 0.0, 12.0)

	# 1. Tailwind coupling via WeatherClimateSim + SailingNavalSim vs Headwind
	climate.set_weather_override("clear", "Summer", 11, 165, tailwind_from, 210, 0, 800)
	var ws_tail := sim.sync_weather_from_climate(climate, sailing)
	var nav_tail := sim.compute_lane_navigation(p_a, p_b, "cog")
	var sailing_pos_tail := SailingNavalSim.point_of_sail(SailingNavalSim.relative_wind_angle_deg(float(hdg_ab), sailing.wind_from_deg))

	climate.set_weather_override("clear", "Summer", 11, 165, headwind_from, 210, 0, 800)
	var ws_head := sim.sync_weather_from_climate(climate, sailing)
	var nav_head := sim.compute_lane_navigation(p_a, p_b, "cog")
	var sailing_pos_head := SailingNavalSim.point_of_sail(SailingNavalSim.relative_wind_angle_deg(float(hdg_ab), sailing.wind_from_deg))

	var wind_ok := bool(ws_tail["sailing_applied"]) and bool(ws_head["sailing_applied"]) \
		and String(nav_tail["point_of_sail"]) == "running" and sailing_pos_tail == "running" \
		and String(nav_head["point_of_sail"]) == "in_irons" and sailing_pos_head == "in_irons" \
		and int(nav_tail["speed_mult_bps"]) > int(nav_head["speed_mult_bps"]) + 6000 \
		and int(nav_tail["eta_ticks"]) < int(nav_head["eta_ticks"])
	_check(wind_ok,
		"M2.2: WeatherClimateSim + SailingNavalSim tailwind boosts speed & cuts ETA vs headwind stall",
		"tail=(%s,%dbps,eta=%dt) head=(%s,%dbps,eta=%dt)" % [
			String(nav_tail["point_of_sail"]), int(nav_tail["speed_mult_bps"]), int(nav_tail["eta_ticks"]),
			String(nav_head["point_of_sail"]), int(nav_head["speed_mult_bps"]), int(nav_head["eta_ticks"])])

	# Verify actual voyage delivery speed difference (tailwind charter completes in strictly fewer ticks & lowers port prices!)
	sim.set_lane_conditions(p_a, p_b, 0, 600, "none")
	climate.set_weather_override("clear", "Summer", 11, 165, tailwind_from, 210, 0, 800)
	sim.sync_weather_from_climate(climate, sailing)
	var pre_b_spices := sim.get_port_price_bps(p_b, "spices")
	var ch_tail := sim.submit_command(0, &"maritime_charter_cargo", {"origin_port_id": p_a, "dest_port_id": p_b, "good_id": "spices", "qty": 10})
	var vid_tail := int(ch_tail["voyage_id"])
	for _i in 60:
		if String(sim.get_voyage(vid_tail)["status"]) == "delivered":
			break
		sim.step_ticks(1, ch)
	var post_b_spices := sim.get_port_price_bps(p_b, "spices")
	var tail_ticks := int(sim.get_voyage(vid_tail)["elapsed_ticks"])

	climate.set_weather_override("clear", "Summer", 11, 165, headwind_from, 210, 0, 800)
	sim.sync_weather_from_climate(climate, sailing)
	var ch_head := sim.submit_command(0, &"maritime_charter_cargo", {"origin_port_id": p_a, "dest_port_id": p_b, "good_id": "salt", "qty": 10})
	var vid_head := int(ch_head["voyage_id"])
	for _i in 80:
		if String(sim.get_voyage(vid_head)["status"]) == "delivered":
			break
		sim.step_ticks(1, ch)
	var head_ticks := int(sim.get_voyage(vid_head)["elapsed_ticks"])
	_check(tail_ticks > 0 and tail_ticks < head_ticks and post_b_spices < pre_b_spices,
		"M2.3: Tailwind voyage arrives strictly faster & eases destination port commodity prices",
		"tail_ticks=%d < head_ticks=%d spices_bps=%d->%d" % [tail_ticks, head_ticks, pre_b_spices, post_b_spices])

	# 2. Storm hazard vs Lit Lighthouse 50% halving + real reef shipwreck vs safe passage!
	climate.set_weather_override("storm", "Autumn", 22, 275, tailwind_from, 85, 9200, 95)
	sim.sync_weather_from_climate(climate, sailing)
	sim.set_port_lighthouse(p_b, false, false)
	var nav_storm_dark := sim.compute_lane_navigation(p_a, p_b, "cog")
	sim.set_port_lighthouse(p_b, true, true)
	var nav_storm_lit := sim.compute_lane_navigation(p_a, p_b, "cog")

	var raw_h := int(nav_storm_dark["raw_hazard_bps"])
	var dark_h := int(nav_storm_dark["effective_hazard_bps"])
	var lit_h := int(nav_storm_lit["effective_hazard_bps"])
	_check(raw_h >= 6000 and dark_h == raw_h and lit_h == raw_h / 2 and bool(nav_storm_lit["lighthouse_mitigated"]),
		"M2.4: Storm raises shipwreck hazard; lit M8 Lighthouse strictly HALVES storm hazard",
		"raw=%dbps dark=%dbps lit=%dbps (50%% cut)" % [raw_h, dark_h, lit_h])

	# Run fog_reef_shoal encounter WITH lit lighthouse (safe passage) vs WITHOUT lighthouse (shipwreck + price spike!)
	sim.set_lane_conditions(p_a, p_b, 0, 1800, "fog_reef_shoal")
	sim.set_port_lighthouse(p_b, true, true)
	var v_safe := sim.dispatch_npc_convoy(p_a, p_b, "wine", 10, "cog", 16)
	var vid_safe := int(v_safe["voyage_id"])
	for _i in 60:
		if String(sim.get_voyage(vid_safe)["status"]) != "sailing":
			break
		sim.step_ticks(1, ch)

	sim.set_port_lighthouse(p_b, false, false)
	var pre_b_wine := sim.get_port_price_bps(p_b, "wine")
	var v_wreck := sim.dispatch_npc_convoy(p_a, p_b, "wine", 10, "cog", 16)
	var vid_wreck := int(v_wreck["voyage_id"])
	for _i in 60:
		if String(sim.get_voyage(vid_wreck)["status"]) != "sailing":
			break
		sim.step_ticks(1, ch)
	var post_b_wine := sim.get_port_price_bps(p_b, "wine")
	var lh_outcome_ok := String(sim.get_voyage(vid_safe)["status"]) == "delivered" \
		and String(sim.get_voyage(vid_wreck)["status"]) == "shipwrecked" \
		and post_b_wine > pre_b_wine + 2000 \
		and sim.derelicts.size() >= 1
	_check(lh_outcome_ok,
		"M2.5: Lit Lighthouse guides cog safely through storm reef; unlit coast triggers shipwreck & price spike",
		"lit=%s dark=%s wine_bps=%d->%d wrecks=%d" % [
			String(sim.get_voyage(vid_safe)["status"]), String(sim.get_voyage(vid_wreck)["status"]),
			pre_b_wine, post_b_wine, sim.derelicts.size()])

	_digest_parts.append(["m2_nav", tail_ticks, head_ticks, dark_h, lit_h, post_b_spices, post_b_wine])


# ===================================================================== Gate M3: All 5 Maritime Encounters

func _gate_m3_all_five_maritime_encounters() -> void:
	print("\n[Gate M3] All 5 Deterministic Maritime Encounters Verified")
	var ch := _make_live_chronicle()
	var sim := MaritimeShippingSim.new(WORLD_SEED + 1, 3600)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 62001, "Navigator_0", 1200)

	var pids := MaritimeShippingSim._sorted_int_keys(sim.ports)
	var p_a := pids[0]
	var p_b := pids[1]
	sim.set_port_lighthouse(p_b, true, true)

	var seen := {}
	for enc_kind: String in MaritimeShippingSim.VALID_ENCOUNTERS:
		sim.set_lane_conditions(p_a, p_b, 2000, 1200, enc_kind)
		var dv := sim.dispatch_npc_convoy(p_a, p_b, "cloth", 8, "cog", 26)
		var vid := int(dv["voyage_id"])
		for _t in 50:
			if String(sim.get_voyage(vid)["status"]) != "sailing":
				break
			sim.step_ticks(1, ch)
	for ev: Dictionary in sim.encounter_log:
		seen[String(ev.get("kind", ""))] = true

	var all_five := true
	for ek: String in MaritimeShippingSim.VALID_ENCOUNTERS:
		if not seen.has(ek):
			all_five = false
	_check(all_five and seen.size() == 5 and sim.derelicts.size() >= 1,
		"M3.1: All 5 Maritime Encounters triggered & resolved deterministically",
		"seen=%d/5 total_events=%d derelicts=%d" % [seen.size(), sim.encounter_log.size(), sim.derelicts.size()])
	_digest_parts.append(["m3_enc", seen.size(), sim.encounter_log.size(), sim.derelicts.size()])


# ===================================================================== Gate M4: 2-Player Isolated Operations + Negative Controls

func _gate_m4_two_player_charter_ferry_smuggling_salvage_and_negatives() -> void:
	print("\n[Gate M4] 2-Player Isolated Charter/Ferry/Escort vs Fog Smuggling, Clear-Noon Bust, Wreck Salvage & NegControls")
	var ch := _make_live_chronicle()
	var sim := MaritimeShippingSim.new(WORLD_SEED + 2, 4320)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 2, 100, 4320)
	ledger.join_player(0, 72001, "CharterFactor_0", "Port North", "fjordfolk", 400)
	ledger.join_player(1, 72002, "CoveSmuggler_1", "Port South", "fjordfolk", 400)
	sim.join_slot(0, 72001, "CharterFactor_0", 1600)
	sim.join_slot(1, 72002, "CoveSmuggler_1", 1600)
	sim.join_slot(2, 72003, "BrokeDeckhand_2", 5)  # For overspend negative control!

	var pids := MaritimeShippingSim._sorted_int_keys(sim.ports)
	var fids := MaritimeShippingSim._sorted_int_keys(sim.ferries)
	var p0 := pids[0]
	var p1 := pids[1]
	var p2 := pids[2]
	var fid0 := fids[0]
	sim.set_port_lighthouse(p1, true, true)
	sim.set_lane_conditions(p0, p1, 0, 500, "none")

	# 1. River Rope-Ferry booking (Slot 0 succeeds; Slot 2 overspend strictly rejected!)
	var fb0 := sim.submit_command(0, &"maritime_book_ferry", {"ferry_id": fid0})
	var fb_neg := sim.submit_command(2, &"maritime_book_ferry", {"ferry_id": fid0})
	_check(bool(fb0["ok"]) and int(fb0["fare_cp"]) > 0 and (not bool(fb_neg["ok"])) and String(fb_neg["error"]) == "insufficient_coin",
		"M4.1: Slot 0 books river rope-ferry; NegControl rejects overspend ferry booking",
		"fare=%dcp neg_err=%s" % [int(fb0.get("fare_cp", 0)), String(fb_neg.get("error", ""))])

	# 2. Slot 0 legitimate insured charter + escort contract -> pays tariff, lowers port price, earns profit; Slot 1 hijack & cross-slot payout blocked!
	var climate := WeatherClimateSim.new(WORLD_SEED + 2, "lakeland", 4320, true)
	climate.set_weather_override("clear", "Summer", 12, 145, 180, 200, 0, 800)
	sim.sync_weather_from_climate(climate)

	var pre_p1_salt := sim.get_port_price_bps(p1, "salt")
	var ch0 := sim.submit_command(0, &"maritime_charter_cargo", {
		"origin_port_id": p0, "dest_port_id": p1, "good_id": "salt", "qty": 12
	}, ledger, ch)
	var vid0 := int(ch0["voyage_id"])
	var esc0 := sim.submit_command(0, &"maritime_escort_convoy", {"voyage_id": vid0, "added_strength": 20})
	var esc_hijack1 := sim.submit_command(1, &"maritime_escort_convoy", {"voyage_id": vid0})

	for _i in 60:
		if String(sim.get_voyage(vid0)["status"]) == "delivered":
			break
		sim.step_ticks(1, ch)

	var post_p1_salt := sim.get_port_price_bps(p1, "salt")
	var s0_st := sim.get_slot_state(0)
	var bad_claim1 := sim.claim_voyage_payout(1, vid0)
	var ch0_ok := bool(ch0["ok"]) and bool(esc0["ok"]) \
		and (not bool(esc_hijack1["ok"])) and String(esc_hijack1["error"]) == "voyage_already_escorted" \
		and String(sim.get_voyage(vid0)["status"]) == "delivered" \
		and int(s0_st["tariffs_paid_cp"]) > 0 and int(s0_st["legitimate_profit_cp"]) > 0 \
		and int(s0_st["escort_payouts_cp"]) > 0 \
		and post_p1_salt < pre_p1_salt \
		and (not bool(bad_claim1["ok"])) and String(bad_claim1["error"]) == "not_voyage_owner_or_escort"
	_check(ch0_ok,
		"M4.2: Slot 0 insured charter+escort pays tariff, eases price & earns profit; NegControls block Slot 1 hijack & cross-slot payout",
		"tariff=%dcp profit=%dcp escort=%dcp salt_bps=%d->%d cross_claim=%s" % [
			int(s0_st["tariffs_paid_cp"]), int(s0_st["legitimate_profit_cp"]), int(s0_st["escort_payouts_cp"]),
			pre_p1_salt, post_p1_salt, String(bad_claim1.get("error", ""))])

	# 3. Slot 1 high-risk contraband smuggling under FOG -> evades customs, huge profit + ItemLedger mint (0 bleed to Slot 0!)
	climate.set_weather_override("fog", "Autumn", 23, 55, 220, 110, 300, 62)
	sim.sync_weather_from_climate(climate)
	var sm_fog := sim.submit_command(1, &"maritime_smuggle_cove", {
		"origin_port_id": p0, "dest_port_id": p2, "good_id": "spices", "qty": 8
	}, ledger, ch)
	var sm_item_id := int(sm_fog.get("minted_item_id", 0))
	var sm_item: ItemModel = ledger.get_item(1, sm_item_id)
	var s1_comms: Dictionary = ledger.slot_state(1)["commodities"]
	var s0_comms: Dictionary = ledger.slot_state(0)["commodities"]
	var fog_ok := bool(sm_fog["ok"]) and (not bool(sm_fog["caught"])) \
		and int(sm_fog["net_profit_cp"]) > 150 \
		and sm_item_id > RealmRng.MAX_JSON_SAFE_INT and sm_item != null and sm_item.promoted \
		and ledger.get_item(0, sm_item_id) == null \
		and s1_comms.has("maritime_spices|sealed|fine") and s0_comms.is_empty()
	_check(fog_ok,
		"M4.3: Slot 1 fog smuggling evades customs -> huge profit & ItemLedger contraband mint (strict 2P isolation)",
		"profit=%dcp item=%s s0_items=%d" % [int(sm_fog.get("net_profit_cp", 0)), sm_item.display_name if sm_item != null else "?", ledger.list_items(0).size()])

	# 4. Slot 1 smuggling in CLEAR NOON -> caught by customs! Fine, confiscation, bounty & NoticeFeed warrant on Slot 1 ONLY!
	climate.set_weather_override("clear", "Summer", 12, 95, 210, 235, 0, 800)
	sim.sync_weather_from_climate(climate)
	var sm_bust := sim.submit_command(1, &"maritime_smuggle_cove", {
		"origin_port_id": p0, "dest_port_id": p2, "good_id": "amber", "qty": 5
	}, ledger, ch)
	var s1_bounty := sim.get_slot_total_bounty(1)
	var s0_bounty := sim.get_slot_total_bounty(0)
	var s1_standing := sim.get_slot_standing(1, int((sim.ports[p2] as Dictionary)["owner_faction"]))
	var s1_digest := nf.pop_arrival_digest(1, p2, 10)
	var s1_toasts: Array = (nf._get_slot_state(1) as Dictionary).get("toasts", [])
	var s0_warrants: Array = sim.get_slot_state(0)["warrants"]
	var s1_warrants: Array = sim.get_slot_state(1)["warrants"]
	var bust_ok := bool(sm_bust["ok"]) and bool(sm_bust["caught"]) and bool(sm_bust["confiscated"]) \
		and int(sm_bust["fine_cp"]) > 0 and s1_bounty > 0 and s0_bounty == 0 \
		and s1_standing < 0 and s1_warrants.size() == 1 and s0_warrants.is_empty() \
		and ((not s1_digest.is_empty()) or (not s1_toasts.is_empty()))
	_check(bust_ok,
		"M4.4: Slot 1 clear-noon smuggling caught -> fine, confiscation, bounty & NoticeFeed warrant (0 bleed to Slot 0)",
		"fine=%dcp bounty(s0/s1)=%d/%d warrants=%d notices=%d+%d" % [
			int(sm_bust.get("fine_cp", 0)), s0_bounty, s1_bounty, s1_warrants.size(), s1_digest.size(), s1_toasts.size()])

	# 5. Derelict Wreck Salvage into ItemLedger + Negative Control (already-salvaged derelict rejected!)
	var sp_w := sim.spawn_derelict_wreck(p0, p1, "amber", 5, 220)
	var wid := int(sp_w["wreck_id"])
	var salv1 := sim.submit_command(1, &"maritime_salvage_wreck", {"wreck_id": wid}, ledger, ch)
	var salv_dup := sim.submit_command(0, &"maritime_salvage_wreck", {"wreck_id": wid}, ledger, ch)
	var relic_id := int(salv1.get("minted_item_id", 0))
	var relic_item: ItemModel = ledger.get_item(1, relic_id)
	var salv_ok := bool(salv1["ok"]) and relic_id > RealmRng.MAX_JSON_SAFE_INT \
		and relic_item != null and relic_item.promoted and ledger.get_item(0, relic_id) == null \
		and (not bool(salv_dup["ok"])) and String(salv_dup["error"]) == "wreck_already_salvaged"
	_check(salv_ok,
		"M4.5: Derelict wreck salvage mints relic into Slot 1 ItemLedger; NegControl blocks re-salvage",
		"coin=+%dcp relic=%s dup_err=%s" % [
			int(salv1.get("coin_gain_cp", 0)), relic_item.display_name if relic_item != null else "?", String(salv_dup.get("error", ""))])

	_digest_parts.append([
		"m4_2p", int(s0_st["coin_cp"]), int(sim.get_slot_state(1)["coin_cp"]),
		s1_bounty, post_p1_salt, RealmRng.to_hex64(sm_item_id), RealmRng.to_hex64(relic_id)
	])


# ===================================================================== Gate M5: Format-3 .rlmsav $i64 Round-Trip & Tamper Rejection

func _gate_m5_format3_save_roundtrip_i64_and_tamper() -> void:
	print("\n[Gate M5] Lossless $i64 Persistence (export_state_dict/import_state_dict) & Format-3 .rlmsav")
	var ch := _make_live_chronicle()
	var sim := MaritimeShippingSim.new(WORLD_SEED + 3, 5760)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 3, 100, 5760)
	ledger.join_player(0, 81001, "Factor_0")
	ledger.join_player(1, 81002, "Smuggler_1")
	sim.join_slot(0, 81001, "Factor_0", 1800)
	sim.join_slot(1, 81002, "Smuggler_1", 1800)

	var pids := MaritimeShippingSim._sorted_int_keys(sim.ports)
	var c0 := sim.submit_command(0, &"maritime_charter_cargo", {
		"origin_port_id": pids[0], "dest_port_id": pids[1], "good_id": "wine", "qty": 10
	})
	var vid0 := int(c0["voyage_id"])
	var spw := sim.spawn_derelict_wreck(pids[0], pids[1], "amber", 4, 210)
	var wid0 := int(spw["wreck_id"])
	var sal := sim.submit_command(1, &"maritime_salvage_wreck", {"wreck_id": wid0}, ledger, ch)
	var relic_id := int(sal["minted_item_id"])
	sim.step_ticks(3, ch)

	# 1. export_state_dict / import_state_dict + checksum tamper rejection
	var snap := sim.export_state_dict(true)
	var sim_rt := MaritimeShippingSim.new(1, 0)
	var imp_ok := sim_rt.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_tick"] = 9999999
	var imp_bad := MaritimeShippingSim.new(1, 0).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and sim_rt.state_hash() == sim.state_hash() and sim_rt.world_seed == WORLD_SEED + 3 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"M5.1: export_state_dict / import_state_dict exact round-trip + checksum tamper rejection",
		"hash=%s tamper=%s" % [sim_rt.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip with literal `$i64` tags + bad magic/CRC rejection!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://maritime_format3_test.rlmsav"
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 3, 100, 5760)
	var unp := MaritimeShippingSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_f3: MaritimeShippingSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := MaritimeShippingSim.unpack_format3_envelope(bad_magic)
	var r_bc := MaritimeShippingSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_f3 != null \
		and bool(unp.get("ledger_restored", false)) and found_i64 \
		and sim_f3.state_hash() == sim.state_hash() \
		and sim_f3.world_seed == WORLD_SEED + 3 \
		and sim_f3.voyages.has(vid0) and sim_f3.derelicts.has(wid0) \
		and restored_ledger.get_item(1, relic_id) != null \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok,
		"M5.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64),
			sim_f3.state_hash().substr(0, 16) if sim_f3 != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["m5_f3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(vid0), RealmRng.to_hex64(relic_id)])


# ===================================================================== Gate M6: Static Hygiene Scan

func _gate_m6_static_hygiene_scan() -> void:
	print("\n[Gate M6] Static Hygiene Scan Across game/world/maritime/**")
	var files := _list_gd_files("res://world/maritime")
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
		"M6 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))


# ===================================================================== Shared Voxel Verification Helpers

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
