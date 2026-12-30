extends "res://tests/ui/test_keys_come_back.gd"
## Playtest 3, A9: the holds beside the pages. In the inn; in the valley by test_keys_photo_valley.
##   PH1  photo mode opened from the pause menu, by its button, and shut by Esc: he walks
##   PH2  the hearth's card and a tale's card shut: nothing of theirs keeps the mouse (inn)
##   PH3  what holds him and goes without a word (the road) gives the keys back within 10 frames (valley's own watch)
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
	w.on_the_road = true
	await _frames(6)
	var deaf := not _pc().input_enabled
	w.on_the_road = false
	await _frames(10)
	_ok("PH3", deaf and _pc().input_enabled, "the road takes him and lets him go without a word: he hears the keys again", "deaf before: %s" % deaf)
	await _deaf_scene()
	await _sway()


## A scene that hears nothing of its HUD's photo mode and has its keys off when it opens (a menu stands over it).
class DeafScene extends Node3D:
	var player_ctrl: PlayerController


func _deaf_scene() -> void:
	var sc := DeafScene.new()
	sc.player_ctrl = PlayerController.new()
	sc.add_child(sc.player_ctrl)
	root.add_child(sc)
	var h := WorldHudOrchestrator.new()
	h.allow_photo_mode = true
	sc.add_child(h)
	await _frames(3)
	sc.player_ctrl.input_enabled = false
	h.enter_photo_mode()
	var on := h.is_photo_mode_open()
	h.exit_photo_mode()
	_ok("PH1", on and not h.is_photo_mode_open() and sc.player_ctrl.input_enabled, "opened over a menu, in a scene that does not listen: the keys are on when it shuts", "it opened: %s" % on)
	sc.queue_free()
	await _frames(3)


## A talk whose speaker stands still: the valley's people have no bodies without a window. The picture is the game's own.
class Still extends ResidentTalk:
	var body: Node3D
	var face := Vector3.ZERO

	func is_open() -> bool:
		return true

	func _player_body() -> Node3D:
		return body

	func _speaker() -> Dictionary:
		return {"face": face, "yaw": 0.0, "turn": 0.6, "others": [], "skip": [] as Array[RID]}


func _sway() -> void:
	var a := _pc().actor
	var tk := Still.new()
	tk.set_process(false)
	tk.body = a
	tk.face = a.global_position + Vector3(0.0, 1.5, -1.6)
	tk.talking = 1
	tk.talking_key = "still"
	tk.panel = DialoguePanel.new()
	tk.add_child(tk.panel)
	w.add_child(tk)
	tk._tick_lens()
	if not _ok("PH4", not tk.shot.is_empty(), "a talk has its picture"):
		return
	var at: Vector3 = tk.shot["at"]
	var stood := a.global_position
	var made := 0
	var was := tk._shot_me
	for step: float in [-0.28, 0.0, 0.14, -0.14, 0.28]:
		a.global_position = stood + Vector3(step, 0.0, step)
		tk._tick_lens()
		made += int(tk._shot_me != was)
		was = tk._shot_me
	_ok("PH4", made == 0 and at == tk.shot["at"], "he sways and the picture stands", "made anew %d times" % made)
	a.global_position = stood + Vector3(1.2, 0.0, 0.0)
	tk._tick_lens()
	_ok("PH4", tk._shot_me.distance_to(a.global_position) < 0.01, "control: he goes 1.2 m and it is made anew")
	a.global_position = stood
	tk.queue_free()
	await _frames(3)
