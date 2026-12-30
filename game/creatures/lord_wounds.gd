extends RefCounted
## Where a blade has opened a great body (the lords; the lead's word of 29 December: few large wounds where the blade went, running down,
## the hide between them clean). A blow gives a point in the hall; `find` looks from there along the blow into the body as it stands in
## that moment and gives the place on the body at rest, where the shader paints it (creature_body.gdshaderinc, wound0..5), so it rides
## on the limb it was struck on. Six at most: a further blow opens the nearest one wider.
## Presentation only: no rule reads it, nothing of it is saved.

const MOST := 6
const R_MIN := 0.15                    # half the length of a cut, metres
const R_MAX := 0.42
const RUNS_S := 1.6                    # so long the blood takes to run down from it
const REACH := 3.0
const HELD := ["drum"]                 # bones of what he carries: stone does not bleed
const SLOT := [&"wound0", &"wound1", &"wound2", &"wound3", &"wound4", &"wound5"]
const SLOT_WAY := [&"wound0_way", &"wound1_way", &"wound2_way", &"wound3_way", &"wound4_way", &"wound5_way"]

static var _tris: Dictionary = {}      # model key -> {bone: {tris: PackedVector3Array, mid: Vector3, r: float}}
static var _clips: Dictionary = {}     # model key -> Image


static func _of(model: CreatureModel) -> Dictionary:
	if _tris.has(model.key):
		return _tris[model.key]
	var held: Array = []
	var names := CreatureMotion.new(model.spec).names      # as the shader counts them: the file names only one of a pair
	for i in names.size():
		if HELD.has(names[i]):
			held.append(i)
	var v: PackedVector3Array = model.arrays[Mesh.ARRAY_VERTEX]
	var u: PackedVector2Array = model.arrays[Mesh.ARRAY_TEX_UV2]
	var ix: Variant = model.arrays[Mesh.ARRAY_INDEX]
	var order: PackedInt32Array = ix if ix is PackedInt32Array and not (ix as PackedInt32Array).is_empty() else PackedInt32Array(range(v.size()))
	var out := {}
	var by := {}                       # bone -> Array of its corners (a packed array in a dictionary would be a copy when written to)
	for t in range(0, order.size() - 2, 3):
		var b := int(u[order[t]].x + 0.5)
		if held.has(b):
			continue
		var corners: Array = by.get_or_add(b, [])
		for k in 3:
			corners.append(v[order[t + k]])
	for b: int in by:
		out[b] = {tris = PackedVector3Array(by[b]), mid = Vector3.ZERO, r = 0.0}
		var box := AABB((out[b].tris as PackedVector3Array)[0], Vector3.ZERO)
		for p in out[b].tris as PackedVector3Array:
			box = box.expand(p)
		out[b].mid = box.get_center()
		out[b].r = box.size.length() * 0.5
	_tris[model.key] = out
	_clips[model.key] = model.clip_image()
	return out


## Bone `b` in `clip` at `phase`, as the shader has it.
static func bone(model: CreatureModel, b: int, clip: int, phase: float) -> Transform3D:
	var im: Image = _clips[model.key]
	var n := CreatureLibrary.SAMPLES
	var loops := (model.clip_loop >> clip) & 1 == 1
	var f := fposmod(phase, 1.0) * n if loops else clampf(phase, 0.0, 1.0) * (n - 1)
	var i := mini(int(f), n - 1)
	var j := (i + 1) % n if loops else mini(i + 1, n - 1)
	var rows: Array[Vector4] = []
	for k in 3:
		var a := im.get_pixel(b * 3 + k, clip * n + i).lerp(im.get_pixel(b * 3 + k, clip * n + j), f - floorf(f))
		rows.append(Vector4(a.r, a.g, a.b, a.a))
	return Transform3D(Vector3(rows[0].x, rows[1].x, rows[2].x), Vector3(rows[0].y, rows[1].y, rows[2].y), Vector3(rows[0].z, rows[1].z, rows[2].z), Vector3(rows[0].w, rows[1].w, rows[2].w))


## The place on the body at rest that a blow meets: {at, bone, n} or {}. `body`: where he stands (his own frame to the hall's); `at` the
## point struck, `dir` the way the blow goes.
static func find(model: CreatureModel, body: Transform3D, clip: int, phase: float, at: Vector3, dir: Vector3) -> Dictionary:
	var inv := body.affine_inverse()
	var p := inv * at
	var d := (inv.basis * dir).normalized()
	var parts := _of(model)
	var best := {}
	var near := INF
	for tries in 2:
		var from := p - d * REACH
		for b: int in parts:
			var part: Dictionary = parts[b]
			var to_rest := bone(model, b, clip, phase).affine_inverse()
			var a0 := to_rest * from
			var way := (to_rest * (from + d * REACH * 2.0)) - a0
			var c := (part.mid as Vector3) - a0
			if (c - way * clampf(c.dot(way) / way.length_squared(), 0.0, 1.0)).length() > float(part.r):
				continue
			var tris: PackedVector3Array = part.tris
			for t in range(0, tris.size(), 3):
				var hit: Variant = Geometry3D.segment_intersects_triangle(a0, a0 + way, tris[t], tris[t + 1], tris[t + 2])
				if hit is Vector3 and a0.distance_to(hit) < near:
					near = a0.distance_to(hit)
					best = {at = hit, bone = b, n = (tris[t + 2] - tris[t]).cross(tris[t + 1] - tris[t]).normalized(), way = way.normalized()}
		if not best.is_empty() or parts.is_empty():
			break
		# past him: what of him is nearest to it
		var m := Vector3.ZERO
		var close := INF
		for b: int in parts:
			var c2 := bone(model, b, clip, phase) * (parts[b].mid as Vector3)
			if c2.distance_to(p) - float(parts[b].r) < close:
				close = c2.distance_to(p) - float(parts[b].r)
				m = c2
		d = (m - p).normalized() if m.distance_to(p) > 0.01 else d
	if best.is_empty():                # between his parts both times: the hide nearest to the blade
		for b: int in parts:
			var pose := bone(model, b, clip, phase)
			var tris: PackedVector3Array = parts[b].tris
			for t in range(0, tris.size(), 3):
				var c3 := (tris[t] + tris[t + 1] + tris[t + 2]) / 3.0
				var gap := (pose * c3).distance_to(p)
				if gap < near:
					near = gap
					best = {at = c3, bone = b, n = (tris[t + 2] - tris[t]).cross(tris[t + 1] - tris[t]).normalized(), way = (pose.affine_inverse().basis * d).normalized()}
	if not best.is_empty() and (best.n as Vector3).dot(best.way) > 0.0:
		best.n = -(best.n as Vector3)
	return best


## One more blow on record `rec`: `share` of his health, `swing` the way the edge went.
static func cut(rec: Dictionary, model: CreatureModel, body: Transform3D, at: Vector3, dir: Vector3, swing: Vector3, share: float, now: float) -> void:
	var play := rec.get("play") as CreatureCrowd.Play
	if play == null:
		return
	var hit := find(model, body, play.clip, play.phase, at, dir)
	if hit.is_empty():
		return
	var cuts: Array = rec.get_or_add("cuts", [])
	var r := clampf(0.13 + share * 1.7, R_MIN, R_MAX)
	var close: Dictionary = {}
	for c: Dictionary in cuts:
		if close.is_empty() or (c.at as Vector3).distance_to(hit.at) < (close.at as Vector3).distance_to(hit.at):
			close = c
	if not close.is_empty() and (cuts.size() >= MOST or (close.at as Vector3).distance_to(hit.at) < float(close.r) * 0.6):
		close.r = minf(R_MAX, float(close.r) + r * 0.3)
		return
	# along the swing where it lies in the hide; never straight up and down, or nothing could run from it
	var n: Vector3 = hit.n
	var edge := (body.basis.inverse() * swing)
	edge -= n * edge.dot(n)
	var level := Vector3.UP.cross(n)
	level = level.normalized() if level.length_squared() > 0.01 else Vector3.RIGHT
	var slope := clampf(edge.normalized().y if edge.length_squared() > 0.01 else 0.0, -0.75, 0.75)
	if absf(slope) < 0.2:
		slope = 0.45 if cuts.size() % 2 == 0 else -0.35
	var way := (level * sqrt(1.0 - slope * slope) + n.cross(level).normalized() * slope).normalized()
	cuts.append({at = hit.at, r = r, way = way, from = now, bone = hit.bone})


## Tells `node` (his crowd: he is alone in it) what of `rec` is to be seen. Returns how many wounds it shows.
static func show_on(node: GeometryInstance3D, rec: Dictionary, now: float) -> int:
	var cuts: Array = rec.get("cuts", [])
	var had := int(node.get_meta(&"wounds", 0))
	if cuts.is_empty() and had == 0:
		return 0
	for i in MOST:
		if i < cuts.size():
			var c: Dictionary = cuts[i]
			node.set_instance_shader_parameter(SLOT[i], Vector4(c.at.x, c.at.y, c.at.z, float(c.r)))
			node.set_instance_shader_parameter(SLOT_WAY[i], Vector4(c.way.x, c.way.y, c.way.z, clampf((now - float(c.from)) / RUNS_S, 0.02, 1.0)))
		elif i < had:
			node.set_instance_shader_parameter(SLOT[i], Vector4.ZERO)
	node.set_meta(&"wounds", cuts.size())
	return cuts.size()
