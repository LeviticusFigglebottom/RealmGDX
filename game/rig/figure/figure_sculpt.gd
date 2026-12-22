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


static func available() -> bool:
	return ClassDB.class_exists(&"FigureSculptor")


static func parent_of(extra: StringName) -> StringName:
	var t := String(extra)
	if t.begins_with("hand_r"):
		return &"hand_r"
	if t.begins_with("hand_l"):
		return &"hand_l"
	if t == "cloak_low":
		return &"torso"
	if t == "skirt" or t.begins_with("panel_"):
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
	var gear := FigureGear.new(ops, spec, body, head)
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
	var c := cloth()
	if not c.is_empty():
		sculptor.call(&"set_skirt", FigureOps.bone_index(&"skirt"), FigureOps.bone_index(&"panel_0a"), c.measures[0], c.measures[1], c.measures[3])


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
