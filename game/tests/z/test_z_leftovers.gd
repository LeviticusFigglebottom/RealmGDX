extends SceneTree
## Cloud Z, QA audit 3 (docs/cloud/STATUS_QA.md, the gate on e779bc2c): small things a player meets on the first two days.
## New Journey by its buttons, the valley shown (guided), seed 11.
##   ZL0  the journey boots
##   ZL2  a night paid for at the Flagon by E and the card counts as Marta's welcome and as the night: the next goal is
##        the morning's errand. PLANTED: a bed that is not the Flagon's leaves "Go into the Flagon ..." open
##   ZL3  no script error
## (Wounds kept by a save: tests/saves/test_health_and_minute.gd.) What the watch keeps of stolen goods is in tests/w_ledger/test_w_ledger_law.gd (WL7).
##
##   godot --headless --path game --script res://tests/z/test_z_leftovers.gd      (about 1 min)

const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const QL := preload("res://tests/qa/qa_play_lib.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")

var checks := 0
var fails := 0
var p: QP
var trap := QL.ErrorTrap.new()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "0")
	OS.add_logger(trap)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + str(detail).left(700) + "]") if str(detail) != "" else ""])
	return ok


func _step() -> String:
	var l := LineT.of(p.v.session)
	return l.current_step_id(p.v.local_slot) if l != null else ""


func _run() -> void:
	p = QP.new(self, "z_leftovers")
	var b := await p.boot("guided")
	if _gate("ZL0", bool(b.get("ok", false)), "New Journey, guided, by its buttons reaches the valley"):
		await p.frames(40)
		await p.close_all()
		await p.frames(30)
		await _night()
	_gate("ZL3", trap.count == 0, "no script error", "\n".join(trap.lines))
	if p.launcher != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
	for _i in 6:
		await process_frame
	print("Z LEFTOVERS: %d/%d passed" % [checks - fails, checks])
	OS.remove_logger(trap)
	quit(1 if fails > 0 else 0)


func _night() -> void:
	var v := p.v
	var stood: bool = await LJ.stand_for_rest(self, v)
	await p.frames(40)
	var at_door := _step()
	# Planted: the same night in another bed. The step before the paid night must still be open after it.
	var sl := v.local_slot
	var o := ValleyOrientation.of(v)
	o._event("rested")
	_gate("ZL2", _step() == at_door and at_door == "welcome", "planted: a bed that is not the Flagon's leaves the Flagon's goal open", "%s -> %s" % [at_door, _step()])
	var rests := int(v.session.surfaces.player_state(sl).get("rest_count", 0))
	stood = await LJ.stand_for_rest(self, v) and stood
	await LJ.press(self, v, &"interact")
	await p.frames(3)
	var slept: bool = await LJ.answer_inn(self, v)
	await p.frames(30)
	var rests1 := int(v.session.surfaces.player_state(sl).get("rest_count", 0))
	_gate("ZL2", stood and slept and rests1 == rests + 1 and _step() == "errand", "a night paid for at the Flagon is Marta's welcome and the first night",
		"stood %s slept %s rests %d -> %d, step '%s', goal '%s'" % [str(stood), str(slept), rests, rests1, _step(), v.hud.goal_text()])
