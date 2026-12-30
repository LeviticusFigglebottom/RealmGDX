extends "res://tests/ui/test_keys_come_back.gd"
## The owner of the keys and its watch (playtest 3, A9), in the real inn. Real keys for the walk.
##   KO1  who has the keys is told by name: a page, the pause menu
##   KO2  a page whose flag stays up though the page is gone lets go within three seconds, and is named (planted: the flag alone)
##   KO3  a controller left deaf by nobody hears again; a tree left standing with no menu goes on (both planted)
##   KO4  a page that does stand keeps the keys, and the pause menu the world, however long
##   KO5  with two talk panels on the HUD (the valley has the valley's and the town's) the first one keeps the keys while it is open,
##        and gives them back when it shuts; a second that opens and shuts beside it changes nothing
##   KO6  the one card and two that ask on it: the second takes it over, the first holds nothing any more, and it shuts for both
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
	await _two_talks(o, told)
	await _two_askers(o, told)


## Two panels a talk may open in, both on this HUD.
func _talks() -> Array[PanelContainer]:
	var out: Array[PanelContainer] = []
	for i in 2:
		var p := PanelContainer.new()
		p.visible = false
		root.add_child(p)
		_hud().connect_dialogue_panel(p)
		out.append(p)
	return out


func _two_talks(o: KeysOwner, told: Array[StringName]) -> void:
	told.clear()
	var talks := _talks()
	talks[0].visible = true
	w.call(&"sync_modal_input_state")
	await _wait(4.0)
	_ok("KO5", o.names().has(&"talk panel") and not _pc().input_enabled and told.is_empty(), "two talk panels, the first open: it keeps the keys", "%s, given back %s" % [o.names(), told])
	talks[1].visible = true
	await _frames(3)
	talks[1].visible = false
	w.call(&"sync_modal_input_state")
	await _frames(3)
	_ok("KO5", _hud().is_dialogue_open() and not _pc().input_enabled, "the second opens and shuts beside it: the first still has them", str(o.names()))
	talks[0].visible = false
	w.call(&"sync_modal_input_state")
	await _frames(6)
	_ok("KO5", _pc().input_enabled and not o.names().has(&"talk panel") and told.is_empty(), "it shuts and he has them again", "%s, given back %s" % [o.names(), told])
	for p: PanelContainer in talks:
		p.queue_free()
	await _frames(3)


func _two_askers(o: KeysOwner, told: Array[StringName]) -> void:
	told.clear()
	var ask: Array[InteractionCardPresenter] = []
	for i in 2:
		var pr := InteractionCardPresenter.new()
		root.add_child(pr)
		pr.bind(_hud(), 0)
		ask.append(pr)
		pr.present({"title": "Question %d" % i, "body": "Asked.", "choices": [{"id": "yes", "label": "Yes"}]})
	w.call(&"sync_modal_input_state")
	_ok("KO6", not ask[0].is_open() and ask[1].is_open(), "two ask on the one card: the first holds nothing any more")
	await _wait(4.0)
	_ok("KO6", o.names() == ([&"card"] as Array[StringName]) and not _pc().input_enabled and told.is_empty(), "the second keeps the keys while it stands", "%s, given back %s" % [o.names(), told])
	ask[0].dismiss()
	_ok("KO6", _hud().is_interaction_card_open(), "the first that lets go does not shut the second's card")
	ask[1].dismiss()
	w.call(&"sync_modal_input_state")
	await _frames(6)
	_ok("KO6", _pc().input_enabled and o.names().is_empty() and told.is_empty(), "it shuts and he has them again", "%s, given back %s" % [o.names(), told])
	for pr: InteractionCardPresenter in ask:
		pr.queue_free()
	await _frames(3)
