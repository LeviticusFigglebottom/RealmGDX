extends SceneTree
## Cloth covers what it covers, and a collar is a collar (briefs/A_FIT.md), measured on the sculpted figures:
##   skin     every skin vertex of the head, neck, forearms, hands, shins and feet, in every pose and clip key of the
##            style: none may stand outside a garment of a neighbouring bone with that garment's cloth right under it
##   boots    a foot that wears a boot, shoe or clog has no skin on it at all, on everybody
##   collar   round the neck, no more than 2 cm of open air between the skin and the cloth, nor cloth further out higher up (what is meant to stand off is in PROUD)
## godot --headless --path game --script res://rig/figure/tests/test_cover.gd [-- pose=<name>]

const S := 1.0 / 16.0
const SKIN := VoxelPalette.Surface.SKIN + 1
## Bones with skin on them -> the bones whose cloth it could come through.
const NEAR := {&"head": [&"torso"], &"hand_r": [&"lower_arm_r"], &"hand_l": [&"lower_arm_l"], &"hand_r_open": [&"lower_arm_r"], &"hand_l_open": [&"lower_arm_l"],
	&"lower_arm_r": [&"upper_arm_r"], &"lower_arm_l": [&"upper_arm_l"], &"upper_arm_r": [&"torso"], &"upper_arm_l": [&"torso"],
	&"lower_leg_r": [&"upper_leg_r"], &"lower_leg_l": [&"upper_leg_l"], &"foot_r": [&"lower_leg_r"], &"foot_l": [&"lower_leg_l"]}
## Cloth that stands off the neck on purpose.
const PROUD := ["cloak", "fur_cloak", "plaid", "mantle"]

var passed := 0
var failed := 0
var samples := 0
var booted := 0
var rims := 0                        # directions in which a collar was found and measured
var worst_collar := 0.0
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
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("pose="):
			only = a.get_slice("=", 1)
	var n := 0
	for e: Array in all:
		# the collar on everybody, the poses on one in eleven: a pose does not care whose sleeve it is
		_person(e[0], e[1], style, only, n % 11 == 0)
		n += 1
	print("skin samples: %d, worst collar: %.1f mm" % [samples, worst_collar * 1000.0])
	check(booted > 0, "nobody here wears boots")
	check(rims > 500, "the collar check found only %d places to measure" % rims)
	print("collar measured in %d directions" % rims)
	print("feet in boots: %d people" % booted)
	print("COVER: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _person(who: String, d: Dictionary, style: RigStyle, only: String, posed: bool) -> void:
	var f := FigureSculpt.new()
	if not f.plan(d):
		return
	f.sculpt()
	_collar(who, f)
	_boots(who, f)
	if not posed:
		return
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
			for t in range(0, tri.size() - 2, 30):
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
	for name: StringName in style.poses:
		if only != "" and String(name) != only:
			continue
		rig.set_pose(_pose(style.poses[name]))
		for b: StringName in skin:
			if b == &"hand_r_open" and String(name).get_slice("_", 0) in ["blade", "heavy", "bow", "staff", "stance"]:
				continue                      # the sword hand is closed while it holds a sword
			var mine: Node3D = rig.bones[b if rig.bones.has(b) else FigureSculpt.parent_of(b)]
			var hits := _through(f, rig, mine, skin[b], NEAR[b])
			if hits > 0:
				bad["%s through %s in %s" % [b, NEAR[b][0], name]] = [hits, where.snapped(Vector3.ONE * 0.01)]
	check(bad.is_empty(), "%s: skin through cloth: %s" % [who, str(bad).left(900)])
	rig.free()


## Where a garment ends for the limb that leaves it, measured from the joint back into the garment: the collar's rim and
## the cuff's, and one cell for the edge itself. Skin past that line has come out of the opening, as a neck and a wrist do; skin short of it has come
## through the cloth.
const OPENING := {&"torso": 0.38, &"lower_arm_r": 0.7, &"lower_arm_l": 0.7, &"upper_arm_r": 0.3, &"upper_arm_l": 0.3, &"upper_leg_r": 0.3, &"upper_leg_l": 0.3, &"lower_leg_r": 0.3, &"lower_leg_l": 0.3}


## Skin points that are outside every neighbour's solid while that neighbour's cloth lies just beneath them.
func _through(f: FigureSculpt, rig: VoxelRig, mine: Node3D, sk: Array, near: Array) -> int:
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
	return hits


## The boot is the foot: nothing bare is built inside it that a pose could bring out.
func _boots(who: String, f: FigureSculpt) -> void:
	if not f.spec.mats.has(&"boot"):
		return                            # barefoot
	booted += 1
	var bare := 0
	for b: StringName in [&"foot_r", &"foot_l"]:
		var arr: Array = f.sculptor.call(&"bake", PackedInt32Array([FigureOps.bone_index(b)]), 1, PackedInt32Array(), false)
		check(not arr.is_empty(), "%s: %s is not there" % [who, b])
		if arr.is_empty():
			continue
		for uv: Vector2 in arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array:
			if int(uv.y) == VoxelPalette.Surface.SKIN:
				bare += 1
	check(bare == 0, "%s: %d skin vertices on a foot in a boot" % [who, bare])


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
func _collar(who: String, f: FigureSculpt) -> void:
	if String(f.spec.over) in PROUD or f.spec.pieces.get("plate", false) or f.spec.pieces.get("mantle", -1) is int and int(f.spec.pieces.get("mantle", -1)) >= 0 or f.spec.get("hat", "") in ["hood", "cowl"]:
		return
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
	worst_collar = maxf(worst_collar, most)
	check(most <= 0.0205, "%s: collar stands %.0f mm off the neck (%s, %s; %s)" % [who, most * 1000.0, f.spec.over, f.spec.collar, at])
