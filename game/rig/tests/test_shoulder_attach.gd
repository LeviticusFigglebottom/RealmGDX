extends SceneTree
## combat-anim 12-17: an upper arm always starts at its shoulder. The arm IK may roll a shoulder toward a far grip
## (VoxelRig.reach `protract`) and a pose may roll it on purpose (`shoulder` in RigPoseKit); past a little of
## either, the upper arm visibly leaves the torso's shoulder and grows out of the chest (the lead's review of
## the two-handed right cut, 12-17). This measures, on the hero's body (RigWorld.spawn_actor, soldier kit), how
## far each upper arm's joint sits from its rest joint on the torso, every tick of: idle, walk, guard (block),
## a full bow draw, a staff cast, and every light and heavy swing in all four directions, for every weapon
## archetype (shields with the arming sword). Third person.
## The joint alone was not enough: it stood on its shoulder while the DRAWN arm's round head, a hand's breadth further in,
## swung up to 12 cm out of the trunk (the owner's gaps, 23 December, with this test green). So the head of the arm as it is
## drawn is measured too, against where it sits at rest (test_shoulder_closed looks at the whole skin).
## Run: godot --headless --path game --script res://rig/tests/test_shoulder_attach.gd [-- only=<item>] [verbose=1]
## (exit = failed checks)

const S := 1.0 / 16.0
const DT := 1.0 / 60.0
## The most a shoulder joint may move off its rest place, in voxels (6 cm): about what a real shoulder girdle
## gives when it reaches or braces. The shield shoulder's deliberate brace is 1.4.
const LIMIT_VOX := 1.6
const HEAD_Y := -0.03               # m from the joint down to the middle of the head (figures before ShoulderJoint)
const HEAD_M := 0.01                # m the drawn arm's head may leave its socket in the trunk
const DIRS: Array[StringName] = [&"right", &"left", &"overhead", &"thrust"]

var fails := 0
var checks := 0
var _only := ""
var _verbose := false


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			_only = a.substr(5)
		elif a == "verbose=1":
			_verbose = true
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("  FAILED shoulder: " + msg)
	elif _verbose:
		print("  ok " + msg)


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	VoxelRig.use_bones = false
	var stage := Node3D.new()
	root.add_child(stage)
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, StandardMaterial3D.new(), StandardMaterial3D.new(),
		GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	for i in 900:                     # (a figure is made in the background)
		await process_frame
		if actor.rig.figure != null and actor.rig._full:
			break
	check(actor.rig.figure != null, "he is drawn as a figure")
	_heads = _heads_of(actor.rig)
	for arch: String in WeaponKit.list_archetypes():
		if _only != "" and arch != _only:
			continue
		var hands := int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1))
		var spec: Dictionary = WeaponLoadoutController._archetype_spec(arch)
		var item := WeaponKit.make_archetype(arch)
		_hold(actor, item, &"heavy" if hands >= 2 else &"blade", StringName(String(spec.get("stance_id", "blade_1h"))))
		actor.rig.hold(&"weapon_l", null)
		_item(actor, arch, false)
	for kind: String in WeaponKit.list_shields():
		if _only != "" and kind != _only:
			continue
		_hold(actor, WeaponKit.make_archetype("arming_sword"), &"blade", &"shield_guard")
		actor.rig.hold(&"weapon_l", WeaponKit.make_shield(kind))
		_item(actor, kind, true)
	stage.free()
	print("SHOULDER ATTACH: %d checks, %d failed (limit %.1f voxels)" % [checks, fails, LIMIT_VOX])
	quit(fails)


const ARM := {"r": 3, "l": 6}        # RigParts.BONES
var _heads := {}


## The middle of each drawn upper arm at the height of its round head, on the arm: about that it turns, so it stays where the
## trunk has its socket.
func _heads_of(rig: VoxelRig) -> Dictionary:
	var lo := {3: Vector3.INF, 6: Vector3.INF}
	var hi := {3: -Vector3.INF, 6: -Vector3.INF}
	var y := (rig.figure.sculpt.heads()[0] as Vector3).y if rig.figure.sculpt.has_method(&"heads") else HEAD_Y
	for sk in rig.skins:
		var a := sk.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var on: PackedInt32Array = a[Mesh.ARRAY_BONES]
		for i in v.size():
			var b := on[i * 4]
			if lo.has(b) and absf(v[i].y - y) < 0.012:
				lo[b] = (lo[b] as Vector3).min(v[i])
				hi[b] = (hi[b] as Vector3).max(v[i])
	return {"r": ((lo[3] as Vector3) + (hi[3] as Vector3)) * 0.5, "l": ((lo[6] as Vector3) + (hi[6] as Vector3)) * 0.5}


func _hold(actor: RigActor, item: Node3D, fam: StringName, st: StringName) -> void:
	actor.family = fam
	actor.fsm.family = fam
	actor.anim.family = fam
	actor.anim.set_weapon_stance(st)
	actor.rig.hold(&"weapon_r", item)
	actor.weapon = item


func _item(actor: RigActor, name: String, shield: bool) -> void:
	var scen: Array = ["idle", "walk", "block"]
	if name == "recurve_bow":
		scen.append("bow_draw")
	elif name == "spell_staff":
		scen.append("staff_cast")
	else:
		for heavy: bool in [false, true]:
			for d: StringName in DIRS:
				scen.append(("heavy " if heavy else "light ") + String(d))
	for sc: String in scen:
		var worst := _scenario(actor, sc, shield)
		for side: String in ["l", "r"]:
			var w: Array = worst[side]
			check(float(w[0]) <= LIMIT_VOX, "%s %s: the %s upper arm sits %.2f voxels off its shoulder at tick %d (limit %.1f)" % [
				name, sc, "left" if side == "l" else "right", float(w[0]), int(w[1]), LIMIT_VOX])
			check(float(w[2]) <= HEAD_M, "%s %s: the %s upper arm as it is drawn has its head %.1f cm out of the trunk at tick %d (limit %.1f)" % [
				name, sc, "left" if side == "l" else "right", float(w[2]) * 100.0, int(w[3]), HEAD_M * 100.0])


func _scenario(actor: RigActor, sc: String, shield: bool) -> Dictionary:
	var fsm: ActionFSM = actor.fsm
	var anim: RigAnimator = actor.anim
	var base := anim.weapon_stance
	fsm.set_block(false)
	anim.speed = 0.0
	anim.sprint_blend = 0.0
	anim.bow_draw_weight = 0.0
	anim.shield_raised = shield
	anim.ready = true
	for i in 45:
		fsm.tick(DT)
		actor._pose(anim.evaluate(DT))
	var ticks := 60
	match sc:
		"idle":
			pass
		"walk":
			anim.speed = 1.6
		"block":
			fsm.set_block(true)
		"bow_draw":
			anim.set_weapon_stance(&"bow_draw")
			anim.bow_draw_weight = 1.0
		"staff_cast":
			anim.set_weapon_stance(&"staff_channel")
		_:
			var parts := sc.split(" ")
			fsm.begin_attack(StringName(parts[1]), parts[0] == "heavy", parts[0] == "heavy")
			ticks = 110
	var worst := {"l": [0.0, -1, 0.0, -1], "r": [0.0, -1, 0.0, -1]}
	for i in ticks:
		fsm.tick(DT)
		actor._pose(anim.evaluate(DT))
		actor.rig.sync_skin(0.0)
		for side: String in ["l", "r"]:
			var b := StringName("upper_arm_" + side)
			var off := ((actor.rig.bones[b] as Node3D).position - (actor.rig.rest[b] as Vector3)).length() / S
			if off > float(worst[side][0]):
				worst[side][0] = off
				worst[side][1] = i
			var head: Vector3 = _heads.get(side, Vector3.ZERO)
			var put: Dictionary = actor.rig._put
			var out := (((put[1] as Transform3D).affine_inverse() * (put[ARM[side]] as Transform3D)) * head).distance_to((actor.rig.rest[b] as Vector3) + head)
			if out > float(worst[side][2]):
				worst[side][2] = out
				worst[side][3] = i
	fsm.set_block(false)
	anim.speed = 0.0
	anim.bow_draw_weight = 0.0
	if anim.weapon_stance != base:
		anim.set_weapon_stance(base)
	return worst
