extends "res://tests/ui/test_keys_owner.gd"
## The owner of the keys in the open valley, where two of a kind can stand: a trade out of a talk.
##   KO7  a trade opened over a talk (the first of the panels) and shut again leaves the keys with the talk; a second trade
##        opened over the first takes its place, and when it shuts nothing is left holding
##   godot --headless --path game --script res://tests/ui/test_keys_owner_valley.gd


func _init() -> void:
	where = "valley"


func _alone() -> void:
	_row += 1
	var o := KeysOwner.of(_pc())
	o.watch_nameless = true
	var told: Array[StringName] = []
	o.given_back.connect(func(n: StringName) -> void: told.append(n))
	var gear: ValleyGear = w.get(&"valley_gear")
	var place: int = (w.get(&"session") as ValleySession).active_settlement_id
	var talks := _talks()
	talks[0].visible = true
	w.call(&"sync_modal_input_state")
	var first := gear.open_chest(place)
	await _wait(4.0)
	_ok("KO7", o.names().has(&"exchange") and o.names().has(&"talk panel") and told.is_empty(), "a trade out of a talk: both have the keys", "%s, given back %s" % [o.names(), told])
	first.close()
	await _wait(3.0)
	_ok("KO7", o.names() == ([&"talk panel"] as Array[StringName]) and not _pc().input_enabled and told.is_empty(), "the trade shuts and the talk has them still", "%s, given back %s" % [o.names(), told])
	talks[0].visible = false
	w.call(&"sync_modal_input_state")
	first = gear.open_chest(place)
	await _frames(3)
	var second := gear.open_chest(place)
	await _wait(3.0)
	_ok("KO7", not is_instance_valid(first) and o.names() == ([&"exchange"] as Array[StringName]) and told.is_empty(), "a second trade takes the first one's place", "%s, given back %s" % [o.names(), told])
	second.close()
	await _frames(6)
	_ok("KO7", _pc().input_enabled and o.names().is_empty() and told.is_empty(), "it shuts and nothing holds them", "%s, given back %s" % [o.names(), told])
	await _check("KO7", "and he walks")
	for p: PanelContainer in talks:
		p.queue_free()
	await _frames(3)
