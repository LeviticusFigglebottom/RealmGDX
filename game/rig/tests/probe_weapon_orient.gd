extends SceneTree
## Dev probe (combat-anim): for each swing, the roll about the blade (degrees, about item +Y, i.e. the pose's
## `fwd`) that would put the leading edge (+Z) on the tip's motion at its fastest live frame, and the thrust's
## point error. Read it to re-author `up` in RigStances.ATTACKS; test_weapon_fit is the gate.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/probe_weapon_orient.gd [-- only=<arch>]

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _tick(actor: RigActor, n: int) -> void:
	for i in n:
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))


func _run() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	for arch: String in ["arming_sword", "falchion", "battle_axe", "rondel_dagger", "great_dane_axe", "halberd", "spell_staff"]:
		if only != "" and arch != only:
			continue
		var mv := WeaponLoadoutController.get_moveset_profile(arch, "", false, "steel")
		var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
		actor.fsm.set_block(false)
		actor.family = fam
		actor.fsm.family = fam
		actor.anim.family = fam
		actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
		var item := WeaponKit.make_archetype(arch)
		actor.rig.hold(&"weapon_r", item)
		actor.weapon = item
		actor.anim.ready = true
		for heavy: bool in [false, true]:
			for dir: StringName in [&"right", &"left", &"overhead", &"thrust"]:
				_tick(actor, 60)
				actor.vitals.stamina = actor.vitals.max_stamina
				actor.fsm.begin_attack(dir, heavy, false)
				var tip := item.get_node("Tip") as Node3D
				var was := tip.global_position
				var best := {}
				var trace := ""
				for i in 240:
					_tick(actor, 1)
					var v := (tip.global_position - was) / DT
					was = tip.global_position
					if actor.fsm.state == ActionFSM.State.ACTIVE:
						var b := item.global_transform.basis.orthonormalized()
						var l := b.inverse() * v
						trace += " %.0f" % rad_to_deg(atan2(l.x, l.z))
						if best.is_empty() or v.length() > (best.vel as Vector3).length():
							best = {vel = v, basis = b, ct = actor.fsm.clip_t, clip = actor.fsm.clip}
					if actor.fsm.state == ActionFSM.State.IDLE:
						break
				if best.is_empty():
					print("%s %s %s: no live frames" % [arch, "heavy" if heavy else "light", dir])
					continue
				var bb: Basis = best.basis
				var lv: Vector3 = bb.inverse() * (best.vel as Vector3)
				var roll := rad_to_deg(atan2(lv.x, lv.z))
				var pt := rad_to_deg(bb.y.angle_to(best.vel))
				print("%s %s %s clip %s ct %.2f: roll %.0f, point %.0f, speed %.1f blade %s vel %s | trace%s" % [arch, "heavy" if heavy else "light", dir,
						best.clip, best.ct, roll, pt, (best.vel as Vector3).length(), str(bb.y.snapped(Vector3.ONE * 0.01)), str((best.vel as Vector3).normalized().snapped(Vector3.ONE * 0.01)), trace])
	quit()
