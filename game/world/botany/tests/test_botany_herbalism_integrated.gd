extends SceneTree
## Integrated Headless Gate Suite for 37-Biome Herbalism, Botanical Flora, Alchemical Reagent
## Foraging & Illustrated Herbal (`game/world/botany/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/botany/tests/test_botany_herbalism_integrated.gd

const VOX := 1.0 / 16.0
const LOT_MARGIN := 8
const WORLD_SEED := 6363636363636363  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX 37-BIOME BOTANY & HERBALISM INTEGRATED GATE SUITE ===")

	HerbalismSim.ensure_commands_registered()

	_gate_b1_commands_and_6x4_voxel_flora()
	_gate_b2_all_37_canonical_biomes_and_habitat_invariants()
	_gate_b3_seasonal_bloom_rain_flush_and_winter_dormancy()
	_gate_b4_e2e_forage_dry_poultice_disease_alchemy_and_2p_isolation()
	_gate_b5_format3_save_roundtrip_i64_and_tamper()
	_gate_b6_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== BOTANY HERBALISM GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate B1: CommandOps + 6x4=24 Voxel Flora Clusters

func _gate_b1_commands_and_6x4_voxel_flora() -> void:
	print("\n[Gate B1] Slot-Scoped CommandOps & 6 Botanical Voxel Clusters x 4 Cardinal Facings (24 Builds)")
	var cmds_ok := true
	for row: Array in HerbalismSim.BOTANY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	_check(cmds_ok and HerbalismSim.BOTANY_COMMANDS.size() == 4,
		"B1.1: All 4 slot-scoped Botany CommandOps registered cleanly",
		"ops=%d" % HerbalismSim.BOTANY_COMMANDS.size())

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0

	for i in FloraVoxelBuilder.ALL_SPECIMENS.size():
		var sid: StringName = FloraVoxelBuilder.ALL_SPECIMENS[i]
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
			var plan := FloraVoxelBuilder.plan_for({"specimen_id": sid, "seed": 5100 + i * 67, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], FloraVoxelBuilder.GROUND_PAD_DEPTH)
			var res := FloraVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			_digest_parts.append(["b1_%s_%d_%d" % [sid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := FloraVoxelBuilder.plan_for({"specimen_id": sid, "seed": 5100 + i * 67})
		var pad_a := _make_padded_volume(p_a["lot_size"], FloraVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := FloraVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], FloraVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := FloraVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "B1 4-way %-27s" % sid, "flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
			flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 24 and max_pal < 255, "B1 Total 6x4=24 botanical voxel builds verified",
		"builds=%d max_pal=%d/255" % [total_builds, max_pal])

	# Negative Controls: injected floater & lot overflow MUST be caught!
	var nc_p := FloraVoxelBuilder.plan_for({"specimen_id": &"sunbloom_meadow_patch", "seed": 5199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], FloraVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := FloraVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var stone_id: int = (nc_res["palette"] as VoxelPalette).groups[&"stone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]
	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 14, nc_o.y + 48, nc_o.z + 14, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "B1 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 6, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "B1 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))


# ===================================================================== Gate B2: 37/37 Canonical Biomes & Habitat Invariants

func _gate_b2_all_37_canonical_biomes_and_habitat_invariants() -> void:
	print("\n[Gate B2] All 37 Canonical Biomes Botanical Tables & Subterranean/Desert/Alpine Invariants")
	var sim := HerbalismSim.new(WORLD_SEED, 720, true)
	var bids := sim.biome_ids()
	var valid_cnt := 0
	var table_digest := []

	for bid: String in bids:
		var tbl := sim.get_biome_flora_table(bid)
		var sp_arr: Array = tbl.get("species", [])
		var w_sum := 0
		for row: Dictionary in sp_arr:
			w_sum += int(row["affinity_bps"])
		if sp_arr.size() >= 2 and w_sum == HerbalismSim.BPS_SCALE:
			valid_cnt += 1
		table_digest.append([bid, tbl["species_ids"]])

	_check(bids.size() == _biome_n() and valid_cnt == _biome_n(),
		"B2.1: All 37/37 canonical biomes mapped cleanly with integer weights summing to 10000 bps",
		"biomes=%d valid=%d/37" % [bids.size(), valid_cnt])

	# Strict Subterranean Guard: underdeep -> strictly luminous_mycelia & pale_lichen, ZERO sunlit wildflowers!
	var ud := sim.get_biome_flora_table("underdeep")
	var ud_ids: Array = ud["species_ids"]
	var ud_bad_sun := sim.spawn_patch("sunbloom", "underdeep")
	var ud_bad_fev := sim.spawn_patch("feverfew", "underdeep")
	var ud_good_myc := sim.spawn_patch("luminous_mycelia", "underdeep")
	var ud_ok := bool(ud["is_subterranean"]) \
		and (not bool(ud["has_sunlit_flower"])) \
		and ("luminous_mycelia" in ud_ids) and ("pale_lichen" in ud_ids) \
		and ud_ids.size() == 2 \
		and (not bool(ud_bad_sun["ok"])) and String(ud_bad_sun["error"]) == "habitat_mismatch_subterranean" \
		and (not bool(ud_bad_fev["ok"])) \
		and bool(ud_good_myc["ok"])
	_check(ud_ok, "B2.2: underdeep yields strictly luminous_mycelia & pale_lichen (ZERO sunlit wildflowers)",
		"underdeep=%s reject=%s" % [str(ud_ids), String(ud_bad_sun.get("error", ""))])

	# Strict Desert & Temperate Meadow & Alpine/Wetland invariants
	var dd_ids: Array = sim.get_biome_flora_table("desert_dunes")["species_ids"]
	var tm_ids: Array = sim.get_biome_flora_table("temperate_meadow")["species_ids"]
	var alp_ids: Array = sim.get_biome_flora_table("alpine")["species_ids"]
	var glc_ids: Array = sim.get_biome_flora_table("glacier")["species_ids"]
	var fen_ids: Array = sim.get_biome_flora_table("fen")["species_ids"]
	var mf_ids: Array = sim.get_biome_flora_table("mixed_forest")["species_ids"]

	var bad_desert_frost := sim.spawn_patch("frostleaf", "desert_dunes")
	var bad_alpine_aloe := sim.spawn_patch("amber_aloe", "alpine")
	var habitats_ok := ("amber_aloe" in dd_ids and "myrrh_resin" in dd_ids and not ("frostleaf" in dd_ids) and not ("sunbloom" in dd_ids)) \
		and ("sunbloom" in tm_ids and "feverfew" in tm_ids) \
		and ("frostleaf" in alp_ids and "pale_lichen" in alp_ids and not ("amber_aloe" in alp_ids)) \
		and ("frostleaf" in glc_ids and "pale_lichen" in glc_ids) \
		and ("marsh_nightshade" in fen_ids and "bog_willow_bark" in fen_ids) \
		and ("crimson_bloodcap" in mf_ids) \
		and (not bool(bad_desert_frost["ok"])) and String(bad_desert_frost["error"]) == "habitat_mismatch_arid" \
		and (not bool(bad_alpine_aloe["ok"])) and String(bad_alpine_aloe["error"]) == "habitat_mismatch_alpine"
	_check(habitats_ok, "B2.3: desert_dunes, temperate_meadow, alpine, glacier, fen & mixed_forest obey strict botanical niches",
		"desert=%s meadow=%s alpine=%s" % [str(dd_ids), str(tm_ids), str(alp_ids)])

	_digest_parts.append(["b2_37biomes", RealmRng.hash_variant(table_digest)])


# ===================================================================== Gate B3: Seasonal Bloom, Rain Fungal Flush & Winter Dormancy

func _gate_b3_seasonal_bloom_rain_flush_and_winter_dormancy() -> void:
	print("\n[Gate B3] WeatherClimateSim Seasonal Bloom, Rainstorm +50% Fungal Flush & Winter Dormancy Lock")
	var sim := HerbalismSim.new(WORLD_SEED + 1, 720, true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 1, 100, 720)
	ledger.join_player(0, 61001, "Botanist_0", "Harrow Ford", "hearthfolk", 100)
	sim.join_slot(0, 61001, "Botanist_0")

	var p_sun := int(sim.spawn_patch("sunbloom", "temperate_meadow", 10, 10)["patch_id"])
	var p_cap := int(sim.spawn_patch("crimson_bloodcap", "mixed_forest", 20, 20)["patch_id"])
	var p_myc := int(sim.spawn_patch("luminous_mycelia", "fungal_forest", 30, 30)["patch_id"])
	var p_frs := int(sim.spawn_patch("frostleaf", "alpine", 40, 40)["patch_id"])

	var wsim := WeatherClimateSim.new(WORLD_SEED + 1, "temperate_meadow", 720, true)

	# 1. Spring Clear vs Autumn Clear -> Spring/Summer peak blossom yields > Autumn!
	wsim.set_weather_override("clear", "Spring", 12, 60, 220, 160, 0, 800, 0)
	sim.sync_weather_from_sim(wsim)
	var sun_spring := sim.get_patch(p_sun)
	var cap_dry := sim.get_patch(p_cap)
	var myc_dry := sim.get_patch(p_myc)

	wsim.set_weather_override("clear", "Autumn", 12, 70, 240, 105, 0, 700, 0)
	sim.sync_weather_from_sim(wsim)
	var sun_autumn := sim.get_patch(p_sun)

	var bloom_ok := int(sun_spring["effective_potency_bps"]) > int(sun_autumn["effective_potency_bps"]) \
		and int(sun_spring["effective_yield"]) > int(sun_autumn["effective_yield"])
	_check(bloom_ok, "B3.1: Spring/Summer peak blossom potency & yield exceed Autumn for sunlit wildflowers",
		"spring=(pot=%d,y=%d) autumn=(pot=%d,y=%d)" % [
			int(sun_spring["effective_potency_bps"]), int(sun_spring["effective_yield"]),
			int(sun_autumn["effective_potency_bps"]), int(sun_autumn["effective_yield"])])

	# 2. Rainstorm fungal flush -> crimson_bloodcap & luminous_mycelia gain exact +50% potency & +1 yield!
	wsim.set_weather_override("rain", "Spring", 14, 140, 250, 115, 6800, 220, 0)
	sim.sync_weather_from_sim(wsim)
	var cap_rain := sim.get_patch(p_cap)
	var myc_rain := sim.get_patch(p_myc)
	var cap_forage := sim.submit_command(0, &"botany_forage_specimen", {"patch_id": p_cap}, ledger)

	var flush_ok := bool(cap_rain["rain_flushed"]) and bool(myc_rain["rain_flushed"]) \
		and int(cap_rain["effective_potency_bps"]) == (int(cap_dry["effective_potency_bps"]) * 150) / 100 \
		and int(myc_rain["effective_potency_bps"]) == (int(myc_dry["effective_potency_bps"]) * 150) / 100 \
		and int(cap_rain["effective_yield"]) == int(cap_dry["effective_yield"]) + 1 \
		and bool(cap_forage["ok"]) and bool(cap_forage["rain_flushed"])
	_check(flush_ok, "B3.2: Rainstorm flushes fungal growth (+50% potency & +1 yield for bloodcap & mycelia)",
		"bloodcap=%d->%d mycelia=%d->%d" % [
			int(cap_dry["effective_potency_bps"]), int(cap_rain["effective_potency_bps"]),
			int(myc_dry["effective_potency_bps"]), int(myc_rain["effective_potency_bps"])])

	# 3. Winter dormancy lock -> surface meadow flowers rejected with `dormant_in_winter`, evergreens & cave fungi remain harvestable!
	wsim.set_weather_override("snow", "Winter", 11, 110, 310, -40, 5400, 160, 0)
	sim.sync_weather_from_sim(wsim)
	var ledger_hash_pre_winter := ledger.slot_hash(0)
	var winter_sun_rej := sim.submit_command(0, &"botany_forage_specimen", {"patch_id": p_sun}, ledger)
	var ledger_unchanged := ledger.slot_hash(0) == ledger_hash_pre_winter

	var winter_frost_ok := sim.submit_command(0, &"botany_forage_specimen", {"patch_id": p_frs}, ledger)
	var winter_myc_ok := sim.submit_command(0, &"botany_forage_specimen", {"patch_id": p_myc}, ledger)

	var winter_ok := (not bool(winter_sun_rej["ok"])) and String(winter_sun_rej["error"]) == "dormant_in_winter" \
		and ledger_unchanged \
		and bool(winter_frost_ok["ok"]) and int(winter_frost_ok["qty"]) >= 2 \
		and bool(winter_myc_ok["ok"]) and int(winter_myc_ok["qty"]) >= 2
	_check(winter_ok, "B3.3: Winter locks meadow sunbloom (`dormant_in_winter`, 0 ledger drift) while frostleaf & cave mycelia harvest cleanly",
		"sun_err=%s frost_qty=%d mycelia_qty=%d" % [
			String(winter_sun_rej.get("error", "")), int(winter_frost_ok.get("qty", 0)), int(winter_myc_ok.get("qty", 0))])

	_digest_parts.append(["b3_climate", int(cap_rain["effective_potency_bps"]), int(myc_rain["effective_potency_bps"]),
		String(winter_sun_rej["error"]), int(winter_frost_ok["qty"]), int(winter_myc_ok["qty"])])


# ===================================================================== Gate B4: End-to-End Disease Cure, Alchemy Bridge & 2-Player Isolation

func _gate_b4_e2e_forage_dry_poultice_disease_alchemy_and_2p_isolation() -> void:
	print("\n[Gate B4] E2E Forage -> Dry -> Poultice -> Live FullNeedsDiseaseSim Cure + M9AlchemyForge + 2P Isolation & Root-Sparing")
	var sim := HerbalismSim.new(WORLD_SEED + 2, 720, true)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)

	var craft_data := CraftingData.new()
	var ledger := ItemLedger.new(craft_data, WORLD_SEED + 2, 100, 720)
	var forge := M9AlchemyForge.new(craft_data, ledger, WORLD_SEED + 2)
	var disease := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, WORLD_SEED + 2, null, nf)

	ledger.join_player(0, 73001, "Apothecary_0", "Harrow Ford", "hearthfolk", 150)
	ledger.join_player(1, 73002, "Forager_1", "Harrow Ford", "hearthfolk", 150)
	sim.join_slot(0, 73001, "Apothecary_0")
	sim.join_slot(1, 73002, "Forager_1")
	forge.register_slot(0, {"person_id": 73001, "name": "Apothecary_0", "alchemy_skill": 65.0})
	forge.register_slot(1, {"person_id": 73002, "name": "Forager_1", "alchemy_skill": 60.0})
	disease.register_slot(0)
	disease.register_slot(1)

	# Infect Slot 0 with all 4 canonical diseases (100% deterministic exposure prob=1.0)!
	disease.expose_slot(0, "chill_fever", 1.0, 10, 1)
	disease.expose_slot(0, "wound_rot", 1.0, 11, 1)
	disease.expose_slot(0, "swamp_ague", 1.0, 12, 1)
	disease.expose_slot(0, "camp_pox", 1.0, 13, 1)
	var pre_diseases: Dictionary = disease.state_of(0)["diseases"]
	_check(pre_diseases.size() == 4, "B4.1: All 4 canonical FullNeedsDiseaseSim infections active on Slot 0 prior to herbal cure",
		"active=%s" % str(pre_diseases.keys()))

	# Spawn authentic patches across biomes in Spring rain
	sim.set_climate_state("Spring", "rain", 6500, 140)
	var p_sun := int(sim.spawn_patch("sunbloom", "temperate_meadow")["patch_id"])
	var p_fev := int(sim.spawn_patch("feverfew", "temperate_meadow")["patch_id"])
	var p_aloe := int(sim.spawn_patch("amber_aloe", "desert_dunes")["patch_id"])
	var p_myr := int(sim.spawn_patch("myrrh_resin", "desert_dunes")["patch_id"])
	var p_frs := int(sim.spawn_patch("frostleaf", "alpine")["patch_id"])
	var p_wil := int(sim.spawn_patch("bog_willow_bark", "fen")["patch_id"])
	var p_myc := int(sim.spawn_patch("luminous_mycelia", "underdeep")["patch_id"])
	var p_cap := int(sim.spawn_patch("crimson_bloodcap", "mixed_forest")["patch_id"])

	# Slot 0 forages herbs sustainably & dries feverfew for +15% potency concentration!
	for pid: int in [p_sun, p_fev, p_aloe, p_myr, p_frs, p_wil, p_myc, p_cap]:
		var fres := sim.submit_command(0, &"botany_forage_specimen", {"patch_id": pid, "method": "root_sparing"}, ledger)
		if not bool(fres["ok"]):
			_check(false, "B4 forage unexpected fail", str(fres))

	var dry0 := sim.submit_command(0, &"botany_dry_herb", {"species_id": "feverfew", "qty": 1}, ledger)
	var l0_comms: Dictionary = ledger.slot_state(0)["commodities"]
	var dry_ok := bool(dry0["ok"]) and int(dry0["dried_potency_bps"]) > int(sim.get_patch(p_fev)["effective_potency_bps"]) \
		and (l0_comms.has("herb.bitter|dry|prime") or l0_comms.has("herb.bitter|dry|common"))
	_check(dry_ok, "B4.2: botany_dry_herb preserves herb in ItemLedger and boosts potency +15%",
		"dried_pot=%d fresh_pot=%d" % [int(dry0.get("dried_potency_bps", 0)), int(sim.get_patch(p_fev)["effective_potency_bps"])])

	# Slot 0 brews all 4 signature poultices -> cures ALL 4 live FullNeedsDiseaseSim diseases AND mints 4 M9AlchemyForge potions!
	var b_fev := sim.submit_command(0, &"botany_brew_poultice", {"poultice_id": "feverfew_salve"}, ledger, disease, forge)
	var b_aloe := sim.submit_command(0, &"botany_brew_poultice", {"poultice_id": "aloe_burn_balm"}, ledger, disease, forge)
	var b_frs := sim.submit_command(0, &"botany_brew_poultice", {"poultice_id": "frostleaf_tonic"}, ledger, disease, forge)
	var b_myc := sim.submit_command(0, &"botany_brew_poultice", {"poultice_id": "mycelia_antidote"}, ledger, disease, forge)

	var post_diseases: Dictionary = disease.state_of(0)["diseases"]
	var post_immunities: Dictionary = disease.state_of(0)["immunities"]
	var forge_s0 := forge.get_slot_state(0)
	var all_cured := bool(b_fev["ok"]) and bool(b_aloe["ok"]) and bool(b_frs["ok"]) and bool(b_myc["ok"]) \
		and bool(b_fev["disease_cure_applied"]) and bool(b_aloe["disease_cure_applied"]) \
		and bool(b_frs["disease_cure_applied"]) and bool(b_myc["disease_cure_applied"]) \
		and post_diseases.is_empty() and post_immunities.size() == 4 \
		and int(forge_s0["brews_completed"]) == 4 \
		and int(b_fev["alchemy_item_id"]) > RealmRng.MAX_JSON_SAFE_INT
	_check(all_cured, "B4.3: All 4 poultices cure all 4 live FullNeedsDiseaseSim infections & mint 4 M9AlchemyForge $i64 potions",
		"remaining_diseases=%d immunities=%d forge_brews=%d" % [
			post_diseases.size(), post_immunities.size(), int(forge_s0["brews_completed"])])

	# Also test direct canonical reagent supply to M9AlchemyForge (using leftover fresh sunbloom!)
	var sup0 := sim.supply_alchemy_reagent(0, "sunbloom", forge, ledger, "extract")
	_check(bool(sup0["ok"]) and int(forge.get_slot_state(0)["brews_completed"]) == 5,
		"B4.4: supply_alchemy_reagent feeds foraged flora directly into M9AlchemyForge",
		"ing=%s item_hex=%s" % [String(sup0.get("alchemy_ingredient_id", "")), RealmRng.to_hex64(int(sup0.get("item_id", 0)))])

	# 2-Player Illustrated Herbal & Root-Sparing vs Uproot Isolation!
	var rec0 := sim.submit_command(0, &"botany_record_herbal", {"species_id": "sunbloom", "biome_id": "temperate_meadow"})
	var cat0 := sim.get_herbal_catalog(0)
	var cat1_before := sim.get_herbal_catalog(1)

	# Spawn two identical temperate_meadow feverfew patches to compare root_sparing (Slot 0) vs uproot (Slot 1)!
	var p_spare := int(sim.spawn_patch("feverfew", "temperate_meadow", 100, 10)["patch_id"])
	var p_uproot := int(sim.spawn_patch("feverfew", "temperate_meadow", 120, 10)["patch_id"])
	var f_spare := sim.submit_command(0, &"botany_forage_specimen", {"patch_id": p_spare, "method": "root_sparing"}, ledger)
	var f_uproot := sim.submit_command(1, &"botany_forage_specimen", {"patch_id": p_uproot, "method": "uproot"}, ledger)
	var rec1 := sim.submit_command(1, &"botany_record_herbal", {"species_id": "feverfew", "biome_id": "temperate_meadow"})

	# Verify uproot gave exact 2x yield and exact 4x regrowth delay!
	var uproot_ratios_ok := bool(f_spare["ok"]) and bool(f_uproot["ok"]) \
		and int(f_uproot["qty"]) == int(f_spare["qty"]) * 2 \
		and int(f_uproot["regrowth_ticks"]) == int(f_spare["regrowth_ticks"]) * 4

	# Advance 1 day (1440 ticks): root_sparing patch MUST regrow & be harvestable; uprooted patch MUST STILL be regrowing!
	sim.step_days(1)
	var spare_day1 := sim.get_patch(p_spare)
	var uproot_day1 := sim.get_patch(p_uproot)
	var uproot_rej_day1 := sim.submit_command(1, &"botany_forage_specimen", {"patch_id": p_uproot}, ledger)
	# Advance 3 more days (total 4 days = 5760 ticks): uprooted patch now finishes regrowth!
	sim.step_days(3)
	var uproot_day4 := sim.get_patch(p_uproot)

	var cat1_after := sim.get_herbal_catalog(1)
	var iso_ok := bool(rec0["ok"]) and bool(rec1["ok"]) \
		and cat0.has("sunbloom") and bool((cat0["sunbloom"] as Dictionary)["illustrated"]) \
		and cat1_before.is_empty() \
		and cat1_after.size() == 1 and cat1_after.has("feverfew") and (not cat1_after.has("sunbloom")) \
		and int(forge.get_slot_state(1)["brews_completed"]) == 0 \
		and uproot_ratios_ok \
		and bool(spare_day1["harvestable"]) and (not bool(uproot_day1["harvestable"])) \
		and (not bool(uproot_rej_day1["ok"])) and String(uproot_rej_day1["error"]) == "patch_regrowing" \
		and bool(uproot_day4["harvestable"])
	_check(iso_ok, "B4.5: 2P Illustrated Herbal isolation (slot 0 vs slot 1) + uproot 2x yield / 4x regrowth delay verified",
		"s0_cat=%d s1_cat=%d spare_y=%d uproot_y=%d day1_err=%s" % [
			cat0.size(), cat1_after.size(), int(f_spare["qty"]), int(f_uproot["qty"]), String(uproot_rej_day1.get("error", ""))])

	# Negative control: Slot 1 lacks herbs for aloe_burn_balm -> cleanly rejected without mutating state!
	var bad_brew := sim.submit_command(1, &"botany_brew_poultice", {"poultice_id": "aloe_burn_balm"}, ledger, disease, forge)
	_check((not bool(bad_brew["ok"])) and String(bad_brew["error"]) == "missing_required_herb",
		"B4.6: NegControl: brewing poultice without required herbs cleanly rejected",
		"err=%s missing=%s" % [String(bad_brew.get("error", "")), String(bad_brew.get("missing_species", ""))])

	_digest_parts.append(["b4_e2e", int(forge_s0["brews_completed"]), cat0.size(), cat1_after.size(),
		int(f_spare["qty"]), int(f_uproot["qty"]), ledger.slot_hash(0), ledger.slot_hash(1), disease.state_digest()])


# ===================================================================== Gate B5: Format-3 .rlmsav $i64 Round-Trip & Tamper Rejection

func _gate_b5_format3_save_roundtrip_i64_and_tamper() -> void:
	print("\n[Gate B5] Lossless $i64 Serialization (export_state_dict/import_state_dict) & Format-3 .rlmsav")
	var sim := HerbalismSim.new(WORLD_SEED + 3, 2160, true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 3, 100, 2160)
	ledger.join_player(0, 83001, "Herbalist_0", "Redmere", "hearthfolk", 200)
	ledger.join_player(1, 83002, "Forager_1", "Redmere", "hearthfolk", 200)
	sim.join_slot(0, 83001, "Herbalist_0")
	sim.join_slot(1, 83002, "Forager_1")

	var p_sun := int(sim.spawn_patch("sunbloom", "temperate_meadow", 10, 20)["patch_id"])
	var p_myc := int(sim.spawn_patch("luminous_mycelia", "underdeep", -40, 80)["patch_id"])
	sim.submit_command(0, &"botany_forage_specimen", {"patch_id": p_sun, "method": "root_sparing"}, ledger)
	sim.submit_command(0, &"botany_dry_herb", {"species_id": "sunbloom", "qty": 1}, ledger)
	sim.submit_command(0, &"botany_record_herbal", {"species_id": "sunbloom", "biome_id": "temperate_meadow"})
	sim.submit_command(1, &"botany_forage_specimen", {"patch_id": p_myc, "method": "uproot"}, ledger)
	sim.submit_command(1, &"botany_record_herbal", {"species_id": "luminous_mycelia", "biome_id": "underdeep"})
	sim.step_hours(6)

	# 1. Direct export_state_dict / import_state_dict round-trip + checksum tamper rejection
	var snap := sim.export_state_dict(true)
	var rt_dict := HerbalismSim.new(1, 0, true)
	var imp_ok := rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_tick"] = 9999999
	var imp_bad := HerbalismSim.new(1, 0, true).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and rt_dict.state_hash() == sim.state_hash() \
			and rt_dict.world_seed == WORLD_SEED + 3 and p_sun > RealmRng.MAX_JSON_SAFE_INT \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"B5.1: export_state_dict / import_state_dict exact $i64 round-trip + checksum tamper rejection",
		"hash=%s tamper=%s" % [rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip (KNOB + PSLT + LDGR + GATH + END_)!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://botany_herbalism_format3_test.rlmsav"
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
	var unp := HerbalismSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: HerbalismSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := HerbalismSim.unpack_format3_envelope(bad_magic)
	var r_bc := HerbalismSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and bool(unp.get("ledger_restored", false)) and found_i64 \
		and sim_rt.state_hash() == sim.state_hash() \
		and sim_rt.world_seed == WORLD_SEED + 3 \
		and sim_rt.patches.has(p_sun) and sim_rt.patches.has(p_myc) \
		and restored_ledger.slot_hash(0) == ledger.slot_hash(0) \
		and restored_ledger.slot_hash(1) == ledger.slot_hash(1) \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "B5.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["b5_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(p_sun), RealmRng.to_hex64(p_myc)])


# ===================================================================== Gate B6: Static Hygiene Scan

func _gate_b6_static_hygiene_scan() -> void:
	print("\n[Gate B6] Static Hygiene Scan Across game/world/botany/**")
	var files := _list_gd_files("res://world/botany")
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
		"B6 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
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
