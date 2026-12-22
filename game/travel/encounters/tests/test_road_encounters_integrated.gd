extends SceneTree
## Integrated Headless Gate Suite for Dynamic Overworld Encounters, Road Ambushes,
## Wandering Pedlars & Pilgrim Wayshrines (`game/travel/encounters/`) for REALM: Living World (`RealmGDX`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://travel/encounters/tests/test_road_encounters_integrated.gd

const VOX := 1.0 / 16.0
const LOT_MARGIN := 10
const WORLD_SEED := 7474747474747474  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX DYNAMIC ROAD ENCOUNTERS DIRECTOR INTEGRATED GATE SUITE ===")

	RoadEncounterDirector.ensure_commands_registered()

	_gate_g1_commands_and_16_roadside_voxel_builds()
	_gate_g2_chronicle_37_biomes_and_dynamic_shifts()
	_gate_g3_all_8_resolution_approaches_and_cross_systems()
	_gate_g4_strict_negative_controls()
	_gate_g5_strict_2p_coop_isolation()
	_gate_g6_format3_save_i64_tamper_and_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== ROAD ENCOUNTERS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle() -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 11, DataRoot.schema_path(), {"world.size": "small"}))
	if ok:
		ch.call(&"advance_days", 25)
	return ch


func _find_blood_moon_day(astro: AstronomyOmensSim) -> int:
	var scan := astro.scan_celestial_events(0, 720)
	var bms: Array = scan.get("blood_moons", [])
	if not bms.is_empty():
		return int((bms[0] as Dictionary)["total_days"])
	return 14


func _find_normal_clear_day(astro: AstronomyOmensSim) -> int:
	for d in range(1, 180):
		var ev := astro.evaluate_celestial_events_for_day(d)
		if not bool(ev["is_blood_moon"]) and not bool(ev["is_solar_eclipse"]):
			return d
	return 5


# ===================================================================== Gate G1: 5 CommandOps & 4x4=16 Roadside Dioramas

func _gate_g1_commands_and_16_roadside_voxel_builds() -> void:
	print("\n[Gate G1] 5 Slot-Scoped CommandOps & 4 Roadside Encounter Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in RoadEncounterDirector.ENCOUNTER_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	_check(cmds_ok and RoadEncounterDirector.ENCOUNTER_COMMANDS.size() == 5,
		"G1.1: All 5 slot-scoped Road Encounter CommandOps registered cleanly",
		"ops=%d" % RoadEncounterDirector.ENCOUNTER_COMMANDS.size())

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var royal_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 70101, "imperial", {
		"entity_kind": "royal_treasury",
		"entity_name": "Crown Exchequer Escort",
		"division": "per_pale",
		"field_primary": "azure",
		"field_secondary": "gules",
		"charge": "crown",
		"charge_tincture": "or",
		"banner_shape": "swallowtail",
	})
	var outlaw_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 70202, "clanfolk", {
		"entity_kind": "brigand_band",
		"entity_name": "The Red-Thorn Tollmen",
		"division": "per_bend",
		"field_primary": "gules",
		"field_secondary": "sable",
		"charge": "sword",
		"charge_tincture": "or",
		"banner_shape": "swallowtail",
	})

	for i in RoadEncounterVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = RoadEncounterVoxelBuilder.ALL_DIORAMAS[i]
		var use_arms := outlaw_arms if did == &"roadside_ambush_barricade" else royal_arms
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
			var plan := RoadEncounterVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 7200 + i * 37,
				"facing": fac,
				"arms": use_arms,
			})
			var pad := _make_padded_volume(plan["lot_size"], RoadEncounterVoxelBuilder.GROUND_PAD_DEPTH)
			var res := RoadEncounterVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if float(paud.get("cloth_roughness_min", 0.0)) < 0.85 or absf(float(paud.get("cloth_metallic", 1.0))) > 1e-6:
				cloth_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := RoadEncounterVoxelBuilder.plan_for({"diorama_id": did, "seed": 7200 + i * 37, "arms": use_arms})
		var pad_a := _make_padded_volume(p_a["lot_size"], RoadEncounterVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := RoadEncounterVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], RoadEncounterVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := RoadEncounterVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and cloth_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-28s" % [i + 2, did], "flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 cloth_ok=%s det=%s" % [
			flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(cloth_ok), str(det_ok)])

	# Composite Panel-3 vignette check (0 floaters, 0 overflow, valid mesh!)
	var vpad := _make_padded_volume(Vector3i(234, 86, 110), RoadEncounterVoxelBuilder.GROUND_PAD_DEPTH)
	var vres := RoadEncounterVoxelBuilder.build_wayshrine_and_wagon_vignette(vpad["vol"], vpad["origin"], royal_arms, 7311)
	var vflt := _check_floating(vres)
	var vovf := _check_lot_overflow(vres)
	var vmsh := _check_mesh(vres)
	_check(total_builds == 16 and max_pal < 255 and int(vflt["floating"]) == 0 and int(vovf["outside"]) == 0 and bool(vmsh["ok"]),
		"G1.6: Total 4x4=16 builds + Panel-3 composite vignette verified (0 floaters, 0 overflow, pal < 255)",
		"builds=%d max_pal=%d/255 vig_flt=%d vig_ovf=%d" % [total_builds, max_pal, int(vflt["floating"]), int(vovf["outside"])])

	# Negative Controls: injected floater, lot overflow, and forged swaying/glowing cloth MUST be caught!
	var nc_p := RoadEncounterVoxelBuilder.plan_for({"diorama_id": &"wandering_pedlar_cart", "seed": 7299, "arms": royal_arms})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], RoadEncounterVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := RoadEncounterVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var stone_id: int = int(((nc_res["palette"] as VoxelPalette).groups[&"stone"] as Array)[0])
	var nc_o: Vector3i = nc_res["lot_origin"]
	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 12, nc_o.y + 74, nc_o.z + 12, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 4, nc_o.y + 6, nc_o.z + 24, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := RoadEncounterVoxelBuilder.make_encounter_palette()
	var bad_entries: Array = bad_pal.get("_entries")
	var patch_id: int = int((bad_pal.groups[&"patch_ochre"] as Array)[0])
	bad_entries[patch_id] = [(bad_entries[patch_id] as Array)[0], 0.42, true, VoxelPalette.Surface.CLOTH]
	var bad_paud := RoadEncounterVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_paud["ok"])) and int(bad_paud["sway_violations"]) == 1 and int(bad_paud["glow_violations"]) == 1,
		"G1.9 NegControl: STYLE_RULES §3.4 swaying/glowing cloth audit violation caught",
		"sway_bad=%d glow_bad=%d" % [int(bad_paud["sway_violations"]), int(bad_paud["glow_violations"])])


# ===================================================================== Gate G2: Chronicle Corridors, 37 Biomes & Dynamic Weight Shifts

func _gate_g2_chronicle_37_biomes_and_dynamic_shifts() -> void:
	print("\n[Gate G2] Live Chronicle Road Corridors, Full 37/37 Biome Coverage & Weather/Celestial/Mercenary/Caravan/Fauna Shifts")
	var ch := _make_live_chronicle()
	var dir := RoadEncounterDirector.new(WORLD_SEED, 2880, 310, true)
	var nf := NoticeFeed.new(true)
	var wsim := WeatherClimateSim.new(WORLD_SEED, "taiga", 120 * WeatherClimateSim.TICKS_PER_DAY + 720, true)
	var astro := AstronomyOmensSim.new(WORLD_SEED, 1440, "clear")
	var merc := MercenaryCompanySim.new(WORLD_SEED, 2880)
	var car := CaravanRouteSim.new(WORLD_SEED, 2880)
	var fauna := FaunaEcologySim.new(WORLD_SEED, 480, true)

	merc.attach_subsystems(nf, wsim)
	merc.sync_from_chronicle(ch)
	car.sync_from_chronicle(ch)
	dir.attach_subsystems(wsim, astro, merc, car, fauna, null, null, nf)
	var sync_res := dir.sync_from_chronicle(ch)
	dir.join_slot(0, 91001, "Warden Rowena", 1000)

	var cov := dir.verify_37_biome_coverage()
	var all_37_sum_ok := true
	var normal_day := _find_normal_clear_day(astro)
	astro.set_time(normal_day * AstronomyOmensSim.TICKS_PER_DAY + 12 * 60, "clear")
	var normal_rev_sum := 0
	for bid: String in dir.biome_order:
		var w := dir.compute_encounter_weights("", bid, {"weather_state": "clear", "season": "Summer"})
		var wb: Dictionary = w["weights_bp"]
		var s := 0
		for ak: String in RoadEncounterDirector.ARCHETYPE_ORDER:
			s += int(wb.get(ak, 0))
		if s != RoadEncounterDirector.BPS_SCALE:
			all_37_sum_ok = false
		normal_rev_sum += int(wb.get("blood_moon_revenant", 0))
	_check(bool(sync_res["ok"]) and bool(sync_res["chronicle_bound"]) and int(sync_res["corridor_count"]) >= 3 \
			and bool(cov["ok"]) and int(cov["total_biomes"]) == _biome_n() and all_37_sum_ok,
		"G2.1: Live C++ Chronicle indexed road corridors & all 37/37 canonical biomes covered (sum=10000 bp each)",
		"realms=%d setls=%d corridors=%d biomes=%d/37" % [
			int(sync_res["realm_count"]), int(sync_res["settlement_count"]), int(sync_res["corridor_count"]), int(cov["total_biomes"])])

	# G2.2: WeatherClimateSim Blizzard vs Clear Summer + FaunaEcologySim winter wolf vs summer stag shift!
	var cors := dir.list_corridors()
	var ck0 := String((cors[0] as Dictionary)["corridor_key"])
	dir.configure_corridor(ck0, {"biome_id": "taiga", "danger_bp": 3500, "prosperity_bp": 5000})
	wsim.set_weather_override("clear", "Summer", 12, 60, 180, 210, 0, 800, 0)
	var w_summer := dir.compute_encounter_weights(ck0, "taiga")
	wsim.set_weather_override("blizzard", "Winter", 20, 275, 320, -145, 9600, 22, 0)
	var w_blizz := dir.compute_encounter_weights(ck0, "taiga")

	var str_sum := int((w_summer["weights_bp"] as Dictionary)["stranded_merchant_storm"])
	var str_blz := int((w_blizz["weights_bp"] as Dictionary)["stranded_merchant_storm"])
	var wolf_sum := int((w_summer["weights_bp"] as Dictionary)["wolf_pack_stalk"])
	var wolf_blz := int((w_blizz["weights_bp"] as Dictionary)["wolf_pack_stalk"])
	var f_sum_lbl := String((w_summer["fauna"] as Dictionary)["wildlife_label"])
	var f_blz_lbl := String((w_blizz["fauna"] as Dictionary)["wildlife_label"])
	_check(str_blz > str_sum + 1200 and wolf_blz > wolf_sum + 400 and f_sum_lbl != f_blz_lbl,
		"G2.2: Winter Blizzard surges stranded_merchant_storm & wolf_pack_stalk + shifts Fauna wildlife hazard",
		"stranded %d->%d bp · wolf %d->%d bp · fauna '%s' -> '%s'" % [str_sum, str_blz, wolf_sum, wolf_blz, f_sum_lbl, f_blz_lbl])

	# G2.3: AstronomyOmensSim Blood Moon gate (0 bp under normal sky vs huge surge under live Blood Moon!)
	var bm_day := _find_blood_moon_day(astro)
	wsim.set_weather_override("clear", "Autumn", 22, 70, 200, 80, 0, 650, 0)
	astro.set_time(bm_day * AstronomyOmensSim.TICKS_PER_DAY + 22 * 60, "clear")
	var w_bm := dir.compute_encounter_weights(ck0, "necropolis_plain")
	var rev_bm := int((w_bm["weights_bp"] as Dictionary)["blood_moon_revenant"])
	_check(normal_rev_sum == 0 and bool((w_bm["celestial"] as Dictionary)["is_blood_moon"]) and rev_bm >= 2500,
		"G2.3: Blood Moon gate strictly blocks blood_moon_revenant under normal sky (0 bp across 37 biomes) & surges on live Blood Moon",
		"normal_37_sum=%d bp · blood_moon_day=%d revenant=%d bp" % [normal_rev_sum, bm_day, rev_bm])
	_digest_parts.append(["g2_shifts", str_blz, wolf_blz, rev_bm])

	# G2.4: Live MercenaryCompanySim mutiny + CaravanRouteSim low-safety corridor spikes brigand_toll_barricade!
	astro.set_time(normal_day * AstronomyOmensSim.TICKS_PER_DAY + 10 * 60, "clear")
	wsim.set_weather_override("clear", "Spring", 10, 60, 180, 160, 0, 800, 0)
	var before_mut := dir.compute_encounter_weights(ck0, "mixed_forest")
	var brig_before := int((before_mut["weights_bp"] as Dictionary)["brigand_toll_barricade"])

	# Charter & mutiny a real Free Company inside live MercenaryCompanySim!
	merc.join_slot(1, 91099, "Capt. Blackthorne", 4000)
	var ch_m := merc.submit_command(1, &"merc_charter_company", {
		"company_name": "The Red-Thorn Deserters",
		"culture_id": "clanfolk",
		"pikemen": 10, "crossbowmen": 6, "heavy_lancers": 4, "sappers": 2,
		"initial_ration_days": 1,
	})
	var mid := int(ch_m["company_id"])
	var open_cons := merc.list_contracts("open")
	if not open_cons.is_empty():
		merc.submit_command(1, &"merc_sign_contract", {"company_id": mid, "contract_id": int((open_cons[0] as Dictionary)["contract_id"])})
	merc.submit_command(1, &"merc_pay_and_collect", {"company_id": mid, "action": "skip_payroll"})
	merc.submit_command(1, &"merc_pay_and_collect", {"company_id": mid, "action": "skip_payroll"})
	merc.submit_command(1, &"merc_pay_and_collect", {"company_id": mid, "action": "skip_payroll"})
	var after_mut := dir.compute_encounter_weights(ck0, "mixed_forest")
	var brig_after := int((after_mut["weights_bp"] as Dictionary)["brigand_toll_barricade"])
	var rolled_amb := dir.roll_encounter(0, ck0, "mixed_forest", {"force_archetype": "brigand_toll_barricade"})
	var enc_amb: Dictionary = rolled_amb["encounter"]
	_check(bool(merc.get_company(mid)["company_mutinied"]) and brig_after > brig_before + 1200 \
			and bool(enc_amb["mutinied_brigands"]) and String(enc_amb["brigand_company_name"]) == "The Red-Thorn Deserters",
		"G2.4: Live MercenaryCompanySim mutiny spikes brigand_toll_barricade & transfers deserter heraldry/identity",
		"brigand %d->%d bp · band='%s'" % [brig_before, brig_after, String(enc_amb["brigand_company_name"])])

	# G2.5: Prosperous low-danger corridor favors Wandering Pedlars & Pilgrim Wayshrines!
	var dir_peace := RoadEncounterDirector.new(WORLD_SEED + 3, 2880, 310, true)
	dir_peace.sync_from_chronicle(ch)
	var ck_safe := String((dir_peace.list_corridors()[0] as Dictionary)["corridor_key"])
	dir_peace.configure_corridor(ck_safe, {"biome_id": "temperate_meadow", "danger_bp": 1400, "prosperity_bp": 8400, "patrol_bp": 7600, "war_pressure_bp": 0})
	var w_safe := dir_peace.compute_encounter_weights(ck_safe, "temperate_meadow", {"weather_state": "clear", "season": "Spring"})
	var w_sbp: Dictionary = w_safe["weights_bp"]
	var peaceful_sum := int(w_sbp["wandering_pedlar"]) + int(w_sbp["pilgrim_wayshrine"])
	var brig_safe := int(w_sbp["brigand_toll_barricade"])
	_check(peaceful_sum > brig_safe * 4 and int(w_sbp["wandering_pedlar"]) >= 2500 and int(w_sbp["pilgrim_wayshrine"]) >= 2000,
		"G2.5: Safe prosperous Chronicle corridor heavily spawns Wandering Pedlars & Pilgrim Wayshrines",
		"pedlar=%d bp · wayshrine=%d bp · brigand=%d bp" % [int(w_sbp["wandering_pedlar"]), int(w_sbp["pilgrim_wayshrine"]), brig_safe])


# ===================================================================== Gate G3: All 8 Tactical RPG Resolution Approaches

func _gate_g3_all_8_resolution_approaches_and_cross_systems() -> void:
	print("\n[Gate G3] All 8 Multi-Resolution Approaches + Live ItemLedger, CartographySim & NoticeFeed Mutations")
	var ch := _make_live_chronicle()
	var dir := RoadEncounterDirector.new(WORLD_SEED + 10, 4320, 310, true)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 10, 310, 4320)
	var carto := CartographySim.new(WORLD_SEED + 10, 4320, 310)
	carto.attach_notice_feed(nf)
	carto.sync_from_chronicle(ch)

	dir.attach_subsystems(null, null, null, null, null, ledger, carto, nf)
	dir.sync_from_chronicle(ch)

	dir.join_slot(0, 82001, "Warden Gareth", 1200, {"combat": 82, "stealth": 78, "parley": 80})
	dir.join_slot(1, 82002, "Rogue Malakor", 1200, {"combat": 68, "stealth": 80, "parley": 72})
	ledger.join_player(0, 82001, "Warden Gareth", "Harrow Ford", "imperial", 1200)
	ledger.join_player(1, 82002, "Rogue Malakor", "Harrow Ford", "clanfolk", 1200)
	carto.join_slot(0, 82001, "Warden Gareth", 1200, "imperial")
	carto.join_slot(1, 82002, "Rogue Malakor", 1200, "clanfolk")

	var cors := dir.list_corridors()
	var ck0 := String((cors[0] as Dictionary)["corridor_key"])
	var ck1 := String((cors[mini(1, cors.size() - 1)] as Dictionary)["corridor_key"])
	dir.configure_corridor(ck0, {"danger_bp": 6500, "biome_id": "mixed_forest"})
	dir.configure_corridor(ck1, {"danger_bp": 5800, "biome_id": "temperate_meadow"})

	# G3.1: TRADE_CURIO on Wandering Pedlar -> real promoted `$i64` ItemLedger curio!
	var r_ped := dir.submit_command(0, &"enc_roll_encounter", {"corridor_key": ck0, "biome_id": "temperate_meadow", "force_archetype": "wandering_pedlar"})
	var ped_id := int(r_ped["encounter_id"])
	var trade_res := dir.submit_command(0, &"enc_trade_pedlar", {"encounter_id": ped_id, "curio_sku": "curio_astrolabe_dial"})
	var curio_iid := int(trade_res.get("minted_item_id", 0))
	var curio_model := ledger.get_item(0, curio_iid)
	_check(bool(trade_res["ok"]) and curio_iid > RealmRng.MAX_JSON_SAFE_INT and curio_model != null \
			and int(trade_res["coin_delta_cp"]) == -165 and curio_model.display_name.find("Astrolabe") >= 0,
		"G3.1: TRADE_CURIO buys Pedlar Curio & mints promoted $i64 ItemModel directly into ItemLedger",
		"item_id=%d name='%s' coin=%dcp" % [curio_iid, curio_model.display_name if curio_model else "", int(trade_res["slot_coin_cp"])])

	# G3.2: BLESS_SHRINE on Pilgrim Wayshrine -> blessing + omen ward + CartographySim shelter pin!
	var r_shr := dir.roll_encounter(0, ck0, "blossom_vale", {"force_archetype": "pilgrim_wayshrine"})
	var shr_id := int(r_shr["encounter_id"])
	var bless_res := dir.resolve_encounter(0, shr_id, "BLESS_SHRINE", {"offer_cp": 20})
	var pins_s0 := carto.list_pins(0, "shelter")
	var sl0_after_shrine := dir.get_slot_state(0)
	_check(bool(bless_res["ok"]) and int(sl0_after_shrine["blessing_charges"]) == 1 \
			and int(sl0_after_shrine["omen_ward_bp"]) == 2500 and pins_s0.size() == 1 \
			and int(bless_res["carto_pin_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G3.2: BLESS_SHRINE grants blessing/ward & auto-unlocks Pilgrim Wayshrine pin on CartographySim",
		"ward=%d bp · shelter_pins=%d" % [int(sl0_after_shrine["omen_ward_bp"]), pins_s0.size()])

	# G3.3: STEALTH_BYPASS, COMBAT_CLEAR, PARLEY_INTIMIDATE & BRIBE_TOLL on Brigand / Patrol encounters!
	var r_amb1 := dir.roll_encounter(0, ck0, "mixed_forest", {"force_archetype": "brigand_toll_barricade"})
	var st_res := dir.resolve_encounter(0, int(r_amb1["encounter_id"]), "STEALTH_BYPASS", {"stealth_bonus": 15})
	var danger_before_clear := int(dir.get_corridor(ck0)["danger_bp"])
	var r_amb2 := dir.roll_encounter(0, ck0, "mixed_forest", {"force_archetype": "brigand_toll_barricade"})
	var cb_res := dir.resolve_encounter(0, int(r_amb2["encounter_id"]), "COMBAT_CLEAR", {"combat_bonus": 18})
	var danger_after_clear := int(dir.get_corridor(ck0)["danger_bp"])
	var r_pat1 := dir.roll_encounter(0, ck0, "mixed_forest", {"force_archetype": "patrol_toll_check"})
	var pa_res := dir.resolve_encounter(0, int(r_pat1["encounter_id"]), "PARLEY_INTIMIDATE", {"parley_bonus": 15})
	var r_pat2 := dir.roll_encounter(0, ck0, "mixed_forest", {"force_archetype": "patrol_toll_check"})
	var br_res := dir.resolve_encounter(0, int(r_pat2["encounter_id"]), "BRIBE_TOLL")
	var danger_pins_s0 := carto.list_pins(0, "danger")
	_check(bool(st_res["ok"]) and bool(cb_res["ok"]) and bool(cb_res["check_passed"]) \
			and danger_after_clear < danger_before_clear and bool(pa_res["ok"]) and bool(br_res["ok"]) \
			and danger_pins_s0.size() >= 1,
		"G3.3: STEALTH_BYPASS, COMBAT_CLEAR (lowers road danger), PARLEY_INTIMIDATE & BRIBE_TOLL all succeed",
		"danger %d->%d bp · danger_pins=%d" % [danger_before_clear, danger_after_clear, danger_pins_s0.size()])

	# G3.4: RESCUE_ESCORTS on Overturned Tax Wagon -> commendation + reward + promoted $i64 Writ + NoticeFeed!
	var r_wag0 := dir.roll_encounter(0, ck0, "chalk_downs", {"force_archetype": "overturned_tax_wagon"})
	var resc_res := dir.resolve_encounter(0, int(r_wag0["encounter_id"]), "RESCUE_ESCORTS")
	var writ_iid := int(resc_res["minted_item_id"])
	var writ_model := ledger.get_item(0, writ_iid)
	_check(bool(resc_res["ok"]) and int(resc_res["coin_delta_cp"]) == 320 and int(resc_res["standing_delta"]) > 0 \
			and writ_iid > RealmRng.MAX_JSON_SAFE_INT and writ_model != null and nf.get_toasts(0).size() >= 2,
		"G3.4: RESCUE_ESCORTS wins royal commendation, +320cp reward, $i64 Writ & NoticeFeed commendation",
		"writ_id=%d rep=%d bp · notices_s0=%d" % [writ_iid, int(resc_res["slot_reputation_bp"]), nf.get_toasts(0).size()])

	# G3.5: LOOT_WRECKAGE on Overturned Tax Wagon (Slot 1) -> plunder gold + notoriety/bounty spike + NoticeFeed wanted poster!
	var r_wag1 := dir.roll_encounter(1, ck1, "badlands", {"force_archetype": "overturned_tax_wagon"})
	var loot_res := dir.resolve_encounter(1, int(r_wag1["encounter_id"]), "LOOT_WRECKAGE")
	var loot_iid := int(loot_res["minted_item_id"])
	var loot_model := ledger.get_item(1, loot_iid)
	_check(bool(loot_res["ok"]) and int(loot_res["coin_delta_cp"]) == 440 \
			and int(loot_res["slot_notoriety_bp"]) >= 2800 and int(loot_res["slot_bounty_cp"]) >= 450 \
			and loot_model != null and nf.get_toasts(1).size() >= 1,
		"G3.5: LOOT_WRECKAGE seizes royal tax coffer, spikes notoriety/bounty & posts NoticeFeed wanted poster",
		"notoriety=%d bp · bounty=%d cp · notices_s1=%d" % [int(loot_res["slot_notoriety_bp"]), int(loot_res["slot_bounty_cp"]), nf.get_toasts(1).size()])
	_digest_parts.append(["g3_outcomes", dir.state_hash()])


# ===================================================================== Gate G4: Strict Negative Controls

func _gate_g4_strict_negative_controls() -> void:
	print("\n[Gate G4] Strict Negative Controls (Double-Resolve, Expired, Broke Bribe, Invalid Approach & Cross-Slot)")
	var ch := _make_live_chronicle()
	var dir := RoadEncounterDirector.new(WORLD_SEED + 20, 4320, 310, true)
	dir.sync_from_chronicle(ch)
	dir.join_slot(0, 83001, "Pauper Owen", 20)   # Only 20 cp (cannot afford 85 cp toll or 165 cp curio!)
	dir.join_slot(1, 83002, "Rival Edric", 600)

	var ck0 := String((dir.list_corridors()[0] as Dictionary)["corridor_key"])

	# G4.1: Double-resolve & expired encounter strictly rejected (`encounter_closed`)!
	var r_sh := dir.roll_encounter(0, ck0, "temperate_meadow", {"force_archetype": "pilgrim_wayshrine"})
	var eid_sh := int(r_sh["encounter_id"])
	var first_ok := dir.resolve_encounter(0, eid_sh, "BLESS_SHRINE", {"offer_cp": 0})
	var hash_after_first := dir.state_hash()
	var second_fail := dir.resolve_encounter(0, eid_sh, "BLESS_SHRINE", {"offer_cp": 0})
	var hash_after_dup := dir.state_hash()

	var r_exp := dir.roll_encounter(0, ck0, "temperate_meadow", {"force_archetype": "wandering_pedlar"})
	var eid_exp := int(r_exp["encounter_id"])
	dir.expire_encounter(eid_exp)
	var exp_fail := dir.resolve_encounter(0, eid_exp, "STEALTH_BYPASS")

	_check(bool(first_ok["ok"]) and (not bool(second_fail["ok"])) and String(second_fail["error"]) == "encounter_closed" \
			and hash_after_dup == hash_after_first and (not bool(exp_fail["ok"])) and String(exp_fail["error"]) == "encounter_closed",
		"G4.1: Double-resolution & expired encounter both strictly rejected with `encounter_closed`",
		"dup_err=%s exp_err=%s" % [String(second_fail["error"]), String(exp_fail["error"])])

	# G4.2: Broke bribe & broke curio trade strictly rejected (`insufficient_funds`) and encounter remains OPEN!
	var r_br := dir.roll_encounter(0, ck0, "badlands", {"force_archetype": "brigand_toll_barricade"})
	var eid_br := int(r_br["encounter_id"])
	var broke_bribe := dir.resolve_encounter(0, eid_br, "BRIBE_TOLL")
	var r_pd := dir.roll_encounter(0, ck0, "temperate_meadow", {"force_archetype": "wandering_pedlar"})
	var broke_trade := dir.resolve_encounter(0, int(r_pd["encounter_id"]), "TRADE_CURIO", {"curio_sku": "curio_astrolabe_dial"})
	_check((not bool(broke_bribe["ok"])) and String(broke_bribe["error"]) == "insufficient_funds" \
			and String(dir.get_encounter(eid_br)["status"]) == "open" \
			and (not bool(broke_trade["ok"])) and String(broke_trade["error"]) == "insufficient_funds",
		"G4.2: Insufficient gold for BRIBE_TOLL & TRADE_CURIO rejected (`insufficient_funds`) while keeping encounter open",
		"bribe_req=%dcp avail=%dcp" % [int(broke_bribe["required_cp"]), int(broke_bribe["available_cp"])])

	# G4.3: Invalid approach for archetype (`invalid_approach`) & cross-slot hijack (`encounter_slot_mismatch`)!
	var bad_app1 := dir.resolve_encounter(0, eid_br, "BLESS_SHRINE")
	var r_wag := dir.roll_encounter(0, ck0, "chalk_downs", {"force_archetype": "overturned_tax_wagon"})
	var bad_app2 := dir.resolve_encounter(0, int(r_wag["encounter_id"]), "TRADE_CURIO")
	var hijack := dir.resolve_encounter(1, int(r_wag["encounter_id"]), "LOOT_WRECKAGE")
	_check((not bool(bad_app1["ok"])) and String(bad_app1["error"]) == "invalid_approach" \
			and (not bool(bad_app2["ok"])) and String(bad_app2["error"]) == "invalid_approach" \
			and (not bool(hijack["ok"])) and String(hijack["error"]) == "encounter_slot_mismatch",
		"G4.3: Invalid archetype approaches (`invalid_approach`) & cross-slot hijack (`encounter_slot_mismatch`) strictly blocked",
		"bad1=%s bad2=%s hijack=%s" % [String(bad_app1["error"]), String(bad_app2["error"]), String(hijack["error"])])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_strict_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Heroic Road-Warden vs Slot 1 Opportunistic Highwayman)")
	var ch := _make_live_chronicle()
	var dir := RoadEncounterDirector.new(WORLD_SEED + 30, 5760, 310, true)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 30, 310, 5760)
	var carto := CartographySim.new(WORLD_SEED + 30, 5760, 310)
	carto.attach_notice_feed(nf)
	carto.sync_from_chronicle(ch)
	dir.attach_subsystems(null, null, null, null, null, ledger, carto, nf)
	dir.sync_from_chronicle(ch)

	dir.join_slot(0, 84001, "Sir Aldric (Warden)", 900, {"combat": 84, "stealth": 70, "parley": 82})
	dir.join_slot(1, 84002, "Vex (Highwayman)", 900, {"combat": 76, "stealth": 86, "parley": 65})
	ledger.join_player(0, 84001, "Sir Aldric", "Harrow Ford", "imperial", 900)
	ledger.join_player(1, 84002, "Vex", "Harrow Ford", "clanfolk", 900)
	carto.join_slot(0, 84001, "Sir Aldric", 900, "imperial")
	carto.join_slot(1, 84002, "Vex", 900, "clanfolk")

	var cors := dir.list_corridors()
	var road_a := String((cors[0] as Dictionary)["corridor_key"])
	var road_b := String((cors[mini(1, cors.size() - 1)] as Dictionary)["corridor_key"])

	# Slot 0 heroic road-warden sequence on Road A
	var s0_w := dir.roll_encounter(0, road_a, "temperate_meadow", {"force_archetype": "overturned_tax_wagon"})
	dir.resolve_encounter(0, int(s0_w["encounter_id"]), "RESCUE_ESCORTS")
	var s0_sh := dir.roll_encounter(0, road_a, "blossom_vale", {"force_archetype": "pilgrim_wayshrine"})
	dir.resolve_encounter(0, int(s0_sh["encounter_id"]), "BLESS_SHRINE", {"offer_cp": 15})
	dir.submit_command(0, &"enc_patrol_sweep", {"corridor_key": road_a})

	var s0_hash_before := dir.slot_hash(0)
	var s0_ledger_before := ledger.list_items(0).size()
	var s0_pins_before := carto.list_pins(0).size()
	var s0_notices_before := nf.get_toasts(0).size()

	# Slot 1 opportunistic pedlar trade & highway plunder on Road B
	var s1_p := dir.roll_encounter(1, road_b, "steppe", {"force_archetype": "wandering_pedlar"})
	dir.submit_command(1, &"enc_trade_pedlar", {"encounter_id": int(s1_p["encounter_id"]), "curio_sku": "curio_cipher_lantern"})
	var s1_w := dir.roll_encounter(1, road_b, "badlands", {"force_archetype": "overturned_tax_wagon"})
	dir.resolve_encounter(1, int(s1_w["encounter_id"]), "LOOT_WRECKAGE")
	var s1_b := dir.roll_encounter(1, road_b, "redrock_canyon", {"force_archetype": "brigand_toll_barricade"})
	dir.resolve_encounter(1, int(s1_b["encounter_id"]), "STEALTH_BYPASS", {"stealth_bonus": 12})

	var st0 := dir.get_slot_state(0)
	var st1 := dir.get_slot_state(1)
	var s0_hash_after := dir.slot_hash(0)

	_check(int(st0["notoriety_bp"]) == 0 and int(st0["bounty_cp"]) == 0 and int(st0["escorts_rescued"]) == 1 \
			and int(st1["notoriety_bp"]) >= 2800 and int(st1["bounty_cp"]) >= 450 and int(st1["curios_bought"]) == 1 \
			and ledger.list_items(0).size() == 1 and ledger.list_items(1).size() == 2 \
			and carto.list_pins(0, "shelter").size() == 1 and carto.list_pins(1, "shelter").size() == 0 \
			and carto.list_pins(1, "danger").size() == 1 and carto.list_pins(0, "danger").size() == 0,
		"G5.1: Slot 0 Road-Warden & Slot 1 Highwayman maintain completely isolated standing, ledgers, notices & Cartography pins",
		"S0(not=%d bty=%d items=%d pins=%d) vs S1(not=%d bty=%d items=%d pins=%d)" % [
			int(st0["notoriety_bp"]), int(st0["bounty_cp"]), ledger.list_items(0).size(), carto.list_pins(0).size(),
			int(st1["notoriety_bp"]), int(st1["bounty_cp"]), ledger.list_items(1).size(), carto.list_pins(1).size()])

	_check(s0_hash_before == s0_hash_after and ledger.list_items(0).size() == s0_ledger_before \
			and carto.list_pins(0).size() == s0_pins_before and nf.get_toasts(0).size() == s0_notices_before,
		"G5.2: Slot 0 hash, ItemLedger, Cartography pins & NoticeFeed 100% unchanged after Slot 1 encounters/raids",
		"s0_hash_preserved=true")
	_digest_parts.append(["g5_2p", s0_hash_after, dir.slot_hash(1)])


# ===================================================================== Gate G6: Format-3 .rlmsav $i64 Round-Trip & Static Hygiene

func _gate_g6_format3_save_i64_tamper_and_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 Format-3 .rlmsav Round-Trip, Tamper Rejection & Static Hygiene Scan")
	var ch := _make_live_chronicle()
	var dir := RoadEncounterDirector.new(WORLD_SEED + 40, 7200, 310, true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 40, 310, 7200)
	dir.attach_subsystems(null, null, null, null, null, ledger, null, null)
	dir.sync_from_chronicle(ch)
	dir.join_slot(0, 85001, "Warden Rowena", 1000)
	dir.join_slot(1, 85002, "Cutthroat Bram", 1000)
	ledger.join_player(0, 85001, "Warden Rowena", "Harrow Ford", "imperial", 1000)
	ledger.join_player(1, 85002, "Cutthroat Bram", "Harrow Ford", "clanfolk", 1000)

	var ck0 := String((dir.list_corridors()[0] as Dictionary)["corridor_key"])
	var r0 := dir.roll_encounter(0, ck0, "temperate_meadow", {"force_archetype": "wandering_pedlar"})
	var t0 := dir.submit_command(0, &"enc_trade_pedlar", {"encounter_id": int(r0["encounter_id"]), "curio_sku": "curio_amber_waystone"})
	var r1 := dir.roll_encounter(1, ck0, "badlands", {"force_archetype": "overturned_tax_wagon"})
	dir.resolve_encounter(1, int(r1["encounter_id"]), "LOOT_WRECKAGE")

	var orig_hash := dir.state_hash()
	var orig_enc_id := int(r0["encounter_id"])
	var orig_item_id := int(t0["minted_item_id"])

	# Pack into Format-3 .rlmsav binary envelope (TRVL + LDGR + PLYR)
	var packed := dir.pack_format3_envelope([0, 1], ledger)
	var raw_bytes: PackedByteArray = packed["bytes"]
	var restore_ledger := ItemLedger.new(null, 1, 1, 1)
	var unpacked := RoadEncounterDirector.unpack_format3_envelope(raw_bytes, restore_ledger)
	if not bool(unpacked.get("ok", false)):
		print("    [DIAG G6.1] unpack error: ", unpacked.get("error", ""), " packed_ok=", packed.get("ok", false), " packed_err=", packed.get("error", ""))
	var restored: RoadEncounterDirector = unpacked.get("director", null)
	if restored != null and restored.state_hash() != orig_hash:
		var d_a := dir.export_state_dict(false)
		var d_b := restored.export_state_dict(false)
		for k in d_a.keys():
			if RealmRng.hash_variant(d_a[k]) != RealmRng.hash_variant(d_b.get(k, null)):
				print("    [DIAG G6.1] field mismatch: ", k)
	var i64_exact := restored != null and restored.encounters.has(orig_enc_id) \
			and orig_enc_id > RealmRng.MAX_JSON_SAFE_INT and orig_item_id > RealmRng.MAX_JSON_SAFE_INT \
			and restore_ledger.get_item(0, orig_item_id) != null
	_check(bool(packed["ok"]) and bool(unpacked["ok"]) and restored != null \
			and restored.state_hash() == orig_hash and i64_exact,
		"G6.1: Lossless $i64 Format-3 .rlmsav round-trip restores bit-identical state_hash & exact 64-bit IDs",
		"bytes=%d hash_match=%s enc_i64=%d" % [raw_bytes.size(), str(restored != null and restored.state_hash() == orig_hash), orig_enc_id])
	_digest_parts.append(["g6_f3", orig_hash, orig_enc_id, orig_item_id])

	# G6.2: Corrupt magic header, flipped CRC payload byte & tampered state dict checksum MUST fail!
	var bad_magic := raw_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bad_magic := RoadEncounterDirector.unpack_format3_envelope(bad_magic)

	var bad_crc := raw_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0x55
	var r_bad_crc := RoadEncounterDirector.unpack_format3_envelope(bad_crc)

	var tampered := dir.export_state_dict(true)
	tampered["world_seed"] = int(tampered["world_seed"]) + 1
	var r_tamper := RoadEncounterDirector.new(1, 1440, 310, false).import_state_dict(tampered, true)

	_check((not bool(r_bad_magic["ok"])) and (not bool(r_bad_crc["ok"])) \
			and (not bool(r_tamper["ok"])) and String(r_tamper["error"]) == "checksum_mismatch",
		"G6.2: Corrupt Format-3 magic, flipped CRC byte & tampered state checksum strictly rejected",
		"magic=%s crc=%s tamper=%s" % [String(r_bad_magic["error"]), String(r_bad_crc["error"]), String(r_tamper["error"])])

	# G6.3: Static Hygiene Scan across game/travel/encounters/**
	var files := _list_gd_files("res://travel/encounters")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(" + "KEY" + "_[A-Z0-9_]+|" + "MOUSE" + "_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\s*\\(|Engine\\.get_singleton\\(&?\"Player")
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


## How many biomes the catalogue lists (data/biomes/_index.json): every system must know each of them, however many there are.
static func _biome_n() -> int:
	var idx: Variant = DataRoot.load_json("biomes/_index.json")
	return maxi(37, ((idx as Dictionary).get("biomes", []) as Array).size() if idx is Dictionary else 0)
