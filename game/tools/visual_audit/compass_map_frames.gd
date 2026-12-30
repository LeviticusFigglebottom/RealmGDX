extends "res://tools/visual_audit/ui_review.gd"
## The compass and the map as a player meets them: a journey begun the guided way through the real launcher, then the
## HUD at a few places of the guided day and the map page, near and whole. Windowed on the GPU.
##   godot --path game --script res://tools/visual_audit/compass_map_frames.gd -- out=<dir> only=start begin=guided
##         [res=1920x1080,1280x720] [text=1.5] [shots=hud,steps,map,country,opening,plates,indoors,riddle]   (country, opening: with REALM_REGION=1)
## Everything else is ui_review.gd's.

const Book := preload("res://ui/map/place_book.gd")
const Goal := preload("res://quests/quest_goal.gd")
const RM := preload("res://ui/hud/riddle_memory.gd")
const STANDS := [["road", Vector2(0, 40), Vector2(0, -20)], ["square", Vector2(-4, -14), Vector2(-23, -24)], ["away", Vector2(-10, -8), Vector2(30, 60)]]

var _shots := PackedStringArray(["hud", "steps", "map"])


func _world() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			_shots = a.trim_prefix("shots=").split(",", false)
	var m := _launcher.menu_node
	m.select_experience("" if _begin == "none" else _begin)
	m.prepare_spawn_picker()
	var cfg := m.launch_new_world()
	_note("begin=%s launch ok=%s" % [_begin, str(cfg.get("ok", false))])
	while _launcher.active_world == null or _launcher.get(&"_veiled_busy"):
		await process_frame
	var v := _launcher.active_world as LivingValley
	await _seconds(9.0)
	if ValleyOrientation.is_asking(v):
		var rp := v.find_child("RoadChoicePanel", true, false) as RoadChoicePanel
		rp.chosen.emit("told" if rp.is_told() else "begin")
	await _seconds(2.0)
	_note("he stands at %s; step %s" % [str(v.player_actor.global_position), ValleyOrientation.of(v).current_step_id()])
	if "hud" in _shots:
		await _shoot("c0_first_minute", 4)
		for s: Array in STANDS:
			await _go(v, s[1], s[2])
			await _shoot("c1_%s" % s[0], 4)
	if "steps" in _shots:
		await _steps(v)
	elif "aldric" in _shots:
		await _aldric(v)
	if "morning" in _shots:
		await _morning(v)
	if "corners" in _shots:                       # the bars and the quick bar at rest: on grass, on timber, at night
		await _go(v, Vector2(30, 40), Vector2(60, 70), 5.0)
		await _shoot("h1_corners_grass", 4)
		await _go(v, Vector2(-20, -6), Vector2(-23, -20), 4.0)
		await _shoot("h2_corners_timber", 4)
		v.atmosphere_rig.set_hour(23.0, true)
		await _go(v, Vector2(30, 40), Vector2(60, 70), 5.0)
		await _shoot("h3_corners_night", 4)
	if "plates" in _shots:
		await _plates(v)
	if "map" in _shots:
		await _map(v)
	if "opening" in _shots:
		await _opening(v)
	if "country" in _shots:
		await _country(v)
	if "indoors" in _shots:
		await _indoors(v)
	if "riddle" in _shots:
		await _riddle(v)


## The HUD's plates with their words, over a crown of leaves and the sky: the place's name, the goal in two lines, the feedback
## in two, the prompt; then the target's bar in the name's place.
func _plates(v: LivingValley) -> void:
	await _go(v, Vector2(30, 40), Vector2(60, 70), 3.0)
	ValleyOrientation.of(v).choose("skip")        # with the guide gone the goal has its own line: two lines at home
	await _seconds(2.0)
	_note("goal line: %s, shown %s" % [v.hud.goal_text(), v.hud.is_goal_visible() if v.hud.has_method(&"is_goal_visible") else "?"])
	v.hud.set_process(false)                      # what stands on it now stays
	v.hud.show_prompt("[@interact] Talk to Marta")
	for s: Array in [["p1_name", "Northern Pine Uplands & Quarry"], ["p2_target", ""]]:
		v.hud.show_toast("The ground near Evebrook would not hold. You were set down on firm land, some 220 paces south of it.", 30.0)
		if String(s[1]) != "":
			v.hud.show_location_banner(s[1], "Golden Afternoon", 30.0)
		else:
			v.hud.set_lock_target(true, "Bandit Cleaver", 0.6, 0.8, "Outlaws of the Quarry")
		await _seconds(0.6)
		await _shoot(String(s[0]))
	v.hud.set_process(true)


## Each step of the guided day from one place on the square, facing its goal, then with it at the side and behind.
func _steps(v: LivingValley) -> void:
	var l := ValleyOrientation.of(v).line()
	for sid: String in OrientationLine.step_ids():
		l._slots[0]["step"] = OrientationLine.step_index(sid) - 1
		l._start_step(0, OrientationLine.step_index(sid))
		var p := l.place_pos(String(OrientationLine.step_def(sid).get("place", "")))
		await _go(v, Vector2(-4, -14), Vector2(p.x, p.z), 1.5)
		await _shoot("c2_%s" % sid, 4)
	l._slots[0]["step"] = 0                       # the sign over the inn's door, from the green
	l._start_step(0, 0)
	await _go(v, Vector2(-20, -6), Vector2(-23, -20), 1.5)
	await _shoot("c3_sign_at_the_door", 4)
	await _aldric(v)


## What the card and the mark say at three hours of the first day: no room before dusk, the market shut, the straw men.
func _morning(v: LivingValley) -> void:
	var l := ValleyOrientation.of(v).line()
	l._slots[0]["step"] = OrientationLine.step_index("rest")
	l._start_step(0, OrientationLine.step_index("rest"))
	await _go(v, Vector2(-14, -12), Vector2(-23, -23), 2.5)
	await _shoot("d1_rest_before_dusk", 4)
	ValleyOrientation.sleep_until_morning(v)
	await _seconds(3.0)
	l._slots[0]["step"] = OrientationLine.step_index("errand")
	l._start_step(0, OrientationLine.step_index("errand"))
	await _go(v, Vector2(-4, -8), Vector2(6.5, -22.5), 2.5)
	await _shoot("d2_market_shut", 4)
	l._slots[0]["step"] = OrientationLine.step_index("yard")
	l._start_step(0, OrientationLine.step_index("yard"))
	var fl := l.flavour(0)
	for k: String in ["guard", "parry", "light"]:
		l._slots[0]["progress"][k] = int(OrientationLine.requirements("yard", fl)[k])
	await _go(v, Vector2(38, 18), Vector2(34, 13.3), 2.5)
	await _shoot("d3_heavy_on_the_straw_man", 4)


## Ser Aldric in his yard with the banner over him, from two sides.
func _aldric(v: LivingValley) -> void:
	var l := ValleyOrientation.of(v).line()
	l._slots[0]["step"] = OrientationLine.step_index("yard")
	l._start_step(0, OrientationLine.step_index("yard"))
	v.atmosphere_rig.set_hour(9.5, true)          # he keeps his yard in the forenoon only
	await _seconds(3.0)
	var al: Vector3 = v.combat_encounters.get_target_status(ValleyOrientation.DUELIST_ID)["pos"]
	await _go(v, Vector2(al.x + 5.0, al.z - 5.0), Vector2(al.x + 1.6, al.z + 1.6), 2.5)      # from inside the yard, a little to his side
	await _shoot("c3_sign_over_aldric", 4)
	_where(v)
	await _go(v, Vector2(al.x + 3.4, al.z + 2.6), Vector2(al.x, al.z), 2.5)
	await _shoot("c4_sign_over_aldric_near", 4)
	_where(v)


func _where(v: LivingValley) -> void:
	var t: Dictionary = (v.combat_encounters.get(&"_targets_by_id") as Dictionary)[ValleyOrientation.DUELIST_ID]
	var cam := v.get_viewport().get_camera_3d()
	var a := t["actor"] as EncounterActor
	_note("goal %s" % v.hud.goal)
	_note("his place %s, body %s, seen %s, %.2f m; sign %s, drawn at %s; feet on the canvas %s, crown %s; canvas %s" % [t["pos"], a.global_position, a.is_visible_in_tree(), a.figure_height,
		v.hud.call(&"_sign_at"), (v.hud.get(&"_goal_sign") as Control).position, cam.unproject_position(a.global_position), cam.unproject_position(a.global_position + Vector3.UP * a.figure_height), v.get_viewport().get_visible_rect().size])


## The one map from the whole country down to the green, about home, a village far out and bare land.
func _country(v: LivingValley) -> void:
	var host: PlayerScreensHost = v.hud_orchestrator.screens_host
	var mk := MapKnowledge.of(v.session)
	var towns: Array = v.world.hamlet_places
	var far: Vector2 = towns[-1]["pos"] if not towns.is_empty() else Vector2(600, 600)
	for i in 14:                          # as if he had ridden there and seen the road's country
		var p := far * i / 13.0
		mk.reveal(0, Vector3(p.x, 0, p.y), 70.0)
	var heard := _knows(v, mk)
	host.open_screen(&"map")
	var c: Control = host.map_screen.get(&"_map_canvas")
	for s: Array in [["n0_opens", 0.0, Vector2.ZERO], ["n1_whole", -1.0, Vector2.ZERO], ["n2_home_wide", 1500.0, Vector2.ZERO], ["n3_home_700", 700.0, Vector2.ZERO],
			["n4_village_near", 260.0, far], ["n5_village_wide", 900.0, far]]:
		host.map_screen.set_zoom_mode(MapScreen.ZOOM_WORLD if float(s[1]) < 0.0 else MapScreen.ZOOM_LOCAL)
		if float(s[1]) > 0.0:
			c.set(&"_free_span", s[1])
			c.set(&"_free_at", s[2])
			c.call(&"redraw")
			c.call(&"ask_finer")
		await _seconds(0.5)
		var until := Time.get_ticks_msec() + 25000
		while Time.get_ticks_msec() < until and v.world.landscape.get_meta(&"chart_lands", []).any(func(g: RefCounted) -> bool: return not g.get(&"ready")):
			await process_frame
		await _seconds(1.5)
		await _shoot(String(s[0]))
		if float(s[1]) < 0.0:                   # the column put away
			host.map_screen.fold_column(true)
			await _seconds(1.0)
			await _shoot("n1_whole_folded")
			host.map_screen.fold_column(false)
	c.grab_focus()
	c.call(&"hold", true)
	await _seconds(0.5)
	await _shoot("n6_in_his_hand")
	c.call(&"hold", false)
	host.map_screen.select_site(heard)
	await _seconds(2.0)
	await _shoot("n7_a_rumour_chosen")
	host.close()
	var near := _flat(Book.provider(v).country_list[1]["pos"])
	await _go(v, near + Vector2(70, 40), near, 1.5)
	var firm := Time.get_ticks_msec() + 90000
	while bool(v.world.call(&"is_held", v.player_actor)) and Time.get_ticks_msec() < firm:      # the travel card is up until the ground is
		await process_frame
	await _seconds(4.0)
	await _shoot("n8_compass_out_there", 4)
	await _opening(v)
	host.open_screen(&"map")
	host.map_screen.set_zoom_mode(MapScreen.ZOOM_WORLD)
	await _seconds(1.0)
	await _shoot("n9_every_place_known")
	host.close()


## How long the page takes with every place known, five times (`shots=opening`: the first of them is the first of the journey).
func _opening(v: LivingValley) -> void:
	var host: PlayerScreensHost = v.hud_orchestrator.screens_host
	var pl := Book.provider(v)
	pl.ensure_plan(v)
	for r: Dictionary in pl.country_list:
		pl.discover(v, String(r["id"]), true)
	await _seconds(1.0)
	for i in 5:
		var t := Time.get_ticks_usec()
		host.open_screen(&"map")
		var made := Time.get_ticks_usec() - t
		await process_frame
		await process_frame
		_note("the map opens (%d) with %d places known: %.0f ms, %.0f ms to the second frame" % [i + 1, pl.country_list.size(), made / 1000.0, (Time.get_ticks_usec() - t) / 1000.0])
		await _seconds(0.5)
		if i == 0 or i == 4:                          # what an opening is made of, each part by itself
			var page := host.map_screen
			var parts := {}
			var sites: Array = page.get(&"_sites")
			for part: Array in [["chart read", (page.get(&"_chart_source") as Callable).bind(sites)], ["whole page written", Callable(page, &"_render_all")], ["column", Callable(page, &"_render_inspector")]]:
				t = Time.get_ticks_usec()
				(part[1] as Callable).call()
				parts[part[0]] = "%.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0)
			_note("its parts: %s" % parts)
		host.close()
		await _seconds(0.5)


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## Of the country's places a third seen, some of these stood at, a third heard of and the rest nothing to him; one heard of.
func _knows(v: LivingValley, mk: MapKnowledge) -> int:
	var pl := Book.provider(v)
	pl.ensure_plan(v)
	var ru := ValleyRumours._provider(v, "rumours") as ValleyRumours
	var out := 0
	for i in pl.country_list.size():
		var r: Dictionary = pl.country_list[i]
		var id := String(r["id"])
		var e: Dictionary = pl.wp.places.get(String(r["poi"]), {})
		if i % 3 == 1:
			pl.discover(v, id, true)
			mk.reveal(0, r["pos"], 60.0)
			if i % 2 == 1:
				mk.set_been(0, id, 1)
		elif i % 3 == 2 and not e.is_empty():
			var words := "they say %s lies out that way" % String(e["title"])
			var rid := ru.book(v).add(0, {"subject": "place:" + id, "topic": "wonder", "name": String(e["title"]), "pos": [roundi(r["pos"].x), roundi(r["pos"].z)], "road": "", "claim_topic": "wonder", "claim_level": 1,
				"intended": "true", "teller_kind": "innkeeper", "teller_id": "marta", "teller_name": "Marta", "day": 0, "tick": 5, "text": words, "way": "", "mark": words}, 0, 64)
			mk.mark(0, {"id": rid, "kind": "rumour", "pos": r["pos"], "words": words, "source": "Marta", "truth": "true", "state": "rumoured", "tick": 5})
			out = Book.id_of(id)
	return out


func _map(v: LivingValley) -> void:
	var host: PlayerScreensHost = v.hud_orchestrator.screens_host
	var t := Time.get_ticks_usec()
	host.open_screen(&"map")
	_note("open_screen took %.1f ms" % (float(Time.get_ticks_usec() - t) / 1000.0))
	await _seconds(1.5)
	await _shoot("m1_map_as_it_opens")
	host.map_screen.set_zoom_mode(MapScreen.ZOOM_WORLD)
	await _seconds(0.5)
	await _shoot("m2_map_whole_valley")
	for b: String in ["SurveyButton", "Mark_shelter"]:
		(host.map_screen.find_child(b, true, false) as Button).pressed.emit()
		await _seconds(0.3)
	host.map_screen.set_zoom_mode(MapScreen.ZOOM_LOCAL)
	await _seconds(0.5)
	await _shoot("m3_looked_about_and_marked")
	host.close()


## Somebody at home whom his errand asks for: the mark at their door and the goal line that says so.
func _indoors(v: LivingValley) -> void:
	ValleyOrientation.of(v).choose("skip")
	var log_ := v.session.quest_log
	v.session.quest_board.errand_book().take_asked(v.local_slot, "the_slate")
	log_.pin_quest(v.local_slot, ValleyErrands.quest_id_of("the_slate"))
	for a: ValleyResidents.Agent in (v.ai_director.residents as ValleyResidents).agents:
		a.phase = ValleyResidents.PH_INDOORS
	var g := Goal.goal(v, v.local_slot)
	_note("at home: %s | %s" % [g, Goal.sleeps(v, v.local_slot)])
	if g.is_empty():
		return
	var at := _flat(g["pos"])
	await _go(v, at + Vector2(9, 12), at, 1.5)
	await _shoot("i1_one_at_home", 4)


## Down in a place of the country, before a riddle whose answer is cut in other rooms: its sign read, the compass leads to the
## stone; the stones read, he comes back to it and is told.
func _riddle(v: LivingValley) -> void:
	const SLOT := 1
	v.world.ensure_dungeon(0)
	v.world.ensure_dungeon(SLOT, v.world.roster_spec(SLOT))
	for e: Dictionary in v.world.region.design.entrances:
		if int(e.slot) == SLOT:
			SettlementEntrances.of(v).enter(e)
	await _seconds(3.0)
	var sd := v.world.site_dungeons
	var by: Dictionary = v.session.site_dungeon_roster.plans_by_site_id
	var sid := String(sd.site_for_slot(SLOT).get("site_id", ""))
	var pz := {}
	for id: String in by:
		for p: Dictionary in (SiteLive.site(by[id]).puzzles as Dictionary).get("puzzles", []):
			var far := (p.clues as Array).filter(func(c: Dictionary) -> bool: return String(c.room) != String(p.room) and int(c.level) == int(p.level) and not String(c.key).ends_with(".key"))
			if pz.is_empty() and far.size() >= 2 and far.size() == (p.clues as Array).size():
				pz = p
				by[sid] = (by[id] as Dictionary).duplicate(true)
				by[sid]["site_id"] = sid
	if pz.is_empty():
		_note("riddle: no place of this journey has one told on its own floor")
		return
	sd.unmount(SLOT)
	sd.mount(SLOT, v.world.get(&"_dungeon_root"), ValleyWorld.dungeon_origin(SLOT) - ValleyWorld.dungeon_origin(0), int(pz.level))
	v.world.teleport_player(v.player_actor, sd.entry_world(SLOT))
	v.apply_site_mood()
	await _seconds(3.0)
	var st := sd.puzzle_stage(SLOT)
	var pid := String(pz.id)
	var sign_at := st.thing_at(pid, "sign")
	_note("riddle %s %s, sign %s, he %s" % [pid, pz.family, sign_at, v.player_actor.global_position])
	RM.looked(st, pid + "/sign", v.local_slot)
	await _seconds(1.0)
	var to := RM.mark(st, v.local_slot, v.player_actor.global_position)
	_note("the mark: %s" % to)
	v.player_ctrl.cam_yaw = atan2(-(to.x - v.player_actor.global_position.x), -(to.z - v.player_actor.global_position.z))
	await _seconds(1.0)
	await _shoot("i2_mark_to_the_stone", 4)
	_note("the pin: %s, drawn %s" % [v.hud.goal_pin, v.hud.get(&"_compass_ribbon").get(&"pin_ink")])
	for i in (pz.clues as Array).size():
		ValleySiteDungeons.save_of(v.session).read_clue(v.local_slot, sid, "%s/clue%d" % [pid, i])
	var by_it := sign_at
	for r: float in [1.0, 1.4, 1.8]:
		for q: int in 8:
			var c := sign_at + Vector3(cos(q * TAU / 8.0), 0.0, sin(q * TAU / 8.0)) * r
			var hit := v.player_actor.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 1.5, c + Vector3.DOWN * 2.0))
			if by_it == sign_at and not hit.is_empty() and (hit["position"] as Vector3).y < sign_at.y + 0.3:
				by_it = hit["position"]
	v.world.teleport_player(v.player_actor, by_it + Vector3.UP * 0.1)
	v.player_ctrl.cam_yaw = atan2(-(sign_at.x - by_it.x), -(sign_at.z - by_it.z))
	for i in 6:                                     # the line comes when he has come near, and goes again
		await _seconds(0.5)
		_note("after %.1f s, told of: %s" % [(i + 1) * 0.5, (st.get_meta(&"riddles_by", {}) as Dictionary).keys()])
		if i in [1, 4]:
			await _shoot("i3_told_what_he_read_%d" % i, 1)
	st.set_meta(&"riddles_by", {})
	_note("told: %s" % RM.line(st, v.local_slot, sign_at))
