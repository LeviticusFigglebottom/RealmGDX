extends "res://tests/ui/test_keys_come_back.gd"
## Playtest 3, A9: the holds beside the pages. In the inn; in the valley by test_keys_photo_valley.
##   PH1  photo mode opened from the pause menu, by its button, and shut by Esc: he walks
##   PH2  the hearth's card and a tale's card shut: nothing of theirs keeps the mouse (inn)
##   PH3  a page that goes without a word gives the keys back within 10 frames (valley's own watch)
##   PH4  the picture of a talk does not cut while he sways over the old 0.4 m grid, and does when he goes 1.2 m (valley)
##   godot --headless --path game --script res://tests/ui/test_keys_photo.gd


func _photo_button() -> BaseButton:
	for n: Node in root.find_children("*", "BaseButton", true, false):
		if String(n.name) in ["PhotoModeButton", "ArchPhoto"] and (n as BaseButton).is_visible_in_tree():
			return n as BaseButton
	return null


func _held() -> Array:
	return MouseCaptureOwner.of(w).get("_reasons").map(func(r: Dictionary) -> String: return String(r["reason"]))


func _alone() -> void:
	_row += 1
	await _key(KEY_ESCAPE)
	var b := _photo_button()
	_ok("PH1", b != null, "the pause menu offers photo mode")
	if b != null:
		b.pressed.emit()
		await _frames(6)
		_ok("PH1", _hud().is_photo_mode_open() and not _pc().input_enabled, "it opens, and the hero stands still for it")
		await _key(KEY_ESCAPE)
		await _frames(4)
		_ok("PH1", not _hud().is_photo_mode_open(), "Esc shuts it")
		await _check("PH1", "and he walks")
	if where == "flagon":
		for card: String in ["station", "tales_gear"]:
			if card == "station":
				w.action_open_inn_activity("taproom_hearth", 0)
			else:
				w.action_open_inn_tales_gear("inn_peddler_pack", 0)
			await _frames(6)
			var on := _held()
			if card == "station":
				w.action_close_inn_activity()
			else:
				w.action_close_inn_tales_gear()
			await _frames(6)
			_ok("PH2", on.has(card) and _held().is_empty(), "%s: it frees the mouse, and then gives it back" % card, "%s, then %s" % [on, _held()])
			await _check("PH2", "and he walks")
		return
	_menu().visible = true
	await _frames(6)
	var deaf := not _pc().input_enabled
	_menu().visible = false
	await _frames(10)
	_ok("PH3", deaf and _pc().input_enabled, "the pause menu goes without a word: he hears the keys again", "deaf before: %s" % deaf)
	_right()
	await _frames(10)
	var tk: ResidentTalk = null
	for n: Node in root.find_children("*", "Node", true, false):
		if n is ValleyTalk and not n is SettlementTalk:
			tk = n as ResidentTalk
	var keys := tk._candidates()
	if not _ok("PH4", not keys.is_empty(), "there is somebody to talk to"):
		return
	var a := _pc().actor
	var from := a.global_position
	keys.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return (p["pos"] as Vector3).distance_to(from) < (q["pos"] as Vector3).distance_to(from))
	var opened := false
	for c: Dictionary in keys.slice(0, 6):
		a.global_position = (c["pos"] as Vector3) + Vector3(1.4, 0.1, 0.0)
		await _ticks(10)
		var id := tk._person_for(c)
		tk.talking_key = String(c["key"])
		if id != 0 and not tk.talk_to(id).is_empty():
			await _ticks(12)
			opened = not tk.shot.is_empty()
			if opened:
				break
	if not _ok("PH4", opened, "a talk is open and has its picture"):
		return
	var at: Vector3 = tk.shot["at"]
	var stood := a.global_position
	var face := tk._shot_face
	var most := 0.0
	for step: float in [-0.28, 0.0, 0.14, -0.14, 0.28]:
		a.global_position = stood + Vector3(step, 0.0, step)
		tk._tick_lens()
		most = maxf(most, at.distance_to(tk.shot["at"]) if tk._shot_face == face else 0.0)
	_ok("PH4", most < 0.001, "he sways and the picture stands", "%.3f m" % most)
	a.global_position = stood + Vector3(1.2, 0.0, 0.0)
	tk._tick_lens()
	_ok("PH4", tk._shot_me.distance_to(a.global_position) < 0.01, "control: he goes 1.2 m and it is made anew")
	a.global_position = stood
	await _shut()
	a.global_position = from
