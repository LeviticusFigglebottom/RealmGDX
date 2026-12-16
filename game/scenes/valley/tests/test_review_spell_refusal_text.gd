extends SceneTree
## Review (b-review, finding F2): the Living Valley toasted MagicSystem's refusal reason as is ("The spell fizzles:
## too many cells (120 > 50)." / "op paint not available yet (p2)."). ValleySpellCaster.refusal_line turns every
## reason MagicSystem can give into a line for the player. Headless:
##   godot --headless --path game --script res://scenes/valley/tests/test_review_spell_refusal_text.gd

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	print("=== review: spell refusal lines are written for players ===")
	# Every reason MagicSystem returns or emits, read from its source so a new reason is checked too.
	var src := FileAccess.get_file_as_string("res://magic/magic_system.gd")
	var re := RegEx.create_from_string("(?:return|cast_refused\\.emit\\([^\\n]*?,[^\\n]*?,)\\s*\"([^\"]+)\"")
	var reasons: Array[String] = []
	for m in re.search_all(src):
		var r := m.get_string(1).replace("%s", "paint").replace("%d", "120")
		if r != "not a cast" and r != "BUBL" and r != "MATR" and not reasons.has(r):
			reasons.append(r)
	_ok(reasons.size() >= 6, "MagicSystem's refusal reasons were found", str(reasons))
	var digit := RegEx.create_from_string("[0-9_()<>]")
	for r in reasons:
		var line := ValleySpellCaster.refusal_line(r)
		_ok(line != "The spell fizzles." and digit.search(line) == null and not line.contains("cells") and not line.contains(" op "),
			"'%s' reads as a player line" % r, line)
	_ok(ValleySpellCaster.refusal_line("something new") == "The spell fizzles.", "an unknown reason still gives a plain line")
	var lv := FileAccess.get_file_as_string("res://scenes/valley/living_valley.gd")
	_ok(lv.contains("ValleySpellCaster.refusal_line(why)") and not lv.contains("\"The spell fizzles: %s.\""),
		"the valley's toast uses refusal_line, not the raw reason")
	print("RESULT: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
