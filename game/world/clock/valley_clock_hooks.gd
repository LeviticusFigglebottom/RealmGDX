extends RefCounted
## One-line hooks that put the WS4 living clock into the Living Valley (scenes/valley/living_valley.gd), so the
## shared scene only carries two calls in `_ready()` and the clock's wiring lives here.
##
##   living_clock = _ValleyClockHooks.mount(self)       # after session boot / load, BEFORE _mount_atmosphere_rig()
##   _ValleyClockHooks.bind_rig(self, living_clock)     # right AFTER _mount_atmosphere_rig()
##
## `mount` starts a NEW journey at its start hour (decision Q4): `session_config["start_hour"]` when the launcher
## or wizard gives one (WS1 hook: pass the OPENING start hour there), else 15:00. A journey loaded from a save keeps
## its saved minute. `bind_rig` applies `time.day_length_min` from the validated world overrides to the sky clock,
## couples the Chronicle to it and hands the clock the scene's weather/sky refresh, toast poll and acoustics director
## (for the off-thread weather soundscape prewarm).
## Lane M: `mount` also binds the session's RealmWatch to the clock and runs it once at journey start; `bind_rig`
## hands it the toast poll and the road encounters' mercenary board (for its daily refresh). Part 3: the same for
## RealmCollectors (collector, toll, refugees), and `bind_rig` mounts their bodies (RealmArrivalsView).

const _LivingClock = preload("res://world/clock/living_clock.gd")


static func mount(valley: Node) -> Node:
	var zzt := Time.get_ticks_usec()
	var sess: ValleySession = valley.get("session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd mount:22")
	if sess == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd mount:24")
	var clock: Node = _LivingClock.new(sess)
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd mount:25")
	valley.add_child(clock)
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd mount:26")
	var load_path := String(valley.get("_initial_load_path"))
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd mount:27")
	var loaded := load_path != "" and FileAccess.file_exists(load_path)
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd mount:28")
	if not loaded:
		var cfg: Variant = valley.get("session_config")
		var start_h := _LivingClock.DEFAULT_JOURNEY_START_HOUR
		if cfg is Dictionary and (cfg as Dictionary).has("start_hour"):
			start_h = clampf(float((cfg as Dictionary)["start_hour"]), 0.0, 23.99)
		clock.call(&"begin_journey", start_h)
	# Lane M: the realm watch follows the clock (two day jobs) and proclaims what is already going on now, so a war
	# or a host in the field is visible in the first session (GAME_PLAN 4.2).
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd mount:36")
	var rw: RealmWatch = sess.realm_watch
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd mount:37")
	if rw != null:
		rw.bind_clock(clock)
		rw.update(true)
	# Lane M part 3: the tax collector's visits, the bridge toll and the refugees in person (RealmCollectors).
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd mount:41")
	var rc := RealmCollectors.of(sess)
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd mount:42")
	if rc != null:
		rc.bind_clock(clock)
		if loaded:
			rc.resume()     # a load announces and settles nothing
		else:
			rc.update(true)
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd mount:48")
	return clock


static func bind_rig(valley: Node, clock: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if clock == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:54")
	var rig: AtmosphereRig = valley.get("atmosphere_rig") as AtmosphereRig
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:55")
	if rig == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:57")
	var val: Variant = valley.get("last_config_validation")
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:58")
	if val is Dictionary:
		var ov: Variant = (val as Dictionary).get("validated_world_overrides", {})
		if ov is Dictionary and (ov as Dictionary).has("time.day_length_min"):
			var dl: Variant = (ov as Dictionary)["time.day_length_min"]
			if (dl is float or dl is int) and float(dl) > 0.0:
				rig.set_day_length_min(float(dl))
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:64")
	clock.call(&"bind_rig", rig)
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:65")
	if valley.has_method(&"apply_live_weather_to_scene"):
		clock.set(&"scene_refresh", Callable(valley, &"apply_live_weather_to_scene"))
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:67")
	if valley.has_method(&"_poll_active_notice_bar"):
		clock.set(&"notice_poll", Callable(valley, &"_poll_active_notice_bar"))
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:69")
	var wv: WeakRef = weakref(valley)
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:70")
	var sess: ValleySession = valley.get("session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:71")
	if sess != null and sess.realm_watch != null:
		if valley.has_method(&"_poll_active_notice_bar"):
			sess.realm_watch.notice_poll = Callable(valley, &"_poll_active_notice_bar")
		sess.realm_watch.mercenary_getter = func() -> Object:
			var v2: Object = wv.get_ref()
			var re: Variant = v2.get("road_encounters") if v2 != null else null
			return re.get("mercenary_sim") if re is Object and is_instance_valid(re) else null
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:78")
	var rc := RealmCollectors.of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:79")
	if rc != null:
		if valley.has_method(&"_poll_active_notice_bar"):
			rc.notice_poll = Callable(valley, &"_poll_active_notice_bar")
		if ThemeTown.runs("arrivals"):      # B5: a theme's own town names the systems that run in it
			RealmArrivalsView.of(valley)   # their bodies on the road and the green; their cards
	zzt = LoadTrace.zz(zzt, "valley_clock_hooks.gd bind_rig:84")
	clock.set(&"soundscape_director_getter", func() -> Object:
		var v: Object = wv.get_ref()
		var orch: Variant = v.get("hud_orchestrator") if v != null else null
		return orch.get("acoustics_director") if orch is Object and is_instance_valid(orch) else null)
