extends SceneTree
## Lane N repair (docs/cloud/n/reach/fix_barrel_dog.md; QA audit 1 items 4 and 3). A player from New Journey (the
## real wizard, LifeJourney.begin) in the walked valley, with real input only: keys through Input.parse_input_event
## (E, Esc), the move key held with the camera turned toward where they go (the controller walks the body), and the
## card's buttons pressed through their pressed signal (LifeJourney.press_card). The test only reads state.
##   BARREL  by the Sunken Flagon the HUD names the barrel and E opens its card (not a night's rest); a set takes an
##           hour of the valley's time and stamina, tips are bounded (a few copper to tips_max_cp, never the 25 at
##           once QA saw), and the same night pays once in total (another act: no money, no time)
##   DOG     Patch the stray hound: taken home by E and the card; a hungry hound eats for copper and grows loyal; fed,
##           it turns the food away: no copper, no loyalty, a toast that says so (QA: 60 -> 70 -> 80 -> 100 at 2 cp
##           a press)
##   AGREE   wherever the HUD shows the family's prompt (the barrel, the dice table, Patch) while a resident is within
##           talk reach, E opens that card and moves no time (QA: the barrel's prompt, E -> a room at the Flagon and
##           13 h of sleep; "[E] Talk to Nell Barrow" opened Patch's card)
##   ERRORS  0 SCRIPT ERROR
## Planted faults each check catches are listed in the note. Exit code = failures.
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_fix_barrel_dog.gd

const LJ := preload("res://tests/life/life_journey.gd")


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
var j: Dictionary = {}
var v: LivingValley = null
var vf: ValleyFamily = null
var slot := 0
var trap := ErrorTrap.new()
var how := {"keys": 0, "step": 0}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


# ------------------------------------------------------------------ eyes (after QA's qa_play_lib.gd)

func frames(n: int) -> void:
	for _i in n:
		await process_frame


func phys(n: int) -> void:
	for _i in n:
		await physics_frame


## The minute the player sees: the Chronicle's tick refined by the sky clock's hour (QA's tick()).
func tick() -> int:
	var c := int(v.session._current_chronicle_tick())
	var rig: Variant = v.get(&"atmosphere_rig")
	if rig == null:
		return c
	var d := posmod(int(float(rig.call(&"get_hour")) * 60.0) - posmod(c, 1440), 1440)
	if d > 720:
		d -= 1440
	return c + d


func clock_str() -> String:
	var m := posmod(tick(), 1440)
	return "%02d:%02d" % [int(m / 60), m % 60]


func purse() -> int:
	return int(v.session.surfaces.coin_of(slot))


## The HUD's prompt as given to it (its panel's visibility is the HUD's own refresh, not read here).
func hud_prompt() -> String:
	return v.hud.prompt_text() if v.hud != null else ""


func last_toast() -> String:
	var lbl: Label = v.hud.get(&"_status_toast_lbl") if v.hud != null else null
	return lbl.text if lbl != null else ""


func card_title() -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return ""
	return String((card.get(&"_spec") as Dictionary).get("title", ""))


func stamina() -> float:
	return float(v.player_actor.vitals.stamina) if v.player_actor.vitals != null else -1.0


func hound() -> Dictionary:
	return vf.pets(slot).get("hound", {}) as Dictionary


# ------------------------------------------------------------------ hands (after QA's qa_play_lib.gd)

## One press and release of a physical key through the whole viewport.
func key(kc: Key, hold_frames := 1) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await frames(hold_frames if pressed else 2)


## The camera turned toward `to` (the mouse's job) and the body's facing with it.
func look_at(to: Vector3) -> void:
	var p := v.player_actor.global_position
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


## Walks toward `to` with the move key held and the camera turned toward it each frame; returns the distance left.
func walk_keys(to: Vector3, stop := 1.0, max_s := 40.0) -> float:
	var start := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	var left := 999.0
	var best := INF
	var best_frame := 0
	var nframe := 0
	while true:
		var p := v.player_actor.global_position
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop or Time.get_ticks_msec() - start > int(max_s * 1000.0) or v._is_any_modal_open():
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


## Walks by keys, sidestepping where stuck (QA's seek); where the keys still cannot get there, LifeJourney's stepping
## carries the body the rest at walking pace (logged as "step").
func go(to: Vector3, stop := 1.0) -> String:
	var left := await walk_keys(to, stop)
	var tries := 0
	while left > stop and tries < 4:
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


func press_card(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await frames(4)
	return ok


func close_all() -> void:
	for _i in 4:
		if not v._is_any_modal_open() and card_title() == "":
			return
		await key(KEY_ESCAPE)
		await frames(2)
	if v.pause_menu != null and v.pause_menu.visible:
		await key(KEY_ESCAPE)


# ------------------------------------------------------------------ the run

func _run() -> void:
	print("== lane N repair: the performer's barrel, Patch the hound, E does what the prompt says ==")
	j = await LJ.begin(self, "n_fix_bd")
	v = j.get("v")
	_ok("BOOT", "New Journey through the wizard reaches the walked valley", bool(j.get("ok", false)) and v != null, String(j.get("error", "")))
	if v == null or not bool(j.get("ok", false)):
		quit(1)
		return
	slot = v.local_slot
	vf = ValleyFamily.of(v)
	await frames(90)
	print("  start %s purse %d at (%.0f, %.0f)" % [clock_str(), purse(), v.player_actor.global_position.x, v.player_actor.global_position.z])
	print("  places: barrel %s table %s hound %s cat %s door %s" % [str(vf.stage_pos.round()), str(vf.table_pos.round()), str((vf.stray_pos.get("hound", Vector3.ZERO) as Vector3).round()),
		str((vf.stray_pos.get("cat", Vector3.ZERO) as Vector3).round()), str((FlagonDoor.of(v).entry().get("door", Vector3.ZERO) as Vector3).round())])
	if FlagonDoor.of(v).first_visit():        # until Marta has greeted him the hall offers him one new thing and no more (first_hour.json one_before_welcome)
		await LJ.meet_marta(self, v)
	await _gate_barrel()
	await _gate_dog()
	await _gate_agree()
	_ok("ERRORS", "0 SCRIPT ERROR in the run", trap.count == 0, str(trap.lines))
	print("  reached by keys %d times, by stepping %d" % [how["keys"], how["step"]])
	await LJ.finish(self, j)
	print("== %d passed, %d failed ==" % [_passed, _failed])
	quit(_failed)


# ------------------------------------------------------------------ BARREL

func _gate_barrel() -> void:
	var sp := vf.stage_pos
	var via := await go(sp, 1.0)
	look_at(sp)
	await phys(4)
	await frames(2)
	var pr := hud_prompt()
	_ok("BARREL", "walking up (%s), the HUD names the barrel" % via, pr.contains(ValleyFamily.word("prompt_stage")), "HUD '%s' at %s" % [pr, clock_str()])
	var t0 := tick()
	await key(KEY_E)
	await frames(6)
	_ok("BARREL", "E opens the barrel's card and no time passes (no room, no sleep)", card_title() == ValleyFamily.word("stage_title") and tick() - t0 < 30,
		"card '%s' clock +%d min" % [card_title(), tick() - t0])
	if card_title() != ValleyFamily.word("stage_title"):
		await close_all()
		return
	var crowd := vf.crowd_size(slot)
	var cap: int = int(vf.call(&"tip_cap", slot, crowd)) if vf.has_method(&"tip_cap") else 0
	var c0 := purse()
	var s0 := stamina()
	var t1 := tick()
	var ok := await press_card("act:lute")
	await frames(6)
	# QA audit 2: from the card the hour now plays out over a few real seconds (ValleyFamily.start_set); wait for it.
	for _f in 900:
		if not vf.set_playing():
			break
		await physics_frame
	await frames(4)
	var tips := purse() - c0
	var mins := tick() - t1
	var stg := ValleyFamily.sec("stage")
	print("    set: crowd %d, tips %d (cap %d), clock +%d min, stamina %.0f -> %.0f, toast '%s'" % [crowd, tips, cap, mins, s0, stamina(), last_toast().replace("\n", " / ")])
	_ok("BARREL", "the set is played out: an hour on the valley's clock", ok and mins >= int(stg.get("minutes", 60)) - 5, "clock +%d min" % mins)
	_ok("BARREL", "it costs stamina", s0 - stamina() >= float(stg.get("stamina", 15)) * 0.5, "%.0f -> %.0f" % [s0, stamina()])
	var tmax := int(stg.get("tips_max_cp", 14))
	_ok("BARREL", "tips are bounded by skill and crowd (a few copper, at most %d)" % tmax, tips >= 1 and tips <= tmax and (cap == 0 or tips <= cap),
		"tips %d cap %d crowd %d" % [tips, cap, crowd])
	var c1 := purse()
	var t2 := tick()
	var ok2 := await press_card("act:ballad")
	await frames(6)
	_ok("BARREL", "another act the same night pays nothing and takes no time", purse() == c1 and tick() - t2 < 10,
		"pressed=%s purse %+d clock +%d" % [str(ok2), purse() - c1, tick() - t2])
	await close_all()


# ------------------------------------------------------------------ DOG

## Gets to the hound that follows and presses E on him. At heel he keeps follow_m ahead of the player, out of reach
## (and faster than a sprint), so the player turns the camera round: Patch trots past to the new "ahead" and is in
## reach on the way; the moment the HUD says "See to Patch", E. True when his card opened.
func _press_on_hound() -> bool:
	for _try in 8:
		var me := v.player_actor.global_position
		var hp := vf.pet_world_pos(slot, "hound")
		var away := Vector3(me.x - hp.x, 0, me.z - hp.z)
		away = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)
		look_at(me + away * 4.0)
		var seen := false
		for _f in 90:
			await process_frame
			await physics_frame
			if hud_prompt().contains(ValleyFamily.word("prompt_pet") % "Patch"):
				seen = true
				break
		if seen:
			print("    Patch: HUD '%s' at %.1f m (try %d); E" % [hud_prompt(), vf.pet_world_pos(slot, "hound").distance_to(v.player_actor.global_position), _try + 1])
			await key(KEY_E)
			await frames(6)
			if card_title() == "Patch":
				return true
			await close_all()
		await phys(30)
	return false


func _gate_dog() -> void:
	var at: Vector3 = vf.stray_pos.get("hound", Vector3.ZERO)
	var via := await go(at, 1.0)
	look_at(at)
	await phys(4)
	await frames(2)
	_ok("DOG", "walking up (%s), the HUD offers to kneel by the stray hound" % via, hud_prompt().contains("stray hound"), "HUD '%s'" % hud_prompt())
	await key(KEY_E)
	await frames(6)
	_ok("DOG", "E opens the stray's card", card_title() == "Patch", card_title())
	await press_card("adopt")
	await frames(6)
	_ok("DOG", "Patch is taken home", not hound().is_empty())
	if hound().is_empty():
		return
	await close_all()
	var reached := await _press_on_hound()
	_ok("DOG", "walking at Patch, the HUD says to see to him and E opens his card", reached, "HUD '%s' card '%s'" % [hud_prompt(), card_title()])
	if not reached:
		return
	var h0 := float(hound().get("hunger", 0.0))
	var l0 := float(hound().get("loyalty", 0.0))
	var c0 := purse()
	await press_card("feed")
	await frames(4)
	var cost := int(ValleyFamily.sec("pets").get("feed_cost_cp", 2))
	print("    fed hungry: hunger %.0f -> %.0f, loyalty %.0f -> %.0f, purse %+d" % [h0, float(hound().get("hunger", 0.0)), l0, float(hound().get("loyalty", 0.0)), purse() - c0])
	_ok("DOG", "a hungry hound eats for copper and grows loyal", h0 >= float(ValleyFamily.sec("pets").get("hungry_at", 10.0)) and purse() == c0 - cost
		and float(hound().get("loyalty", 0.0)) > l0, "hunger %.0f purse %+d" % [h0, purse() - c0])
	for n in 2:
		var l1 := float(hound().get("loyalty", 0.0))
		var c1 := purse()
		await press_card("feed")
		await frames(4)
		var lt := last_toast()
		print("    fed again (%d): hunger %.0f, loyalty %.0f -> %.0f, purse %+d, toast '%s'" % [n + 1, float(hound().get("hunger", 0.0)), l1, float(hound().get("loyalty", 0.0)), purse() - c1, lt.replace("\n", " / ")])
		_ok("DOG", "fed, Patch turns the food away (%d): no copper, no loyalty" % (n + 1), purse() == c1 and is_equal_approx(float(hound().get("loyalty", 0.0)), l1),
			"loyalty %.0f -> %.0f purse %+d" % [l1, float(hound().get("loyalty", 0.0)), purse() - c1])
		_ok("DOG", "the newest toast says he is not hungry (%d)" % (n + 1), lt.split("\n")[0].contains("not hungry"), lt.replace("\n", " / "))
	await close_all()


# ------------------------------------------------------------------ AGREE

## Walks up to `at` by keys from `back_m` away and presses E on the first physics frame the body is within `reach_m`
## (a player who runs up and hits the key as they arrive). Returns {shown, card, mins}: the HUD's prompt at the press,
## the card that opened ("" none) and the minutes the press moved the clock.
func _arrive_and_press(at: Vector3, reach_m: float, back_m := 6.0) -> Dictionary:
	var p := v.player_actor.global_position
	var away := Vector2(p.x - at.x, p.z - at.z)
	away = away.normalized() if away.length() > 0.1 else Vector2(1, 0)
	await go(at + Vector3(away.x, 0, away.y) * back_m, 0.8)
	await phys(10)
	Input.action_press(&"move_forward")
	var arrived := false
	for _f in 300:
		look_at(at)
		await physics_frame
		var q := v.player_actor.global_position
		if Vector2(q.x - at.x, q.z - at.z).length() <= reach_m - 0.1:
			arrived = true
			break
	Input.action_release(&"move_forward")
	# What the player reads when the key goes down: the HUD as last drawn (a whole frame after arriving).
	await process_frame
	await physics_frame
	var shown := hud_prompt()
	var t0 := tick()
	await key(KEY_E)
	await frames(6)
	var out := {"shown": shown, "card": card_title(), "mins": tick() - t0, "arrived": arrived}
	await close_all()
	await phys(4)
	return out


## E does what the prompt says: wherever the player arrives at one of the family's things and presses at once, the
## card that opens is the one the HUD named, and nothing else happens (no room, no sleep).
func _gate_agree() -> void:
	var stg := ValleyFamily.sec("stage")
	var tbl := ValleyFamily.sec("table")
	var cat_at: Vector3 = vf.stray_pos.get("cat", Vector3.ZERO)
	var spots: Array = [
		["the barrel", vf.stage_pos, float(stg.get("reach_m", 1.6)), ValleyFamily.word("prompt_stage"), ValleyFamily.word("stage_title")],
		["the dice table", vf.table_pos, float(tbl.get("reach_m", 1.6)), ValleyFamily.word("prompt_table"), ValleyFamily.word("table_title")],
		["the stray cat", cat_at, float(ValleyFamily.sec("pets").get("reach_m", 1.8)), "stray cat", "Sooty"],
	]
	for round_i in 2:
		for sp: Array in spots:
			var back := 5.0 + float(round_i) * 2.0
			if FlagonDoor.of(v).own_hall():              # the barrel and the dice stand in the taproom: he comes from the door, not through its walls
				var e := FlagonDoor.of(v).entry()
				var inside: bool = sp[0] != "the stray cat"
				await LJ.walk_to(self, v, (e["door"] as Vector3) + (e["out_dir"] as Vector3) * (-1.6 if inside else 3.0), 0.0)
				back = 2.6 if inside else back
			var r := await _arrive_and_press(sp[1], float(sp[2]), back)
			var want := _card_for_prompt(String(r["shown"]))
			print("    arrive at %s (%d): HUD '%s' -> card '%s' (the HUD named '%s') clock +%d" % [sp[0], round_i + 1, r["shown"], r["card"], want, int(r["mins"])])
			_ok("AGREE", "arriving at %s and pressing E at once (%d): the card is the one the HUD named, no time passes" % [sp[0], round_i + 1],
				(bool(r["arrived"]) or want == "") and String(r["shown"]) != "" and int(r["mins"]) < 30
					and (String(r["card"]) == want if want != "" else not _family_titles().has(String(r["card"]))),
				"HUD '%s' card '%s' clock +%d%s" % [r["shown"], r["card"], int(r["mins"]), "" if bool(r["arrived"]) else ", and somebody stood in his way"])


## The family card a family prompt names ("" for any other prompt: then no family card may open).
func _card_for_prompt(shown: String) -> String:
	if shown.contains(ValleyFamily.word("prompt_stage")):
		return ValleyFamily.word("stage_title")
	if shown.contains(ValleyFamily.word("prompt_table")):
		return ValleyFamily.word("table_title")
	for sd_v: Variant in (ValleyFamily.sec("pets").get("strays", []) as Array):
		var sd := sd_v as Dictionary
		if shown.contains(ValleyFamily.word("prompt_stray") % String(sd.get("label", ""))) or shown.contains(ValleyFamily.word("prompt_pet") % String(sd.get("name", ""))):
			return String(sd.get("name", ""))
	return ""


func _family_titles() -> Array:
	var out: Array = [ValleyFamily.word("stage_title"), ValleyFamily.word("table_title")]
	for sd_v: Variant in (ValleyFamily.sec("pets").get("strays", []) as Array):
		out.append(String((sd_v as Dictionary).get("name", "")))
	return out
