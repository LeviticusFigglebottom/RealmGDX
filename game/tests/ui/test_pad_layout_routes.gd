extends SceneTree
## Controls pad (docs/CONTROLS.md, docs/cloud/t/CONTROLS_PAD.md): the default pad layout reaches every player action,
## the layered chord tokens work end to end, and prompts follow the device. Real pad and key events only
## (InputEventJoypadButton / InputEventJoypadMotion / InputEventKey through Input.parse_input_event).
##
##   R1  every non-debug action has a standard-pad route (direct, a layer chord, or a pad_route through bound actions);
##       planted faults: heavy_attack unbound, a spell slot moved to a paddle, the dialogue confirm unbound -> named
##   R2  token grammar: chords parse, validate, label ("LB + X"), refuse malformed ones; no bare InputMap event
##   R3  conflicts: the same chord twice, a plain base already taken, a hold action on a layer modifier
##   R4  persistence: a chord survives save/load; a bindings file from before layers loads and keeps today's defaults
##       for what it only carried along, and the player's own pad choice
##   R5  the layers live: LB + X is spell slot 2 (not interact); RB + RT is the heavy blow (not the strike); a tap of
##       LB casts, of View opens the hub; a long hold casts nothing; LB still turns menu tabs at once; the layer card
##   R7  every chord of the layout pressed for real: its own action goes down and no other action of the world does, and a
##       base let go after its modifier does not turn into the plain action; planted: a plain action left on the button
##   R8  a card, a question and a talk hold the focus: RB + A (the whistle) answers none of them and A alone does; B the same with LB + B;
##       planted: the card that hears the A of a chord, as the watch's card did when it took his fine
##   R6  glyphs flip: one pad event and the controls help, the road choice and the interact text name pad buttons
##       within two frames; one key and they name keys again; planted: a label drawn once is caught as stale
##   godot --headless --path game --script res://tests/ui/test_pad_layout_routes.gd   (exit = failures)

const KeyCapT := preload("res://ui/kit/ui_keycap.gd")
const HelpT := preload("res://ui/hud/controls_help.gd")
const InteractionCard := preload("res://ui/interaction_card.gd")

var _passed := 0
var _failed := 0
var _binder: InputBinder


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String, detail: Variant = "") -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % msg)
	else:
		_failed += 1
		print("  FAIL: %s -- %s" % [msg, str(detail)])


func _frames(n := 2) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _btn(b: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = b
	e.pressed = down
	e.pressure = 1.0 if down else 0.0
	Input.parse_input_event(e)


func _axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)


func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)


## Frames until `action` is seen down (or `n` pass); true if it was.
func _seen_down(action: StringName, n := 6) -> bool:
	for _i in n:
		await process_frame
		if Input.is_action_pressed(action):
			return true
	return false


func _router() -> Node:
	return root.get_node_or_null(PadLayers.ROUTER_NAME)


func _run() -> void:
	print("=== test_pad_layout_routes ===")
	root.size = Vector2i(1600, 900)
	# Headless: canvas_items stretch over a window the display server sizes 0 makes every parsed event's transform
	# singular (an engine "det == 0" error per event); the same 1600x900 with no stretch is the player's view.
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var tmp := OS.get_user_data_dir().path_join("pad_layout_routes")
	DirAccess.make_dir_recursive_absolute(tmp)
	for f in DirAccess.get_files_at(tmp):
		DirAccess.remove_absolute(tmp.path_join(f))
	_binder = InputBinder.new(true, "", tmp)
	_binder.apply_slot_to_input_map(0)
	await _frames(2)
	_routes()
	_grammar()
	_conflicts()
	_persist(tmp)
	_binder.reset_slot(0)
	_binder.apply_slot_to_input_map(0)
	await _frames(2)
	await _live()
	await _every_chord()
	await _over_a_card()
	await _glyphs()
	print("=== test_pad_layout_routes: %d passed, %d failed ===" % [_passed, _failed])
	quit(_failed)


# ------------------------------------------------------------------ R7
func _throw(tok: String, down: bool) -> void:
	var ev := InputBinder.gamepad_token_to_event(tok)
	if ev is InputEventJoypadMotion:
		_axis((ev as InputEventJoypadMotion).axis, signf((ev as InputEventJoypadMotion).axis_value) if down else 0.0)
	else:
		_btn((ev as InputEventJoypadButton).button_index, down)


## Every action of open play that is down now.
func _world_down() -> Array:
	var out := []
	for rec: Dictionary in _binder.actions_ordered:
		if "world" in (rec["contexts"] as Array) and InputMap.has_action(String(rec["id"])) and Input.is_action_pressed(String(rec["id"])):
			out.append(String(rec["id"]))
	return out


func _every_chord() -> void:
	var n := 0
	for rec: Dictionary in _binder.actions_ordered:
		var aid := String(rec["id"])
		var parts := InputBinder.pad_chord_parts(rec["gamepad"])
		if parts.is_empty() or String(rec["group"]) == "debug":
			continue
		n += 1
		_throw(parts[0], true)
		await _frames(1)
		_throw(parts[1], true)
		await _frames(1)
		var down := _world_down()
		_throw(parts[0], false)                     # the modifier first: a thumb is not a clock
		var after := []
		var axis := InputBinder.gamepad_token_to_event(parts[1]) as InputEventJoypadMotion
		for i in 3:
			if axis != null:                        # (a trigger on its way back)
				_axis(axis.axis, signf(axis.axis_value) * (0.9 - 0.2 * i))
			await _frames(1)
			after.append_array(_world_down())
		_throw(parts[1], false)
		await _frames(2)
		_ok(down == [aid] and after.is_empty() and _world_down().is_empty(), "R7 %s is %s and nothing else, and no more when %s is let go first" % [rec["gamepad"], aid, parts[0]],
			"down %s, after the modifier %s, at rest %s" % [str(down), str(after), str(_world_down())])
	_ok(n >= 35, "R7 %d chords pressed" % n)
	_throw("JOY_AXIS_TRIGGER_RIGHT", true)
	await _frames(1)
	_ok(_world_down() == ["attack"], "R7 and RT alone strikes again after them", _world_down())
	_throw("JOY_AXIS_TRIGGER_RIGHT", false)
	await _frames(1)
	_btn(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _frames(1)
	var left_on := InputBinder.gamepad_token_to_event("JOY_BUTTON_A")
	InputMap.action_add_event(&"jump", left_on)
	_btn(JOY_BUTTON_A, true)
	await _frames(1)
	_ok(_world_down() == ["jump", "call_horse"], "R7 planted: the jump left on A under RB is seen beside the whistle", _world_down())
	_btn(JOY_BUTTON_A, false)
	await _frames(1)
	InputMap.action_erase_event(&"jump", left_on)
	_btn(JOY_BUTTON_RIGHT_SHOULDER, false)
	await _frames(2)
	_binder.apply_slot_to_input_map(0)


# ------------------------------------------------------------------ R8
## What RB + A, LB + B and then A alone answer on a thing that hands its answers to `got`.
func _three_presses(got: Array) -> Array:
	var out := []
	for press: Array in [[JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_A], [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_B], [JOY_BUTTON_INVALID, JOY_BUTTON_A]]:
		got.clear()
		for b: JoyButton in press:
			if b != JOY_BUTTON_INVALID:
				_btn(b, true)
				await _frames(2)
		for b: JoyButton in [press[1], press[0]]:
			if b != JOY_BUTTON_INVALID:
				_btn(b, false)
				await _frames(2)
		out.append(got.duplicate())
	return out


func _over_a_card() -> void:
	var got := []
	var hear := func(id: String) -> void: got.append(id)
	var card := InteractionCard.new()
	root.add_child(card)
	card.choice_selected.connect(hear)
	card.dismissed.connect(hear.bind("shut"))
	card.configure_card({"title": "The watch", "body": "Words.", "choices": [{"id": "pay", "text": "Pay", "hint": "", "enabled": true}, {"id": "jail", "text": "Jail", "hint": "", "enabled": true}]})
	card.open()
	await _frames(4)
	var on_card := await _three_presses(got)
	_ok(on_card == [[], [], ["pay"]], "R8 a card: RB + A and LB + B answer nothing, A alone pays", on_card)
	PadLayers.planted_answers = true
	got.clear()
	on_card = await _three_presses(got)
	PadLayers.planted_answers = false
	_ok(on_card[0] == ["pay"], "R8 planted: the card that hears a chord's A pays the fine", on_card)
	card.queue_free()
	await _frames(2)
	var q := RoadChoicePanel.new()
	root.add_child(q)
	q.chosen.connect(hear)
	q.configure({"title": "T", "body": "B", "begin": "One", "skip": "Two"})
	q.open()
	await create_timer(RoadChoicePanel.DEAF_S + 0.2).timeout
	var on_q := await _three_presses(got)
	_ok(on_q == [[], [], ["begin"]], "R8 a question: the same", on_q)
	q.queue_free()
	await _frames(2)
	var talk: CanvasLayer = preload("res://dialogue/ui/dialogue_panel.gd").new()
	root.add_child(talk)
	talk.connect(&"choice_selected", func(_npc: int, id: String) -> void:
		got.append(id)
		talk.call(&"close"))                 # (an answer takes the rows away; left standing they would be said again on the release)
	talk.call(&"show_response", {"npc": 7, "speaker": "Marta", "lines": [{"text": "Words."}], "menu": [{"id": "news", "label": "News?"}, {"id": "farewell", "label": "Farewell."}]})
	await _frames(6)
	var on_talk := await _three_presses(got)
	_ok(on_talk == [[], [], ["news"]], "R8 a talk: the same", on_talk)
	talk.queue_free()
	await _frames(2)


# ------------------------------------------------------------------ R1
func _routes() -> void:
	var non_debug := 0
	var layered := 0
	for rec: Dictionary in _binder.actions_ordered:
		if String(rec["group"]) != "debug":
			non_debug += 1
			if InputBinder.is_pad_chord(rec["gamepad"]):
				layered += 1
	var miss := PadLayers.missing_routes(_binder, 0)
	_ok(miss.is_empty() and non_debug >= 90 and layered >= 35,
		"R1 every one of %d non-debug actions has a standard-pad route (%d by a layer chord)" % [non_debug, layered], miss)
	var b := InputBinder.new(true, "", OS.get_user_data_dir().path_join("pad_layout_routes_planted"))
	b.rebind_gamepad(0, "heavy_attack", null)
	_ok(PadLayers.missing_routes(b, 0) == PackedStringArray(["heavy_attack"]), "R1 planted: heavy_attack unbound is named", PadLayers.missing_routes(b, 0))
	b.reset_slot(0)
	b.rebind_gamepad(0, "spell_slot_1", "JOY_BUTTON_PADDLE1", true)
	_ok("spell_slot_1" in PadLayers.missing_routes(b, 0), "R1 planted: a spell slot on a paddle alone (not on every pad) is named")
	b.reset_slot(0)
	b.rebind_gamepad(0, "dialogue_confirm", null)
	var m3 := PadLayers.missing_routes(b, 0)
	_ok("dialogue_choice_1" in m3 and "dialogue_choice_9" in m3 and "dialogue_confirm" in m3,
		"R1 planted: the dialogue confirm unbound breaks the dialogue choices' pad route", m3)
	_ok(_binder.get_action_def("dialogue_choice_1").get("pad_route", []) == ["dialogue_prev", "dialogue_next", "dialogue_confirm"],
		"R1 dialogue choices are reached by moving to the line and confirming (pad_route)")


# ------------------------------------------------------------------ R2
func _grammar() -> void:
	var lbx := "JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_X"
	_ok(InputBinder.is_valid_gamepad_token(lbx) and InputBinder.is_pad_chord(lbx)
		and InputBinder.pad_chord_parts(lbx) == PackedStringArray(["JOY_BUTTON_LEFT_SHOULDER", "JOY_BUTTON_X"])
		and InputBinder.make_pad_chord("JOY_BUTTON_LEFT_SHOULDER", "JOY_BUTTON_X") == lbx, "R2 a chord token parses and is made back")
	_ok(InputBinder.gamepad_token_to_event(lbx) == null and InputBinder.gamepad_chord_events(lbx).size() == 2
		and (InputBinder.gamepad_chord_events(lbx)[1] as InputEventJoypadButton).button_index == JOY_BUTTON_X,
		"R2 a chord is never one bare InputMap event; its two events are given apart")
	var bad := ["JOY_AXIS_TRIGGER_LEFT+JOY_BUTTON_X", "JOY_BUTTON_A+JOY_BUTTON_B+JOY_BUTTON_X", "JOY_BUTTON_X+JOY_BUTTON_X",
		"JOY_BUTTON_BACK+KEY_E", "+JOY_BUTTON_X"]
	var bad_ok := bad.filter(func(t: String) -> bool: return InputBinder.is_valid_gamepad_token(t))
	_ok(bad_ok.is_empty(), "R2 malformed chords are refused (%d kinds)" % bad.size(), bad_ok)
	_ok(InputBinder.human_label(lbx) == "LB + X / Square" and KeyCapT.pad_token_text(lbx) == "LB + X"
		and KeyCapT.pad_token_text("JOY_BUTTON_RIGHT_SHOULDER+JOY_AXIS_RIGHT_Y_NEG") == "RB + R-Stick ↑",
		"R2 chords are named 'LB + X' (cap) and 'LB + X / Square' (settings)", [InputBinder.human_label(lbx), KeyCapT.pad_token_text(lbx)])


# ------------------------------------------------------------------ R3
func _conflicts() -> void:
	var b := InputBinder.new(true, "", OS.get_user_data_dir().path_join("pad_layout_routes_planted"))
	var r1 := b.rebind_gamepad(0, "spell_slot_2", "JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_A")
	_ok(not bool(r1["ok"]) and String(r1.get("conflict_action", "")) == "spell_slot_1", "R3 the same chord twice in one context clashes", r1)
	var r2 := b.rebind_gamepad(0, "sprint", "JOY_BUTTON_LEFT_SHOULDER")
	_ok(not bool(r2["ok"]) and String(r2["code"]) == "conflict", "R3 a hold action (sprint) on a layer modifier (LB) is refused", r2)
	var r3 := b.rebind_gamepad(0, "spell_slot_1", "JOY_BUTTON_LEFT_STICK+JOY_BUTTON_A")
	_ok(not bool(r3["ok"]) and String(r3.get("conflict_action", "")) == "sprint", "R3 a chord on a modifier held for a hold action (L3 sprint) is refused", r3)
	var r4 := b.rebind_gamepad(0, "spell_slot_1", "JOY_BUTTON_RIGHT_SHOULDER+JOY_BUTTON_DPAD_UP", true)
	_ok(bool(r4["ok"]) and String(r4["swapped_with"]) == "warband_follow"
		and String(b.get_effective_binding(0, "warband_follow")["gamepad"]) == "JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_A",
		"R3 a chord swaps with the chord it takes (allow_swap)", r4)
	var r5 := b.rebind_gamepad(0, "open_map", "JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_START")
	_ok(not bool(r5["ok"]) and String(r5.get("conflict_action", "")) == "quick_load", "R3 a chord already taken (LB + Menu) is named", r5)


# ------------------------------------------------------------------ R4
func _persist(tmp: String) -> void:
	var b := InputBinder.new(true, "", tmp)
	b.rebind_gamepad(0, "open_map", "JOY_BUTTON_BACK+JOY_BUTTON_DPAD_LEFT", true)
	b.save_slot(0)
	var b2 := InputBinder.new(true, "", tmp)
	b2.load_slot(0)
	_ok(String(b2.get_effective_binding(0, "open_map")["gamepad"]) == "JOY_BUTTON_BACK+JOY_BUTTON_DPAD_LEFT"
		and String(b2.get_effective_binding(0, "open_character")["gamepad"]) == "JOY_BUTTON_BACK+JOY_BUTTON_DPAD_UP",
		"R4 a chord and its swap survive save and load")
	var cf := ConfigFile.new()
	cf.load(b.bindings_path(0))
	_ok(int(cf.get_value("meta", "pad_layout", 0)) == InputBinder.PAD_LAYOUT_VERSION, "R4 the file says it holds pad layers")
	# A file as the game wrote it before layers: the player moved two keys (H -> J for the horse, Mouse 5 -> K for the
	# heavy blow), which wrote the pad tokens of the day along; and chose Y for the sit by hand.
	var old := ConfigFile.new()
	old.set_value("keys", "call_horse", ["KEY_J"])
	old.set_value("keys", "heavy_attack", ["KEY_K"])
	old.set_value("gamepad", "call_horse", "JOY_BUTTON_TOUCHPAD")
	old.set_value("gamepad", "heavy_attack", "")
	old.set_value("gamepad", "sit", "JOY_BUTTON_Y")
	var old_dir := tmp.path_join("old")
	DirAccess.make_dir_recursive_absolute(old_dir)
	old.save(old_dir.path_join("bindings_0.cfg"))
	var b3 := InputBinder.new(true, "", old_dir)
	var lr := b3.load_slot(0)
	var horse := b3.get_effective_binding(0, "call_horse")
	_ok(bool(lr["loaded"]) and (horse["keys"] as Array) == ["KEY_J"] and String(horse["gamepad"]) == "JOY_BUTTON_RIGHT_SHOULDER+JOY_BUTTON_A"
		and String(b3.get_effective_binding(0, "heavy_attack")["gamepad"]) == "JOY_BUTTON_RIGHT_SHOULDER+JOY_AXIS_TRIGGER_RIGHT"
		and (b3.get_effective_binding(0, "heavy_attack")["keys"] as Array) == ["KEY_K"],
		"R4 an old bindings file loads: its keys kept, the pad tokens it only carried along give way to today's layout", [horse, b3.get_effective_binding(0, "heavy_attack")])
	_ok(String(b3.get_effective_binding(0, "sit")["gamepad"]) == "JOY_BUTTON_Y", "R4 the player's own old pad choice is kept")


# ------------------------------------------------------------------ R5
func _live() -> void:
	var r := _router()
	_ok(r != null and r.get_parent() == root, "R5 one PadLayerRouter under the tree root")
	if r == null:
		return
	# LB held + X: spell slot 2, and not interact.
	_btn(JOY_BUTTON_LEFT_SHOULDER, true)
	await _frames(1)
	_ok(Input.is_action_pressed(&"menu_tab_prev"), "R5 LB still turns a menu tab at once (menu actions are not layered)")
	_btn(JOY_BUTTON_X, true)
	await _frames(1)
	_ok(Input.is_action_pressed(&"spell_slot_2") and not Input.is_action_pressed(&"interact"), "R5 LB + X presses spell slot 2, not interact")
	_ok(KeyCapT.action_caps(&"interact", true) == PackedStringArray(["X"]), "R5 while LB is held, interact's prompt still says X",
		KeyCapT.action_caps(&"interact", true))
	_btn(JOY_BUTTON_X, false)
	_btn(JOY_BUTTON_LEFT_SHOULDER, false)
	var taps0: int = (r.get("taps_fired") as Array).size()
	await _frames(3)
	_ok(not Input.is_action_pressed(&"spell_slot_2") and (r.get("taps_fired") as Array).size() == taps0 and not Input.is_action_pressed(&"cast_bolt"),
		"R5 letting go ends the chord; LB used for a chord casts nothing")
	_btn(JOY_BUTTON_X, true)
	await _frames(1)
	_ok(Input.is_action_pressed(&"interact") and not Input.is_action_pressed(&"spell_slot_2"), "R5 X alone is interact again")
	_btn(JOY_BUTTON_X, false)
	await _frames(1)
	# RB + RT: the heavy blow, and not the strike.
	_btn(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _frames(1)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _frames(1)
	_ok(Input.is_action_pressed(&"heavy_attack") and not Input.is_action_pressed(&"attack"), "R5 RB + RT presses the heavy blow, not the strike")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_btn(JOY_BUTTON_RIGHT_SHOULDER, false)
	await _frames(2)
	_ok(not Input.is_action_pressed(&"heavy_attack") and not Input.is_action_pressed(&"shove"), "R5 RB used for a chord does not shove")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _frames(1)
	_ok(Input.is_action_pressed(&"attack"), "R5 RT alone strikes")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _frames(1)
	# Taps.
	_btn(JOY_BUTTON_LEFT_SHOULDER, true)
	await _frames(1)
	_ok(not Input.is_action_pressed(&"cast_bolt"), "R5 LB going down casts nothing yet")
	_btn(JOY_BUTTON_LEFT_SHOULDER, false)
	_ok(await _seen_down(&"cast_bolt"), "R5 a tap of LB casts (on the release)")
	await _tap_delay(r)
	await _frames(4)
	_ok(not Input.is_action_pressed(&"cast_bolt"), "R5 the tapped cast lets go by itself")
	_btn(JOY_BUTTON_BACK, true)
	await _frames(1)
	_btn(JOY_BUTTON_BACK, false)
	_ok(await _seen_down(&"open_inventory"), "R5 a tap of View opens the satchel")
	await _frames(4)
	# A long hold: the layer card shows, and letting go alone fires nothing.
	_btn(JOY_BUTTON_LEFT_SHOULDER, true)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < PadLayers.TAP_MAX_MSEC + 150:
		await process_frame
	var hint: Node = r.get_node_or_null("PadLayerHint")
	var lines: PackedStringArray = hint.call(&"lines") if hint != null else PackedStringArray()
	_ok(hint != null and bool(hint.get("visible")) and lines.size() == PadLayers.layer_of(JOY_BUTTON_LEFT_SHOULDER).size()
		and lines.size() >= 8 and String(lines[0]).begins_with("A ") and String(lines[0]).ends_with(String(_binder.get_action_def("spell_slot_1")["label"])),
		"R5 held a moment, LB shows its layer card (%d rows)" % lines.size(), lines)
	_btn(JOY_BUTTON_LEFT_SHOULDER, false)
	var cast := await _seen_down(&"cast_bolt", 4)
	_ok(not cast, "R5 LB held long and let go alone casts nothing")
	await _frames(1)
	_ok(hint != null and not bool(hint.get("visible")), "R5 the layer card goes with the modifier")


## R7 (L-266): what a tap costs beyond the player's own finger. The act comes in the very frame the button is let go, and
## it stands long enough for a physics tick to see it at any frame rate (planted: a hold counted in frames alone).
func _tap_delay(r: Node) -> void:
	await _frames(6)
	var most := 0
	for hold_ms: int in [0, 60, 120]:
		_btn(JOY_BUTTON_LEFT_SHOULDER, true)
		var t0 := Time.get_ticks_msec()
		await process_frame
		while Time.get_ticks_msec() - t0 < hold_ms:
			await process_frame
		_btn(JOY_BUTTON_LEFT_SHOULDER, false)
		var f0 := Engine.get_process_frames()
		while not Input.is_action_pressed(&"cast_bolt") and Engine.get_process_frames() - f0 < 10:
			await process_frame
		most = maxi(most, Engine.get_process_frames() - f0)
		await _frames(8)
	_ok(most <= 1, "R7 the tap acts in the frame that hears the release (%d frames later at most, for holds of 0, 60 and 120 ms)" % most)
	r.call(&"_fire", &"cast_bolt")
	var row: Array = (r.get("_pending") as Array).back()
	_ok(int(row[2]) - Engine.get_physics_frames() >= 2, "R7 a tapped act stays down over two physics ticks, however fast the frames are")
	row[1] = 0                                   # planted: the frames are over, as they are in 12 ms at 240 a second
	r.call(&"_process", 0.0)
	_ok(not (r.get("_pending") as Array).is_empty(), "R7 planted: with its frames gone and no tick passed it is still held")
	await _frames(8)


# ------------------------------------------------------------------ R6
## The keys a control's caps show now.
func _caps_of(n: Node) -> PackedStringArray:
	var out := PackedStringArray()
	if n == null:
		return out
	for c in n.find_children("*", "Control", true, false):
		if c.get_script() == KeyCapT and String(c.get("key")) != "" and not c.is_queued_for_deletion():
			out.append(String(c.get("key")))
	return out


## Pad -> keys -> pad on one label maker: true when its caps follow within two frames each way.
func _follows(tag: String, read: Callable, pad_want: String, key_want: String) -> bool:
	_btn(JOY_BUTTON_A, true)
	_btn(JOY_BUTTON_A, false)
	await _frames(2)
	var on_pad: PackedStringArray = read.call()
	_key(KEY_SHIFT, true)
	_key(KEY_SHIFT, false)
	await _frames(2)
	var on_keys: PackedStringArray = read.call()
	var ok := pad_want in on_pad and not (key_want in on_pad) and key_want in on_keys and not (pad_want in on_keys)
	if not ok:
		print("    %s: on pad %s, on keys %s" % [tag, str(on_pad), str(on_keys)])
	return ok


func _glyphs() -> void:
	InputDeviceMode.clear()
	_key(KEY_SHIFT, true)
	_key(KEY_SHIFT, false)
	await _frames(1)
	_ok(not InputDeviceMode.is_pad(0), "R6 a key press makes slot 0 a keys player")
	_btn(JOY_BUTTON_A, true)
	await _frames(1)
	_ok(InputDeviceMode.is_pad(0), "R6 one pad button and slot 0 is a pad player within a frame (the router notes every event)")
	_btn(JOY_BUTTON_A, false)
	await _frames(1)

	var help: Control = HelpT.new()
	root.add_child(help)
	help.call(&"bind_scene", &"valley", null, 0)
	help.call(&"show_all")
	await _frames(1)
	_ok(await _follows("help", func() -> PackedStringArray: return _caps_of(help), "LB", "G"),
		"R6 the controls help names LB (cast) on the pad and G on the keys, within two frames of each switch")
	_ok(await _follows("text", func() -> PackedStringArray: return PackedStringArray([KeyCapT.action_text(&"spell_slot_2", KeyCapT.pad_connected())]), "LB + X", "6"),
		"R6 the words name 'LB + X' on the pad and '6' on the keys (UiKeyCap.action_text)")

	var road := RoadChoicePanel.new()
	road.configure({"title": "The road", "body": "Which way?", "begin": "Go on", "skip": "Stay"}, 1.0)
	root.add_child(road)
	road.open()
	await _frames(2)
	_ok(await _follows("road", func() -> PackedStringArray: return _caps_of(road), "A", "1"),
		"R6 the road choice names A (choose) on the pad and the number keys on the keys")
	road.queue_free()

	# Planted: a label that draws its caps once and never again is caught by the same check.
	var stale := Control.new()
	root.add_child(stale)
	stale.add_child(KeyCapT.new(KeyCapT.action_text(&"cast_bolt", KeyCapT.pad_connected())))
	_ok(not await _follows("stale (planted)", func() -> PackedStringArray: return _caps_of(stale), "LB", "G"),
		"R6 planted: a cap drawn once is caught as not following the device")
	stale.queue_free()
	help.queue_free()
	await _frames(1)
