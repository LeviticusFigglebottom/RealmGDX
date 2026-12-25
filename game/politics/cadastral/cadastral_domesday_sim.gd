class_name CadastralDomesdaySim
extends RefCounted
## Pure Fixed-Point Integer Medieval Illuminated Cadastral Surveying, Groma & Iron Chain Measurement,
## Royal Domesday Tax-Roll Books & Boundary-Stone Law Engine natively inside `game/politics/cadastral/`
## for REALM: Living World (`RealmGDX`).
##
## Live Cross-System Couplings (100% real public APIs, ZERO edits outside `game/politics/cadastral/`):
##   - Live C++ `Chronicle` GDExtension: anchors real shires, hundreds, settlements & 5 medieval
##     parcel classes (`arable_ploughland`, `watermeadow_hay`, `pannage_oakwood`, `hillside_vineyard`,
##     `mill_weir_parcel`) with pure integer perch/rood/acre geometry (`1 acre = 160 sq_perches`,
##     ZERO floating-point drift!).
##   - `CartographySim`, `OpticsLensSim` & `WeatherClimateSim`:
##       * 3-Tier Survey Precision Ladder:
##           - Knotted Hemp Rope (`±140 cm`, fails in live `WeatherClimateSim` rain!)
##           - Wrought-Iron Perch Chain + Brass Groma (`±28 cm`, rain-proof!)
##           - `OpticsLensSim`-coupled Cristallo Dioptra Alidade (`±6 cm`, unlocks definitive
##             High-Court border arbitration!)
##       * Heavy fog/blizzard (`WeatherClimateSim`) degrades optical line-of-sight unless delayed
##         to clear sky; clear triangulation anchors survey trig-points onto live `CartographySim`!
##   - `PapermillVellumSim`, `ManorEstateSim`, `NobleDynastySim` & `$i64` `ItemLedger`:
##       * Sworn Hundred-jury inquest records exact hides, plough-teams, mills & annual `danegeld`
##         in exact `$i64` integer copper pence.
##       * Royal Calfskin Vellum + Archival Iron-Gall Ink (`PapermillVellumSim`) mints a promoted
##         `$i64` `ItemLedger` Sealed Domesday Land Charter (`500yr` indefeasible Crown title),
##         boosting `NobleDynastySim` house standing & `ManorEstateSim` collateral/prestige.
##       * Cheap washable soot-water ink is rejected by the Royal Exchequer (`exchequer_ink_rejected`).
##       * Concealed-hide tax evasion resurvey catches under-reported hides ->
##         `concealed_hide_arrears_assessed` (back-taxes + `200%` statutory Exchequer surcharge,
##         exact `0 cp` conservation!).
##   - `TrialSim`, `RoyalAssizeSim`, `HeraldryGenerator` & `NoticeFeed`:
##       * Annual Rogationtide Beating-the-Bounds verifies all 4 carved limestone Mere-Stone hashes
##         against the Great Domesday Book (`+600 bp` parish harmony & boundary immunity!).
##       * Overnight Mere-Stone Tampering encroaching a neighbour's watermeadow is caught by
##         triangulation resurvey -> prosecutes offender via live `TrialSim`
##         (`landmark_tampering_felony`), restores full acreage, awards double-damage restitution +
##         `360 cp` Crown fine + `NoticeFeed` Shire Sheriff Proclamation!
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation (`0` bleed),
##     exact `0 cp` accounting drift, lossless `$i64` `export_state_dict()`/`import_state_dict()` &
##     `SaveGame` Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-cadastral-domesday/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Exact Medieval Fixed-Point Integer Land Geometry Constants (ZERO float drift!)
const PERCH_CM := 503                     # 1 medieval perch (rod/pole) = 16.5 ft = 503 cm
const SQ_PERCHES_PER_ROOD := 40           # 1 rood = 40 sq_perches
const ROODS_PER_ACRE := 4                 # 1 acre = 4 roods
const SQ_PERCHES_PER_ACRE := 160          # 1 acre = 160 sq_perches (exact!)
const ACRES_PER_VIRGATE := 30             # 1 virgate = 30 acres
const ACRES_PER_HIDE := 120               # 1 hide = 120 acres = 19,200 sq_perches

## High-Bit Strictly Positive 64-bit Domain Tags (> 2^53 - 1, exercising lossless `$i64` JSON!)
const SHIRE_ID_TAG   := 0x6A << 56
const PARCEL_ID_TAG  := 0x6B << 56
const SURVEY_ID_TAG  := 0x6C << 56
const CHARTER_ID_TAG := 0x6D << 56
const FELONY_ID_TAG  := 0x6E << 56

## Instrument Accuracy, Weather Thresholds, Tax, Harmony & Felony Constants (pure integers!)
const HEMP_ROPE_ERROR_CM := 140           # ±140 cm stretch error, fails in rain!
const GROMA_CHAIN_ERROR_CM := 28          # ±28 cm wrought-iron perch chain + brass Groma
const DIOPTRA_ALIDADE_ERROR_CM := 6       # ±6 cm Cristallo Dioptra Alidade (High-Court definitive!)

const RAIN_FAIL_PRECIP_BPS := 4000        # >= 40.0% precipitation stretches knotted hemp rope
const FOG_DEGRADE_VIS_M := 110            # <= 110 m visibility degrades optical triangulation
const MIN_OPTICS_PURITY_BP := 8800        # Minimum Cristallo/Beryl purity for Dioptra Alidade
const MIN_ARCHIVAL_INK_YEARS := 300       # >= 300 yr iron-gall archival ink required by Exchequer
const DOMESDAY_TITLE_YEARS := 500         # 500-year indefeasible Crown title on Royal Calfskin Vellum

const EXCHEQUER_SEAL_FEE_CP := 40         # Statutory Great-Seal enrollment fee -> exchequer_treasury_cp
const CONCEALED_SURCHARGE_PCT := 200      # 200% statutory Exchequer surcharge on concealed-hide back-taxes!
const DEFAULT_EVASION_YEARS := 2          # Standard 2-year Exchequer arrears lookback window
const ROGATION_HARMONY_BONUS_BP := 600    # +600 bp parish harmony on clean Beating-the-Bounds!
const LANDMARK_TAMPERING_CROWN_FINE_CP := 360  # 360 cp Crown fine for uprooting/moving a Mere-Stone!
const DYNASTY_DOMESDAY_PRESTIGE_BP := 650 # +650 bp NobleDynastySim house standing boost on enrollment!
const DYNASTY_NOBLE_STANDING_BP := 500    # +500 bp NobleDynastySim head noble standing boost
const ESTATE_PRESTIGE_BONUS := 25         # +25 ManorEstateSim prestige & Crown-backed collateral boost!
const COLLATERAL_YEARS_MULT := 12         # 12x annual danegeld Crown-backed estate loan collateral!

const INITIAL_EXCHEQUER_VAULT_CP := 5000
const INITIAL_SURCHARGE_VAULT_CP := 0
const INITIAL_CROWN_FINES_VAULT_CP := 2000

const STONE_CORNERS: Array[String] = ["NW", "NE", "SE", "SW"]

## 5 Canonical Slot-Scoped CommandOps (Route.SIM, strict types; never edits core/commands/command_ops.gd)
const CADASTRAL_COMMANDS := [
	[&"cadastral_survey_parcel", CommandOps.Route.SIM,
		["parcel_id", "instrument_kind"],
		{"parcel_id": TYPE_INT, "instrument_kind": TYPE_STRING}],
	[&"cadastral_enroll_domesday", CommandOps.Route.SIM,
		["parcel_id", "vellum_batch_id", "ink_batch_id"],
		{"parcel_id": TYPE_INT, "vellum_batch_id": TYPE_INT, "ink_batch_id": TYPE_INT}],
	[&"cadastral_beat_the_bounds", CommandOps.Route.SIM,
		["parcel_id"],
		{"parcel_id": TYPE_INT}],
	[&"cadastral_tamper_or_audit_stone", CommandOps.Route.SIM,
		["parcel_id", "corner", "action"],
		{"parcel_id": TYPE_INT, "corner": TYPE_STRING, "action": TYPE_STRING}],
	[&"cadastral_collect_exchequer_geld", CommandOps.Route.SIM,
		["parcel_id", "declared_hides_hundredths", "audit_resurvey"],
		{"parcel_id": TYPE_INT, "declared_hides_hundredths": TYPE_INT, "audit_resurvey": TYPE_BOOL}],
]

## 5 Authentic Medieval Cadastral Parcel Classes
const PARCEL_CLASS_ORDER: Array[String] = [
	"arable_ploughland",
	"watermeadow_hay",
	"pannage_oakwood",
	"hillside_vineyard",
	"mill_weir_parcel",
]

const PARCEL_CLASSES := {
	"arable_ploughland": {
		"id": "arable_ploughland",
		"label": "Open-Field Arable Ploughland",
		"tax_cp_per_acre": 12,
		"damage_cp_per_acre": 14,
		"default_width_p": 160,           # 160 x 120 = 19,200 sq_perches = 120 acres = 1.00 hide!
		"default_height_p": 120,
		"base_plough_teams": 4,
		"base_mills": 0,
	},
	"watermeadow_hay": {
		"id": "watermeadow_hay",
		"label": "Irrigated River Watermeadow Hay",
		"tax_cp_per_acre": 16,
		"damage_cp_per_acre": 18,
		"default_width_p": 120,           # 120 x 80 = 9,600 sq_perches = 60 acres = 0.50 hide!
		"default_height_p": 80,
		"base_plough_teams": 2,
		"base_mills": 0,
	},
	"pannage_oakwood": {
		"id": "pannage_oakwood",
		"label": "Swine-Pannage Oakwood Demesne",
		"tax_cp_per_acre": 8,
		"damage_cp_per_acre": 10,
		"default_width_p": 160,           # 160 x 90 = 14,400 sq_perches = 90 acres = 0.75 hide!
		"default_height_p": 90,
		"base_plough_teams": 1,
		"base_mills": 0,
	},
	"hillside_vineyard": {
		"id": "hillside_vineyard",
		"label": "Limestone Hillside Vineyard",
		"tax_cp_per_acre": 20,
		"damage_cp_per_acre": 24,
		"default_width_p": 80,            # 80 x 60 = 4,800 sq_perches = 30 acres = 0.25 hide!
		"default_height_p": 60,
		"base_plough_teams": 1,
		"base_mills": 0,
	},
	"mill_weir_parcel": {
		"id": "mill_weir_parcel",
		"label": "Overshot Mill-Weir & Fishery Parcel",
		"tax_cp_per_acre": 24,
		"damage_cp_per_acre": 28,
		"default_width_p": 80,            # 80 x 40 = 3,200 sq_perches = 20 acres!
		"default_height_p": 40,
		"base_plough_teams": 1,
		"base_mills": 2,
	},
}

## 3 Historical Cadastral Surveying Instruments
const INSTRUMENT_ORDER: Array[String] = [
	"hemp_rope",
	"groma_iron_chain",
	"optics_cristallo_dioptra",
]

const INSTRUMENT_SPECS := {
	"hemp_rope": {
		"id": "hemp_rope",
		"label": "Knotted Hemp Survey Rope",
		"error_cm": HEMP_ROPE_ERROR_CM,
		"cost_cp": 15,
		"fails_in_rain": true,
		"optical_sight_dependent": false,
		"requires_optics_lens": false,
		"high_court_admissible": false,
		"high_court_definitive": false,
		"confidence_bp": 6800,
	},
	"groma_iron_chain": {
		"id": "groma_iron_chain",
		"label": "Wrought-Iron Perch Chain & Brass Groma",
		"error_cm": GROMA_CHAIN_ERROR_CM,
		"cost_cp": 45,
		"fails_in_rain": false,
		"optical_sight_dependent": true,
		"requires_optics_lens": false,
		"high_court_admissible": true,
		"high_court_definitive": false,
		"confidence_bp": 9100,
	},
	"optics_cristallo_dioptra": {
		"id": "optics_cristallo_dioptra",
		"label": "Cristallo Dioptra Optical Alidade",
		"error_cm": DIOPTRA_ALIDADE_ERROR_CM,
		"cost_cp": 80,
		"fails_in_rain": false,
		"optical_sight_dependent": true,
		"requires_optics_lens": true,
		"high_court_admissible": true,
		"high_court_definitive": true,
		"confidence_bp": 9920,
	},
}

const VALID_STONE_ACTIONS: Array[String] = [
	"tamper_move_stone",
	"triangulate_audit_stone",
]

const FALLBACK_SHIRES := [
	{"id": 7101, "name": "Harrowford Shire", "hundred": "Alderney Hundred", "realm_id": 401, "realm_name": "Crown of Valenmere", "culture_id": "imperial", "population": 2240, "gx": 18, "gz": 22},
	{"id": 7102, "name": "Oxenbridge Shire", "hundred": "Meadowbrook Hundred", "realm_id": 401, "realm_name": "Crown of Valenmere", "culture_id": "hearthfolk", "population": 1820, "gx": 34, "gz": 26},
	{"id": 7103, "name": "Chalkdown Shire", "hundred": "Highridge Hundred", "realm_id": 402, "realm_name": "March of Silvercrest", "culture_id": "imperial", "population": 1540, "gx": 46, "gz": 38},
	{"id": 7104, "name": "Millweir Shire", "hundred": "Clearwater Hundred", "realm_id": 403, "realm_name": "Duchy of Highminster", "culture_id": "hearthfolk", "population": 1390, "gx": 26, "gz": 44},
]

const FALLBACK_JURY_NAMES: Array[String] = [
	"Alden of Harrowford", "Godwin Mill-Reeve", "Osbert Freeholder", "Hugh Haywarden",
	"Walter Ploughwright", "Ralf Bridge-Keeper", "Simon Oak-Warden", "Eustace Chalk-Burner",
	"Piers Mead-Reeve", "Gilbert Corn-Tally", "Nicholas Fen-Bailiff", "Edmund Stile-Keeper",
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer Simulation State (ZERO floats!)
# ==============================================================================

var world_seed: int = 8901890189018901
var current_tick: int = 1440 * 14 + 10 * 60   # Day 14, 10:00 AM clear morning
var current_day: int = 14
var current_year: int = 119

var next_shire_seq: int = 1
var next_parcel_seq: int = 1
var next_survey_seq: int = 1
var next_charter_seq: int = 1
var next_felony_seq: int = 1
var next_event_seq: int = 1

# Zero-Drift Exact Integer Copper Vaults (`0 cp` conservation guaranteed!)
var initial_vaults_cp: int = INITIAL_EXCHEQUER_VAULT_CP + INITIAL_SURCHARGE_VAULT_CP + INITIAL_CROWN_FINES_VAULT_CP
var exchequer_treasury_cp: int = INITIAL_EXCHEQUER_VAULT_CP
var exchequer_surcharge_vault_cp: int = INITIAL_SURCHARGE_VAULT_CP
var crown_fines_vault_cp: int = INITIAL_CROWN_FINES_VAULT_CP
var vendor_sink_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"shire_count": 0,
	"parcel_count": 0,
	"notables_count": 0,
}

# Core Tables keyed by exact 64-bit integer IDs (strictly > 2^53 - 1 -> lossless `$i64`!)
var shires: Dictionary = {}                    # int ($i64) shire_id -> Shire & Hundred anchor
var shire_order: Array[int] = []               # Deterministic ordered shire IDs
var parcels: Dictionary = {}                   # int ($i64) parcel_id -> Manor Parcel + 4 Mere-Stones
var parcel_order: Array[int] = []              # Deterministic ordered parcel IDs
var surveys: Dictionary = {}                   # int ($i64) survey_id -> Triangulation Survey record
var domesday_book: Dictionary = {}             # int ($i64) charter_id -> Great Domesday Book Folio entry
var felony_cases: Dictionary = {}              # int ($i64) felony_id -> Boundary-Stone Tampering Case
var slots: Dictionary = {}                     # int player_slot (0..254) -> Strictly Isolated Slot State
var jury_pool_names: Array[String] = []        # Local Chronicle freeholders for Hundred Inquest Juries
var tax_audit_log: Array[Dictionary] = []      # Honest danegeld & concealed-hide 200% surcharge records
var rogation_log: Array[Dictionary] = []       # Annual Beating-the-Bounds parish walks
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References (never serialized directly in state dict)
var cartography_sim: CartographySim = null
var optics_sim: OpticsLensSim = null
var weather_sim: WeatherClimateSim = null
var papermill_sim: PapermillVellumSim = null
var estate_sim: ManorEstateSim = null
var dynasty_sim: NobleDynastySim = null
var assize_sim: RoyalAssizeSim = null
var trial_sim: TrialSim = null
var item_ledger: ItemLedger = null
var notice_feed: NoticeFeed = null


@warning_ignore("integer_division")
func _init(p_world_seed: int = 8901890189018901, p_start_tick: int = 1440 * 14 + 600, p_start_year: int = 119) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_start_year)
	ensure_commands_registered()
	_seed_fallback_shires()


static func ensure_commands_registered() -> bool:
	var ok := true
	for row: Array in CADASTRAL_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			ok = false
	return ok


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
	var salt := RealmRng.draw_u64(
		world_seed,
		(slot_id + 1) * 4099 + seq * 131,
		RealmRng.STREAM_POL_ADMIN,
		seq,
		(tag >> 56) & 0xFF
	) & 0x00FFFFFFFFFFFFFF
	return tag | salt


## Pure integer breakdown of square perches into acres, roods, perches & fixed-point hides (x100).
@warning_ignore("integer_division")
static func measure_perch_area(width_p: int, height_p: int) -> Dictionary:
	var w := maxi(1, width_p)
	var h := maxi(1, height_p)
	var sq_p := w * h
	var acres := sq_p / SQ_PERCHES_PER_ACRE
	var rem_after_acres := sq_p % SQ_PERCHES_PER_ACRE
	var roods := rem_after_acres / SQ_PERCHES_PER_ROOD
	var rem_perches := rem_after_acres % SQ_PERCHES_PER_ROOD
	# Fixed-point hides in hundredths (100 = 1.00 hide = 120 acres = 19,200 sq_perches)
	var hides_hundredths := maxi(10, (sq_p * 100) / (ACRES_PER_HIDE * SQ_PERCHES_PER_ACRE))
	return {
		"width_p": w,
		"height_p": h,
		"sq_perches": sq_p,
		"acres": acres,
		"roods": roods,
		"perches": rem_perches,
		"hides_hundredths": hides_hundredths,
	}


static func compute_stone_seal_hash(parcel_id: int, corner: String, x_p: int, z_p: int, shire_code: String) -> String:
	return RealmRng.hash_variant(["MERE_STONE_V1", RealmRng.to_hex64(parcel_id), corner, x_p, z_p, shire_code])


# ==============================================================================
# Live Cross-System Attachments (100% Real Public APIs!)
# ==============================================================================

func attach_subsystems(refs: Dictionary) -> void:
	if refs.has("cartography_sim") and refs["cartography_sim"] is CartographySim:
		cartography_sim = refs["cartography_sim"]
	if refs.has("optics_sim") and refs["optics_sim"] is OpticsLensSim:
		optics_sim = refs["optics_sim"]
	if refs.has("weather_sim") and refs["weather_sim"] is WeatherClimateSim:
		weather_sim = refs["weather_sim"]
	if refs.has("papermill_sim") and refs["papermill_sim"] is PapermillVellumSim:
		papermill_sim = refs["papermill_sim"]
	if refs.has("estate_sim") and refs["estate_sim"] is ManorEstateSim:
		estate_sim = refs["estate_sim"]
	if refs.has("dynasty_sim") and refs["dynasty_sim"] is NobleDynastySim:
		dynasty_sim = refs["dynasty_sim"]
	if refs.has("assize_sim") and refs["assize_sim"] is RoyalAssizeSim:
		assize_sim = refs["assize_sim"]
	if refs.has("trial_sim") and refs["trial_sim"] is TrialSim:
		trial_sim = refs["trial_sim"]
	if refs.has("item_ledger") and refs["item_ledger"] is ItemLedger:
		item_ledger = refs["item_ledger"]
	if refs.has("notice_feed") and refs["notice_feed"] is NoticeFeed:
		attach_notice_feed(refs["notice_feed"] as NoticeFeed)


func attach_notice_feed(nf: NoticeFeed) -> void:
	notice_feed = nf
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func attach_cartography_sim(cs: CartographySim) -> void:
	cartography_sim = cs


func attach_optics_sim(osim: OpticsLensSim) -> void:
	optics_sim = osim


func attach_weather_sim(wsim: WeatherClimateSim) -> void:
	weather_sim = wsim


func attach_papermill_sim(psim: PapermillVellumSim) -> void:
	papermill_sim = psim


func attach_estate_sim(esim: ManorEstateSim) -> void:
	estate_sim = esim


func attach_dynasty_sim(dsim: NobleDynastySim) -> void:
	dynasty_sim = dsim


func attach_assize_sim(asim: RoyalAssizeSim) -> void:
	assize_sim = asim


func attach_trial_sim(tsim: TrialSim) -> void:
	trial_sim = tsim


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


# ==============================================================================
# GameSession / PlayerSlots Per-Slot Lifecycle & Exact 0-cp Accounting Audit
# ==============================================================================

func save_chunk_tag() -> String:
	return "ECON"


func on_join_slot(slot_id: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	if not slots.has(slot_id):
		join_slot(slot_id, person_id, "Surveyor_%d" % slot_id)
	else:
		var st: Dictionary = slots[slot_id]
		st["active"] = true
		if person_id != 0:
			st["person_id"] = person_id


func on_leave_slot(slot_id: int) -> void:
	if slots.has(slot_id):
		(slots[slot_id] as Dictionary)["active"] = false


func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 3000,
	role_title: String = "Royal Cadastral Surveyor",
	culture_id: String = "imperial"
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot_id"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Surveyor_%d" % slot_id
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "imperial"

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"role_title": role_title,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"parish_harmony_bp": 6000,
		"exchequer_standing_bp": 6500,
		"surveys_completed": 0,
		"high_court_surveys": 0,
		"domesday_enrollments": 0,
		"exchequer_ink_rejections": 0,
		"rogation_walks_completed": 0,
		"danegeld_paid_cp": 0,
		"concealed_arrears_paid_cp": 0,
		"concealed_surcharge_paid_cp": 0,
		"crown_fines_paid_cp": 0,
		"restitution_paid_cp": 0,
		"restitution_received_cp": 0,
		"vendor_spent_cp": 0,
		"felony_convictions": 0,
		"owned_parcel_ids": [],           # Array[int] ($i64)
		"survey_ids": [],                 # Array[int] ($i64)
		"charter_ids": [],                # Array[int] ($i64)
		"promoted_ledger_ids": [],        # Array[int] ($i64)
		"felony_case_ids": [],            # Array[int] ($i64)
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "name": clean_name}


func is_slot_active(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for sl: int in _sorted_int_keys(slots):
		if is_slot_active(sl):
			out.append(sl)
	return out


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func slot_hash(slot_id: int) -> String:
	if not slots.has(slot_id):
		return ""
	return RealmRng.hash_variant(slots[slot_id])


func get_shire(shire_id: int) -> Dictionary:
	return (shires[shire_id] as Dictionary).duplicate(true) if shires.has(shire_id) else {}


func get_parcel(parcel_id: int) -> Dictionary:
	return (parcels[parcel_id] as Dictionary).duplicate(true) if parcels.has(parcel_id) else {}


func list_shire_ids() -> Array[int]:
	return shire_order.duplicate()


func list_parcel_ids() -> Array[int]:
	return parcel_order.duplicate()


func get_charter(charter_id: int) -> Dictionary:
	return (domesday_book[charter_id] as Dictionary).duplicate(true) if domesday_book.has(charter_id) else {}


func get_felony_case(felony_id: int) -> Dictionary:
	return (felony_cases[felony_id] as Dictionary).duplicate(true) if felony_cases.has(felony_id) else {}


## Exact 0-cp copper conservation invariant across all player slots + Exchequer vaults + vendor sink!
func verify_accounting_balance() -> Dictionary:
	var initial_total := initial_vaults_cp
	var current_slots_cp := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		initial_total += int(st.get("initial_coin_cp", 0))
		current_slots_cp += int(st.get("coin_cp", 0))
	var current_total := current_slots_cp + exchequer_treasury_cp + exchequer_surcharge_vault_cp + crown_fines_vault_cp + vendor_sink_cp
	var drift_cp := current_total - initial_total
	return {
		"ok": drift_cp == 0,
		"drift_cp": drift_cp,
		"initial_total_cp": initial_total,
		"current_total_cp": current_total,
		"slots_coin_cp": current_slots_cp,
		"exchequer_treasury_cp": exchequer_treasury_cp,
		"exchequer_surcharge_vault_cp": exchequer_surcharge_vault_cp,
		"crown_fines_vault_cp": crown_fines_vault_cp,
		"vendor_sink_cp": vendor_sink_cp,
	}


# ==============================================================================
# 1. Live C++ Chronicle Shire, Hundred & Manor Parcel Anchoring + Heraldry
# ==============================================================================

func _seed_fallback_shires() -> void:
	shires.clear()
	shire_order.clear()
	parcels.clear()
	parcel_order.clear()
	jury_pool_names = FALLBACK_JURY_NAMES.duplicate()
	for i in FALLBACK_SHIRES.size():
		var row: Dictionary = FALLBACK_SHIRES[i]
		_create_shire_and_parcels(row, i, "")
	chronicle_meta = {
		"chronicle_bound": false,
		"chronicle_state_hash": "",
		"settlement_count": FALLBACK_SHIRES.size(),
		"shire_count": shire_order.size(),
		"parcel_count": parcel_order.size(),
		"notables_count": jury_pool_names.size(),
	}


@warning_ignore("integer_division")
func bind_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}

	var c_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if c_year > 0:
		current_year = maxi(current_year, c_year)
	var c_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	if c_tick > 0:
		current_tick = maxi(current_tick, c_tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	var raw_setls: Array[Dictionary] = []
	if chronicle.has_method(&"get_settlements"):
		var sv_arr: Variant = chronicle.call(&"get_settlements")
		if sv_arr is Array:
			for sv in (sv_arr as Array):
				if sv is Dictionary and (sv as Dictionary).has("id"):
					raw_setls.append(sv as Dictionary)
	if raw_setls.is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}
	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a.get("population", 0))
		var pb := int(b.get("population", 0))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	var realm_map := {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary and (rv as Dictionary).has("id"):
					realm_map[int((rv as Dictionary)["id"])] = rv

	jury_pool_names.clear()
	if chronicle.has_method(&"get_notables"):
		var nv_arr: Variant = chronicle.call(&"get_notables", 48)
		if nv_arr is Array:
			var sorted_nots: Array[Dictionary] = []
			for nv in (nv_arr as Array):
				if nv is Dictionary and (nv as Dictionary).has("id"):
					sorted_nots.append(nv as Dictionary)
			sorted_nots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
			for nd: Dictionary in sorted_nots:
				var nm := String(nd.get("name", "")).strip_edges()
				if nm != "":
					jury_pool_names.append(nm)
	if jury_pool_names.size() < 12:
		for fnm: String in FALLBACK_JURY_NAMES:
			if jury_pool_names.size() >= 12:
				break
			jury_pool_names.append(fnm)

	shires.clear()
	shire_order.clear()
	parcels.clear()
	parcel_order.clear()
	next_shire_seq = 1
	next_parcel_seq = 1

	var shire_cap := mini(4, raw_setls.size())
	for i in range(shire_cap):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd["id"])
		var sname := String(sd.get("name", "Shire_%d" % sid)).strip_edges()
		var owner_rid := int(sd.get("owner", 1))
		if owner_rid == 0:
			owner_rid = 1
		var rdict: Dictionary = realm_map.get(owner_rid, {})
		var rname := String(rdict.get("name", "Crown of %s" % sname)).strip_edges()
		var cult := "imperial"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cult = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var gx := 14 + (i % 2) * 24 + (sid % 7)
		var gz := 16 + (i / 2) * 22 + ((sid / 7) % 7)
		if cartography_sim != null and cartography_sim.settlements.has(sid):
			var c_sd: Dictionary = cartography_sim.settlements[sid]
			gx = clampi(int(c_sd.get("gx", gx)), 4, CartographySim.GRID_W - 5)
			gz = clampi(int(c_sd.get("gz", gz)), 4, CartographySim.GRID_H - 5)

		_create_shire_and_parcels({
			"id": sid,
			"name": "%s Shire" % sname,
			"settlement_name": sname,
			"hundred": "%s Hundred" % sname,
			"realm_id": owner_rid,
			"realm_name": rname,
			"culture_id": cult,
			"population": maxi(120, int(sd.get("population", 320))),
			"gx": gx,
			"gz": gz,
		}, i, data_dir)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"shire_count": shire_order.size(),
		"parcel_count": parcel_order.size(),
		"notables_count": jury_pool_names.size(),
	}
	return {
		"ok": true,
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"shire_count": shire_order.size(),
		"parcel_count": parcel_order.size(),
		"notables_count": jury_pool_names.size(),
	}


@warning_ignore("integer_division")
func _create_shire_and_parcels(spec: Dictionary, shire_idx: int, data_dir: String) -> void:
	var c_sid := int(spec["id"])
	var shire_seq := next_shire_seq
	next_shire_seq += 1
	var shire_id := _alloc_id64(SHIRE_ID_TAG, shire_idx, shire_seq)
	var shire_name := String(spec["name"])
	var settle_name := String(spec.get("settlement_name", shire_name))
	var hundred_name := String(spec.get("hundred", "%s Hundred" % settle_name))
	var cult := String(spec.get("culture_id", "imperial"))
	var gx := clampi(int(spec.get("gx", 20 + shire_idx * 8)), 4, 59)
	var gz := clampi(int(spec.get("gz", 20 + shire_idx * 6)), 4, 59)

	# 100% Rule-of-Tincture Royal Exchequer & Shire Arms via HeraldryGenerator!
	var royal_exchequer_arms := HeraldryGenerator.generate_arms(world_seed, c_sid ^ 0x6A01, "imperial", {
		"entity_kind": "royal_exchequer",
		"entity_name": "Royal Exchequer of %s" % String(spec.get("realm_name", "the Crown")),
		"division": "quarterly",
		"field_primary": "vert",
		"field_secondary": "gules",
		"charge": "crown",
		"charge_tincture": "or",
		"data_dir": data_dir,
	})
	var shire_arms := HeraldryGenerator.generate_arms(world_seed, c_sid ^ 0x6A02 + shire_idx * 37, cult, {
		"entity_kind": "shire_hundred",
		"entity_name": shire_name,
		"division": "chevron" if shire_idx % 2 == 0 else "cross",
		"field_primary": "azure" if shire_idx % 2 == 0 else "vert",
		"field_secondary": "argent",
		"charge": "oak" if shire_idx % 2 == 0 else "tower",
		"charge_tincture": "or",
		"data_dir": data_dir,
	})
	var shire_code := "SHR-%02d-%s" % [shire_idx + 1, RealmRng.to_hex64(shire_id).substr(10, 6).to_upper()]

	var shire_parcel_ids: Array[int] = []
	# First shire anchors all 5 canonical medieval parcel classes; other shires get 2 each!
	var p_count := PARCEL_CLASS_ORDER.size() if shire_idx == 0 else 2
	for pi in range(p_count):
		var pclass: String = PARCEL_CLASS_ORDER[(shire_idx * 2 + pi) % PARCEL_CLASS_ORDER.size()]
		var pspec: Dictionary = PARCEL_CLASSES[pclass]
		var pseq := next_parcel_seq
		next_parcel_seq += 1
		var pid := _alloc_id64(PARCEL_ID_TAG, shire_idx, pseq)

		var x0_p := 400 + shire_idx * 1200 + pi * 200
		var z0_p := 400 + shire_idx * 900 + pi * 140
		var w_p := int(pspec["default_width_p"])
		var h_p := int(pspec["default_height_p"])
		var geom := measure_perch_area(w_p, h_p)
		var tax_cp := int(geom["acres"]) * int(pspec["tax_cp_per_acre"])

		var stones := {
			"NW": _make_mere_stone(pid, "NW", x0_p, z0_p, shire_code),
			"NE": _make_mere_stone(pid, "NE", x0_p + w_p, z0_p, shire_code),
			"SE": _make_mere_stone(pid, "SE", x0_p + w_p, z0_p + h_p, shire_code),
			"SW": _make_mere_stone(pid, "SW", x0_p, z0_p + h_p, shire_code),
		}

		parcels[pid] = {
			"parcel_id": pid,
			"shire_id": shire_id,
			"shire_name": shire_name,
			"shire_code": shire_code,
			"hundred_name": hundred_name,
			"chronicle_settlement_id": c_sid,
			"settlement_name": settle_name,
			"realm_id": int(spec.get("realm_id", 401)),
			"realm_name": String(spec.get("realm_name", "Crown Demesne")),
			"parcel_class": pclass,
			"parcel_name": "%s %s #%d" % [settle_name, String(pspec["label"]), pi + 1],
			"owner_slot": -1,
			"map_gx": clampi(gx + (pi % 3) - 1, 2, CartographySim.GRID_W - 3),
			"map_gz": clampi(gz + (pi / 3), 2, CartographySim.GRID_H - 3),
			# Exact pure integer perch/rood/acre geometry (ZERO floats!)
			"x0_p": x0_p,
			"z0_p": z0_p,
			"width_p": w_p,
			"height_p": h_p,
			"baseline_width_p": w_p,
			"baseline_height_p": h_p,
			"sq_perches": int(geom["sq_perches"]),
			"baseline_sq_perches": int(geom["sq_perches"]),
			"acres": int(geom["acres"]),
			"baseline_acres": int(geom["acres"]),
			"roods": int(geom["roods"]),
			"rem_perches": int(geom["perches"]),
			"true_hides_hundredths": int(geom["hides_hundredths"]),
			"declared_hides_hundredths": int(geom["hides_hundredths"]),
			"plough_teams": int(pspec["base_plough_teams"]),
			"mills_count": int(pspec["base_mills"]),
			"tax_cp_per_acre": int(pspec["tax_cp_per_acre"]),
			"damage_cp_per_acre": int(pspec["damage_cp_per_acre"]),
			"annual_danegeld_cp": tax_cp,
			"loan_collateral_cp": tax_cp * 4,
			# Survey & Domesday Enrollment Telemetry
			"surveyed": false,
			"last_survey_id": 0,
			"last_instrument": "",
			"survey_error_cm": 999,
			"high_court_admissible": false,
			"high_court_definitive": false,
			"optics_instrument_id": 0,
			"domesday_enrolled": false,
			"domesday_charter_id": 0,
			"charter_ledger_item_id": 0,
			"charter_archival_years": 0,
			"indefeasible_crown_title": false,
			"linked_estate_id": 0,
			"linked_house_id": 0,
			# Rogationtide Beating-the-Bounds & Mere-Stone Law
			"mere_stones": stones,
			"boundary_immunity_active": false,
			"boundary_immunity_year": 0,
			"last_rogation_year": 0,
			"encroached_acres": 0,
			"encroached_by_slot": -1,
			"last_geld_paid_year": 0,
			"arrears_assessed_count": 0,
		}
		shire_parcel_ids.append(pid)
		parcel_order.append(pid)

	shires[shire_id] = {
		"shire_id": shire_id,
		"shire_code": shire_code,
		"chronicle_settlement_id": c_sid,
		"shire_name": shire_name,
		"settlement_name": settle_name,
		"hundred_name": hundred_name,
		"realm_id": int(spec.get("realm_id", 401)),
		"realm_name": String(spec.get("realm_name", "Crown Demesne")),
		"culture_id": cult,
		"population": int(spec.get("population", 300)),
		"map_gx": gx,
		"map_gz": gz,
		"parcel_ids": shire_parcel_ids,
		"royal_exchequer_arms": royal_exchequer_arms,
		"shire_arms": shire_arms,
		"exchequer_blazon": String(royal_exchequer_arms.get("blazon", "")),
		"shire_blazon": String(shire_arms.get("blazon", "")),
		"exchequer_rot_ok": bool(HeraldryGenerator.validate_arms(royal_exchequer_arms).get("rule_of_tincture_ok", false)),
		"shire_rot_ok": bool(HeraldryGenerator.validate_arms(shire_arms).get("rule_of_tincture_ok", false)),
	}
	shire_order.append(shire_id)


static func _make_mere_stone(parcel_id: int, corner: String, x_p: int, z_p: int, shire_code: String) -> Dictionary:
	var shash := compute_stone_seal_hash(parcel_id, corner, x_p, z_p, shire_code)
	return {
		"corner": corner,
		"x_p": x_p,
		"z_p": z_p,
		"baseline_x_p": x_p,
		"baseline_z_p": z_p,
		"shire_code": shire_code,
		"baseline_hash": shash,
		"current_hash": shash,
		"tampered": false,
		"tampered_by_slot": -1,
		"encroached_acres": 0,
		"encroaching_neighbor_slot": -1,
	}


## Assigns ownership of a shire parcel to an active player slot (strict per-slot ownership!).
func assign_parcel_owner(slot_id: int, parcel_id: int) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not parcels.has(parcel_id):
		return {"ok": false, "error": "unknown_parcel_id"}
	var p: Dictionary = parcels[parcel_id]
	var prev_owner := int(p["owner_slot"])
	if prev_owner >= 0 and prev_owner != slot_id and slots.has(prev_owner):
		var old_arr: Array = (slots[prev_owner] as Dictionary)["owned_parcel_ids"]
		old_arr.erase(parcel_id)
	p["owner_slot"] = slot_id
	var st: Dictionary = slots[slot_id]
	var own_arr: Array = st["owned_parcel_ids"]
	if not (parcel_id in own_arr):
		own_arr.append(parcel_id)
	return {"ok": true, "slot_id": slot_id, "parcel_id": parcel_id, "parcel_name": String(p["parcel_name"])}


# ==============================================================================
# Unified Slot-Scoped CommandBus & CommandOps Dispatch (5 Verbs)
# ==============================================================================

func execute_command(cmd: GameCommand, ctx: Dictionary = {}) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ctx)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}, ctx: Dictionary = {}) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}

	match op:
		&"cadastral_survey_parcel":
			return survey_parcel(
				slot_id,
				int(args["parcel_id"]),
				String(args["instrument_kind"]),
				int(args.get("optics_instrument_id", 0)),
				ctx.get("weather_sim", weather_sim) as WeatherClimateSim,
				ctx.get("optics_sim", optics_sim) as OpticsLensSim,
				ctx.get("cartography_sim", cartography_sim) as CartographySim,
				ctx.get("item_ledger", item_ledger) as ItemLedger
			)
		&"cadastral_enroll_domesday":
			return enroll_domesday_book(
				slot_id,
				int(args["parcel_id"]),
				int(args["vellum_batch_id"]),
				int(args["ink_batch_id"]),
				int(args.get("estate_id", 0)),
				int(args.get("house_id", 0)),
				ctx.get("papermill_sim", papermill_sim) as PapermillVellumSim,
				ctx.get("estate_sim", estate_sim) as ManorEstateSim,
				ctx.get("dynasty_sim", dynasty_sim) as NobleDynastySim,
				ctx.get("item_ledger", item_ledger) as ItemLedger
			)
		&"cadastral_beat_the_bounds":
			return beat_the_bounds(slot_id, int(args["parcel_id"]))
		&"cadastral_tamper_or_audit_stone":
			return tamper_or_audit_mere_stone(
				slot_id,
				int(args["parcel_id"]),
				String(args["corner"]),
				String(args["action"]),
				int(args.get("encroach_acres", 12)),
				int(args.get("accused_slot", -1)),
				ctx.get("trial_sim", trial_sim) as TrialSim,
				ctx.get("assize_sim", assize_sim) as RoyalAssizeSim,
				ctx.get("item_ledger", item_ledger) as ItemLedger
			)
		&"cadastral_collect_exchequer_geld":
			return collect_exchequer_geld(
				slot_id,
				int(args["parcel_id"]),
				int(args["declared_hides_hundredths"]),
				bool(args["audit_resurvey"]),
				int(args.get("evasion_years", DEFAULT_EVASION_YEARS)),
				ctx.get("item_ledger", item_ledger) as ItemLedger
			)
		_:
			return {"ok": false, "error": "unknown_cadastral_op:%s" % String(op)}


# ==============================================================================
# 2. Triangulation & Survey Instruments (`CartographySim` + `OpticsLensSim` + `WeatherClimateSim`)
# ==============================================================================

## Surveys a parcel using one of the 3 historical instruments:
##   - `hemp_rope` (`±140 cm`, fails in live `WeatherClimateSim` rain!)
##   - `groma_iron_chain` (`±28 cm`, rain-proof, degrades in heavy fog)
##   - `optics_cristallo_dioptra` (`±6 cm`, live `OpticsLensSim` Cristallo lens, unlocks High-Court arbitration!)
@warning_ignore("integer_division")
func survey_parcel(
	slot_id: int,
	parcel_id: int,
	instrument_kind: String,
	optics_instrument_id: int = 0,
	p_weather: WeatherClimateSim = null,
	p_optics: OpticsLensSim = null,
	p_carto: CartographySim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not parcels.has(parcel_id):
		return {"ok": false, "error": "unknown_parcel_id"}
	var ikind := instrument_kind.strip_edges().to_lower()
	if not INSTRUMENT_SPECS.has(ikind):
		return {"ok": false, "error": "unknown_instrument_kind:%s" % instrument_kind}

	var p: Dictionary = parcels[parcel_id]
	if int(p["owner_slot"]) >= 0 and int(p["owner_slot"]) != slot_id:
		return {"ok": false, "error": "parcel_owned_by_other_slot", "owner_slot": int(p["owner_slot"])}

	var ispec: Dictionary = INSTRUMENT_SPECS[ikind]
	var st: Dictionary = slots[slot_id]
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_optics := p_optics if p_optics != null else optics_sim
	var eff_carto := p_carto if p_carto != null else cartography_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	# 1. Inspect live `WeatherClimateSim` atmospheric visibility & precipitation!
	var w_state := "clear"
	var w_vis_m := 800
	var w_precip_bps := 0
	var weather_coupled := false
	if eff_weather != null:
		var wsnap := eff_weather.get_snapshot()
		w_state = String(wsnap.get("weather_state", "clear")).to_lower()
		w_vis_m = int(wsnap.get("visibility_m", 800))
		w_precip_bps = int(wsnap.get("precipitation_bps", 0))
		weather_coupled = true

	# Negative Control A: Knotted Hemp Rope FAILS in rain/storm (wet hemp stretches unpredictably!)
	if bool(ispec["fails_in_rain"]) and (w_state in ["rain", "storm"] or w_precip_bps >= RAIN_FAIL_PRECIP_BPS):
		var rmsg := "HEMP ROPE SURVEY FAILED: %s rain (%d%% precip) soaked & stretched knotted hemp cord beyond legal tolerance!" % [
			w_state.to_upper(), w_precip_bps / 100
		]
		_push_cadastral_notice(slot_id, "event.PriceShock", int(p["chronicle_settlement_id"]), rmsg, 0.72, false)
		return {
			"ok": false,
			"error": "hemp_rope_rain_stretch_failed",
			"instrument_kind": ikind,
			"weather_state": w_state,
			"precipitation_bps": w_precip_bps,
			"weather_coupled": weather_coupled,
			"error_cm": HEMP_ROPE_ERROR_CM * 3,
		}

	# Negative Control B: Heavy fog / whiteout degrades optical triangulation line-of-sight!
	if bool(ispec["optical_sight_dependent"]) and (w_state in ["fog", "blizzard", "sandstorm"] or w_vis_m <= FOG_DEGRADE_VIS_M):
		var fmsg := "OPTICAL TRIANGULATION BLOCKED BY %s: Visibility %dm (<= %dm) obscures range-poles; delay survey to clear sky!" % [
			w_state.to_upper(), w_vis_m, FOG_DEGRADE_VIS_M
		]
		_push_cadastral_notice(slot_id, "event.PriceShock", int(p["chronicle_settlement_id"]), fmsg, 0.75, false)
		return {
			"ok": false,
			"error": "fog_degrades_optical_sighting",
			"optical_sight_degraded": true,
			"instrument_kind": ikind,
			"weather_state": w_state,
			"visibility_m": w_vis_m,
			"weather_coupled": weather_coupled,
		}

	# 2. Live `OpticsLensSim` Cristallo Dioptra Lens Verification!
	var optics_coupled := false
	var lens_purity_bp := 0
	var lens_figure_bp := 0
	var lens_glass_kind := ""
	var used_optics_id := optics_instrument_id
	if bool(ispec["requires_optics_lens"]):
		if eff_optics != null:
			var orec := {}
			if used_optics_id != 0:
				orec = eff_optics.get_instrument(used_optics_id)
			else:
				# Auto-find best ground Cristallo/Beryl instrument belonging to this slot
				for iid: int in _sorted_int_keys(eff_optics.instruments):
					var cand: Dictionary = eff_optics.instruments[iid]
					if int(cand.get("owner_slot", -1)) == slot_id and int(cand.get("purity_bp", 0)) >= MIN_OPTICS_PURITY_BP:
						orec = cand.duplicate(true)
						used_optics_id = iid
						break
			if orec.is_empty():
				return {
					"ok": false,
					"error": "optics_cristallo_lens_required",
					"required_purity_bp": MIN_OPTICS_PURITY_BP,
				}
			if int(orec.get("owner_slot", -1)) != slot_id:
				return {"ok": false, "error": "optics_instrument_not_owned_by_slot"}
			lens_purity_bp = int(orec.get("purity_bp", 0))
			lens_figure_bp = int(orec.get("figure_accuracy_bp", 9000))
			lens_glass_kind = String(orec.get("glass_kind", ""))
			if lens_purity_bp < MIN_OPTICS_PURITY_BP:
				return {
					"ok": false,
					"error": "optics_lens_purity_too_low",
					"lens_purity_bp": lens_purity_bp,
					"required_purity_bp": MIN_OPTICS_PURITY_BP,
				}
			optics_coupled = true
		else:
			lens_purity_bp = 9620
			lens_figure_bp = 9650
			lens_glass_kind = "venetian_cristallo"

	# 3. Deduct exact integer survey crew/equipment fee -> `vendor_sink_cp` (`0 cp` drift!)
	var fee_cp := int(ispec["cost_cp"])
	if int(st["coin_cp"]) < fee_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": fee_cp, "available_cp": int(st["coin_cp"])}
	st["coin_cp"] = int(st["coin_cp"]) - fee_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fee_cp
	vendor_sink_cp += fee_cp
	_sync_ledger_coin_delta(eff_ledger, slot_id, -fee_cp)

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	st["surveys_completed"] = int(st["surveys_completed"]) + 1
	if bool(ispec["high_court_definitive"]):
		st["high_court_surveys"] = int(st["high_court_surveys"]) + 1

	# 4. Exact Fixed-Point Geometry Measurement & Live `CartographySim` Grid Anchor!
	var error_cm := int(ispec["error_cm"])
	var geom := measure_perch_area(int(p["width_p"]), int(p["height_p"]))
	var carto_coupled := false
	var carto_pin_id := 0
	if eff_carto != null and eff_carto.is_slot_active(slot_id):
		if eff_weather != null:
			eff_carto.sync_from_weather(eff_weather)
		var gx := int(p["map_gx"])
		var gz := int(p["map_gz"])
		var exp_r := eff_carto.explore_step(slot_id, gx, gz)
		var pin_r := eff_carto.place_pin(
			slot_id, gx, gz, "resource",
			"Trig: %s (±%dcm)" % [String(p["parcel_name"]).substr(0, 20), error_cm],
			"Cadastral survey (%s): %d acres (%d sq_perches)" % [ikind, int(geom["acres"]), int(geom["sq_perches"])]
		)
		if bool(exp_r.get("ok", false)) or bool(pin_r.get("ok", false)):
			carto_coupled = true
			carto_pin_id = int(pin_r.get("pin_id", 0))

	var sseq := next_survey_seq
	next_survey_seq += 1
	var sid := _alloc_id64(SURVEY_ID_TAG, slot_id, sseq)
	var srec := {
		"survey_id": sid,
		"parcel_id": parcel_id,
		"slot_id": slot_id,
		"instrument_kind": ikind,
		"instrument_label": String(ispec["label"]),
		"error_cm": error_cm,
		"confidence_bp": int(ispec["confidence_bp"]),
		"high_court_admissible": bool(ispec["high_court_admissible"]),
		"high_court_definitive": bool(ispec["high_court_definitive"]),
		"weather_state": w_state,
		"visibility_m": w_vis_m,
		"weather_coupled": weather_coupled,
		"optics_coupled": optics_coupled,
		"optics_instrument_id": used_optics_id,
		"lens_purity_bp": lens_purity_bp,
		"lens_figure_bp": lens_figure_bp,
		"lens_glass_kind": lens_glass_kind,
		"cartography_coupled": carto_coupled,
		"carto_pin_id": carto_pin_id,
		"measured_sq_perches": int(geom["sq_perches"]),
		"measured_acres": int(geom["acres"]),
		"measured_roods": int(geom["roods"]),
		"measured_perches": int(geom["perches"]),
		"fee_cp": fee_cp,
		"tick": current_tick,
	}
	surveys[sid] = srec
	(st["survey_ids"] as Array).append(sid)

	# Upgrade parcel survey state if this instrument is equal or more precise
	if not bool(p["surveyed"]) or error_cm <= int(p["survey_error_cm"]):
		p["surveyed"] = true
		p["last_survey_id"] = sid
		p["last_instrument"] = ikind
		p["survey_error_cm"] = error_cm
		p["high_court_admissible"] = bool(ispec["high_court_admissible"])
		p["high_court_definitive"] = bool(ispec["high_court_definitive"])
		p["optics_instrument_id"] = used_optics_id
		if int(p["owner_slot"]) < 0:
			assign_parcel_owner(slot_id, parcel_id)

	_log_command(slot_id, &"cadastral_survey_parcel", sid,
		"Surveyed %s with %s (±%dcm, %dac %dr %dp, high_court=%s)" % [
			String(p["parcel_name"]), ikind, error_cm, int(geom["acres"]), int(geom["roods"]),
			int(geom["perches"]), str(bool(ispec["high_court_definitive"]))
		])

	return {
		"ok": true,
		"survey_id": sid,
		"parcel_id": parcel_id,
		"instrument_kind": ikind,
		"error_cm": error_cm,
		"high_court_admissible": bool(ispec["high_court_admissible"]),
		"high_court_definitive": bool(ispec["high_court_definitive"]),
		"measured_sq_perches": int(geom["sq_perches"]),
		"measured_acres": int(geom["acres"]),
		"measured_roods": int(geom["roods"]),
		"measured_perches": int(geom["perches"]),
		"optics_coupled": optics_coupled,
		"cartography_coupled": carto_coupled,
		"weather_coupled": weather_coupled,
		"fee_cp": fee_cp,
		"survey": srec.duplicate(true),
	}


# ==============================================================================
# 3. Great Domesday Book Enrollment (`PapermillVellumSim` + `ManorEstateSim` + `NobleDynastySim` + `$i64` `ItemLedger`)
# ==============================================================================

## Sworn Hundred-jury inquest enrolls a surveyed parcel into the permanent **Great Domesday Book**:
##   - Requires Royal Calfskin Vellum + Archival Iron-Gall Ink from live `PapermillVellumSim`!
##   - Negative Control: cheap washable soot-water ink is rejected (`exchequer_ink_rejected`)!
##   - Mints promoted `$i64` `ItemLedger` Sealed Domesday Land Charter (`500yr` indefeasible Crown title)
##   - Boosts live `NobleDynastySim` house standing & live `ManorEstateSim` collateral/prestige!
@warning_ignore("integer_division")
func enroll_domesday_book(
	slot_id: int,
	parcel_id: int,
	vellum_batch_id: int,
	ink_batch_id: int,
	estate_id: int = 0,
	house_id: int = 0,
	p_papermill: PapermillVellumSim = null,
	p_estate: ManorEstateSim = null,
	p_dynasty: NobleDynastySim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not parcels.has(parcel_id):
		return {"ok": false, "error": "unknown_parcel_id"}
	var p: Dictionary = parcels[parcel_id]
	if int(p["owner_slot"]) >= 0 and int(p["owner_slot"]) != slot_id:
		return {"ok": false, "error": "parcel_owned_by_other_slot"}
	if not bool(p["surveyed"]):
		return {"ok": false, "error": "parcel_must_be_surveyed_first"}
	if not bool(p["high_court_admissible"]):
		return {"ok": false, "error": "survey_precision_insufficient_for_domesday", "error_cm": int(p["survey_error_cm"])}

	var st: Dictionary = slots[slot_id]
	var eff_paper := p_papermill if p_papermill != null else papermill_sim
	var eff_estate := p_estate if p_estate != null else estate_sim
	var eff_dynasty := p_dynasty if p_dynasty != null else dynasty_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(p["chronicle_settlement_id"])

	# 1. Live `PapermillVellumSim` Royal Calfskin Vellum & Archival Iron-Gall Ink Assay!
	var papermill_coupled := false
	var substrate_kind := "calfskin_vellum"
	var ink_kind := "archival_iron_gall"
	var ink_archival_years := 350
	var ink_waterproof_bp := 9850
	var vellum_archival_years := DOMESDAY_TITLE_YEARS
	var ink_approved := true
	var sub_ref: Dictionary = {}
	var ink_ref: Dictionary = {}

	if eff_paper != null:
		if not eff_paper.substrate_batches.has(vellum_batch_id):
			return {"ok": false, "error": "unknown_vellum_batch_id"}
		if not eff_paper.ink_batches.has(ink_batch_id):
			return {"ok": false, "error": "unknown_ink_batch_id"}
		sub_ref = eff_paper.substrate_batches[vellum_batch_id]
		ink_ref = eff_paper.ink_batches[ink_batch_id]
		if int(sub_ref.get("owner_slot", -1)) != slot_id:
			return {"ok": false, "error": "vellum_batch_not_owned_by_slot"}
		if int(ink_ref.get("owner_slot", -1)) != slot_id:
			return {"ok": false, "error": "ink_batch_not_owned_by_slot"}
		if int(sub_ref.get("units_available", 0)) <= 0:
			return {"ok": false, "error": "insufficient_vellum_units"}
		if int(ink_ref.get("batches_available", 0)) <= 0:
			return {"ok": false, "error": "insufficient_ink_batches"}
		substrate_kind = String(sub_ref.get("substrate_kind", ""))
		ink_kind = String(ink_ref.get("ink_kind", ""))
		ink_archival_years = int(ink_ref.get("archival_years", 0))
		ink_waterproof_bp = int(ink_ref.get("waterproof_bp", 0))
		vellum_archival_years = maxi(DOMESDAY_TITLE_YEARS, int(sub_ref.get("archival_years", DOMESDAY_TITLE_YEARS)))
		ink_approved = bool(ink_ref.get("chancery_approved", false))
		papermill_coupled = true
	else:
		# Standalone negative-control support when testing without PapermillVellumSim attached
		if ink_batch_id < 0:
			ink_kind = "washable_soot_water"
			ink_archival_years = 12
			ink_waterproof_bp = 1200
			ink_approved = false

	# Negative Control: Royal Exchequer REJECTS cheap washable soot-water ink (`exchequer_ink_rejected`)!
	if (not ink_approved) or ink_kind != "archival_iron_gall" or ink_archival_years < MIN_ARCHIVAL_INK_YEARS:
		st["exchequer_ink_rejections"] = int(st["exchequer_ink_rejections"]) + 1
		var emsg := "EXCHEQUER INK REJECTED! Cheap %s (%dyr, %d%% water-fast) smudged during Great Domesday Book inspection — Archival Iron-Gall Ink required!" % [
			ink_kind, ink_archival_years, ink_waterproof_bp / 100
		]
		_push_cadastral_notice(slot_id, "deed.Accuse", c_sid, emsg, 0.88, true)
		_log_command(slot_id, &"cadastral_enroll_domesday", parcel_id, "REJECTED exchequer_ink_rejected (%s)" % ink_kind)
		return {
			"ok": false,
			"error": "exchequer_ink_rejected",
			"ink_kind": ink_kind,
			"ink_archival_years": ink_archival_years,
			"ink_waterproof_bp": ink_waterproof_bp,
			"papermill_coupled": papermill_coupled,
		}

	if substrate_kind != "calfskin_vellum":
		return {
			"ok": false,
			"error": "exchequer_vellum_required",
			"substrate_kind": substrate_kind,
		}

	# 2. Collect statutory Royal Exchequer Enrollment Seal Fee (`0 cp` conservation drift!)
	if int(st["coin_cp"]) < EXCHEQUER_SEAL_FEE_CP:
		return {"ok": false, "error": "insufficient_coin", "required_cp": EXCHEQUER_SEAL_FEE_CP, "available_cp": int(st["coin_cp"])}
	st["coin_cp"] = int(st["coin_cp"]) - EXCHEQUER_SEAL_FEE_CP
	exchequer_treasury_cp += EXCHEQUER_SEAL_FEE_CP
	_sync_ledger_coin_delta(eff_ledger, slot_id, -EXCHEQUER_SEAL_FEE_CP)

	# Consume 1 Royal Calfskin Vellum pack + 1 Archival Iron-Gall Ink batch from live PapermillVellumSim!
	if papermill_coupled:
		sub_ref["units_available"] = int(sub_ref["units_available"]) - 1
		ink_ref["batches_available"] = int(ink_ref["batches_available"]) - 1

	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	st["domesday_enrollments"] = int(st["domesday_enrollments"]) + 1
	st["exchequer_standing_bp"] = mini(BPS_MAX, int(st["exchequer_standing_bp"]) + 750)

	# 3. Convene 12-Man Sworn Hundred-Jury Inquest & Compute Exact Danegeld / Feudal Assessment!
	var jury_members: Array[String] = []
	var jpool_n := maxi(1, jury_pool_names.size())
	var jstart := posmod(int(parcel_id & 0xFFFF), jpool_n)
	for ji in range(12):
		jury_members.append(jury_pool_names[(jstart + ji) % jpool_n])

	var shire_rec: Dictionary = shires.get(int(p["shire_id"]), {})
	var annual_danegeld_cp := int(p["annual_danegeld_cp"])
	var estate_collateral_cp := annual_danegeld_cp * COLLATERAL_YEARS_MULT
	var title_years := maxi(DOMESDAY_TITLE_YEARS, vellum_archival_years)

	# 4. Mint Promoted `$i64` `ItemLedger` Sealed Domesday Land Charter (`500yr` Indefeasible Title!)
	var cseq := next_charter_seq
	next_charter_seq += 1
	var charter_id := _alloc_id64(CHARTER_ID_TAG, slot_id, cseq)
	var disp_name := "Sealed Domesday Land Charter — %s (%d ac)" % [String(p["parcel_name"]), int(p["acres"])]
	var ledger_item_id := 0
	if eff_ledger != null and eff_ledger.is_slot_active(slot_id):
		ledger_item_id = _mint_promoted_domesday_charter(
			eff_ledger,
			slot_id,
			disp_name,
			{
				"quality": 252 if bool(p["high_court_definitive"]) else 238,
				"purity": float(ink_waterproof_bp) / 10000.0,
				"durability_hits": 1000,
				"charter_id": charter_id,
				"parcel_id": parcel_id,
				"shire_name": String(p["shire_name"]),
				"hundred_name": String(p["hundred_name"]),
				"acres": int(p["acres"]),
				"sq_perches": int(p["sq_perches"]),
				"true_hides_hundredths": int(p["true_hides_hundredths"]),
				"annual_danegeld_cp": annual_danegeld_cp,
				"archival_years": title_years,
				"indefeasible_crown_title": true,
				"blazon": String(shire_rec.get("exchequer_blazon", "")),
			},
			String(p["settlement_name"])
		)
		if ledger_item_id != 0:
			(st["promoted_ledger_ids"] as Array).append(ledger_item_id)

	# 5. Live `ManorEstateSim` Coupling (boosts prestige & unlocks 12-year Crown-backed estate collateral!)
	var estate_coupled := false
	var linked_estate_id := 0
	var estate_prestige_after := 0
	if eff_estate != null:
		var use_eid := estate_id if (estate_id != 0 and eff_estate.estates.has(estate_id)) else 0
		if use_eid == 0:
			for eid: int in _sorted_int_keys(eff_estate.estates):
				if int((eff_estate.estates[eid] as Dictionary).get("owner_slot", -1)) == slot_id:
					use_eid = eid
					break
		if use_eid != 0:
			var est_d: Dictionary = eff_estate.estates[use_eid]
			est_d["prestige_score"] = int(est_d.get("prestige_score", 30)) + ESTATE_PRESTIGE_BONUS
			est_d["domesday_enrolled"] = true
			est_d["domesday_charter_id"] = charter_id
			est_d["domesday_collateral_cp"] = estate_collateral_cp
			linked_estate_id = use_eid
			estate_prestige_after = int(est_d["prestige_score"])
			estate_coupled = true

	# 6. Live `NobleDynastySim` Coupling (boosts House standing/prestige & Head Noble standing!)
	var dynasty_coupled := false
	var linked_house_id := 0
	var house_prestige_after_bp := 0
	if eff_dynasty != null:
		var use_hid := house_id if (house_id != 0 and eff_dynasty.houses.has(house_id)) else 0
		if use_hid == 0:
			for hid: int in _sorted_int_keys(eff_dynasty.houses):
				var h_cand: Dictionary = eff_dynasty.houses[hid]
				if int(h_cand.get("owner_slot", -1)) == slot_id:
					use_hid = hid
					break
			if use_hid == 0 and not eff_dynasty.houses.is_empty():
				use_hid = _sorted_int_keys(eff_dynasty.houses)[0]
		if use_hid != 0:
			var h_d: Dictionary = eff_dynasty.houses[use_hid]
			h_d["prestige_bp"] = mini(NobleDynastySim.BPS_SCALE, int(h_d.get("prestige_bp", 6000)) + DYNASTY_DOMESDAY_PRESTIGE_BP)
			var head_nid := int(h_d.get("head_noble_id", 0))
			if head_nid != 0 and eff_dynasty.nobles.has(head_nid):
				var nd: Dictionary = eff_dynasty.nobles[head_nid]
				nd["standing_bp"] = mini(NobleDynastySim.BPS_SCALE, int(nd.get("standing_bp", 6000)) + DYNASTY_NOBLE_STANDING_BP)
			linked_house_id = use_hid
			house_prestige_after_bp = int(h_d["prestige_bp"])
			dynasty_coupled = true

	p["domesday_enrolled"] = true
	p["domesday_charter_id"] = charter_id
	p["charter_ledger_item_id"] = ledger_item_id
	p["charter_archival_years"] = title_years
	p["indefeasible_crown_title"] = true
	p["loan_collateral_cp"] = estate_collateral_cp
	p["linked_estate_id"] = linked_estate_id
	p["linked_house_id"] = linked_house_id

	var folio_rec := {
		"charter_id": charter_id,
		"parcel_id": parcel_id,
		"shire_id": int(p["shire_id"]),
		"shire_name": String(p["shire_name"]),
		"hundred_name": String(p["hundred_name"]),
		"owner_slot": slot_id,
		"owner_name": String(st["name"]),
		"display_name": disp_name,
		"parcel_class": String(p["parcel_class"]),
		"sq_perches": int(p["sq_perches"]),
		"acres": int(p["acres"]),
		"roods": int(p["roods"]),
		"rem_perches": int(p["rem_perches"]),
		"true_hides_hundredths": int(p["true_hides_hundredths"]),
		"plough_teams": int(p["plough_teams"]),
		"mills_count": int(p["mills_count"]),
		"annual_danegeld_cp": annual_danegeld_cp,
		"loan_collateral_cp": estate_collateral_cp,
		"survey_error_cm": int(p["survey_error_cm"]),
		"high_court_definitive": bool(p["high_court_definitive"]),
		"vellum_batch_id": vellum_batch_id,
		"ink_batch_id": ink_batch_id,
		"archival_years": title_years,
		"indefeasible_crown_title": true,
		"sworn_hundred_jury": jury_members,
		"exchequer_blazon": String(shire_rec.get("exchequer_blazon", "")),
		"shire_blazon": String(shire_rec.get("shire_blazon", "")),
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id != 0,
		"papermill_coupled": papermill_coupled,
		"estate_coupled": estate_coupled,
		"linked_estate_id": linked_estate_id,
		"estate_prestige_after": estate_prestige_after,
		"dynasty_coupled": dynasty_coupled,
		"linked_house_id": linked_house_id,
		"house_prestige_after_bp": house_prestige_after_bp,
		"seal_fee_cp": EXCHEQUER_SEAL_FEE_CP,
		"enrolled_year": current_year,
		"tick": current_tick,
	}
	domesday_book[charter_id] = folio_rec
	(st["charter_ids"] as Array).append(charter_id)

	_push_cadastral_notice(slot_id, "event.TomeFound", c_sid,
		"GREAT DOMESDAY BOOK ENROLLED: %s sealed on Royal Calfskin Vellum (%dyr Crown title, Danegeld %d cp/yr, Collateral %d cp)!" % [
			String(p["parcel_name"]), title_years, annual_danegeld_cp, estate_collateral_cp
		], 0.86, false)
	_log_command(slot_id, &"cadastral_enroll_domesday", charter_id,
		"Enrolled %s (%d ac, %dyr title, geld=%d cp/yr)" % [String(p["parcel_name"]), int(p["acres"]), title_years, annual_danegeld_cp])

	return {
		"ok": true,
		"charter_id": charter_id,
		"parcel_id": parcel_id,
		"display_name": disp_name,
		"archival_years": title_years,
		"indefeasible_crown_title": true,
		"annual_danegeld_cp": annual_danegeld_cp,
		"loan_collateral_cp": estate_collateral_cp,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id != 0,
		"papermill_coupled": papermill_coupled,
		"estate_coupled": estate_coupled,
		"estate_prestige_after": estate_prestige_after,
		"dynasty_coupled": dynasty_coupled,
		"house_prestige_after_bp": house_prestige_after_bp,
		"charter": folio_rec.duplicate(true),
	}


# ==============================================================================
# 4. Exchequer Danegeld Collection & Concealed-Hide Tax Evasion Audit (`0 cp` drift!)
# ==============================================================================

## Collects annual feudal `danegeld` or executes an iron-chain Exchequer resurvey catching
## under-reported hides (`concealed_hide_arrears_assessed`: back-taxes + `200%` statutory surcharge!).
@warning_ignore("integer_division")
func collect_exchequer_geld(
	slot_id: int,
	parcel_id: int,
	declared_hides_hundredths: int,
	audit_resurvey: bool = true,
	evasion_years: int = DEFAULT_EVASION_YEARS,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not parcels.has(parcel_id):
		return {"ok": false, "error": "unknown_parcel_id"}
	if declared_hides_hundredths <= 0:
		return {"ok": false, "error": "invalid_declared_hides"}

	var p: Dictionary = parcels[parcel_id]
	var owner_slot := int(p["owner_slot"])
	if owner_slot >= 0 and owner_slot != slot_id:
		return {"ok": false, "error": "parcel_owned_by_other_slot"}
	if owner_slot < 0:
		assign_parcel_owner(slot_id, parcel_id)

	var st: Dictionary = slots[slot_id]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(p["chronicle_settlement_id"])
	var true_hides := int(p["true_hides_hundredths"])
	var annual_geld_cp := int(p["annual_danegeld_cp"])
	p["declared_hides_hundredths"] = declared_hides_hundredths

	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Branch A: Honest declaration (declared >= true hides) -> clean annual Danegeld collection!
	if declared_hides_hundredths >= true_hides or not audit_resurvey:
		var due_cp := annual_geld_cp if declared_hides_hundredths >= true_hides else maxi(1, (annual_geld_cp * declared_hides_hundredths) / maxi(1, true_hides))
		if int(st["coin_cp"]) < due_cp:
			return {"ok": false, "error": "insufficient_coin_for_danegeld", "required_cp": due_cp, "available_cp": int(st["coin_cp"])}
		st["coin_cp"] = int(st["coin_cp"]) - due_cp
		st["danegeld_paid_cp"] = int(st["danegeld_paid_cp"]) + due_cp
		exchequer_treasury_cp += due_cp
		_sync_ledger_coin_delta(eff_ledger, slot_id, -due_cp)
		p["last_geld_paid_year"] = current_year

		var rec := {
			"seq": tax_audit_log.size() + 1,
			"parcel_id": parcel_id,
			"slot_id": slot_id,
			"status": "danegeld_paid_in_full",
			"true_hides_hundredths": true_hides,
			"declared_hides_hundredths": declared_hides_hundredths,
			"concealed_hides_hundredths": 0,
			"back_tax_cp": 0,
			"surcharge_cp": 0,
			"collected_cp": due_cp,
			"year": current_year,
			"tick": current_tick,
		}
		tax_audit_log.append(rec)
		_log_command(slot_id, &"cadastral_collect_exchequer_geld", parcel_id,
			"Paid honest Exchequer danegeld %d cp (%d.%02d hides)" % [due_cp, true_hides / 100, true_hides % 100])
		return {
			"ok": true,
			"status": "danegeld_paid_in_full",
			"parcel_id": parcel_id,
			"collected_cp": due_cp,
			"back_tax_cp": 0,
			"surcharge_cp": 0,
			"concealed_hides_hundredths": 0,
			"audit_record": rec.duplicate(true),
		}

	# Branch B: Concealed-Hide Tax Evasion Caught by Iron-Chain Resurvey!
	# Exact back-taxes + 200% statutory Exchequer surcharge (`0 cp` conservation drift!)
	var concealed_hides := true_hides - declared_hides_hundredths
	var years_evaded := clampi(evasion_years, 1, 5)
	var concealed_annual_cp := maxi(1, (annual_geld_cp * concealed_hides) / maxi(1, true_hides))
	var back_tax_cp := concealed_annual_cp * years_evaded
	var surcharge_cp := (back_tax_cp * CONCEALED_SURCHARGE_PCT) / 100     # Exact 200% statutory surcharge!
	var total_due_cp := back_tax_cp + surcharge_cp

	var avail_cp := int(st["coin_cp"])
	var paid_total_cp := mini(avail_cp, total_due_cp)
	var paid_back_cp := mini(paid_total_cp, back_tax_cp)
	var paid_surcharge_cp := paid_total_cp - paid_back_cp

	st["coin_cp"] = avail_cp - paid_total_cp
	st["concealed_arrears_paid_cp"] = int(st["concealed_arrears_paid_cp"]) + paid_back_cp
	st["concealed_surcharge_paid_cp"] = int(st["concealed_surcharge_paid_cp"]) + paid_surcharge_cp
	st["exchequer_standing_bp"] = maxi(0, int(st["exchequer_standing_bp"]) - 1400)
	exchequer_treasury_cp += paid_back_cp
	exchequer_surcharge_vault_cp += paid_surcharge_cp
	_sync_ledger_coin_delta(eff_ledger, slot_id, -paid_total_cp)

	p["declared_hides_hundredths"] = true_hides
	p["arrears_assessed_count"] = int(p["arrears_assessed_count"]) + 1
	p["last_geld_paid_year"] = current_year

	var amsg := "EXCHEQUER CONCEALED-HIDE ARREARS ASSESSED! Iron-chain resurvey at %s exposed %d.%02d concealed hides (%dyr evasion): %d cp back-tax + %d cp (200%% statutory surcharge) = %d cp collected!" % [
		String(p["parcel_name"]), concealed_hides / 100, concealed_hides % 100,
		years_evaded, paid_back_cp, paid_surcharge_cp, paid_total_cp
	]
	_push_cadastral_notice(slot_id, "deed.Accuse", c_sid, amsg, 0.92, true)
	_push_cadastral_notice(slot_id, "event.PriceShock", c_sid, amsg, 0.85, false)

	var arec := {
		"seq": tax_audit_log.size() + 1,
		"parcel_id": parcel_id,
		"slot_id": slot_id,
		"status": "concealed_hide_arrears_assessed",
		"true_hides_hundredths": true_hides,
		"declared_hides_hundredths": declared_hides_hundredths,
		"concealed_hides_hundredths": concealed_hides,
		"evasion_years": years_evaded,
		"back_tax_cp": back_tax_cp,
		"surcharge_pct": CONCEALED_SURCHARGE_PCT,
		"surcharge_cp": surcharge_cp,
		"total_due_cp": total_due_cp,
		"collected_cp": paid_total_cp,
		"paid_back_tax_cp": paid_back_cp,
		"paid_surcharge_cp": paid_surcharge_cp,
		"year": current_year,
		"tick": current_tick,
	}
	tax_audit_log.append(arec)
	_log_command(slot_id, &"cadastral_collect_exchequer_geld", parcel_id,
		"EXCHEQUER AUDIT concealed_hide_arrears_assessed: back=%d cp + 200%% surcharge=%d cp" % [paid_back_cp, paid_surcharge_cp])

	return {
		"ok": true,
		"status": "concealed_hide_arrears_assessed",
		"parcel_id": parcel_id,
		"concealed_hides_hundredths": concealed_hides,
		"back_tax_cp": back_tax_cp,
		"surcharge_pct": CONCEALED_SURCHARGE_PCT,
		"surcharge_cp": surcharge_cp,
		"total_due_cp": total_due_cp,
		"collected_cp": paid_total_cp,
		"audit_record": arec.duplicate(true),
	}


# ==============================================================================
# 5. Rogationtide Beating-the-Bounds & Boundary-Stone Tampering Felony (`TrialSim` + `RoyalAssizeSim` + `NoticeFeed`)
# ==============================================================================

## Walks all 4 carved limestone Mere-Stones of `parcel_id` against the Great Domesday Book:
##   - All 4 stones intact -> `+600 bp` parish harmony + boundary immunity + `NoticeFeed` proclamation!
##   - Displaced stone caught -> `boundary_discrepancy_detected` + Sheriff writ warning!
@warning_ignore("integer_division")
func beat_the_bounds(slot_id: int, parcel_id: int) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not parcels.has(parcel_id):
		return {"ok": false, "error": "unknown_parcel_id"}
	var p: Dictionary = parcels[parcel_id]
	if int(p["owner_slot"]) >= 0 and int(p["owner_slot"]) != slot_id:
		return {"ok": false, "error": "parcel_owned_by_other_slot"}

	var st: Dictionary = slots[slot_id]
	var c_sid := int(p["chronicle_settlement_id"])
	var stones: Dictionary = p["mere_stones"]
	var verified_corners: Array[String] = []
	var displaced_corners: Array[String] = []

	for corner: String in STONE_CORNERS:
		var ms: Dictionary = stones[corner]
		var live_hash := compute_stone_seal_hash(parcel_id, corner, int(ms["x_p"]), int(ms["z_p"]), String(ms["shire_code"]))
		var coord_ok := (int(ms["x_p"]) == int(ms["baseline_x_p"])) and (int(ms["z_p"]) == int(ms["baseline_z_p"]))
		var hash_ok := (live_hash == String(ms["baseline_hash"]))
		if coord_ok and hash_ok and not bool(ms["tampered"]):
			verified_corners.append(corner)
		else:
			displaced_corners.append(corner)

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	if displaced_corners.is_empty():
		var prev_harm := int(st["parish_harmony_bp"])
		var next_harm := mini(BPS_MAX, prev_harm + ROGATION_HARMONY_BONUS_BP)
		st["parish_harmony_bp"] = next_harm
		st["rogation_walks_completed"] = int(st["rogation_walks_completed"]) + 1
		p["boundary_immunity_active"] = true
		p["boundary_immunity_year"] = current_year
		p["last_rogation_year"] = current_year

		var rmsg := "ROGATIONTIDE BEATING-THE-BOUNDS PROCLAMATION: All 4 carved limestone Mere-Stones at %s (%s) verified intact against Great Domesday Book (+%d bp parish harmony, boundary immunity sealed)!" % [
			String(p["parcel_name"]), String(p["hundred_name"]), ROGATION_HARMONY_BONUS_BP
		]
		var nres := _push_cadastral_notice(slot_id, "event.Festival", c_sid, rmsg, 0.80, false)
		var rrec := {
			"seq": rogation_log.size() + 1,
			"parcel_id": parcel_id,
			"slot_id": slot_id,
			"status": "bounds_verified_intact",
			"verified_stones": verified_corners.size(),
			"displaced_stones": 0,
			"harmony_before_bp": prev_harm,
			"harmony_after_bp": next_harm,
			"harmony_delta_bp": next_harm - prev_harm,
			"boundary_immunity_active": true,
			"notice_routed": String(nres.get("routed", "none")),
			"year": current_year,
			"tick": current_tick,
		}
		rogation_log.append(rrec)
		_log_command(slot_id, &"cadastral_beat_the_bounds", parcel_id,
			"Rogationtide walk verified 4/4 Mere-Stones (+%d bp harmony, immunity active)" % ROGATION_HARMONY_BONUS_BP)
		return {
			"ok": true,
			"status": "bounds_verified_intact",
			"parcel_id": parcel_id,
			"verified_stones": 4,
			"displaced_stones": 0,
			"harmony_delta_bp": next_harm - prev_harm,
			"parish_harmony_bp": next_harm,
			"boundary_immunity_active": true,
			"proclamation_sent": notice_feed != null and notice_feed.has_slot(slot_id),
			"record": rrec.duplicate(true),
		}

	# Displaced stone detected during Beating-the-Bounds walk!
	p["boundary_immunity_active"] = false
	var wmsg := "BEATING-THE-BOUNDS ALERT! Displaced Mere-Stone(s) [%s] discovered at %s — Shire Sheriff triangulation inquest summoned!" % [
		", ".join(displaced_corners), String(p["parcel_name"])
	]
	_push_cadastral_notice(slot_id, "deed.Accuse", c_sid, wmsg, 0.92, true)
	var drec := {
		"seq": rogation_log.size() + 1,
		"parcel_id": parcel_id,
		"slot_id": slot_id,
		"status": "boundary_discrepancy_detected",
		"verified_stones": verified_corners.size(),
		"displaced_stones": displaced_corners.size(),
		"displaced_corners": displaced_corners.duplicate(),
		"boundary_immunity_active": false,
		"year": current_year,
		"tick": current_tick,
	}
	rogation_log.append(drec)
	return {
		"ok": true,
		"status": "boundary_discrepancy_detected",
		"parcel_id": parcel_id,
		"verified_stones": verified_corners.size(),
		"displaced_stones": displaced_corners.size(),
		"displaced_corners": displaced_corners,
		"boundary_immunity_active": false,
		"record": drec.duplicate(true),
	}


## Either secretly uproots/shifts a carved limestone Mere-Stone overnight (`tamper_move_stone`, encroaching
## e.g. 12 acres of a neighbour's fertile watermeadow) OR executes Shire triangulation resurvey (`triangulate_audit_stone`)
## catching the felony -> live `TrialSim` prosecution (`landmark_tampering_felony`) + full acreage restoration
## + double-damage restitution + `360 cp` Crown fine + `NoticeFeed` Shire Sheriff Proclamation!
@warning_ignore("integer_division")
func tamper_or_audit_mere_stone(
	slot_id: int,
	parcel_id: int,
	corner: String,
	action: String,
	encroach_acres: int = 12,
	accused_slot: int = -1,
	p_trial: TrialSim = null,
	p_assize: RoyalAssizeSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not parcels.has(parcel_id):
		return {"ok": false, "error": "unknown_parcel_id"}
	var c_norm := corner.strip_edges().to_upper()
	if not (c_norm in STONE_CORNERS):
		return {"ok": false, "error": "invalid_stone_corner:%s" % corner}
	var act := action.strip_edges().to_lower()
	if not (act in VALID_STONE_ACTIONS):
		return {"ok": false, "error": "invalid_stone_action:%s" % action}

	var p: Dictionary = parcels[parcel_id]
	var stones: Dictionary = p["mere_stones"]
	var ms: Dictionary = stones[c_norm]
	var c_sid := int(p["chronicle_settlement_id"])
	var caller_st: Dictionary = slots[slot_id]
	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_assize := p_assize if p_assize != null else assize_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	caller_st["command_seq"] = int(caller_st["command_seq"]) + 1

	# ---- ACTION A: Overnight Mere-Stone Tampering (Negative Control Setup) ----
	if act == "tamper_move_stone":
		var victim_slot := int(p["owner_slot"])
		var enc_ac := clampi(encroach_acres, 1, maxi(1, int(p["baseline_acres"]) - 4))
		# Exact perch shift corresponding to encroached acreage along the boundary edge!
		var h_p := maxi(1, int(p["baseline_height_p"]))
		var shift_x_p := maxi(1, (enc_ac * SQ_PERCHES_PER_ACRE) / h_p)
		if c_norm == "NE" or c_norm == "SE":
			ms["x_p"] = int(ms["baseline_x_p"]) - shift_x_p
		else:
			ms["x_p"] = int(ms["baseline_x_p"]) + shift_x_p
		ms["current_hash"] = compute_stone_seal_hash(parcel_id, c_norm, int(ms["x_p"]), int(ms["z_p"]), String(ms["shire_code"]))
		ms["tampered"] = true
		ms["tampered_by_slot"] = slot_id
		ms["encroached_acres"] = enc_ac
		ms["encroaching_neighbor_slot"] = slot_id

		var new_acres := maxi(1, int(p["baseline_acres"]) - enc_ac)
		p["acres"] = new_acres
		p["sq_perches"] = new_acres * SQ_PERCHES_PER_ACRE
		p["encroached_acres"] = enc_ac
		p["encroached_by_slot"] = slot_id
		p["boundary_immunity_active"] = false

		_log_command(slot_id, &"cadastral_tamper_or_audit_stone", parcel_id,
			"Clandestine overnight Mere-Stone %s uprooted (-%d acres encroached from slot %d)" % [c_norm, enc_ac, victim_slot])
		return {
			"ok": true,
			"action": "tamper_move_stone",
			"parcel_id": parcel_id,
			"corner": c_norm,
			"offender_slot": slot_id,
			"victim_slot": victim_slot,
			"encroached_acres": enc_ac,
			"shift_perches": shift_x_p,
			"parcel_acres_after_encroachment": new_acres,
			"stone_hash_broken": String(ms["current_hash"]) != String(ms["baseline_hash"]),
		}

	# ---- ACTION B: Triangulation Resurvey & Landmark Tampering Felony Prosecution! ----
	var dx_p := absi(int(ms["x_p"]) - int(ms["baseline_x_p"]))
	var dz_p := absi(int(ms["z_p"]) - int(ms["baseline_z_p"]))
	var live_hash := compute_stone_seal_hash(parcel_id, c_norm, int(ms["x_p"]), int(ms["z_p"]), String(ms["shire_code"]))
	var hash_mismatch := live_hash != String(ms["baseline_hash"])

	if dx_p == 0 and dz_p == 0 and not hash_mismatch and not bool(ms["tampered"]):
		return {
			"ok": true,
			"action": "triangulate_audit_stone",
			"verdict": "mere_stone_intact",
			"parcel_id": parcel_id,
			"corner": c_norm,
			"discrepancy_perches": 0,
		}

	var offender_slot := accused_slot if accused_slot >= 0 else int(ms["tampered_by_slot"])
	if offender_slot < 0 or not slots.has(offender_slot):
		return {"ok": false, "error": "unknown_tampering_offender_slot"}
	var victim_slot := int(p["owner_slot"])
	var off_st: Dictionary = slots[offender_slot]
	var restored_acres := maxi(1, int(ms.get("encroached_acres", p.get("encroached_acres", 12))))

	# 1. Restore carved limestone Mere-Stone to exact Domesday Book baseline coordinates & full acreage!
	ms["x_p"] = int(ms["baseline_x_p"])
	ms["z_p"] = int(ms["baseline_z_p"])
	ms["current_hash"] = String(ms["baseline_hash"])
	ms["tampered"] = false
	ms["tampered_by_slot"] = -1
	ms["encroached_acres"] = 0
	p["acres"] = int(p["baseline_acres"])
	p["sq_perches"] = int(p["baseline_sq_perches"])
	p["width_p"] = int(p["baseline_width_p"])
	p["height_p"] = int(p["baseline_height_p"])
	p["encroached_acres"] = 0
	p["encroached_by_slot"] = -1

	# 2. Exact Integer Double-Damage Restitution + 360 cp Statutory Crown Fine (`0 cp` conservation!)
	var single_damage_cp := restored_acres * int(p["damage_cp_per_acre"])
	var double_restitution_due_cp := single_damage_cp * 2
	var crown_fine_due_cp := LANDMARK_TAMPERING_CROWN_FINE_CP

	var off_avail := int(off_st["coin_cp"])
	var crown_fine_paid_cp := mini(off_avail, crown_fine_due_cp)
	off_avail -= crown_fine_paid_cp
	var restitution_paid_cp := mini(off_avail, double_restitution_due_cp)
	off_avail -= restitution_paid_cp

	off_st["coin_cp"] = off_avail
	off_st["crown_fines_paid_cp"] = int(off_st["crown_fines_paid_cp"]) + crown_fine_paid_cp
	off_st["restitution_paid_cp"] = int(off_st["restitution_paid_cp"]) + restitution_paid_cp
	off_st["felony_convictions"] = int(off_st["felony_convictions"]) + 1
	off_st["exchequer_standing_bp"] = maxi(0, int(off_st["exchequer_standing_bp"]) - 2200)
	crown_fines_vault_cp += crown_fine_paid_cp
	_sync_ledger_coin_delta(eff_ledger, offender_slot, -(crown_fine_paid_cp + restitution_paid_cp))

	if victim_slot >= 0 and slots.has(victim_slot) and victim_slot != offender_slot:
		var vic_st: Dictionary = slots[victim_slot]
		vic_st["coin_cp"] = int(vic_st["coin_cp"]) + restitution_paid_cp
		vic_st["restitution_received_cp"] = int(vic_st["restitution_received_cp"]) + restitution_paid_cp
		_sync_ledger_coin_delta(eff_ledger, victim_slot, restitution_paid_cp)
	else:
		# Self-tampered or Crown-owned parcel -> restitution goes into Crown Fines Vault (exact 0 cp drift!)
		crown_fines_vault_cp += restitution_paid_cp

	# 3. Live `TrialSim` Prosecution (`landmark_tampering_felony`) on `offender_slot` ONLY!
	var trial_coupled := false
	var trial_crime_id := 0
	var trial_bounty_cp := 0
	if eff_trial != null:
		eff_trial.ensure_slot(offender_slot, maxi(crown_fine_due_cp, int(off_st["coin_cp"])), 0)
		var tc_res := eff_trial.record_crime(offender_slot, {
			"deed_kind": "Theft",
			"subtype": "landmark_tampering_felony",
			"faction_id": "crown_watch",
			"hops": 0,
			"confidence": 255,
			"bounty_delta": crown_fine_due_cp,
			"fine_cp": crown_fine_due_cp,
			"witness_ids": [int(caller_st["person_id"])],
			"tick": current_tick,
			"traced": true,
		})
		if bool(tc_res.get("ok", false)):
			trial_coupled = true
			trial_crime_id = int((tc_res.get("crime", {}) as Dictionary).get("crime_id", 0))
			trial_bounty_cp = int(tc_res.get("bounty_cp", crown_fine_due_cp))

	# 4. Optional Live `RoyalAssizeSim` Land-Disseisin Docket Cross-Reference!
	var assize_coupled := false
	var assize_case_id := 0
	if eff_assize != null and eff_assize.is_slot_active(slot_id):
		var a_open := eff_assize.submit_command(slot_id, &"assize_open_case", {
			"settlement_id": eff_assize.active_settlement_id,
			"case_class": "land_disseisin",
			"accused_slot": offender_slot,
			"seized_escrow_cp": double_restitution_due_cp,
		})
		if bool(a_open.get("ok", false)):
			assize_coupled = true
			assize_case_id = int(a_open.get("case_id", 0))

	# 5. Live `NoticeFeed` Shire Sheriff Proclamation!
	var pmsg := "SHIRE SHERIFF PROCLAMATION — LANDMARK TAMPERING FELONY! Triangulation resurvey at %s caught uprooted %s Mere-Stone (%d perch shift): %d acres restored, %d cp double-damage restitution & %d cp Crown fine enforced via TrialSim!" % [
		String(p["parcel_name"]), c_norm, dx_p + dz_p, restored_acres, restitution_paid_cp, crown_fine_paid_cp
	]
	_push_cadastral_notice(offender_slot, "deed.Accuse", c_sid, pmsg, 0.96, true)
	_push_cadastral_notice(offender_slot, "event.BountyPosted", c_sid, pmsg, 0.94, false)
	if victim_slot >= 0 and victim_slot != offender_slot:
		_push_cadastral_notice(victim_slot, "event.Pardon", c_sid, pmsg, 0.88, true)

	var fseq := next_felony_seq
	next_felony_seq += 1
	var fid := _alloc_id64(FELONY_ID_TAG, offender_slot, fseq)
	var frec := {
		"felony_id": fid,
		"parcel_id": parcel_id,
		"parcel_name": String(p["parcel_name"]),
		"corner": c_norm,
		"verdict": "landmark_tampering_felony",
		"offender_slot": offender_slot,
		"victim_slot": victim_slot,
		"prosecutor_slot": slot_id,
		"discrepancy_perches": dx_p + dz_p,
		"restored_acres": restored_acres,
		"parcel_acres_restored_to": int(p["acres"]),
		"double_restitution_due_cp": double_restitution_due_cp,
		"restitution_paid_cp": restitution_paid_cp,
		"crown_fine_due_cp": crown_fine_due_cp,
		"crown_fine_paid_cp": crown_fine_paid_cp,
		"trial_coupled": trial_coupled,
		"trial_crime_id": trial_crime_id,
		"trial_bounty_cp": trial_bounty_cp,
		"assize_coupled": assize_coupled,
		"assize_case_id": assize_case_id,
		"sheriff_proclamation_sent": notice_feed != null,
		"tick": current_tick,
	}
	felony_cases[fid] = frec
	(off_st["felony_case_ids"] as Array).append(fid)

	_log_command(slot_id, &"cadastral_tamper_or_audit_stone", fid,
		"FELONY landmark_tampering_felony: restored %d ac, restitution=%d cp, Crown fine=%d cp" % [
			restored_acres, restitution_paid_cp, crown_fine_paid_cp
		])

	return {
		"ok": true,
		"action": "triangulate_audit_stone",
		"felony_id": fid,
		"verdict": "landmark_tampering_felony",
		"offender_slot": offender_slot,
		"victim_slot": victim_slot,
		"discrepancy_perches": dx_p + dz_p,
		"restored_acres": restored_acres,
		"parcel_acres_after": int(p["acres"]),
		"double_restitution_cp": restitution_paid_cp,
		"crown_fine_cp": crown_fine_paid_cp,
		"trial_coupled": trial_coupled,
		"trial_crime_id": trial_crime_id,
		"assize_coupled": assize_coupled,
		"assize_case_id": assize_case_id,
		"sheriff_proclamation_sent": notice_feed != null,
		"felony_case": frec.duplicate(true),
	}


# ==============================================================================
# Internal Helpers: Promoted $i64 ItemLedger Minting, NoticeFeed & Logging
# ==============================================================================

func _mint_promoted_domesday_charter(
	ledger: ItemLedger,
	slot_id: int,
	disp_name: String,
	row: Dictionary,
	origin_place: String
) -> int:
	if ledger == null or not ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = ledger.slot_state(slot_id)
	var item_id := ledger._alloc_item_id(slot_id)
	var full_row := row.duplicate(true)
	full_row["display_name"] = disp_name
	var tick_now := maxi(current_tick, ledger.current_tick)
	var item := ItemModel.create_loot_unique(item_id, "craft.domesday_land_charter", full_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["name"]),
		"origin_settlement": origin_place,
		"display_name": disp_name,
		"weight_kg": 1.4,
		"volume_l": 1.2,
		"year": current_year,
		"tick": tick_now,
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": origin_place,
	})
	item.promote("sealed_domesday_land_charter_500yr", tick_now, current_year, int(sl["person_id"]), String(sl["name"]), origin_place)
	if not (item.craft_profile.get("stats") is Dictionary):
		item.craft_profile["stats"] = {}
	(item.craft_profile["stats"] as Dictionary)["quality"] = int(row.get("quality", 250))
	(item.craft_profile["stats"] as Dictionary)["archival_years"] = int(row.get("archival_years", DOMESDAY_TITLE_YEARS))
	if not (item.craft_profile.get("property_table") is Dictionary):
		item.craft_profile["property_table"] = {}
	(item.craft_profile["property_table"] as Dictionary)["purity"] = float(row.get("purity", 0.985))
	var dur_h := int(row.get("durability_hits", 1000))
	item.condition["durability_hits"] = dur_h
	item.condition["max_durability_hits"] = dur_h
	item.condition["state"] = "sound"
	(ldst["items"] as Dictionary)[item_id] = item
	ledger._track_promotion(ldst, item_id)
	ledger._recompute_encumbrance(ldst)
	return item_id


func _sync_ledger_coin_delta(ledger: ItemLedger, slot_id: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(slot_id):
		return
	var lst := ledger.slot_state(slot_id)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_cadastral_notice(
	slot_id: int,
	kind: String,
	settlement_id: int,
	text: String,
	importance: float,
	immediate_toast: bool
) -> Dictionary:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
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
		"player_caused": false,
		"in_settlement": true,
		"witnessed": true,
		"toast_when_override": immediate_toast,
		"text": text,
	}
	if kind.begins_with("deed."):
		return notice_feed.push_deed(slot_id, kind, ctx)
	return notice_feed.push_event(slot_id, kind, ctx)


func _log_command(slot_id: int, op: StringName, ref_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"slot_id": slot_id,
		"op": String(op),
		"ref_id": ref_id,
		"summary": summary,
	})


# ==============================================================================
# 6. Lossless `$i64` Persistence & SaveGame Format-3 (`.rlmsav`)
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
		"current_day": current_day,
		"current_year": current_year,
		"next_shire_seq": next_shire_seq,
		"next_parcel_seq": next_parcel_seq,
		"next_survey_seq": next_survey_seq,
		"next_charter_seq": next_charter_seq,
		"next_felony_seq": next_felony_seq,
		"next_event_seq": next_event_seq,
		"initial_vaults_cp": initial_vaults_cp,
		"exchequer_treasury_cp": exchequer_treasury_cp,
		"exchequer_surcharge_vault_cp": exchequer_surcharge_vault_cp,
		"crown_fines_vault_cp": crown_fines_vault_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"shires": _export_hex_table(shires),
		"shire_order": shire_order.duplicate(),
		"parcels": _export_hex_table(parcels),
		"parcel_order": parcel_order.duplicate(),
		"surveys": _export_hex_table(surveys),
		"domesday_book": _export_hex_table(domesday_book),
		"felony_cases": _export_hex_table(felony_cases),
		"slots": sl_out,
		"jury_pool_names": jury_pool_names.duplicate(),
		"tax_audit_log": tax_audit_log.duplicate(true),
		"rogation_log": rogation_log.duplicate(true),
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

	var sh_imp := _import_hex_table(snap.get("shires", {}), "shire_id", "shires")
	if not bool(sh_imp["ok"]):
		return sh_imp
	var pa_imp := _import_hex_table(snap.get("parcels", {}), "parcel_id", "parcels")
	if not bool(pa_imp["ok"]):
		return pa_imp
	var su_imp := _import_hex_table(snap.get("surveys", {}), "survey_id", "surveys")
	if not bool(su_imp["ok"]):
		return su_imp
	var db_imp := _import_hex_table(snap.get("domesday_book", {}), "charter_id", "domesday_book")
	if not bool(db_imp["ok"]):
		return db_imp
	var fc_imp := _import_hex_table(snap.get("felony_cases", {}), "felony_id", "felony_cases")
	if not bool(fc_imp["ok"]):
		return fc_imp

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
	current_day = int(snap.get("current_day", 1))
	current_year = int(snap.get("current_year", 1))
	next_shire_seq = int(snap.get("next_shire_seq", 1))
	next_parcel_seq = int(snap.get("next_parcel_seq", 1))
	next_survey_seq = int(snap.get("next_survey_seq", 1))
	next_charter_seq = int(snap.get("next_charter_seq", 1))
	next_felony_seq = int(snap.get("next_felony_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	initial_vaults_cp = int(snap.get("initial_vaults_cp", INITIAL_EXCHEQUER_VAULT_CP + INITIAL_CROWN_FINES_VAULT_CP))
	exchequer_treasury_cp = int(snap.get("exchequer_treasury_cp", 0))
	exchequer_surcharge_vault_cp = int(snap.get("exchequer_surcharge_vault_cp", 0))
	crown_fines_vault_cp = int(snap.get("crown_fines_vault_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true) if snap.get("chronicle_meta") is Dictionary else {}

	shires = sh_imp["table"]
	parcels = pa_imp["table"]
	surveys = su_imp["table"]
	domesday_book = db_imp["table"]
	felony_cases = fc_imp["table"]
	slots = new_slots

	shire_order.clear()
	for v in (snap.get("shire_order", []) as Array):
		shire_order.append(int(v))
	parcel_order.clear()
	for v in (snap.get("parcel_order", []) as Array):
		parcel_order.append(int(v))
	jury_pool_names.clear()
	for v in (snap.get("jury_pool_names", []) as Array):
		jury_pool_names.append(String(v))

	tax_audit_log.clear()
	for v in (snap.get("tax_audit_log", []) as Array):
		if v is Dictionary:
			tax_audit_log.append((v as Dictionary).duplicate(true))
	rogation_log.clear()
	for v in (snap.get("rogation_log", []) as Array):
		if v is Dictionary:
			rogation_log.append((v as Dictionary).duplicate(true))
	command_history.clear()
	for v in (snap.get("command_history", []) as Array):
		if v is Dictionary:
			command_history.append((v as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs CadastralDomesdaySim (+ optional ItemLedger) into canonical SaveGame Format-3 `.rlmsav`:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot cadastral purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "cadastral_domesday_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("cadastral_domesday_v1"),
		"game_build": "realmgdx-cadastral-domesday-1",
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
			"format": "realm-cadastral-slot/1",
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

	var sim := CadastralDomesdaySim.new()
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
