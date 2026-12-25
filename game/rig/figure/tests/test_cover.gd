extends SceneTree
## Cloth covers what it covers, and a collar is a collar (briefs/A_FIT.md), measured on the sculpted figures by comparing
## the two surfaces, skin and cloth:
##   bare     on everybody: no skin is built on a part of the body this person wears cloth on (_dressed says which)
##   rim      on everybody: round the neck and the wrist, skin stands no further out than the cloth it comes out of
##   collar   on everybody: round the neck, no more than 2 cm of open air between the skin and the cloth, nor cloth further out higher up (what is meant to stand off is in PROUD)
##   boots    on everybody: a foot that wears a boot, shoe or clog has no skin on it at all
##   posed    one in eleven, in every pose of the style (`all`: everybody, and halfway between the keys of every clip): no skin
##            outside a garment of a neighbouring bone with that garment's cloth right under it, nor outside its collar or cuff
## Then the gate is tried on faults made on purpose, skin 0.5 and 1 cm outside the cloth at SITES; one it misses is a failure.
## godot --headless --path game --script res://rig/figure/tests/test_cover.gd [-- pose=<name>] [all] [from=0 to=99] [plants] [crowd=300 seed=1] [who=baker_m] [why]
## crowd: strangers instead, made as the settlements make theirs. Six of them are always among the cast.

const S := 1.0 / 16.0
const SKIN := VoxelPalette.Surface.SKIN + 1
const HAIR := VoxelPalette.Surface.MATTE + 1          # hair and beard (FigureHead)
## Bones with skin on them -> the bones whose cloth it could come through. An upper arm is not held against the trunk: it
## has skin only on somebody with bare arms, and a bare arm hangs beside whatever the trunk wears (a chest band, a jerkin
## without sleeves), which ends under it at the armhole. Skin on a sleeved arm is the `bare` rule's.
const NEAR := {&"head": [&"torso"], &"hand_r": [&"lower_arm_r"], &"hand_l": [&"lower_arm_l"], &"hand_r_open": [&"lower_arm_r"], &"hand_l_open": [&"lower_arm_l"],
	&"lower_arm_r": [&"upper_arm_r"], &"lower_arm_l": [&"upper_arm_l"],
	&"lower_leg_r": [&"upper_leg_r"], &"lower_leg_l": [&"upper_leg_l"], &"foot_r": [&"lower_leg_r"], &"foot_l": [&"lower_leg_l"]}
## Cloth that stands off the neck on purpose.
const COLLAR := 0.0205               # metres
const RIM := 0.004                   # metres: a quarter of a cell, for the rounding of the two grids
const PAST := 0.0165                 # metres: above the rim a nape may be one cell wider than the collar it comes out of
## Faults made on purpose: [bone that gets the lump of skin, bones whose cloth it must come through, joint it is measured
## from, voxels above that joint, which way].
const SITES := {
	"neck": [&"head", [&"torso", &"head"], &"head", -0.12, Vector3(0.8, 0, 0.6)],
	"nape": [&"head", [&"torso", &"head"], &"head", -0.12, Vector3(0, 0, -1)],
	"shoulder": [&"upper_arm_r", [&"upper_arm_r", &"torso"], &"upper_arm_r", -0.9, Vector3(-1, 0, 0)],
	"armpit": [&"torso", [&"torso"], &"head", -3.4, Vector3(-0.9, 0, 0.45)],
	"wrist": [&"hand_r", [&"lower_arm_r"], &"hand_r", 0.8, Vector3(-1, 0, 0)],
	"waist": [&"torso", [&"torso", &"hips"], &"upper_leg_r", 2.4, Vector3(0.5, 0, 0.85)],
	"hip": [&"upper_leg_r", [&"hips", &"upper_leg_r"], &"upper_leg_r", 0.0, Vector3(-1, 0, 0.2)],
}
## The same for the rules those seven do not try, each on the first person dressed for it: a bare forearm through its rolled
## sleeve is the posed rule's alone, a toe through a boot is the boots' rule. (A leg through a kilt was tried here while a
## skirt was two halves on two thighs. It is one cloth that moves now, and test_skirts.gd judges it, with its own plant.)
const MORE := {
	"elbow": [&"lower_arm_r", [&"upper_arm_r"], &"lower_arm_r", 1.2, Vector3(-1, 0, 0)],
	"toe": [&"foot_r", [&"foot_r"], &"foot_r", -1.2, Vector3(0, 0, 1)],
}
const ONLY := {"elbow": "posed", "toe": "boots"}
const PROUD := ["cloak", "fur_cloak", "plaid", "mantle"]

var passed := 0
var failed := 0
var samples := 0
var booted := 0
var stage: Node                      # where a tool that borrows this check puts its rig
var rims := 0                        # directions in which a collar was found and measured
var worst_collar := 0.0
var worst_rim := -1.0
var worst_rim_at := ""
var _fans := {}
var at_work: RigStyle                # set: everybody is also looked at in the work loops
var _work := {}
var most_poses := 0
var listed := 0                      # people with skin through cloth in a blow, a fall or a death only
const DAILY := ["talk", "look", "walk", "back", "sneak", "sit", "ride", "work", "mount", "dismount"]
var slight := 0.0                    # metres: the most that was let pass
var _now := &""
var neck_measured := 0               # places round the neck where the last _rims held skin against cloth
var covered_necks := 0               # people whose neck is wholly under a covering on the head's own bone
var neck_skin := 0                   # places round the neck (behind and beside, above the joint) with any skin on the head's bone
var _ends := {}                      # upper limb -> how far from its joint the lower one is still in the opening (this figure)
var tell := false                    # `why`: every point found, where it is and what lies under it
var unseen := {}                     # why something was not measured -> [how many people, one of them]
var deep := 0.0                      # how far skin stood outside the cloth in the last pose
var where := Vector3.ZERO            # the last skin point found outside, from the joint it belongs to


func _tally(why: String, who: String) -> void:
	var was: Array = unseen.get(why, [0, ""])
	unseen[why] = [int(was[0]) + 1, who if was[1] == "" else (String(was[1]) + ("; " + who if String(was[1]).count(";") < 9 else ""))]


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not FigureSculpt.available():
		print("COVER: no sculptor on this machine, nothing to test")
		quit(0)
		return
	var style := RigStyleDefaults.make(&"default")
	var all: Array = (load("res://rig/figure/tests/test_body_rules.gd") as GDScript).people()
	var args := OS.get_cmdline_user_args()
	tell = args.has("why")
	var strangers := 0
	var only := ""
	var seed_at := 1
	for a: String in args:
		if a.begins_with("crowd="):
			strangers = int(a.get_slice("=", 1))
		elif a.begins_with("seed="):
			seed_at = int(a.get_slice("=", 1))
		elif a.begins_with("who="):
			only = a.get_slice("=", 1).replace("_", " ")
		elif a.begins_with("nape="):
			var n := a.get_slice("=", 1).split_floats(",")
			FigureBody.NAPE = Vector4(n[0], n[1], n[2], n[3])
	if strangers > 0:
		all = crowd(strangers, seed_at)
	elif not args.has("all"):
		all.append_array(crowd(6, 1))
	var from := 0
	var to := all.size()
	var poses := {}
	poses[&"stand"] = {}
	for name: StringName in style.poses:
		poses[name] = _pose(style.poses[name])
	for a: String in args:
		match a.get_slice("=", 0):
			"pose": poses = {StringName(a.get_slice("=", 1)): poses[StringName(a.get_slice("=", 1))]}
			"from": from = int(a.get_slice("=", 1))
			"to": to = mini(int(a.get_slice("=", 1)), all.size())
	if args.has("all"):
		_between(style, poses)
	if not Array(args).any(func(a: String) -> bool: return a.begins_with("pose=")):
		poses.merge(played(style))
		at_work = style
		check(loops().size() >= 25, "only %d work loops found in %s" % [loops().size(), LOOPS])
		var drawn := shots(style)
		var rest: Vector3 = (poses[&"walk 1.4 0"] as Dictionary).get(&"upper_arm_r", Vector3.ZERO)
		for k: StringName in [&"throw knife +0.0 58", &"throw axe +0.0 58", &"throw javelin +0.0 58", &"bow +0.0 1.0"]:
			var arm: Vector3 = (drawn.get(k, {}) as Dictionary).get(&"upper_arm_r", rest)
			check(Quaternion.from_euler(arm).angle_to(Quaternion.from_euler(rest)) > 0.7, "%s: the arm is not drawn back (%s, walking %s)" % [k, arm, rest])
	if not args.has("plants"):
		for n in range(from, to):
			if only != "" and not String(all[n][0]).replace("_", " ").contains(only):
				continue
			if tell:
				print("number %d of %d: '%s'" % [n, all.size(), all[n][0]])
			# the poses on one in eleven, unless asked: a pose does not care whose sleeve it is
			_person(all[n][0], all[n][1], poses, args.has("all") or n % 11 == 0 or String(all[n][0]).begins_with("stranger"))
		print("%d people, %d poses, skin samples: %d" % [to - from, maxi(poses.size(), most_poses), samples])
		print("worst collar gap %.1f mm, worst skin over a rim %.1f mm (%s)" % [worst_collar * 1000.0, worst_rim * 1000.0, worst_rim_at])
		print("most skin outside cloth that was let pass in a pose: %.1f mm (allowed: %.1f)" % [slight * 1000.0, SLIGHT * S * 1000.0])
		print("of the failed, with skin through cloth in a blow, a fall or a death: %d people" % listed)
		print("necks wholly under a covering of their own (no skin there to stand out): %d people" % covered_necks)
		for k: String in unseen:
			print("%s: %d people (%s)" % [k, unseen[k][0], unseen[k][1]])
		if not args.has("all"):
			check(booted > 0, "nobody here wears boots")
			check(rims > 500, "the collar check found only %d places to measure" % rims)
			print("collar measured in %d directions" % rims)
			print("feet in boots: %d people" % booted)
	if not args.has("all"):
		_planted(poses, all)
		_planted_covered(all)
	print("COVER: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


## What people do most, as the game's own animator plays it: {name: pose}. Standing, looking round in a talk, walking,
## running, crouching, the seated actions of the inn, and every gait of a ride.
static func played(style: RigStyle) -> Dictionary:
	var out := {}
	var jobs := []
	for yaw: float in [-1.1, 0.0, 1.1]:
		jobs.append(["talk %+.1f" % yaw, {look_yaw = yaw}, 2])
	for pitch: float in [-0.6, 0.6]:
		jobs.append(["look %+.1f" % pitch, {aim_pitch = pitch}, 1])
	for v: float in [1.4, 3.0, 4.6]:
		jobs.append(["walk %.1f" % v, {speed = v, local_vel = Vector3(0, 0, v)}, 6])
	jobs.append(["back", {speed = 1.2, local_vel = Vector3(0, 0, -1.2)}, 4])
	jobs.append(["sneak", {speed = 1.0, local_vel = Vector3(0, 0, 1.0), crouch = true}, 4])
	for a: StringName in [&"", &"talk", &"drink", &"wipe", &"strum", &"dice", &"sleep"]:
		jobs.append(["sit %s" % a, {sit = &"sit", action = a}, 4])
	for g: StringName in [&"halt", &"walk", &"trot", &"canter", &"gallop"]:
		jobs.append(["ride %s" % g, {ride = true, ride_gait = g}, 6])
	out.merge(shots(style))
	for j: Array in jobs:
		var an := RigAnimator.new(style)
		an.ready = false
		for k: String in j[1]:
			an.set(k, j[1][k])
		for i in 150:
			an.ride_phase = fmod(i / 50.0, 1.0)
			an.evaluate(1.0 / 60.0)
		for n: int in j[2]:
			for i in 10:
				an.ride_phase = (n + (i + 1) / 10.0) / float(j[2])
				an.evaluate(1.0 / 60.0)
			# a seated action runs over seconds: look further apart
			if String(j[0]).begins_with("sit"):
				for i in 60:
					an.evaluate(1.0 / 60.0)
			out[StringName("%s %d" % [j[0], n])] = an.evaluate(0.0)
	return out


## An arm drawn back to throw, and a bow drawn, level, up and down: the elbow is high and bent hardest there.
static func shots(style: RigStyle) -> Dictionary:
	var out := {}
	for pitch: float in [-0.5, 0.0, 0.6]:
		for arm: StringName in [&"knife", &"axe", &"javelin"]:
			var f := ActionFSM.new(style)
			var an := RigAnimator.new(style, f)
			an.throwing = arm
			f.begin_attack(&"overhead", true)
			f.patient = true
			for i in 90:
				if i == 60:
					f.release_attack()
				f.tick(1.0 / 60.0)
				if not f.is_attack():
					break
				an.throwing = arm
				an.aim_off = Vector2(0.0, pitch)
				var pose := an.evaluate(1.0 / 60.0)
				if i in [20, 58] or i > 60 and i % 4 == 0:
					out[StringName("throw %s %+.1f %d" % [arm, pitch, i])] = pose.duplicate(true)
		for full: float in [0.0, 0.5, 1.0]:
			var an := RigAnimator.new(style)
			an.weapon_stance = &"bow_draw"
			an.bow_draw_weight = full
			an.aim_pitch = pitch
			for i in 90:
				an.evaluate(1.0 / 60.0)
			out[StringName("bow %+.1f %.1f" % [pitch, full])] = an.evaluate(0.0).duplicate(true)
	return out


## People nobody has drawn: what HamletResidents hands to NpcAssembler, for every trade, people, age and purse in turn.
static func crowd(n: int, first: int) -> Array:
	var trades: Array = [&"smith", &"baker", &"farmer", &"fisher", &"miner", &"woodcutter", &"hunter", &"merchant", &"priest", &"bard", &"scholar", &"healer"]
	for r: StringName in NpcAssembler.ROLE_ALIASES.values():
		if r not in trades:
			trades.append(r)
	var lands: Array = Array(CultureDress.people_cultures()).map(func(c: StringName) -> String: return String(c))
	lands.sort()
	var out := []
	for i in n:
		var k := first * 1000 + i
		var age: StringName = [&"adult", &"adult", &"elder", &"adult", &"youth", &"adult", &"child"][i % 7]
		var p := {person_seed = k * 7919, lineage_seed = k * 104729, culture = StringName(lands[(i / 2) % lands.size()]), sex = &"m" if i % 2 == 0 else &"f",
			age_band = age, role = &"commoner" if age == &"child" else trades[(i + first) % trades.size()],
			wealth = [&"common", &"poor", &"wealthy"][(i / 3) % 3], condition = [235, 195, 245][i % 3]}
		out.append(["stranger %d %s %s %s %s" % [k, p.role, p.culture, age, p.sex], NpcAssembler.build_rig_desc(NpcAssembler.look_for(p, {culture = p.culture, wealth = p.wealth}))])
	return out


const LOOPS := "res://ai/resident_poses.gd"
const LOOK := deg_to_rad(70.0)       # as far as a resident turns the head to a player (ValleyResidents.HEAD_YAW_MAX)

## Every loop the people of the valley work and rest by, read from the source, so that a new one is looked at too.
static func loops() -> Array:
	var out := []
	var arm := RegEx.create_from_string("(?m)^\\t\\t(&\"[^:\\n]*):\\s*$")
	var each := RegEx.create_from_string("&\"([a-z_]+)\"")
	for m: RegExMatch in arm.search_all(FileAccess.get_file_as_string(LOOPS)):
		for n: RegExMatch in each.search_all(m.get_string(1)):
			out.append(StringName(n.get_string(1)))
	return out


## People at their trades, posed as ValleyResidents poses them: the animator, the stoop of their age, the loop, and the
## head turned to a player who comes by. Twelve moments of each loop: six close together for a blow, six spread out.
func working(age: String) -> Dictionary:
	if _work.has(age):
		return _work[age]
	var out := {}
	var look := NpcAssembler.look_for({person_seed = 9, sex = &"m", age_band = StringName(age)})
	for kind: StringName in loops():
		var sitting := String(kind).begins_with("sit_")
		for v: float in ([0.0, 1.3] if kind in [&"carry", &"patrol", &"hoe", &"shoulder", &"lantern", &"run_play"] else [0.0]):
			var an := RigAnimator.new(at_work)
			an.ready = false
			an.speed = v
			an.local_vel = Vector3(0, 0, v)
			an.sit = &"sit" if sitting else &""
			for i in 90:
				an.evaluate(1.0 / 60.0)
			for n in 12:
				var pose := {}
				for i in 7:
					pose = an.evaluate(1.0 / 60.0)
				pose = NpcAssembler.apply_posture(pose, look, sitting, 7.0)
				ResidentPoses.apply(pose, kind, n * 0.19 if n < 6 else (n - 5) * 1.31)
				if n % 3 != 0:
					var h: Vector3 = pose.get(&"head", Vector3.ZERO)
					pose[&"head"] = Vector3(h.x, LOOK if n % 3 == 1 else -LOOK, h.z)
				out[StringName("work %s %.1f %d" % [kind, v, n])] = pose
	_work[age] = out
	return out


## Halfway between every two neighbouring keys of every clip.
static func _between(style: RigStyle, poses: Dictionary) -> void:
	for c: StringName in style.clips:
		var keys: Array = (style.clips[c] as Dictionary).get("keys", [])
		for i in keys.size() - 1:
			var a: StringName = keys[i][1]
			var b: StringName = keys[i + 1][1]
			if a == b or not poses.has(a) or not poses.has(b) or poses.has(StringName("%s~%s" % [a, b])):
				continue
			var mid := {}
			for k: StringName in (poses[a] as Dictionary).merged(poses[b]):
				mid[k] = ((poses[a] as Dictionary).get(k, Vector3.ZERO) as Vector3).lerp((poses[b] as Dictionary).get(k, Vector3.ZERO), 0.5)
			poses[StringName("%s~%s" % [a, b])] = mid


func _person(who: String, d: Dictionary, poses: Dictionary, posed: bool) -> void:
	var f := FigureSculpt.new()
	if not f.plan(d):
		return
	f.sculpt()
	if tell:
		var as_skin := []
		for k: StringName in f.ops.mats:
			if int(f.ops._surfaces[f.ops.mats[k]]) % 256 == VoxelPalette.Surface.SKIN:
				as_skin.append(k)
		var metal := []
		for k: StringName in f.ops.mats:
			if int(f.ops._surfaces[f.ops.mats[k]]) % 256 == VoxelPalette.Surface.METAL:
				metal.append(k)
		print("  materials with a metal surface: %s; cells on the head bone: %d" % [metal, int(f.sculptor.call(&"cell_count", FigureOps.bone_index(&"head")))])
		print("%s: hat %s, back %s, garb %s, over %s, rolled %s, materials with the skin's surface: %s; all: %s; pieces %s; bare here: %s" % [who, f.spec.get("hat", ""), f.spec.get("back", ""), f.spec.garb, f.spec.over, f.spec.rolled, as_skin, f.spec.mats, f.spec.pieces, _bare(f)])
	if tell:
		var lk: NpcLook = d.get("look")
		var first := 0
		for i in int(f.ops.mats[&"skin"]):
			first += int(f.ops._counts[i])
		print("  seed %d of %d people; slots %s; the body's skin is %s, material 0 is %s" % [lk.seed, 0, lk.slots, (f.ops._colors[first] as Color).linear_to_srgb().to_html(false), (f.ops._colors[0] as Color).linear_to_srgb().to_html(false)])
	# What is carried on the back (a quiver, a pick, a lute) stands off the nape by right: the collar is measured on the
	# same person with nothing on the back.
	var c := _collar(_unburdened(d) if String(f.spec.get("back", "")) != "" else f)
	if c[0] < 0.0:
		_tally("collar " + String(c[1]), who)
		check(not String(c[1]).contains("no neck") or _bare_neck(f) == 0, "%s: collar %s, and %d places of the neck are bare (%s, %s)" % [who, c[1], _bare_neck(f), f.spec.over, f.spec.collar])
	worst_collar = maxf(worst_collar, c[0])
	check(c[0] <= COLLAR, "%s: collar stands %.0f mm off the neck (%s, %s; %s)" % [who, c[0] * 1000.0, f.spec.over, f.spec.collar, c[1]])
	var r := _rims(f)
	if not String(r[1]).begins_with("NOT") and r[0] > worst_rim:
		worst_rim = r[0]
		worst_rim_at = "%s, %s" % [who, r[1]]
	var bare_neck := _bare_neck(f)
	if String(r[1]).begins_with("NOT"):
		_tally("rim " + String(r[1]), who)
	if neck_measured == 0 and neck_skin > 0:
		_tally("rim of the neck NOT MEASURED, %s" % ("though some of the neck is bare" if bare_neck > 0 else "skin under a covering no cloth meets"), who)
		check(false, "%s: rim of the neck NOT MEASURED: %d places of skin round it, none beside cloth (%s, %s)" % [who, neck_skin, f.spec.over, f.spec.collar])
	elif neck_measured == 0:
		covered_necks += 1                  # measured: no skin round the neck at all, it is the covering's (coif, hood)
	if String(r[1]).begins_with("skin and cloth never meet"):
		check(c[0] >= 0.0, "%s: skin and cloth never meet at the neck, and the collar was not measured either" % who)
	check(r[0] <= RIM, "%s: skin stands %.1f mm over its rim (%s, %s; %s)" % [who, r[0] * 1000.0, f.spec.over, f.spec.collar, r[1]])
	var b := _bare(f)
	check(b.is_empty(), "%s: skin where cloth is worn: %s" % [who, b])
	_boots(who, f)
	if posed:
		var mine := poses
		if at_work != null:
			mine = poses.merged(working(String(f.spec.age)))
			most_poses = maxi(most_poses, mine.size())
		var bad := _holes(f, d, mine)
		# Every pose fails, the day's and a blow's alike (the lead: every person in every pose). Blows, falls and deaths are
		# also listed by themselves, so the lane whose pose it is can be told.
		var daily := {}
		var brief := {}
		for k: String in bad:
			var pose := k.get_slice(" in ", 1)
			var every := true
			for part: String in pose.split("~"):
				every = every and (part == "stand" or DAILY.any(func(w: String) -> bool: return part.begins_with(w)))
			(daily if every else brief)[k] = bad[k]
		if not brief.is_empty():
			listed += 1
			print("LISTED %s: skin through cloth in a blow, a fall or a death: %s" % [who, str(brief).left(6000)])
		check(bad.is_empty(), "%s: skin through cloth: %s" % [who, str(bad).left(6000)])


# ---------- what a person is dressed in ----------

## Whether cloth is worn at a point of a bone (voxels from its joint), by what the description says, not by what was built.
static func _dressed(s: Dictionary, bone: StringName, p: Vector3, up: float, arm := 99.0) -> bool:
	var b := String(bone)
	var tunic: bool = s.mats.has(&"tunic")
	if b.begins_with("head"):
		return false
	if b.begins_with("hand"):
		return s.mats.has(&"glove")
	if b.begins_with("foot"):
		return s.mats.has(&"boot")
	if b.contains("leg"):
		return not (String(s.garb) in ["kilt", "wrap_skirt"] or s.get("bare_legs", false) or (s.garb == "dress" and not s.mats.has(&"trous")))
	var sleeved: bool = tunic or s.over in ["coat", "wrap_coat"]
	if b.begins_with("upper_arm"):
		# a rolled sleeve is rolled clear of the crook (figure_body: bare a little over half way from the elbow to the
		# armpit, about 12 cm on a grown man): the lower half of the upper arm may be skin, never the upper half
		return sleeved and not (s.rolled and p.y < -0.5 * arm)
	if b.begins_with("lower_arm"):
		if not sleeved or s.rolled:
			return false
		return Vector2(p.x, p.z).length() > 0.75          # the wrist inside the cuff
	if bone == &"torso" and tunic:
		return not (s.collar == "open" and absf(p.x) < 1.1 and p.z > -0.4 and p.y > up - 2.3)     # the open throat, and the top of the trunk inside the neck
	return tunic


## Skin built where cloth is worn: {bone: [vertices, one of them]}.
func _bare(f: FigureSculpt) -> Dictionary:
	var out := {}
	var up: float = (f.joints[FigureOps.bone_index(&"head")] - f.joints[FigureOps.bone_index(&"torso")]).y
	var arm: float = (f.joints[FigureOps.bone_index(&"lower_arm_r")] - f.joints[FigureOps.bone_index(&"upper_arm_r")]).length()
	for b: StringName in RigParts.BONES + FigureOps.EXTRA:
		if FigureSculpt.parent_of(b) == &"head" and b not in RigParts.BONES:
			continue
		var arr: Array = f.sculptor.call(&"bake", PackedInt32Array([FigureOps.bone_index(b)]), 1, PackedInt32Array(), false)
		if arr.is_empty():
			continue
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		for i in range(0, v.size(), 2):
			if int(uv[i].y) == VoxelPalette.Surface.SKIN and _dressed(f.spec, b, v[i] / S, up, arm):
				out[b] = [int(out.get(b, [0])[0]) + 1, (v[i] / S).snapped(Vector3.ONE * 0.1)]
	return out


# ---------- openings: the neck and the wrists ----------

const AZ := 72
const ROWS := 9                      # no further than the chin
const ROW := 0.1
const FAN := 60
const SLIGHT := 0.08                 # voxels (5 mm): skin this little outside the cloth in a pose is let pass, and its size printed
const NECK_Y0 := -1.2                # the neck's rows begin this far under its joint: a long neck's collar lies that low
const NECK_ROWS := 21                # and end 0.8 above it: a band that turns with the head (a closed collar, a neckcloth) hides the neck up to 0.4

## How far out each bone of `bones` reaches round a joint, by height and heading: [row * AZ + heading] in voxels, -1 for
## nothing there. Only skin counts when `skin`, only what is not skin otherwise. Rows go out of the opening from `y0`.
func _reach(f: FigureSculpt, bones: Array, joint: StringName, y0: float, dy: float, mid: Vector3, skin: int, rows := ROWS) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(AZ * rows)
	out.fill(-1.0)
	var key := [y0, dy, mid, rows]
	if not _fans.has(key):
		var fan := PackedVector3Array()
		for row in rows:
			for k in AZ:
				var a := TAU * k / AZ
				for i in FAN:
					fan.append(mid + Vector3(sin(a) * i * 0.05, y0 + dy * row, cos(a) * i * 0.05))
		_fans[key] = fan
	for b: StringName in bones:
		var off: Vector3 = f.joints[FigureOps.bone_index(joint)] - f.joints[FigureOps.bone_index(b)]
		var pts: PackedVector3Array = Transform3D(Basis.IDENTITY, off) * (_fans[key] as PackedVector3Array)
		var got: PackedInt32Array = f.sculptor.call(&"surface_at", FigureOps.bone_index(b), pts)
		for c in out.size():
			for i in range(FAN - 1, -1, -1):
				var m := got[c * FAN + i]
				if m != 0 and (skin < 0 or (m == SKIN) == (skin == 1)):
					out[c] = maxf(out[c], i * 0.05)
					break
	return out


## The most that skin stands outside its collar or cuff, at rest: [metres, where]. Beside cloth it is held against that
## cloth, past the rim against the rim.
func _rims(f: FigureSculpt) -> Array:
	var most := -INF
	var at := ""
	var skin_seen := false
	var cloth_seen := false
	neck_measured = 0
	neck_skin = 0
	var jobs := [["neck", [&"head"], [&"torso"], &"head", NECK_Y0, ROW, Vector3(0, 0, -0.15)]]
	if not _open_sleeve(f):
		for b: String in ["_r", "_l"]:
			jobs.append(["wrist" + b, [StringName("hand" + b), StringName("lower_arm" + b)], [StringName("lower_arm" + b)], StringName("hand" + b), 0.9, -ROW, Vector3.ZERO])
	for j: Array in jobs:
		var neck: bool = j[0] == "neck"
		var rows := NECK_ROWS if neck else ROWS
		var sk := _reach(f, j[1], j[3], j[4], j[5], j[6], 1, rows)
		var body := _reach(f, j[2], j[3], j[4], j[5], j[6], -1 if neck else 0, rows)       # the open throat is skin, and is the collar's floor
		var worn := _reach(f, [&"head"], j[3], j[4], j[5], j[6], 0, rows) if neck else PackedFloat32Array()
		if tell and neck:
			for row in rows:
				var line := ""
				for k in range(0, AZ, 6):
					var c := row * AZ + k
					line += " %4.1f/%4.1f/%4.1f" % [sk[c], body[c], worn[c]]
				print("  neck row %+.1f (skin/trunk/worn on the head, every 30 deg from the front):%s" % [NECK_Y0 + ROW * row, line])
		for k in AZ:
			var rim := -1.0
			var band := -1.0
			var cell: Array[float] = [-1.0, -1.0, -1.0]      # the cloth's last cell (three rows): where it ends inside a cell, the widest of it is the rim
			for row in rows:
				var c := row * AZ + k
				if body[c] >= 0.0:
					cell.push_front(body[c])
					cell.resize(3)
					rim = body[c]
				var hold := rim
				if neck and worn[c] > 0.55:
					hold = maxf(rim, worn[c])          # a band round the neck, or a beard over it; less than that is a root of beard inside it
					if sk[c] < 0.0:
						band = worn[c]                 # nothing but the band here: its top is the rim the neck comes out of
				elif neck and body[c] < 0.0:
					hold = maxf(cell.max(), band)
				skin_seen = skin_seen or sk[c] >= 0.0
				cloth_seen = cloth_seen or hold >= 0.0
				if neck and sk[c] >= 0.0 and float(j[4]) + float(j[5]) * row > -0.2 and cos(TAU * k / AZ) < 0.45:
					neck_skin += 1
				if hold < 0.0 or sk[c] < 0.0:
					continue
				var y: float = j[4] + j[5] * row
				var past := body[c] < 0.0
				if neck and y > 0.05 and cos(TAU * k / AZ) > 0.45:
					continue                           # in front, above the collar: that is the chin
				if neck and y > 0.45 and cos(TAU * k / AZ) > -0.5:
					continue                           # and higher up, beside: the corner of the jaw and the root of a beard
				var off := (sk[c] - hold) * S - (PAST - RIM if past else 0.0)
				neck_measured += 1 if neck else 0
				if off > most:
					most = off
					at = "%s, %d deg, %.1f from the joint, %s" % [j[0], int(360.0 * k / AZ), y, "past the rim, with one cell allowed" if past else "beside the cloth"]
	if most == -INF:
		# Nothing of the skin lies beside cloth. With no skin in the opening at all (a coif, a mail hood, gloves over the
		# cuffs: the covering is the head's or the hand's own) there is none to stand out: that is measured, 0, and a lump
		# of skin planted through such a covering is caught here (_planted). Skin beside an opening that no cloth meets is
		# the collar's open air, which _collar measures.
		if not skin_seen:
			return [0.0, "no skin in the neck or the cuffs: all of it under its covering"]
		if cloth_seen:
			return [0.0, "skin and cloth never meet: the opening is the collar's, measured there"]
		return [-1.0, "NOT MEASURED: no cloth round the neck or cuffs"]
	return [most, at]


static func _open_sleeve(f: FigureSculpt) -> bool:
	return f.spec.rolled or not (f.spec.mats.has(&"tunic") or f.spec.over in ["coat", "wrap_coat"])


# ---------- the gate tried on faults ----------

func _planted(poses: Dictionary, all: Array) -> void:
	var some := {&"stand": {}}
	for e: Array in all:
		if e[0] not in ["hero masc heavy tall", "hero fem average average", "kit soldier"]:
			continue
		var sound := _verdict(e[1], some, "", 0.0)
		check(sound[1] == "", "%s, nothing planted: called faulty by %s" % [e[0], sound[1]])
		for site: String in SITES:
			for cm: float in [0.5, 1.0]:
				var v := _verdict(e[1], some, site, cm)
				print("planted %.1f cm at the %s of %s: stands %.1f mm out, caught by: %s" % [cm, site, e[0], v[0], v[1]])
				check(v[0] > cm * 9.8, "the fault at the %s could not be made" % site)
				# a rule that calls the sound figure faulty has noticed nothing here
				var fresh := Array(String(v[1]).split(", ", false)).filter(func(x: String) -> bool: return x not in String(sound[1]).split(", "))
				check(not fresh.is_empty(), "%s: skin %.1f cm outside the cloth at the %s is not noticed" % [e[0], cm, site])
	for site: String in MORE:
		for e: Array in all:
			var f := FigureSculpt.new()
			if not f.plan(e[1]):
				continue
			var fit := false
			match site:
				"elbow": fit = f.spec.rolled and f.spec.mats.has(&"tunic") and not f.spec.over in ["coat", "wrap_coat"]
				"toe": fit = f.spec.mats.has(&"boot") and not f.spec.clogs
			if not fit:
				continue
			if site == "elbow":
				# A bare forearm is skin beside its sleeve by right, so a lump on it is no fault. The fault at an elbow is the
				# fold: the forearm laid into the upper arm. Folded to a right angle nothing may be called; folded shut it must be.
				for deg: float in [90.0, 150.0, 165.0, 178.0]:
					var bent := {StringName("fold %d" % int(deg)): {&"lower_arm_r": Vector3(-deg_to_rad(deg), 0, 0)}}
					var got := String(_verdict(e[1], bent, "", 0.0)[1]).split(", ")
					print("planted an elbow folded %d degrees on %s: caught by: %s" % [int(deg), e[0], ", ".join(got)])
					if deg <= 90.0:
						check(not "posed" in got, "%s: an elbow bent to a right angle is called a fault" % e[0])
					elif deg >= 178.0:           # between, the forearm lies on the front of the sleeve and is let pass: printed, not judged
						check("posed" in got, "%s: a forearm folded %d degrees into its upper arm is not noticed" % [e[0], int(deg)])
				break
			var sound := String(_verdict(e[1], some, "", 0.0)[1]).split(", ")
			for cm: float in [0.5, 1.0]:
				var v := _verdict(e[1], some, site, cm)
				print("planted %.1f cm at the %s of %s: stands %.1f mm out, caught by: %s" % [cm, site, e[0], v[0], v[1]])
				check(v[0] > cm * 9.8 and ONLY[site] in String(v[1]).split(", ") and not ONLY[site] in sound, "%s: skin %.1f cm outside the cloth at the %s is not noticed by the rule for it" % [e[0], cm, site])
			break
	# a collar too wide for its neck, half a centimetre and one past the rule: on somebody whose collar is measured, and
	# on somebody whose own collar lies flat under the neck's joint ("nothing stands beside the neck"), where a collar that
	# does stand there has to be measured all the same
	var necked: Array = all.filter(func(e: Array) -> bool: return e[0] == "named marta_quillfeather")[0]
	var flat: Array = []
	for e: Array in all:
		var f := FigureSculpt.new()
		if not f.plan(e[1]) or not f.spec.mats.has(&"tunic") or _no_collar(f) != "":
			continue
		f.sculpt()
		var c := _collar(f)
		if float(c[0]) < 0.0 and String(c[1]).contains("no cloth stands"):
			flat = e
			break
	# Once every tunic's collar is measured there is nobody left whose collar "nothing stands beside": the fault this
	# planted is then proven on the measured (marta) and on each covering kind below, and nothing is skipped.
	if flat.is_empty():
		print("every tunic collar is measured: no flat, unmeasured collar left to plant on")
	# and on the first person of every kind whose collar is measured from the inside (under a mantle, a hood, a cloak, a
	# plaid, a fur, plate), or on the twin with nothing on the back (carried gear)
	var kinds := {}
	for short_hair: bool in [true, false]:          # long hair over the collar hides a planted one: short hair first
		for e: Array in all:
			var f := FigureSculpt.new()
			if not f.plan(e[1]):
				continue
			if short_hair and String(f.spec.face.get("hair_style", "")) in ["long", "wild", "braids", "curls"]:
				continue
			var kind := _no_collar(f)
			if kind == "" and String(f.spec.get("back", "")) != "":
				kind = "carried"
			if kind != "" and not kinds.has(kind):
				# a fault planted under a mail coif or a helm's aventail is under metal all round: nobody can see it, and
				# no rule should call it. Plant on somebody whose sound neck the rule does measure.
				f.sculpt()
				if short_hair and float(_collar(_unburdened(e[1]) if kind == "carried" else f)[0]) < 0.0:
					continue
				kinds[kind] = e
	for kind: String in ["mantle", "hood", "cloak", "plaid", "fur_cloak", "plate", "carried"]:
		check(kinds.has(kind), "nobody wears a %s to plant a standing collar under" % kind)
	var planted: Array = [necked, flat] if not flat.is_empty() else [necked]
	for kind: String in kinds:
		var e: Array = kinds[kind]
		planted.append([e[0] + " (" + kind + ")", _unburdened_desc(e[1]) if kind == "carried" else e[1]])
	for who: Array in planted:
		for cm: float in [0.5, 1.0]:
			var f := FigureSculpt.new()
			f.plan(who[1])
			var t := FigureOps.bone_index(&"torso")
			var c := f.joints[FigureOps.bone_index(&"head")] + Vector3(0, 0, -0.15)
			var k := f.scales[t] if f.scales.size() > t else 1.0
			f.sculpt()
			var before := _collar(f)
			if (float(before[0]) < 0.0 and String(f.spec.hat) != "") or (f.spec.veil and not "(hood)" in String(who[0])):
				# Every wearer of this kind has the neck under a coif or a helm's mail (fjordfolk in fur cloaks): a fault
				# under metal all round is unseen and rightly uncalled. Planted with the headgear off, the cloak's own
				# collar must still be measured, and the fault caught.
				f = FigureSculpt.new()
				f.plan(who[1])
				print("(%s: planted with the %s and veil off: a fault under them is unseen and rightly uncalled)" % [who[0], f.spec.hat])
				f.spec.hat = ""
				f.spec.veil = false
				f.sculpt()
				before = _collar(f)
			var neck := 0.0
			# the neck's own width just under its joint: skin, or the band that turns with the head
			# (walked out from the middle, through the neck only: long hair hanging round it is not its width)
			for kk in 24:
				var dir := Vector3(sin(TAU * kk / 24.0), 0, cos(TAU * kk / 24.0))
				var line := PackedVector3Array()
				for i in 60:
					line.append(Vector3(0, -0.1, -0.15) + dir * (i * 0.05))
				var got: PackedInt32Array = f.sculptor.call(&"surface_at", FigureOps.bone_index(&"head"), line)
				var i := 0
				while i < 60 and got[i] != 0 and got[i] != HAIR:
					i += 1
				neck = maxf(neck, i * 0.05)
			f.ops.physique = {}
			var r := (neck + (2.0 + cm) * 0.16 + 0.1) / k
			var y := f.joints[t].y + (c.y - f.joints[t].y) / k
			var cloth := int(f.spec.mats.get(&"tunic", f.spec.mats.get(&"over", f.spec.mats.get(&"iron", 0))))
			for part: Array in [[r + 0.3, FigureOps.ADD, -0.5, 0.45], [r, FigureOps.CUT, -0.45, 1.2]]:
				f.ops.loft(&"torso", cloth, 0, 2, [[y + float(part[2]), 0, -0.15, part[0], part[0]], [y + float(part[3]), 0, -0.15, part[0], part[0]]], {mode = part[1]})
			f.sculpt()
			var after := _collar(f)
			var gap: float = after[0]
			print("planted a collar %.1f cm too wide on %s (sound: %s): %.1f mm (%s), caught by: %s" % [cm, who[0], ("%.1f mm" % (float(before[0]) * 1000.0)) if float(before[0]) >= 0.0 else String(before[1]), gap * 1000.0, after[1], "collar" if gap > COLLAR else ""])
			check(gap > COLLAR, "a collar %.1f cm too wide on %s is not noticed" % [cm, who[0]])


## A neck wholly under its own covering (a coif, a mail hood) has no skin there to measure: a lump of skin planted through
## that covering at the nape must be caught all the same.
func _planted_covered(all: Array) -> void:
	var some := {&"stand": {}}
	for e: Array in all:
		var f := FigureSculpt.new()
		if not f.plan(e[1]):
			continue
		f.sculpt()
		_rims(f)
		if neck_measured > 0 or neck_skin > 0:
			continue
		var sound := String(_verdict(e[1], some, "", 0.0)[1])
		for cm: float in [0.5, 1.0]:
			var v := _verdict(e[1], some, "nape", cm)
			print("planted %.1f cm of skin through the covered neck of %s: stands %.1f mm out, caught by: %s (sound: %s)" % [cm, e[0], v[0], v[1], sound])
			check(v[0] <= 0.0 or (String(v[1]) != "" and String(v[1]) != sound), "%s: skin %.1f cm through the covering of the neck is not noticed" % [e[0], cm])
		return
	check(false, "nobody with a neck wholly under its covering was found")


## [how far the planted skin really stands outside the cloth (mm), which rules notice]
func _verdict(d: Dictionary, poses: Dictionary, site: String, cm: float) -> Array:
	var f := FigureSculpt.new()
	f.plan(d)
	var out := 0.0
	if site != "":
		out = plant(f, d, site, cm)
	else:
		f.sculpt()
	var by := PackedStringArray()
	if _bare(f).size() > 0:
		by.append("bare")
	if _rims(f)[0] > RIM:
		by.append("rim")
	if _collar(f)[0] > COLLAR:
		by.append("collar")
	if _bare_feet(f) > 0:
		by.append("boots")
	if not _holes(f, d, poses).is_empty():
		by.append("posed")
	return [out, ", ".join(by)]


## A lump of skin on a bone, its crown `cm` centimetres outside the cloth of the sound figure. Bodies are made of cells, so
## what is asked for is rounded; the lump grows until it stands out that far at least. Returns how far it does, in mm.
static func plant(f: FigureSculpt, d: Dictionary, site: String, cm: float) -> float:
	var e: Array = SITES.get(site, MORE.get(site))
	var sound := FigureSculpt.new()
	sound.plan(d)
	sound.sculpt()
	var dir := (e[4] as Vector3).normalized()
	var from: Vector3 = sound.joints[FigureOps.bone_index(e[2])] + Vector3(0, float(e[3]), 0)
	if site in ["waist", "armpit", "shoulder"]:
		from.x = 0.0
	var cloth := _far(sound, e[1], from, dir, 0)
	if MORE.has(site) and cloth <= 0.0:
		for up in 20:                      # find the hem, then a finger into the cloth
			from.y += 0.1
			if _far(sound, e[1], from, dir, 0) > 0.0:
				from.y += 0.35
				cloth = _far(sound, e[1], from, dir, 0)
				break
	if cloth <= 0.0:
		f.sculpt()
		return 0.0                         # no cloth here to come through
	var got := 0.0
	var ask := cm * 0.16
	for tries in 12:
		f.ops = FigureOps.new()
		f.scales = PackedFloat32Array()
		f.joints = PackedVector3Array()
		f.plan(d)
		var b := FigureOps.bone_index(e[0])
		var k := f.scales[b] if f.scales.size() > b else 1.0
		var j := f.joints[b]
		var ph := f.ops.physique
		f.ops.physique = {}                # already where the body is
		var r := 0.45
		f.ops.ell(e[0], int(f.spec.mats[&"skin"]), j + (from + dir * (cloth + ask - r) - j) / k, Vector3.ONE * r / k)
		f.ops.physique = ph
		f.sculpt()
		got = _far(f, [e[0]], from, dir, 1) - cloth
		if got * S * 100.0 >= cm - 0.01:
			break
		ask += 0.03
	return got * S * 1000.0


## The furthest skin (1) or anything else (0) of these bones along a line through the resting figure, in voxels.
static func _far(f: FigureSculpt, bones: Array, from: Vector3, dir: Vector3, skin: int) -> float:
	var best := 0.0
	for b: StringName in bones:
		var i := FigureOps.bone_index(b)
		var pts := PackedVector3Array()
		for n in 400:
			pts.append(from + dir * n * 0.02 - f.joints[i])
		var m: PackedInt32Array = f.sculptor.call(&"surface_at", i, pts)
		for n in 400:
			if m[n] != 0 and (m[n] == SKIN) == (skin == 1):
				best = maxf(best, n * 0.02)
	return best


## Every place where skin has come through a neighbour's cloth: {"bone through bone in pose": [points, where]}.
func _holes(f: FigureSculpt, d: Dictionary, poses: Dictionary) -> Dictionary:
	# the skin of each bone, and the inward direction at each point
	var skin := {}
	for b: StringName in NEAR:
		var arr: Array = f.sculptor.call(&"bake", PackedInt32Array([FigureOps.bone_index(b)]), 1, PackedInt32Array(), false)
		if arr.is_empty():
			continue
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var pts := PackedVector3Array()
		var dirs := PackedVector3Array()
		# which way the skin faces comes from its triangles; the normals say which way it takes the light, and those lean
		var tri: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var turn := 0.0
		for pass_no in 2:
			for t in range(0, tri.size() - 2, 12):
				var p0 := v[tri[t]]
				var face := (v[tri[t + 1]] - p0).cross(v[tri[t + 2]] - p0).normalized()
				if pass_no == 0:
					turn += face.dot(nn[tri[t]])              # which way round the triangles go: the same for all of them
				elif int(uv[tri[t]].y) == VoxelPalette.Surface.SKIN and face != Vector3.ZERO:
					pts.append((p0 + v[tri[t + 1]] + v[tri[t + 2]]) / 3.0 / S)
					dirs.append(face * signf(turn))
		if pts.size() > 0:
			skin[b] = [pts, dirs]
	_ends.clear()
	var rig := VoxelRig.new()
	(stage if stage != null else root).add_child(rig)
	rig.build(d, null, null)
	var bad := {}
	var known := {}                        # legs stand the same in most poses: a joint at the same angle to 0.3 degrees is looked at once
	var cuffs := {&"torso": _reach(f, [&"torso"], &"head", NECK_Y0, ROW, Vector3(0, 0, -0.15), -1, NECK_ROWS)}
	if not _open_sleeve(f):
		for b: String in ["_r", "_l"]:
			cuffs[StringName("lower_arm" + b)] = _reach(f, [StringName("lower_arm" + b)], StringName("hand" + b), 0.9, -ROW, Vector3.ZERO, 0)
	for name: StringName in poses:
		rig.set_pose(poses[name])
		for b: StringName in skin:
			if b == &"hand_r_open" and String(name).get_slice("_", 0) in ["blade", "heavy", "bow", "staff", "stance"]:
				continue                      # the sword hand is closed while it holds a sword
			var mine: Node3D = rig.bones[b if rig.bones.has(b) else FigureSculpt.parent_of(b)]
			var rel := mine.global_transform.affine_inverse() * (rig.bones[NEAR[b][0]] as Node3D).global_transform
			var key := [b, rel.basis.x.snappedf(0.005), rel.basis.y.snappedf(0.005), rel.origin.snappedf(0.0005)]
			if not known.has(key):
				deep = -1.0
				_now = b if rig.bones.has(b) else FigureSculpt.parent_of(b)
				known[key] = [_through(f, rig, mine, skin[b], NEAR[b], cuffs), where, deep]
			var hits: int = known[key][0]
			where = known[key][1]
			deep = known[key][2]
			if hits > 0:
				bad["%s through %s in %s" % [b, NEAR[b][0], name]] = [hits, where.snapped(Vector3.ONE * 0.01), "%.0f mm" % (deep * S * 1000.0) if deep > 0.0 else "NOT MEASURED mm"]
	rig.free()
	return bad


## Where a garment ends for the limb that leaves it, measured from the joint back into the garment: the collar's rim and
## the cuff's, and one cell for the edge itself. Skin past that line has come out of the opening, as a neck and a wrist do; skin short of it has come
## through the cloth.
const OPENING := {&"torso": 0.38, &"lower_arm_r": 0.7, &"lower_arm_l": 0.7, &"upper_arm_r": 0.3, &"upper_arm_l": 0.3, &"upper_leg_r": 0.3, &"upper_leg_l": 0.3, &"lower_leg_r": 0.3, &"lower_leg_l": 0.3}


## Skin points that are outside every neighbour's solid while that neighbour's cloth lies just beneath them.
func _through(f: FigureSculpt, rig: VoxelRig, mine: Node3D, sk: Array, near: Array, cuffs := {}) -> int:
	var pts: PackedVector3Array = sk[0]
	var dirs: PackedVector3Array = sk[1]
	var n := pts.size()
	samples += n
	var hits := 0
	for o: StringName in near:
		var to := (rig.bones[o] as Node3D).global_transform.affine_inverse() * mine.global_transform
		to.origin /= S
		var at := to * pts
		var up := PackedVector3Array()
		var under := PackedVector3Array()
		var under2 := PackedVector3Array()
		up.resize(n)
		under.resize(n)
		under2.resize(n)
		for i in n:
			var dir := to.basis * dirs[i]
			up[i] = at[i] + dir * 0.12
			under[i] = at[i] - dir * 0.2
			under2[i] = at[i] - dir * 0.45
		var bi := FigureOps.bone_index(o)
		var back := -1.0 if o == &"torso" else 1.0
		var rim: float = OPENING[o]
		# a knee bent past 80 degrees presses the bare calf into the back of a kilt: that is a touch, not a hole
		var folded := String(o).begins_with("upper_leg") and to.basis.y.y < 0.18
		# and an elbow bent past a right angle lays the bare forearm on the front of its own sleeve
		var shut := String(o).begins_with("upper_arm") and to.basis.y.y < -0.1
		var a: PackedInt32Array = f.sculptor.call(&"surface_at", bi, up)
		var b: PackedInt32Array = f.sculptor.call(&"surface_at", bi, under)
		var c: PackedInt32Array = f.sculptor.call(&"surface_at", bi, under2)
		# An elbow or a knee is where the limb leaves its sleeve: within the sleeve's own width of the joint (and a cell) the two
		# are one, whatever the bend. Further along, skin beside cloth has come through it (a forearm folded into its upper arm).
		var ball := 0.0
		if String(o).begins_with("upper_") or String(o).begins_with("lower_leg"):      # and an ankle is where the foot leaves the trouser leg
			if not _ends.has(o):
				var wide := 0.0
				# the limb's own width there, sleeved or bare: under a kilt or a wrap the knee itself is the ball
				for v: float in _reach(f, [o], StringName(String(o).replace("upper", "lower") if String(o).begins_with("upper_") else String(o).replace("lower_leg", "foot")), 0.15, ROW, Vector3.ZERO, -1).slice(0, AZ):
					wide = maxf(wide, v)
				_ends[o] = wide + 0.25
			ball = _ends[o]
		if shut and f.spec.rolled:
			# Folded shut, the far side of the forearm comes out through the front of the sleeve, where a forearm merely laid on
			# it is let pass. What tells them apart is the forearm's own middle: 12 cm and more from the elbow it has no
			# business inside the upper arm.
			for y: float in [2.0, 2.2, 2.4, 2.6]:
				var mid := to * Vector3(0, -y, 0)
				if (f.sculptor.call(&"surface_at", bi, PackedVector3Array([mid])) as PackedInt32Array)[0] == 0:
					continue
				var sunk := 0.0
				while sunk < 1.5 and (f.sculptor.call(&"surface_at", bi, PackedVector3Array([mid + Vector3(0, 0, sunk + 0.05)])) as PackedInt32Array)[0] != 0:
					sunk += 0.05
				hits += 1
				deep = maxf(deep, sunk)
				where = mid - to.origin
				if tell:
					print("  the middle of the forearm, %.1f from the elbow, lies %.0f mm inside %s" % [y, sunk * S * 1000.0, o])
		for i in n:
			if (at[i].y - to.origin.y) * back > rim and a[i] == 0 and (b[i] if b[i] != 0 else c[i]) not in [0, SKIN]:
				if (folded and at[i].z < -0.8) or (shut and at[i].z > 0.5) or pts[i].length() < ball:
					continue
				var dir := to.basis * dirs[i]
				# At the hem of a kilt or a wrap the knee comes out from under the cloth: where no cloth of the thigh lies
				# further down the leg than the point, the point is in the opening and not through the cloth.
				if String(o).begins_with("upper_leg"):
					var lower := PackedVector3Array([at[i] - dir * 0.2 - Vector3(0, 0.35, 0), at[i] - dir * 0.45 - Vector3(0, 0.35, 0)])
					var below: PackedInt32Array = f.sculptor.call(&"surface_at", bi, lower)
					if below[0] in [0, SKIN] and below[1] in [0, SKIN]:
						continue
				var out := 9.0                        # how far under the skin the cloth begins, in twentieths
				for s in range(1, 10):
					if (f.sculptor.call(&"surface_at", bi, PackedVector3Array([at[i] - dir * 0.05 * s])) as PackedInt32Array)[0] not in [0, SKIN]:
						out = s
						break
				if out * 0.05 <= SLIGHT:
					slight = maxf(slight, out * 0.05 * S)
					continue
				hits += 1
				deep = maxf(deep, out * 0.05)
				where = at[i] - to.origin
				if tell:
					var eye := Transform3D(Basis.looking_at(-dirs[i], Vector3.UP if absf(dirs[i].y) < 0.9 else Vector3.RIGHT), pts[i] + dirs[i] * 0.3)
					var seen: PackedInt32Array = f.sculptor.call(&"look", FigureOps.bone_index(_now), eye, 0.01, 1, 1, 1.0)
					print("  what the eye meets there on %s: %s" % [_now, f.ops.mats.find_key((seen[0] & 255) - 1)])
					print("  hit: on its own bone %s facing %s; from the joint in %s %s facing %s; under it at 0.2: %d, at 0.45: %d" % [pts[i].snappedf(0.01), dirs[i].snappedf(0.1), o, where.snappedf(0.01), dir.snappedf(0.1), b[i] - 1, c[i] - 1])
			elif cuffs.has(o) and (at[i].y - to.origin.y) * back <= rim and a[i] == 0:
				# in the opening itself: outside the collar or cuff that goes round it at this height, a finger below its lip
				var p := at[i] - to.origin
				if o == &"torso" and (p.y > -0.1 or pts[i].y > 0.6 or (pts[i].z > 0.6 and pts[i].y > 0.05)):
					continue                  # over the lip, or a chin or a jaw in front of it
				var q := p - Vector3(0, 0, -0.15 if o == &"torso" else 0.0)
				var row := roundi((p.y - NECK_Y0) / ROW if o == &"torso" else (0.9 - p.y) / ROW)
				if row < 0 or row >= (NECK_ROWS if o == &"torso" else ROWS):
					continue
				var cloth: float = cuffs[o][row * AZ + posmod(roundi(atan2(q.x, q.z) / TAU * AZ), AZ)]
				if cloth > 0.0 and Vector2(q.x, q.z).length() > cloth + 0.06:
					hits += 1
					where = p
					deep = maxf(deep, Vector2(q.x, q.z).length() - cloth)
	return hits


## The boot is the foot: nothing bare is built inside it that a pose could bring out.
func _boots(who: String, f: FigureSculpt) -> void:
	if not f.spec.mats.has(&"boot"):
		return                            # barefoot
	booted += 1
	var bare := _bare_feet(f)
	check(bare == 0, "%s: %d skin vertices on a foot in a boot" % [who, bare])


## Skin vertices on feet that wear boots; a foot that is not there counts as one.
func _bare_feet(f: FigureSculpt) -> int:
	var bare := 0
	if not f.spec.mats.has(&"boot"):
		return 0
	for b: StringName in [&"foot_r", &"foot_l"]:
		var arr: Array = f.sculptor.call(&"bake", PackedInt32Array([FigureOps.bone_index(b)]), 1, PackedInt32Array(), false)
		if arr.is_empty():
			bare += 1
			continue
		for uv: Vector2 in arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array:
			if int(uv.y) == VoxelPalette.Surface.SKIN:
				bare += 1
	return bare


## A style pose (degrees, voxels) as the rig takes it.
static func _pose(p: Dictionary) -> Dictionary:
	var out := {}
	for k: StringName in p:
		var v: Vector3 = p[k]
		if k in RigParts.BONES or k == &"root_rot":
			out[k] = Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z))
		elif k in [&"hips_offset", &"shoulder_r", &"shoulder_l", &"root_pivot"]:
			out[k] = v * S
	return out


## Places round the neck, from its joint to the jaw, where skin is the outermost thing on the head's bone, behind and beside
## (in front that is the throat and the chin).
func _bare_neck(f: FigureSculpt) -> int:
	var sk := _reach(f, [&"head"], &"head", 0.0, 0.08, Vector3(0, 0, -0.15), 1)
	var other := _reach(f, [&"head"], &"head", 0.0, 0.08, Vector3(0, 0, -0.15), 0)
	var n := 0
	for c in sk.size():
		if sk[c] > other[c] and sk[c] > 0.3 and cos(TAU * (c % AZ) / AZ) < 0.3:
			n += 1
	return n


## The same person with nothing carried on the back, sculpted; the person itself when that cannot be made.
static func _unburdened(d: Dictionary) -> FigureSculpt:
	var g := FigureSculpt.new()
	g.plan(_unburdened_desc(d))
	g.sculpt()
	return g


static func _unburdened_desc(d: Dictionary) -> Dictionary:
	var lk: NpcLook = d.get("look")
	if lk == null:
		return d
	var bare := NpcLook.new()
	for k: String in ["archetype", "seed", "kit", "body", "slots", "accessories", "face", "recipe"]:
		bare.set(k, lk.get(k).duplicate(true) if lk.get(k) is Dictionary else lk.get(k))
	bare.accessories.erase(&"back")
	bare.accessories.erase("back")
	var d2 := d.duplicate()
	d2["look"] = bare
	return d2


## Why the collar on this person is measured from the inside only (something made to stand off lies over it), or "".
static func _no_collar(f: FigureSculpt) -> String:
	if String(f.spec.over) in PROUD:
		return String(f.spec.over)
	if f.spec.pieces.get("plate", false):
		return "plate"
	if f.spec.pieces.get("mantle", -1) is int and int(f.spec.pieces.get("mantle", -1)) >= 0:
		return "mantle"
	# what the peoples lay over a collar and is broad on purpose (FigureGarb); the collar under it is still measured
	for wide: String in ["ruff", "fall_collar", "shawl", "ermine_cape", "fur_shoulders", "leaf_collar", "leaf_cape", "toga", "palla", "fur_edge", "bib"]:
		if (f.spec.get("extras", {}) as Dictionary).has(wide):
			return wide
	return String(f.spec.hat) if f.spec.get("hat", "") in ["hood", "cowl"] else ""


## [metres, where], or [-1, "not measured"]. How far the cloth stands off the neck, measured level all round, from just above the neck joint up to the jaw.
##
## What is made to stand off (a mantle, a hood, a cloak, a plaid, plate) and what is carried on the back is measured
## from the inside: the open air between the neck and the first thing round it, the collar under the mantle or the
## cloak's own edge; only how far out the outer thing stands is not held to the rule. A collar that lies low (flat
## under the neck's joint) is found by the rows below the joint.
func _collar(f: FigureSculpt) -> Array:
	var inner_only := _no_collar(f) != ""
	# a hood's neck lies on the head's bone; anything else there past open air is hair or beard, not a collar
	var hooded: bool = String(f.spec.get("hat", "")) in ["hood", "cowl"]
	# a leather tunic's own collar is leather all round the neck
	var leather: bool = f.spec.mats.has(&"tunic") and int(f.ops._surfaces[int(f.spec.mats[&"tunic"])]) % 256 == VoxelPalette.Surface.WOOD
	# the straps of an apron or of a gown worn over the shift lie on the shoulder a hand's breadth beside the neck, whatever
	# they are cut from: they are no collar either. Cloth nearer than that is held to the rule as ever.
	var strapped: bool = f.spec.over in ["apron", "leather_apron"] or (f.spec.get("extras", {}) as Dictionary).has("apron_dress")
	var head := FigureOps.bone_index(&"head")
	var torso := FigureOps.bone_index(&"torso")
	var up: Vector3 = f.joints[head] - f.joints[torso]
	var most := -1.0
	var necks := 0
	var at := ""
	for row in 10:
		var y := -0.6 + 0.15 * row
		var above := y > 0.29              # below this the shoulder itself rises to the neck: there only open air counts
		for k in 24:
			var a := TAU * k / 24.0
			var dir := Vector3(sin(a), 0, cos(a))
			var line := PackedVector3Array()
			for i in 60:
				line.append(Vector3(0, y, -0.15) + dir * (0.4 + i * 0.05))
			var t := PackedVector3Array()
			for p: Vector3 in line:
				t.append(p + up)
			var hd: PackedInt32Array = f.sculptor.call(&"surface_at", head, line)
			var tr: PackedInt32Array = f.sculptor.call(&"surface_at", torso, t)
			# the neck is what turns with the head, skin or a band round it (a neckcloth, a closed collar's own band), and the
			# trunk's skin where the throat lies open
			# trunk's skin where the throat lies open. Hair (MATTE) is not the neck: it lies over it, and over a collar too.
			var neck := 0.0
			while int(neck) < 60 and ((hd[int(neck)] != 0 and hd[int(neck)] != HAIR) or tr[int(neck)] == SKIN):
				neck += 1
			necks += 1 if neck > 0 else 0
			# a hood drawn round the throat is itself the collar, and it lies on the neck: measured, no gap
			if hooded and neck > 0 and hd[int(neck) - 1] != SKIN and hd[int(neck) - 1] != 0:
				most = maxf(most, 0.0)
			var outer := int(neck)              # past the hair that lies on the neck
			while outer < 60 and hd[outer] == HAIR and tr[outer] == 0:
				outer += 1
			# what hangs on the back is further off than a collar can be
			var cloth := 0
			for i in range(int(neck), mini(int(neck) + 32, 60)):
				# leather (an apron's strap, a baldric) lies over the shoulder beside the neck without being a collar; above
				# the joint, where nothing but a collar stands, it counts like any cloth (a jerkin's collar)
				if strapped and y < 0.5 and i > int(neck) + 6:
					break
				if tr[i] != 0 and tr[i] != SKIN and (above or leather or tr[i] != VoxelPalette.Surface.WOOD + 1):
					cloth = i + 1
			var gap := 0
			# under a mantle, a hood or a cloak only the open air next to the neck is held to the rule
			var inner := inner_only
			if inner and neck > 0 and int(neck) < 60 and tr[int(neck)] == 0:
				var first := int(neck)
				while first < 60 and tr[first] == 0 and (not hooded or hd[first] == 0):
					first += 1
				# what ends the air must be cloth: across a hood's face opening the ray meets the chin, or hair hanging in
				# front, and that is a face in its hood, not a collar standing off (edyth_barrow, garren_pike)
				var is_cloth: bool = first < 60 and ((tr[first] != 0 and tr[first] != SKIN) or (hooded and hd[first] != SKIN and hd[first] != HAIR))
				if first < mini(int(neck) + 32, 60) and is_cloth:
					cloth = maxi(cloth, first + 1)
			if neck > 0 and cloth > int(neck):
				rims += 1
				most = maxf(most, 0.0)
				# open air only: hair in the way fills it
				while int(neck) + gap < 59 and tr[int(neck) + gap] == 0 and hd[int(neck) + gap] == 0:
					gap += 1
				if gap * 0.05 * S > most:
					most = gap * 0.05 * S
					at = "open air, height %.2f, %d deg" % [y, int(rad_to_deg(a))]
			if above and not inner and neck > 0 and cloth > int(neck):
				if (cloth - outer) * 0.05 * S > most:
					most = (cloth - outer) * 0.05 * S
					at = "height %.2f, %d deg, surface %d" % [y, int(rad_to_deg(a)), tr[cloth - 1] - 1]
	if most < 0.0:
		if necks > 0 and not f.spec.mats.has(&"tunic") and String(f.spec.over) == "" and inner_only == false:
			return [0.0, "nothing is worn round the neck (bare to the waist): no collar to stand off"]
		return [-1.0, "NOT MEASURED: " + ("no neck found" if necks == 0 else "no cloth stands beside the neck above its joint")]
	return [most, at]
