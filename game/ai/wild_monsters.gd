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
const AT_ONCE_M := 60.0

var world: Object = null
var world_seed := 1
var visuals := true
var country_rev := RegionSwitch.NEAR   # the number of the journey's country (RegionSwitch)
var hour := 12.0
var sky := "clear"                     # the weather now (WeatherActs.state): some are not abroad in some (wilds.json `airs`)
signal knocked(lair_id: int, at: Vector3)      # one that goes from door to door stood at this one (WildArts)
var at_home := Callable()              # (building id) -> bool: whether anybody is in there now; unset, somebody is
var door_shut := Callable()            # (building id) -> bool: whether its door is shut now; unset, nobody knows, and nobody knocks at a door that may stand open
var within := Callable()               # (Vector3) -> String: the house a man at that place stands in, "" for none
signal warned(species: String, at: Vector3, how: String)      # one of them lets him know (WildBestiary.warned)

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
var _models := {}                      # species -> the worker that makes its models (-1: they are made)


func setup(p_world: Object, opts: Dictionary = {}) -> void:
	world = p_world
	world_seed = int(opts.get("world_seed", 1))
	visuals = bool(opts.get("visuals", true))
	country_rev = int(opts.get("country_rev", RegionSwitch._now))
	knobs = opts.get("knobs", {}) as Dictionary
	_doc = DataRoot.load_json("monsters/wilds.json") as Dictionary
	_towns = opts.get("towns", []) as Array


## The year has turned (0 spring .. 3 winter): whatever goes with it changes its coat.
func turn_of_year(season: int) -> void:
	if season == MonsterLook.season:
		return
	MonsterLook.season = season
	for w: Variant in all():
		for rec: Dictionary in (w as WildBestiary).occupants:
			if CreatureLibrary.spec_of(String(rec.figure)).has("seasons") and bool(rec.alive):
				rec.coat = MonsterLook.coat(String(rec.figure), int(rec.uid), bool(rec.leads))


func enabled() -> bool:
	return not _torn and world != null and is_instance_valid(world) and _design() != null and not _doc.is_empty() \
		and bool(knobs.get("systems.monsters", true)) and chance() > 0.0


## The lairs' plan alone, for the country of `p_world` before any beast lives in it (AiDirector makes the living one alike). Free it.
static func for_plan(p_world: Object, seed_v: int, p_knobs: Dictionary) -> WildMonsters:
	var m := WildMonsters.new()
	m.setup(p_world, {"world_seed": seed_v, "visuals": false, "knobs": p_knobs, "towns": WildlifeHerds.country_rings(p_world, AiData.load_doc("wildlife").get("placement", {}))})
	return m


## Where in the country a lair lies, of the whole country.
func all_lairs() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if not enabled():
		return out
	var n := ceili((world.get(&"world_bounds") as Rect2).size.x * 0.5 / float(_doc["cell_m"]))
	for cz in range(-n, n + 1):
		for cx in range(-n, n + 1):
			var l := plan(cx, cz)
			if not l.is_empty():
				out.append(l["at"])
	return out


## The share of cells with a lair in them (knob monsters.pressure).
func chance() -> float:
	return float((_doc.get("chance", {}) as Dictionary).get(String(knobs.get("monsters.pressure", "low")), 0.42))


func teardown() -> void:
	_torn = true
	for sp: String in _models:
		if int(_models[sp]) >= 0:
			WorkerThreadPool.wait_for_task_completion(int(_models[sp]))
	_models.clear()
	for id: int in lairs.keys():
		_drop(id)
	for b: Variant in visitors.values():
		if b != null and is_instance_valid(b):
			(b as WildBestiary).prepare_for_teardown()       # freed with this node, as its child
	visitors.clear()
	world = null


func _exit_tree() -> void:
	if not _torn:
		teardown()


func _design() -> RegionDesign:
	var rg: Variant = world.get(&"region") if world != null else null
	return (rg as Object).get(&"design") as RegionDesign if rg is Object and is_instance_valid(rg) else null


## Places the lairs near a player and lets the far ones go. `points`: one position a player.
func tick(dt: float, points: Array) -> void:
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
		b.by_day = not is_night()
		b.sky = sky
		var near := INF
		for p: Vector3 in points:
			near = minf(near, Vector2(p.x - b.centre.x, p.z - b.centre.z).length())
		if b.alive_count() == 0:
			cleared[id] = true
		if near > reach + 40.0 or ((b.night_only and not is_night() and not has_grave(b.species) or kept_in(b.species)) and near > 45.0 and not visitors.values().has(b)):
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
				if pl.is_empty() or (bool(pl.night_only) and not is_night() and not has_grave(String(pl.species))) or kept_in(String(pl.species)):
					continue
				var far := Vector2(p.x - float(pl.at.x), p.z - float(pl.at.y)).length()
				var ready := models_of(String(pl.species), far < AT_ONCE_M)       # asked while its lair is still too far to be raised
				if far > reach or not ready:
					continue
				if _raise(id, pl):
					built += 1


const OPEN_WOODS := 0.12               # of RegionDesign.woods, 0..1
## Whether the models of `species` are made. The first asking has a worker make them: the first lair of a kind made them in the frame it was
## raised in (17 ms). Without a display nothing is drawn and nobody waits. `now`: he is so near that nothing may be seen to appear.
func models_of(species: String, now := false) -> bool:
	if not visuals:
		return true
	if not _models.has(species):
		_models[species] = WorkerThreadPool.add_task(DungeonBestiary.warm.bind([{"species": species}]), false, "a lair's models")
	if int(_models[species]) >= 0 and (now or WorkerThreadPool.is_task_completed(int(_models[species]))):
		WorkerThreadPool.wait_for_task_completion(int(_models[species]))
		_models[species] = -1
	return int(_models[species]) < 0


## Whether the sky keeps `species` at home now.
func kept_in(species: String) -> bool:
	return ((_doc.get("airs", {}) as Dictionary).get(species, []) as Array).has(sky)


## One with a grave of his own is there by day too: he lies in it.
func has_grave(species: String) -> bool:
	return ((_doc.get("arts", {}) as Dictionary).get(species, {}) as Dictionary).has("grave")


func is_night() -> bool:
	return WildWorldRead.is_night(hour)


static func cell_id(cx: int, cz: int) -> int:
	return ((cx + 512) << 11) | (cz + 512)


## What lives in a cell, from the seed: {species, lair, at: Vector2, bodies, night_only, size} or {}. Reads the design only.
func plan(cx: int, cz: int) -> Dictionary:
	var id := cell_id(cx, cz)
	if plans.has(id):
		return plans[id] as Dictionary
	plans[id] = _plan(cx, cz, id)
	return plans[id] as Dictionary


func _plan(cx: int, cz: int, id: int) -> Dictionary:
	var ds := _design()
	if ds == null:
		return {}
	var cur := RealmRng.Cursor.new(world_seed, id, RealmRng.STREAM_MON_SPAWN, 77)
	if cur.next_f01() >= chance():
		return {}
	var cell := float(_doc["cell_m"])
	var c := Vector2((float(cx) + 0.5) * cell, (float(cz) + 0.5) * cell)
	var rows := _rows(land_at(c.x, c.y))
	var mine := Rect2(float(cx) * cell, float(cz) * cell, cell, cell)
	if rows.any(func(m: Dictionary) -> bool: return not _knocks(m).is_empty()):       # one that goes from door to door lives only where doors are, and is likely there
		var doors := not _doors(c, cell * 0.5 + float(_knocks_far(rows))).is_empty()
		rows = rows.filter(func(m: Dictionary) -> bool: return doors or _knocks(m).is_empty())
	if rows.is_empty():
		return {}
	var weights: Array = []
	for m: Dictionary in rows:
		weights.append(_weight(m) * (KNOCKS_HERE if not _knocks(m).is_empty() else 1.0))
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
	var k := _knocks(row)
	for t in TRIES if k.is_empty() else TRIES * 6:
		var at := Vector2((float(cx) + cur.next_range(0.12, 0.88)) * cell, (float(cz) + cur.next_range(0.12, 0.88)) * cell)
		if not k.is_empty():
			var ds_near := _doors(at, float(k.far_m))
			if ds_near.is_empty() or (ds_near[0][0] as Vector2).distance_to(at) < float(k.near_m):
				continue
		if _fits(ds, at, kind if k.is_empty() else "doors", LairDress.ring_m(DungeonBestiary.creature_of(String(row["species"]))) if LairDress.wanted(DungeonBestiary.creature_of(String(row["species"]))) else 5.0):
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


## Which land lies there (the wilds' test asks for one of its own).
func land_at(x: float, z: float) -> String:
	return _design().biome_at(x, z)


## `room`: how far out from the middle its ground must be near enough level.
func _fits(ds: RegionDesign, p: Vector2, kind: String, room := 5.0) -> bool:
	if not (world.get(&"world_bounds") as Rect2).grow(-20.0).has_point(p) or p.length() < float(_doc["hub_radius_m"]):
		return false
	for t: Dictionary in _towns:
		if kind != "doors" and p.distance_to(t["c"] as Vector2) < float(t["r"]) + float(_doc["town_margin_m"]):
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
	for o: Vector2 in [Vector2.ZERO, Vector2(room, 0), Vector2(-room, 0), Vector2(0, room), Vector2(0, -room)]:
		var h := ds.sample_height(p.x + o.x, p.y + o.y)
		lo = minf(lo, h)
		if room > 5.0 and ds.woods(p.x + o.x, p.y + o.y) > OPEN_WOODS:
			return false                  # one as long as a house lies in the open: no tree stands through it
		hi = maxf(hi, h)
	return hi - lo < (4.0 if room <= 5.0 else 5.5)


const KNOCKS_HERE := 4.0               # how much likelier one that knocks is where there are doors


func _knocks(row: Dictionary) -> Dictionary:
	return ((_doc.get("arts", {}) as Dictionary).get(String(row.species), {}) as Dictionary).get("knocks", {}) as Dictionary


func _knocks_far(rows: Array) -> float:
	return float(rows.reduce(func(m: float, r: Dictionary) -> float: return maxf(m, float(_knocks(r).get("far_m", 0.0))), 0.0))


## The doors of the homes of the region's settlements within `r` of `p`, the nearest first: [door, where one stands who knocks, building id].
func _doors(p: Vector2, r: float) -> Array:
	var out: Array = []
	if _design() == null:
		return out                            # raised where there is no country (raise_at)
	for rec: Dictionary in _design().settlement_recs:
		if (rec["pos"] as Vector2).distance_to(p) > float(rec.get("radius", 60.0)) + r + 120.0:
			continue
		for h: Dictionary in rec.get("buildings", []):
			var door: Vector2 = h["door"]
			if String(h.get("role", "")) == "home" and door.distance_to(p) < r:
				out.append([door, door + (door - (h["pos"] as Vector2)).normalized() * 0.9, String(h["id"])])
	out.sort_custom(func(a: Array, q: Array) -> bool: return (a[0] as Vector2).distance_squared_to(p) < (q[0] as Vector2).distance_squared_to(p))
	return out


func _rows(biome: String) -> Array:
	if not _biomes.has(biome):
		var d: Variant = DataRoot.load_json("biomes/%s.json" % biome)
		var out: Array = []
		var own: Array = (d as Dictionary).get("monsters", []) if d is Dictionary else []
		for m: Variant in own + ((_doc.get("also", {}) as Dictionary).get(biome, []) as Array):
			var row := m as Dictionary
			if not since(String(row["species"])):
				continue
			if not (_doc["never_ashore"] as Array).has(String(row.get("lair", ""))) and MonsterLook.has(DungeonBestiary.creature_of(String(row["species"]))):
				out.append(row)
		_biomes[biome] = out
	return _biomes[biome] as Array


## Whether this journey's country is new enough for `species` (wilds.json `since`): what lives in an older one never changes.
func since(species: String) -> bool:
	return country_rev >= int((_doc.get("since", {}) as Dictionary).get(species, RegionSwitch.NONE))


## Whether it is one a country number brought (wilds.json `since`).
func is_new_kind(species: String) -> bool:
	return (_doc.get("since", {}) as Dictionary).has(species)


## The planned lairs within `r` of `p`, whether anybody stands there now or not.
func lairs_about(p: Vector2, r: float) -> Array:
	var out: Array = []
	if not enabled():
		return out
	var cell := float(_doc["cell_m"])
	for cz in range(floori((p.y - r) / cell), floori((p.y + r) / cell) + 1):
		for cx in range(floori((p.x - r) / cell), floori((p.x + r) / cell) + 1):
			var pl := plan(cx, cz)
			if not pl.is_empty() and (pl.at as Vector2).distance_to(p) < r:
				out.append(pl)
	return out


## A row's weight, turned by what the journey asked for: whimsy for the light ones, dark places for the dread.
func _weight(row: Dictionary) -> float:
	var res := _data().resolve_species(String(row["species"]))
	var fam: Variant = knobs.get("monsters.species_set")
	if not bool(res.get("ok", false)) or (fam is Array and not (fam as Array).has(String(res.get("family", "")))):
		return 0.0
	var tone: Dictionary = res.get("tone", {})
	var w := float(row.get("weight", 1.0))
	w *= lerpf(1.0, float(knobs.get("content.whimsy", 1.0)), float(tone.get("whimsy", 0.5)))
	return w * lerpf(1.0, float(knobs.get("content.dark_places", 1.0)), float(tone.get("dread", 0.5)))


func _data() -> MonsterData:
	if _md == null:
		_md = MonsterData.new()
		_md.load_all()
	return _md


func _raise(id: int, pl: Dictionary) -> bool:
	var at: Vector2 = pl.at
	var rg := world.get(&"region") as RegionPager
	if is_instance_valid(rg) and not ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(at) and not rg.collision_live(at.x, at.y):
		return false                      # nor is its rock: none is set down where a wall will stand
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
	b.by_day = not is_night()
	b.wake_m = float((_doc["wake_m"] as Dictionary).get(String(pl.size), 15.0))
	b.light_here = world.get(&"light_here") as LightHere       # (a torch in the night: some are drawn, some keep off)
	add_child(b)
	b.sky = sky
	b.arts = (_doc.get("arts", {}) as Dictionary).get(b.species, {}) as Dictionary
	if b.arts.has("knocks"):
		var k: Dictionary = b.arts.knocks
		b.reach_m = float(k.reach_m)
		for d: Array in _doors(at, float(k.far_m)).slice(0, int(k.stops)):
			var stand: Vector2 = d[1]
			var door: Vector2 = d[0]
			b.stops.append([Vector3(stand.x, float(world.call(&"ground_y_at", stand.x, stand.y)), stand.y), Vector3(door.x, c.y, door.y), String(d[2])])
		if not b.stops.is_empty():
			b.at_home = at_home
			b.door_shut = door_shut
			b.warned.connect(func(_sp: String, p: Vector3, how: String) -> void:
				if how == "knock":
					knocked.emit(id, p))
	if b.arts.has("grave") or not b.stops.is_empty():
		b.life = WildArts.round_of_doors.bind(b)
		b.within = within
	b.setup_wild(world, "%d" % id, bodies, c, absi(world_seed * 31 + id) & 0x7fffffff, visuals, _data())
	for rec: Dictionary in b.occupants:
		if gone.has(int(rec.uid)):
			rec.alive = false
			rec.corpse_t = CORPSE_GONE_S
			rec.loot_rolled = true
	b.warn = (_doc.get("warns", {}) as Dictionary).get(b.species, {}) as Dictionary
	b.warned.connect(func(sp: String, at: Vector3, how: String) -> void: warned.emit(sp, at, how))
	lairs[id] = b
	return true


## The beasts of a den that has a body (BeastLairs): `bodies` [{species, pos, yaw, leads}] stand as a lair of their own, let go when
## the den says so or nobody is near. Null where the country has no monsters or its ground is not in yet.
func raise_home(id: int, species: String, lair: String, bodies: Array, c: Vector3) -> WildBestiary:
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
	if lairs.has(id):
		_drop(id)
		slain.erase(id)


## Puts `n` of a species on open ground at `at` now, awake to whoever comes, for whatever asks (a road encounter): real
## bodies that fight, fall and are searched like a lair's. Returns their WildBestiary (alive_count() says how it goes), or
## null where the ground is not in or the species has no body. They go when nobody is near, or with send_away().
func raise_at(species: String, n: int, at: Vector3, key := 0) -> WildBestiary:
	if _torn or world == null or not is_instance_valid(world) or not MonsterLook.has(DungeonBestiary.creature_of(species)):
		return null
	var id := -(absi(key if key != 0 else hash([species, at])) % 0x3fffffff) - 1        # below nought: no cell's
	if lairs.has(id):
		return lairs[id] as WildBestiary
	if _doc.is_empty():
		_doc = DataRoot.load_json("monsters/wilds.json") as Dictionary
	var res := _data().resolve_species(species)
	cleared.erase(id)
	slain.erase(id)
	if not _raise(id, {"species": species, "lair": "road", "at": Vector2(at.x, at.z), "n": clampi(n, 1, 8), "size": String(res.get("size", "medium")), "night_only": false, "id": id}):
		return null
	return lairs[id] as WildBestiary


## How a species warns before it fights (monsters/wilds.json `warns`), {} for one that does not.
func warning_of(species: String) -> Dictionary:
	if _doc.is_empty():
		_doc = DataRoot.load_json("monsters/wilds.json") as Dictionary
	return (_doc.get("warns", {}) as Dictionary).get(species, {}) as Dictionary


func send_away(b: WildBestiary) -> void:
	for id: int in lairs.keys():
		if lairs[id] == b:
			_drop(id)
			cleared.erase(id)
			slain.erase(id)


const CORPSE_GONE_S := 1.0e6


func _drop(id: int) -> void:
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
	var best: WildBestiary = null
	var bd := within
	for b: WildBestiary in all():
		var d := b.nearest_m(p)
		if d < bd:
			bd = d
			best = b
	return best


func all() -> Array:
	return lairs.values() + visitors.values().filter(func(b: Variant) -> bool: return b != null and is_instance_valid(b))


## Draw calls in use now (telemetry).
func drawn() -> int:
	var n := 0
	for id: int in lairs:
		n += (lairs[id] as WildBestiary).get_draw_call_estimate()
	return n
