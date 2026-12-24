extends SceneTree
## Cloud PR gate: the world a player picks brings its own rules into the walked country, and a save keeps them.
##
## New Journey hands on only the rows the player changed, so the preset's own rows (Dark Age's monsters, magic, cults,
## roads, cold) reached the history but none of the live readers, and no rule at all came back by Continue.
##   PRR01 The Old Empire brings no rules of its own (its walked world is the schema's defaults)
##   PRR02 every row of every other preset is held by the booted session, typed by the schema
##   PRR03 the readers obey: lairs, factions, weather, the road's encounters, the notables' independents
##   PRR04 a row the player changed wins over the preset's, and only it is kept as his own
##   PRR05 saved and continued in a fresh session (another preset, as the title does): the same rules, the same readers
##   PRR06 loading an Old Empire over a Dark Age puts the readers back to the defaults
##   PRR07 a save from before the rules were kept plays on by the rules it had, and is not given the field when saved
##   (rule by rule: test_preset_rules_by_rule.gd)
##
##   godot --headless --path game --script res://tests/config_live/test_preset_rules_reach.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const JK := preload("res://core/journey_knobs.gd")
const PRESETS: Array[String] = ["old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "daggerfall_classic", "dark_age"]

func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _boot(preset: String, own := {}) -> ValleySession:
	var vs := ValleySession.new()
	var r := vs.boot({"preset": preset, "seed": 11, "jump_in_year": 8, "config_overrides": own})
	if not bool(r.get("ok", false)):
		push_error("boot %s: %s" % [preset, str(r.get("error", ""))])
	return vs


## What the walked country's readers hold.
func _read(vs: ValleySession) -> Dictionary:
	var ls := vs.ensure_lair_sim(0)
	var fl := vs.progression.faction_ledger
	return {"pressure": ls.knob_pressure, "undead": str(ls.get("knob_undead")), "guilds": fl.knob_factions_guilds, "cults": fl.knob_factions_cults,
		"bandits": fl.knob_factions_bandits, "biome": vs.active_hamlet_biome(),
		"roads": float(JK.overrides_of(vs).get("travel.encounter_rate", 1.0))}


func _go() -> void:
	await process_frame
	var u = U.new("preset_rules_reach")
	u.check(JK.preset_rules("old_empire").is_empty(), "PRR01 The Old Empire brings no rules of its own", JK.preset_rules("old_empire"))
	var read := {}
	var missing := []
	for p: String in PRESETS:
		var vs := _boot(p)
		var ov := JK.overrides_of(vs)
		for k: String in JK.preset_rules(p):
			if not ov.has(k) or str(ov[k]) != str(JK.preset_rules(p)[k]):
				missing.append("%s %s" % [p, k])
		read[p] = _read(vs)
		print("%s: %s" % [p, str(read[p])])
	u.check(missing.is_empty() and JK.preset_rules("dark_age").size() > 20 and JK.preset_rules("shattered_provinces")["politics.realm_count"] == [10, 14],
		"PRR02 every preset's rows are held by its session", missing)
	var oe: Dictionary = read["old_empire"]
	const HL := preload("res://world/region/home_land.gd")
	var cold_land := HL.for_climate("cold", 11)
	var da: Dictionary = read["dark_age"]
	u.check(float(da.pressure) > float(oe.pressure) and da.cults == "many" and da.biome == cold_land and oe.biome == "temperate_meadow"
		and read["shattered_provinces"].bandits == "many" and read["free_cities"].guilds == "many"
		and is_equal_approx(read["frontier_colonies"].roads, 1.3), "PRR03 the readers obey the preset", read)
	var mine := _boot("dark_age", {"factions.cults": "off", "player.gather_yield": 2.0, "world.climate": "cold"})
	var mr := _read(mine)
	u.check(mr.cults == "off" and mr.biome == cold_land and mine.own_rules.size() == 2, "PRR04 the player's row wins and is the one kept", [mr, mine.own_rules])
	var path := OS.get_user_data_dir().path_join("preset_rules_reach.rlmsav")
	var sv := mine.save_valley(path)
	var back := _boot("old_empire")
	var ld := back.load_valley(path)
	u.check(bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and str(_read(back)) == str(mr) and back.own_rules == mine.own_rules
		and str(JK.overrides_of(back)) == str(JK.overrides_of(mine)), "PRR05 Continue brings the rules back", [sv.get("error", ""), ld.get("error", ""), _read(back), mr])
	var p_oe := OS.get_user_data_dir().path_join("preset_rules_reach_oe.rlmsav")
	_boot("old_empire").save_valley(p_oe)
	var over := back.load_valley(p_oe)
	u.check(bool(over.get("ok", false)) and str(_read(back)) == str(oe), "PRR06 an Old Empire loaded over a Dark Age reads as itself", [_read(back), oe])
	# As a save written before the rules were kept: no own_rules row, the preset's name only.
	var ad: Object = back._valley_adapter
	var old_d: Dictionary = ad.save_shared_dict()
	old_d.erase("own_rules")
	old_d["preset_name"] = "dark_age"
	var lr: Dictionary = ad.load_shared_dict(old_d)
	var p_old := OS.get_user_data_dir().path_join("preset_rules_reach_old.rlmsav")
	var sv_old := back.save_valley(p_old)
	var old_s := _boot("dark_age")
	var ld_old := old_s.load_valley(p_old)
	u.check(bool(lr.get("ok", false)) and bool(sv_old.get("ok", false)) and bool(ld_old.get("ok", false)) and old_s.preset_name == "dark_age"
		and not old_s.rules_kept and str(_read(old_s)) == str(oe) and not (old_s._valley_adapter.save_shared_dict() as Dictionary).has("own_rules"),
		"PRR07 an older save plays on by the rules it had", [lr, sv_old.get("error", ""), ld_old.get("error", ""), old_s.preset_name, _read(old_s)])
	await process_frame
	quit(u.finish())
