extends SceneTree
## Phase B Config-Reach Live Proof Suite (tools/config_reach/config_reach.py).
##
## Proves that every promoted live GDScript knob (Progression, Council/Notables, M9 Magic Law & Morphology,
## Crafting Complexity, ValleySpellCaster budgets, Opening/Inn dark_places & rest_compression, Cloud M RealmKnobs,
## ValleyRankVerbs & ValleyManor) genuinely flows from `config_overrides` into the live runtime subsystem and
## produces distinct observable values/outcomes when overridden vs default.
##
##   godot --headless --path game --script res://tests/config_live/test_config_live_phase_b_reach.gd

const U := preload("res://people/tests/t_util.gd")
const People := preload("res://people/valley_people.gd")
const OpeningDirectorT := preload("res://people/opening_director.gd")

const REALM_KNOB_CASES := {
	"politics.news_floor_realm": 0.45,
	"politics.watch_reach_km": 3.5,
	"politics.levy_named_max": 6,
	"politics.levy_fell_rate": 0.40,
	"politics.levy_wounded_rate": 0.55,
	"politics.recent_succession_days": 180,
	"politics.battle_troops_per_soldier": 42,
	"politics.battle_slice_min": 8,
	"politics.battle_slice_max": 38,
	"politics.battle_meet_km": 4.0,
	"politics.battle_leave_m": 120.0,
	"politics.tithe_every_days": 14,
	"politics.tithe_war_bp": 300,
	"politics.toll_base_cp": 9,
	"politics.toll_max_cp": 60,
	"politics.refugee_walkers_max": 6,
	"politics.refugee_food_bp": 800,
}

const RANK_MANOR_CASES := {
	"player.watch_shift_pay": 45,
	"player.requisition_days": 30,
	"player.levy_days": 21,
	"player.war_band_scale": 2.0,
	"player.manor_raid_rate": 2.5,
	"player.manor_produce_scale": 1.8,
	"player.manor_war_tax": 350,
}

const CASTER_BUDGET_CASES := {
	"magic.cell_cap": 4000,
	"magic.cells_per_second": 20000,
	"magic.burning_cells_cap": 1800,
	"perf.matter_radius_m": 12.0,
}


func _initialize() -> void:
	_run.call_deferred()


func _boot_session(ov: Dictionary) -> ValleySession:
	var s := ValleySession.new()
	var res := s.boot({
		"seed": 7,
		"preset": "old_empire",
		"jump_in_year": 2,
		"threads": 2,
		"player_slots": [0],
		"config_overrides": ov,
	})
	if not bool(res.get("ok", false)):
		printerr("ValleySession boot failed: %s" % String(res.get("error", "")))
		return null
	return s


func _run() -> void:
	var u = U.new("config_live_phase_b_reach")

	# 1. Verify schema marks every covered knob as live.
	var schema: Dictionary = DataRoot.load_json("config/schema.json")
	var defs := {}
	for kd: Variant in schema.get("knobs", []):
		if kd is Dictionary:
			defs[String((kd as Dictionary).get("key", ""))] = kd

	var all_keys: Array[String] = [
		"player.companion_cap", "player.property_upkeep",
		"politics.law_harshness", "politics.election_volatility", "politics.plot_rate",
		"politics.succession_crisis_rate", "systems.plots", "systems.succession_crises",
		"magic.npc_casters", "player.morphology", "crafting.complexity",
		"content.dark_places", "time.rest_compression",
	]
	for k: String in CASTER_BUDGET_CASES:
		all_keys.append(k)
	for k: String in REALM_KNOB_CASES:
		all_keys.append(k)
	for k: String in RANK_MANOR_CASES:
		all_keys.append(k)

	var non_live: Array[String] = []
	for k: String in all_keys:
		if String((defs.get(k, {}) as Dictionary).get("reach", "")) != "live":
			non_live.append(k)
	u.check(non_live.is_empty(), "all %d Phase-B reach knobs are marked live in schema.json" % all_keys.size(), non_live)

	# 2. Boot baseline default ValleySession vs overridden ValleySession.
	var ov := {
		"player.companion_cap": 1,
		"player.property_upkeep": 2.5,
		"politics.law_harshness": 1.8,
		"politics.election_volatility": 1.9,
		"politics.plot_rate": "none",
		"politics.succession_crisis_rate": 2.4,
		"systems.plots": false,
		"systems.succession_crises": false,
		"magic.npc_casters": "none",
		"player.morphology": "off",
		"crafting.complexity": "deep",
		"content.dark_places": 0.0,
		"time.rest_compression": 30.0,
	}
	for k: String in CASTER_BUDGET_CASES:
		ov[k] = CASTER_BUDGET_CASES[k]
	for k: String in REALM_KNOB_CASES:
		ov[k] = REALM_KNOB_CASES[k]
	for k: String in RANK_MANOR_CASES:
		ov[k] = RANK_MANOR_CASES[k]

	var s_base := _boot_session({})
	var s_mod := _boot_session(ov)
	u.check(s_base != null and s_mod != null, "both default and overridden ValleySession instances boot cleanly")
	if s_base == null or s_mod == null:
		quit(u.finish())
		return

	# 3. Progression knobs: player.companion_cap & player.property_upkeep.
	var cp_base: CompanionParty = s_base.progression.companion_party
	var cp_mod: CompanionParty = s_mod.progression.companion_party
	u.check(cp_base.companion_cap == 4 and cp_mod.companion_cap == 1,
		"player.companion_cap propagates into ProgressionWorld.companion_party (4 vs 1)",
		[cp_base.companion_cap, cp_mod.companion_cap])
	var cids := cp_mod.catalog.keys()
	cids.sort()
	var r1 := cp_mod.recruit_companion(0, String(cids[0]), 0)
	var r2 := cp_mod.recruit_companion(0, String(cids[1]), 0)
	u.check(bool(r1.get("ok", false)) and not bool(r2.get("ok", false)),
		"player.companion_cap=1 allows 1st recruit and blocks 2nd recruit",
		[r1.get("ok"), r2.get("ok"), r2.get("error", "")])

	var pd_base: PropertyDeeds = s_base.progression.property_deeds
	var pd_mod: PropertyDeeds = s_mod.progression.property_deeds
	u.check(is_equal_approx(pd_base.property_upkeep_mult, 1.0) and is_equal_approx(pd_mod.property_upkeep_mult, 2.5),
		"player.property_upkeep propagates into ProgressionWorld.property_deeds (1.0 vs 2.5)",
		[pd_base.property_upkeep_mult, pd_mod.property_upkeep_mult])

	# 4. Council / Notables knobs via ValleySession.ensure_hub_models().
	s_base.ensure_hub_models(0, "BaseVoter")
	s_mod.ensure_hub_models(0, "ModVoter")
	var nb_base: NotablesV2Sim = s_base.hub_notables
	var nb_mod: NotablesV2Sim = s_mod.hub_notables
	u.check(nb_base != null and nb_mod != null, "Council NotablesV2Sim initializes for both sessions")
	if nb_base != null and nb_mod != null:
		u.check(not is_equal_approx(nb_base.law_harshness, nb_mod.law_harshness) and is_equal_approx(nb_mod.law_harshness, 1.8),
			"politics.law_harshness reaches hub_notables (1.0 vs 1.8)", [nb_base.law_harshness, nb_mod.law_harshness])
		u.check(not is_equal_approx(nb_base.election_volatility, nb_mod.election_volatility) and is_equal_approx(nb_mod.election_volatility, 1.9),
			"politics.election_volatility reaches hub_notables (1.0 vs 1.9)", [nb_base.election_volatility, nb_mod.election_volatility])
		u.check(not is_equal_approx(nb_base.plot_rate_scale, nb_mod.plot_rate_scale) and is_equal_approx(nb_mod.plot_rate_scale, 0.0),
			"politics.plot_rate enum ('none' -> 0.0) reaches hub_notables", [nb_base.plot_rate_scale, nb_mod.plot_rate_scale])
		u.check(not is_equal_approx(nb_base.succession_crisis_rate, nb_mod.succession_crisis_rate) and is_equal_approx(nb_mod.succession_crisis_rate, 2.4),
			"politics.succession_crisis_rate reaches hub_notables (1.0 vs 2.4)", [nb_base.succession_crisis_rate, nb_mod.succession_crisis_rate])
		u.check(nb_base.systems_plots == true and nb_mod.systems_plots == false,
			"systems.plots toggles hub_notables.systems_plots (true vs false)", [nb_base.systems_plots, nb_mod.systems_plots])
		u.check(nb_base.systems_succession_crises == true and nb_mod.systems_succession_crises == false,
			"systems.succession_crises toggles hub_notables.systems_succession_crises (true vs false)", [nb_base.systems_succession_crises, nb_mod.systems_succession_crises])

	# 5. M9 Magic Law, Morphology & Crafting Complexity knobs.
	var ml_base: M9CasterLawMorph = s_base.m9_world.caster_law_morph
	var ml_mod: M9CasterLawMorph = s_mod.m9_world.caster_law_morph
	var caster_spec := {"id": 9001, "traits": {"bold": 70, "pious": -20, "kind": -10, "caution": 10}, "licensed": true}
	var cast_base := ml_base.evaluate_cast(caster_spec, {"substance": "heat"}, {"magic_law": "free", "threat_level": "attacked", "witness_count": 0})
	var cast_mod := ml_mod.evaluate_cast(caster_spec, {"substance": "heat"}, {"magic_law": "free", "threat_level": "attacked", "witness_count": 0})
	u.check(bool(cast_base.get("allowed", false)) and not bool(cast_mod.get("allowed", true)),
		"magic.npc_casters='none' blocks NPC casting vs default 'personality'",
		[cast_base.get("allowed"), cast_mod.get("allowed"), ml_mod.npc_casters_knob])

	ml_base.record_deed(0, "fire_spells_cast", 10)
	ml_mod.record_deed(0, "fire_spells_cast", 10)
	var morph_base := ml_base.evaluate_morphology(0)
	var morph_mod := ml_mod.evaluate_morphology(0)
	u.check((morph_base.get("marker_ids", []) as Array).size() > 0 and (morph_mod.get("marker_ids", []) as Array).is_empty(),
		"player.morphology='off' suppresses deed markers vs default 'tint'",
		[morph_base.get("marker_ids"), morph_mod.get("marker_ids")])

	u.check(s_base.m9_world.alchemy_forge.complexity_mode != s_mod.m9_world.alchemy_forge.complexity_mode
		and s_mod.m9_world.alchemy_forge.complexity_mode == "deep",
		"crafting.complexity propagates into M9AlchemyForge ('standard' vs 'deep')",
		[s_base.m9_world.alchemy_forge.complexity_mode, s_mod.m9_world.alchemy_forge.complexity_mode])

	# 6. ValleySpellCaster machine budget knobs via bind_session().
	var mdata := MagicData.new().load_all()
	var mreg := MatterRegistry.new().load_all()
	var c_base := ValleySpellCaster.new().setup({data = mdata, registry = mreg})
	var c_mod := ValleySpellCaster.new().setup({data = mdata, registry = mreg})
	c_base.bind_session(s_base)
	c_mod.bind_session(s_mod)
	for k: String in CASTER_BUDGET_CASES:
		u.check(str(c_base.knobs[k]) != str(c_mod.knobs[k]) and str(c_mod.knobs[k]) == str(CASTER_BUDGET_CASES[k]),
			"%s reaches ValleySpellCaster.knobs (%s vs %s)" % [k, str(c_base.knobs[k]), str(c_mod.knobs[k])])
	c_base.free()
	c_mod.free()

	# 7. Opening dark_places & Inn rest_compression via PersonStore + OpeningDirector.
	var st_base := People.build(42, 0, {})
	var st_mod := People.build(42, 0, {"content.dark_places": 0.0, "time.rest_compression": 30.0})
	var od_base := OpeningDirectorT.new(st_base, 42)
	var od_mod := OpeningDirectorT.new(st_mod, 42)
	var op_base := od_base.register_player(0, 1000, {})
	var op_mod := od_mod.register_player(0, 1000, {})
	u.check(bool(op_base.get("dark_places_enabled", false)) == true
		and bool(op_mod.get("dark_places_enabled", true)) == false,
		"content.dark_places toggles OpeningDirector dark_places_enabled (true vs false)")
	u.check(is_equal_approx(float(st_base.knob("time.rest_compression", 120.0)), 120.0)
		and is_equal_approx(float(st_mod.knob("time.rest_compression", 120.0)), 30.0),
		"time.rest_compression reaches PersonStore.knob (120.0 vs 30.0)")

	# 8. Cloud M RealmKnobs (17 live presentation tunables).
	for k: String in REALM_KNOB_CASES:
		var vb: Variant = RealmKnobs.value(s_base, k)
		var vm: Variant = RealmKnobs.value(s_mod, k)
		u.check(str(vb) != str(vm) and is_equal_approx(float(vm), float(REALM_KNOB_CASES[k])),
			"%s reaches RealmKnobs.value (%s vs %s)" % [k, str(vb), str(vm)])

	# 9. Cloud M ValleyRankVerbs & ValleyManor knobs (7 live progression tunables).
	for k: String in RANK_MANOR_CASES:
		var vb: Variant = RankPrivileges.knob(s_base, k, -1)
		var vm: Variant = RankPrivileges.knob(s_mod, k, -1)
		u.check(str(vb) != str(vm) and is_equal_approx(float(vm), float(RANK_MANOR_CASES[k])),
			"%s reaches RankPrivileges.knob (%s vs %s)" % [k, str(vb), str(vm)])

	# Verify player.war_band_scale measurably scales live war band size.
	var band_base := RankPrivileges.band_size_for_rank(3, float(RankPrivileges.knob(s_base, "player.war_band_scale", 1.0)))
	var band_mod := RankPrivileges.band_size_for_rank(3, float(RankPrivileges.knob(s_mod, "player.war_band_scale", 1.0)))
	u.check(band_mod > band_base, "player.war_band_scale=2.0 doubles Warden band size (%d -> %d)" % [band_base, band_mod])

	s_base.release()
	s_mod.release()
	quit(u.finish())
