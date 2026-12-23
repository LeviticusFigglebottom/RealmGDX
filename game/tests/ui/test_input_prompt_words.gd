extends SceneTree
## Controls (words, cloud T): no key's name in a sentence. Sentences write the action ("[@interact]") and InputPrompt
## shows the key or pad button the player has for it NOW (docs/cloud/t/CONTROLS_WORDS.md). From New Journey (wizard
## by button presses) into the Living Valley:
##
##   IW1  at the Flagon's door the HUD prompt's text is the action marker and its key cap reads the bound key (E)
##   IW2  a codex line ("Press [@open_travel] ...") and a toast ("[@interact] ...") read the bound keys
##   IW3  rebind interact to G (InputBinder.rebind_keys + apply_slot_to_input_map): the prompt already up, a live
##        world sign and the next toast read G, with no walk away and back
##   IW4  a pad press (InputEventJoypadButton through Input.parse_input_event): the prompt's cap, the live sign and
##        the codex line read the pad buttons (X for interact on the Xbox layout)
##   IW5  a key press: back to keys
##   IW6  an action bound to nothing reads "(unbound: <its label>)", never a raw id
##   IW7  planted fault: a sign written with a hard-coded "[E]" does not follow the rebind, and the check that every
##        sign names the present key catches it
##
## The device of a slot follows its last event through InputDeviceMode.note_event. Until the controls core mounts its
## own event feeder in the game, this test mounts a one-line forwarder (Forwarder below) for the real parsed events.
##   godot --headless --path game --script res://tests/ui/test_input_prompt_words.gd   (exit = failures)

const LJ := preload("res://tests/life/life_journey.gd")
const KeyCap := preload("res://ui/kit/ui_keycap.gd")

var checks := 0
var fails := 0


class Forwarder extends Node:
	func _input(ev: InputEvent) -> void:
		InputDeviceMode.note_event(ev, 0)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n := 3) -> void:
	for _i in n:
		await process_frame


func _pad_press(btn: JoyButton) -> void:
	for p: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = btn
		e.pressed = p
		Input.parse_input_event(e)
		await process_frame
	await _frames(2)


func _key_press(code: Key) -> void:
	for p: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = p
		Input.parse_input_event(e)
		await process_frame
	await _frames(2)


## Every bracketed cap in `text` is one of the present caps of `actions` on the slot's device.
static func names_present(text: String, actions: Array) -> bool:
	var pad := InputDeviceMode.is_pad(0)
	var caps: Array = []
	for a: StringName in actions:
		caps.append("[%s]" % InputPrompt.key_for(a, 0))
	var re := RegEx.new()
	re.compile("\\[[^\\]@]+\\]")
	var found := re.search_all(text)
	if found.is_empty():
		return false
	for m: RegExMatch in found:
		if not caps.has(m.get_string()):
			return false
	return pad == InputDeviceMode.is_pad(0)


func _run() -> void:
	print("=== test_input_prompt_words ===")
	InputDeviceMode.clear()
	var j: Dictionary = await LJ.begin(self, "input_prompt_words")
	var v: LivingValley = j.get("v")
	_gate("IW0", bool(j.get("ok", false)), "New Journey (wizard by button presses) boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		_end(j)
		return
	var fwd := Forwarder.new()
	root.add_child(fwd)
	var binder := InputBinder.new(true)
	binder.apply_slot_to_input_map(0)
	await _key_press(KEY_SHIFT)   # the player is on keys
	var hud := v.hud

	# ---- IW1 the Flagon's door
	var door := FlagonDoor.of(v)
	var e := door.entry()
	var outside: Vector3 = e.get("outside", Vector3.INF)
	var od: Vector3 = e.get("out_dir", Vector3.ZERO)
	v.player_actor.global_position = outside + Vector3(0.0, 0.05, 0.0)
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = atan2(-od.x, -od.z)
	v.player_actor.rotation.y = v.player_actor.face_yaw
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	for _i in 6:
		await physics_frame
		await process_frame
	var cap0 := String(hud._prompt_key.key)
	_gate("IW1", hud.is_prompt_visible() and hud.prompt_text().begins_with("[@interact] ") and cap0 == KeyCap.action_text(&"interact")
		and cap0 == "E" and not String(hud._prompt_lbl.text).contains("["),
		"the door's prompt is written as the action; its cap reads the bound key", "text='%s' cap='%s' words='%s'" % [hud.prompt_text(), cap0, hud._prompt_lbl.text])

	# ---- IW2 a codex line and a toast
	var codex := WorldCodexModel.new(1, null, true, "", true, true)   # the almanac chapter, as the game opens it
	var ent := codex.get_entry_for_slot(0, "alman:w9_cross_realm_waypost")
	var hint := String(ent.get("fog_hint", ""))
	hud.show_toast("[@interact] to knock at the Flagon")
	await _frames(2)
	var toast := String(hud._status_toast_lbl.text)
	_gate("IW2", hint.begins_with("Press [F7] ") and toast.begins_with("[E] to knock") and not hint.contains("[@"),
		"a codex line and a toast read the bound keys", "codex='%s' toast='%s'" % [hint.left(40), toast])

	# A live world sign (Label3D, as the stations' billboards) and the planted sign written with a fixed "[E]".
	var sign := Label3D.new()
	v.add_child(sign)
	InputPrompt.live(sign, "Archery Butts\n[@interact] Shoot")
	var planted := Label3D.new()
	v.add_child(planted)
	planted.text = "Archery Butts\n[E] Shoot"
	await _frames(2)

	# ---- IW3 rebind interact to G
	var rb: Dictionary = binder.rebind_keys(0, "interact", ["KEY_G"], true)
	binder.apply_slot_to_input_map(0)
	await _frames(3)
	var cap1 := String(hud._prompt_key.key)
	hud.show_toast("[@interact] to knock again")
	await _frames(2)
	var toast1 := String(hud._status_toast_lbl.text)
	_gate("IW3", bool(rb.get("ok", false)) and cap1 == "G" and sign.text == "Archery Butts\n[G] Shoot" and toast1.contains("[G] to knock again")
		and names_present(sign.text, [&"interact"]),
		"after a rebind the prompt already up, the live sign and the next toast read G", "cap='%s' sign='%s' toast='%s'" % [cap1, sign.text.replace("\n", " | "), toast1.replace("\n", " | ")])

	# ---- IW7 planted fault: the fixed "[E]" sign no longer names the present key, and the check catches it
	_gate("IW7", not names_present(planted.text, [&"interact"]) and names_present(sign.text, [&"interact"]),
		"planted fault: a sign with a hard-coded [E] is caught (it says E, the key is G)", "planted='%s'" % planted.text.replace("\n", " | "))

	# ---- IW4 a pad press
	await _pad_press(JOY_BUTTON_DPAD_UP)
	var cap2 := String(hud._prompt_key.key)
	var ent2 := codex.get_entry_for_slot(0, "alman:w9_cross_realm_waypost")
	var pad_interact := KeyCap.action_text(&"interact", true)
	_gate("IW4", InputDeviceMode.is_pad(0) and pad_interact == "X" and cap2 == "X" and sign.text == "Archery Butts\n[X] Shoot"
		and names_present(sign.text, [&"interact"]) and String(ent2.get("fog_hint", "")).begins_with("Press [%s] " % KeyCap.action_text(&"open_travel", true)),
		"after a pad press the prompt's cap, the live sign and the codex read the pad's buttons", "cap='%s' sign='%s' codex='%s'" % [cap2, sign.text.replace("\n", " | "), String(ent2.get("fog_hint", "")).left(50)])

	# ---- IW5 back to keys
	await _key_press(KEY_SHIFT)
	await _frames(2)
	_gate("IW5", not InputDeviceMode.is_pad(0) and String(hud._prompt_key.key) == "G" and sign.text == "Archery Butts\n[G] Shoot",
		"a key press turns every prompt back to keys", "cap='%s' sign='%s'" % [String(hud._prompt_key.key), sign.text.replace("\n", " | ")])

	# ---- IW6 unbound
	var saved := InputMap.action_get_events(&"open_travel")
	InputMap.action_erase_events(&"open_travel")
	var unb := InputPrompt.fill("Press [@open_travel] to travel")
	for ev: InputEvent in saved:
		InputMap.action_add_event(&"open_travel", ev)
	var lbl := InputPrompt.action_label(&"open_travel")
	_gate("IW6", unb == "Press (unbound: %s) to travel" % lbl and lbl != "" and lbl != "open_travel",
		"an action bound to nothing reads (unbound: <label>), never a raw id", unb)

	binder.reset_slot(0)
	binder.apply_slot_to_input_map(0)
	sign.queue_free()
	planted.queue_free()
	fwd.queue_free()
	_end(j)


func _end(j: Dictionary) -> void:
	print("INPUT_PROMPT_WORDS_SUMMARY: checks=%d fails=%d" % [checks, fails])
	await LJ.finish(self, j)
	quit(fails)
