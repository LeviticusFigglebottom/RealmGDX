extends SceneTree
## Lane prod-motion: the acts of a person among the foes (PersonActs): the chain, the rope that is stuck, the swing on it.
##   godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_person_acts.gd
##   PA1  chain: she goes round once, low, on a foot that stays where it is
##   PA2  hook_stuck: both fists on one line before her, the feet stand, the trunk goes back with every heave
##   PA3  swings_over: right fist over left, over her head's joint, both feet well off the ground, and down again at the end
##   PA4  no bone leaps from one tick to the next                                    (planted: the act laid on at once)

const DT := 1.0 / 60.0
const SEEN: Array[StringName] = [&"hand_r", &"hand_l", &"foot_r", &"foot_l", &"torso", &"head"]
var _bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	_bad += int(not c)


## The act from start to end, `secs` long: every tick's bones.
func _play(clip: StringName, secs: float, abrupt := false) -> Array:
	var look := NpcAssembler.look_for({person_seed = 77, lineage_seed = 5, culture = &"hearthfolk", role = &"merchant",
		wealth = &"common", sex = &"f", age_band = &"adult"}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
	var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
	root.add_child(rig)
	var an := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
	an.leg_k = rig.leg_k
	an.hips_rest = (rig.rest[&"hips"] as Vector3).y
	var rows: Array = []
	var n := int(secs / DT)
	for i in n + 80:
		var pose := an.evaluate(DT)
		var ph := (float(i) - 60.0) / float(n)
		if ph >= 0.0 and ph <= 1.0:
			PersonActs.lay(pose, clip, clampf(ph, 0.2, 0.8) if abrupt else ph, float(i - 60) * DT)
			rig.transform = PersonActs.placed(Transform3D.IDENTITY, clip, clampf(ph, 0.2, 0.8) if abrupt else ph)
		rig.set_pose(pose)
		if i % 10 == 0:
			await process_frame
		if i < 50:
			continue
		var row := {ph = ph}
		for b: StringName in SEEN:
			row[b] = (rig.bones[b] as Node3D).global_transform
		rows.append(row)
	rig.free()
	return rows


func _at(row: Dictionary, b: StringName) -> Vector3:
	return (row[b] as Transform3D).origin


func _leap(rows: Array) -> Array:
	var most := [0.0, &"", 0.0]
	for i in range(1, rows.size()):
		for b: StringName in SEEN:
			var d := _at(rows[i], b).distance_to(_at(rows[i - 1], b))
			if d > most[0]:
				most = [d, b, rows[i].ph]
	return most


func _run() -> void:
	await process_frame
	for act: Array in [[&"chain", 1.6], [&"hook_stuck", 2.4], [&"swings_over", 1.1]]:
		var clip: StringName = act[0]
		var rows := await _play(clip, act[1])
		var ground := minf(_at(rows[0], &"foot_r").y, _at(rows[0], &"foot_l").y)
		var spun := 0.0
		var slid := 0.0
		var low := INF
		var air := 0.0
		var over := INF
		var high := INF
		var gap := 0.0
		var lean := Vector2(INF, -INF)
		var stood := Vector3.INF
		for i in range(1, rows.size()):
			var fa := (rows[i - 1][&"torso"] as Transform3D).basis.z
			var fb := (rows[i][&"torso"] as Transform3D).basis.z
			spun += angle_difference(atan2(fa.x, fa.z), atan2(fb.x, fb.z))
			var ph := float(rows[i].ph)
			if ph < 0.25 or ph > 0.78:
				continue
			var foot := _at(rows[i], &"foot_r")
			if stood == Vector3.INF:
				stood = foot
				if clip == &"chain":
					print("      her right foot stands at %s" % foot.snappedf(0.001))
			slid = maxf(slid, Vector2(foot.x - stood.x, foot.z - stood.z).length())
			low = minf(low, _at(rows[i], &"head").y)
			air = maxf(air, minf(foot.y, _at(rows[i], &"foot_l").y) - ground)
			var r := _at(rows[i], &"hand_r")
			var l := _at(rows[i], &"hand_l")
			over = minf(over, r.y - l.y)
			high = minf(high, r.y - _at(rows[i], &"head").y)
			gap = maxf(gap, absf(r.x - l.x))
			var back := (rows[i][&"torso"] as Transform3D).basis.y.z
			lean = Vector2(minf(lean.x, back), maxf(lean.y, back))
		match clip:
			&"chain":
				_ok("PA1", absf(absf(spun) - TAU) < 0.2 and _at(rows[0], &"head").y - low > 0.12 and slid < 0.12, "once round (%.2f rad), %.0f cm lower, the right foot within %.0f cm" % [spun, (_at(rows[0], &"head").y - low) * 1e2, slid * 1e2])
			&"hook_stuck":
				_ok("PA2", slid < 0.03 and gap < 0.35 and lean.y - lean.x > 0.25, "the foot within %.1f cm, the fists %.0f cm apart sideways at most, the trunk heaves by %.2f" % [slid * 1e2, gap * 1e2, lean.y - lean.x])
			&"swings_over":
				var last := rows[rows.size() - 1] as Dictionary
				_ok("PA3", over > 0.05 and high > 0.1 and air > 0.2 and absf(minf(_at(last, &"foot_r").y, _at(last, &"foot_l").y) - ground) < 0.02,
					"right fist %.0f cm over the left, %.0f cm over the head's joint, both feet %.0f cm off" % [over * 1e2, high * 1e2, air * 1e2])
		var m := _leap(rows)
		_ok("PA4", float(m[0]) < 0.24, "%s: %.0f cm in a tick at most (%s at %.2f)" % [clip, float(m[0]) * 1e2, m[1], m[2]])
	var h := _leap(await _play(&"swings_over", 1.1, true))
	_ok("PA4", float(h[0]) > 0.4, "planted, laid on at once: %.0f cm in a tick" % (float(h[0]) * 1e2))
	print("PERSON ACTS: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(int(_bad > 0))
