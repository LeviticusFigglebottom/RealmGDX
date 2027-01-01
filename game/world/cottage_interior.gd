class_name CottageInterior
extends RefCounted
## Stairs and furnishing for a v2 cottage (BuildingPlan.v2; docs/SCALE.md, docs/WALKABILITY.md).
##
## Runs after CottageBuilder has raised the shell, and reads that shell back from the volume: per floor
## and per column, whether there is floor, how much clear height there is, and whether the player's
## capsule (26 voxels tall, radius 4.5, steps of 4) can stand there. Then, in order:
##   1. the hearth at the chimney (an inglenook against a gable stack, or a fire cut into a ridge stack);
##   2. keep-clear zones inside the front door and each annex doorway (and the open door leaf);
##   3. a staircase (multi-storey only): straight or quarter-turn with a landing, risers <= 4 voxels,
##      treads 4-5 deep, 10-14 wide; the floor above is cut away over every tread so the standing
##      headroom over each tread nose is >= 32 voxels (2.0 m), and a balustrade guards the opening;
##   4. the household's furniture by room program (STRUCTURES.md §5), wealth and role (BuildingPlan.interior).
## Every piece is tried at candidate spots in a seeded order; one is kept only if, with it in place, the
## capsule can still walk from the front door to every room, the stair foot and every piece already
## placed (a "use point" in front of it), and each room keeps a fair share of its clear standing area.
## A piece that fits nowhere is simply left out (the log says so). Deterministic in the plan alone.

const CAP_H := 26
const STEP := 4
const HEAD := 32                 # standard headroom over floors, treads and through doors (SCALE.md H1)
const HEARTH_CLEAR := 10         # kept clear of furniture in front of a hearth
const REACH := 8                 # a use point is served by a reachable capsule centre this close
const KEEP_ROOM := 0.4           # each room keeps >= this share of its open standing area once furnished
## Capsule disc (radius 4.47 on cell centres): half-width of each row dz = -4..4.
const DISC := [2, 3, 4, 4, 4, 4, 4, 3, 2]

var c: CottageBuilder
var vol: VoxelVolume
var plan: BuildingPlan
var host: InteriorHost
var kit: BedroomKit
var rng := RandomNumberGenerator.new()
var wealth := &"common"
var role := &"farmer"
var household := 2
var notes: PackedStringArray = []

var _solid := PackedByteArray()
var _glass := PackedByteArray()          # window panes and leads: nothing stands or hangs in front of them
var gx0 := 0                     # grid: columns [gx0, gx0 + gw) x [gz0, gz0 + gd)
var gz0 := 0
var gw := 0
var gd := 0
## Floors: &"g" ground, &"u" upper. Each {y (stand level), floor, walk, occ (0 free, 1 taken, 2 keep
## clear), clear (headroom from y), targets [[Vector2i...] alternatives], seed, rooms {name: Rect2i},
## base {room: reachable centres before furniture}}
var fl := {}
var stair := {}
var _fine_stair := {}
## What HouseLook draws (a house whose rooms are finely worked, `interior.fine`): [name, x, y, z, along x, along z, side, w, deep, high].
var fine: Array = []
var _why := {}
var _g0 := {}


func _init(builder: CottageBuilder) -> void:
	c = builder
	vol = builder.vol
	plan = builder.plan
	host = InteriorHost.new(vol, InteriorHost.aliased(builder.pal._kit))
	host.pieces = plan.interior.get("pieces")
	kit = PieceKit.new(host)
	var it: Dictionary = plan.interior
	rng.seed = hash([int(it.get("seed", plan.seed)), &"interior"])
	wealth = it.get("wealth", &"common")
	role = it.get("role", &"farmer")
	household = int(it.get("household", 2))
	_solid.resize(256)
	var e: Array = builder.pal.get("_entries")
	for i in range(1, mini(256, e.size())):
		_solid[i] = 1 if float(e[i][1]) <= 0.0 else 0
	_glass.resize(256)
	for g: StringName in [builder._m.pane, builder._m.lead]:
		for id: int in builder.pal.groups[g]:
			_glass[id] = 1


## Notes one piece for HouseLook: `o` its front corner, `a` along it, `d` in toward the wall.
func note_fine(what: String, o: Vector3i, a: Vector3i, d: Vector3i, w: int, dep: int, h: int) -> void:
	if int(plan.interior.get("fine", 0)) > 0:
		fine.append([what, o.x, o.y, o.z, a.x, a.z, 1 if d == Vector3i(-a.z, 0, a.x) else -1, w, dep, h])


## The rooms and the pieces, as numbers and words.
func fine_plan() -> Dictionary:
	var rooms: Array = []
	for f: StringName in fl:
		for r: Variant in fl[f].rooms:
			var q: Rect2i = fl[f].rooms[r]
			var tall := (c._y_up - 1 - int(fl[f].y)) if f == &"g" and String(r) == "main" and fl.has(&"u") else 96
			rooms.append([q.position.x, q.position.y, q.size.x, q.size.y, int(fl[f].y), tall, String(r)])
	var out := {"trade": String(plan.interior.get("trade", "")), "rooms": rooms, "pieces": fine}
	out.merge(_fine_stair)
	return out


## Whether the house's one fire is a bread oven in the chimney's breast, and no hearth.
func _bakes() -> bool:
	return int(plan.interior.get("fine", 0)) > 0 and String(plan.interior.get("trade", "")) == "bakery"  # theme-lint: ok (a trade id)


func build() -> void:
	var G := c.y0 + 7
	gx0 = c.x0 - plan.bay - 2
	gz0 = c.rz0 - 2
	gw = (c.x1 + plan.bay + 3) - gx0
	gd = (maxi(c.z1, c.rz1) + 2 * plan.bay + 3) - gz0
	var rooms := {main = Rect2i(c.x0 + 1, c.z0 + 1, c.x1 - c.x0 - 1, c.z1 - c.z0 - 1)}
	if not plan.wing.is_empty():
		var wl: int = int(plan.wing.bays) * plan.bay
		var wx0 := c.x0 if str(plan.wing.side) == "west" else c.x1 - wl
		rooms.wing = Rect2i(wx0 + 1, c.z1 + 2, wl - 1, int(plan.wing.depth) * plan.bay - 2)
	if not plan.lean_to.is_empty():
		var l: Dictionary = plan.lean_to
		var dep: int = l.depth
		var xlo := c.x1 if str(l.side) == "east" else c.x0 - dep
		var lz0 := c.z0 + int(l.z_lo_bays) * plan.bay
		rooms.lean = Rect2i(xlo + 1, lz0 + 1, dep - 1, c.z1 - lz0 - 1)
	fl[&"g"] = _floor(G, rooms)
	var doors: Array = c.anchors.get(&"doors", [])
	var front: Dictionary = doors[0] if not doors.is_empty() and str(doors[0].kind) == "front" else {}
	fl.g.seed = Vector2i((front.at as Vector3i).x, (front.at as Vector3i).z - 7) if not front.is_empty() else rooms.main.get_center()
	if c._up_h > 0:
		fl[&"u"] = _floor(c._y_up, {up = Rect2i(c.x0 + 1, c.rz0 + 1, c.x1 - c.x0 - 1, c.rz1 - c.rz0 - 1)})
	_scan(&"g")
	if fl.has(&"u"):
		_scan(&"u")
	# 1. Hearth.
	_hearth()
	_rescan(&"g", Rect2i(gx0, gz0, gw, gd))
	if fl.has(&"u"):
		_rescan(&"u", Rect2i(gx0, gz0, gw, gd))
	# 2. Keep-clear zones: inside every doorway, and the leaf's swing.
	for d: Dictionary in doors:
		var n: Vector3i = d.n
		var at: Vector3i = d.at
		var half := int(d.w) / 2 + 2
		var deep := int(plan.interior.get("door_clear", 15)) if str(d.kind) == "front" else 15
		for k in range(1, deep):
			for u in range(-half, half + 1):
				var p := Vector2i(at.x, at.z) - Vector2i(n.x, n.z) * k + Vector2i(absi(n.z), absi(n.x)) * u
				_mark(&"g", p, 2, false)
				if str(d.kind) != "front":
					_mark(&"g", Vector2i(at.x, at.z) + Vector2i(n.x, n.z) * (k + 1) + Vector2i(absi(n.z), absi(n.x)) * u, 2, false)
		_target(&"g", [Vector2i(at.x, at.z) - Vector2i(n.x, n.z) * 6], StringName("door_" + str(d.kind)))
		if str(d.kind) != "front":
			_target(&"g", [Vector2i(at.x, at.z) + Vector2i(n.x, n.z) * 7], StringName("in_" + str(d.kind)))
		if d.has("hinge"):
			var h: Vector3i = d.hinge
			for j in range(0, int(d.w) + 1):
				_mark(&"g", Vector2i(h.x, h.z - j), 1, false)
				_leaf.append(Vector2i(h.x, h.z - j))
			note_fine("_leaf", h, Vector3i(0, 0, -1), Vector3i(1, 0, 0), int(d.w), 1, int(d.h) - 1)
	# 3. Stairs.
	if fl.has(&"u"):
		_stairs()
	_rescan(&"g", Rect2i(gx0, gz0, gw, gd))
	if fl.has(&"u"):
		_rescan(&"u", Rect2i(gx0, gz0, gw, gd))
	if plan.interior.has("clear"):
		_keep_open(int(plan.interior["clear"]))
	for f: StringName in fl:
		_baseline(f)
	# 4. Furniture.
	_furnish()
	c.anchors[&"stairs"] = [stair] if not stair.is_empty() else []
	c.anchors[&"uses"] = _uses()
	if plan.interior.has("also"):
		c.anchors[&"looks"] = _looks()
	c.anchors[&"lamps"] = host.anchors.lamps.duplicate()
	c.anchors[&"candles"] = host.anchors.candles.duplicate()
	c.anchors[&"hearth"] = host.anchors.hearth.duplicate()
	c.anchors[&"interior_log"] = notes
	if int(plan.interior.get("fine", 0)) > 0:
		c.anchors[&"fine"] = fine_plan()


# ======================================================================= grid

func _floor(y: int, rooms: Dictionary) -> Dictionary:
	var n := gw * gd
	var f := {y = y, rooms = rooms, targets = [], kinds = [], seed = Vector2i(), base = {}}
	for k: String in ["floor", "walk", "occ"]:
		var a := PackedByteArray()
		a.resize(n)
		f[k] = a
	var cl := PackedInt32Array()
	cl.resize(n)
	f.clear = cl
	return f


func _in(p: Vector2i) -> bool:
	return p.x >= gx0 and p.y >= gz0 and p.x < gx0 + gw and p.y < gz0 + gd


func _i(p: Vector2i) -> int:
	return (p.y - gz0) * gw + (p.x - gx0)


func _s(x: int, y: int, z: int) -> bool:
	return _solid[vol.get_voxel(x, y, z)] == 1


func _scan(f: StringName) -> void:
	_rescan(f, Rect2i(gx0, gz0, gw, gd))


## Re-reads floor / headroom / walkability of the columns in r at floor f from the volume.
func _rescan(f: StringName, r: Rect2i) -> void:
	var F: Dictionary = fl[f]
	var y: int = F.y
	var rr := r.intersection(Rect2i(gx0, gz0, gw, gd))
	for z in range(rr.position.y, rr.end.y):
		for x in range(rr.position.x, rr.end.x):
			var i := _i(Vector2i(x, z))
			var flo := _s(x, y - 1, z)
			var k := 0
			while k < 64 and not _s(x, y + k, z):
				k += 1
			F.clear[i] = k
			F.floor[i] = 1 if flo else 0
			var ok := flo
			if ok and k < CAP_H:
				for kk in range(maxi(k, STEP), CAP_H):
					if _s(x, y + kk, z):
						ok = false
						break
			F.walk[i] = 1 if ok else 0


func _mark(f: StringName, p: Vector2i, v: int, only_free := true) -> void:
	if not _in(p):
		return
	var F: Dictionary = fl[f]
	var i := _i(p)
	if only_free and int(F.occ[i]) != 0:
		return
	if float(v) == 2 and int(F.occ[i]) == 1:
		return
	F.occ[i] = v


## The keeper of a trade's house (TradeRooms) stands at `at` on the ground floor, facing `way`.
func keeper(at: Vector2i, way: Vector2i) -> void:
	_target(&"g", [at], &"keeper")
	_keeper_way = way


var _keeper_way := Vector2i.ZERO
var _middle := {}                  # "floor:target" -> the middle of the wall piece it is the use point of
var placed: Array = []             # the wall pieces of the ground floor in order: [kind, its use point, toward its wall]


func _target(f: StringName, alts: Array, kind := &"") -> void:
	(fl[f].targets as Array).append(alts)
	(fl[f].kinds as Array).append(kind)


## Capsule centres: cells where the whole disc is walkable (separable: row runs, then the disc's rows).
func _centres(f: StringName, walk: PackedByteArray) -> PackedByteArray:
	var run := PackedInt32Array()    # per cell: walkable run length centred test via prefix sums per row
	run.resize(gw * gd)
	var pre := PackedInt32Array()
	pre.resize(gw + 1)
	var hw := [PackedByteArray(), PackedByteArray(), PackedByteArray()]   # half-width 2, 3, 4
	for h in 3:
		hw[h].resize(gw * gd)
	for z in gd:
		pre[0] = 0
		for x in gw:
			pre[x + 1] = pre[x] + walk[z * gw + x]
		for x in gw:
			for h in 3:
				var r := h + 2
				if x - r >= 0 and x + r < gw and pre[x + r + 1] - pre[x - r] == 2 * r + 1:
					hw[h][z * gw + x] = 1
	var out := PackedByteArray()
	out.resize(gw * gd)
	for z in range(4, gd - 4):
		for x in range(4, gw - 4):
			var ok := true
			for dz in range(-4, 5):
				if int(hw[int(DISC[dz + 4]) - 2][(z + dz) * gw + x]) == 0:
					ok = false
					break
			if ok:
				out[z * gw + x] = 1
	return out


## Reachable capsule centres on floor f from its seed (the nearest centre to it).
func _reach(f: StringName, walk: PackedByteArray) -> PackedByteArray:
	var cen := _centres(f, walk)
	var seen := PackedByteArray()
	seen.resize(gw * gd)
	var s: Vector2i = fl[f].seed
	var best := -1
	var bd := 1 << 30
	for dz in range(-10, 11):
		for dx in range(-10, 11):
			var p := s + Vector2i(dx, dz)
			if _in(p) and cen[_i(p)] == 1 and dx * dx + dz * dz < bd:
				bd = dx * dx + dz * dz
				best = _i(p)
	if best < 0:
		return seen
	var q := PackedInt32Array([best])
	seen[best] = 1
	var h := 0
	while h < q.size():
		var i := q[h]
		h += 1
		var x := i % gw
		var z := i / gw
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var xx := x + d.x
			var zz := z + d.y
			if xx < 0 or zz < 0 or xx >= gw or zz >= gd:
				continue
			var j := zz * gw + xx
			if seen[j] == 0 and cen[j] == 1:
				seen[j] = 1
				q.append(j)
	return seen


func _served(seen: PackedByteArray, p: Vector2i, reach := REACH) -> bool:
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			if dx * dx + dz * dz > reach * reach:
				continue
			var q := p + Vector2i(dx, dz)
			if _in(q) and seen[_i(q)] == 1:
				return true
	return false


func _count(seen: PackedByteArray, r: Rect2i) -> int:
	var n := 0
	var rr := r.intersection(Rect2i(gx0, gz0, gw, gd))
	for z in range(rr.position.y, rr.end.y):
		for x in range(rr.position.x, rr.end.x):
			n += seen[_i(Vector2i(x, z))]
	return n


func _baseline(f: StringName) -> void:
	var seen := _reach(f, fl[f].walk)
	if f == &"g" and plan.interior.has("way"):
		var cov := _wide(fl.g.walk, int(plan.interior["way"]))
		for i in (fl.g.targets as Array).size():
			var kd: StringName = fl.g.kinds[i]
			if (kd == &"hearth" or kd == &"stair_foot" or kd == &"door_front") and (fl.g.targets[i] as Array).any(func(p: Vector2i) -> bool: return _served(cov, p)):
				_wide_need.append(fl.g.targets[i])
	for k: String in fl[f].rooms:
		fl[f].base[k] = _count(seen, fl[f].rooms[k])


## Would floor f still work with these cells made unwalkable (and these targets added)?
func _ok(f: StringName, cells: Array, extra_targets: Array = []) -> bool:
	var F: Dictionary = fl[f]
	var walk: PackedByteArray = F.walk.duplicate()
	for p: Vector2i in cells:
		if _in(p):
			walk[_i(p)] = 0
	var seen := _reach(f, walk)
	for alts: Array in (F.targets as Array) + extra_targets:
		var any := false
		for p: Vector2i in alts:
			if _served(seen, p):
				any = true
				break
		if not any:
			return false
	for k: String in F.rooms:
		var b: int = F.base.get(k, 0)
		# Keep a share of the room's open standing area, and never less than the standard (SCALE.md R1:
		# 0.75 m2 of capsule centres in a room, 0.5 m2 in an outshot store) where the room has it to give.
		var need := maxi(int(b * KEEP_ROOM), mini(128 if k == "lean" else 192, int(b * 0.6)))
		if b > 0 and _count(seen, F.rooms[k]) < need:
			return false
	if f == &"g" and plan.interior.has("way"):
		return _wide_ok(walk, extra_targets if _bed_now else [])
	return true


## The main room's open floor (region houses: plan.interior "clear"): the largest square up to n voxels a side with floor under
## it and nothing on it, nearest the hearth. No piece is set there; what goes in goes round it, against the walls.
func _keep_open(n: int) -> void:
	var F: Dictionary = fl.g
	var r: Rect2i = (F.rooms.main as Rect2i).intersection(Rect2i(gx0, gz0, gw, gd))
	var free: PackedByteArray = F.walk
	var full: PackedByteArray = F.occ
	var pre := _sums(func(i: int) -> int: return 1 if free[i] == 1 and full[i] != 1 else 0)
	var to := Vector2(r.get_center())
	for k in (F.kinds as Array).size():
		var kd: StringName = F.kinds[k]
		if kd == &"hearth":
			to = Vector2(F.targets[k][0])
	while n >= 24:
		var best := Vector2i(-1, -1)
		var bd := INF
		for z in range(r.position.y, r.end.y - n + 1):
			for x in range(r.position.x, r.end.x - n + 1):
				if _sum(pre, x, z, n) == n * n:
					var dd := (Vector2(x, z) + Vector2(n, n) * 0.5).distance_to(to)
					if dd < bd:
						bd = dd
						best = Vector2i(x, z)
		if best.x >= 0 or bd < INF:
			for z2 in n:
				for x2 in n:
					_mark(&"g", best + Vector2i(x2, z2), 2, false)
			c.anchors[&"open_floor"] = [Rect2i(best, Vector2i(n, n))]
			notes.append("open floor %d at %s" % [n, best])
			return
		n -= 2
	notes.append("open floor: none")


func _has_square(pre: PackedInt32Array, n: int) -> bool:
	var r: Rect2i = (fl.g.rooms.main as Rect2i).intersection(Rect2i(gx0, gz0, gw, gd))
	for z in range(r.position.y, r.end.y - n + 1):
		for x in range(r.position.x, r.end.x - n + 1):
			if _sum(pre, x, z, n) == n * n:
				return true
	return false


func _sums(on: Callable) -> PackedInt32Array:
	var pre := PackedInt32Array()
	pre.resize((gw + 1) * (gd + 1))
	for z in gd:
		var row := 0
		for x in gw:
			row += int(on.call(z * gw + x))
			pre[(z + 1) * (gw + 1) + x + 1] = pre[z * (gw + 1) + x + 1] + row
	return pre


## The sum over an n x n square whose first cell is world column (x, z).
func _sum(pre: PackedInt32Array, x: int, z: int, n: int) -> int:
	var a := x - gx0
	var b := z - gz0
	return pre[(b + n) * (gw + 1) + a + n] - pre[b * (gw + 1) + a + n] - pre[(b + n) * (gw + 1) + a] + pre[b * (gw + 1) + a]


## The floor a square of `w` voxels can be walked over from the front door: the ways that wide. 1 where such a square covers.
func _wide(walk0: PackedByteArray, w: int) -> PackedByteArray:
	var walk := walk0.duplicate()
	for lf: Vector2i in _leaf:
		for e in 2:
			if _in(lf + Vector2i(e, 0)):
				walk[_i(lf + Vector2i(e, 0))] = 0
	var pre := _sums(func(i: int) -> int: return walk[i])
	var out := PackedByteArray()
	out.resize(gw * gd)
	var seen := PackedByteArray()
	seen.resize(gw * gd)
	var s: Vector2i = fl.g.seed
	var q := PackedInt32Array()
	var bd := 1 << 30
	var at := -1
	for dz in range(-w - 6, 7):
		for dx in range(-w - 6, 7):
			var p := s + Vector2i(dx, dz)
			if p.x < gx0 or p.y < gz0 or p.x + w > gx0 + gw or p.y + w > gz0 + gd or _sum(pre, p.x, p.y, w) != w * w:
				continue
			var d2 := absi(2 * dx + w) + absi(2 * dz + w)
			if d2 < bd:
				bd = d2
				at = _i(p)
	if at < 0:
		return out
	q.append(at)
	seen[at] = 1
	var h := 0
	while h < q.size():
		var i := q[h]
		h += 1
		var x := i % gw
		var z := i / gw
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var xx := x + d.x
			var zz := z + d.y
			if xx < 0 or zz < 0 or xx + w > gw or zz + w > gd or seen[zz * gw + xx] == 1 or _sum(pre, xx + gx0, zz + gz0, w) != w * w:
				continue
			seen[zz * gw + xx] = 1
			q.append(zz * gw + xx)
	# what the squares cover: a running count down and across
	for z2 in gd:
		for x2 in gw:
			if seen[z2 * gw + x2] == 1:
				for e in w:
					out[z2 * gw + x2 + e] = 1
	for x3 in gw:
		var left := 0
		if x3 == 0:
			_col = out.duplicate()
		for z3 in gd:
			if _col[z3 * gw + x3] == 1:
				left = w
			if left > 0:
				out[z3 * gw + x3] = 1
				left -= 1
	return out


var _bed_now := false
var _leaf: Array[Vector2i] = []      # where the open door's leaf stands: hung after the furniture, a wall to a way
var _col := PackedByteArray()
var _wide_need: Array = []           # targets that had a wide way before any furniture


## Do the hearth, the stair foot and the beds of the main room keep a way `way` wide from the door?
func _wide_ok(walk: PackedByteArray, more: Array) -> bool:
	var cov := _wide(walk, int(plan.interior["way"]))
	for alts: Array in _wide_need + more:
		if not alts.any(func(p: Vector2i) -> bool: return _served(cov, p)):
			return false
	return true


func _uses() -> Array:
	var out: Array = []
	for f: StringName in fl:
		for i in (fl[f].targets as Array).size():
			out.append({floor = f, y = fl[f].y, at = fl[f].targets[i], kind = fl[f].kinds[i]})
	return out


## A named house (HomeDwellers): where a body stands to look at each piece, [kind, floor, x, y, z] per use point: the
## nearest reachable capsule centre with all the furniture in place. Doorways and the stair's foot are not looked at.
func _looks() -> Array:
	var out: Array = []
	for f: StringName in fl:
		var F: Dictionary = fl[f]
		var occ: PackedByteArray = F.occ
		var seen := _reach(f, F.walk)
		for t in (F.targets as Array).size():
			var kind := String(F.kinds[t])
			if kind == "" or kind.begins_with("door_") or kind.begins_with("in_") or kind == "stair_foot":
				continue
			var best := Vector2i(-1, -1)
			var bd := REACH * REACH + 1
			for p: Vector2i in F.targets[t]:
				for dz in range(-REACH, REACH + 1):
					for dx in range(-REACH, REACH + 1):
						var q := p + Vector2i(dx, dz)
						if dx * dx + dz * dz < bd and _in(q) and seen[_i(q)] == 1 and occ[_i(q)] != 1:
							bd = dx * dx + dz * dz
							best = q
			if best.x < 0:
				notes.append("unreached %s %s" % [kind, f])
				continue
			var row: Array = [kind, String(f), best.x, int(F.y), best.y]
			if kind == "keeper":
				row.append_array([_keeper_way.x, _keeper_way.y])
			elif plan.interior.has("own"):
				# The player uses these: which way the piece lies from its spot (two spots may be a step apart).
				var h: Vector3 = host.anchors.hearth[0] if kind == "hearth" else Vector3.ZERO
				var mid: Vector2i = _middle.get("%s:%d" % [f, t], Vector2i(int(h.x), int(h.z)))
				row.append_array([mid.x - best.x, mid.y - best.y])
			out.append(row)
	return out


# ======================================================================= hearth

func _hearth() -> void:
	var ch: Dictionary = plan.chimney
	if str(ch.side) == "":
		return
	var G: int = fl.g.y
	var zc := (c.rz0 + c.rz1) / 2
	if str(ch.get("style", &"gable")) == "ridge":
		# A fire cut into the south face of the stack that already rises from the floor.
		var xc := c.x0 + int(ch.get("bay_line", 1)) * plan.bay
		var hx: int = ch.stack_half
		var hz: int = maxi(3, int(ch.stack_depth) / 2 + 1)
		var zf := zc + hz + 1
		for x in range(xc - hx + 1, xc + hx + 1):
			for y in range(G, G + 12):
				for z in range(zf - 2, zf + 1):
					vol.set_voxel(x, y, z, 0)
			for z in range(zf - 2, zf + 1):
				vol.set_voxel(x, G - 1, z, c._chim(x, G - 1, z))
		for x in range(xc - hx, xc + hx + 2):            # mantel
			vol.set_voxel(x, G + 12, zf + 1, c._timber(x, G + 12, zf + 1, false))
		_fire(Vector3i(xc - hx + 1, G, zf - 2), _X, _Z, 2 * hx, 3)
		for x in range(xc - hx - 1, xc + hx + 3):
			for z in range(zc - hz - 2, zf + 2):
				_mark(&"g", Vector2i(x, z), 1, false)
			for z in range(zf + 2, zf + 2 + HEARTH_CLEAR):
				_mark(&"g", Vector2i(x, z), 2, true)
		_target(&"g", [Vector2i(xc, zf + 7)], &"hearth")
		host.anchors.hearth.append(Vector3(xc + 0.5, G + 3, zf - 1))
		return
	# Inglenook against a gable stack: stone cheeks and back, a timber mantel beam, a hood narrowing up
	# into the wall, a stone hearth, the fire, a pot on a chain.
	var east: bool = str(ch.side) == "east"
	var half: int = ch.breast_half
	var wdt := 2 * half + 2
	var dep := 7
	var za := zc - half
	var gx := c.x1 - 1 if east else c.x0 + 1          # first interior column off the gable
	var out := -1 if east else 1                       # into the room
	var top := G + mini(30, c._plate - 9)
	for i in wdt:
		var z := za + i
		for j in dep:
			var x := gx + out * j
			var cheek := i <= 1 or i >= wdt - 2
			for y in range(G - 1, top + 1):
				var k := y - G
				var hood := k >= 19 and j <= dep - 1 - (k - 19) / 2
				var put := false
				if y == G - 1:
					put = true                              # hearth stone
				elif cheek and k < 19:
					put = true
				elif j == 0 and k < 19:
					put = true                              # fire back
				elif hood or k == 18:
					put = true
				if put:
					var is_mantel := k >= 17 and k <= 18 and j >= dep - 2
					vol.set_voxel(x, y, z, c._timber(x, y, z, false) if is_mantel else c._chim(x, y, z))
				elif k >= 0 and k < 19:
					vol.set_voxel(x, y, z, 0)
	if _bakes():
		_oven_breast(gx, out, G, za, wdt, dep, top)
		return
	_fire(Vector3i(gx + out * 1, G, za + 2), Vector3i(0, 0, 1), Vector3i(out, 0, 0), wdt - 4, 4)
	# Fire-irons: a crane arm and a pot.
	var px := gx + out * 3
	for y in range(G + 7, G + 17):
		vol.set_voxel(px, y, zc, c.pal.groups[c._m.iron][0])
	for y in range(G + 4, G + 8):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if absi(dx) + absi(dz) < 4:
					vol.set_voxel(px + dx, y, zc + dz, c.pal.groups[c._m.iron][1 if y > G + 5 else 0])
	for j in range(-1, dep + 1):
		for i in range(-1, wdt + 1):
			_mark(&"g", Vector2i(gx + out * j, za + i), 1, false)
	# The hearth's front is kept clear (a table or a bench drawn up against the fire read as clutter in
	# the captures, and the fire's use point needs a body's room): HEARTH_CLEAR deep, the inglenook's width.
	for j in range(dep + 1, dep + 1 + HEARTH_CLEAR):
		for i in range(0, wdt):
			_mark(&"g", Vector2i(gx + out * j, za + i), 2, true)
	_target(&"g", [Vector2i(gx + out * (dep + 6), zc)], &"hearth")
	note_fine("_hearth", Vector3i(gx + out * (dep - 1), G, za), Vector3i(0, 0, 1), Vector3i(-out, 0, 0), wdt, dep, 17)
	host.anchors.hearth.append(Vector3(gx + out * 2 + 0.5, G + 3, zc + 0.5))


## The breast closed up to an oven: its mouth at the height of the hands, the wood under it. Kept clear before it as before a hearth.
func _oven_breast(gx: int, out: int, G: int, za: int, wdt: int, dep: int, top: int) -> void:
	for i in wdt:
		var off := absi(2 * i - (wdt - 1))
		for j in range(1, dep):
			for k in range(0, 18):
				var mouth := off <= 11 and k >= 8 and k <= 15
				var wood := off <= 9 and k < 5
				var at := Vector3i(gx + out * j, G + k, za + i)
				if not mouth and not wood:
					if k < 17 or j < dep - 2:
						vol.set_voxel(at.x, at.y, at.z, c._chim(at.x, at.y, at.z))
				elif k == 8 and j < dep - 2:
					host.put(at.x, at.y, at.z, &"ember", posmod(i + j, 2))
				elif wood and k < 3 and j < dep - 1 and posmod(i, 2) == 0:
					host.put(at.x, at.y, at.z, &"dtimber", 2)
	for j2 in range(-1, dep + 1):
		for i2 in range(-1, wdt + 1):
			_mark(&"g", Vector2i(gx + out * j2, za + i2), 1, false)
	for j3 in range(dep + 1, dep + 1 + HEARTH_CLEAR):
		for i3 in wdt:
			_mark(&"g", Vector2i(gx + out * j3, za + i3), 2, true)
	_target(&"g", [Vector2i(gx + out * (dep + 6), za + wdt / 2)], &"oven")
	note_fine("_oven_breast", Vector3i(gx + out * (dep - 1), G, za), Vector3i(0, 0, 1), Vector3i(-out, 0, 0), wdt, dep, top - G)
	host.anchors.hearth.append(Vector3(gx + out * 2 + 0.5, G + 9, za + wdt * 0.5))


## Logs and embers in a fire bed of w x dep from o (a along, d into the room's back).
func _fire(o: Vector3i, a: Vector3i, d: Vector3i, w: int, dep: int) -> void:
	for i in range(1, w - 1):
		for j in dep:
			var p := o + a * i + d * j
			var r := VoxelVolume.hash3(p.x, p.y, p.z)
			if j == 1 or j == 2:
				host.put(p.x, p.y, p.z, &"wood", 1 if r < 0.5 else 0)
				if r > 0.35:
					host.put(p.x, p.y + 1, p.z, &"ember", 0 if r > 0.7 else 1)
			elif r > 0.5:
				host.put(p.x, p.y, p.z, &"ember", 1)


# ======================================================================= stairs

const _X := Vector3i(1, 0, 0)
const _Z := Vector3i(0, 0, 1)


func _stairs() -> void:
	var G: int = fl.g.y
	var U: int = fl.u.y
	var R := U - G
	var n := ceili(R / float(STEP))
	var m := n - 1
	var main: Rect2i = fl.g.rooms.main
	var best: Dictionary = {}
	var best_score := -1.0
	var ncands := 0
	# Widest first (SCALE.md S3): a 16-wide flight (1.0 m) gives the 9-wide capsule +-3.5 of side play, so
	# a player coming in off the centre line climbs without meeting the screen; 14 and 12 only where a
	# 16 does not fit (12 is the least: 10 cannot be walked off its centre line).
	for W: int in [16, 14, 12]:
		var cands: Array = []
		for t: int in [5, 4]:
			# Straight flights along x (with the ridge) and along z, against either wall or centred.
			for ax in 2:
				var along_lo := main.position.x if ax == 0 else main.position.y
				var along_hi := (main.end.x if ax == 0 else main.end.y) - 1
				var lat_lo := main.position.y if ax == 0 else main.position.x
				var lat_hi := (main.end.y if ax == 0 else main.end.x) - 1
				var run := m * t
				if run + 2 > along_hi - along_lo + 1:
					continue
				# Against either wall, centred, and every 4 between (2043: a ridge stack's hearth front and
				# the front door's keep-clear left a free band only between those three lines).
				var lats: Array = [lat_lo, lat_hi - W + 1, (lat_lo + lat_hi - W + 1) / 2]
				for l2 in range(lat_lo + 4, lat_hi - W + 1, 4):
					if not l2 in lats:
						lats.append(l2)
				for l: int in lats:
					for dir: int in [1, -1]:
						var p0 := along_lo if dir > 0 else along_hi
						var span := (along_hi - along_lo + 1) - run
						for off in range(0, span, 4):
							cands.append({kind = &"straight", ax = ax, dir = dir, l = l, p0 = p0 + dir * off, W = W, t = t})
			# Quarter turns: a flight along x against a long wall, a landing in the corner, a flight
			# along z against the gable, running away from that wall.
			for zw: int in [0, 1]:
				for xe: int in [0, 1]:
					for m1 in range(2, m - 2):
						cands.append({kind = &"quarter", zw = zw, xe = xe, m1 = m1, W = W, t = t})
		_shuffle(cands)
		ncands += cands.size()
		var tried := 0
		for cd: Dictionary in cands:
			var s := _stair_layout(cd, G, U, n)
			if s.is_empty():
				continue
			tried += 1
			var score := _stair_score(s)
			if score < 0.0:
				_why["unreachable"] = int(_why.get("unreachable", 0)) + 1
			if int(plan.interior.get("fine", 0)) > 0 and score > 0.0:      # who comes in sees the room, not the stair's side
				score /= 1.0 + 6.0 * _door_meets(s, G)
			if score > best_score:
				best_score = score
				best = s
			if tried >= (90 if int(plan.interior.get("fine", 0)) > 0 else 14) and best_score > 0.0:
				break
		if best_score > 0.0:
			break
	if best.is_empty():
		notes.append("stairs: no layout fits (R %d, main %s, %d candidates: %s)" % [R, str(main), ncands, str(_why)])
		return
	_build_stair(best, G, U)
	stair = {kind = best.kind, risers = n, rise = R / float(n), run = best.t, width = best.W,
			foot = best.foot, top = best.top, treads = best.treads.size(),
			path = best.treads.map(func(tr: Array) -> Vector3i: return Vector3i((tr[0] as Rect2i).get_center().x, int(tr[1]), (tr[0] as Rect2i).get_center().y))}


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


## Tread rects and heights for a candidate; {} if it does not fit (floor, occupancy, headroom).
func _stair_layout(cd: Dictionary, G: int, U: int, n: int) -> Dictionary:
	var main: Rect2i = fl.g.rooms.main
	var W: int = cd.W
	var t: int = cd.t
	var R := U - G
	var treads: Array = []                      # [Rect2i, stand height]
	var arrive: Rect2i
	var foot: Array = []                        # alternative approach points
	if str(cd.kind) == "straight":
		for k in range(1, n):
			var a0: int = int(cd.p0) + (int(cd.dir) * (k - 1) * t if float(cd.dir) > 0 else -(k * t - 1))
			treads.append([_rect(cd.ax, a0, cd.l, t, W), G + k * R / n])
		var a_end: int = int(cd.p0) + (int(cd.dir) * (n - 1) * t if float(cd.dir) > 0 else -((n - 1) * t) - 11)
		arrive = _rect(cd.ax, a_end, cd.l, 12, W)
		var f0: Rect2i = treads[0][0]
		var c0 := f0.get_center()
		var dv := Vector2i(cd.dir, 0) if float(cd.ax) == 0 else Vector2i(0, cd.dir)
		foot = [c0 - dv * 8]      # a 4-deep first tread with a 7-high second behind it is climbed from in front only
	else:
		var m: int = n - 1
		var m1: int = cd.m1
		var north: bool = float(cd.zw) == 0
		var east: bool = float(cd.xe) == 1
		var zl := main.position.y if north else main.end.y - W
		var xc := main.end.x - W if east else main.position.x
		var dx := 1 if east else -1
		var dz := 1 if north else -1
		# Flight 1 runs along x toward the corner, ending at the landing (the corner square).
		for k in range(1, m1 + 1):
			var x := xc - (m1 - k + 1) * t if east else xc + W + (m1 - k) * t
			treads.append([Rect2i(x, zl, t, W), G + k * R / n])
		treads.append([Rect2i(xc, zl, W, W), G + (m1 + 1) * R / n])     # landing
		var z_after := zl + W if north else zl - 1
		for k in range(m1 + 2, n):
			var j := k - (m1 + 2)
			var z := z_after + j * t if north else z_after - (j + 1) * t + 1
			treads.append([Rect2i(xc, z, W, t), G + k * R / n])
		var zn := z_after + (m - m1 - 1) * t if north else z_after - (m - m1 - 1) * t - 11
		arrive = Rect2i(xc, zn, W, 12)
		var f0: Rect2i = treads[0][0]
		var c0 := f0.get_center()
		foot = [c0 - Vector2i(dx * 8, 0)]
	# The foot is approached inside the hall: a flight run up from a gable wall had its foot behind that
	# wall, in the outshot (2031, 2035, 2054: the planner saw it served through the outshot's doorway, and
	# the player met a wall). A capsule (radius 4.5) has to stand there.
	if not main.grow(-4).has_point(foot[0]):
		_why["foot_out"] = int(_why.get("foot_out", 0)) + 1
		return {}
	# Fit: every tread column has floor, is free, and has headroom over the tread once the floor above
	# is cut away there; the arrival is upper floor with headroom; all inside the main range.
	for tr: Array in treads:
		var r: Rect2i = tr[0]
		if not main.encloses(r):
			_why["outside"] = int(_why.get("outside", 0)) + 1
			return {}
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var i := _i(Vector2i(x, z))
				if int(fl.g.floor[i]) == 0 or int(fl.g.occ[i]) != 0 or int(fl.g.clear[i]) < U - G - 2:
					_why["ground"] = int(_why.get("ground", 0)) + 1
					return {}
				if (U - int(tr[1])) + int(fl.u.clear[i]) < HEAD:
					_why["headroom"] = int(_why.get("headroom", 0)) + 1
					return {}
	if not Rect2i(fl.u.rooms.up).encloses(arrive):
		_why["arrive_out"] = int(_why.get("arrive_out", 0)) + 1
		return {}
	for z in range(arrive.position.y, arrive.end.y):
		for x in range(arrive.position.x, arrive.end.x):
			var i := _i(Vector2i(x, z))
			if int(fl.u.floor[i]) == 0 or int(fl.u.clear[i]) < HEAD - 2:
				_why["arrive_low"] = int(_why.get("arrive_low", 0)) + 1
				return {}
	var cells: Array = []
	var on_tread := {}
	for tr: Array in treads:
		var r: Rect2i = tr[0]
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				cells.append(Vector2i(x, z))
				on_tread[Vector2i(x, z)] = true
	# Boxed stair (scale fix): the capsule is 9 across, and its head and its step-up need CAP_H + STEP clear
	# over the whole disc, not only over the tread under its centre. On an open-sided flight a player
	# walking off the centre line hangs part of the body out past the strings and lifts its head into the
	# edge of the floor above; the release controller stalled there mid-flight. So every open side of the
	# flight is closed by a boarded screen from the ground floor up to the floor above (a boxed cottage
	# stair): the body stays over the treads, where the floor above is cut away. The entry at the foot and
	# the arrival stay open; walls already close the other sides. The loft keeps its floor (no wider well).
	var screen: Array = []
	var f0r: Rect2i = treads[0][0]
	var c0f := f0r.get_center()
	var fp: Vector2i = foot[0]
	var back := Vector2i(signi(fp.x - c0f.x), signi(fp.y - c0f.y))
	var entry := Rect2i(f0r.position + back, f0r.size).grow_individual(absi(back.y), absi(back.x), absi(back.y), absi(back.x))   # no newel posts at the entry corners: a body coming in off-centre caught on them
	var seen_s := {}
	for tr: Array in treads:
		var r: Rect2i = tr[0]
		for z in range(r.position.y - 1, r.end.y + 1):
			for x in range(r.position.x - 1, r.end.x + 1):
				var p := Vector2i(x, z)
				if on_tread.has(p) or seen_s.has(p) or entry.has_point(p) or arrive.has_point(p):
					continue
				if not main.has_point(p) or not _in(p) or int(fl.g.floor[_i(p)]) == 0:
					continue
				# Region houses (door_clear set, settle round four): the stair's boarded side may not stand in the
				# front door's keep-clear either; it stood 1 m in from Fenothas's inn door and stopped the walk.
				if plan.interior.has("door_clear") and int(fl.g.occ[_i(p)]) == 2:
					_why["screen_door"] = int(_why.get("screen_door", 0)) + 1
					return {}
				seen_s[p] = true
				screen.append(p)
	var top := arrive.get_center()
	return {kind = cd.kind, W = W, t = cd.t, treads = treads, arrive = arrive, foot = foot, top = top, cells = cells,
			screen = screen}


func _rect(ax: int, a0: int, l: int, run: int, W: int) -> Rect2i:
	return Rect2i(a0, l, run, W) if ax == 0 else Rect2i(l, a0, W, run)


const UNDER := 30                   # a tread so high over the floor has room for a man under it

## How much of what one sees from the front door (eye 11 in, a fan of 84 degrees) is the stair's side: 0 none, 1 all of it. Near counts
## more than far, and a side of which more than knee height is closed counts as closed.
func _door_meets(s: Dictionary, G: int) -> float:
	var doors: Array = c.anchors.get(&"doors", [])
	if doors.is_empty() or str(doors[0].kind) != "front":
		return 0.0
	var shut := {}
	for tr: Array in s.treads:
		if int(plan.interior.get("fine", 0)) > 0 and (int(tr[1]) - G < 14 or int(tr[1]) - G >= UNDER):       # one looks over it, or under
			continue
		var r: Rect2i = (tr[0] as Rect2i).grow(1)
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				shut[Vector2i(x, z)] = true
	var n := Vector2((doors[0].n as Vector3i).x, (doors[0].n as Vector3i).z)
	var eye := Vector2((doors[0].at as Vector3i).x, (doors[0].at as Vector3i).z) - n * 11.0
	var sum := 0.0
	for i in 29:
		var way := (-n).rotated(deg_to_rad(float(i - 14) * 3.0))
		for far in range(0, 90):
			if shut.has(Vector2i((eye + way * float(far)).round())):
				sum += 1.0 - smoothstep(30.0, 88.0, float(far))
				break
	return sum / 29.0


## Higher is better: ground-floor standing area kept (with the foot reachable), upper floor reachable
## from the arrival. -1 = unusable.
func _stair_score(s: Dictionary) -> float:
	var walk: PackedByteArray = fl.g.walk.duplicate()
	for p: Vector2i in (s.cells as Array) + (s.screen as Array):
		walk[_i(p)] = 0
	var seen := _reach(&"g", walk)
	var foot_ok := false
	for p: Vector2i in s.foot:
		if _in(p) and _served(seen, p, 3):
			foot_ok = true
	if not foot_ok:
		return -1.0
	# The stair must not cut the ground floor in two: every room keeps most of its open floor.
	if _g0.is_empty():
		var s0 := _reach(&"g", fl.g.walk)
		for k: String in fl.g.rooms:
			_g0[k] = _count(s0, fl.g.rooms[k])
	for k: String in fl.g.rooms:
		if _count(seen, fl.g.rooms[k]) < int(float(_g0[k]) * (0.55 if k == "main" else 0.8)):
			return -1.0
	for alts: Array in fl.g.targets:
		var any := false
		for p: Vector2i in alts:
			any = any or _served(seen, p)
		if not any:
			return -1.0
	var g := _count(seen, fl.g.rooms.main)
	var uw: PackedByteArray = fl.u.walk.duplicate()
	for p: Vector2i in s.cells:
		uw[_i(p)] = 0
	var save: Vector2i = fl.u.seed
	fl.u.seed = s.top
	var useen := _reach(&"u", uw)
	fl.u.seed = save
	var u := _count(useen, fl.u.rooms.up)
	if u == 0:
		return -1.0
	# A flight run up across a window reads wrong (treads cutting the glass): count the treads with glass
	# beside them, between the tread and head height, and prefer layouts with none.
	var crossed := 0
	for tr: Array in s.treads:
		var r: Rect2i = tr[0]
		var yt: int = tr[1]
		var hit := false
		for z in range(r.position.y - 1, r.end.y + 1):
			for x in range(r.position.x - 1, r.end.x + 1):
				if hit or r.has_point(Vector2i(x, z)):
					continue
				for k in range(0, 28, 3):
					if _glass[vol.get_voxel(x, yt + k, z)] == 1:
						hit = true
						break
		if hit:
			crossed += 1
	var room := 1.0
	if plan.interior.has("clear"):
		# A region house keeps its open floor: a flight that would stand in it is a last resort.
		var need := int(plan.interior["clear"])
		var occ: PackedByteArray = fl.g.occ
		if not _has_square(_sums(func(i: int) -> int: return 1 if walk[i] == 1 and occ[i] != 1 else 0), need):
			room = 0.3
	return room * (g + u * 1.2) * (1.0 + (0.15 if float(s.t) == 5 else 0.0) + (0.1 if float(s.W) >= 12 else 0.0)) / (1.0 + 0.03 * crossed)


func _build_stair(s: Dictionary, G: int, U: int) -> void:
	var holes := {}
	for tr: Array in s.treads:
		var r: Rect2i = tr[0]
		var top: int = tr[1]
		var fine_open := int(plan.interior.get("fine", 0)) > 0 and top - G >= UNDER      # under its high end a worked stair is open
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				holes[Vector2i(x, z)] = true
				for y in range(top - 3 if fine_open else G - 1, top):
					var edge := x == r.position.x or x == r.end.x - 1 or z == r.position.y or z == r.end.y - 1
					if y == top - 1:
						vol.set_voxel(x, y, z, c.pal.pick(c._m.floor, x, 2, z / 3))     # tread
					elif edge:
						vol.set_voxel(x, y, z, c._timber(x, y, z, false))              # strings and risers
					else:
						vol.set_voxel(x, y, z, c.pal.pick(c._m.floor, x, 1, z))
				vol.set_voxel(x, U - 1, z, 0)                                           # the floor above, cut away
	for p: Vector2i in s.screen:                     # the boxed stair's screen (see _stair_layout)
		for y in range(G, U - 1):
			var post := posmod(p.x + p.y, 8) == 0 or y == U - 2
			vol.set_voxel(p.x, y, p.y, c._timber(p.x, y, p.y, y != U - 2) if post else c.pal.pick(c._m.floor, p.x + p.y, y, 2))
	if int(plan.interior.get("fine", 0)) > 0:          # drawn open, as rail and balusters over the treads' side (HouseLook)
		var side: Array = []
		for p2: Vector2i in s.screen:
			var high := 0
			for tr2: Array in s.treads:
				if (tr2[0] as Rect2i).grow(1).has_point(p2):
					high = maxi(high, int(tr2[1]))
			if high - G >= UNDER:
				for y3 in range(G, high - 4):
					vol.set_voxel(p2.x, y3, p2.y, 0)
			side.append([p2.x, p2.y, high])
		_fine_stair = {"side": side, "rail": [], "levels": [G, U]}
	# Balustrade on the upper floor round the opening, open where you arrive.
	var arrive: Rect2i = s.arrive
	var rail := {}
	for p: Vector2i in holes:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := p + d
			if holes.has(q) or arrive.grow(1).has_point(q) or not _in(q):
				continue
			if int(fl.u.floor[_i(q)]) == 1 and not _s(q.x, U + 8, q.y):
				rail[q] = true
	if not _fine_stair.is_empty():
		_fine_stair["rail"] = rail.keys().map(func(q2: Vector2i) -> Array: return [q2.x, q2.y, U])
	for q: Vector2i in rail:
		var post := posmod(q.x + q.y, 3) == 0
		for k in range(0, 15):
			if post or k == 7 or k >= 13:
				vol.set_voxel(q.x, U + k, q.y, c._timber(q.x, U + k, q.y, post))
	for p: Vector2i in (s.cells as Array) + (s.screen as Array):
		_mark(&"g", p, 1, false)
	for p: Vector2i in holes:
		_mark(&"u", p, 1, false)
	for q: Vector2i in rail:
		_mark(&"u", q, 1, false)
	_target(&"g", s.foot, &"stair_foot")
	fl.u.seed = s.top
	for z in range(arrive.position.y, arrive.end.y):
		for x in range(arrive.position.x, arrive.end.x):
			_mark(&"u", Vector2i(x, z), 2, false)
	# Keep the approach to the foot clear: a capsule standing there (radius 4.5) and a step round it.
	for p: Vector2i in s.foot:
		for dz in range(-6, 7):
			for dx in range(-6, 7):
				_mark(&"g", p + Vector2i(dx, dz), 2, true)


# ======================================================================= furnishing

## Room programs (STRUCTURES.md §5): hall/kitchen below, chambers above; the role's workplace in the
## lean-to when there is one. Counts and extras scale with wealth.
func _furnish() -> void:
	if plan.interior.has("trade"):
		preload("res://world/trade_rooms.gd").new(self).furnish_trade(plan.interior.trade, fl.has(&"u") and not stair.is_empty())
		return
	if plan.interior.has("own"):
		_furnish_own(fl.has(&"u") and not stair.is_empty())
		return
	var rich := wealth == &"wealthy"
	var poor := wealth == &"poor"
	var two := fl.has(&"u") and not stair.is_empty()
	var sleep_f := &"u" if two else &"g"
	var sleep_room := &"up" if two else (&"wing" if fl.g.rooms.has("wing") else &"main")
	var lean_big: bool = fl.g.rooms.has("lean") and float(fl.g.base.get("lean", 0)) >= 400
	var work_room := &"lean" if lean_big else (&"wing" if fl.g.rooms.has("wing") and two else &"main")
	# Hall: a table with seats, near the hearth (in a one-room house the beds claim their walls first).
	var named: bool = plan.interior.has("also")
	if named and two:
		_trade_of(role, _below(&"main"))         # what a named house lives by comes before all
	if two:
		_table_group(&"g", &"main", rich, poor)
	if named and two:
		_dwellers(work_room)                     # a named house: what tells who lives here claims its place first
	# Beds: the couple's, then the rest of the household, in the chambers first, then the wing, then the hall.
	var rooms: Array = []
	if two:
		rooms.append([&"u", &"up"])
	if fl.g.rooms.has("wing"):
		rooms.append([&"g", &"wing"])
	rooms.append([&"g", &"main"])
	# What each sleeper gets, by what the plan has room for (SCALE.md R6): the couple a double, the
	# children bunks (two to a bunk), anyone else a single; where none of those fits, a box bed (a
	# double shut in a cupboard, for the couple) or a straw pallet on the floor (one sleeper, 4 high, so
	# it never closes a passage). A small plan thus sleeps its whole household (V12).
	var placed := 0
	var want := mini(household, 2) if named and not two else household    # a named one-room house: its trade needs the walls
	while placed < want:
		var rem := want - placed
		var kinds: Array = []
		if placed == 0 and rem >= 2:
			kinds = [&"bed_double", &"bed_box", &"bed_bunk", &"bed", &"bed_pallet"]
		elif rem >= 2:
			kinds = [&"bed_bunk", &"bed", &"bed_pallet"]
		else:
			kinds = [&"bed", &"bed_pallet"]
		var got := &""
		for kind: StringName in kinds:
			if _sleep_piece(kind, rooms, poor, placed):
				got = kind
				break
		if got == &"":
			# The household is bounded by what the plan can sleep (SCALE.md R6): the plan's household is
			# set to the sleepers placed, and the log says so (the harness counts these, WALKABILITY.md).
			notes.append("household bounded: %d of %d sleep here (no room for a bed %d)" % [placed, household, placed + 1])
			if placed > 0:
				plan.interior.household = placed
				household = placed
			break
		placed += 2 if got in [&"bed_double", &"bed_box", &"bed_bunk"] else 1
	if not two:
		if named:
			_trade_of(role, _below(work_room))    # what the house lives by, before the table takes the floor
		# A one-room cottage under ~13 m2 (4 x 3 bays) takes its table against a wall: the free-standing
		# table and its benches (23 deep) left no floor for the rest of the household's things (V11).
		var mr: Rect2i = fl.g.rooms.main
		if mr.size.x * mr.size.y < 13 * 256:
			_wall_table_any(&"g", &"main", poor)
		if not notes[-1].begins_with("table g at"):
			_table_group(&"g", &"main", rich, poor)
	if notes[-1] == "table g: no place":
		_table_group(&"g", &"main", rich, true, true)   # a small table for two, then
	if named and not two:
		_dwellers(work_room)
	if plan.interior.has("clear") and notes[-1].begins_with("table g: no place"):
		_wall_table_any(&"g", &"main", poor)             # the open floor is kept: the table goes to a wall
	# Storage and washing by the beds.
	_wall(sleep_f, sleep_room, 14, 10, 11, _chest, &"chest", _far_from_door(sleep_f))
	if not poor:
		_wall(sleep_f, sleep_room, 13, 8, 20, _washstand, &"washstand", _far_from_door(sleep_f))
	if rich:
		_wall(sleep_f, sleep_room, 20, 11, 37, _wardrobe, &"wardrobe", _far_from_door(sleep_f))
		_wall(sleep_f, sleep_room, 14, 10, 11, _chest, &"chest", _far_from_door(sleep_f))
	# content.clutter (plan.interior.clutter, absent = 1): under 0.5 a bare house, over 1.3 one that keeps everything.
	var clutter := float(plan.interior.get("clutter", 1.0))
	if not poor and clutter >= 0.25:
		_wall(&"g", &"main", 16, 6, 28, _dresser, &"dresser", _near_hearth(false))
	if clutter >= 0.5:
		_wall(&"g", &"main", 14, 3, 24, _shelf, &"shelf", _near_hearth(false))
	# The trade.
	if not named:
		_workplace(work_room)
	# Stores by the door, a peg rail with cloaks, a rug, lights, herbs drying.
	if clutter >= 0.5:
		_wall(&"g", &"main", 11, 11, 12, _barrel, &"barrel", _near_door())
	_wall(&"g", &"main", 14, 3, 25, _pegs, &"pegs", _near_door())
	if clutter >= 0.25:
		_rug(&"g", &"main")                      # a rag rug: the poor make theirs from worn-out clothes
	if two and not poor:
		_rug(&"u", &"up")
	if rich and rng.randf() < 0.7:
		_free_small(&"g", &"main", 20, 16, 6, _cat, &"cat")
	# A plate shelf high on the hall wall (and a shelf of odds and ends in the chamber): over head
	# height, so it costs no floor (a small cottage keeps its crockery up out of the way).
	if clutter >= 0.5:
		_high_shelf(&"g", &"main", _near_hearth(false))
	if clutter < 0.5:
		pass
	elif two:
		_high_shelf(&"u", &"up", _far_from_door(&"u"))
	else:
		_high_shelf(&"g", &"main", _far_from_door(&"g"))   # and one over the beds in a one-room cottage
	if clutter > 1.3:
		# A house that keeps everything: crates and a barrel more along the walls, another shelf, a chest by the hearth.
		_wall(&"g", &"main", 10, 10, 10, _crate, &"crate", _near_door())
		_high_shelf(&"g", &"main", _near_door())
		_wall(&"g", &"main", 14, 10, 11, _chest, &"chest", _near_hearth(false))
		if clutter > 1.6:
			_wall(&"g", &"main", 11, 11, 12, _barrel, &"barrel", _far_from_door(&"g"))
			_wall(&"g", &"main", 14, 3, 24, _shelf, &"shelf", _far_from_door(&"g"))
			if two:
				_wall(&"u", &"up", 10, 10, 10, _crate, &"crate", _far_from_door(&"u"))
	if (plan.interior.get("nature", []) as Array).has(&"children"):
		if not (two and _free_small(&"u", &"up", 11, 8, 4, _toys, &"toys", true)):
			_free_small(&"g", &"main", 11, 8, 4, _toys, &"toys", true)
	_lights(two)


## A house the player may own (HomeDwellers `own`): a bed for two, a chest at its foot, pegs by the door, a shelf over
## head height, light. The floor is left to him.
func _furnish_own(two: bool) -> void:
	var rooms: Array = [[&"u", &"up"]] if two else []
	rooms.append_array([[&"g", &"wing"], [&"g", &"main"]])
	for kind: StringName in [&"bed_double", &"bed", &"bed_pallet"]:
		if _sleep_piece(kind, rooms, false, 0):
			break
	for fr: Array in rooms:
		if _wall(fr[0], fr[1], 14, 10, 11, _chest, &"chest", _far_from_door(fr[0])):
			break
	_wall(&"g", &"main", 14, 3, 25, _pegs, &"pegs", _near_door())
	_high_shelf(&"g", &"main", _near_hearth(false))
	_lights(two)


## A named house (HomeDwellers), after the trade it lives by: the other trades under its roof, then its natures, each
## piece in the first room that takes it.
func _dwellers(work_room: StringName) -> void:
	var below := _below(work_room)
	for t: StringName in plan.interior.also:
		_trade_of(t, below)
	var nature: Array = plan.interior.get("nature", [])
	if nature.has(&"devout"):
		_piece(below, 13, 6, 28, _wall_shrine, &"shrine", _far_from_door(&"g"))
	if nature.has(&"collector"):
		_piece(below, 16, 5, 27, _curios, &"bones", _any())
	if nature.has(&"bookish"):
		_piece(below, 14, 6, 28, _bookcase, &"books", _far_from_door(&"g"))     # theme-lint: ok (a use point's kind)


func _below(work_room: StringName) -> Array[StringName]:
	var out: Array[StringName] = [work_room]
	for r: StringName in [&"main", &"wing", &"lean"]:
		if not out.has(r):
			out.append(r)
	return out


func _trade_of(t: StringName, below: Array[StringName]) -> void:
	match t:
		&"guard":
			_piece(below, 20, 4, 29, _weapon_rack, &"weapon_rack", _near_door())
		&"champion":
			_piece(below, 13, 8, 34, _harness_stand, &"harness_stand", _far_from_door(&"g"))
		&"merchant":
			_piece(below, 24, 9, 19, _counting_table, &"counting_table", _any())
		&"smith":
			_piece(below, 16, 10, 27, _anvil, &"anvil", _near_hearth(false))     # theme-lint: ok (a use point's kind)
		&"healer":
			_piece(below, 17, 6, 31, _herb_rack, &"herbs", _near_hearth(false))
		&"farmer":
			_piece(below, 14, 3, 30, _tools, &"tools", _near_door())
		&"baker":
			_piece(below, 18, 7, 10, _trough, &"trough", _near_hearth(false))
			_piece(below, 12, 8, 9, _sacks, &"flour", _any())
		_:
			role = t
			_workplace(below[0])


## _wall in the first of the ground floor's `rooms` that takes the piece, else in the chamber.
func _piece(rooms: Array[StringName], w: int, dep: int, h: int, draw: Callable, kind: StringName, score: Callable) -> bool:
	for r: StringName in rooms:
		if _wall(&"g", r, w, dep, h, draw, kind, score):
			return true
	return _wall(&"u", &"up", w, dep, h, draw, kind, _far_from_door(&"u") if fl.has(&"u") else score)


## One sleeping piece of `kind` on the first floor/room in `rooms` that takes it. Notes "<kind> <f> at".
func _sleep_piece(kind: StringName, rooms: Array, poor: bool, placed: int) -> bool:
	for fr: Array in rooms:
		var f: StringName = fr[0]
		var room: StringName = fr[1]
		var score := _far_from_door(f)
		match kind:
			&"bed_double":
				if _wall(f, room, 24, 32, 19, _bed.bind(&"patch" if not poor else &"plain", 22), kind, score):
					return true
			&"bed":
				var w := 14 if placed < 3 else 12
				var cover: StringName = [&"patch", &"plain", &"fur"][rng.randi() % 3] if not poor else &"plain"
				if _wall(f, room, w + 2, 30, 19, _bed.bind(cover, w), kind, score):
					return true
			&"bed_bunk":
				if _wall(f, room, 16, 31, 38, _bunk, kind, score):
					return true
			&"bed_box":
				if _wall(f, room, 20, 31, 30, _box_bed.bind(&"patch" if not poor else &"plain"), kind, score):
					return true
			&"bed_pallet":
				if _wall(f, room, 12, 26, 3, _pallet.bind(&"plain" if poor else &"patch"), kind, score):
					return true
	return false


func _workplace(room: StringName) -> void:
	match role:
		&"carpenter":
			_wall(&"g", room, 22, 9, 16, _workbench, &"workbench", _any())
			_wall(&"g", room, 12, 4, 30, _plank_stack, &"planks", _any())
		&"weaver":
			_wall(&"g", room, 20, 17, 27, _loom, &"loom", _any())
			_wall(&"g", room, 8, 8, 8, _baskets, &"basket", _any())
		&"cooper":
			_wall(&"g", room, 11, 11, 12, _barrel, &"barrel", _any())
			_wall(&"g", room, 11, 11, 12, _barrel, &"barrel", _any())
			_wall(&"g", room, 22, 9, 16, _workbench, &"workbench", _any())
		&"baker":
			_wall(&"g", room, 18, 7, 10, _trough, &"trough", _any())
			_wall(&"g", room, 12, 8, 9, _sacks, &"flour", _any())
			_wall(&"g", room, 14, 3, 24, _shelf, &"shelf", _any())
		&"fisher":
			_wall(&"g", room, 18, 6, 28, _nets, &"nets", _any())
			_wall(&"g", room, 8, 8, 8, _baskets, &"basket", _any())
		_:
			_wall(&"g", room, 14, 3, 30, _tools, &"tools", _any())
			_wall(&"g", room, 12, 8, 9, _sacks, &"sacks", _any())
			_wall(&"g", room, 10, 10, 10, _crate, &"crate", _any())


# ---------- placement ----------

## Scores: lower is better. p = the piece's footprint centre.
func _any() -> Callable:
	return func(_f: StringName, _p: Vector2) -> float: return 0.0


func _near_hearth(_far: bool) -> Callable:
	var h: Vector2 = Vector2(host.anchors.hearth[0].x, host.anchors.hearth[0].z) if not bool(host.anchors.hearth.is_empty()) else Vector2(fl.g.rooms.main.get_center())
	return func(_f: StringName, p: Vector2) -> float: return p.distance_to(h)


func _far_from_door(f: StringName) -> Callable:
	var s: Vector2 = Vector2(fl[f].seed)
	return func(_f: StringName, p: Vector2) -> float: return -p.distance_to(s)


func _near_door() -> Callable:
	var s: Vector2 = Vector2(fl.g.seed)
	return func(_f: StringName, p: Vector2) -> float: return p.distance_to(s)


## A piece with its back to a wall: w along the wall, dep out of it, h tall. `draw(o, a, d)` gets the
## front-left-bottom corner o (at the floor's stand level), a along the piece, d toward the wall.
func _wall(f: StringName, room: StringName, w: int, dep: int, h: int, draw: Callable, kind: StringName, score: Callable) -> bool:
	if not bool(fl.has(f)) or not bool(fl[f].rooms.has(room)):
		return false
	var F: Dictionary = fl[f]
	var r: Rect2i = F.rooms[room]
	var y: int = F.y
	var cands: Array = []
	var hw := 20 if h >= 20 else 6                  # low pieces (beds, chests) may stand under a window
	for d: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var a := Vector2i(-d.y, d.x)                  # a = d x up: the piece's width runs this way
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var p0 := Vector2i(x, z)               # back-left cell, against the wall
				if r.has_point(p0 + d) or not (_s(p0.x + d.x, y + 6, p0.y + d.y) and _s(p0.x + d.x, y + hw, p0.y + d.y)):
					continue
				var o := p0 - d * (dep - 1)
				var cells: Array = []
				var fits := true
				for i in w:
					var back := p0 + a * i
					if not _in(back) or r.has_point(back + d) or not (_s(back.x + d.x, y + 6, back.y + d.y) and _s(back.x + d.x, y + hw, back.y + d.y)):
						fits = false
						break
					for k in range(1, h + 2 if h >= 20 else 0):   # no tall piece or hanging over window glass (2003)
						if _glass[vol.get_voxel(back.x + d.x, y + k, back.y + d.y)] == 1:
							fits = false
							break
					if not fits:
						break
					for j in dep:
						var q := o + a * i + d * j
						if not r.has_point(q):
							fits = false
							break
						var k := _i(q)
						# Floor with room over it for the piece (not standing height: a bed or a chest
						# goes under the eaves of a loft, where a person cannot stand).
						if int(F.occ[k]) != 0 or int(F.floor[k]) == 0 or int(F.clear[k]) < h + 1:
							fits = false
							break
						cells.append(q)
					if not fits:
						break
				if not fits:
					continue
				var front := o - d * 6 + a * (w / 2)
				var centre := Vector2(o + a * (w - 1)) * 0.5 + Vector2(o + d * (dep - 1)) * 0.5
				var bed := String(kind).begins_with("bed")
				var mid := o + d * (dep / 2)
				var sides: Array = []
				if bed:
					for q: Vector2i in [mid - a * 6, mid + a * (w - 1 + 6)]:
						if r.has_point(q) and _in(q) and int(F.occ[_i(q)]) != 1:
							sides.append(q)
				if _in(front) and int(F.occ[_i(front)]) != 1:
					cands.append([float(score.call(f, centre)) + rng.randf() * 4.0, o, a, d, cells, [front] + (sides if not r.has_point(front) else [])])
				elif bed:
					# A bed is got into from either side as well as from its foot. Where the foot point is
					# off the room's floor (verifier F6: in 2024's and 2055's 31-wide wing a 30-long bed's
					# foot point fell past the far wall, so no bed went there and the household was bounded
					# to one sleeper), its sides serve. A spot whose foot point is off the grid or occupied is
					# tried after every other, without a draw from rng, so other houses furnish as before.
					if not sides.is_empty():
						cands.append([1000.0 + float(score.call(f, centre)), o, a, d, cells, sides])
	cands.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var tries := 0
	for cd: Array in cands:
		tries += 1
		if tries > 90:
			break
		var cells: Array = cd[4]
		# A piece no higher than a step is walked over (a rug, a low crate), but nobody walks over a bed:
		# a straw pallet (3 high) laid across the way to 2062's double bed left that bed's use point on it.
		var blocks := h > STEP or String(kind).begins_with("bed")
		_bed_now = String(kind).begins_with("bed") and f == &"g"      # downstairs, in the hall or in the wing
		if not _ok(f, cells if blocks else [], [cd[5]]):
			continue
		if _bed_now:
			_wide_need.append(cd[5])
		var o: Vector2i = cd[1]
		var a: Vector2i = cd[2]
		var d: Vector2i = cd[3]
		var bb := Rect2i(o, Vector2i.ONE)
		for q: Vector2i in cells:
			bb = bb.expand(q)
		var before := _walk_copy(f, bb.grow(3))
		draw.call(Vector3i(o.x, y, o.y), Vector3i(a.x, 0, a.y), Vector3i(d.x, 0, d.y))
		note_fine(String(draw.get_method()), Vector3i(o.x, y, o.y), Vector3i(a.x, 0, a.y), Vector3i(d.x, 0, d.y), w, dep, h)
		for q: Vector2i in cells:
			_mark(f, q, 1, false)
		_target(f, cd[5], kind)
		_middle["%s:%d" % [f, (fl[f].kinds as Array).size() - 1]] = bb.get_center()
		if f == &"g":
			placed.append([kind, cd[5][0], d])
		_rescan(f, bb.grow(3))
		_overhang(f, bb.grow(3), before, cells, kind)
		notes.append("%s %s at %s" % [kind, f, str(o)])
		return true
	notes.append("%s %s: no place in %s (%d spots, %d tried)" % [kind, f, room, cands.size(), tries])
	return false


func _walk_copy(f: StringName, r: Rect2i) -> Dictionary:
	var out := {}
	var rr := r.intersection(Rect2i(gx0, gz0, gw, gd))
	for z in range(rr.position.y, rr.end.y):
		for x in range(rr.position.x, rr.end.x):
			out[Vector2i(x, z)] = fl[f].walk[_i(Vector2i(x, z))]
	return out


## Gate: a drawn piece may only close the floor it reserved. Columns that stopped being walkable outside
## the footprint are an overhang (the planner's checks did not see them); counted in `overhangs` and
## logged, so the harness fails it (WALKABILITY.md V13).
var overhangs := 0


func _overhang(f: StringName, r: Rect2i, before: Dictionary, cells: Array, kind: StringName) -> void:
	var own := {}
	for q: Vector2i in cells:
		own[q] = true
	var n := 0
	for p: Vector2i in before:
		if int(before[p]) == 1 and int(fl[f].walk[_i(p)]) == 0 and not own.has(p):
			n += 1
	if n > 0:
		overhangs += n
		notes.append("overhang %s %s: %d columns outside its footprint" % [kind, f, n])


## A free-standing piece (no wall behind it), axis-aligned w x dep. `looked`: it is a use point like the wall pieces
## (from any of its four sides).
func _free_small(f: StringName, room: StringName, w: int, dep: int, h: int, draw: Callable, kind: StringName, looked := false) -> bool:
	var F: Dictionary = fl[f]
	var r: Rect2i = F.rooms[room]
	var cands: Array = []
	for z in range(r.position.y, r.end.y - dep, 2):
		for x in range(r.position.x, r.end.x - w, 2):
			var cells: Array = []
			var fits := true
			for j in dep:
				for i in w:
					var q := Vector2i(x + i, z + j)
					var k := _i(q)
					if int(F.occ[k]) != 0 or int(F.walk[k]) == 0 or int(F.clear[k]) < h + 1:
						fits = false
						break
					cells.append(q)
				if not fits:
					break
			if fits:
				cands.append([rng.randf(), Vector2i(x, z), cells])
	cands.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	for cd: Array in cands.slice(0, 20):
		var o: Vector2i = cd[1]
		var sides: Array = [o + Vector2i(w / 2, -6), o + Vector2i(w / 2, dep + 5), o + Vector2i(-6, dep / 2), o + Vector2i(w + 5, dep / 2)] if looked else []
		if not _ok(f, cd[2], [sides] if looked else []):
			continue
		var before := _walk_copy(f, Rect2i(o, Vector2i(w, dep)).grow(3))
		draw.call(Vector3i(o.x, F.y, o.y), w, dep)
		note_fine(String(draw.get_method()), Vector3i(o.x, F.y, o.y), Vector3i(1, 0, 0), Vector3i(0, 0, 1), w, dep, h)
		for q: Vector2i in cd[2]:
			_mark(f, q, 1, false)
		if looked:
			_target(f, sides, kind)
		_rescan(f, Rect2i(o, Vector2i(w, dep)).grow(3))
		_overhang(f, Rect2i(o, Vector2i(w, dep)).grow(3), before, cd[2], kind)
		notes.append("%s %s at %s" % [kind, f, str(o)])
		return true
	return false


## The hall table: a trestle table with benches (stools for the poor, chairs for the wealthy) along both
## long sides, free-standing near the hearth. Local frame: a along the table, e across it; footprint rows
## across are seats 0..3, gap 4..5, table 6..16, gap 17..18, seats 19..22.
func _table_group(f: StringName, room: StringName, rich: bool, poor: bool, small := false) -> void:
	var F: Dictionary = fl[f]
	var r: Rect2i = F.rooms[room]
	var len := 16 if small else clampi(8 + household * 5, 16, 30)
	var wid := 11
	var across := 23
	var hx := Vector2(host.anchors.hearth[0].x, host.anchors.hearth[0].z) if not bool(host.anchors.hearth.is_empty()) else Vector2(r.get_center())
	var best: Array = []
	for along_x: bool in [true, false]:
		var w := len if along_x else across
		var dep := across if along_x else len
		for z in range(r.position.y + 2, r.end.y - dep - 1, 2):
			for x in range(r.position.x + 2, r.end.x - w - 1, 2):
				var cells: Array = []
				var fits := true
				for j in dep:
					for i in w:
						var q := Vector2i(x + i, z + j)
						var k := _i(q)
						if int(F.occ[k]) != 0 or int(F.walk[k]) == 0 or int(F.clear[k]) < 14:
							fits = false
							break
						cells.append(q)
					if not fits:
						break
				if fits:
					var cc := Vector2(x + w * 0.5, z + dep * 0.5)
					best.append([cc.distance_to(hx) * 0.6 + cc.distance_to(Vector2(r.get_center())) * 0.4 + rng.randf() * 3.0, Vector2i(x, z), along_x, cells, w, dep])
	best.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var n := 0
	for cd: Array in best:
		n += 1
		if n > 120:
			break
		var o2: Vector2i = cd[1]
		var along_x: bool = cd[2]
		var a2 := Vector2i(1, 0) if along_x else Vector2i(0, 1)
		var e2 := Vector2i(0, 1) if along_x else Vector2i(1, 0)
		var sides: Array = [o2 + a2 * (len / 2) - e2 * 4, o2 + a2 * (len / 2) + e2 * (across + 3)]
		if not _ok(f, cd[3], [[sides[0], sides[1]]]):
			continue
		var o := Vector3i(o2.x, F.y, o2.y)
		var a := Vector3i(a2.x, 0, a2.y)
		var e := Vector3i(e2.x, 0, e2.y)
		var tr := Rect2i(o2, Vector2i(cd[4], cd[5])).grow(3)
		var before := _walk_copy(f, tr)
		_table(o + e * 6, a, e, len, wid)
		for side in 2:
			# Seats on the far side sit at 19..22 (bench, stools: 4 deep); a chair is 5 deep, so it sits one
			# nearer (18..22) or its legs stood a row outside the group's footprint (V13).
			var base := o + e * (0 if side == 0 else (18 if rich else 19))
			if poor:
				for s in range(2, len - 3, 7):
					_stool(base + a * s, a, e)
			elif rich:
				for s in range(2, len - 5, 8):
					_chair(base + a * s, a, e, side == 0)
			else:
				_bench(base + a * 2, a, e, len - 4)
		for q: Vector2i in cd[3]:
			_mark(f, q, 1, false)
		_target(f, [sides[0], sides[1]], &"table")
		_rescan(f, tr)
		_overhang(f, tr, before, cd[3], &"table")
		var top := o + e * 11 + a * (len / 2) + Vector3i(0, 12, 0)
		kit.candle(top, 3)
		host.put(top.x + a.x * 3, top.y, top.z + a.z * 3, &"clay", 1)
		host.put(top.x - a.x * 4 + e.x, top.y, top.z - a.z * 4 + e.z, &"wood", 2)
		_table_top = top
		notes.append("table %s at %s (%s)" % [f, str(o2), "x" if along_x else "z"])
		return
	if not small:
		_table_group(f, room, rich, poor, true)   # no room for the household's table: a table for two
		return
	# No room for a free-standing table: a board table against a wall with a bench along its front
	# (a wall table: 14 deep instead of 23, and it may stand under a window).
	if not _wall_table_any(f, room, poor):
		notes.append("table %s: no place" % f)


func _wall_table_any(f: StringName, room: StringName, poor: bool) -> bool:
	for wl: int in [clampi(8 + household * 5, 16, 24), 16]:
		if _wall(f, room, wl, 14, 12, _wall_table.bind(wl, poor), &"table", _near_hearth(false)):
			return true
	return false


## A shelf on the wall over head height (board at +32, 2.0 m: the H1 headroom, so a body stepping up
## under it keeps 26 + 4 clear; crocks, jugs and plates on it). It reserves no floor; the overhang gate
## (V13) checks that it closes none. (At +27 it stopped the release controller's step-up at 2010's stair
## foot: test_houses.)
func _high_shelf(f: StringName, room: StringName, score: Callable) -> bool:
	if not bool(fl.has(f)) or not bool(fl[f].rooms.has(room)):
		return false
	var F: Dictionary = fl[f]
	var r: Rect2i = F.rooms[room]
	var y: int = F.y
	var w := 14
	var cands: Array = []
	for d: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var a := Vector2i(-d.y, d.x)
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var p0 := Vector2i(x, z)
				if r.has_point(p0 + d):
					continue
				var fits := true
				for i in w:
					var b := p0 + a * i
					if not r.has_point(b) or r.has_point(b + d):
						fits = false
						break
					for k in range(29, 39):
						if not _s(b.x + d.x, y + k, b.y + d.y) or _glass[vol.get_voxel(b.x + d.x, y + k, b.y + d.y)] == 1:
							fits = false
							break
					for j in 4:
						var q := b - d * j
						if not _in(q) or int(F.floor[_i(q)]) == 0 or int(F.clear[_i(q)]) < 39:
							fits = false
							break
					if not fits:
						break
				if fits:
					cands.append([float(score.call(f, Vector2(p0 + a * (w / 2)))) + rng.randf() * 4.0, p0, a, d])
	if cands.is_empty():
		return false
	cands.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var p0: Vector2i = cands[0][1]
	var a: Vector2i = cands[0][2]
	var d: Vector2i = cands[0][3]
	var o := Vector3i(p0.x, y, p0.y) - Vector3i(d.x, 0, d.y) * 3     # front-left, d toward the wall
	var A := Vector3i(a.x, 0, a.y)
	var D := Vector3i(d.x, 0, d.y)
	var bb := Rect2i(p0, Vector2i.ONE).expand(p0 + a * (w - 1)).expand(p0 - d * 3)
	var before := _walk_copy(f, bb.grow(2))
	for i in w:
		for j in 4:
			_v(o, A, D, i, j, 32, &"dplank", 1 if j == 0 else 2)
		_v(o, A, D, i, 0, 33, &"dtimber", 1)          # a lip along the front
	for i in range(1, w - 1, 3):                        # crocks and jugs, plates leaning on the wall
		var g: StringName = [&"clay", &"clay", &"brass"][posmod(i + p0.y, 3)]
		var hgt := 2 + posmod(i * 7 + p0.x, 3)
		for k in range(33, 33 + hgt):
			_v(o, A, D, i, 2, k, g, 1 if k == 33 else 2)
		for k in range(33, 37):
			_v(o, A, D, i + 1, 3, k, &"clay", 0 if k == 36 else 2)
	_rescan(f, bb.grow(2))
	_overhang(f, bb.grow(2), before, [], &"high_shelf")
	notes.append("high_shelf %s at %s" % [f, str(p0)])
	return true


var _table_top := Vector3i(-1, -1, -1)


func _rug(f: StringName, room: StringName) -> void:
	var F: Dictionary = fl[f]
	var r: Rect2i = F.rooms[room]
	var best := Vector2i(-1, -1)
	var bs := -1
	for z in range(r.position.y + 6, r.end.y - 6, 2):
		for x in range(r.position.x + 9, r.end.x - 9, 2):
			var free := 0
			for dz in range(-5, 6, 2):
				for dx in range(-8, 9, 2):
					var q := Vector2i(x + dx, z + dz)
					if int(F.occ[_i(q)]) == 0 and int(F.walk[_i(q)]) == 1:
						free += 1
			if free > bs:
				bs = free
				best = Vector2i(x, z)
	if bs >= 40:
		kit.rag_rug(Vector3i(best.x, F.y, best.y), 8, 5)
		note_fine("_rug", Vector3i(best.x - 8, F.y, best.y - 5), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 17, 11, 0)
		notes.append("rug %s at %s" % [f, str(best)])


func _lights(two: bool) -> void:
	var G: int = fl.g.y
	if _table_top.x >= 0:
		if two:
			var deck: int = int(fl.u.y) - 2
			var chain := maxi(1, deck - (G + 32) - 7)
			kit.lantern(Vector3i(_table_top.x, deck, _table_top.z), chain)
		else:
			# A tie beam across the hall at the wall plate, a lantern and herbs hung from it.
			var x := _table_top.x
			var yb := c.y0 + c._plate - 1
			for z in range(c.z0 + 1, c.z1):
				for y in range(yb, yb + 2):
					for dx in 2:
						if vol.get_voxel(x + dx, y, z) == 0:
							vol.set_voxel(x + dx, y, z, c._timber(x + dx, y, z, false))
			kit.lantern(Vector3i(x, yb - 1, _table_top.z), maxi(1, yb - 1 - (G + 32) - 7))
			if plan.interior.has("way"):              # region houses: low things hang over the table, never over a way
				kit.herbs(Vector3i(x, yb - 1, _table_top.z - 5), 1)
				kit.garlic(Vector3i(x + 1, yb - 1, _table_top.z + 4))
			else:
				kit.herbs(Vector3i(x, yb - 1, c.z0 + 4), 3)
				kit.garlic(Vector3i(x + 1, yb - 1, c.z1 - 4))


# ---------- pieces (local frame: o front-left-bottom, a along, d toward the wall, k up) ----------

func _v(o: Vector3i, a: Vector3i, d: Vector3i, i: int, j: int, k: int, g: StringName, shade := -1) -> void:
	kit.vox(o, a, d, i, j, k, g, shade)


func _table(o: Vector3i, a: Vector3i, d: Vector3i, len: int, wid: int) -> void:
	for i in len:
		for j in wid:
			var edge := i == 0 or i == len - 1 or j == 0 or j == wid - 1
			_v(o, a, d, i, j, 11, &"dplank", 1 if edge else host.line_shade(i, j, j / 4, 0))
	for i: int in [2, len - 3]:
		for j in range(1, wid - 1):
			_v(o, a, d, i, j, 0, &"dtimber", 1)
			_v(o, a, d, i, j, 10, &"dtimber", 2)
		for k in range(1, 10):
			_v(o, a, d, i, wid / 2, k, &"dtimber", 1)
			_v(o, a, d, i, wid / 2 - 1, k, &"dtimber", 2)
	for i in range(2, len - 2):
		_v(o, a, d, i, wid / 2, 4, &"dtimber", 2)


func _bench(o: Vector3i, a: Vector3i, d: Vector3i, len: int) -> void:
	for i in len:
		for j in 4:
			_v(o, a, d, i, j, 6, &"dplank", 2 if j > 0 and j < 3 else 1)
	for i: int in [1, len - 2]:
		for j in 4:
			for k in 6:
				_v(o, a, d, i, j, k, &"dtimber", 1)


func _stool(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 4:
		for j in 4:
			_v(o, a, d, i, j, 6, &"dplank", 2)
	for p: Vector2i in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 3), Vector2i(3, 3)]:
		for k in 6:
			_v(o, a, d, p.x, p.y, k, &"dtimber", 1)


## A chair 5 x 5 (seat at 7 voxels), its back on row j = 0 (back_near) or j = 4.
func _chair(o: Vector3i, a: Vector3i, d: Vector3i, back_near: bool) -> void:
	for i in 5:
		for j in 5:
			_v(o, a, d, i, j, 6, &"dplank", 2)
	for p: Vector2i in [Vector2i(0, 0), Vector2i(4, 0), Vector2i(0, 4), Vector2i(4, 4)]:
		for k in 6:
			_v(o, a, d, p.x, p.y, k, &"dtimber", 1)
	var bj := 0 if back_near else 4
	for i in 5:
		for k in range(7, 16):
			if i == 0 or i == 4 or k >= 14 or k == 10:
				_v(o, a, d, i, bj, k, &"dtimber", 1)


## The kit's cover drapes one voxel past the bed's frame on either side (4-8 high: a wall to the
## capsule), so a bed of width w takes w + 2 along the wall and is drawn one in (2035: the drape closed
## the passage beside a bed the planner had left exactly a capsule wide).
func _bed(o: Vector3i, a: Vector3i, d: Vector3i, cover: StringName, w: int) -> void:
	kit.bed(o + a, a, d, w, 32 if w >= 20 else 30, cover, int(o.x * 7 + o.z))


## Two bunks one over the other (the kit's bunk: a ladder at the foot, a rail on the top bunk).
func _bunk(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	kit.bunk(o + a + d, a, d, 14, 30, int(o.x * 7 + o.z))


## A box bed (a lit clos): a double shut in a boarded cupboard, open along its front with a curtain
## drawn back, its roof a shelf. 20 wide x 31 deep x 30 tall; the bed inside is 18 x 30.
func _box_bed(o: Vector3i, a: Vector3i, d: Vector3i, cover: StringName) -> void:
	kit.bed(o + a + d, a, d, 18, 30, cover, int(o.x * 7 + o.z), 0, false)
	for j in 31:
		for k in 30:
			for i: int in [0, 19]:
				var post := j == 0 or k == 29 or k == 0
				_v(o, a, d, i, j, k, &"dtimber" if post else &"dplank", 1 if post else 2)
	for i in 20:
		for j in 31:
			_v(o, a, d, i, j, 29, &"dplank", 1 if i == 0 or i == 19 or j == 0 else 2)
		for k in range(19, 29):                      # the front lintel board over the opening
			if k >= 25:
				_v(o, a, d, i, 0, k, &"dtimber", 1)
	for k in range(4, 25):                           # the curtain, drawn back to the head end
		for j in range(0, 3):
			_v(o, a, d, 1, j, k, &"rug", 1 + posmod(k / 3 + j, 2))


## A straw pallet on the floor: a ticking mattress 2 high, a bolster and a blanket. 12 x 26.
func _pallet(o: Vector3i, a: Vector3i, d: Vector3i, cover: StringName) -> void:
	for i in 12:
		for j in 26:
			var edge := i == 0 or i == 11 or j == 0 or j == 25
			_v(o, a, d, i, j, 0, &"straw", 1 if edge else 0)
			if j >= 21:
				if i > 0 and i < 11 and j < 25:
					_v(o, a, d, i, j, 1, &"linen", 0 if j == 22 or j == 23 else 1)
			elif not edge or j == 0:
				var patch := posmod(i / 3 + j / 3, 4)
				_v(o, a, d, i, j, 1, &"quilt" if cover == &"patch" and posmod(i, 3) != 0 else &"canvas", patch if cover == &"patch" else 1)


## A wall table: a board table along the wall (8 deep, top at 12) and a bench along its front.
func _wall_table(o: Vector3i, a: Vector3i, d: Vector3i, len: int, poor: bool) -> void:
	_table(o + d * 6, a, d, len, 8)
	if poor:
		for s in range(2, len - 3, 7):
			_stool(o + a * s, a, d)
	else:
		_bench(o + a * 2, a, d, len - 4)
	var top := o + d * 10 + a * (len / 2) + Vector3i(0, 12, 0)
	kit.candle(top, 3)
	host.put(top.x + a.x * 3, top.y, top.z + a.z * 3, &"clay", 1)
	_table_top = top


## The kit's chest is 14 x 9 with its lock one voxel proud of the front (V13): reserved 14 x 10, drawn one back.
func _chest(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	kit.chest(o + d, a, d, false)


func _washstand(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	kit.washstand(o + a, a, d)


func _wardrobe(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	kit.wardrobe(o + a, a, d, false, o.x + o.z)


func _dresser(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	var w := 16
	for i in w:
		for j in 6:
			for k in 11:
				var shell := i == 0 or i == w - 1 or j == 0 or j == 5 or k == 0 or k == 10
				if shell:
					_v(o, a, d, i, j, k, &"dplank" if j == 0 and i > 0 and i < w - 1 and k > 0 and k < 10 else &"dtimber", 2 if (i == w / 2 and j == 0) else 1)
			_v(o, a, d, i, j, 11, &"dplank", 1)
		for k in range(12, 28):
			_v(o, a, d, i, 5, k, &"dplank", 2)                     # back boards
		for k: int in [17, 22, 27]:
			for j in range(2, 6):
				_v(o, a, d, i, j, k, &"dplank", 1)
	for k in range(12, 28):
		for j in range(2, 6):
			_v(o, a, d, 0, j, k, &"dtimber", 1)
			_v(o, a, d, w - 1, j, k, &"dtimber", 1)
	_v(o, a, d, 4, 0, 5, &"iron", 0)
	_v(o, a, d, 11, 0, 5, &"iron", 0)
	# Plates standing on the shelves, jugs on the counter.
	for k: int in [18, 23]:
		for i in range(2, w - 2, 4):
			for di in 3:
				for dk in 3:
					if not (di != 1 and dk == 2):
						_v(o, a, d, i + di, 4, k + dk, &"clay", 1 if di == 1 and dk == 1 else 2)
	for i: int in [3, 9]:
		for k in range(12, 16):
			for di in 2:
				for dj in 2:
					_v(o, a, d, i + di, 2 + dj, k, &"clay", 0 if k < 15 else 1)


func _shelf(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	var w := 14
	for k: int in [14, 21]:
		for i in w:
			for j in 3:
				_v(o, a, d, i, j, k, &"dplank", 1)
		for i: int in [1, w - 2]:
			_v(o, a, d, i, 2, k - 1, &"dtimber", 1)
			_v(o, a, d, i, 2, k - 2, &"dtimber", 1)
	for k: int in [15, 22]:
		var i := 1
		while i < w - 2:
			var tall := 2 + int(VoxelVolume.hash3(o.x + i, k, o.z) * 3.0)
			for kk in tall:
				_v(o, a, d, i, 1, k + kk, &"clay", (i + kk) % 3)
				_v(o, a, d, i + 1, 1, k + kk, &"clay", (i + kk + 1) % 3)
			i += 4


func _pegs(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	kit.peg_rail(o + d * 2 + Vector3i(0, 24, 0), a, d, 14, o.x + o.z)


func _barrel(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	kit.barrel(o + a * 5 + d * 5, 4, 12)


func _crate(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	var lo := o + a * 1 + d * 1
	var hi := o + a * 8 + d * 8
	kit.crate(Vector3i(mini(lo.x, hi.x), o.y, mini(lo.z, hi.z)), Vector3i(8, 8, 8))


func _sacks(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	kit.sack(o + a * 3 + d * 4, 3)
	kit.sack(o + a * 8 + d * 4, 3)


func _baskets(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 8:
		for j in 8:
			for k in 6:
				var e := i == 0 or i == 7 or j == 0 or j == 7 or k == 0
				if e:
					_v(o, a, d, i, j, k, &"rope", (i + k) % 2)
				elif k == 5:
					_v(o, a, d, i, j, k, &"hay", (i * j) % 3)


func _workbench(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	var w := 22
	for i in w:
		for j in 9:
			for k: int in [11, 12]:
				_v(o, a, d, i, j, k, &"dplank", 1 if k == 12 else 2)
	for i: int in [1, w - 2]:
		for j: int in [1, 7]:
			for k in 11:
				_v(o, a, d, i, j, k, &"dtimber", 1)
		for j in range(1, 8):
			_v(o, a, d, i, j, 3, &"dtimber", 2)
	for i in range(1, w - 1):
		_v(o, a, d, i, 1, 3, &"dtimber", 2)
	for k in range(9, 15):                                          # vice
		_v(o, a, d, 0, -1 + 1, k, &"dtimber", 0)
	_v(o, a, d, 0, 0, 14, &"iron", 0)
	match role:
		&"cooper":
			for i in range(4, 16):                                  # a hoop on the bench
				_v(o, a, d, i, 4, 13, &"iron", 1)
		_:
			for i in range(5, 13):                                  # a saw
				_v(o, a, d, i, 3, 13, &"iron", 1)
			_v(o, a, d, 4, 3, 13, &"wood", 0)
			_v(o, a, d, 3, 3, 13, &"wood", 0)
			for i in range(15, 19):                                 # a plane
				_v(o, a, d, i, 5, 13, &"wood", 2)
			_v(o, a, d, 16, 5, 14, &"iron", 0)
	for i in range(3, w - 3, 3):                                    # shavings
		if VoxelVolume.hash3(o.x + i, 1, o.z) > 0.4:
			_v(o, a, d, i, -1, 0, &"canvas", 2)


func _plank_stack(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in range(1, 11, 3):
		for k in range(0, 28 - i):
			var j := 3 - k / 10
			_v(o, a, d, i, clampi(j, 0, 3), k, &"dplank", i % 3)
			_v(o, a, d, i + 1, clampi(j, 0, 3), k, &"dplank", (i + 1) % 3)


func _loom(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	var w := 20
	# The frame stands back against the wall (j 7..16); a bench in front (j 0..3).
	for i: int in [0, w - 1]:
		for j in range(7, 17):
			_v(o, a, d, i, j, 0, &"dtimber", 1)
		for k in 27:
			_v(o, a, d, i, 7, k, &"dtimber", 1)
			_v(o, a, d, i, 16, k, &"dtimber", 1)
	for i in w:
		_v(o, a, d, i, 7, 12, &"dtimber", 2)                       # breast beam
		_v(o, a, d, i, 16, 14, &"dtimber", 2)                      # warp beam
		_v(o, a, d, i, 11, 26, &"dtimber", 2)                      # top beam
	for i in range(2, w - 2):
		for j in range(8, 16):
			var woven := j < 11
			_v(o, a, d, i, j, 13 if j < 12 else 14, &"rug" if woven else &"linen", (i / 3) % 3 if woven else 0)
		for k in range(15, 26):
			if i % 2 == 0:
				_v(o, a, d, i, 11, k, &"linen", 1)                 # heddles
	_bench(o + a * 3, a, d, w - 6)


func _trough(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 18:
		for j in 7:
			for k in 10:
				var e := i == 0 or i == 17 or j == 0 or j == 6
				if k < 3 and (i == 1 or i == 16) and (j == 1 or j == 5):
					_v(o, a, d, i, j, k, &"dtimber", 1)
				elif k >= 3 and (e or k == 3):
					_v(o, a, d, i, j, k, &"dplank", 1)
				elif k == 7 and not e:
					_v(o, a, d, i, j, k, &"canvas", 2)             # dough under a cloth


func _nets(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 18:
		for k in range(6, 28):
			if (i + k) % 3 == 0 or (i - k) % 3 == 0:
				_v(o, a, d, i, 5, k, &"rope", (i + k) % 2)
	for i in range(0, 18, 5):
		_v(o, a, d, i, 5, 27, &"wood", 1)
	for i in range(2, 7):                                         # a creel on the floor
		for j in range(0, 4):
			for k in 5:
				_v(o, a, d, i, j, k, &"rope", k % 2)


func _tools(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 14:
		_v(o, a, d, i, 2, 24, &"dtimber", 1)                       # rack rail
	for t in 3:
		var i := 2 + t * 5
		for k in range(1, 30):
			_v(o, a, d, i, 1, k, &"wood", 1)                       # handles
		match t:
			0:
				for k in range(26, 30):
					for di: int in [-1, 1]:
						_v(o, a, d, i + di, 1, k, &"iron", 0)      # pitchfork tines
			1:
				for di in range(-2, 3):
					_v(o, a, d, i + di, 1, 1, &"iron", 1)          # spade blade
					_v(o, a, d, i + di, 1, 2, &"iron", 1)
			2:
				for di in range(1, 6):
					_v(o, a, d, i + di, 1, 29 - di / 2, &"iron", 1)   # scythe blade


func _cat(o: Vector3i, w: int, dep: int) -> void:
	kit.cat(o + Vector3i(w / 2, 0, dep / 2), [&"fur", &"ginger"][rng.randi() % 2])


# ---------- the pieces of a named house (HomeDwellers) ----------

const BOUND := &"book"             # theme-lint: ok (a palette group's key)
const METAL := &"iron"            # theme-lint: ok (a palette group's key)
const BRASS := &"brass"           # theme-lint: ok (a palette group's key)
const GILT := &"gold"             # theme-lint: ok (a palette group's key)


## A filled block of one group in the piece's frame, corners inclusive.
func _vb(o: Vector3i, a: Vector3i, d: Vector3i, lo: Vector3i, hi: Vector3i, g: StringName, shade: int) -> void:
	for k in range(lo.z, hi.z + 1):
		for j in range(lo.y, hi.y + 1):
			for i in range(lo.x, hi.x + 1):
				_v(o, a, d, i, j, k, g, shade)


## Arms on the wall (20 x 4 x 29): a spear, two swords point down between two rails, a round shield.
func _weapon_rack(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for k: int in [8, 20]:
		_vb(o, a, d, Vector3i(0, 3, k), Vector3i(19, 3, k + 1), &"dtimber", 1)
	for i: int in [0, 19]:
		_vb(o, a, d, Vector3i(i, 3, 0), Vector3i(i, 3, 23), &"dtimber", 2)
	_vb(o, a, d, Vector3i(2, 2, 0), Vector3i(2, 2, 24), &"dplank", 2)        # the spear
	_vb(o, a, d, Vector3i(2, 2, 25), Vector3i(2, 2, 28), METAL, 0)
	for i: int in [1, 3]:
		_v(o, a, d, i, 2, 25, METAL, 1)
	for i: int in [5, 9]:
		_vb(o, a, d, Vector3i(i, 2, 3), Vector3i(i, 2, 18), METAL, 0)
		_vb(o, a, d, Vector3i(i + 1, 2, 5), Vector3i(i + 1, 2, 18), METAL, 1)
		_vb(o, a, d, Vector3i(i - 1, 2, 19), Vector3i(i + 2, 2, 19), BRASS, 1)      # guard
		_vb(o, a, d, Vector3i(i, 2, 20), Vector3i(i, 2, 22), &"belt", 0)
		_v(o, a, d, i, 2, 23, BRASS, 0)
	for dk in range(-3, 4):                                                  # the shield, quartered
		for di in range(-3, 4):
			var r2 := di * di + dk * dk
			if r2 > 12:
				continue
			var g: StringName = METAL if r2 > 7 or r2 == 0 else &"rug"
			_v(o, a, d, 15 + di, 1, 13 + dk, g, 0 if g == METAL else (0 if (di > 0) == (dk > 0) else 1))
			_v(o, a, d, 15 + di, 2, 13 + dk, &"dplank", 1)


## A harness on its stand (13 x 8 x 34), facing the room: legs, breastplate, shoulders, a plumed helmet.
func _harness_stand(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	_vb(o, a, d, Vector3i(2, 1, 0), Vector3i(10, 7, 0), &"dtimber", 1)
	_vb(o, a, d, Vector3i(6, 4, 1), Vector3i(6, 4, 14), &"dtimber", 2)
	for k in range(13, 25):
		var half := 3 if k < 17 else (4 if k < 22 else 6)
		for i in range(6 - half, 7 + half):
			for j in range(2, 7):
				if (absi(i - 6) == half) and (j == 2 or j == 6):
					continue
				_v(o, a, d, i, j, k, &"belt" if k == 16 else METAL, 0 if k == 16 else (1 if i == 6 or absi(i - 6) > 4 else 0))
	for i: int in [1, 11]:                                                   # the arms hang
		_vb(o, a, d, Vector3i(i, 3, 14), Vector3i(i, 5, 22), METAL, 1)
	for k in range(25, 31):
		for i in range(4, 9):
			for j in range(2, 7):
				if (i == 4 or i == 8) and (j == 2 or j == 6 or k == 30):
					continue
				_v(o, a, d, i, j, k, METAL, 0 if k < 30 else 1)
	_vb(o, a, d, Vector3i(5, 2, 28), Vector3i(7, 2, 28), &"dark", 0)        # visor
	_vb(o, a, d, Vector3i(6, 2, 31), Vector3i(6, 7, 32), &"paint", 0)       # crest
	_v(o, a, d, 6, 7, 30, &"paint", 0)


## A merchant's counting table (24 x 9 x 19, low enough to stand under a window): a ledger, coins in stacks, scales, an iron-bound strongbox.
func _counting_table(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	_vb(o, a, d, Vector3i(0, 1, 11), Vector3i(23, 8, 11), &"dplank", 1)
	_vb(o, a, d, Vector3i(1, 0, 11), Vector3i(22, 0, 11), &"rug", 1)        # a cloth over the front edge
	_vb(o, a, d, Vector3i(8, 0, 8), Vector3i(15, 0, 10), &"rug", 1)
	for i: int in [1, 22]:
		for j: int in [1, 7]:
			_vb(o, a, d, Vector3i(i, j, 0), Vector3i(i, j, 10), &"dtimber", 1)
	_vb(o, a, d, Vector3i(1, 7, 4), Vector3i(22, 7, 4), &"dtimber", 2)
	for i in range(1, 8):                                                    # the strongbox
		for j in range(3, 8):
			for k in range(12, 17):
				var band := i == 2 or i == 6 or k == 12 or k == 16
				_v(o, a, d, i, j, k, METAL if band else &"dplank", 0 if band else 3)
	_v(o, a, d, 4, 2, 14, BRASS, 0)
	for i in range(10, 15):                                                  # the open ledger
		for j in range(2, 6):
			_v(o, a, d, i, j, 12, &"dark" if i == 12 else &"linen", 0)
	for s: Vector3i in [Vector3i(9, 7, 3), Vector3i(11, 7, 1), Vector3i(13, 7, 2), Vector3i(15, 6, 1)]:
		_vb(o, a, d, Vector3i(s.x, s.y, 12), Vector3i(s.x, s.y, 11 + s.z), GILT, 0)
	_vb(o, a, d, Vector3i(19, 5, 12), Vector3i(19, 5, 17), BRASS, 1)     # the scales
	_vb(o, a, d, Vector3i(18, 4, 12), Vector3i(20, 6, 12), BRASS, 1)
	_vb(o, a, d, Vector3i(16, 5, 18), Vector3i(22, 5, 18), BRASS, 0)
	for i: int in [16, 22]:
		var low := 14 if i == 16 else 15
		_vb(o, a, d, Vector3i(i, 5, low), Vector3i(i, 5, 17), &"rope", 0)
		_vb(o, a, d, Vector3i(i - 1, 4, low), Vector3i(mini(i + 1, 23), 6, low), BRASS, 0)


## A smith's corner at home (16 x 10 x 27): a small anvil on its stump, hammers and tongs on a rail behind it.
func _anvil(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in range(4, 11):
		for j in range(1, 7):
			if (i == 4 or i == 10) and (j == 1 or j == 6):
				continue
			_vb(o, a, d, Vector3i(i, j, 0), Vector3i(i, j, 7), &"wood", 1 if (i + j) % 3 else 0)
	_vb(o, a, d, Vector3i(5, 2, 8), Vector3i(9, 5, 8), METAL, 1)
	_vb(o, a, d, Vector3i(6, 3, 9), Vector3i(8, 4, 9), METAL, 1)
	_vb(o, a, d, Vector3i(4, 2, 10), Vector3i(11, 5, 12), METAL, 0)
	_vb(o, a, d, Vector3i(2, 3, 11), Vector3i(3, 4, 12), METAL, 0)        # the horn
	_vb(o, a, d, Vector3i(0, 3, 12), Vector3i(1, 3, 12), METAL, 0)
	_vb(o, a, d, Vector3i(6, 3, 13), Vector3i(8, 4, 14), METAL, 1)        # a hammer left on it
	_vb(o, a, d, Vector3i(9, 3, 13), Vector3i(13, 3, 13), &"dplank", 2)
	_vb(o, a, d, Vector3i(0, 9, 24), Vector3i(15, 9, 25), &"dtimber", 1)
	for i: int in [2, 7]:                                                    # hammers, heads up on the rail
		_vb(o, a, d, Vector3i(i, 8, 15), Vector3i(i, 8, 23), &"dplank", 2)
		_vb(o, a, d, Vector3i(i - 1, 7, 24), Vector3i(i + 1, 8, 26), METAL, 1)
	for i: int in [11, 13]:                                                  # tongs
		_vb(o, a, d, Vector3i(i, 8, 14), Vector3i(i, 8, 21), METAL, 1)
	_vb(o, a, d, Vector3i(12, 8, 21), Vector3i(12, 8, 23), METAL, 0)


## A healer's rack (17 x 6 x 31): bunches drying from a rail, jars and a mortar on the board, bottles below.
func _herb_rack(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i: int in [0, 16]:
		_vb(o, a, d, Vector3i(i, 5, 0), Vector3i(i, 5, 30), &"dtimber", 1)
		_vb(o, a, d, Vector3i(i, 1, 0), Vector3i(i, 1, 10), &"dtimber", 1)
	_vb(o, a, d, Vector3i(0, 0, 11), Vector3i(16, 5, 11), &"dplank", 1)
	_vb(o, a, d, Vector3i(0, 1, 4), Vector3i(16, 5, 4), &"dplank", 2)
	_vb(o, a, d, Vector3i(0, 3, 29), Vector3i(16, 3, 29), &"dtimber", 1)    # the drying rail
	_vb(o, a, d, Vector3i(0, 4, 30), Vector3i(0, 4, 30), &"dtimber", 1)
	for n in 4:
		var i := 2 + n * 4
		_vb(o, a, d, Vector3i(i, 3, 27), Vector3i(i, 3, 28), &"rope", 0)
		for k in range(19, 27):
			var half := 1 if k < 25 else 0
			for di in range(-half, half + 1):
				for dj in range(-half, half + 1):
					var r := VoxelVolume.hash3(o.x + i + di, k, o.z + dj)
					if r < 0.85:
						_v(o, a, d, i + di, 3 + dj, k, &"hay" if n == 2 else (&"flower" if n == 1 and k < 21 else &"herb"), int(r * 3.5))
	for n in 3:                                                              # jars, their cloth caps tied down
		var i := 1 + n * 4
		_vb(o, a, d, Vector3i(i, 2, 12), Vector3i(i + 2, 4, 15), &"clay", n % 2)
		_vb(o, a, d, Vector3i(i, 2, 16), Vector3i(i + 2, 4, 16), &"linen", n % 2)
	_vb(o, a, d, Vector3i(13, 2, 12), Vector3i(15, 4, 14), &"stone", 1)      # mortar and pestle
	_v(o, a, d, 14, 3, 14, &"herb", 1)
	_vb(o, a, d, Vector3i(15, 3, 14), Vector3i(15, 3, 17), &"bone", 1)
	for n in 5:
		_vb(o, a, d, Vector3i(2 + n * 3, 3, 5), Vector3i(3 + n * 3, 4, 7), &"tunic", n % 3)
		_v(o, a, d, 2 + n * 3, 3, 8, &"dtimber", 0)


## A wall shrine (13 x 6 x 28): a cloth-laid step with three candles and a bowl, over it a gabled niche with a small figure.
func _wall_shrine(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	_vb(o, a, d, Vector3i(1, 2, 0), Vector3i(11, 5, 8), &"dtimber", 1)
	_vb(o, a, d, Vector3i(0, 1, 9), Vector3i(12, 5, 9), &"dplank", 1)
	_vb(o, a, d, Vector3i(4, 1, 3), Vector3i(8, 1, 8), &"linen", 0)         # the cloth's fall
	_vb(o, a, d, Vector3i(4, 1, 10), Vector3i(8, 5, 10), &"linen", 0)
	for r: Vector2i in [Vector2i(5, 5), Vector2i(6, 4), Vector2i(7, 5), Vector2i(6, 6)]:      # a small sun worked on it
		_v(o, a, d, r.x, 0, r.y, GILT, 0)
	for k in range(11, 25):                                                  # the niche
		for i in range(1, 12):
			_v(o, a, d, i, 5, k, &"rug", 1)
		for i: int in [1, 11]:
			_vb(o, a, d, Vector3i(i, 3, k), Vector3i(i, 4, k), &"dtimber", 1)
	for i in range(0, 13):
		var k := 24 + mini(i, 12 - i) / 2
		_vb(o, a, d, Vector3i(i, 3, k), Vector3i(i, 5, k), &"dtimber", 2)
	_vb(o, a, d, Vector3i(5, 3, 11), Vector3i(7, 4, 12), &"stone", 1)        # the figure on its foot, arms raised
	_vb(o, a, d, Vector3i(6, 4, 13), Vector3i(6, 4, 18), &"bone", 0)
	_vb(o, a, d, Vector3i(5, 4, 13), Vector3i(7, 4, 15), &"bone", 1)
	_vb(o, a, d, Vector3i(6, 4, 19), Vector3i(6, 4, 20), GILT, 0)
	for i: int in [4, 8]:
		_vb(o, a, d, Vector3i(i, 4, 17), Vector3i(i, 4, 19), &"bone", 0)
	for n in 3:
		var at := o + a * ([2, 10, 3][n] as int) + d * ([3, 3, 2][n] as int) + Vector3i(0, 10, 0)
		kit.candle(at, 3 + n % 2)


## A shelf of odd things (16 x 5 x 27): a skull and long bones, a horn, a shell, a blue stone, a stopped bottle.
func _curios(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i: int in [0, 15]:
		_vb(o, a, d, Vector3i(i, 1, 0), Vector3i(i, 4, 26), &"dtimber", 1)
	for k: int in [3, 11, 19, 26]:
		_vb(o, a, d, Vector3i(0, 1, k), Vector3i(15, 4, k), &"dplank", 1)
	_vb(o, a, d, Vector3i(0, 4, 0), Vector3i(15, 4, 26), &"dplank", 0)
	for k in range(12, 17):                                                  # the skull
		for i in range(2, 7):
			if (k == 12 or k == 16) and (i == 2 or i == 6):
				continue
			_vb(o, a, d, Vector3i(i, 1, k), Vector3i(i, 3, k), &"bone", 0)
	for i: int in [3, 5]:
		_vb(o, a, d, Vector3i(i, 1, 14), Vector3i(i, 1, 14), &"dark", 0)
	_v(o, a, d, 4, 1, 13, &"dark", 0)
	for k in 5:                                                              # a horn, curving up
		_vb(o, a, d, Vector3i(9 + (k + 1) / 2, 2, 12 + k), Vector3i(11 + k / 3 - k / 4, 3, 12 + k), &"bone" if k > 2 else &"belt", 1)
	_vb(o, a, d, Vector3i(13, 2, 12), Vector3i(14, 3, 13), &"tunic", 0)     # the blue stone
	for n in 3:                                                              # long bones laid in a row
		_vb(o, a, d, Vector3i(2, 1 + n, 20 + n), Vector3i(9, 1 + n, 20 + n), &"bone", n % 2)
		_v(o, a, d, 2, 1 + n, 21 + n, &"bone", 0)
		_v(o, a, d, 9, 1 + n, 21 + n, &"bone", 0)
	_vb(o, a, d, Vector3i(11, 2, 20), Vector3i(13, 3, 23), &"tunic", 1)
	_v(o, a, d, 12, 2, 24, &"dtimber", 0)
	for r in 4:                                                              # a ridged shell on the low board
		_vb(o, a, d, Vector3i(2 + r, 2, 4), Vector3i(8 - r, 3, 4 + r), &"clay" if r % 2 == 0 else &"linen", 0)
	kit.item(&"bottle", o + a * 11 + d + Vector3i(0, 4, 0), a, d, 7)


## A bookcase (14 x 6 x 28): three boards of books, some lying, a lectern board with one open.
func _bookcase(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i: int in [0, 13]:
		_vb(o, a, d, Vector3i(i, 1, 0), Vector3i(i, 5, 27), &"dtimber", 1)
	_vb(o, a, d, Vector3i(0, 5, 0), Vector3i(13, 5, 27), &"dplank", 0)
	for k: int in [2, 11, 19, 27]:
		_vb(o, a, d, Vector3i(0, 1, k), Vector3i(13, 5, k), &"dplank", 1)
	for k: int in [3, 12, 20]:
		var i := 1
		while i < 13:
			var r := VoxelVolume.hash3(o.x + i, k, o.z)
			var tall := 5 + int(r * 2.9)
			var thick := 1 + int(r * 7.0) % 2
			if r < 0.12:                                                      # a gap, a small pile lying in it
				_vb(o, a, d, Vector3i(i, 2, k), Vector3i(mini(i + 3, 12), 4, k), BOUND, int(r * 40.0) % 5)
				i += 4
				continue
			tall = mini(tall, 7 if k == 12 or k == 20 else 8) - (1 if k == 12 else 0)
			_vb(o, a, d, Vector3i(i, 2, k), Vector3i(mini(i + thick - 1, 12), 4, k + tall - 1), BOUND, int(r * 97.0) % 6)
			if r > 0.6:
				_v(o, a, d, i, 2, k + tall - 2, GILT, 0)
			i += thick
	_vb(o, a, d, Vector3i(3, 0, 11), Vector3i(10, 0, 11), &"dplank", 2)     # one lies open on the board's lip
	_vb(o, a, d, Vector3i(4, 0, 12), Vector3i(9, 1, 12), &"linen", 0)
	_vb(o, a, d, Vector3i(6, 0, 12), Vector3i(6, 1, 12), &"belt", 0)


## Toys left on the floor (11 x 8, 4 high): a wooden horse on wheels, a ball, building blocks.
func _toys(o: Vector3i, w: int, dep: int) -> void:
	var a := Vector3i(1, 0, 0)
	var d := Vector3i(0, 0, 1)
	for i: int in [1, 4]:
		for j: int in [1, 3]:
			_v(o, a, d, i, j, 0, &"dark", 0)
	_vb(o, a, d, Vector3i(1, 1, 1), Vector3i(4, 3, 1), &"dplank", 3)
	_vb(o, a, d, Vector3i(1, 2, 2), Vector3i(4, 2, 2), &"paint", 0)
	_v(o, a, d, 4, 2, 3, &"paint", 0)
	_v(o, a, d, 5, 2, 3, &"dark", 0)
	_vb(o, a, d, Vector3i(7, 1, 0), Vector3i(8, 2, 1), &"paint", 1)         # the ball
	_vb(o, a, d, Vector3i(7, 1, 1), Vector3i(8, 1, 1), GILT, 0)
	for n in 3:
		var at := Vector3i([6, w - 2, w - 3][n], dep - 2 - n, 0)
		_vb(o, a, d, at, at + Vector3i(1, 1, 1), [&"rug", &"tunic", GILT][n], 0)
