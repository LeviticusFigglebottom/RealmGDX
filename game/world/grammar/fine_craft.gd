extends RefCounted
## Joiner's, mason's and cooper's work finer than a voxel: boards with worked edges and grain, cut stones, turned and hooped things,
## hung cloth. It is drawn over a prefab's voxels, which stay the solid body (VoxelCraft.Pen.shown), so no wall, seat or way moves.
## Lengths are voxels (1/16 m) in the pen's own coordinates, as VoxelCraft.Pen.cord() takes them. Runs on workers: see FineMesh's note on
## operators.

const FineMesh := preload("res://world/nature/fine_mesh.gd")
const S := 1.0 / 16.0
const STONE := 2.0
const GRAINED := -1.0                 # UV.x of a worked face (voxel.gdshader): UV2 is then the place on the face, in voxels
const WOOD := 3.0
const METAL := 4.0
const GLASS := 5.0
const CLOTH := 7.0

var fm := FineMesh.new()
var lit := FineMesh.new()             # what burns: a second surface, drawn as the lamps are
var open_sky := 0.16                  # how much of the sky's light comes in here (COLOR.a, voxel.gdshader)
var kinds := {}                       # role -> surface kind; wood when it is not named
var shades := {}                      # role -> Array of linear Colors
var uneven := 0.0                     # how far a turned thing is from round: the hand that cut it
var tint := Callable()                # (point, colour) -> colour: soot, wear and damp, by the place
var panes: Array = []                 # where the day comes in: [middle, way into the room, half width, half height] (RoomDaylight)
var panes_up: Array = []              # the same of the floor over it
var _cast: Array[Vector2i] = []        # the runs of fm.ix that throw the room's shadows (casts())
var _shade := PackedVector3Array()     # and corners that throw them and are never drawn (shade())
var _k := 0


func set_roles(roles: Dictionary, p_kinds: Dictionary) -> void:
	kinds = {}
	add_roles(roles, p_kinds)


## More stuffs beside those it has.
func add_roles(roles: Dictionary, p_kinds: Dictionary) -> void:
	for role: String in roles:
		var cs: Array[Color] = []
		for hx: String in roles[role]:
			cs.append(Color(hx).srgb_to_linear())
		shades[role] = cs
	kinds = kinds.merged(p_kinds, true)


## What is drawn between casts(true) and casts(false) throws the shadows of the room's own lamps.
func casts(from_here: bool) -> void:
	if from_here:
		_cast.append(Vector2i(fm.ix.size(), fm.ix.size()))
	else:
		_cast[-1].y = fm.ix.size()


## Four corners that keep a lamp's light back from both sides and are not drawn: a floor between two rooms.
func shade(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_shade.append_array(PackedVector3Array([a * S, b * S, c * S, a * S, c * S, d * S, a * S, c * S, b * S, a * S, d * S, c * S]))


## That part as a soup of its own, [corners, indices]: only places, no colours.
func caster() -> Array:
	var new_of := {}
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for run: Vector2i in _cast:
		for i in range(run.x, run.y):
			var at := fm.ix[i]
			if not new_of.has(at):
				new_of[at] = v.size()
				v.append(fm.v[at])
			ix.append(int(new_of[at]))
	for q: Vector3 in _shade:
		ix.append(v.size())
		v.append(q)
	return [v, ix]


func rnd() -> float:
	_k += 1
	return VoxelVolume.hash3(_k, 71, 4129)


func between(lo: float, hi: float) -> float:
	return lerpf(lo, hi, rnd())


func col(role: String, t: float, gain := 1.0) -> Color:
	var cs: Array[Color] = shades[role]
	var q: Color = cs[clampi(int(t * float(cs.size())), 0, cs.size() - 1)]
	return Color(q.r * gain, q.g * gain, q.b * gain, open_sky)


func _at(p: Vector3, c: Color) -> Color:
	return tint.call(p, c) if tint.is_valid() else c


# ------------------------------------------------------------------ flat pieces

## Four corners in a row; it faces `n`.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ca: Color, cb: Color, cc: Color, cd: Color, kind := WOOD) -> void:
	_four(fm, a, b, c, d, n, _at(a, ca), _at(b, cb), _at(c, cc), _at(d, cd), kind)


## Two triangles on four shared corners, wound to face along `n` as FineMesh.tri() does.
static func _four(m: FineMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ca: Color, cb: Color, cc: Color, cd: Color, kind: float) -> void:
	var o := m.v.size()
	m.v.append_array(PackedVector3Array([a * S, b * S, c * S, d * S]))
	m.n.append_array(PackedVector3Array([n, n, n, n]))
	m.c.append_array(PackedColorArray([ca, cb, cc, cd]))
	var k2 := Vector2(GRAINED, kind)
	m.uv.append_array(PackedVector2Array([k2, k2, k2, k2]))
	# Where on its face a point lies, along its longer side and across it, for the small patches of tone the shader lays there.
	var along := (b - a) if (b - a).length_squared() > (d - a).length_squared() else (d - a)
	along = (along - n * along.dot(n)).normalized()
	var over := n.cross(along)
	m.uv2.append_array(PackedVector2Array([Vector2(a.dot(along), a.dot(over)), Vector2(b.dot(along), b.dot(over)), Vector2(c.dot(along), c.dot(over)), Vector2(d.dot(along), d.dot(over))]))
	if (b - a).cross(c - a).dot(n) + (c - a).cross(d - a).dot(n) > 0.0:
		m.ix.append_array(PackedInt32Array([o, o + 2, o + 1, o, o + 3, o + 2]))
	else:
		m.ix.append_array(PackedInt32Array([o, o + 1, o + 2, o, o + 2, o + 3]))


func plain(role: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, t := 0.0, gain := 1.0) -> void:
	var q := col(role, t, gain)
	quad(a, b, c, d, n, q, q, q, q, float(kinds.get(role, WOOD)))


## A cut stone, a raised panel, a tile: a face `deep` before the plane through `o` (u and v along it, n out of it), its edges worked off.
func block(role: String, o: Vector3, u: Vector3, v: Vector3, n: Vector3, u0: float, v0: float, u1: float, v1: float, deep: float, edge: float, t: float, gain := 1.0) -> void:
	var kind := float(kinds.get(role, WOOD))
	var f := col(role, t, gain)
	var g := col(role, t, gain * (0.45 if kind == STONE else 0.66))
	var a := o + u * u0 + v * v0
	var b := o + u * u1 + v * v0
	var c := o + u * u1 + v * v1
	var d := o + u * u0 + v * v1
	var up := n * deep
	var a2 := a + (u + v) * edge + up
	var b2 := b + (v - u) * edge + up
	var c2 := c - (u + v) * edge + up
	var d2 := d + (u - v) * edge + up
	quad(a2, b2, c2, d2, n, f, f, f, f, kind)
	quad(a, b, b2, a2, (n * edge - v * deep).normalized(), g, g, f, f, kind)
	quad(b, c, c2, b2, (n * edge + u * deep).normalized(), g, g, f, f, kind)
	quad(c, d, d2, c2, (n * edge + v * deep).normalized(), g, g, f, f, kind)
	quad(d, a, a2, d2, (n * edge - u * deep).normalized(), g, g, f, f, kind)


## Courses of cut stone over a face, mortar between; `hole` (u0, v0, u1, v1) is left open, and so is the wall behind it.
func masonry(role: String, o: Vector3, u: Vector3, v: Vector3, n: Vector3, u0: float, v0: float, u1: float, v1: float, course: float, gain := 1.0, hole := Rect2()) -> void:
	var cuts: Array[float] = [v0, v1]
	if hole.size.x > 0.0:
		for y: float in [hole.position.y, hole.end.y]:
			if y > v0 + 0.5 and y < v1 - 0.5:
				cuts.append(y)
	cuts.sort()
	for ci in range(1, cuts.size()):
		var rows := maxi(1, roundi((cuts[ci] - cuts[ci - 1]) / course))
		var high := (cuts[ci] - cuts[ci - 1]) / float(rows)
		for r in rows:
			var y0 := cuts[ci - 1] + high * float(r)
			var spans: Array[Vector2] = [Vector2(u0, u1)]
			if hole.size.x > 0.0 and y0 + 0.1 >= hole.position.y and y0 + high - 0.1 <= hole.end.y:
				spans = [Vector2(u0, hole.position.x), Vector2(hole.end.x, u1)]
			for sp: Vector2 in spans:
				if sp.y - sp.x < 0.5:
					continue
				var m := col("mortar", rnd(), gain)
				var fm_o := o + n * 0.07                       # clear of the voxel wall in the same plane, which else shines through the joints
				quad(fm_o + u * sp.x + v * y0, fm_o + u * sp.y + v * y0, fm_o + u * sp.y + v * (y0 + high), fm_o + u * sp.x + v * (y0 + high), n, m, m, m, m, STONE)
				var x := sp.x
				while x < sp.y - 0.1:
					var w := between(course * 1.2, course * 2.4)
					if sp.y - x - w < course * 0.9:
						w = sp.y - x
					block(role, o, u, v, n, x + 0.18, y0 + 0.18, x + w - 0.18, y0 + high - 0.18, between(0.35, 0.7), 0.4, rnd(), gain * between(0.88, 1.1))
					x += w


# ------------------------------------------------------------------ boards and beams

## A worked timber from `a` to `b`: `hw` half its width across, `hh` half its thickness along `up`. `strips` streaks of grain on its broad
## faces, `segs` lengths, `wob` how far from true the axe left it. `top` draws only what shows from `up` (a floor board).
func bar(role: String, a: Vector3, b: Vector3, up: Vector3, hw: float, hh: float, o: Dictionary = {}) -> void:
	var d := (b - a).normalized()
	up = (up - d * up.dot(d)).normalized()
	var side := d.cross(up)
	var edge: float = minf(float(o.get("edge", 0.3)), minf(hw, hh) * 0.6)
	var strips := int(o.get("strips", 3))
	var segs := int(o.get("segs", 1))
	var wob := float(o.get("wob", 0.0))
	var top := bool(o.get("top", false))
	var face := bool(o.get("face", false))        # its back lies on a wall and is not drawn
	var t := float(o.get("t", rnd()))
	var gain := float(o.get("gain", 1.0))
	var kind := float(kinds.get(role, WOOD))
	var pts: Array[Vector2] = []
	var tone: Array[float] = []
	var norms: Array[Vector2] = []
	var x := -hw + edge
	pts.append(Vector2(-hw, hh - edge))
	pts.append(Vector2(x, hh))
	for s in strips:
		x = -hw + edge + (hw - edge) * 2.0 * (float(s + 1) + (between(-0.28, 0.28) if s < strips - 1 else 0.0)) / float(strips)
		pts.append(Vector2(x, hh))
	pts.append(Vector2(hw, hh - edge))
	if not top:
		pts.append(Vector2(hw, -hh + edge))
		x = hw - edge
		pts.append(Vector2(x, -hh))
		for s2 in strips:
			x = hw - edge - (hw - edge) * 2.0 * (float(s2 + 1) + (between(-0.28, 0.28) if s2 < strips - 1 else 0.0)) / float(strips)
			pts.append(Vector2(x, -hh))
		pts.append(Vector2(-hw, -hh + edge))
		pts.append(pts[0])
	for i in range(1, pts.size()):
		var e := pts[i] - pts[i - 1]
		norms.append(Vector2(-e.y, e.x).normalized())
		tone.append(gain * between(0.86, 1.12))
	var rings: Array[Vector3] = []
	for i2 in segs + 1:
		var c := a.lerp(b, float(i2) / float(segs))
		if wob > 0.0 and i2 > 0 and i2 < segs:
			c += side * between(-wob, wob) + up * between(-wob, wob)
		rings.append(c)
	for i3 in segs:
		var g0 := between(0.94, 1.06)
		for e2 in norms.size():
			if face and norms[e2].y < -0.9:
				continue
			var nn := side * norms[e2].x + up * norms[e2].y
			var p0 := side * pts[e2].x + up * pts[e2].y
			var p1 := side * pts[e2 + 1].x + up * pts[e2 + 1].y
			var q := col(role, t, tone[e2] * g0)
			quad(rings[i3] + p0, rings[i3] + p1, rings[i3 + 1] + p1, rings[i3 + 1] + p0, nn, q, q, q, q, kind)
	if top or bool(o.get("no_ends", false)):
		return
	for k: int in [0, segs]:
		var cap := col(role, t, gain * 0.72)
		var way := -d if k == 0 else d
		for e3 in range(1, pts.size()):
			fm.tri(rings[k] * S, (rings[k] + side * pts[e3 - 1].x + up * pts[e3 - 1].y) * S, (rings[k] + side * pts[e3].x + up * pts[e3].y) * S, way,
				_at(rings[k], cap), _at(rings[k], cap), _at(rings[k], cap), Vector3.ZERO, kind, Vector2.ZERO)


# ------------------------------------------------------------------ turned, thrown and coopered things

## `prof` (radius, height) turned round `axis` from `base`. `each` how far one side's shade may be from the next (staves).
func turned(role: String, base: Vector3, axis: Vector3, prof: Array[Vector2], sides := 10, each := 0.06, t := -1.0, gain := 1.0, burns := false) -> void:
	var d := axis.normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	var shade := t if t >= 0.0 else rnd()
	var kind := float(kinds.get(role, WOOD))
	var off: Array[float] = []                # one radius for each edge, the first again at the end
	for e0 in sides:
		off.append(1.0 + (between(-uneven, uneven) if uneven > 0.0 else 0.0))
	off.append(off[0])
	for s in sides:
		var a0 := TAU * float(s) / float(sides)
		var a1 := TAU * float(s + 1) / float(sides)
		var r0 := (u * cos(a0) + w * sin(a0)) * off[s]
		var r1 := (u * cos(a1) + w * sin(a1)) * off[s + 1]
		var mid := (r0 + r1).normalized()
		var q := col(role, shade, gain * between(1.0 - each, 1.0 + each))
		for i in range(1, prof.size()):
			var lo := prof[i - 1]
			var hi := prof[i]
			var n := (mid * (hi.y - lo.y) - d * (hi.x - lo.x)).normalized()
			if n.length() < 0.5:
				continue
			var a := base + r0 * lo.x + d * lo.y
			var b := base + r1 * lo.x + d * lo.y
			var c := base + r1 * hi.x + d * hi.y
			var e := base + r0 * hi.x + d * hi.y
			var into := lit if burns else fm
			var how := GLASS if burns else kind
			var qa := q if burns else _at(a, q)
			var qb := q if burns else _at(b, q)
			var qc := q if burns else _at(c, q)
			var qe := q if burns else _at(e, q)
			if lo.x > 0.001 and hi.x > 0.001:
				_four(into, a, b, c, e, n, qa, qb, qc, qe, how)
			elif lo.x > 0.001:
				into.tri(a * S, b * S, c * S, n, qa, qb, qc, Vector3.ZERO, how, Vector2.ZERO)
			elif hi.x > 0.001:
				into.tri(a * S, c * S, e * S, n, qa, qc, qe, Vector3.ZERO, how, Vector2.ZERO)


## A rod or a cord through `pts`.
func rod(role: String, pts: Array[Vector3], rad: float, sides := 5, gain := 1.0) -> void:
	for i in range(1, pts.size()):
		var prof: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(rad, 0.0), Vector2(rad, pts[i].distance_to(pts[i - 1])), Vector2(0.0, pts[i].distance_to(pts[i - 1]))]
		turned(role, pts[i - 1], pts[i] - pts[i - 1], prof, sides, 0.05, 0.2, gain)


## A ring of `role` round `c` in the plane square to `axis`.
func hoop(role: String, c: Vector3, axis: Vector3, rad: float, thick: float, sides := 12, gain := 1.0) -> void:
	var d := axis.normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	var pts: Array[Vector3] = []
	for s in sides + 1:
		var a := TAU * float(s) / float(sides)
		pts.append(c + (u * cos(a) + w * sin(a)) * rad)
	rod(role, pts, thick, 5, gain)


## A cask of staves with four hoops and sunk heads, from `base` along `axis`.
func cask(base: Vector3, axis: Vector3, length: float, rad: float, gain := 1.0) -> void:
	var d := axis.normalized()
	var prof: Array[Vector2] = []
	var belly := func(y: float) -> float: return rad * (0.80 + 0.20 * sin(PI * y / length))
	for i in 7:
		var y := length * float(i) / 6.0
		prof.append(Vector2(float(belly.call(y)), y))
	turned("stave", base, axis, prof, 14, 0.17, 0.4, gain)
	for f: float in [0.03, 0.27, 0.73, 0.97]:
		var y2 := length * f
		var r := float(belly.call(y2)) + 0.16
		var band: Array[Vector2] = [Vector2(r - 0.2, y2 - 0.45), Vector2(r, y2 - 0.45), Vector2(r, y2 + 0.45), Vector2(r - 0.2, y2 + 0.45)]
		turned("wrought", base, axis, band, 14, 0.05, 0.4, gain)  # theme-lint: ok (a stuff to draw in)
	for end: float in [0.0, 1.0]:
		var way := -d if end < 0.5 else d
		var r3 := float(belly.call(length * end)) - 0.35
		var at_y := 0.55 if end < 0.5 else length - 0.55
		var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := d.cross(u)
		var lip: Array[Vector2] = [Vector2(r3 + 0.35, length), Vector2(r3, at_y)]
		if end < 0.5:
			lip = [Vector2(r3, at_y), Vector2(r3 + 0.35, 0.0)]
		turned("stave", base, axis, lip, 14, 0.1, 0.1, gain * 0.7)
		var boards := 5                                          # the head: boards side by side, cut round
		for k in boards:
			var x0 := lerpf(-r3, r3, float(k) / float(boards))
			var x1 := lerpf(-r3, r3, float(k + 1) / float(boards)) - 0.12
			var h0 := sqrt(maxf(r3 * r3 - x0 * x0, 0.0))
			var h1 := sqrt(maxf(r3 * r3 - x1 * x1, 0.0))
			var c0 := base + d * at_y
			plain("stave", c0 + u * x0 - w * h0, c0 + u * x1 - w * h1, c0 + u * x1 + w * h1, c0 + u * x0 + w * h0, way, rnd(), gain * between(0.9, 1.1))


func candle(p: Vector3, tall := 3.2, holder := true) -> void:
	if holder:
		var dish: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(1.5, 0.0), Vector2(1.7, 0.5), Vector2(0.7, 0.35), Vector2(0.65, 1.2), Vector2(0.0, 1.2)]
		turned("plate", p, Vector3.UP, dish, 8, 0.05)
	var foot := 0.6 if holder else 0.0
	var wax: Array[Vector2] = [Vector2(0.62, foot), Vector2(0.5, foot + tall * 0.4), Vector2(0.46, foot + tall), Vector2(0.0, foot + tall - 0.1)]
	turned("wax", p, Vector3.UP, wax, 7, 0.04)
	burn(p + Vector3.UP * (foot + tall + 0.15), 1.0)


## A candle's flame.
func burn(p: Vector3, k: float) -> void:
	var f: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.28 * k, 0.45 * k), Vector2(0.2 * k, 0.95 * k), Vector2(0.0, 1.7 * k)]
	turned("flame", p, Vector3.UP, f, 5, 0.0, 0.0, 1.0, true)


func mug(p: Vector3, role: String, yaw := 0.0, k := 1.0) -> void:
	var body: Array[Vector2] = [Vector2(1.45 * k, 0.0), Vector2(1.3 * k, 0.5 * k), Vector2(1.25 * k, 3.0 * k), Vector2(1.4 * k, 3.3 * k), Vector2(1.1 * k, 3.3 * k), Vector2(1.05 * k, 2.6 * k), Vector2(0.0, 2.6 * k)]
	turned(role, p, Vector3.UP, body, 9, 0.12)
	var out := Vector3(cos(yaw), 0.0, sin(yaw))
	rod(role, [p + out * 1.2 * k + Vector3.UP * 0.8 * k, p + out * 2.3 * k + Vector3.UP * 1.0 * k, p + out * 2.3 * k + Vector3.UP * 2.3 * k, p + out * 1.2 * k + Vector3.UP * 2.7 * k], 0.24 * k, 4)


## A bottle, `form` 0 slim, 1 squat, 2 an onion, 3 a stoneware jar with a cloth on it.
func bottle(p: Vector3, role: String, form: int, k := 1.0) -> void:
	var prof: Array[Vector2] = []
	match form:
		0: prof = [Vector2(1.0, 0.0), Vector2(1.05, 3.0), Vector2(0.42, 4.2), Vector2(0.38, 5.6), Vector2(0.55, 5.7), Vector2(0.5, 6.0), Vector2(0.0, 6.0)]
		1: prof = [Vector2(1.35, 0.0), Vector2(1.4, 2.0), Vector2(0.5, 3.0), Vector2(0.42, 3.9), Vector2(0.6, 4.0), Vector2(0.55, 4.3), Vector2(0.0, 4.3)]
		2: prof = [Vector2(0.9, 0.0), Vector2(1.6, 0.9), Vector2(1.5, 1.9), Vector2(0.5, 2.9), Vector2(0.38, 4.6), Vector2(0.55, 4.7), Vector2(0.0, 5.0)]
		_: prof = [Vector2(1.2, 0.0), Vector2(1.5, 0.8), Vector2(1.45, 2.7), Vector2(1.05, 3.3), Vector2(1.2, 3.7), Vector2(0.0, 3.7)]
	for i in prof.size():
		prof[i] = prof[i] * k
	turned(role, p, Vector3.UP, prof, 8, 0.10)
	if form < 3:
		var top := prof[prof.size() - 1].y
		turned("cork", p + Vector3.UP * top, Vector3.UP, [Vector2(0.3, 0.0), Vector2(0.34, 0.5), Vector2(0.0, 0.5)], 6)
	else:
		turned("linen", p + Vector3.UP * 3.0 * k, Vector3.UP, [Vector2(1.5 * k, 0.0), Vector2(1.28 * k, 0.8 * k), Vector2(0.0, 1.0 * k)], 8, 0.08)


## A cloak or a cloth on a peg at `p` before a wall that faces `n`, falling `drop` in folds.
func hung(role: String, p: Vector3, n: Vector3, drop: float, wide: float, t: float, seed_k: float) -> void:
	var u := Vector3.UP.cross(n).normalized()
	var cols := 13
	var rows := 7
	var grid: Array[Vector3] = []
	for r in rows + 1:
		var f := float(r) / float(rows)
		var w := lerpf(0.5, wide, 1.0 - pow(1.0 - f, 2.2))
		for c in cols + 1:
			var x := lerpf(-1.0, 1.0, float(c) / float(cols))
			var fold := sin(x * 9.0 + seed_k + f * 0.7) * lerpf(0.15, 0.62, f)
			var out := lerpf(0.9, 1.15, f) * sqrt(maxf(1.0 - x * x * 0.85, 0.0)) * 1.6 + fold
			var y := -drop * f + (0.35 * sin(x * 5.0 + seed_k * 2.0) if r == rows else 0.0)
			grid.append(p + u * x * w + n * maxf(out, 0.1) + Vector3.UP * y)
	for r2 in rows:
		for c2 in cols:
			var i := r2 * (cols + 1) + c2
			var a := grid[i]
			var b := grid[i + 1]
			var c3 := grid[i + cols + 2]
			var d := grid[i + cols + 1]
			var nn := (b - a).cross(d - a).normalized()
			if nn.dot(n) < 0.0:
				nn = -nn
			var q := col(role, t, 0.72 + 0.36 * clampf(nn.dot((n + u * 0.6 + Vector3.UP * 0.3).normalized()), 0.0, 1.0))
			quad(a, b, c3, d, nn, q, q, q, q, CLOTH)


## A bundle of herbs head down from `p`.
func herbs(p: Vector3, long: float, role := "herb") -> void:
	rod("cord", [p + Vector3.UP * 3.0, p], 0.12, 4)
	turned("cord", p - Vector3.UP * 0.9, Vector3.UP, [Vector2(0.55, 0.0), Vector2(0.6, 0.5), Vector2(0.5, 1.0)], 6)
	for i in 22:
		var a := between(0.0, TAU)
		var out := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-out.z, 0.0, out.x)
		var far := between(0.4, 2.1)
		var from := p - Vector3.UP * 0.6 + out * 0.2
		var tip := p - Vector3.UP * long * between(0.7, 1.05) + out * far
		var mid := from.lerp(tip, 0.6) + out * 0.3
		var w := between(0.25, 0.5)
		var q := col(role, rnd(), between(0.75, 1.1))
		var kind := float(kinds.get(role, WOOD))
		for s: float in [-1.0, 1.0]:                             # a leaf folded along its rib, seen from both sides
			var nn := (out + side * s * 0.6).normalized()
			fm.tri(from * S, (mid + side * w * s) * S, tip * S, nn, q, q, q, Vector3.ZERO, kind, Vector2.ZERO)
			fm.tri(from * S, (mid + side * w * s) * S, tip * S, -nn, q, q, q, Vector3.ZERO, kind, Vector2.ZERO)


## A thing of its own (no part of a prefab): one mesh, one surface, in the material of what people hold.
func mesh() -> ArrayMesh:
	var recs: Array = [[fm.result()["arrays"], false]]
	if not lit.v.is_empty():
		recs.append([lit.result()["arrays"], true])
	return RigBake.merge_arrays(recs)


## An open book lying at `p`, its lines running along `u`.
func book(p: Vector3, u: Vector3, half_w: float, half_h: float) -> void:
	var v := Vector3(-u.z, 0.0, u.x)
	plain("leather", p - u * (half_w + 0.3) - v * (half_h + 0.3), p + u * (half_w + 0.3) - v * (half_h + 0.3), p + u * (half_w + 0.3) + v * (half_h + 0.3), p - u * (half_w + 0.3) + v * (half_h + 0.3), Vector3.UP)
	for s: float in [-1.0, 1.0]:
		var hs: Array[float] = [0.25, 0.85, 0.75, 0.3]
		for i in 3:
			var x0 := s * half_w * float(i) / 3.0
			var x1 := s * half_w * float(i + 1) / 3.0
			var n := (Vector3.UP * absf(x1 - x0) - u * s * (hs[i + 1] - hs[i])).normalized()
			plain("page", p + u * x0 - v * half_h + Vector3.UP * hs[i], p + u * x1 - v * half_h + Vector3.UP * hs[i + 1],
				p + u * x1 + v * half_h + Vector3.UP * hs[i + 1], p + u * x0 + v * half_h + Vector3.UP * hs[i], n, rnd())
		for l in 6:
			var z := lerpf(-half_h + 0.6, half_h - 0.6, float(l) / 5.0)
			var to := between(0.6, 0.88)
			plain("ink", p + u * s * half_w * 0.35 + v * z + Vector3.UP * 0.92, p + u * s * half_w * to + v * z + Vector3.UP * 0.86,
				p + u * s * half_w * to + v * (z + 0.16) + Vector3.UP * 0.86, p + u * s * half_w * 0.35 + v * (z + 0.16) + Vector3.UP * 0.92, Vector3.UP)
