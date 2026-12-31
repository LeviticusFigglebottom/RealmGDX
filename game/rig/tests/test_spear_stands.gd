extends SceneTree
## Lane prod-motion: a long weapon out of a fight stands beside whoever carries it, its butt by the ground; level only in a fight.
##   godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_spear_stands.gd
##   SP1  the watch, patrols, travellers and stand-ins (AiProps "spear"), standing, walking, turning, in every pose they are given:
##        within 15 degrees of upright, the butt not in the ground and not over a hand's breadth above it
##   SP2  no point comes within 0.4 m of whoever stands a metre beside, before or behind him
##   SP3  the hero at his ease with every polearm drawn, standing and walking. The two-handed axe and hammer (heavy_2h) are no polearms:
##        by the lead's word of 29 December they are carried in both hands low across the hips (RigStances); of them the 0.4 m is asked
##   planted: as it hung before (VoxelRig.spears_stand false)

const DT := 1.0 / 60.0
const POSES: Array[StringName] = [&"", &"guard", &"guard_talk", &"patrol", &"idle_look"]
var _bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	_bad += int(not c)


## [degrees off upright, height of the lower end, nearest of either end to a neighbour's head, breast or hips]
func _measure(item: Node3D, body: Transform3D, hips: float) -> Array:
	var mi := item.get_node("Mesh") as MeshInstance3D
	var box := mi.mesh.get_aabb()
	var ax := box.get_longest_axis_index()
	var a := box.get_center()
	var b := a
	a[ax] = box.position[ax]
	b[ax] = box.end[ax]
	var inv := body.affine_inverse()
	var p := inv * (mi.global_transform * a)
	var q := inv * (mi.global_transform * b)
	var near := INF
	for n: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		for h: float in [0.6, 1.0, 1.35, 1.7]:
			for e: Vector3 in [p, q]:
				if e.y > 0.35:                      # (the butt stands by his own foot)
					near = minf(near, e.distance_to(n + Vector3.UP * hips / 0.92 * h))
	return [rad_to_deg((q - p).normalized().angle_to(Vector3.UP * signf((q - p).y))), minf(p.y, q.y), near]


func _guard(role: StringName, sex: StringName, kind: StringName, walks: float) -> Array:
	var look := NpcAssembler.look_for({person_seed = hash(role) & 0xFFFF, lineage_seed = 5, culture = &"hearthfolk", role = role,
		wealth = &"common", sex = sex, age_band = &"adult"}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
	var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
	root.add_child(rig)
	var spear := AiProps.make_prop(&"spear")
	rig.hold(&"weapon_r", spear)
	var an := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
	an.leg_k = rig.leg_k
	an.hips_rest = (rig.rest[&"hips"] as Vector3).y
	an.ready = false
	var worst := [0.0, 0.0, INF, INF]
	var yaw := 0.0
	for i in 150:
		if i > 60 and walks == 0.0:
			yaw = PathWalk.turn(yaw, 2.2, DT, 4.0)
		rig.rotation.y = yaw
		an.heading = yaw
		an.speed = walks
		an.local_vel = Vector3(0, 0, walks)
		var pose := NpcAssembler.apply_posture(an.evaluate(DT), look, false, 7.0)
		if kind != &"":
			ResidentPoses.apply(pose, kind, i * DT, rig.leg_drop_m)
		rig.set_pose(pose)
		if i % 10 == 0:
			await process_frame
		if i > 40 and i % 5 == 0:
			var m := _measure(spear, rig.global_transform, an.hips_rest)
			worst = [maxf(worst[0], m[0]), maxf(worst[1], m[1]), minf(worst[2], m[2]), minf(worst[3], m[1])]
	rig.free()
	return worst


func _run() -> void:
	await process_frame
	for who: Array in [[&"guard", &"m"], [&"guard", &"f"], [&"commoner", &"m"]]:
		for kind: StringName in POSES:
			for walks: float in [0.0, 1.35]:
				var r := await _guard(who[0], who[1], kind, walks)
				var id := "%s %s \"%s\" %s" % [who[0], who[1], kind, "walking" if walks > 0.0 else "standing and turning"]
				_ok("SP1", r[0] < 15.0 and r[1] < 0.2 and r[3] > -0.03, "%s: %.0f degrees off upright at most, the butt %.0f to %.0f cm over the ground" % [id, r[0], r[3] * 1e2, r[1] * 1e2])
				_ok("SP2", r[2] > 0.4, "%s: a neighbour is %.2f m from the nearest end" % [id, r[2]])
	VoxelRig.spears_stand = false
	var p := await _guard(&"guard", &"m", &"", 0.0)
	VoxelRig.spears_stand = true
	_ok("SP1", p[0] > 40.0 and p[2] < 0.4, "planted, hanging from the arm: %.0f degrees off, %.2f m from a neighbour" % [p[0], p[2]])
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	var hero: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	hero.standalone = false
	for arch: String in ["ash_spear", "halberd", "lucerne_warhammer", "great_dane_axe"]:
		var spec: Dictionary = WeaponLoadoutController._archetype_spec(arch)
		var it := WeaponKit.make_archetype(arch)
		var fam := &"heavy"
		hero.family = fam
		hero.fsm.family = fam
		hero.anim.family = fam
		hero.set_weapon_stance(StringName(String(spec.get("stance_id", "polearm"))))
		hero.rig.hold(&"weapon_r", it)
		hero.weapon = it
		hero.anim.ready = false
		var off := 0.0
		var near := INF
		for i in 200:
			hero.anim.speed = 1.4 if i > 110 else 0.0
			hero.anim.local_vel = Vector3(0, 0, hero.anim.speed)
			hero._pose(hero.anim.evaluate(DT))
			if i % 10 == 0:
				await process_frame
			if i > 60 and i % 5 == 0:
				var m := _measure(it, hero.global_transform, 0.92)
				off = maxf(off, m[0])
				near = minf(near, m[2])
		_ok("SP3", (off < 35.0 or hero.anim.weapon_stance == &"heavy_2h") and near > 0.4, "the hero at his ease, %s (%s): %.0f degrees off upright at most, a neighbour %.2f m from an end" % [arch, hero.anim.weapon_stance, off, near])
	stage.queue_free()
	await process_frame
	print("SPEAR STANDS: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(int(_bad > 0))
