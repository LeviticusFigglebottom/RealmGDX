extends "res://tests/pr/test_take_over_anyone.gd"
## Cloud PR gate (V15), TA09: a lord taken over by keys is met by name and as a lord until the evening.
##   godot --headless --path game --script res://tests/pr/test_take_over_lord.gd   (exit = failures)


func _part() -> void:
	(InputBinder.new(true) as InputBinder).apply_slot_to_input_map(0)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await _menu("lord")
	var who: Dictionary = _everyone()[0]
	var ok := await _begin_as(who)
	var words := _card_words() if ok else ""
	var given := String(who["name"]).get_slice(" ", 0)
	ValleyOrientation.of(v).choose("skip")
	ValleyOrientation.of(v).set_process(false)
	var met := await _meet(3)
	await _to_hour(20.0)
	var eve := await _meet(1, met.keys())
	print("lord %s: %s\n%s\n%s" % [who, words, met, eve])
	var style := String(KnownHere.of(v.session.deeds.ensure(), v.session.deeds.person_of(0)).get("style", ""))
	met.merge(eve)
	u.check(ok and String(who["station"]) == "rule" and words.contains(String(who["name"])) and strange.search(words) == null and met.size() == 4 and style in ["my lady", "my lord"]
		and met.values().all(func(s: Array) -> bool: return String(s[0]).contains(given) and strange.search(String(s[1])) == null), "TA09 a lord to the evening", [who["name"], style, met.size()])
	await _leave()
