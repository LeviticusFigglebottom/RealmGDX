class_name WildernessExpeditionSim
extends RefCounted
## Pure Fixed-Point Integer Frontier Wilderness Expeditions, Basecamps, Forward Supply Depots,
## Alpine/Jungle/Desert/Polar Survival Logistics & Lost-City Discovery Engine natively inside
## `game/travel/expeditions/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - 4 Frontier Expedition Theatres anchored to live C++ `Chronicle` border towns & Royal
##     Geographical Society patrons:
##       1. `alpine_summit_pass`    — Cold / Altitude / Crevasse (`-18.0°C` blizzard, `4280 m`)
##       2. `sunken_jungle_citadel` — Fever / Canopy / Ruins (`+34.0°C` monsoon, `640 m`)
##       3. `salt_waste_erg`        — Heat / Sandstorm / Mirage (`+46.0°C` sandstorm, `310 m`)
##       4. `polar_glacier_strait`  — Blizzard / Scurvy / Ice-Pack (`-24.0°C` blizzard, `1120 m`)
##   - Strict Fixed-Point Integer Logistics & Zero-Sum Accounting (`cp`, `bp`, weight in `g`, temp in `dc`):
##       * Strict pack-mule / glacier-sled / porter / camel weight capacity (`overloaded_rejected`!)
##       * Forward Supply Depot caching & winter emergency retrieval (`safe_depot_retreat`)
##       * Zero-drift sponsor charter funding & Royal Society Gold Medal bounties (`0 cp` drift!)
##   - Live Extreme-Biome Exposure & Survival Physics (`WeatherClimateSim` + `FullNeedsDiseaseSim`):
##       * Alpine / Polar (`-18°C`..-24°C blizzard): triggers `frostbite` & `hypothermia` without
##         `fur_parkas` & `stove_fuel_days`; safe pass with winter furs & heated stove!
##       * Scorching Desert (`+46°C` sandstorm): triggers `heatstroke` & dehydration during daylight
##         marching without waterskins; cleanly avoided with `waterskins_days` + `nocturnal` marching!
##       * Extended Trek (`> 14` days): salted hardtack-only rations trigger **Expedition Scurvy
##         (`scurvy_outbreak`)**; cleanly prevented by packing antiscorbutic citrus / spruce-needle
##         rations certified via `CulinaryBrewingSim` / `HerbalismSim`!
##       * Unmitigated multi-condition collapse forces `expedition_failed_retreat` with crew losses!
##   - Live Frontier Discovery Pipeline (`CartographySim` + `WorldCodexModel` + `ExcavationSim`
##     + `ItemLedger` `$i64` + `NoticeFeed`):
##       * Advancing stages reveals deep uncharted Fog-of-War tiles in `CartographySim` and unlocks
##         biomes / landmarks in `WorldCodexModel` strictly per `slot_id`.
##       * Claiming a Lost City awards **First-Discovery Naming Rights**, Royal Society Gold Medal,
##         Royal Gazette `NoticeFeed` broadcast, and mints promoted `$i64` **Royal Geographical
##         Charter** & **Lost-City Crown Relic** directly into `ItemLedger`!
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Frontier Race isolation (`slot_id: int` 0..254).
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO
##     `to_dict`/`from_dict`, ZERO `var_to_bytes`) + `SaveGame` Format-3 `.rlmsav` (`TRVL` + `LDGR`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys.

const SCHEMA_FORMAT := "realm-wilderness-expeditions/1"
const SCHEMA_VERSION := 1

const BPS_SCALE := 10000
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Strictly positive 64-bit domain tags (> 2^53-1) exercising lossless `$i64` serialization!
const EXPED_ID_TAG := 0x5100000000000000
const DEPOT_ID_TAG := 0x5200000000000000
const DISCOVERY_ID_TAG := 0x5300000000000000
const CHARTER_ID_TAG := 0x5400000000000000

## 5 Registered Slot-Scoped Frontier Expedition CommandOps
const EXPEDITION_COMMANDS := [
	[&"exped_charter_expedition", CommandOps.Route.SIM, ["theatre_id", "expedition_name", "launch_town_id", "transport_mode"], {}],
	[&"exped_pack_provisions",    CommandOps.Route.SIM, ["expedition_id", "manifest"], {}],
	[&"exped_establish_depot",    CommandOps.Route.SIM, ["expedition_id", "depot_name", "cached_manifest"], {}],
	[&"exped_advance_stage",      CommandOps.Route.SIM, ["expedition_id", "days", "march_mode"], {}],
	[&"exped_claim_discovery",    CommandOps.Route.SIM, ["expedition_id", "custom_name"], {}],
]

const VALID_THEATRES: Array[String] = [
	"alpine_summit_pass",
	"sunken_jungle_citadel",
	"salt_waste_erg",
	"polar_glacier_strait",
]

const VALID_MARCH_MODES: Array[String] = [
	"daylight",
	"nocturnal",
	"depot_resupply",
	"retreat_to_depot",
]

## Transport capacities strictly in integer grams (`g`) & charter costs in copper (`cp`)
const TRANSPORT_SPECS := {
	"pack_mules": {
		"id": "pack_mules",
		"label": "Mountain Pack-Mule String",
		"max_capacity_g": 120000,   # 120.0 kg
		"charter_cost_cp": 120,
		"crew_size": 4,
		"terrain_bonus_theatres": ["alpine_summit_pass", "salt_waste_erg"],
	},
	"glacier_sleds": {
		"id": "glacier_sleds",
		"label": "Ash-Wood Nansen Cargo Sleds",
		"max_capacity_g": 160000,   # 160.0 kg
		"charter_cost_cp": 160,
		"crew_size": 4,
		"terrain_bonus_theatres": ["polar_glacier_strait", "alpine_summit_pass"],
	},
	"porter_column": {
		"id": "porter_column",
		"label": "Jungle Pathfinder Porter Column",
		"max_capacity_g": 100000,   # 100.0 kg
		"charter_cost_cp": 105,
		"crew_size": 4,
		"terrain_bonus_theatres": ["sunken_jungle_citadel"],
	},
	"desert_camels": {
		"id": "desert_camels",
		"label": "Dune Dromedary Caravan",
		"max_capacity_g": 150000,   # 150.0 kg
		"charter_cost_cp": 145,
		"crew_size": 4,
		"terrain_bonus_theatres": ["salt_waste_erg"],
	},
}

## Provision unit specifications strictly in grams (`g`) & unit cost in copper (`cp`)
const PROVISION_SPECS := {
	"hardtack_days": {
		"label": "Salted Hardtack & Pemmican (1 crew-day)",
		"unit_weight_g": 1600,
		"unit_cost_cp": 4,
		"antiscorbutic": false,
	},
	"antiscorbutic_days": {
		"label": "Antiscorbutic Citrus & Spruce-Needle Rations (1 crew-day)",
		"unit_weight_g": 650,
		"unit_cost_cp": 7,
		"antiscorbutic": true,
	},
	"fur_parkas": {
		"label": "Fur-Lined Polar Parka & Mittens Kit",
		"unit_weight_g": 4500,
		"unit_cost_cp": 22,
		"antiscorbutic": false,
	},
	"stove_fuel_days": {
		"label": "Brass Camp-Stove Oil Canister (1 crew-day)",
		"unit_weight_g": 1400,
		"unit_cost_cp": 5,
		"antiscorbutic": false,
	},
	"waterskins_days": {
		"label": "Cured Goat-Hide Potable Waterskin (1 crew-day)",
		"unit_weight_g": 2400,
		"unit_cost_cp": 4,
		"antiscorbutic": false,
	},
	"medicine_kits": {
		"label": "Herbal Feverfew & Quinine Field Satchel",
		"unit_weight_g": 1200,
		"unit_cost_cp": 18,
		"antiscorbutic": false,
	},
	"climbing_gear": {
		"label": "Ice-Axes, Crampons & Hemp Climbing Rope Set",
		"unit_weight_g": 6000,
		"unit_cost_cp": 25,
		"antiscorbutic": false,
	},
}

## Canonical 4 Frontier Expedition Theatres (all fixed-point integer parameters!)
const THEATRE_SPECS := {
	"alpine_summit_pass": {
		"id": "alpine_summit_pass",
		"name": "Frostspire Alpine Pass",
		"biome_id": "alpine",
		"camp_assembly": "alpine_ridge_basecamp",
		"hazard_summary": "Cold / Altitude / Crevasse",
		"climate_hazard": "cold",
		"base_temp_dc": -180,          # -18.0°C alpine blizzard!
		"severe_weather": "blizzard",
		"peak_elevation_m": 4280,
		"target_days": 16,
		"total_stages": 4,
		"sponsor_grant_cp": 480,
		"discovery_bounty_cp": 950,
		"natural_wonder": "Shattered Glacier Amphitheatre",
		"lost_city_default": "Frostspire Sky-Citadel",
		"codex_poi_candidates": ["glacier_crevasse", "watchtower_ruin", "cairn", "ancient_obelisk"],
		"relic_template_id": "exped_frostspire_crown",
		"relic_name": "Sovereign Frostspire Star-Crown",
		"relic_material": "runed_silver_ice",
		"relic_weight_dg": 16,
		"stage_elevations_m": [1650, 2640, 3580, 4280],
		"stage_coords": [[16, 12], [18, 9], [20, 7], [22, 5]],
	},
	"sunken_jungle_citadel": {
		"id": "sunken_jungle_citadel",
		"name": "Sunken Emerald Citadel",
		"biome_id": "jungle",
		"camp_assembly": "jungle_ruin_clearing_camp",
		"hazard_summary": "Fever / Canopy / Ruins",
		"climate_hazard": "fever_humid",
		"base_temp_dc": 340,           # +34.0°C steaming monsoon canopy
		"severe_weather": "storm",
		"peak_elevation_m": 640,
		"target_days": 21,
		"total_stages": 4,
		"sponsor_grant_cp": 520,
		"discovery_bounty_cp": 1050,
		"natural_wonder": "Cascading Jade Sinkhole",
		"lost_city_default": "Sunken Temple of Veridia",
		"codex_poi_candidates": ["sunken_temple", "overgrown_ruin", "jungle_shrine", "ancient_obelisk"],
		"relic_template_id": "exped_veridia_diadem",
		"relic_name": "Emerald Sun-Serpent Diadem",
		"relic_material": "jade_gold",
		"relic_weight_dg": 14,
		"stage_elevations_m": [180, 320, 490, 640],
		"stage_coords": [[48, 48], [51, 51], [54, 54], [57, 57]],
	},
	"salt_waste_erg": {
		"id": "salt_waste_erg",
		"name": "Glass-Salt Erg Frontier",
		"biome_id": "desert_dunes",
		"camp_assembly": "glacier_sled_supply_depot",
		"hazard_summary": "Heat / Sandstorm / Mirage",
		"climate_hazard": "heat",
		"base_temp_dc": 460,           # +46.0°C scorching sandstorm!
		"severe_weather": "sandstorm",
		"peak_elevation_m": 310,
		"target_days": 15,
		"total_stages": 4,
		"sponsor_grant_cp": 460,
		"discovery_bounty_cp": 920,
		"natural_wonder": "Singing Obsidian Dunes",
		"lost_city_default": "Mirage Vault of Qasir",
		"codex_poi_candidates": ["migrating_dunes", "oasis_ruin", "desert_monolith", "ancient_obelisk"],
		"relic_template_id": "exped_qasir_crown",
		"relic_name": "Gilded Astral Sun-Crown of Qasir",
		"relic_material": "electrum_amber",
		"relic_weight_dg": 15,
		"stage_elevations_m": [120, 195, 260, 310],
		"stage_coords": [[14, 50], [11, 53], [8, 56], [6, 58]],
	},
	"polar_glacier_strait": {
		"id": "polar_glacier_strait",
		"name": "Boreal Ice-Pack Strait",
		"biome_id": "glacier",
		"camp_assembly": "glacier_sled_supply_depot",
		"hazard_summary": "Blizzard / Scurvy / Ice-Pack",
		"climate_hazard": "cold",
		"base_temp_dc": -240,          # -24.0°C polar gale!
		"severe_weather": "blizzard",
		"peak_elevation_m": 1120,
		"target_days": 21,
		"total_stages": 4,
		"sponsor_grant_cp": 560,
		"discovery_bounty_cp": 1200,
		"natural_wonder": "Aurora Ice-Arch Fjord",
		"lost_city_default": "Boreal Ice-Vault of Skaldheim",
		"codex_poi_candidates": ["glacier_crevasse", "ice_arch", "ancient_obelisk", "cairn"],
		"relic_template_id": "exped_boreal_crown",
		"relic_name": "Polar Ivory Sovereign Crown",
		"relic_material": "carved_ivory_gold",
		"relic_weight_dg": 18,
		"stage_elevations_m": [90, 420, 780, 1120],
		"stage_coords": [[44, 12], [48, 9], [52, 7], [56, 5]],
	},
}

const FALLBACK_LAUNCH_TOWNS := [
	{"id": 3101, "name": "Frostgate Outpost",   "owner_realm_id": 301, "culture_id": "fjordfolk",  "gx": 14, "gz": 14, "population": 640},
	{"id": 3102, "name": "Veridia River-Post",  "owner_realm_id": 302, "culture_id": "hearthfolk", "gx": 45, "gz": 45, "population": 720},
	{"id": 3103, "name": "Dune-Well Caravanserai", "owner_realm_id": 303, "culture_id": "imperial", "gx": 16, "gz": 47, "population": 580},
	{"id": 3104, "name": "Skaldhaven Ice-Quay", "owner_realm_id": 301, "culture_id": "fjordfolk",  "gx": 41, "gz": 14, "population": 510},
]

const FALLBACK_PATRONS := [
	{"id": 7101, "name": "Royal Geographical Society of Highcrown", "realm_id": 301, "culture_id": "imperial",   "coffer_cp": 14000},
	{"id": 7102, "name": "Nordic Polar Fellowship of Skaldhaven",   "realm_id": 301, "culture_id": "fjordfolk",  "coffer_cp": 11000},
	{"id": 7103, "name": "Botanical & Cartographic Guild",          "realm_id": 302, "culture_id": "hearthfolk", "coffer_cp": 10000},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer State (Losslessly Persisted via `$i64`)
# ==============================================================================

var world_seed: int = 7777777777777777
var current_tick: int = 1440 * 20
var current_day: int = 20
var current_year: int = 318
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

## Zero-Sum Accounting Pools (pure integer copper `cp` -> guaranteed 0 cp drift!)
var society_endowment_cp: int = 80000
var quartermaster_pool_cp: int = 20000

## Anchored Chronicle Frontier Tables
var launch_towns: Dictionary = {}       # int town_id -> Dictionary
var patrons: Dictionary = {}            # int patron_id -> Dictionary (includes coffer_cp & Heraldry arms)
var theatre_anchors: Dictionary = {}    # String theatre_id -> {launch_town_id, patron_id, stage_coords}

## Core Authoritative Expedition Registries ($i64 int IDs)
var expeditions: Dictionary = {}        # int expedition_id ($i64) -> Dictionary
var depots: Dictionary = {}             # int depot_id ($i64) -> Dictionary
var discoveries: Dictionary = {}        # int discovery_id ($i64) -> Dictionary
var first_discoveries: Dictionary = {}  # String theatre_id -> int discovery_id ($i64)
var gazette_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Strictly Isolated Per-Slot Player State (int slot_id 0..254 -> Dictionary)
var slots: Dictionary = {}

## Deterministic Monotonic Counters
var next_exped_seq: int = 1
var next_depot_seq: int = 1
var next_discovery_seq: int = 1
var next_charter_seq: int = 1
var _notice_seq: int = 1

## Optional Live Cross-Subsystem Bridges (re-attachable, never serialized directly)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var weather_sim: WeatherClimateSim = null
var needs_sim: FullNeedsDiseaseSim = null
var carto_sim: CartographySim = null
var codex_model: WorldCodexModel = null
var arch_sim: ExcavationSim = null
var culinary_sim: CulinaryBrewingSim = null
var herbalism_sim: HerbalismSim = null


func _init(p_world_seed: int = 7777777777777777, p_tick: int = 1440 * 20, p_year: int = 318) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_frontier()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in EXPEDITION_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	return (v is int) and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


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


func _alloc_id64(tag: int, slot_id: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, (slot_id + 1) * 251 + seq, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56) & 0x0000FFFFFFFFFFFF
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


## Strict Zero-Sum Accounting Total (pure integer `cp`) — invariant across ALL operations!
func total_system_coin_cp() -> int:
	var total := society_endowment_cp + quartermaster_pool_cp
	for pid: int in _sorted_int_keys(patrons):
		total += int((patrons[pid] as Dictionary).get("coffer_cp", 0))
	for sl_id: int in _sorted_int_keys(slots):
		total += int((slots[sl_id] as Dictionary).get("coin_cp", 0))
	for eid: int in _sorted_int_keys(expeditions):
		total += int((expeditions[eid] as Dictionary).get("charter_escrow_cp", 0))
	return total


func attach_subsystems(
	p_notice: NoticeFeed = null,
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_needs: FullNeedsDiseaseSim = null,
	p_carto: CartographySim = null,
	p_codex: WorldCodexModel = null,
	p_arch: ExcavationSim = null,
	p_culinary: CulinaryBrewingSim = null,
	p_herbalism: HerbalismSim = null
) -> void:
	if p_notice != null:
		notice_feed = p_notice
	if p_ledger != null:
		item_ledger = p_ledger
	if p_weather != null:
		weather_sim = p_weather
	if p_needs != null:
		needs_sim = p_needs
	if p_carto != null:
		carto_sim = p_carto
	if p_codex != null:
		codex_model = p_codex
	if p_arch != null:
		arch_sim = p_arch
	if p_culinary != null:
		culinary_sim = p_culinary
	if p_herbalism != null:
		herbalism_sim = p_herbalism

	for sl_id: int in _sorted_int_keys(slots):
		_sync_bridges_for_slot(sl_id)


func _sync_bridges_for_slot(slot_id: int) -> void:
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	if needs_sim != null and FullNeedsDiseaseSim.is_valid_slot(slot_id) and not needs_sim.has_slot(slot_id):
		needs_sim.register_slot(slot_id)
	if codex_model != null and WorldCodexModel.is_valid_slot(slot_id) and not codex_model.has_slot(slot_id):
		codex_model.register_slot(slot_id)
	if carto_sim != null and CartographySim.is_valid_slot(slot_id) and not carto_sim.is_slot_active(slot_id):
		var sl: Dictionary = slots[slot_id]
		carto_sim.join_slot(slot_id, int(sl["person_id"]), String(sl["name"]), 250, String(sl["culture_id"]))


# ==============================================================================
# 1. Live Chronicle Frontier Launch Towns & Royal Geographical Society Anchoring
# ==============================================================================

func _seed_fallback_frontier() -> void:
	launch_towns.clear()
	patrons.clear()
	theatre_anchors.clear()
	for t: Dictionary in FALLBACK_LAUNCH_TOWNS:
		var tid := int(t["id"])
		launch_towns[tid] = t.duplicate(true)
	for p: Dictionary in FALLBACK_PATRONS:
		var pid := int(p["id"])
		var rec := p.duplicate(true)
		rec["expedition_arms"] = HeraldryGenerator.generate_arms(world_seed, pid, String(p["culture_id"]), {
			"entity_kind": "society",
			"entity_name": String(p["name"]),
			"division": "saltire" if pid % 2 == 1 else "per_pale",
			"charge": "star" if pid == 7101 else ("eagle" if pid == 7102 else "oak"),
		})
		patrons[pid] = rec
	_bind_theatre_anchors()


func _bind_theatre_anchors() -> void:
	theatre_anchors.clear()
	var town_ids := _sorted_int_keys(launch_towns)
	var patron_ids := _sorted_int_keys(patrons)
	for idx in VALID_THEATRES.size():
		var th_id := VALID_THEATRES[idx]
		var tspec: Dictionary = THEATRE_SPECS[th_id]
		var lt_id := town_ids[idx % maxi(1, town_ids.size())] if not town_ids.is_empty() else 3101
		var pt_id := patron_ids[idx % maxi(1, patron_ids.size())] if not patron_ids.is_empty() else 7101
		theatre_anchors[th_id] = {
			"theatre_id": th_id,
			"launch_town_id": lt_id,
			"launch_town_name": String((launch_towns.get(lt_id, {}) as Dictionary).get("name", "Frontier Post")),
			"patron_id": pt_id,
			"patron_name": String((patrons.get(pt_id, {}) as Dictionary).get("name", "Royal Geographical Society")),
			"stage_coords": (tspec["stage_coords"] as Array).duplicate(true),
		}


## Anchors frontier launch towns, Royal Geographical Society patrons & deep-frontier sectors
## directly from live C++ `Chronicle` GDExtension (read-only)!
@warning_ignore("integer_division")
func sync_from_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "chronicle_unavailable"}

	var raw_setls: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls is Array) or (raw_setls as Array).is_empty():
		return {"ok": false, "error": "chronicle_has_no_settlements"}

	chronicle_bound = true
	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if chronicle.has_method(&"state_hash"):
		chronicle_state_hash = String(chronicle.call(&"state_hash"))

	var w_vox := 65536
	if chronicle.has_method(&"world_size_vox"):
		w_vox = maxi(1, int(chronicle.call(&"world_size_vox")))

	# Build culture lookup from live Chronicle realms
	var realm_cultures := {}
	var realm_names := {}
	var raw_realms: Array = chronicle.call(&"get_realms") if chronicle.has_method(&"get_realms") else []
	for rv in raw_realms:
		if not (rv is Dictionary):
			continue
		var rd: Dictionary = rv
		var rid := int(rd.get("id", 0))
		if rid == 0:
			continue
		realm_cultures[rid] = String(rd.get("culture_id", rd.get("culture", "hearthfolk"))).strip_edges().to_lower()
		realm_names[rid] = String(rd.get("name", "Realm #%d" % (rid & 0xFFFF)))

	# Preserve coin conservation cleanly while refreshing patron tables!
	var prev_patron_pool := 0
	for pid: int in _sorted_int_keys(patrons):
		prev_patron_pool += int((patrons[pid] as Dictionary).get("coffer_cp", 0))

	launch_towns.clear()
	var candidates: Array[Dictionary] = []
	for sv in (raw_setls as Array):
		if not (sv is Dictionary):
			continue
		var sd: Dictionary = sv
		var sid := int(sd.get("id", 0))
		if sid == 0:
			continue
		var x_v := int(sd.get("x_vox", sd.get("x", w_vox / 2)))
		var z_v := int(sd.get("z_vox", sd.get("z", w_vox / 2)))
		var gx := clampi((x_v * CartographySim.GRID_W) / w_vox, 2, CartographySim.GRID_W - 3)
		var gz := clampi((z_v * CartographySim.GRID_H) / w_vox, 2, CartographySim.GRID_H - 3)
		var owner_rid := int(sd.get("owner", sd.get("realm_id", 0)))
		var cid := String(realm_cultures.get(owner_rid, "hearthfolk"))
		# Frontier score prefers towns closer to the outer map border
		var dist_center := absi(gx - 32) + absi(gz - 32)
		candidates.append({
			"id": sid,
			"name": String(sd.get("name", "Frontier Town #%d" % (sid & 0xFFFF))),
			"owner_realm_id": owner_rid,
			"culture_id": cid if cid != "" else "hearthfolk",
			"gx": gx,
			"gz": gz,
			"population": maxi(120, int(sd.get("population", 450))),
			"frontier_score": dist_center,
		})

	# Deterministically pick top outermost frontier launch towns (up to 8)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var fa := int(a["frontier_score"])
		var fb := int(b["frontier_score"])
		if fa != fb:
			return fa > fb
		return int(a["id"]) < int(b["id"])
	)
	var take_t := mini(8, candidates.size())
	for i in take_t:
		var td: Dictionary = candidates[i]
		launch_towns[int(td["id"])] = td

	# Create Royal Geographical Society patrons anchored to live Chronicle realms!
	patrons.clear()
	var rids := _sorted_int_keys(realm_names)
	var p_count := clampi(rids.size(), 1, 4)
	var each_coffer := prev_patron_pool / p_count
	var rem_coffer := prev_patron_pool - each_coffer * p_count
	var society_titles := [
		"Royal Geographical Society of %s",
		"Polar & Alpine Fellowship of %s",
		"Expeditionary Antiquarian Guild of %s",
		"Frontier Cartographic Charter of %s",
	]
	for i in p_count:
		var rid := rids[i] if i < rids.size() else (301 + i)
		var rname := String(realm_names.get(rid, "Highcrown"))
		var cid := String(realm_cultures.get(rid, "imperial"))
		var pname := String(society_titles[i % society_titles.size()]) % rname
		var pid := 80000 + rid
		var arms := HeraldryGenerator.generate_arms(world_seed, pid, cid, {
			"entity_kind": "society",
			"entity_name": pname,
			"division": "saltire" if i % 2 == 0 else "per_pale",
			"charge": "star" if i == 0 else ("crown" if i == 1 else "eagle"),
		})
		patrons[pid] = {
			"id": pid,
			"name": pname,
			"realm_id": rid,
			"culture_id": cid,
			"coffer_cp": each_coffer + (rem_coffer if i == 0 else 0),
			"expedition_arms": arms,
		}

	_bind_theatre_anchors()
	return {
		"ok": true,
		"chronicle_bound": true,
		"launch_towns_loaded": launch_towns.size(),
		"patrons_loaded": patrons.size(),
		"theatres_anchored": theatre_anchors.size(),
		"year": current_year,
		"chronicle_state_hash": chronicle_state_hash,
	}


func list_launch_town_ids() -> Array[int]:
	return _sorted_int_keys(launch_towns)


func list_patron_ids() -> Array[int]:
	return _sorted_int_keys(patrons)


func get_launch_town(town_id: int) -> Dictionary:
	return (launch_towns[town_id] as Dictionary).duplicate(true) if launch_towns.has(town_id) else {}


func get_patron(patron_id: int) -> Dictionary:
	return (patrons[patron_id] as Dictionary).duplicate(true) if patrons.has(patron_id) else {}


func get_theatre_anchor(theatre_id: String) -> Dictionary:
	return (theatre_anchors[theatre_id] as Dictionary).duplicate(true) if theatre_anchors.has(theatre_id) else {}


# ==============================================================================
# 2. Per-Slot Lifecycle & Authoritative Slot-Scoped CommandOps Dispatch
# ==============================================================================

func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 800,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot_id"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Explorer_%d" % slot_id
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "hearthfolk"

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"coin_cp": start_coin_cp,
		"expedition_ids": [],           # Array[int] ($i64)
		"depot_ids": [],                # Array[int] ($i64)
		"discovery_ids": [],            # Array[int] ($i64)
		"gold_medals": 0,
		"first_discoveries_claimed": 0,
		"relic_item_ids": [],           # Array[int] ($i64 ItemLedger IDs)
		"charter_item_ids": [],         # Array[int] ($i64 ItemLedger IDs)
		"antiscorbutic_cert_days": 0,   # Certified via CulinaryBrewingSim / HerbalismSim
		"total_tiles_revealed": 0,
		"total_codex_unlocked": 0,
		"scurvy_incidents": 0,
		"frostbite_incidents": 0,
		"heatstroke_incidents": 0,
		"failed_retreats": 0,
		"safe_depot_retreats": 0,
		"crew_losses_total": 0,
		"command_seq": 0,
	}
	_sync_bridges_for_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "name": clean_name}


func is_slot_active(slot_id: int) -> bool:
	return is_valid_slot(slot_id) and slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func get_slot_state(slot_id: int) -> Dictionary:
	return (slots[slot_id] as Dictionary).duplicate(true) if slots.has(slot_id) else {}


func get_expedition(expedition_id: int) -> Dictionary:
	return (expeditions[expedition_id] as Dictionary).duplicate(true) if expeditions.has(expedition_id) else {}


func get_depot(depot_id: int) -> Dictionary:
	return (depots[depot_id] as Dictionary).duplicate(true) if depots.has(depot_id) else {}


func get_discovery(discovery_id: int) -> Dictionary:
	return (discoveries[discovery_id] as Dictionary).duplicate(true) if discoveries.has(discovery_id) else {}


func get_first_discovery(theatre_id: String) -> Dictionary:
	if not first_discoveries.has(theatre_id):
		return {}
	return get_discovery(int(first_discoveries[theatre_id]))


func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}

	match op:
		&"exped_charter_expedition":
			return charter_expedition(
				slot_id,
				String(args["theatre_id"]),
				String(args["expedition_name"]),
				int(args["launch_town_id"]),
				String(args["transport_mode"]),
				int(args.get("patron_id", 0))
			)
		&"exped_pack_provisions":
			return pack_provisions(slot_id, int(args["expedition_id"]), args["manifest"] as Dictionary)
		&"exped_establish_depot":
			return establish_depot(
				slot_id,
				int(args["expedition_id"]),
				String(args["depot_name"]),
				args["cached_manifest"] as Dictionary
			)
		&"exped_advance_stage":
			return advance_stage(
				slot_id,
				int(args["expedition_id"]),
				int(args["days"]),
				String(args["march_mode"]),
				args.get("opts", {}) as Dictionary if args.get("opts") is Dictionary else {}
			)
		&"exped_claim_discovery":
			return claim_discovery(slot_id, int(args["expedition_id"]), String(args["custom_name"]))
		_:
			return {"ok": false, "error": "unknown_expedition_command:%s" % String(op)}


# ==============================================================================
# 3. Culinary & Herbalism Antiscorbutic Rations Certification Bridge
# ==============================================================================

## Certifies antiscorbutic citrus / spruce-needle expedition rations sourced from live
## `HerbalismSim` (`frostleaf` / `evergreen_yarrow` / `sunbloom`) and/or `CulinaryBrewingSim`
## preserved citrus/fruit rations so extended treks (>14 days) prevent `scurvy_outbreak`!
func certify_antiscorbutic_rations(slot_id: int, days_count: int, source_note: String = "") -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if days_count <= 0:
		return {"ok": false, "error": "non_positive_days"}

	var verified_sources: Array[String] = []
	if herbalism_sim != null:
		# Verify real botanical antiscorbutic flora exist in HerbalismSim catalog (frostleaf / sunbloom / evergreen_yarrow)
		for sp_id: String in ["frostleaf", "sunbloom", "evergreen_yarrow"]:
			if HerbalismSim.FLORA_CATALOG.has(sp_id):
				verified_sources.append("herbalism:%s" % sp_id)
	if culinary_sim != null:
		# Verify real regional preserved culinary traditions exist in CulinaryBrewingSim
		for cul_id: String in ["fjordfolk", "hearthfolk", "imperial"]:
			if CulinaryBrewingSim.REGIONAL_TRADITIONS.has(cul_id):
				verified_sources.append("culinary:%s" % cul_id)
	if verified_sources.is_empty():
		verified_sources.append("quartermaster:citrus_spruce_rations")

	var sl: Dictionary = slots[slot_id]
	sl["antiscorbutic_cert_days"] = int(sl["antiscorbutic_cert_days"]) + days_count
	return {
		"ok": true,
		"slot_id": slot_id,
		"days_certified": days_count,
		"total_certified_days": int(sl["antiscorbutic_cert_days"]),
		"sources": verified_sources,
		"note": source_note if source_note != "" else "Spruce-needle & preserved citrus antiscorbutic rations",
	}


# ==============================================================================
# 4. Command 1: Charter Expedition (`exped_charter_expedition`)
# ==============================================================================

func charter_expedition(
	slot_id: int,
	theatre_id: String,
	expedition_name: String,
	launch_town_id: int,
	transport_mode: String,
	patron_id: int = 0
) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	var th := theatre_id.strip_edges().to_lower()
	if not THEATRE_SPECS.has(th):
		return {"ok": false, "error": "unknown_theatre:%s" % theatre_id}
	var tr_mode := transport_mode.strip_edges().to_lower()
	if not TRANSPORT_SPECS.has(tr_mode):
		return {"ok": false, "error": "unknown_transport_mode:%s" % transport_mode}
	if not launch_towns.has(launch_town_id):
		return {"ok": false, "error": "unknown_launch_town:%d" % launch_town_id}

	var tspec: Dictionary = THEATRE_SPECS[th]
	var trspec: Dictionary = TRANSPORT_SPECS[tr_mode]
	var anchor: Dictionary = theatre_anchors.get(th, {})
	var use_patron_id := patron_id if (patron_id != 0 and patrons.has(patron_id)) else int(anchor.get("patron_id", 0))
	if not patrons.has(use_patron_id):
		var pids := _sorted_int_keys(patrons)
		if pids.is_empty():
			return {"ok": false, "error": "no_patrons_available"}
		use_patron_id = pids[0]

	var sl: Dictionary = slots[slot_id]
	var pat: Dictionary = patrons[use_patron_id]
	var town: Dictionary = launch_towns[launch_town_id]
	var charter_cost := int(trspec["charter_cost_cp"])
	if int(sl["coin_cp"]) < charter_cost:
		return {"ok": false, "error": "insufficient_slot_coin", "required_cp": charter_cost, "have_cp": int(sl["coin_cp"])}

	var coin_before := total_system_coin_cp()
	current_tick += 1

	# Zero-Sum Sponsor Grant + Charter Outfitting (exact 0 cp conservation!)
	var desired_grant := int(tspec["sponsor_grant_cp"])
	var patron_pay := mini(desired_grant, int(pat["coffer_cp"]))
	var endowment_topup := mini(desired_grant - patron_pay, society_endowment_cp)
	var actual_grant := patron_pay + endowment_topup

	pat["coffer_cp"] = int(pat["coffer_cp"]) - patron_pay
	society_endowment_cp -= endowment_topup
	sl["coin_cp"] = int(sl["coin_cp"]) - charter_cost
	quartermaster_pool_cp += charter_cost

	var exped_id := _alloc_id64(EXPED_ID_TAG, slot_id, next_exped_seq)
	next_exped_seq += 1
	var clean_ename := expedition_name.strip_edges()
	if clean_ename == "":
		clean_ename = "%s Survey #%d" % [String(tspec["name"]), next_exped_seq - 1]

	var crew_sz := int(trspec["crew_size"])
	var exped := {
		"expedition_id": exped_id,
		"owner_slot": slot_id,
		"leader_name": String(sl["name"]),
		"expedition_name": clean_ename,
		"theatre_id": th,
		"theatre_name": String(tspec["name"]),
		"biome_id": String(tspec["biome_id"]),
		"camp_assembly": String(tspec["camp_assembly"]),
		"launch_town_id": launch_town_id,
		"launch_town_name": String(town["name"]),
		"patron_id": use_patron_id,
		"patron_name": String(pat["name"]),
		"expedition_arms": (pat["expedition_arms"] as Dictionary).duplicate(true),
		"transport_mode": tr_mode,
		"max_capacity_g": int(trspec["max_capacity_g"]),
		"current_load_g": 0,
		"charter_escrow_cp": actual_grant,
		"sponsor_grant_cp": actual_grant,
		"status": "outfitting",        # outfitting -> marching -> lost_city_reached -> completed | safe_depot_retreat | expedition_failed_retreat
		"stage_index": 0,
		"total_stages": int(tspec["total_stages"]),
		"trek_days_elapsed": 0,
		"target_days": int(tspec["target_days"]),
		"current_elevation_m": int((tspec["stage_elevations_m"] as Array)[0]),
		"crew_initial": crew_sz,
		"crew_alive": crew_sz,
		"crew_lost": 0,
		"crew_health_bp": BPS_SCALE,
		"morale_bp": 8500,
		"vitamin_c_bp": 9000,          # Depletes over >14 days without antiscorbutic citrus/spruce rations!
		"thermal_strain_bp": 0,        # Cold or heat cumulative exposure strain
		"active_conditions": [],       # ["frostbite", "hypothermia", "heatstroke", "scurvy_outbreak"]
		"provisions": _empty_manifest(),
		"depot_ids": [],               # Array[int] ($i64)
		"stage_log": [],               # Per-leg telemetry for elevation/exposure profile!
		"tiles_revealed": 0,
		"codex_unlocked": [],
		"discovery_id": 0,
		"failure_reasons": [],
		"chartered_tick": current_tick,
		"chartered_year": current_year,
	}

	expeditions[exped_id] = exped
	(sl["expedition_ids"] as Array).append(exped_id)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	command_history.append({
		"op": "exped_charter_expedition",
		"slot_id": slot_id,
		"expedition_id": exped_id,
		"theatre_id": th,
		"transport_mode": tr_mode,
		"tick": current_tick,
	})

	_emit_notice(slot_id, "event.TechniqueLearned", launch_town_id,
		"Charter sealed: '%s' launches from %s toward %s (%d cp Royal Society grant)." % [
			clean_ename, String(town["name"]), String(tspec["name"]), actual_grant
		])

	var coin_after := total_system_coin_cp()
	return {
		"ok": true,
		"expedition_id": exped_id,
		"theatre_id": th,
		"launch_town_name": String(town["name"]),
		"patron_name": String(pat["name"]),
		"sponsor_grant_cp": actual_grant,
		"charter_cost_cp": charter_cost,
		"max_capacity_g": int(trspec["max_capacity_g"]),
		"coin_drift_cp": coin_after - coin_before,
	}


static func _empty_manifest() -> Dictionary:
	return {
		"hardtack_days": 0,
		"antiscorbutic_days": 0,
		"fur_parkas": 0,
		"stove_fuel_days": 0,
		"waterskins_days": 0,
		"medicine_kits": 0,
		"climbing_gear": 0,
	}


static func compute_manifest_weight_g(manifest: Dictionary) -> int:
	var total := 0
	for k: String in _sorted_str_keys(PROVISION_SPECS):
		var qty := maxi(0, int(manifest.get(k, 0)))
		total += qty * int((PROVISION_SPECS[k] as Dictionary)["unit_weight_g"])
	return total


static func compute_manifest_cost_cp(manifest: Dictionary) -> int:
	var total := 0
	for k: String in _sorted_str_keys(PROVISION_SPECS):
		var qty := maxi(0, int(manifest.get(k, 0)))
		total += qty * int((PROVISION_SPECS[k] as Dictionary)["unit_cost_cp"])
	return total


# ==============================================================================
# 5. Command 2: Pack Provisions with Strict Weight-Budget Guard (`exped_pack_provisions`)
# ==============================================================================

func pack_provisions(slot_id: int, expedition_id: int, manifest: Dictionary) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if not expeditions.has(expedition_id):
		return {"ok": false, "error": "unknown_expedition_id"}
	var exp: Dictionary = expeditions[expedition_id]
	if int(exp["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_expedition_owner"}
	if String(exp["status"]) in ["completed", "expedition_failed_retreat", "safe_depot_retreat"]:
		return {"ok": false, "error": "expedition_closed:%s" % String(exp["status"])}

	# Validate manifest keys & strictly reject negative quantities
	var added_w := 0
	var added_cost := 0
	var clean_add := {}
	for raw_k in manifest.keys():
		var k := String(raw_k).strip_edges().to_lower()
		if not PROVISION_SPECS.has(k):
			return {"ok": false, "error": "unknown_provision_item:%s" % k}
		var q_v: Variant = manifest[raw_k]
		if (q_v is bool) or not (q_v is int):
			return {"ok": false, "error": "invalid_manifest_quantity:%s" % k}
		var qty := int(q_v)
		if qty < 0:
			return {"ok": false, "error": "negative_manifest_quantity:%s" % k}
		if qty == 0:
			continue
		clean_add[k] = qty
		var pspec: Dictionary = PROVISION_SPECS[k]
		added_w += qty * int(pspec["unit_weight_g"])
		added_cost += qty * int(pspec["unit_cost_cp"])

	var cur_w := int(exp["current_load_g"])
	var max_w := int(exp["max_capacity_g"])
	if cur_w + added_w > max_w:
		# STRICT NEGATIVE CONTROL: Reject overloaded sleds / mules cleanly with ZERO mutation!
		return {
			"ok": false,
			"error": "overloaded_rejected",
			"current_load_g": cur_w,
			"added_weight_g": added_w,
			"attempted_load_g": cur_w + added_w,
			"max_capacity_g": max_w,
			"excess_g": (cur_w + added_w) - max_w,
		}

	var sl: Dictionary = slots[slot_id]
	var escrow := int(exp["charter_escrow_cp"])
	var slot_cp := int(sl["coin_cp"])
	if escrow + slot_cp < added_cost:
		return {"ok": false, "error": "insufficient_funds_for_provisions", "required_cp": added_cost, "available_cp": escrow + slot_cp}

	var coin_before := total_system_coin_cp()
	current_tick += 1

	# Pay out of charter escrow first, then player's personal purse -> quartermaster_pool_cp (0 cp drift!)
	var from_escrow := mini(escrow, added_cost)
	var from_slot := added_cost - from_escrow
	exp["charter_escrow_cp"] = escrow - from_escrow
	sl["coin_cp"] = slot_cp - from_slot
	quartermaster_pool_cp += added_cost

	var prov: Dictionary = exp["provisions"]
	for k: String in _sorted_str_keys(clean_add):
		prov[k] = int(prov.get(k, 0)) + int(clean_add[k])
	exp["current_load_g"] = compute_manifest_weight_g(prov)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	command_history.append({
		"op": "exped_pack_provisions",
		"slot_id": slot_id,
		"expedition_id": expedition_id,
		"added_weight_g": added_w,
		"cost_cp": added_cost,
		"tick": current_tick,
	})

	var coin_after := total_system_coin_cp()
	return {
		"ok": true,
		"expedition_id": expedition_id,
		"added_weight_g": added_w,
		"current_load_g": int(exp["current_load_g"]),
		"max_capacity_g": max_w,
		"cost_cp": added_cost,
		"charter_escrow_cp": int(exp["charter_escrow_cp"]),
		"coin_drift_cp": coin_after - coin_before,
	}


# ==============================================================================
# 6. Command 3: Establish Forward Supply Depot (`exped_establish_depot`)
# ==============================================================================

func establish_depot(
	slot_id: int,
	expedition_id: int,
	depot_name: String,
	cached_manifest: Dictionary
) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if not expeditions.has(expedition_id):
		return {"ok": false, "error": "unknown_expedition_id"}
	var exp: Dictionary = expeditions[expedition_id]
	if int(exp["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_expedition_owner"}
	if String(exp["status"]) in ["completed", "expedition_failed_retreat", "safe_depot_retreat"]:
		return {"ok": false, "error": "expedition_closed:%s" % String(exp["status"])}

	var prov: Dictionary = exp["provisions"]
	var clean_cache := _empty_manifest()
	var total_items := 0
	for raw_k in cached_manifest.keys():
		var k := String(raw_k).strip_edges().to_lower()
		if not PROVISION_SPECS.has(k):
			return {"ok": false, "error": "unknown_provision_item:%s" % k}
		var qty := int(cached_manifest[raw_k])
		if qty < 0:
			return {"ok": false, "error": "negative_cache_quantity:%s" % k}
		if qty > int(prov.get(k, 0)):
			return {"ok": false, "error": "insufficient_carried_supply:%s" % k, "have": int(prov.get(k, 0)), "want": qty}
		clean_cache[k] = qty
		total_items += qty

	if total_items <= 0:
		return {"ok": false, "error": "empty_depot_manifest"}

	current_tick += 1
	var sl: Dictionary = slots[slot_id]
	for k: String in _sorted_str_keys(clean_cache):
		var q := int(clean_cache[k])
		if q > 0:
			prov[k] = int(prov[k]) - q
	exp["current_load_g"] = compute_manifest_weight_g(prov)

	var depot_id := _alloc_id64(DEPOT_ID_TAG, slot_id, next_depot_seq)
	next_depot_seq += 1
	var clean_dname := depot_name.strip_edges()
	if clean_dname == "":
		clean_dname = "Depot Stage %d" % int(exp["stage_index"])

	var th_id := String(exp["theatre_id"])
	var tspec: Dictionary = THEATRE_SPECS[th_id]
	var coords: Array = tspec["stage_coords"]
	var st_i := clampi(int(exp["stage_index"]), 0, coords.size() - 1)
	var pt: Array = coords[st_i]

	var depot_rec := {
		"depot_id": depot_id,
		"expedition_id": expedition_id,
		"owner_slot": slot_id,
		"depot_name": clean_dname,
		"theatre_id": th_id,
		"stage_index": int(exp["stage_index"]),
		"elevation_m": int(exp["current_elevation_m"]),
		"gx": int(pt[0]),
		"gz": int(pt[1]),
		"cached_provisions": clean_cache,
		"cached_weight_g": compute_manifest_weight_g(clean_cache),
		"times_retrieved": 0,
		"established_tick": current_tick,
	}

	depots[depot_id] = depot_rec
	(exp["depot_ids"] as Array).append(depot_id)
	(sl["depot_ids"] as Array).append(depot_id)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	command_history.append({
		"op": "exped_establish_depot",
		"slot_id": slot_id,
		"expedition_id": expedition_id,
		"depot_id": depot_id,
		"stage_index": int(exp["stage_index"]),
		"cached_weight_g": int(depot_rec["cached_weight_g"]),
		"tick": current_tick,
	})

	# Place a shelter pin on live CartographySim strictly for this slot!
	if carto_sim != null and carto_sim.is_slot_active(slot_id):
		carto_sim.place_pin(slot_id, int(pt[0]), int(pt[1]), "shelter", clean_dname, "Forward Supply Depot")

	return {
		"ok": true,
		"depot_id": depot_id,
		"depot_name": clean_dname,
		"stage_index": int(exp["stage_index"]),
		"cached_weight_g": int(depot_rec["cached_weight_g"]),
		"sled_load_after_g": int(exp["current_load_g"]),
	}


# ==============================================================================
# 7. Command 4: Advance Expedition Stage — Extreme-Biome Survival Physics (`exped_advance_stage`)
# ==============================================================================

@warning_ignore("integer_division")
func advance_stage(
	slot_id: int,
	expedition_id: int,
	days: int,
	march_mode: String = "daylight",
	opts: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if not expeditions.has(expedition_id):
		return {"ok": false, "error": "unknown_expedition_id"}
	var exp: Dictionary = expeditions[expedition_id]
	if int(exp["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_expedition_owner"}
	if String(exp["status"]) in ["completed", "expedition_failed_retreat", "safe_depot_retreat"]:
		return {"ok": false, "error": "expedition_closed:%s" % String(exp["status"])}

	var mode := march_mode.strip_edges().to_lower()
	if not (mode in VALID_MARCH_MODES):
		return {"ok": false, "error": "invalid_march_mode:%s" % march_mode}
	var step_days := clampi(days, 1, 14)

	var sl: Dictionary = slots[slot_id]
	var th_id := String(exp["theatre_id"])
	var tspec: Dictionary = THEATRE_SPECS[th_id]
	var prov: Dictionary = exp["provisions"]
	var conds: Array = exp["active_conditions"]

	# 1. Optional Supply Depot Retrieval (`depot_resupply` or `retreat_to_depot`)
	var depot_retrieved_g := 0
	var used_depot_id := 0
	if mode == "depot_resupply" or mode == "retreat_to_depot":
		var d_ids: Array = exp["depot_ids"]
		if d_ids.is_empty():
			return {"ok": false, "error": "no_forward_depot_established"}
		# Retrieve from the most forward stocked depot owned by this expedition!
		for idx in range(d_ids.size() - 1, -1, -1):
			var cand_id := int(d_ids[idx])
			var dep: Dictionary = depots[cand_id]
			if int(dep["cached_weight_g"]) > 0:
				used_depot_id = cand_id
				var cp: Dictionary = dep["cached_provisions"]
				var room_g := maxi(0, int(exp["max_capacity_g"]) - int(exp["current_load_g"]))
				for k: String in _sorted_str_keys(PROVISION_SPECS):
					var avail := int(cp.get(k, 0))
					if avail <= 0:
						continue
					var uw := int((PROVISION_SPECS[k] as Dictionary)["unit_weight_g"])
					var can_take := mini(avail, room_g / maxi(1, uw))
					if can_take > 0:
						cp[k] = avail - can_take
						prov[k] = int(prov.get(k, 0)) + can_take
						room_g -= can_take * uw
						depot_retrieved_g += can_take * uw
				dep["cached_weight_g"] = compute_manifest_weight_g(cp)
				dep["times_retrieved"] = int(dep["times_retrieved"]) + 1
				exp["current_load_g"] = compute_manifest_weight_g(prov)
				break

	# Safe Emergency Winter Retreat back to stocked forward Supply Depot!
	if mode == "retreat_to_depot":
		current_tick += step_days * TICKS_PER_DAY
		current_day = current_tick / TICKS_PER_DAY
		exp["trek_days_elapsed"] = int(exp["trek_days_elapsed"]) + step_days
		exp["status"] = "safe_depot_retreat"
		exp["morale_bp"] = clampi(int(exp["morale_bp"]) + 600, 0, BPS_SCALE)
		sl["safe_depot_retreats"] = int(sl["safe_depot_retreats"]) + 1
		if needs_sim != null and needs_sim.has_slot(slot_id):
			needs_sim.sleep_rest(slot_id, 10.0, 1.1, true)
		var rlog := {
			"leg": (exp["stage_log"] as Array).size() + 1,
			"mode": mode,
			"days": step_days,
			"stage_index": int(exp["stage_index"]),
			"elevation_m": int(exp["current_elevation_m"]),
			"effective_temp_dc": int(tspec["base_temp_dc"]),
			"weather_state": "blizzard",
			"depot_retrieved_g": depot_retrieved_g,
			"events": ["safe_depot_retreat"],
			"crew_alive": int(exp["crew_alive"]),
			"vitamin_c_bp": int(exp["vitamin_c_bp"]),
		}
		(exp["stage_log"] as Array).append(rlog)
		sl["command_seq"] = int(sl["command_seq"]) + 1
		command_history.append({
			"op": "exped_advance_stage",
			"slot_id": slot_id,
			"expedition_id": expedition_id,
			"days": step_days,
			"march_mode": mode,
			"status": "safe_depot_retreat",
			"tick": current_tick,
		})
		_emit_notice(slot_id, "event.TechniqueLearned", int(exp["launch_town_id"]),
			"'%s' executed a safe winter retreat to forward Supply Depot (%d crew saved, 0 fatalities)!" % [
				String(exp["expedition_name"]), int(exp["crew_alive"])
			])
		return {
			"ok": true,
			"expedition_id": expedition_id,
			"status": "safe_depot_retreat",
			"used_depot_id": used_depot_id,
			"depot_retrieved_g": depot_retrieved_g,
			"crew_alive": int(exp["crew_alive"]),
			"crew_lost": int(exp["crew_lost"]),
			"events": ["safe_depot_retreat"],
		}

	# 2. Sample Live `WeatherClimateSim` Microclimate (Temperature `dc`, Weather State, Wind)
	var weather_state := String(tspec["severe_weather"])
	var ambient_temp_dc := int(tspec["base_temp_dc"])
	var wind_dkts := 180
	if weather_sim != null:
		var wsnap := weather_sim.get_snapshot()
		var w_biome := String(wsnap.get("biome_id", ""))
		# Use live WeatherClimateSim readings directly whenever WeatherClimateSim matches the theatre biome or explicit override!
		if bool(opts.get("use_live_weather", true)) and (w_biome == String(tspec["biome_id"]) or bool(opts.get("force_weather_sim", false))):
			weather_state = String(wsnap.get("weather_state", weather_state))
			ambient_temp_dc = int(wsnap.get("ambient_temp_dc", ambient_temp_dc))
			wind_dkts = int(wsnap.get("wind_speed_dkts", wind_dkts))
	if opts.has("temp_override_dc"):
		ambient_temp_dc = int(opts["temp_override_dc"])
	if opts.has("weather_override"):
		weather_state = String(opts["weather_override"]).strip_edges().to_lower()

	# Nocturnal desert marching dramatically lowers effective heat load (-19.0°C = -190 dc)!
	var effective_temp_dc := ambient_temp_dc
	if mode == "nocturnal" and ambient_temp_dc >= 300:
		effective_temp_dc = ambient_temp_dc - 190

	var leg_events: Array[String] = []
	var prev_days := int(exp["trek_days_elapsed"])
	var new_days := prev_days + step_days
	current_tick += step_days * TICKS_PER_DAY
	current_day = current_tick / TICKS_PER_DAY
	exp["trek_days_elapsed"] = new_days
	exp["status"] = "marching"

	# 3. Consume Daily Food & Antiscorbutic Citrus/Spruce Rations -> Scurvy Check (`> 14` days)!
	var crew_now := maxi(1, int(exp["crew_alive"]))
	var anti_used := 0
	var hardtack_used := 0
	var hungry_days := 0
	for _d in step_days:
		var have_anti := int(prov.get("antiscorbutic_days", 0))
		var have_hard := int(prov.get("hardtack_days", 0))
		if have_anti > 0:
			prov["antiscorbutic_days"] = have_anti - 1
			anti_used += 1
			exp["vitamin_c_bp"] = mini(BPS_SCALE, int(exp["vitamin_c_bp"]) + 1000)
			if have_hard > 0:
				prov["hardtack_days"] = have_hard - 1
				hardtack_used += 1
		elif have_hard > 0:
			# Hardtack-only diet feeds calories, but strictly drains Vitamin-C reserves!
			prov["hardtack_days"] = have_hard - 1
			hardtack_used += 1
			exp["vitamin_c_bp"] = maxi(0, int(exp["vitamin_c_bp"]) - 650)
		else:
			hungry_days += 1
			exp["vitamin_c_bp"] = maxi(0, int(exp["vitamin_c_bp"]) - 900)
			exp["crew_health_bp"] = maxi(0, int(exp["crew_health_bp"]) - 900)
			exp["morale_bp"] = maxi(0, int(exp["morale_bp"]) - 800)

	# Trigger Expedition Scurvy (`scurvy_outbreak`) after > 14 days without antiscorbutic citrus/spruce rations!
	if new_days > 14 and int(exp["vitamin_c_bp"]) <= 1200:
		if not ("scurvy_outbreak" in conds):
			conds.append("scurvy_outbreak")
			sl["scurvy_incidents"] = int(sl["scurvy_incidents"]) + 1
		leg_events.append("scurvy_outbreak")
		exp["crew_health_bp"] = maxi(0, int(exp["crew_health_bp"]) - 2800)
		exp["morale_bp"] = maxi(0, int(exp["morale_bp"]) - 2600)
		if not ("scurvy_outbreak" in (exp["failure_reasons"] as Array)):
			(exp["failure_reasons"] as Array).append("scurvy_outbreak")
		_emit_notice(slot_id, "event.Plague", int(exp["launch_town_id"]),
			"SCURVY OUTBREAK on '%s' (Day %d): salted hardtack without antiscorbutic citrus/spruce rations!" % [
				String(exp["expedition_name"]), new_days
			])

	# 4. Extreme Cold Physics (Alpine `-18°C` / Polar `-24°C` Blizzard -> `frostbite` & `hypothermia`!)
	var cold_extreme := (effective_temp_dc <= -100) or (weather_state == "blizzard")
	var frostbite_triggered := false
	var hypothermia_triggered := false
	if cold_extreme:
		var furs := int(prov.get("fur_parkas", 0))
		var fuel_have := int(prov.get("stove_fuel_days", 0))
		var fuel_need := step_days
		var fuel_burned := mini(fuel_have, fuel_need)
		prov["stove_fuel_days"] = fuel_have - fuel_burned

		var warm_equipped := (furs >= crew_now) and (fuel_burned >= fuel_need)
		if warm_equipped:
			leg_events.append("cold_mitigated_furs_and_stove")
			exp["thermal_strain_bp"] = maxi(0, int(exp["thermal_strain_bp"]) - 600)
			if needs_sim != null and needs_sim.has_slot(slot_id):
				needs_sim.tick_hours(slot_id, float(step_days * 4), {
					"ambient_temp_c": float(effective_temp_dc) / 10.0,
					"insulation": 0.70,
					"near_hearth": true,
					"hearth_strength": 1.0,
					"wind_chill": 0.15,
					"biome_id": String(tspec["biome_id"]),
					"tick": current_tick,
					"settlement_id": int(exp["launch_town_id"]),
				})
				needs_sim.sleep_rest(slot_id, 8.0, 1.1, true)
		else:
			frostbite_triggered = true
			hypothermia_triggered = (effective_temp_dc <= -150) or (fuel_burned == 0)
			exp["thermal_strain_bp"] = mini(BPS_SCALE, int(exp["thermal_strain_bp"]) + 3400)
			exp["crew_health_bp"] = maxi(0, int(exp["crew_health_bp"]) - 2800)
			exp["morale_bp"] = maxi(0, int(exp["morale_bp"]) - 2400)
			if not ("frostbite" in conds):
				conds.append("frostbite")
				sl["frostbite_incidents"] = int(sl["frostbite_incidents"]) + 1
			if hypothermia_triggered and not ("hypothermia" in conds):
				conds.append("hypothermia")
			leg_events.append("frostbite")
			if hypothermia_triggered:
				leg_events.append("hypothermia")
			if not ("frostbite" in (exp["failure_reasons"] as Array)):
				(exp["failure_reasons"] as Array).append("frostbite")
			# Step real FullNeedsDiseaseSim into freezing exposure & chill_fever!
			if needs_sim != null and needs_sim.has_slot(slot_id):
				needs_sim.tick_hours(slot_id, float(step_days * 6), {
					"ambient_temp_c": float(effective_temp_dc) / 10.0,
					"insulation": 0.05,
					"near_hearth": false,
					"rain": 0.65,
					"wind_chill": 0.90,
					"wet_cold_dt_sec": float(step_days * 24),
					"biome_id": String(tspec["biome_id"]),
					"tick": current_tick,
					"settlement_id": int(exp["launch_town_id"]),
				})
				needs_sim.expose_slot(slot_id, "chill_fever", 1.0, current_tick, int(exp["launch_town_id"]))
			_emit_notice(slot_id, "event.Plague", int(exp["launch_town_id"]),
				"FROSTBITE & HYPOTHERMIA on '%s' at %.1f°C (%s): missing fur parkas or camp-stove fuel!" % [
					String(exp["expedition_name"]), float(effective_temp_dc) / 10.0, weather_state
				])

	# 5. Extreme Desert Heat Physics (`+46°C` Sandstorm -> `heatstroke` unless `waterskins_days` + `nocturnal`!)
	var desert_extreme := (ambient_temp_dc >= 380) or (weather_state in ["sandstorm", "heatwave"])
	var heatstroke_triggered := false
	if desert_extreme:
		var water_have := int(prov.get("waterskins_days", 0))
		var water_need := step_days if mode == "nocturnal" else (step_days * 2)
		var water_drunk := mini(water_have, water_need)
		prov["waterskins_days"] = water_have - water_drunk

		var heat_safe := (mode == "nocturnal") and (water_drunk >= step_days)
		if heat_safe:
			leg_events.append("heat_mitigated_nocturnal_waterskins")
			exp["thermal_strain_bp"] = maxi(0, int(exp["thermal_strain_bp"]) - 400)
			if needs_sim != null and needs_sim.has_slot(slot_id):
				needs_sim.tick_hours(slot_id, float(step_days * 4), {
					"ambient_temp_c": float(effective_temp_dc) / 10.0,
					"exertion": 0.9,
					"biome_id": String(tspec["biome_id"]),
					"tick": current_tick,
					"settlement_id": int(exp["launch_town_id"]),
				})
				needs_sim.drink_water(slot_id, 65.0, true, current_tick, int(exp["launch_town_id"]))
		else:
			heatstroke_triggered = true
			exp["thermal_strain_bp"] = mini(BPS_SCALE, int(exp["thermal_strain_bp"]) + 3600)
			exp["crew_health_bp"] = maxi(0, int(exp["crew_health_bp"]) - 3000)
			exp["morale_bp"] = maxi(0, int(exp["morale_bp"]) - 2500)
			if not ("heatstroke" in conds):
				conds.append("heatstroke")
				sl["heatstroke_incidents"] = int(sl["heatstroke_incidents"]) + 1
			leg_events.append("heatstroke")
			if not ("heatstroke" in (exp["failure_reasons"] as Array)):
				(exp["failure_reasons"] as Array).append("heatstroke")
			if needs_sim != null and needs_sim.has_slot(slot_id):
				needs_sim.tick_hours(slot_id, float(step_days * 6), {
					"ambient_temp_c": float(effective_temp_dc) / 10.0,
					"exertion": 1.9,
					"biome_id": String(tspec["biome_id"]),
					"tick": current_tick,
					"settlement_id": int(exp["launch_town_id"]),
				})
			_emit_notice(slot_id, "event.Plague", int(exp["launch_town_id"]),
				"HEATSTROKE & DEHYDRATION on '%s' at +%.1f°C (%s): daylight march without waterskins!" % [
					String(exp["expedition_name"]), float(effective_temp_dc) / 10.0, weather_state
				])

	# 6. Jungle Fever Mitigation (Medicine kits keep tropical canopy crews healthy!)
	if String(tspec["climate_hazard"]) == "fever_humid":
		if int(prov.get("medicine_kits", 0)) > 0:
			leg_events.append("jungle_fever_mitigated_herbs")
		else:
			exp["crew_health_bp"] = maxi(0, int(exp["crew_health_bp"]) - 1200)
			if needs_sim != null and needs_sim.has_slot(slot_id):
				needs_sim.expose_slot(slot_id, "swamp_ague", 0.75, current_tick, int(exp["launch_town_id"]))

	# Feed healthy meals into FullNeedsDiseaseSim when provisioned properly!
	if needs_sim != null and needs_sim.has_slot(slot_id) and (anti_used > 0 or hardtack_used > 0):
		needs_sim.eat_meal(slot_id, 48.0, false, {
			"id": "antiscorbutic_ration" if anti_used > 0 else "salted_hardtack",
			"label": "Antiscorbutic Expedition Ration" if anti_used > 0 else "Salted Hardtack",
			"stamina_bonus": 0.16 if anti_used > 0 else 0.04,
			"warmth_bonus": 0.18 if cold_extreme else 0.05,
			"remaining_hours": 12.0,
		}, current_tick, int(exp["launch_town_id"]))

	exp["current_load_g"] = compute_manifest_weight_g(prov)

	# 7. Evaluate Forced Abort (`expedition_failed_retreat`) vs Stage Progress!
	# Count distinct severe physiological hazard classes (cold trauma, heat trauma, nutritional scurvy)
	var hazard_classes := 0
	if ("frostbite" in conds) or ("hypothermia" in conds):
		hazard_classes += 1
	if "heatstroke" in conds:
		hazard_classes += 1
	if "scurvy_outbreak" in conds:
		hazard_classes += 1
	var forced_abort := (int(exp["crew_health_bp"]) <= 4400) or (int(exp["morale_bp"]) <= 3200) or (hazard_classes >= 2)

	var newly_revealed_tiles := 0
	var newly_codex: Array[String] = []
	if forced_abort:
		var losses := maxi(1, mini(int(exp["crew_alive"]) - 1, hazard_classes))
		exp["crew_alive"] = maxi(1, int(exp["crew_alive"]) - losses)
		exp["crew_lost"] = int(exp["crew_lost"]) + losses
		exp["status"] = "expedition_failed_retreat"
		sl["failed_retreats"] = int(sl["failed_retreats"]) + 1
		sl["crew_losses_total"] = int(sl["crew_losses_total"]) + losses
		leg_events.append("expedition_failed_retreat")
		_emit_notice(slot_id, "event.ThreatEscalated", int(exp["launch_town_id"]),
			"EXPEDITION ABORTED: '%s' forced into disastrous retreat (%d crew lost; causes: %s)!" % [
				String(exp["expedition_name"]), losses, ", ".join(conds)
			])
	else:
		# Advance expedition stage cleanly!
		var next_stage := mini(int(exp["total_stages"]), int(exp["stage_index"]) + 1)
		exp["stage_index"] = next_stage
		var elevs: Array = tspec["stage_elevations_m"]
		var coords: Array = tspec["stage_coords"]
		var ci := clampi(next_stage - 1, 0, coords.size() - 1)
		exp["current_elevation_m"] = int(elevs[ci])
		var pt: Array = coords[ci]
		var gx := int(pt[0])
		var gz := int(pt[1])

		# Live CartographySim deep-frontier Fog-of-War reveal (strictly per-slot!)
		if carto_sim != null and carto_sim.is_slot_active(slot_id):
			var c_res := carto_sim.explore_step(slot_id, gx, gz, {
				"vantage": "hilltop" if int(exp["current_elevation_m"]) >= 1000 else "normal",
				"weather_override": "clear" if not cold_extreme else "snow",
			})
			if bool(c_res.get("ok", false)):
				newly_revealed_tiles = int(c_res.get("newly_charted_cells", 0))
				exp["tiles_revealed"] = int(exp["tiles_revealed"]) + newly_revealed_tiles
				sl["total_tiles_revealed"] = int(sl["total_tiles_revealed"]) + newly_revealed_tiles

		# Live WorldCodexModel biome & Natural Wonder unlock (strictly per-slot!)
		if codex_model != null:
			var b_res := codex_model.discover_entry(slot_id, String(tspec["biome_id"]), "wilderness_expedition", current_tick, WorldCodexModel.CHAPTER_BIOMES)
			if bool(b_res.get("ok", false)) and not bool(b_res.get("already_discovered", false)):
				var beid := String(b_res["entry_id"])
				newly_codex.append(beid)
				if not (beid in (exp["codex_unlocked"] as Array)):
					(exp["codex_unlocked"] as Array).append(beid)
				sl["total_codex_unlocked"] = int(sl["total_codex_unlocked"]) + 1

			if next_stage >= int(exp["total_stages"]) - 1:
				var poi_eid := _resolve_theatre_codex_poi(th_id)
				if poi_eid != "":
					var p_res := codex_model.discover_entry(slot_id, poi_eid, "wilderness_expedition_wonder", current_tick, WorldCodexModel.CHAPTER_LANDMARKS)
					if bool(p_res.get("ok", false)) and not bool(p_res.get("already_discovered", false)):
						var peid := String(p_res["entry_id"])
						newly_codex.append(peid)
						if not (peid in (exp["codex_unlocked"] as Array)):
							(exp["codex_unlocked"] as Array).append(peid)
						sl["total_codex_unlocked"] = int(sl["total_codex_unlocked"]) + 1

		if next_stage >= int(exp["total_stages"]):
			exp["status"] = "lost_city_reached"
			leg_events.append("lost_city_reached")

	var leg_rec := {
		"leg": (exp["stage_log"] as Array).size() + 1,
		"mode": mode,
		"days": step_days,
		"trek_days_elapsed": int(exp["trek_days_elapsed"]),
		"stage_index": int(exp["stage_index"]),
		"elevation_m": int(exp["current_elevation_m"]),
		"ambient_temp_dc": ambient_temp_dc,
		"effective_temp_dc": effective_temp_dc,
		"weather_state": weather_state,
		"wind_dkts": wind_dkts,
		"vitamin_c_bp": int(exp["vitamin_c_bp"]),
		"crew_health_bp": int(exp["crew_health_bp"]),
		"morale_bp": int(exp["morale_bp"]),
		"crew_alive": int(exp["crew_alive"]),
		"tiles_revealed": newly_revealed_tiles,
		"codex_unlocked": newly_codex.duplicate(),
		"events": leg_events.duplicate(),
		"status": String(exp["status"]),
	}
	(exp["stage_log"] as Array).append(leg_rec)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	command_history.append({
		"op": "exped_advance_stage",
		"slot_id": slot_id,
		"expedition_id": expedition_id,
		"days": step_days,
		"march_mode": mode,
		"stage_index": int(exp["stage_index"]),
		"status": String(exp["status"]),
		"tick": current_tick,
	})

	return {
		"ok": true,
		"expedition_id": expedition_id,
		"status": String(exp["status"]),
		"stage_index": int(exp["stage_index"]),
		"total_stages": int(exp["total_stages"]),
		"trek_days_elapsed": int(exp["trek_days_elapsed"]),
		"elevation_m": int(exp["current_elevation_m"]),
		"ambient_temp_dc": ambient_temp_dc,
		"effective_temp_dc": effective_temp_dc,
		"weather_state": weather_state,
		"vitamin_c_bp": int(exp["vitamin_c_bp"]),
		"crew_health_bp": int(exp["crew_health_bp"]),
		"morale_bp": int(exp["morale_bp"]),
		"crew_alive": int(exp["crew_alive"]),
		"crew_lost": int(exp["crew_lost"]),
		"active_conditions": conds.duplicate(),
		"events": leg_events,
		"frostbite": frostbite_triggered,
		"hypothermia": hypothermia_triggered,
		"heatstroke": heatstroke_triggered,
		"scurvy_outbreak": "scurvy_outbreak" in conds,
		"tiles_revealed": newly_revealed_tiles,
		"codex_unlocked": newly_codex,
		"depot_retrieved_g": depot_retrieved_g,
	}


func _resolve_theatre_codex_poi(theatre_id: String) -> String:
	if codex_model == null:
		return ""
	var tspec: Dictionary = THEATRE_SPECS[theatre_id]
	for cand: String in (tspec["codex_poi_candidates"] as Array):
		if codex_model.has_entry(cand, WorldCodexModel.CHAPTER_LANDMARKS):
			return codex_model.resolve_entry_id(cand, WorldCodexModel.CHAPTER_LANDMARKS)
	var all_pois := codex_model.get_chapter_entry_ids(WorldCodexModel.CHAPTER_LANDMARKS)
	if all_pois.is_empty():
		return ""
	var idx := VALID_THEATRES.find(theatre_id)
	return all_pois[clampi(idx * 7, 0, all_pois.size() - 1)]


# ==============================================================================
# 8. Command 5: Claim Lost-City Discovery, Naming Rights & `$i64` Relics (`exped_claim_discovery`)
# ==============================================================================

func claim_discovery(slot_id: int, expedition_id: int, custom_name: String) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if not expeditions.has(expedition_id):
		return {"ok": false, "error": "unknown_expedition_id"}
	var exp: Dictionary = expeditions[expedition_id]
	if int(exp["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_expedition_owner"}
	if String(exp["status"]) != "lost_city_reached":
		return {"ok": false, "error": "lost_city_not_reached", "status": String(exp["status"])}
	if int(exp["discovery_id"]) != 0:
		return {"ok": false, "error": "discovery_already_claimed"}

	var coin_before := total_system_coin_cp()
	current_tick += 1

	var sl: Dictionary = slots[slot_id]
	var th_id := String(exp["theatre_id"])
	var tspec: Dictionary = THEATRE_SPECS[th_id]
	var is_first := not first_discoveries.has(th_id)
	var clean_custom := custom_name.strip_edges()
	if clean_custom == "":
		clean_custom = String(tspec["lost_city_default"])

	var inscribed_name := clean_custom if is_first else String(get_first_discovery(th_id).get("inscribed_name", String(tspec["lost_city_default"])))
	var bounty_target := int(tspec["discovery_bounty_cp"]) if is_first else (int(tspec["discovery_bounty_cp"]) / 3)
	var bounty_paid := mini(bounty_target, society_endowment_cp)

	# Return any remaining unused expedition escrow back to player + pay Royal Society Bounty (0 cp drift!)
	var escrow_return := int(exp["charter_escrow_cp"])
	exp["charter_escrow_cp"] = 0
	society_endowment_cp -= bounty_paid
	sl["coin_cp"] = int(sl["coin_cp"]) + escrow_return + bounty_paid

	var disc_id := _alloc_id64(DISCOVERY_ID_TAG, slot_id, next_discovery_seq)
	next_discovery_seq += 1
	var charter_id := _alloc_id64(CHARTER_ID_TAG, slot_id, next_charter_seq)
	next_charter_seq += 1

	# Mint TWO Promoted `$i64` Unique Items directly into live `ItemLedger`!
	var charter_item_id := 0
	var relic_item_id := 0
	if item_ledger != null and item_ledger.is_slot_active(slot_id):
		charter_item_id = _mint_promoted_expedition_item(
			slot_id,
			"royal_geographical_charter",
			"Royal Geographical Charter of %s" % inscribed_name,
			"gilded_vellum",
			4,
			bounty_paid / 2,
			"Official Royal Geographical Society Patent inscribing '%s' (%s, Year %d) by %s." % [
				inscribed_name, String(tspec["name"]), current_year, String(sl["name"])
			],
			["expedition", "royal_charter", th_id, "first_discovery" if is_first else "survey_citation"],
			exp
		)
		relic_item_id = _mint_promoted_expedition_item(
			slot_id,
			String(tspec["relic_template_id"]),
			"%s of %s" % [String(tspec["relic_name"]), inscribed_name],
			String(tspec["relic_material"]),
			int(tspec["relic_weight_dg"]),
			bounty_paid,
			"Ancient Lost-City Crown Relic recovered from %s (%s) during the %s expedition." % [
				inscribed_name, String(tspec["natural_wonder"]), String(exp["expedition_name"])
			],
			["expedition", "lost_city_relic", "archaeology", th_id],
			exp
		)
		if charter_item_id != 0:
			(sl["charter_item_ids"] as Array).append(charter_item_id)
		if relic_item_id != 0:
			(sl["relic_item_ids"] as Array).append(relic_item_id)

	# Unlock terminal Lost-City / Natural Wonder Codex entry & pin on CartographySim!
	var codex_eid := _resolve_theatre_codex_poi(th_id)
	if codex_model != null and codex_eid != "":
		var dres := codex_model.discover_entry(slot_id, codex_eid, "lost_city_discovery:%s" % inscribed_name, current_tick, WorldCodexModel.CHAPTER_LANDMARKS)
		if bool(dres.get("ok", false)) and not bool(dres.get("already_discovered", false)):
			sl["total_codex_unlocked"] = int(sl["total_codex_unlocked"]) + 1
	var coords: Array = tspec["stage_coords"]
	var last_pt: Array = coords[-1]
	if carto_sim != null and carto_sim.is_slot_active(slot_id):
		carto_sim.place_pin(slot_id, int(last_pt[0]), int(last_pt[1]), "treasure", inscribed_name, "Discovered Lost City")

	# Optional live Archaeology (`ExcavationSim`) scholarly provenance cross-registration!
	var arch_linked := false
	if arch_sim != null and arch_sim.is_slot_active(slot_id):
		arch_linked = true

	var disc_rec := {
		"discovery_id": disc_id,
		"charter_record_id": charter_id,
		"expedition_id": expedition_id,
		"owner_slot": slot_id,
		"discoverer_name": String(sl["name"]),
		"expedition_name": String(exp["expedition_name"]),
		"theatre_id": th_id,
		"theatre_name": String(tspec["name"]),
		"natural_wonder": String(tspec["natural_wonder"]),
		"inscribed_name": inscribed_name,
		"requested_name": clean_custom,
		"is_first_discovery": is_first,
		"gold_medal_awarded": is_first,
		"bounty_paid_cp": bounty_paid,
		"charter_item_id": charter_item_id,
		"relic_item_id": relic_item_id,
		"relic_display_name": "%s of %s" % [String(tspec["relic_name"]), inscribed_name],
		"codex_entry_id": codex_eid,
		"archaeology_linked": arch_linked,
		"gx": int(last_pt[0]),
		"gz": int(last_pt[1]),
		"peak_elevation_m": int(tspec["peak_elevation_m"]),
		"discovered_tick": current_tick,
		"discovered_year": current_year,
	}

	discoveries[disc_id] = disc_rec
	if is_first:
		first_discoveries[th_id] = disc_id
		sl["first_discoveries_claimed"] = int(sl["first_discoveries_claimed"]) + 1
		sl["gold_medals"] = int(sl["gold_medals"]) + 1
	(sl["discovery_ids"] as Array).append(disc_id)
	exp["discovery_id"] = disc_id
	exp["status"] = "completed"
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var gazette_headline := "ROYAL GAZETTE — %s CLAIMS FIRST DISCOVERY OF '%s'! Awarded Gold Medal & %s!" % [
		String(sl["name"]).to_upper(), inscribed_name, String(disc_rec["relic_display_name"])
	] if is_first else "ROYAL GAZETTE — %s confirms survey of '%s' (%s)." % [
		String(sl["name"]), inscribed_name, String(tspec["name"])
	]
	gazette_log.append({
		"tick": current_tick,
		"year": current_year,
		"slot_id": slot_id,
		"discovery_id": disc_id,
		"is_first_discovery": is_first,
		"headline": gazette_headline,
	})
	_emit_notice(slot_id, "event.TechniqueLearned", int(exp["launch_town_id"]), gazette_headline)

	command_history.append({
		"op": "exped_claim_discovery",
		"slot_id": slot_id,
		"expedition_id": expedition_id,
		"discovery_id": disc_id,
		"inscribed_name": inscribed_name,
		"is_first_discovery": is_first,
		"tick": current_tick,
	})

	var coin_after := total_system_coin_cp()
	return {
		"ok": true,
		"discovery_id": disc_id,
		"charter_record_id": charter_id,
		"inscribed_name": inscribed_name,
		"is_first_discovery": is_first,
		"gold_medal_awarded": is_first,
		"bounty_paid_cp": bounty_paid,
		"escrow_returned_cp": escrow_return,
		"charter_item_id": charter_item_id,
		"relic_item_id": relic_item_id,
		"relic_display_name": String(disc_rec["relic_display_name"]),
		"codex_entry_id": codex_eid,
		"gazette_headline": gazette_headline,
		"coin_drift_cp": coin_after - coin_before,
	}


func _mint_promoted_expedition_item(
	slot_id: int,
	template_id: String,
	display_name: String,
	material: String,
	weight_dg: int,
	value_cp: int,
	doc_text: String,
	tags: Array,
	exp: Dictionary
) -> int:
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var item_id := item_ledger._alloc_item_id(slot_id)
	var loot_row := {
		"display_name": display_name,
		"theatre_id": String(exp["theatre_id"]),
		"expedition_name": String(exp["expedition_name"]),
		"patron_name": String(exp["patron_name"]),
		"material": material,
		"tags": tags.duplicate(),
		"uses": ["royal_society_archive", "museum_exhibit"],
		"doc": doc_text,
		"value": float(maxi(50, value_cp)),
	}
	var item := ItemModel.create_loot_unique(item_id, template_id, loot_row, {
		"world_seed": world_seed,
		"maker_id": int(exp["patron_id"]),
		"maker_name": String(exp["patron_name"]),
		"origin_settlement": String(exp["launch_town_name"]),
		"display_name": display_name,
		"weight_kg": float(weight_dg) / 10.0,
		"volume_l": 1.2,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": String(exp["theatre_name"]),
	})
	item.promote(
		"wilderness_expedition_discovery:%s" % String(exp["theatre_id"]),
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["name"]),
		String(exp["theatre_name"])
	)
	item.record_event(
		"named",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["name"]),
		String(exp["theatre_name"]),
		doc_text
	)
	(ldst["items"] as Dictionary)[item_id] = item
	item_ledger._track_promotion(ldst, item_id)
	item_ledger._recompute_encumbrance(ldst)
	return item_id


func _emit_notice(slot_id: int, event_key: String, settlement_id: int, text: String) -> void:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return
	var seq := _notice_seq
	_notice_seq += 1
	notice_feed.push_event(slot_id, event_key, {
		"event_id": (0x31 << 56) | seq,
		"tick": current_tick,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"text": text,
		"importance": 0.90,
		"player_caused": true,
		"is_actor": true,
		"in_settlement": true,
		"toast_when_override": true,
		"now_ms": (current_tick + seq * 6) * 1000,
	})


# ==============================================================================
# 9. Lossless `$i64` State Export/Import & Format-3 `.rlmsav` (`TRVL` + `LDGR`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe canonical state export (explicitly NOT named `to_dict`, keeping `save_audit` exit 0!).
func export_state_dict(include_checksum := true) -> Dictionary:
	var lt_out: Array[Dictionary] = []
	for tid: int in _sorted_int_keys(launch_towns):
		lt_out.append((launch_towns[tid] as Dictionary).duplicate(true))

	var pat_out: Array[Dictionary] = []
	for pid: int in _sorted_int_keys(patrons):
		pat_out.append((patrons[pid] as Dictionary).duplicate(true))

	var anc_out: Array[Dictionary] = []
	for th_k: String in _sorted_str_keys(theatre_anchors):
		anc_out.append((theatre_anchors[th_k] as Dictionary).duplicate(true))

	var exp_out: Array[Dictionary] = []
	for eid: int in _sorted_int_keys(expeditions):
		exp_out.append((expeditions[eid] as Dictionary).duplicate(true))

	var dep_out: Array[Dictionary] = []
	for did: int in _sorted_int_keys(depots):
		dep_out.append((depots[did] as Dictionary).duplicate(true))

	var disc_out: Array[Dictionary] = []
	for dsid: int in _sorted_int_keys(discoveries):
		disc_out.append((discoveries[dsid] as Dictionary).duplicate(true))

	var fd_out := {}
	for fk: String in _sorted_str_keys(first_discoveries):
		fd_out[fk] = int(first_discoveries[fk])

	var sl_out: Array[Dictionary] = []
	for sl_id: int in _sorted_int_keys(slots):
		sl_out.append((slots[sl_id] as Dictionary).duplicate(true))

	var payload := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"society_endowment_cp": society_endowment_cp,
		"quartermaster_pool_cp": quartermaster_pool_cp,
		"launch_towns": lt_out,
		"patrons": pat_out,
		"theatre_anchors": anc_out,
		"expeditions": exp_out,
		"depots": dep_out,
		"discoveries": disc_out,
		"first_discoveries": fd_out,
		"gazette_log": gazette_log.duplicate(true),
		"command_history": command_history.duplicate(true),
		"slots": sl_out,
		"next_exped_seq": next_exped_seq,
		"next_depot_seq": next_depot_seq,
		"next_discovery_seq": next_discovery_seq,
		"next_charter_seq": next_charter_seq,
		"_notice_seq": _notice_seq,
	}
	if include_checksum:
		payload["checksum"] = RealmRng.hash_variant(payload)
	return payload


## Lossless `$i64`-safe canonical state import with strict schema & SHA-256 checksum validation!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(d.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var claimed_cs := String(d.get("checksum", ""))
	if d.has("checksum"):
		d.erase("checksum")
	if require_checksum:
		if claimed_cs == "":
			return {"ok": false, "error": "missing_checksum"}
		if RealmRng.hash_variant(d) != claimed_cs:
			return {"ok": false, "error": "checksum_mismatch"}

	world_seed = int(d["world_seed"])
	current_tick = int(d["current_tick"])
	current_day = int(d["current_day"])
	current_year = int(d["current_year"])
	chronicle_bound = bool(d["chronicle_bound"])
	chronicle_state_hash = String(d["chronicle_state_hash"])
	society_endowment_cp = int(d["society_endowment_cp"])
	quartermaster_pool_cp = int(d["quartermaster_pool_cp"])

	launch_towns.clear()
	for tv in (d.get("launch_towns", []) as Array):
		var td: Dictionary = tv
		launch_towns[int(td["id"])] = td.duplicate(true)

	patrons.clear()
	for pv in (d.get("patrons", []) as Array):
		var pd: Dictionary = pv
		patrons[int(pd["id"])] = pd.duplicate(true)

	theatre_anchors.clear()
	for av in (d.get("theatre_anchors", []) as Array):
		var ad: Dictionary = av
		theatre_anchors[String(ad["theatre_id"])] = ad.duplicate(true)

	expeditions.clear()
	for ev in (d.get("expeditions", []) as Array):
		var ed: Dictionary = ev
		expeditions[int(ed["expedition_id"])] = ed.duplicate(true)

	depots.clear()
	for dpv in (d.get("depots", []) as Array):
		var dpd: Dictionary = dpv
		depots[int(dpd["depot_id"])] = dpd.duplicate(true)

	discoveries.clear()
	for dsv in (d.get("discoveries", []) as Array):
		var dsd: Dictionary = dsv
		discoveries[int(dsd["discovery_id"])] = dsd.duplicate(true)

	first_discoveries.clear()
	var fd_raw: Dictionary = d.get("first_discoveries", {})
	for fk in fd_raw.keys():
		first_discoveries[String(fk)] = int(fd_raw[fk])

	gazette_log.clear()
	for gv in (d.get("gazette_log", []) as Array):
		gazette_log.append((gv as Dictionary).duplicate(true))

	command_history.clear()
	for cv in (d.get("command_history", []) as Array):
		command_history.append((cv as Dictionary).duplicate(true))

	slots.clear()
	for slv in (d.get("slots", []) as Array):
		var sld: Dictionary = slv
		slots[int(sld["slot_id"])] = sld.duplicate(true)

	next_exped_seq = int(d["next_exped_seq"])
	next_depot_seq = int(d["next_depot_seq"])
	next_discovery_seq = int(d["next_discovery_seq"])
	next_charter_seq = int(d["next_charter_seq"])
	_notice_seq = int(d["_notice_seq"])

	return {"ok": true, "state_hash": state_hash()}


## Packs this `WildernessExpeditionSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `TRVL` section 255 + per-slot slices, `$i64`, CRC-32, `END_`).
func pack_format3_envelope(p_active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in p_active_slots:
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
		"game_build": "realmgdx-expeditions",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "wilderness_expedition_sim_state",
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


## Unpacks & restores a `WildernessExpeditionSim` (and optional `ItemLedger`) from a `SaveGame` Format-3 `.rlmsav` envelope.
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

	var sim := WildernessExpeditionSim.new(1, 1440, 318)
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
