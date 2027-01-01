extends RefCounted
## What one sees of a house from within, worked finer than a voxel: read off the finished voxels, for every house alike. The voxels stay
## the body and the outside; the skin lies a finger's breadth before them, seen from the room alone. Lime in one soft coat instead of
## squares, posts and rails as hewn timbers, a stepped brace as the one straight timber it stands for, floors and ceilings in boards,
## the thatch as one slope with its rafters, chimney breasts in courses.
##
## read() finds the rooms' air inside the given boxes and notes each face that looks into it; draw() works them, plane by plane. What is not
## to be skinned (furniture drawn by itself) has been taken out of the volume before.
## Coordinates are the volume's voxels; `at` moves them into the prefab's (finish_structure's offset, in voxels). Runs on a worker.

const FineCraft := preload("res://world/grammar/fine_craft.gd")
const NONE := 0
const LIME := 1
const TIMBER := 2
const BOARD := 3
const STONE := 4
const BRICK := 5
const THATCH := 6
const GLASS := 7
## Palette groups by what is worked for them; any other stays a voxel.
const OF_GROUP := {"plast": LIME, "daub": LIME, "wood": TIMBER, "oak": TIMBER, "timber": TIMBER, "plank": BOARD, "floor": BOARD, "stone": STONE, "ashlar": STONE,
	"cobble": STONE, "mortar": STONE, "flint": STONE, "drystone": STONE, "slate": STONE, "dstone": STONE, "cstone": STONE, "found": STONE, "brick": BRICK, "straw": THATCH, "thatch": THATCH, "hay": THATCH, "pane": GLASS, "lead": GLASS}  # theme-lint: ok (palette groups' keys)
const DIRS: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]
const POST := 10                       # a run of timber so long is one timber
const RAIL := 6

var vol: VoxelVolume
var k: FineCraft
var at := Vector3.ZERO
## The house's own stuffs: {lime, beam, board, floor, stone, brick, thatch}, roles of `k`; and how wide its boards are.
var stuff := {"lime": "lime", "beam": "beam", "board": "board", "floor": "floor", "stone": "stone", "brick": "brick", "thatch": "thatch", "tile": "tile"}
var plank := 6
var on_floor := false                  # a floor is being drawn: what treads on it and falls on it shows (HouseLook._worn)
var tiled := -1                        # the level whose floor is laid in tiles, not boards
var planes := {}                       # Vector2i(direction, plane) -> {Vector2i(u, v): what}
var roof := {}                         # Vector2i(x, z) -> the thatch's underside there
var _what := PackedByteArray()


func _init(p_vol: VoxelVolume, pal: VoxelPalette, craft: FineCraft, p_at: Vector3) -> void:
	vol = p_vol
	k = craft
	at = p_at
	_what.resize(256)
	for g: StringName in pal.groups:
		var w := int(OF_GROUP.get(String(g), NONE))
		if w != NONE:
			for id: int in pal.groups[g]:
				_what[id] = w


# ------------------------------------------------------------------ reading

## `rooms`: boxes of the rooms' floors [Rect2i in x and z, the floor's level, how high it may go]. The air is what one can reach from the
## open floor without leaving their boxes; a column with no roof over it is out of doors.
func read(rooms: Array) -> void:
	var size := vol.get_size()
	var data := vol.get_data()
	var sx := size.x
	var layer := size.x * size.z
	var inside := PackedByteArray()                       # 1: in a room's box; 2: air one reaches
	inside.resize(data.size())
	var todo := PackedInt32Array()
	for r: Array in rooms:
		var box: Rect2i = (r[0] as Rect2i).intersection(Rect2i(1, 1, size.x - 2, size.z - 2))
		for z in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var top := size.y - 2
				while top > int(r[1]) and data[x + z * sx + top * layer] == 0:
					top -= 1
				top = mini(top, int(r[1]) + int(r[2]))
				for y in range(int(r[1]), top + 1):
					var i := x + z * sx + y * layer
					if data[i] == 0 and inside[i] == 0:
						inside[i] = 1
				var foot := x + z * sx + int(r[1]) * layer
				if inside[foot] == 1:
					inside[foot] = 2
					todo.append(foot)
	var step := PackedInt32Array([1, -1, sx, -sx, layer, -layer])
	var head := 0
	while head < todo.size():
		var i2 := todo[head]
		head += 1
		for k2 in 6:
			var q := i2 + step[k2]
			var id := data[q]
			if id == 0:
				if inside[q] == 1:
					inside[q] = 2
					todo.append(q)
				continue
			var w := _what[id]
			if w == NONE:
				continue
			var x2 := q % sx
			var y2 := q / layer
			var z2 := (q % layer) / sx
			if w == THATCH:
				if k2 == 4:
					var c := Vector2i(x2, z2)
					roof[c] = mini(int(roof.get(c, y2)), y2)
				continue
			var key := Vector2i(k2, x2 if k2 < 2 else (z2 if k2 < 4 else y2))
			if not planes.has(key):
				planes[key] = {}
			planes[key][Vector2i(z2 if k2 < 2 else x2, z2 if k2 > 3 else y2)] = w


## The windows, as the day comes in by them: [the middle of the light, the way into the room, half its width, half its height], the largest
## first. Lights that a mullion parts are one window.
func panes() -> Array:
	var out: Array = []
	for key: Vector2i in planes:
		if key.x > 3:
			continue
		var glass := {}
		for p: Vector2i in planes[key]:
			if int(planes[key][p]) == GLASS:
				glass[p] = true
		while not glass.is_empty():
			var part: Array = [glass.keys()[0]]
			glass.erase(part[0])
			var i := 0
			var box := Rect2i(part[0], Vector2i.ONE)
			while i < part.size():
				var c: Vector2i = part[i]
				i += 1
				box = box.merge(Rect2i(c, Vector2i.ONE))
				for dy in range(-1, 2):
					for dx in range(-3, 4):
						if glass.erase(c + Vector2i(dx, dy)):
							part.append(c + Vector2i(dx, dy))
			if part.size() < 12:
				continue
			var n := -Vector3(DIRS[key.x])
			var on := float(key.y) + (0.0 if n.x + n.z < 0.0 else 1.0)
			var mid := Vector2(box.position) + Vector2(box.size) * 0.5
			out.append([(Vector3(on, mid.y, mid.x) if key.x < 2 else Vector3(mid.x, mid.y, on)) + at, n, float(box.size.x) * 0.5, float(box.size.y) * 0.5])
	out.sort_custom(func(a: Array, b: Array) -> bool: return float(a[2]) * float(a[3]) > float(b[2]) * float(b[3]))
	return out


# ------------------------------------------------------------------ drawing

func draw() -> void:
	var keys := planes.keys()
	keys.sort()
	for key: Vector2i in keys:
		var cells: Dictionary = planes[key]
		var i := key.x
		var n := -Vector3(DIRS[i])
		# the face's plane: the voxel's side toward the room
		var on := float(key.y) + (0.0 if n.x + n.y + n.z < 0.0 else 1.0)
		if i < 2:
			_wall(Vector3(on, 0, 0) + at, Vector3.BACK, n, cells)
		elif i < 4:
			_wall(Vector3(0, 0, on) + at, Vector3.RIGHT, n, cells)
		else:
			on_floor = n.y > 0.0
			_flat(Vector3(0, on, 0) + at, n, cells)
			on_floor = false
	_thatch()


func _wall(o: Vector3, u: Vector3, n: Vector3, cells: Dictionary) -> void:
	var left := cells.duplicate()
	var role := String(stuff["beam"])
	# posts, then rails between them, then what goes aslant
	for r: Rect2i in _runs(left, TIMBER, true, POST):
		_timber(role, o, u, n, r, true)
	for r2: Rect2i in _runs(left, TIMBER, false, RAIL):
		_timber(role, o, u, n, r2, false)
	for c: Array in _clumps(left, TIMBER):
		if _aslant(role, o, u, n, c):                   # the lime goes on under it: no step of it shows beside the one timber
			for p: Vector2i in c:
				left[p] = LIME
	_slopes(o, u, n, cells)
	for w: int in [LIME, BOARD, STONE, BRICK]:
		for f: Rect2i in _rects(left, w):
			_field(o, u, n, f, w)


func _timber(role: String, o: Vector3, u: Vector3, n: Vector3, r: Rect2i, up: bool) -> void:
	var c := Vector2(r.position) + Vector2(r.size) * 0.5
	if up:
		k.bar(role, o + u * c.x + Vector3.UP * r.position.y, o + u * c.x + Vector3.UP * r.end.y, n, float(r.size.x) * 0.5 + 0.08, 0.55,
			{"segs": maxi(2, r.size.y / 12), "wob": 0.12, "strips": mini(3, r.size.x + 1), "no_ends": true, "face": true})
	else:
		k.bar(role, o + u * r.position.x + Vector3.UP * c.y, o + u * r.end.x + Vector3.UP * c.y, n, float(r.size.y) * 0.5 + 0.08, 0.48,
			{"segs": maxi(1, r.size.x / 12), "wob": 0.1, "strips": mini(3, r.size.y + 1), "no_ends": true, "face": true})


## Where a wall ends in steps under a slope, one board lies over the teeth.
func _slopes(o: Vector3, u: Vector3, n: Vector3, cells: Dictionary) -> void:
	for side: int in [-1, 1]:
		var edge := {}                                            # along -> the last row, down or up
		for p: Vector2i in cells:
			edge[p.x] = maxi(int(edge.get(p.x, -9999)), p.y * side)
		var xs := edge.keys()
		xs.sort()
		var i := 0
		while i < xs.size() - 1:
			var j := i
			var way := 0
			var flat := 0
			while j < xs.size() - 1 and int(xs[j + 1]) == int(xs[j]) + 1:
				var step := int(edge[xs[j + 1]]) - int(edge[xs[j]])
				if step == 0:
					flat += 1
					if flat > 2:
						break
				elif absi(step) > 3 or (way != 0 and signi(step) != way):
					break
				else:
					way = signi(step)
					flat = 0
				j += 1
			j -= mini(flat, j - i)
			var rise := absi(int(edge[xs[j]]) - int(edge[xs[i]]))
			if j - i >= 5 and rise >= 4:
				var at0 := Vector2(float(xs[i]) + 0.5, float(int(edge[xs[i]]) * side) + (1.0 if side > 0 else 0.0) - 0.4 * side)
				var at1 := Vector2(float(xs[j]) + 0.5, float(int(edge[xs[j]]) * side) + (1.0 if side > 0 else 0.0) - 0.4 * side)
				k.bar(String(stuff["beam"]), o + u * at0.x + Vector3.UP * at0.y, o + u * at1.x + Vector3.UP * at1.y, n, 1.9, 0.5, {"segs": 2, "wob": 0.08, "strips": 3, "no_ends": true})
			i = maxi(j, i + 1)


## The one timber a flight of steps stands for: from the middle of its lowest row to the middle of its highest.
func _aslant(role: String, o: Vector3, u: Vector3, n: Vector3, c: Array) -> bool:
	var lo := 9999
	var hi := -9999
	for p: Vector2i in c:
		lo = mini(lo, p.y)
		hi = maxi(hi, p.y)
	if c.size() < 6 or hi - lo < 4:
		for p2: Vector2i in c:
			k.block(role, o, u, Vector3.UP, n, p2.x, p2.y, p2.x + 1, p2.y + 1, 0.4, 0.08, 0.3)
		return false
	var ends := [Vector2.ZERO, Vector2.ZERO]
	for e in 2:
		var row := lo if e == 0 else hi
		var got := 0
		for p3: Vector2i in c:
			if p3.y == row:
				ends[e] += Vector2(float(p3.x) + 0.5, float(row) + (0.0 if e == 0 else 1.0))
				got += 1
		ends[e] /= float(got)
	var a: Vector2 = ends[0]
	var b: Vector2 = ends[1]
	k.bar(role, o + u * a.x + Vector3.UP * a.y, o + u * b.x + Vector3.UP * b.y, n, 1.0, 0.42, {"segs": 3, "wob": 0.14, "no_ends": true, "face": true})
	return true


func _field(o: Vector3, u: Vector3, n: Vector3, f: Rect2i, w: int) -> void:
	var x0 := float(f.position.x)
	var x1 := float(f.end.x)
	var y0 := float(f.position.y)
	var y1 := float(f.end.y)
	match w:
		LIME:
			var nu := maxi(1, ceili((x1 - x0) / 7.0))
			var nv := maxi(1, ceili((y1 - y0) / 7.0))
			var tone := func(a: float, b: float) -> Color:
				var s := _soft(a * 0.10 + o.x * 0.7 + o.z, b * 0.12) * 0.16 + _soft(a * 0.45, b * 0.45 + 40.0) * 0.06
				var c := k.col(String(stuff["lime"]), 0.0, 0.92 + s)
				var warm := smoothstep(0.1, 0.8, _soft(a * 0.07 + o.z, b * 0.08 + 11.0))
				return Color(c.r, c.g * lerpf(1.0, 0.95, warm), c.b * lerpf(1.0, 0.87, warm), c.a)
			for i in nu:
				for j in nv:
					var a0 := lerpf(x0, x1, float(i) / float(nu))
					var a1 := lerpf(x0, x1, float(i + 1) / float(nu))
					var b0 := lerpf(y0, y1, float(j) / float(nv))
					var b1 := lerpf(y0, y1, float(j + 1) / float(nv))
					var p := o + n * 0.1
					k.quad(p + u * a0 + Vector3.UP * b0, p + u * a1 + Vector3.UP * b0, p + u * a1 + Vector3.UP * b1, p + u * a0 + Vector3.UP * b1, n,
						tone.call(a0, b0), tone.call(a1, b0), tone.call(a1, b1), tone.call(a0, b1), FineCraft.STONE)
		BOARD:
			var role := String(stuff["board"])
			k.plain("dark", o + n * 0.06 + u * x0 + Vector3.UP * y0, o + n * 0.06 + u * x1 + Vector3.UP * y0, o + n * 0.06 + u * x1 + Vector3.UP * y1, o + n * 0.06 + u * x0 + Vector3.UP * y1, n)
			var x := x0
			while x < x1 - 0.1:
				var wide := k.between(4.6, 6.6)
				if x1 - x - wide < 3.0:
					wide = x1 - x
				k.block(role, o, u, Vector3.UP, n, x + 0.06, y0, x + wide - 0.06, y1, k.between(0.2, 0.34), 0.16, k.rnd(), k.between(0.86, 1.06))
				x += wide
		_:
			var stone := String(stuff["stone" if w == STONE else "brick"])
			if f.size.x < 3 or f.size.y < 3:
				k.block(stone, o, u, Vector3.UP, n, x0 + 0.06, y0 + 0.06, x1 - 0.06, y1 - 0.06, 0.4, 0.2, k.rnd(), k.between(0.9, 1.08))
			else:
				k.masonry(stone, o, u, Vector3.UP, n, x0, y0, x1, y1, 5.0 if w == STONE else 2.6)


## A floor (it looks up) or a ceiling (down): boards the long way of each piece of it; over a room the joists that carry them.
func _flat(o: Vector3, n: Vector3, cells: Dictionary) -> void:
	for f: Rect2i in _rects(cells, STONE) + _rects(cells, BRICK):
		k.block(String(stuff["stone"]), o, Vector3.RIGHT, Vector3.BACK, n, f.position.x + 0.05, f.position.y + 0.05, f.end.x - 0.05, f.end.y - 0.05, 0.3, 0.2, k.rnd())
	var wood := {}
	if n.y > 0.0 and roundi(o.y - at.y) == tiled:
		_tiles(o, n, cells)
		return
	for p: Vector2i in cells:
		if int(cells[p]) == BOARD or int(cells[p]) == TIMBER:
			wood[p] = BOARD
	for part: Array in _clumps(wood, BOARD, false):
		var box := Rect2i(part[0], Vector2i.ONE)
		for p2: Vector2i in part:
			box = box.expand(p2 + Vector2i.ONE).expand(p2)
		var mine := {}
		for p3: Vector2i in part:
			mine[p3] = true
		_boards(o, n, box, mine, box.size.x >= box.size.y)


## Square tiles of burnt clay, six to a side, cut where the wall or the hearth comes.
func _tiles(o: Vector3, n: Vector3, cells: Dictionary) -> void:
	var by := {}
	for p: Vector2i in cells:
		if int(cells[p]) != BOARD and int(cells[p]) != TIMBER:
			continue
		var t := Vector2i(floori(float(p.x) / 6.0), floori(float(p.y) / 6.0))
		if not by.has(t):
			by[t] = {}
		by[t][p] = BOARD
	for t2: Vector2i in by:
		for f: Rect2i in _rects(by[t2], BOARD):
			var m := k.col("mortar", 0.3, 1.0)
			var q := o + n * 0.04
			k.quad(q + Vector3(f.position.x, 0, f.position.y), q + Vector3(f.end.x, 0, f.position.y), q + Vector3(f.end.x, 0, f.end.y), q + Vector3(f.position.x, 0, f.end.y), n, m, m, m, m, FineCraft.STONE)
			var e := 0.14 if mini(f.size.x, f.size.y) > 1 else 0.05
			k.block(String(stuff["tile"]), o, Vector3.RIGHT, Vector3.BACK, n, f.position.x + e, f.position.y + e, f.end.x - e, f.end.y - e, k.between(0.2, 0.3), e, k.rnd(), k.between(0.86, 1.08))


func _boards(o: Vector3, n: Vector3, box: Rect2i, mine: Dictionary, along_x: bool) -> void:
	var down := n.y < 0.0
	var role := String(stuff["board" if down else "floor"])
	var u := Vector3.RIGHT if along_x else Vector3.BACK
	var v := Vector3.BACK if along_x else Vector3.RIGHT
	var u0 := box.position.x if along_x else box.position.y
	var u1 := box.end.x if along_x else box.end.y
	var v0 := box.position.y if along_x else box.position.x
	var v1 := box.end.y if along_x else box.end.x
	var row := v0
	while row < v1:
		var wide := mini(plank, v1 - row)
		if v1 - row - wide < 3:
			wide = v1 - row
		var from := -1
		for a in range(u0, u1 + 1):
			var full := 0
			for b in range(row, row + wide):
				if a < u1 and mine.has(Vector2i(a, b) if along_x else Vector2i(b, a)):
					full += 1
			if full == wide:
				from = a if from < 0 else from
				continue
			if from >= 0:
				_run_of_boards(role, o, u, v, n, from, a, row, wide)
				from = -1
			for b2 in range(row, row + wide):          # beside a hearth, a post, the stair's well: what is left of the board
				if a < u1 and mine.has(Vector2i(a, b2) if along_x else Vector2i(b2, a)):
					var c := k.col(role, 0.3, 0.92)
					var q := o + n * 0.12 + u * float(a) + v * float(b2)
					k.quad(q, q + u, q + u + v, q + v, n, c, c, c, c)
		row += wide
	if down and mini(box.size.x, box.size.y) > 24:
		var x := box.position.x + 6
		while x < box.end.x - 3:
			var from2 := -1
			for z in range(box.position.y, box.end.y + 1):
				var on := mine.has(Vector2i(x, z)) and mine.has(Vector2i(x + 1, z))
				if on and from2 < 0:
					from2 = z
				elif not on and from2 >= 0:
					if z - from2 > 5:
						k.bar(String(stuff["beam"]), o + Vector3(float(x) + 1.0, -0.7, from2), o + Vector3(float(x) + 1.0, -0.7, z), Vector3.DOWN, 1.3, 1.0, {"segs": maxi(1, (z - from2) / 14), "wob": 0.12, "no_ends": true, "face": true})
					from2 = -1
			x += 13


func _run_of_boards(role: String, o: Vector3, u: Vector3, v: Vector3, n: Vector3, from: int, to: int, row: int, wide: int) -> void:
	var dark := o + n * 0.05
	k.plain("dark", dark + u * from + v * row, dark + u * to + v * row, dark + u * to + v * (row + wide), dark + u * from + v * (row + wide), n)
	var s := float(from)
	while s < float(to) - 0.1:
		var long := k.between(26.0, 58.0)
		if float(to) - s - long < 12.0:
			long = float(to) - s
		var mid := v * (float(row) + float(wide) * 0.5) - n * (0.16 - k.between(0.0, 0.08))
		k.bar(role, o + mid + u * (s + 0.08), o + mid + u * (s + long - 0.08), n, float(wide) * 0.5 - 0.1, 0.4, {"top": true, "segs": maxi(1, int(long / 12.0)), "strips": 4, "edge": 0.14})
		s += long


## The thatch from below: one slope through the inner corners of its steps, streaked down the fall, rafters under it.
func _thatch() -> void:
	if roof.is_empty():
		return
	var low := func(x: int, z: int) -> float:             # at a corner between four columns: no step hangs lower
		var y := INF
		for q: Vector2i in [Vector2i(x - 1, z - 1), Vector2i(x, z - 1), Vector2i(x - 1, z), Vector2i(x, z)]:
			if roof.has(q):
				y = minf(y, float(roof[q]))
		return y - 0.1
	var role := String(stuff["thatch"])
	var done := {}
	var cells := roof.keys()
	cells.sort()
	for c: Vector2i in cells:
		if done.has(c):
			continue
		# a bundle is one straw wide and as long as its shade reaches and the slope keeps straight: five at most
		var long := 1
		while long < 5 and roof.has(c + Vector2i(0, long)) and c.y / 5 == (c.y + long) / 5 and _straight(low, c, long + 1):
			long += 1
		for l in long:
			done[c + Vector2i(0, l)] = true
		var y00: float = low.call(c.x, c.y)
		var y10: float = low.call(c.x + 1, c.y)
		var y11: float = low.call(c.x + 1, c.y + long)
		var y01: float = low.call(c.x, c.y + long)
		if maxf(maxf(y00, y10), maxf(y11, y01)) - minf(minf(y00, y10), minf(y11, y01)) > 6.0 * float(long):
			continue                                        # the edge of a dormer or a breast: its own faces are drawn
		var a := at + Vector3(c.x, y00, c.y)
		var b := at + Vector3(c.x + 1, y10, c.y)
		var d := at + Vector3(c.x + 1, y11, c.y + long)
		var e := at + Vector3(c.x, y01, c.y + long)
		var nn := (d - a).cross(b - e).normalized()
		if nn.y > 0.0:
			nn = -nn
		var t := VoxelVolume.hash3(c.x, 5, 9)               # a bundle runs down the slope
		var q := k.col(role, t, 0.80 + 0.30 * VoxelVolume.hash3(c.x, 7, c.y / 5))
		k.quad(a, b, d, e, nn, q, q, q, q, 7.0)
	var box := Rect2i(roof.keys()[0], Vector2i.ONE)
	for c2: Vector2i in roof:
		box = box.expand(c2)
	var x := box.position.x + 7
	while x < box.end.x - 2:
		var pts: Array[Vector3] = []
		for z in range(box.position.y, box.end.y + 1):
			if roof.has(Vector2i(x, z)) and roof.has(Vector2i(x - 1, z)) and (pts.is_empty() or posmod(z - box.position.y, 7) == 0 or not roof.has(Vector2i(x, z + 1))):
				pts.append(at + Vector3(x, float(low.call(x, z)) - 0.8, float(z) + 0.5))
		for i in range(1, pts.size()):
			if absf(pts[i].z - pts[i - 1].z) < 10.0:
				k.bar(String(stuff["beam"]), pts[i - 1], pts[i], Vector3.DOWN, 1.0, 0.9, {"no_ends": true, "face": true, "strips": 2})
		x += 14


## Whether the thatch from `c` over `long` columns falls in one line on both its edges, to a fifth of a voxel.
static func _straight(low: Callable, c: Vector2i, long: int) -> bool:
	for x in [c.x, c.x + 1]:
		var a: float = low.call(x, c.y)
		var b: float = low.call(x, c.y + long)
		for i in range(1, long):
			if absf(float(low.call(x, c.y + i)) - lerpf(a, b, float(i) / float(long))) > 0.2:
				return false
	return true


# ------------------------------------------------------------------ cells

## Runs of `w` in `cells`, upright or level, at least `least` long; neighbours of the same reach are one timber. They are taken out.
static func _runs(cells: Dictionary, w: int, upright: bool, least: int) -> Array[Rect2i]:
	var step := Vector2i(0, 1) if upright else Vector2i(1, 0)
	var over := Vector2i(1, 0) if upright else Vector2i(0, 1)
	var found := {}                         # start -> length
	for p: Vector2i in cells:
		if int(cells[p]) != w or int(cells.get(p - step, NONE)) == w:
			continue
		var n := 1
		while int(cells.get(p + step * n, NONE)) == w:
			n += 1
		if n >= least:
			found[p] = n
	var out: Array[Rect2i] = []
	var starts := found.keys()
	starts.sort()
	for s: Vector2i in starts:
		if not found.has(s):
			continue
		var n2 := int(found[s])
		var wide := 1
		while wide < 4 and int(found.get(s + over * wide, -1)) == n2:
			wide += 1
		for i in wide:
			found.erase(s + over * i)
			for j in n2:
				cells.erase(s + over * i + step * j)
		out.append(Rect2i(s, over * wide + step * n2))
	return out


## What of `w` hangs together (over corners too, unless `corners` is false), each clump sorted.
static func _clumps(cells: Dictionary, w: int, corners := true) -> Array:
	var out: Array = []
	var left := {}
	for p: Vector2i in cells:
		if int(cells[p]) == w:
			left[p] = true
	var from := left.keys()
	from.sort()
	for s: Vector2i in from:
		if not left.has(s):
			continue
		left.erase(s)
		var part: Array = [s]
		var i := 0
		while i < part.size():
			var c: Vector2i = part[i]
			i += 1
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var q := c + Vector2i(dx, dy)
					if (corners or dx == 0 or dy == 0) and left.has(q):
						left.erase(q)
						part.append(q)
		out.append(part)
	return out


## `w` in as few oblongs as going along its rows gives.
static func _rects(cells: Dictionary, w: int) -> Array[Rect2i]:
	var left := {}
	for p: Vector2i in cells:
		if int(cells[p]) == w:
			left[p] = true
	var from := left.keys()
	from.sort()
	var out: Array[Rect2i] = []
	for s: Vector2i in from:
		if not left.has(s):
			continue
		var high := 1
		while left.has(s + Vector2i(0, high)):
			high += 1
		var wide := 1
		while true:
			var all := true
			for j in high:
				if not left.has(s + Vector2i(wide, j)):
					all = false
					break
			if not all:
				break
			wide += 1
		for i in wide:
			for j2 in high:
				left.erase(s + Vector2i(i, j2))
		out.append(Rect2i(s, Vector2i(wide, high)))
	return out


static func _soft(x: float, y: float) -> float:
	var ix := floori(x)
	var iy := floori(y)
	var fx := smoothstep(0.0, 1.0, x - float(ix))
	var fy := smoothstep(0.0, 1.0, y - float(iy))
	var a := lerpf(VoxelVolume.hash3(ix, iy, 91), VoxelVolume.hash3(ix + 1, iy, 91), fx)
	var b := lerpf(VoxelVolume.hash3(ix, iy + 1, 91), VoxelVolume.hash3(ix + 1, iy + 1, 91), fx)
	return lerpf(a, b, fy) * 2.0 - 1.0
