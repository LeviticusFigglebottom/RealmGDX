class_name PoiBody
extends RefCounted
## The bodies of the 88 kinds of place (data/biomes/_pois.json): the contract every lane builds its kinds to
## (docs/cloud/PLACE_BODIES.md on claude/cloud-hub; docs/cloud/y/BODIES.md). A kind is one script and one row:
##   game/world/pois/bodies/<lane>/<kind>.gd      static func draw(c: PoiCanvas, spec: Dictionary) -> void
##                                                static func parts(spec) -> Array            (optional: what moves)
##                                                static func draw_part(id, c, spec) -> void  (with parts)
##                                                static func node_part(id, spec) -> Node3D   (a part with "node": true: no voxels)
##                                                static func skin(spec, visuals) -> Dictionary  (finer than voxels: {mesh, far, faces,
##                                                fine: true} in place of the canvas's, which then only says where things are)
##   data/surfacing/bodies/<lane>.json            {"kinds": {"<kind>": {row}}}
## `make` grows one on any thread, from its spec alone: the same spec gives the same body. `site` finds how it lies on a
## place's ground. PoiBodyStand sets it down in the world.

const Sod := preload("res://world/pois/bodies/poi_sod.gd")
const Crag := preload("res://world/pois/bodies/poi_crag.gd")
const Water := preload("res://world/pois/bodies/poi_water.gd")
const Roof := preload("res://world/pois/bodies/poi_roof.gd")
const Gem := preload("res://world/pois/bodies/poi_gem.gd")
const Finds := preload("res://world/pois/bodies/poi_finds.gd")
const RockBody := preload("res://world/nature/rock_body.gd")
const DIR := "surfacing/bodies/"
const LANES: Array[String] = ["y", "sk", "w", "ct", "dg", "db", "cr", "u", "we"]
const S := PoiCanvas.S
const FAR := 4                           # a far cell is this many voxels (0.5 m)
const SHUT_NEAR := 60000                 # triangles from which on sides nobody can see are looked for and left out
const SHUT_FAR := 6000
const SHUT_WALLS := 10000
const FAR_MANY := 8000                  # triangles of the far mesh: more, and its stuffs lose their shades
const RELIEF := 17                       # the ground under a body is read at so many points a side (row `relief`: more, for what lies flat on it)
const BANK_M := 6.0                       # an earth bank from a level floor down to the land reaches at the most this far out
const RELIEF_PAST_M := 6.0               # ... this far past its half extents
const WORN := 0.62                       # ... from this much on the turf before a place is trodden through
const ASTRIDE_M := 17.5                  # Belorgard's toll: so far from the middle of its body the gate stands, across the road before the bridge that is there
const FRONT := 8.0                       # two metres of fall under a level floor; turned away, twice that (3.0 left the cave of seed 2 with its back to the road). What is not clear stays barred
const TINT := 5                          # points a side the land's own colour is asked at (row `tint`)
const DEEP_MIN_M := 1.0                  # foundations go this far under the floor (worldgen: a plot's edge may fall by as much)
const DEEP_MAX_M := 6.0
const DID_DAYS := 8                      # what was done here is seen for so many days
const EARTH: Array[String] = ["ground", "soil", "path", "sand", "ash", "char", "snow", "moss", "stain", "accent"]      # what lies on the ground
const SHIFTS := 8
const DOWN_M := 3.0                      # as far as the land before its front may lie under its floor (oracle's cave, seed 5: 5 m, and a wall at the bank's end)
const FALL_M := 4.5                      # a level body asks for evener ground than this, if there is any near (CT: 27 of 108 real places lay on more than 3.5)
const OPEN_FALL_M := 3.6                 # ... and an open one, per ten metres of its half (hillfort, seed 5: 8.5 m under 32 m, and nobody got in)
const UP_M := 2.5                        # ... or over it
const SHIFT_M := 6.0
const FRAY := 7                          # a ground patch frays out over so many voxels
const CROSSINGS: Array[String] = ["bridge", "channel"]      # these stand only where worldgen laid them, with a bank at either end
const LAYS: Array[String] = ["level", "open"]
const MOTIONS: Array[String] = ["still", "wind", "turn", "sway", "bob", "toll", "gate", "flow"]
const WHENS: Array[String] = ["always", "day", "night", "work"]

static var _rows: Dictionary = {}
static var _lock := Mutex.new()


# ------------------------------------------------------------------ the kinds

## Every kind with a body: kind -> its row, with "lane" and "script" filled in.
static func rows() -> Dictionary:
	_lock.lock()
	if _rows.is_empty():
		var all := {}
		for lane in LANES:
			var ks: Dictionary = PoiStyle._json(DIR + lane + ".json").get("kinds", {})
			for k: String in ks:
				var r: Dictionary = (ks[k] as Dictionary).duplicate(true)
				r["lane"] = lane
				if not r.has("script"):
					r["script"] = "res://world/pois/bodies/%s/%s.gd" % [lane, k]
				all[k] = r
		_rows = all
	var out := _rows
	_lock.unlock()
	return out


static func has_body(kind: String) -> bool:
	return rows().has(kind)


## Does this place (a row of a plan) have one? An old place of a journey from before there were bodies may have none (ValleyPlaces.leave_bare).
static func stands(r: Dictionary) -> bool:
	return has_body(String(r["poi"])) and not bool(r.get("bare", false))


static func row(kind: String) -> Dictionary:
	return rows().get(kind, {})


static func half_of(kind: String) -> Vector2:
	return _v2(row(kind).get("half", [6.0, 6.0]))


## Where one stands to use it, from its middle (metres; +Z is its front).
static func spot_of(kind: String) -> Vector2:
	return _v2(row(kind).get("spot", [0.0, half_of(kind).y - 1.0]))


## Does this body hold the mouth of the dungeon below it (row `mouth`: where one stands before it, metres from its middle, x 0; its
## hook `mouth` is there in every seed)? Then the region sets this body at the dungeon's place, and no entrance piece (RegionSites).
static func holds_mouth(kind: String) -> bool:
	return row(kind).has("mouth")


static func mouth_of(kind: String) -> Vector2:
	return _v2(row(kind).get("mouth", [0.0, half_of(kind).y]))


## How far off it is made out, and how high it stands.
static func seen_m(kind: String) -> float:
	return float(row(kind).get("seen", 90.0))


## ... and how far off it counts as found (row `found`): nearer than it is seen.
static func found_m(kind: String) -> float:
	return float(row(kind).get("found", minf(seen_m(kind) * 0.5, 160.0)))


static func tall_m(kind: String) -> float:
	return float(row(kind).get("height", 6.0))


static func _v2(a: Variant) -> Vector2:
	return Vector2(float(a[0]), float(a[1])) if a is Array and (a as Array).size() == 2 else Vector2(6, 6)


## Main thread, once, before a worker asks: the scripts are loaded and the rows read.
static func warm() -> void:
	for k: String in rows():
		load(String(row(k)["script"]))


## Which of the row's `bands` (hours of a day, [[6, 7], [18, 19]]) it is, -1 none: what is there only then asks spec.band.
static func band_at(kind: String, hour: float) -> int:
	var bs: Array = row(kind).get("bands", [])
	for i in bs.size():
		var a := float(bs[i][0])
		var b := float(bs[i][1])
		if (hour >= a and hour < b) if a <= b else (hour >= a or hour < b):
			return i
	return -1


## The ground a body holds in the world, as the design's sites tell theirs: {keep_rects: [Rect2] (along the axes, all of it), keep_clear:
## [Vector3 (x, z, radius)]: along a turned body, its spot, and the points of its way}. Nothing grows and nothing else is set down there.
static func keep_of(kind: String, lie: Dictionary, at: Vector2, way := PackedVector2Array()) -> Dictionary:
	var half := half_of(kind)
	var mid: Vector2 = lie["mid"]
	var yaw := float(lie["yaw"])
	var ax := absf(cos(yaw)) * half.x + absf(sin(yaw)) * half.y
	var az := absf(sin(yaw)) * half.x + absf(cos(yaw)) * half.y
	var clear: Array[Vector3] = []
	var r := minf(half.x, half.y)
	var n := maxi(int(ceil((maxf(half.x, half.y) - r) / maxf(r * 0.5, 0.5))) + 1, 1)      # a circle every half radius: the ends of a wide body are held too
	for i in n:
		var u := float(i) / float(maxi(n - 1, 1)) * 2.0 - 1.0 if n > 1 else 0.0
		var q := mid + turn(Vector2(u * (half.x - r), 0.0) if half.x > half.y else Vector2(0.0, u * (half.y - r)), yaw)
		clear.append(Vector3(q.x, q.y, r + 1.0))
	var c := r * 0.35                                        # ... and its four corners, which no round ground within it reaches
	for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var q := mid + turn(s * (half - Vector2(c, c)), yaw)
		clear.append(Vector3(q.x, q.y, c * 1.42 + 0.5))
	clear.append(Vector3(at.x, at.y, 2.5))
	for w in way:
		clear.append(Vector3(w.x, w.y, 2.0))
	return {"keep_rects": [Rect2(mid - Vector2(ax, az), Vector2(ax, az) * 2.0)], "keep_clear": clear}


# ------------------------------------------------------------------ how it lies on the ground

## How a body lies when its visitor's spot is `at` (x, z) on ground `t` (WildPlaces.Terrain): the sixteen ways it can face are
## tried, and the best is the one with the evenest ground under it, off roads, water and houses, its front to the road.
## {mid: Vector2, yaw, y (its floor), fall (highest less lowest ground under it), clear: is nothing in its way}.
## A row that worldgen laid (`planned`) is taken as it is.
static func site(t: WildPlaces.Terrain, kind: String, r: Dictionary) -> Dictionary:
	var at3: Vector3 = r["pos"]
	var at := Vector2(at3.x, at3.z)
	var half := half_of(kind)
	var gr := planned(r)
	if not gr.is_empty():
		return {"mid": gr["pos"], "yaw": float(gr["yaw"]), "y": float(gr["y"]), "fall": 0.0, "clear": true}
	var spot := spot_of(kind)
	var open := String(row(kind).get("lay", "level")) == "open"
	var lay: Variant = r.get("lay")                              # written down with its place (ValleyPlaces): it lies so for good, its floor on the ground as it is
	if lay is Dictionary and ((lay as Dictionary)["at"] as Vector3).is_equal_approx(at3):
		var on: Vector2 = lay["mid"]
		var hs2 := PackedFloat32Array()
		for j2 in 5:
			for i2 in 5:
				var q2 := on + turn(Vector2((float(i2) * 0.5 - 1.0) * half.x, (float(j2) * 0.5 - 1.0) * half.y), float(lay["yaw"]))
				hs2.append(t.height(q2.x, q2.y))
		return {"mid": on, "yaw": float(lay["yaw"]), "y": t.height(on.x, on.y) if open else floor_of(hs2), "fall": float(lay["fall"]), "clear": bool(lay["clear"])}
	var road := t.road_way(at)
	var best := {}
	var best_s := INF
	var road_at := t.road_edge(at.x, at.y)
	var grid := PackedVector2Array()                             # five by five points of its ground, and the foot of his way in
	for j in 5:
		for i in 5:
			grid.append(Vector2((float(i) * 0.5 - 1.0) * half.x, (float(j) * 0.5 - 1.0) * half.y))
	grid.append(Vector2(spot.x, half.y + BANK_M - 1.0))
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	xs.resize(grid.size())
	zs.resize(grid.size())
	for k in 16 * (1 + SHIFTS):                                  # no way it can face is clear: a few steps aside, still within its call
		if k == 16 and bool(best["clear"]):
			break
		var yaw := TAU * float(k % 16) / 16.0
		var mid := at - turn(spot, yaw)
		if k >= 16:
			mid += Vector2.from_angle(TAU * float(k / 16 - 1) / float(SHIFTS)) * SHIFT_M
		var lo := INF
		var hi := -INF
		var s := 0.0
		var clear := true
		var hs := PackedFloat32Array()
		for i in grid.size():
			var q := mid + turn(grid[i], yaw)
			xs[i] = q.x
			zs[i] = q.y
		var ys := t.grounds(xs, zs)
		for i in 25:
			lo = minf(lo, ys[i])
			hi = maxf(hi, ys[i])
			hs.append(ys[i])
		var by_road := clampf(t.road_edge(mid.x, mid.y) - road_at, -6.0, 6.0) * 0.15
		var by_hill := 0.0
		if bool(row(kind).get("in_hill", false)):                # what comes out of the land has its back to the higher ground
			var up := 0.0
			for i in 5:
				up += (hs[i] - hs[20 + i]) / 5.0
			by_hill = 1.5 * clampf(up, -2.5, 2.5)
		# What stands in its way only counts against it: a way that is behind already is not asked for that, the dearest question.
		if (hi - lo) * (1.0 if open else 4.0) + (3.0 if k >= 16 else 0.0) - by_road - by_hill > best_s + 0.001:
			continue
		var way := crossed(t, mid, half, yaw)                    # a road, water, a house
		if way > 0:
			s += 40.0 * float(way)
			clear = false
		if t.taken(mid, half, yaw):                             # a hamlet's plots, a set piece, a mouth
			s += 400.0
			clear = false
		if not open:                                             # his way in: the bank comes down BANK_M wide and no steeper than a man walks
			var down := floor_of(hs) - ys[25]
			if down > DOWN_M or down < -UP_M or hi - lo > FALL_M:
				s += 60.0 + 20.0 * absf(down)
				clear = false
		elif hi - lo > OPEN_FALL_M * maxf(half.x, half.y) / 10.0:
			s += 60.0                                            # too steep to walk up into, though it lies as the land lies
			clear = false
		s += (hi - lo) * (1.0 if open else 4.0)
		s -= by_hill
		s += 3.0 if k >= 16 else 0.0
		s -= by_road                                             # its back is to the wild
		s += FRONT * (1.0 - turn(Vector2(0.0, 1.0), yaw).dot(road)) if road != Vector2.ZERO else 0.0      # ... and whoever comes from the road sees its face, however far off it lies
		if s < best_s - 0.0001:
			best_s = s
			best = {"mid": mid, "yaw": yaw, "y": t.height(mid.x, mid.y) if open else floor_of(hs), "fall": hi - lo, "clear": clear}
	return best


## Whether a body of `kind` finds clear ground from the spot `at`: `site`'s own "clear", for whoever asks nothing else. A clear way always
## stands before one that is not (its fall and its steps aside weigh less than one thing in the way), so the first clear one is the
## answer, and a way is given up at the first thing that stands in it.
static func has_room(t: WildPlaces.Terrain, kind: String, at: Vector2) -> bool:
	var half := half_of(kind)
	var spot := spot_of(kind)
	var open := String(row(kind).get("lay", "level")) == "open"
	var most := OPEN_FALL_M * maxf(half.x, half.y) / 10.0 if open else FALL_M
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	xs.resize(26)
	zs.resize(26)
	for k in 16 * (1 + SHIFTS):
		var yaw := TAU * float(k % 16) / 16.0
		var mid := at - turn(spot, yaw)
		if k >= 16:
			mid += Vector2.from_angle(TAU * float(k / 16 - 1) / float(SHIFTS)) * SHIFT_M
		for i in 26:
			var g := Vector2((float(i % 5) * 0.5 - 1.0) * half.x, (float(i / 5) * 0.5 - 1.0) * half.y) if i < 25 else Vector2(spot.x, half.y + BANK_M - 1.0)
			var q := mid + turn(g, yaw)
			xs[i] = q.x
			zs[i] = q.y
		var ys := t.grounds(xs, zs)
		var lo := INF
		var hi := -INF
		var hs := PackedFloat32Array()
		for i in 25:
			lo = minf(lo, ys[i])
			hi = maxf(hi, ys[i])
			hs.append(ys[i])
		if hi - lo > most:
			continue
		if not open:
			var down := floor_of(hs) - ys[25]
			if down > DOWN_M or down < -UP_M:
				continue
		if crossed(t, mid, half, yaw, 1) == 0 and not t.taken(mid, half, yaw):
			return true
	return false


## A level body's floor over 5 x 5 heights of its ground, row by row: over the highest in its middle half, where its walls are, and not
## under what most of the rest is. A corner may be a hump of grass; nobody is given a terrace to climb.
static func floor_of(hs: PackedFloat32Array) -> float:
	var top := -INF
	for j in range(1, 4):
		for i in range(1, 4):
			top = maxf(top, hs[j * 5 + i])
	var all := hs.duplicate()
	all.sort()
	return maxf(top, all[15])


## At how many points of its ground, no further apart than a lane is wide, a road, water or a house lies (`most`: no need to count on).
static func crossed(t: WildPlaces.Terrain, mid: Vector2, half: Vector2, yaw: float, most := 1 << 30) -> int:
	var far := half.length() + 1.0
	if t.road_edge(mid.x, mid.y) > far and t.river_edge(mid.x, mid.y) > far and far < 8.0:
		return 0
	var nx := maxi(int(ceil(half.x * 2.0 / 2.5)), 2)
	var nz := maxi(int(ceil(half.y * 2.0 / 2.5)), 2)
	var roads := t.road_edge(mid.x, mid.y) <= far
	var rivers := t.river_edge(mid.x, mid.y) <= far
	var n := 0
	for j in nz + 1:
		for i in nx + 1:
			var q := mid + turn(Vector2((float(i) / float(nx) * 2.0 - 1.0) * half.x, (float(j) / float(nz) * 2.0 - 1.0) * half.y), yaw)
			if (roads and t.road_edge(q.x, q.y) < 0.5) or (rivers and t.river_edge(q.x, q.y) < 1.0) or ((i % 3 == 0 and j % 3 == 0) and not t.building_clear(q.x, q.y)):
				n += 1
				if n >= most:
					return n
	return n


static func corners(mid: Vector2, half: Vector2, yaw: float) -> PackedVector2Array:
	return PackedVector2Array([mid + turn(Vector2(-half.x, -half.y), yaw), mid + turn(Vector2(half.x, -half.y), yaw), mid + turn(half, yaw), mid + turn(Vector2(-half.x, half.y), yaw)])


## How far a point lies from a box's sides.
static func box_dist(box: PackedVector2Array, p: Vector2) -> float:
	var d := INF
	for i in box.size():
		d = minf(d, Geometry2D.get_closest_point_to_segment(p, box[i], box[(i + 1) % box.size()]).distance_to(p))
	return d


## The ground worldgen laid for a place while it designed the country (PLACES_GROUND.md: `ground` of a row of RegionDesign.places), or {}.
static func planned(r: Dictionary) -> Dictionary:
	var g: Variant = r.get("ground")
	return g as Dictionary if g is Dictionary and (g as Dictionary).has_all(["pos", "y", "yaw"]) else {}


## What a planned ground tells the body: its word, the water over its floor, the hill behind, its way (local points), and in `extras`
## what a bridge, a channel or a shore gives (span_half, lane_half, drop_m, deck_y, edge_z).
static func told(g: Dictionary) -> Dictionary:
	if g.is_empty():
		return {}
	var out := {"ground": String(g.get("ground", "level")), "back_m": float(g.get("back_m", 0.0)), "extras": {}}
	if g.get("water_y") is float and is_finite(float(g["water_y"])) and g.has("water_at"):
		out["water"] = float(g.get("water_y", NAN)) - float(g["y"])
	for k: String in ["span_half", "lane_half", "drop_m", "deck_y", "edge_z", "astride"]:
		if g.has(k):
			out["extras"][k] = float(g[k]) - (float(g["y"]) if k == "deck_y" else 0.0)
	var way := PackedVector2Array()
	for q: Vector2 in (g["way"] if g.get("way") is PackedVector2Array else PackedVector2Array()):
		way.append(turn(q - (g["pos"] as Vector2), -float(g["yaw"])))
	out["way"] = way
	return out


## (x, z) turned as a node with this yaw turns it.
static func turn(p: Vector2, yaw: float) -> Vector2:
	var v := Vector3(p.x, 0.0, p.y).rotated(Vector3.UP, yaw)
	return Vector2(v.x, v.z)


## The heights under a body, less its floor `y`, RELIEF x RELIEF over its half extents and RELIEF_PAST_M; `height(x, z)`.
static func relief(kind: String, mid: Vector2, yaw: float, y: float, height: Callable) -> PackedFloat32Array:
	var n := maxi(int(row(kind).get("relief", RELIEF)), 2)
	var out := PackedFloat32Array()
	out.resize(n * n)
	var h := half_of(kind) + Vector2.ONE * RELIEF_PAST_M
	for j in n:
		for i in n:
			var q := mid + turn(Vector2((float(i) / float(n - 1) * 2.0 - 1.0) * h.x, (float(j) / float(n - 1) * 2.0 - 1.0) * h.y), yaw)
			out[j * n + i] = float(height.call(q.x, q.y)) - y
	return out


## The ground's height over the floor at (x, z) of the body, from its relief (0 without one).
static func land_at(spec: Dictionary, x: float, z: float) -> float:
	var g: PackedFloat32Array = spec.get("relief", PackedFloat32Array())
	if g.size() < 4:
		return 0.0
	var n := int(roundf(sqrt(float(g.size()))))
	var h := half_of(String(spec["kind"])) + Vector2.ONE * RELIEF_PAST_M
	var u := clampf((x / h.x + 1.0) * 0.5 * float(n - 1), 0.0, float(n - 1) - 0.001)
	var v := clampf((z / h.y + 1.0) * 0.5 * float(n - 1), 0.0, float(n - 1) - 0.001)
	var i := int(u)
	var j := int(v)
	var a := lerpf(g[j * n + i], g[j * n + i + 1], u - i)
	var b := lerpf(g[(j + 1) * n + i], g[(j + 1) * n + i + 1], u - i)
	return lerpf(a, b, v - j)


## The ground's own colour under and round a body, as it is drawn there (linear), row `tint` points a side over the same reach as the
## relief; `colour(x, z)`. For what fades out into the land it lies in.
static func tints(kind: String, mid: Vector2, yaw: float, colour: Callable) -> PackedColorArray:
	var n := maxi(int(row(kind).get("tint", TINT)), 0)
	var out := PackedColorArray()
	var h := half_of(kind) + Vector2.ONE * RELIEF_PAST_M
	if n < 2:
		return out
	for j in n:
		for i in n:
			var q := mid + turn(Vector2((float(i) / float(n - 1) * 2.0 - 1.0) * h.x, (float(j) / float(n - 1) * 2.0 - 1.0) * h.y), yaw)
			out.append(colour.call(q.x, q.y))
	return out


## The ground's colour at (x, z) of the body, from its `tint` (alpha 0 without one).
static func tint_at(spec: Dictionary, x: float, z: float) -> Color:
	var g: PackedColorArray = spec.get("tint", PackedColorArray())
	if g.size() < 4:
		return Color(0, 0, 0, 0)
	var n := int(roundf(sqrt(float(g.size()))))
	var h := half_of(String(spec["kind"])) + Vector2.ONE * RELIEF_PAST_M
	var u := clampf((x / h.x + 1.0) * 0.5 * float(n - 1), 0.0, float(n - 1) - 0.001)
	var v := clampf((z / h.y + 1.0) * 0.5 * float(n - 1), 0.0, float(n - 1) - 0.001)
	var i := int(u)
	var j := int(v)
	return g[j * n + i].lerp(g[j * n + i + 1], u - i).lerp(g[(j + 1) * n + i].lerp(g[(j + 1) * n + i + 1], u - i), v - j)


## Four shades of the ground it stands on, darkest first, as the palette wants them ([] where nothing was asked: a stage, a test). The
## heather of a moor is in the tufts on it; the ground is brown (the lead's ride, 25 December: a rampart bright pink from end to end).
static func turf_of(spec: Dictionary) -> Array[String]:
	var g: PackedColorArray = spec.get("tint", PackedColorArray())
	var out: Array[String] = []
	if g.size() < 4:
		return out
	var by := Array(g)
	by.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	for q in 4:
		var col: Color = by[clampi(int((float(q) + 0.5) / 4.0 * float(by.size())), 0, by.size() - 1)]
		var k := 0.88 + 0.08 * float(q)                          # where the land is of one shade, the turf still is not
		out.append("#" + Color(col.r * k, col.g * k, col.b * k).linear_to_srgb().clamp().to_html(false))
	return out


# ------------------------------------------------------------------ growing one

## What a draw may read. Whoever makes a spec by hand (studio, tests) starts here:
##   kind, seed, biome, culture, state (intact | occupied | abandoned | ruined), wear (0 new .. 1 old)
##   marks    {tended, laid, looted, cleared: bool; did: {choice of the card: days ago}}
##   facts    {war, famine: bool; prosperity: 0..; years: since what happened here, -1 none}
##   band     which of the row's `bands` of hours it is, -1 none; extras: what the ground says of a bridge (span_half, lane_half, drop_m)
##   ground, water (the water's height over the floor, NAN none), back_m, way (local points to the road)
##   relief   the ground (land_at); tint: its colours (tint_at)
##   sky      the weather that lies on it (PoiSky, docs/cloud/we/places.md)
static func spec_of(kind: String, seed_v: int, biome := "temperate_meadow", culture := "hearthfolk", more := {}) -> Dictionary:      # land: ok, a hand-made spec (tests, the studio); the game names the land
	var out := {"kind": kind, "seed": seed_v, "biome": biome, "culture": culture, "state": "intact", "gore": "low", "era": "", "cause": "",
		"wear": VoxelVolume.hash3(seed_v, 71, 5), "marks": {"did": {}}, "facts": {"war": false, "famine": false, "prosperity": 1.0, "years": -1},
		"ground": String(row(kind).get("ground", "level")), "water": NAN, "back_m": 0.0, "way": PackedVector2Array(), "band": -1, "extras": {}, "relief": PackedFloat32Array(), "tint": PackedColorArray(), "sky": PoiSky.MILD}
	out.merge(more, true)
	if not (out["marks"] as Dictionary).has("did"):
		out["marks"]["did"] = {}
	return out


## A part with "node": true is made by its own script's function of this name; this one is what a kind without any answers.
static func node_part(_id: String, _spec: Dictionary) -> Node3D:
	return null


## Was `choice` of its card taken here in the last DID_DAYS days?
static func did(spec: Dictionary, choice: String) -> bool:
	return ((spec["marks"] as Dictionary)["did"] as Dictionary).has(choice)


## A part as the stand reads it, whatever words a script gave: `name` for id, `drive` for motion, `half` (x, z) with `height` over and
## `footing` under its pivot, `swing_deg` for amp.
static func part_of(p0: Dictionary) -> Dictionary:
	var p := p0.duplicate()
	if not p.has("id"):
		p["id"] = String(p.get("name", "part"))
	if not p.has("motion") and p.has("drive"):
		p["motion"] = String(p["drive"])
	if p.has("swing_deg"):
		p["amp"] = deg_to_rad(float(p["swing_deg"]))
	if p.get("half") is Vector3:
		var h: Vector3 = p["half"]
		p["half"] = Vector2(h.x, h.z)
		p["height"] = h.y
		p["footing"] = h.y
	return p


static func marked(spec: Dictionary, mark: String) -> bool:
	return bool((spec["marks"] as Dictionary).get(mark, false))


## Steps from the floor at `from` down (or up) to the ground at `to` (x, z, metres), `wide` metres: a man and a horse walk them.
static func steps(c: PoiCanvas, spec: Dictionary, from: Vector2, to: Vector2, wide := 1.5, role := "stone") -> void:
	var fall := -land_at(spec, to.x, to.y)
	if fall < 0.2:
		return
	var n := maxi(int(ceil(from.distance_to(to) / S)), 1)              # one voxel a step: a riser of two holds him
	var dir := (to - from).normalized()
	var side := Vector2(-dir.y, dir.x)
	for s in n + 1:
		var q := from.lerp(to, float(s) / float(n))
		var top := c.gy - 1 - int(roundf(fall * float(s) / float(n) * PoiCanvas.INV))
		for e in range(-int(wide * 4.0), int(wide * 4.0) + 1):
			var p := q + side * float(e) * S
			c.fill(role, c.vi(p.x), maxi(top - 5, 1), c.vk(p.y), c.vi(p.x) + 1, top, c.vk(p.y) + 1)


## Grows one. Any thread. {kind, canvas facts; "mesh", "far", "faces" (collision), "parts": [{..., "mesh", "far"}], "lights", "flames",
## "hooks", "tall", "ms", "floaters", "sdigest", "vdigest"}; `visuals` false makes no mesh.
static func make(spec: Dictionary, visuals := true) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var kind := String(spec["kind"])
	var r := row(kind)
	var scr: GDScript = load(String(r["script"]))
	var style := PoiStyle.make(String(spec["culture"]), String(spec["biome"]))
	(style["pal"] as VoxelPalette).register_group(&"pane", PoiStyle.group_hexes("pane", {}), 0.0, true)      # last, so no other shade moves
	(style["roles"] as Dictionary)["pane"] = &"pane"
	var turf := turf_of(spec)
	if not turf.is_empty():                                       # its turf is the land's as it lies there, not the name of the land in one bright shade
		var was: Array = (style["pal"] as VoxelPalette).groups.get((style["roles"] as Dictionary)["ground"], [])
		(style["pal"] as VoxelPalette).register_group(&"turf_here", turf, 0.0, false, (style["pal"] as VoxelPalette).surface_of(int(was[0])) if not was.is_empty() else -1)
		(style["roles"] as Dictionary)["ground"] = &"turf_here"
	style["road_lane_m"] = float(r.get("road_lane_m", 3.2))
	var open := String(r.get("lay", "level")) == "open"
	var g: PackedFloat32Array = spec["relief"]
	var lo := 0.0
	var hi := 0.0
	for v in g:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	var deep := clampf(maxf(DEEP_MIN_M, float(r.get("deep", 0.0))) - lo, DEEP_MIN_M, DEEP_MAX_M + float(r.get("deep", 0.0)))
	var bank := clampf(-lo * 1.7 + (0.75 if OwnGround.of(kind) else 0.0), 0.0, BANK_M) if not open and lo < -0.2 and String(r.get("ground", "level")) not in CROSSINGS and not bool(r.get("no_bank", false)) else 0.0
	var c := PoiCanvas.new(style, half_of(kind) + Vector2.ONE * bank, float(r.get("height", 6.0)) + (hi if open else 0.0), deep, int(spec["seed"]), String(spec["state"]), String(spec["gore"]))
	c.coursed = true
	c.lived = String(spec["state"]) in ["intact", "occupied"]
	c.traits = c.traits.duplicate()
	c.traits["snow_cap"] = 0.0                                   # the overworld's own material lays the snow, by land and weather
	c.half = half_of(kind)                                       # what the kind may use; the rest is for the bank
	var land := PackedInt32Array()
	if not g.is_empty():
		land.resize(c.sx * c.sz)
		for k in c.sz:
			for i in c.sx:
				land[i + k * c.sx] = clampi(c.gy + int(roundf(land_at(spec, float(i - c.cx) * S, float(k - c.cz) * S) * PoiCanvas.INV)), 2, c.sy - 4)
		if open:
			c.stand = land.duplicate()
	Gem.open(c)
	if visuals and not scr.has_method(&"skin"):                  # (those wear the woods' material)
		c.set_meta(PoiWorked.META, true)
	scr.call(&"draw", c, spec)
	OldRitesMarks.lay(c, spec)                                   # cloud SK: what an old rite left on it, at the kind's own hooks
	Finds.lay(c, spec)                                        # what waits here for its first finder
	var passes: Array = r.get("passes", ["state", "land"])
	if "state" in passes:
		PoiSetpieceGrammar._state_pass(c, spec)
	if "land" in passes:
		PoiSetpieceGrammar._biome_pass(c, spec)
	_worn(c, spec)
	if bool(r.get("fray", true)):
		_fray(c, land, open)
	PoiFine.stand_in(c)                                          # before the footings: a cask on falling ground has one like all the rest
	PoiSky.lay(c, spec)
	_found(c, land, open, not bool(r.get("no_bank", false)))
	var skinned := OwnGround.of(kind)
	if bank > 0.0 and not skinned:
		_bank(c, land, float(spec["water"]))
	c.clear_border()
	c.sweep_floaters(land)
	if bool(spec.get("only_canvas", false)):                      # what a test needs of twenty builds
		return {"kind": kind, "canvas": c, "hooks": c.hooks}
	# Its earth is one smooth skin, and no steps.
	var own: OwnGround = OwnGround.take(c, land, spec, open) if skinned else null      # its earth leaves the voxels: one skin with the land's
	var sod := Sod.lay(c, land, visuals, r.get("earth", [])) if not skinned and bool(r.get("sod", true)) and not scr.has_method(&"skin") else {}
	# And so is its living rock, where the kind's row names it.
	var drawn: VoxelVolume = sod.get("vol", c.vol)
	var finds := Finds.apart(c)
	var seen: Array = []
	var crag := {}
	var rock: Array = []
	if r.has("crag") or r.has("crag_soft"):
		crag = Crag.lay(c, drawn.get_data(), r.get("crag", []), r.get("crag_soft", []), visuals)
		if not crag.is_empty():
			drawn = _with(c, crag["data"])
			seen.append(crag.get("near", []))
			if visuals and bool(r.get("rock", false)) and bool(spec.get("country_rock", false)):      # the hill's own stone, in the ground's own material
				rock = [_country_rock(crag["near"], float(spec.get("yaw", 0.0))), _country_rock(crag["far"], float(spec.get("yaw", 0.0)))]
				crag["near"] = []
				crag["far"] = []
	var gems := Gem.lay(c, drawn.get_data(), visuals)
	if not finds.is_empty():
		(c.get_meta(Gem.META) as Array).append_array(finds)
	seen.append(gems.get("near", []))
	if not gems.is_empty():
		drawn = _with(c, gems["data"])
	var out := _shape(c, visuals, Vector3(-c.cx, -c.gy, -c.cz), true, drawn, sod.get("grid", {}))
	out["own"] = own
	if visuals and bool(r.get("grass", true)) and not OwnGround.off:
		var free := OwnGround.free_of(c, land)
		if own:
			own.measure(free.held)
		else:
			out["free"] = free
	out["rock"] = rock
	if own:
		own.land_mat = int(spec.get("land_mat", 0))
		var on: PackedVector3Array = out["faces"]
		on.append_array(own.faces())
		out["faces"] = on
		out["skin"] = own.mesh() if visuals else null
		own.seat(c.hooks)
		own.seat(c.plants)
	for skin: Dictionary in [crag, gems]:
		if not skin.is_empty():
			_add(out, skin, visuals, true)
	if not sod.is_empty():
		out["sod"] = sod["grid"]
		var walked: PackedVector3Array = out["faces"]
		walked.append_array(sod["faces"])
		out["faces"] = walked
		if visuals:
			out["mesh"] = Sod.onto(out["mesh"], sod["near"])
			out["far"] = Sod.onto(out["far"], sod["far"])
			if scr.has_method(&"cut_turf"):                          # what is cut through the turf, sharper than its points lie: [near, far]
				var white: Array = scr.call(&"cut_turf", c, spec, sod["grid"])
				out["mesh"] = Sod.onto(out["mesh"], white[0])
				seen.append(white[0])
				out["far"] = Sod.onto(out["far"], white[1])
	if visuals:
		if c.roles.has("roof") and bool(r.get("roofs", true)) and not scr.has_method(&"skin"):
			out["mesh"] = Sod.onto(out["mesh"], Roof.lay(c, drawn))
		if r.has("tents"):
			out["mesh"] = Sod.onto(out["mesh"], Roof.lay(c, drawn, PackedStringArray(r["tents"] as Array), true))
		_wet(c, out, r)
	out.merge({"kind": kind, "state": String(spec["state"]), "band": int(spec["band"]), "marks": spec["marks"], "lights": c.lights, "flames": c.flames, "hooks": c.hooks, "plants": c.plants, "ribbons": c.ribbons, "floaters": c.removed_floaters, "counts": c.counts, "lost": c.lost,
		"spec": spec, "sdigest": c.structure_digest(), "vdigest": c.voxel_digest(), "tall": float(c.sy - c.gy) * S, "size": Vector3(c.sx, c.sy, c.sz) * S, "parts": []})
	if bool(spec.get("cover", false)):
		out["cover"] = WeShelter.cover(c, land)                   # cloud WE: where in it one stands dry
	if scr.has_method(&"skin"):
		out.merge(scr.call(&"skin", spec, visuals), true)
	if scr.has_method(&"parts"):
		for p0: Dictionary in scr.call(&"parts", spec):
			var p := part_of(p0)
			if bool(p.get("node", false)):                         # water, light, air: its script makes a node of it when it is set down
				p.merge({"mesh": null, "far": null, "faces": PackedVector3Array(), "spec": spec, "script": scr})
				(out["parts"] as Array).append(p)
				continue
			var pc := PoiCanvas.new(style, p["half"], float(p.get("height", 1.0)), float(p.get("footing", 1.0)), int(spec["seed"]) ^ (hash(String(p["id"])) & 0xFFFF), String(spec["state"]), String(spec["gore"]))
			Gem.open(pc)
			if visuals and not scr.has_method(&"skin"):
				pc.set_meta(PoiWorked.META, true)
			scr.call(&"draw_part", String(p["id"]), pc, spec)
			pc.clear_border()
			(out["lost"] as Dictionary).merge(pc.lost)
			var cut := Gem.lay(pc, pc.vol.get_data(), visuals)
			var made := _shape(pc, visuals, Vector3(-pc.cx, -pc.gy, -pc.cz), bool(p.get("solid", false)), _with(pc, cut["data"]) if not cut.is_empty() else null)
			if not cut.is_empty():
				_add(made, cut, visuals, bool(p.get("solid", false)))
			if visuals:
				_wet(pc, made, r)
			made.merge(p)
			(out["parts"] as Array).append(made)
	if not finds.is_empty():
		var all: Array = c.get_meta(Gem.META)
		var walked_on: PackedVector3Array = out["faces"]
		seen.append_array(out.get("drawn", []))
		if visuals and scr.has_method(&"cut_turf") and not sod.is_empty():       # cut lower than one walks: it lies in the cut
			seen.append(sod["near"])
			walked_on = PackedVector3Array()
		Finds.settle(finds, walked_on, seen, spec)
		c.set_meta(Gem.META, finds)
		_add(out, Gem.lay(c, PackedByteArray(), visuals), visuals, false)
		c.set_meta(Gem.META, all)
	out.erase("drawn")
	if bool(spec.get("keep_canvas", false)):                      # the tests look into it
		out["canvas"] = c
		out["land"] = land
	out["ms"] = float(Time.get_ticks_usec() - t0) / 1000.0
	return out


## The canvas with other voxels in it.
static func _with(c: PoiCanvas, data: PackedByteArray) -> VoxelVolume:
	var vol := VoxelVolume.new()
	vol.create(Vector3i(c.sx, c.sy, c.sz))
	c.pal.apply_to(vol)
	vol.set_data(data)
	return vol


## Grown rock as the country's own (RockBody._arrays): the ground's material reads the stuff and its kind off the mesh, and takes normals as they
## are, so everything is turned into the world's axes here and the node that shows it turned back.
static func _country_rock(arr: Array, yaw: float) -> ArrayMesh:
	if arr.is_empty():
		return null
	const MS := RockBody.ROCK * 4 + 2
	var turned := Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO)
	var v: PackedVector3Array = turned * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var n := v.size()
	var ix := PackedInt32Array()
	ix.resize(n)
	for k in n:
		ix[k] = k
	var col := PackedColorArray()
	col.resize(n)
	col.fill(RockBody.M.top_color(MS))
	var uv := PackedVector2Array()
	uv.resize(n)
	uv.fill(Vector2(float(MS), float(RockBody.M._kind[RockBody.ROCK]) + RockBody.BODY_KIND))
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = turned * (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	out[Mesh.ARRAY_COLOR] = col
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return mesh


## A skin's surfaces and walls with what was made of the voxels.
static func _add(out: Dictionary, skin: Dictionary, visuals: bool, solid: bool) -> void:
	if solid:
		var hard: PackedVector3Array = out["faces"]
		hard.append_array(skin["faces"])
		out["faces"] = hard
	if visuals:
		out["mesh"] = Sod.onto(out["mesh"], skin["near"])
		out["far"] = Sod.onto(out["far"], skin["far"])


## The country's own water lies on what a kind has drawn of it (PoiWater.skin): a surface of its own in the near mesh. The row's `wet` false: none.
static func _wet(c: PoiCanvas, made: Dictionary, r: Dictionary) -> void:
	if not bool(r.get("wet", true)) or not c.roles.has("water") or not made["mesh"] is ArrayMesh:
		return
	var arr := Water.skin(c, c.ids("water"))
	if arr.is_empty():
		return
	var m: ArrayMesh = made["mesh"]
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_name(m.get_surface_count() - 1, "water")


## What stands on the ground goes down into it: under a level floor to below the lowest ground, on open land into the land itself.
static func _found(c: PoiCanvas, land: PackedInt32Array, open: bool, earthy := true) -> void:
	if land.is_empty():
		c.footing()
		return
	if not open and earthy:                                      # a floor of boards goes one board deep: what fills the slope under it is earth
		for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
			for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
				if c.vol.get_voxel(i, c.gy, k) != 0 and c.vol.get_voxel(i, c.gy - 1, k) == 0 and c.vol.get_voxel(i, c.gy + 1, k) == 0:
					c.fill("soil", i, maxi(mini(c.gy, land[i + k * c.sx]) - 6, 1), k, i, c.gy - 1, k)
	for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
			var l := land[i + k * c.sx]
			var y := l if open else c.gy
			if c.vol.get_voxel(i, y, k) == 0:
				y -= 1                                      # a floor laid flush with the ground
			var v := c.vol.get_voxel(i, y, k)
			if v == 0:
				continue
			while y > 1 and c.vol.get_voxel(i, y - 1, k) != 0:
				y -= 1
			var to := maxi(mini(y, l) - 6, 1)
			if y > to and y >= l - 2:
				c.vol.fill_column(i, k, to, y - 1, v)


## No lawn before a place: where a kind laid turf, feet have been. Trodden earth in patches, most of it about the spot he comes to, and the
## turf between them of more than one shade. Colour only: nothing is higher or lower for it.
static func _worn(c: PoiCanvas, spec: Dictionary) -> void:
	var turf := {}
	for id_v: int in c.ids("ground"):
		turf[id_v] = true
	var spot := spot_of(String(spec["kind"]))
	for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
			var t := c.vol.get_column_top(i, k)
			if t < 0 or not turf.has(c.vol.get_voxel(i, t, k)):
				continue
			var near := Vector2(float(i - c.cx) * S - spot.x, float(k - c.cz) * S - spot.y).length()
			# By patches, not by grains: every grain of another shade is triangles (the smugglers' cove went over its bounds).
			var n := VoxelVolume.value_noise(float(i) / 11.0, float(k) / 11.0, c.seed_v + 501) * 0.75 + VoxelVolume.value_noise(float(i) / 5.0, float(k) / 5.0, c.seed_v + 502) * 0.25
			if n + 0.3 * clampf(1.0 - near / 5.0, 0.0, 1.0) > WORN:
				c.vol.set_voxel(i, t, k, c.shade("path", 0))
			else:
				c.vol.set_voxel(i, t, k, c.shade("ground", int(VoxelVolume.value_noise(float(i) / 9.0, float(k) / 9.0, c.seed_v + 503) * 3.99)))


## No rug under a place: earth, sand, ash or turf a kind laid no more than two voxels high thins out toward its rim, by patches, till the
## land's own cover is all there is. What stands on it, and the ground under it, stays.
static func _fray(c: PoiCanvas, land: PackedInt32Array, open: bool) -> void:
	var n := c.sx * c.sz
	var earth := {}
	for role: String in EARTH:
		for id_v: int in c.ids(role):
			earth[id_v] = true
	var flat := PackedByteArray()                                # 0 nothing here, 1 a patch, 2 something that stands
	flat.resize(n)
	for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
			var at := i + k * c.sx
			var t := c.vol.get_column_top(i, k)
			if t < 0:
				continue
			var l := (land[at] if open and not land.is_empty() else c.gy)
			flat[at] = 1 if t <= l + 1 and earth.has(c.vol.get_voxel(i, t, k)) else 2
	var rim := PackedInt32Array()
	for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
			var at := i + k * c.sx
			if flat[at] == 1 and (flat[at - 1] == 0 or flat[at + 1] == 0 or flat[at - c.sx] == 0 or flat[at + c.sx] == 0):
				rim.append(at)
	var seen := PackedByteArray()
	seen.resize(n)
	for at in rim:
		seen[at] = 1
	for d in FRAY:
		var next := PackedInt32Array()
		for at in rim:
			var i := at % c.sx
			var k := at / c.sx
			if VoxelVolume.value_noise(float(i) / 3.5, float(k) / 3.5, c.seed_v + 303) * 0.7 + c.h(i, k, 57) * 0.3 > (float(d) + 0.5) / float(FRAY):
				c.vol.fill_column(i, k, 0, c.vol.get_column_top(i, k), 0)
			for q: int in [1, -1, c.sx, -c.sx]:
				if flat[at + q] == 1 and seen[at + q] == 0:
					seen[at + q] = 1
					next.append(at + q)
		rim = next


## Earth heaped against a level floor all round, one voxel down for one and a half out, till it meets the land: wherever he comes from he
## walks up. Only over columns where the kind drew nothing (its pits and pools stay).
static func _bank(c: PoiCanvas, land: PackedInt32Array, water := NAN) -> void:
	var wet := c.gy + int(floorf(water * PoiCanvas.INV)) if is_finite(water) else -1      # no earth is heaped into the water: it ends at the shore
	var from := PackedInt32Array()
	var seen := PackedByteArray()
	seen.resize(c.sx * c.sz)
	for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
			if c.vol.get_column_top(i, k) < 0:
				continue
			if c.vol.get_voxel(i, c.gy - 1, k) != 0:
				seen[i + k * c.sx] = 1
				from.append(i + k * c.sx)
				continue
			for down: int in [0, 2, 3, 6, 10, 16, 24]:       # a pit, a pool; what is only overhead (an eave, a bough) lets the bank through
				if c.gy - down > 0 and c.vol.get_voxel(i, c.gy - down, k) != 0:
					seen[i + k * c.sx] = 1
					break
	# How high it stands, column by column: no staircase of even treads, but ground that rolls, steeper here and gentler there.
	var taken := seen.duplicate()                                    # where something of the body stands
	var high := PackedInt32Array()
	high.resize(c.sx * c.sz)
	var laid := PackedInt32Array()
	var steps := [[Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)], [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]]
	var d := 0
	while not from.is_empty() and d < int((BANK_M + 1.0) * PoiCanvas.INV):
		d += 1
		var next := PackedInt32Array()
		for at in from:
			var i0 := at % c.sx
			var k0 := at / c.sx
			for q: Vector2i in steps[0 if d % 2 == 0 else 1]:
				var i := i0 + q.x
				var k := k0 + q.y
				if i < PoiCanvas.BORDER or k < PoiCanvas.BORDER or i >= c.sx - PoiCanvas.BORDER or k >= c.sz - PoiCanvas.BORDER or seen[i + k * c.sx] != 0:
					continue
				seen[i + k * c.sx] = 1
				var lean := 0.54 + 0.3 * VoxelVolume.value_noise(float(i) / 19.0, float(k) / 19.0, c.seed_v + 401)
				var top := c.gy - 1 - int(float(d - 1) * lean + 1.6 * VoxelVolume.value_noise(float(i) / 6.0, float(k) / 6.0, c.seed_v + 402) * minf(float(d) / 8.0, 1.0))
				if top < land[i + k * c.sx] or land[i + k * c.sx] < wet:
					continue
				high[i + k * c.sx] = top
				laid.append(i + k * c.sx)
				next.append(i + k * c.sx)
		from = next
	# Where the kind drew its own way down (a ramp of earth), the bank beside and before it lies no more than a step a voxel above it.
	var cap := PackedInt32Array()
	cap.resize(c.sx * c.sz)
	var down := PackedInt32Array()
	for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
			var at := i + k * c.sx
			var t := c.vol.get_column_top(i, k) if taken[at] != 0 else -1
			if t >= 0 and t < c.gy - 2:
				cap[at] = maxi(t, land[at])
				down.append(at)
	while not down.is_empty():
		var on := PackedInt32Array()
		for at in down:
			for q: int in [at + 1, at - 1, at + c.sx, at - c.sx]:
				if high[q] > cap[at] + 1 and (cap[q] == 0 or cap[q] > cap[at] + 1):
					cap[q] = cap[at] + 1
					high[q] = cap[q]
					on.append(q)
		down = on
	# No tread higher than a man's step: a column is at most a voxel under its neighbour, and the bank goes on until it meets the land.
	var todo := laid.duplicate()
	while not todo.is_empty():
		var more := PackedInt32Array()
		for at in todo:
			for q: int in [at + 1, at - 1, at + c.sx, at - c.sx]:
				var i := q % c.sx
				var k := q / c.sx
				if taken[q] != 0 or i < PoiCanvas.BORDER or k < PoiCanvas.BORDER or i >= c.sx - PoiCanvas.BORDER or k >= c.sz - PoiCanvas.BORDER:
					continue
				if high[q] == 0 and high[at] - 1 > land[q] and land[q] >= wet:
					laid.append(q)
				elif high[q] == 0 or high[q] >= high[at] - 1:
					continue
				high[q] = high[at] - 1
				more.append(q)
		todo = more
	for at in laid:
		var i := at % c.sx
		var k := at / c.sx
		var l := land[at]
		var rim := high[at] - l <= 1
		for q: int in [at + 1, at - 1, at + c.sx, at - c.sx]:      # what a two-high neighbour is climbed by stays
			rim = rim and high[q] - land[q] <= 1 and taken[q] == 0
		if rim and VoxelVolume.value_noise(float(i) / 4.0, float(k) / 4.0, c.seed_v + 403) * 0.7 + c.h(i, k, 58) * 0.3 > 0.45:      # (two would hold his foot)
			continue                                                 # it runs out into the slope, no cut edge
		# Turf as deep as its steps are high: with earth showing in every riser it looked like the benches of an arena.
		c.fill("soil", i, maxi(l - 4, 1), k, i, high[at] - 1, k)
		c.fill_id(c.shade("ground", int(VoxelVolume.value_noise(float(i) / 5.0, float(k) / 5.0, c.seed_v + 404) * 9.0), i / 7), i, maxi(high[at] - 2, maxi(l - 4, 1)), k, i, high[at], k)


static func _shape(c: PoiCanvas, visuals: bool, off: Vector3, solid := true, other: VoxelVolume = null, skin: Dictionary = {}) -> Dictionary:
	var vol := other if is_instance_valid(other) else c.vol      # what is seen and walked on, where that is not all of the canvas (Sod)
	var a := Vector2i.ZERO
	var b := Vector2i(c.sx, c.sz)
	var out := {"mesh": null, "far": null, "faces": PackedVector3Array()}
	if solid:
		var f: Variant = vol.build_collision(a, b, S, off)
		if f is PackedVector3Array:
			out["faces"] = f if not is_instance_valid(other) else _shut_walls(c, vol, f)
	if visuals:
		if vol.has_method(&"mark_cover"):
			vol.call(&"mark_cover")                       # no snow under its roofs
		out["mesh"] = _whole_mesh(c, vol, b, S, off, 1) if not is_instance_valid(other) else _shut_mesh(c, vol, b, S, off, vol.get_data(), SHUT_NEAR)
		out["far"] = _far_mesh(c, off, vol, skin)
	if solid and c.has_meta(PoiRound.META):                    # what was drawn round is round
		out["faces"] = PoiRound.faces(c, out["faces"], off)
	return out


## Where earth and rock went out from under their skin, what stood against them shows sides that were never seen: those go, in the bodies that
## are great enough to feel it. The faces he walks against:
static func _shut_walls(c: PoiCanvas, drawn: VoxelVolume, faces: PackedVector3Array) -> PackedVector3Array:
	if faces.size() < SHUT_WALLS * 3:
		return faces
	var was := Gem.beside(c)
	var now := drawn.get_data()
	var left := PackedVector3Array()
	for t in range(0, faces.size(), 3):
		var no := (faces[t + 2] - faces[t]).cross(faces[t + 1] - faces[t]).normalized()
		if not _covered(c, was, now, faces[t], faces[t + 1], faces[t + 2], no) and not _covered(c, was, now, faces[t], faces[t + 1], faces[t + 2], -no):      # (behind it is always the thing itself)
			left.append_array(faces.slice(t, t + 3))
	return left


## The mesh of `vol`, `cell` voxels a cell, its round walls round (PoiRound).
static func _whole_mesh(c: PoiCanvas, vol: VoxelVolume, to: Vector2i, scale: float, off: Vector3, cell: int) -> ArrayMesh:
	if not c.has_meta(PoiRound.META) and not (cell == 1 and c.has_meta(PoiWorked.META)):
		return vol.build_mesh_merged(Vector2i.ZERO, to, scale, off)
	return _shut_mesh(c, vol, to, scale, off, PackedByteArray(), 1 << 28, cell)


## ... and the mesh of `vol` (the canvas without its earth, or that in coarse cells: `now` empty). `least`: triangles from which on it is looked for.
static func _shut_mesh(c: PoiCanvas, vol: VoxelVolume, to: Vector2i, scale: float, off: Vector3, now: PackedByteArray, least: int, cell := 1) -> ArrayMesh:
	var walls: Array = []
	var by := PoiRound.field(c, cell, walls)
	var recs: Array = vol.mesh_surfaces(Vector2i.ZERO, to, scale, off, true)
	var was := Gem.beside(c)
	var mesh := ArrayMesh.new()
	for rec: Array in recs:
		var arr: Array = rec[0]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if ix.size() >= least * 3:
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var kept := PackedInt32Array()
			for t in range(0, ix.size(), 3):
				if not _covered(c, was, now, v[ix[t]], v[ix[t + 1]], v[ix[t + 2]], n[ix[t]]):
					kept.append_array(ix.slice(t, t + 3))
			if not kept.is_empty():
				arr[Mesh.ARRAY_INDEX] = kept
		if cell == 1 and c.has_meta(PoiWorked.META):
			PoiWorked.surface(arr)
		if not by.is_empty():
			PoiRound.surface(c, arr, off * float(cell), cell, by, walls)
			if (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_name(mesh.get_surface_count() - 1, "glow" if bool(rec[1]) else ("sway" if (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[0].x > 0.0 else "solid"))
	return mesh


## Has this triangle nothing before it, all over, but what was taken away?
static func _covered(c: PoiCanvas, was: PackedByteArray, now: PackedByteArray, a: Vector3, b: Vector3, d: Vector3, no: Vector3) -> bool:
	var mid := (a + b + d) / 3.0
	for p: Vector3 in [mid, a.lerp(mid, 0.12), b.lerp(mid, 0.12), d.lerp(mid, 0.12), (a + b) * 0.47 + mid * 0.06, (b + d) * 0.47 + mid * 0.06, (d + a) * 0.47 + mid * 0.06]:
		var q := (p + no * (S * 0.5)) / S
		var x := floori(q.x) + c.cx
		var y := floori(q.y) + c.gy
		var z := floori(q.z) + c.cz
		if x < 0 or y < 0 or z < 0 or x >= c.sx or y >= c.sy or z >= c.sz:
			return false
		var at := x + z * c.sx + y * c.sx * c.sz
		if was[at] == 0 or not now.is_empty() and now[at] != 0:
			return false
	return true


static func _tris(m: ArrayMesh) -> int:
	var n := 0
	for i in (m.get_surface_count() if is_instance_valid(m) else 0):
		n += maxi(m.surface_get_array_index_len(i), 0 if m.surface_get_array_index_len(i) > 0 else m.surface_get_array_len(i))
	return floori(float(n) / 3.0)


## The same body in half-metre cells, for the country beyond NEAR_M: a cell stands where at least an eighth of it does, in the shade
## most seen from outside (the outermost found).
static func _far_mesh(c: PoiCanvas, off: Vector3, vol: VoxelVolume, skin: Dictionary = {}) -> ArrayMesh:
	var data := vol.get_data()
	var lay := c.sx * c.sz
	var nx := (c.sx + FAR - 1) / FAR
	var ny := (c.sy + FAR - 1) / FAR
	var nz := (c.sz + FAR - 1) / FAR
	var v := VoxelVolume.new()
	v.create(Vector3i(nx, ny, nz))
	c.pal.apply_to(v)
	var under := PackedInt32Array()                              # cells under the earth's skin (Sod): nobody sees them, however near their edge
	under.resize(nx * nz)
	if not skin.is_empty():
		var h: PackedFloat32Array = skin["h"]
		var w: int = skin["nx"]
		for k in nz:
			for i in nx:
				var low := 1.0e9
				for b in range(k * 2, k * 2 + 3):
					for a in range(i * 2, i * 2 + 3):
						low = minf(low, h[a + b * w] if a < w and b < int(skin["nz"]) else -1.0)
				under[i + k * nx] = maxi(floori((low - 1.0) / float(FAR)), 0)
	var tips := PackedInt32Array()                               # cells with next to nothing in them
	for y in ny:
		for k in nz:
			for i in nx:
				if y < under[i + k * nx]:
					continue
				var got := 0
				var id_v := 0
				for q in 8:
					var x := i * FAR + (q & 1) * 2
					var yy := y * FAR + ((q >> 1) & 1) * 2
					var z := k * FAR + ((q >> 2) & 1) * 2
					if x < c.sx and yy < c.sy and z < c.sz:
						var d := data[yy * lay + z * c.sx + x]
						if d != 0:
							got += 1
							id_v = d
				if got >= 1:
					v.set_voxel(i, y, k, id_v)
				if got == 1 and y > 0:
					tips.append(i + k * nx + y * nx * nz)
	var mesh := _whole_mesh(c, v, Vector2i(nx, nz), S * float(FAR), off / float(FAR), FAR)
	if _tris(mesh) > FAR_MANY:                                    # a great fort: from so far each stuff in one shade, not stone by stone
		var one := PackedByteArray()
		one.resize(256)
		for id_v2 in 256:
			one[id_v2] = id_v2
		for role: String in c.roles:
			var ids := c.ids(role)
			for id_v2: int in ids:
				if one[id_v2] == id_v2:
					one[id_v2] = ids[ids.size() >> 1]
		var cells := v.get_data()
		tips.reverse()                                            # from above, so that nothing is left in the air
		for q in tips:                                            # nor does it keep the last hand of every stake
			if cells[q - nx * nz] != 0:
				cells[q] = 0
		for q in cells.size():
			if cells[q] != 0:
				cells[q] = one[cells[q]]
		v.set_data(cells)
		mesh = _shut_mesh(c, v, Vector2i(nx, nz), S * float(FAR), off / float(FAR), PackedByteArray(), SHUT_FAR, FAR)
	return mesh
