extends SceneTree
## Cloud PR gate, rule by rule: what each preset sets is lived by in the walked valley (its companion
## test_preset_rules_reach.gd proves the hand-over, the player's own rows and the saves).
##   PRR08 rule by rule: each rule a preset sets is read off whatever lives by it (READERS) and differs from The Old
##         Empire's there; a rule with no reader in the walked valley must stand in NO_READER with its reason
##   PRR09 the same, rule by rule, after Continue in a fresh session
##   PRR10 planted fault: today's hand-over (only the player's rows) and every reader is The Old Empire's again
##
##   godot --headless --path game --script res://tests/config_live/test_preset_rules_by_rule.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const JK := preload("res://core/journey_knobs.gd")
const PRESETS: Array[String] = ["old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "daggerfall_classic", "dark_age"]

## Rules the history alone lives by: New Journey's Chronicle is grown from the preset itself (test_config_chronicle_reach).
const HISTORY: Array[String] = ["world.resource_richness", "economy.caravan_density", "economy.starting_wealth", "economy.volatility", "history.epoch_years",
	"politics.admin_capacity_mult", "politics.colony_founding", "politics.government_mix", "politics.max_realm_share",
	"politics.minor_realms", "politics.realm_count", "politics.war_curve", "politics.war_frequency", "settlement.density",
	"settlement.max_tier", "settlement.size_distribution", "sim.dynamism", "sim.town_fire_rate", "world.wilderness_share"]
## Rules nothing in the walked valley reads while the country round it is off (schema `reach`: pending).
const NO_READER: Array[String] = ["world.size", "world.dungeon_density", "biomes.weights", "biomes.overlay_rate", "content.age_bias"]


## Each rule's living reader: what it holds or answers in this session.
func _readers(vs: ValleySession) -> Dictionary:
	vs.ensure_hub_models(0)
	var ls := vs.ensure_lair_sim(0)
	var fl := vs.progression.faction_ledger
	var st: Object = vs.deeds.ensure()
	var den: Object = vs.quest_board.ensure_density()
	vs.ensure_site_dungeon_roster({}, true)
	var caster := ValleySpellCaster.new()
	caster.bind_session(vs)
	var fire := String(caster.knobs["sim.fire_response"])
	caster.free()
	var ways := 0.0
	var home := vs.active_settlement_id
	for s: Dictionary in vs.chronicle.call(&"get_settlements"):
		if int(s["id"]) != home:
			var plan := vs.plan_settlement_travel(0, int(s["id"]))
			ways = float(plan.get("encounter_rate", plan.get("encounter_chance", -1.0)))
			break
	return {
		"combat.arms_level": vs.m9_world.armour.knob_combat_arms_level,
		"content.dark_events": den.get("dark_events_knob"),
		"content.dark_places": st.knob("content.dark_places", 1.0),
		"content.ruin_frequency": SiteDungeonRoster.resolve_ruin_frequency(JK.overrides_of(vs)),
		"content.whimsy": st.knob("content.whimsy", 1.0),
		"dungeon.depth": DungeonRoster.resolve_knobs(JK.overrides_of(vs))["depth"],
		"dungeon.set_pieces": DungeonRoster.resolve_knobs(JK.overrides_of(vs))["set_pieces"],
		"factions.bandits": fl.knob_factions_bandits, "factions.cults": fl.knob_factions_cults,
		"factions.guilds": fl.knob_factions_guilds, "factions.orders": fl.knob_factions_orders,
		"magic.legality": vs.m9_spell_bridge.law_regime, "magic.prevalence": vs.m9_world.knob_prevalence_mult,
		"monsters.pressure": ls.knob_pressure, "monsters.undead": ls.knob_undead_mult,
		"politics.independents": vs.hub_notables.knob_independents.duplicate(), "politics.plot_rate": vs.hub_notables.plot_rate_scale,
		"quests.density": den.get("density_knob"), "quests.journal_hints": vs.quest_director.knob_journal_hints,
		"sim.fire_response": fire, "travel.encounter_rate": ways,
		"travel.fast_travel": String(JK.overrides_of(vs).get("travel.fast_travel", "roads")),
		"weather.severity": vs.weather_sim.knob_severity, "world.climate": vs.weather_sim.biome_id,
	}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _boot(preset: String, own := {}, untold := false) -> ValleySession:
	var vs := ValleySession.new()
	if untold:                                          # what the live readers were given before: the rows the player changed
		vs.boot({"preset": "old_empire", "seed": 11, "jump_in_year": 8, "config_overrides": own})
		vs.preset_name = preset
		return vs
	var r := vs.boot({"preset": preset, "seed": 11, "jump_in_year": 8, "config_overrides": own})
	if not bool(r.get("ok", false)):
		push_error("boot %s: %s" % [preset, str(r.get("error", ""))])
	return vs


func _go() -> void:
	await process_frame
	var u = U.new("preset_rules_by_rule")
	# Rule by rule.
	var plain := _readers(_boot("old_empire"))
	var bare := _boot("dark_age", {}, true)             # the old hand-over: a Dark Age whose rows were never told
	var rb := _readers(bare)
	var unread := []
	var same := []
	var lost := []
	var planted := []
	var tested := {}
	for p: String in PRESETS:
		var rules := JK.preset_rules(p)
		if rules.is_empty():
			continue
		var live := _boot(p)
		var r := _readers(live)
		var path_p := OS.get_user_data_dir().path_join("prr_%s.rlmsav" % p)
		live.save_valley(path_p)
		var cont := _boot("old_empire")
		var lp := cont.load_valley(path_p)
		var rc := _readers(cont) if bool(lp.get("ok", false)) else {}
		for k: String in rules:
			if k in HISTORY or k in NO_READER:
				continue
			if not r.has(k):
				unread.append("%s %s" % [p, k])
				continue
			tested[k] = true
			if str(r[k]) == str(plain[k]):
				same.append("%s %s=%s" % [p, k, str(r[k])])
			if str(rc.get(k)) != str(r[k]):
				lost.append("%s %s %s -> %s" % [p, k, str(r[k]), str(rc.get(k))])
			if str(rb[k]) != str(plain[k]):
				planted.append("%s %s" % [p, k])
	print("rules tested: %d %s" % [tested.size(), str(tested.keys())])
	u.check(unread.is_empty() and same.is_empty() and tested.size() >= 20, "PRR08 each preset rule is lived by in the valley", [unread, same])
	u.check(lost.is_empty(), "PRR09 and still after Continue", lost)
	u.check(planted.is_empty() and float(plain["politics.plot_rate"]) > float(_readers(_boot("dark_age"))["politics.plot_rate"]), "PRR10 planted fault: without the preset's rows every reader is The Old Empire's", planted)
	await process_frame
	quit(u.finish())
