class_name SitePuzzlePieces
extends RefCounted
## Where the things of a level's puzzles stand (SitePuzzleHands says which there are), and what of them is stone: worker-safe,
## before the walk is measured (ValleySiteDungeons.prepare), so whoever walks there walks round them. What moves is
## SitePuzzleStage's.
##
## `built.works` = [{id, family, model, room, level, pieces: [Piece], board (field puzzles), tablets}], Piece = {id, kind, n,
## at (Vector3, the level's own voxels: the middle of its foot on the floor), out (Vector2i, toward whoever works it), high
## (voxels to its working part), w, d}. Things stand along the room's walls, in order, close together; what is a field
## (plates, mirrors, gutters, the statue's floor) lies in the room's middle, and becomes a stone table where the room is
## small. A room with no space at all is given it: the place is cleared, never the door, the stair or a chest.
## Nothing solid stands where it would shut the only way past it (Space.plugs): a ledge a body wide stays a way.
## Every puzzle has beside its own things a tablet (what it is, what is known of it) and the part that gives to blows.

const DARK_METAL := &"iron"        # theme-lint: ok (VoxelPalette group id)
const WARM_METAL := &"brass"        # theme-lint: ok (VoxelPalette group id)
const G := 2                               # voxels a square of the plan of a room
const FRONT := 14                          # free before a thing, for whoever works it
const HIGH := 34                           # free above the floor
const FOOT := {                            # [along the wall, out from it, height of the working part]
	"bell": [11, 7, 24], "fire": [10, 10, 15], "weight": [9, 7, 13], "scale": [44, 12, 18], "ring": [18, 7, 18],
	"dial": [14, 7, 18], "press": [9, 8, 14], "niche": [14, 9, 14], "lock": [16, 7, 16], "lever": [8, 7, 13],
	"handle": [14, 8, 16], "winch": [12, 9, 14], "basin": [22, 14, 12], "tablet": [12, 6, 16], "heart": [9, 9, 14], "key": [9, 5, 18],
	"chair": [15, 14, 20], "face": [14, 8, 13], "peg": [14, 5, 20], "figure": [14, 12, 20],
}
const FIELDS := {"beam": [18, 16, 14], "push": [18, 16, 14], "pipes": [16, 14, 12], "plates": [16, 14, 12, 11]}
const TABLE_PITCH := 6
const SIDES := {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "w": Vector2i(-1, 0)}
const TABLE_HIGH := 13
const BODY := 5                            # voxels a man's middle keeps from what stands higher than a step (SiteDungeonWalk's disc)

## Tests: as until 25 December: a thing may stand where it shuts the only way past it, and an island in a ring of water is no room.
static var planted_plug := false
## Tests: as until 1 January 2027: a thing may stand on a floor nobody gets to from the room's doors.
static var planted_pocket := false


static func lay(built: Dictionary, plan: Dictionary, level: int) -> Array:
	var works: Array = []
	var plans := {}
	var todo: Array = []                    # [room, spots, puzzle, work]
	for pz: Dictionary in (SiteLive.site(plan).puzzles as Dictionary).get("puzzles", []):
		var pid := String(pz.id)
		var here: bool = int(pz.level) == level and (built.rooms as Dictionary).has(String(pz.room))
		var w := {id = pid, family = String(pz.family), model = String(pz.model), room = String(pz.room), level = int(pz.level), here = here, pieces = [], tablets = []}
		if here:
			_puzzle(built, plan, level, pz, w, plans)
		var away := false
		for i in (pz.clues as Array).size():            # what is cut in another room, and the key that hangs there
			var c: Dictionary = pz.clues[i]
			var room := String(c.room)
			var kind := "key" if String(c.key).ends_with(".key") else "tablet"
			if room == String(pz.room) and kind != "key" or not (built.rooms as Dictionary).has(room):
				continue
			todo.append([room, kind, i, w])
			away = true
		if here or away:
			works.append(w)
	for t: Array in todo:
		var sp := _space(built, plan, level, String(t[0]), plans)
		var kind := String(t[1])
		var got := sp.along([FOOT[kind]], "")
		var piece := {id = "key0" if kind == "key" else "clue%d" % int(t[2]), kind = kind, n = int(t[2]), room = String(t[0])}
		_put_piece(built, sp, piece, got[0], FOOT[kind])
		(t[3].pieces as Array).append(piece)
	built["works"] = works
	if not planted_buried:
		_marks(built)
	return works


## Tests: as until 31 December: a riddle's great thing buries the marked spot in the middle of its room.
static var planted_buried := false

## The mark of a room's show piece (nothing lies or stands at it) is no reason to keep a riddle's board off the middle of the room, but where
## one has been laid over it, it goes to the nearest open floor. `was` is where it stood: the dwellers keep clear of that, as ever.
static func _marks(built: Dictionary) -> void:
	var vol: VoxelVolume = built.volume
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	for id: String in (built.get("mission_points", {}) as Dictionary):
		if not id.begins_with("set_piece:"):
			continue
		var mp: Dictionary = built.mission_points[id]
		var c := (mp.pos as Vector3i) - o
		if _open_floor(vol, c):
			continue
		var r: Dictionary = built.rooms[String(mp.room)]
		var found := false
		for d in range(6, 96, 3):
			for k in 24:
				var a := TAU * k / 24.0
				var q := c + Vector3i(roundi(cos(a) * d), 0, roundi(sin(a) * d))
				if not found and q.x > (r.lo as Vector3i).x - o.x and q.x < (r.hi as Vector3i).x - o.x and q.z > (r.lo as Vector3i).z - o.z and q.z < (r.hi as Vector3i).z - o.z and _open_floor(vol, q):
					mp["was"] = mp.pos
					mp["pos"] = q + o
					found = true
			if found:
				break


static func _open_floor(vol: VoxelVolume, q: Vector3i) -> bool:
	for dz in range(-6, 7, 3):
		for dx in range(-6, 7, 3):
			if vol.get_voxel(q.x + dx, q.y - 1, q.z + dz) == 0:
				return false
			for y in range(q.y, q.y + 30, 3):
				if vol.get_voxel(q.x + dx, y, q.z + dz) != 0:
					return false
	return true


static func _space(built: Dictionary, plan: Dictionary, level: int, room: String, plans: Dictionary) -> Space:
	if not plans.has(room):
		plans[room] = Space.new(built, plan, level, room)
	return plans[room]


static func _puzzle(built: Dictionary, plan: Dictionary, level: int, pz: Dictionary, w: Dictionary, plans: Dictionary) -> void:
	var sp := _space(built, plan, level, String(pz.room), plans)
	var model := String(pz.model)
	var things := SitePuzzleHands.pieces(pz)
	var shape := String((pz.get("hands", {}) as Dictionary).get("shape", ""))
	if shape != "":                                       # laid out by hand: it has things of its own
		for t0: Dictionary in things:
			t0["shape"] = shape
	var feet: Array = []                     # [foot, piece or null]
	var own_at: Dictionary = (pz.get("hands", {}) as Dictionary).get("at", {})      # {thing: [x, z, side it is worked from]}
	var frieze: Dictionary = (pz.get("hands", {}) as Dictionary).get("frieze", {})
	feet.append([FOOT.tablet if frieze.is_empty() else [2, 2, 16], {id = "sign", kind = "tablet", n = -1}])
	if not frieze.is_empty():
		feet[0][1]["shape"] = "frieze"
		feet[0][1]["frieze"] = frieze
		feet[0][1]["order"] = (pz.params as Dictionary).get("order", [])
	if FIELDS.has(model):
		_field(built, sp, pz, w, things)
		for t: Dictionary in things:
			if String(t.kind) == "winch":
				feet.append([FOOT.winch, t])
	elif model == "balance":
		feet.append([FOOT.scale, {id = "scale", kind = "scale", n = 0}])
		for t: Dictionary in things:
			if String(t.kind) == "weight":
				feet.append([FOOT.weight, t])
	elif model == "pools":
		for i in ((pz.params as Dictionary).caps as Array).size():
			feet.append([FOOT.basin, {id = "basin%d" % i, kind = "basin", n = i}])
	else:
		for t: Dictionary in things:
			feet.append([FOOT[String(t.get("shape", t.kind))], t])
	feet.append([FOOT.heart, {id = "heart", kind = "heart", n = 0}])
	var spots: Array = []
	if own_at.is_empty():
		spots = sp.along(feet.map(func(f: Array) -> Array: return f[0]), model)
	else:                                                # its author says where each stands; what is not said finds a wall
		for f: Array in feet:
			var q: Array = own_at.get(String(f[1].id), [])
			spots.append({x = int(q[0]), z = int(q[1]), out = SIDES[String(q[2])]} if q.size() == 3 else (sp.along([f[0]], model)[0] as Dictionary))
			sp.take_spot(spots.back(), f[0])
	for i in feet.size():
		var piece: Dictionary = feet[i][1]
		_put_piece(built, sp, piece, spots[i], feet[i][0])
		(w.pieces as Array).append(piece)
	# things that are worked at a part of something bigger: the pans of the scale, the wheels of the basins
	for t: Dictionary in things:
		var on := {}
		var off := 0
		match String(t.kind):
			"pan":
				on = _of(w, "scale")
				off = -15 if int(t.n) == 0 else 15
			"tap", "plug":
				on = _of(w, "basin%d" % int(t.n))
				off = 0 if String(t.kind) == "tap" or int(t.n) != 0 else 4
			"gate":
				on = _of(w, "basin%d" % (int(t.n) >> 3))
				off = 8 if (int(t.n) & 7) > (int(t.n) >> 3) else -8
		if on.is_empty():
			continue
		var out: Vector2i = on.out
		var right := Vector2i(out.y, -out.x)              # his right hand, when he stands before it
		t.merge({at = (on.at as Vector3) + Vector3(right.x, 0.0, right.y) * float(off), out = out, high = int(on.high), w = 8, d = int(on.d)})
		(w.pieces as Array).append(t)


static func _of(w: Dictionary, id: String) -> Dictionary:
	for p: Dictionary in w.pieces:
		if String(p.id) == id:
			return p
	return {}


## Things that lie as a field: on the floor where the room has it, else on a table.
static func _field(built: Dictionary, sp: Space, pz: Dictionary, w: Dictionary, things: Array) -> void:
	var P: Dictionary = pz.params
	var model := String(pz.model)
	var cols := int(P.w)
	var rows := int(P.h)
	var edge := 1 if model == "beam" else 0              # the light's lamp and the crystal stand round it
	var flat := model == "plates" or model == "pipes"
	var c := Vector2i(-1, -1)
	var pitch := 0
	for p: int in FIELDS[model]:
		var half := Vector2i(floori((cols + 2 * edge) * p * 0.5), floori((rows + 2 * edge) * p * 0.5))
		c = sp.middle(half, 4 if flat else 12, not flat)
		if c.x >= 0:
			pitch = p
			break
	var table := c.x < 0 and not flat
	if c.x < 0:
		pitch = TABLE_PITCH if table else int((FIELDS[model] as Array).back())
		var need := Vector2i(floori((cols + 2 * edge) * pitch * 0.5) + (3 if table else 0), floori((rows + 2 * edge) * pitch * 0.5) + (3 if table else 0))
		c = sp.middle(need, FRONT if table else 3, true)
		if c.x < 0:
			c = sp.make_room(need, FRONT if table else 3)
	var fy := sp.fy
	var vol: VoxelVolume = built.volume
	var pal: VoxelPalette = built.pal
	var x0 := c.x - floori(cols * pitch * 0.5)
	var z0 := c.y - floori(rows * pitch * 0.5)
	var high := 0
	if table:
		high = TABLE_HIGH
		var half2 := Vector2i(floori((cols + 2 * edge) * pitch * 0.5) + 2, floori((rows + 2 * edge) * pitch * 0.5) + 2)
		for x in range(c.x - half2.x, c.x + half2.x):
			for z in range(c.y - half2.y, c.y + half2.y):
				var rim := x < c.x - half2.x + 2 or x >= c.x + half2.x - 2 or z < c.y - half2.y + 2 or z >= c.y + half2.y - 2
				for y in range(0, TABLE_HIGH):
					if y >= TABLE_HIGH - 3 or not rim and y < TABLE_HIGH - 3:
						vol.set_voxel(x, fy + y, z, pal.ppick(&"dflag" if rim else &"dcobble", x, fy + y, z, 5.0))
	var hx := Vector2i(floori(cols * pitch * 0.5) + edge * pitch, floori(rows * pitch * 0.5) + edge * pitch)
	sp.take(c - hx - Vector2i.ONE * (3 if table else 0), c + hx + Vector2i.ONE * (3 if table else 0), 6)
	w["board"] = {x0 = x0, z0 = z0, y = fy + high, pitch = pitch, table = table, w = cols, h = rows}
	for t: Dictionary in things:
		var cell := Vector2i(-1, -1)
		match String(t.kind):
			"mirror": cell = Vector2i(int(P.mirrors[t.n][0]), int(P.mirrors[t.n][1]))
			"plate": cell = Vector2i(int(P.cells[t.n][0]), int(P.cells[t.n][1]))
			"gutter": cell = SitePuzzleHands.cell_of(int(P.rot_cells[t.n]), cols)
			"statue": cell = SitePuzzleHands.cell_of(int((pz.start as Array)[1]), cols)
		if cell.x < 0:
			continue
		t.merge({at = cell_at(w.board, cell), out = Vector2i.ZERO, high = 4 if flat else (6 if table else 14), w = pitch, d = pitch, cell = cell})
		(w.pieces as Array).append(t)
	# what of the field stands still
	var post: Array = pal.groups[&"dcobble"]
	var solid: Array = []
	if model == "beam":
		for b: Array in P.get("pillars", []):
			solid.append([Vector2i(int(b[0]), int(b[1])), 3 if not table else 1, 20 if not table else 7])
	elif model == "push":
		for b2: int in P.walls:
			solid.append([SitePuzzleHands.cell_of(b2, cols), floori(pitch * 0.5) - 1, 12 if not table else 5])
	for q: Array in solid:
		var at := cell_at(w.board, q[0])
		var r := int(q[1])
		for x in range(int(at.x) - r, int(at.x) + r):
			for z in range(int(at.z) - r, int(at.z) + r):
				for y in range(int(at.y), int(at.y) + int(q[2])):
					vol.set_voxel(x, y, z, int(post[posmod(x * 7 + y * 3 + z * 5, post.size())]))
	if not table and model == "beam":                     # the mirrors' posts, a hand thick
		for t2: Dictionary in things:
			for y in range(0, 9):
				for q2 in 4:
					vol.set_voxel(int((t2.at as Vector3).x) - 1 + (q2 & 1), fy + y, int((t2.at as Vector3).z) - 1 + (q2 >> 1), int(pal.groups[DARK_METAL][0]))


## The middle of a square of the field, on it (the level's own voxels).
static func cell_at(board: Dictionary, cell: Vector2i) -> Vector3:
	var p := float(board.pitch)
	return Vector3(float(board.x0) + (cell.x + 0.5) * p, float(board.y), float(board.z0) + (cell.y + 0.5) * p)


## Which square of the field a point (the level's own voxels) is over; (-1, -1) none. `rim`: that much of a square's edge is
## nobody's, so that a foot between two plates treads on neither.
static func cell_under(board: Dictionary, at: Vector3, rim := 0.12) -> Vector2i:
	var p := float(board.pitch)
	var x := (at.x - float(board.x0)) / p
	var z := (at.z - float(board.z0)) / p
	var c := Vector2i(floori(x), floori(z))
	if c.x < 0 or c.y < 0 or c.x >= int(board.w) or c.y >= int(board.h):
		return Vector2i(-1, -1)
	var fx := x - c.x
	var fz := z - c.y
	return c if fx >= rim and fx <= 1.0 - rim and fz >= rim and fz <= 1.0 - rim else Vector2i(-1, -1)


# ------------------------------------------------------------------ what of a thing is stone, wood or iron and stands still

static func _put_piece(built: Dictionary, sp: Space, piece: Dictionary, spot: Dictionary, foot: Array) -> void:
	var out: Vector2i = spot.out
	piece.merge({at = Vector3(float(spot.x), float(sp.fy), float(spot.z)), out = out, high = int(foot[2]), w = int(foot[0]), d = int(foot[1])}, true)
	var half := maxi(int(foot[0]), int(foot[1])) / 2 + 1
	var foot_at := Vector3i(int(spot.x), int(sp.fy), int(spot.z))
	(built.get_or_add("keep_wall", []) as Array).append({what = "riddle", lo = foot_at + Vector3i(-half, -1, -half), hi = foot_at + Vector3i(half + 1, int(foot[2]) + 1, half + 1)})
	var b := Bench.new(built, piece)
	match String(piece.get("shape", piece.kind)):
		"frieze":
			_frieze(b, piece)
		"chair":                                               # its back carved with whose it is
			for l: Vector2i in [Vector2i(-6, -5), Vector2i(5, -5), Vector2i(-6, 5), Vector2i(5, 5)]:
				b.box(l.x, 0, l.y, l.x + 1, 7, l.y + 1, &"dtimber")
			b.box(-6, 8, -5, 6, 9, 6, &"dplank")
			b.box(-6, 10, -6, 6, 26, -5, &"dtimber")
			b.box(-6, 10, -4, -5, 15, 6, &"dtimber")
			b.box(5, 10, -4, 6, 15, 6, &"dtimber")
			b.box(4, 16, 1, 7, 16, 6, &"dplank")               # a board on the arm, for the glass (SitePuzzleShapes)
			_emblem(b, int(piece.n), Vector3i(0, 20, -4))
		"face":                                                # a carved face with its mouth open, a wheel under it
			b.box(-6, 0, -4, 5, 32, -1, &"dcobble")
			b.box(-4, 20, 0, 3, 30, 1, &"dplaster")
			b.box(-3, 27, 2, -2, 27, 2, &"dark")
			b.box(1, 27, 2, 2, 27, 2, &"dark")
			b.box(-1, 24, 2, 0, 26, 3, &"dplaster")
			b.box(-2, 21, 2, 1, 22, 2, &"dark")
			_hood(b, int(piece.n))
		"peg":
			b.box(-7, 0, -3, 6, 28, -3, &"dplank")
			for x: int in [-7, -6, 5, 6]:                      # a frame round the board: stiles, rails, a carved head
				b.box(x, 0, -2, x, 29, -2, &"dtimber")
			for y: int in [0, 1, 28, 29]:
				b.box(-5, y, -2, 4, y, -2, &"dtimber")
			b.box(-8, 30, -3, 7, 30, -1, &"dtimber")
			b.box(-5, 31, -3, 4, 31, -2, &"dtimber")
			b.box(-2, 32, -3, 1, 32, -2, &"dtimber")
			for x2: int in [-7, 6]:
				b.box(x2, 13, -1, x2, 14, -1, DARK_METAL)
			b.box(-1, 20, -2, 1, 21, -2, &"dtimber")
			b.box(0, 21, -1, 0, 21, 1, &"dtimber")
			b.box(0, 22, 1, 0, 22, 1, &"dtimber")
			_brand(b, int(piece.n), Vector3i(0, 25, -2))
		"figure":                                              # a stone figure; its hand turns on the wrist (SitePuzzleShapes)
			_figure(b, int(piece.n))
		"bell":
			b.box(-5, 0, -1, -4, 29, 1, &"dtimber")
			b.box(4, 0, -1, 5, 29, 1, &"dtimber")
			b.box(-5, 28, -1, 5, 30, 1, &"dtimber")
			b.box(-5, 0, -3, -4, 1, 3, &"dtimber")
			b.box(4, 0, -3, 5, 1, 3, &"dtimber")
		"fire":
			for l: Vector2i in [Vector2i(-3, -3), Vector2i(3, -3), Vector2i(-3, 3), Vector2i(3, 3)]:
				b.box(l.x, 0, l.y, l.x, 9, l.y, DARK_METAL)
			b.box(-4, 9, -4, 4, 9, 4, DARK_METAL)
			for y in range(10, 13):
				b.box(-4, y, -4, 4, y, -4, DARK_METAL)
				b.box(-4, y, 4, 4, y, 4, DARK_METAL)
				b.box(-4, y, -4, -4, y, 4, DARK_METAL)
				b.box(4, y, -4, 4, y, 4, DARK_METAL)
			b.box(-3, 10, -3, 3, 11, 3, &"dtimber")
		"weight":
			b.box(-4, 0, -3, 4, 7, 3, &"dcobble")
			b.box(-4, 8, -3, 4, 8, 3, &"dflag")
		"scale":
			b.box(-4, 0, -4, 4, 2, 4, &"dflag")
			b.box(-1, 3, -1, 1, 27, 1, &"dtimber")
			b.box(-2, 26, -2, 2, 28, 2, DARK_METAL)
		"ring", "dial":
			b.box(-8 if String(piece.kind) == "ring" else -6, 0, -3, 8 if String(piece.kind) == "ring" else 6, 7, 1, &"dcobble")
			b.box(-1, 8, -3, 1, 19, -2, &"dflag")
			b.box(0, 28, -3, 0, 30, -2, WARM_METAL)
			b.box(-2, 26, -3, 2, 27, -3, &"dflag")
		"press":
			b.box(-4, 0, -3, 4, 11, 3, &"dcobble")
			b.box(-4, 12, -3, 4, 12, 3, &"dflag")
		"niche":
			b.box(-7, 0, -4, 6, 6, 4, &"dcobble")
			b.box(-7, 7, -4, -6, 18, 4, &"dflag")
			b.box(5, 7, -4, 6, 18, 4, &"dflag")
			b.box(-5, 7, -4, 4, 18, -4, &"dcobble")
			b.box(-7, 19, -4, 6, 21, 4, &"dflag")
			for i in int(piece.n) + 1:                           # which it is, from the door inward
				b.box(-6 + i * 2, 2, 5, -6 + i * 2, 4, 5, &"dplaster")
		"lock":
			b.box(-8, 0, -3, 7, 22, 0, &"dtimber")
			b.box(-8, 3, 1, 7, 4, 1, DARK_METAL)
			b.box(-8, 19, 1, 7, 20, 1, DARK_METAL)
			b.box(-3, 9, 1, 2, 15, 1, DARK_METAL)
			b.box(0, 11, 2, 0, 12, 2, &"dark")
		"lever":
			b.box(-3, 0, -3, 3, 5, 3, &"dcobble")
			b.box(-3, 6, -3, -2, 9, 3, DARK_METAL)
			b.box(2, 6, -3, 3, 9, 3, DARK_METAL)
			for i in int(piece.n) + 1:                           # which it is, in strokes on its foot (the key says "the second")
				var low := 1 if i < 4 else 4
				b.box(-3 + posmod(i, 4) * 2, low, 3, -3 + posmod(i, 4) * 2, low + (1 if int(piece.n) >= 4 else 3), 3, &"dplaster")
		"handle":
			b.box(-6, 0, -3, 6, 9, 3, &"dcobble")
			b.box(-6, 10, -3, 6, 24, -2, &"dflag")
			b.box(-1, 25, -3, 0, 26, -2, WARM_METAL)
		"winch":
			b.box(-6, 0, -2, -5, 14, 2, &"dtimber")
			b.box(5, 0, -2, 6, 14, 2, &"dtimber")
			b.box(-6, 0, -4, 6, 0, 4, &"dtimber")
		"basin":
			b.box(-11, 0, -7, 10, 1, 6, &"dcobble")
			b.box(-11, 2, -7, 10, 11, -6, &"dflag")
			b.box(-11, 2, 5, 10, 11, 6, &"dflag")
			b.box(-11, 2, -5, -10, 11, 4, &"dflag")
			b.box(9, 2, -5, 10, 11, 4, &"dflag")
		"tablet":
			b.box(-5, 0, -2, 5, 8, 1, &"dcobble")
			b.box(-6, 9, -2, 5, 22, -1, &"dflag")
			for r in 4:                                          # lines of cutting
				b.box(-4, 19 - r * 3, 0, 3 - (r * 2) % 5, 19 - r * 3, 0, &"dark")
		"heart":
			b.box(-4, 0, -4, 4, 2, 4, &"dflag")
		"key":
			b.box(-3, 10, -2, 3, 20, -2, &"dtimber")
	sp.take_spot(spot, foot)


## Where bearer `i` carries his flame, in voxels from the sign's own place (right, up, out).
static func bearer_flame(piece: Dictionary, i: int) -> Vector3:
	var F: Dictionary = piece.frieze
	return Vector3(int((F.at as Array)[i]) + 7.0, int(F.get("y", 26)) + 13 + int(F.get("scale", 5)) * (piece.order as Array).find(i), 1.5)


## The bearers of the procession, cut over their bowls and washed in lime so that they are seen from across the room: each
## carries his flame, and the taller he is the later he comes (piece.order: bowl after bowl). `frieze` {at: [the bearers' places
## along the wall, from the sign's own], y, scale (voxels to a step of height)}.
static func _frieze(b: Bench, piece: Dictionary) -> void:
	var F: Dictionary = piece.frieze
	var order: Array = piece.order
	var at: Array = F.at
	var y0 := int(F.get("y", 26))
	var k := int(F.get("scale", 5))
	var top := y0 + 16 + k * at.size() + 10
	for i in at.size():
		var c := int(at[i])
		var back := -int(F.get("back", 2))                       # how far the wall falls away behind it
		b.box(c - 13, y0 - 3, back, c + 13, top, -1, &"sbasalt")        # a dark field the pale figure stands on
		b.box(c - 13, y0 - 4, back, c + 13, y0 - 3, 1, &"sashlar")
		b.box(c - 13, top, back, c + 13, top + 1, 1, &"sashlar")
		var h := 12 + k * order.find(i)                       # to his shoulders
		for y in h + 1:                                           # a cloak in folds, wider to the hem, a belt round it
			var w := 3 + int(y < h * 3 / 4) + int(y < h / 3) + int(y < 3)
			for u in range(-w, w + 1):
				var fold := posmod(u, 3) == 0 and y < h - 4
				b.box(c - 1 + u, y0 + y, 0, c - 1 + u, y0 + y, 0, &"dflag" if fold or y < 2 or y == h * 3 / 5 else &"dplaster")
		b.box(c - 4, y0 + h + 1, 0, c + 2, y0 + h + 6, 1, &"dflag")       # his hood, and the dark in it
		b.box(c - 3, y0 + h + 7, 0, c + 1, y0 + h + 8, 1, &"dflag")
		b.box(c - 2, y0 + h + 1, 1, c + 1, y0 + h + 5, 1, &"dark")
		b.box(c - 1, y0 + h + 2, 1, c, y0 + h + 3, 1, &"dplaster")
		b.box(c + 1, y0 + h - 6, 1, c + 3, y0 + h - 2, 1, &"dflag")       # the sleeve, the hand, and the bowl it holds up
		b.box(c + 4, y0 + h - 4, 1, c + 6, y0 + h - 2, 1, &"dplaster")
		b.box(c + 4, y0 + h - 1, 1, c + 9, y0 + h - 1, 2, WARM_METAL)
		b.box(c + 3, y0 + h, 1, c + 10, y0 + h, 2, WARM_METAL)


## One of the four who swore, in stone: a robe in folds on a stepped base, and no two alike: the hooded elder with his beard, the
## one in helm and mail with a sword at the hip, the veiled woman, the crowned one with a purse. The hand that points is a
## thing of its own (SitePuzzleShapes "hand").
static func _figure(b: Bench, n: int) -> void:
	b.box(-6, 0, -5, 6, 2, 5, &"dcobble")
	b.box(-5, 3, -4, 5, 4, 4, &"dcobble")
	var broad := 4 if n != 2 else 3
	for y in range(5, 17):                                 # the robe: narrower as it rises, its folds a voxel deep
		var w := broad + int(y < 9) - int(y > 13)
		b.box(-w + 1, y, -3, w - 1, y, 2, &"dflag")
		b.box(-w, y, -2, w, y, 1, &"dflag")
		for f in range(-w + 1, w, 2):
			if y < 14:
				b.box(f, y, 3, f, y, 3, &"dplaster")
	b.box(-3, 14, 3, 3, 14, 3, WARM_METAL if n == 3 else &"dark")
	b.box(-broad, 17, -2, broad, 20, 1, &"dflag")
	b.box(-broad - 1, 17, -1, -broad - 1, 19, 0, &"dflag")
	b.box(broad + 1, 17, -1, broad + 1, 19, 0, &"dflag")
	b.box(-broad - 1, 11, -1, -broad - 1, 16, 1, &"dflag")    # the other arm hangs, its hand before the belt
	b.box(-broad, 11, 2, -broad + 1, 12, 3, &"dplaster")
	b.box(-1, 21, -1, 1, 21, 1, &"dplaster")
	b.box(-2, 22, -2, 2, 27, 1, &"dplaster")                  # the head: chin drawn in, sunken eyes under a brow, a nose
	b.box(-1, 22, 2, 1, 26, 2, &"dplaster")
	b.box(-1, 25, 2, -1, 25, 2, &"dark")
	b.box(1, 25, 2, 1, 25, 2, &"dark")
	b.box(0, 24, 3, 0, 25, 3, &"dplaster")
	match n:
		0:
			b.box(-3, 21, -3, -3, 28, 1, &"dflag")
			b.box(3, 21, -3, 3, 28, 1, &"dflag")
			b.box(-2, 21, -3, 2, 29, -3, &"dflag")
			b.box(-2, 28, -3, 2, 29, 2, &"dflag")
			b.box(-1, 30, -2, 1, 30, 0, &"dflag")
			b.box(-1, 18, 2, 1, 22, 3, &"bone")
			b.box(0, 16, 2, 0, 17, 3, &"bone")
		1:
			b.box(-3, 25, -3, 3, 28, 1, DARK_METAL)
			b.box(-2, 29, -2, 2, 29, 0, DARK_METAL)
			b.box(0, 30, -3, 0, 31, 1, WARM_METAL)
			b.box(-2, 26, 2, 2, 27, 2, DARK_METAL)
			b.box(0, 23, 3, 0, 26, 3, DARK_METAL)
			b.box(broad + 1, 4, 1, broad + 1, 13, 1, DARK_METAL)
			b.box(broad + 1, 14, 0, broad + 1, 14, 2, WARM_METAL)
			b.box(broad + 1, 15, 1, broad + 1, 16, 1, &"dtimber")
			for y2: int in [17, 19]:
				b.box(-3, y2, 2, 3, y2, 2, DARK_METAL)
		2:
			b.box(-3, 14, -4, 3, 28, -3, &"dplaster")
			b.box(-3, 18, -2, -3, 28, 0, &"dplaster")
			b.box(3, 18, -2, 3, 28, 0, &"dplaster")
			b.box(-2, 28, -2, 2, 28, 1, &"dplaster")
			b.box(-2, 27, 2, 2, 27, 2, WARM_METAL)
		3:
			b.box(-3, 27, -3, 3, 28, 1, WARM_METAL)
			b.box(-2, 27, 2, 2, 28, 2, WARM_METAL)
			for c: Vector2i in [Vector2i(-3, -3), Vector2i(3, -3), Vector2i(-3, 1), Vector2i(3, 1), Vector2i(0, 2)]:
				b.box(c.x, 29, c.y, c.x, 30, c.y, WARM_METAL)
			b.box(-4, 9, 3, -2, 12, 4, &"dtimber")
			b.box(-3, 13, 3, -3, 13, 4, &"rope")
			b.box(-2, 21, 2, 2, 22, 2, &"bone")


## What is carved in the back of a chair: an oak, a hare, a moon, a fish.
static func _emblem(b: Bench, n: int, c: Vector3i) -> void:
	var pics := [[".xxx.", "xxxxx", "xxxxx", "..x..", "..x.."], ["x...x", "x...x", ".xxx.", "xxxxx", ".xxx."], [".xxx.", "xx...", "x....", "xx...", ".xxx."], [".....", "xxx.x", "xxxxx", "xxx.x", "....."]]
	_picture(b, pics[posmod(n, pics.size())], c, &"dplaster")


## What is burned over a peg: a kettle, a sack, a ribbon, a bell.
static func _brand(b: Bench, n: int, c: Vector3i) -> void:
	var pics := [["..x..", ".xxx.", "xxxxx", ".xxx."], [".x.x.", "..x..", ".xxx.", "xxxxx"], ["x...x", ".x.x.", "..x..", ".x.x."], ["..x..", ".xxx.", ".xxx.", "xxxxx"]]
	_picture(b, pics[posmod(n, pics.size())], c, &"dark")


static func _picture(b: Bench, rows: Array, c: Vector3i, group: StringName) -> void:
	for r in rows.size():
		var line := String(rows[r])
		for i in line.length():
			if line[i] == "x":
				b.box(c.x - 2 + i, c.y + 2 - r, c.z, c.x - 2 + i, c.y + 2 - r, c.z, group)


## What a carved face wears: the child nothing, the widow a veil, the ferryman a brim, the priest a mitre, the dead bare bone.
static func _hood(b: Bench, n: int) -> void:
	match n:
		1:
			b.box(-5, 20, 0, -5, 31, 2, &"dark")
			b.box(4, 20, 0, 4, 31, 2, &"dark")
			b.box(-5, 31, 0, 4, 32, 2, &"dark")
		2:
			b.box(-6, 30, 0, 5, 30, 4, &"dtimber")
			b.box(-3, 31, 0, 2, 32, 2, &"dtimber")
		3:
			b.box(-3, 31, 0, 2, 33, 1, WARM_METAL)
			b.box(-2, 34, 0, 1, 35, 1, WARM_METAL)
		4:
			b.box(-4, 20, 1, 3, 30, 1, &"bone")
			b.box(-3, 26, 2, -2, 28, 2, &"dark")
			b.box(1, 26, 2, 2, 28, 2, &"dark")
			b.box(-3, 21, 2, 2, 21, 2, &"dark")


## A thing's own axes: u along the wall (toward the right hand of whoever stands before it), y up from the floor, v out toward him.
class Bench extends RefCounted:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var at: Vector3i
	var out: Vector2i
	var right: Vector2i

	func _init(built: Dictionary, piece: Dictionary) -> void:
		vol = built.volume
		pal = built.pal
		at = Vector3i((piece.at as Vector3).floor())
		out = piece.out
		right = Vector2i(out.y, -out.x)

	func box(u0: int, y0: int, v0: int, u1: int, y1: int, v1: int, group: StringName) -> void:
		for u in range(u0, u1 + 1):
			for v in range(v0, v1 + 1):
				var x := at.x + right.x * u + out.x * v
				var z := at.z + right.y * u + out.y * v
				for y in range(at.y + y0, at.y + y1 + 1):
					vol.set_voxel(x, y, z, pal.ppick(group, x, y, z, 5.0))


# ------------------------------------------------------------------ the plan of a room

class Space extends RefCounted:
	var built: Dictionary
	var vol: VoxelVolume
	var lo := Vector2i.ZERO                  # of the plan: the room and a little of its walls
	var gw := 0
	var gh := 0
	var fy := 0
	var room_lo := Vector3i.ZERO
	var room_hi := Vector3i.ZERO
	var free := PackedByteArray()            # 1: floor under it, air above, nobody's
	var wall := PackedByteArray()            # 1: stone at the height of a man's hip and breast
	var stand := PackedByteArray()           # 1: a man's middle can be here: floor within a step under him, nothing at his body
	var reach := PackedByteArray()           # 1: ... and he gets there from a door of this room (empty: nobody knows, all counts)
	var solid: Array[Rect2i] = []            # things set down since the room was read
	var keep: Array[Rect2i] = []             # doors, stairs, chests: never built on
	var sum := PackedInt32Array()

	func _init(p_built: Dictionary, plan: Dictionary, level: int, room: String) -> void:
		built = p_built
		vol = built.volume
		var o: Vector3i = built.get("origin", Vector3i.ZERO)
		var r: Dictionary = built.rooms[room]
		room_lo = (r.lo as Vector3i) - o
		room_hi = (r.hi as Vector3i) - o
		fy = int(r.floor_y) - o.y
		lo = Vector2i(room_lo.x - 8, room_lo.z - 8)
		gw = ceili((room_hi.x + 8 - lo.x) / float(G))
		gh = ceili((room_hi.z + 8 - lo.y) / float(G))
		_keeps(plan, level, o)
		_read()
		_reaches(room, o)

	func _keeps(plan: Dictionary, level: int, o: Vector3i) -> void:
		for d: Dictionary in built.get("doors", []):
			var b := (d.base as Vector3i) - o
			var n: Vector3i = d.get("n", Vector3i.ZERO)
			var half := maxi(8, floori(int(d.get("w", 16)) * 0.5) + 2)
			if b.x < lo.x - 20 or b.z < lo.y - 20 or b.x > lo.x + gw * G + 20 or b.z > lo.y + gh * G + 20:
				continue
			# the doorway and the first steps on either side of it
			var side := Vector2i(half, 18) if n.x == 0 else Vector2i(18, half)
			keep.append(Rect2i(Vector2i(b.x, b.z) - side, side * 2))
		var pts: Array = []
		for k: String in ["mission_points", "link_points"]:
			var tab: Dictionary = built.get(k, {})
			for id: String in tab:
				if id.begins_with("set_piece:"):
					continue
				var p: Vector3i = (tab[id] as Dictionary).pos if tab[id] is Dictionary else tab[id]
				pts.append(p - o)
		var sps := SiteLive.points(plan, level)
		for id2: String in sps:
			if not id2.begins_with("puzzle:"):
				pts.append((sps[id2] as Dictionary).pos)
		pts.append((built.entrance_pos as Vector3i) - o)
		for p2: Vector3i in pts:
			if absi(p2.y - fy) < 40:
				keep.append(Rect2i(p2.x - 9, p2.z - 9, 18, 18))
		for s: Dictionary in built.get("stair_links", []):
			if s.has("lo") and s.has("hi"):
				var a := (s.lo as Vector3i) - o
				var e := (s.hi as Vector3i) - o
				if a.y < fy + HIGH and e.y > fy - 20:
					keep.append(Rect2i(a.x - 4, a.z - 4, e.x - a.x + 8, e.z - a.z + 8))
		for b2: Dictionary in built.get("blockers", []):
			var a2 := (b2.lo as Vector3i) - o
			var e2 := (b2.hi as Vector3i) - o
			keep.append(Rect2i(a2.x - 12, a2.z - 12, e2.x - a2.x + 24, e2.z - a2.z + 24))
		for w: Dictionary in built.get("water_pools", []):
			var a3 := (w.lo as Vector3i) - o
			var e3 := (w.hi as Vector3i) - o
			var up := int(w.surface_y) - int(o.y) - fy          # below the floor: what is floor there is dry (an island in a ring of water)
			if (up > 0 or SitePuzzlePieces.planted_plug) and absi(up) < 24:
				keep.append(Rect2i(a3.x - 2, a3.z - 2, e3.x - a3.x + 4, e3.z - a3.z + 4))

	func _read() -> void:
		free.resize(gw * gh)
		wall.resize(gw * gh)
		for j in gh:
			for i in gw:
				var x := lo.x + i * G
				var z := lo.y + j * G
				var k := j * gw + i
				wall[k] = int(vol.get_voxel(x, fy + 10, z) != 0 and vol.get_voxel(x, fy + 20, z) != 0)
				free[k] = 0
				if wall[k] == 1 or vol.get_voxel(x, fy - 1, z) == 0 or vol.get_voxel(x, fy, z) != 0:
					continue
				var open := true
				for y: int in [2, 5, 8, 14, 18, 24, 29, HIGH]:
					open = open and vol.get_voxel(x, fy + y, z) == 0
				free[k] = int(open)
		_stands()
		for q: Rect2i in keep:
			_block(q)
		_sums()

	## Where a man gets about in this room, by its plan's squares (SiteDungeonWalk asks the same of every voxel).
	func _stands() -> void:
		var tall := PackedByteArray()
		tall.resize(gw * gh)
		stand.resize(gw * gh)
		for j in gh:
			for i in gw:
				var x := lo.x + i * G
				var z := lo.y + j * G
				var t := false
				for y: int in [5, 8, 12, 16, 20, 24]:
					t = t or vol.get_voxel(x, fy + y, z) != 0
				tall[j * gw + i] = int(t)
		for j2 in gh:
			for i2 in gw:
				var k := j2 * gw + i2
				stand[k] = 0
				if tall[k] == 1:
					continue
				var on := false
				for y2 in range(fy + 3, fy - 6, -1):
					if vol.get_voxel(lo.x + i2 * G, y2, lo.y + j2 * G) != 0:
						on = true
						break
				for o: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
					var a := i2 + o.x
					var b := j2 + o.y
					on = on and a >= 0 and b >= 0 and a < gw and b < gh and tall[b * gw + a] == 0
				stand[k] = int(on)
		for q: Rect2i in solid:
			_no_stand(q)

	## A room's box holds more than the room: behind the slanting walls of an eight-sided hall lay floor that belongs to nobody's way, and both
	## tablets of a seal were set there (found in world 6, site_7, emptied of its dwellers). From every door of this room, over the squares a man can stand on.
	func _reaches(room: String, o: Vector3i) -> void:
		reach.clear()
		if SitePuzzlePieces.planted_pocket:
			return
		var got := PackedByteArray()
		got.resize(gw * gh)
		var q := PackedInt32Array()
		for d: Dictionary in built.get("doors", []):
			if String(d.get("room", "")) != room:
				continue
			var b := (d.base as Vector3i) - o
			var best := -1
			var near := 16 * 16 + 1
			for j in gh:
				for i in gw:
					var dx := lo.x + i * G - b.x
					var dz := lo.y + j * G - b.z
					if stand[j * gw + i] == 1 and dx * dx + dz * dz < near:
						near = dx * dx + dz * dz
						best = j * gw + i
			if best >= 0 and got[best] == 0:
				got[best] = 1
				q.append(best)
		var h := 0
		while h < q.size():
			var k := q[h]
			h += 1
			var x := k % gw
			for to: int in [k - 1 if x > 0 else -1, k + 1 if x < gw - 1 else -1, k - gw, k + gw]:
				if to >= 0 and to < got.size() and stand[to] == 1 and got[to] == 0:
					got[to] = 1
					q.append(to)
		if q.size() >= 40:                       # (a door whose threshold is higher than a man stands on tells nothing)
			reach = got

	## Can whoever works it come before a thing of this foot?
	func come_to(spot: Dictionary, foot: Array) -> bool:
		if reach.is_empty():
			return true
		var out: Vector2i = spot.out
		var at := Vector2i(int(spot.x), int(spot.z)) + out * (ceili(int(foot[1]) * 0.5) + BODY + 2)
		for dz in range(-4, 5, G):
			for dx in range(-4, 5, G):
				var i := floori((at.x + dx - lo.x) / float(G))
				var j := floori((at.y + dz - lo.y) / float(G))
				if i >= 0 and j >= 0 and i < gw and j < gh and reach[j * gw + i] == 1:
					return true
		return false

	## Would something solid on this box of voxels shut a way? Once round it, a body's half width off: where he can stand must be one
	## stretch (he walks past it, or it stands in a corner), not two (it is a plug: he is on one side of it or on the other).
	func plugs(q: Rect2i) -> bool:
		if SitePuzzlePieces.planted_plug:
			return false
		var g := q.grow(BODY)
		var i0 := floori((g.position.x - lo.x) / float(G)) - 1
		var j0 := floori((g.position.y - lo.y) / float(G)) - 1
		var i1 := ceili((g.end.x - lo.x) / float(G)) + 1
		var j1 := ceili((g.end.y - lo.y) / float(G)) + 1
		var ring := PackedByteArray()
		for i in range(i0, i1):
			ring.append(_at(i, j0))
		for j in range(j0, j1):
			ring.append(_at(i1, j))
		for i2 in range(i1, i0, -1):
			ring.append(_at(i2, j1))
		for j2 in range(j1, j0, -1):
			ring.append(_at(i0, j2))
		var parts := 0
		for k in ring.size():
			parts += int(ring[k] == 1 and ring[k - 1] == 0)       # ([-1]: the last, the ring is closed)
		return parts > 1

	func _at(i: int, j: int) -> int:
		return stand[j * gw + i] if i >= 0 and j >= 0 and i < gw and j < gh else 0

	## Something solid stands on this box now: no man's middle within a body's half width of it.
	func fill(q: Rect2i) -> void:
		solid.append(q)
		_no_stand(q)

	func _no_stand(q: Rect2i) -> void:
		var g := q.grow(BODY)
		for j in range(maxi(0, floori((g.position.y - lo.y) / float(G))), mini(gh, ceili((g.end.y - lo.y) / float(G)))):
			for i in range(maxi(0, floori((g.position.x - lo.x) / float(G))), mini(gw, ceili((g.end.x - lo.x) / float(G)))):
				stand[j * gw + i] = 0

	## Do these things, each in its spot, one after the other, leave every way open?
	func all_pass(spots: Array, feet: Array) -> bool:
		var was := stand.duplicate()
		var ok := true
		for i in spots.size():
			var q := body_of(spots[i], feet[i])
			ok = ok and not plugs(q)
			_no_stand(q)
		stand = was
		return ok

	func _block(q: Rect2i) -> void:
		for j in range(maxi(0, floori((q.position.y - lo.y) / float(G))), mini(gh, ceili((q.end.y - lo.y) / float(G)))):
			for i in range(maxi(0, floori((q.position.x - lo.x) / float(G))), mini(gw, ceili((q.end.x - lo.x) / float(G)))):
				free[j * gw + i] = 0

	func _sums() -> void:
		sum.resize((gw + 1) * (gh + 1))
		sum.fill(0)
		for j in gh:
			var run := 0
			for i in gw:
				run += free[j * gw + i]
				sum[(j + 1) * (gw + 1) + i + 1] = sum[j * (gw + 1) + i + 1] + run

	## Is every square of this voxel box free?
	func clear(q: Rect2i) -> bool:
		var i0 := floori((q.position.x - lo.x) / float(G))
		var j0 := floori((q.position.y - lo.y) / float(G))
		var i1 := ceili((q.end.x - lo.x) / float(G))
		var j1 := ceili((q.end.y - lo.y) / float(G))
		if i0 < 0 or j0 < 0 or i1 > gw or j1 > gh:
			return false
		var W := gw + 1
		return sum[j1 * W + i1] - sum[j0 * W + i1] - sum[j1 * W + i0] + sum[j0 * W + i0] == (i1 - i0) * (j1 - j0)

	func is_wall(x: int, z: int) -> bool:
		var i := floori((x - lo.x) / float(G))
		var j := floori((z - lo.y) / float(G))
		return i >= 0 and j >= 0 and i < gw and j < gh and wall[j * gw + i] == 1

	func take(a: Vector2i, b: Vector2i, more := 0) -> void:
		keep.append(Rect2i(a - Vector2i.ONE * more, b - a + Vector2i.ONE * more * 2))
		_block(keep.back())
		_sums()

	static func body_of(spot: Dictionary, foot: Array, front := 0) -> Rect2i:
		var out: Vector2i = spot.out
		var hw := ceili(int(foot[0]) * 0.5)
		var hd := ceili(int(foot[1]) * 0.5)
		var half := Vector2i(hw, hd) if out.x == 0 else Vector2i(hd, hw)
		var r := Rect2i(Vector2i(int(spot.x), int(spot.z)) - half, half * 2)
		if front > 0:
			r = r.merge(Rect2i(r.position + out * front, r.size))
		return r

	func take_spot(spot: Dictionary, foot: Array) -> void:
		fill(body_of(spot, foot))
		var r := body_of(spot, foot, 8)
		take(r.position, r.end)

	## Spots for things of these feet, side by side along the walls in this order, as close together as the room lets them.
	func along(feet: Array, _why: String) -> Array:
		for gap: int in [5, 2]:
			var got := _walls(feet, gap)
			if not got.is_empty() and all_pass(got, feet):
				return got
		var isle := _isle(feet)
		var all_come := true
		for n in isle.size():
			all_come = all_come and come_to(isle[n], feet[n])
		if not isle.is_empty() and all_come and all_pass(isle, feet):
			return isle
		var one: Array = []                      # wherever each finds a wall, or a free place, by itself
		for f: Array in feet:
			var s: Array = _walls([f], 0)
			if s.is_empty():
				s = _isle([f])
				if not s.is_empty() and not (all_pass(s, [f]) and come_to(s[0], f)):
					s = []
			if s.is_empty():
				var c := middle(Vector2i(ceili(int(f[0]) * 0.5) + 1, ceili(int(f[1]) * 0.5) + 1), 5, true, true)
				if c.x < 0:
					c = make_room(Vector2i(ceili(int(f[0]) * 0.5) + 1, ceili(int(f[1]) * 0.5) + 1), 5)
				s = [{x = c.x, z = c.y, out = _open_side(c)}]
			one.append(s[0])
			take_spot(s[0], f)
		return one

	func _open_side(c: Vector2i) -> Vector2i:
		var best := Vector2i(0, 1)
		var far := -1
		for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
			var n := 0
			while n < 40 and not is_wall(c.x + d.x * n, c.y + d.y * n):
				n += 2
			if n > far:
				far = n
				best = d
		return best

	## Every place along a wall where a thing of this foot could stand, going round the room.
	func _round(foot: Array) -> Array:
		var out: Array = []
		var mid := Vector2((room_lo.x + room_hi.x) * 0.5, (room_lo.z + room_hi.z) * 0.5)
		var hd := ceili(int(foot[1]) * 0.5)
		var hw := ceili(int(foot[0]) * 0.5)
		for d: Vector2i in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0)]:
			var side := Vector2i(d.y, -d.x)
			for j in range(0, gh):
				for i in range(0, gw):
					if free[j * gw + i] == 0:
						continue
					var x := lo.x + i * G
					var z := lo.y + j * G
					# the wall is close behind it, over most of its width
					var back := 0
					for u: int in [-hw + 2, 0, hw - 2]:
						var hit := false
						for b in range(hd + 1, hd + 5):
							hit = hit or is_wall(x + side.x * u - d.x * b, z + side.y * u - d.y * b)
						back += int(hit)
					if back < 2:
						continue
					var spot := {x = x, z = z, out = d}
					if clear(body_of(spot, foot, FRONT)) and not plugs(body_of(spot, foot)) and come_to(spot, foot):
						spot["turn"] = fposmod(atan2(z - mid.y, x - mid.x), TAU)
						out.append(spot)
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a.turn) < float(b.turn) if float(a.turn) != float(b.turn) else (int(a.x) < int(b.x) if int(a.x) != int(b.x) else int(a.z) < int(b.z)))
		return out

	func _walls(feet: Array, gap: int) -> Array:
		var rounds := {}
		for f: Array in feet:
			if not rounds.has(str(f)):
				rounds[str(f)] = _round(f)
				if (rounds[str(f)] as Array).is_empty():
					return []
		var first: Array = rounds[str(feet[0])]
		var best: Array = []
		var least := INF
		var stride := maxi(1, floori(first.size() / 28.0))
		for s0 in range(0, first.size(), stride):
			var got: Array = [first[s0]]
			var from := float(first[s0].turn)
			var turned := 0.0
			for k in range(1, feet.size()):
				var found := {}
				var near := INF
				for c: Dictionary in rounds[str(feet[k])]:
					var a := fposmod(float(c.turn) - from, TAU)
					if a < turned - 0.02 or a >= near or a > TAU - 0.1:
						continue
					if _apart(c, feet[k], got, feet, gap):
						near = a
						found = c
				if found.is_empty():
					break
				got.append(found)
				turned = near
			if got.size() == feet.size() and turned < least:
				least = turned
				best = got
		return best

	func _apart(c: Dictionary, foot: Array, got: Array, feet: Array, gap: int) -> bool:
		var body := body_of(c, foot).grow(gap)
		var front := body_of(c, foot, 9)
		for i in got.size():
			if body.intersects(body_of(got[i], feet[i])) or front.intersects(body_of(got[i], feet[i])) or body_of(got[i], feet[i], 9).intersects(body_of(c, foot)):
				return false
		return true

	## A row, or two back to back, in the open floor.
	func _isle(feet: Array) -> Array:
		for lines: int in [1, 2]:
			for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0)]:
				var per := ceili(feet.size() / float(lines))
				var long := 0
				var deep := 0
				for l in lines:
					var sum_w := 0
					for f: Array in feet.slice(l * per, (l + 1) * per):
						sum_w += int(f[0]) + 3
						deep = maxi(deep, int(f[1]))
					long = maxi(long, sum_w)
				var half := Vector2i(ceili(long * 0.5), ceili(deep * lines * 0.5) + 1)
				if d.x != 0:
					half = Vector2i(half.y, half.x)
				var c := middle(half, FRONT, true)
				if c.x < 0:
					continue
				var out: Array = []
				for l2 in lines:
					var o := d if l2 == 0 else -d
					var side := Vector2i(o.y, -o.x)
					var at := -floori(long * 0.5)
					for f2: Array in feet.slice(l2 * per, (l2 + 1) * per):
						var u := at + ceili(int(f2[0]) * 0.5) + 1
						at += int(f2[0]) + 3
						var p := c + side * u + (o * (ceili(deep * 0.5) + 1) if lines == 2 else Vector2i.ZERO)
						out.append({x = p.x, z = p.y, out = o})
				return out
		return []

	## The middle nearest the room's own of a free box of half size `half`, with `rim` free round it; (-1, -1) none.
	## `open_way`: something solid stands there, and it must shut no way.
	func middle(half: Vector2i, rim: int, round_it: bool, open_way := false) -> Vector2i:
		var c := Vector2i(floori((room_lo.x + room_hi.x) * 0.5), floori((room_lo.z + room_hi.z) * 0.5))
		var best := Vector2i(-1, -1)
		var least := INF
		var h := half + Vector2i.ONE * (rim if round_it else 1)
		for j in gh:
			for i in gw:
				var p := lo + Vector2i(i, j) * G
				var d := (Vector2(p) - Vector2(c)).length()
				if d < least and clear(Rect2i(p - h, h * 2)) and not (open_way and plugs(Rect2i(p - half, half * 2))):
					least = d
					best = p
		return best

	## The place is made: what stands there goes, and there is a floor under it. As near the room's middle as the doors, the
	## stairs and the chests let it.
	func make_room(half: Vector2i, rim: int) -> Vector2i:
		var h := half + Vector2i.ONE * rim
		var c := Vector2i(floori((room_lo.x + room_hi.x) * 0.5), floori((room_lo.z + room_hi.z) * 0.5))
		var best := c
		var least := INF
		var spread := Vector2i(maxi(0, floori((room_hi.x - room_lo.x) * 0.5) - 8), maxi(0, floori((room_hi.z - room_lo.z) * 0.5) - 8))
		for dx in range(-spread.x, spread.x + 1, 4):
			for dz in range(-spread.y, spread.y + 1, 4):
				var p := c + Vector2i(dx, dz)
				var q := Rect2i(p - half, half * 2)
				var cost := Vector2(dx, dz).length()
				for k: Rect2i in keep:
					var over := q.intersection(k)
					cost += 6.0 * over.get_area()
				if p.x - h.x < 4 or p.y - h.y < 4 or p.x + h.x > vol.get_size().x - 4 or p.y + h.y > vol.get_size().z - 4:
					continue
				if cost < least and plugs(q):
					cost += 400.0
				if cost < least:
					least = cost
					best = p
		var pal: VoxelPalette = built.pal
		for x in range(best.x - h.x, best.x + h.x):
			for z in range(best.y - h.y, best.y + h.y):
				for y in range(fy, fy + HIGH + 1):
					vol.set_voxel(x, y, z, 0)
				if vol.get_voxel(x, fy - 1, z) == 0:
					for y2 in range(fy - 3, fy):
						if vol.get_voxel(x, y2, z) == 0:
							vol.set_voxel(x, y2, z, pal.ppick(&"dflag", x, y2, z, 5.0))
		_read()
		return best
