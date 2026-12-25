class_name LuthierOrganSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Master Luthiers, Cathedral Pipe-Organ Builders,
## Harpsichords & Acoustic Resonance Craft natively inside `game/crafting/luthiers/`
## for REALM: Living World (`RealmGDX`).
##
## Units (100% deterministic pure integer math — ZERO floats in authoritative sim state!):
##   - `cp`          : copper pence (exact 0 cp drift conservation across all slots, guild & sinks)
##   - `bp`          : basis points (`10000` = `100.00%`)
##   - `cents_milli` : musical pitch error / drift in thousandths of a cent (`1000` = `1.000 cent`)
##   - `mm`          : organ pipe acoustic speaking length in millimeters (`4876 mm` = `16-ft Principal C1`)
##   - `ms`          : hall reverb decay tail RT60 in milliseconds (`1850 ms` = `1.85 s` Cathedral vault)
##   - `dc`          : temperature in deci-°C (`200 dc` = `20.0°C`)
##
## Live Cross-System Integrations:
##   - C++ `Chronicle`: anchors Cremona-style guild towns, Cathedral organ commissions & Noble Salon
##     patrons with 100% Rule-of-Tincture `HeraldryGenerator` guild & patron arms.
##   - `ForestryGlassworksSim`: harvests 10-Year Seasoned Alpine Spruce Tonewood for concert-grade
##     resonance (`>= 9200 bp` acoustic Q!), while green unseasoned spruce warps & splits
##     (**`soundboard_cracked`** negative control!).
##   - `SpatialAcousticsDirector`: verifies vaulted cathedral hall `stone_hall_chapel` reverb tail
##     (`rt60_approx_s = 1.85 s`) matches 16-ft `70/30 Sn-Pb` spotted-metal Principal pipes (`1:2:3:4`
##     harmonic overtone ratios in `mm`, voiced `<= 3c` vs sloppy `> 25c` **`pipe_voicing_sour`**!).
##   - `WeatherClimateSim`: wet storm humidity swells gut strings & organ leather bellows
##     (`pitch_drift_cents > 35c` -> **`instrument_detuned`** until retuned & dehumidified!).
##   - `CathedralMegaprojectSim` & `NoticeFeed`: installing a voiced 16-ft Great Pipe-Organ boosts
##     Cathedral Wonder Prestige by **`+1800 bp`** and proclaims a `NoticeFeed` **Inaugural Organ Recital**!
##   - `TravellingTroupeSim` & `ItemLedger` (`$i64`) & `CraftGuildSim`: promoted `$i64`
##     **Concert Pearwood Lute**, **Gilded Double-Manual Harpsichord**, and **16-Foot Cathedral
##     Pipe-Organ Charter** (`0 cp` drift!) boost live `TravellingTroupeSim` box-office acclaim
##     (`+3500 bp`) and pass `CraftGuildSim` Masterwork Hallmark grading!
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-luthier-organ-sim/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Tonewood Seasoning & Acoustic Q Thresholds (pure fixed-point integers!)
const ALPINE_SEASON_CONCERT_YEARS := 10       # >= 10 years slow-grown seasoned alpine spruce!
const GREEN_WOOD_MAX_YEARS := 2               # <= 2 years unseasoned green timber -> splits!
const CONCERT_RESONANCE_MIN_BP := 9200        # >= 9200 bp acoustic Q for concert acceptance!
const GREEN_WOOD_MOISTURE_MIN_BP := 3200      # >= 32.0% moisture splits soundboard (`soundboard_cracked`)
const SEASONED_WOOD_MOISTURE_MAX_BP := 850    # <= 8.5% equilibrium moisture safe for carving

## 16-Foot Pipe-Organ Spotted-Metal Alloy, Harmonic Lengths (mm) & Pitch Voicing (cents_milli!)
const PIPE_16FT_BASE_MM := 4876               # C1 (32.703 Hz) open Principal 16-foot speaking length
const PIPE_C1_FREQ_MHZ := 32703               # 32.703 Hz in milli-Hz
const SPOTTED_TIN_IDEAL_PCT := 70             # Canonical 70/30 Sn-Pb spotted organ metal
const SPOTTED_TIN_MIN_PCT := 68
const SPOTTED_TIN_MAX_PCT := 74
const VOICING_CONCERT_MAX_CM := 3000          # <= 3.000 cents cathedral master voicing tolerance!
const VOICING_SOUR_REJECT_CM := 25000         # > 25.000 cents -> `pipe_voicing_sour` rejected!
const HUMIDITY_DETUNE_THRESHOLD_CM := 35000   # > 35.000 cents storm drift -> `instrument_detuned`!
const HUMIDITY_STORM_TRIGGER_BP := 7800       # >= 78.0% RH drives gut-string & leather-bellows swelling!
const CATHEDRAL_RT60_IDEAL_MS := 1850         # SpatialAcousticsDirector `stone_hall_chapel` = 1.85 s

## Cross-System Prestige & Acclaim Bonuses (exact integers!)
const CATHEDRAL_ORGAN_PRESTIGE_BP := 1800     # +1800 bp Cathedral Wonder Prestige on 16-ft Organ installation!
const TROUPE_INSTRUMENT_ACCLAIM_BP := 3500    # +3500 bp TravellingTroupeSim box-office & acclaim boost!
const ROYAL_SALON_ACCLAIM_BP := 2200

## Fixed-Point Material, Voicing, Tuning & Patronage Fees (copper pence, exact 0 cp drift!)
const SPRUCE_BILLET_UNIT_CP := 14
const SEASONING_VAULT_CP_PER_YEAR := 6
const STRING_BUILD_FEE_CP := 55
const ORGAN_METAL_BASE_CP := 240
const TUNING_DEHUMIDIFY_FEE_CP := 24
const GUILD_HALLMARK_BONUS_CP := 180

## High-Bit Positive 64-Bit Domain Tags (> 2^53) exercising lossless `$i64` JSON in SaveGame Format-3
const ATELIER_ID_TAG := 0x61 << 56
const WOOD_ID_TAG    := 0x62 << 56
const INST_ID_TAG    := 0x63 << 56
const PIPE_ID_TAG    := 0x64 << 56
const COMM_ID_TAG    := 0x65 << 56
const RECITAL_ID_TAG := 0x66 << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const LUTHIER_COMMANDS := [
	[&"luthier_harvest_and_season_tonewood", CommandOps.Route.SIM, ["atelier_id", "compartment_id", "wood_kind", "billets", "season_years"]],
	[&"luthier_build_string_instrument",     CommandOps.Route.SIM, ["atelier_id", "tonewood_lot_id", "instrument_class", "varnish_coats"]],
	[&"luthier_cast_and_voice_pipe_organ",   CommandOps.Route.SIM, ["atelier_id", "tonewood_lot_id", "tin_pct", "voicing_effort", "cathedral_id"]],
	[&"luthier_tune_and_dehumidify",         CommandOps.Route.SIM, ["atelier_id", "instrument_id", "dehumidify", "tuning_effort"]],
	[&"luthier_deliver_patron_commission",   CommandOps.Route.SIM, ["atelier_id", "instrument_id", "target_kind", "target_id"]],
]

## 3 Tonewood Grades
const WOOD_ORDER: Array[String] = [
	"alpine_spruce",
	"pearwood_heart",
	"flamed_maple",
]

const WOOD_SPECS := {
	"alpine_spruce": {
		"id": "alpine_spruce",
		"label": "High-Altitude Alpine Spruce Tonewood",
		"unit_cp": 14,
		"base_q_bp": 9450,
		"stiffness_bp": 9650,
		"soundboard_grade": true,
	},
	"pearwood_heart": {
		"id": "pearwood_heart",
		"label": "Quarter-Sawn Pearwood Rib Stock",
		"unit_cp": 12,
		"base_q_bp": 8850,
		"stiffness_bp": 9000,
		"soundboard_grade": false,
	},
	"flamed_maple": {
		"id": "flamed_maple",
		"label": "Flamed Balkan Viol Maple",
		"unit_cp": 15,
		"base_q_bp": 9100,
		"stiffness_bp": 9200,
		"soundboard_grade": false,
	},
}

## 4 Concert Instrument Classes
const INSTRUMENT_ORDER: Array[String] = [
	"pearwood_lute",
	"bowed_viol_da_gamba",
	"double_manual_harpsichord",
	"cathedral_pipe_organ_16ft",
]

const INSTRUMENT_SPECS := {
	"pearwood_lute": {
		"id": "pearwood_lute",
		"label": "Concert Pearwood Lute",
		"ledger_kind": "luthier_concert_pearwood_lute",
		"billets_needed": 2,
		"craft_fee_cp": 55,
		"commission_base_cp": 540,
		"humidity_sens_bp": 10000,  # Gut strings strongly sensitive to wet storm damp!
		"weight_kg": 1.60,
		"volume_l": 14.0,
		"diorama_id": "master_luthiers_tonewood_bench",
	},
	"bowed_viol_da_gamba": {
		"id": "bowed_viol_da_gamba",
		"label": "Concert Bowed Viol da Gamba",
		"ledger_kind": "luthier_viol_da_gamba",
		"billets_needed": 3,
		"craft_fee_cp": 72,
		"commission_base_cp": 640,
		"humidity_sens_bp": 9600,
		"weight_kg": 2.35,
		"volume_l": 22.0,
		"diorama_id": "master_luthiers_tonewood_bench",
	},
	"double_manual_harpsichord": {
		"id": "double_manual_harpsichord",
		"label": "Gilded Double-Manual Harpsichord",
		"ledger_kind": "luthier_double_manual_harpsichord",
		"billets_needed": 5,
		"craft_fee_cp": 145,
		"commission_base_cp": 1280,
		"humidity_sens_bp": 9200,   # Soundboard & brass/quill action drift in storm humidity!
		"weight_kg": 64.0,
		"volume_l": 420.0,
		"diorama_id": "gilded_harpsichord_salon_atelier",
	},
	"cathedral_pipe_organ_16ft": {
		"id": "cathedral_pipe_organ_16ft",
		"label": "16-Foot Cathedral Great Pipe-Organ Charter",
		"ledger_kind": "luthier_cathedral_pipe_organ_charter",
		"billets_needed": 8,
		"craft_fee_cp": 240,
		"commission_base_cp": 2600,
		"humidity_sens_bp": 8800,   # Leather wind-bellows & flue pitch shift in damp storm air!
		"weight_kg": 1.25,
		"volume_l": 2.4,
		"diorama_id": "cathedral_great_pipe_organ_loft",
	},
}

const VALID_VOICING_EFFORTS: Array[String] = [
	"master_voicing",
	"standard_voicing",
	"rushed_sloppy",
]

const VALID_TUNING_EFFORTS: Array[String] = [
	"master_tune",
	"quick_tune",
]

const VALID_TARGET_KINDS: Array[String] = [
	"cathedral",
	"troupe",
	"royal_salon",
]

## Authoritative Pure-Integer Simulation State (ZERO floats! Losslessly persisted via export_state_dict)
var world_seed: int = 8401
var current_tick: int = 1440
var current_year: int = 116
var current_day: int = 1

var next_atelier_seq: int = 1
var next_wood_seq: int = 1
var next_inst_seq: int = 1
var next_pipe_seq: int = 1
var next_comm_seq: int = 1
var next_recital_seq: int = 1
var next_event_seq: int = 1

var guild_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"atelier_count": 0,
	"cathedral_commission_count": 0,
	"salon_patron_count": 0,
	"realm_count": 0,
}

var ateliers: Dictionary = {}              # int ($i64) atelier_id -> Cremona-Style Guild Town Atelier
var atelier_order: Array[int] = []         # Deterministic ordered atelier IDs
var chronicle_realms: Array[Dictionary] = []# Live Chronicle realms + 100% RoT HeraldryGenerator arms
var salon_patrons: Array[Dictionary] = []  # Live Noble Salon Patrons & Cathedral Deans from Chronicle
var tonewood_lots: Dictionary = {}         # int ($i64) tonewood_lot_id -> Tonewood Seasoning Lot
var instruments: Dictionary = {}           # int ($i64) instrument_id -> Built Instrument / Organ Record
var pipe_ranks: Dictionary = {}            # int ($i64) pipe_rank_id -> 16-ft Spotted-Metal Pipe Rank Physics
var commissions: Dictionary = {}           # int ($i64) commission_id -> Completed Delivery Record
var recitals: Array[Dictionary] = []       # Inaugural Cathedral Organ Recital & Salon Debut Log
var slots: Dictionary = {}                 # int player_slot -> Strictly Isolated Per-Slot Luthier State
var defect_log: Array[Dictionary] = []     # Cracked soundboards, sour voicings & storm detuning events
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References
var forestry_sim: ForestryGlassworksSim = null
var weather_sim: WeatherClimateSim = null
var cathedral_sim: CathedralMegaprojectSim = null
var troupe_sim: TravellingTroupeSim = null
var acoustics_director: SpatialAcousticsDirector = null
var item_ledger: ItemLedger = null
var guild_sim: CraftGuildSim = null
var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 8401, p_tick: int = 1440, p_year: int = 116) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in LUTHIER_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


# ===================================================================== Live Cross-System Attachments

func attach_forestry_sim(sim: ForestryGlassworksSim) -> void:
	forestry_sim = sim


func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_cathedral_sim(sim: CathedralMegaprojectSim) -> void:
	cathedral_sim = sim


func attach_troupe_sim(sim: TravellingTroupeSim) -> void:
	troupe_sim = sim


func attach_acoustics_director(director: SpatialAcousticsDirector) -> void:
	acoustics_director = director


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


func attach_guild_sim(guild: CraftGuildSim) -> void:
	guild_sim = guild


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ===================================================================== Integer Helpers & Lossless $i64 Allocators

static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot <= MAX_SLOT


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


func _alloc_atelier_id(chronicle_sid: int) -> int:
	var seq := next_atelier_seq
	next_atelier_seq += 1
	var mix := RealmRng.draw_u64(world_seed, chronicle_sid ^ (seq * 65537), RealmRng.STREAM_WG_SITE_FOUNDING, seq, 0)
	return ATELIER_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_wood_id(player_slot: int, atelier_id: int) -> int:
	var seq := next_wood_seq
	next_wood_seq += 1
	var mix := RealmRng.draw_u64(world_seed, atelier_id ^ (player_slot * 131071 + seq), RealmRng.STREAM_WG_RESOURCES, seq, current_tick)
	return WOOD_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_inst_id(player_slot: int, atelier_id: int) -> int:
	var seq := next_inst_seq
	next_inst_seq += 1
	var mix := RealmRng.draw_u64(world_seed, atelier_id ^ (player_slot * 99991 + seq), RealmRng.STREAM_CRF_PROFILE, seq, current_tick)
	return INST_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_pipe_id(player_slot: int, inst_id: int) -> int:
	var seq := next_pipe_seq
	next_pipe_seq += 1
	var mix := RealmRng.draw_u64(world_seed, inst_id ^ (player_slot * 7919 + seq), RealmRng.STREAM_CRF_VARIANCE, seq, current_tick)
	return PIPE_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_comm_id(player_slot: int, inst_id: int) -> int:
	var seq := next_comm_seq
	next_comm_seq += 1
	var mix := RealmRng.draw_u64(world_seed, inst_id ^ (player_slot * 49999 + seq), RealmRng.STREAM_ECO_TRADE, seq, current_tick)
	return COMM_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_recital_id(player_slot: int, comm_id: int) -> int:
	var seq := next_recital_seq
	next_recital_seq += 1
	var mix := RealmRng.draw_u64(world_seed, comm_id ^ (player_slot * 104729 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq, current_tick)
	return RECITAL_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


# ===================================================================== Pure Fixed-Point Acoustic Physics & Showcase Curves

## Computes exact fixed-point 16-Foot Organ Principal harmonic overtone pipe speaking lengths (mm)
## matching exact `1 : 2 : 3 : 4` harmonic overtone ratios (`L_n = L_1 / n`, `f_n = n * f_1`)!
@warning_ignore("integer_division")
static func compute_harmonic_pipe_rank(base_len_mm: int = PIPE_16FT_BASE_MM) -> Array[Dictionary]:
	var bmm := maxi(1200, base_len_mm)
	var specs := [
		{"harmonic": 1, "foot_label": "16'", "rank_name": "16-ft Principal (C1)",    "note": "C1"},
		{"harmonic": 2, "foot_label": "8'",  "rank_name": "8-ft Octave (C2)",        "note": "C2"},
		{"harmonic": 3, "foot_label": "5-1/3'", "rank_name": "5-1/3-ft Quint (G2)",     "note": "G2"},
		{"harmonic": 4, "foot_label": "4'",  "rank_name": "4-ft Superoctave (C3)",   "note": "C3"},
	]
	var out: Array[Dictionary] = []
	for sp: Dictionary in specs:
		var n := int(sp["harmonic"])
		var len_mm := bmm / n
		var freq_mhz := PIPE_C1_FREQ_MHZ * n
		# Ratio check in bp: (base_len_mm * 10000) / (len_mm * n) should be ~10000 bp (exact 1:n!)
		var ratio_accuracy_bp := (bmm * BPS_MAX) / maxi(1, len_mm * n)
		out.append({
			"harmonic": n,
			"foot_label": String(sp["foot_label"]),
			"rank_name": String(sp["rank_name"]),
			"note": String(sp["note"]),
			"length_mm": len_mm,
			"freq_mhz": freq_mhz,
			"ratio_label": "1:%d" % n,
			"ratio_accuracy_bp": ratio_accuracy_bp,
		})
	return out


## Pure fixed-point Tonewood Seasoning Curve (`0..12 years`) mapping Alpine Spruce seasoning years
## to equilibrium moisture (bp), acoustic resonance Q (bp), and crack risk (for Panel 4 chart!).
@warning_ignore("integer_division")
static func sample_tonewood_seasoning_curve() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for yrs: int in [0, 1, 2, 4, 6, 8, 10, 12]:
		var moisture_bp := clampi(4400 - yrs * 365, 720, 4400)
		var q_bp := clampi(6200 + yrs * 335, 6200, 9680)
		if yrs >= ALPINE_SEASON_CONCERT_YEARS:
			q_bp = maxi(q_bp, 9450)
		out.append({
			"years": yrs,
			"moisture_bp": moisture_bp,
			"acoustic_q_bp": q_bp,
			"cracks_on_carve": yrs <= GREEN_WOOD_MAX_YEARS,
			"concert_grade": q_bp >= CONCERT_RESONANCE_MIN_BP and yrs >= ALPINE_SEASON_CONCERT_YEARS,
		})
	return out


## Pure fixed-point Humidity & Storm Pitch Drift Curve (`35%..95% RH`) showing gut-string / bellows
## pitch drift in `cents_milli` vs the `35.0c` `instrument_detuned` threshold (for Panel 4 chart!).
@warning_ignore("integer_division")
static func sample_humidity_drift_curve() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rh_pct: int in [35, 45, 55, 65, 75, 85, 92, 95]:
		var rh_bp := rh_pct * 100
		var delta_rh := maxi(0, rh_bp - 5000)
		# Gut strings & sheepskin bellows swell super-linearly above 75% storm humidity!
		var drift_cm := (delta_rh * 4) + ((maxi(0, rh_bp - 7000) * maxi(0, rh_bp - 7000)) / 180)
		drift_cm = clampi(drift_cm, 600, 56000)
		out.append({
			"rh_pct": rh_pct,
			"rh_bp": rh_bp,
			"drift_cents_milli": drift_cm,
			"detuned": drift_cm > HUMIDITY_DETUNE_THRESHOLD_CM,
		})
	return out


# ===================================================================== Player Slot Lifecycle & Zero-Drift Accounting

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 6000,
	culture_id: String = "imperial"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Luthier_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "imperial"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"tonewood_lot_ids": [],           # Array[int] ($i64)
		"instrument_ids": [],             # Array[int] ($i64)
		"pipe_rank_ids": [],              # Array[int] ($i64)
		"commission_ids": [],             # Array[int] ($i64)
		"promoted_ledger_ids": [],        # Array[int] ($i64)
		"hallmarked_item_ids": [],        # Array[int] ($i64)
		"cracked_soundboards": 0,
		"sour_voicings": 0,
		"storm_detunes": 0,
		"retunes_completed": 0,
		"organs_installed": 0,
		"troupe_commissions": 0,
		"salon_commissions": 0,
		"cathedral_prestige_added_bp": 0,
		"troupe_acclaim_added_bp": 0,
		"guild_prestige": 0,
		"gross_revenue_cp": 0,
		"net_revenue_cp": 0,
		"guild_excise_paid_cp": 0,
		"vendor_spent_cp": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "name": clean_name}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_atelier(atelier_id: int) -> Dictionary:
	if not ateliers.has(atelier_id):
		return {}
	return (ateliers[atelier_id] as Dictionary).duplicate(true)


func list_atelier_ids() -> Array[int]:
	return atelier_order.duplicate()


func get_instrument(instrument_id: int) -> Dictionary:
	if not instruments.has(instrument_id):
		return {}
	return (instruments[instrument_id] as Dictionary).duplicate(true)


func get_chronicle_realm(realm_index: int) -> Dictionary:
	if chronicle_realms.is_empty():
		return {}
	return (chronicle_realms[posmod(realm_index, chronicle_realms.size())] as Dictionary).duplicate(true)


## Verifies exact copper-pence conservation across ALL slots + Guild Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current := 0
	var sum_gross := 0
	var sum_excise := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current += int(st["coin_cp"])
		sum_gross += int(st["gross_revenue_cp"])
		sum_excise += int(st["guild_excise_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current + guild_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_revenue_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0 and sum_excise == guild_treasury_cp and sum_vendor == vendor_sink_cp and sum_gross == total_gross_revenue_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	p_forestry: ForestryGlassworksSim = null,
	p_weather: WeatherClimateSim = null,
	p_cathedral: CathedralMegaprojectSim = null,
	p_troupe: TravellingTroupeSim = null,
	p_acoustics: SpatialAcousticsDirector = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, p_forestry, p_weather, p_cathedral, p_troupe, p_acoustics, p_ledger)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	p_forestry: ForestryGlassworksSim = null,
	p_weather: WeatherClimateSim = null,
	p_cathedral: CathedralMegaprojectSim = null,
	p_troupe: TravellingTroupeSim = null,
	p_acoustics: SpatialAcousticsDirector = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var eff_forestry := p_forestry if p_forestry != null else forestry_sim
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_cathedral := p_cathedral if p_cathedral != null else cathedral_sim
	var eff_troupe := p_troupe if p_troupe != null else troupe_sim
	var eff_acoustics := p_acoustics if p_acoustics != null else acoustics_director
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	match op:
		&"luthier_harvest_and_season_tonewood":
			return harvest_and_season_tonewood(
				player_slot,
				int(args["atelier_id"]),
				int(args["compartment_id"]),
				String(args["wood_kind"]),
				int(args["billets"]),
				int(args["season_years"]),
				eff_forestry,
				eff_ledger
			)
		&"luthier_build_string_instrument":
			return build_string_instrument(
				player_slot,
				int(args["atelier_id"]),
				int(args["tonewood_lot_id"]),
				String(args["instrument_class"]),
				int(args["varnish_coats"]),
				String(args.get("custom_name", "")),
				eff_ledger
			)
		&"luthier_cast_and_voice_pipe_organ":
			return cast_and_voice_pipe_organ(
				player_slot,
				int(args["atelier_id"]),
				int(args["tonewood_lot_id"]),
				int(args["tin_pct"]),
				String(args["voicing_effort"]),
				int(args["cathedral_id"]),
				eff_acoustics,
				eff_cathedral,
				eff_ledger,
				String(args.get("custom_name", ""))
			)
		&"luthier_tune_and_dehumidify":
			return tune_and_dehumidify(
				player_slot,
				int(args["atelier_id"]),
				int(args["instrument_id"]),
				bool(args["dehumidify"]),
				String(args["tuning_effort"]),
				eff_weather,
				eff_ledger
			)
		&"luthier_deliver_patron_commission":
			return deliver_patron_commission(
				player_slot,
				int(args["atelier_id"]),
				int(args["instrument_id"]),
				String(args["target_kind"]),
				int(args["target_id"]),
				eff_cathedral,
				eff_troupe,
				eff_ledger
			)
		_:
			return {"ok": false, "error": "unknown_luthier_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Guild Towns, Cathedrals & Patrons

## Anchors Cremona-style Luthier Guild Towns, Cathedral Organ Commissions & Noble Salon Patrons
## directly from a live C++ `Chronicle` GDExtension world with 100% RoT `HeraldryGenerator` arms!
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
				if sv is Dictionary:
					raw_setls.append(sv as Dictionary)
	if raw_setls.is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}
	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a.get("population", a.get("pop", 0)))
		var pb := int(b.get("population", b.get("pop", 0)))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	var realm_map := {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					var rd: Dictionary = rv
					realm_map[int(rd.get("id", 0))] = rd
	elif chronicle.has_method(&"get_factions"):
		var fv_arr: Variant = chronicle.call(&"get_factions")
		if fv_arr is Array:
			for fv in (fv_arr as Array):
				if fv is Dictionary:
					var fd: Dictionary = fv
					realm_map[int(fd.get("id", 0))] = fd

	chronicle_realms.clear()
	var seen_realms := {}
	for sd: Dictionary in raw_setls:
		var rid := int(sd.get("owner", 1))
		if rid == 0:
			rid = 1
		if seen_realms.has(rid):
			continue
		seen_realms[rid] = true
		var rdict: Dictionary = realm_map.get(rid, {})
		var rname := String(rdict.get("name", "Duchy of %s" % String(sd.get("name", "Cremona"))))
		var cult := String(rdict.get("culture", sd.get("culture", "imperial"))).to_lower()
		if cult == "":
			cult = "imperial"
		var arms := HeraldryGenerator.generate_arms(world_seed, rid ^ 0x61C9, cult, {
			"entity_name": rname,
			"data_dir": data_dir,
		})
		var val := HeraldryGenerator.validate_arms(arms)
		chronicle_realms.append({
			"realm_id": rid,
			"realm_name": rname,
			"culture_id": cult,
			"arms": arms,
			"blazon": String(arms.get("blazon", HeraldryGenerator.format_blazon(arms))),
			"arms_hash": String(arms.get("arms_hash", HeraldryGenerator.arms_digest(arms))),
			"rule_of_tincture_ok": bool(val.get("rule_of_tincture_ok", false)),
		})
	chronicle_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["realm_id"]) < int(b["realm_id"]))

	# Index Noble Salon Patrons & Cathedral Commission Deans from Chronicle notables
	salon_patrons.clear()
	if chronicle.has_method(&"get_notables"):
		var nv_arr: Variant = chronicle.call(&"get_notables", 24)
		if nv_arr is Array:
			var s_nots: Array[Dictionary] = []
			for nv in (nv_arr as Array):
				if nv is Dictionary and (nv as Dictionary).has("id"):
					s_nots.append(nv as Dictionary)
			s_nots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
			for ni in range(mini(6, s_nots.size())):
				var nd: Dictionary = s_nots[ni]
				var nid := int(nd["id"])
				var pname := String(nd.get("name", "Patron %d" % (ni + 1))).strip_edges()
				if pname == "":
					pname = "Patron %d" % (ni + 1)
				var rr := get_chronicle_realm(ni)
				salon_patrons.append({
					"patron_id": nid,
					"patron_name": pname,
					"role": String(nd.get("role", "noble")),
					"realm_id": int(nd.get("liege", int(rr.get("realm_id", 1)))),
					"realm_name": String(rr.get("realm_name", "Royal Court")),
					"preferred_instrument": "double_manual_harpsichord" if (ni % 2 == 0) else "pearwood_lute",
					"salon_prestige_bp": 7400 + ni * 150,
				})
	if salon_patrons.is_empty():
		for ri in range(mini(3, maxi(1, chronicle_realms.size()))):
			var rr := get_chronicle_realm(ri)
			salon_patrons.append({
				"patron_id": 7100 + ri,
				"patron_name": "Margrave of %s" % String(rr.get("realm_name", "Cremona")),
				"role": "noble",
				"realm_id": int(rr.get("realm_id", ri + 1)),
				"realm_name": String(rr.get("realm_name", "Cremona")),
				"preferred_instrument": "double_manual_harpsichord",
				"salon_prestige_bp": 7600,
			})

	ateliers.clear()
	atelier_order.clear()
	var cath_comm_cnt := 0
	var cap := mini(raw_setls.size(), 6)
	for i in range(cap):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", i + 1))
		var sname := String(sd.get("name", "Cremona_%d" % sid))
		var tier := clampi(int(sd.get("tier", 1)), 0, 4)
		var pop := maxi(120, int(sd.get("population", sd.get("pop", 280))))
		var rid := int(sd.get("owner", 1))
		if rid == 0:
			rid = 1
		var realm_rec := get_chronicle_realm(i)
		for rr: Dictionary in chronicle_realms:
			if int(rr["realm_id"]) == rid:
				realm_rec = rr
				break

		var has_cathedral_comm := (i == 0) or (tier >= 2) or (i % 2 == 0)
		if has_cathedral_comm:
			cath_comm_cnt += 1
		var idx_jitter := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_ECO_PRICE, 81 + i, 0, -400, 800)
		var acoustic_prestige_bp := clampi(10500 + tier * 450 + (750 if has_cathedral_comm else 0) + idx_jitter, 9400, 14800)
		var guild_excise_bp := clampi(600 + tier * 50, 500, 1000)

		var aid := _alloc_atelier_id(sid)
		ateliers[aid] = {
			"atelier_id": aid,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"guild_town_name": "%s Cremona-Style Luthiers & Organ Guild" % sname,
			"tier": tier,
			"population": pop,
			"realm_id": rid,
			"realm_name": String(realm_rec.get("realm_name", "Realm of %s" % sname)),
			"culture_id": String(realm_rec.get("culture_id", "imperial")),
			"arms": (realm_rec.get("arms", {}) as Dictionary).duplicate(true),
			"blazon": String(realm_rec.get("blazon", "")),
			"has_cathedral_commission": has_cathedral_comm,
			"acoustic_prestige_bp": acoustic_prestige_bp,
			"guild_excise_bp": guild_excise_bp,
			"instruments_built": 0,
			"organs_voiced": 0,
			"recitals_held": 0,
		}
		atelier_order.append(aid)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"atelier_count": atelier_order.size(),
		"cathedral_commission_count": cath_comm_cnt,
		"salon_patron_count": salon_patrons.size(),
		"realm_count": chronicle_realms.size(),
	}
	return {
		"ok": true,
		"atelier_count": atelier_order.size(),
		"cathedral_commission_count": cath_comm_cnt,
		"salon_patron_count": salon_patrons.size(),
		"realm_count": chronicle_realms.size(),
		"chronicle_state_hash": c_hash,
	}


# ===================================================================== 2. Tonewood Harvesting & 10-Year Seasoning (`ForestryGlassworksSim`)

@warning_ignore("integer_division")
func harvest_and_season_tonewood(
	player_slot: int,
	atelier_id: int,
	compartment_id: int,
	wood_kind: String,
	billets: int,
	season_years: int,
	p_forestry: ForestryGlassworksSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not ateliers.has(atelier_id):
		return {"ok": false, "error": "unknown_atelier_id"}
	var wkind := wood_kind.strip_edges().to_lower()
	if not WOOD_SPECS.has(wkind):
		return {"ok": false, "error": "unknown_wood_kind:%s" % wood_kind}
	if billets <= 0 or billets > 40:
		return {"ok": false, "error": "invalid_billet_count"}
	if season_years < 0 or season_years > 25:
		return {"ok": false, "error": "invalid_season_years"}

	var eff_forestry := p_forestry if p_forestry != null else forestry_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var wspec: Dictionary = WOOD_SPECS[wkind]
	var st: Dictionary = slots[player_slot]
	var at: Dictionary = ateliers[atelier_id]

	# Live ForestryGlassworksSim coupling: query compartment canopy, biome & timber index!
	var forestry_linked := false
	var woodland_name := "High Alpine Spruce Stand"
	var forestry_canopy_bp := 8600
	var forestry_biome := "pine_upland"
	var timber_idx_bp := BPS_MAX
	var resolved_comp_id := compartment_id

	if eff_forestry != null and not eff_forestry.compartments.is_empty():
		if resolved_comp_id == 0 or not eff_forestry.compartments.has(resolved_comp_id):
			var cids := eff_forestry.compartment_order
			if not cids.is_empty():
				# Prefer high-altitude pine_upland / taiga compartment when available
				resolved_comp_id = cids[0]
				for cid: int in cids:
					var cd: Dictionary = eff_forestry.compartments[cid]
					var cb := String(cd.get("biome_id", ""))
					if cb == "pine_upland" or cb == "taiga":
						resolved_comp_id = cid
						break
		if eff_forestry.compartments.has(resolved_comp_id):
			var comp: Dictionary = eff_forestry.compartments[resolved_comp_id]
			forestry_linked = true
			woodland_name = String(comp.get("woodland_name", woodland_name))
			forestry_canopy_bp = int(comp.get("canopy_bp", 8600))
			forestry_biome = String(comp.get("biome_id", "pine_upland"))
			timber_idx_bp = int(comp.get("timber_index_bp", BPS_MAX))

	var base_unit_cp := (int(wspec["unit_cp"]) * clampi(timber_idx_bp, 8500, 14000)) / BPS_MAX
	var total_cost_cp := base_unit_cp * billets + season_years * SEASONING_VAULT_CP_PER_YEAR
	if int(st["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_tonewood", "required_cp": total_cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - total_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost_cp
	vendor_sink_cp += total_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -total_cost_cp)

	current_tick += 120 + season_years * 15
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Pure fixed-point tonewood moisture & acoustic Q potential:
	# 10+ year slow-grown alpine spruce hits <= 800 bp MC & >= 9450 bp Q potential!
	# Unseasoned green wood (<= 2 years) stays >= 3400 bp MC -> cracks on soundboard carving!
	var moisture_bp := clampi(4400 - season_years * 365, 720, 4400)
	var canopy_bonus_bp := 180 if forestry_canopy_bp >= 7500 else -250
	var raw_q_bp := int(wspec["base_q_bp"]) - maxi(0, (ALPINE_SEASON_CONCERT_YEARS - season_years) * 280) + canopy_bonus_bp
	if wkind == "alpine_spruce" and season_years >= ALPINE_SEASON_CONCERT_YEARS:
		raw_q_bp = clampi(raw_q_bp, 9380, 9820)
	else:
		raw_q_bp = clampi(raw_q_bp, 6100, 9350)

	var is_green := season_years <= GREEN_WOOD_MAX_YEARS or moisture_bp >= GREEN_WOOD_MOISTURE_MIN_BP
	var concert_grade := (wkind == "alpine_spruce") and season_years >= ALPINE_SEASON_CONCERT_YEARS and moisture_bp <= SEASONED_WOOD_MOISTURE_MAX_BP and raw_q_bp >= CONCERT_RESONANCE_MIN_BP

	var lot_id := _alloc_wood_id(player_slot, atelier_id)
	var rec := {
		"tonewood_lot_id": lot_id,
		"owner_slot": player_slot,
		"atelier_id": atelier_id,
		"compartment_id": resolved_comp_id,
		"forestry_linked": forestry_linked,
		"woodland_name": woodland_name,
		"forestry_biome": forestry_biome,
		"forestry_canopy_bp": forestry_canopy_bp,
		"wood_kind": wkind,
		"label": String(wspec["label"]),
		"billets_initial": billets,
		"billets_available": billets,
		"season_years": season_years,
		"moisture_bp": moisture_bp,
		"acoustic_q_potential_bp": raw_q_bp,
		"is_green_unseasoned": is_green,
		"concert_grade": concert_grade,
		"cost_cp": total_cost_cp,
		"created_tick": current_tick,
	}
	tonewood_lots[lot_id] = rec
	(st["tonewood_lot_ids"] as Array).append(lot_id)

	_log_command(player_slot, &"luthier_harvest_and_season_tonewood", lot_id,
		"Seasoned %d %s billets (%dy, MC=%d bp, Q=%d bp, forestry=%s)" % [
			billets, wkind, season_years, moisture_bp, raw_q_bp, str(forestry_linked)
		])
	if concert_grade:
		_push_luthier_notice(player_slot, "event.Crafted", int(at["chronicle_settlement_id"]),
			"10-YEAR SEASONED ALPINE SPRUCE ready from %s (%d billets, MC %d.%02d%%, Q=%d bp)!" % [
				woodland_name, billets, moisture_bp / 100, moisture_bp % 100, raw_q_bp
			], 0.72, false)

	return {
		"ok": true,
		"tonewood_lot_id": lot_id,
		"forestry_linked": forestry_linked,
		"compartment_id": resolved_comp_id,
		"woodland_name": woodland_name,
		"wood_kind": wkind,
		"billets_available": billets,
		"season_years": season_years,
		"moisture_bp": moisture_bp,
		"acoustic_q_potential_bp": raw_q_bp,
		"is_green_unseasoned": is_green,
		"concert_grade": concert_grade,
		"cost_cp": total_cost_cp,
		"lot": rec.duplicate(true),
	}


# ===================================================================== 3. String & Harpsichord Instrument Craft (`pearwood_lute`, `bowed_viol_da_gamba`, `double_manual_harpsichord`)

@warning_ignore("integer_division")
func build_string_instrument(
	player_slot: int,
	atelier_id: int,
	tonewood_lot_id: int,
	instrument_class: String,
	varnish_coats: int,
	custom_name: String = "",
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not ateliers.has(atelier_id):
		return {"ok": false, "error": "unknown_atelier_id"}
	if not tonewood_lots.has(tonewood_lot_id):
		return {"ok": false, "error": "unknown_tonewood_lot"}
	var wlot: Dictionary = tonewood_lots[tonewood_lot_id]
	if int(wlot["owner_slot"]) != player_slot:
		return {"ok": false, "error": "tonewood_not_owned_by_slot", "owner_slot": int(wlot["owner_slot"])}

	var iclass := instrument_class.strip_edges().to_lower()
	if not (iclass in ["pearwood_lute", "bowed_viol_da_gamba", "double_manual_harpsichord"]):
		return {"ok": false, "error": "invalid_string_instrument_class:%s" % instrument_class}
	var ispec: Dictionary = INSTRUMENT_SPECS[iclass]
	var need_billets := int(ispec["billets_needed"])
	if int(wlot["billets_available"]) < need_billets:
		return {"ok": false, "error": "insufficient_tonewood_billets", "required": need_billets, "available": int(wlot["billets_available"])}
	if varnish_coats < 0 or varnish_coats > 12:
		return {"ok": false, "error": "invalid_varnish_coats"}

	var st: Dictionary = slots[player_slot]
	var at: Dictionary = ateliers[atelier_id]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var fee_cp := int(ispec["craft_fee_cp"]) + varnish_coats * 4
	if int(st["coin_cp"]) < fee_cp:
		return {"ok": false, "error": "insufficient_coin_for_instrument", "required_cp": fee_cp}

	# Consume tonewood billets & workshop supplies cleanly (0 cp drift even on defect!)
	wlot["billets_available"] = int(wlot["billets_available"]) - need_billets
	st["coin_cp"] = int(st["coin_cp"]) - fee_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fee_cp
	vendor_sink_cp += fee_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -fee_cp)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var c_sid := int(at["chronicle_settlement_id"])
	# NEGATIVE CONTROL: Carving & varnishing a soundboard from unseasoned GREEN spruce warps & splits!
	if bool(wlot["is_green_unseasoned"]):
		st["cracked_soundboards"] = int(st["cracked_soundboards"]) + 1
		var cmsg := "SOUNDBOARD CRACKED! Green unseasoned %s (%dy, MC %d.%02d%%) warped & split during %s varnishing!" % [
			String(wlot["wood_kind"]), int(wlot["season_years"]),
			int(wlot["moisture_bp"]) / 100, int(wlot["moisture_bp"]) % 100, String(ispec["label"])
		]
		_push_luthier_notice(player_slot, "event.ThreatEscalated", c_sid, cmsg, 0.90, true)
		_record_defect(player_slot, tonewood_lot_id, "soundboard_cracked", int(wlot["moisture_bp"]), cmsg)
		_log_command(player_slot, &"luthier_build_string_instrument", tonewood_lot_id,
			"REJECTED soundboard_cracked (%s, season=%dy)" % [iclass, int(wlot["season_years"])])
		return {
			"ok": false,
			"error": "soundboard_cracked",
			"defect": "soundboard_cracked",
			"instrument_class": iclass,
			"moisture_bp": int(wlot["moisture_bp"]),
			"season_years": int(wlot["season_years"]),
			"billets_lost": need_billets,
			"fee_spent_cp": fee_cp,
		}

	# Concert-grade resonance calculation (pure fixed-point integers!)
	var varnish_bonus_bp := clampi(varnish_coats * 35, 0, 240)
	var jitter_bp := RealmRng.draw_int_range(world_seed, tonewood_lot_id ^ player_slot, RealmRng.STREAM_CRF_VARIANCE, next_inst_seq, current_tick, -40, 80)
	var acoustic_q_bp := clampi(int(wlot["acoustic_q_potential_bp"]) + varnish_bonus_bp + jitter_bp, 7600, 9920)
	if bool(wlot["concert_grade"]) and varnish_coats >= 4:
		acoustic_q_bp = maxi(acoustic_q_bp, CONCERT_RESONANCE_MIN_BP + 180)
	var concert_accepted := acoustic_q_bp >= CONCERT_RESONANCE_MIN_BP
	var quality_255 := clampi(180 + ((acoustic_q_bp - 7500) * 70) / 2400, 180, 252)
	var init_drift_cm := RealmRng.draw_int_range(world_seed, tonewood_lot_id ^ 0x41B, RealmRng.STREAM_CRF_VARIANCE, next_inst_seq, 1, 600, 1600)

	var inst_id := _alloc_inst_id(player_slot, atelier_id)
	var disp := custom_name.strip_edges()
	if disp == "":
		disp = "%s of %s (Q=%d.%02d%%)" % [
			String(ispec["label"]), String(at["settlement_name"]), acoustic_q_bp / 100, acoustic_q_bp % 100
		]

	# Mint promoted `$i64` concert instrument directly into live `ItemLedger`!
	var ledger_iid := 0
	if eff_ledger != null and eff_ledger.is_slot_active(player_slot):
		ledger_iid = _mint_promoted_luthier_item(
			eff_ledger,
			player_slot,
			String(ispec["ledger_kind"]),
			disp,
			{
				"instrument_id_hex": RealmRng.to_hex64(inst_id),
				"instrument_class": iclass,
				"tonewood_kind": String(wlot["wood_kind"]),
				"season_years": int(wlot["season_years"]),
				"acoustic_q_bp": acoustic_q_bp,
				"varnish_coats": varnish_coats,
				"quality": quality_255,
				"purity": 0.96,
				"durability_hits": 440,
				"tags": ["luthier", "concert_instrument", iclass, "alpine_spruce"],
				"uses": ["troupe_concert", "royal_salon", "guild_masterwork"],
				"doc": "Hand-carved %s with %d-year seasoned alpine spruce soundboard (acoustic Q %d.%02d%%)." % [
					String(ispec["label"]), int(wlot["season_years"]), acoustic_q_bp / 100, acoustic_q_bp % 100
				],
				"value": float(int(ispec["commission_base_cp"])),
			},
			String(ispec["ledger_kind"]),
			String(at["settlement_name"]),
			float(ispec["weight_kg"]),
			float(ispec["volume_l"])
		)
		if ledger_iid != 0:
			(st["promoted_ledger_ids"] as Array).append(ledger_iid)

	var irec := {
		"instrument_id": inst_id,
		"owner_slot": player_slot,
		"atelier_id": atelier_id,
		"tonewood_lot_id": tonewood_lot_id,
		"instrument_class": iclass,
		"display_name": disp,
		"season_years": int(wlot["season_years"]),
		"varnish_coats": varnish_coats,
		"acoustic_q_bp": acoustic_q_bp,
		"concert_accepted": concert_accepted,
		"quality": quality_255,
		"pitch_drift_cents_milli": init_drift_cm,
		"detuned": false,
		"status": "concert_ready" if concert_accepted else "atelier_grade",
		"ledger_item_id": ledger_iid,
		"hallmark_id": 0,
		"hallmark_stamp": "",
		"delivered": false,
		"delivered_target_kind": "",
		"delivered_target_id": 0,
		"created_tick": current_tick,
	}
	instruments[inst_id] = irec
	(st["instrument_ids"] as Array).append(inst_id)
	at["instruments_built"] = int(at["instruments_built"]) + 1

	_push_luthier_notice(player_slot, "event.Crafted", c_sid,
		"CONCERT INSTRUMENT COMPLETE: %s (Q=%d.%02d%%, %dy alpine spruce, %d amber varnish coats)!" % [
			disp, acoustic_q_bp / 100, acoustic_q_bp % 100, int(wlot["season_years"]), varnish_coats
		], 0.80, false)
	_log_command(player_slot, &"luthier_build_string_instrument", inst_id,
		"Built %s (Q=%d bp, ledger=0x%s)" % [iclass, acoustic_q_bp, RealmRng.to_hex64(ledger_iid)])

	return {
		"ok": true,
		"instrument_id": inst_id,
		"instrument_class": iclass,
		"display_name": disp,
		"acoustic_q_bp": acoustic_q_bp,
		"concert_accepted": concert_accepted,
		"quality": quality_255,
		"pitch_drift_cents_milli": init_drift_cm,
		"ledger_item_id": ledger_iid,
		"fee_spent_cp": fee_cp,
		"instrument": irec.duplicate(true),
	}


# ===================================================================== 4. 16-Foot Spotted-Metal Cathedral Pipe-Organ Casting & Voicing (`SpatialAcousticsDirector`)

@warning_ignore("integer_division")
func cast_and_voice_pipe_organ(
	player_slot: int,
	atelier_id: int,
	tonewood_lot_id: int,
	tin_pct: int,
	voicing_effort: String,
	cathedral_id: int,
	p_acoustics: SpatialAcousticsDirector = null,
	p_cathedral: CathedralMegaprojectSim = null,
	p_ledger: ItemLedger = null,
	custom_name: String = ""
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not ateliers.has(atelier_id):
		return {"ok": false, "error": "unknown_atelier_id"}
	if not tonewood_lots.has(tonewood_lot_id):
		return {"ok": false, "error": "unknown_tonewood_lot"}
	var wlot: Dictionary = tonewood_lots[tonewood_lot_id]
	if int(wlot["owner_slot"]) != player_slot:
		return {"ok": false, "error": "tonewood_not_owned_by_slot", "owner_slot": int(wlot["owner_slot"])}

	var veff := voicing_effort.strip_edges().to_lower()
	if not (veff in VALID_VOICING_EFFORTS):
		return {"ok": false, "error": "unknown_voicing_effort:%s" % voicing_effort}
	if tin_pct < 10 or tin_pct > 95:
		return {"ok": false, "error": "invalid_tin_pct"}

	var ispec: Dictionary = INSTRUMENT_SPECS["cathedral_pipe_organ_16ft"]
	var need_billets := int(ispec["billets_needed"])
	if int(wlot["billets_available"]) < need_billets:
		return {"ok": false, "error": "insufficient_tonewood_billets", "required": need_billets, "available": int(wlot["billets_available"])}

	var st: Dictionary = slots[player_slot]
	var at: Dictionary = ateliers[atelier_id]
	var eff_acoustics := p_acoustics if p_acoustics != null else acoustics_director
	var eff_cath := p_cathedral if p_cathedral != null else cathedral_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var lead_pct := 100 - tin_pct
	var metal_fee_cp := ORGAN_METAL_BASE_CP + tin_pct * 2
	if int(st["coin_cp"]) < metal_fee_cp:
		return {"ok": false, "error": "insufficient_coin_for_organ", "required_cp": metal_fee_cp}

	wlot["billets_available"] = int(wlot["billets_available"]) - need_billets
	st["coin_cp"] = int(st["coin_cp"]) - metal_fee_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + metal_fee_cp
	vendor_sink_cp += metal_fee_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -metal_fee_cp)

	current_tick += TICKS_PER_DAY
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var c_sid := int(at["chronicle_settlement_id"])

	# Green spruce windchest splits under bellows pressure!
	if bool(wlot["is_green_unseasoned"]):
		st["cracked_soundboards"] = int(st["cracked_soundboards"]) + 1
		var wmsg := "ORGAN WINDCHEST CRACKED! Green unseasoned spruce (%dy) split under 16-ft bellows wind pressure!" % int(wlot["season_years"])
		_push_luthier_notice(player_slot, "event.ThreatEscalated", c_sid, wmsg, 0.90, true)
		_record_defect(player_slot, tonewood_lot_id, "soundboard_cracked", int(wlot["moisture_bp"]), wmsg)
		return {"ok": false, "error": "soundboard_cracked", "defect": "soundboard_cracked", "fee_spent_cp": metal_fee_cp}

	# 1. Exact Harmonic Pipe-Length Rank Physics (`1:2:3:4` overtones in mm!)
	var harmonics := compute_harmonic_pipe_rank(PIPE_16FT_BASE_MM)
	var is_spotted_70_30 := tin_pct >= SPOTTED_TIN_MIN_PCT and tin_pct <= SPOTTED_TIN_MAX_PCT
	var alloy_grade := "spotted_metal_70_30" if is_spotted_70_30 else ("high_tin_bright" if tin_pct > SPOTTED_TIN_MAX_PCT else "soft_lead_heavy")
	var harmonic_bloom_bp := 9680 if is_spotted_70_30 else clampi(7600 + tin_pct * 22, 7200, 9100)

	# 2. Live SpatialAcousticsDirector Cathedral Vault Reverb Tail Matching (`stone_hall_chapel` RT60!)
	var acoustics_linked := false
	var hall_preset := "stone_hall_chapel"
	var hall_rt60_ms := CATHEDRAL_RT60_IDEAL_MS
	var hall_room_size_bp := 7800
	var hall_damping_bp := 3000
	var hall_wet_bp := 4400

	if eff_acoustics != null:
		acoustics_linked = true
		var pspec: Dictionary = SpatialAcousticsDirector.ACOUSTIC_PRESETS.get(
			SpatialAcousticsDirector.PRESET_STONE_HALL_CHAPEL, {}
		)
		if eff_acoustics.current_preset() == SpatialAcousticsDirector.PRESET_STONE_HALL_CHAPEL:
			pspec = SpatialAcousticsDirector.ACOUSTIC_PRESETS[SpatialAcousticsDirector.PRESET_STONE_HALL_CHAPEL]
		elif eff_acoustics.has_method(&"get_preset_spec"):
			pspec = eff_acoustics.get_preset_spec(SpatialAcousticsDirector.PRESET_STONE_HALL_CHAPEL)
		hall_rt60_ms = int(round(float(pspec.get("rt60_approx_s", 1.85)) * 1000.0))
		hall_room_size_bp = int(round(float(pspec.get("room_size", 0.78)) * 10000.0))
		hall_damping_bp = int(round(float(pspec.get("damping", 0.30)) * 10000.0))
		hall_wet_bp = int(round(float(pspec.get("wet", 0.44)) * 10000.0))

	# Optimal 16-ft cathedral Principal pipe bloom occurs for vaulted stone RT60 in 1500..2600 ms!
	var rt60_diff_ms := absi(hall_rt60_ms - CATHEDRAL_RT60_IDEAL_MS)
	var reverb_match_bp := clampi(9850 - rt60_diff_ms * 2, 7500, 9900)

	# 3. Voicing Pitch Precision (`cents_milli`):
	#    - `master_voicing` + `70/30` spotted metal -> `<= 2000 cents_milli` (`<= 2.0c`, strictly `<= 3c`!)
	#    - `rushed_sloppy` or soft lead `< 45%` tin -> `> 25000 cents_milli` (`> 25.0c`!) -> **`pipe_voicing_sour`** REJECTED!
	var pitch_err_cm := 0
	var noise_cm := RealmRng.draw_int_range(world_seed, tonewood_lot_id ^ (tin_pct * 37), RealmRng.STREAM_CRF_VARIANCE, next_pipe_seq, current_tick, 0, 600)
	if veff == "master_voicing" and tin_pct >= 55:
		pitch_err_cm = clampi(1100 + (0 if is_spotted_70_30 else 800) + noise_cm / 2, 800, 2000 if is_spotted_70_30 else 2800)
	elif veff == "standard_voicing" and tin_pct >= 55:
		pitch_err_cm = clampi(2400 + noise_cm, 2000, 4200)
	else:
		# Sloppy voicing OR soft lead-heavy pipe splay -> sour dissonance > 25 cents!
		pitch_err_cm = clampi(31500 + (maxi(0, 55 - tin_pct) * 280) + noise_cm * 4, 28500, 46000)

	if pitch_err_cm > VOICING_SOUR_REJECT_CM:
		st["sour_voicings"] = int(st["sour_voicings"]) + 1
		var smsg := "PIPE VOICING SOUR REJECTED! 16-ft Organ rank (%d/%d Sn-Pb, %s) drifted %d.%02d cents (> 25.0c limit) — Cathedral Chapter rejected!" % [
			tin_pct, lead_pct, veff, pitch_err_cm / 1000, (pitch_err_cm % 1000) / 10
		]
		_push_luthier_notice(player_slot, "event.ThreatEscalated", c_sid, smsg, 0.92, true)
		_record_defect(player_slot, tonewood_lot_id, "pipe_voicing_sour", pitch_err_cm, smsg)
		_log_command(player_slot, &"luthier_cast_and_voice_pipe_organ", tonewood_lot_id,
			"REJECTED pipe_voicing_sour (err=%d cents_milli, alloy=%d/%d)" % [pitch_err_cm, tin_pct, lead_pct])
		return {
			"ok": false,
			"error": "pipe_voicing_sour",
			"defect": "pipe_voicing_sour",
			"pitch_error_cents_milli": pitch_err_cm,
			"tin_pct": tin_pct,
			"lead_pct": lead_pct,
			"alloy_grade": alloy_grade,
			"voicing_effort": veff,
			"fee_spent_cp": metal_fee_cp,
		}

	var acoustic_q_bp := clampi((int(wlot["acoustic_q_potential_bp"]) + harmonic_bloom_bp + reverb_match_bp) / 3, 9100, 9920)
	if is_spotted_70_30 and pitch_err_cm <= VOICING_CONCERT_MAX_CM:
		acoustic_q_bp = maxi(acoustic_q_bp, 9540)
	var quality_255 := clampi(220 + ((acoustic_q_bp - 9000) * 32) / 900, 220, 254)

	var cath_name := String(at["settlement_name"]) + " Cathedral"
	if eff_cath != null and eff_cath.cathedrals.has(cathedral_id):
		cath_name = String((eff_cath.cathedrals[cathedral_id] as Dictionary).get("cathedral_name", cath_name))

	var inst_id := _alloc_inst_id(player_slot, atelier_id)
	var pipe_rank_id := _alloc_pipe_id(player_slot, inst_id)
	var disp := custom_name.strip_edges()
	if disp == "":
		disp = "16-Foot Cathedral Great Pipe-Organ Charter — %s (%d/%d Spotted Metal, ±%d.%01dc)" % [
			cath_name, tin_pct, lead_pct, pitch_err_cm / 1000, (pitch_err_cm % 1000) / 100
		]

	# Mint promoted `$i64` Cathedral Pipe-Organ Charter into live `ItemLedger`!
	var ledger_iid := 0
	if eff_ledger != null and eff_ledger.is_slot_active(player_slot):
		ledger_iid = _mint_promoted_luthier_item(
			eff_ledger,
			player_slot,
			String(ispec["ledger_kind"]),
			disp,
			{
				"instrument_id_hex": RealmRng.to_hex64(inst_id),
				"pipe_rank_id_hex": RealmRng.to_hex64(pipe_rank_id),
				"instrument_class": "cathedral_pipe_organ_16ft",
				"alloy": alloy_grade,
				"tin_pct": tin_pct,
				"lead_pct": lead_pct,
				"base_pipe_mm": PIPE_16FT_BASE_MM,
				"pitch_error_cents_milli": pitch_err_cm,
				"hall_rt60_ms": hall_rt60_ms,
				"reverb_match_bp": reverb_match_bp,
				"acoustic_q_bp": acoustic_q_bp,
				"quality": quality_255,
				"purity": 0.98,
				"durability_hits": 600,
				"tags": ["luthier", "pipe_organ", "cathedral", "spotted_metal_70_30", "16ft_principal"],
				"uses": ["cathedral_consecration", "inaugural_organ_recital", "guild_masterwork"],
				"doc": "Charter for a 16-ft %d/%d spotted-metal Great Pipe-Organ voiced to %d.%02dc for %s (RT60 %d.%02ds)." % [
					tin_pct, lead_pct, pitch_err_cm / 1000, (pitch_err_cm % 1000) / 10,
					cath_name, hall_rt60_ms / 1000, (hall_rt60_ms % 1000) / 10
				],
				"value": float(int(ispec["commission_base_cp"])),
			},
			String(ispec["ledger_kind"]),
			String(at["settlement_name"]),
			float(ispec["weight_kg"]),
			float(ispec["volume_l"])
		)
		if ledger_iid != 0:
			(st["promoted_ledger_ids"] as Array).append(ledger_iid)

	var prank_rec := {
		"pipe_rank_id": pipe_rank_id,
		"instrument_id": inst_id,
		"owner_slot": player_slot,
		"tin_pct": tin_pct,
		"lead_pct": lead_pct,
		"alloy_grade": alloy_grade,
		"base_length_mm": PIPE_16FT_BASE_MM,
		"harmonics": harmonics,
		"harmonic_bloom_bp": harmonic_bloom_bp,
		"pitch_error_cents_milli": pitch_err_cm,
		"acoustics_linked": acoustics_linked,
		"hall_preset": hall_preset,
		"hall_rt60_ms": hall_rt60_ms,
		"hall_room_size_bp": hall_room_size_bp,
		"hall_damping_bp": hall_damping_bp,
		"hall_wet_bp": hall_wet_bp,
		"reverb_match_bp": reverb_match_bp,
		"voicing_effort": veff,
		"cathedral_id": cathedral_id,
		"created_tick": current_tick,
	}
	pipe_ranks[pipe_rank_id] = prank_rec
	(st["pipe_rank_ids"] as Array).append(pipe_rank_id)

	var irec := {
		"instrument_id": inst_id,
		"pipe_rank_id": pipe_rank_id,
		"owner_slot": player_slot,
		"atelier_id": atelier_id,
		"tonewood_lot_id": tonewood_lot_id,
		"instrument_class": "cathedral_pipe_organ_16ft",
		"display_name": disp,
		"season_years": int(wlot["season_years"]),
		"tin_pct": tin_pct,
		"lead_pct": lead_pct,
		"alloy_grade": alloy_grade,
		"acoustic_q_bp": acoustic_q_bp,
		"concert_accepted": pitch_err_cm <= VOICING_CONCERT_MAX_CM and acoustic_q_bp >= CONCERT_RESONANCE_MIN_BP,
		"quality": quality_255,
		"pitch_error_cents_milli": pitch_err_cm,
		"pitch_drift_cents_milli": pitch_err_cm,
		"hall_rt60_ms": hall_rt60_ms,
		"reverb_match_bp": reverb_match_bp,
		"detuned": false,
		"status": "concert_ready",
		"ledger_item_id": ledger_iid,
		"hallmark_id": 0,
		"hallmark_stamp": "",
		"delivered": false,
		"delivered_target_kind": "",
		"delivered_target_id": 0,
		"created_tick": current_tick,
	}
	instruments[inst_id] = irec
	(st["instrument_ids"] as Array).append(inst_id)
	at["organs_voiced"] = int(at["organs_voiced"]) + 1
	at["instruments_built"] = int(at["instruments_built"]) + 1

	_push_luthier_notice(player_slot, "event.Crafted", c_sid,
		"16-FOOT PIPE-ORGAN VOICED! %s (%d/%d spotted metal, pitch ±%d.%02dc, Cathedral RT60 %d.%02ds match %d.%02d%%)!" % [
			cath_name, tin_pct, lead_pct, pitch_err_cm / 1000, (pitch_err_cm % 1000) / 10,
			hall_rt60_ms / 1000, (hall_rt60_ms % 1000) / 10, reverb_match_bp / 100, reverb_match_bp % 100
		], 0.86, false)
	_log_command(player_slot, &"luthier_cast_and_voice_pipe_organ", inst_id,
		"Voiced 16-ft organ (%d/%d Sn-Pb, err=%d cm, RT60=%d ms)" % [tin_pct, lead_pct, pitch_err_cm, hall_rt60_ms])

	return {
		"ok": true,
		"instrument_id": inst_id,
		"pipe_rank_id": pipe_rank_id,
		"display_name": disp,
		"tin_pct": tin_pct,
		"lead_pct": lead_pct,
		"alloy_grade": alloy_grade,
		"harmonics": harmonics,
		"pitch_error_cents_milli": pitch_err_cm,
		"acoustics_linked": acoustics_linked,
		"hall_preset": hall_preset,
		"hall_rt60_ms": hall_rt60_ms,
		"reverb_match_bp": reverb_match_bp,
		"acoustic_q_bp": acoustic_q_bp,
		"quality": quality_255,
		"ledger_item_id": ledger_iid,
		"fee_spent_cp": metal_fee_cp,
		"pipe_rank": prank_rec.duplicate(true),
		"instrument": irec.duplicate(true),
	}


# ===================================================================== 5. Live WeatherClimateSim Humidity/Thermal Pitch Drift & Retuning

## Evaluates live `WeatherClimateSim` humidity & thermal shock on a slot's instrument:
## Wet storm damp swells gut strings & organ leather bellows -> `pitch_drift_cents_milli > 35000` (`> 35c`)
## triggering `instrument_detuned` until retuned & dehumidified!
@warning_ignore("integer_division")
func apply_weather_climate_drift(
	player_slot: int,
	instrument_id: int,
	p_weather: WeatherClimateSim = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not instruments.has(instrument_id):
		return {"ok": false, "error": "unknown_instrument_id"}
	var irec: Dictionary = instruments[instrument_id]
	if int(irec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "instrument_not_owned_by_slot", "owner_slot": int(irec["owner_slot"])}

	var eff_weather := p_weather if p_weather != null else weather_sim
	var w_state := "clear"
	var humidity_bps := 5200
	var temp_dc := 180
	var shelter_bps := 0
	var weather_linked := false

	if eff_weather != null:
		weather_linked = true
		var snap := eff_weather.get_snapshot()
		w_state = String(snap.get("weather_state", eff_weather.weather_state))
		humidity_bps = int(snap.get("humidity_bps", eff_weather.humidity_bps))
		temp_dc = int(snap.get("ambient_temp_dc", eff_weather.ambient_temp_dc))
		shelter_bps = eff_weather.get_slot_shelter(player_slot)

	# High humidity / storm damp (when not fully dehumidified indoors) swells gut strings & bellows leather!
	var effective_hum_bp := humidity_bps
	if w_state == "storm":
		effective_hum_bp = maxi(effective_hum_bp, 8900)
	elif w_state == "rain":
		effective_hum_bp = maxi(effective_hum_bp, 8200)
	# Partial shelter mitigates only a fraction unless actively dehumidified with braziers!
	var shelter_damp_bp := (shelter_bps * 35) / 100
	var net_hum_bp := clampi(effective_hum_bp - shelter_damp_bp, 3500, 9800)

	var ispec: Dictionary = INSTRUMENT_SPECS.get(String(irec["instrument_class"]), INSTRUMENT_SPECS["pearwood_lute"])
	var sens_bp := int(ispec["humidity_sens_bp"])
	var hum_excess := maxi(0, net_hum_bp - 5000)
	var storm_surge := maxi(0, net_hum_bp - 7000)
	var temp_shift_dc := absi(temp_dc - 190)

	var raw_drift_cm := (hum_excess * 4) + ((storm_surge * storm_surge) / 160) + (temp_shift_dc * 25)
	var drift_cm := clampi((raw_drift_cm * sens_bp) / BPS_MAX, 800, 58000)
	if (w_state == "storm" or net_hum_bp >= HUMIDITY_STORM_TRIGGER_BP) and shelter_bps < 7000:
		drift_cm = maxi(drift_cm, 41200)  # Strictly > 35.0 cents (`35000 cm`) storm detuning spike!

	var detuned := drift_cm > HUMIDITY_DETUNE_THRESHOLD_CM
	irec["pitch_drift_cents_milli"] = drift_cm
	irec["detuned"] = detuned
	irec["last_weather_state"] = w_state
	irec["last_humidity_bps"] = net_hum_bp
	irec["status"] = "instrument_detuned" if detuned else "concert_ready"

	var st: Dictionary = slots[player_slot]
	if detuned:
		st["storm_detunes"] = int(st["storm_detunes"]) + 1
		var at: Dictionary = ateliers.get(int(irec["atelier_id"]), {})
		var c_sid := int(at.get("chronicle_settlement_id", 1))
		var dmsg := "INSTRUMENT DETUNED (%s, RH %d%%)! %s drifted %d.%02d cents (> 35.0c) — retune & dehumidify required!" % [
			w_state.to_upper(), net_hum_bp / 100, String(irec["display_name"]), drift_cm / 1000, (drift_cm % 1000) / 10
		]
		_push_luthier_notice(player_slot, "event.ThreatEscalated", c_sid, dmsg, 0.85, true)
		_record_defect(player_slot, instrument_id, "instrument_detuned", drift_cm, dmsg)

	return {
		"ok": true,
		"instrument_id": instrument_id,
		"weather_linked": weather_linked,
		"weather_state": w_state,
		"humidity_bps": net_hum_bp,
		"ambient_temp_dc": temp_dc,
		"shelter_bps": shelter_bps,
		"pitch_drift_cents_milli": drift_cm,
		"detuned": detuned,
		"status": String(irec["status"]),
	}


@warning_ignore("integer_division")
func tune_and_dehumidify(
	player_slot: int,
	atelier_id: int,
	instrument_id: int,
	dehumidify: bool,
	tuning_effort: String,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not ateliers.has(atelier_id):
		return {"ok": false, "error": "unknown_atelier_id"}
	if not instruments.has(instrument_id):
		return {"ok": false, "error": "unknown_instrument_id"}
	var irec: Dictionary = instruments[instrument_id]
	if int(irec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "instrument_not_owned_by_slot", "owner_slot": int(irec["owner_slot"])}

	var teff := tuning_effort.strip_edges().to_lower()
	if not (teff in VALID_TUNING_EFFORTS):
		return {"ok": false, "error": "unknown_tuning_effort:%s" % tuning_effort}

	var st: Dictionary = slots[player_slot]
	var at: Dictionary = ateliers[atelier_id]
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var fee_cp := TUNING_DEHUMIDIFY_FEE_CP + (12 if dehumidify else 0)
	if int(st["coin_cp"]) < fee_cp:
		return {"ok": false, "error": "insufficient_coin_for_tuning", "required_cp": fee_cp}

	st["coin_cp"] = int(st["coin_cp"]) - fee_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fee_cp
	vendor_sink_cp += fee_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -fee_cp)

	current_tick += 90
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var drift_before := int(irec["pitch_drift_cents_milli"])
	var still_damp := false
	if eff_weather != null and not dehumidify:
		var snap := eff_weather.get_snapshot()
		var ws := String(snap.get("weather_state", "clear"))
		var hum := int(snap.get("humidity_bps", 5200))
		if ws == "storm" or hum >= HUMIDITY_STORM_TRIGGER_BP:
			still_damp = true

	var new_drift_cm := 1400
	if still_damp:
		# Trying to retune in wet storm air WITHOUT dehumidifying slips right back out of tune!
		new_drift_cm = clampi(maxi(36500, drift_before - 4000), 36500, 48000)
	elif teff == "master_tune":
		new_drift_cm = 1200 + RealmRng.draw_int_range(world_seed, instrument_id ^ current_tick, RealmRng.STREAM_CRF_VARIANCE, 7, player_slot, 0, 500)
	else:
		new_drift_cm = 4800 + RealmRng.draw_int_range(world_seed, instrument_id ^ current_tick, RealmRng.STREAM_CRF_VARIANCE, 8, player_slot, 0, 900)

	var detuned_now := new_drift_cm > HUMIDITY_DETUNE_THRESHOLD_CM
	irec["pitch_drift_cents_milli"] = new_drift_cm
	irec["detuned"] = detuned_now
	irec["status"] = "instrument_detuned" if detuned_now else "concert_ready"
	if not detuned_now:
		st["retunes_completed"] = int(st["retunes_completed"]) + 1

	var c_sid := int(at["chronicle_settlement_id"])
	if not detuned_now:
		_push_luthier_notice(player_slot, "event.Crafted", c_sid,
			"RETUNED & DEHUMIDIFIED: %s restored from %d.%02dc to ±%d.%02dc concert pitch!" % [
				String(irec["display_name"]), drift_before / 1000, (drift_before % 1000) / 10,
				new_drift_cm / 1000, (new_drift_cm % 1000) / 10
			], 0.74, false)
	_log_command(player_slot, &"luthier_tune_and_dehumidify", instrument_id,
		"Tuned %s (dehumidify=%s): %d -> %d cents_milli" % [String(irec["instrument_class"]), str(dehumidify), drift_before, new_drift_cm])

	return {
		"ok": not detuned_now,
		"error": "still_damp_without_dehumidifier" if detuned_now else "",
		"instrument_id": instrument_id,
		"dehumidified": dehumidify,
		"drift_before_cents_milli": drift_before,
		"pitch_drift_cents_milli": new_drift_cm,
		"detuned": detuned_now,
		"status": String(irec["status"]),
		"fee_spent_cp": fee_cp,
	}


# ===================================================================== 6. Patron Commissions (`CathedralMegaprojectSim`, `TravellingTroupeSim`, Royal Salon & `CraftGuildSim`)

@warning_ignore("integer_division")
func deliver_patron_commission(
	player_slot: int,
	atelier_id: int,
	instrument_id: int,
	target_kind: String,
	target_id: int,
	p_cathedral: CathedralMegaprojectSim = null,
	p_troupe: TravellingTroupeSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not ateliers.has(atelier_id):
		return {"ok": false, "error": "unknown_atelier_id"}
	if not instruments.has(instrument_id):
		return {"ok": false, "error": "unknown_instrument_id"}
	var irec: Dictionary = instruments[instrument_id]
	if int(irec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "instrument_not_owned_by_slot", "owner_slot": int(irec["owner_slot"])}
	if bool(irec["delivered"]):
		return {"ok": false, "error": "instrument_already_delivered"}
	if bool(irec["detuned"]) or int(irec["pitch_drift_cents_milli"]) > HUMIDITY_DETUNE_THRESHOLD_CM:
		return {
			"ok": false,
			"error": "instrument_detuned_requires_retuning",
			"pitch_drift_cents_milli": int(irec["pitch_drift_cents_milli"]),
		}

	var tkind := target_kind.strip_edges().to_lower()
	if not (tkind in VALID_TARGET_KINDS):
		return {"ok": false, "error": "unknown_target_kind:%s" % target_kind}

	var iclass := String(irec["instrument_class"])
	if tkind == "cathedral" and iclass != "cathedral_pipe_organ_16ft":
		return {"ok": false, "error": "cathedral_requires_16ft_pipe_organ"}
	if tkind == "troupe" and iclass == "cathedral_pipe_organ_16ft":
		return {"ok": false, "error": "troupe_cannot_carry_cathedral_organ"}

	var st: Dictionary = slots[player_slot]
	var at: Dictionary = ateliers[atelier_id]
	var eff_cath := p_cathedral if p_cathedral != null else cathedral_sim
	var eff_troupe := p_troupe if p_troupe != null else troupe_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var ispec: Dictionary = INSTRUMENT_SPECS[iclass]
	var c_sid := int(at["chronicle_settlement_id"])

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var bridge_verified := false
	var target_label := "Patron #%d" % target_id
	var prestige_added_bp := 0
	var acclaim_added_bp := 0
	var recital_id := 0
	var ledger_iid := int(irec["ledger_item_id"])

	# 1. Live CathedralMegaprojectSim 16-Foot Pipe-Organ Installation -> +1800 bp Wonder Prestige + Inaugural Recital!
	if tkind == "cathedral":
		prestige_added_bp = CATHEDRAL_ORGAN_PRESTIGE_BP
		var resolved_cid := target_id
		if eff_cath != null and not eff_cath.cathedrals.is_empty():
			if not eff_cath.cathedrals.has(resolved_cid):
				resolved_cid = eff_cath.cathedral_order[0]
			var cath: Dictionary = eff_cath.cathedrals[resolved_cid]
			bridge_verified = true
			target_label = String(cath.get("cathedral_name", "Great Cathedral"))
			cath["wonder_prestige_bp"] = int(cath.get("wonder_prestige_bp", 0)) + prestige_added_bp
			cath["craftwork_prestige_bp"] = int(cath.get("craftwork_prestige_bp", 0)) + prestige_added_bp
			cath["pipe_organ_installed"] = true
			cath["pipe_organ_item_id"] = ledger_iid
			cath["pipe_organ_label"] = String(irec["display_name"])
			var c_owner := int(cath.get("owner_slot", -1))
			if eff_cath.slots.has(c_owner):
				(eff_cath.slots[c_owner] as Dictionary)["wonder_prestige_bp"] = int((eff_cath.slots[c_owner] as Dictionary).get("wonder_prestige_bp", 0)) + prestige_added_bp
			c_sid = int(cath.get("settlement_id", c_sid))
		st["organs_installed"] = int(st["organs_installed"]) + 1
		st["cathedral_prestige_added_bp"] = int(st["cathedral_prestige_added_bp"]) + prestige_added_bp
		at["recitals_held"] = int(at["recitals_held"]) + 1

		var comm_id_pre := _alloc_comm_id(player_slot, instrument_id)
		recital_id = _alloc_recital_id(player_slot, comm_id_pre)
		var rmsg := "INAUGURAL ORGAN RECITAL AT %s! 16-Foot %d/%d Spotted-Metal Great Pipe-Organ thundered across the vaulted nave (+%d bp Cathedral Wonder Prestige)!" % [
			target_label.to_upper(), int(irec.get("tin_pct", 70)), int(irec.get("lead_pct", 30)), prestige_added_bp
		]
		_push_luthier_notice(player_slot, "deed.Consecrate", c_sid, rmsg, 0.94, true)
		_push_luthier_notice(player_slot, "event.Feast", c_sid, rmsg, 0.92, true)
		_push_luthier_notice(player_slot, "event.TechniqueLearned", c_sid, rmsg, 0.94, true)
		recitals.append({
			"recital_id": recital_id,
			"commission_id": comm_id_pre,
			"owner_slot": player_slot,
			"instrument_id": instrument_id,
			"cathedral_id": resolved_cid,
			"cathedral_name": target_label,
			"prestige_added_bp": prestige_added_bp,
			"hall_rt60_ms": int(irec.get("hall_rt60_ms", CATHEDRAL_RT60_IDEAL_MS)),
			"year": current_year,
			"tick": current_tick,
		})
		return _finalize_commission(
			player_slot, atelier_id, instrument_id, comm_id_pre, tkind, resolved_cid, target_label,
			bridge_verified, prestige_added_bp, acclaim_added_bp, recital_id, ispec, eff_ledger
		)

	# 2. Live TravellingTroupeSim Concert Lute / Double-Manual Harpsichord Equip -> +3500 bp Box-Office & Acclaim!
	elif tkind == "troupe":
		acclaim_added_bp = TROUPE_INSTRUMENT_ACCLAIM_BP
		var resolved_tid := target_id
		if eff_troupe != null and not eff_troupe.troupes.is_empty():
			if not eff_troupe.troupes.has(resolved_tid):
				var tkeys := _sorted_int_keys(eff_troupe.troupes)
				resolved_tid = tkeys[0]
			var trp: Dictionary = eff_troupe.troupes[resolved_tid]
			bridge_verified = true
			target_label = String(trp.get("name", "Minstrel Troupe"))
			if ledger_iid != 0 and not (ledger_iid in (trp["masterwork_item_ids"] as Array)):
				(trp["masterwork_item_ids"] as Array).append(ledger_iid)
			var mk_tag := "luthier_" + iclass
			if not (mk_tag in (trp["masterwork_kinds"] as Array)):
				(trp["masterwork_kinds"] as Array).append(mk_tag)
				trp["masterwork_box_bonus_bp"] = int(trp.get("masterwork_box_bonus_bp", 0)) + acclaim_added_bp
				trp["masterwork_acclaim_bonus_bp"] = int(trp.get("masterwork_acclaim_bonus_bp", 0)) + acclaim_added_bp
			trp["acclaim_bp"] = clampi(int(trp.get("acclaim_bp", 0)) + acclaim_added_bp, 0, 20000)
			c_sid = int(trp.get("current_settlement_id", c_sid))
		st["troupe_commissions"] = int(st["troupe_commissions"]) + 1
		st["troupe_acclaim_added_bp"] = int(st["troupe_acclaim_added_bp"]) + acclaim_added_bp

		var tmsg := "CONCERT INSTRUMENT EQUIPPED BY %s! %s boosted live box-office & acclaim by +%d bp!" % [
			target_label, String(irec["display_name"]), acclaim_added_bp
		]
		_push_luthier_notice(player_slot, "event.Feast", c_sid, tmsg, 0.86, true)
		_push_luthier_notice(player_slot, "event.TechniqueLearned", c_sid, tmsg, 0.86, true)
		var comm_id_t := _alloc_comm_id(player_slot, instrument_id)
		return _finalize_commission(
			player_slot, atelier_id, instrument_id, comm_id_t, tkind, resolved_tid, target_label,
			bridge_verified, prestige_added_bp, acclaim_added_bp, 0, ispec, eff_ledger
		)

	# 3. Royal Salon Patronage Commission (Double-Manual Harpsichord / Viol da Gamba / Concert Lute)
	else:
		acclaim_added_bp = ROYAL_SALON_ACCLAIM_BP
		var resolved_pid := target_id
		if not salon_patrons.is_empty():
			var found_p: Dictionary = salon_patrons[0]
			for sp: Dictionary in salon_patrons:
				if int(sp["patron_id"]) == target_id:
					found_p = sp
					break
			resolved_pid = int(found_p["patron_id"])
			target_label = "%s (%s)" % [String(found_p["patron_name"]), String(found_p["realm_name"])]
			found_p["salon_prestige_bp"] = clampi(int(found_p["salon_prestige_bp"]) + 1200, 0, 20000)
			bridge_verified = true
		st["salon_commissions"] = int(st["salon_commissions"]) + 1
		st["guild_prestige"] = int(st["guild_prestige"]) + 90
		var smsg := "ROYAL SALON COMMISSION DELIVERED to %s: %s (+%d bp Salon Acclaim)!" % [
			target_label, String(irec["display_name"]), acclaim_added_bp
		]
		_push_luthier_notice(player_slot, "event.Promoted", c_sid, smsg, 0.84, false)
		var comm_id_s := _alloc_comm_id(player_slot, instrument_id)
		return _finalize_commission(
			player_slot, atelier_id, instrument_id, comm_id_s, tkind, resolved_pid, target_label,
			bridge_verified, prestige_added_bp, acclaim_added_bp, 0, ispec, eff_ledger
		)


@warning_ignore("integer_division")
func _finalize_commission(
	player_slot: int,
	atelier_id: int,
	instrument_id: int,
	comm_id: int,
	tkind: String,
	resolved_tid: int,
	target_label: String,
	bridge_verified: bool,
	prestige_added_bp: int,
	acclaim_added_bp: int,
	recital_id: int,
	ispec: Dictionary,
	eff_ledger: ItemLedger
) -> Dictionary:
	var irec: Dictionary = instruments[instrument_id]
	var st: Dictionary = slots[player_slot]
	var at: Dictionary = ateliers[atelier_id]

	# Exact Zero-Drift Commission Valuation (gross = net + excise -> 0 cp drift!)
	var base_cp := int(ispec["commission_base_cp"])
	var q_mult_bp := clampi(int(irec["acoustic_q_bp"]), 8000, 10000)
	var prest_mult_bp := clampi(int(at["acoustic_prestige_bp"]), 9400, 14800)
	var gross_cp := (((base_cp * q_mult_bp) / BPS_MAX) * prest_mult_bp) / BPS_MAX
	var excise_cp := (gross_cp * int(at["guild_excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["guild_excise_paid_cp"] = int(st["guild_excise_paid_cp"]) + excise_cp
	guild_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, net_cp)

	irec["delivered"] = true
	irec["delivered_target_kind"] = tkind
	irec["delivered_target_id"] = resolved_tid
	irec["status"] = "installed_cathedral_organ" if tkind == "cathedral" else "commissioned_delivered"

	var ledger_iid := int(irec["ledger_item_id"])
	if eff_ledger != null and ledger_iid != 0 and eff_ledger.is_slot_active(player_slot):
		var item := eff_ledger.get_item(player_slot, ledger_iid)
		if item != null:
			item.record_event("promoted", current_tick, current_year, int(st["person_id"]), String(st["name"]),
				target_label, "Delivered to %s (%s, +%d bp)" % [target_label, tkind, maxi(prestige_added_bp, acclaim_added_bp)])

	var crec := {
		"commission_id": comm_id,
		"owner_slot": player_slot,
		"atelier_id": atelier_id,
		"instrument_id": instrument_id,
		"instrument_class": String(irec["instrument_class"]),
		"display_name": String(irec["display_name"]),
		"ledger_item_id": ledger_iid,
		"target_kind": tkind,
		"target_id": resolved_tid,
		"target_label": target_label,
		"bridge_verified": bridge_verified,
		"prestige_added_bp": prestige_added_bp,
		"acclaim_added_bp": acclaim_added_bp,
		"recital_id": recital_id,
		"gross_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_cp": net_cp,
		"tick": current_tick,
		"year": current_year,
	}
	commissions[comm_id] = crec
	(st["commission_ids"] as Array).append(comm_id)

	_log_command(player_slot, &"luthier_deliver_patron_commission", comm_id,
		"Delivered %s to %s (%s): +%d cp net" % [String(irec["instrument_class"]), target_label, tkind, net_cp])

	return {
		"ok": true,
		"commission_id": comm_id,
		"instrument_id": instrument_id,
		"ledger_item_id": ledger_iid,
		"target_kind": tkind,
		"target_id": resolved_tid,
		"target_label": target_label,
		"bridge_verified": bridge_verified,
		"prestige_added_bp": prestige_added_bp,
		"acclaim_added_bp": acclaim_added_bp,
		"recital_id": recital_id,
		"gross_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_cp": net_cp,
		"commission": crec.duplicate(true),
	}


## Submits a promoted `$i64` Luthier/Organ masterwork item directly to live `CraftGuildSim` (`guild_submit_masterwork`)
## for an official `$i64` Guild Hallmark Stamp & zero-drift Masterwork Bonus!
@warning_ignore("integer_division")
func submit_luthier_guild_hallmark(
	player_slot: int,
	atelier_id: int,
	item_id: int,
	p_guild: CraftGuildSim = null,
	p_ledger: ItemLedger = null,
	guild_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not ateliers.has(atelier_id):
		return {"ok": false, "error": "unknown_atelier_id"}
	var eff_guild := p_guild if p_guild != null else guild_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	if eff_guild == null or eff_ledger == null:
		return {"ok": false, "error": "guild_or_ledger_unavailable"}

	var target_gid := guild_id
	if target_gid == 0:
		target_gid = eff_guild.get_guild_id_by_slug("goldsmiths")
		if target_gid == 0:
			target_gid = eff_guild.get_guild_id_by_slug("masons")
	if target_gid == 0:
		return {"ok": false, "error": "no_craft_guild_found"}

	var hm_res := eff_guild.submit_command(player_slot, &"guild_submit_masterwork", {
		"guild_id": target_gid,
		"item_id": item_id,
	}, eff_ledger)
	if not bool(hm_res.get("ok", false)):
		return hm_res

	var st: Dictionary = slots[player_slot]
	var at: Dictionary = ateliers[atelier_id]
	var hm_id := int(hm_res["hallmark_id"])
	var hm_stamp := String(hm_res["hallmark_stamp"])

	for iid: int in _sorted_int_keys(instruments):
		var ir: Dictionary = instruments[iid]
		if int(ir["owner_slot"]) == player_slot and int(ir["ledger_item_id"]) == item_id:
			ir["hallmark_id"] = hm_id
			ir["hallmark_stamp"] = hm_stamp

	(st["hallmarked_item_ids"] as Array).append(item_id)
	var gross_cp := GUILD_HALLMARK_BONUS_CP
	var excise_cp := (gross_cp * int(at["guild_excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp
	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["guild_excise_paid_cp"] = int(st["guild_excise_paid_cp"]) + excise_cp
	guild_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	st["guild_prestige"] = int(st["guild_prestige"]) + 75
	_sync_ledger_coin_delta(eff_ledger, player_slot, net_cp)

	_push_luthier_notice(player_slot, "event.Promoted", int(at["chronicle_settlement_id"]),
		"LUTHIER MASTERWORK HALLMARKED! %s stamped %s (grade %d.%02d%%, +%d cp net)!" % [
			String(hm_res.get("display_name", "Concert Instrument")), hm_stamp,
			int(hm_res.get("trial_score_bp", 0)) / 100, int(hm_res.get("trial_score_bp", 0)) % 100, net_cp
		], 0.86, true)

	return {
		"ok": true,
		"hallmark_id": hm_id,
		"hallmark_stamp": hm_stamp,
		"trial_score_bp": int(hm_res.get("trial_score_bp", 0)),
		"gross_bonus_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_bonus_cp": net_cp,
		"guild_result": hm_res,
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_luthier_item(
	ledger: ItemLedger,
	slot_id: int,
	item_kind: String,
	disp_name: String,
	row: Dictionary,
	promotion_reason: String,
	origin_place: String,
	weight_kg: float,
	volume_l: float
) -> int:
	if ledger == null or not ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = ledger.slot_state(slot_id)
	var item_id := ledger._alloc_item_id(slot_id)
	var full_row := row.duplicate(true)
	full_row["display_name"] = disp_name
	var tick_now := maxi(current_tick, ledger.current_tick)
	var item := ItemModel.create_loot_unique(item_id, item_kind, full_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["name"]),
		"origin_settlement": origin_place,
		"display_name": disp_name,
		"weight_kg": weight_kg,
		"volume_l": volume_l,
		"year": current_year,
		"tick": tick_now,
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": origin_place,
	})
	item.promote(promotion_reason, tick_now, current_year, int(sl["person_id"]), String(sl["name"]), origin_place)
	if not (item.craft_profile.get("stats") is Dictionary):
		item.craft_profile["stats"] = {}
	(item.craft_profile["stats"] as Dictionary)["quality"] = int(row.get("quality", 240))
	if not (item.craft_profile.get("property_table") is Dictionary):
		item.craft_profile["property_table"] = {}
	(item.craft_profile["property_table"] as Dictionary)["purity"] = float(row.get("purity", 0.96))
	var dur_h := int(row.get("durability_hits", 440))
	item.condition["durability_hits"] = dur_h
	item.condition["max_durability_hits"] = dur_h
	item.condition["state"] = "sound"
	(ldst["items"] as Dictionary)[item_id] = item
	ledger._track_promotion(ldst, item_id)
	ledger._recompute_encumbrance(ldst)
	return item_id


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_luthier_notice(
	player_slot: int,
	kind: String,
	settlement_id: int,
	text: String,
	importance: float,
	immediate_toast: bool
) -> Dictionary:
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
		"player_caused": false,
		"in_settlement": true,
		"witnessed": true,
		"toast_when_override": immediate_toast,
		"text": text,
	}
	if kind.begins_with("deed."):
		return notice_feed.push_deed(player_slot, kind, ctx)
	return notice_feed.push_event(player_slot, kind, ctx)


func _record_defect(player_slot: int, ref_id: int, kind: String, metric: int, summary: String) -> void:
	defect_log.append({
		"seq": defect_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"ref_id": ref_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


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


# ===================================================================== 7. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var at_out := {}
	for aid: int in _sorted_int_keys(ateliers):
		at_out[RealmRng.to_hex64(aid)] = (ateliers[aid] as Dictionary).duplicate(true)

	var wd_out := {}
	for wid: int in _sorted_int_keys(tonewood_lots):
		wd_out[RealmRng.to_hex64(wid)] = (tonewood_lots[wid] as Dictionary).duplicate(true)

	var in_out := {}
	for iid: int in _sorted_int_keys(instruments):
		in_out[RealmRng.to_hex64(iid)] = (instruments[iid] as Dictionary).duplicate(true)

	var pr_out := {}
	for pid: int in _sorted_int_keys(pipe_ranks):
		pr_out[RealmRng.to_hex64(pid)] = (pipe_ranks[pid] as Dictionary).duplicate(true)

	var cm_out := {}
	for cid: int in _sorted_int_keys(commissions):
		cm_out[RealmRng.to_hex64(cid)] = (commissions[cid] as Dictionary).duplicate(true)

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
		"next_atelier_seq": next_atelier_seq,
		"next_wood_seq": next_wood_seq,
		"next_inst_seq": next_inst_seq,
		"next_pipe_seq": next_pipe_seq,
		"next_comm_seq": next_comm_seq,
		"next_recital_seq": next_recital_seq,
		"next_event_seq": next_event_seq,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"atelier_order": atelier_order.duplicate(),
		"ateliers": at_out,
		"chronicle_realms": chronicle_realms.duplicate(true),
		"salon_patrons": salon_patrons.duplicate(true),
		"tonewood_lots": wd_out,
		"instruments": in_out,
		"pipe_ranks": pr_out,
		"commissions": cm_out,
		"recitals": recitals.duplicate(true),
		"slots": sl_out,
		"defect_log": defect_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}


## Strictly validates & restores lossless `$i64` state from an exported dictionary.
func import_state_dict(snap_v: Variant) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dictionary"}
	var snap: Dictionary = snap_v
	if String(snap.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var tables_spec := [
		["ateliers", "atelier_id"],
		["tonewood_lots", "tonewood_lot_id"],
		["instruments", "instrument_id"],
		["pipe_ranks", "pipe_rank_id"],
		["commissions", "commission_id"],
	]
	var parsed_tables := {}
	for row: Array in tables_spec:
		var tname := String(row[0])
		var id_field := String(row[1])
		var raw_t: Variant = snap.get(tname, {})
		if not (raw_t is Dictionary):
			return {"ok": false, "error": "corrupt_table:%s" % tname}
		var out_t := {}
		for hk: String in _sorted_str_keys(raw_t as Dictionary):
			var rv: Variant = (raw_t as Dictionary)[hk]
			if not (rv is Dictionary):
				return {"ok": false, "error": "corrupt_entry:%s:%s" % [tname, hk]}
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			var rid := int(rd.get(id_field, 0))
			if RealmRng.to_hex64(rid) != hk:
				return {"ok": false, "error": "id_key_mismatch:%s:%s" % [tname, hk]}
			out_t[rid] = rd
		parsed_tables[tname] = out_t

	var new_slots := {}
	var sl_in: Variant = snap.get("slots", {})
	if not (sl_in is Dictionary):
		return {"ok": false, "error": "corrupt_slots_table"}
	for sk: String in _sorted_str_keys(sl_in as Dictionary):
		if not sk.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sk}
		var sl := sk.to_int()
		var sd_v: Variant = (sl_in as Dictionary)[sk]
		if not (sd_v is Dictionary):
			return {"ok": false, "error": "corrupt_slot_entry:%s" % sk}
		new_slots[sl] = (sd_v as Dictionary).duplicate(true)

	world_seed = int(snap.get("world_seed", world_seed))
	current_tick = int(snap.get("current_tick", 0))
	current_year = int(snap.get("current_year", 1))
	current_day = int(snap.get("current_day", 1))
	next_atelier_seq = int(snap.get("next_atelier_seq", 1))
	next_wood_seq = int(snap.get("next_wood_seq", 1))
	next_inst_seq = int(snap.get("next_inst_seq", 1))
	next_pipe_seq = int(snap.get("next_pipe_seq", 1))
	next_comm_seq = int(snap.get("next_comm_seq", 1))
	next_recital_seq = int(snap.get("next_recital_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	guild_treasury_cp = int(snap.get("guild_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	atelier_order.clear()
	for av in (snap.get("atelier_order", []) as Array):
		atelier_order.append(int(av))

	chronicle_realms.clear()
	for rv in (snap.get("chronicle_realms", []) as Array):
		if rv is Dictionary:
			chronicle_realms.append((rv as Dictionary).duplicate(true))

	salon_patrons.clear()
	for spv in (snap.get("salon_patrons", []) as Array):
		if spv is Dictionary:
			salon_patrons.append((spv as Dictionary).duplicate(true))

	ateliers = parsed_tables["ateliers"]
	tonewood_lots = parsed_tables["tonewood_lots"]
	instruments = parsed_tables["instruments"]
	pipe_ranks = parsed_tables["pipe_ranks"]
	commissions = parsed_tables["commissions"]
	slots = new_slots

	recitals.clear()
	for rcv in (snap.get("recitals", []) as Array):
		if rcv is Dictionary:
			recitals.append((rcv as Dictionary).duplicate(true))

	defect_log.clear()
	for dv in (snap.get("defect_log", []) as Array):
		if dv is Dictionary:
			defect_log.append((dv as Dictionary).duplicate(true))

	command_history.clear()
	for hv in (snap.get("command_history", []) as Array):
		if hv is Dictionary:
			command_history.append((hv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs LuthierOrganSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (per-slot luthier ledgers + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "luthiers_pipe_organs_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("luthiers_pipe_organs_v1"),
		"game_build": "realmgdx-luthiers-pipe-organs-1",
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
			"format": "realm-luthier-organ-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into LuthierOrganSim (+ optional ItemLedger).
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

	var sim := LuthierOrganSim.new()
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
