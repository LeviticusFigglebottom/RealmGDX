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

## A settlement laid out in quarters (rec["quarters"], worldgen) has its beasts by quarter: rules with `when: {quarter: [...]}` hold for
## each such quarter by itself, and the rules without it are the older places'. A flock with a `day` is let out in the morning, down the
## lanes to grass beyond the houses, to the water at evening where the place has a trodden way to it, and home at dusk (day_of).
## Each belongs to a house (`house`). None stands on ploughed land or in the water.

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
var _land := Callable()            # (x, z) -> whether a flock may graze there
var _wet := Callable()             # (x, z) -> whether water stands there
var _torn_down := false


static func data() -> Dictionary:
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
	_mutex.lock()
	_cache.clear()
	_mutex.unlock()


## `design`: the region's RegionDesign. `opts`: AiDirector's common options (visuals) plus `crowd` (the
## SettlementCrowd whose live flags these follow; null: own lod check).
func setup(p_world: Object, p_clock: ValleyClock, design: Object, opts: Dictionary = {}) -> void:
	name = "SettlementAnimals"
	world = p_world if (p_world != null and is_instance_valid(p_world)) else null
	clock = p_clock
	crowd = opts.get("crowd", null) as SettlementCrowd
	seed_val = int(design.get(&"seed_val")) if design != null else 1
	CreatureSpec.add_dir(DataRoot.path(ThemeData.resolve_rel("lands/fauna_creatures")))      # the gulls, as RegionFaunaView does
	visuals = bool(opts.get("visuals", true))
	var doc := data()
	caps.merge(doc.get("caps", {}) as Dictionary, true)
	_habits = habits_of(doc)
	_land = land_of(design)
	_wet = wet_of(design)
	var recs: Array = design.get(&"settlement_recs") if design != null else []
	for i in recs.size():
		var h := Herd.new()
		h.idx = i
		h.rec = recs[i]
		herds.append(h)


## The habits of the data with `like` resolved against data/ai/yard_animals.json.
static func habits_of(doc: Dictionary) -> Dictionary:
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
	teardown()


# ------------------------------------------------------------------ tick

## `threats`: [{pos: Vector3, gait}], one row a player slot (AiDirector's rows for WildlifeHerds and YardAnimals).
func tick(dt: float, threats: Array) -> void:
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
	var c: Vector2 = rec["pos"]
	var d := INF
	for p: Vector3 in pts:
		d = minf(d, c.distance_to(Vector2(p.x, p.z)))
	return d


func _wake(h: Herd) -> void:
	if not h.planned:
		h.flocks = plan(h.rec, seed_val, _land)
		h.planned = true
	if not _ground_there(h):                # after a load the pages come later than the wish: every beast would be put down nowhere
		return
	var ctx := clear_of(h.rec)
	for f: Dictionary in h.flocks:
		(ctx["avoid"] as Array).append_array(f.get("avoid", []))
	var wet := _wet if _by_water(h.rec) else Callable()          # (asked only where there is any: it is the dear question)
	var y := YardAnimals.new()
	y.name = "Animals_%s" % String(h.rec["id"])
	add_child(y)
	y.setup(world, clock, null, {"world_seed": seed_val, "visuals": visuals, "settlement": String(h.rec["id"]), "flocks": h.flocks, "habits": _habits,
		"keep_out": func(p: Vector2) -> bool: return SettlementAnimals.blocked(ctx, p, [], false) or wet.is_valid() and bool(wet.call(p)), "trunks": _trunks_round(h.rec),
		"byre_free": func(p: Vector2) -> bool: return not SettlementAnimals.blocked(ctx, p), "houses": (ctx["walls"] as Array)})
	h.yard = y


## Whether the country's ground is open under every pen (Belorgard's builder and the tests' worlds have it always).
func _ground_there(h: Herd) -> bool:
	var reg: Variant = world.get(&"region") if world != null else null
	if not (reg is Object) or not is_instance_valid(reg) or not (reg as Object).has_method(&"page_field"):
		return true
	for f: Dictionary in h.flocks:
		var at: Vector2 = f["at"]
		if RegionGrid.page_at(at.x, at.y) != RegionGrid.page_at(0.0, 0.0) and (reg as Object).call(&"page_field", at.x, at.y) == null:
			return false
	return true


func _sleep(h: Herd) -> void:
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
	var out: Array[YardAnimals] = []
	for h: Herd in herds:
		if h.yard != null and is_instance_valid(h.yard):
			out.append(h.yard)
	return out


func drawn_mesh_count() -> int:
	var n := 0
	for h: Herd in herds:
		if h.yard != null:
			n += h.yard.drawn_mesh_count()
	return n


## Every animal standing now: [{settlement, species, flock, pos: Vector2, y, home: Vector2, radius}] (the tests).
func animals() -> Array:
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
## `land`: where a flock may graze (land_of); without it nobody is given a day, and every pen is where it is with it.
static func plan(rec: Dictionary, seed_v: int, land := Callable()) -> Array:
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
	var quarters: Array = rec.get("quarters", [])
	var rows := {}
	for turn: Array in _turns(rules, rec):
		var ri: int = turn[1]
		var rule: Dictionary = rules[ri]
		var places: Array = turn[2]
		var sp := String(rule["species"])
		if not species.has(sp) and species.size() >= cap_sp:
			continue
		var pen: Dictionary = rule.get("pen", {}) as Dictionary
		var per := int(pen.get("per", 1))
		var row := int(rows.get(ri, -1))               # (a rule's flocks are numbered through its quarters)
		for q: Dictionary in places:
			var used := 0
			for sd: Dictionary in _spots(rec, pen, crot, seed_v, ent, ri, q):
				row += 1
				rows[ri] = row
				if used >= per or total >= cap_n:
					break
				var nn: Array = rule.get("n", [1, 1]) as Array
				var n := RealmRng.draw_int_range(seed_v, ent, S_PLAN, ri * 64 + row, 0, int(nn[0]), int(nn[1]))
				n = mini(n if quarters.size() < 4 else int(nn[0]), cap_n - total)      # many quarters, a smaller flock in each
				if n <= 0:
					break
				var at: Variant = _fit(ctx, sd, float(pen.get("radius_m", 3.0)), bool(pen.get("streets_ok", false)))
				if at == null:
					continue
				var a: Array = at
				var coats: Array = (rule.get("coats", []) as Array).duplicate()
				if not coats.is_empty():
					var k := RealmRng.draw_int_range(seed_v, ent, S_PLAN, 5000 + ri * 64 + row, 0, 0, coats.size() - 1)
					coats = coats.slice(k) + coats.slice(0, k)
				var f := {"id": "%s/%s/%d" % [String(rec["id"]), String(rule["id"]), row], "rule": String(rule["id"]),
					"species": sp, "n": n, "coats": coats, "at": a[0], "radius_m": a[1], "habit": String(rule.get("habit", "fowl")),
					"ring": true, "avoid": sd.get("avoid", []), "house": String(sd.get("house", house_near(rec, a[0], q)))}
				if rule.has("wears"):
					f["wears"] = rule["wears"]
				if rule.has("day"):
					var day := day_of(rec, ctx, rule["day"], a[0], sd.get("gate", Vector2.INF), land)
					if not day.is_empty():
						f["day"] = day
				out.append(f)
				(ctx["pens"] as Array).append(Vector3((a[0] as Vector2).x, (a[0] as Vector2).y, a[1]))
				for av: Vector3 in sd.get("avoid", []):
					(ctx["avoid"] as Array).append(av)
				species[sp] = true
				total += n
				used += 1
	return out


## Which rules hold here, and where: [[round, rule, places]], in the order they are served. What a quarter is known by comes before any
## quarter's second thing, so that the caps do not leave the last quarters empty.
static func _turns(rules: Array, rec: Dictionary) -> Array:
	var quarters: Array = rec.get("quarters", [])
	var had := {}                                      # quarter -> how many rules it has been served
	var out: Array = []
	for ri in rules.size():
		var rule: Dictionary = rules[ri]
		var when: Dictionary = rule.get("when", {})
		if when.has("quarter") == quarters.is_empty() or not matches(when, rec):
			continue
		if quarters.is_empty():
			out.append([0, ri, [{}], out.size()])
			continue
		var places: Array = []
		for kind: Variant in when["quarter"]:          # in the rule's own order: a cart's mule is the market's before the inn's
			places.append_array(quarters.filter(func(q: Dictionary) -> bool: return String(q["kind"]) == String(kind) and in_quarter(when, q)))
		if rule.has("quarters_most"):
			places = places.slice(0, int(rule["quarters_most"]))
		for q: Dictionary in places:
			var n := int(had.get(String(q["id"]), 0))
			had[String(q["id"])] = n + 1
			out.append([n, ri, [q], out.size()])
	out.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) * 100000 + int(a[3]) < int(b[0]) * 100000 + int(b[3]))
	return out


## Whether a rule's `when` speaks of this quarter: its kind, and whose it is.
static func in_quarter(when: Dictionary, q: Dictionary) -> bool:
	return (when["quarter"] as Array).has(String(q["kind"])) and (not when.has("people") or (when["people"] as Array).has(String(q.get("people", "")))) \
		and int(q.get("wealth", 0)) >= int(when.get("quarter_wealth_min", 0))


## Whose they are: the nearest house of the same quarter where one lives.
static func house_near(rec: Dictionary, at: Vector2, q: Dictionary) -> String:
	var best := ""
	var d := INF
	for b: Dictionary in rec.get("buildings", []):
		if not q.is_empty() and String(b.get("quarter", "")) != String(q["id"]):
			continue
		var bd := (b["pos"] as Vector2).distance_to(at) + (0.0 if String(b.get("role", "")) == "home" else 12.0)
		if bd < d:
			d = bd
			best = String(b["id"])
	return best


## What of the country is grass for a flock: dry, off the roads, out of the thick woods, no steep bank.
static func land_of(design: Object) -> Callable:
	if design == null or not design.has_method(&"design_height") or not design.has_method(&"water_at"):
		return Callable()
	return func(p: Vector2) -> bool:
		var h := float(design.call(&"design_height", p.x, p.y))
		if absf(float(design.call(&"design_height", p.x + 1.0, p.y)) - h) > 0.5 or absf(float(design.call(&"design_height", p.x, p.y + 1.0)) - h) > 0.5:
			return false
		return (design.call(&"_query_road_info", p.x, p.y) as Vector2).x > 2.0 and (design.call(&"_query_river_info", p.x, p.y) as Vector2).x > 3.0 \
			and not float(design.call(&"water_at", p.x, p.y)) > h and float(design.call(&"woods", p.x, p.y)) < 0.45


## A flock's day: {out: [from, to], at, radius_m, way: from its gate down the lanes to the grass}. Empty where there is no grass near, or
## no way there that does not lead through a house.
static func day_of(rec: Dictionary, ctx: Dictionary, rule: Dictionary, pen_at: Vector2, gate: Vector2, land: Callable) -> Dictionary:
	if not land.is_valid():
		return {}
	var c: Vector2 = rec["pos"]
	var r := float(rule.get("radius_m", 6.0))
	var by: Array = rule.get("beyond_m", [5.0, 25.0])
	var pen_way := (pen_at - c).angle() if pen_at.distance_to(c) > 1.0 else 0.0
	var net := _lanes(rec, ctx, pen_at if gate == Vector2.INF else gate)
	for k in 12:
		for sgn: float in ([1.0] if k == 0 else [1.0, -1.0]):
			var dir := Vector2.from_angle(pen_way + sgn * float(k) * TAU / 24.0)
			for ring in 3:
				var at := c + dir * (float(rec.get("radius", 60.0)) + r + lerpf(float(by[0]), float(by[1]), float(ring) * 0.5))
				var open := not blocked(ctx, at) and bool(land.call(at))
				for i in 8:
					var q := at + Vector2.from_angle(TAU * float(i) / 8.0) * r * 0.8
					open = open and not blocked(ctx, q) and bool(land.call(q)) and not _in_field(rec, q)
				if not open:
					continue
				var way := _way(net, ctx, at, r)
				if not way.is_empty():
					if gate != Vector2.INF:
						way.insert(0, gate)
					var day := {"out": rule["out"], "at": at, "radius_m": r, "way": way}
					var drink := _drink(rec, ctx, rule, net, at, gate)
					if not drink.is_empty():
						day["drink"] = drink
					return day
	return {}


## What is under water, or so near that a foot goes in.
static func wet_of(design: Object) -> Callable:
	if design == null or not design.has_method(&"water_at") or not design.has_method(&"sample_height"):
		return Callable()
	return func(p: Vector2) -> bool: return float(design.call(&"water_at", p.x, p.y)) > float(design.call(&"sample_height", p.x, p.y)) + 0.1


static func _by_water(rec: Dictionary) -> bool:
	var sp: Dictionary = rec.get("space", {})
	return not _shore(rec).is_empty() or not (sp.get("jetty", {}) as Dictionary).is_empty()


## The trodden line from the common ground to the water, if the place has one.
static func _shore(rec: Dictionary) -> PackedVector2Array:
	return PackedVector2Array((rec.get("space", {}) as Dictionary).get("watering", []))


## The water they are led to before they go home: at the end of the trodden way. {} where there is none, or no way there from the grass.
static func _drink(rec: Dictionary, ctx: Dictionary, rule: Dictionary, home: Dictionary, grass: Vector2, gate: Vector2) -> Dictionary:
	var trod := _shore(rec)
	if not rule.has("drink") or trod.size() < 5:
		return {}
	var r := float((rule["drink"] as Dictionary).get("radius_m", 3.0))
	var end := trod.size() - 1
	var at := trod[end]
	while end > 0 and trod[end].distance_to(trod[trod.size() - 1]) < r * 0.6:
		end -= 1
	at = trod[end]
	var back := _way(home, ctx, at, r)
	var from := _way(_lanes(rec, ctx, at), ctx, grass, float(rule.get("radius_m", 6.0)))
	if back.is_empty() or from.is_empty():
		return {}
	from.reverse()
	if gate != Vector2.INF:
		back.insert(0, gate)
	back.reverse()
	return {"from": String((rule["drink"] as Dictionary)["from"]), "at": at, "radius_m": r, "way": from, "home": back}


static func _in_field(rec: Dictionary, p: Vector2) -> bool:
	return (rec.get("fields", []) as Array).any(func(f: Rect2) -> bool: return f.grow(1.0).has_point(p))


## The lanes as a net to find a way in: {net: AStar2D, from}. Knots every four metres of a street, tied where streets meet.
static func _lanes(rec: Dictionary, ctx: Dictionary, from: Vector2) -> Dictionary:
	var net := AStar2D.new()
	var street := PackedInt32Array()
	var hw := PackedFloat32Array()
	var streets: Array = (rec.get("streets", []) as Array).duplicate()
	var trod := _shore(rec)
	if trod.size() > 1:
		streets.append({"points": trod, "half_width": 1.5})
	for si in streets.size():
		var pts: PackedVector2Array = streets[si]["points"]
		var last := -1
		for i in pts.size():
			var cuts := 1 if i == 0 else maxi(1, ceili(pts[i - 1].distance_to(pts[i]) / 4.0))
			for k in range(1, cuts + 1):
				var q := pts[i] if i == 0 else pts[i - 1].lerp(pts[i], float(k) / float(cuts))
				if q.distance_to(from) > 160.0:
					last = -1
					continue
				var id := street.size()
				net.add_point(id, q)
				street.append(si)
				hw.append(float(streets[si].get("half_width", 1.5)))
				if last >= 0:
					net.connect_points(last, id)
				last = id
	for a in street.size():
		for b in range(a + 1, street.size()):
			if street[a] != street[b] and net.get_point_position(a).distance_to(net.get_point_position(b)) < maxf(3.0, hw[a] + hw[b]):
				net.connect_points(a, b)
	var me := street.size()
	net.add_point(me, from)
	for a in me:
		var q := net.get_point_position(a)
		if q.distance_to(from) < 26.0 and _line_open(ctx, from, q):
			net.connect_points(me, a)
	return {"net": net, "from": me}


## From where the net starts to the edge of the grass at `at`; empty where there is none.
static func _way(lanes: Dictionary, ctx: Dictionary, at: Vector2, r: float) -> PackedVector2Array:
	var net: AStar2D = lanes["net"]
	var me := int(lanes["from"])
	var end := me + 1
	net.add_point(end, at)
	var near: Array = []
	for a in me + 1:
		var d := net.get_point_position(a).distance_to(at)
		if d < 70.0:
			near.append([d, a])
	near.sort()
	var tied := 0
	for n: Array in near:
		if _line_open(ctx, net.get_point_position(int(n[1])), at):
			net.connect_points(int(n[1]), end)
			tied += 1
			if tied >= 6:
				break
	var way := net.get_point_path(me, end)
	net.remove_point(end)
	if way.size() < 2:
		return PackedVector2Array()
	way[way.size() - 1] = at.move_toward(way[way.size() - 2], minf(r * 0.7, at.distance_to(way[way.size() - 2]) * 0.8))
	return way


static func _line_open(ctx: Dictionary, a: Vector2, b: Vector2) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.7))
	for i in n + 1:
		if blocked(ctx, a.lerp(b, float(i) / float(n)), [], false):
			return false
	return true


static func matches(when: Dictionary, rec: Dictionary) -> bool:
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
			"quarter", "people", "quarter_wealth_min":
				pass                       # asked of each quarter by itself (in_quarter)
			"wealth_min":
				if int(rec.get("wealth", 0)) < int(when[k]):
					return false
	return true


## The quarter turn of the centre's pieces (the planner turns them to face the first road; the record keeps only
## their places): the turn under which the rules' piece offsets land on the record's pieces.
static func centre_rot(rec: Dictionary) -> int:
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
## `quarter`: the quarter they are to be in ({}: anywhere in the settlement). Its common thing stands for the settlement's middle and its pieces.
static func _spots(rec: Dictionary, pen: Dictionary, crot: int, seed_v: int, ent: int, ri: int, quarter := {}) -> Array:
	var out: Array = []
	var common: Dictionary = quarter.get("common", {})
	var mid: Vector2 = common.get("pos", rec["pos"])
	var pieces: Array = rec.get("centre_pieces", [])
	if not quarter.is_empty():
		pieces = pieces.filter(func(p: Dictionary) -> bool: return _quarter_of(rec, p["pos"]) == String(quarter["id"]))
		if not common.is_empty() and not pieces.any(func(p: Dictionary) -> bool: return p["pos"] == common["pos"]):
			pieces.append(common)
	match String(pen.get("at", "centre")):
		"centre":
			# The middle first; round it, a little past the pen's own radius, when the middle is taken (a fold there).
			out.append({"c": mid, "dirs": [], "mid": false, "streets_ok": true})
			for d: Vector2 in SettlementPlanner.dodecagon():
				out.append({"c": mid + d * float(pen.get("radius_m", 3.0)) * 1.6, "dirs": [], "mid": false, "streets_ok": true})
		"piece":
			for p: Dictionary in pieces:
				if String(p.get("type", "")) != String(pen.get("piece", "")):
					continue
				var turn := {"rot": crot if quarter.is_empty() else int(p.get("rot", 0))}
				if p.has("dir"):
					turn["dir"] = p["dir"]
				var av: Array = []
				for a: Array in pen.get("avoid", []):
					var q := (p["pos"] as Vector2) + SettlementPlanner.in_world(turn, Vector2(float(a[0]), float(a[1])))
					av.append(Vector3(q.x, q.y, float(a[2])))
				var sd := {"c": (p["pos"] as Vector2) + SettlementPlanner.in_world(turn, AiData.v2(pen.get("offset", [0, 0]))), "dirs": [], "avoid": av, "own": p["pos"]}
				if pen.has("gate"):
					sd["gate"] = (p["pos"] as Vector2) + SettlementPlanner.in_world(turn, AiData.v2(pen["gate"]))
				out.append(sd)
		"round":                                   # about the common thing, clear of it: a little past `off_m` from its middle
			var turn := RealmRng.draw_f01(seed_v, ent, S_PLAN, 8000 + ri) * TAU
			for k in 12:
				out.append({"c": mid + Vector2.from_angle(turn + TAU * float(k * 5 % 12) / 12.0) * float(pen.get("off_m", 5.0)), "dirs": [], "mid": true,
					"streets_ok": bool(pen.get("streets_ok", false))})
		"jetty":                                   # on the bank at its foot, to either side of the boards
			var jt: Dictionary = (rec.get("space", {}) as Dictionary).get("jetty", {})
			if not jt.is_empty() and _quarter_of(rec, jt["pos"]) == String(quarter.get("id", "")):
				var out_: Vector2 = jt["dir"]
				var foot := (jt["pos"] as Vector2) - out_ * float(jt["half_len"])
				var beside := Vector2(-out_.y, out_.x)
				for back: float in [1.0, 3.0, 5.0]:
					for sgn: float in [1.0, -1.0]:
						out.append({"c": foot - out_ * back + beside * sgn * (float(pen.get("radius_m", 3.0)) + 1.0), "dirs": [], "mid": true, "streets_ok": true})
		"field":
			for f: Rect2 in rec.get("fields", []):
				out.append({"c": f.get_center(), "dirs": [], "max_r": minf(f.size.x, f.size.y) * 0.5 - 1.0})
		"behind", "beside", "door":
			var of: Array = pen.get("of", [])
			var bs: Array = []
			for b: Dictionary in rec.get("buildings", []):
				if not quarter.is_empty() and String(b.get("quarter", "")) != String(quarter["id"]):
					continue
				if of.has(String(b["type"])) or of.has("role:" + String(b.get("role", ""))) or of.has("any"):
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
				var house := String(b["id"])
				if String(pen["at"]) == "door":           # by its master's door, a step to the side of who goes in and out
					var dr: Vector2 = b["door"]
					for d3: Vector2 in [o * 1.8 + side * 2.2, o * 1.8 - side * 2.2]:
						out.append({"c": dr + d3, "dirs": [], "mid": false, "streets_ok": true, "own": bp, "house": house})
					continue
				var dirs: Array = [-o, side, -side] if String(pen["at"]) == "behind" else [side, -side, -o]
				out.append({"c": bp, "dirs": dirs, "of": b, "own": bp, "house": house})
	if pen.has("or"):                                # the next best place
		out.append_array(_spots(rec, pen["or"], crot, seed_v, ent, ri, quarter))
	return out


## Whose ground this is: the quarter whose common thing is nearest.
static func _quarter_of(rec: Dictionary, p: Vector2) -> String:
	var best := ""
	var d := INF
	for q: Dictionary in rec.get("quarters", []):
		var m: Vector2 = (q["common"] as Dictionary).get("pos", rec["pos"])
		if m.distance_to(p) < d:
			d = m.distance_to(p)
			best = String(q["id"])
	return best


## A pen for one spot: [centre, radius] clear of walls, streets, pieces and the other pens, or null.
static func _fit(ctx: Dictionary, sd: Dictionary, want_r: float, pen_streets_ok := false) -> Variant:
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
			var half: Vector2 = SettlementPlanner.own_half(sd["of"])
			var ax := SettlementPlanner.in_world(sd["of"], Vector2(1, 0))
			for d: Vector2 in dirs:
				var e := absf(d.dot(ax)) * half.x + absf(d.cross(ax)) * half.y
				cands.append((sd["c"] as Vector2) + d * (e + float(ctx["wall_m"]) + 0.6 + r))
		for c: Vector2 in cands:
			if _pen_clear(ctx, c, r, avoid, bool(sd.get("mid", true)), not bool(sd.get("streets_ok", pen_streets_ok))):
				return [c, r]
	return null


static func _pen_clear(ctx: Dictionary, c: Vector2, r: float, avoid: Array, mid: bool, streets: bool) -> bool:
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
	var cl: Dictionary = data().get("clear", {}) as Dictionary
	var wall_m := float(cl.get("wall_m", 0.35))
	var walls: Array = []
	for b: Dictionary in rec.get("buildings", []):
		var h: Vector2 = b["half"]
		walls.append(Rect2((b["pos"] as Vector2) - h, h * 2.0).grow(wall_m))
	var turned: Array = []                          # the houses that stand askew, and ploughed land: [middle, the way it looks, half sizes]
	for b: Dictionary in rec.get("buildings", []):
		if b.has("dir") and b.has("half_l"):
			turned.append([b["pos"], b["dir"], (b["half_l"] as Vector2) + Vector2(wall_m, wall_m)])
	var field_from := turned.size()
	for ac: Dictionary in (rec.get("space", {}) as Dictionary).get("acres", []):
		turned.append([ac["pos"], ac["dir"], (ac["half"] as Vector2) + Vector2(0.4, 0.4)])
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
	return {"pos": rec["pos"], "radius": float(rec.get("radius", 80.0)), "walls": walls, "turned": turned, "askew": field_from == walls.size(), "streets": sts, "pieces": pcs,
		"avoid": [], "pens": [], "wall_m": wall_m, "pen_gap_m": float(cl.get("pen_gap_m", 1.0))}


## `streets`: pens keep off the streets; an animal in its pen may cross a corner of one (the dog about the centre).
static func blocked(ctx: Dictionary, p: Vector2, extra: Array = [], streets := true) -> bool:
	for t: Array in ctx["turned"]:
		var f: Vector2 = t[1]
		var at := p - (t[0] as Vector2)
		if absf(at.dot(f)) <= (t[2] as Vector2).y and absf(at.cross(f)) <= (t[2] as Vector2).x:
			return true
	if not bool(ctx["askew"]):                        # (every house said how it stands: the upright boxes round them are wider than they are)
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
