extends SceneTree
## Step 5 Headless Backend E2E Proof: M8 Siege, Naval (MaritimeShippingSim + ShipyardArmadaSim),
## M11 Livelihoods (Farming, Fishing, Family/Business) & `player.needs = full` wired through
## `ValleySession.submit_sim_command(...)` (`CommandBus`) + Format-3 `RLMSAVE` persistence
## with strict 2-slot isolation, JourneyKnobs gating, and 0 orphan nodes.
##
## Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_m8_m11_world_depth_e2e.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print(("ok   " if cond else "FAIL ") + msg)


func _run() -> void:
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ------------------------------------------------------------------ 1. Boot with player.needs = full + 2 slots
	var vs := ValleySession.new()
	var bres := vs.boot({
		"seed": 19,
		"preset": "old_empire",
		"jump_in_year": 2,
		"player_slots": [0, 1],
		"starting_coin": 3000,
		"config_overrides": {"player.needs": "full", "politics.siege_rate": 1.0},
		"advance_join_day": false,
	})
	_ok(bool(bres.get("ok", false)) and String(bres.get("player_needs_mode", "")) == "full",
		"ValleySession booted with player.needs='full' across 2 slots")

	# ------------------------------------------------------------------ 2. M11 Full Needs (Hunger/Thirst/Fatigue/Disease) via CommandBus
	var nd: FullNeedsDiseaseSim = vs.livelihoods.needs_disease
	var pre_st0 := nd.state_of(0)
	nd.tick_hours(0, 14.0, {"temp_c": 4.0, "rain": 0.4, "exertion": 1.2})
	var after_tick0 := nd.state_of(0)
	var after_tick1 := nd.state_of(1)
	_ok(float(after_tick0["hunger"]) > float(pre_st0["hunger"]) and float(after_tick0["thirst"]) > float(pre_st0["thirst"]) and float(after_tick0["fatigue"]) > float(pre_st0["fatigue"]) and is_equal_approx(float(after_tick1["hunger"]), 0.0),
		"player.needs='full' drains hunger/thirst/fatigue strictly on slot 0 (h=%.1f t=%.1f f=%.1f; slot1=%.1f)" % [
			float(after_tick0["hunger"]), float(after_tick0["thirst"]), float(after_tick0["fatigue"]), float(after_tick1["hunger"])])

	var r_eat := vs.submit_sim_command(0, &"eat", {"item": "hearth_stew", "nutrition": 40.0})
	var r_drink := vs.submit_sim_command(0, &"needs_consume", {"kind": "water", "amount": 45.0})
	var r_rest := vs.submit_sim_command(0, &"needs_rest", {"hours": 6.0, "bed_quality": 1.0})
	var after_care0 := nd.state_of(0)
	_ok(bool(r_eat.get("ok", false)) and bool(r_drink.get("ok", false)) and bool(r_rest.get("ok", false)) and float(after_care0["hunger"]) < float(after_tick0["hunger"]) and float(after_care0["thirst"]) < float(after_tick0["thirst"]) and float(after_care0["fatigue"]) < float(after_tick0["fatigue"]),
		"CommandBus eat / needs_consume(water) / needs_rest restore hunger, thirst & fatigue cleanly")

	# Expose slot 0 to swamp_ague and cure via CommandBus `cure_disease`
	var exp_r := nd.expose_slot(0, "swamp_ague", 1.0, vs._current_chronicle_tick(), vs.active_settlement_id)
	var r_cure := vs.submit_sim_command(0, &"cure_disease", {"remedy_id": "willow_bark_tonic"})
	var after_cure0 := nd.state_of(0)
	_ok(bool(exp_r.get("ok", false)) and bool(r_cure.get("ok", false)) and (after_cure0.get("diseases", {}) as Dictionary).is_empty(),
		"disease contraction & CommandBus `cure_disease` (willow_bark_tonic) round-trip cleanly")

	# ------------------------------------------------------------------ 3. M11 Livelihoods (Farming & Fishing) via CommandBus
	var mk_plot := vs.livelihoods.farming_fishing.create_plot(0, "belorgard_plot_a", "temperate_meadow")
	var r_till := vs.submit_sim_command(0, &"farm_till", {"plot_id": "belorgard_plot_a"})
	var r_plant := vs.submit_sim_command(0, &"farm_plant", {"plot_id": "belorgard_plot_a", "crop_id": "wheat"})
	var r_water := vs.submit_sim_command(0, &"farm_water", {"plot_id": "belorgard_plot_a"})
	var r_fish := vs.submit_sim_command(1, &"fish_cast", {"biome_id": "temperate_meadow", "water_body": "river", "gear_id": "rod_worm"})
	_ok(bool(mk_plot.get("ok", false)) and bool(r_till.get("ok", false)) and bool(r_plant.get("ok", false)) and bool(r_water.get("ok", false)),
		"slot 0 tilled, planted wheat & watered farm plot strictly via CommandBus")
	_ok(bool(r_fish.get("ok", false)), "slot 1 cast fishing line via CommandBus (fish result ok=%s)" % str(r_fish.get("ok", false)))

	# ------------------------------------------------------------------ 4. M8 Siege Operations via CommandBus + systems.sieges gate
	vs.ensure_hub_models(0)
	vs.ensure_hub_models(1)
	var walled_sid := 0
	var fort_keys := vs.hub_m8.civic.fortifications.keys()
	fort_keys.sort()
	for fk in fort_keys:
		if bool((vs.hub_m8.civic.fortifications[int(fk)] as Dictionary).get("has_walls", false)):
			walled_sid = int(fk)
			break
	if walled_sid == 0 and not fort_keys.is_empty():
		walled_sid = int(fort_keys[0])
		# Fortify it so bombardment can damage real wall sections
		var f_row: Dictionary = vs.hub_m8.civic.fortifications[walled_sid]
		f_row["has_walls"] = true
		var secs := {}
		for sec_id: String in M8EconomySiege.WALL_SECTIONS:
			secs[sec_id] = {"id": sec_id, "kind": "gate" if sec_id == "gatehouse" else "curtain", "hp": 100.0, "max_hp": 100.0, "breached": false}
		f_row["sections"] = secs

	var r_siege := vs.submit_sim_command(0, &"siege_start", {"settlement_id": walled_sid, "engine": "trebuchet"})
	var r_bomb := vs.submit_sim_command(0, &"siege_bombard", {"settlement_id": walled_sid, "section_id": "north_wall", "engine": "trebuchet", "volleys": 2})
	var wall_hp_after := float((((vs.hub_m8.civic.fortifications[walled_sid] as Dictionary)["sections"] as Dictionary)["north_wall"] as Dictionary)["hp"])
	_ok(bool(r_siege.get("ok", false)) and bool(r_bomb.get("ok", false)) and wall_hp_after < 100.0,
		"M8 siege_start & siege_bombard via CommandBus damaged north_wall (100.0 -> %.1f hp)" % wall_hp_after)

	# Verify politics.siege_rate = 0.0 refuses new sieges!
	vs.game_session.config_overrides["politics.siege_rate"] = 0.0
	var r_siege_off := vs.submit_sim_command(1, &"siege_start", {"settlement_id": walled_sid, "engine": "battering_ram"})
	vs.game_session.config_overrides["politics.siege_rate"] = 1.0
	_ok(not bool(r_siege_off.get("ok", false)) and String(r_siege_off.get("error", "")).contains("disabled"),
		"politics.siege_rate=0.0 cleanly blocks siege_start ('%s')" % String(r_siege_off.get("error", "")))

	# ------------------------------------------------------------------ 5. Naval: MaritimeShippingSim + ShipyardArmadaSim via CommandBus
	var mar := vs.ensure_maritime_sim(0)
	var mar_ok := mar != null and not mar.ports.is_empty()
	var chartered_ok := false
	if mar_ok and mar.ports.size() >= 2:
		var pkeys := mar.ports.keys()
		pkeys.sort()
		var r_charter := vs.submit_sim_command(0, &"maritime_charter_cargo", {
			"origin_port_id": int(pkeys[0]),
			"dest_port_id": int(pkeys[1]),
			"good_id": "salt",
			"qty": 6,
		})
		chartered_ok = bool(r_charter.get("ok", false))
	_ok(mar_ok and chartered_ok, "MaritimeShippingSim synced from live Chronicle & chartered salt cargo voyage via CommandBus (ports=%d)" % (mar.ports.size() if mar != null else 0))

	var shp := vs.ensure_shipyard_sim(0)
	var shp_ok := shp != null and not shp.dockyards.is_empty()
	var keel_id := 0
	if shp_ok:
		var dkeys := shp.dockyards.keys()
		dkeys.sort()
		var r_keel := vs.submit_sim_command(0, &"shipyard_lay_keel", {
			"dockyard_id": int(dkeys[0]),
			"vessel_class": "knarr_longship",
			"timber_grade": "seasoned_oak",
		})
		keel_id = int((r_keel.get("result", {}) as Dictionary).get("vessel_id", 0))
	_ok(shp_ok and keel_id > 0, "ShipyardArmadaSim synced from live Chronicle & laid Seasoned Oak Knarr keel via CommandBus (vessel_id=%d)" % keel_id)

	# ------------------------------------------------------------------ 6. Format-3 RLMSAVE Round-Trip across ALL M8 + M11 + Naval
	var pre_liv_digest := vs.livelihoods.state_digest()
	var pre_mar_voyages := mar.voyages.size()
	var pre_shp_vessels := shp.vessels.size()
	var save_path := "user://test_valley_m8_m11_world_depth_e2e.rlmsav"
	var sv := vs.save_valley(save_path)
	_ok(bool(sv.get("ok", false)) and int(sv.get("format_version", 0)) == 3, "Format-3 save_valley wrote M8 + M11 + Maritime + Shipyard cleanly")

	var vs2 := ValleySession.new()
	var ld := vs2.load_valley(save_path)
	_ok(bool(ld.get("ok", false)) and String(vs2.player_needs_mode) == "full",
		"fresh ValleySession.load_valley restored Format-3 save with player.needs='full'")
	_ok(vs2.livelihoods.state_digest() == pre_liv_digest,
		"Format-3 reload restored M11 Livelihoods + FullNeedsDiseaseSim bit-identically (digest=%s)" % vs2.livelihoods.state_digest().substr(0, 12))

	vs2.ensure_hub_models(0)
	var wall_hp_reload := float((((vs2.hub_m8.civic.fortifications[walled_sid] as Dictionary)["sections"] as Dictionary)["north_wall"] as Dictionary)["hp"])
	_ok(is_equal_approx(wall_hp_reload, wall_hp_after) and bool((vs2.hub_m8.civic.fortifications[walled_sid] as Dictionary).get("under_siege", false)),
		"Format-3 reload restored M8 siege status & north_wall HP (%.1f == %.1f)" % [wall_hp_reload, wall_hp_after])

	var mar2 := vs2.ensure_maritime_sim(0)
	var shp2 := vs2.ensure_shipyard_sim(0)
	_ok(mar2 != null and mar2.voyages.size() == pre_mar_voyages and shp2 != null and shp2.vessels.size() == pre_shp_vessels and shp2.vessels.has(keel_id),
		"Format-3 reload restored active Maritime voyages (%d) & Shipyard keel (%d)" % [mar2.voyages.size(), shp2.vessels.size()])

	var abs_save := ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)
	if FileAccess.file_exists(abs_save + ".bak"):
		DirAccess.remove_absolute(abs_save + ".bak")

	vs.release()
	vs2.release()
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(final_orphans - baseline_orphans == 0, "zero orphan nodes leaked (delta=%d)" % (final_orphans - baseline_orphans))

	print("VALLEY M8/M11 WORLD DEPTH E2E: %d checks, %d failed" % [checks, fails])
	quit(fails)
