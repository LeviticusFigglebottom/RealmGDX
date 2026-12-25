extends "res://mounts/tests/test_ride_pose.gd"
## Riding by a man at a walk and cutting at him with the sword, as test_valley_saddle does it in the valley, but at every
## distance to the side a rider passes at, pressed sooner or later, he on lower or higher ground: the steel is in him as it is told.
##   PASS   it lands, and as it is told the blade is within NEAR_M of his body; at the end of arm and blade together (EDGE) it may
##          miss instead, but a blow that is told as a hit is within NEAR_M there as well
##   MARE   and no stroke goes through her on the way, however low he stands
##   PLANT  by the old stroke (SaddleFight.bends off), the same for every height, some pass over a man who stands lower
## Exit code = failures. Run: godot --headless --fixed-fps 60 --path game --script res://mounts/tests/test_saddle_pass.gd

const Stage := preload("res://mounts/tests/saddle_stage.gd")
const NEAR_M := 0.10
const EDGE := Vector2(-0.4, 1.1)      # a man this much lower and this far out may be out of reach: a miss that is told as a miss is right there
const DEPTH := 1.2               # voxels, as test_saddle_fight allows a shaft over her neck

var _short := 0


func _run() -> void:
	for low: float in [-0.5, -0.25, 0.0, 0.2]:
		_deep = -1.0
		await _ways(low, [-0.8, -1.0, -1.2, 0.8, 1.0, 1.2], [0.9, 1.4, 1.9, 2.3], false)
		_ok("MARE", "he %+.2f m: no stroke goes through her" % low, _deep < DEPTH, "%.2f voxels in" % _deep)
	SaddleFight.bends = false
	await _ways(-0.25, [0.8, 1.0, 1.2], [0.9, 2.3], true)
	SaddleFight.bends = true
	_ok("PLANT", "by the old stroke some pass over him", _short > 0, "%d of 6" % _short)
	print("SADDLE PASS: %d checks, %d failed" % [_passed + _failed, _failed])
	quit(_failed)


var _deep := -1.0


func _ways(low: float, sides: Array, presses: Array, plant: bool) -> void:
	for side: float in sides:
		for at: float in presses:
			await _pass(low, side, at, plant)


func _pass(low: float, side: float, at: float, plant: bool) -> void:
	var st := Stage.new()
	st.build(root, "arming_sword", "")
	st.rider.command(&"crouch", {"on": true})
	st.go(Vector3(0, 0, 1))
	st.run(2.4)
	var m := st.foe(st.hb.global_position + Vector3(side, low, at + 2.0))
	var out := {}
	st.rider.saddle.struck.connect(func(_k: StringName, res: Dictionary) -> void:
		if out.is_empty():
			var last: Dictionary = st.fight._st(0).last
			out["hit"] = bool(res.get("hit", false))
			out["told"] = snappedf(float(MeleeContact.blade_gap(st.rider.weapon_segment(), {"node": m, "feet": m.global_position}, MeleeContact.boxes_of({"node": m}))[0]), 0.01)
			out["judged"] = snappedf(float(last.get("contact_gap_m", 9.0)), 0.01)
			out["at_clip"] = snappedf(float(last.get("contact_clip_t", -1.0)), 0.001)
			out["him"] = (m.global_position - st.hb.global_position).snapped(Vector3.ONE * 0.01)
			out["side"] = String(st.rider.saddle.side))
	st.run(6.0, func() -> bool: return m.global_position.z - st.hb.global_position.z < at)
	st.rider.command(&"attack_press", {"dir": &"auto"})
	st.run(0.05)
	st.rider.command(&"attack_release")
	for i in 120:
		st.step()
		if not plant and st.rider.fsm.is_attack() and i % 2 == 0:
			_deep = maxf(_deep, _sword_depth(st.rider, st.hb))
		if not out.is_empty() and not st.rider.fsm.is_attack():
			break
	var good := float(out.get("told", 9.0)) < NEAR_M if bool(out.get("hit", false)) else not out.is_empty() and low < EDGE.x and absf(side) > EDGE.y
	if plant:
		_short += int(not good)
	else:
		_ok("PASS", "%.1f m to his %s, pressed %.1f m before, he %+.2f m" % [absf(side), "right" if side < 0.0 else "left", at, low], good, str(out))
	st.free_all()
	await process_frame
