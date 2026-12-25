class_name VillagerRosters
extends RefCounted
## Shared deterministic rosters used by BOTH the automated gates and the contact sheet renderer,
## so every visual sheet corresponds 1:1 with the figures measured by the gates.


## 48 villagers spanning all 10 human cultures, 4 age bands, both sexes, 4 wealth tiers,
## 20+ occupations, trait extremes, and visible wounds/wear.
static func roster_48() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var specs := [
		# Row 0 (0..7): Hearthfolk & Fjordfolk
		{seed = 1001, lin = 5001, cul = "hearthfolk", sex = "m", age = "adult", role = "farmer", wealth = "common", traits = {kind = 55}, wounds = 0, cond = 240, tag = "Hearth farmer"},
		{seed = 1002, lin = 5002, cul = "hearthfolk", sex = "f", age = "adult", role = "baker", wealth = "common", traits = {kind = 60}, wounds = 0, cond = 255, tag = "Hearth baker"},
		{seed = 1003, lin = 5003, cul = "hearthfolk", sex = "m", age = "elder", role = "innkeeper", wealth = "wealthy", traits = {greedy = 45, kind = 30}, wounds = 0, cond = 230, tag = "Hearth innkeep"},
		{seed = 1004, lin = 5004, cul = "hearthfolk", sex = "f", age = "child", role = "commoner", wealth = "poor", traits = {kind = 40}, wounds = 0, cond = 170, tag = "Hearth child"},
		{seed = 1005, lin = 5005, cul = "hearthfolk", sex = "m", age = "adult", role = "guard", wealth = "common", traits = {bold = 60, hot = 35}, wounds = (1 << 0), cond = 220, tag = "Hearth guard*"},
		{seed = 1006, lin = 5006, cul = "fjordfolk", sex = "m", age = "adult", role = "woodcutter", wealth = "common", traits = {bold = 70}, wounds = (1 << 10), cond = 210, tag = "Fjord cutter*"},
		{seed = 1007, lin = 5007, cul = "fjordfolk", sex = "f", age = "adult", role = "guard", wealth = "wealthy", traits = {bold = 65, loyal = 50}, wounds = (1 << 0) | (1 << 3), cond = 240, tag = "Fjord shield*"},
		{seed = 1008, lin = 5008, cul = "fjordfolk", sex = "m", age = "elder", role = "ruler", wealth = "noble", traits = {bold = 50, ambitious = 45}, wounds = (1 << 1), cond = 255, tag = "Fjord jarl*"},

		# Row 1 (8..15): Fjordfolk, Imperial, Clanfolk
		{seed = 1009, lin = 5009, cul = "fjordfolk", sex = "f", age = "youth", role = "fisher", wealth = "poor", traits = {honest = 30}, wounds = 0, cond = 160, tag = "Fjord fisher"},
		{seed = 1010, lin = 5010, cul = "fjordfolk", sex = "m", age = "adult", role = "priest", wealth = "common", traits = {pious = 60}, wounds = 0, cond = 240, tag = "Fjord priest"},
		{seed = 1011, lin = 5011, cul = "imperial", sex = "m", age = "adult", role = "official", wealth = "wealthy", traits = {ambitious = 55, honest = 20}, wounds = 0, cond = 255, tag = "Imp official"},
		{seed = 1012, lin = 5012, cul = "imperial", sex = "f", age = "adult", role = "noble", wealth = "noble", traits = {ambitious = 65, greedy = 45}, wounds = 0, cond = 255, tag = "Imp noble"},
		{seed = 1013, lin = 5013, cul = "imperial", sex = "m", age = "adult", role = "guard", wealth = "common", traits = {loyal = 60, bold = 45}, wounds = (1 << 2), cond = 230, tag = "Imp guard*"},
		{seed = 1014, lin = 5014, cul = "imperial", sex = "m", age = "elder", role = "scholar", wealth = "wealthy", traits = {honest = 40}, wounds = 0, cond = 250, tag = "Imp scholar"},
		{seed = 1015, lin = 5015, cul = "imperial", sex = "m", age = "adult", role = "executioner", wealth = "common", traits = {kind = -50, hot = 30}, wounds = 0, cond = 200, tag = "Imp exec"},
		{seed = 1016, lin = 5016, cul = "clanfolk", sex = "m", age = "adult", role = "herder", wealth = "common", traits = {loyal = 50, hot = 45}, wounds = 0, cond = 210, tag = "Clan herder"},

		# Row 2 (16..23): Clanfolk, Fenfolk
		{seed = 1017, lin = 5017, cul = "clanfolk", sex = "f", age = "adult", role = "bard", wealth = "common", traits = {kind = 45, bold = 30}, wounds = 0, cond = 240, tag = "Clan bard"},
		{seed = 1018, lin = 5018, cul = "clanfolk", sex = "m", age = "elder", role = "noble", wealth = "noble", traits = {loyal = 65, hot = 40}, wounds = (1 << 0) | (1 << 6), cond = 245, tag = "Clan chief*"},
		{seed = 1019, lin = 5019, cul = "clanfolk", sex = "m", age = "youth", role = "hunter", wealth = "poor", traits = {bold = 50}, wounds = 0, cond = 165, tag = "Clan hunter"},
		{seed = 1020, lin = 5020, cul = "clanfolk", sex = "f", age = "child", role = "commoner", wealth = "common", traits = {kind = 50}, wounds = 0, cond = 230, tag = "Clan child"},
		{seed = 1021, lin = 5021, cul = "fenfolk", sex = "m", age = "adult", role = "fisher", wealth = "poor", traits = {honest = -30}, wounds = 0, cond = 150, tag = "Fen fisher"},
		{seed = 1022, lin = 5022, cul = "fenfolk", sex = "f", age = "adult", role = "merchant", wealth = "wealthy", traits = {greedy = 50, honest = 10}, wounds = 0, cond = 255, tag = "Fen merch"},
		{seed = 1023, lin = 5023, cul = "fenfolk", sex = "m", age = "elder", role = "priest", wealth = "common", traits = {pious = 55, hot = -30}, wounds = 0, cond = 240, tag = "Fen priest"},
		{seed = 1024, lin = 5024, cul = "fenfolk", sex = "f", age = "youth", role = "farmer", wealth = "common", traits = {kind = 20}, wounds = (1 << 8), cond = 190, tag = "Fen farm*"},

		# Row 3 (24..31): Fenfolk, Steppe Riders, Wellfolk
		{seed = 1025, lin = 5025, cul = "fenfolk", sex = "m", age = "adult", role = "noble", wealth = "noble", traits = {ambitious = 40, greedy = 35}, wounds = 0, cond = 255, tag = "Fen noble"},
		{seed = 1026, lin = 5026, cul = "steppe_riders", sex = "m", age = "adult", role = "hunter", wealth = "common", traits = {bold = 65}, wounds = (1 << 0), cond = 215, tag = "Steppe hunt*"},
		{seed = 1027, lin = 5027, cul = "steppe_riders", sex = "f", age = "adult", role = "herder", wealth = "common", traits = {bold = 50, kind = 30}, wounds = 0, cond = 225, tag = "Steppe herd"},
		{seed = 1028, lin = 5028, cul = "steppe_riders", sex = "m", age = "adult", role = "guard", wealth = "wealthy", traits = {bold = 75, hot = 35}, wounds = (1 << 5), cond = 210, tag = "Steppe grd*"},
		{seed = 1029, lin = 5029, cul = "steppe_riders", sex = "f", age = "elder", role = "noble", wealth = "noble", traits = {ambitious = 55}, wounds = 0, cond = 255, tag = "Steppe khan"},
		{seed = 1030, lin = 5030, cul = "steppe_riders", sex = "m", age = "child", role = "commoner", wealth = "poor", traits = {bold = 40, kind = 30}, wounds = 0, cond = 180, tag = "Steppe kid"},
		{seed = 1031, lin = 5031, cul = "wellfolk", sex = "m", age = "adult", role = "merchant", wealth = "wealthy", traits = {kind = 45, greedy = 35}, wounds = 0, cond = 255, tag = "Well merch"},
		{seed = 1032, lin = 5032, cul = "wellfolk", sex = "f", age = "adult", role = "scholar", wealth = "wealthy", traits = {pious = 45, honest = 50}, wounds = 0, cond = 255, tag = "Well schol"},

		# Row 4 (32..39): Wellfolk, Canopy Kin, Hedgefolk
		{seed = 1033, lin = 5033, cul = "wellfolk", sex = "m", age = "elder", role = "priest", wealth = "common", traits = {pious = 70, kind = 40}, wounds = 0, cond = 250, tag = "Well priest"},
		{seed = 1034, lin = 5034, cul = "wellfolk", sex = "m", age = "adult", role = "guard", wealth = "common", traits = {bold = 50, loyal = 40}, wounds = (1 << 1) | (1 << 12), cond = 220, tag = "Well guard*"},
		{seed = 1035, lin = 5035, cul = "wellfolk", sex = "f", age = "youth", role = "healer", wealth = "poor", traits = {kind = 60}, wounds = 0, cond = 190, tag = "Well heal"},
		{seed = 1036, lin = 5036, cul = "canopy_kin", sex = "m", age = "adult", role = "fisher", wealth = "common", traits = {kind = 55}, wounds = (1 << 11), cond = 230, deeds = 2, tag = "Canopy fish*"},
		{seed = 1037, lin = 5037, cul = "canopy_kin", sex = "f", age = "adult", role = "farmer", wealth = "common", traits = {kind = 65}, wounds = 0, cond = 240, deeds = 1, tag = "Canopy farm"},
		{seed = 1038, lin = 5038, cul = "canopy_kin", sex = "m", age = "elder", role = "noble", wealth = "noble", traits = {kind = 50, loyal = 60}, wounds = 0, cond = 255, deeds = 3, tag = "Canopy eld"},
		{seed = 1039, lin = 5039, cul = "canopy_kin", sex = "f", age = "youth", role = "bard", wealth = "wealthy", traits = {kind = 60}, wounds = 0, cond = 250, deeds = 1, tag = "Canopy bard"},
		{seed = 1040, lin = 5040, cul = "canopy_kin", sex = "m", age = "child", role = "commoner", wealth = "poor", traits = {kind = 50}, wounds = 0, cond = 220, deeds = 0, tag = "Canopy kid"},

		# Row 5 (40..47): Hedgefolk & Forgefolk
		{seed = 1041, lin = 5041, cul = "hedgefolk", sex = "f", age = "adult", role = "healer", wealth = "common", traits = {honest = -45, kind = 35}, wounds = 0, cond = 210, tag = "Hedge heal"},
		{seed = 1042, lin = 5042, cul = "hedgefolk", sex = "m", age = "elder", role = "scholar", wealth = "wealthy", traits = {honest = -40}, wounds = (1 << 7), cond = 200, tag = "Hedge sage*"},
		{seed = 1043, lin = 5043, cul = "hedgefolk", sex = "f", age = "adult", role = "priest", wealth = "common", traits = {pious = 40, honest = -35}, wounds = 0, cond = 220, tag = "Hedge prst"},
		{seed = 1044, lin = 5044, cul = "hedgefolk", sex = "m", age = "adult", role = "beggar", wealth = "poor", traits = {honest = -55, greedy = 30}, wounds = (1 << 14), cond = 55, tag = "Hedge begg*"},
		{seed = 1045, lin = 5045, cul = "forgefolk", sex = "m", age = "adult", role = "smith", wealth = "common", traits = {honest = 50, hot = -30}, wounds = (1 << 9), cond = 175, tag = "Forge smth*"},
		{seed = 1046, lin = 5046, cul = "forgefolk", sex = "f", age = "adult", role = "miner", wealth = "poor", traits = {bold = 40, honest = 45}, wounds = (1 << 4), cond = 160, tag = "Forge mine*"},
		{seed = 1047, lin = 5047, cul = "forgefolk", sex = "m", age = "elder", role = "artisan", wealth = "wealthy", traits = {honest = 60, ambitious = 20}, wounds = (1 << 15), cond = 220, tag = "Forge mast*"},
		{seed = 1048, lin = 5048, cul = "forgefolk", sex = "f", age = "youth", role = "noble", wealth = "noble", traits = {honest = 50, loyal = 45}, wounds = 0, cond = 255, tag = "Forge nobl"},
	]
	zzt = LoadTrace.zz(zzt, "rosters.gd roster_48:71")
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "rosters.gd roster_48:72")
	for s: Dictionary in specs:
		out.append({
			person_seed = s.seed,
			lineage_seed = s.lin,
			culture = s.cul,
			sex = s.sex,
			age_band = s.age,
			role = s.role,
			wealth = s.wealth,
			traits = s.traits,
			wounds = s.wounds,
			condition = s.cond,
			deeds = s.get("deeds", 0),
			label = s.tag,
		})
	zzt = LoadTrace.zz(zzt, "rosters.gd roster_48:87")
	return out


## Family resemblance showcase: two complete family rows (6 kin sharing lineage_seed +
## 2 unrelated same-culture strangers for honest visual contrast).
static func roster_families() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	return [
		{
			title = "Hearthfolk Family (lineage 7701) vs 2 Unrelated Hearthfolk Strangers",
			culture = &"hearthfolk",
			lineage_seed = 7701,
			family = [
				{person_seed = 7101, lineage_seed = 7701, culture = "hearthfolk", sex = "m", age_band = "elder", role = "farmer", wealth = "common", traits = {kind = 45}, label = "Grandpa (elder)"},
				{person_seed = 7102, lineage_seed = 7701, culture = "hearthfolk", sex = "m", age_band = "adult", role = "smith", wealth = "common", traits = {bold = 35, kind = 20}, label = "Father (adult)"},
				{person_seed = 7103, lineage_seed = 7701, culture = "hearthfolk", sex = "f", age_band = "adult", role = "baker", wealth = "common", traits = {kind = 55}, label = "Mother (adult)"},
				{person_seed = 7104, lineage_seed = 7701, culture = "hearthfolk", sex = "f", age_band = "youth", role = "commoner", wealth = "common", traits = {kind = 40}, label = "Child 1 (youth)"},
				{person_seed = 7105, lineage_seed = 7701, culture = "hearthfolk", sex = "m", age_band = "child", role = "commoner", wealth = "common", traits = {kind = 35}, label = "Child 2 (child)"},
				{person_seed = 7106, lineage_seed = 7701, culture = "hearthfolk", sex = "f", age_band = "child", role = "commoner", wealth = "common", traits = {kind = 50}, label = "Child 3 (child)"},
			],
			strangers = [
				{person_seed = 7191, lineage_seed = 9833, culture = "hearthfolk", sex = "m", age_band = "adult", role = "merchant", wealth = "wealthy", traits = {greedy = 40}, label = "Stranger A"},
				{person_seed = 7192, lineage_seed = 9827, culture = "hearthfolk", sex = "f", age_band = "adult", role = "healer", wealth = "common", traits = {honest = -35}, label = "Stranger B"},
			],
		},
		{
			title = "Clanfolk Family (lineage 4429) vs 2 Unrelated Clanfolk Strangers",
			culture = &"clanfolk",
			lineage_seed = 4429,
			family = [
				{person_seed = 8201, lineage_seed = 4429, culture = "clanfolk", sex = "f", age_band = "elder", role = "healer", wealth = "common", traits = {kind = 40, loyal = 50}, label = "Grandma (elder)"},
				{person_seed = 8202, lineage_seed = 4429, culture = "clanfolk", sex = "m", age_band = "adult", role = "herder", wealth = "common", traits = {loyal = 55, hot = 35}, label = "Father (adult)"},
				{person_seed = 8203, lineage_seed = 4429, culture = "clanfolk", sex = "f", age_band = "adult", role = "commoner", wealth = "common", traits = {kind = 35, loyal = 45}, label = "Mother (adult)"},
				{person_seed = 8204, lineage_seed = 4429, culture = "clanfolk", sex = "m", age_band = "youth", role = "hunter", wealth = "common", traits = {bold = 45}, label = "Child 1 (youth)"},
				{person_seed = 8205, lineage_seed = 4429, culture = "clanfolk", sex = "f", age_band = "child", role = "commoner", wealth = "common", traits = {kind = 45}, label = "Child 2 (child)"},
				{person_seed = 8206, lineage_seed = 4429, culture = "clanfolk", sex = "m", age_band = "child", role = "commoner", wealth = "common", traits = {bold = 35}, label = "Child 3 (child)"},
			],
			strangers = [
				{person_seed = 8291, lineage_seed = 6103, culture = "clanfolk", sex = "m", age_band = "adult", role = "bard", wealth = "common", traits = {kind = 40}, label = "Stranger A"},
				{person_seed = 8292, lineage_seed = 6119, culture = "clanfolk", sex = "f", age_band = "adult", role = "merchant", wealth = "wealthy", traits = {greedy = 45}, label = "Stranger B"},
			],
		},
	]
