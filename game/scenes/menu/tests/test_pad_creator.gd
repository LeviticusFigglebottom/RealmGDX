extends SceneTree
## Lane b-pad gate for the P5 character creator ("Who You Are"), headless, by InputEvents pushed through the root
## viewport: focus lands on the page's first choice (never the name field), Q / E and LB / RB step the pages, the
## d-pad and arrow keys move focus, A / Enter takes a lifepath card and the stage moves on with focus kept on the
## page. Back (B / Esc) belongs to MainMenu (one page back) and is gated by test_character_creator CC20+.
##   godot --headless --path game --script res://scenes/menu/tests/test_pad_creator.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(cond: bool, what: String, detail: Variant = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", what, str(detail)])


func _frames(n := 3) -> void:
	for _i in n:
		await process_frame


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
	await _frames(3)


func _pad(btn: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = btn
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		root.push_input(e)
	await _frames(3)


func _focus() -> Control:
	return root.gui_get_focus_owner()


func _in(c: Node) -> bool:
	var f := _focus()
	return f != null and c != null and (f == c or c.is_ancestor_of(f))


func _fname() -> String:
	var f := _focus()
	return String(f.name) if f != null else "<none>"


func _run() -> void:
	var binder := InputBinder.new(true)
	binder.apply_slot_to_input_map(0)
	root.size = Vector2i(1600, 900)
	var cc := CharacterCreator.new()
	root.add_child(cc)
	await _frames(2)
	cc.open(4242, ["Aldwyn Marsh"])
	await _frames(4)
	_ok(cc.page == "look" and _in(cc._left), "the creator opens with focus on the Appearance page's first choice", _fname())
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_ok(_in(cc.window), "the d-pad moves focus inside the creator", _fname())
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	_ok(cc.page == "lifepath" and _in(cc._left), "RB steps to Lifepath and focus follows onto the page", [cc.page, _fname()])
	# Walk down to the first card's Choose button and take it with A.
	var st0 := cc.stage_idx
	for _i in 12:
		var f := _focus()
		if f != null and f.name == "Choose":
			break
		await _pad(JOY_BUTTON_DPAD_DOWN)
	_ok(_focus() != null and _focus().name == "Choose", "the d-pad reaches a lifepath card", _fname())
	await _pad(JOY_BUTTON_A)
	await _frames(3)
	_ok(cc.stage_idx == st0 + 1, "A takes the focused card and the lifepath moves to its next stage", [st0, cc.stage_idx])
	_ok(_in(cc.window), "focus stays on the creator after the page rebuilds", _fname())
	await _key(KEY_E)
	_ok(cc.page == "discipline" and _in(cc._left), "E steps to Discipline with focus on the page", [cc.page, _fname()])
	await _key(KEY_Q)
	_ok(cc.page == "lifepath", "Q steps back to Lifepath", cc.page)
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	_ok(cc.page == "summary" and _in(cc.window) and not (_focus() is LineEdit), "on Summary focus lands on a choice, not in the name field", [cc.page, _fname()])
	await _key(KEY_DOWN)
	await _key(KEY_UP)
	_ok(_in(cc.window), "arrow keys keep focus inside the creator", _fname())
	var next: Button = cc.find_child("CreatorNextButton", true, false) as Button
	_ok(next != null and next.focus_mode == Control.FOCUS_ALL, "Begin Journey takes focus (reachable by d-pad, pressed by A)")
	root.remove_child(cc)
	cc.free()
	await _frames(3)
	print("PAD_CREATOR_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)
