extends "res://tools/visual_audit/weapon_frames.gd"
## Whole cuts, a picture a tick, from before him and from the play camera; run with --fixed-fps 60 (a picture is then a tick of the game).
##   godot --path game --fixed-fps 60 --script res://tools/visual_audit/swing_film.gd -- out=<dir> kits=bastard_longsword,ash_spear [cuts=heavy:right,heavy:left] [cuts.ash_spear=light:thrust,throw:overhead] [views=front,play,eyes] [beast=hill_troll] [old=1]
## drawn:right: struck as it is drawn.
## A held heavy is pressed, held and let go, as a player does it; a throw leaves his hand. beast=: a monster with hands, by its own clips, once.
## old=1: the arms as they were before 30 Dec (ArmWays off: hand and elbow looked for anew each tick).

var _cuts := "heavy:right,heavy:left"
var _cuts_of := {}
var _beast := ""
var _film_views := "front,play"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("cuts="):
			_cuts = a.substr(5)
		elif a.begins_with("cuts."):
			_cuts_of[a.get_slice("=", 0).substr(5)] = a.get_slice("=", 1)
		elif a.begins_with("beast="):
			_beast = a.substr(6)
		elif a.begins_with("views="):
			_film_views = a.substr(6)
		elif a == "old=1":
			ArmWays.on = false
			RigAnimator.blow_ends_reach = false
			RigActor.thrust_kept = false
			RigActor.between_kept = false
			RigActor.roll_goes_over = false
			RigActor.plan_leaves_no_trace = false
			ViewModel.fist_leaps = true
	super()


func _all_kits(tag: String) -> void:
	await super(tag)
	if _beast != "":
		await _film_beast()


func _one(name: String, arch: String, _shield: String) -> void:
	var a := _actor() as RigActor
	var pc := _pc() as PlayerController
	for cut: String in String(_cuts_of.get(arch, _cuts)).split(",", false):
		for view: String in _film_views.split(",", false):
			pc.set("camera_override", false)
			pc.set_view(&"fp" if view == "eyes" else &"tp")
			await _frames(60)
			if view == "front":
				await _orbit_cam(-0.45, 2.9)
			a.vitals.reset()
			var how := cut.get_slice(":", 0)
			if how == "throw":                           # (the last one left his hand)
				await _equip(1)
				await _equip(2, arch)
			if how == "drawn":                           # struck with the hand just past the belt
				a.anim.reach_back = false
				a.anim.reach_draws = true
				a.anim.reach_t = a.anim.reach_s() * 0.5
			a.fsm.begin_attack(StringName(cut.get_slice(":", 1)), false, how == "heavy")
			if how == "throw":
				a.throwing = a.fsm.swing_id
			var c := a.style.clip(a.fsm.clip)
			var n := 0
			for i in 400:
				if how == "heavy" and i == 30:
					a.fsm.release_attack()               # as a player does it
				await physics_frame
				await RenderingServer.frame_post_draw
				if a.fsm.state == ActionFSM.State.IDLE:
					break
				if how != "drawn" and a.fsm.clip_t < float(c.active[0]) * 0.5 or (a.fsm.charging and i < 26) or n >= 60:
					continue
				_shot("%s_%s_%s" % [name, cut.replace(":", "_"), view], n, Rect2i(420, 40, 1080, 1000) if view == "front" else Rect2i(240, 0, 1440, 1080))
				n += 1
			_note("%s %s %s: %d pictures" % [name, cut, view, n])


func _shot(name: String, n: int, part: Rect2i) -> void:
	root.get_texture().get_image().get_region(part).save_jpg("%s/%s_%03d.jpg" % [_out, name, n], 0.92)


func _film_beast() -> void:
	var a := _actor() as RigActor
	var pc := _pc() as PlayerController
	pc.set_view(&"tp")
	await _frames(30)
	await _orbit_cam(-0.45, 5.0)
	a.rig.visible = false
	var beast := CreatureRig.new()
	a.get_parent().add_child(beast)
	beast.setup(_beast)
	beast.global_transform = a.rig.global_transform
	var n := 0
	for clip: Array in [["stand", 6], ["rear", 34], ["strike", 30], ["stand", 14]]:
		beast.play(String(clip[0]), 0.12, -1.0, true)
		for i in int(clip[1]):
			await physics_frame
			beast.advance(1.0 / 60.0)
			await RenderingServer.frame_post_draw
			_shot(_beast + "_strike_front", n, Rect2i(240, 0, 1440, 1080))
			n += 1
	_note("%s: %d pictures" % [_beast, n])
	beast.queue_free()
	a.rig.visible = true
