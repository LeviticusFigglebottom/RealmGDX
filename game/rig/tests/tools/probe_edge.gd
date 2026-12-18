extends SceneTree
## Probe: per live tick of one blow, the tip's speed and the edge's angle to the cutting motion,
## and the angle in the torso frame. Args: kit=<arch> dir=<right|left|overhead|thrust> heavy=1
const DT := 1.0 / 60.0
const S := 1.0 / 16.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit := "arming_sword"
	var dir := &"right"
	var heavy := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kit="):
			kit = a.substr(4)
		elif a.begins_with("dir="):
			dir = StringName(a.substr(4))
		elif a == "heavy=1":
			heavy = true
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
	for i in 60:
		_tick(actor)
	actor.fsm.begin_attack(dir, heavy, false)
	var tip := item.get_node("Tip") as Node3D
	var was := tip.global_position
	for i in 120:
		_tick(actor)
		var now := tip.global_position
		var v := (now - was) / DT
		was = now
		var b := item.global_transform.basis.orthonormalized()
		var across := v - b.y * v.dot(b.y)
		var e := rad_to_deg(b.z.angle_to(across))
		var tinv := (actor.rig.bones[&"torso"] as Node3D).global_transform.basis.orthonormalized().inverse()
		print("PROBE t%d %s %.1f m/s edge %.0f (two-edged %.0f) | torso-frame blade %s edge %s motion %s" % [i, String(ActionFSM.State.keys()[actor.fsm.state]), v.length(), e, minf(e, 180.0 - e),
			str((tinv * b.y).snappedf(0.01)), str((tinv * b.z).snappedf(0.01)), str((tinv * across.normalized()).snappedf(0.01))])
		if actor.fsm.state == ActionFSM.State.IDLE:
			break
	actor.queue_free()
	stage.queue_free()
	await process_frame
	quit()


func _tick(actor: RigActor) -> void:
	actor.fsm.tick(DT)
	actor._pose(actor.anim.evaluate(DT))
