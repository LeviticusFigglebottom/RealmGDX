class_name FigureSculpt
extends RefCounted
## One person, sculpted: from a rig description to mesh arrays at any distance. Pure data work (no nodes, no
## rendering calls), so worker threads run it; FigureSkin turns the arrays into what is drawn.

const RES := 4                     # cells per 1/16 m: 1/64 m, the size people are sculpted at
const RELAX := 1                   # the painted cells lie on drawn-out curves, not on stairs (0: plain cubes)
const FAR := 2                     # the coarser mesh: every cell this many fine ones wide
## Groups of EXTRA bones of which one shows at a time; the first is the resting one (folded into the far mesh).
const SETS := {
	&"hand_r": [&"hand_r_open", &"hand_r_grip", &"hand_r_haft", &"hand_r_thin", &"hand_r_bow", &"hand_r_draw", &"hand_r_cast", &"hand_r_grip_thrust", &"hand_r_haft_thrust"],
	&"hand_l": [&"hand_l_open", &"hand_l_grip", &"hand_l_haft", &"hand_l_thin", &"hand_l_bow", &"hand_l_draw", &"hand_l_cast"],
}

var ops := FigureOps.new()
var spec := {}
var scales := PackedFloat32Array()      # heads and hands are sculpted large and baked to size, so their cells are finer
var joints := PackedVector3Array()      # every bone's joint, the extras' at their parents'
var sculptor: RefCounted
var painted := false                    # the far meshes' face is on it
var gear: FigureGear                    # what he carries: his tool is laid on once the back stands


static func available() -> bool:
	return ClassDB.class_exists(&"FigureSculptor")


static func parent_of(extra: StringName) -> StringName:
	var t := String(extra)
	if t.begins_with("hand_r"):
		return &"hand_r"
	if t.begins_with("hand_l"):
		return &"hand_l"
	if t == "cloak_low" or t == "worn_tool":
		return &"torso"
	if t == "skirt" or t == "worn_hammer" or t.begins_with("panel_"):
		return &"hips"
	return &"head"


## Writes the operation list for a description; false when this figure is not one the sculptor draws. `even` leaves out
## what is worn or marked on one side only (FigureSpec.ONE_SIDED), so a test can hold the left limb against the right.
func plan(rd: Dictionary, even := false) -> bool:
	spec = FigureSpec.from_desc(rd, ops)
	if spec.is_empty():
		return false
	if even:
		FigureSpec.even(spec)
	var j := {}                        # the body's own joints; the recipes work on the board's (spec.joints)
	for b: StringName in RigParts.BONES:
		j[b] = (rd.joints[b] as Vector3) - (rd.root as Vector3)
	ops.physique = rd.get("physique", {})
	if not ops.physique.is_empty():
		for b: StringName in RigParts.BONES:
			scales.append(ops.physique.head if b == &"head" else (ops.physique.hand if b in [&"hand_r", &"hand_l"] else 1.0))
		for b: StringName in FigureOps.EXTRA:
			scales.append(ops.physique.hand if String(b).begins_with("hand") else (ops.physique.head if parent_of(b) == &"head" else 1.0))
	for b: StringName in RigParts.BONES:
		joints.append(j[b])
	for b: StringName in FigureOps.EXTRA:
		joints.append(j[parent_of(b)])
	var body := FigureBody.new(ops, spec)
	var head := FigureHead.new(ops, spec.face, body.tt)
	gear = FigureGear.new(ops, spec, body, head)
	body.build()
	gear.carried()
	head.build()
	gear.headwear()
	head.whiskers()
	gear.extras()
	head.features()
	gear.face_items()
	return true


func sculpt(res := RES) -> void:
	sculptor = ClassDB.instantiate(&"FigureSculptor")
	ops.materials_to(sculptor)
	sculptor.call(&"set_joints", joints)
	sculptor.call(&"set_scales", scales)
	sculptor.call(&"sculpt", ops.list, res)
	sculptor.call(&"set_relax", RELAX)
	painted = false
	_lay_tool()
	front = _fronts()
	var c := cloth()
	if not c.is_empty():
		sculptor.call(&"set_skirt", FigureOps.bone_index(&"skirt"), FigureOps.bone_index(&"panel_0a"), c.measures[0], c.measures[1], c.measures[3])


## What this person wears that comes off when the hand takes such a tool.
func worn() -> Array[StringName]:
	var out: Array[StringName] = []
	if is_instance_valid(gear) and gear.tool != "":
		out.append(&"worn_tool")
	if (spec.get("belt_items", []) as Array).has("hammer"):
		out.append(&"worn_hammer")
	return out


## The tool on the back lies against whatever this person has on it, however stout, bent or wrapped: the back is looked at
## along the haft, and the haft put where it touches. Its head hangs behind the shoulder, not beside the ear, and lower
## yet where a hat's brim or a bent back would hold it off.
func _lay_tool() -> void:
	if not is_instance_valid(gear) or gear.tool == "":
		return
	var best := PackedFloat32Array()
	var drop := gear.least_drop()
	for i in 5:
		gear.drop = gear.least_drop() + float(i) * 0.6
		var l := _lie()
		if l.is_empty():
			return
		if best.is_empty() or l[2] + gear.drop * 0.05 < best[2] + drop * 0.05:
			best = l
			drop = gear.drop
		if best[2] < 0.3:
			break
	gear.drop = drop
	tool_gap = best[2]
	var gz := float(ops.physique.get("gz", 1.0))
	var was := ops.list
	ops.list = PackedFloat32Array()
	gear.lay_tool(best[0] / gz, best[1] / gz)
	sculptor.call(&"add", ops.list)
	ops.list = was


var tool_gap := 0.0                   # how far the tool on the back stands off it, on the mean along the trunk (units of 1/16 m)


## The line of the haft as it hangs now: [depth at the butt, at the head, how far off the back on the mean]; [] with no back.
func _lie() -> PackedFloat32Array:
	const N := 16
	const FROM := 12.0                 # looked at from this far behind
	const TILT := 1.6                  # units the upper end may stand further out than the lower, or further in
	var at := PackedFloat32Array()     # along the haft, 0 at its butt
	var lim := PackedFloat32Array()    # the haft's middle may not come nearer than this
	var r := gear.HAFT_R * float(ops.physique.get("gx", 1.0))
	for i in N:
		var t := float(i) / float(N - 1)
		var p := ops._at(&"torso", gear.tool_lo().lerp(gear.tool_hi(), t))
		var z := 99.0
		for b: StringName in [&"torso", &"hips", &"skirt"]:
			z = minf(z, _back_of(b, Vector2(p.x, p.y), 2, 2, FROM))
		if z < 90.0:
			at.append(t)
			lim.append(z - r)
	var trunk := at.size()
	if trunk == 0:
		return PackedFloat32Array()
	# its head hangs beside the wearer's own, behind the hair and the hat, or on the shoulder
	var hb := gear.tool_box()
	var c := ops._at(&"torso", Vector3(hb.position.x + hb.size.x * 0.5, hb.position.y + hb.size.y * 0.5, 0.0))
	for b: StringName in [&"head", &"torso"]:
		var z := _back_of(b, Vector2(c.x, c.y), ceili(hb.size.x * 4.0), ceili(hb.size.y * 4.0), FROM)
		if z < 90.0:
			at.append(1.0)
			lim.append(z - r - 0.1)
	# of all the lines that lie on two of these places and cut none, the one that lies closest in the middle
	var best := -99.0
	var lo := 0.0
	var hi := 0.0
	for i in at.size():
		for j in range(i, at.size()):
			var k := (lim[j] - lim[i]) / (at[j] - at[i]) if at[j] > at[i] else 0.0
			k = clampf(k, -TILT, TILT)
			var a := lim[i] - k * at[i]
			for n in at.size():
				a = minf(a, lim[n] - k * at[n])
			if a + k * 0.5 > best:
				best = a + k * 0.5
				lo = a
				hi = a + k
	var off := 0.0
	for n in trunk:
		off += lim[n] - (lo + (hi - lo) * at[n])
	return PackedFloat32Array([lo, hi, off / float(trunk)])


var front := PackedFloat32Array()     # how far forward the trunk reaches with all that is worn on it, at FRONT_Y and up by ones
const FRONT_Y := -2.0                 # units over the trunk's joint, where RigPoseKit puts wrists


func _fronts() -> PackedFloat32Array:
	const FROM := 9.0
	var b := FigureOps.bone_index(&"torso")
	var k := scales[b] if b < scales.size() else 1.0
	var out := PackedFloat32Array()
	for i in 8:
		var seen: PackedInt32Array = sculptor.call(LOOK, b, Transform3D(Basis.IDENTITY, Vector3(0.0, FRONT_Y + float(i), FROM)), 0.5, 4, 1, FROM / k)
		var far: Array[float] = []
		for e in seen:
			if e != 0:
				far.append(FROM - float(e >> 8) * (0.4 / float(RES)) * k)
		far.sort()
		out.append(far[far.size() / 2] if not far.is_empty() else -1.0)       # (a button or a pin is not the breast)
	for i in 8:
		if out[i] < 0.0:
			out[i] = out[i - 1] if i > 0 and out[i - 1] > 0.0 else 2.5
	return out


## How far before the trunk's joint the cloth lies at the height `y` (units of 1/16 m).
func front_at(y: float) -> float:
	if front.is_empty():
		return 2.5
	var u := clampf(y - FRONT_Y, 0.0, float(front.size() - 1))
	var i := mini(int(u), front.size() - 2)
	return lerpf(front[i], front[i + 1], u - float(i))


const LOOK := &"look"             # the sculptor's own (C++): written as a call, op_lint takes it for every script's look()


## How far back (z, the body's units) a bone reaches at a place seen from behind, `cols` by `rows` cells of 1/64 m round it; 99 where there is nothing.
func _back_of(bone: StringName, at: Vector2, cols: int, rows: int, from: float) -> float:
	var b := FigureOps.bone_index(bone)
	var j := joints[b]
	var k := scales[b] if b < scales.size() else 1.0
	var eye := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(at.x - j.x, at.y - j.y, -from - j.z))
	var seen: PackedInt32Array = sculptor.call(LOOK, b, eye, 0.25, cols, rows, from / k)
	var near := 1 << 30
	for e in seen:
		if e != 0:
			near = mini(near, e >> 8)
	return -from + float(near) * (0.4 / float(RES)) * k if near < 1 << 30 else 99.0


## How far off the drawn body is, seen from `eye` (its place in units from the joint of `on`, looking along its -z), `cols` by
## `rows` cells of `step`: the nearest of `bones` in each, row by row from the top left; 99 where there is none (GearSeat).
func depths(bones: Array[StringName], on: StringName, eye: Transform3D, step: float, cols: int, rows: int, deep: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(cols * rows)
	out.fill(99.0)
	var home := joints[FigureOps.bone_index(on)]
	for bone in bones:
		var b := FigureOps.bone_index(bone)
		var k := scales[b] if b < scales.size() else 1.0
		var seen: PackedInt32Array = sculptor.call(LOOK, b, Transform3D(eye.basis, eye.origin + home - joints[b]), step, cols, rows, deep / k)
		for i in seen.size():
			if seen[i] != 0:
				out[i] = minf(out[i], float(seen[i] >> 8) * (0.4 / float(RES)) * k)
	return out


## The outside of the body as gear lies on it (GearSeat), from its left, its right and behind: units out from the hips' joint,
## SEEN_COLS by SEEN_ROWS cells of SEEN_CELL from the top left as one sees it from there; -99 where there is nothing. Taken
## with the grids at hand, on whatever thread made them, and kept: the grids are let go.
const SEEN_CELL := 0.25
const SEEN_COLS := 80
const SEEN_ROWS := 136
const SEEN_MID_Y := 2.0
## Way out -> the bones that move there, each with what is drawn on it.
const SEEN_OVER := {
	Vector3.RIGHT: {&"hips": [&"hips", &"skirt"], &"torso": [&"torso"], &"upper_leg_l": [&"upper_leg_l"]},
	Vector3.LEFT: {&"hips": [&"hips", &"skirt"], &"torso": [&"torso"], &"upper_leg_r": [&"upper_leg_r"]},
	Vector3.FORWARD: {&"torso": [&"torso", &"cloak_low"], &"hips": [&"hips", &"skirt"], &"upper_leg_l": [&"upper_leg_l"], &"upper_leg_r": [&"upper_leg_r"]},
}
var outside := {}                     # way out -> the whole of him at rest
## Way out -> {bone: its part of that}, for what must lie on him while he moves: a byte a cell, 0 nothing, else (units + 2) * 20.
var outside_of := {}


func look_round() -> void:
	if not outside.is_empty() or not is_instance_valid(sculptor):
		return
	for out: Vector3 in SEEN_OVER:
		var view := Basis(Vector3.UP.cross(out), Vector3.UP, out)
		var all := PackedFloat32Array()
		all.resize(SEEN_COLS * SEEN_ROWS)
		all.fill(-99.0)
		var each := {}
		for moves: StringName in SEEN_OVER[out]:
			var bones: Array[StringName] = []
			bones.assign(SEEN_OVER[out][moves])
			var z := depths(bones, &"hips", Transform3D(view, out * 16.0 + Vector3(0.0, SEEN_MID_Y, 0.0)), SEEN_CELL, SEEN_COLS, SEEN_ROWS, 20.0)
			var part := PackedByteArray()
			part.resize(z.size())
			for i in z.size():
				if z[i] < 90.0:
					var far := 16.0 - z[i]
					all[i] = maxf(all[i], far)
					part[i] = clampi(roundi((far + 2.0) * 20.0), 1, 255)
			if out == Vector3.FORWARD and moves == &"torso":
				_shoulders(part, all)
			each[moves] = part
		outside[out] = all
		outside_of[out] = each


## Seen from behind, over and beside his shoulders there is nothing of the trunk, but his arms and his neck are there: what
## is on his back does not tip in over them. The map goes on there as far out as his shoulder blades are, a little less.
func _shoulders(part: PackedByteArray, all: PackedFloat32Array) -> void:
	var arm := joints[FigureOps.bone_index(&"upper_arm_l")] - joints[FigureOps.bone_index(&"hips")]
	var row := func(y: float) -> int: return clampi(roundi((SEEN_ROWS - 1) * 0.5 - (y - SEEN_MID_Y) / SEEN_CELL), 0, SEEN_ROWS - 1)
	var sum := 0.0
	var n := 0
	for r in range(row.call(arm.y), int(row.call(arm.y - 3.0)) + 1):
		var most := 0
		for c in SEEN_COLS:
			most = maxi(most, part[r * SEEN_COLS + c])
		if most > 0:
			sum += most * 0.05 - 2.0
			n += 1
	if n == 0:
		return
	var wall := sum / n - 1.4
	var half := int((absf(arm.x) + 2.0) / SEEN_CELL)
	for r in range(row.call(arm.y + 6.0), int(row.call(arm.y - 2.0)) + 1):
		for c in range(maxi(SEEN_COLS / 2 - half, 0), mini(SEEN_COLS / 2 + half, SEEN_COLS)):
			var i: int = r * SEEN_COLS + c
			if part[i] == 0 or part[i] * 0.05 - 2.0 < wall - 1.5:
				part[i] = clampi(roundi((wall + 2.0) * 20.0), 1, 255)
				all[i] = maxf(all[i], wall)


## The skirts as FigureCloth wants them (hips' space, metres): {measures, legs (hip, knee, ankle, right then left, at rest)};
## {} for somebody without.
func cloth() -> Dictionary:
	if ops.cloth.is_empty():
		return {}
	var h := FigureOps.bone_index(&"hips")
	var p := func(x: float, y: float, z: float) -> Vector3: return (ops._at(&"hips", Vector3(x, y, z)) - joints[h]) / 16.0
	var c: Array = ops.cloth
	var out := PackedFloat32Array([(p.call(0, c[0], 0) as Vector3).y, (p.call(0, c[1], 0) as Vector3).y, (p.call(0, c[2], 0) as Vector3).y, (p.call(0, 0, -0.05) as Vector3).z])
	for i in 3:
		out.append((p.call(c[3 + i][0], 0, 0) as Vector3).x)
		out.append((p.call(0, 0, c[3 + i][1]) as Vector3).z)
	var g := float(ops.physique.get("gx", 1.0)) / 16.0
	out.append(float(c[6]) * g + 0.044)      # the leg, the cloth and a finger of air
	out.append(float(c[6]) * g + 0.032)
	var legs := PackedVector3Array()
	for sd: String in ["_r", "_l"]:
		for b: String in ["upper_leg", "lower_leg", "foot"]:
			legs.append((joints[FigureOps.bone_index(StringName(b + sd))] - joints[h]) / 16.0)
	return {measures = out, legs = legs}


## Paints the face on, for the meshes seen from afar. The near mesh has to be baked before.
func paint_far() -> void:
	if not painted:
		sculptor.call(&"add", ops.far)
		painted = true


## The swaying bones, in their parents' spaces (metres): bone index -> {on, at, tip, free, max}.
func hangs() -> Dictionary:
	var out := {}
	for with: StringName in ops.hangs:
		var e: Array = ops.hangs[with]
		var b := FigureOps.bone_index(e[0])
		var size := (scales[b] if b < scales.size() else 1.0) / 16.0
		out[FigureOps.bone_index(with)] = {on = b, at = (ops._at(e[0], e[1]) - joints[b]) * size, tip = (ops._at(e[0], e[2]) - joints[b]) * size, free = (e[3] as Vector3).normalized(), max = deg_to_rad(float(e[4]))}
	return out


## The upper arms as ShoulderJoint wants them, right then left: the middle of the round head and the elbow, on their own bones
## (metres).
func heads() -> PackedVector3Array:
	var out := PackedVector3Array()
	for up: StringName in [&"upper_arm_r", &"upper_arm_l"]:
		for p: Vector3 in ops.heads[up]:
			out.append((ops._at(up, p) - joints[FigureOps.bone_index(up)]) / 16.0)
	return out


## Turns the shared corners on (the near mesh) or off (a body seen from afar is rigid).
func sway(on: bool) -> void:
	var rows := PackedFloat32Array()
	for e: Array in (ops.sways if on else []):
		var b := FigureOps.bone_index(e[0])
		var ax: int = e[3]
		var p := func(v: Vector3) -> Vector3: return (ops._at(e[0], v) - joints[b]) * (scales[b] if b < scales.size() else 1.0) / 16.0
		var a := Vector3.ZERO
		var z := Vector3.ZERO
		a[ax] = e[4]
		z[ax] = e[5]
		var lo: Vector3 = p.call(e[7])
		var hi: Vector3 = p.call(e[8])
		var l2 := lo.min(hi)
		var h2 := lo.max(hi)
		rows.append_array(PackedFloat32Array([b, FigureOps.bone_index(e[1]), e[2], ax, (p.call(a) as Vector3)[ax], (p.call(z) as Vector3)[ax], e[6], l2.x, l2.y, l2.z, h2.x, h2.y, h2.z, float(e[9]) / 16.0]))
	sculptor.call(&"set_sways", rows)


## The resting hands laid onto their own bones: [from, to, ...] for FigureSculptor.bake.
static func folded(show := {}) -> PackedInt32Array:
	var f := PackedInt32Array()
	for k: StringName in SETS:
		var b: StringName = show.get(k, SETS[k][0])
		f.append_array([FigureOps.bone_index(b), FigureOps.bone_index(parent_of(b))])
	return f
