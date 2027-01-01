extends SceneTree
## Getting on his horse by the key never fails (the lead, 1 January, after FIN3 of test_sk_finesse): she stands saddled on the road, he
## walks up to her from wherever he comes, looks at her and presses E.
##   MK1  alone with her: from eight sides, pressed a moment after he stops, he sits in the saddle every time
##   MK2  the same, the key pressed in the very moment he stops
##   MK3  somebody of the town stands beside her, a step from him
##   MK4  the one his goal speaks of stands there (Marta, the first evening)
##   MK6  his first hour, and he has just met something else that is new (a stall): she is his own and waits for nobody's pace;
##        PLANTED (ValleyKeyGate.planted_own_waits): the key does nothing beside her, as it was
##   MK7  the words say "Mount", and as he presses somebody steps up before him: he mounts; PLANTED (ValleyMounts.planted_last_step): a talk
##   MK5  INFO only: he stands beside her and looks another way: what the key says then
##   godot --headless --path game --script res://tests/life/test_mare_by_key.gd

const LJ := preload("res://tests/life/life_journey.gd")
const SIDES := [0.0, 45.0, 90.0, 135.0, 180.0, 225.0, 270.0, 315.0]

var _n := 0
var _fails := 0
var v: LivingValley
var vm: ValleyMounts
var at := Vector3.ZERO


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_n += 1
	_fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _said() -> String:
	return "'%s' (%s)" % [v.hud.prompt_text(), v.interact_target().get("id", "nothing")]


## She is led to her place, he comes from `deg` off her head, looks at her and presses after `wait` frames. "" when he sits up.
func _try(deg: float, wait: int, who: ValleyResidents.Agent = null, steps_up := false) -> String:
	var hb := vm.body(0)
	hb.place(at, PI)
	var dir := hb.forward().rotated(Vector3.UP, deg_to_rad(deg))
	LJ.stand(v, at + dir * 5.0, at)
	await _frames(20)
	# To her flank, head or rump, as near as her body lets him: it is longer than it is wide.
	var near := lerpf(1.1, 2.0, absf(cos(deg_to_rad(deg))))
	await LJ.walk_to(self, v, at + dir * near, 0.0)
	LJ.face(v, hb.global_position)
	# Somebody stands a step to his side, and does not walk off in between. Before him, between him and her, they would have the key, rightly.
	var me := v.player_actor.global_position
	var beside := LJ.ground(v, me + (at - me).normalized().rotated(Vector3.UP, PI * 0.5) * 1.1)
	var strayed := 0.0
	for _i in wait:
		if who != null:
			strayed = maxf(strayed, who.pos.distance_to(beside))
			who.pos = beside
		await process_frame
	if who != null and strayed > 1.0:
		print("INFO %s is carried off %.1f m between two frames (phase %s, %s): she does not stand where the row wants her" % [who.key, strayed, who.phase, who.activity])
	if steps_up and who != null:                     # the words stand there; in the moment of the key somebody steps up before him
		who.pos = me + (at - me).normalized() * 0.6
	var words := _said()
	for down: bool in [true, false]:                    # the real key, for everybody who listens: the mounts hear it themselves
		Input.parse_input_event(LJ.action_event(&"interact", down))
		await _frames(2)
	await _frames(20)
	if LJ.card_ids(v).size() > 0:
		return "%d degrees: a card, %s, the words %s" % [deg, LJ.card_ids(v), words]
	if ValleyTalk.of(v).is_open():
		ValleyTalk.of(v).close()
		await _frames(20)
		return "%d degrees: a talk, the words %s" % [deg, words]
	for _i in 120:
		if vm.is_mounted(0):
			break
		await process_frame
	if not vm.is_mounted(0):
		return "%d degrees: nothing, the words %s, now %s" % [deg, words, _said()]
	await _frames(100)
	vm.dismount(0, true)
	await _frames(100)
	return ""


func _round(wait: int, who: ValleyResidents.Agent = null) -> Array:
	var bad: Array = []
	for deg: float in SIDES:
		var why := await _try(deg, wait, who)
		if why != "":
			bad.append(why)
	return bad


func _go() -> void:
	var j: Dictionary = await LJ.begin(self, "mare_by_key")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_ok("MK0", false, "New Journey", j.get("error", ""))
		quit(1)
		return
	await _frames(30)
	var o := ValleyOrientation.of(v)
	if o.line().offer_pending(0):
		o.choose("begin")
	vm = ValleyMounts.of(v)
	vm.grant_horse(0, "bramble", "earned")
	await _frames(10)
	vm.choose(0, "saddle")
	await _frames(10)
	if vm._card != null and vm._card.is_open():
		vm._card.dismiss()
	at = vm.stable_anchor() + Vector3(-6.0, 0.0, 12.0)          # on the road, as test_sk_finesse has her
	vm.body(0).place(at, PI)
	await _frames(10)
	at = vm.body(0).global_position
	var fh := ValleyFirstHour.of(v)
	fh.start_min = fh.now_min()                     # the first minute of his first hour, whatever the clock did till now
	fh.met = {"trade": fh.played_min()}
	var paced := fh.pacing_systems() and not fh.may_meet("horses")
	ValleyKeyGate.planted_own_waits = true
	var silent := await _try(90.0, 45)
	ValleyKeyGate.planted_own_waits = false
	fh.start_min = fh.now_min()
	fh.met = {"trade": fh.played_min()}
	var free := await _try(90.0, 45)
	_ok("MK6", paced and silent != "" and free == "", "his own horse is not held back for the first hour's pace; planted: she was", [paced, silent, free])
	var a := await _round(45)
	_ok("MK1", a.is_empty(), "from eight sides the key puts him in the saddle", a)
	var b := await _round(0)
	_ok("MK2", b.is_empty(), "and in the very moment he stops", b)
	var c := await _round(45, v.ai_director.residents.agent("odile_vane"))
	_ok("MK3", c.is_empty(), "with somebody of the town beside her", c)
	var d := await _round(45, v.ai_director.residents.agent("marta_quillfeather"))
	_ok("MK4", d.is_empty(), "with the one beside her whom his goal speaks of (%s)" % ValleyFirstHour.of(v).goal(), d)
	var odile := v.ai_director.residents.agent("odile_vane")
	ValleyMounts.planted_last_step = true
	var took := await _try(90.0, 45, odile, true)
	ValleyMounts.planted_last_step = false
	var kept := await _try(90.0, 45, odile, true)
	_ok("MK7", kept == "" and took != "", "he read her words and pressed: who steps up in that moment does not take the key; planted: they do", [took, kept])
	for deg: float in [0.0, 90.0, 180.0, 270.0]:
		var hb := vm.body(0)
		hb.place(at, PI)
		LJ.stand(v, at + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3, at)
		LJ.face(v, v.player_actor.global_position + (at - v.player_actor.global_position).rotated(Vector3.UP, deg_to_rad(deg)))
		await _frames(45)
		print("INFO MK5 %d degrees off her: %s" % [deg, _said()])
	await LJ.finish(self, j)
	print("MARE BY KEY: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)
