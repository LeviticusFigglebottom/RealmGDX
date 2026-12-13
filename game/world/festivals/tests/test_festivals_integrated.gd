extends SceneTree
## Integrated Headless Gate Suite for Seasonal Town Festivals, 8-Competitor Jousting Tournaments,
## Tavern Dice (Knucklebones / Crown-and-Anchor) & Chronicle-Driven Bardic Ballads (`game/world/festivals/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/festivals/tests/test_festivals_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 5151515151515151  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX SEASONAL FESTIVALS, JOUSTING TOURNEYS, TAVERN DICE & BARDIC BALLADS GATE SUITE ===")

	FestivalTourneySim.ensure_commands_registered()

	_gate_f1_commands_and_16_voxel_assemblies()
	_gate_f2_four_seasonal_festivals_and_trade_surge()
	_gate_f3_jousting_tournament_heraldry_mounted_and_trophy()
	_gate_f4_tavern_dice_anticheat_and_two_player_isolation()
	_gate_f5_chronicle_bardic_ballads()
	_gate_f6_format3_save_roundtrip_i64_and_tamper()
	_gate_f7_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== FESTIVALS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 77) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("shattered_provinces"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


# ===================================================================== Gate F1: CommandOps + 4x4=16 Voxel Assemblies

func _gate_f1_commands_and_16_voxel_assemblies() -> void:
	print("\n[Gate F1] Slot-Scoped CommandOps & 4 Festival Assemblies x 4 Cardinal Facings (16 Builds, Matte Cloth)")
	var cmds_ok := true
	for row: Array in FestivalTourneySim.FESTIVAL_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"festival_joust_pass", {"tournament_id": 1})
	_check(cmds_ok and FestivalTourneySim.FESTIVAL_COMMANDS.size() == 4 and bad_args != "",
		"F1.1: All 4 slot-scoped Festival CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [FestivalTourneySim.FESTIVAL_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in FestivalVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = FestivalVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := FestivalVoxelBuilder.plan_for({"assembly_id": aid, "seed": 3100 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], FestivalVoxelBuilder.GROUND_PAD_DEPTH)
			var res := FestivalVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			_digest_parts.append(["f1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := FestivalVoxelBuilder.plan_for({"assembly_id": aid, "seed": 3100 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], FestivalVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := FestivalVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], FestivalVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := FestivalVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "F1 4-way %-24s" % aid,
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"F1.6: All 16 festival builds verified — palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow, and swaying cloth violation MUST be caught!
	var nc_p := FestivalVoxelBuilder.plan_for({"assembly_id": &"jousting_tilt_yard", "seed": 3199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], FestivalVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := FestivalVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 68, nc_o.y + 72, nc_o.z + 90, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "F1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 8, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "F1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"fest_crimson"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.5  # Inject forbidden cloth sway!
	var cloth_neg := FestivalVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"F1.9 NegControl: injected swaying cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate F2: 4 Seasonal Town Festivals & Trade Surge

func _gate_f2_four_seasonal_festivals_and_trade_surge() -> void:
	print("\n[Gate F2] 4 Seasonal Town Festivals Bound to Calendar Season, Trade Surge & NoticeFeed Proclamations")
	var sim := FestivalTourneySim.new(WORLD_SEED, 1440)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.join_slot(0, 60001, "Alden Fairwind", 500, "hearthfolk")
	sim.join_slot(1, 60002, "Brynja Frostspear", 500, "fjordfolk")

	var season_days := [
		{"day": 15,  "expect_season": "Spring", "expect_id": "spring_maytide",       "expect_name": "Spring Maytide"},
		{"day": 110, "expect_season": "Summer", "expect_id": "summer_grand_tourney", "expect_name": "Summer Grand Tourney"},
		{"day": 200, "expect_season": "Autumn", "expect_id": "autumn_harvest_fair",  "expect_name": "Autumn Harvest Fair"},
		{"day": 305, "expect_season": "Winter", "expect_id": "winter_frostfeast",    "expect_name": "Winter Frostfeast"},
	]
	var all_ok := true
	var fest_digests: Array = []
	for sd: Dictionary in season_days:
		var tick := int(sd["day"]) * CalendarHud.TICKS_PER_DAY + 600
		var res := sim.sync_season_from_tick(tick, 1001, "Harrow Ford")
		var f: Dictionary = res.get("festival", {})
		var tr := sim.get_town_trade_surge(1001)
		var ok := bool(res["ok"]) \
			and String(f.get("season", "")) == String(sd["expect_season"]) \
			and String(f.get("festival_id", "")) == String(sd["expect_id"]) \
			and String(f.get("festival_name", "")) == String(sd["expect_name"]) \
			and int(tr["tavern_trade_bps"]) > FestivalTourneySim.BPS_BASE \
			and int(tr["market_trade_bps"]) > FestivalTourneySim.BPS_BASE
		if not ok:
			all_ok = false
		fest_digests.append([String(f["festival_id"]), int(tr["tavern_trade_bps"]), int(tr["market_trade_bps"])])

	var nb0 := nf.get_notice_board(0, 1001)
	var nb1 := nf.get_notice_board(1, 1001)
	var arr0 := nf.pop_arrival_digest(0, 1001, 5)
	_check(all_ok and nb0.size() == 4 and nb1.size() == 4 and arr0.size() == 4,
		"F2.1: All 4 Calendar seasons trigger distinct festivals, surge tavern/market trade & post NoticeFeed proclamations",
		"boards=%d/%d arrival_digest=%d history=%d" % [nb0.size(), nb1.size(), arr0.size(), sim.festival_history.size()])
	_digest_parts.append(["f2_seasons", fest_digests, nb0.size()])


# ===================================================================== Gate F3: 8-Competitor Jousting Tournament + Heraldry + ItemLedger Trophy

func _gate_f3_jousting_tournament_heraldry_mounted_and_trophy() -> void:
	print("\n[Gate F3] 8-Competitor Single-Elimination Jousting Tournament, Heraldry Shields, MountedCombat & Trophy Helm")
	var ch := _make_live_chronicle(77)
	var summer_tick := 115 * CalendarHud.TICKS_PER_DAY + 600
	var sim := FestivalTourneySim.new(WORLD_SEED, summer_tick)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)

	var ledger := ItemLedger.new(null, WORLD_SEED, 4, summer_tick)
	ledger.join_player(0, 61001, "Ser Rowan Hearthbrook", "Harrow Ford", "hearthfolk", 600)
	ledger.join_player(1, 61002, "Dame Astrid Snowcrest", "Harrow Ford", "fjordfolk", 600)
	sim.join_slot(0, 61001, "Ser Rowan Hearthbrook", 600, "hearthfolk")
	sim.join_slot(1, 61002, "Dame Astrid Snowcrest", 600, "fjordfolk")

	# Equip real MountedCombatSim warhorse + steel plate barding + high-cantle war stirrups + gilded spurs on Slot 0!
	var msim := MountedCombatSim.new(77)
	msim.register_slot(0, {"riding_skill": 92.0})
	var mreg := msim.register_mount(0, "warhorse", "Sunbreaker")
	var mid := int(mreg["mount_id"])
	msim.equip_mount_gear(0, mid, "spurs", "gilded_masterwork")
	msim.equip_mount_gear(0, mid, "stirrups", "high_cantle_war")
	msim.equip_barding(0, mid, "con.plate", "steel")
	msim.mount_up(0, mid)

	var setls: Array = ch.call(&"get_settlements")
	setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))
	var host_sid := int((setls[0] as Dictionary)["id"])
	var host_name := String((setls[0] as Dictionary)["name"])
	sim.sync_season_from_tick(summer_tick, host_sid, host_name, ch)

	var ct := sim.create_tournament(host_sid, ch, {"entry_fee_cp": 50, "house_purse_cp": 400})
	var tid := int(ct["tournament_id"])
	var t0 := sim.get_tournament(tid)
	var comps0: Array = t0["competitors"]
	var chron_seeded := 0
	var rot_ok := true
	for c: Dictionary in comps0:
		if bool(c["from_chronicle"]):
			chron_seeded += 1
		var val := HeraldryGenerator.validate_arms(c["arms"])
		if not bool(val["rule_of_tincture_ok"]):
			rot_ok = false
	_check(bool(ct["ok"]) and tid > RealmRng.MAX_JSON_SAFE_INT and comps0.size() == 8 and chron_seeded >= 6 and rot_ok,
		"F3.1: 8-competitor bracket seeded with live Chronicle notables & 100%% Rule-of-Tincture HeraldryGenerator arms",
		"tid_i64=%s chronicle_knights=%d/8 rot_ok=%s" % [RealmRng.to_hex64(tid), chron_seeded, str(rot_ok)])

	# Enter Slot 0 (with MountedCombatSim champion warhorse!) and Slot 1 via CommandOps
	var e0 := sim.submit_command(0, &"festival_enter_tourney", {
		"tournament_id": tid, "riding_skill": 95, "lance_skill": 95
	}, ledger, ch, msim)
	var e1 := sim.submit_command(1, &"festival_enter_tourney", {
		"tournament_id": tid, "riding_skill": 66, "lance_skill": 66
	}, ledger, ch, null)
	# Negative control: duplicate entry rejected cleanly!
	var e_dup := sim.submit_command(0, &"festival_enter_tourney", {"tournament_id": tid})
	var t_after_ent := sim.get_tournament(tid)
	_check(bool(e0["ok"]) and bool(e1["ok"]) and (not bool(e_dup["ok"])) \
			and int(t_after_ent["escrow_purse_cp"]) == 500 \
			and int(e0["charge_dmps"]) > 150 and int(e0["seat_stability"]) > 100,
		"F3.2: Slot 0 (MountedCombat warhorse) & Slot 1 entered via CommandOps into escrow purse (500 cp); dup rejected",
		"escrow=%d cp charge_dmps=%d seat_stab=%d dup_err=%s" % [
			int(t_after_ent["escrow_purse_cp"]), int(e0["charge_dmps"]), int(e0["seat_stability"]), String(e_dup["error"])])

	# Execute manual player tilt pass via CommandOps (`festival_joust_pass`), then resolve QF -> SF -> Finals!
	var p_res := sim.submit_command(0, &"festival_joust_pass", {
		"tournament_id": tid, "stance": "couch_charge", "aim": "helm", "auto_advance_round": false
	}, ledger, ch, msim)
	var bad_stance := sim.submit_command(0, &"festival_joust_pass", {
		"tournament_id": tid, "stance": "flying_kick", "aim": "helm"
	})
	_check(bool(p_res["ok"]) and (not bool(bad_stance["ok"])),
		"F3.3: Manual festival_joust_pass CommandOps resolves deterministic tilt pass & rejects invalid stance",
		"pass_num=%d bad_err=%s" % [int((p_res["pass"] as Dictionary)["pass_num"]), String(bad_stance["error"])])

	# Resolve entire 8-competitor bracket QF (4) -> SF (2) -> Grand Final (1) -> Champion!
	var fin := sim.resolve_tournament_to_champion(tid, ledger, {
		0: {"stance": "balanced", "aim": "shield"},
		1: {"stance": "brace", "aim": "crest"},
	})
	var t_done := sim.get_tournament(tid)
	var qf_done := 0
	var sf_done := 0
	var fi_done := 0
	for m: Dictionary in (t_done["rounds"][0] as Array):
		if String(m["status"]) == "completed":
			qf_done += 1
	for m: Dictionary in (t_done["rounds"][1] as Array):
		if String(m["status"]) == "completed":
			sf_done += 1
	for m: Dictionary in (t_done["rounds"][2] as Array):
		if String(m["status"]) == "completed":
			fi_done += 1

	var champ_slot := int(fin["champion_slot"])
	var trophy_id := int(fin["trophy_item_id"])
	var trophy_item: ItemModel = ledger.get_item(champ_slot, trophy_id) if champ_slot >= 0 else null
	var champ_st := sim.get_slot_state(champ_slot) if champ_slot >= 0 else {}
	var toasts0 := nf.get_toasts(0)
	var board0 := nf.get_notice_board(0, host_sid)

	_check(bool(fin["ok"]) and qf_done == 4 and sf_done == 2 and fi_done == 1 \
			and int(t_done["escrow_purse_cp"]) == 0 and bool(t_done["purse_paid_out"]) \
			and champ_slot >= 0 and int(champ_st["coin_cp"]) == 1050 \
			and trophy_id > RealmRng.MAX_JSON_SAFE_INT and trophy_item != null \
			and trophy_item.promoted and trophy_item.base_id == "tourney_crowned_helm" \
			and not toasts0.is_empty() and board0.size() >= 2,
		"F3.4: QF(4)->SF(2)->Final(1) crowned %s, paid 500cp escrow, minted promoted $i64 trophy helm & broadcast NoticeFeed" % String(fin["champion_name"]),
		"champ_slot=%d coin=%d trophy_i64=%s lances=%d unhorse=%d toasts=%d" % [
			champ_slot, int(champ_st.get("coin_cp", 0)), RealmRng.to_hex64(trophy_id),
			int(fin["total_lances_broken"]), int(fin["total_unhorsings"]), toasts0.size()])

	# Verify live HeraldryGenerator competitor shields mount cleanly onto 3D Jousting Tilt Yard voxel assembly!
	var yard_arms: Array = []
	for ci in 4:
		yard_arms.append((t_done["competitors"][ci] as Dictionary)["arms"])
	var yplan := FestivalVoxelBuilder.plan_for({"assembly_id": &"jousting_tilt_yard", "seed": 3377, "competitor_arms": yard_arms})
	var ypad := _make_padded_volume(yplan["lot_size"], FestivalVoxelBuilder.GROUND_PAD_DEPTH)
	var yres := FestivalVoxelBuilder.build(yplan, ypad["vol"], ypad["origin"])
	var yflt := _check_floating(yres)
	_check(int(yflt["floating"]) == 0 and bool((yres["palette_audit"] as Dictionary)["ok"]),
		"F3.5: Jousting Tilt Yard built with live tournament competitor HeraldryGenerator shields (0 floaters)",
		"hash=%s" % String(yres["hash"]).substr(0, 16))

	_digest_parts.append([
		"f3_tourney",
		RealmRng.to_hex64(tid),
		String(fin["champion_name"]),
		champ_slot,
		RealmRng.to_hex64(trophy_id),
		int(fin["total_lances_broken"]),
		String(yres["hash"]).substr(0, 16),
	])


# ===================================================================== Gate F4: Tavern Dice Engine, Anti-Cheat & 2-Player Isolation

func _gate_f4_tavern_dice_anticheat_and_two_player_isolation() -> void:
	print("\n[Gate F4] Tavern Knucklebones & Crown-and-Anchor Dice, Anti-Cheat Loaded-Dice Catch & 2-Player Isolation")
	var sim := FestivalTourneySim.new(WORLD_SEED + 9, 4320)
	var nf := NoticeFeed.new(true)
	var dsim := DisguiseSim.new(77)
	dsim.notice_feed = nf
	sim.attach_notice_feed(nf)
	sim.attach_disguise_sim(dsim)

	sim.join_slot(0, 62001, "HonestHal_0", 400, "hearthfolk")
	sim.join_slot(1, 62002, "ShadyVex_1", 400, "imperial")

	var start_total := int(sim.get_slot_state(0)["coin_cp"]) + int(sim.get_slot_state(1)["coin_cp"]) + sim.house_bankroll_cp

	# Play 6 fair rounds across BOTH Knucklebones and Crown-and-Anchor on Slot 0 & Slot 1!
	var r1 := sim.submit_command(0, &"festival_dice_wager", {"wager_cp": 25, "game_mode": "knucklebones", "bet_choice": "high", "round_id": 101})
	var r2 := sim.submit_command(0, &"festival_dice_wager", {"wager_cp": 20, "game_mode": "knucklebones", "bet_choice": "duel", "round_id": 102})
	var r3 := sim.submit_command(0, &"festival_dice_wager", {"wager_cp": 30, "game_mode": "crown_and_anchor", "bet_choice": "crown", "round_id": 103})
	var r4 := sim.submit_command(1, &"festival_dice_wager", {"wager_cp": 25, "game_mode": "knucklebones", "bet_choice": "low", "round_id": 201})
	var r5 := sim.submit_command(1, &"festival_dice_wager", {"wager_cp": 20, "game_mode": "crown_and_anchor", "bet_choice": "anchor", "round_id": 202})
	var r6 := sim.submit_command(0, &"festival_dice_wager", {"wager_cp": 15, "game_mode": "knucklebones", "bet_choice": "seven", "round_id": 104})

	var fair_ok := bool(r1["ok"]) and bool(r2["ok"]) and bool(r3["ok"]) and bool(r4["ok"]) and bool(r5["ok"]) and bool(r6["ok"])
	var mid_total := int(sim.get_slot_state(0)["coin_cp"]) + int(sim.get_slot_state(1)["coin_cp"]) + sim.house_bankroll_cp
	var proof_ok := String((r1["round"] as Dictionary)["fairness_proof"]).length() == 16 and String((r3["round"] as Dictionary)["fairness_proof"]).length() == 16
	_check(fair_ok and mid_total == start_total and proof_ok,
		"F4.1: Fair Knucklebones & Crown-and-Anchor rounds execute with exact coin conservation & fairness proofs",
		"total_coin=%d==%d slot0=%d slot1=%d house=%d" % [
			mid_total, start_total, int(sim.get_slot_state(0)["coin_cp"]), int(sim.get_slot_state(1)["coin_cp"]), sim.house_bankroll_cp])

	# Snapshot Slot 0 BEFORE running negative controls & loaded-dice scandal on Slot 1!
	var s0_before := sim.get_slot_state(0)
	var s1_before_coin := int(sim.get_slot_state(1)["coin_cp"])

	# Negative Controls: table-limit overspend, insufficient-coin overspend, replay, rigged forced_roll, house bankroll guard!
	var nc_over := sim.submit_command(1, &"festival_dice_wager", {"wager_cp": 99999, "game_mode": "knucklebones", "bet_choice": "high", "round_id": 299})
	sim.join_slot(2, 62003, "PennyLess_2", 12, "hearthfolk")
	var nc_over2 := sim.submit_command(2, &"festival_dice_wager", {"wager_cp": 50, "game_mode": "knucklebones", "bet_choice": "high", "round_id": 298})
	var nc_rep := sim.submit_command(1, &"festival_dice_wager", {"wager_cp": 10, "game_mode": "knucklebones", "bet_choice": "high", "round_id": 201})
	var nc_rig := sim.submit_command(1, &"festival_dice_wager", {"wager_cp": 20, "game_mode": "knucklebones", "bet_choice": "seven", "round_id": 297, "forced_roll": [3, 4]})
	var saved_house := sim.house_bankroll_cp
	sim.house_bankroll_cp = 40
	var nc_house := sim.submit_command(1, &"festival_dice_wager", {"wager_cp": 25, "game_mode": "knucklebones", "bet_choice": "seven", "round_id": 296})
	sim.house_bankroll_cp = saved_house

	var nc_ok := String(nc_over.get("error", "")) == "wager_exceeds_table_limit" \
		and String(nc_over2.get("error", "")) == "insufficient_coin" \
		and int(sim.get_slot_state(2)["coin_cp"]) == 12 \
		and String(nc_rep.get("error", "")) == "duplicate_round_replay" \
		and String(nc_rig.get("error", "")) == "rigged_dice_rejected" \
		and String(nc_house.get("error", "")) == "house_cannot_cover_payout" \
		and int(sim.get_slot_state(1)["coin_cp"]) == s1_before_coin
	_check(nc_ok, "F4.2 NegControls: overspend (limit + insufficient_coin), replay, forced_roll & house-bankroll guard rejected with 0 mutation",
		"errs=[%s,%s,%s,%s,%s]" % [String(nc_over["error"]), String(nc_over2["error"]), String(nc_rep["error"]), String(nc_rig["error"]), String(nc_house["error"])])

	# Anti-Cheat Loaded-Dice Catch on Slot 1 -> DisguiseSim wanted + scandal fine + NoticeFeed alert, Slot 0 UNTOUCHED!
	var cheat_res := sim.submit_command(1, &"festival_dice_wager", {
		"wager_cp": 40, "game_mode": "knucklebones", "bet_choice": "seven",
		"round_id": 250, "loaded_dice": true, "settlement_id": 1001,
	})
	var s0_after := sim.get_slot_state(0)
	var s1_after := sim.get_slot_state(1)
	var w1 := dsim.get_wanted_profile(1)
	var w0 := dsim.get_wanted_profile(0)
	var nf1_toasts := nf.get_toasts(1)
	var nf1_board := nf.get_notice_board(1, 1001)
	var iso_ok := RealmRng.hash_variant(s0_before) == RealmRng.hash_variant(s0_after) and (not bool(w0["wanted"]))

	_check((not bool(cheat_res["ok"])) and String(cheat_res.get("error", "")) == "loaded_dice_caught" \
			and bool(cheat_res.get("caught", false)) and int(s1_after["scandal_count"]) == 1 \
			and int(s1_after["coin_cp"]) < s1_before_coin and bool(w1["wanted"]) and int(w1["bounty_cp"]) >= 80 \
			and not nf1_toasts.is_empty() and not nf1_board.is_empty() and iso_ok,
		"F4.3 Anti-Cheat & 2-Player Isolation: Slot 1 loaded dice caught (fine+DisguiseSim wanted+NoticeFeed); Slot 0 100%% untouched",
		"s1_coin=%d->%d bounty=%d scandals=%d slot0_isolated=%s" % [
			s1_before_coin, int(s1_after["coin_cp"]), int(w1["bounty_cp"]), sim.dice_scandals.size(), str(iso_ok)])

	_digest_parts.append([
		"f4_dice",
		int(s0_after["coin_cp"]),
		int(s1_after["coin_cp"]),
		sim.house_bankroll_cp,
		sim.dice_scandals.size(),
		String((r1["round"] as Dictionary)["fairness_proof"]),
		String((r3["round"] as Dictionary)["fairness_proof"]),
	])


# ===================================================================== Gate F5: Live C++ Chronicle Bardic Ballads

func _gate_f5_chronicle_bardic_ballads() -> void:
	print("\n[Gate F5] Live C++ Chronicle Bardic Ballad Synthesis (Wars, Heroes, Monsters & Tourney Victory)")
	var ch := _make_live_chronicle(77)
	var winter_tick := 310 * CalendarHud.TICKS_PER_DAY + 1080
	var sim := FestivalTourneySim.new(WORLD_SEED + 17, winter_tick)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)

	var ledger := ItemLedger.new(null, WORLD_SEED + 17, 4, winter_tick)
	ledger.join_player(0, 63001, "Ser Rowan Hearthbrook", "Harrow Ford", "hearthfolk", 600)
	sim.join_slot(0, 63001, "Ser Rowan Hearthbrook", 600, "hearthfolk")
	sim.join_slot(1, 63002, "BrokeMinstrel_1", 5, "hearthfolk")  # Cannot afford 15 cp ballad fee!

	var setls: Array = ch.call(&"get_settlements")
	setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))
	var host_sid := int((setls[0] as Dictionary)["id"])
	var host_name := String((setls[0] as Dictionary)["name"])

	# Run a quick tournament so the ballad also sings of the freshly crowned Champion!
	var ct := sim.create_tournament(host_sid, ch, {"entry_fee_cp": 40, "house_purse_cp": 360})
	var tid := int(ct["tournament_id"])
	sim.submit_command(0, &"festival_enter_tourney", {"tournament_id": tid, "riding_skill": 95, "lance_skill": 95})
	var fin := sim.resolve_tournament_to_champion(tid, ledger)

	# Commission a live Chronicle Grand Ballad via CommandOps (`festival_commission_ballad`)
	var b_res := sim.submit_command(0, &"festival_commission_ballad", {
		"subject_kind": "grand_chronicle", "settlement_id": host_sid
	}, ledger, ch)
	var b_poor := sim.submit_command(1, &"festival_commission_ballad", {"subject_kind": "war"}, ledger, ch)

	var bal: Dictionary = b_res.get("ballad", {})
	var full_txt := String(bal.get("full_text", ""))
	var stanzas: Array = bal.get("stanzas", [])
	var refs: Array = bal.get("referenced_entities", [])
	var lore_heroes: Array = sim.chronicle_lore.get("heroes", [])
	var lore_setls: Array = sim.chronicle_lore.get("settlements", [])

	# Verify at least one real Chronicle settlement name, one real Chronicle hero name, and the tourney champion appear verbatim in the lyrics!
	var cites_setl := false
	for sd: Dictionary in lore_setls:
		if String(sd["name"]) in full_txt:
			cites_setl = true
			break
	var cites_hero := false
	for hd: Dictionary in lore_heroes:
		if String(hd["name"]) in full_txt:
			cites_hero = true
			break
	var cites_champ := String(fin["champion_name"]) in full_txt

	_check(bool(b_res["ok"]) and (not bool(b_poor["ok"])) \
			and int(bal["ballad_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and stanzas.size() == 4 and bool(bal["chronicle_bound"]) and bool(bal["includes_tourney_victory"]) \
			and cites_setl and cites_hero and cites_champ,
		"F5.1: 4-stanza Chronicle Bardic Ballad weaves real Chronicle settlement, hero, war/monster & Tourney Champion",
		"title=\"%s\" refs=%d cites_setl=%s cites_hero=%s cites_champ=%s poor_err=%s" % [
			String(bal.get("title", "")), refs.size(), str(cites_setl), str(cites_hero), str(cites_champ), String(b_poor.get("error", ""))])

	_digest_parts.append(["f5_ballad", RealmRng.to_hex64(int(bal["ballad_id"])), String(bal["title"]), RealmRng.hash_string(full_txt)])


# ===================================================================== Gate F6: Format-3 .rlmsav $i64 Round-Trip & Tamper Rejection

func _gate_f6_format3_save_roundtrip_i64_and_tamper() -> void:
	print("\n[Gate F6] Lossless $i64 Serialization (export_state_dict/import_state_dict) & Format-3 .rlmsav")
	var ch := _make_live_chronicle(77)
	var tick := 120 * CalendarHud.TICKS_PER_DAY + 720
	var sim := FestivalTourneySim.new(WORLD_SEED + 33, tick)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)

	var ledger := ItemLedger.new(null, WORLD_SEED + 33, 4, tick)
	ledger.join_player(0, 64001, "Champion_0", "Harrow Ford", "hearthfolk", 600)
	ledger.join_player(1, 64002, "Gambler_1", "Harrow Ford", "fjordfolk", 600)
	sim.join_slot(0, 64001, "Champion_0", 600, "hearthfolk")
	sim.join_slot(1, 64002, "Gambler_1", 600, "fjordfolk")

	var setls: Array = ch.call(&"get_settlements")
	setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))
	var host_sid := int((setls[0] as Dictionary)["id"])
	sim.sync_season_from_tick(tick, host_sid, String((setls[0] as Dictionary)["name"]), ch)

	var ct := sim.create_tournament(host_sid, ch)
	var tid := int(ct["tournament_id"])
	sim.submit_command(0, &"festival_enter_tourney", {"tournament_id": tid, "riding_skill": 96, "lance_skill": 96})
	var fin := sim.resolve_tournament_to_champion(tid, ledger)
	var trophy_id := int(fin["trophy_item_id"])

	sim.submit_command(1, &"festival_dice_wager", {"wager_cp": 35, "game_mode": "crown_and_anchor", "bet_choice": "crown", "round_id": 501})
	var bal_r := sim.submit_command(0, &"festival_commission_ballad", {"subject_kind": "grand_chronicle", "settlement_id": host_sid}, ledger, ch)
	var bid := int((bal_r["ballad"] as Dictionary)["ballad_id"])

	# 1. Direct export_state_dict / import_state_dict round-trip + tamper rejection
	var snap := sim.export_state_dict(true)
	var sim_rt_dict := FestivalTourneySim.new(1, 0)
	var imp_ok := sim_rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["house_bankroll_cp"] = 9999999
	var imp_bad := FestivalTourneySim.new(1, 0).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and sim_rt_dict.state_hash() == sim.state_hash() and sim_rt_dict.world_seed == WORLD_SEED + 33 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"F6.1: export_state_dict / import_state_dict lossless round-trip & checksum tamper rejection",
		"hash=%s tamper=%s" % [sim_rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip (KNOB + PSLT + LDGR + NOTB + END_) with literal $i64 tags!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://festivals_format3_test.rlmsav"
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 33, 4, tick)
	var unp := FestivalTourneySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: FestivalTourneySim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := FestivalTourneySim.unpack_format3_envelope(bad_magic)
	var r_bc := FestivalTourneySim.unpack_format3_envelope(bad_crc)

	var champ_slot := int(fin["champion_slot"])
	var trophy_ok := true
	if champ_slot >= 0 and trophy_id > 0:
		trophy_ok = restored_ledger.get_item(champ_slot, trophy_id) != null

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and sim_rt.state_hash() == sim.state_hash() \
		and sim_rt.world_seed == WORLD_SEED + 33 \
		and sim_rt.tournaments.has(tid) \
		and int((sim_rt.ballads[0] as Dictionary)["ballad_id"]) == bid \
		and trophy_ok \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "F6.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["f6_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(tid), RealmRng.to_hex64(bid)])


# ===================================================================== Gate F7: Static Hygiene Lint

func _gate_f7_static_hygiene_scan() -> void:
	print("\n[Gate F7] Static Hygiene Scan Across game/world/festivals/**")
	var files := _list_gd_files("res://world/festivals")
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
		"F7.1 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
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
	var surf_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null:
			surf_count += m.get_surface_count()
	return {"ok": surf_count > 0, "surfaces": surf_count}
