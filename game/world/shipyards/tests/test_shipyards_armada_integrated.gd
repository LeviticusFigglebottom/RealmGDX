extends SceneTree
## Integrated Headless 26-Gate Suite for Royal Dockyards, Voxel Warship Construction,
## Timber Seasoning, Spring-Tide Launch, Hull Careening, Letters of Marque & Naval Blockades
## (`game/world/shipyards/`).
##
## Run TWICE after `--import` for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/shipyards/tests/test_shipyards_armada_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9191919191919191  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX ROYAL DOCKYARDS, WARSHIP BUILDING, LETTERS OF MARQUE & BLOCKADES GATE SUITE ===")

	ShipyardArmadaSim.ensure_commands_registered()

	_gate_g1_commands_and_16_shipyard_dioramas()
	_gate_g2_chronicle_dockyards_staged_slipway_and_spring_tide()
	_gate_g3_hull_fouling_weather_gale_and_careening_refit()
	_gate_g4_marques_prize_court_piracy_and_naval_blockades()
	_gate_g5_strict_2p_coop_privateer_vs_pirate_isolation()
	_gate_g6_format3_save_roundtrip_i64_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== SHIPYARDS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 97) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
	}))
	if not ok:
		ok = bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {}))
	if ok:
		ch.call(&"run_years", 3)
	else:
		print("  [ERROR] Chronicle.create_with failed for seed=%d" % seed_val)
	return ch


# ===================================================================== Gate G1: 5 CommandOps & 4x4=16 Shipyard Dioramas

func _gate_g1_commands_and_16_shipyard_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped CommandOps (CommandBus) & 4 Shipyard Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in ShipyardArmadaSim.SHIPYARD_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"shipyard_lay_keel", {"dockyard_id": 123})

	# Verify live PlayerSlots + CommandBus dispatch routes directly into ShipyardArmadaSim!
	var pslots := PlayerSlots.new()
	var s0_idx := pslots.join(71001, 0, 0)
	var bus := CommandBus.new(pslots)
	var sim_bus := ShipyardArmadaSim.new(WORLD_SEED, 0, 104)
	sim_bus.join_slot(s0_idx, 71001, "Admiral_Bus", 1, 2000)
	var bus_dispatched := [0]
	bus.sim_sink = func(c: GameCommand) -> void:
		var r := sim_bus.execute_command(c)
		if bool(r.get("ok", false)):
			bus_dispatched[0] = int(bus_dispatched[0]) + 1
	var first_dy := sim_bus.list_dockyard_ids()[0]
	var cmd := GameCommand.make(71001, &"shipyard_lay_keel", {
		"dockyard_id": first_dy, "vessel_class": "knarr_longship", "timber_grade": "seasoned_oak"
	}, s0_idx, 1)
	var sub_err := bus.submit(cmd)
	var flushed := bus.flush()

	_check(cmds_ok and ShipyardArmadaSim.SHIPYARD_COMMANDS.size() == 5 and bad_args != "" \
			and sub_err == "" and flushed == 1 and int(bus_dispatched[0]) == 1,
		"G1.1: All 5 slot-scoped CommandOps registered, schema enforced & routed via PlayerSlots/CommandBus",
		"ops=%d bus_flushed=%d bad_arg='%s'" % [ShipyardArmadaSim.SHIPYARD_COMMANDS.size(), flushed, bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var heraldry_all_ok := true
	var north_hashes := {}

	for i in ShipyardVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = ShipyardVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := ShipyardVoxelBuilder.plan_for({"diorama_id": did, "seed": 9100 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], ShipyardVoxelBuilder.GROUND_PAD_DEPTH)
			var res := ShipyardVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
					or int(pa["surface_violations"]) != 0 or float(pa["cloth_roughness"]) < 0.85 \
					or absf(float(pa["cloth_metallic"])) > 0.0001:
				cloth_all_ok = false
			var h_val := HeraldryGenerator.validate_arms(res["arms"] as Dictionary)
			if not bool(h_val["rule_of_tincture_ok"]):
				heraldry_all_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			if fac == Vector3i(0, 0, 1):
				north_hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		# Repeatability check -> bit-identical SHA-256
		var p_a := ShipyardVoxelBuilder.plan_for({"diorama_id": did, "seed": 9100 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], ShipyardVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := ShipyardVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], ShipyardVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := ShipyardVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-34s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and north_hashes.size() == 4 and max_pal < 255 and cloth_all_ok and heraldry_all_ok,
		"G1.6: All 16 shipyard builds verified — 4/4 distinct dioramas, 0 floaters, 0 overflow, matte cloth §3.4 & Heraldry RoT",
		"builds=%d distinct=%d/4 max_pal=%d/255 cloth=%s rot=%s" % [
			total_builds, north_hashes.size(), max_pal, str(cloth_all_ok), str(heraldry_all_ok)])

	# Negative Controls: injected floating voxel, lot overflow & swaying red mainsail MUST be caught!
	var nc_p := ShipyardVoxelBuilder.plan_for({"diorama_id": &"ropewalk_and_sail_loft", "seed": 9199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], ShipyardVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := ShipyardVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"dstone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 64, nc_o.y + 68, nc_o.z + 90, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 10, nc_o.z + 24, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var sail_id := int((bad_pal.groups[&"sail_red"] as Array)[0])
	(bad_entries[sail_id] as Array)[1] = 0.35
	var cloth_neg := ShipyardVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying red mainsail caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Dockyards, Timber Seasoning & Spring-Tide Launch

func _gate_g2_chronicle_dockyards_staged_slipway_and_spring_tide() -> void:
	print("\n[Gate G2] Live Chronicle Dockyards, 4-Stage Slipway, Seasoned Oak vs Green Timber & Spring-Tide Launch")
	var ch := _make_live_chronicle(97)
	var nf := NoticeFeed.new(true)
	var astro := AstronomyOmensSim.new(WORLD_SEED, 14 * 1440, "clear")
	var sailing := SailingNavalSim.new(WORLD_SEED, 240.0, 14.0)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 14 * 1440)
	ledger.join_player(0, 72001, "Admiral Sterling", "Port Royalmere", "imperial", 5000)
	ledger.join_player(1, 72002, "Captain Haste", "Port Royalmere", "fjordfolk", 5000)

	var sim := ShipyardArmadaSim.new(WORLD_SEED, 14 * 1440, 104)
	sim.attach_notice_feed(nf)
	sim.attach_astronomy_sim(astro)
	sim.attach_sailing_sim(sailing)
	sim.attach_item_ledger(ledger)
	var sync_r := sim.sync_from_chronicle(ch)

	var rids := sim.list_realm_ids()
	var rot_ok := true
	var timber_rich_cnt := 0
	for rid: int in rids:
		var rval := HeraldryGenerator.validate_arms(sim.get_realm(rid)["arms"] as Dictionary)
		if not bool(rval["rule_of_tincture_ok"]):
			rot_ok = false
	for did: int in sim.list_dockyard_ids():
		if bool(sim.get_dockyard(did)["timber_rich_hinterland"]):
			timber_rich_cnt += 1

	_check(bool(sync_r["ok"]) and sim.chronicle_bound and sim.list_dockyard_ids().size() >= 3 \
			and rids.size() >= 3 and sim.is_at_war(rids[0], rids[1]) and not sim.is_at_war(rids[0], rids[2]) \
			and timber_rich_cnt >= 1 and rot_ok,
		"G2.1: Live C++ Chronicle anchors coastal dockyards, warring crowns, neutral ports, timber hinterlands & RoT ensigns",
		"dockyards=%d realms=%d war(%d,%d)=true timber_rich=%d" % [
			sim.list_dockyard_ids().size(), rids.size(), rids[0], rids[1], timber_rich_cnt])

	sim.join_slot(0, 72001, "Admiral Sterling", rids[0], 6000)
	sim.join_slot(1, 72002, "Captain Haste", rids[0], 6000)
	var dy0 := sim.list_dockyard_ids()[0]
	var coin_pre := sim.total_economy_coin_cp()

	# Lay all 4 vessel classes and verify promoted $i64 ItemLedger Keel Charters + exact 0 cp drift!
	var laid_ids: Dictionary = {}
	var charters_ok := true
	for vc: String in ShipyardArmadaSim.VESSEL_CLASS_ORDER:
		var lr := sim.submit_command(0, &"shipyard_lay_keel", {
			"dockyard_id": dy0, "vessel_class": vc, "timber_grade": "seasoned_oak",
			"ship_name": "HMS %s" % vc.capitalize(),
		})
		if not bool(lr["ok"]):
			charters_ok = false
			continue
		var cid := int(lr["keel_charter_item_id"])
		var item := ledger.get_item(0, cid)
		if cid <= RealmRng.MAX_JSON_SAFE_INT or item == null or not item.promoted:
			charters_ok = false
		laid_ids[vc] = int(lr["vessel_id"])
	var coin_post := sim.total_economy_coin_cp()

	_check(charters_ok and laid_ids.size() == 4 and coin_pre == coin_post,
		"G2.2: All 4 vessel classes laid with promoted $i64 ItemLedger Keel Charters & exact 0 cp conservation",
		"classes=%d/4 coin_drift=%d cp" % [laid_ids.size(), coin_post - coin_pre])

	# Compare Seasoned Oak vs Green Timber on Royal Carrack!
	var green_r := sim.submit_command(1, &"shipyard_lay_keel", {
		"dockyard_id": dy0, "vessel_class": "royal_carrack", "timber_grade": "green_timber",
		"ship_name": "Rushed Carrack",
	})
	var v_seas := sim.get_vessel(int(laid_ids["royal_carrack"]))
	var v_grn := sim.get_vessel(int(green_r["vessel_id"]))
	_check(int(v_seas["integrity_mod_bp"]) == 1500 and (not bool(v_seas["dry_rot_flaw"])) \
			and int(v_grn["integrity_mod_bp"]) == -2000 and bool(v_grn["dry_rot_flaw"]) \
			and int(v_grn["leak_risk_bp"]) > 0 and int(v_seas["max_hull_hp"]) > int(v_grn["max_hull_hp"]),
		"G2.3: Seasoned Oak (+1500 bp, 0 dry-rot) strictly outperforms Green Timber (-2000 bp dry-rot flaw & leak risk)",
		"seasoned_hp=%d vs green_hp=%d leak_risk=%dbp" % [
			int(v_seas["max_hull_hp"]), int(v_grn["max_hull_hp"]), int(v_grn["leak_risk_bp"])])

	# NEGATIVE CONTROL: reject launch at keel_laid AND ribbed stages (`hull_not_ready`)!
	var vid_seas := int(laid_ids["royal_carrack"])
	var prem_keel := sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": vid_seas, "action": "launch"})
	var adv_rib := sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": vid_seas, "action": "advance_stage"})
	var prem_rib := sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": vid_seas, "action": "launch"})
	var adv_plk := sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": vid_seas, "action": "advance_stage"})

	_check((not bool(prem_keel["ok"])) and String(prem_keel["error"]) == "hull_not_ready" \
			and bool(adv_rib["ok"]) and String(adv_rib["stage"]) == "ribbed" \
			and (not bool(prem_rib["ok"])) and String(prem_rib["error"]) == "hull_not_ready" \
			and bool(adv_plk["ok"]) and String(adv_plk["stage"]) == "planked_caulked",
		"G2.4 NegControl: Premature launch strictly rejected (`hull_not_ready`) at keel_laid & ribbed; advances cleanly to planked_caulked",
		"keel_err=%s rib_err=%s stage=%s" % [String(prem_keel["error"]), String(prem_rib["error"]), String(adv_plk["stage"])])

	# Advance Green Carrack to planked_caulked too, then compare live AstronomyOmensSim Spring Tide vs Neap Tide launch!
	var vid_grn := int(green_r["vessel_id"])
	sim.submit_command(1, &"shipyard_advance_or_launch", {"vessel_id": vid_grn, "action": "advance_stage"})
	sim.submit_command(1, &"shipyard_advance_or_launch", {"vessel_id": vid_grn, "action": "advance_stage"})

	# Day 14 (Full Moon -> Spring Tide!) for Slot 0 Royal Carrack -> Clean Spring-Tide Launch + SailingNavalSim commission!
	sim.set_tick(14 * 1440)
	var ln_spring := sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": vid_seas, "action": "launch"})
	var ss_spring := sailing.get_ship(int(ln_spring["sailing_ship_id"]))

	# Day 7 (First Quarter -> Neap Tide!) for Slot 1 Green Carrack -> Grounding scrape & dry-rot leak!
	sim.set_tick(7 * 1440)
	var ln_neap := sim.submit_command(1, &"shipyard_advance_or_launch", {"vessel_id": vid_grn, "action": "launch"})

	_check(bool(ln_spring["ok"]) and String(ln_spring["tide_regime"]) == "spring_tide" \
			and String(ln_spring["launch_outcome"]) == "spring_tide_clean" and (not bool(ln_spring["grounded_on_launch"])) \
			and int(ln_spring["grounding_damage_hp"]) == 0 and int(ln_spring["launch_morale_bonus_bp"]) == 500 \
			and not ss_spring.is_empty() and int(round(float(ss_spring["max_hull_hp"]))) == int(v_seas["max_hull_hp"]) \
			and bool(ln_neap["ok"]) and String(ln_neap["tide_regime"]) == "neap_tide" \
			and bool(ln_neap["grounded_on_launch"]) and int(ln_neap["grounding_damage_hp"]) > 0,
		"G2.5: AstronomyOmensSim Spring-Tide clean launch (+500 bp morale, live SailingNavalSim) vs Neap-Tide slipway grounding",
		"spring_dmg=%d sailing_hp=%d vs neap_dmg=%d leaks=%d" % [
			int(ln_spring["grounding_damage_hp"]), int(round(float(ss_spring["hull_hp"]))),
			int(ln_neap["grounding_damage_hp"]), int(sim.get_vessel(vid_grn)["active_leaks"])])

	_digest_parts.append(["g2_slipway_spring_neap", sim.state_hash(), int(ln_neap["grounding_damage_hp"])])


# ===================================================================== Gate G3: Hull Fouling, Weather Gale Wear & Careening Refit

func _gate_g3_hull_fouling_weather_gale_and_careening_refit() -> void:
	print("\n[Gate G3] Marine Hull Fouling (-35% Drag), WeatherClimateSim Winter Gale & Careening Beach Pitch Refit")
	var ch := _make_live_chronicle(97)
	var nf := NoticeFeed.new(true)
	var astro := AstronomyOmensSim.new(WORLD_SEED + 3, 14 * 1440, "clear")
	var wth := WeatherClimateSim.new(WORLD_SEED + 3, "wetland_coastal", 14 * 1440)
	var sailing := SailingNavalSim.new(WORLD_SEED + 3, 210.0, 12.0)

	var sim := ShipyardArmadaSim.new(WORLD_SEED + 3, 14 * 1440, 104)
	sim.attach_notice_feed(nf)
	sim.attach_astronomy_sim(astro)
	sim.attach_weather_sim(wth)
	sim.attach_sailing_sim(sailing)
	sim.sync_from_chronicle(ch)

	var rids := sim.list_realm_ids()
	sim.join_slot(0, 73001, "Admiral Sterling", rids[0], 4500)
	sim.join_slot(1, 73002, "Skipper Rook", rids[0], 4500)
	var dy0 := sim.list_dockyard_ids()[0]

	var l0 := sim.submit_command(0, &"shipyard_lay_keel", {"dockyard_id": dy0, "vessel_class": "fast_caravel", "timber_grade": "seasoned_oak", "ship_name": "HMS Swift"})
	var vid0 := int(l0["vessel_id"])
	sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": vid0, "action": "advance_stage"})
	sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": vid0, "action": "advance_stage"})
	sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": vid0, "action": "launch"})

	var l1 := sim.submit_command(1, &"shipyard_lay_keel", {"dockyard_id": dy0, "vessel_class": "fast_caravel", "timber_grade": "green_timber", "ship_name": "Leaky Swift"})
	var vid1 := int(l1["vessel_id"])
	sim.submit_command(1, &"shipyard_advance_or_launch", {"vessel_id": vid1, "action": "advance_stage"})
	sim.submit_command(1, &"shipyard_advance_or_launch", {"vessel_id": vid1, "action": "advance_stage"})
	sim.submit_command(1, &"shipyard_advance_or_launch", {"vessel_id": vid1, "action": "launch"})

	# Trigger live WeatherClimateSim Winter Storm Gale (wind 28.0 kts = 280 dkts)!
	wth.set_weather_override("storm", "Winter", 16, 280, 180, -25, 9400, 90)
	var wear0 := sim.apply_voyage_wear(0, vid0, 20)
	var wear1 := sim.apply_voyage_wear(1, vid1, 20)
	var base_spd0 := int(wear0["base_speed_dkts"])
	var fouled_spd0 := int(wear0["effective_speed_dkts"])

	_check(bool(wear0["ok"]) and bool(wear0["is_gale"]) and int(wear0["hull_fouling_bp"]) == 10000 \
			and int(wear0["fouling_drag_bp"]) == 3500 and fouled_spd0 < base_spd0 \
			and int(wear0["gale_damage_hp"]) > 0 and int(wear1["active_leaks"]) > 0 \
			and int(wear1["hull_integrity_bp"]) < int(wear0["hull_integrity_bp"]),
		"G3.1: Marine barnacle fouling cuts sail speed -35% & Winter Storm Gale inflicts heavy wear + Green-Timber leaks",
		"foul=%dbp drag=%dbp spd=%d->%d dkts gale_dmg0=%d grn_leaks=%d" % [
			int(wear0["hull_fouling_bp"]), int(wear0["fouling_drag_bp"]), base_spd0, fouled_spd0,
			int(wear0["gale_damage_hp"]), int(wear1["active_leaks"])])

	# Careening Beach Pitch/Oakum Refit on Slot 0 & Slot 1 -> fouling=0, leaks=0, hull=100%, full speed + 0 cp drift!
	var coin_pre := sim.total_economy_coin_cp()
	var ref0 := sim.submit_command(0, &"shipyard_careen_refit", {"vessel_id": vid0})
	var ref1 := sim.submit_command(1, &"shipyard_careen_refit", {"vessel_id": vid1})
	var coin_post := sim.total_economy_coin_cp()
	var v0_post := sim.get_vessel(vid0)
	var v1_post := sim.get_vessel(vid1)

	_check(bool(ref0["ok"]) and int(ref0["hull_fouling_bp"]) == 0 and int(ref0["fouling_drag_bp"]) == 0 \
			and int(ref0["effective_speed_dkts"]) == base_spd0 and int(v0_post["hull_hp"]) == int(v0_post["max_hull_hp"]) \
			and int(v0_post["hull_integrity_bp"]) == 10000 and int(v1_post["active_leaks"]) == 0 \
			and coin_pre == coin_post,
		"G3.2: Careening Beach pitch/caulk refit clears fouling to 0, caulks leaks, restores 100% HP & full speed (0 cp drift)",
		"spd=%d->%d dkts hp=%d/%d leaks=%d->0 drift=%d" % [
			int(ref0["prev_speed_dkts"]), int(ref0["effective_speed_dkts"]),
			int(v0_post["hull_hp"]), int(v0_post["max_hull_hp"]), int(ref1["leaks_caulked"]), coin_post - coin_pre])

	# Live SailingNavalSim sync & cross-slot refit guard!
	var ss1 := sailing.get_ship(int(v1_post["sailing_ship_id"]))
	var cross_ref := sim.submit_command(1, &"shipyard_careen_refit", {"vessel_id": vid0})
	_check(not ss1.is_empty() and int(ss1["leaks"]) == 0 and int(round(float(ss1["hull_hp"]))) == int(v1_post["max_hull_hp"]) \
			and (not bool(cross_ref["ok"])) and String(cross_ref["error"]) == "vessel_not_owned_by_slot",
		"G3.3: Careening refit syncs live SailingNavalSim ship & rejects cross-slot unauthorized refit",
		"sailing_leaks=%d cross_err='%s'" % [int(ss1["leaks"]), String(cross_ref["error"])])

	_digest_parts.append(["g3_fouling_careen", sim.state_hash(), fouled_spd0, int(ref0["refit_cost_cp"])])


# ===================================================================== Gate G4: Letters of Marque, Prize Court (80/20), Piracy & Blockades

func _gate_g4_marques_prize_court_piracy_and_naval_blockades() -> void:
	print("\n[Gate G4] Promoted $i64 Letters of Marque, Legal 80/20 Prize Court, Black-Flag Piracy & Live Port Blockades")
	var ch := _make_live_chronicle(97)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 97)
	tsim.notice_feed = nf
	var astro := AstronomyOmensSim.new(WORLD_SEED + 7, 14 * 1440, "clear")
	var ledger := ItemLedger.new(null, WORLD_SEED + 7, 104, 14 * 1440)
	ledger.join_player(0, 74001, "Admiral Hawke", "Port Royalmere", "imperial", 5000)
	ledger.join_player(1, 74002, "Red Calico", "Port Royalmere", "fjordfolk", 5000)

	# Wire live MaritimeShippingSim + WorldSilhouettes + M8EconomySiege!
	var msim := MaritimeShippingSim.new(WORLD_SEED + 7, 14 * 1440)
	msim.attach_notice_feed(nf)
	msim.sync_from_chronicle(ch)

	var ws := WorldSilhouettes.new(WORLD_SEED + 7)
	ws.seed_from_chronicle(ch)
	var econ := M8EconomySiege.new(ws, WORLD_SEED + 7)
	econ.attach_notice_feed(nf)

	var sim := ShipyardArmadaSim.new(WORLD_SEED + 7, 14 * 1440, 104)
	sim.attach_notice_feed(nf)
	sim.attach_trial_sim(tsim)
	sim.attach_astronomy_sim(astro)
	sim.attach_item_ledger(ledger)
	sim.attach_maritime_sim(msim)
	sim.attach_economy_sim(econ)
	sim.sync_from_chronicle(ch)

	var rids := sim.list_realm_ids()
	var crown_r := rids[0]
	var enemy_r := rids[1]
	var neutral_r := rids[2]
	sim.join_slot(0, 74001, "Admiral Hawke", crown_r, 5000)
	sim.join_slot(1, 74002, "Red Calico", crown_r, 5000)

	var dy0 := sim.list_dockyard_ids()[0]
	# Build & launch Slot 0 Royal Carrack + Slot 1 Fast Caravel
	var v0_id := _build_and_launch(sim, 0, dy0, "royal_carrack", "seasoned_oak", "HMS Sovereign")
	var v1_id := _build_and_launch(sim, 1, dy0, "fast_caravel", "green_timber", "Black Gull")

	# G4.1: Issue promoted $i64 Letter of Marque vs Warring Enemy + NegControl rejecting Marque vs Neutral!
	var bad_mq := sim.submit_command(0, &"shipyard_admiralty_action", {"action": "issue_marque", "target_realm_id": neutral_r})
	var good_mq := sim.submit_command(0, &"shipyard_admiralty_action", {"action": "issue_marque", "target_realm_id": enemy_r, "duration_days": 90})
	var mq_item_id := int(good_mq.get("marque_item_id", 0))
	var mq_item := ledger.get_item(0, mq_item_id)

	_check((not bool(bad_mq["ok"])) and String(bad_mq["error"]) == "realms_not_at_war" \
			and bool(good_mq["ok"]) and mq_item_id > RealmRng.MAX_JSON_SAFE_INT and mq_item != null and mq_item.promoted,
		"G4.1: Promoted $i64 Crown Letter of Marque minted for warring rival; NegControl rejects neutral target",
		"marque_item=0x%s neutral_err='%s'" % [RealmRng.to_hex64(mq_item_id).substr(0, 10), String(bad_mq["error"])])

	# G4.2: Legal Admiralty Prize Court adjudication (exact 8000/2000 bp split, 0 cp conservation drift!)
	var enemy_port := sim._first_settlement_for_realm(enemy_r)
	var pre_s0_coin := int(sim.get_slot_state(0)["coin_cp"])
	var pre_crown := sim.crown_admiralty_treasury_cp
	var prize_r := sim.submit_command(0, &"shipyard_admiralty_action", {
		"action": "raid_merchant",
		"vessel_id": v0_id,
		"target_port_id": enemy_port,
		"target_realm_id": enemy_r,
		"cargo_value_cp": 1255,  # odd number to stress-test exact zero-drift integer split!
	})
	var post_s0_coin := int(sim.get_slot_state(0)["coin_cp"])
	var post_crown := sim.crown_admiralty_treasury_cp
	var cap_share := int(prize_r["captain_share_cp"])
	var crw_fifth := int(prize_r["crown_fifth_cp"])

	_check(bool(prize_r["ok"]) and String(prize_r["verdict"]) == "legal_prize_awarded" \
			and (not bool(prize_r["piracy_condemned"])) and cap_share == 1004 and crw_fifth == 251 \
			and (cap_share + crw_fifth) == 1255 and (post_s0_coin - pre_s0_coin) == cap_share \
			and (post_crown - pre_crown) == crw_fifth and int(sim.get_slot_state(0)["piracy_bounty_cp"]) == 0 \
			and int(sim.get_slot_state(0)["admiralty_glory"]) > 0,
		"G4.2: Legal Admiralty Prize Court pays exact 80/20 split (1004+251=1255 cp, 0 drift!) + glory & NoticeFeed gazette",
		"captain=%d crown_fifth=%d glory=%d" % [cap_share, crw_fifth, int(sim.get_slot_state(0)["admiralty_glory"])])

	# G4.3: Neutral Raid by Slot 1 AND Revoked-Marque Raid both trigger `piracy_condemned` + TrialSim + Hunter-Killer!
	var neutral_port := sim._first_settlement_for_realm(neutral_r)
	var pir_neutral := sim.submit_command(1, &"shipyard_admiralty_action", {
		"action": "raid_merchant",
		"vessel_id": v1_id,
		"target_port_id": neutral_port,
		"target_realm_id": neutral_r,
		"cargo_value_cp": 900,
	})
	var ts1 := tsim.get_slot_status(1)
	var s1_toasts := nf.get_toasts(1)

	# Also test revoked Marque negative control on a fresh slot 2!
	sim.join_slot(2, 74003, "Captain Revoked", crown_r, 4000)
	var v2_id := _build_and_launch(sim, 2, dy0, "knarr_longship", "seasoned_oak", "HMS Grey")
	var mq2 := sim.submit_command(2, &"shipyard_admiralty_action", {"action": "issue_marque", "target_realm_id": enemy_r})
	sim.submit_command(2, &"shipyard_admiralty_action", {"action": "revoke_marque", "marque_id": int(mq2["marque_id"])})
	var pir_revoked := sim.submit_command(2, &"shipyard_admiralty_action", {
		"action": "raid_merchant",
		"vessel_id": v2_id,
		"target_port_id": enemy_port,
		"target_realm_id": enemy_r,
		"cargo_value_cp": 800,
		"marque_id": int(mq2["marque_id"]),
	})

	_check(bool(pir_neutral["ok"]) and bool(pir_neutral["piracy_condemned"]) \
			and bool(pir_neutral["black_flag_pirate"]) and bool(pir_neutral["port_entry_banned"]) \
			and bool(pir_neutral["hang_at_yardarm_writ"]) and int(pir_neutral["hunter_frigate_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and bool(ts1["wanted"]) and int(ts1["bounty_cp"]) == int(pir_neutral["bounty_added_cp"]) \
			and not s1_toasts.is_empty() \
			and bool(pir_revoked["piracy_condemned"]) and String(pir_revoked["reason"]) == "marque_revoked",
		"G4.3: Neutral & Revoked-Marque raids trigger `piracy_condemned` -> TrialSim Bounty, Port Ban, Yardarm Writ & Hunter Frigate",
		"bounty=%d cp trial_wanted=%s revoked_reason='%s'" % [
			int(pir_neutral["bounty_added_cp"]), str(ts1["wanted"]), String(pir_revoked["reason"])])

	# G4.4: Live Naval Port Blockade coupling into MaritimeShippingSim AND M8EconomySiege!
	var blk_port := enemy_port
	if not msim.ports.has(blk_port) or not econ.market_schedules.has(blk_port):
		for pid: int in ShipyardArmadaSim._sorted_int_keys(msim.ports):
			if econ.market_schedules.has(pid):
				blk_port = pid
				break
	var pre_m_grain := msim.get_port_price_bps(blk_port, "grain")
	var pre_m_stock := int(((msim.ports[blk_port] as Dictionary)["stock"] as Dictionary)["grain"])
	var pre_m8 := econ.compute_market_snapshot(blk_port)

	var blk_r := sim.submit_command(0, &"shipyard_naval_blockade", {
		"vessel_id": v0_id, "target_port_id": blk_port, "action": "impose"
	})
	var blk_tick := sim.submit_command(0, &"shipyard_naval_blockade", {
		"vessel_id": v0_id, "target_port_id": blk_port, "action": "tick_pressure"
	})
	var post_m_grain := msim.get_port_price_bps(blk_port, "grain")
	var post_m_stock := int(((msim.ports[blk_port] as Dictionary)["stock"] as Dictionary)["grain"])
	var post_m8 := econ.compute_market_snapshot(blk_port)
	var lift_r := sim.submit_command(0, &"shipyard_naval_blockade", {
		"vessel_id": v0_id, "target_port_id": blk_port, "action": "lift"
	})
	var lifted_m8 := econ.compute_market_snapshot(blk_port)

	_check(bool(blk_r["ok"]) and int(blk_r["blockade_efficiency_bp"]) >= 5000 and bool(blk_tick["ok"]) \
			and post_m_grain > pre_m_grain and post_m_stock < pre_m_stock \
			and bool(post_m8["embargoed"]) and float(post_m8["effective_grain_price"]) > float(pre_m8["effective_grain_price"]) \
			and int(post_m8["caravan_count"]) == 0 and bool(lift_r["ok"]) and (not bool(lifted_m8["embargoed"])),
		"G4.4: Naval Port Blockade chokes MaritimeShippingSim imports & spikes M8EconomySiege embargo/famine prices, then lifts cleanly",
		"eff=%dbp grain_bps=%d->%d stock=%d->%d m8_grain=%.2f->%.2f" % [
			int(blk_r["blockade_efficiency_bp"]), pre_m_grain, post_m_grain, pre_m_stock, post_m_stock,
			float(pre_m8["effective_grain_price"]), float(post_m8["effective_grain_price"])])

	_digest_parts.append(["g4_marque_blockade", sim.state_hash(), post_m_grain, int(pir_neutral["bounty_added_cp"])])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_strict_2p_coop_privateer_vs_pirate_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Legal Royal Privateer Admiral vs Slot 1 Black-Flag Buccaneer)")
	var ch := _make_live_chronicle(97)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 97)
	tsim.notice_feed = nf
	var astro := AstronomyOmensSim.new(WORLD_SEED + 19, 14 * 1440, "clear")
	var wth := WeatherClimateSim.new(WORLD_SEED + 19, "wetland_coastal", 14 * 1440)
	var msim := MaritimeShippingSim.new(WORLD_SEED + 19, 14 * 1440)
	msim.sync_from_chronicle(ch)
	var ledger := ItemLedger.new(null, WORLD_SEED + 19, 104, 14 * 1440)
	ledger.join_player(0, 75001, "Admiral Vance", "Port Royalmere", "imperial", 5000)
	ledger.join_player(1, 75002, "Buccaneer Drake", "Port Royalmere", "fjordfolk", 5000)

	var sim := ShipyardArmadaSim.new(WORLD_SEED + 19, 14 * 1440, 104)
	sim.attach_notice_feed(nf)
	sim.attach_trial_sim(tsim)
	sim.attach_astronomy_sim(astro)
	sim.attach_weather_sim(wth)
	sim.attach_maritime_sim(msim)
	sim.attach_item_ledger(ledger)
	sim.sync_from_chronicle(ch)

	var rids := sim.list_realm_ids()
	sim.join_slot(0, 75001, "Admiral Vance", rids[0], 5000)
	sim.join_slot(1, 75002, "Buccaneer Drake", rids[0], 5000)
	var dy0 := sim.list_dockyard_ids()[0]

	# Slot 0: Royal Privateer Admiral -> Seasoned-Oak Royal Carrack launched on Spring Tide -> Letter of Marque -> Legal Prize + Blockade!
	sim.set_tick(14 * 1440)
	var v0 := _build_and_launch(sim, 0, dy0, "royal_carrack", "seasoned_oak", "HMS Crown Sovereign")
	var mq0 := sim.submit_command(0, &"shipyard_admiralty_action", {"action": "issue_marque", "target_realm_id": rids[1]})
	var enemy_port := sim._first_settlement_for_realm(rids[1])
	sim.submit_command(0, &"shipyard_admiralty_action", {
		"action": "raid_merchant", "vessel_id": v0, "target_port_id": enemy_port,
		"target_realm_id": rids[1], "cargo_value_cp": 1400,
	})
	sim.submit_command(0, &"shipyard_naval_blockade", {"vessel_id": v0, "target_port_id": enemy_port, "action": "impose"})

	# Slot 1: Black-Flag Buccaneer -> rushed Green-Timber Caravel (sprung leak!) raids neutral merchant -> Black-Flag Pirate!
	sim.set_tick(7 * 1440)
	var v1 := _build_and_launch(sim, 1, dy0, "fast_caravel", "green_timber", "Dread Barnacle")
	sim.apply_voyage_wear(1, v1, 8, "clear")
	var neutral_port := sim._first_settlement_for_realm(rids[2])
	sim.submit_command(1, &"shipyard_admiralty_action", {
		"action": "raid_merchant", "vessel_id": v1, "target_port_id": neutral_port,
		"target_realm_id": rids[2], "cargo_value_cp": 1100,
	})

	var s0 := sim.get_slot_state(0)
	var s1 := sim.get_slot_state(1)
	var t0 := tsim.get_slot_status(0)
	var t1 := tsim.get_slot_status(1)
	var v1_d := sim.get_vessel(v1)

	_check((not bool(s0["black_flag_pirate"])) and (not bool(s0["port_entry_banned"])) \
			and int(s0["piracy_bounty_cp"]) == 0 and (s0["hunter_frigate_ids"] as Array).is_empty() \
			and int(s0["legal_prizes_won"]) == 1 and int(s0["blockades_imposed"]) == 1 \
			and (not bool(t0["wanted"])) and int(t0["bounty_cp"]) == 0 \
			and bool(s1["black_flag_pirate"]) and bool(s1["port_entry_banned"]) and bool(s1["hang_at_yardarm_writ"]) \
			and int(s1["piracy_bounty_cp"]) > 0 and not (s1["hunter_frigate_ids"] as Array).is_empty() \
			and bool(t1["wanted"]) and int(t1["bounty_cp"]) > 0 and int(v1_d["active_leaks"]) > 0,
		"G5.1: 2P Co-op isolation — Slot 0 Legal Privateer Admiral (0 bounty, legal prize, blockade) vs Slot 1 Black-Flag Buccaneer (ZERO bleed!)",
		"s0_bounty=%d s0_prizes=%d | s1_bounty=%d s1_leaks=%d s1_frigates=%d" % [
			int(s0["piracy_bounty_cp"]), int(s0["legal_prizes_won"]),
			int(s1["piracy_bounty_cp"]), int(v1_d["active_leaks"]), (s1["hunter_frigate_ids"] as Array).size()])

	# G5.2: Cross-slot isolation guards & Black-Flag Pirate Admiralty/Dockyard lockout!
	var steal_blk := sim.submit_command(1, &"shipyard_naval_blockade", {"vessel_id": v0, "target_port_id": enemy_port, "action": "lift"})
	var steal_rev := sim.submit_command(1, &"shipyard_admiralty_action", {"action": "revoke_marque", "marque_id": int(mq0["marque_id"])})
	var pir_marque := sim.submit_command(1, &"shipyard_admiralty_action", {"action": "issue_marque", "target_realm_id": rids[1]})
	var pir_dock := sim.submit_command(1, &"shipyard_lay_keel", {"dockyard_id": dy0, "vessel_class": "knarr_longship", "timber_grade": "seasoned_oak"})

	_check((not bool(steal_blk["ok"])) and (not bool(steal_rev["ok"])) \
			and String(pir_marque.get("error", "")) == "pirate_barred_from_admiralty" \
			and String(pir_dock.get("error", "")) == "pirate_port_entry_banned",
		"G5.2: Cross-slot hijacking rejected & Black-Flag Pirate strictly barred from Royal Admiralty and Royal Dockyard",
		"marque_err='%s' dock_err='%s'" % [String(pir_marque.get("error", "")), String(pir_dock.get("error", ""))])

	_digest_parts.append(["g5_2p_isolation", sim.state_hash()])


# ===================================================================== Gate G6: Format-3 .rlmsav $i64 Round-Trip & Static Hygiene

func _gate_g6_format3_save_roundtrip_i64_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict/import_state_dict, Format-3 .rlmsav Round-Trip & Static Hygiene")
	var ch := _make_live_chronicle(97)
	var astro := AstronomyOmensSim.new(WORLD_SEED + 59, 14 * 1440, "clear")
	var ledger := ItemLedger.new(null, WORLD_SEED + 59, 104, 14 * 1440)
	ledger.join_player(0, 76001, "Admiral Save", "Port Royalmere", "imperial", 4000)
	ledger.join_player(1, 76002, "Pirate Save", "Port Royalmere", "fjordfolk", 4000)

	var sim := ShipyardArmadaSim.new(WORLD_SEED + 59, 14 * 1440, 104)
	sim.attach_astronomy_sim(astro)
	sim.attach_item_ledger(ledger)
	sim.sync_from_chronicle(ch)
	var rids := sim.list_realm_ids()
	sim.join_slot(0, 76001, "Admiral Save", rids[0], 4500)
	sim.join_slot(1, 76002, "Pirate Save", rids[0], 4500)
	var dy0 := sim.list_dockyard_ids()[0]
	var v0 := _build_and_launch(sim, 0, dy0, "royal_carrack", "seasoned_oak", "HMS Persistence")
	var mq0 := sim.submit_command(0, &"shipyard_admiralty_action", {"action": "issue_marque", "target_realm_id": rids[1]})
	var enemy_port := sim._first_settlement_for_realm(rids[1])
	sim.submit_command(0, &"shipyard_naval_blockade", {"vessel_id": v0, "target_port_id": enemy_port, "action": "impose"})

	# 1. export_state_dict / import_state_dict round-trip + tamper rejection
	var snap := sim.export_state_dict(true)
	var rt_dict := ShipyardArmadaSim.new(1, 0, 1)
	var imp_ok := rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["crown_admiralty_treasury_cp"] = 9999999
	var imp_bad := ShipyardArmadaSim.new(1, 0, 1).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and rt_dict.state_hash() == sim.state_hash() and rt_dict.world_seed == WORLD_SEED + 59 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"G6.1: export_state_dict / import_state_dict lossless $i64 round-trip & checksum tamper rejection",
		"hash=%s tamper='%s'" % [rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip (`TRVL` + `LDGR`) with literal "$i64" tags + corrupt magic/CRC rejection!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://shipyards_format3_test.rlmsav"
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

	var ledger_rt := ItemLedger.new(null, WORLD_SEED + 59, 104, 14 * 1440)
	var unp := ShipyardArmadaSim.unpack_format3_envelope(disk_bytes, ledger_rt)
	var sim_rt: ShipyardArmadaSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := ShipyardArmadaSim.unpack_format3_envelope(bad_magic)
	var r_bc := ShipyardArmadaSim.unpack_format3_envelope(bad_crc)

	var mq_id := int(mq0["marque_id"])
	var mq_item_id := int(mq0["marque_item_id"])
	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null and found_i64 \
		and bool(unp["ledger_restored"]) and ledger_rt.get_item(0, mq_item_id) != null \
		and sim_rt.state_hash() == sim.state_hash() and sim_rt.world_seed == WORLD_SEED + 59 \
		and sim_rt.vessels.has(v0) and sim_rt.marques.has(mq_id) and sim_rt.blockades.has(enemy_port) \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip (TRVL+LDGR) + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts in game/world/shipyards/**
	var files := _list_gd_files("res://world/shipyards")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY" + "_[A-Z0-9_]+|MOUSE_BUTTON" + "_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_" + "player\\s*\\(")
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

	_digest_parts.append(["g6_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(v0), RealmRng.to_hex64(mq_id)])


# ===================================================================== Shared Verification Helpers

func _build_and_launch(sim: ShipyardArmadaSim, slot_id: int, dy_id: int, vc: String, tg: String, sname: String) -> int:
	var lr := sim.submit_command(slot_id, &"shipyard_lay_keel", {
		"dockyard_id": dy_id, "vessel_class": vc, "timber_grade": tg, "ship_name": sname
	})
	var vid := int(lr["vessel_id"])
	sim.submit_command(slot_id, &"shipyard_advance_or_launch", {"vessel_id": vid, "action": "advance_stage"})
	sim.submit_command(slot_id, &"shipyard_advance_or_launch", {"vessel_id": vid, "action": "advance_stage"})
	sim.submit_command(slot_id, &"shipyard_advance_or_launch", {"vessel_id": vid, "action": "launch"})
	return vid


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
