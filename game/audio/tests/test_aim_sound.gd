extends SceneTree
## The goal line's one soft sound (audio/aim_sound.gd): its aim is done, or it asks another thing now.
##   AS1  the first aim is silent; another matter on the line sounds "changed", once; new words for the same matter never sound
##   AS2  a step done sounds "done", and not "changed" for the step that comes with it
##   AS3  never twice within ten seconds, over an hour of whatever comes; what falls in between is left out, not saved up
##   AS4  it waits for the end of a fight, a talk or a page, a minute at the most
##   AS5  after a card's own sound it keeps still, and a card's "it goes on" keeps still after it
##   AS6  in the valley: an errand's step by the journal, under a talk nothing, after it the sound; the files exist, are soft and short
##   ASP  planted: without the gap AS3 is red, without the waiting AS4 is red
##   godot --headless --path game --script res://audio/tests/test_aim_sound.gd

const AimSound := preload("res://audio/aim_sound.gd")
const Host := preload("res://tests/ui/text_fit_host.gd")
const LOOK := 0.5

var _pass := 0
var _fail := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> bool:
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", id, what])
	_pass += int(cond)
	_fail += int(not cond)
	return cond


func _looks(a: AimSound, s: float, led: String, step := "", free := true) -> void:
	for _i in int(s / LOOK):
		a.look(LOOK, led, step, free)


func _names(a: AimSound) -> Array:
	return a.played.map(func(p: Array) -> String: return String(p[0]))


## The least time between two sounds of an hour in which the matter, the step and the owner's word turn at random.
func _hour() -> float:
	var a := AimSound.new()
	var at: Array = []
	a.play = func(_w: StringName) -> void: at.append(a._clock)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var led := "a"
	for i in 7200:
		if r.randf() < 0.1:
			led = ["a", "b", "c"][r.randi() % 3]
		if r.randf() < 0.1:
			a.turned(led, r.randf() < 0.5)
		a.look(LOOK, led, "", r.randf() < 0.8)
	var least := INF
	for i in range(1, at.size()):
		least = minf(least, float(at[i]) - float(at[i - 1]))
	return least if at.size() > 50 else -1.0


func _under_a_talk() -> Array:
	var a := AimSound.new()
	_looks(a, 10.0, "a")
	a.turned("a", true)
	_looks(a, 8.0, "a", "", false)
	var during := _names(a)
	_looks(a, 3.0, "a")
	return [during, _names(a)]


func _rules() -> void:
	var a := AimSound.new()
	_looks(a, 10.0, "a")
	var first := _names(a)
	a.look(LOOK, "b", "", true)
	_looks(a, 20.0, "a")
	var breath := _names(a)
	_looks(a, 20.0, "b")
	_ok("AS1", first.is_empty() and breath.is_empty() and _names(a) == ["aim_changed"], "%s, after a breath of another %s, after another that stays %s" % [first, breath, _names(a)])
	a = AimSound.new()
	_looks(a, 10.0, "line", "one")
	_looks(a, 3.0, "line", "two")
	_looks(a, 20.0, "line", "two")
	a.turned("other", true)
	_looks(a, 20.0, "line", "two")
	_ok("AS2", _names(a) == ["aim_done"], "a step: %s, and a step of a matter the line does not speak of has none" % str(_names(a)))
	a.turned("line", false)
	a.turned("line", true)
	_looks(a, 20.0, "line", "two")
	_ok("AS2", _names(a) == ["aim_done", "aim_done"], "done goes before changed: %s" % str(_names(a)))
	var gap := _hour()
	_ok("AS3", gap >= 10.0, "the least time between two in an hour: %.1f s" % gap)
	var t := _under_a_talk()
	_ok("AS4", t == [[], ["aim_done"]], "under a talk %s, after it %s" % t)
	a = AimSound.new()
	_looks(a, 10.0, "a")
	a.turned("a", true)
	_looks(a, 70.0, "a", "", false)
	_looks(a, 5.0, "a")
	_ok("AS4", a.played.is_empty(), "after more than a minute it is not told any more: %s" % str(_names(a)))
	a = AimSound.new()
	_looks(a, 10.0, "a")
	a.turned("a", true)
	a.told()
	_looks(a, 5.0, "b")
	var quiet := a.played.is_empty() and not a.may_sound()
	_looks(a, 20.0, "b")
	_ok("AS5", quiet and a.played.is_empty() and a.may_sound(), "a card has told him: %s" % str(_names(a)))
	AimSound.planted = "often"
	var bad := _hour()
	AimSound.planted = "words"
	var over := _under_a_talk()
	AimSound.planted = ""
	_ok("ASP", bad >= 0.0 and bad < 10.0, "planted, no gap: caught, %.1f s" % bad)
	_ok("ASP", not (over[0] as Array).is_empty(), "planted, it does not wait: caught, %s under a talk" % str(over[0]))


func _live() -> void:
	var h := Host.new(self)
	h.TEXT_MAX = 1.0
	h.CANVAS = Vector2i(1600, 900)
	h.vp.size = h.CANVAS
	(h.vp.get_parent() as Control).size = Vector2(h.CANVAS)
	var v: LivingValley = await h.open_valley("aim_sound")
	v.atmosphere_rig.set_hour(10.0, true)
	v.ai_director.set_hour(10.0)
	var heard: Array = []
	v.hud_orchestrator.ui_audio_played.connect(func(_s: int, action: StringName, r: Dictionary) -> void:
		if String(action).begins_with("aim_") or String(action).begins_with("task_"):
			heard.append([String(action), String(r.get("cue", "")), bool(r.get("ok", false)), String(r.get("source", ""))]))
	var shut := func() -> void:
		ValleyTalk.of(v).close()
		v.pause_menu.close(true) if v.pause_menu.visible else null
		v.hud_orchestrator.close_screens()
		v.hud_orchestrator.close_interaction_card()
		paused = false
		v.sync_modal_input_state(true)
	shut.call()
	await h.settle(60)
	var fh := ValleyFirstHour.of(v)
	var log := v.session.quest_log
	var q := {"quest_id": "test.wagon", "quest_kind": "posted", "situation_kind": "posted", "settlement_id": v.session.active_settlement_id,
		"surfaces": {"title": "Wilkin's Wagon", "objective": "Ask at the ford.", "journal_full": "It is late."}, "clock": {"clock_kind": "none", "stage": "simmer"}}
	log.accept_quest(0, q, 10)
	log.pin_quest(0, "test.wagon")
	await h.settle(90)
	shut.call()
	(v.hud_orchestrator.task_card as Object).call(&"forget")
	_ok("AS6", fh.goal_led == "test.wagon" and v.hud.goal_text() == "Ask at the ford.", "the line speaks of it: %s, '%s'" % [fh.goal_led, v.hud.goal_text()])
	fh.aim_sound._clock += 30.0                    # the settling and the card's own ten seconds are over
	heard.clear()
	v.overhaul_probe_open("talk")
	await h.settle(4)
	log.set_objective(0, "test.wagon", "Go round by the mill.")
	log.turn_aim(0, "test.wagon")
	await h.settle(150)
	var talks := ValleyTalk.of(v).is_open()
	var during := heard.duplicate()
	shut.call()
	await h.settle(150)
	_ok("AS6", talks and during.is_empty() and heard == [["aim_done", "aim_done", true, "disk"]], "a step done in a talk: %s under it, %s after it" % [during, heard])
	heard.clear()
	log.set_objective(0, "test.wagon", "It is night: wait for the day.")
	await h.settle(120)
	_ok("AS6", heard.is_empty() and v.hud.goal_text().begins_with("It is night"), "other words for the same matter: %s" % str(heard))
	log.turn_aim(0, "test.wagon", false)
	await h.settle(120)
	_ok("AS6", heard.is_empty(), "a second one within ten seconds: %s" % str(heard))
	fh.aim_sound._clock += 30.0
	log.turn_aim(0, "test.wagon", false)
	await h.settle(150)
	_ok("AS6", heard.size() == 1 and heard[0][0] == "aim_changed" and heard[0][1] == "aim_changed", "changed without his doing: %s" % str(heard))
	heard.clear()
	var cards: Array = []
	(v.hud_orchestrator.task_card as Object).connect(&"shown", func(c: Dictionary) -> void: cards.append(c["kind"]))
	fh.aim_sound._last = fh.aim_sound._clock
	log.add_paragraph(0, "test.wagon", "The mill is shut.", "Ask the miller's wife.")
	await h.settle(120)
	_ok("AS6", cards == [&"moved"] and heard.is_empty(), "a card that says 'it goes on' in the same breath comes up without a sound: %s, %s" % [cards, heard])
	(v.hud_orchestrator.task_card as Object).call(&"forget")
	fh.aim_sound._clock += 30.0
	log.add_paragraph(0, "test.wagon", "She is at the well.", "Go to the well.")
	await h.settle(120)
	_ok("AS6", heard.size() == 1 and heard[0][0] == "task_moved", "a little later such a card has its own sound: %s" % str(heard))
	(v.hud_orchestrator.task_card as Object).call(&"forget")
	heard.clear()
	log.complete_quest(0, "test.wagon", 20, "It is here.")
	await h.settle(240)
	_ok("AS6", heard.size() == 1 and heard[0][0] == "task_done", "the whole task done is the card's to say, and nothing says it again: %s" % str(heard))
	var bank := v.sound_bank
	for c: StringName in [&"aim_done", &"aim_changed"]:
		var i := bank.resolve_stream_info(c)
		_ok("AS6", String(i["source"]) == "disk" and (i["stream"] as AudioStream).get_length() <= 0.6, "%s: %s, %.2f s" % [c, i["source"], (i["stream"] as AudioStream).get_length()])
	await h.finish("AIM_SOUND_HOST")


func _run() -> void:
	print("=== test_aim_sound ===")
	_rules()
	if OS.get_environment("AIM_RULES_ONLY") == "":
		await _live()
	print("AIM_SOUND: %d passed, %d failed" % [_pass, _fail])
	quit(1 if _fail > 0 or _pass == 0 else 0)
