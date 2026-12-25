extends SceneTree
## combat-anim 12-17 (the lead's ruling): a blow's drawn step moves the body and the blade but not the capsule, so the
## drawn body must never pass into a wall or a foe before it. RigActor._step_room casts a ray at the waist while
## attacking and VoxelRig.step_room clamps the drawn hips to it.
##   REACH   in the open, how far forward each class's blows carry the drawn hips (metres; for combat-feel's reach)
##   WALL    with a wall 5 cm before the capsule, the drawn hips and chest never pass it
## Run: godot --headless --path game --script res://rig/tests/test_step_room.gd   (exit = failed checks)

const DT := 1.0 / 60.0
const KITS: Array[String] = ["arming_sword", "bastard_longsword", "ash_spear"]
const DIRS: Array[StringName] = [&"right", &"left", &"overhead", &"thrust"]

var fails := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print("  %s %s" % ["ok    " if ok else "FAILED", msg])


func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var floor := StaticBody3D.new()
	var fs := CollisionShape3D.new()
	var fb := BoxShape3D.new()
	fb.size = Vector3(40.0, 1.0, 40.0)
	fs.shape = fb
	fs.position = Vector3(0.0, -0.5, 0.0)
	floor.add_child(fs)
	stage.add_child(floor)
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	var wall := StaticBody3D.new()
	var ws := CollisionShape3D.new()
	var wb := BoxShape3D.new()
	wb.size = Vector3(4.0, 3.0, 0.2)
	ws.shape = wb
	wall.add_child(ws)
	stage.add_child(wall)
	for k: String in KITS:
		_arm(actor, k)
		for heavy: bool in [false, true]:
			var open_reach := 0.0
			var wall_worst := -INF
			for at_wall: bool in [false, true]:
				# The wall's face 5 cm before the capsule (the body faces +z), or far away.
				wall.position = Vector3(0.0, 1.5, (RigActor.RADIUS + 0.05 + 0.1) if at_wall else 30.0)
				for i in 3:
					await physics_frame
				var face := wall.position.z - 0.1
				for dir: StringName in DIRS:
					_tick(actor, 40)
					actor.vitals.stamina = actor.vitals.max_stamina
					actor.fsm.begin_attack(dir, heavy, false)
					var rest_z := (actor.rig.rest[&"hips"] as Vector3).z
					for i in 150:
						_tick(actor, 1)
						var hz := ((actor.rig.bones[&"hips"] as Node3D).position.z - rest_z) * actor.rig.global_basis.get_scale().z
						var chest := (actor.rig.bones[&"torso"] as Node3D).global_transform * Vector3(0.0, 4.0 / 16.0, 2.8 / 16.0)
						if at_wall:
							wall_worst = maxf(wall_worst, chest.z - face)
						else:
							open_reach = maxf(open_reach, hz)
						if actor.fsm.state == ActionFSM.State.IDLE:
							break
			print("REACH %s %s: the drawn hips carry %.2f m forward" % [k, "heavy" if heavy else "light", open_reach])
			_check(wall_worst <= 0.0, "%s %s: at a wall 5 cm off, the chest's front stays %.2f m short of it" % [k, "heavy" if heavy else "light", -wall_worst])
	actor.queue_free()
	stage.queue_free()
	await process_frame
	print("STEP ROOM: %d checks, %d failed" % [checks, fails])
	quit(fails)


func _tick(actor: RigActor, n: int) -> void:
	for i in n:
		actor.fsm.tick(DT)
		actor._step_room()
		actor._pose(actor.anim.evaluate(DT))


func _arm(actor: RigActor, arch: String) -> void:
	var mv := WeaponLoadoutController.get_moveset_profile(arch, "", false, "steel")
	var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
	actor.family = fam
	actor.fsm.family = fam
	actor.anim.family = fam
	actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
	var item := WeaponKit.make_archetype(arch)
	actor.rig.hold(&"weapon_r", item)
	actor.weapon = item
