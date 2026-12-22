extends SceneTree
## Integrated Headless Gate Suite for Procedural Wildlife, Fauna Herds, Predator-Prey Ecology
## & Biome Hunting/Fishing Spawner (`game/world/fauna/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/fauna/tests/test_fauna_ecology_integrated.gd

const VOX := 1.0 / 16.0
const LOT_MARGIN := 8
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
	print("=== REALMGDX PROCEDURAL WILDLIFE & ECOLOGY INTEGRATED GATE SUITE ===")

	FaunaEcologySim.ensure_commands_registered()

	_gate_f1_commands_and_6x4_voxel_fauna()
	_gate_f2_all_37_canonical_biome_species_tables()
	_gate_f3_diurnal_predator_prey_and_weather_migration()
	_gate_f4_two_player_hunting_cull_bounty_stock_and_guards()
	_gate_f5_format3_save_roundtrip_i64_and_tamper()
	_gate_f6_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== FAUNA ECOLOGY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate F1: CommandOps + 6x4=24 Voxel Fauna Models

func _gate_f1_commands_and_6x4_voxel_fauna() -> void:
	print("\n[Gate F1] Slot-Scoped CommandOps & 6 Fauna Voxel Models x 4 Cardinal Facings (24 Builds)")
	var cmds_ok := true
	for row: Array in FaunaEcologySim.FAUNA_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	_check(cmds_ok and FaunaEcologySim.FAUNA_COMMANDS.size() == 4,
		"F1.1: All 4 slot-scoped Fauna CommandOps registered cleanly",
		"ops=%d" % FaunaEcologySim.FAUNA_COMMANDS.size())

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0

	for i in FaunaVoxelBuilder.ALL_SPECIES.size():
		var sid: StringName = FaunaVoxelBuilder.ALL_SPECIES[i]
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
			var plan := FaunaVoxelBuilder.plan_for({"species_id": sid, "seed": 4100 + i * 53, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], FaunaVoxelBuilder.GROUND_PAD_DEPTH)
			var res := FaunaVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if Vector3i(res["facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["f1_%s_%d_%d" % [sid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := FaunaVoxelBuilder.plan_for({"species_id": sid, "seed": 4100 + i * 53})
		var pad_a := _make_padded_volume(p_a["lot_size"], FaunaVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := FaunaVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], FaunaVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := FaunaVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "F1 4-way %-20s" % sid, "flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
			flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 24 and max_pal < 255, "F1 Total 6x4=24 fauna voxel builds verified",
		"builds=%d max_pal=%d/255" % [total_builds, max_pal])

	# Negative Controls: injected floater & lot overflow MUST be caught!
	var nc_p := FaunaVoxelBuilder.plan_for({"species_id": &"red_stag", "seed": 4199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], FaunaVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := FaunaVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var stone_id: int = (nc_res["palette"] as VoxelPalette).groups[&"stone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]
	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 12, nc_o.y + 46, nc_o.z + 12, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "F1 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 3, nc_o.y + 5, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "F1 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))


# ===================================================================== Gate F2: All 37 Canonical Biomes Species Tables

func _gate_f2_all_37_canonical_biome_species_tables() -> void:
	print("\n[Gate F2] All 37 Canonical Biomes Habitat Species Tables & Ecological Invariants")
	var sim := FaunaEcologySim.new(WORLD_SEED, 480, true)
	var bids := sim.biome_ids()
	var valid_cnt := 0
	var table_digest := []
	for bid: String in bids:
		var tbl := sim.get_biome_species_table(bid)
		var sp_arr: Array = tbl.get("species", [])
		var w_sum := 0
		for row: Dictionary in sp_arr:
			w_sum += int(row["affinity_bps"])
		if sp_arr.size() >= 2 and w_sum == FaunaEcologySim.BPS_SCALE:
			valid_cnt += 1
		table_digest.append([bid, tbl["species_ids"]])

	_check(bids.size() == _biome_n() and valid_cnt == _biome_n(),
		"F2.1: All 37/37 canonical biomes yield valid species tables summing to 10000 bps",
		"biomes=%d valid=%d/37" % [bids.size(), valid_cnt])

	# Strict Subterranean Guard: underdeep has 0 surface deer/sheep/boar, only cave fish & bats!
	var ud := sim.get_biome_species_table("underdeep")
	var ud_ids: Array = ud["species_ids"]
	var ud_bad_spawn := sim.spawn_herd("woolly_sheep", "underdeep", 6, 0, 0)
	var ud_bad_stag := sim.spawn_herd("red_stag", "underdeep", 6, 0, 0)
	var ud_ok := bool(ud["is_subterranean"]) \
		and (not bool(ud["has_surface_livestock"])) \
		and ("blind_cave_fish" in ud_ids) and ("cave_bat" in ud_ids) \
		and (not ("red_stag" in ud_ids)) and (not ("woolly_sheep" in ud_ids)) and (not ("wild_boar" in ud_ids)) \
		and (not bool(ud_bad_spawn["ok"])) and (not bool(ud_bad_stag["ok"]))
	_check(ud_ok, "F2.2: underdeep strictly excludes surface deer/sheep/boar & spawns cave fauna only",
		"underdeep=%s reject=%s" % [str(ud_ids), String(ud_bad_spawn.get("error", ""))])

	# Wetlands have fish & heron
	var wet_ok := true
	for wb: String in ["lakeland", "fen", "salt_marsh", "river_delta", "mangrove"]:
		var wt := sim.get_biome_species_table(wb)
		var wids: Array = wt["species_ids"]
		if not (("marsh_heron" in wids) and ("river_trout_shoal" in wids)):
			wet_ok = false
	_check(wet_ok, "F2.3: Wetlands (lakeland/fen/salt_marsh/river_delta/mangrove) host river_trout_shoal & marsh_heron")

	# Forests/uplands/meadows host boar/wolf/stag/sheep; deserts host desert fox/gazelle/vulture
	var tm_ids: Array = sim.get_biome_species_table("temperate_meadow")["species_ids"]
	var mf_ids: Array = sim.get_biome_species_table("mixed_forest")["species_ids"]
	var pu_ids: Array = sim.get_biome_species_table("pine_upland")["species_ids"]
	var tg_ids: Array = sim.get_biome_species_table("taiga")["species_ids"]
	var dd_ids: Array = sim.get_biome_species_table("desert_dunes")["species_ids"]
	var eco_ok := ("red_stag" in tm_ids and "woolly_sheep" in tm_ids and "wild_boar" in tm_ids) \
		and ("wild_boar" in mf_ids and "timber_wolf" in mf_ids and "red_stag" in mf_ids) \
		and ("timber_wolf" in pu_ids and "red_stag" in pu_ids) \
		and ("timber_wolf" in tg_ids and "red_stag" in tg_ids) \
		and ("desert_fox" in dd_ids and "desert_gazelle" in dd_ids and "desert_vulture" in dd_ids)
	_check(eco_ok, "F2.4: Meadows, forests, uplands, taiga & desert_dunes match canonical ecological niches",
		"meadow=%d forest=%d pine=%d desert=%d" % [tm_ids.size(), mf_ids.size(), pu_ids.size(), dd_ids.size()])

	_digest_parts.append(["f2_37biomes", RealmRng.hash_variant(table_digest)])


# ===================================================================== Gate F3: Diurnal, Predator-Prey & Weather Migration

func _gate_f3_diurnal_predator_prey_and_weather_migration() -> void:
	print("\n[Gate F3] Diurnal Schedules, Predator-Prey Flight/Ebb, Wolf-Cull Recovery & Weather Sheltering")
	var sim := FaunaEcologySim.new(WORLD_SEED + 1, 540, true)  # 09:00 daytime
	sim.join_slot(0, 91001, "ForestWarden_0", 200)

	# Spawn exposed red stag herd & nearby hungry timber wolf pack in pine_upland
	var s_stag := sim.spawn_herd("red_stag", "pine_upland", 12, 100, 100, "exposed", 1, 550)
	var s_wolf := sim.spawn_herd("timber_wolf", "pine_upland", 8, 180, 120, "exposed", 1, 550)
	var hid_stag := int(s_stag["herd_id"])
	var hid_wolf := int(s_wolf["herd_id"])

	# 1. Daytime diurnal schedule check: stag = foraging, wolf = denning
	sim.step_hours(1)  # 10:00 day
	var stag_day := sim.get_herd(hid_stag)
	var wolf_day := sim.get_herd(hid_wolf)
	_check(String(stag_day["behavior_state"]) == "foraging" and String(wolf_day["behavior_state"]) == "denning",
		"F3.1: Daytime diurnal schedules: Red Stag foraging, Timber Wolf denning",
		"stag=%s wolf=%s hour=%d" % [String(stag_day["behavior_state"]), String(wolf_day["behavior_state"]), sim.hour])

	# 2. Dusk & Night predator-prey hunt -> reduces stag pop & triggers flight!
	var stag_pop_pre := int(stag_day["population"])
	var stag_x_pre := int(stag_day["pos_x_m"])
	var saw_night_stalk := false
	for _h in 16:
		sim.step_hours(1)
		var w_now := sim.get_herd(hid_wolf)
		if String(w_now["behavior_state"]) == "stalking":
			saw_night_stalk = true
	var stag_after_night := sim.get_herd(hid_stag)
	var stag_pop_post_hunt := int(stag_after_night["population"])
	var hunt_ok := saw_night_stalk \
		and stag_pop_post_hunt < stag_pop_pre \
		and int(stag_after_night["predation_losses"]) > 0 \
		and int(stag_after_night["flight_count"]) > 0 \
		and int(stag_after_night["pos_x_m"]) != stag_x_pre
	_check(hunt_ok, "F3.2: Nocturnal wolf pack stalks & hunts stag herd -> population ebb + herd flight",
		"stag_pop=%d->%d losses=%d flights=%d pos_x=%d->%d" % [
			stag_pop_pre, stag_pop_post_hunt, int(stag_after_night["predation_losses"]),
			int(stag_after_night["flight_count"]), stag_x_pre, int(stag_after_night["pos_x_m"])])

	# 3. Culling the wolf pack removes predation & restores healthy stag herd regeneration!
	var cull_res := sim.submit_command(0, &"fauna_cull_predators", {"herd_id": hid_wolf, "cull_count": 7})
	var pop_before_recovery := int(sim.get_herd(hid_stag)["population"])
	sim.step_days(6)
	var pop_after_recovery := int(sim.get_herd(hid_stag)["population"])
	_check(bool(cull_res["ok"]) and pop_after_recovery > pop_before_recovery,
		"F3.3: Culling wolf pack restores positive stag herd regeneration",
		"wolf_pop=%d stag_pop=%d->%d (+%d in 6d)" % [
			int(sim.get_herd(hid_wolf)["population"]), pop_before_recovery, pop_after_recovery, pop_after_recovery - pop_before_recovery])

	# 4. Live WeatherClimateSim blizzard pushes exposed meadow/upland herds into sheltered valleys/woodlands!
	var wsim := WeatherClimateSim.new(WORLD_SEED + 1, "pine_upland", 720, true)
	wsim.set_weather_override("blizzard", "Winter", 14, 320, 310, -110, 9600, 24, 0)
	var mig_res := sim.sync_weather_from_sim(wsim)
	var stag_blizz := sim.get_herd(hid_stag)
	var blizz_ok := bool(mig_res["ok"]) and bool(stag_blizz["sheltered"]) \
		and String(stag_blizz["behavior_state"]) == "sheltering" \
		and String(stag_blizz["habitat_zone"]) == String(stag_blizz["sheltered_zone"])

	# Clearing weather returns herd back to open grazing pasture!
	wsim.set_weather_override("clear", "Spring", 10, 65, 220, 145, 0, 800, 0)
	sim.sync_weather_from_sim(wsim)
	var stag_clear := sim.get_herd(hid_stag)
	var clear_ok := (not bool(stag_clear["sheltered"])) \
		and String(stag_clear["habitat_zone"]) == String(stag_clear["open_zone"])
	_check(blizz_ok and clear_ok,
		"F3.4: WeatherClimateSim blizzard drives exposed herd to sheltered woodland; clear returns it",
		"blizz=(%s,%s) clear=(%s,%s)" % [
			String(stag_blizz["behavior_state"]), String(stag_blizz["habitat_zone"]),
			String(stag_clear["behavior_state"]), String(stag_clear["habitat_zone"])])

	_digest_parts.append(["f3_eco", stag_pop_post_hunt, pop_after_recovery, String(stag_blizz["habitat_zone"]), String(stag_clear["habitat_zone"])])


# ===================================================================== Gate F4: 2-Player Isolation, Bounties, Over-Hunt Guard & Negative Controls

func _gate_f4_two_player_hunting_cull_bounty_stock_and_guards() -> void:
	print("\n[Gate F4] 2-Player Isolated Hunting, Wolf-Cull Bounty, Stream Stocking, NoticeFeed & Negative Controls")
	var sim := FaunaEcologySim.new(WORLD_SEED + 2, 1140, true)  # 19:00 dusk
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)

	var ledger := ItemLedger.new(null, WORLD_SEED + 2, 100, 1140)
	ledger.join_player(0, 72001, "MeadowHunter_0", "Harrow Ford", "hearthfolk", 150)
	ledger.join_player(1, 72002, "WolfWarden_1", "Harrow Ford", "hearthfolk", 150)
	sim.join_slot(0, 72001, "MeadowHunter_0", 150)
	sim.join_slot(1, 72002, "WolfWarden_1", 150)

	# Spawn meadow herds + over-abundant wolf pack near settlement (240 m) + river trout shoal!
	var hid_stag := int(sim.spawn_herd("red_stag", "temperate_meadow", 9, 40, 40, "exposed", 1, 300)["herd_id"])
	var hid_boar := int(sim.spawn_herd("wild_boar", "mixed_forest", 8, 220, 40, "exposed", 1, 380)["herd_id"])
	var hid_wolf := int(sim.spawn_herd("timber_wolf", "pine_upland", 7, 120, 120, "exposed", 1, 240)["herd_id"])
	var hid_trout := int(sim.spawn_herd("river_trout_shoal", "lakeland", 10, 80, -80, "exposed", 1, 200)["herd_id"])

	# 1. Advance to 20:00 -> over-abundant wolf pack near settlement triggers NoticeFeed livestock-raid alert + bounty!
	sim.step_hours(1)
	var has_bounty := sim.active_bounties.has(hid_wolf)
	var s0_toasts := nf.get_toasts(0)
	var s1_toasts := nf.get_toasts(1)
	var s0_arr := nf.pending_arrival_count(0, 1)
	_check(has_bounty and not s0_toasts.is_empty() and not s1_toasts.is_empty() and s0_arr >= 1,
		"F4.1: Over-abundant wolf pack near settlement emits NoticeFeed raid warning & posts culling bounty",
		"bounties=%d toasts(s0/s1)=%d/%d arrival_q=%d" % [sim.active_bounties.size(), s0_toasts.size(), s1_toasts.size(), s0_arr])

	# 2. Slot 0 tracks & hunts Red Stag + Wild Boar -> venison & boar-hide land in Slot 0 ItemLedger ONLY!
	var tr0 := sim.submit_command(0, &"fauna_track_herd", {"herd_id": hid_stag}, ledger)
	var hunt_stag0 := sim.submit_command(0, &"fauna_hunt_harvest", {"herd_id": hid_stag, "take_count": 2}, ledger)
	var hunt_boar0 := sim.submit_command(0, &"fauna_hunt_harvest", {"herd_id": hid_boar, "take_count": 1}, ledger)

	var l0_comms: Dictionary = ledger.slot_state(0)["commodities"]
	var l1_comms_pre: Dictionary = ledger.slot_state(1)["commodities"]
	var s0_has_venison := l0_comms.has("meat.game|fresh|prime") and l0_comms.has("hide.raw|dry|prime")
	var s0_has_boar := l0_comms.has("meat.game|fresh|common") and l0_comms.has("hide.raw|dry|common")
	_check(bool(tr0["ok"]) and bool(hunt_stag0["ok"]) and bool(hunt_boar0["ok"]) \
			and s0_has_venison and s0_has_boar and l1_comms_pre.is_empty() \
			and (sim.get_slot_state(1)["tracked_herds"] as Dictionary).is_empty(),
		"F4.2: Slot 0 tracking & hunting credits venison/boar-hide to Slot 0 ItemLedger only (0 leak to Slot 1)",
		"s0_keys=%d s1_keys=%d stag_pop=%d" % [l0_comms.size(), l1_comms_pre.size(), int(sim.get_herd(hid_stag)["population"])])

	# 3. Slot 1 culls wolves -> earns bounty coin + pelts in Slot 1 ItemLedger ONLY & clears raid threat!
	var s0_coin_before := int(sim.get_slot_state(0)["coin_cp"])
	var s1_coin_before := int(sim.get_slot_state(1)["coin_cp"])
	var cull1 := sim.submit_command(1, &"fauna_cull_predators", {"herd_id": hid_wolf, "cull_count": 3}, ledger)
	var l1_comms_post: Dictionary = ledger.slot_state(1)["commodities"]
	var s1_coin_after := int(sim.get_slot_state(1)["coin_cp"])
	var s0_coin_after := int(sim.get_slot_state(0)["coin_cp"])
	var cull_ok := bool(cull1["ok"]) and bool(cull1["raid_cleared"]) \
		and int(cull1["bounty_cp"]) == (3 * FaunaEcologySim.WOLF_BOUNTY_PER_PELT_CP + FaunaEcologySim.WOLF_PACK_CLEAR_BONUS_CP) \
		and s1_coin_after > s1_coin_before and s0_coin_after == s0_coin_before \
		and l1_comms_post.has("fur.pelt|dry|prime") \
		and (not (ledger.slot_state(0)["commodities"] as Dictionary).has("fur.pelt|dry|prime")) \
		and (not sim.active_bounties.has(hid_wolf))
	_check(cull_ok, "F4.3: Slot 1 wolf cull awards pelts + bounty coin to Slot 1 only & clears settlement raid",
		"bounty=%dcp s1_coin=%d->%d s0_coin=%d pelts=%d" % [
			int(cull1.get("bounty_cp", 0)), s1_coin_before, s1_coin_after, s0_coin_after, int(cull1.get("pelt_qty", 0))])

	# 4. Slot 1 stocks stream -> boosts river_trout_shoal population & regen boost!
	var trout_pre := int(sim.get_herd(hid_trout)["population"])
	var stock1 := sim.submit_command(1, &"fauna_stock_stream", {"herd_id": hid_trout, "fry_count": 5}, ledger)
	var trout_post := int(sim.get_herd(hid_trout)["population"])
	_check(bool(stock1["ok"]) and trout_post == trout_pre + 5 and int(sim.get_herd(hid_trout)["stock_boost_bps"]) > 0,
		"F4.4: Slot 1 fauna_stock_stream boosts river_trout_shoal population & regen bonus",
		"trout_pop=%d->%d boost_bps=%d" % [trout_pre, trout_post, int(sim.get_herd(hid_trout)["stock_boost_bps"])])

	# 5. Over-hunting below sustainable floor triggers ranger warning + slowed regen, and hunting depleted herd is REJECTED cleanly!
	var over_hunt := sim.submit_command(0, &"fauna_hunt_harvest", {"herd_id": hid_stag, "take_count": 5}, ledger) # 7 -> 2 (<= floor 5)
	var depleting_hunt := sim.submit_command(0, &"fauna_hunt_harvest", {"herd_id": hid_stag, "take_count": 1}, ledger) # 2 -> 1 (depleted!)
	var ledger_hash_before_bad := ledger.slot_hash(0)
	var neg_depleted := sim.submit_command(0, &"fauna_hunt_harvest", {"herd_id": hid_stag, "take_count": 1}, ledger)
	var neg_cull_prey := sim.submit_command(1, &"fauna_cull_predators", {"herd_id": hid_boar, "cull_count": 1}, ledger)
	var neg_stock_land := sim.submit_command(1, &"fauna_stock_stream", {"herd_id": hid_boar, "fry_count": 3}, ledger)

	var guard_ok := bool(over_hunt["ok"]) and bool(over_hunt["overhunted"]) and bool(over_hunt["overhunt_noticed"]) \
		and bool(depleting_hunt["ok"]) and bool(depleting_hunt["depleted"]) \
		and (not bool(neg_depleted["ok"])) and String(neg_depleted["error"]) == "herd_depleted" \
		and ledger.slot_hash(0) == ledger_hash_before_bad \
		and (not bool(neg_cull_prey["ok"])) and String(neg_cull_prey["error"]) == "target_not_predator" \
		and (not bool(neg_stock_land["ok"])) and String(neg_stock_land["error"]) == "target_not_aquatic_shoal"
	_check(guard_ok, "F4.5: Over-hunting floor triggers ranger notice; NegControls reject depleted herd & wrong targets cleanly",
		"overhunt_warn=%d depleted_err=%s cull_prey_err=%s" % [
			int(sim.get_slot_state(0)["overhunt_warnings"]), String(neg_depleted["error"]), String(neg_cull_prey["error"])])

	_digest_parts.append(["f4_2p", int(cull1["bounty_cp"]), trout_post, int(sim.get_herd(hid_stag)["population"]), ledger.slot_hash(0), ledger.slot_hash(1)])


# ===================================================================== Gate F5: Format-3 .rlmsav $i64 Round-Trip & Tamper Rejection

func _gate_f5_format3_save_roundtrip_i64_and_tamper() -> void:
	print("\n[Gate F5] Lossless $i64 Serialization (export_state_dict/import_state_dict) & Format-3 .rlmsav")
	var sim := FaunaEcologySim.new(WORLD_SEED + 3, 2160, true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 3, 100, 2160)
	ledger.join_player(0, 82001, "Tracker_0", "Redmere", "hearthfolk", 200)
	ledger.join_player(1, 82002, "Warden_1", "Redmere", "hearthfolk", 200)
	sim.join_slot(0, 82001, "Tracker_0", 200)
	sim.join_slot(1, 82002, "Warden_1", 200)

	var h_stag := int(sim.spawn_herd("red_stag", "temperate_meadow", 12, 20, 30)["herd_id"])
	var h_wolf := int(sim.spawn_herd("timber_wolf", "pine_upland", 7, 100, 100, "exposed", 1, 260)["herd_id"])
	var h_trout := int(sim.spawn_herd("river_trout_shoal", "lakeland", 14, -60, 80)["herd_id"])
	sim.submit_command(0, &"fauna_track_herd", {"herd_id": h_stag}, ledger)
	sim.submit_command(0, &"fauna_hunt_harvest", {"herd_id": h_stag, "take_count": 2}, ledger)
	sim.submit_command(1, &"fauna_cull_predators", {"herd_id": h_wolf, "cull_count": 2}, ledger)
	sim.submit_command(1, &"fauna_stock_stream", {"herd_id": h_trout, "fry_count": 3}, ledger)
	sim.step_hours(6)

	# 1. Direct export_state_dict / import_state_dict round-trip + checksum tamper rejection
	var snap := sim.export_state_dict(true)
	var rt_dict := FaunaEcologySim.new(1, 0, true)
	var imp_ok := rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_tick"] = 8888888
	var imp_bad := FaunaEcologySim.new(1, 0, true).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and rt_dict.state_hash() == sim.state_hash() \
			and rt_dict.world_seed == WORLD_SEED + 3 and h_stag > RealmRng.MAX_JSON_SAFE_INT \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"F5.1: export_state_dict / import_state_dict exact $i64 round-trip + checksum tamper rejection",
		"hash=%s tamper=%s" % [rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip (KNOB + PSLT + LDGR + GATH + END_)!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://fauna_ecology_format3_test.rlmsav"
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 3, 100, 2160)
	var unp := FaunaEcologySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: FaunaEcologySim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := FaunaEcologySim.unpack_format3_envelope(bad_magic)
	var r_bc := FaunaEcologySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and bool(unp.get("ledger_restored", false)) and found_i64 \
		and sim_rt.state_hash() == sim.state_hash() \
		and sim_rt.world_seed == WORLD_SEED + 3 \
		and sim_rt.herds.has(h_stag) and sim_rt.herds.has(h_wolf) and sim_rt.herds.has(h_trout) \
		and restored_ledger.slot_hash(0) == ledger.slot_hash(0) \
		and restored_ledger.slot_hash(1) == ledger.slot_hash(1) \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "F5.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["f5_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(h_stag), RealmRng.to_hex64(h_wolf)])


# ===================================================================== Gate F6: Static Hygiene Scan

func _gate_f6_static_hygiene_scan() -> void:
	print("\n[Gate F6] Static Hygiene Scan Across game/world/fauna/**")
	var files := _list_gd_files("res://world/fauna")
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
		"F6 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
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


## How many biomes the catalogue lists (data/biomes/_index.json): every system must know each of them, however many there are.
static func _biome_n() -> int:
	var idx: Variant = DataRoot.load_json("biomes/_index.json")
	return maxi(37, ((idx as Dictionary).get("biomes", []) as Array).size() if idx is Dictionary else 0)
