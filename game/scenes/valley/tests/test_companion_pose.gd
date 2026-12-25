extends SceneTree
## Those who may be hired in the square are posed as often as the bodies beside them, seldom behind the player's back, and at once
## when he turns to them (ValleyCompanionLife._pose_candidates).
##   CP1  before his eyes: as often as ValleyResidents poses a body at that distance
##   CP2  behind his back: seldom, but posed, and no time is lost to him
##   CP3  he turns round: posed in that very frame, wherever in the pause it falls
##   CP3p planted: with the turning unseen he stands in an old pose for a while, and it is caught
##
## Run: godot --headless --path game --script res://scenes/valley/tests/test_companion_pose.gd

const DT := 1.0 / 60.0

var _fails := 0


class Body:
	extends EncounterActor
	var posed := 0
	var time := 0.0

	func encounter_tick(dt: float) -> Vector3:
		posed += 1
		time += dt
		return Vector3.ZERO

	func at_peace(_on: bool, _at_once := false) -> void:
		pass


class Valley:
	extends Node3D
	var player_actor: Node3D = null


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	var lv := Valley.new()
	root.add_child(lv)
	var hero := Node3D.new()
	lv.add_child(hero)
	lv.player_actor = hero
	var cam := Camera3D.new()
	lv.add_child(cam)
	cam.current = true
	var b := Body.new()
	lv.add_child(b)
	b.set_process(false)
	b.set_physics_process(false)
	b.global_position = Vector3(0, 0, -20)
	await process_frame
	var life := ValleyCompanionLife.new()
	life._cand["her"] = b
	var step := ValleyResidents.pose_step(20.0, false)
	b.posed = 0
	b.time = 0.0
	for i in 600:
		life._pose_candidates(lv, DT)
	var most := ceili(10.0 / maxf(step, DT)) + 2
	_ok("CP1", b.posed <= most and b.posed >= mini(600, floori(10.0 / (step + DT))) and absf(b.time - 10.0) <= step + DT, "before his eyes, a pose in %.3f s" % step, "%d in 10 s, %.2f s of motion" % [b.posed, b.time])
	cam.rotation.y = PI
	life._pose_candidates(lv, DT)
	b.posed = 0
	b.time = 0.0
	for i in 600:
		life._pose_candidates(lv, DT)
	_ok("CP2", b.posed >= 2 and b.posed <= ceili(10.0 / ValleyResidents.OVERLOOKED_S) + 1 and absf(b.time - 10.0) <= ValleyResidents.OVERLOOKED_S + DT, "behind his back, seldom", "%d in 10 s, %.2f s of motion" % [b.posed, b.time])
	var late := 0
	var late_deaf := 0
	for turn in 40:
		for deaf: bool in [false, true]:
			cam.rotation.y = PI
			for i in 60 + turn * 3:
				life._pose_candidates(lv, DT)
			cam.rotation.y = 0.0
			if deaf:
				life._pose_seen["her"] = true
				life._pose_due["her"] = 0.0
			var n := b.posed
			life._pose_candidates(lv, DT)
			if deaf:
				late_deaf += int(b.posed == n)
			else:
				late += int(b.posed == n)
	_ok("CP3", late == 0, "he turns round: posed in that frame, forty times", "%d late" % late)
	_ok("CP3p", late_deaf > 0 or step <= DT, "planted: the turning unseen, he stands in an old pose", "%d late" % late_deaf)
	lv.free()
	print("RESULT companion_pose %s" % ("ALL_PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(int(_fails > 0))
