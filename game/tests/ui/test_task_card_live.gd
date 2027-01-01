extends SceneTree
## The journal's pop-up (ui/hud/task_card.gd), in the real valley and by the real input path.
##   TK1  what is written into the journal comes up: kind, name, paragraph, aim; a chime; and no toast says it again
##   TK2  it waits for a talk and a page to end; one cut short comes back; two come one after the other
##   TK3  a left click sends it away and strikes no blow; the next click does
##   TK4  Esc sends it away and opens no pause menu; the journal's key opens the journal
##   TK5  he walks while it is up; by itself it goes after twelve seconds
##   TK6  the guided line tells its step on it, and no card stands in the corner
##   TK8  a talk that has just told him the step is not repeated by a card; a task that has grown always says so
##   TK7  a long text stands whole on the screen at 1600x900 and in the smallest window with the largest letters
##   TK9  the pad: RB + B sits him down and leaves the card, B alone puts it away; planted: a card that hears the B of a chord
##   HB1  while the camera has the pointer nothing on the screen looks like a button; what a card offers is named by its key
##   HB2  in a keeper's window the keys 1 to 9 deal nothing, lay nothing down and draw no weapon
##   PLANT (TASK_PLANT=click: the click is not kept from the sword; =wait: it does not wait) TK3 / TK2 must go red
##   godot --headless --path game --script res://tests/ui/test_task_card_live.gd

const Host := preload("res://tests/ui/text_fit_host.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const LONG := "Marta's nephew Wilkin is two days late with a wagon of oil and salt. She fears the men on the crag have him. Ser Aldric has seen their camp, and he will tell me what he saw if I ask him at his yard on the far side of the green."
const AIM := "Sleep at the Flagon, and ask Ser Aldric in the morning"

var h: Host
var v: LivingValley
var tc: Control
var chimes := 0


func _initialize() -> void:
	_go.call_deferred()


func _mouse(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = Vector2(800, 700)
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	await h.settle(3)
	_key(code, false)
	await h.settle(3)


## Until the card is up (or `s` seconds are gone).
func _up(s := 2.0) -> bool:
	for _i in int(s * 60.0):
		if tc.visible:
			return true
		await h.settle(1)
	return false


func _deaf_over() -> void:
	for _i in 60:
		if float(tc.get(&"_age")) > 0.55:
			return
		await h.settle(1)


func _clear() -> void:
	tc.call(&"forget")
	await h.settle(2)


func _text(n: String) -> String:
	var l := (tc.get(&"panel") as Control).find_child(n, true, false) as Label
	return l.text if l != null else ""


func _go() -> void:
	print("=== test_task_card_live ===")
	h = Host.new(self)
	h.TEXT_MAX = 1.0
	h.CANVAS = Vector2i(1600, 900)
	h.vp.size = h.CANVAS
	(h.vp.get_parent() as Control).size = Vector2(h.CANVAS)
	v = await h.open_valley("task_card")
	v.atmosphere_rig.set_hour(10.0, true)
	v.ai_director.set_hour(10.0)
	await h.settle(20)
	var o := v.hud_orchestrator
	tc = o.task_card
	var plant := OS.get_environment("TASK_PLANT")
	if plant == "click":
		tc.disconnect(&"spent", v.player_ctrl.spend_press)
	if plant == "wait":
		tc.set(&"held", func() -> bool: return false)
	MouseCaptureOwner.gameplay(v, true, 0)
	tc.connect(&"shown", func(_c: Dictionary) -> void: chimes += 1)
	_shut()
	await h.settle(6)
	var line := ValleyOrientation.of(v)
	print("  INFO the line: %s" % (line.line().current_step_id(0) if line.line() != null else "none"))
	await _clear()

	# TK1
	var log := v.session.quest_log
	var toasts := v.session.notice_feed.get_toasts(0).size() + v.session.notice_feed.get_pending_toasts(0).size()
	var q := {"quest_id": "test.wagon", "quest_kind": "posted", "situation_kind": "posted", "settlement_id": v.session.active_settlement_id,
		"surfaces": {"title": "Wilkin's Wagon", "objective": AIM, "journal_full": LONG}, "clock": {"clock_kind": "none", "stage": "simmer"}}
	h.ok(log.accept_quest(0, q, 10), "TK1 the journal takes the task")
	h.ok(await _up() and _text("Title") == "Wilkin's Wagon" and _text("Paragraph") == LONG and _text("Aim") == AIM and _text("Kind") != "", "TK1 and it comes up, word for word (%s / %s)" % [_text("Kind"), _text("Title")])
	h.ok(chimes == 1, "TK1 once, with one chime (%d)" % chimes)
	var heard := String((v.hud_orchestrator.get_ui_audio_stats()["last_receipt"] as Dictionary).get("cue", ""))
	h.ok(heard == "task_" + String(tc.call(&"current").get("kind", "")), "TK1 and the chime is that of its kind (%s)" % heard)
	var now := v.session.notice_feed.get_toasts(0).size() + v.session.notice_feed.get_pending_toasts(0).size()
	h.ok(now <= toasts, "TK1 no toast says it as well (%d, %d)" % [toasts, now])

	# TK7
	for row: Array in [[Vector2i(1600, 900), 1.0], [Vector2i(AccessibilityLive.smallest_canvas(1.75)), 1.75]]:
		await h.set_row(row[1], row[0])
		(h.vp.get_parent() as Control).size = Vector2(row[0])
		await h.settle(4)
		h.ok(is_equal_approx(float(tc.get(&"text_scale")), row[1]), "TK7 it takes the letters' size from his settings")
		var p := tc.get(&"panel") as Control
		var r := p.get_global_rect()
		var screen := Rect2(Vector2.ZERO, Metrics.canvas_size(h.vp))
		var whole := true
		for l: Node in p.find_children("*", "Label", true, false):
			whole = whole and (l as Label).get_visible_line_count() >= (l as Label).get_line_count() and r.encloses((l as Label).get_global_rect())
		h.ok(tc.visible and screen.encloses(r) and whole, "TK7 %s at %.2f: %s stands whole on %s" % [str(row[0]), row[1], str(r), str(screen.size)])
	await h.set_row(1.0, Vector2i(1600, 900))
	(h.vp.get_parent() as Control).size = Vector2(1600, 900)
	await h.settle(3)

	# TK5
	var a0 := v.player_actor.global_position
	_key(KEY_W, true)
	await h.settle(40)
	_key(KEY_W, false)
	h.ok(tc.visible and v.player_actor.global_position.distance_to(a0) > 0.5, "TK5 he walks while it is up (%.1f m)" % v.player_actor.global_position.distance_to(a0))
	var t := 0.0
	while tc.visible and t < 14.0:
		tc.call(&"_process", 0.25)
		t += 0.25
	h.ok(t < 12.1 and not tc.visible, "TK5 and then it is gone by itself (%.1f s more)" % t)

	# TK2
	v.overhaul_probe_open("talk")
	await h.settle(4)
	var talks := ValleyTalk.of(v).is_open()
	o.tell_task("Wilkin's Wagon", "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "Look into the wagon.")
	o.tell_task("Another task", "It has nothing to do with the first.", "", &"done")
	await h.settle(50)
	h.ok(talks and not tc.visible, "TK2 over a talk it waits")
	_shut()
	h.ok(await _up() and _text("Aim") == "Look into the wagon.", "TK2 and comes when the talk is over, with the new aim")
	v.action_open_realm_hub(&"inventory")
	await h.settle(6)
	var hid := not tc.visible
	_shut()
	h.ok(hid and await _up() and _text("Aim") == "Look into the wagon.", "TK2 a page hides it, and it comes back")
	v.action_open_realm_hub(&"inventory")
	await h.settle(6)
	var queue: Array = (tc.get(&"_waiting") as Array).duplicate()
	o.tell_task("Another task", "It is further on.", "Go home.", &"moved")
	o.tell_task("Another task", "It is further on still.", "Go to bed.", &"moved")
	var still: Array = (tc.get(&"_waiting") as Array).map(func(c: Dictionary) -> String: return String(c["aim"]))
	(tc.get(&"_waiting") as Array).assign(queue)
	_shut()
	await _up()
	h.ok(not still.has("Go home.") and still.has("Go to bed."), "TK2 a step he is past does not come after the newer one %s" % str(still))

	# TK3
	await _deaf_over()
	var fsm := v.player_actor.fsm
	_mouse(true)
	await h.settle(8)
	var struck: bool = fsm.state != ActionFSM.State.IDLE
	_mouse(false)
	await h.settle(6)
	h.ok(not tc.visible or _text("Title") == "Another task", "TK3 a click sends it away")
	h.ok(not struck and fsm.state == ActionFSM.State.IDLE, "TK3 and the sword stays where it is (%s)" % str(fsm.state))
	h.ok(await _up(3.0) and _text("Title") == "Another task", "TK2 the second one comes after the first")
	await _deaf_over()
	await _tap(KEY_ESCAPE)
	h.ok(not tc.visible and not v.pause_menu.visible, "TK4 Esc sends it away, and no pause menu opens")
	_mouse(true)
	await h.settle(8)
	h.ok(fsm.state != ActionFSM.State.IDLE, "TK3 the next click is a blow again")
	_mouse(false)
	await h.settle(80)
	o.tell_task("Wilkin's Wagon", "Wilkin is alive and on his way home.", "Go back to Marta at the Sunken Flagon.")
	await _up()
	await _deaf_over()
	await _tap(KEY_J)
	await h.settle(6)
	h.ok(o.is_screens_open() and not tc.visible, "TK4 the journal's key opens the journal")
	_shut()
	await h.settle(6)

	# TK8
	await _clear()
	v.overhaul_probe_open("talk")
	await h.settle(4)
	log.add_paragraph(0, "test.wagon", "Wilkin says the salt is gone.", "Ask at the ford.")
	await h.settle(6)
	_shut()
	h.ok(not await _up(1.2) and String(log.accepted_entry(0, "test.wagon")["objective"]) == "Ask at the ford.", "TK8 what a talk has just told him is not told again; only the aim changes")
	v.overhaul_probe_open("talk")
	await h.settle(4)
	log.set_task(0, "test.wagon", {"scale": 0})
	log.set_task(0, "test.wagon", {"scale": 1})
	await h.settle(6)
	_shut()
	h.ok(await _up() and _text("Scale") != "" and _text("Aim") == "Ask at the ford.", "TK8 but that it has grown is always said (%s, %s)" % [_text("Kind"), _text("Scale")])
	await _clear()
	log.add_paragraph(0, "test.wagon", "The ford is shut.", "Go round by the mill.")
	h.ok(await _up() and _text("Paragraph") == "The ford is shut.", "TK8 and what nobody told him comes up by itself")
	await _clear()

	await _chord_is_not_its_key()

	# TK6
	var ov := o.onboarding_overlay
	h.ok(((ov.get(&"_quest_beats") as Dictionary).get(0, {}) as Dictionary).is_empty(), "TK6 no card stands in the corner")

	await _nothing_to_click()
	await _numbers_buy_nothing()
	quit(await h.finish("TASK_CARD_SUMMARY"))


func _pad(b: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = down
	e.pressure = 1.0 if down else 0.0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## RB + B with a card up -> [the card stands, he sits (or stands up again)].
func _seat_chord() -> Array:
	await _clear()
	_say()
	await _up()
	await _deaf_over()
	var was := v.player_actor.sitting
	_pad(JOY_BUTTON_RIGHT_SHOULDER, true)
	await h.settle(2)
	_pad(JOY_BUTTON_B, true)
	await h.settle(4)
	_pad(JOY_BUTTON_B, false)
	_pad(JOY_BUTTON_RIGHT_SHOULDER, false)
	await h.settle(30)
	return [tc.visible, v.player_actor.sitting != was]


func _chord_is_not_its_key() -> void:
	const Card := preload("res://ui/hud/task_card.gd")
	var got: Array = await _seat_chord()
	h.ok(got == [true, true], "TK9 RB + B sits him down and the card stays [card, seat] %s" % str(got))
	_pad(JOY_BUTTON_B, true)
	await h.settle(3)
	_pad(JOY_BUTTON_B, false)
	await h.settle(3)
	h.ok(not tc.visible, "TK9 B alone puts it away")
	Card.planted_deaf_to_chords = true
	got = await _seat_chord()
	Card.planted_deaf_to_chords = false
	h.ok(got == [false, false], "TK9 planted: a card that hears the chord's B takes his seat from him %s" % str(got))
	if v.player_actor.sitting != &"":
		await _seat_chord()
	await _clear()


func _shut() -> void:
	ValleyTalk.of(v).close()
	v.pause_menu.close(true) if v.pause_menu.visible else null
	v.hud_orchestrator.close_screens()
	v.hud_orchestrator.close_interaction_card()
	paused = false
	v.sync_modal_input_state(true)


## Every button that shows now, wherever it hangs.
func _buttons_shown() -> PackedStringArray:
	var out := PackedStringArray()
	for n: Node in v.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if b.is_visible_in_tree() and b.get_global_rect().has_area() and b.get_viewport() == h.vp:
			out.append(String(v.get_path_to(b)))
	return out


func _nothing_to_click() -> void:
	_shut()
	await _clear()
	var ov := v.hud_orchestrator.onboarding_overlay
	(ov.get(&"_suppressions") as Dictionary).clear()
	var held := func() -> bool: return MouseCaptureOwner.of(v, 0).desired_mode() == Input.MOUSE_MODE_CAPTURED
	var seen := _buttons_shown()
	h.ok(bool(held.call()) and seen.is_empty(), "HB1 in play no button shows %s" % str(seen))
	ov.set_quest_beat(0, {"is_quest": true, "title": "The Road In", "body": LONG, "hint": AIM, "step_index": 0, "step_count": 8, "next_label": "Journal", "next_action": "begin", "dismiss_label": "Hide"})
	await h.settle(4)
	seen = _buttons_shown()
	var row := ov.find_child("OnboardingKeys", true, false) as Control
	h.ok(ov.visible and bool(held.call()) and seen.is_empty() and row.is_visible_in_tree() and row.get_child_count() == 2, "HB1 nor with a card in the corner: it names the journal's key %s" % str(seen))
	ov.set_quest_beat(0, {})
	_say()
	await _up()
	seen = _buttons_shown()
	h.ok(tc.visible and seen.is_empty(), "HB1 nor on the journal's pop-up %s" % str(seen))
	await _clear()


func _say() -> void:
	v.hud_orchestrator.tell_task("Wilkin's Wagon", LONG, AIM, &"begun")


func _numbers_buy_nothing() -> void:
	v.session.surfaces.credit_coin(0, 500)
	v.session.purse.reconcile(0)
	for keeper: String in ["smith", "market"]:
		var w := v.valley_gear.open_shop(keeper)
		await h.settle(6)
		var whole := func() -> Array:
			return [v.session.purse.coin(0), v.valley_gear.gear.ledger.list_items(0).size(), v.valley_gear.gear.in_hand(), (w.get(&"take") as Array).size(), (w.get(&"give") as Array).size()]
		var was: Array = whole.call()
		for k in 9:
			await _tap((KEY_1 + k) as Key)
		h.ok(v.valley_gear.is_exchange_open() and whole.call() == was, "HB2 %s: the keys 1 to 9 buy nothing (%s, %s)" % [keeper, str(was), str(whole.call())])
		w.close()
		await h.settle(4)
