extends SceneTree
## What Y's test of all bodies (tests/wild/test_place_bodies.gd) does not ask of the wrecks, drowned and hidden places
## (docs/cloud/dg/BODIES_B.md), each on the lands and in the states of its own FACTS, its water where it has some:
##   BB1  three seeds differ in plan and in size
##   BB2  it keeps to its half extents and its height, and is tall and broad enough to be known from 80 m
##   BB3  every voxel is carried: joined by faces to the ground, and where water stands to its bed
##   BB4  a man of the player's size walks from the way in to every hook of its FACTS, up stairs and through holds; nowhere he can come holds him
##   BB7  round every `dig` the ground is bare and level for 0.9 m, in every state: the earth there is the player's spade's
##   BB5  each state is seen, and each thing that befell it (searched, tended, burnt ...); the measure of blood too
##   BB6  on its own lands triangles, palette and time stay in the contract's bounds
##   BB8  the same three as its great moment leaves it (marks `mo_...`, world/wild/moments): the village that has got up, the bed without its ship
##   BBx  planted: each of these checks catches the fault it is there for
## KINDS=a,b picks kinds. Exit code = failures.
## Run: godot --headless --path game --script res://world/pois/bodies/dg/tests/test_dg_bodies_b.gd

const Contract := preload("res://tests/wild/test_place_bodies.gd")
## tall: least and most height (m); hooks: what he must come to on foot; befell: D.used's words that leave a mark;
## states: the first is the plain one; lands: [culture, biome].
const FACTS := {
	"shipwreck": {"tall": [6.5, 11.9], "hooks": ["act:search", "act:view", "act:read", "inside", "dig", "person:salvager"], "states": ["abandoned", "occupied", "ruined"],
		"befell": ["robbed", "tended", "burnt"], "lands": [["hearthfolk", "coastal_cliffs"], ["fenfolk", "salt_marsh"], ["canopy_kin", "archipelago"]]},
	"drowned_village": {"tall": [8.5, 14.4], "hooks": ["act:search", "act:view", "act:read", "inside", "bell", "person:fisher"], "states": ["abandoned", "occupied", "ruined"],
		"befell": ["robbed", "tended", "burnt", "mo_up", "mo_told"], "blood": false, "lands": [["fenfolk", "lakeland"], ["imperial", "river_delta"], ["canopy_kin", "mangrove"], ["hearthfolk", "salt_marsh"]]},
	"bandit_camp": {"tall": [7.0, 13.9], "hooks": ["act:raid", "act:pay", "act:scout", "inside", "person:lookout", "person:leader", "person:outlaw", "beast:horse"], "states": ["occupied", "abandoned", "ruined"],
		"befell": ["cleared", "burnt"], "lands": [["hearthfolk", "mixed_forest"], ["clanfolk", "highland_moor"], ["wellfolk", "redrock_canyon"], ["steppe_riders", "badlands"]]},
	"frozen_ship": {"tall": [5.0, 10.9], "hooks": ["act:search", "act:view", "act:read", "inside", "dig"], "states": ["abandoned", "ruined"],
		"befell": ["robbed", "tended", "burnt", "mo_up", "mo_went", "mo_home", "mo_sit"], "lands": [["fjordfolk", "glacier"], ["fjordfolk", "taiga"], ["steppe_riders", "tundra"]]},
	"stilt_village_ruin": {"tall": [6.0, 11.7], "hooks": ["act:search", "act:view", "act:read", "inside", "person:fisher"], "states": ["abandoned", "occupied", "ruined"],
		"befell": ["robbed", "tended", "burnt"], "blood": false, "lands": [["fenfolk", "fen"], ["canopy_kin", "mangrove"]]},
	"sand_swallowed_caravan": {"tall": [3.0, 8.4], "hooks": ["act:search", "act:view", "act:read", "dig"], "states": ["abandoned", "ruined"],
		"befell": ["robbed", "laid"], "lands": [["wellfolk", "desert_dunes"], ["steppe_riders", "desert_dunes"]]},
	"smugglers_cove": {"tall": [6.0, 13.9], "hooks": ["act:raid", "act:pay", "act:scout", "inside", "mouth", "dig", "person:leader", "person:hand"], "states": ["occupied", "abandoned", "ruined"],
		"befell": ["cleared", "burnt"], "blood": false, "lands": [["fjordfolk", "coastal_cliffs"], ["canopy_kin", "archipelago"], ["fenfolk", "salt_marsh"]]},
	"wreckers_light": {"tall": [3.0, 14.4], "hooks": ["act:raid", "act:pay", "act:scout", "inside", "person:wrecker"], "states": ["occupied", "abandoned", "ruined"],
		"befell": ["cleared", "laid", "burnt"], "lands": [["hearthfolk", "coastal_cliffs"], ["fenfolk", "salt_marsh"]]},
}
const SEEDS: Array[int] = [5, 8, 23]
const CELL := 2            # voxels: a quarter of a metre
const TALL := 14           # voxels a man needs over his feet
const STEP := 4            # voxels he steps up: half a metre
const JUMP := 8            # and jumps, to get out of a place he fell into
const MAX_PALETTE := 96

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(900)])


func _spec(kind: String, sd: int, land := 0, state := "abandoned", befell := "", gore := "low") -> Dictionary:
	var lands: Array = FACTS[kind]["lands"]
	var l: Array = lands[land % lands.size()]
	var marks := {"did": {}}
	match befell:
		"robbed":
			marks["looted"] = true
		"burnt", "":
			pass
		"tended", "laid", "cleared":
			marks[befell] = true
		_:
			marks["did"][befell] = 0
	var spec := PoiBody.spec_of(kind, sd, String(l[1]), String(l[0]), {"state": state, "marks": marks, "gore": gore, "cause": "a fire" if befell == "burnt" else "", "keep_canvas": true, "water": float(water_of(kind).get("level", NAN))})
	spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, _bed.bind(water_of(kind)))
	return spec


static func water_of(kind: String) -> Dictionary:
	return (load(String(PoiBody.row(kind)["script"])) as GDScript).get_script_constant_map().get("WATER", {})


## The ground over the floor at (x, z): dry, or the bed of the water it stands at.
static func _bed(_x: float, z: float, w: Dictionary) -> float:
	if w.is_empty():
		return 0.0
	var t := clampf((float(w["edge"]) - z) / float(w["shelf"]), 0.0, 1.0)
	return -float(w["bed"]) * t * t * (3.0 - 2.0 * t)


func _grow(kind: String, sd: int, land := 0, state := "abandoned", befell := "", gore := "low", visuals := false) -> Dictionary:
	var spec := _spec(kind, sd, land, state, befell, gore)
	var m := PoiBody.make(spec, visuals)
	m["all"] = _all_of(m["canvas"], spec.get("dress_canvas"))
	(m["all"] as PoiCanvas).hooks = (m["canvas"] as PoiCanvas).hooks
	m["fine"] = _carved([m["canvas"], spec.get("dress_canvas")])
	return m


## What is carved and not of voxels (PoiFine: a rower, a shield): each thing with all that it was told, and how often it stands there.
static func _carved(on: Array) -> Dictionary:
	var out := {}
	for c: PoiCanvas in on:
		if c == null or not c.has_meta(PoiGem.META):
			continue
		for gem: Dictionary in c.get_meta(PoiGem.META):
			if String(gem["form"]) != "fine":
				continue
			var more: Dictionary = (gem.get("more", {}) as Dictionary).duplicate()
			more.erase("draw")
			var one := str([gem["what"], (gem["xf"] as Transform3D).origin.snapped(Vector3.ONE * 0.01), more])
			out[one] = int(out.get(one, 0)) + 1
	return out


## How many carved things stand in one of two and not in the other.
static func _carved_apart(a: Dictionary, b: Dictionary) -> int:
	var n := 0
	for one: String in a:
		n += maxi(int(a[one]) - int(b.get(one, 0)), 0)
	for one: String in b:
		n += maxi(int(b[one]) - int(a.get(one, 0)), 0)
	return n


## All that is seen of a body: what one can touch, and what hangs about it as a still part without walls (D.dress).
static func _all_of(c: PoiCanvas, e: PoiCanvas) -> PoiCanvas:
	if e == null:
		return c
	var out := PoiCanvas.new(c.style, Vector2(float(c.sx - PoiCanvas.BORDER * 2 - 8), float(c.sz - PoiCanvas.BORDER * 2 - 8)) * PoiCanvas.S * 0.5, float(c.sy - 4 - c.gy) * PoiCanvas.S, float(c.gy) * PoiCanvas.S, c.seed_v, c.state, c.gore)
	var a := c.vol.get_data()
	var b := e.vol.get_data()
	for row in c.sy * c.sz:
		var at := row * c.sx
		if b.slice(at, at + c.sx).count(0) == c.sx:
			continue
		for i in range(at, at + c.sx):
			if a[i] == 0:
				a[i] = b[i]
	out.vol.set_data(a)
	return out


## The layer one stands on in every cell, from the bed up, with room for a man.
func _floors(c: PoiCanvas, data: PackedByteArray, i: int, k: int, bed: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var lay := c.sx * c.sz
	var at := i + k * c.sx
	var free := 0
	for y in range(c.sy - 1, bed - 1, -1):
		if data[at + y * lay] == 0:
			free += 1
			continue
		if free >= TALL:
			out.append(y + 1)
		free = 0
	if free >= TALL:
		out.append(bed)
	return out


## {seen: cells (Vector3i: cell x, layer, cell z) reached from the way in, held: those with no way back}
func _walk(c: PoiCanvas, land: PackedInt32Array, level := INF) -> Dictionary:
	var data := c.vol.get_data()
	var nx := c.sx / CELL
	var nz := c.sz / CELL
	var floors: Array = []
	floors.resize(nx * nz)
	for q in nz:
		for p in nx:
			floors[p + q * nx] = _floors(c, data, p * CELL, q * CELL, c.gy if land.is_empty() else land[p * CELL + q * CELL * c.sx])
	var face := c.gy if level == INF else c.vy(level)
	var open: Array[Vector3i] = []
	for dx in range(-4, 5):
		open.append(Vector3i(nx / 2 + dx, c.gy, nz - 3))
	var starts := open.duplicate()
	var seen := {}
	var back := {}                      # cell -> cells it can be left from (the ways reversed, a jump allowed)
	var head := 0
	while head < open.size():
		var a := open[head]
		head += 1
		if seen.has(a):
			continue
		seen[a] = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			if absi(d.x) + absi(d.y) == 2 and not _clear(c, data, a, d / 2):
				continue
			var p2 := a.x + d.x
			var q2 := a.z + d.y
			if p2 < 1 or q2 < 1 or p2 >= nx - 1 or q2 >= nz - 1:
				continue
			for y: int in floors[p2 + q2 * nx]:
				# Out of the water he heaves himself from its face, not from its bed.
				if y - maxi(a.y, face if a.y < c.gy and level != INF else 0) > JUMP or a.y - y > 24:
					continue
				var b := Vector3i(p2, y, q2)
				if not _roomy(floors, nx, b):
					continue
				if not back.has(b):
					back[b] = []
				(back[b] as Array).append(a)
				if y - a.y <= STEP and not seen.has(b):
					open.append(b)
	# From the way in backwards over every step one may take: who is not met is held.
	var free := {}
	var todo: Array[Vector3i] = []
	for s: Vector3i in starts:
		todo.append(s)
	head = 0
	while head < todo.size():
		var a2 := todo[head]
		head += 1
		if free.has(a2):
			continue
		free[a2] = true
		for b2: Vector3i in back.get(a2, []):
			if not free.has(b2):
				todo.append(b2)
	var held: Array = []
	for a3: Vector3i in seen:
		if not free.has(a3):
			held.append(a3)
	# Fewer than four cells is no room for his two feet.
	return {"seen": seen, "held": held if held.size() >= 4 else []}


## A stride over a gap: the cell between is open at the height he goes at.
func _clear(c: PoiCanvas, data: PackedByteArray, a: Vector3i, d: Vector2i) -> bool:
	var i := (a.x + d.x) * CELL
	var k := (a.z + d.y) * CELL
	if i < 0 or k < 0 or i >= c.sx or k >= c.sz:
		return false
	for y in range(a.y, mini(a.y + TALL, c.sy)):
		if data[i + c.sx * (k + c.sz * y)] != 0:
			return false
	return true


## He is two cells wide: one of the four squares of two by two that hold this cell lies nearly level.
func _roomy(floors: Array, nx: int, b: Vector3i) -> bool:
	var level := PackedByteArray()
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var good := 0
			for y2: int in floors[b.x + dx + (b.z + dz) * nx]:
				good = maxi(good, int(absi(y2 - b.y) <= STEP))
			level.append(good)
	return bool(level[1] & level[3] & level[0]) or bool(level[1] & level[5] & level[2]) or bool(level[7] & level[3] & level[6]) or bool(level[7] & level[5] & level[8])


## The hooks wanted that nobody can come to within an arm's length (and those missing).
func _out_of_reach(c: PoiCanvas, wants: Array, seen: Dictionary) -> Array:
	var cells := {}
	for a: Vector3i in seen:
		var at := Vector2i(a.x, a.z)
		if not cells.has(at):
			cells[at] = []
		(cells[at] as Array).append(a.y)
	var out: Array = []
	var met := {}
	for h: Dictionary in c.hooks:
		var kind := String(h["kind"])
		if not wants.has(kind):
			continue
		met[kind] = true
		var p: Vector3 = h["pos"]
		var at2 := Vector2i(c.vi(p.x) / CELL, c.vk(p.z) / CELL)
		var near := false
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				for y: int in cells.get(at2 + Vector2i(dx, dz), []):
					near = near or absi(y - c.vy(p.y)) <= 10
		if not near:
			out.append([kind, p.snapped(Vector3.ONE * 0.1)])
	for w: String in wants:
		if not met.has(w):
			out.append([w, "no such hook"])
	return out


## Solid voxels no chain of faces carries down to the ground, or to the bed where water stands: [how many, where one is].
## With `water` (a script's WATER) what dips into it is afloat.
func _hanging(c: PoiCanvas, land: PackedInt32Array, water := {}) -> Array:
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	var met := PackedByteArray()
	met.resize(data.size())
	var q := PackedInt32Array()
	for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
			var col := k * c.sx + i
			var low := c.gy if land.is_empty() else land[col]
			if not water.is_empty() and low < c.gy:
				low = maxi(low, c.vy(float(water["level"])))
			for y in range(1, low + 1):
				var at := y * lay + col
				if data[at] != 0:
					met[at] = 1
					q.append(at)
	var head := 0
	while head < q.size():
		var a := q[head]
		head += 1
		for d: int in [1, -1, c.sx, -c.sx, lay, -lay]:
			var b := a + d
			if b >= 0 and b < data.size() and data[b] != 0 and met[b] == 0:
				met[b] = 1
				q.append(b)
	var solid := data.size() - data.count(0)
	if q.size() == solid:
		return [0, ""]
	for y2 in range(1, c.sy):
		for a2 in range(y2 * lay, (y2 + 1) * lay):
			if data[a2] != 0 and met[a2] == 0:
				return [solid - q.size(), c.at_m(a2 % c.sx, y2, (a2 % lay) / c.sx).snapped(Vector3.ONE * 0.1)]
	return [solid - q.size(), "?"]


## {lo, hi} in metres of all that is solid at ground level and over it; clipped: voxels that lie on the canvas' edge.
func _extent(c: PoiCanvas) -> Dictionary:
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	var lo := Vector3i(c.sx, c.sy, c.sz)
	var hi := Vector3i.ZERO
	var edge := 0
	var b := PoiCanvas.BORDER
	for y in range(c.gy, c.sy):
		if data.slice(y * lay, (y + 1) * lay).count(0) == lay:
			continue
		hi.y = maxi(hi.y, y)
		for k in c.sz:
			var at := y * lay + k * c.sx
			for i in c.sx:
				if data[at + i] == 0:
					continue
				lo.x = mini(lo.x, i)
				hi.x = maxi(hi.x, i)
				lo.z = mini(lo.z, k)
				hi.z = maxi(hi.z, k)
				edge += int(y > c.gy + 8 and (i <= b or k <= b or i >= c.sx - 1 - b or k >= c.sz - 1 - b))
	return {"size": Vector3(float(hi.x - lo.x), float(hi.y - c.gy), float(hi.z - lo.z)) * PoiCanvas.S, "edge": edge}


func _in_bounds(c: PoiCanvas, tall: Array) -> Array:
	var e := _extent(c)
	var out: Array = []
	var s: Vector3 = e["size"]
	if s.y < float(tall[0]) or s.y > float(tall[1]):
		out.append(["height", s.y, tall])
	if maxf(s.x, s.z) < 10.0:
		out.append(["narrow", s])
	if int(e["edge"]) > 0:
		out.append(["cut off at the canvas' edge", e["edge"]])
	return out


func _run() -> void:
	await process_frame
	PoiBody.warm()
	var env := OS.get_environment("KINDS")
	for kind: String in (env.split(",") if env != "" else PackedStringArray(FACTS.keys())):
		var f: Dictionary = FACTS[kind]
		var lands: Array = f["lands"]
		var states: Array = f["states"]
		var level := float(water_of(kind).get("level", INF))
		var plans := {}
		var sizes: Array = []
		var bad := {"BB2": [], "BB3": [], "BB4": [], "BB6": [], "BB7": []}
		var most := [0, 0, 0, 0.0]
		for q in SEEDS.size():
			for land in lands.size():
				var state: String = states[(q + land) % states.size()]
				var m := _grow(kind, SEEDS[q], land, state, "", "low", true)
				var c: PoiCanvas = m["canvas"]
				var who := "%d/%s/%s" % [SEEDS[q], lands[land][1], state]
				if land == 0:
					sizes.append(_extent(m["all"])["size"])
				var b := _in_bounds(m["all"], f["tall"])
				if not b.is_empty():
					bad["BB2"].append([who, b])
				var hang := _hanging(m["all"], m["land"], water_of(kind))
				var solid := c.vol.get_data().size() - c.vol.get_data().count(0)
				if int(hang[0]) > 0 or float(m["floaters"]) > float(solid) * 0.02:
					bad["BB3"].append([who, hang, "swept", m["floaters"]])
				var dug := _not_bare(m["all"], m["land"])
				if dug != "":
					bad["BB7"].append([who, dug])
				var w := _walk(c, m["land"], level)
				var far := _out_of_reach(c, f["hooks"], w["seen"])
				var hh: Array = w["held"]
				if not far.is_empty() or not hh.is_empty():
					bad["BB4"].append([who, far, "held", hh.size(), hh.slice(0, 6).map(func(a: Vector3i) -> Vector3: return c.at_m(a.x * CELL, a.y, a.z * CELL).snapped(Vector3.ONE * 0.1))])
				var near := Contract.tris(m["mesh"])
				var afar := Contract.tris(m["far"])
				for p: Dictionary in m["parts"]:
					near += Contract.tris(p["mesh"])
					afar += Contract.tris(p["far"])
				# The box is shared: what took too long is asked once more, and the shorter time counts.
				for _again in 3:
					if float(m["ms"]) <= Contract.MAX_MS:
						break
					m["ms"] = minf(float(m["ms"]), float(_grow(kind, SEEDS[q], land, state, "", "low", true)["ms"]))
				var got := [near, afar, (m["faces"] as PackedVector3Array).size() / 3, float(m["ms"])]
				for n in 4:
					most[n] = maxf(most[n], got[n])
				if got[0] > Contract.NEAR_TRIS or got[1] > Contract.FAR_TRIS or got[2] > Contract.WALL_TRIS or got[3] > Contract.MAX_MS or c.palette_used() > MAX_PALETTE:
					bad["BB6"].append([who, got, c.palette_used()])
			plans[String(_grow(kind, SEEDS[q])["sdigest"])] = true
		var spread := (sizes[0] as Vector3).distance_to(sizes[1]) > 0.2 and (sizes[1] as Vector3).distance_to(sizes[2]) > 0.2
		_ok("BB1", plans.size() == 3 and spread, "%s: three of a kind differ" % kind, sizes)
		_ok("BB2", bad["BB2"].is_empty(), "%s: in its bounds, and to be seen from afar" % kind, bad["BB2"])
		_ok("BB3", bad["BB3"].is_empty(), "%s: nothing hangs in the air" % kind, bad["BB3"])
		_ok("BB4", bad["BB4"].is_empty(), "%s: he walks to all it offers and out again" % kind, bad["BB4"])
		_ok("BB7", bad["BB7"].is_empty(), "%s: bare ground where one may dig" % kind, bad["BB7"])
		var after: Array = []
		for u: String in (f["befell"] as Array).filter(func(x: String) -> bool: return x.begins_with("mo_")):
			for sd: int in SEEDS:
				var m2 := _grow(kind, sd, 0, states[0], u)
				var hang2 := _hanging(m2["all"], m2["land"], water_of(kind))
				var w2 := _walk(m2["canvas"], m2["land"], level)
				var far2 := _out_of_reach(m2["canvas"], (f["hooks"] as Array).filter(func(x: String) -> bool: return not x.begins_with("person")), w2["seen"])
				if int(hang2[0]) > 0 or not far2.is_empty() or not (w2["held"] as Array).is_empty():
					after.append([sd, u, hang2, far2, (w2["held"] as Array).size()])
		if (f["befell"] as Array).any(func(x: String) -> bool: return x.begins_with("mo_")):
			_ok("BB8", after.is_empty(), "%s: as its moment leaves it nothing hangs, and he comes to all of it" % kind, after)
		var un := _unseen(kind, f)
		_ok("BB5", un.is_empty(), "%s: what befell it is seen" % kind, un)
		_ok("BB6", bad["BB6"].is_empty(), "%s: in its budget (near, far, walls, ms)" % kind, "%s %s" % [most, bad["BB6"]])
	_planted()
	print("DG_BODIES_B: %d failed" % _failed)
	quit(_failed)


## Which states and what of `befell` change nothing one could see.
func _unseen(kind: String, f: Dictionary, more: Array = []) -> Array:
	var out: Array = []
	var digs := {}
	var st0: String = f["states"][0]
	for st: String in f["states"]:
		digs[(_grow(kind, SEEDS[0], 0, st)["all"] as PoiCanvas).voxel_digest()] = true
	if digs.size() < (f["states"] as Array).size():
		out.append("states")
	var before := _grow(kind, SEEDS[0], 0, st0)
	var data: PackedByteArray = (before["all"] as PoiCanvas).vol.get_data()
	for u: String in (f["befell"] as Array) + more:
		var then := _grow(kind, SEEDS[0], 0, st0, u)
		var other: PackedByteArray = (then["all"] as PoiCanvas).vol.get_data()
		var n := 0
		if other != data:
			for a in range(0, mini(data.size(), other.size()), 3):
				n += int(data[a] != other[a])
		# A third of the voxels looked at: forty of them are a chest, a lamp, a grave's flowers.
		# Or six carved things more or fewer, or otherwise: the shields taken from a rail, a cloth over each face.
		var fine := _carved_apart(before["fine"], then["fine"])
		if n < 40 and fine < 6:
			out.append([u, n * 3, fine])
	if bool(f.get("blood", true)):
		var by := {}
		for gore: String in ["off", "low", "full"]:
			var g := _grow(kind, SEEDS[0], 0, "abandoned", "", gore)
			by[[(g["all"] as PoiCanvas).voxel_digest(), hash(g["fine"])]] = true
		if by.size() < 3:
			out.append(["gore", by.size()])
	return out


## "" or what stands within 0.9 m of a `dig`, or that the land is not level there.
func _not_bare(c: PoiCanvas, land: PackedInt32Array) -> String:
	for h: Dictionary in c.hooks:
		if String(h["kind"]) != "dig":
			continue
		var p: Vector3 = h["pos"]
		for dz in range(-7, 8):
			for dx in range(-7, 8):
				if dx * dx + dz * dz > 52:
					continue
				var i := c.vi(p.x) + dx
				var k := c.vk(p.z) + dz
				if c.vol.get_column_top(i, k) >= 0:
					return "something at %.2f, %.2f of the dig" % [dx * PoiCanvas.S, dz * PoiCanvas.S]
				if not land.is_empty() and absi(land[i + k * c.sx] - c.gy) > 1:
					return "a slope at %.2f, %.2f of the dig" % [dx * PoiCanvas.S, dz * PoiCanvas.S]
	return ""


func _empty(c: PoiCanvas) -> void:
	c.vol.fill_box(Vector3i.ZERO, Vector3i(c.sx - 1, c.sy - 1, c.sz - 1), 0)


func _planted() -> void:
	var kind: String = FACTS.keys()[0]
	var f: Dictionary = FACTS[kind]
	var m := _grow(kind, 5)
	var c: PoiCanvas = m["all"]
	c.hooks = (m["canvas"] as PoiCanvas).hooks
	var flat := PackedInt32Array()
	_ok("BBx", int(_hanging(c, m["land"], water_of(kind))[0]) == 0, "planted: before the fault nothing hangs", _hanging(c, m["land"], water_of(kind)))
	c.fill("stone", c.cx, c.sy - 8, c.cz + 60, c.cx + 1, c.sy - 7, c.cz + 61)
	_ok("BBx", int(_hanging(c, m["land"], water_of(kind))[0]) == 8, "planted: a stone in the air is caught", _hanging(c, m["land"], water_of(kind)))
	_ok("BBx", _in_bounds(c, f["tall"]).is_empty() and not _in_bounds(c, [1.0, 2.0]).is_empty(), "planted: too tall is caught", _in_bounds(c, f["tall"]))
	c.fill("stone", 0, c.gy + 12, c.cz, 20, c.gy + 14, c.cz + 3)
	_ok("BBx", not _in_bounds(c, f["tall"]).is_empty(), "planted: what runs over the edge is caught", _in_bounds(c, f["tall"]))
	var lone := PoiCanvas.new(c.style, Vector2(4.0, 4.0), 3.0, 1.0, 1, "abandoned", "low")
	var same := PoiCanvas.new(c.style, Vector2(4.0, 4.0), 3.0, 1.0, 1, "abandoned", "low")
	for one: PoiCanvas in [lone, same]:
		PoiGem.open(one)
		PoiFine.put(one, "rower", Vector3.ZERO, Basis.IDENTITY, {"cloak": "hide", "face": 1})
	var alike := _carved_apart(_carved([lone]), _carved([same]))
	((same.get_meta(PoiGem.META) as Array)[0]["more"] as Dictionary)["face"] = 2
	_ok("BBx", alike == 0 and _carved_apart(_carved([lone]), _carved([same])) == 2 and _carved_apart(_carved([lone]), {}) == 1,
		"planted: the same carved man counts for nothing, one with another face is seen, and one that is gone")
	# On the water: a plank that lies on its face and is held by nothing.
	_empty(c)
	var wet := PackedInt32Array()
	wet.resize(c.sx * c.sz)
	wet.fill(c.gy - 7)
	c.fill("plank", c.cx, c.gy, c.cz, c.cx + 9, c.gy, c.cz + 1)
	_ok("BBx", int(_hanging(c, wet)[0]) == 20 and int(_hanging(c, flat)[0]) == 0, "planted: a plank on the water with no post is caught, on dry ground it lies", _hanging(c, wet))
	# A hook walled in, and a pit nobody climbs out of.
	_empty(c)
	c.hooks.clear()
	c.hook("planted", Vector3.ZERO)
	_ok("BBx", _out_of_reach(c, ["planted"], _walk(c, flat)["seen"]).is_empty(), "planted: an open hook is reached")
	c.hook("dig", Vector3(2.0, 0.0, 2.0))
	var bare := _not_bare(c, flat)
	c.fill("stone", c.vi(2.6), c.gy, c.vk(2.0), c.vi(2.6), c.gy, c.vk(2.0))
	_ok("BBx", bare == "" and _not_bare(c, flat) != "", "planted: a stone on ground to be dug is caught", _not_bare(c, flat))
	_empty(c)
	_ok("BBx", _out_of_reach(c, ["never"], _walk(c, flat)["seen"]).size() == 1, "planted: a hook that is not there is caught")
	c.ring("stone", c.cx, c.cz, 18.0, 14.0, c.gy, c.gy + 20, 4)
	_ok("BBx", _out_of_reach(c, ["planted"], _walk(c, flat)["seen"]).size() == 1, "planted: a hook walled in is caught")
	_empty(c)
	for s in 6:
		c.fill("stone", c.cx - 20, c.gy, c.cz + 60 - s * 4, c.cx + 20, c.gy + s * 3 + 2, c.cz + 63 - s * 4)
	c.ring("stone", c.cx, c.cz + 20, 20.0, 12.0, c.gy, c.gy + 17, 4)
	_ok("BBx", not (_walk(c, flat)["held"] as Array).is_empty(), "planted: a pit that holds him is caught", (_walk(c, flat)["held"] as Array).size())
	_ok("BBx", _unseen(kind, f, ["never_heard_of"]).size() == 1, "planted: a deed that leaves no mark is caught", _unseen(kind, f, ["never_heard_of"]))
