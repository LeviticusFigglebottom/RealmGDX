extends "res://rig/tests/test_gear_on_back.gd"
## The bow and the board over it on one who sits, by how far each turns: numbers for a decision, no verdict (every line is a FAIL line).
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/probe_sit_slants.gd

const TRIES := [[-0.8, 1.15], [-1.0, 1.15], [-1.2, 1.15], [-1.4, 1.15], [-0.8, -1.15], [-0.8, -0.8], [-1.1, -1.1], [-1.1, -1.4], [-1.3, -1.3]]
var _by := ""


func _initialize() -> void:
	_go.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	_n += 1
	if id != "GB1" or not ok:
		print("  [FAIL] SLANT %s %s %s :: %s" % [_by, id, "ok" if ok else "RED", what])


func _end() -> void:
	pass


func _go() -> void:
	ROWS["bow_plain"] = {arch = "recurve_bow"}
	ROWS["kite_plain"] = {shield = "kite_shield"}
	_states = PackedStringArray(["stand", "sit", "sneak"])
	for t: Array in TRIES:
		VoxelRig.bow_slant = t[0]
		VoxelRig.board_slant_over = t[1]
		_by = "%.2f/%.2f" % t
		for who: String in ["bow_short", "bow_plain", "bow_cloak", "bow_and_kite"]:
			if t[1] != 1.15 and who != "bow_and_kite":
				continue
			_only = PackedStringArray([who])
			await _run()
	quit(1)
