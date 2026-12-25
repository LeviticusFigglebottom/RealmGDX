extends "res://tests/pr/test_take_over_anyone.gd"
## Cloud PR gate (V15), TA10: a servant taken over by keys has the house he serves, his own people and his day's work.
##   godot --headless --path game --script res://tests/pr/test_take_over_servant.gd   (exit = failures)


func _part() -> void:
	(InputBinder.new(true) as InputBinder).apply_slot_to_input_map(0)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await _menu("servant")
	var who: Dictionary = _first("servant")
	var ok := await _begin_as(who)
	var words := _card_words() if ok else ""
	await _frames(40)
	var rec := TownDuty.record(v)
	ValleyOrientation.of(v).set_process(false)
	var met := await _meet(2)
	print("servant %s: %s\n%s" % [who, words, met])
	var given := String(who["name"]).get_slice(" ", 0)
	u.check(ok and words.contains("servant in the house of " + String(who["master"])) and not rec.is_empty() and TownDuty.lord_of(v) == String(who["master"]) and (words.contains("share a roof") or words.contains("nobody at home"))
		and met.size() == 2 and met.values().all(func(s: Array) -> bool: return String(s[0]).contains(given) and strange.search(String(s[1])) == null), "TA10 a servant, his house and his own people", [who, rec, TownDuty.lord_of(v)])
	await _leave()
