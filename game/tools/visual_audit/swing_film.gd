extends "res://tools/visual_audit/weapon_frames.gd"
## Whole cuts, a picture a tick, from before him and from the play camera; run with --fixed-fps 60 (a picture is then a tick of the game).
##   godot --path game --fixed-fps 60 --script res://tools/visual_audit/swing_film.gd -- out=<dir> kits=bastard_longsword,ash_spear [cuts=heavy:right,heavy:left] [views=front,play] [old=1]
## old=1: the arms as they were before 30 Dec (ArmWays off: hand and elbow looked for anew each tick).

var _cuts := "heavy:right,heavy:left"
var _film_views := "front,play"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("cuts="):
			_cuts = a.substr(5)
		elif a.begins_with("views="):
			_film_views = a.substr(6)
		elif a == "old=1":
			ArmWays.on = false
			RigActor.roll_goes_over = false
			RigActor.plan_leaves_no_trace = false
			ViewModel.fist_leaps = true
	super()


func _one(name: String, _arch: String, _shield: String) -> void:
	var a := _actor() as RigActor
	var pc := _pc() as PlayerController
	for cut: String in _cuts.split(",", false):
		for view: String in _film_views.split(",", false):
			pc.set("camera_override", false)
			pc.set_view(&"fp" if view == "eyes" else &"tp")
			await _frames(60)
			if view == "front":
				await _orbit_cam(-0.45, 2.9)
			a.vitals.reset()
			var heavy := cut.get_slice(":", 0) == "heavy"
			a.fsm.begin_attack(StringName(cut.get_slice(":", 1)), false, heavy)
			var c := a.style.clip(a.fsm.clip)
			var n := 0
			for i in 400:
				if heavy and i == 30:
					a.fsm.release_attack()               # as a player does it
				await physics_frame
				await RenderingServer.frame_post_draw
				if a.fsm.state == ActionFSM.State.IDLE:
					break
				if a.fsm.clip_t < float(c.active[0]) * 0.75 or n >= 60:
					continue
				var img := root.get_texture().get_image().get_region(Rect2i(420, 40, 1080, 1000) if view == "front" else Rect2i(300, 0, 1320, 1080))
				img.save_jpg("%s/%s_%s_%s_%03d.jpg" % [_out, name, cut.replace(":", "_"), view, n], 0.92)
				n += 1
			_note("%s %s %s: %d pictures" % [name, cut, view, n])
