extends SceneTree
## The compass always shows where the tracked quest leads (owner's playtest, 12-23: "I didn't see the quest objective on
## the compass HUD for the guided preset"). A guided journey begun through the real launcher; every check reads the
## ribbon the HUD draws, against the true place in the world.
##   CG1  every step of the guided day has a mark, its bearing within 2 degrees of the true place, on the ribbon where
##        that bearing belongs, from three places on foot
##   CG2  a goal that is a person goes with the person
##   CG3  a goal behind him stands at the ribbon's edge, on the shorter side, with its arrow
##   CG4  the same from the saddle's height and in both views (the bearing is the lens's, not the body's)
##   CG5  below, in the barrow, the mark is the way out; a goal well above or below has its level sign
##   CG6  another quest tracked in the journal: mark and goal line change at the next frame; the road's next step does
##        not take the tracking back; a quest with no place shows no mark
##   CG7  his own pin from the map
##   CG8  Quest Marks off: nothing drawn; on again: there
##   CG9  save and load: the same quest, the same mark
##   CG10 the second slot has its own quest and mark, and the first slot's does not move
##   CG11 the plain signs of places only once he has found them
##   CG12 the goal is told once: the goal line steps aside while the guided road's card is open
##   CG13 the window of the map, journal, inventory, market and crafting pages fits the screen at its first opening (a real window only)
##   CG15 the banner over the goal and the mark of a locked foe stand on their places, talk over a head and the prompt's side too, at four sizes (a real window only)
##   CG16 the banner hangs 30 to 40 cm over a head, small or tall; CG17 the key goes to the person the step asks for
##   CG20 one mark leads: before a riddle the paces stand under its stone, the way out is a small sign, named to him who looks
##        towards it; no letter of the sky stands under a mark; planted: a stone that does not lead
##   CG18 with no quest followed, the mark is the way to a story that asks for him (ValleyHUD.goal_point)
##   CG14 every side of the sky the guided day names is the true one
## The planted fault (`-- --planted`) turns the ribbon's north a few degrees: CG1 must fail;
## it also sends him up the north road again: CG14 must fail.
##   godot --headless --path game --script res://tests/ui/test_compass_goal.gd [-- --planted]   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Goal := preload("res://quests/quest_goal.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const BarkLabelScript := preload("res://dialogue/ui/bark_label.gd")
const PromptSide := preload("res://ui/kit/prompt_side.gd")
const STANDS := [Vector2(0, 30), Vector2(-4, -12), Vector2(26, 28)]
const NEAR_DEG := 2.0
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3440, 1440)]

var u: Object
var v: LivingValley
var planted := false


func _initialize() -> void:
	planted = OS.get_cmdline_user_args().has("--planted")
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Longer than the goal line's look at the world (GOAL_EVERY_S), on a fast screen and on a slow machine.
func _a_while() -> void:
	var t0 := Time.get_ticks_msec()
	await _frames(60)
	while Time.get_ticks_msec() - t0 < 1500:
		await process_frame


func _put(at: Vector2) -> void:
	v.player_actor.global_position = Vector3(at.x, v.world.ground_y_at(at.x, at.y) + 0.05, at.y)
	v.player_actor.velocity = Vector3.ZERO


## The HUD's own next look at the world, now.
func _look() -> Dictionary:
	v.hud.set(&"_goal_next_ms", 0)
	v.hud.call(&"_sync_compass_and_prompt_from_parent")
	return (v.hud.get(&"_compass_ribbon") as Object).get(&"goal")


func _true_deg(p: Vector3) -> float:
	var d := p - v.player_actor.global_position
	return rad_to_deg(atan2(d.x, -d.z))


func _off_deg(mark: Dictionary, p: Vector3) -> float:
	if mark.is_empty():
		return INF
	return absf(wrapf(rad_to_deg(float(mark["bearing"])) + (5.0 if planted else 0.0) - _true_deg(p), -180.0, 180.0))


## The places by the things themselves, not by the resolver.
func _true_places(sid: String) -> Array:
	var d := FlagonDoor.of(v).entry()
	var out: Array = []
	match sid:
		"arrival", "welcome", "rest":
			out = [d["door"]]
		"errand":
			var pl: Object = (v.ai_director.residents as ValleyResidents).places
			for i in int(pl.call(&"anchor_count", "market", "stall_front")):
				var f: Vector2 = pl.call(&"anchor", "market", "stall_front", i)
				if int(v.deeds_presenter._stall_keeper_near(Vector3(f.x, 0, f.y))) != 0:
					out.append(Vector3(f.x, 0, f.y))
			if out.is_empty():                               # nobody behind a counter: the board
				out = [ValleyDeeds.NOTICE_BOARD_POS]
		"yard":
			out = [v.combat_encounters.get_target_status("duelist_ser_aldric")["pos"]]
		"road":
			for id: String in ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman"]:
				out.append(v.combat_encounters.get_target_status(id)["pos"])
		"stable":
			out = [ValleyMounts.of(v).stable_anchor()]
		"barrow":
			out = [v.world.barrow_pos]
	return out


func _to_step(sid: String) -> void:
	var l := OrientationLine.of(v.session)
	(l.get(&"_slots") as Dictionary)[0]["step"] = OrientationLine.step_index(sid)
	l.call(&"_start_step", 0, OrientationLine.step_index(sid))


## Where a world point stands on the canvas, reckoned from the lens itself.
func _through_the_lens(cam: Camera3D, at: Vector3) -> Vector2:
	var canvas := Metrics.canvas_size(root)
	var p := cam.global_transform.affine_inverse() * at
	var t := tan(deg_to_rad(cam.fov) * 0.5)
	return Vector2(canvas.x * 0.5 + p.x / -p.z / t * canvas.y * 0.5, canvas.y * 0.5 - p.y / -p.z / t * canvas.y * 0.5)


## "south road", "west of the green", "North of the crag": from the green, or from the place it says it by, to the
## step's own place, no more than 67 degrees off the side named. Words that name no way to the place are listed.
const NO_WAY := ["window that looks north", "south paddock"]


func _strings(x: Variant, out: PackedStringArray) -> void:
	if x is String:
		out.append(x)
	elif x is Array:
		for y: Variant in x:
			_strings(y, out)
	elif x is Dictionary:
		for y: Variant in (x as Dictionary).values():
			_strings(y, out)


func _sides_of_the_sky() -> void:
	var rx := RegEx.create_from_string("(?i)\\b(north|south|east|west)\\b( of the (green|crag))?")
	var side_deg := {"north": 0.0, "east": 90.0, "south": 180.0, "west": -90.0}
	var named := 0
	var wrong: Array = []
	for step: Dictionary in OrientationLine.data()["steps"]:
		var p := OrientationLine.of(v.session).place_pos(String(step["place"]))
		var said := PackedStringArray()
		_strings(step, said)
		for t: String in said:
			if planted:
				t = t.replace("south road", "north road")
			if NO_WAY.any(func(w: String) -> bool: return t.contains(w)):
				continue
			for m: RegExMatch in rx.search_all(t):
				named += 1
				var from := v.world.watchtower_pos if m.get_string(3).to_lower() == "crag" else Vector3.ZERO
				var true_deg := rad_to_deg(atan2(p.x - from.x, -(p.z - from.z)))
				if absf(wrapf(true_deg - float(side_deg[m.get_string(1).to_lower()]), -180.0, 180.0)) > 67.0:
					wrong.append("%s (%.0f degrees): %s" % [step["id"], true_deg, t.left(70)])
	u.check(named >= 15 and wrong.is_empty(), "CG14: %d words for a side of the sky, all true" % named, wrong)


func _one_mark_leads() -> void:
	var r := ((v.hud.get(&"_compass_ribbon") as Object).get_script() as GDScript).new() as Control
	root.add_child(r)
	var mark := func(deg: float, more: Dictionary) -> Dictionary: return {"bearing": deg_to_rad(deg), "dist_m": 40.0, "level": 0, "out": false, "leads": false}.merged(more, true)
	var shown := func(goal: Dictionary, pin: Dictionary, look_deg: float) -> Array:
		r.call(&"set_goals", goal, pin)
		r.call(&"set_heading", deg_to_rad(-look_deg), [])
		r.queue_redraw()
		await _frames(3)
		return [(r.get(&"said") as Array).duplicate(), (r.get(&"letters") as Dictionary).duplicate()]
	var out: Dictionary = mark.call(270.0, {"out": true, "dist_m": 12.0})
	var stone: Dictionary = mark.call(315.0, {"leads": true})
	var at_stone: Array = await shown.call(out, stone, 315.0)
	u.check(at_stone[0] == ["40 paces"] and not (at_stone[1] as Dictionary).has("NW") and (at_stone[1] as Dictionary).has("N"), "CG20: he looks at the stone: its paces alone, and no letter under it", at_stone)
	r.call(&"apply", 1.0, ValleyHUD.INK_DARK_PLACE, ValleyHUD.GILT_DARK_PLACE)      # as the HUD dresses it below ground
	await shown.call(out, stone, 315.0)
	u.check(r.get(&"pin_ink") == ValleyHUD.GILT, "CG20: below ground the stone is drawn in the task's gilt", r.get(&"pin_ink"))
	(r.get_script() as GDScript).set(&"planted_blue_task", true)
	await shown.call(out, stone, 315.0)
	u.check(r.get(&"pin_ink") == ValleyHUD.GILT_DARK_PLACE, "CG20 planted: in the dark place's steel, as before", r.get(&"pin_ink"))
	(r.get_script() as GDScript).set(&"planted_blue_task", false)
	var at_out: Array = await shown.call(out, stone, 270.0)
	u.check(at_out[0] == ["Way out, 12 paces"] and not (at_out[1] as Dictionary).has("W"), "CG20: he looks towards the way out: it is named", at_out)
	var between: Array = await shown.call(out, stone, 285.0)
	u.check(between[0] == ["40 paces"], "CG20: beside it, it is a small sign without a word", between)
	var quest: Dictionary = mark.call(300.0, {"dist_m": 70.0})
	var both: Array = await shown.call(quest, stone, 300.0)
	u.check(both[0] == ["40 paces"], "CG20: his quest is down here too: the stone before him leads", both)
	var not_leading: Array = await shown.call(quest, mark.call(315.0, {}), 300.0)
	u.check(not_leading[0] == ["70 paces"], "CG20 planted: a stone that does not lead gives the paces to the quest", not_leading)
	r.queue_free()


func _go() -> void:
	u = U.new("compass_goal")
	var tmp := OS.get_user_data_dir().path_join("compass_goal")
	for d: String in ["saves", "prefs"]:
		DirAccess.make_dir_recursive_absolute(tmp.path_join(d))
	var launcher := (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp.path_join("saves")
	launcher.prefs_dir = tmp.path_join("prefs")
	root.add_child(launcher)
	await _frames(3)
	var menu := launcher.menu_node
	menu.ensure_initialized()
	menu.set_world_seed(9)
	menu.select_experience("guided")
	menu.prepare_spawn_picker()
	menu.launch_new_world()
	await _frames(20)
	for _i in 30:
		await physics_frame
	v = launcher.active_world as LivingValley
	u.check(v != null and OrientationLine.of(v.session).is_active(0), "CG0: a guided journey stands in the valley")
	if v == null:
		quit(u.finish())
		return
	var ribbon: Control = v.hud.get(&"_compass_ribbon")
	var ql: PlayerQuestLog = v.session.quest_log
	ValleyOrientation.of(v).choose("begin")
	await _frames(3)
	var first := _look()
	u.check(not first.is_empty(), "CG1: the mark is there in the first minute, with nothing pressed", first)
	# In a window he sees the village first and is then asked how he will go: card and line wait for his answer
	var until := Time.get_ticks_msec() + 30000
	while ValleyArrival.is_arriving(v) and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(5)
	if ValleyOrientation.is_asking(v):
		(ValleyOrientation.of(v).get(&"_choice") as Object).emit_signal(&"chosen", "told")
	await _frames(10)
	u.check(not ValleyArrival.is_arriving(v) and not ValleyOrientation.is_asking(v), "CG0: he has arrived and has chosen his way")

	# CG1
	for sid: String in OrientationLine.step_ids():
		_to_step(sid)
		var worst := 0.0
		var missing := 0
		for at: Vector2 in STANDS:
			_put(at)
			var m := _look()
			var best := INF
			for p: Vector3 in _true_places(sid):
				best = minf(best, _off_deg(m, p))
			missing += int(m.is_empty())
			worst = maxf(worst, best)
		u.check(missing == 0 and worst <= NEAR_DEG, "CG1: step %s: mark within %.2f degrees of the true place, %d of 3 places without one" % [sid, worst, missing])
	_put(STANDS[0])
	_to_step("arrival")
	var door: Vector3 = FlagonDoor.of(v).entry()["door"]
	for off: float in [-60.0, 0.0, 45.0]:
		var cam := -deg_to_rad(_true_deg(door) - off)
		v.player_ctrl.cam_yaw = cam
		_look()
		ribbon.set_size(ribbon.custom_minimum_size)
		var sp: Dictionary = ribbon.call(&"_spot", float((ribbon.get(&"goal") as Dictionary)["bearing"]))
		u.check(absf(float(sp["off"]) - off) <= NEAR_DEG and int(sp["edge"]) == 0 and absf(float(sp["x"]) - ribbon.size.x * (0.5 + off / 170.0)) < 6.0,
			"CG1: %.0f degrees off the middle of the view it stands there on the ribbon" % off, sp)

	# CG2
	_to_step("yard")
	var foe: Dictionary = (v.combat_encounters.get(&"_targets_by_id") as Dictionary)["duelist_ser_aldric"]
	var was: Vector3 = foe["pos"]
	foe["present"] = true                 # the day begins in the evening: he has gone home
	var worst2 := 0.0
	var span := 0.0
	var b0 := float(_look()["bearing"])
	for i in 12:
		foe["pos"] = was + Vector3(-1.5 * i, 0, 1.0 * i)
		var m := _look()
		worst2 = maxf(worst2, _off_deg(m, foe["pos"]))
		span = maxf(span, absf(angle_difference(b0, float(m["bearing"]))))
	u.check(worst2 <= NEAR_DEG and rad_to_deg(span) > 8.0 and bool((v.hud.get(&"goal") as Dictionary)["person"]),
		"CG2: Ser Aldric walks and the mark goes with him (worst %.2f degrees, it moved %.0f)" % [worst2, rad_to_deg(span)])
	foe["pos"] = was

	# CG3
	_to_step("arrival")
	for turn: float in [170.0, -170.0, 110.0]:
		v.player_ctrl.cam_yaw = -deg_to_rad(_true_deg(door) - turn)
		var sp := ribbon.call(&"_spot", float(_look()["bearing"])) as Dictionary
		u.check(int(sp["edge"]) == int(signf(turn)) and float(sp["x"]) >= 0.0 and float(sp["x"]) <= ribbon.size.x,
			"CG3: %.0f degrees round it stands at the %s edge" % [turn, "right" if turn > 0 else "left"], sp)

	# CG4
	v.player_ctrl.cam_yaw = 0.7
	v.player_actor.rotation.y = 2.4
	var seen: Array = []
	for lift: float in [0.0, 1.1]:
		v.player_actor.global_position.y += lift
		for view: StringName in [&"fp", &"tp"]:
			v.player_ctrl.view = view
			seen.append(_off_deg(_look(), door))
	u.check(seen.max() <= NEAR_DEG and absf(float(ribbon.get(&"heading_rad")) - 0.7) < 0.01, "CG4: afoot and in the saddle, either view", seen)

	# CG5
	v.player_actor.global_position = v.world.dungeon_hero_world()
	var way := _look()
	var out := v.world.dungeon_entrance_world()
	u.check(_off_deg(way, out) <= NEAR_DEG and String((v.hud.get(&"goal") as Dictionary)["way"]) == "out", "CG5: in the barrow the mark is the way out", way)
	v.set(&"_in_dungeon", true)
	await _a_while()
	u.check(not v.hud.is_goal_visible(), "CG5: and the line of a goal above rests below ground", v.hud.goal_text())
	v.set(&"_in_dungeon", false)
	await _a_while()
	_put(Vector2(-20, -12))
	v.player_actor.global_position.y += 9.0
	var under := int(_look()["level"])
	v.player_actor.global_position.y -= 18.0
	var over := int(_look()["level"])
	_put(Vector2(-20, -12))
	u.check(under == -1 and over == 1 and int(_look()["level"]) == 0, "CG5: the level sign: below, above, none", [under, over])
	await _one_mark_leads()

	# CG6
	_put(STANDS[0])
	var quest := func(id: String, kind: String, giver: String) -> Dictionary:
		return {"quest_id": id, "state": "active", "state_token": "open", "quest_kind": "test", "situation_kind": kind, "giver_name": giver,
			"settlement_id": v.session.valley_map.hub_settlement_id(), "surfaces": {"title": id, "objective": "Words of " + id}, "clock": {"days_remaining": 5}}
	ql.accept_quest(0, quest.call("t_grain", "shortage", ""), 0)
	ql.accept_quest(0, quest.call("t_nowhere", "heresy", "Nobody Of Nowhere"), 0)
	ql.pin_quest(0, "t_grain")
	v.hud.call(&"_sync_compass_and_prompt_from_parent")                       # no waiting: the tracked quest changed
	var g: Dictionary = ribbon.get(&"goal")
	var hour := ValleyFirstHour.of(v)
	u.check(_off_deg(g, ValleyDeeds.GRANARY_POS) <= NEAR_DEG and hour.goal() == "Words of t_grain", "CG6: tracked in the journal: the granary, and its words (%s)" % hour.goal())
	OrientationLine.of(v.session).record(0, "at_flagon")
	u.check(ql.get_pinned_quest_id(0) == "t_grain", "CG6: the road's next step leaves his choice alone (%s)" % ql.get_pinned_quest_id(0))
	ql.pin_quest(0, "t_nowhere")
	u.check(_look().is_empty() and hour.goal() == "Words of t_nowhere", "CG6: a matter with no place: no mark, the words say it")
	var resident: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in (v.ai_director.residents as ValleyResidents).agents:
		if a.phase != ValleyResidents.PH_AWAY and a.speaker != "":
			resident = a
			break
	ql.accept_quest(0, quest.call("t_giver", "feud", resident.speaker), 0)
	ql.pin_quest(0, "t_giver")
	u.check(_off_deg(_look(), resident.pos) <= NEAR_DEG, "CG6: a quest of %s's leads to them" % resident.speaker)

	# CG7
	var mk := MapKnowledge.of(v.session)
	mk.pin(0, Vector3(60, 0, 80), "Mine")
	_look()
	u.check(_off_deg(ribbon.get(&"pin"), Vector3(60, 0, 80)) <= NEAR_DEG, "CG7: his own pin", ribbon.get(&"pin"))

	# CG8
	v.prefs_store.set_pref(0, "gameplay.quest_marks", false)
	var off := _look()
	var pin_off: Dictionary = ribbon.get(&"pin")
	v.prefs_store.set_pref(0, "gameplay.quest_marks", true)
	u.check(off.is_empty() and pin_off.is_empty() and not _look().is_empty(), "CG8: Quest Marks off and on again")

	# CG9
	ql.pin_quest(0, "t_grain")
	var before := _look()
	var gs: GameSession = v.session.game_session
	var log_row: Dictionary = JSON.parse_string(JSON.stringify(ql.to_dict(0)))
	var map_row: Dictionary = JSON.parse_string(JSON.stringify(mk.to_dict(0)))
	ql.pin_quest(0, "")
	mk.unpin(0, 1)
	ql.from_dict(0, log_row)
	mk.from_dict(0, map_row)
	var after := _look()
	u.check(gs != null and ql.get_pinned_quest_id(0) == "t_grain" and not after.is_empty() and absf(float(before["bearing"]) - float(after["bearing"])) < 0.01
		and not (ribbon.get(&"pin") as Dictionary).is_empty(), "CG9: the saved journal and map bring both marks back")

	# CG10
	ql.ensure_slot(1)
	ql.accept_quest(1, quest.call("t_two", "shortage", ""), 0)
	ql.pin_quest(0, "t_giver")
	var one := Goal.goal(v, 0)
	var two := Goal.goal(v, 1)
	v.hud.active_slot = 1
	var shown := _look()
	v.hud.active_slot = 0
	u.check(String(one["key"]) == "t_giver" and String(two["key"]) == "t_two" and _off_deg(shown, ValleyDeeds.GRANARY_POS) <= NEAR_DEG
		and Goal.pin(v, 1).is_empty() and _off_deg(_look(), resident.pos) <= NEAR_DEG, "CG10: each slot its own quest, mark and pin")

	# CG11
	ql.pin_quest(0, "t_nowhere")      # a quest without a place: a banner within 14 m of the forge would stand for its sign
	var fog: Dictionary = mk.slot(0)
	var blank := PackedByteArray()
	blank.resize(MapKnowledge.FOG_BYTES)
	fog["fog"] = blank
	_look()
	var own := func(d: Dictionary) -> bool: return d["kind"] != "wild"       # a wild place he was told of may be there; test_place_book has those
	var none: int = (ribbon.get(&"landmarks") as Array).filter(own).size()
	mk.reveal(0, v.world.smithy_pos, 20.0)
	_look()
	var some: Array = (ribbon.get(&"landmarks") as Array).filter(own)
	u.check(none == 0 and some.size() >= 1 and some.any(func(d: Dictionary) -> bool: return d["kind"] == "craft"),
		"CG11: no sign of a place he has not found; the forge once he has", [none, some, v.world.smithy_pos, v.world.anchors.get("smithy_yard"), v.hud.get(&"goal")])

	# CG12: one goal, told once
	OrientationLine.of(v.session).set_card_hidden(0, false)
	ql.pin_quest(0, "orient_" + OrientationLine.of(v.session).current_step_id(0))
	await _a_while()
	var ov: OnboardingOverlay = v.hud_orchestrator.onboarding_overlay
	var with_card := ov.is_effectively_visible(0) and v.hud.is_goal_visible() == ov.compact_quest      # folded to its title, it leaves the goal to the line
	var was_seen := {"card": ov.is_effectively_visible(0), "folded": ov.compact_quest, "line": v.hud.is_goal_visible(), "suppressed": v.hud.get(&"_external_suppressed"), "overlay": v.hud.is_any_overlay_open(), "talk": v.hud.get(&"_dialogue_open"),
		"page": (v.hud_orchestrator.screens_host as PlayerScreensHost).is_open(), "pause": v.pause_menu.visible, "stopped": paused, "runs": v.can_process(), "down": v.player_actor.is_down(),
		"overlay_off": ov.is_suppressed(), "world": launcher.active_scene_id, "same": launcher.active_world == v, "beat": ov.has_quest_beat(0), "hour": posmod(int(v.session.chronicle.call(&"get_tick")), 1440) / 60.0}
	ValleyOrientation.of(v).choose("hide")
	await _a_while()
	u.check(with_card and v.hud.is_goal_visible(), "CG12: the card open, no goal line; the card hidden, the line", [with_card, was_seen, v.hud.goal_text()])
	ql.pin_quest(0, "t_grain")
	await _a_while()
	u.check(v.hud.is_goal_visible() and v.hud.goal_text() == "Words of t_grain", "CG12: another quest followed: the line tells that one")

	# CG13 and CG15 need a real window: a headless one takes no size, and what they judge is a size
	if DisplayServer.get_name() == "headless":
		print("      CG13, CG15: not judged without a window (gdrun.sh -w)")
	else:
		# CG13: the window of the pages stands inside the screen from each page's first opening, at four sizes, at big text too
		var host: PlayerScreensHost = v.hud_orchestrator.screens_host
		var bad: Array = []
		for scale: float in [1.0, 1.5]:
			for res: Vector2i in SIZES:
				root.size = res
				host.close()
				host.set_culture_context("", "", false, false, scale)
				await _frames(3)
				for page: StringName in [&"map", &"journal", &"inventory", &"market", &"crafting"]:
					host.open_screen(page)
					await _frames(20)
					var wr: Rect2 = (host.get(&"_win") as Object).call(&"window_rect")
					var canvas := Metrics.canvas_size(root)
					if wr.position.y < 0.0 or wr.end.y > canvas.y or wr.end.x > canvas.x or wr.size.y < canvas.y * 0.5:
						bad.append("%s %s x%.1f: %s in %s" % [page, str(res), scale, str(wr), str(canvas)])
		u.check(bad.is_empty(), "CG13: five pages, four sizes, two text sizes: every window inside the screen", bad)
		host.close()

		# CG15: the banner over the goal and the mark of a locked foe stand where the lens shows them, whatever the window's stretch
		_to_step("arrival")
		_put(Vector2(-20, -6))
		v.player_ctrl.cam_yaw = -deg_to_rad(_true_deg(door) - 20.0)
		for res: Vector2i in SIZES:
			root.size = res
			await _frames(12)
			_look()
			var cam := v.hud.get_viewport().get_camera_3d()
			v.hud.set(&"goal", {"key": "door", "title": "", "pos": door, "person": false, "tall": 0.0, "way": ""})
			v.hud.set(&"_goal_seen", true)
			(v.hud.get(&"_compass_ribbon") as Control).visible = true
			v.hud.call(&"_update_goal_sign")
			var sign_off := (v.hud.get(&"_goal_sign") as Control).position.distance_to(_through_the_lens(cam, v.hud.call(&"_sign_at")))
			var foe_at := cam.global_transform * Vector3(2.0, 0.5, -9.0)
			v.hud.set(&"_lock_active", true)
			v.hud.set(&"_lock_use_world", true)
			v.hud.set(&"_lock_world", foe_at)
			v.hud.call(&"_update_lock_marker")
			var mark: Control = v.hud.get(&"_lock_marker")
			var lock_off := (mark.position + mark.size * 0.5).distance_to(_through_the_lens(cam, foe_at))
			v.hud.set(&"_lock_active", false)
			var bark := BarkLabelScript.new() as Label3D
			bark.text = "Good day"
			v.add_child(bark)
			bark.global_position = foe_at
			var talk_off := (bark.call(&"_screen_box") as Rect2).get_center().distance_to(_through_the_lens(cam, foe_at))
			bark.free()
			var sides := [PromptSide.of(cam, cam.global_transform * Vector3(-1.5, -1.0, -9.0), 1.0), PromptSide.of(cam, cam.global_transform * Vector3(1.5, -1.0, -9.0), 0.0)]
			u.check(sign_off < 2.0 and lock_off < 2.0 and talk_off < 2.0 and sides == [0.0, 1.0],
				"CG15: window %s: the banner, the lock mark, talk over a head and the prompt's side are true" % root.size, [sign_off, lock_off, talk_off, sides, v.hud.get(&"goal"), (v.hud.get(&"_compass_ribbon") as Control).visible, v.hud.get(&"_vitals_in_combat"), cam.is_position_behind(v.hud.call(&"_sign_at")), (v.hud.get(&"_goal_sign") as Control).position])

	# CG16: the banner hangs just over the head, of the smallest of the town as of the tallest
	var lent: Array = (v.ai_director.get(&"residents") as ValleyResidents).agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.phase != ValleyResidents.PH_AWAY and not a.seated).slice(0, 2)
	for i in lent.size():                   # nobody is drawn without a screen: a body of each height is lent to two of them
		lent[i].rig = CrowdRig.new()
		lent[i].rig.height = [1.15, 2.05][i]
	var gaps: Array = []
	for a: ValleyResidents.Agent in lent:
		var at: Dictionary = Goal._resident(v, a.speaker)
		v.hud.set(&"goal", {"pos": at["pos"], "person": true, "tall": at["tall"]})
		gaps.append(snappedf((v.hud.call(&"_sign_at") as Vector3).y - a.pos.y - a.rig.height, 0.01))
		a.rig.free()
		a.rig = null
	_to_step("yard")
	foe["present"] = true
	ql.pin_quest(0, "orient_yard")
	var al := Goal.goal(v, 0)
	u.check(gaps.size() == 2 and gaps.all(func(m: float) -> bool: return m >= 0.3 and m <= 0.4) and float(al["tall"]) > 1.4 and float(al["tall"]) < 2.1,
		"CG16: 30 to 40 cm over a head at 1.15 m and one at 2.05 m; Ser Aldric stands %.2f m" % al["tall"], gaps)

	# CG17: the key offers the one the step asks for before a neighbour who stands nearer, and the neighbour when he is out of reach
	var he: Vector3 = al["pos"]
	var beside := {"id": "comp:ask:x", "pos": he + Vector3(0.9, 0, 0.14), "reach": 2.6, "fixed": false}
	var him := {"id": "combat:duelist_ser_aldric", "pos": he, "reach": 3.4, "fixed": false}
	var hr := ValleyFirstHour.of(v)
	var near_id := String(hr.pick(InteractPick.new(), [beside, him], he + Vector3(1.9, 0, 0.3), Vector3(-1, 0, -0.3)).get("id", ""))
	var plain_id := String(InteractPick.new().pick([beside, him], he + Vector3(1.9, 0, 0.3), Vector3(-1, 0, -0.3)).get("id", ""))
	var far_id := String(hr.pick(InteractPick.new(), [beside, him], he + Vector3(3.45, 0, 0), Vector3(-1, 0, 0)).get("id", ""))
	u.check(plain_id == beside["id"] and near_id == him["id"] and far_id == beside["id"], "CG17: E is Ser Aldric's while the step asks for him; the plain rule alone gives his neighbour", [plain_id, near_id, far_id])

	# CG18: nothing followed: the way to the story that asks for him; a quest followed goes before it
	var asks := Vector3(-40.0, 0.0, 30.0)
	v.hud.goal_point = asks
	ql.pin_quest(0, "t_grain")
	var with_quest := _off_deg(_look(), asks)
	v.session.quest_log = PlayerQuestLog.new()
	v.session.quest_log.ensure_slot(0)
	v.hud.goal_point = asks
	var alone := _off_deg(_look(), asks)
	v.hud.goal_point = Vector3.INF
	var no_lead := _look().is_empty()
	v.session.quest_log = ql
	u.check(alone <= NEAR_DEG and with_quest > NEAR_DEG and no_lead, "CG18: nothing followed: the mark leads to the story's lead, and to nothing without one", [alone, with_quest, no_lead])

	# CG14: a side of the sky named in the guided day's words is the true one
	_sides_of_the_sky()
	launcher.return_to_menu()
	await _frames(3)
	quit(u.finish())
