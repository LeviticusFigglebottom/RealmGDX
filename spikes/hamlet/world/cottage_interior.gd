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
## Grammar (spikes/cottages): every placed wall piece {kind, f, o, a, d, w, dep, h} (world, plan-local frame),
## so the gates can check beds against walls and pieces inside their rooms independently of this planner.
var pieces: Array = []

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
var _why := {}
var _g0 := {}


func _init(builder: CottageBuilder) -> void:
	c = builder
	vol = builder.vol
	plan = builder.plan
	host = InteriorHost.new(vol, InteriorHost.aliased_from(builder.pal, plan.culture))
	kit = BedroomKit.new(host)
	var it: Dictionary = plan.interior
	rng.seed = PlanRng.mix(int(it.get("seed", plan.seed)) ^ 0x494E544552494F52)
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


func build() -> void:
	var G := c.y0 + 7
	var rooms := {main = Rect2i(c.x0 + 1, c.z0 + 1, c.x1 - c.x0 - 1, c.z1 - c.z0 - 1)}
	if not plan.wing.is_empty():
		var wl: int = int(plan.wing.bays) * plan.bay
		var wx0 := c.x0 + plan.wing_bay0() * plan.bay
		rooms.wing = Rect2i(wx0 + 1, c.z1 + 2, wl - 1, int(plan.wing.depth) * plan.bay - 2)
	if not plan.lean_to.is_empty():
		var l: Dictionary = plan.lean_to
		var dep: int = l.depth
		var xlo := c.x1 if l.side == &"east" else c.x0 - dep
		var lz0 := c.z0 + int(l.z_lo_bays) * plan.bay
		rooms.lean = Rect2i(xlo + 1, lz0 + 1, dep - 1, c.z1 - lz0 - 1)
	# Grid encloses every room (main, wing, lean-to, upper) with a 6-voxel capsule/wall margin (no truncation).
	var bmin_x := c.x0
	var bmax_x := c.x1
	var bmin_z := mini(c.z0, c.rz0)
	var bmax_z := maxi(c.z1, c.rz1)
	for k: String in rooms:
		var rr: Rect2i = rooms[k]
		bmin_x = mini(bmin_x, rr.position.x)
		bmax_x = maxi(bmax_x, rr.end.x)
		bmin_z = mini(bmin_z, rr.position.y)
		bmax_z = maxi(bmax_z, rr.end.y)
	gx0 = bmin_x - 6
	gz0 = bmin_z - 6
	gw = (bmax_x + 7) - gx0
	gd = (bmax_z + 7) - gz0
	fl[&"g"] = _floor(G, rooms)
	var doors: Array = c.anchors.get(&"doors", [])
	var front: Dictionary = doors[0] if not doors.is_empty() and doors[0].kind == &"front" else {}
	fl.g.seed = Vector2i(front.at.x, front.at.z - 7) if not front.is_empty() else rooms.main.get_center()
	if c._up_h > 0:
		fl[&"u"] = _floor(c._y_up, {up = Rect2i(c.x0 + 1, c.rz0 + 1, c.x1 - c.x0 - 1, c.rz1 - c.rz0 - 1)})
	_scan(&"g")
	if fl.has(&"u"):
		_scan(&"u")
	var lived_in := not plan.interior.is_empty()
	var collapsed := plan.condition in [&"burned", &"ruined"]
	# 1. Hearth.
	_hearth(lived_in)
	_rescan(&"g", Rect2i(gx0, gz0, gw, gd))
	if fl.has(&"u"):
		_rescan(&"u", Rect2i(gx0, gz0, gw, gd))
	# 2. Keep-clear zones: inside every doorway, and the leaf's swing.
	for d: Dictionary in doors:
		var n: Vector3i = d.n
		var at: Vector3i = d.at
		var half := int(d.w) / 2 + 2
		for k in range(1, 15):
			for u in range(-half, half + 1):
				var p := Vector2i(at.x, at.z) - Vector2i(n.x, n.z) * k + Vector2i(absi(n.z), absi(n.x)) * u
				_mark(&"g", p, 2, false)
				if d.kind != &"front":
					_mark(&"g", Vector2i(at.x, at.z) + Vector2i(n.x, n.z) * (k + 1) + Vector2i(absi(n.z), absi(n.x)) * u, 2, false)
		_target(&"g", [Vector2i(at.x, at.z) - Vector2i(n.x, n.z) * 6], StringName("door_" + d.kind))
		if d.kind != &"front":
			_target(&"g", [Vector2i(at.x, at.z) + Vector2i(n.x, n.z) * 7], StringName("in_" + d.kind))
		if d.has("hinge"):
			var h: Vector3i = d.hinge
			for j in range(0, int(d.w) + 1):
				_mark(&"g", Vector2i(h.x, h.z - j), 1, false)
	# 3. Stairs (skipped if the upper storey will collapse in a burned/ruined condition pass).
	if fl.has(&"u") and not collapsed:
		_stairs()
	_rescan(&"g", Rect2i(gx0, gz0, gw, gd))
	if fl.has(&"u"):
		_rescan(&"u", Rect2i(gx0, gz0, gw, gd))
	for f: StringName in fl:
		_baseline(f)
	# 4. Furniture (inhabited houses only; abandoned, burned and ruined houses stay unfurnished).
	if lived_in:
		_furnish()
	c.anchors[&"stairs"] = [stair] if not stair.is_empty() else []
	c.anchors[&"uses"] = _uses()
	c.anchors[&"lamps"] = host.anchors.lamps.duplicate()
	c.anchors[&"candles"] = host.anchors.candles.duplicate()
	c.anchors[&"hearth"] = host.anchors.hearth.duplicate()
	c.anchors[&"interior_log"] = notes
	c.anchors[&"pieces"] = pieces
	c.anchors[&"interior_grid"] = Rect2i(gx0, gz0, gw, gd)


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
	var vsz := vol.get_size()
	if x < 0 or y < 0 or z < 0 or x >= vsz.x or y >= vsz.y or z >= vsz.z:
		return false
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
	if only_free and F.occ[i] != 0:
		return
	if v == 2 and F.occ[i] == 1:
		return
	F.occ[i] = v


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
				if hw[DISC[dz + 4] - 2][(z + dz) * gw + x] == 0:
					ok = false
					break
			if ok:
				# Match RigActor safe_margin (0.01 m = 0.16 vox, VoxelNav Body.margin): reject opposing solid
				# obstacles at +-5 (w=9 corridor pinch) so placed furniture never jams real physics capsules.
				if x >= 5 and x + 5 < gw and walk[z * gw + (x - 5)] == 0 and walk[z * gw + (x + 5)] == 0:
					ok = false
				elif z >= 5 and z + 5 < gd and walk[(z - 5) * gw + x] == 0 and walk[(z + 5) * gw + x] == 0:
					ok = false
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
	for k: String in fl[f].rooms:
		fl[f].base[k] = _count(seen, fl[f].rooms[k])


func _floor_area_room(F: Dictionary, k: String) -> int:
	var r: Rect2i = F.rooms[k]
	var rr := r.intersection(Rect2i(gx0, gz0, gw, gd))
	var n := 0
	for z in range(rr.position.y, rr.end.y):
		for x in range(rr.position.x, rr.end.x):
			n += F.floor[_i(Vector2i(x, z))]
	return n


## Would floor f still work with these cells made unwalkable (and these targets added)?
func _ok(f: StringName, cells: Array, extra_targets: Array = [], essential := false) -> bool:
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
	var keep_share := 0.24 if essential else KEEP_ROOM
	var floor_share := 0.155 if essential else 0.18
	for k: String in F.rooms:
		var b: int = F.base.get(k, 0)
		# Keep a share of the room's open standing area, never below V6's 15% of floor area (capped at baseline b
		# so a tight loft never rejects eaves-tucked pieces that consume zero standing cells), and never less
		# than the standard (SCALE.md R1: 0.75 m2 in a room, 0.5 m2 in an outshot store).
		var min_floor_need := mini(b, ceili(floor_share * float(_floor_area_room(F, k)))) if k != "lean" else mini(b, 128)
		var need := maxi(int(b * keep_share), maxi(min_floor_need, mini(128 if k == "lean" else 192, int(b * 0.6))))
		if b > 0 and _count(seen, F.rooms[k]) < need:
			return false
	return true


func _uses() -> Array:
	var out: Array = []
	for f: StringName in fl:
		for i in (fl[f].targets as Array).size():
			out.append({floor = f, y = fl[f].y, at = fl[f].targets[i], kind = fl[f].kinds[i]})
	return out


# ======================================================================= hearth

func _hearth(lit := true) -> void:
	var ch: Dictionary = plan.chimney
	if ch.side == &"":
		return
	var G: int = fl.g.y
	var zc := (c.rz0 + c.rz1) / 2
	if ch.get("style", &"gable") == &"ridge":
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
		if lit:
			_fire(Vector3i(xc - hx + 1, G, zf - 2), _X, _Z, 2 * hx, 3)
		var hclear := 8 if plan.bays_z <= 3 else HEARTH_CLEAR
		for x in range(xc - hx - 1, xc + hx + 3):
			for z in range(zc - hz - 2, zf + 2):
				_mark(&"g", Vector2i(x, z), 1, false)
			for z in range(zf + 2, zf + 2 + hclear):
				_mark(&"g", Vector2i(x, z), 2, true)
		if fl.has(&"u"):
			for x in range(xc - hx - 1, xc + hx + 3):
				for z in range(zc - hz - 1, zc + hz + 3):
					_mark(&"u", Vector2i(x, z), 1, false)
		if lit:
			_target(&"g", [Vector2i(xc, zf + 7)], &"hearth")
			host.anchors.hearth.append(Vector3(xc + 0.5, G + 3, zf - 1))
		return
	# Inglenook against a gable stack: stone cheeks and back, a timber mantel beam, a hood narrowing up
	# into the wall, a stone hearth, the fire, a pot on a chain.
	var east: bool = ch.side == &"east"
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
	if lit:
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
	if lit:
		_target(&"g", [Vector2i(gx + out * (dep + 6), zc)], &"hearth")
		host.anchors.hearth.append(Vector3(gx + out * 2 + 0.5, G + 3, zc + 0.5))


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
	# Owner's bar (SCALE.md S3): stairs >= 16 voxels wide (1.0 m) so the 9-wide capsule has +-3.5 side play.
	# Pass 0: strict keep-clear (occ == 0), stride 4. Pass 1 (fallback only if Pass 0 finds no layout):
	# finer stride 2 + reversed Z->X quarter turns + allow treads to touch fringe keep-clear (occ == 2),
	# still strictly gated by _stair_score > 0 proving all doors, hearth, rooms & upper floor remain capsule-reachable!
	for pass_i in 2:
		var relax_kc := pass_i == 1
		var stride := 4 if pass_i == 0 else 2
		for W: int in [16]:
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
					# Against either wall, centred, and every `stride` between.
					var lats: Array = [lat_lo, lat_hi - W + 1, (lat_lo + lat_hi - W + 1) / 2]
					for l2 in range(lat_lo + stride, lat_hi - W + 1, stride):
						if not l2 in lats:
							lats.append(l2)
					for l: int in lats:
						for dir: int in [1, -1]:
							var p0 := along_lo if dir > 0 else along_hi
							var span := (along_hi - along_lo + 1) - run
							for off in range(0, span, stride):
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
				var s := _stair_layout(cd, G, U, n, relax_kc)
				if s.is_empty():
					continue
				tried += 1
				var score := _stair_score(s)
				if score < 0.0:
					_why["unreachable"] = _why.get("unreachable", 0) + 1
				if score > best_score:
					best_score = score
					best = s
				if tried >= 96 and best_score > 0.0:
					break
			if best_score > 0.0:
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
func _stair_layout(cd: Dictionary, G: int, U: int, n: int, relax_kc := false) -> Dictionary:
	var main: Rect2i = fl.g.rooms.main
	var W: int = cd.W
	var t: int = cd.t
	var R := U - G
	var treads: Array = []                      # [Rect2i, stand height]
	var arrive: Rect2i
	var foot: Array = []                        # alternative approach points
	if cd.kind == &"straight":
		for k in range(1, n):
			var a0: int = cd.p0 + (cd.dir * (k - 1) * t if cd.dir > 0 else -(k * t - 1))
			treads.append([_rect(cd.ax, a0, cd.l, t, W), G + k * R / n])
		var a_end: int = cd.p0 + (cd.dir * (n - 1) * t if cd.dir > 0 else -((n - 1) * t) - 11)
		arrive = _rect(cd.ax, a_end, cd.l, 12, W)
		var f0: Rect2i = treads[0][0]
		var c0 := f0.get_center()
		var dv := Vector2i(cd.dir, 0) if cd.ax == 0 else Vector2i(0, cd.dir)
		foot = [c0 - dv * 8]      # a 4-deep first tread with a 7-high second behind it is climbed from in front only
	else:
		var m: int = n - 1
		var m1: int = cd.m1
		var north: bool = cd.zw == 0
		var east: bool = cd.xe == 1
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
		_why["foot_out"] = _why.get("foot_out", 0) + 1
		return {}
	# The entry strip directly between foot and treads[0] must be completely open (no open door leaf or chimney!).
	var f0_chk: Rect2i = treads[0][0]
	var c0_chk := f0_chk.get_center()
	var back_chk := Vector2i(signi(foot[0].x - c0_chk.x), signi(foot[0].y - c0_chk.y))
	var lat_chk := Vector2i(absi(back_chk.y), absi(back_chk.x))
	var entry_w := mini(W, 12) / 2
	for ek in range(1, 9):
		for eu in range(-entry_w, entry_w + 1):
			var ep := c0_chk + back_chk * (f0_chk.size.x / 2 * absi(back_chk.x) + f0_chk.size.y / 2 * absi(back_chk.y) + ek) + lat_chk * eu
			if not main.has_point(ep) or not _in(ep) or fl.g.walk[_i(ep)] == 0 or fl.g.occ[_i(ep)] == 1:
				_why["entry_blocked"] = _why.get("entry_blocked", 0) + 1
				return {}
	# Fit: every tread column has floor, is free, and has headroom over the tread once the floor above
	# is cut away there; the arrival is upper floor with headroom; all inside the main range.
	for tr: Array in treads:
		var r: Rect2i = tr[0]
		if not main.encloses(r):
			_why["outside"] = _why.get("outside", 0) + 1
			return {}
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var i := _i(Vector2i(x, z))
				var occ_bad: bool = (fl.g.occ[i] == 1) if relax_kc else (fl.g.occ[i] != 0)
				if fl.g.floor[i] == 0 or occ_bad or fl.g.clear[i] < U - G - 2 or fl.u.occ[i] != 0 or _s(x, U + 4, z):
					_why["ground"] = _why.get("ground", 0) + 1
					return {}
				if (U - int(tr[1])) + int(fl.u.clear[i]) < HEAD:
					_why["headroom"] = _why.get("headroom", 0) + 1
					return {}
	if not Rect2i(fl.u.rooms.up).encloses(arrive):
		_why["arrive_out"] = _why.get("arrive_out", 0) + 1
		return {}
	for z in range(arrive.position.y, arrive.end.y):
		for x in range(arrive.position.x, arrive.end.x):
			var i := _i(Vector2i(x, z))
			if fl.u.floor[i] == 0 or fl.u.occ[i] != 0 or fl.u.clear[i] < HEAD - 2:
				_why["arrive_low"] = _why.get("arrive_low", 0) + 1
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
				if not main.has_point(p) or not _in(p) or fl.g.floor[_i(p)] == 0 or fl.g.occ[_i(p)] == 1:
					continue
				seen_s[p] = true
				screen.append(p)
	var top := arrive.get_center()
	return {kind = cd.kind, W = W, t = cd.t, treads = treads, arrive = arrive, foot = foot, top = top, cells = cells,
			screen = screen}


func _rect(ax: int, a0: int, l: int, run: int, W: int) -> Rect2i:
	return Rect2i(a0, l, run, W) if ax == 0 else Rect2i(l, a0, W, run)


## Higher is better: ground-floor standing area kept (with the foot reachable), upper floor reachable
## from the arrival. -1 = unusable.
func _stair_score(s: Dictionary) -> float:
	var walk: PackedByteArray = fl.g.walk.duplicate()
	for p: Vector2i in s.cells + s.screen:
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
	var main_share := 0.42 if plan.bays_z <= 3 else 0.55
	for k: String in fl.g.rooms:
		if _count(seen, fl.g.rooms[k]) < int(_g0[k] * (main_share if k == "main" else 0.8)):
			return -1.0
	for alts: Array in fl.g.targets:
		var any := false
		for p: Vector2i in alts:
			any = any or _served(seen, p)
		if not any:
			return -1.0
	var g := _count(seen, fl.g.rooms.main)
	var uw: PackedByteArray = fl.u.walk.duplicate()
	var hole_set := {}
	for p: Vector2i in s.cells:
		uw[_i(p)] = 0
		hole_set[p] = true
	var arrive: Rect2i = s.arrive
	for p: Vector2i in hole_set:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := p + d
			if not hole_set.has(q) and not arrive.grow(1).has_point(q) and _in(q):
				uw[_i(q)] = 0
	var save: Vector2i = fl.u.seed
	fl.u.seed = s.top
	var useen := _reach(&"u", uw)
	fl.u.seed = save
	var u := _count(useen, fl.u.rooms.up)
	var up_fa := maxi(0, _floor_area_room(fl.u, "up") - s.cells.size())
	if u < maxi(192, ceili(0.16 * float(up_fa))):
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
	return (g + u * 1.2) * (1.0 + (0.15 if s.t == 5 else 0.0) + (0.1 if s.W >= 12 else 0.0)) / (1.0 + 0.03 * crossed)


func _build_stair(s: Dictionary, G: int, U: int) -> void:
	var holes := {}
	for tr: Array in s.treads:
		var r: Rect2i = tr[0]
		var top: int = tr[1]
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				holes[Vector2i(x, z)] = true
				for y in range(G - 1, top):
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
	# Balustrade on the upper floor round the opening, open where you arrive.
	var arrive: Rect2i = s.arrive
	var rail := {}
	for p: Vector2i in holes:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := p + d
			if holes.has(q) or arrive.grow(1).has_point(q) or not _in(q):
				continue
			if fl.u.floor[_i(q)] == 1 and not _s(q.x, U + 8, q.y):
				rail[q] = true
	for q: Vector2i in rail:
		var post := posmod(q.x + q.y, 3) == 0
		for k in range(0, 15):
			if post or k == 7 or k >= 13:
				vol.set_voxel(q.x, U + k, q.y, c._timber(q.x, U + k, q.y, post))
	for p: Vector2i in s.cells + s.screen:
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
	var rich := wealth == &"wealthy"
	var poor := wealth == &"poor"
	var two := fl.has(&"u") and not stair.is_empty()
	var sleep_f := &"u" if two else &"g"
	var sleep_room := &"up" if two else (&"wing" if fl.g.rooms.has("wing") else &"main")
	var lean_big: bool = fl.g.rooms.has("lean") and fl.g.base.get("lean", 0) >= 400
	var work_room := &"main"
	if role == &"shopkeeper":
		work_room = &"main"
	elif role == &"smith" and fl.g.rooms.has("lean"):
		work_room = &"lean"
	elif lean_big:
		work_room = &"lean"
	elif fl.g.rooms.has("wing") and two:
		work_room = &"wing"
	# Shopfront counter goes right near the front door BEFORE the dining table so shops read as shopfronts.
	if role == &"shopkeeper":
		_work_wall(work_room, 26, 9, 19, _counter, &"counter", _near_door())
	# Hall: a table with seats, near the hearth (in a one-room house the beds claim their walls first).
	if two:
		_table_group(&"g", &"main", rich, poor)
	# Beds: the couple's, then the rest of the household, in the chambers first, then the wing, then the hall.
	var rooms: Array = []
	if two:
		rooms.append([&"u", &"up"])
	if fl.g.rooms.has("wing"):
		rooms.append([&"g", &"wing"])
	rooms.append([&"g", &"main"])
	# Compact 1-storey croft (< 13 m2): reserve a wall table after the first sleeper so a 2nd bed never starves the table.
	var mr_main: Rect2i = fl.g.rooms.main
	var compact_1st := not two and mr_main.size.x * mr_main.size.y < 13 * 256
	var table_placed := two
	# What each sleeper gets, by what the plan has room for (SCALE.md R6): the couple a double, the
	# children bunks (two to a bunk), anyone else a single; where none of those fits, a box bed, lengthwise
	# wall bed, or straw pallet (perpendicular or lengthwise) sleeps the whole household without mutating plan.
	var placed := 0
	var want := household
	while placed < want:
		var rem := want - placed
		var kinds: Array = []
		if placed == 0 and rem >= 2:
			kinds = [&"bed_double", &"bed_double_side", &"bed_box", &"bed_bunk", &"bed", &"bed_side", &"bed_pallet_double", &"bed_pallet_double_side", &"bed_pallet", &"bed_pallet_side"]
		elif rem >= 2:
			kinds = [&"bed_bunk", &"bed_double_side", &"bed", &"bed_side", &"bed_pallet_double", &"bed_pallet_double_side", &"bed_pallet", &"bed_pallet_side"]
		else:
			kinds = [&"bed", &"bed_side", &"bed_pallet", &"bed_pallet_side"]
		var got := &""
		for kind: StringName in kinds:
			if _sleep_piece(kind, rooms, poor, placed):
				got = kind
				break
		if got == &"":
			# Log without mutating frozen plan.interior (determinism contract!).
			notes.append("household bounded: %d of %d sleep here (no room for a bed %d)" % [placed, want, placed + 1])
			break
		placed += 2 if got in [&"bed_double", &"bed_double_side", &"bed_box", &"bed_bunk", &"bed_pallet_double", &"bed_pallet_double_side"] else 1
		if compact_1st and not table_placed and placed >= want:
			if _wall_table_any(&"g", &"main", poor):
				table_placed = true
	if not table_placed:
		if compact_1st:
			table_placed = _wall_table_any(&"g", &"main", poor)
		if not table_placed:
			_table_group(&"g", &"main", rich, poor)
	if not notes.is_empty() and notes[-1] == "table g: no place":
		_table_group(&"g", &"main", rich, true, true)   # a small table for two, then
	# Place the household's trade workstations BEFORE secondary storage so craft/commerce roles always show their tools.
	_workplace(work_room)
	# Storage and washing by the beds.
	_wall(sleep_f, sleep_room, 14, 10, 11, _chest, &"chest", _far_from_door(sleep_f))
	_wall(sleep_f, sleep_room, 8, 8, 14, _nightstand, &"nightstand", _far_from_door(sleep_f))
	if not poor:
		_wall(sleep_f, sleep_room, 13, 8, 20, _washstand, &"washstand", _far_from_door(sleep_f))
	if rich:
		_wall(sleep_f, sleep_room, 20, 11, 37, _wardrobe, &"wardrobe", _far_from_door(sleep_f))
		_wall(sleep_f, sleep_room, 14, 10, 11, _chest, &"chest", _far_from_door(sleep_f))
	if two:
		# Enrich upper chambers with extra lived-in storage/seating (gentle on 1.5st lofts so V6 stays generous).
		_wall(&"u", &"up", 8, 8, 14, _nightstand, &"nightstand", _any())
		_wall(&"u", &"up", 8, 8, 8, _baskets, &"basket", _any())
		if plan.storeys >= 2.0:
			_wall(&"u", &"up", 14, 10, 11, _chest, &"chest", _any())
			if not poor:
				_wall(&"u", &"up", 14, 3, 24, _shelf, &"shelf", _any())
	if not poor:
		_wall(&"g", &"main", 16, 6, 28, _dresser, &"dresser", _near_hearth(false))
	_wall(&"g", &"main", 14, 3, 24, _shelf, &"shelf", _near_hearth(false))
	# Hearthside firewood, stores by the door, a peg rail with cloaks, rugs, lights, herbs drying.
	_wall(&"g", &"main", 10, 6, 9, _woodpile, &"woodpile", _near_hearth(false))
	_wall(&"g", &"main", 11, 11, 12, _barrel, &"barrel", _near_door())
	_wall(&"g", &"main", 14, 3, 25, _pegs, &"pegs", _near_door())
	_rug(&"g", &"main")                      # woven carpet or rag rug
	if two:
		_rug(&"u", &"up")
	# Ensure cross-wings feel genuinely lived-in (never bare stone circulation boxes!): place a rug + low
	# under-window furnishings (h <= 14) when a wing has fewer than 2 pieces.
	if fl.g.rooms.has("wing"):
		var wing_n := 0
		for pc: Dictionary in pieces:
			if pc.room == &"wing":
				wing_n += 1
		if wing_n < 2:
			_wall(&"g", &"wing", 14, 10, 11, _chest, &"chest", _any())
			_wall(&"g", &"wing", 8, 8, 14, _nightstand, &"nightstand", _any())
			_wall(&"g", &"wing", 10, 10, 10, _crate, &"crate", _any())
			_wall(&"g", &"wing", 8, 8, 8, _baskets, &"basket", _any())
			_wall(&"g", &"wing", 4, 4, 7, _stool_wall, &"stool", _any())
		_rug(&"g", &"wing")
	if rich and rng.randf() < 0.7:
		_free_small(&"g", &"main", 20, 16, 6, _cat, &"cat")
	# Low-height lived-in clutter fallback (essential=true keeps >= 24% open floor while guaranteeing V11 >= 6).
	if pieces.size() < 6:
		_wall(&"g", &"main", 8, 8, 8, _baskets, &"basket", _near_door(), true)
	if pieces.size() < 6:
		_wall(&"g", &"main", 12, 8, 9, _sacks, &"sacks", _near_door(), true)
	if pieces.size() < 6:
		_wall(&"g", &"main", 10, 6, 9, _woodpile, &"woodpile", _near_hearth(false), true)
	if pieces.size() < 6:
		_wall(&"g", &"main", 8, 8, 14, _nightstand, &"nightstand", _any(), true)
	if pieces.size() < 6:
		_wall(&"g", &"main", 4, 4, 7, _stool_wall, &"stool", _any(), true)
	if pieces.size() < 6:
		_wall(&"g", &"main", 4, 4, 7, _stool_wall, &"stool", _near_door(), true)
	# A plate shelf high on the hall wall (and a shelf of odds and ends in the chamber): over head
	# height, so it costs no floor (a small cottage keeps its crockery up out of the way).
	_high_shelf(&"g", &"main", _near_hearth(false))
	if two:
		_high_shelf(&"u", &"up", _far_from_door(&"u"))
	else:
		_high_shelf(&"g", &"main", _far_from_door(&"g"))   # and one over the beds in a one-room cottage
	_lights(two)


func _bed_cover(poor: bool) -> StringName:
	if poor:
		return &"plain"
	match plan.culture:
		&"fjordfolk", &"clanfolk", &"steppe_riders":
			return &"fur"
		&"imperial":
			return &"silk"
		&"wellfolk", &"forgefolk":
			return &"plain"
		_:
			return &"patch"


## One sleeping piece of `kind` on the first floor/room in `rooms` that takes it. Notes "<kind> <f> at".
func _sleep_piece(kind: StringName, rooms: Array, poor: bool, placed: int) -> bool:
	var base_cov := _bed_cover(poor)
	for fr: Array in rooms:
		var f: StringName = fr[0]
		var room: StringName = fr[1]
		var score := _far_from_door(f)
		match kind:
			&"bed_double":
				if _wall(f, room, 24, 32, 19, _bed.bind(base_cov, 22), kind, score, true):
					return true
			&"bed_double_side":
				if _wall(f, room, 30, 20, 19, _bed_double_side.bind(base_cov), kind, score, true):
					return true
			&"bed":
				var w := 14 if placed < 3 else 12
				var cover: StringName = base_cov if (poor or rng.randf() < 0.7) else [&"patch", &"plain", &"fur"][rng.randi() % 3]
				if _wall(f, room, w + 2, 30, 19, _bed.bind(cover, w), kind, score, true):
					return true
			&"bed_side":
				if _wall(f, room, 30, 14, 19, _bed_side.bind(base_cov), kind, score, true):
					return true
			&"bed_bunk":
				if _wall(f, room, 16, 31, 38, _bunk, kind, score, true):
					return true
			&"bed_box":
				if _wall(f, room, 20, 31, 30, _box_bed.bind(base_cov), kind, score, true):
					return true
			&"bed_pallet_double":
				if _wall(f, room, 20, 26, 3, _pallet_double.bind(&"plain" if poor else base_cov), kind, score, true):
					return true
			&"bed_pallet_double_side":
				if _wall(f, room, 26, 20, 3, _pallet_double_side.bind(&"plain" if poor else base_cov), kind, score, true):
					return true
			&"bed_pallet":
				if _wall(f, room, 12, 26, 3, _pallet.bind(&"plain" if poor else base_cov), kind, score, true):
					return true
			&"bed_pallet_side":
				if _wall(f, room, 26, 12, 3, _pallet_side.bind(&"plain" if poor else base_cov), kind, score, true):
					return true
	return false


func _work_wall(room: StringName, w: int, dep: int, h: int, draw: Callable, kind: StringName, score: Callable) -> bool:
	if _wall(&"g", room, w, dep, h, draw, kind, score, true):
		return true
	if room != &"wing" and fl.g.rooms.has("wing"):
		if _wall(&"g", &"wing", w, dep, h, draw, kind, score, true):
			return true
	if room != &"main":
		return _wall(&"g", &"main", w, dep, h, draw, kind, score, true)
	return false


func _near_piece(kind: StringName) -> Callable:
	for pc: Dictionary in pieces:
		if pc.kind == kind:
			var pt := Vector2(pc.o.x, pc.o.z)
			return func(_f: StringName, p: Vector2) -> float: return p.distance_to(pt)
	return _any()


func _workplace(room: StringName) -> void:
	match role:
		&"carpenter":
			_work_wall(room, 22, 9, 16, _workbench, &"workbench", _any())
			_work_wall(room, 12, 4, 30, _plank_stack, &"planks", _any())
		&"weaver":
			_work_wall(room, 20, 17, 27, _loom, &"loom", _any())
			_work_wall(room, 8, 8, 8, _baskets, &"basket", _any())
		&"cooper":
			_work_wall(room, 11, 11, 12, _barrel, &"barrel", _any())
			_work_wall(room, 11, 11, 12, _barrel, &"barrel", _any())
			_work_wall(room, 22, 9, 16, _workbench, &"workbench", _any())
		&"baker":
			_work_wall(room, 18, 7, 10, _trough, &"trough", _any())
			_work_wall(room, 12, 8, 9, _sacks, &"flour", _any())
			_work_wall(room, 14, 3, 24, _shelf, &"shelf", _any())
		&"fisher":
			_work_wall(room, 18, 6, 28, _nets, &"nets", _any())
			_work_wall(room, 8, 8, 8, _baskets, &"basket", _any())
		&"smith":                                   # grammar: the smithy-house's forge, anvil, quench & tools grouped together
			_work_wall(room, 18, 12, 16, _forge, &"forge", _any())
			var near_f := _near_piece(&"forge")
			_work_wall(room, 10, 8, 13, _anvil, &"anvil", near_f)
			_work_wall(room, 12, 7, 10, _quench, &"quench", near_f)
			_work_wall(room, 14, 3, 30, _tools, &"tools", near_f)
		&"shopkeeper":                              # grammar: shop counter already placed first; add stock & shelves by door
			var has_counter := pieces.any(func(pc: Dictionary) -> bool: return pc.kind == &"counter")
			if not has_counter:
				_work_wall(room, 26, 9, 19, _counter, &"counter", _near_door())
			_work_wall(room, 14, 3, 24, _shelf, &"shelf", _near_door())
			_work_wall(room, 14, 3, 24, _shelf, &"shelf", _near_door())
			_work_wall(room, 10, 10, 10, _crate, &"crate", _any())
			_work_wall(room, 12, 8, 9, _sacks, &"sacks", _any())
		_:
			_work_wall(room, 14, 3, 30, _tools, &"tools", _any())
			_work_wall(room, 12, 8, 9, _sacks, &"sacks", _any())
			_work_wall(room, 10, 10, 10, _crate, &"crate", _any())


# ---------- placement ----------

## Scores: lower is better. p = the piece's footprint centre.
func _any() -> Callable:
	return func(_f: StringName, _p: Vector2) -> float: return 0.0


func _near_hearth(_far: bool) -> Callable:
	var h: Vector2 = Vector2(host.anchors.hearth[0].x, host.anchors.hearth[0].z) if not host.anchors.hearth.is_empty() else Vector2(fl.g.rooms.main.get_center())
	return func(_f: StringName, p: Vector2) -> float: return p.distance_to(h)


func _far_from_door(f: StringName) -> Callable:
	var s: Vector2 = Vector2(fl[f].seed)
	return func(_f: StringName, p: Vector2) -> float: return -p.distance_to(s)


func _near_door() -> Callable:
	var s: Vector2 = Vector2(fl.g.seed)
	return func(_f: StringName, p: Vector2) -> float: return p.distance_to(s)


## A piece with its back to a wall: w along the wall, dep out of it, h tall. `draw(o, a, d)` gets the
## front-left-bottom corner o (at the floor's stand level), a along the piece, d toward the wall.
func _wall(f: StringName, room: StringName, w: int, dep: int, h: int, draw: Callable, kind: StringName, score: Callable, essential := false) -> bool:
	if not fl.has(f) or not fl[f].rooms.has(room):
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
						if not r.has_point(q) or not _in(q):
							fits = false
							break
						var k := _i(q)
						# Floor with room over it for the piece (not standing height: a bed or a chest
						# goes under the eaves of a loft, where a person cannot stand).
						if F.occ[k] != 0 or F.floor[k] == 0 or F.clear[k] < h + 1:
							fits = false
							break
						# H1 at stair foot (SCALE.md §2): no piece with voxels in [26..29] within disc+12 of a stair foot.
						if f == &"g" and h >= 26 and h <= 31 and not stair.is_empty():
							for fp: Vector2i in stair.get("foot", []):
								if Vector2(q - fp).length() <= 16.5:
									fits = false
									break
							if not fits:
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
						if r.has_point(q) and _in(q) and F.occ[_i(q)] != 1:
							sides.append(q)
				if _in(front) and F.occ[_i(front)] != 1:
					cands.append([score.call(f, centre) + rng.randf() * 4.0, o, a, d, cells, [front] + (sides if not r.has_point(front) else [])])
				elif bed:
					# A bed is got into from either side as well as from its foot. Where the foot point is
					# off the room's floor (verifier F6: in 2024's and 2055's 31-wide wing a 30-long bed's
					# foot point fell past the far wall, so no bed went there and the household was bounded
					# to one sleeper), its sides serve. A spot whose foot point is off the grid or occupied is
					# tried after every other, without a draw from rng, so other houses furnish as before.
					if not sides.is_empty():
						cands.append([1000.0 + score.call(f, centre), o, a, d, cells, sides])
	cands.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var tries := 0
	for cd: Array in cands:
		tries += 1
		if tries > 90:
			break
		var cells: Array = cd[4]
		# A piece no higher than a step is walked over (a rug, a low crate), but nobody walks over a bed:
		# a straw pallet (3 high) laid across the way to 2062's double bed left that bed's use point on it.
		var blocks := h > STEP or String(kind).begins_with("bed")
		if not _ok(f, cells if blocks else [], [cd[5]], essential):
			continue
		var o: Vector2i = cd[1]
		var a: Vector2i = cd[2]
		var d: Vector2i = cd[3]
		var bb := Rect2i(o, Vector2i.ONE)
		for q: Vector2i in cells:
			bb = bb.expand(q)
		var before := _walk_copy(f, bb.grow(3))
		draw.call(Vector3i(o.x, y, o.y), Vector3i(a.x, 0, a.y), Vector3i(d.x, 0, d.y))
		for q: Vector2i in cells:
			_mark(f, q, 1, false)
		_target(f, cd[5], kind)
		_rescan(f, bb.grow(3))
		_overhang(f, bb.grow(3), before, cells, kind)
		notes.append("%s %s at %s" % [kind, f, str(o)])
		pieces.append({kind = kind, f = f, room = room, o = Vector3i(o.x, y, o.y), a = a, d = d, w = w, dep = dep, h = h, wall = true})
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
		if int(before[p]) == 1 and fl[f].walk[_i(p)] == 0 and not own.has(p):
			n += 1
	if n > 0:
		overhangs += n
		notes.append("overhang %s %s: %d columns outside its footprint" % [kind, f, n])


## A free-standing piece (no wall behind it), axis-aligned w x dep.
func _free_small(f: StringName, room: StringName, w: int, dep: int, h: int, draw: Callable, kind: StringName) -> bool:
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
					if F.occ[k] != 0 or F.walk[k] == 0 or F.clear[k] < h + 1:
						fits = false
						break
					cells.append(q)
				if not fits:
					break
			if fits:
				cands.append([rng.randf(), Vector2i(x, z), cells])
	cands.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for cd: Array in cands.slice(0, 20):
		if not _ok(f, cd[2]):
			continue
		var o: Vector2i = cd[1]
		var before := _walk_copy(f, Rect2i(o, Vector2i(w, dep)).grow(3))
		draw.call(Vector3i(o.x, F.y, o.y), w, dep)
		for q: Vector2i in cd[2]:
			_mark(f, q, 1, false)
		_rescan(f, Rect2i(o, Vector2i(w, dep)).grow(3))
		_overhang(f, Rect2i(o, Vector2i(w, dep)).grow(3), before, cd[2], kind)
		notes.append("%s %s at %s" % [kind, f, str(o)])
		pieces.append({kind = kind, f = f, room = room, o = Vector3i(o.x, F.y, o.y), a = Vector2i(1, 0), d = Vector2i(0, 1), w = w, dep = dep, h = h, wall = false})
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
	var hx := Vector2(host.anchors.hearth[0].x, host.anchors.hearth[0].z) if not host.anchors.hearth.is_empty() else Vector2(r.get_center())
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
						if F.occ[k] != 0 or F.walk[k] == 0 or F.clear[k] < 14:
							fits = false
							break
						cells.append(q)
					if not fits:
						break
				if fits:
					var cc := Vector2(x + w * 0.5, z + dep * 0.5)
					best.append([cc.distance_to(hx) * 0.6 + cc.distance_to(Vector2(r.get_center())) * 0.4 + rng.randf() * 3.0, Vector2i(x, z), along_x, cells, w, dep])
	best.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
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
		if not _ok(f, cd[3], [[sides[0], sides[1]]], true):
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
		pieces.append({kind = &"table", f = f, room = room, o = o, a = a2, d = e2, w = len, dep = across, h = 14, wall = false})
		return
	if not small:
		_table_group(f, room, rich, poor, true)   # no room for the household's table: a table for two
		return
	# No room for a free-standing table: a board table against a wall with a bench along its front
	# (a wall table: 14 deep instead of 23, and it may stand under a window).
	if not _wall_table_any(f, room, poor):
		notes.append("table %s: no place" % f)


func _wall_table_any(f: StringName, room: StringName, poor: bool) -> bool:
	for wl: int in [clampi(8 + household * 5, 16, 24), 16, 12]:
		var dep := 14 if wl >= 16 else 12
		if _wall(f, room, wl, dep, 12, _wall_table.bind(wl, poor, dep), &"table", _near_hearth(false), true):
			return true
	return false


## A shelf on the wall over head height (board at +30 = CAP_H + STEP, so a body stepping up under it
## keeps full H1 headroom, and fits plate=44 cottages too!). Costs no floor; V13 checks zero overhang.
func _high_shelf(f: StringName, room: StringName, score: Callable) -> bool:
	if not fl.has(f) or not fl[f].rooms.has(room):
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
					for k in range(28, 36):
						if not _s(b.x + d.x, y + k, b.y + d.y) or _glass[vol.get_voxel(b.x + d.x, y + k, b.y + d.y)] == 1:
							fits = false
							break
					for j in 4:
						var q := b - d * j
						if not _in(q) or F.floor[_i(q)] == 0 or F.clear[_i(q)] < 36:
							fits = false
							break
					if not fits:
						break
				if fits:
					cands.append([score.call(f, Vector2(p0 + a * (w / 2))) + rng.randf() * 4.0, p0, a, d])
	if cands.is_empty():
		return false
	cands.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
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
			_v(o, A, D, i, j, 30, &"dplank", 1 if j == 0 else 2)
		_v(o, A, D, i, 0, 31, &"dtimber", 1)          # a lip along the front
	for i in range(1, w - 1, 3):                        # crocks and jugs, plates leaning on the wall
		var g: StringName = [&"clay", &"clay", &"brass"][posmod(i + p0.y, 3)]
		var hgt := 2 + posmod(i * 7 + p0.x, 3)
		for k in range(31, 31 + hgt):
			_v(o, A, D, i, 2, k, g, 1 if k == 31 else 2)
		for k in range(31, 35):
			_v(o, A, D, i + 1, 3, k, &"clay", 0 if k == 34 else 2)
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
					if F.occ[_i(q)] == 0 and F.walk[_i(q)] == 1:
						free += 1
			if free > bs:
				bs = free
				best = Vector2i(x, z)
	if bs >= 40:
		if plan.culture in [&"imperial", &"wellfolk", &"steppe_riders"]:
			kit.woven_rug(Vector3i(best.x, F.y, best.y), 9, 6)
		else:
			kit.rag_rug(Vector3i(best.x, F.y, best.y), 8, 5)
		notes.append("rug %s at %s" % [f, str(best)])


func _lights(two: bool) -> void:
	var G: int = fl.g.y
	if _table_top.x >= 0:
		if two:
			var deck: int = fl.u.y - 2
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


## Lengthwise double bed laid along a wall (30 wide x 20 deep): sleeps 2 in compact rooms & lofts.
func _bed_double_side(o: Vector3i, a: Vector3i, d: Vector3i, cover: StringName) -> void:
	kit.bed(o + d, d, a, 18, 30, cover, int(o.x * 7 + o.z))


## Lengthwise single bed laid along a wall (30 wide x 14 deep): fits narrow 3-bay rooms and lofts cleanly.
func _bed_side(o: Vector3i, a: Vector3i, d: Vector3i, cover: StringName) -> void:
	kit.bed(o + d, d, a, 12, 30, cover, int(o.x * 7 + o.z))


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


## Lengthwise straw pallet laid along a wall (26 wide x 12 deep).
func _pallet_side(o: Vector3i, a: Vector3i, d: Vector3i, cover: StringName) -> void:
	_pallet(o, d, a, cover)


## Double straw/wool floor mattress for sloped loft eaves & tight crofts (20 x 26, sleeps 2).
func _pallet_double(o: Vector3i, a: Vector3i, d: Vector3i, cover: StringName) -> void:
	for i in 20:
		for j in 26:
			var edge := i == 0 or i == 19 or j == 0 or j == 25
			_v(o, a, d, i, j, 0, &"straw", 1 if edge else 0)
			if j >= 21:
				if i > 0 and i < 19 and i != 9 and i != 10 and j < 25:
					_v(o, a, d, i, j, 1, &"linen", 0 if j == 22 or j == 23 else 1)
			elif not edge or j == 0:
				var patch := posmod(i / 4 + j / 4, 4)
				_v(o, a, d, i, j, 1, &"quilt" if cover == &"patch" and posmod(i, 4) != 0 else &"canvas", patch if cover == &"patch" else 1)


## Lengthwise double floor mattress laid along a wall (26 wide x 20 deep, sleeps 2).
func _pallet_double_side(o: Vector3i, a: Vector3i, d: Vector3i, cover: StringName) -> void:
	_pallet_double(o, d, a, cover)


## Compact bedside table (8 x 8 x 14) with shelf, candle and clay mug: fits under windows and warms bedrooms.
func _nightstand(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 8:
		for j in 8:
			_v(o, a, d, i, j, 9, &"dplank", 1 if (i == 0 or i == 7 or j == 0 or j == 7) else 2)
			_v(o, a, d, i, j, 3, &"dplank", 2)
	for pt: Vector2i in [Vector2i(0, 0), Vector2i(7, 0), Vector2i(0, 7), Vector2i(7, 7)]:
		for k in 9:
			_v(o, a, d, pt.x, pt.y, k, &"dtimber", 1)
	kit.candle(o + a * 3 + d * 4 + Vector3i(0, 10, 0), 3)
	_v(o, a, d, 5, 4, 10, &"clay", 1)
	_v(o, a, d, 5, 4, 11, &"clay", 2)


## Stacked hearth firewood rack (10 x 6 x 9): fits under windows and anchors the hearthside.
func _woodpile(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for k in 8:
		_v(o, a, d, 0, 1, k, &"dtimber", 1)
		_v(o, a, d, 0, 5, k, &"dtimber", 1)
		_v(o, a, d, 9, 1, k, &"dtimber", 1)
		_v(o, a, d, 9, 5, k, &"dtimber", 1)
	for j in range(1, 6):
		_v(o, a, d, 0, j, 0, &"dtimber", 1)
		_v(o, a, d, 9, j, 0, &"dtimber", 1)
	for i in range(1, 9):
		for j in range(1, 6):
			var hgt := 8 if (j >= 2 and j <= 4) else 6
			for k in hgt:
				var end := i == 1 or i == 8
				_v(o, a, d, i, j, k, &"dplank" if end else &"dtimber", (k + j) % 3)


func _stool_wall(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	_stool(o, a, d)


## A wall table: a board table along the wall (6-8 deep, top at 12) and a bench/stools along its front.
func _wall_table(o: Vector3i, a: Vector3i, d: Vector3i, len: int, poor: bool, dep := 14) -> void:
	var tw := dep - 6
	_table(o + d * 6, a, d, len, tw)
	if poor or len < 16:
		for s in range(1, len - 3, 6):
			_stool(o + a * s, a, d)
	else:
		_bench(o + a * 2, a, d, len - 4)
	var top := o + d * (6 + tw / 2) + a * (len / 2) + Vector3i(0, 12, 0)
	kit.candle(top, 3)
	host.put(top.x + a.x * 2, top.y, top.z + a.z * 2, &"clay", 1)
	_table_top = top


## The kit's chest is 14 x 9 with its lock one voxel proud of the front (V13): reserved 14 x 10, drawn one back.
func _chest(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	kit.chest(o + d, a, d, false)


func _washstand(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	kit.washstand(o + a, a, d)


func _wardrobe(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	kit.wardrobe(o + a + d, a, d, false, o.x + o.z)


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
		var prev_j := 3
		for k in range(0, 28 - i):
			var j := clampi(3 - k / 10, 0, 3)
			if j != prev_j:
				_v(o, a, d, i, prev_j, k, &"dplank", i % 3)
				_v(o, a, d, i + 1, prev_j, k, &"dplank", (i + 1) % 3)
			_v(o, a, d, i, j, k, &"dplank", i % 3)
			_v(o, a, d, i + 1, j, k, &"dplank", (i + 1) % 3)
			prev_j = j


func _loom(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	var w := 20
	# The frame stands back against the wall (j 7..16); a bench in front (j 0..3).
	for i: int in [0, w - 1]:
		for j in range(7, 17):
			_v(o, a, d, i, j, 0, &"dtimber", 1)
			_v(o, a, d, i, j, 13, &"dtimber", 2)                  # side warp rail
			_v(o, a, d, i, j, 26, &"dtimber", 2)                  # side top rail
		for k in 27:
			_v(o, a, d, i, 7, k, &"dtimber", 1)
			_v(o, a, d, i, 16, k, &"dtimber", 1)
	for i in w:
		_v(o, a, d, i, 7, 12, &"dtimber", 2)                       # breast beam
		_v(o, a, d, i, 7, 13, &"dtimber", 2)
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
					var ky := 29 - di / 2
					_v(o, a, d, i - di, 1, ky, &"iron", 1)             # scythe blade (curves inward inside w=14)
					if di > 1 and ky < 29 - (di - 1) / 2:
						_v(o, a, d, i - di + 1, 1, ky, &"iron", 1)     # step corner keeps blade 6-connected


## Grammar pieces (smith, shopkeeper). Local frame as _wall: i along a, j toward the wall, k up.
func _forge(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 18:
		for j in 12:
			for k in 10:
				_v(o, a, d, i, j, k, &"cobble" if (i + k) % 5 != 0 else &"mortar")
			var pit := i >= 4 and i <= 13 and j >= 3 and j <= 8
			_v(o, a, d, i, j, 10, &"ember" if pit and (i + j) % 3 != 0 else (&"ash" if pit else &"cobble"), (i * 7 + j) % 2)
		for j in range(9, 12):
			for k in range(11, 16):
				_v(o, a, d, i, j, k, &"cobble")             # the fire-back against the wall
	for i in range(0, 4):
		for j in range(2, 7):
			for k in range(11, 13):
				_v(o, a, d, i, j, k, &"belt", (j + k) % 2)    # the bellows


func _anvil(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in range(2, 8):
		for j in range(1, 7):
			for k in 8:
				_v(o, a, d, i, j, k, &"wood", 1 if (i + j) % 3 else 0)   # the oak stump
	for i in range(1, 9):
		for j in range(2, 6):
			for k in range(8, 12):
				_v(o, a, d, i, j, k, &"iron", 1 if k == 11 else 0)
	for j in range(3, 5):
		_v(o, a, d, 9, j, 11, &"iron", 0)                    # the horn


func _quench(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 12:
		for j in 7:
			for k in 10:
				var e := i == 0 or i == 11 or j == 0 or j == 6
				if k < 3 and (i == 1 or i == 10) and (j == 1 or j == 5):
					_v(o, a, d, i, j, k, &"dtimber", 1)
				elif k >= 3 and (e or k == 3):
					_v(o, a, d, i, j, k, &"dplank", 1)
				elif k == 8 and not e:
					_v(o, a, d, i, j, k, &"bathwater", (i + j) % 2)   # the quench water


func _counter(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 26:
		for j in 9:
			for k in 14:
				var front := j == 0
				var top := k == 13
				var end := i == 0 or i == 25
				if top:
					_v(o, a, d, i, j, k, &"dplank", 1 if (i == 0 or i == 25 or j == 0) else host.line_shade(i, j, j / 3, 0))
				elif front or end:
					_v(o, a, d, i, j, k, &"dplank", 2 if i % 4 == 0 else 1)
	for i in range(3, 23, 5):                                # stock on the counter: jars, a cloth bolt, a scale
		var g: StringName = [&"clay", &"canvas", &"clay", &"rug", &"clay"][(i / 5) % 5]
		for k in range(14, 17 + (i % 3)):
			_v(o, a, d, i, 4, k, g, (i + k) % 2)
			_v(o, a, d, i + 1, 4, k, g, (i + k + 1) % 2)


func _cat(o: Vector3i, w: int, dep: int) -> void:
	kit.cat(o + Vector3i(w / 2, 0, dep / 2), [&"fur", &"ginger"][rng.randi() % 2])
