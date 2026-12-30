class_name HeraldryGenerator
extends RefCounted
## Authentic Procedural Medieval Coat-of-Arms Engine (2D Heater Shields & 3D Voxel Banners)
## natively inside `game/world/heraldry/` for REALM: Living World (`RealmGDX`).
##
## Binds directly to `DataRoot` heraldry & culture datasets (`data/cultures/heraldry.json` when
## present, `data/themes/fantasy/structures/heraldry.json`, and `data/cultures/*.json`) as well
## as live C++ `Chronicle` factions, dynasties, and settlements.
##
## Guarantees:
##   - 100% Rule-of-Tincture compliance (strict metal vs colour contrast: ZERO colour-on-colour
##     or metal-on-metal for primary charge/division placements)
##   - 8 authentic divisions/ordinaries: plain, per_pale, per_fess, quarterly, chevron, bend, saltire, cross
##   - 10 crisp pixel/voxel charges: lion, eagle, tower, crown, stag, oak, wave, star, anvil, crescent
##   - Authentic grammatically crisp medieval heraldic blazon text
##   - Deterministic 128x152 RGBA8 medieval heater-shield renderer + SHA-256 pixel hash
##   - Deterministic 3D VoxelVolume wall-hung swallowtail/rectangular banner & iron bracket pole
##     (0 floaters, 0 lot overflow, 4-way cardinal facing, palette < 255, matte non-swaying cloth
##     per STYLE_RULES §3.4)
##   - 100% deterministic via RealmRng & VoxelVolume.hash3 (ZERO raw RNG, ZERO player singletons,
##     ZERO var_to_bytes, ZERO to_dict/from_dict).

const SHIELD_W := 128
const SHIELD_H := 152
const CHARGE_RES := 24

const BANNER_LOT_SIZE := Vector3i(36, 54, 20)
const BANNER_PAD_DEPTH := 6

const METALS: Array[String] = ["or", "argent"]
const COLOURS: Array[String] = ["gules", "azure", "vert", "sable", "purpure"]
const ALL_TINCTURES: Array[String] = ["or", "argent", "gules", "azure", "vert", "sable", "purpure"]

const ALL_DIVISIONS: Array[String] = [
	"plain",
	"per_pale",
	"per_fess",
	"quarterly",
	"chevron",
	"bend",
	"saltire",
	"cross",
]

const PARTITION_DIVISIONS: Array[String] = ["per_pale", "per_fess", "quarterly"]
const ORDINARY_DIVISIONS: Array[String] = ["chevron", "bend", "saltire", "cross"]

const ALL_CHARGES: Array[String] = [
	"lion",
	"eagle",
	"tower",
	"crown",
	"stag",
	"oak",
	"wave",
	"star",
	"anvil",
	"crescent",
]

const VOWEL_CHARGES: Array[String] = ["eagle", "oak", "anvil"]

## Canonical medieval heraldic tincture table (sRGB hex triplets: base, highlight, shadow + blazon/common names).
const TINCTURE_SPEC := {
	"or": {
		"kind": "metal",
		"blazon": "Or",
		"common": "gold",
		"hex": "#e2b638",
		"light": "#f8da72",
		"dark": "#a67e1a",
		"palette_group": &"her_or",
		"rgb": [226, 182, 56],
		"rgb_light": [248, 218, 114],
		"rgb_dark": [166, 126, 26],
	},
	"argent": {
		"kind": "metal",
		"blazon": "Argent",
		"common": "silver",
		"hex": "#ece6d8",
		"light": "#fcfaf2",
		"dark": "#b4ac9a",
		"palette_group": &"her_argent",
		"rgb": [236, 230, 216],
		"rgb_light": [252, 250, 242],
		"rgb_dark": [180, 172, 154],
	},
	"gules": {
		"kind": "colour",
		"blazon": "Gules",
		"common": "crimson",
		"hex": "#a82422",
		"light": "#cf3c36",
		"dark": "#6d1414",
		"palette_group": &"her_gules",
		"rgb": [168, 36, 34],
		"rgb_light": [207, 60, 54],
		"rgb_dark": [109, 20, 20],
	},
	"azure": {
		"kind": "colour",
		"blazon": "Azure",
		"common": "blue",
		"hex": "#1f4c8f",
		"light": "#356bba",
		"dark": "#122e59",
		"palette_group": &"her_azure",
		"rgb": [31, 76, 143],
		"rgb_light": [53, 107, 186],
		"rgb_dark": [18, 46, 89],
	},
	"vert": {
		"kind": "colour",
		"blazon": "Vert",
		"common": "emerald",
		"hex": "#23693c",
		"light": "#358c54",
		"dark": "#144224",
		"palette_group": &"her_vert",
		"rgb": [35, 105, 60],
		"rgb_light": [53, 140, 84],
		"rgb_dark": [20, 66, 36],
	},
	"sable": {
		"kind": "colour",
		"blazon": "Sable",
		"common": "black",
		"hex": "#222228",
		"light": "#3a3a44",
		"dark": "#101014",
		"palette_group": &"her_sable",
		"rgb": [34, 34, 40],
		"rgb_light": [58, 58, 68],
		"rgb_dark": [16, 16, 20],
	},
	"purpure": {
		"kind": "colour",
		"blazon": "Purpure",
		"common": "violet",
		"hex": "#662872",
		"light": "#8a3e99",
		"dark": "#3f1647",
		"palette_group": &"her_purpure",
		"rgb": [102, 40, 114],
		"rgb_light": [138, 62, 153],
		"rgb_dark": [63, 22, 71],
	},
}

const DIVISION_BLAZON := {
	"plain": "",
	"per_pale": "Per pale",
	"per_fess": "Per fess",
	"quarterly": "Quarterly",
	"chevron": "a Chevron",
	"bend": "a Bend",
	"saltire": "a Saltire",
	"cross": "a Cross",
}

const CHARGE_BLAZON := {
	"lion": "Lion",
	"eagle": "Eagle",
	"tower": "Tower",
	"crown": "Crown",
	"stag": "Stag",
	"oak": "Oak",
	"wave": "Wave",
	"star": "Star",
	"anvil": "Anvil",
	"crescent": "Crescent",
}

## Maps culture JSON dye tokens from `data/cultures/*.json` to canonical medieval heraldic tinctures.
const CULTURE_TINCTURE_MAP := {
	"gold": "or",
	"saffron": "or",
	"mustard": "or",
	"copper": "or",
	"linen": "argent",
	"undyed": "argent",
	"grey": "argent",
	"silver": "argent",
	"madder": "gules",
	"hibiscus": "gules",
	"paint": "gules",
	"rust": "gules",
	"crimson": "gules",
	"woad": "azure",
	"indigo": "azure",
	"tunic": "azure",
	"wool": "azure",
	"blue": "azure",
	"moss_dye": "vert",
	"emerald": "vert",
	"black": "sable",
	"tar": "sable",
	"rag": "sable",
	"plum": "purpure",
	"violet": "purpure",
}

## Maps culture JSON division tokens to our 8 canonical divisions/ordinaries.
const CULTURE_DIVISION_MAP := {
	"plain": "plain",
	"per_pale": "per_pale",
	"per_fess": "per_fess",
	"quarterly": "quarterly",
	"chevron": "chevron",
	"per_chevron": "chevron",
	"chevronny": "chevron",
	"bend": "bend",
	"per_bend": "bend",
	"per_bend_sinister": "bend",
	"saltire": "saltire",
	"gyronny": "saltire",
	"cross": "cross",
	"bordure": "cross",
	"checky": "quarterly",
	"barry_wavy": "per_fess",
	"geometric_star": "saltire",
	"splattered": "bend",
}

## Maps culture charge families (`data/cultures/*.json` & `data/themes/fantasy/structures/heraldry.json`) to canonical charges.
const FAMILY_TO_CHARGES := {
	"beast": ["lion", "stag"],
	"bird": ["eagle"],
	"plant": ["oak"],
	"tool": ["anvil"],
	"celestial": ["star", "crescent"],
	"building": ["tower"],
	"sea": ["wave"],
	"ship": ["wave"],
	"fish": ["wave"],
	"weapon": ["crown", "tower", "anvil"],
	"geometric": ["star", "crown", "tower"],
	"arcane": ["crescent", "star"],
	"skull": ["tower", "stag", "crescent"],
}

## 10 hand-crafted 24x24 medieval heraldic charge templates.
## Legend: '.' = transparent, '#' = primary tincture, '+' = highlight facet, '-' = carved detail/outline recess.
const CHARGE_BITMAPS := {
	"lion": [
		"......++#+..............",
		".....+##+#+.............",
		"....##-###++............",
		"....##++###+............",
		"...#..#####+.....++.....",
		"..#+..######+...+##+....",
		".#+##.#######..+#++#....",
		"..#..########+..#..#....",
		"...##.########.....#....",
		"....##########....+#....",
		"......#########...#+....",
		".......########..+#.....",
		"........#######..#......",
		"........########+#......",
		".......##########.......",
		"......+##########.......",
		".....+##..######+.......",
		"....+##...######........",
		"...+##.....#####........",
		"..+##......#####........",
		"..##.......####.........",
		".###.......###+.........",
		".##........####.........",
		"..........#####.........",
	],
	"eagle": [
		"..........++#...........",
		".........##-##..........",
		".......###++##..........",
		".........####...........",
		"..........##............",
		"..##.....####.....##....",
		".+#++...######...++#+...",
		".+####.+######+.####+...",
		".+##################+...",
		"..+################+....",
		"..+##+###+##+###+##+....",
		"...+#+##+#++#+#+##+.....",
		"....+##.######.##+......",
		".....#.########.#.......",
		".......###--###.........",
		"......##.####.##........",
		".....##..####..##.......",
		"....#+#..####..#+#......",
		".........####...........",
		"........######..........",
		".......###++###.........",
		"......####++####........",
		".....##.##++##.##.......",
		"........#.##.#..........",
	],
	"tower": [
		"....+##...++#...##+.....",
		"....###...###...###.....",
		"....###...###...###.....",
		"....###############.....",
		"....+++++++++++++++.....",
		"....##-###-###-###-.....",
		".....#############......",
		"......+#########+.......",
		"......###-###-###.......",
		"......###-###-###.......",
		"......###-###-###.......",
		"......+#########+.......",
		"......###########.......",
		"......###########.......",
		".....+###########+......",
		".....#############......",
		".....#####+++#####......",
		".....####+---+####......",
		".....####-----####......",
		".....####-----####......",
		"....+####-----####+.....",
		"....#####-----#####.....",
		"....#####-----#####.....",
		"...#######---#######....",
	],
	"crown": [
		"........................",
		"........................",
		"...........++...........",
		"..........+##+..........",
		".....++....##....++.....",
		"....+##+..+##+..+##+....",
		".++..##...####...##..++.",
		".+##+##..+####+..##+##+.",
		"..#####..######..#####..",
		"..######.######.######..",
		"..####################..",
		"...###################..",
		"...+#################...",
		"...###################..",
		"...-------------------..",
		"....##+##+##+##+##+##...",
		"....#################...",
		"....##+##+##+##+##+##...",
		"....-----------------...",
		".....+++++++++++++++....",
		".....###############....",
		"........................",
		"........................",
		"........................",
	],
	"stag": [
		"...#................#...",
		"..+#.....#....#.....#+..",
		"..+#....+#....#+....#+..",
		"...##...##....##...##...",
		".#..##..##....##..##..#.",
		".##..####......####..##.",
		"..###..##..#.#.##..###..",
		"...#####...###...#####..",
		".....####.#####.####....",
		".......###########......",
		".........#######........",
		".....###.#######.###....",
		"....+##+#########++#+...",
		".....###+#######+###....",
		"........##-###-##.......",
		"........####+####.......",
		".........###+###........",
		".........###+###........",
		".........#######........",
		"..........#####.........",
		"..........#####.........",
		"..........##-##.........",
		"...........---..........",
		"........................",
	],
	"oak": [
		".........++++++.........",
		".......++######++.......",
		"......+##########+......",
		"....++############++....",
		"...+####+######+####+...",
		"..+##################+..",
		"..+###+####++####+###+..",
		"..+##################+..",
		"...#####-######-#####...",
		"...+####-######-####+...",
		"....#####+####+#####....",
		"......####+##+####......",
		"........##+##+##........",
		".........##-###.........",
		".........##-###.........",
		".........+#-###.........",
		".........+#-###.........",
		".........+#-###.........",
		"........+##-###+........",
		".......####-#####.......",
		".....#####.##.#####.....",
		"...####..#.##.#..####...",
		"..##.......##.......##..",
		"........................",
	],
	"wave": [
		"........................",
		"........................",
		"....++++.......++++.....",
		"...+####++....+####++...",
		"..###-#####..###-#####..",
		"..##..#########..#####..",
		".......+#####.....+###..",
		"........................",
		".....++++.......++++....",
		"....+####++....+####++..",
		"...###-#####..###-####..",
		"...##..#########..####..",
		"..##....+#####.....+##..",
		"........................",
		"....++++.......++++.....",
		"...+####++....+####++...",
		"..###-#####..###-#####..",
		"..##..#########..#####..",
		".##....+#####.....+###..",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
	],
	"star": [
		"...........+............",
		"...........+#...........",
		"..........++#...........",
		"..........++##..........",
		"...++.....++##.....#....",
		"....++#...++##...###....",
		".....++#..++##..###.....",
		"......++#.++##.###......",
		".......++++++++##.......",
		"........++++++###.......",
		"....++++++++++#####.....",
		".++++++++++++#######....",
		"..##########-########...",
		".....#####---#####......",
		".......###---###........",
		".......##--#--##........",
		"......###.-#-.###.......",
		".....###..-#-..###......",
		"....###...-#-...###.....",
		"...##.....-#-.....##....",
		"..........-#-...........",
		"...........#-...........",
		"...........#............",
		"........................",
	],
	"anvil": [
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		".......++++++++++++++...",
		"..++++###############+..",
		".+###################-..",
		"..###################-..",
		"....#################...",
		".......#############....",
		"........+#########......",
		".........+#######.......",
		".........+#######.......",
		".........########.......",
		"........+#########......",
		".......+###########.....",
		"......+#############....",
		".....+###############...",
		".....#####.......####...",
		"....######.......#####..",
		"....#####.........####..",
		"........................",
		"........................",
	],
	"crescent": [
		"........................",
		"........................",
		"........................",
		"...+................+...",
		"..+#................#+..",
		"..##................##..",
		".+##................##+.",
		".+##+..............+##+.",
		".+###..............###+.",
		".+###+............+###+.",
		"..####+..........+####..",
		"..#####+........+#####..",
		"..+######++++++######+..",
		"...##################...",
		"...+################+...",
		"....################....",
		".....##############.....",
		"......############......",
		".......####--####.......",
		"........########........",
		"..........####..........",
		"........................",
		"........................",
		"........................",
	],
}

static var _catalog_cache: Dictionary = {}
static var _catalog_cache_dir := ""


# ===================================================================== DataRoot Catalog Loader

## Reads heraldry & culture preference tables via `DataRoot` (never hardcodes paths).
## Supports `data/cultures/heraldry.json` (when supplied), `data/themes/fantasy/structures/heraldry.json`,
## and all culture files in `data/cultures/*.json`.
static func read_heraldry_catalog(data_dir := "") -> Dictionary:
	var resolved_dir := data_dir.strip_edges()
	if resolved_dir == "":
		resolved_dir = DataRoot.dir()
	var theme_rel := ThemeData.resolve_rel("structures/heraldry.json", resolved_dir)
	var cache_key := resolved_dir if theme_rel == ThemeData.rel("structures/heraldry.json", ThemeData.DEFAULT_ID) \
		else resolved_dir + "|" + theme_rel
	if _catalog_cache_dir == cache_key and not _catalog_cache.is_empty():
		return _catalog_cache

	var source_files: Array[String] = []
	var charges_by_family: Dictionary = {}
	var wall_styles: Dictionary = {}
	var gates: Dictionary = {}

	# 1. Optional override / direct `data/cultures/heraldry.json`
	var direct_path := resolved_dir.path_join("cultures/heraldry.json")
	var direct_data: Variant = DataRoot.load_json(direct_path)
	if direct_data is Dictionary:
		source_files.append("cultures/heraldry.json")
		_merge_heraldry_json(direct_data as Dictionary, charges_by_family, wall_styles, gates)

	# 2. Active theme heraldry file `data/themes/<theme>/structures/heraldry.json` (ThemeData)
	var theme_path := resolved_dir.path_join(theme_rel)
	var theme_data: Variant = DataRoot.load_json(theme_path)
	if theme_data is Dictionary:
		source_files.append(theme_rel)
		_merge_heraldry_json(theme_data as Dictionary, charges_by_family, wall_styles, gates)

	# 3. Culture index & per-culture heraldry preferences (`data/cultures/*.json`)
	var culture_ids: Array[String] = []
	var cultures: Dictionary = {}
	var idx_data: Variant = DataRoot.load_json(resolved_dir.path_join("cultures/_index.json"))
	if idx_data is Dictionary and (idx_data as Dictionary).get("cultures") is Array:
		source_files.append("cultures/_index.json")
		for row_v in ((idx_data as Dictionary)["cultures"] as Array):
			if row_v is Dictionary and (row_v as Dictionary).has("id"):
				var cid := String((row_v as Dictionary)["id"]).strip_edges().to_lower()
				if cid != "" and not (cid in culture_ids):
					culture_ids.append(cid)
	if culture_ids.is_empty():
		culture_ids = [
			"canopy_kin", "clanfolk", "fenfolk", "fjordfolk", "forgefolk",
			"goblin_warren", "hearthfolk", "hedgefolk", "imperial", "steppe_riders", "wellfolk",
		]
	culture_ids.sort()  # SIM_CONTRACT §14.3: sorted token order matches CultureId!

	for cid: String in culture_ids:
		var cpath := resolved_dir.path_join("cultures/%s.json" % cid)
		var cdata: Variant = DataRoot.load_json(cpath)
		if cdata is Dictionary:
			source_files.append("cultures/%s.json" % cid)
			var hblock: Dictionary = (cdata as Dictionary).get("heraldry", {}) if (cdata as Dictionary).get("heraldry") is Dictionary else {}
			cultures[cid] = _normalize_culture_heraldry(cid, hblock)

	var catalog := {
		"ok": not source_files.is_empty(),
		"data_dir": resolved_dir,
		"source_files": source_files,
		"culture_order": culture_ids,
		"cultures": cultures,
		"charges_by_family": charges_by_family,
		"wall_styles": wall_styles,
		"gates": gates,
		"tinctures": ALL_TINCTURES.duplicate(),
		"divisions": ALL_DIVISIONS.duplicate(),
		"charges": ALL_CHARGES.duplicate(),
	}
	_catalog_cache = catalog
	_catalog_cache_dir = cache_key
	return catalog


static func _merge_heraldry_json(src: Dictionary, charges_by_family: Dictionary, wall_styles: Dictionary, gates: Dictionary) -> void:
	if src.get("charges") is Dictionary:
		var chd: Dictionary = src["charges"]
		for fam_k in chd.keys():
			var fam := String(fam_k).strip_edges().to_lower()
			var arr: Array[String] = []
			if charges_by_family.has(fam):
				for prev in (charges_by_family[fam] as Array):
					arr.append(String(prev))
			if chd[fam_k] is Array:
				for item in (chd[fam_k] as Array):
					var s := String(item).strip_edges().to_lower()
					if s != "" and not (s in arr):
						arr.append(s)
			charges_by_family[fam] = arr
	if src.get("wall_styles") is Dictionary:
		for wk in (src["wall_styles"] as Dictionary).keys():
			wall_styles[String(wk)] = String((src["wall_styles"] as Dictionary)[wk])
	if src.get("gates") is Dictionary:
		for gk in (src["gates"] as Dictionary).keys():
			gates[String(gk)] = String((src["gates"] as Dictionary)[gk])


static func _normalize_culture_heraldry(culture_id: String, hblock: Dictionary) -> Dictionary:
	var pref_metals: Array[String] = []
	var pref_colours: Array[String] = []
	if hblock.get("tinctures") is Array:
		for raw_t in (hblock["tinctures"] as Array):
			var key := String(raw_t).strip_edges().to_lower()
			var mapped := String(CULTURE_TINCTURE_MAP.get(key, key))
			if mapped in METALS and not (mapped in pref_metals):
				pref_metals.append(mapped)
			elif mapped in COLOURS and not (mapped in pref_colours):
				pref_colours.append(mapped)
	if pref_metals.is_empty():
		pref_metals = METALS.duplicate()
	if pref_colours.is_empty():
		pref_colours = COLOURS.duplicate()

	var div_weights := {}
	for d: String in ALL_DIVISIONS:
		div_weights[d] = 1
	if hblock.get("divisions") is Dictionary:
		var ddict: Dictionary = hblock["divisions"]
		for raw_d in ddict.keys():
			var mapped_d := String(CULTURE_DIVISION_MAP.get(String(raw_d).strip_edges().to_lower(), ""))
			if mapped_d != "" and div_weights.has(mapped_d):
				div_weights[mapped_d] = int(div_weights[mapped_d]) + maxi(1, int(ddict[raw_d]) * 2)

	var charge_weights := {}
	for c: String in ALL_CHARGES:
		charge_weights[c] = 1
	if hblock.get("charge_families") is Dictionary:
		var fdict: Dictionary = hblock["charge_families"]
		for fam_k in fdict.keys():
			var fam := String(fam_k).strip_edges().to_lower()
			var w := maxi(1, int(fdict[fam_k]))
			var mapped_charges: Array = FAMILY_TO_CHARGES.get(fam, [])
			for mc in mapped_charges:
				var mcs := String(mc)
				if charge_weights.has(mcs):
					charge_weights[mcs] = int(charge_weights[mcs]) + w * 2

	return {
		"culture_id": culture_id,
		"metals": pref_metals,
		"colours": pref_colours,
		"division_weights": div_weights,
		"charge_weights": charge_weights,
	}


static func culture_id_from_index(culture_index: int, data_dir := "") -> String:
	var cat := read_heraldry_catalog(data_dir)
	var order: Array = cat.get("culture_order", [])
	if order.is_empty():
		return "hearthfolk"
	var id := CultureRegistry.id_of(culture_index)      # the Chronicle's own number
	return id if order.has(id) else String(order[posmod(culture_index, order.size())])


# ===================================================================== Rule-of-Tincture & Validation

static func is_metal(tincture: String) -> bool:
	return tincture in METALS


static func is_colour(tincture: String) -> bool:
	return tincture in COLOURS


static func tincture_kind(tincture: String) -> String:
	if tincture in METALS:
		return "metal"
	if tincture in COLOURS:
		return "colour"
	return ""


static func tincture_blazon(tincture: String) -> String:
	if TINCTURE_SPEC.has(tincture):
		return String((TINCTURE_SPEC[tincture] as Dictionary)["blazon"])
	return tincture.capitalize()


static func tincture_color(tincture: String) -> Color:
	if TINCTURE_SPEC.has(tincture):
		return Color.html(String((TINCTURE_SPEC[tincture] as Dictionary)["hex"]))
	return Color.GRAY


## Strictly audits a coat-of-arms Dictionary for Rule-of-Tincture compliance & structural validity.
## Enforces:
##   - plain: charge MUST be opposite tincture class from field_primary (no colour-on-colour / metal-on-metal)
##   - per_pale / per_fess / quarterly: field_primary != field_secondary, and charge MUST be opposite class
##     from BOTH field_primary and field_secondary (so the primary charge never sits colour-on-colour or metal-on-metal!)
##   - chevron / bend / saltire / cross: ordinary (field_secondary) MUST be opposite class from field_primary,
##     and charge MUST be opposite class from ordinary (field_secondary)!
static func validate_arms(arms: Dictionary) -> Dictionary:
	var violations: Array[String] = []
	var div := String(arms.get("division", "")).strip_edges().to_lower()
	var charge := String(arms.get("charge", "")).strip_edges().to_lower()
	var f1 := String(arms.get("field_primary", "")).strip_edges().to_lower()
	var f2 := String(arms.get("field_secondary", "")).strip_edges().to_lower()
	var ct := String(arms.get("charge_tincture", "")).strip_edges().to_lower()

	if not (div in ALL_DIVISIONS):
		violations.append("invalid_division:%s" % div)
	if not (charge in ALL_CHARGES):
		violations.append("invalid_charge:%s" % charge)
	if not (f1 in ALL_TINCTURES):
		violations.append("invalid_field_primary:%s" % f1)
	if not (ct in ALL_TINCTURES):
		violations.append("invalid_charge_tincture:%s" % ct)
	if div != "plain" and not (f2 in ALL_TINCTURES):
		violations.append("invalid_field_secondary:%s" % f2)

	var rot_ok := true
	if violations.is_empty():
		var k1 := tincture_kind(f1)
		var kc := tincture_kind(ct)
		if div == "plain":
			if kc == k1:
				rot_ok = false
				violations.append("rule_of_tincture:plain_charge_%s_on_%s(%s_on_%s)" % [ct, f1, kc, k1])
		elif div in PARTITION_DIVISIONS:
			var k2 := tincture_kind(f2)
			if f1 == f2:
				rot_ok = false
				violations.append("division_identical_tinctures:%s_%s" % [f1, f2])
			if kc == k1:
				rot_ok = false
				violations.append("rule_of_tincture:partition_charge_%s_on_primary_%s(%s_on_%s)" % [ct, f1, kc, k1])
			if kc == k2:
				rot_ok = false
				violations.append("rule_of_tincture:partition_charge_%s_on_secondary_%s(%s_on_%s)" % [ct, f2, kc, k2])
		elif div in ORDINARY_DIVISIONS:
			var k2 := tincture_kind(f2)
			if k2 == k1:
				rot_ok = false
				violations.append("rule_of_tincture:ordinary_%s_%s_on_%s(%s_on_%s)" % [div, f2, f1, k2, k1])
			if kc == k2:
				rot_ok = false
				violations.append("rule_of_tincture:charge_%s_on_ordinary_%s_%s(%s_on_%s)" % [ct, div, f2, kc, k2])

	return {
		"valid": violations.is_empty(),
		"rule_of_tincture_ok": rot_ok and violations.is_empty(),
		"violations": violations,
		"division": div,
		"charge": charge,
	}


## Generates an authentic, grammatically crisp medieval heraldic blazon string.
## Examples:
##   - "Azure, a Lion Or"
##   - "Per pale Azure and Gules, a Crown Or"
##   - "Sable, a Chevron Argent charged with a Tower Gules"
##   - "Quarterly Gules and Azure, an Eagle Or"
static func format_blazon(arms: Dictionary) -> String:
	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", "or")).to_lower()
	var ch := String(arms.get("charge", "lion")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var f1_b := tincture_blazon(f1)
	var f2_b := tincture_blazon(f2)
	var ct_b := tincture_blazon(ct)
	var ch_b := String(CHARGE_BLAZON.get(ch, ch.capitalize()))
	var art := "an" if (ch in VOWEL_CHARGES) else "a"

	if div == "plain":
		return "%s, %s %s %s" % [f1_b, art, ch_b, ct_b]
	if div in PARTITION_DIVISIONS:
		var dp := String(DIVISION_BLAZON.get(div, "Per pale"))
		return "%s %s and %s, %s %s %s" % [dp, f1_b, f2_b, art, ch_b, ct_b]
	if div in ORDINARY_DIVISIONS:
		var ord_b := String(DIVISION_BLAZON.get(div, "a Chevron"))
		return "%s, %s %s charged with %s %s %s" % [f1_b, ord_b, f2_b, art, ch_b, ct_b]
	return "%s, %s %s %s" % [f1_b, art, ch_b, ct_b]


# ===================================================================== Procedural Coat-of-Arms Generation

## Deterministic procedural coat-of-arms generator strictly obeying Rule of Tincture and
## biased by the entity's culture JSON heraldry preferences (`data/cultures/*.json`).
static func generate_arms(world_seed: int, entity_id: int, culture_id: String = "", options: Dictionary = {}) -> Dictionary:
	var data_dir := String(options.get("data_dir", ""))
	var cat := read_heraldry_catalog(data_dir)
	var cultures: Dictionary = cat.get("cultures", {})
	var cid := culture_id.strip_edges().to_lower()
	if cid == "" or not cultures.has(cid):
		var order: Array = cat.get("culture_order", [])
		if not order.is_empty():
			var cidx := RealmRng.draw_int_range(world_seed, entity_id, RealmRng.STREAM_WG_FACTIONS, 701, 0, 0, order.size() - 1)
			cid = String(order[cidx])
		else:
			cid = "hearthfolk"

	var cspec: Dictionary = cultures.get(cid, {})
	var pref_metals: Array = cspec.get("metals", METALS)
	var pref_colours: Array = cspec.get("colours", COLOURS)
	var div_weights_map: Dictionary = cspec.get("division_weights", {})
	var ch_weights_map: Dictionary = cspec.get("charge_weights", {})

	# 1. Select division (allow explicit override for testing/design)
	var division := String(options.get("division", "")).strip_edges().to_lower()
	if not (division in ALL_DIVISIONS):
		var d_weights: Array = []
		for d: String in ALL_DIVISIONS:
			d_weights.append(int(div_weights_map.get(d, 1)))
		var di := RealmRng.pick_weighted(d_weights, world_seed, entity_id, RealmRng.STREAM_WG_FACTIONS, 711, 0)
		division = ALL_DIVISIONS[clampi(di, 0, ALL_DIVISIONS.size() - 1)]

	# 2. Select charge (allow explicit override)
	var charge := String(options.get("charge", "")).strip_edges().to_lower()
	if not (charge in ALL_CHARGES):
		var c_weights: Array = []
		for c: String in ALL_CHARGES:
			c_weights.append(int(ch_weights_map.get(c, 1)))
		var ci := RealmRng.pick_weighted(c_weights, world_seed, entity_id, RealmRng.STREAM_WG_FACTIONS, 713, 0)
		charge = ALL_CHARGES[clampi(ci, 0, ALL_CHARGES.size() - 1)]

	# 3. Select tinctures with STRICT Rule-of-Tincture enforcement!
	var f1 := String(options.get("field_primary", "")).strip_edges().to_lower()
	var f2 := String(options.get("field_secondary", "")).strip_edges().to_lower()
	var ct := String(options.get("charge_tincture", "")).strip_edges().to_lower()

	var prefer_colour_field := RealmRng.draw_int_range(world_seed, entity_id, RealmRng.STREAM_WG_FACTIONS, 719, 0, 0, 99) < 76
	if f1 == "" or not (f1 in ALL_TINCTURES):
		if division in PARTITION_DIVISIONS:
			# Classic high-contrast partition: two distinct colours + bright metal charge!
			f1 = _pick_tincture_from_pool(pref_colours, COLOURS, world_seed, entity_id, 721, 0, "")
		elif prefer_colour_field:
			f1 = _pick_tincture_from_pool(pref_colours, COLOURS, world_seed, entity_id, 721, 0, "")
		else:
			f1 = _pick_tincture_from_pool(pref_metals, METALS, world_seed, entity_id, 721, 0, "")

	var f1_is_metal := is_metal(f1)
	if division == "plain":
		f2 = f1
		if ct == "" or not (ct in ALL_TINCTURES) or tincture_kind(ct) == tincture_kind(f1):
			if f1_is_metal:
				ct = _pick_tincture_from_pool(pref_colours, COLOURS, world_seed, entity_id, 727, 0, "")
			else:
				ct = _pick_tincture_from_pool(pref_metals, METALS, world_seed, entity_id, 727, 0, "")
	elif division in PARTITION_DIVISIONS:
		# Secondary field shares class with primary (distinct!) so the opposite-class charge obeys RoT on BOTH halves!
		if f2 == "" or not (f2 in ALL_TINCTURES) or f2 == f1 or tincture_kind(f2) != tincture_kind(f1):
			if f1_is_metal:
				f2 = "argent" if f1 == "or" else "or"
			else:
				f2 = _pick_tincture_from_pool(pref_colours, COLOURS, world_seed, entity_id, 723, 0, f1)
		if ct == "" or not (ct in ALL_TINCTURES) or tincture_kind(ct) == tincture_kind(f1):
			if f1_is_metal:
				ct = _pick_tincture_from_pool(pref_colours, COLOURS, world_seed, entity_id, 729, 0, "")
			else:
				ct = _pick_tincture_from_pool(pref_metals, METALS, world_seed, entity_id, 729, 0, "")
	else:
		# Ordinary (chevron, bend, saltire, cross): ordinary is opposite class of field, charge is opposite class of ordinary!
		if f2 == "" or not (f2 in ALL_TINCTURES) or tincture_kind(f2) == tincture_kind(f1):
			if f1_is_metal:
				f2 = _pick_tincture_from_pool(pref_colours, COLOURS, world_seed, entity_id, 725, 0, "")
			else:
				f2 = _pick_tincture_from_pool(pref_metals, METALS, world_seed, entity_id, 725, 0, "")
		if ct == "" or not (ct in ALL_TINCTURES) or tincture_kind(ct) == tincture_kind(f2):
			if is_metal(f2):
				# Choose a vivid colour on the metallic ordinary (often same as field or contrasting colour)
				var use_field_col := RealmRng.draw_int_range(world_seed, entity_id, RealmRng.STREAM_WG_FACTIONS, 731, 0, 0, 99) < 42
				if use_field_col and not f1_is_metal:
					ct = f1
				else:
					ct = _pick_tincture_from_pool(pref_colours, COLOURS, world_seed, entity_id, 733, 0, "")
			else:
				ct = _pick_tincture_from_pool(pref_metals, METALS, world_seed, entity_id, 733, 0, "")

	var banner_shape := String(options.get("banner_shape", "")).strip_edges().to_lower()
	if banner_shape != "swallowtail" and banner_shape != "rectangular":
		var sh_roll := RealmRng.draw_int_range(world_seed, entity_id, RealmRng.STREAM_WG_FACTIONS, 739, 0, 0, 99)
		banner_shape = "swallowtail" if sh_roll < 68 else "rectangular"

	var rim_metal := "argent" if f1 == "or" else "or"
	var arms := {
		"version": 1,
		"world_seed": world_seed,
		"entity_id": entity_id,
		"entity_kind": String(options.get("entity_kind", "faction")),
		"entity_name": String(options.get("entity_name", "House #%d" % (entity_id & 0xFFFF))),
		"culture_id": cid,
		"division": division,
		"field_primary": f1,
		"field_secondary": f2,
		"ordinary_tincture": f2 if (division in ORDINARY_DIVISIONS) else "",
		"charge": charge,
		"charge_tincture": ct,
		"rim_metal": rim_metal,
		"banner_shape": banner_shape,
	}
	arms["blazon"] = format_blazon(arms)
	var val := validate_arms(arms)
	arms["rule_of_tincture_ok"] = bool(val["rule_of_tincture_ok"])
	arms["arms_hash"] = arms_digest(arms)
	return arms


static func _pick_tincture_from_pool(pref_pool: Array, fallback_pool: Array[String], world_seed: int, entity_id: int, key: int, n: int, exclude: String) -> String:
	var cands: Array[String] = []
	# 75% weight to culture's preferred tinctures, always falling back to full canonical pool for variety & safety
	for t_v in pref_pool:
		var ts := String(t_v)
		if ts in ALL_TINCTURES and ts != exclude and not (ts in cands):
			cands.append(ts)
	if cands.size() < 2:
		for ts: String in fallback_pool:
			if ts != exclude and not (ts in cands):
				cands.append(ts)
	if cands.is_empty():
		return fallback_pool[0]
	var idx := RealmRng.draw_int_range(world_seed, entity_id, RealmRng.STREAM_WG_FACTIONS, key, n, 0, cands.size() - 1)
	return cands[idx]


static func arms_digest(arms: Dictionary) -> String:
	return RealmRng.hash_variant([
		String(arms.get("culture_id", "")),
		String(arms.get("division", "")),
		String(arms.get("field_primary", "")),
		String(arms.get("field_secondary", "")),
		String(arms.get("charge", "")),
		String(arms.get("charge_tincture", "")),
		String(arms.get("rim_metal", "")),
		String(arms.get("banner_shape", "")),
		String(arms.get("blazon", "")),
	])


## Generates a deterministic coat of arms bound directly to a live `Chronicle` faction dictionary.
static func generate_for_faction(faction: Dictionary, world_seed: int, culture_id: String = "", extra: Dictionary = {}) -> Dictionary:
	var fid := int(faction.get("id", 1))
	var fname := String(faction.get("name", "Realm #%d" % int(faction.get("serial", fid & 0xFFFF))))
	var opts := extra.duplicate()
	opts["entity_kind"] = "faction"
	opts["entity_name"] = fname
	var arms := generate_arms(world_seed, fid, culture_id, opts)
	arms["faction_id"] = fid
	arms["faction_serial"] = int(faction.get("serial", 0))
	arms["leader_name"] = String(faction.get("leader_name", ""))
	return arms


## Generates coats of arms for all live `Chronicle` factions plus noble dynasties/houses.
## Guarantees unique entity IDs and deterministic sorted ordering.
static func generate_for_chronicle_entities(chronicle: Object, max_dynasties: int = 16, data_dir := "") -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_realms"):
		return {"ok": false, "error": "chronicle_unavailable", "factions": [], "dynasties": [], "all_arms": []}
	var wseed := int(chronicle.call(&"get_seed")) if chronicle.has_method(&"get_seed") else 1
	var realms_v: Variant = chronicle.call(&"get_realms")
	var realms: Array[Dictionary] = []
	if realms_v is Array:
		for rv in (realms_v as Array):
			if rv is Dictionary:
				realms.append(rv as Dictionary)
	realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))

	# Infer each realm's culture from its capital's SiteDescriptor when available
	var faction_arms: Array[Dictionary] = []
	var seen_ids := {}
	for r: Dictionary in realms:
		var fid := int(r.get("id", 0))
		if fid == 0 or seen_ids.has(fid):
			continue
		seen_ids[fid] = true
		var cid := ""
		var cap_id := int(r.get("capital", 0))
		if cap_id != 0 and chronicle.has_method(&"get_site_descriptor"):
			var sd_v: Variant = chronicle.call(&"get_site_descriptor", cap_id)
			if sd_v is Dictionary and (sd_v as Dictionary).has("culture"):
				cid = culture_id_from_index(int((sd_v as Dictionary)["culture"]), data_dir)
		var arms := generate_for_faction(r, wseed, cid, {"data_dir": data_dir})
		faction_arms.append(arms)

	# Generate noble dynasty arms from live Chronicle notables (rulers, nobles, officeholders)
	var dynasty_arms: Array[Dictionary] = []
	if chronicle.has_method(&"get_notables") and max_dynasties > 0:
		var nots_v: Variant = chronicle.call(&"get_notables", maxi(64, max_dynasties * 4))
		var nots: Array[Dictionary] = []
		if nots_v is Array:
			for nv in (nots_v as Array):
				if nv is Dictionary:
					nots.append(nv as Dictionary)
		nots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))

		var seen_surnames := {}
		for n: Dictionary in nots:
			if dynasty_arms.size() >= max_dynasties:
				break
			var pid := int(n.get("id", 0))
			if pid == 0 or seen_ids.has(pid):
				continue
			var pname := String(n.get("name", "")).strip_edges()
			if pname == "":
				continue
			var parts := pname.split(" ", false)
			var house_key := parts[-1] if parts.size() >= 2 else pname
			if seen_surnames.has(house_key):
				continue
			seen_surnames[house_key] = true
			seen_ids[pid] = true
			var cid := ""
			var res_id := int(n.get("residence", 0))
			if res_id != 0 and chronicle.has_method(&"get_site_descriptor"):
				var sd_v: Variant = chronicle.call(&"get_site_descriptor", res_id)
				if sd_v is Dictionary and (sd_v as Dictionary).has("culture"):
					cid = culture_id_from_index(int((sd_v as Dictionary)["culture"]), data_dir)
			var arms := generate_arms(wseed, pid, cid, {
				"data_dir": data_dir,
				"entity_kind": "dynasty",
				"entity_name": "House %s" % house_key,
			})
			arms["person_id"] = pid
			arms["founder_name"] = pname
			arms["role"] = String(n.get("role", ""))
			dynasty_arms.append(arms)

	var all_arms: Array[Dictionary] = []
	all_arms.append_array(faction_arms)
	all_arms.append_array(dynasty_arms)
	return {
		"ok": true,
		"world_seed": wseed,
		"factions": faction_arms,
		"dynasties": dynasty_arms,
		"all_arms": all_arms,
	}


# ===================================================================== Deterministic 2D Heater-Shield Renderer (128x152)

## Returns deterministic SHA-256 hex digest of an Image's raw pixel buffer + dimensions/format.
static func image_sha256(img: Image) -> String:
	if img == null or img.is_empty():
		return ""
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(("%dx%d:%d:" % [img.get_width(), img.get_height(), img.get_format()]).to_utf8_buffer())
	hc.update(img.get_data())
	return hc.finish().hex_encode()


## Pure-integer medieval heater-shield interior half-width (in scaled 1000x fixed-point pixels) at normalized y.
## Returns half-width in pixels * 1000, or -1 if outside vertical shield bounds.
static func _heater_half_width_fp(y: int, w: int, h: int) -> int:
	# Top margin: 7/152, bottom tip: 145/152
	var top_y := (h * 7) / 152
	var bot_y := (h * 145) / 152
	if y < top_y or y > bot_y:
		return -1
	var max_hw_fp := (w * 54 * 1000) / 128
	var curve_start_y := top_y + ((bot_y - top_y) * 41) / 100
	if y <= curve_start_y:
		# Subtle regal chief flare: 99% width at top edge widening to 100% at shoulder
		var t_top := (y - top_y) * 1000 / maxi(1, curve_start_y - top_y)
		var flare := 985 + (t_top * 15) / 1000
		return (max_hw_fp * flare) / 1000
	# Gothic ogival taper down to crisp medieval heater tip:
	# hw(u) = max_hw * (1 - u^2)^0.78 approximated strictly in integer fixed-point using smooth cubic/quadratic blend!
	var span := maxi(1, bot_y - curve_start_y)
	var u := ((y - curve_start_y) * 1000) / span  # 0..1000
	# Blend: 1 - (0.35*u^2 + 0.65*u^3) gives authentic pointed Gothic heater profile!
	var u2 := (u * u) / 1000
	var u3 := (u2 * u) / 1000
	var factor := 1000 - ((350 * u2 + 650 * u3) / 1000)
	if factor <= 0:
		return 0
	return (max_hw_fp * factor) / 1000


## Pure-integer division evaluator returning which tincture ("field_primary" or "field_secondary") occupies (nx, ny)
## where nx in [-1000, 1000] and ny in [0, 1000] across the shield interior.
static func _division_slot_at(division: String, nx: int, ny: int) -> int:
	# Returns 0 = field_primary, 1 = field_secondary / ordinary, 2 = ordinary hairline border
	match division:
		"plain":
			return 0
		"per_pale":
			return 0 if nx < 0 else 1
		"per_fess":
			return 0 if ny < 470 else 1
		"quarterly":
			var left := nx < 0
			var top := ny < 470
			return 0 if (left == top) else 1
		"chevron":
			# Generous bold medieval chevron centered so the charge sits 100% cleanly ON the chevron!
			var y_mid := 395 + (absi(nx) * 38) / 100
			var dist := absi(ny - y_mid)
			if dist <= 192:
				return 1
			if dist <= 208:
				return 2
			return 0
		"bend":
			# Diagonal band from dexter chief (top-left) to sinister base (bottom-right)
			var diag_d := absi((ny - 465) - (nx * 44) / 100)
			if diag_d <= 192:
				return 1
			if diag_d <= 208:
				return 2
			return 0
		"saltire":
			# St. Andrew's diagonal X crossing at (0, 465)
			var d1 := absi((ny - 465) - (nx * 44) / 100)
			var d2 := absi((ny - 465) + (nx * 44) / 100)
			var dm := mini(d1, d2)
			if dm <= 168:
				return 1
			if dm <= 184:
				return 2
			return 0
		"cross":
			# St. George's heraldic cross centered at (0, 455)
			var dx := absi(nx)
			var dy := absi(ny - 455)
			if dx <= 255 or dy <= 178:
				return 1
			if dx <= 275 or dy <= 194:
				return 2
			return 0
	return 0


## Samples the 24x24 hand-crafted charge glyph at integer coordinates (gx, gy).
## Returns 0 = empty, 1 = primary '#', 2 = highlight '+', 3 = shadow/detail '-'.
static func sample_charge_glyph(charge: String, gx: int, gy: int) -> int:
	if gx < 0 or gx >= CHARGE_RES or gy < 0 or gy >= CHARGE_RES:
		return 0
	var rows: Array = CHARGE_BITMAPS.get(charge, CHARGE_BITMAPS["lion"])
	var row_s: String = rows[gy]
	var ch := row_s.unicode_at(gx)
	if ch == 35:  # '#'
		return 1
	if ch == 43:  # '+'
		return 2
	if ch == 45:  # '-'
		return 3
	return 0


## Renders a crisp, deterministic medieval heater shield RGBA8 `Image` (default 128x152).
## Uses 100% pure integer arithmetic for bit-identical SHA-256 hashes across platforms.
static func render_shield_image(arms: Dictionary, width: int = SHIELD_W, height: int = SHIELD_H) -> Image:
	var w := maxi(32, width)
	var h := maxi(38, height)
	var px := PackedByteArray()
	px.resize(w * h * 4)
	px.fill(0)

	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "lion")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()
	var rim_m := String(arms.get("rim_metal", "or")).to_lower()
	var seed_salt := int(arms.get("entity_id", 1)) & 0x7FFFFFFF

	var s1: Dictionary = TINCTURE_SPEC.get(f1, TINCTURE_SPEC["azure"])
	var s2: Dictionary = TINCTURE_SPEC.get(f2, s1)
	var sc: Dictionary = TINCTURE_SPEC.get(ct, TINCTURE_SPEC["or"])
	var srim: Dictionary = TINCTURE_SPEC.get(rim_m, TINCTURE_SPEC["or"])

	var rgb1: Array = s1["rgb"]
	var rgb2: Array = s2["rgb"]
	var rgbc: Array = sc["rgb"]
	var rgbc_hi: Array = sc["rgb_light"]
	var rgbc_lo: Array = sc["rgb_dark"]
	var rrim: Array = srim["rgb"]
	var rrim_hi: Array = srim["rgb_light"]
	var rrim_lo: Array = srim["rgb_dark"]

	var cx_fp := (w * 1000) / 2
	var top_y := (h * 7) / 152
	var bot_y := (h * 145) / 152
	var rim_w_px := maxi(2, (w * 5) / 128)
	var outline_px := maxi(1, (w * 2) / 128)
	var inner_top := top_y + rim_w_px + outline_px
	var inner_bot := bot_y - rim_w_px - outline_px
	var inner_h := maxi(1, inner_bot - inner_top)
	var max_inner_hw_fp := maxi(1000, ((w * 54) / 128 - rim_w_px - outline_px) * 1000)

	# Charge bounding box: generous on plain/partitions, snugly fitted on ordinaries so it sits 100% cleanly ON the ordinary!
	var is_ord := div in ORDINARY_DIVISIONS
	var ch_size := (w * 42) / 128 if is_ord else (w * 64) / 128
	var ch_cy := inner_top + (inner_h * 455) / 1000
	if div == "chevron":
		ch_cy = inner_top + (inner_h * 448) / 1000
		ch_size = (w * 34) / 128
	elif div == "bend":
		ch_cy = inner_top + (inner_h * 465) / 1000
		ch_size = (w * 38) / 128
	elif div == "saltire":
		ch_cy = inner_top + (inner_h * 465) / 1000
		ch_size = (w * 36) / 128
	elif div == "cross":
		ch_cy = inner_top + (inner_h * 455) / 1000
		ch_size = (w * 44) / 128
	else:
		ch_cy = inner_top + (inner_h * 430) / 1000
	var ch_x0 := (w - ch_size) / 2
	var ch_y0 := ch_cy - ch_size / 2

	# Precompute pixel-space charge mask + 1px dark contrast halo for razor-sharp heraldic engraving!
	var ch_buf := PackedByteArray()
	ch_buf.resize(ch_size * ch_size)
	ch_buf.fill(0)
	for py in ch_size:
		var gy := (py * CHARGE_RES) / maxi(1, ch_size)
		for px_i in ch_size:
			var gx := (px_i * CHARGE_RES) / maxi(1, ch_size)
			ch_buf[py * ch_size + px_i] = sample_charge_glyph(ch, gx, gy)

	for y in range(h):
		var hw_fp := _heater_half_width_fp(y, w, h)
		if hw_fp < 0:
			continue
		var dy_top := y - top_y
		var dy_bot := bot_y - y
		for x in range(w):
			var dx_fp := absi((x * 1000 + 500) - cx_fp)
			if dx_fp > hw_fp:
				continue

			# Signed distance inside outer shield edge (in millipixels)
			var edge_x_fp := hw_fp - dx_fp
			var edge_y_fp := mini(dy_top, dy_bot) * 1000
			var edge_fp := mini(edge_x_fp, edge_y_fp)

			var r := 0
			var g := 0
			var b := 0
			var a := 255

			var outer_lim := outline_px * 1000
			var rim_lim := (outline_px + rim_w_px) * 1000
			var inner_line_lim := (outline_px + rim_w_px + 1) * 1000

			if edge_fp < outer_lim:
				# Crisp dark wrought-iron silhouette edge
				r = 24
				g = 20
				b = 18
			elif edge_fp < rim_lim:
				# Beveled metallic heater-shield rim (lit top-left, shaded bottom-right)
				var is_hi := ((x * 2 < w) and (y * 2 < h + 20)) or (dy_top < rim_w_px + outline_px)
				var is_mid := edge_fp > (outer_lim + (rim_w_px * 350)) and edge_fp < (rim_lim - (rim_w_px * 300))
				var base_r: Array = rrim if is_mid else (rrim_hi if is_hi else rrim_lo)
				r = int(base_r[0])
				g = int(base_r[1])
				b = int(base_r[2])
				# Tiny decorative medieval rivets along chief corners & flanks
				if (y == top_y + outline_px + rim_w_px / 2) and (x == (w * 15) / 128 or x == w - 1 - (w * 15) / 128 or x == w / 2):
					r = mini(255, int(rrim_hi[0]) + 18)
					g = mini(255, int(rrim_hi[1]) + 18)
					b = mini(255, int(rrim_hi[2]) + 18)
			elif edge_fp < inner_line_lim:
				# Recessed dark bezel groove separating rim from heraldic enamel field
				r = 34
				g = 28
				b = 24
			else:
				# Heraldic field + division + charge!
				var nx := (((x * 1000 + 500) - cx_fp) * 1000) / max_inner_hw_fp
				var ny := ((y - inner_top) * 1000) / inner_h
				var slot := _division_slot_at(div, nx, ny)
				var base_rgb: Array = rgb1 if slot == 0 else rgb2
				r = int(base_rgb[0])
				g = int(base_rgb[1])
				b = int(base_rgb[2])
				if slot == 2:
					# Subtle engraved seam bordering an ordinary
					r = (r * 62) / 100
					g = (g * 62) / 100
					b = (b * 62) / 100

				# Overlay centered charge silhouette with crisp 1px contrast ink contour
				var lx := x - ch_x0
				var ly := y - ch_y0
				if lx >= -1 and lx <= ch_size and ly >= -1 and ly <= ch_size:
					var cv := 0
					if lx >= 0 and lx < ch_size and ly >= 0 and ly < ch_size:
						cv = ch_buf[ly * ch_size + lx]
					if cv > 0:
						if cv == 1:
							r = int(rgbc[0]); g = int(rgbc[1]); b = int(rgbc[2])
						elif cv == 2:
							r = int(rgbc_hi[0]); g = int(rgbc_hi[1]); b = int(rgbc_hi[2])
						else:
							r = int(rgbc_lo[0]); g = int(rgbc_lo[1]); b = int(rgbc_lo[2])
					else:
						# Check 4-neighbors for crisp 1px heraldic contour edge
						var adj := false
						if lx > 0 and lx <= ch_size and ly >= 0 and ly < ch_size and ch_buf[ly * ch_size + (lx - 1)] > 0:
							adj = true
						elif lx >= -1 and lx + 1 < ch_size and ly >= 0 and ly < ch_size and ch_buf[ly * ch_size + (lx + 1)] > 0:
							adj = true
						elif ly > 0 and ly <= ch_size and lx >= 0 and lx < ch_size and ch_buf[(ly - 1) * ch_size + lx] > 0:
							adj = true
						elif ly >= -1 and ly + 1 < ch_size and lx >= 0 and lx < ch_size and ch_buf[(ly + 1) * ch_size + lx] > 0:
							adj = true
						if adj:
							# Dark ink outline unless background is sable (then subtle antique bronze-slate trim)
							var bg_luma := (r * 30 + g * 59 + b * 11) / 100
							if bg_luma < 44:
								r = mini(255, (int(rgbc_lo[0]) * 55 + r * 45) / 100)
								g = mini(255, (int(rgbc_lo[1]) * 55 + g * 45) / 100)
								b = mini(255, (int(rgbc_lo[2]) * 55 + b * 45) / 100)
							else:
								r = (r * 34) / 100
								g = (g * 34) / 100
								b = (b * 34) / 100

				# Gentle medieval convex heater-shield lighting sheen (pure integer, deterministic!)
				# Top-left highlight, subtle bottom-right curvature shade, plus delicate inner rim AO
				var shade_pct := 100
				if nx < -150 and ny < 520:
					shade_pct += ((-150 - nx) * (520 - ny)) / 52000  # up to +8% warm specular lift
				if nx > 220:
					shade_pct -= ((nx - 220) * 14) / 780             # gentle dexter/sinister curvature
				if ny > 620:
					shade_pct -= ((ny - 620) * 12) / 380             # lower point curvature
				if edge_fp < inner_line_lim + 2600:
					shade_pct -= 9                                   # inner rim ambient shadow
				# Subtle brushed enamel micro-grain (+/- 2%) via deterministic integer hash
				var grain_h := ((x * 73856093) ^ (y * 19349663) ^ (seed_salt * 83492791)) & 15
				shade_pct += (grain_h % 5) - 2

				r = clampi((r * shade_pct) / 100, 0, 255)
				g = clampi((g * shade_pct) / 100, 0, 255)
				b = clampi((b * shade_pct) / 100, 0, 255)

			var off := (y * w + x) * 4
			px[off] = r
			px[off + 1] = g
			px[off + 2] = b
			px[off + 3] = a

	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, px)


static func render_shield_texture(arms: Dictionary, width: int = SHIELD_W, height: int = SHIELD_H) -> ImageTexture:
	var img := render_shield_image(arms, width, height)
	return ImageTexture.create_from_image(img)


static func render_shield_bundle(arms: Dictionary, width: int = SHIELD_W, height: int = SHIELD_H, make_texture: bool = false) -> Dictionary:
	var img := render_shield_image(arms, width, height)
	var sha := image_sha256(img)
	return {
		"image": img,
		"texture": ImageTexture.create_from_image(img) if make_texture else null,
		"sha256": sha,
		"width": img.get_width(),
		"height": img.get_height(),
		"blazon": String(arms.get("blazon", "")),
	}


# ===================================================================== 3D Voxel Wall-Banner & Standard Builder

## Creates a compact deterministic 8-bit `VoxelPalette` (strictly < 60 / 255 entries) with
## matte non-swaying heraldic cloth groups (`sway == 0.0`, `glow == false`, `Surface.CLOTH`)
## per `docs/STYLE_RULES.md §3.4`, plus coursed ashlar stone, wrought iron & gilded finials.
static func make_heraldry_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"heraldry"
	# Stone masonry & floor flags (Surface.STONE, zero sway)
	pal.register_group(&"ashlar", ["#9a9286", "#8a8276", "#7a7268", "#a49c8e"], 0.0, false, VoxelPalette.Surface.STONE)
	pal.register_group(&"mortar", ["#524d46"], 0.0, false, VoxelPalette.Surface.STONE)
	pal.register_group(&"dstone", ["#4c4844", "#5c5750", "#3e3a36"], 0.0, false, VoxelPalette.Surface.STONE)
	pal.register_group(&"cobble", ["#6e6a62", "#7e7a70", "#5e5a54"], 0.0, false, VoxelPalette.Surface.STONE)
	# Timber, iron brackets & gilded finials (zero sway)
	pal.register_group(&"oak", ["#5e4630", "#4c3826", "#3c2c1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	pal.register_group(&"doak", ["#3e2c1e", "#30221a", "#241a12"], 0.0, false, VoxelPalette.Surface.WOOD)
	pal.register_group(&"iron", ["#383a3e", "#4c4e54", "#26282c"], 0.0, false, VoxelPalette.Surface.METAL)
	pal.register_group(&"brass", ["#886420", "#b88c34", "#d8b050"], 0.0, false, VoxelPalette.Surface.METAL)
	pal.register_group(&"gold", ["#b68a1e", "#e4b838", "#fae07c"], 0.0, false, VoxelPalette.Surface.METAL)
	# Optional small sconce flame core (glow only for hall sconces, never on banner cloth!)
	pal.register_group(&"ember", ["#ff8028", "#ffd468"], 0.0, true, VoxelPalette.Surface.MATTE)
	# All 7 canonical medieval heraldic tincture cloths — STRICTLY matte non-swaying CLOTH (STYLE_RULES §3.4)!
	for t: String in ALL_TINCTURES:
		var spec: Dictionary = TINCTURE_SPEC[t]
		var gname: StringName = spec["palette_group"]
		pal.register_group(
			gname,
			[String(spec["hex"]), String(spec["light"]), String(spec["dark"])],
			0.0,
			false,
			VoxelPalette.Surface.CLOTH
		)
	# Woven gold/silver banner fringe & tapestry braid (matte non-swaying CLOTH!)
	pal.register_group(&"her_fringe", ["#cfa22c", "#ebd064", "#987216"], 0.0, false, VoxelPalette.Surface.CLOTH)
	return pal


static func _quantize_facing(raw: Variant) -> Vector3i:
	if raw is Vector3i:
		var v: Vector3i = raw
		if absi(v.x) >= absi(v.z) and v.x != 0:
			return Vector3i(signi(v.x), 0, 0)
		if v.z != 0:
			return Vector3i(0, 0, signi(v.z))
	elif raw is Vector3:
		var vf: Vector3 = raw
		if absf(vf.x) >= absf(vf.z) and absf(vf.x) > 0.01:
			return Vector3i(1 if vf.x > 0.0 else -1, 0, 0)
		if absf(vf.z) > 0.01:
			return Vector3i(0, 0, 1 if vf.z > 0.0 else -1)
	return Vector3i(0, 0, 1)


static func _palette_entry_count(pal: VoxelPalette) -> int:
	var entries: Array = pal.get("_entries")
	return maxi(0, entries.size() - 1)


static func _audit_banner_cloth_palette(pal: VoxelPalette) -> Dictionary:
	var entries: Array = pal.get("_entries")
	var cloth_ids: Array[int] = []
	var sway_violations := 0
	var glow_violations := 0
	var surface_violations := 0
	var cloth_groups: Array[StringName] = [&"her_fringe"]
	for t: String in ALL_TINCTURES:
		cloth_groups.append((TINCTURE_SPEC[t] as Dictionary)["palette_group"] as StringName)
	for gn: StringName in cloth_groups:
		if not pal.groups.has(gn):
			continue
		for id_v in (pal.groups[gn] as Array):
			var id := int(id_v)
			cloth_ids.append(id)
			var e: Array = entries[id]
			if absf(float(e[1])) > 0.0001:
				sway_violations += 1
			if bool(e[2]):
				glow_violations += 1
			if int(e[3]) != VoxelPalette.Surface.CLOTH:
				surface_violations += 1
	return {
		"ok": sway_violations == 0 and glow_violations == 0 and surface_violations == 0 and _palette_entry_count(pal) < 255,
		"palette_size": _palette_entry_count(pal),
		"cloth_id_count": cloth_ids.size(),
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
	}


## Builds a real 3D `VoxelVolume` wall-hung swallowtail/rectangular heraldic banner & iron bracket pole
## (or freestanding standard pole when `options["mount_mode"] == "standard"`) grounded on an ashlar wall/plinth.
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents)
##   - 4-way cardinal facing (+Z, +X, -Z, -X)
##   - Compact 8-bit palette strictly < 255 entries
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, STYLE_RULES §3.4)
##   - Mirrors the exact same division, tinctures, and 3D-appliqué charge as the 2D heater shield!
static func build_voxel_banner(arms: Dictionary, world: VoxelVolume, origin: Vector3i, options: Dictionary = {}) -> Dictionary:
	if not is_instance_valid(world):
		return {"ok": false, "error": "null_voxel_volume"}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	var facing := _quantize_facing(options.get("facing", Vector3i(0, 0, 1)))
	var mount_mode := String(options.get("mount_mode", "wall_banner")).strip_edges().to_lower()
	var banner_shape := String(options.get("banner_shape", arms.get("banner_shape", "swallowtail"))).strip_edges().to_lower()
	if banner_shape != "swallowtail" and banner_shape != "rectangular":
		banner_shape = "swallowtail"

	var canon_lot := BANNER_LOT_SIZE
	var dest_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var pal := make_heraldry_palette()
	pal.apply_to(world)
	var pal_audit := _audit_banner_cloth_palette(pal)

	# Clear destination lot cleanly
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	# Build canonically facing +Z, then blit/rotate if facing != +Z
	var stage_vol: VoxelVolume = world
	var s_origin: Vector3i = origin
	var need_stage := facing != Vector3i(0, 0, 1)
	if need_stage:
		var pad := 4
		s_origin = Vector3i(pad, BANNER_PAD_DEPTH, pad)
		stage_vol = VoxelVolume.new()
		stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + BANNER_PAD_DEPTH + 4, canon_lot.z + pad * 2))
		pal.apply_to(stage_vol)

	_build_banner_canonical(stage_vol, s_origin, canon_lot, pal, arms, mount_mode, banner_shape)

	if need_stage:
		_blit_rotated_lot(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, BANNER_PAD_DEPTH)

	var lot_hash := _hash_lot(world, origin, dest_lot, BANNER_PAD_DEPTH)
	return {
		"ok": true,
		"volume": world,
		"palette": pal,
		"palette_size": int(pal_audit["palette_size"]),
		"palette_audit": pal_audit,
		"lot_origin": origin,
		"lot_size": dest_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": BANNER_PAD_DEPTH,
		"ground_y": origin.y - 1,
		"facing": facing,
		"mount_mode": mount_mode,
		"banner_shape": banner_shape,
		"arms_hash": String(arms.get("arms_hash", arms_digest(arms))),
		"blazon": String(arms.get("blazon", format_blazon(arms))),
		"hash": lot_hash,
	}


static func _build_banner_canonical(vol: VoxelVolume, o: Vector3i, lot: Vector3i, pal: VoxelPalette, arms: Dictionary, mount_mode: String, banner_shape: String) -> void:
	# 1. Grounded ashlar/flagstone foundation pad (y = o.y - BANNER_PAD_DEPTH .. o.y - 1)
	for y in range(o.y - BANNER_PAD_DEPTH, o.y):
		for z in range(o.z, o.z + lot.z):
			for x in range(o.x, o.x + lot.x):
				var cid: int = pal.pick(&"dstone", x, y, z) if y < o.y - 1 else Masonry.ashlar(pal, x, 2, z, &"cobble")
				vol.set_voxel(x, y, z, cid)

	if mount_mode == "standard":
		# Freestanding royal standard on a stepped ashlar stone plinth + stout oak/iron mast!
		for y in range(o.y, o.y + 5):
			var inset := 0 if y < o.y + 3 else 2
			for z in range(o.z + 5 + inset, o.z + 15 - inset):
				for x in range(o.x + 12 + inset, o.x + 24 - inset):
					vol.set_voxel(x, y, z, Masonry.ashlar(pal, x, y, z, &"ashlar"))
		# Vertical oak mast bound with iron bands rising cleanly from plinth to golden spearhead finial!
		for y in range(o.y + 5, o.y + 50):
			for dz in range(9, 11):
				for dx in range(17, 19):
					var is_band := (y == o.y + 12 or y == o.y + 28 or y == o.y + 44 or y == o.y + 45)
					var vid: int = pal.groups[&"iron"][0] if is_band else pal.pick(&"oak", dx, y, dz)
					vol.set_voxel(o.x + dx, y, o.z + dz, vid)
		# Golden spearhead finial atop mast
		for y in range(o.y + 50, o.y + 53):
			vol.set_voxel(o.x + 17, y, o.z + 9, pal.groups[&"gold"][1])
			vol.set_voxel(o.x + 18, y, o.z + 9, pal.groups[&"gold"][1])
			vol.set_voxel(o.x + 17, y, o.z + 10, pal.groups[&"gold"][0])
			vol.set_voxel(o.x + 18, y, o.z + 10, pal.groups[&"gold"][0])
		# Crossbar + banner attached to front of mast (z = 11..12)
		_paint_banner_assembly(vol, o, pal, arms, banner_shape, 11, false)
		return

	# Default: "wall_banner" — Coursed ashlar castle wall slab (z = 0..4, y = 0..52) with dado plinth & top cornice!
	for y in range(o.y, o.y + 52):
		var z_front := 6 if (y < o.y + 5 or y >= o.y + 49) else 5
		for z in range(o.z, o.z + z_front):
			for x in range(o.x, o.x + lot.x):
				var vid := Masonry.ashlar(pal, x, y, z, &"ashlar")
				if y == o.y + 5 or y == o.y + 49:
					vid = pal.groups[&"dstone"][0]
				vol.set_voxel(x, y, z, vid)

	# Wall-mounted wrought-iron brackets, crossbar, finials, rings & 3D embroidered heraldic banner!
	_paint_banner_assembly(vol, o, pal, arms, banner_shape, 10, true)


## Stamps a complete wall-mounted banner + iron bracket pole + gilded finials + embroidered cloth into `vol`
## at local anchor `o` (width 36, height 54, cloth plane at `z_cloth`).
static func _paint_banner_assembly(vol: VoxelVolume, o: Vector3i, pal: VoxelPalette, arms: Dictionary, banner_shape: String, z_cloth: int, with_wall_brackets: bool) -> void:
	var iron_dark: int = pal.groups[&"iron"][2]
	var iron_mid: int = pal.groups[&"iron"][0]
	var iron_hi: int = pal.groups[&"iron"][1]
	var gold_mid: int = pal.groups[&"gold"][1]
	var gold_hi: int = pal.groups[&"gold"][2]
	var brass_mid: int = pal.groups[&"brass"][1]

	var bar_y := o.y + 45

	if with_wall_brackets:
		# Two heavy wrought-iron wall mounting plates & projecting bracket arms at lx = 7 and lx = 28
		for bx: int in [7, 28]:
			# Wall anchor rosette plate (z = 5)
			for dy in range(-2, 3):
				for dx in range(-1, 2):
					vol.set_voxel(o.x + bx + dx, bar_y + dy, o.z + 5, iron_dark)
			# Horizontal projecting iron arm (z = 5 .. z_cloth)
			for z in range(5, z_cloth + 1):
				vol.set_voxel(o.x + bx, bar_y, o.z + z, iron_mid)
				vol.set_voxel(o.x + bx, bar_y + 1, o.z + z, iron_hi)
			# Diagonal forged iron knee brace underneath arm (connects cleanly to wall!)
			vol.set_voxel(o.x + bx, bar_y - 1, o.z + 6, iron_dark)
			vol.set_voxel(o.x + bx, bar_y - 1, o.z + 7, iron_mid)
			vol.set_voxel(o.x + bx, bar_y - 2, o.z + 6, iron_dark)

	# Horizontal crossbar pole (lx = 3..32) + decorative gold/brass finials (lx = 1..2 & 33..34)
	for lx in range(3, 33):
		vol.set_voxel(o.x + lx, bar_y, o.z + z_cloth, iron_mid)
		vol.set_voxel(o.x + lx, bar_y + 1, o.z + z_cloth, iron_hi)
		vol.set_voxel(o.x + lx, bar_y, o.z + z_cloth - 1, iron_dark)
	# Gilded finials on both ends
	for lx: int in [2, 33]:
		vol.set_voxel(o.x + lx, bar_y, o.z + z_cloth, gold_mid)
		vol.set_voxel(o.x + lx, bar_y + 1, o.z + z_cloth, gold_hi)
		vol.set_voxel(o.x + lx, bar_y - 1, o.z + z_cloth, brass_mid)
		vol.set_voxel(o.x + lx, bar_y + 2, o.z + z_cloth, brass_mid)
	for lx: int in [1, 34]:
		vol.set_voxel(o.x + lx, bar_y, o.z + z_cloth, gold_hi)
		vol.set_voxel(o.x + lx, bar_y + 1, o.z + z_cloth, gold_hi)

	# Brass hanging rings connecting crossbar (bar_y) to banner top hem (o.y + 43)
	for lx: int in [7, 12, 17, 18, 23, 28]:
		vol.set_voxel(o.x + lx, bar_y - 1, o.z + z_cloth, brass_mid)
		vol.set_voxel(o.x + lx, bar_y - 1, o.z + z_cloth - 1, iron_dark)

	# Banner Cloth: width = 23 voxels (lx = 6..28), height = 35 voxels (ly = 9..43)
	# Strictly matte non-swaying cloth (Surface.CLOTH, sway=0.0, glow=false)!
	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "lion")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: Array = pal.groups[(TINCTURE_SPEC.get(f1, TINCTURE_SPEC["azure"]) as Dictionary)["palette_group"]]
	var g2: Array = pal.groups[(TINCTURE_SPEC.get(f2, TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]]
	var gc: Array = pal.groups[(TINCTURE_SPEC.get(ct, TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]]
	var gf: Array = pal.groups[&"her_fringe"]

	var bx0 := 6
	var bw := 23   # lx = 6..28
	var by_top := 43
	var by_bot := 9
	var bh := by_top - by_bot + 1  # 35 voxels tall (top 26 = heraldic field, bottom 9 = swallowtail/fringe!)

	# Charge projection window inside the banner field (tailored cleanly per ordinary so charges never spill off!)
	var is_ord := div in ORDINARY_DIVISIONS
	var ch_w := 17
	var ch_h := 17
	var ch_v0 := 5
	if div == "chevron":
		ch_w = 10
		ch_h = 10
		ch_v0 = 9
	elif div == "cross":
		ch_w = 15
		ch_h = 15
		ch_v0 = 6
	elif is_ord:
		ch_w = 13
		ch_h = 13
		ch_v0 = 7
	var ch_u0 := (bw - ch_w) / 2

	for ly in range(by_bot, by_top + 1):
		var v := by_top - ly  # 0 at top hem -> 34 at bottom tip
		for u in range(bw):
			var lx := bx0 + u
			# Swallowtail notch geometry at bottom (v = 26..34): crisp symmetric V-cutout in center!
			var notch_dist := absi(u - 11)
			if banner_shape == "swallowtail":
				# At v=34 (bottom), only outer tips (notch_dist >= 8) remain; tapers cleanly to solid at v=25!
				var min_keep_dist := v - 26
				if min_keep_dist > 0 and notch_dist < min_keep_dist:
					continue

			# Subtle static sculptural vertical cloth fold (z_off = 0 or +1 along smooth vertical pleats)
			var pleat := 1 if (u == 4 or u == 5 or u == 17 or u == 18) else 0
			var z_b := o.z + z_cloth + pleat

			# Check fringe & woven gold border trim
			var is_bottom_edge := (ly == by_bot)
			if banner_shape == "swallowtail" and (v >= 26) and (notch_dist == v - 26):
				is_bottom_edge = true
			var is_top_or_side_trim := (v == 0 or u == 0 or u == bw - 1)

			var front_id: int
			var back_id: int
			var proud_charge := false

			if is_bottom_edge:
				# Woven gold tassel fringe (alternating gold shades for rich craft detail!)
				front_id = int(gf[1]) if (u % 2 == 0) else int(gf[0])
				back_id = int(gf[2])
			elif is_top_or_side_trim:
				# Tapestry hem trim
				front_id = int(gf[0]) if (v % 2 == 0 or u == 0 or u == bw - 1) else int(gf[2])
				back_id = int(gf[2])
			else:
				# Evaluate exact same division geometry as 2D shield!
				var nx := ((u - 11) * 1000) / 10
				var ny := (v * 1000) / 27
				var slot := _division_slot_at(div, nx, ny)
				var fg: Array = g1 if slot == 0 else g2
				# Subtle vertical weave / pleat shading (STYLE_RULES §3.2 J1: jitter darker only!)
				var shade_idx := 0
				if pleat == 1:
					shade_idx = 1  # caught light on raised vertical cloth fold
				elif (u == 3 or u == 6 or u == 16 or u == 19) or (slot == 2):
					shade_idx = 2  # shadowed pleat trough / ordinary seam
				front_id = int(fg[shade_idx])
				back_id = int(fg[2])

				# Mirror the exact same charge, stepped 1 voxel proud as embroidered goldwork/appliqué!
				var cu := u - ch_u0
				var cv_i := v - ch_v0
				if cu >= 0 and cu < ch_w and cv_i >= 0 and cv_i < ch_h:
					var gx := (cu * CHARGE_RES) / ch_w
					var gy := (cv_i * CHARGE_RES) / ch_h
					var sample := sample_charge_glyph(ch, gx, gy)
					if sample > 0:
						var c_shade := 0 if sample == 1 else (1 if sample == 2 else 2)
						front_id = int(gc[c_shade])
						proud_charge = true

			# Back cloth layer (connects cleanly across pleats so ZERO floaters even at pleat transitions!)
			var wy := o.y + ly
			vol.set_voxel(o.x + lx, wy, o.z + z_cloth - 1, back_id)
			vol.set_voxel(o.x + lx, wy, o.z + z_cloth, front_id if pleat == 0 else back_id)
			if pleat == 1:
				vol.set_voxel(o.x + lx, wy, z_b, front_id)
			if proud_charge:
				# 1-voxel proud embroidered heraldic relief directly backed by the cloth voxel!
				vol.set_voxel(o.x + lx, wy, z_b + 1, front_id)


## Builds a grand multi-banner Castle Great Hall Ashlar Wall gallery (4 side-by-side banners mounted
## between stone pilasters with warm glowing iron wall sconces and flagstone floor) for Forward+ showcases!
static func build_great_hall_banner_gallery(arms_list: Array, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	var count := clampi(arms_list.size(), 1, 6)
	var bay_w := 42
	var wall_w := count * bay_w + 10
	var wall_h := 58
	var hall_d := 34
	var lot := Vector3i(wall_w, wall_h, hall_d)

	var pal := make_heraldry_palette()
	pal.apply_to(world)
	var pal_audit := _audit_banner_cloth_palette(pal)

	# 1. Grounded flagstone floor pad
	for y in range(origin.y - BANNER_PAD_DEPTH, origin.y):
		for z in range(origin.z, origin.z + lot.z):
			for x in range(origin.x, origin.x + lot.x):
				var is_seam := (posmod(x, 10) == 0 or posmod(z, 10) == 0)
				var vid: int = pal.groups[&"mortar"][0] if (y == origin.y - 1 and is_seam) else Masonry.ashlar(pal, x, 2, z, &"cobble")
				if y < origin.y - 1:
					vid = pal.pick(&"dstone", x, y, z)
				world.set_voxel(x, y, z, vid)

	# 2. Continuous grand coursed ashlar castle hall wall (z = 0..5) with dado plinth & carved oak timber cornice!
	for y in range(origin.y, origin.y + wall_h - 2):
		var z_front := 7 if (y < origin.y + 6) else 5
		for z in range(origin.z, origin.z + z_front):
			for x in range(origin.x, origin.x + lot.x):
				var vid := Masonry.ashlar(pal, x, y, z, &"ashlar")
				if y == origin.y + 6:
					vid = pal.groups[&"dstone"][0]
				world.set_voxel(x, y, z, vid)
	# Heavy dark-oak ceiling cornice beam & corbels along the top of the hall wall
	for y in range(origin.y + wall_h - 5, origin.y + wall_h):
		var z_beam := 9 if y >= origin.y + wall_h - 3 else 7
		for z in range(origin.z, origin.z + z_beam):
			for x in range(origin.x, origin.x + lot.x):
				world.set_voxel(x, y, z, pal.pick(&"doak", x, y, z))

	# 3. Engaged stone pilasters framing each banner bay + warm wrought-iron wall torches!
	var lights: Array[Dictionary] = []
	for pi in range(count + 1):
		var px0 := origin.x + 2 + pi * bay_w
		for y in range(origin.y, origin.y + wall_h - 5):
			for z in range(origin.z + 5, origin.z + 9):
				for x in range(px0, px0 + 6):
					# Chamfer front outer corners of pilasters (STYLE_RULES D12)
					if z == origin.z + 8 and (x == px0 or x == px0 + 5):
						continue
					var vid := Masonry.ashlar(pal, x, y, z, &"ashlar")
					if y == origin.y + 6 or y == origin.y + wall_h - 6:
						vid = pal.groups[&"dstone"][1]
					world.set_voxel(x, y, z, vid)
		# Ornate wrought-iron wall torch sconce mounted on each pilaster!
		var tx := px0 + 2
		var ty := origin.y + 28
		var tz := origin.z + 9
		for dz in range(0, 4):
			world.set_voxel(tx, ty, tz + dz, pal.groups[&"iron"][0])
			world.set_voxel(tx + 1, ty, tz + dz, pal.groups[&"iron"][0])
		world.set_voxel(tx, ty - 1, tz + 1, pal.groups[&"iron"][2])
		world.set_voxel(tx + 1, ty - 1, tz + 1, pal.groups[&"iron"][2])
		for dy in range(1, 5):
			world.set_voxel(tx, ty + dy, tz + 3, pal.groups[&"iron"][1])
			world.set_voxel(tx + 1, ty + dy, tz + 3, pal.groups[&"iron"][1])
		# Glowing ember core inside torch cup (STYLE_RULES §3.4: small light-bearing core!)
		world.set_voxel(tx, ty + 5, tz + 3, pal.groups[&"ember"][0])
		world.set_voxel(tx + 1, ty + 5, tz + 3, pal.groups[&"ember"][1])
		world.set_voxel(tx, ty + 6, tz + 3, pal.groups[&"ember"][1])
		lights.append({
			"pos": Vector3(float(tx) + 0.5, float(ty + 6), float(tz + 5)),
			"kind": &"TORCH",
			"energy": 1.65,
			"range": 6.8,
		})

	# 4. Mount each faction's 3D heraldic banner cleanly centered in its own ashlar bay!
	for i in count:
		var arms: Dictionary = arms_list[i]
		var b_shape := String(arms.get("banner_shape", "swallowtail"))
		var b_origin := Vector3i(origin.x + 8 + i * bay_w, origin.y, origin.z)
		_paint_banner_assembly(world, b_origin, pal, arms, b_shape, 10, true)

	return {
		"ok": true,
		"volume": world,
		"palette": pal,
		"palette_size": int(pal_audit["palette_size"]),
		"palette_audit": pal_audit,
		"lot_origin": origin,
		"lot_size": lot,
		"ground_pad_depth": BANNER_PAD_DEPTH,
		"ground_y": origin.y - 1,
		"lights": lights,
		"banner_count": count,
		"hash": _hash_lot(world, origin, lot, BANNER_PAD_DEPTH),
	}


static func _blit_rotated_lot(src_vol: VoxelVolume, src_o: Vector3i, canon_lot: Vector3i, dst_vol: VoxelVolume, dst_o: Vector3i, dest_lot: Vector3i, facing: Vector3i, pad_depth: int) -> void:
	var ssz := src_vol.get_size()
	var sdata := src_vol.get_data()
	var dsz := dst_vol.get_size()
	for ly in range(-pad_depth, canon_lot.y):
		var sy := src_o.y + ly
		var dy := dst_o.y + ly
		if sy < 0 or sy >= ssz.y or dy < 0 or dy >= dsz.y:
			continue
		var sy_row := sy * ssz.z
		for lz in range(canon_lot.z):
			var sz := src_o.z + lz
			if sz < 0 or sz >= ssz.z:
				continue
			var s_base := ssz.x * (sz + sy_row)
			for lx in range(canon_lot.x):
				var sx := src_o.x + lx
				if sx < 0 or sx >= ssz.x:
					continue
				var vid := int(sdata[sx + s_base])
				if vid == 0:
					continue
				var rx := lx
				var rz := lz
				if facing == Vector3i(1, 0, 0):
					rx = lz
					rz = canon_lot.x - 1 - lx
				elif facing == Vector3i(0, 0, -1):
					rx = canon_lot.x - 1 - lx
					rz = canon_lot.z - 1 - lz
				elif facing == Vector3i(-1, 0, 0):
					rx = canon_lot.z - 1 - lz
					rz = lx
				if rx >= 0 and rx < dest_lot.x and rz >= 0 and rz < dest_lot.z:
					var dx := dst_o.x + rx
					var dz := dst_o.z + rz
					if dx >= 0 and dx < dsz.x and dz >= 0 and dz < dsz.z:
						dst_vol.set_voxel(dx, dy, dz, vid)


static func _hash_lot(vol: VoxelVolume, origin: Vector3i, lot: Vector3i, pad_depth: int) -> String:
	var vsz := vol.get_size()
	var data := vol.get_data()
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(("%d,%d,%d:" % [lot.x, lot.y, lot.z]).to_utf8_buffer())
	var row_buf := PackedByteArray()
	row_buf.resize(lot.x)
	for y in range(origin.y - pad_depth, origin.y + lot.y):
		var vy := y * vsz.z
		for z in range(origin.z, origin.z + lot.z):
			var base := vsz.x * (z + vy) + origin.x
			for lx in range(lot.x):
				row_buf[lx] = data[base + lx]
			hc.update(row_buf)
	return hc.finish().hex_encode()


# ===================================================================== Lossless State Dict Helpers (save_audit safe)

static func export_arms_dict(arms: Dictionary) -> Dictionary:
	return RealmRng.encode_json_safe({
		"version": 1,
		"world_seed": int(arms.get("world_seed", 0)),
		"entity_id": int(arms.get("entity_id", 0)),
		"entity_kind": String(arms.get("entity_kind", "faction")),
		"entity_name": String(arms.get("entity_name", "")),
		"culture_id": String(arms.get("culture_id", "")),
		"division": String(arms.get("division", "plain")),
		"field_primary": String(arms.get("field_primary", "azure")),
		"field_secondary": String(arms.get("field_secondary", "or")),
		"ordinary_tincture": String(arms.get("ordinary_tincture", "")),
		"charge": String(arms.get("charge", "lion")),
		"charge_tincture": String(arms.get("charge_tincture", "or")),
		"rim_metal": String(arms.get("rim_metal", "or")),
		"banner_shape": String(arms.get("banner_shape", "swallowtail")),
		"blazon": String(arms.get("blazon", "")),
		"arms_hash": String(arms.get("arms_hash", "")),
	})


static func import_arms_dict(raw: Dictionary) -> Dictionary:
	var dec: Variant = RealmRng.decode_json_safe(raw)
	if not (dec is Dictionary):
		return {}
	var d: Dictionary = dec
	d["blazon"] = format_blazon(d)
	var val := validate_arms(d)
	d["rule_of_tincture_ok"] = bool(val["rule_of_tincture_ok"])
	d["arms_hash"] = arms_digest(d)
	return d
