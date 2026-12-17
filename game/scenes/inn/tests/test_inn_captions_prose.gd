extends SceneTree
## Lane scenes: the inn's ambient gestures read as prose, never as stage directions (headless, instant).
##   godot --headless --path game --script res://scenes/inn/tests/test_inn_captions_prose.gd

const C := preload("res://scenes/inn/inn_captions.gd")
const B := preload("res://dialogue/ui/bark_label.gd")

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
	_ok("gesture", B.told("Mags", "*Peers at your gear*"), "Mags peers at your gear.")
	_ok("gesture_not_floated", B.spoken("*fidgets*"), "")
	_ok("aside_dropped", B.spoken("Truly, truly, *fidgets* Mind, that's worth a penny, that is."),
		"Truly, truly. Mind, that's worth a penny, that is.")
	_ok("aside_end", B.spoken("Gods' teeth, *hums a little tune*"), "Gods' teeth.")
	_ok("sing_kept", B.spoken("*sings* Tra-la, tra-lee..."), "Tra-la, tra-lee...")
	_ok("plain", B.told("Hari", "...Not near the water."), "Hari: ...Not near the water.")
	for s: String in [C.tell_prose("Mags", "stare"), B.told("Wendel", "*whittles a spoon*")]:
		_ok("no_markup", s.contains("*") or s.begins_with("(") or s.contains(": Fidgets"), false)
	print("test_inn_captions_prose: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
