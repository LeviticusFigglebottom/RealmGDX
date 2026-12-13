class_name BuonFrescoSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Medieval *Buon Fresco* Palace Painters,
## Silk-Road Ultramarine Lapis Pigment Grinders, Wet-Plaster *Giornate* Carbonation
## & 24K Gold-Leaf Gothic Polyptychs natively inside `game/crafting/frescoes/`
## for REALM: Living World (`RealmGDX`).
##
## Live Cross-System Couplings (100% real repo public APIs, ZERO edits outside `game/crafting/frescoes/`):
##   - Live C++ `Chronicle` GDExtension — Anchors Guild of St. Luke Master Workshops &
##     Chapel/Palazzo Fresco Commissions across real Chronicle cities with 100% Rule-of-Tincture
##     `HeraldryGenerator` Guild & Patron Dynasty Arms.
##   - `CaravanseraiSim` — Imports authentic Silk-Road Badakhshan `cobalt_lapis_lazuli` for
##     porphyry-slab grinding into luminous **Ultramarine Lapis** alongside **Cinnabar Vermilion**,
##     **Malachite Emerald**, and **Siena Red Ochre** (*sinopia*).
##   - `GoldsmithLapidarySim` — Sources statutory `24K` Fine Gold (`995‰` / `9950 bp`) beaten into
##     gold-leaf sheets and burnished with an agate dog-tooth over Armenian red bole gesso for
##     Gothic Polyptych Altarpieces & halo gilding.
##   - Slaked-Lime Putty Aging (`36 months` in sunken oak-planked pits):
##       * Aged 36+ months -> buttery *intonaco* putty (`lime_age_grade_bp >= 9600`).
##       * Unaged quicklime (`< 6 months`) -> triggers **`lime_pop_blister_ruin`** surface pitting!
##   - Live C++ `MatterSim` + `WeatherClimateSim` Wet-Plaster *Giornata* Carbonation:
##       * Painting onto freshly laid damp *intonaco* (`moisture_bp 6500..8500`, `12.0°C–24.0°C`)
##         locks pigment into calcium-carbonate crystal matrix (`fresco_carbonated_eternal = true`,
##         `500yr` permanence, `grade_bp >= 9600`).
##       * Negative Control #1: Painting after plaster dries past the 12-hour *giornata* window
##         (`moisture_bp < 1500`) fails carbonation -> **`fresco_secco_flaked`** (peels off, rejected!).
##       * Negative Control #2: Laying wet *intonaco* in an unheated winter chapel at `< 0°C` frost
##         freezes pore water into `ice` inside live C++ `MatterSim` -> **`fresco_frost_spalled`**
##         (`ice_cells_formed > 0`, wall shattered & ruined!).
##   - `CathedralMegaprojectSim` (`+1800 bp` Wonder Prestige) + `MonasticAbbeySim` (`+1400 bp` Piety)
##     + `NobleDynastySim` (`+2000 bp` House Renown) + Promoted `$i64` `ItemLedger` Heirlooms
##     (**Guild of St. Luke Master Charter**, **Ultramarine Fresco Cycle Patent**, and
##     **24K Gold-Leaf Polyptych Altarpiece**) with exact `0 cp` copper conservation!
##   - `TrialSim` + `NoticeFeed` — Guild Acid & Red-Hot Iron Pigment Assay catches dishonest
##     cheap azurite/smalt substitution for Silk-Road Ultramarine -> **`pigment_substitution_fraud`**
##     (`380 cp` fine + Patron restitution + workshop suspension + St. Luke's Guild Proclamation!).
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation (`0` leakage),
##     lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`/`save`/`load`.

const SCHEMA_FORMAT := "realm-buon-fresco-pigments/1"
const SCHEMA_VERSION := 1

const BPS_SCALE := 10000
const TEMP_DC_SCALE := 10                   # 185 dc == 18.5°C, -65 dc == -6.5°C
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## High-Bit Positive 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON in Format-3 `.rlmsav`
const WORKSHOP_ID_TAG := 0x61 << 56
const LIME_ID_TAG     := 0x62 << 56
const PIGMENT_ID_TAG  := 0x63 << 56
const CYCLE_ID_TAG    := 0x64 << 56
const ASSAY_ID_TAG    := 0x65 << 56
const UNVEIL_ID_TAG   := 0x66 << 56
const FRAUD_ID_TAG    := 0x67 << 56

## Lime Putty Aging & Wet-Plaster *Giornata* Carbonation Constants (pure fixed-point integers!)
const LIME_PRIME_AGE_MONTHS := 36           # 3-Year sunken pit aging for buttery *intonaco* putty
const LIME_MIN_SAFE_MONTHS := 6             # Below 6 months -> unaged quicklime `lime_pop_blister_ruin`!
const LIME_PRIME_GRADE_MIN_BP := 9600       # >= 96.00% aged lime grade at 36+ months

const INTONACO_DAMP_MIN_BP := 6500          # 65.00% minimum damp moisture for true *buon fresco* carbonation
const INTONACO_DAMP_MAX_BP := 8500          # 85.00% maximum damp moisture before sagging runoff
const SECCO_DRY_THRESHOLD_BP := 1500        # < 15.00% moisture past 12h *giornata* -> `fresco_secco_flaked`!
const CARBONATION_TEMP_MIN_DC := 120        # 12.0°C minimum curing temperature
const CARBONATION_TEMP_MAX_DC := 240        # 24.0°C maximum curing temperature
const FROST_FREEZE_THRESHOLD_DC := 0        # < 0.0°C unheated winter frost -> `fresco_frost_spalled` (`ice > 0`)!
const ETERNAL_PERMANENCE_YEARS := 500       # 500-year calcite crystal matrix permanence
const SECCO_PERMANENCE_YEARS := 3           # Flaking *a secco* peels within 3 years
const ETERNAL_MIN_GRADE_BP := 9600          # >= 96.00% museum-grade eternal *buon fresco*

## Ecclesiastical & Dynastic Unveiling Prestige Lifts (exact prompt values!)
const CATHEDRAL_PRESTIGE_LIFT_BP := 1800    # +1800 bp live CathedralMegaprojectSim Wonder Prestige!
const ABBEY_PIETY_LIFT_BP := 1400           # +1400 bp live MonasticAbbeySim Piety!
const DYNASTY_RENOWN_LIFT_BP := 2000        # +2000 bp live NobleDynastySim House Renown!

## Exact Integer Copper Economy & Fraud Law Constants (`0 cp` global conservation drift!)
const LIME_PIT_BASE_COST_CP := 45           # Slaking & pit-curing cost per lime batch
const LIME_UNIT_COST_CP := 12               # Per unit of washed limestone & river sand
const GOLD_LEAF_24K_COST_CP := 160          # 24K beaten gold-leaf sheets + Armenian red bole gesso
const GIORNATA_SCAFFOLD_COST_CP := 95       # Timber scaffolding, *arriccio* & *sinopia* plastering fee
const ASSAY_GUILD_FEE_CP := 30              # Guild of St. Luke Acid & Red-Hot Iron Pigment Assay fee
const FRAUD_PROSECUTION_FINE_CP := 380      # Mandatory 380 cp Guild & TrialSim Ultramarine fraud fine!
const FRAUD_PATRON_RESTITUTION_CP := 260    # Mandatory Patron contract deposit restitution!
const GUILD_TITHE_BP := 800                 # 8.00% Guild of St. Luke master tithe on completed unveilings
const POLYPTYCH_GOLD_BONUS_CP := 280        # Extra Patron honorarium for burnished 24K Gold-Leaf Polyptych

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never modifies game/core/commands/command_ops.gd)
const FRESCO_COMMANDS := [
	[&"fresco_slake_lime_pit", CommandOps.Route.SIM,
		["workshop_id", "age_months", "pit_units"],
		{"workshop_id": TYPE_INT, "age_months": TYPE_INT, "pit_units": TYPE_INT}],
	[&"fresco_grind_mineral_pigment", CommandOps.Route.SIM,
		["workshop_id", "pigment_id", "use_caravanserai_lapis", "use_goldsmith_leaf"],
		{"workshop_id": TYPE_INT, "pigment_id": TYPE_STRING, "use_caravanserai_lapis": TYPE_BOOL, "use_goldsmith_leaf": TYPE_BOOL}],
	[&"fresco_paint_giornata_plaster", CommandOps.Route.SIM,
		["workshop_id", "lime_batch_id", "pigment_batch_id", "moisture_bp", "chapel_temp_dc"],
		{"workshop_id": TYPE_INT, "lime_batch_id": TYPE_INT, "pigment_batch_id": TYPE_INT, "moisture_bp": TYPE_INT, "chapel_temp_dc": TYPE_INT}],
	[&"fresco_assay_ultramarine", CommandOps.Route.SIM,
		["workshop_id", "cycle_id", "claimed_pigment", "run_acid_heat_test"],
		{"workshop_id": TYPE_INT, "cycle_id": TYPE_INT, "claimed_pigment": TYPE_STRING, "run_acid_heat_test": TYPE_BOOL}],
	[&"fresco_unveil_chapel_cycle", CommandOps.Route.SIM,
		["workshop_id", "cycle_id", "patron_kind", "patron_id"],
		{"workshop_id": TYPE_INT, "cycle_id": TYPE_INT, "patron_kind": TYPE_STRING, "patron_id": TYPE_INT}],
]

## Authentic Medieval Mineral Pigments (+ Dishonest Azurite/Smalt Substitute for Fraud Negative Control)
const PIGMENT_ORDER: Array[String] = [
	"ultramarine_lapis",
	"cinnabar_vermilion",
	"malachite_emerald",
	"siena_red_ochre",
	"azurite_smalt_substitute",
]

const PIGMENT_SPECS := {
	"ultramarine_lapis": {
		"id": "ultramarine_lapis",
		"label": "Badakhshan Silk-Road Ultramarine Lapis",
		"mineral_formula": "Na8[Al6Si6O24]Sn (Lazurite)",
		"grind_slab": "imperial_red_porphyry",
		"grind_cost_cp": 220,
		"base_chroma_bp": 9700,
		"alkali_fast": true,
		"heat_iron_fast": true,
		"acid_fast_lapis": true,
		"is_counterfeit_substitute": false,
		"caravanserai_good": "cobalt_lapis_lazuli",
		"swatch_hex": "#1638a8",
	},
	"cinnabar_vermilion": {
		"id": "cinnabar_vermilion",
		"label": "Almaden Cinnabar Vermilion Scarlet",
		"mineral_formula": "HgS (Cinnabar)",
		"grind_slab": "imperial_red_porphyry",
		"grind_cost_cp": 145,
		"base_chroma_bp": 9550,
		"alkali_fast": true,
		"heat_iron_fast": true,
		"acid_fast_lapis": false,
		"is_counterfeit_substitute": false,
		"caravanserai_good": "",
		"swatch_hex": "#c8261e",
	},
	"malachite_emerald": {
		"id": "malachite_emerald",
		"label": "Levantine Malachite Emerald Verdure",
		"mineral_formula": "Cu2CO3(OH)2 (Malachite)",
		"grind_slab": "green_serpentine_porphyry",
		"grind_cost_cp": 130,
		"base_chroma_bp": 9450,
		"alkali_fast": true,
		"heat_iron_fast": false,
		"acid_fast_lapis": false,
		"is_counterfeit_substitute": false,
		"caravanserai_good": "",
		"swatch_hex": "#1c8a4c",
	},
	"siena_red_ochre": {
		"id": "siena_red_ochre",
		"label": "Terra di Siena Red Ochre (Sinopia)",
		"mineral_formula": "Fe2O3 (Hematite Earth)",
		"grind_slab": "grey_basalt_slab",
		"grind_cost_cp": 75,
		"base_chroma_bp": 9300,
		"alkali_fast": true,
		"heat_iron_fast": true,
		"acid_fast_lapis": false,
		"is_counterfeit_substitute": false,
		"caravanserai_good": "",
		"swatch_hex": "#9e3c22",
	},
	"azurite_smalt_substitute": {
		"id": "azurite_smalt_substitute",
		"label": "Cheap Blue Azurite / Smalt Adulterant",
		"mineral_formula": "Cu3(CO3)2(OH)2 (Degraded Azurite/Smalt)",
		"grind_slab": "coarse_limestone_slab",
		"grind_cost_cp": 55,
		"base_chroma_bp": 6100,
		"alkali_fast": false,
		"heat_iron_fast": false,
		"acid_fast_lapis": false,
		"is_counterfeit_substitute": true,
		"caravanserai_good": "",
		"swatch_hex": "#4a6c8e",
	},
}

## Patron Commission Contracts (Individual OR Full Tripartite Grand Chapel Unveiling!)
const COMMISSION_PATRON_SPECS := {
	"cathedral": {
		"id": "cathedral",
		"title": "Cathedral Vault *Buon Fresco* Cycle",
		"gross_payout_cp": 1250,
		"cathedral_lift_bp": CATHEDRAL_PRESTIGE_LIFT_BP,
		"abbey_lift_bp": 0,
		"dynasty_lift_bp": 0,
	},
	"abbey": {
		"id": "abbey",
		"title": "Monastic Chapterhouse *Buon Fresco* Cycle",
		"gross_payout_cp": 1050,
		"cathedral_lift_bp": 0,
		"abbey_lift_bp": ABBEY_PIETY_LIFT_BP,
		"dynasty_lift_bp": 0,
	},
	"dynasty": {
		"id": "dynasty",
		"title": "Noble Palazzo & Polyptych Chapel Cycle",
		"gross_payout_cp": 1400,
		"cathedral_lift_bp": 0,
		"abbey_lift_bp": 0,
		"dynasty_lift_bp": DYNASTY_RENOWN_LIFT_BP,
	},
	"tripartite_grand_cycle": {
		"id": "tripartite_grand_cycle",
		"title": "Grand Ultramarine & 24K Gold-Leaf Chapel Cycle",
		"gross_payout_cp": 1850,
		"cathedral_lift_bp": CATHEDRAL_PRESTIGE_LIFT_BP,
		"abbey_lift_bp": ABBEY_PIETY_LIFT_BP,
		"dynasty_lift_bp": DYNASTY_RENOWN_LIFT_BP,
	},
}

const FALLBACK_WORKSHOPS := [
	{"settlement_id": 7201, "name": "Compagnia di San Luca Bottega",   "settlement": "Florentia",   "culture": "imperial",   "seal_prefix": "SLK-FLR"},
	{"settlement_id": 7202, "name": "Scuola del Lapis & Oro Atelier",  "settlement": "Siena Nova",  "culture": "imperial",   "seal_prefix": "SLK-SNA"},
	{"settlement_id": 7203, "name": "Cappella Azzurra Fresco Lodge",   "settlement": "Aurelia",     "culture": "hearthfolk", "seal_prefix": "SLK-AUR"},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer Simulation State (ZERO floats!)
# ==============================================================================

var world_seed: int = 8484848484848484
var current_tick: int = 1440 * 24 + 540     # Day 24, 09:00 crisp spring morning *giornata*
var current_year: int = 122
var current_day: int = 24

var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var next_workshop_seq: int = 1
var next_lime_seq: int = 1
var next_pigment_seq: int = 1
var next_cycle_seq: int = 1
var next_assay_seq: int = 1
var next_unveil_seq: int = 1
var next_fraud_seq: int = 1
var next_event_seq: int = 1

## Exact Zero-Drift Integer Copper Ledgers (`0 cp` conservation drift!)
var guild_st_luke_treasury_cp: int = 0
var patron_restitution_escrow_cp: int = 0
var vendor_materials_sink_cp: int = 0
var total_patron_payouts_cp: int = 0

var workshops: Dictionary = {}              # int ($i64) workshop_id -> Guild of St. Luke Bottega Dictionary
var workshop_order: Array[int] = []
var slots: Dictionary = {}                  # int player_slot (0..254) -> Strictly Isolated Master Painter State
var lime_batches: Dictionary = {}           # int ($i64) lime_batch_id -> Slaked Lime Putty Record
var pigment_batches: Dictionary = {}        # int ($i64) pigment_batch_id -> Ground Mineral Pigment (+24K Leaf) Record
var fresco_cycles: Dictionary = {}          # int ($i64) cycle_id -> Painted *Giornata* Wall / Chapel Cycle Record
var assays: Dictionary = {}                 # int ($i64) assay_id -> Acid/Heat Ultramarine Assay Verdict
var unveilings: Dictionary = {}             # int ($i64) unveil_id -> Unveiled Ecclesiastical/Dynastic Commission
var fraud_docket: Array[Dictionary] = []    # Ultramarine Substitution Fraud Prosecutions (`TrialSim` + `NoticeFeed`)
var hazard_log: Array[Dictionary] = []      # `lime_pop_blister_ruin`, `fresco_secco_flaked`, `fresco_frost_spalled`
var command_history: Array[Dictionary] = []

## Non-Owning Live Cross-Subsystem References (re-attached at runtime; never serialized directly)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var caravanserai_sim: CaravanseraiSim = null
var goldsmith_sim: GoldsmithLapidarySim = null
var cathedral_sim: CathedralMegaprojectSim = null
var abbey_sim: MonasticAbbeySim = null
var dynasty_sim: NobleDynastySim = null
var weather_sim: WeatherClimateSim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 8484848484848484, p_tick: int = 1440 * 24 + 540, p_year: int = 122) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()
	_seed_fallback_workshops()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in FRESCO_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_caravanserai: CaravanseraiSim = null,
	p_goldsmith: GoldsmithLapidarySim = null,
	p_cathedral: CathedralMegaprojectSim = null,
	p_abbey: MonasticAbbeySim = null,
	p_dynasty: NobleDynastySim = null,
	p_weather: WeatherClimateSim = null,
	p_trial: TrialSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
		if trial_sim != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_caravanserai != null:
		caravanserai_sim = p_caravanserai
	if p_goldsmith != null:
		goldsmith_sim = p_goldsmith
	if p_cathedral != null:
		cathedral_sim = p_cathedral
	if p_abbey != null:
		abbey_sim = p_abbey
	if p_dynasty != null:
		dynasty_sim = p_dynasty
	if p_weather != null:
		weather_sim = p_weather
	if p_trial != null:
		trial_sim = p_trial
		if notice_feed != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed


# ==============================================================================
# Integer Helpers, 100% RoT Guild & Patron Heraldry, and Chronicle Anchoring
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


## Generates 100% Rule-of-Tincture Guild of St. Luke Painters' Arms (Azure & Or star/shield!)
static func build_st_luke_guild_arms(
	p_seed: int,
	entity_id: int,
	culture_id: String = "imperial",
	guild_name: String = "Guild of St. Luke Painters & Pigmenters"
) -> Dictionary:
	return HeraldryGenerator.generate_arms(p_seed, entity_id, culture_id, {
		"entity_kind": "fresco_guild",
		"entity_name": guild_name,
		"banner_shape": "swallowtail",
		"division": "chevron",
		"field_primary": "azure",
		"field_secondary": "or",
		"charge": "star",
		"charge_tincture": "or",
		"rim_metal": "or",
	})


## Generates 100% Rule-of-Tincture Patron Chapel Dynasty Arms (Gules & Azure quarterly with Or Crown!)
static func build_patron_chapel_arms(
	p_seed: int,
	entity_id: int,
	culture_id: String = "imperial",
	patron_name: String = "Noble Patron House of the Cappella"
) -> Dictionary:
	return HeraldryGenerator.generate_arms(p_seed, entity_id, culture_id, {
		"entity_kind": "chapel_patron",
		"entity_name": patron_name,
		"banner_shape": "swallowtail",
		"division": "quarterly",
		"field_primary": "gules",
		"field_secondary": "azure",
		"charge": "crown",
		"charge_tincture": "or",
		"rim_metal": "or",
	})


func _seed_fallback_workshops() -> void:
	workshops.clear()
	workshop_order.clear()
	next_workshop_seq = 1
	for i in FALLBACK_WORKSHOPS.size():
		var fb: Dictionary = FALLBACK_WORKSHOPS[i]
		var seq := next_workshop_seq
		next_workshop_seq += 1
		var sid := int(fb["settlement_id"])
		var wid := _alloc_id64(WORKSHOP_ID_TAG, sid ^ (seq * 103), RealmRng.STREAM_WG_SITE_FOUNDING, seq)
		var g_arms := build_st_luke_guild_arms(world_seed, sid * 41 + seq, String(fb["culture"]), String(fb["name"]))
		var p_arms := build_patron_chapel_arms(world_seed, sid * 79 + seq, String(fb["culture"]), "Patron House of %s" % String(fb["settlement"]))
		workshops[wid] = {
			"workshop_id": wid,
			"settlement_id": sid,
			"settlement_name": String(fb["settlement"]),
			"workshop_name": String(fb["name"]),
			"culture_id": String(fb["culture"]),
			"seal_prefix": String(fb["seal_prefix"]),
			"guild_arms": g_arms,
			"patron_arms": p_arms,
			"cycles_carbonated": 0,
			"cycles_unveiled": 0,
			"secco_failures": 0,
			"frost_spalls": 0,
			"lime_blisters": 0,
			"frauds_prosecuted": 0,
		}
		workshop_order.append(wid)


## Anchors Guild of St. Luke bottegas directly onto live C++ `Chronicle` settlements!
func bind_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "invalid_chronicle", "chronicle_bound": false}
	var raw_setls: Variant = []
	if chronicle.has_method(&"get_settlements"):
		raw_setls = chronicle.call(&"get_settlements")
	elif chronicle.has_method(&"settlements"):
		raw_setls = chronicle.call(&"settlements")
	else:
		return {"ok": false, "error": "chronicle_missing_settlements", "chronicle_bound": false}

	if not (raw_setls is Array) or (raw_setls as Array).is_empty():
		return {"ok": false, "error": "empty_settlements", "chronicle_bound": false}

	chronicle_bound = true
	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"state_hash"):
		var sh: Variant = chronicle.call(&"state_hash")
		chronicle_state_hash = RealmRng.to_hex64(int(sh)) if (sh is int) else String(sh)

	var setls: Array[Dictionary] = []
	for sv in (raw_setls as Array):
		if sv is Dictionary:
			setls.append(sv as Dictionary)
	setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	workshops.clear()
	workshop_order.clear()
	next_workshop_seq = 1
	var cap := mini(3, setls.size())
	for i in range(cap):
		var sd: Dictionary = setls[i]
		var sid := int(sd.get("id", 7201 + i))
		var sname := String(sd.get("name", "Florentia"))
		var seq := next_workshop_seq
		next_workshop_seq += 1
		var wid := _alloc_id64(WORKSHOP_ID_TAG, sid ^ (seq * 139), RealmRng.STREAM_WG_SITE_FOUNDING, seq)
		var wname := "Guild of St. Luke Bottega of %s" % sname
		var cult := "imperial" if (i % 2 == 0) else "hearthfolk"
		var g_arms := build_st_luke_guild_arms(world_seed, sid * 41 + seq, cult, wname)
		var p_arms := build_patron_chapel_arms(world_seed, sid * 79 + seq, cult, "Chapel Patron of %s" % sname)
		workshops[wid] = {
			"workshop_id": wid,
			"settlement_id": sid,
			"settlement_name": sname,
			"workshop_name": wname,
			"culture_id": cult,
			"seal_prefix": "SLK-%02d" % seq,
			"guild_arms": g_arms,
			"patron_arms": p_arms,
			"cycles_carbonated": 0,
			"cycles_unveiled": 0,
			"secco_failures": 0,
			"frost_spalls": 0,
			"lime_blisters": 0,
			"frauds_prosecuted": 0,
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
		join_slot(slot, person_id, "FrescoMaster_%d" % slot)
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
	start_coin_cp: int = 6000,
	culture_id: String = "imperial",
	settlement_name: String = "Florentia"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "MasterPainter_%d" % player_slot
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
		"restitution_paid_cp": 0,
		"commissions_earned_cp": 0,
		"guild_reputation": 65,
		"guild_suspended": false,
		"painter_skill_bp": 8800,
		"lime_batches_aged": 0,
		"lime_blisters_ruined": 0,
		"pigments_ground": 0,
		"cycles_carbonated": 0,
		"secco_flaked_count": 0,
		"frost_spalled_count": 0,
		"assays_passed": 0,
		"frauds_condemned": 0,
		"cycles_unveiled": 0,
		"owned_lime_ids": [],
		"owned_pigment_ids": [],
		"owned_cycle_ids": [],
		"owned_unveil_ids": [],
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


func get_lime_batch(lime_batch_id: int) -> Dictionary:
	return (lime_batches[lime_batch_id] as Dictionary).duplicate(true) if lime_batches.has(lime_batch_id) else {}


func get_pigment_batch(pigment_batch_id: int) -> Dictionary:
	return (pigment_batches[pigment_batch_id] as Dictionary).duplicate(true) if pigment_batches.has(pigment_batch_id) else {}


func get_fresco_cycle(cycle_id: int) -> Dictionary:
	return (fresco_cycles[cycle_id] as Dictionary).duplicate(true) if fresco_cycles.has(cycle_id) else {}


func get_assay(assay_id: int) -> Dictionary:
	return (assays[assay_id] as Dictionary).duplicate(true) if assays.has(assay_id) else {}


func get_unveiling(unveil_id: int) -> Dictionary:
	return (unveilings[unveil_id] as Dictionary).duplicate(true) if unveilings.has(unveil_id) else {}


func slot_hash(player_slot: int) -> String:
	if not slots.has(player_slot):
		return ""
	var st: Dictionary = slots[player_slot]
	var slimes := {}
	for lid_v in (st["owned_lime_ids"] as Array):
		var lid := int(lid_v)
		if lime_batches.has(lid):
			slimes[RealmRng.to_hex64(lid)] = (lime_batches[lid] as Dictionary).duplicate(true)
	var spigs := {}
	for pid_v in (st["owned_pigment_ids"] as Array):
		var pid := int(pid_v)
		if pigment_batches.has(pid):
			spigs[RealmRng.to_hex64(pid)] = (pigment_batches[pid] as Dictionary).duplicate(true)
	var scycles := {}
	for cid_v in (st["owned_cycle_ids"] as Array):
		var cid := int(cid_v)
		if fresco_cycles.has(cid):
			scycles[RealmRng.to_hex64(cid)] = (fresco_cycles[cid] as Dictionary).duplicate(true)
	return RealmRng.hash_variant({
		"slot_state": st.duplicate(true),
		"lime_batches": slimes,
		"pigment_batches": spigs,
		"fresco_cycles": scycles,
	})


## Exact integer copper conservation check across ALL slots, Guild St. Luke Treasury,
## Patron Restitution Escrow, Vendor Material Sinks & Patron Payouts (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var initial_total := 0
	var current_slots_total := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		initial_total += int(st["initial_coin_cp"])
		current_slots_total += int(st["coin_cp"])
	var total_inflows := initial_total + total_patron_payouts_cp
	var total_accounted := current_slots_total + guild_st_luke_treasury_cp + patron_restitution_escrow_cp + vendor_materials_sink_cp
	var drift := total_accounted - total_inflows
	return {
		"ok": drift == 0,
		"drift_cp": drift,
		"initial_total_cp": initial_total,
		"slots_coin_cp": current_slots_total,
		"guild_treasury_cp": guild_st_luke_treasury_cp,
		"patron_restitution_escrow_cp": patron_restitution_escrow_cp,
		"vendor_sink_cp": vendor_materials_sink_cp,
		"patron_payouts_cp": total_patron_payouts_cp,
		"total_inflows_cp": total_inflows,
		"total_accounted_cp": total_accounted,
	}


# ==============================================================================
# Authoritative CommandBus / CommandOps Dispatcher (5 Slot-Scoped Ops)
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
	var eff_caravan: CaravanseraiSim = ctx.get("caravanserai", caravanserai_sim)
	var eff_goldsmith: GoldsmithLapidarySim = ctx.get("goldsmith", goldsmith_sim)
	var eff_cathedral: CathedralMegaprojectSim = ctx.get("cathedral", cathedral_sim)
	var eff_abbey: MonasticAbbeySim = ctx.get("abbey", abbey_sim)
	var eff_dynasty: NobleDynastySim = ctx.get("dynasty", dynasty_sim)
	var eff_weather: WeatherClimateSim = ctx.get("weather", weather_sim)
	var eff_trial: TrialSim = ctx.get("trial", trial_sim)

	match op:
		&"fresco_slake_lime_pit":
			return slake_lime_pit(
				player_slot,
				int(args["workshop_id"]),
				int(args["age_months"]),
				int(args["pit_units"]),
				eff_ledger
			)
		&"fresco_grind_mineral_pigment":
			return grind_mineral_pigment(
				player_slot,
				int(args["workshop_id"]),
				String(args["pigment_id"]),
				bool(args["use_caravanserai_lapis"]),
				bool(args["use_goldsmith_leaf"]),
				eff_caravan,
				eff_goldsmith,
				eff_ledger
			)
		&"fresco_paint_giornata_plaster":
			var run_live := bool(ctx.get("run_live_matter", args.get("run_live_matter", true)))
			var chapel_heated := bool(args.get("chapel_heated", false))
			var hours_elapsed := int(args.get("giornata_hours", 4))
			var mural_title := String(args.get("mural_title", ""))
			return paint_giornata_plaster(
				player_slot,
				int(args["workshop_id"]),
				int(args["lime_batch_id"]),
				int(args["pigment_batch_id"]),
				int(args["moisture_bp"]),
				int(args["chapel_temp_dc"]),
				chapel_heated,
				hours_elapsed,
				mural_title,
				run_live,
				eff_weather,
				eff_ledger
			)
		&"fresco_assay_ultramarine":
			return assay_ultramarine(
				player_slot,
				int(args["workshop_id"]),
				int(args["cycle_id"]),
				String(args["claimed_pigment"]),
				bool(args["run_acid_heat_test"]),
				eff_trial,
				eff_ledger
			)
		&"fresco_unveil_chapel_cycle":
			return unveil_chapel_cycle(
				player_slot,
				int(args["workshop_id"]),
				int(args["cycle_id"]),
				String(args["patron_kind"]),
				int(args["patron_id"]),
				eff_cathedral,
				eff_abbey,
				eff_dynasty,
				eff_ledger
			)
		_:
			return {"ok": false, "error": "unknown_fresco_command:%s" % String(op)}


# ==============================================================================
# 1. Command 1: `fresco_slake_lime_pit` (36-Month Putty vs Quicklime Blister Ruin)
# ==============================================================================

@warning_ignore("integer_division")
func slake_lime_pit(
	player_slot: int,
	workshop_id: int,
	age_months: int,
	pit_units: int,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	if age_months < 0 or age_months > 120:
		return {"ok": false, "error": "invalid_age_months"}
	if pit_units <= 0 or pit_units > 40:
		return {"ok": false, "error": "invalid_pit_units"}

	var st: Dictionary = slots[player_slot]
	var ws: Dictionary = workshops[workshop_id]
	var total_cost := LIME_PIT_BASE_COST_CP + pit_units * LIME_UNIT_COST_CP
	if int(st["coin_cp"]) < total_cost:
		return {"ok": false, "error": "insufficient_coin"}

	st["coin_cp"] = int(st["coin_cp"]) - total_cost
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost
	vendor_materials_sink_cp += total_cost
	_sync_ledger_coin_delta(p_ledger, player_slot, -total_cost)

	var seq := next_lime_seq
	next_lime_seq += 1
	var lid := _alloc_id64(LIME_ID_TAG, workshop_id ^ (player_slot * 131071 + seq * 31), RealmRng.STREAM_CRF_PROFILE, seq)

	var unaged_quicklime := age_months < LIME_MIN_SAFE_MONTHS
	var lime_age_grade_bp := 0
	var outcome := "intonaco_putty_aged_prime"
	if unaged_quicklime:
		# Unaged hot quicklime retains unhydrated CaO nodules -> pops explosive craters in the fresco wall!
		lime_age_grade_bp = 2400 + age_months * 180
		outcome = "lime_pop_blister_ruin"
		st["lime_blisters_ruined"] = int(st["lime_blisters_ruined"]) + 1
		ws["lime_blisters"] = int(ws["lime_blisters"]) + 1
		hazard_log.append({
			"kind": "lime_pop_blister_ruin",
			"player_slot": player_slot,
			"lime_batch_id": lid,
			"age_months": age_months,
			"lime_age_grade_bp": lime_age_grade_bp,
			"tick": current_tick,
		})
	elif age_months >= LIME_PRIME_AGE_MONTHS:
		# 36+ months aged sunken-pit putty -> buttery smooth creamy *intonaco* (`>= 9600 bp`)!
		lime_age_grade_bp = mini(9950, LIME_PRIME_GRADE_MIN_BP + ((age_months - LIME_PRIME_AGE_MONTHS) * 15) + (pit_units * 8))
		outcome = "intonaco_putty_aged_prime"
		st["lime_batches_aged"] = int(st["lime_batches_aged"]) + 1
	else:
		# Partially aged (6..35 months): usable plaster but short of buttery masterwork grade
		lime_age_grade_bp = 7200 + ((age_months - LIME_MIN_SAFE_MONTHS) * 2300) / (LIME_PRIME_AGE_MONTHS - LIME_MIN_SAFE_MONTHS)
		outcome = "intonaco_putty_serviceable"
		st["lime_batches_aged"] = int(st["lime_batches_aged"]) + 1

	var lrec := {
		"lime_batch_id": lid,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"age_months": age_months,
		"pit_units": pit_units,
		"washed_river_sand_ratio_bp": 6667,      # Classical 2:1 washed river sand to slaked lime *intonaco*!
		"lime_age_grade_bp": lime_age_grade_bp,
		"unaged_quicklime": unaged_quicklime,
		"blister_ruin": unaged_quicklime,
		"outcome": outcome,
		"cost_cp": total_cost,
		"tick": current_tick,
	}
	lime_batches[lid] = lrec
	(st["owned_lime_ids"] as Array).append(lid)
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 40
	_log_command(player_slot, &"fresco_slake_lime_pit", lid,
		"slake age=%d mo units=%d grade=%d bp outcome=%s" % [age_months, pit_units, lime_age_grade_bp, outcome])

	return {
		"ok": not unaged_quicklime,
		"error": "lime_pop_blister_ruin" if unaged_quicklime else "",
		"lime_batch_id": lid,
		"age_months": age_months,
		"pit_units": pit_units,
		"lime_age_grade_bp": lime_age_grade_bp,
		"unaged_quicklime": unaged_quicklime,
		"outcome": outcome,
		"cost_cp": total_cost,
		"lime_batch": lrec.duplicate(true),
	}


# ==============================================================================
# 2. Command 2: `fresco_grind_mineral_pigment` (`CaravanseraiSim` Lapis + `GoldsmithLapidarySim` 24K Leaf)
# ==============================================================================

@warning_ignore("integer_division")
func grind_mineral_pigment(
	player_slot: int,
	workshop_id: int,
	pigment_id: String,
	use_caravanserai_lapis: bool,
	use_goldsmith_leaf: bool,
	p_caravan: CaravanseraiSim = null,
	p_goldsmith: GoldsmithLapidarySim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	var pk := pigment_id.strip_edges().to_lower()
	if not PIGMENT_SPECS.has(pk):
		return {"ok": false, "error": "unknown_pigment_id"}

	var st: Dictionary = slots[player_slot]
	var pspec: Dictionary = PIGMENT_SPECS[pk]
	var grind_cost := int(pspec["grind_cost_cp"])
	var leaf_cost := GOLD_LEAF_24K_COST_CP if use_goldsmith_leaf else 0
	var total_cost := grind_cost + leaf_cost
	if int(st["coin_cp"]) < total_cost:
		return {"ok": false, "error": "insufficient_coin"}

	st["coin_cp"] = int(st["coin_cp"]) - total_cost
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost
	vendor_materials_sink_cp += total_cost
	_sync_ledger_coin_delta(p_ledger, player_slot, -total_cost)

	# 1. Live `CaravanseraiSim` Silk-Road Badakhshan Cobalt Lapis-Lazuli coupling!
	var caravanserai_coupled := false
	var lapis_origin_label := "Local Apothecary Stock"
	var lapis_quote_cp := 0
	var chroma_bonus_bp := 0
	if use_caravanserai_lapis and pk == "ultramarine_lapis":
		if p_caravan != null:
			var stations := p_caravan.list_stations()
			if not stations.is_empty():
				var st_last: Dictionary = stations[stations.size() - 1]
				lapis_quote_cp = p_caravan.quote_good_price_cp(int(st_last["station_id"]), "cobalt_lapis_lazuli")
			var c_slot := p_caravan.get_slot_state(player_slot)
			var c_cargo: Dictionary = c_slot.get("cargo", {}) if not c_slot.is_empty() else {}
			var lapis_qty := int(c_cargo.get("cobalt_lapis_lazuli", 0))
			if lapis_qty > 0 or lapis_quote_cp > 0:
				caravanserai_coupled = true
				lapis_origin_label = "Badakhshan Silk-Road Caravanserai (cobalt_lapis_lazuli)"
				chroma_bonus_bp = 210
				# Consume 1 crate from live CaravanseraiSim cargo if slot holds live imported lapis!
				if lapis_qty > 0 and p_caravan.slots.has(player_slot):
					var live_cargo: Dictionary = (p_caravan.slots[player_slot] as Dictionary)["cargo"]
					live_cargo["cobalt_lapis_lazuli"] = maxi(0, lapis_qty - 1)
		else:
			lapis_origin_label = "Imported Badakhshan Lapis"
			chroma_bonus_bp = 120
	elif pk == "azurite_smalt_substitute":
		lapis_origin_label = "Cheap Local Copper Azurite / Smalt Adulterant"
	else:
		lapis_origin_label = String(pspec["label"])

	# 2. Live `GoldsmithLapidarySim` 24K Fine Gold-Leaf (`995‰`) + Agate Dog-Tooth Burnishing coupling!
	var goldsmith_coupled := false
	var gold_leaf_24k_burnished := false
	var gold_fineness_bp := 0
	var red_bole_gesso := false
	if use_goldsmith_leaf:
		gold_leaf_24k_burnished = true
		red_bole_gesso = true
		gold_fineness_bp = GoldsmithLapidarySim.FINE_GOLD_24K_BP
		if p_goldsmith != null:
			var g_spec: Dictionary = GoldsmithLapidarySim.ALLOY_SPECS.get("gold_24k", {})
			gold_fineness_bp = int(g_spec.get("fineness_bp", GoldsmithLapidarySim.FINE_GOLD_24K_BP))
			var g_slot := p_goldsmith.get_slot_state(player_slot)
			if not g_slot.is_empty() or not p_goldsmith.list_workshop_ids().is_empty():
				goldsmith_coupled = true
				if not g_slot.is_empty() and int(g_slot.get("raw_gold_oz", 0)) > 0 and p_goldsmith.slots.has(player_slot):
					var live_g: Dictionary = p_goldsmith.slots[player_slot]
					live_g["raw_gold_oz"] = maxi(0, int(live_g["raw_gold_oz"]) - 1)

	var seq := next_pigment_seq
	next_pigment_seq += 1
	var pid := _alloc_id64(PIGMENT_ID_TAG, RealmRng.hash_string(pk) ^ (player_slot * 65537 + seq * 47), RealmRng.STREAM_CRF_PROFILE, seq)

	var base_chroma := int(pspec["base_chroma_bp"])
	var final_chroma := mini(9960, base_chroma + chroma_bonus_bp + (80 if gold_leaf_24k_burnished and not bool(pspec["is_counterfeit_substitute"]) else 0))

	var prec := {
		"pigment_batch_id": pid,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"pigment_id": pk,
		"pigment_label": String(pspec["label"]),
		"mineral_formula": String(pspec["mineral_formula"]),
		"grind_slab": String(pspec["grind_slab"]),
		"muller_tool": "porphyry_stone_muller",
		"swatch_hex": String(pspec["swatch_hex"]),
		"chroma_bp": final_chroma,
		"alkali_fast": bool(pspec["alkali_fast"]),
		"heat_iron_fast": bool(pspec["heat_iron_fast"]),
		"acid_fast_lapis": bool(pspec["acid_fast_lapis"]),
		"is_counterfeit_substitute": bool(pspec["is_counterfeit_substitute"]),
		"caravanserai_coupled": caravanserai_coupled,
		"lapis_origin_label": lapis_origin_label,
		"lapis_bazaar_quote_cp": lapis_quote_cp,
		"goldsmith_coupled": goldsmith_coupled,
		"gold_leaf_24k_burnished": gold_leaf_24k_burnished,
		"gold_fineness_bp": gold_fineness_bp,
		"red_bole_gesso": red_bole_gesso,
		"burnisher_tool": "agate_dog_tooth" if gold_leaf_24k_burnished else "none",
		"cost_cp": total_cost,
		"tick": current_tick,
	}
	pigment_batches[pid] = prec
	(st["owned_pigment_ids"] as Array).append(pid)
	st["pigments_ground"] = int(st["pigments_ground"]) + 1
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 35

	_log_command(player_slot, &"fresco_grind_mineral_pigment", pid,
		"grind %s chroma=%d bp caravan=%s gold24k=%s" % [pk, final_chroma, str(caravanserai_coupled), str(goldsmith_coupled)])

	return {
		"ok": true,
		"pigment_batch_id": pid,
		"pigment_id": pk,
		"chroma_bp": final_chroma,
		"is_counterfeit_substitute": bool(pspec["is_counterfeit_substitute"]),
		"caravanserai_coupled": caravanserai_coupled,
		"lapis_origin_label": lapis_origin_label,
		"goldsmith_coupled": goldsmith_coupled,
		"gold_leaf_24k_burnished": gold_leaf_24k_burnished,
		"gold_fineness_bp": gold_fineness_bp,
		"cost_cp": total_cost,
		"pigment_batch": prec.duplicate(true),
	}


# ==============================================================================
# 3. Live C++ `MatterSim` + `WeatherClimateSim` Wet-Plaster *Giornata* Carbonation Probe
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


## Executes a REAL live 3D C++ `MatterSim` Chapel Wall Wet *Intonaco* Carbonation Probe!
##   - Builds a stone masonry chapel wall (`id_stone`) coated with fresh lime *intonaco* (`id_plaster`)
##     and damp pore-water hydration film (`id_water`).
##   - **Optimal *Buon Fresco* (`moisture_bp 6500..8500`, `12.0°C–24.0°C`):**
##       Live C++ `MatterSim` preserves liquid pore water (`ice == 0`, `plaster` intact) as CO2
##       crystallizes pigment inside calcium carbonate -> `fresco_carbonated_eternal = true` (`500yr`!).
##   - **Negative Control #1 (*a Secco* Flaking, `moisture_bp < 1500`):**
##       Plaster dried past the 12-hour *giornata* window (`water_cells_active == 0`) -> no calcite
##       crystal lock -> `fresco_secco_flaked` (peels off in sheets, rejected by Patron!).
##   - **Negative Control #2 (Winter Frost Spalling, `< 0°C` unheated chapel):**
##       Live C++ `MatterSim` freezes wet *intonaco* pore water natively (`water.freeze = 0.0` ->
##       `id_ice`, `ice_cells_formed > 0`) & spalls plaster into `id_sand` -> `fresco_frost_spalled`!
@warning_ignore("integer_division")
static func run_fresco_giornata_matter_probe(
	moisture_bp: int,
	chapel_temp_dc: int,
	chapel_heated: bool = false,
	p_weather: WeatherClimateSim = null
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var eff_temp_dc := chapel_temp_dc
	var weather_state_label := "clear"
	var weather_coupled := false
	if p_weather != null:
		var wsnap := p_weather.get_snapshot()
		weather_state_label = String(wsnap.get("weather_state", "clear"))
		var w_temp_dc := int(wsnap.get("ambient_temp_dc", chapel_temp_dc))
		weather_coupled = true
		# Unheated winter chapel inherits freezing exterior cold unless explicit colder temp passed
		if not chapel_heated and w_temp_dc < FROST_FREEZE_THRESHOLD_DC and eff_temp_dc >= FROST_FREEZE_THRESHOLD_DC:
			eff_temp_dc = w_temp_dc
		elif chapel_heated and eff_temp_dc < CARBONATION_TEMP_MIN_DC:
			eff_temp_dc = 165  # Charcoal braziers warm chapel to safe 16.5°C!
	elif chapel_heated and eff_temp_dc < CARBONATION_TEMP_MIN_DC:
		eff_temp_dc = 165

	var size := Vector3i(12, 10, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if reg.rows.has("water"):
		(reg.rows["water"] as Dictionary)["freeze"] = 0.0
		(reg.rows["water"] as Dictionary)["freeze_into"] = "ice"

	var amb_c := clampf(float(eff_temp_dc) / 10.0, -25.0, 42.0)
	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", amb_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 12)
	msim.call(&"set_focus", Vector3(6.0, 5.0, 5.0), 26.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_plaster := int(mids.get("plaster", 3))
	var id_water := int(mids.get("water", 9))
	var id_ice := int(mids.get("ice", 10))
	var id_sand := int(mids.get("sand", 14))

	# 1. Chapel Limestone Wall (`x=2..9, y=1..8, z=2..3`) + Floor Tray (`y=0`)
	msim.call(&"paint_box", Vector3i(1, 0, 1), Vector3i(10, 0, 8), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 1, 2), Vector3i(9, 8, 3), id_stone, true)
	#    Thin stone containment ledges around the wet *intonaco* sample test bay (`z=5`) so liquid water sits against plaster!
	msim.call(&"paint_box", Vector3i(2, 1, 4), Vector3i(9, 1, 6), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 4), Vector3i(2, 7, 6), id_stone, true)
	msim.call(&"paint_box", Vector3i(9, 2, 4), Vector3i(9, 7, 6), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 6), Vector3i(9, 7, 6), id_stone, true)

	# 2. Fresh Lime *Intonaco* Plaster Coat (`x=3..8, y=2..7, z=4`)
	var plaster_coords: Array[Vector3i] = []
	var pore_coords: Array[Vector3i] = []
	for x in range(3, 9):
		for y in range(2, 8):
			var pp := Vector3i(x, y, 4)
			msim.call(&"set_cell", pp, id_plaster, true)
			plaster_coords.append(pp)
			# Populate live liquid pore-water cells in `z=5` proportional to `moisture_bp`!
			# Dry *a secco* (< 1500 bp) places ZERO liquid pore-water cells!
			if moisture_bp >= SECCO_DRY_THRESHOLD_BP:
				var fill_rows := 6 if moisture_bp >= INTONACO_DAMP_MIN_BP else 2
				if (y - 2) < fill_rows:
					var wp := Vector3i(x, y, 5)
					msim.call(&"set_cell", wp, id_water, false)
					pore_coords.append(wp)

	# Initialize wall & chapel microclimate temperature
	for x in range(12):
		for y in range(10):
			for z in range(10):
				msim.call(&"set_temperature", Vector3i(x, y, z), amb_c)

	var temp_curve_dc: Array[int] = []
	var moisture_curve_bp: Array[int] = []
	var ice_curve: Array[int] = []
	var cur_moist_bp := clampi(moisture_bp, 0, BPS_SCALE)

	# Step live C++ MatterSim 12 times, measuring real thermal equilibrium & native water->ice freezing!
	for step_i in range(12):
		# Apply external chapel thermal boundary on wall exterior & air
		for x in range(2, 10):
			for y in range(1, 9):
				msim.call(&"set_temperature", Vector3i(x, y, 2), amb_c)
				msim.call(&"set_temperature", Vector3i(x, y, 7), amb_c)
				if amb_c < 0.0:
					# Freezing winter draft chills the damp plaster face below 0°C!
					msim.call(&"set_temperature", Vector3i(x, y, 5), amb_c)
		msim.call(&"step", 0.05)

		var t_sum := 0.0
		var t_n := 0
		for pp: Vector3i in plaster_coords:
			var tc := float(msim.call(&"get_temperature", pp))
			if is_finite(tc):
				t_sum += tc
				t_n += 1
		var mean_c := t_sum / float(maxi(1, t_n))
		temp_curve_dc.append(int(round(mean_c * 10.0)))

		# Count native `id_ice` cells formed inside the wet plaster pore layer!
		var step_ice := 0
		for wp: Vector3i in pore_coords:
			if int(msim.call(&"get_cell", wp)) == id_ice:
				step_ice += 1
		ice_curve.append(step_ice)

		# Moisture evaporation/carbonation progression (pure integer!)
		if step_ice > 0:
			cur_moist_bp = maxi(0, cur_moist_bp - 520)
		elif moisture_bp < SECCO_DRY_THRESHOLD_BP:
			cur_moist_bp = maxi(200, cur_moist_bp - 45)
		else:
			# Optimal *giornata* carbonation gently releases moisture while CaCO3 crystal matrix forms
			cur_moist_bp = maxi(4200, cur_moist_bp - 165)
		moisture_curve_bp.append(cur_moist_bp)

	# Final Live C++ MatterSim Volume Audit!
	var ice_cells_formed := 0
	var liquid_water_cells := 0
	for wp: Vector3i in pore_coords:
		var cid := int(msim.call(&"get_cell", wp))
		if cid == id_ice:
			ice_cells_formed += 1
		elif cid == id_water:
			liquid_water_cells += 1

	# Ice crystal expansion inside wet plaster spalls adjacent lime *intonaco* into crumbling sand!
	var plaster_spalled_cells := 0
	if ice_cells_formed > 0:
		for pp: Vector3i in plaster_coords:
			var front_cell := int(msim.call(&"get_cell", Vector3i(pp.x, pp.y, 5)))
			if front_cell == id_ice:
				msim.call(&"set_cell", pp, id_sand, true)
				plaster_spalled_cells += 1

	var plaster_intact_cells := 0
	for pp: Vector3i in plaster_coords:
		if int(msim.call(&"get_cell", pp)) == id_plaster:
			plaster_intact_cells += 1

	var final_temp_dc := temp_curve_dc[temp_curve_dc.size() - 1] if not temp_curve_dc.is_empty() else eff_temp_dc

	# Classify authoritative physical *Buon Fresco* outcome
	var outcome := "fresco_carbonated_eternal"
	var carbonated_eternal := false
	var secco_flaked := false
	var frost_spalled := false

	if eff_temp_dc < FROST_FREEZE_THRESHOLD_DC or final_temp_dc < FROST_FREEZE_THRESHOLD_DC or ice_cells_formed > 0:
		outcome = "fresco_frost_spalled"
		frost_spalled = true
	elif moisture_bp < SECCO_DRY_THRESHOLD_BP:
		outcome = "fresco_secco_flaked"
		secco_flaked = true
	elif moisture_bp >= INTONACO_DAMP_MIN_BP and moisture_bp <= INTONACO_DAMP_MAX_BP \
			and eff_temp_dc >= CARBONATION_TEMP_MIN_DC and eff_temp_dc <= CARBONATION_TEMP_MAX_DC \
			and ice_cells_formed == 0 and plaster_spalled_cells == 0:
		outcome = "fresco_carbonated_eternal"
		carbonated_eternal = true
	elif moisture_bp < INTONACO_DAMP_MIN_BP:
		outcome = "fresco_secco_flaked"
		secco_flaked = true
	else:
		outcome = "fresco_slump_washout"

	return {
		"ok": true,
		"live_matter": true,
		"weather_coupled": weather_coupled,
		"weather_state": weather_state_label,
		"chapel_heated": chapel_heated,
		"initial_moisture_bp": moisture_bp,
		"final_moisture_bp": cur_moist_bp,
		"effective_temp_dc": eff_temp_dc,
		"final_temp_dc": final_temp_dc,
		"pore_cells_total": pore_coords.size(),
		"liquid_water_cells": liquid_water_cells,
		"ice_cells_formed": ice_cells_formed,
		"plaster_cells_total": plaster_coords.size(),
		"plaster_intact_cells": plaster_intact_cells,
		"plaster_spalled_cells": plaster_spalled_cells,
		"fresco_carbonated_eternal": carbonated_eternal,
		"secco_flaked": secco_flaked,
		"frost_spalled": frost_spalled,
		"outcome": outcome,
		"temp_curve_dc": temp_curve_dc,
		"moisture_curve_bp": moisture_curve_bp,
		"ice_curve": ice_curve,
	}


# ==============================================================================
# 4. Command 3: `fresco_paint_giornata_plaster` (True Buon Fresco vs Secco / Frost / Quicklime)
# ==============================================================================

@warning_ignore("integer_division")
func paint_giornata_plaster(
	player_slot: int,
	workshop_id: int,
	lime_batch_id: int,
	pigment_batch_id: int,
	moisture_bp: int,
	chapel_temp_dc: int,
	chapel_heated: bool = false,
	giornata_hours: int = 4,
	mural_title: String = "",
	run_live_matter: bool = true,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	if not lime_batches.has(lime_batch_id):
		return {"ok": false, "error": "unknown_lime_batch_id"}
	if not pigment_batches.has(pigment_batch_id):
		return {"ok": false, "error": "unknown_pigment_batch_id"}
	if moisture_bp < 0 or moisture_bp > BPS_SCALE:
		return {"ok": false, "error": "invalid_moisture_bp"}

	var lrec: Dictionary = lime_batches[lime_batch_id]
	var prec: Dictionary = pigment_batches[pigment_batch_id]
	if int(lrec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "lime_batch_not_owned"}
	if int(prec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "pigment_batch_not_owned"}

	var st: Dictionary = slots[player_slot]
	var ws: Dictionary = workshops[workshop_id]
	if int(st["coin_cp"]) < GIORNATA_SCAFFOLD_COST_CP:
		return {"ok": false, "error": "insufficient_coin"}

	st["coin_cp"] = int(st["coin_cp"]) - GIORNATA_SCAFFOLD_COST_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + GIORNATA_SCAFFOLD_COST_CP
	vendor_materials_sink_cp += GIORNATA_SCAFFOLD_COST_CP
	_sync_ledger_coin_delta(p_ledger, player_slot, -GIORNATA_SCAFFOLD_COST_CP)

	var probe: Dictionary
	if run_live_matter:
		probe = run_fresco_giornata_matter_probe(moisture_bp, chapel_temp_dc, chapel_heated, p_weather)
	else:
		var eff_t := 165 if (chapel_heated and chapel_temp_dc < CARBONATION_TEMP_MIN_DC) else chapel_temp_dc
		var is_frost := eff_t < FROST_FREEZE_THRESHOLD_DC
		var is_secco := (not is_frost) and (moisture_bp < INTONACO_DAMP_MIN_BP)
		var is_et := (not is_frost) and (not is_secco) and (moisture_bp <= INTONACO_DAMP_MAX_BP) and (eff_t >= CARBONATION_TEMP_MIN_DC) and (eff_t <= CARBONATION_TEMP_MAX_DC)
		probe = {
			"ok": true,
			"live_matter": false,
			"weather_coupled": p_weather != null,
			"weather_state": String(p_weather.get_snapshot().get("weather_state", "clear")) if p_weather != null else "clear",
			"chapel_heated": chapel_heated,
			"initial_moisture_bp": moisture_bp,
			"final_moisture_bp": maxi(4200, moisture_bp - 1800) if is_et else maxi(200, moisture_bp - 500),
			"effective_temp_dc": eff_t,
			"final_temp_dc": eff_t,
			"pore_cells_total": 36 if moisture_bp >= SECCO_DRY_THRESHOLD_BP else 0,
			"liquid_water_cells": 36 if is_et else 0,
			"ice_cells_formed": 36 if is_frost else 0,
			"plaster_cells_total": 36,
			"plaster_intact_cells": 0 if is_frost else 36,
			"plaster_spalled_cells": 36 if is_frost else 0,
			"fresco_carbonated_eternal": is_et,
			"secco_flaked": is_secco,
			"frost_spalled": is_frost,
			"outcome": "fresco_frost_spalled" if is_frost else ("fresco_secco_flaked" if is_secco else ("fresco_carbonated_eternal" if is_et else "fresco_slump_washout")),
			"temp_curve_dc": [eff_t, eff_t, eff_t],
			"moisture_curve_bp": [moisture_bp, moisture_bp, moisture_bp],
			"ice_curve": [36 if is_frost else 0, 36 if is_frost else 0, 36 if is_frost else 0],
		}

	var seq := next_cycle_seq
	next_cycle_seq += 1
	var cid := _alloc_id64(CYCLE_ID_TAG, lime_batch_id ^ pigment_batch_id ^ (player_slot * 99991 + seq * 19), RealmRng.STREAM_CRF_PROFILE, seq)

	var outcome := String(probe["outcome"])
	var carbonated_eternal := bool(probe["fresco_carbonated_eternal"])
	var permanence_years := 0
	var grade_bp := 0

	# Unaged quicklime ALWAYS destroys the painted fresco wall with blistering CaO pop-craters!
	if bool(lrec["unaged_quicklime"]):
		outcome = "lime_pop_blister_ruin"
		carbonated_eternal = false
		permanence_years = 1
		grade_bp = 2200
		hazard_log.append({
			"kind": "lime_pop_blister_ruin",
			"player_slot": player_slot,
			"cycle_id": cid,
			"lime_age_months": int(lrec["age_months"]),
			"tick": current_tick,
		})
	elif outcome == "fresco_frost_spalled":
		carbonated_eternal = false
		permanence_years = 0
		grade_bp = 1400
		st["frost_spalled_count"] = int(st["frost_spalled_count"]) + 1
		ws["frost_spalls"] = int(ws["frost_spalls"]) + 1
		hazard_log.append({
			"kind": "fresco_frost_spalled",
			"player_slot": player_slot,
			"cycle_id": cid,
			"temp_dc": int(probe["effective_temp_dc"]),
			"ice_cells_formed": int(probe["ice_cells_formed"]),
			"plaster_spalled_cells": int(probe["plaster_spalled_cells"]),
			"tick": current_tick,
		})
		_push_fresco_notice(player_slot, "deed.BuildingDamaged", int(ws["settlement_id"]),
			"WINTER FROST SPALLING (%s): Unheated chapel fell to %d.%d°C — wet intonaco froze into %d ice cells & shattered the fresco wall!" % [
				String(ws["settlement_name"]), int(probe["effective_temp_dc"]) / 10, absi(int(probe["effective_temp_dc"]) % 10), int(probe["ice_cells_formed"])
			], 0.88, true)
	elif outcome == "fresco_secco_flaked":
		carbonated_eternal = false
		permanence_years = SECCO_PERMANENCE_YEARS
		grade_bp = 3100
		st["secco_flaked_count"] = int(st["secco_flaked_count"]) + 1
		ws["secco_failures"] = int(ws["secco_failures"]) + 1
		hazard_log.append({
			"kind": "fresco_secco_flaked",
			"player_slot": player_slot,
			"cycle_id": cid,
			"moisture_bp": moisture_bp,
			"giornata_hours": giornata_hours,
			"tick": current_tick,
		})
		_push_fresco_notice(player_slot, "deed.BuildingDamaged", int(ws["settlement_id"]),
			"A SECCO FLAKING REJECTION (%s): Plaster dried to %d.%d%% moisture past the 12-hour giornata — pigment peeled off in powdery sheets!" % [
				String(ws["settlement_name"]), moisture_bp / 100, (moisture_bp % 100) / 10
			], 0.82, true)
	elif carbonated_eternal:
		permanence_years = ETERNAL_PERMANENCE_YEARS
		# Weighted composite of aged lime quality + mineral chroma + 24K gold-leaf burnishing
		var lime_g := int(lrec["lime_age_grade_bp"])
		var pig_c := int(prec["chroma_bp"])
		var base_g := (lime_g + pig_c) / 2
		if bool(prec["gold_leaf_24k_burnished"]) and not bool(prec["is_counterfeit_substitute"]):
			base_g += 120
		if not bool(prec["is_counterfeit_substitute"]) and int(lrec["age_months"]) >= LIME_PRIME_AGE_MONTHS:
			grade_bp = clampi(maxi(ETERNAL_MIN_GRADE_BP, base_g), ETERNAL_MIN_GRADE_BP, 9950)
		else:
			grade_bp = clampi(base_g, 5800, 9550)
		st["cycles_carbonated"] = int(st["cycles_carbonated"]) + 1
		ws["cycles_carbonated"] = int(ws["cycles_carbonated"]) + 1
	else:
		carbonated_eternal = false
		permanence_years = 15
		grade_bp = 4800

	var clean_title := mural_title.strip_edges()
	if clean_title == "":
		clean_title = "Cappella Celestial Cycle #%d (%s)" % [seq, String(ws["settlement_name"])]

	var crec := {
		"cycle_id": cid,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"mural_title": clean_title,
		"lime_batch_id": lime_batch_id,
		"lime_age_months": int(lrec["age_months"]),
		"lime_age_grade_bp": int(lrec["lime_age_grade_bp"]),
		"pigment_batch_id": pigment_batch_id,
		"actual_pigment_id": String(prec["pigment_id"]),
		"actual_pigment_label": String(prec["pigment_label"]),
		"is_counterfeit_substitute": bool(prec["is_counterfeit_substitute"]),
		"caravanserai_coupled": bool(prec["caravanserai_coupled"]),
		"goldsmith_coupled": bool(prec["goldsmith_coupled"]),
		"gold_leaf_24k_burnished": bool(prec["gold_leaf_24k_burnished"]),
		"gold_fineness_bp": int(prec["gold_fineness_bp"]),
		"moisture_bp": moisture_bp,
		"chapel_temp_dc": int(probe["effective_temp_dc"]),
		"chapel_heated": chapel_heated,
		"giornata_hours": giornata_hours,
		"fresco_carbonated_eternal": carbonated_eternal,
		"permanence_years": permanence_years,
		"grade_bp": grade_bp,
		"ice_cells_formed": int(probe["ice_cells_formed"]),
		"plaster_spalled_cells": int(probe["plaster_spalled_cells"]),
		"outcome": outcome,
		"assayed": false,
		"assay_passed": false,
		"assay_seal_code": "",
		"fraud_condemned": false,
		"unveiled": false,
		"charter_item_id": 0,
		"patent_item_id": 0,
		"polyptych_item_id": 0,
		"matter_probe": probe.duplicate(true),
		"tick": current_tick,
	}
	fresco_cycles[cid] = crec
	(st["owned_cycle_ids"] as Array).append(cid)
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 60

	_log_command(player_slot, &"fresco_paint_giornata_plaster", cid,
		"paint outcome=%s moist=%d bp temp=%d dc ice=%d grade=%d bp" % [
			outcome, moisture_bp, int(probe["effective_temp_dc"]), int(probe["ice_cells_formed"]), grade_bp
		])

	if not carbonated_eternal:
		return {
			"ok": false,
			"error": outcome,
			"cycle_id": cid,
			"outcome": outcome,
			"fresco_carbonated_eternal": false,
			"permanence_years": permanence_years,
			"grade_bp": grade_bp,
			"ice_cells_formed": int(probe["ice_cells_formed"]),
			"plaster_spalled_cells": int(probe["plaster_spalled_cells"]),
			"matter_probe": probe,
			"cycle": crec.duplicate(true),
		}

	return {
		"ok": true,
		"cycle_id": cid,
		"outcome": outcome,
		"fresco_carbonated_eternal": true,
		"permanence_years": permanence_years,
		"grade_bp": grade_bp,
		"ice_cells_formed": 0,
		"plaster_spalled_cells": 0,
		"matter_probe": probe,
		"cycle": crec.duplicate(true),
	}


# ==============================================================================
# 5. Command 4: `fresco_assay_ultramarine` (Acid/Heat Test & Substitution Fraud Law)
# ==============================================================================

func assay_ultramarine(
	player_slot: int,
	workshop_id: int,
	cycle_id: int,
	claimed_pigment: String,
	run_acid_heat_test: bool,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	if not fresco_cycles.has(cycle_id):
		return {"ok": false, "error": "unknown_cycle_id"}
	var claimed_k := claimed_pigment.strip_edges().to_lower()
	if not PIGMENT_SPECS.has(claimed_k):
		return {"ok": false, "error": "unknown_claimed_pigment"}

	var cyc: Dictionary = fresco_cycles[cycle_id]
	if int(cyc["owner_slot"]) != player_slot:
		return {"ok": false, "error": "cycle_not_owned"}
	if not bool(cyc["fresco_carbonated_eternal"]):
		return {"ok": false, "error": "cannot_assay_failed_plaster:%s" % String(cyc["outcome"])}

	var st: Dictionary = slots[player_slot]
	var ws: Dictionary = workshops[workshop_id]
	if int(st["coin_cp"]) < ASSAY_GUILD_FEE_CP:
		return {"ok": false, "error": "insufficient_coin"}

	st["coin_cp"] = int(st["coin_cp"]) - ASSAY_GUILD_FEE_CP
	st["guild_fees_paid_cp"] = int(st["guild_fees_paid_cp"]) + ASSAY_GUILD_FEE_CP
	guild_st_luke_treasury_cp += ASSAY_GUILD_FEE_CP
	_sync_ledger_coin_delta(p_ledger, player_slot, -ASSAY_GUILD_FEE_CP)

	var actual_k := String(cyc["actual_pigment_id"])
	var is_sub_fraud := (claimed_k == "ultramarine_lapis") and (actual_k != "ultramarine_lapis" or bool(cyc["is_counterfeit_substitute"]))
	if not is_sub_fraud and bool(cyc["is_counterfeit_substitute"]):
		is_sub_fraud = true

	var seq := next_assay_seq
	next_assay_seq += 1
	var aid := _alloc_id64(ASSAY_ID_TAG, cycle_id ^ (player_slot * 77713 + seq), RealmRng.STREAM_POL_JUSTICE, seq)

	if is_sub_fraud and run_acid_heat_test:
		# CAUGHT BY GUILD ACID & RED-HOT IRON PIGMENT ASSAY!
		# Real Ultramarine stays royal cobalt on red-hot iron; cheap Azurite/Smalt blackens & fizzes green!
		var fine_paid := mini(int(st["coin_cp"]), FRAUD_PROSECUTION_FINE_CP)
		st["coin_cp"] = int(st["coin_cp"]) - fine_paid
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + fine_paid
		guild_st_luke_treasury_cp += fine_paid
		_sync_ledger_coin_delta(p_ledger, player_slot, -fine_paid)

		var restit_paid := mini(int(st["coin_cp"]), FRAUD_PATRON_RESTITUTION_CP)
		st["coin_cp"] = int(st["coin_cp"]) - restit_paid
		st["restitution_paid_cp"] = int(st["restitution_paid_cp"]) + restit_paid
		patron_restitution_escrow_cp += restit_paid
		_sync_ledger_coin_delta(p_ledger, player_slot, -restit_paid)

		st["guild_suspended"] = true
		st["frauds_condemned"] = int(st["frauds_condemned"]) + 1
		st["guild_reputation"] = maxi(-100, int(st["guild_reputation"]) - 48)
		ws["frauds_prosecuted"] = int(ws["frauds_prosecuted"]) + 1

		cyc["assayed"] = true
		cyc["assay_passed"] = false
		cyc["fraud_condemned"] = true
		cyc["outcome"] = "pigment_substitution_fraud"

		var trial_res := _prosecute_pigment_fraud(
			p_trial,
			player_slot,
			"merchant_guild",
			FRAUD_PROSECUTION_FINE_CP,
			"Guild of St. Luke Acid & Red-Hot Iron Assay caught %s substituted for Silk-Road Ultramarine Lapis (blackened copper-oxide residue)!" % actual_k
		)

		var proc_msg := "GUILD OF ST. LUKE PROCLAMATION (%s): Bottega of %s convicted of ULTRAMARINE SUBSTITUTION FRAUD (%s passed as Badakhshan Lapis)! Fined %d cp + %d cp Patron restitution & suspended from the Guild!" % [
			String(ws["settlement_name"]), String(st["name"]), actual_k, fine_paid, restit_paid
		]
		var n1 := _push_fresco_notice(player_slot, "deed.Accuse", int(ws["settlement_id"]), proc_msg, 0.96, true)
		var n2 := _push_fresco_notice(player_slot, "event.LicenceRevoked", int(ws["settlement_id"]), proc_msg, 0.94, true)
		var n3 := _push_fresco_notice(player_slot, "event.Verdict", int(ws["settlement_id"]), proc_msg, 0.92, true)

		var fid := _alloc_id64(FRAUD_ID_TAG, aid ^ (seq * 97), RealmRng.STREAM_POL_VERDICT, next_fraud_seq)
		next_fraud_seq += 1

		var arec := {
			"assay_id": aid,
			"fraud_case_id": fid,
			"cycle_id": cycle_id,
			"owner_slot": player_slot,
			"workshop_id": workshop_id,
			"claimed_pigment": claimed_k,
			"actual_pigment": actual_k,
			"acid_heat_test_ran": true,
			"hot_iron_reaction": "blackened_tenorite_copper_oxide",
			"acid_reaction": "green_effervescence_carbonate_adulterant",
			"passed": false,
			"fraud_detected": true,
			"charge": "pigment_substitution_fraud",
			"fine_assessed_cp": FRAUD_PROSECUTION_FINE_CP,
			"fine_paid_cp": fine_paid,
			"restitution_assessed_cp": FRAUD_PATRON_RESTITUTION_CP,
			"restitution_paid_cp": restit_paid,
			"guild_suspended": true,
			"trial_verdict": String(trial_res.get("verdict", "fined")),
			"trial_escalated": bool(trial_res.get("ok", false)),
			"trial_bounty_cp": int(trial_res.get("bounty_cp", FRAUD_PROSECUTION_FINE_CP)),
			"proclamation": proc_msg,
			"assay_seal_code": "",
			"tick": current_tick,
		}
		assays[aid] = arec
		fraud_docket.append(arec.duplicate(true))
		st["command_seq"] = int(st["command_seq"]) + 1
		current_tick += 30

		_log_command(player_slot, &"fresco_assay_ultramarine", aid,
			"FRAUD pigment_substitution_fraud actual=%s fine=%d cp restit=%d cp" % [actual_k, fine_paid, restit_paid])

		return {
			"ok": false,
			"error": "pigment_substitution_fraud",
			"charge": "pigment_substitution_fraud",
			"assay_id": aid,
			"fraud_case_id": fid,
			"cycle_id": cycle_id,
			"fraud_detected": true,
			"fine_assessed_cp": FRAUD_PROSECUTION_FINE_CP,
			"fine_paid_cp": fine_paid,
			"restitution_paid_cp": restit_paid,
			"guild_suspended": true,
			"trial_result": trial_res,
			"proclamation": proc_msg,
			"notices": [n1, n2, n3],
			"assay": arec.duplicate(true),
		}

	# GENUINE AUTHENTIC PIGMENT PASS!
	var seal_code := "%s-ULT-%d-%04d" % [String(ws["seal_prefix"]), current_year, seq]
	cyc["assayed"] = true
	cyc["assay_passed"] = true
	cyc["assay_seal_code"] = seal_code
	st["assays_passed"] = int(st["assays_passed"]) + 1
	st["guild_reputation"] = mini(100, int(st["guild_reputation"]) + 8)

	var pass_rec := {
		"assay_id": aid,
		"fraud_case_id": 0,
		"cycle_id": cycle_id,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"claimed_pigment": claimed_k,
		"actual_pigment": actual_k,
		"acid_heat_test_ran": run_acid_heat_test,
		"hot_iron_reaction": "unblackened_royal_cobalt_lazurite" if actual_k == "ultramarine_lapis" else "mineral_verified_stable",
		"acid_reaction": "authentic_lapis_verified" if actual_k == "ultramarine_lapis" else "earth_mineral_verified",
		"passed": true,
		"fraud_detected": false,
		"charge": "",
		"fine_assessed_cp": 0,
		"fine_paid_cp": 0,
		"restitution_assessed_cp": 0,
		"restitution_paid_cp": 0,
		"guild_suspended": false,
		"trial_verdict": "none",
		"trial_escalated": false,
		"trial_bounty_cp": 0,
		"proclamation": "",
		"assay_seal_code": seal_code,
		"tick": current_tick,
	}
	assays[aid] = pass_rec
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 20

	_log_command(player_slot, &"fresco_assay_ultramarine", aid,
		"PASSED seal=%s pigment=%s" % [seal_code, actual_k])

	return {
		"ok": true,
		"assay_id": aid,
		"cycle_id": cycle_id,
		"passed": true,
		"fraud_detected": false,
		"assay_seal_code": seal_code,
		"hot_iron_reaction": String(pass_rec["hot_iron_reaction"]),
		"assay": pass_rec.duplicate(true),
	}


# ==============================================================================
# 6. Command 5: `fresco_unveil_chapel_cycle` (Cathedral +1800 / Abbey +1400 / Dynasty +2000 & 3x $i64 Heirlooms)
# ==============================================================================

@warning_ignore("integer_division")
func unveil_chapel_cycle(
	player_slot: int,
	workshop_id: int,
	cycle_id: int,
	patron_kind: String,
	patron_id: int,
	p_cathedral: CathedralMegaprojectSim = null,
	p_abbey: MonasticAbbeySim = null,
	p_dynasty: NobleDynastySim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	if not fresco_cycles.has(cycle_id):
		return {"ok": false, "error": "unknown_cycle_id"}
	var pkind := patron_kind.strip_edges().to_lower()
	if not COMMISSION_PATRON_SPECS.has(pkind):
		return {"ok": false, "error": "unknown_patron_kind"}

	var st: Dictionary = slots[player_slot]
	if bool(st["guild_suspended"]):
		return {"ok": false, "error": "guild_of_st_luke_suspended"}

	var cyc: Dictionary = fresco_cycles[cycle_id]
	if int(cyc["owner_slot"]) != player_slot:
		return {"ok": false, "error": "cycle_not_owned"}
	if not bool(cyc["fresco_carbonated_eternal"]):
		return {"ok": false, "error": "cycle_not_carbonated_eternal"}
	if bool(cyc["fraud_condemned"]):
		return {"ok": false, "error": "cycle_condemned_for_fraud"}
	if not bool(cyc["assay_passed"]) or String(cyc["assay_seal_code"]) == "":
		return {"ok": false, "error": "cycle_not_assayed"}
	if bool(cyc["unveiled"]):
		return {"ok": false, "error": "cycle_already_unveiled"}

	var ws: Dictionary = workshops[workshop_id]
	var cspec: Dictionary = COMMISSION_PATRON_SPECS[pkind]

	# Exact integer copper settlement (`0 cp` conservation drift!)
	var gross_cp := int(cspec["gross_payout_cp"])
	if bool(cyc["gold_leaf_24k_burnished"]):
		gross_cp += POLYPTYCH_GOLD_BONUS_CP
	var guild_tithe_cp := (gross_cp * GUILD_TITHE_BP) / BPS_SCALE
	var net_cp := gross_cp - guild_tithe_cp

	total_patron_payouts_cp += gross_cp
	guild_st_luke_treasury_cp += guild_tithe_cp
	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["commissions_earned_cp"] = int(st["commissions_earned_cp"]) + net_cp
	_sync_ledger_coin_delta(p_ledger, player_slot, net_cp)

	# LIVE Cross-System Prestige & Piety Uplifts:
	#   - CathedralMegaprojectSim: +1800 bp Wonder Prestige
	#   - MonasticAbbeySim:        +1400 bp Abbey Piety
	#   - NobleDynastySim:         +2000 bp House Renown
	var cathedral_coupled := false
	var abbey_coupled := false
	var dynasty_coupled := false
	var cathedral_lift_bp := 0
	var abbey_lift_bp := 0
	var dynasty_lift_bp := 0
	var target_cathedral_id := 0
	var target_abbey_id := 0
	var target_house_id := 0
	var patron_names: Array[String] = []

	if int(cspec["cathedral_lift_bp"]) > 0 and p_cathedral != null:
		var cids := p_cathedral.list_cathedral_ids()
		if patron_id != 0 and p_cathedral.cathedrals.has(patron_id):
			target_cathedral_id = patron_id
		elif not cids.is_empty():
			target_cathedral_id = cids[0]
		if target_cathedral_id != 0:
			var cat: Dictionary = p_cathedral.cathedrals[target_cathedral_id]
			cathedral_lift_bp = int(cspec["cathedral_lift_bp"])
			cat["craftwork_prestige_bp"] = int(cat.get("craftwork_prestige_bp", 0)) + cathedral_lift_bp
			cat["wonder_prestige_bp"] = int(cat.get("wonder_prestige_bp", 0)) + cathedral_lift_bp
			cat["fresco_cycle_prestige_bp"] = int(cat.get("fresco_cycle_prestige_bp", 0)) + cathedral_lift_bp
			patron_names.append(String(cat.get("cathedral_name", "Grand Cathedral")))
			cathedral_coupled = true

	if int(cspec["abbey_lift_bp"]) > 0 and p_abbey != null:
		var aids := p_abbey.list_abbey_ids()
		if patron_id != 0 and p_abbey.abbeys.has(patron_id):
			target_abbey_id = patron_id
		elif not aids.is_empty():
			target_abbey_id = aids[0]
		if target_abbey_id != 0:
			var ab: Dictionary = p_abbey.abbeys[target_abbey_id]
			abbey_lift_bp = int(cspec["abbey_lift_bp"])
			ab["piety_bp"] = mini(BPS_SCALE, int(ab.get("piety_bp", 6200)) + abbey_lift_bp)
			ab["fresco_piety_bonus_bp"] = int(ab.get("fresco_piety_bonus_bp", 0)) + abbey_lift_bp
			ab["settlement_goodwill_bp"] = mini(BPS_SCALE, int(ab.get("settlement_goodwill_bp", 5500)) + 800)
			patron_names.append(String(ab.get("abbey_name", "Monastic Abbey")))
			abbey_coupled = true

	if int(cspec["dynasty_lift_bp"]) > 0 and p_dynasty != null:
		var hids := p_dynasty.list_house_ids()
		if patron_id != 0 and p_dynasty.houses.has(patron_id):
			target_house_id = patron_id
		elif not hids.is_empty():
			target_house_id = hids[0]
		if target_house_id != 0:
			var hs: Dictionary = p_dynasty.houses[target_house_id]
			dynasty_lift_bp = int(cspec["dynasty_lift_bp"])
			hs["prestige_bp"] = mini(BPS_SCALE, int(hs.get("prestige_bp", 6000)) + dynasty_lift_bp)
			hs["fresco_renown_bonus_bp"] = int(hs.get("fresco_renown_bonus_bp", 0)) + dynasty_lift_bp
			patron_names.append(String(hs.get("name", "Noble House")))
			dynasty_coupled = true
			for nid: int in p_dynasty.list_noble_ids():
				var nb: Dictionary = p_dynasty.nobles[nid]
				if int(nb.get("house_id", 0)) == target_house_id:
					nb["legitimacy_bp"] = mini(NobleDynastySim.MAX_LEGITIMACY_BP, int(nb.get("legitimacy_bp", 6800)) + 1000)
					break

	var patron_label := " / ".join(patron_names) if not patron_names.is_empty() else String(ws["settlement_name"])
	var seal_code := String(cyc["assay_seal_code"])

	# Mint all 3 Promoted `$i64` `ItemLedger` Masterpieces / Patents!
	var charter_item_id := 0
	var patent_item_id := 0
	var polyptych_item_id := 0
	var minted_ids: Array[int] = []
	if p_ledger != null and p_ledger.is_slot_active(player_slot):
		var meta_base := {
			"cycle_id_hex": RealmRng.to_hex64(cycle_id),
			"assay_seal_code": seal_code,
			"pigment_id": String(cyc["actual_pigment_id"]),
			"permanence_years": int(cyc["permanence_years"]),
			"grade_bp": int(cyc["grade_bp"]),
			"gold_leaf_24k_burnished": bool(cyc["gold_leaf_24k_burnished"]),
			"patron_label": patron_label,
		}
		var m_charter := _mint_fresco_ledger_heirloom(
			p_ledger, player_slot, st, String(ws["settlement_name"]),
			"guild_st_luke_master_charter",
			"Guild of St. Luke Master Charter [%s] — %s" % [seal_code, String(ws["settlement_name"])],
			"fresco_guild_st_luke_master_charter",
			meta_base, 360
		)
		if bool(m_charter.get("ok", false)):
			charter_item_id = int(m_charter["item_id"])
			minted_ids.append(charter_item_id)

		var m_patent := _mint_fresco_ledger_heirloom(
			p_ledger, player_slot, st, String(ws["settlement_name"]),
			"ultramarine_fresco_cycle_patent",
			"Ultramarine Fresco Cycle Patent [%s] — %s" % [seal_code, String(cyc["mural_title"])],
			"fresco_ultramarine_cycle_patent",
			meta_base, 540
		)
		if bool(m_patent.get("ok", false)):
			patent_item_id = int(m_patent["item_id"])
			minted_ids.append(patent_item_id)

		var m_poly := _mint_fresco_ledger_heirloom(
			p_ledger, player_slot, st, String(ws["settlement_name"]),
			"gold_leaf_24k_polyptych_altarpiece",
			"24K Gold-Leaf Polyptych Altarpiece [%s] — %s" % [seal_code, patron_label],
			"fresco_24k_gold_leaf_polyptych",
			meta_base, 980
		)
		if bool(m_poly.get("ok", false)):
			polyptych_item_id = int(m_poly["item_id"])
			minted_ids.append(polyptych_item_id)

		for mid: int in minted_ids:
			(st["minted_ledger_item_ids"] as Array).append(mid)

	var seq := next_unveil_seq
	next_unveil_seq += 1
	var uid := _alloc_id64(UNVEIL_ID_TAG, cycle_id ^ (player_slot * 88811 + seq * 23), RealmRng.STREAM_ECO_TRADE, seq)

	cyc["unveiled"] = true
	cyc["charter_item_id"] = charter_item_id
	cyc["patent_item_id"] = patent_item_id
	cyc["polyptych_item_id"] = polyptych_item_id
	ws["cycles_unveiled"] = int(ws["cycles_unveiled"]) + 1
	st["cycles_unveiled"] = int(st["cycles_unveiled"]) + 1
	st["guild_reputation"] = mini(100, int(st["guild_reputation"]) + 15)

	var urec := {
		"unveil_id": uid,
		"cycle_id": cycle_id,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"patron_kind": pkind,
		"patron_label": patron_label,
		"assay_seal_code": seal_code,
		"mural_title": String(cyc["mural_title"]),
		"cathedral_coupled": cathedral_coupled,
		"abbey_coupled": abbey_coupled,
		"dynasty_coupled": dynasty_coupled,
		"target_cathedral_id": target_cathedral_id,
		"target_abbey_id": target_abbey_id,
		"target_house_id": target_house_id,
		"cathedral_lift_bp": cathedral_lift_bp,
		"abbey_lift_bp": abbey_lift_bp,
		"dynasty_lift_bp": dynasty_lift_bp,
		"gross_payout_cp": gross_cp,
		"guild_tithe_cp": guild_tithe_cp,
		"net_payout_cp": net_cp,
		"charter_item_id": charter_item_id,
		"patent_item_id": patent_item_id,
		"polyptych_item_id": polyptych_item_id,
		"tick": current_tick,
	}
	unveilings[uid] = urec
	(st["owned_unveil_ids"] as Array).append(uid)
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 45

	var unveil_msg := "CHAPEL CYCLE UNVEILED (%s): Eternal 500yr Ultramarine & 24K Gold-Leaf Fresco '%s' [%s] dedicated for %s (+%d bp Cathedral, +%d bp Abbey, +%d bp Dynasty; net %d cp)!" % [
		String(ws["settlement_name"]), String(cyc["mural_title"]), seal_code, patron_label,
		cathedral_lift_bp, abbey_lift_bp, dynasty_lift_bp, net_cp
	]
	_push_fresco_notice(player_slot, "deed.Consecrate", int(ws["settlement_id"]), unveil_msg, 0.90, true)
	_push_fresco_notice(player_slot, "event.Crafted", int(ws["settlement_id"]), unveil_msg, 0.85, false)

	_log_command(player_slot, &"fresco_unveil_chapel_cycle", uid,
		"unveil %s seal=%s net=%d cp cath=+%d abb=+%d dyn=+%d" % [
			pkind, seal_code, net_cp, cathedral_lift_bp, abbey_lift_bp, dynasty_lift_bp
		])

	return {
		"ok": true,
		"unveil_id": uid,
		"cycle_id": cycle_id,
		"patron_kind": pkind,
		"patron_label": patron_label,
		"assay_seal_code": seal_code,
		"cathedral_coupled": cathedral_coupled,
		"abbey_coupled": abbey_coupled,
		"dynasty_coupled": dynasty_coupled,
		"cathedral_lift_bp": cathedral_lift_bp,
		"abbey_lift_bp": abbey_lift_bp,
		"dynasty_lift_bp": dynasty_lift_bp,
		"gross_payout_cp": gross_cp,
		"guild_tithe_cp": guild_tithe_cp,
		"net_payout_cp": net_cp,
		"charter_item_id": charter_item_id,
		"patent_item_id": patent_item_id,
		"polyptych_item_id": polyptych_item_id,
		"minted_item_ids": minted_ids,
		"unveiling": urec.duplicate(true),
	}


# ==============================================================================
# Internal TrialSim, ItemLedger & NoticeFeed Helpers
# ==============================================================================

func _prosecute_pigment_fraud(
	p_trial: TrialSim,
	accused_slot: int,
	jurisdiction: String,
	fine_cp: int,
	evidence_note: String
) -> Dictionary:
	if p_trial == null or not is_valid_slot(accused_slot):
		return {"ok": false, "verdict": "unattached", "bounty_cp": 0}
	p_trial.ensure_slot(accused_slot, 1800, 0)
	var rec_r := p_trial.record_crime(accused_slot, {
		"deed_kind": "Lie",
		"subtype": "pigment_substitution_fraud",
		"faction_id": jurisdiction,
		"hops": 0,
		"confidence": 252,
		"bounty_delta": fine_cp,
		"fine_cp": fine_cp,
		"witness_ids": [811, 812],
		"tick": current_tick,
		"traced": true,
	})
	if not bool(rec_r.get("ok", false)):
		return {"ok": false, "error": String(rec_r.get("error", "record_crime_failed")), "verdict": "error", "bounty_cp": 0}

	var judge := {
		"judge_id": 8801,
		"name": "Consul of the Guild of St. Luke",
		"culture_id": "hearthfolk",
		"honest": 92,
		"cruel": 10,
		"greedy": -25,
		"lawful": 95,
	}
	var witnesses := [
		{"witness_id": 811, "name": "Master Pigment Assayer", "hops": 0, "confidence": 252, "distortion": 0, "credibility": 1.40},
		{"witness_id": 812, "name": "Chapel Patron Steward", "hops": 0, "confidence": 246, "distortion": 4, "credibility": 1.35},
	]
	var evidence := [
		{"item_id": "st_luke_hot_iron_%d" % current_tick, "label": evidence_note, "weight": 28.0},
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


func _mint_fresco_ledger_heirloom(
	ledger: ItemLedger,
	player_slot: int,
	st: Dictionary,
	settlement_name: String,
	loot_id: String,
	display_name: String,
	promo_reason: String,
	fresco_meta: Dictionary,
	value_cp: int
) -> Dictionary:
	var lst := ledger.slot_state(player_slot)
	if lst.is_empty():
		return {"ok": false, "error": "ledger_slot_inactive"}
	var iid: int = ledger._alloc_item_id(player_slot)
	var row := {
		"doc": display_name,
		"tags": ["buon_fresco", "guild_of_st_luke", "ultramarine_lapis", "gold_leaf_24k"],
		"uses": ["ecclesiastical_patronage", "dynastic_prestige", "guild_charter"],
		"value": float(value_cp),
	}
	var item_obj := ItemModel.create_loot_unique(iid, loot_id, row, {
		"world_seed": world_seed,
		"maker_id": int(st["person_id"]),
		"maker_name": String(st["name"]),
		"origin_settlement": settlement_name,
		"origin_biome": "temperate_meadow",
		"year": current_year,
		"tick": current_tick,
		"owner_of_record": int(st["person_id"]),
		"holder_id": int(st["person_id"]),
		"looter_name": String(st["name"]),
		"found_place": settlement_name,
		"display_name": display_name,
		"weight_kg": 1.2 if loot_id == "gold_leaf_24k_polyptych_altarpiece" else 0.35,
		"volume_l": 2.4 if loot_id == "gold_leaf_24k_polyptych_altarpiece" else 0.40,
	})
	item_obj.craft_profile["fresco_meta"] = fresco_meta.duplicate(true)
	item_obj.promote(
		promo_reason,
		current_tick,
		current_year,
		int(st["person_id"]),
		String(st["name"]),
		settlement_name
	)
	(lst["items"] as Dictionary)[iid] = item_obj
	var pids: Array = lst["promoted_item_ids"]
	if not (iid in pids):
		pids.append(iid)
	return {"ok": true, "item_id": iid, "promoted": item_obj.promoted}


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_fresco_notice(player_slot: int, kind: String, settlement_id: int, text: String, importance: float, immediate_toast: bool) -> Dictionary:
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
		"next_lime_seq": next_lime_seq,
		"next_pigment_seq": next_pigment_seq,
		"next_cycle_seq": next_cycle_seq,
		"next_assay_seq": next_assay_seq,
		"next_unveil_seq": next_unveil_seq,
		"next_fraud_seq": next_fraud_seq,
		"next_event_seq": next_event_seq,
		"guild_st_luke_treasury_cp": guild_st_luke_treasury_cp,
		"patron_restitution_escrow_cp": patron_restitution_escrow_cp,
		"vendor_materials_sink_cp": vendor_materials_sink_cp,
		"total_patron_payouts_cp": total_patron_payouts_cp,
		"workshop_order": workshop_order.duplicate(),
		"workshops": _export_hex_table(workshops),
		"slots": sl_out,
		"lime_batches": _export_hex_table(lime_batches),
		"pigment_batches": _export_hex_table(pigment_batches),
		"fresco_cycles": _export_hex_table(fresco_cycles),
		"assays": _export_hex_table(assays),
		"unveilings": _export_hex_table(unveilings),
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
	var lm_imp := _import_hex_table(snap.get("lime_batches", {}), "lime_batch_id", "lime_batches")
	if not bool(lm_imp["ok"]):
		return lm_imp
	var pg_imp := _import_hex_table(snap.get("pigment_batches", {}), "pigment_batch_id", "pigment_batches")
	if not bool(pg_imp["ok"]):
		return pg_imp
	var cy_imp := _import_hex_table(snap.get("fresco_cycles", {}), "cycle_id", "fresco_cycles")
	if not bool(cy_imp["ok"]):
		return cy_imp
	var as_imp := _import_hex_table(snap.get("assays", {}), "assay_id", "assays")
	if not bool(as_imp["ok"]):
		return as_imp
	var uv_imp := _import_hex_table(snap.get("unveilings", {}), "unveil_id", "unveilings")
	if not bool(uv_imp["ok"]):
		return uv_imp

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
	next_lime_seq = int(snap.get("next_lime_seq", 1))
	next_pigment_seq = int(snap.get("next_pigment_seq", 1))
	next_cycle_seq = int(snap.get("next_cycle_seq", 1))
	next_assay_seq = int(snap.get("next_assay_seq", 1))
	next_unveil_seq = int(snap.get("next_unveil_seq", 1))
	next_fraud_seq = int(snap.get("next_fraud_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	guild_st_luke_treasury_cp = int(snap.get("guild_st_luke_treasury_cp", 0))
	patron_restitution_escrow_cp = int(snap.get("patron_restitution_escrow_cp", 0))
	vendor_materials_sink_cp = int(snap.get("vendor_materials_sink_cp", 0))
	total_patron_payouts_cp = int(snap.get("total_patron_payouts_cp", 0))

	workshops = ws_imp["table"]
	workshop_order.clear()
	for wid_v in (snap.get("workshop_order", []) as Array):
		workshop_order.append(int(wid_v))
	slots = new_slots
	lime_batches = lm_imp["table"]
	pigment_batches = pg_imp["table"]
	fresco_cycles = cy_imp["table"]
	assays = as_imp["table"]
	unveilings = uv_imp["table"]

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


## Packs BuonFrescoSim (+ optional ItemLedger) into canonical SaveGame Format-3 `.rlmsav`:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (per-slot painter ledgers + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "buon_fresco_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("buon_fresco_pigments_v1"),
		"game_build": "realmgdx-buon-fresco-1",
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
			"format": "realm-buon-fresco-slot/1",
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

	var sim := BuonFrescoSim.new()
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
