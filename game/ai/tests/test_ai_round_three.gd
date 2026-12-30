extends SceneTree
## AI track round three gate, on the real LivingValley, headless:
##  * the AI director's tick cost by part (residents, traffic, wildlife, barks) at 60 Hz through a load and five
##    scenes of the day: crowd rigs are built at most one a frame, and the worst and spread of each part are printed
##    as one `AI_TICK_BENCH {json}` line (the windowed frame-spike gate itself is route_perf.gd's, on the PC);
##  * the ambient caption hour: the soundscape follows the sky clock, not the weather sim's frozen snapshot hour;
##  * wildlife reactions wired in the live valley: a player arrow landing near a herd, carts on the road;
##  * Q10 of the vertical-slice plan: valley bandits wear the outlaw kit, and every enemy blow on the hero lands
##    through his own RigActor.receive_hit (his block, parry window and dodge i-frames answer it).
##   Godot --headless --path game --script res://ai/tests/test_ai_round_three.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const DT := 1.0 / 60.0
## Headless budgets on a shared 4-core runner (the windowed budget is route_perf's 33 ms frame, SOAK-09).
const STEADY_P95_MS := 4.0
const STEADY_P99_MS := 8.0
const BUILD_P95_MS := 16.0
## The worst single tick is reported, not gated, headless: on a shared runner even the busy clock books stalls the
## kernel does not count as run-queue wait (cgroup throttling). SOAK-09 and route_perf gate it at 33 ms windowed.
## The sky's pace: one day in 30 real minutes, so 0.8 game minutes a real second.
const SKY_MIN_PER_S := 1440.0 / 1800.0

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(id: String, cond: bool, title: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s -- %s" % [id, title, detail])
	else:
		_failed += 1
		print("  [FAIL] [%s] %s -- %s" % [id, title, detail])


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


## {n, mean, p50, p95, p99, max} in ms of a list of usec samples.
static func _stats(us: Array) -> Dictionary:
	if us.is_empty():
		return {"n": 0}
	var s := us.duplicate()
	s.sort()
	var sum := 0.0
	for v: int in s:
		sum += float(v)
	var at := func(q: float) -> float: return snappedf(float(s[mini(s.size() - 1, int(floor(q * float(s.size()))))]) / 1000.0, 0.001)
	return {"n": s.size(), "mean": snappedf(sum / float(s.size()) / 1000.0, 0.001), "p50": at.call(0.5), "p95": at.call(0.95),
		"p99": at.call(0.99), "max": snappedf(float(s[s.size() - 1]) / 1000.0, 0.001)}


func _run() -> void:
	var log_sink: Logger = _Log.new()
	OS.add_logger(log_sink)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	_caption_unit()

	var tmp := OS.get_user_data_dir().path_join("ai_round_three_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(4)
	lv.set_process(false)          # the bench drives the AI itself, one 60 Hz tick at a time
	lv._mount_ai_stack(true)       # build the bodies too (headless boots without them)
	var d: AiDirector = lv.ai_director
	var hero: RigActor = lv.player_actor

	# ---- 1. tick cost by part ----
	var square := Vector3(0.0, lv.world.ground_y_at(0.0, 7.0) + 0.4, 7.0)
	var road_at := square
	var best_cart := INF
	for g: RoadTraffic.Group in d.traffic.groups:
		var dd := Vector2(g.pos.x, g.pos.z).length()
		if g.is_cart and dd > 60.0 and dd < best_cart:
			best_cart = dd
			road_at = Vector3(g.pos.x + 6.0, lv.world.ground_y_at(g.pos.x + 6.0, g.pos.z) + 0.4, g.pos.z)
	# [label, start hour, where, ticks]: the first is straight after load, while every rig is still being built. The
	# clock runs at the sky's pace (a 30-minute day), so schedule changes, re-plans and path queries happen as in
	# play; the dawn phase is the whole 05:30-09:00 walk to work (LIFE-04), the busiest stretch of the day.
	var phases := [
		["load_square_0700", 7.0, square, 900],
		["dawn_walk_0530_0900", 5.5, square, int(ceil(210.0 / SKY_MIN_PER_S / DT))],
		["market_noon_1200", 12.0, square, 1200],
		["highroad_1000", 10.0, road_at, 1200],
		["tavern_1900", 19.0, square, 1200],
		["midnight_0000", 0.0, square, 900],
	]
	var parts := ["residents", "traffic", "wildlife", "barks"]
	var all_steady: Array = []
	var all_build: Array = []
	var by_part: Dictionary = {}
	var max_builds := 0
	var build_ticks := 0
	var report := {"dt_ms": snappedf(DT * 1000.0, 0.01), "clock": "busy (wall minus run-queue wait)", "phases": {}}
	var all_wall: Array = []
	# Parts and totals on the director's busy clock: the runner is shared, so wall time also counts the moments
	# this thread waited for a core. Plain wall time is reported beside it.
	d.perf_cpu_clock = AiDirector.thread_busy_usec() >= 0
	if not d.perf_cpu_clock:
		report["clock"] = "wall"
	d.perf_reset()
	var first := true
	LoadTrace.spans.clear()
	for ph: Array in phases:
		lv.world.teleport_player(hero, ph[2] as Vector3)
		if not first:
			d.set_hour(float(ph[1]))
		else:
			d.clock.set_minute(float(ph[1]) * 60.0)
		first = false
		d.clock.time_scale = SKY_MIN_PER_S * 60.0
		d.clock.set_free_running()
		var tot: Array = []
		var steady: Array = []
		var ph_parts: Dictionary = {}
		var ph_builds := 0
		for _i in int(ph[3]):
			var w0 := Time.get_ticks_usec()
			var t0 := d._now_us()
			d.tick(DT)
			var us := d._now_us() - t0
			all_wall.append(Time.get_ticks_usec() - w0)
			var b := int(d.residents._fs.get("build", 0)) + int(d.traffic._fs.get("build", 0))
			max_builds = maxi(max_builds, b)
			tot.append(us)
			if b > 0:
				ph_builds += b
				build_ticks += 1
				all_build.append(us)
			else:
				steady.append(us)
				all_steady.append(us)
			for k: String in parts:
				var pu := int(d.last_parts.get(k, 0))
				(ph_parts.get_or_add(k, []) as Array).append(pu)
				(by_part.get_or_add(k, []) as Array).append(pu)
		var pr := {"total": _stats(tot), "steady": _stats(steady), "rig_builds": ph_builds, "ends": d.clock.hhmm()}
		for k: String in parts:
			pr[k] = _stats(ph_parts[k] as Array)
		(report["phases"] as Dictionary)[String(ph[0])] = pr
	var steady_s := _stats(all_steady)
	var build_s := _stats(all_build)
	report["steady"] = steady_s
	report["wall_all"] = _stats(all_wall)
	report["with_rig_build"] = build_s
	report["parts"] = {}
	for k: String in parts:
		(report["parts"] as Dictionary)[k] = _stats(by_part[k] as Array)
	report["director"] = d.perf_summary()
	report["rigs_built"] = d.rigs.built
	report["worker_ms_wall"] = snappedf(float(d.rigs.worker_us) / 1000.0, 0.1)
	d.perf_cpu_clock = false
	print("AI_TICK_BENCH ", JSON.stringify(report))
	var ks := LoadTrace.spans.keys()
	ks.sort_custom(func(x: String, y: String) -> bool: return float(LoadTrace.spans[x]) > float(LoadTrace.spans[y]))
	print("TICKPART ticks ", all_wall.size())
	for k: String in ks.slice(0, 90):
		print("TICKPART %s %.0f us a tick" % [k, float(LoadTrace.spans[k]) * 1000.0 / all_wall.size()])
	_gate("R3-PERF-01", max_builds <= CrowdRigFactory.BUILDS_PER_FRAME and d.rigs.built >= d.residents.agents.size(),
		"Crowd rigs are spread across frames: never more than one built in a tick, and every resident got one",
		"max_builds_per_tick=%d ticks_with_a_build=%d rigs_built=%d residents=%d worker=%.0f ms" % [max_builds, build_ticks, d.rigs.built,
			d.residents.agents.size(), float(d.rigs.worker_us) / 1000.0])
	_gate("R3-PERF-02", float(steady_s.get("p95", 99.0)) <= STEADY_P95_MS and float(steady_s.get("p99", 99.0)) <= STEADY_P99_MS
		and float(build_s.get("p95", 99.0)) <= BUILD_P95_MS,
		"The AI director's tick holds its headless budget: p95 <= %.0f ms and p99 <= %.0f ms without a rig build, p95 <= %.0f ms with one" % [
			STEADY_P95_MS, STEADY_P99_MS, BUILD_P95_MS],
		"steady=%s with_build=%s residents=%s traffic=%s wildlife=%s" % [str(steady_s), str(build_s), str(_stats(by_part["residents"] as Array)),
			str(_stats(by_part["traffic"] as Array)), str(_stats(by_part["wildlife"] as Array))])

	# The town's routes: the corner-pair cache gives the same path as a cold search, for a fraction of the cost.
	var nav := d.nav
	var spots: Array[Vector2] = []
	for zk: String in d.places.zones.keys():
		spots.append(d.places.zone_origin(zk))
	var same := 0
	var asked := 0
	var cold_us: Array = []
	var warm_us: Array = []
	for i in spots.size():
		for j in spots.size():
			if i == j:
				continue
			var a2 := spots[i] + Vector2(0.7, -0.4)
			var b2 := spots[j] + Vector2(-0.3, 0.6)
			var warm0 := AiDirector.thread_busy_usec()
			var warm := nav.find_path(a2, b2)
			warm_us.append(AiDirector.thread_busy_usec() - warm0)
			nav._open_ok = false             # forget every corner pair: a cold search, as the first route of a run
			var cold0 := AiDirector.thread_busy_usec()
			var cold := nav.find_path(a2, b2)
			cold_us.append(AiDirector.thread_busy_usec() - cold0)
			asked += 1
			if cold == warm:
				same += 1
	nav.find_path(spots[0], spots[spots.size() - 1])
	report["nav"] = {"boxes": nav.boxes.size(), "open_corners": nav._open.size(), "routes": asked, "cold": _stats(cold_us), "warm": _stats(warm_us)}
	print("AI_NAV_BENCH ", JSON.stringify(report["nav"]))
	_gate("R3-PERF-03", asked >= 20 and same == asked,
		"Town routes from the cached corner-pair visibility are the same as a cold search, waypoint for waypoint",
		"routes=%d identical=%d boxes=%d corners=%d cold=%s warm=%s" % [asked, same, nav.boxes.size(), nav._open.size(), str(_stats(cold_us)), str(_stats(warm_us))])

	# ---- 2. the soundscape follows the valley's clock ----
	var ac: Object = d.call(&"_acoustics")
	var hs: Callable = ac.get(&"hour_source") if ac != null else Callable()
	d.set_hour(12.5)
	var h_noon: float = float(hs.call()) if hs.is_valid() else -1.0
	d.set_hour(0.5)
	var h_night: float = float(hs.call()) if hs.is_valid() else -1.0
	var tracks := false
	if ac != null and hs.is_valid():
		ac.call(&"tick", 1.1)
		tracks = int((ac.call(&"export_state_dict") as Dictionary).get("hour", -1)) == 0
	_gate("R3-CAPTION-02", ac != null and hs.is_valid() and absf(h_noon - 12.5) < 0.05 and absf(h_night - 0.5) < 0.05 and tracks,
		"In the valley the soundscape's hour is the AI clock's (which follows the sky), and it re-evaluates when the hour turns",
		"acoustics=%s bound=%s noon=%.2f night=%.2f scene_hour_follows=%s" % [str(ac != null), str(hs.is_valid()), h_noon, h_night, str(tracks)])

	# ---- 3. wildlife reactions, wired through the live valley ----
	var w := d.wildlife
	var deer: WildlifeHerds.Animal = null
	for a: WildlifeHerds.Animal in w.animals:
		if a.species == "deer" and a.state == WildlifeHerds.GRAZE:
			deer = a
			break
	var scared := false
	if deer != null:
		var scares := w.arrow_scares
		lv.combat_encounters.register_projectile_hit({"position": Vector3(deer.pos.x + 2.5, 0.0, deer.pos.y), "collider": null})
		d.tick(DT)
		scared = w.arrow_scares > scares and deer.state == WildlifeHerds.FLEE
	var moving_carts := d.traffic.vehicle_points().size()
	_gate("R3-WILD-01", scared and moving_carts > 0 and (w.get(&"_carts") as Array).size() == moving_carts,
		"A player arrow landing 2.5 m from a grazing deer (the valley's projectile path) sends it running; the herds see every moving cart",
		"deer=%s bolted=%s carts_moving=%d carts_seen_by_wildlife=%d" % [str(deer != null), str(scared), moving_carts, (w.get(&"_carts") as Array).size()])

	# ---- 4. Q10: bandits in the outlaw kit; enemy blows land through the hero's receive_hit ----
	var ce: Node = lv.combat_encounters
	var kits: PackedStringArray = []
	var outlaw_ok := 0
	var bandits := 0
	for f: Dictionary in (ce.get(&"_fighters") as Array):
		if String(f["kind"]) != "bandit":
			continue
		bandits += 1
		var act := f.get("actor", null) as EncounterActor
		var desc: Dictionary = act.rig.desc if act != null and act.rig != null else {}
		var kit := StringName(desc.get("gear_kit", &""))
		var look := desc.get("look", null) as NpcLook
		var role: StringName = look.recipe.get(&"role", &"") if look != null else &""
		kits.append("%s=%s/%s" % [String(f["id"]), String(role), String(kit)])
		# The kit the rig was dressed in, and the one GearLayers gives that look (not the watch kit of a guard).
		if kit == &"outlaw" and look != null and GearLayers.npc_kit_for(look) == &"outlaw" and role == &"bandit":
			outlaw_ok += 1
	_gate("R3-Q10-01", bandits >= 3 and outlaw_ok == bandits,
		"Every bandit at the watchtower camp is built in the outlaw kit (hide jack, rag sleeves, rusted spaulder)",
		"bandits=%d in_outlaw_kit=%d %s" % [bandits, outlaw_ok, ", ".join(kits)])

	var taken: Array = []
	var events: Array = []
	var on_taken := func(info: Dictionary) -> void: taken.append(info)
	var on_event := func(ev: Dictionary) -> void:
		if int(ev.get("target_slot", -2)) == hero.slot:
			events.append(ev)
	hero.hit_taken.connect(on_taken)
	ce.connect(&"enemy_attack_resolved", on_event)
	var swept0 := int(ce.get(&"swept_blows"))
	var camp: Vector3 = ce.get(&"_bandit_home")
	d.set_hour(15.0)
	lv.world.teleport_player(hero, camp + Vector3(3.0, 0.4, -4.0))
	lv.set_process(true)
	var t := 0.0
	var guard := false
	var from_enemies := true
	while t < 40.0:
		await process_frame
		t += minf(0.25, float(root.get_process_delta_time()))
		var want := fmod(t, 8.0) < 4.0 and not hero.is_down()
		if want != guard:
			guard = want
			hero._set_block(guard, &"")
		if hero.is_down() or hero.hp < hero.vitals.max_hp * 0.3:
			hero.vitals.hp = hero.vitals.max_hp
	lv.set_process(false)
	hero.hit_taken.disconnect(on_taken)
	ce.disconnect(&"enemy_attack_resolved", on_event)
	var landed := 0          # every result receive_hit announces with hit_taken (a dodge and a body already down do not)
	var kinds: Dictionary = {}
	for ev: Dictionary in events:
		var r := String(ev.get("result", ""))
		kinds[r] = int(kinds.get(r, 0)) + 1
		from_enemies = from_enemies and bool(ev.get("swept", false)) and String(ev.get("attacker_id", "")) != ""
		if r != "dodged":
			landed += 1
	var own_body := true
	for info: Dictionary in taken:
		own_body = own_body and info.get("target") == hero and info.get("attacker") is EncounterActor
	var src := FileAccess.get_file_as_string("res://scenes/valley/living_valley.gd")
	var no_rule_path := not src.contains("try_player_block_or_parry(")
	_gate("R3-Q10-02", events.size() >= 3 and landed == taken.size() and own_body and from_enemies and no_rule_path
		and int(ce.get(&"swept_blows")) - swept0 == events.size() and int(kinds.get("blocked", 0)) + int(kinds.get("guard_broken", 0)) + int(kinds.get("parry", 0)) >= 1,
		"Every enemy blow on the hero in the live valley is swept against his body and lands through his RigActor.receive_hit; his guard answers it",
		"blows=%d results=%s hit_taken=%d swept=%d own_body=%s rule_path_unused=%s" % [events.size(), str(kinds), taken.size(),
			int(ce.get(&"swept_blows")) - swept0, str(own_body), str(no_rule_path)])

	# ---- teardown ----
	var errs_run := log_sink.call(&"error_count") as int
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiProps.clear_cache()
	AiData.clear_cache()
	await _settle(3)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	var errs := log_sink.call(&"error_count") as int
	_gate("R3-99", errs == 0 and orphans <= 0, "Zero script errors and zero orphan nodes after teardown",
		"errors=%d (before teardown %d) orphans=%d %s" % [errs, errs_run, orphans, String(log_sink.call(&"first_errors", 3))])
	print("AI_ROUND_THREE_RESULT passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## The diurnal layers and their caption follow hour_source when it is bound, the passed hour when it is not.
func _caption_unit() -> void:
	var ac := SpatialAcousticsDirector.new()
	ac.auto_tick = false
	root.add_child(ac)
	var clock_h := [12.25]
	ac.hour_source = func() -> float: return float(clock_h[0])
	# The weather snapshot says midnight (its frozen start value); the real clock says noon.
	ac.set_environment("temperate_meadow", "clear", &"", 0)
	var noon_hour := int(ac.export_state_dict().get("hour", -1))
	var noon_crickets := ac.layer_target(&"diurnal_night_crickets")
	var noon_cap := _has_caption(ac, "Crickets")
	clock_h[0] = 23.5
	ac.tick(1.1)
	var night_hour := int(ac.export_state_dict().get("hour", -1))
	var night_crickets := ac.layer_target(&"diurnal_night_crickets")
	var night_cap := _has_caption(ac, "Crickets")
	ac.hour_source = Callable()
	ac.set_environment("temperate_meadow", "clear", &"", 13)
	var unbound_hour := int(ac.export_state_dict().get("hour", -1))
	ac.teardown(true)
	root.remove_child(ac)
	ac.free()
	_gate("R3-CAPTION-01", noon_hour == 12 and noon_crickets < 0.05 and not noon_cap and night_hour == 23 and night_crickets >= 0.15 and unbound_hour == 13,
		"No night crickets in the noon soundscape when the weather snapshot is stuck at 00:00; they come in when the real clock turns to night",
		"noon: hour=%d crickets=%.3f caption=%s; 23:30: hour=%d crickets=%.3f caption=%s; unbound hour=%d" % [noon_hour, noon_crickets, str(noon_cap),
			night_hour, night_crickets, str(night_cap), unbound_hour])


func _has_caption(ac: SpatialAcousticsDirector, word: String) -> bool:
	for c: Dictionary in ac.captions_for_slot(0):
		if String(c.get("text", "")).contains(word):
			return true
	return false
