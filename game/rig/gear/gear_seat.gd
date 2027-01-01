class_name GearSeat
extends RefCounted
## Where a thing hangs on a person: against the body as it is drawn, whatever its build and dress (the owner, 23 December:
## "the sheathed sword and shield not connecting to the character's body"). The seats were counted from the coarse boxes the
## figure is sculpted over, so a scabbard hung a hand's width beside the hip. Here the sculpted body is looked at along the
## way out of it, the thing likewise, and it is laid where the two touch: first at the row it hangs by (the belt, the
## shoulders), leant in or out so that it lies along him, and nowhere deeper than SINK.
## All of it is in units of 1/16 m in the body's rest space; made once for a person and a thing, never in a frame.

const U := 16.0
const FINE := 0.25                 # units: a grid cell of 1/64 m; for what is as large as a board, twice that
const SINK := 0.12                 # units (7 mm) a strap or a rim presses into cloth
const NONE := -99.0
const SWAY: Array[Vector2i] = [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2)]      # cells of FigureSculpt's map
static var NOTHING := PackedFloat32Array()

## A copy of his body is what a thing is hung on before the next goes over it. (false: a planted fault, test_gear_on_back. A packed
## array is handed on, not copied: whatever ever hung under a board stayed in his sculpture for good, and all that was
## hung on him after it, and on whoever is of the same sculpture, stood off by that much, more each time.)
static var on_a_copy := true
static var _things := {}           # thing and way -> its inner side


## `lie` (metres, in the bone's space) moved along `out` and leant about the row through `at` until it touches the drawn
## body, `out` being its left, its right or its back (FigureSculpt.look_round). `under`: metres of something that lies between. `lean`, `lean_in`: most
## leaning (slope), its foot away from him and toward him.
## Unchanged for a body with no sculpture (a server, a far off box figure).
static func against(rig: VoxelRig, bone: StringName, it: Node3D, lie: Transform3D, out: Vector3, at: Vector3, under := 0.0, lean := 0.35, lean_in := 0.35, sink := SINK, between: Array = []) -> Transform3D:
	var body: PackedFloat32Array = rig.figure.sculpt.outside.get(out, NOTHING) if rig.figure != null and rig.figure.ok else NOTHING
	if body.is_empty():
		return lie
	var view := Basis(Vector3.UP.cross(out), Vector3.UP, out)                  # its x to the right of whoever looks at the seat, z out of the body
	var side := inner(it, view.inverse() * lie.basis)
	if side.is_empty():
		return lie
	var cell: float = side.cell
	var cols: int = side.cols
	var rows: int = side.rows
	var mid := view.inverse() * lie.origin * U + (side.mid as Vector3)
	var joints := rig.figure.sculpt.joints
	var from := view.inverse() * (joints[FigureOps.bone_index(bone)] - joints[FigureOps.bone_index(&"hips")])     # his hips to this bone
	if on_a_copy and not between.is_empty():
		body = body.duplicate()
	for row: Array in between:
		body = _with(body, view, row[0], row[1], from)
	var left := mid.x + from.x - (cols - 1) * 0.5 * cell
	var top := mid.y + from.y + (rows - 1) * 0.5 * cell - FigureSculpt.SEEN_MID_Y
	var thing: PackedFloat32Array = side.z
	var row_y := PackedFloat32Array()
	var need := PackedFloat32Array()
	var pivot := (view.inverse() * at * U).y
	var own := lie.origin.dot(out) * U
	var pack := maxi(ceili(rows / 24.0), 1)                      # two dozen rows tell the line well enough
	for r0 in range(0, rows, pack):
		var best := NONE
		var at_r := 0.0
		for r in range(r0, mini(r0 + pack, rows)):
			var br := roundi((FigureSculpt.SEEN_ROWS - 1) * 0.5 - (top - r * cell) / FigureSculpt.SEEN_CELL)
			if br < 0 or br >= FigureSculpt.SEEN_ROWS:
				continue
			for c in cols:
				var bc := roundi((FigureSculpt.SEEN_COLS - 1) * 0.5 + (left + c * cell) / FigureSculpt.SEEN_CELL)
				if bc < 0 or bc >= FigureSculpt.SEEN_COLS:
					continue
				var z := thing[r * cols + c]
				var d := body[br * FigureSculpt.SEEN_COLS + bc]
				if z < 90.0 and d > -90.0 and d - from.z - z - own > best:
					best = d - from.z - z - own
					at_r = r
		if best > NONE:
			row_y.append(mid.y + ((rows - 1) * 0.5 - at_r) * cell - pivot)
			need.append(best)
	if need.is_empty():
		return lie
	# Of the lines that cut nowhere into him: the nearest at the row it hangs by, and then the one that lies closest.
	var off := INF
	var slope := 0.0
	var worth := INF
	for i in need.size():
		for j in range(i, need.size()):
			var k := clampf((need[j] - need[i]) / (row_y[j] - row_y[i]), -lean, lean_in) if j != i else 0.0
			var a := NONE
			var far := 0.0
			for n in need.size():
				a = maxf(a, need[n] - k * row_y[n])
			for n in need.size():
				far += a + k * row_y[n] - need[n]
			var cost := a + 0.5 * far / need.size()
			if cost < worth:
				worth = cost
				off = a
				slope = k
	var turn := Basis(view.x, atan(slope))
	var done := Transform3D(turn, at - turn * at) * lie
	# Turned, every part of it is before another part of him: how far out it must be now.
	off = NONE
	var c := cos(atan(slope))
	var s := sin(atan(slope))
	var y0 := (view.inverse() * at * U).y
	var z0 := at.dot(out) * U
	var x0 := (FigureSculpt.SEEN_COLS - 1) * 0.5 + left / FigureSculpt.SEEN_CELL
	var step := cell / FigureSculpt.SEEN_CELL
	var high := (FigureSculpt.SEEN_ROWS - 1) * 0.5 - (y0 + from.y - FigureSculpt.SEEN_MID_Y) / FigureSculpt.SEEN_CELL
	for r in rows:
		var y := mid.y + ((rows - 1) * 0.5 - r) * cell - y0
		for col in cols:
			var z := thing[r * cols + col]
			if z > 90.0:
				continue
			z += own - z0
			var br := roundi(high - (y * c - z * s) / FigureSculpt.SEEN_CELL)
			var bc := roundi(x0 + col * step)
			if br < 0 or br >= FigureSculpt.SEEN_ROWS or bc < 0 or bc >= FigureSculpt.SEEN_COLS:
				continue
			var d := body[br * FigureSculpt.SEEN_COLS + bc]
			if d > -90.0 and out != Vector3.FORWARD:
				# He shifts his weight from leg to leg: what stands out beside it here comes under it. Half of it is allowed for.
				var beside := d
				for by: Vector2i in SWAY:
					if br + by.y >= 0 and br + by.y < FigureSculpt.SEEN_ROWS and bc + by.x >= 0 and bc + by.x < FigureSculpt.SEEN_COLS:
						beside = maxf(beside, body[(br + by.y) * FigureSculpt.SEEN_COLS + bc + by.x])
				d += minf(beside - d, 1.0) * 0.5
			if d > -90.0:
				off = maxf(off, d - from.z - z0 - (y * s + z * c))
	if off == NONE:
		return lie
	done.origin += out * ((off - sink) / U + under)
	return done


const BINS := 12
const ACROSS := 3
const STANDS := Vector2(-0.04, 0.25)  # m: nearer to him and further from him than it was laid
const LEAN := Vector2(-0.6, 0.35)     # how far (slope) the way he moves may tilt it, its foot out and its head out


## What hangs at `at` follows him as he moves: how far (m) it must stand out at its seat, and how much more for each metre
## higher, so that it lies on the hips, the trunk and the thigh as they are now. `base` is its socket as it would hang by
## itself, in `bone`'s space, `laid` the same in coarse steps (where it touches is looked for once for each). `under`: such a line that something beneath it was given already.
static func follow(rig: VoxelRig, at: Node3D, bone: StringName, out: Vector3, base: Transform3D, laid: Transform3D, sink := SINK, under := Vector2(-9.0, 0.0)) -> Vector2:
	var maps: Dictionary = rig.figure.sculpt.outside_of.get(out, {}) if rig.figure != null and rig.figure.ok else {}
	if maps.is_empty():
		return Vector2.ZERO
	var view := Basis(Vector3.UP.cross(out), Vector3.UP, out)
	var home := Transform3D(view.inverse(), Vector3.ZERO)
	var here := _bone(rig, bone)
	var seat := base.origin
	var high := PackedFloat32Array()
	var need := PackedFloat32Array()
	var into := {}                       # bone -> [the way into its map, how squarely its outside still looks out]
	for moves: StringName in maps:
		# (the map shows each bone in its own axes, at its joint)
		var x := home * Transform3D(Basis.IDENTITY, _joint(rig, moves)) * _bone(rig, moves).affine_inverse() * here
		into[moves] = [x, (x.basis * out).z]
	for it: Node3D in at.get_children():
		if it.is_queued_for_deletion():
			continue
		var feel := _feelers(rig, it, bone, out, laid, maps)
		for moves: StringName in feel:
			var way: Array = into[moves]
			if float(way[1]) < (0.9 if moves == &"hips" else 0.55):      # (a thigh drawn up, a skirt on the ground: what was outside looks elsewhere)
				continue
			for q: Vector3 in feel[moves]:
				var p := base * q
				var r: Vector3 = (way[0] as Transform3D) * p * U
				var d := _out_at(maps[moves], r)
				if d > NONE:
					high.append(p.y - seat.y)
					need.append((d - r.z - sink) / (U * float(way[1])))
		if under.x > -9.0:
			for end: Vector3 in _ends(it):
				var y := (base * end).y - seat.y
				high.append(y)
				need.append(under.x + under.y * y)
	if need.is_empty():
		return Vector2.ZERO
	# The line over all of them that stands off least (what it costs falls and then rises with its slope).
	var a := LEAN.x
	var b := LEAN.y
	for i in 9:
		var m := lerpf(a, b, 0.382)
		var n := lerpf(a, b, 0.618)
		if _cost(high, need, m) <= _cost(high, need, n):
			b = n
		else:
			a = m
	var slope := (a + b) * 0.5
	var stand := clampf(_least(high, need, slope), STANDS.x, STANDS.y)
	# Leant like that, its points are before other parts of him: once more, and as far out as they need.
	var lean := Basis(Vector3.RIGHT, -atan(slope)) if out == Vector3.FORWARD else Basis(Vector3.BACK, -signf(out.x) * atan(slope))
	var now := Transform3D(lean * base.basis, base.origin + out * stand)
	var more := NONE
	for it: Node3D in at.get_children():
		var feel: Dictionary = (it.get_meta(&"feelers", {}) as Dictionary).get([it.transform, laid, rig.figure.sculpt.get_instance_id()], {})
		for moves: StringName in feel:
			var way: Array = into[moves]
			if float(way[1]) < (0.9 if moves == &"hips" else 0.55):
				continue
			for q: Vector3 in feel[moves]:
				var r: Vector3 = (way[0] as Transform3D) * (now * q) * U
				var d := _out_at(maps[moves], r)
				if d > NONE:
					more = maxf(more, (d - r.z - sink) / (U * float(way[1])))
	if more > 0.0:
		stand = minf(stand + more, STANDS.y)
	return Vector2(stand, slope)


static func _least(high: PackedFloat32Array, need: PackedFloat32Array, slope: float) -> float:
	var a := NONE
	for i in need.size():
		a = maxf(a, need[i] - slope * high[i])
	return a


static func _cost(high: PackedFloat32Array, need: PackedFloat32Array, slope: float) -> float:
	var a := _least(high, need, slope)
	var far := 0.0
	for i in need.size():
		far += a + slope * high[i] - need[i]
	return a + 0.5 * far / need.size() + 0.01 * absf(slope)


## Where a bone is in the body's space, unscaled; and its joint from the hips' as the figure was made (m).
static func _bone(rig: VoxelRig, b: StringName) -> Transform3D:
	var x := rig._body_space(rig.bones[b] as Node3D)
	return Transform3D(x.basis.orthonormalized(), x.origin)


static func _joint(rig: VoxelRig, b: StringName) -> Vector3:
	var j := rig.figure.sculpt.joints
	return (j[FigureOps.bone_index(b)] - j[FigureOps.bone_index(&"hips")]) / U


static func _out_at(map: PackedByteArray, r: Vector3) -> float:
	var col := roundi((FigureSculpt.SEEN_COLS - 1) * 0.5 + r.x / FigureSculpt.SEEN_CELL)
	var row := roundi((FigureSculpt.SEEN_ROWS - 1) * 0.5 - (r.y - FigureSculpt.SEEN_MID_Y) / FigureSculpt.SEEN_CELL)
	if col < 0 or col >= FigureSculpt.SEEN_COLS or row < 0 or row >= FigureSculpt.SEEN_ROWS:
		return NONE
	var byte := map[row * FigureSculpt.SEEN_COLS + col]
	return byte * 0.05 - 2.0 if byte > 0 else NONE


## Where `it` is nearest to each part of him at rest, one point in each of BINS rows from its top to its foot, in its
## socket's axes: {bone: points}. Looked for once, where it was laid (`laid`: its socket then).
static func _feelers(rig: VoxelRig, it: Node3D, bone: StringName, out: Vector3, laid: Transform3D, maps: Dictionary) -> Dictionary:
	var kept: Dictionary = it.get_meta(&"feelers", {})
	var key := [it.transform, laid, rig.figure.sculpt.get_instance_id()]
	if kept.has(key):
		return kept[key]
	var view := Basis(Vector3.UP.cross(out), Vector3.UP, out)
	var side := inner(it, view.inverse() * laid.basis * it.transform.basis)
	if bone == &"torso":
		it.set_meta(&"side", side)
	var found := {}
	if not side.is_empty():
		var rows: int = side.rows
		var cols: int = side.cols
		var cell: float = side.cell
		var z: PackedFloat32Array = side.z
		var at := view.inverse() * (laid * it.transform.origin) * U + (side.mid as Vector3)
		var there := view.inverse() * _joint(rig, bone) * U
		var back := laid.affine_inverse() * Transform3D(view, Vector3.ZERO)
		for moves: StringName in maps:
			var map: PackedByteArray = maps[moves]
			var pts := PackedVector3Array()
			for bin in BINS:
				# (a few across its width: as he leans, a buckle or a pouch comes under another part of it than at rest)
				var best := PackedFloat32Array()
				var where := PackedVector3Array()
				best.resize(ACROSS)
				best.fill(NONE)
				where.resize(ACROSS)
				var from := cols
				var to := -1
				for r in range(bin * rows / BINS, (bin + 1) * rows / BINS):
					for col in cols:
						if z[r * cols + col] < 90.0:
							from = mini(from, col)
							to = maxi(to, col)
				for r in range(bin * rows / BINS, (bin + 1) * rows / BINS):
					var y := at.y + ((rows - 1) * 0.5 - r) * cell
					for col in range(from, to + 1):
						var deep := z[r * cols + col]
						if deep > 90.0:
							continue
						var q := Vector3(at.x + (col - (cols - 1) * 0.5) * cell, y, at.z + deep - (side.mid as Vector3).z)
						var d := _out_at(map, q + there)
						var part := (col - from) * ACROSS / (to + 1 - from)
						if d > NONE and d - q.z - there.z > best[part]:
							best[part] = d - q.z - there.z
							where[part] = q
				for part in ACROSS:
					if best[part] > NONE:
						pts.append(back * (where[part] / U))
				if String(moves).begins_with("upper_leg"):          # a thigh comes up to where it was not at rest
					var r := (2 * bin + 1) * rows / (2 * BINS)
					var there_in := NONE
					for col in cols:
						if z[r * cols + col] < 90.0 and (there_in == NONE or z[r * cols + col] < z[r * cols + int(there_in)]):
							there_in = col
					if there_in > NONE:
						pts.append(back * (Vector3(at.x + (there_in - (cols - 1) * 0.5) * cell, at.y + ((rows - 1) * 0.5 - r) * cell, at.z + z[r * cols + int(there_in)]) / U))
			found[moves] = pts
	if kept.size() > 11:
		kept.clear()
	kept[key] = found
	it.set_meta(&"feelers", kept)
	return found


## How far (m) a ball of `r` about `p` (in the trunk's space) is into what hangs at `at` on his back: past its inner side,
## where there is something of it. 0 or less: clear of it.
static func into(at: Node3D, p: Vector3, r: float) -> float:
	var most := 0.0
	var view := Basis(Vector3.UP.cross(Vector3.FORWARD), Vector3.UP, Vector3.FORWARD)
	var turned: Basis = at.get_meta(&"turned", Basis.IDENTITY)
	var q := view.inverse() * turned * (at.transform.affine_inverse() * p) * U
	for it: Node3D in at.get_children():
		var side: Dictionary = it.get_meta(&"side", {})
		if side.is_empty() or it.is_queued_for_deletion():
			continue
		var o := view.inverse() * turned * it.transform.origin * U + (side.mid as Vector3)
		var cell: float = side.cell
		var cols: int = side.cols
		var rows: int = side.rows
		for by: Vector2 in ROUND:
			var col := roundi((cols - 1) * 0.5 + (q.x - o.x + by.x * r * U) / cell)
			var row := roundi((rows - 1) * 0.5 - (q.y - o.y + by.y * r * U) / cell)
			if col < 0 or col >= cols or row < 0 or row >= rows:
				continue
			var z: float = (side.z as PackedFloat32Array)[row * cols + col]
			if z < 90.0:
				most = maxf(most, (q.z - o.z - z) / U + r * (1.0 if by == Vector2.ZERO else 0.4))
	return most


const ROUND: Array[Vector2] = [Vector2.ZERO, Vector2(0.9, 0), Vector2(-0.9, 0), Vector2(0, 0.9), Vector2(0, -0.9)]


static func _ends(it: Node3D) -> PackedVector3Array:
	if not it.has_meta(&"ends") or it.get_meta(&"ends_as") != it.transform:
		var box := ArmsWorn._box(it)
		var c := box.get_center()
		if ArmsWorn.lies_flat(it):
			it.set_meta(&"ends", PackedVector3Array([it.transform * Vector3(c.x, c.y, box.position.z), it.transform * Vector3(c.x, c.y, box.end.z)]))
		else:
			it.set_meta(&"ends", PackedVector3Array([it.transform * Vector3(c.x, box.position.y, c.z), it.transform * Vector3(c.x, box.end.y, c.z)]))
		it.set_meta(&"ends_as", it.transform)
	return it.get_meta(&"ends")


## The body with `it` (lying at `on` in the bone's space) hung on it already: what goes over both lies on whichever is further out.
static func _with(body: PackedFloat32Array, view: Basis, it: Node3D, on: Transform3D, from: Vector3) -> PackedFloat32Array:
	var other := view * Basis(Vector3.UP, PI)
	var side := inner(it, other.inverse() * on.basis)
	if side.is_empty():
		return body
	var at := other.inverse() * on.origin * U
	var mid: Vector3 = at + (side.mid as Vector3)
	var wide := 2 if float(side.cell) > FINE else 1
	for r: int in side.rows:
		for c: int in side.cols:
			var z: float = side.z[r * int(side.cols) + c]
			if z > 90.0:
				continue
			var x := from.x - (mid.x + (c - (int(side.cols) - 1) * 0.5) * float(side.cell))
			var y := from.y + mid.y + ((int(side.rows) - 1) * 0.5 - r) * float(side.cell) - FigureSculpt.SEEN_MID_Y
			for i in wide:
				for j in wide:
					var bc := roundi((FigureSculpt.SEEN_COLS - 1) * 0.5 + x / FigureSculpt.SEEN_CELL) + i
					var br := roundi((FigureSculpt.SEEN_ROWS - 1) * 0.5 - y / FigureSculpt.SEEN_CELL) + j
					if bc >= 0 and bc < FigureSculpt.SEEN_COLS and br >= 0 and br < FigureSculpt.SEEN_ROWS:
						var k := br * FigureSculpt.SEEN_COLS + bc
						body[k] = maxf(body[k], from.z - at.z - z)
	return body


## The thing's side toward the body, seen along the way out: how far in it reaches at every cell (99: nothing there).
static func inner(it: Node3D, bas: Basis) -> Dictionary:
	var key := "%s|%s|%s|%s" % [it.get_meta(&"shield_kind", ""), it.get_meta(&"archetype", ""), GearHolds.model(it), str(bas.x.snappedf(0.01)) + str(bas.y.snappedf(0.01))]
	for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
		key += "|%d" % (m.mesh.get_instance_id() if m.mesh != null else 0)
	var also: Array = it.get_meta(&"seat_with", [])      # [mesh, where]: the sword that belongs in an empty scabbard
	if not also.is_empty():
		key += "|%d" % (also[0] as Mesh).get_instance_id()
	if _things.has(key):
		return _things[key]
	var tris := PackedVector3Array()
	var rim := -99.0                        # a board lies on its rim: the straps and the pad in its hollow give way
	if String(it.get_meta(&"shield_kind", "")) != "":
		var own := PackedVector3Array()
		for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
			if m.mesh != null and m.visible:
				var x := _within(it, m)
				for v: Vector3 in m.mesh.get_faces():
					own.append(x * v)
		var a := own[0]
		var b := own[0]
		for v in own:
			a = a.min(v)
			b = b.max(v)
		var c := (a + b) * 0.5
		var half := (b - a) * 0.5
		rim = 99.0
		for v in own:
			if absf(v.x - c.x) > half.x * 0.8 or absf(v.y - c.y) > half.y * 0.8:
				rim = minf(rim, v.z)
	for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.visible:
			continue
		if m.name == &"Frog":
			continue
		var x := _within(it, m)
		for v: Vector3 in m.mesh.get_faces():
			var p := x * v
			p.z = maxf(p.z, rim)
			tris.append(bas * p * U)
	if not also.is_empty():
		var x := Transform3D(bas, Vector3.ZERO) * (also[1] as Transform3D)
		for v: Vector3 in (also[0] as Mesh).get_faces():
			tris.append(x * v * U)
	if tris.is_empty():
		return {}
	var lo := tris[0]
	var hi := tris[0]
	for v in tris:
		lo = lo.min(v)
		hi = hi.max(v)
	var cell := FINE if maxf(hi.x - lo.x, 1.0) < 6.0 else FINE * 2.0
	var cols := maxi(ceili((hi.x - lo.x) / cell), 1)
	var rows := maxi(ceili((hi.y - lo.y) / cell), 1)
	var z := PackedFloat32Array()
	z.resize(cols * rows)
	z.fill(99.0)
	for t in range(0, tris.size(), 3):
		var a := tris[t]
		var b := tris[t + 1]
		var c := tris[t + 2]
		var n := clampi(ceili(maxf(maxf((b - a).length(), (c - a).length()), (c - b).length()) / (cell * 0.8)), 1, 200)
		for i in n + 1:
			for j in n + 1 - i:
				var p := a + (b - a) * (float(i) / n) + (c - a) * (float(j) / n)
				var n_cell := clampi(int((hi.y - p.y) / cell), 0, rows - 1) * cols + clampi(int((p.x - lo.x) / cell), 0, cols - 1)
				z[n_cell] = minf(z[n_cell], p.z)
	var out := {cell = cell, cols = cols, rows = rows, z = z, mid = Vector3((lo.x + cols * cell * 0.5), (hi.y - rows * cell * 0.5), 0.0)}
	if _things.size() > 200:
		_things.clear()
	_things[key] = out
	return out


static func _within(top: Node3D, n: Node3D) -> Transform3D:
	var x := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != top:
		if at is Node3D:
			x = (at as Node3D).transform * x
		at = at.get_parent()
	return x
