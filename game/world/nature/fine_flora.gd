extends "res://world/nature/fine_mesh.gd"
## Trees, shrubs and stones as fine shaped meshes in the crisp faceted style: trunks of tapered flat-sided bark with
## root flares and limbs, crowns of single folded leaves over their boughs, needles in drooping fronds, stones cut in
## planes. It takes the same data as the voxel forms (lands/biome_flora.json: form, palette groups, seed, numbers) and
## answers three meshes of one plant:
##   near  every leaf (drawn within some 50 m of a lens, and the one that casts shadows);
##   mid   the same plant from fewer, larger leaves (to some 140 m);
##   far   faceted masses of the same outline and colours (beyond).
## Lengths are metres before VoxelFloraBank.TREE_SCALE. Pure: seeded hashes only; any thread.

const Small := preload("res://world/nature/plant_meshes.gd")
const FINE := ["round", "birch", "spire", "windbent", "snag", "twisted", "weeping", "bearded", "knees", "stilts", "flat_crown", "palm", "tree_fern", "buttress", "cap",  # theme-lint: ok (a tree's crown)
	"mound", "clump", "tangle", "bigleaf", "rounded", "tor", "shards", "oak", "pine", "thicket", "rocks", "deadfall",
	"column", "paddles", "rosette", "whips", "ferns", "ice", "bedded", "hoodoo"]
## How each kind of broadleaf holds itself. `wide` the crown's half width against the tree's height, `stem` how much of the height the
## bole keeps to itself, `up` how steeply its limbs rise, `lean` and `kink` of the bole; `rings`: storeys of leaf from the
## lowest up, each [height, how far out (of the half width), masses, their size (of the half width), how tall for their width].
const HABITS := {
	"oak": {"wide": 0.44, "stem": 0.34, "up": 0.55, "lean": 0.05, "kink": 0.30, "rings": [[0.52, 0.66, 6, 0.40, 0.62], [0.70, 0.52, 5, 0.42, 0.66], [0.86, 0.18, 3, 0.42, 0.66]]},
	"lime": {"wide": 0.27, "stem": 0.24, "up": 1.1, "lean": 0.02, "kink": 0.08, "rings": [[0.36, 0.40, 5, 0.50, 0.95], [0.54, 0.46, 5, 0.54, 1.0], [0.72, 0.36, 4, 0.52, 1.05], [0.88, 0.0, 1, 0.52, 1.15]]},
	"ash": {"wide": 0.25, "stem": 0.46, "up": 1.9, "lean": 0.03, "kink": 0.10, "rings": [[0.56, 0.52, 4, 0.36, 0.80], [0.71, 0.60, 5, 0.36, 0.85], [0.85, 0.34, 4, 0.34, 0.95], [0.96, 0.0, 1, 0.28, 1.2]]},
	"beech": {"wide": 0.42, "stem": 0.28, "up": 0.25, "lean": 0.03, "kink": 0.06, "rings": [[0.40, 0.74, 7, 0.40, 0.46], [0.53, 0.66, 6, 0.42, 0.52], [0.68, 0.52, 5, 0.42, 0.56], [0.84, 0.18, 3, 0.42, 0.66]]},
	"yew": {"wide": 0.52, "stem": 0.16, "up": 0.6, "lean": 0.05, "kink": 0.34, "rings": [[0.42, 0.74, 7, 0.30, 0.44], [0.60, 0.52, 5, 0.34, 0.50], [0.80, 0.22, 3, 0.32, 0.58]]},
	"maple": {"wide": 0.32, "stem": 0.30, "up": 0.8, "lean": 0.05, "kink": 0.14, "rings": [[0.46, 0.50, 5, 0.50, 0.80], [0.66, 0.46, 5, 0.52, 0.84], [0.84, 0.06, 2, 0.52, 0.84]]},
	"rowan": {"wide": 0.24, "stem": 0.30, "up": 1.6, "lean": 0.10, "kink": 0.18, "rings": [[0.50, 0.40, 4, 0.48, 1.0], [0.72, 0.36, 3, 0.46, 1.0], [0.90, 0.0, 1, 0.42, 1.1]]},
	"elm": {"wide": 0.36, "stem": 0.40, "up": 1.5, "lean": 0.04, "kink": 0.12, "rings": [[0.60, 0.42, 4, 0.34, 0.80], [0.78, 0.74, 7, 0.34, 0.66], [0.91, 0.42, 5, 0.38, 0.60]]},
	"poplar": {"wide": 0.105, "stem": 0.12, "up": 3.0, "lean": 0.01, "kink": 0.05, "rings": [[0.27, 0.30, 3, 0.74, 1.7], [0.44, 0.34, 3, 0.78, 1.8], [0.61, 0.30, 3, 0.72, 1.8], [0.77, 0.14, 2, 0.66, 1.9], [0.92, 0.0, 1, 0.46, 2.2]]},
}
const HEAD_M := 4.05                 # crowns collide from here up: 2.9 m over the ground at its bole on the smallest tree (x 1.09), sunk 1.5 m into the steepest slope one holds on
const BOLE_M := 1.15                 # a bole's post is as wide as the bole is here, over the flare of its roots
const MOST_STEMS := 14                 # more stems than these under a crown are one box to a body
const CLEAR_M := 1.95                 # no leaf of a tree hangs lower (2.6 m once scaled): a rider passes under


## nature_tree.gdshader's `leaf_cleared`: how far a leaf at `p` gives way to the view (0 whole, 1 gone) for a lens at `lens` and
## players whose heads are at `heads`. Leaves collide with nothing below a rider's head, so the lens may stand among them.
const CLEAR_LINE := Vector2(0.7, 1.25)
const CLEAR_LENS := Vector2(0.9, 1.7)

static func cleared(p: Vector3, lens: Vector3, heads: Array[Vector3]) -> float:
	var a := 1.0 - smoothstep(CLEAR_LENS.x, CLEAR_LENS.y, p.distance_to(lens))
	for i in heads.size() * 2:
		var d := heads[i >> 1] + Vector3(0.0, 0.0 if (i & 1) == 0 else -1.0, 0.0) - lens
		var len := d.length()
		if len < 1.0 or len > 12.0:
			continue
		d /= len
		var t := (p - lens).dot(d)
		var off := (p - lens - d * t).length()
		if t >= 0.0:
			a = maxf(a, (1.0 - smoothstep(CLEAR_LINE.x, CLEAR_LINE.y, off)) * (1.0 - smoothstep(len - 0.1, len + 0.1, t)))
	return a


static func knows(form: String) -> bool:
	return FINE.has(form)


## REALM_FINE_FLORA=0 grows the voxel plants instead (before-and-after pictures).
static func on() -> bool:
	return OS.get_environment("REALM_FINE_FLORA") != "0"


## Collision boxes of a tree from its middle mesh (what is no tree: solids(), sides()): one post up to where a rider's head is, from its bark
## at the hip, over the flare of its roots (they are stepped over), then its crown in slices, so a lens is kept out of the leaves.
static func boxes(arr: Array) -> Array:
	var bank: GDScript = load("res://world/foliage/voxel_flora_bank.gd")
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var kinds: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var low := 0.0
	var keep := PackedInt32Array()
	for t in range(0, ii.size(), 3):
		var y0 := minf(vv[ii[t]].y, minf(vv[ii[t + 1]].y, vv[ii[t + 2]].y))
		var y1 := maxf(vv[ii[t]].y, maxf(vv[ii[t + 1]].y, vv[ii[t + 2]].y))
		if y0 >= CLEAR_M - 0.2:
			keep.append_array([ii[t], ii[t + 1], ii[t + 2]])
		elif y1 > BOLE_M and kinds[ii[t]].y > 1.5:
			for k in 3:
				# The part of this side of the bole that stands between knee and head.
				var a := vv[ii[t + k]]
				var b := vv[ii[t + posmod(k + 1, 3)]]
				for y: float in [BOLE_M, CLEAR_M]:
					if (a.y - y) * (b.y - y) < 0.0:
						var q := a.lerp(b, (y - a.y) / (b.y - a.y))
						lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.z))
						hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.z))
				if a.y > BOLE_M and a.y < CLEAR_M:
					lo = Vector2(minf(lo.x, a.x), minf(lo.y, a.z))
					hi = Vector2(maxf(hi.x, a.x), maxf(hi.y, a.z))
			low = maxf(low, minf(y1, CLEAR_M))
	var out: Array = []
	if hi.x > lo.x:
		out.append_array(_posts(arr, Rect2(lo, hi - lo), low))
	if not keep.is_empty():
		var up := arr.duplicate()
		up[Mesh.ARRAY_INDEX] = keep
		for bx: Array in bank.call(&"boxes_of", up, 5):
			# Leaves stop the lens, never a body: what hangs lower than a rider's head parts round him.
			var top := (bx[0] as Vector3).y + (bx[1] as Vector3).y * 0.5
			var bot := maxf((bx[0] as Vector3).y - (bx[1] as Vector3).y * 0.5, HEAD_M)
			if top - bot > 0.15:
				out.append([Vector3((bx[0] as Vector3).x, (top + bot) * 0.5, (bx[0] as Vector3).z), Vector3((bx[1] as Vector3).x, top - bot, (bx[1] as Vector3).z)])
	return out


## What of a stone, a fallen trunk, a crystal or a cactus stops a man, a lens or a shot: each great piece of drawn stone and wood is a body
## of its own that follows its drawn corners. Twigs, ferns, flowers and leaves are none; a shrub of leaves and canes has no body at all.
## `arr`: the near mesh, for that is the one he stands before.
static func solids(arr: Array, form: String) -> Array:
	if form in SOFT:
		return []
	var kinds: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var fleshy := form in ["paddles", "shards"]             # flat pads, slim crystals: each of them counts
	var from := PackedInt32Array()
	for t in range(0, ii.size(), 3):
		if kinds[ii[t]].y > 1.5 or fleshy:
			from.append(t)
	if form == "rosette":
		return _heart(vv)
	var out: Array = []
	for tris: PackedVector3Array in _hanging_together(vv, ii, from):
		if tris.size() < 24 or (_thickness(tris) < THIN_M and not fleshy):
			continue
		var box := AABB(tris[0], Vector3.ZERO)
		for q: Vector3 in tris:
			box = box.expand(q)
		if box.end.y < LOW_M or maxf(box.size.x, maxf(box.size.y, box.size.z)) < 0.2 or box.size.x < 0.02 or box.size.y < 0.02 or box.size.z < 0.02:
			continue
		if form == "ice" and box.end.y > 0.95:
			out.append_array(_in_layers(tris, box))
			continue
		out.append([box.get_center(), box.size, null, Basis.IDENTITY, true, _hull(tris, box)])
	return out


const ICE_CUTS: Array[float] = [0.65, 1.3, 2.0, 3.0]      # a block of ice has ledges and a waist: one hull round it all is a wall of air before them


## A tall piece as a body to each layer of it between ICE_CUTS, each the hull of what is drawn there.
static func _in_layers(tris: PackedVector3Array, box: AABB) -> Array:
	var out: Array = []
	var low := box.position.y
	for k in ICE_CUTS.size() + 1:
		var top: float = box.end.y if k == ICE_CUTS.size() else minf(ICE_CUTS[k], box.end.y)
		if k < ICE_CUTS.size() and box.end.y - top < 0.3:       # no thin lid left over
			top = box.end.y
		if top - low < 0.02:
			continue
		var part := PackedVector3Array()
		for t in range(0, tris.size(), 3):
			for e in 3:
				var a := tris[t + e]
				var b := tris[t + (e + 1) % 3]
				if a.y >= low and a.y <= top:
					part.append(a)
				for y: float in [low, top]:
					if (a.y - y) * (b.y - y) < 0.0:
						part.append(a.lerp(b, (y - a.y) / (b.y - a.y)))
		if part.size() >= 4:
			var bx := AABB(part[0], Vector3.ZERO)
			for q: Vector3 in part:
				bx = bx.expand(q)
			if bx.size.x > 0.02 and bx.size.y > 0.02 and bx.size.z > 0.02:
				out.append([bx.get_center(), bx.size, null, Basis.IDENTITY, true, _hull(part, bx)])
		low = top
	return out


const SOFT := ["mound", "thicket", "tangle", "clump", "bigleaf", "whips", "ferns"]      # leaves and canes
const THIN_M := 0.03                  # volume over skin of the thinnest piece that stops a man: a bough 12 cm through
const LOW_M := 0.12                   # what stands no higher than this is trodden on


static func _thickness(tris: PackedVector3Array) -> float:
	var mid := Vector3.ZERO
	for q: Vector3 in tris:
		mid += q / float(tris.size())
	var skin := 0.0
	var full := 0.0
	for t in range(0, tris.size(), 3):
		var x := (tris[t + 1] - tris[t]).cross(tris[t + 2] - tris[t])
		skin += x.length() * 0.5
		full += absf(x.dot(tris[t] - mid)) / 6.0
	return full / maxf(skin, 0.0001)


## The heart of a rosette of swords, where they stand too close to pass: between them, further out, there is room for a leg.
static func _heart(vv: PackedVector3Array) -> Array:
	var box := AABB(vv[0], Vector3.ZERO)
	for q: Vector3 in vv:
		box = box.expand(q)
	var half := minf(box.size.x, box.size.z) * 0.18
	var high := box.end.y * 0.5
	return [[Vector3(0, high * 0.5, 0), Vector3(half * 2.0, high, half * 2.0), null, Basis.IDENTITY, true, PackedVector3Array()]]


## The same for what is built of voxels (graves, columns), whose pieces share no corners and are full of clefts: one body made
## of the drawn sides themselves (Bank.shape_of).
static func sides(arr: Array) -> Array:
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var box := AABB(vv[ii[0]], Vector3.ZERO)
	for i in ii:
		box = box.expand(vv[i])
	var on := PackedVector3Array()
	for i in ii:
		on.append((vv[i] - box.get_center()) / box.size)
	return [[box.get_center(), box.size, null, Basis.IDENTITY, true, on]]


## The corners that make the hull of a piece, some fifty at most, as parts of its box (-0.5 .. 0.5).
static func _hull(on: PackedVector3Array, box: AABB) -> PackedVector3Array:
	var unit := {}
	for q: Vector3 in on:
		unit[((q - box.get_center()) / box.size).snappedf(0.001)] = true
	if unit.size() <= 48:
		return PackedVector3Array(unit.keys())
	var got := {}
	for k in 64:                                            # ways spread evenly over the sphere
		var y := 1.0 - (float(k) + 0.5) / 32.0
		var way := Vector3(cos(2.39996 * float(k)) * sqrt(1.0 - y * y), y, sin(2.39996 * float(k)) * sqrt(1.0 - y * y))
		var best := Vector3.ZERO
		var most := -INF
		for q2: Vector3 in unit:
			if q2.dot(way) > most:
				most = q2.dot(way)
				best = q2
		got[best] = true
	var out := PackedVector3Array()
	for c: Vector3 in got:
		out.append(c)
	return out


## What stands of a tree between the ground and `low`, a body of its own to each stem, as its drawn corners span it: a straight bole is one; a
## bent one is cut where it bends, several stems stand each for itself. `whole`: all of the wood there seen from above, the upright
## box that takes their place where there are more stems than MOST_STEMS.
static func _posts(arr: Array, whole: Rect2, low: float) -> Array:
	var square: Array = [[Vector3(whole.get_center().x, low * 0.5, whole.get_center().y), Vector3(whole.size.x, low, whole.size.y)]]
	var out: Array = []
	var stems := _stems(arr, low)
	if stems.size() > MOST_STEMS:
		return square
	for tris: PackedVector3Array in stems:
		var y0 := INF
		var y1 := -INF
		for q: Vector3 in tris:
			y0 = minf(y0, q.y)
			y1 = maxf(y1, q.y)
		y1 = minf(y1, low)
		var from := maxf(y0, minf(BOLE_M, y1 - 0.3))        # over the flare of the roots, which are stepped over
		if y1 - from < 0.15:
			continue
		_stem_posts(tris, from, y1, 0.0 if y0 < 0.3 else from, 3 if stems.size() <= 4 else 1, out)
	return out if not out.is_empty() else square


## The wood a body could meet, stem by stem: the sides that hang together, corner on corner, as [a, b, c, a, b, c...].
static func _stems(arr: Array, low: float) -> Array:
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var kinds: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var from := PackedInt32Array()
	for t in range(0, ii.size(), 3):
		if kinds[ii[t]].y > 1.5:
			from.append(t)
	var out: Array = []
	for tris: PackedVector3Array in _hanging_together(vv, ii, from):
		var y0 := INF
		var y1 := -INF
		for q: Vector3 in tris:
			y0 = minf(y0, q.y)
			y1 = maxf(y1, q.y)
		if y1 < BOLE_M or y0 > low - 0.15:                  # roots and young shoots, and what begins over the head
			continue
		var mid := _cut(tris, clampf((maxf(y0, BOLE_M) + minf(y1, low)) * 0.5, y0 + 0.01, y1 - 0.01))
		var box := _span(mid)
		if minf(box.size.x, box.size.y) * 0.5 < 0.05:              # a twig
			continue
		if tris.size() <= 6:                                 # a leaf of wood (a fin's one side): a body needs some thickness
			var nm := (tris[1] - tris[0]).cross(tris[2] - tris[0]).normalized() * 0.03
			var both := PackedVector3Array()
			for q2: Vector3 in tris:
				both.append(q2 + nm)
			for q3: Vector3 in tris:
				both.append(q3 - nm)
			tris = both
		out.append(tris)
	return out


## The sides `from` (first corner of each) in heaps that hang together, corner on corner, as [a, b, c, a, b, c...].
static func _hanging_together(vv: PackedVector3Array, ii: PackedInt32Array, from: PackedInt32Array) -> Array:
	var up := {}                                            # a corner -> the corner that speaks for it
	var root := func(k: Vector3i) -> Vector3i:
		var at: Vector3i = k
		var over: Vector3i = up[at]
		while over != at:
			var next: Vector3i = up[over]
			up[at] = next
			at = next
			over = up[at]
		return at
	var own: Array[Vector3i] = []
	for t: int in from:
		var ks: Array[Vector3i] = []
		for k in 3:
			var key := Vector3i((vv[ii[t + k]] * 500.0).round())
			if not up.has(key):
				up[key] = key
			ks.append(key)
		up[root.call(ks[1])] = root.call(ks[0])
		up[root.call(ks[2])] = root.call(ks[0])
		own.append(ks[0])
	var by := {}
	for i in own.size():
		var r0: Vector3i = root.call(own[i])
		if not by.has(r0):
			by[r0] = PackedVector3Array()
		for k in 3:
			by[r0].append(vv[ii[from[i] + k]])
	return by.values()


## Where the plane at height y cuts a stem.
static func _cut(tris: PackedVector3Array, y: float) -> PackedVector3Array:
	var on := PackedVector3Array()
	for t in range(0, tris.size(), 3):
		for k in 3:
			var a := tris[t + k]
			var b := tris[t + posmod(k + 1, 3)]
			if (a.y - y) * (b.y - y) < 0.0:
				on.append(a.lerp(b, (y - a.y) / (b.y - a.y)))
	return on


static func _span(on: PackedVector3Array) -> Rect2:
	if on.is_empty():
		return Rect2()
	var out := Rect2(on[0].x, on[0].z, 0.0, 0.0)
	for q: Vector3 in on:
		out = out.expand(Vector2(q.x, q.z))
	return out


## The bodies of one stem from y0 to y1, the lowest drawn down to `foot`; cut in two, `deep` times at most, where the stem leaves the
## line between its ends or swells.
static func _stem_posts(tris: PackedVector3Array, y0: float, y1: float, foot: float, deep: int, out: Array) -> void:
	var lo := _span(_cut(tris, y0 + 0.013))
	var hi := _span(_cut(tris, y1 - 0.013))
	var half := _span(_cut(tris, (y0 + y1) * 0.5 + 0.001))
	if half.size.x <= 0.0:
		return
	var r_lo := maxf(lo.size.x, lo.size.y)
	var r_hi := maxf(hi.size.x, hi.size.y)
	var r_mid := maxf(half.size.x, half.size.y)
	var off := ((lo.get_center() + hi.get_center()) * 0.5).distance_to(half.get_center())
	if deep > 0 and y1 - y0 > 0.2 and (off > maxf(0.03, r_mid * 0.12) or maxf(r_lo, maxf(r_hi, r_mid)) > 1.35 * maxf(minf(r_lo, minf(r_hi, r_mid)), 0.01)):
		var y := (y0 + y1) * 0.5
		_stem_posts(tris, y0, y, foot, deep - 1, out)
		_stem_posts(tris, y, y1, y, deep - 1, out)
		return
	var a := Vector3(lo.get_center().x, y0, lo.get_center().y)
	var b := Vector3(hi.get_center().x, y1, hi.get_center().y)
	if r_lo <= 0.0 or r_hi <= 0.0:                          # a tip: straight up through its middle
		a = Vector3(half.get_center().x, y0, half.get_center().y)
		b = Vector3(half.get_center().x, y1, half.get_center().y)
	var per := (b - a) / (y1 - y0)                          # how far the axis goes for each metre up
	a -= per * (y0 - minf(foot, y0))
	var up := per.normalized()
	var side := (Vector3.RIGHT - up * up.x).normalized()
	var lie := Basis(side, up, side.cross(up))
	# The body the drawn corners between those heights span, down to the foot along the axis.
	var on := PackedVector3Array()
	var turned := lie.transposed()
	for q: Vector3 in tris:
		if q.y >= y0 and q.y <= y1:
			on.append(turned * (q - a))
	for y2: float in [y0 + 0.001, y1 - 0.001]:
		for q2: Vector3 in _cut(tris, y2):
			on.append(turned * (q2 - a))
			if y2 < y0 + 0.01 and foot < y0:
				on.append(turned * (q2 - per * (y0 - foot) - a))
	if on.size() < 6:
		return
	var box := AABB(on[0], Vector3.ZERO)
	for q3: Vector3 in on:
		box = box.expand(q3)
	if box.size.x < 0.02 or box.size.y < 0.02 or box.size.z < 0.02:
		return
	out.append([a + lie * box.get_center(), box.size, null, lie, true, _corners(on, box)])


## The corners that make the hull of `on`, two dozen at most, as parts of its box (-0.5 .. 0.5).
static func _corners(on: PackedVector3Array, box: AABB) -> PackedVector3Array:
	var unit := PackedVector3Array()
	for q: Vector3 in on:
		unit.append((q - box.get_center()) / box.size)
	var got := {}
	for k in 12:
		var a := TAU * (float(k) + 0.5) / 12.0
		for tilt: float in [-0.5, 0.5]:
			var way := Vector3(cos(a), tilt, sin(a))
			var best := unit[0]
			for q2: Vector3 in unit:
				if q2.dot(way) > best.dot(way):
					best = q2
			got[best] = true
	var out := PackedVector3Array()
	for c: Vector3 in got:
		out.append(c)
	return out


## The bole over the walkers' post and the thick boughs, as prisms along them for shots alone: [middle, size, false, how it lies].
static func stout_boxes(stout: Array) -> Array:
	var out: Array = []
	for w: Array in stout:
		var a: Vector3 = w[0]
		var b: Vector3 = w[1]
		if b.y < CLEAR_M or a.distance_to(b) < 0.2:
			continue
		if a.y < CLEAR_M - 0.1:
			a = a.lerp(b, (CLEAR_M - 0.1 - a.y) / (b.y - a.y))
		var up := (b - a).normalized()
		var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		out.append([(a + b) * 0.5, Vector3(float(w[2]) * 2.0, a.distance_to(b), float(w[2]) * 2.0), false, Basis(side, up, side.cross(up)), true])
	return out


## One plant at one level. `groups`: role -> [hex or linear Color...]; `glows`: roles that glow -> true.
static func build(form: String, seed_v: int, params: Dictionary, groups: Dictionary, glows: Dictionary, level: int) -> Dictionary:
	var m: RefCounted = (load("res://world/nature/fine_flora.gd") as GDScript).new()
	m.set(&"sd", seed_v)
	m.set(&"p", params)
	m.set(&"lod", level)
	m.set(&"glow", glows)
	m.set(&"leaf_kind", LEAF if bool(params.get("turns", false)) else EVER)
	m.call(&"set_groups", groups)
	m.call(&"grow", form)
	return m.call(&"result")


## Half a metre of laid hedge (VoxelCraft.boundary_piece): twigs, a body of small dark leaves, new shoots along the top, a few
## flowers. Pieces overlap, so a run reads as one hedge. Mesh arrays, its foot at the origin.
static func hedge(variant: int, groups: Dictionary) -> Array:
	var m: RefCounted = (load("res://world/nature/fine_flora.gd") as GDScript).new()
	m.set(&"sd", 700 + variant)
	m.set(&"p", {"flowers": 1 if variant == 1 else 0, "top": 0.98 + 0.07 * float(posmod(variant, 3))})
	m.call(&"set_groups", groups)
	m.call(&"_hedge")
	return (m.call(&"result") as Dictionary)["arrays"]


func _hedge() -> void:
	var top := num("top", 1.0)
	stream(100)
	for i in 3:
		var at_p := Vector3(rr(-0.16, 0.16), 0.0, rr(-0.16, 0.16))
		limb(PackedVector3Array([at_p, at_p + Vector3(rr(-0.08, 0.08), 0.42, rr(-0.08, 0.08))]), PackedFloat32Array([0.030, 0.018]), "bark", 4)
	stream(200)
	crown(Vector3(0, 0.40, 0), Vector3(0.36, 0.30, 0.36), "leaf", 24.0, 0.15, 0.1, 0.60, 0.15, 0.82)
	crown(Vector3(rr(-0.04, 0.04), top - 0.32, rr(-0.04, 0.04)), Vector3(0.34, 0.32, 0.34), "leaf", 26.0, 0.14, 0.0, 0.60, 0.25, 1.05)
	stream(300)
	for i in 7:
		var o := Vector3(rr(-0.26, 0.26), top - 0.10, rr(-0.26, 0.26))
		leaf(o, Vector3(rr(-0.4, 0.4), 1.0, rr(-0.4, 0.4)), rr(0.12, 0.20), 0.06, Vector3.UP, col("new", r(), 0.9), col("new", r(), 1.2), 0.5)
	for i in int(num("flowers", 0.0)) * 9:
		var d := Vector3(rr(-1, 1), rr(0.0, 1.0), rr(-1, 1)).normalized()
		for k in 3:
			leaf(Vector3(0, top - 0.34, 0) + d * 0.35 + Vector3(rr(-1, 1), rr(-1, 1), rr(-1, 1)) * 0.02, Vector3(rr(-1, 1), 0.4, rr(-1, 1)), 0.05, 0.05, d, col("berry", r(), 1.0), col("berry", r(), 1.2), 0.3)


func grow(form: String) -> void:
	if form == "birch" and has("bark"):
		# The voxel birch keeps its scars in the bark's own shades; here they are marks on a white pole.
		var pale: Array = (g["bark"] as Array).filter(func(q: Color) -> bool: return q.get_luminance() > 0.28)
		if not pale.is_empty():
			g["bark"] = pale
	if form == "snag":
		if not has("moss"):                                 # one that still has its bark keeps the living tree's tone
			bark_gain = 0.62 if not has("ember") else 1.5   # bleached wood stands in the open sun
	elif form == "birch":
		bark_gain = 0.92
	match form:
		"round", "oak", "twisted": _broad()
		"birch": _birch()
		"spire", "pine": _spire()
		"windbent": _windbent()
		"snag": _snag()
		"weeping": _weeping()
		"bearded": _bearded()
		"knees": _knees()
		"stilts": _stilts()
		"flat_crown": _flat_crown()  # theme-lint: ok (a tree's crown)
		"palm": _palm()
		"tree_fern": _tree_fern()
		"buttress": _buttress()
		"cap": _cap()
		"mound", "thicket": _mound()
		"clump": _clump()
		"tangle": _tangle()
		"bigleaf": _bigleaf()
		"rounded", "tor", "rocks": _stones()
		"shards": _shards()
		"ice": _ice()
		"bedded": _bedded()
		"hoodoo": _hoodoo()
		"deadfall": _deadfall()
		"column": _column()
		"paddles": _paddles()
		"rosette": _rosette()
		"whips": _whips()
		"ferns": _ferns()


## Broadleaf trees of every build: height, crown width, how high the crown sits, how many limbs, how open it is.
func _broad() -> void:
	if HABITS.has(String(p.get("habit", ""))):
		_habit(HABITS[p["habit"]])
		return
	var h := num("height", 58.0) / 16.0 * num("stretch", 1.18)
	var cr := num("crown", 20.0) / 16.0  # theme-lint: ok (a tree's crown)
	var tall := num("tall", 1.0)
	var girth := num("girth", 0.15) * (0.6 + h * 0.16)
	stream(50)
	var lean := Vector3(r() - 0.5, 0, r() - 0.5) * h * num("tilt", 0.16)
	var bole := h * num("bole", 0.70)
	var moss := num("moss", 0.55)
	bark_skin = "furrow"
	var pts := trunk(bole, girth, girth * 0.55, lean, num("kink", 0.35), "bark", 8, 5 if h < 5.0 else 7, moss)
	roots(int(num("roots", 5.0)), girth * 2.6, girth, girth * 2.2, "bark", moss)
	var top := pts[pts.size() - 1]
	var limbs := int(num("limbs", num("branches", 4.0))) + 1
	var low := maxf(2.05, bole * num("fork", 0.60))
	var ends: Array = []
	stream(200)
	for i in limbs:
		var a := TAU * (float(i) + rr(-0.22, 0.22)) / float(limbs) + 0.7
		var t := lerpf(low / bole, 0.97, float(i) / maxf(float(limbs - 1), 1.0)) if bole > low else 0.95
		var from := along(pts, t)
		var reach := cr * rr(0.78, 1.12)
		var to := from + Vector3(cos(a) * reach, cr * tall * rr(0.30, 0.85) + 0.25, sin(a) * reach)
		bough(from, to, girth * 0.46, girth * 0.16, "bark", 5, rr(-0.05, 0.10), 3, 0.3)
		ends.append(to)
	bough(top, top + Vector3(rr(-0.2, 0.2), cr * tall * 0.75, rr(-0.2, 0.2)), girth * 0.5, girth * 0.16, "bark", 5, 0.0, 2)
	if lod == NEAR:
		stream(250)
		for i in limbs:
			var e: Vector3 = ends[i]
			var o := along(pts, 0.8)
			for j in 2:
				var a2 := atan2(e.z - o.z, e.x - o.x) + (0.85 if j == 0 else -0.85) + rr(-0.2, 0.2)
				var f2 := o.lerp(e, rr(0.65, 0.85))
				bough(f2, f2 + Vector3(cos(a2), rr(0.4, 0.9), sin(a2)) * cr * 0.45, girth * 0.18, girth * 0.06, "bark", 4, 0.0, 2)
	var dens := num("dens", 15.0)
	var size := num("leaf_m", 0.30)
	var droop := num("droop", 0.1)
	var wide := num("wide", 0.62)
	if num("bare", 0.0) < 1.0 and has("leaf"):
		stream(300)
		var ry := num("flat", 0.72)
		for i in ends.size():
			var gone := r() < num("bare", 0.0)
			var q := cr * rr(0.50, 0.68)
			var tone := rr(0.90, 1.08)
			var ce: Vector3 = (ends[i] as Vector3) + Vector3(0, q * 0.35, 0)
			ce.y = maxf(ce.y, CLEAR_M + q * ry * tall * 1.1)
			if not gone:
				crown(ce, Vector3(q, q * ry * tall, q), "leaf", dens, size, droop, wide, 0.5, tone)
		if num("bare", 0.0) < 0.5:
			var qt := cr * 0.76
			var ct := top + Vector3(0, cr * tall * 0.62, 0)
			ct.y = maxf(ct.y, CLEAR_M + qt * ry * tall * 1.2)
			crown(ct, Vector3(qt, qt * ry * tall * 1.1, qt), "leaf", dens, size, droop, wide, 0.5, 1.06)
	if has("berry") and lod == NEAR:
		stream(400)
		for i in int(900.0 * num("berries", 0.05)):
			var d := Vector3(rr(-1, 1), rr(-0.9, 0.7), rr(-1, 1)).normalized()
			var q2: Vector3 = (ends[int(r() * 0.999 * float(ends.size()))] as Vector3) + Vector3(0, cr * 0.25, 0) + d * cr * 0.62
			q2.y = maxf(q2.y, 1.9)
			for k in 2:
				var o2 := Vector3(rr(-1, 1), rr(-1, 1), rr(-1, 1)) * 0.07
				leaf(q2 + o2, Vector3(rr(-1, 1), -0.6, rr(-1, 1)), 0.085, 0.085, d, col("berry", r(), 1.0), col("berry", r(), 1.3), 0.6)
	if has("strand"):
		stream(500)
		for i in int(num("charms", 0.0)):
			var e3: Vector3 = ends[posmod(i, ends.size())]
			var s0 := e3 + Vector3(rr(-0.4, 0.4), 0.0, rr(-0.4, 0.4))
			var s1 := Vector3(s0.x, maxf(CLEAR_M, s0.y - rr(0.6, 1.3)), s0.z)
			if lod == NEAR:
				limb(PackedVector3Array([s0, s1]), PackedFloat32Array([0.012, 0.012]), "strand", 3)
			if has("bead") and lod != FAR:
				gem(s1, 0.07, 0.12, "bead", glow.has("bead"))


## A broadleaf by its habit: a bole that runs on up through the crown, limbs from it to every mass of leaf.
func _habit(hb: Dictionary) -> void:
	var h := num("height", 110.0) / 16.0
	var w := h * float(hb["wide"]) * num("spread", 1.0)
	var girth := h * num("stout", 0.034)
	var moss := num("moss", 0.55)
	stream(50)
	var bole := h * 0.86
	bark_skin = {"beech": "scar", "ash": "lattice"}.get(String(p.get("habit", "")), "furrow")
	airy = num("airy", 0.0) > 0.0
	var pts := trunk(bole, girth, girth * 0.26, Vector3(r() - 0.5, 0, r() - 0.5) * h * float(hb["lean"]) * 2.0, float(hb["kink"]) * h * 0.13, "bark", 9, 7, moss)
	roots(int(num("roots", 6.0)), girth * 2.4, girth, girth * 2.0, "bark", moss)
	var rings: Array = hb["rings"]
	var dens := num("dens", 14.0)
	var size := num("leaf_m", 0.30)
	var spots: Array = []                             # [centre, radius, tall, tone]
	stream(200)
	for k in rings.size():
		var rg: Array = rings[k]
		var turn := r() * TAU
		var count := int(rg[2])
		for i in count:
			var a := turn + TAU * (float(i) + rr(-0.22, 0.22)) / float(count)
			var y := h * (float(rg[0]) + rr(-0.035, 0.035))
			var stem := along(pts, y / bole)
			var out := w * float(rg[1]) * rr(0.82, 1.16)
			var q := w * float(rg[3]) * rr(0.86, 1.14)
			var ce := Vector3(stem.x + cos(a) * out, y, stem.z + sin(a) * out)
			var tall := float(rg[4])
			ce.y = maxf(ce.y, CLEAR_M + q * tall * 1.12)
			spots.append([ce, q, tall, lerpf(0.86, 1.08, float(k) / maxf(float(rings.size() - 1), 1.0)) * rr(0.94, 1.06)])
	# A tree at the wood's edge or alone in a field: a skirt of low boughs, and a crown the wind has been at (`skirt` boughs, `broken` 0..1).
	var broken := num("broken", 0.0)
	if broken > 0.0:
		stream(220)
		var kept: Array = []
		for i in spots.size():
			var s0: Array = spots[i]
			var gone := r() < broken * 0.32 and i > 0
			var size_k := rr(1.0 - broken * 0.8, 1.0 + broken * 0.55)
			var at := (s0[0] as Vector3) + Vector3(rr(-1, 1), rr(-0.4, 0.7), rr(-1, 1)) * w * broken * 0.42
			var q0 := float(s0[1]) * size_k
			at.y = maxf(at.y, CLEAR_M + q0 * float(s0[2]) * 1.12)
			if not gone:
				kept.append([at, q0, s0[2], s0[3]])
		spots = kept
	var skirt := int(num("skirt", 0.0))
	if skirt > 0:
		stream(230)
		var turn2 := r() * TAU
		for i in skirt:
			var a4 := turn2 + TAU * (float(i) + rr(-0.35, 0.35)) / float(skirt)
			var q4 := w * rr(0.17, 0.30)
			var out4 := w * rr(0.62, 1.04)
			var y4 := CLEAR_M + q4 * 0.52 + rr(0.0, 0.10) * h
			var st := along(pts, y4 / bole)
			spots.append([Vector3(st.x + cos(a4) * out4, y4, st.z + sin(a4) * out4), q4, 0.46, rr(0.80, 0.94)])
	stream(240)
	var limbs := 0
	for s: Array in spots:
		var ce2: Vector3 = s[0]
		var axis := along(pts, clampf(ce2.y / bole, 0.0, 1.0))
		var off := Vector2(ce2.x - axis.x, ce2.z - axis.z).length()
		if off < w * 0.12:
			continue
		limbs += 1
		if lod != NEAR and posmod(limbs, 2) == 0:
			continue
		stream(240 + limbs)
		var from_y := clampf(ce2.y - off * float(hb["up"]) - h * 0.03, h * float(hb["stem"]), bole * 0.98)
		bough(along(pts, from_y / bole), ce2 - Vector3(0, float(s[1]) * 0.15, 0), girth * lerpf(0.52, 0.22, from_y / bole), girth * 0.07, "bark", 5, rr(-0.06, 0.05) if float(hb["up"]) < 1.0 else rr(-0.10, -0.03), 3, 0.3)
	if num("bare", 0.0) >= 1.0 or not has("leaf"):
		return
	stream(300)
	for s2: Array in spots:
		var q2: float = s2[1]
		crown(s2[0], Vector3(q2, q2 * float(s2[2]), q2), "leaf", dens, size, num("droop", 0.1), num("wide_leaf", 0.62), 0.5, float(s2[3]))
	if has("berry") and lod == NEAR:
		stream(400)
		for i in int(900.0 * num("berries", 0.05)):
			var s3: Array = spots[int(r() * 0.999 * float(spots.size()))]
			var d := Vector3(rr(-1, 1), rr(-0.7, 0.5), rr(-1, 1)).normalized()
			var at2: Vector3 = (s3[0] as Vector3) + Vector3(d.x, d.y * float(s3[2]), d.z) * float(s3[1])
			at2.y = maxf(at2.y, CLEAR_M)
			for j in 2:
				leaf(at2 + Vector3(rr(-1, 1), rr(0, 1), rr(-1, 1)) * 0.07, Vector3(rr(-1, 1), -0.6, rr(-1, 1)), 0.09, 0.09, d, col("berry", r(), 1.0), col("berry", r(), 1.3), 0.6)


## Silver birch: slim pale poles with dark scars, twigs that hang, small light leaves.
func _birch() -> void:
	var h := num("height", 90.0) / 16.0 * 1.12
	var girth := 0.115 + h * 0.008
	stream(50)
	bark_skin = "dash" if has("mark") else ""
	airy = true
	var pts := trunk(h, girth, 0.028, Vector3(r() - 0.5, 0, r() - 0.5) * 1.5, 0.30, "bark", 7, 9, 0.0)
	roots(4, girth * 2.0, girth * 1.05, girth * 1.6, "bark", 0.0)            # of its own pale wood: dark ones stood round it like a trivet
	stream(200)
	const NB := 9
	var bare := num("bare", 0.0)               # in its winter: 1 = twigs that hang and a last leaf, 2 = sprays that reach up
	for i in NB:
		var f := float(i) / float(NB - 1)
		var from := along(pts, lerpf(0.44, 0.97, f))
		var a := 2.4 * float(i) + rr(-0.3, 0.3)
		var reach := lerpf(1.25, 0.35, f) * rr(0.8, 1.15)
		var to := from + Vector3(cos(a) * reach, reach * 0.72, sin(a) * reach)
		bough(from, to, 0.038, 0.014, "bark", 4, 0.08, 2)
		var q := lerpf(0.72, 0.46, f) * rr(0.85, 1.15)
		if bare > 0.0:
			if bare > 1.5:
				_twigs(from, to, q)
			else:
				_bare_spray(from, to, a, q)
			continue
		to.y = maxf(to.y, CLEAR_M + q * 1.0)
		crown(to, Vector3(q, q * 0.92, q), "leaf", 22.0, 0.17, 0.55, 0.66, 0.7, rr(0.95, 1.12))
	if bare > 0.0:
		if bare > 1.5:
			_twigs(pts[pts.size() - 2], pts[pts.size() - 1], 0.6)
			return
		var top := pts[pts.size() - 1]
		for i in 3:
			_bare_spray(top - Vector3(0, 0.5, 0), top + Vector3(cos(2.1 * float(i)) * 0.22, 0.45, sin(2.1 * float(i)) * 0.22), 2.1 * float(i), 0.40)
		return
	crown(pts[pts.size() - 1] + Vector3(0, 0.1, 0), Vector3(0.42, 0.62, 0.42), "leaf", 22.0, 0.17, 0.5, 0.66, 0.7, 1.12)


## A birch's bough in winter: thin dark twigs that fork off it and hang at their ends, and a last yellow leaf here and there.
func _bare_spray(from: Vector3, to: Vector3, a: float, q: float) -> void:
	var n := 7 if lod == NEAR else (5 if lod == MID else 3)
	for k in n:
		var o := from.lerp(to, rr(0.35, 1.0))
		var b := a + rr(-1.1, 1.1)
		var d := Vector3(cos(b) * rr(0.5, 1.0), rr(0.25, 0.95), sin(b) * rr(0.5, 1.0)) * q * 1.25
		var e := o + d
		if lod == FAR:                                      # a haze of twigs: slim blades, no wood thinner than a pixel
			var c := col("twig", r(), 1.15)
			var side := d.cross(Vector3.UP).normalized() * 0.055
			tri(o - side, e, o + side, Vector3(d.x, 0.4, d.z).normalized(), c, c, c, Vector3.ZERO, WOOD, Vector2.ZERO, true)
			continue
		bough(o, e, 0.013, 0.006, "twig", 3, 0.06, 2)
		for h in (3 if lod == NEAR else 1):
			var g := o.lerp(e, rr(0.45, 1.0))
			var tip := g + Vector3(cos(b) * rr(0.02, 0.16), -rr(0.18, 0.46), sin(b) * rr(0.02, 0.16))
			var c2 := col("twig", r(), 1.0)
			var s2 := Vector3(-sin(b), 0, cos(b)) * (0.007 if lod == NEAR else 0.014)
			tri(g - s2, tip, g + s2, Vector3(cos(b), 0.3, sin(b)).normalized(), c2, c2, c2, Vector3.ZERO, WOOD, Vector2.ZERO, true)
			if r() < num("last", 0.0) * 0.6:
				leaf(tip, Vector3(rr(-0.4, 0.4), -1.0, rr(-0.4, 0.4)), 0.10 if lod == NEAR else 0.16, 0.07, Vector3(cos(b), 0.5, sin(b)).normalized(), col("leaf", r(), 0.9), col("leaf", r(), 1.15), 0.7)
## A bough in winter: it forks into a spray of thin twigs `q` long, each with a shorter one from its middle.
func _twigs(from: Vector3, to: Vector3, q: float) -> void:
	var on := (to - from).normalized()
	var n := 3 if lod == FAR else 6
	for k in n:
		var a := TAU * (float(k) + rr(-0.3, 0.3)) / float(n)
		var side := on.cross(Vector3.UP)
		side = Vector3.RIGHT if side.length() < 0.1 else side.normalized()
		var out := side.rotated(on, a)
		var root := from.lerp(to, rr(0.55, 1.0))
		var tip := root + (on * rr(0.6, 1.0) + out * rr(0.45, 0.8) + Vector3(0, 0.18, 0)) * q
		bough(root, tip, 0.030 if lod == FAR else 0.015, 0.006, "bark", 3, 0.05, 1)
		if lod != FAR:
			var mid := root.lerp(tip, rr(0.35, 0.6))
			bough(mid, mid + (on * rr(0.2, 0.6) - out * rr(0.1, 0.5) + Vector3(0, 0.15, 0)) * q * 0.7, 0.010, 0.005, "bark", 3, 0.03, 1)


## Conifers: whorls of drooping fronds that shorten to a spire. Data: height, width, tiers, droop, snow, taper.
func _spire() -> void:
	var h := num("height", 110.0) / 16.0 * 1.10
	var w := num("width", 20.0) / 16.0 * 1.18
	var tiers := int(num("tiers", 9.0)) + 2
	var droop := num("droop", 1.2)
	var bole := maxf(2.05, h * num("bole", 0.22))
	var girth := (0.12 + h * 0.013) * num("stout", 1.0)
	var taper := num("taper", 1.0)
	var snow := num("snow", 0.0) if has("snow") else 0.0
	var gaps := num("gaps", 0.0)                         # how thin the lowest whorls have grown
	tiers = maxi(tiers, int((h - bole) / 0.40))          # no gaps: a frond hides the root of the one above
	w = maxf(w, h * 0.17 if taper > 0.7 else h * 0.075)
	stream(50)
	bark_skin = "plate"
	var pts := trunk(h, girth, 0.02, Vector3(r() - 0.5, 0, r() - 0.5) * 0.5, 0.10, "bark", 7, 6, 0.35)
	if num("roots", 1.0) > 0.0:                          # none: it stands on its cut, and may come down
		roots(5, girth * 2.2, girth, girth * 1.6, "bark", 0.5)
	stream(200)
	if lod == FAR:
		const RINGS := 6
		const SIDES := 8                                     # every other one a bough's tip, the ones between drawn in
		for i in RINGS:
			var t := float(i) / float(RINGS)
			var y0 := lerpf(bole - 0.1, h, t)
			var pk := Vector3(0, minf(lerpf(bole, h, t + 1.6 / float(RINGS)), h + 0.1), 0)
			var q := w * pow(1.0 - t, taper) * 0.94 + 0.10
			var rim: Array[Vector3] = []
			var turn_f := r() * TAU
			for s in SIDES:
				var a1 := turn_f + TAU * (float(s) + rr(-0.2, 0.2)) / float(SIDES)
				var tip_f := posmod(s, 2) == 0
				var q1 := q * (rr(0.92, 1.12) if tip_f else rr(0.62, 0.74))
				rim.append(Vector3(cos(a1) * q1, y0 - (0.16 * droop * q * rr(0.7, 1.4) if tip_f else -0.10 * q), sin(a1) * q1))
			for s in SIDES:
				var lo1 := rim[s]
				var lo2 := rim[(s + 1) % SIDES]
				var m := (lo1 + lo2) * 0.5
				var nm := Vector3(m.x, 0.0, m.z).normalized()
				nm = Vector3(nm.x, 0.55, nm.z).normalized()
				var h2 := r()
				var cc := col("snow", h2, 1.0) if h2 < snow * 0.8 else col("needle", h2, 0.95)
				var hi := Color(cc.r * 0.62, cc.g * 0.62, cc.b * 0.62, 0.0)       # in under the whorl above: dark, and no snow
				cc.a = 0.60
				tri(lo1, pk, lo2, nm, cc, hi, cc, Vector3(0.2, 0.1, 0.2), LEAF - 0.25, Vector2(m.x, m.z), true)      # 0.75: a side of many boughs, for the shader's snow
		return
	for i in tiers:
		var t := float(i) / float(tiers)
		var y := lerpf(bole, h * 0.97, float(i) / float(maxi(tiers - 1, 1)))
		var q := w * pow(1.0 - t, taper * 0.82) * rr(0.86, 1.12) + 0.13
		var nf := int(clampf(5.0 + q * 5.5, 5.0, 12.0) * (1.0 if lod == NEAR else 0.62))
		var o := along(pts, y / h)
		var turn := r() * TAU
		var lit := lerpf(0.80, 1.14, t)
		for k in nf:
			if gaps > 0.0 and r() < gaps * (1.0 - t * 1.7):
				continue
			var a := turn + TAU * (float(k) + rr(-0.25, 0.25)) / float(nf)
			var u := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-u.z, 0, u.x)
			var l := q * rr(0.82, 1.16)
			var up := rr(-0.20, 0.20)                       # fronds of a whorl leave the bole at their own heights
			var root_p := o + Vector3(0, 0.16 * l + up, 0)
			var tip := o + u * l + Vector3(0, up - (0.16 + 0.17 * droop) * l, 0)
			tip.y = maxf(tip.y, 1.92)
			var nm := (u * 0.55 + Vector3(0, 1.0, 0)).normalized()
			var hh := r()
			var c0 := col("needle", hh, 0.62 * lit)
			var c1 := col("needle", hh, 1.18 * lit)
			if r() < snow:
				c1 = col("snow", hh, 1.0)
				c0 = c0.lerp(c1, 0.55)
			var open := 0.62 + 0.35 * t
			# The frond: a broad folded blade with side sprays, like a feather laid over the one below.
			leaf(root_p, tip - root_p, root_p.distance_to(tip), l * (0.56 if lod == NEAR else 0.95), nm, c0, c1, 0.4, open, false, -0.10)
			if lod == NEAR and l > 0.30:
				for s: float in [-1.0, 1.0]:
					for m in (2 if l > 0.7 else 1):
						var f := root_p.lerp(tip, 0.36 + 0.30 * float(m))
						var sl := l * (0.46 - 0.12 * float(m))
						leaf(f, u * 0.75 + side * s * 0.85 + Vector3(0, -0.10 * droop, 0), sl, sl * 0.46, nm, c0, c1, 0.45, open, false, -0.10)
	# Young needles sheathe the upper bole, so no bare pole stands out of the crown.
	var skin_from := h * 0.62
	var tip_at := pts[pts.size() - 1] + Vector3(0, 0.12, 0)
	for k in 5:
		var b1 := TAU * float(k) / 5.0
		var b2 := b1 + TAU / 5.0
		var low := along(pts, 0.62)
		var rs := girth * 0.62 + 0.05
		var u1 := Vector3(cos(b1), 0, sin(b1))
		var u2 := Vector3(cos(b2), 0, sin(b2))
		low.y = skin_from
		tri(low + u1 * rs, tip_at, low + u2 * rs, (u1 + u2 + Vector3(0, 0.4, 0)).normalized(), col("needle", 0.3, 0.62), col("needle", 0.6, 1.05), col("needle", 0.3, 0.62), Vector3(0.0, 0.05, 0.0), LEAF, Vector2.ZERO, true)
	for k in 4:
		var a3 := TAU * float(k) / 4.0
		leaf(pts[pts.size() - 1] - Vector3(0, 0.42, 0), Vector3(cos(a3) * 0.13, 1, sin(a3) * 0.13), 0.66, 0.11, Vector3(cos(a3), 0.3, sin(a3)).normalized(),
			col("needle", 0.5, 0.8), col("snow" if snow > 0.0 else "needle", 0.5, 1.1), 0.4)


## Pines the wind has shaped: a leaning trunk and flat pads of needles thrown to one side.
func _windbent() -> void:
	var h := num("height", 60.0) / 16.0 * 1.15
	var reach := num("reach", 26.0) / 16.0
	var cr := num("crown", 14.0) / 16.0  # theme-lint: ok (a tree's crown)
	var girth := 0.12 + h * 0.018
	var pts := trunk(h, girth, girth * 0.35, Vector3(reach, 0, reach * 0.25), 0.4, "bark", 7, 7, 0.2)
	roots(4, girth * 2.8, girth, girth * 1.8, "bark", 0.3)
	stream(200)
	const PADS := 6
	for i in PADS:
		var from := along(pts, lerpf(0.52, 1.0, float(i) / float(PADS - 1)))
		var a := rr(-0.9, 0.9)
		var to := from + Vector3(cos(a) * reach * 0.62, rr(0.08, 0.4), sin(a) * reach * 0.75)
		bough(from, to, girth * 0.34, girth * 0.12, "bark", 4, 0.06, 2)
		var q := cr * rr(0.75, 1.15)
		var low := CLEAR_M if h > 3.2 else 0.5
		crown(Vector3(to.x, maxf(to.y + 0.1, low + q * 0.45), to.z), Vector3(q * 1.25, q * 0.42, q), "leaf", 24.0, 0.24, -0.5, 0.34, 0.4, rr(0.92, 1.12))
	if has("dead"):
		for i in 3:
			var f := along(pts, rr(0.35, 0.6))
			bough(f, f + Vector3(-rr(0.2, 0.6), rr(0.1, 0.5), rr(-0.6, 0.6)), 0.04, 0.012, "dead", 4, 0.0, 2)


## Standing dead wood: bleached or charred, bare crooked arms.
func _snag() -> void:
	var h := num("height", 60.0) / 16.0 * 1.15
	var girth := (0.17 + h * 0.022) * num("thick", 1.0)
	var broken := num("snapped", 0.0) > 0.0
	var moss := 0.9 if has("moss") else 0.0
	if moss > 0.0:
		bark_skin = "furrow"
	stream(50)
	var pts := trunk(h, girth, girth * (0.74 if broken else 0.32), Vector3(r() - 0.5, 0, r() - 0.5) * h * 0.28, 0.18 if broken else 0.5, "bark", 7, 5 if broken else 8, moss)
	roots(int(num("roots", 4.0)) + 1, girth * 2.8, girth, girth * 1.7, "bark", moss)
	stream(200)
	var arms := int(num("arms", 7.0))
	if broken:                                              # the storm broke it: long splinters on the side that held last
		var top := pts[pts.size() - 1]
		for i in 6:
			var b := TAU * float(i) / 6.0
			var foot := top + Vector3(cos(b), 0, sin(b)) * girth * 0.36
			var up := girth * lerpf(0.5, 3.0, pow(0.5 + 0.5 * cos(b - 0.9), 2.0)) * rr(0.75, 1.2)
			bough(foot - Vector3(0, girth * 0.5, 0), foot + Vector3(cos(b) * 0.03, up, sin(b) * 0.03), girth * 0.40, 0.012, "bark", 5, 0.0, 2)
	for i in arms:
		var t := lerpf(0.42, 0.98 if not broken else 0.80, float(i) / float(maxi(arms - 1, 1)))
		var from := along(pts, t)
		var a := 2.4 * float(i) + rr(-0.4, 0.4)
		var l := lerpf(1.45, 0.55, t) * rr(0.7, 1.2)
		var el := from + Vector3(cos(a) * l * 0.62, l * rr(0.10, 0.35), sin(a) * l * 0.62)
		var to := el + Vector3(cos(a + 0.6) * l * 0.42, l * rr(0.45, 0.75), sin(a + 0.6) * l * 0.42)
		bough(from, el, girth * 0.36, girth * 0.22, "bark", 5, 0.0, 2)
		bough(el, to, girth * 0.22, 0.012, "bark", 4, 0.0, 2)
		if lod == NEAR:
			var keep := _k
			bough(el, el + Vector3(cos(a - 0.8), 0.35, sin(a - 0.8)) * l * 0.45, girth * 0.14, 0.008, "bark", 3, 0.0, 2)
			_k = keep
		if has("leaf") and posmod(i, 2) == 0 and (i >> 1) < int(num("tufts", 0.0)):
			crown(to, Vector3(0.46, 0.26, 0.46), "leaf", 26.0, 0.17, -0.2, 0.42, 0.4)
	if has("ember") and lod != FAR:
		stream(400)
		for i in 34:                                        # live coals in the cracks of the bark
			var t2 := rr(0.02, 0.85)
			var q := along(pts, t2)
			var rad := lerpf(girth, girth * 0.32, pow(t2, 0.85)) * 1.08
			var a2 := r() * TAU
			var u := Vector3(cos(a2), 0, sin(a2))
			var s := Vector3(-u.z, 0, u.x) * rr(0.012, 0.035)
			var cc := col("ember", r(), 1.0)
			tri(q + u * rad - s, q + u * rad + s, q + u * rad + Vector3(0, rr(0.06, 0.20), 0), u, cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO, true, true)


## Willow: a stout bole, arching limbs, curtains of long leaves to a little over a rider's head.
func _weeping() -> void:
	var h := num("height", 84.0) / 16.0
	var rise := num("rise", 1.0)
	var wide := num("spread", 1.0)
	const G := 0.30
	stream(50)
	airy = true
	bark_skin = "furrow"
	var side := TAU * r()
	var lean := Vector3(cos(side), 0.0, sin(side)) * num("lean", 0.4)
	var pts := trunk(h * 0.62, G, G * 0.6, lean, 0.4, "bark", 8, 5, 0.8)
	roots(6, 0.8, G, 0.55, "bark", 0.8)
	stream(200)
	# A high uneven dome: a ring of boughs, each at its own height and lower on the side it leans to, a heart, and a few
	# boughs that rise above it all.
	var masses: Array[Vector3] = []
	var sizes: Array[Vector3] = []
	var top := pts[pts.size() - 1]
	for i in 6:
		var a := TAU * (float(i) + rr(-0.28, 0.28)) / 6.0
		var reach := rr(1.05, 1.85) * wide
		var to := top + Vector3(cos(a) * reach, rr(0.25, 1.15) * rise - 0.35 * cos(a - side), sin(a) * reach)
		bough(along(pts, rr(0.72, 1.0)), to, G * 0.36, G * 0.10, "bark", 5, 0.12, 3)
		masses.append(to)
		sizes.append(Vector3(0.92, rr(0.48, 0.68), 0.92) * rr(0.88, 1.10))
	masses.append(top + Vector3(0, 1.30 * rise, 0) - lean * 0.2)
	sizes.append(Vector3(1.12 * wide, 0.86, 1.12 * wide))
	for i in int(num("risers", 3.0)):
		var a := side + PI + TAU * (float(i) + rr(-0.3, 0.3)) / maxf(num("risers", 3.0), 1.0)
		var to := top + Vector3(cos(a) * rr(0.35, 0.95) * wide, (1.95 + 0.55 * float(i) * r()) * rise, sin(a) * rr(0.35, 0.95) * wide)
		bough(pts[pts.size() - 1], to, G * 0.34, G * 0.08, "bark", 5, 0.05, 3)
		masses.append(to)
		sizes.append(Vector3(0.66, 0.60, 0.66) * rr(0.85, 1.15))
	stream(300)
	for i in masses.size():
		crown(masses[i], sizes[i], "leaf", 12.0, 0.30, 0.8, 0.34, 0.5, 1.1 if i > 6 else 1.0)
	stream(400)
	# The strands hang from the masses' own rims: long ones off the ring, short falls off the boughs above, so the crown comes
	# down in steps.
	var strands := int(num("strands", 34.0)) * (3 if lod == NEAR else 1)
	for i in strands:
		var m := posmod(i, 6) if posmod(i, 4) != 3 else 7 + posmod(i / 4, maxi(masses.size() - 7, 1))
		m = mini(m, masses.size() - 1)
		var high := m > 5
		var out := atan2(masses[m].z - top.z, masses[m].x - top.x)
		var a := out + rr(-1.5, 1.5)
		var x := masses[m].x + cos(a) * sizes[m].x * rr(0.55, 1.02)
		var z := masses[m].z + sin(a) * sizes[m].z * rr(0.55, 1.02)
		var y0 := masses[m].y + rr(-0.20, 0.15)
		var y1 := y0 - rr(0.9, 1.7) if high else rr(1.55, 2.75)
		if y0 - y1 < 0.3:
			continue
		var u := Vector3(cos(a), 0.25, sin(a)).normalized()
		var hh := r()
		if lod == FAR:
			leaf(Vector3(x, y0, z), Vector3(0, -1, 0), y0 - y1, 0.55, u, col("strand", hh, 0.85), col("strand", hh, 1.0), 0.7, 0.8)
			continue
		var sz := 0.34 if lod == NEAR else 0.72
		var steps := int((y0 - y1) / (0.20 if lod == NEAR else 0.5)) + 1
		for k in steps:
			var f := float(k) / float(steps)
			var tw := a + (1.1 if posmod(k, 2) == 0 else -1.1)
			leaf(Vector3(x, lerpf(y0, y1, f), z), Vector3(cos(tw) * 0.36, -1.0, sin(tw) * 0.36), sz, sz * 0.26, u, col("strand", hh, 0.76 + 0.2 * f), col("strand", hh, 1.0 + 0.2 * f), 0.4 + 0.5 * f, 0.85)


## Many-stemmed trees hung with moss (laurel).
func _bearded() -> void:
	var stems := int(num("stems", 3.0))
	var h := num("height", 66.0) / 16.0
	var cr := num("crown", 15.0) / 16.0 * 1.25  # theme-lint: ok (a tree's crown)
	stream(200)
	var ends: Array = []
	for i in stems:
		var a := TAU * (float(i) + rr(-0.2, 0.2)) / float(stems)
		var u := Vector3(cos(a), 0, sin(a))
		var pts := PackedVector3Array([u * 0.10 - Vector3(0, 0.1, 0), u * 0.28 + Vector3(0, h * 0.35, 0), u * 0.75 + Vector3(0, h * 0.72, 0), u * 1.05 + Vector3(0, h, 0)])
		limb(pts, PackedFloat32Array([0.20, 0.15, 0.11, 0.06]), "bark", 7, 0.25, 0.9)
		ends.append(pts[3])
		ends.append(pts[2] + Vector3(-u.z, 0.5, u.x) * 0.9)
		bough(pts[2], ends[ends.size() - 1], 0.08, 0.03, "bark", 4, 0.0, 2)
	stream(300)
	for e: Vector3 in ends:
		var q := cr * rr(0.8, 1.05)
		crown(Vector3(e.x, maxf(e.y, CLEAR_M + q * 0.76), e.z), Vector3(q, q * 0.68, q), "leaf", 17.0, 0.27, 0.15, 0.42, 0.45, rr(0.92, 1.1))
	if has("beard") and lod != FAR:
		stream(400)
		for i in int(num("beards", 30.0)) * (2 if lod == NEAR else 1):
			var e2: Vector3 = ends[posmod(i, ends.size())]
			var a := r() * TAU
			var q2 := cr * rr(0.3, 0.95)
			var y0 := maxf(e2.y - 0.1, 2.6)
			leaf(Vector3(e2.x + cos(a) * q2, y0, e2.z + sin(a) * q2), Vector3(0, -1, 0), minf(rr(0.3, 0.85), y0 - 1.9), 0.10, Vector3(cos(a), 0.2, sin(a)), col("beard", r(), 0.8), col("beard", r(), 1.05), 0.8, 0.8)


## Swamp trees on stilt roots, thin crowns in tiers.
func _knees() -> void:
	var h := num("height", 96.0) / 16.0
	stream(50)
	var pts := trunk(h, 0.24, 0.05, Vector3(r() - 0.5, 0, r() - 0.5) * 0.9, 0.35, "bark", 7, 7, 0.9)
	stream(120)
	var knees := int(num("knees", 7.0))
	for i in (knees if lod != FAR else 0):
		var a := TAU * (float(i) + rr(-0.2, 0.2)) / float(knees)
		var u := Vector3(cos(a), 0, sin(a))
		limb(PackedVector3Array([Vector3(0, rr(0.7, 1.15), 0), u * 0.42 + Vector3(0, rr(0.55, 0.8), 0), u * rr(0.75, 1.05) - Vector3(0, 0.12, 0)]), PackedFloat32Array([0.10, 0.075, 0.05]), "bark", 4, 0.2, 0.8)
	stream(200)
	for i in 8:
		var t := lerpf(0.42, 1.0, float(i) / 7.0)
		var from := along(pts, t)
		var a := 2.4 * float(i) + rr(-0.3, 0.3)
		var l := lerpf(1.15, 0.25, t) * rr(0.8, 1.2)
		var to := from + Vector3(cos(a) * l, 0.18, sin(a) * l)
		bough(from, to, 0.06, 0.02, "bark", 4, 0.0, 2)
		var q := lerpf(0.82, 0.52, t) * rr(0.85, 1.15)
		crown(Vector3(to.x, maxf(to.y, CLEAR_M + q * 0.55), to.z), Vector3(q, q * 0.46, q), "leaf", 19.0, 0.23, 0.2, 0.55, 0.5, rr(0.95, 1.25))
		if has("moss") and lod == NEAR:
			var keep := _k
			for k in 4:
				var b := r() * TAU
				var y0 := maxf(to.y - 0.1, 2.5)
				leaf(Vector3(to.x + cos(b) * q * 0.6, y0, to.z + sin(b) * q * 0.6), Vector3(0, -1, 0), rr(0.25, 0.6), 0.08, Vector3(cos(b), 0.2, sin(b)), col("moss", r(), 0.9), col("moss", r(), 1.2), 0.8, 0.7)
			_k = keep


## Mangroves: a bole that begins above the water on arched prop roots, spread like the ribs of an umbrella, under a dense low dome.
func _stilts() -> void:
	var h := num("height", 92.0) / 16.0
	var up := num("up", 1.45)                        # where the roots meet the bole
	stream(50)
	var lean := Vector3(r() - 0.5, 0, r() - 0.5) * 0.7
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	for i in 6:
		var t := float(i) / 5.0
		pts.append(Vector3(0, lerpf(up - 0.15, h, t), 0) + lean * t * t + Vector3(r() - 0.5, 0, r() - 0.5) * 0.18 * t)
		rad.append(lerpf(0.17, 0.05, t))
	limb(pts, rad, "bark", 7, 0.2)
	stream(120)
	var count := int(num("props", 11.0)) if lod != FAR else 5
	for i in count:
		var a := TAU * (float(i) + rr(-0.28, 0.28)) / float(count)
		var u := Vector3(cos(a), 0, sin(a))
		var y := up + rr(-0.12, 0.5)
		var far_out := rr(0.65, 1.35)
		var bend := u.cross(Vector3.UP) * rr(-0.12, 0.12)
		limb(PackedVector3Array([Vector3(0, y, 0) + u * 0.04, u * far_out * 0.42 + bend + Vector3(0, y * 0.88, 0), u * far_out * 0.80 + bend + Vector3(0, y * 0.46, 0), u * far_out - Vector3(0, 0.16, 0)]),
			PackedFloat32Array([0.085, 0.07, 0.055, 0.045]), "bark", 5, 0.12)
	stream(200)
	for i in 9:
		var t := lerpf(0.38, 0.98, float(i) / 8.0)
		var from := along(pts, t)
		var a := 2.4 * float(i) + rr(-0.3, 0.3)
		var l := lerpf(1.75, 0.25, t) * rr(0.8, 1.2)
		var to := from + Vector3(cos(a) * l, rr(0.25, 0.5), sin(a) * l)
		bough(from, to, 0.065, 0.022, "bark", 4, 0.04, 2)
		var q := lerpf(1.30, 0.85, t) * rr(0.9, 1.1)
		crown(Vector3(to.x, maxf(to.y, CLEAR_M + q * 0.7), to.z), Vector3(q, q * 0.62, q), "leaf", 21.0, 0.21, 0.05, 0.6, 0.4, rr(0.9, 1.15))
		if lod == NEAR and i % 2 == 0:               # an air root let down from the bough, over a rider's head
			var drop := from.lerp(to, 0.7)
			var end := maxf(CLEAR_M + 0.1, drop.y - rr(0.5, 1.1))
			if end < drop.y - 0.2:
				limb(PackedVector3Array([drop, Vector3(drop.x + rr(-0.05, 0.05), end, drop.z + rr(-0.05, 0.05))]), PackedFloat32Array([0.018, 0.010]), "bark", 3)


## Acacias: a forked bole under one flat, wide table of leaf.
func _flat_crown() -> void:
	var h := num("height", 58.0) / 16.0 * 1.25
	var sp := num("spread", 28.0) / 16.0 * 1.2
	stream(50)
	var pts := trunk(h * 0.55, 0.20, 0.13, Vector3(r() - 0.5, 0, r() - 0.5) * 0.9, 0.3, "bark", 7, 4, 0.0)
	roots(4, 0.5, 0.18, 0.35, "bark", 0.0)
	stream(200)
	var top := pts[pts.size() - 1]
	for i in 7:
		var a := TAU * (float(i) + rr(-0.25, 0.25)) / 7.0
		var q := sp * (rr(0.45, 0.9) if i > 0 else 0.1)
		var to := Vector3(top.x + cos(a) * q, h + rr(-0.15, 0.15), top.z + sin(a) * q)
		bough(top, to, 0.10, 0.03, "bark", 5, -0.10, 3)
		crown(to + Vector3(0, 0.12, 0), Vector3(sp * 0.46, 0.27, sp * 0.46), "leaf", 24.0, 0.20, -0.3, 0.42, 0.45, rr(0.92, 1.12))


## Palms: a ringed, leaning trunk and long fronds, each a rib with leaflets.
func _palm() -> void:
	var h := num("height", 118.0) / 16.0 * 0.92
	var ln := num("lean", 18.0) / 16.0
	stream(50)
	var a0 := r() * TAU
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	for i in 11:
		var t := float(i) / 10.0
		pts.append(Vector3(cos(a0) * ln * t * t, -0.1 if i == 0 else h * t, sin(a0) * ln * t * t))
		rad.append(lerpf(0.21, 0.12, t) * (1.35 if i == 0 else (1.08 if posmod(i, 2) == 0 else 0.92)))
	limb(pts, rad, "bark", 7, 0.05)
	var top := pts[pts.size() - 1]
	stream(200)
	_fronds(top, int(num("fronds", 9.0)) + 5, rr(1.9, 2.3), 0.85, "leaf", 0.55)
	if has("fruit") and lod == NEAR:
		for i in 18:
			var a := r() * TAU
			gem(top + Vector3(cos(a) * 0.20, -0.18 - r() * 0.25, sin(a) * 0.20), 0.05, 0.06, "fruit", false)


func _fronds(top: Vector3, count: int, length: float, rise: float, role: String, wide: float) -> void:
	for i in count:
		var a := TAU * 0.382 * float(i) + r() * 0.2
		var u := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-u.z, 0, u.x)
		var up := rise * lerpf(1.0, 0.15, float(posmod(i, 5)) / 4.0)
		var l := length * rr(0.82, 1.1)
		var hh := r()
		var steps := 9 if lod == NEAR else 4
		var prev := top
		for k in range(1, steps + 1):
			var t := float(k) / float(steps)
			var q := top + u * l * (t - 0.12 * t * t) + Vector3(0, l * (up * t - (up + 0.42) * t * t), 0)
			q.y = maxf(q.y, 1.9)
			var w := l * wide * 0.62 * sin(PI * minf(0.10 + t * 0.86, 1.0))
			var nm := (Vector3.UP + u * t * 0.7).normalized()
			if lod == FAR:
				leaf(prev, q - prev, prev.distance_to(q) * 1.3, w * 0.9, nm, col(role, hh, 0.8), col(role, hh, 1.1), 0.5, 0.9)
			else:
				leaf(prev, q - prev, prev.distance_to(q) * 1.15, 0.07, nm, col(role, hh, 0.7), col(role, hh, 0.9), 0.3 + 0.5 * t, 0.9)
				for s: float in [-1.0, 1.0]:
					leaf(q, side * s + u * 0.55 - Vector3(0, 0.28, 0), w, w * (0.20 if lod == NEAR else 0.5), nm, col(role, hh, 0.78), col(role, hh, 1.2), 0.35 + 0.55 * t, 0.95)
			prev = q


func _tree_fern() -> void:
	var h := maxf(num("height", 62.0) / 16.0 * 0.85, 2.3)
	var pts := trunk(h, 0.17, 0.11, Vector3(0.25, 0, 0.1), 0.15, "bark", 7, 5, 0.4)
	stream(200)
	_fronds(pts[pts.size() - 1], int(num("fronds", 11.0)) + 3, 1.75, 0.75, "leaf", 0.62)


## Jungle giants: fins at the foot, a tall clean bole, crowns in storeys, lianas.
func _buttress() -> void:
	var h := num("height", 200.0) / 16.0
	stream(50)
	var pts := trunk(h, 0.46, 0.22, Vector3(r() - 0.5, 0, r() - 0.5) * 1.2, 0.35, "bark", 9, 9, 0.5)
	stream(120)
	var fins := int(num("fins", 5.0))
	for i in fins:
		var a := TAU * (float(i) + rr(-0.2, 0.2)) / float(fins)
		var u := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-u.z, 0, u.x)
		var l := rr(1.0, 1.5)
		for sg: float in [-1.0, 1.0]:
			var cc := col("bark", r(), 1.45)
			cc.a = 0.7
			var th := s * sg * 0.075
			tri(u * 0.3 + th + Vector3(0, 2.6, 0), u * l + th * 0.6 - Vector3(0, 0.1, 0), u * 0.3 + th * 1.4 - Vector3(0, 0.1, 0), (s * sg + Vector3(0, 0.2, 0)).normalized(), cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO, true)
	stream(200)
	for i in 9:
		var from := along(pts, lerpf(0.62, 1.0, float(i) / 8.0))
		var a := 2.4 * float(i)
		var l := rr(1.5, 2.7)
		var to := from + Vector3(cos(a) * l, rr(0.5, 1.1), sin(a) * l)
		bough(from, to, 0.17, 0.05, "bark", 5, 0.05, 3, 0.5)
		crown(to, Vector3(1.55, 0.78, 1.55) * rr(0.85, 1.1), "leaf", 8.0, 0.42, 0.15, 0.55, 0.45, rr(0.9, 1.2))
	if has("liana") and lod != FAR:
		stream(400)
		for i in int(num("lianas", 14.0)):
			var a := r() * TAU
			var q := rr(0.6, 2.4)
			var s0 := Vector3(cos(a) * q, h * rr(0.6, 0.85), sin(a) * q)
			var s1 := Vector3(cos(a) * q * 0.9, rr(0.3, 2.2), sin(a) * q * 0.9)
			limb(PackedVector3Array([s0, s0.lerp(s1, 0.5) + Vector3(0.15, 0, 0.1), s1]), PackedFloat32Array([0.035, 0.03, 0.02]), "liana", 3)


## Mushrooms, from the ankle to the roof.
func _cap() -> void:
	var hgt := num("height", 60.0) / 16.0
	var crad := num("cap", 24.0) / 16.0
	var srad := num("stem", 5.0) / 16.0
	var spread := num("spread", 22.0) / 16.0
	var many := int(num("caps", 3.0))
	for i in many:
		stream(200 + i * 20)
		var k := 1.0 if i == 0 else rr(0.34, 0.62)
		var a := r() * TAU
		var foot := Vector3.ZERO if i == 0 else Vector3(cos(a), 0, sin(a)) * spread * rr(0.75, 1.15)
		_mushroom(foot, hgt * k, crad * k, srad * k, Vector3(rr(-0.12, 0.12), 0, rr(-0.12, 0.12)), 0.64 if posmod(i, 3) != 2 else 0.95, i)
	if hgt < 1.6 or lod == FAR:
		return
	# The young ones about its foot, from a finger high to a knee, crowded where the stem leaves the ground.
	for i in int(num("young", 11.0)):
		stream(600 + i * 9)
		var a2 := TAU * (float(i) + rr(-0.4, 0.4)) / 5.0
		var out := srad * 1.25 + rr(0.08, 0.95) * (0.5 if posmod(i, 2) == 0 else 1.0)
		var h2 := rr(0.13, 0.52)
		_mushroom(Vector3(cos(a2) * out, 0, sin(a2) * out), h2, h2 * rr(0.34, 0.60), h2 * 0.085, Vector3(cos(a2), 0, sin(a2)) * 0.22, rr(0.7, 1.3), 40 + i)


## One mushroom: a stem with a skirt, a domed cap whose rim turns under, raised spots, gills that run in to the stem and hold
## the light it gives at night (surface kind GLOWS, nature_tree.gdshader).
func _mushroom(foot: Vector3, h: float, rad: float, srad: float, lean: Vector3, dome: float, salt: int) -> void:
	var small := rad < 0.4
	var sides := (14 if not small else 7) if lod == NEAR else ((9 if not small else 5) if lod == MID else 6)
	var tip := foot + Vector3(lean.x * h, h, lean.z * h)
	var neck := foot.lerp(tip, 0.45) - lean * h * 0.12
	limb(PackedVector3Array([foot - Vector3(0, 0.08, 0), neck, tip]), PackedFloat32Array([srad * 1.35, srad * 0.74, srad * 0.86]), "stem", 8 if not small else 5, 0.12)
	var prof: Array = [Vector2(0.90, -0.17), Vector2(1.0, -0.06), Vector2(0.93, 0.20 * dome), Vector2(0.72, 0.62 * dome), Vector2(0.40, 0.90 * dome), Vector2(0.0, dome)]
	if small or lod != NEAR:
		prof = [Vector2(1.0, -0.12), Vector2(0.86, 0.34 * dome), Vector2(0.46, 0.84 * dome), Vector2(0.0, dome)]
	var rows := prof.size()
	var pts: Array = []
	for q in rows:
		var ring := PackedVector3Array()
		for s in sides:
			var an := TAU * float(s) / float(sides)
			var wb := 0.95 + 0.10 * VoxelVolume.hash3(s, salt, sd + 77)
			var pr: Vector2 = prof[q]
			ring.append(tip + Vector3(cos(an) * rad * pr.x * wb, rad * (pr.y - (0.05 * sin(an * 3.0 + float(salt)) if q < 2 else 0.0)), sin(an) * rad * pr.x * wb))
		pts.append(ring)
	for q in rows - 1:
		var t := float(q) / float(rows - 1)
		for s in sides:
			var s2 := posmod(s + 1, sides)
			var p0: Vector3 = pts[q][s]
			var p1: Vector3 = pts[q][s2]
			var p2: Vector3 = pts[q + 1][s]
			var p3: Vector3 = pts[q + 1][s2]
			var mid := (p0 + p1 + p2 + p3) * 0.25
			var nm := (p1 - p0).cross(p2 - p0).normalized()
			if nm.dot(mid - tip + Vector3(0, rad * 0.1, 0)) < 0.0:
				nm = -nm
			var h2 := VoxelVolume.hash3(s, q + salt * 7, sd + 3)
			var own := 0.93 + 0.14 * h2                          # one colour a cap; its facets differ by a breath
			var shade := VoxelVolume.hash3(salt, 5, sd + 21)
			var lo := col("cap", shade, lerpf(0.66, 1.10, t) * own)
			var hi := col("cap", shade, lerpf(0.80, 1.28, t) * own)
			tri(p0, p1, p2, nm, lo, lo, hi, Vector3.ZERO, STONE, Vector2.ZERO)
			if q < rows - 2:
				tri(p1, p3, p2, nm, lo, hi, hi, Vector3.ZERO, STONE, Vector2.ZERO)
	# Raised spots, larger toward the crown, crowding to flecks at the rim.
	if has("spot") and lod != FAR:
		stream(1500 + salt * 40)
		var ns := int(num("spots", 0.0) * (620.0 if not small else 150.0) * (1.0 if lod == NEAR else 0.5))
		for i in ns:
			var u := sqrt((float(i) + 0.35) / float(ns))
			var an2 := 2.39996 * float(i) + rr(-0.25, 0.25)
			var y0 := dome * (1.0 - pow(u, 2.4) * 0.94)
			var nr := Vector3(cos(an2) * u * 1.15, 1.05 - u * 0.75, sin(an2) * u * 1.15).normalized()
			var c0 := tip + Vector3(cos(an2) * rad * u * 0.93, rad * y0, sin(an2) * rad * u * 0.93)
			var rr0 := rad * lerpf(0.17, 0.065, u) * rr(0.75, 1.25)
			var ex := nr.cross(Vector3.BACK if absf(nr.z) < 0.9 else Vector3.RIGHT).normalized()
			var ey := nr.cross(ex)
			var cs := col("spot", r(), rr(0.86, 1.06))
			for e in 5:
				var e1 := TAU * float(e) / 5.0
				var e2 := TAU * float(e + 1) / 5.0
				tri(c0 + (ex * cos(e1) + ey * sin(e1)) * rr0 - nr * rad * 0.03, c0 + (ex * cos(e2) + ey * sin(e2)) * rr0 - nr * rad * 0.03, c0 + nr * rad * 0.045, (nr + (ex * cos((e1 + e2) * 0.5) + ey * sin((e1 + e2) * 0.5)) * 0.5).normalized(), cs, cs, cs, Vector3.ZERO, STONE, Vector2.ZERO)
	# Gills: thin blades from the stem to the rim, light and dark between; far off a plain pale underside.
	var rim: PackedVector3Array = pts[0]
	var hub := tip - Vector3(0, rad * 0.02, 0)
	for s in sides:
		var g1 := col("gill", 0.2, 0.62)
		var gi := Color(g1.r * 0.6, g1.g * 0.6, g1.b * 0.6, 0.7)
		tri(rim[s], rim[posmod(s + 1, sides)], hub + Vector3(0, rad * dome * 0.12, 0), Vector3.DOWN, g1, g1, gi, Vector3.ZERO, GLOWS, Vector2.ZERO)
	if lod == NEAR:
		var blades := 34 if not small else 0
		for i in blades:
			var an3 := TAU * float(i) / float(blades)
			var d := Vector3(cos(an3), 0, sin(an3))
			var side := Vector3(-d.z, 0, d.x)
			var out := tip + d * rad * 0.90 - Vector3(0, rad * 0.13, 0)
			var in_top := tip + d * srad * 0.8
			var belly := tip + d * rad * (0.50 if posmod(i, 2) == 0 else 0.62) - Vector3(0, rad * (0.17 if posmod(i, 2) == 0 else 0.13), 0)
			var cg := col("gill", 0.9 if posmod(i, 2) == 0 else 0.4, 1.12)
			var ci := Color(cg.r * 0.7, cg.g * 0.7, cg.b * 0.7, 0.8)
			tri(out, belly, in_top, side, cg, cg, ci, Vector3.ZERO, GLOWS, Vector2.ZERO, true)
	if not small and lod != FAR and h > 1.6:
		# The skirt left on the stem from when the cap was closed.
		var ring_at := neck.lerp(tip, 0.55)
		for s in 9:
			var a1 := TAU * float(s) / 9.0
			var a2 := TAU * float(s + 1) / 9.0
			var u1 := Vector3(cos(a1), 0, sin(a1))
			var u2 := Vector3(cos(a2), 0, sin(a2))
			var ck := col("stem", 0.8, 1.25)
			var drop := rad * (0.10 + 0.05 * VoxelVolume.hash3(s, salt, sd))
			tri(ring_at + u1 * srad * 0.75, ring_at + u2 * srad * 0.75, ring_at + (u1 + u2) * 0.5 * srad * 2.1 - Vector3(0, drop, 0), (u1 + u2 + Vector3(0, 0.8, 0)).normalized(), ck, ck, ck, Vector3.ZERO, STONE, Vector2.ZERO, true)


## Shrubs: a few low masses of leaf with twigs under them, and their flowers.
func _mound() -> void:
	var q0 := num("r", 9.0) / 16.0
	var flat := num("flat", 0.75)
	var spread := num("spread", 10.0) / 16.0
	stream(200)
	var ces: Array = []
	for i in int(num("mounds", 3.0)):
		var a := TAU * 0.382 * float(i) + r()
		var q := q0 * rr(0.75, 1.15)
		var d := (0.0 if i == 0 else spread) * rr(0.55, 1.05)
		var ce := Vector3(cos(a) * d, q * flat * 0.62, sin(a) * d)
		var tone := rr(0.9, 1.15)
		ces.append([ce, q])
		if lod == NEAR:
			var keep := _k
			for k in 3:
				bough(Vector3(ce.x * 0.6, -0.04, ce.z * 0.6), ce + Vector3(rr(-0.5, 0.5) * q, q * 0.2, rr(-0.5, 0.5) * q), 0.022, 0.008, "twig" if has("twig") else "leaf", 3, 0.0, 2)
			_k = keep
		crown(ce, Vector3(q, q * flat, q), "leaf", num("dens", 62.0 if q > 0.4 else 90.0), num("leaf_m", 0.135), 0.0, num("wide", 0.55), 0.4, tone)
	var bloom := num("bloom", 0.0)
	if has("flower") and bloom > 0.0 and lod != FAR:
		stream(400)
		for i in int(260.0 * bloom * (1.0 if lod == NEAR else 0.4)):
			var e: Array = ces[int(r() * 0.999 * float(ces.size()))]
			var d2 := Vector3(rr(-1, 1), rr(0.05, 1.0), rr(-1, 1)).normalized()
			var q2: float = e[1]
			var o: Vector3 = (e[0] as Vector3) + Vector3(d2.x * q2, d2.y * q2 * flat, d2.z * q2) * 1.03
			var cc := col("flower", r(), 0.95)
			var s := 0.05 if lod == NEAR else 0.09
			var tw := d2.cross(Vector3.UP).normalized() if absf(d2.y) < 0.95 else Vector3.RIGHT
			for k in (3 if lod == NEAR else 1):
				var a3 := TAU * float(k) / 3.0
				leaf(o, tw * cos(a3) + d2.cross(tw) * sin(a3) + d2 * 0.4, s, s * 0.8, d2, cc, col("flower", 0.5, 1.15), 0.45)


## Tall grasses and rushes as one clump.
func _clump() -> void:
	var tufts := int(num("tufts", 6.0))
	var tall := num("tall", 18.0) / 16.0 * 1.15
	stream(200)
	for t in tufts:
		var a := TAU * 0.382 * float(t)
		var d := 0.62 * sqrt(float(t) / float(tufts))
		var o := Vector3(cos(a) * d, 0, sin(a) * d)
		for i in (12 if lod == NEAR else 5):
			var b := r() * TAU
			var h := tall * rr(0.55, 1.05)
			var u := Vector3(cos(b), 0, sin(b))
			var foot := o + u * rr(0.0, 0.10)
			var bend := h * rr(0.12, 0.45)
			var mid := foot + u * bend * 0.35 + Vector3(0, h * 0.6, 0)
			var tip := foot + u * bend + Vector3(0, h, 0)
			var hh := r()
			var nm := (u * 0.6 + Vector3(0, 0.8, 0)).normalized()
			var s := Vector3(-u.z, 0, u.x) * (0.015 if lod == NEAR else 0.038)
			var c0 := col("blade", hh, 0.62)
			var c1 := col("blade", hh, 1.0)
			var m2 := Vector2(o.x, o.z)
			tri(foot - s, foot + s, mid - s, nm, c0, c0, c1, Vector3(0, 0, 0.55), LEAF, m2, true)
			tri(foot + s, mid + s, mid - s, nm, c0, c1, c1, Vector3(0, 0.55, 0.55), LEAF, m2, true)
			tri(mid - s, mid + s, tip, nm, c1, c1, col("blade", hh, 1.28), Vector3(0.55, 0.55, 1.2), LEAF, m2, true)
			if has("head") and num("spike", 0.0) < 0.5 and i < int(num("heads", 0.0)) and lod == NEAR:
				leaf(tip - Vector3(0, 0.10, 0), Vector3(u.x * 0.3, 1, u.z * 0.3), 0.24, 0.05, nm, col("head", hh, 0.9), col("head", hh, 1.2), 1.2)
	if num("spike", 0.0) > 0.5 and has("head") and lod == NEAR:
		for t in tufts:
			var a := TAU * 0.382 * float(t)
			var d := 0.62 * sqrt(float(t) / float(tufts))
			_cattails(Vector3(cos(a) * d, 0, sin(a) * d), tall, 1 + (1 if r() < 0.4 else 0))


## Cattails: a round stalk from the root, the brown head along its line, a thin tip over it. Most stand nearly upright, one in five leans.
## Stalk, head and tip bend in the wind as one plant: how far, by the height over its root.
func _cattails(o: Vector3, tall: float, count: int) -> void:
	for i in count:
		var b := r() * TAU
		var u := Vector3(cos(b), 0, sin(b))
		var h := tall * rr(0.86, 1.10)
		var lean := h * (rr(0.16, 0.26) if r() < 0.2 else rr(0.01, 0.07))
		var foot := o + u * rr(0.02, 0.09)
		var neck := foot + u * lean + Vector3(0, h - 0.24, 0)
		var half := foot.lerp(neck, 0.5) - u * lean * 0.16
		var way := (neck - half).normalized()
		var first := v.size()
		var hh := r()
		limb(PackedVector3Array([foot, half, neck + way * 0.01]), PackedFloat32Array([0.0065, 0.006, 0.0055]), "blade", 5)
		limb(PackedVector3Array([neck, neck + way * 0.012, neck + way * 0.145, neck + way * 0.158]), PackedFloat32Array([0.006, 0.0195, 0.0195, 0.005]), "head", 7)
		limb(PackedVector3Array([neck + way * 0.15, neck + way * 0.25]), PackedFloat32Array([0.0045, 0.0015]), "blade", 3)
		for k in range(first, v.size()):
			uv[k] = Vector2(maxf(v[k].y - org.y - o.y, 0.0) * 0.75, EVER)
			uv2[k] = Vector2(o.x + org.x, o.z + org.z)
			c[k].a = lerpf(0.7, 1.0, hh)


## Ferns: crowns of arched fronds, each a rib with its leaflets in pairs, shorter toward the tip.
func _ferns() -> void:
	var tufts := int(num("tufts", 3.0))
	var reach := num("reach", 9.0) / 16.0
	stream(200)
	for t in tufts:
		var a := TAU * 0.382 * float(t) + 0.4
		var o := Vector3(cos(a), 0, sin(a)) * 0.46 * sqrt(float(t) / float(tufts))
		var big := reach * rr(0.75, 1.1)
		for i in (9 if lod == NEAR else 6):
			var b := TAU * (float(i) + rr(-0.3, 0.3)) / (9.0 if lod == NEAR else 6.0)
			var u := Vector3(cos(b), 0, sin(b))
			var side := Vector3(-u.z, 0, u.x)
			var l := big * rr(0.8, 1.15)
			var rise := l * rr(0.55, 0.85)
			var hh := r()
			var c1 := col("blade", hh, 1.0)
			var steps := 7 if lod == NEAR else 3
			var prev := o
			for k in range(1, steps + 1):
				var f := float(k) / float(steps)
				var at := o + u * l * f + Vector3(0, rise * sin(f * 2.35), 0)
				var wide := l * 0.30 * sin(minf(1.0, f * 1.7 + 0.12) * PI * 0.5) * (1.12 - f)
				var way := (at - prev).normalized()
				tri(prev - side * 0.006, prev + side * 0.006, at, Vector3.UP, col("blade", hh, 0.6), col("blade", hh, 0.6), c1, Vector3(f, f, f) * 0.5, LEAF, Vector2(o.x, o.z), true)
				if k < steps:
					for sg: float in [-1.0, 1.0]:
						leaf(at, (side * sg + way * 0.45).normalized(), wide, wide * (0.42 if lod == NEAR else 0.9), (Vector3.UP + u * 0.25).normalized(), col("blade", hh, 0.8), col("blade", hh, 1.2), 0.5 * f)
				else:
					leaf(prev, way, l * 0.2, l * 0.06, Vector3.UP, c1, col("blade", hh, 1.25), 0.5)
				prev = at


## Thorn, bramble, dry scrub: arching bare canes, few leaves, berries.
func _tangle() -> void:
	var stems := int(num("stems", 9.0)) + 5
	var reach := num("reach", 14.0) / 16.0
	stream(200)
	for i in stems:
		stream(200 + i * 7)
		var a := TAU * (float(i) + rr(-0.3, 0.3)) / float(stems)
		var u := Vector3(cos(a), 0, sin(a))
		var l := reach * rr(0.7, 1.2)
		var h := l * rr(0.55, 1.05)
		var side := Vector3(-u.z, 0, u.x) * rr(-0.3, 0.3) * l
		var pts := PackedVector3Array([-u * 0.03 - Vector3(0, 0.05, 0), u * l * 0.28 + Vector3(0, h * 0.78, 0) + side * 0.3, u * l * 0.68 + Vector3(0, h, 0) + side * 0.7, u * l + Vector3(0, h * 0.62, 0) + side])
		limb(pts, PackedFloat32Array([0.034, 0.026, 0.018, 0.006]), "stem", 4 if lod == NEAR else 3, 0.1)
		if lod == FAR:
			continue
		for k in int((8.0 if lod == NEAR else 3.0) * (1.0 + 2.2 * num("leaves", 0.4))):
			var q := along(pts, rr(0.25, 1.0))
			var b := r() * TAU
			var d := Vector3(cos(b), rr(0.0, 0.9), sin(b))
			if r() < num("leaves", 0.4):
				var s := 0.12 if lod == NEAR else 0.22
				leaf(q, d, s, s * 0.6, (d + Vector3.UP).normalized(), col("leaf", r(), 0.85), col("leaf", r(), 1.2), 0.4)
			else:
				var cc := col("stem", r(), 1.6)
				tri(q - Vector3(0, 0.012, 0), q + Vector3(0, 0.012, 0), q + d * 0.085, Vector3.UP, cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO, true)
			if has("berry") and r() < num("berries", 0.0):
				gem(q + Vector3(0, -0.04, 0), 0.026, 0.03, "berry", glow.has("berry"))


func _bigleaf() -> void:
	stream(200)
	for i in int(num("leaves", 7.0)) + 5:
		var a := TAU * 0.382 * float(i)
		var u := Vector3(cos(a), 0, sin(a))
		var l := num("reach", 16.0) / 16.0 * rr(0.65, 1.1)
		var tip := u * l * 0.45 + Vector3(0, rr(0.45, 1.15), 0)
		limb(PackedVector3Array([Vector3.ZERO, tip]), PackedFloat32Array([0.025, 0.014]), "stem", 3)
		leaf(tip - u * 0.05, u + Vector3(0, 0.05, 0), l * 0.95, l * 0.62, (Vector3.UP + u * 0.3).normalized(), col("leaf", r(), 0.8), col("leaf", r(), 1.25), 0.5, 1.0, false, 0.16)


## A ribbed, fleshy stem through `pts`: ridge and furrow all the way up, and spines on the ridges near by. Its top is closed.
func _ribbed(pts: PackedVector3Array, rad: PackedFloat32Array, ribs: int) -> void:
	if lod == MID:
		_note_stout(pts, rad)
		ribs = int(float(ribs) * 0.6)
	var n_side := ribs * 2 if lod != FAR else 6
	var rings: Array = []
	var side := Vector3.RIGHT
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		side = side - d * side.dot(d)
		if side.length() < 0.01:
			side = d.cross(Vector3.BACK)
		side = side.normalized()
		var up := d.cross(side).normalized()
		var ring := PackedVector3Array()
		for s in n_side:
			var a := TAU * float(s) / float(n_side)
			var deep := 0.78 if lod != FAR and posmod(s, 2) == 1 else 1.0
			ring.append(pts[i] + (side * cos(a) + up * sin(a)) * rad[i] * deep)
		rings.append(ring)
	for i in pts.size() - 1:
		var lo: PackedVector3Array = rings[i]
		var hi: PackedVector3Array = rings[i + 1]
		var mid := (pts[i] + pts[i + 1]) * 0.5
		var m2 := Vector2(mid.x, mid.z)
		for s in n_side:
			var s2 := posmod(s + 1, n_side)
			var h := VoxelVolume.hash3(s * 7 + _stream, 3, sd + 5)
			var ridge := col("body", h, 1.15)
			var furrow := col("rib", h, 1.0)
			if lod == FAR:
				ridge = ridge.lerp(furrow, 0.45)              # ridge and furrow run together over there
				furrow = ridge
			var ca := ridge if posmod(s, 2) == 0 else furrow
			var cb := ridge if posmod(s2, 2) == 0 else furrow
			var nm := ((lo[s] + lo[s2] + hi[s] + hi[s2]) * 0.25 - mid).normalized()
			var flank := (lo[s2] - lo[s]).cross(hi[s] - lo[s]).normalized()
			if flank.dot(nm) < 0.0:
				flank = -flank
			nm = (nm + flank).normalized()
			tri(lo[s], hi[s], lo[s2], nm, ca, ca, cb, Vector3.ZERO, WOOD, m2)
			tri(lo[s2], hi[s], hi[s2], nm, cb, ca, cb, Vector3.ZERO, WOOD, m2)
			if lod == NEAR and posmod(s, 2) == 0 and rad[i] > 0.05:
				for k in 2:                                   # a star of pale spines
					var at := lo[s].lerp(hi[s], 0.25 + 0.5 * float(k))
					var out := (at - mid - (pts[i + 1] - pts[i]) * (at - mid).dot(pts[i + 1] - pts[i]) / maxf((pts[i + 1] - pts[i]).length_squared(), 0.0001)).normalized()
					for j in 2:
						var tip := at + out * 0.055 + Vector3(0, 0.030 * (float(j) * 2.0 - 1.0), 0)
						var pale := Small.pc("thorns", 0)
						tri(at - Vector3(0, 0.007, 0), at + Vector3(0, 0.007, 0), tip, nm, pale, pale, pale, Vector3.ZERO, WOOD, m2, true)


## The rounded head of a ribbed stem: appends the last rings to its line.
static func _domed(pts: PackedVector3Array, rad: PackedFloat32Array, way: Vector3) -> void:
	var top := pts[pts.size() - 1]
	var q := rad[rad.size() - 1]
	for st: Vector2 in [Vector2(0.45, 0.88), Vector2(0.80, 0.58), Vector2(0.98, 0.04)]:
		pts.append(top + way * q * st.x * 1.1)
		rad.append(q * st.y)


## A bloom of `count` petals at `at_p`, open to `way`.
func _bloom(at_p: Vector3, way: Vector3, count: int, size: float, role: String) -> void:
	var a0 := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.BACK).normalized()
	var b0 := way.cross(a0)
	for k in count:
		var a := TAU * float(k) / float(count)
		leaf(at_p, a0 * cos(a) + b0 * sin(a) + way * 0.7, size, size * 0.55, way, col(role, float(k) / float(count), 0.9), col(role, float(k) / float(count), 1.25), 0.0)


## Saguaro: a pillar with arms that turn up at the elbow, each its own height, flowers like a crown on their heads.
func _column() -> void:
	stream(50)
	var h := num("height", 80.0) / 16.0 * rr(0.88, 1.10)
	var arms := int(num("arms", 2.0))
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	for i in 7:                                         # a little slimmer at the foot and the head than at its waist
		var t := float(i) / 6.0
		pts.append(Vector3(sin(t * 2.0) * 0.05, h * t - (0.12 if i == 0 else 0.0), cos(t * 3.0) * 0.04 - 0.04))
		rad.append(0.25 + 0.07 * sin(PI * clampf(t * 1.1, 0.0, 1.0)))
	_domed(pts, rad, Vector3.UP)
	_ribbed(pts, rad, 11)
	var heads: Array[Vector3] = [pts[pts.size() - 1]]
	for i in arms:
		stream(100 + i * 9)
		var a := TAU * float(i) / float(arms) + rr(-0.5, 0.5)
		var d := Vector3(cos(a), 0, sin(a))
		var y0 := h * rr(0.32, 0.56)
		var out := rr(0.55, 0.78)
		var high := minf(h * rr(0.24, 0.46), h * 0.94 - y0)
		var bend := PackedVector3Array([Vector3(0, y0, 0) + d * 0.18, Vector3(0, y0 + 0.02, 0) + d * out * 0.70, Vector3(0, y0 + 0.14, 0) + d * out * 0.96, Vector3(0, y0 + 0.40, 0) + d * out * 1.04,
			Vector3(0, y0 + 0.40 + high * 0.5, 0) + d * out * 1.02, Vector3(0, y0 + 0.40 + high, 0) + d * out])
		var thick := PackedFloat32Array([0.13, 0.165, 0.180, 0.185, 0.190, 0.165])
		_domed(bend, thick, Vector3.UP)
		_ribbed(bend, thick, 8)
		heads.append(bend[bend.size() - 1])
	if has("flower") and lod != FAR:
		stream(300)
		for top: Vector3 in heads:
			for k in (5 if lod == NEAR else 2):
				var b := TAU * float(k) / 5.0 + rr(-0.3, 0.3)
				var way := Vector3(cos(b), 1.1, sin(b)).normalized()
				_bloom(top + way * 0.07 - Vector3(0, 0.06, 0), way, 6 if lod == NEAR else 4, 0.095, "flower")


## Prickly pear: flat oval pads grown one out of the other's rim, fruit along the uppermost rims.
func _paddles() -> void:
	stream(200)
	var pads: Array = [[Vector3(0, -0.06, 0), Vector3(0.1, 1, 0).normalized(), r() * PI, 0.24]]        # foot, its way up, the way it faces, half width
	var want := int(num("pads", 9.0)) + 6
	var kids: Array[int] = [0]
	for i in want * 3:
		if pads.size() >= want:
			break
		var from := int(r() * float(pads.size()))
		var par: Array = pads[from]
		var u := rr(-1.0, 1.0)
		var tip: Vector3 = (par[0] as Vector3) + (par[1] as Vector3) * float(par[3]) * 2.5
		if kids[from] >= 3 or tip.y > 1.25:
			continue
		var face := float(par[2])
		var broad := Vector3(cos(face), 0, sin(face))
		var foot: Vector3 = (par[0] as Vector3) + (par[1] as Vector3) * float(par[3]) * (1.35 + 1.1 * sqrt(maxf(1.0 - u * u, 0.0))) + broad * float(par[3]) * 0.86 * u
		var way := ((par[1] as Vector3) + broad * u * 0.9 + Vector3(rr(-0.35, 0.35), 0.25, rr(-0.35, 0.35))).normalized()
		pads.append([foot, way, face + rr(-0.9, 0.9), rr(0.15, 0.22)])
		kids.append(0)
		kids[from] += 1
	var rim := 10 if lod == NEAR else (7 if lod == MID else 5)
	for i in pads.size():
		var pd: Array = pads[i]
		var way: Vector3 = pd[1]
		var q := float(pd[3])
		var broad := Vector3(cos(float(pd[2])), 0, sin(float(pd[2])))
		broad = (broad - way * broad.dot(way)).normalized()
		var thin := broad.cross(way).normalized()
		var ce: Vector3 = (pd[0] as Vector3) + way * q * 1.25
		var h := r()
		var tone := lerpf(0.82, 1.18, clampf(ce.y / 1.1, 0.0, 1.0))
		var edge := PackedVector3Array()
		for k in rim:
			var a := TAU * float(k) / float(rim)
			var low := 1.0 - 0.34 * maxf(-sin(a), 0.0)              # narrower where it is grown on
			edge.append(ce + broad * cos(a) * q * low + way * sin(a) * q * 1.28)
		for s: float in [-1.0, 1.0]:
			var hub := ce + thin * s * q * 0.20
			for k in rim:
				var e0 := edge[k]
				var e1 := edge[posmod(k + 1, rim)]
				var nm := (thin * s * 1.0 + ((e0 + e1) * 0.5 - ce).normalized() * 0.55).normalized()
				tri(hub, e0, e1, nm, col("pad", h, tone * 1.06), col("pad", h, tone * 0.86), col("pad", h, tone * 0.86), Vector3.ZERO, EVER, Vector2(ce.x, ce.z))
			if lod == NEAR:
				for k in 7:                                       # tufts of spines in rows across the pad
					var b := 2.4 * float(k)
					var o := sqrt((float(k) + 0.5) / 7.0) * 0.72
					var at := ce + broad * cos(b) * o * q + way * sin(b) * o * q * 1.2 + thin * s * q * 0.20 * (1.0 - o)
					var pale := Small.pc("thorns", 1)
					for j in 2:
						tri(at - way * 0.006, at + way * 0.006, at + thin * s * 0.050 + way * 0.024 * (float(j) * 2.0 - 1.0), thin * s, pale, pale, pale, Vector3.ZERO, EVER, Vector2(ce.x, ce.z), true)
		if has("fruit") and lod != FAR and kids[i] == 0:
			for k in (3 if posmod(i, 2) == 0 else 1):
				var a := PI * (0.5 + 0.21 * (float(k) - 1.0)) if posmod(i, 2) == 0 else PI * 0.5
				gem(ce + broad * cos(a) * q * 1.04 + way * sin(a) * q * 1.34, 0.032, 0.050, "fruit", false, EVER)


## Agave: thick swords from one heart, hollow above, each with a dark thorn at its point; an old one sends up its one tall candelabrum.
func _rosette() -> void:
	var count := int(num("leaves", 16.0)) + 4
	var reach := num("reach", 16.0) / 16.0
	stream(200)
	for i in count:
		var ring := float(i) / float(count)
		var a := 2.39996 * float(i)
		var u := Vector3(cos(a), 0, sin(a))
		var l := reach * lerpf(0.55, 0.98, sqrt(ring)) * rr(0.92, 1.08)
		var up := lerpf(1.25, 0.10, ring)
		var way := (u + Vector3(0, up, 0)).normalized()
		var across := Vector3(-u.z, 0, u.x)
		var foot := u * 0.05 + Vector3(0, 0.03, 0)
		var belly := foot + way * l * 0.52
		var tip := belly + (way + Vector3(0, 0.22 - 0.42 * ring, 0)).normalized() * l * 0.48
		var w := l * 0.105
		var high := across.cross(way).normalized()
		if high.y < 0.0:
			high = -high
		var hh := r()
		var c0 := col("leaf", hh, 0.62)
		var c1 := col("leaf", hh, 0.98)
		var c2 := col("leaf", hh, 1.18)
		var m2 := Vector2(belly.x, belly.z)
		for s: float in [-1.0, 1.0]:
			var f1 := foot + across * s * w * 0.75 + high * w * 0.30
			var b1 := belly + across * s * w + high * w * 0.55
			var nm := (high - across * s * 0.55).normalized()
			tri(foot, f1, belly, nm, c0, c0, c1, Vector3.ZERO, EVER, m2, true)
			tri(f1, b1, belly, nm, c0, c2, c1, Vector3.ZERO, EVER, m2, true)
			tri(belly, b1, tip, nm, c1, c2, c2, Vector3.ZERO, EVER, m2, true)
			if lod == NEAR:
				for k in 3:                                       # teeth along the edge
					var at := f1.lerp(b1, 0.3 + 0.3 * float(k))
					var dark := Small.pc("thorns", 2)
					tri(at, at + way * 0.022, at + across * s * 0.022 + way * 0.004, high, dark, dark, dark, Vector3.ZERO, EVER, m2, true)
		if lod != FAR:
			var thorn := Small.pc("thorns", 3)
			tri(tip - across * 0.010, tip + across * 0.010, tip + way * 0.055, high, thorn, thorn, thorn, Vector3.ZERO, EVER, m2, true)
	if num("stalk", 0.0) < 0.5:
		return
	stream(400)
	var h := num("stalk_h", 60.0) / 16.0
	var lean := Vector3(rr(-0.25, 0.25), 0, rr(-0.25, 0.25))
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	for i in 6:
		var t := float(i) / 5.0
		pts.append(lean * t * t + Vector3(0, h * t, 0))
		rad.append(lerpf(0.080, 0.022, t))
	limb(pts, rad, "stalk" if has("stalk") else "leaf", 6)
	for k in 11:
		var t := 0.58 + 0.42 * float(k) / 11.0
		var a := 2.39996 * float(k)
		var from := along(pts, t)
		var arm := lerpf(0.62, 0.16, (t - 0.58) / 0.42)
		var to := from + Vector3(cos(a) * arm, arm * 0.42, sin(a) * arm)
		if lod != FAR:
			limb(PackedVector3Array([from, from.lerp(to, 0.55) - Vector3(0, 0.03, 0), to]), PackedFloat32Array([0.022, 0.017, 0.012]), "stalk", 4)
		var role := "flower" if has("flower") else "leaf"
		if lod == NEAR:                                       # flat plates of upright flowers
			for j in 12:
				var b := 2.39996 * float(j)
				var o := 0.115 * sqrt(float(j) / 12.0) * (0.6 + arm)
				leaf(to + Vector3(cos(b) * o, -0.01, sin(b) * o), Vector3(cos(b) * 0.35, 1.0, sin(b) * 0.35), rr(0.075, 0.115), 0.045, Vector3.UP, col(role, r(), 0.75), col(role, r(), 1.2), 0.1)
		else:
			mass(to + Vector3(0, 0.04, 0), Vector3(0.13, 0.055, 0.13) * (0.6 + arm), role, 0.2, 1.0, 0.0, 0.95, EVER)


## Ocotillo: long bare thorned whips in a vase from one root, green after rain, a flame at each point.
func _whips() -> void:
	var canes := int(num("canes", 14.0))
	var tall := num("height", 56.0) / 16.0
	for i in canes:
		stream(200 + i * 7)
		var a := 2.39996 * float(i) + rr(-0.2, 0.2)
		var u := Vector3(cos(a), 0, sin(a))
		var lean := rr(0.10, 0.42)
		var h := tall * rr(0.68, 1.05)
		var wave := Vector3(-u.z, 0, u.x) * rr(-0.14, 0.14)
		var pts := PackedVector3Array()
		var rad := PackedFloat32Array()
		var steps := 6 if lod == NEAR else 3
		for k in steps + 1:
			var t := float(k) / float(steps)
			pts.append(u * (0.05 + h * lean * (0.35 * t + 0.65 * t * t)) + wave * sin(t * 5.0) + Vector3(0, h * t - (0.05 if k == 0 else 0.0), 0))
			rad.append(lerpf(0.034, 0.012, t))
		limb(pts, rad, "cane", 5 if lod == NEAR else 3, 0.15)
		if lod == NEAR:
			for k in 16:
				var t := 0.12 + 0.84 * float(k) / 16.0
				var at := along(pts, t)
				var b := 2.39996 * float(k)
				var d := Vector3(cos(b), 0.35, sin(b))
				var cc := col("cane", r(), 1.7)
				tri(at - Vector3(0, 0.008, 0), at + Vector3(0, 0.008, 0), at + d * 0.050, Vector3.UP, cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO, true)
				if has("leaf"):
					leaf(at, d.rotated(Vector3.UP, 0.7), 0.060, 0.030, Vector3.UP, col("leaf", r(), 0.85), col("leaf", r(), 1.2), 0.2)
		if has("flower"):
			var tip := pts[pts.size() - 1]
			var way := (tip - pts[pts.size() - 2]).normalized()
			for k in (9 if lod == NEAR else 3):
				var b := 2.39996 * float(k)
				var s := 0.085 if lod == NEAR else 0.18
				leaf(tip - way * 0.012 * float(k), way * 0.9 + Vector3(cos(b), 0, sin(b)) * 0.7, s, s * 0.42, Vector3.UP, col("flower", r(), 0.85), col("flower", r(), 1.25), 0.15)


## Stones, cut in planes, sunk in the ground, with moss, lichen, turf or snow lying on them.
func _stones() -> void:
	var high := num("tallness", 1.0)
	var q0 := num("r", num("w", 18.0) * 0.55) / 16.0
	stream(200)
	for i in int(num("stones", num("layers", 3.0))):
		var k := 1.0 if i == 0 else rr(0.38, 0.72)
		var q := q0 * k
		var a := TAU * 0.382 * float(i) + r()
		var d := 0.0 if i == 0 else (q0 + q) * rr(0.72, 0.98)
		mass(Vector3(cos(a) * d, q * 0.34 * high, sin(a) * d), Vector3(q * rr(0.95, 1.3), q * rr(0.72, 0.95) * high, q * rr(0.85, 1.15)), "stone", 0.42, 1.0, 0.0, 0.95, STONE,
			-0.42 / maxf(high, 0.5), "cap", 1.0 - num("cap", 0.45) * 0.85)
	if has("fern") and lod == NEAR:
		stream(400)
		for i in int(num("ferns", 3.0)):
			var a := r() * TAU
			var o := Vector3(cos(a), 0, sin(a)) * q0 * rr(1.2, 1.5)
			for k in 6:
				var b := TAU * float(k) / 6.0
				leaf(o, Vector3(cos(b), rr(0.5, 0.9), sin(b)), 0.34, 0.09, Vector3.UP, col("fern", r(), 0.8), col("fern", r(), 1.2), 0.5)


## Bedded rock, fallen from a canyon's wall: blocks broken along their joints, with four sides, blunt corners and an even top, layer upon layer
## in the wall's own bands, hard ones standing out as ledges over soft ones. They are sunk into the ground, so none shows its
## underside on a slope, and lie in a skirt of their own rubble.
func _bedded() -> void:
	stream(200)
	var q0 := num("r", 16.0) / 16.0
	var high := num("tallness", 1.0)
	var beds := r()                                        # the same bands run through all that fell together
	for i in int(num("stones", 3.0)):
		var k := 1.0 if i == 0 else rr(0.36, 0.68)
		var q := q0 * k
		var a := TAU * 0.382 * float(i) + r()
		var out := Vector3(cos(a), 0, sin(a))
		var lean := Vector3.UP + out * (rr(-0.05, 0.10) if i == 0 else rr(-0.22, 0.16)) + Vector3(-out.z, 0, out.x) * rr(-0.08, 0.08)
		_bed_block(out * (0.0 if i == 0 else (q0 + q) * rr(0.74, 0.96)), r() * TAU, q * rr(0.98, 1.25), q * rr(0.72, 0.98), q * rr(0.80, 1.12) * high, lean.normalized(), beds, minf(q * 1.1, 1.7))
	if lod == FAR:
		return
	stream(300)
	for i in int(num("skirt", 7.0)):
		var a := TAU * (float(i) + r()) / num("skirt", 7.0)
		var q := q0 * rr(0.08, 0.19) + 0.05
		_bed_block(Vector3(cos(a), 0, sin(a)) * q0 * rr(1.25, 1.95), r() * TAU, q * rr(0.9, 1.4), q * rr(0.7, 1.0), q * rr(0.5, 1.0), Vector3(rr(-0.3, 0.3), 1.0, rr(-0.3, 0.3)).normalized(), beds, q * 1.6 + 0.08)


## One block, `deep` of it under the ground.
func _bed_block(foot: Vector3, yaw: float, half_x: float, half_z: float, h: float, lean: Vector3, beds: float, deep: float) -> void:
	var small := maxf(half_x, half_z) < 0.35 or lod == FAR
	var plan := PackedVector2Array()                       # its outline: a box with a corner or two knocked off
	for q in 4:
		var c := Vector2(1.0 if q == 0 or q == 3 else -1.0, 1.0 if q < 2 else -1.0)
		var p := Vector2(c.x * half_x * rr(0.86, 1.10), c.y * half_z * rr(0.86, 1.10))
		if small or r() < 0.3:
			plan.append(p)
			continue
		var cut := rr(0.16, 0.42)
		var on_x := Vector2(p.x - c.x * half_x * cut, p.y)
		var on_z := Vector2(p.x, p.y - c.y * half_z * cut)
		plan.append(on_z if posmod(q, 2) == 0 else on_x)
		plan.append(on_x if posmod(q, 2) == 0 else on_z)
	var ax := Vector3(cos(yaw), 0, sin(yaw))
	ax = (ax - lean * ax.dot(lean)).normalized()
	var az := ax.cross(lean)
	var n := plan.size()
	var levels: Array[Vector2] = [Vector2(-deep, 1.06)]    # x height, y girth; two at one height make a ledge
	var tones := PackedVector2Array()                      # x hue, y light, of the band above each level
	var layers := 1 if small else clampi(int(h / 0.42) + 1, 2, 6)
	var y := 0.0
	var girth := 1.04
	for k in layers:
		y = h if k == layers - 1 else minf(y + h / float(layers) * rr(0.65, 1.35), h * 0.92)
		var hard := Vector2(fposmod(beds + 0.37 * float(k), 1.0), rr(0.90, 1.08))
		tones.append(hard)
		var lip := girth * rr(0.95, 0.99)
		levels.append(Vector2(y, lip))
		if k < layers - 1:
			var back := minf(rr(0.07, 0.16), 0.17 / maxf(half_x, half_z))      # a ledge no deeper than a hand is long: its body is one hull
			girth = clampf(girth * (1.0 - back if r() < 0.6 else rr(1.0, 1.02)), 0.62, 1.08)
			levels.append(Vector2(y, girth))
			tones.append(Vector2(hard.x, 1.12 if girth < lip else 0.62))
	var rings: Array[PackedVector3Array] = []
	for l in levels:
		var ring := PackedVector3Array()
		for p in plan:
			var wear := 1.0 if small else rr(0.975, 1.025)
			ring.append(foot + (ax * p.x + az * p.y) * l.y * wear + lean * l.x)
		rings.append(ring)
	for q in n:                                            # the top is worn, not cut
		rings[-1][q] += lean * rr(-0.10, 0.03) * h
	for k in rings.size() - 1:
		var flat := is_equal_approx(levels[k].x, levels[k + 1].x)
		var up := levels[k + 1].y < levels[k].y
		for q in n:
			var q2 := posmod(q + 1, n)
			var a := rings[k][q]
			var b := rings[k][q2]
			var e := rings[k + 1][q]
			var f := rings[k + 1][q2]
			var side := (a + b) * 0.5 - foot
			side = (side - lean * side.dot(lean)).normalized()
			var face := (lean if up else -lean) if flat else side
			var grain := rr(0.96, 1.04)
			for half: Array in [[a, e, b], [b, e, f]]:
				var nm := ((half[1] as Vector3) - (half[0] as Vector3)).cross((half[2] as Vector3) - (half[0] as Vector3))
				if nm.length_squared() < 0.0000001:
					continue
				nm = nm.normalized()
				nm = nm if nm.dot(face) > 0.0 else -nm
				var c := col("stone", tones[k].x, tones[k].y * grain)
				tri(half[0], half[1], half[2], nm, c, c, c, Vector3.ZERO, STONE, Vector2.ZERO)
	var top := rings[-1]
	var mid := Vector3.ZERO
	for p in top:
		mid += p / float(n)
	mid += lean * h * rr(0.0, 0.04)
	for q in n:
		var u := (top[posmod(q + 1, n)] - top[q]).cross(mid - top[q]).normalized()
		u = u if u.dot(lean) > 0.0 else -u
		var w := col("cap", r(), 1.0) if has("cap") else col("stone", tones[-1].x, 1.10 * rr(0.98, 1.02))
		tri(top[q], top[posmod(q + 1, n)], mid, u, w, w, w, Vector3.ZERO, STONE, Vector2.ZERO)


## A hoodoo: a column of soft beds, each worn round between its joints, waisted under the hard flat stone that has kept the rain off
## it; a lower one beside it that has lost its cap, and what fell from both about the foot. Column, cap and stump are pieces of their
## own, so that each has its own body: nothing stops a man in the air under the cap.
func _hoodoo() -> void:
	stream(200)
	var rad := num("r", 9.5) / 16.0
	var high := num("height", 88.0) / 16.0 * rr(0.92, 1.05)
	var beds := r()
	var top := _drums(Vector3.ZERO, rad, high, beds, true)
	var yaw := r() * TAU
	_cap_stone(top + Vector3(0, -0.05, 0), rad * 1.55, 0.30, yaw)
	if lod != FAR:
		_cap_stone(top + Vector3(cos(yaw), 0, sin(yaw)) * rad * 0.22 + Vector3(0, 0.20, 0), rad * 1.02, 0.24, yaw + 0.9)
	stream(300)
	_drums(Vector3(rad * 1.9, 0, -rad * 1.1), rad * 0.74, high * rr(0.36, 0.46), beds, false)
	if lod == FAR:
		return
	stream(400)
	for i in 7:
		var a := TAU * (float(i) + r()) / 7.0
		var q := rad * rr(0.16, 0.42)
		# It leans against the foot, or lies so far out that a man passes between: he was held fast in the gap a hand wide.
		var out := rr(1.35, 2.3)
		out = rad * 1.02 + q * 0.3 if out < 1.85 else rad * 1.2 + q * 1.4 + 0.75
		_bed_block(Vector3(cos(a), 0, sin(a)) * out, r() * TAU, q * rr(0.9, 1.4), q * rr(0.7, 1.0), q * rr(0.5, 0.9), Vector3(rr(-0.3, 0.3), 1.0, rr(-0.3, 0.3)).normalized(), beds, q * 1.6 + 0.08)


## A column of worn beds from a metre under the ground to `high`; returns the middle of its top.
func _drums(foot: Vector3, rad: float, high: float, beds: float, waist: bool) -> Vector3:
	var n := 6 if lod == FAR else 9
	var plan := PackedFloat32Array()                       # how far out each corner stands: no lathe made it
	var turn := r() * TAU
	for q in n:
		plan.append(rr(0.86, 1.12))
	var rings: Array[PackedVector3Array] = []
	var tones := PackedVector2Array()                      # x hue, y light, of each ring
	var at := foot + Vector3(0, -1.0, 0)
	var y := -1.0
	var k := 0
	while y < high - 0.01:
		var next := rr(0.0, 0.25) if k == 0 else minf(y + rr(0.34, 0.80), high)
		if high - next < 0.22:
			next = high
		var up := clampf((y + next) * 0.5 / high, 0.0, 1.0)
		var hard := rr(0.90, 1.06) * (1.16 - 0.30 * up)
		if waist and up > 0.74:
			hard *= 0.86                                   # the softest bed, under the cap
		var hue := fposmod(beds + 0.37 * float(k), 1.0)
		var light := rr(0.92, 1.06)
		var drift := Vector3(rr(-0.05, 0.05), 0, rr(-0.05, 0.05)) * rad * 1.6
		var parts: Array[Vector2] = [Vector2(0.0, 0.90), Vector2(0.24, 1.0), Vector2(0.76, 0.99), Vector2(1.0, 0.89)]      # x of its height, y girth
		if lod == FAR:
			parts = [Vector2(0.0, 0.97), Vector2(1.0, 0.95)]
		for part in parts:
			var ring := PackedVector3Array()
			for q in n:
				var a := turn + TAU * float(q) / float(n)
				var out := rad * hard * part.y * plan[q] * (1.0 if lod == FAR else rr(0.97, 1.03))
				ring.append(Vector3(at.x + cos(a) * out, foot.y + lerpf(y, next, part.x), at.z + sin(a) * out))
			rings.append(ring)
			tones.append(Vector2(hue, light * (1.0 if part.x > 0.1 and part.x < 0.9 or lod == FAR else 0.74)))
		at += drift
		y = next
		k += 1
	for i in rings.size() - 1:
		for q in n:
			var q2 := posmod(q + 1, n)
			var a := rings[i][q]
			var b := rings[i][q2]
			var e := rings[i + 1][q]
			var f := rings[i + 1][q2]
			var side := (a + b) * 0.5 - Vector3(at.x, a.y, at.z)
			for half: Array in [[a, e, b, 0, 1, 0], [b, e, f, 0, 1, 1]]:
				var nm := ((half[1] as Vector3) - (half[0] as Vector3)).cross((half[2] as Vector3) - (half[0] as Vector3))
				if nm.length_squared() < 0.0000001:
					continue
				nm = nm.normalized()
				nm = nm if nm.dot(side) > 0.0 else -nm
				var c0 := col("stone", tones[i].x, tones[i].y)
				var c1 := col("stone", tones[i + 1].x, tones[i + 1].y)
				tri(half[0], half[1], half[2], nm, c0, c1, c0 if int(half[5]) == 0 else c1, Vector3.ZERO, STONE, Vector2.ZERO, absf(nm.y) > 0.7)      # a joint's level rim is seen from below and above: one-sided, the sky stood in it
	var last := rings[-1]
	var mid := Vector3.ZERO
	for p in last:
		mid += p / float(n)
	mid.y += 0.0 if waist else rad * 0.22                  # the bare stump is worn to a dome
	for q in n:
		var u := (last[posmod(q + 1, n)] - last[q]).cross(mid - last[q]).normalized()
		u = u if u.y > 0.0 else -u
		var w := col("stone", tones[-1].x, 1.06)
		tri(last[q], last[posmod(q + 1, n)], mid, u, w, w, w, Vector3.ZERO, STONE, Vector2.ZERO)
	return mid


## A flat hard stone, closed on every side: he who stands under it sees its underside.
func _cap_stone(at: Vector3, rad: float, thick: float, yaw: float) -> void:
	var n := 6 if lod == FAR else 9
	var tilt := Vector3(rr(-0.07, 0.07), 1.0, rr(-0.07, 0.07)).normalized()
	var rings: Array[PackedVector3Array] = []
	var outs := PackedFloat32Array()
	for q in n:
		outs.append(rr(0.78, 1.14))
	for part: Vector2 in [Vector2(0.0, 0.80), Vector2(0.35, 1.0), Vector2(0.80, 0.97), Vector2(1.0, 0.84)]:
		var ring := PackedVector3Array()
		for q in n:
			var a := yaw + TAU * float(q) / float(n)
			var p := Vector3(cos(a), 0, sin(a) * 0.86) * rad * part.y * outs[q]
			ring.append(at + p + Vector3(0, thick * part.x - (p.x * tilt.x + p.z * tilt.z) / tilt.y, 0))
		rings.append(ring)
	var hue := r()
	for i in rings.size() - 1:
		for q in n:
			var q2 := posmod(q + 1, n)
			var side := (rings[i][q] + rings[i][q2]) * 0.5 - at
			side.y = 0.0
			for half: Array in [[rings[i][q], rings[i + 1][q], rings[i][q2]], [rings[i][q2], rings[i + 1][q], rings[i + 1][q2]]]:
				var nm := ((half[1] as Vector3) - (half[0] as Vector3)).cross((half[2] as Vector3) - (half[0] as Vector3)).normalized()
				nm = nm if nm.dot(side) > 0.0 else -nm
				var c := col("cap", hue, 0.86 if i == 0 else 1.0)
				tri(half[0], half[1], half[2], nm, c, c, c, Vector3.ZERO, STONE, Vector2.ZERO)
	for over: bool in [false, true]:
		var ring := rings[-1] if over else rings[0]
		var mid := Vector3.ZERO
		for p in ring:
			mid += p / float(n)
		mid.y += 0.05 if over else 0.0
		for q in n:
			var u := (ring[posmod(q + 1, n)] - ring[q]).cross(mid - ring[q]).normalized()
			u = u if (u.y > 0.0) == over else -u
			var w := col("cap", hue, 1.10 if over else 0.70)
			tri(ring[q], ring[posmod(q + 1, n)], mid, u, w, w, w, Vector3.ZERO, STONE, Vector2.ZERO)


## Crystals and glass: leaning six-sided prisms with cut points.
func _shards() -> void:
	stream(200)
	var h := num("height", 40.0) / 16.0
	var th := num("thick", 5.0) / 16.0
	if has("rock"):
		mass(Vector3(0, th * 0.4, 0), Vector3(th * 2.2, th * 1.2, th * 2.0), "rock", 0.4, 1.0, 0.0, 0.9, STONE, -0.3)
	if num("core", 0.0) > 0.0:                           # grown together at the foot: between slim blades that lean apart a man was held fast
		mass(Vector3(0, h * 0.24, 0), Vector3(th * num("core", 1.0), h * 0.34, th * num("core", 1.0)), "blade", 0.22, 0.86, 0.0, 0.9, STONE, -0.6)
	for i in int(num("blades", 6.0)):
		var a := TAU * 0.382 * float(i) + r()
		var k := 1.0 if i == 0 else rr(0.35, 0.8)
		var foot := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else th * rr(0.8, 1.8))
		var d := (Vector3.UP + Vector3(cos(a), 0, sin(a)) * (0.10 if i == 0 else rr(0.25, 0.65))).normalized()
		var hh := h * k
		var rad := th * lerpf(0.55, 1.0, k) * 0.55
		var s := d.cross(Vector3.RIGHT).normalized()
		var t := d.cross(s)
		var role := "accent" if has("accent") and posmod(i, 3) == 2 else "blade"
		var lo := foot - d * 0.15
		var hi := foot + d * hh * 0.78
		for q in 6:
			var e1 := s * cos(TAU * float(q) / 6.0) + t * sin(TAU * float(q) / 6.0)
			var e2 := s * cos(TAU * float(q + 1) / 6.0) + t * sin(TAU * float(q + 1) / 6.0)
			var nm := (e1 + e2).normalized()
			var c0 := col(role, r(), 0.72)
			var c1 := col(role, r(), 1.15)
			tri(lo + e1 * rad * 0.8, hi + e1 * rad, lo + e2 * rad * 0.8, nm, c0, c1, c0, Vector3.ZERO, STONE, Vector2.ZERO)
			tri(lo + e2 * rad * 0.8, hi + e1 * rad, hi + e2 * rad, nm, c0, c1, c1, Vector3.ZERO, STONE, Vector2.ZERO)
			tri(hi + e1 * rad, foot + d * hh, hi + e2 * rad, (nm + d * 0.9).normalized(), c1, col(role, r(), 1.4), c1, Vector3.ZERO, STONE, Vector2.ZERO)


## Old ice: a glacier's tower, columns broken off at different heights and leaning from each other, or (`row`) a pressure ridge, thin
## slabs pushed up on edge along a line with rubble at their feet. The years lie in it as bands, deep blue at the foot and in the cuts,
## pale and full of air above; snow on what looks up. Every column is a body of its own.
func _ice() -> void:
	var count := int(num("blades", 4.0))
	var tall := num("height", 40.0) / 16.0
	var thick := num("thick", 12.0) / 16.0
	var row := num("row", 0.0) / 16.0
	for i in count:
		stream(200 + i)                                    # each block its own numbers, the same at every distance
		if row > 0.0:
			var t := (float(i) + 0.5) / float(count) - 0.5
			var over := -1.0 if r() < 0.3 else 1.0           # most were pushed the same way
			var high := tall * rr(0.45, 1.0) * (1.0 - absf(t) * 0.8)
			_ice_block(Vector3(t * row + rr(-0.15, 0.15), 0, over * rr(-0.1, 0.25)), rr(-0.55, 0.55), row / float(count) * rr(0.75, 1.25), thick * rr(0.35, 0.6),
					high, Vector3(rr(-0.25, 0.25), 1.0, -over * rr(0.35, 0.75)).normalized(), 0.5, 1.1)
			var c := Vector3(t * row + rr(-0.3, 0.3), 0, -over * rr(0.45, 1.0))
			_ice_block(c, r() * TAU, rr(0.14, 0.30), rr(0.12, 0.22), rr(0.16, 0.42), Vector3(rr(-0.5, 0.5), 1.0, rr(-0.5, 0.5)).normalized(), 0.4)
		else:
			# One great wall of the broken glacier, and what has fallen from it lies against it and round it, the farther the smaller.
			var a := TAU * 0.382 * float(i) + rr(-0.5, 0.5)
			var out := Vector3(cos(a), 0, sin(a))
			if i == 0:
				_ice_block(Vector3.ZERO, r() * TAU, thick * rr(0.66, 0.80), thick * rr(0.40, 0.52), tall, (Vector3.UP + out * rr(0.04, 0.13)).normalized(), 0.45, 0.45, num("crack", 0.0))
			else:
				var far := float(i) / float(count)
				var big := lerpf(0.50, 0.16, far) * rr(0.8, 1.25)
				_ice_block(out * thick * lerpf(0.75, 1.55, far), r() * TAU, thick * big, thick * big * rr(0.6, 0.9), tall * lerpf(0.62, 0.12, far) * rr(0.7, 1.2),
						(Vector3.UP + out * rr(-0.10, 0.55)).normalized(), 0.8)


## One block of the glacier: worn round at its edges, layer on layer, some of them broken back to a ledge, with a slanting top under
## snow and a drift blown against its foot that goes down into the ground whichever way that falls. `crest`: how much higher than its
## lowest side the top's highest stands, in half widths; `root`: how far it goes on into the ground; `crack`: how far (in half widths) its
## upper part has slid out over the lower, with clefts from top to foot that are deep blue inside. Every distance draws the same shape, with fewer corners.
func _ice_block(foot: Vector3, yaw: float, half_x: float, half_z: float, h: float, lean: Vector3, crest: float, root := 0.45, crack := 0.0) -> void:
	var great := h > 1.2
	var split := crack > 0.0
	var sides: int = [(22 if split else (11 if great else 7)), (14 if split else (7 if great else 5)), 5][lod]
	var steps: int = [clampi(int(h / (0.24 if split else 0.34)) + 1, 2, 22 if split else 11), clampi(int(h / (0.4 if split else 0.7)) + 1, 2, 11 if split else 5), 2][lod]
	var high := r() * TAU                                  # the side its top stands highest on
	var own := r()                                         # the block's own ice
	var ph := [r() * TAU, r() * TAU, r() * TAU]
	var girths := PackedFloat32Array([1.08])                 # up its height in eight layers
	var dark := PackedFloat32Array()
	for k in 8:
		girths.append(girths[k] * (rr(0.84, 0.93) if r() < 0.28 else rr(0.96, 1.035)))
		dark.append(rr(0.74, 0.84) if r() < 0.2 else rr(0.96, 1.05))      # now and then a year of rain or dust, clear and dark
	var drift := [r() * TAU, rr(0.10, 0.28), rr(0.35, 0.75)]     # the lee side, how high it lies there, how far out
	var turned := Basis(Vector3.UP, yaw)
	# Where it has broken: [the height, the way its upper part slid, the height again on the other side]; its clefts: [the side, how deep, how wide].
	var clefts: Array = []
	var broke := Vector2(2.0, 0.0)
	if split:
		broke = Vector2(rr(0.50, 0.60), r() * TAU)
		for k in 3:
			clefts.append(Vector3(broke.y + TAU * float(k) / 3.0 + rr(-0.4, 0.4), rr(0.26, 0.42), rr(0.13, 0.20)))
	var cleft := func(turn: float, up: float) -> float:       # how deep in a cleft: 0 none
		var most := 0.0
		for f: Vector3 in clefts:
			var off := wrapf(turn - f.x - 0.16 * sin(up * 7.0 + f.x * 3.0), -PI, PI) / f.z
			most = maxf(most, f.y * exp(-off * off) * smoothstep(0.02, 0.35, up))
		return most
	var past := func(turn: float, up: float) -> float:        # how far over the break, whose line slants round the block
		return up - broke.x - 0.07 * cos(turn - broke.y)
	var at := func(turn: float, up: float) -> Vector3:
		# (a square with its corners worn off, and no two sides of one length)
		var wide := 1.0 / pow(pow(absf(cos(turn)), 3.2) + pow(absf(sin(turn)), 3.2), 1.0 / 3.2)
		wide *= 0.92 + 0.07 * sin(turn * 2.0 + float(ph[0]) + up * 1.4) + 0.06 * sin(turn * 3.0 + float(ph[1]) - up * 2.3) + 0.035 * sin(turn * 7.0 + float(ph[2]) + up * 5.0)
		var lay := clampf(up, 0.0, 1.0) * 8.0
		var g0 := mini(int(lay), 7)
		wide *= lerpf(girths[g0], girths[g0 + 1], smoothstep(0.55, 0.9, lay - float(g0)))
		if split and up >= 0.0:
			var over: float = past.call(turn, up)
			wide *= (1.0 - float(cleft.call(turn, up))) * (1.0 - 0.14 * exp(-over * over / 0.0012))
			wide *= 1.0 + 0.16 * smoothstep(0.03, 0.30, over)
		var y := (up * h) if up >= 0.0 else -root
		var p := foot + turned * Vector3(cos(turn) * half_x * wide, 0, sin(turn) * half_z * wide) + lean * y
		if split:
			p += Vector3(cos(broke.y), 0, sin(broke.y)) * crack * half_x * smoothstep(0.0, 0.05, float(past.call(turn, up))) * lerpf(0.7, 1.35, clampf(up, 0.0, 1.0))
		# (the slant of its top is in the whole block, more and more towards the top: were it in the top alone, the low side of a broad
		# low block would hang under the ring beneath and stick out as a plate)
		p.y += (cos(turn - high) - 1.0) * 0.5 * minf(crest * maxf(half_x, half_z), h * 0.48) * lay * lay / 64.0
		if up >= 1.0:
			p.y += 0.018 * h * sin(turn * 3.0 + float(ph[2]))
		return p
	var shade := func(turn: float, up: float) -> Color:
		var u := clampf(up, 0.0, 1.0)
		var deep := 1.0 - u                                  # deep and blue below, full of air above
		var hue := clampf(own * 0.25 + u * 0.66, 0.0, 0.999) * 3.0
		var role: Array = g.get("blade", [])
		var c := col("blade", 0.0) if role.size() < 4 else (role[int(hue)] as Color).lerp(role[int(hue) + 1], fposmod(hue, 1.0))
		var k := lerpf(1.14, 0.70, deep) * dark[mini(int(u * 8.0), 7)] * (1.0 + 0.05 * sin(turn * 5.0 + float(ph[1])))
		if split and up >= 0.0:                                 # old clear ice in the break and the clefts
			var over: float = past.call(turn, up)
			var cut := clampf(float(cleft.call(turn, up)) * 3.0 + 0.8 * exp(-over * over / 0.0016), 0.0, 1.0)
			var blue := col("blade", 0.0) if role.is_empty() else role[0] as Color
			c = c.lerp(Color(blue.r * 0.45, blue.g * 0.72, blue.b * 0.95), cut * 0.85)
		return Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0), 1.0)
	for k in steps + 1:
		var u1 := -1.0 if k == 0 else float(k - 1) / float(steps)
		var u2 := float(k) / float(steps)
		for q in sides:
			var t1 := TAU * float(q) / float(sides) + float(ph[0])
			var t2 := TAU * float(posmod(q + 1, sides)) / float(sides) + float(ph[0])
			var a: Vector3 = at.call(t1, u1)
			var b: Vector3 = at.call(t2, u1)
			var e: Vector3 = at.call(t1, u2)
			var f: Vector3 = at.call(t2, u2)
			var ca: Color = shade.call(t1, u1)
			var cb: Color = shade.call(t2, u1)
			var ce: Color = shade.call(t1, u2)
			var cf: Color = shade.call(t2, u2)
			for half: Array in ([[a, e, b, ca, ce, cb], [b, e, f, cb, ce, cf]] if posmod(q + k, 2) == 0 else [[a, f, b, ca, cf, cb], [a, e, f, ca, ce, cf]]):
				var nm := ((half[1] as Vector3) - (half[0] as Vector3)).cross((half[2] as Vector3) - (half[0] as Vector3)).normalized()
				# (out from the block's own axis at that height: a slab that leans has its foot and its head to either side of its middle)
				var mid := ((half[0] as Vector3) + (half[1] as Vector3) + (half[2] as Vector3)) / 3.0
				var axis := foot + lean * ((mid.y - foot.y) / lean.y)
				if not split and nm.dot(mid - axis) < 0.0:       # (in a cleft "away from the axis" says nothing; the sides are all wound outwards)
					nm = -nm
				if nm.y > 0.74 and has("cap"):               # snow lies on its ledges
					var w := col("cap", own, 1.0)
					tri(half[0], half[1], half[2], nm, w, w, w, Vector3.ZERO, STONE, Vector2.ZERO)
				else:
					tri(half[0], half[1], half[2], nm, half[3], half[4], half[5], Vector3.ZERO, STONE, Vector2.ZERO)
	var mid_top := Vector3.ZERO
	for q in sides:
		mid_top += (at.call(TAU * float(q) / float(sides) + float(ph[0]), 1.0) as Vector3) / float(sides)
	mid_top.y += 0.03 * h
	for q in sides:
		var p1: Vector3 = at.call(TAU * float(q) / float(sides) + float(ph[0]), 1.0)
		var p2: Vector3 = at.call(TAU * float(posmod(q + 1, sides)) / float(sides) + float(ph[0]), 1.0)
		var u := (p2 - p1).cross(mid_top - p1).normalized()
		u = u if u.y > 0.0 else -u
		var w := col("cap", own, 1.0) if has("cap") and u.y > 0.5 else (shade.call(0.0, 1.0) as Color)
		tri(p1, p2, mid_top, u, w, w, w, Vector3.ZERO, STONE, Vector2.ZERO)
	if not has("cap") or lod == FAR or not great:
		return
	# The drift: it stops nobody (LEAF without sway), so a man wades through it to the ice.
	for q in sides:
		var ring: Array[Vector3] = []
		for t: float in [TAU * float(q) / float(sides) + float(ph[0]), TAU * float(posmod(q + 1, sides)) / float(sides) + float(ph[0])]:
			var lee := 0.5 + 0.5 * cos(t - float(drift[0]))
			var wall: Vector3 = at.call(t, 0.0)
			var way := Vector3(wall.x - foot.x, 0, wall.z - foot.z).normalized()
			var lies := float(drift[1]) * (0.35 + 0.65 * lee)
			ring.append(wall - way * 0.06 + Vector3(0, lies, 0))
			ring.append(wall + way * float(drift[2]) * (0.3 + 0.35 * lee) + Vector3(0, lies * 0.35, 0))
			ring.append(wall + way * float(drift[2]) * (0.8 + 1.1 * lee) + Vector3(0, -0.5, 0))
		var w2 := col("cap", 0.99, 1.0)
		for band in 2:
			for tr: Array in [[ring[band], ring[band + 1], ring[band + 3]], [ring[band + 1], ring[band + 4], ring[band + 3]]]:
				var nn := ((tr[1] as Vector3) - (tr[0] as Vector3)).cross((tr[2] as Vector3) - (tr[0] as Vector3)).normalized()
				nn = nn if nn.y > 0.0 else -nn
				tri(tr[0], tr[1], tr[2], nn.lerp(Vector3.UP, 0.5).normalized(), w2, w2, w2, Vector3.ZERO, LEAF, Vector2.ZERO)


## A fallen trunk, mossed over, its root plate torn up at one end, with ferns and shelf mushrooms.
func _deadfall() -> void:
	stream(200)
	var l := num("length", 2.7)
	var rad := num("girth", 0.24)
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 6:
		var t := float(i) / 5.0
		pts.append(Vector3(lerpf(-l * 0.5, l * 0.5, t), rad * 0.72 + rr(-0.02, 0.05), rr(-0.08, 0.08)))
		rs.append(rad * lerpf(1.0, 0.62, t))
	limb(pts, rs, "bark", 8, 0.22, 1.5)
	var ring := col("wood" if has("wood") else "bark", 0.5, 2.0)
	for s in 8:                                            # the broken end's pale rings
		var a1 := TAU * float(s) / 8.0
		var a2 := TAU * float(s + 1) / 8.0
		var o := pts[5] + Vector3(0.01, 0, 0)
		tri(o, o + Vector3(0, cos(a1), sin(a1)) * rs[5] * 0.95, o + Vector3(0, cos(a2), sin(a2)) * rs[5] * 0.95, Vector3.RIGHT, Color(ring.r * 0.6, ring.g * 0.6, ring.b * 0.6), ring, ring, Vector3.ZERO, WOOD, Vector2.ZERO)
	if lod == FAR:
		return
	for i in 7:                                            # roots in the air
		var a := TAU * (float(i) + r() * 0.5) / 7.0
		var to := pts[0] + Vector3(-0.35, cos(a), sin(a)) * rad * rr(1.7, 2.6)
		to.y = maxf(to.y, 0.0)
		bough(pts[0], to, rad * 0.32, 0.015, "bark", 4, 0.0, 2, 0.6)
	for i in 3:
		var f := along(pts, rr(0.45, 0.95))
		bough(f, f + Vector3(rr(0.2, 0.5), rr(0.25, 0.7), rr(-0.6, 0.6)), 0.05, 0.012, "bark", 4, 0.0, 2)
	stream(400)
	if has("cap") and lod == NEAR:
		for i in 7:
			var s2 := 1.0 if r() > 0.5 else -1.0
			var o2 := along(pts, rr(0.15, 0.85)) + Vector3(0, rad * rr(-0.1, 0.55), s2 * rad * 0.85)
			leaf(o2, Vector3(rr(-0.4, 0.4), 0.05, s2), 0.15, 0.20, Vector3.UP, col("cap", r(), 0.8), col("cap", r(), 1.3), 0.0, 1.0, false, 0.05)
	if has("fern"):
		for i in 4:
			var o3 := Vector3(rr(-l * 0.45, l * 0.45), 0, (rad + 0.15) * (1.0 if posmod(i, 2) == 0 else -1.0))
			for k in 7:
				var b := TAU * float(k) / 7.0
				leaf(o3, Vector3(cos(b), rr(0.55, 1.0), sin(b)), rr(0.28, 0.44), 0.10, Vector3.UP, col("fern", r(), 0.8), col("fern", r(), 1.25), 0.5)
