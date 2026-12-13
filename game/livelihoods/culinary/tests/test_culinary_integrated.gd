extends SceneTree
## Integrated Headless Gate Suite for Regional Culinary Traditions, Hearth Cooking,
## Ale/Wine/Mead Brewing, Vintage Cask Aging & Diplomatic Cultural Feast Banquets
## (`game/livelihoods/culinary/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://livelihoods/culinary/tests/test_culinary_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 6262626262626262  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX REGIONAL CULINARY, BREWING & CULTURAL FEAST BANQUETS GATE SUITE ===")

	CulinaryBrewingSim.ensure_commands_registered()

	_gate_c1_commands_and_16_voxel_dioramas()
	_gate_c2_eleven_cultures_dataroot_and_live_ingredient_bridges()
	_gate_c3_cook_ledger_eat_full_needs_buffs_and_neg_controls()
	_gate_c4_cask_fermentation_vintage_aging_vs_vinegar()
	_gate_c5_diplomatic_banquets_noticefeed_and_2p_isolation()
	_gate_c6_format3_save_roundtrip_i64_and_tamper()
	_gate_c7_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== CULINARY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate C1: CommandOps & 4x4=16 Culinary Dioramas

func _gate_c1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate C1] 5 Slot-Scoped CommandOps & 4 Culinary Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in CulinaryBrewingSim.CULINARY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"culinary_host_banquet", {"guest_faction_id": "jarldom"})
	_check(cmds_ok and CulinaryBrewingSim.CULINARY_COMMANDS.size() == 5 and bad_args != "",
		"C1.1: All 5 slot-scoped Culinary CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [CulinaryBrewingSim.CULINARY_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in CulinaryVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = CulinaryVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := CulinaryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 4100 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], CulinaryVoxelBuilder.GROUND_PAD_DEPTH)
			var res := CulinaryVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			_digest_parts.append(["c1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := CulinaryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 4100 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], CulinaryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := CulinaryVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], CulinaryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := CulinaryVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "C1 4-way %-24s" % aid,
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"C1.6: All 16 culinary builds verified — 0 floaters, 0 overflow, palette < 255 & matte cloth",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative controls: injected floater, lot overflow & swaying cloth violation MUST be caught!
	var nc_p := CulinaryVoxelBuilder.plan_for({"assembly_id": &"hearth_cauldron_kitchen", "seed": 4199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], CulinaryVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := CulinaryVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 58, nc_o.y + 68, nc_o.z + 82, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "C1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 8, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "C1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"linen"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.45
	var cloth_neg := CulinaryVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"C1.9 NegControl: injected swaying linen cloth caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate C2: 11/11 Cultures + Live Sim Ingredient Bridges

func _gate_c2_eleven_cultures_dataroot_and_live_ingredient_bridges() -> void:
	print("\n[Gate C2] All 11/11 Canonical Cultures via DataRoot & Live Farming/Fauna/Herbalism Ingredient Bridges")
	var sim := CulinaryBrewingSim.new(WORLD_SEED, 1440)
	var cids := sim.list_cultures()
	var dish_keys := {}
	var dish_names := {}
	var brew_keys := {}
	var brew_names := {}
	var data_loaded_cnt := 0

	for cid: String in cids:
		var t := sim.get_culture_tradition(cid)
		if bool(t.get("loaded_from_data", false)):
			data_loaded_cnt += 1
		dish_keys[String(t["dish_key"])] = true
		dish_names[String(t["dish_name"])] = true
		brew_keys[String(t["brew_key"])] = true
		brew_names[String(t["brew_name"])] = true

	_check(cids.size() == 11 and data_loaded_cnt == 11 \
			and dish_keys.size() == 11 and dish_names.size() == 11 \
			and brew_keys.size() == 11 and brew_names.size() == 11,
		"C2.1: All 11/11 canonical cultures loaded from data/cultures/*.json with 11 distinct signature dishes & 11 distinct brews",
		"cultures=%d loaded=%d dishes=%d brews=%d" % [cids.size(), data_loaded_cnt, dish_names.size(), brew_names.size()])

	# Live ingredient sourcing from FarmingFishingSim + FaunaEcologySim + HerbalismSim -> ItemLedger!
	var ledger := ItemLedger.new(null, WORLD_SEED, 4, 1440)
	ledger.join_player(0, 71001, "Gastronome_0", "Harrow Ford", "hearthfolk", 500)
	sim.join_slot(0, 71001, "Gastronome_0", 500, "hearthfolk")

	# 1. Grow & harvest Root Turnip on live FarmingFishingSim
	var ff := FarmingFishingSim.new(77)
	ff.register_slot(0)
	ff.create_plot(0, "kitchen_plot", "temperate_meadow", 0.90)
	ff.till_plot(0, "kitchen_plot", 1)
	ff.plant_crop(0, "kitchen_plot", "turnip", 1, "spring")
	for d in range(2, 12):
		ff.water_plot(0, "kitchen_plot", 0.40)
		ff.tick_farm_day(0, d, "spring", {"rain": 0.25, "temp_c": 16.0})
	var harv := ff.harvest_plot(0, "kitchen_plot", 12)
	var imp_ff := sim.import_from_farming_fishing(0, ff)

	# 2. Track & hunt Red Stag venison on live FaunaEcologySim -> ItemLedger
	var fauna := FaunaEcologySim.new(77, 600)
	fauna.join_slot(0, 71001, "Gastronome_0", 200)
	var stag_spawn := fauna.spawn_herd("red_stag", "temperate_meadow", 12)
	var stag_hid := int(stag_spawn["herd_id"])
	fauna.submit_command(0, &"fauna_track_herd", {"herd_id": stag_hid})
	var hunt := fauna.submit_command(0, &"fauna_hunt_harvest", {"herd_id": stag_hid}, ledger)
	var imp_fauna := sim.import_from_fauna_sim(0, fauna, ledger)

	# 3. Forage Meadow Sunbloom on live HerbalismSim -> ItemLedger
	var herb := HerbalismSim.new(77, 1440)
	herb.join_slot(0, 71001, "Gastronome_0")
	var patch_sp := herb.spawn_patch("sunbloom", "temperate_meadow")
	var patch_id := int(patch_sp["patch_id"])
	var foraged := herb.submit_command(0, &"botany_forage_specimen", {"patch_id": patch_id, "method": "root_sparing"}, ledger)
	var imp_herb := sim.import_from_herbalism_sim(0, herb)

	# Add wildflower honey from larder, then cook canonical Hearthfolk Honeyed Venison Stew using real bridged ingredients!
	sim.stock_pantry(0, {"honey": 2})
	var cook_hearth := sim.submit_command(0, &"culinary_cook_dish", {"culture_id": "hearthfolk"}, ledger)
	var hearth_lid := int(cook_hearth.get("ledger_item_id", 0))
	var hearth_item := ledger.get_item(0, hearth_lid)

	_check(bool(harv.get("ok", false)) and bool(hunt.get("ok", false)) and bool(foraged.get("ok", false)) \
			and bool(imp_ff["ok"]) and bool(imp_fauna["ok"]) and bool(imp_herb["ok"]) \
			and bool(cook_hearth["ok"]) and hearth_lid > RealmRng.MAX_JSON_SAFE_INT and hearth_item != null \
			and hearth_item.display_name == "Honeyed Venison Stew",
		"C2.2: Live FarmingFishing (turnip) + FaunaEcology (venison) + Herbalism (sunbloom) -> Honeyed Venison Stew in ItemLedger",
		"item_i64=%s name='%s'" % [RealmRng.to_hex64(hearth_lid), hearth_item.display_name if hearth_item != null else "?"])

	# Stock full regional larder and verify ALL 11/11 regional dishes + 11/11 regional brews craft cleanly into ItemLedger!
	sim.stock_pantry(0, {
		"venison": 20, "boar_haunch": 20, "mutton": 20, "marsh_fowl": 20,
		"brook_trout": 20, "river_trout": 20, "river_eel": 20,
		"wheat": 25, "barley": 30, "turnip": 20, "winter_rye": 25,
		"sunbloom": 20, "feverfew": 20, "frostleaf": 20, "marsh_nightshade": 20,
		"amber_aloe": 20, "myrrh_resin": 20, "crimson_bloodcap": 20, "luminous_mycelia": 20,
		"honey": 30, "milk": 20, "sweet_fruit": 25, "sour_fruit": 20,
	})
	var all_11_cooked := 0
	var all_11_bottled := 0
	for cid: String in cids:
		var cr := sim.submit_command(0, &"culinary_cook_dish", {"culture_id": cid}, ledger)
		if bool(cr.get("ok", false)) and int(cr.get("ledger_item_id", 0)) > 0:
			all_11_cooked += 1
		var br := sim.submit_command(0, &"culinary_brew_cask", {"culture_id": cid})
		if bool(br.get("ok", false)):
			var bot := sim.submit_command(0, &"culinary_bottle_vintage", {"cask_id": int(br["cask_id"])}, ledger)
			if bool(bot.get("ok", false)) and int(bot.get("ledger_item_id", 0)) > 0:
				all_11_bottled += 1

	_check(all_11_cooked == 11 and all_11_bottled == 11,
		"C2.3: All 11/11 cultural dishes & 11/11 cultural brews craft & mint real ItemModel entries in ItemLedger",
		"cooked=%d/11 bottled=%d/11 ledger_items=%d" % [all_11_cooked, all_11_bottled, ledger.list_items(0).size()])
	_digest_parts.append(["c2_all11", cids, all_11_cooked, all_11_bottled, sim.state_hash()])


# ===================================================================== Gate C3: Cook -> Eat -> Live FullNeedsDiseaseSim + Neg Controls

func _gate_c3_cook_ledger_eat_full_needs_buffs_and_neg_controls() -> void:
	print("\n[Gate C3] Cook -> ItemLedger -> Eat -> Live FullNeedsDiseaseSim Hunger/Thirst/Warmth Buffs & Neg Controls")
	var sim := CulinaryBrewingSim.new(WORLD_SEED + 11, 1440)
	var ledger := ItemLedger.new(null, WORLD_SEED + 11, 4, 1440)
	ledger.join_player(0, 72001, "Wanderer_0", "Harrow Ford", "fjordfolk", 300)
	sim.join_slot(0, 72001, "Wanderer_0", 300, "fjordfolk")

	# Negative control 1: cooking with empty pantry MUST be rejected cleanly without mutating state!
	var hash_before_miss := sim.state_hash()
	var miss_res := sim.submit_command(0, &"culinary_cook_dish", {"culture_id": "fjordfolk"}, ledger)
	_check((not bool(miss_res["ok"])) and String(miss_res["error"]) == "missing_ingredients" and sim.state_hash() == hash_before_miss,
		"C3.1 NegControl: missing ingredients cleanly rejected with zero state mutation",
		"err=%s missing=%s" % [String(miss_res.get("error", "")), str((miss_res.get("missing", {}) as Dictionary).keys())])

	# Stock Fjordfolk ingredients, cook Smoked Trout Skause & brew Pine-Spiced Mjod Mead
	sim.stock_pantry(0, {"brook_trout": 4, "barley": 4, "frostleaf": 4, "honey": 6, "myrrh_resin": 2})
	var c_res := sim.submit_command(0, &"culinary_cook_dish", {"culture_id": "fjordfolk"}, ledger)
	var b_res := sim.submit_command(0, &"culinary_brew_cask", {"culture_id": "fjordfolk"})
	sim.advance_days(20)
	var bot_res := sim.submit_command(0, &"culinary_bottle_vintage", {"cask_id": int(b_res["cask_id"])}, ledger)
	var dish_id := int(c_res["dish_id"])
	var bottle_id := int(bot_res["bottle_id"])

	# Drive live FullNeedsDiseaseSim (MODE_FULL) into hungry, thirsty, chilled state!
	var nf := NoticeFeed.new(true)
	var fns := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 88, null, nf)
	fns.register_slot(0)
	fns.tick_hours(0, 18.0, {"ambient_temp_c": -6.0, "rain": 0.65, "wind_chill": 0.7, "exertion": 1.35, "tick": 100})
	var before := fns.state_of(0)

	# Eat hot Fjordfolk Skause + Seasoned Pine-Spiced Mead via CommandOps!
	var eat_res := sim.submit_command(0, &"culinary_eat_meal", {
		"dish_id": dish_id,
		"bottle_id": bottle_id,
		"settlement_id": 1001,
	}, ledger, fns)
	var nd: Dictionary = eat_res.get("needs", {})
	var bf: Dictionary = eat_res.get("buff", {})

	var restored_ok := bool(eat_res["ok"]) \
		and float(nd["hunger_after"]) < float(nd["hunger_before"]) - 35.0 \
		and float(nd["thirst_after"]) < float(nd["thirst_before"]) - 25.0 \
		and float(nd["warmth_after"]) > float(nd["warmth_before"]) + 10.0 \
		and float(nd["stamina_mult_after"]) > float(nd["stamina_mult_before"]) \
		and int(nd["cooked_buffs_count"]) >= 1 \
		and int(bf["stamina_bonus_bps"]) > 0 and int(bf["morale_bonus_bps"]) > 0 and int(bf["cold_resist_bps"]) > 0 \
		and (not bool(nd["food_sickness"]))

	_check(restored_ok,
		"C3.2: Eating regional dish + brew restores live FullNeedsDiseaseSim hunger/thirst/warmth & boosts stamina/morale/cold-resist",
		"hunger %.1f->%.1f thirst %.1f->%.1f warmth %.1f->%.1f stam %.2f->%.2f cold_res=%dbps" % [
			float(before["hunger"]), float(nd["hunger_after"]),
			float(before["thirst"]), float(nd["thirst_after"]),
			float(before["warmth"]), float(nd["warmth_after"]),
			float(nd["stamina_mult_before"]), float(nd["stamina_mult_after"]),
			int(bf["cold_resist_bps"])])

	# Negative control 2: eating a spoiled meal grants ZERO positive buff & triggers food sickness!
	var sp_cook := sim.submit_command(0, &"culinary_cook_dish", {"culture_id": "fjordfolk", "spoiled": true}, ledger)
	var sp_did := int(sp_cook["dish_id"])
	var fns_sp := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 91, null, nf)
	fns_sp.register_slot(0)
	var eat_sp := sim.submit_command(0, &"culinary_eat_meal", {"dish_id": sp_did}, ledger, fns_sp)
	var sp_nd: Dictionary = eat_sp.get("needs", {})
	var sp_bf: Dictionary = eat_sp.get("buff", {})
	_check(bool(eat_sp["ok"]) and bool(eat_sp["spoiled"]) and int(sp_bf["stamina_bonus_bps"]) == 0 \
			and int(sp_bf["morale_bonus_bps"]) < 0 and int(sp_nd["cooked_buffs_count"]) == 0,
		"C3.3 NegControl: eating spoiled dish grants 0 positive buff, lowers morale & exposes to food sickness",
		"spoiled=%s morale=%d food_sickness=%s" % [str(eat_sp["spoiled"]), int(sp_bf["morale_bonus_bps"]), str(sp_nd["food_sickness"])])
	_digest_parts.append(["c3_needs", int(round(float(nd["hunger_after"]) * 100.0)), int(round(float(nd["warmth_after"]) * 100.0)), int(bf["cold_resist_bps"]), sim.state_hash()])


# ===================================================================== Gate C4: Cask Fermentation & Vintage Aging vs Vinegar

func _gate_c4_cask_fermentation_vintage_aging_vs_vinegar() -> void:
	print("\n[Gate C4] Cask Fermentation & Vintage Aging (new -> seasoned -> vintage -> reserve) vs Unsealed Vinegar")
	var sim := CulinaryBrewingSim.new(WORLD_SEED + 22, 1440)
	var ledger := ItemLedger.new(null, WORLD_SEED + 22, 4, 1440)
	ledger.join_player(0, 73001, "Cellarmaster_0", "Valenhold", "imperial", 400)
	sim.join_slot(0, 73001, "Cellarmaster_0", 400, "imperial")
	sim.stock_pantry(0, {"sweet_fruit": 10, "myrrh_resin": 4, "honey": 4})

	# Brew 1 sealed Imperial Vintage Red cask + 1 unsealed cask (negative control!)
	var r_sealed := sim.submit_command(0, &"culinary_brew_cask", {"culture_id": "imperial", "sealed": true})
	var r_open := sim.submit_command(0, &"culinary_brew_cask", {"culture_id": "imperial", "sealed": false})
	var cid_s := int(r_sealed["cask_id"])
	var cid_o := int(r_open["cask_id"])

	var s0: Dictionary = (sim.get_slot_state(0)["casks"] as Dictionary)[cid_s]
	var val_new := int(s0["current_value_cp"])
	var q_new := int(s0["quality_bps"])

	# Advance 5 days -> unsealed cask MUST sour into vinegar while sealed remains fresh 'new'!
	var adv5 := sim.advance_days(5)
	var c_s5: Dictionary = (sim.get_slot_state(0)["casks"] as Dictionary)[cid_s]
	var c_o5: Dictionary = (sim.get_slot_state(0)["casks"] as Dictionary)[cid_o]
	_check(String(c_s5["stage"]) == "new" and (not bool(c_s5["spoiled"])) \
			and String(c_o5["stage"]) == "vinegar" and bool(c_o5["spoiled"]) \
			and int(c_o5["current_value_cp"]) < val_new and (cid_o in (adv5["soured_casks"] as Array)),
		"C4.1 NegControl: unsealed cask sours into vinegar after >=3 days while sealed cask stays sound",
		"sealed=%s(%dcp) unsealed=%s(%dcp, spoiled=%s)" % [
			String(c_s5["stage"]), int(c_s5["current_value_cp"]),
			String(c_o5["stage"]), int(c_o5["current_value_cp"]), str(c_o5["spoiled"])])

	# Advance +10d (15d -> seasoned), +50d (65d -> vintage), +120d (185d -> reserve)!
	sim.advance_days(10)
	var c_seas: Dictionary = (sim.get_slot_state(0)["casks"] as Dictionary)[cid_s]
	sim.advance_days(50)
	var c_vint: Dictionary = (sim.get_slot_state(0)["casks"] as Dictionary)[cid_s]
	sim.advance_days(120)
	var c_resv: Dictionary = (sim.get_slot_state(0)["casks"] as Dictionary)[cid_s]

	var stages_ok := String(c_seas["stage"]) == "seasoned" \
		and String(c_vint["stage"]) == "vintage" \
		and String(c_resv["stage"]) == "reserve" \
		and val_new < int(c_seas["current_value_cp"]) \
		and int(c_seas["current_value_cp"]) < int(c_vint["current_value_cp"]) \
		and int(c_vint["current_value_cp"]) < int(c_resv["current_value_cp"]) \
		and q_new < int(c_seas["quality_bps"]) \
		and int(c_seas["quality_bps"]) < int(c_vint["quality_bps"]) \
		and int(c_vint["quality_bps"]) < int(c_resv["quality_bps"])

	_check(stages_ok,
		"C4.2: Sealed cask ages deterministically new -> seasoned -> vintage -> reserve with monotonic quality & value surge",
		"cp: %d -> %d -> %d -> %d | q_bps: %d -> %d -> %d -> %d" % [
			val_new, int(c_seas["current_value_cp"]), int(c_vint["current_value_cp"]), int(c_resv["current_value_cp"]),
			q_new, int(c_seas["quality_bps"]), int(c_vint["quality_bps"]), int(c_resv["quality_bps"])])

	# Bottle reserve cask into ItemLedger & verify double-bottling is cleanly rejected!
	var bot_res := sim.submit_command(0, &"culinary_bottle_vintage", {"cask_id": cid_s}, ledger)
	var bot_dup := sim.submit_command(0, &"culinary_bottle_vintage", {"cask_id": cid_s}, ledger)
	var bot_item := ledger.get_item(0, int(bot_res["ledger_item_id"]))
	_check(bool(bot_res["ok"]) and (not bool(bot_dup["ok"])) and String(bot_dup["error"]) == "cask_already_bottled" \
			and bot_item != null and String((bot_res["bottle"] as Dictionary)["stage"]) == "reserve",
		"C4.3: Reserve vintage bottled into ItemLedger ($i64) & duplicate cask bottling rejected",
		"label='%s' dup_err=%s" % [String((bot_res["bottle"] as Dictionary)["label"]), String(bot_dup["error"])])
	_digest_parts.append(["c4_aging", val_new, int(c_resv["current_value_cp"]), int(c_o5["current_value_cp"]), sim.state_hash()])


# ===================================================================== Gate C5: Diplomatic Banquets, NoticeFeed & 2P Isolation

func _gate_c5_diplomatic_banquets_noticefeed_and_2p_isolation() -> void:
	print("\n[Gate C5] Diplomatic Cultural Feast Banquets, NoticeFeed Proclamations & Strict 2-Player Isolation")
	var sim := CulinaryBrewingSim.new(WORLD_SEED + 33, 1440)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)

	sim.join_slot(0, 74001, "Host_Rowan", 500, "hearthfolk")
	sim.join_slot(1, 74002, "Host_Astrid", 500, "fjordfolk")
	sim.stock_pantry(0, {
		"brook_trout": 8, "barley": 8, "frostleaf": 8, "honey": 8, "myrrh_resin": 4,
		"wheat": 4, "sweet_fruit": 4,
	})
	sim.stock_pantry(1, {
		"brook_trout": 4, "barley": 4, "frostleaf": 4, "boar_haunch": 2, "luminous_mycelia": 4, "marsh_nightshade": 2,
	})

	# Slot 0 cooks Fjordfolk Smoked Trout Skause + ages Reserve Pine-Spiced Mead -> hosts banquet for Fjord Jarldom!
	var d0_fjord := sim.submit_command(0, &"culinary_cook_dish", {"culture_id": "fjordfolk"})
	var c0_fjord := sim.submit_command(0, &"culinary_brew_cask", {"culture_id": "fjordfolk", "sealed": true})
	sim.advance_days(185)
	var b0_fjord := sim.submit_command(0, &"culinary_bottle_vintage", {"cask_id": int(c0_fjord["cask_id"])})

	var bq_good := sim.submit_command(0, &"culinary_host_banquet", {
		"guest_faction_id": "faction_fjord_jarldom",
		"guest_faction_name": "Jarldom of Icefjord",
		"guest_culture_id": "fjordfolk",
		"dish_id": int(d0_fjord["dish_id"]),
		"bottle_id": int(b0_fjord["bottle_id"]),
		"settlement_id": 2001,
		"guest_count": 24,
	})
	var bq_g: Dictionary = bq_good.get("banquet", {})
	var standing_s0 := sim.get_standing(0, "faction_fjord_jarldom")
	var standing_s1 := sim.get_standing(1, "faction_fjord_jarldom")

	# Check NoticeFeed surfaced feast celebration on Slot 0's notice board & arrival digest ONLY (Slot 1 untouched)!
	var nb0 := nf.get_notice_board(0, 2001)
	var arr0 := nf.pop_arrival_digest(0, 2001, 5)
	var nb1_init := nf.get_notice_board(1, 2001)
	var has_feast_notice := false
	for e: Dictionary in arr0:
		if String(e.get("text", "")).find("Jarldom of Icefjord") >= 0:
			has_feast_notice = true
	_check(bool(bq_good["ok"]) and String(bq_g["outcome"]) == "triumph_cultural_feast" \
			and int(bq_g["standing_delta"]) >= 250 and standing_s0 == int(bq_g["standing_delta"]) \
			and standing_s1 == 0 and has_feast_notice and nb0.size() == 1 and nb1_init.is_empty(),
		"C5.1: Matching culture dish + reserve brew boosts Slot 0 standing & posts feast proclamation on NoticeFeed (Slot 1 untouched)",
		"delta=+%d s0=%d s1=%d nb0=%d arr0=%d nb1=%d" % [
			int(bq_g["standing_delta"]), standing_s0, standing_s1, nb0.size(), arr0.size(), nb1_init.size()])

	# Negative control A: Slot 1 serves Fjordfolk Smoked Trout (fish!) to Steppe Riders (taboo: fish.*) -> INSULT penalty!
	var d1_fish := sim.submit_command(1, &"culinary_cook_dish", {"culture_id": "fjordfolk"})
	var bq_taboo := sim.submit_command(1, &"culinary_host_banquet", {
		"guest_faction_id": "faction_steppe_khanate",
		"guest_faction_name": "Golden Steppe Riders",
		"guest_culture_id": "steppe_riders",
		"dish_id": int(d1_fish["dish_id"]),
		"settlement_id": 2002,
	})
	var bq_t: Dictionary = bq_taboo.get("banquet", {})

	# Negative control B: Slot 1 serves spoiled dish to Imperial Envoys -> SCANDAL penalty + event.FeastSickness!
	var d1_sp := sim.submit_command(1, &"culinary_cook_dish", {"culture_id": "fjordfolk", "spoiled": true})
	var bq_spoiled := sim.submit_command(1, &"culinary_host_banquet", {
		"guest_faction_id": "faction_imperial_senate",
		"guest_faction_name": "Imperial Legation",
		"guest_culture_id": "imperial",
		"dish_id": int(d1_sp["dish_id"]),
		"settlement_id": 2002,
	})
	var bq_s: Dictionary = bq_spoiled.get("banquet", {})
	var arr1 := nf.pop_arrival_digest(1, 2002, 5)
	var has_sickness_s1 := false
	for e: Dictionary in arr1:
		if String(e.get("entry_key", "")) == "event.FeastSickness":
			has_sickness_s1 = true

	_check(bool(bq_taboo["ok"]) and String(bq_t["outcome"]) == "insult_taboo" and int(bq_t["standing_delta"]) < 0 \
			and bool(bq_spoiled["ok"]) and String(bq_s["outcome"]) == "scandal_spoiled" and int(bq_s["standing_delta"]) <= -240 \
			and has_sickness_s1 and sim.get_standing(0, "faction_steppe_khanate") == 0 and sim.get_standing(0, "faction_imperial_senate") == 0,
		"C5.2 NegControl: Taboo dish & spoiled fare plunge Slot 1 standing & post event.FeastSickness on NoticeFeed (Slot 0 isolated)",
		"taboo=%d spoiled=%d arr1=%d s0_steppe=%d s0_imp=%d" % [
			int(bq_t["standing_delta"]), int(bq_s["standing_delta"]), arr1.size(),
			sim.get_standing(0, "faction_steppe_khanate"), sim.get_standing(0, "faction_imperial_senate")])

	# Strict 2P cross-slot access rejection: Slot 1 CANNOT eat, bottle, or serve Slot 0's dish/cask!
	var steal_eat := sim.submit_command(1, &"culinary_eat_meal", {"dish_id": int(d0_fjord["dish_id"])})
	var steal_bot := sim.submit_command(1, &"culinary_bottle_vintage", {"cask_id": int(c0_fjord["cask_id"])})
	var steal_bq := sim.submit_command(1, &"culinary_host_banquet", {
		"guest_faction_id": "faction_fjord_jarldom",
		"guest_culture_id": "fjordfolk",
		"dish_id": int(d0_fjord["dish_id"]),
	})
	_check((not bool(steal_eat["ok"])) and (not bool(steal_bot["ok"])) and (not bool(steal_bq["ok"])),
		"C5.3 2P Isolation: Cross-slot dish eating, cask bottling & banquet hosting cleanly rejected",
		"errs=%s / %s / %s" % [String(steal_eat["error"]), String(steal_bot["error"]), String(steal_bq["error"])])
	_digest_parts.append(["c5_banquets", standing_s0, int(bq_t["standing_delta"]), int(bq_s["standing_delta"]), sim.state_hash()])


# ===================================================================== Gate C6: Lossless $i64 Format-3 .rlmsav & Tamper Rejection

func _gate_c6_format3_save_roundtrip_i64_and_tamper() -> void:
	print("\n[Gate C6] Lossless $i64 Persistence (export_state_dict/import_state_dict) & Format-3 .rlmsav")
	var sim := CulinaryBrewingSim.new(WORLD_SEED + 44, 2880)
	var ledger := ItemLedger.new(null, WORLD_SEED + 44, 5, 2880)
	ledger.join_player(0, 75001, "Chef_0", "Harrow Ford", "hearthfolk", 400)
	ledger.join_player(1, 75002, "Brewer_1", "Harrow Ford", "wellfolk", 400)
	sim.join_slot(0, 75001, "Chef_0", 400, "hearthfolk")
	sim.join_slot(1, 75002, "Brewer_1", 400, "wellfolk")

	sim.stock_pantry(0, {"venison": 4, "turnip": 4, "honey": 4, "sunbloom": 2, "barley": 4, "feverfew": 2})
	sim.stock_pantry(1, {"wheat": 4, "sweet_fruit": 4, "myrrh_resin": 4, "amber_aloe": 4, "honey": 4})

	var d0 := sim.submit_command(0, &"culinary_cook_dish", {"culture_id": "hearthfolk"}, ledger)
	var c0 := sim.submit_command(0, &"culinary_brew_cask", {"culture_id": "hearthfolk", "sealed": true})
	var d1 := sim.submit_command(1, &"culinary_cook_dish", {"culture_id": "wellfolk"}, ledger)
	sim.advance_days(70)
	var bot0 := sim.submit_command(0, &"culinary_bottle_vintage", {"cask_id": int(c0["cask_id"])}, ledger)
	var bq0 := sim.submit_command(0, &"culinary_host_banquet", {
		"guest_faction_id": "faction_hearth_guild",
		"guest_culture_id": "hearthfolk",
		"dish_id": int(d0["dish_id"]),
		"bottle_id": int(bot0["bottle_id"]),
	})

	# 1. Direct export_state_dict / import_state_dict round-trip + checksum tamper rejection
	var snap := sim.export_state_dict(true)
	var rt_dict := CulinaryBrewingSim.new(1, 0)
	var imp_ok := rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_day"] = 999999
	var imp_bad := CulinaryBrewingSim.new(1, 0).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and rt_dict.state_hash() == sim.state_hash() and rt_dict.world_seed == WORLD_SEED + 44 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"C6.1: export_state_dict / import_state_dict lossless round-trip & checksum tamper rejection",
		"hash=%s tamper=%s" % [rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip with literal "$i64" tags!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://culinary_format3_test.rlmsav"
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 44, 5, sim.current_tick)
	var unp := CulinaryBrewingSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: CulinaryBrewingSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := CulinaryBrewingSim.unpack_format3_envelope(bad_magic)
	var r_bc := CulinaryBrewingSim.unpack_format3_envelope(bad_crc)

	var dish_id0 := int(d0["dish_id"])
	var dish_id1 := int(d1["dish_id"])
	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and bool(unp.get("ledger_restored", false)) and found_i64 \
		and sim_rt.state_hash() == sim.state_hash() \
		and sim_rt.world_seed == WORLD_SEED + 44 \
		and (sim_rt.get_slot_state(0)["dishes"] as Dictionary).has(dish_id0) \
		and (sim_rt.get_slot_state(1)["dishes"] as Dictionary).has(dish_id1) \
		and restored_ledger.get_item(0, int(d0["ledger_item_id"])) != null \
		and restored_ledger.get_item(1, int(d1["ledger_item_id"])) != null \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))

	_check(f3_ok, "C6.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])
	_digest_parts.append(["c6_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(dish_id0), RealmRng.to_hex64(int(bq0["banquet_id"]))])


# ===================================================================== Gate C7: Static Hygiene Lint

func _gate_c7_static_hygiene_scan() -> void:
	print("\n[Gate C7] Static Hygiene Scan Across game/livelihoods/culinary/**")
	var files := _list_gd_files("res://livelihoods/culinary")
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
		"C7.1 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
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
