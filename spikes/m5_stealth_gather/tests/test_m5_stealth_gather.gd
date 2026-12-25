extends SceneTree
## Automated Headless Gate Suite for M5 Track 6 — `M5_STEALTH_GATHER` (`spikes/m5_stealth_gather/`).
## Covers Gates SG1–SG6 with paired negative controls, live C++ `VoxelVolume` digging/mining &
## collision rebuild proofs, biome-authentic foraging & stealth-coupled hunting, 4-factor stealth
## (light, sound, sight cone, voxel occlusion + alert decay), pickpocketing & crime attribution,
## 2-player isolation + static lint, and checksum-verified Save/Load + adversarial input hardening.
##
## Run headless:
##   Godot_v4.8-beta5_win64_console.exe --headless --import --path spikes/m5_stealth_gather
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path spikes/m5_stealth_gather --script res://tests/test_m5_stealth_gather.gd

var _passed := 0
var _failed := 0
var _master_hash: int = -3750763034362895579


func _initialize() -> void:
	_run.call_deferred()


func _check(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s | %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("[FAIL] %s | %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _mix_hash(val: int) -> void:
	_master_hash = SgRng.splitmix64(_master_hash ^ val)


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== M5 STEALTH & GATHERING HEADLESS GATE SUITE ===")

	var data := SgData.new()
	var load_res := data.load_all()
	var counts: Dictionary = load_res.get("counts", {})
	_check("DATA", "Canonical repo crafting/monster/biome data loads cleanly",
		bool(load_res.get("ok", false))
		and int(counts.get("materials", 0)) >= 40
		and int(counts.get("ingredients", 0)) >= 40
		and int(counts.get("monster_species", 0)) >= 100
		and int(counts.get("biomes", 0)) == 6,
		"mats=%d ings=%d species=%d biomes=%d errors=%s" % [
			int(counts.get("materials", 0)), int(counts.get("ingredients", 0)),
			int(counts.get("monster_species", 0)), int(counts.get("biomes", 0)),
			str(load_res.get("errors", [])),
		])

	_gate_sg1_dig_mine(data)
	_gate_sg2_forage_hunt(data)
	_gate_sg3_full_stealth()
	_gate_sg4_pickpocket(data)
	_gate_sg5_multiplayer_and_lint(data)
	_gate_sg6_save_load_and_adversarial(data)

	var dt_ms := Time.get_ticks_msec() - t0
	print("==================================================")
	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [_passed, _passed + _failed, _failed, dt_ms])
	print("MASTER_HASH=%s" % SgRng.to_hex64(_master_hash))
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------ Helper: Build Mine/Courtyard VoxelVolume

func _build_test_volume(vol: VoxelVolume) -> void:
	# 64x24x64 voxels @ 0.25m = 16m x 6m x 16m arena
	# y=0: bedrock floor; y=1..2: stone subfloor; y=3: turf/soil/clay strip
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(64, 1, 64), DigMine.VOX_BEDROCK)
	vol.fill_box(Vector3i(0, 1, 0), Vector3i(64, 3, 64), DigMine.VOX_STONE)
	# Diggable soil/clay/turf pit at x=6..14, z=6..14, y=3
	vol.fill_box(Vector3i(6, 3, 6), Vector3i(10, 4, 10), DigMine.VOX_TURF)
	vol.fill_box(Vector3i(10, 3, 6), Vector3i(14, 4, 10), DigMine.VOX_SOIL)
	vol.fill_box(Vector3i(10, 3, 10), Vector3i(14, 4, 14), DigMine.VOX_CLAY)
	# Ore wall face at z=48..52, y=3..11, x=8..44 with all 8 canonical ore veins!
	vol.fill_box(Vector3i(8, 3, 48), Vector3i(44, 11, 52), DigMine.VOX_STONE)
	var veins := [
		[10, DigMine.VOX_VEIN_BOG_IRON],
		[14, DigMine.VOX_VEIN_IRON],
		[18, DigMine.VOX_VEIN_COPPER],
		[22, DigMine.VOX_VEIN_TIN],
		[26, DigMine.VOX_VEIN_SILVER],
		[30, DigMine.VOX_VEIN_COAL],
		[34, DigMine.VOX_VEIN_FLINT],
		[38, DigMine.VOX_VEIN_OBSIDIAN],
	]
	for pair: Array in veins:
		var vx := int(pair[0])
		var vid := int(pair[1])
		vol.fill_box(Vector3i(vx, 4, 48), Vector3i(vx + 2, 7, 50), vid)


# ------------------------------------------------------------------ GATE SG1: Voxel Digging & Mining

func _gate_sg1_dig_mine(data: SgData) -> void:
	var sess := SgSession.new(data, 5101, Vector3i(64, 24, 64), 0.25)
	_build_test_volume(sess.volume)
	sess.freeze_base_volume()
	sess.join_slot(0, Vector3(3.5, 0.75, 11.5), "stand", 55)

	# Place a nearby guard facing AWAY from the ore wall (so ONLY mining noise can alert him!)
	sess.stealth.add_observer(100, "MineSentry", "guard", Vector3(6.0, 0.75, 6.0), Vector3(0.0, 0.0, -1.0), 90.0, 14.0, 14.0)
	var guard_before := sess.stealth.get_observer_alert(100, 0)

	# 1. Dig soil, turf, clay with shovel -> live voxels removed + collision updated + valid crafting drops
	var dig_turf := sess.cmd_excavate(0, Vector3i(7, 3, 7), "iron_shovel", 50)
	var dig_soil := sess.cmd_excavate(0, Vector3i(11, 3, 7), "iron_shovel", 50)
	var dig_clay := sess.cmd_excavate(0, Vector3i(11, 3, 11), "iron_shovel", 50)
	var dig_ok := (
		bool(dig_turf.ok) and bool(dig_turf.broken) and sess.volume.get_voxel(7, 3, 7) == DigMine.VOX_AIR
		and bool(dig_soil.ok) and bool(dig_soil.broken) and sess.volume.get_voxel(11, 3, 7) == DigMine.VOX_AIR
		and bool(dig_clay.ok) and bool(dig_clay.broken) and sess.volume.get_voxel(11, 3, 11) == DigMine.VOX_AIR
		and bool(dig_clay.collision_updated)
		and int(dig_clay.collision_verts_before) != int(dig_clay.collision_verts_after)
	)
	_check("SG1", "Live VoxelVolume digging removes turf/soil/clay, updates collision, drops verified IDs",
		dig_ok and sess.get_slot_item_qty(0, "fuel.peat") >= 2 and sess.get_slot_item_qty(0, "add.lime") >= 1,
		"peat=%d lime=%d col_verts=%d->%d" % [
			sess.get_slot_item_qty(0, "fuel.peat"),
			sess.get_slot_item_qty(0, "add.lime"),
			int(dig_clay.get("collision_verts_before", 0)),
			int(dig_clay.get("collision_verts_after", 0)),
		])

	# 2. Mine ALL 8 canonical ore veins with steel_pickaxe (tier 2)
	var ore_targets := [
		[Vector3i(10, 5, 48), "ferrous.bog"],
		[Vector3i(14, 5, 48), "ferrous.bloom"],
		[Vector3i(18, 5, 48), "cuprous.copper"],
		[Vector3i(22, 5, 48), "cuprous.tin"],
		[Vector3i(26, 5, 48), "noble.silver"],
		[Vector3i(30, 5, 48), "fuel.coal"],
		[Vector3i(34, 5, 48), "stone.flint"],
		[Vector3i(38, 5, 48), "glassy.obsidian"],
	]
	var all_ores_ok := true
	var col_changed_count := 0
	var mined_ids: Array[String] = []
	for pair: Array in ore_targets:
		var cell: Vector3i = pair[0]
		var expected_id := String(pair[1])
		var res := sess.cmd_excavate(0, cell, "steel_pickaxe", 60)
		var v_after := sess.volume.get_voxel(cell.x, cell.y, cell.z)
		var drops: Array = res.get("drops", [])
		var drop_match := (
			drops.size() == 1
			and String((drops[0] as Dictionary).item_id) == expected_id
			and bool((drops[0] as Dictionary).verified_repo_id)
			and data.has_material(expected_id)
		)
		if not bool(res.ok) or not bool(res.broken) or v_after != DigMine.VOX_AIR or not drop_match:
			all_ores_ok = false
		if int(res.get("collision_verts_before", 0)) != int(res.get("collision_verts_after", 0)):
			col_changed_count += 1
		mined_ids.append("%s=%d" % [expected_id, sess.get_slot_item_qty(0, expected_id)])

	_check("SG1", "Mining all 8 ore veins removes live voxels, updates collision, drops verified materials.json IDs",
		all_ores_ok and col_changed_count == 8,
		"col_updates=%d/8 drops=[%s]" % [col_changed_count, ", ".join(mined_ids)])

	# 3. Verify pickaxe mining sound alerted the guard (who was facing AWAY!)
	var guard_after := sess.stealth.get_observer_alert(100, 0)
	_check("SG1", "Pickaxe mining strikes emit loud sound alerting nearby guard to searching state",
		String(guard_before.state) == "unaware"
		and String(guard_after.state) == "searching"
		and float(guard_after.awareness) >= 0.55
		and String(guard_after.last_reason) == "sound:mining_strike",
		"guard: %s(%.2f) -> %s(%.2f) reason=%s lkp=%s" % [
			String(guard_before.state), float(guard_before.awareness),
			String(guard_after.state), float(guard_after.awareness),
			String(guard_after.last_reason), str(guard_after.last_known_pos),
		])

	# 4. NEGATIVE CONTROLS: bare hands on iron vein, shovel on iron vein, tier-1 pickaxe on obsidian, bedrock y=0
	var iron_cell := Vector3i(15, 5, 48)
	var obs_cell := Vector3i(39, 5, 48)
	var bedrock_cell := Vector3i(14, 0, 14)
	var neg_hands := sess.cmd_excavate(0, iron_cell, "bare_hands", 80)
	var neg_shovel := sess.cmd_excavate(0, iron_cell, "iron_shovel", 80)
	var neg_tier := sess.cmd_excavate(0, obs_cell, "iron_pickaxe", 80)
	var neg_bedrock := sess.cmd_excavate(0, bedrock_cell, "deep_iron_pickaxe", 100)
	var neg_below := sess.cmd_excavate(0, Vector3i(14, -2, 14), "deep_iron_pickaxe", 100)
	var neg_clay_hands := sess.cmd_excavate(0, Vector3i(12, 3, 12), "bare_hands", 80)

	_check("SG1-NEG", "Bare hands on iron/clay, shovel on iron, tier-1 on obsidian & bedrock (y<=0) cleanly rejected",
		(not bool(neg_hands.ok)) and String(neg_hands.error).begins_with("wrong_tool:")
		and (not bool(neg_shovel.ok)) and String(neg_shovel.error).begins_with("wrong_tool:")
		and (not bool(neg_tier.ok)) and String(neg_tier.error).begins_with("insufficient_tool_tier:")
		and (not bool(neg_bedrock.ok)) and String(neg_bedrock.error) == "bedrock_protected"
		and (not bool(neg_below.ok)) and String(neg_below.error) == "bedrock_protected"
		and (not bool(neg_clay_hands.ok))
		and sess.volume.get_voxel(iron_cell.x, iron_cell.y, iron_cell.z) == DigMine.VOX_VEIN_IRON
		and sess.volume.get_voxel(obs_cell.x, obs_cell.y, obs_cell.z) == DigMine.VOX_VEIN_OBSIDIAN
		and sess.volume.get_voxel(bedrock_cell.x, bedrock_cell.y, bedrock_cell.z) == DigMine.VOX_BEDROCK,
		"errs=[%s, %s, %s, %s]" % [
			String(neg_hands.error), String(neg_tier.error),
			String(neg_bedrock.error), String(neg_clay_hands.error),
		])

	# 5. REGRESSION SG1-NEG: null/0x0x0 VoxelVolume, air/indestructible/unknown voxels, negative max_strikes & tick
	var dm_reg := DigMine.new(data, 5109, 0.25)
	DigMine.apply_palette(null)
	var r_null_vol := dm_reg.strike_voxel(0, null, Vector3i(5, 5, 5), "steel_pickaxe", 50)
	var r_zero_vol := dm_reg.strike_voxel(0, VoxelVolume.new(), Vector3i(5, 5, 5), "steel_pickaxe", 50)
	var r_air := dm_reg.strike_voxel(0, sess.volume, Vector3i(7, 3, 7), "iron_shovel", 50)
	sess.volume.set_voxel(3, 5, 3, DigMine.VOX_TORCH_GLOW)
	sess.volume.set_voxel(4, 5, 3, 99)
	var r_ind := dm_reg.strike_voxel(0, sess.volume, Vector3i(3, 5, 3), "deep_iron_pickaxe", 80)
	var r_unk_vox := dm_reg.strike_voxel(0, sess.volume, Vector3i(4, 5, 3), "deep_iron_pickaxe", 80)
	var r_neg_strikes := dm_reg.excavate_voxel(0, sess.volume, Vector3i(8, 3, 7), "iron_shovel", 50, null, 0, -5)
	var r_zero_strikes := dm_reg.excavate_voxel(0, sess.volume, Vector3i(8, 3, 7), "iron_shovel", 50, null, 0, 0)
	var r_neg_tick := dm_reg.strike_voxel(0, sess.volume, Vector3i(8, 3, 7), "iron_shovel", 50, null, -3)
	_check("SG1-NEG", "Null/empty VoxelVolume, air/indestructible/unknown voxels, <=0 max_strikes & negative tick rejected",
		(not bool(r_null_vol.ok)) and String(r_null_vol.error) == "null_volume"
		and (not bool(r_zero_vol.ok)) and String(r_zero_vol.error) == "out_of_bounds"
		and (not bool(r_air.ok)) and String(r_air.error) == "empty_voxel"
		and (not bool(r_ind.ok)) and String(r_ind.error) == "indestructible_voxel"
		and (not bool(r_unk_vox.ok)) and String(r_unk_vox.error).begins_with("unknown_voxel_id:")
		and (not bool(r_neg_strikes.ok)) and String(r_neg_strikes.error) == "invalid_max_strikes"
		and (not bool(r_zero_strikes.ok)) and String(r_zero_strikes.error) == "invalid_max_strikes"
		and (not bool(r_neg_tick.ok)) and String(r_neg_tick.error) == "invalid_tick"
		and sess.volume.get_voxel(8, 3, 7) == DigMine.VOX_TURF,
		"errs=[%s, %s, %s, %s, %s]" % [
			String(r_null_vol.error), String(r_air.error), String(r_ind.error),
			String(r_neg_strikes.error), String(r_neg_tick.error),
		])

	_mix_hash(sess.state_hash())


# ------------------------------------------------------------------ GATE SG2: Foraging & Hunting

func _gate_sg2_forage_hunt(data: SgData) -> void:
	var fh := ForageHunt.new(data, 5202, "autumn")

	# 1. Biome-differentiated foraging across all 6 canonical biomes
	var biome_sets: Dictionary = {}
	var all_valid_ing := true
	for bi in SgData.TARGET_BIOMES.size():
		var b_id := SgData.TARGET_BIOMES[bi]
		var found: Dictionary = {}
		for k in 12:
			var nid := bi * 100 + k
			var add_r := fh.add_forage_node(nid, b_id, Vector3(float(bi) * 5.0, 0.0, float(k)), "", 1, 60)
			if not bool(add_r.ok):
				all_valid_ing = false
				continue
			var iid := String((add_r.node as Dictionary).ingredient_id)
			if not data.has_ingredient(iid):
				all_valid_ing = false
			found[iid] = int(found.get(iid, 0)) + 1
		biome_sets[b_id] = found

	var underdeep_keys: Array = (biome_sets["underdeep"] as Dictionary).keys()
	var meadow_keys: Array = (biome_sets["temperate_meadow"] as Dictionary).keys()
	var deepwood_keys: Array = (biome_sets["deepwood"] as Dictionary).keys()
	var underdeep_only_fungus := true
	for uk: Variant in underdeep_keys:
		var cat := String(data.get_ingredient(String(uk)).get("category", ""))
		if cat != "fungus":
			underdeep_only_fungus = false
	var biomes_differ := (underdeep_keys != meadow_keys) and (meadow_keys != deepwood_keys)

	_check("SG2", "All 6 biomes yield distinct, verified data/crafting/ingredients.json wild flora pools",
		all_valid_ing and biomes_differ and underdeep_only_fungus and underdeep_keys.size() >= 2,
		"meadow=%s deepwood=%s underdeep=%s" % [str(meadow_keys), str(deepwood_keys), str(underdeep_keys)])

	# 2. Depletion, negative-control double-harvest block, season/skill yield scaling, & deterministic regrowth
	var regrow_fh := ForageHunt.new(data, 5203, "autumn")
	regrow_fh.add_forage_node(700, "deepwood", Vector3(2.0, 0.0, 2.0), "mushroom.common", 1, 45)
	var harv_autumn := regrow_fh.harvest_forage_node(0, 700, Vector3(2.5, 0.0, 2.0), 85)
	var harv_depleted := regrow_fh.harvest_forage_node(0, 700, Vector3(2.5, 0.0, 2.0), 85)
	regrow_fh.advance_ticks(20)
	var still_stubble := String(regrow_fh.get_forage_node(700).state) == "stubble"
	regrow_fh.advance_ticks(25) # total 45 ticks -> exact regrowth!
	var regrown_state := String(regrow_fh.get_forage_node(700).state)
	regrow_fh.set_season("winter")
	var harv_winter := regrow_fh.harvest_forage_node(0, 700, Vector3(2.5, 0.0, 2.0), 10)

	_check("SG2", "Forage node depletes to stubble, rejects early re-harvest, scales with season/skill, & regrows deterministically",
		bool(harv_autumn.ok) and bool(harv_autumn.verified_repo_id)
		and String(harv_autumn.node_state_after) == "stubble"
		and (not bool(harv_depleted.ok)) and String(harv_depleted.error) == "node_depleted"
		and still_stubble and regrown_state == "ready"
		and bool(harv_winter.ok) and int(harv_autumn.qty) > int(harv_winter.qty),
		"autumn_hi_skill=%d winter_lo_skill=%d depleted_err=%s regrown=%s" % [
			int(harv_autumn.qty), int(harv_winter.qty), String(harv_depleted.error), regrown_state
		])

	# 3. HUNTING (Stealth-integrated): Quiet crouched downwind stalk -> clean takedown -> field dress
	var hunt_clean := ForageHunt.new(data, 5204, "autumn")
	hunt_clean.set_wind_dir(Vector3(-1.0, 0.0, 0.0)) # wind blows from deer toward hunter (DOWNWIND!)
	hunt_clean.add_wildlife(1, "red_deer", "mixed_forest", Vector3(16.0, 0.0, 10.0), Vector3(1.0, 0.0, 0.0))
	var st_clean := StealthSim.new(5204, 0.25, 0.16)
	# Hunter crouches quietly downwind on grass approaching from behind to 9m bow range
	st_clean.set_actor_slot(0, Vector3(7.0, 0.0, 10.0), "crouch", true, "grass", 0.0, 0.7, 0.8, 70)
	for _t in 4:
		hunt_clean.advance_ticks(1)
		hunt_clean.step_wildlife(st_clean)
	var deer_pre_shot := hunt_clean.get_wildlife(1)
	var shot_res := hunt_clean.attempt_hunt_shot(0, 1, "bow", 65, st_clean)
	var dress_res := hunt_clean.field_dress(0, 1, Vector3(15.2, 0.0, 10.0), true, 65)
	var neg_redress := hunt_clean.field_dress(0, 1, Vector3(15.2, 0.0, 10.0), true, 65)
	var drop_map: Dictionary = {}
	var all_drops_verified := true
	for dr: Dictionary in (dress_res.get("drops", []) as Array):
		drop_map[String(dr.item_id)] = int(dr.qty)
		if not bool(dr.verified_repo_id):
			all_drops_verified = false

	_check("SG2", "Quiet crouched downwind stalk downs red_deer cleanly and field-dresses verified meat/fat/hide/bone",
		String(deer_pre_shot.state) == "grazing"
		and bool(shot_res.ok) and bool(shot_res.clean_stalk) and bool(shot_res.downed)
		and bool(dress_res.ok) and all_drops_verified
		and drop_map.has("meat.game") and drop_map.has("fat.animal")
		and drop_map.has("hide.raw") and drop_map.has("mon.bone")
		and (not bool(neg_redress.ok)) and String(neg_redress.error) == "already_dressed",
		"pre=%s dmg=%.1f drops=%s redress_err=%s" % [
			String(deer_pre_shot.state), float(shot_res.damage), str(drop_map), String(neg_redress.error)
		])

	# 4. HUNTING NEGATIVE CONTROL: Loud sprinting upwind torchlit hunter spooks deer away & leaves tracks!
	var hunt_loud := ForageHunt.new(data, 5204, "autumn")
	hunt_loud.set_wind_dir(Vector3(1.0, 0.0, 0.0)) # wind blows FROM hunter TOWARD deer (UPWIND!)
	hunt_loud.add_wildlife(1, "red_deer", "mixed_forest", Vector3(16.0, 0.0, 10.0), Vector3(-1.0, 0.0, 0.0))
	var st_loud := StealthSim.new(5204, 0.25, 0.65)
	st_loud.set_actor_slot(0, Vector3(7.0, 0.0, 10.0), "sprint", true, "gravel", 0.70, 1.4, 1.2, 15)
	var deer_start_pos: Vector3 = hunt_loud.get_wildlife(1).pos
	for _t in 3:
		hunt_loud.advance_ticks(1)
		hunt_loud.step_wildlife(st_loud)
	var deer_loud_after := hunt_loud.get_wildlife(1)
	var fled_dist := deer_start_pos.distance_to(deer_loud_after.pos as Vector3)
	var shot_fled := hunt_loud.attempt_hunt_shot(0, 1, "bow", 65, st_loud)
	var track_insp := hunt_loud.inspect_tracks(0, deer_start_pos, 3.0)

	_check("SG2-NEG", "Loud sprinting upwind torchlit approach spooks red_deer (fled + tracks) & blocks shot cleanly",
		String(deer_loud_after.state) == "fled" and fled_dist >= 7.0
		and (not bool(shot_fled.ok)) and String(shot_fled.error) == "target_fled"
		and (track_insp.found as Array).size() >= 1,
		"state=%s fled_dist=%.1fm shot_err=%s tracks=%d" % [
			String(deer_loud_after.state), fled_dist, String(shot_fled.error), (track_insp.found as Array).size()
		])

	# 5. REGRESSION SG2-NEG: NaN/negative reach, wounded flee direction away from shooter, persistent fled state, dead/no-knife guards
	var fh_reg := ForageHunt.new(data, 5209, "autumn")
	fh_reg.add_forage_node(1, "deepwood", Vector3(10.0, 0.0, 10.0), "mushroom.common", 1, 30)
	var r_nan_reach := fh_reg.harvest_forage_node(0, 1, Vector3(999.0, 0.0, 999.0), 50, NAN)
	var r_neg_reach := fh_reg.harvest_forage_node(0, 1, Vector3(10.0, 0.0, 10.0), 50, -2.0)
	var r_bad_node := fh_reg.add_forage_node(2, "deepwood", Vector3(2.0, 0.0, 2.0), "", 0, -5)
	var st_reg := StealthSim.new(5209, 0.25, 0.14)
	# Shooter at x=36 wounds aurochs at x=28 (hp=75) then hides -> aurochs must flee AWAY (-X, x < 28), NOT away from origin (0,0,0)!
	fh_reg.add_wildlife(11, "aurochs", "deepwood", Vector3(28.0, 0.0, 20.0), Vector3(-1.0, 0.0, 0.0))
	st_reg.set_actor_slot(0, Vector3(36.0, 0.0, 20.0), "stand", false, "grass", 0.0, 0.7, 0.7, 10)
	var w_wound := fh_reg.attempt_hunt_shot(0, 11, "bow", 10, st_reg, null)
	st_reg.set_actor_slot(0, Vector3(100.0, 0.0, 100.0), "crouch", false, "grass", 0.0, 0.7, 0.7, 80)
	fh_reg.step_wildlife(st_reg, null)
	var pos_flee_1: Vector3 = fh_reg.get_wildlife(11).pos
	var st_flee_1 := String(fh_reg.get_wildlife(11).state)
	for _t in 20:
		fh_reg.advance_ticks(1)
		fh_reg.step_wildlife(st_reg, null)
	var st_flee_20 := String(fh_reg.get_wildlife(11).state)
	var r_shoot_downed := hunt_clean.attempt_hunt_shot(0, 1, "bow", 65, st_clean)
	fh_reg.add_wildlife(12, "fox", "mixed_forest", Vector3(5.0, 0.0, 5.0), Vector3(1.0, 0.0, 0.0))
	st_reg.set_actor_slot(0, Vector3(2.0, 0.0, 5.0), "crouch", false, "grass", 0.0, 0.7, 0.7, 80)
	var r_down_fox := fh_reg.attempt_hunt_shot(0, 12, "bow", 80, st_reg, null)
	var r_no_knife := fh_reg.field_dress(0, 12, Vector3(5.0, 0.0, 5.0), false, 50)
	_check("SG2-NEG", "NaN/<=0 reach rejected; wounded prey flees away from shooter & stays fled; dead shot & no-knife rejected",
		(not bool(r_nan_reach.ok)) and String(r_nan_reach.error) == "invalid_reach"
		and (not bool(r_neg_reach.ok)) and String(r_neg_reach.error) == "invalid_reach"
		and (not bool(r_bad_node.ok))
		and bool(w_wound.ok) and (not bool(w_wound.downed))
		and pos_flee_1.x < 24.0 and st_flee_1 == "fled" and st_flee_20 == "fled"
		and (not bool(r_shoot_downed.ok)) and String(r_shoot_downed.error) == "target_already_downed"
		and bool(r_down_fox.downed) and (not bool(r_no_knife.ok)) and String(r_no_knife.error) == "knife_required",
		"flee_x=28.0->%.1f state=%s->%s errs=[%s, %s, %s]" % [
			pos_flee_1.x, st_flee_1, st_flee_20,
			String(r_nan_reach.error), String(r_shoot_downed.error), String(r_no_knife.error),
		])

	_mix_hash(hunt_clean.state_hash())
	_mix_hash(hunt_loud.state_hash())
	_mix_hash(fh_reg.state_hash())


# ------------------------------------------------------------------ GATE SG3: Full Stealth (Light, Occlusion, Sound, Decay)

func _gate_sg3_full_stealth() -> void:
	# ---- SG3a: Light Exposure (Shadow/Roofed Crouch vs Torchlit Open Ground)
	var vol_light := VoxelVolume.new()
	vol_light.create(Vector3i(64, 24, 64))
	vol_light.fill_box(Vector3i(0, 0, 0), Vector3i(64, 2, 64), DigMine.VOX_STONE)
	# Roofed shadow alcove around x=16..28, z=32..44 (world x=4..7m, z=8..11m), ceiling at y=10..12
	vol_light.fill_box(Vector3i(16, 10, 32), Vector3i(28, 12, 44), DigMine.VOX_STONE)
	# Side wall blocking torch light from alcove (x=28..30, y=2..11, z=32..44)
	vol_light.fill_box(Vector3i(28, 2, 32), Vector3i(30, 11, 44), DigMine.VOX_STONE)

	var st_a := StealthSim.new(5301, 0.25, 0.14)
	# Bright wall torch illuminating the open ground at (10.0, 2.0, 9.5)
	st_a.add_light(1, Vector3(10.0, 2.0, 9.5), 7.5, 1.0, "torch", true)
	# Guard 1 looking into shadow alcove (5.5m away) & Guard 2 looking at torchlit open ground (5.5m away)
	st_a.add_observer(1, "AlcoveGuard", "guard", Vector3(5.5, 0.5, 4.0), Vector3(0.0, 0.0, 1.0), 95.0, 16.0, 14.0)
	st_a.add_observer(2, "CourtyardGuard", "guard", Vector3(10.0, 0.5, 4.0), Vector3(0.0, 0.0, 1.0), 95.0, 16.0, 14.0)
	# Slot 0 crouching in roofed shadow alcove; Slot 1 standing in torchlit courtyard at exact same 5.5m range!
	st_a.set_actor_slot(0, Vector3(5.5, 0.5, 9.5), "crouch", false, "stone", 0.0, 0.8, 0.75, 55)
	st_a.set_actor_slot(1, Vector3(10.0, 0.5, 9.5), "stand", false, "stone", 0.0, 1.0, 1.0, 55)

	var exp_shadow := st_a.compute_light_exposure(0, vol_light)
	var exp_lit := st_a.compute_light_exposure(1, vol_light)
	st_a.step_ticks(6, vol_light)
	var al_shadow := st_a.get_observer_alert(1, 0)
	var al_lit := st_a.get_observer_alert(2, 1)

	_check("SG3a", "Light Exposure: torchlit open ground alerts guard while roofed shadow crouch stays hidden",
		float(exp_lit.exposure) > float(exp_shadow.exposure) * 6.0
		and float(exp_shadow.roof_cover) >= 0.9
		and String(al_shadow.state) == "unaware" and is_zero_approx(float(al_shadow.awareness))
		and String(al_lit.state) == "alerted" and float(al_lit.awareness) >= 0.90,
		"shadow_exp=%.3f(roof=%.2f)->%s | lit_exp=%.3f->%s(aw=%.2f)" % [
			float(exp_shadow.exposure), float(exp_shadow.roof_cover), String(al_shadow.state),
			float(exp_lit.exposure), String(al_lit.state), float(al_lit.awareness),
		])

	# ---- SG3b: Live VoxelVolume Wall Occlusion (Solid Wall Blocks Detection; Removing Wall Triggers Alert!)
	var vol_occ := VoxelVolume.new()
	vol_occ.create(Vector3i(64, 24, 64))
	vol_occ.fill_box(Vector3i(0, 0, 0), Vector3i(64, 2, 64), DigMine.VOX_STONE)
	# Solid stone wall right between Guard at (8m, 0.5m, 4m) and Actor at (8m, 0.5m, 9m): z=26..28 (6.5..7.0m)
	vol_occ.fill_box(Vector3i(24, 2, 26), Vector3i(40, 12, 28), DigMine.VOX_STONE)

	var st_b := StealthSim.new(5302, 0.25, 0.85) # bright daylight so ONLY the voxel wall hides the actor!
	st_b.add_observer(10, "WallGuard", "guard", Vector3(8.0, 0.5, 4.0), Vector3(0.0, 0.0, 1.0), 95.0, 16.0, 14.0)
	st_b.set_actor_slot(0, Vector3(8.0, 0.5, 9.0), "stand", false, "stone", 0.0, 1.0, 1.0, 30)
	var los_blocked := st_b.evaluate_sight(10, 0, vol_occ)
	st_b.step_ticks(6, vol_occ)
	var al_blocked := st_b.get_observer_alert(10, 0)

	# Now carve a window through the live VoxelVolume wall!
	vol_occ.fill_box(Vector3i(30, 3, 26), Vector3i(35, 10, 28), DigMine.VOX_AIR)
	var los_open := st_b.evaluate_sight(10, 0, vol_occ)
	st_b.step_ticks(6, vol_occ)
	var al_open := st_b.get_observer_alert(10, 0)

	_check("SG3b", "Voxel Wall Occlusion: intact VoxelVolume wall blocks LOS; carving wall opens LOS & triggers alerted",
		(not bool(los_blocked.has_los)) and int(los_blocked.solid_count) > 0
		and String(al_blocked.state) == "unaware"
		and bool(los_open.has_los) and int(los_open.solid_count) == 0
		and String(al_open.state) == "alerted",
		"blocked(solid=%d)->%s | carved(solid=%d)->%s(aw=%.2f)" % [
			int(los_blocked.solid_count), String(al_blocked.state),
			int(los_open.solid_count), String(al_open.state), float(al_open.awareness),
		])

	# ---- SG3c: Sound Propagation (Quiet Crouch Grass vs Loud Sprint Gravel & Mining Noise; Guard Facing Away!)
	var vol_snd := VoxelVolume.new()
	vol_snd.create(Vector3i(64, 24, 64))
	vol_snd.fill_box(Vector3i(0, 0, 0), Vector3i(64, 2, 64), DigMine.VOX_STONE)

	var st_quiet := StealthSim.new(5303, 0.25, 0.14)
	st_quiet.add_observer(20, "BackGuard", "guard", Vector3(8.0, 0.5, 10.0), Vector3(0.0, 0.0, 1.0), 90.0, 14.0, 14.0)
	st_quiet.set_actor_slot(0, Vector3(8.0, 0.5, 4.5), "crouch", true, "grass", 0.0, 0.7, 0.8, 60)
	st_quiet.step_ticks(4, vol_snd)
	var al_quiet := st_quiet.get_observer_alert(20, 0)

	# Verify floor material footstep loudness ordering: grass < wood < stone < gravel < water
	var st_mat := StealthSim.new(5304, 0.25, 0.14)
	st_mat.set_actor_slot(0, Vector3(2, 0.5, 2), "stand", true, "grass")
	var l_grass := float(st_mat.compute_footstep_sound(0).loudness)
	st_mat.set_actor_slot(0, Vector3(2, 0.5, 2), "stand", true, "wood")
	var l_wood := float(st_mat.compute_footstep_sound(0).loudness)
	st_mat.set_actor_slot(0, Vector3(2, 0.5, 2), "stand", true, "stone")
	var l_stone := float(st_mat.compute_footstep_sound(0).loudness)
	st_mat.set_actor_slot(0, Vector3(2, 0.5, 2), "stand", true, "gravel")
	var l_gravel := float(st_mat.compute_footstep_sound(0).loudness)
	st_mat.set_actor_slot(0, Vector3(2, 0.5, 2), "stand", true, "water")
	var l_water := float(st_mat.compute_footstep_sound(0).loudness)

	var st_sprint := StealthSim.new(5303, 0.25, 0.14)
	var guard_start := Vector3(8.0, 0.5, 10.0)
	st_sprint.add_observer(20, "BackGuard", "guard", guard_start, Vector3(0.0, 0.0, 1.0), 90.0, 14.0, 14.0)
	var sprint_origin := Vector3(8.0, 0.5, 4.5)
	st_sprint.set_actor_slot(0, sprint_origin, "sprint", true, "gravel", 0.0, 1.2, 1.0, 20)
	st_sprint.step_ticks(1, vol_snd)
	var al_sprint := st_sprint.get_observer_alert(20, 0)
	# Stop moving & step 2 more ticks so guard walks toward the sound origin to investigate!
	st_sprint.set_actor_slot(0, Vector3(1.0, 0.5, 1.0), "crouch", false, "grass", 0.0, 0.7, 0.8, 60)
	st_sprint.step_ticks(2, vol_snd)
	var guard_moved_pos: Vector3 = st_sprint.get_observer(20).pos
	var moved_closer := guard_moved_pos.distance_to(sprint_origin) < guard_start.distance_to(sprint_origin) - 0.5

	_check("SG3c", "Sound Propagation: grass<wood<stone<gravel<water; crouch stays unaware; gravel sprint sends facing-away guard searching",
		l_grass < l_wood and l_wood < l_stone and l_stone < l_gravel and l_gravel < l_water
		and String(al_quiet.state) == "unaware" and is_zero_approx(float(al_quiet.awareness))
		and String(al_sprint.state) == "searching"
		and (al_sprint.last_known_pos as Vector3).distance_to(sprint_origin) < 0.01
		and moved_closer,
		"floors=%.2f<%.2f<%.2f<%.2f<%.2f | quiet=%s | sprint=%s guard=%s->%s" % [
			l_grass, l_wood, l_stone, l_gravel, l_water,
			String(al_quiet.state), String(al_sprint.state),
			str(guard_start), str(guard_moved_pos),
		])

	# ---- SG3d: Alert Decay Back to Unaware After Breaking LOS
	# Put actor back behind intact wall in st_b and verify alerted -> searching -> suspicious -> unaware!
	vol_occ.fill_box(Vector3i(30, 3, 26), Vector3i(35, 10, 28), DigMine.VOX_STONE)
	st_b.set_actor_slot(0, Vector3(8.0, 0.5, 9.0), "crouch", false, "grass", 0.0, 0.7, 0.8, 60)
	var states_seen: Array[String] = [String(st_b.get_observer_alert(10, 0).state)]
	for _t in 35:
		st_b.step_tick(vol_occ)
		var cur_st := String(st_b.get_observer_alert(10, 0).state)
		if states_seen[states_seen.size() - 1] != cur_st:
			states_seen.append(cur_st)
	var al_decayed := st_b.get_observer_alert(10, 0)

	_check("SG3d", "Alert State Machine decays smoothly alerted -> searching -> suspicious -> unaware when LOS breaks",
		String(al_decayed.state) == "unaware" and is_zero_approx(float(al_decayed.awareness))
		and states_seen.has("alerted") and states_seen.has("searching")
		and states_seen.has("suspicious") and states_seen.has("unaware"),
		"ladder=%s final_aw=%.2f" % [" -> ".join(states_seen), float(al_decayed.awareness)])

	# ---- SG3-NEG: True 3D DDA (1-vox wall, <0.35 short ray, 0.14-vox corner graze, diagonal seal), vertical FOV/range, <=0 observer params
	var st_neg := StealthSim.new(5309, 0.25, 0.90)
	var bad_fov0 := st_neg.add_observer(1, "F0", "guard", Vector3(2, 0, 2), Vector3(0, 0, 1), 0.0, 16.0, 14.0)
	var bad_fov_neg := st_neg.add_observer(2, "FN", "guard", Vector3(2, 0, 2), Vector3(0, 0, 1), -30.0, 16.0, 14.0)
	var bad_sight0 := st_neg.add_observer(3, "S0", "guard", Vector3(2, 0, 2), Vector3(0, 0, 1), 90.0, 0.0, 14.0)
	var bad_hear_neg := st_neg.add_observer(4, "HN", "guard", Vector3(2, 0, 2), Vector3(0, 0, 1), 90.0, 16.0, -5.0)
	var bad_actor_neg := st_neg.set_actor_slot(9, Vector3(1, 0, 1), "stand", false, "stone", -0.5, -1.0, -1.0, 40)

	var vol_dda := VoxelVolume.new()
	vol_dda.create(Vector3i(32, 16, 32))
	# True 1-voxel-thick wall at x=20 (inclusive box 20..20!)
	vol_dda.fill_box(Vector3i(20, 0, 0), Vector3i(20, 12, 31), DigMine.VOX_STONE)
	var dda_thin := st_neg.has_voxel_los(vol_dda, Vector3(4.5, 1.5, 4.0), Vector3(5.8, 1.5, 4.0))
	var dda_short := st_neg.has_voxel_los(vol_dda, Vector3(4.98, 1.5, 4.0), Vector3(5.05, 1.5, 4.0))
	# Single 1-voxel pillar at (10, 0..12, 10) grazed by 0.14-vox chord
	vol_dda.fill_box(Vector3i(10, 0, 10), Vector3i(10, 12, 10), DigMine.VOX_STONE)
	var dda_graze := st_neg.has_voxel_los(vol_dda, Vector3(9.0 * 0.25, 1.5, 11.1 * 0.25), Vector3(11.1 * 0.25, 1.5, 9.0 * 0.25))
	# Sealed diagonal corner: two 1-voxel walls touching only at corner (4,y,5) & (5,y,4)
	vol_dda.fill_box(Vector3i(4, 0, 5), Vector3i(4, 12, 5), DigMine.VOX_STONE)
	vol_dda.fill_box(Vector3i(5, 0, 4), Vector3i(5, 12, 4), DigMine.VOX_STONE)
	var dda_diag_seal := st_neg.has_voxel_los(vol_dda, Vector3(4.5 * 0.25, 1.5, 4.5 * 0.25), Vector3(5.5 * 0.25, 1.5, 5.5 * 0.25))
	# Vertical elevation: actor 25m and 8m straight above ground guard must NOT be visible!
	st_neg.add_observer(50, "VertGuard", "guard", Vector3(4.0, 0.5, 4.0), Vector3(0.0, 0.0, 1.0), 90.0, 16.0, 14.0)
	st_neg.set_actor_slot(0, Vector3(4.0, 25.5, 4.0), "stand", false, "stone", 0.0, 1.0, 1.0, 40)
	st_neg.set_actor_slot(1, Vector3(4.0, 8.5, 4.0), "stand", false, "stone", 0.0, 1.0, 1.0, 40)
	var sv_25m := st_neg.evaluate_sight(50, 0, null)
	var sv_8m := st_neg.evaluate_sight(50, 1, null)

	_check("SG3-NEG", "True 3D DDA blocks 1-vox wall/short/graze/diagonal corner; vertical elevation & <=0 observer params rejected",
		(not bad_fov0) and (not bad_fov_neg) and (not bad_sight0) and (not bad_hear_neg) and (not bad_actor_neg)
		and (not bool(dda_thin.clear)) and int(dda_thin.solid_count) == 1
		and (not bool(dda_short.clear)) and int(dda_short.solid_count) == 1
		and (not bool(dda_graze.clear)) and int(dda_graze.solid_count) == 1
		and (not bool(dda_diag_seal.clear))
		and (not bool(sv_25m.visible)) and float(sv_25m.dist) > 20.0
		and (not bool(sv_8m.visible)) and (not bool(sv_8m.in_cone)),
		"1vox=%d short=%d graze=%d diag_solid=%d overhead_vis=[%s,%s]" % [
			int(dda_thin.solid_count), int(dda_short.solid_count),
			int(dda_graze.solid_count), int(dda_diag_seal.solid_count),
			str(sv_25m.visible), str(sv_8m.visible),
		])

	_mix_hash(st_a.state_hash())
	_mix_hash(st_b.state_hash())
	_mix_hash(st_sprint.state_hash())
	_mix_hash(st_neg.state_hash())


# ------------------------------------------------------------------ GATE SG4: Pickpocketing & Crime Attribution

func _gate_sg4_pickpocket(data: SgData) -> void:
	var sess := SgSession.new(data, 5401, Vector3i(64, 24, 64), 0.25)
	sess.volume.fill_box(Vector3i(0, 0, 0), Vector3i(64, 2, 64), DigMine.VOX_STONE)
	# Privacy wall between merchant stall and guard watchpost (initially intact for silent test)
	sess.volume.fill_box(Vector3i(32, 2, 16), Vector3i(34, 12, 48), DigMine.VOX_STONE)
	sess.stealth.set_ambient_light(0.14)

	# Merchant at (5.0, 0.5, 8.0) facing +Z; Guard behind wall at (11.0, 0.5, 8.0) facing -X
	sess.stealth.add_observer(200, "MerchantBram", "merchant", Vector3(5.0, 0.5, 8.0), Vector3(0.0, 0.0, 1.0), 90.0, 14.0, 12.0)
	sess.stealth.add_observer(201, "MarketGuard", "guard", Vector3(11.0, 0.5, 8.0), Vector3(-1.0, 0.0, 0.0), 95.0, 16.0, 14.0)
	sess.pickpocket.set_npc_pocket(200, [
		{item_id = "merchant_key", name = "Strongbox Key", crafting_id = "", weight_kg = 0.12, value_cp = 35, kind = "key"},
		{item_id = "silver_ring", name = "Silver Signet", crafting_id = "noble.silver", weight_kg = 0.18, value_cp = 60, kind = "jewel"},
		{item_id = "coin_pouch", name = "Heavy Coin Pouch", crafting_id = "", weight_kg = 0.85, value_cp = 90, kind = "coin"},
	])

	# 1. Hidden crouched high-skill pickpocket behind unaware merchant in shadow -> SILENT SUCCESS!
	sess.join_slot(0, Vector3(5.0, 0.5, 6.8), "crouch", 90)
	var silent_res := sess.cmd_pickpocket(0, 200, "merchant_key", 90)
	var merch_after_silent := sess.stealth.get_observer_alert(200, 0)
	var slot0_stolen: Array = sess.get_slot_ledger(0).stolen_items
	# Also verify silent reverse-pickpocket planting (GAPS G-16 framing tool)
	var plant_res := sess.pickpocket.attempt_plant(0, 200, {item_id = "stolen_brooch", name = "Marked Brooch", weight_kg = 0.1, value_cp = 20}, sess.stealth, sess.volume, sess.current_tick, 90)
	var merch_pocket_after_plant := sess.pickpocket.get_npc_pocket(200)
	var has_planted := false
	for pi: Dictionary in merch_pocket_after_plant:
		if String(pi.item_id) == "stolen_brooch" and int(pi.get("planted_by_slot", -1)) == 0:
			has_planted = true

	_check("SG4", "Hidden high-skill pickpocket silently transfers merchant_key & plants framed item without alerting target",
		bool(silent_res.ok) and bool(silent_res.succeeded) and not bool(silent_res.caught)
		and bool(plant_res.ok) and has_planted
		and String(merch_after_silent.state) == "unaware"
		and slot0_stolen.size() == 1 and String((slot0_stolen[0] as Dictionary).item_id) == "merchant_key"
		and bool((slot0_stolen[0] as Dictionary).stolen)
		and sess.pickpocket.get_slot_bounty(0) == 0 and sess.pickpocket.crime_log.is_empty(),
		"chance=%.2f roll=%.2f planted=%s merch=%s bounty=%d" % [
			float(silent_res.chance), float(silent_res.roll), str(has_planted),
			String(merch_after_silent.state), sess.pickpocket.get_slot_bounty(0)
		])

	# 2. Remove privacy wall + illuminate courtyard -> Guard witnesses pickpocket attempt -> FAILURE + CRIME ATTRIBUTION!
	sess.volume.fill_box(Vector3i(32, 2, 16), Vector3i(34, 12, 48), DigMine.VOX_AIR)
	sess.stealth.add_light(10, Vector3(6.0, 2.2, 7.5), 9.0, 1.0, "torch", true)
	sess.stealth.set_actor_slot(0, Vector3(5.0, 0.5, 6.8), "stand", false, "stone", 0.0, 1.0, 1.0, 35)
	var caught_res := sess.cmd_pickpocket(0, 200, "coin_pouch", 35)
	var merch_after_caught := sess.stealth.get_observer_alert(200, 0)
	var guard_after_caught := sess.stealth.get_observer_alert(201, 0)
	var crime: Dictionary = caught_res.get("crime", {})

	_check("SG4", "Witnessed lit pickpocket fails, alerts merchant & guard, and logs M2/M4 Theft witness record",
		(not bool(caught_res.ok)) and bool(caught_res.caught) and bool(caught_res.witnessed)
		and String(merch_after_caught.state) == "alerted"
		and String(guard_after_caught.state) == "alerted"
		and String(crime.get("deed_kind", "")) == "Theft"
		and String(crime.get("subtype", "")) == "pickpocket"
		and int(crime.get("offender_slot", -1)) == 0
		and int(crime.get("hops", -1)) == 0 and bool(crime.get("traced", false))
		and int(crime.get("fine_cp", 0)) >= 15
		and (crime.get("witness_ids", []) as Array).has(200)
		and (crime.get("witness_ids", []) as Array).has(201)
		and sess.pickpocket.get_slot_bounty(0) == int(crime.fine_cp),
		"err=%s witnesses=%s fine=%dcp bounty=%dcp" % [
			String(caught_res.error), str(crime.get("witness_ids", [])),
			int(crime.get("fine_cp", 0)), sess.pickpocket.get_slot_bounty(0),
		])

	# 3. NEGATIVE CONTROLS: repeat pickpocket on alerted target, far target, nonexistent item/NPC
	var neg_alerted := sess.cmd_pickpocket(0, 200, "silver_ring", 95)
	# Register second merchant far away (distance > 2.25m)
	sess.stealth.add_observer(202, "FarMerchant", "merchant", Vector3(13.0, 0.5, 13.0), Vector3(0.0, 0.0, 1.0))
	sess.pickpocket.set_npc_pocket(202, [{item_id = "herb_satchel", name = "Herb Satchel", weight_kg = 0.2, value_cp = 15}])
	var neg_far := sess.cmd_pickpocket(0, 202, "herb_satchel", 95)
	var neg_missing := sess.cmd_pickpocket(0, 202, "nonexistent_gem", 95)
	var neg_ghost_npc := sess.cmd_pickpocket(0, 9999, "merchant_key", 95)

	_check("SG4-NEG", "Alerted target, far target (>2.25m), nonexistent item & unknown NPC all cleanly rejected",
		(not bool(neg_alerted.ok)) and String(neg_alerted.error) == "target_alerted"
		and (not bool(neg_far.ok)) and String(neg_far.error) == "too_far"
		and (not bool(neg_missing.ok)) and String(neg_missing.error).begins_with("item_not_in_pocket:")
		and (not bool(neg_ghost_npc.ok)) and String(neg_ghost_npc.error).begins_with("unknown_npc:"),
		"errs=[%s, %s, %s, %s]" % [
			String(neg_alerted.error), String(neg_far.error),
			String(neg_missing.error), String(neg_ghost_npc.error),
		])

	# 4. REGRESSION SG4-NEG: Wall/elevation pickpocket blocks, NaN/neg weight & value, front-lit plant caught, unowned vs owned cmd_plant!
	var pps := SgSession.new(data, 5409, Vector3i(48, 24, 48), 0.25)
	pps.volume.fill_box(Vector3i(0, 0, 0), Vector3i(48, 2, 48), DigMine.VOX_STONE)
	pps.volume.fill_box(Vector3i(20, 2, 0), Vector3i(20, 14, 47), DigMine.VOX_STONE) # 1-vox stone wall at x=5.0..5.25
	pps.stealth.set_ambient_light(0.14)
	pps.stealth.add_observer(1, "WallMerch", "merchant", Vector3(5.6, 0.5, 6.0), Vector3(1.0, 0.0, 0.0))
	pps.pickpocket.set_npc_pocket(1, [{item_id = "gold_key", name = "Gold Key", weight_kg = 0.1, value_cp = 50}])
	pps.join_slot(0, Vector3(4.6, 0.5, 6.0), "crouch", 95) # opposite side of stone wall, 1.0m away
	pps.join_slot(1, Vector3(5.6, 10.5, 6.0), "crouch", 95) # 10m directly above
	var r_pp_wall := pps.cmd_pickpocket(0, 1, "gold_key", 95)
	var r_pp_roof := pps.cmd_pickpocket(1, 1, "gold_key", 95)
	var r_bad_w := pps.pickpocket.set_npc_pocket(2, [{item_id = "x", weight_kg = -1.0, value_cp = 10}])
	var r_bad_v := pps.pickpocket.set_npc_pocket(2, [{item_id = "x", weight_kg = 0.2, value_cp = -5}])
	# Test SgSession.cmd_plant ownership enforcement (unowned rejected; stolen item planted & deducted cleanly!)
	pps.stealth.add_observer(3, "ShadowMerch", "merchant", Vector3(2.0, 0.5, 6.0), Vector3(0.0, 0.0, 1.0))
	pps.pickpocket.set_npc_pocket(3, [{item_id = "guild_badge", name = "Guild Badge", weight_kg = 0.1, value_cp = 25}])
	pps.join_slot(2, Vector3(2.0, 0.5, 5.0), "crouch", 95) # behind ShadowMerch in shadow
	var r_plant_unowned := pps.cmd_plant(2, 3, "fake_unowned_ring", 95)
	var r_steal_badge := pps.cmd_pickpocket(2, 3, "guild_badge", 95)
	var r_plant_owned := pps.cmd_plant(2, 3, "guild_badge", 95)
	var r_plant_nan := pps.pickpocket.attempt_plant(2, 3, {item_id = "nan_item", weight_kg = NAN, value_cp = 10}, pps.stealth, pps.volume, 0, 95)
	# Front-lit plant must be caught & log Theft(plant) crime!
	pps.stealth.set_ambient_light(0.90)
	pps.stealth.add_observer(4, "FrontMerch", "merchant", Vector3(9.0, 0.5, 9.0), Vector3(0.0, 0.0, 1.0))
	pps.join_slot(3, Vector3(9.0, 0.5, 10.2), "stand", 95)
	var r_plant_front := pps.pickpocket.attempt_plant(3, 4, {item_id = "marked_coin", weight_kg = 0.1, value_cp = 20}, pps.stealth, pps.volume, 0, 95)

	_check("SG4-NEG", "Wall/elevation pickpocket blocked; NaN/neg item rejected; cmd_plant enforces ownership; front-lit plant caught",
		(not bool(r_pp_wall.ok)) and String(r_pp_wall.error) == "line_of_sight_blocked"
		and (not bool(r_pp_roof.ok)) and String(r_pp_roof.error) == "too_far"
		and (not r_bad_w) and (not r_bad_v)
		and (not bool(r_plant_unowned.ok)) and String(r_plant_unowned.error) == "item_not_owned:fake_unowned_ring"
		and bool(r_steal_badge.ok) and bool(r_plant_owned.ok)
		and (pps.get_slot_ledger(2).stolen_items as Array).is_empty()
		and (not bool(r_plant_nan.ok)) and String(r_plant_nan.error) == "invalid_plant_weight"
		and (not bool(r_plant_front.ok)) and bool(r_plant_front.caught)
		and String((r_plant_front.crime as Dictionary).get("subtype", "")) == "plant",
		"wall=%s roof=%s unowned=%s owned_plant=%s front=%s" % [
			String(r_pp_wall.error), String(r_pp_roof.error),
			String(r_plant_unowned.error), str(r_plant_owned.ok), String(r_plant_front.error),
		])

	_mix_hash(sess.state_hash())
	_mix_hash(pps.state_hash())


# ------------------------------------------------------------------ GATE SG5: 2-Player Isolation & Static Lint

func _gate_sg5_multiplayer_and_lint(data: SgData) -> void:
	# 1. Forward isolation: Slot 0 mines, gets spotted by guard, fails pickpocket -> Slot 1 stays 100% hidden & isolated!
	var sess := SgSession.new(data, 5501, Vector3i(64, 24, 64), 0.25)
	_build_test_volume(sess.volume)
	# Build roofed shadow alcove for Slot 1 at x=4..7m, z=2..5m (vox x=16..28, z=8..20), walled off from torch
	sess.volume.fill_box(Vector3i(16, 10, 8), Vector3i(28, 12, 20), DigMine.VOX_STONE)
	sess.volume.fill_box(Vector3i(28, 2, 8), Vector3i(30, 11, 20), DigMine.VOX_STONE)
	sess.freeze_base_volume()

	sess.stealth.set_ambient_light(0.12)
	sess.stealth.add_light(1, Vector3(11.0, 2.0, 10.0), 8.5, 1.0, "torch", true)
	sess.stealth.add_observer(300, "YardGuard", "guard", Vector3(11.0, 0.75, 5.0), Vector3(0.0, 0.0, 1.0), 95.0, 16.0, 14.0)
	# Merchant faces AWAY (+Z) so he starts unaware while YardGuard watches Slot 0 in torchlight!
	sess.stealth.add_observer(301, "YardMerchant", "merchant", Vector3(11.0, 0.75, 10.8), Vector3(0.0, 0.0, 1.0), 95.0, 14.0, 12.0)
	sess.pickpocket.set_npc_pocket(301, [{item_id = "guild_seal", name = "Guild Seal", weight_kg = 0.5, value_cp = 75}])
	sess.forage_hunt.add_forage_node(801, "mixed_forest", Vector3(5.2, 0.75, 3.5), "herb.mild", 2, 60)
	# Two separate deer: wind blows +X so Slot 0 (x=11) is upwind of deer 901 (x=14 -> spooks),
	# while Slot 1 (x=5.2 crouched in shadow) is downwind of deer 902 (x=1.5 -> stays peacefully grazing!)
	sess.forage_hunt.set_wind_dir(Vector3(1.0, 0.0, 0.0))
	sess.forage_hunt.add_wildlife(901, "red_deer", "mixed_forest", Vector3(14.0, 0.75, 9.8), Vector3(-1.0, 0.0, 0.0))
	sess.forage_hunt.add_wildlife(902, "red_deer", "mixed_forest", Vector3(1.5, 0.75, 2.5), Vector3(-1.0, 0.0, 0.0))

	# Slot 0 stands brightly lit right in front of Guard & behind Merchant; Slot 1 crouches quietly in roofed shadow alcove!
	sess.join_slot(0, Vector3(11.0, 0.75, 9.8), "stand", 25)
	sess.join_slot(1, Vector3(5.2, 0.75, 3.5), "crouch", 80)

	# Slot 0 fails witnessed pickpocket -> alerts YardMerchant + YardGuard & logs Theft bounty for Slot 0 ONLY!
	var pp0 := sess.cmd_pickpocket(0, 301, "guild_seal", 20)
	var mine0 := sess.cmd_excavate(0, Vector3i(14, 5, 48), "steel_pickaxe", 50)
	var forage1 := sess.cmd_forage(1, 801, 75)
	sess.step_ticks(6)

	var g_s0 := sess.stealth.get_observer_alert(300, 0)
	var g_s1 := sess.stealth.get_observer_alert(300, 1)
	var m_s0 := sess.stealth.get_observer_alert(301, 0)
	var m_s1 := sess.stealth.get_observer_alert(301, 1)

	_check("SG5", "2-Player Isolation (Slot 0 noisy/spotted/bountied vs Slot 1 hidden/foraging): zero cross-slot leak",
		String(g_s0.state) == "alerted" and String(m_s0.state) == "alerted"
		and String(g_s1.state) == "unaware" and is_zero_approx(float(g_s1.awareness))
		and String(m_s1.state) == "unaware" and is_zero_approx(float(m_s1.awareness))
		and (not bool(pp0.ok)) and bool(pp0.caught) and bool(mine0.ok) and bool(forage1.ok)
		and sess.pickpocket.get_slot_bounty(0) == 150 and sess.pickpocket.get_slot_bounty(1) == 0
		and sess.get_slot_item_qty(0, "ferrous.bloom") >= 2 and sess.get_slot_item_qty(1, "ferrous.bloom") == 0
		and sess.get_slot_item_qty(1, "herb.mild") >= 1 and sess.get_slot_item_qty(0, "herb.mild") == 0
		and String(sess.forage_hunt.get_wildlife(902).state) == "grazing",
		"s0(guard=%s,bounty=%d,iron=%d) | s1(guard=%s,aw=%.2f,bounty=%d,herb=%d,deer902=%s)" % [
			String(g_s0.state), sess.pickpocket.get_slot_bounty(0), sess.get_slot_item_qty(0, "ferrous.bloom"),
			String(g_s1.state), float(g_s1.awareness), sess.pickpocket.get_slot_bounty(1), sess.get_slot_item_qty(1, "herb.mild"),
			String(sess.forage_hunt.get_wildlife(902).state),
		])

	# 2. Reverse isolation: Slot 1 spotted & pickpockets while Slot 0 stays hidden in alcove!
	var rev := SgSession.new(data, 5502, Vector3i(64, 24, 64), 0.25)
	_build_test_volume(rev.volume)
	rev.volume.fill_box(Vector3i(16, 10, 8), Vector3i(28, 12, 20), DigMine.VOX_STONE)
	rev.volume.fill_box(Vector3i(28, 2, 8), Vector3i(30, 11, 20), DigMine.VOX_STONE)
	rev.stealth.set_ambient_light(0.12)
	rev.stealth.add_light(1, Vector3(11.0, 2.0, 10.0), 8.5, 1.0, "torch", true)
	rev.stealth.add_observer(300, "YardGuard", "guard", Vector3(11.0, 0.75, 5.0), Vector3(0.0, 0.0, 1.0), 95.0, 16.0, 14.0)
	rev.join_slot(0, Vector3(5.2, 0.75, 3.5), "crouch", 80)
	rev.join_slot(1, Vector3(11.0, 0.75, 9.8), "stand", 25)
	rev.step_ticks(6)
	var rg_s0 := rev.stealth.get_observer_alert(300, 0)
	var rg_s1 := rev.stealth.get_observer_alert(300, 1)
	_check("SG5", "Reverse 2-Player Isolation: Slot 1 spotted while Slot 0 remains 100% undetected",
		String(rg_s1.state) == "alerted"
		and String(rg_s0.state) == "unaware" and is_zero_approx(float(rg_s0.awareness)),
		"s0=%s(%.2f) s1=%s(%.2f)" % [String(rg_s0.state), float(rg_s0.awareness), String(rg_s1.state), float(rg_s1.awareness)])

	# 3. Static regex lint over core/, gather/, stealth/, tools/: 0 player singletons & 0 unseeded RNG calls
	var lint := _static_lint_dirs(["res://core", "res://gather", "res://stealth", "res://tools"])
	_check("SG5", "Static regex lint: 0 player singletons & 0 unseeded RNG calls across core/gather/stealth/tools",
		int(lint.singleton_hits) == 0 and int(lint.rng_hits) == 0 and int(lint.files_scanned) >= 7,
		"files=%d singletons=%d rng_hits=%d details=%s" % [
			int(lint.files_scanned), int(lint.singleton_hits), int(lint.rng_hits), str(lint.details)
		])

	_mix_hash(sess.state_hash())
	_mix_hash(rev.state_hash())


func _static_lint_dirs(dirs: Array[String]) -> Dictionary:
	var singleton_patterns := [
		"get_node\\s*\\([^\\)]*Player",
		"Global\\.player\\b",
		"Player\\.instance\\b",
		"\\bvar\\s+player\\b",
		"\\bthe_player\\b",
	]
	var rng_patterns := [
		"(?<![\\.A-Za-z0-9_])randf\\s*\\(",
		"(?<![\\.A-Za-z0-9_])randi\\s*\\(",
		"(?<![\\.A-Za-z0-9_])randf_range\\s*\\(",
		"(?<![\\.A-Za-z0-9_])randi_range\\s*\\(",
		"(?<![\\.A-Za-z0-9_])randfn\\s*\\(",
		"(?<![\\.A-Za-z0-9_])randomize\\s*\\(",
		"\\bRandomNumberGenerator\\b",
	]
	var s_regs: Array[RegEx] = []
	for p: String in singleton_patterns:
		var rx := RegEx.new()
		rx.compile(p)
		s_regs.append(rx)
	var r_regs: Array[RegEx] = []
	for p: String in rng_patterns:
		var rx := RegEx.new()
		rx.compile(p)
		r_regs.append(rx)

	var files_scanned := 0
	var s_hits := 0
	var r_hits := 0
	var details: Array[String] = []

	for dir_path: String in dirs:
		var da := DirAccess.open(dir_path)
		if da == null:
			continue
		da.list_dir_begin()
		var fn := da.get_next()
		while fn != "":
			if not da.current_is_dir() and fn.ends_with(".gd"):
				files_scanned += 1
				var f := FileAccess.open(dir_path.path_join(fn), FileAccess.READ)
				var lines := f.get_as_text().split("\n")
				for li in lines.size():
					var code_part := lines[li].split("#")[0]
					for rx: RegEx in s_regs:
						if rx.search(code_part) != null:
							s_hits += 1
							details.append("SINGLETON:%s:%d" % [fn, li + 1])
					for rx: RegEx in r_regs:
						if rx.search(code_part) != null:
							r_hits += 1
							details.append("UNSEEDED_RNG:%s:%d" % [fn, li + 1])
			fn = da.get_next()
		da.list_dir_end()
	return {files_scanned = files_scanned, singleton_hits = s_hits, rng_hits = r_hits, details = details}


# ------------------------------------------------------------------ GATE SG6: Save/Load & Adversarial Inputs

func _make_rich_session(data: SgData) -> SgSession:
	var s := SgSession.new(data, 5601, Vector3i(48, 16, 48), 0.25)
	s.volume.fill_box(Vector3i(0, 0, 0), Vector3i(48, 1, 48), DigMine.VOX_BEDROCK)
	s.volume.fill_box(Vector3i(0, 1, 0), Vector3i(48, 3, 48), DigMine.VOX_STONE)
	s.volume.fill_box(Vector3i(10, 3, 36), Vector3i(32, 9, 40), DigMine.VOX_STONE)
	s.volume.fill_box(Vector3i(14, 4, 36), Vector3i(18, 7, 38), DigMine.VOX_VEIN_IRON)
	s.volume.fill_box(Vector3i(22, 4, 36), Vector3i(26, 7, 38), DigMine.VOX_VEIN_COPPER)
	s.freeze_base_volume()

	s.stealth.set_ambient_light(0.18)
	s.stealth.add_light(1, Vector3(6.0, 2.0, 7.0), 8.0, 0.9, "torch", true)
	s.stealth.add_observer(1, "WatchGuard", "guard", Vector3(6.0, 0.75, 4.0), Vector3(0.0, 0.0, 1.0))
	s.stealth.add_observer(2, "Peddler", "merchant", Vector3(4.0, 0.75, 8.0), Vector3(0.0, 0.0, 1.0))
	s.pickpocket.set_npc_pocket(2, [{item_id = "brass_key", name = "Brass Key", weight_kg = 0.15, value_cp = 30}])
	s.forage_hunt.add_forage_node(10, "deepwood", Vector3(2.5, 0.75, 3.0), "mushroom.common", 1, 20)
	s.forage_hunt.add_wildlife(50, "red_deer", "mixed_forest", Vector3(10.0, 0.75, 8.0), Vector3(-1.0, 0.0, 0.0))

	s.join_slot(0, Vector3(4.0, 0.75, 6.8), "crouch", 88)
	s.join_slot(1, Vector3(2.5, 0.75, 3.0), "crouch", 70)

	# Perform live mutations across all 4 subsystems
	s.cmd_excavate(0, Vector3i(15, 5, 36), "steel_pickaxe", 60)
	s.cmd_forage(1, 10, 70)
	s.cmd_pickpocket(0, 2, "brass_key", 90)
	s.step_ticks(8)
	return s


func _gate_sg6_save_load_and_adversarial(data: SgData) -> void:
	# 1. Uninterrupted control run vs mid-session JSON Save/Load + 25-tick continuation
	var full := _make_rich_session(data)
	full.step_ticks(25)
	var full_hash := full.state_hash()

	var part := _make_rich_session(data)
	var mid_hash_before := part.state_hash()
	var saved_json := part.save_json()
	var loaded := SgSession.load_json(saved_json, data)
	var resumed: SgSession = loaded.session
	var mid_hash_after := resumed.state_hash() if resumed != null else 0
	var vox_match := (resumed != null and resumed.volume.get_voxel(15, 5, 36) == DigMine.VOX_AIR)
	if resumed != null:
		resumed.step_ticks(25)
	var resumed_hash := resumed.state_hash() if resumed != null else 0

	_check("SG6", "Mid-session JSON Save/Load reproduces bit-identical mid hash, live VoxelVolume edits, & Tick+25 hash",
		bool(loaded.ok) and resumed != null
		and mid_hash_before == mid_hash_after
		and vox_match
		and resumed_hash == full_hash
		and String(resumed.forage_hunt.get_forage_node(10).state) == "ready",
		"mid=%s==%s cont=%s==%s json_bytes=%d" % [
			SgRng.to_hex64(mid_hash_before), SgRng.to_hex64(mid_hash_after),
			SgRng.to_hex64(resumed_hash), SgRng.to_hex64(full_hash), saved_json.length(),
		])

	# 2. Adversarial JSON & checksum tampering rejections (0 crashes, 0 script errors!)
	var bad_empty := SgSession.load_json("", data)
	var bad_syntax := SgSession.load_json("{corrupt json [", data)
	var bad_root := SgSession.load_json("[1, 2, 3]", data)
	var tampered_dict: Dictionary = JSON.parse_string(saved_json)
	tampered_dict["current_tick"] = 999999
	var bad_checksum := SgSession.load_snapshot(tampered_dict, data)
	var bad_schema := tampered_dict.duplicate(true)
	bad_schema["schema_version"] = 999
	var res_bad_schema := SgSession.load_snapshot(bad_schema, data)
	var bad_neg_slot := tampered_dict.duplicate(true)
	(bad_neg_slot["ledgers_by_slot"] as Dictionary)["-5"] = {items = {}, stolen_items = [], crimes_committed = 0}
	var res_bad_slot := SgSession.load_snapshot(bad_neg_slot, data)

	_check("SG6-NEG", "Malformed JSON, empty JSON, array root, tampered checksum, bad schema & negative slot rejected cleanly",
		(not bool(bad_empty.ok)) and (not bool(bad_syntax.ok)) and (not bool(bad_root.ok))
		and (not bool(bad_checksum.ok)) and String(bad_checksum.error).begins_with("checksum_mismatch:")
		and (not bool(res_bad_schema.ok)) and (not bool(res_bad_slot.ok)),
		"errs=[%s, %s, %s, %s]" % [
			String(bad_syntax.error), String(bad_checksum.error),
			String(res_bad_schema.error), String(res_bad_slot.error),
		])

	# 3. Runtime adversarial inputs: negative slots, NaN/Inf/-Inf coords/radii/intensities, OOB voxels, bad IDs
	var adv := SgSession.new(data, 5602, Vector3i(32, 16, 32), 0.25)
	var r_neg_join := adv.join_slot(-1, Vector3(1, 1, 1))
	var r_nan_join := adv.join_slot(0, Vector3(NAN, INF, -INF))
	var r_nan_light := adv.stealth.add_light(1, Vector3(NAN, 1.0, 1.0), 5.0, 1.0)
	var r_inf_rad := adv.stealth.add_light(2, Vector3(1.0, 1.0, 1.0), INF, 1.0)
	var r_nan_amb := adv.stealth.set_ambient_light(NAN)
	var r_nan_obs := adv.stealth.add_observer(1, "Bad", "guard", Vector3(INF, 0.0, 0.0), Vector3(0.0, 0.0, 1.0))
	var r_nan_snd := adv.stealth.emit_sound(0, Vector3(NAN, 0.0, 0.0), 10.0, 1.0, "bad", adv.volume)
	adv.join_slot(0, Vector3(2.0, 0.5, 2.0), "stand", 40)
	var r_oob_mine := adv.cmd_excavate(0, Vector3i(999, 5, -12), "steel_pickaxe", 40)
	var r_bad_tool := adv.cmd_excavate(0, Vector3i(5, 5, 5), "laser_drill_9000", 40)
	var r_bad_biome := adv.forage_hunt.add_forage_node(1, "mars_crater", Vector3(2, 0, 2))
	var r_nan_node := adv.forage_hunt.add_forage_node(2, "deepwood", Vector3(NAN, 0, 0))
	var r_bad_species := adv.forage_hunt.add_wildlife(1, "unicorn_fake", "deepwood", Vector3(2, 0, 2))
	var r_neg_pp := adv.pickpocket.attempt_pickpocket(-3, 1, "x", adv.stealth, adv.volume, 0)

	_check("SG6-NEG", "Adversarial runtime inputs (negative slots, NaN/Inf coords & lights, OOB voxels, unknown IDs) fail cleanly",
		(not bool(r_neg_join.ok)) and (not bool(r_nan_join.ok))
		and (not r_nan_light) and (not r_inf_rad) and (not r_nan_amb) and (not r_nan_obs)
		and (not bool(r_nan_snd.ok))
		and (not bool(r_oob_mine.ok)) and (not bool(r_bad_tool.ok))
		and (not bool(r_bad_biome.ok)) and (not bool(r_nan_node.ok))
		and (not bool(r_bad_species.ok)) and (not bool(r_neg_pp.ok)),
		"oob=%s bad_tool=%s bad_biome=%s bad_species=%s neg_pp=%s" % [
			String(r_oob_mine.error), String(r_bad_tool.error),
			String(r_bad_biome.error), String(r_bad_species.error), String(r_neg_pp.error),
		])

	# 4. REGRESSION SG6-NEG: Corrupt from_dict/load_snapshot (wrong types, NaN floats, huge 1e300, invalid base64, null data) with 0 errors!
	var snap_ok := part.save_snapshot()
	var c_schema := snap_ok.duplicate(true)
	c_schema["schema_version"] = {"evil": 1}
	var c_vsz := snap_ok.duplicate(true)
	c_vsz["volume_size"] = [{"bad": 1}, 16, 16]
	var c_b64 := snap_ok.duplicate(true)
	c_b64["base_voxel_b64"] = "!!!NOT_VALID_BASE64!!!"
	var c_huge := snap_ok.duplicate(true)
	c_huge["world_seed"] = 1e300
	var c_qty := snap_ok.duplicate(true)
	(c_qty["ledgers_by_slot"]["0"] as Dictionary)["items"] = {"ferrous.bloom": {"bad": 1}}

	var dm_corrupt := part.dig_mine.to_dict()
	dm_corrupt["world_seed"] = {"dict_seed": 1}
	var fh_corrupt_nan := part.forage_hunt.to_dict()
	(fh_corrupt_nan["wildlife_by_id"]["50"] as Dictionary)["hp"] = NAN
	var fh_corrupt_season := part.forage_hunt.to_dict()
	fh_corrupt_season["season"] = "martian_winter"
	var st_corrupt_nan := part.stealth.to_dict()
	(st_corrupt_nan["observers_by_id"]["1"] as Dictionary)["move_speed_m"] = NAN
	var st_corrupt_tick := part.stealth.to_dict()
	st_corrupt_tick["tick_index"] = [1, 2, 3]
	var pp_corrupt_bounty := part.pickpocket.to_dict()
	pp_corrupt_bounty["bounty_by_slot"] = ["not_a_dict"]

	var rc_schema := SgSession.load_snapshot(c_schema, data)
	var rc_vsz := SgSession.load_snapshot(c_vsz, data)
	var rc_b64 := SgSession.load_snapshot(c_b64, data)
	var rc_huge := SgSession.load_snapshot(c_huge, data)
	var rc_qty := SgSession.load_snapshot(c_qty, data)
	var rc_null_data := SgSession.load_json(saved_json, null)
	var rc_dm := DigMine.from_dict(dm_corrupt, data)
	var rc_fh_nan := ForageHunt.from_dict(fh_corrupt_nan, data)
	var rc_fh_sea := ForageHunt.from_dict(fh_corrupt_season, data)
	var rc_st_nan := StealthSim.from_dict(st_corrupt_nan)
	var rc_st_tk := StealthSim.from_dict(st_corrupt_tick)
	var rc_pp := PickpocketSim.from_dict(pp_corrupt_bounty)

	_check("SG6-NEG", "Corrupt from_dict/load_snapshot (wrong types, NaN floats, 1e300, invalid base64, null data) rejected with 0 errors",
		(not bool(rc_schema.ok)) and (not bool(rc_vsz.ok))
		and (not bool(rc_b64.ok)) and String(rc_b64.error) == "invalid_base64_voxel_data"
		and (not bool(rc_huge.ok)) and (not bool(rc_qty.ok))
		and (not bool(rc_null_data.ok)) and String(rc_null_data.error) == "null_data"
		and (not bool(rc_dm.ok)) and (not bool(rc_fh_nan.ok)) and (not bool(rc_fh_sea.ok))
		and (not bool(rc_st_nan.ok)) and (not bool(rc_st_tk.ok)) and (not bool(rc_pp.ok)),
		"errs=[%s, %s, %s, %s, %s, %s]" % [
			String(rc_b64.error), String(rc_huge.error), String(rc_dm.error),
			String(rc_fh_nan.error), String(rc_st_nan.error), String(rc_pp.error),
		])

	_mix_hash(full_hash)
	_mix_hash(adv.state_hash())
