extends SceneTree
## Who kneels in the stocks has neck and wrists in the holes of the board, whatever their build, sex or age (InStocks), on the
## planks and behind the board; the holes are where the prop has them; no hat goes behind the board.
##   godot --headless --path game --script res://ai/tests/test_in_stocks.gd      exit = failed checks

const V := 1.0 / 16.0
const NECK_FREE := 0.045            # metres the middle of the neck may lie from the middle of its hole
const WRIST_FREE := 0.035
var _n := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String, got := "") -> void:
	_n += 1
	if not ok:
		_bad += 1
	print("  [%s] %s -- %s" % ["PASS" if ok else "FAIL", what, got])


func _run() -> void:
	_holes()
	var worst := {}
	for i in 24:
		var folk: StringName = [&"hearthfolk", &"forgefolk", &"fjordfolk", &"wellfolk"][(i / 6) % 4]
		var look := _look(i, folk, true)
		var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
		root.add_child(rig)
		rig.position = Vector3(7.0, 2.0, -3.0) + InStocks.place(Vector3.ZERO)
		rig.rotation.y = 0.7 * i
		await process_frame
		var anim := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle).fit(rig)
		anim.on_floor = true
		for t: float in [0.0, 3.0, 11.0]:
			var pose: Dictionary = anim.evaluate(0.016)
			pose = NpcAssembler.apply_posture(pose, look, false, 7.0, rig.bearing_of(look))
			var plain := pose.duplicate()
			InStocks.pose(pose, rig, t)
			rig.set_pose(pose)
			InStocks.arms(rig, t)
			var m := measure(rig)
			m["who"] = "%d %s %s, second %d" % [i, folk, look.recipe.get(&"age_band", ""), int(t)]
			for k: String in ["neck", "wrist_r", "wrist_l", "shoulder", "foot_low", "foot_back", "elbow_low"]:
				if not worst.has(k) or float(m[k]) > float(worst[k][0]):
					worst[k] = [m[k], m.who]
			if i == 0 and t == 0.0:
				ResidentPoses.apply(plain, &"kneel", 0.0, rig.leg_drop_m)
				rig.set_pose(plain)
				var old := measure(rig)
				_check(old.neck > NECK_FREE and old.wrist_r > WRIST_FREE, "planted, one who only kneels there has neither neck nor wrists in the holes", "%.3f, %.3f" % [old.neck, old.wrist_r])
		rig.queue_free()
	_check(worst.neck[0] < NECK_FREE, "every neck goes through its hole", str(worst.neck))
	_check(worst.wrist_r[0] < WRIST_FREE and worst.wrist_l[0] < WRIST_FREE, "every wrist goes through its hole", "%s %s" % [worst.wrist_r, worst.wrist_l])
	_check(worst.shoulder[0] < 0.0, "the shoulders stay behind the board", str(worst.shoulder))
	_check(worst.foot_low[0] < 0.0, "nobody kneels in the planks", str(worst.foot_low))
	_check(worst.foot_back[0] < 0.0, "the feet are still on the stand", str(worst.foot_back))
	_check(worst.elbow_low[0] < 0.0, "no elbow in the planks", str(worst.elbow_low))
	var hats := 0
	var bare := 0
	var carry := 0
	var kept := 0
	for i in 40:
		hats += int(_hat(_look(i, &"hearthfolk", false)) != "")
		bare += int(_hat(_look(i, &"hearthfolk", true)) != "")
	for i in 40:
		carry += int(_carries(_look(i, &"hearthfolk", false, &"woodcutter")))
		kept += int(_carries(_look(i, &"hearthfolk", true, &"woodcutter")))
	_check(carry > 20 and kept == 0, "a woodcutter's axe is not on his back there", "%d of 40 carry something, %d in the stocks" % [carry, kept])
	_check(hats > 5 and bare == 0, "their hats are off", "%d of 40 wear one, %d in the stocks" % [hats, bare])
	print("IN_STOCKS_SUMMARY: passed=%d failed=%d" % [_n - _bad, _bad])
	quit(_bad)


func _look(i: int, folk: StringName, bare_head: bool, role := &"commoner") -> NpcLook:
	return NpcAssembler.look_for({person_seed = 4100 + i * 173, lineage_seed = 7 + i, culture = folk, role = role, wealth = [&"common", &"poor", &"wealthy"][i % 3],
		sex = [&"m", &"f"][i % 2], age_band = [&"adult", &"young", &"adult", &"old"][i % 4], bare_head = bare_head}, {culture = folk, wealth = &"common", variety = 1.0, gore = "off"})


func _carries(look: NpcLook) -> bool:
	var s := FigureSpec.from_desc(NpcAssembler.build_rig_desc(look), FigureOps.new())
	return String(s.back) != "" or not (s.belt_items as Array).is_empty() or String(look.acc(&"held", &"")) != ""


func _hat(look: NpcLook) -> String:
	return String(FigureSpec.from_desc(NpcAssembler.build_rig_desc(look), FigureOps.new()).hat)


## The gaps in the prop's board, as drawn, against InStocks' places.
func _holes() -> void:
	var there := {}
	var o: Array = AiVoxelModels.model("stocks")["origin"]
	for c: Array in AiVoxelModels.cells_of("stocks"):
		there[Vector3i(int(c[0]) - int(o[0]), int(c[1]) - int(o[1]), int(c[2]) - int(o[2]))] = true
	for h: Array in [[InStocks.NECK, 4], [InStocks.WRIST, 3], [InStocks.WRIST * Vector3(-1, 1, 1), 3]]:
		var at: Vector3 = h[0]
		var half := float(h[1]) * 0.5
		var free := true
		var round_it := true
		for x in range(roundi(at.x / V - half) - 1, roundi(at.x / V + half) + 1):
			for y in range(roundi(at.y / V - half) - 1, roundi(at.y / V + half) + 1):
				var inside: bool = absf(x + 0.5 - at.x / V) < half and absf(y + 0.5 - at.y / V) < half
				if inside:
					free = free and not there.has(Vector3i(x, y, 0))
				else:
					round_it = round_it and there.has(Vector3i(x, y, 0))
		_check(free and round_it, "the board has a hole of %d there, wood all round" % h[1], str(at))


## Where a bone's line goes through the board's plane, how far that is from the hole; the rest in metres past what is allowed.
static func measure(rig: CrowdRig) -> Dictionary:
	var inv := (rig.global_transform * Transform3D(Basis.IDENTITY, -InStocks.place(Vector3.ZERO))).affine_inverse()
	var at := func(b: StringName) -> Vector3: return inv * (rig.bones[b] as Node3D).global_position
	var head := inv * (rig.bones[&"head"] as Node3D).global_transform
	var out := {}
	out["neck"] = _miss(head.origin, head * Vector3(0.0, 0.15, 0.0), InStocks.NECK)
	for s: String in ["r", "l"]:
		var hand: Vector3 = at.call(StringName("hand_" + s))
		var elbow: Vector3 = at.call(StringName("lower_arm_" + s))
		out["wrist_" + s] = _miss(elbow, hand, InStocks.WRIST * Vector3(-1.0 if s == "r" else 1.0, 1, 1))
	out["shoulder"] = maxf(at.call(&"upper_arm_r").z, at.call(&"upper_arm_l").z)
	out["foot_low"] = InStocks.STAND + 0.02 - minf(minf(at.call(&"foot_r").y, at.call(&"foot_l").y), minf(at.call(&"lower_leg_r").y, at.call(&"lower_leg_l").y))
	out["foot_back"] = -17.0 * V + 0.1 - minf(at.call(&"foot_r").z, at.call(&"foot_l").z)
	out["elbow_low"] = InStocks.STAND + 0.1 - minf(at.call(&"lower_arm_r").y, at.call(&"lower_arm_l").y)
	return out


static func _miss(from: Vector3, to: Vector3, hole: Vector3) -> float:
	if (from.z - hole.z) * (to.z - hole.z) >= 0.0:
		return 9.0
	var p := from.lerp(to, (hole.z - from.z) / (to.z - from.z))
	return Vector2(p.x - hole.x, p.y - hole.y).length()
