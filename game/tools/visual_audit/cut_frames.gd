extends "res://tools/visual_audit/weapon_frames.gd"
## One cut stopped in its live part, from the play camera, from before him, close on the grip and in first person.
##   godot --path game --script res://tools/visual_audit/cut_frames.gd -- out=<dir> kits=bastard_longsword [cuts=light:left,heavy:left] [at=0.37] [old=1]
## at: shares of the live frames, or t0.367: the clip's own time. old=1: the wrist as the keys have it (RigActor.eased off), to set beside it.

var _cuts := "light:left,heavy:left"
var _at := "0.37"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("cuts="):
			_cuts = a.substr(5)
		elif a.begins_with("at="):
			_at = a.substr(3)
		elif a == "old=1":
			RigActor.eased = false
	super()


func _one(name: String, _arch: String, _shield: String) -> void:
	var a := _actor() as RigActor
	var pc := _pc() as PlayerController
	for cut: String in _cuts.split(",", false):
		var heavy := cut.get_slice(":", 0) == "heavy"
		for at: String in _at.split(",", false):
			for fp: bool in [false, true]:
				Engine.time_scale = 1.0
				pc.set("camera_override", false)
				pc.set_view(&"fp" if fp else &"tp")
				await _seconds(1.2)
				a.vitals.reset()
				a.fsm.begin_attack(StringName(cut.get_slice(":", 1)), heavy, heavy)
				var c := a.style.clip(a.fsm.clip)
				var t := float(at.substr(1)) if at.begins_with("t") else lerpf(float(c.active[0]), float(c.active[1]), float(at))
				for i in 400:
					await physics_frame
					if a.fsm.clip_t >= t and a.fsm.state == ActionFSM.State.ACTIVE:
						break
				Engine.time_scale = 0.0
				await _frames(8)
				var lo := a.rig.bones[&"lower_arm_r"] as Node3D
				var hand := a.rig.bones[&"hand_r"] as Node3D
				var bend := rad_to_deg(lo.global_basis.y.angle_to(hand.global_basis.y))
				var tag := "%s_%s_%s" % [name, cut.replace(":", "_"), at.replace(".", "")]
				_note("%s %s at %.3f of %s: wrist %.0f degrees" % [tag, "fp" if fp else "tp", a.fsm.clip_t, a.fsm.clip, bend])
				if fp:
					await _crop("fp_" + tag, Rect2i(0, 0, 1920, 1080))
				else:
					await _crop("play_" + tag, Rect2i(0, 0, 1920, 1080))
					await _orbit_cam(-0.5, 2.6)
					await _crop("front_" + tag, Rect2i(420, 40, 1080, 1000))
					await _grip_cam(1.0, false)
					await _crop("grip_" + tag, Rect2i(460, 40, 1000, 1000))
	Engine.time_scale = 1.0
