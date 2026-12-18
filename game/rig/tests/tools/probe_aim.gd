extends SceneTree
## Probe (combat-anim round thirteen): where the weapon AIMS, not only which way it lies. At the ready and through
## blows, per kit: the tip, both fists and the right shoulder as (right, height, ahead) from the actor's feet in metres,
## the weapon's yaw and pitch from his facing (+ = to his right / up), and where its line meets the plane 2 m ahead
## (the foe's place): how far right of his centre line and at what height, against the target at his chest height.
## Args: kits=<arch>[,...]  swings=<dir>:<0|1>[,...] (light or heavy)  every=<ticks>
##   grip_l=<m>: put the forward hand's marker this far up the haft (a what-if for the weapons lane's GripL)
const DT := 1.0 / 60.0
const FOE := 2.0


func _initialize() -> void:
	_run.call_deferred()


func _loc(actor: Node3D, p: Vector3) -> Vector3:
	var l := actor.global_transform.basis.inverse() * (p - actor.global_position)
	return Vector3(-l.x, l.y, l.z)          # right, up, ahead


func _f(v: Vector3) -> String:
	return "(%+.2f %.2f %+.2f)" % [v.x, v.y, v.z]


func _line(actor: RigActor, item: Node3D) -> String:
	var b := actor.rig.bones
	var base := _loc(actor, (item.get_node("Base") as Node3D).global_position)
	var tip := _loc(actor, (item.get_node("Tip") as Node3D).global_position)
	var d := tip - base
	var yaw := rad_to_deg(atan2(d.x, d.z))
	var pitch := rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
	var sh := _loc(actor, (b[&"upper_arm_r"] as Node3D).global_position)
	var hr := _loc(actor, (b[&"hand_r"] as Node3D).global_position)
	var hl := _loc(actor, (b[&"hand_l"] as Node3D).global_position)
	var chest := sh.y - 0.12
	var aim := "never reaches 2 m"
	if d.z > 0.05:
		var k := (FOE - tip.z) / d.z
		var at := tip + d * k
		aim = "at 2 m: %+.2f right, %.2f high (chest %.2f, off %+.2f)" % [at.x, at.y, chest, at.y - chest]
	return "yaw %+4.0f pitch %+4.0f tip %s fist_r %s fist_l %s sh_r %s | %s" % [yaw, pitch, _f(tip), _f(hr), _f(hl), _f(sh), aim]


func _run() -> void:
	var kits := ["ash_spear", "halberd", "arming_sword"]
	var swings: Array = []
	var every := 4
	var grip_l := -1.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kits="):
			kits = Array(a.substr(5).split(","))
		elif a.begins_with("swings="):
			swings = Array(a.substr(7).split(","))
		elif a.begins_with("every="):
			every = int(a.substr(6))
		elif a.begins_with("grip_l="):
			grip_l = float(a.substr(7))
	for kit: String in kits:
		for sw: String in [""] + swings:
			var stage := Node3D.new()
			root.add_child(stage)
			var mat := StandardMaterial3D.new()
			var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
			actor.standalone = false
			var mv := WeaponLoadoutController.get_moveset_profile(kit, "", false, "steel")
			var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
			actor.family = fam
			actor.fsm.family = fam
			actor.anim.family = fam
			actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
			var item := WeaponKit.make_archetype(kit)
			var gl := item.get_node_or_null("GripL") as Node3D
			if grip_l > 0.0 and gl != null:
				var base_y := (item.get_node("Base") as Node3D).position.y
				gl.position.y = grip_l * signf(base_y if absf(base_y) > 0.001 else 1.0)
				item.set_meta(&"grip_l_y", gl.position.y)
			actor.rig.hold(&"weapon_r", item)
			actor.weapon = item
			actor.anim.ready_w = 1.0
			for i in 90:
				actor.fsm.tick(DT)
				actor._pose(actor.anim.evaluate(DT))
			if sw == "":
				print("AIM %s ready: %s" % [kit, _line(actor, item)])
				var hr := _loc(actor, (actor.rig.bones[&"hand_r"] as Node3D).global_position)
				var hl := _loc(actor, (actor.rig.bones[&"hand_l"] as Node3D).global_position)
				var ib := actor.global_transform.basis.inverse() * item.global_transform.basis.orthonormalized()
				var mi := item.get_node_or_null("Mesh") as MeshInstance3D
				print("AIM %s hands %.2f m apart (GripL %s); item x %s y %s z %s (actor frame, x = his left); mesh box %s" % [kit, hr.distance_to(hl),
					str(gl.position) if gl != null else "-", str(ib.x.snappedf(0.01)), str(ib.y.snappedf(0.01)), str(ib.z.snappedf(0.01)),
					str((mi.transform * mi.get_aabb()).size.snappedf(0.01)) if mi != null else "-"])
			else:
				var dir := StringName(sw.get_slice(":", 0))
				var heavy := sw.get_slice(":", 1) == "1"
				actor.fsm.begin_attack(dir, heavy, false)
				for i in 150:
					actor.fsm.tick(DT)
					actor._pose(actor.anim.evaluate(DT))
					if i % every == 0:
						print("AIM %s %s%s t%d %s: %s" % [kit, dir, " heavy" if heavy else "", i, String(ActionFSM.State.keys()[actor.fsm.state]), _line(actor, item)])
					if actor.fsm.state == ActionFSM.State.IDLE and i > 10:
						break
			actor.queue_free()
			stage.queue_free()
			await process_frame
	quit()
