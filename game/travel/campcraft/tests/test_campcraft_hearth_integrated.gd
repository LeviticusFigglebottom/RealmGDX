extends SceneTree
## Integrated Determinism, Campcraft Survival Physics, 8-Recipe Hearth-Cooking,
## Gear Maintenance, 3-Watch Night Rotation, 146-SFX Audio/CaptionStrip, Multi-Slot
## Isolation & 3D Orphan-Leak Verification Suite (`game/travel/campcraft/`).
##
## Run headless:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://travel/campcraft/tests/test_campcraft_hearth_integrated.gd

const TEST_SEED := 8842884288428842

var _passed: int = 0
var _failed: int = 0


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS %02d] %s" % [_passed, label])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" :: " + detail) if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("=== WILDERNESS CAMPCRAFT, HEARTH-COOKING, GEAR-CARE & NIGHT-WATCH SUITE ===")
	var sim := CampcraftHearthSim.new(TEST_SEED)

	# ------------------------------------------------------------------ 1. 146-SFX Catalog & PlayerSlots Registration
	_check(sim.catalog_count() == 146, "146-SFX catalog loaded from res://audio/sounds.json", "got %d" % sim.catalog_count())

	var pslots := PlayerSlots.new()
	var s0 := pslots.join(9001, 0, 0)
	var s1 := pslots.join(9002, 0, 1)
	var synced := sim.sync_player_slots(pslots, {
		"biome": "highland",
		"weather": "clear",
		"moon_phase": "crescent",
		"pantry": {
			"venison": 4, "boar_meat": 4, "barley": 10, "herbs": 10,
			"salt": 8, "honey": 6, "wine": 3, "citrus": 4, "mushrooms": 6,
		},
		"fuel_stock": {
			"green_wood": 6, "pine_deadfall": 6, "seasoned_oak": 10, "birch_charcoal": 4,
		},
	})
	_check(s0 == 0 and s1 == 1 and synced.size() == 2, "PlayerSlots sync registers independent Slot 0 and Slot 1 camps", str(synced))

	# ------------------------------------------------------------------ 2. All 4 Shelter Tiers x Weather Thermal Protection
	sim.configure_site(0, {"weather": "blizzard", "terrain_shelter_milli": 500, "terrain_drainage_milli": 500, "tinder_moisture_milli": 100})
	var t_open_bliz := sim.compute_thermal_balance(0)
	_check(String(t_open_bliz["exposure_status"]) == "hypothermia" and int(t_open_bliz["net_camp_temp_milli_c"]) < 0,
		"Unsheltered unlit blizzard camp triggers hypothermia exposure",
		"net=%d status=%s" % [int(t_open_bliz["net_camp_temp_milli_c"]), String(t_open_bliz["exposure_status"])])

	var tier_temps: Dictionary = {}
	for tier: String in CampcraftHearthSim.SHELTER_TIERS:
		var pr := sim.pitch_shelter(0, tier)
		_check(bool(pr["ok"]) and String(pr["shelter_tier"]) == tier, "Pitched shelter tier '%s'" % tier)
		tier_temps[tier] = int((pr["thermal"] as Dictionary)["net_camp_temp_milli_c"])

	_check(int(tier_temps["bivouac_lean_to"]) > int(t_open_bliz["net_camp_temp_milli_c"]),
		"bivouac_lean_to provides measurable thermal insulation over open ground")
	_check(int(tier_temps["canvas_ridge_tent"]) > int(tier_temps["bivouac_lean_to"]) and int(tier_temps["knight_pavilion"]) > int(tier_temps["canvas_ridge_tent"]),
		"Shelter thermal hierarchy holds: lean-to < canvas_ridge_tent < knight_pavilion",
		str(tier_temps))

	# Compare weather regimes under canvas_ridge_tent
	sim.pitch_shelter(0, "canvas_ridge_tent")
	sim.configure_site(0, {"weather": "clear", "tinder_moisture_milli": 120})
	var t_clear := sim.compute_thermal_balance(0)
	sim.configure_site(0, {"weather": "rain"})
	var t_rain := sim.compute_thermal_balance(0)
	sim.configure_site(0, {"weather": "blizzard"})
	var t_bliz := sim.compute_thermal_balance(0)
	_check(int(t_clear["net_camp_temp_milli_c"]) > int(t_rain["net_camp_temp_milli_c"]) and int(t_rain["net_camp_temp_milli_c"]) > int(t_bliz["net_camp_temp_milli_c"]),
		"Weather thermal gradient holds cleanly: clear > rain > blizzard",
		"clear=%d rain=%d bliz=%d" % [int(t_clear["net_camp_temp_milli_c"]), int(t_rain["net_camp_temp_milli_c"]), int(t_bliz["net_camp_temp_milli_c"])])

	# Lighting seasoned oak under stone_ring_hearth prevents blizzard hypothermia!
	sim.pitch_shelter(0, "stone_ring_hearth")
	sim.configure_site(0, {"weather": "blizzard", "terrain_shelter_milli": 720, "tinder_moisture_milli": 100})
	var lit_bliz := sim.ignite_fire(0, "seasoned_oak", "flint_and_steel", 3)
	_check(bool(lit_bliz["ok"]) and String((lit_bliz["thermal"] as Dictionary)["exposure_debuff"]) != "hypothermia" and int((lit_bliz["thermal"] as Dictionary)["net_camp_temp_milli_c"]) > 4000,
		"Stone-ring hearth + seasoned oak fire prevents blizzard hypothermia & exposure",
		"net=%d status=%s" % [int((lit_bliz["thermal"] as Dictionary)["net_camp_temp_milli_c"]), String((lit_bliz["thermal"] as Dictionary)["exposure_status"])])

	# ------------------------------------------------------------------ 3. Wet Tinder Refusal vs Pitch-Pine Ignition & Smoke Plume Stealth Trade-off
	sim.douse_fire(0)
	sim.pitch_shelter(0, "canvas_ridge_tent")
	sim.configure_site(0, {"weather": "rain", "terrain_shelter_milli": 680, "terrain_drainage_milli": 320, "tinder_moisture_milli": 820})
	var fail_bow := sim.ignite_fire(0, "seasoned_oak", "bow_drill", 2)
	var fail_flint := sim.ignite_fire(0, "seasoned_oak", "flint_and_steel", 2)
	_check(not bool(fail_bow["ok"]) and String(fail_bow["reason"]) == "soaked_tinder_requires_pitch_pine",
		"Soaked tinder (82% wet) refuses bow_drill ignition")
	_check(not bool(fail_flint["ok"]) and String(fail_flint["reason"]) == "soaked_tinder_requires_pitch_pine",
		"Soaked tinder (82% wet) refuses plain flint_and_steel without pitch-pine resin")

	var ok_pitch := sim.ignite_fire(0, "green_wood", "pitch_pine_flint", 2)
	_check(bool(ok_pitch["ok"]) and bool(ok_pitch["lit"]),
		"Pitch-pine resin + flint-and-steel ignites soaked tinder reliably")
	var green_smoke := int(ok_pitch["smoke_plume_milli"])
	var green_radius := int(ok_pitch["detection_radius_mm"])
	var green_heat := int((ok_pitch["thermal"] as Dictionary)["hearth_radiant_milli_c"])

	# Switch to seasoned dry oak -> much hotter, dramatically lower smoke plume & tighter stealth detection radius!
	sim.douse_fire(0)
	sim.dry_tinder(0, 600)
	var ok_oak := sim.ignite_fire(0, "seasoned_oak", "flint_and_steel", 3)
	_check(bool(ok_oak["ok"]) and bool(ok_oak["lit"]), "Dry tinder ignites seasoned_oak cleanly with flint_and_steel")
	var oak_smoke := int(ok_oak["smoke_plume_milli"])
	var oak_radius := int(ok_oak["detection_radius_mm"])
	var oak_heat := int((ok_oak["thermal"] as Dictionary)["hearth_radiant_milli_c"])
	_check(green_smoke > oak_smoke * 5 and green_radius > oak_radius * 2,
		"Green wood creates wide high-visibility smoke plume raising bandit/predator detection radius vs seasoned oak",
		"green=(smoke=%d,rad=%dmm) oak=(smoke=%d,rad=%dmm)" % [green_smoke, green_radius, oak_smoke, oak_radius])
	_check(oak_heat > green_heat,
		"Seasoned oak burns hotter than green sapwood",
		"oak=%dmC green=%dmC" % [oak_heat, green_heat])

	# ------------------------------------------------------------------ 4. All 8 Hearth-Cooking Recipes, Buffs & Spoilage Timers
	sim.configure_site(0, {"weather": "clear", "terrain_shelter_milli": 700, "terrain_drainage_milli": 780})
	var pantry_before: Dictionary = sim.get_slot_state(0)["pantry"]
	var cooked_meals: Dictionary = {}
	var all_8_ok := true
	var qualities_valid := true
	for rid: String in CampcraftHearthSim.RECIPES:
		var cr := sim.cook_recipe(0, rid)
		if not bool(cr["ok"]):
			all_8_ok = false
			break
		var meal: Dictionary = cr["meal"]
		cooked_meals[rid] = meal
		if not (String(meal["quality"]) in CampcraftHearthSim.MEAL_QUALITIES):
			qualities_valid = false
	_check(all_8_ok and cooked_meals.size() == 8, "All 8 authentic medieval campfire recipes cooked cleanly", "count=%d" % cooked_meals.size())
	_check(qualities_valid, "All cooked meals receive canonical deterministic quality tiers")

	var pantry_after: Dictionary = sim.get_slot_state(0)["pantry"]
	var ings_consumed := true
	for ing: String in CampcraftHearthSim.INGREDIENTS:
		if int(pantry_after[ing]) >= int(pantry_before[ing]):
			ings_consumed = false
			break
	_check(ings_consumed, "All 9 pantry ingredients strictly decremented across the 8 recipes")

	# Eat Venison Pottage & Garlic Citrus Tonic -> verify warmth, stamina, poison-resist, morale buffs!
	var temp_before_meal := int((sim.compute_thermal_balance(0))["net_camp_temp_milli_c"])
	var eat_pot := sim.eat_meal(0, int((cooked_meals["venison_pottage"] as Dictionary)["meal_id"]))
	var eat_ton := sim.eat_meal(0, int((cooked_meals["garlic_citrus_tonic"] as Dictionary)["meal_id"]))
	var buffs_now: Dictionary = sim.get_slot_state(0)["buffs"]
	var temp_after_meal := int((sim.compute_thermal_balance(0))["net_camp_temp_milli_c"])
	_check(bool(eat_pot["ok"]) and bool(eat_ton["ok"]), "Consumed Venison Pottage and Garlic Citrus Tonic")
	_check(int(buffs_now["warmth_milli_c"]) > 0 and int(buffs_now["stamina_buff_milli"]) > 0 and int(buffs_now["poison_resist_milli"]) >= 400 and int(buffs_now["morale_buff_milli"]) > 0,
		"Hearth meals apply warmth, stamina, poison-resist & morale buffs",
		str(buffs_now))
	_check(temp_after_meal > temp_before_meal,
		"Warm hearth meal raises net camp thermal comfort",
		"%d -> %d mC" % [temp_before_meal, temp_after_meal])

	# Verify spoilage timers: advance 30 hours -> short-shelf-life thyme_fever_tisane (18h) spoils, while salted_hardtack_ration (168h) stays edible!
	var adv_spoil := sim.advance_hours(0, 30)
	_check(int(adv_spoil["spoiled_now"]) >= 1, "Spoilage timers expire perishable pack meals after 30h", "spoiled=%d" % int(adv_spoil["spoiled_now"]))
	var eat_spoiled := sim.eat_meal(0, int((cooked_meals["thyme_fever_tisane"] as Dictionary)["meal_id"]))
	var eat_hardtack := sim.eat_meal(0, int((cooked_meals["salted_hardtack_ration"] as Dictionary)["meal_id"]))
	_check(not bool(eat_spoiled["ok"]) and String(eat_spoiled["error"]) == "meal_spoiled",
		"Spoiled meal is rejected cleanly on eat_meal")
	_check(bool(eat_hardtack["ok"]), "Long-shelf-life Salted Hardtack Ration remains fresh & edible after 30h")

	# ------------------------------------------------------------------ 5. Camp Gear Maintenance Bench (Whetstone, Rivets, Bowstring Wax, Boot Tallow)
	var unwaxed_rain_loss := sim.compute_bow_rain_tension_loss_milli(0, "rain")
	var hone_res := sim.hone_blade(0)
	var patch_res := sim.patch_armour(0)
	var wax_res := sim.wax_bowstring(0)
	var tallow_res := sim.tallow_boots(0)
	var waxed_rain_loss := sim.compute_bow_rain_tension_loss_milli(0, "rain")

	_check(bool(hone_res["ok"]) and int(hone_res["durability_after_milli"]) > int(hone_res["durability_before_milli"]) and int(hone_res["sharpness_after_milli"]) > int(hone_res["sharpness_before_milli"]),
		"Whetstone blade honing restores durability & boosts edge sharpness",
		"dur %d->%d sharp %d->%d" % [int(hone_res["durability_before_milli"]), int(hone_res["durability_after_milli"]), int(hone_res["sharpness_before_milli"]), int(hone_res["sharpness_after_milli"])])
	_check(bool(patch_res["ok"]) and int(patch_res["durability_after_milli"]) > int(patch_res["durability_before_milli"]) and int(patch_res["strap_after_milli"]) > 600,
		"Armour rivet & leather-strap patching restores durability and strap fit")
	_check(bool(wax_res["ok"]) and unwaxed_rain_loss > 0 and waxed_rain_loss == 0,
		"Bowstring beeswaxing completely eliminates rain tension loss",
		"unwaxed=%d waxed=%d" % [unwaxed_rain_loss, waxed_rain_loss])
	_check(bool(tallow_res["ok"]) and int(tallow_res["waterproof_after_milli"]) >= 950 and int(tallow_res["mud_cold_stamina_save_milli"]) >= 250,
		"Boot tallow waterproofing raises water resistance & grants mud/cold stamina saving")

	# ------------------------------------------------------------------ 6. 3-Watch Night Rotation, Fuel Burn, Sleep Quality & Guarded vs Unguarded Ambush
	sim.stoke_fire(0, "seasoned_oak", 1)
	var roster_res := sim.assign_watch_roster(0, {
		"first_watch":  {"assignee_id": "slot:0", "name": "Sir Aldric", "watcher_slot_id": 0, "perception_milli": 860, "auto_stoke": true},
		"middle_watch": {"assignee_id": "companion:maren", "name": "Scout Maren", "watcher_slot_id": -1, "perception_milli": 910, "auto_stoke": true},
		"dawn_watch":   {"assignee_id": "slot:1", "name": "Lady Rowena", "watcher_slot_id": 1, "perception_milli": 840, "auto_stoke": true},
	})
	_check(bool(roster_res["ok"]) and int(roster_res["guarded_watches"]) == 3, "Assigned 3-watch co-op & companion night rotation roster")

	var guarded_night := sim.simulate_night(0, {"force_ambush_watch": "middle_watch", "threat_level_milli": 480})
	_check(bool(guarded_night["ok"]) and int(guarded_night["hours_elapsed"]) == 8 and int(guarded_night["fuel_burned_milli"]) >= 8000,
		"3-watch night simulation burns 8 hours of campfire fuel deterministically",
		"burned=%d left=%d stokes=%d" % [int(guarded_night["fuel_burned_milli"]), int(guarded_night["fuel_remaining_milli"]), int(guarded_night["stokes_performed"])])
	_check(String(guarded_night["ambush_outcome"]) == "ambush_detected" and int(guarded_night["surprise_penalty_milli"]) == 0,
		"Alert middle_watch sentry detects night ambush with zero surprise penalty",
		"outcome=%s" % String(guarded_night["ambush_outcome"]))
	_check(int(guarded_night["sleep_recovery_milli"]) >= 700,
		"Well-sheltered guarded camp achieves high sleep-recovery quality",
		"sleep=%d" % int(guarded_night["sleep_recovery_milli"]))

	# Snapshot Slot 0 BEFORE touching Slot 1 to guarantee 100% strict multi-slot isolation!
	var s0_snapshot_hash := RealmRng.hash_variant(sim.get_slot_state(0))

	# Independent Slot 1 camp: unguarded watch faces same ambush -> suffers SURPRISE ambush & much lower sleep quality!
	sim.configure_site(1, {"biome": "dark", "weather": "rain", "moon_phase": "new_moon", "tinder_moisture_milli": 120})
	sim.pitch_shelter(1, "bivouac_lean_to")
	sim.ignite_fire(1, "pine_deadfall", "flint_and_steel", 2)
	sim.assign_watch_roster(1, {"first_watch": {}, "middle_watch": {}, "dawn_watch": {}})
	var unguarded_night := sim.simulate_night(1, {"force_ambush_watch": "middle_watch", "threat_level_milli": 480})
	_check(String(unguarded_night["ambush_outcome"]) == "ambush_surprise" and int(unguarded_night["surprise_penalty_milli"]) >= 500,
		"Unguarded camp suffers surprise ambush penalty on middle_watch",
		"outcome=%s pen=%d" % [String(unguarded_night["ambush_outcome"]), int(unguarded_night["surprise_penalty_milli"])])
	_check(int(unguarded_night["sleep_recovery_milli"]) < int(guarded_night["sleep_recovery_milli"]),
		"Unguarded surprised camp recovers strictly less sleep quality than guarded hearth camp",
		"unguarded=%d guarded=%d" % [int(unguarded_night["sleep_recovery_milli"]), int(guarded_night["sleep_recovery_milli"])])

	# Verify Slot 0 state was 100% untouched by Slot 1's entire camp lifecycle!
	var s0_after_s1_hash := RealmRng.hash_variant(sim.get_slot_state(0))
	_check(s0_snapshot_hash == s0_after_s1_hash,
		"Multi-slot PlayerSlots isolation: Slot 1 camp actions caused zero mutation on Slot 0")

	# ------------------------------------------------------------------ 7. 100% Verified 146-SFX Audio Cues & Per-Slot CaptionStrip Isolation
	var audio_log := sim.get_audio_log()
	var unverified: Array[String] = []
	for al: Dictionary in audio_log:
		var cid := String(al.get("cue_id", ""))
		if not bool(al.get("verified_in_catalog", false)) or not sim.has_catalog_cue(cid):
			unverified.append(cid)
	_check(unverified.is_empty() and audio_log.size() >= 20,
		"100%% of emitted campcraft audio cues (%d events) verified present in res://audio/sounds.json" % audio_log.size(),
		", ".join(unverified))

	var cap0 := CaptionStrip.new()
	cap0.player_slot = 0
	var cap1 := CaptionStrip.new()
	cap1.player_slot = 1
	root.add_child(cap0)
	root.add_child(cap1)
	sim.attach_caption_strip(0, cap0)
	sim.attach_caption_strip(1, cap1)
	sim.hone_blade(0)
	_check(cap0.visible_caption_count() == 1 and cap1.visible_caption_count() == 0,
		"CaptionStrip per-slot isolation: Slot 0 camp event caption never leaks to Slot 1")
	sim.tallow_boots(1)
	_check(cap0.visible_caption_count() == 1 and cap1.visible_caption_count() == 1,
		"CaptionStrip per-slot isolation: Slot 1 camp event caption routes exclusively to Slot 1")
	sim.detach_audio()
	cap0.queue_free()
	cap1.queue_free()
	await process_frame

	# ------------------------------------------------------------------ 8. Lossless $i64 Export / Import Round-Trip & Identical Digest
	var digest_before := sim.state_digest()
	var exported := sim.export_state_dict()
	var has_i64_seed := exported.has("sim_seed") and exported["sim_seed"] is Dictionary and (exported["sim_seed"] as Dictionary).has("$i64")
	var slot0_exp: Dictionary = (exported["slots"] as Dictionary)["0"]
	var has_i64_camp_id := slot0_exp.has("camp_id") and slot0_exp["camp_id"] is Dictionary and (slot0_exp["camp_id"] as Dictionary).has("$i64")
	_check(has_i64_seed and has_i64_camp_id, "export_state_dict encodes 64-bit seed & camp_id with lossless $i64 codec")

	var restored := CampcraftHearthSim.new(11111)
	restored.import_state_dict(exported)
	var digest_after := restored.state_digest()
	_check(digest_before.length() == 64 and digest_before == digest_after,
		"export_state_dict / import_state_dict round-trip produces bit-identical SHA-256 CAMPCRAFT_DIGEST",
		"%s vs %s" % [digest_before, digest_after])

	# ------------------------------------------------------------------ 9. 3D CampcraftVoxelBuilder Build, Step & 0-Orphan Cleanup
	await process_frame
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var camp3d := CampcraftVoxelBuilder.new()
	root.add_child(camp3d)
	var bres := camp3d.build_campsite(TEST_SEED & 0x7FFFFFFF, {
		"use_voxel_shaders": false,
		"fire_lit": true,
		"fire_intensity": 1.0,
		"include_sky_moon": true,
	})
	_check(bool(bres["ok"]) and int(bres["voxel_chunks"]) >= 1 and int(bres["pine_trees"]) >= 8 and int(bres["spark_count"]) == 28 and int(bres["steam_count"]) == 18,
		"CampcraftVoxelBuilder builds 3D starlit campsite, pine clearing, 28 sparks & 18 steam wisps",
		str(bres))
	for _step in 15:
		camp3d.step_camp(1.0 / 30.0)
	_check(camp3d.elapsed_s > 0.45, "CampcraftVoxelBuilder steps campfire flicker, sparks & cauldron steam cleanly")

	camp3d.clear_camp()
	_check(camp3d.get_child_count() == 0, "CampcraftVoxelBuilder.clear_camp() releases all child nodes cleanly")
	camp3d.queue_free()
	await process_frame
	await process_frame
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_after <= orphans_before,
		"Zero leaked orphan nodes after CampcraftVoxelBuilder queue_free()",
		"before=%d after=%d" % [orphans_before, orphans_after])

	print("CAMPCRAFT_DIGEST=%s" % digest_before)
	print("=== SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
