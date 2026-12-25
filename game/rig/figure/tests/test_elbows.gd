extends SceneTree
## Sleeve and forearm meet at the elbow. On 24 December the sleeves of two people in three ended up to 9 cm above the forearm: a height on
## the figure's board is not a height on the body (FigureBody._up_arm). Measured on the drawn skins, along the arm, about the joint: men,
## women, children and elders of ten peoples, some in mail and plate, as they stand, walk, raise an arm, hold a hand on the hip and
## bend the arm sharply; near mesh and far one, by the native bones (FigureBones) and by the script's.
##   EL1  the upper arm's skin is drawn to the joint the forearm turns in
##   EL2  the sleeve goes into the forearm's round end by LAP at least, in every pose
##   EL3  so it does in the coarser mesh of a body further off
##   EL4  the check bites: a forearm drawn 14 cm lower is found, and a sleeve that ends 14 cm above the joint
##   godot --headless --path game --script res://rig/figure/tests/test_elbows.gd

const OFF_M := 0.015
const LAP := 0.01                   # m
const ROUND_M := 0.11               # m round the joint: the forearm's end, not its hand when the arm is bent
const ARMS := {"r": [3, 4], "l": [6, 7]}      # RigParts.BONES: upper and lower arm
const FOLKS: Array[StringName] = [&"hearthfolk", &"fjordfolk", &"wellfolk", &"fenfolk", &"canopy_kin", &"forgefolk", &"imperial", &"clanfolk", &"hedgefolk", &"steppe_riders"]
const ROLES: Array[StringName] = [&"commoner", &"farmer", &"guard", &"merchant", &"smith", &"healer", &"beggar"]
const POSES := {
	"arm raised": {&"upper_arm_r": Vector3(-150, 0, -10), &"lower_arm_r": Vector3(-20, 0, 0), &"upper_arm_l": Vector3(-150, 0, 10), &"lower_arm_l": Vector3(-20, 0, 0)},
	"hand on hip": {&"upper_arm_r": Vector3(20, 0, -45), &"lower_arm_r": Vector3(-95, 50, 0), &"upper_arm_l": Vector3(20, 0, 45), &"lower_arm_l": Vector3(-95, -50, 0)},
	"bent sharply": {&"upper_arm_r": Vector3(-40, 0, -8), &"lower_arm_r": Vector3(-135, 0, 0), &"upper_arm_l": Vector3(-40, 0, 8), &"lower_arm_l": Vector3(-135, 0, 0)}}

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, more := "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, more])
	fails += int(not good)


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	for native: bool in [true, false]:
		VoxelRig.use_bones = native
		var by := "native bones" if native else "script"
		var who: Array = []
		for f in FOLKS.size():
			for sex: StringName in [&"f", &"m"]:
				for age: StringName in [&"child", &"adult", &"elder"]:
					if native or (f < 2 and age != &"elder"):
						who.append([FOLKS[f], sex, age, ROLES[who.size() % ROLES.size()] if age != &"child" else &"commoner"])
		var off := [-INF, ""]
		var lap := [INF, ""]
		var far := [INF, ""]
		var open := {}
		var planted := [INF, INF]
		var drawn := 0
		for k in who.size():
			var w: Array = who[k]
			var p := {person_seed = 911 + k * 37, lineage_seed = 911 + k * 37, culture = w[0], sex = w[1], age_band = w[2], role = w[3], wealth = &"common"}
			var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(NpcAssembler.look_for(p, {culture = w[0]})), null, null)
			root.add_child(rig)
			for i in 900:                     # (a figure is made in the background)
				await process_frame
				if rig.figure != null:
					break
			if rig.figure == null:
				rig.queue_free()
				continue
			drawn += 1
			var name := "%s %s %s %s" % w
			var anim := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle).fit(rig)
			anim.on_floor = true
			var ends := _ends(rig)
			for how: String in ["standing", "walking"] + POSES.keys():
				anim.speed = 1.1 if how == "walking" else 0.0
				anim.local_vel = Vector3(0, 0, anim.speed)
				for q in 3 if how == "walking" else 1:
					for i in 9:
						var pose := anim.evaluate(1.0 / 60.0)
						for b: StringName in POSES.get(how, {}):
							pose[b] = (POSES[how][b] as Vector3) * (PI / 180.0)
						rig.set_pose(pose)
						await process_frame
					rig.sync_skin()
					for side: String in ARMS:
						var at := "%s, %s, %s" % [name, how, side]
						var d := _elbow(rig, side).distance_to(rig.drawn_bone(ARMS[side][1]).origin)
						if d > off[0]:
							off = [d, at]
						var l := _lap(rig, ends, side)
						if l < LAP:
							open[name] = minf(l, open.get(name, INF))
						if l < lap[0]:
							lap = [l, at]
						if how == "standing":
							planted = [minf(planted[0], -_lap(rig, ends, side, 0.14)), minf(planted[1], -_lap(rig, ends, side, 0.0, 0.14))]
							rig._use_full(false)
							l = _lap(rig, _ends(rig), side)
							rig._use_full(true)
							if l < far[0]:
								far = [l, at]
			rig.queue_free()
		_ok("EL1", drawn == who.size() and off[0] < OFF_M, "%s: the upper arm ends at the forearm's joint" % by, "%d of %d drawn, most %.3f m off: %s" % [drawn, who.size(), off[0], off[1]])
		_ok("EL2", drawn > 0 and lap[0] >= LAP, "%s: the sleeve goes into the forearm's end" % by, "least %.3f m: %s; open on %d of %d%s" % [lap[0], lap[1], open.size(), drawn, ": " + str(open).left(700) if not open.is_empty() else ""])
		_ok("EL3", drawn > 0 and far[0] >= 0.0, "%s: in the coarser mesh too" % by, "least %.3f m: %s" % [far[0], far[1]])
		_ok("EL4", planted[0] > 0.0 and planted[1] > 0.0, "%s: the check bites on everybody: a forearm 14 cm lower, a sleeve that ends 14 cm above the joint" % by, "%.3f, %.3f m open" % planted)
	print("test_elbows: %d failed" % fails)
	quit(fails)


func _elbow(rig: CrowdRig, side: String) -> Vector3:
	return (rig._put.get(ARMS[side][0], Transform3D.IDENTITY) as Transform3D) * rig.figure.sculpt.heads()[1 if side == "r" else 3]


## bone -> its corners in the meshes that are drawn now.
func _ends(rig: CrowdRig) -> Dictionary:
	var out := {}
	for bone: int in [3, 4, 6, 7]:
		var its := PackedVector3Array()          # (filled here: taken out of a dictionary it would be a copy)
		for sk in rig.skins:
			var a := sk.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var on: PackedInt32Array = a[Mesh.ARRAY_BONES]
			for i in v.size():
				if on[i * 4] == bone:
					its.append(v[i])
		out[bone] = its
	return out


## How far (m) the sleeve reaches into the forearm's end, along the upper arm; under 0 there is air between them. `down`: the forearm
## drawn so much lower; `cut`: the sleeve cut off so far above the joint.
func _lap(rig: CrowdRig, ends: Dictionary, side: String, down := 0.0, cut := -INF) -> float:
	var up: Transform3D = rig._put.get(ARMS[side][0], Transform3D.IDENTITY)
	var fore := rig.drawn_bone(ARMS[side][1])
	var joint := fore.origin
	var to := (up * rig.figure.sculpt.heads()[0 if side == "r" else 2] - joint).normalized()      # from the elbow to the shoulder
	var sleeve := INF
	for v: Vector3 in ends[ARMS[side][0]]:
		sleeve = minf(sleeve, maxf((up * v - joint).dot(to), cut))
	var reach := -INF
	for v: Vector3 in ends[ARMS[side][1]]:
		var q := fore * v - joint
		if q.length() < ROUND_M:
			reach = maxf(reach, q.dot(to))
	return reach - down - sleeve
