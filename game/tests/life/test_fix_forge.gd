extends SceneTree
## AUDIT_1 item 4, lane X's share (forge, skills, horse): a shift takes its hours and is worked once a day; the
## destrier is groomed once a day and it takes time; no press-again money, smithing or bond. Driven as QA's fighter
## drove it (docs/cloud/qa/play/PLAY_1.md, fighter F1, 18:25-18:34): New Journey, walk to the smithy's forge (QA
## stood at about (16,0,18); here ValleyWorld.smithy_pos, stood 4.5 m off as SK8 does) with W held and the camera
## turned (the step walk where the body sticks, labelled), E pressed five
## times as real key events through Input.parse_input_event; the Royal Stables' card (re-hosted on the forge's
## farrier anvil, "See the farrier") opened by E and its groom button pressed twice; a night at the Flagon by E; the forge again the next morning.
##   FF1  the first E at the forge pays the wage once (plus the skilled hand's bonus), moves the clock about six
##        hours (the living clock), and teaches one shift of smithing
##   FF2  E pressed four more times that night: no copper, no smithing, no clock; the toast says why and when
##   FF3  the HUD's prompt at the forge says it is worked today and when there is work again
##   FF4  the Royal Stables' groom button: the first press bonds the destrier and takes about an hour
##   FF5  the second press: the button is off and its words say when; a press anyway changes no bond
##   FF6  a night at the Flagon (E at its forecourt), then the forge again: a shift works the next day
##   FF7  planted fault (ValleySkillLessons.planted_off: the bound let through, as before the fix): the same press
##        check FF2 makes reports the extra copper and smithing (the test catches an uncapped shift)
##   FF8  0 SCRIPT ERRORs
## Before the fix (7e1c3003): FF1 fails on the clock (+0-1 min, QA's "clock +0"), FF2 on +26/+27 a press and
## smithing +1.5 a press, FF3 on the plain prompt, FF4 on the clock, FF5 on the second bond (55 -> 67).
## Key presses and the walk follow QA's driver (claude/cloud-qa-play1 game/tests/qa/qa_play_lib.gd: key(),
## walk_keys(), sleep_flagon()), copied in small here.
##
## Run: godot --headless --path game --script res://tests/life/test_fix_forge.gd

const LJ := preload("res://tests/life/life_journey.gd")


class ErrorTrap extends Logger:
	var count := 0
	var lines: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if lines.size() < 20:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(120), rationale.left(120)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var checks := 0
var fails := 0
var v: LivingValley = null
var trap := ErrorTrap.new()
var how := {"keys": 0, "step": 0}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


# ------------------------------------------------------------------ eyes (QA's)

## The minute the player sees: the Chronicle's minute refined by the sky clock's hour (qa_play_lib.tick).
func _tick() -> int:
	var c := int(v.session._current_chronicle_tick())
	var rig: Variant = v.get(&"atmosphere_rig")
	if rig == null:
		return c
	var d := posmod(int(float(rig.call(&"get_hour")) * 60.0) - posmod(c, 1440), 1440)
	if d > 720:
		d -= 1440
	return c + d


func _clock(t: int) -> String:
	var m := posmod(t, 1440)
	return "d%d %02d:%02d" % [t / 1440, m / 60, m % 60]


func _purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func _smithing() -> float:
	return TradeSkills.level_of(ValleyEconomyBinding.of(v).ledger(), v.local_slot, "craft")


func _prompt() -> String:
	return v.hud.prompt_text() if v.hud != null and v.hud.is_prompt_visible() else ""


func _toast() -> String:
	var lbl: Label = v.hud.get(&"_status_toast_lbl")
	return lbl.text if lbl != null else ""


func _bond() -> int:
	var hs := v.activity_stations.horsemanship_sim
	var st := hs.get_slot_state(v.local_slot)
	var mid := int(st.get("active_mount_id", 0))
	var ms: Variant = st.get("mounts", {})
	if ms is Dictionary and (ms as Dictionary).has(mid):
		return int(((ms as Dictionary)[mid] as Dictionary).get("bond_milli", -1))
	return -1


func _card_open() -> bool:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	return card != null and bool(card.call(&"is_open"))


## The groom button on the open card: {found, disabled, hint}.
func _groom_button() -> Dictionary:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return {"found": false, "disabled": true, "hint": ""}
	var spec: Dictionary = card.get(&"_spec")
	var hint := ""
	for c: Variant in (spec.get("choices", []) as Array):
		if c is Dictionary and String((c as Dictionary).get("id", "")) == "groom_destrier":
			hint = String((c as Dictionary).get("hint", ""))
	for i in 12:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == "groom_destrier":
			return {"found": true, "disabled": b.disabled, "hint": hint, "button": b}
	return {"found": false, "disabled": true, "hint": hint}


# ------------------------------------------------------------------ hands (QA's)

## One press and release of a physical key through the whole viewport (qa_play_lib.key).
func _key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(1 if pressed else 2)


func _look_at(to: Vector3) -> void:
	var p := v.player_actor.global_position
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


## W held with the camera turned toward `to` (qa_play_lib.walk_keys); where the body sticks, the step walk (LJ).
func _go(to: Vector3, stop := 1.5) -> String:
	var start := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	var best := INF
	var best_frame := 0
	var n := 0
	var left := 999.0
	while true:
		var p := v.player_actor.global_position
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop or Time.get_ticks_msec() - start > 90000 or v._is_any_modal_open():
			break
		_look_at(to)
		await physics_frame
		n += 1
		if left < best - 0.5:
			best = left
			best_frame = n
		elif n - best_frame > 240:
			break
	Input.action_release(&"move_forward")
	await _frames(2)
	_look_at(to)
	how["keys"] += 1
	if left <= stop + 0.5:
		return "keys"
	await LJ.walk_to(self, v, to, stop)
	how["step"] += 1
	await _frames(2)
	return "keys+step(stuck %.0fm short)" % left


## Esc until nothing is open.
func _close_all() -> void:
	for _i in 6:
		if not v._is_any_modal_open():
			return
		await _key(KEY_ESCAPE)
	if v.pause_menu != null and v.pause_menu.visible:
		await _key(KEY_ESCAPE)


## Steps round `center` (radius `r`, facing it) until the HUD's prompt holds `needle`, as a player steps round a
## resident who stands in front of the work; waits a little and tries again if every spot is taken. Returns the
## prompt found ("" when none).
func _find_prompt(center: Vector3, r: float, needle: String) -> String:
	for _round in 4:
		for k in 16:
			var a := TAU * float(k) / 16.0
			var at := center + Vector3(sin(a), 0.0, cos(a)) * r
			await LJ.walk_to(self, v, at, 0.0)
			_look_at(center)
			await _frames(3)
			if _prompt().contains(needle):
				how["step"] += 1
				return _prompt()
		await _frames(120)
	return ""


## One E at the forge as QA pressed it; {dp, dt, ds, toast, prompt}.
func _forge_press() -> Dictionary:
	var c0 := _tick()
	var p0 := _purse()
	var s0 := _smithing()
	var pr := _prompt()
	await _key(KEY_E)
	await _frames(4)
	var asked := LJ.card_ids(v).has("shift_yes")
	var unasked := _tick() - c0 > 10 or _purse() != p0       # hours or pay before the yes (SP S16)
	LJ.take_shift(v)
	await _frames(20)
	var out := {"asked": asked, "unasked": unasked, "dp": _purse() - p0, "dt": _tick() - c0, "ds": _smithing() - s0, "toast": _toast(), "prompt": pr}
	await _close_all()
	return out


## FF2's check on presses after the first: nothing paid, nothing learnt, no clock, and words that say when.
static func repeat_ok(presses: Array) -> bool:
	for r: Dictionary in presses:
		if int(r["dp"]) != 0 or float(r["ds"]) > 0.0001 or int(r["dt"]) > 10 or not String(r["toast"]).contains("after dawn"):
			return false
	return true


# ------------------------------------------------------------------ the run

func _run() -> void:
	var j := await LJ.begin(self, "fix_forge")
	_gate("FF0", bool(j.get("ok", false)), "New Journey boots into the walked valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		_end(j)
		return
	v = j["v"]
	await _frames(90)
	var wage := int((ValleySurfaces.WORKPLACES[&"smithy"] as Dictionary)["wage"])
	var hrs := int((ValleySurfaces.WORKPLACES[&"smithy"] as Dictionary)["hours"])

	# ---- FF1/FF2: five presses of E at the forge
	var via := await _go(v.world.smithy_pos, 4.5)   # the forge's work, as test_life_skills SK8 stands for it
	if not _prompt().contains("Work at the smithy"):
		via += ", stepped round to '%s'" % await _find_prompt(v.world.smithy_pos, 4.5, "Work at the smithy")
	print("  smithy at %s; at the forge by %s, %s, prompt '%s', purse %d, smithing %.1f" % [str(v.world.smithy_pos), via, _clock(_tick()), _prompt(), _purse(), _smithing()])
	var presses: Array = []
	for i in 5:
		var r := await _forge_press()
		presses.append(r)
		print("  E #%d at the smithy (HUD '%s'): purse %+d clock %+d smithing %+.1f toast '%s'" % [i + 1, String(r["prompt"]), int(r["dp"]), int(r["dt"]), float(r["ds"]), String(r["toast"]).replace("\n", " / ")])
	var r1: Dictionary = presses[0]
	_gate("FF1", int(r1["dp"]) >= wage and int(r1["dp"]) <= wage + TradeSkills.MAX_SHIFT_BONUS_CP and absi(int(r1["dt"]) - hrs * 60) <= 30
		and is_equal_approx(float(r1["ds"]), TradeSkills.SHIFT_GAIN) and String(r1["prompt"]).contains("Work at the smithy")
		and bool(r1["asked"]) and not bool(r1["unasked"]),      # planted: E calling action_forge_shift as before is red here
		"the first E at the forge asks; the yes pays the wage once, runs the clock about %d hours and teaches one shift of smithing" % hrs,
		"purse %+d clock %+d min smithing %+.1f" % [int(r1["dp"]), int(r1["dt"]), float(r1["ds"])])
	_gate("FF2", repeat_ok(presses.slice(1)), "four more presses that night pay nothing, teach nothing, take no time, and say why and when",
		str(presses.slice(1).map(func(r: Dictionary) -> String: return "%+d/%+dmin/%+.1f" % [int(r["dp"]), int(r["dt"]), float(r["ds"])])))
	var pr_now := _prompt()
	_gate("FF3", pr_now.contains("Work at the smithy") and pr_now.contains("worked today") and pr_now.contains("after dawn (06:00)"),
		"the forge's prompt says it is worked today and when there is work again", pr_now)

	# ---- FF4/FF5: the Royal Stables, groom twice
	# The Royal Stables' card is re-hosted on the forge's farrier anvil (ValleyEconomyBinding REHOSTS: "See the
	# farrier", at the smithy), within 2.6 m of it.
	via = await _go(v.world.smithy_pos, 1.6)
	if not _prompt().contains("farrier"):
		via += ", stepped round to '%s'" % await _find_prompt(v.world.smithy_pos, 1.6, "farrier")
	var pr_st := _prompt()
	await _key(KEY_E)
	await _frames(8)
	var opened: bool = _card_open() and bool(_groom_button()["found"])
	print("  at the stables by %s, prompt '%s', card open %s" % [via, pr_st, str(opened)])
	var b0 := _bond()
	var c0 := _tick()
	var g1 := _groom_button()
	if bool(g1["found"]) and not bool(g1["disabled"]):
		(g1["button"] as Button).pressed.emit()
	await _frames(10)
	var b1 := _bond()
	var g2 := _groom_button()
	var c1 := _tick()
	if bool(g2["found"]):
		(g2["button"] as Button).pressed.emit()        # a press anyway (a real click on an off button does nothing)
	await _frames(10)
	var b2 := _bond()
	await _close_all()
	await _frames(10)
	var c2 := _tick()
	print("  groom #1: bond %d -> %d, clock %+d (card open) %+d (after Esc); groom #2: off=%s hint '%s' bond %d" % [b0, b1, c1 - c0, c2 - c0, str(g2["disabled"]), String(g2["hint"]), b2])
	_gate("FF4", opened and b1 > b0 and absi((c2 - c0) - ValleySkillLessons.GROOM_MINUTES) <= 15,
		"the stables' card: grooming the destrier bonds it and takes about an hour", "bond %d->%d clock %+d" % [b0, b1, c2 - c0])
	_gate("FF5", bool(g2["disabled"]) and String(g2["hint"]).contains("after dawn") and b2 == b1,
		"the second groom that day: the button is off, says when, and a press changes no bond",
		"off=%s hint='%s' bond %d->%d" % [str(g2["disabled"]), String(g2["hint"]), b1, b2])

	# ---- FF6: a night at the Flagon, the forge in the morning
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	# Under the rest's words (E does nothing where the HUD shows none: QA audit 1 item 3, test_z_e_rule): 2 m out.
	via = await _go(door + od * 2.0, 0.6)
	_look_at(door + od * 10.0)
	await _frames(3)
	if FlagonDoor.of(v).own_hall():      # a journey of the town's own hall: the bed is asked for at the bar
		await LJ.stand_for_rest(self, v)
	elif not _prompt().contains("Rest at the tavern"):
		via += ", stepped round to '%s'" % await _find_prompt(door, 2.0, "Rest at the tavern")
	var t_sleep := _tick()
	var sleep_pr := _prompt()
	await _key(KEY_E)
	await LJ.answer_inn(self, v)   # lane N time: the Flagon asks first
	await _frames(10)
	await _close_all()
	print("  sleep at the Flagon by %s (HUD '%s'): clock %s -> %s" % [via, sleep_pr, _clock(t_sleep), _clock(_tick())])
	via = await _go(v.world.smithy_pos, 4.5)
	if not _prompt().contains("Work at the smithy"):
		via += ", stepped round to '%s'" % await _find_prompt(v.world.smithy_pos, 4.5, "Work at the smithy")
	var morning := await _forge_press()
	print("  the next morning at the forge by %s: purse %+d clock %+d smithing %+.1f prompt '%s'" % [via, int(morning["dp"]), int(morning["dt"]), float(morning["ds"]), String(morning["prompt"])])
	_gate("FF6", posmod(_tick() - int(morning["dt"]), 1440) >= 6 * 60 and int(morning["dp"]) >= wage and absi(int(morning["dt"]) - hrs * 60) <= 30
		and float(morning["ds"]) > 0.0, "after a night at the Flagon the forge has a shift again the next day",
		"purse %+d clock %+d smithing %+.1f" % [int(morning["dp"]), int(morning["dt"]), float(morning["ds"])])

	# ---- FF7: planted fault, the bound let through
	ValleySkillLessons.planted_off = true
	await _frames(30)      # the words on the screen change with it; the key works only what stood there
	var planted: Array = []
	for _i in 2:
		planted.append(await _forge_press())
	ValleySkillLessons.planted_off = false
	_gate("FF7", not repeat_ok(planted) and int((planted[0] as Dictionary)["dp"]) >= wage,
		"planted fault: with the bound off, FF2's check catches the press-again copper and smithing",
		str(planted.map(func(r: Dictionary) -> String: return "%+d/%+dmin/%+.1f" % [int(r["dp"]), int(r["dt"]), float(r["ds"])])))

	_gate("FF8", trap.count == 0, "0 SCRIPT ERRORs", "\n".join(trap.lines))
	print("  walks: %s" % str(how))
	_end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("test_fix_forge: %d checks, %d failed" % [checks, fails])
	print("RESULT: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(1 if fails > 0 else 0)
