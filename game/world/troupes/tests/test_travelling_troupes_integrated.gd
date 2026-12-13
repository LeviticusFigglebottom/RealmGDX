extends SceneTree
## Integrated Headless Gate Suite for Travelling Minstrel Troupes, Miracle-Play Wagons,
## Puppet Theatres, Patronage Rivalries & Living Chronicle Ballad Spread (`game/world/troupes/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/troupes/tests/test_travelling_troupes_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 6464646464646464  # > 2^52, exercises lossless $i64!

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
	print("=== REALMGDX TRAVELLING TROUPES, MIRACLE-PLAY WAGONS & BALLAD SPREAD GATE SUITE ===")

	TravellingTroupeSim.ensure_commands_registered()

	_gate_g1_commands_and_16_theatre_dioramas()
	_gate_g2_chronicle_troupes_genres_and_i64_instruments()
	_gate_g3_festival_boom_vs_weather_rainout_and_indoor_rescue()
	_gate_g4_political_satire_spread_censor_ban_and_royal_patronage()
	_gate_g5_strict_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== TRAVELLING TROUPES GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 127) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


# ===================================================================== Gate G1: CommandOps + 4x4=16 Theatre Dioramas

func _gate_g1_commands_and_16_theatre_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Troupe CommandOps & 4 Theatrical Voxel Dioramas x 4 Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in TravellingTroupeSim.TROUPE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"troupe_stage_performance", {"troupe_id": 1})
	_check(cmds_ok and TravellingTroupeSim.TROUPE_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Travelling Troupe CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [TravellingTroupeSim.TROUPE_COMMANDS.size(), bad_args])

	var patron_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 7701, "imperial", {
		"division": "per_pale",
		"field_primary": "gules",
		"field_secondary": "azure",
		"charge": "crown",
		"charge_tincture": "or",
		"entity_name": "Royal Patron House Aurelia",
	})

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in TroupeTheatreVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = TroupeTheatreVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := TroupeTheatreVoxelBuilder.plan_for({
				"assembly_id": aid,
				"seed": 8200 + i * 37,
				"facing": fac,
				"patron_arms": patron_arms,
			})
			var pad := _make_padded_volume(plan["lot_size"], TroupeTheatreVoxelBuilder.GROUND_PAD_DEPTH)
			var res := TroupeTheatreVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := TroupeTheatreVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8200 + i * 37, "patron_arms": patron_arms})
		var pad_a := _make_padded_volume(p_a["lot_size"], TroupeTheatreVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := TroupeTheatreVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], TroupeTheatreVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := TroupeTheatreVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-31s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 theatrical diorama builds verified — shared palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying curtain MUST be caught!
	var nc_p := TroupeTheatreVoxelBuilder.plan_for({"assembly_id": &"miracle_play_pageant_wagon", "seed": 8299, "patron_arms": patron_arms})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], TroupeTheatreVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := TroupeTheatreVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var oak_id: int = pal.groups[&"oak"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 65, nc_o.y + 80, nc_o.z + 90, oak_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 20, oak_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"stage_crimson"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.65  # Inject forbidden cloth sway!
	var cloth_neg := TroupeTheatreVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying curtain violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Circuit, 4 Genres & Promoted $i64 Instruments

func _gate_g2_chronicle_troupes_genres_and_i64_instruments() -> void:
	print("\n[Gate G2] Live Chronicle Circuit Anchoring, 4 Archetypes, 4 Ballad Genres & Promoted $i64 Instruments")
	var ch := _make_live_chronicle(127)
	var sim := TravellingTroupeSim.new(WORLD_SEED, 1440 * 12, 316)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 316, 1440 * 12)
	ledger.join_player(0, 91001, "Master Aldous Goldstring", "Highcrown", "imperial", 2000)
	sim.attach_subsystems(nf, ledger)
	sim.join_slot(0, 91001, "Master Aldous Goldstring", 2000, "imperial")

	var sync_r := sim.sync_from_chronicle(ch)
	var sids := sim.list_settlement_ids()
	var nids := sim.list_noble_ids()
	_check(bool(sync_r["ok"]) and sim.chronicle_bound and sids.size() >= 3 and nids.size() >= 2,
		"G2.1: Live C++ Chronicle touring circuit, realms & nobles anchored deterministically",
		"realms=%d towns=%d nobles=%d wars=%d scandals=%d" % [
			int(sync_r["realms_loaded"]), sids.size(), nids.size(), int(sync_r["wars"]), int(sync_r["scandals"])])

	var home_sid := sids[0]
	var coin_before := sim.total_system_coin_cp()
	var ch_res := sim.submit_command(0, &"troupe_charter_company", {
		"troupe_name": "The Gilded Moth Players",
		"home_settlement_id": home_sid,
		"archetype_roster": ["bard_lutenist", "tragedian_actor", "puppeteer", "acrobat_juggler"],
	})
	var coin_after := sim.total_system_coin_cp()
	var tid := int(ch_res.get("troupe_id", 0))
	var tr: Dictionary = sim.get_troupe(tid)
	var arch_seen := {}
	for m_v in (tr["roster"] as Array):
		arch_seen[String((m_v as Dictionary)["archetype"])] = true
	_check(bool(ch_res["ok"]) and tid > RealmRng.MAX_JSON_SAFE_INT and arch_seen.size() == 4 \
			and coin_before == coin_after and int(ch_res["coin_drift_cp"]) == 0,
		"G2.2: Chartered 'The Gilded Moth Players' w/ all 4 performer archetypes & 0 cp charter drift",
		"troupe_id=0x%s roster=%d/4 drift=%d" % [RealmRng.to_hex64(tid).substr(0, 12), arch_seen.size(), coin_after - coin_before])

	# Compose live Chronicle scripts across all 4 genres!
	var composed_ids: Dictionary = {}
	var verses_ok := true
	for genre: String in TravellingTroupeSim.VALID_GENRES:
		var c_args := {"troupe_id": tid, "genre": genre}
		if genre == "court_satire":
			c_args["target_noble_id"] = nids[mini(1, nids.size() - 1)]
		var cr := sim.submit_command(0, &"troupe_compose_script", c_args)
		if not bool(cr["ok"]):
			verses_ok = false
			continue
		var sc: Dictionary = cr["script"]
		composed_ids[genre] = int(cr["script_id"])
		if (sc["verses"] as Array).size() != 4 or String(sc["chronicle_anchor"]) == "":
			verses_ok = false
	_check(composed_ids.size() == 4 and verses_ok,
		"G2.3: Composed live Chronicle scripts across all 4 genres (chanson, miracle, satire, folk) w/ 4-line stanzas",
		"genres=%d/4" % composed_ids.size())

	# Compare box-office BEFORE vs AFTER promoted $i64 Masterwork Pearwood Lute & Illuminated Prompt-Book!
	var miracle_id := int(composed_ids["miracle_morality"])
	var perf_pre := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": miracle_id, "settlement_id": home_sid, "venue_kind": "open_air_wagon",
	})
	var gross_pre := int(perf_pre.get("gross_box_office_cp", 0))

	var lute_r := sim.submit_command(0, &"troupe_manage_patronage", {
		"troupe_id": tid, "action": "award_masterwork", "patron_noble_id": nids[0],
		"item_kind": "pearwood_lute", "item_name": "Gilded Pearwood Lute of Highcrown",
	})
	var book_r := sim.submit_command(0, &"troupe_manage_patronage", {
		"troupe_id": tid, "action": "award_masterwork", "patron_noble_id": nids[0],
		"item_kind": "illuminated_prompt_book", "item_name": "Illuminated Miracle Prompt-Book",
	})
	var lute_id := int(lute_r.get("item_id", 0))
	var book_id := int(book_r.get("item_id", 0))
	var lute_item: ItemModel = ledger.get_item(0, lute_id)
	var book_item: ItemModel = ledger.get_item(0, book_id)

	var perf_post := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": miracle_id, "settlement_id": home_sid, "venue_kind": "open_air_wagon",
	})
	var gross_post := int(perf_post.get("gross_box_office_cp", 0))

	_check(bool(lute_r["ok"]) and bool(book_r["ok"]) and lute_id > RealmRng.MAX_JSON_SAFE_INT \
			and book_id > RealmRng.MAX_JSON_SAFE_INT and lute_item != null and lute_item.promoted \
			and book_item != null and book_item.promoted and gross_post > gross_pre \
			and int(lute_r["coin_drift_cp"]) == 0 and int(book_r["coin_drift_cp"]) == 0,
		"G2.4: Minted promoted $i64 Masterwork Pearwood Lute & Prompt-Book boosting box-office cleanly",
		"pre=%dcp -> post=%dcp lute=0x%s" % [gross_pre, gross_post, RealmRng.to_hex64(lute_id).substr(0, 12)])

	# Negative Controls: bad genre, unknown troupe & empty name rejected cleanly
	var bad_g := sim.submit_command(0, &"troupe_compose_script", {"troupe_id": tid, "genre": "laser_opera"})
	var bad_t := sim.submit_command(0, &"troupe_tour_next_town", {"troupe_id": 999999, "settlement_id": home_sid})
	var bad_n := sim.submit_command(0, &"troupe_charter_company", {"troupe_name": "   ", "home_settlement_id": home_sid})
	_check((not bool(bad_g["ok"])) and (not bool(bad_t["ok"])) and (not bool(bad_n["ok"])),
		"G2.5 NegControl: invalid genre, unknown troupe ID & blank name rejected cleanly",
		"errs=[%s, %s, %s]" % [String(bad_g.get("error", "")), String(bad_t.get("error", "")), String(bad_n.get("error", ""))])

	_digest_parts.append(["g2_sim", sim.state_hash(), gross_pre, gross_post])


# ===================================================================== Gate G3: Festival 2.5x Boom vs Weather Rain-Out & Indoor Rescue

func _gate_g3_festival_boom_vs_weather_rainout_and_indoor_rescue() -> void:
	print("\n[Gate G3] Live FestivalTourneySim 2.5x Boom vs Live WeatherClimateSim Storm Rain-Out & Indoor Rescue")
	var ch := _make_live_chronicle(127)
	var sim := TravellingTroupeSim.new(WORLD_SEED + 11, 1440 * 15, 316)
	var nf := NoticeFeed.new(true)
	var fest := FestivalTourneySim.new(WORLD_SEED + 11, 1440 * 15)
	var weath := WeatherClimateSim.new(WORLD_SEED + 11, "temperate_meadow", 1440 * 15)
	weath.set_weather_override("clear", "Summer", 14)

	sim.attach_subsystems(nf, null, fest, weath)
	sim.join_slot(0, 91010, "Impresario Beatrice", 1800, "hearthfolk")
	sim.sync_from_chronicle(ch)

	var sids := sim.list_settlement_ids()
	var town_clear := sids[0]
	var town_fest := sids[1]

	var tid := int(sim.submit_command(0, &"troupe_charter_company", {
		"troupe_name": "Ashwick Mystery Guild", "home_settlement_id": town_clear,
	})["troupe_id"])
	var sc_id := int(sim.submit_command(0, &"troupe_compose_script", {
		"troupe_id": tid, "genre": "miracle_morality",
	})["script_id"])

	# 1. Baseline clear-day non-festival open-air wagon show vs live FestivalTourneySim active festival!
	var coin_0 := sim.total_system_coin_cp()
	var base_show := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sc_id, "settlement_id": town_clear, "venue_kind": "open_air_wagon",
	})
	var base_gross := int(base_show["gross_box_office_cp"])
	var morale_before_fest := int(sim.get_settlement(town_fest)["crowd_morale_bp"])

	# Open a real Summer Grand Tourney festival in town_fest via live FestivalTourneySim!
	fest.sync_season_from_tick(1440 * 110, town_fest, String(sim.get_settlement(town_fest)["name"]), ch)
	var fest_show := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sc_id, "settlement_id": town_fest, "venue_kind": "open_air_wagon",
	})
	var fest_gross := int(fest_show["gross_box_office_cp"])
	var morale_after_fest := int(sim.get_settlement(town_fest)["crowd_morale_bp"])
	var expected_25x := (base_gross * 25000) / 10000
	var coin_1 := sim.total_system_coin_cp()

	_check(bool(base_show["ok"]) and bool(fest_show["ok"]) and bool(fest_show["festival_active"]) \
			and int(fest_show["festival_mult_bp"]) == 25000 and fest_gross == expected_25x \
			and morale_after_fest > morale_before_fest + 2000 and coin_0 == coin_1,
		"G3.1: Live FestivalTourneySim synergy multiplies box-office exact 2.5x & booms morale (0 cp drift)",
		"clear=%dcp -> festival=%dcp (expected=%dcp, morale +%dbp)" % [base_gross, fest_gross, expected_25x, morale_after_fest - morale_before_fest])

	# 2. Live WeatherClimateSim Thunderstorm -> Open-Air Pageant Wagon triggers rained_out_cancelled!
	weath.set_weather_override("storm", "Autumn", 18)
	var morale_pre_rain := int(sim.get_troupe(tid)["morale_bp"])
	var rain_res := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sc_id, "settlement_id": town_clear, "venue_kind": "open_air_wagon",
	})
	var morale_post_rain := int(sim.get_troupe(tid)["morale_bp"])
	var coin_2 := sim.total_system_coin_cp()

	_check((not bool(rain_res["ok"])) and String(rain_res.get("error", "")) == "rained_out_cancelled" \
			and String(rain_res.get("weather_state", "")) == "storm" and int(rain_res.get("refund_cp", 0)) > 0 \
			and morale_post_rain < morale_pre_rain and coin_0 == coin_2,
		"G3.2 NegControl: Live WeatherClimateSim thunderstorm triggers rained_out_cancelled w/ atomic refund (0 cp drift)",
		"err=%s refund=%dcp morale=%d->%d" % [String(rain_res.get("error", "")), int(rain_res.get("refund_cp", 0)), morale_pre_rain, morale_post_rain])

	# 3. Relocate indoors to Noble Masque Banquet Hall during the exact same thunderstorm -> Rescued!
	var indoor_res := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sc_id, "settlement_id": town_clear, "venue_kind": "noble_masque_hall",
	})
	var coin_3 := sim.total_system_coin_cp()
	_check(bool(indoor_res["ok"]) and bool(indoor_res["sheltered_rescue"]) and int(indoor_res["net_troupe_cp"]) > 0 and coin_0 == coin_3,
		"G3.3: Relocating to noble_masque_hall during active thunderstorm rescues performance cleanly",
		"sheltered_rescue=%s net=%dcp drift=%d" % [str(indoor_res["sheltered_rescue"]), int(indoor_res["net_troupe_cp"]), coin_3 - coin_0])

	# 4. Winter blizzard also rains/snows out open-air puppet_square -> rescued in covered_hall!
	weath.set_weather_override("blizzard", "Winter", 15)
	var bliz_out := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sc_id, "settlement_id": town_clear, "venue_kind": "puppet_square",
	})
	var bliz_in := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sc_id, "settlement_id": town_clear, "venue_kind": "covered_hall",
	})
	_check((not bool(bliz_out["ok"])) and String(bliz_out.get("error", "")) == "rained_out_cancelled" \
			and bool(bliz_in["ok"]) and bool(bliz_in["sheltered_rescue"]),
		"G3.4: Live WeatherClimateSim winter blizzard blocks outdoor puppet_square & permits covered_hall rescue",
		"outdoor=%s indoor_ok=%s" % [String(bliz_out.get("error", "")), str(bliz_in["ok"])])

	_digest_parts.append(["g3_sim", sim.state_hash(), base_gross, fest_gross])


# ===================================================================== Gate G4: Political Satire Spread, Censor Ban & Royal Patronage

func _gate_g4_political_satire_spread_censor_ban_and_royal_patronage() -> void:
	print("\n[Gate G4] Political Satire Town-to-Town Spread, LibraryPress/Intrigue Bridges, Censor Ban & Royal Patronage")
	var ch := _make_live_chronicle(127)
	var sim := TravellingTroupeSim.new(WORLD_SEED + 23, 1440 * 20, 317)
	var nf := NoticeFeed.new(true)
	var lib := LibraryPressSim.new(WORLD_SEED + 23, 1440 * 20, 317)
	var intr := IntrigueNetworkSim.new(WORLD_SEED + 23, 1440 * 20, 317)

	lib.attach_notice_feed(nf)
	intr.attach_notice_feed(nf)
	sim.attach_subsystems(nf, null, null, null, lib, intr)

	sim.join_slot(0, 92001, "Satirist Fulk Wry-Quill", 2200, "hearthfolk")
	lib.sync_from_chronicle(ch)
	intr.sync_from_chronicle(ch)
	sim.sync_from_chronicle(ch)

	var sids := sim.list_settlement_ids()
	var nids := sim.list_noble_ids()
	lib.register_slot(0, "Satirist Fulk Wry-Quill", "Playwright", "hearthfolk", 2200, 92001, sids[0])
	intr.join_slot(0, 92001, "Satirist Fulk Wry-Quill", 2200)

	# Pick a Chronicle target lord whose realm owns at least one settlement AND find rival-realm settlements!
	var target_nid := nids[0]
	var own_town := sids[0]
	var rival_towns: Array[int] = []
	for cand_nid: int in nids:
		var nd: Dictionary = sim.get_noble(cand_nid)
		var r_id := int(nd["realm_id"])
		var my_t := 0
		var rivs: Array[int] = []
		for sid: int in sids:
			if int(sim.get_settlement(sid)["owner_realm_id"]) == r_id:
				if my_t == 0:
					my_t = sid
			else:
				rivs.append(sid)
		if my_t != 0 and rivs.size() >= 2:
			target_nid = cand_nid
			own_town = my_t
			rival_towns = rivs
			break

	var rep_troupe_before := int(sim.get_noble(target_nid)["court_prestige_bp"])
	var rep_intr_before := int((intr.notables.get(target_nid, {}) as Dictionary).get("reputation_bps", -1))

	var tid := int(sim.submit_command(0, &"troupe_charter_company", {
		"troupe_name": "Copper-Bell Minstrels", "home_settlement_id": rival_towns[0],
	})["troupe_id"])
	var sat_id := int(sim.submit_command(0, &"troupe_compose_script", {
		"troupe_id": tid, "genre": "court_satire", "target_noble_id": target_nid,
	})["script_id"])

	# 1. Stage satire in Rival Town #1, tour to Rival Town #2, stage again, tour to Own Town (3 Chronicle towns total!)
	var r_show1 := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sat_id, "settlement_id": rival_towns[0], "venue_kind": "puppet_square",
	})
	sim.submit_command(0, &"troupe_tour_next_town", {"troupe_id": tid, "settlement_id": rival_towns[1]})
	var r_show2 := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sat_id, "settlement_id": rival_towns[1], "venue_kind": "puppet_square",
	})
	var rep_troupe_mid := int(sim.get_noble(target_nid)["court_prestige_bp"])
	var rep_intr_mid := int((intr.notables.get(target_nid, {}) as Dictionary).get("reputation_bps", -1))
	var lib_bid := int(r_show1.get("library_book_id", 0))

	_check(bool(r_show1["ok"]) and bool(r_show2["ok"]) and (not bool(r_show1["censored_fined"])) \
			and (not bool(r_show2["censored_fined"])) and bool(r_show1["in_rival_jurisdiction"]) \
			and rep_troupe_before - rep_troupe_mid >= 3600 and bool(r_show1["intrigue_synced"]) \
			and (rep_intr_before < 0 or rep_intr_before - rep_intr_mid >= 3600) and lib_bid != 0,
		"G4.1: Political Satire in rival realms slashes lord standing across towns + live Intrigue & LibraryPress sync (0 arrests)",
		"prestige=%d->%d intrigue=%d->%d lib_book=0x%s" % [
			rep_troupe_before, rep_troupe_mid, rep_intr_before, rep_intr_mid, RealmRng.to_hex64(lib_bid).substr(0, 10)])

	# 2. Tour into the lampooned lord's OWN realm (town #3) & stage unlicensed satire -> Censor Raid & Stage Ban!
	var coin_before_raid := sim.total_system_coin_cp()
	sim.submit_command(0, &"troupe_tour_next_town", {"troupe_id": tid, "settlement_id": own_town})
	var raid_show := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sat_id, "settlement_id": own_town, "venue_kind": "open_air_wagon",
	})
	var coin_after_raid := sim.total_system_coin_cp()
	var spread := sim.get_ballad_spread(sat_id)
	var board_own := nf.get_notice_board(0, own_town)
	var has_ban_edict := false
	for br: Dictionary in board_own:
		if String(br.get("text", "")).contains("CENSOR STAGE BAN"):
			has_ban_edict = true
	var lib_banned := lib.forbidden_index.has(lib_bid)

	_check(bool(raid_show["ok"]) and bool(raid_show["censored_fined"]) \
			and String(raid_show["censor_status"]) == "troupe_censored_fined" \
			and int(raid_show["censor_fine_cp"]) == TravellingTroupeSim.CENSOR_FINE_CP \
			and int(raid_show["ban_edict_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and (spread["town_ids"] as Array).size() == 3 \
			and coin_before_raid == coin_after_raid and has_ban_edict and lib_banned,
		"G4.2: Unlicensed satire in lampooned lord's own realm triggers Magistrate Censor Raid, Ban Edict & Library Index ban (3 towns spread)",
		"fine=%dcp spread_towns=%d edict=%s lib_banned=%s" % [
			int(raid_show["censor_fine_cp"]), (spread["town_ids"] as Array).size(), str(has_ban_edict), str(lib_banned)])

	# 3. Negative Control: Re-staging publicly in censored town MUST be blocked!
	var blocked_show := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sat_id, "settlement_id": own_town, "venue_kind": "open_air_wagon",
	})
	_check((not bool(blocked_show["ok"])) and String(blocked_show.get("error", "")) == "stage_banned_in_town",
		"G4.3 NegControl: Censored troupe blocked from staging again in banned town",
		"error=%s" % String(blocked_show.get("error", "")))

	# 4. Royal Patronage Charter + Weekly Retainer Payout (0 cp drift!) + Live Patron Heraldry Livery!
	var royal_nid := nids[0]
	for nid: int in nids:
		if bool(sim.get_noble(nid)["is_royal"]):
			royal_nid = nid
			break
	var coin_p0 := sim.total_system_coin_cp()
	var pat_r := sim.submit_command(0, &"troupe_manage_patronage", {
		"troupe_id": tid, "action": "petition_patron", "patron_noble_id": royal_nid,
	})
	var ret_r := sim.submit_command(0, &"troupe_manage_patronage", {
		"troupe_id": tid, "action": "collect_retainer", "patron_noble_id": royal_nid,
	})
	var coin_p1 := sim.total_system_coin_cp()
	var tr_pat := sim.get_troupe(tid)
	var livery_blazon := String((tr_pat["livery_arms"] as Dictionary).get("blazon", ""))

	_check(bool(pat_r["ok"]) and bool(ret_r["ok"]) and bool(tr_pat["royal_patronage"]) \
			and int(ret_r["retainer_paid_cp"]) == TravellingTroupeSim.ROYAL_PATRON_RETAINER_CP \
			and livery_blazon != "" and coin_p0 == coin_p1,
		"G4.4: Royal Patronage granted w/ live HeraldryGenerator Livery Arms & weekly retainer (0 cp drift)",
		"patron=%s retainer=%dcp blazon='%s'" % [String(pat_r["patron_name"]), int(ret_r["retainer_paid_cp"]), livery_blazon])

	_digest_parts.append(["g4_sim", sim.state_hash(), rep_troupe_mid, int(spread["total_prestige_slashed_bp"])])


# ===================================================================== Gate G5: Strict 2-Player Co-op Isolation

func _gate_g5_strict_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Royal Patron Impresario vs Slot 1 Banned Satirist)")
	var ch := _make_live_chronicle(127)
	var sim := TravellingTroupeSim.new(WORLD_SEED + 37, 1440 * 24, 318)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 37, 318, 1440 * 24)
	var fest := FestivalTourneySim.new(WORLD_SEED + 37, 1440 * 24)

	ledger.join_player(0, 93001, "Lady Seraphina (Impresario)", "Highcrown", "imperial", 2000)
	ledger.join_player(1, 93002, "Pippin Copper-Bell (Satirist)", "Ashwick", "hearthfolk", 2000)
	sim.attach_subsystems(nf, ledger, fest)
	sim.join_slot(0, 93001, "Lady Seraphina (Impresario)", 2000, "imperial")
	sim.join_slot(1, 93002, "Pippin Copper-Bell (Satirist)", 2000, "hearthfolk")
	sim.sync_from_chronicle(ch)

	var sids := sim.list_settlement_ids()
	var nids := sim.list_noble_ids()
	var royal_nid := nids[0]
	for nid: int in nids:
		if bool(sim.get_noble(nid)["is_royal"]):
			royal_nid = nid
			break

	# Pick a target lord & towns for Slot 1's satire tour
	var target_nid := nids[mini(1, nids.size() - 1)]
	var own_town := int(sim.get_noble(target_nid)["settlement_id"])
	var fest_town := sids[0]
	fest.sync_season_from_tick(1440 * 110, fest_town, String(sim.get_settlement(fest_town)["name"]), ch)

	# Slot 0 executes via GameCommand: charter heroic troupe, award $i64 Pearwood Lute, play Festival, win Royal Patronage!
	var c0_ch := GameCommand.make(93001, &"troupe_charter_company", {"troupe_name": "The Gilded Moth Players", "home_settlement_id": fest_town}, 0)
	var t0 := int(sim.execute_command(c0_ch)["troupe_id"])
	var s0 := int(sim.execute_command(GameCommand.make(93001, &"troupe_compose_script", {"troupe_id": t0, "genre": "miracle_morality"}, 0))["script_id"])
	var lute0 := int(sim.execute_command(GameCommand.make(93001, &"troupe_manage_patronage", {
		"troupe_id": t0, "action": "award_masterwork", "patron_noble_id": royal_nid, "item_kind": "pearwood_lute",
	}, 0))["item_id"])
	sim.execute_command(GameCommand.make(93001, &"troupe_stage_performance", {
		"troupe_id": t0, "script_id": s0, "settlement_id": fest_town, "venue_kind": "open_air_wagon",
	}, 0))
	sim.execute_command(GameCommand.make(93001, &"troupe_manage_patronage", {
		"troupe_id": t0, "action": "petition_patron", "patron_noble_id": royal_nid,
	}, 0))
	sim.execute_command(GameCommand.make(93001, &"troupe_manage_patronage", {
		"troupe_id": t0, "action": "collect_retainer", "patron_noble_id": royal_nid,
	}, 0))

	var slot0_hash_before_s1 := sim.slot_hash(0)
	var slot0_coin_before_s1 := int(sim.get_slot_state(0)["coin_cp"])

	# Slot 1 executes via GameCommand: subversive satire tour across 3 towns -> Censor Raid & Stage Ban!
	var t1 := int(sim.execute_command(GameCommand.make(93002, &"troupe_charter_company", {
		"troupe_name": "Copper-Bell Minstrels", "home_settlement_id": sids[0],
	}, 1))["troupe_id"])
	var s1 := int(sim.execute_command(GameCommand.make(93002, &"troupe_compose_script", {
		"troupe_id": t1, "genre": "court_satire", "target_noble_id": target_nid,
	}, 1))["script_id"])
	for tour_sid: int in [sids[0], sids[1], own_town]:
		if not sim.is_troupe_banned_in_town(t1, tour_sid):
			sim.execute_command(GameCommand.make(93002, &"troupe_tour_next_town", {"troupe_id": t1, "settlement_id": tour_sid}, 1))
			sim.execute_command(GameCommand.make(93002, &"troupe_stage_performance", {
				"troupe_id": t1, "script_id": s1, "settlement_id": tour_sid, "venue_kind": "open_air_wagon",
			}, 1))

	var st0 := sim.get_slot_state(0)
	var st1 := sim.get_slot_state(1)
	var slot0_board_own := nf.get_notice_board(0, own_town)
	var slot0_got_s1_ban_notice := false
	for br: Dictionary in slot0_board_own:
		if String(br.get("text", "")).contains("Copper-Bell"):
			slot0_got_s1_ban_notice = true

	_check(sim.slot_hash(0) == slot0_hash_before_s1 and int(st0["coin_cp"]) == slot0_coin_before_s1 \
			and int(st0["censor_fines_paid_cp"]) == 0 and int(st0["active_ban_count"]) == 0 \
			and int(st1["censor_fines_paid_cp"]) > 0 and int(st1["active_ban_count"]) >= 1 \
			and (not slot0_got_s1_ban_notice) and ledger.get_item(0, lute0) != null and ledger.get_item(1, lute0) == null,
		"G5.1: Strict 2P Co-op Isolation — Slot 1 censor fines/bans/notices have ZERO bleed into Slot 0",
		"slot0_fines=%d slot0_bans=%d | slot1_fines=%d slot1_bans=%d" % [
			int(st0["censor_fines_paid_cp"]), int(st0["active_ban_count"]),
			int(st1["censor_fines_paid_cp"]), int(st1["active_ban_count"])])

	# Negative Control: Cross-slot tampering rejected!
	var hijack_stage := sim.execute_command(GameCommand.make(93002, &"troupe_stage_performance", {
		"troupe_id": t0, "script_id": s0, "settlement_id": fest_town, "venue_kind": "open_air_wagon",
	}, 1))
	var hijack_pat := sim.execute_command(GameCommand.make(93002, &"troupe_manage_patronage", {
		"troupe_id": t0, "action": "collect_retainer", "patron_noble_id": royal_nid,
	}, 1))
	_check((not bool(hijack_stage["ok"])) and String(hijack_stage.get("error", "")) == "troupe_not_owned_by_slot" \
			and (not bool(hijack_pat["ok"])) and String(hijack_pat.get("error", "")) == "troupe_not_owned_by_slot",
		"G5.2 NegControl: Cross-slot troupe commandeering rejected cleanly",
		"stage_err=%s pat_err=%s" % [String(hijack_stage.get("error", "")), String(hijack_pat.get("error", ""))])

	_digest_parts.append(["g5_2p", sim.state_hash(), sim.slot_hash(0), sim.slot_hash(1)])


# ===================================================================== Gate G6: Lossless $i64 Format-3 Round-Trip & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 Persistence, Format-3 .rlmsav Round-Trip & Static Hygiene")
	var ch := _make_live_chronicle(127)
	var sim := TravellingTroupeSim.new(WORLD_SEED + 53, 1440 * 30, 319)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 53, 319, 1440 * 30)
	ledger.join_player(0, 94001, "Impresario Aldous", "Highcrown", "imperial", 2500)
	ledger.join_player(1, 94002, "Satirist Beatrix", "Valenmere", "hearthfolk", 2500)
	sim.attach_subsystems(nf, ledger)
	sim.join_slot(0, 94001, "Impresario Aldous", 2500, "imperial")
	sim.join_slot(1, 94002, "Satirist Beatrix", 2500, "hearthfolk")
	sim.sync_from_chronicle(ch)

	var sids := sim.list_settlement_ids()
	var nids := sim.list_noble_ids()
	var t0 := int(sim.submit_command(0, &"troupe_charter_company", {"troupe_name": "The Gilded Moth Players", "home_settlement_id": sids[0]})["troupe_id"])
	var sc0 := int(sim.submit_command(0, &"troupe_compose_script", {"troupe_id": t0, "genre": "chanson_heroic"})["script_id"])
	var lute_id := int(sim.submit_command(0, &"troupe_manage_patronage", {
		"troupe_id": t0, "action": "award_masterwork", "patron_noble_id": nids[0], "item_kind": "pearwood_lute",
	})["item_id"])
	var book_id := int(sim.submit_command(0, &"troupe_manage_patronage", {
		"troupe_id": t0, "action": "award_masterwork", "patron_noble_id": nids[0], "item_kind": "illuminated_prompt_book",
	})["item_id"])
	sim.submit_command(0, &"troupe_stage_performance", {"troupe_id": t0, "script_id": sc0, "settlement_id": sids[0], "venue_kind": "noble_masque_hall"})

	var orig_hash := sim.state_hash()

	# 1. export_state_dict / import_state_dict round-trip + tamper rejection
	var snap := sim.export_state_dict(true)
	var sim2 := TravellingTroupeSim.new(1, 0, 1)
	var imp_ok := sim2.import_state_dict(snap, true)
	var bad_snap := snap.duplicate(true)
	bad_snap["crown_treasury_cp"] = int(bad_snap["crown_treasury_cp"]) + 999
	var imp_bad := sim2.import_state_dict(bad_snap, true)
	_check(bool(imp_ok["ok"]) and sim2.state_hash() == orig_hash and sim2.troupes.has(t0) \
			and sim2.scripts.has(sc0) and (not bool(imp_bad["ok"])) and String(imp_bad.get("error", "")) == "checksum_mismatch",
		"G6.1: Lossless $i64 export_state_dict / import_state_dict exact hash parity + tamper checksum rejection",
		"hash=%s tamper=%s" % [orig_hash.substr(0, 14), String(imp_bad.get("error", ""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (NOTB + LDGR) disk round-trip + bad-magic & bad-CRC rejection!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_travelling_troupes_test.rlmsav")
	if tmp_path == "realmgdx_travelling_troupes_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://travelling_troupes_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 99, 319, 1440 * 30)
	var unp := TravellingTroupeSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: TravellingTroupeSim = unp.get("sim", null)
	var lute_rt: ItemModel = restored_ledger.get_item(0, lute_id)
	var book_rt: ItemModel = restored_ledger.get_item(0, book_id)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := TravellingTroupeSim.unpack_format3_envelope(bad_magic)
	var r_bc := TravellingTroupeSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and lute_rt != null and lute_rt.promoted and lute_rt.item_id == lute_id \
		and book_rt != null and book_rt.promoted and book_rt.item_id == book_id \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 NOTB + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/world/troupes/**!
	var files := _list_gd_files("res://world/troupes")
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

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(lute_id), RealmRng.to_hex64(book_id)])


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
