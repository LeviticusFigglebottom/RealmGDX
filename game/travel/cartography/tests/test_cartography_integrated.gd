extends SceneTree
## Integrated Headless Gate Suite for Fog-of-War Exploration, Surveyor's Compass, Custom Map Pins,
## Landmark Sketching & Trade-Map Selling (`game/travel/cartography/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://travel/cartography/tests/test_cartography_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 7171717171717171  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX CARTOGRAPHY, FOG-OF-WAR, SURVEYOR'S COMPASS & TRADE-MAP FOLIOS GATE SUITE ===")

	CartographySim.ensure_commands_registered()

	_gate_c1_commands_and_8_voxel_dioramas()
	_gate_c2_chronicle_world_and_sight_radius_physics()
	_gate_c3_discovery_codex_notice_pins_compass_and_sketching()
	_gate_c4_2p_isolation_chart_sharing_and_trade_map_folios()
	_gate_c5_fog_map_render_hash_and_format3_save_roundtrip()
	_gate_c6_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== CARTOGRAPHY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 94) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 2)
	return ch


# ==============================================================================
# Gate C1: CommandOps + Both Voxel Surveyor Dioramas x 4 Cardinal Facings (8 Builds)
# ==============================================================================

func _gate_c1_commands_and_8_voxel_dioramas() -> void:
	print("\n[Gate C1] Slot-Scoped CommandOps & 2 Cartography Voxel Dioramas x 4 Cardinal Facings (8 Builds)")
	var core_ok := true
	for row: Array in CartographySim.CORE_CARTOGRAPHY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			core_ok = false
	var remove_ok := CommandOps.has(&"carto_remove_pin")
	var bad_args := CommandOps.check_args(&"carto_place_pin", {"x": 10, "z": 10})
	_check(core_ok and remove_ok and CartographySim.CORE_CARTOGRAPHY_COMMANDS.size() == 5 and bad_args != "",
		"C1.1: All 5 core Cartography CommandOps (+ carto_remove_pin) registered & schema validated",
		"core=%d remove=%s missing_arg_err=%s" % [CartographySim.CORE_CARTOGRAPHY_COMMANDS.size(), str(remove_ok), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in CartographerVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = CartographerVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := CartographerVoxelBuilder.plan_for({"assembly_id": aid, "seed": 5200 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], CartographerVoxelBuilder.GROUND_PAD_DEPTH)
			var res := CartographerVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := CartographerVoxelBuilder.plan_for({"assembly_id": aid, "seed": 5200 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], CartographerVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := CartographerVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], CartographerVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := CartographerVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "C1 4-way %-28s" % aid,
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 8 and max_pal < 255 and cloth_all_ok,
		"C1.4: All 8 cartography diorama builds verified — palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying cloth violation MUST be caught!
	var nc_p := CartographerVoxelBuilder.plan_for({"assembly_id": &"surveyors_watch_cairn", "seed": 5299})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], CartographerVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := CartographerVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var brass_id: int = pal.groups[&"brass"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 58, nc_o.y + 82, nc_o.z + 52, brass_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "C1.5 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 20, brass_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "C1.6 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"carto_pennon_crimson"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.55  # Inject forbidden cloth sway!
	var cloth_neg := CartographerVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"C1.7 NegControl: injected swaying cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ==============================================================================
# Gate C2: Live Chronicle World Binding + Fog-of-War Sight Radius Physics
# ==============================================================================

func _gate_c2_chronicle_world_and_sight_radius_physics() -> void:
	print("\n[Gate C2] Live Chronicle + 37 Biomes + 88 POIs & Sight Radius Physics (Hilltop +60% vs Fog/Blizzard -50%)")
	var ch := _make_live_chronicle(94)
	var atlas := FactionTerritoryAtlas.new()
	atlas.sync_from_chronicle(ch)
	var poi_reg := PoiRegistry.new(WORLD_SEED, 1440, true)

	var sim := CartographySim.new(WORLD_SEED, 1440, 312)
	var sync_res := sim.sync_from_chronicle(ch, {}, atlas, poi_reg)

	_check(bool(sync_res["ok"]) and bool(sync_res["chronicle_bound"]) \
			and int(sync_res["total_cells"]) == 4096 \
			and int(sync_res["biomes_catalog_count"]) == _biome_n() \
			and int(sync_res["pois_catalog_count"]) == 88 \
			and int(sync_res["settlement_count"]) >= 4 \
			and int(sync_res["landmark_count"]) >= 16,
		"C2.1: Bound live Chronicle + 37 BiomeLoader biomes + 88 PoiRegistry POIs + FactionTerritoryAtlas onto 64x64 grid",
		"cells=%d biomes=%d pois=%d towns=%d landmarks=%d" % [
			int(sync_res["total_cells"]), int(sync_res["biomes_catalog_count"]),
			int(sync_res["pois_catalog_count"]), int(sync_res["settlement_count"]),
			int(sync_res["landmark_count"])])

	# Compare sight radius physics across 4 isolated slots standing at Watchtower/Hilltop vs Valley under WeatherClimateSim!
	var wsim := WeatherClimateSim.new(WORLD_SEED, "alpine", 720, true)
	var pts := sim.find_vantage_and_valley_coords()
	var pt_hi: Vector2i = pts["vantage"]
	var pt_lo: Vector2i = pts["valley"]

	sim.join_slot(0, 81001, "Scout_Clear_Hilltop")
	sim.join_slot(1, 81002, "Scout_Clear_Valley")
	sim.join_slot(2, 81003, "Scout_Fog_Valley")
	sim.join_slot(3, 81004, "Scout_Blizzard_Valley")

	# Clear sky (100% visibility)
	wsim.set_weather_override("clear", "Summer", 13)
	sim.sync_from_weather(wsim)
	var r_hi := sim.submit_command(0, &"carto_explore_step", {"x": pt_hi.x, "z": pt_hi.y})
	var r_lo := sim.submit_command(1, &"carto_explore_step", {"x": pt_lo.x, "z": pt_lo.y})

	# Live WeatherClimateSim Dense Fog (-50% sight radius!)
	wsim.set_weather_override("fog", "Autumn", 7)
	sim.sync_from_weather(wsim)
	var r_fog := sim.submit_command(2, &"carto_explore_step", {"x": pt_lo.x, "z": pt_lo.y})

	# Live WeatherClimateSim Alpine Blizzard (-50% sight radius!)
	wsim.set_weather_override("blizzard", "Winter", 15)
	sim.sync_from_weather(wsim)
	var r_bliz := sim.submit_command(3, &"carto_explore_step", {"x": pt_lo.x, "z": pt_lo.y})

	var rad_hi := int((r_hi["sight"] as Dictionary)["sight_radius_tenths"])
	var rad_lo := int((r_lo["sight"] as Dictionary)["sight_radius_tenths"])
	var rad_fog := int((r_fog["sight"] as Dictionary)["sight_radius_tenths"])
	var rad_bliz := int((r_bliz["sight"] as Dictionary)["sight_radius_tenths"])
	var cells_hi := int(r_hi["newly_charted"])
	var cells_lo := int(r_lo["newly_charted"])
	var cells_fog := int(r_fog["newly_charted"])
	var cells_bliz := int(r_bliz["newly_charted"])
	var rum_hi := int(r_hi["newly_rumored"])

	var phys_ok := rad_hi == 80 and rad_lo == 50 and rad_fog == 25 and rad_bliz == 25 \
		and cells_hi > cells_lo and cells_lo > cells_fog and cells_lo > cells_bliz \
		and cells_hi >= cells_fog * 5 and rum_hi > 0
	_check(phys_ok,
		"C2.2: Sight radius physics — Clear Watchtower (+60%%, r=8.0) > Clear Valley (r=5.0) > Fog/Blizzard (-50%%, r=2.5)",
		"hi=%d cells(r=%d) lo=%d cells(r=%d) fog=%d(r=%d) bliz=%d(r=%d) rumored=%d" % [
			cells_hi, rad_hi, cells_lo, rad_lo, cells_fog, rad_fog, cells_bliz, rad_bliz, rum_hi])

	# Verify stepping back in fog NEVER downgrades previously CHARTED tiles to RUMORED or UNEXPLORED!
	var before_charted_0 := int(sim.get_slot_state(0)["charted_cells"])
	sim.submit_command(0, &"carto_explore_step", {"x": pt_hi.x, "z": pt_hi.y})
	var after_charted_0 := int(sim.get_slot_state(0)["charted_cells"])
	_check(after_charted_0 == before_charted_0 and sim.get_fog_cell(0, pt_hi.x, pt_hi.y) == CartographySim.FOG_CHARTED,
		"C2.3: Fog-of-War monotonicity — revisiting in blizzard never erases previously CHARTED cells",
		"before=%d after=%d" % [before_charted_0, after_charted_0])

	_digest_parts.append(["c2_physics", cells_hi, cells_lo, cells_fog, cells_bliz, rum_hi])


# ==============================================================================
# Gate C3: Discovery -> NoticeFeed + WorldCodexModel, Pins, Compass & Sketching
# ==============================================================================

func _gate_c3_discovery_codex_notice_pins_compass_and_sketching() -> void:
	print("\n[Gate C3] Landmark/Biome Discovery -> NoticeFeed + WorldCodexModel, Custom Pins, Compass & Sketching")
	var ch := _make_live_chronicle(94)
	var codex := WorldCodexModel.new(WORLD_SEED, ch, true)
	var nf := NoticeFeed.new(true)

	var sim := CartographySim.new(WORLD_SEED + 3, 2880, 314)
	sim.attach_codex(codex)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 82001, "Surveyor_Alden", 200, "hearthfolk")

	# Pick first landmark & first settlement; confirm undiscovered in Codex BEFORE exploration!
	var lm_ids := CartographySim._sorted_int_keys(sim.landmarks)
	var lm0: Dictionary = sim.landmarks[lm_ids[0]]
	var lm_far: Dictionary = sim.landmarks[lm_ids[-1]]
	var codex_poi_id := String(lm0["codex_entry_id"])
	var codex_bio_id := "biome:" + String(lm0["biome_id"])
	var pre_poi := codex.is_discovered(0, codex_poi_id)
	var pre_bio := codex.is_discovered(0, codex_bio_id)

	# Negative Control: sketching an UNCHARTED landmark MUST fail cleanly!
	var nc_sketch := sim.submit_command(0, &"carto_sketch_landmark", {"landmark_id": int(lm0["landmark_id"])})

	# Step directly onto lm0 -> unveils landmark, biome & unlocks WorldCodexModel + emits NoticeFeed toast!
	var step0 := sim.submit_command(0, &"carto_explore_step", {"x": int(lm0["gx"]), "z": int(lm0["gz"])})
	# Also step onto first settlement to unveil settlement + sovereign heraldry!
	var setl_ids := CartographySim._sorted_int_keys(sim.settlements)
	var st0: Dictionary = sim.settlements[setl_ids[0]]
	sim.submit_command(0, &"carto_explore_step", {"x": int(st0["gx"]), "z": int(st0["gz"])})

	var post_poi := codex.is_discovered(0, codex_poi_id)
	var post_bio := codex.is_discovered(0, codex_bio_id)
	var toasts := nf.get_toasts(0)
	var codex_comp := codex.get_completion_summary(0)

	_check((not pre_poi) and (not pre_bio) and post_poi and post_bio \
			and (not toasts.is_empty()) and int(codex_comp["discovered_total"]) >= 2 \
			and String(nc_sketch.get("error", "")) == "landmark_not_charted",
		"C3.1: Exploring uncharted landmark/biome/town auto-unlocks WorldCodexModel + fires NoticeFeed; uncharted sketch rejected",
		"codex_unlocked=%d toasts=%d poi=%s->%s bio=%s->%s err=%s" % [
			int(codex_comp["discovered_total"]), toasts.size(), str(pre_poi), str(post_poi),
			str(pre_bio), str(post_bio), String(nc_sketch.get("error", ""))])

	# Sketch charted landmark lm0 -> succeeds with $i64 sketch_id; duplicate sketch cleanly rejected!
	var sk_ok := sim.submit_command(0, &"carto_sketch_landmark", {"landmark_id": int(lm0["landmark_id"])})
	var sk_dup := sim.submit_command(0, &"carto_sketch_landmark", {"landmark_id": int(lm0["landmark_id"])})
	_check(bool(sk_ok["ok"]) and int(sk_ok["sketch_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and String(sk_dup.get("error", "")) == "landmark_already_sketched",
		"C3.2: carto_sketch_landmark mints $i64 field sketch & rejects duplicate sketch",
		"sketch_id=%s dup_err=%s" % [RealmRng.to_hex64(int(sk_ok["sketch_id"])), String(sk_dup.get("error", ""))])

	# Custom Map Pins: drop all 5 pin types (`danger`, `resource`, `shelter`, `treasure`, `quest`) + remove 1 + negative controls!
	var placed_ids: Array[int] = []
	var pin_specs := [
		[14, 18, "danger",   "Wyvern Crag"],
		[24, 28, "resource", "Bog Iron Seam"],
		[30, 22, "shelter",  "Dry Stone Hut"],
		[38, 30, "treasure", "Sunken Coffer"],
		[44, 24, "quest",    "Old Herald Camp"],
	]
	for ps: Array in pin_specs:
		var pr := sim.submit_command(0, &"carto_place_pin", {
			"x": int(ps[0]), "z": int(ps[1]), "pin_type": String(ps[2]), "label": String(ps[3]),
		})
		if bool(pr.get("ok", false)):
			placed_ids.append(int(pr["pin_id"]))

	var nc_pin_type := sim.submit_command(0, &"carto_place_pin", {"x": 10, "z": 10, "pin_type": "ufo", "label": "Bad"})
	var nc_pin_oob := sim.submit_command(0, &"carto_place_pin", {"x": 99, "z": 10, "pin_type": "danger", "label": "OOB"})
	var nc_pin_lbl := sim.submit_command(0, &"carto_place_pin", {"x": 10, "z": 10, "pin_type": "danger", "label": "   "})
	var rem_ok := sim.submit_command(0, &"carto_remove_pin", {"pin_id": placed_ids[2]})
	var rem_miss := sim.submit_command(0, &"carto_remove_pin", {"pin_id": placed_ids[2]})

	_check(placed_ids.size() == 5 and sim.list_pins(0).size() == 4 \
			and bool(rem_ok["ok"]) and String(rem_miss.get("error", "")) == "pin_not_found" \
			and String(nc_pin_type.get("error", "")).begins_with("invalid_pin_type") \
			and String(nc_pin_oob.get("error", "")) == "coordinates_out_of_bounds" \
			and String(nc_pin_lbl.get("error", "")) == "empty_pin_label",
		"C3.3: All 5 custom pin types placed, pin removal works & invalid type/OOB/blank-label rejected",
		"placed=%d remaining=%d" % [placed_ids.size(), sim.list_pins(0).size()])

	# Surveyor's Compass exact pure-integer bearing & distance telemetry!
	sim.submit_command(0, &"carto_explore_step", {"x": 32, "z": 32})
	var c_n := sim.query_compass(0, 32, 22, "North Peak")
	var c_e := sim.query_compass(0, 42, 32, "East Ridge")
	var c_s := sim.query_compass(0, 32, 42, "South Ford")
	var c_w := sim.query_compass(0, 22, 32, "West Moor")
	var c_ne := sim.query_compass(0, 42, 22, "NE Tower")
	var c_pin := sim.query_compass_to_pin(0, placed_ids[0])
	var compass_ok := int(c_n["bearing_deg"]) == 0 and String(c_n["cardinal"]) == "N" and int(c_n["distance_m"]) == 640 \
		and int(c_e["bearing_deg"]) == 90 and String(c_e["cardinal"]) == "E" \
		and int(c_s["bearing_deg"]) == 180 and String(c_s["cardinal"]) == "S" \
		and int(c_w["bearing_deg"]) == 270 and String(c_w["cardinal"]) == "W" \
		and int(c_ne["bearing_deg"]) == 45 and String(c_ne["cardinal"]) == "NE" \
		and bool(c_pin["ok"]) and String(c_pin["pin_type"]) == "danger"
	_check(compass_ok,
		"C3.4: Surveyor's Compass fixed-point bearing & distance exact across N/E/S/W/NE + custom pin telemetry",
		"N=%d(%s,%dm) E=%d(%s) S=%d(%s) W=%d(%s) NE=%d(%s) far_lm=%s" % [
			int(c_n["bearing_deg"]), String(c_n["cardinal"]), int(c_n["distance_m"]),
			int(c_e["bearing_deg"]), String(c_e["cardinal"]),
			int(c_s["bearing_deg"]), String(c_s["cardinal"]),
			int(c_w["bearing_deg"]), String(c_w["cardinal"]),
			int(c_ne["bearing_deg"]), String(c_ne["cardinal"]),
			String(lm_far["name"])])

	_digest_parts.append(["c3_codex_pins_compass", int(codex_comp["discovered_total"]), placed_ids.size(), int(c_ne["bearing_deg"]), int(c_pin["distance_m"])])


# ==============================================================================
# Gate C4: 2-Player Isolation, Co-op Chart Sharing & Trade-Map Folios in ItemLedger
# ==============================================================================

func _gate_c4_2p_isolation_chart_sharing_and_trade_map_folios() -> void:
	print("\n[Gate C4] 2-Player Fog/Pin Isolation, Co-op Chart Sharing (0 -> 1) & $i64 Trade-Map Folios in ItemLedger")
	var ch := _make_live_chronicle(94)
	var codex := WorldCodexModel.new(WORLD_SEED, ch, true)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 11, 315, 4320)
	ledger.join_player(0, 83001, "Cartographer_Sera", "Harrow Ford", "imperial", 200)
	ledger.join_player(1, 83002, "Wayfarer_Bram", "Harrow Ford", "hearthfolk", 200)
	ledger.join_player(2, 83003, "Novice_Pip", "Harrow Ford", "hearthfolk", 50)

	var sim := CartographySim.new(WORLD_SEED + 11, 4320, 315)
	sim.attach_codex(codex)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 83001, "Cartographer_Sera", 200, "imperial")
	sim.join_slot(1, 83002, "Wayfarer_Bram", 200, "hearthfolk")
	sim.join_slot(2, 83003, "Novice_Pip", 50, "hearthfolk")

	# Slot 0 explores Northwest quadrant thoroughly & places private pins + sketches landmarks!
	for pt: Array in [[14, 14], [22, 16], [16, 24], [24, 24], [20, 30]]:
		sim.submit_command(0, &"carto_explore_step", {"x": int(pt[0]), "z": int(pt[1])})
	var p0_res := sim.submit_command(0, &"carto_place_pin", {"x": 15, "z": 15, "pin_type": "treasure", "label": "Sera's Cache"})
	var s0_sketched := 0
	for lid: int in CartographySim._sorted_int_keys(sim.landmarks):
		var lm: Dictionary = sim.landmarks[lid]
		if sim.get_fog_cell(0, int(lm["gx"]), int(lm["gz"])) == CartographySim.FOG_CHARTED:
			if bool(sim.submit_command(0, &"carto_sketch_landmark", {"landmark_id": lid})["ok"]):
				s0_sketched += 1

	# Slot 1 explores Southeast quadrant independently & drops its OWN private pins!
	for pt: Array in [[44, 44], [50, 48], [46, 52]]:
		sim.submit_command(1, &"carto_explore_step", {"x": int(pt[0]), "z": int(pt[1])})
	var p1_a := sim.submit_command(1, &"carto_place_pin", {"x": 45, "z": 45, "pin_type": "shelter", "label": "Bram's Hearth"})
	var p1_b := sim.submit_command(1, &"carto_place_pin", {"x": 50, "z": 49, "pin_type": "danger", "label": "Briar Ambush"})

	# Verify strict 2P isolation BEFORE sharing!
	var s0_fog: PackedByteArray = sim.get_slot_state(0)["fog_grid"]
	var s1_fog_pre: PackedByteArray = sim.get_slot_state(1)["fog_grid"]
	var expected_union := 0
	for i in CartographySim.TOTAL_CELLS:
		if int(s0_fog[i]) == CartographySim.FOG_CHARTED or int(s1_fog_pre[i]) == CartographySim.FOG_CHARTED:
			expected_union += 1

	var isolated_pre := sim.get_fog_cell(1, 14, 14) == CartographySim.FOG_UNEXPLORED \
		and sim.get_fog_cell(0, 44, 44) == CartographySim.FOG_UNEXPLORED \
		and sim.list_pins(0).size() == 1 and sim.list_pins(1).size() == 2

	# Co-op Share Charts (0 -> 1) + Negative Control self-share!
	var nc_self := sim.submit_command(0, &"carto_share_charts", {"to_slot": 0})
	var s0_hash_before := RealmRng.hash_variant(sim.get_slot_state(0)["pins"])
	var share_res := sim.submit_command(0, &"carto_share_charts", {"to_slot": 1})
	var s1_after := sim.get_slot_state(1)
	var s1_pins_after := sim.list_pins(1)
	var s1_private_preserved := s1_pins_after.size() == 2 \
		and int(s1_pins_after[0]["pin_id"]) == int(p1_a["pin_id"]) \
		and int(s1_pins_after[1]["pin_id"]) == int(p1_b["pin_id"]) \
		and sim.get_fog_cell(1, 44, 44) == CartographySim.FOG_CHARTED \
		and sim.get_fog_cell(1, 14, 14) == CartographySim.FOG_CHARTED \
		and int(s1_after["charted_cells"]) == expected_union \
		and RealmRng.hash_variant(sim.get_slot_state(0)["pins"]) == s0_hash_before

	_check(isolated_pre and bool(share_res["ok"]) and s1_private_preserved \
			and String(nc_self.get("error", "")) == "cannot_share_with_self" \
			and bool(p0_res["ok"]),
		"C4.1: 2P isolated bitmaps/pins verified; carto_share_charts(0->1) exact union merge preserves Slot 1 private pins",
		"s0=%d s1_union=%d (expected=%d) s1_pins=%d" % [
			int(sim.get_slot_state(0)["charted_cells"]), int(s1_after["charted_cells"]), expected_union, s1_pins_after.size()])

	# Negative Control: Slot 2 (blank / < 5% coverage!) MUST be rejected with `insufficient_chart_coverage`!
	var nc_blank := sim.submit_command(2, &"carto_bind_trade_map", {"region_title": "Empty Parchment"}, ledger)
	sim.set_weather_condition("fog")
	sim.submit_command(2, &"carto_explore_step", {"x": 32, "z": 32})  # ~21 cells = 0.51% < 5.00%
	var nc_tiny := sim.submit_command(2, &"carto_bind_trade_map", {"region_title": "Tiny Fog Patch"}, ledger)
	_check((not bool(nc_blank["ok"])) and String(nc_blank.get("error", "")) == "insufficient_chart_coverage" \
			and (not bool(nc_tiny["ok"])) and String(nc_tiny.get("error", "")) == "insufficient_chart_coverage" \
			and ledger.list_items(2).is_empty(),
		"C4.2 NegControl: Blank & <5%% fog maps cleanly rejected with `insufficient_chart_coverage`",
		"blank_cov=%d bps tiny_cov=%d bps err=%s" % [
			int(nc_blank["coverage_bps"]), int(nc_tiny["coverage_bps"]), String(nc_tiny["error"])])

	# Bind Trade-Map Folios on Slot 0 vs higher-coverage merged Slot 1 (after sketching 2 landmarks on Slot 1 too!)
	sim.set_weather_condition("clear")
	var s1_sketched := 0
	for lid: int in CartographySim._sorted_int_keys(sim.landmarks):
		var lm: Dictionary = sim.landmarks[lid]
		if sim.get_fog_cell(1, int(lm["gx"]), int(lm["gz"])) == CartographySim.FOG_CHARTED:
			if bool(sim.submit_command(1, &"carto_sketch_landmark", {"landmark_id": lid})["ok"]):
				s1_sketched += 1
				if s1_sketched >= s0_sketched + 2:
					break

	var f0 := sim.submit_command(0, &"carto_bind_trade_map", {"region_title": "Northwest Marches"}, ledger)
	var f1 := sim.submit_command(1, &"carto_bind_trade_map", {"region_title": "Grand Union Atlas"}, ledger)
	var liid0 := int(f0.get("ledger_item_id", 0))
	var liid1 := int(f1.get("ledger_item_id", 0))
	var item0: ItemModel = ledger.get_item(0, liid0)
	var item1: ItemModel = ledger.get_item(1, liid1)

	var folios_ok := bool(f0["ok"]) and bool(f1["ok"]) \
		and item0 != null and item1 != null \
		and liid0 > RealmRng.MAX_JSON_SAFE_INT and liid1 > RealmRng.MAX_JSON_SAFE_INT \
		and item0.promoted and item1.promoted \
		and int(f1["value_cp"]) > int(f0["value_cp"])

	# Sell Slot 0's bound folio & verify coin credit + anti-double-sale guard!
	var c0_before := int(ledger.slot_state(0)["coin"])
	var sell0 := sim.sell_trade_map(0, int(f0["folio_id"]), ledger)
	var sell0_dup := sim.sell_trade_map(0, int(f0["folio_id"]), ledger)
	var sell_ok := bool(sell0["ok"]) and int(ledger.slot_state(0)["coin"]) == c0_before + int(f0["value_cp"]) \
		and String(sell0_dup.get("error", "")) == "folio_already_sold"

	_check(folios_ok and sell_ok,
		"C4.3: carto_bind_trade_map mints promoted $i64 Folios into ItemLedger scaled by coverage+sketches & sells cleanly",
		"f0=%d cp (sk=%d) < f1=%d cp (sk=%d) sold=+%d cp dup=%s" % [
			int(f0["value_cp"]), s0_sketched, int(f1["value_cp"]), s1_sketched,
			int(sell0.get("coin_paid_cp", 0)), String(sell0_dup.get("error", ""))])

	_digest_parts.append([
		"c4_trade_folios",
		expected_union,
		int(f0["value_cp"]),
		int(f1["value_cp"]),
		RealmRng.to_hex64(liid0),
		RealmRng.to_hex64(liid1),
	])


# ==============================================================================
# Gate C5: Deterministic render_fog_map_image SHA-256 + Format-3 .rlmsav Round-Trip
# ==============================================================================

func _gate_c5_fog_map_render_hash_and_format3_save_roundtrip() -> void:
	print("\n[Gate C5] Deterministic render_fog_map_image SHA-256 & Format-3 .rlmsav Lossless $i64 Round-Trip")
	var ch := _make_live_chronicle(94)
	var ledger := ItemLedger.new(null, WORLD_SEED + 23, 316, 5760)
	ledger.join_player(0, 84001, "Surveyor_0", "Harrow Ford", "imperial", 300)
	ledger.join_player(1, 84002, "Surveyor_1", "Harrow Ford", "hearthfolk", 300)

	var sim := CartographySim.new(WORLD_SEED + 23, 5760, 316)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 84001, "Surveyor_0", 300, "imperial")
	sim.join_slot(1, 84002, "Surveyor_1", 300, "hearthfolk")

	# Explore distinct areas for Slot 0 & Slot 1, place pins, sketch a landmark & bind a held folio
	for pt: Array in [[18, 18], [26, 20], [22, 28], [32, 26]]:
		sim.submit_command(0, &"carto_explore_step", {"x": int(pt[0]), "z": int(pt[1])})
	sim.submit_command(0, &"carto_place_pin", {"x": 20, "z": 20, "pin_type": "danger", "label": "Crag"})
	sim.submit_command(0, &"carto_place_pin", {"x": 28, "z": 24, "pin_type": "quest", "label": "Shrine"})
	sim.submit_command(1, &"carto_explore_step", {"x": 46, "z": 46})
	var fol0 := sim.submit_command(0, &"carto_bind_trade_map", {"region_title": "Crown Highlands"}, ledger)
	var held_folio_id := int(fol0["folio_id"])
	var held_liid := int(fol0["ledger_item_id"])

	# 1. Deterministic 512x360 Fog-of-War Parchment Map SHA-256 hash check!
	var img_a := sim.render_fog_map_image(0, 512, 360)
	var img_b := sim.render_fog_map_image(0, 512, 360)
	var img_s1 := sim.render_fog_map_image(1, 512, 360)
	var sha_a := CartographySim.image_sha256(img_a)
	var sha_b := CartographySim.image_sha256(img_b)
	var sha_s1 := CartographySim.image_sha256(img_s1)

	_check(img_a.get_width() == 512 and img_a.get_height() == 360 \
			and sha_a == sha_b and sha_a != "" and sha_a != sha_s1,
		"C5.1: render_fog_map_image(512x360) 100%% deterministic SHA-256 & distinct across different coverage",
		"sha0=%s sha1=%s" % [sha_a.substr(0, 16), sha_s1.substr(0, 16)])

	# 2. Direct export_state_dict / import_state_dict + tamper rejection
	var snap := sim.export_state_dict(true)
	var sim_dict_rt := CartographySim.new(1, 0, 1)
	var imp_ok := sim_dict_rt.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_year"] = 9999
	var imp_bad := CartographySim.new(1, 0, 1).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and sim_dict_rt.state_hash() == sim.state_hash() \
			and sim_dict_rt.world_seed == WORLD_SEED + 23 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"C5.2: export_state_dict / import_state_dict lossless round-trip & checksum tamper rejection",
		"hash=%s tamper=%s" % [sim_dict_rt.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 3. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip + literal "$i64" + tamper rejection!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://cartography_format3_test.rlmsav"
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 23, 316, 5760)
	var unp := CartographySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: CartographySim = unp.get("sim", null)
	var img_rt := sim_rt.render_fog_map_image(0, 512, 360) if sim_rt != null else null
	var sha_rt := CartographySim.image_sha256(img_rt) if img_rt != null else ""
	var held_item_rt: ItemModel = restored_ledger.get_item(0, held_liid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := CartographySim.unpack_format3_envelope(bad_magic)
	var r_bc := CartographySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and bool(unp.get("ledger_restored", false)) and found_i64 \
		and sim_rt.state_hash() == sim.state_hash() \
		and sha_rt == sha_a \
		and sim_rt.world_seed == WORLD_SEED + 23 \
		and sim_rt.bound_folios.has(held_folio_id) \
		and held_item_rt != null and held_item_rt.promoted and held_item_rt.item_id == held_liid \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))

	_check(f3_ok,
		"C5.3: SaveGame Format-3 .rlmsav lossless $i64 + TRVL + LDGR round-trip + pixel-identical map + tamper rejection",
		"bytes=%d $i64=%s map_sha_eq=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), str(sha_rt == sha_a),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append([
		"c5_map_and_save",
		sha_a,
		sha_s1.substr(0, 16),
		sim.state_hash(),
		env_bytes.size(),
		RealmRng.to_hex64(held_folio_id),
	])


# ==============================================================================
# Gate C6: Static Hygiene Lint Across game/travel/cartography/**
# ==============================================================================

func _gate_c6_static_hygiene_scan() -> void:
	print("\n[Gate C6] Static Hygiene Scan Across game/travel/cartography/**")
	var files := _list_gd_files("res://travel/cartography")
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
		"C6.1 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))


# ==============================================================================
# Shared Verification Helpers
# ==============================================================================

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


## How many biomes the catalogue lists (data/biomes/_index.json): every system must know each of them, however many there are.
static func _biome_n() -> int:
	var idx: Variant = DataRoot.load_json("biomes/_index.json")
	return maxi(37, ((idx as Dictionary).get("biomes", []) as Array).size() if idx is Dictionary else 0)
