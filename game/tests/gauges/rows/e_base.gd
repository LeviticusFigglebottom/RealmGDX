extends SceneTree
## Lane SP, grader E: the shared start of the row drivers e_*.gd. A journey by the buttons of the title (New Journey, the way to begin,
## Begin Journey), in the rooms a player of today gets, and QA's common hands (qa_play_common.gd).
## WHAT THE HARNESS DOES THAT A PLAYER CANNOT: the body is moved along a straight line at a run and passes through walls (run_to);
## hours are passed by ValleyOrientation.pass_minutes (what a wait runs); the survey stands him on a grid to learn where each prompt is.
## E, Esc and the clicks on a card's buttons are input events or Button presses.

const QP := preload("res://tests/qa/qa_play_common.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const ModalCard := preload("res://ui/kit/modal_card.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const EB := preload("res://tests/qa/qa_play_lib.gd")

var p: QP
var trap := EB.ErrorTrap.new()
var opt := {"seed": "11", "way": "sandbox"}
var passed := 0
var failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	_go.call_deferred()


func say(t: String) -> void:
	print("[E %s] %s" % [p.clock() if p != null and p.v != null and is_instance_valid(p.v) else "-", t])


func row(id: String, ok: bool, what: String, detail := "") -> bool:
	passed += int(ok)
	failed += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, detail])
	return ok


func _go() -> void:
	ModalCard.force = true
	FD.rooms = RoomsSwitch.NEW_JOURNEYS
	p = QP.new(self, "e_" + String(opt.get("part", "x")))
	var b: Dictionary = await p.boot(String(opt.way), int(opt.seed))
	FlagonDoor.one_verb = true
	if not bool(b.get("ok", false)):
		print("E BOOT FAILED %s" % str(b))
		quit(2)
		return
	await p.frames(60)
	await p.set_down()
	for _i in 60:
		if ValleyOrientation.is_asking(p.v):
			var pn := p.v.find_child("RoadChoicePanel", true, false)
			if pn != null:
				(pn as RoadChoicePanel).chosen.emit("skip")
			break
		await p.frames(2)
	await p.close_all()
	await play()
	print("E DONE %d passed, %d failed, script errors %d %s" % [passed, failed, trap.count, str(trap.lines).left(1500)])
	quit(1 if failed > 0 else 0)


func play() -> void:
	pass


func hour() -> float:
	return float(p.v.atmosphere_rig.get_hour())


## HARNESS: the hours of a wait, passed at once.
func to_hour(h: float) -> void:
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(h - hour(), 24.0) * 60.0))
	await p.frames(120)
	await p.close_all()


func toasts() -> String:
	return str(p.new_toasts())
