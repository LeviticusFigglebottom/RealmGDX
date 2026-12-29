extends "res://tests/ui/test_keys_come_back.gd"
## Playtest 3, A9: who rests, has yielded or sits on the ground reads so for as long as it lasts, with the key that ends it. Real keys.
##   SL1  sitting on the ground (X), four seconds later still; a step, and the line is gone and he walks
##   SL2  a surrender (Y held), the same
##   SL3  a rest at the inn (N), the same
##   SL4  before all this, nothing of the kind stands there
##   godot --headless --path game --script res://tests/ui/test_settled_line.gd -- where=valley


const ScreenWords := preload("res://ui/kit/screen_words.gd")


func _line() -> String:
	return String((w.get(&"hud") as Object).get(&"_prompt").text) if where == "flagon" else String((w.get(&"hud") as Object).get(&"_prompt_text"))


func _told(gid: String, key: StringName) -> void:
	var words := ScreenWords.w(key)
	await _ticks(30)
	var soon := _line()
	await create_timer(4.0).timeout
	_ok(gid, soon.contains(words) and _line().contains(words), "\"%s\" stands there at once and after four seconds" % words, "\"%s\", then \"%s\"" % [soon, _line()])


func _alone() -> void:
	_row += 1
	var all := [&"hud.settled.sitting", &"hud.settled.yielded", &"hud.settled.resting"]
	_ok("SL4", all.all(func(k: StringName) -> bool: return not _line().contains(ScreenWords.w(k))), "nothing of the kind before", _line())
	for r: Array in [["SL1", KEY_X, 2, all[0]], ["SL2", KEY_Y, 90, all[1]], ["SL3", KEY_N, 2, all[2]]]:
		if r[0] == "SL3" and where != "flagon":
			continue                                    # the valley asks on its wait card
		await _key(r[1], r[2])
		await _told(r[0], r[3])
		await _key(KEY_W, 40)
		await _ticks(20)
		_ok(r[0], not _line().contains(ScreenWords.w(r[3])), "a step, and it is gone", _line())
		await _check(r[0], "and he walks")
