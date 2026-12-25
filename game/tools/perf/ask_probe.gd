extends SceneTree
## What the main thread does in the moment a journey is asked for (LivingValley._travel_to_hamlet), part by part, in ms.
## A place that is told in one frame must cost little, or the game stands still before the travel card is even drawn.
##   REALM_REGION=1 godot --headless --path game --script res://tools/perf/ask_probe.gd -- dir=<empty folder> [wait=20]

var _dir := "user://ask_probe"


func _initialize() -> void:
	_run.call_deferred()


func _t(what: String, f: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	f.call()
	print("ASK   %-46s %8.1f ms" % [what, (Time.get_ticks_usec() - t0) / 1000.0])


## Whoever may have a thing to offer the interact key where he stands: what is asked -> how.
func _asks(sc: LivingValley) -> Dictionary:
	var vl := ValleyLife.of(sc)
	var at := sc.player_actor.global_position
	var fwd := sc.interact_forward()
	var asks := {"road travel": ValleyRoadTravel.of(sc).interact_candidates.bind(at), "lord's works": ValleyLordWorks.of(sc).interact_candidates.bind(at),
		"the land": ValleyLand.of(sc).interact_candidates.bind(at), "needs": ValleyNeeds.of(sc).interact_candidates.bind(at),
		"talk": ValleyTalk.of(sc).nearest.bind(at, fwd), "the town's talk": func() -> void: SettlementTalk.of(sc).nearest(at, fwd),
		"entrances": func() -> void: SettlementEntrances.nearest(SettlementEntrances.entrances_of(sc), at), "a poi's hook": func() -> void: PoiHooks.find(PoiHooks.design_of(sc), at),
		"services": func() -> void: SettlementServices.of(sc).point_near(at) if SettlementServices.design_of(sc) != null else null,
		"deeds' observers": func() -> void: sc._deeds_presenter().observers()}
	for n: String in vl._order:
		var pv: Object = vl._providers[n]
		if pv != null and pv.has_method(&"interact_candidates"):
			asks["life " + n] = pv.interact_candidates.bind(sc, at, fwd)
	return asks


func _ask_all(asks: Dictionary) -> void:
	for round_k in 2:
		for what: String in asks:
			var u0 := Time.get_ticks_usec()
			(asks[what] as Callable).call()
			var ms := (Time.get_ticks_usec() - u0) / 1000.0
			if ms > 0.7:
				print("ASK     %s %-40s %8.1f ms" % ["first" if round_k == 0 else "again", what, ms])


func _run() -> void:
	var wait := 20.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("dir="):
			_dir = a.substr(4)
		elif a.begins_with("wait="):
			wait = a.substr(5).to_float()
	# A new journey as the title page starts it: its Chronicle has the whole realm, and so do its quests.
	var launcher: Node = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(launcher)
	await create_timer(3.0).timeout
	var menu: Node = null
	for n: Node in root.find_children("*", "", true, false):
		if n.has_method("launch_new_world") and n.has_method("show_screen"):
			menu = n
			break
	menu.call("start_new_game_flow", 1)
	await create_timer(1.0).timeout
	menu.call("launch_new_world")
	var sc: LivingValley = null
	var until := Time.get_ticks_msec() + 240000
	while sc == null and Time.get_ticks_msec() < until:
		await create_timer(0.5).timeout
		sc = launcher.get("active_world") as LivingValley
	if sc == null:
		print("ASK no valley came")
		OS.kill(OS.get_process_id())
		return
	sc.autosave_behind_play = true          # as in a window: headless writes the save in the frame that asks
	await create_timer(wait).timeout
	var s := sc.session
	print("ASK places %d, settlements of the realm %d, region %s" % [s.valley_map.hamlets.size(), (s.chronicle.call(&"get_settlements") as Array).size(), sc.world.region != null])
	# An arrival on foot (ValleyEconomyBinding.follow_place), part by part, at two places and the first again, and the first two asks of
	# the interact key there: what is dear only the first time in a place could be asked on the way to it.
	var qd := s.quest_director
	var eco := ValleyEconomyBinding.of(sc)
	var bv: Node = null
	for n: Node in root.find_children("*", "", true, false):
		if n.has_method(&"tick_focus"):
			bv = n
	eco.set_process(false)                       # what they ask in the frame he comes is asked below, part by part
	if bv != null:
		bv.set_process(false)
	for k in [1, 3, 1]:
		if not sc.world.hamlet_in_country(k):
			continue
		var sid := int(s.valley_map.hamlets[k]["settlement_id"])
		sc.world.arrive(sc.player_actor, sc.world.hamlet_arrival(k))
		var till := Time.get_ticks_msec() + 120000
		while sc.world.is_held(sc.player_actor) and Time.get_ticks_msec() < till:
			await create_timer(0.25).timeout
		await create_timer(4.0).timeout
		s.active_settlement_id = sid
		print("ASK on foot to %s" % s.valley_map.hamlets[k]["name"])
		_t("  the map of all places", func() -> void: s.valley_map.sync_from_chronicle(s.chronicle, s.structure_states))
		var box := [{}, {}]
		_t("  the quests' view of the world", func() -> void: box[0] = qd.world_context(s.chronicle))
		var was := qd.skip_settled_closed
		qd.skip_settled_closed = true
		_t("  this place's quests", func() -> void: box[1] = qd.sync(s.chronicle, s.quest_log, sid, box[0]))
		qd.skip_settled_closed = was
		_t("  its prices", func() -> void: s._sync_market_prices_from_chronicle(sid))
		_t("    of it the Chronicle's board", func() -> void: s.chronicle.call(&"view").call(&"prices", sid))
		var lb := RealmLawBook.of(s)
		if lb != null:
			_t("    of it the laws", func() -> void: lb.apply_market(s.surfaces.market))
		_t("    of it a siege", func() -> void: ValleySiege.apply_market(s))
		_t("    of it the quarrels", func() -> void: TownMatters.apply_market(s))
		_t("    of it the stories", func() -> void: ValleyStories.apply_market(s))
		_t("    of it a dragon", func() -> void: DbBossRegion.apply_market(s, sid))
		if s.quest_board != null:
			_t("  the board", func() -> void: s.quest_board.on_sync(box[1]))
		_t("  the town's pressure", func() -> void: s.deeds.update_town_pressure())
		_t("  the deeds, brought up to now", func() -> void: s.deeds.sync())
		var vl := ValleyLife.of(sc)
		var asks := _asks(sc)
		var tl := vl.provider("townlife") as TownLife
		_t("  the region's towns, their records", func() -> void: tl.region_towns(sc))
		_t("    of it the Chronicle's rows", func() -> void: SettlementPlanner.facts_from(s.chronicle, SettlementServices.design_of(sc).plan))
		_t("  the towns, first", func() -> void: tl.towns(sc))
		var kept := tl.towns(sc).duplicate(true)
		_t("  the towns, planned from nothing", func() -> void: tl.replan(); tl.towns(sc))
		print("ASK     the towns kept are those planned from nothing: %s, %d of them" % [kept == tl.towns(sc), kept.size()])
		_ask_all(asks)
		_t("  the key, asked first", func() -> void: sc.key_use())
		_t("  the key, asked again", func() -> void: sc.key_use())
		_t("  the whole sync_place once more", func() -> void: s.sync_place())
		await create_timer(3.0).timeout
	# The first asks of a new day, and of a new hour, at the same spot.
	var ck := sc.living_clock as LivingClock
	var others: Array[Node] = [sc]                       # who would ask before the probe does
	for n: Node in root.find_children("*", "", true, false):
		if n.has_method(&"_sync_prompt"):
			others.append(n)
	for n: Node in others:
		n.set_process(false)
	for name: String in ["day", "hour", "day"]:
		var now := posmod(ck._tick(), 1440)
		ck.advance_minutes(1441 - now if name == "day" else 61 - now % 60)
		var till2 := Time.get_ticks_msec() + 40000
		while (not ck.pending_jobs().is_empty() or ck.passing()) and Time.get_ticks_msec() < till2:
			await process_frame
		print("ASK the first asks of a new %s" % name)
		if name == "day":
			var vp := ValleyLife.of(sc).provider("places") as ValleyPlaces
			_t("  the wild places' day", func() -> void: vp.ensure_plan(sc))
			print("ASK     of it %s" % vp.plan_us)
			_t("    the Chronicle's sites", func() -> void: s.chronicle.call(&"get_sites", ""))
			var kept2 := vp.layout(sc.world.landscape, s)
			var fresh := ValleyPlaces.new()
			_t("    the layout, from nothing", func() -> void: fresh.layout(sc.world.landscape, s))
			print("ASK     the layout kept is the one made from nothing: %s" % [kept2 == fresh.layout(sc.world.landscape, s)])
		_ask_all(_asks(sc))
	for n: Node in others:
		n.set_process(true)
	eco.set_process(true)
	if bv != null:
		bv.set_process(true)
	for round_n in 2:
		s.active_settlement_id = int(s.valley_map.hamlets[1 + round_n]["settlement_id"])
		print("ASK round %d, to %s" % [round_n, s.valley_map.hamlets[1 + round_n]["name"]])
		_t("close_screens", func() -> void: sc.hud_orchestrator.close_screens())
		_t("arrive_at_settlement", func() -> void: s.arrive_at_settlement(sc.local_slot, s.active_settlement_id))
		_t("sync_place", func() -> void: s.sync_place())
		_t("sync_all", func() -> void: s.sync_all())
		_t("  map", func() -> void: s.valley_map.sync_from_chronicle(s.chronicle, s.structure_states))
		_t("  quests of every place", func() -> void: s.quest_director.sync(s.chronicle, s.quest_log, 0))
		_t("  deeds", func() -> void: s.deeds.sync())
		_t("_refresh_orchestrator_context", func() -> void: sc._refresh_orchestrator_context())
		_t("autosave", func() -> void: print("ASK   save: ", str(sc.request_valley_autosave(AutosaveManager.TRIGGER_TRAVEL, "x", true, {"force": true})).left(200)))
		await create_timer(8.0).timeout
	var to := 1 if sc._hamlet_idx != 1 else 2
	_t("the whole ask (_travel_to_hamlet)", func() -> void: sc._travel_to_hamlet(to))
	var t0 := Time.get_ticks_usec()
	await process_frame
	await process_frame
	print("ASK   the two frames after it %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var worst := 0.0
	for i in 240:
		t0 = Time.get_ticks_usec()
		await process_frame
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		worst = maxf(worst, ms)
		if ms > 40.0:                    # who it was: the pager and its dearest step, scripts' _process and _physics_process whole
			var rg: RegionPager = sc.world.region
			print("ASK   frame %d: %.0f ms; pager %.0f ms, most of it %s; process %.0f ms, physics %.0f ms; clock jobs waiting %s" % [i, ms,
				(rg.frame_us if rg != null else 0) / 1000.0, str(rg.get("_frame_top")) if rg != null else "", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, str((sc.living_clock as LivingClock).pending_jobs())])
	print("ASK   the longest of the next 240 frames %.1f ms (the quests of the other places among them)" % worst)
	print("ASK done")
	OS.kill(OS.get_process_id())
