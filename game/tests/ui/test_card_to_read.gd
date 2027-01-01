extends SceneTree
## The arrival's card and its like (ui/road_choice_panel.gd, an offer with `told`): one plaque, by the pointer and by Enter.
##   CR1  one plaque, one row high; a click on "Go on" closes the card
##   CR2  what was held from the walk in does not send it off unread, key or pointer; Enter does after a moment
##   CR4  the first click after a pad (or the first of all) counts: the card changes its key caps after it, not under it; planted, it is lost
##   CR5  its words name the keys of the device in his hand: taken up another, they are asked for again
##   CR3  a card that asks a question answers the click on either plaque
##   godot --headless --path game --script res://tests/ui/test_card_to_read.gd

const U := preload("res://people/tests/t_util.gd")
const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")

var sv: SubViewport
var got: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _open(offer: Dictionary) -> RoadChoicePanel:
	got.clear()
	var p := RoadChoicePanel.new()
	p.configure(offer, 1.0)
	sv.add_child(p)
	p.chosen.connect(func(id: String) -> void: got.append(id))
	p.open()
	await process_frame
	await process_frame
	return p


func _enter() -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.physical_keycode = KEY_ENTER
		e.pressed = down
		sv.push_input(e)
		await process_frame


func _run() -> void:
	var u: RefCounted = U.new("card_to_read")
	sv = SubViewport.new()
	sv.size = Vector2i(1600, 900)
	sv.handle_input_locally = true
	root.add_child(sv)
	var tell := {"title": "Belorgard", "body": "You have walked for three days.", "told": "Go on"}
	var p := await _open(tell)
	u.check(p.buttons.size() == 1 and p.buttons[0].size.y < 90.0, "CR1 one plaque, one row high", p.buttons.map(func(b: Button) -> Vector2: return b.size))
	await _enter()
	await Mouse.click(sv, p.buttons[0])
	u.check(got.is_empty(), "CR2 in the first moment neither a key nor a click sends it off", got)
	await create_timer(0.6).timeout
	var why: String = await Mouse.click(sv, p.buttons[0])
	await process_frame
	u.check(why == "" and got == (["told"] as Array[String]), "CR1 a click on the plaque closes the card", [why, got])
	p.queue_free()
	p = await _open(tell)
	await create_timer(0.6).timeout
	await _enter()
	u.check(got == (["told"] as Array[String]), "CR2 Enter does after it", got)
	p.queue_free()
	for i in 2:
		p = await _open({"title": "The road", "body": "Which way?", "begin": "Go on", "skip": "Stay"})
		await create_timer(0.6).timeout
		await Mouse.click(sv, p.buttons[i])
		u.check(got == ([["begin", "skip"][i]] as Array[String]), "CR3 a question answers the click on plaque %d" % (i + 1), got)
		p.queue_free()
	for planted: bool in [false, true]:
		RoadChoicePanel.planted_torn = planted
		InputDeviceMode.set_mode(0, InputDeviceMode.PAD)
		p = await _open(tell)
		await create_timer(0.6).timeout
		var at := p.buttons[0].get_global_transform_with_canvas() * (p.buttons[0].size * 0.5)
		for down: bool in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			e.position = at
			e.global_position = at
			InputDeviceMode.note_event(e)        # (the router does it in the game)
			sv.push_input(e, true)
			await process_frame
			await process_frame
		u.check(got.is_empty() == planted, "CR4 planted: the plaque torn down under the click loses it" if planted else "CR4 the first click after a pad closes the card", got)
		p.queue_free()
	RoadChoicePanel.planted_torn = false
	for planted: bool in [true, false]:
		InputDeviceMode.set_mode(0, InputDeviceMode.PAD)
		p = await _open({"title": "Your place", "body": "The ledger (View)", "told": "Go on"})
		if not planted:
			p.again = func() -> Dictionary: return {"title": "Your place", "body": "The ledger (%s)" % ("View" if InputDeviceMode.is_pad(0) else "L"), "told": "Go on"}
		InputDeviceMode.set_mode(0, InputDeviceMode.KEYS)
		for _i in 4:
			await process_frame
		var words := (p.find_child("Body", true, false) as Label).text
		u.check(words == ("The ledger (View)" if planted else "The ledger (L)"), "CR5 planted: the old words stay" if planted else "CR5 the keyboard taken up, its words name the keyboard's key", words)
		p.queue_free()
	quit(u.finish())
