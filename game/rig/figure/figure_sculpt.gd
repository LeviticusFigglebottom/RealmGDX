class_name FigureSculpt
extends RefCounted
## One person, sculpted: from a rig description to mesh arrays at any distance. Pure data work (no nodes, no
## rendering calls), so worker threads run it; FigureSkin turns the arrays into what is drawn.

const RES := 4                     # cells per 1/16 m: 1/64 m, the size people are sculpted at
const RELAX := 1                   # the painted cells lie on drawn-out curves, not on stairs (0: plain cubes)
const FAR := 2                     # the coarser mesh: every cell this many fine ones wide
## Groups of EXTRA bones of which one shows at a time; the first is the resting one (folded into the far mesh).
const SETS := {
	&"eyes": [&"eyes_open", &"eyes_half", &"eyes_shut"],
	&"brow": [&"brow_rest", &"brow_angry", &"brow_up", &"brow_sad"],
	&"mouth": [&"mouth_rest", &"mouth_smile", &"mouth_grim", &"mouth_talk", &"mouth_shout"],
	&"hand_r": [&"hand_r_open", &"hand_r_grip"],
	&"hand_l": [&"hand_l_open", &"hand_l_grip"],
}

var ops := FigureOps.new()
var spec := {}
var joints := PackedVector3Array()      # every bone's joint, the extras' at their parents'
var sculptor: RefCounted


static func available() -> bool:
	return ClassDB.class_exists(&"FigureSculptor")


static func parent_of(extra: StringName) -> StringName:
	var t := String(extra)
	if t.begins_with("hand_r"):
		return &"hand_r"
	if t.begins_with("hand_l"):
		return &"hand_l"
	return &"head"


## Writes the operation list for a description; false when this figure is not one the sculptor draws.
func plan(rd: Dictionary) -> bool:
	spec = FigureSpec.from_desc(rd, ops)
	if spec.is_empty():
		return false
	var j: Dictionary = spec.joints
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
	gear.extras()
	head.features()
	gear.face_items()
	return true


func sculpt(res := RES) -> void:
	sculptor = ClassDB.instantiate(&"FigureSculptor")
	ops.materials_to(sculptor)
	sculptor.call(&"set_joints", joints)
	sculptor.call(&"sculpt", ops.list, res)
	sculptor.call(&"set_relax", RELAX)


## The resting face and the given hands laid onto their own bones: [from, to, ...] for FigureSculptor.bake.
static func folded(grip_r := false, grip_l := false, face := {}) -> PackedInt32Array:
	var f := PackedInt32Array()
	for k: StringName in SETS:
		var b: StringName = face.get(k, SETS[k][0])
		if k == &"hand_r" and grip_r:
			b = &"hand_r_grip"
		elif k == &"hand_l" and grip_l:
			b = &"hand_l_grip"
		f.append_array([FigureOps.bone_index(b), FigureOps.bone_index(parent_of(b))])
	return f
