extends SceneTree
## Lane scenes: the inn's ambient gestures read as prose, never as stage directions (headless, instant).
##   godot --headless --path game --script res://scenes/inn/tests/test_inn_captions_prose.gd

const C := preload("res://scenes/inn/inn_captions.gd")

var _passed := 0
var _failed := 0


func _ok(tag: String, got: Variant, want: Variant) -> void:
	if got == want:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, str(got)])
	else:
		_failed += 1
		printerr("  [FAIL][%s] got '%s' want '%s'" % [tag, str(got), str(want)])
		print("  [FAIL][%s] got '%s' want '%s'" % [tag, str(got), str(want)])


func _initialize() -> void:
	print("== test_inn_captions_prose ==")
	_ok("tell", C.tell_prose("Mags", "stare"), "Mags watches you.")
	_ok("tell_unknown", C.tell_prose("Pip", "tap_foot"), "Pip tap foot.")
	_ok("gesture", C.bark_line("Wendel", "*fidgets*"), ["Wendel fidgets.", ""])
	_ok("gesture_caps", C.bark_line("Mags", "*Peers at your gear*"), ["Mags peers at your gear.", ""])
	_ok("aside_dropped", C.bark_line("Brannoc", "Truly, truly, *fidgets* Mind, that's worth a penny, that is."),
		["Truly, truly, Mind, that's worth a penny, that is.", "Brannoc"])
	_ok("aside_end", C.bark_line("Marta", "Gods' teeth, *hums a little tune*"), ["Gods' teeth.", "Marta"])
	_ok("sing_kept", C.bark_line("Pip", "*sings* Tra-la, tra-lee..."), ["Tra-la, tra-lee...", "Pip"])
	_ok("plain", C.bark_line("Hari", "...Not near the water."), ["...Not near the water.", "Hari"])
	_ok("caption_line", C.caption_line("Wendel: *whittles a spoon that will never be finished*"),
		"Wendel whittles a spoon that will never be finished.")
	_ok("caption_line_mixed", C.caption_line("Tobble: *sips* Good ale, this."), "Tobble: Good ale, this.")
	for s: String in [C.tell_prose("Mags", "stare"), C.caption_line("Wendel: *fidgets*")]:
		_ok("no_markup", s.contains("*") or s.begins_with("(") or s.contains(": Fidgets"), false)
	print("test_inn_captions_prose: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
