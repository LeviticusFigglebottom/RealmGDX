extends "res://tests/life/test_life_silence.gd"
## Lane SP, grader E: X's hands at the stalls (test_fix_crime, test_life_silence) in a journey begun by the title's buttons with today's rooms.
## HARNESS (a player cannot): the body is stepped along a straight line (LJ.walk_to), through walls; a wait's hours pass at once
## (ValleyOrientation.pass_minutes); _manned_stall reads from the game which stall is kept.

const QP := preload("res://tests/qa/qa_play_common.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const ModalCard := preload("res://ui/kit/modal_card.gd")
var p: QP
var opt := {"seed": "11", "way": "sandbox"}


func say(t: String) -> void:
	print("[E %s] %s" % [p.clock() if v != null and is_instance_valid(v) else "-", t])


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	ModalCard.force = true
	FD.rooms = RoomsSwitch.NEW_JOURNEYS
	p = QP.new(self, "elaw")
	var b: Dictionary = await p.boot(String(opt.way), int(opt.seed))
	FlagonDoor.one_verb = true
	v = p.v
	if not bool(b.get("ok", false)):
		print("E BOOT FAILED %s" % str(b))
		quit(2)
		return
	slot = v.local_slot
	await _frames(60)
	await p.set_down()
	for _i in 60:
		if ValleyOrientation.is_asking(v):
			var pn := v.find_child("RoadChoicePanel", true, false)
			if pn != null:
				(pn as RoadChoicePanel).chosen.emit("skip")
			break
		await _frames(2)
	await _esc()
	await play()
	print("E DONE %d of %d passed; script errors %d %s" % [checks - fails, checks, int(_log.call(&"error_count")), String(_log.call(&"first_errors", 6)).left(1500)])
	quit(1 if fails > 0 else 0)


func play() -> void:
	pass


func to_hour(h: float) -> void:
	await _esc()
	ValleyOrientation.pass_minutes(v, int(fposmod(h - float(v.atmosphere_rig.get_hour()), 24.0) * 60.0))
	await _frames(100)


func pass_min(m: int) -> void:
	await _esc()
	ValleyOrientation.pass_minutes(v, m)
	await _frames(60)


## What the open card says, all of it.
func card() -> String:
	var c := p.read_card()
	if c.is_empty():
		return "(no card)"
	return "'%s' %s | %s | %s || %s" % [c.title, String(c.body).replace("\n", " / "), String(c.notice), _card_facts().right(300).replace("\n", " / "),
		" ; ".join((c.choices as Array).map(func(x: Dictionary) -> String: return "%s%s=%s {%s}" % ["" if bool(x.on) else "(off)", x.id, x.text, String(x.hint).left(90)]))]


func new_toasts() -> String:
	return str(p.new_toasts())


func agents() -> Array:
	return (v.ai_director.residents as ValleyResidents).agents


## Up to somebody by name key, E, and the talk open with them (three tries).
func speak(key: String) -> bool:
	for _t in 5:
		await _esc()
		var a := (v.ai_director.residents as ValleyResidents).agent(key)
		if a == null or a.phase == &"indoors":
			return false
		var side := Vector3(sin(a.yaw), 0.0, cos(a.yaw)).rotated(Vector3.UP, [0.0, 0.7, -0.7, 1.4, 2.8][_t])
		await LJ.walk_to(self, v, a.pos + side * 1.3, 0.0)
		LJ.face(v, a.pos)
		await _frames(12)
		await _key(&"interact")
		await _frames(6)
		if _talk().is_open():
			return String(_talk()._resident_key(_talk().talking)) == key
		await _frames(20)
	return false


func menu_ids() -> Array:
	return (_talk().last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m.get("id", "")))


## Presses one row of the talk by its button and gives back what is said.
func ask(id: String) -> String:
	if not await _panel_press(id):
		return ""
	await _frames(4)
	return _said()
