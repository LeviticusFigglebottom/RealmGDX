class_name WorldSilhouettes
extends RefCounted
## M8 Track 1 — 4 x 4 km Medium World (40 Settlements Across >= 12 Verified Biomes),
## Road & Ferry Graph, and Distant Town Silhouettes (LOD/Impostor Skylines Visible > 1 km).
##
## Seeds directly from live `Chronicle` GDExtension (`old_empire` preset: 4x4 km, 40 settlements)
## and loads real biome definitions from `data/biomes/*.json` (`>= 12` distinct surface biomes).
## Strictly deterministic (M8Rng counter-based SplitMix64) with ZERO global RNG or player singletons.

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/m8_rng.gd")

const VOXELS_PER_METER := 16.0
const EXPECTED_WORLD_M := 4000.0
const MIN_M8_BIOMES := 12

# Archetypes sorted by silhouette prominence
const ARCHETYPES := ["hamlet", "village", "town", "castle", "city"]

# Primary 16 non-overlay M8 surface biomes verified against `data/biomes/*.json`
const PREFERRED_M8_BIOMES := [
	"temperate_meadow",
	"mixed_forest",
	"pine_upland",
	"lakeland",
	"deepwood",
	"birch_hills",
	"blossom_vale",
	"witchwood",
	"fen",
	"salt_marsh",
	"chalk_downs",
	"highland_moor",
	"alpine",
	"taiga",
	"steppe",
	"coastal_cliffs",
	"necropolis_plain",
]

# Fallback top-surface colors if a biome inherits its top group from reference voxel_palette
const REF_GROUP_COLORS := {
	"grass": "#588b34",
	"pine": "#2d4c2a",
	"dirt": "#73543a",
	"stone": "#7c8088",
	"sand": "#c8b588",
	"snow": "#dce6ee",
	"path": "#9c8768",
	"oakleaf": "#456e2b",
	"bush": "#355e24",
	"mud": "#574838",
	"thatch": "#b89b5e",
	"plast": "#d8cfbe",
	"slab": "#787d84",
	"plank": "#7d5738",
	"found": "#6c7078",
	"oak": "#6e4b30",
	"pinebark": "#4a3324",
}

var world_seed: int = 1
var world_size_m: float = 4000.0
var map_width: int = 256
var map_height: int = 256
var cell_size_m: float = 16.0
var live_chronicle_hash: String = ""
var source_label: String = "uninitialized"

# Loaded read-only biome catalog from `data/biomes/*.json`
var biome_catalog: Dictionary = {}        # biome_id: String -> full JSON dict
var biome_summaries: Dictionary = {}      # biome_id: String -> compact color/terrain/roof summary
var m8_surface_biomes: Array[String] = [] # verified rollout in {v1, M4, M8} & layer==surface

# Canonical world tables (all keyed by int64 EntityId)
var realms: Dictionary = {}               # int -> Dictionary
var provinces: Dictionary = {}            # int -> Dictionary
var settlements: Dictionary = {}          # int -> Dictionary (40 live settlements)
var silhouettes: Dictionary = {}          # int settlement_id -> Dictionary
var road_edges: Array[Dictionary] = []    # Array of {id, from_id, to_id, kind, distance_m, fare_coin, waterway_name}
var adjacency: Dictionary = {}            # int settlement_id -> Array[int edge_idx]
var unreachable_settlements: Dictionary = {} # int settlement_id -> bool (for negative controls / closures)


func _init(seed_val: int = 1) -> void:
	world_seed = seed_val
	_load_biome_data()


func _load_biome_data() -> void:
	biome_catalog = _DataRoot.load_biomes_catalog()
	m8_surface_biomes = _DataRoot.m8_surface_biome_ids(biome_catalog)
	biome_summaries.clear()
	for bid_v in biome_catalog.keys():
		var bid := String(bid_v)
		biome_summaries[bid] = _summarize_biome(bid, biome_catalog[bid] as Dictionary)


func _summarize_biome(bid: String, b: Dictionary) -> Dictionary:
	var pal: Dictionary = b.get("palette", {}) if b.get("palette") is Dictionary else {}
	var groups: Dictionary = pal.get("groups", {}) if pal.get("groups") is Dictionary else {}
	var roles: Dictionary = pal.get("roles", {}) if pal.get("roles") is Dictionary else {}
	var top_group := String(roles.get("top", "grass"))
	var top_hex := _resolve_group_hex(top_group, groups, "#588b34")
	var accent_group := String(roles.get("accent", "stone"))
	var accent_hex := _resolve_group_hex(accent_group, groups, "#8e96a0")

	var sett_cfg: Dictionary = b.get("settlement", {}) if b.get("settlement") is Dictionary else {}
	var mats: Dictionary = sett_cfg.get("materials", {}) if sett_cfg.get("materials") is Dictionary else {}
	var roof_mat := String(mats.get("roof", "thatch"))
	var roof_hex := _resolve_group_hex(roof_mat, groups, "#a35b3c")
	var wall_arr: Variant = mats.get("walls", ["stone"])
	var wall_mat := "stone"
	if wall_arr is Array and not (wall_arr as Array).is_empty():
		wall_mat = String((wall_arr as Array)[0])
	elif wall_arr is String:
		wall_mat = String(wall_arr)
	var wall_hex := _resolve_group_hex(wall_mat, groups, "#c8c0b2")

	var weather: Dictionary = b.get("weather", {}) if b.get("weather") is Dictionary else {}
	var terrain: Dictionary = b.get("terrain", {}) if b.get("terrain") is Dictionary else {}
	var water: Dictionary = b.get("water", {}) if b.get("water") is Dictionary else {}

	return {
		"id": bid,
		"name": String(b.get("name", bid)),
		"family": String(b.get("family", "temperate")),
		"rollout": String(b.get("rollout", "M8")),
		"habitability": snappedf(float(b.get("habitability", 0.6)), 0.001),
		"base_height_m": snappedf(float(terrain.get("base_height_m", 25.0)), 0.01),
		"relief_m": snappedf(float(terrain.get("relief_m", 30.0)), 0.01),
		"top_hex": top_hex,
		"accent_hex": accent_hex,
		"wall_hex": wall_hex,
		"roof_hex": roof_hex,
		"water_hex": String(water.get("tint", "#3e6a6e")),
		"sky_hex": String(weather.get("sky_tint", "#9cc8ee")),
		"light_hex": String(weather.get("light_tint", "#fff2d8")),
		"fog": snappedf(float(weather.get("fog", 0.18)), 0.001),
		"roof_material": roof_mat,
	}


func _resolve_group_hex(group_name: String, groups: Dictionary, fallback: String) -> String:
	if groups.has(group_name) and groups[group_name] is Dictionary:
		var hex_v: Variant = (groups[group_name] as Dictionary).get("hex", [])
		if hex_v is Array and not (hex_v as Array).is_empty():
			return String((hex_v as Array)[0])
	if REF_GROUP_COLORS.has(group_name):
		return String(REF_GROUP_COLORS[group_name])
	return fallback


static func has_chronicle_extension() -> bool:
	return ClassDB.class_exists("Chronicle") and ClassDB.class_exists("ChronicleView")


static func has_voxel_extension() -> bool:
	return ClassDB.class_exists("VoxelVolume")


## Validate that a biome ID exists in `data/biomes/*.json` (negative control helper).
func is_valid_biome(biome_id: String) -> bool:
	return not biome_id.is_empty() and biome_catalog.has(biome_id)


## Validate that a settlement ID exists in the seeded 4x4 km world.
func is_valid_settlement(settlement_id: int) -> bool:
	return settlements.has(settlement_id)


## Assign a biome to a settlement with strict validation against `data/biomes/*.json`.
func set_settlement_biome(settlement_id: int, biome_id: String) -> Dictionary:
	if not is_valid_settlement(settlement_id):
		return {"ok": false, "error": "invalid settlement_id: %d" % settlement_id}
	if not is_valid_biome(biome_id):
		return {"ok": false, "error": "unknown biome_id not in data/biomes/*.json: %s" % biome_id}
	settlements[settlement_id]["biome_id"] = biome_id
	var bsum: Dictionary = biome_summaries[biome_id]
	settlements[settlement_id]["biome_name"] = String(bsum["name"])
	settlements[settlement_id]["biome_family"] = String(bsum["family"])
	silhouettes[settlement_id] = compute_silhouette(settlement_id, false)
	return {"ok": true, "settlement_id": settlement_id, "biome_id": biome_id}


## Query a settlement safely (rejects invalid ID cleanly).
func get_settlement(settlement_id: int) -> Dictionary:
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "invalid settlement_id: %d" % settlement_id}
	var out: Dictionary = (settlements[settlement_id] as Dictionary).duplicate(true)
	out["ok"] = true
	return out


## Query a silhouette safely (rejects invalid settlement ID cleanly).
func get_silhouette(settlement_id: int) -> Dictionary:
	if not silhouettes.has(settlement_id):
		return {"ok": false, "error": "invalid settlement_id for silhouette: %d" % settlement_id}
	var out: Dictionary = (silhouettes[settlement_id] as Dictionary).duplicate(true)
	out["ok"] = true
	return out


## Seed the 4 x 4 km medium world (40 settlements across >= 12 verified biomes) from live Chronicle.
## Atomic: validates Chronicle methods and non-empty world BEFORE mutating existing state.
func seed_from_chronicle(ch: Object) -> Dictionary:
	if ch == null:
		return {"ok": false, "error": "Chronicle object is null"}
	for req_m: String in [
		"get_seed", "state_hash", "get_tick", "get_realms", "get_provinces",
		"get_settlements", "map_size", "world_size_vox", "cell_vox", "get_site_descriptor"
	]:
		if not ch.has_method(req_m):
			return {"ok": false, "error": "Chronicle missing required method: %s" % req_m}

	var ch_setts_v: Variant = ch.call("get_settlements")
	var ch_realms_v: Variant = ch.call("get_realms")
	var ch_provs_v: Variant = ch.call("get_provinces")
	if not (ch_setts_v is Array) or (ch_setts_v as Array).is_empty():
		return {"ok": false, "error": "Chronicle returned empty settlements"}

	var ch_setts: Array = ch_setts_v
	var ch_realms: Array = ch_realms_v if ch_realms_v is Array else []
	var ch_provs: Array = ch_provs_v if ch_provs_v is Array else []

	var vox_edge := int(ch.call("world_size_vox"))
	var m_sz: Vector2i = ch.call("map_size")
	var c_vox := maxi(16, int(ch.call("cell_vox")))

	world_seed = int(ch.call("get_seed"))
	live_chronicle_hash = String(ch.call("state_hash"))
	world_size_m = snappedf(float(vox_edge) / VOXELS_PER_METER, 0.01) if vox_edge > 0 else EXPECTED_WORLD_M
	map_width = maxi(1, m_sz.x)
	map_height = maxi(1, m_sz.y)
	cell_size_m = snappedf(float(c_vox) / VOXELS_PER_METER, 0.01)
	source_label = "chronicle_live"

	realms.clear()
	provinces.clear()
	settlements.clear()
	silhouettes.clear()
	road_edges.clear()
	adjacency.clear()
	unreachable_settlements.clear()

	# 1. Load Realms
	for r_v in ch_realms:
		if not (r_v is Dictionary):
			continue
		var rd: Dictionary = r_v
		var rid := int(rd.get("id", 0))
		if rid == 0:
			continue
		realms[rid] = {
			"id": rid,
			"name": String(rd.get("name", "Realm %d" % rid)),
			"alive": bool(rd.get("alive", true)),
			"capital": int(rd.get("capital", 0)),
			"leader": int(rd.get("leader", 0)),
			"leader_name": String(rd.get("leader_name", "")),
			"settlement_count": int(rd.get("settlements", 0)),
		}

	# 2. Load Provinces
	for p_v in ch_provs:
		if not (p_v is Dictionary):
			continue
		var pd: Dictionary = p_v
		var pid := int(pd.get("id", 0))
		if pid == 0:
			continue
		provinces[pid] = {
			"id": pid,
			"name": String(pd.get("name", "Province %d" % pid)),
			"owner": int(pd.get("owner", 0)),
			"capital": int(pd.get("capital", 0)),
			"coarse_biome": String(pd.get("biome", "meadow")),
		}

	# 3. Load all 40 live Settlements + SiteDescriptor roads & prices
	var raw_site_roads: Dictionary = {} # sid -> Array[int to_sid]
	var capital_ids: Dictionary = {}
	for rid: int in realms.keys():
		var cap := int(realms[rid]["capital"])
		if cap != 0:
			capital_ids[cap] = true
	for pid: int in provinces.keys():
		var pcap := int(provinces[pid]["capital"])
		if pcap != 0:
			capital_ids[pcap] = true

	var sorted_raw: Array[Dictionary] = []
	for s_v in ch_setts:
		if s_v is Dictionary and (s_v as Dictionary).has("id"):
			sorted_raw.append(s_v as Dictionary)
	sorted_raw.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	# Determine ranked population cutoffs so the 40 settlements always have a realistic
	# medieval hierarchy: Cities, Castles/Fortified Towns, Villages, and Hamlets.
	var pop_order: Array[Dictionary] = []
	for sd: Dictionary in sorted_raw:
		pop_order.append({"id": int(sd["id"]), "pop": int(sd.get("population", 100))})
	pop_order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["pop"]) != int(b["pop"]):
			return int(a["pop"]) > int(b["pop"])
		return int(a["id"]) < int(b["id"])
	)
	var rank_by_id: Dictionary = {}
	for idx in pop_order.size():
		rank_by_id[int(pop_order[idx]["id"])] = idx

	var biome_pool := _verified_m8_biome_pool()

	for idx in sorted_raw.size():
		var sd: Dictionary = sorted_raw[idx]
		var sid := int(sd["id"])
		var x_m := snappedf(float(int(sd.get("x", 0))) / VOXELS_PER_METER, 0.01)
		var z_m := snappedf(float(int(sd.get("z", 0))) / VOXELS_PER_METER, 0.01)
		var raw_tier := clampi(int(sd.get("tier", 1)), 0, 4)
		var pop := maxi(30, int(sd.get("population", 120)))
		var prov_id := int(sd.get("province", 0))
		var coarse_b := String(provinces[prov_id]["coarse_biome"]) if provinces.has(prov_id) else "meadow"
		var rank := int(rank_by_id.get(sid, idx))

		# Derive architectural archetype & effective M8 tier (ensuring cities, castles, towns, villages, hamlets!)
		var archetype := _classify_archetype(sid, raw_tier, rank, sorted_raw.size(), capital_ids.has(sid))
		var eff_tier := raw_tier
		match archetype:
			"city":
				eff_tier = maxi(3, raw_tier)
			"castle":
				eff_tier = maxi(2, raw_tier)
			"town":
				eff_tier = maxi(2, raw_tier)
			"village":
				eff_tier = clampi(raw_tier, 1, 1)
			"hamlet":
				eff_tier = 0

		# Read live SiteDescriptor roads & buildings count
		var desc_v: Variant = ch.call("get_site_descriptor", sid)
		var bld_count := 0
		var s_roads: Array[int] = []
		if desc_v is Dictionary:
			var desc: Dictionary = desc_v
			if desc.has("buildings") and desc["buildings"] is Array:
				bld_count = (desc["buildings"] as Array).size()
			if desc.has("roads") and desc["roads"] is Array:
				for r_item in (desc["roads"] as Array):
					if r_item is Dictionary:
						var to_id := int((r_item as Dictionary).get("to", 0))
						if to_id != 0 and to_id != sid:
							s_roads.append(to_id)
		raw_site_roads[sid] = s_roads

		# Read live local prices if available
		var grain_price := 1.0
		var luxury_price := 20.0
		if ch.has_method("get_settlement_prices"):
			var pb_v: Variant = ch.call("get_settlement_prices", sid)
			if pb_v is Dictionary and (pb_v as Dictionary).has("goods"):
				for g_v in ((pb_v as Dictionary)["goods"] as Array):
					if g_v is Dictionary:
						var tid := String((g_v as Dictionary).get("theme_id", ""))
						if tid == "grain":
							grain_price = snappedf(maxf(0.1, float((g_v as Dictionary).get("price_smoothed", 1.0))), 0.001)
						elif tid == "luxury":
							luxury_price = snappedf(maxf(1.0, float((g_v as Dictionary).get("price_smoothed", 20.0))), 0.001)

		var biome_id := _pick_biome_for_settlement(sid, x_m, z_m, coarse_b, idx, sorted_raw.size(), biome_pool)
		var bsum: Dictionary = biome_summaries[biome_id]
		var elev_m := snappedf(
			clampf(float(bsum["base_height_m"]) * 0.15 + (1.0 - (z_m / maxf(1.0, world_size_m))) * 45.0, 4.0, 260.0),
			0.1
		)
		var has_walls := archetype == "city" or archetype == "castle" or archetype == "town"
		var has_bank := archetype == "city" or archetype == "town" or archetype == "castle"

		settlements[sid] = {
			"id": sid,
			"name": String(sd.get("name", "Settlement %d" % sid)),
			"x_m": x_m,
			"z_m": z_m,
			"elevation_m": elev_m,
			"tier": eff_tier,
			"raw_tier": raw_tier,
			"archetype": archetype,
			"population": pop,
			"owner": int(sd.get("owner", 0)),
			"province": prov_id,
			"coarse_biome": coarse_b,
			"biome_id": biome_id,
			"biome_name": String(bsum["name"]),
			"biome_family": String(bsum["family"]),
			"has_walls": has_walls,
			"has_counting_house": has_bank,
			"building_count": bld_count,
			"prosperity": snappedf(clampf(float(sd.get("prosperity", 0.55)), 0.0, 1.0), 0.001),
			"unrest": snappedf(clampf(float(sd.get("unrest", 0.12)), 0.0, 1.0), 0.001),
			"food_security": snappedf(clampf(float(sd.get("food_security", 0.75)), 0.0, 1.0), 0.001),
			"besieged": bool(sd.get("besieged", false)),
			"famine": bool(sd.get("famine", false)),
			"fire": bool(sd.get("fire", false)),
			"grain_price": grain_price,
			"luxury_price": luxury_price,
		}

	# Ensure >= 12 distinct verified M8 biomes across the 40 settlements (spatial regional assignment)
	_guarantee_biome_diversity(biome_pool)

	# 4. Build connected 40-settlement Road & Ferry network
	_build_road_and_ferry_network(raw_site_roads)

	# 5. Compute Distant Town Silhouettes for all 40 settlements
	for sid: int in _Rng.sorted_int_keys(settlements):
		silhouettes[sid] = compute_silhouette(sid, false)

	return {
		"ok": true,
		"source": source_label,
		"world_size_m": world_size_m,
		"settlement_count": settlements.size(),
		"distinct_biomes": distinct_biome_ids().size(),
		"road_edge_count": road_edges.size(),
		"ferry_edge_count": get_ferry_edges().size(),
		"live_chronicle_hash": live_chronicle_hash,
	}


func _verified_m8_biome_pool() -> Array[String]:
	var pool: Array[String] = []
	for bid: String in PREFERRED_M8_BIOMES:
		if biome_catalog.has(bid):
			pool.append(bid)
	for bid: String in m8_surface_biomes:
		if not (bid in pool):
			pool.append(bid)
	return pool


func _classify_archetype(sid: int, raw_tier: int, pop_rank: int, total: int, is_capital: bool) -> String:
	if pop_rank < 5 or (is_capital and pop_rank < 8):
		return "city"
	if pop_rank < 13:
		# Mix of castles (strongholds) and walled market towns
		var roll := _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_CNT_SETTLEMENT_PLAN, 3, 0, 0, 99)
		return "castle" if (roll < 55 or pop_rank % 2 == 1) else "town"
	if pop_rank < 20 or raw_tier >= 2:
		return "town"
	if pop_rank < int(total * 0.78) or raw_tier == 1:
		return "village"
	return "hamlet"


func _pick_biome_for_settlement(
	sid: int, x_m: float, z_m: float, coarse_b: String, idx: int, total: int, pool: Array[String]
) -> String:
	if pool.is_empty():
		return "temperate_meadow"
	var nx := clampf(x_m / maxf(1.0, world_size_m), 0.0, 1.0)
	var nz := clampf(z_m / maxf(1.0, world_size_m), 0.0, 1.0)
	var cands: Array[String] = []
	# Latitude + coast + Chronicle coarse biome classification onto real `data/biomes/*.json` entries
	if nx < 0.14 or nx > 0.88 or nz > 0.86:
		cands = ["coastal_cliffs", "salt_marsh", "lakeland"]
	elif nz < 0.22:
		cands = ["alpine", "taiga", "pine_upland", "highland_moor"]
	elif coarse_b.find("mountain") != -1 or coarse_b.find("high") != -1:
		cands = ["alpine", "pine_upland", "highland_moor", "chalk_downs"]
	elif coarse_b.find("forest") != -1 or coarse_b.find("wood") != -1:
		cands = ["mixed_forest", "deepwood", "birch_hills", "witchwood"]
	elif coarse_b.find("wet") != -1 or coarse_b.find("lake") != -1 or coarse_b.find("marsh") != -1:
		cands = ["lakeland", "fen", "salt_marsh"]
	elif nx > 0.65 and nz > 0.45:
		cands = ["steppe", "chalk_downs", "necropolis_plain", "temperate_meadow"]
	else:
		cands = ["temperate_meadow", "blossom_vale", "birch_hills", "mixed_forest", "chalk_downs", "fen"]
	var valid_cands: Array[String] = []
	for c: String in cands:
		if biome_catalog.has(c):
			valid_cands.append(c)
	if valid_cands.is_empty():
		valid_cands = pool
	var pick := _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_WG_BIOMES, 10 + idx, 0, 0, valid_cands.size() - 1)
	return valid_cands[pick]


func _guarantee_biome_diversity(pool: Array[String]) -> void:
	var target_count := mini(15, mini(pool.size(), settlements.size()))
	if target_count < MIN_M8_BIOMES:
		target_count = mini(pool.size(), settlements.size())
	var counts: Dictionary = {}
	for sid: int in _Rng.sorted_int_keys(settlements):
		var bid := String(settlements[sid]["biome_id"])
		counts[bid] = int(counts.get(bid, 0)) + 1
	if counts.size() >= target_count:
		return

	var missing: Array[String] = []
	for bid: String in pool:
		if not counts.has(bid):
			missing.append(bid)

	# Assign missing biomes to surplus settlements (preserving their spatial region order)
	var sids := _Rng.sorted_int_keys(settlements)
	for miss_bid: String in missing:
		if counts.size() >= target_count:
			break
		var best_sid := 0
		var best_score := -1e9
		for sid: int in sids:
			var cur_b := String(settlements[sid]["biome_id"])
			if int(counts.get(cur_b, 0)) <= 1:
				continue
			# Score by surplus count + spatial match to biome family
			var sc := float(counts[cur_b]) * 10.0 + _biome_spatial_affinity(miss_bid, settlements[sid] as Dictionary)
			if sc > best_score:
				best_score = sc
				best_sid = sid
		if best_sid != 0:
			var old_b := String(settlements[best_sid]["biome_id"])
			counts[old_b] = int(counts[old_b]) - 1
			settlements[best_sid]["biome_id"] = miss_bid
			var bsum: Dictionary = biome_summaries[miss_bid]
			settlements[best_sid]["biome_name"] = String(bsum["name"])
			settlements[best_sid]["biome_family"] = String(bsum["family"])
			counts[miss_bid] = 1


func _biome_spatial_affinity(bid: String, s: Dictionary) -> float:
	var nx := float(s["x_m"]) / maxf(1.0, world_size_m)
	var nz := float(s["z_m"]) / maxf(1.0, world_size_m)
	match bid:
		"alpine", "taiga", "highland_moor", "pine_upland":
			return (1.0 - nz) * 5.0
		"coastal_cliffs", "salt_marsh":
			return maxf(absf(nx - 0.5), absf(nz - 0.5)) * 8.0
		"lakeland", "fen":
			return (1.0 - absf(nx - 0.5)) * 4.0
		"steppe", "chalk_downs", "necropolis_plain":
			return (nx + nz) * 3.0
		"witchwood", "deepwood", "mixed_forest", "birch_hills":
			return (1.0 - nx) * 4.0
		_:
			return 2.0


func _build_road_and_ferry_network(raw_site_roads: Dictionary) -> void:
	road_edges.clear()
	adjacency.clear()
	var sids := _Rng.sorted_int_keys(settlements)
	for sid: int in sids:
		adjacency[sid] = []

	var seen_pairs: Dictionary = {}
	var add_edge := func(a: int, b: int, force_kind: String = "") -> void:
		if a == b or not settlements.has(a) or not settlements.has(b):
			return
		var lo := mini(a, b)
		var hi := maxi(a, b)
		var key := "%d:%d" % [lo, hi]
		if seen_pairs.has(key):
			return
		seen_pairs[key] = true
		var dist := distance_m(lo, hi)
		var sa: Dictionary = settlements[lo]
		var sb: Dictionary = settlements[hi]
		var ba := String(sa["biome_id"])
		var bb := String(sb["biome_id"])
		var is_water := (ba in ["lakeland", "salt_marsh", "coastal_cliffs", "fen"]) or (bb in ["lakeland", "salt_marsh", "coastal_cliffs", "fen"])
		var kind := force_kind
		if kind.is_empty():
			kind = "ferry" if (is_water and dist >= 350.0 and dist <= 1500.0 and (_Rng.draw_int_range(world_seed, lo ^ hi, _Rng.STREAM_WG_ROADS, 1, 0, 0, 99) < 35)) else "road"
		var eid := road_edges.size() + 1
		var fare := 0
		var wname := ""
		if kind == "ferry":
			fare = clampi(int(round(4.0 + dist / 180.0)), 5, 22)
			wname = _waterway_name_for(lo, hi)
		var edge := {
			"id": eid,
			"from_id": lo,
			"to_id": hi,
			"kind": kind,
			"distance_m": snappedf(dist, 0.1),
			"fare_coin": fare,
			"waterway_name": wname,
		}
		var idx := road_edges.size()
		road_edges.append(edge)
		(adjacency[lo] as Array).append(idx)
		(adjacency[hi] as Array).append(idx)

	# 1. Import live Chronicle SiteDescriptor roads
	for sid: int in sids:
		var tos: Array = raw_site_roads.get(sid, [])
		tos.sort()
		for to_id_v in tos:
			add_edge.call(sid, int(to_id_v), "road")

	# 2. Connect every settlement via deterministic Prim's MST so all 40 settlements are 100% reachable
	if sids.size() >= 2:
		var in_tree: Dictionary = {}
		in_tree[sids[0]] = true
		while in_tree.size() < sids.size():
			var best_a := 0
			var best_b := 0
			var best_d := 1e12
			for a: int in _Rng.sorted_int_keys(in_tree):
				for b: int in sids:
					if in_tree.has(b):
						continue
					var d := distance_m(a, b)
					if d < best_d:
						best_d = d
						best_a = a
						best_b = b
			if best_b == 0:
				break
			add_edge.call(best_a, best_b, "")
			in_tree[best_b] = true

	# 3. Add secondary regional loops (each settlement gets degree >= 2)
	for sid: int in sids:
		var nbs: Array[Dictionary] = []
		for other: int in sids:
			if other == sid:
				continue
			nbs.append({"id": other, "d": distance_m(sid, other)})
		nbs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if absf(float(a["d"]) - float(b["d"])) > 0.01:
				return float(a["d"]) < float(b["d"])
			return int(a["id"]) < int(b["id"])
		)
		var added := 0
		for row: Dictionary in nbs:
			if (adjacency[sid] as Array).size() >= 3 or added >= 2:
				break
			var o_id := int(row["id"])
			var key := "%d:%d" % [mini(sid, o_id), maxi(sid, o_id)]
			if not seen_pairs.has(key):
				add_edge.call(sid, o_id, "")
				added += 1

	# 4. Guarantee at least 4 Ferry crossings across water/river valleys
	var ferry_count := get_ferry_edges().size()
	if ferry_count < 4:
		var cand_idxs: Array[int] = []
		for i in road_edges.size():
			var e: Dictionary = road_edges[i]
			if String(e["kind"]) == "road" and float(e["distance_m"]) >= 380.0 and float(e["distance_m"]) <= 1450.0:
				cand_idxs.append(i)
		# Prefer edges touching water biomes, then mid-length crossings
		cand_idxs.sort_custom(func(ia: int, ib: int) -> bool:
			var ea: Dictionary = road_edges[ia]
			var eb: Dictionary = road_edges[ib]
			var wa := _edge_water_score(ea)
			var wb := _edge_water_score(eb)
			if wa != wb:
				return wa > wb
			return int(ea["id"]) < int(eb["id"])
		)
		for ci: int in cand_idxs:
			if ferry_count >= 5:
				break
			var e: Dictionary = road_edges[ci]
			e["kind"] = "ferry"
			e["fare_coin"] = clampi(int(round(5.0 + float(e["distance_m"]) / 180.0)), 6, 22)
			e["waterway_name"] = _waterway_name_for(int(e["from_id"]), int(e["to_id"]))
			ferry_count += 1


func _edge_water_score(e: Dictionary) -> int:
	var sa: Dictionary = settlements[int(e["from_id"])]
	var sb: Dictionary = settlements[int(e["to_id"])]
	var sc := 0
	for b: String in [String(sa["biome_id"]), String(sb["biome_id"])]:
		if b in ["lakeland", "salt_marsh", "coastal_cliffs", "fen"]:
			sc += 2
		elif b in ["temperate_meadow", "blossom_vale"]:
			sc += 1
	return sc


func _waterway_name_for(a: int, b: int) -> String:
	var prefixes := ["Silver", "Alder", "Reed", "Mist", "Crown", "Grey", "Oakhaven", "Iron"]
	var nouns := ["Reach", "Ford", "Sound", "Mere", "Channel", "Narrows", "Firth", "Crossing"]
	var p := _Rng.draw_int_range(world_seed, a ^ b, _Rng.STREAM_WG_ROADS, 99, 0, 0, prefixes.size() - 1)
	var n := _Rng.draw_int_range(world_seed, a ^ b, _Rng.STREAM_WG_ROADS, 100, 0, 0, nouns.size() - 1)
	return "%s %s" % [prefixes[p], nouns[n]]


## Euclidean distance in meters between two settlements on the 4 x 4 km map.
func distance_m(a_id: int, b_id: int) -> float:
	if not settlements.has(a_id) or not settlements.has(b_id):
		return -1.0
	var a: Dictionary = settlements[a_id]
	var b: Dictionary = settlements[b_id]
	var dx := float(a["x_m"]) - float(b["x_m"])
	var dz := float(a["z_m"]) - float(b["z_m"])
	return sqrt(dx * dx + dz * dz)


## Returns sorted list of all distinct `data/biomes/*.json` biome IDs present across the 40 settlements.
func distinct_biome_ids() -> Array[String]:
	var seen: Dictionary = {}
	for sid: int in settlements.keys():
		seen[String(settlements[sid]["biome_id"])] = true
	var out: Array[String] = []
	for k in seen.keys():
		out.append(String(k))
	out.sort()
	return out


func get_ferry_edges() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in road_edges:
		if String(e["kind"]) == "ferry":
			out.append(e)
	return out


## Mark a settlement unreachable (e.g. landslide / quarantine negative control).
func set_settlement_unreachable(settlement_id: int, blocked: bool) -> Dictionary:
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	if blocked:
		unreachable_settlements[settlement_id] = true
	else:
		unreachable_settlements.erase(settlement_id)
	return {"ok": true}


## Dijkstra shortest-path route across the 40-settlement road & ferry network.
func find_route(from_id: int, to_id: int, allow_ferries: bool = true, closed_ferry_ids: Dictionary = {}) -> Dictionary:
	if not settlements.has(from_id):
		return {"ok": false, "error": "invalid origin settlement_id: %d" % from_id}
	if not settlements.has(to_id):
		return {"ok": false, "error": "invalid destination settlement_id: %d" % to_id}
	if from_id == to_id:
		return {"ok": false, "error": "origin and destination are identical"}
	if unreachable_settlements.has(from_id) or unreachable_settlements.has(to_id):
		return {"ok": false, "error": "settlement is unreachable / cut off"}

	var dist: Dictionary = {}
	var prev_node: Dictionary = {}
	var prev_edge: Dictionary = {}
	var visited: Dictionary = {}
	var sids := _Rng.sorted_int_keys(settlements)
	for sid: int in sids:
		dist[sid] = 1e18
	dist[from_id] = 0.0

	for _iter in sids.size():
		var u := 0
		var best := 1e18
		for sid: int in sids:
			if visited.has(sid):
				continue
			var d := float(dist[sid])
			if d < best:
				best = d
				u = sid
		if u == 0 or best >= 1e17:
			break
		visited[u] = true
		if u == to_id:
			break
		var e_idxs: Array = adjacency.get(u, [])
		for ei_v in e_idxs:
			var e: Dictionary = road_edges[int(ei_v)]
			var kind := String(e["kind"])
			var eid := int(e["id"])
			if kind == "ferry" and (not allow_ferries or closed_ferry_ids.has(eid)):
				continue
			var v := int(e["to_id"]) if int(e["from_id"]) == u else int(e["from_id"])
			if unreachable_settlements.has(v) or visited.has(v):
				continue
			var alt := best + float(e["distance_m"])
			if alt < float(dist[v]):
				dist[v] = alt
				prev_node[v] = u
				prev_edge[v] = int(ei_v)

	if not prev_node.has(to_id):
		return {"ok": false, "error": "no open road or ferry route from %d to %d" % [from_id, to_id]}

	var rev_nodes: Array[int] = [to_id]
	var rev_edges: Array[Dictionary] = []
	var cur := to_id
	while cur != from_id:
		var ei := int(prev_edge[cur])
		rev_edges.append(road_edges[ei])
		cur = int(prev_node[cur])
		rev_nodes.append(cur)
	rev_nodes.reverse()
	rev_edges.reverse()

	var road_m := 0.0
	var ferry_m := 0.0
	var total_fare := 0
	var ferry_ids: Array[int] = []
	for e: Dictionary in rev_edges:
		if String(e["kind"]) == "ferry":
			ferry_m += float(e["distance_m"])
			total_fare += int(e["fare_coin"])
			ferry_ids.append(int(e["id"]))
		else:
			road_m += float(e["distance_m"])

	return {
		"ok": true,
		"from_id": from_id,
		"to_id": to_id,
		"path_settlements": rev_nodes,
		"edges": rev_edges,
		"hops": rev_edges.size(),
		"total_distance_m": snappedf(road_m + ferry_m, 0.1),
		"road_distance_m": snappedf(road_m, 0.1),
		"ferry_distance_m": snappedf(ferry_m, 0.1),
		"ferry_ids": ferry_ids,
		"total_fare_coin": total_fare,
	}


## Find a City -> Distant Visible Castle pair separated by >= 1,000 m (M8 exit vista!).
func find_city_to_castle_pair() -> Dictionary:
	var cities: Array[int] = []
	var castles: Array[int] = []
	for sid: int in _Rng.sorted_int_keys(settlements):
		var arch := String(settlements[sid]["archetype"])
		if arch == "city":
			cities.append(sid)
		elif arch == "castle":
			castles.append(sid)
	var best_pair := {"ok": false, "error": "no city/castle pair found"}
	var best_score := 1e12
	for c_id: int in cities:
		for k_id: int in castles:
			var d := distance_m(c_id, k_id)
			if d < 1050.0:
				continue
			var sil: Dictionary = silhouettes.get(k_id, {})
			var vis := float(sil.get("visibility_range_m", 1800.0))
			# Ideal scenic ride distance: ~1,350 m (clearly > 1 km, comfortably inside castle visibility range!)
			var penalty := absf(d - 1350.0) + (0.0 if d <= vis else (d - vis) * 3.0)
			if penalty < best_score:
				best_score = penalty
				best_pair = {
					"ok": true,
					"city_id": c_id,
					"city_name": String(settlements[c_id]["name"]),
					"city_biome": String(settlements[c_id]["biome_id"]),
					"castle_id": k_id,
					"castle_name": String(settlements[k_id]["name"]),
					"castle_biome": String(settlements[k_id]["biome_id"]),
					"distance_m": snappedf(d, 0.1),
					"castle_visibility_m": vis,
					"visible_from_city": d <= vis,
				}
	return best_pair


# ==============================================================================
# DISTANT TOWN SILHOUETTES (KEEP, CATHEDRAL, WALLS/GATEHOUSE, WINDMILL/GRANARY)
# ==============================================================================

func compute_silhouette(settlement_id: int, wall_breached: bool = false) -> Dictionary:
	if not settlements.has(settlement_id):
		return {}
	var s: Dictionary = settlements[settlement_id]
	var arch := String(s["archetype"])
	var bid := String(s["biome_id"])
	var bsum: Dictionary = biome_summaries.get(bid, {
		"wall_hex": "#b8b2a6", "roof_hex": "#8c4a32", "accent_hex": "#727882"
	})
	var wall_col := String(bsum["wall_hex"])
	var roof_col := String(bsum["roof_hex"])
	var stone_col := "#8a8f98"
	var dark_stone := "#5e646e"
	var timber_col := "#6e4e35"

	var comps: Array[Dictionary] = []
	var kinds: Array[String] = []
	var add_comp := func(kind: String, lx: float, ly: float, lz: float, w: float, h: float, d: float, col: String, shape: String = "box") -> void:
		comps.append({
			"kind": kind,
			"x": snappedf(lx, 0.1),
			"y": snappedf(ly, 0.1),
			"z": snappedf(lz, 0.1),
			"w": snappedf(w, 0.1),
			"h": snappedf(h, 0.1),
			"d": snappedf(d, 0.1),
			"color": col,
			"shape": shape,
		})
		if not (kind in kinds):
			kinds.append(kind)

	var h_jit := float(_Rng.draw_int_range(world_seed, settlement_id, _Rng.STREAM_CNT_SETTLEMENT_PLAN, 50, 0, -2, 4))

	match arch:
		"city":
			# Outer curtain walls + gatehouse + towering central keep + cathedral spire + counting house + granary
			var wall_h := 7.0 if wall_breached else 11.0
			add_comp.call("walls", -34.0, wall_h * 0.5, 0.0, 22.0, wall_h, 4.0, dark_stone)
			if not wall_breached:
				add_comp.call("walls", 0.0, 11.0 * 0.5, 18.0, 44.0, 11.0, 4.0, dark_stone)
			else:
				# Visible breach gap in southern curtain wall
				add_comp.call("walls", -15.0, 5.5, 18.0, 14.0, 11.0, 4.0, dark_stone)
				add_comp.call("walls", 15.0, 5.5, 18.0, 14.0, 11.0, 4.0, dark_stone)
			add_comp.call("walls", 34.0, 11.0 * 0.5, 0.0, 22.0, 11.0, 4.0, dark_stone)
			add_comp.call("gatehouse", -5.5, 9.5, 19.0, 5.5, 19.0, 6.0, stone_col)
			add_comp.call("gatehouse", 5.5, 9.5, 19.0, 5.5, 19.0, 6.0, stone_col)
			add_comp.call("keep", -14.0, (30.0 + h_jit) * 0.5, -6.0, 16.0, 30.0 + h_jit, 14.0, stone_col)
			add_comp.call("cathedral", 14.0, 11.0, -4.0, 14.0, 22.0, 20.0, wall_col)
			add_comp.call("cathedral", 14.0, 22.0 + (18.0 + h_jit) * 0.5, -4.0, 5.5, 18.0 + h_jit, 5.5, roof_col, "spire")
			add_comp.call("counting_house", -28.0, 7.5, 8.0, 12.0, 15.0, 10.0, wall_col)
			add_comp.call("granary", 28.0, 6.0, 9.0, 11.0, 12.0, 9.0, roof_col, "gable")
		"castle":
			# Monumental hilltop fortress: crenelated curtain walls, 4 corner towers, tall keep donjon, gatehouse
			var w_h := 6.0 if wall_breached else 12.0
			add_comp.call("walls", 0.0, w_h * 0.5, 16.0, 46.0, w_h, 4.5, dark_stone)
			add_comp.call("walls", -24.0, 12.0 * 0.5, 0.0, 4.5, 12.0, 32.0, dark_stone)
			add_comp.call("walls", 24.0, 12.0 * 0.5, 0.0, 4.5, 12.0, 32.0, dark_stone)
			add_comp.call("gatehouse", -4.8, 10.5, 17.5, 5.2, 21.0, 5.5, stone_col)
			add_comp.call("gatehouse", 4.8, 10.5, 17.5, 5.2, 21.0, 5.5, stone_col)
			add_comp.call("castle", -24.0, 13.5, 16.0, 7.0, 27.0, 7.0, stone_col)
			add_comp.call("castle", 24.0, 13.5, 16.0, 7.0, 27.0, 7.0, stone_col)
			add_comp.call("castle", -24.0, 14.5, -16.0, 7.0, 29.0, 7.0, stone_col)
			add_comp.call("castle", 24.0, 14.5, -16.0, 7.0, 29.0, 7.0, stone_col)
			add_comp.call("keep", 0.0, (36.0 + h_jit) * 0.5, -2.0, 15.0, 36.0 + h_jit, 15.0, stone_col)
			add_comp.call("keep", 0.0, 36.0 + h_jit + 4.5, -2.0, 7.0, 9.0, 7.0, roof_col, "spire")
		"town":
			add_comp.call("walls", 0.0, 4.5 if wall_breached else 8.5, 14.0, 34.0, 4.5 if wall_breached else 8.5, 3.2, dark_stone)
			add_comp.call("gatehouse", 0.0, 7.5, 14.5, 8.0, 15.0, 4.5, stone_col)
			add_comp.call("keep", -8.0, (22.0 + h_jit) * 0.5, -2.0, 11.0, 22.0 + h_jit, 10.0, stone_col)
			add_comp.call("cathedral", 11.0, 13.0, 0.0, 6.0, 26.0, 6.0, roof_col, "spire")
			add_comp.call("granary", -20.0, 5.5, 5.0, 10.0, 11.0, 8.0, roof_col, "gable")
			add_comp.call("windmill", 22.0, 9.0, 6.0, 5.0, 18.0, 5.0, timber_col, "mill")
		"village":
			add_comp.call("windmill", -12.0, 9.0 + h_jit * 0.25, 0.0, 5.2, 18.0 + h_jit * 0.5, 5.2, timber_col, "mill")
			add_comp.call("granary", 3.0, 5.5, 2.0, 11.0, 11.0, 8.0, roof_col, "gable")
			add_comp.call("granary", 15.0, 4.5, -4.0, 8.5, 9.0, 7.0, wall_col, "gable")
			add_comp.call("walls", -2.0, 2.0, 11.0, 26.0, 4.0, 1.5, timber_col)
		_:
			# Hamlet: granary + thatched cottage roofs + beacon/windmill
			add_comp.call("granary", 0.0, 5.0, 0.0, 9.5, 10.0, 7.5, roof_col, "gable")
			add_comp.call("granary", -10.0, 3.8, 3.0, 6.5, 7.6, 5.5, wall_col, "gable")
			add_comp.call("windmill", 11.0, 6.5, -2.0, 3.8, 13.0, 3.8, timber_col, "mill")

	var max_h := 0.0
	var max_span := 0.0
	for c: Dictionary in comps:
		var top_y := float(c["y"]) + float(c["h"]) * 0.5
		if top_y > max_h:
			max_h = top_y
		var span := absf(float(c["x"])) + float(c["w"]) * 0.5
		if span > max_span:
			max_span = span

	# Visibility range scales with architectural skyline height (cities/castles clearly visible > 1.5–2.6 km!)
	var vis_m := snappedf(clampf(max_h * 68.0, 750.0, 3200.0), 1.0)
	kinds.sort()
	var sil := {
		"settlement_id": settlement_id,
		"settlement_name": String(s["name"]),
		"archetype": arch,
		"biome_id": bid,
		"wall_breached": wall_breached,
		"max_height_m": snappedf(max_h, 0.1),
		"footprint_radius_m": snappedf(max_span, 0.1),
		"visibility_range_m": vis_m,
		"component_kinds": kinds,
		"components": comps,
	}
	sil["silhouette_hash"] = _Rng.to_hex64(_Rng.hash_variant(sil))
	return sil


## Refresh a settlement's distant silhouette when walls are breached or repaired.
func update_settlement_wall_silhouette(settlement_id: int, wall_breached: bool) -> Dictionary:
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	silhouettes[settlement_id] = compute_silhouette(settlement_id, wall_breached)
	return {"ok": true, "silhouette": silhouettes[settlement_id]}


## Build a single lightweight batched 3D MultiMeshInstance3D rendering distant town silhouettes!
## Zero per-building draw calls: 40 distant settlements render in ONE batched MultiMesh!
func build_batched_silhouette_multimesh(
	settlement_ids: Array[int], origin_m: Vector3, world_scale: float = 1.0
) -> MultiMeshInstance3D:
	var instances: Array[Dictionary] = []
	for sid: int in settlement_ids:
		if not settlements.has(sid) or not silhouettes.has(sid):
			continue
		var s: Dictionary = settlements[sid]
		var sil: Dictionary = silhouettes[sid]
		var base_pos := Vector3(
			(float(s["x_m"]) - origin_m.x) * world_scale,
			(float(s["elevation_m"]) - origin_m.y) * world_scale,
			(float(s["z_m"]) - origin_m.z) * world_scale
		)
		for comp_v in (sil["components"] as Array):
			var c: Dictionary = comp_v
			var xform := Transform3D(
				Basis.from_scale(Vector3(float(c["w"]), float(c["h"]), float(c["d"])) * world_scale),
				base_pos + Vector3(float(c["x"]), float(c["y"]), float(c["z"])) * world_scale
			)
			instances.append({"xform": xform, "color": Color(String(c["color"]))})

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	mm.mesh = box
	mm.instance_count = instances.size()
	for i in instances.size():
		mm.set_instance_transform(i, instances[i]["xform"] as Transform3D)
		mm.set_instance_color(i, instances[i]["color"] as Color)

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.92
	mmi.material_override = mat
	return mmi


func state_hash() -> String:
	return _Rng.to_hex64(_Rng.hash_variant(_canonical_state()))


func _canonical_state() -> Dictionary:
	return {
		"world_seed": world_seed,
		"world_size_m": world_size_m,
		"map_width": map_width,
		"map_height": map_height,
		"cell_size_m": cell_size_m,
		"live_chronicle_hash": live_chronicle_hash,
		"source_label": source_label,
		"realms": realms,
		"provinces": provinces,
		"settlements": settlements,
		"silhouettes": silhouettes,
		"road_edges": road_edges,
		"unreachable_settlements": unreachable_settlements,
	}


func to_dict() -> Dictionary:
	var r_out: Dictionary = {}
	for k: int in _Rng.sorted_int_keys(realms):
		r_out[_Rng.to_hex64(k)] = _Rng.encode_json_lossless(realms[k])
	var p_out: Dictionary = {}
	for k: int in _Rng.sorted_int_keys(provinces):
		p_out[_Rng.to_hex64(k)] = _Rng.encode_json_lossless(provinces[k])
	var s_out: Dictionary = {}
	for k: int in _Rng.sorted_int_keys(settlements):
		s_out[_Rng.to_hex64(k)] = _Rng.encode_json_lossless(settlements[k])
	var sil_out: Dictionary = {}
	for k: int in _Rng.sorted_int_keys(silhouettes):
		sil_out[_Rng.to_hex64(k)] = _Rng.encode_json_lossless(silhouettes[k])
	var unr_out: Array = []
	for k: int in _Rng.sorted_int_keys(unreachable_settlements):
		unr_out.append(_Rng.encode_json_lossless(k))

	return {
		"world_seed": _Rng.encode_json_lossless(world_seed),
		"world_size_m": snappedf(world_size_m, 0.01),
		"map_width": _Rng.encode_json_lossless(map_width),
		"map_height": _Rng.encode_json_lossless(map_height),
		"cell_size_m": snappedf(cell_size_m, 0.01),
		"live_chronicle_hash": live_chronicle_hash,
		"source_label": source_label,
		"realms": r_out,
		"provinces": p_out,
		"settlements": s_out,
		"silhouettes": sil_out,
		"road_edges": _Rng.encode_json_lossless(road_edges),
		"unreachable_settlements": unr_out,
	}


func from_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "world snapshot must be Dictionary"}
	var d: Dictionary = raw
	for req: String in ["world_seed", "world_size_m", "settlements", "silhouettes", "road_edges"]:
		if not d.has(req):
			return {"ok": false, "error": "world snapshot missing key: %s" % req}
	if not _Rng.is_finite_number(d["world_size_m"]) or float(d["world_size_m"]) <= 0.0:
		return {"ok": false, "error": "invalid world_size_m"}

	var dec_seed := _Rng.decode_json_lossless(d["world_seed"])
	if not bool(dec_seed["ok"]) or not (dec_seed["value"] is int):
		return {"ok": false, "error": "invalid world_seed"}
	var dec_mw := _Rng.decode_json_lossless(d.get("map_width", 256))
	var dec_mh := _Rng.decode_json_lossless(d.get("map_height", 256))
	if not bool(dec_mw["ok"]) or not bool(dec_mh["ok"]):
		return {"ok": false, "error": "invalid map dimensions"}

	var new_realms: Dictionary = {}
	if d.get("realms") is Dictionary:
		for hk_v in (d["realms"] as Dictionary).keys():
			var pk := _Rng.from_hex64(String(hk_v))
			var pv := _Rng.decode_json_lossless((d["realms"] as Dictionary)[hk_v])
			if not bool(pk["ok"]) or not bool(pv["ok"]) or not (pv["value"] is Dictionary):
				return {"ok": false, "error": "corrupt realm entry"}
			new_realms[int(pk["value"])] = pv["value"]

	var new_provs: Dictionary = {}
	if d.get("provinces") is Dictionary:
		for hk_v in (d["provinces"] as Dictionary).keys():
			var pk := _Rng.from_hex64(String(hk_v))
			var pv := _Rng.decode_json_lossless((d["provinces"] as Dictionary)[hk_v])
			if not bool(pk["ok"]) or not bool(pv["ok"]) or not (pv["value"] is Dictionary):
				return {"ok": false, "error": "corrupt province entry"}
			new_provs[int(pk["value"])] = pv["value"]

	var new_setts: Dictionary = {}
	if not (d["settlements"] is Dictionary):
		return {"ok": false, "error": "settlements must be Dictionary"}
	for hk_v in (d["settlements"] as Dictionary).keys():
		var pk := _Rng.from_hex64(String(hk_v))
		var pv := _Rng.decode_json_lossless((d["settlements"] as Dictionary)[hk_v])
		if not bool(pk["ok"]) or not bool(pv["ok"]) or not (pv["value"] is Dictionary):
			return {"ok": false, "error": "corrupt settlement entry"}
		var sd: Dictionary = pv["value"]
		var bid := String(sd.get("biome_id", ""))
		if not is_valid_biome(bid):
			return {"ok": false, "error": "snapshot settlement has unknown biome_id: %s" % bid}
		new_setts[int(pk["value"])] = sd

	var new_sils: Dictionary = {}
	if not (d["silhouettes"] is Dictionary):
		return {"ok": false, "error": "silhouettes must be Dictionary"}
	for hk_v in (d["silhouettes"] as Dictionary).keys():
		var pk := _Rng.from_hex64(String(hk_v))
		var pv := _Rng.decode_json_lossless((d["silhouettes"] as Dictionary)[hk_v])
		if not bool(pk["ok"]) or not bool(pv["ok"]) or not (pv["value"] is Dictionary):
			return {"ok": false, "error": "corrupt silhouette entry"}
		new_sils[int(pk["value"])] = pv["value"]

	var dec_edges := _Rng.decode_json_lossless(d["road_edges"])
	if not bool(dec_edges["ok"]) or not (dec_edges["value"] is Array):
		return {"ok": false, "error": "corrupt road_edges"}
	var new_edges: Array[Dictionary] = []
	var new_adj: Dictionary = {}
	for sid: int in new_setts.keys():
		new_adj[sid] = []
	for e_v in (dec_edges["value"] as Array):
		if not (e_v is Dictionary):
			return {"ok": false, "error": "road_edge must be Dictionary"}
		var ed: Dictionary = e_v
		var idx := new_edges.size()
		new_edges.append(ed)
		var fid := int(ed.get("from_id", 0))
		var tid := int(ed.get("to_id", 0))
		if new_adj.has(fid):
			(new_adj[fid] as Array).append(idx)
		if new_adj.has(tid):
			(new_adj[tid] as Array).append(idx)

	var new_unr: Dictionary = {}
	if d.get("unreachable_settlements") is Array:
		var dec_unr := _Rng.decode_json_lossless(d["unreachable_settlements"])
		if not bool(dec_unr["ok"]):
			return {"ok": false, "error": "corrupt unreachable_settlements"}
		for u_v in (dec_unr["value"] as Array):
			new_unr[int(u_v)] = true

	# Atomic commit
	world_seed = int(dec_seed["value"])
	world_size_m = float(d["world_size_m"])
	map_width = int(dec_mw["value"])
	map_height = int(dec_mh["value"])
	cell_size_m = float(d.get("cell_size_m", 16.0))
	live_chronicle_hash = String(d.get("live_chronicle_hash", ""))
	source_label = String(d.get("source_label", "restored"))
	realms = new_realms
	provinces = new_provs
	settlements = new_setts
	silhouettes = new_sils
	road_edges = new_edges
	adjacency = new_adj
	unreachable_settlements = new_unr
	return {"ok": true}
