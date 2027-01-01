extends SceneTree
## The turf beside the home valley's falls where it runs out at the bare rock (GroundCarpet._lips), seed 1: in the same slope as the grown
## rock, or level with the wet blocks of the cliff before it.
##   FR1 stones, fern and hanging turf lie along that line: few metres of it are bare. It asks for the share of the line and for things to the
##       metre, not for a number of places: how long the line is depends on the cliff (-- old: counts it on the cliff in blocks)
##   FR2 a journey begun before ground 4 has the carpet it had: nothing there
##   FR3 they stand on the ground of the rim, none in the air and none buried
##   FR4 the still water above the falls ends at the ground's own line: no wet cell lies beside a dry one whose ground is under the water.
##       Where bare rock is its bank, and no shore's skin, it goes on to where the ground as drawn rises out of it (it ended in steps there).
##       Planted: the water cut three metres from the river's bank line, whatever the ground does there
##   FR6 who swims, wades or steps there is told the water that is drawn (ValleyWorld.query_water_y), and none where none is drawn.
##       Planted: water told only to the river's line, and only to a metre within it; a level 0.2 m too high
##   FR5 where the beds go into the ground at the cliff's foot something has fallen (FallsRock._rubble): two thirds of that seam has a stone
##       within 0.8 m, every stone lies on the ground, none stands in the sheet's way. Planted: every eighth stone only; all of them a metre up
##   FR7 the cliff's foot is rock down into the pool: no gravel and no silt lies on it out of the water. Planted: the ground as it was
##   FR8 the rock does not stand out of the falls' sheet in teeth at the foot of its drops. Planted: the sheet as it ran at its right side
##   FR9 on the shelf before the pool there is turf, and grass and plants stand on it. Planted: all of it rock, as it was; turf that the
##       falls' pads keep bare
##   FR10 no cell of the pool's bank stands as a step over its neighbour, its sides raw earth. Planted: the bank as the pads cut it
##       And the pool runs on to where that bank rises out of it. Planted: to the last square whose step lies under it
##   FR11 the falls' sheet is drawn from the river down to the pool, so nothing behind a lip lies over the water before it. Planted: by columns
## What the row was before (until 30 December): more than 60 places where turf lies LEVEL with wet rock, three quarters of them dressed, and in
## FR2 more than 30 things new in ground 4. Its numbers: the cliff in blocks 113 places, 113 dressed, 74 new things (green); the grown rock
## 0 places, 0 things (red), for there turf and rock lie in one slope and no such place is left. So the line is now every border between turf
## and bare rock, and the cliff in blocks must pass the new row as well (-- old).
## Planted in FR1: nothing laid; every second thing taken away; the things of one half of the line taken away. All three must be red.
## Planted in FR1 before: the same rim measured with nothing laid. In FR3: the same things a metre higher.
## godot --headless --path game --script res://world/nature/tests/test_falls_rim.gd

const Lib := preload("res://tests/saves/home_land_lib.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const G := preload("res://world/nature/ground_carpet.gd")
const Rock := preload("res://world/nature/falls_rock.gd")
const FALLS := Rect2(-116, -192, 68, 34)
const FROM := 16                       # floats to a plant
const PER_M := 2.0
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += int(not c)


func _initialize() -> void:
	_run.call_deferred()


## The places (m) along the line between sloping turf and the wet rock level with it.
func _line(f: VoxelTerrainField) -> PackedVector3Array:
	var out := PackedVector3Array()
	for jz in range(int(FALLS.position.y * 4.0), int(FALLS.end.y * 4.0)):
		for ix in range(int(FALLS.position.x * 4.0), int(FALLS.end.x * 4.0)):
			var ci := int(floor((ix * 0.25 + 0.1 - f.x0) * 4.0))
			var cj := int(floor((jz * 0.25 + 0.1 - f.z0) * 4.0))
			if not G._slopes(f, ci, cj) or not G.habitat(f.cell_m(ci, cj) >> 2, 99.0) in ["open", "lush", "dry", "verge", "forest"]:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if G.turf_ends(f, ci, cj, d):
					out.append(Vector3(f.x0 + (float(ci) + 0.5 + 0.5 * d.x) * 0.25, f.bend_at(float(ci) + 0.5 + 0.5 * d.x, float(cj) + 0.5 + 0.5 * d.y) * 0.25, f.z0 + (float(cj) + 0.5 + 0.5 * d.y) * 0.25))
					continue
				if G._slopes(f, ci + d.x, cj + d.y) or f.cell_m(ci + d.x, cj + d.y) >> 2 != F.Mat.WET:
					continue
				var e := f.bend_at(float(ci) + 0.5 + 0.5 * d.x, float(cj) + 0.5 + 0.5 * d.y)
				if int(round(e - float(G._stands(f, ci + d.x, cj + d.y)))) < 1:
					out.append(Vector3(f.x0 + (float(ci) + 0.5 + 0.5 * d.x) * 0.25, e * 0.25, f.z0 + (float(cj) + 0.5 + 0.5 * d.y) * 0.25))
	return out


## What `_lips` lays there.
func _laid(f: VoxelTerrainField) -> PackedVector3Array:
	var cp := G.new()
	var got := {}
	for cz in range(int(floorf(FALLS.position.y / G.CELL)), int(ceilf(FALLS.end.y / G.CELL))):
		for cx in range(int(floorf(FALLS.position.x / G.CELL)), int(ceilf(FALLS.end.x / G.CELL))):
			cp._lips(got, Vector2i(cx, cz), f, [], [], [], null, true)
	cp.free()
	var out := PackedVector3Array()
	for kind: String in got:
		var a: PackedFloat32Array = got[kind]
		for k in range(0, a.size(), FROM):
			out.append(Vector3(a[k + 3], a[k + 7], a[k + 11]))
	return out


func _near(line: PackedVector3Array, things: PackedVector3Array) -> int:
	var n := 0
	for p in line:
		for q in things:
			if Vector2(p.x - q.x, p.z - q.z).length() < 0.6:
				n += 1
				break
	return n


## Three quarters of the line and more have something over them, and two things and more lie to its metre (a place of it is a quarter).
func _dressed(line: PackedVector3Array, things: PackedVector3Array) -> bool:
	return _near(line, things) * 4 > line.size() * 3 and _per_m(line, things) > PER_M


## Things that lie by the line, to its metre.
func _per_m(line: PackedVector3Array, things: PackedVector3Array) -> float:
	return float(_near(things, line)) / maxf(0.25 * float(line.size()), 0.25)


func _share(line: PackedVector3Array, things: PackedVector3Array) -> float:
	return float(_near(line, things)) / maxf(float(line.size()), 1.0)


const STILL := Rect2(-112, -212, 60, 38)

## The water of a cell of half a metre above the falls: the country's river (RegionWater.reach_top) or the valley's own, or -1000.
## `by_steps`: as it was before the lip's cure, only where a step of the ground lies a hand under it (VoxelOverworld.runs_out left out).
func _wet(lv: LivingValley, f: VoxelTerrainField, li: int, lj: int, by_steps := false) -> float:
	var w: float = lv.world.overworld._water_top(li, lj)
	var rg: RegionPager = lv.world.region
	if w < -999.0 and is_instance_valid(rg) and not rg.design.bel_reach.is_empty():
		w = RegionPager.Water.reach_top(rg.design, f, li, lj)
	if by_steps and w > -999.0:
		var lo := 1 << 30
		for k in 4:
			lo = mini(lo, f.cell_h(li * 2 + (k & 1), lj * 2 + (k >> 1)))
		if float(lo) * 0.25 >= w - 0.1:
			return -1000.0
	return w


## Places where that water ends though the ground beside it lies under its level. The
## falls' own edge is none: there the sheet goes on (VoxelOverworld._falls_task).
func _open_ends(lv: LivingValley, f: VoxelTerrainField, by_steps := false) -> PackedVector3Array:
	var out := PackedVector3Array()
	var li0 := int(floor((STILL.position.x - f.x0) * 2.0))
	var lj0 := int(floor((STILL.position.y - f.z0) * 2.0))
	for lj in range(lj0, lj0 + int(STILL.size.y * 2.0)):
		for li in range(li0, li0 + int(STILL.size.x * 2.0)):
			var x := f.x0 + (float(li) + 0.5) * 0.5
			var z := f.z0 + (float(lj) + 0.5) * 0.5
			var w := _wet(lv, f, li, lj, by_steps)
			if w < -999.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + 0.5 * d.x
				var nz := z + 0.5 * d.y
				if nz > VoxelOverworld.FALLS_TOP_Z - 2.2:
					continue
				if _wet(lv, f, li + d.x, lj + d.y, by_steps) > -999.0:
					continue
				var lo := 1 << 30
				for k in 4:
					lo = mini(lo, f.cell_h((li + d.x) * 2 + (k & 1), (lj + d.y) * 2 + (k >> 1)))
				# Under the shore's skin a hand of water more or less is not seen; beside bare rock the drawn ground must come out of it.
				var there := w                   # (down the rapid the next cell's own level may lie lower)
				var rg: RegionPager = lv.world.region
				if nz < VoxelOverworld.UPPER_FOOT_Z and is_instance_valid(rg) and rg.design.bel_reach_level(nx, nz) > -999.0:
					there = minf(w, RegionPager.Water.level(rg.design, nx, nz, rg.design.bel_reach_level(nx, nz)))      # (as it is drawn: it bends down to the lip)
				var under := float(lo) * 0.25 - there + 0.1
				if VoxelOverworld.cliff_bare(f, nx, nz):
					under = minf(under, VoxelOverworld.drawn_low(f, li + d.x, lj + d.y) - there + 0.02)
				if under < 0.0:
					out.append(Vector3(nx, snappedf(under, 0.01), nz))
					if not by_steps:
						print("FAIL-LIST open end: water %.2f at (%.2f, %.2f), beside it %s ground %.2f, level there %.2f, drawn %.2f, river %.2f, bare %s, wet there %.2f" % [w, x, z, Vector2(nx, nz), float(lo) * 0.25, there,
							VoxelOverworld.drawn_low(f, li + d.x, lj + d.y), f.river_edge_at(nx, nz), VoxelOverworld.cliff_bare(f, nx, nz), _wet(lv, f, li + d.x, lj + d.y)])
	return out


## Places a quarter of a metre apart where the world's word on that water is not what is drawn over the ground. `cut`: the world tells of none so far from the river's line.
func _told_wrong(lv: LivingValley, f: VoxelTerrainField, cut: float, lift := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for j in range(0, int((-176.3 - STILL.position.y) * 4.0)):
		for i in int(STILL.size.x * 4.0):
			var x := STILL.position.x + (float(i) + 0.5) * 0.25
			var z := STILL.position.y + (float(j) + 0.5) * 0.25
			var w := _wet(lv, f, floori((x - f.x0) * 2.0), floori((z - f.z0) * 2.0))
			var under := w - f.surface_at(x, z) if w > -999.0 else -1.0
			var says := lv.world.query_water_y(Vector3(x, 10.0, z))
			if f.river_edge_at(x, z) > cut:
				says = -INF
			says += lift
			var over := is_finite(says) and says > f.surface_at(x, z)      # (a level under the ground wets nobody: every asker holds it against his foot)
			if w > -999.0 and absf(under) < 0.12 and (not over or absf(says - w) <= 0.15):
				continue                             # a wet sole more or less, this side of the ground or that
			if over != (under > 0.0) or over and absf(says - w) > 0.15:
				out.append(Vector2(x, z))
	return out


## A map of the still water for the eye, asked with -- map: ground under the water's level in quarters, `.` wet, `#` ground above it.
func _map(lv: LivingValley, f: VoxelTerrainField) -> void:
	var rows := PackedStringArray()
	for lj in range(int((-190.0 - f.z0) * 2.0), int((-172.0 - f.z0) * 2.0)):
		var row := ""
		for li in range(int((-100.0 - f.x0) * 2.0), int((-58.0 - f.x0) * 2.0)):
			var lo := 1 << 30
			for k in 4:
				lo = mini(lo, f.cell_h(li * 2 + (k & 1), lj * 2 + (k >> 1)))
			var under := int(floor((VoxelOverworld.UPPER_WATER_Y - 0.1 - float(lo) * 0.25) * 4.0))
			row += "." if _wet(lv, f, li, lj) > -999.0 else ("#" if under < 0 else str(mini(under, 9)))
		rows.append("%.2f %s" % [f.z0 + (float(lj) + 0.5) * 0.5, row])
	for k in range(0, rows.size(), 6):
		print("FAIL-LIST ", " / ".join(rows.slice(k, k + 6)))      # (few lines: the cloud hands back the first dozen)


## [share of the seam with a stone near it, stones off the ground, stones under the sheet]
func _fallen(nodes: PackedFloat32Array, tops: PackedFloat32Array, stones: Array, lift: float) -> Array:
	var w := int(Rock.GRID.size.x / Rock.CELL)
	var seam := 0
	var near := 0
	for j in range(24, int(Rock.GRID.size.y / Rock.CELL) - 3):
		for i in range(3, w - 3):
			var x := Rock.GRID.position.x + (float(i) + 0.5) * Rock.CELL
			var z := Rock.GRID.position.y + (float(j) + 0.5) * Rock.CELL
			var away := absf(x + 84.75) - 7.25
			var y := Rock._at(nodes, x, z)
			if away < 0.8 or away > Rock.GROWS_M or y < -1.3 or tops[j * w + i] - y > 0.05 or absf(Rock._at(nodes, x + 0.3, z) - Rock._at(nodes, x - 0.3, z)) > 0.75 \
					or absf(Rock._at(nodes, x, z + 0.3) - Rock._at(nodes, x, z - 0.3)) > 0.75:
				continue
			if maxf(maxf(tops[j * w + i + 1], tops[j * w + i - 1]), maxf(tops[(j + 1) * w + i], tops[(j - 1) * w + i])) - y < 0.05:
				continue
			seam += 1
			for st: Array in stones:
				if Vector2((st[0] as Vector3).x - x, (st[0] as Vector3).z - z).length() < 0.8:
					near += 1
					break
	var off := 0
	var wet := 0
	for st: Array in stones:
		var p: Vector3 = st[0]
		off += int(absf(p.y + lift - Rock._at(nodes, p.x, p.z)) > 0.25)
		wet += int(absf(p.x + 84.75) < 7.25)
	return [float(near) / maxf(float(seam), 1.0), off, wet, seam]


## Triangles of a layer that begin more than a metre behind the foremost drawn before them (each row wavers by less).
static func _back(ix: PackedInt32Array, at: PackedVector3Array) -> int:
	var n := 0
	var front := -INF
	for t in range(0, ix.size(), 3):
		n += int(at[ix[t]].z < front - 1.0)
		front = maxf(front, at[ix[t]].z)
	return n


## Squares of half a metre by the pool that are told dry though their ground, as drawn, lies under its water and water stands beside them.
static func _short_water(o: VoxelOverworld, f: VoxelTerrainField) -> Array:
	var out: Array = []
	for lj in range(int((-165.0 - f.z0) * 2.0), int((-150.0 - f.z0) * 2.0)):
		for li in range(int((-104.0 - f.x0) * 2.0), int((-64.0 - f.x0) * 2.0)):
			if not f.shelf_grows(f.x0 + (li + 0.5) * 0.5, f.z0 + (lj + 0.5) * 0.5) or o._water_top(li, lj) > -999.0 or VoxelOverworld.drawn_low(f, li, lj) > f.water_level - 0.05:
				continue
			for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if absf(o._water_top(li + n.x, lj + n.y) - f.water_level) < 0.01:
					out.append(Vector2(f.x0 + (li + 0.5) * 0.5, f.z0 + (lj + 0.5) * 0.5))
					break
	return out


## The cells of the pool's bank, a metre and a half over and under the water, that keep their own level beside a lower one.
static func _stairs(f: VoxelTerrainField) -> Array:
	var out: Array = []
	for cj in range(int((-165.0 - f.z0) * F.INV_CELL), int((-150.0 - f.z0) * F.INV_CELL)):
		for ci in range(int((-104.0 - f.x0) * F.INV_CELL), int((-64.0 - f.x0) * F.INV_CELL)):
			if f.cell_r(ci, cj) != F.LIES_STEPPED:
				continue
			var h := f.cell_h(ci, cj) * F.CELL
			if absf(h - f.water_level) > 1.5 or f.road_edge_at(f.x0 + (ci + 0.5) * F.CELL, f.z0 + (cj + 0.5) * F.CELL) < 0.9:
				continue
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if f.cell_h(ci + o.x, cj + o.y) * F.CELL < h - 0.2:
					out.append(Vector3(f.x0 + (ci + 0.5) * F.CELL, snappedf(h - f.water_level, 0.01), f.z0 + (cj + 0.5) * F.CELL))
					break
	return out


## Places of the sheet (m), out of its thinning edges, where the ground stands over it and is no wall of the channel.
func _teeth(o: VoxelOverworld, f: VoxelTerrainField) -> PackedVector3Array:
	var made: Array = [null]
	o._falls_task(made)
	var v: PackedVector3Array = made[0][Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = made[0][Mesh.ARRAY_COLOR]
	var out := PackedVector3Array()
	for k in v.size():
		var p := v[k]
		if c[k].a > 0.5 or c[k].b < 0.3 or p.x > VoxelOverworld.FALLS_X1 or p.z < VoxelOverworld.FALLS_TOP_Z:
			continue
		var over := f.surface_at(p.x, p.z) - p.y
		if over > 0.1 and over < 3.0:
			out.append(Vector3(p.x, snappedf(over, 0.01), p.z))
	return out


## [cells that bear turf, all cells] of the shelf before the pool, out of the water: of those that were bare rock in `bald`.
func _on_shelf(f: VoxelTerrainField, bald: VoxelTerrainField) -> Array:
	var green := 0
	var all := 0
	var turf := ["open", "lush", "dry", "verge", "forest"]
	for j in 44:
		for i in 192:
			var x := ValleyLandscapeBuilder.WATERFALL_CENTER.x - 23.9 + float(i) * 0.25
			var z := ValleyLandscapeBuilder.FALLS_POOL_Z + 2.1 + float(j) * 0.25
			if z > -148.1 or f.surface_at(x, z) < f.water_level + 0.3:
				continue
			var ci := int(floor((x - f.x0) * 4.0))
			var cj := int(floor((z - f.z0) * 4.0))
			if G.habitat(bald.cell_m(ci, cj) >> 2, 99.0) in turf:
				continue
			all += 1
			green += int(G.habitat(f.cell_m(ci, cj) >> 2, 99.0) in turf)
	return [green, all]


## The grass and plants the carpet sets where that shelf was bare rock.
func _grow_on_shelf(lv: LivingValley, f: VoxelTerrainField, bald: VoxelTerrainField) -> int:
	var cp := G.new()
	cp.setup(lv.world.overworld, lv.world.region, lv.world.region.seed_val, "", 1.0)
	var n := 0
	for ring: String in ["near", "mid"]:
		for cz in range(-21, -18):
			for cx in range(-14, -7):
				var got := cp.cell_plants(ring, Vector2i(cx, cz), f, true, 1.0)
				for kind: String in got:
					if kind.begins_with("fly_") or kind == G.SHAFT:
						continue
					var a: PackedFloat32Array = got[kind]
					for k in range(0, a.size(), FROM):
						n += int(F._pool_shore(a[k + 3], a[k + 11]) and a[k + 7] > f.water_level + 0.3 and bald.mat_at(a[k + 3], a[k + 11]) in [F.Mat.ROCK, F.Mat.WET, F.Mat.MOSS, F.Mat.SCREE])
	cp._exit_tree()                            # (never in the tree: its workers are waited for)
	cp.free()
	return n


func _loose(f: VoxelTerrainField) -> int:
	var n := 0
	for j in 24:
		for i in 220:
			var x := ValleyLandscapeBuilder.WATERFALL_CENTER.x - 27.4 + float(i) * 0.25
			var z := ValleyLandscapeBuilder.FALLS_POOL_Z - 4.875 + float(j) * 0.25
			var m := f.cell_m(int(floor((x - f.x0) * 4.0)), int(floor((z - f.z0) * 4.0))) >> 2
			n += int(m in F.LOOSE and f.surface_at(x, z) > f.water_level + 0.1)
	return n


func _run() -> void:
	var dir := OS.get_user_data_dir().path_join("falls_rim")
	DirAccess.make_dir_recursive_absolute(dir)
	F.grown_cliff = not OS.get_cmdline_user_args().has("old")
	var lv: LivingValley = await Lib.open(self, dir, {"seed": 1})
	var f: VoxelTerrainField = lv.world.landscape.voxel_field
	var line := _line(f)
	var things := _laid(f)
	var dressed := _near(line, things)
	var second := PackedVector3Array()
	for k in range(0, things.size(), 2):
		second.append(things[k])
	var xs: Array = []
	for p in line:
		xs.append(p.x)
	xs.sort()
	var one_side := PackedVector3Array()
	for q in things:
		if not xs.is_empty() and q.x < float(xs[int(xs.size() * 0.5)]):
			one_side.append(q)
	print("     the line %d places; share dressed and things to the metre: as laid %.2f %.2f, every second %.2f %.2f, one half %.2f %.2f" % [line.size(),
			_share(line, things), _per_m(line, things), _share(line, second), _per_m(line, second), _share(line, one_side), _per_m(line, one_side)])
	_ok(f.land_rev >= F.SPRAY_REV and not line.is_empty() and _dressed(line, things), "FR1 %d of %d places on the line between turf and bare rock have something over them, %.1f things to the metre" % [dressed, line.size(), _per_m(line, things)])
	_ok(not _dressed(line, PackedVector3Array()) and not _dressed(line, second) and not _dressed(line, one_side), "FR1 planted: nothing laid, every second thing, one half of the line: each is told")
	var loose := _loose(f)
	F.rock_foot = false
	var was := ValleyLandscapeBuilder.new()
	was.prepare(1)
	var loose_was := _loose(was.voxel_field)
	F.rock_foot = true
	F.green_shelf = false
	var bald := ValleyLandscapeBuilder.new()
	bald.prepare(1)
	var shelf := _on_shelf(f, bald.voxel_field)
	var shelf_was := _on_shelf(bald.voxel_field, bald.voxel_field)
	var kept := _grow_on_shelf(lv, f, bald.voxel_field)          # (turf, but the pads keep it bare)
	F.green_shelf = true
	var grow := _grow_on_shelf(lv, f, bald.voxel_field)
	_ok(grow > 500 and kept * 3 < grow, "FR9 %d plants and tufts on it; planted, kept bare by the falls' pads as it was: %d" % [grow, kept])
	_ok(shelf[0] * 4 > shelf[1] and shelf[0] * 10 < shelf[1] * 9 and shelf_was[0] * 4 < shelf[1], "FR9 turf on %d of the %d cells of the shelf before the pool that were bare rock; planted, as it was: %d" % [shelf[0], shelf[1], shelf_was[0]])
	F.soft_pads = false
	var hard := ValleyLandscapeBuilder.new()
	hard.prepare(1)
	var stairs_was := _stairs(hard.voxel_field)
	var short_was := _short_water(lv.world.overworld, f)
	F.soft_pads = true
	var short := _short_water(lv.world.overworld, f)
	_ok(short.is_empty() and short_was.size() > 5, "FR10 at %d places the pool ends before its bank rises out of it %s; planted, by the steps, as it was: %d %s" % [short.size(), short.slice(0, 12), short_was.size(), short_was.slice(0, 12)])
	var stairs := _stairs(f)
	_ok(stairs.is_empty() and stairs_was.size() > 20, "FR10 %d cells of the pool's bank stand as steps with sides of raw earth %s; planted, as it was: %d %s" % [stairs.size(), stairs.slice(0, 12), stairs_was.size(), stairs_was.slice(0, 12)])
	var sheet: Array = [[]]
	lv.world.overworld._falls_task(sheet)
	var ix: PackedInt32Array = sheet[0][Mesh.ARRAY_INDEX]
	var at: PackedVector3Array = sheet[0][Mesh.ARRAY_VERTEX]
	var columns := PackedInt32Array()            # as it was: the same triangles sorted by column
	var tri := range(0, ix.size() / 2, 3)
	tri.sort_custom(func(a: int, b: int) -> bool: return at[ix[a]].x < at[ix[b]].x or (at[ix[a]].x == at[ix[b]].x and a < b))
	for t: int in tri:
		columns.append_array(ix.slice(t, t + 3))
	_ok(ix.size() > 600 and _back(ix.slice(0, ix.size() / 2), at) == 0 and _back(columns, at) > 20, "FR11 the sheet is drawn from the back to the front: %d of %d triangles lie behind what was drawn before them; planted, column by column: %d" % [_back(ix.slice(0, ix.size() / 2), at), ix.size() / 6, _back(columns, at)])
	var teeth := _teeth(lv.world.overworld, f)
	VoxelOverworld.sheet_rides = false
	var teeth_was := _teeth(lv.world.overworld, f)
	VoxelOverworld.sheet_rides = true
	_ok(teeth.is_empty() and teeth_was.size() > 4, "FR8 at %d places the rock stands out of the sheet %s; planted, as it ran: %d %s" % [teeth.size(), teeth.slice(0, 12), teeth_was.size(), teeth_was.slice(0, 12)])
	_ok(loose == 0 and loose_was > 20, "FR7 %d places of gravel or silt on the cliff's foot over the water; planted, as it was: %d" % [loose, loose_was])
	var rev := f.land_rev
	f.land_rev = 3
	var old := _laid(f)
	f.land_rev = rev
	var on_line := 0
	var off := 0
	var up := 0
	for q in things:
		if old.has(q):
			continue
		on_line += 1
		var y := f.surface_at(q.x, q.z)
		off += int(absf(q.y - y) > 0.3)
		up += int(absf(q.y + 1.0 - y) > 0.3)
	_ok(things.size() - on_line == old.size() and on_line > 30, "FR2 ground 3 keeps its %d things and has none of the %d new ones" % [old.size(), on_line])
	_ok(off == 0 and up == on_line, "FR3 %d of the new ones off the ground; planted, a metre higher: %d" % [off, up])
	var ends := _open_ends(lv, f)
	var cut := _open_ends(lv, f, true)
	_ok(ends.is_empty(), "FR4 the still water ends in the air at %d places %s" % [ends.size(), str(ends.slice(0, 12))])
	_ok(cut.size() > 8, "FR4 planted, the water by the steps of the ground, as it was: %d places" % cut.size())
	var wrong := _told_wrong(lv, f, 1.0e6)
	var wrong_cut := _told_wrong(lv, f, 0.0)
	var wrong_up := _told_wrong(lv, f, 1.0e6, 0.2)
	_ok(wrong.is_empty(), "FR6 at %d places the world tells another water than is drawn %s" % [wrong.size(), str(Array(wrong.slice(0, 4)).map(func(p: Vector2) -> Array: return [p, _wet(lv, f, floori((p.x - f.x0) * 2.0), floori((p.y - f.z0) * 2.0)), lv.world.query_water_y(Vector3(p.x, 10.0, p.y)), f.surface_at(p.x, p.y)]))])
	# (Planted at a metre and a half until 30 December: past that the water is no more than a wet sole now, which nobody has to be told.)
	var wrong_in := _told_wrong(lv, f, -1.0)
	_ok(wrong_cut.size() > 0 and wrong_in.size() > 8, "FR6 planted, told only so far as the river's line: %d places; as a metre within it: %d" % [wrong_cut.size(), wrong_in.size()])
	_ok(wrong_up.size() > 8, "FR6 planted, told 0.2 m too high: %d places" % wrong_up.size())
	if not ends.is_empty() or OS.get_cmdline_user_args().has("map"):
		_map(lv, f)
	var nodes := f.collision_heights()
	var got: Dictionary = Rock.build(nodes)
	var stones: Array = got["rubble"]
	var tops := Rock._tops(nodes, got["beds"])
	var laid := _fallen(nodes, tops, stones, 0.0)
	_ok(float(laid[0]) > 0.66 and laid[1] == 0 and laid[2] == 0, "FR5 %d stones: %.2f of the %d cells of the seam have one near, %d off the ground, %d under the sheet" % [stones.size(), laid[0], laid[3], laid[1], laid[2]])
	var eighth: Array = []
	for k in range(0, stones.size(), 8):
		eighth.append(stones[k])
	var thin := float(_fallen(nodes, tops, eighth, 0.0)[0])
	var up_1 := int(_fallen(nodes, tops, stones, 1.0)[1])
	_ok(thin < 0.66 and up_1 == stones.size(), "FR5 planted: every eighth stone (%.2f of the seam), and all a metre up (%d of %d off the ground): each is told; as laid %.2f" % [thin, up_1, stones.size(), laid[0]])
	await Lib.close(self, lv)
	print("test_falls_rim: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
