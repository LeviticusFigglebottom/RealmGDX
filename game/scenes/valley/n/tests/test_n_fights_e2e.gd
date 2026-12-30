extends SceneTree
## Lane N play review, fair fights (docs/cloud/n/reach/review_fights.md; INBOX_Z 03:00 items 7, 10, 22-23, 24). A
## player from New Journey (the real wizard, LifeJourney.begin) in the walked valley, by input: keys and mouse buttons
## through Input.parse_input_event (W, E, Esc, Alt, the attack and block buttons), the camera turned toward where he
## goes, the card's buttons pressed through their pressed signal (LifeJourney.press_card). The long road walks that
## look for toll-takers use LifeJourney's stepping (as test_toll_takers_strike), every approach is by keys. The test
## only reads state, except the journey's own encounter-rate setting (travel.encounter_rate 3, as the road tests).
##
## Journey 1 (seed 12):
##   CAREFUL  two toll-takers on the road; "Fight them"; a careful player (blocks the skirmisher's blows, steps out of
##            the cleaver's, strikes between them) wins and stays on his feet (play review 23: "a careful one wins")
##   SKILL    that whole fight raises the blade at most one level (play review 24: 25 -> 28 in twelve blows)
##   PARLEY   the camp's men noticed him on the path; he runs back to Odo's lookout and opens the chief's card: while it
##            is open nobody strikes him and no camp man comes within 8 m; closed, standing at the lookout, the camp
##            keeps to its camp (play review 7)
##   CAMP     the camp's card is at its fire among its men (play review 10); with the camp roused, E opens it and for
##            ten seconds nobody strikes him (play review 7, general: no blows while a card is open); closed, they do
## Journey 2 (seed 12, the same toll-takers):
##   FALL     a careless player who stands still loses: he falls, not sooner than 8 s (MEASURE time_to_fall_s)
##   STORY    one story: from the fall until well after he wakes one toast speaks of it, "The toll-takers beat you
##            down on ..." followed by ValleyDefeat's own words for the outcome drawn; the road's journal entry is
##            the same text (play review 23: "They leave you in the road" and the wake's text told two stories)
##   AFTER    nobody beats him again where he got up: ten seconds standing still after waking cost no health
##   ERRORS   0 SCRIPT ERROR
## Planted faults: see the note. Exit code = failures.
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_fights_e2e.gd   (about 8 minutes)

const LJ := preload("res://tests/life/life_journey.gd")
const _Defeat := preload("res://scenes/valley/valley_defeat.gd")
const SEED := 12
var seed_two := SEED                              # the seed whose road held two toll-takers
const CHIEF_SEEDS: Array[int] = [13, 14, 15]     # tried in turn when SEED's journey has no outlaw chief
const LOOKOUT := Vector3(-66.0, 0.0, 156.0)       # ValleyVillains.LOOKOUT_POS
const PATH_UP := Vector3(-56.0, 0.0, 174.0)       # the switchback's bend below the camp
const CAMP := Vector3(-42.0, 0.0, 172.0)
const STEP_M := 8.0
const MAX_LEGS := 14


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var count := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if lines.size() < 20:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(160), rationale.left(160)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _passed := 0
var _failed := 0
var v: LivingValley = null
var trap := ErrorTrap.new()
var toasts: Array = []              # {t: seconds since boot, text}
var _last_toast := ""
var _t0 := 0
var how := {"keys": 0, "step": 0}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	process_frame.connect(_observe)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func now_s() -> float:
	return float(Time.get_ticks_msec() - _t0) / 1000.0


## The eyes: every new line of the HUD's toast, as it appears.
func _observe() -> void:
	if v == null or not is_instance_valid(v) or v.hud == null:
		return
	var lbl: Label = v.hud.get(&"_status_toast_lbl")
	var txt := lbl.text if lbl != null else ""
	if txt == _last_toast:
		return
	var old := _last_toast.split("\n")
	for line: String in txt.split("\n"):
		if line.strip_edges() != "" and not old.has(line):
			toasts.append({"t": now_s(), "text": line})
			print("    TOAST [%.1f] %s" % [now_s(), line])
	_last_toast = txt


# ------------------------------------------------------------------ hands

func frames(n: int) -> void:
	for _i in n:
		await process_frame


func phys(n: int) -> void:
	for _i in n:
		await physics_frame


func key(kc: Key, hold_frames := 1) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await frames(hold_frames if pressed else 2)


func mouse(button: MouseButton, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = pressed
	ev.position = Vector2(640, 360)
	Input.parse_input_event(ev)


func look_at(to: Vector3) -> void:
	var p := v.player_actor.global_position
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func walk_keys(to: Vector3, stop := 1.0, max_s := 40.0, stop_on_card := true) -> float:
	var start := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	var left := 999.0
	var best := INF
	var best_frame := 0
	var nframe := 0
	while true:
		left = flat(to, v.player_actor.global_position)
		if left <= stop or Time.get_ticks_msec() - start > int(max_s * 1000.0) or (stop_on_card and v._is_any_modal_open()) or v.player_actor.is_down():
			break
		look_at(to)
		await physics_frame
		nframe += 1
		if left < best - 0.3:
			best = left
			best_frame = nframe
		elif nframe - best_frame > 180:
			break
	Input.action_release(&"move_forward")
	await frames(2)
	look_at(to)
	return left


func go(to: Vector3, stop := 1.0) -> String:
	var left := await walk_keys(to, stop)
	var tries := 0
	while left > stop and tries < 4 and not v.player_actor.is_down():
		var base := v.player_actor.global_position
		var dir := Vector2(to.x - base.x, to.z - base.z).normalized().rotated(deg_to_rad(70.0 if tries % 2 == 0 else -70.0)) * 3.0
		await walk_keys(base + Vector3(dir.x, 0, dir.y), 0.5, 2.0)
		left = await walk_keys(to, stop, 10.0)
		tries += 1
	if left <= stop + 0.05:
		how["keys"] += 1
		return "keys"
	await LJ.walk_to(self, v, to, stop)
	look_at(to)
	await frames(2)
	how["step"] += 1
	print("    STEP: keys stuck %.1f m short of (%.0f, %.0f); LifeJourney stepping carried the rest" % [left, to.x, to.z])
	return "keys+step"


func close_all() -> void:
	for _i in 4:
		if not v._is_any_modal_open() and card_title() == "":
			return
		await key(KEY_ESCAPE)
		await frames(2)
	if v.pause_menu != null and v.pause_menu.visible:
		await key(KEY_ESCAPE)


# ------------------------------------------------------------------ eyes

func hud_prompt() -> String:
	return v.hud.prompt_text() if v.hud != null else ""


func card_title() -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return ""
	return String((card.get(&"_spec") as Dictionary).get("title", ""))


func hp() -> float:
	return float(v.player_actor.hp)


func blade() -> Dictionary:
	return v.session.progression.weapon_skills.get_skill(v.local_slot, "blade")


func camp_men() -> Array:
	var out: Array = []
	for f: Dictionary in v.combat_encounters._fighters:
		if String(f["kind"]) == "bandit" and not f.has("side") and bool(f["alive"]):
			out.append(f)
	return out


func camp_roused() -> int:
	var n := 0
	for f: Dictionary in camp_men():
		if bool(f.get("aggro", false)):
			n += 1
	return n


## A blow at the hero begun since the last look, by anyone in the valley's encounters (a camp man, a toll-taker, a
## wolf): a fighter whose state turned to "windup" with the hero as its target.
var _was_state: Dictionary = {}

func winding_at_me() -> bool:
	var began := false
	for f: Dictionary in v.combat_encounters._fighters + v.combat_encounters._wolves:
		var id := String(f.get("id", ""))
		var st := String(f.get("state", ""))
		if bool(f.get("alive", false)) and st == "windup" and String(_was_state.get(id, "")) != "windup" \
				and int(f.get("target_slot", -1)) == v.local_slot and flat(f["pos"] as Vector3, v.player_actor.global_position) < 30.0:
			began = true
		_was_state[id] = st
	return began


func nearest_camp_man() -> float:
	var d := INF
	for f: Dictionary in camp_men():
		d = minf(d, flat(f["pos"] as Vector3, v.player_actor.global_position))
	return d


# ------------------------------------------------------------------ the run

func _run() -> void:
	_t0 = Time.get_ticks_msec()
	print("== lane N play review: fair fights (items 7, 10, 22-23, 24) ==")
	var j: Dictionary = {}
	# A developer's shortcut (never in CI): "careful" runs only the careful fight, "crag" only the parley and the camp, "fall" only the second journey.
	var only := OS.get_environment("N_FIGHTS_ONLY")
	var e: Dictionary = {}
	if only == "fall" or only == "crag":
		j = await _boot("n_fights_1")
	else:
		var je := await _boot_with_two("n_fights_1")
		j = je[0]
		e = je[1]
		_ok("CAREFUL", "walking the road, two toll-takers wait ahead (seed %d)" % seed_two, not e.is_empty() and int((e.get("cast", {}) as Dictionary).get("count", 0)) == 2,
			str(e.get("kind", "")))
	if j.is_empty():
		quit(maxi(1, _failed))
		return
	if not e.is_empty():
		await _gate_careful(e)
	if only != "fall" and only != "careful":
		# The camp needs a journey with an outlaw chief in it; which seed has one moves with the world's content.
		for sd: int in CHIEF_SEEDS:
			if _chief() != "":
				break
			await LJ.finish(self, j)
			v = null
			print("    no outlaw chief in this journey: another, seed %d" % sd)
			j = await _boot("n_fights_chief_%d" % sd, sd)
			if j.is_empty():
				break
		if j.is_empty():
			quit(_failed)
			return
		await _gate_parley()
		await _gate_camp()
	print("  reached by keys %d times, by stepping %d" % [how["keys"], how["step"]])
	await LJ.finish(self, j)
	v = null
	if only == "crag" or only == "careful":
		quit(_failed)
		return
	var je2 := await _boot_with_two("n_fights_2")
	j = je2[0]
	if not j.is_empty():
		e = je2[1]
		if not e.is_empty():
			await _gate_fall(e)
		else:
			_ok("FALL", "toll-takers wait on the road in the second journey", false)
		await LJ.finish(self, j)
	_ok("ERRORS", "0 SCRIPT ERROR in the run", trap.count == 0, str(trap.lines))
	print("== %d passed, %d failed ==" % [_passed, _failed])
	quit(_failed)


## A journey whose road holds two toll-takers ahead: [journey, encounter]. Which seed has them moves with the world's
## content (test_toll_takers_strike), so the seeds are tried in turn; the one that did serves the second journey.
func _boot_with_two(tag: String) -> Array:
	var order: Array[int] = [seed_two]
	for sd: int in [SEED] + CHIEF_SEEDS:
		if not order.has(sd):
			order.append(sd)
	var j: Dictionary = {}
	for sd: int in order:
		if v != null:
			await LJ.finish(self, j)
			v = null
		j = await _boot("%s_%d" % [tag, sd], sd)
		if j.is_empty():
			return [j, {}]
		var e := await _find_toll_takers()
		if not e.is_empty():
			seed_two = sd
			return [j, e]
		print("    seed %d: no two toll-takers on the road" % sd)
	return [j, {}]


func _chief() -> String:
	var r := VillainRoll.of(v.session)
	return r.live_of("outlaw") if r != null else ""


func _boot(tag: String, seed_val := SEED) -> Dictionary:
	var j: Dictionary = await LJ.begin(self, tag, "old_empire", seed_val)
	v = j.get("v")
	_ok("BOOT", "New Journey through the wizard reaches the walked valley (%s)" % tag, bool(j.get("ok", false)) and v != null, String(j.get("error", "")))
	if v == null or not bool(j.get("ok", false)):
		return {}
	v.enable_autosave = false
	# The journey's own setting (the wizard's encounter-rate knob), so the walk to the toll-takers is short.
	(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 3.0
	await frames(60)
	_last_toast = ""
	return j


# ------------------------------------------------------------------ the road (after test_toll_takers_strike)

func _wild() -> WildEncounters:
	return ValleyLife.of(v).provider("wild") as WildEncounters


func _find_toll_takers() -> Dictionary:
	var wild := _wild()
	if wild == null:
		return {}
	var roads := wild.roads(v)
	var best := ""
	var best_len := 0.0
	for id: String in roads.keys():
		var span := float((roads[id] as Dictionary)["s1"]) - 95.0
		if span > best_len:
			best_len = span
			best = id
	if best == "":
		return {}
	var r0: Dictionary = roads[best]
	var s_lo := 95.0
	var s_hi := float(r0["s1"]) - 4.0
	await LJ.walk_to(self, v, _road_pt(r0, s_lo), 0.0)
	var sc := s_lo
	var dir := 1.0
	var legs := 0
	while legs < MAX_LEGS:
		sc += dir * STEP_M
		if sc >= s_hi or sc <= s_lo:
			dir = -dir
			legs += 1
			sc = clampf(sc, s_lo, s_hi)
		await LJ.walk_to(self, v, _road_pt(r0, sc), 0.0)
		var e := wild.live_of(v.local_slot)
		if not e.is_empty() and String(e.get("state", "")) == "waiting":
			# Two of them is the fight measured here; a larger party sends the test to another journey.
			if String(e["kind"]) == "highwaymen" and int((e.get("cast", {}) as Dictionary).get("count", 0)) != 2:
				return {}
			if String(e["kind"]) == "highwaymen":
				print("    toll-takers wait at (%.0f, %.0f) on %s (%.0f s)" % [(e["pos"] as Vector3).x, (e["pos"] as Vector3).z, best, now_s()])
				return e
			await LJ.walk_to(self, v, e["pos"], 1.6)
			await key(KEY_E)
			await frames(4)
			if not LJ.press_card(v, "avoid"):
				await key(KEY_ESCAPE)
			await frames(4)
	return {}


func _road_pt(r: Dictionary, s: float) -> Vector3:
	var xz: Vector2 = _wild()._road_xz(r, s)
	return LJ.ground(v, Vector3(xz.x, 0.0, xz.y))


## Up to the toll-takers by keys, E, "Fight them". Their fighter ids ([] when the fight did not start).
func _start_road_fight(e: Dictionary) -> Array:
	var at: Vector3 = e["pos"]
	await go(at, 2.0)
	look_at(at)
	await phys(4)
	await key(KEY_E)
	await frames(6)
	var pressed := LJ.press_card(v, "fight")
	await phys(4)
	var live := _wild().live_of(v.local_slot)
	print("    the card '%s' -> fight pressed %s, state %s" % [card_title(), str(pressed), String(live.get("state", ""))])
	return (live.get("fighters", []) as Array).duplicate() if String(live.get("state", "")) == "fighting" else []


func _road_men(fids: Array) -> Array:
	var out: Array = []
	for fid: Variant in fids:
		var f: Dictionary = v.combat_encounters._targets_by_id.get(String(fid), {})
		if not f.is_empty() and bool(f.get("alive", false)) and String(f.get("state", "")) != "flee":
			out.append(f)
	return out


# ------------------------------------------------------------------ CAREFUL + SKILL

## A careful player: faces the nearest, raises the guard against a blow he can hold (the skirmisher's), steps back
## out of one that breaks a guard (the cleaver's great axe) and dodges (Alt) as it falls, keeps the guard up till the blow
## has gone by, and strikes when nobody is winding up.
func _gate_careful(e: Dictionary) -> void:
	var b0 := blade()
	var fids := await _start_road_fight(e)
	_ok("CAREFUL", "E and \"Fight them\" put the two toll-takers on the road as fighters", fids.size() == 2, str(fids))
	if fids.is_empty():
		return
	var hz := Engine.physics_ticks_per_second
	var blocking := false
	var frame := 0
	var swings := 0
	var blocks := 0
	var steps_back := 0
	var hp0 := hp()
	var low := hp0
	var back_t := 0
	var dodge_t := 0
	var dodges := 0
	var rolled := 0
	var cleared := false
	var last_threat := ""
	var dodged := {}      # the wind-up already dodged, by man (one press a blow)
	while frame < hz * 150:
		var men := _road_men(fids)
		if men.is_empty() or v.player_actor.is_down():
			cleared = men.is_empty()          # each has fallen or run (a man who ran may stop later, far off)
			break
		var me := v.player_actor.global_position
		men.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return flat(a["pos"], me) < flat(b["pos"], me))
		var tgt: Dictionary = men[0]
		var threat: Dictionary = {}
		for f: Dictionary in men:
			# Wind-up and the blow itself: the guard stays up till the blade has gone by (it came down as the blow fell).
			if String(f.get("state", "")) in ["windup", "active"] and flat(f["pos"], me) <= 4.2:
				threat = f
				break
		if not threat.is_empty():
			look_at(threat["pos"])
			if bool(threat.get("guard_break", false)):
				# A great axe breaks a guard: step back out of its reach.
				if blocking:
					mouse(MOUSE_BUTTON_RIGHT, false)
					blocking = false
				if back_t <= 0:
					Input.action_press(&"move_back")
					back_t = 24
					steps_back += 1
				var fid := String(threat.get("id", ""))
				var left_s := float(threat.get("windup_sec", 0.0)) - float(threat.get("windup_clock", 0.0))
				if left_s <= 0.12 and dodge_t <= 0 and not dodged.has(fid):
					Input.action_press(&"dodge")
					dodge_t = 3
					dodged[fid] = true
					dodges += 1
			elif not blocking:
				Input.action_release(&"move_forward")
				mouse(MOUSE_BUTTON_RIGHT, true)
				blocking = true
				blocks += 1
		else:
			if blocking:
				mouse(MOUSE_BUTTON_RIGHT, false)
				blocking = false
			look_at(tgt["pos"])
			var d := flat(tgt["pos"], me)
			if back_t <= 0:
				if d > 1.9:
					Input.action_press(&"move_forward")
				else:
					Input.action_release(&"move_forward")
					var fsm := v.player_actor.fsm
					if fsm != null and fsm.state == ActionFSM.State.IDLE and frame % 6 == 0:
						mouse(MOUSE_BUTTON_LEFT, true)
						await physics_frame
						frame += 1
						mouse(MOUSE_BUTTON_LEFT, false)
						swings += 1
		for id: Variant in dodged.keys():
			if String((v.combat_encounters._targets_by_id.get(String(id), {}) as Dictionary).get("state", "")) not in ["windup", "active"]:
				dodged.erase(id)
		if dodge_t > 0:
			dodge_t -= 1
			if dodge_t == 0:
				Input.action_release(&"dodge")
		if back_t > 0:
			back_t -= 1
			if back_t == 0:
				Input.action_release(&"move_back")
		var was_hp := hp()
		rolled += 1 if v.player_actor.fsm.state == ActionFSM.State.DODGE else 0
		if not threat.is_empty():
			last_threat = "%s %.2f/%.2f s breaks %s own %d" % [threat["id"], float(threat.get("windup_clock", -1.0)), float(threat.get("windup_sec", 0.0)), str(threat.get("guard_break", false)), int(v.player_actor.fsm.state)]
		await physics_frame
		frame += 1
		if hp() < was_hp - 0.5:
			var who: Array = []
			for f: Dictionary in _road_men(fids):
				who.append("%s %s %.1f m" % [String(f.get("ai", f.get("row", f["id"]))), f["state"], flat(f["pos"], v.player_actor.global_position)])
			print("      %.2f s: hp %.0f -> %.0f, guard %s, back %d, own state %d, rolled %d frames; seen last: %s; %s" % [float(frame) / hz, was_hp, hp(), str(blocking), back_t, int(v.player_actor.fsm.state), rolled, last_threat, str(who)])
		low = minf(low, hp())
	Input.action_release(&"move_forward")
	Input.action_release(&"move_back")
	Input.action_release(&"dodge")
	if blocking:
		mouse(MOUSE_BUTTON_RIGHT, false)
	await phys(10)
	var left := _road_men(fids).size()
	var won := cleared and not v.player_actor.is_down()
	var b1 := blade()
	print("    MEASURE careful fight: %.1f s, %d swings, %d guards raised, %d steps back, %d dodges, hp %.0f -> %.0f (lowest %.0f), %d left standing, last_outcome %s" % [
		float(frame) / hz, swings, blocks, steps_back, dodges, hp0, hp(), low, left, str(_wild().last_outcome).left(160)])
	print("    MEASURE blade: level %d -> %d, xp %d -> %d (%d blows landed of this fight on record)" % [int(b0.get("level", 0)), int(b1.get("level", 0)),
		int(b0.get("xp", 0)), int(b1.get("xp", 0)), int(b1.get("live_uses", 0)) - int(b0.get("live_uses", 0))])
	_ok("CAREFUL", "a careful player wins the fight against two toll-takers and stays on his feet", won,
		"%d left, down %s, hp %.0f" % [left, str(v.player_actor.is_down()), hp()])
	# LAWFUL: the outlaws drew first. The watch has nothing to ask of him (it once hunted him into the camp's fight).
	await phys(hz * 5)
	var dl: ValleyDeeds = v.session.deeds
	ValleyLaw.of(v.session).charge_known(v.local_slot)       # as the arrest card and the assize read the sheet
	var goal := dl.arrest_goal(v.local_slot)
	var kills := 0
	var planted := 0
	for ev_v: Variant in dl.store.events.values():
		var ev: Dictionary = (ev_v as Dictionary).duplicate(true)
		if PeopleSim._is_crime_event(ev, dl.store) or (ev.get("payload", []) as Array).size() < 2 or not (int((ev["payload"] as Array)[1]) & 16):
			continue
		kills += 1
		(ev["payload"] as Array)[1] = 0
		planted += 1 if PeopleSim._is_crime_event(ev, dl.store) else 0
	_ok("LAWFUL", "no watchman is sent after the traveller the toll-takers set upon", goal.is_empty() and kills > 0
		and ValleyLaw.of(v.session).open_charges(v.local_slot).is_empty(), "goal %s, %d deeds of self-defence, charges %s" % [str(goal), kills, str(ValleyLaw.of(v.session).open_charges(v.local_slot))])
	_ok("LAWFUL", "planted: the same deeds without the plea are crimes", planted > 0, "%d of %d" % [planted, kills])
	var uses := int(b1.get("live_uses", 0)) - int(b0.get("live_uses", 0))
	_ok("SKILL", "the whole fight raises the blade at most one level (%d blows on record)" % uses,
		uses >= 6 and int(b1.get("level", 0)) - int(b0.get("level", 0)) <= 1,
		"level %d -> %d, xp +%d" % [int(b0.get("level", 0)), int(b1.get("level", 0)), int(b1.get("xp", 0)) - int(b0.get("xp", 0))])
	await close_all()


# ------------------------------------------------------------------ PARLEY

func _gate_parley() -> void:
	var r := VillainRoll.of(v.session)
	var vid := r.live_of("outlaw") if r != null else ""
	if vid == "":
		_ok("PARLEY", "an outlaw chief waits at the lookout in one of the journeys", false)
		return
	# Up the switchback by keys until the camp's men have seen him.
	await go(Vector3(-50.0, 0.0, 140.0), 2.0)
	await go(LOOKOUT + Vector3(2.0, 0.0, -3.0), 1.5)
	var roused_on := false
	Input.action_press(&"move_forward")
	for _f in Engine.physics_ticks_per_second * 12:
		look_at(PATH_UP)
		await physics_frame
		if camp_roused() > 0 or flat(PATH_UP, v.player_actor.global_position) < 2.0:
			roused_on = camp_roused() > 0
			break
	Input.action_release(&"move_forward")
	print("    on the path at (%.0f, %.0f): %d of the camp roused, nearest %.1f m" % [v.player_actor.global_position.x, v.player_actor.global_position.z, camp_roused(), nearest_camp_man()])
	if not roused_on:
		for _f in Engine.physics_ticks_per_second * 4:
			await physics_frame
			if camp_roused() > 0:
				roused_on = true
				break
	_ok("PARLEY", "on the path up the camp's men see him (they come)", roused_on, "%d roused" % camp_roused())
	# Back down to the chief's lookout, by keys, and E on the chief.
	await walk_keys(LOOKOUT, 1.2, 20.0)
	look_at(LOOKOUT)
	await phys(4)
	var pr := hud_prompt()
	var hp0 := hp()
	await key(KEY_E)
	await frames(6)
	var title := card_title()
	var chief := String((r.villains[vid] as Dictionary).get("name", ""))
	print("    at the lookout: HUD '%s' -> card '%s' (chief %s), %d roused, nearest %.1f m" % [pr, title, chief, camp_roused(), nearest_camp_man()])
	_ok("PARLEY", "at the lookout E opens the chief's card", title != "" and (title.contains(chief.split(" ")[0]) or pr.contains(chief.split(" ")[0])), "HUD '%s' card '%s'" % [pr, title])
	var nearest := INF
	var hz := Engine.physics_ticks_per_second
	var wound := 0
	winding_at_me()
	for _f in hz * 12:
		await physics_frame
		nearest = minf(nearest, nearest_camp_man())
		wound += 1 if winding_at_me() else 0
		if card_title() == "":
			break
	_ok("PARLEY", "twelve seconds with the chief's card open: nobody strikes him (no blow begun at him, no health lost)", card_title() != "" and hp() >= hp0 - 0.01 and wound == 0,
		"card '%s' hp %.0f -> %.0f, blows begun at him %d" % [card_title(), hp0, hp(), wound])
	_ok("PARLEY", "while their chief parleys the camp's men keep away (none within 8 m)", nearest > 8.0, "nearest %.1f m" % nearest)
	await close_all()
	var hp1 := hp()
	var near2 := INF
	for _f in hz * 10:
		look_at(LOOKOUT)
		await physics_frame
		near2 = minf(near2, nearest_camp_man())
	_ok("PARLEY", "card closed, ten seconds at the lookout: the camp keeps to its camp (none within 8 m, no blow)", near2 > 8.0 and hp() >= hp1 - 0.01,
		"nearest %.1f m, %d roused, hp %.0f -> %.0f" % [near2, camp_roused(), hp1, hp()])


# ------------------------------------------------------------------ CAMP

func _gate_camp() -> void:
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var at: Vector3 = pl.pos_of(v, "bandit_camp")
	var fire := Vector3.INF
	for c: Vector3 in v.world.campfires:
		if not fire.is_finite() or flat(c, CAMP) < flat(fire, CAMP):
			fire = c
	var men_near := 0
	for f: Dictionary in camp_men():
		if flat(f["pos"] as Vector3, at) <= 15.0:
			men_near += 1
	_ok("CAMP", "the camp's card stands at its fire (within 4 m) with its men about (within 15 m)", at.is_finite() and fire.is_finite() and flat(at, fire) <= 4.0 and men_near >= 2,
		"card (%.0f, %.0f), fire (%.0f, %.0f), %d men within 15 m" % [at.x, at.z, fire.x, fire.z, men_near])
	# Up the path by keys until the camp's prompt is up.
	var want := String((pl.wp.places.get("bandit_camp", {}) as Dictionary).get("prompt", "~"))
	await go(PATH_UP, 1.5)
	Input.action_press(&"move_forward")
	var seen := false
	for _f in Engine.physics_ticks_per_second * 10:
		look_at(at)
		await physics_frame
		if hud_prompt().contains(want) or v.player_actor.is_down():
			seen = hud_prompt().contains(want)
			break
	Input.action_release(&"move_forward")
	await phys(2)
	print("    walking up to the fire: HUD '%s' at (%.0f, %.0f), %.1f m from the card, %d roused, nearest %.1f m" % [hud_prompt(), v.player_actor.global_position.x,
		v.player_actor.global_position.z, flat(at, v.player_actor.global_position), camp_roused(), nearest_camp_man()])
	if not seen and ValleyKeyGate.fight_on(v) == &"foes":
		await _camp_in_a_fight(want)
		return
	_ok("CAMP", "walking up the path the HUD offers the camp (\"%s\")" % want, seen, "HUD '%s'" % hud_prompt())
	if not seen:
		return
	# Let the camp come, then E.
	for _f in Engine.physics_ticks_per_second * 6:
		await physics_frame
		if camp_roused() > 0 and nearest_camp_man() < 4.0:
			break
	var hp0 := hp()
	await key(KEY_E)
	await frames(4)
	var title := card_title()
	var near_open := nearest_camp_man()
	var hz := Engine.physics_ticks_per_second
	var nearest := INF
	var wound := 0
	winding_at_me()
	for _f in hz * 10:
		await physics_frame
		nearest = minf(nearest, nearest_camp_man())
		wound += 1 if winding_at_me() else 0
		if card_title() == "":
			break
	_ok("CAMP", "with the camp roused around him E opens its card, and for ten seconds nobody strikes him", title != "" and card_title() != "" and camp_roused() > 0
		and hp() >= hp0 - 0.01 and wound == 0,
		"card '%s', %d roused, nearest %.1f m at the press (%.1f m in the ten seconds), hp %.0f -> %.0f, blows begun at him %d" % [title, camp_roused(), near_open, nearest, hp0, hp(), wound])
	await close_all()
	var hp1 := hp()
	var struck := false
	winding_at_me()
	for _f in hz * 15:
		await physics_frame
		if hp() < hp1 - 0.01 or v.player_actor.is_down():
			struck = true
			break
		if winding_at_me():
			struck = true                 # a blow at him begun (a companion beside him may take it, or his guard)
			break
	var st: Array = []
	for f: Dictionary in camp_men():
		st.append("%s %s %.1f m held %s tgt %d cd %.1f" % [f["id"], f["state"], flat(f["pos"], v.player_actor.global_position), str(f.get("held", false)), int(f.get("target_slot", -1)), float(f.get("cooldown_t", 0.0))])
	_ok("CAMP", "the card closed, they strike at him (they were there all along)", struck, "hp %.0f -> %.0f, card '%s' hold %s, men %s" % [hp1, hp(), card_title(), str(v.call(&"card_hold") if v.has_method(&"card_hold") else "n/a"), str(st)])


## They saw him come: a fight, and in a fight the world offers nothing to use (ValleyKeyGate.fight_on, the lead's rule of 23
## December). The camp's words are silent though he stands at its fire, E opens nothing, and the men strike at him.
## Planted: with that rule off the words stand there, so it is the rule that keeps them, not the distance.
func _camp_in_a_fight(want: String) -> void:
	var silent := not hud_prompt().contains(want)
	ValleyKeyGate.planted_fight_talks = true
	await frames(10)                      # the HUD asks every tenth of a second, six frames: after four it was often too early
	var talks := hud_prompt().contains(want)
	ValleyKeyGate.planted_fight_talks = false
	await frames(10)
	_ok("CAMP", "they saw him come: at their fire, in the fight, the HUD does not offer the camp", silent, "HUD '%s', %d roused, nearest %.1f m" % [hud_prompt(), camp_roused(), nearest_camp_man()])
	_ok("CAMP", "planted: without the fight's rule its words (\"%s\") stand there" % want, talks)
	var hp0 := hp()
	await key(KEY_E)
	await frames(4)
	_ok("CAMP", "and E opens no card", card_title() == "", "card '%s'" % card_title())
	var struck := false
	winding_at_me()
	for _f in Engine.physics_ticks_per_second * 15:
		await physics_frame
		if hp() < hp0 - 0.01 or v.player_actor.is_down() or winding_at_me():
			struck = true
			break
	_ok("CAMP", "they strike at him", struck, "hp %.0f -> %.0f, %d roused, nearest %.1f m" % [hp0, hp(), camp_roused(), nearest_camp_man()])


# ------------------------------------------------------------------ FALL, STORY, AFTER

func _gate_fall(e: Dictionary) -> void:
	var fids := await _start_road_fight(e)
	_ok("FALL", "E and \"Fight them\" put the two toll-takers on the road as fighters", fids.size() == 2, str(fids))
	if fids.is_empty():
		return
	var hz := Engine.physics_ticks_per_second
	var hp0 := hp()
	var frame := 0
	var fall_frame := -1
	while frame < hz * 90:
		await physics_frame
		frame += 1
		if v.player_actor.is_down():
			fall_frame = frame
			break
	var t_fall := float(fall_frame) / float(hz) if fall_frame >= 0 else -1.0
	print("    MEASURE time_to_fall_s %.2f (hp %.0f of %.0f, standing still beside two toll-takers)" % [t_fall, hp0, float(v.player_actor.vitals.max_hp)])
	_ok("FALL", "a careless player who stands still loses (falls within 90 s), not sooner than 8 s", fall_frame >= 0 and t_fall >= 8.0, "%.2f s" % t_fall)
	if fall_frame < 0:
		return
	var fell_at := now_s()
	var n_toasts := toasts.size()
	v.last_defeat = {}
	var waited := 0
	while waited < hz * 15 and (v.last_defeat.is_empty() or v.player_actor.is_down()):
		await physics_frame
		waited += 1
	var woke := v.last_defeat.duplicate()
	var hp_w := hp()
	var low := hp_w
	for _f in hz * 10:
		await physics_frame
		low = minf(low, hp())
	var outcome := StringName(String(woke.get("outcome", "")))
	var wake_words := UiPanelModel.shared_strings().tr_key(String(_Defeat.WAKE_TEXT.get(outcome, "?")))
	var lead := "The toll-takers beat you down on "
	var told: Array = []
	for i in range(n_toasts, toasts.size()):
		var t := String((toasts[i] as Dictionary)["text"])
		if t.contains("beat you down") or t.contains("leave you in the road") or t.contains(wake_words) or _is_wake_text(t):
			told.append(t)
	var log_rows: Array = WildEncounterLog.of(v.session).slot(v.local_slot).get("log", []) if WildEncounterLog.of(v.session) != null else []
	var journal := ""
	for row_v: Variant in log_rows:
		var row: Dictionary = row_v
		if String(row.get("trace", "")) == "beaten":
			journal = String(row.get("text", ""))
	print("    fell at %.1f s; woke: outcome %s, text '%s'; the toasts that told it: %s; journal '%s'" % [fell_at, String(outcome), String(woke.get("text", "")), str(told), journal])
	_ok("STORY", "one toast tells the fall: who did it, then what came of it (%s)" % String(outcome),
		told.size() == 1 and String(told[0]).begins_with(lead) and String(told[0]).ends_with(wake_words), str(told))
	_ok("STORY", "the road's journal entry is the same story", told.size() >= 1 and journal == String(told[0]), "journal '%s'" % journal)
	var standing := _road_men(fids).size()
	_ok("AFTER", "nobody beats him again where he got up: ten seconds standing still cost no health, the toll-takers are gone",
		not woke.is_empty() and low >= hp_w - 0.01 and standing == 0,
		"hp %.0f -> lowest %.0f, %d toll-takers still standing, woke %s" % [hp_w, low, standing, String(woke.get("woke", ""))])


func _is_wake_text(t: String) -> bool:
	for k: Variant in _Defeat.WAKE_TEXT.keys():
		if t.contains(UiPanelModel.shared_strings().tr_key(String(_Defeat.WAKE_TEXT[k]))):
			return true
	return false
