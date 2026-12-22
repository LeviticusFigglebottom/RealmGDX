extends SceneTree
## P1 perf: the parts of the first way into a dungeon (LivingValley.action_toggle_dungeon), each timed by itself, first call
## and second:   godot --headless --path game --script res://tools/perf/entry_probe.gd
func _initialize() -> void:
	_run.call_deferred()


func _t(what: String, f: Callable) -> void:
	for k in 2:
		var t0 := Time.get_ticks_usec()
		var r: Variant = f.call()
		print("ENTRY %-22s call %d: %8.1f ms  %s" % [what, k + 1, (Time.get_ticks_usec() - t0) / 1000.0, str(r).left(110) if r is Dictionary else ""])
		await process_frame


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var lv: LivingValley = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	lv.valley_seed = 1
	lv.autosave_root = "user://entry_probe/saves"
	lv.prefs_dir = "user://entry_probe/prefs"
	lv.quick_save_base = "user://entry_probe/quick/quick.rlmsav"
	lv.enable_autosave = true
	root.add_child(lv)
	for _i in 30:
		await process_frame
	await _t("ambience", func() -> Variant: return lv.audio_bridge.set_biome_ambience("dungeon", 1.0, SoundBank.DEFAULT_AMBIENCE_DB) if lv.audio_bridge != null else null)
	await _t("weather to scene", func() -> Variant: return lv.apply_live_weather_to_scene())
	await _t("orchestrator context", func() -> void: lv._refresh_orchestrator_context())
	var ho: Object = lv.hud_orchestrator
	var sid := lv.session.active_settlement_id
	var cult := lv.session.settlement_culture(sid)
	for dark: bool in [true, false]:
		await _t("  culture, dark %s" % dark, func() -> void: ho.set_culture_context(cult, cult, dark, false))
	await _t("  weather extra", func() -> Variant: return lv._current_calendar_weather_extra())
	await _t("  calendar", func() -> Variant: return ho.update_calendar_from_chronicle(lv.session.chronicle, "x", lv._current_calendar_weather_extra()))
	await _t("  calendar hud", func() -> Variant: return ho.calendar_hud.update_from_chronicle(lv.session.chronicle, "x", {}))
	await _t("  season calendar", func() -> void: ho.sync_season_calendar_hud(false, int(lv.session.chronicle.call(&"get_tick"))))
	await _t("  layout", func() -> void: ho._layout_hud())
	await _t("  the map's sites", func() -> Variant: return lv._build_orchestrator_sites())
	await _t("  the map's pins", func() -> Variant: return lv._map_world_pins())
	await _t("  market state", func() -> Variant: return ValleyEconomyBinding.of(lv).market_state())
	await _t("music context", func() -> Variant: return lv._build_valley_music_context())
	await _t("music mood", func() -> Variant: return lv.hud_orchestrator.set_music_mood(AdaptiveMusicDirector.STATE_DUNGEON_TENSION, 1.2, "probe", false))
	await _t("hud refresh", func() -> void: lv.hud.refresh(lv.session, lv.world, lv.current_camera_label(), false))
	await _t("autosave", func() -> Variant: return lv.request_valley_autosave(AutosaveManager.TRIGGER_DUNGEON_ENTRY, "probe", true, {"force": true}))
	lv.autosave_behind_play = true
	lv.autosave_manager.advance_clock(1000.0)
	LoadTrace.reset()
	var t0 := Time.get_ticks_usec()
	lv.action_toggle_dungeon()
	print("ENTRY the whole way in: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	print("ENTRY its parts %s" % str(LoadTrace.snapshot()))
	quit()
