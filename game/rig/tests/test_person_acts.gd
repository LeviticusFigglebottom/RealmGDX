extends SceneTree
## Lane prod-motion: the acts of a person among the foes (PersonActs): the chain, the rope that is stuck, the swing on it.
##   godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_person_acts.gd
##   PA1  chain: she goes round once, low, on a foot that stays where it is, and has come round to her front as the blow lands
##   PA2  hook_stuck: both fists on one line before her, the feet stand, the trunk goes back with every heave
##   PA3  swings_over: right fist over left, over her head's joint, both feet well off the ground, and down again at the end
##   PA4  no bone leaps from one tick to the next                                    (planted: the act laid on at once)
##   PA5  hook: whirled and let fly over her head, from a foot that stands; the hand is before her when it lands
##   PA6  sits: the wrists over the table's top; gets_up: a hand at the shelf's height, a hand at the sandglass, and she stands
##   PA7  wades: the feet come up higher than in a walk                                    (planted: a plain walk)
##   PA8  hangs: her wrists on the quay's edge, the feet under it; pulled_up: at the end she stands on it; lets_go: her head goes under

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
		var ph := (float(i) - 60.0) / float(n)
		an.sit = &"sit" if clip == &"sits" or clip == &"gets_up" and ph < 0.18 else &""
		an.speed = 0.7 if clip in [&"wades", &"walks"] else 0.0
		an.local_vel = Vector3(0.0, 0.0, an.speed)
		var pose := an.evaluate(DT)
		if ph >= 0.0 and (ph <= 1.0 or PersonActs.HELD_IN.has(clip)):
			PersonActs.lay(pose, clip, clampf(ph, 0.2, 0.8) if abrupt else ph, float(i - 60) * DT)
			rig.transform = PersonActs.placed(Transform3D.IDENTITY, clip, clampf(ph, 0.2, 0.8) if abrupt else ph)
		rig.set_pose(pose)
		if i % 10 == 0:
			await process_frame
		if i < 50:
			continue
		var row := {ph = ph}
		for b: StringName in SEEN + ([&"lower_arm_r"] as Array[StringName]):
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
				var front := Vector3.INF
				for r: Dictionary in rows:
					if front == Vector3.INF and float(r.ph) >= PersonActs.LANDS:
						front = PersonActs.placed(Transform3D.IDENTITY, clip, float(r.ph)).basis.z
				_ok("PA1", front.z > 0.95, "she looks where she aims as the blow lands (%.2f)" % front.z)
				_ok("PA1", absf(absf(spun) - TAU) < 0.2 and _at(rows[0], &"head").y - low > 0.12 and slid < 0.12, "once round (%.2f rad), %.0f cm lower, the right foot within %.0f cm" % [spun, (_at(rows[0], &"head").y - low) * 1e2, slid * 1e2])
			&"hook_stuck":
				_ok("PA2", slid < 0.03 and gap < 0.35 and lean.y - lean.x > 0.25, "the foot within %.1f cm, the fists %.0f cm apart sideways at most, the trunk heaves by %.2f" % [slid * 1e2, gap * 1e2, lean.y - lean.x])
			&"swings_over":
				var last := rows[rows.size() - 1] as Dictionary
				_ok("PA3", over > 0.05 and high > 0.1 and air > 0.2 and absf(minf(_at(last, &"foot_r").y, _at(last, &"foot_l").y) - ground) < 0.02,
					"right fist %.0f cm over the left, %.0f cm over the head's joint, both feet %.0f cm off" % [over * 1e2, high * 1e2, air * 1e2])
		var m := _leap(rows)
		_ok("PA4", float(m[0]) < 0.24, "%s: %.0f cm in a tick at most (%s at %.2f)" % [clip, float(m[0]) * 1e2, m[1], m[2]])
	await _more()
	var h := _leap(await _play(&"swings_over", 1.1, true))
	_ok("PA4", float(h[0]) > 0.4, "planted, laid on at once: %.0f cm in a tick" % (float(h[0]) * 1e2))
	print("PERSON ACTS: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(int(_bad > 0))


## Highest, lowest of `b` over `rows` from `a` to `z` of the act.
func _span(rows: Array, b: StringName, a := 0.0, z := 1.0) -> Vector2:
	var out := Vector2(-INF, INF)
	for r: Dictionary in rows:
		if float(r.ph) >= a and float(r.ph) <= z:
			out = Vector2(maxf(out.x, _at(r, b).y), minf(out.y, _at(r, b).y))
	return out


func _more() -> void:
	var got := {}
	for act: Array in [[&"hook", 1.8], [&"sits", 7.0], [&"gets_up", 1.8], [&"wades", 3.0], [&"walks", 3.0], [&"hangs", 3.0], [&"pulled_up", 1.5], [&"lets_go", 2.5]]:
		var rows := await _play(act[0], act[1])
		got[act[0]] = rows
		if act[0] == &"walks":
			continue
		# (what is held is judged once it is there: how she came into it is the scene's; and nobody gets up from her book who did not
		# read, or is pulled up or lets go who did not hang there before, nor stands where she stood after it)
		var m := _leap(rows.filter(func(r: Dictionary) -> bool: return float(r.ph) > 0.01 and (float(r.ph) <= 1.0 or act[0] == &"gets_up")) if act[0] in [&"pulled_up", &"lets_go", &"gets_up"] else rows)
		_ok("PA4", float(m[0]) < 0.24 or PersonActs.HELD_IN.has(act[0]), "%s: %.0f cm in a tick at most (%s at %.2f)" % [act[0], float(m[0]) * 1e2, m[1], m[2]])
	var stood := _at(got[&"hook"][0], &"foot_r").y
	var hook: Array = got[&"hook"]
	var hand := _span(hook, &"hand_r", 0.15, 0.4)
	var slid := 0.0
	var before := 0.0
	var bent := -INF                  # how far the elbow is over the hand once it has let fly
	for r: Dictionary in hook:
		if float(r.ph) > PersonActs.LANDS and float(r.ph) < 0.78:
			bent = maxf(bent, _at(r, &"lower_arm_r").y - _at(r, &"hand_r").y)
		if absf(float(r.ph) - PersonActs.LANDS) < 0.02:
			before = maxf(before, _at(r, &"hand_r").z - _at(r, &"torso").z)
		if float(r.ph) > 0.25 and float(r.ph) < 0.8:
			slid = maxf(slid, _at(r, &"foot_r").distance_to(_at(hook[60], &"foot_r")))
	_ok("PA5", hand.y > _span(hook, &"head", 0.15, 0.4).x and before > 0.35 and slid < 0.04 and bent < 0.04, "the elbow %.1f cm over the hand after the throw; the hand %.2f to %.2f m high, her head's joint %.2f; %.2f m before her as it lands; the foot within %.1f cm" % [bent * 1e2, hand.y, hand.x, _span(hook, &"head", 0.15, 0.4).x, before, slid * 1e2])
	var rd := _span(got[&"sits"], &"hand_l", 0.3)
	var up: Array = got[&"gets_up"]
	var shelf := _span(up, &"hand_r", 0.4, 0.55).x
	var glass := INF
	for r: Dictionary in up:
		if float(r.ph) > 0.64 and float(r.ph) < 0.76:
			glass = minf(glass, absf(_at(r, &"hand_l").y - 0.85))
	_ok("PA6", rd.y > 0.74 and rd.x < 0.95 and shelf > 1.6 and glass < 0.15 and _at(up[-1], &"head").y > _at(got[&"sits"][60], &"head").y + 0.3,
		"reading, the wrist %.2f to %.2f m high; at the shelf %.2f; %.2f off the sandglass; the head from %.2f to %.2f" % [rd.y, rd.x, shelf, glass, _at(got[&"sits"][60], &"head").y, _at(up[-1], &"head").y])
	var wade := _span(got[&"wades"], &"foot_r", 0.4)
	var walk := _span(got[&"walks"], &"foot_r", 0.4)
	_ok("PA7", wade.x - walk.x > 0.06, "wading, the foot comes up to %.2f m, walking to %.2f (the planted one)" % [wade.x, walk.x])
	var hl := _span(got[&"hangs"], &"hand_l", 0.3)
	var hr := _span(got[&"hangs"], &"hand_r", 0.3)
	var hf := _span(got[&"hangs"], &"foot_r", 0.3)
	var on := _at((got[&"pulled_up"] as Array).filter(func(r: Dictionary) -> bool: return float(r.ph) <= 1.0)[-1], &"foot_r").y
	var up_in := 0.0                   # how high her lower foot is over the stone once she is over it, and how deep in it
	var under := 0.0
	var line := ""
	for r: Dictionary in got[&"pulled_up"]:
		if float(r.ph) > 0.6 and float(r.ph) <= 1.0:
			up_in = maxf(up_in, minf(_at(r, &"foot_r").y, _at(r, &"foot_l").y) - stood - PersonActs.EDGE_H)
			var low := minf(_at(r, &"foot_r").y, _at(r, &"foot_l").y) - stood - PersonActs.EDGE_H
			if float(r.ph) > 0.68:
				under = minf(under, low)
			if line.count(" ") < 40 and (got[&"pulled_up"] as Array).find(r) % 4 == 0:
				line += " %.2f:%.2f" % [r.ph, low]
	_ok("PA8", up_in < 0.12 and under > -0.05, "drawn in over the edge, her feet are %.2f m over the stone at most and %.2f in it:%s" % [up_in, -under, line])
	var gone := _span(got[&"lets_go"], &"head", 0.9).y
	_ok("PA8", minf(hl.y, hr.y) > PersonActs.EDGE_H and maxf(hl.x, hr.x) < PersonActs.EDGE_H + 0.16 and hf.x < stood and absf(on - stood - PersonActs.EDGE_H) < 0.03 and gone < 0.0,
		"the wrists %.2f to %.2f m high, the feet at %.2f at most (standing %.2f); pulled up she stands %.2f m over the edge's height; let go, her head is at %.2f" % [minf(hl.y, hr.y), maxf(hl.x, hr.x), hf.x, stood, on - stood - PersonActs.EDGE_H, gone])
