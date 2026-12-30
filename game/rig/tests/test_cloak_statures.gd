extends "res://rig/tests/test_cloak_falls.gd"
## A cloak hangs on everybody as it hangs on a grown man of middle height. The room it makes for gown, thigh and calf was measured on
## him and asked for on a child as well: its cloak stood off from the shoulders by a third of the child's height and hung down
## from there, kinked as if blown and frozen.
##   CS1  standing: how far it is carried out at the hips and at the hem, and the kink between, for each voxel of his height: within
##        FROM_GROWN of the grown man's; walking likewise
##   CS2  ... and it is not short of the legs under it (the heel and calf as drawn)
##   CS3  planted: the grown man's measures for all (VoxelRig.cloak_one_size), and CS1 is red for the children
##   CS4  walking, it slants from the shoulders to the hem: at the hips it is out no more than SLANTS of what it is at the hem
##        (planted: VoxelRig.cloak_shelf, as it was until 30 December)
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_cloak_statures.gd

const FROM_GROWN := 0.035           # of his height; at the hem as a man of his depth, front to back, would measure (a child is deeper for its height)
const SLANTS := 0.75
const FOLK := {
	"grown": {"sex": "m", "person_seed": 77}, "woman": {"sex": "f", "person_seed": 78},
	"boy": {"sex": "m", "person_seed": 41, "age_band": "child"}, "girl": {"sex": "f", "person_seed": 42, "age_band": "child"},
	"girl2": {"sex": "f", "person_seed": 7, "age_band": "child"}, "old": {"sex": "m", "person_seed": 12, "age_band": "elder"},
}


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	var seen := {}
	var planted := {}
	for who: String in FOLK:
		var a := await _one(FOLK[who])
		_ok("CS0", a.rig._full and a.rig._sway.has(VoxelRig.CLOAK_LOW), "%s: a near body, and a cloak on it (%.0f voxels tall)" % [who, _tall(a)])
		if not a.rig._full or not a.rig._sway.has(VoxelRig.CLOAK_LOW):
			continue
		seen[who] = _hangs(a)
		VoxelRig.cloak_one_size = true
		planted[who] = _hangs(a)
		VoxelRig.cloak_one_size = false
		VoxelRig.cloak_shelf = true
		var shelf := _hangs(a)[1]
		VoxelRig.cloak_shelf = false
		var goes: Vector3 = seen[who][1]
		_ok("CS4", goes.x <= goes.y * SLANTS and shelf.x > shelf.y * SLANTS, "%s, walking: out %.3f at the hips to %.3f at the hem; planted %.3f to %.3f" % [who, goes.x, goes.y, shelf.x, shelf.y])
		a.queue_free()
	for who: String in seen:
		for i in 2:
			var got: Vector3 = seen[who][i]
			var man: Vector3 = seen["grown"][i]
			_ok("CS1", _same(got, man), "%s, %s: out %.3f at the hips, %.3f at the hem (the grown man %.3f, %.3f); planted %s" % [who, ["standing", "walking"][i], got.x, got.y, man.x, man.y, planted[who][i]])
			_ok("CS2", got.z <= 0.0, "%s, %s: short of a leg by %.1f mm" % [who, ["standing", "walking"][i], got.z * 1000.0])
	for who: String in ["boy", "girl", "girl2"]:
		if planted.has(who):
			_ok("CS3", not _same(planted[who][0], seen["grown"][0]) or not _same(planted[who][1], seen["grown"][1]), "%s planted: %s" % [who, planted[who]])
	print("CLOAK STATURES: %d of %d" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)


func _same(got: Vector3, man: Vector3) -> bool:
	return got.x - man.x < FROM_GROWN and got.y - man.y < FROM_GROWN


func _tall(a: RigActor) -> float:
	return float((a.rig.desc.get("physique", {}) as Dictionary).get("h", 26.0))


func _one(recipe: Dictionary) -> RigActor:
	var desc := NpcAssembler.build_rig_desc({"role": "commoner", "lineage_seed": 5}.merged(recipe))
	var kit := {"pieces": {}}
	WornLook._lay(kit, GearCatalog.doc().get("body", {}))
	WornLook._lay(kit, (GearCatalog.doc().get("gear_look", {}) as Dictionary).get("arm.cloak", {}))
	desc["worn_kit"] = kit
	var a: RigActor = RigWorld.spawn_actor(root, Vector3.ZERO, 0.0, RigBake.material(), RigBake.material(), desc)
	a.standalone = false
	a.family = &""
	a.anim.family = &""
	a.rig.hold(&"weapon_r", null)
	a.weapon = null
	a.set_weapon_stance(&"fists")
	a.anim.ready = false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:
		await process_frame
		if a.rig.figure != null:
			a.rig._use_full(true)
	a.rig.set_process(false)
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space
	return a


## [standing, walking]: (furthest out at the hips, at the hem, both of his height; how far short of a leg, m)
func _hangs(a: RigActor) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var tall := _tall(a) * VoxelRig.S
	for pace: float in [0.0, 1.2 * _tall(a) / 26.0]:          # (the same step for his legs: a child at a man's pace strides)
		var r := Vector3(0.0, 0.0, -INF)
		a.rig._cloak_off.x = -1.0
		for f in 240:
			a.anim.speed = pace
			a.anim.local_vel = Vector3(0.0, 0.0, pace)
			a.position.z += pace * DT
			a.fsm.tick(DT)
			a._pose(a.anim.evaluate(DT))
			a.rig._eye_m = 0.0
			a.rig.sync_skin(DT)
			if f > 90:
				r.x = maxf(r.x, a.rig._cloak_off.y / tall)
				r.y = maxf(r.y, a.rig._cloak_off.x / (float((a.rig.desc.physique as Dictionary).gz) / 0.8 * RigPhysique.REF_H * VoxelRig.S))
				r.z = maxf(r.z, _short(a))
		out.append(r)
	return out


## How far a calf or heel is behind the cloth, where the cloth is as low as that (m; below 0: it is before it).
func _short(a: RigActor) -> float:
	var s: Dictionary = a.rig._sway[VoxelRig.CLOAK_LOW]
	var trunk := a.rig.drawn_bone(int(s.on))
	var here := trunk.affine_inverse() * a.rig._cloak_now
	var tip := here * (s.tip as Vector3)
	var worst := -INF
	for leg: Array in VoxelRig.CLOAK_LEGS:
		for i: int in [1, 2]:
			var p := trunk.affine_inverse() * a.rig.drawn_bone(leg[i]).origin
			if p.y >= tip.y:
				worst = maxf(worst, tip.z - p.z)
	return worst
