extends SceneTree
## Lane prod-motion: a fright, begging on a knee, running in fear, a hand on the wound (FearActs), as the people's lane plays them.
##   godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_fear_acts.gd
##   FE1  startled: within a quarter of a second both hands are before the breast, clear of it and of each other, and the head has gone back
##   FE2  begs: one knee is on the ground, both hands over the shoulders' height, the head bowed
##   FE3  flees: he looks back over either shoulder, and no foot leaves the way it goes without it
##   FE4  hurt: the hand lies at his side, not in it and not off it, as he stands and as he walks
##   FE5  no bone leaps from one tick to the next, into it and out of it                        (planted: laid on at once)
##   FE6  the cheap figure and the fighting body, told the same, stand alike in every tick
##   FE8  planted: the pose as it was written has the knee in the ground
##   FE7  planted: without the layer FE1, FE2 and FE4 are red

const DT := 1.0 / 60.0
const SEEN: Array[StringName] = [&"hand_r", &"hand_l", &"foot_r", &"foot_l", &"torso", &"head", &"lower_leg_r", &"lower_leg_l", &"hips"]
const V := 1.0 / 16.0
var _bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	_bad += int(not c)


func _figure() -> Array:
	var look := NpcAssembler.look_for({person_seed = 77, lineage_seed = 5, culture = &"hearthfolk", role = &"merchant",
		wealth = &"common", sex = &"m", age_band = &"adult"}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
	var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
	root.add_child(rig)
	var an := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
	an.leg_k = rig.leg_k
	an.hips_rest = (rig.rest[&"hips"] as Vector3).y
	return [rig, an]


## Stands a second, is told `what` for `secs`, and stands again. `set_at`: every weight whole at once (the planted fault).
func _play(what: StringName, secs: float, pace := 0.0, at_once := false) -> Array:
	var fig := _figure()
	var rig: VoxelRig = fig[0]
	var an: RigAnimator = fig[1]
	var rows: Array = []
	var n := int(secs / DT)
	for i in 60 + n + 60:
		var on := i >= 60 and i < 60 + n
		an.fear = what if on and what != &"hurt" else &""
		an.hurt = on and what == &"hurt"
		if at_once and on and what != &"hurt":
			an._fear_w[what] = 1.0
		an.speed = pace
		an.local_vel = Vector3(0.0, 0.0, pace)
		rig.set_pose(an.evaluate(DT))
		var row := {on = on, i = i - 60, torso_t = (rig.bones[&"torso"] as Node3D).global_transform}
		for b: StringName in SEEN:
			row[b] = (rig.bones[b] as Node3D).global_transform
		row[&"sh"] = (rig.bones[&"upper_arm_r"] as Node3D).global_position
		row[&"fist_r"] = row[&"hand_r"] * Vector3(0.0, -1.5 * V, 0.0)
		row[&"fist_l"] = row[&"hand_l"] * Vector3(0.0, -1.5 * V, 0.0)
		rows.append(row)
		if i % 20 == 0:
			await process_frame
	rig.free()
	return rows


func _o(row: Dictionary, b: StringName) -> Vector3:
	return (row[b] as Transform3D).origin


func _leap(rows: Array, from := 40) -> Array:
	var most := [0.0, &"", 0]
	for i in range(from, rows.size()):
		for b: StringName in SEEN:
			var d := _o(rows[i], b).distance_to(_o(rows[i - 1], b))
			if d > float(most[0]):
				most = [d, b, rows[i].i]
	return most


func _startled(rows: Array) -> bool:
	var r: Dictionary = rows[60 + 16]
	var was: Dictionary = rows[58]
	var inv := (r.torso_t as Transform3D).affine_inverse()
	var a: Vector3 = inv * (r[&"fist_r"] as Vector3) / V
	var b: Vector3 = inv * (r[&"fist_l"] as Vector3) / V
	print("    fists %s %s, head back %.3f" % [a.snappedf(0.1), b.snappedf(0.1), _o(was, &"head").z - _o(r, &"head").z])
	return a.z > 4.0 and b.z > 4.0 and a.y > 2.5 and b.y > 2.0 and b.x - a.x > 3.0 and _o(was, &"head").z - _o(r, &"head").z > 0.04


func _begs(rows: Array) -> bool:
	var r: Dictionary = rows[60 + 100]
	var knee := minf(_o(r, &"lower_leg_r").y, _o(r, &"lower_leg_l").y)
	var bow := (r[&"head"] as Transform3D).basis.z.normalized().y
	print("    knee %.3f over the floor, fists %.3f %.3f over the shoulder, face %.2f down" % [knee, r[&"fist_r"].y - r[&"sh"].y, r[&"fist_l"].y - r[&"sh"].y, -bow])
	return knee > 0.05 and knee < 0.17 and r[&"fist_r"].y > r[&"sh"].y and r[&"fist_l"].y > r[&"sh"].y and bow < -0.3


func _hurt(rows: Array) -> bool:
	var far := 0.0
	var near := INF
	for i in range(60 + 50, 60 + 110):
		var r: Dictionary = rows[i]
		var p: Vector3 = (r.torso_t as Transform3D).affine_inverse() * (r[&"fist_l"] as Vector3) / V
		var off := maxf(absf(p.x) - 3.4, absf(p.z) - 2.3)              # (the trunk's half breadth and depth at the ribs)
		far = maxf(far, off)
		near = minf(near, off)
		if p.y < -2.0 or p.y > 3.5:
			far = INF
	print("    the hand %.2f to %.2f voxels off his side, at %s" % [near, far, ((rows[150].torso_t as Transform3D).affine_inverse() * (rows[150][&"fist_l"] as Vector3) / V).snappedf(0.1)])
	return near > -0.3 and far < 1.6


func _run() -> void:
	await process_frame
	var s := await _play(&"startled", 1.0)
	_ok("FE1", _startled(s), "he starts back")
	var b := await _play(&"begs", 2.0)
	_ok("FE2", _begs(b), "on a knee, hands up, head bowed")
	var f := await _play(&"flees", 4.8, 4.3)
	var least := 0.0
	var most := 0.0
	for r: Dictionary in f:
		if r.on:
			var z := (r[&"head"] as Transform3D).basis.z.normalized()
			least = minf(least, atan2(z.x, z.z))
			most = maxf(most, atan2(z.x, z.z))
	_ok("FE3", least < -0.8 and most > 0.8 and maxf(-least, most) < 1.6, "he looks back over either shoulder: %.0f and %.0f degrees" % [rad_to_deg(least), rad_to_deg(most)])
	var h := await _play(&"hurt", 2.0)
	_ok("FE4", _hurt(h), "standing, his hand is on his side")
	var hw := await _play(&"hurt", 2.0, 1.4)
	_ok("FE4", _hurt(hw), "walking")
	for row: Array in [["startled", s, 0.09], ["begs", b, 0.09], ["hurt", h, 0.09]]:
		var l := _leap(row[1])
		_ok("FE5", float(l[0]) < float(row[2]), "%s: %.3f m in a tick at most (%s, tick %d)" % [row[0], l[0], l[1], l[2]])
	var torn := _leap(await _play(&"startled", 1.0, 0.0, true))
	_ok("FE5", float(torn[0]) > 0.09, "planted, at once: %.3f m" % torn[0])
	await _alike()
	var none := await _play(&"", 2.0)
	_ok("FE7", not _startled(none) and not _begs(none) and not _hurt(none), "planted: without it none of the three is seen")
	RigAnimator.kneels_deep = true
	_ok("FE8", not _begs(await _play(&"begs", 2.0)), "planted: the hips as low as they were written")
	RigAnimator.kneels_deep = false
	print("FEAR ACTS: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(int(_bad > 0))


## A RigActor's animator and a figure's, both told the same from the same moment.
func _alike() -> void:
	var fig := _figure()
	var an: RigAnimator = fig[1]
	var body := RigAnimator.new(an.style, ActionFSM.new(an.style))
	body.leg_k = an.leg_k
	body.hips_rest = an.hips_rest
	body.weapon_stance = an.weapon_stance
	body.ready = an.ready
	var worst := 0.0
	for what: StringName in FearActs.KINDS:
		for i in 60:
			for x: RigAnimator in [an, body]:
				x.fear = what
				x.hurt = i > 30
			var p := an.evaluate(DT)
			var q := body.evaluate(DT)
			for k: StringName in [&"upper_arm_r", &"lower_arm_r", &"upper_arm_l", &"lower_arm_l", &"torso", &"head"]:
				var d := Quaternion.from_euler(p.get(k, Vector3.ZERO)).angle_to(Quaternion.from_euler(q.get(k, Vector3.ZERO)))
				worst = maxf(worst, d)
	(fig[0] as Node).free()
	_ok("FE6", worst < deg_to_rad(6.0), "figure and body differ by %.1f degrees at most" % rad_to_deg(worst))
