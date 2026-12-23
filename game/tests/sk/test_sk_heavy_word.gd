extends SceneTree
## Cloud SK (QA audit 6): how the yard names the heavy blow. No valley: the words' own function and a binder.
##   HW1  as shipped (a side button of the mouse, which few mice have) it says to hold the attack's button
##   HW2  a key the player chose himself is named
##   HW3  every form of the lesson's line is a sentence with the words in it
## Planted: SK_HEAVY_FAULT=1 asks for the button's own name as it was said before: HW1 fails.
## Run: godot --headless --path game --script res://tests/sk/test_sk_heavy_word.gd

class Stand extends Node:
	var input_binder: InputBinder
	var local_slot := 0


var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("sk_heavy_word: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 3 else 0)


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, detail])


func _run() -> void:
	var lv := Stand.new()
	lv.input_binder = InputBinder.new(true, "", OS.get_user_data_dir().path_join("sk_heavy_word"))
	var o := ValleyOrientation.new()
	o.host = lv
	var left := o._bound_name(lv.input_binder, "attack")
	var said := o._resolve_tokens("({heavy_attack})")
	if OS.get_environment("SK_HEAVY_FAULT") != "":
		said = "(%s)" % InputBinder.human_label("MOUSE_BUTTON_XBUTTON2")
	_gate("HW1", left != "" and said == "(hold %s)" % left, "with no side button to count on it says to hold the attack", said)
	var r := lv.input_binder.rebind_keys(0, "heavy_attack", ["KEY_KP_5"])
	var own := o._resolve_tokens("({heavy_attack})")
	_gate("HW2", bool(r.get("ok", false)) and not own.contains("hold") and own.contains("5"), "a key of his own is named", own)
	lv.input_binder.rebind_keys(0, "heavy_attack", ["MOUSE_BUTTON_XBUTTON2"])
	var lines: Array[String] = []
	for f: Variant in FileAccess.get_file_as_string("res://quests/data/orientation.json").split("\""):
		if String(f).contains("{heavy_attack}"):
			lines.append(o._resolve_tokens(String(f)))
	_gate("HW3", lines.size() == 3 and lines.all(func(l: String) -> bool: return l.contains("(hold ") and not l.contains("{") and not l.contains("Mouse 5")), "every form of the lesson says it", lines)
	o.free()
	lv.free()
