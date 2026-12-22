extends SceneTree
## Probe: per live tick of a blow, the tip's speed and reach, the edge's angle to the cutting motion, how far the right wrist is
## bent, and whether the weapon stands in the shield's board, armed exactly as test_weapon_fit arms him.
## Args: runs=<arch>[+<shield>]:<right|left|overhead|thrust>:<0|1>[,...]   (1: heavy, held to the end as the gate does)
##       all=1 also prints the wind-up and the recovery; frame=1 the blade, edge and motion in the torso's frame.
##       runs=bow prints the drawn bow: the string arm's reach against the nock.
const DT := 1.0 / 60.0
const S := 1.0 / 16.0
const Fit := preload("res://rig/tests/test_weapon_fit.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var runs := ["arming_sword:right:0"]
	var all := false
	var frame := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("runs="):
			runs = Array(a.substr(5).split(","))
		elif a == "all=1":
			all = true
		elif a == "frame=1":
			frame = true
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	FigureModel.enabled = true
	var fit := Fit.new()
	for r: String in runs:
		var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
		actor.standalone = false
		if r == "bow":
			_bow(actor, fit)
			actor.queue_free()
			await process_frame
			continue
		var kit := r.get_slice(":", 0)
		var dir := StringName(r.get_slice(":", 1))
		var heavy := r.get_slice(":", 2) == "1"
		var held: Array = fit._arm(actor, kit.get_slice("+", 0), kit.get_slice("+", 1) if kit.contains("+") else "")
		var item: Node3D = held[0]
		var sh: Node3D = held[1]
		for i in 90:
			_tick(actor)
		actor.vitals.stamina = actor.vitals.max_stamina
		actor.fsm.begin_attack(dir, heavy, false)
		var tip := item.get_node("Tip") as Node3D
		var was := tip.global_position
		print("PROBE == %s (Tip at %s in the item)" % [r, str(tip.position.snappedf(0.001))])
		for i in 240:
			_tick(actor)
			var now := tip.global_position
			var v := (now - was) / DT
			was = now
			var st := String(ActionFSM.State.keys()[actor.fsm.state])
			var cross: bool = sh != null and fit._crosses(item, sh)
			if st == "IDLE":
				break
			if not all and st != "ACTIVE" and not cross:
				continue
			var b := item.global_transform.basis.orthonormalized()
			var across := v - b.y * v.dot(b.y)
			var e := rad_to_deg(b.z.angle_to(across))
			var fold := rad_to_deg((-(actor.rig.bones[&"lower_arm_r"] as Node3D).global_basis.y).angle_to(-(actor.rig.bones[&"hand_r"] as Node3D).global_basis.y))
			var line := "PROBE t%d %s ct %.3f %.1f m/s reach %.2f right %+.2f high %.2f edge %.0f (two-edged %.0f) point %.0f wrist %.0f%s" % [i, st, actor.fsm.clip_t, v.length(), now.z, -now.x, now.y,
				e, minf(e, 180.0 - e), rad_to_deg(b.y.angle_to(v)), fold, " CROSS" if cross else ""]
			if frame:
				var tinv := (actor.rig.bones[&"torso"] as Node3D).global_transform.basis.orthonormalized().inverse()
				line += " | blade %s edge %s motion %s" % [str((tinv * b.y).snappedf(0.01)), str((tinv * b.z).snappedf(0.01)), str((tinv * across.normalized()).snappedf(0.01))]
			print(line)
		actor.queue_free()
		await process_frame
	fit.free()
	stage.queue_free()
	await process_frame
	quit()


func _tick(actor: RigActor) -> void:
	actor.fsm.tick(DT)
	actor._pose(actor.anim.evaluate(DT))


func _bow(actor: RigActor, fit: Object) -> void:
	var item: Node3D = fit._arm(actor, "recurve_bow", "")[0]
	actor.anim.bow_draw_weight = 1.0
	item.call(&"set_draw_amount", 1.0)
	for i in 90:
		_tick(actor)
	var b := actor.rig.bones
	var nock := (item.get(&"nock") as Node3D).global_position
	for n: StringName in [&"upper_arm_l", &"hand_l", &"upper_arm_r", &"lower_arm_r", &"hand_r", &"head", &"torso"]:
		print("PROBE bow %s at %s" % [n, str((b[n] as Node3D).global_position.snappedf(0.001))])
	print("PROBE bow grip %s nock %s fist_r %s gap %.1f cm; draw %.2f; shoulder to nock %.3f m, arm %.3f m" % [str(item.global_position.snappedf(0.001)), str(nock.snappedf(0.001)),
		str((fit._fist(actor, &"hand_r") as Vector3).snappedf(0.001)), nock.distance_to(fit._fist(actor, &"hand_r")) * 100.0, float(item.get(&"draw_amount")),
		nock.distance_to((b[&"upper_arm_r"] as Node3D).global_position), (RigPoseKit.UPPER + RigPoseKit.LOWER + RigPoseKit.FIST) * S])
