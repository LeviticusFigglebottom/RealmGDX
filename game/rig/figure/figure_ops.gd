class_name FigureOps
extends RefCounted
## The list of sculpting operations for one person, and the materials they are made of. FigureSculptor (native,
## gdx_figure/) runs the list. Units are figure units: 1 = 1/16 m, origin between the feet, y up, faces +z, the
## figure's right hand at -x: the rig's own frame, so one list serves any cell size.
##
## A primitive is added to a bone, cut from it, painted on it, laid over it as cloth (shell) or filled in round it.
## Options (the `o` dictionary): mode, k (how softly it melts into what is there), shade (ramp steps, + = darker),
## pat / pf / ps / pd (pattern, its frequency, its strength as shade, its strength as depth), only (paint and
## shells: only over this material; a fill with it closes the steps under an overhang of it), thick (shells), mat2 (the
## pattern's second material), rot (Vector3 radians).

enum { ELL, BOX, CONE, LOFT, TUBE, STAMP, REGION, PLATE }
enum { ADD, CUT, PAINT, SHELL, FILL }
enum { PLAIN, STRANDS, MAIL, QUILT, FOLDS, PLAID, FUR, ROWS, WOOD, STUBBLE, PLEATS, HAIR, ZIGZAG, STRIPES, CHECK, DIAMOND, SCALES, DOTS, SPECKS }

## Skeleton bones after RigParts.BONES: what moves in a face (FaceMesh, FacePlay), the interchangeable hands (VoxelRig shows
## one of each set), and what sways (SWAY).
const EXTRA: Array[StringName] = [
	&"iris_r", &"iris_l", &"lid_r", &"lid_l", &"low_r", &"low_l", &"brow_r", &"brow_l", &"lip_up", &"lip_low", &"mouth_r", &"mouth_l",
	&"hand_r_open", &"hand_r_grip", &"hand_r_haft", &"hand_r_thin", &"hand_r_bow", &"hand_r_draw", &"hand_r_cast",
	&"hand_l_open", &"hand_l_grip", &"hand_l_haft", &"hand_l_thin", &"hand_l_bow", &"hand_l_draw", &"hand_l_cast",
	&"hand_r_grip_thrust", &"hand_r_haft_thrust",       # the weapon hand in a thrust (HandMesh.SHAPES, right hand only)
	&"hair_back", &"hair_r", &"hair_l", &"beard_tip", &"cloak_low",       # VoxelRig._sway_step
	&"skirt",                                                            # carved on: the cloth round the legs, in the hips' space
	&"panel_0a", &"panel_1a", &"panel_2a", &"panel_3a", &"panel_4a", &"panel_5a", &"panel_6a", &"panel_7a",      # and what it hangs on (FigureCloth)
	&"panel_0b", &"panel_1b", &"panel_2b", &"panel_3b", &"panel_4b", &"panel_5b", &"panel_6b", &"panel_7b",
	&"worn_tool", &"worn_hammer",                                        # on the back, at the belt: gone while the hand has the tool (VoxelRig._worn_step)
	&"cloak_hem",                                                        # ... and its last (VoxelRig._cloak_chain, _cloak_afloat)
	&"hand_r_flat", &"hand_l_flat",                                      # laid on a table or a thigh (SeatedArms)
	&"cloak_mid",                                                        # the cloak's middle link (VoxelRig._cloak_chain)
	&"panel_0c", &"panel_1c", &"panel_2c", &"panel_3c", &"panel_4c", &"panel_5c", &"panel_6c", &"panel_7c",      # the skirts' third folds (FigureCloth)
]
const FACE_BONES := 12             # the first of them
const CELL := 0.25                 # one face cell: 1/64 m

static var _bone_index := _bones()      # made with the script, before any worker can ask

var list := PackedFloat32Array()
var far := PackedFloat32Array()    # more of it for the far meshes only: the face, painted on (FaceMesh draws the near one)
var cloth: Array = []              # the skirts' measures on the board (FigureBody.skirt): waist, knee and hem heights, [half width, depth] at the three, a leg's radius, the second fold's height and half width, depth
var heads := {}                    # upper arm -> [the middle of its round head, its elbow], on the board (FigureBody, ShoulderJoint)
var hangs := {}                    # swaying bone -> [its parent, where it hangs from, where it ends, which way it is free (the other is the body), degrees]
var sways: Array = []              # corners shared with a second bone: [bone, second, material, axis, from, to, most, lo, hi, fade], on the board
var _colors := PackedColorArray()
var _counts := PackedInt32Array()
var _surfaces := PackedInt32Array()
var mats := {}                     # name -> index
var physique := {}                 # RigPhysique's numbers: recipes are written on the board and laid onto the body here
var _arm := {}                     # bone -> kind of part (see _kind)


static func bone_index(b: StringName) -> int:
	return _bone_index.get(b, 1)


static func _bones() -> Dictionary:
	var t := {}
	for i in RigParts.BONES.size():
		t[RigParts.BONES[i]] = i
	for i in EXTRA.size():
		t[EXTRA[i]] = RigParts.BONES.size() + i
	return t


static func bone_count() -> int:
	return RigParts.BONES.size() + EXTRA.size()


# ---------- materials ----------

## A material: sRGB shades, lit to dark; index 1 is the working tone. `glow` = lit from within.
func mat(name: StringName, ramp: Array, surface := VoxelPalette.Surface.CLOTH, glow := false) -> int:
	if mats.has(name):
		return mats[name]
	var i := _counts.size()
	for c: Variant in ramp:
		_colors.append((c as Color if c is Color else Color(String(c))).srgb_to_linear())
	_counts.append(ramp.size())
	_surfaces.append(surface + (256 if glow else 0))
	mats[name] = i
	return i


## A palette group as a material. One- and two-shade groups are filled out to a ramp, so form shade has room.
func mat_group(pal: VoxelPalette, group: StringName, as_name := &"") -> int:
	var key: StringName = as_name if as_name != &"" else group
	if mats.has(key):
		return mats[key]
	var ids: Array = pal.groups.get(group, [])
	if ids.is_empty():
		return mat(key, [Color("#6a6258"), Color("#544d44"), Color("#3c3730")])
	var ramp: Array = []
	for id: int in ids:
		ramp.append(pal.color_of(id))
	return mat(key, full_ramp(ramp), pal.surface_of(int(ids[0])))


static func full_ramp(src: Array) -> Array:
	var r: Array = []
	for c: Variant in src:
		r.append(c as Color if c is Color else Color(String(c)))
	if r.size() > 1 and (r[0] as Color).get_luminance() < (r[-1] as Color).get_luminance():
		r.reverse()
	if r.size() == 1:
		r = [(r[0] as Color).lightened(0.12), r[0], (r[0] as Color).darkened(0.25)]
	elif r.size() == 2:
		r = [r[0], (r[0] as Color).lerp(r[1], 0.6), (r[1] as Color).darkened(0.12)]
	if r.size() == 3:
		r.append((r[2] as Color).darkened(0.28))
	return r


## A material's shades (linear, lit to dark).
func ramp_of(i: int) -> Array:
	var at := 0
	for k in i:
		at += _counts[k]
	return Array(_colors.slice(at, at + _counts[i]))


func materials_to(s: Object) -> void:
	s.call(&"set_materials", _colors, _counts, _surfaces)


# ---------- from the board to the body ----------

enum { TRUNK, ARM, HANDS, FACE, FOOT }


func _kind(bone: StringName) -> int:
	if _arm.has(bone):
		return _arm[bone]
	var t := String(bone)
	var k := TRUNK
	if t.begins_with("hand"):
		k = HANDS
	elif t.contains("arm_"):
		k = ARM
	elif t.begins_with("foot"):
		k = FOOT
	elif t == "head":
		k = FACE
	_arm[bone] = k
	return k


func _at(bone: StringName, p: Vector3) -> Vector3:
	if physique.is_empty():
		return p
	var q := physique
	var which: int = _kind(bone)
	if which == FACE:
		return Vector3(p.x, p.y - float(q.neck[0]) + float(q.neck[1]), p.z)
	elif which == HANDS:
		var side := signf(p.x)
		return Vector3(p.x - side * float(q.half) + side * float(q.half_n), p.y - float(q.wrist[0]) + float(q.wrist[1]), p.z - float(q.arm_z[0]) + float(q.arm_z[1]))
	elif which == ARM:
		var side := signf(p.x)
		return Vector3(side * float(q.half_n) + (p.x - side * float(q.half)) * float(q.arm), RigPhysique.along(q.arms, p.y), float(q.arm_z[1]) + (p.z - float(q.arm_z[0])) * float(q.arm))
	elif which == FOOT:
		return Vector3(p.x * float(q.gx), RigPhysique.along(q.ys, p.y), p.z * (q.foot as Vector3).z)
	return Vector3(p.x * float(q.gx), RigPhysique.along(q.ys, p.y), p.z * float(q.gz))


## How a size at height y (reaching `half` up and down) scales on that bone. `free` keeps round things round.
func _by(bone: StringName, y: float, half: float, free := false) -> Vector3:
	if physique.is_empty():
		return Vector3.ONE
	var q := physique
	var kind := _kind(bone)
	if kind == FACE or kind == HANDS:
		return Vector3.ONE
	var knots: Array = q.arms if kind == ARM else q.ys
	half = maxf(half, 0.05)
	var sy := (RigPhysique.along(knots, y + half) - RigPhysique.along(knots, y - half)) / (2.0 * half)
	if kind == ARM:
		return Vector3(q.arm, clampf(sy, 0.8, 1.5) if free else sy, q.arm)
	var gz: float = (q.foot as Vector3).z if kind == FOOT else q.gz
	return Vector3(q.gx, clampf(sy, 0.75, 1.5) if free else sy, gz)


# ---------- primitives ----------

func _head(prim: int, bone: StringName, m: int, o: Dictionary, n: int) -> void:
	list.append_array(PackedFloat32Array([prim, bone_index(bone), m, o.get("mode", ADD), o.get("k", 0.0), o.get("shade", 0.0),
		o.get("pat", PLAIN), o.get("pf", 1.0), o.get("ps", 0.0), o.get("pd", 0.0), o.get("only", -1), o.get("thick", 0.0),
		o.get("mat2", -1), n]))


func ell(bone: StringName, m: int, c: Vector3, r: Vector3, o := {}) -> void:
	_head(ELL, bone, m, o, 10)
	var e: Vector3 = o.get("rot", Vector3.ZERO)
	r *= _by(bone, c.y, r.y, true)
	c = _at(bone, c)
	list.append_array(PackedFloat32Array([c.x, c.y, c.z, r.x, r.y, r.z, e.x, e.y, e.z, 0.0]))


## `r` = half sizes, `round` = corner radius.
func box(bone: StringName, m: int, c: Vector3, r: Vector3, round := 0.15, o := {}) -> void:
	_head(BOX, bone, m, o, 10)
	var e: Vector3 = o.get("rot", Vector3.ZERO)
	var by := _by(bone, c.y, r.y)
	if not physique.is_empty() and _kind(bone) != FACE and _kind(bone) != HANDS:
		var lo := _at(bone, Vector3(c.x, c.y - r.y, c.z)).y
		c = Vector3(_at(bone, c).x, lo + r.y * by.y, _at(bone, c).z)
	else:
		c = _at(bone, c)
	r = (r * by).max(Vector3.ONE * minf(0.07, minf(r.x, minf(r.y, r.z))))
	list.append_array(PackedFloat32Array([c.x, c.y, c.z, r.x, r.y, r.z, e.x, e.y, e.z, minf(round, minf(r.x, minf(r.y, r.z)))]))


## A limb: a rounded cone from a to b. fx / fz flatten it.
func cone(bone: StringName, m: int, a: Vector3, ra: float, b: Vector3, rb: float, o := {}) -> void:
	_head(CONE, bone, m, o, 10)
	var g := _by(bone, a.y, 0.1)
	a = _at(bone, a)
	b = _at(bone, b)
	list.append_array(PackedFloat32Array([a.x, a.y, a.z, ra * g.x, b.x, b.y, b.z, rb * g.x, o.get("fx", 1.0), float(o.get("fz", 1.0)) * g.z / g.x]))


## A body of sections along an axis (0 = y, 1 = z, 2 = x). Each section: [t, c1, c2, r1, r2]; c / r are x, z for y,
## x, y for z, and z, y for x. `power` 2 is an ellipse, 3 and 4 square it off; 8 is an
## eight-sided plate and 9 one with a keel: flat faces, straight from section to section, for armour.
func loft(bone: StringName, m: int, axis: int, power: int, sections: Array, o := {}) -> void:
	_head(LOFT, bone, m, o, 2 + sections.size() * 5)
	list.append(axis)
	list.append(power)
	for s: Array in sections:
		var at: Vector3
		var r: Vector3
		match axis:
			0:
				at = _at(bone, Vector3(s[1], s[0], s[2]))
				r = _by(bone, s[0], 0.1)
				list.append_array(PackedFloat32Array([at.y, at.x, at.z, float(s[3]) * r.x, float(s[4]) * r.z]))
			1:
				at = _at(bone, Vector3(s[1], s[2], s[0]))
				r = _by(bone, s[2], s[4])
				list.append_array(PackedFloat32Array([at.z, at.x, at.y, float(s[3]) * r.x, float(s[4]) * r.y]))
			_:
				at = _at(bone, Vector3(s[0], s[2], s[1]))
				r = _by(bone, s[2], s[4])
				list.append_array(PackedFloat32Array([at.x, at.z, at.y, float(s[3]) * r.z, float(s[4]) * r.y]))


## A strand, strap or rope through points [x, y, z, r].
func tube(bone: StringName, m: int, pts: Array, o := {}) -> void:
	_head(TUBE, bone, m, o, 2 + pts.size() * 4)
	list.append(o.get("fx", 1.0))
	list.append(o.get("fz", 1.0))
	for p: Variant in pts:
		var at := _at(bone, Vector3(p[0], p[1], p[2]))
		var r := float(p[3]) * _by(bone, p[1], 0.1).x
		list.append_array(PackedFloat32Array([at.x, at.y, at.z, maxf(r, minf(0.13, float(p[3])))]))


## Hangs part of a bone's mesh on a second one: what lies past `from` along `axis` follows it, wholly (`most`) at `to`,
## inside the box lo..hi. All on the board, like the recipes.
func sway(bone: StringName, with: StringName, m: int, axis: int, from: float, to: float, most: float, lo := Vector3(-99, -99, -99), hi := Vector3(99, 99, 99), fade := 0.0) -> void:
	sways.append([bone, with, m, axis, from, to, most, lo, hi, fade])


## A swaying bone hangs from `at` down to `tip` (board, on `bone`); it swings `deg` at most and hardly at all against `free`.
func hang(with: StringName, bone: StringName, at: Vector3, tip: Vector3, free: Vector3, deg := 32.0) -> void:
	hangs[with] = [bone, at, tip, free, deg]


# ---------- pixel art on a surface ----------

## One cell of a stamp or plate: material, shade, height (-1 carved, 0 flush, 1 proud).
static func code(m: int, shade := 0.0, h := 0) -> float:
	return float(1 + m + 256 * (clampi(roundi(shade * 16.0), -120, 120) + 128) + 65536 * (h + 1))


## Rows of text to codes: every character is a key of `key`; anything else leaves the cell alone.
static func codes(rows: Array, key: Dictionary, mirror := false) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for row: String in rows:
		var n := row.length()
		for i in n:
			out.append(float(key.get(row[n - 1 - i] if mirror else row[i], 0.0)))
	return out


## Presses pixel art onto the outermost surface. dir: 0 front (+z), 1 back, 2 left side (+x), 3 right side (-x).
## `u` = left edge (x, or z for the sides), `top` = upper edge, w0..w1 = the depth range looked at.
func stamp(bone: StringName, dir: int, u: float, top: float, cols: int, rows: int, cells: PackedFloat32Array, w0 := -99.0, w1 := 99.0, cell := CELL) -> void:
	_head(STAMP, bone, 0, {}, 8 + cells.size())
	if not physique.is_empty():
		var sideways := dir >= 2
		var a := _at(bone, Vector3(0.0 if sideways else u, top, u if sideways else 0.0))
		var g := _by(bone, top, 0.1)
		u = a.z if sideways else a.x
		top = a.y
		var deep := g.x if sideways else g.z
		w0 *= deep
		w1 *= deep
		cell *= g.z if sideways else g.x
	list.append_array(PackedFloat32Array([dir, u, top, cell, cols, rows, w0, w1]))
	list.append_array(cells)


## A window in the front of a bone for plates to fill (see EXTRA). Only where the surface is one of `own` (materials
## of the face): hair or a hat in front keeps the window shut there.
func region(bone: StringName, id: int, u: float, top: float, cols: int, rows: int, depth: int, w0: float, own: Array) -> void:
	_head(REGION, bone, 0, {}, 8 + own.size())
	top = _at(bone, Vector3(0, top, 0)).y
	list.append_array(PackedFloat32Array([id, u, top, CELL, cols, rows, depth, w0]))
	list.append_array(PackedFloat32Array(own))


func plate(bone: StringName, id: int, cells: PackedFloat32Array) -> void:
	_head(PLATE, bone, 0, {}, 1 + cells.size())
	list.append(id)
	list.append_array(cells)
