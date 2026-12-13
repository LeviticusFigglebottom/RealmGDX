extends SceneTree
## M11 Livelihoods & Home Integrated Gate Suite (`game/livelihoods/tests/test_m11_livelihoods_integrated.gd`).
## Covers ALL M11 subsystems, 2-player (slot 0 vs slot 1) strict isolation, negative controls,
## lossless `$i64` JSON & Format-3 `.rlmsav` round-trip, live `Chronicle`, `NoticeFeed`, and `SoundBank`.
##
## Run TWICE for bit-identical determinism:
##   godot --headless --fixed-fps 60 --path game --script res://livelihoods/tests/test_m11_livelihoods_integrated.gd
## Exit code = number of failed checks (0 = PASS).

const WORLD_SEED := 424242
const VOX := 1.0 / 16.0

var _passed := 0
var _failed := 0
var _digest_items: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, detail: String) -> void:
	if ok:
		_passed += 1
		print("  [PASS] %s %s" % [id, detail])
	else:
		_failed += 1
		printerr("  [FAIL] %s %s" % [id, detail])


func _rec(key: String, val: Variant) -> void:
	_digest_items.append([key, val])


func _run() -> void:
	print("=== M11 LIVELIHOODS & HOME INTEGRATED GATE SUITE ===")

	_section_a_hygiene_and_commands()
	_section_b_farming_and_fishing()
	_section_c_full_needs_and_disease()
	_section_d_rowboat_and_buoyancy()
	_section_e_homestead_and_live_chronicle_business()
	_section_f_family_heir_pets_gambling_performing()
	_section_g_multiplayer_isolation_audio_notice_and_saves()

	var digest := RealmRng.hash_variant(_digest_items)
	print("M11_LIVELIHOODS_TESTS: passed=%d failed=%d digest=%s" % [_passed, _failed, digest])
	quit(0 if _failed == 0 else _failed)


# ==============================================================================
# A. Hygiene Audit & Dynamic CommandOps Registration
# ==============================================================================
func _section_a_hygiene_and_commands() -> void:
	print("-- A. Static hygiene & dynamic CommandOps registration --")
	var files := _list_gd_files("res://livelihoods")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY" + "_[A-Z0-9_]+|MOUSE_BUTTON" + "_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sng := RegEx.new()
	rx_sng.compile("static var (the_)?player\\b|static var (local_)?(player|controller)s?\\s*[:=]|/root/(Player|player)|add_to_group\\(&?\"player\"\\)|is_local_" + "player")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for i in lines.size():
			var ln := lines[i]
			if ln.strip_edges().begins_with("#"):
				continue
			if rx_rng.search(ln) != null:
				hits.append("rng:%s:%d" % [fp.get_file(), i + 1])
			if rx_raw.search(ln) != null:
				hits.append("raw_input:%s:%d" % [fp.get_file(), i + 1])
			if rx_ser.search(ln) != null:
				hits.append("forbidden_ser:%s:%d" % [fp.get_file(), i + 1])
			if rx_sng.search(ln) != null:
				hits.append("singleton:%s:%d" % [fp.get_file(), i + 1])

	_gate("A1", files.size() >= 7 and hits.is_empty(),
		"hygiene across %d scripts in game/livelihoods/**: 0 raw RNG, 0 raw keys, 0 forbidden ser, 0 player singletons (hits=%s)" % [
			files.size(), hits])

	var ops_res := LivelihoodsSession.register_ops()
	var builtin_clean := true
	for op_name: StringName in LivelihoodsSession.M11_OP_SPECS.keys():
		if CommandOps.BUILTIN.has(op_name) or not CommandOps.has(op_name):
			builtin_clean = false

	# Dispatch real commands through CommandBus + PlayerSlots + CommandSource
	var slots := PlayerSlots.new()
	var bus := CommandBus.new(slots)
	var sess := LivelihoodsSession.new(WORLD_SEED)
	slots.join(7001, 0, 0)
	sess.register_slot(0, 7001, "Alden", "Hearthbrook")
	sess.farming_fishing.create_plot(0, "p1", "temperate_meadow", 0.80)
	var cmd_results: Array[Dictionary] = []
	bus.sim_sink = func(c: GameCommand) -> void:
		cmd_results.append(sess.execute_command(c))
	var src := CommandSource.new(bus, 7001, 0)
	var e1 := src.send(&"farm_till", {"plot_id": "p1"})
	var e2 := src.send(&"farm_plant", {"plot_id": "p1", "crop_id": "wheat"})
	var e_bad := src.send(&"farm_plant", {"plot_id": "p1"}) # missing crop_id
	var dispatched := bus.flush()

	_gate("A2", bool(ops_res["ok"]) and (ops_res["registered"] as Array).size() == 16 and builtin_clean
			and e1 == "" and e2 == "" and e_bad != "" and dispatched == 2
			and cmd_results.size() == 2 and bool(cmd_results[0]["ok"]) and bool(cmd_results[1]["ok"]),
		"16 M11 CommandOps dynamically registered outside BUILTIN; CommandBus routed %d valid cmds & rejected missing-arg (%s)" % [
			dispatched, e_bad])
	_rec("a_ops_count", (ops_res["registered"] as Array).size())


# ==============================================================================
# B. Seasonal Farming & Fishing (incl. Out-of-Season Frost Kill & Frozen Water Negative Controls)
# ==============================================================================
func _section_b_farming_and_fishing() -> void:
	print("-- B. Seasonal farming, out-of-season frost kill, blight & biome fishing --")
	var ff := FarmingFishingSim.new(WORLD_SEED)
	ff.register_slot(0)

	# DataRoot biome profiles loaded cleanly
	var meadow := ff.get_biome_profile("temperate_meadow")
	var lake := ff.get_biome_profile("lakeland")
	var taiga := ff.get_biome_profile("taiga")
	_gate("B1", bool(meadow["loaded_from_data"]) and bool(lake["loaded_from_data"]) and bool(taiga["loaded_from_data"]),
		"DataRoot loaded biomes: temperate_meadow(grain=%.2f), lakeland(clarity=%.2f), taiga(day_c=%.1f)" % [
			float(meadow["grain_mult"]), float(lake["water_clarity"]), float(taiga["ambient_day_c"])])

	# Full Spring Wheat lifecycle -> Mature -> Harvest
	var cp := ff.create_plot(0, "wheat_south", "temperate_meadow", 0.82)
	var tl := ff.till_plot(0, "wheat_south", 1)
	var pl := ff.plant_crop(0, "wheat_south", "wheat", 1, "spring")
	for d in range(2, 12):
		ff.water_plot(0, "wheat_south", 0.30)
		ff.tick_farm_day(0, d, "spring", {"rain": 0.15})
	var harv := ff.harvest_plot(0, "wheat_south", 12)
	_gate("B2", bool(cp["ok"]) and bool(tl["ok"]) and bool(pl["ok"]) and bool(harv["ok"]) and int(harv["yield"]) >= 4,
		"spring wheat harvest: yield=%d quality=%d value=%d cp skill=%d" % [
			int(harv.get("yield", 0)), int(harv.get("quality_tier", 0)), int(harv.get("value_cp", 0)), int(harv.get("farming_skill", 0))])

	# NEGATIVE CONTROL: Out-of-season Winter Frost kills frost-sensitive wheat; frost-hardy winter_rye survives!
	ff.create_plot(0, "frost_wheat", "temperate_meadow", 0.75)
	ff.till_plot(0, "frost_wheat", 280)
	ff.plant_crop(0, "frost_wheat", "wheat", 280, "winter")
	ff.create_plot(0, "hardy_rye", "temperate_meadow", 0.75)
	ff.till_plot(0, "hardy_rye", 280)
	ff.plant_crop(0, "hardy_rye", "winter_rye", 280, "winter")
	var winter_tick := ff.tick_farm_day(0, 281, "winter", {"temp_c": -6.0})
	var st_after := ff.state_of(0)
	var fw: Dictionary = (st_after["plots"] as Dictionary)["frost_wheat"]
	var hr: Dictionary = (st_after["plots"] as Dictionary)["hardy_rye"]
	var bad_harv := ff.harvest_plot(0, "frost_wheat", 282)
	_gate("B3", bool(fw["frost_killed"]) and not bool(fw["alive"]) and not bool(bad_harv["ok"]) and String(bad_harv["error"]) == "crop_dead"
			and bool(hr["alive"]) and not bool(hr["frost_killed"]),
		"NEGATIVE CONTROL out-of-season winter frost killed wheat (harvest rejected='%s'), while winter_rye survived (events=%d)" % [
			String(bad_harv.get("error", "")), (winter_tick["events"] as Array).size()])

	# Blight weather check determinism
	ff.create_plot(0, "blight_plot", "fen", 0.70)
	ff.till_plot(0, "blight_plot", 40)
	ff.plant_crop(0, "blight_plot", "flax", 40, "summer")
	var got_blight := false
	for d in range(41, 60):
		ff.water_plot(0, "blight_plot", 0.50)
		ff.tick_farm_day(0, d, "summer", {"rain": 0.9, "blight_pressure": 0.95})
		if bool(((ff.state_of(0)["plots"] as Dictionary)["blight_plot"] as Dictionary)["blighted"]):
			got_blight = true
			break
	_gate("B4", got_blight, "deterministic blight weather check triggered under damp high-blight fen conditions")

	# Biome/water-body fishing, winter frozen lake negative control, gear scaling & freshness/salting
	var frozen := ff.cast_fishing(0, "lakeland", "lake", "rod_lure", "winter", 300)
	var total_caught := 0
	for i in 12:
		var r := ff.cast_fishing(0, "lakeland", "lake", "cast_net" if i % 2 == 0 else "rod_lure", "spring", 15 + i)
		if bool(r["ok"]) and bool(r["caught"]):
			total_caught += (r["items"] as Array).size()
	var creel_before: Array = ff.state_of(0)["fish_creel"]
	var first_id := int((creel_before[0] as Dictionary)["catch_id"]) if creel_before.size() >= 2 else -1
	var second_id := int((creel_before[1] as Dictionary)["catch_id"]) if creel_before.size() >= 2 else -1
	var salted := ff.salt_fish(0, first_id)
	ff.tick_freshness(0, 72.0, 24.0, 0.0) # 3 warm days -> unsalted spoils, salted survives!
	var creel_after: Array = ff.state_of(0)["fish_creel"]
	var first_spoiled := true
	var second_spoiled := false
	for it_v in creel_after:
		var it: Dictionary = it_v
		if int(it["catch_id"]) == first_id:
			first_spoiled = bool(it["spoiled"])
		if int(it["catch_id"]) == second_id:
			second_spoiled = bool(it["spoiled"])

	_gate("B5", not bool(frozen["ok"]) and String(frozen["error"]) == "water_frozen"
			and total_caught >= 6 and bool(salted["ok"]) and not first_spoiled and second_spoiled,
		"fishing: winter frozen lake rejected ('%s'); spring caught=%d; 72h warm aging spoiled unsalted (#%d) while salted (#%d) stayed fresh" % [
			String(frozen.get("error", "")), total_caught, second_id, first_id])
	_rec("b_ff_digest", ff.state_digest())


# ==============================================================================
# C. `player.needs = full` Alongside `NeedsSim` & Personal Diseases
# ==============================================================================
func _section_c_full_needs_and_disease() -> void:
	print("-- C. player.needs = off / wet_cold / full & 4 diseases + contagion --")
	# NEGATIVE CONTROL: mode = off -> strictly zero drain on all needs, cooked buff still applies!
	var nd_off := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_OFF, WORLD_SEED)
	nd_off.register_slot(0)
	nd_off.eat_meal(0, 40.0, false, {"id": "spiced_pie", "label": "Spiced Pie", "stamina_bonus": 0.15, "remaining_hours": 12.0})
	nd_off.tick_hours(0, 4.0, {"in_water": true, "ambient_temp_c": -5.0, "exertion": 2.0, "dirty_work": 1.5})
	var s_off_4h := nd_off.state_of(0)
	nd_off.tick_hours(0, 20.0, {"in_water": true, "ambient_temp_c": -5.0, "exertion": 2.0, "dirty_work": 1.5})
	var s_off := nd_off.state_of(0)
	_gate("C1", float(s_off["hunger"]) == 0.0 and float(s_off["thirst"]) == 0.0 and float(s_off["fatigue"]) == 0.0
			and float(s_off["wetness"]) == 0.0 and float(s_off["cold"]) == 0.0 and float(s_off["warmth"]) == 100.0
			and float(s_off["cleanliness"]) == 100.0 and float(s_off_4h["stamina_regen_mult"]) > 1.0,
		"NEGATIVE CONTROL needs=off: 0 drain across all 6 meters after 24h icy swim; cooked buff active at 4h (stam=%.2f)" % [
			float(s_off_4h["stamina_regen_mult"])])

	# mode = wet_cold -> NeedsSim wet/cold rises, hunger/thirst/fatigue stay 0
	var nd_wc := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_WET_COLD, WORLD_SEED)
	nd_wc.register_slot(0)
	nd_wc.tick_hours(0, 4.0, {"in_water": true, "ambient_temp_c": 4.0, "wet_cold_dt_sec": 3.0})
	var s_wc := nd_wc.state_of(0)
	_gate("C2", float(s_wc["wetness"]) > 50.0 and float(s_wc["cold"]) > 15.0 and float(s_wc["warmth"]) < 85.0
			and float(s_wc["hunger"]) == 0.0 and float(s_wc["thirst"]) == 0.0 and float(s_wc["fatigue"]) == 0.0,
		"mode=wet_cold: synced with NeedsSim (wet=%.1f cold=%.1f warmth=%.1f), full-only meters held at 0" % [
			float(s_wc["wetness"]), float(s_wc["cold"]), float(s_wc["warmth"])])

	# mode = full -> hunger, thirst, fatigue, warmth, cleanliness evolve + recovery + NoticeFeed warnings
	var nf := NoticeFeed.new(true)
	nf.register_slot(0)
	nf.register_slot(1)
	var nd := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, WORLD_SEED, null, nf)
	nd.register_slot(0)
	nd.register_slot(1)
	nd.tick_hours(0, 36.0, {"ambient_temp_c": 10.0, "exertion": 1.2, "dirty_work": 0.8, "tick": 10, "settlement_id": 1})
	var s_full_before := nd.state_of(0)
	nd.eat_meal(0, 60.0)
	nd.drink_water(0, 70.0)
	nd.sleep_rest(0, 8.0, 1.3, true)
	nd.wash_clean(0, 95.0)
	var s_full_after := nd.state_of(0)
	_gate("C3", float(s_full_before["hunger"]) >= 70.0 and float(s_full_before["thirst"]) >= 80.0
			and float(s_full_before["fatigue"]) >= 70.0 and float(s_full_before["cleanliness"]) < 60.0
			and float(s_full_before["vision_blur"]) > 0.0 and float(s_full_before["stamina_regen_mult"]) < 0.75
			and float(s_full_after["hunger"]) < float(s_full_before["hunger"])
			and float(s_full_after["fatigue"]) < 10.0 and float(s_full_after["cleanliness"]) > 90.0
			and (s_full_before["warnings"] as Array).size() >= 2,
		"mode=full: 36h drain hit hunger=%.1f thirst=%.1f fatigue=%.1f blur=%.2f; meal/drink/sleep/wash restored cleanly (warnings=%d)" % [
			float(s_full_before["hunger"]), float(s_full_before["thirst"]), float(s_full_before["fatigue"]),
			float(s_full_before["vision_blur"]), (s_full_before["warnings"] as Array).size()])

	# Diseases: all 4 catalogue entries, incubation -> symptomatic -> wrong remedy rejected -> cure -> contagion isolation
	var exp_ague := nd.expose_slot(0, "swamp_ague", 1.0, 20)
	var exp_pox := nd.expose_slot(0, "camp_pox", 1.0, 21)
	nd.tick_hours(0, 20.0, {"ambient_temp_c": 16.0, "tick": 22, "settlement_id": 1})
	var d_map: Dictionary = nd.state_of(0)["diseases"]
	var ague_symp := String((d_map.get("swamp_ague", {}) as Dictionary).get("stage", "")) == "symptomatic"
	var pox_symp := String((d_map.get("camp_pox", {}) as Dictionary).get("stage", "")) == "symptomatic"

	# Contagion: distant slot (50m) NOT infected; close proximity (1.0m) spreads camp_pox cleanly!
	var far_c := nd.check_contagion(0, 1, 50.0, 25, 1)
	var near_spread := false
	for attempt in 12:
		var near_c := nd.check_contagion(0, 1, 0.8, 30 + attempt, 1)
		if (near_c["transmitted"] as Array).has("camp_pox"):
			near_spread = true
			break

	# Wrong remedy negative control vs correct apothecary cure
	var wrong_rem := nd.apply_remedy(0, "yarrow_poultice", "swamp_ague", 40)
	var cure_ague := nd.apply_remedy(0, "willow_bark_tonic", "swamp_ague", 41)
	var cure_pox := nd.apply_remedy(0, "apothecary_purge", "", 42)
	var dis_left: Dictionary = nd.state_of(0)["diseases"]

	_gate("C4", bool(exp_ague["contracted"]) and bool(exp_pox["contracted"]) and ague_symp and pox_symp
			and (far_c["transmitted"] as Array).is_empty() and near_spread
			and not bool(wrong_rem["ok"]) and String(wrong_rem["error"]) == "remedy_ineffective"
			and bool(cure_ague["ok"]) and bool(cure_pox["ok"]) and dis_left.is_empty()
			and nf.pending_arrival_count(0, 1) > 0,
		"diseases: incubated->symptomatic; camp_pox far=0, near=spread; wrong remedy rejected; willow/purge cured all; NoticeFeed queued")
	_rec("c_nd_digest", nd.state_digest())


# ==============================================================================
# D. Voxel Rowboat Builder, Buoyancy, Oar Torque, Multi-Slot & Over-Capacity Sink
# ==============================================================================
func _section_d_rowboat_and_buoyancy() -> void:
	print("-- D. Voxel rowboat builder, WaterField buoyancy, oar torque, multi-slot & sink --")
	var built := RowboatSim.build_rowboat_volume(&"oak", true)
	var vol: VoxelVolume = built["volume"]
	var mesh: ArrayMesh = built["mesh"]
	var floaters := _count_floating_voxels(vol)
	_gate("D1", bool(built["ok"]) and int(built["live_voxels"]) > 900 and mesh != null and mesh.get_surface_count() > 0 and floaters == 0,
		"voxel rowboat: %d live voxels, %d mesh surfaces, %d floating voxels, hash=%s" % [
			int(built["live_voxels"]), mesh.get_surface_count() if mesh != null else 0, floaters, String(built["voxel_hash"]).substr(0, 12)])

	# Real SwimController.WaterField / VoxelLiquid lake (20m x 20m open water)
	var wf := SwimController.WaterField.new(Vector2i(320, 320), VOX, Vector3.ZERO)
	wf.fill_rect(8, 8, 312, 312, 24.0) # water surface at y = 1.50m
	var liq_mesh := wf.build_liquid_mesh(8)
	var water_y := wf.query_world_y(Vector3(5.0, 1.5, 5.0))

	var rb := RowboatSim.new()
	rb.spawn_boat(1, 0, Vector3(5.0, 1.8, 5.0), 0.0, "Willow Skiff", 160.0, 100.0)
	var b0 := rb.board_boat(1, 0, &"rower")
	var b1 := rb.board_boat(1, 1, &"passenger")
	var dup_rower := rb.board_boat(1, 2, &"rower")

	# Equal oars -> straight forward (+Z) and floats at water_y - draft
	for _i in 30:
		rb.step_boat(1, 0.05, 1.0, 1.0, wf, Vector2.ZERO)
	var st_fwd := rb.state_of_boat(1)
	var z_after_fwd := float((st_fwd["pos"] as Vector3).z)
	var y_float := float((st_fwd["pos"] as Vector3).y)

	# Left oar only -> positive yaw turn; Right oar only -> negative yaw turn
	var yaw_start := float(st_fwd["yaw"])
	for _i in 15:
		rb.step_boat(1, 0.05, 1.0, 0.0, wf, Vector2.ZERO)
	var yaw_left := float(rb.state_of_boat(1)["yaw"])
	for _i in 30:
		rb.step_boat(1, 0.05, 0.0, 1.0, wf, Vector2.ZERO)
	var yaw_right := float(rb.state_of_boat(1)["yaw"])

	# Current drift when unmoored vs zero drift when moored
	var pos_before_drift: Vector3 = rb.state_of_boat(1)["pos"]
	for _i in 20:
		rb.step_boat(1, 0.05, 0.0, 0.0, wf, Vector2(0.8, 0.0))
	var pos_after_drift: Vector3 = rb.state_of_boat(1)["pos"]
	rb.moor_boat(1, "homestead_jetty", Vector3(3.0, water_y, 3.0))
	for _i in 20:
		rb.step_boat(1, 0.05, 1.0, 1.0, wf, Vector2(1.5, 0.5))
	var pos_moored: Vector3 = rb.state_of_boat(1)["pos"]

	_gate("D2", liq_mesh != null and liq_mesh.get_surface_count() > 0 and is_equal_approx(water_y, 1.5)
			and bool(b0["ok"]) and bool(b1["ok"]) and not bool(dup_rower["ok"])
			and bool(st_fwd["floating"]) and absf(y_float - (water_y - 0.25)) < 0.25
			and z_after_fwd > 5.8 and yaw_left > yaw_start + 0.15 and yaw_right < yaw_left - 0.30
			and pos_after_drift.x > pos_before_drift.x + 0.35
			and absf(pos_moored.x - 3.0) < 0.01 and absf(pos_moored.z - 3.0) < 0.01,
		"buoyancy(y=%.2f vs water=%.2f), multi-slot(rower=0,pax=1), fwd z=%.2f, oar torque(L=%.2f->R=%.2f), drift=+%.2fm, moor locked" % [
			y_float, water_y, z_after_fwd, yaw_left, yaw_right, pos_after_drift.x - pos_before_drift.x])

	# NEGATIVE CONTROL: Over-capacity cargo sinks rowboat & evacuates occupants!
	rb.unmoor_boat(1)
	var load_ov := rb.load_cargo(1, "quarry_stone_blocks", 260.0) # > 160 kg max capacity!
	for _i in 60:
		rb.step_boat(1, 0.05, 1.0, 1.0, wf, Vector2.ZERO)
	var st_sunk := rb.state_of_boat(1)
	_gate("D3", bool(load_ov["overloaded"]) and bool(st_sunk["sunk"]) and String(st_sunk["sink_reason"]) == "over_capacity"
			and float((st_sunk["pos"] as Vector3).y) < water_y - 0.50
			and int(st_sunk["rower_slot"]) == -1 and (st_sunk["passenger_slots"] as Array).is_empty()
			and rb.boat_of_slot(0) == -1 and rb.boat_of_slot(1) == -1,
		"NEGATIVE CONTROL over-capacity (260/160kg) sank rowboat (y=%.2f, reason='%s') and evacuated both slots" % [
			float((st_sunk["pos"] as Vector3).y), String(st_sunk["sink_reason"])])
	_rec("d_rowboat_digest", rb.state_digest())


# ==============================================================================
# E. Plan-Based Homestead, Furnishing & Live Chronicle Business
# ==============================================================================
func _section_e_homestead_and_live_chronicle_business() -> void:
	print("-- E. Plan-based homestead construction, furnishing & live Chronicle business --")
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	var ch_ok := bool(ch.call(&"create", DataRoot.preset_path("old_empire"), 1, DataRoot.schema_path()))
	ch.call(&"advance_days", 30)
	var setts: Array = ch.call(&"get_settlements")
	var sid := int((setts[0] as Dictionary)["id"]) if not setts.is_empty() else 1

	var hb := HomesteadBusinessSim.new(WORLD_SEED)
	hb.register_slot(0)
	var st_h := hb.start_homestead(0, "hearthbrook_stead", "farmhouse_hearth", sid, "Hearthbrook Point", "Alden Hearthbrook")
	# Negative control: cannot furnish before completion
	var pre_furn := hb.place_furnishing(0, "hearthbrook_stead", "bed", "oak_fourposter")
	# Staged material deliveries: 0 -> 1 -> 2 -> 3 -> 4 complete
	var d1 := hb.deliver_materials(0, "hearthbrook_stead", {"stone": 18})
	var d2 := hb.deliver_materials(0, "hearthbrook_stead", {"timber": 24, "iron": 4})
	var d3 := hb.deliver_materials(0, "hearthbrook_stead", {"timber": 14, "thatch": 20})
	var d4 := hb.deliver_materials(0, "hearthbrook_stead", {"clay": 10, "iron": 4})
	var bp := hb.to_building_plan(0, "hearthbrook_stead")
	_gate("E1", ch_ok and bool(st_h["ok"]) and not bool(pre_furn["ok"])
			and int(d1["stage"]) == 1 and int(d2["stage"]) == 2 and int(d3["stage"]) == 3
			and int(d4["stage"]) == 4 and bool(d4["completed"]) and bp != null and bp.bays_x == 4,
		"staged build 0->1->2->3->4 complete; pre-build furnish rejected; canonical BuildingPlan generated (4x3 bays)")

	# Interior furnishing slots & comfort bonus
	var f1 := hb.place_furnishing(0, "hearthbrook_stead", "bed", "oak_fourposter")
	var f2 := hb.place_furnishing(0, "hearthbrook_stead", "hearth", "tiled_hearth")
	var f3 := hb.place_furnishing(0, "hearthbrook_stead", "workbench", "carpenter_bench")
	var f4 := hb.place_furnishing(0, "hearthbrook_stead", "shelves", "oak_shelves")
	var f5 := hb.place_furnishing(0, "hearthbrook_stead", "rug", "woven_rug")
	var bad_slot := hb.place_furnishing(0, "hearthbrook_stead", "bed", "stone_hearth")
	_gate("E2", bool(f1["ok"]) and bool(f2["ok"]) and bool(f3["ok"]) and bool(f4["ok"]) and bool(f5["ok"])
			and not bool(bad_slot["ok"]) and int(f5["comfort_score"]) >= 80 and float(f5["hearth_strength"]) >= 1.7,
		"furnished 5 slots -> comfort=%d/100, rest_mult=%.2f, hearth=%.2f, storage=%d; slot mismatch rejected" % [
			int(f5["comfort_score"]), float(f5["rest_mult"]), float(f5["hearth_strength"]), int(f5["storage_capacity"])])

	# Player business tied to live Chronicle demand/price sensitivity
	var ob := hb.open_business(0, "oar_and_sheaf", "hearthbrook_stead", "tavern", "The Oar & Sheaf", 9, 150)
	var h_st := hb.hire_staff(0, "oar_and_sheaf", "Maren", "tapster", 3, 12)
	hb.stock_business(0, "oar_and_sheaf", 40)
	var fair_day := hb.tick_business_day(0, "oar_and_sheaf", 31, ch)
	var fair_entry: Dictionary = fair_day["ledger_entry"]

	# Overprice gouging sharply drops sales volume compared to fair price!
	hb.set_business_price(0, "oar_and_sheaf", 95)
	var gouge_day := hb.tick_business_day(0, "oar_and_sheaf", 32, ch)
	var gouge_entry: Dictionary = gouge_day["ledger_entry"]

	# Advance live Chronicle 30 days & reset to fair pricing -> live Chronicle index flows through!
	ch.call(&"advance_days", 30)
	hb.set_business_price(0, "oar_and_sheaf", 9)
	var later_day := hb.tick_business_day(0, "oar_and_sheaf", 62, ch)
	var later_entry: Dictionary = later_day["ledger_entry"]
	_gate("E3", bool(ob["ok"]) and bool(h_st["ok"])
			and String(fair_entry["source"]) == "live_chronicle"
			and int(fair_entry["units_sold"]) > int(gouge_entry["units_sold"]) * 2
			and int(fair_entry["net_profit_cp"]) > 0
			and String(later_entry["source"]) == "live_chronicle" and (hb.state_of(0)["businesses"]["oar_and_sheaf"]["ledger"] as Array).size() == 3,
		"live Chronicle tavern: fair sold=%d (net=+%d cp, idx=%.2f) vs gouge sold=%d; +30d live idx=%.2f" % [
			int(fair_entry["units_sold"]), int(fair_entry["net_profit_cp"]), float(fair_entry["market_index_ratio"]),
			int(gouge_entry["units_sold"]), float(later_entry["market_index_ratio"])])
	_rec("e_hb_digest", hb.state_digest())


# ==============================================================================
# F. Courtship, Marriage, Atomic Heir Succession, Pets, Gambling & Performing
# ==============================================================================
func _section_f_family_heir_pets_gambling_performing() -> void:
	print("-- F. Courtship, family, atomic heir succession, pets, gambling & performing --")
	var hb := HomesteadBusinessSim.new(WORLD_SEED)
	hb.register_slot(0)
	hb.start_homestead(0, "manor_croft", "cottage_small", 1, "Millbend", "Alden Hearthbrook")
	var fm := FamilyHeirPetsSim.new(WORLD_SEED)
	fm.register_slot(0)
	fm.init_lineage(0, "Alden", "Hearthbrook", 50001, 400, 40,
		{"hearth_guild": 80, "crown_watch": 50},
		[{"id": "oak_signet", "name": "Hearthbrook Signet", "origin_gen": 1, "value_cp": 150}],
		["homestead:manor_croft"])

	# NEGATIVE CONTROL: Heir succession with NO eligible heir rejected atomically (zero mutation!)
	var before_fail := fm.slot_digest(0)
	var fail_succ := fm.execute_heir_succession(0, "permadeath", 10, hb)
	var after_fail := fm.slot_digest(0)
	_gate("F1", not bool(fail_succ["ok"]) and String(fail_succ["error"]) == "no_eligible_heir" and before_fail == after_fail,
		"NEGATIVE CONTROL heir succession without eligible heir rejected ('%s') with zero state mutation" % String(fail_succ.get("error", "")))

	# Courtship -> marriage -> child -> atomic Heir succession!
	fm.register_suitor(0, 301, "Tamsin Miller", "honey_cake", "rotten_fish", 35)
	var early_prop := fm.propose_marriage(0, 301, 12)
	fm.court_interact(0, 301, "gift", 13, "honey_cake", 30)
	fm.court_interact(0, 301, "serenade", 14)
	fm.court_interact(0, 301, "gift", 15, "honey_cake", 30)
	var wed := fm.propose_marriage(0, 301, 16, "Under the old oak, hearth and field as one.")
	var child := fm.welcome_child(0, "Bram", 20)
	var prev_coin := int(fm.state_of(0)["coin_cp"])
	var succ := fm.execute_heir_succession(0, "permadeath", 120, hb, 0.10, 0.65)
	var st_heir := fm.state_of(0)
	var homestead_owner := String(((hb.state_of(0)["homesteads"] as Dictionary)["manor_croft"] as Dictionary)["owner_name"])
	_gate("F2", not bool(early_prop["ok"]) and bool(wed["ok"]) and bool(child["ok"]) and bool(succ["ok"])
			and int(st_heir["generation"]) == 2 and String(st_heir["full_name"]) == "Bram Hearthbrook"
			and homestead_owner == "Bram Hearthbrook"
			and int(succ["coin_transferred_cp"]) + int(succ["tax_paid_cp"]) == prev_coin
			and (st_heir["heirlooms"] as Array).size() == 1 and (st_heir["deeds_owned"] as Array).size() == 1
			and int((st_heir["faction_standing"] as Dictionary)["hearth_guild"]) == 52,
		"courtship->marriage->child->atomic heir succession: %s (gen %d, coin %d+%d tax=%d, guild 80->52, deed transferred)" % [
			String(st_heir["full_name"]), int(st_heir["generation"]),
			int(succ["coin_transferred_cp"]), int(succ["tax_paid_cp"]), prev_coin])

	# Pets (hound, cat, hunting_hawk): feeding, loyalty, guard/hunt/forage/vermin bonuses
	fm.adopt_pet(0, "hound_1", "hound", "Bramble", 121)
	fm.adopt_pet(0, "cat_1", "cat", "Thistle", 121)
	fm.adopt_pet(0, "hawk_1", "hunting_hawk", "Kestrel", 121)
	var b_init := fm.pet_bonuses(0)
	fm.feed_pet(0, "hound_1", 1.5)
	fm.feed_pet(0, "cat_1", 1.5)
	fm.feed_pet(0, "hawk_1", 1.5)
	var b_fed := fm.pet_bonuses(0)
	_gate("F3", float(b_fed["guard_bonus"]) > float(b_init["guard_bonus"])
			and float(b_fed["vermin_control"]) > 0.25 and float(b_fed["forage_bonus"]) > 0.20,
		"pets (hound/cat/hawk): guard=%.2f hunt=%.2f forage=%.2f vermin=%.2f comfort=+%d" % [
			float(b_fed["guard_bonus"]), float(b_fed["hunt_bonus"]), float(b_fed["forage_bonus"]),
			float(b_fed["vermin_control"]), int(b_fed["comfort_bonus"])])

	# Tavern gambling: fair bone-dice + NEGATIVE CONTROLS (rigged die, forced_roll, duplicate replay, broke wager)
	var rigged1 := fm.play_bone_dice(0, 20, "high", 1, 101, {"loaded_die": true})
	var rigged2 := fm.play_bone_dice(0, 20, "high", 2, 101, {"forced_roll": 12})
	var rigged3 := fm.play_bone_dice(0, 20, "high", 3, 101, {"house_bias": 0.25})
	var fair_g := fm.play_bone_dice(0, 25, "duel", 100, 101)
	var replay_g := fm.play_bone_dice(0, 25, "duel", 100, 101)
	var broke_g := fm.play_bone_dice(0, 99999, "high", 101, 101)
	_gate("F4", not bool(rigged1["ok"]) and not bool(rigged2["ok"]) and not bool(rigged3["ok"])
			and bool(fair_g["ok"]) and not bool(replay_g["ok"]) and not bool(broke_g["ok"]),
		"gambling: fair 2d6 duel ok (%s); NEGATIVE CONTROLS rejected loaded_die, forced_roll, bias, replay, over-wager" % [
			String((fair_g["round"] as Dictionary)["outcome"])])

	# Performing (lute, ballad, storytelling) -> coin & renown
	var coin_pre_p := int(fm.state_of(0)["coin_cp"])
	var ren_pre_p := int(fm.state_of(0)["renown"])
	var p1 := fm.perform_act(0, "lute", "tavern", 3, 125, 16)
	var p2 := fm.perform_act(0, "ballad", "feast_hall", 4, 126, 28)
	var p3 := fm.perform_act(0, "storytelling", "square", 2, 127, 12)
	var coin_post_p := int(fm.state_of(0)["coin_cp"])
	var ren_post_p := int(fm.state_of(0)["renown"])
	_gate("F5", bool(p1["ok"]) and bool(p2["ok"]) and bool(p3["ok"])
			and coin_post_p > coin_pre_p and ren_post_p > ren_pre_p,
		"performing (lute/ballad/storytelling): coin +%d cp, renown +%d" % [coin_post_p - coin_pre_p, ren_post_p - ren_pre_p])
	_rec("f_family_digest", fm.state_digest())


# ==============================================================================
# G. 2-Player Isolation, NoticeFeed, SoundBank, Lossless $i64 & Format-3 .rlmsav
# ==============================================================================
func _section_g_multiplayer_isolation_audio_notice_and_saves() -> void:
	print("-- G. 2-player isolation, NoticeFeed, SoundBank, $i64 & Format-3 .rlmsav --")
	var nf := NoticeFeed.new(true)
	var sb := SoundBank.new()
	sb.setup()
	var sess := LivelihoodsSession.new(WORLD_SEED, FullNeedsDiseaseSim.MODE_FULL, nf, sb)
	# Use large 64-bit person_ids (> 2^53) to prove lossless $i64 JSON preservation!
	var pid0: int = 0x123456789ABCDEF1
	var pid1: int = 0x23456789ABCDEF12
	sess.register_slot(0, pid0, "Alden", "Hearthbrook")
	sess.register_slot(1, pid1, "Kestrel", "Fenward")
	sess.current_day = 18

	# Populate distinct state for slot 0 and slot 1
	sess.farming_fishing.create_plot(0, "p0", "temperate_meadow", 0.85)
	sess.farming_fishing.till_plot(0, "p0", 1)
	sess.farming_fishing.plant_crop(0, "p0", "wheat", 1, "spring")
	sess.farming_fishing.create_plot(1, "p1", "lakeland", 0.70)
	sess.farming_fishing.till_plot(1, "p1", 1)
	sess.farming_fishing.plant_crop(1, "p1", "turnip", 1, "spring")
	sess.family.adopt_pet(0, "dog0", "hound", "Bramble", 2)
	sess.family.adopt_pet(1, "cat1", "cat", "Misty", 2)
	sess.rowboats.spawn_boat(10, 0, Vector3(4.0, 1.5, 4.0), 0.25, "Willow")
	sess.rowboats.board_boat(10, 0, &"rower")
	sess.rowboats.board_boat(10, 1, &"passenger")

	# Snapshot slot 1 digest, mutate slot 0 heavily via CommandOps, verify slot 1 is BIT-IDENTICAL!
	var slot1_before := sess.slot_digest(1)
	sess.execute_command(GameCommand.make(pid0, &"perform_act", {"act_kind": "ballad", "venue_kind": "tavern"}, 0, 1))
	sess.execute_command(GameCommand.make(pid0, &"pet_feed", {"pet_id": "dog0"}, 0, 2))
	sess.execute_command(GameCommand.make(pid0, &"tavern_gamble", {"wager_cp": 20, "target_call": "high", "round_id": 77}, 0, 3))
	sess.needs_disease.tick_hours(0, 12.0, {"ambient_temp_c": 12.0, "tick": 18, "settlement_id": 1})
	var slot1_after := sess.slot_digest(1)
	var slot0_after := sess.slot_digest(0)

	_gate("G1", slot1_before == slot1_after and slot0_after != slot1_after
			and sb.history_for_slot(0).size() >= 2 and sb.history_for_slot(1).is_empty(),
		"2-player isolation: heavy slot-0 mutations left slot-1 digest bit-identical; SoundBank slot0=%d cues, slot1=%d" % [
			sb.history_for_slot(0).size(), sb.history_for_slot(1).size()])

	# Lossless $i64 export_state_dict -> canonical JSON -> parse -> import_state_dict round-trip
	var exported := sess.export_state_dict()
	var json_text := RealmRng.canonical_json(exported, false)
	var has_i64_tag := json_text.find("\"$i64\"") >= 0
	var parsed := RealmRng.parse_json_safe(json_text)
	var restored := LivelihoodsSession.new(999)
	var imp_res := restored.import_state_dict(parsed["value"])
	var r_pid0 := int(restored.family.state_of(0)["active_person_id"])
	var r_pid1 := int(restored.family.state_of(1)["active_person_id"])
	_gate("G2", has_i64_tag and bool(parsed["ok"]) and bool(imp_res["ok"])
			and restored.state_digest() == sess.state_digest()
			and r_pid0 == pid0 and r_pid1 == pid1,
		"lossless $i64 JSON round-trip: digests bit-identical, 64-bit person_ids preserved (%s, %s)" % [
			RealmRng.to_hex64(r_pid0), RealmRng.to_hex64(r_pid1)])

	# Format-3 .rlmsav round-trip (both standalone AND inside GameSession!)
	var tmp_dir := OS.get_temp_dir().path_join("realm_m11_test_%d" % WORLD_SEED)
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var sav_path := tmp_dir.path_join("m11_standalone.rlmsav")
	var gs_path := tmp_dir.path_join("m11_gamesession.rlmsav")

	var sv_ok := sess.save_to_rlmsav(sav_path, "m11_gate")
	var loaded := LivelihoodsSession.new(12345)
	var ld_ok := loaded.load_from_rlmsav(sav_path)

	# Full GameSession Format-3 save/load with LivelihoodsSession registered under ECON chunk
	var gs := GameSession.new(WORLD_SEED, "m11-gs-test")
	gs.register_subsystem("livelihoods", sess)
	gs.join_slot(pid0, 1, 0)
	gs.join_slot(pid1, 1, 1)
	# Re-seed exact state after join_slot re-init
	sess.import_state_dict(exported)
	var gs_save := gs.save_to_file(gs_path, {"tick": 18, "keep_backup": false})
	var gs2 := GameSession.new(99, "fresh")
	var sess2 := LivelihoodsSession.new(99)
	gs2.register_subsystem("livelihoods", sess2)
	var gs_load := gs2.load_from_file(gs_path, {"load_chronicle": false})

	_gate("G3", bool(sv_ok["ok"]) and bool(ld_ok["ok"]) and loaded.state_digest() == sess.state_digest()
			and bool(gs_save["ok"]) and bool(gs_load["ok"]) and sess2.state_digest() == sess.state_digest(),
		"Format-3 .rlmsav round-trip bit-identical (standalone & GameSession ECON chunk; digest=%s)" % sess.state_digest().substr(0, 16))

	# NEGATIVE CONTROLS: Corrupt .rlmsav (flipped byte -> CRC failure) & corrupt state dict rejected with ZERO live mutation!
	var live_digest_before := loaded.state_digest()
	var bytes := FileAccess.get_file_as_bytes(sav_path)
	bytes[bytes.size() - 12] = bytes[bytes.size() - 12] ^ 0xFF
	var corrupt_path := tmp_dir.path_join("m11_corrupt.rlmsav")
	var f_out := FileAccess.open(corrupt_path, FileAccess.WRITE)
	f_out.store_buffer(bytes)
	f_out.close()
	var bad_rlm := loaded.load_from_rlmsav(corrupt_path)
	var bad_dict1 := loaded.import_state_dict({"schema_version": 999, "shared": {}, "slots": {}})
	var bad_dict2 := loaded.import_state_dict({"schema_version": 1, "shared": {"schema_version": 1, "world_seed": 1, "current_day": 1, "settlement_id": 1, "rowboats": {"schema_version": 1, "boats": {}}}, "slots": {"0": {"schema_version": 1, "farming_fishing": {"schema_version": 1, "plots": {"x": {"soil_fertility": NAN, "soil_moisture": 0.5, "growth_progress": 0.0, "health": 1.0}}, "harvest_pantry": {}, "fish_creel": []}}}})
	var live_digest_after := loaded.state_digest()

	_gate("G4", not bool(bad_rlm["ok"]) and not bool(bad_dict1["ok"]) and not bool(bad_dict2["ok"])
			and live_digest_before == live_digest_after,
		"NEGATIVE CONTROLS: corrupt .rlmsav ('%s'), bad schema, and NaN payload rejected with ZERO live state mutation" % [
			String(bad_rlm.get("code", bad_rlm.get("error", "")))])

	# Cleanup temp files and node
	for fn: String in ["m11_standalone.rlmsav", "m11_gamesession.rlmsav", "m11_corrupt.rlmsav"]:
		var fp := tmp_dir.path_join(fn)
		if FileAccess.file_exists(fp):
			DirAccess.remove_absolute(fp)
	DirAccess.remove_absolute(tmp_dir)
	sb.free()
	_rec("g_final_digest", sess.state_digest())


# ==============================================================================
# Helpers
# ==============================================================================
static func _list_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	var files := d.get_files()
	files.sort()
	for fn: String in files:
		if fn.ends_with(".gd"):
			out.append(dir_path.path_join(fn))
	var subs := d.get_directories()
	subs.sort()
	for sub: String in subs:
		if sub.begins_with("."):
			continue
		out.append_array(_list_gd_files(dir_path.path_join(sub)))
	return out


## Flood-fill connectivity check: counts solid voxels not connected (6-neighbor) to lowest layer of the object.
static func _count_floating_voxels(vol: VoxelVolume) -> int:
	var sz := vol.get_size()
	var min_y := sz.y
	var total := 0
	for z in sz.z:
		for y in sz.y:
			for x in sz.x:
				if vol.get_voxel(x, y, z) != 0:
					total += 1
					if y < min_y:
						min_y = y
	if total == 0:
		return 0
	var visited := PackedByteArray()
	visited.resize(sz.x * sz.y * sz.z)
	var queue: Array[Vector3i] = []
	for z in sz.z:
		for x in sz.x:
			if vol.get_voxel(x, min_y, z) != 0:
				var idx := (z * sz.y + min_y) * sz.x + x
				visited[idx] = 1
				queue.append(Vector3i(x, min_y, z))
	var head := 0
	const DIRS: Array[Vector3i] = [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 1, 0), Vector3i(0, -1, 0),
		Vector3i(0, 0, 1), Vector3i(0, 0, -1),
	]
	while head < queue.size():
		var p := queue[head]
		head += 1
		for d: Vector3i in DIRS:
			var np := p + d
			if np.x < 0 or np.y < 0 or np.z < 0 or np.x >= sz.x or np.y >= sz.y or np.z >= sz.z:
				continue
			var nidx := (np.z * sz.y + np.y) * sz.x + np.x
			if visited[nidx] != 0:
				continue
			if vol.get_voxel(np.x, np.y, np.z) != 0:
				visited[nidx] = 1
				queue.append(np)
	return total - queue.size()
