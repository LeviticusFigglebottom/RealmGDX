extends SceneTree
## combat-anim 12-17 (lead review 2): no arm runs through the chest. test_shoulder_attach keeps the joint on the
## shoulder; this keeps the rest of the arm out of the torso: points on the axis and on the surface of each upper
## arm and forearm (the part's box, kit plates and pauldron included: VoxelRig.meshes) are sampled every tick and
## measured for depth inside the torso's box. The first 2.5 voxels from the shoulder joint (and down the upper
## arm's line, so the shoulder cap and pauldron over the joint) are the joint itself and are not counted. Kits: soldier and knight (plate). Scenarios as test_shoulder_attach.
## Run: godot --headless --path game --script res://rig/tests/test_arm_clear.gd [-- only=<item>] [kit=soldier] [verbose=1]
## (exit = failed checks)
##
## (the joint check this grew from:) an upper arm always starts at its shoulder. The arm IK may roll a shoulder toward a far grip
## (VoxelRig.reach `protract`) and a pose may roll it on purpose (`shoulder` in RigPoseKit); past a little of
## either, the upper arm visibly leaves the torso's shoulder and grows out of the chest (the lead's review of
## the two-handed right cut, 12-17). This measures, on the hero's body (RigWorld.spawn_actor, soldier kit), how
## far each upper arm's joint sits from its rest joint on the torso, every tick of: idle, walk, guard (block),
## a full bow draw, a staff cast, and every light and heavy swing in all four directions, for every weapon
## archetype (shields with the arming sword). Third person.
## Run: godot --headless --path game --script res://rig/tests/test_shoulder_attach.gd [-- only=<item>] [verbose=1]
## (exit = failed checks)

const S := 1.0 / 16.0
const DT := 1.0 / 60.0
## The most a shoulder joint may move off its rest place, in voxels (6 cm): about what a real shoulder girdle
## gives when it reaches or braces. The shield shoulder's deliberate brace is 1.4.
## The arm's own line (shoulder to elbow to wrist) may graze the torso box by a voxel (a hanging arm's line is
## 0.6 inside it: the box is square where the sculpted chest is not); the part's surface
## (a box: its corners cut the torso box's edges when an arm lies against the chest, as a guard does) by 1.5.
const LIMIT_VOX := 1.6
const AXIS_VOX := 1.0
const JOINT_VOX := 2.5
const AXIS_N := 6
const ARM: Array[StringName] = [&"upper_arm_l", &"lower_arm_l", &"upper_arm_r", &"lower_arm_r"]
const NEXT := {&"upper_arm_l": &"lower_arm_l", &"lower_arm_l": &"hand_l", &"upper_arm_r": &"lower_arm_r", &"lower_arm_r": &"hand_r"}
const DIRS: Array[StringName] = [&"right", &"left", &"overhead", &"thrust"]

var fails := 0
var checks := 0
var _only := ""
var _verbose := false
var _kits: Array[StringName] = [&"soldier", &"knight"]
var _kit := &""


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			_only = a.substr(5)
		elif a.begins_with("kit="):
			_kits = [StringName(a.substr(4))]
		elif a == "verbose=1":
			_verbose = true
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("  FAILED arm_clear: " + msg)
	elif _verbose:
		print("  ok " + msg)


func _run() -> void:
	for k in _kits:
		_kit = k
		_run_kit(k)
	print("ARM CLEAR: %d checks, %d failed (into the torso past %.1f voxels from the shoulder: line %.1f, surface %.1f)" % [checks, fails, JOINT_VOX, AXIS_VOX, LIMIT_VOX])
	quit(fails)


func _run_kit(kit: StringName) -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, StandardMaterial3D.new(), StandardMaterial3D.new(),
		GearLayers.hero_desc(kit))
	actor.standalone = false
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
			var ax: Array = worst["axis_" + side]
			var who := "left" if side == "l" else "right"
			check(float(ax[0]) <= AXIS_VOX and float(w[0]) <= LIMIT_VOX, "%s %s %s: the %s arm's line (%s) is %.2f voxels inside the torso at tick %d (limit %.1f), its surface (%s) %.2f at tick %d (limit %.1f)" % [
				_kit, name, sc, who, String(ax[2]), float(ax[0]), int(ax[1]), AXIS_VOX, String(w[2]), float(w[0]), int(w[1]), LIMIT_VOX])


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
	var worst := {"l": [0.0, -1, ""], "r": [0.0, -1, ""], "axis_l": [0.0, -1, ""], "axis_r": [0.0, -1, ""]}
	for i in ticks:
		fsm.tick(DT)
		actor._pose(anim.evaluate(DT))
		var tm := actor.rig.meshes[&"torso"] as MeshInstance3D
		var tinv := tm.global_transform.affine_inverse()
		var tbox := tm.mesh.get_aabb()
		var vox := S * actor.rig.global_transform.basis.get_scale().y
		for b: StringName in ARM:
			var side := String(b).right(1)
			var sh := (actor.rig.bones[StringName("upper_arm_" + side)] as Node3D).global_position
			var pts := _points(actor.rig, b)
			var down := ((actor.rig.bones[NEXT[b]] as Node3D).global_position - (actor.rig.bones[b] as Node3D).global_position).normalized()
			for j in pts.size():
				var p: Vector3 = pts[j]
				# The joint: within 2.5 voxels of the shoulder, or (the shoulder cap and pauldron, which ride over
				# the joint) less than 2.5 voxels down the upper arm's own line.
				if p.distance_to(sh) < JOINT_VOX * vox or (String(b).begins_with("upper") and (p - sh).dot(down) < JOINT_VOX * vox):
					continue
				var d := _depth(tbox, tinv * p) / vox
				var key := ("axis_" + side) if j < AXIS_N else side
				if d > float(worst[key][0]):
					worst[key] = [d, i, String(b)]
					if _verbose and d > LIMIT_VOX:
						var mi := actor.rig.meshes[b] as MeshInstance3D
						print("    deep %s %s t%d %.2f: point %s in the part box %s, torso-box point %s of %s" % [sc, b, i, d,
							str((mi.global_transform.affine_inverse() * p / vox).snappedf(0.1)), str(mi.mesh.get_aabb().size / vox),
							str(((tinv * p) / vox).snappedf(0.1)), str(tbox.size / vox)])
	fsm.set_block(false)
	anim.speed = 0.0
	anim.bow_draw_weight = 0.0
	if anim.weapon_stance != base:
		anim.set_weapon_stance(base)
	return worst


## Points on a bone's axis (joint to the next joint) and on the surface of its part box (a 3 x 3 x 3 lattice's
## outer points), world space.
func _points(rig: VoxelRig, b: StringName) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var a := (rig.bones[b] as Node3D).global_position
	var e := (rig.bones[NEXT[b]] as Node3D).global_position
	for k in AXIS_N:
		out.append(a.lerp(e, float(k) / float(AXIS_N - 1)))
	var mi := rig.meshes.get(b, null) as MeshInstance3D
	if mi != null and mi.mesh != null:
		var bb := mi.mesh.get_aabb()
		for x in 3:
			for y in 3:
				for z in 3:
					if x == 1 and y == 1 and z == 1:
						continue
					out.append(mi.global_transform * (bb.position + bb.size * Vector3(x, y, z) * 0.5))
	return out


## How deep a point (box space) is inside the box: 0 outside, else the distance to the nearest face.
func _depth(bb: AABB, p: Vector3) -> float:
	var c := bb.get_center()
	var h := bb.size * 0.5
	var q := (p - c).abs()
	if q.x >= h.x or q.y >= h.y or q.z >= h.z:
		return 0.0
	return minf(h.x - q.x, minf(h.y - q.y, h.z - q.z))
