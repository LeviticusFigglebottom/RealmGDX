extends SceneTree
## Cloud Y, the bodies of the 88 kinds of place (game/world/pois/bodies, docs/cloud/y/BODIES.md): one test walks every kind that has
## one. Headless, no world, some seconds a kind. Each kind is grown for three seeds in three lands, and on a slope.
##   PB1  its row: one of the 88, of one lane only, a script with `draw`, words of the contract only, a spot inside its ground
##   PB2  it grows: something solid stands, its size is bounded (near 140 000 triangles, far 14 000, walls 24 000, 2.5 s), no hook is out of it
##   PB3  the same seed gives the same body on a worker; three seeds give three bodies
##   PB4  one can walk up to its spot from the front, and stand at each thing where an act is done and where somebody stands
##   PB5  its card: every choice is done at a thing (`act:<choice>`) or named in the row's `by_card`; no act that no card has
##   PB6  what is done there is seen: the body after an act is another than before
##   PB7  its people and beasts have their hook, and are known kinds
##   PB17 where a place leaves its ground alone the meadow's grass may grow (OwnGround.free_of), and nowhere through what stands there
##   PB18 ground trodden into the land as it lies is seen on rolling land (planted: the land read too coarsely, and the turf covers it)
##   PB20 what stands on a bank stands on it however it rises: the weir's hut, door and all, and the herds' trough
##   PB19 a place's smooth ground tells the shader where it is bare and of what (planted: a mesh that tells nothing; the page's turf was painted over it)
##   PB8  on falling ground nothing hangs: what stands on its floor goes down into the land
##   PB9  it lies with its front to its visitor, off the road, a few steps aside at the most (PoiBody.site)
##   PB11 it tells the ground it holds as the design's sites do (keep_rects, keep_clear): nature's set pieces and the woods keep off it
##   PB13 twenty seeds are twenty places: no two with nearly the same outline and heights (lead, 24 December); planted: a kind that
##        ... and its house, its yard and its height are each asked by themselves (the lead, 24 Dec)
##        ignores its seed
##   PB16 on a shore the earth bank ends at the water
##   PB15 windows: glass that is lit from dusk where somebody lives (PoiCanvas.pane), none in an empty house
##   PB14 the grass round it: short by its edge, longer by and by
##   PB12 a ground laid by worldgen (RegionDesign.places) is read as it is
##   PB10 the same looks catch planted faults: a stone on the spot, a floor with no foundation, an act of no card, an act nobody sees
## Run: godot --headless --path game --script res://tests/wild/test_place_bodies.gd [-- kinds=windmill,crypt lane=w layouts=1 from=9001]

const LANDS := [["temperate_meadow", "hearthfolk"], ["taiga", "fjordfolk"], ["desert_dunes", "wellfolk"]]
const NEAR_TRIS := 140000
const FAR_TRIS := 14000
const WALL_TRIS := 24000
const MAX_MS := 2500.0
const Green := preload("res://world/pois/bodies/poi_green.gd")
const KEYS: Array[String] = ["in_hill", "no_bank", "grass", "half", "height", "lay", "ground", "spot", "mouth", "seen", "found", "people", "beasts", "by_card", "passes", "bands", "fray", "deep", "road_lane_m", "relief", "tint", "sod", "earth", "crag", "crag_soft", "rock", "wet", "roofs", "tents", "script", "lane", "doc"]

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("test_place_bodies: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func tris(m: ArrayMesh) -> int:
	var n := 0
	for s in (m.get_surface_count() if m != null else 0):
		n += m.surface_get_array_index_len(s) / 3
	return n


## Can a man (0.5 m wide, 1.75 m high) stand at (x, z) with his feet within `up` of `foot` (metres over the floor)? The height his
## feet are at, or INF. His feet may be on the land or on anything drawn.
static func stands(c: PoiCanvas, land: PackedInt32Array, x: float, z: float, foot: float, up := 0.3, own: OwnGround = null) -> float:
	var i0 := c.vi(x)
	var k0 := c.vk(z)
	if i0 < 2 or k0 < 2 or i0 >= c.sx - 2 or k0 >= c.sz - 2:
		return foot                                     # past its ground: the open land
	var l := (land[i0 + k0 * c.sx] if not land.is_empty() else c.gy)
	if own:                                             # its own earth, a skin and no voxels
		l = maxi(l, c.gy + int(roundf(maxf(own.local_y(x, z), -100.0) * PoiCanvas.INV)))
	var from := c.vy(foot + up)
	var y := from
	while y > l and not _wide(c, i0, k0, y - 1):
		y -= 1
	for t in 14:
		if _wide(c, i0, k0, y + t):
			return INF
	return float(y - c.gy) * PoiCanvas.S


static func _wide(c: PoiCanvas, i: int, k: int, y: int) -> bool:
	for a in range(-1, 2):
		for b in range(-1, 2):
			if c.vol.get_voxel(i + a, y, k + b) != 0:
				return true
	return false


## From in front of it to its spot, in steps of a quarter metre: "" or where he is stopped.
static func way_in(kind: String, made: Dictionary) -> String:
	var c: PoiCanvas = made["canvas"]
	var spot := PoiBody.spot_of(kind)
	var foot := INF
	var z := maxf(PoiBody.half_of(kind).y + 1.0, float(c.sz - c.cz) / 8.0 - 0.75)      # from the foot of its bank, where it has one
	foot = 0.0 if (made["land"] as PackedInt32Array).is_empty() else PoiBody.land_at(made["spec"], spot.x, z)
	while z >= spot.y:
		var f := stands(c, made["land"], spot.x, z, foot, 0.55, made.get("own"))
		if f == INF:
			return "stopped %.2f m before its middle" % z
		foot = f
		z -= 0.25
	return ""


## Columns whose floor has something on it and air between it and the land.
static func hanging(made: Dictionary, open: bool) -> int:
	var c: PoiCanvas = made["canvas"]
	var land: PackedInt32Array = made["land"]
	var own: OwnGround = made.get("own")
	var n := 0
	for k in range(4, c.sz - 4):
		for i in range(4, c.sx - 4):
			var l := land[i + k * c.sx]
			if not open and l < c.gy - 1 and (c.vol.get_voxel(i, c.gy, k) != 0 or c.vol.get_voxel(i, c.gy - 1, k) != 0) and c.vol.get_voxel(i, l, k) == 0:
				if own:                                 # what goes down into the place's own earth does not hang either
					var b := c.gy if c.vol.get_voxel(i, c.gy - 1, k) == 0 else c.gy - 1
					while b > l and c.vol.get_voxel(i, b - 1, k) != 0:
						b -= 1
					if own.local_y((float(i - c.cx) + 0.5) * PoiCanvas.S, (float(k - c.cz) + 0.5) * PoiCanvas.S) >= float(b - c.gy) * PoiCanvas.S - 0.03:
						continue
				n += 1
	return n


## Its card's choices, by day and by night, in every state it can have: id -> true.
static func card_of(wp: WildPlaces, kind: String) -> Dictionary:
	var out := {}
	for hour: float in [12.0, 1.0]:
		for st: Dictionary in [{}, {"looted_until": 99}, {"laid_until": 99}, {"cleared_until": 99}]:
			for f: Dictionary in [{"occupied": true, "battle_years_ago": 1}, {"occupied": false, "prosperity": 0.0}]:
				for ch: Dictionary in wp.choices_of(kind, wp.states_of(kind, st, 5, hour, f)):
					out[String(ch["id"])] = not (ch.get("effect", {}) as Dictionary).is_empty()
	return out


static func acts_wrong(card: Dictionary, hooks: Array, by_card: Array) -> Array[String]:
	var out: Array[String] = []
	var got := {}
	for h: Dictionary in hooks:
		if String(h["kind"]).begins_with("act:"):
			got[String(h["kind"]).trim_prefix("act:")] = true
	for a: String in got:
		if not card.has(a):
			out.append("act:%s is no choice of its card" % a)
	for ch: String in card:
		if bool(card[ch]) and not got.has(ch) and ch not in by_card:
			out.append("nothing to do '%s' at" % ch)
	return out


static func grow(kind: String, seed_v: int, land: Array, slope := 0.0, more := {}) -> Dictionary:
	var spec := PoiBody.spec_of(kind, seed_v, land[0], land[1], more)
	spec["keep_canvas"] = true
	if slope > 0.0:
		var half := PoiBody.half_of(kind)
		spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(x: float, _z: float) -> float: return minf(0.0, (x - half.x) * slope))
	var m := PoiBody.make(spec)
	m["spec"] = spec
	return m


## Of a body on rolling land, known to it at n x n points: how many cells of trodden ground lie over the land as it truly is, and how many there are.
static func _trodden_seen(kind: String, n: int) -> Vector2i:
	var edge := 3.5 if kind == "fishing_weir" else 0.5      # where the kind's own water ends (EDGE of its script)
	var land := func(x: float, z: float) -> float: return clampf((z - edge) * 0.2, -1.5, 0.9) + 0.25 * sin(x * 0.55) * sin(z * 0.6)
	var spec := PoiBody.spec_of(kind, 11, LANDS[0][0], LANDS[0][1], {"water": 0.0})
	var reach := PoiBody.half_of(kind) + Vector2.ONE * PoiBody.RELIEF_PAST_M
	var known := PackedFloat32Array()
	for j in n:
		for i in n:
			known.append(land.call((float(i) / float(n - 1) * 2.0 - 1.0) * reach.x, (float(j) / float(n - 1) * 2.0 - 1.0) * reach.y))
	spec["relief"] = known
	var g: OwnGround = PoiBody.make(spec)["own"]
	var out := Vector2i.ZERO
	for b in g.nz:
		for a in g.nx:
			if g.m[b * g.nx + a] in [OwnGround.NONE, 254]:
				continue
			var x := g.x0 + (float(a) + 0.5) * OwnGround.CELL
			var z := g.z0 + (float(b) + 0.5) * OwnGround.CELL
			out.y += 1
			var over := g.local_y(x, z) - float(land.call(x, z))
			out.x += int(over > 0.0 and over < 0.1)
	return out


## Of shores that rise by `rise` m: how far the land lies over their `hook` at worst (m), and how many of these were asked.
static func _buried(kind: String, hook: String, rise: float) -> Vector2:
	var out := Vector2(-INF, 0.0)
	for sd in [11, 112, 213, 314, 415, 516]:
		var spec := PoiBody.spec_of(kind, sd, LANDS[0][0], LANDS[0][1], {"water": 0.0, "state": "occupied"})      # a door says where it is only where somebody lives
		var reach := PoiBody.half_of(kind) + Vector2.ONE * PoiBody.RELIEF_PAST_M
		var n := int(PoiBody.row(kind).get("relief", PoiBody.RELIEF))
		var known := PackedFloat32Array()
		for j in n:
			for i in n:
				known.append(clampf(((float(j) / float(n - 1) * 2.0 - 1.0) * reach.y - 3.5) * rise / 6.0, -1.5, rise))
		spec["relief"] = known
		for h: Dictionary in PoiBody.make(spec)["hooks"]:
			if String(h["kind"]) == hook:
				out = Vector2(maxf(out.x, PoiBody.land_at(spec, h["pos"].x, h["pos"].z) - h["pos"].y), out.y + 1.0)
	return out


## Cells of a place's ground whose mesh tells the shader what lies there, and all that were asked: bare ones among bare ones, turf among turf.
static func _told(g: OwnGround, arr: Array) -> Vector2i:
	var out := Vector2i.ZERO
	var uv2: Variant = arr[Mesh.ARRAY_TEX_UV2]
	var q := 0
	for b in g.nz:
		for a in g.nx:
			if g.m[b * g.nx + a] == OwnGround.NONE:
				continue
			q += 4
			var round_it := 0
			for k in 9:
				round_it += int(g._is_worn(a + k % 3 - 1, b + k / 3 - 1))
			if round_it != 0 and round_it != 9:
				continue
			out.y += 1
			if not uv2 is PackedVector2Array or (uv2 as PackedVector2Array).size() < q:
				continue
			var ok := true
			for k in 4:
				var t: Vector2 = uv2[q - 4 + k]
				ok = ok and t.x >= OwnGround.SKIN_UV and is_equal_approx(t.y, 1.0 if round_it == 9 else 0.0) and (round_it == 0 or int(t.x) == OwnGround.SKIN_UV + g.m[b * g.nx + a])
			out.x += int(ok)
	return out


func _run() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var only := String(a.get("kinds", "")).split(",", false)
	from_seed = int(a.get("from", "501"))
	var wp := WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL)))
	PoiBody.warm()
	var twice: Array[String] = []
	var seen := {}
	for lane in PoiBody.LANES:
		for k: String in PoiStyle._json(PoiBody.DIR + lane + ".json").get("kinds", {}):
			if seen.has(k):
				twice.append("%s: %s and %s" % [k, seen[k], lane])
			seen[k] = lane
	_gate("PB1", twice.is_empty(), "no kind has two bodies", ", ".join(twice))
	var n := 0
	for kind: String in PoiBody.rows().keys().filter(func(q: String) -> bool: return not q.contains(":")):       # "site:" is no kind of the 88 (what the camp leaves, cloud WE)
		if (not only.is_empty() and kind not in only) or (a.has("lane") and String(a["lane"]) != String(PoiBody.row(kind)["lane"])):
			continue
		n += 1
		if a.has("layouts"):                                 # only the question whether its seeds are places of their own
			_gate_layouts(kind)
			continue
		_one(kind, wp)
	_laid()
	var lit := []
	for st: String in ["intact", "abandoned"]:
		lit.append(int((PoiBody.make(PoiBody.spec_of("windmill", 11, "temperate_meadow", "hearthfolk", {"state": st, "keep_canvas": true}), false)["canvas"] as PoiCanvas).counts.get("pane", 0)))
	_gate("PB15", int(lit[0]) >= 2 and int(lit[1]) == 0, "where somebody lives the windows have their lit glass; an abandoned house has none", str(lit))
	# PB16: on a shore the bank stops at the water; the same body on the same fall without water has more earth about it.
	var shore := []
	for wtr: float in [NAN, -0.6]:
		var sp := PoiBody.spec_of("windmill", 11, "temperate_meadow", "hearthfolk", {"water": wtr, "keep_canvas": true})
		sp["relief"] = PoiBody.relief("windmill", Vector2.ZERO, 0.0, 0.0, func(_x: float, z: float) -> float: return minf(0.0, -(z + 9.0) * 0.14))
		var made16 := PoiBody.make(sp, false)
		var mc: PoiCanvas = made16["canvas"]
		var n16 := 0
		if made16.get("own"):                                # its earth is a skin: as many columns as lie under it
			n16 = int((made16["own"] as OwnGround).area / (PoiCanvas.S * PoiCanvas.S))
		for k in mc.sz:
			for i in mc.sx:
				n16 += int(mc.vol.get_column_top(i, k) >= 0)
		shore.append(n16)
	_gate("PB16", int(shore[1]) < int(shore[0]) - 200, "no earth is heaped into the water", str(shore))
	var by_edge := GroundCarpet._shorter([[Vector2(10, 5), 0.5, Vector2(6, 4)]], [], 10.0, 5.0)
	var half_way := GroundCarpet._shorter([[Vector2(10, 5), 0.0, Vector2(6, 4)]], [], 18.0, 5.0)
	var by_ring := GroundCarpet._shorter([], [Vector3(0, 0, 2.2)], 2.3, 0.0)
	_gate("PB14", by_edge < 0.33 and half_way > by_edge and half_way < 1.0 and by_ring < 0.4 and GroundCarpet._shorter([[Vector2(10, 5), 0.0, Vector2(6, 4)]], [], 30.0, 5.0) == 1.0
		and GroundCarpet._shorter([[Vector2(0, 0), 0.0, Vector2(0.8, 0.8)]], [], 1.0, 0.0) == 1.0, "the grass is short by a place and longer by and by; a hill of ants shortens none", "%.2f %.2f %.2f" % [by_edge, half_way, by_ring])
	_gate("PB0", n > 0, "bodies looked at", str(n))
	_planted(wp)


func _one(kind: String, wp: WildPlaces) -> void:
	var r := PoiBody.row(kind)
	var half := PoiBody.half_of(kind)
	var spot := PoiBody.spot_of(kind)
	var odd: Array[String] = []
	for k: String in r:
		if k not in KEYS:
			odd.append("unknown key " + k)
	if not wp.places.has(kind) or wp.registry_row(kind).is_empty() and String(r.get("lane", "")) != "u":      # lane u: the places war makes (WAR_PLACES.md)
		odd.append("none of the 88")
	if String(r.get("lay", "level")) not in PoiBody.LAYS:
		odd.append("lay")
	if absf(spot.x) > half.x or absf(spot.y) > half.y:
		odd.append("the spot is off its ground")
	if half.x > 24.0 or half.y > 24.0:
		odd.append("wider than 48 m")
	_gate("PB1", odd.is_empty(), kind + ": its row", ", ".join(odd))
	# Three seeds in three lands.
	var made: Array = []
	var big: Array[String] = []
	for i in 3:
		var m := grow(kind, 11 + i * 101, LANDS[i])
		made.append(m)
		var t := tris(m["mesh"])
		var f := tris(m["far"])
		for p: Dictionary in m["parts"]:
			t += tris(p["mesh"])
			f += tris(p["far"])
			if String(p.get("motion", "still")) not in PoiBody.MOTIONS or String(p.get("when", "always")) not in PoiBody.WHENS:
				big.append("part %s: a word the contract has not" % p["id"])
		var w := (m["faces"] as PackedVector3Array).size() / 3
		if t < 200 or w < 20 or t > NEAR_TRIS or f > FAR_TRIS or w > WALL_TRIS or float(m["ms"]) > MAX_MS:
			big.append("seed %d: near %d, far %d, walls %d, %.0f ms" % [i, t, f, w, m["ms"]])
		for h: Dictionary in m["hooks"]:
			var q: Vector3 = h["pos"]
			if absf(q.x) > half.x + 0.5 or absf(q.z) > half.y + 0.5:
				big.append("hook %s out of it" % h["kind"])
	_gate("PB2", big.is_empty(), kind + ": grows within its bounds", ", ".join(big) if not big.is_empty() else "%d near, %d far, %.0f ms" % [tris(made[0]["mesh"]), tris(made[0]["far"]), made[0]["ms"]])
	var grown := 0
	var room := 0
	for m: Dictionary in made:
		var g: OwnGround = m["free"] if m.get("free") != null else m.get("own")
		if g == null:
			continue
		var c: PoiCanvas = m["canvas"]
		for k in range(0, c.sz, 3):
			for i in range(0, c.sx, 3):
				var gap := g.world_gap(g.mid.x + (float(i - c.cx) + 0.5) * PoiCanvas.S, g.mid.y + (float(k - c.cz) + 0.5) * PoiCanvas.S)
				room += int(gap > 0.3)
				grown += int(gap > 0.3 and c.vol.get_voxel(i, c.gy + 6, k) != 0)
	_gate("PB17", grown == 0, kind + ": the meadow comes up to what stands there and not through it", "%d through, %d spots free" % [grown, room])
	if made[0].get("own") != null:
		var g: OwnGround = made[0]["own"]
		var sm := g.mesh()
		if sm != null:
			var arr := sm.surface_get_arrays(0)
			var told := _told(g, arr)
			arr[Mesh.ARRAY_TEX_UV2] = null
			var mute := _told(g, arr)
			_gate("PB19", told.y > 0 and told.x == told.y and mute.x == 0, kind + ": its ground tells the shader where it is bare", "%d of %d cells; planted, a mesh that tells nothing: %d" % [told.x, told.y, mute.x])
	if kind == "fishing_weir":
		var fine := _trodden_seen(kind, int(PoiBody.row(kind).get("relief", PoiBody.RELIEF)))
		var coarse := _trodden_seen(kind, PoiBody.RELIEF)
		_gate("PB18", fine.y > 300 and fine.x >= 0.9 * fine.y and coarse.x < 0.9 * coarse.y, kind + ": its trodden ground lies on the turf, and no step over it",
			"%d of %d cells seen; planted, the land read at %d points a side: %d of %d" % [fine.x, fine.y, PoiBody.RELIEF, coarse.x, coarse.y])
	if kind in ["fishing_weir", "waterhole"]:
		for rise: float in [0.9, 2.6, 3.4]:
			var hook := "door" if kind == "fishing_weir" else "act:help"
			var sill := _buried(kind, hook, rise)
			_gate("PB20", sill.y > 0.0 and sill.x < 0.3, kind + ": what stands on its bank is not buried where that rises %.1f m" % rise, "%d times %s, the land %.2f m over it at worst" % [int(sill.y), hook, sill.x])
	if kind == "waterhole":
		var seen := _trodden_seen(kind, int(PoiBody.row(kind).get("relief", PoiBody.RELIEF)))
		_gate("PB18", seen.y > 300 and seen.x >= 0.9 * seen.y, kind + ": its trodden ground lies on the turf, and no step over it", "%d of %d cells seen" % [seen.x, seen.y])
	var out: Array = [{}]
	var spec: Dictionary = (made[0]["spec"] as Dictionary).duplicate(true)
	WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(func() -> void: out[0] = PoiBody.make(spec)))
	var same: bool = out[0]["vdigest"] == made[0]["vdigest"]
	var shapes := {}
	for i in 3:                                          # in one land, so that it is the seed that tells them apart
		shapes[grow(kind, 11 + i * 101, LANDS[0])["sdigest"]] = true
	_gate("PB3", same and shapes.size() == 3, kind + ": its seed makes it", "worker the same: %s, %d of 3 differ" % [same, shapes.size()])
	_gate_layouts(kind)
	var shut: Array[String] = []
	for i in 3:
		var wi := way_in(kind, made[i])
		if wi != "":
			shut.append("seed %d %s" % [i, wi])
		for h: Dictionary in made[i]["hooks"]:
			var hk := String(h["kind"])
			var q: Vector3 = h["pos"]
			if (hk.begins_with("act:") or hk.begins_with("person:")) and stands(made[i]["canvas"], made[i]["land"], q.x, q.z, q.y, 0.3, made[i].get("own")) == INF:
				shut.append("seed %d no room at %s" % [i, hk])
	_gate("PB4", shut.is_empty(), kind + ": he can walk up to it and stand at its things", ", ".join(shut))
	var card := card_of(wp, kind)
	var wrong := acts_wrong(card, made[0]["hooks"], r.get("by_card", []))
	_gate("PB5", wrong.is_empty(), kind + ": its card is done at things", ", ".join(wrong))
	var unseen: Array[String] = []
	for h: Dictionary in made[0]["hooks"]:
		if String(h["kind"]).begins_with("act:") and not act_seen(kind, String(h["kind"]).trim_prefix("act:"), made[0]):
			unseen.append(String(h["kind"]))
	_gate("PB6", unseen.is_empty(), kind + ": what is done there is seen", ", ".join(unseen))
	var lost: Array[String] = []
	var kinds: Array = (made[0]["hooks"] as Array).map(func(h: Dictionary) -> String: return String(h["kind"]))
	for w: Dictionary in (r.get("people", []) as Array) + (r.get("beasts", []) as Array):
		if String(w["hook"]) not in kinds:
			lost.append(String(w["hook"]))
		if w.has("species") and not CreatureLibrary.has(String(w["species"])):
			lost.append("no such beast: " + String(w["species"]))
	_gate("PB7", lost.is_empty(), kind + ": its people and beasts have their place", ", ".join(lost))
	var hang := 0
	var stuck := ""
	for i in 2:
		var m := grow(kind, 11 + i * 101, LANDS[i], 0.12)
		hang += hanging(m, String(r.get("lay", "level")) == "open")
		stuck += way_in(kind, m)
	_gate("PB8", hang == 0 and stuck == "", kind + ": on falling ground nothing hangs, and he still walks up", "%d columns hang; %s" % [hang, stuck])
	var gr := SlopeGround.new()
	var lie := PoiBody.site(gr, kind, {"pos": Vector3(0, 0, half.y + 9.0)})
	var mid: Vector2 = lie["mid"]
	var back := (mid + PoiBody.turn(spot, float(lie["yaw"]))).distance_to(Vector2(0, half.y + 9.0))
	var bare := keeps_nothing(kind, PoiBody.keep_of(kind, lie, Vector2(0, half.y + 9.0)), lie)
	_gate("PB11", bare == "", kind + ": it tells what ground it holds (keep_rects, keep_clear)", bare)
	_gate("PB9", back < PoiBody.SHIFT_M + 0.01 and bool(lie["clear"]), kind + ": lies off the road, its spot where he comes to", "%.2f m off, clear %s" % [back, lie["clear"]])


## Does what it tells to keep cover it? "" or what is left out.
static func keeps_nothing(kind: String, keep: Dictionary, lie: Dictionary) -> String:
	if (keep["keep_rects"] as Array).is_empty() or (keep["keep_clear"] as Array).is_empty():
		return "it tells none"
	var half := PoiBody.half_of(kind)
	for q: Vector2 in [Vector2.ZERO, Vector2(half.x, 0) * 0.9, Vector2(-half.x, 0) * 0.9, Vector2(0, half.y) * 0.9, Vector2(0, -half.y) * 0.9, half * 0.98, half * -0.98, half * Vector2(0.98, -0.98), half * Vector2(-0.98, 0.98), PoiBody.spot_of(kind)]:
		var w: Vector2 = (lie["mid"] as Vector2) + PoiBody.turn(q, float(lie["yaw"]))
		if not (keep["keep_rects"] as Array).any(func(r: Rect2) -> bool: return r.has_point(w)):
			return "no rect holds %s" % q
		if not (keep["keep_clear"] as Array).any(func(k: Vector3) -> bool: return Vector2(k.x, k.y).distance_to(w) <= k.z):
			return "no circle holds %s" % q
	return ""


## A row as worldgen lays it (PLACES_GROUND.md) is taken as it lies.
func _laid() -> void:
	var g := {"kind": "windmill", "ground": "rise", "pos": Vector2(300, -40), "y": 12.5, "yaw": PI * 0.5, "back_m": 1.5, "water": "river", "water_y": 11.0, "water_at": Vector2(290, -40),
		"way": PackedVector2Array([Vector2(310, -40), Vector2(330, -40)]), "span_half": 6.0}
	var row := {"id": "wc:windmill:1_1", "poi": "windmill", "pos": Vector3(309, 12.5, -40), "ground": g}
	var lie := PoiBody.site(SlopeGround.new(), "windmill", row)
	var t := PoiBody.told(PoiBody.planned(row))
	var plain := PoiBody.told(PoiBody.planned({"pos": Vector3.ZERO, "ground": "rise"}))
	_gate("PB12", lie["mid"] == g["pos"] and float(lie["y"]) == 12.5 and float(lie["yaw"]) == PI * 0.5 and is_equal_approx(float(t["water"]), -1.5)
		and float(t["extras"]["span_half"]) == 6.0 and (t["way"][0] as Vector2).is_equal_approx(Vector2(0, 10)) and plain.is_empty(),
		"a ground worldgen laid is taken as it lies, its way in front; a row without one is not", "%s %s" % [lie, t])


const SEEDS := 20
const ALIKE := 0.86            # as much of two outlines and heights the same, metre by metre: one plan twice
const ALIKE_PAIRS := 2         # of 190 pairs: chance may bring two together

const TOP := Vector2i(-99, -99)      # in an outline: how high its highest thing is, in half metres

## What stands where, by the metre: cell -> how high (in steps of a metre and a half).
static func outline(kind: String, seed_v: int) -> Dictionary:
	var scr := load(String(PoiBody.row(kind)["script"])) as GDScript
	if scr.has_method(&"skin"):                               # a mesh of its own (the beasts' places): read from its walls
		return outline_of_faces(PoiBody.make(PoiBody.spec_of(kind, seed_v, LANDS[0][0], LANDS[0][1]), false)["faces"])
	var c: PoiCanvas = PoiBody.make(PoiBody.spec_of(kind, seed_v, LANDS[0][0], LANDS[0][1], {"only_canvas": true}), false)["canvas"]
	var out := {}
	var top := 0
	for k in range(4, c.sz - 4, 8):
		for i in range(4, c.sx - 4, 8):
			var t := -1
			for q: Vector2i in [Vector2i(0, 0), Vector2i(4, 0), Vector2i(0, 4), Vector2i(4, 4), Vector2i(2, 2)]:
				t = maxi(t, c.vol.get_column_top(mini(i + q.x, c.sx - 1), mini(k + q.y, c.sz - 1)))
			if t > c.gy + 1:                                 # what lies flat is no layout
				out[Vector2i(i / 8, k / 8)] = (t - c.gy) / 12
				top = maxi(top, t - c.gy)
	for p: Dictionary in c.plants:                       # its trees and bushes stand there as plants, not as voxels
		if String(p["kind"]).begins_with(Green.SMALL):
			continue
		var g := Green.grown(String(p["kind"]))
		if g.is_empty():
			continue
		var at: Transform3D = p["at"]
		var r := float(g["wide"]) * at.basis.x.length() * 0.8
		var t2 := int((at.origin.y + float(g["high"]) * at.basis.y.length()) * PoiCanvas.INV)
		for k in range(4, c.sz - 4, 8):
			for i in range(4, c.sx - 4, 8):
				if Vector2(float(i + 4 - c.cx) * PoiCanvas.S - at.origin.x, float(k + 4 - c.cz) * PoiCanvas.S - at.origin.z).length() < r and t2 > 1:
					out[Vector2i(i / 8, k / 8)] = maxi(int(out.get(Vector2i(i / 8, k / 8), 0)), t2 / 12)
		top = maxi(top, t2)
	out[TOP] = top / 4
	return out


## The same of a body that is no voxels: every triangle's highest point over the metres its corners and middle lie on.
static func outline_of_faces(f: PackedVector3Array) -> Dictionary:
	var out := {}
	var top := 0.0
	for t in range(0, f.size() - 2, 3):
		var y := maxf(f[t].y, maxf(f[t + 1].y, f[t + 2].y))
		if y < 0.25:
			continue
		top = maxf(top, y)
		for q: Vector3 in [f[t], f[t + 1], f[t + 2], (f[t] + f[t + 1] + f[t + 2]) / 3.0]:
			var c := Vector2i(floori(q.x), floori(q.z))
			out[c] = maxi(int(out.get(c, 0)), int(y / 1.5))
	out[TOP] = int(top * 2.0)
	return out


static func alike(a: Dictionary, b: Dictionary) -> float:
	var same := 0
	for q: Vector2i in a:
		same += int(q != TOP and b.has(q) and absi(int(b[q]) - int(a[q])) <= 1)
	return float(same) / float(maxi(a.size() - int(a.has(TOP)) + b.size() - int(b.has(TOP)) - same, 1))


static func twins(outs: Array) -> Array:
	var n := 0
	var most := 0.0
	var sum := 0.0
	for i in outs.size():
		for j in range(i + 1, outs.size()):
			var u := alike(outs[i], outs[j])
			sum += u
			most = maxf(most, u)
			n += int(u >= ALIKE)
	return [n, most, sum / float(maxi(outs.size() * (outs.size() - 1) / 2, 1))]


var from_seed := 501            # `from=<seed>`: the same question on twenty others, so that nothing is fitted to these

func _gate_layouts(kind: String) -> void:
	var outs: Array = []
	for i in SEEDS:
		outs.append(outline(kind, hash([kind, from_seed + i]) & 0xFFFFF))
	var t := twins(outs)
	var a := asked(outs)
	_gate("PB13", int(t[0]) <= ALIKE_PAIRS and String(a[3]) == "", kind + ": twenty seeds are twenty places",
		"%d of 190 pairs are one plan; most alike %.2f, on average %.2f; " % t + "house alike %.2f, yard alike %.2f, %d heights%s" % a)


## The lead's three questions (24 Dec, the windmill eight times): what stands tall, what lies about it, and how high it is, each by
## itself: on average no more than HOUSE_ALIKE and YARD_ALIKE of two houses and two yards the same, and HEIGHTS different heights, by the half metre.
## A kind that has no tall part, or nothing about it, is not asked for that one. [house, yard, heights, what fails]
const TALL := 2                # steps of a metre and a half: from here on it is the house, below it the yard
const HOUSE_ALIKE := 0.75
const YARD_ALIKE := 0.60
const HEIGHTS := 4

static func asked(outs: Array) -> Array:
	var houses: Array = []
	var yards: Array = []
	var tops := {}
	for o: Dictionary in outs:
		var h := {}
		var y := {}
		for q: Vector2i in o:
			if q == TOP:
				continue
			(h if int(o[q]) >= TALL else y)[q] = o[q]
		houses.append(h)
		yards.append(y)
		tops[int(o.get(TOP, 0))] = true
	var hs := houses.all(func(h: Dictionary) -> bool: return h.size() >= 4)
	var ys := yards.all(func(y: Dictionary) -> bool: return y.size() >= 4)
	var ha := float(twins(houses)[2]) if hs else 0.0
	var ya := float(twins(yards)[2]) if ys else 0.0
	var says := (" [one house]" if ha > HOUSE_ALIKE else "") + (" [one yard]" if ya > YARD_ALIKE else "") + (" [one height]" if hs and tops.size() < HEIGHTS else "")
	return [ha, ya, tops.size(), says]


static func act_seen(kind: String, choice: String, before: Dictionary, plant := false) -> bool:
	var marks := {"did": {} if plant else {choice: 0}}
	var after := grow(kind, 11, LANDS[0], 0.0, {"marks": marks})
	return after["vdigest"] != before["vdigest"]


## A road along z = far, the ground rising gently away from it.
class SlopeGround extends WildPlaces.Terrain:
	func height(_x: float, z: float) -> float:
		return -z * 0.05
	func road_edge(_x: float, z: float) -> float:
		return absf(z - 40.0) - 2.0


func _planted(wp: WildPlaces) -> void:
	var m := grow("windmill", 11, LANDS[0], 0.12)
	var c: PoiCanvas = m["canvas"]
	var spot := PoiBody.spot_of("windmill")
	var clean := way_in("windmill", m) == "" and hanging(m, false) == 0
	c.fill("stone", c.vi(spot.x) - 4, c.gy - 12, c.vk(spot.y) - 1, c.vi(spot.x) + 4, c.gy + 12, c.vk(spot.y) + 1)
	var stone := way_in("windmill", m) != ""
	c.clear(0, 2, 0, c.sx, c.gy - 1, c.sz)
	var hung := hanging(m, false) > 0
	var card := card_of(wp, "windmill")
	var act := not acts_wrong(card, [{"kind": "act:juggle"}], []).is_empty()
	var unseen := not act_seen("windmill", "help", grow("windmill", 11, LANDS[0]), true)
	var wm := PoiBody.half_of("windmill")
	var none := keeps_nothing("windmill", {"keep_rects": [], "keep_clear": []}, {"mid": Vector2.ZERO, "yaw": 0.0}) != "" \
		and keeps_nothing("windmill", {"keep_rects": [Rect2(-wm * 2.0, wm * 4.0)], "keep_clear": [Vector3(0, 0, minf(wm.x, wm.y) + 1.0)]}, {"mid": Vector2.ZERO, "yaw": 0.0}) != ""      # its corners open
	var one := outline("windmill", 11)
	none = none and int(twins([one, one, one])[0]) == 3 and String(asked([one, one, one])[3]).contains("one house") and String(asked([one, one, one])[3]).contains("one height")
	_gate("PB10", clean and stone and hung and act and unseen and none, "the same looks catch a stone on the spot, a floor on air, an act of no card, an act nobody sees, a body that keeps no ground, a kind that ignores its seed",
		"%s" % [[clean, stone, hung, act, unseen, none]])
