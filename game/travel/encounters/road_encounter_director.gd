class_name RoadEncounterDirector
extends RefCounted
## Pure Fixed-Point Integer Dynamic Overworld Encounter, Road Ambush, Wandering Pedlar &
## Pilgrim Wayshrine Director (`game/travel/encounters/`) for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Canonical 37-Biome x Weather x Celestial x Chronicle x Mercenary x Caravan x Fauna
##     Weighted Encounter Deck covering ALL 37 biomes from `data/biomes/_index.json` (zero
##     fallback gaps!) across 8 distinct encounter archetypes:
##       `brigand_toll_barricade`, `wandering_pedlar`, `pilgrim_wayshrine`,
##       `overturned_tax_wagon`, `wolf_pack_stalk`, `stranded_merchant_storm`,
##       `blood_moon_revenant`, `patrol_toll_check`.
##   - Live Cross-System Couplings (read-only telemetry + authoritative slot-scoped effects):
##       * C++ `Chronicle` GDExtension (real inter-settlement road corridors, realms, wars, patrols)
##       * `WeatherClimateSim` (blizzard/fog/storm surge `stranded_merchant_storm` & winter wolves)
##       * `AstronomyOmensSim` (`omen_blood_moon` / `omen_solar_eclipse` gate & surge `blood_moon_revenant`!)
##       * `MercenaryCompanySim` (mutinied Free Companies spawn active `brigand_toll_barricade`
##         ambushes on that corridor wearing the mutineers' live Heraldry!)
##       * `CaravanRouteSim` (raided/low-safety corridors spawn ambushes; prosperous ones spawn pedlars/shrines)
##       * `FaunaEcologySim` (37-biome wildlife road hazards: winter timber wolf packs vs summer stags)
##       * `ItemLedger` (promoted `$i64` rare Pedlar Curios & rescued Royal Tax-Coffer Writs)
##       * `CartographySim` (per-slot auto-marking of discovered Pilgrim Wayshrines & Brigand Toll Traps)
##       * `NoticeFeed` (per-slot road-safety bulletins, rescue commendations & wanted posters)
##   - Multi-Resolution Outcome Engine (`resolve_encounter(slot_id, enc_id, approach, context)`):
##       `PARLEY_INTIMIDATE`, `BRIBE_TOLL`, `STEALTH_BYPASS`, `COMBAT_CLEAR`,
##       `TRADE_CURIO`, `BLESS_SHRINE`, `RESCUE_ESCORTS`, `LOOT_WRECKAGE`.
##   - Strict Negative Controls:
##       * Double-resolving or resolving an expired encounter -> `encounter_closed`
##       * Insufficient gold for `BRIBE_TOLL` or `TRADE_CURIO` -> `insufficient_funds`
##       * Unsupported approach for archetype -> `invalid_approach`
##       * Cross-slot hijacking -> `encounter_slot_mismatch`
##       * `blood_moon_revenant` weight is strictly `0` under normal non-omen skies unless forced!
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation (`slot 0` vs `slot 1`).
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO
##     `to_dict`/`from_dict`, ZERO `var_to_bytes`) round-tripped through canonical `SaveGame`
##     Format-3 `.rlmsav` binary envelopes (`pack_format3_envelope` / `unpack_format3_envelope`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys.

const SCHEMA_FORMAT := "realm-road-encounter-director/1"
const SCHEMA_VERSION := 1
const LandOf := preload("res://world/region/land_of.gd")
const BPS_SCALE := 10000
const TICKS_PER_DAY := 1440
const VOXELS_PER_METER := 16
const MAX_SLOT := 254

const ENCOUNTER_COMMANDS := [
	[&"enc_scout_corridor",   CommandOps.Route.SIM, ["corridor_key"]],
	[&"enc_roll_encounter",   CommandOps.Route.SIM, ["corridor_key", "biome_id"]],
	[&"enc_resolve_approach", CommandOps.Route.SIM, ["encounter_id", "approach"]],
	[&"enc_trade_pedlar",     CommandOps.Route.SIM, ["encounter_id", "curio_sku"]],
	[&"enc_patrol_sweep",     CommandOps.Route.SIM, ["corridor_key"]],
]

const ARCHETYPE_ORDER: Array[String] = [
	"brigand_toll_barricade",
	"wandering_pedlar",
	"pilgrim_wayshrine",
	"overturned_tax_wagon",
	"wolf_pack_stalk",
	"stranded_merchant_storm",
	"blood_moon_revenant",
	"patrol_toll_check",
]

const APPROACH_ORDER: Array[String] = [
	"PARLEY_INTIMIDATE",
	"BRIBE_TOLL",
	"STEALTH_BYPASS",
	"COMBAT_CLEAR",
	"TRADE_CURIO",
	"BLESS_SHRINE",
	"RESCUE_ESCORTS",
	"LOOT_WRECKAGE",
]

const ARCHETYPE_SPECS := {
	"brigand_toll_barricade": {
		"id": "brigand_toll_barricade",
		"label": "Brigand Toll Barricade",
		"diorama_id": "roadside_ambush_barricade",
		"threat_bp": 5800,
		"base_toll_cp": 85,
		"clear_bounty_cp": 180,
		"danger_reduction_bp": 2100,
		"carto_pin_type": "danger",
		"approaches": ["PARLEY_INTIMIDATE", "BRIBE_TOLL", "STEALTH_BYPASS", "COMBAT_CLEAR"],
	},
	"wandering_pedlar": {
		"id": "wandering_pedlar",
		"label": "Wandering Pedlar Cart",
		"diorama_id": "wandering_pedlar_cart",
		"threat_bp": 1600,
		"base_toll_cp": 0,
		"clear_bounty_cp": 0,
		"danger_reduction_bp": 200,
		"carto_pin_type": "resource",
		"approaches": ["TRADE_CURIO", "PARLEY_INTIMIDATE", "STEALTH_BYPASS", "LOOT_WRECKAGE"],
	},
	"pilgrim_wayshrine": {
		"id": "pilgrim_wayshrine",
		"label": "Pilgrim Wayshrine Camp",
		"diorama_id": "pilgrim_wayshrine_camp",
		"threat_bp": 1200,
		"base_toll_cp": 0,
		"clear_bounty_cp": 0,
		"danger_reduction_bp": 350,
		"carto_pin_type": "shelter",
		"approaches": ["BLESS_SHRINE", "TRADE_CURIO", "STEALTH_BYPASS", "LOOT_WRECKAGE"],
	},
	"overturned_tax_wagon": {
		"id": "overturned_tax_wagon",
		"label": "Overturned Royal Tax Wagon",
		"diorama_id": "overturned_tax_wagon",
		"threat_bp": 4600,
		"base_toll_cp": 0,
		"clear_bounty_cp": 290,
		"danger_reduction_bp": 1400,
		"carto_pin_type": "quest",
		"approaches": ["RESCUE_ESCORTS", "LOOT_WRECKAGE", "STEALTH_BYPASS", "PARLEY_INTIMIDATE"],
	},
	"wolf_pack_stalk": {
		"id": "wolf_pack_stalk",
		"label": "Timber Wolf Pack Stalk",
		"diorama_id": "roadside_ambush_barricade",
		"threat_bp": 5400,
		"base_toll_cp": 0,
		"clear_bounty_cp": 145,
		"danger_reduction_bp": 1500,
		"carto_pin_type": "danger",
		"approaches": ["COMBAT_CLEAR", "STEALTH_BYPASS", "PARLEY_INTIMIDATE"],
	},
	"stranded_merchant_storm": {
		"id": "stranded_merchant_storm",
		"label": "Stranded Storm-Bound Travellers",
		"diorama_id": "wandering_pedlar_cart",
		"threat_bp": 2400,
		"base_toll_cp": 0,
		"clear_bounty_cp": 195,
		"danger_reduction_bp": 700,
		"carto_pin_type": "shelter",
		"approaches": ["RESCUE_ESCORTS", "TRADE_CURIO", "LOOT_WRECKAGE", "STEALTH_BYPASS"],
	},
	"blood_moon_revenant": {
		"id": "blood_moon_revenant",
		"label": "Blood-Moon Crossroads Revenant",
		"diorama_id": "pilgrim_wayshrine_camp",
		"threat_bp": 7400,
		"base_toll_cp": 0,
		"clear_bounty_cp": 340,
		"danger_reduction_bp": 2400,
		"carto_pin_type": "danger",
		"approaches": ["COMBAT_CLEAR", "BLESS_SHRINE", "STEALTH_BYPASS"],
	},
	"patrol_toll_check": {
		"id": "patrol_toll_check",
		"label": "Realm Lord Patrol & Toll Check",
		"diorama_id": "overturned_tax_wagon",
		"threat_bp": 4200,
		"base_toll_cp": 45,
		"clear_bounty_cp": 0,
		"danger_reduction_bp": 500,
		"carto_pin_type": "quest",
		"approaches": ["BRIBE_TOLL", "PARLEY_INTIMIDATE", "STEALTH_BYPASS", "COMBAT_CLEAR"],
	},
}

## Rare Pedlar Curios & Wayfarer Relics minted as promoted `$i64` items in canonical `ItemLedger`.
const PEDLAR_CURIO_CATALOG := {
	"curio_astrolabe_dial": {
		"sku": "curio_astrolabe_dial",
		"display_name": "Gilded Brass Pocket Astrolabe",
		"price_cp": 165,
		"appraised_cp": 220,
		"weight_kg": 0.45,
		"volume_l": 0.35,
		"tags": ["pedlar_curio", "astronomy", "brass", "sellable"],
		"doc": "Engraved wayfarer's brass astrolabe purchased from a wandering tinker on the King's Highway.",
	},
	"curio_amber_waystone": {
		"sku": "curio_amber_waystone",
		"display_name": "Sanctified Amber Waystone Pendant",
		"price_cp": 140,
		"appraised_cp": 190,
		"weight_kg": 0.20,
		"volume_l": 0.15,
		"tags": ["pedlar_curio", "pilgrim_relic", "ward", "sellable"],
		"doc": "Warm Baltic-amber roadside talisman reputed to ward wayfarers under a Blood Moon.",
	},
	"curio_saffron_casket": {
		"sku": "curio_saffron_casket",
		"display_name": "Sealed Copper Saffron & Clove Casket",
		"price_cp": 120,
		"appraised_cp": 165,
		"weight_kg": 0.85,
		"volume_l": 0.70,
		"tags": ["pedlar_curio", "spices", "trade", "sellable"],
		"doc": "Wax-sealed hammered copper spice box traded along prosperous Chronicle caravan highways.",
	},
	"curio_cipher_lantern": {
		"sku": "curio_cipher_lantern",
		"display_name": "Shutter-Glass Watchman's Bullseye Lantern",
		"price_cp": 150,
		"appraised_cp": 205,
		"weight_kg": 0.90,
		"volume_l": 0.80,
		"tags": ["pedlar_curio", "lantern", "roadcraft", "sellable"],
		"doc": "Hooded brass lantern prized by night couriers slipping past brigand toll barricades.",
	},
	"curio_pilgrim_reliquary": {
		"sku": "curio_pilgrim_reliquary",
		"display_name": "Silver-Chased Wayshrine Reliquary Vial",
		"price_cp": 135,
		"appraised_cp": 185,
		"weight_kg": 0.25,
		"volume_l": 0.20,
		"tags": ["pedlar_curio", "pilgrim_relic", "sacred", "sellable"],
		"doc": "Consecrated wayside vial gifted or bartered along ancient stone pilgrimage paths.",
	},
}

const PEDLAR_CURIO_ORDER: Array[String] = [
	"curio_astrolabe_dial",
	"curio_amber_waystone",
	"curio_saffron_casket",
	"curio_cipher_lantern",
	"curio_pilgrim_reliquary",
]

## Explicit base encounter weight profiles across ALL 37 canonical biomes from `data/biomes/_index.json`!
## Tuple order: [brigand, pedlar, wayshrine, tax_wagon, wolf_pack, storm_stranded, blood_moon_base(=0), patrol_check].
## Notice `blood_moon_revenant` starts at STRICTLY 0 in every biome and ONLY activates when
## `AstronomyOmensSim` / celestial omen reports `omen_blood_moon` or `omen_solar_eclipse`!
const BIOME_37_BASE_WEIGHTS := {
	# Temperate family (6)
	"temperate_meadow": [1500, 2400, 1900, 1100, 900,  700, 0, 1500],
	"mixed_forest":     [1900, 1700, 1500, 1000, 1800, 700, 0, 1400],
	"deepwood":         [2300, 1100, 1300, 900,  2600, 800, 0, 1000],
	"birch_hills":      [1700, 2000, 1700, 1100, 1400, 700, 0, 1400],
	"blossom_vale":     [1100, 2700, 2300, 1000, 600,  600, 0, 1700],
	"chalk_downs":      [1400, 2300, 1800, 1300, 800,  800, 0, 1600],
	# Highland family (4)
	"pine_upland":      [1900, 1400, 1400, 950,  2200, 1050, 0, 1100],
	"highland_moor":    [2100, 1300, 1400, 1000, 1900, 1200, 0, 1100],
	"alpine":           [1500, 1100, 1300, 900,  2400, 1900, 0, 900],
	"karst":            [2300, 1300, 1500, 1100, 1700, 1000, 0, 1100],
	# Cold family (3)
	"glacier":          [1100, 800,  1100, 700,  2700, 2800, 0, 800],
	"taiga":            [1700, 1200, 1300, 850,  2800, 1250, 0, 900],
	"tundra":           [1300, 1000, 1200, 800,  2600, 2300, 0, 800],
	# Wetland family (3)
	"lakeland":         [1500, 2200, 1800, 1100, 1000, 900,  0, 1500],
	"fen":              [2200, 1200, 1400, 1000, 1900, 1300, 0, 1000],
	"river_delta":      [1700, 2300, 1600, 1200, 900,  900,  0, 1400],
	# Coastal family (3)
	"salt_marsh":       [2100, 1400, 1400, 1050, 1500, 1450, 0, 1100],
	"coastal_cliffs":   [1900, 1600, 1700, 1150, 1100, 1350, 0, 1200],
	"archipelago":      [1800, 1900, 1600, 1050, 850,  1500, 0, 1300],
	# Arid family (3)
	"redrock_canyon":   [2500, 1400, 1100, 1300, 1400, 1200, 0, 1100],
	"badlands":         [2700, 1100, 1000, 1350, 1650, 1200, 0, 1000],
	"steppe":           [2100, 1900, 1200, 1250, 1550, 900,  0, 1100],
	# Hot family (3)
	"savanna":          [1900, 1800, 1200, 1150, 1950, 900,  0, 1100],
	"desert_dunes":     [1800, 1500, 1100, 1100, 1400, 2200, 0, 900],
	"oasis":            [1300, 2700, 2100, 1000, 700,  700,  0, 1500],
	# Volcanic family (2)
	"ashlands":         [2200, 1000, 1000, 1100, 1800, 1900, 0, 1000],
	"obsidian_fields":  [2400, 950,  950,  1150, 1750, 1800, 0, 1000],
	# Arcane family (3)
	"fungal_forest":    [1800, 1500, 1700, 900,  2100, 1100, 0, 900],
	"crystal_barrens":  [1900, 1400, 1500, 1000, 1700, 1500, 0, 1000],
	"skyshard_reach":   [1700, 1500, 1800, 1000, 1500, 1500, 0, 1000],
	# Dark family (4)
	"witchwood":        [2300, 900,  1500, 1000, 2400, 1000, 0, 900],
	"blighted_land":    [2500, 800,  1200, 1050, 2350, 1200, 0, 900],
	"necropolis_plain": [2200, 850,  1650, 1050, 2150, 1100, 0, 1000],
	"warscar":          [2900, 750,  1050, 1650, 1750, 900,  0, 1000],
	# Tropical family (2)
	"mangrove":         [2100, 1400, 1200, 1000, 2200, 1100, 0, 1000],
	"jungle":           [2000, 1300, 1300, 950,  2550, 1000, 0, 900],
	# Subterranean family (1)
	"underdeep":        [2300, 1300, 1400, 1000, 2400, 700,  0, 900],
}

## The open country's own lands (data/world/region_registry.json `add`), beside the table: a journey without the country never meets them,
## and its order of lands stays what it was.
const COUNTRY_BASE_WEIGHTS := {
	"olive_terraces":   [1500, 2300, 2000, 1200, 700,  700,  0, 1600],
	"laurel_forest":    [2000, 1300, 1800, 900,  1900, 1100, 0, 1000],
	"cactus_scrub":     [2400, 1500, 1100, 1200, 1500, 1200, 0, 1100],
}


static func has_base(bid: String) -> bool:
	return BIOME_37_BASE_WEIGHTS.has(bid) or COUNTRY_BASE_WEIGHTS.has(bid)


static func base_of(bid: String) -> Array:
	return BIOME_37_BASE_WEIGHTS[bid] if BIOME_37_BASE_WEIGHTS.has(bid) else COUNTRY_BASE_WEIGHTS[bid]

# ---- Authoritative Fixed-Point Simulation State (losslessly serialized via export_state_dict!) ----
var world_seed: int = 1
var director_epoch_id: int = 0
var current_tick: int = 1440
var current_year: int = 310
var chronicle_bound: bool = false
var chronicle_date: String = "Year 310"

var next_encounter_seq: int = 1
var next_curio_seq: int = 1
var next_deed_seq: int = 1
var next_notice_seq: int = 1

## settlement id -> the land it stands in (LandOf); without one the lands are drawn, as in a world with no journey round it.
var land_of := Callable()
var biome_order: Array[String] = []           # All 37 canonical biomes loaded from DataRoot
var biome_meta: Dictionary = {}               # biome_id -> {id, name, family, layer}

var realms: Dictionary = {}                   # int realm_id -> Dictionary
var settlements: Dictionary = {}              # int settlement_id -> Dictionary
var corridors: Dictionary = {}                # String corridor_key ("min:max") -> Dictionary
var slots: Dictionary = {}                    # int slot_id -> Dictionary
var encounters: Dictionary = {}               # int encounter_id ($i64) -> Dictionary

var resolution_log: Array[Dictionary] = []
var patrol_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# ---- Optional Live Cross-Subsystem References (non-serialized; re-attached at runtime) ----
var weather_sim: WeatherClimateSim = null
var astronomy_sim: AstronomyOmensSim = null
var merc_sim: MercenaryCompanySim = null
var caravan_sim: CaravanRouteSim = null
var fauna_sim: FaunaEcologySim = null
var item_ledger: ItemLedger = null
var cartography_sim: CartographySim = null
var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 1, p_start_tick: int = 1440, p_year: int = 310, auto_load_biomes: bool = true) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	current_year = maxi(1, p_year)
	director_epoch_id = _derive_epoch_id(p_world_seed)
	ensure_commands_registered()
	if auto_load_biomes:
		load_all_37_biomes()


static func ensure_commands_registered() -> void:
	for row: Array in ENCOUNTER_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


static func _derive_epoch_id(p_seed: int) -> int:
	var raw := RealmRng.draw_u64(p_seed, RealmRng.hash_string(SCHEMA_FORMAT), RealmRng.STREAM_TRV_ENCOUNTER, 1, 0)
	return (1 << 58) | (raw & 0x03FFFFFFFFFFFFFF)


func _alloc_id64(slot_id: int, stream: int, tag: int, seq: int) -> int:
	var raw := RealmRng.draw_u64(world_seed, (slot_id + 1) * 7919 + tag, stream, seq, current_tick)
	return (1 << 58) | ((slot_id & 0xFF) << 48) | ((seq & 0xFFFF) << 32) | (raw & 0xFFFFFFFF)


static func is_valid_slot(slot_id: Variant) -> bool:
	return (slot_id is int) and not (slot_id is bool) and int(slot_id) >= 0 and int(slot_id) <= MAX_SLOT


static func corridor_key_for(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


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


static func _isqrt(n: int) -> int:
	if n <= 0:
		return 0
	var x := n
	var y := (x + 1) >> 1
	while y < x:
		x = y
		y = (x + n / x) >> 1
	return x


func attach_subsystems(
	p_weather: WeatherClimateSim = null,
	p_astronomy: AstronomyOmensSim = null,
	p_merc: MercenaryCompanySim = null,
	p_caravans: CaravanRouteSim = null,
	p_fauna: FaunaEcologySim = null,
	p_ledger: ItemLedger = null,
	p_cartography: CartographySim = null,
	p_notice_feed: NoticeFeed = null
) -> void:
	if p_weather != null:
		weather_sim = p_weather
	if p_astronomy != null:
		astronomy_sim = p_astronomy
	if p_merc != null:
		merc_sim = p_merc
	if p_caravans != null:
		caravan_sim = p_caravans
	if p_fauna != null:
		fauna_sim = p_fauna
	if p_ledger != null:
		item_ledger = p_ledger
	if p_cartography != null:
		cartography_sim = p_cartography
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ===================================================================== 37-Biome Catalog Loader

func load_all_37_biomes() -> Dictionary:
	biome_order.clear()
	biome_meta.clear()
	var idx_raw: Variant = DataRoot.load_json("biomes/_index.json")
	if idx_raw is Dictionary and (idx_raw as Dictionary).get("biomes") is Array:
		for bv: Variant in ((idx_raw as Dictionary)["biomes"] as Array):
			if not (bv is Dictionary):
				continue
			var bd: Dictionary = bv
			var bid := String(bd.get("id", "")).strip_edges().to_lower()
			if bid == "":
				continue
			biome_order.append(bid)
			biome_meta[bid] = {
				"id": bid,
				"name": String(bd.get("name", bid.capitalize())),
				"family": String(bd.get("family", "temperate")).to_lower(),
				"layer": String(bd.get("layer", "surface")).to_lower(),
			}
	# Guarantee every canonical key in BIOME_37_BASE_WEIGHTS is present
	for bid: String in _sorted_str_keys(BIOME_37_BASE_WEIGHTS):
		if not biome_meta.has(bid):
			biome_order.append(bid)
			biome_meta[bid] = {
				"id": bid,
				"name": bid.replace("_", " ").capitalize(),
				"family": "temperate",
				"layer": "underground" if bid == "underdeep" else "surface",
			}
	return {"ok": true, "count": biome_order.size(), "biomes": biome_order.duplicate()}


func verify_37_biome_coverage() -> Dictionary:
	var missing: Array[String] = []
	var zero_sum: Array[String] = []
	for bid: String in biome_order:
		if not has_base(bid):
			missing.append(bid)
		else:
			var arr: Array = base_of(bid)
			var s := 0
			for v in arr:
				s += int(v)
			if s <= 0 or arr.size() != ARCHETYPE_ORDER.size():
				zero_sum.append(bid)
	return {
		"ok": biome_order.size() == BIOME_37_BASE_WEIGHTS.size() + (COUNTRY_BASE_WEIGHTS.size() if DataRoot.country_on() else 0) and missing.is_empty() and zero_sum.is_empty(),
		"total_biomes": biome_order.size(),
		"explicit_tables": BIOME_37_BASE_WEIGHTS.size(),
		"missing": missing,
		"zero_sum": zero_sum,
	}


# ===================================================================== Player Slot Lifecycle (2+ Players Isolated)

func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 500,
	skills: Dictionary = {}
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot_id"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean := display_name.strip_edges()
	if clean == "":
		clean = "Wayfarer_%d" % slot_id

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": person_id,
		"name": clean,
		"coin_cp": start_coin_cp,
		"reputation_bp": 5000,         # 0..10000 bp (wayfarer honour)
		"notoriety_bp": 0,             # 0..10000 bp (bandit infamy)
		"bounty_cp": 0,                # accumulated royal road bounty
		"blessing_charges": 0,         # active Pilgrim Wayshrine blessings
		"omen_ward_bp": 0,             # celestial Blood Moon ward from consecrated shrines
		"combat_skill": clampi(int(skills.get("combat", 60)), 10, 100),
		"stealth_skill": clampi(int(skills.get("stealth", 58)), 10, 100),
		"parley_skill": clampi(int(skills.get("parley", 58)), 10, 100),
		"realm_standing": {},          # String(realm_id) -> int (-100..100)
		"discovered_wayshrines": [],   # Array[String corridor_key]
		"discovered_traps": [],        # Array[String corridor_key]
		"minted_item_ids": [],         # Array[int] ($i64 ItemLedger IDs)
		"encounters_resolved": 0,
		"ambushes_cleared": 0,
		"escorts_rescued": 0,
		"wrecks_looted": 0,
		"curios_bought": 0,
		"shrines_blessed": 0,
		"stealth_bypasses": 0,
		"tolls_bribed": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id}


func is_slot_active(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func get_encounter(enc_id: int) -> Dictionary:
	if not encounters.has(enc_id):
		return {}
	return (encounters[enc_id] as Dictionary).duplicate(true)


func get_corridor(corridor_key: String) -> Dictionary:
	if not corridors.has(corridor_key):
		return {}
	return (corridors[corridor_key] as Dictionary).duplicate(true)


func list_corridors() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ck: String in _sorted_str_keys(corridors):
		out.append((corridors[ck] as Dictionary).duplicate(true))
	return out


func list_encounters_for_slot(slot_id: int, status_filter: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for eid: int in _sorted_int_keys(encounters):
		var e: Dictionary = encounters[eid]
		if int(e["slot_id"]) != slot_id:
			continue
		if status_filter != "" and String(e["status"]) != status_filter:
			continue
		out.append(e.duplicate(true))
	return out


# ===================================================================== Live C++ Chronicle Road Corridor Sync

## Indexes real C++ `Chronicle` settlements, warring realms, and inter-settlement road corridors,
## assigning deterministic biome IDs, CartographySim grid midpoints, war/famine tension & patrol ratings.
func sync_from_chronicle(chronicle: Object, data_dir: String = "") -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "chronicle_unavailable"}
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	if biome_order.is_empty():
		load_all_37_biomes()

	chronicle_bound = true
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"get_date"):
		chronicle_date = String(chronicle.call(&"get_date")).strip_edges()

	realms.clear()
	settlements.clear()
	corridors.clear()

	# 1. Load live Chronicle realms (war count, ruler, culture, survival)
	if chronicle.has_method(&"get_realms"):
		var raw_realms_v: Variant = chronicle.call(&"get_realms")
		if raw_realms_v is Array:
			var rrows: Array[Dictionary] = []
			for rv: Variant in (raw_realms_v as Array):
				if rv is Dictionary and (rv as Dictionary).has("id"):
					rrows.append(rv as Dictionary)
			rrows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
			for r: Dictionary in rrows:
				var rid := int(r["id"])
				var cap_id := int(r.get("capital", 0))
				var cid := "imperial"
				if cap_id != 0 and chronicle.has_method(&"get_site_descriptor"):
					var sd_v: Variant = chronicle.call(&"get_site_descriptor", cap_id)
					if sd_v is Dictionary and (sd_v as Dictionary).has("culture"):
						cid = HeraldryGenerator.culture_id_from_index(int((sd_v as Dictionary)["culture"]), data_dir)
				realms[rid] = {
					"id": rid,
					"name": String(r.get("name", "Realm #%d" % (rid & 0xFFFF))),
					"leader_name": String(r.get("leader_name", "Marshal")),
					"wars": int(r.get("wars", 0)),
					"alive": bool(r.get("alive", true)),
					"population": maxi(100, int(r.get("population", 400))),
					"culture_id": cid,
				}

	# 2. Load live Chronicle settlements & road links
	var srows: Array[Dictionary] = []
	for sv: Variant in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			srows.append(sv as Dictionary)
	srows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var min_x := 1 << 30
	var max_x := -(1 << 30)
	var min_z := 1 << 30
	var max_z := -(1 << 30)
	var raw_roads: Dictionary = {}

	for s: Dictionary in srows:
		var sid := int(s["id"])
		var xv := int(s.get("x", 0))
		var zv := int(s.get("z", 0))
		min_x = mini(min_x, xv)
		max_x = maxi(max_x, xv)
		min_z = mini(min_z, zv)
		max_z = maxi(max_z, zv)
		var owner := int(s.get("owner", 0))
		if owner == 0 and not realms.is_empty():
			owner = _sorted_int_keys(realms)[0]
		var tier := clampi(int(s.get("tier", 1)), 0, 4)
		var pop := maxi(50, int(s.get("population", 140)))
		var besieged := bool(s.get("besieged", false))
		var biome_id := _pick_biome_for_site(sid, xv, zv)
		var rlist: Array[int] = []
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary:
				var dd: Dictionary = desc_v
				if land_of.is_valid() and String(land_of.call(sid)) != "":
					biome_id = LandOf.meets_like(String(land_of.call(sid)))
				if dd.get("roads") is Array:
					for rv: Variant in (dd["roads"] as Array):
						if rv is Dictionary:
							var tid := int((rv as Dictionary).get("to", 0))
							if tid != 0 and tid != sid:
								rlist.append(tid)
		settlements[sid] = {
			"id": sid,
			"name": String(s.get("name", "Keep_%d" % sid)),
			"x_vox": xv,
			"z_vox": zv,
			"x_m": xv / VOXELS_PER_METER,
			"z_m": zv / VOXELS_PER_METER,
			"tier": tier,
			"population": pop,
			"owner_realm": owner,
			"besieged": besieged,
			"biome_id": biome_id,
		}
		raw_roads[sid] = rlist

	var span_x := maxi(1, max_x - min_x)
	var span_z := maxi(1, max_z - min_z)
	var sids := _sorted_int_keys(settlements)
	var adj := {}
	for sid: int in sids:
		adj[sid] = []

	for sid: int in sids:
		for tid_v in (raw_roads.get(sid, []) as Array):
			var tid := int(tid_v)
			if settlements.has(tid) and tid != sid:
				_register_corridor(sid, tid, true, min_x, min_z, span_x, span_z, adj)

	# Guarantee every settlement has at least one Chronicle road corridor
	for i in sids.size():
		var a := sids[i]
		if (adj[a] as Array).is_empty() and sids.size() >= 2:
			var best_b := sids[0] if i != 0 else sids[1]
			var best_d := 1 << 60
			for b: int in sids:
				if b == a:
					continue
				var d := _setl_dist_m(a, b)
				if d < best_d:
					best_d = d
					best_b = b
			_register_corridor(a, best_b, false, min_x, min_z, span_x, span_z, adj)

	return {
		"ok": true,
		"chronicle_bound": true,
		"realm_count": realms.size(),
		"settlement_count": settlements.size(),
		"corridor_count": corridors.size(),
		"chronicle_date": chronicle_date,
	}


func _pick_biome_for_site(sid: int, xv: int, zv: int) -> String:
	var surface_biomes: Array[String] = []
	for bid: String in biome_order:
		if bid != "underdeep":
			surface_biomes.append(bid)
	if surface_biomes.is_empty():
		return "temperate_meadow"
	var idx := RealmRng.draw_int_range(world_seed, sid ^ (xv * 31) ^ (zv * 17), RealmRng.STREAM_WG_BIOMES, 3, 0, 0, surface_biomes.size() - 1)
	return surface_biomes[idx]


func _setl_dist_m(a: int, b: int) -> int:
	var sa: Dictionary = settlements[a]
	var sb: Dictionary = settlements[b]
	var dx := int(sa["x_m"]) - int(sb["x_m"])
	var dz := int(sa["z_m"]) - int(sb["z_m"])
	return maxi(220, _isqrt(dx * dx + dz * dz))


@warning_ignore("integer_division")
func _register_corridor(
	a: int,
	b: int,
	from_chronicle: bool,
	min_x: int,
	min_z: int,
	span_x: int,
	span_z: int,
	adj: Dictionary
) -> String:
	var lo := mini(a, b)
	var hi := maxi(a, b)
	var ck := corridor_key_for(lo, hi)
	if corridors.has(ck):
		return ck

	var sa: Dictionary = settlements[lo]
	var sb: Dictionary = settlements[hi]
	var dist_m := _setl_dist_m(lo, hi)
	var eh := RealmRng.hash_string(ck)

	var ra: Dictionary = realms.get(int(sa["owner_realm"]), {})
	var rb: Dictionary = realms.get(int(sb["owner_realm"]), {})
	var border_tension := int(sa["owner_realm"]) != int(sb["owner_realm"])
	var wars := int(ra.get("wars", 0)) + int(rb.get("wars", 0))
	var besieged := bool(sa.get("besieged", false)) or bool(sb.get("besieged", false))

	var war_pressure_bp := clampi(wars * 1600 + (2200 if besieged else 0) + (1100 if border_tension else 0), 0, BPS_SCALE)
	var famine_bp := RealmRng.draw_int_range(world_seed, eh, RealmRng.STREAM_WG_ROADS, 11, 0, 0, 3400)
	var base_danger := clampi(2400 + (war_pressure_bp * 45) / 100 + (famine_bp * 25) / 100 + RealmRng.draw_int_range(world_seed, eh, RealmRng.STREAM_WG_ROADS, 12, 0, -900, 1400), 800, 9200)
	var base_prosperity := clampi(3800 + (int(sa["tier"]) + int(sb["tier"])) * 800 - (war_pressure_bp * 35) / 100 - (famine_bp * 30) / 100, 1000, 9500)
	var patrol_bp := clampi(4200 + (int(sa["tier"]) + int(sb["tier"])) * 650 - (base_danger * 25) / 100, 1000, 9200)

	# Midpoint mapped deterministically into CartographySim's 64x64 grid (range 6..57)!
	var mx := (int(sa["x_vox"]) + int(sb["x_vox"])) / 2
	var mz := (int(sa["z_vox"]) + int(sb["z_vox"])) / 2
	var gx := clampi(6 + ((mx - min_x) * 50) / span_x, 6, 57)
	var gz := clampi(6 + ((mz - min_z) * 50) / span_z, 6, 57)

	var c_biome := String(sa["biome_id"])
	if cartography_sim != null and CartographySim.in_bounds(gx, gz):
		var cb := cartography_sim.biome_id_at(gx, gz)
		if has_base(cb):
			c_biome = cb

	corridors[ck] = {
		"corridor_key": ck,
		"from_id": lo,
		"to_id": hi,
		"from_name": String(sa["name"]),
		"to_name": String(sb["name"]),
		"road_name": "%s — %s Highway" % [String(sa["name"]), String(sb["name"])],
		"owner_realm_id": int(sa["owner_realm"]),
		"owner_realm_name": String(ra.get("name", "Crown Realm")),
		"culture_id": String(ra.get("culture_id", "imperial")),
		"distance_m": dist_m,
		"from_chronicle": from_chronicle,
		"biome_id": c_biome,
		"gx": gx,
		"gz": gz,
		"danger_bp": base_danger,
		"prosperity_bp": base_prosperity,
		"patrol_bp": patrol_bp,
		"war_pressure_bp": war_pressure_bp,
		"famine_bp": famine_bp,
		"ambushes_cleared": 0,
		"encounters_spawned": 0,
	}
	(adj[lo] as Array).append(ck)
	(adj[hi] as Array).append(ck)
	return ck


## Explicitly tunes a corridor's road tension, prosperity, patrol, or biome (for live world events & tests).
func configure_corridor(corridor_key: String, patch: Dictionary) -> Dictionary:
	if not corridors.has(corridor_key):
		return {"ok": false, "error": "unknown_corridor"}
	var c: Dictionary = corridors[corridor_key]
	if patch.has("danger_bp"):
		c["danger_bp"] = clampi(int(patch["danger_bp"]), 0, BPS_SCALE)
	if patch.has("prosperity_bp"):
		c["prosperity_bp"] = clampi(int(patch["prosperity_bp"]), 0, BPS_SCALE)
	if patch.has("patrol_bp"):
		c["patrol_bp"] = clampi(int(patch["patrol_bp"]), 0, BPS_SCALE)
	if patch.has("war_pressure_bp"):
		c["war_pressure_bp"] = clampi(int(patch["war_pressure_bp"]), 0, BPS_SCALE)
	if patch.has("famine_bp"):
		c["famine_bp"] = clampi(int(patch["famine_bp"]), 0, BPS_SCALE)
	if patch.has("biome_id"):
		var b := String(patch["biome_id"]).strip_edges().to_lower()
		if has_base(b):
			c["biome_id"] = b
	return {"ok": true, "corridor": c.duplicate(true)}


# ===================================================================== Live Cross-System Telemetry Probes

func _probe_weather_context(context: Dictionary) -> Dictionary:
	var w_state := String(context.get("weather_state", "")).strip_edges().to_lower()
	var season := String(context.get("season", "")).strip_edges()
	var temp_dc := int(context.get("ambient_temp_dc", 140))
	var vis_m := int(context.get("visibility_m", 700))
	if weather_sim != null:
		if w_state == "":
			w_state = weather_sim.weather_state.to_lower()
		if season == "":
			season = weather_sim.season
		if not context.has("ambient_temp_dc"):
			temp_dc = weather_sim.ambient_temp_dc
		if not context.has("visibility_m"):
			vis_m = weather_sim.visibility_m
	if w_state == "":
		w_state = "clear"
	if season == "":
		season = "Spring"
	return {
		"weather_state": w_state,
		"season": season,
		"ambient_temp_dc": temp_dc,
		"visibility_m": vis_m,
	}


func _probe_celestial_context(context: Dictionary) -> Dictionary:
	var is_blood_moon := bool(context.get("is_blood_moon", false))
	var is_eclipse := bool(context.get("is_solar_eclipse", false))
	var is_comet := bool(context.get("is_comet_passage", false))
	var primary_omen := String(context.get("primary_omen", ""))
	var undead_mult_bp := BPS_SCALE
	var predator_mult_bp := BPS_SCALE
	var stealth_shadow_bp := 0

	if astronomy_sim != null:
		var eph := astronomy_sim.get_current_ephemeris()
		var ev: Dictionary = eph.get("events", {})
		if not context.has("is_blood_moon"):
			is_blood_moon = bool(ev.get("is_blood_moon", false))
		if not context.has("is_solar_eclipse"):
			is_eclipse = bool(ev.get("is_solar_eclipse", false))
		if not context.has("is_comet_passage"):
			is_comet = bool(ev.get("is_comet_passage", false))
		if primary_omen == "":
			primary_omen = String(ev.get("primary_omen", ""))
		undead_mult_bp = int(ev.get("undead_threat_mult_bps", BPS_SCALE))
		predator_mult_bp = int(ev.get("predator_aggression_bps", BPS_SCALE))
		stealth_shadow_bp = int(eph.get("stealth_shadow_bonus_bps", 0))

	if is_blood_moon:
		primary_omen = "omen_blood_moon"
		undead_mult_bp = maxi(undead_mult_bp, 16500)
		predator_mult_bp = maxi(predator_mult_bp, 14500)
	elif is_eclipse:
		primary_omen = "omen_solar_eclipse"
		undead_mult_bp = maxi(undead_mult_bp, 13500)
		predator_mult_bp = maxi(predator_mult_bp, 12500)

	return {
		"is_blood_moon": is_blood_moon,
		"is_solar_eclipse": is_eclipse,
		"is_comet_passage": is_comet,
		"omen_active": is_blood_moon or is_eclipse,
		"primary_omen": primary_omen,
		"undead_threat_mult_bps": undead_mult_bp,
		"predator_aggression_bps": predator_mult_bp,
		"stealth_shadow_bonus_bps": stealth_shadow_bp,
	}


func _probe_mercenary_mutiny(corridor_key: String) -> Dictionary:
	var mutinied_count := 0
	var local_mutiny := false
	var brigand_company_name := ""
	var brigand_arms := {}
	if merc_sim == null:
		return {
			"mutinied_count": 0,
			"local_mutiny": false,
			"brigand_company_name": "",
			"brigand_arms": {},
		}
	var c: Dictionary = corridors.get(corridor_key, {})
	var c_realm := int(c.get("owner_realm_id", 0))
	for cid: int in _sorted_int_keys(merc_sim.companies):
		var comp: Dictionary = merc_sim.companies[cid]
		var is_mut := bool(comp.get("company_mutinied", false)) or String(comp.get("allegiance", "")) == "brigand"
		if not is_mut:
			continue
		mutinied_count += 1
		if brigand_company_name == "":
			brigand_company_name = String(comp.get("name", "Mutinied Free Company"))
			if comp.get("arms") is Dictionary:
				brigand_arms = (comp["arms"] as Dictionary).duplicate(true)
		var emp_rid := int(comp.get("employer_realm_id", 0))
		if c_realm != 0 and (emp_rid == c_realm or emp_rid == 0):
			local_mutiny = true
			brigand_company_name = String(comp.get("name", brigand_company_name))
			if comp.get("arms") is Dictionary:
				brigand_arms = (comp["arms"] as Dictionary).duplicate(true)
	if mutinied_count > 0 and corridors.has(corridor_key):
		# Even cross-border mutinies destabilize nearby roads when local match isn't tied to an employer
		local_mutiny = true
	return {
		"mutinied_count": mutinied_count,
		"local_mutiny": local_mutiny,
		"brigand_company_name": brigand_company_name,
		"brigand_arms": brigand_arms,
	}


func _probe_caravan_corridor(corridor_key: String) -> Dictionary:
	var raided_count := 0
	var edge_patrol_safety := -1
	var edge_traffic := 0
	if caravan_sim == null:
		return {
			"raided_count": 0,
			"edge_patrol_safety": -1,
			"edge_traffic": 0,
		}
	if caravan_sim.road_edges.has(corridor_key):
		var edge: Dictionary = caravan_sim.road_edges[corridor_key]
		edge_patrol_safety = int(edge.get("patrol_safety", 50))
		edge_traffic = int(edge.get("traffic_count", 0))
	for loss: Dictionary in caravan_sim.caravan_loss_records:
		raided_count += 1
		var _unused := loss
	for cid: int in _sorted_int_keys(caravan_sim.caravans):
		var car: Dictionary = caravan_sim.caravans[cid]
		if String(car.get("status", "")) == "raided" or String(car.get("status", "")) == "destroyed":
			raided_count += 1
	return {
		"raided_count": raided_count,
		"edge_patrol_safety": edge_patrol_safety,
		"edge_traffic": edge_traffic,
	}


func _probe_fauna_hazard(biome_id: String, season: String, weather_state: String) -> Dictionary:
	var predator_boost_bp := 0
	var wildlife_species := "timber_wolf"
	var wildlife_label := "Timber Wolf Pack"
	var is_peaceful_crossing := false

	if fauna_sim != null:
		var tbl := fauna_sim.get_biome_species_table(biome_id)
		var sids: Array = tbl.get("species_ids", [])
		var has_wolf := "timber_wolf" in sids
		var has_stag := "red_stag" in sids
		var has_boar := "wild_boar" in sids
		var has_fox := "desert_fox" in sids
		var has_bat := "cave_bat" in sids

		# Check live aggressive wolf packs in FaunaEcologySim
		for hid: int in _sorted_int_keys(fauna_sim.herds):
			var h: Dictionary = fauna_sim.herds[hid]
			if String(h.get("species_id", "")) == "timber_wolf" and int(h.get("population", 0)) >= FaunaEcologySim.WOLF_RAID_POP_THRESHOLD:
				predator_boost_bp += 950

		if season == "Winter" or weather_state in ["blizzard", "snow"]:
			if has_wolf:
				wildlife_species = "timber_wolf"
				wildlife_label = "Winter Timber Wolf Pack"
				predator_boost_bp += 1100
			elif has_bat:
				wildlife_species = "cave_bat"
				wildlife_label = "Subterranean Cavern Swarm"
				predator_boost_bp += 650
		elif season == "Summer" and weather_state == "clear":
			if has_stag:
				wildlife_species = "red_stag"
				wildlife_label = "Summer Red Stag Herd Crossing"
				is_peaceful_crossing = true
			elif has_boar:
				wildlife_species = "wild_boar"
				wildlife_label = "Wild Boar Sounder"
				predator_boost_bp += 300
			elif has_fox:
				wildlife_species = "desert_fox"
				wildlife_label = "Desert Jackal & Fox Pack"
				predator_boost_bp += 350
		else:
			if has_wolf:
				wildlife_species = "timber_wolf"
				wildlife_label = "Timber Wolf Pack"
			elif has_boar:
				wildlife_species = "wild_boar"
				wildlife_label = "Tusker Boar Pack"
			elif has_fox:
				wildlife_species = "desert_fox"
				wildlife_label = "Arid Dune Predators"
			elif has_bat:
				wildlife_species = "cave_bat"
				wildlife_label = "Underdeep Stalker Swarm"
	else:
		if season == "Winter" or weather_state in ["blizzard", "snow"]:
			wildlife_species = "timber_wolf"
			wildlife_label = "Winter Timber Wolf Pack"
			predator_boost_bp += 900
		elif season == "Summer" and weather_state == "clear":
			wildlife_species = "red_stag"
			wildlife_label = "Summer Red Stag Herd Crossing"
			is_peaceful_crossing = true

	return {
		"predator_boost_bp": predator_boost_bp,
		"wildlife_species": wildlife_species,
		"wildlife_label": wildlife_label,
		"is_peaceful_crossing": is_peaceful_crossing,
	}


# ===================================================================== Weighted Encounter Deck Computation

## Computes the exact normalized fixed-point integer probability weights (sum = 10000 bp)
## across all 8 encounter archetypes for any of the 37 biomes + live Chronicle/Weather/Celestial/Mercenary/Caravan/Fauna state!
@warning_ignore("integer_division")
func compute_encounter_weights(corridor_key: String = "", biome_override: String = "", context: Dictionary = {}) -> Dictionary:
	var c: Dictionary = corridors.get(corridor_key, {})
	var bid := biome_override.strip_edges().to_lower()
	if bid == "" or not has_base(bid):
		bid = String(c.get("biome_id", "temperate_meadow"))
	if not has_base(bid):
		bid = "temperate_meadow"

	var base_arr: Array = base_of(bid)
	var raw_w := {}
	for i in ARCHETYPE_ORDER.size():
		raw_w[ARCHETYPE_ORDER[i]] = int(base_arr[i])

	var w_ctx := _probe_weather_context(context)
	var cel_ctx := _probe_celestial_context(context)
	var merc_ctx := _probe_mercenary_mutiny(corridor_key)
	var car_ctx := _probe_caravan_corridor(corridor_key)
	var fauna_ctx := _probe_fauna_hazard(bid, String(w_ctx["season"]), String(w_ctx["weather_state"]))

	var danger_bp := int(c.get("danger_bp", 3500))
	var prosperity_bp := int(c.get("prosperity_bp", 5200))
	var patrol_bp := int(c.get("patrol_bp", 4800))
	var war_bp := int(c.get("war_pressure_bp", 1200))

	# 1. Chronicle corridor tension / prosperity / war / realm patrols
	if danger_bp >= 5500:
		raw_w["brigand_toll_barricade"] = int(raw_w["brigand_toll_barricade"]) + ((danger_bp - 4500) * 55) / 100
		raw_w["overturned_tax_wagon"] = int(raw_w["overturned_tax_wagon"]) + ((danger_bp - 4500) * 28) / 100
		raw_w["wandering_pedlar"] = maxi(250, int(raw_w["wandering_pedlar"]) - ((danger_bp - 4500) * 25) / 100)
	elif danger_bp <= 3000 and prosperity_bp >= 5500:
		# Safe prosperous corridors spawn abundant Wandering Pedlars & Pilgrim Wayshrines!
		raw_w["wandering_pedlar"] = int(raw_w["wandering_pedlar"]) + 1850
		raw_w["pilgrim_wayshrine"] = int(raw_w["pilgrim_wayshrine"]) + 1450
		raw_w["brigand_toll_barricade"] = maxi(200, int(raw_w["brigand_toll_barricade"]) - 900)

	if war_bp >= 2400:
		raw_w["overturned_tax_wagon"] = int(raw_w["overturned_tax_wagon"]) + 850
		raw_w["patrol_toll_check"] = int(raw_w["patrol_toll_check"]) + 750
		raw_w["brigand_toll_barricade"] = int(raw_w["brigand_toll_barricade"]) + 650

	if patrol_bp >= 6500:
		raw_w["patrol_toll_check"] = int(raw_w["patrol_toll_check"]) + 750
		raw_w["brigand_toll_barricade"] = maxi(200, int(raw_w["brigand_toll_barricade"]) - 450)

	# 2. WeatherClimateSim shifts (blizzard / fog / storm / sandstorm vs clear summer)
	var ws := String(w_ctx["weather_state"])
	var season := String(w_ctx["season"])
	if ws == "blizzard":
		raw_w["stranded_merchant_storm"] = int(raw_w["stranded_merchant_storm"]) + 3200
		raw_w["wolf_pack_stalk"] = int(raw_w["wolf_pack_stalk"]) + 1900
		raw_w["wandering_pedlar"] = maxi(200, int(raw_w["wandering_pedlar"]) - 950)
		raw_w["patrol_toll_check"] = maxi(200, int(raw_w["patrol_toll_check"]) - 650)
	elif ws == "fog":
		raw_w["stranded_merchant_storm"] = int(raw_w["stranded_merchant_storm"]) + 2100
		raw_w["brigand_toll_barricade"] = int(raw_w["brigand_toll_barricade"]) + 750
		raw_w["pilgrim_wayshrine"] = int(raw_w["pilgrim_wayshrine"]) + 500
	elif ws in ["storm", "sandstorm"]:
		raw_w["stranded_merchant_storm"] = int(raw_w["stranded_merchant_storm"]) + 2800
		raw_w["overturned_tax_wagon"] = int(raw_w["overturned_tax_wagon"]) + 600
		raw_w["wandering_pedlar"] = maxi(200, int(raw_w["wandering_pedlar"]) - 800)
	elif ws == "snow":
		raw_w["stranded_merchant_storm"] = int(raw_w["stranded_merchant_storm"]) + 1400
		raw_w["wolf_pack_stalk"] = int(raw_w["wolf_pack_stalk"]) + 1100
	elif ws == "clear" and season in ["Spring", "Summer"]:
		raw_w["wandering_pedlar"] = int(raw_w["wandering_pedlar"]) + 650
		raw_w["pilgrim_wayshrine"] = int(raw_w["pilgrim_wayshrine"]) + 450

	# 3. FaunaEcologySim 37-biome wildlife road hazard boost
	raw_w["wolf_pack_stalk"] = int(raw_w["wolf_pack_stalk"]) + int(fauna_ctx["predator_boost_bp"])
	if bool(fauna_ctx["is_peaceful_crossing"]):
		# Summer stag crossings are scenic & lower predatory danger
		raw_w["wolf_pack_stalk"] = maxi(350, int(raw_w["wolf_pack_stalk"]) - 350)

	# 4. MercenaryCompanySim mutiny coupling -> massive Brigand Toll Barricade spike!
	if bool(merc_ctx["local_mutiny"]) or int(merc_ctx["mutinied_count"]) > 0:
		var mut_spike := 3800 + mini(2400, (int(merc_ctx["mutinied_count"]) - 1) * 1100)
		raw_w["brigand_toll_barricade"] = int(raw_w["brigand_toll_barricade"]) + mut_spike
		raw_w["overturned_tax_wagon"] = int(raw_w["overturned_tax_wagon"]) + 900
		raw_w["wandering_pedlar"] = maxi(200, int(raw_w["wandering_pedlar"]) - 700)

	# 5. CaravanRouteSim raided corridor vs safe trade-road coupling
	if int(car_ctx["raided_count"]) > 0:
		raw_w["brigand_toll_barricade"] = int(raw_w["brigand_toll_barricade"]) + mini(2200, int(car_ctx["raided_count"]) * 1100)
		raw_w["overturned_tax_wagon"] = int(raw_w["overturned_tax_wagon"]) + 650
	var edge_safe := int(car_ctx["edge_patrol_safety"])
	if edge_safe >= 0:
		if edge_safe <= 35:
			raw_w["brigand_toll_barricade"] = int(raw_w["brigand_toll_barricade"]) + 1250
		elif edge_safe >= 70:
			raw_w["wandering_pedlar"] = int(raw_w["wandering_pedlar"]) + 950
			raw_w["pilgrim_wayshrine"] = int(raw_w["pilgrim_wayshrine"]) + 750

	# 6. AstronomyOmensSim Blood Moon / Solar Eclipse gate & surge!
	# STRICT INVARIANT: `blood_moon_revenant` is 0 under normal skies!
	if bool(cel_ctx["omen_active"]):
		var bfam := String((biome_meta.get(bid, {}) as Dictionary).get("family", "temperate"))
		var dark_bonus := 1400 if bfam in ["dark", "arcane", "volcanic"] else 0
		var omen_surge := (4200 if bool(cel_ctx["is_blood_moon"]) else 3100) + dark_bonus
		raw_w["blood_moon_revenant"] = omen_surge
		raw_w["wolf_pack_stalk"] = int(raw_w["wolf_pack_stalk"]) + 850
		raw_w["wandering_pedlar"] = maxi(150, int(raw_w["wandering_pedlar"]) / 2)
		raw_w["pilgrim_wayshrine"] = maxi(300, (int(raw_w["pilgrim_wayshrine"]) * 65) / 100)
	else:
		raw_w["blood_moon_revenant"] = 0

	# Normalize exact integer basis points summing to 10000 bp (largest-remainder deterministic distribution!)
	var total_raw := 0
	for ak: String in ARCHETYPE_ORDER:
		total_raw += maxi(0, int(raw_w[ak]))
	if total_raw <= 0:
		total_raw = 1

	var norm_bp := {}
	var sum_bp := 0
	var best_ak := ARCHETYPE_ORDER[0]
	var best_w := -1
	for ak: String in ARCHETYPE_ORDER:
		var wv := maxi(0, int(raw_w[ak]))
		var bp := (wv * BPS_SCALE) / total_raw if wv > 0 else 0
		norm_bp[ak] = bp
		sum_bp += bp
		if wv > best_w:
			best_w = wv
			best_ak = ak
	var rem := BPS_SCALE - sum_bp
	if rem != 0:
		norm_bp[best_ak] = int(norm_bp[best_ak]) + rem

	var effective_danger_bp := clampi(
		danger_bp
		+ (1600 if bool(merc_ctx["local_mutiny"]) else 0)
		+ (1400 if bool(cel_ctx["omen_active"]) else 0)
		+ (900 if ws in ["blizzard", "storm", "sandstorm"] else 0)
		+ mini(1200, int(car_ctx["raided_count"]) * 600),
		0, BPS_SCALE
	)

	return {
		"ok": true,
		"corridor_key": corridor_key,
		"biome_id": bid,
		"biome_name": String((biome_meta.get(bid, {}) as Dictionary).get("name", bid.capitalize())),
		"weather_state": ws,
		"season": season,
		"celestial": cel_ctx,
		"mercenary": merc_ctx,
		"caravan": car_ctx,
		"fauna": fauna_ctx,
		"effective_danger_bp": effective_danger_bp,
		"raw_weights": raw_w,
		"weights_bp": norm_bp,
		"top_archetype": best_ak,
	}


# ===================================================================== Authoritative Slot-Scoped Command Entry Point

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	var sl: Dictionary = slots[slot_id]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 1

	var res: Dictionary
	match op:
		&"enc_scout_corridor":
			res = scout_corridor(slot_id, String(args.get("corridor_key", "")), args)
		&"enc_roll_encounter":
			res = roll_encounter(
				slot_id,
				String(args.get("corridor_key", "")),
				String(args.get("biome_id", "")),
				args
			)
		&"enc_resolve_approach":
			res = resolve_encounter(
				slot_id,
				int(args.get("encounter_id", 0)),
				String(args.get("approach", "")),
				args
			)
		&"enc_trade_pedlar":
			var t_ctx := args.duplicate(true)
			res = resolve_encounter(
				slot_id,
				int(args.get("encounter_id", 0)),
				"TRADE_CURIO",
				t_ctx
			)
		&"enc_patrol_sweep":
			res = patrol_sweep(slot_id, String(args.get("corridor_key", "")), args)
		_:
			res = {"ok": false, "error": "unknown_encounter_command:%s" % String(op)}

	command_history.append({
		"op": String(op),
		"slot_id": slot_id,
		"tick": current_tick,
		"ok": bool(res.get("ok", false)),
		"error": String(res.get("error", "")),
	})
	return res


# ===================================================================== 1. enc_scout_corridor

func scout_corridor(slot_id: int, corridor_key: String, context: Dictionary = {}) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	var ck := corridor_key
	if ck == "" and not corridors.is_empty():
		ck = _sorted_str_keys(corridors)[0]
	var w := compute_encounter_weights(ck, String(context.get("biome_id", "")), context)
	w["slot_id"] = slot_id
	w["corridor"] = get_corridor(ck)
	return w


# ===================================================================== 2. enc_roll_encounter

func roll_encounter(
	slot_id: int,
	corridor_key: String = "",
	biome_override: String = "",
	context: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}

	var ck := corridor_key
	if ck == "" and not corridors.is_empty():
		ck = _sorted_str_keys(corridors)[0]
	var w_info := compute_encounter_weights(ck, biome_override, context)
	var w_bp: Dictionary = w_info["weights_bp"]
	var bid := String(w_info["biome_id"])
	var cel_ctx: Dictionary = w_info["celestial"]
	var merc_ctx: Dictionary = w_info["mercenary"]
	var fauna_ctx: Dictionary = w_info["fauna"]
	var c: Dictionary = corridors.get(ck, {})

	var chosen := ""
	var forced := String(context.get("force_archetype", "")).strip_edges().to_lower()
	if forced != "":
		if not ARCHETYPE_SPECS.has(forced):
			return {"ok": false, "error": "invalid_archetype:%s" % forced}
		chosen = forced
	else:
		var roll_bp := RealmRng.draw_int_range(
			world_seed,
			(slot_id + 1) * 131071 + RealmRng.hash_string(ck + "|" + bid),
			RealmRng.STREAM_TRV_ENCOUNTER,
			next_encounter_seq,
			current_tick,
			0,
			BPS_SCALE - 1
		)
		var acc := 0
		for ak: String in ARCHETYPE_ORDER:
			var wt := int(w_bp.get(ak, 0))
			if wt <= 0:
				continue
			acc += wt
			if roll_bp < acc:
				chosen = ak
				break
		if chosen == "":
			chosen = String(w_info["top_archetype"])

	var spec: Dictionary = ARCHETYPE_SPECS[chosen]
	var enc_id := _alloc_id64(slot_id, RealmRng.STREAM_TRV_ENCOUNTER, 41, next_encounter_seq)
	next_encounter_seq += 1

	# Deterministic stocked curios for Pedlar / Wayshrine / Stranded Merchant
	var curio_idx := posmod(int(enc_id & 0x7FFF), PEDLAR_CURIO_ORDER.size())
	var stocked_sku := String(context.get("curio_sku", PEDLAR_CURIO_ORDER[curio_idx]))
	if not PEDLAR_CURIO_CATALOG.has(stocked_sku):
		stocked_sku = PEDLAR_CURIO_ORDER[0]

	# Live heraldic arms for the encounter (mutinied Free Company arms on brigand ambush, or Chronicle realm arms!)
	var banner_arms := {}
	var faction_label := String(c.get("owner_realm_name", "Crown Highway"))
	if chosen == "brigand_toll_barricade" and not (merc_ctx["brigand_arms"] as Dictionary).is_empty():
		banner_arms = (merc_ctx["brigand_arms"] as Dictionary).duplicate(true)
		faction_label = "%s (Mutinied Brigands)" % String(merc_ctx["brigand_company_name"])
	else:
		var did_sn := StringName(String(spec["diorama_id"]))
		var cult := String(c.get("culture_id", "imperial"))
		banner_arms = RoadEncounterVoxelBuilder._resolve_arms({
			"entity_id": int(enc_id & 0x7FFFFFFF),
			"culture_id": cult,
			"banner_name": faction_label,
		}, did_sn, int(world_seed & 0x7FFFFFFF))

	var toll_cp := int(spec["base_toll_cp"])
	if chosen == "brigand_toll_barricade" and bool(merc_ctx["local_mutiny"]):
		toll_cp += 35
	if context.has("toll_cp"):
		toll_cp = maxi(0, int(context["toll_cp"]))

	var gx := int(c.get("gx", 24 + posmod(next_encounter_seq * 7, 28)))
	var gz := int(c.get("gz", 24 + posmod(next_encounter_seq * 11, 28)))
	var realm_id := int(c.get("owner_realm_id", 1))
	var setl_id := int(c.get("from_id", 1))

	var enc_rec := {
		"encounter_id": enc_id,
		"slot_id": slot_id,
		"corridor_key": ck,
		"road_name": String(c.get("road_name", "Frontier Track (%s)" % bid)),
		"realm_id": realm_id,
		"realm_name": faction_label,
		"settlement_id": setl_id,
		"biome_id": bid,
		"archetype": chosen,
		"label": String(spec["label"]),
		"diorama_id": String(spec["diorama_id"]),
		"status": "open",                      # "open", "resolved", "expired"
		"weather_state": String(w_info["weather_state"]),
		"season": String(w_info["season"]),
		"celestial_omen": String(cel_ctx["primary_omen"]),
		"stealth_shadow_bonus_bps": int(cel_ctx["stealth_shadow_bonus_bps"]),
		"wildlife_species": String(fauna_ctx["wildlife_species"]),
		"wildlife_label": String(fauna_ctx["wildlife_label"]),
		"mutinied_brigands": bool(merc_ctx["local_mutiny"]) and chosen == "brigand_toll_barricade",
		"brigand_company_name": String(merc_ctx["brigand_company_name"]) if chosen == "brigand_toll_barricade" else "",
		"threat_bp": int(spec["threat_bp"]) + (900 if bool(merc_ctx["local_mutiny"]) and chosen == "brigand_toll_barricade" else 0),
		"toll_cp": toll_cp,
		"clear_bounty_cp": int(spec["clear_bounty_cp"]),
		"stocked_curio_sku": stocked_sku,
		"gx": gx,
		"gz": gz,
		"arms": banner_arms,
		"created_tick": current_tick,
		"resolved_tick": 0,
		"resolved_approach": "",
		"outcome_code": "",
	}
	encounters[enc_id] = enc_rec
	if corridors.has(ck):
		var cor: Dictionary = corridors[ck]
		cor["encounters_spawned"] = int(cor["encounters_spawned"]) + 1

	# Post immediate road hazard alert on NoticeFeed for brigand extortion / Blood Moon omen!
	if notice_feed != null and notice_feed.has_slot(slot_id):
		if chosen == "brigand_toll_barricade":
			var msg := "Toll Extortion Alert on %s: %s blocking the highway (%d cp toll demanded)." % [
				String(enc_rec["road_name"]), faction_label, toll_cp
			]
			notice_feed.push_event(slot_id, "ThreatEscalated", _make_notice_ctx(slot_id, setl_id, 0.80, msg, false))
		elif chosen == "blood_moon_revenant":
			var bmsg := "Blood-Moon Omen on %s: Crossroads Revenant stalks travellers beneath crimson skies!" % String(enc_rec["road_name"])
			notice_feed.push_event(slot_id, "MonsterRaid", _make_notice_ctx(slot_id, setl_id, 0.88, bmsg, false))

	return {
		"ok": true,
		"encounter_id": enc_id,
		"encounter": enc_rec.duplicate(true),
		"weights_bp": w_bp.duplicate(true),
		"effective_danger_bp": int(w_info["effective_danger_bp"]),
	}


## Marks an open encounter expired (exercises `encounter_closed` negative control!).
func expire_encounter(enc_id: int) -> Dictionary:
	if not encounters.has(enc_id):
		return {"ok": false, "error": "unknown_encounter_id"}
	var enc: Dictionary = encounters[enc_id]
	if String(enc["status"]) != "open":
		return {"ok": false, "error": "encounter_closed", "status": String(enc["status"])}
	enc["status"] = "expired"
	enc["resolved_tick"] = current_tick
	return {"ok": true, "encounter_id": enc_id, "status": "expired"}


# ===================================================================== 3. Multi-Resolution Outcome Engine

## Resolves an open encounter for `slot_id` using one of the 8 tactical RPG approaches:
## `PARLEY_INTIMIDATE`, `BRIBE_TOLL`, `STEALTH_BYPASS`, `COMBAT_CLEAR`,
## `TRADE_CURIO`, `BLESS_SHRINE`, `RESCUE_ESCORTS`, `LOOT_WRECKAGE`.
@warning_ignore("integer_division")
func resolve_encounter(
	slot_id: int,
	enc_id: int,
	approach: String,
	context: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if not encounters.has(enc_id):
		return {"ok": false, "error": "unknown_encounter_id"}

	var enc: Dictionary = encounters[enc_id]
	# Strict 2P Co-op isolation: Slot A cannot hijack Slot B's encounter!
	if int(enc["slot_id"]) != slot_id:
		return {"ok": false, "error": "encounter_slot_mismatch", "owner_slot": int(enc["slot_id"])}

	# Strict negative control: already resolved or expired encounters CANNOT be re-resolved!
	var cur_status := String(enc["status"])
	if cur_status != "open":
		return {"ok": false, "error": "encounter_closed", "status": cur_status}

	var app := approach.strip_edges().to_upper()
	if not (app in APPROACH_ORDER):
		return {"ok": false, "error": "invalid_approach", "approach": app}

	var arch := String(enc["archetype"])
	var spec: Dictionary = ARCHETYPE_SPECS[arch]
	var allowed: Array = spec["approaches"]
	if not (app in allowed):
		return {
			"ok": false,
			"error": "invalid_approach",
			"archetype": arch,
			"approach": app,
			"allowed_approaches": allowed.duplicate(),
		}

	var sl: Dictionary = slots[slot_id]
	var ck := String(enc["corridor_key"])
	var rid := int(enc["realm_id"])
	var setl_id := int(enc["settlement_id"])
	var gx := int(enc["gx"])
	var gz := int(enc["gz"])

	var coin_delta := 0
	var rep_delta_bp := 0
	var notoriety_delta_bp := 0
	var bounty_delta_cp := 0
	var standing_delta := 0
	var danger_delta_bp := 0
	var minted_item_id := 0
	var minted_item_name := ""
	var carto_pin_id := 0
	var carto_pin_type := ""
	var outcome_code := ""
	var summary := ""
	var check_score := 0
	var check_dc := 0
	var check_passed := true

	match app:
		"BRIBE_TOLL":
			var toll_cp := maxi(10, int(enc.get("toll_cp", 60)))
			if int(sl["coin_cp"]) < toll_cp:
				# Strict negative control: broke bribe rejected, encounter remains OPEN!
				return {
					"ok": false,
					"error": "insufficient_funds",
					"required_cp": toll_cp,
					"available_cp": int(sl["coin_cp"]),
				}
			coin_delta = -toll_cp
			sl["coin_cp"] = int(sl["coin_cp"]) - toll_cp
			sl["tolls_bribed"] = int(sl["tolls_bribed"]) + 1
			rep_delta_bp = -100 if arch == "brigand_toll_barricade" else 0
			outcome_code = "toll_paid_safe_passage"
			summary = "Paid %d cp toll to pass %s unharmed." % [toll_cp, String(enc["label"])]
			if arch == "brigand_toll_barricade":
				var pin_res := _mark_cartography_pin(slot_id, gx, gz, "danger", "Brigand Toll Trap: %s" % String(enc["road_name"]).left(26), "Active toll barricade noted on highway.")
				carto_pin_id = int(pin_res.get("pin_id", 0))
				carto_pin_type = "danger" if carto_pin_id != 0 else ""
				if not (ck in (sl["discovered_traps"] as Array)):
					(sl["discovered_traps"] as Array).append(ck)
			_emit_notice(slot_id, "deed", "Bribe", setl_id, 0.68, summary)

		"PARLEY_INTIMIDATE":
			var p_skill := int(sl["parley_skill"]) + int(context.get("parley_bonus", 0))
			var rep_bonus := (int(sl["reputation_bp"]) - 5000) / 200
			var roll := RealmRng.draw_int_range(world_seed, enc_id, RealmRng.STREAM_PPL_DECISION, 1, current_tick, 0, 25)
			check_score = p_skill + rep_bonus + roll
			check_dc = 42 + int(enc["threat_bp"]) / 220
			check_passed = check_score >= check_dc
			if check_passed:
				rep_delta_bp = 280
				danger_delta_bp = -650
				standing_delta = 6
				outcome_code = "parley_succeeded"
				summary = "Commanding parley won free passage past %s (score %d >= DC %d)." % [String(enc["label"]), check_score, check_dc]
			else:
				var scrape_cp := mini(int(sl["coin_cp"]), 25)
				coin_delta = -scrape_cp
				sl["coin_cp"] = int(sl["coin_cp"]) - scrape_cp
				rep_delta_bp = -120
				outcome_code = "parley_strained"
				summary = "Tense parley at %s cost %d cp in hurried concessions (score %d < DC %d)." % [String(enc["label"]), scrape_cp, check_score, check_dc]
			_emit_notice(slot_id, "deed", "Mediate" if check_passed else "Threaten", setl_id, 0.70, summary)

		"STEALTH_BYPASS":
			var s_skill := int(sl["stealth_skill"]) + int(context.get("stealth_bonus", 0))
			var weather_cover := 14 if String(enc["weather_state"]) in ["fog", "blizzard", "storm"] else 0
			var night_cover := int(enc.get("stealth_shadow_bonus_bps", 0)) / 180
			var roll := RealmRng.draw_int_range(world_seed, enc_id, RealmRng.STREAM_TRV_ENCOUNTER, 7, current_tick, 0, 22)
			check_score = s_skill + weather_cover + night_cover + roll
			check_dc = 40 + int(enc["threat_bp"]) / 260
			check_passed = check_score >= check_dc
			sl["stealth_bypasses"] = int(sl["stealth_bypasses"]) + 1
			if check_passed:
				rep_delta_bp = 120
				outcome_code = "stealth_clean_bypass"
				summary = "Slipped silently past %s through the verge (score %d >= DC %d)." % [String(enc["label"]), check_score, check_dc]
			else:
				var drop_cp := mini(int(sl["coin_cp"]), 18)
				coin_delta = -drop_cp
				sl["coin_cp"] = int(sl["coin_cp"]) - drop_cp
				outcome_code = "stealth_narrow_escape"
				summary = "Spotted skirting %s; escaped with a hasty %d cp loss." % [String(enc["label"]), drop_cp]
			if arch in ["brigand_toll_barricade", "wolf_pack_stalk", "blood_moon_revenant"]:
				var pin_res := _mark_cartography_pin(slot_id, gx, gz, "danger", "Scouted Trap: %s" % String(enc["road_name"]).left(28), "Bypassed silently and charted for travellers.")
				carto_pin_id = int(pin_res.get("pin_id", 0))
				carto_pin_type = "danger" if carto_pin_id != 0 else ""
				if not (ck in (sl["discovered_traps"] as Array)):
					(sl["discovered_traps"] as Array).append(ck)

		"COMBAT_CLEAR":
			var c_skill := int(sl["combat_skill"]) + int(context.get("combat_bonus", 0))
			var ward_bonus := (int(sl["omen_ward_bp"]) / 250) if arch == "blood_moon_revenant" else 0
			var roll := RealmRng.draw_int_range(world_seed, enc_id, RealmRng.STREAM_POL_BATTLE, 3, current_tick, 0, 25)
			check_score = c_skill + ward_bonus + roll
			check_dc = 38 + int(enc["threat_bp"]) / 230
			check_passed = check_score >= check_dc
			if check_passed:
				var bounty_award := maxi(65, int(enc["clear_bounty_cp"]))
				coin_delta = bounty_award
				sl["coin_cp"] = int(sl["coin_cp"]) + bounty_award
				sl["ambushes_cleared"] = int(sl["ambushes_cleared"]) + 1
				rep_delta_bp = 520 if arch != "patrol_toll_check" else -900
				notoriety_delta_bp = 1800 if arch == "patrol_toll_check" else 0
				bounty_delta_cp = 260 if arch == "patrol_toll_check" else 0
				standing_delta = -30 if arch == "patrol_toll_check" else 18
				danger_delta_bp = -int(spec["danger_reduction_bp"]) if arch != "patrol_toll_check" else 1200
				if corridors.has(ck) and arch != "patrol_toll_check":
					var cor: Dictionary = corridors[ck]
					cor["ambushes_cleared"] = int(cor["ambushes_cleared"]) + 1
				outcome_code = "combat_threat_cleared"
				summary = "Cleared %s on %s (+%d cp bounty; corridor danger %+d bp)." % [
					String(enc["label"]), String(enc["road_name"]), bounty_award, danger_delta_bp
				]
				if arch != "patrol_toll_check":
					_emit_notice(slot_id, "event", "SiteCleared", setl_id, 0.84, summary)
					_emit_notice(slot_id, "deed", "Defeat", setl_id, 0.78, summary)
				else:
					_emit_notice(slot_id, "event", "BountyPosted", setl_id, 0.86, "Assaulted realm road patrol on %s! Bounty +%d cp." % [String(enc["road_name"]), bounty_delta_cp])
			else:
				var mend_cp := mini(int(sl["coin_cp"]), 35)
				coin_delta = -mend_cp
				sl["coin_cp"] = int(sl["coin_cp"]) - mend_cp
				outcome_code = "combat_repulsed"
				summary = "Forced to withdraw from %s (gear mend -%d cp)." % [String(enc["label"]), mend_cp]
				_emit_notice(slot_id, "deed", "Yield", setl_id, 0.74, summary)

		"TRADE_CURIO":
			var sku := String(context.get("curio_sku", enc["stocked_curio_sku"])).strip_edges().to_lower()
			if not PEDLAR_CURIO_CATALOG.has(sku):
				sku = String(enc["stocked_curio_sku"])
			var cspec: Dictionary = PEDLAR_CURIO_CATALOG[sku]
			var price_cp := int(cspec["price_cp"])
			if int(sl["coin_cp"]) < price_cp:
				return {
					"ok": false,
					"error": "insufficient_funds",
					"required_cp": price_cp,
					"available_cp": int(sl["coin_cp"]),
					"curio_sku": sku,
				}
			coin_delta = -price_cp
			sl["coin_cp"] = int(sl["coin_cp"]) - price_cp
			sl["curios_bought"] = int(sl["curios_bought"]) + 1
			rep_delta_bp = 140
			var m_res := _mint_ledger_item(
				slot_id,
				sku,
				String(cspec["display_name"]),
				int(cspec["appraised_cp"]),
				float(cspec["weight_kg"]),
				float(cspec["volume_l"]),
				cspec["tags"] as Array,
				String(cspec["doc"]),
				String(enc["road_name"]),
				"pedlar_curio"
			)
			minted_item_id = int(m_res["item_id"])
			minted_item_name = String(cspec["display_name"])
			outcome_code = "curio_purchased"
			summary = "Purchased %s from %s for %d cp (ItemLedger $i64 minted)." % [minted_item_name, String(enc["label"]), price_cp]
			_emit_notice(slot_id, "deed", "Trade", setl_id, 0.74, summary)

		"BLESS_SHRINE":
			var offer_cp := clampi(int(context.get("offer_cp", 15)), 0, 500)
			if offer_cp > int(sl["coin_cp"]):
				return {
					"ok": false,
					"error": "insufficient_funds",
					"required_cp": offer_cp,
					"available_cp": int(sl["coin_cp"]),
				}
			coin_delta = -offer_cp
			sl["coin_cp"] = int(sl["coin_cp"]) - offer_cp
			sl["shrines_blessed"] = int(sl["shrines_blessed"]) + 1
			sl["blessing_charges"] = int(sl["blessing_charges"]) + 1
			sl["omen_ward_bp"] = clampi(int(sl["omen_ward_bp"]) + 2500, 0, BPS_SCALE)
			rep_delta_bp = 260
			standing_delta = 10
			danger_delta_bp = -550 if arch == "blood_moon_revenant" else -350
			# Auto-mark Pilgrim Wayshrine onto player's Fog-of-War CartographySim chart!
			var pin_res := _mark_cartography_pin(
				slot_id,
				gx,
				gz,
				"shelter",
				"Pilgrim Wayshrine: %s" % String(enc["road_name"]).left(24),
				"Consecrated wayside sanctuary with votive candles and warm hearth."
			)
			carto_pin_id = int(pin_res.get("pin_id", 0))
			carto_pin_type = "shelter" if carto_pin_id != 0 else ""
			if not (ck in (sl["discovered_wayshrines"] as Array)):
				(sl["discovered_wayshrines"] as Array).append(ck)
			outcome_code = "wayshrine_blessed"
			summary = "Lit beeswax candles at %s (+1 blessing, +2500 bp omen ward; Wayshrine pinned on chart)." % String(enc["label"])
			_emit_notice(slot_id, "deed", "Consecrate", setl_id, 0.78, summary)
			_emit_notice(slot_id, "event", "Rite", setl_id, 0.76, summary)

		"RESCUE_ESCORTS":
			var reward_cp := 320 if arch == "overturned_tax_wagon" else 210
			coin_delta = reward_cp
			sl["coin_cp"] = int(sl["coin_cp"]) + reward_cp
			sl["escorts_rescued"] = int(sl["escorts_rescued"]) + 1
			rep_delta_bp = 680 if arch == "overturned_tax_wagon" else 480
			standing_delta = 26 if arch == "overturned_tax_wagon" else 16
			danger_delta_bp = -1400 if arch == "overturned_tax_wagon" else -700
			# Mint authentic `$i64` Royal Tax-Coffer Commendation Writ into ItemLedger!
			var writ_sku := "royal_tax_commendation_writ" if arch == "overturned_tax_wagon" else "merchant_gratitude_bond"
			var writ_name := "Royal Exchequer Commendation Writ (%s)" % String(enc["realm_name"]).left(24) if arch == "overturned_tax_wagon" else "Stranded Factor's Gratitude Bond"
			var writ_val := 260 if arch == "overturned_tax_wagon" else 150
			var m_res := _mint_ledger_item(
				slot_id,
				writ_sku,
				writ_name,
				writ_val,
				0.10,
				0.10,
				["royal_writ", "commendation", "road_warden", "sellable"],
				"Wax-sealed commendation writ awarded for rescuing %s along %s." % [String(enc["label"]), String(enc["road_name"])],
				String(enc["road_name"]),
				"royal_commendation"
			)
			minted_item_id = int(m_res["item_id"])
			minted_item_name = writ_name
			outcome_code = "escorts_rescued_commended"
			summary = "Rescued escorts at %s (+%d cp reward, +%d standing, Royal Commendation Writ minted)!" % [
				String(enc["label"]), reward_cp, standing_delta
			]
			_emit_notice(slot_id, "deed", "Rescue", setl_id, 0.88, summary)
			_emit_notice(slot_id, "event", "CaravanRecovered", setl_id, 0.85, summary)

		"LOOT_WRECKAGE":
			var plunder_cp := 440 if arch == "overturned_tax_wagon" else 220
			coin_delta = plunder_cp
			sl["coin_cp"] = int(sl["coin_cp"]) + plunder_cp
			sl["wrecks_looted"] = int(sl["wrecks_looted"]) + 1
			rep_delta_bp = -950 if arch == "overturned_tax_wagon" else -650
			notoriety_delta_bp = 2850 if arch == "overturned_tax_wagon" else 1850
			bounty_delta_cp = 450 if arch == "overturned_tax_wagon" else 240
			standing_delta = -42 if arch == "overturned_tax_wagon" else -25
			danger_delta_bp = 950
			var loot_sku := "plundered_royal_tax_coffer" if arch == "overturned_tax_wagon" else "stolen_wayfarer_strongbox"
			var loot_name := "Plundered Royal Tax Coffer (%s)" % String(enc["realm_name"]).left(22) if arch == "overturned_tax_wagon" else "Stolen Roadside Strongbox"
			var m_res := _mint_ledger_item(
				slot_id,
				loot_sku,
				loot_name,
				plunder_cp,
				3.20,
				2.40,
				["contraband", "stolen", "tax_coffer"],
				"Iron-bound royal coffer seized illegally from %s on %s." % [String(enc["label"]), String(enc["road_name"])],
				String(enc["road_name"]),
				"highway_plunder"
			)
			minted_item_id = int(m_res["item_id"])
			minted_item_name = loot_name
			outcome_code = "wreckage_looted_wanted"
			summary = "WANTED: Plundered %s on %s (+%d cp ill-gotten coin, +%d bp notoriety, +%d cp royal bounty)!" % [
				String(enc["label"]), String(enc["road_name"]), plunder_cp, notoriety_delta_bp, bounty_delta_cp
			]
			_emit_notice(slot_id, "deed", "Theft", setl_id, 0.90, summary)
			_emit_notice(slot_id, "event", "BountyPosted", setl_id, 0.92, summary)

	# Commit unified slot & corridor state deltas
	sl["reputation_bp"] = clampi(int(sl["reputation_bp"]) + rep_delta_bp, 0, BPS_SCALE)
	sl["notoriety_bp"] = clampi(int(sl["notoriety_bp"]) + notoriety_delta_bp, 0, BPS_SCALE)
	sl["bounty_cp"] = maxi(0, int(sl["bounty_cp"]) + bounty_delta_cp)
	sl["encounters_resolved"] = int(sl["encounters_resolved"]) + 1
	if standing_delta != 0:
		var smap: Dictionary = sl["realm_standing"]
		var rk := str(rid)
		smap[rk] = clampi(int(smap.get(rk, 0)) + standing_delta, -100, 100)

	var corridor_danger_after := 0
	if corridors.has(ck):
		var cor: Dictionary = corridors[ck]
		cor["danger_bp"] = clampi(int(cor["danger_bp"]) + danger_delta_bp, 400, BPS_SCALE)
		if danger_delta_bp < 0:
			cor["patrol_bp"] = clampi(int(cor["patrol_bp"]) + (-danger_delta_bp) / 3, 0, BPS_SCALE)
		corridor_danger_after = int(cor["danger_bp"])

	enc["status"] = "resolved"
	enc["resolved_tick"] = current_tick
	enc["resolved_approach"] = app
	enc["outcome_code"] = outcome_code

	var log_rec := {
		"encounter_id": enc_id,
		"slot_id": slot_id,
		"corridor_key": ck,
		"biome_id": String(enc["biome_id"]),
		"archetype": arch,
		"approach": app,
		"outcome_code": outcome_code,
		"check_passed": check_passed,
		"check_score": check_score,
		"check_dc": check_dc,
		"coin_delta_cp": coin_delta,
		"reputation_delta_bp": rep_delta_bp,
		"notoriety_delta_bp": notoriety_delta_bp,
		"bounty_delta_cp": bounty_delta_cp,
		"standing_delta": standing_delta,
		"danger_delta_bp": danger_delta_bp,
		"corridor_danger_after_bp": corridor_danger_after,
		"minted_item_id": minted_item_id,
		"minted_item_name": minted_item_name,
		"carto_pin_id": carto_pin_id,
		"carto_pin_type": carto_pin_type,
		"summary": summary,
		"tick": current_tick,
	}
	resolution_log.append(log_rec)

	var out := log_rec.duplicate(true)
	out["ok"] = true
	out["slot_coin_cp"] = int(sl["coin_cp"])
	out["slot_reputation_bp"] = int(sl["reputation_bp"])
	out["slot_notoriety_bp"] = int(sl["notoriety_bp"])
	out["slot_bounty_cp"] = int(sl["bounty_cp"])
	return out


# ===================================================================== 5. enc_patrol_sweep

func patrol_sweep(slot_id: int, corridor_key: String, _context: Dictionary = {}) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	var ck := corridor_key
	if ck == "" and not corridors.is_empty():
		ck = _sorted_str_keys(corridors)[0]
	if not corridors.has(ck):
		return {"ok": false, "error": "unknown_corridor"}

	var sl: Dictionary = slots[slot_id]
	var cor: Dictionary = corridors[ck]
	var prev_danger := int(cor["danger_bp"])
	var reduction := clampi(1100 + int(sl["combat_skill"]) * 8, 900, 2200)
	cor["danger_bp"] = clampi(prev_danger - reduction, 400, BPS_SCALE)
	cor["patrol_bp"] = clampi(int(cor["patrol_bp"]) + 900, 0, BPS_SCALE)

	var stipend_cp := 95
	sl["coin_cp"] = int(sl["coin_cp"]) + stipend_cp
	sl["reputation_bp"] = clampi(int(sl["reputation_bp"]) + 240, 0, BPS_SCALE)
	var rid := int(cor["owner_realm_id"])
	var smap: Dictionary = sl["realm_standing"]
	smap[str(rid)] = clampi(int(smap.get(str(rid), 0)) + 10, -100, 100)

	var msg := "Road-Warden Patrol Sweep secured %s (danger %d -> %d bp; +%d cp stipend)." % [
		String(cor["road_name"]), prev_danger, int(cor["danger_bp"]), stipend_cp
	]
	_emit_notice(slot_id, "event", "SiteCleared", int(cor["from_id"]), 0.78, msg)
	var rec := {
		"slot_id": slot_id,
		"corridor_key": ck,
		"danger_before_bp": prev_danger,
		"danger_after_bp": int(cor["danger_bp"]),
		"stipend_cp": stipend_cp,
		"tick": current_tick,
	}
	patrol_log.append(rec)
	var out := rec.duplicate(true)
	out["ok"] = true
	return out


# ===================================================================== Live ItemLedger, CartographySim & NoticeFeed Helpers

func _mint_ledger_item(
	slot_id: int,
	sku: String,
	display_name: String,
	value_cp: int,
	weight_kg: float,
	volume_l: float,
	tags: Array,
	doc: String,
	place_name: String,
	promo_reason: String
) -> Dictionary:
	var sl: Dictionary = slots[slot_id]
	var iid := 0
	if item_ledger != null and item_ledger.is_slot_active(slot_id):
		var ldst: Dictionary = item_ledger.slot_state(slot_id)
		iid = item_ledger._alloc_item_id(slot_id)
		var loot_row := {
			"display_name": display_name,
			"sku": sku,
			"tags": tags.duplicate(),
			"uses": ["trade", "roadcraft"],
			"doc": doc,
			"value": float(value_cp),
		}
		var item := ItemModel.create_loot_unique(iid, sku, loot_row, {
			"world_seed": world_seed,
			"maker_id": int(sl["person_id"]),
			"maker_name": String(sl["name"]),
			"origin_settlement": place_name,
			"display_name": display_name,
			"weight_kg": weight_kg,
			"volume_l": volume_l,
			"year": current_year,
			"tick": maxi(current_tick, item_ledger.current_tick),
			"owner_of_record": int(sl["person_id"]),
			"holder_id": int(sl["person_id"]),
			"looter_name": String(sl["name"]),
			"found_place": place_name,
		})
		item.promote(
			"road_encounter:%s" % promo_reason,
			maxi(current_tick, item_ledger.current_tick),
			current_year,
			int(sl["person_id"]),
			String(sl["name"]),
			place_name
		)
		item.record_event(
			"named",
			maxi(current_tick, item_ledger.current_tick),
			current_year,
			int(sl["person_id"]),
			String(sl["name"]),
			place_name,
			doc
		)
		(ldst["items"] as Dictionary)[iid] = item
		item_ledger._track_promotion(ldst, iid)
		item_ledger._recompute_encumbrance(ldst)
	else:
		iid = _alloc_id64(slot_id, RealmRng.STREAM_CNT_LOOT, 73, next_curio_seq)
		next_curio_seq += 1

	(sl["minted_item_ids"] as Array).append(iid)
	return {"ok": true, "item_id": iid}


func _mark_cartography_pin(slot_id: int, gx: int, gz: int, pin_type: String, label: String, note: String) -> Dictionary:
	if cartography_sim == null or not cartography_sim.is_slot_active(slot_id):
		return {"ok": false, "pin_id": 0}
	var cx := clampi(gx, 1, CartographySim.GRID_W - 2)
	var cz := clampi(gz, 1, CartographySim.GRID_H - 2)
	cartography_sim.explore_step(slot_id, cx, cz)
	return cartography_sim.place_pin(slot_id, cx, cz, pin_type, label, note)


func _make_notice_ctx(slot_id: int, settlement_id: int, importance: float, text: String, player_caused: bool) -> Dictionary:
	var seq := next_notice_seq
	next_notice_seq += 1
	return {
		"event_id": _alloc_id64(slot_id, RealmRng.STREAM_TRV_NEWS, 89, seq),
		"settlement_id": maxi(1, settlement_id),
		"tick": current_tick,
		"now_ms": current_tick * 1000 + seq * 3500,
		"importance": importance,
		"player_caused": player_caused,
		"custom_text": text,
		"text": text,
		"known": true,
		"witnessed": true,
		"traced_to_player": true,
		"in_player_settlement": true,
		"about_player": true,
	}


func _emit_notice(slot_id: int, kind: String, key: String, settlement_id: int, importance: float, text: String) -> void:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return
	var ctx := _make_notice_ctx(slot_id, settlement_id, importance, text, true)
	if kind == "deed":
		notice_feed.push_deed(slot_id, key, ctx)
	else:
		notice_feed.push_event(slot_id, key, ctx)


# ===================================================================== Deterministic Hashing & Lossless $i64 Persistence

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


func slot_hash(slot_id: int) -> String:
	var sl := get_slot_state(slot_id)
	var encs := list_encounters_for_slot(slot_id)
	return RealmRng.hash_variant({"slot": sl, "encounters": encs})


## Exports full lossless `$i64`-ready state dictionary (ZERO `to_dict`/`from_dict` -> `save_audit` exit 0!).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var r_out := {}
	for rid: int in _sorted_int_keys(realms):
		r_out[str(rid)] = (realms[rid] as Dictionary).duplicate(true)
	var s_out := {}
	for sid: int in _sorted_int_keys(settlements):
		s_out[str(sid)] = (settlements[sid] as Dictionary).duplicate(true)
	var c_out := {}
	for ck: String in _sorted_str_keys(corridors):
		c_out[ck] = (corridors[ck] as Dictionary).duplicate(true)
	var sl_out := {}
	for sid: int in _sorted_int_keys(slots):
		sl_out[str(sid)] = (slots[sid] as Dictionary).duplicate(true)
	var e_out := {}
	for eid: int in _sorted_int_keys(encounters):
		e_out[str(eid)] = (encounters[eid] as Dictionary).duplicate(true)
	var bm_out := {}
	for bid: String in _sorted_str_keys(biome_meta):
		bm_out[bid] = (biome_meta[bid] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"director_epoch_id": director_epoch_id,
		"current_tick": current_tick,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_date": chronicle_date,
		"next_encounter_seq": next_encounter_seq,
		"next_curio_seq": next_curio_seq,
		"next_deed_seq": next_deed_seq,
		"next_notice_seq": next_notice_seq,
		"biome_order": biome_order.duplicate(),
		"biome_meta": bm_out,
		"realms": r_out,
		"settlements": s_out,
		"corridors": c_out,
		"slots": sl_out,
		"encounters": e_out,
		"resolution_log": resolution_log.duplicate(true),
		"patrol_log": patrol_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Restores exact `RoadEncounterDirector` state from `export_state_dict`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_encounter_director_format"}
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
	director_epoch_id = int(d.get("director_epoch_id", 0))
	current_tick = int(d.get("current_tick", 1440))
	current_year = int(d.get("current_year", 310))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_date = String(d.get("chronicle_date", "Year 310"))
	next_encounter_seq = int(d.get("next_encounter_seq", 1))
	next_curio_seq = int(d.get("next_curio_seq", 1))
	next_deed_seq = int(d.get("next_deed_seq", 1))
	next_notice_seq = int(d.get("next_notice_seq", 1))

	biome_order.clear()
	for bv in (d.get("biome_order", []) as Array):
		biome_order.append(String(bv))
	biome_meta.clear()
	for bk: String in (d.get("biome_meta", {}) as Dictionary).keys():
		biome_meta[bk] = ((d["biome_meta"] as Dictionary)[bk] as Dictionary).duplicate(true)

	realms.clear()
	for rk: String in (d.get("realms", {}) as Dictionary).keys():
		var rd: Dictionary = ((d["realms"] as Dictionary)[rk] as Dictionary).duplicate(true)
		realms[int(rd["id"])] = rd

	settlements.clear()
	for sk: String in (d.get("settlements", {}) as Dictionary).keys():
		var sd: Dictionary = ((d["settlements"] as Dictionary)[sk] as Dictionary).duplicate(true)
		settlements[int(sd["id"])] = sd

	corridors.clear()
	for ck: String in (d.get("corridors", {}) as Dictionary).keys():
		corridors[ck] = ((d["corridors"] as Dictionary)[ck] as Dictionary).duplicate(true)

	slots.clear()
	for slk: String in (d.get("slots", {}) as Dictionary).keys():
		var sld: Dictionary = ((d["slots"] as Dictionary)[slk] as Dictionary).duplicate(true)
		slots[int(sld["slot_id"])] = sld

	encounters.clear()
	for ek: String in (d.get("encounters", {}) as Dictionary).keys():
		var ed: Dictionary = ((d["encounters"] as Dictionary)[ek] as Dictionary).duplicate(true)
		encounters[int(ed["encounter_id"])] = ed

	resolution_log.clear()
	for r in (d.get("resolution_log", []) as Array):
		if r is Dictionary:
			resolution_log.append((r as Dictionary).duplicate(true))
	patrol_log.clear()
	for r in (d.get("patrol_log", []) as Array):
		if r is Dictionary:
			patrol_log.append((r as Dictionary).duplicate(true))
	command_history.clear()
	for r in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs `RoadEncounterDirector` (plus optional `ItemLedger`) into a canonical `SaveGame` Format-3
## `.rlmsav` binary envelope (`KNOB`, `PSLT`, per-slot `PLYR`, optional `LDGR`, world `TRVL` with
## lossless `$i64` JSON & CRC-32, `END_`).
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
		"game_build": "realmgdx-road-encounters",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "road_encounters_director_state",
	}

	var plyr_sections: Array = []
	var trvl_sections: Array = [
		SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1),
	]
	for s: int in slots_clean:
		var sl_slice := get_slot_state(s)
		plyr_sections.append(SaveGame.slot_section(s, sl_slice, 1))
		trvl_sections.append(SaveGame.slot_section(s, sl_slice, 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_secs: Array = ledger.to_ldgr_sections()
		if not ldgr_secs.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_secs, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("PLYR", plyr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("TRVL", trvl_sections, 1, SaveGame.F_OPTIONAL))
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `RoadEncounterDirector` (plus optional `ItemLedger`) from a `SaveGame` Format-3 `.rlmsav` envelope.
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
	var trvl_json: Variant = decoded.get(shared_key, trvl.get("json", null))
	if not (trvl_json is Dictionary):
		return {"ok": false, "error": "missing_TRVL_shared_section_255"}

	var dir := RoadEncounterDirector.new(1, 1440, 310, false)
	var imp := dir.import_state_dict(trvl_json, true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}

	var ledger_ok := true
	if restore_ledger != null and by_tag.has("LDGR"):
		var lres: Dictionary = restore_ledger.load_ldgr_chunk(by_tag["LDGR"] as Dictionary)
		ledger_ok = bool(lres.get("ok", false))

	return {
		"ok": ledger_ok,
		"director": dir,
		"state_hash": dir.state_hash(),
		"ledger_restored": ledger_ok,
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
