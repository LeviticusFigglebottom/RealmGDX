extends SceneTree
## Dev probe (weapons): where a weapon's edge (item +Z) looks at rest, in the actor's own axes (+Z his front, -X his
## right), and the roll about the haft (item +Y, degrees) that turns the edge out to his right, away from the body, so
## that a camera in front or behind sees the head's face. Relaxed (out of the fight) and ready.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/tools/probe_rest_roll.gd [-- only=<arch>]

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	for arch: String in ["great_dane_axe", "halberd", "lucerne_warhammer", "battle_axe"]:
		if only != "" and arch != only:
			continue
		for ready: bool in [false, true]:
			var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
			actor.standalone = false
			var mv := WeaponLoadoutController.get_moveset_profile(arch, "", false, "steel")
			var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
			actor.family = fam
			actor.fsm.family = fam
			actor.anim.family = fam
			actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
			var item := WeaponKit.make_archetype(arch)
			actor.rig.hold(&"weapon_r", item)
			actor.weapon = item
			actor.anim.ready = ready
			for i in 120:
				actor.fsm.tick(DT)
				actor._pose(actor.anim.evaluate(DT))
			var inv := actor.global_transform.basis.inverse()
			var b := item.global_transform.basis.orthonormalized()
			var y := inv * b.y
			var z := inv * b.z
			var out := Vector3(-1.0, 0.0, 0.0)                  # his right
			var want := out - y * out.dot(y)
			var roll := rad_to_deg(z.signed_angle_to(want.normalized(), y)) if want.length() > 0.05 else 0.0
			print("%s %s: haft %s edge %s, roll to the right %.0f" % [arch, "ready" if ready else "relaxed", str(y.snapped(Vector3.ONE * 0.01)), str(z.snapped(Vector3.ONE * 0.01)), roll])
			actor.queue_free()
			for i in 2:
				await process_frame
	quit()
