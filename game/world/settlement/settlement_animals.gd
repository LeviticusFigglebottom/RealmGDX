class_name SettlementAnimals
extends Node3D
## The tame animals of the outlying settlements (docs/slice/b1/SETTLEMENTS.md section 15): sheep in a fold, oxen behind
## the granary, horses and a mule beside the inn, hens, a pig and a cat in the yards, a dog about the centre. Which
## animals a place has, and where they are kept, is data (data/world/settlement_animals.json, by trade, centre piece
## and building type); the pens come from the settlement record (its buildings, fields and centre pieces).
##
## They live through the same YardAnimals and creature kit as Belorgard's (one YardAnimals per settlement, its flocks
## fenced to their pens, its walls given as a keep-out), and only while their settlement is live: the SettlementCrowd's
## live flag when there is one, else SettlementPeople.lod with the crowd's own ranges. Asleep, a settlement costs one
## distance check a frame; its animals are freed. Caps (data "caps"): at most `animals_per_settlement` animals and
## `species_per_settlement` species (one draw call each) a settlement, and only the `settlements_with_animals` live
## settlements nearest a viewer have theirs at once. Viewers are every player slot (AiDirector's threat rows).

const DATA_REL := "world/settlement_animals.json"
const S_PLAN := RealmRng.STREAM_MON_BESTIARY
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")

static var _cache := {}
static var _mutex := Mutex.new()


class Herd extends RefCounted:
	var idx := 0
	var rec: Dictionary = {}
	var live := false
	var dist := INF
	var flocks: Array = []           # the plan, made on first wake (pure: same record and seed, same flocks)
	var planned := false
	var yard: YardAnimals = null


var world: Object = null
var clock: ValleyClock = null
var crowd: SettlementCrowd = null
var seed_val := 1
var visuals := true
var herds: Array = []
var caps := {"animals_per_settlement": 24, "species_per_settlement": 8, "settlements_with_animals": 2}
var counts := {"live": 0, "with_animals": 0, "animals": 0, "drawn": 0, "species": 0}

var _habits: Dictionary = {}
var _torn_down := false


static func data() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = data_q124()
	ValleyLife.QE("settlement_animals.data", _qt)
	return _qr


static func data_q124() -> Dictionary:
	_mutex.lock()
	var key := DataRoot.path(DATA_REL)
	var hit: Variant = _cache.get(key)
	_mutex.unlock()
	if hit is Dictionary:
		return hit
	var v: Variant = DataRoot.load_json(DATA_REL)
	var d: Dictionary = v if v is Dictionary else {}
	_mutex.lock()
	_cache[key] = d
	_mutex.unlock()
	return d


static func clear_cache() -> void:
	var _qt := ValleyLife.QB()
	clear_cache_q124()
	ValleyLife.QE("settlement_animals.clear_cache", _qt)


static func clear_cache_q124() -> void:
	_mutex.lock()
	_cache.clear()
	_mutex.unlock()


## `design`: the region's RegionDesign. `opts`: AiDirector's common options (visuals) plus `crowd` (the
## SettlementCrowd whose live flags these follow; null: own lod check).
func setup(p_world: Object, p_clock: ValleyClock, design: Object, opts: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	setup_q124(p_world, p_clock, design, opts)
	ValleyLife.QE("settlement_animals.setup", _qt)


func setup_q124(p_world: Object, p_clock: ValleyClock, design: Object, opts: Dictionary = {}) -> void:
	name = "SettlementAnimals"
	world = p_world if (p_world != null and is_instance_valid(p_world)) else null
	clock = p_clock
	crowd = opts.get("crowd", null) as SettlementCrowd
	seed_val = int(design.get(&"seed_val")) if design != null else 1
	visuals = bool(opts.get("visuals", true))
	var doc := data()
	caps.merge(doc.get("caps", {}) as Dictionary, true)
	_habits = habits_of(doc)
	var recs: Array = design.get(&"settlement_recs") if design != null else []
	for i in recs.size():
		var h := Herd.new()
		h.idx = i
		h.rec = recs[i]
		herds.append(h)


## The habits of the data with `like` resolved against data/ai/yard_animals.json.
static func habits_of(doc: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = habits_of_q124(doc)
	ValleyLife.QE("settlement_animals.habits_of", _qt)
	return _qr


static func habits_of_q124(doc: Dictionary) -> Dictionary:
	var base: Dictionary = AiData.load_doc("yard_animals").get("habits", {}) as Dictionary
	var out := {}
	var mine: Dictionary = doc.get("habits", {}) as Dictionary
	for k: String in mine:
		var h: Dictionary = mine[k]
		var like := String(h.get("like", ""))
		var m: Dictionary = (base.get(like, {}) as Dictionary).duplicate(true) if like != "" else {}
		for kk: String in h:
			if kk != "like":
				m[kk] = h[kk]
		out[k] = m
	return out


func teardown() -> void:
	var _qt := ValleyLife.QB()
	teardown_q124()
	ValleyLife.QE("settlement_animals.teardown", _qt)


func teardown_q124() -> void:
	if _torn_down:
		return
	_torn_down = true
	for h: Herd in herds:
		_sleep(h)
	herds.clear()
	world = null
	clock = null
	crowd = null


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q124()
	ValleyLife.QE("settlement_animals._exit_tree", _qt)


func _exit_tree_q124() -> void:
	teardown()


# ------------------------------------------------------------------ tick

## `threats`: [{pos: Vector3, gait}], one row a player slot (AiDirector's rows for WildlifeHerds and YardAnimals).
func tick(dt: float, threats: Array) -> void:
	var _qt := ValleyLife.QB()
	tick_q124(dt, threats)
	ValleyLife.QE("settlement_animals.tick", _qt)


func tick_q124(dt: float, threats: Array) -> void:
	if _torn_down:
		return
	var pts: Array = []
	for th: Variant in threats:
		if th is Dictionary and (th as Dictionary).get("pos", null) is Vector3:
			pts.append((th as Dictionary)["pos"])
	# Level of detail: O(settlements), the crowd's flags (or the same rule with its ranges).
	var live: Array = []
	for h: Herd in herds:
		if crowd != null and h.idx < crowd.towns.size():
			var tw: SettlementCrowd.Town = crowd.towns[h.idx]
			h.live = tw.live or tw.waking            # the frame it is wanted in, not when its last resident is up
		else:
			h.live = SettlementPeople.lod(h.rec, pts, SettlementCrowd.DROP_M if h.live else SettlementCrowd.LIVE_M) == "live"
		if h.live:
			h.dist = _near(h.rec, pts)
			live.append(h)
		elif h.yard != null:
			_sleep(h)
	# Only the nearest live ones have their animals (ties by index: same on every machine).
	live.sort_custom(func(a: Herd, b: Herd) -> bool: return a.dist < b.dist or (a.dist == b.dist and a.idx < b.idx))
	var keep := int(caps["settlements_with_animals"])
	for i in live.size():
		var h: Herd = live[i]
		if i >= keep:
			if h.yard != null:
				_sleep(h)
	var woke := false
	for i in mini(keep, live.size()):
		var h: Herd = live[i]
		if h.yard == null and not woke:
			_wake(h)
			woke = true                 # one settlement's animals built a frame
	var c := {"live": live.size(), "with_animals": 0, "animals": 0, "drawn": 0, "species": 0}
	for h: Herd in herds:
		if h.yard == null:
			continue
		h.yard.tick(dt, threats)
		c["with_animals"] += 1
		c["animals"] += h.yard.beasts.size()
		c["drawn"] += int(h.yard.counts.get("drawn", 0))
		c["species"] += h.yard.drawn_mesh_count()
	counts = c


static func _near(rec: Dictionary, pts: Array) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _near_q124(rec, pts)
	ValleyLife.QE("settlement_animals._near", _qt)
	return _qr


static func _near_q124(rec: Dictionary, pts: Array) -> float:
	var c: Vector2 = rec["pos"]
	var d := INF
	for p: Vector3 in pts:
		d = minf(d, c.distance_to(Vector2(p.x, p.z)))
	return d


func _wake(h: Herd) -> void:
	var _qt := ValleyLife.QB()
	_wake_q124(h)
	ValleyLife.QE("settlement_animals._wake", _qt)


func _wake_q124(h: Herd) -> void:
	if not h.planned:
		h.flocks = plan(h.rec, seed_val)
		h.planned = true
	var ctx := clear_of(h.rec)
	for f: Dictionary in h.flocks:
		(ctx["avoid"] as Array).append_array(f.get("avoid", []))
	var y := YardAnimals.new()
	y.name = "Animals_%s" % String(h.rec["id"])
	add_child(y)
	y.setup(world, clock, null, {"world_seed": seed_val, "visuals": visuals, "settlement": String(h.rec["id"]), "flocks": h.flocks, "habits": _habits,
		"keep_out": func(p: Vector2) -> bool: return SettlementAnimals.blocked(ctx, p, [], false), "trunks": _trunks_round(h.rec)})
	h.yard = y


func _sleep(h: Herd) -> void:
	var _qt := ValleyLife.QB()
	_sleep_q124(h)
	ValleyLife.QE("settlement_animals._sleep", _qt)


func _sleep_q124(h: Herd) -> void:
	if h.yard == null:
		return
	if is_instance_valid(h.yard):
		h.yard.teardown()
		if h.yard.get_parent() != null:
			h.yard.get_parent().remove_child(h.yard)
		h.yard.free()
	h.yard = null


## The trees round a settlement, from the overworld's 32 m cells that cover it (not every tree of the world).
func _trunks_round(rec: Dictionary) -> PackedVector2Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedVector2Array = _trunks_round_q124(rec)
	ValleyLife.QE("settlement_animals._trunks_round", _qt)
	return _qr


func _trunks_round_q124(rec: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	var ow: Variant = world.get(&"overworld") if world != null else null
	var all: Variant = (ow as Object).get(&"_tree_hash") if ow is Object else null
	if not (all is Dictionary):
		return out
	var c: Vector2 = rec["pos"]
	var r := float(rec.get("radius", 80.0)) + 16.0
	var lo := Vector2i(floori((c.x - r) / 32.0), floori((c.y - r) / 32.0))
	var hi := Vector2i(floori((c.x + r) / 32.0), floori((c.y + r) / 32.0))
	for cells: Dictionary in (all as Dictionary).values():
		for cx in range(lo.x, hi.x + 1):
			for cz in range(lo.y, hi.y + 1):
				var list: Variant = cells.get(Vector2i(cx, cz), null)
				if list is Array:
					for xf: Transform3D in list:
						out.append(Vector2(xf.origin.x, xf.origin.z))
	return out


## The yards that are awake now (AiDirector hands them to CreatureVoices, so these animals are heard too).
func yards() -> Array[YardAnimals]:
	var _qt := ValleyLife.QB()
	var _qr: Array[YardAnimals] = yards_q124()
	ValleyLife.QE("settlement_animals.yards", _qt)
	return _qr


func yards_q124() -> Array[YardAnimals]:
	var out: Array[YardAnimals] = []
	for h: Herd in herds:
		if h.yard != null and is_instance_valid(h.yard):
			out.append(h.yard)
	return out


func drawn_mesh_count() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = drawn_mesh_count_q124()
	ValleyLife.QE("settlement_animals.drawn_mesh_count", _qt)
	return _qr


func drawn_mesh_count_q124() -> int:
	var n := 0
	for h: Herd in herds:
		if h.yard != null:
			n += h.yard.drawn_mesh_count()
	return n


## Every animal standing now: [{settlement, species, flock, pos: Vector2, y, home: Vector2, radius}] (the tests).
func animals() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = animals_q124()
	ValleyLife.QE("settlement_animals.animals", _qt)
	return _qr


func animals_q124() -> Array:
	var out: Array = []
	for h: Herd in herds:
		if h.yard == null:
			continue
		for b: YardAnimals.Beast in h.yard.beasts:
			out.append({"settlement": String(h.rec["id"]), "species": b.species, "pos": b.pos, "y": b.y, "home": b.home,
				"radius": b.radius, "ring": b.ring})
	return out


# ------------------------------------------------------------------ the plan (pure)

## The flocks of a settlement, YardAnimals' flock rows: {id, species, n, coats, at, radius_m, habit, ring, rule}.
## Pure: the record, the data and the seed.
static func plan(rec: Dictionary, seed_v: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = plan_q124(rec, seed_v)
	ValleyLife.QE("settlement_animals.plan", _qt)
	return _qr


static func plan_q124(rec: Dictionary, seed_v: int) -> Array:
	var doc := data()
	var cp: Dictionary = doc.get("caps", {}) as Dictionary
	var cap_n := int(cp.get("animals_per_settlement", 24))
	var cap_sp := int(cp.get("species_per_settlement", 8))
	var ent := int(doc.get("entity_base", 4900)) * 100000 + RealmRng.hash_string(String(rec["id"])) % 100000
	var ctx := clear_of(rec)
	var crot := centre_rot(rec)
	var out: Array = []
	var species := {}
	var total := 0
	var rules: Array = doc.get("rules", []) as Array
	for ri in rules.size():
		var rule: Dictionary = rules[ri]
		if not matches(rule.get("when", {}) as Dictionary, rec):
			continue
		var sp := String(rule["species"])
		if not species.has(sp) and species.size() >= cap_sp:
			continue
		var pen: Dictionary = rule.get("pen", {}) as Dictionary
		var spots := _spots(rec, pen, crot, seed_v, ent, ri)
		var per := int(pen.get("per", 1))
		var used := 0
		for ti in spots.size():
			if used >= per or total >= cap_n:
				break
			var nn: Array = rule.get("n", [1, 1]) as Array
			var n := RealmRng.draw_int_range(seed_v, ent, S_PLAN, ri * 64 + ti, 0, int(nn[0]), int(nn[1]))
			n = mini(n, cap_n - total)
			if n <= 0:
				break
			var sd: Dictionary = spots[ti]
			var at: Variant = _fit(ctx, sd, float(pen.get("radius_m", 3.0)), bool(pen.get("streets_ok", false)))
			if at == null:
				continue
			var a: Array = at
			var coats: Array = (rule.get("coats", []) as Array).duplicate()
			if not coats.is_empty():
				var k := RealmRng.draw_int_range(seed_v, ent, S_PLAN, 5000 + ri * 64 + ti, 0, 0, coats.size() - 1)
				coats = coats.slice(k) + coats.slice(0, k)
			out.append({"id": "%s/%s/%d" % [String(rec["id"]), String(rule["id"]), ti], "rule": String(rule["id"]),
				"species": sp, "n": n, "coats": coats, "at": a[0], "radius_m": a[1], "habit": String(rule.get("habit", "fowl")),
				"ring": true, "avoid": sd.get("avoid", [])})
			(ctx["pens"] as Array).append(Vector3((a[0] as Vector2).x, (a[0] as Vector2).y, a[1]))
			for av: Vector3 in sd.get("avoid", []):
				(ctx["avoid"] as Array).append(av)
			species[sp] = true
			total += n
			used += 1
	return out


static func matches(when: Dictionary, rec: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = matches_q124(when, rec)
	ValleyLife.QE("settlement_animals.matches", _qt)
	return _qr


static func matches_q124(when: Dictionary, rec: Dictionary) -> bool:
	for k: String in when:
		match k:
			"trade", "centre", "pattern":
				if not (when[k] as Array).has(String(rec.get(k, ""))):
					return false
			"building":
				var any := false
				for b: Dictionary in rec.get("buildings", []):
					any = any or (when[k] as Array).has(String(b["type"]))
				if not any:
					return false
			"wealth_min":
				if int(rec.get("wealth", 0)) < int(when[k]):
					return false
	return true


## The quarter turn of the centre's pieces (the planner turns them to face the first road; the record keeps only
## their places): the turn under which the rules' piece offsets land on the record's pieces.
static func centre_rot(rec: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = centre_rot_q124(rec)
	ValleyLife.QE("settlement_animals.centre_rot", _qt)
	return _qr


static func centre_rot_q124(rec: Dictionary) -> int:
	var cen: Dictionary = (SettlementPlanner.rules().get("centres", {}) as Dictionary).get(String(rec.get("centre", "")), {})
	var pcs: Array = cen.get("pieces", [])
	var have: Array = rec.get("centre_pieces", [])
	var c: Vector2 = rec["pos"]
	for r in 4:
		var ok := have.size() == pcs.size()
		for i in mini(pcs.size(), have.size()):
			var want := c + SitePlan.turn(r, Vector2(float(pcs[i][1]), float(pcs[i][2])))
			ok = ok and want.distance_to(have[i]["pos"]) < 0.5
		if ok:
			return r
	return 0


## The places a rule's animals could be kept, best first: [{c: Vector2, dirs: [Vector2], gap, avoid: [Vector3]}];
## `dirs` empty means at `c` itself, else pushed out from the building `half` along the first dir that fits.
static func _spots(rec: Dictionary, pen: Dictionary, crot: int, seed_v: int, ent: int, ri: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _spots_q124(rec, pen, crot, seed_v, ent, ri)
	ValleyLife.QE("settlement_animals._spots", _qt)
	return _qr


static func _spots_q124(rec: Dictionary, pen: Dictionary, crot: int, seed_v: int, ent: int, ri: int) -> Array:
	var out: Array = []
	match String(pen.get("at", "centre")):
		"centre":
			# The middle first; round it, a little past the pen's own radius, when the middle is taken (a fold there).
			out.append({"c": rec["pos"] as Vector2, "dirs": [], "mid": false, "streets_ok": true})
			for d: Vector2 in SettlementPlanner.dodecagon():
				out.append({"c": (rec["pos"] as Vector2) + d * float(pen.get("radius_m", 3.0)) * 1.6, "dirs": [], "mid": false, "streets_ok": true})
		"piece":
			var off := SitePlan.turn(crot, AiData.v2(pen.get("offset", [0, 0])))
			for p: Dictionary in rec.get("centre_pieces", []):
				if String(p["type"]) != String(pen.get("piece", "")):
					continue
				var av: Array = []
				for a: Array in pen.get("avoid", []):
					var q := (p["pos"] as Vector2) + SitePlan.turn(crot, Vector2(float(a[0]), float(a[1])))
					av.append(Vector3(q.x, q.y, float(a[2])))
				out.append({"c": (p["pos"] as Vector2) + off, "dirs": [], "avoid": av, "own": p["pos"]})
		"field":
			for f: Rect2 in rec.get("fields", []):
				out.append({"c": f.get_center(), "dirs": [], "max_r": minf(f.size.x, f.size.y) * 0.5 - 1.0})
		"behind", "beside":
			var of: Array = pen.get("of", [])
			var bs: Array = []
			for b: Dictionary in rec.get("buildings", []):
				if of.has(String(b["type"])) or of.has("role:" + String(b.get("role", ""))):
					bs.append(b)
			# Homes in an order of the seed's (not always the first by the centre); work buildings as planned.
			var key := {}
			for b: Dictionary in bs:
				key[String(b["id"])] = RealmRng.draw_f01(seed_v, ent, S_PLAN, 9000 + ri * 997 + RealmRng.hash_string(String(b["id"])) % 997)
			bs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(key[String(x["id"])]) < float(key[String(y["id"])]))
			for b: Dictionary in bs:
				var bp: Vector2 = b["pos"]
				var o: Vector2 = (b["door"] as Vector2) - bp
				o = o.normalized() if o.length() > 0.01 else Vector2(0, 1)
				var side := Vector2(-o.y, o.x)
				var dirs: Array = [-o, side, -side] if String(pen["at"]) == "behind" else [side, -side, -o]
				out.append({"c": bp, "dirs": dirs, "half": b["half"], "own": bp})
	return out


## A pen for one spot: [centre, radius] clear of walls, streets, pieces and the other pens, or null.
static func _fit(ctx: Dictionary, sd: Dictionary, want_r: float, pen_streets_ok := false) -> Variant:
	var _qt := ValleyLife.QB()
	var _qr: Variant = _fit_q124(ctx, sd, want_r, pen_streets_ok)
	ValleyLife.QE("settlement_animals._fit", _qt)
	return _qr


static func _fit_q124(ctx: Dictionary, sd: Dictionary, want_r: float, pen_streets_ok := false) -> Variant:
	var r0 := minf(want_r, float(sd.get("max_r", want_r)))
	if r0 < 1.2:
		return null
	var avoid: Array = sd.get("avoid", [])
	for k: float in [1.0, 0.75]:
		var r := r0 * k
		var cands: Array = []
		var dirs: Array = sd.get("dirs", [])
		if dirs.is_empty():
			cands.append(sd["c"])
		else:
			var half: Vector2 = sd["half"]
			for d: Vector2 in dirs:
				var e := absf(d.x) * half.x + absf(d.y) * half.y
				cands.append((sd["c"] as Vector2) + d * (e + float(ctx["wall_m"]) + 0.6 + r))
		for c: Vector2 in cands:
			if _pen_clear(ctx, c, r, avoid, bool(sd.get("mid", true)), not bool(sd.get("streets_ok", pen_streets_ok))):
				return [c, r]
	return null


static func _pen_clear(ctx: Dictionary, c: Vector2, r: float, avoid: Array, mid: bool, streets: bool) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _pen_clear_q124(ctx, c, r, avoid, mid, streets)
	ValleyLife.QE("settlement_animals._pen_clear", _qt)
	return _qr


static func _pen_clear_q124(ctx: Dictionary, c: Vector2, r: float, avoid: Array, mid: bool, streets: bool) -> bool:
	for pv: Vector3 in ctx["pens"]:
		if c.distance_to(Vector2(pv.x, pv.y)) < r + pv.z + float(ctx["pen_gap_m"]):
			return false
	# The middle and a ring at two thirds out must be open ground; the rest is kept clear animal by animal.
	if mid and blocked(ctx, c, avoid, streets):
		return false
	var open := 0
	for i in 8:
		if not blocked(ctx, c + Vector2.RIGHT.rotated(TAU * i / 8.0) * r * 0.67, avoid, streets):
			open += 1
	return open >= 7


## What an animal of the settlement may not stand on: {pos, radius, walls: [Rect2], streets: [[points, hw]],
## pieces: [Vector3 x, z, r], avoid: [Vector3], pens: [Vector3], wall_m, pen_gap_m}.
static func clear_of(rec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = clear_of_q124(rec)
	ValleyLife.QE("settlement_animals.clear_of", _qt)
	return _qr


static func clear_of_q124(rec: Dictionary) -> Dictionary:
	var cl: Dictionary = data().get("clear", {}) as Dictionary
	var wall_m := float(cl.get("wall_m", 0.35))
	var walls: Array = []
	for b: Dictionary in rec.get("buildings", []):
		var h: Vector2 = b["half"]
		walls.append(Rect2((b["pos"] as Vector2) - h, h * 2.0).grow(wall_m))
	var sts: Array = []
	for st: Dictionary in rec.get("streets", []):
		sts.append([st["points"], float(st["half_width"]) + float(cl.get("street_m", 0.3))])
	var walk_in: Array = cl.get("walk_in", [])
	var pcs: Array = []
	for p: Dictionary in rec.get("centre_pieces", []):
		if not walk_in.has(String(p["type"])):
			pcs.append(Vector3((p["pos"] as Vector2).x, (p["pos"] as Vector2).y, float(cl.get("piece_m", 0.9))))
	for lp: Vector2 in rec.get("lamps", []):
		pcs.append(Vector3(lp.x, lp.y, 0.6))
	return {"pos": rec["pos"], "radius": float(rec.get("radius", 80.0)), "walls": walls, "streets": sts, "pieces": pcs,
		"avoid": [], "pens": [], "wall_m": wall_m, "pen_gap_m": float(cl.get("pen_gap_m", 1.0))}


## `streets`: pens keep off the streets; an animal in its pen may cross a corner of one (the dog about the centre).
static func blocked(ctx: Dictionary, p: Vector2, extra: Array = [], streets := true) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = blocked_q124(ctx, p, extra, streets)
	ValleyLife.QE("settlement_animals.blocked", _qt)
	return _qr


static func blocked_q124(ctx: Dictionary, p: Vector2, extra: Array = [], streets := true) -> bool:
	for w: Rect2 in ctx["walls"]:
		if w.has_point(p):
			return true
	for s: Array in (ctx["streets"] if streets else []):
		if SettlementPlanner.poly_dist(p, s[0]) <= float(s[1]):
			return true
	for list: Array in [ctx["pieces"], ctx["avoid"], extra]:
		for v: Vector3 in list:
			if p.distance_to(Vector2(v.x, v.y)) < v.z:
				return true
	return false
