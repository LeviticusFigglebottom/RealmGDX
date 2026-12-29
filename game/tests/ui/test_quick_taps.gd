extends "res://tests/ui/test_keys_come_back.gd"
## At slow frames (88 ms and more, the inn after blows) a quick click or key is pressed and let go between two polls, and
## `Input.is_action_pressed` knows nothing of it. The controller keeps it (PlayerController._note_tap). In the inn; real events.
##   QT1  each of a click, a jump, a dodge, a shove within one long frame is done, once
##   QT2  control: without what was kept (as before), none of them is done
##   QT3  no blow comes of a click made while a page is open, nor after it is shut
##   QT4  a key held over many frames acts once
##   godot --headless --path game --script res://tests/ui/test_quick_taps.gd

const TRIES := 3
var _did := {}


func _event(what: StringName, down: bool) -> InputEvent:
	if what == &"attack":
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = down
		return mb
	for e: InputEvent in InputMap.action_get_events(what):
		if e is InputEventKey:
			var k := (e as InputEventKey).duplicate() as InputEventKey
			k.pressed = down
			return k
	return null


## Presses and lets go within one frame; `lost`: what the controller kept is taken from it, as before the cure.
func _tap(what: StringName, lost: bool) -> void:
	Input.parse_input_event(_event(what, true))
	Input.parse_input_event(_event(what, false))
	Input.flush_buffered_events()
	if lost:
		(_pc().get(&"_tapped") as Dictionary).clear()


func _count(what: StringName, act: Callable) -> int:
	await _on_his_feet()
	_pc().actor.global_position = home
	_pc().actor.vitals.stamina = _pc().actor.vitals.max_stamina
	await create_timer(1.5).timeout
	_did.clear()
	await act.call()
	await create_timer(0.6).timeout
	return int(_did.get(what, 0))


func _alone() -> void:
	_row += 1
	_pc().actor.executed.connect(func(c: GameCommand) -> void: _did[c.op] = int(_did.get(c.op, 0)) + 1)
	process_frame.connect(func() -> void: OS.delay_msec(88))
	for what: Array in [[&"attack", &"attack_press"], [&"jump", &"jump"], [&"dodge", &"dodge"], [&"shove", &"shove"]]:
		var got: Array[int] = []
		for _i in TRIES:
			got.append(await _count(what[1], func() -> void: _tap(what[0], false)))
		_ok("QT1", got.all(func(n: int) -> bool: return n == 1), "%s, tapped within one frame, is done once" % what[0], str(got))
		var none: int = await _count(what[1], func() -> void: _tap(what[0], true))
		_ok("QT2", none == 0, "control: %s, as before, is lost" % what[0], str(none))
	var in_page: int = await _count(&"attack_press", func() -> void:
		await _key(KEY_I)
		_tap(&"attack", false)
		await _frames(3)
		await _shut())
	_ok("QT3", in_page == 0, "a click over the open pack is no blow", str(in_page))
	var held: int = await _count(&"jump", func() -> void:
		Input.parse_input_event(_event(&"jump", true))
		await create_timer(1.0).timeout
		Input.parse_input_event(_event(&"jump", false)))
	_ok("QT4", held == 1, "a jump held for a second is one jump", str(held))
