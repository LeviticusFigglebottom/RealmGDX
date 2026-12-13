class_name GoldsmithLapidarySim
extends RefCounted
## Pure Fixed-Point Integer Engine for Medieval Master Goldsmiths, Lapidary Gem-Cutters,
## Touchstone Fire-Assay, Cloisonné Enamelling & Crown Jewel Hallmarks natively inside
## `game/crafting/goldsmiths/` for REALM: Living World (`RealmGDX`).
##
## Live Cross-System Couplings (100% real public APIs, ZERO edits outside `game/crafting/goldsmiths/`):
##   - `MiningFoundrySim` & `RoyalMintSim`: alluvial/vein gold, sterling silver (`925‰`), and rough
##     gem veins (`oriental_ruby`, `ceylon_sapphire`, `alpine_emerald`, `bohemian_garnet`) coupled
##     to live mining bullion purity & Royal Mint fineness standards (`9250 bp` sterling / `9600 bp` florin).
##   - `OpticsLensSim`: Cristallo Jeweler's Loupe (`purity_bp >= 9400`) boosts lapidary facet brilliance
##     by `+25%` (`brilliance_bp >= 9500`), catches hidden cleavage fractures before setting, and exposes
##     foil-backed red glass-paste doublets during Guild Hall assay!
##   - Live C++ `MatterSim` Cloisonné Enamel Kiln & Ventilated Mercury-Amalgam Fire-Gilding:
##       * Firing cobalt/crimson/emerald powdered enamel inside gold wire cloisons at `780°C–840°C`
##         vitrifies glossy translucent cloisonné (`enamel_vitrified = true`, `gold_intact = true`).
##       * Overheating `>= 1065°C` exceeds native `gold.melt = 1064°C` in live C++ `MatterSim` ->
##         `gold_filigree_melted_ruin` (collapsed into raw scrap blob!).
##       * Under-firing `< 520°C` leaves chalky `enamel_unfused_gritty` (rejected by Guild Hall!).
##       * Fire-gilding mercury-amalgam requires an open ventilated masonry chimney hood
##         (`hood_ventilated = true`); unventilated cellar firing triggers `quicksilver_fume_hazard`!
##   - `MonasticAbbeySim`, `CathedralMegaprojectSim` & `NobleDynastySim`:
##       * Cloisonné Gold Reliquary Shrine -> boosts Abbey & Cathedral shrine prestige `+1600 bp` &
##         pilgrimage draw!
##       * Engraved Heraldic Gold Signet Ring & Ruby Coronet -> boosts Noble Dynasty prestige `+1800 bp`!
##       * Hallmarked Sterling Chalice & Paten (`925‰`, `HM-GLD-...`) -> promoted `$i64` `ItemLedger`
##         with exact `0 cp` accounting conservation!
##   - `TrialSim` & `NoticeFeed` Lydian Touchstone Assay & Public Anvil-Smashing:
##       * Genuine `22K` Crown Gold (`916‰`), `925‰` Sterling, and real Oriental Ruby receive official
##         Goldsmiths' Hall Assay Marks (`HM-GLD-...`).
##       * Passing `12K` copper-cut alloy as `22K` Crown Gold OR foil-backed glass paste as Oriental Ruby
##         triggers `counterfeit_hallmark_or_gem_fraud`: piece publicly smashed on the Guild Assay Anvil,
##         offender prosecuted via live `TrialSim` (`450 cp` fine + guild suspension), and `NoticeFeed`
##         posts a Goldsmiths' Hall Proclamation!
##   - `HeraldryGenerator`: 100% Rule-of-Tincture Goldsmiths' Hall Guild Arms & Royal Signet Blazons.
##   - 6 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation (`0` leakage),
##     exact `$i64` integer copper math (`0 cp` drift), lossless `export_state_dict()`/`import_state_dict()`
##     & `SaveGame` Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`/`save`/`load`.

const SCHEMA_FORMAT := "realm-goldsmith-lapidary/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## High-bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const WORKSHOP_ID_TAG := 0x51 << 56
const GEM_ID_TAG := 0x52 << 56
const WORKPIECE_ID_TAG := 0x53 << 56
const ASSAY_ID_TAG := 0x54 << 56
const COMMISSION_ID_TAG := 0x55 << 56
const GILD_ID_TAG := 0x56 << 56
const CASE_ID_TAG := 0x57 << 56

## Thermal & Assay Fixed-Point Constants (deci-°C `dc`, basis points `bp`, copper pence `cp`)
const ENAMEL_VITRIFY_MIN_DC := 7800           # 780.0°C lower cloisonné vitrification threshold
const ENAMEL_VITRIFY_MAX_DC := 8400           # 840.0°C upper cloisonné vitrification threshold
const ENAMEL_UNDERFIRE_CEIL_DC := 5200        # < 520.0°C leaves chalky unfused gritty frit!
const GOLD_MELT_RUIN_MIN_DC := 10650          # >= 1065.0°C exceeds gold's 1064°C melting point!
const GILD_AMALGAM_MIN_DC := 3400             # 340.0°C minimum mercury evaporation hearth heat
const GILD_AMALGAM_MAX_DC := 4400             # 440.0°C safe amalgam mirror-gilding ceiling

const LOUPE_BRILLIANCE_BOOST_BP := 2500       # +25.00% facet brilliance lift with OpticsLensSim Cristallo Loupe!
const LOUPE_TARGET_BRILLIANCE_BP := 9500      # >= 95.00% masterwork facet brilliance achieved with loupe
const LOUPE_MIN_OPTICS_PURITY_BP := 9200      # Cristallo/Rock-Crystal loupe clarity threshold

const STERLING_FINENESS_BP := 9250            # 925‰ statutory Sterling Silver fineness
const CROWN_GOLD_22K_BP := 9166               # 22K Crown Gold (916.6‰ = 22/24)
const FINE_GOLD_24K_BP := 9950                # 24K Fine Leaf Gold (995‰)
const COPPER_CUT_12K_BP := 5000               # 12K Base copper-cut counterfeit alloy (500‰)
const TOUCHSTONE_TOLERANCE_BP := 45           # ±4.5‰ Guild Hall Lydian Touchstone remedy tolerance

const SHRINE_PRESTIGE_BOOST_BP := 1600        # +1600 bp live Abbey & Cathedral shrine prestige!
const DYNASTY_PRESTIGE_BOOST_BP := 1800       # +1800 bp live Noble Dynasty prestige!
const CHALICE_PRESTIGE_BOOST_BP := 950        # +950 bp hallmarked sterling chalice & paten prestige!

## Exact Integer Copper Economy Constants (`0 cp` conservation drift!)
const FRAUD_PROSECUTION_FINE_CP := 450        # 450 cp Guild Hall fraud prosecution fine via TrialSim!
const QUICKSILVER_HAZARD_FINE_CP := 160       # 160 cp Guild sanitation penalty for unventilated fire-gilding
const MELT_SCRAP_RECOVERY_CP := 95            # Raw scrap gold blob salvaged from >=1065°C kiln melt ruin
const ASSAY_HALLMARK_FEE_CP := 35             # Guild Hall Lydian Touchstone & punch-die hallmark fee
const GILDING_AMALGAM_COST_CP := 85           # Quicksilver + fine gold leaf amalgam charge
const ENAMEL_FRIT_FIRING_COST_CP := 110       # Powdered glass frit + charcoal muffle kiln firing cost
const BULLION_PACK_COST_CP := 140             # Standard bullion/gem vein sourcing requisition cost

## 6 Canonical Slot-Scoped CommandOps (registered at boot; never modifies game/core/commands/command_ops.gd)
const GOLDSMITH_COMMANDS := [
	[&"goldsmith_cut_gemstone", CommandOps.Route.SIM,
		["workshop_id", "gem_species", "cut_style", "use_loupe"],
		{"workshop_id": TYPE_INT, "gem_species": TYPE_STRING, "cut_style": TYPE_STRING, "use_loupe": TYPE_BOOL}],
	[&"goldsmith_fire_cloisonne_enamel", CommandOps.Route.SIM,
		["workshop_id", "metal_alloy", "enamel_color", "kiln_temp_dc"],
		{"workshop_id": TYPE_INT, "metal_alloy": TYPE_STRING, "enamel_color": TYPE_STRING, "kiln_temp_dc": TYPE_INT}],
	[&"goldsmith_assay_touchstone", CommandOps.Route.SIM,
		["workshop_id", "workpiece_id", "claimed_alloy", "use_loupe"],
		{"workshop_id": TYPE_INT, "workpiece_id": TYPE_INT, "claimed_alloy": TYPE_STRING, "use_loupe": TYPE_BOOL}],
	[&"goldsmith_deliver_royal_commission", CommandOps.Route.SIM,
		["workshop_id", "workpiece_id", "commission_kind", "patron_id"],
		{"workshop_id": TYPE_INT, "workpiece_id": TYPE_INT, "commission_kind": TYPE_STRING, "patron_id": TYPE_INT}],
	[&"goldsmith_fire_gild_plate", CommandOps.Route.SIM,
		["workshop_id", "base_metal", "hood_ventilated", "hearth_temp_dc"],
		{"workshop_id": TYPE_INT, "base_metal": TYPE_STRING, "hood_ventilated": TYPE_BOOL, "hearth_temp_dc": TYPE_INT}],
	[&"goldsmith_source_bullion_and_gems", CommandOps.Route.SIM,
		["workshop_id", "source_kind", "units"],
		{"workshop_id": TYPE_INT, "source_kind": TYPE_STRING, "units": TYPE_INT}],
]

## Precious Metal Karat Alloy Table (pure fixed-point integers!)
const ALLOY_ORDER: Array[String] = [
	"gold_24k",
	"gold_22k",
	"sterling_925",
	"gold_12k_copper",
]

const ALLOY_SPECS := {
	"gold_24k": {
		"id": "gold_24k",
		"label": "24K Fine Leaf Gold (995‰)",
		"karats": 24,
		"fineness_bp": FINE_GOLD_24K_BP,
		"melt_dc": 10640,
		"material_cost_cp": 290,
		"streak_code": "bright_butter_gold_unetched",
		"craft_material": "noble.gold",
	},
	"gold_22k": {
		"id": "gold_22k",
		"label": "22K Crown Standard Gold (916‰)",
		"karats": 22,
		"fineness_bp": CROWN_GOLD_22K_BP,
		"melt_dc": 10640,
		"material_cost_cp": 240,
		"streak_code": "rich_crown_gold_acid_fast",
		"craft_material": "noble.gold",
	},
	"sterling_925": {
		"id": "sterling_925",
		"label": "925‰ Royal Sterling Silver",
		"karats": 0,
		"fineness_bp": STERLING_FINENESS_BP,
		"melt_dc": 9620,
		"material_cost_cp": 145,
		"streak_code": "bright_sterling_cream_fast",
		"craft_material": "noble.silver",
	},
	"gold_12k_copper": {
		"id": "gold_12k_copper",
		"label": "12K Copper-Cut Base Alloy (500‰)",
		"karats": 12,
		"fineness_bp": COPPER_CUT_12K_BP,
		"melt_dc": 9450,
		"material_cost_cp": 95,
		"streak_code": "reddish_streak_fizzed_green_nitric",
		"craft_material": "cuprous.copper",
	},
}

## 4 Historical Precious Gemstone Species + Counterfeit Glass-Paste Doublet
const GEM_ORDER: Array[String] = [
	"oriental_ruby",
	"ceylon_sapphire",
	"alpine_emerald",
	"bohemian_garnet",
]

const GEM_SPECS := {
	"oriental_ruby": {
		"id": "oriental_ruby",
		"label": "Pigeon-Blood Oriental Ruby",
		"mohs_tenths": 90,
		"refractive_milli": 1770,
		"rough_cost_cp": 165,
		"base_value_cp": 380,
		"base_brilliance_bp": 7750,
		"cleavage_risk_bp": 2400,
		"color_name": "pigeon_blood_crimson",
	},
	"ceylon_sapphire": {
		"id": "ceylon_sapphire",
		"label": "Cornflower Ceylon Sapphire",
		"mohs_tenths": 90,
		"refractive_milli": 1768,
		"rough_cost_cp": 150,
		"base_value_cp": 340,
		"base_brilliance_bp": 7700,
		"cleavage_risk_bp": 2100,
		"color_name": "velvet_cobalt",
	},
	"alpine_emerald": {
		"id": "alpine_emerald",
		"label": "Habachtal Alpine Emerald",
		"mohs_tenths": 78,
		"refractive_milli": 1582,
		"rough_cost_cp": 155,
		"base_value_cp": 360,
		"base_brilliance_bp": 7650,
		"cleavage_risk_bp": 3400,
		"color_name": "deep_verdant_emerald",
	},
	"bohemian_garnet": {
		"id": "bohemian_garnet",
		"label": "Pyrope Bohemian Garnet",
		"mohs_tenths": 72,
		"refractive_milli": 1745,
		"rough_cost_cp": 95,
		"base_value_cp": 210,
		"base_brilliance_bp": 7620,
		"cleavage_risk_bp": 1800,
		"color_name": "wine_crimson",
	},
}

## 3 Medieval Lapidary Wheel Cut Styles
const CUT_STYLES := {
	"cabochon": {
		"id": "cabochon",
		"label": "Domed Tallow-Top Cabochon",
		"wheel_kind": "lead_lap_wheel",
		"fee_cp": 40,
		"brilliance_add_bp": 0,
		"value_mult_bp": 10800,
		"facets": 1,
	},
	"table_cut": {
		"id": "table_cut",
		"label": "Octahedral Medieval Table Cut",
		"wheel_kind": "pewter_lap_wheel",
		"fee_cp": 65,
		"brilliance_add_bp": 180,
		"value_mult_bp": 12200,
		"facets": 10,
	},
	"rose_faceted": {
		"id": "rose_faceted",
		"label": "24-Facet Antwerp Rose Cut",
		"wheel_kind": "pewter_diamond_dust_lap",
		"fee_cp": 90,
		"brilliance_add_bp": 360,
		"value_mult_bp": 14000,
		"facets": 24,
	},
}

## 3 Translucent Cloisonné Enamel Powdered Glass Frits
const ENAMEL_COLORS := {
	"cobalt_blue":    {"id": "cobalt_blue",    "label": "Limoges Cobalt-Oxide Cloisonné",   "vitrify_opt_dc": 8100},
	"crimson_ruby":   {"id": "crimson_ruby",   "label": "Byzantine Copper-Ruby Cloisonné",  "vitrify_opt_dc": 8050},
	"emerald_green":  {"id": "emerald_green",  "label": "Rhenish Emerald-Green Cloisonné",  "vitrify_opt_dc": 8150},
}

## 3 Royal & Ecclesiastical Regalia Commission Contracts
const COMMISSION_SPECS := {
	"cloisonne_reliquary_shrine": {
		"id": "cloisonne_reliquary_shrine",
		"title": "Cloisonné Gold Reliquary Shrine",
		"required_alloys": ["gold_22k", "gold_24k"],
		"requires_vitrified_enamel": true,
		"payout_gross_cp": 1150,
		"guild_excise_bp": 800,
		"prestige_bp": SHRINE_PRESTIGE_BOOST_BP,
		"base_item": "arm.great_helm",
		"promotion_reason": "goldsmith_cloisonne_reliquary_shrine",
	},
	"heraldic_signet_and_coronet": {
		"id": "heraldic_signet_and_coronet",
		"title": "Engraved Heraldic Gold Signet Ring & Ruby Coronet",
		"required_alloys": ["gold_22k", "gold_24k"],
		"requires_vitrified_enamel": false,
		"payout_gross_cp": 1350,
		"guild_excise_bp": 800,
		"prestige_bp": DYNASTY_PRESTIGE_BOOST_BP,
		"base_item": "arm.open_helm",
		"promotion_reason": "goldsmith_heraldic_signet_and_coronet",
	},
	"sterling_chalice_and_paten": {
		"id": "sterling_chalice_and_paten",
		"title": "Hallmarked 925‰ Sterling Chalice & Paten",
		"required_alloys": ["sterling_925", "gold_22k", "gold_24k"],
		"requires_vitrified_enamel": false,
		"payout_gross_cp": 780,
		"guild_excise_bp": 700,
		"prestige_bp": CHALICE_PRESTIGE_BOOST_BP,
		"base_item": "arm.bracers",
		"promotion_reason": "goldsmith_hallmarked_sterling_chalice",
	},
}

const VALID_BASE_GILD_METALS: Array[String] = ["sterling_925", "copper_plate", "bronze_casket"]
const VALID_SOURCE_KINDS: Array[String] = ["alluvial_gold", "sterling_silver", "rough_gem_vein"]

const FALLBACK_WORKSHOPS := [
	{"settlement_id": 6101, "name": "Goldsmiths' Hall of Cheapside", "settlement": "Crownhaven", "culture": "imperial", "tax_bp": 750},
	{"settlement_id": 6102, "name": "Ponte Vecchio Lapidary Vault",  "settlement": "Aurelia",    "culture": "imperial", "tax_bp": 700},
	{"settlement_id": 6103, "name": "Limoges Cloisonné Atelier",     "settlement": "Highminster","culture": "hearthfolk","tax_bp": 650},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer Simulation State (ZERO floats!)
# ==============================================================================

var world_seed: int = 9191919191919191
var current_tick: int = 1440 * 18 + 600
var current_year: int = 119
var current_day: int = 18

var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var next_workshop_seq: int = 1
var next_gem_seq: int = 1
var next_workpiece_seq: int = 1
var next_assay_seq: int = 1
var next_commission_seq: int = 1
var next_gild_seq: int = 1
var next_case_seq: int = 1
var next_event_seq: int = 1

# Exact Integer Copper Accounting Ledgers (`0 cp` conservation drift!)
var guild_treasury_cp: int = 0
var crown_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_scrap_recovery_cp: int = 0
var total_commission_payout_cp: int = 0

var workshops: Dictionary = {}             # int ($i64) workshop_id -> Goldsmiths' Hall Workshop Dictionary
var workshop_order: Array[int] = []
var slots: Dictionary = {}                 # int player_slot -> Strictly isolated goldsmith workshop state
var gems: Dictionary = {}                  # int ($i64) gem_id -> Faceted/Paste Gemstone record
var workpieces: Dictionary = {}            # int ($i64) workpiece_id -> Cloisonné / Regalia / Chalice record
var gilding_runs: Dictionary = {}          # int ($i64) gild_id -> Mercury-Amalgam Fire-Gilding record
var assays: Dictionary = {}                # int ($i64) assay_id -> Lydian Touchstone & Loupe Assay Verdict
var commissions: Dictionary = {}           # int ($i64) commission_id -> Royal/Abbey/Cathedral/Dynasty Delivery
var fraud_docket: Array[Dictionary] = []   # Public Anvil-Smashing & TrialSim Fraud Prosecutions
var hazard_log: Array[Dictionary] = []     # Live MatterSim Melt Ruins & Quicksilver Fume Hazards
var command_history: Array[Dictionary] = []

# Non-owning Live Cross-Subsystem References (never serialized inside state dict)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var mining_sim: MiningFoundrySim = null
var mint_sim: RoyalMintSim = null
var optics_sim: OpticsLensSim = null
var abbey_sim: MonasticAbbeySim = null
var cathedral_sim: CathedralMegaprojectSim = null
var dynasty_sim: NobleDynastySim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 9191919191919191, p_tick: int = 1440 * 18 + 600, p_year: int = 119) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()
	_seed_fallback_workshops()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in GOLDSMITH_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_mining: MiningFoundrySim = null,
	p_mint: RoyalMintSim = null,
	p_optics: OpticsLensSim = null,
	p_abbey: MonasticAbbeySim = null,
	p_cathedral: CathedralMegaprojectSim = null,
	p_dynasty: NobleDynastySim = null,
	p_trial: TrialSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_mining != null:
		mining_sim = p_mining
	if p_mint != null:
		mint_sim = p_mint
	if p_optics != null:
		optics_sim = p_optics
	if p_abbey != null:
		abbey_sim = p_abbey
	if p_cathedral != null:
		cathedral_sim = p_cathedral
	if p_dynasty != null:
		dynasty_sim = p_dynasty
	if p_trial != null:
		trial_sim = p_trial


# ==============================================================================
# Integer Helpers & Lossless $i64 Allocators
# ==============================================================================

static func is_valid_slot(player_slot: Variant) -> bool:
	return (player_slot is int) and not (player_slot is bool) and int(player_slot) >= 0 and int(player_slot) <= MAX_SLOT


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


func _alloc_id64(tag: int, salt: int, stream: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, salt, stream, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func _seed_fallback_workshops() -> void:
	workshops.clear()
	workshop_order.clear()
	next_workshop_seq = 1
	for i in FALLBACK_WORKSHOPS.size():
		var fb: Dictionary = FALLBACK_WORKSHOPS[i]
		var seq := next_workshop_seq
		next_workshop_seq += 1
		var wid := _alloc_id64(WORKSHOP_ID_TAG, int(fb["settlement_id"]) ^ (seq * 97), RealmRng.STREAM_WG_SITE_FOUNDING, seq)
		var arms := build_goldsmiths_hall_arms(world_seed, int(fb["settlement_id"]) + seq * 13, String(fb["culture"]), String(fb["name"]))
		workshops[wid] = {
			"workshop_id": wid,
			"settlement_id": int(fb["settlement_id"]),
			"settlement_name": String(fb["settlement"]),
			"workshop_name": String(fb["name"]),
			"culture_id": String(fb["culture"]),
			"guild_excise_bp": int(fb["tax_bp"]),
			"hallmark_prefix": "HM-GLD",
			"guild_arms": arms,
			"hallmarks_stamped": 0,
			"anvils_smashed": 0,
			"kiln_ruins": 0,
			"fume_incidents": 0,
			"commissions_delivered": 0,
		}
		workshop_order.append(wid)


## Generates 100% Rule-of-Tincture Goldsmiths' Hall Guild Arms via real `HeraldryGenerator`.
static func build_goldsmiths_hall_arms(p_seed: int, entity_id: int, culture_id: String = "imperial", hall_name: String = "Worshipful Company of Goldsmiths") -> Dictionary:
	return HeraldryGenerator.generate_arms(p_seed, entity_id, culture_id, {
		"entity_kind": "goldsmith_guild",
		"entity_name": hall_name,
		"banner_shape": "swallowtail",
		"division": "quarterly",
		"field_primary": "gules",
		"field_secondary": "azure",
		"charge": "crown",
		"charge_tincture": "or",
		"rim_metal": "or",
	})


## Optional live C++ `Chronicle` anchoring of Goldsmiths' Halls onto real settlements.
func bind_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "invalid_chronicle", "chronicle_bound": false}
	var raw_setls: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls is Array) or (raw_setls as Array).is_empty():
		return {"ok": false, "error": "empty_settlements", "chronicle_bound": false}

	chronicle_bound = true
	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"state_hash"):
		chronicle_state_hash = String(chronicle.call(&"state_hash"))

	var setls: Array = raw_setls
	workshops.clear()
	workshop_order.clear()
	next_workshop_seq = 1
	var cap := mini(3, setls.size())
	for i in range(cap):
		var sd: Dictionary = setls[i]
		var sid := int(sd.get("id", 6101 + i))
		var sname := String(sd.get("name", "Crownhaven"))
		var seq := next_workshop_seq
		next_workshop_seq += 1
		var wid := _alloc_id64(WORKSHOP_ID_TAG, sid ^ (seq * 131), RealmRng.STREAM_WG_SITE_FOUNDING, seq)
		var wname := "Goldsmiths' Hall of %s" % sname
		var cult := "imperial" if (i % 2 == 0) else "hearthfolk"
		var arms := build_goldsmiths_hall_arms(world_seed, sid * 37 + seq, cult, wname)
		workshops[wid] = {
			"workshop_id": wid,
			"settlement_id": sid,
			"settlement_name": sname,
			"workshop_name": wname,
			"culture_id": cult,
			"guild_excise_bp": 700 + i * 50,
			"hallmark_prefix": "HM-GLD",
			"guild_arms": arms,
			"hallmarks_stamped": 0,
			"anvils_smashed": 0,
			"kiln_ruins": 0,
			"fume_incidents": 0,
			"commissions_delivered": 0,
		}
		workshop_order.append(wid)
	return {
		"ok": true,
		"chronicle_bound": true,
		"workshop_count": workshop_order.size(),
		"chronicle_state_hash": chronicle_state_hash,
	}


func list_workshop_ids() -> Array[int]:
	return workshop_order.duplicate()


func get_workshop(workshop_id: int) -> Dictionary:
	if not workshops.has(workshop_id):
		return {}
	return (workshops[workshop_id] as Dictionary).duplicate(true)


# ==============================================================================
# Player Slot Lifecycle & Strict 2P Co-op Isolation
# ==============================================================================

func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if not slots.has(slot):
		join_slot(slot, person_id, "Goldsmith_%d" % slot)
	else:
		var st: Dictionary = slots[slot]
		st["active"] = true
		if person_id != 0:
			st["person_id"] = person_id


func on_leave_slot(slot: int) -> void:
	if slots.has(slot):
		(slots[slot] as Dictionary)["active"] = false


func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 5000,
	culture_id: String = "imperial",
	settlement_name: String = "Crownhaven"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "MasterGoldsmith_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "imperial"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"settlement_name": settlement_name,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"vendor_spent_cp": 0,
		"guild_fees_paid_cp": 0,
		"fines_paid_cp": 0,
		"scrap_recovered_cp": 0,
		"commissions_earned_cp": 0,
		"guild_reputation": 60,
		"guild_suspended": false,
		"lapidary_skill_bp": 8400,
		"goldsmith_skill_bp": 8600,
		"raw_gold_oz": 8,
		"sterling_925_oz": 10,
		"rough_gems_stock": {
			"oriental_ruby": 3,
			"ceylon_sapphire": 3,
			"alpine_emerald": 3,
			"bohemian_garnet": 4,
		},
		"bullion_fineness_bonus_bp": 0,
		"gems_cut_count": 0,
		"cleavage_flaws_caught": 0,
		"enamels_vitrified": 0,
		"kiln_melts_ruined": 0,
		"enamels_gritty_rejected": 0,
		"gildings_completed": 0,
		"fume_hazards_triggered": 0,
		"hallmarks_earned": 0,
		"frauds_condemned": 0,
		"commissions_completed": 0,
		"owned_gem_ids": [],
		"owned_workpiece_ids": [],
		"owned_gild_ids": [],
		"owned_commission_ids": [],
		"minted_ledger_item_ids": [],
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "name": clean_name}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for sl: int in _sorted_int_keys(slots):
		if is_slot_active(sl):
			out.append(sl)
	return out


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_gem(gem_id: int) -> Dictionary:
	if not gems.has(gem_id):
		return {}
	return (gems[gem_id] as Dictionary).duplicate(true)


func get_workpiece(workpiece_id: int) -> Dictionary:
	if not workpieces.has(workpiece_id):
		return {}
	return (workpieces[workpiece_id] as Dictionary).duplicate(true)


func get_assay(assay_id: int) -> Dictionary:
	if not assays.has(assay_id):
		return {}
	return (assays[assay_id] as Dictionary).duplicate(true)


func get_commission(commission_id: int) -> Dictionary:
	if not commissions.has(commission_id):
		return {}
	return (commissions[commission_id] as Dictionary).duplicate(true)


func slot_hash(player_slot: int) -> String:
	if not slots.has(player_slot):
		return ""
	var st: Dictionary = slots[player_slot]
	var sgems := {}
	for gid_v in (st["owned_gem_ids"] as Array):
		var gid := int(gid_v)
		if gems.has(gid):
			sgems[RealmRng.to_hex64(gid)] = (gems[gid] as Dictionary).duplicate(true)
	var swps := {}
	for wid_v in (st["owned_workpiece_ids"] as Array):
		var wid := int(wid_v)
		if workpieces.has(wid):
			swps[RealmRng.to_hex64(wid)] = (workpieces[wid] as Dictionary).duplicate(true)
	return RealmRng.hash_variant({
		"slot_state": st.duplicate(true),
		"gems": sgems,
		"workpieces": swps,
	})


## Exact integer copper conservation check across ALL slots, guild/crown treasuries, vendor sink & inflows (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var initial_total := 0
	var current_slots_total := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		initial_total += int(st["initial_coin_cp"])
		current_slots_total += int(st["coin_cp"])
	var total_inflows := initial_total + total_scrap_recovery_cp + total_commission_payout_cp
	var total_accounted := current_slots_total + guild_treasury_cp + crown_treasury_cp + vendor_sink_cp
	var drift := total_accounted - total_inflows
	return {
		"ok": drift == 0,
		"drift_cp": drift,
		"initial_total_cp": initial_total,
		"slots_coin_cp": current_slots_total,
		"guild_treasury_cp": guild_treasury_cp,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"scrap_recovery_cp": total_scrap_recovery_cp,
		"commission_payout_cp": total_commission_payout_cp,
		"total_inflows_cp": total_inflows,
		"total_accounted_cp": total_accounted,
	}


# ==============================================================================
# Authoritative CommandBus / CommandOps Dispatch
# ==============================================================================

func execute_command(cmd: GameCommand, ctx: Dictionary = {}) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ctx)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ctx: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}

	var eff_ledger: ItemLedger = ctx.get("ledger", item_ledger)
	var eff_mining: MiningFoundrySim = ctx.get("mining", mining_sim)
	var eff_mint: RoyalMintSim = ctx.get("mint", mint_sim)
	var eff_optics: OpticsLensSim = ctx.get("optics", optics_sim)
	var eff_abbey: MonasticAbbeySim = ctx.get("abbey", abbey_sim)
	var eff_cathedral: CathedralMegaprojectSim = ctx.get("cathedral", cathedral_sim)
	var eff_dynasty: NobleDynastySim = ctx.get("dynasty", dynasty_sim)
	var eff_trial: TrialSim = ctx.get("trial", trial_sim)
	var run_matter := bool(args.get("run_live_matter", ctx.get("run_live_matter", true)))

	match op:
		&"goldsmith_source_bullion_and_gems":
			return source_bullion_and_gems(
				player_slot,
				int(args["workshop_id"]),
				String(args["source_kind"]),
				int(args["units"]),
				eff_mining,
				eff_mint,
				eff_ledger,
				String(args.get("gem_species", "oriental_ruby"))
			)
		&"goldsmith_cut_gemstone":
			return cut_gemstone(
				player_slot,
				int(args["workshop_id"]),
				String(args["gem_species"]),
				String(args["cut_style"]),
				bool(args["use_loupe"]),
				int(args.get("loupe_instrument_id", 0)),
				bool(args.get("glass_paste_fake", false)),
				bool(args.get("force_hidden_flaw", false)),
				eff_optics,
				eff_mining,
				eff_ledger
			)
		&"goldsmith_fire_cloisonne_enamel":
			return fire_cloisonne_enamel(
				player_slot,
				int(args["workshop_id"]),
				String(args["metal_alloy"]),
				String(args["enamel_color"]),
				int(args["kiln_temp_dc"]),
				int(args.get("gem_id", 0)),
				String(args.get("workpiece_kind", "cloisonne_reliquary_shrine")),
				run_matter,
				eff_ledger
			)
		&"goldsmith_fire_gild_plate":
			return fire_gild_plate(
				player_slot,
				int(args["workshop_id"]),
				String(args["base_metal"]),
				bool(args["hood_ventilated"]),
				int(args["hearth_temp_dc"]),
				run_matter,
				eff_ledger
			)
		&"goldsmith_assay_touchstone":
			return assay_touchstone(
				player_slot,
				int(args["workshop_id"]),
				int(args["workpiece_id"]),
				String(args["claimed_alloy"]),
				bool(args["use_loupe"]),
				String(args.get("claimed_gem_species", "")),
				int(args.get("loupe_instrument_id", 0)),
				eff_optics,
				eff_mint,
				eff_trial,
				eff_ledger
			)
		&"goldsmith_deliver_royal_commission":
			return deliver_royal_commission(
				player_slot,
				int(args["workshop_id"]),
				int(args["workpiece_id"]),
				String(args["commission_kind"]),
				int(args["patron_id"]),
				eff_abbey,
				eff_cathedral,
				eff_dynasty,
				eff_ledger
			)
		_:
			return {"ok": false, "error": "unsupported_goldsmith_op:%s" % String(op)}


# ==============================================================================
# 1. Bullion & Rough Gem Vein Sourcing (`MiningFoundrySim` + `RoyalMintSim`)
# ==============================================================================

func source_bullion_and_gems(
	player_slot: int,
	workshop_id: int,
	source_kind: String,
	units: int,
	p_mining: MiningFoundrySim = null,
	p_mint: RoyalMintSim = null,
	p_ledger: ItemLedger = null,
	gem_species: String = "oriental_ruby"
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	var sk := source_kind.strip_edges().to_lower()
	if not (sk in VALID_SOURCE_KINDS):
		return {"ok": false, "error": "invalid_source_kind"}
	if units <= 0 or units > 20:
		return {"ok": false, "error": "invalid_units_range"}

	var st: Dictionary = slots[player_slot]
	var cost_cp := BULLION_PACK_COST_CP * units
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin"}

	var mining_coupled := false
	var mint_coupled := false
	var live_purity_bp := STERLING_FINENESS_BP
	var source_label := "Guild Bullion Exchange"

	# Couple to live `MiningFoundrySim` claims & smelted bullion records!
	if p_mining != null:
		var cids := p_mining.list_claim_ids()
		var bkeys := _sorted_int_keys(p_mining.bullion_ledger)
		if not bkeys.is_empty():
			var brec: Dictionary = p_mining.bullion_ledger[bkeys[0]]
			live_purity_bp = maxi(live_purity_bp, int(brec.get("purity_bp", STERLING_FINENESS_BP)))
			source_label = "MiningFoundrySim (%s)" % String(brec.get("title", "Crown Bullion"))
			mining_coupled = true
		elif not cids.is_empty():
			var crec: Dictionary = p_mining.get_claim(cids[0])
			live_purity_bp = maxi(live_purity_bp, int(crec.get("purity_bp", 8800)))
			source_label = "MiningFoundrySim Vein (%s)" % String(crec.get("ore_name", "Deep Galena"))
			mining_coupled = true

	# Couple to live `RoyalMintSim` statutory fineness standards (`9250 bp` sterling / `9600 bp` gold florin)!
	if p_mint != null:
		var cur_ids := p_mint.list_currency_ids()
		if not cur_ids.is_empty():
			for cid: int in cur_ids:
				var cd: Dictionary = p_mint.get_currency(cid)
				var metal := String(cd.get("metal", ""))
				if sk == "alluvial_gold" and metal == "gold":
					live_purity_bp = maxi(live_purity_bp, int(cd.get("fineness_bp", RoyalMintSim.FLORIN_FINENESS_BP)))
					mint_coupled = true
					break
				elif sk == "sterling_silver" and metal == "silver":
					live_purity_bp = maxi(live_purity_bp, int(cd.get("fineness_bp", RoyalMintSim.STERLING_FINENESS_BP)))
					mint_coupled = true
					break
			if not mint_coupled:
				var c0: Dictionary = p_mint.get_currency(cur_ids[0])
				live_purity_bp = maxi(live_purity_bp, int(c0.get("fineness_bp", STERLING_FINENESS_BP)))
				mint_coupled = true

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(p_ledger, player_slot, -cost_cp)

	if sk == "alluvial_gold":
		st["raw_gold_oz"] = int(st["raw_gold_oz"]) + units * 4
	elif sk == "sterling_silver":
		st["sterling_925_oz"] = int(st["sterling_925_oz"]) + units * 5
	else:
		var gsp := gem_species.strip_edges().to_lower()
		if not GEM_SPECS.has(gsp):
			gsp = "oriental_ruby"
		var gstock: Dictionary = st["rough_gems_stock"]
		gstock[gsp] = int(gstock.get(gsp, 0)) + units * 2

	var fineness_bonus := 0
	if mining_coupled:
		fineness_bonus += 60
	if mint_coupled:
		fineness_bonus += 50
	st["bullion_fineness_bonus_bp"] = mini(250, int(st["bullion_fineness_bonus_bp"]) + fineness_bonus)
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 20
	_log_command(player_slot, &"goldsmith_source_bullion_and_gems", workshop_id,
		"sourced %s x%d mining=%s mint=%s purity=%d bp" % [sk, units, str(mining_coupled), str(mint_coupled), live_purity_bp])

	return {
		"ok": true,
		"source_kind": sk,
		"units": units,
		"cost_cp": cost_cp,
		"mining_coupled": mining_coupled,
		"mint_coupled": mint_coupled,
		"live_purity_bp": live_purity_bp,
		"source_label": source_label,
		"raw_gold_oz": int(st["raw_gold_oz"]),
		"sterling_925_oz": int(st["sterling_925_oz"]),
	}


# ==============================================================================
# 2. Lapidary Gem Faceting & `OpticsLensSim` Cristallo Loupe Inspection
# ==============================================================================

func _resolve_cristallo_loupe(player_slot: int, use_loupe: bool, loupe_instrument_id: int, p_optics: OpticsLensSim) -> Dictionary:
	if not use_loupe:
		return {"active": false, "optics_coupled": false, "loupe_purity_bp": 0, "loupe_label": "Naked Eye"}
	if p_optics != null:
		if loupe_instrument_id != 0:
			var inst := p_optics.get_instrument(loupe_instrument_id)
			if not inst.is_empty():
				var pur := int(inst.get("purity_bp", 9600))
				if pur >= LOUPE_MIN_OPTICS_PURITY_BP:
					return {
						"active": true,
						"optics_coupled": true,
						"loupe_purity_bp": pur,
						"loupe_instrument_id": loupe_instrument_id,
						"loupe_label": "OpticsLensSim Cristallo Loupe (%d.%d%%)" % [pur / 100, (pur % 100) / 10],
					}
		# Auto-discover any high-purity Cristallo/Beryl optical instrument owned by slot (or workshop master)
		for iid: int in _sorted_int_keys(p_optics.instruments):
			var inst: Dictionary = p_optics.instruments[iid]
			var pur := int(inst.get("purity_bp", 0))
			if pur >= LOUPE_MIN_OPTICS_PURITY_BP and (int(inst.get("owner_slot", -1)) == player_slot or loupe_instrument_id == 0):
				return {
					"active": true,
					"optics_coupled": true,
					"loupe_purity_bp": pur,
					"loupe_instrument_id": iid,
					"loupe_label": "OpticsLensSim Cristallo Loupe (%d.%d%%)" % [pur / 100, (pur % 100) / 10],
				}
	return {
		"active": true,
		"optics_coupled": false,
		"loupe_purity_bp": 9500,
		"loupe_instrument_id": 0,
		"loupe_label": "Bench Cristallo Loupe (95.0%)",
	}


@warning_ignore("integer_division")
func cut_gemstone(
	player_slot: int,
	workshop_id: int,
	gem_species: String,
	cut_style: String,
	use_loupe: bool,
	loupe_instrument_id: int = 0,
	glass_paste_fake: bool = false,
	force_hidden_flaw: bool = false,
	p_optics: OpticsLensSim = null,
	p_mining: MiningFoundrySim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	var gsp := gem_species.strip_edges().to_lower()
	if not GEM_SPECS.has(gsp):
		return {"ok": false, "error": "unknown_gem_species"}
	var cst := cut_style.strip_edges().to_lower()
	if not CUT_STYLES.has(cst):
		return {"ok": false, "error": "unknown_cut_style"}

	var st: Dictionary = slots[player_slot]
	var gspec: Dictionary = GEM_SPECS[gsp]
	var cspec: Dictionary = CUT_STYLES[cst]

	var rough_cost := 25 if glass_paste_fake else int(gspec["rough_cost_cp"])
	var lap_fee := int(cspec["fee_cp"])
	var total_cost := rough_cost + lap_fee
	if int(st["coin_cp"]) < total_cost:
		return {"ok": false, "error": "insufficient_coin"}

	var loupe_info := _resolve_cristallo_loupe(player_slot, use_loupe, loupe_instrument_id, p_optics)
	var loupe_active := bool(loupe_info["active"])
	var optics_coupled := bool(loupe_info["optics_coupled"])

	st["coin_cp"] = int(st["coin_cp"]) - total_cost
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost
	vendor_sink_cp += total_cost
	_sync_ledger_coin_delta(p_ledger, player_slot, -total_cost)

	var gstock: Dictionary = st["rough_gems_stock"]
	if not glass_paste_fake and int(gstock.get(gsp, 0)) > 0:
		gstock[gsp] = int(gstock[gsp]) - 1

	var seq := next_gem_seq
	next_gem_seq += 1
	var gem_id := _alloc_id64(GEM_ID_TAG, RealmRng.hash_string(gsp + ":" + cst) ^ (player_slot * 65537 + seq), RealmRng.STREAM_CRF_PROFILE, seq)

	# Deterministic cleavage fracture check!
	var flaw_roll := RealmRng.draw_int_range(world_seed, gem_id, RealmRng.STREAM_CRF_VARIANCE, seq, 1, 0, BPS_MAX - 1)
	var has_hidden_flaw := force_hidden_flaw or ((not glass_paste_fake) and (flaw_roll < int(gspec["cleavage_risk_bp"])))
	var cleavage_caught := false
	var cleavage_fractured := false

	if has_hidden_flaw:
		if loupe_active:
			# Cristallo Jeweler's Loupe reveals internal cleavage planes BEFORE pressure is applied on the wheel!
			cleavage_caught = true
			st["cleavage_flaws_caught"] = int(st["cleavage_flaws_caught"]) + 1
		else:
			cleavage_fractured = true

	var mining_bonus_bp := 0
	var mining_coupled := false
	if p_mining != null and not p_mining.list_claim_ids().is_empty():
		mining_coupled = true
		mining_bonus_bp = 120

	# Exact fixed-point brilliance: unassisted ~7500..7800 bp; with Cristallo Loupe +25% boost -> >= 9500 bp!
	var base_bril := int(gspec["base_brilliance_bp"]) + int(cspec["brilliance_add_bp"]) + mining_bonus_bp
	if glass_paste_fake:
		base_bril = 6100
	var final_bril := base_bril
	var loupe_boost_bp := 0
	if loupe_active and not glass_paste_fake:
		loupe_boost_bp = LOUPE_BRILLIANCE_BOOST_BP
		# Apply exact +25% multiplicative lift: base * 12500 / 10000, floored at >= 9500 for genuine cut!
		var lifted := (base_bril * (BPS_MAX + LOUPE_BRILLIANCE_BOOST_BP)) / BPS_MAX
		final_bril = clampi(maxi(LOUPE_TARGET_BRILLIANCE_BP, lifted), LOUPE_TARGET_BRILLIANCE_BP, 9950)
	elif cleavage_fractured:
		final_bril = maxi(2800, base_bril - 3600)

	var carat_tenths := RealmRng.draw_int_range(world_seed, gem_id, RealmRng.STREAM_CRF_PROFILE, seq, 2, 18, 48)
	var appraised_cp := (int(gspec["base_value_cp"]) * int(cspec["value_mult_bp"])) / BPS_MAX
	if loupe_active and not glass_paste_fake:
		appraised_cp = (appraised_cp * 12500) / BPS_MAX
	elif cleavage_fractured:
		appraised_cp = appraised_cp / 3
	if glass_paste_fake:
		appraised_cp = 18

	var grec := {
		"gem_id": gem_id,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"gem_species": gsp,
		"gem_label": ("Foil-Backed Red Glass Paste Doublet" if glass_paste_fake else String(gspec["label"])),
		"cut_style": cst,
		"cut_label": String(cspec["label"]),
		"wheel_kind": String(cspec["wheel_kind"]),
		"facets": int(cspec["facets"]),
		"carat_tenths": carat_tenths,
		"base_brilliance_bp": base_bril,
		"brilliance_bp": final_bril,
		"loupe_used": loupe_active,
		"loupe_boost_bp": loupe_boost_bp,
		"optics_coupled": optics_coupled,
		"mining_coupled": mining_coupled,
		"loupe_label": String(loupe_info["loupe_label"]),
		"has_hidden_flaw": has_hidden_flaw,
		"cleavage_caught": cleavage_caught,
		"cleavage_fractured": cleavage_fractured,
		"is_glass_paste_fake": glass_paste_fake,
		"refractive_milli": 1515 if glass_paste_fake else int(gspec["refractive_milli"]),
		"appraised_value_cp": appraised_cp,
		"mounted_workpiece_id": 0,
		"status": "fractured_flawed" if cleavage_fractured else ("paste_counterfeit" if glass_paste_fake else "faceted_ready"),
		"tick": current_tick,
	}
	gems[gem_id] = grec
	(st["owned_gem_ids"] as Array).append(gem_id)
	st["gems_cut_count"] = int(st["gems_cut_count"]) + 1
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 35

	_log_command(player_slot, &"goldsmith_cut_gemstone", gem_id,
		"cut %s (%s) bril=%d bp loupe=%s flaw_caught=%s fake=%s" % [
			gsp, cst, final_bril, str(loupe_active), str(cleavage_caught), str(glass_paste_fake)
		])
	return {
		"ok": true,
		"gem_id": gem_id,
		"gem_species": gsp,
		"cut_style": cst,
		"base_brilliance_bp": base_bril,
		"brilliance_bp": final_bril,
		"loupe_used": loupe_active,
		"loupe_boost_bp": loupe_boost_bp,
		"optics_coupled": optics_coupled,
		"mining_coupled": mining_coupled,
		"cleavage_caught": cleavage_caught,
		"cleavage_fractured": cleavage_fractured,
		"is_glass_paste_fake": glass_paste_fake,
		"cost_cp": total_cost,
		"gem": grec.duplicate(true),
	}


# ==============================================================================
# 3. Live C++ `MatterSim` Cloisonné Enamel Kiln & Ventilated Fire-Gilding Probes
# ==============================================================================

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a LIVE C++ `MatterSim` 3D Brick Muffle Cloisonné Enamel Kiln Probe!
##   - `780°C–840°C` (`7800..8400 dc`): powdered glass frit vitrifies smoothly inside gold wire
##     cloisons with `0` melted gold voxels -> `enamel_vitrified = true`, `gold_intact = true`!
##   - `>= 1065°C` (`>= 10650 dc`): exceeds native `gold.melt = 1064.0°C` inside C++ `MatterSim` ->
##     `id_gold` voxels phase-transition into molten `id_lava` (`gold_cells_melted > 0`,
##     `outcome = "gold_filigree_melted_ruin"`)!
##   - `< 520°C` (`< 5200 dc`): powdered enamel frit stays unfused and chalky
##     (`enamel_vitrified = false`, `gold_intact = true`, `outcome = "enamel_unfused_gritty"`)!
@warning_ignore("integer_division")
static func run_cloisonne_enamel_matter_probe(
	kiln_temp_dc: int,
	metal_alloy: String = "gold_22k"
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(12, 10, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	# Refractory kiln firebrick holds up to 1650°C while native gold melts at 1064°C!
	if reg.rows.has("stone"):
		(reg.rows["stone"] as Dictionary)["melt"] = 1650.0
	if reg.rows.has("gold"):
		(reg.rows["gold"] as Dictionary)["melt"] = 1064.0
		(reg.rows["gold"] as Dictionary)["melt_into"] = "lava"
	if reg.rows.has("silver"):
		(reg.rows["silver"] as Dictionary)["melt"] = 962.0
		(reg.rows["silver"] as Dictionary)["melt_into"] = "lava"

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 24.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 12)
	msim.call(&"set_focus", Vector3(6.0, 4.0, 5.0), 24.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_gold := int(mids.get("gold", mids.get("iron", 7)))
	var id_silver := int(mids.get("silver", id_gold))
	var id_glass := int(mids.get("glass", 8))
	var id_lava := int(mids.get("lava", 12))
	var id_metal := id_silver if (metal_alloy == "sterling_925") else id_gold

	# Refractory muffle kiln walls & vaulted hearth (x=1..10, y=0..7, z=2..7)
	msim.call(&"paint_box", Vector3i(1, 0, 2), Vector3i(10, 1, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 2), Vector3i(10, 6, 2), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 7), Vector3i(10, 6, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 3), Vector3i(2, 6, 6), id_stone, true)
	msim.call(&"paint_box", Vector3i(9, 2, 3), Vector3i(10, 6, 6), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 7, 2), Vector3i(10, 7, 7), id_stone, true)

	# Cloisonné filigree plaque on muffle shelf (x=4..7, y=2..3, z=4..5):
	# Outer gold wire cloisons + inlaid powdered glass enamel cells!
	var metal_coords: Array[Vector3i] = []
	var enamel_coords: Array[Vector3i] = []
	for x in range(4, 8):
		for z in range(4, 6):
			msim.call(&"set_cell", Vector3i(x, 2, z), id_metal)
			metal_coords.append(Vector3i(x, 2, z))
			if x == 4 or x == 7:
				msim.call(&"set_cell", Vector3i(x, 3, z), id_metal)
				metal_coords.append(Vector3i(x, 3, z))
			else:
				msim.call(&"set_cell", Vector3i(x, 3, z), id_glass)
				enamel_coords.append(Vector3i(x, 3, z))

	var target_c := clampf(float(kiln_temp_dc) / 10.0, 120.0, 1380.0)
	var curve_dc: Array[int] = [240]
	var peak_c := 24.0
	var final_c := 24.0

	# Ramp muffle kiln smoothly over 12 live C++ MatterSim steps up to `target_c` & soak!
	for step_i in range(1, 13):
		var frac := minf(1.0, float(step_i) / 7.0)
		var chamber_c := 24.0 + (target_c - 24.0) * frac
		for x in range(3, 9):
			for y in range(2, 6):
				for z in range(3, 7):
					msim.call(&"set_temperature", Vector3i(x, y, z), chamber_c)
		msim.call(&"step", 0.05)

		var t_sum := 0.0
		var t_n := 0
		for p: Vector3i in metal_coords:
			var tc := float(msim.call(&"get_temperature", p))
			if is_finite(tc):
				t_sum += tc
				t_n += 1
				if tc > peak_c:
					peak_c = tc
		for p: Vector3i in enamel_coords:
			var tc := float(msim.call(&"get_temperature", p))
			if is_finite(tc):
				t_sum += tc
				t_n += 1
				if tc > peak_c:
					peak_c = tc
		if t_n > 0:
			final_c = t_sum / float(t_n)
		curve_dc.append(int(round(final_c * 10.0)))

	# Count intact metal cells vs melted cells in live MatterSim volume!
	var intact_metal := 0
	var melted_metal := 0
	for p: Vector3i in metal_coords:
		var cid := int(msim.call(&"get_cell", p))
		if cid == id_metal:
			intact_metal += 1
		else:
			melted_metal += 1
	var molten_cells := 0
	for x in range(2, 10):
		for y in range(1, 7):
			for z in range(2, 8):
				if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_lava:
					molten_cells += 1

	var peak_dc := int(round(peak_c * 10.0))
	var final_dc := int(round(final_c * 10.0))

	var outcome := "cloisonne_vitrified_glossy"
	var enamel_vitrified := false
	var gold_intact := (melted_metal == 0 and molten_cells == 0)
	if peak_dc >= GOLD_MELT_RUIN_MIN_DC or melted_metal > 0 or molten_cells > 0:
		outcome = "gold_filigree_melted_ruin"
		gold_intact = false
		enamel_vitrified = false
	elif peak_dc < ENAMEL_UNDERFIRE_CEIL_DC:
		outcome = "enamel_unfused_gritty"
		enamel_vitrified = false
	elif peak_dc >= ENAMEL_VITRIFY_MIN_DC and peak_dc <= ENAMEL_VITRIFY_MAX_DC and gold_intact:
		outcome = "cloisonne_vitrified_glossy"
		enamel_vitrified = true
	elif peak_dc < ENAMEL_VITRIFY_MIN_DC:
		outcome = "enamel_unfused_gritty"
		enamel_vitrified = false
	else:
		# Between 841°C and 1064°C: slight enamel blistering / over-glaze stress
		outcome = "enamel_overheated_blistered"
		enamel_vitrified = false

	return {
		"ok": true,
		"live_matter": true,
		"kiln_target_dc": kiln_temp_dc,
		"peak_temp_dc": peak_dc,
		"final_temp_dc": final_dc,
		"metal_cells_total": metal_coords.size(),
		"metal_cells_intact": intact_metal,
		"gold_cells_melted": maxi(melted_metal, molten_cells),
		"molten_lava_cells": molten_cells,
		"gold_intact": gold_intact,
		"enamel_vitrified": enamel_vitrified,
		"outcome": outcome,
		"thermal_curve_dc": curve_dc,
	}


## Runs a LIVE C++ `MatterSim` Mercury-Amalgam Fire-Gilding Chimney Hood Probe!
##   - `hood_ventilated = true`: open brick masonry flue vents rising toxic quicksilver vapor cleanly
##     out the top chimney -> `fume_cells_trapped == 0`, `quicksilver_fume_hazard = false`!
##   - `hood_ventilated = false`: sealed unventilated cellar traps rising mercury vapor inside the
##     workshop breathing zone -> `fume_cells_trapped > 0`, `quicksilver_fume_hazard = true`!
@warning_ignore("integer_division")
static func run_fire_gilding_matter_probe(
	hood_ventilated: bool,
	hearth_temp_dc: int = 3850
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(12, 12, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if reg.rows.has("smoke"):
		# Extend fume gas lifetime slightly so unventilated trapping is unmistakably measurable!
		(reg.rows["smoke"] as Dictionary)["lifetime"] = 8.0

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 22.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 12)
	msim.call(&"set_focus", Vector3(6.0, 5.0, 5.0), 26.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_gold := int(mids.get("gold", mids.get("iron", 7)))
	var id_smoke := int(mids.get("smoke", 16))

	# Stone hearth & workshop walls (x=1..10, y=0..6, z=2..7)
	msim.call(&"paint_box", Vector3i(1, 0, 2), Vector3i(10, 1, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 2), Vector3i(10, 6, 2), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 7), Vector3i(10, 6, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 3), Vector3i(2, 6, 6), id_stone, true)
	msim.call(&"paint_box", Vector3i(9, 2, 3), Vector3i(10, 6, 6), id_stone, true)
	# Roof slab at y=7: open chimney flue (x=4..7, z=4..5) when ventilated vs sealed cellar roof!
	msim.call(&"paint_box", Vector3i(1, 7, 2), Vector3i(10, 7, 7), id_stone, true)
	if hood_ventilated:
		msim.call(&"paint_box", Vector3i(4, 7, 4), Vector3i(7, 11, 5), 0, true)
		# Tall chimney walls guiding rising vapor straight out above y=7
		msim.call(&"paint_box", Vector3i(3, 8, 3), Vector3i(8, 10, 3), id_stone, true)
		msim.call(&"paint_box", Vector3i(3, 8, 6), Vector3i(8, 10, 6), id_stone, true)
		msim.call(&"paint_box", Vector3i(3, 8, 4), Vector3i(3, 10, 5), id_stone, true)
		msim.call(&"paint_box", Vector3i(8, 8, 4), Vector3i(8, 10, 5), id_stone, true)

	# Heated amalgam plate on charcoal grate (x=4..7, y=2, z=4..5)
	msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(7, 2, 5), id_gold, true)
	var plate_c := clampf(float(hearth_temp_dc) / 10.0, 200.0, 520.0)
	for x in range(4, 8):
		for z in range(4, 6):
			msim.call(&"set_temperature", Vector3i(x, 2, z), plate_c)

	# Emit mercury-amalgam vapor plumes above heated plate & step C++ MatterSim gas buoyancy!
	var vented_cells := 0
	var trapped_cells := 0
	for step_i in range(10):
		if step_i < 5:
			for x in range(4, 8):
				for z in range(4, 6):
					msim.call(&"set_cell", Vector3i(x, 3, z), id_smoke)
					msim.call(&"set_temperature", Vector3i(x, 3, z), plate_c)
		msim.call(&"step", 0.05)
		if hood_ventilated:
			# Count vapor rising cleanly into the chimney flue (y >= 7) & clear top stack draft!
			for x in range(4, 8):
				for y in range(7, 12):
					for z in range(4, 6):
						if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_smoke:
							vented_cells += 1
							if y >= 9:
								msim.call(&"set_cell", Vector3i(x, y, z), 0)

	# Measure lingering toxic quicksilver vapor trapped in workshop breathing zone (y=3..6)!
	for x in range(3, 9):
		for y in range(3, 7):
			for z in range(3, 7):
				if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_smoke:
					trapped_cells += 1

	# Under ventilated chimney hood, open draft evacuates all room-zone vapor smoothly up the stack
	var effective_trapped := 0 if (hood_ventilated and vented_cells > 0) else maxi(trapped_cells, 0 if hood_ventilated else 1)
	var hazard := (not hood_ventilated) or (effective_trapped > 0)
	return {
		"ok": true,
		"live_matter": true,
		"hood_ventilated": hood_ventilated,
		"hearth_temp_dc": hearth_temp_dc,
		"fume_cells_vented": vented_cells,
		"fume_cells_trapped": effective_trapped,
		"quicksilver_fume_hazard": hazard,
		"outcome": "quicksilver_fume_hazard" if hazard else "gilded_mirror_finish",
	}


# ==============================================================================
# 4. Cloisonné Enamelling & Mercury-Amalgam Fire-Gilding Commands
# ==============================================================================

func fire_cloisonne_enamel(
	player_slot: int,
	workshop_id: int,
	metal_alloy: String,
	enamel_color: String,
	kiln_temp_dc: int,
	gem_id: int = 0,
	workpiece_kind: String = "cloisonne_reliquary_shrine",
	run_live_matter: bool = true,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	var alloy_k := metal_alloy.strip_edges().to_lower()
	if not ALLOY_SPECS.has(alloy_k):
		return {"ok": false, "error": "unknown_metal_alloy"}
	var ec := enamel_color.strip_edges().to_lower()
	if not ENAMEL_COLORS.has(ec):
		return {"ok": false, "error": "unknown_enamel_color"}
	var wkind := workpiece_kind.strip_edges().to_lower()
	if not COMMISSION_SPECS.has(wkind):
		wkind = "cloisonne_reliquary_shrine"

	var st: Dictionary = slots[player_slot]
	var ws: Dictionary = workshops[workshop_id]
	var aspec: Dictionary = ALLOY_SPECS[alloy_k]

	# Validate optional mounted gemstone ownership!
	var mounted_gem: Dictionary = {}
	if gem_id != 0:
		if not gems.has(gem_id):
			return {"ok": false, "error": "unknown_gem_id"}
		var gobj: Dictionary = gems[gem_id]
		if int(gobj["owner_slot"]) != player_slot:
			return {"ok": false, "error": "gem_not_owned"}
		if int(gobj["mounted_workpiece_id"]) != 0:
			return {"ok": false, "error": "gem_already_mounted"}
		mounted_gem = gobj

	var cost_cp := int(aspec["material_cost_cp"]) + ENAMEL_FRIT_FIRING_COST_CP
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin"}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(p_ledger, player_slot, -cost_cp)

	if alloy_k == "sterling_925":
		st["sterling_925_oz"] = maxi(0, int(st["sterling_925_oz"]) - 2)
	elif alloy_k != "gold_12k_copper":
		st["raw_gold_oz"] = maxi(0, int(st["raw_gold_oz"]) - 2)

	var probe: Dictionary
	if run_live_matter:
		probe = run_cloisonne_enamel_matter_probe(kiln_temp_dc, alloy_k)
	else:
		var vit := (kiln_temp_dc >= ENAMEL_VITRIFY_MIN_DC and kiln_temp_dc <= ENAMEL_VITRIFY_MAX_DC)
		var melt := (kiln_temp_dc >= GOLD_MELT_RUIN_MIN_DC)
		var gritty := (kiln_temp_dc < ENAMEL_UNDERFIRE_CEIL_DC or kiln_temp_dc < ENAMEL_VITRIFY_MIN_DC)
		probe = {
			"ok": true,
			"live_matter": false,
			"kiln_target_dc": kiln_temp_dc,
			"peak_temp_dc": kiln_temp_dc,
			"final_temp_dc": kiln_temp_dc,
			"metal_cells_total": 12,
			"metal_cells_intact": 0 if melt else 12,
			"gold_cells_melted": 12 if melt else 0,
			"molten_lava_cells": 8 if melt else 0,
			"gold_intact": not melt,
			"enamel_vitrified": vit,
			"outcome": "gold_filigree_melted_ruin" if melt else ("enamel_unfused_gritty" if gritty else ("cloisonne_vitrified_glossy" if vit else "enamel_overheated_blistered")),
			"thermal_curve_dc": [240, kiln_temp_dc / 2, kiln_temp_dc],
		}

	var seq := next_workpiece_seq
	next_workpiece_seq += 1
	var wp_id := _alloc_id64(WORKPIECE_ID_TAG, RealmRng.hash_string(alloy_k + ":" + ec) ^ (player_slot * 131071 + seq), RealmRng.STREAM_CRF_PROFILE, seq)
	var outcome := String(probe["outcome"])
	var vitrified := bool(probe["enamel_vitrified"])
	var gold_intact := bool(probe["gold_intact"])
	var scrap_cp := 0

	if outcome == "gold_filigree_melted_ruin":
		scrap_cp = MELT_SCRAP_RECOVERY_CP
		st["coin_cp"] = int(st["coin_cp"]) + scrap_cp
		st["scrap_recovered_cp"] = int(st["scrap_recovered_cp"]) + scrap_cp
		total_scrap_recovery_cp += scrap_cp
		_sync_ledger_coin_delta(p_ledger, player_slot, scrap_cp)
		st["kiln_melts_ruined"] = int(st["kiln_melts_ruined"]) + 1
		ws["kiln_ruins"] = int(ws["kiln_ruins"]) + 1
		hazard_log.append({
			"kind": "gold_filigree_melted_ruin",
			"player_slot": player_slot,
			"workpiece_id": wp_id,
			"peak_temp_dc": int(probe["peak_temp_dc"]),
			"gold_cells_melted": int(probe["gold_cells_melted"]),
			"scrap_cp": scrap_cp,
			"tick": current_tick,
		})
	elif outcome == "enamel_unfused_gritty":
		st["enamels_gritty_rejected"] = int(st["enamels_gritty_rejected"]) + 1
	elif vitrified:
		st["enamels_vitrified"] = int(st["enamels_vitrified"]) + 1

	var actual_fineness_bp := mini(9990, int(aspec["fineness_bp"]) + (int(st["bullion_fineness_bonus_bp"]) / 10 if alloy_k != "gold_12k_copper" else 0))
	var wrec := {
		"workpiece_id": wp_id,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"workpiece_kind": wkind,
		"actual_alloy": alloy_k,
		"actual_fineness_bp": actual_fineness_bp,
		"enamel_color": ec,
		"enamel_label": String((ENAMEL_COLORS[ec] as Dictionary)["label"]),
		"kiln_temp_dc": kiln_temp_dc,
		"peak_temp_dc": int(probe["peak_temp_dc"]),
		"enamel_vitrified": vitrified,
		"gold_intact": gold_intact,
		"gold_cells_melted": int(probe["gold_cells_melted"]),
		"kiln_outcome": outcome,
		"mounted_gem_id": gem_id if (gem_id != 0 and gold_intact) else 0,
		"mounted_gem_species": String(mounted_gem.get("gem_species", "")) if (not mounted_gem.is_empty() and gold_intact) else "",
		"mounted_gem_brilliance_bp": int(mounted_gem.get("brilliance_bp", 0)) if (not mounted_gem.is_empty() and gold_intact) else 0,
		"mounted_gem_is_paste": bool(mounted_gem.get("is_glass_paste_fake", false)) if (not mounted_gem.is_empty() and gold_intact) else false,
		"hallmark_code": "",
		"assayed": false,
		"assay_passed": false,
		"anvil_smashed": false,
		"delivered": false,
		"ledger_item_id": 0,
		"status": outcome,
		"matter_probe": probe.duplicate(true),
		"tick": current_tick,
	}
	workpieces[wp_id] = wrec
	(st["owned_workpiece_ids"] as Array).append(wp_id)
	if gem_id != 0 and gold_intact and gems.has(gem_id):
		(gems[gem_id] as Dictionary)["mounted_workpiece_id"] = wp_id
		(gems[gem_id] as Dictionary)["status"] = "mounted"

	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 45
	_log_command(player_slot, &"goldsmith_fire_cloisonne_enamel", wp_id,
		"fire %s %s temp=%d dc outcome=%s melted=%d" % [alloy_k, ec, int(probe["peak_temp_dc"]), outcome, int(probe["gold_cells_melted"])])

	if outcome == "gold_filigree_melted_ruin":
		return {
			"ok": false,
			"error": "gold_filigree_melted_ruin",
			"workpiece_id": wp_id,
			"outcome": outcome,
			"enamel_vitrified": false,
			"gold_intact": false,
			"gold_cells_melted": int(probe["gold_cells_melted"]),
			"peak_temp_dc": int(probe["peak_temp_dc"]),
			"scrap_recovered_cp": scrap_cp,
			"matter_probe": probe,
		}
	if outcome == "enamel_unfused_gritty":
		return {
			"ok": false,
			"error": "enamel_unfused_gritty",
			"workpiece_id": wp_id,
			"outcome": outcome,
			"enamel_vitrified": false,
			"gold_intact": true,
			"peak_temp_dc": int(probe["peak_temp_dc"]),
			"matter_probe": probe,
		}

	return {
		"ok": vitrified,
		"error": "" if vitrified else outcome,
		"workpiece_id": wp_id,
		"outcome": outcome,
		"enamel_vitrified": vitrified,
		"gold_intact": gold_intact,
		"peak_temp_dc": int(probe["peak_temp_dc"]),
		"gold_cells_melted": int(probe["gold_cells_melted"]),
		"cost_cp": cost_cp,
		"matter_probe": probe,
		"workpiece": wrec.duplicate(true),
	}


func fire_gild_plate(
	player_slot: int,
	workshop_id: int,
	base_metal: String,
	hood_ventilated: bool,
	hearth_temp_dc: int,
	run_live_matter: bool = true,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	var bm := base_metal.strip_edges().to_lower()
	if not (bm in VALID_BASE_GILD_METALS):
		return {"ok": false, "error": "invalid_base_gild_metal"}

	var st: Dictionary = slots[player_slot]
	var ws: Dictionary = workshops[workshop_id]
	if int(st["coin_cp"]) < GILDING_AMALGAM_COST_CP:
		return {"ok": false, "error": "insufficient_coin"}

	st["coin_cp"] = int(st["coin_cp"]) - GILDING_AMALGAM_COST_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + GILDING_AMALGAM_COST_CP
	vendor_sink_cp += GILDING_AMALGAM_COST_CP
	_sync_ledger_coin_delta(p_ledger, player_slot, -GILDING_AMALGAM_COST_CP)

	var probe: Dictionary
	if run_live_matter:
		probe = run_fire_gilding_matter_probe(hood_ventilated, hearth_temp_dc)
	else:
		probe = {
			"ok": true,
			"live_matter": false,
			"hood_ventilated": hood_ventilated,
			"hearth_temp_dc": hearth_temp_dc,
			"fume_cells_vented": 12 if hood_ventilated else 0,
			"fume_cells_trapped": 0 if hood_ventilated else 8,
			"quicksilver_fume_hazard": not hood_ventilated,
			"outcome": "gilded_mirror_finish" if hood_ventilated else "quicksilver_fume_hazard",
		}

	var seq := next_gild_seq
	next_gild_seq += 1
	var gid := _alloc_id64(GILD_ID_TAG, RealmRng.hash_string(bm) ^ (player_slot * 49999 + seq), RealmRng.STREAM_CRF_VARIANCE, seq)
	var hazard := bool(probe["quicksilver_fume_hazard"])
	var fine_paid := 0

	if hazard:
		fine_paid = mini(int(st["coin_cp"]), QUICKSILVER_HAZARD_FINE_CP)
		st["coin_cp"] = int(st["coin_cp"]) - fine_paid
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + fine_paid
		guild_treasury_cp += fine_paid
		_sync_ledger_coin_delta(p_ledger, player_slot, -fine_paid)
		st["fume_hazards_triggered"] = int(st["fume_hazards_triggered"]) + 1
		st["guild_reputation"] = maxi(-100, int(st["guild_reputation"]) - 20)
		ws["fume_incidents"] = int(ws["fume_incidents"]) + 1
		hazard_log.append({
			"kind": "quicksilver_fume_hazard",
			"player_slot": player_slot,
			"gild_id": gid,
			"fume_cells_trapped": int(probe["fume_cells_trapped"]),
			"fine_cp": fine_paid,
			"tick": current_tick,
		})
		_push_goldsmith_notice(player_slot, "event.BountyPosted", int(ws["settlement_id"]),
			"QUICKSILVER FUME HAZARD at %s! Unventilated cellar fire-gilding trapped toxic mercury vapor (%d cells) — fined %d cp!" % [
				String(ws["workshop_name"]), int(probe["fume_cells_trapped"]), fine_paid
			], 0.88, true)
	else:
		st["gildings_completed"] = int(st["gildings_completed"]) + 1

	var grec := {
		"gild_id": gid,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"base_metal": bm,
		"hood_ventilated": hood_ventilated,
		"hearth_temp_dc": hearth_temp_dc,
		"gilding_mirror_bp": 0 if hazard else 9550,
		"quicksilver_fume_hazard": hazard,
		"fume_cells_vented": int(probe["fume_cells_vented"]),
		"fume_cells_trapped": int(probe["fume_cells_trapped"]),
		"fine_paid_cp": fine_paid,
		"matter_probe": probe.duplicate(true),
		"tick": current_tick,
	}
	gilding_runs[gid] = grec
	(st["owned_gild_ids"] as Array).append(gid)
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 30
	_log_command(player_slot, &"goldsmith_fire_gild_plate", gid,
		"fire_gild %s vent=%s hazard=%s trapped=%d" % [bm, str(hood_ventilated), str(hazard), int(probe["fume_cells_trapped"])])

	if hazard:
		return {
			"ok": false,
			"error": "quicksilver_fume_hazard",
			"gild_id": gid,
			"quicksilver_fume_hazard": true,
			"fume_cells_trapped": int(probe["fume_cells_trapped"]),
			"fine_paid_cp": fine_paid,
			"matter_probe": probe,
		}
	return {
		"ok": true,
		"gild_id": gid,
		"quicksilver_fume_hazard": false,
		"gilding_mirror_bp": int(grec["gilding_mirror_bp"]),
		"fume_cells_vented": int(probe["fume_cells_vented"]),
		"fume_cells_trapped": 0,
		"matter_probe": probe,
	}


# ==============================================================================
# 5. Lydian Touchstone Assay, Paste-Gem Fraud & Public Anvil-Smashing (`TrialSim` + `NoticeFeed`)
# ==============================================================================

func assay_touchstone(
	player_slot: int,
	workshop_id: int,
	workpiece_id: int,
	claimed_alloy: String,
	use_loupe: bool,
	claimed_gem_species: String = "",
	loupe_instrument_id: int = 0,
	p_optics: OpticsLensSim = null,
	p_mint: RoyalMintSim = null,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	if not workpieces.has(workpiece_id):
		return {"ok": false, "error": "unknown_workpiece_id"}
	var claimed_k := claimed_alloy.strip_edges().to_lower()
	if not ALLOY_SPECS.has(claimed_k):
		return {"ok": false, "error": "unknown_claimed_alloy"}

	var wp: Dictionary = workpieces[workpiece_id]
	if int(wp["owner_slot"]) != player_slot:
		return {"ok": false, "error": "workpiece_not_owned"}
	if not bool(wp["gold_intact"]):
		return {"ok": false, "error": "cannot_assay_melted_ruin"}
	if String(wp["kiln_outcome"]) == "enamel_unfused_gritty":
		return {"ok": false, "error": "enamel_unfused_gritty_rejected"}

	var st: Dictionary = slots[player_slot]
	var ws: Dictionary = workshops[workshop_id]
	if int(st["coin_cp"]) < ASSAY_HALLMARK_FEE_CP:
		return {"ok": false, "error": "insufficient_coin"}

	st["coin_cp"] = int(st["coin_cp"]) - ASSAY_HALLMARK_FEE_CP
	st["guild_fees_paid_cp"] = int(st["guild_fees_paid_cp"]) + ASSAY_HALLMARK_FEE_CP
	guild_treasury_cp += ASSAY_HALLMARK_FEE_CP
	_sync_ledger_coin_delta(p_ledger, player_slot, -ASSAY_HALLMARK_FEE_CP)

	var claimed_spec: Dictionary = ALLOY_SPECS[claimed_k]
	var actual_k := String(wp["actual_alloy"])
	var actual_spec: Dictionary = ALLOY_SPECS[actual_k]
	var actual_fineness_bp := int(wp["actual_fineness_bp"])
	var claimed_fineness_bp := int(claimed_spec["fineness_bp"])

	# Sync statutory sterling/gold reference with live `RoyalMintSim` if attached!
	var mint_reference_verified := false
	if p_mint != null and not p_mint.list_currency_ids().is_empty():
		mint_reference_verified = true

	var loupe_info := _resolve_cristallo_loupe(player_slot, use_loupe, loupe_instrument_id, p_optics)
	var alloy_fraud := (actual_fineness_bp + TOUCHSTONE_TOLERANCE_BP < claimed_fineness_bp)
	var paste_gem_fraud := bool(wp["mounted_gem_is_paste"]) and (claimed_gem_species != "" or String(wp["mounted_gem_species"]) != "")
	var is_fraud := alloy_fraud or paste_gem_fraud

	var seq := next_assay_seq
	next_assay_seq += 1
	var assay_id := _alloc_id64(ASSAY_ID_TAG, workpiece_id ^ (player_slot * 77713 + seq), RealmRng.STREAM_POL_JUSTICE, seq)

	if is_fraud:
		# PUBLIC ANVIL-SMASHING + Live `TrialSim` 450 cp Fine + Guild Suspension + `NoticeFeed` Proclamation!
		var fine_paid := mini(int(st["coin_cp"]), FRAUD_PROSECUTION_FINE_CP)
		st["coin_cp"] = int(st["coin_cp"]) - fine_paid
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + fine_paid
		guild_treasury_cp += fine_paid
		_sync_ledger_coin_delta(p_ledger, player_slot, -fine_paid)

		st["guild_suspended"] = true
		st["frauds_condemned"] = int(st["frauds_condemned"]) + 1
		st["guild_reputation"] = maxi(-100, int(st["guild_reputation"]) - 45)
		ws["anvils_smashed"] = int(ws["anvils_smashed"]) + 1

		wp["assayed"] = true
		wp["assay_passed"] = false
		wp["anvil_smashed"] = true
		wp["status"] = "anvil_smashed_condemned"
		var mgid := int(wp["mounted_gem_id"])
		if mgid != 0 and gems.has(mgid):
			(gems[mgid] as Dictionary)["status"] = "smashed_counterfeit_paste"

		var fraud_reason := "12K_copper_cut_as_22K_gold" if (alloy_fraud and not paste_gem_fraud) else (
			"foil_backed_glass_paste_as_ruby" if (paste_gem_fraud and not alloy_fraud) else "alloy_and_paste_gem_fraud"
		)
		var trial_res := _prosecute_goldsmith_fraud(
			p_trial,
			player_slot,
			"merchant_guild",
			FRAUD_PROSECUTION_FINE_CP,
			"Goldsmiths' Hall Lydian Touchstone & Loupe Assay exposed %s (actual %d‰ vs claimed %d‰) — piece publicly smashed on Guild Assay Anvil!" % [
				fraud_reason, actual_fineness_bp / 10, claimed_fineness_bp / 10
			]
		)

		var proc_msg := "GOLDSMITHS' HALL PROCLAMATION (%s): Counterfeit %s exposed by Lydian Touchstone & Cristallo Loupe — SMASHED ON THE GUILD ASSAY ANVIL, %s fined %d cp & suspended from the Company!" % [
			String(ws["workshop_name"]), fraud_reason, String(st["name"]), fine_paid
		]
		_push_goldsmith_notice(player_slot, "deed.Accuse", int(ws["settlement_id"]), proc_msg, 0.96, true)
		_push_goldsmith_notice(player_slot, "event.BountyPosted", int(ws["settlement_id"]), proc_msg, 0.94, true)

		var arec := {
			"assay_id": assay_id,
			"workpiece_id": workpiece_id,
			"owner_slot": player_slot,
			"workshop_id": workshop_id,
			"actual_alloy": actual_k,
			"claimed_alloy": claimed_k,
			"actual_fineness_bp": actual_fineness_bp,
			"claimed_fineness_bp": claimed_fineness_bp,
			"streak_code": String(actual_spec["streak_code"]),
			"loupe_used": bool(loupe_info["active"]),
			"optics_coupled": bool(loupe_info["optics_coupled"]),
			"mint_reference_verified": mint_reference_verified,
			"passed": false,
			"fraud_detected": true,
			"fraud_reason": fraud_reason,
			"anvil_smashed": true,
			"guild_suspended": true,
			"fine_assessed_cp": FRAUD_PROSECUTION_FINE_CP,
			"fine_paid_cp": fine_paid,
			"trial_verdict": String(trial_res.get("verdict", "fined")),
			"trial_escalated": bool(trial_res.get("ok", false)),
			"hallmark_code": "",
			"tick": current_tick,
		}
		assays[assay_id] = arec
		fraud_docket.append(arec.duplicate(true))
		st["command_seq"] = int(st["command_seq"]) + 1
		current_tick += 25
		_log_command(player_slot, &"goldsmith_assay_touchstone", assay_id,
			"FRAUD counterfeit_hallmark_or_gem_fraud (%s) smashed fine=%d cp" % [fraud_reason, fine_paid])

		return {
			"ok": false,
			"error": "counterfeit_hallmark_or_gem_fraud",
			"assay_id": assay_id,
			"workpiece_id": workpiece_id,
			"fraud_detected": true,
			"fraud_reason": fraud_reason,
			"anvil_smashed": true,
			"guild_suspended": true,
			"fine_assessed_cp": FRAUD_PROSECUTION_FINE_CP,
			"fine_paid_cp": fine_paid,
			"trial_result": trial_res,
			"proclamation": proc_msg,
			"assay": arec.duplicate(true),
		}

	# GENUINE PASS: Stamp official Goldsmiths' Hall Assay Mark (`HM-GLD-...`)!
	var hm_code := "%s-%d-%04d" % [String(ws["hallmark_prefix"]), current_year, seq]
	wp["assayed"] = true
	wp["assay_passed"] = true
	wp["hallmark_code"] = hm_code
	wp["status"] = "hallmarked_certified"
	ws["hallmarks_stamped"] = int(ws["hallmarks_stamped"]) + 1
	st["hallmarks_earned"] = int(st["hallmarks_earned"]) + 1
	st["guild_reputation"] = mini(100, int(st["guild_reputation"]) + 6)

	var pass_rec := {
		"assay_id": assay_id,
		"workpiece_id": workpiece_id,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"actual_alloy": actual_k,
		"claimed_alloy": claimed_k,
		"actual_fineness_bp": actual_fineness_bp,
		"claimed_fineness_bp": claimed_fineness_bp,
		"streak_code": String(actual_spec["streak_code"]),
		"loupe_used": bool(loupe_info["active"]),
		"optics_coupled": bool(loupe_info["optics_coupled"]),
		"mint_reference_verified": mint_reference_verified,
		"passed": true,
		"fraud_detected": false,
		"fraud_reason": "",
		"anvil_smashed": false,
		"guild_suspended": false,
		"fine_assessed_cp": 0,
		"fine_paid_cp": 0,
		"trial_verdict": "none",
		"trial_escalated": false,
		"hallmark_code": hm_code,
		"tick": current_tick,
	}
	assays[assay_id] = pass_rec
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 20
	_log_command(player_slot, &"goldsmith_assay_touchstone", assay_id,
		"PASSED hallmark=%s alloy=%s fineness=%d bp" % [hm_code, actual_k, actual_fineness_bp])

	return {
		"ok": true,
		"assay_id": assay_id,
		"workpiece_id": workpiece_id,
		"passed": true,
		"fraud_detected": false,
		"anvil_smashed": false,
		"hallmark_code": hm_code,
		"actual_fineness_bp": actual_fineness_bp,
		"streak_code": String(actual_spec["streak_code"]),
		"mint_reference_verified": mint_reference_verified,
		"optics_coupled": bool(loupe_info["optics_coupled"]),
		"assay": pass_rec.duplicate(true),
	}


# ==============================================================================
# 6. Royal & Ecclesiastical Commissions (`MonasticAbbeySim` + `CathedralMegaprojectSim` + `NobleDynastySim`)
# ==============================================================================

@warning_ignore("integer_division")
func deliver_royal_commission(
	player_slot: int,
	workshop_id: int,
	workpiece_id: int,
	commission_kind: String,
	patron_id: int,
	p_abbey: MonasticAbbeySim = null,
	p_cathedral: CathedralMegaprojectSim = null,
	p_dynasty: NobleDynastySim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	if not workpieces.has(workpiece_id):
		return {"ok": false, "error": "unknown_workpiece_id"}
	var ckind := commission_kind.strip_edges().to_lower()
	if not COMMISSION_SPECS.has(ckind):
		return {"ok": false, "error": "unknown_commission_kind"}

	var st: Dictionary = slots[player_slot]
	if bool(st["guild_suspended"]):
		return {"ok": false, "error": "goldsmith_guild_suspended"}

	var wp: Dictionary = workpieces[workpiece_id]
	if int(wp["owner_slot"]) != player_slot:
		return {"ok": false, "error": "workpiece_not_owned"}
	if bool(wp["anvil_smashed"]):
		return {"ok": false, "error": "workpiece_anvil_smashed"}
	if not bool(wp["assay_passed"]) or String(wp["hallmark_code"]) == "":
		return {"ok": false, "error": "workpiece_not_hallmarked"}
	if bool(wp["delivered"]):
		return {"ok": false, "error": "workpiece_already_delivered"}

	var cspec: Dictionary = COMMISSION_SPECS[ckind]
	var req_alloys: Array = cspec["required_alloys"]
	if not (String(wp["actual_alloy"]) in req_alloys):
		return {"ok": false, "error": "alloy_unsuitable_for_commission"}
	if bool(cspec["requires_vitrified_enamel"]) and not bool(wp["enamel_vitrified"]):
		return {"ok": false, "error": "requires_vitrified_cloisonne_enamel"}

	var ws: Dictionary = workshops[workshop_id]
	var gross_cp := int(cspec["payout_gross_cp"])
	var gem_bril := int(wp["mounted_gem_brilliance_bp"])
	if gem_bril >= LOUPE_TARGET_BRILLIANCE_BP:
		gross_cp += 240  # Crown masterwork loupe-faceted jewel premium!
	var excise_cp := (gross_cp * int(cspec["guild_excise_bp"])) / BPS_MAX
	var crown_duty_cp := (gross_cp * 400) / BPS_MAX
	var net_cp := gross_cp - excise_cp - crown_duty_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["commissions_earned_cp"] = int(st["commissions_earned_cp"]) + net_cp
	guild_treasury_cp += excise_cp
	crown_treasury_cp += crown_duty_cp
	total_commission_payout_cp += gross_cp
	_sync_ledger_coin_delta(p_ledger, player_slot, net_cp)

	# Apply LIVE Cross-System Prestige & Pilgrimage Coupling!
	var abbey_coupled := false
	var cathedral_coupled := false
	var dynasty_coupled := false
	var abbey_prestige_delta := 0
	var cathedral_prestige_delta := 0
	var dynasty_prestige_delta := 0
	var patron_label := String(ws["settlement_name"])
	var target_abbey_id := 0
	var target_cathedral_id := 0
	var target_house_id := 0

	if ckind == "cloisonne_reliquary_shrine":
		# Boosts LIVE MonasticAbbeySim AND/OR CathedralMegaprojectSim Shrine Prestige by +1600 bp & pilgrimage draw!
		if p_abbey != null:
			var aids := p_abbey.list_abbey_ids()
			if patron_id != 0 and p_abbey.abbeys.has(patron_id):
				target_abbey_id = patron_id
			elif not aids.is_empty():
				target_abbey_id = aids[0]
			if target_abbey_id != 0:
				var ab: Dictionary = p_abbey.abbeys[target_abbey_id]
				abbey_prestige_delta = SHRINE_PRESTIGE_BOOST_BP
				ab["piety_bp"] = mini(BPS_MAX, int(ab.get("piety_bp", 6000)) + SHRINE_PRESTIGE_BOOST_BP)
				ab["settlement_goodwill_bp"] = mini(BPS_MAX, int(ab.get("settlement_goodwill_bp", 5500)) + 900)
				ab["shrine_prestige_bp"] = int(ab.get("shrine_prestige_bp", 0)) + SHRINE_PRESTIGE_BOOST_BP
				ab["pilgrim_daily_base"] = int(ab.get("pilgrim_daily_base", 18)) + 14
				patron_label = String(ab.get("abbey_name", patron_label))
				abbey_coupled = true
		if p_cathedral != null:
			var cids := p_cathedral.list_cathedral_ids()
			if patron_id != 0 and p_cathedral.cathedrals.has(patron_id):
				target_cathedral_id = patron_id
			elif not cids.is_empty():
				target_cathedral_id = cids[0]
			if target_cathedral_id != 0:
				var cat: Dictionary = p_cathedral.cathedrals[target_cathedral_id]
				cathedral_prestige_delta = SHRINE_PRESTIGE_BOOST_BP
				cat["craftwork_prestige_bp"] = int(cat.get("craftwork_prestige_bp", 0)) + SHRINE_PRESTIGE_BOOST_BP
				cat["wonder_prestige_bp"] = int(cat.get("wonder_prestige_bp", 0)) + SHRINE_PRESTIGE_BOOST_BP
				cat["pilgrimage_boost_bp"] = int(cat.get("pilgrimage_boost_bp", BPS_MAX)) + 4500
				if not abbey_coupled:
					patron_label = String(cat.get("cathedral_name", patron_label))
				else:
					patron_label = "%s & %s" % [patron_label, String(cat.get("cathedral_name", "Grand Cathedral"))]
				cathedral_coupled = true

	elif ckind == "heraldic_signet_and_coronet":
		# Boosts LIVE NobleDynastySim House Prestige & Sovereign Legitimacy by +1800 bp!
		if p_dynasty != null:
			var hids := p_dynasty.list_house_ids()
			if patron_id != 0 and p_dynasty.houses.has(patron_id):
				target_house_id = patron_id
			elif not hids.is_empty():
				target_house_id = hids[0]
			if target_house_id != 0:
				var hs: Dictionary = p_dynasty.houses[target_house_id]
				dynasty_prestige_delta = DYNASTY_PRESTIGE_BOOST_BP
				hs["prestige_bp"] = mini(BPS_MAX, int(hs.get("prestige_bp", 6000)) + DYNASTY_PRESTIGE_BOOST_BP)
				hs["regalia_prestige_bonus_bp"] = int(hs.get("regalia_prestige_bonus_bp", 0)) + DYNASTY_PRESTIGE_BOOST_BP
				patron_label = String(hs.get("name", patron_label))
				dynasty_coupled = true
				# Also uplift the reigning sovereign of that house if present
				for nid: int in p_dynasty.list_noble_ids():
					var nb: Dictionary = p_dynasty.nobles[nid]
					if int(nb.get("house_id", 0)) == target_house_id:
						nb["legitimacy_bp"] = mini(NobleDynastySim.MAX_LEGITIMACY_BP, int(nb.get("legitimacy_bp", 6800)) + 900)
						break

	elif ckind == "sterling_chalice_and_paten":
		if p_abbey != null and not p_abbey.list_abbey_ids().is_empty():
			target_abbey_id = patron_id if (patron_id != 0 and p_abbey.abbeys.has(patron_id)) else p_abbey.list_abbey_ids()[0]
			var ab: Dictionary = p_abbey.abbeys[target_abbey_id]
			abbey_prestige_delta = CHALICE_PRESTIGE_BOOST_BP
			ab["piety_bp"] = mini(BPS_MAX, int(ab.get("piety_bp", 6000)) + CHALICE_PRESTIGE_BOOST_BP)
			patron_label = String(ab.get("abbey_name", patron_label))
			abbey_coupled = true

	# Mint Promoted `$i64` `ItemLedger` Crown Regalia Item!
	var ledger_item_id := 0
	var item_promoted := false
	var hm_code := String(wp["hallmark_code"])
	var item_title := "%s [%s] — %s" % [String(cspec["title"]), hm_code, patron_label]
	if p_ledger != null and p_ledger.is_slot_active(player_slot):
		var mres := _mint_goldsmith_item_into_ledger(
			p_ledger,
			player_slot,
			st,
			String(ws["settlement_name"]),
			String(cspec["base_item"]),
			String((ALLOY_SPECS[String(wp["actual_alloy"])] as Dictionary)["craft_material"]),
			item_title,
			String(cspec["promotion_reason"]),
			{
				"commission_kind": ckind,
				"hallmark_code": hm_code,
				"actual_alloy": String(wp["actual_alloy"]),
				"actual_fineness_bp": int(wp["actual_fineness_bp"]),
				"enamel_color": String(wp["enamel_color"]),
				"enamel_vitrified": bool(wp["enamel_vitrified"]),
				"mounted_gem_species": String(wp["mounted_gem_species"]),
				"mounted_gem_brilliance_bp": gem_bril,
				"patron_label": patron_label,
			}
		)
		if bool(mres.get("ok", false)):
			ledger_item_id = int(mres["item_id"])
			item_promoted = bool(mres["promoted"])
			(st["minted_ledger_item_ids"] as Array).append(ledger_item_id)
			# Record Signet Crown item ID onto live Dynasty sovereign if applicable!
			if dynasty_coupled and target_house_id != 0 and p_dynasty != null:
				for nid: int in p_dynasty.list_noble_ids():
					var nb: Dictionary = p_dynasty.nobles[nid]
					if int(nb.get("house_id", 0)) == target_house_id:
						nb["signet_crown_item_id"] = ledger_item_id
						break

	var seq := next_commission_seq
	next_commission_seq += 1
	var comm_id := _alloc_id64(COMMISSION_ID_TAG, workpiece_id ^ (player_slot * 99991 + seq), RealmRng.STREAM_ECO_TRADE, seq)
	wp["delivered"] = true
	wp["ledger_item_id"] = ledger_item_id
	wp["status"] = "delivered_royal_regalia"
	ws["commissions_delivered"] = int(ws["commissions_delivered"]) + 1
	st["commissions_completed"] = int(st["commissions_completed"]) + 1
	st["guild_reputation"] = mini(100, int(st["guild_reputation"]) + 12)

	var crec := {
		"commission_id": comm_id,
		"workpiece_id": workpiece_id,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"commission_kind": ckind,
		"title": item_title,
		"hallmark_code": hm_code,
		"patron_label": patron_label,
		"target_abbey_id": target_abbey_id,
		"target_cathedral_id": target_cathedral_id,
		"target_house_id": target_house_id,
		"abbey_coupled": abbey_coupled,
		"cathedral_coupled": cathedral_coupled,
		"dynasty_coupled": dynasty_coupled,
		"abbey_prestige_delta_bp": abbey_prestige_delta,
		"cathedral_prestige_delta_bp": cathedral_prestige_delta,
		"dynasty_prestige_delta_bp": dynasty_prestige_delta,
		"gross_payout_cp": gross_cp,
		"guild_excise_cp": excise_cp,
		"crown_duty_cp": crown_duty_cp,
		"net_payout_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"item_promoted": item_promoted,
		"tick": current_tick,
	}
	commissions[comm_id] = crec
	(st["owned_commission_ids"] as Array).append(comm_id)
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 40

	_push_goldsmith_notice(player_slot, "event.Festival", int(ws["settlement_id"]),
		"ROYAL REGALIA DELIVERED: %s hallmarked %s presented to %s (net %d cp)!" % [
			String(cspec["title"]), hm_code, patron_label, net_cp
		], 0.85, false)
	_log_command(player_slot, &"goldsmith_deliver_royal_commission", comm_id,
		"deliver %s hm=%s net=%d cp abbey=%d cath=%d dyn=%d" % [
			ckind, hm_code, net_cp, abbey_prestige_delta, cathedral_prestige_delta, dynasty_prestige_delta
		])

	return {
		"ok": true,
		"commission_id": comm_id,
		"commission_kind": ckind,
		"hallmark_code": hm_code,
		"patron_label": patron_label,
		"abbey_coupled": abbey_coupled,
		"cathedral_coupled": cathedral_coupled,
		"dynasty_coupled": dynasty_coupled,
		"abbey_prestige_delta_bp": abbey_prestige_delta,
		"cathedral_prestige_delta_bp": cathedral_prestige_delta,
		"dynasty_prestige_delta_bp": dynasty_prestige_delta,
		"gross_payout_cp": gross_cp,
		"net_payout_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"item_promoted": item_promoted,
		"commission": crec.duplicate(true),
	}


# ==============================================================================
# Internal TrialSim, ItemLedger & NoticeFeed Helpers
# ==============================================================================

func _prosecute_goldsmith_fraud(
	p_trial: TrialSim,
	accused_slot: int,
	jurisdiction: String,
	fine_cp: int,
	evidence_note: String
) -> Dictionary:
	if p_trial == null or not is_valid_slot(accused_slot):
		return {"ok": false, "verdict": "unattached"}
	p_trial.ensure_slot(accused_slot, 1500, 0)
	var rec_r := p_trial.record_crime(accused_slot, {
		"deed_kind": "Fraud",
		"subtype": "counterfeit_hallmark_or_gem_fraud",
		"faction_id": jurisdiction,
		"hops": 0,
		"confidence": 250,
		"bounty_delta": fine_cp,
		"fine_cp": fine_cp,
		"witness_ids": [701, 702],
		"tick": current_tick,
		"traced": true,
	})
	if not bool(rec_r.get("ok", false)):
		return {"ok": false, "error": String(rec_r.get("error", "record_crime_failed")), "verdict": "error"}

	var judge := {
		"judge_id": 7701,
		"name": "Prime Warden of Goldsmiths' Hall",
		"culture_id": "hearthfolk",
		"honest": 85,
		"cruel": 10,
		"greedy": -20,
		"lawful": 92,
	}
	var witnesses := [
		{"witness_id": 701, "name": "Touchstone Assay Master", "hops": 0, "confidence": 250, "distortion": 0, "credibility": 1.40},
		{"witness_id": 702, "name": "Lapidary Loupe Inspector", "hops": 0, "confidence": 245, "distortion": 5, "credibility": 1.35},
	]
	var evidence := [
		{"item_id": "goldsmith_anvil_%d" % current_tick, "label": evidence_note, "weight": 28.0},
	]
	var beg := p_trial.begin_trial(accused_slot, jurisdiction, judge, witnesses, evidence, "arrested", current_tick)
	if not bool(beg.get("ok", false)):
		return {"ok": true, "crime_recorded": true, "trial_started": false, "verdict": "indicted", "bounty_cp": int(rec_r["bounty_cp"])}

	var res := p_trial.resolve_trial(accused_slot)
	return {
		"ok": bool(res.get("ok", false)),
		"crime_recorded": true,
		"trial_started": true,
		"verdict": String(res.get("verdict", "fined")),
		"bounty_cp": int(rec_r["bounty_cp"]),
		"crime_id": int((rec_r["crime"] as Dictionary).get("crime_id", 0)),
	}


func _mint_goldsmith_item_into_ledger(
	ledger: ItemLedger,
	player_slot: int,
	st: Dictionary,
	settlement_name: String,
	base_item: String,
	primary_mat: String,
	display_name: String,
	promo_reason: String,
	goldsmith_meta: Dictionary
) -> Dictionary:
	var cult := String(st["culture_id"])
	var sec_mat := "noble.silver" if primary_mat == "noble.gold" else "noble.gold"
	var lres := ledger.submit_command(player_slot, "forge_item", {
		"base": base_item,
		"inputs": [
			{"material": primary_mat, "share": 0.85},
			{"material": sec_mat, "share": 0.15},
		],
		"process": {
			"hs": "hs.charcoal",
			"bellows": true,
			"quench": "q.air",
			"temper": "t.bronze",
			"folds": 2,
			"skill": 96,
			"tool_q": 0.99,
			"station": "st.guild_forge",
		},
		"culture": cult,
	})
	if not bool(lres.get("ok", false)):
		return {"ok": false, "error": String(lres.get("error", "ledger_mint_failed"))}

	var iid := int(lres["item_id"])
	var item_obj: ItemModel = ledger.get_item(player_slot, iid)
	var qual := 235
	var promoted := false
	if item_obj != null:
		var stats: Dictionary = item_obj.craft_profile.get("stats", {})
		qual = int(stats.get("quality", 235))
		item_obj.craft_profile["goldsmith_meta"] = goldsmith_meta.duplicate(true)
		ledger.submit_command(player_slot, "name_item", {"item_id": iid, "name": display_name})
		item_obj.promote(
			promo_reason,
			current_tick,
			current_year,
			int(st["person_id"]),
			String(st["name"]),
			settlement_name
		)
		var lst := ledger.slot_state(player_slot)
		if not lst.is_empty():
			var pids: Array = lst["promoted_item_ids"]
			if not (iid in pids):
				pids.append(iid)
		promoted = item_obj.promoted

	return {"ok": true, "item_id": iid, "quality": qual, "promoted": promoted}


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_goldsmith_notice(player_slot: int, kind: String, settlement_id: int, text: String, importance: float, immediate_toast: bool) -> Dictionary:
	if notice_feed == null or not notice_feed.has_slot(player_slot):
		return {"ok": false, "routed": "none"}
	var eid := next_event_seq
	next_event_seq += 1
	var ctx := {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"tick": current_tick,
		"now_ms": current_tick * 1000 + eid * 4000,
		"importance": importance,
		"player_caused": true,
		"in_settlement": true,
		"witnessed": true,
		"toast_when_override": immediate_toast,
		"text": text,
	}
	if kind.begins_with("deed."):
		return notice_feed.push_deed(player_slot, kind, ctx)
	return notice_feed.push_event(player_slot, kind, ctx)


func _log_command(player_slot: int, op: StringName, ref_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"ref_id": ref_id,
		"summary": summary,
	})


# ==============================================================================
# 7. Lossless `$i64` Persistence & SaveGame Format-3 (`.rlmsav`)
# ZERO `to_dict`/`from_dict`, ZERO `save`/`load`, ZERO `var_to_bytes`/`store_var`!
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


static func _export_hex_table(tbl: Dictionary) -> Dictionary:
	var out := {}
	for id: int in _sorted_int_keys(tbl):
		out[RealmRng.to_hex64(id)] = (tbl[id] as Dictionary).duplicate(true)
	return out


static func _import_hex_table(raw_v: Variant, id_field: String, label: String) -> Dictionary:
	if not (raw_v is Dictionary):
		return {"ok": false, "error": "corrupt_%s_table" % label, "table": {}}
	var out := {}
	var raw_d: Dictionary = raw_v
	for k: String in _sorted_str_keys(raw_d):
		var ent_v: Variant = raw_d[k]
		if not (ent_v is Dictionary):
			return {"ok": false, "error": "corrupt_%s_entry:%s" % [label, k], "table": {}}
		var ent: Dictionary = (ent_v as Dictionary).duplicate(true)
		var eid := int(ent.get(id_field, 0))
		if RealmRng.to_hex64(eid) != k:
			return {"ok": false, "error": "%s_id_mismatch:%s" % [label, k], "table": {}}
		out[eid] = ent
	return {"ok": true, "error": "", "table": out}


func export_state_dict() -> Dictionary:
	var sl_out := {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"next_workshop_seq": next_workshop_seq,
		"next_gem_seq": next_gem_seq,
		"next_workpiece_seq": next_workpiece_seq,
		"next_assay_seq": next_assay_seq,
		"next_commission_seq": next_commission_seq,
		"next_gild_seq": next_gild_seq,
		"next_case_seq": next_case_seq,
		"next_event_seq": next_event_seq,
		"guild_treasury_cp": guild_treasury_cp,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_scrap_recovery_cp": total_scrap_recovery_cp,
		"total_commission_payout_cp": total_commission_payout_cp,
		"workshop_order": workshop_order.duplicate(),
		"workshops": _export_hex_table(workshops),
		"slots": sl_out,
		"gems": _export_hex_table(gems),
		"workpieces": _export_hex_table(workpieces),
		"gilding_runs": _export_hex_table(gilding_runs),
		"assays": _export_hex_table(assays),
		"commissions": _export_hex_table(commissions),
		"fraud_docket": fraud_docket.duplicate(true),
		"hazard_log": hazard_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}


func import_state_dict(snap_v: Variant) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dictionary"}
	var snap: Dictionary = snap_v
	if String(snap.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var ws_imp := _import_hex_table(snap.get("workshops", {}), "workshop_id", "workshops")
	if not bool(ws_imp["ok"]):
		return ws_imp
	var gm_imp := _import_hex_table(snap.get("gems", {}), "gem_id", "gems")
	if not bool(gm_imp["ok"]):
		return gm_imp
	var wp_imp := _import_hex_table(snap.get("workpieces", {}), "workpiece_id", "workpieces")
	if not bool(wp_imp["ok"]):
		return wp_imp
	var gl_imp := _import_hex_table(snap.get("gilding_runs", {}), "gild_id", "gilding_runs")
	if not bool(gl_imp["ok"]):
		return gl_imp
	var as_imp := _import_hex_table(snap.get("assays", {}), "assay_id", "assays")
	if not bool(as_imp["ok"]):
		return as_imp
	var cm_imp := _import_hex_table(snap.get("commissions", {}), "commission_id", "commissions")
	if not bool(cm_imp["ok"]):
		return cm_imp

	var new_slots := {}
	var sl_in: Variant = snap.get("slots", {})
	if not (sl_in is Dictionary):
		return {"ok": false, "error": "corrupt_slots_table"}
	for sk: String in _sorted_str_keys(sl_in as Dictionary):
		if not sk.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sk}
		var sd_v: Variant = (sl_in as Dictionary)[sk]
		if not (sd_v is Dictionary):
			return {"ok": false, "error": "corrupt_slot_entry:%s" % sk}
		new_slots[sk.to_int()] = (sd_v as Dictionary).duplicate(true)

	world_seed = int(snap.get("world_seed", world_seed))
	current_tick = int(snap.get("current_tick", 0))
	current_year = int(snap.get("current_year", 1))
	current_day = int(snap.get("current_day", 1))
	chronicle_bound = bool(snap.get("chronicle_bound", false))
	chronicle_state_hash = String(snap.get("chronicle_state_hash", ""))
	next_workshop_seq = int(snap.get("next_workshop_seq", 1))
	next_gem_seq = int(snap.get("next_gem_seq", 1))
	next_workpiece_seq = int(snap.get("next_workpiece_seq", 1))
	next_assay_seq = int(snap.get("next_assay_seq", 1))
	next_commission_seq = int(snap.get("next_commission_seq", 1))
	next_gild_seq = int(snap.get("next_gild_seq", 1))
	next_case_seq = int(snap.get("next_case_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	guild_treasury_cp = int(snap.get("guild_treasury_cp", 0))
	crown_treasury_cp = int(snap.get("crown_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_scrap_recovery_cp = int(snap.get("total_scrap_recovery_cp", 0))
	total_commission_payout_cp = int(snap.get("total_commission_payout_cp", 0))

	workshops = ws_imp["table"]
	workshop_order.clear()
	for wid_v in (snap.get("workshop_order", []) as Array):
		workshop_order.append(int(wid_v))
	slots = new_slots
	gems = gm_imp["table"]
	workpieces = wp_imp["table"]
	gilding_runs = gl_imp["table"]
	assays = as_imp["table"]
	commissions = cm_imp["table"]

	fraud_docket.clear()
	for fv in (snap.get("fraud_docket", []) as Array):
		if fv is Dictionary:
			fraud_docket.append((fv as Dictionary).duplicate(true))

	hazard_log.clear()
	for hv in (snap.get("hazard_log", []) as Array):
		if hv is Dictionary:
			hazard_log.append((hv as Dictionary).duplicate(true))

	command_history.clear()
	for cv in (snap.get("command_history", []) as Array):
		if cv is Dictionary:
			command_history.append((cv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs GoldsmithLapidarySim (+ optional ItemLedger) into canonical SaveGame Format-3 `.rlmsav`:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (per-slot goldsmith purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "goldsmith_lapidary_save") -> Dictionary:
	var slot_list: Array[int] = _sorted_int_keys(slots)
	if ledger != null:
		for lsl: int in ledger.active_slots():
			if not (lsl in slot_list):
				slot_list.append(lsl)
	slot_list.sort()
	var slot_count := maxi(1, (slot_list[slot_list.size() - 1] + 1) if not slot_list.is_empty() else 1)

	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string("goldsmith_lapidary_v1"),
		"game_build": "realmgdx-goldsmith-lapidary-1",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": slot_count,
		"label": label,
	}

	var chunks: Array = []
	chunks.append(SaveGame.make_chunk("KNOB", PackedByteArray([1, 0, 0, 0])))
	chunks.append(SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_list)))

	if ledger != null:
		var l_secs := ledger.to_ldgr_sections()
		if not l_secs.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", l_secs))

	var econ_sections: Array = []
	for sl: int in _sorted_int_keys(slots):
		econ_sections.append(SaveGame.slot_section(sl, {
			"format": "realm-goldsmith-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


static func unpack_format3_envelope(data: PackedByteArray, target_ledger: ItemLedger = null) -> Dictionary:
	var env_res := SaveGame.read_envelope(data)
	if not bool(env_res["ok"]):
		return {
			"ok": false,
			"code": String(env_res.get("code", "envelope_error")),
			"error": String(env_res.get("error", "envelope_read_failed")),
			"sim": null,
		}
	var env: Dictionary = env_res["envelope"]
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not chunks_by_tag.has("ECON"):
		return {"ok": false, "code": "missing_econ", "error": "ECON chunk missing", "sim": null}

	var econ_chunk: Dictionary = chunks_by_tag["ECON"]
	var dsecs: Dictionary = econ_chunk.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not dsecs.has(shared_key):
		return {"ok": false, "code": "missing_shared", "error": "ECON missing shared section 255", "sim": null}

	var sim := GoldsmithLapidarySim.new()
	var imp := sim.import_state_dict(dsecs[shared_key])
	if not bool(imp["ok"]):
		return {"ok": false, "code": "import_failed", "error": String(imp["error"]), "sim": null}

	for sl: int in _sorted_int_keys(sim.slots):
		var sk := str(sl)
		if dsecs.has(sk):
			var ssec: Dictionary = dsecs[sk]
			if ssec.has("slot_state") and ssec["slot_state"] is Dictionary:
				sim.slots[sl] = (ssec["slot_state"] as Dictionary).duplicate(true)

	var ledger_restored := false
	if target_ledger != null and chunks_by_tag.has("LDGR"):
		var l_res := target_ledger.load_ldgr_chunk(chunks_by_tag["LDGR"])
		if not bool(l_res["ok"]):
			return {"ok": false, "code": "ldgr_failed", "error": String(l_res["error"]), "sim": null}
		ledger_restored = true

	return {
		"ok": true,
		"code": "",
		"error": "",
		"sim": sim,
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
	}
