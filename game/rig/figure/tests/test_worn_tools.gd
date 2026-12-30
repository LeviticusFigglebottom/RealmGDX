extends SceneTree
## The tool somebody wears lies against him and is not worn twice (FigureSculpt._lay_tool, AiProps.TAKES_OFF).
##   WT0 the check bites: the same person with the tool laid 6 cm further out is found
##   WT1 along the trunk the haft stands off the cloth by less than OFF on the mean, and is nowhere deeper in it than half
##       its own thickness: looked at from behind on the finished sculpture, not taken from the numbers it was laid by
##   WT2 it is a part of its own: gone while a hoe is in the hand, there again after; with a broom it stays
##   WT3 hoeing breaks no wrist: hand and forearm stay within WRIST degrees of a line through the whole stroke, the blade
##       comes to the ground, and the forearms keep clear of each other; a hand bent a quarter round is found
##   WT4 a staff leaned on stands on the ground, tall or short; as it was made to be held its foot is in the air
##   WT5 who soaks in a pool has his hands under the water; as he sits on dry ground they are nearer its face
## godot --headless --path game --script res://rig/figure/tests/test_worn_tools.gd

const OFF := 0.8                    # units of 1/16 m: 5 cm, for one bulge under a stiff haft (a plaid's knot, a hump of cloth) ...
const USUAL := 0.4                  # ... and 2.5 cm, a good finger's width, for half of them
const WRIST := {"_r": 42.0, "_l": 42.0}
const WATER := 0.42                 # m over the floor where they sit, near the rim of the shallowest bathing pool (hot_spring)
const ROLES: Array = [&"farmer", &"miner", &"woodcutter"]
const FOLKS: Array = [&"hearthfolk", &"clanfolk", &"fjordfolk", &"wellfolk", &"steppe_riders"]
var _bad := 0
var _n := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(what: String, good: bool, more := "") -> void:
	print("%s: %s  (%s)" % ["PASS" if good else "FAIL", what, more])
	_bad += int(not good)
	_n += 1


## [mean, least] distance of the haft's inner side from what lies under it, along the trunk.
func _gaps(f: FigureSculpt) -> Array:
	var r := f.gear.HAFT_R * float(f.ops.physique.get("gx", 1.0))
	var sum := 0.0
	var least := 99.0
	var n := 0
	for i in range(1, 15):
		var p := f.ops._at(&"torso", f.gear.tool_lo().lerp(f.gear.tool_hi(), i / 15.0))
		var back := 99.0
		for b: StringName in [&"torso", &"hips", &"skirt"]:
			back = minf(back, f._back_of(b, Vector2(p.x, p.y), 2, 2, 12.0))
		var tool := f._back_of(&"worn_tool", Vector2(p.x, p.y), 1, 1, 12.0)
		if back > 90.0 or tool > 90.0:
			continue
		# round the loops the wood is thicker: they are not the haft
		var gap := back - (tool + 2.0 * r)
		sum += gap
		least = minf(least, gap)
		n += 1
	return [sum / maxi(n, 1), least, n]


## Degrees between a hand and its forearm.
func _bend(rig: VoxelRig, s: String) -> float:
	return rad_to_deg((rig.bones[StringName("lower_arm" + s)] as Node3D).global_basis.y.angle_to((rig.bones[StringName("hand" + s)] as Node3D).global_basis.y))


func _hoeing() -> void:
	var worst := {"_r": 0.0, "_l": 0.0}
	var at := {}
	var bites: Array = []
	var near := INF
	var planted := 0.0
	for i in 6:
		var look := NpcAssembler.look_for({person_seed = 100 + i * 77, lineage_seed = i, role = &"farmer", culture = FOLKS[i % 3], wealth = &"common", sex = &"m" if i % 2 else &"f",
				age_band = &"elder" if i % 3 == 0 else &"adult"}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
		var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), null, null)
		root.add_child(rig)
		rig.hold(&"weapon_r", AiProps.make_prop(&"hoe"))
		await process_frame
		var low := INF
		for k in 18:
			var anim := RigAnimator.new(load("res://rig/styles/default.tres") as RigStyle)
			anim.on_floor = true
			var pose := {}
			for j in 20:
				pose = anim.evaluate(1.0 / 60.0)
			pose = NpcAssembler.apply_posture(pose, look, false, 7.0)
			ResidentPoses.apply(pose, &"hoe", k * 0.1, rig.leg_drop_m)
			rig.set_pose(pose)
			for s: String in ["_r", "_l"]:
				var b := _bend(rig, s)
				if b > worst[s]:
					worst[s] = b
					at[s] = "person %d, %.1f s" % [i, k * 0.1]
			var el_r := (rig.bones[&"lower_arm_r"] as Node3D).global_position
			var el_l := (rig.bones[&"lower_arm_l"] as Node3D).global_position
			var c := Geometry3D.get_closest_points_between_segments(el_r, (rig.bones[&"hand_r"] as Node3D).global_position, el_l, (rig.bones[&"hand_l"] as Node3D).global_position)
			near = minf(near, c[0].distance_to(c[1]))
			for mi: MeshInstance3D in rig.held(&"weapon_r").find_children("*", "MeshInstance3D", true, false):
				for v: Vector3 in mi.mesh.get_faces():
					low = minf(low, (rig.global_transform.affine_inverse() * mi.global_transform * v).y)
			if i == 0 and k == 0:
				pose[&"hand_r"] = (pose[&"hand_r"] as Vector3) + Vector3(0, 0, PI / 2.0)
				rig.set_pose(pose)
				planted = _bend(rig, "_r")
		bites.append(snappedf(low, 0.001))
		rig.queue_free()
	_ok("WT3 a broken wrist is found", planted > WRIST._l, "%.0f degrees" % planted)
	_ok("WT3 hoeing, no wrist is broken", worst._r < WRIST._r and worst._l < WRIST._l, "most %.0f degrees in front (%s), %.0f behind (%s)" % [worst._r, at._r, worst._l, at._l])
	_ok("WT3 the forearms keep clear of each other", near > 0.12, "nearest %.3f m" % near)
	_ok("WT3 the blade bites", bites.all(func(y: float) -> bool: return y < 0.02 and y > -0.12), "lowest point of the hoe, metres over the ground: %s" % str(bites))


func _leaning() -> void:
	var over: Array = []
	var before := 0.0
	var wet := INF
	var dry := -INF
	for i in 5:
		var look := NpcAssembler.look_for({person_seed = 40 + i * 31, lineage_seed = i, role = &"commoner", culture = FOLKS[i], wealth = &"common", sex = &"m" if i % 2 else &"f",
				age_band = &"elder" if i % 3 == 0 else &"adult"}, {culture = FOLKS[i], wealth = &"common", variety = 1.0, gore = "off"})
		var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), null, null)
		root.add_child(rig)
		rig.position.y = 3.0
		rig.hold(&"weapon_r", AiProps.make_prop(&"staff"))
		await process_frame
		for soaks: bool in [false, true]:
			var anim := RigAnimator.new(load("res://rig/styles/default.tres") as RigStyle)
			anim.on_floor = true
			anim.sit = &"sit_ground" if soaks else &""
			var pose := {}
			for j in 90:
				pose = anim.evaluate(1.0 / 60.0)
			pose = NpcAssembler.apply_posture(pose, look, soaks, 7.0)
			if soaks:
				rig.set_pose(pose)
				dry = maxf(dry, _hands(rig))
				ResidentPoses.apply(pose, &"soak", 1.0, rig.leg_drop_m)
				rig.set_pose(pose)
				wet = minf(wet, -_hands(rig))
				continue
			ResidentPoses.apply(pose, &"staff", 0.0, rig.leg_drop_m)
			rig.set_pose(pose)
			before = maxf(before, _foot(rig))
			AiProps.foot_down(rig.held(&"weapon_r"), 3.0, false)
			over.append(snappedf(_foot(rig), 0.001))
		rig.queue_free()
	_ok("WT4 as it was held the staff's foot is in the air", before > 0.06, "%.2f m" % before)
	_ok("WT4 a staff leaned on stands on the ground", over.all(func(y: float) -> bool: return absf(y) < 0.03), str(over))
	_ok("WT5 deeper than he holds them on dry ground", wet > 0.03 - dry, "%.2f m under it on dry ground" % -dry)
	_ok("WT5 who soaks has his hands under it", wet > 0.03, "%.2f m under it" % wet)


## The lowest point of the staff over the ground he stands on.
func _foot(rig: VoxelRig) -> float:
	var low := INF
	for mi: MeshInstance3D in rig.held(&"weapon_r").find_children("*", "MeshInstance3D", true, false):
		for v: Vector3 in mi.mesh.get_faces():
			low = minf(low, (mi.global_transform * v).y - rig.global_position.y)
	return low


## How far the higher hand is over the water he sits in.
func _hands(rig: VoxelRig) -> float:
	var y := -INF
	for s: StringName in [&"hand_r", &"hand_l"]:
		y = maxf(y, ((rig.bones[s] as Node3D).global_transform * Vector3(0.0, -0.09, 0.0)).y)      # the palm: the bone begins at the wrist
	return y - rig.global_position.y - WATER


func _run() -> void:
	FigureModel.enabled = true          # off without a window: a server draws nobody
	if not FigureModel.usable():
		_ok("WT the sculptor is here", false, "no realm_figure extension")
		quit(1)
		return
	var seen := {}
	var worst := [-1.0, ""]
	var deep := [99.0, ""]
	var bad: Array = []
	var some: Dictionary = {}
	var us := 0
	for i in 400:
		if seen.size() >= 45:
			break
		var p := {person_seed = 7000 + i * 13, lineage_seed = i, role = ROLES[i % 3], culture = FOLKS[i % 5], wealth = &"common", sex = &"m" if i % 2 else &"f",
			age_band = &"elder" if i % 4 == 0 else &"adult"}
		var look := NpcAssembler.look_for(p, {culture = p.culture, wealth = &"common", variety = 1.0, gore = "off"})
		if not String(look.acc(&"back", &"")) in ["spade", "pick", "axe"]:
			continue
		var rd := NpcAssembler.build_rig_desc(look)
		var f := FigureSculpt.new()
		if not f.plan(rd):
			continue
		f.sculpt()
		var t0 := Time.get_ticks_usec()
		f._lie()
		us += Time.get_ticks_usec() - t0
		var g := _gaps(f)
		var who := "%s %s %s %d, %s under %s, %.1f lower" % [p.culture, p.role, p.age_band, p.person_seed, look.acc(&"back"), look.acc(&"hat"), f.gear.drop]
		seen[who] = g
		if some.is_empty():
			some = rd
		if g[0] > worst[0]:
			worst = [g[0], who]
		if g[1] < deep[0]:
			deep = [g[1], who]
		if g[0] > OFF or g[1] < -f.gear.HAFT_R or g[2] < 4:
			bad.append("%s: mean %.2f, least %.2f over %d places" % [who, g[0], g[1], g[2]])
	var means: Array = seen.values().map(func(g: Array) -> float: return g[0])
	means.sort()
	var usual: float = means[means.size() / 2]
	_ok("WT1 the tools lie on their wearers", seen.size() >= 30 and bad.is_empty() and usual < USUAL, "usual %.2f; %d people, one line sought in %d us; worst mean %.2f (%s), deepest %.2f (%s)" % [usual, seen.size(), us / maxi(seen.size(), 1), worst[0], worst[1], deep[0], deep[1]])
	for b: String in bad:
		print("    ", b)

	var far := FigureSculpt.new()
	far.plan(some)
	var kind := far.gear.tool
	far.gear.tool = ""
	far.sculpt()                             # the back alone ...
	far.gear.tool = kind
	far.gear.drop = far.gear.least_drop()
	var l := far._lie()
	var gz := float(far.ops.physique.get("gz", 1.0))
	far.ops.list = PackedFloat32Array()
	far.gear.lay_tool((l[0] - 1.0) / gz, (l[1] - 1.0) / gz)
	far.sculptor.call(&"add", far.ops.list)  # ... and the tool one unit behind where it belongs
	var fg := _gaps(far)
	_ok("WT0 one that hangs in the air is found", fg[0] > OFF, "mean %.2f" % fg[0])

	some["figure_model"] = FigureModel.make(some, true)
	var rig := VoxelRig.new()
	rig.build(some, null, null)
	root.add_child(rig)
	await process_frame
	rig._worn_step()
	var on: StringName = rig._shown.get(&"worn_tool", &"")
	rig.hold(&"weapon_r", AiProps.make_prop(&"hoe"))
	rig._worn_step()
	var hoe: StringName = rig._shown.get(&"worn_tool", &"")
	rig.hold(&"weapon_r", AiProps.make_prop(&"broom"))
	rig._worn_step()
	var broom: StringName = rig._shown.get(&"worn_tool", &"")
	_ok("WT2 off with the hoe in the hand, on with a broom", on == &"worn_tool" and hoe == &"" and broom == &"worn_tool", "%s, %s, %s" % [on, hoe, broom])
	rig.queue_free()
	await process_frame
	await _hoeing()
	await _leaning()
	print("worn_tools: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad else 0)
