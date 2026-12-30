extends SceneTree
## Cloud MQ: "Go to the stones at dusk and stand still for once" (The Wild, w3), and the valley's wolf den lies twenty metres from
## the stones. In a fight the key offers nothing, so whoever came without killing the pack stood there for nothing, every evening
## (found by the play with the country on; the same with it off). Setup by code: the line stands at that meeting; he is set down.
##   SW1  the pack is alive and near, he stands at the stones for some time: nobody starts on him, and the key says why he came
##   SW2  E opens the meeting
##   SW3  once it is held the pack minds its den again
##   SW4  planted: without the peace the pack is on him, and the key says nothing
##   SW5  0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/stories/test_story_den.gd      (about two minutes; exit = failures)

const SP := preload("res://tests/stories/story_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var p: SP


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(900)])


func _pack() -> Array:
	var out: Array = []
	for id: String in ValleyPlaces.WOLF_IDS:
		var st: Dictionary = p.v.combat_encounters.get_target_status(id)
		if bool(st.get("alive", false)):
			out.append(snappedf((st["pos"] as Vector3).distance_to(p.pos()), 0.1))
	return out


## He comes by ten metres from the den, waits there for half of `sec` seconds and stands at the stones for the rest, or until the
## pack has him: true when it came to a fight.
func _stand(sec: float) -> bool:
	var at := ValleyStories.anchor_pos("stones")
	LJ.stand(p.v, Vector3(122.0, 0.0, 148.0), Vector3(112.0, 0.0, 147.0))
	for i in int(sec):
		await p.idle(0.5)
		if ValleyKeyGate.fight_on(p.v) != &"":
			return true
	LJ.stand(p.v, at + Vector3(-1.0, 0.0, -1.6), at)
	for i in int(sec):
		await p.idle(0.5)
		if ValleyKeyGate.fight_on(p.v) != &"":
			return true
	p.look_at(at)
	await p.idle(0.3)
	return false


func _run() -> void:
	p = SP.new(self, "den")
	if not await p.boot(11):
		_gate("SW0", false, "New Journey reaches the valley")
		quit(1)
		return
	var e := StoryEngine.of(p.v.session)
	var run: Dictionary = (e.runs(0).values()[0] as Dictionary).duplicate(true)
	run.merge({"line": "wild", "state": "active", "stage": "w3", "stage_day": e.day, "cast": {"land": {"name": "the den in the hills"}, "stag": {"name": "the white stag"}}}, true)
	e.runs(0)["wild"] = run
	p.v.living_clock.advance_minutes(posmod(18 * 60 + 10 - posmod(p.chron(), 1440), 1440))
	p.v.living_clock.flush_jobs()
	await p.idle(1.0)
	var fight := await _stand(24.0)
	var pack := _pack()
	_gate("SW1", e.ready(run) and not fight and pack.size() == 3 and float(pack.min()) < 45.0 and p.prompt().contains("Stand still"), "the pack is near and leaves him alone; the key says why he came", [p.clock_str(), fight, pack, p.prompt()])
	await p.key(KEY_E)
	await p.frames(8)
	var ids := p.card_ids()
	_gate("SW2", not ids.is_empty() and p.card_line().contains("What the Land Says"), "E opens the meeting", [ids, p.card_line().left(160)])
	await p.close_all()

	ValleyStories.planted_no_peace = true
	var planted := await _stand(24.0)
	_gate("SW4", planted and not p.prompt().contains("Stand still"), "planted: without the peace the pack is on him, and the key says nothing", [planted, _pack(), p.prompt()])
	ValleyStories.planted_no_peace = false
	LJ.stand(p.v, SP.GREEN)
	await p.idle(6.0)

	run["state"] = "done"
	var after := await _stand(24.0)
	_gate("SW3", after, "once it is held the pack minds its den again", [after, _pack()])
	_gate("SW5", p.trap.count == 0, "0 SCRIPT ERROR", p.trap.lines)
	print("STORY DEN: %d checks, %d failed" % [checks, fails])
	await p.finish()
	quit(fails)
