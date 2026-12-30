class_name DungeonSpace
extends RefCounted
## Room to move and fight under the ground (docs/prod/dungeons/SPACE.md). One place for the sizes every dungeon keeps,
## and the check that a built level keeps them. All sizes in voxels, 16 to the metre.
##
## Why these sizes: a body is 9 across (4.5 radius); a two-handed swing reaches 32 to a side; the third-person lens rests
## 4.0 m behind the hero and 2.35 m up (PlayerController.TP_DISTANCE, TP_INITIAL_PITCH), so where he fights there must be
## 64 clear voxels all round the middle, and 44 of height.

const MAIN_W := 48               # a main way (entrance to boss or way down): least clear width, 3.0 m
const MAIN_W_MAX := 72           # and the most, 4.5 m
const MAIN_H := 48               # its least clear height, 3.0 m
const DOOR_W := 32               # a door or gate on a main way, 2.0 m
const DOOR_H := 40               # 2.5 m
const SIDE_W := 36               # a side way, 2.25 m
const SIDE_H := 40
const CRAWL_W := 20              # a tight crawl: rare, deliberate, nobody fights there
const CRAWL_H := 34
const CRAWLS_PER_LEVEL := 1
const FIGHT_R := 64              # a room somebody fights in: a clear disc 8 m across ...
const FIGHT_R_PER_BODY := 3      # ... and this much more radius for every body past the third
const FIGHT_BODIES := 3
const BOSS_R := 96               # the boss's: 12 m across
const BOSS_H := 64                    # and that high at the least (play_space.json boss_h_min, bosses.json arena.boss_h_min_m: 4.0 m)
const CHAMFER_SHORT := 1.061      # the 3-4 chamfer gives a slanting way as much as this too short
const ROOST_R := 208            # a dragon's roost: 26 m across without a pillar, for a beast that turns round in it ...
const ROOST_FLOOR := 272         # ... on 34 m of floor ...
const ROOST_H := 288             # ... under 18 m of air
const ROOST_HIGH := 376          # ... 23.5 m in new journeys, to the foot of the wall: as high as the great body goes when it comes down (LordHalls)
const FIGHT_H := 44              # clear height over the disc: the lens at rest, with its own radius
const LEVEL_XZ := 1212           # the largest level a side (75.75 m); the smallest is about 480
const LEVEL_Y := 128

const STEP := 5                  # a rise this small is floor, not an obstacle


## The clear radius a room needs for `bodies` foes (0: nobody fights there).
static func need_radius(bodies: int, boss: bool) -> int:
	if bodies <= 0 and not boss:
		return 0
	if boss:
		return BOSS_R
	return FIGHT_R + maxi(0, bodies - FIGHT_BODIES) * FIGHT_R_PER_BODY


## Bodies planned per room of `level`: {room id: {n (the most the pack may field), boss}}.
static func fought_rooms(plan: Dictionary, level: int) -> Dictionary:
	var out := {}
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if int(pk.get("level", -1)) != level:
			continue
		var rid := String(pk.get("room", ""))
		var was: Dictionary = out.get(rid, {n = 0, boss = false})
		var esc: Array = pk.get("escort", [0, 0])
		was.n = int(was.n) + int((pk.get("count", [1, 1]) as Array)[1]) + int(esc[1])
		was.boss = bool(was.boss) or String(pk.get("role", "")) == "boss"
		var lr: Dictionary = (((plan.levels as Array)[level] as Dictionary).get("rooms", {}) as Dictionary).get(rid, {})
		if (lr.get("tags", []) as Array).has("roost"):
			was["roost"] = true
		out[rid] = was
	return out


## The check of one built level. {ok, violations, rooms {id: {need, clear, bodies, at}}, ways {id: {need, w, h}}, crawls}.
## `clear` is the radius of the largest disc of open floor in the room: floor within STEP of the room's own, FIGHT_H of
## air over it. `w` is the least clear width met along the way, `h` the least clear height.
static func check(built: Dictionary, plan: Dictionary, level: int) -> Dictionary:
	var vol: VoxelVolume = built.volume
	var size: Vector3i = vol.get_size()
	var d := open_data(built)
	var sol := solid_ids(built.pal)
	var haz := sol.duplicate()                       # floor, but no one stands on it: open lava
	for id: Variant in SiteDungeonBuilder.hazard_ids(built.pal):
		haz[int(id)] = 0
	var L: Dictionary = plan.levels[level]
	var v: Array[String] = []
	var rooms := {}
	var fought := fought_rooms(plan, level)
	var ids := fought.keys()
	ids.sort()
	for rid: String in ids:
		if not (L.rooms as Dictionary).has(rid):
			continue
		var f: Dictionary = fought[rid]
		var need := ROOST_R if bool(f.get("roost", false)) else need_radius(int(f.n), bool(f.boss))
		var got := clear_disc(d, sol, size, L.rooms[rid], haz)
		rooms[rid] = {need = need, clear = int(got.r), bodies = int(f.n), boss = bool(f.boss), at = got.at, why = got.why}
		if int(got.r) < need:
			v.append("FIGHT_ROOM_TIGHT:%s:%d<%d" % [rid, int(got.r), need])
	var ways := {}
	var crawls := 0
	for e: Dictionary in L.edges:
		if String(e.kind) == "crawl" or int(e.w) <= CRAWL_W:      # (a crawl may be a hidden one)
			crawls += 1
			for rid: String in [String(e.a), String(e.b)]:
				if String(L.rooms[rid].role) == "boss":
					v.append("CRAWL_TO_BOSS:%s" % String(e.id))
			continue
		var main := bool(e.get("main", false))
		var got := way_clear(d, sol, size, e)
		var nw := MAIN_W if main else SIDE_W
		var nh := MAIN_H if main else SIDE_H
		ways[String(e.id)] = {main = main, need = nw, w = int(got.w), h = int(got.h), at = got.at, hit = got.hit, kind = String(e.kind)}
		if int(got.w) < nw:
			v.append("WAY_NARROW:%s:%d<%d@%s" % [String(e.id), int(got.w), nw, got.at])
		if int(got.h) < nh:
			v.append("WAY_LOW:%s:%d<%d@%s" % [String(e.id), int(got.h), nh, got.at_h])
	if crawls > CRAWLS_PER_LEVEL:
		v.append("TOO_MANY_CRAWLS:%d" % crawls)
	return {ok = v.is_empty(), violations = v, rooms = rooms, ways = ways, crawls = crawls}


## The level's voxels as they are, but closed doors, gates and secret walls
## open, for the room behind them is what is measured.
static func open_data(built: Dictionary) -> PackedByteArray:
	var vol: VoxelVolume = built.volume
	var size := vol.get_size()
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var d := vol.get_data()
	for b: Dictionary in built.get("blockers", []):
		var lo: Vector3i = ((b.lo as Vector3i) - o).clamp(Vector3i.ZERO, size)
		var hi: Vector3i = ((b.hi as Vector3i) - o).clamp(Vector3i.ZERO, size)
		for y in range(lo.y, hi.y):
			for z in range(lo.z, hi.z):
				for x in range(lo.x, hi.x):
					d[x + size.x * (z + size.z * y)] = 0
	return d


## Per palette id: 1 when a body cannot stand in it.
static func solid_ids(pal: VoxelPalette) -> PackedByteArray:
	var sol := PackedByteArray()
	sol.resize(256)
	var e: Array = pal.get("_entries")
	for i in range(1, mini(256, e.size())):
		sol[i] = 1 if float(e[i][1]) <= 0.0 else 0
	return sol


## The largest disc of open floor in room `r`: {r (voxels), at (Vector2i)}. Read on every second column. Two passes of a
## 3-4 chamfer tell where it may be: that measure is up to 6 % off (short on the slant, so a round hall of 26 m read as
## 24.6), and the true distance is taken at every place that could still be the best.
static func clear_disc(d: PackedByteArray, sol: PackedByteArray, size: Vector3i, r: Dictionary, haz := PackedByteArray(), head := FIGHT_H) -> Dictionary:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy := int(r.floor_y)
	var nx := maxi(1, (hi.x - lo.x) / 2)
	var nz := maxi(1, (hi.z - lo.z) / 2)
	var lay := size.x * size.z
	var why := {hole = 0, low = 0, thing = 0}        # what closes the middle of the room: no floor, a low roof, a thing on the floor
	var mid := Vector2i((lo.x + hi.x) / 2, (lo.z + hi.z) / 2)
	var dist := PackedInt32Array()
	dist.resize((nx + 2) * (nz + 2))
	var sx := nx + 2
	for j in nz:
		for i in nx:
			var col := (lo.x + i * 2) + size.x * (lo.z + j * 2)
			var open := true
			# the floor: solid somewhere within STEP of the room's own
			var ground := false
			for y in range(maxi(1, fy - STEP), fy + STEP):
				if sol[d[col + lay * y]] != 0:
					ground = haz.is_empty() or haz[d[col + lay * y]] != 0
			var at_y := 0
			if not ground:
				open = false
			else:
				for y in range(fy + STEP, mini(fy + head, size.y), 3):
					if sol[d[col + lay * y]] != 0:
						open = false
						at_y = y
						break
			dist[(i + 1) + sx * (j + 1)] = 1 << 20 if open else 0
			if not open and Vector2i(lo.x + i * 2, lo.z + j * 2).distance_squared_to(mid) < FIGHT_R * FIGHT_R:
				why["hole" if not ground else ("low" if at_y > fy + 28 else "thing")] += 1
	for j in range(1, nz + 1):
		for i in range(1, nx + 1):
			var k := i + sx * j
			if dist[k] > 0:
				dist[k] = mini(dist[k], mini(mini(dist[k - 1], dist[k - sx]) + 3, mini(dist[k - sx - 1], dist[k - sx + 1]) + 4))
	var most := 0
	var at := Vector2i(lo.x, lo.z)
	for j in range(nz, 0, -1):
		for i in range(nx, 0, -1):
			var k := i + sx * j
			if dist[k] > 0:
				dist[k] = mini(dist[k], mini(mini(dist[k + 1], dist[k + sx]) + 3, mini(dist[k + sx + 1], dist[k + sx - 1]) + 4))
				most = maxi(most, dist[k])
	if most == 0:
		return {r = 0, at = at, why = why}
	# down every column the way to its nearest thing in the way; the nearest of all is then found along one row
	var down := PackedInt32Array()
	down.resize(dist.size())
	for i in range(1, nx + 1):
		var run := 0
		for j in range(1, nz + 2):
			run = 0 if dist[i + sx * j] == 0 else run + 1
			down[i + sx * j] = run
		run = 0
		for j in range(nz, 0, -1):
			run = 0 if dist[i + sx * j] == 0 else run + 1
			down[i + sx * j] = mini(down[i + sx * j], run)
	var best := 0                              # squared, in steps of two voxels
	for pass_n in 2:                           # the likeliest places first: they rule most of the others out
		for j in range(1, nz + 1):
			for i in range(1, nx + 1):
				var c := dist[i + sx * j]
				if (c * 20 >= most * 19) != (pass_n == 0) or float(c) * CHAMFER_SHORT <= 3.0 * sqrt(float(best)):
					continue
				var d2 := 1 << 30
				var dx := 0
				while dx * dx < d2 and dx <= nx + 1:
					for ii: int in ([i - dx, i + dx] if dx > 0 else [i]):
						if ii >= 0 and ii <= nx + 1:
							var g := down[ii + sx * j]
							d2 = mini(d2, dx * dx + g * g)
					dx += 1
					if d2 <= best:
						break
				if d2 > best:
					best = d2
					at = Vector2i(lo.x + (i - 1) * 2, lo.z + (j - 1) * 2)
	return {r = int(2.0 * sqrt(float(best))), at = at, why = why}


## The least clear width and height along a way: {w, h, at, at_h}. Across the path at every fourth voxel: from the middle
## out to the first thing standing in it between STEP and a man's height over the floor there.
static func way_clear(d: PackedByteArray, sol: PackedByteArray, size: Vector3i, e: Dictionary) -> Dictionary:
	var lay := size.x * size.z
	var half := int(e.w) / 2 + 8
	var out := {w = 1 << 20, h = 1 << 20, at = Vector3i.ZERO, at_h = Vector3i.ZERO, hit = Vector3i.ZERO}
	var pts: Array = e.path
	for k in range(1, pts.size()):
		var p0: Vector3i = pts[k - 1]
		var p1: Vector3i = pts[k]
		var run := absi(p1.x - p0.x) + absi(p1.z - p0.z)
		if run == 0:
			continue
		var dir := Vector3i(signi(p1.x - p0.x), 0, signi(p1.z - p0.z))
		var side := Vector3i(absi(dir.z), 0, absi(dir.x))
		var stair := p0.y != p1.y
		for s in range(2, run - 1, 4):
			var c := p0 + dir * s
			c.y = p0.y + int(floor(float(p1.y - p0.y) * float(s) / float(run)))
			# a dip, a deck or a stair: the floor in the middle here, looked for from above it
			var top := c.y + 12
			while top > 1 and sol[d[c.x + size.x * c.z + lay * top]] == 0 and top > c.y - 24:
				top -= 1
			if sol[d[c.x + size.x * c.z + lay * top]] != 0 and top >= c.y - 24:
				c.y = top + 1
			var lead := STEP + (4 if stair else 0)
			var w := 0
			var first := Vector3i.ZERO
			for sg: int in [1, -1]:
				for a in range(0 if sg > 0 else 1, half + 1):
					var q := c + side * (a * sg)
					var hit := false
					for y in range(q.y + lead, q.y + 30, 3):
						if q.x < 0 or q.z < 0 or q.x >= size.x or q.z >= size.z or y >= size.y or sol[d[q.x + size.x * q.z + lay * y]] != 0:
							hit = true
							if first == Vector3i.ZERO:
								first = Vector3i(q.x, y, q.z)
							break
					if hit:
						break
					w += 1
			if w < int(out.w):
				out.w = w
				out.at = c
				out.hit = first
			var h := 0
			while c.y + h < size.y and sol[d[c.x + size.x * c.z + lay * (c.y + h)]] == 0:
				h += 1
			if h < int(out.h):
				out.h = h
				out.at_h = c
	return out
