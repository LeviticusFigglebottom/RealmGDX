extends SceneTree
## Who passes the start choice by ("Show me the valley / I know these roads") and walks off is told the first step all the same (QA's
## evening as a new player, 30 December: no goal line until nine at night). A new journey, by keys.
##   FG1  PLANTED: a minute on his feet and forty metres on, and nothing on the screen says where to go, as it was
##   FG2  he stands about: not at once, but by a minute the first step has its line, and the compass its mark; the card is one line
##   FG3  he walks off: by forty metres it is there, sooner than the minute
##   FG4  the choice is still his: in the journal he says that he knows these roads, and the line and the mark of the road are gone
##   godot --headless --path game --script res://tests/ui/test_first_goal_unanswered.gd

const LJ := preload("res://tests/life/life_journey.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")

var fails := 0
var v: LivingValley
var o: ValleyOrientation


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, d: Variant = "") -> void:
	fails += int(not good)
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(d).left(500)])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## What the screen says of the first step: [the goal's line, whether the compass has its mark, the card is folded].
func _screen() -> Array:
	v.hud.call(&"_sync_compass_and_prompt_from_parent")
	var mark: Dictionary = (v.hud.get(&"_compass_ribbon") as Object).get(&"goal")
	var ov: OnboardingOverlay = v.hud_orchestrator.onboarding_overlay
	return [v.hud.goal_text() if (v.hud.get(&"_goal_panel") as Control).visible else "", not mark.is_empty(), ov.compact_quest]


func _anew() -> void:
	o._passed_s = 0.0
	o._passed_from = Vector3.INF
	o._beat_sig = ""
	(v.hud_orchestrator.onboarding_overlay as OnboardingOverlay).compact_quest = false
	await _frames(40)


## On his feet for `s` seconds; with `walks` the key for forward is held, and he turns where he is stopped. Ends early at `metres`.
func _on_his_feet(s: float, walks: bool, metres := INF) -> Array:
	var from := v.player_actor.global_position
	var last := from
	var t := 0.0
	var still := 0.0
	if walks:
		Input.action_press(&"move_forward")
	while t < s:
		await physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		t += dt
		var at := v.player_actor.global_position
		if at.distance_to(from) >= metres:
			break
		still = still + dt if at.distance_to(last) < 0.01 else 0.0
		last = at
		if walks and still > 0.4:
			v.player_ctrl.cam_yaw += 0.7
			still = 0.0
	if walks:
		Input.action_release(&"move_forward")
	await _frames(45)
	return [t, v.player_actor.global_position.distance_to(from)]


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "first_goal")
	v = j.get("v")
	if not bool(j.ok):
		_ok("FG0", false, "the journey opens", j.get("error"))
		quit(1)
		return
	o = ValleyOrientation.of(v)
	var l := o.line()
	var slot := v.local_slot
	await _frames(60)
	o.ask_road_choice()                 # (a build with a window asks this by itself)
	await create_timer(1.5).timeout     # (it is deaf for a moment, so that a key held from before does not answer it)
	var asked := ValleyOrientation.is_asking(v)
	for on: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = &"ui_cancel"
		e.pressed = on
		Input.parse_input_event(e)
		await _frames(3)
	_ok("FG0", asked and not ValleyOrientation.is_asking(v) and l.offer_pending(slot), "asked for his choice he puts it off", [asked, ValleyOrientation.is_asking(v), l.offer_pending(slot)])

	ValleyOrientation.planted_waits_for_answer = true
	await _anew()
	var w := await _on_his_feet(62.0, true)
	var s := _screen()
	_ok("FG1", s[0] == "" and float(w[0]) >= 60.0, "PLANTED: a minute later nothing says where to go", [w, s])
	ValleyOrientation.planted_waits_for_answer = false

	await _anew()
	await _on_his_feet(20.0, false)
	var early := _screen()
	await _on_his_feet(41.0, false)
	s = _screen()
	_ok("FG2", early[0] == "" and String(s[0]) == o.goal_line() and s[0] != "" and s[1] and s[2] and l.offer_pending(slot), "by a minute the first step has its line and its mark", [early, s])

	await _anew()
	early = _screen()
	w = await _on_his_feet(50.0, true, ValleyOrientation.UNANSWERED_M + 2.0)
	s = _screen()
	_ok("FG3", early[0] == "" and float(w[0]) < 50.0 and s[0] != "" and s[1], "he walks off, and by forty metres it is there", [w, early, s])

	for on: bool in [true, false]:
		Input.parse_input_event(LJ.action_event(&"open_journal", on))
		await _frames(6)
	var js: Control = v.hud_orchestrator.screens_host.journal_screen
	js.call(&"select_entry_by_id", LineT.QUEST_PREFIX + "arrival")
	await _frames(3)
	var want := String(LineT.data().get("journal_skip_action", ""))
	var says: Button = null
	for b: Node in js.find_children("*", "Button", true, false):
		if (b as Button).text == want and (b as Button).is_visible_in_tree():
			says = b
	if says != null:
		says.pressed.emit()
	for on: bool in [true, false]:
		Input.parse_input_event(LJ.action_event(&"ui_cancel", on))
		await _frames(6)
	await _frames(60)
	s = _screen()
	_ok("FG4", says != null and not l.is_active(slot) and o.goal_line() == "" and not v.hud.goal_text().contains("Flagon to"), "in the journal he says that he knows these roads: the road's line is gone", [want, l.status(slot), s])
	LJ.finish(self, j)
	print("FIRST GOAL: %d failed" % fails)
	quit(1 if fails > 0 else 0)
