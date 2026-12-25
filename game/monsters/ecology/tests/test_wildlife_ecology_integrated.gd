extends SceneTree
## Integrated Deterministic Test Suite for Living Biome Wildlife Ecology,
## Predator-Prey Food-Webs, Weather/Lunar Ambush, Wind-Scent Physics,
## Hunter's Tracking Spoor (G-33 & Gore Filter), Audio Catalog Verification,
## Multi-Slot PlayerSlots Isolation, Lossless $i64 Persistence & 3D Woodland Glade Teardown.
##
## Run headless:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://monsters/ecology/tests/test_wildlife_ecology_integrated.gd

var _passed := 0
var _failed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % label)
	else:
		_failed += 1
		var msg := "%s (%s)" % [label, detail] if detail != "" else label
		_failures.append(msg)
		print("  [FAIL] %s" % msg)


func _run() -> void:
	print("=== REALMGDX WILDLIFE ECOLOGY & TRACKING SPOOR INTEGRATED TEST SUITE ===")

	# ------------------------------------------------------------------
	# 1. All 6 Biome Food-Webs Initialized & Stepped 30 Days with Conservation Bounds
	# ------------------------------------------------------------------
	var slots := PlayerSlots.new()
	slots.join(9001, 0, 0)
	slots.join(9002, 0, 1)

	var sim := WildlifeEcologySim.new(20261213, 1000, slots)
	_check(sim.biomes.size() == 6, "01. All 6 distinct biome food-webs initialized", "got=%d" % sim.biomes.size())
	var expected_biomes := ["temperate_woodland", "highland_moor", "wetland_marsh", "frozen_taiga", "arid_steppe", "dark_mire"]
	var all_present := true
	for bid: String in expected_biomes:
		if not sim.biomes.has(bid):
			all_present = false
	_check(all_present, "02. All 6 canonical biome IDs present in ecology state")

	# Verify representative food-web species across all 6 biomes
	_check(
		"red_deer" in WildlifeEcologySim.BIOME_DEFS["temperate_woodland"]["herbivores"]
		and "dire_wolf_pack" in WildlifeEcologySim.BIOME_DEFS["temperate_woodland"]["predators"]
		and "old_wood_leshy" in WildlifeEcologySim.BIOME_DEFS["temperate_woodland"]["apex"],
		"03. Temperate Woodland food-web matches Red Deer/Wild Boar -> Dire Wolf Pack -> Old-Wood Leshy/Night Stalker"
	)
	_check(
		"mountain_ibex" in WildlifeEcologySim.BIOME_DEFS["highland_moor"]["herbivores"]
		and "crag_lynx" in WildlifeEcologySim.BIOME_DEFS["highland_moor"]["predators"]
		and "highland_wyvern" in WildlifeEcologySim.BIOME_DEFS["highland_moor"]["apex"],
		"04. Highland Moor food-web matches Mountain Ibex/Moor Hare -> Crag Lynx -> Highland Wyvern"
	)
	_check(
		"fen_crane" in WildlifeEcologySim.BIOME_DEFS["wetland_marsh"]["herbivores"]
		and "marsh_drake" in WildlifeEcologySim.BIOME_DEFS["wetland_marsh"]["predators"]
		and "bog_wight" in WildlifeEcologySim.BIOME_DEFS["wetland_marsh"]["apex"],
		"05. Wetland Marsh food-web matches Fen Crane/Bog Boar -> Marsh Drake -> Bog Wight"
	)
	_check(
		"snow_caribou" in WildlifeEcologySim.BIOME_DEFS["frozen_taiga"]["herbivores"]
		and "frost_bear" in WildlifeEcologySim.BIOME_DEFS["frozen_taiga"]["predators"]
		and "winter_wendigo" in WildlifeEcologySim.BIOME_DEFS["frozen_taiga"]["apex"],
		"06. Frozen Taiga food-web matches Snow Caribou/Arctic Fox -> Frost Bear -> Winter Wendigo"
	)
	_check(
		"steppe_antelope" in WildlifeEcologySim.BIOME_DEFS["arid_steppe"]["herbivores"]
		and "dune_jackal" in WildlifeEcologySim.BIOME_DEFS["arid_steppe"]["predators"]
		and "sand_basilisk" in WildlifeEcologySim.BIOME_DEFS["arid_steppe"]["apex"],
		"07. Arid Steppe food-web matches Steppe Antelope/Rock Hyrax -> Dune Jackal -> Sand Basilisk"
	)
	_check(
		"pale_moth_stag" in WildlifeEcologySim.BIOME_DEFS["dark_mire"]["herbivores"]
		and "carrion_hound" in WildlifeEcologySim.BIOME_DEFS["dark_mire"]["predators"]
		and "shadow_stalker" in WildlifeEcologySim.BIOME_DEFS["dark_mire"]["apex"],
		"08. Dark Mire food-web matches Pale Moth-Stag -> Carrion Hound -> Shadow Stalker"
	)

	# Step 30 days under calm seasonal conditions and assert conservation bounds across all 6 biomes
	sim.set_environment("autumn", "clear", "half_moon", false, 210, 4200)
	var step30 := sim.step_days(30)
	_check(bool(step30["ok"]) and sim.day == 30, "09. 30-day deterministic trophic simulation completed", "day=%d" % sim.day)
	var bounds_ok := true
	var bounds_err := ""
	for bid: String in WildlifeEcologySim.BIOME_ORDER:
		var b := sim.get_biome_state(bid)
		for k: String in ["forage_stock", "herbivore_pop", "predator_pop", "apex_pop", "road_raid_pressure"]:
			var v: Variant = b[k]
			if typeof(v) != TYPE_INT:
				bounds_ok = false
				bounds_err = "%s.%s not int" % [bid, k]
			elif int(v) < 0:
				bounds_ok = false
				bounds_err = "%s.%s negative (%d)" % [bid, k, int(v)]
		if int(b["forage_stock"]) > WildlifeEcologySim.MAX_FORAGE_MILLI or int(b["road_raid_pressure"]) > WildlifeEcologySim.MAX_PRESSURE_MILLI:
			bounds_ok = false
			bounds_err = "%s exceeded caps" % bid
	_check(bounds_ok, "10. All 6 biomes satisfy $i64 integer conservation bounds over 30 days (no NaN, no negative pops)", bounds_err)

	# ------------------------------------------------------------------
	# 2. Trophic Cascade A: Heavy Herbivore Over-Hunting -> Predator Starvation -> Road Raid Consequence
	# ------------------------------------------------------------------
	var cascade_sim := WildlifeEcologySim.new(777101, 1000)
	cascade_sim.register_hunter_slot(0, 5001, {"gore_level": "low", "colour_blind_cues": "shapes"})
	cascade_sim.set_environment("autumn", "mist", "half_moon", true, 225, 4500)
	var pre_tw := cascade_sim.get_biome_state("temperate_woodland")
	var hunt_res := cascade_sim.hunt_herbivores(0, "temperate_woodland", 52, {"species_id": "red_deer"})
	_check(bool(hunt_res["ok"]) and int(hunt_res["actual_kills"]) == 52, "11. Slot 0 heavy herbivore hunt reduces Red Deer herd cleanly", "kills=%d" % int(hunt_res["actual_kills"]))
	cascade_sim.step_days(10)
	var post_tw := cascade_sim.get_biome_state("temperate_woodland")
	_check(int(post_tw["predator_pop"]) < int(pre_tw["predator_pop"]), "12. Herbivore depletion starves Temperate Woodland Dire Wolf predators", "pre=%d post=%d" % [int(pre_tw["predator_pop"]), int(post_tw["predator_pop"])])
	_check(int(post_tw["road_raid_pressure"]) >= WildlifeEcologySim.RAID_PRESSURE_THRESHOLD_MILLI, "13. Starving predators drive road_raid_pressure above raid threshold", "pressure=%d" % int(post_tw["road_raid_pressure"]))
	var raid_evs := cascade_sim.get_consequence_events("predator_road_raid", "temperate_woodland")
	_check(not raid_evs.is_empty() and String(raid_evs[0]["rumour_text"]) != "" and String(raid_evs[0]["chronicle_channel"]) == "ecology_consequence",
		"14. Predator starvation emits structured predator_road_raid consequence for Chronicle & rumour channels",
		"count=%d" % raid_evs.size())

	# ------------------------------------------------------------------
	# 3. Trophic Cascade B: Predator Den Culling -> Herbivore Rebound -> Forage Dip
	# ------------------------------------------------------------------
	var cull_sim := WildlifeEcologySim.new(777202, 1000)
	var ctrl_sim := WildlifeEcologySim.new(777202, 1000)
	cull_sim.register_hunter_slot(0, 5001)
	cull_sim.set_environment("spring", "clear", "crescent", false, 180, 3000)
	ctrl_sim.set_environment("spring", "clear", "crescent", false, 180, 3000)
	var cull_res := cull_sim.cull_predator_den(0, "highland_moor", 12, {"species_id": "crag_lynx"})
	_check(bool(cull_res["ok"]) and int(cull_res["actual_kills"]) == 12, "15. Slot 0 culls Crag Lynx predator den in Highland Moor")
	cull_sim.step_days(16)
	ctrl_sim.step_days(16)
	var hm_culled := cull_sim.get_biome_state("highland_moor")
	var hm_ctrl := ctrl_sim.get_biome_state("highland_moor")
	_check(int(hm_culled["herbivore_pop"]) > int(hm_ctrl["herbivore_pop"]) + 8000,
		"16. Predator culling triggers strong herbivore herd rebound vs un-culled control",
		"culled=%d ctrl=%d" % [int(hm_culled["herbivore_pop"]), int(hm_ctrl["herbivore_pop"])])
	_check(int(hm_culled["forage_stock"]) < int(hm_ctrl["forage_stock"]),
		"17. Rebounding herbivores overgraze and visibly depress forage_stock",
		"culled_forage=%d ctrl_forage=%d" % [int(hm_culled["forage_stock"]), int(hm_ctrl["forage_stock"])])
	var reb_evs := cull_sim.get_consequence_events("ecological_rebound", "highland_moor")
	_check(not reb_evs.is_empty(), "18. Herbivore surge emits ecological_rebound consequence event", "count=%d" % reb_evs.size())

	# ------------------------------------------------------------------
	# 4. Deep Winter Seasonal Migration + Full-Moon Storm Nocturnal Ambush Ecology
	# ------------------------------------------------------------------
	var win_sim := WildlifeEcologySim.new(777303, 1000)
	var pre_taiga_h := int(win_sim.get_biome_state("frozen_taiga")["herbivore_pop"])
	var pre_tw_h := int(win_sim.get_biome_state("temperate_woodland")["herbivore_pop"])
	win_sim.set_environment("winter", "blizzard", "half_moon", true, 0, 12000)
	win_sim.step_days(8)
	var post_taiga := win_sim.get_biome_state("frozen_taiga")
	var post_tw_w := win_sim.get_biome_state("temperate_woodland")
	var mig_evs := win_sim.get_consequence_events("herd_migration", "frozen_taiga")
	_check(int(post_taiga["herbivore_pop"]) < pre_taiga_h and int(post_tw_w["herbivore_pop"]) > pre_tw_h and not mig_evs.is_empty(),
		"19. Deep winter migrates Frozen Taiga herds into Temperate Woodland lowland refuge & emits herd_migration",
		"taiga:%d->%d tw:%d->%d evs:%d" % [pre_taiga_h, int(post_taiga["herbivore_pop"]), pre_tw_h, int(post_tw_w["herbivore_pop"]), mig_evs.size()])

	# Lunar + Storm Ambush comparison (clear daytime vs blood_moon storm night)
	var lunar_sim := WildlifeEcologySim.new(777404, 1000)
	lunar_sim.set_environment("autumn", "clear", "crescent", false, 180, 3000)
	var day_amb := lunar_sim.compute_ambush_profile("temperate_woodland")
	var day_wight := lunar_sim.compute_ambush_profile("wetland_marsh")
	lunar_sim.set_environment("autumn", "storm", "blood_moon", true, 180, 9500)
	var blood_amb := lunar_sim.compute_ambush_profile("temperate_woodland")
	var blood_wight := lunar_sim.compute_ambush_profile("wetland_marsh")
	_check(int(blood_amb["ambush_odds_milli"]) > int(day_amb["ambush_odds_milli"]) + 350,
		"20. Blood Moon + Storm night sharply spikes nocturnal ambush odds vs clear daytime",
		"day=%d blood_storm=%d" % [int(day_amb["ambush_odds_milli"]), int(blood_amb["ambush_odds_milli"])])
	_check(int(blood_amb["territory_radius_mm"]) > int(day_amb["territory_radius_mm"]) and int(blood_wight["territory_radius_mm"]) > int(day_wight["territory_radius_mm"]) and bool(blood_amb["has_wolf_or_wight_boost"]),
		"21. Full/Blood Moon storm expands Dire Wolf & Bog Wight nocturnal territory radii",
		"wolf:%d->%d wight:%d->%d" % [int(day_amb["territory_radius_mm"]), int(blood_amb["territory_radius_mm"]), int(day_wight["territory_radius_mm"]), int(blood_wight["territory_radius_mm"])])

	# Verify blood moon storm can emit apex_awakened
	lunar_sim.step_days(12)
	var apex_evs := lunar_sim.get_consequence_events("apex_awakened")
	_check(not apex_evs.is_empty(), "22. Blood Moon storm night triggers apex_awakened consequence event", "count=%d" % apex_evs.size())

	# ------------------------------------------------------------------
	# 5. Upwind vs Crosswind vs Downwind Scent-Detection Physics ($i64 mm)
	# ------------------------------------------------------------------
	var scent_sim := WildlifeEcologySim.new(777505, 1000)
	scent_sim.set_environment("autumn", "clear", "half_moon", true, 90, 5500) # Wind blowing East (90 deg)
	var upwind := scent_sim.compute_scent_detection_mm("red_deer", 90)        # Hunter walking East -> wind blows hunter scent straight into deer!
	var crosswind := scent_sim.compute_scent_detection_mm("red_deer", 0)    # Perpendicular
	var downwind := scent_sim.compute_scent_detection_mm("red_deer", 270)   # Wind blows deer -> hunter (stealth!)
	var upwind_gale := scent_sim.compute_scent_detection_mm("red_deer", 90, -1, 90, 14000)
	_check(
		String(upwind["stance"]) == "upwind" and String(crosswind["stance"]) == "crosswind" and String(downwind["stance"]) == "downwind",
		"23. Wind-vector vs hunter-approach classifies upwind / crosswind / downwind accurately"
	)
	_check(
		int(upwind["detection_distance_mm"]) > int(crosswind["detection_distance_mm"])
		and int(crosswind["detection_distance_mm"]) > int(downwind["detection_distance_mm"])
		and int(downwind["detection_distance_mm"]) > 0
		and int(upwind_gale["detection_distance_mm"]) > int(upwind["detection_distance_mm"]),
		"24. Upwind > Crosswind > Downwind scent-detection distance ($i64 mm) & stronger wind extends upwind plume",
		"up=%d cross=%d down=%d gale=%d" % [
			int(upwind["detection_distance_mm"]), int(crosswind["detection_distance_mm"]),
			int(downwind["detection_distance_mm"]), int(upwind_gale["detection_distance_mm"]),
		]
	)

	# ------------------------------------------------------------------
	# 6. `dark_mire` Apex Suppression when `content.dark_places = 0`
	# ------------------------------------------------------------------
	var dark_off := WildlifeEcologySim.new(777606, 0)
	var dm_init := dark_off.get_biome_state("dark_mire")
	dark_off.set_environment("autumn", "storm", "blood_moon", true, 180, 9000)
	dark_off.step_days(15)
	var dm_after := dark_off.get_biome_state("dark_mire")
	var dm_amb_off := dark_off.compute_ambush_profile("dark_mire")
	var dm_apex_evs := dark_off.get_consequence_events("apex_awakened", "dark_mire")
	_check(
		int(dm_init["apex_pop"]) == 0 and int(dm_after["apex_pop"]) == 0
		and bool(dm_amb_off["apex_suppressed"])
		and not ("shadow_stalker" in (dm_amb_off["active_species"] as Array))
		and dm_apex_evs.is_empty(),
		"25. content.dark_places=0 suppresses Dark Mire Shadow Stalker apex population, ambush & awakening"
	)
	dark_off.set_content_dark_places(1000)
	var dm_amb_on := dark_off.compute_ambush_profile("dark_mire")
	_check(
		int(dark_off.get_biome_state("dark_mire")["apex_pop"]) > 0
		and not bool(dm_amb_on["apex_suppressed"])
		and int(dm_amb_on["ambush_odds_milli"]) > int(dm_amb_off["ambush_odds_milli"]),
		"26. Enabling content.dark_places=1000 restores Dark Mire Shadow Stalker apex & ambush pressure"
	)

	# ------------------------------------------------------------------
	# 7. Spoor Trails, Freshness Decay, G-33 Colour-Blind Shape Glyphs & Gore Filter
	# ------------------------------------------------------------------
	var spoor_sim := WildlifeEcologySim.new(777707, 1000)
	spoor_sim.register_hunter_slot(0, 6001, {"gore_level": "full", "colour_blind_cues": "shapes"})
	spoor_sim.register_hunter_slot(1, 6002, {"gore_level": "off", "colour_blind_cues": "deuteranopia"})

	var expected_glyphs := {
		"hoofprint": "chevron_hoof",
		"claw_bark": "triple_slash",
		"torn_fur": "tuft_diamond",
		"scat_sign": "ring_scat",
		"blood_trail": "droplet_triangle",
		"arcane_scorch": "star_scorch",
	}
	var seen_glyphs: Dictionary = {}
	var glyph_match := true
	var spawned_ids: Array[int] = []
	for kind: String in WildlifeEcologySim.SPOOR_KINDS:
		var tr := spoor_sim.spawn_spoor_trail(0, "temperate_woodland", "dire_wolf_pack", kind)
		spawned_ids.append(int(tr["trail_id"]))
		var g := String(tr["shape_glyph"])
		seen_glyphs[g] = true
		if g != String(expected_glyphs[kind]) or not bool(tr["colour_blind_active"]):
			glyph_match = false
	_check(glyph_match and seen_glyphs.size() == 6,
		"27. All 6 spoor types emit distinct G-33 colour-blind-safe shape glyphs",
		"unique=%d" % seen_glyphs.size())

	# Freshness decay: storm decays faster than clear skies
	var clear_tr := spoor_sim.spawn_spoor_trail(0, "temperate_woodland", "red_deer", "hoofprint", {"freshness_milli": 1000})
	spoor_sim.set_environment("autumn", "clear", "half_moon", false, 90, 2000)
	spoor_sim.decay_spoor_hours(6)
	var after_clear := spoor_sim.inspect_spoor_for_slot(0, int(clear_tr["trail_id"]))
	var drop_clear := 1000 - int(after_clear["freshness_milli"])

	var storm_tr := spoor_sim.spawn_spoor_trail(0, "temperate_woodland", "red_deer", "hoofprint", {"freshness_milli": 1000})
	spoor_sim.set_environment("autumn", "storm", "half_moon", true, 90, 12000)
	spoor_sim.decay_spoor_hours(6)
	var after_storm := spoor_sim.inspect_spoor_for_slot(0, int(storm_tr["trail_id"]))
	var drop_storm := 1000 - int(after_storm["freshness_milli"])
	_check(drop_clear > 0 and drop_storm > drop_clear * 2,
		"28. Spoor freshness decays deterministically over hours & washes away >2x faster in storms",
		"clear_drop=%d storm_drop=%d" % [drop_clear, drop_storm])

	# Gore filter: gore_level="off" cleanly remaps blood_trail -> crushed_fern!
	var s1_blood := spoor_sim.spawn_spoor_trail(1, "temperate_woodland", "red_deer", "blood_trail")
	var s1_hunt := spoor_sim.hunt_herbivores(1, "temperate_woodland", 2, {"species_id": "red_deer"})
	var s1_hunt_spoor: Dictionary = s1_hunt["spoor_trail"]
	var s1_trails := spoor_sim.get_slot_spoor_trails(1)
	var any_blood_leaked := false
	for t_rec: Dictionary in s1_trails:
		if String(t_rec["kind"]) == "blood_trail" or String(t_rec["label"]).to_lower().find("blood") >= 0:
			any_blood_leaked = true
	_check(
		String(s1_blood["kind"]) == "crushed_fern"
		and bool(s1_blood["gore_remapped"])
		and String(s1_hunt_spoor["kind"]) == "crushed_fern"
		and not any_blood_leaked,
		"29. gore_level='off' cleanly remaps blood_trail -> crushed_fern with zero blood leaks"
	)

	# ------------------------------------------------------------------
	# 8. 100% Verified Audio Catalog Audit (`res://audio/sounds.json` + on-disk MP3s)
	# ------------------------------------------------------------------
	var audio_audit := sim.verify_audio_catalog("res://audio/sounds.json")
	_check(
		bool(audio_audit["ok"])
		and int(audio_audit["ecology_cues_checked"]) >= 20
		and (audio_audit["missing_in_json"] as Array).is_empty()
		and (audio_audit["missing_on_disk"] as Array).is_empty(),
		"30. 100% of biome ambience, actor hurt/death & spoor audio cues verified in sounds.json & on-disk MP3s",
		"checked=%d catalog=%d miss_json=%s miss_disk=%s" % [
			int(audio_audit["ecology_cues_checked"]), int(audio_audit["catalog_total_assets"]),
			str(audio_audit["missing_in_json"]), str(audio_audit["missing_on_disk"]),
		]
	)

	# ------------------------------------------------------------------
	# 9. Multi-Slot `PlayerSlots` Isolation (Slot 0 vs Slot 1 Zero Bleed!)
	# ------------------------------------------------------------------
	var iso_slots := PlayerSlots.new()
	iso_slots.join(8801, 0, 0)
	iso_slots.join(8802, 0, 1)
	var iso_sim := WildlifeEcologySim.new(991122, 1000, iso_slots)
	iso_sim.set_slot_prefs(0, {"gore_level": "full", "colour_blind_cues": "shapes"})
	iso_sim.set_slot_prefs(1, {"gore_level": "off", "colour_blind_cues": "tritanopia"})

	iso_sim.hunt_herbivores(0, "temperate_woodland", 4, {"species_id": "red_deer"})
	iso_sim.cull_predator_den(1, "frozen_taiga", 3, {"species_id": "frost_bear"})
	var s0_t := iso_sim.spawn_spoor_trail(0, "temperate_woodland", "dire_wolf_pack", "claw_bark")
	var s1_t := iso_sim.spawn_spoor_trail(1, "frozen_taiga", "snow_caribou", "hoofprint")

	var l0 := iso_sim.get_slot_ledger(0)
	var l1 := iso_sim.get_slot_ledger(1)
	var cross_inspect := iso_sim.inspect_spoor_for_slot(0, int(s1_t["trail_id"]))
	_check(
		int((l0["kills_by_tier"] as Dictionary)["herbivore"]) == 4
		and int((l0["kills_by_tier"] as Dictionary)["predator"]) == 0
		and int((l1["kills_by_tier"] as Dictionary)["predator"]) == 3
		and int((l1["kills_by_tier"] as Dictionary)["herbivore"]) == 0
		and not bool(cross_inspect["ok"])
		and int(s0_t["owner_slot"]) == 0 and int(s1_t["owner_slot"]) == 1,
		"31. Multi-slot PlayerSlots isolation: Slot 0 & Slot 1 maintain independent kills, trails & prefs (zero bleed)"
	)

	# ------------------------------------------------------------------
	# 10. Lossless `$i64` Persistence Round-Trip & Bit-Identical `ECOLOGY_DIGEST`
	# ------------------------------------------------------------------
	iso_sim.step_days(12)
	var digest_before := iso_sim.state_digest()
	var exported := iso_sim.export_state_dict()
	var canon_json := RealmRng.canonical_json(exported, false)
	var parsed_res := RealmRng.parse_json_safe(canon_json)
	_check(bool(parsed_res["ok"]) and canon_json.find("$i64") >= 0,
		"32. export_state_dict() produces canonical RFC-8259 JSON with explicit $i64 tags")

	var restored := WildlifeEcologySim.new(1, 0)
	restored.import_state_dict(exported)
	var digest_after := restored.state_digest()
	_check(digest_before == digest_after and digest_before.length() == 64,
		"33. Lossless export_state_dict() / import_state_dict() produces bit-identical SHA-256 ECOLOGY_DIGEST",
		"before=%s after=%s" % [digest_before.substr(0, 12), digest_after.substr(0, 12)])

	# Also verify identical future evolution after restore!
	iso_sim.step_days(10)
	restored.step_days(10)
	var final_digest := iso_sim.state_digest()
	_check(final_digest == restored.state_digest(),
		"34. Restored simulator produces bit-identical ECOLOGY_DIGEST across 10 subsequent stepped days")

	# ------------------------------------------------------------------
	# 11. 3D `EcologyWoodlandBuilder` Build, 0 Floating Voxels & 0 Orphan Node Teardown
	# ------------------------------------------------------------------
	await process_frame
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var builder := EcologyWoodlandBuilder.new()
	root.add_child(builder)
	var build_res := builder.build_glade({"gore_level": "off", "wind_dir_deg": 225}, {"seed": 20261213})
	_check(
		bool(build_res["ok"])
		and int(build_res["chunk_meshes"]) > 0
		and int(build_res["deer_count"]) == 3
		and int(build_res["wolf_count"]) == 3
		and int(build_res["spoor_markers"]) == 6
		and int(build_res["palette_entries"]) < 255,
		"35. EcologyWoodlandBuilder instantiates & builds glade, watch-blind, deer herd, wolf pack & spoor markers",
		"chunks=%d pal=%d" % [int(build_res.get("chunk_meshes", 0)), int(build_res.get("palette_entries", 0))]
	)
	_check(int(build_res["rig_floating_voxels"]) == 0,
		"36. Articulated Red Stag, Doe & Dire Wolf 1/32m voxel rigs have ZERO floating voxels",
		"floating=%d" % int(build_res["rig_floating_voxels"]))

	builder.queue_free()
	await process_frame
	await process_frame
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_after <= orphans_before,
		"37. EcologyWoodlandBuilder queue_free() teardown leaks ZERO orphan nodes",
		"before=%d after=%d" % [orphans_before, orphans_after])

	print("------------------------------------------------------------")
	print("ECOLOGY_DIGEST=%s" % final_digest)
	print("WILDLIFE ECOLOGY SUITE: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		for fm: String in _failures:
			print("  FAILURE: %s" % fm)
	quit(0 if _failed == 0 else 1)
