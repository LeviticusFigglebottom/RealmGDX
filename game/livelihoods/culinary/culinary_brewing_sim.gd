class_name CulinaryBrewingSim
extends RefCounted
## Pure fixed-point integer Regional Culinary Traditions, Hearth Cooking, Ale/Wine/Mead Brewing,
## Vintage Cask Aging & Diplomatic Cultural Feast Banquets natively inside `game/livelihoods/culinary/`.
##
## Features:
##   - Canonical 11-Culture Signature Gastronomy & Brewing Registry dynamically loaded from
##     `data/cultures/_index.json`, `data/cultures/*.json`, `data/crafting/cuisines.json`, and
##     `data/themes/fantasy/crafting/dishes.json` via `DataRoot`!
##   - Real ingredient pipeline bridging `FarmingFishingSim` (crops & fish), `FaunaEcologySim`
##     (venison, boar, mutton, fowl, trout), and `HerbalismSim` (herbs, fungi & spices) directly
##     into `ItemLedger` (`cook_dish` -> real 64-bit `$i64` `ItemModel` dishes & vintage bottles).
##   - Cask Fermentation & Vintage Aging across Chronicle days:
##       * Sealed casks mature deterministically (`new` -> `seasoned` -> `vintage` -> `reserve`)
##         with surging vintage quality & copper value!
##       * Unsealed / compromised casks sour into `vinegar` (negative control!).
##   - Live `FullNeedsDiseaseSim` Nourishment & Culinary Buffs:
##       * Eating cooked regional dishes (and pairing regional brews) restores hunger, thirst, and
##         warmth directly on live `FullNeedsDiseaseSim`, granting deterministic stamina, morale,
##         and cold-resistance buffs (while spoiled fare triggers food-sickness negative control!).
##   - Diplomatic Cultural Feast Banquets (`culinary_host_banquet`):
##       * Serving a guest faction's preferred regional cuisine (amplified by vintage reserve brews)
##         raises diplomatic standing & posts an `event.Feast` proclamation on `NoticeFeed`.
##       * Serving spoiled dishes, sour vinegar, or culturally taboo/insulting fare lowers standing
##         and posts an `event.FeastSickness` scandal on `NoticeFeed` (negative control!).
##   - 5 Slot-Scoped `CommandOps` (`culinary_cook_dish`, `culinary_brew_cask`,
##     `culinary_bottle_vintage`, `culinary_eat_meal`, `culinary_host_banquet`) with strict
##     2-player (`slot 0` vs `slot 1`) isolation and missing-ingredient rejection.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO
##     `to_dict`/`from_dict`, ZERO `var_to_bytes`) round-tripped through `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys.

const SCHEMA_FORMAT := "realm-culinary-brewing/1"
const SCHEMA_VERSION := 1

const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const BPS_SCALE := 10000
const MAX_SLOT := 254
const RECORD_ID_DOMAIN_BIT := 1 << 62   # > 2^53-1: exercises lossless $i64 JSON encoding

## Cask fermentation & vintage aging thresholds (Chronicle days) and fixed-point multipliers (bps).
const CASK_SEASONED_DAYS := 14
const CASK_VINTAGE_DAYS := 60
const CASK_RESERVE_DAYS := 180
const CASK_UNSEALED_SOUR_DAYS := 3

const VINTAGE_STAGE_PARAMS := {
	"new":      {"label": "New Draught",     "min_days": 0,   "quality_mult_bps": 10000, "value_mult_bps": 10000, "banquet_bonus": 30},
	"seasoned": {"label": "Seasoned Cask",   "min_days": 14,  "quality_mult_bps": 12500, "value_mult_bps": 14500, "banquet_bonus": 55},
	"vintage":  {"label": "Cellar Vintage",  "min_days": 60,  "quality_mult_bps": 15500, "value_mult_bps": 21000, "banquet_bonus": 85},
	"reserve":  {"label": "Grand Reserve",   "min_days": 180, "quality_mult_bps": 19000, "value_mult_bps": 32000, "banquet_bonus": 125},
	"vinegar":  {"label": "Soured Vinegar",  "min_days": 0,   "quality_mult_bps": 1500,  "value_mult_bps": 2000,  "banquet_bonus": -120},
}

const CULINARY_COMMANDS := [
	[&"culinary_cook_dish",      CommandOps.Route.SIM, ["culture_id"]],
	[&"culinary_brew_cask",      CommandOps.Route.SIM, ["culture_id"]],
	[&"culinary_bottle_vintage", CommandOps.Route.SIM, ["cask_id"]],
	[&"culinary_eat_meal",       CommandOps.Route.SIM, ["dish_id"]],
	[&"culinary_host_banquet",   CommandOps.Route.SIM, ["guest_faction_id", "guest_culture_id", "dish_id"]],
]

## Canonical 11-Culture Regional Signature Dishes & Signature Brews.
## Every culture entry is hydrated & validated at boot against `data/cultures/*.json`,
## `data/crafting/cuisines.json`, and `data/themes/fantasy/crafting/dishes.json` via `DataRoot`.
const REGIONAL_TRADITIONS := {
	"hearthfolk": {
		"culture_id": "hearthfolk",
		"fallback_name": "Hearthfolk",
		"dish_key": "hearth_honeyed_venison_stew",
		"dish_name": "Honeyed Venison Stew",
		"dish_template": "dish.stew",
		"dish_method": "cook.boil",
		"dish_station": "st.kitchen",
		"dish_tags": ["meat.game", "root_veg", "honey", "herb.mild"],
		"dish_pantry_req": {"venison": 2, "turnip": 2, "honey": 1, "sunbloom": 1},
		"dish_craft_inputs": [
			{"ingredient": "meat.game", "share": 0.50},
			{"ingredient": "root_veg", "share": 0.25},
			{"ingredient": "honey", "share": 0.125},
			{"ingredient": "herb.mild", "share": 0.125},
		],
		"nutrition_pts": 52,
		"warmth_pts": 34,
		"stamina_bonus_bps": 2000,
		"morale_bonus_bps": 1800,
		"cold_resist_bps": 1800,
		"buff_hours": 8,
		"dish_value_cp": 42,
		"servings_per_cook": 3,
		"brew_key": "hearth_amber_ale",
		"brew_name": "Hearth Amber Ale",
		"brew_template": "drink.ale",
		"brew_method": "cook.ferment",
		"brew_station": "st.brewhouse",
		"brew_pantry_req": {"barley": 3, "feverfew": 1, "honey": 1},
		"brew_craft_inputs": [
			{"ingredient": "grain.hardy", "share": 0.625},
			{"ingredient": "herb.bitter", "share": 0.25},
			{"ingredient": "honey", "share": 0.125},
		],
		"hydration_pts": 40,
		"brew_warmth_pts": 16,
		"brew_morale_bps": 1500,
		"brew_cold_resist_bps": 1000,
		"cask_base_value_cp": 95,
		"bottles_per_cask": 6,
		"is_alcoholic": true,
	},
	"fjordfolk": {
		"culture_id": "fjordfolk",
		"fallback_name": "Fjordfolk",
		"dish_key": "fjord_smoked_trout_skause",
		"dish_name": "Smoked Trout & Barley Skause",
		"dish_template": "dish.cured",
		"dish_method": "cook.smoke",
		"dish_station": "st.smokehouse",
		"dish_tags": ["fish.lean", "fish.fatty", "grain.hardy", "herb.cooling"],
		"dish_pantry_req": {"brook_trout": 2, "barley": 2, "frostleaf": 1},
		"dish_craft_inputs": [
			{"ingredient": "fish.fatty", "share": 0.50},
			{"ingredient": "grain.hardy", "share": 0.375},
			{"ingredient": "herb.cooling", "share": 0.125},
		],
		"nutrition_pts": 50,
		"warmth_pts": 38,
		"stamina_bonus_bps": 2200,
		"morale_bonus_bps": 1600,
		"cold_resist_bps": 2800,
		"buff_hours": 10,
		"dish_value_cp": 46,
		"servings_per_cook": 3,
		"brew_key": "fjord_pine_spiced_mead",
		"brew_name": "Pine-Spiced Mjod Mead",
		"brew_template": "drink.mead",
		"brew_method": "cook.ferment",
		"brew_station": "st.brewhouse",
		"brew_pantry_req": {"honey": 3, "frostleaf": 1, "myrrh_resin": 1},
		"brew_craft_inputs": [
			{"ingredient": "honey", "share": 0.625},
			{"ingredient": "herb.cooling", "share": 0.1875},
			{"ingredient": "spice.warm", "share": 0.1875},
		],
		"hydration_pts": 36,
		"brew_warmth_pts": 28,
		"brew_morale_bps": 2000,
		"brew_cold_resist_bps": 2400,
		"cask_base_value_cp": 135,
		"bottles_per_cask": 6,
		"is_alcoholic": true,
	},
	"imperial": {
		"culture_id": "imperial",
		"fallback_name": "Imperial",
		"dish_key": "imperial_saffron_roast",
		"dish_name": "Saffron Roast Fowl",
		"dish_template": "dish.roast",
		"dish_method": "cook.roast",
		"dish_station": "st.oven",
		"dish_tags": ["meat.fowl", "grain.fine", "spice.warm"],
		"dish_pantry_req": {"marsh_fowl": 2, "wheat": 2, "myrrh_resin": 1, "sunbloom": 1},
		"dish_craft_inputs": [
			{"ingredient": "meat.fowl", "share": 0.50},
			{"ingredient": "grain.fine", "share": 0.25},
			{"ingredient": "spice.warm", "share": 0.125},
			{"ingredient": "herb.mild", "share": 0.125},
		],
		"nutrition_pts": 48,
		"warmth_pts": 26,
		"stamina_bonus_bps": 1900,
		"morale_bonus_bps": 2400,
		"cold_resist_bps": 1200,
		"buff_hours": 8,
		"dish_value_cp": 58,
		"servings_per_cook": 3,
		"brew_key": "imperial_vintage_red",
		"brew_name": "Imperial Vintage Red Wine",
		"brew_template": "drink.wine",
		"brew_method": "cook.ferment",
		"brew_station": "st.brewhouse",
		"brew_pantry_req": {"sweet_fruit": 3, "myrrh_resin": 1, "honey": 1},
		"brew_craft_inputs": [
			{"ingredient": "fruit.sweet", "share": 0.75},
			{"ingredient": "spice.warm", "share": 0.125},
			{"ingredient": "honey", "share": 0.125},
		],
		"hydration_pts": 38,
		"brew_warmth_pts": 18,
		"brew_morale_bps": 2400,
		"brew_cold_resist_bps": 1100,
		"cask_base_value_cp": 150,
		"bottles_per_cask": 6,
		"is_alcoholic": true,
	},
	"clanfolk": {
		"culture_id": "clanfolk",
		"fallback_name": "Clanfolk",
		"dish_key": "clan_highland_haggis_brose",
		"dish_name": "Highland Haggis & Oat Brose",
		"dish_template": "dish.sausage",
		"dish_method": "cook.roast",
		"dish_station": "st.kitchen",
		"dish_tags": ["meat.domestic", "offal", "grain.hardy"],
		"dish_pantry_req": {"mutton": 2, "winter_rye": 2, "feverfew": 1},
		"dish_craft_inputs": [
			{"ingredient": "meat.domestic", "share": 0.50},
			{"ingredient": "grain.hardy", "share": 0.375},
			{"ingredient": "herb.bitter", "share": 0.125},
		],
		"nutrition_pts": 56,
		"warmth_pts": 40,
		"stamina_bonus_bps": 2400,
		"morale_bonus_bps": 1900,
		"cold_resist_bps": 2600,
		"buff_hours": 10,
		"dish_value_cp": 44,
		"servings_per_cook": 3,
		"brew_key": "clan_peat_highland_uisge",
		"brew_name": "Peat-Smoked Highland Uisge",
		"brew_template": "drink.spirit",
		"brew_method": "cook.distil",
		"brew_station": "st.kitchen",
		"brew_pantry_req": {"barley": 2, "winter_rye": 2, "feverfew": 1},
		"brew_craft_inputs": [
			{"ingredient": "grain.hardy", "share": 0.75},
			{"ingredient": "herb.bitter", "share": 0.25},
		],
		"hydration_pts": 26,
		"brew_warmth_pts": 35,
		"brew_morale_bps": 2200,
		"brew_cold_resist_bps": 2800,
		"cask_base_value_cp": 165,
		"bottles_per_cask": 6,
		"is_alcoholic": true,
	},
	"fenfolk": {
		"culture_id": "fenfolk",
		"fallback_name": "Fenfolk",
		"dish_key": "fen_smoked_eel_pie",
		"dish_name": "Smoked Fen-Eel Pie",
		"dish_template": "dish.pie",
		"dish_method": "cook.bake",
		"dish_station": "st.oven",
		"dish_tags": ["fish.fatty", "grain.hardy", "herb.bitter"],
		"dish_pantry_req": {"river_eel": 2, "winter_rye": 2, "marsh_nightshade": 1},
		"dish_craft_inputs": [
			{"ingredient": "fish.fatty", "share": 0.50},
			{"ingredient": "grain.hardy", "share": 0.375},
			{"ingredient": "herb.bitter", "share": 0.125},
		],
		"nutrition_pts": 50,
		"warmth_pts": 30,
		"stamina_bonus_bps": 2100,
		"morale_bonus_bps": 1500,
		"cold_resist_bps": 2100,
		"buff_hours": 9,
		"dish_value_cp": 40,
		"servings_per_cook": 3,
		"brew_key": "fen_peat_dark_ale",
		"brew_name": "Peat-Dark Fen Ale",
		"brew_template": "drink.ale",
		"brew_method": "cook.ferment",
		"brew_station": "st.brewhouse",
		"brew_pantry_req": {"barley": 3, "marsh_nightshade": 1},
		"brew_craft_inputs": [
			{"ingredient": "grain.hardy", "share": 0.75},
			{"ingredient": "herb.bitter", "share": 0.25},
		],
		"hydration_pts": 42,
		"brew_warmth_pts": 20,
		"brew_morale_bps": 1600,
		"brew_cold_resist_bps": 1600,
		"cask_base_value_cp": 88,
		"bottles_per_cask": 6,
		"is_alcoholic": true,
	},
	"steppe_riders": {
		"culture_id": "steppe_riders",
		"fallback_name": "Steppe Riders",
		"dish_key": "steppe_spiced_mutton_buuz",
		"dish_name": "Spiced Mutton Buuz Dumplings",
		"dish_template": "dish.dumpling",
		"dish_method": "cook.boil",
		"dish_station": "st.kitchen",
		"dish_tags": ["meat.domestic", "grain.fine", "spice.warm"],
		"dish_pantry_req": {"mutton": 2, "wheat": 2, "myrrh_resin": 1},
		"dish_craft_inputs": [
			{"ingredient": "meat.domestic", "share": 0.50},
			{"ingredient": "grain.fine", "share": 0.375},
			{"ingredient": "spice.warm", "share": 0.125},
		],
		"nutrition_pts": 54,
		"warmth_pts": 34,
		"stamina_bonus_bps": 2500,
		"morale_bonus_bps": 1800,
		"cold_resist_bps": 2200,
		"buff_hours": 9,
		"dish_value_cp": 45,
		"servings_per_cook": 3,
		"brew_key": "steppe_fermented_kumis",
		"brew_name": "Steppe Fermented Kumis",
		"brew_template": "drink.milk_ferment",
		"brew_method": "cook.ferment",
		"brew_station": "st.brewhouse",
		"brew_pantry_req": {"milk": 3, "sunbloom": 1},
		"brew_craft_inputs": [
			{"ingredient": "milk", "share": 0.875},
			{"ingredient": "herb.mild", "share": 0.125},
		],
		"hydration_pts": 48,
		"brew_warmth_pts": 15,
		"brew_morale_bps": 1700,
		"brew_cold_resist_bps": 1400,
		"cask_base_value_cp": 84,
		"bottles_per_cask": 6,
		"is_alcoholic": true,
	},
	"wellfolk": {
		"culture_id": "wellfolk",
		"fallback_name": "Wellfolk",
		"dish_key": "wellfolk_spiced_date_flatbread",
		"dish_name": "Spiced Date Flatbread",
		"dish_template": "dish.flatbread",
		"dish_method": "cook.roast",
		"dish_station": "st.oven",
		"dish_tags": ["grain.fine", "fruit.sweet", "spice.warm"],
		"dish_pantry_req": {"wheat": 2, "sweet_fruit": 2, "myrrh_resin": 1},
		"dish_craft_inputs": [
			{"ingredient": "grain.fine", "share": 0.50},
			{"ingredient": "fruit.sweet", "share": 0.375},
			{"ingredient": "spice.warm", "share": 0.125},
		],
		"nutrition_pts": 46,
		"warmth_pts": 20,
		"stamina_bonus_bps": 2100,
		"morale_bonus_bps": 2200,
		"cold_resist_bps": 1100,
		"buff_hours": 8,
		"dish_value_cp": 48,
		"servings_per_cook": 3,
		"brew_key": "wellfolk_oasis_mint_tea",
		"brew_name": "Three-Cup Oasis Mint Tea",
		"brew_template": "drink.tea",
		"brew_method": "cook.steep",
		"brew_station": "st.kitchen",
		"brew_pantry_req": {"amber_aloe": 2, "honey": 1, "myrrh_resin": 1},
		"brew_craft_inputs": [
			{"ingredient": "herb.cooling", "share": 0.50},
			{"ingredient": "honey", "share": 0.25},
			{"ingredient": "spice.warm", "share": 0.25},
		],
		"hydration_pts": 55,
		"brew_warmth_pts": 18,
		"brew_morale_bps": 2100,
		"brew_cold_resist_bps": 900,
		"cask_base_value_cp": 110,
		"bottles_per_cask": 6,
		"is_alcoholic": false,
	},
	"canopy_kin": {
		"culture_id": "canopy_kin",
		"fallback_name": "Canopy Kin",
		"dish_key": "canopy_citrus_reef_skewers",
		"dish_name": "Citrus Reef-Fish Skewers",
		"dish_template": "dish.skewer",
		"dish_method": "cook.roast",
		"dish_station": "st.kitchen",
		"dish_tags": ["fish.lean", "fruit.sweet", "herb.cooling"],
		"dish_pantry_req": {"river_trout": 2, "turnip": 1, "sweet_fruit": 1, "amber_aloe": 1},
		"dish_craft_inputs": [
			{"ingredient": "fish.lean", "share": 0.50},
			{"ingredient": "tuber", "share": 0.25},
			{"ingredient": "fruit.sweet", "share": 0.125},
			{"ingredient": "herb.cooling", "share": 0.125},
		],
		"nutrition_pts": 45,
		"warmth_pts": 22,
		"stamina_bonus_bps": 2200,
		"morale_bonus_bps": 2000,
		"cold_resist_bps": 1000,
		"buff_hours": 8,
		"dish_value_cp": 44,
		"servings_per_cook": 3,
		"brew_key": "canopy_palm_blossom_wine",
		"brew_name": "Canopy Palm-Blossom Wine",
		"brew_template": "drink.wine",
		"brew_method": "cook.ferment",
		"brew_station": "st.brewhouse",
		"brew_pantry_req": {"sweet_fruit": 2, "sunbloom": 2, "honey": 1},
		"brew_craft_inputs": [
			{"ingredient": "fruit.sweet", "share": 0.625},
			{"ingredient": "herb.mild", "share": 0.25},
			{"ingredient": "honey", "share": 0.125},
		],
		"hydration_pts": 44,
		"brew_warmth_pts": 14,
		"brew_morale_bps": 2100,
		"brew_cold_resist_bps": 900,
		"cask_base_value_cp": 115,
		"bottles_per_cask": 6,
		"is_alcoholic": true,
	},
	"hedgefolk": {
		"culture_id": "hedgefolk",
		"fallback_name": "Hedgefolk",
		"dish_key": "hedge_honey_mushroom_pie",
		"dish_name": "Hedgerow Honey-Mushroom Pie",
		"dish_template": "dish.pie",
		"dish_method": "cook.bake",
		"dish_station": "st.oven",
		"dish_tags": ["grain.fine", "mushroom.common", "honey"],
		"dish_pantry_req": {"wheat": 2, "crimson_bloodcap": 1, "honey": 2, "sunbloom": 1},
		"dish_craft_inputs": [
			{"ingredient": "grain.fine", "share": 0.375},
			{"ingredient": "mushroom.common", "share": 0.25},
			{"ingredient": "honey", "share": 0.25},
			{"ingredient": "herb.mild", "share": 0.125},
		],
		"nutrition_pts": 49,
		"warmth_pts": 28,
		"stamina_bonus_bps": 1800,
		"morale_bonus_bps": 2500,
		"cold_resist_bps": 1500,
		"buff_hours": 9,
		"dish_value_cp": 50,
		"servings_per_cook": 3,
		"brew_key": "hedge_bramble_scrumpy_cider",
		"brew_name": "Bramble-Orchard Scrumpy Cider",
		"brew_template": "drink.cider",
		"brew_method": "cook.ferment",
		"brew_station": "st.brewhouse",
		"brew_pantry_req": {"sour_fruit": 3, "honey": 1, "sunbloom": 1},
		"brew_craft_inputs": [
			{"ingredient": "fruit.sour", "share": 0.75},
			{"ingredient": "honey", "share": 0.125},
			{"ingredient": "herb.mild", "share": 0.125},
		],
		"hydration_pts": 44,
		"brew_warmth_pts": 16,
		"brew_morale_bps": 2300,
		"brew_cold_resist_bps": 1200,
		"cask_base_value_cp": 105,
		"bottles_per_cask": 6,
		"is_alcoholic": true,
	},
	"forgefolk": {
		"culture_id": "forgefolk",
		"fallback_name": "Forgefolk",
		"dish_key": "forge_ember_boar_roast",
		"dish_name": "Ember-Hearth Boar Roast",
		"dish_template": "dish.roast",
		"dish_method": "cook.roast",
		"dish_station": "st.oven",
		"dish_tags": ["meat.game", "grain.hardy", "mushroom.common"],
		"dish_pantry_req": {"boar_haunch": 2, "barley": 2, "crimson_bloodcap": 1},
		"dish_craft_inputs": [
			{"ingredient": "meat.game", "share": 0.50},
			{"ingredient": "grain.hardy", "share": 0.375},
			{"ingredient": "mushroom.common", "share": 0.125},
		],
		"nutrition_pts": 60,
		"warmth_pts": 44,
		"stamina_bonus_bps": 2600,
		"morale_bonus_bps": 1900,
		"cold_resist_bps": 3000,
		"buff_hours": 12,
		"dish_value_cp": 54,
		"servings_per_cook": 3,
		"brew_key": "forge_slag_stout_ale",
		"brew_name": "Dark Slag-Stout Ale",
		"brew_template": "drink.ale",
		"brew_method": "cook.ferment",
		"brew_station": "st.brewhouse",
		"brew_pantry_req": {"barley": 2, "winter_rye": 2, "crimson_bloodcap": 1},
		"brew_craft_inputs": [
			{"ingredient": "grain.hardy", "share": 0.75},
			{"ingredient": "mushroom.common", "share": 0.125},
			{"ingredient": "herb.bitter", "share": 0.125},
		],
		"hydration_pts": 38,
		"brew_warmth_pts": 30,
		"brew_morale_bps": 2000,
		"brew_cold_resist_bps": 2500,
		"cask_base_value_cp": 125,
		"bottles_per_cask": 6,
		"is_alcoholic": true,
	},
	"goblin_warren": {
		"culture_id": "goblin_warren",
		"fallback_name": "Goblin Warren",
		"dish_key": "goblin_mycelia_rotpot",
		"dish_name": "Underdeep Mycelia Rot-Pot",
		"dish_template": "dish.stew",
		"dish_method": "cook.boil",
		"dish_station": "st.kitchen",
		"dish_tags": ["monster.fungal_flesh", "offal", "blood", "reagent.spore"],
		"dish_pantry_req": {"boar_haunch": 1, "luminous_mycelia": 2, "marsh_nightshade": 1},
		"dish_craft_inputs": [
			{"ingredient": "meat.game", "share": 0.375},
			{"ingredient": "reagent.spore", "share": 0.375},
			{"ingredient": "herb.bitter", "share": 0.25},
		],
		"nutrition_pts": 38,
		"warmth_pts": 22,
		"stamina_bonus_bps": 1400,
		"morale_bonus_bps": 1000,
		"cold_resist_bps": 1400,
		"buff_hours": 6,
		"dish_value_cp": 24,
		"servings_per_cook": 3,
		"brew_key": "goblin_warren_fungal_grog",
		"brew_name": "Warren Fungal Grog",
		"brew_template": "drink.ale",
		"brew_method": "cook.ferment",
		"brew_station": "st.brewhouse",
		"brew_pantry_req": {"barley": 2, "luminous_mycelia": 2, "feverfew": 1},
		"brew_craft_inputs": [
			{"ingredient": "grain.hardy", "share": 0.50},
			{"ingredient": "reagent.spore", "share": 0.25},
			{"ingredient": "herb.bitter", "share": 0.25},
		],
		"hydration_pts": 32,
		"brew_warmth_pts": 18,
		"brew_morale_bps": 1200,
		"brew_cold_resist_bps": 1200,
		"cask_base_value_cp": 55,
		"bottles_per_cask": 6,
		"is_alcoholic": true,
	},
}

var world_seed: int = 1
var culinary_epoch_id: int = 0
var current_tick: int = 0
var current_day: int = 0

var next_dish_seq: int = 1
var next_cask_seq: int = 1
var next_bottle_seq: int = 1
var next_banquet_seq: int = 1
var next_event_seq: int = 1

var notice_feed: NoticeFeed = null
var culture_order: Array[String] = []
var culture_registry: Dictionary = {}  # culture_id -> hydrated Dictionary from DataRoot
var slots: Dictionary = {}             # player_slot (int) -> SlotState Dictionary
var banquet_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []


func _init(p_world_seed: int = 1, start_tick: int = 0, auto_load_data: bool = true) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, start_tick)
	current_day = current_tick / TICKS_PER_DAY
	culinary_epoch_id = _alloc_record_id("culinary_epoch:%d" % world_seed, 1)
	ensure_commands_registered()
	if auto_load_data:
		load_culture_traditions_from_data()


static func ensure_commands_registered() -> void:
	for row: Array in CULINARY_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


static func is_valid_slot(v: Variant) -> bool:
	if (v is bool) or not (v is int):
		return false
	var i := int(v)
	return i >= 0 and i <= MAX_SLOT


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


func _alloc_record_id(salt_tag: String, seq: int) -> int:
	var eid := RealmRng.hash_string(salt_tag)
	var lo := RealmRng.draw_u64(world_seed, eid, RealmRng.STREAM_SYS_ID_SALT, seq, 0xC00B) & 0x3FFFFFFFFFFFFFFF
	return RECORD_ID_DOMAIN_BIT | lo


func attach_notice_feed(nf: NoticeFeed) -> void:
	notice_feed = nf
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ==============================================================================
# 11-CULTURE GASTRONOMY REGISTRY LOADER (DataRoot)
# ==============================================================================

func load_culture_traditions_from_data() -> Dictionary:
	culture_order.clear()
	culture_registry.clear()

	var idx_raw: Variant = DataRoot.load_json("cultures/_index.json")
	var cuisines_raw: Variant = DataRoot.load_json("crafting/cuisines.json")
	var dishes_theme_raw: Variant = DataRoot.load_json(DataPacks.theme_rel("crafting/dishes.json"))

	var cuisines_map: Dictionary = cuisines_raw.get("cultures", {}) if (cuisines_raw is Dictionary and cuisines_raw.get("cultures") is Dictionary) else {}
	var theme_dishes_map: Dictionary = dishes_theme_raw.get("culture_names", {}) if (dishes_theme_raw is Dictionary and dishes_theme_raw.get("culture_names") is Dictionary) else {}

	var discovered_ids: Array[String] = []
	if idx_raw is Dictionary and idx_raw.get("cultures") is Array:
		for entry: Variant in (idx_raw["cultures"] as Array):
			if entry is Dictionary:
				var cid := String((entry as Dictionary).get("id", "")).strip_edges().to_lower()
				if cid != "" and not (cid in discovered_ids):
					discovered_ids.append(cid)
	if discovered_ids.is_empty():
		for k: String in _sorted_str_keys(REGIONAL_TRADITIONS):
			discovered_ids.append(k)
	discovered_ids.sort()

	var loaded_culture_files := 0
	for cid: String in discovered_ids:
		if not REGIONAL_TRADITIONS.has(cid):
			continue
		var base: Dictionary = (REGIONAL_TRADITIONS[cid] as Dictionary).duplicate(true)
		var c_doc: Variant = DataRoot.load_json("cultures/%s.json" % cid)
		var loaded_json := false
		var hosp_bps := 5000
		var revelry_bps := 5000
		var style_fam := "mixed"
		var kind_s := "people"
		var homeland_biomes: Array[String] = []
		var theme_rel := DataPacks.theme_rel("cultures/%s.json" % cid)

		if c_doc is Dictionary:
			loaded_json = true
			loaded_culture_files += 1
			var cd: Dictionary = c_doc
			kind_s = String(cd.get("kind", "people"))
			style_fam = String(cd.get("style_family", "mixed"))
			var vals: Dictionary = cd.get("values", {}) if cd.get("values") is Dictionary else {}
			hosp_bps = clampi(int(round(float(vals.get("hospitality", 0.5)) * float(BPS_SCALE))), 0, BPS_SCALE)
			revelry_bps = clampi(int(round(float(vals.get("revelry", 0.5)) * float(BPS_SCALE))), 0, BPS_SCALE)
			var seed_d: Dictionary = cd.get("seeding", {}) if cd.get("seeding") is Dictionary else {}
			if seed_d.get("homeland_biomes") is Dictionary:
				for bk: String in _sorted_str_keys(seed_d["homeland_biomes"] as Dictionary):
					homeland_biomes.append(bk)
			var tt := String(cd.get("theme_text", "")).strip_edges()
			if tt.begins_with("data/"):
				theme_rel = tt.substr(5)
			elif tt != "":
				theme_rel = tt

		var disp_name := String(base["fallback_name"])
		var t_doc: Variant = DataRoot.load_json(theme_rel)
		if t_doc is Dictionary and String((t_doc as Dictionary).get("name", "")) != "":
			disp_name = String((t_doc as Dictionary)["name"])

		var cuis: Dictionary = cuisines_map.get(cid, {}) if cuisines_map.get(cid) is Dictionary else {}
		var taboos: Array[String] = []
		if cuis.get("taboo") is Array:
			for tb: Variant in (cuis["taboo"] as Array):
				taboos.append(String(tb))
		var td_row: Dictionary = theme_dishes_map.get(cid, {}) if theme_dishes_map.get(cid) is Dictionary else {}

		base["display_name"] = disp_name
		base["loaded_from_data"] = loaded_json
		base["kind"] = kind_s
		base["style_family"] = style_fam
		base["hospitality_bps"] = hosp_bps
		base["revelry_bps"] = revelry_bps
		base["homeland_biomes"] = homeland_biomes
		base["feast_holiday"] = String(cuis.get("feast_holiday", "harvest_home"))
		base["feast_name"] = String(td_row.get("feast", "%s Feast" % disp_name))
		base["hospitality_custom"] = String(cuis.get("hospitality", "warm hearth and full cup"))
		base["taboo"] = taboos
		base["canonical_drink_template"] = String(cuis.get("drink", base["brew_template"]))

		culture_order.append(cid)
		culture_registry[cid] = base

	return {
		"ok": culture_order.size() == 11,
		"culture_count": culture_order.size(),
		"loaded_culture_files": loaded_culture_files,
	}


func list_cultures() -> Array[String]:
	return culture_order.duplicate()


func get_culture_tradition(culture_id: String) -> Dictionary:
	var cid := culture_id.strip_edges().to_lower()
	if not culture_registry.has(cid):
		return {}
	return (culture_registry[cid] as Dictionary).duplicate(true)


# ==============================================================================
# SLOT LIFECYCLE & INGREDIENT BRIDGES (2P ISOLATED)
# ==============================================================================

func _new_slot_state(player_slot: int, person_id: int, display_name: String, culture_id: String, coin_cp: int) -> Dictionary:
	var cid := culture_id.strip_edges().to_lower()
	if not culture_registry.has(cid):
		cid = "hearthfolk"
	return {
		"player_slot": player_slot,
		"person_id": person_id,
		"name": display_name,
		"culture_id": cid,
		"coin_cp": maxi(0, coin_cp),
		"cooking_xp": 0,
		"cooking_skill": 50,
		"brewing_xp": 0,
		"brewing_skill": 50,
		"pantry": {},               # ingredient_token (String) -> int qty
		"dishes": {},               # dish_id (int) -> Dish Dictionary
		"casks": {},                # cask_id (int) -> Cask Dictionary
		"bottles": {},              # bottle_id (int) -> BottleLot Dictionary
		"active_buffs": [],         # Array[Dictionary]
		"diplomatic_standings": {}, # guest_faction_id (String) -> int standing (-1000..+1000)
		"banquet_history": [],      # Array[Dictionary]
		"total_dishes_cooked": 0,
		"total_casks_brewed": 0,
		"total_bottles_cellared": 0,
		"total_meals_eaten": 0,
		"total_banquets_hosted": 0,
		"command_seq": 0,
	}


func join_slot(
	player_slot: int,
	person_id: int = 0,
	display_name: String = "",
	start_coin_cp: int = 200,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if not slots.has(player_slot):
		var nm := display_name if display_name != "" else ("Cook_%d" % player_slot)
		slots[player_slot] = _new_slot_state(player_slot, person_id, nm, culture_id, start_coin_cp)
	if notice_feed != null and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot}


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and slots.has(player_slot)


func get_slot_state(player_slot: int) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_standing(player_slot: int, guest_faction_id: String) -> int:
	if not has_slot(player_slot):
		return 0
	var st: Dictionary = slots[player_slot]
	return int((st["diplomatic_standings"] as Dictionary).get(guest_faction_id, 0))


func stock_pantry(player_slot: int, items: Dictionary) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "slot_not_joined"}
	var st: Dictionary = slots[player_slot]
	var pantry: Dictionary = st["pantry"]
	var added := 0
	for k: String in _sorted_str_keys(items):
		var qty := int(items[k])
		if qty > 0:
			pantry[k] = int(pantry.get(k, 0)) + qty
			added += qty
	return {"ok": true, "added": added, "pantry": pantry.duplicate(true)}


## Bridges real harvested crops & caught fish directly from `FarmingFishingSim` into the slot's culinary pantry.
func import_from_farming_fishing(player_slot: int, ff_sim: FarmingFishingSim) -> Dictionary:
	if not has_slot(player_slot) or ff_sim == null:
		return {"ok": false, "error": "invalid_args"}
	var fst := ff_sim.state_of(player_slot)
	var added: Dictionary = {}
	var hpan: Dictionary = fst.get("harvest_pantry", {}) if fst.get("harvest_pantry") is Dictionary else {}
	for crop_k: String in _sorted_str_keys(hpan):
		var qty := int(hpan[crop_k])
		if qty > 0:
			added[crop_k] = int(added.get(crop_k, 0)) + qty
	var creel: Array = fst.get("fish_creel", []) if fst.get("fish_creel") is Array else []
	for f_v in creel:
		if f_v is Dictionary and not bool((f_v as Dictionary).get("spoiled", false)):
			var fid := String((f_v as Dictionary).get("fish_id", "brook_trout"))
			added[fid] = int(added.get(fid, 0)) + 1
	stock_pantry(player_slot, added)
	return {"ok": true, "imported": added}


## Bridges real hunted meats & trout directly from `FaunaEcologySim` (via `ItemLedger` commodities or harvest totals).
func import_from_fauna_sim(player_slot: int, fauna_sim: FaunaEcologySim, ledger: ItemLedger = null) -> Dictionary:
	if not has_slot(player_slot) or fauna_sim == null:
		return {"ok": false, "error": "invalid_args"}
	var added: Dictionary = {}
	if ledger != null and ledger.is_slot_active(player_slot):
		var ldst: Dictionary = ledger.slot_state(player_slot)
		var comms: Dictionary = ldst.get("commodities", {})
		for ck: String in _sorted_str_keys(comms):
			var c: Dictionary = comms[ck]
			var cid := String(c.get("id", ""))
			var cnt := int(c.get("count", 0))
			if cnt <= 0:
				continue
			if cid == "meat.game":
				added["venison"] = int(added.get("venison", 0)) + cnt
				added["boar_haunch"] = int(added.get("boar_haunch", 0)) + maxi(1, cnt / 2)
			elif cid == "meat.domestic":
				added["mutton"] = int(added.get("mutton", 0)) + cnt
			elif cid == "meat.fowl":
				added["marsh_fowl"] = int(added.get("marsh_fowl", 0)) + cnt
			elif cid == "fish.lean":
				added["river_trout"] = int(added.get("river_trout", 0)) + cnt
				added["brook_trout"] = int(added.get("brook_trout", 0)) + cnt
	var fst := fauna_sim.get_slot_state(player_slot)
	if added.is_empty() and int(fst.get("total_meat_harvested", 0)) > 0:
		var tm := int(fst["total_meat_harvested"])
		added["venison"] = tm
		added["boar_haunch"] = maxi(1, tm / 2)
	stock_pantry(player_slot, added)
	return {"ok": true, "imported": added}


## Bridges real foraged/dried herbs, fungi & spices directly from `HerbalismSim` into the slot's culinary pantry.
func import_from_herbalism_sim(player_slot: int, herb_sim: HerbalismSim) -> Dictionary:
	if not has_slot(player_slot) or herb_sim == null:
		return {"ok": false, "error": "invalid_args"}
	var hst := herb_sim.get_slot_state(player_slot)
	var added: Dictionary = {}
	for bag_k: String in ["fresh_herbs", "dried_herbs"]:
		var bag: Variant = hst.get(bag_k, {})
		if bag is Dictionary:
			for sp: String in _sorted_str_keys(bag as Dictionary):
				var entry: Variant = (bag as Dictionary)[sp]
				var qty := int((entry as Dictionary).get("qty", 0)) if (entry is Dictionary) else int(entry)
				if qty > 0:
					added[sp] = int(added.get(sp, 0)) + qty
	stock_pantry(player_slot, added)
	return {"ok": true, "imported": added}


# ==============================================================================
# CHRONICLE TIME ADVANCEMENT & CASK FERMENTATION / VINTAGE AGING
# ==============================================================================

func advance_days(days: int) -> Dictionary:
	if days <= 0:
		return {"ok": false, "error": "days_must_be_positive"}
	return tick_to(current_tick + days * TICKS_PER_DAY)


func tick_to(target_tick: int) -> Dictionary:
	if target_tick < current_tick:
		return {"ok": false, "error": "cannot_rewind_tick"}
	var delta_ticks := target_tick - current_tick
	var prev_day := current_day
	current_tick = target_tick
	current_day = current_tick / TICKS_PER_DAY
	var delta_days := current_day - prev_day
	var delta_hours := delta_ticks / TICKS_PER_HOUR

	var stage_transitions: Array[Dictionary] = []
	var soured_casks: Array[int] = []

	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		# 1. Age every unbottled cask in the cellar
		var casks: Dictionary = st["casks"]
		for cid: int in _sorted_int_keys(casks):
			var cask: Dictionary = casks[cid]
			if bool(cask["bottled"]):
				continue
			if delta_days > 0:
				var prev_stage := String(cask["stage"])
				cask["aged_days"] = int(cask["aged_days"]) + delta_days
				if not bool(cask["sealed"]):
					cask["unsealed_days"] = int(cask["unsealed_days"]) + delta_days
				_recompute_cask_vintage(cask)
				var new_stage := String(cask["stage"])
				if new_stage != prev_stage:
					stage_transitions.append({
						"player_slot": sl,
						"cask_id": cid,
						"from_stage": prev_stage,
						"to_stage": new_stage,
						"aged_days": int(cask["aged_days"]),
						"value_cp": int(cask["current_value_cp"]),
					})
					if new_stage == "vinegar":
						soured_casks.append(cid)

		# 2. Decay active meal/drink buff timers cleanly in integer hours
		if delta_hours > 0:
			var next_buffs: Array = []
			for b_v in (st["active_buffs"] as Array):
				var b: Dictionary = b_v
				var rem := int(b["remaining_hours"]) - delta_hours
				if rem > 0:
					b["remaining_hours"] = rem
					next_buffs.append(b)
			st["active_buffs"] = next_buffs

	return {
		"ok": true,
		"current_tick": current_tick,
		"current_day": current_day,
		"delta_days": delta_days,
		"stage_transitions": stage_transitions,
		"soured_casks": soured_casks,
	}


static func _recompute_cask_vintage(cask: Dictionary) -> void:
	var base_q := int(cask["base_quality_bps"])
	var base_v := int(cask["base_value_cp"])
	var aged := int(cask["aged_days"])
	var unsealed := int(cask["unsealed_days"])
	var stage := "new"

	if (not bool(cask["sealed"])) and unsealed >= CASK_UNSEALED_SOUR_DAYS:
		stage = "vinegar"
		cask["spoiled"] = true
		cask["sour_reason"] = "unsealed_oxidation"
	elif bool(cask["spoiled"]):
		stage = "vinegar"
	elif aged >= CASK_RESERVE_DAYS:
		stage = "reserve"
	elif aged >= CASK_VINTAGE_DAYS:
		stage = "vintage"
	elif aged >= CASK_SEASONED_DAYS:
		stage = "seasoned"
	else:
		stage = "new"

	var sp: Dictionary = VINTAGE_STAGE_PARAMS[stage]
	cask["stage"] = stage
	cask["stage_label"] = String(sp["label"])
	cask["quality_bps"] = clampi((base_q * int(sp["quality_mult_bps"])) / BPS_SCALE, 500, BPS_SCALE)
	cask["current_value_cp"] = maxi(1, (base_v * int(sp["value_mult_bps"])) / BPS_SCALE)


## Explicitly unseals a cask (or allows testing souring negative control).
func unseal_cask(player_slot: int, cask_id: int) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "slot_not_joined"}
	var casks: Dictionary = (slots[player_slot] as Dictionary)["casks"]
	if not casks.has(cask_id):
		return {"ok": false, "error": "cask_not_found_in_slot"}
	var cask: Dictionary = casks[cask_id]
	if bool(cask["bottled"]):
		return {"ok": false, "error": "cask_already_bottled"}
	cask["sealed"] = false
	return {"ok": true, "cask_id": cask_id, "sealed": false}


## Marks an owned dish spoiled (for deterministic food-sickness & banquet-scandal negative controls).
func spoil_dish(player_slot: int, dish_id: int) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "slot_not_joined"}
	var dishes: Dictionary = (slots[player_slot] as Dictionary)["dishes"]
	if not dishes.has(dish_id):
		return {"ok": false, "error": "dish_not_found_in_slot"}
	var dish: Dictionary = dishes[dish_id]
	dish["spoiled"] = true
	dish["quality_bps"] = mini(int(dish["quality_bps"]), 1200)
	dish["value_cp"] = 0
	return {"ok": true, "dish_id": dish_id, "spoiled": true}


# ==============================================================================
# AUTHORITATIVE SLOT-SCOPED COMMAND DISPATCH (5 CommandOps)
# ==============================================================================

func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null,
	needs_sim: FullNeedsDiseaseSim = null
) -> Dictionary:
	ensure_commands_registered()
	if not has_slot(player_slot):
		return {"ok": false, "error": "slot_not_joined"}
	var arg_err := CommandOps.check_args(op, args)
	if arg_err != "":
		return {"ok": false, "error": arg_err}

	match op:
		&"culinary_cook_dish":
			return _cmd_cook_dish(player_slot, args, ledger)
		&"culinary_brew_cask":
			return _cmd_brew_cask(player_slot, args)
		&"culinary_bottle_vintage":
			return _cmd_bottle_vintage(player_slot, args, ledger)
		&"culinary_eat_meal":
			return _cmd_eat_meal(player_slot, args, needs_sim)
		&"culinary_host_banquet":
			return _cmd_host_banquet(player_slot, args)
		_:
			return {"ok": false, "error": "unknown_culinary_op:%s" % String(op)}


func _check_and_consume_pantry(pantry: Dictionary, req: Dictionary) -> Dictionary:
	var missing: Dictionary = {}
	for ik: String in _sorted_str_keys(req):
		var need := int(req[ik])
		var have := int(pantry.get(ik, 0))
		if have < need:
			missing[ik] = need - have
	if not missing.is_empty():
		return {"ok": false, "missing": missing}
	for ik: String in _sorted_str_keys(req):
		var rem := int(pantry[ik]) - int(req[ik])
		if rem <= 0:
			pantry.erase(ik)
		else:
			pantry[ik] = rem
	return {"ok": true, "missing": {}}


func _cmd_cook_dish(player_slot: int, args: Dictionary, ledger: ItemLedger) -> Dictionary:
	var cid := String(args.get("culture_id", "")).strip_edges().to_lower()
	if not culture_registry.has(cid):
		return {"ok": false, "error": "unknown_culture:%s" % cid}
	var trad: Dictionary = culture_registry[cid]
	var st: Dictionary = slots[player_slot]
	var pantry: Dictionary = st["pantry"]
	var req: Dictionary = trad["dish_pantry_req"]

	var pchk := _check_and_consume_pantry(pantry, req)
	if not bool(pchk["ok"]):
		return {"ok": false, "error": "missing_ingredients", "missing": pchk["missing"]}

	var dish_seq := next_dish_seq
	next_dish_seq += 1
	var dish_id := _alloc_record_id("dish:%d:%s" % [player_slot, cid], dish_seq)

	var skill := int(st["cooking_skill"])
	var force_spoiled := bool(args.get("spoiled", false))
	var spice_bonus := clampi(int(args.get("spice_bonus_bps", 0)), 0, 1500)
	var eid := RealmRng.hash_string("cook:%d:%s:%d" % [player_slot, cid, dish_seq])
	var var_bps := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_CRF_VARIANCE, dish_seq, 1, -250, 350)
	var home_culture_bonus := 450 if String(st["culture_id"]) == cid else 0
	var quality_bps := 1200 if force_spoiled else clampi(5800 + skill * 32 + home_culture_bonus + spice_bonus + var_bps, 2500, BPS_SCALE)
	var value_cp := 0 if force_spoiled else maxi(1, (int(trad["dish_value_cp"]) * (6500 + quality_bps / 2)) / BPS_SCALE)

	# Mint real canonical cooked ItemModel into ItemLedger when provided!
	var ledger_item_id := 0
	if ledger != null and ledger.is_slot_active(player_slot):
		var cook_inputs: Array = []
		for ci: Dictionary in (trad["dish_craft_inputs"] as Array):
			var row := ci.duplicate(true)
			row["freshness"] = 0.10 if force_spoiled else 1.0
			cook_inputs.append(row)
		var lres := ledger.submit_command(player_slot, "cook_dish", {
			"template": String(trad["dish_template"]),
			"method": String(trad["dish_method"]),
			"station": String(trad["dish_station"]),
			"eater_culture": cid,
			"skill": float(skill),
			"inputs": cook_inputs,
		})
		if bool(lres.get("ok", false)):
			ledger_item_id = int(lres["item_id"])
			var it: ItemModel = ledger.get_item(player_slot, ledger_item_id)
			if it != null:
				it.display_name = ("Spoiled " if force_spoiled else "") + String(trad["dish_name"])

	var dish := {
		"dish_id": dish_id,
		"ledger_item_id": ledger_item_id,
		"player_slot": player_slot,
		"culture_id": cid,
		"culture_name": String(trad["display_name"]),
		"dish_key": String(trad["dish_key"]),
		"dish_name": String(trad["dish_name"]),
		"dish_template": String(trad["dish_template"]),
		"dish_tags": (trad["dish_tags"] as Array).duplicate(),
		"cooked_day": current_day,
		"cooked_tick": current_tick,
		"quality_bps": quality_bps,
		"value_cp": value_cp,
		"nutrition_pts": int(trad["nutrition_pts"]),
		"warmth_pts": int(trad["warmth_pts"]),
		"stamina_bonus_bps": (int(trad["stamina_bonus_bps"]) * (7000 + quality_bps / 3)) / BPS_SCALE,
		"morale_bonus_bps": (int(trad["morale_bonus_bps"]) * (7000 + quality_bps / 3)) / BPS_SCALE,
		"cold_resist_bps": (int(trad["cold_resist_bps"]) * (7000 + quality_bps / 3)) / BPS_SCALE,
		"buff_hours": int(trad["buff_hours"]),
		"servings_remaining": int(trad["servings_per_cook"]),
		"spoiled": force_spoiled,
	}
	(st["dishes"] as Dictionary)[dish_id] = dish
	st["total_dishes_cooked"] = int(st["total_dishes_cooked"]) + 1
	st["cooking_xp"] = int(st["cooking_xp"]) + 20
	st["cooking_skill"] = mini(100, 50 + int(st["cooking_xp"]) / 40)
	st["command_seq"] = int(st["command_seq"]) + 1

	command_history.append({
		"op": "culinary_cook_dish",
		"player_slot": player_slot,
		"culture_id": cid,
		"dish_id": dish_id,
		"ledger_item_id": ledger_item_id,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"dish_id": dish_id,
		"ledger_item_id": ledger_item_id,
		"dish": dish.duplicate(true),
	}


func _cmd_brew_cask(player_slot: int, args: Dictionary) -> Dictionary:
	var cid := String(args.get("culture_id", "")).strip_edges().to_lower()
	if not culture_registry.has(cid):
		return {"ok": false, "error": "unknown_culture:%s" % cid}
	var trad: Dictionary = culture_registry[cid]
	var st: Dictionary = slots[player_slot]
	var pantry: Dictionary = st["pantry"]
	var req: Dictionary = trad["brew_pantry_req"]

	var pchk := _check_and_consume_pantry(pantry, req)
	if not bool(pchk["ok"]):
		return {"ok": false, "error": "missing_ingredients", "missing": pchk["missing"]}

	var cask_seq := next_cask_seq
	next_cask_seq += 1
	var cask_id := _alloc_record_id("cask:%d:%s" % [player_slot, cid], cask_seq)
	var sealed := bool(args.get("sealed", true))
	var skill := int(st["brewing_skill"])
	var eid := RealmRng.hash_string("brew:%d:%s:%d" % [player_slot, cid, cask_seq])
	var var_bps := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_CRF_VARIANCE, cask_seq, 2, -200, 300)
	var base_q := clampi(4400 + skill * 20 + var_bps, 2500, 6200)

	var cask := {
		"cask_id": cask_id,
		"player_slot": player_slot,
		"culture_id": cid,
		"culture_name": String(trad["display_name"]),
		"brew_key": String(trad["brew_key"]),
		"brew_name": String(trad["brew_name"]),
		"brew_template": String(trad["brew_template"]),
		"start_day": current_day,
		"start_tick": current_tick,
		"aged_days": 0,
		"unsealed_days": 0,
		"sealed": sealed,
		"spoiled": false,
		"sour_reason": "",
		"stage": "new",
		"stage_label": "New Draught",
		"base_quality_bps": base_q,
		"quality_bps": base_q,
		"base_value_cp": int(trad["cask_base_value_cp"]),
		"current_value_cp": int(trad["cask_base_value_cp"]),
		"bottles_per_cask": int(trad["bottles_per_cask"]),
		"bottled": false,
		"is_alcoholic": bool(trad["is_alcoholic"]),
	}
	_recompute_cask_vintage(cask)

	(st["casks"] as Dictionary)[cask_id] = cask
	st["total_casks_brewed"] = int(st["total_casks_brewed"]) + 1
	st["brewing_xp"] = int(st["brewing_xp"]) + 25
	st["brewing_skill"] = mini(100, 50 + int(st["brewing_xp"]) / 50)
	st["command_seq"] = int(st["command_seq"]) + 1

	command_history.append({
		"op": "culinary_brew_cask",
		"player_slot": player_slot,
		"culture_id": cid,
		"cask_id": cask_id,
		"sealed": sealed,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"cask_id": cask_id,
		"cask": cask.duplicate(true),
	}


func _cmd_bottle_vintage(player_slot: int, args: Dictionary, ledger: ItemLedger) -> Dictionary:
	var cask_id := int(args.get("cask_id", 0))
	var st: Dictionary = slots[player_slot]
	var casks: Dictionary = st["casks"]
	if not casks.has(cask_id):
		return {"ok": false, "error": "cask_not_found_in_slot"}
	var cask: Dictionary = casks[cask_id]
	if bool(cask["bottled"]):
		return {"ok": false, "error": "cask_already_bottled"}

	_recompute_cask_vintage(cask)
	cask["bottled"] = true

	var bseq := next_bottle_seq
	next_bottle_seq += 1
	var bottle_id := _alloc_record_id("bottle:%d:%d" % [player_slot, cask_id], bseq)
	var cid := String(cask["culture_id"])
	var trad: Dictionary = culture_registry[cid]
	var stage := String(cask["stage"])
	var is_spoiled := bool(cask["spoiled"]) or stage == "vinegar"
	var qty := int(cask["bottles_per_cask"])
	var unit_val := maxi(1, int(cask["current_value_cp"]) / maxi(1, qty))
	var label := ("%s %s (%dd)" % [String(cask["stage_label"]), String(cask["brew_name"]), int(cask["aged_days"])]) if not is_spoiled else ("Soured %s Vinegar" % String(cask["brew_name"]))

	# Mint real vintage drink ItemModel into ItemLedger when provided!
	var ledger_item_id := 0
	if ledger != null and ledger.is_slot_active(player_slot):
		var brew_inputs: Array = []
		for bi: Dictionary in (trad["brew_craft_inputs"] as Array):
			var row := bi.duplicate(true)
			row["freshness"] = 0.08 if is_spoiled else 1.0
			brew_inputs.append(row)
		var lres := ledger.submit_command(player_slot, "cook_dish", {
			"template": String(trad["brew_template"]),
			"method": String(trad["brew_method"]),
			"station": String(trad["brew_station"]),
			"eater_culture": cid,
			"skill": float(int(st["brewing_skill"])),
			"inputs": brew_inputs,
		})
		if bool(lres.get("ok", false)):
			ledger_item_id = int(lres["item_id"])
			var it: ItemModel = ledger.get_item(player_slot, ledger_item_id)
			if it != null:
				it.display_name = label

	var bottle := {
		"bottle_id": bottle_id,
		"cask_id": cask_id,
		"ledger_item_id": ledger_item_id,
		"player_slot": player_slot,
		"culture_id": cid,
		"culture_name": String(cask["culture_name"]),
		"brew_key": String(cask["brew_key"]),
		"brew_name": String(cask["brew_name"]),
		"label": label,
		"stage": stage,
		"stage_label": String(cask["stage_label"]),
		"aged_days": int(cask["aged_days"]),
		"quality_bps": int(cask["quality_bps"]),
		"unit_value_cp": unit_val,
		"total_value_cp": int(cask["current_value_cp"]),
		"hydration_pts": int(trad["hydration_pts"]),
		"warmth_pts": int(trad["brew_warmth_pts"]),
		"morale_bonus_bps": 0 if is_spoiled else (int(trad["brew_morale_bps"]) * int((VINTAGE_STAGE_PARAMS[stage] as Dictionary)["quality_mult_bps"])) / BPS_SCALE,
		"cold_resist_bps": 0 if is_spoiled else (int(trad["brew_cold_resist_bps"]) * int((VINTAGE_STAGE_PARAMS[stage] as Dictionary)["quality_mult_bps"])) / BPS_SCALE,
		"servings_remaining": qty,
		"spoiled": is_spoiled,
		"bottled_day": current_day,
	}
	(st["bottles"] as Dictionary)[bottle_id] = bottle
	st["total_bottles_cellared"] = int(st["total_bottles_cellared"]) + qty
	st["command_seq"] = int(st["command_seq"]) + 1

	command_history.append({
		"op": "culinary_bottle_vintage",
		"player_slot": player_slot,
		"cask_id": cask_id,
		"bottle_id": bottle_id,
		"stage": stage,
		"aged_days": int(cask["aged_days"]),
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"cask_id": cask_id,
		"bottle_id": bottle_id,
		"ledger_item_id": ledger_item_id,
		"bottle": bottle.duplicate(true),
	}


func _cmd_eat_meal(player_slot: int, args: Dictionary, needs_sim: FullNeedsDiseaseSim) -> Dictionary:
	var dish_id := int(args.get("dish_id", 0))
	var bottle_id := int(args.get("bottle_id", 0))
	var settlement_id := int(args.get("settlement_id", 1001))
	var st: Dictionary = slots[player_slot]
	var dishes: Dictionary = st["dishes"]
	if not dishes.has(dish_id):
		return {"ok": false, "error": "dish_not_found_in_slot"}
	var dish: Dictionary = dishes[dish_id]
	if int(dish["servings_remaining"]) <= 0:
		return {"ok": false, "error": "dish_consumed"}

	var bottle: Dictionary = {}
	if bottle_id > 0:
		var bottles: Dictionary = st["bottles"]
		if not bottles.has(bottle_id):
			return {"ok": false, "error": "bottle_not_found_in_slot"}
		bottle = bottles[bottle_id]
		if int(bottle["servings_remaining"]) <= 0:
			return {"ok": false, "error": "bottle_empty"}

	dish["servings_remaining"] = int(dish["servings_remaining"]) - 1
	if not bottle.is_empty():
		bottle["servings_remaining"] = int(bottle["servings_remaining"]) - 1

	var spoiled := bool(dish["spoiled"]) or (not bottle.is_empty() and bool(bottle["spoiled"]))
	var nut_pts := int(dish["nutrition_pts"])
	var hyd_pts := int(bottle.get("hydration_pts", 12))
	var warm_pts := int(dish["warmth_pts"]) + (int(bottle.get("warmth_pts", 0)) if not spoiled else 0)
	var stam_bps := 0 if spoiled else int(dish["stamina_bonus_bps"])
	var morale_bps := -1500 if spoiled else (int(dish["morale_bonus_bps"]) + int(bottle.get("morale_bonus_bps", 0)))
	var cold_res_bps := 0 if spoiled else (int(dish["cold_resist_bps"]) + int(bottle.get("cold_resist_bps", 0)))
	var buff_hrs := int(dish["buff_hours"])

	var buff_rec := {
		"dish_id": dish_id,
		"culture_id": String(dish["culture_id"]),
		"label": String(dish["dish_name"]),
		"stamina_bonus_bps": stam_bps,
		"morale_bonus_bps": morale_bps,
		"cold_resist_bps": cold_res_bps,
		"warmth_bonus_bps": 0 if spoiled else mini(4500, warm_pts * 90),
		"remaining_hours": buff_hrs if not spoiled else 4,
		"spoiled": spoiled,
	}
	if not spoiled:
		(st["active_buffs"] as Array).append(buff_rec)

	# Directly update live FullNeedsDiseaseSim (hunger, thirst, warmth & cooked_buffs)!
	var needs_res: Dictionary = {}
	if needs_sim != null:
		needs_sim.register_slot(player_slot)
		var fns_before := needs_sim.state_of(player_slot)
		var cooked_buff := {} if spoiled else {
			"id": String(dish["dish_key"]),
			"label": String(dish["dish_name"]),
			"stamina_bonus": clampf(float(stam_bps) / float(BPS_SCALE), 0.0, 0.45),
			"warmth_bonus": clampf(float(cold_res_bps) / float(BPS_SCALE), 0.0, 0.50),
			"remaining_hours": float(buff_hrs),
		}
		var em := needs_sim.eat_meal(
			player_slot,
			float(nut_pts) * (0.25 if spoiled else 1.0),
			spoiled,
			cooked_buff,
			current_tick,
			settlement_id
		)
		var dw := needs_sim.drink_water(
			player_slot,
			float(hyd_pts) * (0.20 if spoiled else 1.0),
			not spoiled,
			current_tick,
			settlement_id
		)
		# Restore warmth cleanly on NeedsSim + FullNeedsDiseaseSim for warm fresh dishes!
		if not spoiled and warm_pts > 0:
			var ns_st := needs_sim.needs_sim.ensure_slot(player_slot)
			var fns_st := needs_sim.ensure_slot(player_slot)
			var new_cold := clampf(float(ns_st["cold"]) - float(warm_pts), 0.0, 100.0)
			ns_st["cold"] = new_cold
			fns_st["cold"] = new_cold
			fns_st["warmth"] = clampf(100.0 - new_cold, 0.0, 100.0)
		# Zero-dt tick recalculates stamina_regen_mult immediately with the new cooked buff!
		needs_sim.tick_hours(player_slot, 0.0, {"tick": current_tick, "settlement_id": settlement_id})
		var fns_after := needs_sim.state_of(player_slot)
		needs_res = {
			"hunger_before": float(fns_before["hunger"]),
			"hunger_after": float(fns_after["hunger"]),
			"thirst_before": float(fns_before["thirst"]),
			"thirst_after": float(fns_after["thirst"]),
			"warmth_before": float(fns_before["warmth"]),
			"warmth_after": float(fns_after["warmth"]),
			"stamina_mult_before": float(fns_before["stamina_regen_mult"]),
			"stamina_mult_after": float(fns_after["stamina_regen_mult"]),
			"cooked_buffs_count": (fns_after["cooked_buffs"] as Array).size(),
			"food_sickness": bool(em.get("food_sickness", false)) or bool(dw.get("water_sickness", false)),
			"active_diseases": (fns_after["diseases"] as Dictionary).keys(),
		}

	st["total_meals_eaten"] = int(st["total_meals_eaten"]) + 1
	st["command_seq"] = int(st["command_seq"]) + 1
	command_history.append({
		"op": "culinary_eat_meal",
		"player_slot": player_slot,
		"dish_id": dish_id,
		"bottle_id": bottle_id,
		"spoiled": spoiled,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"dish_id": dish_id,
		"bottle_id": bottle_id,
		"spoiled": spoiled,
		"buff": buff_rec,
		"needs": needs_res,
	}


static func _dish_violates_taboo(dish_tags: Array, taboos: Array) -> bool:
	for tb_v in taboos:
		var tb := String(tb_v)
		var is_prefix := tb.ends_with(".*")
		var pref := tb.substr(0, tb.length() - 1) if is_prefix else tb
		for tag_v in dish_tags:
			var tag := String(tag_v)
			if is_prefix and tag.begins_with(pref):
				return true
			if not is_prefix and tag == tb:
				return true
	return false


func _cmd_host_banquet(player_slot: int, args: Dictionary) -> Dictionary:
	var faction_id := String(args.get("guest_faction_id", "")).strip_edges()
	var guest_culture := String(args.get("guest_culture_id", "")).strip_edges().to_lower()
	var dish_id := int(args.get("dish_id", 0))
	var bottle_id := int(args.get("bottle_id", 0))
	var settlement_id := int(args.get("settlement_id", 1001))
	var guest_count := clampi(int(args.get("guest_count", 12)), 2, 120)

	if faction_id == "":
		return {"ok": false, "error": "empty_guest_faction_id"}
	if not culture_registry.has(guest_culture):
		return {"ok": false, "error": "unknown_guest_culture:%s" % guest_culture}

	var st: Dictionary = slots[player_slot]
	var dishes: Dictionary = st["dishes"]
	if not dishes.has(dish_id):
		return {"ok": false, "error": "dish_not_found_in_slot"}
	var dish: Dictionary = dishes[dish_id]
	if int(dish["servings_remaining"]) <= 0:
		return {"ok": false, "error": "dish_consumed"}

	var bottle: Dictionary = {}
	if bottle_id > 0:
		var bottles: Dictionary = st["bottles"]
		if not bottles.has(bottle_id):
			return {"ok": false, "error": "bottle_not_found_in_slot"}
		bottle = bottles[bottle_id]
		if int(bottle["servings_remaining"]) <= 0:
			return {"ok": false, "error": "bottle_empty"}

	# Consume banquet dish & optional bottle serving
	dish["servings_remaining"] = int(dish["servings_remaining"]) - 1
	if not bottle.is_empty():
		bottle["servings_remaining"] = int(bottle["servings_remaining"]) - 1

	var g_trad: Dictionary = culture_registry[guest_culture]
	var faction_name := String(args.get("guest_faction_name", "%s Envoys" % String(g_trad["display_name"])))
	var dish_culture := String(dish["culture_id"])
	var dish_spoiled := bool(dish["spoiled"])
	var bottle_spoiled := (not bottle.is_empty()) and bool(bottle["spoiled"])
	var is_taboo := _dish_violates_taboo(dish["dish_tags"] as Array, g_trad["taboo"] as Array)
	var is_insulting := (dish_culture == "goblin_warren" and guest_culture != "goblin_warren")
	var is_culture_match := (dish_culture == guest_culture)
	var is_brew_match := (not bottle.is_empty()) and (not bottle_spoiled) and (String(bottle["culture_id"]) == guest_culture)

	var standing_delta := 0
	var outcome := "cordial_feast"
	var notice_kind := "event.Feast"
	var notice_text := ""

	if dish_spoiled or bottle_spoiled:
		outcome = "scandal_spoiled"
		standing_delta = -240 - (80 if bottle_spoiled else 0)
		notice_kind = "event.FeastSickness"
		notice_text = "%s served spoiled fare at the banquet for %s (%s) — guests fell ill and diplomatic standing plunged (%d)!" % [
			String(st["name"]), faction_name, String(dish["dish_name"]), standing_delta]
	elif is_taboo or is_insulting:
		outcome = "insult_taboo"
		standing_delta = -180
		notice_kind = "event.FeastSickness"
		notice_text = "%s insulted %s by serving %s against %s custom — envoys walked out (%d standing)!" % [
			String(st["name"]), faction_name, String(dish["dish_name"]), String(g_trad["display_name"]), standing_delta]
	elif is_culture_match:
		outcome = "triumph_cultural_feast"
		var q_bonus := clampi((int(dish["quality_bps"]) - 5000) / 100, 0, 50)
		var hosp_bonus := int(g_trad["hospitality_bps"]) / 250
		var brew_bonus := 0
		if not bottle.is_empty():
			var sp: Dictionary = VINTAGE_STAGE_PARAMS.get(String(bottle["stage"]), VINTAGE_STAGE_PARAMS["new"])
			brew_bonus = int(sp["banquet_bonus"]) + (35 if is_brew_match else 0)
		standing_delta = clampi(180 + q_bonus + hosp_bonus + brew_bonus, 150, 400)
		notice_kind = "event.Feast"
		var drink_note := (" paired with %s" % String(bottle["label"])) if not bottle.is_empty() else ""
		notice_text = "%s hosted a grand %s for %s serving %s%s — envoys hailed the hospitality (+%d standing)!" % [
			String(st["name"]), String(g_trad["feast_name"]), faction_name, String(dish["dish_name"]), drink_note, standing_delta]
	else:
		outcome = "cordial_feast"
		var brew_bonus := 0
		if not bottle.is_empty():
			var sp: Dictionary = VINTAGE_STAGE_PARAMS.get(String(bottle["stage"]), VINTAGE_STAGE_PARAMS["new"])
			brew_bonus = maxi(0, int(sp["banquet_bonus"]) / 2)
		standing_delta = clampi(55 + brew_bonus, 30, 140)
		notice_kind = "event.Feast"
		notice_text = "%s hosted a cordial banquet for %s serving %s (+%d standing)." % [
			String(st["name"]), faction_name, String(dish["dish_name"]), standing_delta]

	var standings: Dictionary = st["diplomatic_standings"]
	var prev_standing := int(standings.get(faction_id, 0))
	var new_standing := clampi(prev_standing + standing_delta, -1000, 1000)
	standings[faction_id] = new_standing

	var bq_seq := next_banquet_seq
	next_banquet_seq += 1
	var banquet_id := _alloc_record_id("banquet:%d:%s" % [player_slot, faction_id], bq_seq)

	var banquet_rec := {
		"banquet_id": banquet_id,
		"player_slot": player_slot,
		"host_name": String(st["name"]),
		"settlement_id": settlement_id,
		"guest_faction_id": faction_id,
		"guest_faction_name": faction_name,
		"guest_culture_id": guest_culture,
		"guest_count": guest_count,
		"dish_id": dish_id,
		"dish_name": String(dish["dish_name"]),
		"dish_culture_id": dish_culture,
		"bottle_id": bottle_id,
		"bottle_label": String(bottle.get("label", "")),
		"culture_match": is_culture_match,
		"brew_match": is_brew_match,
		"outcome": outcome,
		"standing_before": prev_standing,
		"standing_delta": standing_delta,
		"standing_after": new_standing,
		"notice_kind": notice_kind,
		"notice_text": notice_text,
		"day": current_day,
		"tick": current_tick,
	}
	(st["banquet_history"] as Array).append(banquet_rec)
	banquet_log.append(banquet_rec.duplicate(true))
	if banquet_log.size() > 128:
		banquet_log.pop_front()
	st["total_banquets_hosted"] = int(st["total_banquets_hosted"]) + 1
	st["command_seq"] = int(st["command_seq"]) + 1

	_surface_notice_slot(player_slot, notice_kind, settlement_id, 0.85 if standing_delta > 0 else 0.92, notice_text, true)
	if standing_delta > 0:
		# Also proclaim positive diplomatic feast on the town notice board & arrival digest!
		_surface_notice_slot(player_slot, "event.Peace", settlement_id, 0.86, notice_text, true)
	else:
		# Also emit immediate toast on spoiled/taboo banquet scandal!
		_surface_notice_slot(player_slot, "event.Brawl", settlement_id, 0.90, notice_text, true)

	command_history.append({
		"op": "culinary_host_banquet",
		"player_slot": player_slot,
		"banquet_id": banquet_id,
		"guest_faction_id": faction_id,
		"outcome": outcome,
		"standing_delta": standing_delta,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"banquet_id": banquet_id,
		"banquet": banquet_rec,
	}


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
	var eid := _alloc_record_id("cul_notice:%d:%d" % [player_slot, settlement_id], next_event_seq)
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


# ==============================================================================
# DETERMINISTIC HASHING & LOSSLESS $i64 FORMAT-3 .RLMSAV PERSISTENCE
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var slots_out := {}
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		var dishes_out := {}
		for did: int in _sorted_int_keys(st["dishes"] as Dictionary):
			dishes_out[str(did)] = ((st["dishes"] as Dictionary)[did] as Dictionary).duplicate(true)
		var casks_out := {}
		for cid: int in _sorted_int_keys(st["casks"] as Dictionary):
			casks_out[str(cid)] = ((st["casks"] as Dictionary)[cid] as Dictionary).duplicate(true)
		var bottles_out := {}
		for bid: int in _sorted_int_keys(st["bottles"] as Dictionary):
			bottles_out[str(bid)] = ((st["bottles"] as Dictionary)[bid] as Dictionary).duplicate(true)
		var copy := st.duplicate(true)
		copy["dishes"] = dishes_out
		copy["casks"] = casks_out
		copy["bottles"] = bottles_out
		slots_out[str(sl)] = copy

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"culinary_epoch_id": culinary_epoch_id,
		"current_tick": current_tick,
		"current_day": current_day,
		"next_dish_seq": next_dish_seq,
		"next_cask_seq": next_cask_seq,
		"next_bottle_seq": next_bottle_seq,
		"next_banquet_seq": next_banquet_seq,
		"next_event_seq": next_event_seq,
		"slots": slots_out,
		"banquet_log": banquet_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Transactional state restore validating format, schema version, SHA-256 checksum & integer fields.
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "culinary_snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_culinary_format"}
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_culinary_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	for ik: String in [
		"world_seed", "culinary_epoch_id", "current_tick", "current_day",
		"next_dish_seq", "next_cask_seq", "next_bottle_seq", "next_banquet_seq", "next_event_seq",
	]:
		var iv: Variant = d.get(ik, null)
		if (iv is bool) or not (iv is int):
			return {"ok": false, "error": "invalid_int_field:%s" % ik}

	world_seed = int(d["world_seed"])
	culinary_epoch_id = int(d["culinary_epoch_id"])
	current_tick = int(d["current_tick"])
	current_day = int(d["current_day"])
	next_dish_seq = int(d["next_dish_seq"])
	next_cask_seq = int(d["next_cask_seq"])
	next_bottle_seq = int(d["next_bottle_seq"])
	next_banquet_seq = int(d["next_banquet_seq"])
	next_event_seq = int(d["next_event_seq"])

	slots.clear()
	var sl_in: Variant = d.get("slots", {})
	if sl_in is Dictionary:
		for sk: String in _sorted_str_keys(sl_in as Dictionary):
			var sld: Dictionary = ((sl_in as Dictionary)[sk] as Dictionary).duplicate(true)
			var dishes_restored := {}
			if sld.get("dishes") is Dictionary:
				for dk: String in _sorted_str_keys(sld["dishes"] as Dictionary):
					var dv: Dictionary = ((sld["dishes"] as Dictionary)[dk] as Dictionary).duplicate(true)
					dishes_restored[int(dv["dish_id"])] = dv
			sld["dishes"] = dishes_restored

			var casks_restored := {}
			if sld.get("casks") is Dictionary:
				for ck: String in _sorted_str_keys(sld["casks"] as Dictionary):
					var cv: Dictionary = ((sld["casks"] as Dictionary)[ck] as Dictionary).duplicate(true)
					casks_restored[int(cv["cask_id"])] = cv
			sld["casks"] = casks_restored

			var bottles_restored := {}
			if sld.get("bottles") is Dictionary:
				for bk: String in _sorted_str_keys(sld["bottles"] as Dictionary):
					var bv: Dictionary = ((sld["bottles"] as Dictionary)[bk] as Dictionary).duplicate(true)
					bottles_restored[int(bv["bottle_id"])] = bv
			sld["bottles"] = bottles_restored

			slots[int(sld["player_slot"])] = sld

	banquet_log.clear()
	if d.get("banquet_log") is Array:
		for r: Variant in (d["banquet_log"] as Array):
			if r is Dictionary:
				banquet_log.append((r as Dictionary).duplicate(true))

	command_history.clear()
	if d.get("command_history") is Array:
		for r: Variant in (d["command_history"] as Array):
			if r is Dictionary:
				command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs `CulinaryBrewingSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3
## `.rlmsav` binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `ECON` mixed chunk, `END_`).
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
		"game_build": "realmgdx-culinary",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "culinary_brewing_state",
	}

	var econ_sections: Array = []
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		if has_slot(s):
			var s_exp: Dictionary = (export_state_dict(false)["slots"] as Dictionary).get(str(s), {})
			econ_sections.append(SaveGame.slot_section(s, s_exp, 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections, 1, SaveGame.F_OPTIONAL))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `CulinaryBrewingSim` (and optional `ItemLedger`) from a Format-3 `.rlmsav`.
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
	if not by_tag.has("ECON"):
		return {"ok": false, "code": "missing_chunk", "error": "missing_ECON_chunk"}
	var econ: Dictionary = by_tag["ECON"]
	var decoded: Dictionary = econ.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "code": "missing_section", "error": "missing_ECON_shared_section_255"}

	var sim := CulinaryBrewingSim.new(1, 0, true)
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
