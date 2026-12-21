extends SceneTree
## Wave 8B Headless Config-Reach Proof Suite: Quests, Crafting, Monsters, Stealth & Siege.
##
## Proves all 14 Wave 8B live runtime config knobs visibly and deterministically change
## simulation outputs across non-default values, while preserving 100% backward compatibility
## and byte-identical defaults when `overrides` is empty or omitted, with zero orphan nodes leaked.
##
## Run headless (never --quit):
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://tests/config_live/test_config_live_wave8b_world_rules.gd

const U := preload("res://people/tests/t_util.gd")

const WAVE8B_KEYS: Array[String] = [
	"quests.callback_rate",
	"quests.lure_rate",
	"crafting.regional_spread",
	"crafting.resource_personality",
	"crafting.lore_density",
	"crafting.feast_impact",
	"content.lock_rate",
	"content.gore_decay_days",
	"monsters.species_set",
	"monsters.undead",
	"monsters.growth_cadence",
	"combat.destruction",
	"systems.fire_spread",
	"systems.rumor_delay",
]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _make_padded_volume(lot_size: Vector3i, pad_depth: int) -> Dictionary:
	var margin := 10
	var origin := Vector3i(margin, pad_depth + 4, margin)
	var vsize := Vector3i(lot_size.x + margin * 2, lot_size.y + pad_depth + 10, lot_size.z + margin * 2)
	var vol := VoxelVolume.new()
	vol.create(vsize)
	return {"vol": vol, "origin": origin, "size": vsize}


func _build_siege_wall_sim(overrides: Dictionary, seed_val: int = 8801) -> Dictionary:
	var cw_plan := M8CityStructureBuilder.plan_for({"type": &"curtain_wall", "biome": &"temperate_meadow", "seed": seed_val})
	var pad := _make_padded_volume(cw_plan["lot_size"], M8CityStructureBuilder.GROUND_PAD_DEPTH)
	var cw_res := M8CityStructureBuilder.build(cw_plan, pad["vol"], pad["origin"])
	cw_res["volume"] = pad["vol"]
	var cw_orig: Vector3i = cw_res["lot_origin"]

	var sim := VoxelBreachSim.new(seed_val, 2000)
	sim.apply_knobs(overrides)
	sim.join_slot(0, 81001, "attacker", "Attacker_0", 500)
	sim.join_slot(1, 81002, "defender", "Defender_1", 500)
	sim.bind_fortification(cw_res, "south_wall")
	var treb_r := sim.register_engine(0, "counterweight_trebuchet", cw_orig + Vector3i(34, 62, 108), Vector3i(0, 0, -1), "south_wall")
	var caul_r := sim.register_engine(1, "flaming_pitch_cauldron", cw_orig + Vector3i(34, 48, 60), Vector3i(0, 0, 1), "south_wall")
	return {
		"sim": sim,
		"treb_id": int(treb_r["engine_id"]),
		"caul_id": int(caul_r["engine_id"]),
		"target": cw_orig + Vector3i(34, 14, 56),
		"origin": cw_orig,
	}


func _build_siege_gate_sim(overrides: Dictionary, seed_val: int = 8811) -> Dictionary:
	var gh_plan := M8CityStructureBuilder.plan_for({"type": &"gatehouse", "biome": &"temperate_meadow", "seed": seed_val})
	var pad := _make_padded_volume(gh_plan["lot_size"], M8CityStructureBuilder.GROUND_PAD_DEPTH)
	var gh_res := M8CityStructureBuilder.build(gh_plan, pad["vol"], pad["origin"])
	gh_res["volume"] = pad["vol"]
	var gh_orig: Vector3i = gh_res["lot_origin"]

	var sim := VoxelBreachSim.new(seed_val, 2400)
	sim.apply_knobs(overrides)
	sim.join_slot(0, 82001, "attacker", "Attacker_0", 500)
	sim.join_slot(1, 82002, "defender", "Defender_1", 500)
	sim.bind_fortification(gh_res, "gatehouse")
	sim.install_siege_gate("gatehouse")
	sim.bind_matter_zone(gh_orig + Vector3i(44, -2, 42), Vector3i(40, 36, 32))
	var treb_r := sim.register_engine(0, "counterweight_trebuchet", gh_orig + Vector3i(64, 58, 108), Vector3i(0, 0, -1), "gatehouse")
	var caul_r := sim.register_engine(1, "flaming_pitch_cauldron", gh_orig + Vector3i(64, 48, 64), Vector3i(0, 0, 1), "gatehouse")
	return {
		"sim": sim,
		"treb_id": int(treb_r["engine_id"]),
		"caul_id": int(caul_r["engine_id"]),
		"target": gh_orig + Vector3i(64, 12, 58),
		"pour_target": gh_orig + Vector3i(64, 10, 62),
	}


func _run() -> void:
	await process_frame
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var u = U.new("config_live_wave8b_world_rules")

	# ==================================================================
	# 0. Sanity: all 14 Wave 8B keys exist in data/config/schema.json
	# ==================================================================
	var schema: Dictionary = DataRoot.load_json("config/schema.json")
	var defs := {}
	for kd: Variant in schema.get("knobs", []):
		if kd is Dictionary:
			defs[String((kd as Dictionary).get("key", ""))] = kd
	var missing_keys: Array[String] = []
	for k: String in WAVE8B_KEYS:
		if not defs.has(k):
			missing_keys.append(k)
	u.check(missing_keys.is_empty() and WAVE8B_KEYS.size() == 14,
		"all 14 Wave 8B keys are declared in data/config/schema.json", missing_keys)

	# ==================================================================
	# 1. QuestDirector (2 keys): quests.callback_rate, quests.lure_rate
	# ==================================================================
	var qdata := QuestData.new()
	qdata.load_all()
	var qd_zero := QuestDirector.new(qdata, 8101)
	var qd_def := QuestDirector.new(qdata, 8101)
	var qd_def_raw := QuestDirector.new(qdata, 8101)
	var qd_high := QuestDirector.new(qdata, 8101)
	qd_zero.apply_knobs({"quests.callback_rate": 0.0, "quests.lure_rate": 0.0})
	qd_def.apply_knobs({})
	qd_high.apply_knobs({"quests.callback_rate": 2.0, "quests.lure_rate": 2.0})

	var sample_sit := {
		"id": 9101,
		"kind_token": "shortage",
		"state_token": "open",
		"place": 1001,
		"wanting": [2001],
		"subjects": [],
		"subkind": 0,
		"created": 10000,
		"clock_start": 10000,
		"due": 10000 + 7 * 1440,
		"clock_stage_token": "boil",
		"urgency": 0.6,
	}
	var sample_ctx := {
		"settlement_names": {1001: "Riverbend", 1002: "Highwatch"},
		"settlements_by_id": {1001: {"id": 1001, "name": "Riverbend", "unrest": 0.1}},
		"notables_by_id": {2001: {"id": 2001, "name": "Factor Rowan", "role": "merchant", "wealth": 500}},
		"notables_by_settlement": {1001: [{"id": 2001, "name": "Factor Rowan", "role": "merchant", "wealth": 500}]},
		"caravans_by_id": {},
	}
	var mq_def := qd_def.materialize_situation(sample_sit, sample_ctx, 12000)
	var mq_raw := qd_def_raw.materialize_situation(sample_sit, sample_ctx, 12000)
	u.check(RealmRng.hash_variant(mq_def) == RealmRng.hash_variant(mq_raw),
		"QuestDirector default materialize_situation is 100% byte-identical after apply_knobs({})")

	var cb_0 := 0
	var cb_1 := 0
	var cb_2 := 0
	var cb_1_replay := 0
	var lr_0 := 0
	var lr_1 := 0
	var lr_2 := 0
	for i in range(1, 201):
		if qd_zero.should_trigger_callback(i, 5000 + i, 0.35):
			cb_0 += 1
		if qd_def.should_trigger_callback(i, 5000 + i, 0.35):
			cb_1 += 1
		if qd_def_raw.should_trigger_callback(i, 5000 + i, 0.35):
			cb_1_replay += 1
		if qd_high.should_trigger_callback(i, 5000 + i, 0.35):
			cb_2 += 1
		if qd_zero.should_spawn_lure(i, 7000 + i, 0.30):
			lr_0 += 1
		if qd_def.should_spawn_lure(i, 7000 + i, 0.30):
			lr_1 += 1
		if qd_high.should_spawn_lure(i, 7000 + i, 0.30):
			lr_2 += 1
	u.check(cb_0 == 0 and cb_1 > 30 and cb_2 > cb_1 and cb_1 == cb_1_replay,
		"quests.callback_rate deterministically scales callback triggers (0.0=%d < 1.0=%d < 2.0=%d)" % [cb_0, cb_1, cb_2])
	u.check(qd_zero.effective_lure_budget(2) == 0 and qd_def.effective_lure_budget(2) == 2 and qd_high.effective_lure_budget(2) == 4
		and lr_0 == 0 and lr_1 > 25 and lr_2 > lr_1,
		"quests.lure_rate scales lure budget (0/2/4) and spawn triggers (0.0=%d < 1.0=%d < 2.0=%d)" % [lr_0, lr_1, lr_2])

	var qd_rt := QuestDirector.new(qdata, 1)
	var qd_rt_res := qd_rt.from_save_dict_checked(qd_high.to_save_dict())
	u.check(bool(qd_rt_res.get("ok", false))
		and is_equal_approx(qd_rt.knob_callback_rate, 2.0)
		and is_equal_approx(qd_rt.knob_lure_rate, 2.0),
		"QuestDirector save/load round-trips knob_callback_rate and knob_lure_rate cleanly")

	# ==================================================================
	# 2. ItemLedger (3 keys): crafting.regional_spread,
	#    crafting.resource_personality, crafting.lore_density
	# ==================================================================
	var cdata := CraftingData.new()
	var led_zero := ItemLedger.new(cdata, 8201, 100, 100)
	var led_def := ItemLedger.new(cdata, 8201, 100, 100)
	var led_raw := ItemLedger.new(cdata, 8201, 100, 100)
	var led_high := ItemLedger.new(cdata, 8201, 100, 100)
	led_zero.join_player(0, 3001, "Smith_Zero")
	led_def.join_player(0, 3001, "Smith_Zero")
	led_raw.join_player(0, 3001, "Smith_Zero")
	led_high.join_player(0, 3001, "Smith_Zero")
	led_zero.apply_knobs({
		"crafting.regional_spread": 0.0,
		"crafting.resource_personality": 0.0,
		"crafting.lore_density": 0.0,
	})
	led_def.apply_knobs({})
	led_high.apply_knobs({
		"crafting.regional_spread": 2.0,
		"crafting.resource_personality": 2.0,
		"crafting.lore_density": 3.0,
	})
	u.check(led_def.state_hash() == led_raw.state_hash(),
		"ItemLedger.apply_knobs({}) is 100% bit-identical to default state_hash")
	u.check(is_equal_approx(led_zero.compute_regional_profile_delta(0.40), 0.0)
		and is_equal_approx(led_def.compute_regional_profile_delta(0.40), 0.40)
		and is_equal_approx(led_high.compute_regional_profile_delta(0.40), 0.80),
		"crafting.regional_spread scales regional craft profile delta (0.0 -> 0.0, 1.0 -> 0.40, 2.0 -> 0.80)")
	u.check(is_equal_approx(led_zero.scale_resource_trait_nudge(12.5), 0.0)
		and is_equal_approx(led_def.scale_resource_trait_nudge(12.5), 12.5)
		and is_equal_approx(led_high.scale_resource_trait_nudge(12.5), 25.0),
		"crafting.resource_personality scales resource trait nudge (0.0 -> 0.0, 1.0 -> 12.5, 2.0 -> 25.0)")
	u.check(led_zero.effective_craft_lore_yield(3) == 0
		and led_def.effective_craft_lore_yield(3) == 3
		and led_high.effective_craft_lore_yield(3) == 9,
		"crafting.lore_density scales craft lore yield (0.0 -> 0, 1.0 -> 3, 3.0 -> 9)")

	var led_rt := ItemLedger.load_json(cdata, led_high.save_json())
	var led_rt_obj: ItemLedger = led_rt.get("ledger", null)
	u.check(bool(led_rt.get("ok", false)) and led_rt_obj != null
		and is_equal_approx(led_rt_obj.knob_regional_spread, 2.0)
		and is_equal_approx(led_rt_obj.knob_resource_personality, 2.0)
		and is_equal_approx(led_rt_obj.knob_lore_density, 3.0)
		and led_rt_obj.state_hash() == led_high.state_hash(),
		"ItemLedger JSON round-trip preserves regional_spread, resource_personality, lore_density bit-exact")

	# ==================================================================
	# 3. LivelihoodsSession (1 key): crafting.feast_impact
	# ==================================================================
	var liv_zero := LivelihoodsSession.new(8301)
	var liv_def := LivelihoodsSession.new(8301)
	var liv_raw := LivelihoodsSession.new(8301)
	var liv_high := LivelihoodsSession.new(8301)
	for ls: LivelihoodsSession in [liv_zero, liv_def, liv_raw, liv_high]:
		ls.register_slot(0, 4001, "Rowan", "Hearthbrook")
	liv_zero.apply_knobs({"crafting.feast_impact": 0.0})
	liv_def.apply_knobs({})
	liv_high.apply_knobs({"crafting.feast_impact": 2.0})
	u.check(liv_def.state_digest() == liv_raw.state_digest(),
		"LivelihoodsSession.apply_knobs({}) is 100% bit-identical to default state_digest")
	u.check(is_equal_approx(liv_zero.scale_feast_impact(12.0), 0.0)
		and is_equal_approx(liv_def.scale_feast_impact(12.0), 12.0)
		and is_equal_approx(liv_high.scale_feast_impact(12.0), 24.0),
		"crafting.feast_impact scales opinion/fame helper (0.0 -> 0.0, 1.0 -> 12.0, 2.0 -> 24.0)")

	var fh_0 := liv_zero.host_feast(0, 12.0, 8.0, 16, "guild_hearth")
	var fh_1 := liv_def.host_feast(0, 12.0, 8.0, 16, "guild_hearth")
	var fh_2 := liv_high.host_feast(0, 12.0, 8.0, 16, "guild_hearth")
	var cmd_perf := GameCommand.make(4001, &"perform_act", {"act_kind": "ballad", "venue_kind": "feast_hall", "skill_level": 3, "crowd_size": 14}, 0, 1)  # theme-lint: ok (canonical FamilyHeirPetsSim venue key)
	var p_0 := liv_zero.execute_command(cmd_perf)
	var p_1 := liv_def.execute_command(cmd_perf)
	var p_2 := liv_high.execute_command(cmd_perf)
	var ren_0 := int((p_0.get("performance", {}) as Dictionary).get("renown_gain", -1))
	var ren_1 := int((p_1.get("performance", {}) as Dictionary).get("renown_gain", -1))
	var ren_2 := int((p_2.get("performance", {}) as Dictionary).get("renown_gain", -1))
	u.check(int(fh_0["opinion_delta"]) == 0 and int(fh_0["fame_delta"]) == 0
		and int(fh_1["opinion_delta"]) == 12 and int(fh_1["fame_delta"]) == 8
		and int(fh_2["opinion_delta"]) == 24 and int(fh_2["fame_delta"]) == 16
		and ren_0 == 0 and ren_1 > 0 and ren_2 == ren_1 * 2,
		"crafting.feast_impact scales host_feast deltas (0/12/24, 0/8/16) and feast venue renown (%d/%d/%d)" % [ren_0, ren_1, ren_2])

	# ==================================================================
	# 4. LockpickTrapStealthSim (1 key): content.lock_rate
	# ==================================================================
	var st_zero := LockpickTrapStealthSim.new(8401)
	var st_low := LockpickTrapStealthSim.new(8401)
	var st_def := LockpickTrapStealthSim.new(8401)
	var st_raw := LockpickTrapStealthSim.new(8401)
	var st_high := LockpickTrapStealthSim.new(8401)
	st_zero.apply_knobs({"content.lock_rate": 0.0})
	st_low.apply_knobs({"content.lock_rate": 0.5})
	st_def.apply_knobs({})
	st_high.apply_knobs({"content.lock_rate": 3.0})
	u.check(st_def.state_digest() == st_raw.state_digest(),
		"LockpickTrapStealthSim.apply_knobs({}) is 100% bit-identical to default state_digest")

	var locked_0 := 0
	var locked_1 := 0
	var locked_1_replay := 0
	var locked_3 := 0
	for k in range(1, 201):
		if st_zero.should_lock_container(k, 400 + k, 0.25):
			locked_0 += 1
		if st_def.should_lock_container(k, 400 + k, 0.25):
			locked_1 += 1
		if st_raw.should_lock_container(k, 400 + k, 0.25):
			locked_1_replay += 1
		if st_high.should_lock_container(k, 400 + k, 0.25):
			locked_3 += 1
	var lk_zero := st_zero.add_lock("box_a", "guild_strongbox", 2000, 2000)  # theme-lint: ok (canonical lock tier token)
	var lk_def := st_def.add_lock("box_a", "guild_strongbox", 2000, 2000)  # theme-lint: ok (canonical lock tier token)
	var lk_high := st_high.add_lock("box_a", "guild_strongbox", 2000, 2000)  # theme-lint: ok (canonical lock tier token)
	u.check(locked_0 == 0 and locked_1 > 20 and locked_3 > locked_1 and locked_1 == locked_1_replay
		and st_zero.effective_lock_tier("guild_strongbox") == "padlock_iron"  # theme-lint: ok (canonical lock tier token)
		and st_low.effective_lock_tier("guild_strongbox") == "coffer_brass"  # theme-lint: ok (canonical lock tier token)
		and st_def.effective_lock_tier("guild_strongbox") == "guild_strongbox"  # theme-lint: ok (canonical lock tier token)
		and st_high.effective_lock_tier("guild_strongbox") == "arcane_rune_seal"  # theme-lint: ok (canonical lock tier token)
		and String(lk_zero["tier"]) == "padlock_iron" and int(lk_zero["pin_count"]) == 2
		and String(lk_def["tier"]) == "guild_strongbox" and int(lk_def["pin_count"]) == 4  # theme-lint: ok (canonical lock tier token)
		and String(lk_high["tier"]) == "arcane_rune_seal" and int(lk_high["pin_count"]) == 6,
		"content.lock_rate governs container lock rate (%d < %d < %d) and effective lock tier/pins (2/4/6)" % [locked_0, locked_1, locked_3])

	var st_rt := LockpickTrapStealthSim.new(1)
	var st_imp := st_rt.import_state_dict_checked(st_high.export_state_dict())
	u.check(bool(st_imp.get("ok", false))
		and is_equal_approx(st_rt.knob_lock_rate, 3.0)
		and st_rt.state_digest() == st_high.state_digest(),
		"LockpickTrapStealthSim export/import round-trips knob_lock_rate bit-exact")

	# ==================================================================
	# 5. WildlifeEcologySim (1 key): content.gore_decay_days
	# ==================================================================
	var eco_fast := WildlifeEcologySim.new(8501, 1000)
	var eco_def := WildlifeEcologySim.new(8501, 1000)
	var eco_raw := WildlifeEcologySim.new(8501, 1000)
	var eco_slow := WildlifeEcologySim.new(8501, 1000)
	eco_fast.apply_knobs({"content.gore_decay_days": 0.5})
	eco_def.apply_knobs({})
	eco_slow.apply_knobs({"content.gore_decay_days": 30.0})
	for ec: WildlifeEcologySim in [eco_fast, eco_def, eco_raw, eco_slow]:
		ec.set_environment("autumn", "clear", "half_moon", false, 90, 3000)
		ec.register_hunter_slot(0, 5001)
	u.check(eco_def.state_digest() == eco_raw.state_digest(),
		"WildlifeEcologySim.apply_knobs({}) is 100% bit-identical to default state_digest")

	var tr_fast := eco_fast.spawn_spoor_trail(0, "temperate_woodland", "red_deer", "blood_trail")
	var tr_def := eco_def.spawn_spoor_trail(0, "temperate_woodland", "red_deer", "blood_trail")
	var tr_slow := eco_slow.spawn_spoor_trail(0, "temperate_woodland", "red_deer", "blood_trail")
	eco_fast.decay_spoor_hours(12)
	eco_def.decay_spoor_hours(12)
	eco_slow.decay_spoor_hours(12)
	var f12_fast := int(eco_fast.inspect_spoor_for_slot(0, int(tr_fast["trail_id"]))["freshness_milli"])
	var f12_def := int(eco_def.inspect_spoor_for_slot(0, int(tr_def["trail_id"]))["freshness_milli"])
	var f12_slow := int(eco_slow.inspect_spoor_for_slot(0, int(tr_slow["trail_id"]))["freshness_milli"])

	var tr_def_3d := eco_def.spawn_spoor_trail(0, "temperate_woodland", "red_deer", "blood_trail")
	var tr_slow_3d := eco_slow.spawn_spoor_trail(0, "temperate_woodland", "red_deer", "blood_trail")
	eco_def.step_days(3)
	eco_slow.step_days(3)
	var f3d_def := int(eco_def.inspect_spoor_for_slot(0, int(tr_def_3d["trail_id"]))["freshness_milli"])
	var f3d_slow := int(eco_slow.inspect_spoor_for_slot(0, int(tr_slow_3d["trail_id"]))["freshness_milli"])
	u.check(f12_fast == 0 and f12_def > 700 and f12_slow > f12_def
		and f3d_def == 0 and f3d_slow > 800,
		"content.gore_decay_days scales blood/spoor decay (12h: 0.5d=%d, 3d=%d, 30d=%d; 3d: 3d=%d, 30d=%d)" % [
			f12_fast, f12_def, f12_slow, f3d_def, f3d_slow])

	var eco_rt := WildlifeEcologySim.new(1, 1000)
	eco_rt.import_state_dict(eco_slow.export_state_dict())
	u.check(is_equal_approx(eco_rt.knob_gore_decay_days, 30.0)
		and eco_rt.state_digest() == eco_slow.state_digest(),
		"WildlifeEcologySim export/import round-trips knob_gore_decay_days bit-exact")

	# ==================================================================
	# 6. LairSim (3 keys): monsters.species_set, monsters.undead,
	#    monsters.growth_cadence
	# ==================================================================
	var md := MonsterData.new()
	var md_ok := md.load_all()
	u.check(bool(md_ok.get("ok", false)), "MonsterData loaded cleanly for LairSim checks")

	# 6a. Backward compatibility check
	var ls_def := LairSim.new(md, 8601)
	var ls_raw := LairSim.new(md, 8601)
	ls_def.apply_knobs({})
	for sim_i: LairSim in [ls_def, ls_raw]:
		sim_i.add_settlement(1, "Millbrook", Vector2.ZERO, 3.0, 0.5, 40, 120, 0.80)
		sim_i.add_lair(10, "wolf", "wolf_den", Vector2(2.0, 1.0), 3, 1.15)
		sim_i.step_days(20)
	u.check(ls_def.state_hash() == ls_raw.state_hash(),
		"LairSim.apply_knobs({}) is 100% bit-identical to default state_hash")

	# 6b. monsters.species_set: gate add_lair & recolonization
	var ls_fam := LairSim.new(md, 8602)
	ls_fam.add_settlement(1, "Millbrook", Vector2.ZERO)
	# Pre-add a goblinoid lair before restricting species_set, clear it, and prove recolonization is blocked!
	var pre_gob := ls_fam.add_lair(11, "goblin_tribe", "warren", Vector2(2.0, 2.0), 4)
	ls_fam.clear_lair(11, 0)
	ls_fam.apply_knobs({"monsters.species_set": ["beast"], "monsters.recolonize_years": 0.02})
	var add_wolf := ls_fam.add_lair(12, "wolf", "wolf_den", Vector2(1.5, 1.0), 3)
	var add_gob_blocked := ls_fam.add_lair(13, "goblin_tribe", "warren", Vector2(3.0, 1.0), 4)
	var add_skel_blocked := ls_fam.add_lair(14, "skeleton", "crypt", Vector2(3.5, 1.0), 3)
	ls_fam.step_days(15)
	var gob_after: Dictionary = ls_fam.lairs_by_id[11]
	u.check(bool(pre_gob.get("lair_id", 0) == 11)
		and ls_fam.is_species_family_allowed("beast") and not ls_fam.is_species_family_allowed("goblinoid")
		and int(add_wolf.get("lair_id", 0)) == 12
		and not bool(add_gob_blocked.get("ok", true)) and String(add_gob_blocked.get("error", "")).begins_with("species_family_excluded:")
		and not bool(add_skel_blocked.get("ok", true)) and String(add_skel_blocked.get("error", "")).begins_with("species_family_excluded:")
		and bool(gob_after.cleared),
		"monsters.species_set allows included families and blocks excluded add_lair & recolonization")

	# 6c. monsters.undead: off / rare / normal / plentiful
	var u_sims := {}
	for umode: String in ["off", "rare", "normal", "plentiful"]:
		var uls := LairSim.new(md, 8603)
		uls.apply_knobs({"monsters.undead": umode, "monsters.raid_rate": 0.0, "monsters.recolonize_years": 0.02})
		uls.add_settlement(1, "Millbrook", Vector2.ZERO)
		uls.add_lair(20, "skeleton", "crypt", Vector2(2.0, 1.0), 3, 1.0)
		uls.add_lair(21, "skeleton", "crypt", Vector2(2.5, 1.0), 3, 1.0)
		uls.clear_lair(21, 0)
		uls.step_days(45)
		u_sims[umode] = uls
	var pop_u_off := int(((u_sims["off"] as LairSim).lairs_by_id[20] as Dictionary).population)
	var pop_u_rare := int(((u_sims["rare"] as LairSim).lairs_by_id[20] as Dictionary).population)
	var pop_u_norm := int(((u_sims["normal"] as LairSim).lairs_by_id[20] as Dictionary).population)
	var pop_u_plent := int(((u_sims["plentiful"] as LairSim).lairs_by_id[20] as Dictionary).population)
	var rec_u_off_cleared := bool(((u_sims["off"] as LairSim).lairs_by_id[21] as Dictionary).cleared)
	var rec_u_norm_cleared := bool(((u_sims["normal"] as LairSim).lairs_by_id[21] as Dictionary).cleared)
	u.check(pop_u_off == 3 and pop_u_rare > pop_u_off and pop_u_norm > pop_u_rare and pop_u_plent > pop_u_norm
		and rec_u_off_cleared and not rec_u_norm_cleared,
		"monsters.undead scales undead rising (off=%d < rare=%d < normal=%d < plentiful=%d) and gates recolonization" % [
			pop_u_off, pop_u_rare, pop_u_norm, pop_u_plent])

	# 6d. monsters.growth_cadence: yearly vs monthly vs session
	var ls_yr := LairSim.new(md, 8604)
	var ls_mo := LairSim.new(md, 8604)
	var ls_se := LairSim.new(md, 8604)
	ls_yr.apply_knobs({"monsters.growth_cadence": "yearly", "monsters.raid_rate": 0.0, "monsters.pressure": "low"})
	ls_mo.apply_knobs({"monsters.growth_cadence": "monthly", "monsters.raid_rate": 0.0, "monsters.pressure": "low"})
	ls_se.apply_knobs({"monsters.growth_cadence": "session", "monsters.raid_rate": 0.0, "monsters.pressure": "low"})
	for gsim: LairSim in [ls_yr, ls_mo, ls_se]:
		gsim.add_settlement(1, "Millbrook", Vector2.ZERO)
		gsim.add_lair(30, "wolf", "wolf_den", Vector2(2.0, 1.0), 3, 1.10)
		gsim.step_days(20)
	var pop_yr_20 := int((ls_yr.lairs_by_id[30] as Dictionary).population)
	var pop_mo_20 := int((ls_mo.lairs_by_id[30] as Dictionary).population)
	var pop_se_20 := int((ls_se.lairs_by_id[30] as Dictionary).population)
	ls_yr.step_days(340)
	var pop_yr_360 := int((ls_yr.lairs_by_id[30] as Dictionary).population)
	u.check(ls_yr.growth_cadence_stride_days() == 360 and ls_mo.growth_cadence_stride_days() == 30 and ls_se.growth_cadence_stride_days() == 1
		and pop_yr_20 == 3 and pop_mo_20 > pop_yr_20 and pop_se_20 > pop_mo_20
		and pop_yr_360 > pop_yr_20,
		"monsters.growth_cadence governs stage growth pace (20d: yearly=%d < monthly=%d < session=%d; 360d yearly=%d)" % [
			pop_yr_20, pop_mo_20, pop_se_20, pop_yr_360])

	var ls_rt := LairSim.from_save(ls_fam.to_save_dict(), md)
	u.check(ls_rt.knob_species_set == ls_fam.knob_species_set
		and ls_rt.state_hash() == ls_fam.state_hash(),
		"LairSim save/load round-trips knob_species_set bit-exact")

	# ==================================================================
	# 7. VoxelBreachSim (2 keys): combat.destruction, systems.fire_spread
	# ==================================================================
	var sw_off := _build_siege_wall_sim({"combat.destruction": "off"}, 8801)
	var sw_light := _build_siege_wall_sim({"combat.destruction": "light"}, 8801)
	var sw_full := _build_siege_wall_sim({"combat.destruction": "full"}, 8801)
	var sim_off: VoxelBreachSim = sw_off["sim"]
	var sim_light: VoxelBreachSim = sw_light["sim"]
	var sim_full: VoxelBreachSim = sw_full["sim"]
	var sha_pre_off := sim_off.compute_volume_sha256()

	var sh_off := sim_off.fire_trebuchet(0, int(sw_off["treb_id"]), sw_off["target"] as Vector3i, "stone_shot")
	var sh_light := sim_light.fire_trebuchet(0, int(sw_light["treb_id"]), sw_light["target"] as Vector3i, "stone_shot")
	var sh_full := sim_full.fire_trebuchet(0, int(sw_full["treb_id"]), sw_full["target"] as Vector3i, "stone_shot")
	var rem_off := int(sh_off.get("removed_vox", -1))
	var rem_light := int(sh_light.get("removed_vox", -1))
	var rem_full := int(sh_full.get("removed_vox", -1))
	u.check(bool(sh_off.get("ok", false)) and rem_off == 0 and int(sh_off.get("carved_voxels", -1)) == 0
		and sim_off.get_voxd_delta_count() == 0
		and sim_off.compute_volume_sha256() == sha_pre_off
		and int(sim_off.get_section_status("south_wall")["integrity_bps"]) == 10000
		and rem_light > 0 and rem_full > rem_light
		and int(sim_light.get_section_status("south_wall")["integrity_bps"]) > int(sim_full.get_section_status("south_wall")["integrity_bps"]),
		"combat.destruction scales breach carving (off=%d intact, light=%d < full=%d carved voxels)" % [rem_off, rem_light, rem_full])

	var sg_no_fire := _build_siege_gate_sim({"systems.fire_spread": false}, 8811)
	var sg_fire := _build_siege_gate_sim({"systems.fire_spread": true}, 8811)
	var sim_nf: VoxelBreachSim = sg_no_fire["sim"]
	var sim_yf: VoxelBreachSim = sg_fire["sim"]
	var fp_off := sim_nf.fire_trebuchet(0, int(sg_no_fire["treb_id"]), sg_no_fire["target"] as Vector3i, "fire_pot")
	var gf_off := sim_nf.fire_trebuchet(0, int(sg_no_fire["treb_id"]), sg_no_fire["target"] as Vector3i, "greek_fire")  # theme-lint: ok (canonical siege ammo token)
	var pp_off := sim_nf.pour_boiling_pitch(1, int(sg_no_fire["caul_id"]), sg_no_fire["pour_target"] as Vector3i)
	var kin_still_works := sim_nf.fire_trebuchet(0, int(sg_no_fire["treb_id"]), sg_no_fire["target"] as Vector3i, "stone_shot")
	var fp_on := sim_yf.fire_trebuchet(0, int(sg_fire["treb_id"]), sg_fire["target"] as Vector3i, "pitch_pot")
	var m_off: Dictionary = fp_off.get("matter_res", {})
	var m_gf: Dictionary = gf_off.get("matter_res", {})
	var m_pp: Dictionary = pp_off.get("matter_res", {})
	var m_on: Dictionary = fp_on.get("matter_res", {})
	u.check(bool(fp_off.get("ok", false)) and bool(m_off.get("fire_spread_disabled", false))
		and int(m_off.get("fire_cells", -1)) == 0 and int(m_off.get("scorched_vox", -1)) == 0
		and bool(gf_off.get("ok", false)) and bool(m_gf.get("fire_spread_disabled", false))
		and bool(pp_off.get("ok", false)) and bool(m_pp.get("fire_spread_disabled", false))
		and sim_nf.fire_log.is_empty()
		and bool(kin_still_works.get("ok", false)) and int(kin_still_works.get("removed_vox", 0)) > 0
		and bool(fp_on.get("ok", false)) and int(m_on.get("fire_cells", 0)) > 0 and not sim_yf.fire_log.is_empty(),
		"systems.fire_spread=false skips incendiary ignition/spread while kinetic stone shots resolve normally")

	var vox_rt := VoxelBreachSim.new(1, 1000)
	var vox_imp := vox_rt.import_state_dict(sim_nf.export_state_dict(true), true)
	u.check(bool(vox_imp.get("ok", false)) and vox_rt.systems_fire_spread_enabled == false
		and vox_rt.state_hash() == sim_nf.state_hash(),
		"VoxelBreachSim export/import round-trips systems_fire_spread_enabled bit-exact")

	# ==================================================================
	# 8. RumourContractEngine (1 key): systems.rumor_delay
	# ==================================================================
	var rm_off := RumourContractEngine.new(8901, 1440 * 30)
	var rm_def := RumourContractEngine.new(8901, 1440 * 30)
	var rm_raw := RumourContractEngine.new(8901, 1440 * 30)
	rm_off.apply_knobs({"systems.rumor_delay": false})
	rm_def.apply_knobs({})
	u.check(rm_def.state_hash() == rm_raw.state_hash(),
		"RumourContractEngine.apply_knobs({}) is 100% bit-identical to default state_hash")
	u.check(rm_off.effective_rumour_travel_days(45.0, 3) == 0
		and rm_off.effective_rumour_travel_days(0.0, 0) == 0
		and rm_def.effective_rumour_travel_days(0.0, 0) == 1
		and rm_def.effective_rumour_travel_days(15.0, 3) == 4
		and rm_def.effective_rumour_travel_days(45.0, 3) == 6
		and rm_off.compute_rumour_arrival_tick(10000, 45.0, 3) == 10000
		and rm_def.compute_rumour_arrival_tick(10000, 45.0, 3) > 10000,
		"systems.rumor_delay=false gives instant 0-day arrival while true scales >=1 day with distance")

	var rm_rt := RumourContractEngine.new(1, 1440)
	var rm_imp := rm_rt.import_state_dict(rm_off.export_state_dict(true), true)
	u.check(bool(rm_imp.get("ok", false)) and rm_rt.systems_rumor_delay_enabled == false
		and rm_rt.state_hash() == rm_off.state_hash(),
		"RumourContractEngine export/import round-trips systems_rumor_delay_enabled bit-exact")

	await process_frame
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	u.check(final_orphans - baseline_orphans == 0,
		"zero orphan nodes leaked (delta=%d)" % (final_orphans - baseline_orphans))
	quit(u.finish())
