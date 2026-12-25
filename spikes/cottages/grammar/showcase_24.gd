class_name CottageShowcase
extends RefCounted
## The 24 canonical M3 cottages (docs/COTTAGE_GRAMMAR.md): spans all 6 dwelling types + 4 aliases,
## all 11 cultures (including conquest layering), 18 biomes, rect/L/T footprints + history expansions,
## 1 / 1.5 / 2 storeys, all 4 wealth tiers, all 6 eras, all 5 condition states (+ abandoned),
## and all 4 cardinal facings. Shared by tools/gates.gd and tools/render_sheets.gd.


static func entries() -> Array:
	var lot_std := [0, 0, 224, 224]
	var lot_wide := [0, 0, 256, 224]
	var lot_tight := [0, 0, 176, 176]
	return [
		# 01: Hearthfolk classic meadow cottage (L-plan, expanded, common, south)
		{
			id = "01_hearth_meadow",
			label = "01 Hearthfolk cottage\nmeadow · 1st · new",
			b = {type = "cottage", role = "dwelling", lot = lot_std, storeys = 1, condition = 255, burn = 0,
					flags = [], owner = 101, plan_seed = 100101, facing = "south",
					history = [{year = -120, change = "founded"}, {year = -40, change = "expanded"}],
					style_culture = "hearthfolk"},
			ctx = {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "growth", generation = 0},
		},
		# 02: Hearthfolk chalk downs flint cottage (1.5 loft, wealthy, porch, east)
		{
			id = "02_hearth_chalk_loft",
			label = "02 Hearthfolk loft\nchalk flint · 1.5st · E",
			b = {type = "cottage", role = "dwelling", lot = lot_std, storeys = 2, condition = 255, burn = 0,
					flags = [], owner = 102, plan_seed = 100209, facing = "east",
					history = [{year = -85, change = "founded"}, {year = -20, change = "expanded"}],
					style_culture = "hearthfolk"},
			ctx = {culture = "hearthfolk", biome = "chalk_downs", wealth = 2, era = "growth", generation = 1, storeys_max = 1.5},
		},
		# 03: Hearthfolk market townhouse (2st jettied, boom, noble, slate, west)
		{
			id = "03_hearth_townhouse",
			label = "03 Hearthfolk townhouse\nboom · 2st jetty · W",
			b = {type = "townhouse", role = "dwelling", lot = lot_std, storeys = 2, condition = 255, burn = 0,
					flags = [], owner = 103, plan_seed = 100317, facing = "west",
					history = [{year = -60, change = "founded"}],
					style_culture = "hearthfolk"},
			ctx = {culture = "hearthfolk", biome = "temperate_meadow", wealth = 3, era = "boom", generation = 2},
		},
		# 04: Hearthfolk smithy (smithy alias -> smithy_house, pine_upland shingle, north)
		{
			id = "04_hearth_smithy",
			label = "04 Hearthfolk smithy\npine shingle · 1.5st · N",
			b = {type = "smithy", role = "craft", lot = lot_wide, storeys = 2, condition = 255, burn = 0,
					flags = [], owner = 104, plan_seed = 100423, facing = "north",
					history = [{year = -90, change = "founded"}],
					style_culture = "hearthfolk"},
			ctx = {culture = "hearthfolk", biome = "pine_upland", wealth = 1, era = "growth", generation = 1},
		},
		# 05: Hearthfolk shop_house (trading_post alias, blossom_vale, 2st, south)
		{
			id = "05_hearth_shop",
			label = "05 Hearthfolk shop\nblossom · 2st · shuttered",
			b = {type = "trading_post", role = "commerce", lot = lot_std, storeys = 2, condition = 255, burn = 0,
					flags = [], owner = 105, plan_seed = 100531, facing = "south",
					history = [{year = -50, change = "founded"}],
					style_culture = "hearthfolk"},
			ctx = {culture = "hearthfolk", biome = "blossom_vale", wealth = 1, era = "boom", generation = 1},
		},
		# 06: Fjordfolk longhouse (farmstead alias -> longhouse, taiga logs + turf + finials)
		{
			id = "06_fjord_longhouse",
			label = "06 Fjordfolk longhouse\ntaiga · turf+logs · 1st",
			b = {type = "farmstead", role = "dwelling", lot = lot_wide, storeys = 1, condition = 255, burn = 0,
					flags = [], owner = 106, plan_seed = 200607, facing = "south",
					history = [{year = -200, change = "founded"}],
					style_culture = "fjordfolk"},
			ctx = {culture = "fjordfolk", biome = "taiga", wealth = 1, era = "growth", generation = 0},
		},
		# 07: Fjordfolk birch_hills cottage (turf roof, 1.5st loft, T-plan, east)
		{
			id = "07_fjord_birch",
			label = "07 Fjordfolk cottage\nbirch_hills · turf · 1.5st",
			b = {type = "cottage", role = "dwelling", lot = lot_std, storeys = 2, condition = 255, burn = 0,
					flags = [], owner = 107, plan_seed = 200719, facing = "east",
					history = [{year = -110, change = "founded"}, {year = -30, change = "expanded"}],
					style_culture = "fjordfolk"},
			ctx = {culture = "fjordfolk", biome = "birch_hills", wealth = 1, era = "growth", generation = 0, storeys_max = 1.5},
		},
		# 08: Clanfolk highland_moor croft (drystone, no braces, small windows, poor, founding)
		{
			id = "08_clan_croft",
			label = "08 Clanfolk croft\nmoor · drystone · poor",
			b = {type = "croft", role = "dwelling", lot = lot_tight, storeys = 1, condition = 240, burn = 0,
					flags = [], owner = 108, plan_seed = 300811, facing = "west",
					history = [{year = -240, change = "founded"}],
					style_culture = "clanfolk"},
			ctx = {culture = "clanfolk", biome = "highland_moor", wealth = 0, era = "founding", generation = 0},
		},
		# 09: Clanfolk alpine longhouse (ashlar/drystone, slate hipped roof, noble)
		{
			id = "09_clan_alpine",
			label = "09 Clanfolk longhouse\nalpine · slate · noble",
			b = {type = "longhouse", role = "dwelling", lot = lot_wide, storeys = 1, condition = 255, burn = 0,
					flags = [], owner = 109, plan_seed = 300929, facing = "north",
					history = [{year = -140, change = "founded"}],
					style_culture = "clanfolk"},
			ctx = {culture = "clanfolk", biome = "alpine", wealth = 3, era = "growth", generation = 1},
		},
		# 10: Imperial karst townhouse (ashlar, terracotta tile hipped, 2st, noble)
		{
			id = "10_imperial_town",
			label = "10 Imperial townhouse\nkarst · tile · 2st noble",
			b = {type = "townhouse", role = "dwelling", lot = lot_std, storeys = 2, condition = 255, burn = 0,
					flags = [], owner = 110, plan_seed = 401033, facing = "south",
					history = [{year = -70, change = "founded"}],
					style_culture = "imperial"},
			ctx = {culture = "imperial", biome = "karst", wealth = 3, era = "boom", generation = 2},
		},
		# 11: Imperial conquest-layered shop_house in Hearthfolk meadow (general_store alias)
		{
			id = "11_imperial_conquest",
			label = "11 Imperial in Hearth\nconquest · shop · tile",
			b = {type = "general_store", role = "commerce", lot = lot_std, storeys = 2, condition = 255, burn = 0,
					flags = [], owner = 111, plan_seed = 401147, facing = "east",
					history = [{year = -30, change = "founded"}],
					style_culture = "imperial"},
			ctx = {culture = "hearthfolk", biome = "temperate_meadow", wealth = 2, era = "conquest", generation = 1, biome_adaptation = 0.0},
		},
		# 12: Fenfolk stepped-gable townhouse (fen, brick+slate stepped gable, 2st)
		{
			id = "12_fen_stepped",
			label = "12 Fenfolk townhouse\nfen · stepped · 2st",
			b = {type = "townhouse", role = "dwelling", lot = lot_std, storeys = 2, condition = 255, burn = 0,
					flags = [], owner = 112, plan_seed = 501263, facing = "south",
					history = [{year = -100, change = "founded"}],
					style_culture = "fenfolk"},
			ctx = {culture = "fenfolk", biome = "fen", wealth = 3, era = "growth", generation = 1},
		},
		# 13: Steppe Riders steppe dwelling (felt/daub walls, low hipped roof, smoke hole, west)
		{
			id = "13_steppe_camp",
			label = "13 Steppe Riders home\nsteppe · felt · 1st",
			b = {type = "cottage", role = "dwelling", lot = lot_std, storeys = 1, condition = 255, burn = 0,
					flags = [], owner = 113, plan_seed = 551361, facing = "west",
					history = [{year = -80, change = "founded"}],
					style_culture = "steppe_riders"},
			ctx = {culture = "steppe_riders", biome = "steppe", wealth = 1, era = "growth", generation = 0},
		},
		# 14: Hedgefolk witchwood cottage (steep shingle, 1.5st loft, L-plan)
		{
			id = "14_hedge_witchwood",
			label = "14 Hedgefolk loft\nwitchwood · steep · 1.5st",
			b = {type = "cottage", role = "dwelling", lot = lot_std, storeys = 2, condition = 255, burn = 0,
					flags = [], owner = 114, plan_seed = 601471, facing = "south",
					history = [{year = -150, change = "founded"}],
					style_culture = "hedgefolk"},
			ctx = {culture = "hedgefolk", biome = "witchwood", wealth = 1, era = "growth", generation = 0, storeys_max = 1.5},
		},
		# 15: Forgefolk ashlands smithy_house (basalt, low stone slab roof, basalt vent tower)
		{
			id = "15_forge_smithy",
			label = "15 Forgefolk smithy\nashlands · basalt+slab",
			b = {type = "smithy_house", role = "craft", lot = lot_wide, storeys = 1, condition = 255, burn = 0,
					flags = [], owner = 115, plan_seed = 701583, facing = "north",
					history = [{year = -180, change = "founded"}],
					style_culture = "forgefolk"},
			ctx = {culture = "forgefolk", biome = "ashlands", wealth = 2, era = "growth", generation = 1},
		},
		# 16: Wellfolk oasis cottage (monolithic sandstone, low sand/daub roof, woad shutters)
		{
			id = "16_well_oasis",
			label = "16 Wellfolk cottage\noasis · sandstone · W",
			b = {type = "cottage", role = "dwelling", lot = lot_std, storeys = 1, condition = 255, burn = 0,
					flags = [], owner = 116, plan_seed = 801697, facing = "west",
					history = [{year = -160, change = "founded"}],
					style_culture = "wellfolk"},
			ctx = {culture = "wellfolk", biome = "oasis", wealth = 2, era = "growth", generation = 0},
		},
		# 17: Canopy_kin jungle longhouse (plank/bamboo, steep palm/reed thatch, horns finials)
		{
			id = "17_canopy_jungle",
			label = "17 Canopy_kin longhouse\njungle · steep reed",
			b = {type = "longhouse", role = "dwelling", lot = lot_wide, storeys = 1, condition = 255, burn = 0,
					flags = [], owner = 117, plan_seed = 901709, facing = "south",
					history = [{year = -90, change = "founded"}],
					style_culture = "canopy_kin"},
			ctx = {culture = "canopy_kin", biome = "jungle", wealth = 1, era = "growth", generation = 0},
		},
		# 18: Hearthfolk T-plan triple-expanded wealthy manor-cottage (farmstead -> cottage)
		{
			id = "18_hearth_tplan",
			label = "18 Hearthfolk T-plan\n3x expanded · wealthy",
			b = {type = "farmstead", role = "dwelling", lot = lot_wide, storeys = 1, condition = 255, burn = 0,
					flags = [], owner = 118, plan_seed = 101833, facing = "south",
					history = [{year = -190, change = "founded"}, {year = -110, change = "expanded"},
							{year = -60, change = "expanded"}, {year = -10, change = "expanded"}],
					style_culture = "hearthfolk"},
			ctx = {culture = "hearthfolk", biome = "mixed_forest", wealth = 2, era = "growth", generation = 1},
		},
		# 19: Worn / decline coastal croft (clean hipped slate roof, mossy, poor, decline era)
		{
			id = "19_worn_decline",
			label = "19 Clanfolk worn croft\ncoast · decline · worn",
			b = {type = "croft", role = "dwelling", lot = lot_tight, storeys = 1, condition = 135, burn = 0,
					flags = [], owner = 119, plan_seed = 301941, facing = "east",
					history = [{year = -210, change = "founded"}],
					style_culture = "clanfolk"},
			ctx = {culture = "clanfolk", biome = "coastal_cliffs", wealth = 0, era = "decline", generation = 0},
		},
		# 20: Abandoned 2-storey house (worn + abandoned flag -> unfurnished, extinguished, intact stairs)
		{
			id = "20_abandoned_2st",
			label = "20 Abandoned house\n2st · unfurnished · worn",
			b = {type = "shop_house", role = "commerce", lot = lot_std, storeys = 2, condition = 160, burn = 0,
					flags = ["abandoned"], owner = 120, plan_seed = 102053, facing = "south",
					history = [{year = -140, change = "founded"}, {year = -12, change = "abandoned"}],
					style_culture = "hearthfolk"},
			ctx = {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "decline", generation = 1},
		},
		# 21: Rebuilt post-fire cottage (fresh oak, rebuilt upper infill band, upgraded ladder roof)
		{
			id = "21_rebuilt_cottage",
			label = "21 Rebuilt cottage\npost-fire · fresh band",
			b = {type = "cottage", role = "dwelling", lot = lot_std, storeys = 1, condition = 255, burn = 0,
					flags = [], owner = 121, plan_seed = 102167, facing = "south",
					history = [{year = -150, change = "founded"}, {year = -18, change = "burned"},
							{year = -16, change = "rebuilt"}],
					style_culture = "hearthfolk"},
			ctx = {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "rebuild", generation = 1},
		},
		# 22: Goblin Warren underdeep den (dug-in salvaged timber/stone, low slab roof, spike finials, north)
		{
			id = "22_goblin_underdeep",
			label = "22 Goblin underdeep den\nunderdeep · slab · 1st",
			b = {type = "cottage", role = "dwelling", lot = lot_std, storeys = 1, condition = 255, burn = 0,
					flags = [], owner = 122, plan_seed = 952279, facing = "north",
					history = [{year = -60, change = "founded"}],
					style_culture = "goblin_warren"},
			ctx = {culture = "goblin_warren", biome = "underdeep", wealth = 1, era = "growth", generation = 0},
		},
		# 23: Burned 2-storey cottage (gutted roof, collapsed upper deck, charred timber, ash floor)
		{
			id = "23_burned_house",
			label = "23 Burned cottage\ncharred shell · burned",
			b = {type = "cottage", role = "dwelling", lot = lot_std, storeys = 2, condition = 90, burn = 220,
					flags = [], owner = 123, plan_seed = 102389, facing = "south",
					history = [{year = -160, change = "founded"}, {year = -2, change = "burned"}],
					style_culture = "hearthfolk"},
			ctx = {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "decline", generation = 0},
		},
		# 24: Ruined stone cottage (crumbled mossy walls, standing stone chimney, rubble)
		{
			id = "24_ruined_cottage",
			label = "24 Ruined cottage\nmossy ruin · ruined",
			b = {type = "cottage", role = "dwelling", lot = lot_std, storeys = 1, condition = 0, burn = 0,
					flags = ["ruined"], owner = 124, plan_seed = 302497, facing = "south",
					history = [{year = -300, change = "founded"}, {year = -95, change = "abandoned"}],
					style_culture = "clanfolk"},
			ctx = {culture = "clanfolk", biome = "highland_moor", wealth = 1, era = "decline", generation = 0},
		},
	]
