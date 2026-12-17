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
## godot --headless --path game --script res://rig/figure/tests/test_cover.gd [-- pose=<name>] [all] [from=0 to=99] [plants]

const S := 1.0 / 16.0
const SKIN := VoxelPalette.Surface.SKIN + 1
## Bones with skin on them -> the bones whose cloth it could come through.
const NEAR := {&"head": [&"torso"], &"hand_r": [&"lower_arm_r"], &"hand_l": [&"lower_arm_l"], &"hand_r_open": [&"lower_arm_r"], &"hand_l_open": [&"lower_arm_l"],
	&"lower_arm_r": [&"upper_arm_r"], &"lower_arm_l": [&"upper_arm_l"], &"upper_arm_r": [&"torso"], &"upper_arm_l": [&"torso"],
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
## The same for the rules those seven do not try, each on the first person dressed for it: a bare knee through a kilt and a
## bare forearm through its rolled sleeve are the posed rule's alone, a toe through a boot is the boots' rule.
const MORE := {
	"knee": [&"lower_leg_r", [&"upper_leg_r"], &"lower_leg_r", 0.6, Vector3(-1, 0, 0.3)],
	"elbow": [&"lower_arm_r", [&"upper_arm_r"], &"lower_arm_r", 0.75, Vector3(-1, 0, 0)],
	"toe": [&"foot_r", [&"foot_r"], &"foot_r", -1.2, Vector3(0, 0, 1)],
}
const ONLY := {"knee": "posed", "elbow": "posed", "toe": "boots"}
const PROUD := ["cloak", "fur_cloak", "plaid", "mantle"]

var passed := 0
var failed := 0
var samples := 0
var booted := 0
var rims := 0                        # directions in which a collar was found and measured
var worst_collar := 0.0
var worst_rim := -1.0
var worst_rim_at := ""
var _fans := {}
var deep := 0.0                      # how far skin stood outside a collar or cuff in the last pose
var where := Vector3.ZERO            # the last skin point found outside, from the joint it belongs to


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
	if not args.has("plants"):
		for n in range(from, to):
			# the poses on one in eleven, unless asked: a pose does not care whose sleeve it is
			_person(all[n][0], all[n][1], poses, args.has("all") or n % 11 == 0)
		print("%d people, %d poses, skin samples: %d" % [to - from, poses.size(), samples])
		print("worst collar gap %.1f mm, worst skin over a rim %.1f mm (%s)" % [worst_collar * 1000.0, worst_rim * 1000.0, worst_rim_at])
		if not args.has("all"):
			check(booted > 0, "nobody here wears boots")
			check(rims > 500, "the collar check found only %d places to measure" % rims)
			print("collar measured in %d directions" % rims)
			print("feet in boots: %d people" % booted)
	if not args.has("all"):
		_planted(poses, all)
	print("COVER: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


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
	var c := _collar(f)
	worst_collar = maxf(worst_collar, c[0])
	check(c[0] <= COLLAR, "%s: collar stands %.0f mm off the neck (%s, %s; %s)" % [who, c[0] * 1000.0, f.spec.over, f.spec.collar, c[1]])
	var r := _rims(f)
	if r[0] > worst_rim:
		worst_rim = r[0]
		worst_rim_at = "%s, %s" % [who, r[1]]
	check(r[0] <= RIM, "%s: skin stands %.1f mm over its rim (%s, %s; %s)" % [who, r[0] * 1000.0, f.spec.over, f.spec.collar, r[1]])
	var b := _bare(f)
	check(b.is_empty(), "%s: skin where cloth is worn: %s" % [who, b])
	_boots(who, f)
	if posed:
		var bad := _holes(f, d, poses)
		check(bad.is_empty(), "%s: skin through cloth: %s" % [who, str(bad).left(6000)])


# ---------- what a person is dressed in ----------

## Whether cloth is worn at a point of a bone (voxels from its joint), by what the description says, not by what was built.
static func _dressed(s: Dictionary, bone: StringName, p: Vector3, up: float) -> bool:
	var b := String(bone)
	var tunic: bool = s.mats.has(&"tunic")
	if b.begins_with("head"):
		return false
	if b.begins_with("hand"):
		return s.mats.has(&"glove")
	if b.begins_with("foot"):
		return s.mats.has(&"boot")
	if b.contains("leg"):
		return not (String(s.garb) in ["kilt", "wrap_skirt"] or (s.garb == "dress" and not s.mats.has(&"trous")))
	var sleeved: bool = tunic or s.over in ["coat", "wrap_coat"]
	if b.begins_with("upper_arm"):
		return sleeved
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
	for b: StringName in RigParts.BONES + FigureOps.EXTRA:
		if FigureSculpt.parent_of(b) == &"head" and b not in RigParts.BONES:
			continue
		var arr: Array = f.sculptor.call(&"bake", PackedInt32Array([FigureOps.bone_index(b)]), 1, PackedInt32Array(), false)
		if arr.is_empty():
			continue
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		for i in range(0, v.size(), 2):
			if int(uv[i].y) == VoxelPalette.Surface.SKIN and _dressed(f.spec, b, v[i] / S, up):
				out[b] = [int(out.get(b, [0])[0]) + 1, (v[i] / S).snapped(Vector3.ONE * 0.1)]
	return out


# ---------- openings: the neck and the wrists ----------

const AZ := 72
const ROWS := 9                      # no further than the chin
const ROW := 0.1
const FAN := 60

## How far out each bone of `bones` reaches round a joint, by height and heading: [row * AZ + heading] in voxels, -1 for
## nothing there. Only skin counts when `skin`, only what is not skin otherwise. Rows go out of the opening from `y0`.
func _reach(f: FigureSculpt, bones: Array, joint: StringName, y0: float, dy: float, mid: Vector3, skin: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(AZ * ROWS)
	out.fill(-1.0)
	var key := [y0, dy, mid]
	if not _fans.has(key):
		var fan := PackedVector3Array()
		for row in ROWS:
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
	var most := -1.0
	var at := ""
	var jobs := [["neck", [&"head"], [&"torso"], &"head", -0.4, ROW, Vector3(0, 0, -0.15)]]
	if not _open_sleeve(f):
		for b: String in ["_r", "_l"]:
			jobs.append(["wrist" + b, [StringName("hand" + b), StringName("lower_arm" + b)], [StringName("lower_arm" + b)], StringName("hand" + b), 0.9, -ROW, Vector3.ZERO])
	for j: Array in jobs:
		var neck: bool = j[0] == "neck"
		var sk := _reach(f, j[1], j[3], j[4], j[5], j[6], 1)
		var body := _reach(f, j[2], j[3], j[4], j[5], j[6], -1 if neck else 0)       # the open throat is skin, and is the collar's floor
		var worn := _reach(f, [&"head"], j[3], j[4], j[5], j[6], 0) if neck else PackedFloat32Array()
		for k in AZ:
			var rim := -1.0
			for row in ROWS:
				var c := row * AZ + k
				if body[c] >= 0.0:
					rim = body[c]
				var hold := rim
				if neck and worn[c] > 0.55:
					hold = maxf(rim, worn[c])          # a band round the neck, or a beard over it; less than that is a root of beard inside it
				if hold < 0.0 or sk[c] < 0.0:
					continue
				var y: float = j[4] + j[5] * row
				var past := body[c] < 0.0
				if neck and y > 0.05 and cos(TAU * k / AZ) > 0.45:
					continue                           # in front, above the collar: that is the chin
				var off := (sk[c] - hold) * S - (PAST - RIM if past else 0.0)
				if off > most:
					most = off
					at = "%s, %d deg, %.1f from the joint, %s" % [j[0], int(360.0 * k / AZ), y, "past the rim, with one cell allowed" if past else "beside the cloth"]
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
				"knee": fit = f.spec.garb == "kilt" and f.spec.age == "adult"
				"elbow": fit = f.spec.rolled and f.spec.mats.has(&"tunic") and not f.spec.over in ["coat", "wrap_coat"]
				"toe": fit = f.spec.mats.has(&"boot") and not f.spec.clogs
			if not fit:
				continue
			var sound := String(_verdict(e[1], some, "", 0.0)[1]).split(", ")
			for cm: float in [0.5, 1.0]:
				var v := _verdict(e[1], some, site, cm)
				print("planted %.1f cm at the %s of %s: stands %.1f mm out, caught by: %s" % [cm, site, e[0], v[0], v[1]])
				check(v[0] > cm * 9.8 and ONLY[site] in String(v[1]).split(", ") and not ONLY[site] in sound, "%s: skin %.1f cm outside the cloth at the %s is not noticed by the rule for it" % [e[0], cm, site])
			break
	# a collar too wide for its neck, half a centimetre and one past the rule
	var necked: Array = all.filter(func(e: Array) -> bool: return e[0] == "named marta_quillfeather")[0]
	for cm: float in [0.5, 1.0]:
		var f := FigureSculpt.new()
		f.plan(necked[1])
		var t := FigureOps.bone_index(&"torso")
		var c := f.joints[FigureOps.bone_index(&"head")] + Vector3(0, 0, -0.15)
		var k := f.scales[t] if f.scales.size() > t else 1.0
		f.sculpt()
		var neck := 0.0
		for v: float in _reach(f, [&"head"], &"head", -0.2, 0.0, Vector3(0, 0, -0.15), -2):
			neck = maxf(neck, v)
		f.ops.physique = {}
		var r := (neck + (2.0 + cm) * 0.16 + 0.1) / k
		var y := f.joints[t].y + (c.y - f.joints[t].y) / k
		for part: Array in [[r + 0.3, FigureOps.ADD, -0.5, 0.45], [r, FigureOps.CUT, -0.45, 1.2]]:
			f.ops.loft(&"torso", int(f.spec.mats[&"tunic"]), 0, 2, [[y + float(part[2]), 0, -0.15, part[0], part[0]], [y + float(part[3]), 0, -0.15, part[0], part[0]]], {mode = part[1]})
		f.sculpt()
		var gap: float = _collar(f)[0]
		print("planted a collar %.1f cm too wide on %s: %.1f mm, caught by: %s" % [cm, necked[0], gap * 1000.0, "collar" if gap > COLLAR else ""])
		check(gap > COLLAR, "a collar %.1f cm too wide is not noticed" % cm)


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
	var rig := VoxelRig.new()
	root.add_child(rig)
	rig.build(d, null, null)
	var bad := {}
	var cuffs := {&"torso": _reach(f, [&"torso"], &"head", -0.4, ROW, Vector3(0, 0, -0.15), -1)}
	if not _open_sleeve(f):
		for b: String in ["_r", "_l"]:
			cuffs[StringName("lower_arm" + b)] = _reach(f, [StringName("lower_arm" + b)], StringName("hand" + b), 0.9, -ROW, Vector3.ZERO, 0)
	for name: StringName in poses:
		rig.set_pose(poses[name])
		for b: StringName in skin:
			if b == &"hand_r_open" and String(name).get_slice("_", 0) in ["blade", "heavy", "bow", "staff", "stance"]:
				continue                      # the sword hand is closed while it holds a sword
			var mine: Node3D = rig.bones[b if rig.bones.has(b) else FigureSculpt.parent_of(b)]
			deep = 0.0
			var hits := _through(f, rig, mine, skin[b], NEAR[b], cuffs)
			if hits > 0:
				bad["%s through %s in %s" % [b, NEAR[b][0], name]] = [hits, where.snapped(Vector3.ONE * 0.01), "%.0f mm" % (deep * S * 1000.0)]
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
		for i in n:
			if (at[i].y - to.origin.y) * back > rim and a[i] == 0 and (b[i] if b[i] != 0 else c[i]) not in [0, SKIN]:
				if (folded and at[i].z < -0.8) or (shut and at[i].z > 0.5):
					continue
				hits += 1
				where = at[i] - to.origin
			elif cuffs.has(o) and (at[i].y - to.origin.y) * back <= rim and a[i] == 0:
				# in the opening itself: outside the collar or cuff that goes round it at this height, a finger below its lip
				var p := at[i] - to.origin
				if o == &"torso" and (p.y > -0.1 or pts[i].y > 0.6 or (pts[i].z > 0.6 and pts[i].y > 0.05)):
					continue                  # over the lip, or a chin or a jaw in front of it
				var q := p - Vector3(0, 0, -0.15 if o == &"torso" else 0.0)
				var row := roundi((p.y + 0.4) / ROW if o == &"torso" else (0.9 - p.y) / ROW)
				if row < 0 or row >= ROWS:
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


## How far the cloth stands off the neck, measured level all round, from just above the neck joint up to the jaw.
func _collar(f: FigureSculpt) -> Array:
	if String(f.spec.over) in PROUD or f.spec.pieces.get("plate", false) or f.spec.pieces.get("mantle", -1) is int and int(f.spec.pieces.get("mantle", -1)) >= 0 or f.spec.get("hat", "") in ["hood", "cowl"]:
		return [0.0, ""]
	var head := FigureOps.bone_index(&"head")
	var torso := FigureOps.bone_index(&"torso")
	var up: Vector3 = f.joints[head] - f.joints[torso]
	var most := 0.0
	var at := ""
	for row in 6:
		var y := 0.15 * row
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
			var neck := 0.0
			while int(neck) < 60 and hd[int(neck)] == SKIN:
				neck += 1
			# what hangs on the back is further off than a collar can be
			var cloth := 0
			for i in range(int(neck), mini(int(neck) + 32, 60)):
				if tr[i] != 0 and tr[i] != SKIN and tr[i] != VoxelPalette.Surface.WOOD + 1:
					cloth = i + 1
			var gap := 0
			if neck > 0 and cloth > int(neck):
				rims += 1
				while tr[int(neck) + gap] == 0:
					gap += 1
				if gap * 0.05 * S > most:
					most = gap * 0.05 * S
					at = "open air, height %.2f, %d deg" % [y, int(rad_to_deg(a))]
			if above and neck > 0 and cloth > int(neck):
				if (cloth - neck) * 0.05 * S > most:
					most = (cloth - neck) * 0.05 * S
					at = "height %.2f, %d deg, surface %d" % [y, int(rad_to_deg(a)), tr[cloth - 1] - 1]
	return [most, at]
