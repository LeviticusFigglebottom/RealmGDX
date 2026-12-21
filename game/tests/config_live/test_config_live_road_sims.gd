extends SceneTree
## Cloud T config gate: the valley road's own simulators take the journey's rules.
##
## ValleyRoadEncounters (the road encounters, the rumour board on the road, the hunt and the festival square the player
## walks into) builds its own RumourContractEngine, WildlifeEcologySim and FestivalTourneySim. Before, they ran on the
## schema defaults whatever New Journey said: the knobs' proofs only fed fresh simulators by hand. Now bind_context
## (what LivingValley calls with its ValleySession) hands them the journey's overrides (JourneyKnobs.overrides_of):
##   RS01  an untouched journey: the road's sims keep the shipped values (as a never-bound twin)
##   RS02  systems.rumor_delay false: a rumour 45 km off reaches the road the same day (0 days against 6)
##   RS03  culture.holiday_density 0 / 2: the festival year has 4 / 12 holidays (8 untouched)
##   RS04  culture.minor_observances 0: no local observances in spring (3 untouched)
##   RS05  monsters.migration_rate 2.5 and content.gore_decay_days 10 reach the road's wildlife
##   RS06  planted fault: the same rules under keys nothing reads change nothing (the checks above discriminate)
##   RS07  the HUD's notice-board rumour engine (WorldHudOrchestrator.ensure_rumour_engine) takes systems.rumor_delay
##
##   godot --headless --path game --script res://tests/config_live/test_config_live_road_sims.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


## The road's simulators after LivingValley binds a session whose journey has `ov`. `bind` false: never bound.
func _road(ov: Dictionary, bind := true) -> Dictionary:
	var vs := ValleySession.new()
	var gs := GameSession.new(77, "", false)
	gs.config_overrides = ov.duplicate(true)
	vs.game_session = gs
	var re := ValleyRoadEncounters.new(77)
	root.add_child(re)
	if bind:
		re.bind_context({"session": vs, "local_slot": 0})
	var out := {
		"rumour_days": re.rumour_sim.effective_rumour_travel_days(45.0, 3),
		"holidays": re.festival_sim.scheduled_holidays_for_year(3, 1001).size(),
		"observances": int(re.festival_sim.minor_observances_for_season(1001, "Spring", 120)["observance_count"]),
		"migration": re.wildlife_sim.knob_migration_rate,
		"gore_days": re.wildlife_sim.knob_gore_decay_days,
		"hashes": [re.rumour_sim.state_hash(), re.festival_sim.state_hash()],
	}
	root.remove_child(re)
	re.free()
	return out


func _go() -> void:
	await process_frame
	var u = U.new("config_live_road_sims")
	var never := _road({}, false)
	var base := _road({})
	print("untouched: ", base)
	u.check(base.rumour_days == never.rumour_days and base.holidays == never.holidays and base.observances == never.observances
		and base.rumour_days == 6 and base.holidays == 8 and base.observances == 3,
		"RS01 an untouched journey leaves the road's simulators at the shipped values", [base, never])
	var instant := _road({"systems.rumor_delay": false})
	u.check(int(instant.rumour_days) == 0, "RS02 systems.rumor_delay false: a far rumour reaches the road the same day", [base.rumour_days, instant.rumour_days])
	var h0 := _road({"culture.holiday_density": 0.0})
	var h2 := _road({"culture.holiday_density": 2.0})
	u.check(int(h0.holidays) == 4 and int(h2.holidays) == 12, "RS03 culture.holiday_density 0 / 2: 4 / 12 holidays in the festival year", [h0.holidays, base.holidays, h2.holidays])
	var m0 := _road({"culture.minor_observances": 0.0})
	u.check(int(m0.observances) == 0, "RS04 culture.minor_observances 0: no local observances", [base.observances, m0.observances])
	var wl := _road({"monsters.migration_rate": 2.5, "content.gore_decay_days": 10.0})
	u.check(is_equal_approx(float(wl.migration), 2.5) and is_equal_approx(float(wl.gore_days), 10.0)
		and not is_equal_approx(float(base.migration), 2.5),
		"RS05 monsters.migration_rate and content.gore_decay_days reach the road's wildlife", [base.migration, wl.migration, base.gore_days, wl.gore_days])
	var fault := _road({"systems.rumour_delay": false, "culture.holidays": 0.0})
	u.check(int(fault.rumour_days) == 6 and int(fault.holidays) == 8 and str(fault.hashes) == str(base.hashes),
		"RS06 planted fault: misspelt rules change nothing (same state hashes as untouched)", [fault.rumour_days, fault.holidays])
	var hud_def := _hud_rumour_days({})
	var hud_off := _hud_rumour_days({"systems.rumor_delay": false})
	u.check(hud_def == 6 and hud_off == 0, "RS07 the notice board's rumour engine takes systems.rumor_delay", [hud_def, hud_off])
	await process_frame
	quit(u.finish())


## Days a rumour 45 km off takes on the HUD notice board's engine, with the valley session's journey `ov`.
func _hud_rumour_days(ov: Dictionary) -> int:
	var vs := ValleySession.new()
	var gs := GameSession.new(77, "", false)
	gs.config_overrides = ov.duplicate(true)
	vs.game_session = gs
	var orch := WorldHudOrchestrator.new()
	root.add_child(orch)
	orch._valley_session_ref = vs
	var days := int(orch.ensure_rumour_engine().effective_rumour_travel_days(45.0, 3))
	root.remove_child(orch)
	orch.free()
	return days
