extends SceneTree
## Lane c-config gate: the valley-wide journey knobs, each set alone against a journey without it, on a real
## ValleySession boot (the Living Valley's session) unless noted:
##   world.climate            the weather the valley lives under: ValleySession.boot now puts its WeatherClimateSim under
##                            the climate's biome (JourneyKnobs.apply_climate: frozen -> tundra ... hot -> jungle); the
##                            temperatures and weather of the first twenty days differ, and a temperate journey keeps
##                            the meadow's
##   player.needs             the needs the player must mind (ValleySession.player_needs_mode)
##   combat.permadeath        the save becomes ironman (no quicksave; AutosaveManager.is_ironman_session)
##   start.near_holiday_days  how many days before a holiday the journey opens (the OPENING start)
##   player.skill_rate        the weapon skill ten blows on a live foe earn (the call ValleyEconomyBinding.record_use
##                            makes on every hit the player lands)
##   player.perk_pace         the perks a blade-hand of skill 25 has earned (WeaponSkills milestones)
##   time.day_length_min      how long a day lasts under the valley's sky (ValleyClockHooks.bind_rig -> AtmosphereRig;
##                            a stand-in valley node carries the validation the Living Valley keeps)
##   godot --headless --path game --script res://tests/config_live/test_config_live_world.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const ClockHooks := preload("res://world/clock/valley_clock_hooks.gd")


func _initialize() -> void:
	var u = U.new("config_live_world")
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.schema_path()))
	var defs := {}
	for kd: Dictionary in schema.get("knobs", []):
		defs[String(kd["key"])] = kd
	for k: String in ["world.climate", "player.needs", "combat.permadeath", "start.near_holiday_days", "time.day_length_min",
			"player.skill_rate", "player.perk_pace"]:
		u.check(String((defs[k] as Dictionary).get("reach", "")) == "live", "%s is offered as live" % k)

	var base := _boot({})
	var cold := _boot({"world.climate": "frozen"})
	var hot := _boot({"world.climate": "hot"})
	var temperate := _boot({"world.climate": "temperate"})
	# Belorgard wears a land of the climate (HomeLand, drawn by the seed), and its weather is that land's.
	const HL := preload("res://world/region/home_land.gd")
	var c_land := HL.for_climate("frozen", 4)
	var h_land := HL.for_climate("hot", 4)
	u.check(c_land == "taiga" and h_land in ["savanna", "cactus_scrub"], "world.climate: a land for each", [c_land, h_land])
	print("weather: default %s | frozen %s | hot %s" % [base.biome, cold.biome, hot.biome])
	u.check(String(base.biome) == "temperate_meadow" and String(cold.biome) == c_land and String(hot.biome) == h_land,
		"world.climate: the valley's weather climate follows it", [base.biome, cold.biome, hot.biome])
	u.check(String(cold.weather) != String(base.weather) and String(hot.weather) != String(base.weather) and float(cold.mean_c) < float(base.mean_c) and float(hot.mean_c) > float(base.mean_c),
		"world.climate: twenty days of frozen weather are colder, and of hot weather warmer, than the meadow's",
		[snappedf(float(cold.mean_c), 0.1), snappedf(float(base.mean_c), 0.1), snappedf(float(hot.mean_c), 0.1)])
	u.check(String(temperate.weather) == String(base.weather), "world.climate: a temperate journey keeps the valley's own weather")
	# The climate is kept on the way to the hamlet: active_hamlet_biome() (starting kit, market, caravans, weather after a
	# load) and the Living Valley's weather sync, which hands in the valley world's own biome (the meadow), keep it;
	# underground keeps its own; a journey without the rule keeps the hamlet's.
	u.check(String(cold.hamlet) == c_land and String(hot.hamlet) == h_land and String(base.hamlet) == "temperate_meadow",
		"world.climate: the hamlet's biome follows it", [base.hamlet, cold.hamlet, hot.hamlet])
	u.check(String(cold.synced) == c_land and String(hot.synced) == h_land and String(base.synced) == "temperate_meadow",
		"world.climate: the valley's weather sync does not drop it", [base.synced, cold.synced, hot.synced])
	u.check(String(cold.auto) == c_land and String(base.auto) == "temperate_meadow",
		"world.climate: weather back on auto stays under it", [base.auto, cold.auto])
	u.check(String(cold.under) == "underdeep" and String(base.under) == "underdeep",
		"world.climate: underground keeps its own weather", [base.under, cold.under])
	# The HUD's bind context (LivingValley, "biome_id") names the climate's biome, as the weather it shows does.
	u.check(String(cold.surface) == c_land and String(hot.surface) == h_land and String(base.surface) == "temperate_meadow",
		"world.climate: the HUD's biome is the climate's", [base.surface, cold.surface, hot.surface])
	# Generated output: the climate moves weather only. The ground the valley world is grown under (ValleyMap's hamlet
	# biome: the voxel field's and shipped cache's identity, core/shipped_cache.gd) stays the meadow, so the default's
	# shipped field is the right one for any climate (no stale world, nothing to miss).
	u.check(String(cold.ground) == String(base.ground) and String(hot.ground) == String(base.ground) and String(base.ground) == "temperate_meadow",
		"world.climate: the valley's ground (the field's identity) is the same under every climate", [base.ground, cold.ground, hot.ground])

	var needs_off := _boot({"player.needs": "off"})
	u.check(String(needs_off.needs) != String(base.needs) and String(needs_off.needs) == "off",
		"player.needs: off against wet_cold changes what the player must mind", [base.needs, needs_off.needs])
	var iron := _boot({"combat.permadeath": true})
	u.check(bool(iron.ironman) and not bool(base.ironman), "combat.permadeath: the journey's saves become ironman (no quicksave)", [base.ironman, iron.ironman])

	var fast := _boot({"player.skill_rate": 3.0})
	u.check(int(fast.skill_xp) != int(base.skill_xp) and int(fast.skill_xp) > int(base.skill_xp),
		"player.skill_rate: 3.0 against 1.0 makes ten blows earn more weapon skill", [base.skill_xp, fast.skill_xp])
	var slow := _boot({"player.perk_pace": 2.0})
	u.check(str(slow.perks) != str(base.perks) and (slow.perks as Array).size() < (base.perks as Array).size(),
		"player.perk_pace: 2.0 against 1.0 leaves a skill-25 blade-hand fewer perks", [base.perks, slow.perks])

	var near0 := _boot({}, true)
	var near6 := _boot({"start.near_holiday_days": 6}, true)
	u.check(int(near0.days_before) != int(near6.days_before) and int(near6.days_before) == 6,
		"start.near_holiday_days: 6 against 2 opens the journey six days before the holiday", [near0.days_before, near6.days_before])

	var dl0 := _day_length({})
	var dl1 := _day_length({"time.day_length_min": 60.0})
	u.check(not is_equal_approx(dl0, dl1) and is_equal_approx(dl1, 60.0), "time.day_length_min: 60 against 30 makes the valley's days twice as long", [dl0, dl1])
	quit(u.finish())


func _boot(ov: Dictionary, opening := false) -> Dictionary:
	var s := ValleySession.new()
	var opts := {"seed": 4, "player_slots": [0], "jump_in_year": 1, "config_overrides": ov}
	if opening:
		opts["opening_start"] = true
	var r := s.boot(opts)
	if not bool(r.get("ok", false)):
		return {"biome": "boot failed: " + String(r.get("error", "")), "weather": "", "mean_c": 0.0, "needs": "", "ironman": false, "days_before": -1,
			"hamlet": "", "synced": "", "auto": "", "under": "", "surface": "", "ground": "", "skill_xp": -1, "perks": []}
	var ws: WeaponSkills = s.progression.weapon_skills
	for i in 10:
		ws.record_combat_use(0, "blade", "light_hit", {"target_kind": "live_foe"})
	var skill_xp := int(ws.get_skill(0, "blade").get("xp", -1))
	ws.seed_level(0, "blade", 25)
	var perks: Array = (ws.get_skill(0, "blade").get("unlocked_perks", []) as Array).duplicate()
	var w: WeatherClimateSim = s.weather_sim
	var hamlet := s.active_hamlet_biome()
	var surface := s.surface_biome("temperate_meadow")    # LivingValley hands in world.biome_id (the meadow)
	var ground := String(s.valley_map.hamlets[0].get("biome", "")) if s.valley_map != null and not s.valley_map.hamlets.is_empty() else "none"
	s.sync_weather_to_world("underdeep")
	var under := String(s.weather_sim.biome_id)
	s.sync_weather_to_world("temperate_meadow")    # as LivingValley.apply_live_weather_to_scene does (world.biome_id)
	var synced := String(s.weather_sim.biome_id)
	s.set_weather_mode("rain")
	s.set_weather_mode("auto")
	var auto := String(s.weather_sim.biome_id)
	w = s.weather_sim
	var temps := 0.0
	var states: Array = []
	for d in 20:
		w.step_hours(12)
		var snap: Dictionary = w.get_snapshot()
		states.append(String(snap.get("weather_state", "")))
		temps += float(snap.get("ambient_temp_dc", 0)) / 10.0
	var start: Dictionary = s.journey.get("start", {}) if s.journey.get("start") is Dictionary else {}
	return {
		"biome": w.biome_id, "weather": str(states), "mean_c": temps / 20.0,
		"needs": String(s.player_needs_mode), "ironman": AutosaveManager.is_ironman_session(s.game_session),
		"days_before": int(start.get("days_before", -1)),
		"hamlet": hamlet, "synced": synced, "auto": auto, "under": under, "surface": surface, "ground": ground, "skill_xp": skill_xp, "perks": perks,
	}


func _day_length(validated: Dictionary) -> float:
	var vs := GDScript.new()
	vs.source_code = "extends Node\nvar atmosphere_rig: Object = null\nvar last_config_validation: Dictionary = {}\n"
	vs.reload()
	var valley := Node.new()
	valley.set_script(vs)
	var rig := AtmosphereRig.new()
	valley.set(&"atmosphere_rig", rig)
	valley.set(&"last_config_validation", {"validated_world_overrides": validated})
	var cs := GDScript.new()
	cs.source_code = "extends Node\nvar rig: Object = null\nfunc bind_rig(r: Object) -> void:\n\trig = r\n"
	cs.reload()
	var clock := Node.new()
	clock.set_script(cs)
	ClockHooks.bind_rig(valley, clock)
	var out := float(rig.day_length_min)
	clock.free()
	valley.free()
	rig.free()
	return out
