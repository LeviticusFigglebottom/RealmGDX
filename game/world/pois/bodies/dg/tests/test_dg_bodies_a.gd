extends SceneTree
## Lane DG's old graves, ruins and fields of the dead (docs/cloud/dg/BODIES_A.md). test_place_bodies.gd holds them to the contract;
## this one asks what it does not:
##   DA1  three of a kind differ in size as well as in plan, in the lands they stand in
##   DA2  as high and broad as it must be to be known from 80 m, and not cut off by its canvas
##   DA3  next to nothing is lost to the floater sweep
##   DA4  a man walks from the way in to every act, person and room; where he can dig no voxel covers the ground; also on a slope
##   DA5  nowhere he comes to holds him
##   DA6  every state, every setting of content.gore and what the world does to it is seen, and he can still walk it
##   DA7  an `inside` has walls and a roof (or the open sky of a ruin)
##   DA8  it stays in the bounds of the contract in every land and state, not only in the three of the contract's test
##   DA9  planted: a hook walled in, a pit, a covered grave, a body out of its canvas, open grass for a room are each caught
## Run: godot --headless --path game --script res://world/pois/bodies/dg/tests/test_dg_bodies_a.gd [-- kinds=a,b]   Exit code = failures.

const Green := preload("res://world/pois/bodies/poi_green.gd")
const Walk := preload("res://world/pois/bodies/dg/tests/dg_walk.gd")
const SEEDS: Array[int] = [5, 8, 31]
const NEAR := 140000
const FAR := 14000
const WALLS := 24000
## `tall`: least and greatest height, `wide`: least breadth (m); `lands`; `sky`: its room is open above; `walls`: on how many
## of eight sides it is shut (6, fewer where one side has fallen); `more`: further ways to see it.
const KINDS := {
	"kurgan": {"tall": [5.0, 9.8], "wide": 18.0, "lands": [["steppe", "steppe_riders"], ["tundra", "steppe_riders"]], "gore": ["off"]},
	"hillfort": {"tall": [4.8, 10.5], "wide": 28.0, "lands": [["highland_moor", "clanfolk"], ["chalk_downs", "hearthfolk"]], "gore": ["off"], "sky": true, "war": true},
	"ruined_tower": {"tall": [11.0, 19.0], "wide": 10.0, "lands": [["mixed_forest", "imperial"], ["karst", "hearthfolk"]], "sky": true, "walls": 4},
	"battlefield": {"tall": [4.0, 7.4], "wide": 26.0, "lands": [["temperate_meadow", "hearthfolk"], ["steppe", "steppe_riders"]], "gore": ["off", "full"], "marks": ["laid", "looted", "cleared"], "years": 2},
	"plague_pit": {"tall": [4.4, 6.9], "wide": 14.0, "lands": [["temperate_meadow", "hearthfolk"], ["fen", "fenfolk"]], "gore": ["off", "full"], "marks": ["laid", "looted", "cleared"]},
	"mausoleum_row": {"tall": [7.0, 10.9], "wide": 28.0, "lands": [["necropolis_plain", "imperial"], ["necropolis_plain", "hedgefolk"]], "gore": ["off"]},
	"giant_grave": {"tall": [3.0, 8.9], "wide": 24.0, "lands": [["alpine", "clanfolk"], ["tundra", "fjordfolk"]], "gore": ["off", "full"]},
	"bog_body_site": {"tall": [2.6, 6.4], "wide": 14.0, "lands": [["fen", "fenfolk"], ["highland_moor", "clanfolk"]], "gore": ["off", "full"]},
	"cliff_dwellings": {"tall": [10.0, 15.4], "wide": 26.0, "lands": [["redrock_canyon", "wellfolk"], ["badlands", "steppe_riders"]]},
}

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(900)])


static func grow(kind: String, sd: int, land: Array, more := {}, slope := Vector2.ZERO) -> Dictionary:
	var spec := PoiBody.spec_of(kind, sd, land[0], land[1], more)
	spec["keep_canvas"] = true
	if not more.has("state"):
		spec["state"] = "ruined" if kind in ["hillfort", "ruined_tower", "cliff_dwellings"] else "abandoned"   # as ValleyPlaces.body_state has it
	if slope != Vector2.ZERO:
		spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(x: float, z: float) -> float: return x * slope.x + z * slope.y)
	var m := PoiBody.make(spec)
	m["spec"] = spec
	return m


static func _tris(m: ArrayMesh) -> int:
	var n := 0
	for s in (m.get_surface_count() if m != null else 0):
		n += m.surface_get_array_index_len(s) / 3
	return n


static func over(m: Dictionary) -> String:
	var a := [_tris(m["mesh"]), _tris(m["far"]), (m["faces"] as PackedVector3Array).size() / 3]
	return "" if a[0] <= NEAR and a[1] <= FAR and a[2] <= WALLS else str(a)


## What stands: its size in metres, and whether the canvas cut its head off.
static func extent(m: Dictionary) -> Dictionary:
	var c: PoiCanvas = m["canvas"]
	var lo := Vector2i(99999, 99999)
	var hi := Vector2i(-1, -1)
	var top := 0
	for k in c.sz:
		for i in c.sx:
			var t := c.vol.get_column_top(i, k)
			if t < c.gy + 2:
				continue
			top = maxi(top, t + 1)
			lo = Vector2i(mini(lo.x, i), mini(lo.y, k))
			hi = Vector2i(maxi(hi.x, i), maxi(hi.y, k))
	for p: Dictionary in m["plants"]:                    # its trees and bushes stand on it as plants, not as voxels
		var g := Green.grown(String(p["kind"]))
		if String(p["kind"]).begins_with(Green.SMALL) or g.is_empty():
			continue
		var at: Transform3D = p["at"]
		var r := float(g["wide"]) * at.basis.x.length() * 0.8
		lo = Vector2i(mini(lo.x, c.vi(at.origin.x - r)), mini(lo.y, c.vk(at.origin.z - r)))
		hi = Vector2i(maxi(hi.x, c.vi(at.origin.x + r)), maxi(hi.y, c.vk(at.origin.z + r)))
	var cut := top >= c.sy - 1
	for v: Vector3 in m["faces"]:                          # nor do its arms, standards and wheels (PoiFine): a man runs against them
		if v.y >= 0.25:
			top = maxi(top, c.gy + roundi(v.y * PoiCanvas.INV))
	return {"size": Vector3(hi.x - lo.x + 1, top - c.gy, hi.y - lo.y + 1) * PoiCanvas.S, "cut": cut}


static func covered(m: Dictionary, p: Vector3) -> bool:
	var c: PoiCanvas = m["canvas"]
	var land: PackedInt32Array = m["land"]
	for dk in range(-7, 8):                              # as much as a spade needs: ValleyEarth digs no nearer to what stands
		for di in range(-7, 8):
			if di * di + dk * dk > 52:
				continue
			var i := c.vi(p.x) + di
			var k := c.vk(p.z) + dk
			if c.vol.get_column_top(i, k) >= (c.gy if land.is_empty() else land[i + k * c.sx]):
				return true
	return false


static func hook(m: Dictionary, kind: String) -> Dictionary:
	for h: Dictionary in m["hooks"]:
		if String(h["kind"]) == kind:
			return h
	return {}


## `slope`: a way up for the view may be too steep there, an act may not.
## [what is wrong with walking here, the places that hold him]
## (the watch over a gate went up its ladder: a player does not)
static func walked(m: Dictionary, slope := false) -> Array:
	var w := Walk.new(m["canvas"], m["land"])
	var held := w.reach()
	var bad: Array = []
	for h: Dictionary in m["hooks"]:
		var k := String(h["kind"])
		var p: Vector3 = h["pos"]
		if k == "dig" and covered(m, p):
			bad.append("dig covered at %s" % p.snapped(Vector3.ONE * 0.1))
		if (k.begins_with("act:") or k.begins_with("person:") and k != "person:watch" or k in ["inside", "way", "dig", "mouth"] or k == "view" and not slope) and not w.came_to(p):
			bad.append("%s at %s" % [k, p.snapped(Vector3.ONE * 0.1)])
	return [bad, held.map(func(n: Vector3i) -> Vector3: return w.metres(n).snapped(Vector3.ONE * 0.1))]


static func enclosed(m: Dictionary, p: Vector3, open_sky: bool, sides := 6) -> bool:
	var c: PoiCanvas = m["canvas"]
	var i := c.vi(p.x)
	var k := c.vk(p.z)
	var y := c.vy(p.y) + 7
	var walls := 0
	for q in 8:
		for d in range(4, 48):
			var ii := i + int(cos(float(q) * TAU / 8.0) * float(d))
			var kk := k + int(sin(float(q) * TAU / 8.0) * float(d))
			if ii < 1 or kk < 1 or ii >= c.sx - 1 or kk >= c.sz - 1:
				break
			if c.vol.get_voxel(ii, y, kk) != 0:
				walls += 1
				break
	var roof := false
	for t in range(y, mini(y + 48, c.sy)):
		roof = roof or c.vol.get_voxel(i, t, k) != 0
	return walls >= sides and (roof or open_sky)


func _run() -> void:
	await process_frame
	PoiBody.warm()
	var only := PackedStringArray()
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("kinds="):
			only = s.trim_prefix("kinds=").split(",", false)
	for kind: String in KINDS:
		if only.is_empty() or kind in only:
			_kind(kind, KINDS[kind])
	if only.is_empty() or "kurgan" in only:
		_plants()
	print("DG_BODIES_A: %d failed" % _failed)
	quit(_failed)


## All that can be wrong with one grown body: [walking, holding, rooms and bounds].
func _look(m: Dictionary, row: Dictionary, tag: Variant, bad: Array, held: Array, rooms: Array, big: Array) -> void:
	var w := walked(m, str(tag).begins_with("slope"))
	if not (w[0] as Array).is_empty():
		bad.append([tag, w[0]])
	if not (w[1] as Array).is_empty():
		held.append([tag, (w[1] as Array).size(), (w[1] as Array).slice(0, 3)])
	for h: Dictionary in m["hooks"]:
		if String(h["kind"]) == "inside" and not enclosed(m, h["pos"], bool(row.get("sky", false)), int(row.get("walls", 6))):
			rooms.append([tag, "no room at %s" % h["pos"]])
	var o := over(m)
	if o != "":
		big.append([tag, o])


func _kind(kind: String, row: Dictionary) -> void:
	var bad: Array = []
	var held: Array = []
	var rooms: Array = []
	var big: Array = []
	var small: Array = []
	var sizes: Array = []
	var share := 0.0
	var ms := 0.0
	var twins := 0
	var looks := {}
	for land: Array in row["lands"]:
		var plans := {}
		var szs := {}
		for sd in SEEDS:
			var m := grow(kind, sd, land)
			ms = maxf(ms, float(m["ms"]))
			plans[m["sdigest"]] = sd
			var e := extent(m)
			var s: Vector3 = e["size"]
			szs[s] = sd
			sizes.append(s)
			if bool(e["cut"]) or s.y < float(row["tall"][0]) or s.y > float(row["tall"][1]) or maxf(s.x, s.z) < float(row["wide"]):
				small.append([sd, land[0], s, e["cut"]])
			var c: PoiCanvas = m["canvas"]
			var d := c.vol.get_data()
			share = maxf(share, float(m["floaters"]) / float(d.size() - d.count(0)))
			_look(m, row, "%s %d" % [land[0], sd], bad, held, rooms, big)
			if looks.is_empty():
				looks[m["vdigest"]] = "as it stands"
		twins += SEEDS.size() * 2 - plans.size() - szs.size()
	# On falling ground its foot costs more; the contract bounds it on the flat.
	for sl: Vector2 in [Vector2(0.09, 0.0), Vector2(-0.04, -0.07)]:
		_look(grow(kind, SEEDS[0], row["lands"][0], {}, sl), row, "slope %s" % sl, bad, held, rooms, [])
	_ok("DA1", twins == 0, "%s: three of a kind differ in plan and size" % kind, sizes)
	_ok("DA2", small.is_empty(), "%s: as high and broad as it should be" % kind, small)
	_ok("DA3", share < 0.01, "%s: nothing floats" % kind, "%.4f swept" % share)
	_ok("DA4", bad.is_empty(), "%s: he walks to all it offers, on a slope too" % kind, bad)
	_ok("DA5", held.is_empty(), "%s: nothing holds him" % kind, held)
	_ok("DA8", big.is_empty(), "%s: within the contract's bounds everywhere" % kind, big if not big.is_empty() else "%.0f ms at most" % ms)
	bad = []
	big = []
	var dull: Array = []
	var ways: Array = []
	for st: String in ["intact", "occupied", "ruined", "abandoned"]:
		ways.append([st, {"state": st}])
	for g: String in row.get("gore", []):
		ways.append(["gore " + g, {"gore": g}])
	if bool(row.get("war", false)):
		ways.append(["war", {"facts": {"war": true, "famine": false, "prosperity": 1.0, "years": -1}}])
	for w2: String in row.get("marks", []):
		ways.append([w2, {"marks": {w2: true}}])
	if row.has("years"):
		ways.append(["years ago", {"facts": {"war": false, "famine": false, "prosperity": 1.0, "years": row["years"]}}])
	ways.append(["old", {"wear": 1.0}])
	ways.append(["new", {"wear": 0.0}])
	for w3: Array in ways:
		var m3 := grow(kind, SEEDS[0], row["lands"][0], w3[1])
		if looks.has(m3["vdigest"]) and String(w3[0]) not in ["intact", "occupied", "ruined", "abandoned"]:
			dull.append([w3[0], "looks", looks[m3["vdigest"]]])
		looks[m3["vdigest"]] = w3[0]
		_look(m3, row, w3[0], bad, bad, rooms, big)
	_ok("DA6", dull.is_empty() and bad.is_empty() and big.is_empty(), "%s: what becomes of it is seen, and he can walk it still" % kind, [dull, bad, big] if not (dull + bad + big).is_empty() else looks.values())
	_ok("DA7", rooms.is_empty(), "%s: a room is a room" % kind, rooms)


## Each look must see its fault.
func _plants() -> void:
	var land: Array = KINDS["kurgan"]["lands"][0]
	var m := grow("kurgan", 5, land)
	var c: PoiCanvas = m["canvas"]
	_ok("DA9", (walked(m)[0] as Array).is_empty(), "before the plants the kurgan is sound", walked(m)[0])
	var p: Vector3 = hook(m, "act:respects")["pos"]
	c.ring("stone", c.vi(p.x), c.vk(p.z), 17.0, 14.0, c.gy, c.gy + 20, 4)
	_ok("DA9", (walked(m)[0] as Array).any(func(b: Variant) -> bool: return str(b).begins_with("act:respects")), "planted: a hook walled in is caught")
	var m2 := grow("kurgan", 5, land)
	var c2: PoiCanvas = m2["canvas"]
	var v := c2.vi(-13.0)
	var w := c2.vk(12.0)
	for t in 12:
		# A ramp up to a well one falls into and does not come out of.
		c2.fill("stone", v - 6, c2.gy, w + 24 - t * 2, v + 6, c2.gy + t, w + 25 - t * 2)
	c2.ring("stone", v, w - 9, 11.0, 6.0, c2.gy, c2.gy + 11, 4)
	var pit: Array = walked(m2)
	_ok("DA9", not (pit[1] as Array).is_empty(), "planted: a pit he does not come out of is caught", (pit[1] as Array).size())
	var m3 := grow("kurgan", 5, land)
	var c3: PoiCanvas = m3["canvas"]
	var d: Vector3 = hook(m3, "dig")["pos"]
	c3.fill("stone", c3.vi(d.x), c3.gy, c3.vk(d.z), c3.vi(d.x), c3.gy, c3.vk(d.z))
	_ok("DA9", str(walked(m3)[0]).contains("dig covered"), "planted: a grave with something drawn over it is caught")
	c3.fill("stone", c3.cx, c3.gy, c3.cz, c3.cx, c3.sy - 1, c3.cz)
	_ok("DA9", bool(extent(m3)["cut"]), "planted: a body cut off by its canvas is caught")
	_ok("DA9", not enclosed(m3, Vector3(0.0, 0.0, 15.0), true), "planted: the open grass is no room")
	var fine := over(m3) == ""
	m3["faces"] = PackedVector3Array()
	var few := PackedVector3Array()
	few.resize(3)
	m3["faces"] = few
	var many := PackedVector3Array()
	many.resize((WALLS + 1) * 3)
	m3["faces"] = many
	_ok("DA9", fine and over(m3) != "", "planted: too many walls are caught")
