class_name CaravanRouteSim
extends RefCounted
## Authoritative Deterministic Integer Simulation of Physical Caravan Parties, Escort Contracts,
## Bandit Ambushes, Highway Robbery & Living Trade-Route Economy Coupling (`docs/GAME_PLAN.md` §7.3).
##
## Features:
##   - Traverses real C++ `Chronicle` inter-settlement road networks with integer meter progress
##     & 4-way facing updates (`covered_trade_wagon`, `armoured_bullion_cart`, `pack_mule_train`,
##     shifting into `roadside_camp_laager` during storms or night halts).
##   - Live cargo manifests across all 8 trade commodities (`grain`, `iron`, `timber`, `cloth`,
##     `salt`, `spices`, `ale`, `tools`): safe delivery lowers destination scarcity/price band &
##     credits merchant wealth; destroyed/looted caravans trigger genuine destination price spikes,
##     emit `PoiRegistry`-schema `sand_swallowed_caravan` caravan-loss cargo manifests, and surface
##     `NoticeFeed` trade-disruption rumours (`CaravanLost`, `PriceShock`, `caravan_missing`).
##   - 5 deterministic road encounters (`toll_house_checkpoint`, `bandit_ambush`, `broken_axle_repair`,
##     `rival_merchant_parley`, `storm_camp_halt`) reacting to escort strength, road patrol safety,
##     weather severity, and player commands.
##   - 5 slot-scoped `CommandOps` (`caravan_accept_escort`, `caravan_defend_ambush`, `caravan_pay_toll`,
##     `caravan_raid_cargo`, `caravan_trade_enroute`) with strict 2-player (`slot 0` vs `slot 1`)
##     isolation, direct `ItemLedger` cargo/heirloom minting, unlawful `Deed` emission & witness bounty.
##   - Lossless `$i64` serialization (`export_state_dict` / `import_state_dict`) and `SaveGame`
##     Format-3 `.rlmsav` round-trip (`pack_format3_envelope` / `unpack_format3_envelope`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO `var_to_bytes`,
## ZERO `to_dict`/`from_dict` (keeps `save_audit` 0-error).

const SCHEMA_FORMAT := "realm-caravan-route-sim/1"
const SCHEMA_VERSION := 1
const BPS_BASE := 10000
const MIN_PRICE_BPS := 6500
const MAX_PRICE_BPS := 26000
const VOXELS_PER_METER := 16

const CARAVAN_COMMANDS := [
	[&"caravan_accept_escort", CommandOps.Route.SIM, ["caravan_id"]],
	[&"caravan_defend_ambush", CommandOps.Route.SIM, ["caravan_id"]],
	[&"caravan_pay_toll",      CommandOps.Route.SIM, ["caravan_id"]],
	[&"caravan_raid_cargo",    CommandOps.Route.SIM, ["caravan_id"]],
	[&"caravan_trade_enroute", CommandOps.Route.SIM, ["caravan_id", "good_id", "qty"]],
]

const COMMODITY_ORDER: Array[String] = [
	"grain", "iron", "timber", "cloth", "salt", "spices", "ale", "tools",
]

const COMMODITY_SPECS := {
	"grain":  {"id": "grain",  "label": "Sealed Barley Sacks",     "base_cp": 14, "unit_decikg": 12, "poi_token": "grain",  "chest_id": "chest_lead_wagon",      "max_bury_milli": 850},
	"iron":   {"id": "iron",   "label": "Stamped Trade Ingots",    "base_cp": 34, "unit_decikg": 18, "poi_token": "iron",   "chest_id": "chest_lead_wagon",      "max_bury_milli": 850},
	"timber": {"id": "timber", "label": "Seasoned Oak Beams",      "base_cp": 20, "unit_decikg": 22, "poi_token": "timber", "chest_id": "chest_lead_wagon",      "max_bury_milli": 850},
	"cloth":  {"id": "cloth",  "label": "Dyed Caravan Linen",      "base_cp": 26, "unit_decikg": 8,  "poi_token": "cloth",  "chest_id": "chest_lead_wagon",      "max_bury_milli": 850},
	"salt":   {"id": "salt",   "label": "Cured Mine-Salt Barrels", "base_cp": 30, "unit_decikg": 14, "poi_token": "salt",   "chest_id": "chest_spice_crate",     "max_bury_milli": 600},
	"spices": {"id": "spices", "label": "Desert Saffron & Pepper", "base_cp": 52, "unit_decikg": 4,  "poi_token": "spice",  "chest_id": "chest_spice_crate",     "max_bury_milli": 600},
	"ale":    {"id": "ale",    "label": "Iron-Hooped Ale Casks",   "base_cp": 18, "unit_decikg": 15, "poi_token": "ale",    "chest_id": "chest_lead_wagon",      "max_bury_milli": 850},
	"tools":  {"id": "tools",  "label": "Forged Wheelwright Tools","base_cp": 44, "unit_decikg": 11, "poi_token": "tools",  "chest_id": "chest_guild_strongbox", "max_bury_milli": 300},
}

const VALID_ENCOUNTERS: Array[String] = [
	"toll_house_checkpoint",
	"bandit_ambush",
	"broken_axle_repair",
	"rival_merchant_parley",
	"storm_camp_halt",
]

const VALID_WEATHERS: Array[String] = [
	"clear", "cloudy", "drizzle", "rain", "downpour", "storm",
]

const WEATHER_SEVERITY := {
	"clear": 0,
	"cloudy": 15,
	"drizzle": 30,
	"rain": 50,
	"downpour": 70,
	"storm": 92,
}

const ASSEMBLY_SPECS := {
	"covered_trade_wagon":   {"speed_m_per_tick": 65, "base_escort": 12, "cargo_slots": 4, "escort_fee_cp": 140},
	"armoured_bullion_cart": {"speed_m_per_tick": 52, "base_escort": 22, "cargo_slots": 3, "escort_fee_cp": 220},
	"pack_mule_train":       {"speed_m_per_tick": 78, "base_escort": 8,  "cargo_slots": 3, "escort_fee_cp": 110},
}

const MERCHANT_HOUSES: Array[String] = [
	"House Vane & Co.",
	"Redmere Salt Factors",
	"Harrow Ironmongers",
	"Amber Road Syndicate",
	"Oakhaven Clothiers",
	"Ironwheel Bullion Guild",
]

var world_seed: int = 1
var current_tick: int = 1440
var chronicle_bound: bool = false
var chronicle_active_caravans_seen: int = 0
var next_caravan_seq: int = 1
var next_deed_seq: int = 1
var next_notice_seq: int = 1

## Authoritative integer-indexed world tables (stringified integer keys in serialized dicts for JSON safety)
var settlements: Dictionary = {}             # int settlement_id -> Dictionary
var road_edges: Dictionary = {}              # String edge_key -> Dictionary
var adjacency: Dictionary = {}               # int settlement_id -> Array[String edge_key]
var caravans: Dictionary = {}                # int caravan_id -> Dictionary
var slots: Dictionary = {}                   # int player_slot -> Dictionary
var caravan_loss_records: Array[Dictionary] = []
var deed_log: Array[Dictionary] = []
var encounter_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 1, p_tick: int = 1440) -> void:
	world_seed = p_world_seed
	current_tick = p_tick
	ensure_commands_registered()


static func ensure_commands_registered() -> void:
	for row: Array in CARAVAN_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ===================================================================== Integer Helpers & Price Bands

static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in d.keys():
		out.append(String(k))
	out.sort()
	return out


static func edge_key_for(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


static func price_band_for_bps(bps: int) -> String:
	if bps <= 8500:
		return "glut"
	if bps <= 9400:
		return "cheap"
	if bps < 11000:
		return "normal"
	if bps < 13000:
		return "dear"
	return "scarce"


static func unit_price_cp_from_bps(good_id: String, bps: int) -> int:
	var spec: Dictionary = COMMODITY_SPECS.get(good_id, {"base_cp": 20})
	var base_cp := int(spec["base_cp"])
	return maxi(2, (base_cp * bps + (BPS_BASE / 2)) / BPS_BASE)


static func _isqrt(n: int) -> int:
	if n <= 0:
		return 0
	var x := n
	var y := (x + 1) / 2
	while y < x:
		x = y
		y = (x + n / x) / 2
	return x


func _alloc_caravan_id(origin_id: int, dest_id: int) -> int:
	var seq := next_caravan_seq
	next_caravan_seq += 1
	var mix := RealmRng.draw_u64(world_seed, origin_id ^ dest_id, RealmRng.STREAM_ECO_CARAVAN, seq, current_tick)
	# Strictly > 2^53 (bit 59 set, positive int64) to exercise lossless $i64 persistence!
	return (1 << 59) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_poi_loss_id(caravan_id: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, caravan_id, RealmRng.STREAM_WG_POI, next_deed_seq, current_tick)
	return (1 << 58) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_deed_id(player_slot: int, caravan_id: int) -> int:
	var seq := next_deed_seq
	next_deed_seq += 1
	var mix := RealmRng.draw_u64(world_seed, caravan_id ^ (player_slot * 104729), RealmRng.STREAM_POL_JUSTICE, seq, current_tick)
	return (1 << 57) | (mix & 0x01FFFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle (2+ Players Isolated)

func join_slot(player_slot: int, person_id: int, display_name: String, start_coin_cp: int = 300) -> Dictionary:
	if player_slot < 0 or player_slot >= SaveGame.SHARED_SECTION:
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean := display_name.strip_edges()
	if clean.is_empty():
		clean = "Wayfarer_%d" % player_slot
	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean,
		"coin_cp": start_coin_cp,
		"faction_standing": {},      # String(faction_id) -> int standing (-100..100)
		"bounty_by_faction": {},     # String(faction_id) -> int bounty_cp
		"active_escort_ids": [],     # Array[int]
		"completed_escorts": 0,
		"raids_committed": 0,
		"escort_payouts_cp": 0,
		"tolls_paid_cp": 0,
		"enroute_trades": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_slot_total_bounty(player_slot: int) -> int:
	if not slots.has(player_slot):
		return 0
	var bmap: Dictionary = (slots[player_slot] as Dictionary)["bounty_by_faction"]
	var total := 0
	for v in bmap.values():
		total += int(v)
	return total


func get_slot_standing(player_slot: int, faction_id: int) -> int:
	if not slots.has(player_slot):
		return 0
	var smap: Dictionary = (slots[player_slot] as Dictionary)["faction_standing"]
	return int(smap.get(str(faction_id), 0))


# ===================================================================== Live Chronicle Road Graph & Markets Sync

## Loads real settlements, inter-settlement road graph & initial commodity price bands from a live
## C++ `Chronicle` GDExtension instance!
func sync_from_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "chronicle_unavailable"}
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	settlements.clear()
	road_edges.clear()
	adjacency.clear()

	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
	chronicle_bound = true
	chronicle_active_caravans_seen = 0
	if chronicle.has_method(&"view"):
		var v: Object = chronicle.call(&"view")
		if v != null and v.has_method(&"get_active_caravans"):
			chronicle_active_caravans_seen = (v.call(&"get_active_caravans") as Array).size()

	var raw_setls: Array[Dictionary] = []
	for sv: Variant in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			raw_setls.append(sv as Dictionary)
	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var raw_roads: Dictionary = {}
	for sd: Dictionary in raw_setls:
		var sid := int(sd["id"])
		var xm := int(sd.get("x", 0)) / VOXELS_PER_METER
		var zm := int(sd.get("z", 0)) / VOXELS_PER_METER
		var tier := clampi(int(sd.get("tier", 1)), 0, 4)
		var pop := maxi(40, int(sd.get("population", 120)))
		var owner := int(sd.get("owner", 1))
		if owner == 0:
			owner = 1

		# Read real Chronicle price ratios when available
		var ch_bps := {}
		var pb_v: Variant = null
		if chronicle.has_method(&"get_settlement_prices"):
			pb_v = chronicle.call(&"get_settlement_prices", sid)
		elif chronicle.has_method(&"prices"):
			pb_v = chronicle.call(&"prices", sid)
		if pb_v is Dictionary and (pb_v as Dictionary).get("goods") is Array:
			for gv: Variant in ((pb_v as Dictionary)["goods"] as Array):
				if gv is Dictionary:
					var gd: Dictionary = gv
					var tok := String(gd.get("core_token", gd.get("theme_id", ""))).to_lower()
					var ratio := float(gd.get("index_ratio", 1.0))
					if tok != "" and is_finite(ratio) and ratio > 0.0:
						ch_bps[tok] = clampi(int(round(ratio * float(BPS_BASE))), MIN_PRICE_BPS, MAX_PRICE_BPS)

		var stock_map := {}
		var bps_map := {}
		for ci in COMMODITY_ORDER.size():
			var gid: String = COMMODITY_ORDER[ci]
			var spec: Dictionary = COMMODITY_SPECS[gid]
			var ptok := String(spec["poi_token"])
			var jitter := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_ECO_PRICE, 10 + ci, 0, -650, 650)
			var init_bps: int = int(ch_bps.get(gid, ch_bps.get(ptok, BPS_BASE))) + jitter
			bps_map[gid] = clampi(init_bps, 8600, 11800)
			var base_stock := 36 + tier * 14 + RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_ECO_PRODUCTION, 10 + ci, 0, 0, 28)
			stock_map[gid] = base_stock

		settlements[sid] = {
			"id": sid,
			"name": String(sd.get("name", "Settlement_%d" % sid)),
			"x_m": xm,
			"z_m": zm,
			"tier": tier,
			"population": pop,
			"owner_faction": owner,
			"merchant_wealth_cp": 1500 + tier * 700 + pop * 2,
			"stock": stock_map,
			"price_bps": bps_map,
			"deliveries_received": 0,
			"caravans_lost_inbound": 0,
		}
		adjacency[sid] = []

		var rlist: Array[int] = []
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).get("roads") is Array:
				for rv: Variant in ((desc_v as Dictionary)["roads"] as Array):
					if rv is Dictionary:
						var tid := int((rv as Dictionary).get("to", 0))
						if tid != 0 and tid != sid:
							rlist.append(tid)
		raw_roads[sid] = rlist

	# Register all Chronicle-declared road edges
	var sids := _sorted_int_keys(settlements)
	for sid: int in sids:
		var rlist: Array = raw_roads.get(sid, [])
		for tid_v in rlist:
			var tid := int(tid_v)
			if settlements.has(tid) and tid != sid:
				_add_road_edge(sid, tid, true)

	# Guarantee every settlement sits on a connected trade road network (nearest neighbor bridge if isolated)
	for i in sids.size():
		var a := sids[i]
		if (adjacency[a] as Array).is_empty() and sids.size() >= 2:
			var best_b := sids[0] if i != 0 else sids[1]
			var best_d := 1 << 60
			for b: int in sids:
				if b == a:
					continue
				var d := _settlement_dist_m(a, b)
				if d < best_d:
					best_d = d
					best_b = b
			_add_road_edge(a, best_b, false)

	# Ensure single connected component across all settlements so any pair can dispatch caravans!
	var visited := {}
	if not sids.is_empty():
		var stack: Array[int] = [sids[0]]
		visited[sids[0]] = true
		while true:
			while not stack.is_empty():
				var u: int = stack.pop_back()
				for ek: String in adjacency[u]:
					var e: Dictionary = road_edges[ek]
					var nb := int(e["to_id"]) if int(e["from_id"]) == u else int(e["from_id"])
					if not visited.has(nb):
						visited[nb] = true
						stack.append(nb)
			if visited.size() >= sids.size():
				break
			var best_u := -1
			var best_v := -1
			var best_dist := 1 << 60
			for u: int in _sorted_int_keys(visited):
				for v: int in sids:
					if visited.has(v):
						continue
					var d := _settlement_dist_m(u, v)
					if d < best_dist:
						best_dist = d
						best_u = u
						best_v = v
			if best_u != -1 and best_v != -1:
				_add_road_edge(best_u, best_v, false)
				visited[best_v] = true
				stack.append(best_v)
			else:
				break

	return {
		"ok": true,
		"settlement_count": settlements.size(),
		"road_edge_count": road_edges.size(),
		"chronicle_bound": chronicle_bound,
		"chronicle_active_caravans_seen": chronicle_active_caravans_seen,
	}


func _settlement_dist_m(a: int, b: int) -> int:
	var sa: Dictionary = settlements[a]
	var sb: Dictionary = settlements[b]
	var dx := int(sa["x_m"]) - int(sb["x_m"])
	var dz := int(sa["z_m"]) - int(sb["z_m"])
	return maxi(180, _isqrt(dx * dx + dz * dz))


func _add_road_edge(a: int, b: int, from_chronicle: bool) -> String:
	var lo := mini(a, b)
	var hi := maxi(a, b)
	var ek := edge_key_for(lo, hi)
	if road_edges.has(ek):
		return ek
	var dist := _settlement_dist_m(lo, hi)
	var eh := RealmRng.hash_string(ek)
	var safety := RealmRng.draw_int_range(world_seed, eh, RealmRng.STREAM_WG_ROADS, 1, 0, 35, 82)
	var has_toll := RealmRng.draw_int_range(world_seed, eh, RealmRng.STREAM_WG_ROADS, 2, 0, 0, 99) < 35
	var toll_cp := 18 + RealmRng.draw_int_range(world_seed, eh, RealmRng.STREAM_WG_ROADS, 3, 0, 0, 22)
	road_edges[ek] = {
		"edge_key": ek,
		"from_id": lo,
		"to_id": hi,
		"distance_m": dist,
		"from_chronicle": from_chronicle,
		"patrol_safety": safety,       # 0..100 (higher = safer)
		"weather": "clear",
		"weather_severity": 0,         # 0..100 (>= 75 forces storm_camp_halt!)
		"has_toll_house": has_toll,
		"toll_cp": toll_cp,
		"forced_encounter": "",
		"traffic_count": 0,
	}
	(adjacency[lo] as Array).append(ek)
	(adjacency[hi] as Array).append(ek)
	(adjacency[lo] as Array).sort()
	(adjacency[hi] as Array).sort()
	return ek


## Configures deterministic road patrol safety, weather, toll house, or forced encounter on an edge.
func set_road_conditions(
	from_id: int,
	to_id: int,
	patrol_safety: int = -1,
	weather: String = "",
	has_toll_house: Variant = null,
	toll_cp: int = -1,
	forced_encounter: String = ""
) -> Dictionary:
	var ek := edge_key_for(from_id, to_id)
	if not road_edges.has(ek):
		return {"ok": false, "error": "unknown_road_edge"}
	var e: Dictionary = road_edges[ek]
	if patrol_safety >= 0:
		e["patrol_safety"] = clampi(patrol_safety, 0, 100)
	if weather != "":
		if not (weather in VALID_WEATHERS):
			return {"ok": false, "error": "invalid_weather"}
		e["weather"] = weather
		e["weather_severity"] = int(WEATHER_SEVERITY[weather])
	if has_toll_house is bool:
		e["has_toll_house"] = bool(has_toll_house)
	if toll_cp >= 0:
		e["toll_cp"] = toll_cp
	if forced_encounter != "":
		if forced_encounter == "none":
			e["forced_encounter"] = ""
		elif forced_encounter in VALID_ENCOUNTERS:
			e["forced_encounter"] = forced_encounter
		else:
			return {"ok": false, "error": "invalid_encounter_kind"}
	return {"ok": true, "edge": e.duplicate(true)}


## Deterministic integer Dijkstra shortest road path between two settlements.
func find_road_route(origin_id: int, dest_id: int) -> Dictionary:
	if not settlements.has(origin_id) or not settlements.has(dest_id):
		return {"ok": false, "error": "invalid_settlement_id"}
	if origin_id == dest_id:
		return {"ok": false, "error": "origin_equals_destination"}

	var dist := {}
	var prev_node := {}
	var prev_edge := {}
	var unvisited: Array[int] = _sorted_int_keys(settlements)
	for sid: int in unvisited:
		dist[sid] = 1 << 60
	dist[origin_id] = 0

	while not unvisited.is_empty():
		var best_i := 0
		var best_u := unvisited[0]
		var best_d := int(dist[best_u])
		for i in range(1, unvisited.size()):
			var cand := unvisited[i]
			var cd := int(dist[cand])
			if cd < best_d or (cd == best_d and cand < best_u):
				best_d = cd
				best_u = cand
				best_i = i
		unvisited.remove_at(best_i)
		if best_u == dest_id or best_d >= (1 << 59):
			break
		for ek: String in adjacency.get(best_u, []):
			var e: Dictionary = road_edges[ek]
			var nb := int(e["to_id"]) if int(e["from_id"]) == best_u else int(e["from_id"])
			var alt := best_d + int(e["distance_m"])
			if alt < int(dist[nb]):
				dist[nb] = alt
				prev_node[nb] = best_u
				prev_edge[nb] = ek

	if not prev_node.has(dest_id):
		return {"ok": false, "error": "unreachable_destination"}

	var nodes: Array[int] = []
	var edges: Array[String] = []
	var cur := dest_id
	while cur != origin_id:
		nodes.push_front(cur)
		edges.push_front(String(prev_edge[cur]))
		cur = int(prev_node[cur])
	nodes.push_front(origin_id)

	return {
		"ok": true,
		"nodes": nodes,
		"edges": edges,
		"total_distance_m": int(dist[dest_id]),
		"hops": edges.size(),
	}


# ===================================================================== Market Queries

func get_settlement_market(settlement_id: int) -> Dictionary:
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown_settlement"}
	var s: Dictionary = settlements[settlement_id]
	var rows: Dictionary = {}
	var bps_map: Dictionary = s["price_bps"]
	var stk_map: Dictionary = s["stock"]
	for gid: String in COMMODITY_ORDER:
		var bps := int(bps_map[gid])
		rows[gid] = {
			"good_id": gid,
			"label": String((COMMODITY_SPECS[gid] as Dictionary)["label"]),
			"stock": int(stk_map[gid]),
			"price_bps": bps,
			"unit_price_cp": unit_price_cp_from_bps(gid, bps),
			"price_band": price_band_for_bps(bps),
		}
	return {
		"ok": true,
		"settlement_id": settlement_id,
		"name": String(s["name"]),
		"merchant_wealth_cp": int(s["merchant_wealth_cp"]),
		"deliveries_received": int(s["deliveries_received"]),
		"caravans_lost_inbound": int(s["caravans_lost_inbound"]),
		"goods": rows,
	}


func get_good_price_bps(settlement_id: int, good_id: String) -> int:
	if not settlements.has(settlement_id):
		return BPS_BASE
	return int(((settlements[settlement_id] as Dictionary)["price_bps"] as Dictionary).get(good_id, BPS_BASE))


func get_good_price_cp(settlement_id: int, good_id: String) -> int:
	return unit_price_cp_from_bps(good_id, get_good_price_bps(settlement_id, good_id))


# ===================================================================== Caravan Dispatch & Physical Movement

## Dispatches a physical caravan party with a live priced cargo manifest along the Chronicle road graph.
func dispatch_caravan(
	origin_id: int,
	dest_id: int,
	assembly_kind: String = "covered_trade_wagon",
	manifest_goods: Array = [],
	base_escort_override: int = -1
) -> Dictionary:
	if not ASSEMBLY_SPECS.has(assembly_kind):
		return {"ok": false, "error": "unknown_assembly_kind"}
	var route := find_road_route(origin_id, dest_id)
	if not bool(route["ok"]):
		return route

	var orig: Dictionary = settlements[origin_id]
	var dest: Dictionary = settlements[dest_id]
	var spec: Dictionary = ASSEMBLY_SPECS[assembly_kind]
	var cid := _alloc_caravan_id(origin_id, dest_id)

	var chosen_goods: Array[String] = []
	if not manifest_goods.is_empty():
		for gv in manifest_goods:
			var gs := String(gv).strip_edges().to_lower()
			if COMMODITY_SPECS.has(gs) and not (gs in chosen_goods):
				chosen_goods.append(gs)
	if chosen_goods.is_empty():
		# Pick commodities with highest destination-minus-origin arbitrage spread deterministically!
		var scored: Array[Dictionary] = []
		for ci in COMMODITY_ORDER.size():
			var gid: String = COMMODITY_ORDER[ci]
			var spread := get_good_price_bps(dest_id, gid) - get_good_price_bps(origin_id, gid)
			var tie := RealmRng.draw_int_range(world_seed, cid, RealmRng.STREAM_ECO_CARAVAN, 20 + ci, 0, 0, 400)
			scored.append({"gid": gid, "score": spread + tie})
		scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if int(a["score"]) != int(b["score"]):
				return int(a["score"]) > int(b["score"])
			return String(a["gid"]) < String(b["gid"])
		)
		var slot_cnt := mini(int(spec["cargo_slots"]), scored.size())
		for i in slot_cnt:
			chosen_goods.append(String(scored[i]["gid"]))

	var cargo: Array[Dictionary] = []
	var total_val_cp := 0
	var orig_stk: Dictionary = orig["stock"]
	for i in chosen_goods.size():
		var gid: String = chosen_goods[i]
		var gspec: Dictionary = COMMODITY_SPECS[gid]
		var avail := int(orig_stk.get(gid, 10))
		var want := 6 + RealmRng.draw_int_range(world_seed, cid, RealmRng.STREAM_ECO_CARAVAN, 40 + i, 0, 0, 8)
		var qty := clampi(want, 3, maxi(3, avail / 2))
		orig_stk[gid] = maxi(0, avail - qty)
		var unit_cp := get_good_price_cp(origin_id, gid)
		var line_cp := qty * unit_cp
		total_val_cp += line_cp
		cargo.append({
			"good_id": gid,
			"good_name": String(gspec["label"]),
			"poi_token": String(gspec["poi_token"]),
			"chest_id": String(gspec["chest_id"]),
			"max_bury_milli": int(gspec["max_bury_milli"]),
			"qty": qty,
			"unit_cp": unit_cp,
			"line_value_cp": line_cp,
		})

	var house_idx := RealmRng.draw_int_range(world_seed, cid, RealmRng.STREAM_GEN_NAME, 1, 0, 0, MERCHANT_HOUSES.size() - 1)
	var first_edge_key: String = String((route["edges"] as Array)[0])
	var first_edge: Dictionary = road_edges[first_edge_key]
	var nodes: Array = route["nodes"]
	var next_s: Dictionary = settlements[int(nodes[1])]
	var facing := _quantize_step_facing(int(next_s["x_m"]) - int(orig["x_m"]), int(next_s["z_m"]) - int(orig["z_m"]))
	var escort_str := base_escort_override if base_escort_override >= 0 else int(spec["base_escort"])
	var fee_cp := int(spec["escort_fee_cp"]) + (total_val_cp / 12)

	var party := {
		"caravan_id": cid,
		"base_assembly": assembly_kind,
		"active_assembly": assembly_kind,
		"merchant_house": MERCHANT_HOUSES[house_idx],
		"faction_id": int(orig["owner_faction"]),
		"origin_id": origin_id,
		"origin_name": String(orig["name"]),
		"destination_id": dest_id,
		"destination_name": String(dest["name"]),
		"route_nodes": nodes.duplicate(),
		"route_edges": (route["edges"] as Array).duplicate(),
		"edge_index": 0,
		"segment_progress_m": 0,
		"segment_length_m": int(first_edge["distance_m"]),
		"total_distance_m": int(route["total_distance_m"]),
		"traveled_m": 0,
		"world_pos_m": [int(orig["x_m"]), int(orig["z_m"])],
		"facing": [facing.x, 0, facing.z],
		"speed_m_per_tick": int(spec["speed_m_per_tick"]),
		"status": "in_transit",
		"halted_reason": "",
		"repair_delay_ticks": 0,
		"blocked_by_toll": false,
		"toll_due_cp": 0,
		"toll_paid_edges": {},
		"encounter_rolled_edges": {},
		"pending_encounter": {},
		"escort_strength": escort_str,
		"escort_slot": -1,
		"escort_fee_cp": fee_cp,
		"escort_escrow_cp": 0,
		"escort_paid": false,
		"ambushes_repelled": 0,
		"cargo": cargo,
		"cargo_value_cp": total_val_cp,
		"dispatched_tick": current_tick,
		"resolved_tick": 0,
		"loss_cause": "",
	}
	caravans[cid] = party
	return {"ok": true, "caravan_id": cid, "caravan": party.duplicate(true)}


static func _quantize_step_facing(dx: int, dz: int) -> Vector3i:
	if absi(dx) >= absi(dz):
		return Vector3i(1 if dx >= 0 else -1, 0, 0)
	return Vector3i(0, 0, 1 if dz >= 0 else -1)


func get_caravan(caravan_id: int) -> Dictionary:
	if not caravans.has(caravan_id):
		return {}
	return (caravans[caravan_id] as Dictionary).duplicate(true)


func list_caravans() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cid: int in _sorted_int_keys(caravans):
		out.append((caravans[cid] as Dictionary).duplicate(true))
	return out


## Advances all active physical caravan parties deterministically by `ticks` integer ticks!
func step_ticks(ticks: int, chronicle: Object = null) -> Dictionary:
	if ticks < 1 or ticks > 10000:
		return {"ok": false, "error": "ticks_out_of_range"}
	var deliveries := 0
	var losses := 0
	var encounters_triggered := 0

	for _t in ticks:
		current_tick += 1
		for cid: int in _sorted_int_keys(caravans):
			var p: Dictionary = caravans[cid]
			var st := String(p["status"])
			if st == "delivered" or st == "destroyed" or st == "looted":
				continue
			var res := _step_single_caravan(p, chronicle)
			if bool(res.get("delivered", false)):
				deliveries += 1
			if bool(res.get("lost", false)):
				losses += 1
			if bool(res.get("encounter", false)):
				encounters_triggered += 1

	return {
		"ok": true,
		"current_tick": current_tick,
		"deliveries": deliveries,
		"losses": losses,
		"encounters_triggered": encounters_triggered,
	}


func _step_single_caravan(p: Dictionary, chronicle: Object) -> Dictionary:
	var cid := int(p["caravan_id"])
	var edges: Array = p["route_edges"]
	var nodes: Array = p["route_nodes"]
	var eidx := int(p["edge_index"])
	if eidx >= edges.size():
		_complete_delivery(p, chronicle)
		return {"delivered": true}

	var ek := String(edges[eidx])
	var edge: Dictionary = road_edges[ek]
	var weather := String(edge["weather"])
	var wsev := int(edge["weather_severity"])

	# 1. Weather severity check -> `storm_camp_halt` forces roadside_camp_laager!
	if weather == "storm" or wsev >= 75:
		var newly_camped := String(p["status"]) != "camped"
		p["status"] = "camped"
		p["active_assembly"] = "roadside_camp_laager"
		p["halted_reason"] = "storm_camp_halt"
		if newly_camped:
			var enc := {
				"kind": "storm_camp_halt",
				"caravan_id": cid,
				"edge_key": ek,
				"tick": current_tick,
				"weather": weather,
				"weather_severity": wsev,
				"outcome": "laager_circled_for_storm",
				"summary": "%s circled wagons into a roadside camp laager against the storm." % String(p["merchant_house"]),
			}
			p["pending_encounter"] = enc
			encounter_log.append(enc)
			return {"encounter": true}
		return {}

	# Resume cleanly once storm passes!
	if String(p["status"]) == "camped" and String(p["halted_reason"]) == "storm_camp_halt":
		p["status"] = "in_transit"
		p["active_assembly"] = String(p["base_assembly"])
		p["halted_reason"] = ""
		p["pending_encounter"] = {}

	# 2. Repair delay countdown (broken axle)
	if int(p["repair_delay_ticks"]) > 0:
		p["repair_delay_ticks"] = int(p["repair_delay_ticks"]) - 1
		if int(p["repair_delay_ticks"]) == 0:
			p["status"] = "in_transit"
			p["halted_reason"] = ""
			p["pending_encounter"] = {}
		return {}

	# 3. Blocked at unpaid toll checkpoint or active unresolved player ambush!
	if bool(p["blocked_by_toll"]):
		p["status"] = "encounter_pending"
		p["halted_reason"] = "toll_house_checkpoint"
		return {}

	var pend: Dictionary = p["pending_encounter"]
	if String(p["status"]) == "encounter_pending" and not pend.is_empty():
		# Wait for player escort to resolve bandit ambush (or resolve automatically if unescorted)
		if String(pend.get("kind", "")) == "bandit_ambush" and int(p["escort_slot"]) >= 0:
			return {}

	# 4. Advance integer distance along current road segment
	var speed := int(p["speed_m_per_tick"])
	if wsev >= 45:
		speed = maxi(20, (speed * 75) / 100)
	var seg_len := int(edge["distance_m"])
	var prev_prog := int(p["segment_progress_m"])
	var next_prog := mini(seg_len, prev_prog + speed)
	p["segment_progress_m"] = next_prog
	p["traveled_m"] = int(p["traveled_m"]) + (next_prog - prev_prog)
	_update_world_position(p, int(nodes[eidx]), int(nodes[eidx + 1]), next_prog, seg_len)

	# 5. Mid-segment deterministic encounter trigger (once per road segment when crossing 40% mark!)
	var rolled: Dictionary = p["encounter_rolled_edges"]
	if not rolled.has(ek) and next_prog * 10 >= seg_len * 4:
		rolled[ek] = true
		var enc_res := _roll_and_trigger_road_encounter(p, edge, chronicle)
		if bool(enc_res.get("triggered", false)):
			return {"encounter": true, "lost": bool(enc_res.get("lost", false))}

	# 6. Segment transition or destination arrival
	if next_prog >= seg_len:
		edge["traffic_count"] = int(edge["traffic_count"]) + 1
		eidx += 1
		p["edge_index"] = eidx
		p["segment_progress_m"] = 0
		if eidx >= edges.size():
			_complete_delivery(p, chronicle)
			return {"delivered": true}
		var next_edge: Dictionary = road_edges[String(edges[eidx])]
		p["segment_length_m"] = int(next_edge["distance_m"])
		_update_world_position(p, int(nodes[eidx]), int(nodes[eidx + 1]), 0, int(next_edge["distance_m"]))

	return {}


func _update_world_position(p: Dictionary, from_sid: int, to_sid: int, prog_m: int, seg_len_m: int) -> void:
	var sf: Dictionary = settlements[from_sid]
	var st: Dictionary = settlements[to_sid]
	var denom := maxi(1, seg_len_m)
	var x := int(sf["x_m"]) + ((int(st["x_m"]) - int(sf["x_m"])) * prog_m) / denom
	var z := int(sf["z_m"]) + ((int(st["z_m"]) - int(sf["z_m"])) * prog_m) / denom
	var fac := _quantize_step_facing(int(st["x_m"]) - int(sf["x_m"]), int(st["z_m"]) - int(sf["z_m"]))
	p["world_pos_m"] = [x, z]
	p["facing"] = [fac.x, 0, fac.z]


func _roll_and_trigger_road_encounter(p: Dictionary, edge: Dictionary, chronicle: Object) -> Dictionary:
	var cid := int(p["caravan_id"])
	var ek := String(edge["edge_key"])
	var safety := int(edge["patrol_safety"])
	var wsev := int(edge["weather_severity"])
	var forced := String(edge.get("forced_encounter", ""))
	var kind := forced

	if kind.is_empty():
		var toll_paid: Dictionary = p["toll_paid_edges"]
		if bool(edge["has_toll_house"]) and not toll_paid.has(ek):
			kind = "toll_house_checkpoint"
		else:
			var roll := RealmRng.draw_int_range(world_seed, cid ^ RealmRng.hash_string(ek), RealmRng.STREAM_TRV_ENCOUNTER, current_tick, 0, 0, 99)
			var ambush_thr := clampi(72 - (safety * 6) / 10, 12, 65)
			if roll < ambush_thr:
				kind = "bandit_ambush"
			elif roll < ambush_thr + 14 + (wsev / 10):
				kind = "broken_axle_repair"
			elif roll < ambush_thr + 30:
				kind = "rival_merchant_parley"
			else:
				return {"triggered": false}

	match kind:
		"toll_house_checkpoint":
			var toll_paid: Dictionary = p["toll_paid_edges"]
			if toll_paid.has(ek):
				return {"triggered": false}
			var fee := int(edge["toll_cp"])
			p["status"] = "encounter_pending"
			p["halted_reason"] = "toll_house_checkpoint"
			p["blocked_by_toll"] = true
			p["toll_due_cp"] = fee
			var enc := {
				"kind": "toll_house_checkpoint",
				"caravan_id": cid,
				"edge_key": ek,
				"tick": current_tick,
				"toll_cp": fee,
				"outcome": "awaiting_toll_payment",
				"summary": "Road toll-house demands %dcp passage fee before raising the pike-bar." % fee,
			}
			p["pending_encounter"] = enc
			encounter_log.append(enc)
			return {"triggered": true}

		"bandit_ambush":
			var cargo_tier := clampi(int(p["cargo_value_cp"]) / 180, 2, 16)
			var bandit_str := clampi(24 - (safety / 6) + cargo_tier, 10, 42)
			# If a player escort is contracted, pause for authoritative `caravan_defend_ambush` command!
			if int(p["escort_slot"]) >= 0:
				p["status"] = "encounter_pending"
				p["halted_reason"] = "bandit_ambush"
				var enc := {
					"kind": "bandit_ambush",
					"caravan_id": cid,
					"edge_key": ek,
					"tick": current_tick,
					"bandit_strength": bandit_str,
					"escort_strength": int(p["escort_strength"]),
					"outcome": "awaiting_escort_defense",
					"summary": "Highwaymen (strength %d) ambushed %s — escort intervention needed!" % [bandit_str, String(p["merchant_house"])],
				}
				p["pending_encounter"] = enc
				encounter_log.append(enc)
				return {"triggered": true}
			# Unescorted NPC resolution against escort_strength!
			if int(p["escort_strength"]) >= bandit_str:
				p["ambushes_repelled"] = int(p["ambushes_repelled"]) + 1
				var enc := {
					"kind": "bandit_ambush",
					"caravan_id": cid,
					"edge_key": ek,
					"tick": current_tick,
					"bandit_strength": bandit_str,
					"escort_strength": int(p["escort_strength"]),
					"outcome": "guards_repelled_bandits",
					"summary": "Caravan outriders drove off roadside brigands without losing cargo.",
				}
				encounter_log.append(enc)
				return {"triggered": true}
			# Undefended caravan overwhelmed -> destroyed & looted!
			var loss_rec := _record_caravan_loss(p, "bandit_ambush", -1, chronicle)
			var enc_lost := {
				"kind": "bandit_ambush",
				"caravan_id": cid,
				"edge_key": ek,
				"tick": current_tick,
				"bandit_strength": bandit_str,
				"escort_strength": int(p["escort_strength"]),
				"outcome": "caravan_overwhelmed",
				"poi_instance_id": int(loss_rec["poi_instance_id"]),
				"summary": "%s overwhelmed by highwaymen along road %s; cargo lost!" % [String(p["merchant_house"]), ek],
			}
			encounter_log.append(enc_lost)
			return {"triggered": true, "lost": true}

		"broken_axle_repair":
			var has_spare := _caravan_has_good(p, "timber") or _caravan_has_good(p, "tools")
			var delay := 1 if has_spare else 3
			p["repair_delay_ticks"] = delay
			p["status"] = "camped"
			p["halted_reason"] = "broken_axle_repair"
			var enc := {
				"kind": "broken_axle_repair",
				"caravan_id": cid,
				"edge_key": ek,
				"tick": current_tick,
				"delay_ticks": delay,
				"has_spare_parts": has_spare,
				"outcome": "quick_field_splice" if has_spare else "wheelwright_halt",
				"summary": "Cracked rear axle halted wagons for %d tick(s) (%s)." % [delay, "timber/tools on board" if has_spare else "field repair"],
			}
			p["pending_encounter"] = enc
			encounter_log.append(enc)
			return {"triggered": true}

		"rival_merchant_parley":
			var dest_id := int(p["destination_id"])
			var dest_name := String(p["destination_name"])
			var enc := {
				"kind": "rival_merchant_parley",
				"caravan_id": cid,
				"edge_key": ek,
				"tick": current_tick,
				"outcome": "exchanged_market_rates",
				"summary": "Parleyed with a rival factor bound from %s; traded price rumours & en-route barter offers." % dest_name,
			}
			encounter_log.append(enc)
			_surface_notice_all_slots("PriceShock", dest_id, 0.45,
				"Road parley rumour: %s market rates reported along the highway." % dest_name, false)
			return {"triggered": true}

		"storm_camp_halt":
			p["status"] = "camped"
			p["active_assembly"] = "roadside_camp_laager"
			p["halted_reason"] = "storm_camp_halt"
			var enc := {
				"kind": "storm_camp_halt",
				"caravan_id": cid,
				"edge_key": ek,
				"tick": current_tick,
				"outcome": "laager_circled_for_storm",
				"summary": "Squall forced %s into a defensive roadside camp laager." % String(p["merchant_house"]),
			}
			p["pending_encounter"] = enc
			encounter_log.append(enc)
			return {"triggered": true}

	return {"triggered": false}


func _caravan_has_good(p: Dictionary, good_id: String) -> bool:
	for row: Dictionary in (p["cargo"] as Array):
		if String(row["good_id"]) == good_id and int(row["qty"]) > 0:
			return true
	return false


# ===================================================================== Economy Coupling: Delivery vs Loss

func _complete_delivery(p: Dictionary, chronicle: Object) -> void:
	var cid := int(p["caravan_id"])
	var orig_id := int(p["origin_id"])
	var dest_id := int(p["destination_id"])
	var orig: Dictionary = settlements[orig_id]
	var dest: Dictionary = settlements[dest_id]
	var dest_stk: Dictionary = dest["stock"]
	var dest_bps: Dictionary = dest["price_bps"]

	var gross_sale_cp := 0
	var delivered_goods: Array[String] = []
	for row: Dictionary in (p["cargo"] as Array):
		var gid := String(row["good_id"])
		var qty := int(row["qty"])
		if qty <= 0:
			continue
		var sale_unit := unit_price_cp_from_bps(gid, int(dest_bps[gid]))
		gross_sale_cp += qty * sale_unit
		dest_stk[gid] = int(dest_stk[gid]) + qty
		# Real supply delivery eases destination scarcity / lowers price band!
		var drop_bps := clampi(750 + qty * 90, 900, 2600)
		dest_bps[gid] = clampi(int(dest_bps[gid]) - drop_bps, MIN_PRICE_BPS, MAX_PRICE_BPS)
		delivered_goods.append(gid)

	var profit_cp := maxi(40, gross_sale_cp - int(p["cargo_value_cp"]) + 95)
	orig["merchant_wealth_cp"] = int(orig["merchant_wealth_cp"]) + profit_cp
	dest["deliveries_received"] = int(dest["deliveries_received"]) + 1

	p["status"] = "delivered"
	p["active_assembly"] = String(p["base_assembly"])
	p["halted_reason"] = ""
	p["pending_encounter"] = {}
	p["resolved_tick"] = current_tick
	var dest_x := int(dest["x_m"])
	var dest_z := int(dest["z_m"])
	p["world_pos_m"] = [dest_x, dest_z]

	# Pay contracted escort slot strictly (ZERO leak to other slots!)
	var eslot := int(p["escort_slot"])
	if eslot >= 0 and slots.has(eslot) and not bool(p["escort_paid"]):
		var payout := int(p["escort_escrow_cp"]) + int(p["ambushes_repelled"]) * 45
		var s: Dictionary = slots[eslot]
		s["coin_cp"] = int(s["coin_cp"]) + payout
		s["escort_payouts_cp"] = int(s["escort_payouts_cp"]) + payout
		s["completed_escorts"] = int(s["completed_escorts"]) + 1
		(s["active_escort_ids"] as Array).erase(cid)
		var fid_k := str(int(p["faction_id"]))
		var smap: Dictionary = s["faction_standing"]
		smap[fid_k] = clampi(int(smap.get(fid_k, 0)) + 12 + int(p["ambushes_repelled"]) * 6, -100, 100)
		p["escort_paid"] = true

		var deed := _emit_deed(eslot, "Escort", cid, dest_id, int(p["faction_id"]), payout, [], false, chronicle)
		if notice_feed != null and notice_feed.has_slot(eslot):
			notice_feed.push_event(eslot, "CaravanRecovered", _make_notice_ctx(
				eslot, dest_id, 0.72,
				"Escorted %s safely into %s (+%dcp payout; local prices eased)." % [String(p["merchant_house"]), String(dest["name"]), payout],
				true
			))
			notice_feed.push_deed(eslot, "Escort", _make_notice_ctx(
				eslot, dest_id, 0.65,
				"Wagons of %s arrived whole under your escort." % String(p["merchant_house"]),
				true
			))
		var _keep := deed


## Records a destroyed or looted caravan: spikes destination prices, writes a `PoiRegistry`-schema
## `sand_swallowed_caravan` caravan-loss cargo manifest, and surfaces `NoticeFeed` trade-disruption rumours!
func _record_caravan_loss(p: Dictionary, cause: String, raider_slot: int, chronicle: Object) -> Dictionary:
	var cid := int(p["caravan_id"])
	var orig_id := int(p["origin_id"])
	var dest_id := int(p["destination_id"])
	var dest: Dictionary = settlements[dest_id]
	var dest_bps: Dictionary = dest["price_bps"]

	p["status"] = "looted" if raider_slot >= 0 else "destroyed"
	p["halted_reason"] = cause
	p["loss_cause"] = cause
	p["pending_encounter"] = {}
	p["blocked_by_toll"] = false
	p["resolved_tick"] = current_tick
	dest["caravans_lost_inbound"] = int(dest["caravans_lost_inbound"]) + 1

	# Cancel active escort tracking if any
	var eslot := int(p["escort_slot"])
	if eslot >= 0 and slots.has(eslot):
		((slots[eslot] as Dictionary)["active_escort_ids"] as Array).erase(cid)

	# Genuine destination scarcity price spike across every carried commodity!
	var spiked_labels: Array[String] = []
	var poi_cargo_rows: Array[Dictionary] = []
	var total_cp := 0
	for row: Dictionary in (p["cargo"] as Array):
		var gid := String(row["good_id"])
		var qty := int(row["qty"])
		if qty <= 0:
			continue
		var spike_bps := clampi(2600 + qty * 160, 2800, 4800)
		dest_bps[gid] = clampi(int(dest_bps[gid]) + spike_bps, MIN_PRICE_BPS, MAX_PRICE_BPS)
		spiked_labels.append(gid)
		var unit_cp := int(row["unit_cp"])
		var line_cp := qty * unit_cp
		total_cp += line_cp
		# Directly matches PoiRegistry.resolve_caravan_loss_manifest cargo_rows schema!
		poi_cargo_rows.append({
			"good_token": String(row["poi_token"]),
			"good_name": String(row["good_name"]),
			"qty": qty,
			"unit_value_cp": unit_cp,
			"line_value_cp": line_cp,
			"chest_id": String(row["chest_id"]),
			"max_bury_depth": float(int(row["max_bury_milli"])) / 1000.0,
			"uncovered": true,
		})

	var poi_id := _alloc_poi_loss_id(cid)
	var loss_manifest := {
		"ok": true,
		"caravan_id": cid,
		"poi_instance_id": poi_id,
		"origin_settlement_id": orig_id,
		"origin_settlement_name": String(p["origin_name"]),
		"destination_settlement_id": dest_id,
		"destination_settlement_name": String(p["destination_name"]),
		"lost_tick": current_tick,
		"cause": cause,
		"raider_slot": raider_slot,
		"dune_bury_depth": 0.0,
		"reachable_chest_ids": ["chest_lead_wagon", "chest_spice_crate", "chest_guild_strongbox"],
		"cargo_rows": poi_cargo_rows,
		"total_value_cp": total_cp,
		"reachable_value_cp": total_cp,
		"chronicle_bound": chronicle_bound or (chronicle != null),
		"active_caravans_seen": chronicle_active_caravans_seen,
		"events_scanned": encounter_log.size(),
		"world_pos_m": (p["world_pos_m"] as Array).duplicate(),
	}
	caravan_loss_records.append(loss_manifest)

	# Surface trade-disruption rumours (`CaravanLost`, `PriceShock`, `caravan_missing`) via NoticeFeed!
	var goods_txt := ", ".join(spiked_labels)
	var lost_msg := "%s caravan bound for %s was lost (%s): %s prices spiked!" % [
		String(p["merchant_house"]), String(dest["name"]), cause.replace("_", " "), goods_txt
	]
	_surface_notice_all_slots("CaravanLost", dest_id, 0.86, lost_msg, raider_slot >= 0)
	_surface_notice_all_slots("PriceShock", dest_id, 0.80,
		"Shortage in %s after lost caravan: %s surged on the price board." % [String(dest["name"]), goods_txt],
		raider_slot >= 0)
	if notice_feed != null:
		for sl: int in notice_feed.slot_ids():
			notice_feed.push_situation(sl, "caravan_missing", "crisis",
				_make_notice_ctx(sl, dest_id, 0.88, lost_msg, raider_slot == sl, true))

	return loss_manifest


# ===================================================================== Slot-Scoped CommandOps (Multiplayer Isolated)

## Unified CommandOps entry point validating registered op & arguments before mutating simulation state.
func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary,
	ledger: ItemLedger = null,
	chronicle: Object = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var cid := int(args.get("caravan_id", 0))
	match op:
		&"caravan_accept_escort":
			return accept_escort(player_slot, cid, int(args.get("added_strength", 18)))
		&"caravan_defend_ambush":
			return defend_ambush(player_slot, cid, int(args.get("defense_bonus", 16)), chronicle)
		&"caravan_pay_toll":
			return pay_toll(player_slot, cid)
		&"caravan_raid_cargo":
			return raid_cargo(player_slot, cid, ledger, chronicle)
		&"caravan_trade_enroute":
			return trade_enroute(player_slot, cid, String(args.get("good_id", "")), int(args.get("qty", 0)), ledger)
		_:
			return {"ok": false, "error": "unsupported_caravan_op"}


## 1. `caravan_accept_escort` — Locks escort contract strictly to `player_slot`, boosting escort strength & escrow.
func accept_escort(player_slot: int, caravan_id: int, added_strength: int = 18) -> Dictionary:
	var chk := CommandOps.check_args(&"caravan_accept_escort", {"caravan_id": caravan_id})
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not caravans.has(caravan_id):
		return {"ok": false, "error": "unknown_caravan_id"}
	var p: Dictionary = caravans[caravan_id]
	var st := String(p["status"])
	if st == "delivered" or st == "destroyed" or st == "looted":
		return {"ok": false, "error": "caravan_not_active"}
	if int(p["escort_slot"]) != -1:
		return {"ok": false, "error": "caravan_already_escorted", "escort_slot": int(p["escort_slot"])}

	var boost := clampi(added_strength, 4, 40)
	p["escort_slot"] = player_slot
	p["escort_strength"] = int(p["escort_strength"]) + boost
	p["escort_escrow_cp"] = int(p["escort_fee_cp"])
	p["escort_paid"] = false

	var sl: Dictionary = slots[player_slot]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	(sl["active_escort_ids"] as Array).append(caravan_id)
	command_history.append({
		"op": "caravan_accept_escort",
		"player_slot": player_slot,
		"caravan_id": caravan_id,
		"escrow_cp": int(p["escort_escrow_cp"]),
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"caravan_id": caravan_id,
		"escort_strength": int(p["escort_strength"]),
		"escrow_cp": int(p["escort_escrow_cp"]),
	}


## Negative-control safe explicit escort payout collector (strictly verifies contracted slot!).
func claim_escort_payout(player_slot: int, caravan_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not caravans.has(caravan_id):
		return {"ok": false, "error": "unknown_caravan_id"}
	var p: Dictionary = caravans[caravan_id]
	if int(p["escort_slot"]) != player_slot:
		return {"ok": false, "error": "not_contracted_escort", "escort_slot": int(p["escort_slot"])}
	if String(p["status"]) != "delivered":
		return {"ok": false, "error": "caravan_not_delivered"}
	if bool(p["escort_paid"]):
		return {"ok": false, "error": "escort_payout_already_collected"}
	var payout := int(p["escort_escrow_cp"]) + int(p["ambushes_repelled"]) * 45
	var s: Dictionary = slots[player_slot]
	s["coin_cp"] = int(s["coin_cp"]) + payout
	s["escort_payouts_cp"] = int(s["escort_payouts_cp"]) + payout
	p["escort_paid"] = true
	return {"ok": true, "player_slot": player_slot, "caravan_id": caravan_id, "payout_cp": payout}


## 2. `caravan_defend_ambush` — Escort defends a caravan during an active `bandit_ambush`.
func defend_ambush(player_slot: int, caravan_id: int, defense_bonus: int = 16, chronicle: Object = null) -> Dictionary:
	var chk := CommandOps.check_args(&"caravan_defend_ambush", {"caravan_id": caravan_id})
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not caravans.has(caravan_id):
		return {"ok": false, "error": "unknown_caravan_id"}
	var p: Dictionary = caravans[caravan_id]
	var pend: Dictionary = p["pending_encounter"]
	if String(p["status"]) != "encounter_pending" or String(pend.get("kind", "")) != "bandit_ambush":
		return {"ok": false, "error": "no_active_bandit_ambush"}
	if int(p["escort_slot"]) >= 0 and int(p["escort_slot"]) != player_slot:
		return {"ok": false, "error": "not_contracted_escort"}

	var bandit_str := int(pend.get("bandit_strength", 18))
	var total_def := int(p["escort_strength"]) + clampi(defense_bonus, 0, 40)
	var sl: Dictionary = slots[player_slot]
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var won := total_def >= bandit_str
	var spoils_cp := 0
	if won:
		spoils_cp = 24 + bandit_str
		sl["coin_cp"] = int(sl["coin_cp"]) + spoils_cp
		var fid_k := str(int(p["faction_id"]))
		var smap: Dictionary = sl["faction_standing"]
		smap[fid_k] = clampi(int(smap.get(fid_k, 0)) + 8, -100, 100)
		p["ambushes_repelled"] = int(p["ambushes_repelled"]) + 1
		p["status"] = "in_transit"
		p["halted_reason"] = ""
		p["pending_encounter"] = {}
		_emit_deed(player_slot, "Rescue", caravan_id, int(p["destination_id"]), int(p["faction_id"]), spoils_cp, [], false, chronicle)
		if notice_feed != null and notice_feed.has_slot(player_slot):
			notice_feed.push_deed(player_slot, "Rescue", _make_notice_ctx(
				player_slot, int(p["destination_id"]), 0.78,
				"Routed highwaymen ambushing %s (+%dcp spoils; cargo saved)." % [String(p["merchant_house"]), spoils_cp],
				true, true
			))
	else:
		_record_caravan_loss(p, "bandit_ambush", -1, chronicle)

	command_history.append({
		"op": "caravan_defend_ambush",
		"player_slot": player_slot,
		"caravan_id": caravan_id,
		"won": won,
		"spoils_cp": spoils_cp,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"caravan_id": caravan_id,
		"won": won,
		"total_defense": total_def,
		"bandit_strength": bandit_str,
		"spoils_cp": spoils_cp,
		"caravan_status": String(p["status"]),
	}


## 3. `caravan_pay_toll` — Pays an active road `toll_house_checkpoint` fee, unblocking caravan passage.
func pay_toll(player_slot: int, caravan_id: int) -> Dictionary:
	var chk := CommandOps.check_args(&"caravan_pay_toll", {"caravan_id": caravan_id})
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not caravans.has(caravan_id):
		return {"ok": false, "error": "unknown_caravan_id"}
	var p: Dictionary = caravans[caravan_id]
	if not bool(p["blocked_by_toll"]):
		return {"ok": false, "error": "no_unpaid_toll_checkpoint"}
	var fee := int(p["toll_due_cp"])
	var sl: Dictionary = slots[player_slot]
	if int(sl["coin_cp"]) < fee:
		return {"ok": false, "error": "insufficient_coin_for_toll"}

	var edges: Array = p["route_edges"]
	var ek := String(edges[int(p["edge_index"])])
	sl["coin_cp"] = int(sl["coin_cp"]) - fee
	sl["tolls_paid_cp"] = int(sl["tolls_paid_cp"]) + fee
	sl["command_seq"] = int(sl["command_seq"]) + 1
	(p["toll_paid_edges"] as Dictionary)[ek] = true
	p["blocked_by_toll"] = false
	p["toll_due_cp"] = 0
	p["status"] = "in_transit"
	p["halted_reason"] = ""
	p["pending_encounter"] = {}

	command_history.append({
		"op": "caravan_pay_toll",
		"player_slot": player_slot,
		"caravan_id": caravan_id,
		"edge_key": ek,
		"toll_cp": fee,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"caravan_id": caravan_id,
		"edge_key": ek,
		"toll_paid_cp": fee,
		"remaining_coin_cp": int(sl["coin_cp"]),
	}


## 4. `caravan_raid_cargo` — Highway robbery: loots physical cargo into canonical `ItemLedger`,
## emits unlawful `Deed` & witness bounty onto raider slot ONLY, triggers destination price spike & rumour!
func raid_cargo(
	player_slot: int,
	caravan_id: int,
	ledger: ItemLedger = null,
	chronicle: Object = null
) -> Dictionary:
	var chk := CommandOps.check_args(&"caravan_raid_cargo", {"caravan_id": caravan_id})
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not caravans.has(caravan_id):
		return {"ok": false, "error": "unknown_caravan_id"}
	var p: Dictionary = caravans[caravan_id]
	var st := String(p["status"])
	if st == "delivered" or st == "destroyed" or st == "looted":
		return {"ok": false, "error": "caravan_not_raidable", "status": st}

	var sl: Dictionary = slots[player_slot]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	sl["raids_committed"] = int(sl["raids_committed"]) + 1

	# Mint looted physical commodities & a promoted `$i64` guild strongbox into canonical ItemLedger!
	var looted_rows: Array[Dictionary] = []
	var loot_coin_cp := 0
	var minted_item_id := 0
	var ledger_bound := ledger != null and ledger.is_slot_active(player_slot)

	for row: Dictionary in (p["cargo"] as Array):
		var gid := String(row["good_id"])
		var qty := int(row["qty"])
		if qty <= 0:
			continue
		var take_qty := maxi(1, (qty * 2) / 3)
		loot_coin_cp += (take_qty * int(row["unit_cp"])) / 3
		looted_rows.append({"good_id": gid, "qty": take_qty, "unit_cp": int(row["unit_cp"])})
		if ledger_bound:
			var ldst: Dictionary = ledger.slot_state(player_slot)
			var comms: Dictionary = ldst["commodities"]
			var skey := "caravan_%s|dry|common" % gid
			var gspec: Dictionary = COMMODITY_SPECS[gid]
			var unit_kg := float(int(gspec["unit_decikg"])) / 10.0
			if comms.has(skey):
				(comms[skey] as Dictionary)["count"] = int((comms[skey] as Dictionary)["count"]) + take_qty
			else:
				comms[skey] = {
					"id": "caravan_" + gid,
					"count": take_qty,
					"freshness_state": "dry",
					"quality_band": "common",
					"unit_kg": unit_kg,
				}

	if ledger_bound:
		var ldst: Dictionary = ledger.slot_state(player_slot)
		var person_id := int(ldst.get("person_id", int(sl["person_id"])))
		var pname := String(ldst.get("name", String(sl["name"])))
		minted_item_id = ledger._alloc_item_id(player_slot)
		var trophy_def := {
			"loot_id": "caravan_guild_strongbox",
			"display_name": "%s Seal & Strongbox" % String(p["merchant_house"]),
			"doc": "Seized in a highway raid on the road between %s and %s." % [String(p["origin_name"]), String(p["destination_name"])],
			"tags": ["caravan_loot", "stolen", "strongbox"],
			"uses": ["trade", "fence"],
			"value": float(maxi(12, loot_coin_cp / 10)),
			"weight_kg": 1.8,
			"volume_l": 2.4,
		}
		var item := ItemModel.create_loot_unique(minted_item_id, "caravan_guild_strongbox", trophy_def, {
			"world_seed": world_seed,
			"origin_settlement": String(p["origin_name"]),
			"display_name": String(trophy_def["display_name"]),
			"weight_kg": 1.8,
			"volume_l": 2.4,
			"year": maxi(1, ledger.current_year),
			"tick": maxi(current_tick, ledger.current_tick),
			"owner_of_record": person_id,
			"holder_id": person_id,
			"looter_name": pname,
			"found_place": "Highway Raid (%s -> %s)" % [String(p["origin_name"]), String(p["destination_name"])],
		})
		item.promote("highway_caravan_raid", maxi(current_tick, ledger.current_tick), ledger.current_year, person_id, pname, String(p["origin_name"]))
		(ldst["items"] as Dictionary)[minted_item_id] = item
		ldst["coin"] = int(ldst["coin"]) + loot_coin_cp
		ledger._track_promotion(ldst, minted_item_id)
		ledger._recompute_encumbrance(ldst)

	sl["coin_cp"] = int(sl["coin_cp"]) + loot_coin_cp

	# Witness bounty & faction standing penalty strictly on raider slot!
	var fid := int(p["faction_id"])
	var fid_k := str(fid)
	var bounty_cp := 95 + (int(p["cargo_value_cp"]) / 6)
	var bmap: Dictionary = sl["bounty_by_faction"]
	bmap[fid_k] = int(bmap.get(fid_k, 0)) + bounty_cp
	var smap: Dictionary = sl["faction_standing"]
	smap[fid_k] = clampi(int(smap.get(fid_k, 0)) - 28, -100, 100)

	# Emit unlawful Deed (Theft + Assault) with caravan drover witness!
	var witness_id := (1 << 56) | (caravan_id & 0x00FFFFFF)
	var deed_theft := _emit_deed(player_slot, "Theft", caravan_id, int(p["destination_id"]), fid, bounty_cp, [witness_id], true, chronicle)
	var deed_assault := _emit_deed(player_slot, "Assault", caravan_id, int(p["destination_id"]), fid, bounty_cp, [witness_id], true, chronicle)

	# Trigger destination price spike + PoiRegistry loss record + NoticeFeed trade rumours!
	var loss_manifest := _record_caravan_loss(p, "highway_caravan_raid", player_slot, chronicle)

	if notice_feed != null and notice_feed.has_slot(player_slot):
		var dest_id := int(p["destination_id"])
		notice_feed.push_deed(player_slot, "Theft", _make_notice_ctx(
			player_slot, dest_id, 0.90,
			"Witnessed highway raid on %s! %dcp bounty posted by faction %d." % [String(p["merchant_house"]), bounty_cp, fid],
			true, true
		))
		notice_feed.push_event(player_slot, "BountyPosted", _make_notice_ctx(
			player_slot, dest_id, 0.85,
			"Wanted poster posted at %s: %dcp bounty for caravan robbery." % [String(p["destination_name"]), bounty_cp],
			true, true
		))

	command_history.append({
		"op": "caravan_raid_cargo",
		"player_slot": player_slot,
		"caravan_id": caravan_id,
		"loot_coin_cp": loot_coin_cp,
		"bounty_cp": bounty_cp,
		"minted_item_id": minted_item_id,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"caravan_id": caravan_id,
		"looted_rows": looted_rows,
		"loot_coin_cp": loot_coin_cp,
		"minted_item_id": minted_item_id,
		"bounty_cp": bounty_cp,
		"deeds": [deed_theft, deed_assault],
		"loss_manifest": loss_manifest,
	}


## 5. `caravan_trade_enroute` — Buys cargo directly from an active physical caravan along the highway!
func trade_enroute(
	player_slot: int,
	caravan_id: int,
	good_id: String,
	qty: int,
	ledger: ItemLedger = null
) -> Dictionary:
	var chk := CommandOps.check_args(&"caravan_trade_enroute", {"caravan_id": caravan_id, "good_id": good_id, "qty": qty})
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not caravans.has(caravan_id):
		return {"ok": false, "error": "unknown_caravan_id"}
	if qty <= 0 or not COMMODITY_SPECS.has(good_id):
		return {"ok": false, "error": "invalid_trade_good_or_qty"}

	var p: Dictionary = caravans[caravan_id]
	var st := String(p["status"])
	if st == "delivered" or st == "destroyed" or st == "looted":
		return {"ok": false, "error": "caravan_not_available_for_trade"}

	var found_row: Dictionary = {}
	for row: Dictionary in (p["cargo"] as Array):
		if String(row["good_id"]) == good_id:
			found_row = row
			break
	if found_row.is_empty() or int(found_row["qty"]) < qty:
		return {"ok": false, "error": "insufficient_caravan_cargo"}

	# En-route road price: +10% road margin (waived to 0% if player is the contracted escort!)
	var unit_cp := int(found_row["unit_cp"])
	var buy_unit := unit_cp if int(p["escort_slot"]) == player_slot else maxi(unit_cp + 1, (unit_cp * 110) / 100)
	var total_cost := buy_unit * qty
	var sl: Dictionary = slots[player_slot]
	if int(sl["coin_cp"]) < total_cost:
		return {"ok": false, "error": "insufficient_coin"}

	sl["coin_cp"] = int(sl["coin_cp"]) - total_cost
	sl["enroute_trades"] = int(sl["enroute_trades"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1
	found_row["qty"] = int(found_row["qty"]) - qty
	found_row["line_value_cp"] = int(found_row["qty"]) * unit_cp
	p["cargo_value_cp"] = maxi(0, int(p["cargo_value_cp"]) - qty * unit_cp)
	var orig: Dictionary = settlements[int(p["origin_id"])]
	orig["merchant_wealth_cp"] = int(orig["merchant_wealth_cp"]) + total_cost

	if ledger != null and ledger.is_slot_active(player_slot):
		var ldst: Dictionary = ledger.slot_state(player_slot)
		var comms: Dictionary = ldst["commodities"]
		var skey := "caravan_%s|dry|common" % good_id
		var gspec: Dictionary = COMMODITY_SPECS[good_id]
		var unit_kg := float(int(gspec["unit_decikg"])) / 10.0
		if comms.has(skey):
			(comms[skey] as Dictionary)["count"] = int((comms[skey] as Dictionary)["count"]) + qty
		else:
			comms[skey] = {
				"id": "caravan_" + good_id,
				"count": qty,
				"freshness_state": "dry",
				"quality_band": "common",
				"unit_kg": unit_kg,
			}
		ledger._recompute_encumbrance(ldst)

	command_history.append({
		"op": "caravan_trade_enroute",
		"player_slot": player_slot,
		"caravan_id": caravan_id,
		"good_id": good_id,
		"qty": qty,
		"total_cost_cp": total_cost,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"caravan_id": caravan_id,
		"good_id": good_id,
		"qty": qty,
		"unit_price_cp": buy_unit,
		"total_cost_cp": total_cost,
		"remaining_caravan_qty": int(found_row["qty"]),
	}


# ===================================================================== Deed & NoticeFeed Helpers

func _emit_deed(
	player_slot: int,
	kind_name: String,
	caravan_id: int,
	settlement_id: int,
	faction_id: int,
	magnitude_cp: int,
	witnesses: Array,
	unlawful: bool,
	chronicle: Object
) -> Dictionary:
	var sl: Dictionary = slots[player_slot]
	var did := _alloc_deed_id(player_slot, caravan_id)
	var deed := {
		"deed_id": did,
		"kind": kind_name,
		"player_slot": player_slot,
		"agent": int(sl["person_id"]),
		"target": caravan_id,
		"place": settlement_id,
		"faction_id": faction_id,
		"magnitude_cp": magnitude_cp,
		"witnesses": witnesses.duplicate(),
		"witness_count": witnesses.size(),
		"unlawful": unlawful,
		"tick": current_tick,
		"chronicle_submitted": false,
	}
	# Forward to live C++ Chronicle when player slot is active in Chronicle!
	if chronicle != null and chronicle.has_method(&"submit_deed") and chronicle.has_method(&"players"):
		for row in chronicle.call(&"players"):
			if row is Dictionary and int(row.get("slot", -1)) == player_slot and bool(row.get("active", false)):
				var act := "DEED_RAID_CARAVAN" if unlawful else "DEED_ESCORT_CARAVAN"
				var seq := int(row.get("last_client_seq", 0)) + int(sl["command_seq"]) + 1
				var ch_deed := {
					"slot": player_slot,
					"bubble_seq": seq,
					"agent": int(row.get("person", int(sl["person_id"]))),
					"action": act,
					"target": caravan_id,
					"place": settlement_id,
					"witnesses": witnesses if not witnesses.is_empty() else [int(row.get("person", 1))],
				}
				deed["chronicle_submitted"] = bool(chronicle.call(&"submit_deed", ch_deed))
				break
	deed_log.append(deed)
	return deed


func _make_notice_ctx(
	player_slot: int,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool,
	on_road: bool = false
) -> Dictionary:
	var eid := (14 << 56) | next_notice_seq
	next_notice_seq += 1
	return {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"on_road": on_road,
		"is_actor": player_caused,
		"witnessed": true,
		"target_alive": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 4) * 1000,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
	}


func _surface_notice_all_slots(
	event_kind: String,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> void:
	if notice_feed == null:
		return
	for sl: int in notice_feed.slot_ids():
		notice_feed.push_event(sl, event_kind, _make_notice_ctx(sl, settlement_id, importance, text, player_caused, true))


# ===================================================================== Deterministic Hashing & Lossless $i64 Persistence

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var setl_out := {}
	for sid: int in _sorted_int_keys(settlements):
		setl_out[str(sid)] = (settlements[sid] as Dictionary).duplicate(true)

	var edge_out := {}
	for ek: String in _sorted_str_keys(road_edges):
		edge_out[ek] = (road_edges[ek] as Dictionary).duplicate(true)

	var car_out := {}
	for cid: int in _sorted_int_keys(caravans):
		car_out[str(cid)] = (caravans[cid] as Dictionary).duplicate(true)

	var slot_out := {}
	for sl: int in _sorted_int_keys(slots):
		slot_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"chronicle_bound": chronicle_bound,
		"chronicle_active_caravans_seen": chronicle_active_caravans_seen,
		"next_caravan_seq": next_caravan_seq,
		"next_deed_seq": next_deed_seq,
		"next_notice_seq": next_notice_seq,
		"settlements": setl_out,
		"road_edges": edge_out,
		"caravans": car_out,
		"slots": slot_out,
		"caravan_loss_records": caravan_loss_records.duplicate(true),
		"deed_log": deed_log.duplicate(true),
		"encounter_log": encounter_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Restores exact `CaravanRouteSim` state from `export_state_dict`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_caravan_sim_format"}
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	world_seed = int(d.get("world_seed", 1))
	current_tick = int(d.get("current_tick", 1440))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_active_caravans_seen = int(d.get("chronicle_active_caravans_seen", 0))
	next_caravan_seq = int(d.get("next_caravan_seq", 1))
	next_deed_seq = int(d.get("next_deed_seq", 1))
	next_notice_seq = int(d.get("next_notice_seq", 1))

	settlements.clear()
	adjacency.clear()
	var s_in: Dictionary = d.get("settlements", {})
	for sk: String in s_in.keys():
		var sd: Dictionary = (s_in[sk] as Dictionary).duplicate(true)
		var sid := int(sd["id"])
		settlements[sid] = sd
		adjacency[sid] = []

	road_edges.clear()
	var e_in: Dictionary = d.get("road_edges", {})
	for ek: String in _sorted_str_keys(e_in):
		var ed: Dictionary = (e_in[ek] as Dictionary).duplicate(true)
		road_edges[ek] = ed
		var lo := int(ed["from_id"])
		var hi := int(ed["to_id"])
		if adjacency.has(lo):
			(adjacency[lo] as Array).append(ek)
		if adjacency.has(hi):
			(adjacency[hi] as Array).append(ek)
	for sid: int in adjacency.keys():
		(adjacency[sid] as Array).sort()

	caravans.clear()
	var c_in: Dictionary = d.get("caravans", {})
	for ck: String in c_in.keys():
		var cd: Dictionary = (c_in[ck] as Dictionary).duplicate(true)
		caravans[int(cd["caravan_id"])] = cd

	slots.clear()
	var sl_in: Dictionary = d.get("slots", {})
	for sk: String in sl_in.keys():
		var sld: Dictionary = (sl_in[sk] as Dictionary).duplicate(true)
		slots[int(sld["player_slot"])] = sld

	caravan_loss_records.clear()
	for r in (d.get("caravan_loss_records", []) as Array):
		if r is Dictionary:
			caravan_loss_records.append((r as Dictionary).duplicate(true))
	deed_log.clear()
	for r in (d.get("deed_log", []) as Array):
		if r is Dictionary:
			deed_log.append((r as Dictionary).duplicate(true))
	encounter_log.clear()
	for r in (d.get("encounter_log", []) as Array):
		if r is Dictionary:
			encounter_log.append((r as Dictionary).duplicate(true))
	command_history.clear()
	for r in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs this `CaravanRouteSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `TRVL` section 255 + per-slot slices, `END_`, `$i64`, CRC-32).
func pack_format3_envelope(active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in active_slots:
		var si := int(sv)
		if si >= 0 and not (si in slots_clean):
			slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-caravans",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "caravan_route_sim_state",
	}

	var trvl_sections: Array = []
	trvl_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		trvl_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("TRVL", trvl_sections, 1, SaveGame.F_OPTIONAL))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `CaravanRouteSim` (and optional `ItemLedger`) from a `SaveGame` Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {"ok": false, "error": String(read_res.get("error", "read_envelope_failed")), "code": String(read_res.get("code", ""))}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("TRVL"):
		return {"ok": false, "error": "missing_TRVL_chunk"}
	var trvl: Dictionary = by_tag["TRVL"]
	var decoded: Dictionary = trvl.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_TRVL_shared_section_255"}

	var sim := CaravanRouteSim.new(1, 1440)
	var imp := sim.import_state_dict(decoded[shared_key], true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}
	var ledger_ok := true
	if restore_ledger != null and by_tag.has("LDGR"):
		var lres := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		ledger_ok = bool(lres.get("ok", false))
		if not ledger_ok:
			return {"ok": false, "error": String(lres.get("error", "ldgr_restore_failed"))}
	return {
		"ok": true,
		"sim": sim,
		"ledger_restored": restore_ledger != null and by_tag.has("LDGR") and ledger_ok,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
