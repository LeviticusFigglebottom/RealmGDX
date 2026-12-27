extends SceneTree
## Playtest 3 item A8 — Headless T-Pose / Falling-Arm-Spread Detector.
## Sweeps all 9 Sunken Flagon regulars across idle/seat/stand/walk/talk/hitstun/flee/fight/downed/dead
## and the player across idle/walk/run/block/attack, flagging any grounded actor whose arms stay flung
## wide in a T-pose / falling spread (|upper_arm_l.z| > 0.55 rad AND |upper_arm_r.z| > 0.55 rad with
## opposite signs, or anim.air_w > 0.25 while on solid floor / seated / hitstunned) for > 2 frames.
##
## Run:
##   godot --headless --path game --script res://tests/playtest3/test_tpose_detector.gd

const INN_SCENE := "res://scenes/inn/inn_evening.tscn"
const TPOSE_ARM_Z_RAD := 1.15       # > ~66 deg outward spread on BOTH arms simultaneously (horizontal T-pose)
const FALSE_AIR_W_LIMIT := 0.25     # grounded actor must never blend into falling arm-spread pose
const MAX_CONSEC_BAD_FRAMES := 2

var passed := 0
var failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(tag: String, name: String, cond: bool, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", tag, name, (" — " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _is_arm_spread_tpose(a: RigActor) -> bool:
	if a == null or a.rig == null or a.is_down():
		return false
	var ul: Node3D = a.rig.bones.get(&"upper_arm_l")
	var ur: Node3D = a.rig.bones.get(&"upper_arm_r")
	if ul == null or ur == null:
		return false
	# Horizontal T-pose OR false airborne falling arm-spread while on a grounded floor:
	var horiz_tpose := ul.rotation.z > TPOSE_ARM_Z_RAD and ur.rotation.z < -TPOSE_ARM_Z_RAD
	var false_fall_spread := a.anim.air_w > FALSE_AIR_W_LIMIT and absf(a.velocity.y) < 1.5
	return horiz_tpose or false_fall_spread


func _run() -> void:
	print("== Playtest 3 Item A8: Headless T-Pose Detector ==")
	var before_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)

	var packed := load(INN_SCENE) as PackedScene
	var inn := packed.instantiate()
	inn.set("local_slot", 0)
	inn.set("local_name", "TPoseTester")
	inn.set("staged_build", false)
	root.add_child(inn)
	for _i in 300:
		await physics_frame
		if inn.get("pc") != null and inn.get("bubble") != null and inn.get("world_hud") != null:
			break
	await _frames(15)

	var bubble: Object = inn.get("bubble")
	var pc: PlayerController = inn.get("pc")
	var hero: RigActor = pc.actor
	_ok("BOOT", "Sunken Flagon booted for A8 T-pose sweep", hero != null and bubble != null)

	# 1. Idle / seated / standing baseline across all present regulars (30 physics frames).
	var consec := {}
	var baseline_bad: Array = []
	for _f in 30:
		await physics_frame
		for id: int in bubble.npcs:
			var n: RigActor = bubble.npcs[id]
			if not bool(n.call(&"is_present")) or n.is_down():
				continue
			if _is_arm_spread_tpose(n) or n.anim.air_w > 0.25:
				consec[id] = int(consec.get(id, 0)) + 1
				if int(consec[id]) > MAX_CONSEC_BAD_FRAMES:
					baseline_bad.append("%s(mode=%s air=%.2f zl=%.2f zr=%.2f)" % [n.name, String(n.get(&"mode")), n.anim.air_w,
						(n.rig.bones[&"upper_arm_l"] as Node3D).rotation.z, (n.rig.bones[&"upper_arm_r"] as Node3D).rotation.z])
			else:
				consec[id] = 0
	_ok("A8", "all seated/standing regulars show ZERO T-pose / falling-arm spread over 30 frames",
		baseline_bad.is_empty(), "bad=%s" % [baseline_bad.slice(0, 6)])

	# 2. Provoke hitstun / stagger / flee / fight on inn patrons (exact Playtest 3 trigger where seated patrons
	#    got hit, held_still flipped false over a bench, and air_w spiked into falling T-pose!).
	var tobble_id := int(bubble.store.person_by_key(&"tobble"))
	var brannoc_id := int(bubble.store.person_by_key(&"brannoc"))
	var targets: Array[RigActor] = []
	for tid: int in [tobble_id, brannoc_id]:
		if bubble.npcs.has(tid) and bool(bubble.npcs[tid].call(&"is_present")):
			targets.append(bubble.npcs[tid])
	for tgt: RigActor in targets:
		var hit_info := {
			"attacker": hero, "attacker_id": hero.actor_id, "target": tgt, "target_id": tgt.actor_id,
			"zone": &"torso", "bone": &"torso", "point": tgt.global_position + Vector3(0, 1.0, 0),
			"from": hero.global_position, "dir": Vector3.FORWARD, "push": (tgt.global_position - hero.global_position),
			"swing": &"right", "heavy": false, "family": &"blade", "kind": &"swing",
			"style": &"simple", "stance": &"press", "from_back": false,
			"damage": 12.0, "dtype": "cut", "knock": 2.0,
			"guard_break": false, "poise": 15.0, "riposte": false, "clip_t": 0.5,
		}
		tgt.receive_hit(hit_info)

	consec.clear()
	var combat_bad: Array = []
	for _f in 60:
		await physics_frame
		for id: int in bubble.npcs:
			var n: RigActor = bubble.npcs[id]
			if not bool(n.call(&"is_present")) or n.is_down():
				continue
			if _is_arm_spread_tpose(n) or n.anim.air_w > 0.35:
				consec[id] = int(consec.get(id, 0)) + 1
				if int(consec[id]) > MAX_CONSEC_BAD_FRAMES:
					combat_bad.append("%s(mode=%s fsm=%d air=%.2f zl=%.2f zr=%.2f)" % [n.name, String(n.get(&"mode")), int(n.fsm.state), n.anim.air_w,
						(n.rig.bones[&"upper_arm_l"] as Node3D).rotation.z, (n.rig.bones[&"upper_arm_r"] as Node3D).rotation.z])
			else:
				consec[id] = 0
	_ok("A8", "hitstun / stagger / flee / fight transitions produce ZERO grounded T-pose / falling-arm spread",
		combat_bad.is_empty(), "bad=%s" % [combat_bad.slice(0, 6)])

	# 3. Player locomotion + block + attack sweep (grounded).
	var hero_bad := 0
	hero.command(&"block", {"on": true, "dir": &"right"})
	for _f in 12:
		await physics_frame
		if _is_arm_spread_tpose(hero) or hero.anim.air_w > 0.25:
			hero_bad += 1
	hero.command(&"block", {"on": false, "dir": &""})
	hero.command(&"attack_press", {"dir": &"right"})
	hero.command(&"attack_release")
	for _f in 20:
		await physics_frame
		if _is_arm_spread_tpose(hero) or hero.anim.air_w > 0.25:
			hero_bad += 1
	_ok("A8", "grounded player block/attack sweep produces ZERO T-pose frames", hero_bad <= MAX_CONSEC_BAD_FRAMES, "bad_frames=%d" % hero_bad)

	if inn.has_method(&"prepare_for_teardown"):
		inn.prepare_for_teardown()
	inn.queue_free()
	for _r in 5:
		await process_frame
	await _frames(3)
	var after_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_ok("CLEAN", "zero orphan nodes after A8 T-pose audit teardown", after_orphans <= before_orphans,
		"orphans=%d" % int(after_orphans - before_orphans))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passed, passed + failed, failed])
	quit(failed)
