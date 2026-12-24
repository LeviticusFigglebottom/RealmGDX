extends SceneTree
## Cloud SK: what SK's eight strange places promise beyond the contract every body is held to (tests/wild/test_place_bodies.gd).
## Grown by seed, walked over in their own voxels; no world, about a minute.
##   SB1  the skyshard isle: a man goes up its stones from the ground to the turf and to the chest, for six seeds
##   SB2  the glass garden: the way runs through under the great fronds and out at the back, for six seeds
##   SB3  the mirage shrine: at noon nothing bars the way through its middle; in its hour it stands, he goes up to the bowl, and its
##        bell is a part that tolls when the rite is done
##   SB4  the mirage pool: walk forty metres at the lake and it is no nearer; when he sat and waited it is here
##   SB5  what turns climbs: the water of the falls, its drops and the vent's breath rise as their parts turn, and none sinks
##   SB6  each stands within the contract's bounds in its own land, in its hour too
##   SB8  he goes straight from his spot to each thing and from each to the next; no voxel and nobody of its own bars him
##   SB7  the same looks catch planted faults: a stone out of the stair, a wall across the garden, a lake that waits, a screw the
##        wrong way round
## Run: godot --headless --path game --script res://tests/sk/test_sk_bodies.gd

const T := preload("res://tests/wild/test_place_bodies.gd")
const Lake := preload("res://world/pois/bodies/sk/mirage_lake.gd")
const HOME := {"spore_shrine": "fungal_forest", "glass_garden": "obsidian_fields", "resonance_spire": "crystal_barrens", "skyshard_isle": "skyshard_reach",
	"inverted_waterfall": "skyshard_reach", "mirage_pool": "desert_dunes", "mirage_shrine": "desert_dunes", "sulfur_vent": "ashlands"}
const CLIMB := 1                          # voxels he steps up: a riser of two holds him in the living physics (Y)
const DROP := 6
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


## How a screw moves as its part turns: + up, - down. Its rows are matched after a small turn (Basis(axis, angle), as the stand turns it).
static func _climbs(kind: String, spec: Dictionary, p0: Dictionary) -> float:
	var p := PoiBody.part_of(p0)
	var scr: GDScript = load(String(PoiBody.row(kind)["script"]))
	var c := PoiCanvas.new(PoiStyle.make("", HOME[kind]), p["half"], float(p["height"]), float(p["footing"]), int(spec["seed"]), "intact", "low")
	scr.call(&"draw_part", String(p["id"]), c, spec)
	var b := Basis(Vector3.UP, 0.9 * signf(float(p.get("rate", 1.0))))
	var pts: Array[Vector3] = []
	var solid := {}
	for y in range(0, c.sy, 1):
		for k in c.sz:
			for i in c.sx:
				if c.vol.get_voxel(i, y, k) != 0:
					for e: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						solid[Vector3i(i - c.cx + e.x, y, k - c.cz + e.y)] = true
					if posmod(i * 7 + y * 3 + k * 5, 5) == 0:
						pts.append(Vector3(i - c.cx, y, k - c.cz))
	var best := 0
	var best_n := -1
	for lift in range(-10, 11):                          # lifted so far, the turned screw lies on the old one
		var n := 0
		for q in pts:
			var w := b * q
			if solid.has(Vector3i(roundi(w.x), roundi(q.y) - lift, roundi(w.z))):
				n += 1
		if n > best_n:
			best_n = n
			best = lift
	return float(best)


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
		if not _got_to(cd, _reach(cd), at, 0.6) or cd.vol.get_column_top(cd.cx, cd.cz) < cd.vy(4.0):
			no.append("seed %d: at dusk he does not come to the bowl" % i)
		if (noon["parts"] as Array).size() != 0 or not (dusk["parts"] as Array).any(func(p: Dictionary) -> bool: return p["motion"] == "toll" and p["on"] == "ritual"):
			no.append("seed %d: the bell" % i)
	_gate("SB3", no.is_empty(), "the shrine is there in its two hours, and at noon it is air", ", ".join(no))

	_gate("SB4", _nearest_lake(false) >= Lake.KEEP_M - 0.01 and _nearest_lake(true) < 1.0, "the lake keeps its distance till he waits for it", "%.1f m at the nearest, %.1f when it came" % [_nearest_lake(false), _nearest_lake(true)])

	no = []
	var n_t := 0
	for kind: String in ["inverted_waterfall", "sulfur_vent"]:
		for i in 3:
			var spec := PoiBody.spec_of(kind, 31 + i * 77, HOME[kind])
			for p: Dictionary in (load(String(PoiBody.row(kind)["script"])) as GDScript).call(&"parts", spec):
				n_t += 1
				var up := _climbs(kind, spec, p)
				if up <= 0.0:
					no.append("%s %d %s: %.0f" % [kind, i, p["id"], up])
	_gate("SB5", no.is_empty() and n_t >= 9, "what turns, climbs", "%d parts; %s" % [n_t, ", ".join(no)])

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

	var isle := _grow("skyshard_isle", 31)
	var ci: PoiCanvas = isle["canvas"]
	ci.clear(2, ci.vy(2.4), 2, ci.sx - 3, ci.vy(3.4), ci.sz - 3)
	var stopped := not _got_to(ci, _reach(ci), _hook(isle, "inside"))
	var gg := _grow("glass_garden", 31)
	var cg: PoiCanvas = gg["canvas"]
	cg.fill("stone", 2, cg.gy, cg.vk(3.5), cg.sx - 3, cg.gy + 20, cg.vk(3.5) + 2)
	var walled := not _got_to(cg, _reach(cg), _hook(gg, "act:ritual"), 0.5)
	var sp := PoiBody.spec_of("inverted_waterfall", 31, "skyshard_reach")
	var wrong: Dictionary = ((load(String(PoiBody.row("inverted_waterfall")["script"])) as GDScript).call(&"parts", sp) as Array)[0].duplicate()
	wrong["rate"] = -float(wrong["rate"])
	var barred := _grow("mirage_pool", 31)
	(barred["canvas"] as PoiCanvas).fill("stone", 2, (barred["canvas"] as PoiCanvas).gy, (barred["canvas"] as PoiCanvas).vk(6.4), 400, (barred["canvas"] as PoiCanvas).gy + 9, (barred["canvas"] as PoiCanvas).vk(6.4) + 2)
	_gate("SB7", stopped and walled and not _lines("mirage_pool", barred).is_empty() and _climbs("inverted_waterfall", sp, wrong) < 0.0 and _nearest_lake(true) < Lake.KEEP_M, "planted: a gap in the stair, a wall in the garden, water that turns back",
		"%s %s %.0f" % [stopped, walled, _climbs("inverted_waterfall", sp, wrong)])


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
