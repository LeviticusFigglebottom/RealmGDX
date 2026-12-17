class_name FigureOps
extends RefCounted
## The list of sculpting operations for one person, and the materials they are made of. FigureSculptor (native,
## gdx_figure/) runs the list. Units are figure units: 1 = 1/16 m, origin between the feet, y up, faces +z, the
## figure's right hand at -x: the rig's own frame, so one list serves any cell size.
##
## A primitive is added to a bone, cut from it, painted on it, laid over it as cloth (shell) or filled in round it.
## Options (the `o` dictionary): mode, k (how softly it melts into what is there), shade (ramp steps, + = darker),
## pat / pf / ps / pd (pattern, its frequency, its strength as shade, its strength as depth), only (paint and
## shells: only over this material), thick (shells), mat2 (the pattern's second material), rot (Vector3 radians).

enum { ELL, BOX, CONE, LOFT, TUBE, STAMP, REGION, PLATE }
enum { ADD, CUT, PAINT, SHELL, FILL }
enum { PLAIN, STRANDS, MAIL, QUILT, FOLDS, PLAID, FUR, ROWS, WOOD, STUBBLE }

## Skeleton bones after RigParts.BONES: the interchangeable faces and hands (VoxelRig shows one of each set).
const EXTRA: Array[StringName] = [
	&"eyes_open", &"eyes_half", &"eyes_shut",
	&"brow_rest", &"brow_angry", &"brow_up", &"brow_sad",
	&"mouth_rest", &"mouth_smile", &"mouth_grim", &"mouth_talk", &"mouth_shout",
	&"hand_r_grip", &"hand_r_open", &"hand_l_grip", &"hand_l_open",
]
const CELL := 0.25                 # one face cell: 1/64 m

static var _bone_index := {}

var list := PackedFloat32Array()
var _colors := PackedColorArray()
var _counts := PackedInt32Array()
var _surfaces := PackedInt32Array()
var mats := {}                     # name -> index


static func bone_index(b: StringName) -> int:
	if _bone_index.is_empty():
		var t := {}
		for i in RigParts.BONES.size():
			t[RigParts.BONES[i]] = i
		for i in EXTRA.size():
			t[EXTRA[i]] = RigParts.BONES.size() + i
		_bone_index = t
	return _bone_index.get(b, 1)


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


func materials_to(s: Object) -> void:
	s.call(&"set_materials", _colors, _counts, _surfaces)


# ---------- primitives ----------

func _head(prim: int, bone: StringName, m: int, o: Dictionary, n: int) -> void:
	list.append_array(PackedFloat32Array([prim, bone_index(bone), m, o.get("mode", ADD), o.get("k", 0.0), o.get("shade", 0.0),
		o.get("pat", PLAIN), o.get("pf", 1.0), o.get("ps", 0.0), o.get("pd", 0.0), o.get("only", -1), o.get("thick", 0.0),
		o.get("mat2", -1), n]))


func ell(bone: StringName, m: int, c: Vector3, r: Vector3, o := {}) -> void:
	_head(ELL, bone, m, o, 10)
	var e: Vector3 = o.get("rot", Vector3.ZERO)
	list.append_array(PackedFloat32Array([c.x, c.y, c.z, r.x, r.y, r.z, e.x, e.y, e.z, 0.0]))


## `r` = half sizes, `round` = corner radius.
func box(bone: StringName, m: int, c: Vector3, r: Vector3, round := 0.15, o := {}) -> void:
	_head(BOX, bone, m, o, 10)
	var e: Vector3 = o.get("rot", Vector3.ZERO)
	list.append_array(PackedFloat32Array([c.x, c.y, c.z, r.x, r.y, r.z, e.x, e.y, e.z, minf(round, minf(r.x, minf(r.y, r.z)))]))


## A limb: a rounded cone from a to b. fx / fz flatten it.
func cone(bone: StringName, m: int, a: Vector3, ra: float, b: Vector3, rb: float, o := {}) -> void:
	_head(CONE, bone, m, o, 10)
	list.append_array(PackedFloat32Array([a.x, a.y, a.z, ra, b.x, b.y, b.z, rb, o.get("fx", 1.0), o.get("fz", 1.0)]))


## A body of sections along an axis (0 = y, 1 = z, 2 = x). Each section: [t, c1, c2, r1, r2]; c / r are x, z for y,
## x, y for z, and z, y for x. `power` 2 is an ellipse, 3 and 4 square it off.
func loft(bone: StringName, m: int, axis: int, power: int, sections: Array, o := {}) -> void:
	_head(LOFT, bone, m, o, 2 + sections.size() * 5)
	list.append(axis)
	list.append(power)
	for s: Array in sections:
		list.append_array(PackedFloat32Array(s))


## A strand, strap or rope through points [x, y, z, r].
func tube(bone: StringName, m: int, pts: Array, o := {}) -> void:
	_head(TUBE, bone, m, o, 2 + pts.size() * 4)
	list.append(o.get("fx", 1.0))
	list.append(o.get("fz", 1.0))
	for p: Variant in pts:
		if p is Vector4:
			list.append_array(PackedFloat32Array([p.x, p.y, p.z, p.w]))
		else:
			list.append_array(PackedFloat32Array(p))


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
	list.append_array(PackedFloat32Array([dir, u, top, cell, cols, rows, w0, w1]))
	list.append_array(cells)


## A window in the front of a bone for plates to fill (see EXTRA). Only where the surface is one of `own` (materials
## of the face): hair or a hat in front keeps the window shut there.
func region(bone: StringName, id: int, u: float, top: float, cols: int, rows: int, depth: int, w0: float, own: Array) -> void:
	_head(REGION, bone, 0, {}, 8 + own.size())
	list.append_array(PackedFloat32Array([id, u, top, CELL, cols, rows, depth, w0]))
	list.append_array(PackedFloat32Array(own))


func plate(bone: StringName, id: int, cells: PackedFloat32Array) -> void:
	_head(PLATE, bone, 0, {}, 1 + cells.size())
	list.append(id)
	list.append_array(cells)
