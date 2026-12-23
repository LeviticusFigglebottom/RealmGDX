class_name HerbalismSim
extends RefCounted
## Pure fixed-point integer 37-Biome Herbalism, Botanical Foraging, Seasonal Bloom,
## Illustrated Herbal & Alchemical Reagent Engine natively inside `game/world/botany/`.
##
## Features:
##   - Canonical 37/37 Biome Botanical Table loaded directly from `data/biomes/_index.json`
##     and `data/biomes/*.json` via `DataRoot`, enforcing strict ecological habitat invariants:
##       * `underdeep` (`layer == "underground"`) yields strictly subterranean `luminous_mycelia`
##         and `pale_lichen` — ZERO sunlit wildflowers!
##       * `desert_dunes` / arid badlands yield `amber_aloe` & `myrrh_resin` — ZERO alpine frost
##         herbs or wetland bog flora!
##       * `temperate_meadow` yields `sunbloom`, `feverfew`, and `evergreen_yarrow`!
##       * `alpine` / `glacier` / `tundra` yield `frostleaf` & `pale_lichen` — ZERO desert succulents!
##   - Seasonal Bloom & Live `WeatherClimateSim` Coupling:
##       * Rainstorms (`rain` / `storm` or `precipitation_bps >= 4000`) flush fungal growth:
##         `crimson_bloodcap`, `luminous_mycelia`, and `pale_lichen` gain +50% potency (`+5000 bps`)
##         and +1 rain-flush yield!
##       * `Spring` & `Summer` deliver peak blossom yields (+25% potency, +1 blossom) for wildflowers.
##       * `Winter` locks deciduous surface flowers dormant (`dormant_in_winter` rejection) while
##         hardy evergreens (`frostleaf`, `amber_aloe`, `evergreen_yarrow`, etc.) and cave/woodland
##         fungi (`crimson_bloodcap`, `luminous_mycelia`, `pale_lichen`) remain harvestable!
##   - Sustainable Root-Sparing vs Uprooting Harvest Rules:
##       * `root_sparing`: sustainable yield & standard regrowth (`1440` ticks = 1 day).
##       * `uproot`: 2x immediate yield, but delays patch regrowth 4x (`5760` ticks = 4 days)
##         and surfaces a herbalist stewardship notice on `NoticeFeed`!
##   - Live Disease Cure & Alchemy Bridge (`FullNeedsDiseaseSim` + `M9AlchemyForge` + `ItemLedger`):
##       * 4 slot-scoped `CommandOps`: `botany_forage_specimen`, `botany_dry_herb`,
##         `botany_brew_poultice`, `botany_record_herbal`.
##       * Brewing poultices (`feverfew_salve`, `aloe_burn_balm`, `mycelia_antidote`,
##         `frostleaf_tonic`) directly cures all 4 live diseases in `FullNeedsDiseaseSim` AND
##         feeds canonical herbal reagents into `M9AlchemyForge` + `ItemLedger`!
##       * Independent per-slot Illustrated Herbal catalog (`slot 0` vs `slot 1` strictly isolated).
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO
##     `to_dict`/`from_dict`, ZERO `var_to_bytes`) round-tripped through `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys.

const SCHEMA_FORMAT := "realm-botany-herbalism/1"
const SCHEMA_VERSION := 1

const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const DAYS_PER_SEASON := 90
const DAYS_PER_YEAR := 360
const BPS_SCALE := 10000
const MAX_SLOT := 254

const BASE_REGROWTH_TICKS := 1440         # 1 game day for sustainable root-sparing harvest
const UPROOT_YIELD_MULT := 2              # 2x immediate harvest when uprooting
const UPROOT_REGROWTH_MULT := 4           # 4x slower regrowth when uprooting (5760 ticks = 4 days)
const DRY_POTENCY_BONUS_BPS := 1500       # +15% concentrated potency from drying fresh herbs
const RAIN_FUNGAL_FLUSH_BONUS_BPS := 5000 # +50% fungal potency during rain / storm!

const SEASONS: Array[String] = ["Spring", "Summer", "Autumn", "Winter"]
const RAIN_WEATHERS: Array[String] = ["rain", "storm"]

const BOTANY_COMMANDS := [
	[&"botany_forage_specimen", CommandOps.Route.SIM, ["patch_id"]],
	[&"botany_dry_herb",        CommandOps.Route.SIM, ["species_id"]],
	[&"botany_brew_poultice",   CommandOps.Route.SIM, ["poultice_id"]],
	[&"botany_record_herbal",   CommandOps.Route.SIM, ["species_id"]],
]

const DESERT_BIOMES: Array[String] = ["desert_dunes", "redrock_canyon", "badlands"]
const ALPINE_COLD_BIOMES: Array[String] = ["alpine", "glacier", "tundra"]
const WETLAND_BIOMES: Array[String] = ["fen", "lakeland", "salt_marsh", "river_delta", "mangrove"]

## Canonical 12-species Botanical Flora Catalog (100% fixed-point integers, wired to FloraVoxelBuilder + CraftingData).
const FLORA_CATALOG := {
	"sunbloom": {
		"id": "sunbloom",
		"display_name": "Meadow Sunbloom",
		"latin_name": "Helianthus Pratum",
		"voxel_specimen": "sunbloom_meadow_patch",
		"habit": "sunlit_wildflower",
		"is_sunlit_flower": true,
		"is_fungus": false,
		"is_evergreen": false,
		"subterranean_viable": false,
		"winter_dormant": true,
		"rain_flush": false,
		"peak_seasons": ["Spring", "Summer"],
		"base_yield": 2,
		"base_potency_bps": 7200,
		"base_regrowth_ticks": BASE_REGROWTH_TICKS,
		"ledger_ingredient_id": "herb.mild",
		"alchemy_ingredient_id": "herb.mild",
		"reagent_tag": "",
		"essence": "water",
		"unit_kg": 0.12,
		"medicinal_note": "Golden restorative petals calming wound inflammation and feverish chills.",
	},
	"feverfew": {
		"id": "feverfew",
		"display_name": "Golden Feverfew",
		"latin_name": "Tanacetum Febris",
		"voxel_specimen": "sunbloom_meadow_patch",
		"habit": "sunlit_wildflower",
		"is_sunlit_flower": true,
		"is_fungus": false,
		"is_evergreen": false,
		"subterranean_viable": false,
		"winter_dormant": true,
		"rain_flush": false,
		"peak_seasons": ["Spring", "Summer"],
		"base_yield": 2,
		"base_potency_bps": 7800,
		"base_regrowth_ticks": BASE_REGROWTH_TICKS,
		"ledger_ingredient_id": "herb.bitter",
		"alchemy_ingredient_id": "herb.bitter",
		"reagent_tag": "",
		"essence": "earth",
		"unit_kg": 0.12,
		"medicinal_note": "Bitter healing daisy prized for breaking deep marrow-chill fevers.",
	},
	"crimson_bloodcap": {
		"id": "crimson_bloodcap",
		"display_name": "Crimson Bloodcap",
		"latin_name": "Amanita Sanguis",
		"voxel_specimen": "crimson_bloodcap_ring",
		"habit": "surface_fungus",
		"is_sunlit_flower": false,
		"is_fungus": true,
		"is_evergreen": false,
		"subterranean_viable": false,
		"winter_dormant": false,
		"rain_flush": true,
		"peak_seasons": ["Autumn", "Spring"],
		"base_yield": 2,
		"base_potency_bps": 8000,
		"base_regrowth_ticks": BASE_REGROWTH_TICKS,
		"ledger_ingredient_id": "mushroom.dream",
		"alchemy_ingredient_id": "mushroom.dream",
		"reagent_tag": "reagent.dream",
		"essence": "mind",
		"unit_kg": 0.18,
		"medicinal_note": "Potent spotted woodland fairy-ring fungus; flushes sharply after rain.",
	},
	"frostleaf": {
		"id": "frostleaf",
		"display_name": "Alpine Frostleaf",
		"latin_name": "Glacifolia Montana",
		"voxel_specimen": "frostleaf_alpine_rosette",
		"habit": "alpine_evergreen",
		"is_sunlit_flower": false,
		"is_fungus": false,
		"is_evergreen": true,
		"subterranean_viable": false,
		"winter_dormant": false,
		"rain_flush": false,
		"peak_seasons": ["Winter", "Spring"],
		"base_yield": 2,
		"base_potency_bps": 8200,
		"base_regrowth_ticks": BASE_REGROWTH_TICKS,
		"ledger_ingredient_id": "herb.cooling",
		"alchemy_ingredient_id": "herb.cooling",
		"reagent_tag": "reagent.frost",
		"essence": "cold",
		"unit_kg": 0.15,
		"medicinal_note": "Crystalline silver-blue mountain evergreen; stays vivid and harvestable in snow.",
	},
	"marsh_nightshade": {
		"id": "marsh_nightshade",
		"display_name": "Marsh Reed Nightshade",
		"latin_name": "Solanum Palustris",
		"voxel_specimen": "marsh_reed_nightshade",
		"habit": "wetland_herb",
		"is_sunlit_flower": true,
		"is_fungus": false,
		"is_evergreen": false,
		"subterranean_viable": false,
		"winter_dormant": true,
		"rain_flush": false,
		"peak_seasons": ["Spring", "Summer"],
		"base_yield": 2,
		"base_potency_bps": 8400,
		"base_regrowth_ticks": BASE_REGROWTH_TICKS,
		"ledger_ingredient_id": "herb.bitter",
		"alchemy_ingredient_id": "herb.bitter",
		"reagent_tag": "reagent.peat_resin",
		"essence": "earth",
		"unit_kg": 0.14,
		"medicinal_note": "Deep purple bog bell-blossom; when carefully cut with bitter herbs, counters marsh ague.",
	},
	"amber_aloe": {
		"id": "amber_aloe",
		"display_name": "Desert Amber Aloe",
		"latin_name": "Aloe Electrum",
		"voxel_specimen": "desert_amber_aloe",
		"habit": "arid_succulent",
		"is_sunlit_flower": false,
		"is_fungus": false,
		"is_evergreen": true,
		"subterranean_viable": false,
		"winter_dormant": false,
		"rain_flush": false,
		"peak_seasons": ["Summer", "Spring"],
		"base_yield": 2,
		"base_potency_bps": 8000,
		"base_regrowth_ticks": BASE_REGROWTH_TICKS,
		"ledger_ingredient_id": "herb.cooling",
		"alchemy_ingredient_id": "herb.cooling",
		"reagent_tag": "reagent.ember",
		"essence": "cold",
		"unit_kg": 0.24,
		"medicinal_note": "Fleshy jade desert succulent yielding cooling antiseptic gel and amber sap.",
	},
	"myrrh_resin": {
		"id": "myrrh_resin",
		"display_name": "Dune Myrrh Resin",
		"latin_name": "Commiphora Arena",
		"voxel_specimen": "desert_amber_aloe",
		"habit": "arid_resin_shrub",
		"is_sunlit_flower": false,
		"is_fungus": false,
		"is_evergreen": true,
		"subterranean_viable": false,
		"winter_dormant": false,
		"rain_flush": false,
		"peak_seasons": ["Summer", "Autumn"],
		"base_yield": 2,
		"base_potency_bps": 7600,
		"base_regrowth_ticks": BASE_REGROWTH_TICKS,
		"ledger_ingredient_id": "spice.warm",
		"alchemy_ingredient_id": "spice.warm",
		"reagent_tag": "reagent.ember",
		"essence": "heat",
		"unit_kg": 0.16,
		"medicinal_note": "Aromatic golden desert shrub tears used to seal cuts and stop wound rot.",
	},
	"luminous_mycelia": {
		"id": "luminous_mycelia",
		"display_name": "Underdeep Luminous Mycelia",
		"latin_name": "Mycelium Lucens",
		"voxel_specimen": "underdeep_luminous_mycelia",
		"habit": "subterranean_fungus",
		"is_sunlit_flower": false,
		"is_fungus": true,
		"is_evergreen": false,
		"subterranean_viable": true,
		"winter_dormant": false,
		"rain_flush": true,
		"peak_seasons": ["Spring", "Summer", "Autumn", "Winter"],
		"base_yield": 2,
		"base_potency_bps": 8800,
		"base_regrowth_ticks": BASE_REGROWTH_TICKS,
		"ledger_ingredient_id": "reagent.spore",
		"alchemy_ingredient_id": "reagent.spore",
		"reagent_tag": "reagent.spore",
		"essence": "rot",
		"unit_kg": 0.15,
		"medicinal_note": "Bioluminescent cavern fungus thriving in total darkness; key to broad antidotes.",
	},
	"pale_lichen": {
		"id": "pale_lichen",
		"display_name": "Cavern Pale Lichen",
		"latin_name": "Lichen Pallidus",
		"voxel_specimen": "underdeep_luminous_mycelia",
		"habit": "subterranean_lichen",
		"is_sunlit_flower": false,
		"is_fungus": true,
		"is_evergreen": true,
		"subterranean_viable": true,
		"winter_dormant": false,
		"rain_flush": true,
		"peak_seasons": ["Spring", "Summer", "Autumn", "Winter"],
		"base_yield": 3,
		"base_potency_bps": 6800,
		"base_regrowth_ticks": BASE_REGROWTH_TICKS,
		"ledger_ingredient_id": "mushroom.common",
		"alchemy_ingredient_id": "mushroom.common",
		"reagent_tag": "reagent.ore",
		"essence": "earth",
		"unit_kg": 0.14,
		"medicinal_note": "Resilient stone-clinging mineral lichen flourishing on subterranean basalt and frost crags.",
	},
	"evergreen_yarrow": {
		"id": "evergreen_yarrow",
		"display_name": "Evergreen Yarrow",
		"latin_name": "Achillea Perennis",
		"voxel_specimen": "frostleaf_alpine_rosette",
		"habit": "hardy_evergreen",
		"is_sunlit_flower": false,
		"is_fungus": false,
		"is_evergreen": true,
		"subterranean_viable": false,
		"winter_dormant": false,
		"rain_flush": false,
		"peak_seasons": ["Spring", "Summer", "Autumn", "Winter"],
		"base_yield": 2,
		"base_potency_bps": 7400,
		"base_regrowth_ticks": BASE_REGROWTH_TICKS,
		"ledger_ingredient_id": "herb.bitter",
		"alchemy_ingredient_id": "herb.bitter",
		"reagent_tag": "",
		"essence": "earth",
		"unit_kg": 0.12,
		"medicinal_note": "Tough perennial winter-green herb used by field chirurgeons year-round.",
	},
	"bog_willow_bark": {
		"id": "bog_willow_bark",
		"display_name": "Bog Willow Bark",
		"latin_name": "Salix Turfa",
		"voxel_specimen": "marsh_reed_nightshade",
		"habit": "wetland_bark",
		"is_sunlit_flower": false,
		"is_fungus": false,
		"is_evergreen": true,
		"subterranean_viable": false,
		"winter_dormant": false,
		"rain_flush": false,
		"peak_seasons": ["Spring", "Autumn", "Winter"],
		"base_yield": 2,
		"base_potency_bps": 7600,
		"base_regrowth_ticks": BASE_REGROWTH_TICKS,
		"ledger_ingredient_id": "reagent.peat_resin",
		"alchemy_ingredient_id": "reagent.peat_resin",
		"reagent_tag": "reagent.salt",
		"essence": "water",
		"unit_kg": 0.22,
		"medicinal_note": "Tannin-rich wetland willow bark and peat resin steeped against swamp ague.",
	},
	"ash_embermoss": {
		"id": "ash_embermoss",
		"display_name": "Volcanic Embermoss",
		"latin_name": "Bryum Cineris",
		"voxel_specimen": "desert_amber_aloe",
		"habit": "volcanic_lichen",
		"is_sunlit_flower": false,
		"is_fungus": false,
		"is_evergreen": true,
		"subterranean_viable": false,
		"winter_dormant": false,
		"rain_flush": false,
		"peak_seasons": ["Summer", "Autumn", "Winter"],
		"base_yield": 2,
		"base_potency_bps": 8600,
		"base_regrowth_ticks": BASE_REGROWTH_TICKS,
		"ledger_ingredient_id": "reagent.ember",
		"alchemy_ingredient_id": "reagent.ember",
		"reagent_tag": "reagent.ember",
		"essence": "heat",
		"unit_kg": 0.16,
		"medicinal_note": "Heat-hardened cinder moss coveted by alchemists for fiery decoctions.",
	},
}

## Medicinal Poultice Recipes bridging Herbalism -> FullNeedsDiseaseSim (all 4 diseases!) + M9AlchemyForge!
const POULTICE_RECIPES := {
	"feverfew_salve": {
		"id": "feverfew_salve",
		"display_name": "Feverfew & Sunbloom Salve",
		"herbs": {"feverfew": 1, "sunbloom": 1},
		"cures_disease": "chill_fever",
		"canonical_remedy": "hearth_broth_tincture",
		"alchemy_base": "base.milk",
		"alchemy_process": "alch.steep",
		"alchemy_delivery": "drink",
		"alchemy_archetype": "extract",
		"alchemy_inputs": [
			{"ingredient": "herb.bitter", "share": 0.5},
			{"ingredient": "herb.mild", "share": 0.5},
		],
	},
	"aloe_burn_balm": {
		"id": "aloe_burn_balm",
		"display_name": "Amber Aloe & Myrrh Burn Balm",
		"herbs": {"amber_aloe": 1, "myrrh_resin": 1},
		"cures_disease": "wound_rot",
		"canonical_remedy": "yarrow_poultice",
		"alchemy_base": "base.oil",
		"alchemy_process": "alch.steep",
		"alchemy_delivery": "coat",
		"alchemy_archetype": "oil",
		"alchemy_inputs": [
			{"ingredient": "herb.cooling", "share": 0.5},
			{"ingredient": "spice.warm", "share": 0.5},
		],
	},
	"mycelia_antidote": {
		"id": "mycelia_antidote",
		"display_name": "Luminous Mycelia Broad Antidote",
		"herbs": {"luminous_mycelia": 1, "crimson_bloodcap": 1},
		"cures_disease": "camp_pox",
		"canonical_remedy": "silverleaf_draught",
		"broad_remedy": "apothecary_purge",
		"alchemy_base": "base.water",
		"alchemy_process": "alch.decoct",
		"alchemy_delivery": "drink",
		"alchemy_archetype": "decoction",
		"alchemy_inputs": [
			{"ingredient": "reagent.spore", "share": 0.5},
			{"ingredient": "herb.bitter", "share": 0.5},
		],
	},
	"frostleaf_tonic": {
		"id": "frostleaf_tonic",
		"display_name": "Frostleaf & Bog-Willow Tonic",
		"herbs": {"frostleaf": 1, "bog_willow_bark": 1},
		"cures_disease": "swamp_ague",
		"canonical_remedy": "willow_bark_tonic",
		"alchemy_base": "base.water",
		"alchemy_process": "alch.decoct",
		"alchemy_delivery": "drink",
		"alchemy_archetype": "decoction",
		"alchemy_inputs": [
			{"ingredient": "herb.cooling", "share": 0.5},
			{"ingredient": "reagent.peat_resin", "share": 0.5},
		],
	},
}

## Explicit 37/37 Canonical Biome Botanical Distribution Map (weights sum to exactly 10000 bps!).
const BIOME_FLORA_MAP := {
	"temperate_meadow": [
		["sunbloom", 4500], ["feverfew", 3500], ["evergreen_yarrow", 2000],
	],
	"mixed_forest": [
		["crimson_bloodcap", 4000], ["feverfew", 3200], ["evergreen_yarrow", 2800],
	],
	"pine_upland": [
		["frostleaf", 3800], ["evergreen_yarrow", 3600], ["crimson_bloodcap", 2600],
	],
	"lakeland": [
		["marsh_nightshade", 4200], ["bog_willow_bark", 3800], ["sunbloom", 2000],
	],
	"deepwood": [
		["crimson_bloodcap", 4600], ["luminous_mycelia", 3000], ["evergreen_yarrow", 2400],
	],
	"birch_hills": [
		["sunbloom", 3800], ["crimson_bloodcap", 3400], ["evergreen_yarrow", 2800],
	],
	"blossom_vale": [
		["sunbloom", 4600], ["feverfew", 3400], ["bog_willow_bark", 2000],
	],
	"witchwood": [
		["crimson_bloodcap", 4400], ["marsh_nightshade", 3200], ["luminous_mycelia", 2400],
	],
	"fen": [
		["marsh_nightshade", 5200], ["bog_willow_bark", 4800],
	],
	"salt_marsh": [
		["bog_willow_bark", 5400], ["marsh_nightshade", 4600],
	],
	"chalk_downs": [
		["sunbloom", 4200], ["feverfew", 3400], ["evergreen_yarrow", 2400],
	],
	"highland_moor": [
		["frostleaf", 3600], ["evergreen_yarrow", 3600], ["feverfew", 2800],
	],
	"alpine": [
		["frostleaf", 5600], ["pale_lichen", 2400], ["evergreen_yarrow", 2000],
	],
	"glacier": [
		["frostleaf", 6200], ["pale_lichen", 3800],
	],
	"taiga": [
		["frostleaf", 4000], ["evergreen_yarrow", 3400], ["crimson_bloodcap", 2600],
	],
	"tundra": [
		["frostleaf", 5400], ["pale_lichen", 4600],
	],
	"redrock_canyon": [
		["amber_aloe", 5200], ["myrrh_resin", 4800],
	],
	"badlands": [
		["amber_aloe", 5000], ["myrrh_resin", 5000],
	],
	"steppe": [
		["sunbloom", 3800], ["evergreen_yarrow", 3400], ["amber_aloe", 2800],
	],
	"savanna": [
		["amber_aloe", 4600], ["myrrh_resin", 3400], ["sunbloom", 2000],
	],
	"desert_dunes": [
		["amber_aloe", 5800], ["myrrh_resin", 4200],
	],
	"oasis": [
		["amber_aloe", 4000], ["myrrh_resin", 3000], ["bog_willow_bark", 3000],
	],
	"ashlands": [
		["ash_embermoss", 5600], ["amber_aloe", 2400], ["myrrh_resin", 2000],
	],
	"obsidian_fields": [
		["ash_embermoss", 5200], ["pale_lichen", 2800], ["myrrh_resin", 2000],
	],
	"fungal_forest": [
		["crimson_bloodcap", 5200], ["luminous_mycelia", 4800],
	],
	"crystal_barrens": [
		["frostleaf", 4000], ["pale_lichen", 3400], ["ash_embermoss", 2600],
	],
	"blighted_land": [
		["crimson_bloodcap", 4400], ["pale_lichen", 3000], ["ash_embermoss", 2600],
	],
	"necropolis_plain": [
		["crimson_bloodcap", 4200], ["pale_lichen", 3400], ["ash_embermoss", 2400],
	],
	"warscar": [
		["ash_embermoss", 4200], ["crimson_bloodcap", 3400], ["myrrh_resin", 2400],
	],
	"coastal_cliffs": [
		["evergreen_yarrow", 4000], ["marsh_nightshade", 3200], ["myrrh_resin", 2800],
	],
	"archipelago": [
		["marsh_nightshade", 3800], ["evergreen_yarrow", 3200], ["myrrh_resin", 3000],
	],
	"mangrove": [
		["marsh_nightshade", 5200], ["bog_willow_bark", 4800],
	],
	"jungle": [
		["crimson_bloodcap", 3800], ["marsh_nightshade", 3400], ["bog_willow_bark", 2800],
	],
	"river_delta": [
		["marsh_nightshade", 4200], ["bog_willow_bark", 3800], ["feverfew", 2000],
	],
	"skyshard_reach": [
		["frostleaf", 4200], ["ash_embermoss", 3400], ["pale_lichen", 2400],
	],
	"karst": [
		["luminous_mycelia", 4000], ["frostleaf", 3200], ["evergreen_yarrow", 2800],
	],
	"underdeep": [
		["luminous_mycelia", 5600], ["pale_lichen", 4400],
	],
}

# ---- Authoritative Pure Fixed-Point Integer Simulation State ----
var world_seed: int = 1
var botany_epoch_id: int = 0
var current_tick: int = 720               # Day 0, 12:00 Spring
var day: int = 0
var hour: int = 12
var minute: int = 0
var season_index: int = 0
var season: String = "Spring"

var weather_state: String = "clear"
var precipitation_bps: int = 0
var humidity_bps: int = 5500
var ambient_temp_dc: int = 150

var next_patch_seq: int = 1
var next_poultice_seq: int = 1
var next_herbal_seq: int = 1
var next_event_seq: int = 1

var patches: Dictionary = {}              # int patch_id -> Dictionary
var slots: Dictionary = {}                # int player_slot -> Dictionary
var botany_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

var _biome_catalog: Dictionary = {}       # biome_id -> parsed immutable botanical profile
var _biome_order: Array[String] = []
var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 1, p_tick: int = 720, auto_load: bool = true) -> void:
	world_seed = p_world_seed
	botany_epoch_id = _derive_epoch_id(p_world_seed)
	current_tick = maxi(0, p_tick)
	_sync_calendar()
	ensure_commands_registered()
	if auto_load:
		load_all_biomes()


static func ensure_commands_registered() -> void:
	for row: Array in BOTANY_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


static func _derive_epoch_id(p_seed: int) -> int:
	var raw := RealmRng.draw_u64(p_seed, RealmRng.hash_string(SCHEMA_FORMAT), RealmRng.STREAM_CNT_FLORA, 1, 0)
	# Positive 64-bit integer with bit 58 set (> 2^53) so every save round-trip genuinely exercises $i64!
	return (1 << 58) | (raw & 0x03FFFFFFFFFFFFFF)


static func is_valid_slot(slot: Variant) -> bool:
	return (slot is int) and not (slot is bool) and int(slot) >= 0 and int(slot) <= MAX_SLOT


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


static func normalize_season_index(s: Variant) -> int:
	if (s is int) and not (s is bool):
		return posmod(int(s), 4)
	var low := String(s).strip_edges().to_lower()
	match low:
		"spring": return 0
		"summer": return 1
		"autumn", "fall": return 2
		"winter": return 3
		_: return 0


@warning_ignore("integer_division")
func _sync_calendar() -> void:
	day = current_tick / TICKS_PER_DAY
	var mod_d := posmod(current_tick, TICKS_PER_DAY)
	hour = mod_d / TICKS_PER_HOUR
	minute = posmod(mod_d, TICKS_PER_HOUR)
	var doy := posmod(day, DAYS_PER_YEAR)
	season_index = clampi(doy / DAYS_PER_SEASON, 0, 3)
	season = SEASONS[season_index]


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ==============================================================================
# CANONICAL 37-BIOME BOTANICAL HABITAT TABLE (DataRoot + data/biomes/*.json)
# ==============================================================================

func load_all_biomes() -> Dictionary:
	_biome_catalog.clear()
	_biome_order.clear()
	var idx_raw: Variant = DataRoot.load_json("biomes/_index.json")
	if not (idx_raw is Dictionary):
		return {"ok": false, "error": "missing_biome_index", "count": 0}
	var entries: Variant = (idx_raw as Dictionary).get("biomes", [])
	if not (entries is Array):
		return {"ok": false, "error": "invalid_biome_index", "count": 0}

	for item_v: Variant in (entries as Array):
		if not (item_v is Dictionary):
			continue
		var entry: Dictionary = item_v
		var bid := String(entry.get("id", "")).strip_edges().to_lower()
		if bid == "":
			continue
		var raw_b: Variant = DataRoot.load_json("biomes/%s.json" % bid)
		var bdict: Dictionary = raw_b if (raw_b is Dictionary) else {}
		var prof := _parse_biome_flora(bid, entry, bdict)
		_biome_catalog[bid] = prof
		_biome_order.append(bid)

	return {"ok": true, "count": _biome_order.size(), "biomes": _biome_order.duplicate()}


func biome_ids() -> Array[String]:
	return _biome_order.duplicate()


func has_biome(bid: String) -> bool:
	return _biome_catalog.has(bid.strip_edges().to_lower())


func get_biome_flora_table(bid: String) -> Dictionary:
	var key := bid.strip_edges().to_lower()
	if _biome_catalog.has(key):
		return (_biome_catalog[key] as Dictionary).duplicate(true)
	if _biome_catalog.has("temperate_meadow"):
		return (_biome_catalog["temperate_meadow"] as Dictionary).duplicate(true)
	return _parse_biome_flora(key if key != "" else "temperate_meadow", {}, {})


func get_all_37_biome_tables() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bid: String in _biome_order:
		out.append(get_biome_flora_table(bid))
	return out


static func _parse_biome_flora(bid: String, idx_entry: Dictionary, raw: Dictionary) -> Dictionary:
	var family := String(raw.get("family", idx_entry.get("family", "temperate"))).strip_edges().to_lower()
	var layer := String(idx_entry.get("layer", "underground" if family == "subterranean" else "surface")).strip_edges().to_lower()
	var display_name := String(raw.get("name", idx_entry.get("name", bid.capitalize())))
	var is_subterranean := (layer == "underground" or family == "subterranean" or bid == "underdeep")
	var is_desert := bid in DESERT_BIOMES
	var is_alpine_cold := bid in ALPINE_COLD_BIOMES
	var is_wetland := bid in WETLAND_BIOMES

	var rows: Array = BIOME_FLORA_MAP.get(bid, [])
	if rows.is_empty():
		if is_subterranean:
			rows = [["luminous_mycelia", 5600], ["pale_lichen", 4400]]
		elif is_desert:
			rows = [["amber_aloe", 5800], ["myrrh_resin", 4200]]
		elif is_alpine_cold:
			rows = [["frostleaf", 5800], ["pale_lichen", 4200]]
		elif is_wetland:
			rows = [["marsh_nightshade", 5200], ["bog_willow_bark", 4800]]
		else:
			rows = [["sunbloom", 5000], ["feverfew", 5000]]

	var species_entries: Array[Dictionary] = []
	var species_ids: Array[String] = []
	var has_sunlit_flower := false
	var has_fungus := false
	var has_evergreen := false
	var has_winter_harvestable := false

	for r_v: Variant in rows:
		var r: Array = r_v
		var sid := String(r[0])
		var aff_bps := int(r[1])
		if not FLORA_CATALOG.has(sid):
			continue
		var sp: Dictionary = FLORA_CATALOG[sid]
		# Strict ecological safety invariants!
		if is_subterranean and (bool(sp["is_sunlit_flower"]) or not bool(sp["subterranean_viable"])):
			continue
		if is_desert and (sid == "frostleaf" or sid == "marsh_nightshade" or sid == "bog_willow_bark"):
			continue
		if is_alpine_cold and (sid == "amber_aloe" or sid == "myrrh_resin" or sid == "marsh_nightshade"):
			continue

		if bool(sp["is_sunlit_flower"]):
			has_sunlit_flower = true
		if bool(sp["is_fungus"]):
			has_fungus = true
		if bool(sp["is_evergreen"]):
			has_evergreen = true
		if not bool(sp["winter_dormant"]):
			has_winter_harvestable = true

		species_ids.append(sid)
		species_entries.append({
			"species_id": sid,
			"display_name": String(sp["display_name"]),
			"voxel_specimen": String(sp["voxel_specimen"]),
			"habit": String(sp["habit"]),
			"affinity_bps": aff_bps,
			"winter_dormant": bool(sp["winter_dormant"]),
			"rain_flush": bool(sp["rain_flush"]),
			"ledger_ingredient_id": String(sp["ledger_ingredient_id"]),
			"reagent_tag": String(sp["reagent_tag"]),
		})

	return {
		"biome_id": bid,
		"biome_name": display_name,
		"family": family,
		"layer": layer,
		"is_subterranean": is_subterranean,
		"is_desert": is_desert,
		"is_alpine_cold": is_alpine_cold,
		"is_wetland": is_wetland,
		"species_ids": species_ids,
		"species": species_entries,
		"species_count": species_entries.size(),
		"has_sunlit_flower": has_sunlit_flower,
		"has_fungus": has_fungus,
		"has_evergreen": has_evergreen,
		"has_winter_harvestable": has_winter_harvestable,
	}


# ==============================================================================
# PLAYER SLOT LIFECYCLE (2+ PLAYERS STRICTLY ISOLATED)
# ==============================================================================

func join_slot(player_slot: int, person_id: int, display_name: String) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	var clean := display_name.strip_edges()
	if clean.is_empty():
		clean = "Herbalist_%d" % player_slot
	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean,
		"mastery_bps": 1000,            # 10.00% starting herbalism mastery
		"fresh_herbs": {},              # species_id -> {qty, last_potency_bps, harvested_tick}
		"dried_herbs": {},              # species_id -> {qty, potency_bps, dried_tick}
		"poultices_brewed": [],         # Array[Dictionary]
		"herbal_catalog": {},           # species_id -> Illustrated Herbal field record!
		"forages_completed": 0,
		"uproots_committed": 0,
		"herbs_dried": 0,
		"cures_applied": 0,
		"alchemy_brews_supplied": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot}


func is_slot_active(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_herbal_catalog(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return ((slots[player_slot] as Dictionary)["herbal_catalog"] as Dictionary).duplicate(true)


# ==============================================================================
# SEASONAL BLOOM, WEATHER COUPLING & PATCH SPAWNER
# ==============================================================================

## Syncs live season, weather state, precipitation, humidity & temperature from `WeatherClimateSim`.
func sync_weather_from_sim(wsim: WeatherClimateSim) -> Dictionary:
	if wsim == null:
		return {"ok": false, "error": "null_weather_sim"}
	var snap := wsim.get_snapshot()
	season = String(snap.get("season", "Spring"))
	season_index = normalize_season_index(season)
	weather_state = String(snap.get("weather_state", "clear")).strip_edges().to_lower()
	precipitation_bps = int(snap.get("precipitation_bps", 0))
	humidity_bps = int(snap.get("humidity_bps", 5500))
	ambient_temp_dc = int(snap.get("ambient_temp_dc", 150))
	_refresh_patch_states()
	return {
		"ok": true,
		"season": season,
		"weather_state": weather_state,
		"precipitation_bps": precipitation_bps,
		"fungal_flush_active": is_fungal_rain_flush_active(),
		"winter_dormancy_active": season == "Winter",
	}


func set_climate_state(p_season: String, p_weather: String = "clear", p_precip_bps: int = 0, p_temp_dc: int = 150) -> Dictionary:
	season_index = normalize_season_index(p_season)
	season = SEASONS[season_index]
	weather_state = p_weather.strip_edges().to_lower()
	precipitation_bps = clampi(p_precip_bps, 0, BPS_SCALE)
	ambient_temp_dc = p_temp_dc
	_refresh_patch_states()
	return {
		"ok": true,
		"season": season,
		"weather_state": weather_state,
		"precipitation_bps": precipitation_bps,
		"fungal_flush_active": is_fungal_rain_flush_active(),
	}


func is_fungal_rain_flush_active() -> bool:
	return (weather_state in RAIN_WEATHERS) or precipitation_bps >= 4000


func _alloc_patch_id(biome_id: String, species_id: String) -> int:
	var seq := next_patch_seq
	next_patch_seq += 1
	var h := RealmRng.hash_string("%s:%s" % [biome_id, species_id])
	var mix := RealmRng.draw_u64(world_seed, h, RealmRng.STREAM_CNT_FLORA, seq, current_tick)
	# Positive 64-bit integer with bit 59 set (> 2^53) to exercise lossless $i64!
	return (1 << 59) | (mix & 0x07FFFFFFFFFFFFFF)


func _alloc_record_id(salt_tag: String, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, RealmRng.hash_string(salt_tag), RealmRng.STREAM_PLR_GATHER, seq, current_tick)
	return (1 << 57) | (mix & 0x01FFFFFFFFFFFFFF)


## Spawns a deterministic botanical patch in `biome_id`, strictly verifying habitat invariants!
func spawn_patch(
	species_id: String,
	biome_id: String,
	pos_x_m: int = 0,
	pos_z_m: int = 0,
	settlement_id: int = 1
) -> Dictionary:
	var sid := species_id.strip_edges().to_lower()
	var bid := biome_id.strip_edges().to_lower()
	if not FLORA_CATALOG.has(sid):
		return {"ok": false, "error": "unknown_species:%s" % sid}
	if not _biome_catalog.is_empty() and not _biome_catalog.has(bid):
		return {"ok": false, "error": "unknown_biome:%s" % bid}

	var sp: Dictionary = FLORA_CATALOG[sid]
	var btbl := get_biome_flora_table(bid)

	# Hard ecological habitat invariants!
	if bool(btbl["is_subterranean"]) and (bool(sp["is_sunlit_flower"]) or not bool(sp["subterranean_viable"])):
		return {"ok": false, "error": "habitat_mismatch_subterranean", "biome_id": bid, "species_id": sid}
	if bool(btbl["is_desert"]) and (sid == "frostleaf" or sid == "marsh_nightshade" or sid == "bog_willow_bark"):
		return {"ok": false, "error": "habitat_mismatch_arid", "biome_id": bid, "species_id": sid}
	if bool(btbl["is_alpine_cold"]) and (sid == "amber_aloe" or sid == "myrrh_resin" or sid == "marsh_nightshade"):
		return {"ok": false, "error": "habitat_mismatch_alpine", "biome_id": bid, "species_id": sid}

	var pid := _alloc_patch_id(bid, sid)
	var patch := {
		"patch_id": pid,
		"species_id": sid,
		"display_name": String(sp["display_name"]),
		"voxel_specimen": String(sp["voxel_specimen"]),
		"biome_id": bid,
		"pos_x_m": pos_x_m,
		"pos_z_m": pos_z_m,
		"settlement_id": settlement_id,
		"harvestable": true,
		"dormant": false,
		"rain_flushed": false,
		"uprooted": false,
		"regrowth_remaining_ticks": 0,
		"last_regrowth_duration_ticks": 0,
		"effective_potency_bps": int(sp["base_potency_bps"]),
		"effective_yield": int(sp["base_yield"]),
		"times_foraged": 0,
		"times_uprooted": 0,
	}
	patches[pid] = patch
	_recompute_single_patch(patch)
	return {"ok": true, "patch_id": pid, "patch": patch.duplicate(true)}


func get_patch(patch_id: int) -> Dictionary:
	if not patches.has(patch_id):
		return {}
	return (patches[patch_id] as Dictionary).duplicate(true)


@warning_ignore("integer_division")
func _recompute_single_patch(p: Dictionary) -> void:
	var sp: Dictionary = FLORA_CATALOG[String(p["species_id"])]
	var is_winter := (season == "Winter")
	var dormant := is_winter and bool(sp["winter_dormant"])
	var flushed := bool(sp["rain_flush"]) and is_fungal_rain_flush_active()

	var season_mult_bps := BPS_SCALE
	var yield_bonus := 0
	if dormant:
		season_mult_bps = 0
	elif bool(sp["is_sunlit_flower"]):
		if season == "Spring" or season == "Summer":
			season_mult_bps = 12500
			yield_bonus += 1
		elif season == "Autumn":
			season_mult_bps = 8500
	elif bool(sp["is_fungus"]):
		if season == "Autumn":
			season_mult_bps = 11500
	elif bool(sp["is_evergreen"]):
		if season in (sp["peak_seasons"] as Array):
			season_mult_bps = 11000

	var weather_mult_bps := BPS_SCALE
	if flushed:
		weather_mult_bps = BPS_SCALE + RAIN_FUNGAL_FLUSH_BONUS_BPS  # 15000 = +50% rain fungal flush!
		yield_bonus += 1

	var base_pot := int(sp["base_potency_bps"])
	var eff_pot := 0 if dormant else ((base_pot * season_mult_bps) / BPS_SCALE * weather_mult_bps) / BPS_SCALE
	var eff_yield := 0 if dormant else maxi(1, int(sp["base_yield"]) + yield_bonus)

	p["dormant"] = dormant
	p["rain_flushed"] = flushed
	p["effective_potency_bps"] = eff_pot
	p["effective_yield"] = eff_yield
	p["harvestable"] = (not dormant) and int(p["regrowth_remaining_ticks"]) <= 0


func _refresh_patch_states() -> void:
	for pid: int in _sorted_int_keys(patches):
		_recompute_single_patch(patches[pid] as Dictionary)


## Advances simulation ticks & updates botanical regrowth timers (root-sparing vs 4x uproot recovery!).
func step_ticks(ticks: int, advance_calendar_season: bool = false) -> Dictionary:
	var dt := maxi(0, ticks)
	current_tick += dt
	if advance_calendar_season:
		_sync_calendar()
	else:
		# Advance day/hour counters without silently overriding an explicit climate season test override
		day = current_tick / TICKS_PER_DAY
		var mod_d := posmod(current_tick, TICKS_PER_DAY)
		hour = mod_d / TICKS_PER_HOUR
		minute = posmod(mod_d, TICKS_PER_HOUR)

	var regrown := 0
	for pid: int in _sorted_int_keys(patches):
		var p: Dictionary = patches[pid]
		var rem := int(p["regrowth_remaining_ticks"])
		if rem > 0:
			var next_rem := maxi(0, rem - dt)
			p["regrowth_remaining_ticks"] = next_rem
			if next_rem == 0:
				p["uprooted"] = false
				regrown += 1
		_recompute_single_patch(p)
	return {"ok": true, "current_tick": current_tick, "season": season, "patches_regrown": regrown}


func step_hours(hours: int, advance_calendar_season: bool = false) -> Dictionary:
	return step_ticks(maxi(0, hours) * TICKS_PER_HOUR, advance_calendar_season)


func step_days(days: int, advance_calendar_season: bool = false) -> Dictionary:
	return step_ticks(maxi(0, days) * TICKS_PER_DAY, advance_calendar_season)


# ==============================================================================
# SLOT-SCOPED PLAYER COMMANDS (CommandOps, ItemLedger, FullNeedsDiseaseSim, M9AlchemyForge)
# ==============================================================================

func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null,
	disease_sim: FullNeedsDiseaseSim = null,
	alchemy_forge: M9AlchemyForge = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	match op:
		&"botany_forage_specimen":
			return forage_specimen(
				player_slot,
				int(args["patch_id"]),
				String(args.get("method", "root_sparing")),
				ledger
			)
		&"botany_dry_herb":
			return dry_herb(
				player_slot,
				String(args["species_id"]),
				int(args.get("qty", 1)),
				ledger
			)
		&"botany_brew_poultice":
			return brew_poultice(
				player_slot,
				String(args["poultice_id"]),
				ledger,
				disease_sim,
				alchemy_forge,
				args
			)
		&"botany_record_herbal":
			return record_herbal(
				player_slot,
				String(args["species_id"]),
				String(args.get("biome_id", "")),
				String(args.get("notes", ""))
			)
		_:
			return {"ok": false, "error": "unknown_botany_command:%s" % String(op)}


## 1. `botany_forage_specimen` — Harvests a botanical patch into `player_slot`'s satchel & `ItemLedger`.
## Enforces Winter dormancy (`dormant_in_winter`), regrowth timer (`patch_regrowing`), and
## root-sparing vs uprooting rules (uprooting yields 2x immediately, delays regrowth 4x!).
func forage_specimen(
	player_slot: int,
	patch_id: int,
	method: String = "root_sparing",
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not patches.has(patch_id):
		return {"ok": false, "error": "unknown_patch_id"}

	var clean_m := method.strip_edges().to_lower()
	if clean_m != "root_sparing" and clean_m != "uproot":
		return {"ok": false, "error": "invalid_harvest_method"}

	var p: Dictionary = patches[patch_id]
	_recompute_single_patch(p)
	if bool(p["dormant"]):
		return {
			"ok": false,
			"error": "dormant_in_winter",
			"patch_id": patch_id,
			"species_id": String(p["species_id"]),
			"season": season,
		}
	if int(p["regrowth_remaining_ticks"]) > 0:
		return {
			"ok": false,
			"error": "patch_regrowing",
			"patch_id": patch_id,
			"remaining_ticks": int(p["regrowth_remaining_ticks"]),
		}

	var sid := String(p["species_id"])
	var sp: Dictionary = FLORA_CATALOG[sid]
	var sl: Dictionary = slots[player_slot]
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var is_uproot := (clean_m == "uproot")
	var base_y := int(p["effective_yield"])
	var qty := base_y * (UPROOT_YIELD_MULT if is_uproot else 1)
	var pot_bps := int(p["effective_potency_bps"])
	var regrow_t := int(sp["base_regrowth_ticks"]) * (UPROOT_REGROWTH_MULT if is_uproot else 1)

	p["regrowth_remaining_ticks"] = regrow_t
	p["last_regrowth_duration_ticks"] = regrow_t
	p["uprooted"] = is_uproot
	p["harvestable"] = false
	p["times_foraged"] = int(p["times_foraged"]) + 1
	if is_uproot:
		p["times_uprooted"] = int(p["times_uprooted"]) + 1
		sl["uproots_committed"] = int(sl["uproots_committed"]) + 1

	# Credit slot satchel
	var fresh_map: Dictionary = sl["fresh_herbs"]
	if fresh_map.has(sid):
		var cur: Dictionary = fresh_map[sid]
		cur["qty"] = int(cur["qty"]) + qty
		cur["last_potency_bps"] = maxi(int(cur["last_potency_bps"]), pot_bps)
		cur["harvested_tick"] = current_tick
	else:
		fresh_map[sid] = {
			"species_id": sid,
			"qty": qty,
			"last_potency_bps": pot_bps,
			"harvested_tick": current_tick,
		}

	# Credit canonical ingredient stack directly into `player_slot`'s `ItemLedger`!
	var ing_id := String(sp["ledger_ingredient_id"])
	var q_band := "prime" if pot_bps >= 10000 else "common"
	_credit_ledger_commodity(ledger, player_slot, ing_id, qty, "fresh", q_band, float(sp["unit_kg"]))

	sl["forages_completed"] = int(sl["forages_completed"]) + 1
	sl["mastery_bps"] = mini(BPS_SCALE, int(sl["mastery_bps"]) + (150 if not is_uproot else 50))

	# Auto-record initial "foraged" discovery strictly in `player_slot`'s Illustrated Herbal!
	var cat: Dictionary = sl["herbal_catalog"]
	if not cat.has(sid):
		var eid := _alloc_record_id("herbal:%d:%s" % [player_slot, sid], next_herbal_seq)
		next_herbal_seq += 1
		cat[sid] = {
			"entry_id": eid,
			"species_id": sid,
			"display_name": String(sp["display_name"]),
			"latin_name": String(sp["latin_name"]),
			"tier": "foraged",
			"biomes_seen": [String(p["biome_id"])],
			"peak_potency_bps": pot_bps,
			"times_collected": qty,
			"discovered_tick": current_tick,
			"illustrated": false,
			"notes": "",
		}
	else:
		var rec: Dictionary = cat[sid]
		rec["times_collected"] = int(rec["times_collected"]) + qty
		rec["peak_potency_bps"] = maxi(int(rec["peak_potency_bps"]), pot_bps)
		var bseen: Array = rec["biomes_seen"]
		if not (String(p["biome_id"]) in bseen):
			bseen.append(String(p["biome_id"]))
			bseen.sort()

	if is_uproot:
		_surface_notice_slot(player_slot, "event.ThreatEscalated", int(p["settlement_id"]), 0.72,
			"Uprooted %s in %s: 2x yield (%d), but regrowth delayed 4x (%d days)!" % [
				String(sp["display_name"]), String(p["biome_id"]), qty, regrow_t / TICKS_PER_DAY], true)

	_log_event("forage_specimen", patch_id, {
		"player_slot": player_slot,
		"species_id": sid,
		"biome_id": String(p["biome_id"]),
		"method": clean_m,
		"qty": qty,
		"potency_bps": pot_bps,
		"rain_flushed": bool(p["rain_flushed"]),
		"regrowth_ticks": regrow_t,
	})
	command_history.append({
		"op": "botany_forage_specimen",
		"player_slot": player_slot,
		"patch_id": patch_id,
		"species_id": sid,
		"method": clean_m,
		"qty": qty,
		"potency_bps": pot_bps,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"patch_id": patch_id,
		"species_id": sid,
		"biome_id": String(p["biome_id"]),
		"method": clean_m,
		"qty": qty,
		"potency_bps": pot_bps,
		"rain_flushed": bool(p["rain_flushed"]),
		"regrowth_ticks": regrow_t,
		"ledger_ingredient_id": ing_id,
		"quality_band": q_band,
	}


## 2. `botany_dry_herb` — Dries fresh herbs for preservation (+15% concentrated potency) in satchel & `ItemLedger`.
@warning_ignore("integer_division")
func dry_herb(
	player_slot: int,
	species_id: String,
	qty: int = 1,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var sid := species_id.strip_edges().to_lower()
	if not FLORA_CATALOG.has(sid):
		return {"ok": false, "error": "unknown_species"}
	if qty <= 0:
		return {"ok": false, "error": "invalid_qty"}

	var sl: Dictionary = slots[player_slot]
	var fresh_map: Dictionary = sl["fresh_herbs"]
	if not fresh_map.has(sid) or int((fresh_map[sid] as Dictionary)["qty"]) < qty:
		return {"ok": false, "error": "insufficient_fresh_herb", "species_id": sid}

	var sp: Dictionary = FLORA_CATALOG[sid]
	var f_rec: Dictionary = fresh_map[sid]
	var base_pot := int(f_rec["last_potency_bps"])
	var dried_pot := (base_pot * (BPS_SCALE + DRY_POTENCY_BONUS_BPS)) / BPS_SCALE

	f_rec["qty"] = int(f_rec["qty"]) - qty
	if int(f_rec["qty"]) <= 0:
		fresh_map.erase(sid)

	var dry_map: Dictionary = sl["dried_herbs"]
	if dry_map.has(sid):
		var d_rec: Dictionary = dry_map[sid]
		d_rec["qty"] = int(d_rec["qty"]) + qty
		d_rec["potency_bps"] = maxi(int(d_rec["potency_bps"]), dried_pot)
		d_rec["dried_tick"] = current_tick
	else:
		dry_map[sid] = {
			"species_id": sid,
			"qty": qty,
			"potency_bps": dried_pot,
			"dried_tick": current_tick,
		}

	var ing_id := String(sp["ledger_ingredient_id"])
	_debit_ledger_commodity(ledger, player_slot, ing_id, qty, "fresh")
	_credit_ledger_commodity(ledger, player_slot, ing_id, qty, "dry", "prime" if dried_pot >= 10000 else "common", float(sp["unit_kg"]) * 0.45)

	sl["herbs_dried"] = int(sl["herbs_dried"]) + qty
	sl["mastery_bps"] = mini(BPS_SCALE, int(sl["mastery_bps"]) + 100)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	command_history.append({
		"op": "botany_dry_herb",
		"player_slot": player_slot,
		"species_id": sid,
		"qty": qty,
		"dried_potency_bps": dried_pot,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"species_id": sid,
		"qty": qty,
		"dried_potency_bps": dried_pot,
		"ledger_ingredient_id": ing_id,
	}


## Cloud W, one inventory: the satchel counts potency for herbs the ItemLedger holds, never more of them. Herbs brewed
## at another bench, sold or left in a chest leave the satchel here. Returns how many were taken out of it.
func trim_to_ledger(player_slot: int, ledger: ItemLedger) -> int:
	if ledger == null or not ledger.is_slot_active(player_slot) or not is_slot_active(player_slot):
		return 0
	var sl: Dictionary = slots[player_slot]
	var gone := 0
	for pair: Array in [["fresh_herbs", "fresh"], ["dried_herbs", "dry"]]:
		var left := {}
		for r: Dictionary in ledger.goods_rows(player_slot):
			if String(r.get("freshness_state", "fresh")) == String(pair[1]):
				left[String(r["id"])] = int(left.get(String(r["id"]), 0)) + int(r["count"])
		var m: Dictionary = sl[String(pair[0])]
		for hk: String in _sorted_str_keys(m):
			var ing := String((FLORA_CATALOG[hk] as Dictionary)["ledger_ingredient_id"])
			var rec: Dictionary = m[hk]
			var keep := mini(int(rec["qty"]), int(left.get(ing, 0)))
			left[ing] = int(left.get(ing, 0)) - keep
			gone += int(rec["qty"]) - keep
			rec["qty"] = keep
			if keep <= 0:
				m.erase(hk)
	return gone


## 3. `botany_brew_poultice` — Brews one of the 4 canonical medicinal poultices (`feverfew_salve`,
## `aloe_burn_balm`, `mycelia_antidote`, `frostleaf_tonic`), directly treating live infections in
## `FullNeedsDiseaseSim` AND minting canonical alchemical potions via `M9AlchemyForge` + `ItemLedger`!
@warning_ignore("integer_division")
func brew_poultice(
	player_slot: int,
	poultice_id: String,
	ledger: ItemLedger = null,
	disease_sim: FullNeedsDiseaseSim = null,
	alchemy_forge: M9AlchemyForge = null,
	opts: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var pid_s := poultice_id.strip_edges().to_lower()
	if not POULTICE_RECIPES.has(pid_s):
		return {"ok": false, "error": "unknown_poultice"}

	var rec: Dictionary = POULTICE_RECIPES[pid_s]
	var req_herbs: Dictionary = rec["herbs"]
	var sl: Dictionary = slots[player_slot]
	var dry_map: Dictionary = sl["dried_herbs"]
	var fresh_map: Dictionary = sl["fresh_herbs"]

	# Verify player_slot possesses all required herbs (dried or fresh!) before mutating anything!
	var herb_keys := _sorted_str_keys(req_herbs)
	for hk: String in herb_keys:
		var need := int(req_herbs[hk])
		var have_dry := int((dry_map[hk] as Dictionary)["qty"]) if dry_map.has(hk) else 0
		var have_fresh := int((fresh_map[hk] as Dictionary)["qty"]) if fresh_map.has(hk) else 0
		if have_dry + have_fresh < need:
			return {
				"ok": false,
				"error": "missing_required_herb",
				"poultice_id": pid_s,
				"missing_species": hk,
				"needed": need,
				"have": have_dry + have_fresh,
			}

	# Consume herbs (preferring concentrated dried stock first!) and accumulate integer potency
	var pot_sum := 0
	var pot_cnt := 0
	var used_dried := 0
	for hk: String in herb_keys:
		var need := int(req_herbs[hk])
		var sp: Dictionary = FLORA_CATALOG[hk]
		var ing_id := String(sp["ledger_ingredient_id"])
		var take_dry := mini(need, int((dry_map[hk] as Dictionary)["qty"]) if dry_map.has(hk) else 0)
		if take_dry > 0:
			var dr: Dictionary = dry_map[hk]
			pot_sum += int(dr["potency_bps"]) * take_dry
			pot_cnt += take_dry
			used_dried += take_dry
			dr["qty"] = int(dr["qty"]) - take_dry
			if int(dr["qty"]) <= 0:
				dry_map.erase(hk)
			_debit_ledger_commodity(ledger, player_slot, ing_id, take_dry, "dry")
			need -= take_dry
		if need > 0:
			var fr: Dictionary = fresh_map[hk]
			pot_sum += int(fr["last_potency_bps"]) * need
			pot_cnt += need
			fr["qty"] = int(fr["qty"]) - need
			if int(fr["qty"]) <= 0:
				fresh_map.erase(hk)
			_debit_ledger_commodity(ledger, player_slot, ing_id, need, "fresh")

	var mean_pot_bps := pot_sum / maxi(1, pot_cnt)
	var poultice_serial := _alloc_record_id("poultice:%d:%s" % [player_slot, pid_s], next_poultice_seq)
	next_poultice_seq += 1

	# Bridge 1: Supply canonical herbal reagents directly into `M9AlchemyForge` (or `ItemLedger` brew_potion)!
	var alchemy_item_id := 0
	var alchemy_ok := false
	var alchemy_profile: Dictionary = {}
	var brew_spec := {
		"base": String(rec["alchemy_base"]),
		"process": String(rec["alchemy_process"]),
		"delivery": String(rec["alchemy_delivery"]),
		"archetype": String(rec["alchemy_archetype"]),
		"inputs": (rec["alchemy_inputs"] as Array).duplicate(true),
		"mode": "standard",
		"timing_score": 0.85,
	}
	if alchemy_forge != null:
		if not alchemy_forge.has_slot(player_slot):
			alchemy_forge.register_slot(player_slot, {
				"person_id": int(sl["person_id"]),
				"name": String(sl["name"]),
				"alchemy_skill": 55.0 + float(int(sl["mastery_bps"])) / 250.0,
			})
		var bres := alchemy_forge.brew_alchemy(player_slot, brew_spec)
		if bool(bres.get("ok", false)):
			alchemy_ok = true
			alchemy_item_id = int(bres["item_id"])
			alchemy_profile = (bres["profile"] as Dictionary).duplicate(true)
			sl["alchemy_brews_supplied"] = int(sl["alchemy_brews_supplied"]) + 1
	elif ledger != null and ledger.is_slot_active(player_slot):
		var lres := ledger.submit_command(player_slot, "brew_potion", brew_spec)
		if bool(lres.get("ok", false)):
			alchemy_ok = true
			alchemy_item_id = int(lres["item_id"])
			alchemy_profile = (lres["profile"] as Dictionary).duplicate(true)

	# Bridge 2: Directly treat live infection in `FullNeedsDiseaseSim` when `disease_sim` is provided!
	var cured_diseases: Array[String] = []
	var disease_cure_applied := false
	var target_slot := int(opts.get("target_slot", player_slot))
	var apply_cure := bool(opts.get("apply_cure", disease_sim != null))
	if disease_sim != null and apply_cure:
		var target_dis := String(opts.get("target_disease", ""))
		var rem_id := String(rec["canonical_remedy"])
		var cres := disease_sim.apply_remedy(target_slot, rem_id, target_dis, current_tick, int(opts.get("settlement_id", 1)))
		if not bool(cres.get("ok", false)) and rec.has("broad_remedy"):
			cres = disease_sim.apply_remedy(target_slot, String(rec["broad_remedy"]), target_dis, current_tick, int(opts.get("settlement_id", 1)))
		if bool(cres.get("ok", false)):
			disease_cure_applied = true
			for cd: Variant in (cres.get("cured", []) as Array):
				cured_diseases.append(String(cd))
			sl["cures_applied"] = int(sl["cures_applied"]) + cured_diseases.size()

	sl["command_seq"] = int(sl["command_seq"]) + 1
	sl["mastery_bps"] = mini(BPS_SCALE, int(sl["mastery_bps"]) + 250)
	var poultice_rec := {
		"poultice_serial": poultice_serial,
		"poultice_id": pid_s,
		"display_name": String(rec["display_name"]),
		"potency_bps": mean_pot_bps,
		"used_dried_herbs": used_dried,
		"alchemy_item_id": alchemy_item_id,
		"cured_diseases": cured_diseases,
		"tick": current_tick,
	}
	(sl["poultices_brewed"] as Array).append(poultice_rec)

	_log_event("brew_poultice", poultice_serial, {
		"player_slot": player_slot,
		"poultice_id": pid_s,
		"potency_bps": mean_pot_bps,
		"alchemy_ok": alchemy_ok,
		"cured_diseases": cured_diseases,
	})
	command_history.append({
		"op": "botany_brew_poultice",
		"player_slot": player_slot,
		"poultice_id": pid_s,
		"potency_bps": mean_pot_bps,
		"cured_count": cured_diseases.size(),
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"poultice_id": pid_s,
		"poultice_serial": poultice_serial,
		"display_name": String(rec["display_name"]),
		"potency_bps": mean_pot_bps,
		"used_dried_herbs": used_dried,
		"alchemy_ok": alchemy_ok,
		"alchemy_item_id": alchemy_item_id,
		"alchemy_profile": alchemy_profile,
		"disease_cure_applied": disease_cure_applied,
		"cured_diseases": cured_diseases,
	}


## Direct reagent supply helper: turns a foraged/dried herb in `player_slot`'s satchel into a canonical
## `M9AlchemyForge` potion/oil/decoction brewed with that species' canonical alchemical reagent!
func supply_alchemy_reagent(
	player_slot: int,
	species_id: String,
	alchemy_forge: M9AlchemyForge,
	ledger: ItemLedger = null,
	archetype: String = "extract"
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if alchemy_forge == null:
		return {"ok": false, "error": "null_alchemy_forge"}
	var sid := species_id.strip_edges().to_lower()
	if not FLORA_CATALOG.has(sid):
		return {"ok": false, "error": "unknown_species"}

	var sl: Dictionary = slots[player_slot]
	var dry_map: Dictionary = sl["dried_herbs"]
	var fresh_map: Dictionary = sl["fresh_herbs"]
	var sp: Dictionary = FLORA_CATALOG[sid]
	var ing_id := String(sp["alchemy_ingredient_id"])

	var used_dried := false
	if dry_map.has(sid) and int((dry_map[sid] as Dictionary)["qty"]) >= 1:
		var dr: Dictionary = dry_map[sid]
		dr["qty"] = int(dr["qty"]) - 1
		if int(dr["qty"]) <= 0:
			dry_map.erase(sid)
		_debit_ledger_commodity(ledger, player_slot, String(sp["ledger_ingredient_id"]), 1, "dry")
		used_dried = true
	elif fresh_map.has(sid) and int((fresh_map[sid] as Dictionary)["qty"]) >= 1:
		var fr: Dictionary = fresh_map[sid]
		fr["qty"] = int(fr["qty"]) - 1
		if int(fr["qty"]) <= 0:
			fresh_map.erase(sid)
		_debit_ledger_commodity(ledger, player_slot, String(sp["ledger_ingredient_id"]), 1, "fresh")
	else:
		return {"ok": false, "error": "insufficient_herb_for_alchemy", "species_id": sid}

	if not alchemy_forge.has_slot(player_slot):
		alchemy_forge.register_slot(player_slot, {
			"person_id": int(sl["person_id"]),
			"name": String(sl["name"]),
			"alchemy_skill": 55.0 + float(int(sl["mastery_bps"])) / 250.0,
		})

	var brew_res := alchemy_forge.brew_alchemy(player_slot, {
		"archetype": archetype,
		"mode": "standard",
		"timing_score": 0.90 if used_dried else 0.78,
		"inputs": [{"ingredient": ing_id, "share": 1.0}],
	})
	if not bool(brew_res.get("ok", false)):
		return brew_res

	sl["alchemy_brews_supplied"] = int(sl["alchemy_brews_supplied"]) + 1
	return {
		"ok": true,
		"player_slot": player_slot,
		"species_id": sid,
		"alchemy_ingredient_id": ing_id,
		"used_dried": used_dried,
		"item_id": int(brew_res["item_id"]),
		"profile": brew_res["profile"],
	}


## 4. `botany_record_herbal` — Records an illustrated field specimen pressing into `player_slot`'s
## independent Illustrated Herbal catalog (`slot 0` vs `slot 1` strictly isolated!).
func record_herbal(
	player_slot: int,
	species_id: String,
	biome_id: String = "",
	notes: String = ""
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var sid := species_id.strip_edges().to_lower()
	if not FLORA_CATALOG.has(sid):
		return {"ok": false, "error": "unknown_species"}

	var sp: Dictionary = FLORA_CATALOG[sid]
	var sl: Dictionary = slots[player_slot]
	var cat: Dictionary = sl["herbal_catalog"]
	var clean_b := biome_id.strip_edges().to_lower()
	var clean_n := notes.strip_edges()
	if clean_n == "":
		clean_n = String(sp["medicinal_note"])

	var entry_id := 0
	var newly_illustrated := false
	if cat.has(sid):
		var rec: Dictionary = cat[sid]
		entry_id = int(rec["entry_id"])
		newly_illustrated = not bool(rec["illustrated"])
		rec["tier"] = "illustrated"
		rec["illustrated"] = true
		rec["illustrated_tick"] = current_tick
		rec["notes"] = clean_n
		rec["voxel_specimen"] = String(sp["voxel_specimen"])
		rec["essence"] = String(sp["essence"])
		if clean_b != "":
			var bseen: Array = rec["biomes_seen"]
			if not (clean_b in bseen):
				bseen.append(clean_b)
				bseen.sort()
	else:
		entry_id = _alloc_record_id("herbal:%d:%s" % [player_slot, sid], next_herbal_seq)
		next_herbal_seq += 1
		newly_illustrated = true
		var bseen: Array = []
		if clean_b != "":
			bseen.append(clean_b)
		cat[sid] = {
			"entry_id": entry_id,
			"species_id": sid,
			"display_name": String(sp["display_name"]),
			"latin_name": String(sp["latin_name"]),
			"voxel_specimen": String(sp["voxel_specimen"]),
			"essence": String(sp["essence"]),
			"tier": "illustrated",
			"biomes_seen": bseen,
			"peak_potency_bps": int(sp["base_potency_bps"]),
			"times_collected": 0,
			"discovered_tick": current_tick,
			"illustrated": true,
			"illustrated_tick": current_tick,
			"notes": clean_n,
		}

	sl["command_seq"] = int(sl["command_seq"]) + 1
	if newly_illustrated:
		sl["mastery_bps"] = mini(BPS_SCALE, int(sl["mastery_bps"]) + 300)

	command_history.append({
		"op": "botany_record_herbal",
		"player_slot": player_slot,
		"species_id": sid,
		"entry_id": entry_id,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"species_id": sid,
		"entry_id": entry_id,
		"newly_illustrated": newly_illustrated,
		"catalog_count": cat.size(),
		"mastery_bps": int(sl["mastery_bps"]),
	}


# ==============================================================================
# ITEMLEDGER & NOTICEFEED HELPERS
# ==============================================================================

func _credit_ledger_commodity(
	ledger: ItemLedger,
	player_slot: int,
	item_id: String,
	qty: int,
	freshness: String,
	quality: String,
	unit_kg: float
) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot) or item_id == "" or qty <= 0:
		return
	var ldst: Dictionary = ledger.slot_state(player_slot)
	var comms: Dictionary = ldst["commodities"]
	var skey := "%s|%s|%s" % [item_id, freshness, quality]
	if comms.has(skey):
		(comms[skey] as Dictionary)["count"] = int((comms[skey] as Dictionary)["count"]) + qty
	else:
		comms[skey] = {
			"id": item_id,
			"count": qty,
			"freshness_state": freshness,
			"quality_band": quality,
			"unit_kg": unit_kg,
		}
	ledger._recompute_encumbrance(ldst)


func _debit_ledger_commodity(
	ledger: ItemLedger,
	player_slot: int,
	item_id: String,
	qty: int,
	freshness: String
) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot) or item_id == "" or qty <= 0:
		return
	var ldst: Dictionary = ledger.slot_state(player_slot)
	var comms: Dictionary = ldst["commodities"]
	var rem := qty
	for q_band: String in ["prime", "common"]:
		if rem <= 0:
			break
		var skey := "%s|%s|%s" % [item_id, freshness, q_band]
		if comms.has(skey):
			var c: Dictionary = comms[skey]
			var avail := int(c["count"])
			var take := mini(rem, avail)
			c["count"] = avail - take
			rem -= take
			if int(c["count"]) <= 0:
				comms.erase(skey)
	ledger._recompute_encumbrance(ldst)


func _surface_notice_slot(
	player_slot: int,
	event_kind: String,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> void:
	if notice_feed == null or not NoticeFeed.is_valid_slot(player_slot):
		return
	if not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	var eid := _alloc_record_id("notice:%d:%d" % [player_slot, settlement_id], next_event_seq)
	next_event_seq += 1
	notice_feed.push_event(player_slot, event_kind, {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"toast_when_override": true,
		"is_actor": player_caused,
		"witnessed": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_event_seq * 4) * 1000,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
	})


func _log_event(kind: String, ref_id: int, payload: Dictionary) -> void:
	var row := payload.duplicate(true)
	row["kind"] = kind
	row["ref_id"] = ref_id
	row["tick"] = current_tick
	row["season"] = season
	botany_log.append(row)
	if botany_log.size() > 128:
		botany_log.pop_front()


func get_summary() -> Dictionary:
	var harvestable_cnt := 0
	var dormant_cnt := 0
	var flushed_cnt := 0
	var uprooted_cnt := 0
	for pid: int in _sorted_int_keys(patches):
		var p: Dictionary = patches[pid]
		if bool(p["harvestable"]):
			harvestable_cnt += 1
		if bool(p["dormant"]):
			dormant_cnt += 1
		if bool(p["rain_flushed"]):
			flushed_cnt += 1
		if bool(p["uprooted"]):
			uprooted_cnt += 1
	return {
		"ok": true,
		"current_tick": current_tick,
		"season": season,
		"weather_state": weather_state,
		"precipitation_bps": precipitation_bps,
		"biome_count": _biome_order.size(),
		"species_count": FLORA_CATALOG.size(),
		"poultice_recipes": POULTICE_RECIPES.size(),
		"patch_count": patches.size(),
		"harvestable_patches": harvestable_cnt,
		"dormant_patches": dormant_cnt,
		"rain_flushed_patches": flushed_cnt,
		"uprooted_patches": uprooted_cnt,
	}


# ==============================================================================
# DETERMINISTIC HASHING & LOSSLESS $i64 FORMAT-3 .RLMSAV PERSISTENCE
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var patches_out := {}
	for pid: int in _sorted_int_keys(patches):
		patches_out[str(pid)] = (patches[pid] as Dictionary).duplicate(true)

	var slots_out := {}
	for sl: int in _sorted_int_keys(slots):
		slots_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"botany_epoch_id": botany_epoch_id,
		"current_tick": current_tick,
		"day": day,
		"hour": hour,
		"minute": minute,
		"season_index": season_index,
		"season": season,
		"weather_state": weather_state,
		"precipitation_bps": precipitation_bps,
		"humidity_bps": humidity_bps,
		"ambient_temp_dc": ambient_temp_dc,
		"next_patch_seq": next_patch_seq,
		"next_poultice_seq": next_poultice_seq,
		"next_herbal_seq": next_herbal_seq,
		"next_event_seq": next_event_seq,
		"patches": patches_out,
		"slots": slots_out,
		"botany_log": botany_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Transactional state restore validating format, schema version, SHA-256 checksum & integer fields!
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "botany_snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_botany_format"}
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_botany_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	for ik: String in [
		"world_seed", "botany_epoch_id", "current_tick", "day", "hour", "minute",
		"season_index", "precipitation_bps", "humidity_bps", "ambient_temp_dc",
		"next_patch_seq", "next_poultice_seq", "next_herbal_seq", "next_event_seq",
	]:
		var iv: Variant = d.get(ik, null)
		if (iv is bool) or not (iv is int):
			return {"ok": false, "error": "invalid_int_field:%s" % ik}

	world_seed = int(d["world_seed"])
	botany_epoch_id = int(d["botany_epoch_id"])
	current_tick = int(d["current_tick"])
	day = int(d["day"])
	hour = int(d["hour"])
	minute = int(d["minute"])
	season_index = int(d["season_index"])
	season = String(d.get("season", SEASONS[clampi(season_index, 0, 3)]))
	weather_state = String(d.get("weather_state", "clear"))
	precipitation_bps = int(d["precipitation_bps"])
	humidity_bps = int(d["humidity_bps"])
	ambient_temp_dc = int(d["ambient_temp_dc"])
	next_patch_seq = int(d["next_patch_seq"])
	next_poultice_seq = int(d["next_poultice_seq"])
	next_herbal_seq = int(d["next_herbal_seq"])
	next_event_seq = int(d["next_event_seq"])

	patches.clear()
	var p_in: Variant = d.get("patches", {})
	if p_in is Dictionary:
		for pk: String in _sorted_str_keys(p_in as Dictionary):
			var pd: Dictionary = ((p_in as Dictionary)[pk] as Dictionary).duplicate(true)
			patches[int(pd["patch_id"])] = pd

	slots.clear()
	var sl_in: Variant = d.get("slots", {})
	if sl_in is Dictionary:
		for sk: String in _sorted_str_keys(sl_in as Dictionary):
			var sld: Dictionary = ((sl_in as Dictionary)[sk] as Dictionary).duplicate(true)
			slots[int(sld["player_slot"])] = sld

	botany_log.clear()
	if d.get("botany_log") is Array:
		for r: Variant in (d["botany_log"] as Array):
			if r is Dictionary:
				botany_log.append((r as Dictionary).duplicate(true))

	command_history.clear()
	if d.get("command_history") is Array:
		for r: Variant in (d["command_history"] as Array):
			if r is Dictionary:
				command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs `HerbalismSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `GATH` mixed chunk section 255 + per-slot slices, `END_`).
func pack_format3_envelope(active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in active_slots:
		if is_valid_slot(sv):
			var si := int(sv)
			if not (si in slots_clean):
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
		"game_build": "realmgdx-botany",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "botany_herbalism_state",
	}

	var gath_sections: Array = []
	gath_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		gath_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("GATH", gath_sections, 1, SaveGame.F_OPTIONAL))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `HerbalismSim` (and optional `ItemLedger`) from a Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {
			"ok": false,
			"code": String(read_res.get("code", "")),
			"error": String(read_res.get("error", "read_envelope_failed")),
		}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("GATH"):
		return {"ok": false, "code": "missing_chunk", "error": "missing_GATH_chunk"}
	var gath: Dictionary = by_tag["GATH"]
	var decoded: Dictionary = gath.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "code": "missing_section", "error": "missing_GATH_shared_section_255"}

	var sim := HerbalismSim.new(1, 0, true)
	var imp := sim.import_state_dict(decoded[shared_key], true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "code": "import_failed", "error": String(imp.get("error", "import_failed"))}

	var ledger_ok := true
	if restore_ledger != null and by_tag.has("LDGR"):
		var lres := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		ledger_ok = bool(lres.get("ok", false))
		if not ledger_ok:
			return {"ok": false, "code": "ldgr_failed", "error": String(lres.get("error", "ldgr_restore_failed"))}

	return {
		"ok": true,
		"sim": sim,
		"ledger_restored": restore_ledger != null and by_tag.has("LDGR") and ledger_ok,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
