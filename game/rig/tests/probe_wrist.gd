extends SceneTree
## Dev probe (combat-anim): forearm and hand directions in the torso frame at idle and guard, per stance kit.
const DT := 1.0 / 60.0
func _initialize() -> void:
	_run.call_deferred()
func _tick(actor: RigActor, n: int) -> void:
	for i in n:
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))
func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	for e: Array in [["arming_sword", ""], ["bastard_longsword", ""], ["recurve_bow", ""], ["arming_sword", "kite_shield"], ["arming_sword", "buckler"]]:
		var arch: String = e[0]
		var mv := WeaponLoadoutController.get_moveset_profile(arch, "", e[1] != "", "steel")
		var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
		actor.family = fam
		actor.fsm.family = fam
		actor.anim.family = fam
		actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
		var item := WeaponKit.make_archetype(arch)
		actor.rig.hold(&"weapon_r", item)
		actor.rig.hold(&"weapon_l", WeaponKit.make_shield(e[1]) if e[1] != "" else null)
		actor.anim.ready = true
		var side := "l" if arch == "recurve_bow" else "r"
		for g: bool in [false, true]:
			actor.fsm.set_block(g and arch != "recurve_bow")
			_tick(actor, 60)
			var inv := (actor.rig.bones[&"torso"] as Node3D).global_basis.orthonormalized().inverse()
			var fa := inv * -(actor.rig.bones[StringName("lower_arm_" + side)] as Node3D).global_basis.y.normalized()
			var hy := inv * -(actor.rig.bones[StringName("hand_" + side)] as Node3D).global_basis.y.normalized()
			var hz := inv * (actor.rig.bones[StringName("hand_" + side)] as Node3D).global_basis.z.normalized()
			print("%s %s %s: forearm %s hand-y %s hand z %s bend %.0f" % [arch, e[1], "guard" if g else "idle", str(fa.snapped(Vector3.ONE * 0.01)), str(hy.snapped(Vector3.ONE * 0.01)), str(hz.snapped(Vector3.ONE * 0.01)), rad_to_deg(fa.angle_to(hy))])
		actor.fsm.set_block(false)
	quit()
