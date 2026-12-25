class_name ValleyMap
extends RefCounted
## 2 x 2 km Living Valley topology, 4-hamlet / 6-biome / 13-structure roster, connected road graph,
## live Chronicle caravan projection, and Local Map marker tracker.
## Strictly deterministic and multiplayer-ready (zero player singletons, zero raw global RNG).

const VALLEY_SIZE_M := 2000.0
const HALF_EXTENT_M := 1000.0
const M4_BIOMES: Array[StringName] = [
	&"temperate_meadow",
	&"mixed_forest",
	&"pine_upland",
	&"lakeland",
	&"deepwood",
	&"underdeep",
]
const ALL_13_STRUCTURES: Array[StringName] = [
	&"granary",
	&"watermill",
	&"smithy",
	&"market_cross",
	&"trading_post",
	&"tavern",
	&"chapel",
	&"grove_sanctuary",
	&"charcoal_camp",
	&"sawmill",
	&"fishery",
	&"mine_head",
	&"bridge",
]

## The town a journey arrives in is Belorgard wherever a player reads its name, whatever the Chronicle of this world
## calls it ("recorded_name": ids, saves, digests and the ledger keep that one).
const HOME_NAME := "Belorgard"
## With the wide country off the one other village a traveller can stand in is Halungard (F7, "Halungard Uplands", two hours by
## the valley road): the roster's upland town goes by that name then, so that nobody hears two names for one place.
const UPLAND_KEY := "north_upland"
const UPLAND_NAME := "Halungard"         # RealmTravelSignpost.HAMLET_PLACE_NAME  # l10n: ok (a town's own name, the same in every tongue)
const TWIN_NAME := "Far Belorgard"       # another town the Chronicle itself calls Belorgard (ChronicleFormat.tell_twin)

const UPLAND_SLOT := 2                   # HAMLET_SLOTS' north_upland

## Canonical 2x2 km placement of the 4 valley hamlets + 2 wilderness/dungeon biome zones.
const HAMLET_SLOTS := [
	{
		key = "hub_meadow",
		pos_m = Vector2(0.0, 0.0),
		biome = &"temperate_meadow",
		culture = &"hearthfolk",
		structures = [
			{type = &"granary", variant = &"tithe"},
			{type = &"watermill", variant = &"undershot"},
			{type = &"smithy", variant = &"standard"},
			{type = &"market_cross", variant = &"village_green"},
			{type = &"trading_post", variant = &"standard"},
			{type = &"tavern", variant = &"standard"},
			{type = &"chapel", variant = &"standard"},
		],
	},
	{
		key = "east_forest",
		pos_m = Vector2(620.0, -240.0),
		biome = &"mixed_forest",
		culture = &"hearthfolk",
		structures = [
			{type = &"charcoal_camp", variant = &"forest"},
			{type = &"sawmill", variant = &"sawpit"},
			{type = &"tavern", variant = &"standard"},
			{type = &"granary", variant = &"standard"},
		],
	},
	{
		key = "north_upland",
		pos_m = Vector2(-260.0, -640.0),
		biome = &"pine_upland",
		culture = &"fjordfolk",
		structures = [
			{type = &"sawmill", variant = &"water_sawmill"},
			{type = &"mine_head", variant = &"shaft_yard"},
			{type = &"smithy", variant = &"standard"},
			{type = &"granary", variant = &"standard"},
		],
	},
	{
		key = "west_lakeland",
		pos_m = Vector2(-580.0, 460.0),
		biome = &"lakeland",
		culture = &"fenfolk",
		structures = [
			{type = &"fishery", variant = &"boathouse"},
			{type = &"bridge", variant = &"lakeland"},
			{type = &"trading_post", variant = &"standard"},
			{type = &"tavern", variant = &"standard"},
		],
	},
]

const EXTRA_ZONES := [
	{
		key = "deepwood_grove",
		name = "Elderroot Sanctuary",
		kind = "sanctuary",
		pos_m = Vector2(580.0, 480.0),
		biome = &"deepwood",
		culture = &"hedgefolk",
		structures = [
			{type = &"grove_sanctuary", variant = &"druid_grove"},
			{type = &"charcoal_camp", variant = &"deepwood"},
		],
	},
	{
		key = "valley_dungeon",
		name = "Hollowbone Barrow",
		kind = "dungeon",
		pos_m = Vector2(340.0, 560.0),
		biome = &"underdeep",
		culture = &"goblin_warren",
		structures = [
			{type = &"mine_head", variant = &"mine_hall"},
			{type = &"market_cross", variant = &"loot_market"},
		],
	},
]

## Connected undirected road edges between hamlet keys & valley landmarks.
const ROAD_EDGES := [
	["hub_meadow", "east_forest"],
	["hub_meadow", "north_upland"],
	["hub_meadow", "west_lakeland"],
	["hub_meadow", "valley_dungeon"],
	["east_forest", "north_upland"],
	["east_forest", "deepwood_grove"],
	["deepwood_grove", "valley_dungeon"],
	["west_lakeland", "valley_dungeon"],
]

var seed: int = 1
var place_lands: Dictionary = {}      # cloud CT: the open country's places by settlement id, for their prices (LandWorth.bind)
var ways_m: Dictionary = {}           # cloud W: metres by the country's roads, {settlement id: {settlement id: metres}} (RoadWays.between); {} without the country
var hamlets: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var roads: Array[Dictionary] = []
var caravans: Array[Dictionary] = []
var _by_settlement_id: Dictionary = {}   # int -> hamlet idx
var _by_key: Dictionary = {}             # String -> Dictionary (hamlet or zone)
var _baseline_ruined: Dictionary = {}    # settlement_id -> initial ruined count
## Region on (docs/slice/b1/PLACES.md): the region plan's hamlets this roster was made from (adopt_plan). Empty with
## the region off, and then nothing here differs from the four fixed slots.
var plan_hamlets: Array[Dictionary] = []


func build_from_chronicle(chronicle: Object, focus_settlement_id: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	hamlets.clear()
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:155")
	zones.clear()
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:156")
	roads.clear()
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:157")
	caravans.clear()
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:158")
	_by_settlement_id.clear()
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:159")
	_by_key.clear()
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:160")
	_baseline_ruined.clear()

	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:162")
	if chronicle != null and chronicle.has_method(&"get_seed"):
		seed = int(chronicle.call(&"get_seed"))

	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:165")
	var all_setls: Array = chronicle.call(&"get_settlements") if chronicle != null else []
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:166")
	all_setls.sort_custom(func(a: Variant, b: Variant) -> bool:
		return int((a as Dictionary).get("id", 0)) < int((b as Dictionary).get("id", 0)))

	# Pick 4 distinct real Chronicle settlements (focus first, then next 3 active settlements).
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:170")
	var picked: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:171")
	var used_ids := {}
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:172")
	if focus_settlement_id != 0:
		for s in all_setls:
			if s is Dictionary and int((s as Dictionary)["id"]) == focus_settlement_id:
				picked.append(s as Dictionary)
				used_ids[focus_settlement_id] = true
				break
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:178")
	for s in all_setls:
		if picked.size() >= HAMLET_SLOTS.size():
			break
		if s is Dictionary:
			var sid := int((s as Dictionary)["id"])
			if not used_ids.has(sid):
				picked.append(s as Dictionary)
				used_ids[sid] = true

	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:187")
	ChronicleFormat.twin_town = []
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:188")
	var hub_id := int(picked[0].get("id", 0)) if not picked.is_empty() else 0
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:189")
	for s in all_setls:
		if s is Dictionary and String((s as Dictionary).get("name", "")) == HOME_NAME and int((s as Dictionary)["id"]) != hub_id:
			ChronicleFormat.twin_town = [HOME_NAME, TWIN_NAME]
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:192")
	ChronicleFormat.upland_town = []
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:193")
	if not DataRoot.country_on() and picked.size() > UPLAND_SLOT and String(picked[UPLAND_SLOT].get("name", "")) not in ["", String(picked[0].get("name", ""))]:
		ChronicleFormat.upland_town = [String(picked[UPLAND_SLOT]["name"]), UPLAND_NAME]
		if String(picked[UPLAND_SLOT]["name"]) == HOME_NAME:
			ChronicleFormat.twin_town = []

	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:198")
	for i in HAMLET_SLOTS.size():
		var slot_def: Dictionary = HAMLET_SLOTS[i]
		var srec: Dictionary = picked[i] if i < picked.size() else {}
		var sid := int(srec.get("id", (3 << 56) | (i + 1)))
		var sname := String(srec.get("name", "Valley Hamlet %d" % (i + 1)))
		var h := {
			"index": i,
			"key": String(slot_def.key),
			"kind": "hamlet",
			"settlement_id": sid,
			"name": HOME_NAME if i == 0 else (UPLAND_NAME if i == UPLAND_SLOT and not DataRoot.country_on() else ChronicleFormat.tell_twin(sname)),
			"recorded_name": sname,
			"pos_m": slot_def.pos_m,
			"biome": slot_def.biome,
			"culture": slot_def.culture,
			"structures": (slot_def.structures as Array).duplicate(true),
			"population": int(srec.get("population", 45)),
			"unrest": float(srec.get("unrest", 0.0)),
			"food_security": float(srec.get("food_security", 1.0)),
			"famine_months": int(srec.get("famine_months", 0)),
			"ruined": int(srec.get("ruined", 0)),
			"famine": false,
			"burned_granary": false,
			"bandits_cleared": false,
			"granary_resupplied": false,
			"grain_price": 1.0,
			"grain_band": "fair",
			"prices": {},
			"active_situations": [],
			"alert_badges": [],
		}
		_baseline_ruined[sid] = int(srec.get("ruined", 0))
		hamlets.append(h)
		_by_settlement_id[sid] = i
		_by_key[h["key"]] = h

	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:234")
	for zdef: Dictionary in EXTRA_ZONES:
		var z := {
			"key": String(zdef.key),
			"kind": String(zdef.kind),
			"name": String(zdef.name),
			"pos_m": zdef.pos_m,
			"biome": zdef.biome,
			"culture": zdef.culture,
			"structures": (zdef.structures as Array).duplicate(true),
			"dungeon_seed": int(RealmRng.draw_int_range(seed, 4001, RealmRng.STREAM_WG_LAIRS, 0, 0, 1, 0x7FFFFFFE)),
			"dungeon_theme": &"reliquary",
			"cleared": false,
		}
		zones.append(z)
		_by_key[z["key"]] = z

	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:250")
	for edge: Array in ROAD_EDGES:
		var ka := String(edge[0])
		var kb := String(edge[1])
		if not (_by_key.has(ka) and _by_key.has(kb)):
			continue
		var pa: Vector2 = _by_key[ka]["pos_m"]
		var pb: Vector2 = _by_key[kb]["pos_m"]
		roads.append({
			"from": ka,
			"to": kb,
			"a": pa,
			"b": pb,
			"length_m": pa.distance_to(pb),
		})

	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:265")
	if not DataRoot.country_on():
		ways_m = {}
		plan_hamlets = []                          # a journey of the old valley opened over one of the country: none of its places
	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:268")
	if not plan_hamlets.is_empty() and int(plan_hamlets[0].get("settlement_id", 0)) == int(hamlets[0]["settlement_id"]):
		_apply_plan(chronicle, all_setls)          # a roster built again (a load) is the country's again

	zzt = LoadTrace.zz(zzt, "valley_map.gd build_from_chronicle:271")
	if chronicle != null:
		sync_from_chronicle(chronicle, {})


## Region on: the settlements of this country are the region plan's (PLAN_FORMAT.md `hamlets`: the hub, then the
## Chronicle settlements nearest it), so the roster becomes the plan, in the plan's order: roster index k is plan
## hamlet k, under that hamlet's settlement id and position. The hub keeps its entry (Belorgard, the focus). Each entry
## carries `plan_id` (the plan hamlet's `id`), which RegionPlaces matches on. A plan hamlet with no Chronicle
## settlement gets a roster-only id, as the fixed slots do. Kept, so a roster built again from the Chronicle (a load)
## is this country's again while the focus is the same.
func adopt_plan(plan_in: Array, chronicle: Object, structure_states: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	var hub := {}
	zzt = LoadTrace.zz(zzt, "valley_map.gd adopt_plan:283")
	var rest: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_map.gd adopt_plan:284")
	for h: Variant in plan_in:
		if not (h is Dictionary):
			continue
		var d := {"id": String((h as Dictionary).get("id", "")), "settlement_id": int((h as Dictionary).get("settlement_id", 0)),
			"name": String((h as Dictionary).get("name", "")), "pos": RegionPlaces.hamlet_pos(h as Dictionary),
			"biome": String((h as Dictionary).get("biome", "")), "culture": String((h as Dictionary).get("culture", "")),
			"part": String((h as Dictionary).get("part", "")), "tier": int((h as Dictionary).get("tier", 0))}
		if bool((h as Dictionary).get("hub", false)) and hub.is_empty():
			hub = d
		else:
			rest.append(d)
	zzt = LoadTrace.zz(zzt, "valley_map.gd adopt_plan:295")
	if hamlets.is_empty() or hub.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_map.gd adopt_plan:297")
	hub["settlement_id"] = int(hamlets[0]["settlement_id"])
	zzt = LoadTrace.zz(zzt, "valley_map.gd adopt_plan:298")
	plan_hamlets.clear()
	zzt = LoadTrace.zz(zzt, "valley_map.gd adopt_plan:299")
	plan_hamlets.append(hub)
	zzt = LoadTrace.zz(zzt, "valley_map.gd adopt_plan:300")
	plan_hamlets.append_array(rest)
	zzt = LoadTrace.zz(zzt, "valley_map.gd adopt_plan:301")
	var all_setls: Array = chronicle.call(&"get_settlements") if chronicle != null else []
	zzt = LoadTrace.zz(zzt, "valley_map.gd adopt_plan:302")
	_apply_plan(chronicle, all_setls)
	zzt = LoadTrace.zz(zzt, "valley_map.gd adopt_plan:303")
	if chronicle != null:
		sync_from_chronicle(chronicle, structure_states)


func _apply_plan(_chronicle: Object, all_setls: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var by_id := {}
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:309")
	for s: Variant in all_setls:
		if s is Dictionary:
			by_id[int((s as Dictionary)["id"])] = s
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:312")
	var hub: Dictionary = hamlets[0]
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:313")
	hub["plan_id"] = String(plan_hamlets[0]["id"])
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:314")
	for k in hamlets.size():
		_by_key.erase(String(hamlets[k]["key"]))
		_by_settlement_id.erase(int(hamlets[k]["settlement_id"]))
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:317")
	hamlets.clear()
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:318")
	hamlets.append(hub)
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:319")
	_by_settlement_id[int(hub["settlement_id"])] = 0
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:320")
	_by_key[String(hub["key"])] = hub
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:321")
	for k in range(1, plan_hamlets.size()):
		var ph: Dictionary = plan_hamlets[k]
		var sid := int(ph["settlement_id"])
		if sid == 0 or _by_settlement_id.has(sid):
			sid = (3 << 56) | (k + 1)
		var srec: Dictionary = by_id.get(sid, {})
		var slot_def: Dictionary = HAMLET_SLOTS[mini(k, HAMLET_SLOTS.size() - 1)]
		var sname := String(srec.get("name", ph["name"] if String(ph["name"]) != "" else "Valley Hamlet %d" % (k + 1)))
		var cult := String(ph["culture"]) if String(ph["culture"]) != "" else String(srec.get("culture", ""))
		var key := String(ph["id"]) if String(ph["id"]) != "" else "country_%d" % k
		var h := {
			"index": k,
			"key": key,
			"plan_id": String(ph["id"]),
			"part": String(ph.get("part", "")),          # "town", "city" or "village" in the wide country
			"plan_tier": int(ph.get("tier", 0)),
			"kind": "hamlet",
			"settlement_id": sid,
			"name": sname,
			"recorded_name": sname,
			"pos_m": ph["pos"],
			"biome": StringName(String(ph["biome"])) if String(ph["biome"]) != "" else slot_def.biome,
			"culture": StringName(cult) if cult != "" else slot_def.culture,
			"structures": (slot_def.structures as Array).duplicate(true),
			"population": int(srec.get("population", 45)),
			"unrest": float(srec.get("unrest", 0.0)),
			"food_security": float(srec.get("food_security", 1.0)),
			"famine_months": int(srec.get("famine_months", 0)),
			"ruined": int(srec.get("ruined", 0)),
			"famine": false,
			"burned_granary": false,
			"bandits_cleared": false,
			"granary_resupplied": false,
			"grain_price": 1.0,
			"grain_band": "fair",
			"prices": {},
			"active_situations": [],
			"alert_badges": [],
		}
		if not _baseline_ruined.has(sid):
			_baseline_ruined[sid] = int(srec.get("ruined", 0))
		hamlets.append(h)
		_by_settlement_id[sid] = k
		_by_key[key] = h
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:365")
	roads.clear()
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:366")
	var edges: Array = []
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:367")
	for k in range(1, hamlets.size()):
		edges.append([String(hub["key"]), String(hamlets[k]["key"])])
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:369")
	for edge: Array in ROAD_EDGES:
		edges.append(edge)
	zzt = LoadTrace.zz(zzt, "valley_map.gd _apply_plan:371")
	for edge: Array in edges:
		var ka := String(edge[0])
		var kb := String(edge[1])
		if not (_by_key.has(ka) and _by_key.has(kb)):
			continue
		var pa: Vector2 = _by_key[ka]["pos_m"]
		var pb: Vector2 = _by_key[kb]["pos_m"]
		roads.append({"from": ka, "to": kb, "a": pa, "b": pb, "length_m": pa.distance_to(pb)})


func hub_hamlet() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return hamlets[0] if not hamlets.is_empty() else {}


func hub_settlement_id() -> int:
	var zzt := Time.get_ticks_usec()
	return int(hamlets[0]["settlement_id"]) if not hamlets.is_empty() else ((3 << 56) | 1)


## The Chronicle's settlement behind Halungard (0 without one).
func upland_settlement_id() -> int:
	var zzt := Time.get_ticks_usec()
	return int(hamlets[UPLAND_SLOT]["settlement_id"]) if hamlets.size() > UPLAND_SLOT else 0


func hamlet_by_settlement(settlement_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _by_settlement_id.has(settlement_id):
		return hamlets[int(_by_settlement_id[settlement_id])]
	zzt = LoadTrace.zz(zzt, "valley_map.gd hamlet_by_settlement:397")
	return {}


func dungeon_zone() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _by_key.get("valley_dungeon", {})


## Returns all unique biome StringNames represented across hamlets & valley zones.
func represented_biomes() -> Array[StringName]:
	var zzt := Time.get_ticks_usec()
	var seen := {}
	zzt = LoadTrace.zz(zzt, "valley_map.gd represented_biomes:407")
	var out: Array[StringName] = []
	zzt = LoadTrace.zz(zzt, "valley_map.gd represented_biomes:408")
	for h in hamlets:
		var b: StringName = h["biome"]
		if not seen.has(b):
			seen[b] = true
			out.append(b)
	zzt = LoadTrace.zz(zzt, "valley_map.gd represented_biomes:413")
	for z in zones:
		var b: StringName = z["biome"]
		if not seen.has(b):
			seen[b] = true
			out.append(b)
	zzt = LoadTrace.zz(zzt, "valley_map.gd represented_biomes:418")
	return out


## Returns all unique M4 structure types represented across the Valley roster.
func represented_structure_types() -> Array[StringName]:
	var zzt := Time.get_ticks_usec()
	var seen := {}
	zzt = LoadTrace.zz(zzt, "valley_map.gd represented_structure_types:424")
	var out: Array[StringName] = []
	zzt = LoadTrace.zz(zzt, "valley_map.gd represented_structure_types:425")
	for h in hamlets:
		for st: Dictionary in h["structures"]:
			var t: StringName = st["type"]
			if not seen.has(t):
				seen[t] = true
				out.append(t)
	zzt = LoadTrace.zz(zzt, "valley_map.gd represented_structure_types:431")
	for z in zones:
		for st: Dictionary in z["structures"]:
			var t: StringName = st["type"]
			if not seen.has(t):
				seen[t] = true
				out.append(t)
	zzt = LoadTrace.zz(zzt, "valley_map.gd represented_structure_types:437")
	return out


## Verifies via BFS that every hamlet and the small dungeon are reachable over the road graph from hub.
func verify_road_connectivity() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var adj := {}
	zzt = LoadTrace.zz(zzt, "valley_map.gd verify_road_connectivity:443")
	for k in _by_key.keys():
		adj[k] = []
	zzt = LoadTrace.zz(zzt, "valley_map.gd verify_road_connectivity:445")
	for r in roads:
		(adj[r["from"]] as Array).append(r["to"])
		(adj[r["to"]] as Array).append(r["from"])
	zzt = LoadTrace.zz(zzt, "valley_map.gd verify_road_connectivity:448")
	var start := "hub_meadow"
	zzt = LoadTrace.zz(zzt, "valley_map.gd verify_road_connectivity:449")
	var visited := {start: true}
	zzt = LoadTrace.zz(zzt, "valley_map.gd verify_road_connectivity:450")
	var q: Array[String] = [start]
	zzt = LoadTrace.zz(zzt, "valley_map.gd verify_road_connectivity:451")
	while not q.is_empty():
		var cur: String = q.pop_front()
		for nxt: String in adj.get(cur, []):
			if not visited.has(nxt):
				visited[nxt] = true
				q.append(nxt)
	zzt = LoadTrace.zz(zzt, "valley_map.gd verify_road_connectivity:457")
	var missing: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_map.gd verify_road_connectivity:458")
	for k in _by_key.keys():
		if not visited.has(k):
			missing.append(String(k))
	zzt = LoadTrace.zz(zzt, "valley_map.gd verify_road_connectivity:461")
	return {
		"connected": missing.is_empty(),
		"visited_count": visited.size(),
		"total_nodes": _by_key.size(),
		"road_count": roads.size(),
		"missing": missing,
	}


## Syncs all hamlet markers, prices, famine/burn/threat badges, and live physical caravan routes from ChronicleView.
func sync_from_chronicle(chronicle: Object, structure_states: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	if chronicle == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_map.gd sync_from_chronicle:474")
	var view: Object = chronicle.call(&"view")
	zzt = LoadTrace.zz(zzt, "valley_map.gd sync_from_chronicle:475")
	var setls_by_id := {}
	zzt = LoadTrace.zz(zzt, "valley_map.gd sync_from_chronicle:476")
	var setl_names := {}
	zzt = LoadTrace.zz(zzt, "valley_map.gd sync_from_chronicle:477")
	for s in chronicle.call(&"get_settlements"):
		if s is Dictionary:
			var sid := int((s as Dictionary)["id"])
			setls_by_id[sid] = s
			setl_names[sid] = String((s as Dictionary).get("name", "Settlement"))

	zzt = LoadTrace.zz(zzt, "valley_map.gd sync_from_chronicle:483")
	for h in hamlets:
		var sid := int(h["settlement_id"])
		var srec: Dictionary = setls_by_id.get(sid, {})
		var st_ovr: Dictionary = structure_states.get(sid, {})
		var pboard: Dictionary = view.call(&"prices", sid)
		var prices_map := {}
		var g_price := 1.0
		var g_band := "fair"
		for g in pboard.get("goods", []):
			if g is Dictionary:
				var gd: Dictionary = g
				var tid := String(gd.get("theme_id", gd.get("core_token", "good")))
				var pr := float(gd.get("price", 1.0))
				var bnd := String(gd.get("band", "fair"))
				var rt := float(gd.get("index_ratio", 1.0))
				if place_lands.has(sid):   # cloud CT: a country place by its land
					rt = LandWorth.place_ratio(self, sid, tid, rt)
					pr = float(gd.get("base", 1.0)) * rt
					bnd = LandWorth.band(rt)
				prices_map[tid] = {
					"price": pr,
					"index_ratio": rt,
					"band": bnd,
					"stock": float(gd.get("stock", 0.0)),
					"demand": float(gd.get("demand", 0.0)),
				}
				if tid == "grain":
					g_price = pr
					g_band = bnd

		var sits: Array[Dictionary] = []
		var open_kinds := {}
		for s in view.call(&"get_active_situations", sid):
			if s is Dictionary:
				var sd: Dictionary = s
				var sk := String(sd.get("kind_token", ""))
				open_kinds[sk] = true
				sits.append({
					"id": int(sd.get("id", 0)),
					"kind": sk,
					"stage": String(sd.get("clock_stage_token", "simmer")),
					"days_remaining": maxi(0, int(sd.get("days_remaining", 0))),
					"player_linked": bool(sd.get("player_linked", false)),
				})
		sits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

		var famine_m := int(srec.get("famine_months", 0))
		var food_sec := float(srec.get("food_security", 1.0))
		var ruined_now := int(srec.get("ruined", 0))
		var burned := bool(st_ovr.get("granary_burned", false)) or (ruined_now > int(_baseline_ruined.get(sid, 0)))
		var is_famine := famine_m > 0 or g_band == "scarce" or food_sec < 0.35

		var badges: Array[String] = []
		if is_famine:
			badges.append("FAMINE")
		if burned:
			badges.append("GRANARY BURNED")
		if bool(st_ovr.get("granary_resupplied", false)):
			badges.append("GRAIN RELIEVED")
		if open_kinds.has("shortage"):
			badges.append("SHORTAGE")
		if open_kinds.has("threat"):
			badges.append("RAID THREAT")
		if open_kinds.has("caravan_missing"):
			badges.append("CARAVAN MISSING")
		if bool(st_ovr.get("bandits_cleared", false)):
			badges.append("RAIDERS CLEARED")

		h["population"] = int(srec.get("population", h["population"]))
		h["unrest"] = float(srec.get("unrest", 0.0))
		h["food_security"] = food_sec
		h["famine_months"] = famine_m
		h["ruined"] = ruined_now
		h["famine"] = is_famine
		h["burned_granary"] = burned
		h["bandits_cleared"] = bool(st_ovr.get("bandits_cleared", false))
		h["granary_resupplied"] = bool(st_ovr.get("granary_resupplied", false))
		h["grain_price"] = g_price
		h["grain_band"] = g_band
		h["prices"] = prices_map
		h["active_situations"] = sits
		h["alert_badges"] = badges

	# Project live Chronicle caravans onto the Valley road edges!
	zzt = LoadTrace.zz(zzt, "valley_map.gd sync_from_chronicle:567")
	caravans.clear()
	zzt = LoadTrace.zz(zzt, "valley_map.gd sync_from_chronicle:568")
	var raw_caravans: Array = view.call(&"get_active_caravans")
	zzt = LoadTrace.zz(zzt, "valley_map.gd sync_from_chronicle:569")
	var hub_sid := hub_settlement_id()
	zzt = LoadTrace.zz(zzt, "valley_map.gd sync_from_chronicle:570")
	for ci in raw_caravans.size():
		var c: Variant = raw_caravans[ci]
		if not (c is Dictionary):
			continue
		var cd: Dictionary = c
		var cid := int(cd.get("id", 0))
		var orig := int(cd.get("origin", 0))
		var dest := int(cd.get("destination", 0))
		var status := String(cd.get("status", "idle"))
		var prog := clampf(float(cd.get("progress", 0)) / 1000.0, 0.0, 1.0)
		var orig_h := hamlet_by_settlement(orig)
		var dest_h := hamlet_by_settlement(dest)
		var p_a: Vector2 = orig_h["pos_m"] if not orig_h.is_empty() else hamlets[posmod(cid, hamlets.size())]["pos_m"]
		var p_b: Vector2 = dest_h["pos_m"] if not dest_h.is_empty() else hamlets[posmod(cid + 1, hamlets.size())]["pos_m"]
		if p_a == p_b and hamlets.size() >= 2:
			p_b = hamlets[(int(orig_h.get("index", 0)) + 1) % hamlets.size()]["pos_m"]
		var pos_m := p_a.lerp(p_b, prog)
		var cargo_arr: Variant = cd.get("cargo", PackedFloat32Array())
		var cargo_total := 0.0
		if cargo_arr is PackedFloat32Array or cargo_arr is Array:
			for v in cargo_arr:
				cargo_total += float(v)
		var near_hub := (orig == hub_sid or dest == hub_sid or pos_m.length() < 320.0)
		caravans.append({
			"id": cid,
			"origin": orig,
			"destination": dest,
			"origin_name": String(setl_names.get(orig, "Valley Road")),
			"dest_name": String(setl_names.get(dest, "Market")),
			"status": status,
			"progress": prog,
			"pos_m": pos_m,
			"guard_strength": float(cd.get("guard_strength", 0.0)),
			"cargo_total": cargo_total,
			"cargo_manifest": str(cd.get("cargo_manifest", "")),
			"near_hub": near_hub,
		})
	zzt = LoadTrace.zz(zzt, "valley_map.gd sync_from_chronicle:607")
	caravans.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))


## Returns active in-transit caravans prioritized near the hub hamlet first.
func active_road_caravans(limit := 6) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_map.gd active_road_caravans:613")
	for c in caravans:
		if String(c["status"]) != "idle":
			out.append(c)
	zzt = LoadTrace.zz(zzt, "valley_map.gd active_road_caravans:616")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["near_hub"]) != bool(b["near_hub"]):
			return bool(a["near_hub"])
		return int(a["id"]) < int(b["id"]))
	zzt = LoadTrace.zz(zzt, "valley_map.gd active_road_caravans:620")
	if out.size() > limit:
		out.resize(limit)
	zzt = LoadTrace.zz(zzt, "valley_map.gd active_road_caravans:622")
	return out


## Deterministic SHA-256 hash of the entire Local Map surface (hamlet markers, badges, prices, caravans).
func map_state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	var lines: PackedStringArray = []
	zzt = LoadTrace.zz(zzt, "valley_map.gd map_state_hash:628")
	for h in hamlets:
		var badges_s := ",".join(PackedStringArray(h["alert_badges"]))
		var sit_parts: PackedStringArray = []
		for s: Dictionary in h["active_situations"]:
			sit_parts.append("%d:%s:%s:%d" % [int(s["id"]), String(s["kind"]), String(s["stage"]), int(s["days_remaining"])])
		lines.append("H|%d|%s|%.3f|%s|fam=%s|burn=%s|clr=%s|res=%s|unr=%.3f|fs=%.3f|b=[%s]|s=[%s]" % [
			int(h["settlement_id"]), String(h["recorded_name"]), float(h["grain_price"]), String(h["grain_band"]),
			str(bool(h["famine"])), str(bool(h["burned_granary"])), str(bool(h["bandits_cleared"])),
			str(bool(h["granary_resupplied"])), float(h["unrest"]), float(h["food_security"]),
			badges_s, ";".join(sit_parts),
		])
	zzt = LoadTrace.zz(zzt, "valley_map.gd map_state_hash:639")
	for c in caravans:
		var pm: Vector2 = c["pos_m"]
		lines.append("C|%d|%d->%d|%s|%.3f|%.1f,%.1f|%.1f" % [
			int(c["id"]), int(c["origin"]), int(c["destination"]), String(c["status"]),
			float(c["progress"]), pm.x, pm.y, float(c["cargo_total"]),
		])
	zzt = LoadTrace.zz(zzt, "valley_map.gd map_state_hash:645")
	return "\n".join(lines).sha256_text()


func summary_for_settlement(settlement_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := hamlet_by_settlement(settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_map.gd summary_for_settlement:650")
	if h.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_map.gd summary_for_settlement:652")
	return {
		"settlement_id": int(h["settlement_id"]),
		"name": String(h["name"]),
		"biome": String(h["biome"]),
		"culture": String(h["culture"]),
		"famine": bool(h["famine"]),
		"burned_granary": bool(h["burned_granary"]),
		"bandits_cleared": bool(h["bandits_cleared"]),
		"granary_resupplied": bool(h["granary_resupplied"]),
		"grain_price": float(h["grain_price"]),
		"grain_band": String(h["grain_band"]),
		"alert_badges": (h["alert_badges"] as Array).duplicate(),
		"active_situations": (h["active_situations"] as Array).duplicate(true),
		"map_hash": map_state_hash(),
	}


func to_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var br := {}
	zzt = LoadTrace.zz(zzt, "valley_map.gd to_dict:671")
	var br_keys := _baseline_ruined.keys()
	zzt = LoadTrace.zz(zzt, "valley_map.gd to_dict:672")
	br_keys.sort()
	zzt = LoadTrace.zz(zzt, "valley_map.gd to_dict:673")
	for k in br_keys:
		br[str(int(k))] = int(_baseline_ruined[k])
	zzt = LoadTrace.zz(zzt, "valley_map.gd to_dict:675")
	var hs: Array = []
	zzt = LoadTrace.zz(zzt, "valley_map.gd to_dict:676")
	for h in hamlets:
		hs.append({
			"settlement_id": int(h["settlement_id"]),
			"name": String(h["recorded_name"]),
			"key": String(h["key"]),
		})
	zzt = LoadTrace.zz(zzt, "valley_map.gd to_dict:682")
	return {
		"seed": seed,
		"baseline_ruined": br,
		"hamlets": hs,
	}


func from_dict(d: Dictionary, chronicle: Object, structure_states: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary):
		return
	zzt = LoadTrace.zz(zzt, "valley_map.gd from_dict:692")
	var hs: Array = d.get("hamlets", [])
	zzt = LoadTrace.zz(zzt, "valley_map.gd from_dict:693")
	var focus_sid := int((hs[0] as Dictionary).get("settlement_id", 0)) if not hs.is_empty() and hs[0] is Dictionary else 0
	zzt = LoadTrace.zz(zzt, "valley_map.gd from_dict:694")
	build_from_chronicle(chronicle, focus_sid)
	zzt = LoadTrace.zz(zzt, "valley_map.gd from_dict:695")
	var br: Variant = d.get("baseline_ruined", {})
	zzt = LoadTrace.zz(zzt, "valley_map.gd from_dict:696")
	if br is Dictionary:
		_baseline_ruined.clear()
		for k in (br as Dictionary):
			var ks := String(k)
			if ks.is_valid_int():
				_baseline_ruined[ks.to_int()] = int((br as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "valley_map.gd from_dict:702")
	sync_from_chronicle(chronicle, structure_states)
