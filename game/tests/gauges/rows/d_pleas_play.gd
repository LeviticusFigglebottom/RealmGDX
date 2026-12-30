extends SceneTree
## SP, the whole measure, rows D: a copy of tests/pleas/test_pleas_play.gd with MQ's one line of 68da29889c, to say whose fault its red is.
## Cloud MQ, what people ask of him, played from New Journey by keys and clicks alone (docs/cloud/mq/GENERATED.md): New Journey by
## its buttons with a typed seed; W held to the notice board, E, "Take on" clicked on the first notice; from then on he goes where
## the map's pins say, reads the prompt, presses E, reads the card, clicks a way; F5 and F9 in the middle; nights at the Flagon
## until somebody has a word for him; he hears it. Nothing is arranged: which work hangs there is the seed's.
##   PP0  New Journey reaches the valley    PP1  the first evening's board has work of this town's, and he takes it
##   PP2  he finds everyone by the pins, the prompt names them, and the matter ends by a button he chose (the journal is Settled)
##   PP3  F5 and F9 in the middle kept it    PP4  a week later somebody it concerned says so    PP5  0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/pleas/test_pleas_play.gd [-- seed=11 want=surety,hear,...]   (exit = failures)
##   PLANTED: -- planted  the board as it was before: PP2 and PP4 must fail

const SP := preload("res://tests/stories/story_play_lib.gd")

var _failed := 0
var _checks := 0
var p: Variant


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _go() -> void:
	var seeds: Array = [[11, ["hear", "surety", "peace_a", "peace_b", "word", "tell", "carry", "ransom", "buy", "give", "lift", "toll", "share"]],
		[7, ["seize", "back_b", "home", "bonesetter", "draw", "lean", "sell", "axle", "gap"]]]
	seeds = [seeds[_which()]]                 # a world a process: two in one sitting hold too much
	var args := OS.get_cmdline_user_args()
	for a: String in args:
		if a.begins_with("seed="):
			seeds = [[int(a.trim_prefix("seed=")), seeds[0][1]]]
	for a: String in args:
		if a.begins_with("want="):
			seeds[0][1] = Array(a.trim_prefix("want=").split(","))
	PleaBook.planted_nobody = "planted" in args
	var kind := await _play(int(seeds[0][0]), seeds[0][1])
	_ok("PP6", kind in PleaBook.thought_up() or args.size() > 0, "it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live)", kind)
	print("PLEAS PLAY: %d/%d passed" % [_checks - _failed, _checks])
	quit(_failed)


func _which() -> int:
	return 0


## He saves when he has spoken with the first of them.
func _save_from() -> int:
	return 1


func _status(qid: String) -> String:
	return String(p.v.session.quest_log.get_entry(p.v.local_slot, qid).get("status", ""))


func _pin_for(title: String) -> Dictionary:
	for q: Dictionary in p.pins():
		if String(q["label"]).ends_with(" (" + title + ")"):
			return q
	return {}


func _play(sd: int, want: Array) -> String:
	p = SP.new(self, "pleas%d" % sd)
	var up: bool = await p.boot(sd, "sandbox")
	_ok("PP0", up, "New Journey, seed %d" % sd)
	if not up:
		return ""
	await p.close_all()
	var left: float = await p.go(ValleyDeeds.NOTICE_BOARD_POS, 2.0)
	var pr: String = await p.find_prompt(ValleyDeeds.NOTICE_BOARD_POS, "otice")
	await p.key(KEY_E)
	await p.frames(8)
	var qid := ""
	var title := ""
	var offer := ""
	for ch: Dictionary in (p.card_spec() as Dictionary).get("choices", []):
		if String(ch["id"]).begins_with("accept:q_") and bool(ch["enabled"]) and qid == "":      # SP: a plea, as MQ mended it in 68da29889c
			qid = String(ch["id"]).trim_prefix("accept:")
			title = String(ch["text"]).trim_prefix("Take on: ")
			offer = String(ch["hint"])
	p.step("E at the board ('%s', %.1f m)" % [pr, left], "first notice: '%s' %s" % [title, offer])
	if qid != "":
		await p.press_card("accept:" + qid)
	await p.close_all()
	await p.idle(1.5)
	_ok("PP1", qid != "" and _status(qid) == "active", "taken from the board: %s" % title, [qid, offer])
	var kind := String(ValleyPleas.quest(p.v.session, qid).get("situation_kind", ""))
	var kept := false
	var pressed: Array = []
	for it in 12:
		if _status(qid) != "active":
			break
		if pressed.size() + it >= _save_from() and not kept:
			kept = await p.quick_save_load() and _status(qid) == "active"
			await p.idle(1.5)
		var q := _pin_for(title)
		if q.is_empty():
			p.lost_here("it %d" % it, "no pin says where '%s' goes on" % title)
			break
		var at := Vector3(float(q["x"]), 0.0, float(q["z"]))
		var who := String(q["label"]).get_slice(" (", 0)
		await p.go(at, 2.0)
		pr = await p.find_prompt(at, who)
		p.step("walk to '%s'" % q["label"], "prompt '%s'" % pr)
		if not pr.contains(who):
			if p.goal().contains("by day") or posmod(p.chron(), 1440) / 60 >= 20:
				await p.sleep_flagon("(they stand about by day)")
			continue
		await p.key(KEY_E)
		await p.frames(8)
		for _d in 3:
			var on: PackedStringArray = p.card_enabled()
			var pick := ""
			for w: String in want:
				if w in on and pick == "":
					pick = w
			if pick == "":
				break
			var before: String = p.card_line()
			await p.press_card(pick)
			pressed.append(pick)
			p.step("click '%s' of %s" % [pick, on], "%s => %s" % [before, p.card_line()])
			if String(PleaBook.way(PleaBook.of(p.v.session).run_of(p.v.local_slot, qid), pick).get("fight", "")) != "":
				break
		await p.close_all()
		var vp := ValleyLife.of(p.v).provider("pleas") as ValleyPleas
		if vp.fight_id() != "":
			await _fight(vp)
		await p.idle(1.5)
	_ok("PP2", _status(qid) == "completed" and p.lost.is_empty(), "%s: ended by his own choice" % kind, [pressed, _status(qid), p.v.session.quest_log.get_entry(p.v.local_slot, qid).get("outcome_note", ""), p.lost])
	_ok("PP3", kept, "F5 and F9 in the middle")
	var said := ""
	if _status(qid) == "completed":
		said = await p.hear_after(title)
	_ok("PP4", said != "", "a week later", said)
	_ok("PP5", p.trap.count == 0, "0 SCRIPT ERROR", p.trap.lines)
	await p.finish()
	return kind


## Cut and cut again, turned to him, until one of them is down.
func _fight(vp: ValleyPleas) -> void:
	var enc: Object = p.v.combat_encounters
	for _i in 400:
		var fid := vp.fight_id()
		if fid == "":
			break
		var t: Dictionary = (enc.get(&"_targets_by_id") as Dictionary).get(fid, {})
		if t.is_empty() or t.get("actor") == null:
			break
		var foe: Vector3 = (t["actor"] as Node3D).global_position
		if p._flat(p.pos(), foe) > 1.9:
			await p.walk_keys(foe, 1.6, 2.0)
		p.look_at(foe)
		for down: bool in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
			Input.parse_input_event(ev)
			await p.frames(3)
		await p.frames(14)
	p.step("the fight", "over" if vp.fight_id() == "" else "still on")
