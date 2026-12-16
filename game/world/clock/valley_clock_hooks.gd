extends RefCounted
## One-line hooks that put the WS4 living clock into the Living Valley (scenes/valley/living_valley.gd), so the
## shared scene only carries two calls in `_ready()` and the clock's wiring lives here.
##
##   living_clock = _ValleyClockHooks.mount(self)       # after session boot / load, BEFORE _mount_atmosphere_rig()
##   _ValleyClockHooks.bind_rig(self, living_clock)     # right AFTER _mount_atmosphere_rig()
##
## `mount` starts a NEW journey at its start hour (decision Q4): `session_config["start_hour"]` when the launcher
## or wizard gives one (WS1 hook: pass the OPENING start hour there), else 18:00. A journey loaded from a save keeps
## its saved minute. `bind_rig` applies `time.day_length_min` from the validated world overrides to the sky clock,
## couples the Chronicle to it and hands the clock the scene's weather/sky refresh, toast poll and acoustics director
## (for the off-thread weather soundscape prewarm).

const _LivingClock = preload("res://world/clock/living_clock.gd")


static func mount(valley: Node) -> Node:
	var sess: ValleySession = valley.get("session") as ValleySession
	if sess == null:
		return null
	var clock: Node = _LivingClock.new(sess)
	valley.add_child(clock)
	var load_path := String(valley.get("_initial_load_path"))
	var loaded := load_path != "" and FileAccess.file_exists(load_path)
	if not loaded:
		var cfg: Variant = valley.get("session_config")
		var start_h := _LivingClock.DEFAULT_JOURNEY_START_HOUR
		if cfg is Dictionary and (cfg as Dictionary).has("start_hour"):
			start_h = clampf(float((cfg as Dictionary)["start_hour"]), 0.0, 23.99)
		clock.call(&"begin_journey", start_h)
	return clock


static func bind_rig(valley: Node, clock: Node) -> void:
	if clock == null:
		return
	var rig: AtmosphereRig = valley.get("atmosphere_rig") as AtmosphereRig
	if rig == null:
		return
	var val: Variant = valley.get("last_config_validation")
	if val is Dictionary:
		var ov: Variant = (val as Dictionary).get("validated_world_overrides", {})
		if ov is Dictionary and (ov as Dictionary).has("time.day_length_min"):
			var dl: Variant = (ov as Dictionary)["time.day_length_min"]
			if (dl is float or dl is int) and float(dl) > 0.0:
				rig.set_day_length_min(float(dl))
	clock.call(&"bind_rig", rig)
	if valley.has_method(&"apply_live_weather_to_scene"):
		clock.set(&"scene_refresh", Callable(valley, &"apply_live_weather_to_scene"))
	if valley.has_method(&"_poll_active_notice_bar"):
		clock.set(&"notice_poll", Callable(valley, &"_poll_active_notice_bar"))
	var wv: WeakRef = weakref(valley)
	clock.set(&"soundscape_director_getter", func() -> Object:
		var v: Object = wv.get_ref()
		var orch: Variant = v.get("hud_orchestrator") if v != null else null
		return orch.get("acoustics_director") if orch is Object and is_instance_valid(orch) else null)
