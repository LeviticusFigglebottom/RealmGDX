extends SceneTree
## Cloud X repair (QA audit 1, round 2 new findings 2, 3 and 10; the defeat's share of #8): a defeat is played as QA's
## fighter and chaos-maker played it (tests/qa/qa_play_fighter2.gd, qa_play_chaos2.gd on the QA branches): New
## Journey, walk by keys to a fight, stand still among the foes and let them down the player (no god-mode calls).
##   DF0  New Journey boots the valley
##   bandits' camp (Watchtower Crag, the fighter's lookout and the chaos-maker's camp):
##   DF1  the bandits down him (by their own blows, standing still among them)
##   DF2  the defeat gives one of the promised consequences (robbed, in debt, captured, rescued), told in the toast
##   DF3  ... readable in state: the purse paid what the plan took (robbed / debt / ransom), or he woke in town
##   DF4  he wakes clear of those foes: no live foe within SAFE_M, out of the camp's leash
##   DF5  he wakes on his feet with enough health (>= 25 %) and a real grace (>= 5 s, was 1 s)
##   DF6  one defeat is one consequence: 25 s later no second defeat, the camp has stood down
##   DF6b his own blow ends the grace: he does not fight untouchable
##   DF7  the clock and the sky agree after the lost hours (lane N's one clock path; SKIP until it is merged)
##   DF8  PLANTED FAULT: the DF4 check rejects the spot where he fell (it would catch a wake among the foes)
##   wolf den (the deepwood pack):
##   DW7  by day the pack leaves him alone; DW0 the time is passed to nine in the evening and it hunts
##   DW1  the wolves down him; DW2 a promised consequence, read within 20 s of the wake; DW3 clear of the pack; DW4 hp and grace; DW5 no second
##   defeat
##   barrow (Hollowbone, E at the stair):
##   DB1  downed below ground he is carried up the stair, not left among the barrow's foes (SKIP when the barrow's
##        foes do not reach him in the time, as in QA's run 2; then DB2 downs him by code, as
##        test_config_live_defeat does, and checks the same wake: labelled "code", not player reach)
##   permadeath (#10, a second New Journey with "Ironman saves" on):
##   PD1  the hint's words match what the code does: single save, no quicksaves (F5 refused), and a defeat without an
##        heir is the journey's end (test_life_permadeath plays it out)
##   DF9  zero script errors and zero orphan nodes (checked last)
##   godot --headless --path game --script res://tests/life/test_fix_defeat.gd
##
## Walking: the W key held with the camera turned toward the goal (QA's walk_keys, copied from
## tests/qa/qa_play_lib.gd on claude/cloud-qa-play1); where the body sticks LifeJourney's step walk carries it the
## rest and the log says "step".

const LJ := preload("res://tests/life/life_journey.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ZJ := preload("res://tests/z/z_journey.gd")
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const _Defeat := preload("res://scenes/valley/valley_defeat.gd")
const _Config := preload("res://scenes/menu/schema_config.gd")

const LOOKOUT := Vector3(-66, 0, 150)       # QA fighter2's bandit lookout
const CAMP := Vector3(-42, 0, 172)          # the crag camp's centre (QA chaos2: "the bandits' camp (-42, 172)")
const WOLF_DEN := Vector3(108, 0, 136)      # the deepwood pack's home
const SAFE_M := 30.0                        # no live foe this close on waking
const PROMISED := ["robbed", "debt", "captured", "rescued"]

var checks := 0
var fails := 0
var _log: Logger = null
var v: LivingValley = null
var how := {"keys": 0, "step": 0}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	return ok


func _skip(id: String, what: String, detail := "") -> void:
	print("SKIP %s %s%s" % [id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _idle(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


# ------------------------------------------------------------------ eyes

func chron() -> int:
	return int(v.session.chronicle.call(&"get_tick"))


func sky_min() -> int:
	var rig: Variant = v.get(&"atmosphere_rig")
	return int(float(rig.call(&"get_hour")) * 60.0) if rig != null else -1


func purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func seq() -> int:
	return int(v.get(&"_defeat_seq"))


func downed() -> bool:
	return v.player_actor.is_down()


func toast() -> String:
	var lbl: Label = v.hud.get(&"_status_toast_lbl") if v.hud != null else null
	return lbl.text if lbl != null else ""


## Live foes in sight (the lock-on list: the camp, the pack, the barrow's), as QA's nearest_foe read them.
func foes() -> Array:
	var out: Array = []
	for r: Variant in v._lock_on_candidates(v.local_slot):
		if r is Dictionary and (r as Dictionary).get("pos") is Vector3 and bool((r as Dictionary).get("valid", true)):
			out.append(r)
	return out


func nearest_foe_m(at: Vector3) -> float:
	var best := INF
	for r: Dictionary in foes():
		best = minf(best, Vector2((r["pos"] as Vector3).x - at.x, (r["pos"] as Vector3).z - at.z).length())
	return best


## The DF4 predicate: a spot is clear when no live foe stands within SAFE_M of it.
func clear_of_foes(at: Vector3) -> bool:
	return nearest_foe_m(at) >= SAFE_M


## Where one goes down. It was a fixed point of the green, (12, 0, 16), where the stair once was: since the barrow has its arch
## on the hill E did nothing there, DB1 was SKIPPED and this test green without ever having been below (V85).
func barrow_at() -> Vector3:
	return v.world.barrow_way_up()["pos"]


func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ------------------------------------------------------------------ hands (QA's, tests/qa/qa_play_lib.gd)

func key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


func look_at(to: Vector3) -> void:
	var p := v.player_actor.global_position
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


## W held with the camera turned toward `to`; gives up when stuck or after max_s. Returns the distance still to go.
func walk_keys(to: Vector3, stop := 1.5, max_s := 60.0, sprint := true) -> float:
	var start := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	if sprint:
		Input.action_press(&"sprint")
	var left := 999.0
	var best := INF
	var best_frame := 0
	var nframe := 0
	while true:
		var p := v.player_actor.global_position
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop or Time.get_ticks_msec() - start > int(max_s * 1000.0) or v._is_any_modal_open() or downed():
			break
		look_at(to)
		await physics_frame
		nframe += 1
		if left < best - 0.5:
			best = left
			best_frame = nframe
		elif nframe - best_frame > 240:
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await _frames(2)
	how["keys"] += 1
	return left


func go(to: Vector3, stop := 2.0) -> String:
	var left := await walk_keys(to, stop, 90.0)
	if left <= stop + 0.5 or downed():
		return "keys"
	await LJ.walk_to(self, v, to, stop)
	how["step"] += 1
	await _frames(2)
	return "keys+step(stuck %.0f m short)" % left


## Stands among the foes near `at` (walking up to the nearest by keys when it is further than 3 m) until downed.
func stand_until_down(max_s := 150.0) -> bool:
	var t0 := Engine.get_physics_frames()             # the game's own seconds: on a loaded machine fewer of them fit into a real one
	while Engine.get_physics_frames() - t0 < int(max_s * float(Engine.physics_ticks_per_second)) and not downed():
		var best := {}
		var bd := 60.0
		for r: Dictionary in foes():
			var d := v.player_actor.global_position.distance_to(r["pos"])
			if d < bd:
				bd = d
				best = r
		if not best.is_empty() and bd > 3.0:
			await walk_keys(best["pos"], 2.5, 5.0, false)
		else:
			await _idle(1.0)
	return downed()


## The pack as it stands, for a red row: does it start on anybody at this hour, where is it, how is he.
func _pack_now() -> String:
	var enc := v.combat_encounters
	var rows := enc._wolves.map(func(w: Dictionary) -> String: return "%s %s%s %.0f m" % [w["state"], "aggro " if bool(w["aggro"]) else "", w.get("wary", ""), v.player_actor.global_position.distance_to(w["pos"])])
	return "seq %d, minute %d of the day, wary %s, lies low %s, hp %.0f, grace %.1f, he %.0f m from the den, wolves %s" % [seq(), posmod(chron(), 1440), enc.wolves_wary, enc.wolves_lie_low,
		v.player_actor.hp, v._revive_grace_t, flat(v.player_actor.global_position, WOLF_DEN), rows]


## From the fall to the wake: what he had when he fell, then the wake's facts. {} when no wake came.
func fall_and_wake(tag: String) -> Dictionary:
	var fell := {"pos": v.player_actor.global_position, "purse": purse(), "chron": chron(), "sky": sky_min(),
		"seq": seq(), "near_foe": nearest_foe_m(v.player_actor.global_position), "dungeon": v._in_dungeon,
		"clear_at_fall": clear_of_foes(v.player_actor.global_position)}
	var waited := 0
	v.last_defeat = {}
	while waited < 600 and (v.last_defeat.is_empty() or downed()):
		await _frames(1)
		waited += 1
	await _frames(2)
	if v.last_defeat.is_empty():
		return {}
	var a := v.player_actor
	var w := {"fell": fell, "plan": v.last_defeat.duplicate(), "pos": a.global_position, "purse": purse(), "chron": chron(),
		"sky": sky_min(), "hp_frac": a.hp / maxf(1.0, float(a.vitals.max_hp)), "grace": float(v.get(&"_revive_grace_t")),
		"toast": toast(), "near_foe": nearest_foe_m(a.global_position), "seq": seq(), "dungeon": v._in_dungeon,
		"downed": downed(), "camp_m": flat(a.global_position, CAMP), "den_m": flat(a.global_position, WOLF_DEN)}
	print("    [%s] fell at (%.0f,%.0f) purse %d sky %d chron %d | woke %s at (%.0f,%.0f) purse %d sky %d chron %d hp %.2f grace %.1f near foe %.1f m | toast '%s'" % [
		tag, fell.pos.x, fell.pos.z, fell.purse, fell.sky, posmod(fell.chron, 1440), str(w.plan).left(220), w.pos.x, w.pos.z,
		w.purse, w.sky, posmod(w.chron, 1440), w.hp_frac, w.grace, w.near_foe, w.toast.replace("\n", " / ").left(200)])
	# Another line may come up as he wakes (by night a door is barred behind him): then his own stands next, and he reads it.
	var says := String((w.plan as Dictionary).get("text", ""))
	for i in 40:
		if says == "" or String(w.toast).contains(says):
			break
		await _idle(0.5)
		if not String(w.toast).contains(toast()):
			w.toast = "%s\n%s" % [w.toast, toast()]
			print("    [%s] then he reads '%s'" % [tag, toast().replace("\n", " / ").left(200)])
	return w


func promised(w: Dictionary) -> bool:
	var o := String((w["plan"] as Dictionary).get("outcome", ""))
	if bool((w["plan"] as Dictionary).get("held", false)):      # G106: tied up in their camp (test_life_captive)
		return String(w["toast"]).contains(String((w["plan"] as Dictionary)["text"]))
	return o in PROMISED and String(w["toast"]).contains(UiPanelModel.shared_strings().tr_key(String(_Defeat.WAKE_TEXT.get(StringName(o), "?"))))


## The consequence is in the state: the purse paid what the plan took, or (rescued, patched up) he woke in town.
func readable(w: Dictionary) -> bool:
	var plan: Dictionary = w["plan"]
	var o := String(plan.get("outcome", ""))
	var taken := int(plan.get("coin_taken", 0))
	var paid := int((w["fell"] as Dictionary)["purse"]) - int(w["purse"])
	if o in ["robbed", "captured", "debt"] and int((w["fell"] as Dictionary)["purse"]) > 0:
		return taken > 0 and paid == taken
	if o in ["rescued", "debt"]:
		return String(plan.get("woke", "")) in ["town", "barrow_stair"]
	return paid == taken


func no_second_defeat(w: Dictionary, sec := 25.0) -> Dictionary:
	var s0 := int(w["seq"])
	var hp0 := v.player_actor.hp
	var lowest := hp0
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		lowest = minf(lowest, v.player_actor.hp)
	return {"ok": seq() == s0 and not downed(), "seq": seq() - s0, "hp0": hp0, "lowest": lowest,
		"fighting": v.combat_encounters.is_player_in_combat(v.local_slot) if v.combat_encounters != null else false}


## DF7: the sky and the Chronicle agree after the lost hours: the sky moved by the hours, and the two stand within
## one Chronicle step. Lane N owns the one clock path (ValleyOrientation.pass_minutes); until it is in the tree the
## numbers are printed and the check is skipped.
func clock_check(id: String, w: Dictionary) -> void:
	var hours := int((w["plan"] as Dictionary).get("hours", 0))
	var sky_moved := posmod(int(w["sky"]) - int((w["fell"] as Dictionary)["sky"]), 1440)
	var apart := posmod(int(w["sky"]) - posmod(int(w["chron"]), 1440), 1440)
	if apart > 720:
		apart = 1440 - apart
	var ok := hours <= 0 or (absi(sky_moved - hours * 60) <= 20 and apart <= 60)
	var detail := "hours %d: sky moved %d min, Chronicle moved %d min, sky and Chronicle %d min apart" % [hours, sky_moved,
		int(w["chron"]) - int((w["fell"] as Dictionary)["chron"]), apart]
	var src := FileAccess.get_file_as_string("res://scenes/valley/valley_orientation.gd")
	if src.contains("static func pass_minutes"):
		_gate(id, ok, "the clock and the sky agree after the defeat's lost hours", detail)
	else:
		_skip(id, "the clock and the sky agree after the defeat's lost hours (lane N's clock path not in this tree)", detail + (" (would PASS)" if ok else " (would FAIL)"))


# ------------------------------------------------------------------ the run

func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "fix_defeat")
	v = j.get("v")
	if not _gate("DF0", bool(j.get("ok", false)) and v.player_actor != null, "New Journey boots the valley", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	await _frames(60)

	# ---- the bandits' camp ----
	var via := await go(LOOKOUT, 3.0)
	via += " / " + await go(CAMP, 6.0)
	print("    walked to the bandits' camp by %s; foes in sight %d, nearest %.1f m" % [via, foes().size(), nearest_foe_m(v.player_actor.global_position)])
	var down := await stand_until_down()
	if not _gate("DF1", down, "the camp's bandits down him (standing still among them)", "seq %d" % seq()):
		await _end(j, base_orphans)
		return
	var w := await fall_and_wake("camp")
	_gate("DF2", not w.is_empty() and promised(w), "a promised consequence, told in words",
		"%s | toast '%s'" % [str(w.get("plan", {})).left(160), String(w.get("toast", "")).replace("\n", " / ")])
	if w.is_empty():
		await _end(j, base_orphans)
		return
	_gate("DF3", readable(w), "the consequence is readable in state (purse paid, or woke in town)",
		"purse %d -> %d, taken %d, woke %s" % [int(w.fell.purse), int(w.purse), int(w.plan.get("coin_taken", 0)), String(w.plan.get("woke", "?"))])
	_gate("DF4", float(w.near_foe) >= SAFE_M and float(w.camp_m) >= 40.0, "he wakes clear of the foes that downed him",
		"nearest live foe %.1f m (fell %.1f m from one), %.0f m from the camp" % [float(w.near_foe), float(w.fell.near_foe), float(w.camp_m)])
	_gate("DF5", not bool(w.downed) and float(w.hp_frac) >= 0.25 and float(w.grace) >= 5.0, "on his feet, enough health, a real grace",
		"hp %.0f%%, grace %.1f s" % [float(w.hp_frac) * 100.0, float(w.grace)])
	_gate("DF8", not bool(w.fell.clear_at_fall), "PLANTED FAULT: the wake check rejects the spot where he fell",
		"a foe %.1f m from it" % float(w.fell.near_foe))
	var ns := await no_second_defeat(w)
	_gate("DF6", bool(ns.ok) and not bool(ns.fighting), "one defeat, one consequence: no second defeat, the camp stood down",
		"defeats +%d, hp %.0f lowest %.0f, still fighting %s" % [int(ns.seq), float(ns.hp0), float(ns.lowest), str(ns.fighting)])
	# DF6b: the grace is for getting away. Whoever strikes gives it up; standing still keeps it (the plant).
	v._revive_grace_t = 8.0
	await _frames(4)
	var kept := v._revive_grace_t
	var struck := v.player_actor.fsm.begin_attack(&"right")
	await _frames(3)
	_gate("DF6b", struck and kept > 7.0 and v._revive_grace_t <= 0.0, "his own blow ends the grace, nothing else does",
		"struck %s, standing still %.1f s, after the blow %.1f s" % [struck, kept, v._revive_grace_t])
	# DF6c: with a foe at him he reads that he is let be, and the end of it.
	var stood := v.player_actor.global_position
	for f: Dictionary in v.combat_encounters._fighters:
		if String(f.kind) == "bandit" and bool(f.alive):
			var p: Vector3 = (f.pos as Vector3) + Vector3(5.0, 0.0, 0.0)
			p.y = float(v.world.ground_y_at(p.x, p.z)) + 0.1
			v.world.teleport_player(v.player_actor, p)
			f["aggro"] = true
			break
	await _idle(1.0)
	v._revive_grace_t = 8.0
	var hp0 := v.player_actor.hp
	var told := false
	var over := false
	for _i in 180:
		await _frames(1)
		told = told or toast().contains(ScreenWords.w("valley.living.they_let_you_be"))
	var unhurt := v.player_actor.hp >= hp0
	v.player_actor.fsm.begin_attack(&"right")
	for _i in 180:
		await _frames(1)
		over = over or toast().contains(ScreenWords.w("valley.living.the_grace_is_over"))
	_gate("DF6c", told and over and unhurt, "with a foe at him he reads that he is let be, and when it is over", "told %s, unhurt %s, its end told %s" % [told, unhurt, over])
	v._foes_stand_down()
	v.world.teleport_player(v.player_actor, stood)
	v._revive_grace_t = 8.0
	await _idle(1.0)
	clock_check("DF7", w)

	# ---- the wolf den ----
	via = await go(WOLF_DEN, 4.0)
	print("    walked to the wolf den by %s; foes in sight %d" % [via, foes().size()])
	# By day a wood's pack starts on nobody, from dusk it hunts (ValleyPlaces.pack_rests). He comes here at six in the
	# evening: 150 s from there ended about when the hunt began, so the row was green or red by a few minutes' walk.
	# The day is a row of its own now, and the night is waited for by the game's own way of passing time.
	var well := v.player_actor.hp
	var by_day: bool = v.combat_encounters.wolves_wary
	await _idle(20.0)
	_gate("DW7", by_day and v.combat_encounters.wolves_wary and v.player_actor.hp >= well and v.combat_encounters._wolves.all(func(o: Dictionary) -> bool: return not bool(o["aggro"])),
		"by day the pack leaves him alone, 20 s at its den", _pack_now())
	ValleyLawLife.pass_minutes(v, posmod(21 * 60 - chron(), 1440))
	for i in 20:
		if not v.combat_encounters.wolves_wary:
			break
		await _idle(0.5)
	_gate("DW0", posmod(chron(), 1440) >= 21 * 60 and not v.combat_encounters.wolves_wary, "it is night and the pack hunts", _pack_now())
	down = await stand_until_down()
	if _gate("DW1", down, "the pack downs him (standing still at the den)", _pack_now()):
		w = await fall_and_wake("den")
		_gate("DW2", not w.is_empty() and promised(w) and readable(w), "a promised consequence, told and readable",
			"%s | purse %d -> %d" % [str(w.get("plan", {})).left(160), int(w.get("fell", {}).get("purse", -1)), int(w.get("purse", -1))])
		if not w.is_empty():
			_gate("DW3", float(w.near_foe) >= SAFE_M and float(w.den_m) >= 35.0, "he wakes clear of the pack",
				"nearest live foe %.1f m, %.0f m from the den" % [float(w.near_foe), float(w.den_m)])
			_gate("DW4", not bool(w.downed) and float(w.hp_frac) >= 0.25 and float(w.grace) >= 5.0, "on his feet, enough health, a real grace",
				"hp %.0f%%, grace %.1f s" % [float(w.hp_frac) * 100.0, float(w.grace)])
			ns = await no_second_defeat(w)
			_gate("DW5", bool(ns.ok), "no second defeat", "defeats +%d, lowest hp %.0f" % [int(ns.seq), float(ns.lowest)])
			clock_check("DW6", w)

	# ---- the barrow ----
	via = await go(barrow_at(), 1.0)
	await key(KEY_E)
	await _frames(30)
	if not v._in_dungeon:
		_gate("DB1", false, "downed below ground he is carried up the stair", "E at the stair did not take him down (via %s, prompt '%s')" % [via, v.interact_prompt()])
	else:
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 120000 and not downed() and v._in_dungeon:
			var near := {}
			var bd := 80.0
			for r: Dictionary in foes():
				var d := v.player_actor.global_position.distance_to(r["pos"])
				if d < bd:
					bd = d
					near = r
			if not near.is_empty() and bd > 2.5:
				await walk_keys(near["pos"], 2.0, 8.0, false)
			else:
				await _idle(1.5)
		if downed():
			w = await fall_and_wake("barrow")
			var ns_b := await no_second_defeat(w, 15.0) if not w.is_empty() else {"ok": false, "seq": -1, "lowest": 0.0}
			_gate("DB1", not w.is_empty() and not bool(w.dungeon) and String(w.plan.get("woke", "")) == "barrow_stair" and promised(w) \
					and float(w.grace) >= 5.0 and bool(ns_b.ok), "downed below ground he is carried up the stair, once",
				"in dungeon %s, woke %s, defeats after +%d, lowest hp %.0f" % [str(w.get("dungeon", "?")), String(w.get("plan", {}).get("woke", "?")), int(ns_b.seq), float(ns_b.lowest)])
		else:
			_skip("DB1", "downed below ground he is carried up the stair", "the barrow's foes did not reach him in 120 s (QA round 2 R5)")
			if v._in_dungeon:
				# Not player reach (labelled "code"): the down itself as test_config_live_defeat makes it, so the
				# below-ground wake path still runs when the barrow's foes stay behind their walls.
				v.player_actor._down()
				await _frames(3)
				w = await fall_and_wake("barrow, code down")
				_gate("DB2", not w.is_empty() and not bool(w.dungeon) and String(w.plan.get("woke", "")) == "barrow_stair" and float(w.grace) >= 5.0,
					"(code down) below ground he wakes up the stair, out of the barrow",
					"in dungeon %s, woke %s" % [str(w.get("dungeon", "?")), String(w.get("plan", {}).get("woke", "?"))])
	await LJ.finish(self, j)
	v = null
	await _frames(10)

	# ---- #10 permadeath: the words and the code ----
	var hint := UiPanelModel.shared_strings().tr_key(String(_Config.RULE_DOCS.get("combat.permadeath", "")))
	var jp: Dictionary = await ZJ.begin(self, "fix_defeat_pd", "old_empire", 11, "market_craft", {"combat.permadeath": true})
	v = jp.get("v")
	if not _gate("PD0", bool(jp.get("ok", false)) and v.session.game_session != null and AutosaveManager.is_ironman_session(v.session.game_session),
			"New Journey with Ironman saves on is an ironman journey", String(jp.get("error", ""))):
		await _end(jp, base_orphans)
		return
	await _frames(60)
	await key(KEY_F5)
	await _frames(10)
	var f5 := toast()
	via = await go(LOOKOUT, 3.0)
	via += " / " + await go(CAMP, 6.0)
	down = await stand_until_down()
	# Changed 2026-12-23 (G107, the spec's "with it on, a death ends the journey"): this fall used to be asked to stay a
	# defeat "until you have an heir". It is a death now; test_life_permadeath plays its end.
	var ended := false
	for _f in 600:
		await _frames(1)
		ended = ValleyJourneysEnd.is_over(v) and ValleyJourneysEnd.of(v).is_card_open()
		if ended:
			break
	var words_ok := hint.contains("single save") and hint.contains("no quicksaves") and hint.contains("heir") \
		and hint.contains("A defeat is your death") and hint.contains("the journey ends there")
	_gate("PD1", words_ok and down and ended and f5.contains("no quick save"), "Ironman saves: the hint says what the code does (single save, no F5, no heir: a defeat is the end)",
		"F5 '%s' | downed %s ended %s | hint '%s'" % [f5.replace("\n", " / ").left(80), str(down), str(ended), hint])
	await _end(jp, base_orphans)


func _end(j: Dictionary, base_orphans: int) -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await LJ.finish(self, j)
	v = null
	await _frames(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _frames(3)
	var errs := int(_log.call(&"error_count"))
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_gate("DF9", errs == 0 and orphans <= 0, "zero script errors and zero orphan nodes", "errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	print("FIX DEFEAT: %d/%d passed (walks: keys %d, step %d)" % [checks - fails, checks, int(how.keys), int(how.step)])
	quit(1 if fails > 0 else 0)
