extends "res://tests/ui/test_keys_come_back.gd"
## The owner of the keys and its watch (playtest 3, A9), in the real inn. Real keys for the walk.
##   KO1  who has the keys is told by name: a page, the pause menu
##   KO2  a page whose flag stays up though the page is gone lets go within three seconds, and is named (planted: the flag alone)
##   KO3  a controller left deaf by nobody hears again; a tree left standing with no menu goes on (both planted)
##   KO4  a page that does stand keeps the keys, and the pause menu the world, however long
##   KO5  a click pressed and let go inside one long frame is a blow; a jump is a jump
##   godot --headless --path game --script res://tests/ui/test_keys_owner.gd


func _wait(s: float) -> void:
	await create_timer(s, true).timeout


func _alone() -> void:
	_row += 1
	var o := KeysOwner.of(_pc())
	o.watch_nameless = true                      # as in the played game
	var told: Array[StringName] = []
	o.given_back.connect(func(n: StringName) -> void: told.append(n))
	await _key(KEY_I)
	_ok("KO1", o.names() == ([&"screens"] as Array[StringName]), "the pack holds the keys by its name", str(o.names()))
	await _wait(4.0)
	_ok("KO4", _open() and told.is_empty() and not _pc().input_enabled, "and keeps them while it stands", str(told))
	await _shut()
	await _key(KEY_ESCAPE)
	await _wait(4.0)
	_ok("KO4", _menu().visible and paused and told.is_empty(), "the pause menu keeps the world standing", str(told))
	await _shut()
	_hud().set(&"_codex_open", true)
	await _frames(3)
	_ok("KO2", o.names() == ([&"codex"] as Array[StringName]) and not _pc().input_enabled, "planted: the codex's flag is up and no codex stands", str(o.names()))
	await _wait(3.0)
	_ok("KO2", told == ([&"codex"] as Array[StringName]) and _pc().input_enabled and not _hud().is_codex_open(), "it is named and lets go", str(told))
	await _check("KO2", "and he walks")
	told.clear()
	var bare := PlayerController.new()
	root.add_child(bare)
	KeysOwner.of(bare).watch_nameless = true
	bare.input_enabled = false
	await _wait(3.0)
	_ok("KO3", bare.input_enabled, "planted: a controller left deaf, held by nobody, hears again")
	bare.queue_free()
	paused = true
	await _wait(3.0)
	_ok("KO3", told == ([&"the pause"] as Array[StringName]) and not paused, "planted: the tree stands with no menu open; it goes on", str(told))
	paused = false
	told.clear()
	await _check("KO3", "and he walks")
	# one long frame: the press and the letting go lie between two polls
	var a := _pc().actor
	await _on_his_feet()
	await _ticks(60)
	var was := a.fsm.swing_id
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		Input.parse_input_event(ev)
	await _ticks(40)
	_ok("KO5", a.fsm.swing_id > was, "a click within one frame is a blow", "swings %d, then %d" % [was, a.fsm.swing_id])
	await _ticks(120)
	var y := a.global_position.y
	var top := y
	_put(KEY_SPACE, true)
	_put(KEY_SPACE, false)
	for _i in 40:
		await _ticks(1)
		top = maxf(top, a.global_position.y)
	_ok("KO5", top > y + 0.15, "a jump within one frame is a jump", "%.2f m" % (top - y))
