extends SceneTree
## Integrated Headless 25-Gate Suite for Underworld Thieves' Guilds, Smuggling Coves,
## Fences, Lockpicking & Watchman Heists (`game/people/underworld/`).
##
## Run TWICE after `--import` for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://people/underworld/tests/test_underworld_heists_integrated.gd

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
	print("=== REALMGDX UNDERWORLD THIEVES' GUILDS, SMUGGLING & WATCHMAN HEISTS GATE SUITE ===")

	UnderworldHeistSim.ensure_commands_registered()

	_gate_g1_commands_and_16_underworld_dioramas()
	_gate_g2_chronicle_syndicates_casing_lockpicking_and_tribute()
	_gate_g3_astronomy_weather_stealth_heist_coupling()
	_gate_g4_item_ledger_hot_goods_confiscation_vs_fence_laundering()
	_gate_g5_fog_smuggling_vs_customs_seizure_and_2p_isolation()
	_gate_g6_format3_save_roundtrip_i64_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== UNDERWORLD GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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


# ===================================================================== Gate G1: CommandOps & 4x4=16 Underworld Voxel Dioramas

func _gate_g1_commands_and_16_underworld_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped CommandOps (CommandBus) & 4 Underworld Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in UnderworldHeistSim.UNDERWORLD_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"underworld_execute_heist", {"vault_id": 12345})

	# Verify live PlayerSlots + CommandBus dispatch routes directly into UnderworldHeistSim!
	var pslots := PlayerSlots.new()
	var s0_idx := pslots.join(91001, 0, 0)
	var bus := CommandBus.new(pslots)
	var sim_bus := UnderworldHeistSim.new(WORLD_SEED, 22 * 60, 104)
	sim_bus.join_slot(s0_idx, 91001, "Vesper_Bus", 1000, 60, 60)
	var bus_dispatched := [0]
	bus.sim_sink = func(c: GameCommand) -> void:
		var r := sim_bus.execute_command(c)
		if bool(r.get("ok", false)):
			bus_dispatched[0] = int(bus_dispatched[0]) + 1
	var first_vid := sim_bus.list_vault_ids()[0]
	var cmd := GameCommand.make(91001, &"underworld_case_vault", {"vault_id": first_vid}, s0_idx, 1)
	var sub_err := bus.submit(cmd)
	var flushed := bus.flush()

	_check(cmds_ok and UnderworldHeistSim.UNDERWORLD_COMMANDS.size() == 5 and bad_args != "" \
			and sub_err == "" and flushed == 1 and int(bus_dispatched[0]) == 1,
		"G1.1: All 5 slot-scoped CommandOps registered, schema enforced & routed via PlayerSlots/CommandBus",
		"ops=%d bus_flushed=%d bad_arg='%s'" % [UnderworldHeistSim.UNDERWORLD_COMMANDS.size(), flushed, bad_args])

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

	for i in UnderworldVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = UnderworldVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := UnderworldVoxelBuilder.plan_for({"diorama_id": did, "seed": 8300 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], UnderworldVoxelBuilder.GROUND_PAD_DEPTH)
			var res := UnderworldVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := UnderworldVoxelBuilder.plan_for({"diorama_id": did, "seed": 8300 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], UnderworldVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := UnderworldVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], UnderworldVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := UnderworldVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1 4-way %-27s" % did,
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and north_hashes.size() == 4 and max_pal < 255 and cloth_all_ok and heraldry_all_ok,
		"G1.6: All 16 underworld builds verified — 4/4 distinct dioramas, 0 floaters, 0 overflow, matte cloth §3.4 & Heraldry RoT",
		"builds=%d distinct=%d/4 max_pal=%d/255 cloth=%s rot=%s" % [
			total_builds, north_hashes.size(), max_pal, str(cloth_all_ok), str(heraldry_all_ok)])

	# Negative Controls: injected floating voxel, lot overflow & swaying velvet cloth MUST be caught!
	var nc_p := UnderworldVoxelBuilder.plan_for({"diorama_id": &"noble_vault_heist_chamber", "seed": 8399})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], UnderworldVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := UnderworldVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"dstone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 60, nc_o.y + 68, nc_o.z + 82, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 10, nc_o.z + 24, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"velvet_crimson"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.45
	var cloth_neg := UnderworldVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying crimson velvet caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Syndicates, Vault Casing, Lockpicking & Tribute

func _gate_g2_chronicle_syndicates_casing_lockpicking_and_tribute() -> void:
	print("\n[Gate G2] Live Chronicle Syndicate Anchoring, Vault Casing, Lockpicking Tumblers & Syndicate Tribute")
	var ch := _make_live_chronicle(97)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 22 * 60)
	ledger.join_player(0, 92001, "Vesper the Shadow", "Aldermark", "imperial", 1500)
	ledger.join_player(1, 92002, "Knuckles Brann", "Aldermark", "hearthfolk", 1500)

	var sim := UnderworldHeistSim.new(WORLD_SEED, 22 * 60, 104)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	var sync_r := sim.sync_from_chronicle(ch)

	var syns := sim.list_syndicates()
	var rot_ok := true
	for sy: Dictionary in syns:
		var val := HeraldryGenerator.validate_arms(sy["arms"] as Dictionary)
		if not bool(val["rule_of_tincture_ok"]) or (sy["shadow_caches"] as Array).is_empty():
			rot_ok = false
	_check(bool(sync_r["ok"]) and sim.chronicle_bound and syns.size() == 3 \
			and sim.list_vault_ids().size() >= 4 and sim.list_cove_ids().size() >= 2 and rot_ok,
		"G2.1: Live C++ Chronicle anchors all 3 Syndicates, target vaults, coastal coves & RoT Heraldry seals",
		"setls=%d syns=%d vaults=%d coves=%d" % [
			int(sync_r["settlements_loaded"]), syns.size(), sim.list_vault_ids().size(), sim.list_cove_ids().size()])

	sim.join_slot(0, 92001, "Vesper the Shadow", 1600, 68, 72)
	sim.join_slot(1, 92002, "Knuckles Brann", 1600, 42, 35)

	var royal_v := sim.get_vault_by_code("royal_signet_vault")
	var royal_vid := int(royal_v["vault_id"])
	var case_r := sim.submit_command(0, &"underworld_case_vault", {"vault_id": royal_vid})
	var dos: Dictionary = case_r.get("dossier", {})
	_check(bool(case_r["ok"]) and int(dos.get("lock_grade", 0)) == 4 \
			and int(dos.get("patrol_interval_ticks", 0)) > 0 and int(dos.get("casing_stealth_bonus_bp", 0)) == 2200,
		"G2.2: Vault casing maps guard patrol interval, Grade-4 tumblers, trap threshold & chalk mark",
		"grade=%d patrol=%dt bonus=%dbp" % [
			int(dos["lock_grade"]), int(dos["patrol_interval_ticks"]), int(dos["casing_stealth_bonus_bp"])])

	# Lockpick tumbler test:
	#   (A) Slot 1 attempts Grade-4 Royal Vault with `rusty_pick` -> MUST SNAP (`pick_snapped == true`, lock NOT opened!)
	#   (B) Slot 0 buys a promoted `$i64` Masterwork Skeleton Pick -> cleanly opens all 4 tumblers (`pick_snapped == false`) + tool wear recorded!
	var astro := AstronomyOmensSim.new(WORLD_SEED, 22 * 60, "fog")
	var wth := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 22 * 60)
	wth.set_weather_override("fog", "Autumn", 22)
	sim.attach_astronomy_sim(astro)
	sim.attach_weather_sim(wth)
	sim.set_tick(22 * 60)  # Day 0, 22:00 -> New Moon + Fog!

	var snap_r := sim.submit_command(1, &"underworld_execute_heist", {"vault_id": royal_vid, "pick_tier": "rusty_pick"})
	var no_pick_r := sim.submit_command(0, &"underworld_execute_heist", {"vault_id": royal_vid, "pick_tier": "masterwork_skeleton_pick"})
	var buy_pick := sim.submit_command(0, &"underworld_pay_tribute", {"syndicate_id": "gutter_crowns", "action": "buy_masterwork_pick"})
	var pick_id := int(buy_pick.get("pick_item_id", 0))
	var pick_before := ledger.get_item(0, pick_id)
	var dur_before := int(pick_before.condition["durability_hits"]) if pick_before != null else 0
	var mw_r := sim.submit_command(0, &"underworld_execute_heist", {"vault_id": royal_vid, "pick_tier": "masterwork_skeleton_pick"})
	var dur_after := int(pick_before.condition["durability_hits"]) if pick_before != null else 0

	_check((not bool(snap_r["ok"])) and bool(snap_r["pick_snapped"]) and not bool(snap_r["lock_opened"]) \
			and String(no_pick_r.get("error", "")) == "missing_masterwork_skeleton_pick" \
			and bool(buy_pick["ok"]) and pick_id > RealmRng.MAX_JSON_SAFE_INT and pick_before != null and pick_before.promoted \
			and bool(mw_r["ok"]) and bool(mw_r["lock_opened"]) and (not bool(mw_r["pick_snapped"])) \
			and int(mw_r["tumblers_picked"]) == 4 and dur_after < dur_before,
		"G2.3: Rusty pick snaps on Grade-4 tumblers vs promoted $i64 Masterwork Skeleton Pick cleanly picks + records wear",
		"snap=%s mw_tumblers=%d dur=%d->%d pick=0x%s" % [
			str(snap_r["pick_snapped"]), int(mw_r["tumblers_picked"]), dur_before, dur_after, RealmRng.to_hex64(pick_id).substr(0, 10)])

	# Syndicate Tribute: Slot 0 pays guild tithe (standing rises) vs Slot 1 defaults tithe -> Enforcer Retaliation + Fence lockout + NoticeFeed alert!
	var stand0_pre := int((sim.get_slot_state(0)["syndicate_standing_bp"] as Dictionary)["velvet_hand_ring"])
	var pay_r := sim.submit_command(0, &"underworld_pay_tribute", {"syndicate_id": "velvet_hand_ring", "action": "pay_tithe"})
	var stand0_post := int((sim.get_slot_state(0)["syndicate_standing_bp"] as Dictionary)["velvet_hand_ring"])

	var stand1_pre := int((sim.get_slot_state(1)["syndicate_standing_bp"] as Dictionary)["gutter_crowns"])
	var def_r := sim.submit_command(1, &"underworld_pay_tribute", {"syndicate_id": "gutter_crowns", "action": "default_tithe"})
	var stand1_post := int((sim.get_slot_state(1)["syndicate_standing_bp"] as Dictionary)["gutter_crowns"])
	var s1_toasts := nf.get_toasts(1)

	_check(bool(pay_r["ok"]) and stand0_post > stand0_pre and not bool(pay_r["enforcer_lockout"]) \
			and bool(def_r["ok"]) and bool(def_r["enforcer_retaliation"]) and bool(def_r["enforcer_lockout"]) \
			and stand1_post < stand1_pre and not s1_toasts.is_empty(),
		"G2.4: Syndicate tithe boosts standing vs tribute default triggers Enforcer Retaliation, Fence lockout & NoticeFeed alert",
		"s0_stand=%d->%d s1_stand=%d->%d retaliations=%d" % [
			stand0_pre, stand0_post, stand1_pre, stand1_post, int(sim.get_slot_state(1)["enforcer_retaliations"])])

	_digest_parts.append(["g2_syndicates_lockpick", RealmRng.to_hex64(pick_id), dur_after, sim.state_hash()])


# ===================================================================== Gate G3: Live AstronomySim + WeatherClimateSim + StealthSim Coupling

func _gate_g3_astronomy_weather_stealth_heist_coupling() -> void:
	print("\n[Gate G3] Live AstronomyOmensSim + WeatherClimateSim + StealthSim Heist Coupling (New Moon+Fog vs Full Moon+Clear)")
	var ch := _make_live_chronicle(97)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 97)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, WORLD_SEED + 11, 104, 22 * 60)
	ledger.join_player(0, 93001, "Vesper_Ghost", "Aldermark", "imperial", 2000)
	ledger.join_player(1, 93002, "Brann_Loud", "Aldermark", "hearthfolk", 2000)

	var astro := AstronomyOmensSim.new(WORLD_SEED + 11, 22 * 60, "fog")
	var wth := WeatherClimateSim.new(WORLD_SEED + 11, "temperate_meadow", 22 * 60)
	var stealth := StealthSim.new(97, 0.25, 0.10)
	stealth.add_observer(901, "Vault Nightwatch Captain", "guard", Vector3(2.2, 0.0, 4.4), Vector3(0.4, 0.0, -0.9))

	var sim := UnderworldHeistSim.new(WORLD_SEED + 11, 22 * 60, 104)
	sim.attach_astronomy_sim(astro)
	sim.attach_weather_sim(wth)
	sim.attach_stealth_sim(stealth, null)
	sim.attach_item_ledger(ledger)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 93001, "Vesper_Ghost", 2000, 68, 74)
	sim.join_slot(1, 93002, "Brann_Loud", 2000, 38, 35)

	var vault_d := sim.get_vault_by_code("royal_signet_vault")
	var vid := int(vault_d["vault_id"])
	sim.submit_command(0, &"underworld_case_vault", {"vault_id": vid})
	sim.submit_command(0, &"underworld_pay_tribute", {"syndicate_id": "velvet_hand_ring", "action": "buy_masterwork_pick"})

	# Window A: Day 0 @ 22:00 (NEW MOON: illum=0 bp) + FOG (vis < 100m)
	wth.set_weather_override("fog", "Autumn", 22)
	sim.set_tick(0 * 1440 + 22 * 60)
	var env_dark := sim.evaluate_heist_environment(0, vid)

	# Window B: Day 14 @ 22:00 (FULL MOON: illum=10000 bp) + CLEAR (vis >= 500m)
	wth.set_weather_override("clear", "Autumn", 22)
	sim.set_tick(14 * 1440 + 22 * 60)
	var env_bright := sim.evaluate_heist_environment(1, vid)

	_check(String(env_dark["lunar_phase"]) == "new_moon" and int(env_dark["lunar_illumination_bps"]) == 0 \
			and String(env_dark["weather_state"]) == "fog" and int(env_dark["astro_shadow_bonus_bp"]) >= 2000 \
			and String(env_bright["lunar_phase"]) == "full_moon" and int(env_bright["lunar_illumination_bps"]) == 10000 \
			and String(env_bright["weather_state"]) == "clear" and int(env_bright["moon_glare_penalty_bp"]) == 2200 \
			and int(env_dark["stealth_exposure_bp"]) < int(env_bright["stealth_exposure_bp"]),
		"G3.1: Live AstronomySim + WeatherClimateSim + StealthSim: New-Moon+Fog exposure strictly << Full-Moon+Clear glare",
		"dark_exp=%dbp bright_exp=%dbp shadow_bonus=%dbp glare=%dbp" % [
			int(env_dark["stealth_exposure_bp"]), int(env_bright["stealth_exposure_bp"]),
			int(env_dark["astro_shadow_bonus_bp"]), int(env_bright["moon_glare_penalty_bp"])])

	# Execute Slot 0 Ghost Heist under NEW MOON + FOG -> Silent extraction, 0 alarm, 0 heat, 0 bounty, real $i64 hot_goods!
	wth.set_weather_override("fog", "Autumn", 22)
	sim.set_tick(0 * 1440 + 22 * 60)
	var h0 := sim.submit_command(0, &"underworld_execute_heist", {"vault_id": vid, "pick_tier": "masterwork_skeleton_pick"})
	var item0_id := int(h0.get("extracted_item_id", 0))
	var model0 := ledger.get_item(0, item0_id)
	var s0_st := sim.get_slot_state(0)

	_check(bool(h0["ok"]) and String(h0["outcome"]) == "silent_extraction" and not bool(h0["alarm_triggered"]) \
			and int(h0["detection_risk_bp"]) == 0 and int(s0_st["watch_heat_bps"]) == 0 and int(s0_st["bounty_cp"]) == 0 \
			and item0_id > RealmRng.MAX_JSON_SAFE_INT and model0 != null and model0.promoted \
			and bool(model0.craft_profile.get("hot_goods", false)) and int(model0.craft_profile.get("stolen_heat_bp", 0)) >= 7000,
		"G3.2: Slot 0 Ghost Cat-Burglar (New-Moon+Fog+Cased+Masterwork) extracts promoted $i64 hot_goods with 0 alarm/heat/bounty",
		"item=0x%s heat=%dbp risk=%dbp" % [
			RealmRng.to_hex64(item0_id).substr(0, 10), int(model0.craft_profile["stolen_heat_bp"]), int(h0["detection_risk_bp"])])

	# Execute Slot 1 Botched Break-In under FULL MOON + CLEAR with rusty pick -> Loud Alarm, Watch Pursuit, TrialSim Bounty & NoticeFeed!
	wth.set_weather_override("clear", "Autumn", 22)
	sim.set_tick(14 * 1440 + 22 * 60)
	var h1 := sim.submit_command(1, &"underworld_execute_heist", {"vault_id": vid, "pick_tier": "rusty_pick"})
	var s1_st := sim.get_slot_state(1)
	var t1_st := tsim.get_slot_status(1)
	var obs_s1 := stealth.get_observer_alert(901, 1)
	var obs_s0 := stealth.get_observer_alert(901, 0)

	_check((not bool(h1["ok"])) and bool(h1["alarm_triggered"]) and bool(h1["pick_snapped"]) \
			and bool(h1["pressure_plate_tripped"]) and int(s1_st["watch_heat_bps"]) >= 4000 \
			and int(s1_st["bounty_cp"]) >= 300 and bool(s1_st["hue_and_cry_active"]) \
			and int(t1_st["bounty_cp"]) >= 300 and bool(t1_st["wanted"]) \
			and String(obs_s1["state"]) == "alerted" and String(obs_s0["state"]) != "alerted",
		"G3.3: Slot 1 Full-Moon+Clear break-in trips alarm, alerts StealthSim guard, posts TrialSim bounty & Hue-and-Cry (Slot 0 unaware!)",
		"s1_heat=%dbp s1_bounty=%dcp obs_s1=%s obs_s0=%s" % [
			int(s1_st["watch_heat_bps"]), int(t1_st["bounty_cp"]), String(obs_s1["state"]), String(obs_s0["state"])])

	_digest_parts.append(["g3_astro_weather_heist", RealmRng.to_hex64(item0_id), int(s1_st["watch_heat_bps"]), sim.state_hash()])


# ===================================================================== Gate G4: Hot-Goods Lifecycle — Lawful Confiscation vs Fence Laundering

func _gate_g4_item_ledger_hot_goods_confiscation_vs_fence_laundering() -> void:
	print("\n[Gate G4] Real $i64 ItemLedger Hot Goods: Lawful Confiscation vs Syndicate Fence Laundering & Clean Sale")
	var ch := _make_live_chronicle(97)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 97)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, WORLD_SEED + 23, 104, 22 * 60)
	ledger.join_player(0, 94001, "Vesper_Fence", "Aldermark", "imperial", 2000)
	ledger.join_player(1, 94002, "Brann_Foolish", "Aldermark", "hearthfolk", 2000)

	var astro := AstronomyOmensSim.new(WORLD_SEED + 23, 22 * 60, "fog")
	var wth := WeatherClimateSim.new(WORLD_SEED + 23, "temperate_meadow", 22 * 60)
	wth.set_weather_override("fog", "Autumn", 22)

	var sim := UnderworldHeistSim.new(WORLD_SEED + 23, 22 * 60, 104)
	sim.attach_astronomy_sim(astro)
	sim.attach_weather_sim(wth)
	sim.attach_item_ledger(ledger)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 94001, "Vesper_Fence", 2000, 70, 75)
	sim.join_slot(1, 94002, "Brann_Foolish", 2000, 65, 65)

	# Give Slot 0 a Grade-4 Royal Vault heirloom and Slot 1 a Grade-2 Baron's Silver Ewer heirloom
	var v_royal := sim.get_vault_by_code("royal_signet_vault")
	var v_baron := sim.get_vault_by_code("barons_silver_cellar")
	sim.submit_command(0, &"underworld_case_vault", {"vault_id": int(v_royal["vault_id"])})
	sim.submit_command(0, &"underworld_pay_tribute", {"syndicate_id": "velvet_hand_ring", "action": "buy_masterwork_pick"})
	var h0 := sim.submit_command(0, &"underworld_execute_heist", {"vault_id": int(v_royal["vault_id"]), "pick_tier": "masterwork_skeleton_pick"})
	var id0 := int(h0["extracted_item_id"])

	sim.submit_command(1, &"underworld_case_vault", {"vault_id": int(v_baron["vault_id"])})
	var h1 := sim.submit_command(1, &"underworld_execute_heist", {"vault_id": int(v_baron["vault_id"]), "pick_tier": "iron_pick"})
	var id1 := int(h1["extracted_item_id"])

	# 1. Slot 1 foolishly tries selling unlaundered HOT GOODS to a lawful merchant -> REJECTED + CONFISCATED + Bounty + NoticeFeed!
	var s1_item_pre := ledger.get_item(1, id1)
	var bad_sale := sim.submit_command(1, &"underworld_fence_goods", {"item_id": id1, "channel": "lawful_merchant"})
	var s1_item_post := ledger.get_item(1, id1)
	var s1_st := sim.get_slot_state(1)
	var t1_st := tsim.get_slot_status(1)
	var board_s1 := nf.get_notice_board(1, int(v_baron["settlement_id"]))

	_check(s1_item_pre != null and (not bool(bad_sale["ok"])) and String(bad_sale["error"]) == "hot_goods_seized" \
			and bool(bad_sale["confiscated"]) and s1_item_post == null \
			and int(s1_st["confiscations_count"]) == 1 and int(t1_st["bounty_cp"]) >= 200 and not board_s1.is_empty(),
		"G4.1: Lawful merchant REJECTS unlaundered hot_goods (`hot_goods_seized`), confiscates from ItemLedger, posts TrialSim bounty & NoticeFeed!",
		"err=%s item_gone=%s bounty=%dcp board=%d" % [
			String(bad_sale["error"]), str(s1_item_post == null), int(t1_st["bounty_cp"]), board_s1.size()])

	# 2. Slot 0 launders its Royal Signet Crown through Velvet Hand Ring Fence -> heat -> 0, mints $i64 Laundered Fence Certificate!
	var coin0_pre := int(sim.get_slot_state(0)["coin_cp"])
	var laund := sim.submit_command(0, &"underworld_fence_goods", {
		"item_id": id0,
		"channel": "syndicate_fence",
		"syndicate_id": "velvet_hand_ring",
		"mode": "launder",
	})
	var cert_id := int(laund.get("forged_cert_id", 0))
	var cert_model := ledger.get_item(0, cert_id)
	var crown_model := ledger.get_item(0, id0)

	_check(bool(laund["ok"]) and int(laund["stolen_heat_bp"]) == 0 and (not bool(laund["hot_goods"])) \
			and int(laund["fence_fee_cp"]) > 0 and int(sim.get_slot_state(0)["coin_cp"]) == coin0_pre - int(laund["fence_fee_cp"]) \
			and cert_id > RealmRng.MAX_JSON_SAFE_INT and cert_model != null and cert_model.promoted \
			and crown_model != null and int(crown_model.craft_profile["stolen_heat_bp"]) == 0,
		"G4.2: Syndicate Fence launders hot_goods (heat -> 0 bp) for fence_cut_bp & mints promoted $i64 Laundered Fence Certificate",
		"cut=%dbp fee=%dcp cert=0x%s" % [int(laund["fence_cut_bp"]), int(laund["fence_fee_cp"]), RealmRng.to_hex64(cert_id).substr(0, 10)])

	# 3. Cross-slot hijack negative control + Clean Post-Laundering Lawful Sale at full value (0 heat, 0 bounty)!
	var hijack := sim.submit_command(1, &"underworld_fence_goods", {"item_id": id0, "channel": "lawful_merchant"})
	var coin0_mid := int(sim.get_slot_state(0)["coin_cp"])
	var clean_sale := sim.submit_command(0, &"underworld_fence_goods", {"item_id": id0, "channel": "lawful_merchant"})
	var s0_final := sim.get_slot_state(0)
	_check((not bool(hijack["ok"])) and String(hijack["error"]) == "not_owner_slot" \
			and bool(clean_sale["ok"]) and int(clean_sale["payout_cp"]) == int(v_royal["heirloom_value_cp"]) \
			and int(s0_final["coin_cp"]) == coin0_mid + int(v_royal["heirloom_value_cp"]) \
			and int(s0_final["watch_heat_bps"]) == 0 and int(s0_final["bounty_cp"]) == 0 and ledger.get_item(0, id0) == null,
		"G4.3: Laundered heirloom sells cleanly to lawful merchant at 100% value (0 heat/bounty); Slot 1 hijack rejected",
		"payout=%dcp s0_heat=%dbp hijack='%s'" % [int(clean_sale["payout_cp"]), int(s0_final["watch_heat_bps"]), String(hijack["error"])])

	_digest_parts.append(["g4_hot_goods", RealmRng.to_hex64(cert_id), int(clean_sale["payout_cp"]), sim.state_hash()])


# ===================================================================== Gate G5: Fog Sea-Cave Smuggling vs Clear-Day Customs Seizure + 2P Co-op Isolation

func _gate_g5_fog_smuggling_vs_customs_seizure_and_2p_isolation() -> void:
	print("\n[Gate G5] Live MaritimeShippingSim Fog Sea-Cave Smuggling vs Clear-Day Customs Seizure & Strict 2P Co-op Isolation")
	var ch := _make_live_chronicle(97)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 97)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, WORLD_SEED + 37, 104, 22 * 60)
	ledger.join_player(0, 95001, "Vesper_Ghost", "Saltreach", "imperial", 2200)
	ledger.join_player(1, 95002, "Brann_Wanted", "Saltreach", "hearthfolk", 2200)

	var astro := AstronomyOmensSim.new(WORLD_SEED + 37, 22 * 60, "fog")
	var wth := WeatherClimateSim.new(WORLD_SEED + 37, "wetland_coastal", 22 * 60)
	var msim := MaritimeShippingSim.new(WORLD_SEED + 37, 22 * 60)
	msim.attach_notice_feed(nf)
	msim.sync_from_chronicle(ch)
	msim.join_slot(0, 95001, "Vesper_Ghost", 2200)
	msim.join_slot(1, 95002, "Brann_Wanted", 2200)

	var sim := UnderworldHeistSim.new(WORLD_SEED + 37, 22 * 60, 104)
	sim.attach_astronomy_sim(astro)
	sim.attach_weather_sim(wth)
	sim.attach_item_ledger(ledger)
	sim.attach_maritime_sim(msim)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 95001, "Vesper_Ghost", 2200, 72, 74)
	sim.join_slot(1, 95002, "Brann_Wanted", 2200, 38, 35)

	var cove_id := sim.list_cove_ids()[0]

	# 1. Slot 0 runs contraband silk into Smugglers' Sea-Cave under FOG + NEW MOON -> Evades customs cutters!
	wth.set_weather_override("fog", "Autumn", 22)
	sim.set_tick(0 * 1440 + 22 * 60)
	var sm0 := sim.submit_command(0, &"underworld_smuggle_run", {"cove_id": cove_id, "commodity_id": "silk", "qty": 6})
	var sm0_item_id := int(sm0.get("minted_item_id", 0))

	_check(bool(sm0["ok"]) and bool(sm0["customs_evaded"]) and (not bool(sm0["seized"])) \
			and int(sm0["net_profit_cp"]) >= 200 and sm0_item_id > RealmRng.MAX_JSON_SAFE_INT \
			and ledger.get_item(0, sm0_item_id) != null and bool(sm0["maritime_bridge_ok"]),
		"G5.1: Fog + New-Moon sea-cave smuggling evades customs cutters, mints $i64 contraband & bridges MaritimeShippingSim",
		"profit=+%dcp item=0x%s maritime_bridge=%s" % [
			int(sm0["net_profit_cp"]), RealmRng.to_hex64(sm0_item_id).substr(0, 10), str(sm0["maritime_bridge_ok"])])

	# 2. Slot 1 runs contraband brandy in CLEAR NOON daylight -> Intercepted by Admiralty customs cutters!
	wth.set_weather_override("clear", "Summer", 12)
	sim.set_tick(14 * 1440 + 12 * 60)
	var sm1 := sim.submit_command(1, &"underworld_smuggle_run", {"cove_id": cove_id, "commodity_id": "brandy", "qty": 6})

	_check((not bool(sm1["ok"])) and String(sm1["error"]) == "customs_cutter_seizure" \
			and bool(sm1["seized"]) and (not bool(sm1["customs_evaded"])) \
			and int(sm1["fine_cp"]) >= 120 and int(sm1["bounty_added_cp"]) >= 200,
		"G5.2: Clear-day smuggling intercepted by Admiralty customs cutters — cargo seized, fine & TrialSim bounty posted",
		"fine=%dcp bounty=%dcp" % [int(sm1["fine_cp"]), int(sm1["bounty_added_cp"])])

	# 3. Full 2P Co-op Isolation Audit: Slot 1 ALSO botches a noisy Full-Moon vault break-in -> ZERO bleed into Slot 0!
	var vid := int(sim.get_vault_by_code("royal_signet_vault")["vault_id"])
	wth.set_weather_override("clear", "Summer", 22)
	sim.set_tick(14 * 1440 + 22 * 60)
	sim.submit_command(1, &"underworld_execute_heist", {"vault_id": vid, "pick_tier": "rusty_pick"})

	var s0 := sim.get_slot_state(0)
	var s1 := sim.get_slot_state(1)
	var t0 := tsim.get_slot_status(0)
	var t1 := tsim.get_slot_status(1)

	_check(int(s0["watch_heat_bps"]) == 0 and int(s0["bounty_cp"]) == 0 and (not bool(s0["wanted"])) \
			and (not bool(s0["hue_and_cry_active"])) and int(s0["confiscations_count"]) == 0 and int(t0["bounty_cp"]) == 0 \
			and int(s1["watch_heat_bps"]) >= 7000 and int(s1["bounty_cp"]) >= 500 and bool(s1["wanted"]) \
			and bool(s1["hue_and_cry_active"]) and int(s1["customs_seizures_count"]) == 1 and int(t1["bounty_cp"]) >= 500,
		"G5.3: Strict 2P Co-op Isolation — Slot 0 stays 100% clean (0 heat/0 bounty) while Slot 1 is Wanted under Hue-and-Cry!",
		"s0_heat=%d/bounty=%d vs s1_heat=%d/bounty=%d" % [
			int(s0["watch_heat_bps"]), int(s0["bounty_cp"]), int(s1["watch_heat_bps"]), int(s1["bounty_cp"])])

	_digest_parts.append(["g5_smuggle_2p", int(sm0["net_profit_cp"]), int(s1["bounty_cp"]), sim.state_hash()])


# ===================================================================== Gate G6: Format-3 .rlmsav $i64 Round-Trip & Static Hygiene Scan

func _gate_g6_format3_save_roundtrip_i64_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 Persistence (export_state_dict/import_state_dict), Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(97)
	var ledger := ItemLedger.new(null, WORLD_SEED + 59, 104, 22 * 60)
	ledger.join_player(0, 96001, "Vesper_Save", "Aldermark", "imperial", 2400)
	ledger.join_player(1, 96002, "Brann_Save", "Aldermark", "hearthfolk", 2400)
	var astro := AstronomyOmensSim.new(WORLD_SEED + 59, 22 * 60, "fog")
	var wth := WeatherClimateSim.new(WORLD_SEED + 59, "temperate_meadow", 22 * 60)
	wth.set_weather_override("fog", "Autumn", 22)

	var sim := UnderworldHeistSim.new(WORLD_SEED + 59, 22 * 60, 104)
	sim.attach_astronomy_sim(astro)
	sim.attach_weather_sim(wth)
	sim.attach_item_ledger(ledger)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 96001, "Vesper_Save", 2400, 72, 75)
	sim.join_slot(1, 96002, "Brann_Save", 2400, 40, 35)

	var vid := int(sim.get_vault_by_code("royal_signet_vault")["vault_id"])
	var cove_id := sim.list_cove_ids()[0]
	sim.submit_command(0, &"underworld_case_vault", {"vault_id": vid})
	sim.submit_command(0, &"underworld_pay_tribute", {"syndicate_id": "velvet_hand_ring", "action": "buy_masterwork_pick"})
	var h0 := sim.submit_command(0, &"underworld_execute_heist", {"vault_id": vid, "pick_tier": "masterwork_skeleton_pick"})
	var item0_id := int(h0["extracted_item_id"])
	var l0 := sim.submit_command(0, &"underworld_fence_goods", {"item_id": item0_id, "channel": "syndicate_fence", "mode": "launder"})
	var cert0_id := int(l0["forged_cert_id"])
	sim.submit_command(0, &"underworld_smuggle_run", {"cove_id": cove_id, "commodity_id": "amber", "qty": 4})

	wth.set_weather_override("clear", "Summer", 22)
	sim.set_tick(14 * 1440 + 22 * 60)
	sim.submit_command(1, &"underworld_execute_heist", {"vault_id": vid, "pick_tier": "rusty_pick"})

	# 1. Direct export_state_dict / import_state_dict round-trip + checksum tamper rejection
	var snap := sim.export_state_dict(true)
	var rt_dict := UnderworldHeistSim.new(1, 0, 1)
	var imp_ok := rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_day"] = 777777
	var imp_bad := UnderworldHeistSim.new(1, 0, 1).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and rt_dict.state_hash() == sim.state_hash() and rt_dict.world_seed == WORLD_SEED + 59 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"G6.1: export_state_dict / import_state_dict lossless round-trip & checksum tamper rejection",
		"hash=%s tamper='%s'" % [rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip with literal "$i64" tags + corrupt magic/CRC rejection!
	var env_res := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://underworld_format3_test.rlmsav"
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

	var unp := UnderworldHeistSim.unpack_format3_envelope(disk_bytes)
	var sim_rt: UnderworldHeistSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := UnderworldHeistSim.unpack_format3_envelope(bad_magic)
	var r_bc := UnderworldHeistSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null and found_i64 \
		and sim_rt.state_hash() == sim.state_hash() \
		and sim_rt.world_seed == WORLD_SEED + 59 \
		and sim_rt.vaults.has(vid) and sim_rt.hot_items.has(item0_id) and sim_rt.fence_certs.has(cert0_id) \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip (CRIM chunk) + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts in game/people/underworld/**
	var files := _list_gd_files("res://people/underworld")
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

	_digest_parts.append(["g6_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(item0_id), RealmRng.to_hex64(cert0_id)])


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
