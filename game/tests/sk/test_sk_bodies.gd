extends SceneTree
## Cloud SK: what SK's eight strange places promise beyond the contract every body is held to (tests/wild/test_place_bodies.gd).
## Grown by seed, walked over in their own voxels; no world, about a minute.
##   SB1  the skyshard isle: a man goes up its stones from the ground to the turf and to the chest, for six seeds
##   SB2  the glass garden: the way runs through under the great fronds and out at the back, for six seeds
##   SB3  the mirage shrine: at noon nothing bars the way through its middle; in its hour it stands, he goes up to the bowl, and its
##        bell is a part that tolls when the rite is done
##   SB4  the mirage pool: walk forty metres at the lake and it is no nearer; when he sat and waited it is here
##   SB5  what moves is no hanging block: water, steam and mirages are nodes of their own, without walls
##   SB6  each stands within the contract's bounds in its own land, in its hour too
##   SB8  he goes straight from his spot to each thing and from each to the next; no voxel and nobody of its own bars him
##   SB9  twenty of a kind: no two share their plan and outline, and each has a thing of its own to be told of
##   SB7  the same looks catch planted faults: a stone out of the stair, a wall across the garden, a lake that waits, twins
## Run: godot --headless --path game --script res://tests/sk/test_sk_bodies.gd

const T := preload("res://tests/wild/test_place_bodies.gd")
const Lake := preload("res://world/pois/bodies/sk/mirage_lake.gd")
const HOME := {"spore_shrine": "fungal_forest", "glass_garden": "obsidian_fields", "resonance_spire": "crystal_barrens", "skyshard_isle": "skyshard_reach",
	"inverted_waterfall": "skyshard_reach", "mirage_pool": "desert_dunes", "mirage_shrine": "desert_dunes", "sulfur_vent": "ashlands"}
const CLIMB := 1                          # voxels he steps up: a riser of two holds him in the living physics (Y)
const DROP := 6
const ALIKE := 0.80                       # two that share this much of their plan and outline must differ in what they are: another plan, another thing
const TWINS := 0.93                       # and none shares so much
const CELL := 2

var checks := 0
var fails := 0


func _initialize() -> void:
	PoiBody.warm()
	_run()
	print("sk_bodies: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _grow(kind: String, seed_v: int, more := {}) -> Dictionary:
	return T.grow(kind, seed_v, [HOME[kind], "hearthfolk"], 0.0, more)


static func _hook(made: Dictionary, kind: String) -> Vector3:
	for h: Dictionary in made["hooks"]:
		if String(h["kind"]) == kind:
			return h["pos"]
	return Vector3.INF


## Everywhere he can get to on foot from its front: cell -> the highest his feet were there, in voxels. (One height a cell but for
## the isle, where the turf lies over the hollow: keyed by the height's metre as well.)
static func _reach(c: PoiCanvas) -> Dictionary:
	var out := {}
	var start := Vector3i(c.cx, c.gy, c.sz - 4)
	var todo: Array[Vector3i] = [start]
	while not todo.is_empty():
		var p: Vector3i = todo.pop_back()
		for d: Vector2i in [Vector2i(CELL, 0), Vector2i(-CELL, 0), Vector2i(0, CELL), Vector2i(0, -CELL)]:
			var i := p.x + d.x
			var k := p.z + d.y
			if i < 4 or k < 4 or i >= c.sx - 4 or k >= c.sz - 4:
				continue
			var y := p.y + CLIMB
			while y > c.gy and y > p.y - DROP and not T._wide(c, i, k, y - 1):
				y -= 1
			if y <= p.y - DROP and y > c.gy:
				continue
			var free := true
			for t in 14:
				if T._wide(c, i, k, y + t):
					free = false
					break
			var key := Vector3i(i, y >> 3, k)
			if free and not out.has(key):
				out[key] = y
				todo.append(Vector3i(i, y, k))
	return out


static func _got_to(c: PoiCanvas, walked: Dictionary, at: Vector3, near := 1.2) -> bool:
	var q := Vector3(c.vi(at.x), c.vy(at.y), c.vk(at.z))
	for key: Vector3i in walked:
		if Vector2(key.x - q.x, key.z - q.z).length() < near * 8.0 and absf(float(walked[key]) - q.y) < 5.0:
			return true
	return false


## Its plan from above and its outline from the front, in cells of half a metre: what tells one place from another at a glance.
static func _look(m: Dictionary) -> Dictionary:
	var words: Array = (m["counts"] as Dictionary).keys().filter(func(q: String) -> bool: return q.contains(":"))
	words.sort()
	return {"cells": _cells(m), "is": words}


static func _cells(m: Dictionary) -> Dictionary:
	var c: PoiCanvas = m["canvas"]
	var out := {}
	for k in range(0, c.sz, 2):
		for i in range(0, c.sx, 2):
			var top := c.vol.get_column_top(i, k)
			if top > c.gy + 1:                              # what stands, not what lies
				out[Vector3i(i >> 2, 0, k >> 2)] = true
				for y in range(c.gy, top + 1, 4):
					out[Vector3i(i >> 2, 1 + ((y - c.gy) >> 2), -1)] = true
	return out


## How much two looks share: 1 the same.
static func _alike(a: Dictionary, b: Dictionary) -> float:
	var both := 0
	for q: Vector3i in a:
		both += int(b.has(q))
	return float(both) / maxf(float(a.size() + b.size() - both), 1.0)


static func _nearest_twins(looks: Array) -> Array:
	var best := [0.0, -1, -1]
	for a in looks.size():
		for b in range(a + 1, looks.size()):
			var s := _alike(looks[a]["cells"], looks[b]["cells"])
			if s >= ALIKE and s < TWINS and looks[a]["is"] != looks[b]["is"]:
				s = ALIKE - 0.001
			if s > float(best[0]):
				best = [s, a, b]
	return best


func _run() -> void:
	var no: Array[String] = []
	for i in 6:
		var m := _grow("skyshard_isle", 31 + i * 77)
		var c: PoiCanvas = m["canvas"]
		var w := _reach(c)
		for h: String in ["inside", "chest"]:
			if not _got_to(c, w, _hook(m, h)):
				no.append("seed %d: %s" % [i, h])
	_gate("SB1", no.is_empty(), "the isle is climbed by its stones", ", ".join(no))

	no = []
	for i in 6:
		var m := _grow("glass_garden", 31 + i * 77)
		var c: PoiCanvas = m["canvas"]
		var w := _reach(c)
		if not _got_to(c, w, _hook(m, "act:ritual"), 0.5):
			no.append("seed %d: the ring" % i)
		if not range(-20, 21).any(func(x: int) -> bool: return w.has(Vector3i(c.cx + x * CELL, c.gy >> 3, c.vk(-8.0) & ~1)) or w.has(Vector3i(c.cx + x * CELL, c.gy >> 3, c.vk(-8.0) | 1))):
			no.append("seed %d: the back" % i)
	_gate("SB2", no.is_empty(), "a way runs through the garden", ", ".join(no))

	no = []
	for i in 3:
		var noon := _grow("mirage_shrine", 31 + i * 77, {"band": PoiBody.band_at("mirage_shrine", 12.0)})
		var dusk := _grow("mirage_shrine", 31 + i * 77, {"band": PoiBody.band_at("mirage_shrine", 18.5)})
		var cn: PoiCanvas = noon["canvas"]
		var cd: PoiCanvas = dusk["canvas"]
		for x in range(-16, 17):
			for z in range(-16, 17):
				if cn.vol.get_column_top(cn.cx + x, cn.cz + z) > cn.gy + 1:
					no.append("seed %d: something stands there at noon" % i)
					break
		var at := _hook(dusk, "act:ritual")
		if not _got_to(cd, _reach(cd), at, 0.6) or cd.vol.get_column_top(cd.cx, cd.cz) < cd.vy(3.0):
			no.append("seed %d: at dusk he does not come to the bowl" % i)
		if (noon["parts"] as Array).any(func(p: Dictionary) -> bool: return p["id"] != "likeness") or not (dusk["parts"] as Array).any(func(p: Dictionary) -> bool: return p["motion"] == "toll" and p["on"] == "ritual"):
			no.append("seed %d: the bell" % i)
	_gate("SB3", no.is_empty(), "the shrine is there in its two hours, and at noon it is air", ", ".join(no))

	_gate("SB4", _nearest_lake(false) >= Lake.KEEP_M - 0.01 and _nearest_lake(true) < 1.0, "the lake keeps its distance till he waits for it", "%.1f m at the nearest, %.1f when it came" % [_nearest_lake(false), _nearest_lake(true)])

	no = []
	var live := 0
	for kind: String in ["inverted_waterfall", "sulfur_vent", "mirage_pool", "mirage_shrine"]:
		var spec := PoiBody.spec_of(kind, 31, HOME[kind])
		var made := PoiBody.make(spec, false)
		for p: Dictionary in made["parts"]:
			if String(p.get("id", "")) in ["isle", "bell"]:
				continue
			live += 1
			var node: Variant = (load(String(PoiBody.row(kind)["script"])) as GDScript).call(&"node_part", String(p["id"]), spec) if bool(p.get("node", false)) else null
			if not (node is Node3D) or not (node as Node3D).find_children("*", "CollisionObject3D", true, false).is_empty():
				no.append("%s %s" % [kind, p["id"]])
			if node is Node3D:
				(node as Node3D).free()
	var rope := (load("res://world/pois/bodies/sk/live.gd") as GDScript).call(&"rising", 9.0, 0.9, 0.0, 0.4) as MeshInstance3D
	var box := rope.mesh.get_aabb()
	rope.free()
	_gate("SB5", no.is_empty() and live == 4 and box.position.y < 0.05 and box.end.y > 8.95, "water, steam and what hot air shows are sheets and puffs, no voxels, and bar nobody", "%d parts, the rope from %.1f to %.1f m; %s" % [live, box.position.y, box.end.y, ", ".join(no)])

	no = []
	for kind: String in HOME:
		for i in 2:
			for band in (PoiBody.row(kind).get("bands", []) as Array).size() + 1:
				var m := _grow(kind, 31 + i * 77, {"band": band - 1})
				var tris := T.tris(m["mesh"])
				for p: Dictionary in m["parts"]:
					tris += T.tris(p["mesh"])
				if tris > T.NEAR_TRIS or T.tris(m["far"]) > T.FAR_TRIS or (m["faces"] as PackedVector3Array).size() / 3.0 > T.WALL_TRIS:
					no.append("%s seed %d band %d: %d near, %d walls" % [kind, i, band - 1, tris, (m["faces"] as PackedVector3Array).size() / 3])
	_gate("SB6", no.is_empty(), "each keeps the bounds in its own land", ", ".join(no))

	no = []
	for kind: String in HOME:
		for i in 6:
			var m := _grow(kind, 31 + i * 77)
			for bad: String in _lines(kind, m):
				no.append("%s seed %d %s" % [kind, i, bad])
	_gate("SB8", no.is_empty(), "he goes straight from his spot to each thing, and from each to the next, and nobody stands in the way", ", ".join(no))

	no = []
	var told: Array[String] = []
	for kind: String in HOME:
		var looks: Array = []
		var things := {}
		for i in 20:
			var m := _grow(kind, 1000 + i, {"band": 0} if kind == "mirage_shrine" else {})
			looks.append(_look(m))
			for q: String in (m["counts"] as Dictionary):
				if q.begins_with("oddity:"):
					things[q] = int(things.get(q, 0)) + 1
		var tw := _nearest_twins(looks)
		told.append("%s %.2f" % [kind, tw[0]])
		if float(tw[0]) >= ALIKE or things.size() < 4:
			no.append("%s: %d and %d share %.2f; things of its own %s" % [kind, tw[1], tw[2], tw[0], things])
	_gate("SB9", no.is_empty(), "twenty of a kind are twenty places: no two with the same plan and outline, each with a thing of its own", ", ".join(no) if not no.is_empty() else "most alike: " + ", ".join(told))

	var isle := _grow("skyshard_isle", 31)
	var ci: PoiCanvas = isle["canvas"]
	ci.clear(2, ci.vy(2.4), 2, ci.sx - 3, ci.vy(3.4), ci.sz - 3)
	var stopped := not _got_to(ci, _reach(ci), _hook(isle, "inside"))
	var gg := _grow("glass_garden", 31)
	var cg: PoiCanvas = gg["canvas"]
	cg.fill("stone", 2, cg.gy, cg.vk(3.5), cg.sx - 3, cg.gy + 20, cg.vk(3.5) + 2)
	var walled := not _got_to(cg, _reach(cg), _hook(gg, "act:ritual"), 0.5)
	var twins: float = _nearest_twins([_look(_grow("resonance_spire", 31)), _look(_grow("resonance_spire", 31))])[0]
	var barred := _grow("mirage_pool", 31)
	(barred["canvas"] as PoiCanvas).fill("stone", 2, (barred["canvas"] as PoiCanvas).gy, (barred["canvas"] as PoiCanvas).vk(6.4), 400, (barred["canvas"] as PoiCanvas).gy + 9, (barred["canvas"] as PoiCanvas).vk(6.4) + 2)
	_gate("SB7", stopped and walled and not _lines("mirage_pool", barred).is_empty() and twins >= ALIKE and _nearest_lake(true) < Lake.KEEP_M, "planted: a gap in the stair, a wall in the garden, a bar before the seats, one place built twice",
		"%s %s %.2f" % [stopped, walled, twins])


## The straight ways between a body's spot and its acts, and from act to act, that something bars.
static func _lines(kind: String, m: Dictionary) -> Array[String]:
	var spot := PoiBody.spot_of(kind)
	var at := {"spot": Vector3(spot.x, 0, spot.y)}
	var folk: Array[Vector3] = []
	for h: Dictionary in m["hooks"]:
		if String(h["kind"]).begins_with("act:"):
			at[h["kind"]] = h["pos"]
		elif String(h["kind"]).begins_with("person:") or String(h["kind"]).begins_with("beast:"):
			folk.append(h["pos"])
	var out: Array[String] = []
	for a: String in at:
		for b: String in at:
			if a >= b:
				continue
			var p: Vector3 = at[a]
			var q: Vector3 = at[b]
			var n := maxi(ceili(p.distance_to(q) / 0.125), 1)
			var foot := p.y
			for s in n + 1:
				var w := p.lerp(q, float(s) / float(n))
				var f: float = T.stands(m["canvas"], m["land"], w.x, w.z, foot, 0.3 if s == 0 else 0.13)
				if f == INF or folk.any(func(x: Vector3) -> bool: return absf(x.y - foot) < 1.5 and Vector2(x.x - w.x, x.z - w.z).length() < 0.8):
					out.append("%s to %s at (%.1f, %.1f)" % [a, b, w.x, w.z])
					break
				foot = f
	return out


## He walks straight at the lake from twenty metres before its bed to twenty behind it: how near was it ever?
static func _nearest_lake(came: bool) -> float:
	var way := Vector2(0, -1)
	var best := INF
	for s in 81:
		var eye := Vector2(0.3, 20.0 - 0.5 * float(s))
		var put := Lake.place(eye, way, came)
		way = put["way"]
		best = minf(best, eye.distance_to(put["at"]))
	return best
