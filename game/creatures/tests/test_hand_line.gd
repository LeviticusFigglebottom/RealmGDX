extends SceneTree
## Lane creatures: the queen's rope meets her hands as MOTION's clips have them (creatures/hand_line.gd, rig/person_acts.gd): the coil in
## the left, the throw with the right, the rope out of the open hand after it; and no cutlass where her hands are empty.
## godot --headless --path game --script res://creatures/tests/test_hand_line.gd

const HandLineT := preload("res://creatures/hand_line.gd")
const LEFT := Vector3(0.24, 1.25, 0.25)
const RIGHT := Vector3(-0.32, 1.95, 0.1)

var _pass := 0
var _fail := 0


func _ok(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	_pass += int(ok)
	_fail += int(not ok)


func _initialize() -> void:
	_run.call_deferred()


static func _near(line: PackedVector3Array, p: Vector3) -> float:
	var best := INF
	for q in line:
		best = minf(best, q.distance_to(p))
	return best


func _run() -> void:
	var h := HandLineT.new()
	root.add_child(h)
	var of := func(clip: String, ph: float) -> PackedVector3Array: return h.lay(clip, ph, LEFT, RIGHT, Vector3.ZERO, Vector3.BACK)
	var both := true
	var top := 0.0
	var ways := {}
	for i in 20:
		var ph := 0.14 + 0.16 * i / 19.0
		var l: PackedVector3Array = of.call("hook", ph)
		both = both and l[0].is_equal_approx(LEFT) and _near(l, RIGHT) < 0.001
		var e := l[l.size() - 1] - RIGHT
		top = maxf(top, absf(e.y - 0.18) if ph > 0.17 else 0.0)
		ways[posmod(int(floor(atan2(e.x, e.z) / (PI * 0.5))), 4)] = true
	_ok(both, "HL1 wound up: from the coil in the left hand through the right hand to the hook")
	_ok(ways.size() == 4 and top < 0.1, "HL1 it goes round over her head on every side (%d of 4 quarters, %.2f m out of level)" % [ways.size(), top])
	var after: PackedVector3Array = of.call("hook", 0.7)
	_ok(after[0].is_equal_approx(LEFT) and _near(after, RIGHT) > 0.3, "HL2 thrown: the rope is out of the open right hand (%.2f m from it) and runs from the coil" % _near(after, RIGHT))
	_ok(after[after.size() - 1].distance_to(Vector3(0, h.caught_up_m, h.reach_m)) < 0.02, "HL2 the hook is where it has caught")
	var most := 0.0
	var was := Vector3.INF
	for i in 201:
		var l: PackedVector3Array = of.call("hook", i / 200.0)
		var e := l[l.size() - 1]
		if was.is_finite():
			most = maxf(most, e.distance_to(was))
		was = e
	_ok(most < 0.25, "HL3 the hook never leaps: %.2f m at most in a two-hundredth of the throw" % most)
	var stuck: PackedVector3Array = of.call("hook_stuck", 0.5)
	_ok(stuck[0].is_equal_approx(RIGHT) and _near(stuck, LEFT) < 0.001 and stuck[stuck.size() - 1].distance_to(was) < 0.02, "HL4 caught: both hands on it, the left before, the hook where the throw left it")
	# her cutlass
	var rig := VoxelRig.new()
	root.add_child(rig)
	var blade := Node3D.new()
	for side: StringName in [&"weapon_r", &"weapon_l"]:
		var s := Node3D.new()
		rig.add_child(s)
		rig.sockets[side] = s
	(rig.sockets[&"weapon_r"] as Node3D).add_child(blade)
	var wrong := PackedStringArray()
	for c: Array in [["stand", 0.5, true], ["chain", 0.5, true], ["strike", 0.5, true], ["hook", 0.5, false], ["hook_stuck", 0.5, false], ["swings_over", 0.5, false], ["sits", 0.0, false], ["gets_up", 0.3, false], ["gets_up", 0.95, true], ["hangs", 0.0, false], ["pulled_up", 0.5, false], ["lets_go", 0.5, false], ["wades", 0.5, true]]:
		h.follow(rig, c[0], c[1])
		if blade.visible != c[2]:
			wrong.append("%s %.2f" % [c[0], c[1]])
	_ok(wrong.is_empty(), "HL5 the cutlass is in her hand only where her hand is free for it %s" % wrong)
	rig.free()
	h.free()
	print("HAND LINE: %s (%d passed, %d failed)" % ["OK" if _fail == 0 else "FAILED", _pass, _fail])
	quit(1 if _fail > 0 else 0)
