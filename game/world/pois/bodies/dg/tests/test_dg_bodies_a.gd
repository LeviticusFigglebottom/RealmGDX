extends SceneTree
## Lane DG's old graves, ruins and fields of the dead (data/surfacing/bodies/dg.json, docs/cloud/dg/BODIES_A.md):
##   DA1  the same spec gives the same voxels; three seeds differ in plan and in size, in every land it is grown in
##   DA2  it stands inside its canvas, as high and as broad as its row says, so that it is seen from 80 m
##   DA3  next to nothing is lost to the floater sweep, and nothing floats after it
##   DA4  a man walks from the way in to every hook of the row; where he can dig no voxel covers the ground
##   DA5  nowhere he comes to holds him
##   DA6  what was done to it is seen: every `used` word, every state, the gore knob
##   DA7  an `inside` has walls and a roof (or the open sky the row allows) and is come to
##   DA8  voxels and time stay in budget
##   DA9  planted: a hook walled in, a pit, a hanging stone, a covered grave, twins, a body out of bounds are each caught
## KINDS=a,b picks kinds, SEEDS=1,2,3 seeds. Exit code = failures.
## Run: godot --headless --path game --script res://world/pois/bodies/dg/tests/test_dg_bodies_a.gd

const Bodies := preload("res://world/pois/bodies/dg/dg_bodies_a.gd")
const Walk := preload("res://world/pois/bodies/dg/tests/dg_walk.gd")
const MAX_MS := 4000            # shared machine; the real figure is printed
const MAX_SOLID := 700000
## A sound, a creature's perch, what the set-piece symbols name for themselves: no place a man stands.
const NOT_STOOD_AT: Array[String] = ["crows", "carrion", "campfire", "loot", "offering", "graves", "watch", "beast"]

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(900)])


func _spec(kind: String, sd: int, land := 0, state := "", used := {}, gore := "low") -> Dictionary:
	var row: Dictionary = Bodies.rows()[kind]
	var l: Array = row["lands"][land]
	return {"kind": kind, "seed": sd, "state": state if state != "" else String(row["state"]), "culture": l[0], "biome": l[1], "used": used, "gore": gore}


## The extents of what stands: {x, y, z} in metres, and whether anything touches the canvas' edge.
static func _extent(c: PoiCanvas) -> Dictionary:
	var lo := Vector3i(99999, 0, 99999)
	var hi := Vector3i(-1, 0, -1)
	for k in range(0, c.sz):
		for i in range(0, c.sx):
			var t := c.vol.get_column_top(i, k)
			if t < c.gy:
				continue
			hi.y = maxi(hi.y, t + 1)
			if t < c.gy + 2:
				continue
			lo.x = mini(lo.x, i)
			lo.z = mini(lo.z, k)
			hi.x = maxi(hi.x, i)
			hi.z = maxi(hi.z, k)
	return {"size": Vector3(hi.x - lo.x + 1, hi.y - c.gy, hi.z - lo.z + 1) * PoiCanvas.S, "cut": hi.y >= c.sy - 2}


static func _covered(c: PoiCanvas, p: Vector3) -> bool:
	for dk in range(-3, 4):
		for di in range(-3, 4):
			if c.vol.get_column_top(c.vi(p.x) + di, c.vk(p.z) + dk) >= c.gy:
				return true
	return false


static func _hook(c: PoiCanvas, kind: String) -> Dictionary:
	for h: Dictionary in c.hooks:
		if String(h["kind"]) == kind:
			return h
	return {}


## [what is wrong with walking here]: hooks missing or out of reach, covered graves; and the places that hold him.
func _walked(c: PoiCanvas, row: Dictionary) -> Array:
	var w := Walk.new(c)
	var held := w.reach()
	var bad: Array = []
	for k: String in row["hooks"]:
		if _hook(c, k).is_empty():
			bad.append("no " + k)
	for h: Dictionary in c.hooks:
		var p: Vector3 = h["pos"]
		if String(h["kind"]) == "dig" and _covered(c, p):
			bad.append("dig covered at %s" % p.snapped(Vector3.ONE * 0.1))
		if String(h["kind"]) in NOT_STOOD_AT:
			continue
		if not w.came_to(p):
			bad.append("%s at %s" % [h["kind"], p.snapped(Vector3.ONE * 0.1)])
	return [bad, held.map(func(n: Vector3i) -> Vector3: return w.metres(n).snapped(Vector3.ONE * 0.1)), w.seen.size()]


func _enclosed(c: PoiCanvas, p: Vector3, open_sky: bool) -> bool:
	var i := c.vi(p.x)
	var k := c.vk(p.z)
	var y := c.vy(p.y) + 8
	var walls := 0
	for q in 8:
		var a := float(q) * TAU / 8.0
		for d in range(4, 48):
			var ii := i + int(cos(a) * float(d))
			var kk := k + int(sin(a) * float(d))
			if ii < 1 or kk < 1 or ii >= c.sx - 1 or kk >= c.sz - 1:
				break
			if c.vol.get_voxel(ii, y, kk) != 0:
				walls += 1
				break
	var roof := false
	for t in range(y, mini(y + 48, c.sy)):
		roof = roof or c.vol.get_voxel(i, t, k) != 0
	return walls >= 6 and (roof or open_sky)


func _run() -> void:
	await process_frame
	var only := OS.get_environment("KINDS")
	var kinds: Array = Array(only.split(",")) if only != "" else Bodies.rows().keys()
	var se := OS.get_environment("SEEDS")
	var seeds: Array = Array(se.split(",")).map(func(t: String) -> int: return int(t)) if se != "" else [5, 8, 31]
	for kind: String in kinds:
		_kind(kind, seeds)
	if only == "" or OS.get_environment("PLANTS") != "":
		_plants()
	print("DG_BODIES_A: %d failed" % _failed)
	quit(_failed)


func _kind(kind: String, seeds: Array) -> void:
	var row: Dictionary = Bodies.rows()[kind]
	var ms := 0
	var solid := 0
	var share := 0.0
	var again := 0
	var bad: Array = []
	var held: Array = []
	var small: Array = []
	var sizes: Array = []
	var twins := 0
	var first: PoiCanvas = null
	for land in (row["lands"] as Array).size():
		var digs := {}
		var szs := {}
		for sd: int in seeds:
			var t0 := Time.get_ticks_msec()
			var g := Bodies.grow(_spec(kind, sd, land))
			ms = maxi(ms, Time.get_ticks_msec() - t0)
			var c: PoiCanvas = g["canvas"]
			if first == null:
				first = c
			digs[c.structure_digest()] = sd
			solid = maxi(solid, int(g["solid"]))
			share = maxf(share, float(g["floaters"]) / maxf(float(g["solid"]), 1.0))
			again += c.sweep_floaters()
			var e := _extent(c)
			var s: Vector3 = e["size"]
			szs[s] = sd
			sizes.append(s)
			var b: Array = row["bounds"]
			if bool(e["cut"]) or s.y < float(b[0]) or s.y > float(b[1]) or maxf(s.x, s.z) < float(b[2]):
				small.append([sd, land, s, e["cut"]])
			var w := _walked(c, row)
			if not (w[0] as Array).is_empty():
				bad.append([sd, land, w[0]])
			if (w[1] as Array).size() > 0:
				held.append([sd, land, (w[1] as Array).size(), (w[1] as Array).slice(0, 4)])
			for h: Dictionary in c.hooks:
				if String(h["kind"]) == "inside" and not _enclosed(c, h["pos"], bool(row.get("open_sky", false))):
					bad.append([sd, land, "inside is no room"])
		twins += seeds.size() * 2 - digs.size() - szs.size()
	var same := (Bodies.grow(_spec(kind, seeds[0]))["canvas"] as PoiCanvas).voxel_digest() == first.voxel_digest()
	_ok("DA1", same and twins == 0, "%s: the same twice, three of a kind differ in plan and size" % kind, sizes)
	_ok("DA2", small.is_empty(), "%s: as high and broad as it should be" % kind, small)
	_ok("DA3", share < 0.01 and again == 0, "%s: nothing floats" % kind, "%.4f swept" % share)
	_ok("DA4", bad.is_empty(), "%s: he comes to all it offers%s" % [kind, " and what he digs is bare" if "dig" in row["hooks"] else ""], bad)
	_ok("DA5", held.is_empty(), "%s: nothing holds him" % kind, held)
	var dull: Array = []
	var inside_bad: Array = []
	var looks := {first.voxel_digest(): "as it stands"}
	var variants: Array = []
	for u: String in row["used"]:
		variants.append([u, _spec(kind, seeds[0], 0, "", {u: true})])
	for st: String in ["occupied", "abandoned", "ruined"]:
		if st != String(row["state"]):
			variants.append([st, _spec(kind, seeds[0], 0, st)])
	for go: String in row.get("gore", []):
		variants.append(["gore " + go, _spec(kind, seeds[0], 0, "", {}, go)])
	for v: Array in variants:
		var vc: PoiCanvas = Bodies.grow(v[1])["canvas"]
		var dg := vc.voxel_digest()
		if looks.has(dg):
			dull.append([v[0], "looks", looks[dg]])
		looks[dg] = v[0]
		var w2 := _walked(vc, row)
		if not (w2[0] as Array).is_empty() or not (w2[1] as Array).is_empty():
			inside_bad.append([v[0], w2[0], (w2[1] as Array).slice(0, 3)])
		for h2: Dictionary in vc.hooks:
			if String(h2["kind"]) == "inside" and not _enclosed(vc, h2["pos"], bool(row.get("open_sky", false))):
				inside_bad.append([v[0], "inside is no room"])
	_ok("DA6", dull.is_empty(), "%s: what was done to it is seen" % kind, dull if not dull.is_empty() else looks.values())
	_ok("DA7", inside_bad.is_empty(), "%s: he can walk it and stand inside in every state" % kind, inside_bad)
	_ok("DA8", ms <= MAX_MS and solid <= MAX_SOLID, "%s: in budget" % kind, "%d ms, %d voxels at most" % [ms, solid])


## Each check must see its fault.
func _plants() -> void:
	var row: Dictionary = Bodies.rows()["kurgan"]
	var c: PoiCanvas = Bodies.grow(_spec("kurgan", 5))["canvas"]
	_ok("DA9", (_walked(c, row)[0] as Array).is_empty(), "before the plants the kurgan is sound")
	var p: Vector3 = _hook(c, "respects")["pos"]
	c.ring("stone", c.vi(p.x), c.vk(p.z), 17.0, 14.0, c.gy, c.gy + 20, 4)
	_ok("DA9", (_walked(c, row)[0] as Array).any(func(b: Variant) -> bool: return str(b).begins_with("respects")), "planted: a hook walled in is caught")
	var c2: PoiCanvas = Bodies.grow(_spec("kurgan", 5))["canvas"]
	var v := c2.vi(-14.0)
	var w := c2.vk(12.0)
	for t in 12:
		# A ramp up to a well one falls into and does not come out of.
		c2.fill("stone", v - 6, c2.gy, w + 24 - t * 2, v + 6, c2.gy + t, w + 25 - t * 2)
	c2.ring("stone", v, w - 9, 11.0, 6.0, c2.gy, c2.gy + 11, 4)
	var pit: Array = _walked(c2, row)
	_ok("DA9", not (pit[1] as Array).is_empty(), "planted: a pit he does not come out of is caught", (pit[1] as Array).size())
	var c3: PoiCanvas = Bodies.grow(_spec("kurgan", 5))["canvas"]
	c3.fill("stone", 20, c3.gy + 30, 20, 24, c3.gy + 33, 24)
	_ok("DA9", c3.sweep_floaters() == 100, "planted: a hanging stone is caught", c3.removed_floaters)
	var d: Vector3 = _hook(c3, "dig")["pos"]
	c3.fill("stone", c3.vi(d.x), c3.gy, c3.vk(d.z), c3.vi(d.x), c3.gy, c3.vk(d.z))
	_ok("DA9", str(_walked(c3, row)[0]).contains("dig covered"), "planted: a grave with something drawn over it is caught")
	_ok("DA9", Bodies.grow(_spec("kurgan", 5))["canvas"].structure_digest() == Bodies.grow(_spec("kurgan", 5, 0, "", {"nothing": true}))["canvas"].structure_digest(),
		"planted: twins, and a word no body knows, have one digest")
	c3.fill("stone", c3.cx, c3.gy, c3.cz, c3.cx, c3.sy - 1, c3.cz)
	_ok("DA9", bool(_extent(c3)["cut"]), "planted: a body cut off by its canvas is caught")
	_ok("DA9", not _enclosed(c3, Vector3(0.0, 0.0, 16.0), true), "planted: the open grass is no room")
