extends SceneTree
## Riding by a man at a walk and cutting at him with the sword, as test_valley_saddle does it in the valley, but at every
## distance to the side a rider passes at and pressed sooner or later: whenever the blow is told as a hit, the steel is in him.
##   PASS   it lands, and as it is told the blade is within NEAR_M of his body
## Exit code = failures. Run: godot --headless --fixed-fps 60 --path game --script res://mounts/tests/test_saddle_pass.gd

const Stage := preload("res://mounts/tests/saddle_stage.gd")
const NEAR_M := 0.10

var _n := 0
var _bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(what: String, good: bool, seen: String) -> void:
	_n += 1
	if not good:
		_bad += 1
	print("  [%s] PASS :: %s -- %s" % ["PASS" if good else "FAIL", what, seen])


func _run() -> void:
	for side: float in [-0.8, -1.0, -1.2, -1.4, 0.8, 1.0, 1.2, 1.4]:
		for at: float in [0.9, 1.5, 2.1]:
			var st := Stage.new()
			st.build(root, "arming_sword", "")
			st.rider.command(&"crouch", {"on": true})
			st.go(Vector3(0, 0, 1))
			st.run(2.4)
			var m := st.foe(st.hb.global_position + Vector3(side, 0.0, at + 2.0))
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
			st.run(2.0, func() -> bool: return not out.is_empty())
			_ok("%.1f m to his %s, pressed %.1f m before" % [absf(side), "right" if side < 0.0 else "left", at],
				bool(out.get("hit", false)) and float(out.get("told", 9.0)) < NEAR_M, str(out))
			st.free_all()
			await process_frame
	print("SADDLE PASS: %d checks, %d failed" % [_n, _bad])
	quit(_bad)
