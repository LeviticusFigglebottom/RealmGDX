extends SceneTree
## Probe (combat-anim round twelve): at the ready, per kit, where the body and the weapon point, as yaw from the actor's
## own facing (+ = to his right; degrees) and pitch (+ = up): hips, torso, head, the weapon's line (base -> tip), and the
## tip's height. Answers "is the front shot honest": the film turns the actor to face the camera, so a weapon yaw near
## 0 points at the camera. Args: kits=<arch>[,<arch>...]
const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _yaw(actor: Node3D, v: Vector3) -> String:
	var l := actor.global_transform.basis.inverse() * v
	var h := Vector2(l.x, l.z)
	# the actor faces its +Z; its right is -X
	return "yaw %+4.0f pitch %+4.0f" % [rad_to_deg(atan2(-l.x, l.z)), rad_to_deg(atan2(l.y, h.length()))]


func _run() -> void:
	var kits := ["ash_spear", "halberd", "arming_sword", "rondel_dagger"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kits="):
			kits = Array(a.substr(5).split(","))
	for kit: String in kits:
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
		actor.rig.hold(&"weapon_r", item)
		actor.weapon = item
		actor.anim.ready_w = 1.0
		for i in 90:
			actor.fsm.tick(DT)
			actor._pose(actor.anim.evaluate(DT))
		var b := actor.rig.bones
		var base := (item.get_node("Base") as Node3D).global_position
		var tip := (item.get_node("Tip") as Node3D).global_position
		print("FACING %s stance %s ready_w %.2f" % [kit, String(mv.get("stance_id", "")), actor.anim.ready_w])
		for bn: StringName in [&"hips", &"torso", &"head"]:
			if b.has(bn):
				print("  %-6s %s" % [bn, _yaw(actor, (b[bn] as Node3D).global_basis.z)])
		print("  weapon %s  tip at %.2f m, %.2f m ahead, %.2f m to his right" % [_yaw(actor, tip - base), (tip - actor.global_position).y,
			(actor.global_transform.basis.inverse() * (tip - actor.global_position)).z, -(actor.global_transform.basis.inverse() * (tip - actor.global_position)).x])
		actor.queue_free()
		stage.queue_free()
		await process_frame
	quit()
