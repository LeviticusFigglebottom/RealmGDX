class_name WildMonsters
extends Node3D
## The monsters of the open country. The land is cut in cells; each cell of the region may hold one lair of its biome's
## own species (data/biomes/<id>.json monsters[], data/monsters/wilds.json for the rest), the same on every visit from the
## world seed. A lair is a WildBestiary while a player is near, and nothing at all when none is. With the region off
## (Belorgard's own valley) there are none.
##
## AiDirector owns it and streams it; LivingValley fights with foes_at(). Every player slot counts the same.

const LAIRS_PER_TICK := 1              # a new lair builds its crowds: one a tick is enough
const TRIES := 14

var world: Object = null
var world_seed := 1
var visuals := true
var hour := 12.0
var lairs: Dictionary = {}             # cell id -> WildBestiary standing now
var cleared: Dictionary = {}           # cell id -> true: every one of them is dead
var visitors: Dictionary = {}          # name -> WildBestiary: bodies that are no lair of this land (HungryNight), kept by whoever set them down
var slain: Dictionary = {}             # cell id -> {uid: true} dead of a lair that has gone out of reach
var plans: Dictionary = {}             # cell id -> the plan ({} for none), made once
var knobs: Dictionary = {}
var _doc: Dictionary = {}
var _md: MonsterData = null
var _towns: Array = []
var _biomes: Dictionary = {}
var _wait := 0.0
var _torn := false


func setup(p_world: Object, opts: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	setup_q33(p_world, opts)
	ValleyLife.QE("wild_monsters.setup", _qt)


func setup_q33(p_world: Object, opts: Dictionary = {}) -> void:
	world = p_world
	world_seed = int(opts.get("world_seed", 1))
	visuals = bool(opts.get("visuals", true))
	knobs = opts.get("knobs", {}) as Dictionary
	_doc = DataRoot.load_json("monsters/wilds.json") as Dictionary
	_towns = opts.get("towns", []) as Array


func enabled() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = enabled_q33()
	ValleyLife.QE("wild_monsters.enabled", _qt)
	return _qr


func enabled_q33() -> bool:
	return not _torn and world != null and is_instance_valid(world) and _design() != null and not _doc.is_empty() \
		and bool(knobs.get("systems.monsters", true)) and chance() > 0.0


## The lairs' plan alone, for the country of `p_world` before any beast lives in it (AiDirector makes the living one alike). Free it.
static func for_plan(p_world: Object, seed_v: int, p_knobs: Dictionary) -> WildMonsters:
	var _qt := ValleyLife.QB()
	var _qr: WildMonsters = for_plan_q33(p_world, seed_v, p_knobs)
	ValleyLife.QE("wild_monsters.for_plan", _qt)
	return _qr


static func for_plan_q33(p_world: Object, seed_v: int, p_knobs: Dictionary) -> WildMonsters:
	var m := WildMonsters.new()
	m.setup(p_world, {"world_seed": seed_v, "visuals": false, "knobs": p_knobs, "towns": WildlifeHerds.country_rings(p_world, AiData.load_doc("wildlife").get("placement", {}))})
	return m


## The share of cells with a lair in them (knob monsters.pressure).
func chance() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = chance_q33()
	ValleyLife.QE("wild_monsters.chance", _qt)
	return _qr


func chance_q33() -> float:
	return float((_doc.get("chance", {}) as Dictionary).get(String(knobs.get("monsters.pressure", "low")), 0.42))


func teardown() -> void:
	var _qt := ValleyLife.QB()
	teardown_q33()
	ValleyLife.QE("wild_monsters.teardown", _qt)


func teardown_q33() -> void:
	_torn = true
	for id: int in lairs.keys():
		_drop(id)
	for b: Variant in visitors.values():
		if b != null and is_instance_valid(b):
			(b as WildBestiary).prepare_for_teardown()       # freed with this node, as its child
	visitors.clear()
	world = null


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q33()
	ValleyLife.QE("wild_monsters._exit_tree", _qt)


func _exit_tree_q33() -> void:
	if not _torn:
		teardown()


func _design() -> RegionDesign:
	var _qt := ValleyLife.QB()
	var _qr: RegionDesign = _design_q33()
	ValleyLife.QE("wild_monsters._design", _qt)
	return _qr


func _design_q33() -> RegionDesign:
	var rg: Variant = world.get(&"region") if world != null else null
	return (rg as Object).get(&"design") as RegionDesign if rg is Object and is_instance_valid(rg) else null


## Places the lairs near a player and lets the far ones go. `points`: one position a player.
func tick(dt: float, points: Array) -> void:
	var _qt := ValleyLife.QB()
	tick_q33(dt, points)
	ValleyLife.QE("wild_monsters.tick", _qt)


func tick_q33(dt: float, points: Array) -> void:
	if not enabled():
		return
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = 0.5
	var cell := float(_doc["cell_m"])
	var reach := float(_doc["stream_m"])
	for id: int in lairs.keys():
		var b := lairs[id] as WildBestiary
		var near := INF
		for p: Vector3 in points:
			near = minf(near, Vector2(p.x - b.centre.x, p.z - b.centre.z).length())
		if b.alive_count() == 0:
			cleared[id] = true
		if near > reach + 40.0 or (b.night_only and not is_night() and near > 45.0):
			_drop(id)
	var built := 0
	var r := int(ceil(reach / cell))
	for p: Vector3 in points:
		if not p.is_finite():
			continue
		var cx := floori(p.x / cell)
		var cz := floori(p.z / cell)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var id := cell_id(cx + dx, cz + dz)
				if built >= LAIRS_PER_TICK or lairs.has(id) or cleared.has(id):
					continue
				var pl := plan(cx + dx, cz + dz)
				if pl.is_empty() or (bool(pl.night_only) and not is_night()):
					continue
				if Vector2(p.x - float(pl.at.x), p.z - float(pl.at.y)).length() > reach:
					continue
				if _raise(id, pl):
					built += 1


func is_night() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_night_q33()
	ValleyLife.QE("wild_monsters.is_night", _qt)
	return _qr


func is_night_q33() -> bool:
	return hour >= 20.0 or hour < 5.0


static func cell_id(cx: int, cz: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = cell_id_q33(cx, cz)
	ValleyLife.QE("wild_monsters.cell_id", _qt)
	return _qr


static func cell_id_q33(cx: int, cz: int) -> int:
	return ((cx + 512) << 11) | (cz + 512)


## What lives in a cell, from the seed: {species, lair, at: Vector2, bodies, night_only, size} or {}. Reads the design only.
func plan(cx: int, cz: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = plan_q33(cx, cz)
	ValleyLife.QE("wild_monsters.plan", _qt)
	return _qr


func plan_q33(cx: int, cz: int) -> Dictionary:
	var id := cell_id(cx, cz)
	if plans.has(id):
		return plans[id] as Dictionary
	plans[id] = _plan(cx, cz, id)
	return plans[id] as Dictionary


func _plan(cx: int, cz: int, id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _plan_q33(cx, cz, id)
	ValleyLife.QE("wild_monsters._plan", _qt)
	return _qr


func _plan_q33(cx: int, cz: int, id: int) -> Dictionary:
	var ds := _design()
	if ds == null:
		return {}
	var cur := RealmRng.Cursor.new(world_seed, id, RealmRng.STREAM_MON_SPAWN, 77)
	if cur.next_f01() >= chance():
		return {}
	var cell := float(_doc["cell_m"])
	var c := Vector2((float(cx) + 0.5) * cell, (float(cz) + 0.5) * cell)
	var rows := _rows(ds.biome_at(c.x, c.y))
	if rows.is_empty():
		return {}
	var weights: Array = []
	for m: Dictionary in rows:
		weights.append(_weight(m))
	var total := 0.0
	for w: float in weights:
		total += w
	if total <= 0.0:
		return {}
	var pick := cur.next_f01() * total
	var row: Dictionary = rows[rows.size() - 1]
	for i in rows.size():
		pick -= float(weights[i])
		if pick < 0.0:
			row = rows[i]
			break
	var rare := cur.next_f01()
	for q: Dictionary in _doc.get("rare", []):
		rare -= float(q["share"])
		if rare < 0.0 and _weight(q) > 0.0 and MonsterLook.has(DungeonBestiary.creature_of(String(q["species"]))):
			row = q
			break
	var lair := String(row.get("lair", ""))
	var kind := "open"
	if (_doc["water_lairs"] as Array).has(lair):
		kind = "water"
	elif (_doc["bridge_lairs"] as Array).has(lair):
		kind = "road"
	for t in TRIES:
		var at := Vector2((float(cx) + cur.next_range(0.12, 0.88)) * cell, (float(cz) + cur.next_range(0.12, 0.88)) * cell)
		if _fits(ds, at, kind):
			var res := _data().resolve_species(String(row["species"]))
			var size := String(res.get("size", "large"))
			var g: Array = (_doc["group"] as Dictionary).get(size, [1, 2])
			var n := cur.next_int_range(int(g[0]), int(g[1]))
			if String(res.get("social", "")) == "solitary":
				n = 1
			if row.has("n"):
				n = cur.next_int_range(int(row["n"][0]), int(row["n"][1]))
			return {"species": String(row["species"]), "lair": lair, "at": at, "n": n, "size": size, "night_only": bool(res.get("night_only", false)) or bool(row.get("night_only", false)), "id": id}
	return {}


func _fits(ds: RegionDesign, p: Vector2, kind: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _fits_q33(ds, p, kind)
	ValleyLife.QE("wild_monsters._fits", _qt)
	return _qr


func _fits_q33(ds: RegionDesign, p: Vector2, kind: String) -> bool:
	if not (world.get(&"world_bounds") as Rect2).grow(-20.0).has_point(p) or p.length() < float(_doc["hub_radius_m"]):
		return false
	for t: Dictionary in _towns:
		if p.distance_to(t["c"] as Vector2) < float(t["r"]) + float(_doc["town_margin_m"]):
			return false
	for s: Variant in ds.plan.get("sites", []):
		var sp: Variant = (s as Dictionary).get("pos")
		if sp is Vector2 and p.distance_to(sp as Vector2) < float(_doc["site_m"]):
			return false
	var road := float(ds._query_road_info(p.x, p.y).x)
	var river := float(ds._query_river_info(p.x, p.y).x)
	match kind:
		"road":
			if road < float(_doc["roadside_m"][0]) or road > float(_doc["roadside_m"][1]):
				return false
		"water":
			if road < 4.0 or river < float(_doc["water_m"][0]) or river > float(_doc["water_m"][1]):
				return false
		_:
			if road < float(_doc["road_m"]) or river < 5.0:
				return false
	var lo := INF
	var hi := -INF
	for o: Vector2 in [Vector2.ZERO, Vector2(5, 0), Vector2(-5, 0), Vector2(0, 5), Vector2(0, -5)]:
		var h := ds.sample_height(p.x + o.x, p.y + o.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return hi - lo < 4.0


func _rows(biome: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _rows_q33(biome)
	ValleyLife.QE("wild_monsters._rows", _qt)
	return _qr


func _rows_q33(biome: String) -> Array:
	if not _biomes.has(biome):
		var d: Variant = DataRoot.load_json("biomes/%s.json" % biome)
		var out: Array = []
		var own: Array = (d as Dictionary).get("monsters", []) if d is Dictionary else []
		for m: Variant in own + ((_doc.get("also", {}) as Dictionary).get(biome, []) as Array):
			var row := m as Dictionary
			if not (_doc["never_ashore"] as Array).has(String(row.get("lair", ""))) and MonsterLook.has(DungeonBestiary.creature_of(String(row["species"]))):
				out.append(row)
		_biomes[biome] = out
	return _biomes[biome] as Array


## A row's weight, turned by what the journey asked for: whimsy for the light ones, dark places for the dread.
func _weight(row: Dictionary) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _weight_q33(row)
	ValleyLife.QE("wild_monsters._weight", _qt)
	return _qr


func _weight_q33(row: Dictionary) -> float:
	var res := _data().resolve_species(String(row["species"]))
	var fam: Variant = knobs.get("monsters.species_set")
	if not bool(res.get("ok", false)) or (fam is Array and not (fam as Array).has(String(res.get("family", "")))):
		return 0.0
	var tone: Dictionary = res.get("tone", {})
	var w := float(row.get("weight", 1.0))
	w *= lerpf(1.0, float(knobs.get("content.whimsy", 1.0)), float(tone.get("whimsy", 0.5)))
	return w * lerpf(1.0, float(knobs.get("content.dark_places", 1.0)), float(tone.get("dread", 0.5)))


func _data() -> MonsterData:
	var _qt := ValleyLife.QB()
	var _qr: MonsterData = _data_q33()
	ValleyLife.QE("wild_monsters._data", _qt)
	return _qr


func _data_q33() -> MonsterData:
	if _md == null:
		_md = MonsterData.new()
		_md.load_all()
	return _md


func _raise(id: int, pl: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _raise_q33(id, pl)
	ValleyLife.QE("wild_monsters._raise", _qt)
	return _qr


func _raise_q33(id: int, pl: Dictionary) -> bool:
	var at: Vector2 = pl.at
	if not bool(world.call(&"is_walkable", Vector3(at.x, float(world.call(&"ground_y_at", at.x, at.y)), at.y))):
		return false                      # its ground is not in yet
	var cur := RealmRng.Cursor.new(world_seed, id, RealmRng.STREAM_MON_SPAWN, 5000)
	var c := Vector3(at.x, float(world.call(&"ground_y_at", at.x, at.y)), at.y)
	var gone: Dictionary = slain.get(id, {})
	var bodies: Array = []
	var sp: Array = _doc["spread_m"]
	for i in int(pl.n):
		var p := c
		for t in 8:
			var a := cur.next_range(0.0, TAU)
			var r := cur.next_range(float(sp[0]), float(sp[1])) if int(pl.n) > 1 else cur.next_range(0.0, 1.5)
			var q := Vector3(at.x + cos(a) * r, 0.0, at.y + sin(a) * r)
			q.y = float(world.call(&"ground_y_at", q.x, q.z))
			if bool(world.call(&"is_walkable", q)):
				p = q
				break
		bodies.append({"species": pl.species, "pos": p, "yaw": cur.next_range(-PI, PI), "leads": int(pl.n) > 1})
	var b := WildBestiary.new()
	b.species = String(pl.species)
	b.lair = String(pl.lair)
	b.night_only = bool(pl.night_only)
	b.wake_m = float((_doc["wake_m"] as Dictionary).get(String(pl.size), 15.0))
	add_child(b)
	b.setup_wild(world, "%d" % id, bodies, c, absi(world_seed * 31 + id) & 0x7fffffff, visuals, _data())
	for rec: Dictionary in b.occupants:
		if gone.has(int(rec.uid)):
			rec.alive = false
			rec.corpse_t = CORPSE_GONE_S
			rec.loot_rolled = true
	lairs[id] = b
	return true


## The beasts of a den that has a body (BeastLairs): `bodies` [{species, pos, yaw, leads}] stand as a lair of their own, let go when
## the den says so or nobody is near. Null where the country has no monsters or its ground is not in yet.
func raise_home(id: int, species: String, lair: String, bodies: Array, c: Vector3) -> WildBestiary:
	var _qt := ValleyLife.QB()
	var _qr: WildBestiary = raise_home_q33(id, species, lair, bodies, c)
	ValleyLife.QE("wild_monsters.raise_home", _qt)
	return _qr


func raise_home_q33(id: int, species: String, lair: String, bodies: Array, c: Vector3) -> WildBestiary:
	if not enabled() or bodies.is_empty() or not bool(world.call(&"is_walkable", c)):
		return null
	drop_home(id)
	cleared.erase(id)
	var res := _data().resolve_species(species)
	if not bool(res.get("ok", false)) or not MonsterLook.has(DungeonBestiary.creature_of(species)):
		return null
	var b := WildBestiary.new()
	b.species = species
	b.lair = lair
	b.wake_m = float((_doc["wake_m"] as Dictionary).get(String(res.get("size", "medium")), 15.0))
	add_child(b)
	b.setup_wild(world, "%d" % id, bodies, c, absi(world_seed * 31 + id) & 0x7fffffff, visuals, _data())
	lairs[id] = b
	return b


func drop_home(id: int) -> void:
	var _qt := ValleyLife.QB()
	drop_home_q33(id)
	ValleyLife.QE("wild_monsters.drop_home", _qt)


func drop_home_q33(id: int) -> void:
	if lairs.has(id):
		_drop(id)
		slain.erase(id)


const CORPSE_GONE_S := 1.0e6


func _drop(id: int) -> void:
	var _qt := ValleyLife.QB()
	_drop_q33(id)
	ValleyLife.QE("wild_monsters._drop", _qt)


func _drop_q33(id: int) -> void:
	var b := lairs.get(id) as WildBestiary
	lairs.erase(id)
	if b == null or not is_instance_valid(b):
		return
	var dead := {}
	for rec: Dictionary in b.occupants:
		if not bool(rec.alive):
			dead[int(rec.uid)] = true
	if not dead.is_empty():
		slain[id] = dead
	b.prepare_for_teardown()
	remove_child(b)
	b.free()


## The lair a player at `p` has to do with: the nearest one with somebody alive within `within` metres, or null.
func foes_at(p: Vector3, within := 34.0) -> WildBestiary:
	var _qt := ValleyLife.QB()
	var _qr: WildBestiary = foes_at_q33(p, within)
	ValleyLife.QE("wild_monsters.foes_at", _qt)
	return _qr


func foes_at_q33(p: Vector3, within := 34.0) -> WildBestiary:
	var best: WildBestiary = null
	var bd := within
	for b: WildBestiary in all():
		var d := b.nearest_m(p)
		if d < bd:
			bd = d
			best = b
	return best


func all() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = all_q33()
	ValleyLife.QE("wild_monsters.all", _qt)
	return _qr


func all_q33() -> Array:
	return lairs.values() + visitors.values().filter(func(b: Variant) -> bool: return b != null and is_instance_valid(b))


## Draw calls in use now (telemetry).
func drawn() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = drawn_q33()
	ValleyLife.QE("wild_monsters.drawn", _qt)
	return _qr


func drawn_q33() -> int:
	var n := 0
	for id: int in lairs:
		n += (lairs[id] as WildBestiary).get_draw_call_estimate()
	return n
