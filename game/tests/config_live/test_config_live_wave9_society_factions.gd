extends SceneTree
## Wave 9C Headless Config-Reach Proof Suite: Society, Factions & World-Rules (+18 Knobs).
##
## Proves all 18 Wave 9C live runtime config knobs visibly and deterministically change
## simulation outputs across non-default values, while preserving 100% backward compatibility
## and byte-identical defaults when overrides are empty or omitted, with zero orphan nodes leaked.
##
## Run headless (never --quit):
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://tests/config_live/test_config_live_wave9_society_factions.gd

const U := preload("res://people/tests/t_util.gd")

const WAVE9C_KEYS: Array[String] = [
	"people.talent_spread",
	"people.faith_diversity",
	"people.quirk_count",
	"people.memory_cap",
	"people.name_style",
	"politics.policy_churn",
	"politics.independents",
	"sim.stagnation_guard",
	"factions.guilds",
	"factions.cults",
	"factions.bandits",
	"factions.orders",
	"factions.monster_tribes",
	"systems.migration",
	"economy.road_decay",
	"systems.dynamic_roads",
	"monsters.harvest_display",
	"tone.audio_variety",
]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _attr_dispersion(sim: NotablesV2Sim) -> int:
	var lo := 999
	var hi := -999
	for nid: int in NotablesV2Sim._sorted_int_keys(sim.notables):
		for av in (sim.notables[nid]["attributes"] as Array):
			var v := int(av)
			lo = mini(lo, v)
			hi = maxi(hi, v)
	return hi - lo if hi >= lo else 0


func _make_full_category_ledger(overrides: Dictionary, seed_val: int = 9201) -> FactionLedger:
	var fl := FactionLedger.new(seed_val)
	fl.register_faction({
		"id": "ash_cult",
		"name": "Covenant of Ash",
		"kind": "cult",
		"lawful": false,
		"max_infamy_for_rank": 1000,
		"rivals": ["hearth_watch"],
		"allies": [],
		"ethos": {"bold": 30, "kind": -40, "honest": -50, "greedy": 20, "pious": 85, "ambitious": 60, "loyal": 40, "hot": 35},
		"councillors": [
			{"id": 600001, "name": "Seer Maren", "role": "oracle", "traits": {"bold": 20, "kind": -30, "honest": -40, "greedy": 10, "pious": 90, "ambitious": 55, "loyal": 45, "hot": 30}},
		],
	})
	fl.register_faction({
		"id": "ironjaw_tribe",
		"name": "Ironjaw Warband",
		"kind": "monster_tribe",
		"lawful": false,
		"max_infamy_for_rank": 1000,
		"rivals": ["iron_crown"],
		"allies": [],
		"ethos": {"bold": 90, "kind": -65, "honest": -20, "greedy": 55, "pious": -30, "ambitious": 70, "loyal": 50, "hot": 85},
		"councillors": [
			{"id": 600101, "name": "Warchief Grak", "role": "chieftain", "traits": {"bold": 95, "kind": -70, "honest": -10, "greedy": 60, "pious": -25, "ambitious": 75, "loyal": 55, "hot": 90}},
		],
	})
	fl.register_slot(0)
	if not overrides.is_empty():
		fl.apply_knobs(overrides)
	return fl


func _run() -> void:
	await process_frame
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var u = U.new("config_live_wave9_society_factions")

	# ==================================================================
	# 0. Sanity: all 18 Wave 9C keys exist in data/config/schema.json
	# ==================================================================
	var schema: Dictionary = DataRoot.load_json("config/schema.json")
	var defs := {}
	for kd: Variant in schema.get("knobs", []):
		if kd is Dictionary:
			defs[String((kd as Dictionary).get("key", ""))] = kd
	var missing_keys: Array[String] = []
	for k: String in WAVE9C_KEYS:
		if not defs.has(k):
			missing_keys.append(k)
	u.check(missing_keys.is_empty() and WAVE9C_KEYS.size() == 18,
		"all 18 Wave 9C keys are declared in data/config/schema.json", missing_keys)

	# ==================================================================
	# 1. NotablesV2Sim (8 keys):
	#    people.talent_spread, people.faith_diversity, people.quirk_count,
	#    people.memory_cap, people.name_style, politics.policy_churn,
	#    politics.independents, sim.stagnation_guard
	# ==================================================================
	var nb_raw := NotablesV2Sim.new(9101)
	var nb_empty := NotablesV2Sim.new(9101)
	var r_nb_empty := nb_empty.apply_knobs({})
	nb_raw.seed_synthetic_fixture("imperial_succession")
	nb_empty.seed_synthetic_fixture("imperial_succession")
	nb_raw.step_days(10)
	nb_empty.step_days(10)
	u.check(bool(r_nb_empty["ok"]) and nb_empty.state_hash() == nb_raw.state_hash(),
		"NotablesV2Sim.apply_knobs({}) is 100% bit-identical to default behavior")

	# 1a. people.talent_spread (0.0 vs 1.0 vs 2.5)
	var nb_ts0 := NotablesV2Sim.new(9102)
	var nb_ts1 := NotablesV2Sim.new(9102)
	var nb_ts2 := NotablesV2Sim.new(9102)
	var nb_ts2_rep := NotablesV2Sim.new(9102)
	nb_ts0.apply_knobs({"people.talent_spread": 0.0})
	nb_ts1.apply_knobs({"people.talent_spread": 1.0})
	nb_ts2.apply_knobs({"people.talent_spread": 2.5})
	nb_ts2_rep.apply_knobs({"people.talent_spread": 2.5})
	for s_i: NotablesV2Sim in [nb_ts0, nb_ts1, nb_ts2, nb_ts2_rep]:
		s_i.seed_synthetic_fixture("imperial_succession")
	var span_ts0 := _attr_dispersion(nb_ts0)
	var span_ts1 := _attr_dispersion(nb_ts1)
	var span_ts2 := _attr_dispersion(nb_ts2)
	var gen_ts0 := nb_ts0.generate_notable_attributes(44001)
	var gen_ts2 := nb_ts2.generate_notable_attributes(44001)
	var gen_ts2_rep := nb_ts2_rep.generate_notable_attributes(44001)
	u.check(span_ts0 == 0 and span_ts1 > 0 and span_ts2 > span_ts1
		and gen_ts0 == [60, 60, 60, 60, 60] and gen_ts2 == gen_ts2_rep and gen_ts2 != gen_ts0,
		"people.talent_spread scales attribute dispersion deterministically (0.0=%d < 1.0=%d < 2.5=%d)" % [span_ts0, span_ts1, span_ts2])

	# 1b. people.faith_diversity (0.0 vs 1.0 vs 2.5)
	var nb_fd0 := NotablesV2Sim.new(9103)
	var nb_fd1 := NotablesV2Sim.new(9103)
	var nb_fd2 := NotablesV2Sim.new(9103)
	var nb_fd2_rep := NotablesV2Sim.new(9103)
	nb_fd0.apply_knobs({"people.faith_diversity": 0.0})
	nb_fd1.apply_knobs({"people.faith_diversity": 1.0})
	nb_fd2.apply_knobs({"people.faith_diversity": 2.5})
	nb_fd2_rep.apply_knobs({"people.faith_diversity": 2.5})
	var min_fd0 := 0
	var min_fd1 := 0
	var min_fd2 := 0
	var min_fd2_rep := 0
	for nid_f in range(1001, 1081):
		if nb_fd0.resolve_notable_faith(nid_f, "hearthfolk") != "hearth_vigil":
			min_fd0 += 1
		if nb_fd1.resolve_notable_faith(nid_f, "hearthfolk") != "hearth_vigil":
			min_fd1 += 1
		if nb_fd2.resolve_notable_faith(nid_f, "hearthfolk") != "hearth_vigil":
			min_fd2 += 1
		if nb_fd2_rep.resolve_notable_faith(nid_f, "hearthfolk") != "hearth_vigil":
			min_fd2_rep += 1
	u.check(min_fd0 == 0 and min_fd1 > 0 and min_fd2 > min_fd1 and min_fd2 == min_fd2_rep,
		"people.faith_diversity governs minority faith incidence (0.0=%d < 1.0=%d < 2.5=%d of 80)" % [min_fd0, min_fd1, min_fd2])

	# 1c. people.quirk_count ([0,0] vs [2,3] vs [4,5] vs scalar 1)
	var nb_q0 := NotablesV2Sim.new(9104)
	var nb_qdef := NotablesV2Sim.new(9104)
	var nb_qhi := NotablesV2Sim.new(9104)
	var nb_qsc := NotablesV2Sim.new(9104)
	nb_q0.apply_knobs({"people.quirk_count": [0, 0]})
	nb_qdef.apply_knobs({"people.quirk_count": [2, 3]})
	nb_qhi.apply_knobs({"people.quirk_count": [4, 5]})
	nb_qsc.apply_knobs({"people.quirk_count": 1})
	var q0_ok := true
	var qdef_ok := true
	var qhi_ok := true
	var qsc_ok := true
	for nid_q in range(2001, 2021):
		var a0 := nb_q0.generate_notable_quirks(nid_q)
		var ad := nb_qdef.generate_notable_quirks(nid_q)
		var ah := nb_qhi.generate_notable_quirks(nid_q)
		var asc := nb_qsc.generate_notable_quirks(nid_q)
		if a0.size() != 0:
			q0_ok = false
		if ad.size() < 2 or ad.size() > 3:
			qdef_ok = false
		if ah.size() < 4 or ah.size() > 5:
			qhi_ok = false
		if asc.size() != 1:
			qsc_ok = false
		# Check distinctness on high-quirk roll
		var uniq := {}
		for qstr: String in ah:
			uniq[qstr] = true
		if uniq.size() != ah.size():
			qhi_ok = false
	u.check(q0_ok and qdef_ok and qhi_ok and qsc_ok,
		"people.quirk_count enforces [0,0], [2,3], [4,5] distinct quirks and scalar int gracefully")

	# 1d. people.memory_cap (8 vs 32 vs 64 + live trim)
	var nb_m8 := NotablesV2Sim.new(9105)
	var nb_m32 := NotablesV2Sim.new(9105)
	var nb_m64 := NotablesV2Sim.new(9105)
	nb_m8.apply_knobs({"people.memory_cap": 8})
	nb_m32.apply_knobs({"people.memory_cap": 32})
	nb_m64.apply_knobs({"people.memory_cap": 64})
	for sm: NotablesV2Sim in [nb_m8, nb_m32, nb_m64]:
		sm.seed_synthetic_fixture("imperial_succession")
		for mi in 70:
			sm.record_memory(100001, "court", "mem_%d" % mi)
	var mem8 := nb_m8.get_notable_memories(100001)
	var mem32 := nb_m32.get_notable_memories(100001)
	var mem64 := nb_m64.get_notable_memories(100001)
	nb_m64.apply_knobs({"people.memory_cap": 12})
	var mem_trimmed := nb_m64.get_notable_memories(100001)
	u.check(mem8.size() == 8 and String((mem8[0] as Dictionary)["summary"]) == "mem_62" and String((mem8[-1] as Dictionary)["summary"]) == "mem_69"
		and mem32.size() == 32 and String((mem32[0] as Dictionary)["summary"]) == "mem_38"
		and mem64.size() == 64 and String((mem64[0] as Dictionary)["summary"]) == "mem_6"
		and mem_trimmed.size() == 12 and String((mem_trimmed[0] as Dictionary)["summary"]) == "mem_58",
		"people.memory_cap bounds notable ring buffer (8/32/64) & trims oldest on cap shrink (64->12)")

	# 1e. people.name_style (culture vs anglo/norse/latin/fey/mixed)
	var style_outputs := {}
	for st_name: String in ["culture", "anglo", "norse", "latin", "fey", "mixed"]:
		var nb_ns := NotablesV2Sim.new(9106)
		nb_ns.apply_knobs({"people.name_style": st_name})
		nb_ns.seed_synthetic_fixture("imperial_succession")
		var sample_names: Array[String] = []
		for tag_i in range(1, 7):
			sample_names.append(nb_ns.generate_notable_name("hearthfolk", tag_i))
		style_outputs[st_name] = {
			"ruler_name": String(nb_ns.notables[100001]["name"]),
			"samples": sample_names,
		}
	var unique_sample_sets := {}
	for st_k: String in style_outputs.keys():
		unique_sample_sets[str((style_outputs[st_k] as Dictionary)["samples"])] = true
	u.check(String((style_outputs["culture"] as Dictionary)["ruler_name"]) == "King Aldric Valen"
		and String((style_outputs["norse"] as Dictionary)["ruler_name"]) != "King Aldric Valen"
		and String((style_outputs["latin"] as Dictionary)["ruler_name"]) != String((style_outputs["fey"] as Dictionary)["ruler_name"])
		and unique_sample_sets.size() == 6,
		"people.name_style yields 6 distinct deterministic name tables & preserves default culture names")

	# 1f. politics.policy_churn (0.0 vs 1.0 vs 2.5)
	var nb_pc0 := NotablesV2Sim.new(9107)
	var nb_pc1 := NotablesV2Sim.new(9107)
	var nb_pc2 := NotablesV2Sim.new(9107)
	nb_pc0.apply_knobs({"politics.policy_churn": 0.0})
	nb_pc1.apply_knobs({"politics.policy_churn": 1.0})
	nb_pc2.apply_knobs({"politics.policy_churn": 2.5})
	for spc: NotablesV2Sim in [nb_pc0, nb_pc1, nb_pc2]:
		spc.seed_synthetic_fixture("imperial_succession")
		spc.step_days(150)
	var ch0 := nb_pc0.proclamations.size()
	var ch1 := nb_pc1.proclamations.size()
	var ch2 := nb_pc2.proclamations.size()
	u.check(nb_pc0.policy_churn_cooldown_days(30) == -1
		and nb_pc1.policy_churn_cooldown_days(30) == 30
		and nb_pc2.policy_churn_cooldown_days(30) == 12
		and ch0 == 0 and ch1 >= 1 and ch2 > ch1,
		"politics.policy_churn scales ruler policy turnover (0.0=%d frozen, 1.0=%d, 2.5=%d edicts/150d)" % [ch0, ch1, ch2])

	# 1g. politics.independents ([] vs ["free_holds"] vs ["colonies", "city_states", "free_holds"])
	var nb_in_none := NotablesV2Sim.new(9108)
	var nb_in_def := NotablesV2Sim.new(9108)
	var nb_in_all := NotablesV2Sim.new(9108)
	nb_in_none.apply_knobs({"politics.independents": []})
	nb_in_def.apply_knobs({"politics.independents": ["free_holds"]})
	nb_in_all.apply_knobs({"politics.independents": ["colonies", "city_states", "free_holds"]})
	for sin: NotablesV2Sim in [nb_in_none, nb_in_def, nb_in_all]:
		sin.seed_synthetic_fixture("imperial_succession")
	var ev_none := nb_in_none.evaluate_independent_polity(300002, "free_holds", true)
	var ev_def_cs := nb_in_def.evaluate_independent_polity(300002, "city_states", true)
	var ev_def_fh := nb_in_def.evaluate_independent_polity(300002, "free_holds", false)
	var ev_all_cs := nb_in_all.evaluate_independent_polity(300002, "city_states", true)
	u.check(not nb_in_none.allowed_independent_kind("free_holds") and not bool(ev_none["ok"])
		and nb_in_def.allowed_independent_kind("free_holds") and not nb_in_def.allowed_independent_kind("city_states")
		and not bool(ev_def_cs["ok"]) and bool(ev_def_fh["ok"])
		and nb_in_all.allowed_independent_kind("city_states") and nb_in_all.allowed_independent_kind("colonies")
		and bool(ev_all_cs["ok"]) and bool(ev_all_cs["committed"]) and nb_in_all.realms.size() == 2,
		"politics.independents gates independent polity kinds ([] blocks all, default free_holds only, full unlocks city_states)")

	# 1h. sim.stagnation_guard (false vs true at 60 frozen years) + lossless persistence round-trip
	var nb_sg_off := NotablesV2Sim.new(9109)
	var nb_sg_on := NotablesV2Sim.new(9109)
	nb_sg_off.apply_knobs({"sim.stagnation_guard": false, "politics.policy_churn": 0.0})
	nb_sg_on.apply_knobs({"sim.stagnation_guard": true, "politics.policy_churn": 0.0})
	nb_sg_off.seed_synthetic_fixture("imperial_succession")
	nb_sg_on.seed_synthetic_fixture("imperial_succession")
	nb_sg_off.record_stagnation_years(60)
	nb_sg_on.record_stagnation_years(60)
	var p_off_id := int(nb_sg_off.create_plot("embezzle_tithe", 100006, 500001, 500001, 300001, [100011])["plot"]["id"])
	var p_on_id := int(nb_sg_on.create_plot("embezzle_tithe", 100006, 500001, 500001, 300001, [100011])["plot"]["id"])
	nb_sg_off.step_days(3)
	nb_sg_on.step_days(3)
	var prog_sg_off := float(nb_sg_off.plots[p_off_id]["progress"])
	var prog_sg_on := float(nb_sg_on.plots[p_on_id]["progress"])
	var boost_off := nb_sg_off.compute_stagnation_dynamism_boost()
	var boost_on := nb_sg_on.compute_stagnation_dynamism_boost()
	u.check(is_zero_approx(boost_off) and boost_on > 0.50 and prog_sg_on > prog_sg_off,
		"sim.stagnation_guard injects dynamism after >=50 frozen years (off=%.3f prog=%.3f vs on=%.3f prog=%.3f)" % [
			boost_off, prog_sg_off, boost_on, prog_sg_on])

	# Persistence round-trip with all 8 Wave 9C knobs non-default
	var nb_save := NotablesV2Sim.new(9110)
	nb_save.apply_knobs({
		"people.talent_spread": 2.2,
		"people.faith_diversity": 2.4,
		"people.quirk_count": [4, 5],
		"people.memory_cap": 16,
		"people.name_style": "norse",
		"politics.policy_churn": 2.0,
		"politics.independents": ["city_states", "colonies"],
		"sim.stagnation_guard": false,
	})
	nb_save.seed_synthetic_fixture("imperial_succession")
	nb_save.record_memory(100001, "treaty", "Northern Pact")
	var nb_save_hash := nb_save.state_hash()
	var nb_rt := NotablesV2Sim.new(1)
	var nb_imp := nb_rt.from_save_dict(nb_save.to_save_dict())
	u.check(bool(nb_imp["ok"]) and nb_rt.state_hash() == nb_save_hash
		and is_equal_approx(nb_rt.knob_talent_spread, 2.2)
		and is_equal_approx(nb_rt.knob_faith_diversity, 2.4)
		and nb_rt.get_quirk_range() == [4, 5]
		and nb_rt.knob_memory_cap == 16
		and nb_rt.knob_name_style == "norse"
		and is_equal_approx(nb_rt.knob_policy_churn, 2.0)
		and nb_rt.knob_independents == ["city_states", "colonies"]
		and nb_rt.knob_stagnation_guard == false,
		"NotablesV2Sim save/load round-trips all 8 Wave 9C knobs bit-identically")

	# ==================================================================
	# 2. FactionLedger (5 keys):
	#    factions.guilds, factions.cults, factions.bandits,
	#    factions.orders, factions.monster_tribes
	# ==================================================================
	var fl_raw := FactionLedger.new(9201)
	var fl_empty := FactionLedger.new(9201)
	fl_raw.register_slot(0)
	fl_empty.register_slot(0)
	var r_fl_empty := fl_empty.apply_knobs({})
	u.check(bool(r_fl_empty["ok"]) and fl_empty.state_hash() == fl_raw.state_hash(),
		"FactionLedger.apply_knobs({}) is 100% bit-identical to default state_hash")

	var fac_cases := [
		{"knob": "factions.guilds", "cat": "guild", "fid": "free_guild", "deed": "escort_caravan"},
		{"knob": "factions.cults", "cat": "cult", "fid": "ash_cult", "deed": "desecrate_shrine"},
		{"knob": "factions.bandits", "cat": "bandit", "fid": "red_lanterns", "deed": "raid_caravan"},
		{"knob": "factions.orders", "cat": "order", "fid": "hearth_watch", "deed": "defend_town"},
		{"knob": "factions.monster_tribes", "cat": "monster_tribe", "fid": "ironjaw_tribe", "deed": "raid_caravan"},
	]
	for fc: Dictionary in fac_cases:
		var kname := String(fc["knob"])
		var cat := String(fc["cat"])
		var fid := String(fc["fid"])
		var deed := String(fc["deed"])
		var fl_off := _make_full_category_ledger({kname: "off"})
		var fl_few := _make_full_category_ledger({kname: "few"})
		var fl_norm := _make_full_category_ledger({kname: "normal"})
		var fl_many := _make_full_category_ledger({kname: "many"})

		var d_off := fl_off.apply_deed(0, fid, deed, 0, 1.0)
		var d_few := fl_few.apply_deed(0, fid, deed, 0, 1.0)
		var d_norm := fl_norm.apply_deed(0, fid, deed, 0, 1.0)
		var d_many := fl_many.apply_deed(0, fid, deed, 0, 1.0)

		var sd_off := absi(int(d_off["standing_delta"]))
		var sd_few := absi(int(d_few["standing_delta"]))
		var sd_norm := absi(int(d_norm["standing_delta"]))
		var sd_many := absi(int(d_many["standing_delta"]))

		var roster_off := fl_off.seed_faction_roster([{"id": "extra_" + cat, "name": "Extra", "kind": cat}])
		var roster_many := fl_many.seed_faction_roster([{"id": "extra_" + cat, "name": "Extra", "kind": cat}])

		u.check(not fl_off.is_faction_category_enabled(cat)
			and is_zero_approx(fl_off.faction_density_scale(cat))
			and is_zero_approx(fl_off.council_presence_weight(fid))
			and fl_off.active_roster_count(cat, 4) == 0
			and bool(d_off.get("suppressed", false)) and sd_off == 0
			and (roster_off["seeded_ids"] as Array).is_empty() and (roster_off["skipped_off_ids"] as Array).size() == 1
			and is_equal_approx(fl_few.faction_density_scale(cat), 0.5)
			and is_equal_approx(fl_norm.faction_density_scale(cat), 1.0)
			and is_equal_approx(fl_many.faction_density_scale(cat), 1.8)
			and is_equal_approx(fl_many.council_presence_weight(fid), 1.8)
			and fl_many.active_roster_count(cat, 4) == 7
			and (roster_many["seeded_ids"] as Array).size() == 1
			and sd_off == 0 and sd_few > 0 and sd_norm > sd_few and sd_many > sd_norm,
			"%s scales density, roster, presence & deed deltas (off=%d < few=%d < normal=%d < many=%d)" % [
				kname, sd_off, sd_few, sd_norm, sd_many])

	var fl_save := _make_full_category_ledger({
		"factions.guilds": "many",
		"factions.cults": "off",
		"factions.bandits": "few",
		"factions.orders": "many",
		"factions.monster_tribes": "off",
	})
	var fl_hash := fl_save.state_hash()
	var fl_rt := FactionLedger.new(1)
	var fl_imp := fl_rt.from_save_dict(fl_save.to_save_dict())
	u.check(bool(fl_imp["ok"]) and fl_rt.state_hash() == fl_hash
		and fl_rt.knob_factions_guilds == "many" and fl_rt.knob_factions_cults == "off"
		and fl_rt.knob_factions_bandits == "few" and fl_rt.knob_factions_orders == "many"
		and fl_rt.knob_factions_monster_tribes == "off",
		"FactionLedger save/load round-trips all 5 faction density knobs bit-identically")

	# ==================================================================
	# 3. RealmWatch (1 key): systems.migration
	# ==================================================================
	var boot_opts := {"preset": "old_empire", "seed": 12, "jump_in_year": 2, "player_slots": [0], "live_cadence": false}
	var vs_mig_on := ValleySession.new()
	var vs_mig_off := ValleySession.new()
	var b_on := vs_mig_on.boot(boot_opts.duplicate(true))
	var b_off := vs_mig_off.boot(boot_opts.duplicate(true))
	var rw_on: RealmWatch = vs_mig_on.realm_watch
	var rw_off: RealmWatch = vs_mig_off.realm_watch
	var r_rw_empty := rw_on.apply_knobs({})
	var r_rw_off := rw_off.apply_knobs({"systems.migration": false})
	var u_on := rw_on.update(true)
	var u_off := rw_off.update(true)
	var ref_logs_on := rw_on.log.filter(func(e: Dictionary) -> bool: return String(e.get("kind", "")) == "refugees").size()
	var ref_logs_off := rw_off.log.filter(func(e: Dictionary) -> bool: return String(e.get("kind", "")) == "refugees").size()
	var ref_toasts_off := vs_mig_off.notice_feed.get_toasts(0).filter(func(t: Dictionary) -> bool: return String(t.get("entry_key", "")) == "event.Refugees").size()
	var shift_on := rw_on.evaluate_migration_shift(400, 300, 0.5)
	var shift_off := rw_off.evaluate_migration_shift(400, 300, 0.5)
	var rw_snap := rw_off.to_save_dict()
	var rw_rt := RealmWatch.new(null)
	var rw_rt_err := rw_rt.from_save_dict(rw_snap)
	var rw_on_snap := rw_on.to_save_dict()
	u.check(bool(b_on.get("ok", false)) and bool(b_off.get("ok", false))
		and bool(r_rw_empty["ok"]) and bool(r_rw_off["ok"])
		and int(u_on.get("refugees", 0)) >= 1 and ref_logs_on >= 1
		and int(u_off.get("refugees", 0)) == 0 and ref_logs_off == 0 and ref_toasts_off == 0
		and int(u_off.get("heralds", 0)) >= 2 and int(u_off.get("levied", 0)) >= 1
		and int(shift_on["moved"]) > 0 and int(shift_off["moved"]) == 0
		and rw_rt_err == "" and rw_rt.knob_systems_migration == false
		and not rw_on_snap.has("systems_migration"),
		"systems.migration=false suppresses refugees (%d->%d) & pop drift (%d->0) while war/levy stay active" % [
			int(u_on.get("refugees", 0)), int(u_off.get("refugees", 0)), int(shift_on["moved"])])
	vs_mig_on.release()
	vs_mig_off.release()

	# ==================================================================
	# 4. PostRoadsSim (2 keys): economy.road_decay, systems.dynamic_roads
	# ==================================================================
	var pr_raw := PostRoadsSim.new(9401)
	var pr_empty := PostRoadsSim.new(9401)
	var r_pr_empty := pr_empty.apply_knobs({})
	u.check(bool(r_pr_empty["ok"]) and pr_empty.state_hash() == pr_raw.state_hash(),
		"PostRoadsSim.apply_knobs({}) is 100% bit-identical to default state_hash")

	# 4a. economy.road_decay (0.0 vs 1.0 vs 2.5 via advance_day & advance_tick)
	var pr_d0 := PostRoadsSim.new(9402)
	var pr_d1 := PostRoadsSim.new(9402)
	var pr_d2 := PostRoadsSim.new(9402)
	pr_d0.apply_knobs({"economy.road_decay": 0.0})
	pr_d1.apply_knobs({"economy.road_decay": 1.0})
	pr_d2.apply_knobs({"economy.road_decay": 2.5})
	var ck_test := pr_d0.list_corridor_keys()[0]
	pr_d0.advance_day(12)
	pr_d1.advance_day(12)
	pr_d2.advance_day(12)
	pr_d0.advance_tick(PostRoadsSim.TICKS_PER_DAY * 3)
	pr_d1.advance_tick(PostRoadsSim.TICKS_PER_DAY * 3)
	pr_d2.advance_tick(PostRoadsSim.TICKS_PER_DAY * 3)
	var c_d0 := pr_d0.get_corridor(ck_test)
	var c_d1 := pr_d1.get_corridor(ck_test)
	var c_d2 := pr_d2.get_corridor(ck_test)
	var rt_d0 := pr_d0.find_post_route(4101, 4104)
	var est_d0 := pr_d0.estimate_courier_transit(0, rt_d0)
	var est_d2 := pr_d2.estimate_courier_transit(0, pr_d2.find_post_route(4101, 4104))
	u.check(int(c_d0["road_condition_bp"]) == PostRoadsSim.ROAD_CONDITION_DEFAULT_BP
		and String(c_d0["road_grade"]) == "packed_road"
		and int(c_d1["road_condition_bp"]) < int(c_d0["road_condition_bp"])
		and String(c_d1["road_grade"]) == "dirt_track"
		and int(c_d2["road_condition_bp"]) < int(c_d1["road_condition_bp"])
		and String(c_d2["road_grade"]) == "overgrown_track"
		and int(est_d2["info_lag_hours"]) > int(est_d0["info_lag_hours"]),
		"economy.road_decay scales unused road wear (0.0=%d, 1.0=%d, 2.5=%d bp) & slows courier lag (%dh->%dh)" % [
			int(c_d0["road_condition_bp"]), int(c_d1["road_condition_bp"]), int(c_d2["road_condition_bp"]),
			int(est_d0["info_lag_hours"]), int(est_d2["info_lag_hours"])])

	# 4b. systems.dynamic_roads (false vs true — freezes both decay and traffic upgrade; couriers & tolls still work)
	var pr_dyn_off := PostRoadsSim.new(9403)
	var pr_dyn_on := PostRoadsSim.new(9403)
	pr_dyn_off.register_slot(0, "Postmaster_Static", "Royal Postmaster", "imperial", 4000)
	pr_dyn_on.register_slot(0, "Postmaster_Dynamic", "Royal Postmaster", "imperial", 4000)
	pr_dyn_off.apply_knobs({"systems.dynamic_roads": false, "economy.road_decay": 2.5})
	pr_dyn_on.apply_knobs({"systems.dynamic_roads": true, "economy.road_decay": 2.5})
	var ck_busy := pr_dyn_off.list_corridor_keys()[0]
	var ck_idle := pr_dyn_off.list_corridor_keys()[1]
	pr_dyn_off.submit_command(0, &"post_build_infrastructure", {"corridor_key": ck_busy, "structure_kind": "stone_toll_bridge"})
	pr_dyn_on.submit_command(0, &"post_build_infrastructure", {"corridor_key": ck_busy, "structure_kind": "stone_toll_bridge"})
	var toll_off := pr_dyn_off.collect_bridge_tolls(ck_busy, 16)
	pr_dyn_on.collect_bridge_tolls(ck_busy, 16)
	var disp_off := pr_dyn_off.submit_command(0, &"post_dispatch_courier", {"origin_id": 4101, "dest_id": 4102, "dispatch_kind": "royal_decree"})
	pr_dyn_off.advance_day(10)
	pr_dyn_on.advance_day(10)
	var off_busy := pr_dyn_off.get_corridor(ck_busy)
	var on_busy := pr_dyn_on.get_corridor(ck_busy)
	var off_idle := pr_dyn_off.get_corridor(ck_idle)
	var on_idle := pr_dyn_on.get_corridor(ck_idle)
	var pr_hash := pr_dyn_off.state_hash()
	var pr_rt := PostRoadsSim.new(1)
	var pr_imp := pr_rt.import_state_dict(pr_dyn_off.export_state_dict(true), true)
	u.check(int(off_busy["road_condition_bp"]) == PostRoadsSim.ROAD_CONDITION_DEFAULT_BP
		and String(off_busy["road_grade"]) == "packed_road"
		and int(off_idle["road_condition_bp"]) == PostRoadsSim.ROAD_CONDITION_DEFAULT_BP
		and String(on_busy["road_grade"]) == "cobble_highway"
		and int(on_idle["road_condition_bp"]) < int(off_idle["road_condition_bp"])
		and bool(toll_off["ok"]) and bool(disp_off["ok"])
		and bool(pr_dyn_off.audit_copper_accounting()["ok"])
		and bool(pr_imp["ok"]) and pr_rt.state_hash() == pr_hash and pr_rt.knob_systems_dynamic_roads == false,
		"systems.dynamic_roads=false freezes upgrades & wear while tolls/couriers conserve 0 cp & round-trip")

	# ==================================================================
	# 5. WildlifeEcologySim (1 key): monsters.harvest_display
	# ==================================================================
	var eco_raw := WildlifeEcologySim.new(9501, 1000)
	var eco_empty := WildlifeEcologySim.new(9501, 1000)
	eco_empty.apply_knobs({})
	u.check(eco_empty.state_digest() == eco_raw.state_digest(),
		"WildlifeEcologySim.apply_knobs({}) is 100% bit-identical to default state_digest")

	var eco_auto := WildlifeEcologySim.new(9502, 1000)
	var eco_inv := WildlifeEcologySim.new(9502, 1000)
	eco_auto.apply_knobs({"monsters.harvest_display": "auto"})
	eco_inv.apply_knobs({"monsters.harvest_display": "inventory_only"})
	eco_auto.register_hunter_slot(0, 7101, {"gore_level": "full"})
	eco_inv.register_hunter_slot(0, 7101, {"gore_level": "full"})

	var hm_auto_full := eco_auto.harvest_display_mode("full")
	var hm_auto_off := eco_auto.harvest_display_mode("off")
	var hm_inv_full := eco_inv.harvest_display_mode("full")
	var h_auto := eco_auto.hunt_herbivores(0, "temperate_woodland", 2, {"species_id": "red_deer"})
	var h_inv := eco_inv.hunt_herbivores(0, "temperate_woodland", 2, {"species_id": "red_deer"})
	var sp_inv := eco_inv.spawn_spoor_trail(0, "temperate_woodland", "red_deer", "blood_trail")

	var eco_hash := eco_inv.state_digest()
	var eco_rt := WildlifeEcologySim.new(1, 1000)
	eco_rt.import_state_dict(eco_inv.export_state_dict())
	u.check(bool(hm_auto_full["show_carcass_work"]) and String(hm_auto_full["routing"]) == "world_carcass"
		and not bool(hm_auto_off["show_carcass_work"]) and String(hm_auto_off["routing"]) == "inventory_only"
		and not bool(hm_inv_full["show_carcass_work"]) and String(hm_inv_full["routing"]) == "inventory_only"
		and bool(h_auto["carcass_spawned"]) and String((h_auto["spoor_trail"] as Dictionary)["kind"]) == "blood_trail"
		and not bool(h_inv["carcass_spawned"]) and bool((h_inv["spoor_trail"] as Dictionary).get("suppressed", false))
		and int(h_inv["inventory_yield_units"]) == 4
		and String(sp_inv["kind"]) == "crushed_fern" and bool(sp_inv["gore_remapped"])
		and eco_rt.knob_monsters_harvest_display == "inventory_only" and eco_rt.state_digest() == eco_hash,
		"monsters.harvest_display='inventory_only' suppresses carcass work even at gore='full' & persists cleanly")

	# ==================================================================
	# 6. MaterialAudio (1 key): tone.audio_variety
	# ==================================================================
	var ma_raw := MaterialAudio.new()
	var ma_empty := MaterialAudio.new()
	var r_ma_empty := ma_empty.apply_knobs({})
	var sfx_raw := ma_raw.play_sfx(0, &"step_stone")
	var sfx_emp := ma_empty.play_sfx(0, &"step_stone")
	var brk_raw := ma_raw.voice_bark(0, &"guard", &"guard", "Hold the line.")
	var brk_emp := ma_empty.voice_bark(0, &"guard", &"guard", "Hold the line.")
	u.check(bool(r_ma_empty["ok"])
		and is_equal_approx(float(sfx_raw["pitch"]), float(sfx_emp["pitch"]))
		and brk_raw["notes_hz"] == brk_emp["notes_hz"],
		"MaterialAudio.apply_knobs({}) is 100% bit-identical to default pitch & bark contours")

	var ma_0 := MaterialAudio.new()
	var ma_1 := MaterialAudio.new()
	var ma_2 := MaterialAudio.new()
	var ma_2_rep := MaterialAudio.new()
	ma_0.apply_knobs({"tone.audio_variety": 0.0})
	ma_1.apply_knobs({"tone.audio_variety": 1.0})
	ma_2.apply_knobs({"tone.audio_variety": 2.0})
	ma_2_rep.apply_knobs({"tone.audio_variety": 2.0})

	var p0_lo := 99.0
	var p0_hi := -99.0
	var p1_lo := 99.0
	var p1_hi := -99.0
	var p2_lo := 99.0
	var p2_hi := -99.0
	var v0_set := {}
	var v2_set := {}
	var det_sfx_ok := true
	for si in 16:
		var e0 := ma_0.play_sfx(0, &"step_stone")
		var e1 := ma_1.play_sfx(0, &"step_stone")
		var e2 := ma_2.play_sfx(0, &"step_stone")
		var e2r := ma_2_rep.play_sfx(0, &"step_stone")
		var f0 := float(e0["pitch"])
		var f1 := float(e1["pitch"])
		var f2 := float(e2["pitch"])
		p0_lo = minf(p0_lo, f0); p0_hi = maxf(p0_hi, f0)
		p1_lo = minf(p1_lo, f1); p1_hi = maxf(p1_hi, f1)
		p2_lo = minf(p2_lo, f2); p2_hi = maxf(p2_hi, f2)
		v0_set[int(e0["variant"])] = true
		v2_set[int(e2["variant"])] = true
		if not is_equal_approx(f2, float(e2r["pitch"])) or int(e2["variant"]) != int(e2r["variant"]):
			det_sfx_ok = false

	var hz0_span := 0.0
	var hz1_span := 0.0
	var hz2_span := 0.0
	var det_bark_ok := true
	var bounds_ok := p2_lo >= 0.72 and p2_hi <= 1.32
	for bi in 8:
		var line := "Hail traveller %d!" % bi
		var b0 := ma_0.voice_bark(0, &"merchant", &"merchant", line)
		var b1 := ma_1.voice_bark(0, &"merchant", &"merchant", line)
		var b2 := ma_2.voice_bark(0, &"merchant", &"merchant", line)
		var b2r := ma_2_rep.voice_bark(0, &"merchant", &"merchant", line)
		if b2["notes_hz"] != b2r["notes_hz"]:
			det_bark_ok = false
		var n0: Array = b0["notes_hz"]
		var n1: Array = b1["notes_hz"]
		var n2: Array = b2["notes_hz"]
		hz0_span = maxf(hz0_span, _array_span(n0))
		hz1_span = maxf(hz1_span, _array_span(n1))
		hz2_span = maxf(hz2_span, _array_span(n2))
		for hz_v in n2:
			if float(hz_v) < 75.0 or float(hz_v) > 960.0:
				bounds_ok = false

	# Verify per-slot isolation holds at non-default variety=2.0
	var ma_iso_a := MaterialAudio.new()
	var ma_iso_b := MaterialAudio.new()
	ma_iso_a.apply_knobs({"tone.audio_variety": 2.0})
	ma_iso_b.apply_knobs({"tone.audio_variety": 2.0})
	for _k in 5:
		ma_iso_b.play_sfx(0, &"step_wood")
		ma_iso_b.voice_bark(0, &"guard", &"guard", "Move along.")
	var iso_a := ma_iso_a.play_sfx(1, &"step_stone")
	var iso_b := ma_iso_b.play_sfx(1, &"step_stone")
	var iso_ok := is_equal_approx(float(iso_a["pitch"]), float(iso_b["pitch"])) and int(iso_a["variant"]) == int(iso_b["variant"])

	var p0_span := p0_hi - p0_lo
	var p1_span := p1_hi - p1_lo
	var p2_span := p2_hi - p2_lo
	u.check(is_equal_approx(p0_lo, 1.0) and is_zero_approx(p0_span) and v0_set.size() == 1 and v0_set.has(0)
		and p1_span > 0.08 and p2_span > p1_span and v2_set.size() >= 2
		and is_zero_approx(hz0_span) and hz1_span > 0.0 and hz2_span > hz1_span
		and det_sfx_ok and det_bark_ok and bounds_ok and iso_ok,
		"tone.audio_variety scales SFX pitch/variant (span %.3f/%.3f/%.3f) & bark Hz spread (%.1f/%.1f/%.1f) deterministically" % [
			p0_span, p1_span, p2_span, hz0_span, hz1_span, hz2_span])

	await process_frame
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	u.check(final_orphans - baseline_orphans == 0,
		"zero orphan nodes leaked (delta=%d)" % (final_orphans - baseline_orphans))
	quit(u.finish())


static func _array_span(arr: Array) -> float:
	if arr.is_empty():
		return 0.0
	var lo := float(arr[0])
	var hi := float(arr[0])
	for x in arr:
		var fv := float(x)
		lo = minf(lo, fv)
		hi = maxf(hi, fv)
	return hi - lo
