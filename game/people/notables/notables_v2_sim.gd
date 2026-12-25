class_name NotablesV2Sim
extends RefCounted
## Integrated Notables v2 Simulation Engine (`game/people/notables/notables_v2_sim.gd`).
## Built strictly on canonical Step 0 `DataRoot`, `RealmRng`, `NoticeFeed`, and live `Chronicle` DLL.
## ZERO forked RNG/hash helpers, ZERO raw `randf()`/`randi()`, ZERO `var_to_bytes`, ZERO player singletons.
##
## Models:
##   1. Live Chronicle GDExtension seeding (realms, settlements, prices, notables) + synthetic fixtures.
##   2. 6 trait-driven personal Ambitions with progress, blockers, `ambition_blocked` Situation trigger,
##      fulfillment, and frustration consequences (GEN_Ambition 0x0206, PPL_Decision 0x0501).
##   3. 2 Succession Laws (`primogeniture` vs `elective`) with hereditary line, weak/contested penalties,
##      heirless crisis, full weighted elector vote ledger, and player endorsement/bribe support
##      (POL_Succession 0x0602).
##   4. Multi-conspirator Plots (`assassinate_ruler`, `usurp_seat`, `embezzle_tithe`, `frame_rival`,
##      `sabotage_granary`) with secrecy/exposure meter, leak/informant rolls, execution outcomes, and
##      slot-keyed intervention hooks (POL_Plot 0x0603, POL_Justice 0x0608, POL_Verdict 0x060B).
##   5. 6 Policies With Visible World Surfaces (market prices, tax rates, guard/curfew & fine multipliers,
##      unrest, notable approval shifts, street rumour tags, and Town Crier proclamations via CNT_Text 0x0B0B).
##   6. Lossless `$i64`-safe `to_save_dict()` / `from_save_dict()` for SaveGame Format-3 `NOTB` section 255.

const FORMAT_ID := "realm-m6-notables-v2"
const FORMAT_VERSION := 1

# SIM_CONTRACT.md §7.1 exact 8 trait axes in storage order
const TRAIT_NAMES := ["bold", "kind", "honest", "greedy", "pious", "ambitious", "loyal", "hot"]
const T_BOLD := 0
const T_KIND := 1
const T_HONEST := 2
const T_GREEDY := 3
const T_PIOUS := 4
const T_AMBITIOUS := 5
const T_LOYAL := 6
const T_HOT := 7

const TRAIT_COMPAT_WEIGHTS := [1, 3, 3, 1, 1, 1, 1, 1]

# SIM_CONTRACT.md §6.7 supported v1 succession laws
const SUCCESSION_LAWS := ["primogeniture", "elective"]

# SIM_CONTRACT.md §6.4 canonical basic8 goods order
const BASIC8_GOODS := ["grain", "meat_fish", "timber", "stone", "iron", "tools_weapons", "cloth", "luxury"]
const BASIC8_BASE_PRICES := {
	"grain": 1.0,
	"meat_fish": 1.5,
	"timber": 1.2,
	"stone": 2.0,
	"iron": 4.0,
	"tools_weapons": 8.0,
	"cloth": 3.0,
	"luxury": 20.0,
}

# SIM_CONTRACT.md §6.12 EventKind numeric codes (append-only contract enum)
const EV_DEATH := 2
const EV_SUCCESSION := 3
const EV_PLOT_FORMED := 9
const EV_PLOT_JOINED := 10
const EV_PLOT_REVEALED := 11
const EV_EXILE := 13
const EV_REVOLT := 14
const EV_PRICE_SHOCK := 18
const EV_PLOT_ABANDONED := 29
const EV_SUCCESSION_CRISIS := 30
const EV_AMBITION_FULFILLED := 48
const EV_AMBITION_THWARTED := 49
const EV_SITUATION_OPENED := 51
const EV_SITUATION_CLOSED := 52
const EV_SEIZURE := 54
const EV_POLICY_ENACTED := 72
const EV_POLICY_REPEALED := 73
const EV_VERDICT := 98
const EV_ELECTION := 99

# SIM_CONTRACT.md §6.11 SituationKind numeric indices
const SIT_SUCCESSION := 5
const SIT_PLOT_FORMING := 6
const SIT_AMBITION_BLOCKED := 8

const NOTABLE_STATUSES := ["free", "dead", "jailed", "wanted", "exiled"]
const AMBITION_STATES := ["active", "blocked", "fulfilled", "thwarted"]
const PLOT_STATES := ["forming", "executed", "exposed", "abandoned"]
const SITUATION_STATES := ["open", "resolved", "expired", "moot"]

const NAME_STYLE_OPTIONS: Array[String] = ["culture", "anglo", "norse", "latin", "fey", "mixed"]
const INDEPENDENT_POLITY_KINDS: Array[String] = ["colonies", "city_states", "free_holds"]
const STAGNATION_THRESHOLD_YEARS := 50

const CULTURE_MAIN_FAITHS := {
	"hearthfolk": "hearth_vigil",
	"saltmarch": "tide_covenant",
	"imperial": "sun_covenant",
	"highland": "stone_oath",
	"woodland": "green_ward",
	"steppe": "sky_riders",
}

const MINORITY_FAITH_POOL: Array[String] = [
	"hearth_vigil",
	"tide_covenant",
	"sun_covenant",
	"stone_oath",
	"green_ward",
	"sky_riders",
	"lantern_way",
	"ash_penitents",
]

const QUIRK_CATALOG: Array[String] = [
	"early_riser",
	"soft_spoken",
	"collects_maps",
	"hums_when_nervous",
	"counts_steps",
	"keeps_strict_ledgers",
	"feeds_stray_hounds",
	"fears_deep_water",
	"whittles_twigs",
	"quotes_old_proverbs",
	"polishes_boots_daily",
	"prefers_cold_tea",
]

const NAME_STYLE_POOLS := {
	"culture": {
		"given": ["Alden", "Maren", "Corin", "Tessa", "Bram", "Lina", "Garrick", "Sera"],
		"family": ["Valen", "Fenwick", "Oakes", "Redhill", "Marsh", "Brook", "Ashford", "Holt"],
	},
	"anglo": {
		"given": ["Eadric", "Aelfwyn", "Wulfric", "Goda", "Osric", "Edyth", "Leofric", "Hilda"],
		"family": ["Aethelwood", "Dunstan", "Aldbrook", "Whitmore", "Sutherton", "Thornbury", "Cromwell", "Langford"],
	},
	"norse": {
		"given": ["Bjorn", "Astrid", "Sigurd", "Freya", "Torsten", "Ingrid", "Halvar", "Runa"],
		"family": ["Skaldson", "Fjordholm", "Stormvik", "Kaldberg", "Ulfmark", "Norrheim", "Vinterfell", "Solvang"],
	},
	"latin": {
		"given": ["Cassius", "Livia", "Marcus", "Valeria", "Titus", "Aurelia", "Decimus", "Flavia"],
		"family": ["Valerius", "Severus", "Cornelia", "Marcellus", "Octavia", "Quintus", "Aemilius", "Fabia"],
	},
	"fey": {
		"given": ["Aeloria", "Sylvan", "Thaliel", "Lirien", "Caelum", "Vaelis", "Orophin", "Seraphin"],
		"family": ["Mistweave", "Dewpetal", "Starbough", "Glimmerfen", "Moonwhisper", "Briarveil", "Dawnleaf", "Gossamer"],
	},
}

# 6 trait-driven personal Ambitions
const AMBITION_CATALOG := {
	"claim_seat": {
		"id": "claim_seat",
		"label": "Claim the High Seat",
		"target_kind": "realm",
		"trait_weights": {"ambitious": 1.00, "bold": 0.55, "loyal": -0.45},
		"base_daily_gain": 0.065,
		"fulfill_summary": "Pressed dynastic standing to secure high council rank and renown.",
		"frustrate_summary": "Denied the seat; nurses a bitter grudge against the blocker.",
	},
	"monopolize_trade": {
		"id": "monopolize_trade",
		"label": "Monopolize the Grain Trade",
		"target_kind": "settlement",
		"trait_weights": {"greedy": 1.00, "ambitious": 0.50, "honest": -0.35},
		"base_daily_gain": 0.072,
		"fulfill_summary": "Cornered local granary contracts, swelling personal coffers.",
		"frustrate_summary": "Shut out of the market charter; profits stagnate.",
	},
	"crush_rival": {
		"id": "crush_rival",
		"label": "Crush a Court Rival",
		"target_kind": "person",
		"trait_weights": {"hot": 0.80, "kind": -0.90, "bold": 0.45},
		"base_daily_gain": 0.068,
		"fulfill_summary": "Disgraced their rival before the court, stripping them of standing.",
		"frustrate_summary": "Humiliated by their rival's endurance; plotting retaliation.",
	},
	"build_sanctuary": {
		"id": "build_sanctuary",
		"label": "Raise a Stone Sanctuary",
		"target_kind": "settlement",
		"trait_weights": {"pious": 1.00, "kind": 0.55, "greedy": -0.45},
		"base_daily_gain": 0.066,
		"fulfill_summary": "Consecrated a stone sanctuary, calming town unrest and earning fame.",
		"frustrate_summary": "Sanctuary stone left unlaid; local faithful murmur.",
	},
	"reform_law": {
		"id": "reform_law",
		"label": "Reform the Realm's Charter",
		"target_kind": "realm",
		"trait_weights": {"honest": 0.90, "loyal": 0.55, "hot": -0.45},
		"base_daily_gain": 0.064,
		"fulfill_summary": "Codified fairer realm customs, lifting legitimacy and cohesion.",
		"frustrate_summary": "Charter petitions buried in court obstruction.",
	},
	"raise_warband": {
		"id": "raise_warband",
		"label": "Raise a Sworn Warband",
		"target_kind": "settlement",
		"trait_weights": {"bold": 0.95, "hot": 0.45, "loyal": 0.40},
		"base_daily_gain": 0.070,
		"fulfill_summary": "Mustered a sworn company of blades, elevating martial renown.",
		"frustrate_summary": "Recruits dispersed before banners could be raised.",
	},
}

# 5 Conspiracy Plot Kinds
const PLOT_CATALOG := {
	"assassinate_ruler": {
		"id": "assassinate_ruler",
		"label": "Assassinate the Sovereign",
		"base_daily_progress": 0.095,
		"base_secrecy": 0.84,
		"base_leak_rate": 0.045,
		"crime_name": "high treason and regicide",
	},
	"usurp_seat": {
		"id": "usurp_seat",
		"label": "Usurp the Ruling Seat",
		"base_daily_progress": 0.088,
		"base_secrecy": 0.80,
		"base_leak_rate": 0.052,
		"crime_name": "sedition and usurpation",
	},
	"embezzle_tithe": {
		"id": "embezzle_tithe",
		"label": "Embezzle the Crown Tithe",
		"base_daily_progress": 0.105,
		"base_secrecy": 0.88,
		"base_leak_rate": 0.036,
		"crime_name": "theft from the realm treasury",
	},
	"frame_rival": {
		"id": "frame_rival",
		"label": "Frame a Court Rival",
		"base_daily_progress": 0.110,
		"base_secrecy": 0.86,
		"base_leak_rate": 0.040,
		"crime_name": "forgery and false accusation",
	},
	"sabotage_granary": {
		"id": "sabotage_granary",
		"label": "Sabotage the Town Granary",
		"base_daily_progress": 0.100,
		"base_secrecy": 0.82,
		"base_leak_rate": 0.048,
		"crime_name": "arson and granary sabotage",
	},
}

# 6 Realm/Settlement Policies With Measurable World Surfaces
# Every `policy_tag` matches data/cultures/_shared.json -> policy_tags
const POLICY_CATALOG := {
	"grain_tariff": {
		"id": "grain_tariff",
		"label": "Grain Bridge & Gate Tariff",
		"policy_tag": "tolls",
		"procl_key": "tolls",
		"amount_text": "three pence per sack",
		"price_deltas": {"grain": 0.28, "meat_fish": 0.10, "cloth": 0.05},
		"tax_delta": 0.08,
		"guard_patrol_delta": 0.05,
		"fine_mult_delta": 0.10,
		"curfew_active": false,
		"plot_secrecy_drain": 0.0,
		"unrest_delta": 0.12,
		"legitimacy_delta": -0.02,
		"treasury_bonus": 45.0,
		"base_approval": -8.0,
		"trait_affinity": {"greedy": 0.90, "ambitious": 0.35, "kind": -0.85, "honest": -0.35},
		"rumour_tags": ["policy:grain_tariff", "surface:toll_booth", "rumour:dear_bread", "caravan:reroute"],
		"surface_prop": "Toll booths & chalk tariff slates on bridges and market gates",
		"conflicts_with": ["free_charter"],
	},
	"curfew_watch": {
		"id": "curfew_watch",
		"label": "Dusk Bell & Night Watch Curfew",
		"policy_tag": "curfew",
		"procl_key": "curfew",
		"amount_text": "dusk bell to dawn",
		"price_deltas": {"luxury": 0.06, "cloth": 0.04},
		"tax_delta": 0.01,
		"guard_patrol_delta": 0.45,
		"fine_mult_delta": 0.50,
		"curfew_active": true,
		"plot_secrecy_drain": 0.045,
		"unrest_delta": 0.09,
		"legitimacy_delta": 0.01,
		"treasury_bonus": 10.0,
		"base_approval": -4.0,
		"trait_affinity": {"loyal": 0.70, "hot": -0.55, "bold": -0.80},
		"rumour_tags": ["policy:curfew_watch", "surface:dusk_bell", "surface:lantern_patrols", "rumour:watch_stops"],
		"surface_prop": "Dusk curfew bell, shuttered taverns, and lantern watch patrols",
		"conflicts_with": [],
	},
	"sanctuary_tithe": {
		"id": "sanctuary_tithe",
		"label": "Temple Sanctuary Tenth-Tithe",
		"policy_tag": "tithes",
		"procl_key": "tithes",
		"amount_text": "one part in ten",
		"price_deltas": {"grain": 0.08, "cloth": 0.10},
		"tax_delta": 0.06,
		"guard_patrol_delta": 0.05,
		"fine_mult_delta": 0.10,
		"curfew_active": false,
		"plot_secrecy_drain": 0.01,
		"unrest_delta": 0.05,
		"legitimacy_delta": 0.06,
		"treasury_bonus": 32.0,
		"base_approval": -3.0,
		"trait_affinity": {"pious": 1.00, "honest": 0.35, "greedy": -0.75},
		"rumour_tags": ["policy:sanctuary_tithe", "surface:tithe_collector", "rumour:temple_coffers"],
		"surface_prop": "Tithe collectors at household doors and gilded temple banners",
		"conflicts_with": [],
	},
	"conscription_levy": {
		"id": "conscription_levy",
		"label": "Household Muster & Levy",
		"policy_tag": "conscription",
		"procl_key": "conscription",
		"amount_text": "one able hand per hearth",
		"price_deltas": {"grain": 0.18, "tools_weapons": 0.25, "iron": 0.15},
		"tax_delta": 0.04,
		"guard_patrol_delta": 0.35,
		"fine_mult_delta": 0.20,
		"curfew_active": false,
		"plot_secrecy_drain": 0.015,
		"unrest_delta": 0.16,
		"legitimacy_delta": -0.04,
		"treasury_bonus": 0.0,
		"base_approval": -10.0,
		"trait_affinity": {"bold": 0.90, "loyal": 0.60, "kind": -0.75},
		"rumour_tags": ["policy:conscription_levy", "surface:recruiting_sergeant", "rumour:empty_fields"],
		"surface_prop": "Recruiting sergeant & pike racks in the square; thin harvest crews",
		"conflicts_with": [],
	},
	"free_charter": {
		"id": "free_charter",
		"label": "Free Market & Open Roads Charter",
		"policy_tag": "open_market",
		"procl_key": "open_market",
		"amount_text": "zero gate toll",
		"price_deltas": {"grain": -0.15, "cloth": -0.12, "luxury": -0.10, "meat_fish": -0.08},
		"tax_delta": -0.05,
		"guard_patrol_delta": -0.10,
		"fine_mult_delta": -0.15,
		"curfew_active": false,
		"plot_secrecy_drain": -0.01,
		"unrest_delta": -0.12,
		"legitimacy_delta": 0.05,
		"treasury_bonus": -12.0,
		"base_approval": 8.0,
		"trait_affinity": {"kind": 0.65, "honest": 0.50, "greedy": -0.60},
		"rumour_tags": ["policy:free_charter", "surface:open_stalls", "rumour:cheap_loaf", "caravan:boom"],
		"surface_prop": "Unbarred market gates, overflowing stalls, and foreign caravan banners",
		"conflicts_with": ["grain_tariff"],
	},
	"hearth_fire_code": {
		"id": "hearth_fire_code",
		"label": "Hearth & Bucket-Chain Fire Code",
		"policy_tag": "fire_watch",
		"procl_key": "fire_watch",
		"amount_text": "two water buckets per roof",
		"price_deltas": {"timber": 0.10, "stone": -0.05},
		"tax_delta": 0.02,
		"guard_patrol_delta": 0.20,
		"fine_mult_delta": 0.15,
		"curfew_active": false,
		"plot_secrecy_drain": 0.015,
		"unrest_delta": -0.04,
		"legitimacy_delta": 0.04,
		"treasury_bonus": 6.0,
		"base_approval": 3.0,
		"trait_affinity": {"hot": -0.65, "kind": 0.55, "honest": 0.45, "greedy": -0.55},
		"rumour_tags": ["policy:hearth_fire_code", "surface:bucket_racks", "rumour:fire_wardens"],
		"surface_prop": "Painted bucket racks under every eave and chimney wardens on patrol",
		"conflicts_with": [],
	},
}

var world_seed: int = 1
var sim_day: int = 1
var sim_tick: int = 1440
var source_label: String = "uninitialized"
var live_chronicle_hash: String = ""

# Optional Step 0 NoticeFeed sink (receives political events & situation updates for registered slots)
var notice_feed: NoticeFeed = null

# Configurable knobs (aligned to data/config/schema.json)
var law_harshness: float = 1.0
var election_volatility: float = 1.0
var plot_rate_scale: float = 1.0
var succession_crisis_rate: float = 1.0
var ambition_stall_days: int = 8
var systems_plots: bool = true
var systems_succession_crises: bool = true

# Wave 9C society, politics & dynamism knobs (aligned to data/config/schema.json)
var knob_talent_spread: float = 1.0
var knob_faith_diversity: float = 1.0
var knob_quirk_min: int = 2
var knob_quirk_max: int = 3
var knob_memory_cap: int = 32
var knob_name_style: String = "culture"
var knob_policy_churn: float = 1.0
var knob_independents: Array[String] = ["free_holds"]
var knob_stagnation_guard: bool = true
var knob_border_blend: float = 0.25

# Stagnation & autonomous policy churn trackers
var stagnation_years: int = 0
var last_political_change_day: int = 1
var _realm_last_policy_day: Dictionary = {}   # int realm_id -> int sim_day

# Canonical entity tables (all keyed by exact int IDs in memory)
var realms: Dictionary = {}          # int -> Dictionary
var settlements: Dictionary = {}     # int -> Dictionary
var notables: Dictionary = {}        # int -> Dictionary
var plots: Dictionary = {}           # int -> Dictionary
var situations: Dictionary = {}      # int -> Dictionary
var events: Array[Dictionary] = []
var proclamations: Array[Dictionary] = []
var succession_records: Array[Dictionary] = []

# Slot-keyed election endorsements (realm_id -> Dictionary(slot: int -> Dictionary))
var endorsements_by_realm: Dictionary = {}

# Monotonic serial counters (int64 safe)
var next_event_id: int = 1001
var next_plot_id: int = 5001
var next_situation_id: int = 7001
var next_proclamation_id: int = 9001

# Loaded static reference data from data/
var _culture_policy_tags: Dictionary = {}
var _doc_symbols: Dictionary = {}


func _init(seed_val: int = 1, p_notice_feed: NoticeFeed = null) -> void:
	var zzt := Time.get_ticks_usec()
	world_seed = seed_val
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _init:440")
	notice_feed = p_notice_feed
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _init:441")
	_load_reference_data()


func _load_reference_data() -> void:
	var zzt := Time.get_ticks_usec()
	var shared: Variant = DataRoot.load_json("cultures/_shared.json")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _load_reference_data:446")
	if shared is Dictionary and (shared as Dictionary).get("policy_tags") is Dictionary:
		_culture_policy_tags = ((shared as Dictionary)["policy_tags"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _load_reference_data:448")
	var doc_theme: Variant = DataRoot.load_json(DataPacks.theme_rel("dialogue/documents.json"))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _load_reference_data:449")
	if doc_theme is Dictionary and (doc_theme as Dictionary).get("symbols") is Dictionary:
		_doc_symbols = ((doc_theme as Dictionary)["symbols"] as Dictionary).duplicate(true)


func reset_state(new_seed: int = -1) -> void:
	var zzt := Time.get_ticks_usec()
	if new_seed != -1:
		world_seed = new_seed
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:456")
	sim_day = 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:457")
	sim_tick = 1440
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:458")
	source_label = "reset"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:459")
	live_chronicle_hash = ""
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:460")
	realms.clear()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:461")
	settlements.clear()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:462")
	notables.clear()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:463")
	plots.clear()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:464")
	situations.clear()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:465")
	events.clear()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:466")
	proclamations.clear()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:467")
	succession_records.clear()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:468")
	endorsements_by_realm.clear()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:469")
	next_event_id = 1001
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:470")
	next_plot_id = 5001
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:471")
	next_situation_id = 7001
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:472")
	next_proclamation_id = 9001
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:473")
	stagnation_years = 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:474")
	last_political_change_day = 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd reset_state:475")
	_realm_last_policy_day.clear()


static func _is_finite_number(v: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	if v is bool:
		return false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _is_finite_number:481")
	if v is int:
		return true
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _is_finite_number:483")
	if v is float:
		return is_finite(float(v))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _is_finite_number:485")
	return false


static func _is_valid_digest_hex(s: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if s.length() != 64 and s.length() != 16:
		return false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _is_valid_digest_hex:491")
	for i in s.length():
		var c := s.unicode_at(i)
		var ok := (c >= 48 and c <= 57) or (c >= 97 and c <= 102)
		if not ok:
			return false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _is_valid_digest_hex:496")
	return true


## Recursively unwraps {"$i64": "<16 lowercase hex>"} while preserving already-decoded int64s
## (supports both direct to_save_dict() payloads and SaveGame/RealmRng.parse_json_safe outputs).
static func decode_i64_tree(v: Variant, depth: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if depth > 128:
		return {"ok": false, "value": null, "error": "nesting depth exceeded"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd decode_i64_tree:504")
	if v == null or v is bool or v is String:
		return {"ok": true, "value": v, "error": ""}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd decode_i64_tree:506")
	if v is StringName:
		return {"ok": true, "value": String(v), "error": ""}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd decode_i64_tree:508")
	if v is int:
		return {"ok": true, "value": int(v), "error": ""}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd decode_i64_tree:510")
	if v is float:
		var fv := float(v)
		if not is_finite(fv):
			return {"ok": false, "value": null, "error": "non-finite float in payload"}
		return {"ok": true, "value": fv, "error": ""}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd decode_i64_tree:515")
	if v is Array:
		var out_a: Array = []
		for item in (v as Array):
			var d := decode_i64_tree(item, depth + 1)
			if not bool(d["ok"]):
				return d
			out_a.append(d["value"])
		return {"ok": true, "value": out_a, "error": ""}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd decode_i64_tree:523")
	if v is Dictionary:
		var dd: Dictionary = v
		if dd.has(RealmRng.I64_TAG):
			if dd.size() != 1 or not (dd[RealmRng.I64_TAG] is String):
				return {"ok": false, "value": null, "error": "malformed $i64 value"}
			var parsed := RealmRng.from_hex64(String(dd[RealmRng.I64_TAG]), true)
			if not bool(parsed["ok"]):
				return {"ok": false, "value": null, "error": String(parsed["error"])}
			return {"ok": true, "value": int(parsed["value"]), "error": ""}
		var out_d: Dictionary = {}
		for k in dd.keys():
			var d := decode_i64_tree(dd[k], depth + 1)
			if not bool(d["ok"]):
				return d
			out_d[String(k)] = d["value"]
		return {"ok": true, "value": out_d, "error": ""}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd decode_i64_tree:539")
	return {"ok": false, "value": null, "error": "unsupported variant type"}


## Atomic knob configuration: validates every key before mutating state.
func configure(overrides: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var next_harsh := law_harshness
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:545")
	var next_evol := election_volatility
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:546")
	var next_prate := plot_rate_scale
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:547")
	var next_scrate := succession_crisis_rate
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:548")
	var next_stall := ambition_stall_days
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:549")
	var next_splots := systems_plots
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:550")
	var next_scrisis := systems_succession_crises
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:551")
	var next_tspread := knob_talent_spread
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:552")
	var next_fdiv := knob_faith_diversity
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:553")
	var next_qmin := knob_quirk_min
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:554")
	var next_qmax := knob_quirk_max
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:555")
	var next_mcap := knob_memory_cap
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:556")
	var next_nstyle := knob_name_style
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:557")
	var next_pchurn := knob_policy_churn
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:558")
	var next_indep := knob_independents.duplicate()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:559")
	var next_stag := knob_stagnation_guard
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:560")
	var next_bblend := knob_border_blend

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:562")
	for k_v in overrides.keys():
		var k := String(k_v)
		var v: Variant = overrides[k_v]
		match k:
			"law_harshness", "politics.law_harshness":
				if not _is_finite_number(v):
					return {"ok": false, "error": "invalid law_harshness"}
				var fv := float(v)
				if fv < 0.0 or fv > 2.0:
					return {"ok": false, "error": "law_harshness out of range [0.0, 2.0]"}
				next_harsh = fv
			"election_volatility", "politics.election_volatility":
				if not _is_finite_number(v):
					return {"ok": false, "error": "invalid election_volatility"}
				var fv := float(v)
				if fv < 0.0 or fv > 2.0:
					return {"ok": false, "error": "election_volatility out of range [0.0, 2.0]"}
				next_evol = fv
			"plot_rate_scale", "politics.plot_rate":
				if v is String or v is StringName:
					var ps := String(v).strip_edges().to_lower()
					const PLOT_RATE_ENUM := {"none": 0.0, "low": 0.5, "medium": 1.0, "high": 1.5, "rampant": 2.5}
					if not PLOT_RATE_ENUM.has(ps):
						return {"ok": false, "error": "invalid politics.plot_rate enum: %s" % ps}
					next_prate = float(PLOT_RATE_ENUM[ps])
				else:
					if not _is_finite_number(v):
						return {"ok": false, "error": "invalid plot_rate_scale"}
					var fv := float(v)
					if fv < 0.0 or fv > 3.0:
						return {"ok": false, "error": "plot_rate_scale out of range [0.0, 3.0]"}
					next_prate = fv
			"succession_crisis_rate", "politics.succession_crisis_rate":
				if not _is_finite_number(v):
					return {"ok": false, "error": "invalid succession_crisis_rate"}
				var fv := float(v)
				if fv < 0.0 or fv > 3.0:
					return {"ok": false, "error": "succession_crisis_rate out of range [0.0, 3.0]"}
				next_scrate = fv
			"ambition_stall_days":
				if not (v is int) or (v is bool) or int(v) < 1 or int(v) > 60:
					return {"ok": false, "error": "ambition_stall_days must be int in [1, 60]"}
				next_stall = int(v)
			"systems_plots", "systems.plots":
				if not (v is bool):
					return {"ok": false, "error": "systems.plots must be bool"}
				next_splots = bool(v)
			"systems_succession_crises", "systems.succession_crises":
				if not (v is bool):
					return {"ok": false, "error": "systems.succession_crises must be bool"}
				next_scrisis = bool(v)
			"talent_spread", "people.talent_spread":
				if not _is_finite_number(v):
					return {"ok": false, "error": "invalid people.talent_spread"}
				var fv := float(v)
				if fv < 0.0 or fv > 3.0:
					return {"ok": false, "error": "people.talent_spread out of range [0.0, 3.0]"}
				next_tspread = fv
			"faith_diversity", "people.faith_diversity":
				if not _is_finite_number(v):
					return {"ok": false, "error": "invalid people.faith_diversity"}
				var fv := float(v)
				if fv < 0.0 or fv > 3.0:
					return {"ok": false, "error": "people.faith_diversity out of range [0.0, 3.0]"}
				next_fdiv = fv
			"quirk_count", "people.quirk_count":
				var qp := _parse_quirk_count(v)
				if not bool(qp["ok"]):
					return qp
				next_qmin = int(qp["min"])
				next_qmax = int(qp["max"])
			"memory_cap", "people.memory_cap":
				if not _is_finite_number(v):
					return {"ok": false, "error": "invalid people.memory_cap"}
				var mv := int(round(float(v)))
				if mv < 8 or mv > 64:
					return {"ok": false, "error": "people.memory_cap out of range [8, 64]"}
				next_mcap = mv
			"name_style", "people.name_style":
				if not (v is String or v is StringName):
					return {"ok": false, "error": "invalid people.name_style"}
				var ns := String(v).strip_edges().to_lower()
				if not (ns in NAME_STYLE_OPTIONS):
					return {"ok": false, "error": "invalid people.name_style option: %s" % ns}
				next_nstyle = ns
			"policy_churn", "politics.policy_churn":
				if not _is_finite_number(v):
					return {"ok": false, "error": "invalid politics.policy_churn"}
				var fv := float(v)
				if fv < 0.0 or fv > 3.0:
					return {"ok": false, "error": "politics.policy_churn out of range [0.0, 3.0]"}
				next_pchurn = fv
			"independents", "politics.independents":
				var ip := _parse_independents(v)
				if not bool(ip["ok"]):
					return ip
				next_indep = ip["values"]
			"stagnation_guard", "sim.stagnation_guard":
				if not (v is bool):
					return {"ok": false, "error": "sim.stagnation_guard must be bool"}
				next_stag = bool(v)
			"border_blend", "culture.border_blend":
				if not _is_finite_number(v):
					return {"ok": false, "error": "invalid culture.border_blend"}
				var fv := float(v)
				if fv < 0.0 or fv > 1.0:
					return {"ok": false, "error": "culture.border_blend out of range [0.0, 1.0]"}
				next_bblend = fv
			_:
				return {"ok": false, "error": "unknown knob: %s" % k}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:673")
	law_harshness = next_harsh
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:674")
	election_volatility = next_evol
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:675")
	plot_rate_scale = next_prate
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:676")
	succession_crisis_rate = next_scrate
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:677")
	ambition_stall_days = next_stall
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:678")
	systems_plots = next_splots
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:679")
	systems_succession_crises = next_scrisis
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:680")
	knob_talent_spread = next_tspread
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:681")
	knob_faith_diversity = next_fdiv
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:682")
	knob_quirk_min = next_qmin
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:683")
	knob_quirk_max = next_qmax
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:684")
	knob_memory_cap = next_mcap
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:685")
	knob_name_style = next_nstyle
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:686")
	knob_policy_churn = next_pchurn
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:687")
	knob_independents = next_indep
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:688")
	knob_stagnation_guard = next_stag
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:689")
	knob_border_blend = next_bblend
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:690")
	_enforce_notable_knob_invariants()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd configure:691")
	return {"ok": true, "error": ""}


## Tolerant session-level knob ingestion: filters any full world `config_overrides` Dictionary for all
## NotablesV2Sim keys (existing + Wave 9C society/politics/dynamism), ignoring unrelated subsystem keys.
func apply_knobs(overrides: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if overrides.is_empty():
		return {"ok": true, "applied": [], "error": ""}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_knobs:699")
	var recognized := [
		"law_harshness", "politics.law_harshness",
		"election_volatility", "politics.election_volatility",
		"plot_rate_scale", "politics.plot_rate",
		"succession_crisis_rate", "politics.succession_crisis_rate",
		"ambition_stall_days",
		"systems_plots", "systems.plots",
		"systems_succession_crises", "systems.succession_crises",
		"talent_spread", "people.talent_spread",
		"faith_diversity", "people.faith_diversity",
		"quirk_count", "people.quirk_count",
		"memory_cap", "people.memory_cap",
		"name_style", "people.name_style",
		"policy_churn", "politics.policy_churn",
		"independents", "politics.independents",
		"stagnation_guard", "sim.stagnation_guard",
		"border_blend", "culture.border_blend",
	]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_knobs:717")
	var filtered: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_knobs:718")
	var applied: Array[String] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_knobs:719")
	for k: String in recognized:
		if not overrides.has(k):
			continue
		var v: Variant = overrides[k]
		if k in ["memory_cap", "people.memory_cap"] and _is_finite_number(v):
			filtered[k] = clampi(int(round(float(v))), 8, 64)
		elif k in ["talent_spread", "people.talent_spread", "faith_diversity", "people.faith_diversity", "policy_churn", "politics.policy_churn"] and _is_finite_number(v):
			filtered[k] = clampf(float(v), 0.0, 3.0)
		elif k in ["border_blend", "culture.border_blend"] and _is_finite_number(v):
			filtered[k] = clampf(float(v), 0.0, 1.0)
		else:
			filtered[k] = v
		applied.append(k)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_knobs:732")
	if filtered.is_empty():
		return {"ok": true, "applied": [], "error": ""}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_knobs:734")
	var res := configure(filtered)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_knobs:735")
	res["applied"] = applied if bool(res.get("ok", false)) else []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_knobs:736")
	return res


static func _parse_quirk_count(v: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if v is int and not (v is bool):
		var c := clampi(int(v), 0, 5)
		return {"ok": true, "min": c, "max": c, "error": ""}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _parse_quirk_count:743")
	if v is float and is_finite(float(v)):
		var c := clampi(int(round(float(v))), 0, 5)
		return {"ok": true, "min": c, "max": c, "error": ""}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _parse_quirk_count:746")
	if v is Array:
		var arr: Array = v
		if arr.size() != 2:
			return {"ok": false, "error": "people.quirk_count array must have length 2"}
		if not _is_finite_number(arr[0]) or not _is_finite_number(arr[1]):
			return {"ok": false, "error": "people.quirk_count bounds must be numeric"}
		var lo := clampi(int(round(float(arr[0]))), 0, 5)
		var hi := clampi(int(round(float(arr[1]))), 0, 5)
		if lo > hi:
			var tmp := lo
			lo = hi
			hi = tmp
		return {"ok": true, "min": lo, "max": hi, "error": ""}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _parse_quirk_count:759")
	return {"ok": false, "error": "invalid people.quirk_count (expected int or [min, max])"}


static func _parse_independents(v: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (v is Array):
		return {"ok": false, "error": "politics.independents must be Array of Strings"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _parse_independents:765")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _parse_independents:766")
	var seen: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _parse_independents:767")
	for item_v in (v as Array):
		if not (item_v is String or item_v is StringName):
			return {"ok": false, "error": "politics.independents entries must be Strings"}
		var s := String(item_v).strip_edges().to_lower()
		if not (s in INDEPENDENT_POLITY_KINDS):
			return {"ok": false, "error": "invalid politics.independents option: %s" % s}
		if not seen.has(s):
			seen[s] = true
			out.append(s)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _parse_independents:776")
	out.sort()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _parse_independents:777")
	return {"ok": true, "values": out, "error": ""}


func _enforce_notable_knob_invariants() -> void:
	var zzt := Time.get_ticks_usec()
	for nid: int in _sorted_int_keys(notables):
		var n: Dictionary = notables[nid]
		if n.has("memories") and n["memories"] is Array:
			var mems: Array = n["memories"]
			while mems.size() > knob_memory_cap:
				mems.remove_at(0)
		if not is_equal_approx(knob_faith_diversity, 1.0):
			n["faith_id"] = resolve_notable_faith(nid, String(n.get("culture_id", "hearthfolk")))
		if knob_quirk_min != 2 or knob_quirk_max != 3:
			n["quirks"] = generate_notable_quirks(nid)


# ------------------------------------------------------------------------------
# Wave 9C Helpers: Talent Spread, Faith Diversity, Quirks, Memory Ring, Names,
# Policy Churn, Independent Polities & Stagnation Guard
# ------------------------------------------------------------------------------

## Scales an attribute/skill vector around `baseline` using `people.talent_spread`.
func apply_talent_spread(base_attrs: Array, baseline: int = 55) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_talent_spread:801")
	for v_i in base_attrs:
		var raw := int(v_i)
		if is_equal_approx(knob_talent_spread, 1.0):
			out.append(raw)
		else:
			var scaled := int(round(float(baseline) + (float(raw) - float(baseline)) * knob_talent_spread))
			out.append(clampi(scaled, 5, 100))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_talent_spread:808")
	return out


func generate_notable_attributes(notable_id: int, baseline: int = 60) -> Array:
	var zzt := Time.get_ticks_usec()
	var raw: Array = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_attributes:813")
	for ai in 5:
		raw.append(RealmRng.draw_int_range(world_seed, notable_id, RealmRng.STREAM_GEN_ATTRIBUTES, 20 + ai, 0, 35, 85))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_attributes:815")
	return apply_talent_spread(raw, baseline)


## Resolves deterministic notable faith under `people.faith_diversity` (`0.0` = strictly culture's main faith).
func resolve_notable_faith(notable_id: int, culture_id: String = "hearthfolk") -> String:
	var zzt := Time.get_ticks_usec()
	var main_faith := String(CULTURE_MAIN_FAITHS.get(culture_id.strip_edges().to_lower(), "hearth_vigil"))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_notable_faith:821")
	if knob_faith_diversity <= 0.0:
		return main_faith
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_notable_faith:823")
	var minority_prob := clampf(0.18 * knob_faith_diversity, 0.0, 0.92)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_notable_faith:824")
	var roll := RealmRng.draw_float01(world_seed, notable_id, RealmRng.STREAM_GEN_FAITH, 1, 0)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_notable_faith:825")
	if roll >= minority_prob:
		return main_faith
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_notable_faith:827")
	var alts: Array[String] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_notable_faith:828")
	for fid: String in MINORITY_FAITH_POOL:
		if fid != main_faith:
			alts.append(fid)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_notable_faith:831")
	var pick := RealmRng.draw_int_range(world_seed, notable_id, RealmRng.STREAM_GEN_FAITH, 2, 0, 0, alts.size() - 1)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_notable_faith:832")
	return alts[pick]


func get_notable_faith(notable_id: int, culture_id: String = "hearthfolk") -> String:
	var zzt := Time.get_ticks_usec()
	if notables.has(notable_id):
		var n: Dictionary = notables[notable_id]
		if n.has("faith_id") and n["faith_id"] is String:
			return String(n["faith_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd get_notable_faith:840")
	return resolve_notable_faith(notable_id, culture_id)


func get_quirk_range() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	return [knob_quirk_min, knob_quirk_max]


## Deterministically assigns `[knob_quirk_min, knob_quirk_max]` distinct quirks via `RealmRng`.
func generate_notable_quirks(notable_id: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var count := knob_quirk_min
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_quirks:850")
	if knob_quirk_max > knob_quirk_min:
		count = RealmRng.draw_int_range(world_seed, notable_id, RealmRng.STREAM_GEN_QUIRKS, 0, 0, knob_quirk_min, knob_quirk_max)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_quirks:852")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_quirks:853")
	if count <= 0:
		return out
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_quirks:855")
	var pool: Array[String] = QUIRK_CATALOG.duplicate()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_quirks:856")
	var n_pick := mini(count, pool.size())
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_quirks:857")
	for i in n_pick:
		var idx := RealmRng.draw_int_range(world_seed, notable_id, RealmRng.STREAM_GEN_QUIRKS, 1 + i, 0, 0, pool.size() - 1)
		out.append(pool[idx])
		pool.remove_at(idx)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_quirks:861")
	return out


func get_notable_quirks(notable_id: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	if notables.has(notable_id):
		var n: Dictionary = notables[notable_id]
		if n.has("quirks") and n["quirks"] is Array:
			var out: Array[String] = []
			for qv in (n["quirks"] as Array):
				out.append(String(qv))
			return out
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd get_notable_quirks:872")
	return generate_notable_quirks(notable_id)


## Appends a memory onto a notable's bounded ring buffer capped at `people.memory_cap` (`[8, 64]`).
func record_memory(notable_id: int, kind: String, summary: String, meta: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not notables.has(notable_id):
		return {"ok": false, "error": "unknown notable_id: %d" % notable_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd record_memory:879")
	var n: Dictionary = notables[notable_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd record_memory:880")
	if not n.has("memories") or not (n["memories"] is Array):
		n["memories"] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd record_memory:882")
	var mems: Array = n["memories"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd record_memory:883")
	mems.append({
		"day": sim_day,
		"tick": sim_tick,
		"kind": kind,
		"summary": summary,
		"meta": meta.duplicate(true),
	})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd record_memory:890")
	var trimmed := 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd record_memory:891")
	while mems.size() > knob_memory_cap:
		mems.remove_at(0)
		trimmed += 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd record_memory:894")
	return {
		"ok": true,
		"notable_id": notable_id,
		"count": mems.size(),
		"cap": knob_memory_cap,
		"trimmed": trimmed,
	}


func get_notable_memories(notable_id: int) -> Array:
	var zzt := Time.get_ticks_usec()
	if not notables.has(notable_id):
		return []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd get_notable_memories:906")
	var n: Dictionary = notables[notable_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd get_notable_memories:907")
	if n.has("memories") and n["memories"] is Array:
		return (n["memories"] as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd get_notable_memories:909")
	return []


## Generates a deterministic notable full name honoring `people.name_style`.
func generate_notable_name(culture_id: String, seed_tag: int) -> String:
	var zzt := Time.get_ticks_usec()
	var c_salt := RealmRng.hash_string(culture_id.strip_edges().to_lower()) & 0xFFFF
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_name:915")
	var given_style := knob_name_style
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_name:916")
	var family_style := knob_name_style
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_name:917")
	if knob_name_style == "mixed":
		var styles: Array[String] = ["anglo", "norse", "latin", "fey"]
		given_style = styles[RealmRng.draw_int_range(world_seed, seed_tag, RealmRng.STREAM_GEN_NAME, 1, c_salt, 0, styles.size() - 1)]
		family_style = styles[RealmRng.draw_int_range(world_seed, seed_tag, RealmRng.STREAM_GEN_NAME, 2, c_salt, 0, styles.size() - 1)]
	elif not NAME_STYLE_POOLS.has(knob_name_style):
		given_style = "culture"
		family_style = "culture"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_name:924")
	var givens: Array = (NAME_STYLE_POOLS[given_style] as Dictionary)["given"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_name:925")
	var families: Array = (NAME_STYLE_POOLS[family_style] as Dictionary)["family"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_name:926")
	var gi := RealmRng.draw_int_range(world_seed, seed_tag, RealmRng.STREAM_GEN_NAME, 10, c_salt, 0, givens.size() - 1)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_name:927")
	var fi := RealmRng.draw_int_range(world_seed, seed_tag, RealmRng.STREAM_GEN_NAME, 11, c_salt, 0, families.size() - 1)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd generate_notable_name:928")
	return "%s %s" % [String(givens[gi]), String(families[fi])]


static func _culture_name_pool_key(culture_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	match culture_id.strip_edges().to_lower():
		"imperial", "latin", "sun_empire":
			return "latin"
		"fjordfolk", "norse", "northern", "highland":
			return "norse"
		"woodland", "fey", "sylvan", "hedgefolk":
			return "fey"
		"hearthfolk", "anglo", "clanfolk":
			return "anglo"
		_:
			return "culture"


## Resolves border household / notable culture, naming & look blend under `culture.border_blend` (`[0.0, 1.0]`).
## At `0.0`: strictly `0%` neighbour-culture blend; at `1.0`: `100%` blended border households.
func resolve_border_culture(primary_culture: String, neighbor_culture: String, seed_tag: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p_c := primary_culture.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:949")
	if p_c == "":
		p_c = "hearthfolk"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:951")
	var n_c := neighbor_culture.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:952")
	var blended := false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:953")
	if n_c != "" and n_c != p_c:
		if knob_border_blend >= 1.0:
			blended = true
		elif knob_border_blend > 0.0:
			var pair_salt := RealmRng.hash_string(p_c + ":" + n_c) & 0xFFFF
			var roll := RealmRng.draw_float01(world_seed, seed_tag, RealmRng.STREAM_GEN_NAME, 77, pair_salt)
			blended = roll < knob_border_blend

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:961")
	var eff_culture := n_c if blended else p_c
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:962")
	var pool_k := _culture_name_pool_key(eff_culture)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:963")
	var givens: Array = (NAME_STYLE_POOLS[pool_k] as Dictionary)["given"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:964")
	var families: Array = (NAME_STYLE_POOLS[pool_k] as Dictionary)["family"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:965")
	var c_salt := RealmRng.hash_string(eff_culture) & 0xFFFF
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:966")
	var gi := RealmRng.draw_int_range(world_seed, seed_tag, RealmRng.STREAM_GEN_NAME, 78, c_salt, 0, givens.size() - 1)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:967")
	var fi := RealmRng.draw_int_range(world_seed, seed_tag, RealmRng.STREAM_GEN_NAME, 79, c_salt, 0, families.size() - 1)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:968")
	var h_name := "%s %s" % [String(givens[gi]), String(families[fi])]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_border_culture:969")
	return {
		"primary_culture": p_c,
		"neighbor_culture": n_c,
		"culture_id": eff_culture,
		"name_culture": eff_culture,
		"look_culture": eff_culture,
		"blended": blended,
		"dual_heritage": blended,
		"border_blend": knob_border_blend,
		"household_name": h_name,
	}


## Applies border culture assignment onto an existing notable under `culture.border_blend`.
func assign_border_household_culture(notable_id: int, primary_culture: String, neighbor_culture: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prof := resolve_border_culture(primary_culture, neighbor_culture, notable_id)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_border_household_culture:985")
	if notables.has(notable_id):
		var n: Dictionary = notables[notable_id]
		n["culture_id"] = String(prof["culture_id"])
		n["border_blended"] = bool(prof["blended"])
		if bool(prof["blended"]):
			n["border_household_name"] = String(prof["household_name"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_border_household_culture:991")
	return prof


func allowed_independent_kind(kind: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var k := kind.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd allowed_independent_kind:996")
	return k in knob_independents


## Evaluates (and optionally commits) an independent polity formation for `settlement_id` gated by `politics.independents`.
func evaluate_independent_polity(settlement_id: int, kind: String = "free_holds", commit: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var k := kind.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1002")
	if not (k in INDEPENDENT_POLITY_KINDS):
		return {"ok": false, "allowed": false, "kind": k, "error": "unknown_independent_kind:" + k}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1004")
	if not allowed_independent_kind(k):
		return {"ok": false, "allowed": false, "kind": k, "error": "independent_polity_disallowed:" + k}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1006")
	if not settlements.has(settlement_id):
		return {"ok": false, "allowed": true, "kind": k, "error": "unknown_settlement_id:%d" % settlement_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1008")
	var s: Dictionary = settlements[settlement_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1009")
	var old_owner := int(s["owner"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1010")
	var res := {
		"ok": true,
		"allowed": true,
		"kind": k,
		"settlement_id": settlement_id,
		"settlement_name": String(s["name"]),
		"previous_realm_id": old_owner,
		"committed": false,
		"allowed_kinds": knob_independents.duplicate(),
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1020")
	if not commit:
		return res
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1022")
	var new_rid := 600000 + settlement_id
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1023")
	while realms.has(new_rid):
		new_rid += 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1025")
	if realms.has(old_owner):
		(realms[old_owner]["settlement_ids"] as Array).erase(settlement_id)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1027")
	s["owner"] = new_rid
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1028")
	realms[new_rid] = {
		"id": new_rid,
		"name": "Free %s of %s" % [k.replace("_", " ").capitalize(), String(s["name"])],
		"alive": true,
		"leader": 0,
		"heir": 0,
		"capital": settlement_id,
		"government": k,
		"succession_law": "elective",
		"legitimacy": 0.65,
		"cohesion": 0.70,
		"treasury": 180.0,
		"interregnum": false,
		"settlement_ids": [settlement_id],
		"active_policies": [],
		"succession_count": 0,
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1045")
	stagnation_years = 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1046")
	last_political_change_day = sim_day
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1047")
	_emit_event(EV_REVOLT, "Revolt", settlement_id, 0, new_rid,
		"%s declared independence as %s (%s)." % [String(s["name"]), String(realms[new_rid]["name"]), k],
		{"independent_kind": k, "new_realm_id": new_rid, "previous_realm_id": old_owner})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1050")
	res["committed"] = true
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1051")
	res["new_realm_id"] = new_rid
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1052")
	res["new_realm_name"] = String(realms[new_rid]["name"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_independent_polity:1053")
	return res


func record_stagnation_years(frozen_years: int) -> void:
	var zzt := Time.get_ticks_usec()
	stagnation_years = maxi(0, frozen_years)


## Computes the dynamism boost injected by `sim.stagnation_guard` once borders/rulers freeze >= 50 years.
func compute_stagnation_dynamism_boost(frozen_years: int = -1) -> float:
	var zzt := Time.get_ticks_usec()
	if not knob_stagnation_guard:
		return 0.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_stagnation_dynamism_boost:1064")
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_stagnation_dynamism_boost:1065")
	var elapsed_years := maxi(0, (sim_day - last_political_change_day) / 360)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_stagnation_dynamism_boost:1066")
	var yrs := frozen_years if frozen_years >= 0 else maxi(stagnation_years, elapsed_years)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_stagnation_dynamism_boost:1067")
	if yrs < STAGNATION_THRESHOLD_YEARS:
		return 0.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_stagnation_dynamism_boost:1069")
	return snappedf(clampf(0.35 + float(yrs - STAGNATION_THRESHOLD_YEARS) * 0.02, 0.35, 1.50), 0.000001)


func policy_churn_cooldown_days(base_days: int = 30) -> int:
	var zzt := Time.get_ticks_usec()
	if knob_policy_churn <= 0.0:
		return -1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd policy_churn_cooldown_days:1075")
	var stag_boost := compute_stagnation_dynamism_boost()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd policy_churn_cooldown_days:1076")
	var eff_rate := knob_policy_churn * (1.0 + stag_boost)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd policy_churn_cooldown_days:1077")
	return maxi(3, int(round(float(base_days) / eff_rate)))


## Evaluates autonomous ruler policy turnover under `politics.policy_churn` (and `sim.stagnation_guard`).
func evaluate_autonomous_policy_churn(realm_id: int, days_since_last_change: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not realms.has(realm_id):
		return {"ok": false, "changed": false, "error": "unknown realm_id: %d" % realm_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1084")
	var r: Dictionary = realms[realm_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1085")
	if not bool(r["alive"]):
		return {"ok": true, "changed": false, "reason": "realm_not_alive", "cooldown_days": -1}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1087")
	if knob_policy_churn <= 0.0:
		return {"ok": true, "changed": false, "reason": "policy_churn_frozen", "cooldown_days": -1}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1089")
	var ruler_id := int(r["leader"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1090")
	if ruler_id == 0 or not notables.has(ruler_id) or not bool(notables[ruler_id]["alive"]) or String(notables[ruler_id]["status"]) != "free":
		return {"ok": true, "changed": false, "reason": "no_active_ruler", "cooldown_days": policy_churn_cooldown_days(30)}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1093")
	var cd := policy_churn_cooldown_days(30)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1094")
	var elapsed := days_since_last_change if days_since_last_change >= 0 else (sim_day - int(_realm_last_policy_day.get(realm_id, 1)))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1095")
	if elapsed < cd:
		return {"ok": true, "changed": false, "reason": "cooldown_active", "cooldown_days": cd, "elapsed_days": elapsed}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1098")
	var stag_boost := compute_stagnation_dynamism_boost()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1099")
	var trigger_prob := clampf(0.14 * knob_policy_churn * (1.0 + stag_boost), 0.0, 0.92)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1100")
	var roll := RealmRng.draw_float01(world_seed, realm_id, RealmRng.STREAM_POL_POLICY, sim_day, 0)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1101")
	if roll >= trigger_prob:
		return {"ok": true, "changed": false, "reason": "no_churn_roll", "cooldown_days": cd, "trigger_prob": snappedf(trigger_prob, 0.000001)}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1104")
	var ruler: Dictionary = notables[ruler_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1105")
	var active: Array = r["active_policies"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1106")
	var pol_keys: Array[String] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1107")
	for pk: String in POLICY_CATALOG.keys():
		pol_keys.append(pk)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1109")
	pol_keys.sort()

	# Prefer enacting a non-conflicting policy up to 2 active policies, then rotating via repeal/enact
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1112")
	var best_enact := ""
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1113")
	var best_enact_sc := -9999.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1114")
	if active.size() < 2:
		for pid: String in pol_keys:
			if pid in active:
				continue
			var conflict := false
			for ex_v in active:
				if policies_conflict(pid, String(ex_v)):
					conflict = true
					break
			if conflict:
				continue
			var sc := _score_policy_for_notable(ruler, pid)
			if sc > best_enact_sc:
				best_enact_sc = sc
				best_enact = pid
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1129")
	if best_enact != "":
		var er := enact_policy(realm_id, best_enact, ruler_id)
		if bool(er.get("ok", false)):
			_realm_last_policy_day[realm_id] = sim_day
			return {"ok": true, "changed": true, "action": "enacted", "policy_id": best_enact, "cooldown_days": cd}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1135")
	if not active.is_empty():
		var worst_pid := String(active[0])
		var worst_sc := 9999.0
		for ex_v in active:
			var epid := String(ex_v)
			var sc := _score_policy_for_notable(ruler, epid)
			if sc < worst_sc:
				worst_sc = sc
				worst_pid = epid
		var rr := repeal_policy(realm_id, worst_pid, ruler_id)
		if bool(rr.get("ok", false)):
			_realm_last_policy_day[realm_id] = sim_day
			return {"ok": true, "changed": true, "action": "repealed", "policy_id": worst_pid, "cooldown_days": cd}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd evaluate_autonomous_policy_churn:1149")
	return {"ok": true, "changed": false, "reason": "no_eligible_policy", "cooldown_days": cd}


func _score_policy_for_notable(n: Dictionary, policy_id: String) -> float:
	var zzt := Time.get_ticks_usec()
	var spec: Dictionary = POLICY_CATALOG[policy_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _score_policy_for_notable:1154")
	var aff: Dictionary = spec["trait_affinity"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _score_policy_for_notable:1155")
	var total := float(spec.get("base_approval", 0.0)) * 0.25
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _score_policy_for_notable:1156")
	for tn: String in aff.keys():
		total += (float(_trait_val(n, tn)) / 100.0) * float(aff[tn]) * 10.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _score_policy_for_notable:1158")
	var jitter := RealmRng.draw_bell(world_seed, int(n["id"]), RealmRng.STREAM_POL_POLICY, sim_day * 13 + RealmRng.hash_string(policy_id), 2.0, 1)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _score_policy_for_notable:1159")
	return total + jitter


func _step_policy_churn() -> void:
	var zzt := Time.get_ticks_usec()
	if knob_policy_churn <= 0.0:
		return
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _step_policy_churn:1165")
	for rid: int in _sorted_int_keys(realms):
		evaluate_autonomous_policy_churn(rid)


## Verify all policy tags exist in data/cultures/_shared.json.
func validate_policy_tags() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var missing: Array[String] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd validate_policy_tags:1172")
	for pid: String in POLICY_CATALOG.keys():
		var tag := String((POLICY_CATALOG[pid] as Dictionary)["policy_tag"])
		if not _culture_policy_tags.has(tag):
			missing.append("%s->%s" % [pid, tag])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd validate_policy_tags:1176")
	return {
		"ok": missing.is_empty() and not _culture_policy_tags.is_empty(),
		"checked": POLICY_CATALOG.size(),
		"missing": missing,
	}


# ==============================================================================
# 1. SEEDING FROM LIVE CHRONICLE GDEXTENSION DLL + SYNTHETIC FIXTURES
# ==============================================================================

static func has_chronicle_extension() -> bool:
	var zzt := Time.get_ticks_usec()
	return ClassDB.class_exists("Chronicle") and ClassDB.class_exists("ChronicleView")


static func policies_conflict(policy_a: String, policy_b: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if not POLICY_CATALOG.has(policy_a) or not POLICY_CATALOG.has(policy_b):
		return false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd policies_conflict:1194")
	var ca: Array = (POLICY_CATALOG[policy_a] as Dictionary).get("conflicts_with", [])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd policies_conflict:1195")
	var cb: Array = (POLICY_CATALOG[policy_b] as Dictionary).get("conflicts_with", [])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd policies_conflict:1196")
	return (policy_b in ca) or (policy_a in cb)


func seed_from_chronicle(ch: Object, notable_limit: int = 48) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if ch == null:
		return {"ok": false, "error": "Chronicle object is null (missing GDExtension?)"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1202")
	for req_m: String in ["get_seed", "state_hash", "get_tick", "get_realms", "get_settlements", "get_notables"]:
		if not ch.has_method(req_m):
			return {"ok": false, "error": "invalid Chronicle object: missing method %s" % req_m}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1205")
	if notable_limit < 0:
		return {"ok": false, "error": "notable_limit must be >= 0"}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1208")
	var ch_realms_v: Variant = ch.call("get_realms")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1209")
	var ch_setts_v: Variant = ch.call("get_settlements")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1210")
	var ch_nots_v: Variant = ch.call("get_notables", notable_limit)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1211")
	if not (ch_realms_v is Array) or not (ch_setts_v is Array) or not (ch_nots_v is Array):
		return {"ok": false, "error": "Chronicle returned non-Array world tables"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1213")
	var ch_realms: Array = ch_realms_v
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1214")
	var ch_setts: Array = ch_setts_v
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1215")
	var ch_nots: Array = ch_nots_v
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1216")
	if ch_realms.is_empty() or ch_setts.is_empty() or ch_nots.is_empty():
		return {"ok": false, "error": "Chronicle returned empty world tables"}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1219")
	var has_living_realm := false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1220")
	for r_v in ch_realms:
		if r_v is Dictionary and bool((r_v as Dictionary).get("alive", true)) and (r_v as Dictionary).has("id"):
			has_living_realm = true
			break
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1224")
	if not has_living_realm:
		return {"ok": false, "error": "Chronicle returned no living realms"}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1227")
	var ch_seed := int(ch.call("get_seed"))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1228")
	var ch_hash := String(ch.call("state_hash"))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1229")
	var ch_tick := maxi(1440, int(ch.call("get_tick")))

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1231")
	reset_state(ch_seed)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1232")
	source_label = "chronicle_live"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1233")
	live_chronicle_hash = ch_hash
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1234")
	sim_tick = ch_tick
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1235")
	sim_day = maxi(1, int(sim_tick / 1440))

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1237")
	for r_v in ch_realms:
		if not (r_v is Dictionary):
			continue
		var rd: Dictionary = r_v
		if not rd.has("id") or not bool(rd.get("alive", true)):
			continue
		var rid := int(rd["id"])
		var gov_idx := RealmRng.draw_int_range(world_seed, rid, RealmRng.STREAM_POL_SUCCESSION, 1, 0, 0, 1)
		var gov := "monarchy" if gov_idx == 0 else "council"
		var law := "primogeniture" if gov == "monarchy" else "elective"
		realms[rid] = {
			"id": rid,
			"name": String(rd.get("name", "Realm %d" % rid)),
			"alive": true,
			"leader": int(rd.get("leader", 0)),
			"heir": int(rd.get("heir", 0)),
			"capital": int(rd.get("capital", 0)),
			"government": gov,
			"succession_law": law,
			"legitimacy": snappedf(clampf(float(rd.get("legitimacy", 0.65)), 0.0, 1.0), 0.000001),
			"cohesion": snappedf(clampf(float(rd.get("cohesion", 0.65)), 0.0, 1.0), 0.000001),
			"treasury": snappedf(maxf(50.0, float(rd.get("treasury", 250.0))), 0.000001),
			"interregnum": false,
			"settlement_ids": [],
			"active_policies": [],
			"succession_count": 0,
		}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1265")
	for s_v in ch_setts:
		var sd: Dictionary = s_v
		var sid := int(sd["id"])
		var owner := int(sd.get("owner", 0))
		var base_prices: Dictionary = BASIC8_BASE_PRICES.duplicate(true)
		if ch.has_method("get_settlement_prices"):
			var pboard: Dictionary = ch.call("get_settlement_prices", sid)
			if pboard.has("goods") and pboard["goods"] is Array:
				for g_v in (pboard["goods"] as Array):
					var gd: Dictionary = g_v
					var g_theme := String(gd.get("theme_id", ""))
					if base_prices.has(g_theme):
						base_prices[g_theme] = snappedf(maxf(0.1, float(gd.get("price_smoothed", gd.get("price", base_prices[g_theme])))), 0.000001)
		settlements[sid] = {
			"id": sid,
			"name": String(sd.get("name", "Town %d" % sid)),
			"owner": owner,
			"province": int(sd.get("province", 0)),
			"population": int(sd.get("population", 120)),
			"tier": int(sd.get("tier", 1)),
			"unrest": snappedf(clampf(float(sd.get("unrest", 0.12)), 0.0, 1.0), 0.000001),
			"prosperity": snappedf(clampf(float(sd.get("prosperity", 0.55)), 0.0, 1.0), 0.000001),
			"food_security": snappedf(clampf(float(sd.get("food_security", 0.75)), 0.0, 1.0), 0.000001),
			"base_prices": base_prices,
			"sabotage_price_bonus": {},
			"sabotage_unrest_bonus": 0.0,
		}
		if realms.has(owner):
			(realms[owner]["settlement_ids"] as Array).append(sid)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1295")
	for rid: int in _sorted_int_keys(realms):
		var sids: Array = realms[rid]["settlement_ids"]
		sids.sort()

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1299")
	var by_realm: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1300")
	for n_v in ch_nots:
		var nd: Dictionary = n_v
		var nid := int(nd["id"])
		var raw_traits: Array = []
		var t_src: Variant = nd.get("traits", [])
		if t_src is PackedInt32Array or t_src is Array:
			for x in t_src:
				raw_traits.append(clampi(int(x), -100, 100))
		while raw_traits.size() < 8:
			raw_traits.append(0)
		var age := maxi(1, int(nd.get("age", 30)))
		var role := String(nd.get("role", "notable"))
		var liege := int(nd.get("liege", 0))
		var office := int(nd.get("office", 0))
		var residence := int(nd.get("residence", 0))
		var is_ruler := realms.has(liege) and int(realms[liege]["leader"]) == nid
		var is_heir := realms.has(liege) and int(realms[liege]["heir"]) == nid
		var base_fame := 0.72 if is_ruler else (0.45 if is_heir else (0.52 if office != 0 else 0.28))
		var fame_jit := RealmRng.draw_float01(world_seed, nid, RealmRng.STREAM_GEN_AMBITION, 11, 0) * 0.25
		var base_wealth := 320.0 if is_ruler else (180.0 if office != 0 else 85.0)
		var wealth_jit := RealmRng.draw_float01(world_seed, nid, RealmRng.STREAM_GEN_AMBITION, 12, 0) * 140.0
		var attrs: Array = []
		for ai in 5:
			attrs.append(RealmRng.draw_int_range(world_seed, nid, RealmRng.STREAM_GEN_AMBITION, 20 + ai, 0, 35, 85))
		if not is_equal_approx(knob_talent_spread, 1.0):
			attrs = apply_talent_spread(attrs, 60)
		var culture_id := String(nd.get("culture", "hearthfolk"))
		var resolved_name := String(nd.get("name", "Notable %d" % nid))
		if knob_name_style != "culture":
			resolved_name = generate_notable_name(culture_id, nid)
		var entry := {
			"id": nid,
			"name": resolved_name,
			"role": role,
			"liege": liege,
			"residence": residence,
			"age": age,
			"birth_tick": sim_tick - age * 518400,
			"office": office,
			"spouse": int(nd.get("spouse", 0)),
			"alive": true,
			"status": "free",
			"traits": raw_traits,
			"attributes": attrs,
			"fame": snappedf(clampf(base_fame + fame_jit, 0.05, 1.0), 0.000001),
			"infamy": 0.0,
			"wealth": snappedf(base_wealth + wealth_jit, 0.000001),
			"parent_id": 0,
			"sibling_ids": [],
			"cadet_kin_ids": [],
			"ambitions": [],
			"opinion_of": {},
			"policy_approval": 0.0,
			"origin_source": "chronicle",
		}
		if not is_equal_approx(knob_faith_diversity, 1.0):
			entry["faith_id"] = resolve_notable_faith(nid, culture_id)
		if knob_quirk_min != 2 or knob_quirk_max != 3:
			entry["quirks"] = generate_notable_quirks(nid)
		notables[nid] = entry
		if liege != 0:
			if not by_realm.has(liege):
				by_realm[liege] = []
			(by_realm[liege] as Array).append(nid)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1365")
	for rid: int in _sorted_int_keys(realms):
		var r: Dictionary = realms[rid]
		var leader_id := int(r["leader"])
		var heir_id := int(r["heir"])
		if heir_id != 0 and notables.has(heir_id) and leader_id != 0 and notables.has(leader_id):
			notables[heir_id]["parent_id"] = leader_id
		var members: Array = by_realm.get(rid, [])
		members.sort()
		if leader_id != 0 and notables.has(leader_id):
			var l_age := int(notables[leader_id]["age"])
			for mid: int in members:
				if mid == leader_id or mid == heir_id:
					continue
				var m: Dictionary = notables[mid]
				if int(m["parent_id"]) == 0 and int(m["age"]) + 18 <= l_age and (notables[leader_id]["sibling_ids"] as Array).size() == 0 and String(m["role"]) == "heir":
					m["parent_id"] = leader_id
				elif abs(int(m["age"]) - l_age) <= 8 and (notables[leader_id]["sibling_ids"] as Array).size() < 2 and int(m["office"]) == 0:
					(notables[leader_id]["sibling_ids"] as Array).append(mid)
		var key_court: Array[int] = []
		if leader_id != 0 and notables.has(leader_id):
			key_court.append(leader_id)
		if heir_id != 0 and notables.has(heir_id) and not (heir_id in key_court):
			key_court.append(heir_id)
		for mid_c: int in members:
			if key_court.size() >= 14:
				break
			if not (mid_c in key_court) and int(notables[mid_c]["office"]) != 0:
				key_court.append(mid_c)
		for mid_a: int in members:
			var na: Dictionary = notables[mid_a]
			var ops: Dictionary = na["opinion_of"]
			var added := 0
			for mid_b: int in key_court:
				if mid_a == mid_b or added >= 16:
					continue
				ops[str(mid_b)] = clampi(_compute_trait_compat(na, notables[mid_b]), -100, 100)
				added += 1
			for mid_b: int in members:
				if added >= 16:
					break
				if mid_a == mid_b or ops.has(str(mid_b)):
					continue
				if int(notables[mid_b]["residence"]) == int(na["residence"]):
					ops[str(mid_b)] = clampi(_compute_trait_compat(na, notables[mid_b]), -100, 100)
					added += 1

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1411")
	var amb_res := assign_trait_ambitions()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_from_chronicle:1412")
	return {
		"ok": true,
		"source": source_label,
		"live_chronicle_hash": live_chronicle_hash,
		"realms_loaded": realms.size(),
		"settlements_loaded": settlements.size(),
		"notables_loaded": notables.size(),
		"ambitions_assigned": int(amb_res["assigned"]),
	}


func seed_synthetic_fixture(fixture_name: String = "imperial_succession") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	reset_state(world_seed)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_synthetic_fixture:1425")
	source_label = "synthetic:" + fixture_name
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_synthetic_fixture:1426")
	sim_day = 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_synthetic_fixture:1427")
	sim_tick = 1440

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_synthetic_fixture:1429")
	if fixture_name == "imperial_succession":
		var rid := 500001
		var s_cap := 300001
		var s_port := 300002
		realms[rid] = {
			"id": rid,
			"name": "Crown of Valenmarch",
			"alive": true,
			"leader": 100001,
			"heir": 100002,
			"capital": s_cap,
			"government": "monarchy",
			"succession_law": "primogeniture",
			"legitimacy": 0.72,
			"cohesion": 0.68,
			"treasury": 480.0,
			"interregnum": false,
			"settlement_ids": [s_cap, s_port],
			"active_policies": [],
			"succession_count": 0,
		}
		settlements[s_cap] = {
			"id": s_cap,
			"name": "Valenford",
			"owner": rid,
			"province": 400001,
			"population": 420,
			"tier": 3,
			"unrest": 0.14,
			"prosperity": 0.66,
			"food_security": 0.78,
			"base_prices": BASIC8_BASE_PRICES.duplicate(true),
			"sabotage_price_bonus": {},
			"sabotage_unrest_bonus": 0.0,
		}
		settlements[s_port] = {
			"id": s_port,
			"name": "Ashbridge",
			"owner": rid,
			"province": 400001,
			"population": 260,
			"tier": 2,
			"unrest": 0.11,
			"prosperity": 0.62,
			"food_security": 0.80,
			"base_prices": BASIC8_BASE_PRICES.duplicate(true),
			"sabotage_price_bonus": {},
			"sabotage_unrest_bonus": 0.0,
		}

		_add_synth_notable(100001, "King Aldric Valen", "ruler", rid, s_cap, 58, 1, [30, 15, 25, 10, 20, 35, 45, -10], 0.82, 420.0, [65, 55, 68, 72, 60], 0, [100003], [100004])
		_add_synth_notable(100002, "Prince Rowan Valen", "heir", rid, s_cap, 15, 0, [-65, 25, 20, -15, 10, -55, 40, -35], 0.18, 90.0, [28, 40, 34, 30, 42], 100001, [], [])
		_add_synth_notable(100003, "Lady Isolde Valen", "noble", rid, s_cap, 49, 2, [15, 40, 50, -10, 35, 25, 55, -20], 0.54, 210.0, [45, 52, 70, 68, 55], 0, [100001], [100004])
		_add_synth_notable(100004, "Lord Garren Westmarch", "noble", rid, s_port, 44, 3, [45, 10, 15, 20, 5, 40, 30, 15], 0.50, 195.0, [70, 55, 58, 60, 65], 0, [], [100001, 100003])
		_add_synth_notable(100005, "Duke Corvin Thorne", "marshal", rid, s_cap, 46, 4, [60, 15, 20, 45, 10, 82, 25, 20], 0.88, 460.0, [78, 62, 80, 84, 72], 0, [], [])
		_add_synth_notable(100006, "Baron Malrik Vane", "steward", rid, s_cap, 42, 5, [42, -55, -72, 68, -25, 86, -68, 48], 0.64, 340.0, [58, 64, 76, 70, 55], 0, [], [])
		_add_synth_notable(100007, "Abbess Maren Holt", "priest", rid, s_cap, 51, 6, [10, 68, 65, -45, 88, 12, 60, -30], 0.62, 140.0, [36, 48, 72, 76, 52], 0, [], [])
		_add_synth_notable(100008, "Factor Bramwell Oakes", "merchant", rid, s_port, 47, 7, [15, -15, -48, 84, -15, 62, -22, 10], 0.56, 390.0, [42, 54, 74, 65, 50], 0, [], [])
		_add_synth_notable(100009, "Captain Torin Redhill", "guard", rid, s_cap, 39, 8, [78, 10, 35, -10, 15, 32, 82, 45], 0.58, 130.0, [82, 66, 52, 60, 78], 0, [], [])
		_add_synth_notable(100010, "Chancellor Edric Fen", "councilor", rid, s_cap, 54, 9, [-10, 32, 82, -25, 30, 18, 74, -62], 0.64, 200.0, [40, 46, 86, 74, 52], 0, [], [])
		_add_synth_notable(100011, "Guildlord Veyra Crag", "merchant", rid, s_port, 38, 10, [48, -32, -58, 78, -20, 74, -55, 34], 0.49, 290.0, [50, 60, 68, 62, 56], 0, [], [])

		var ids := _sorted_int_keys(notables)
		for a_id: int in ids:
			for b_id: int in ids:
				if a_id == b_id:
					continue
				(notables[a_id]["opinion_of"] as Dictionary)[str(b_id)] = clampi(_compute_trait_compat(notables[a_id], notables[b_id]), -100, 100)
		(notables[100006]["opinion_of"] as Dictionary)["100001"] = -78
		(notables[100006]["opinion_of"] as Dictionary)["100005"] = -65
		(notables[100011]["opinion_of"] as Dictionary)["100001"] = -52
		for eid: int in [100007, 100008, 100009, 100010]:
			(notables[eid]["opinion_of"] as Dictionary)["100005"] = 55
			(notables[eid]["opinion_of"] as Dictionary)["100002"] = -12
			(notables[eid]["opinion_of"] as Dictionary)["100003"] = 38

		return {"ok": true, "fixture": fixture_name, "realm_id": rid, "capital_id": s_cap, "notables": notables.size()}

	elif fixture_name == "heirless_realm":
		var rid := 500099
		var s_cap := 300099
		realms[rid] = {
			"id": rid,
			"name": "Barony of Greykeep",
			"alive": true,
			"leader": 100091,
			"heir": 0,
			"capital": s_cap,
			"government": "monarchy",
			"succession_law": "primogeniture",
			"legitimacy": 0.62,
			"cohesion": 0.60,
			"treasury": 220.0,
			"interregnum": false,
			"settlement_ids": [s_cap],
			"active_policies": [],
			"succession_count": 0,
		}
		settlements[s_cap] = {
			"id": s_cap,
			"name": "Greykeep",
			"owner": rid,
			"province": 400099,
			"population": 190,
			"tier": 2,
			"unrest": 0.15,
			"prosperity": 0.50,
			"food_security": 0.72,
			"base_prices": BASIC8_BASE_PRICES.duplicate(true),
			"sabotage_price_bonus": {},
			"sabotage_unrest_bonus": 0.0,
		}
		_add_synth_notable(100091, "Baron Oswin Grey", "ruler", rid, s_cap, 67, 1, [20, 10, 30, 15, 25, 20, 50, -15], 0.70, 260.0, [50, 44, 62, 64, 48], 0, [], [])
		_add_synth_notable(100092, "Sir Haldor Black", "marshal", rid, s_cap, 36, 2, [65, -20, -15, 35, 0, 78, -30, 40], 0.55, 175.0, [74, 58, 56, 62, 70], 0, [], [])
		_add_synth_notable(100093, "Steward Lyra Marsh", "steward", rid, s_cap, 41, 3, [25, 20, 45, 40, 15, 68, 20, -10], 0.52, 215.0, [46, 52, 76, 68, 54], 0, [], [])
		return {"ok": true, "fixture": fixture_name, "realm_id": rid, "capital_id": s_cap, "notables": notables.size()}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd seed_synthetic_fixture:1546")
	return {"ok": false, "error": "unknown synthetic fixture: %s" % fixture_name}


func _add_synth_notable(
	nid: int, nm: String, role: String, liege: int, res_id: int, age: int, office: int,
	traits: Array, fame: float, wealth: float, attrs: Array, parent_id: int,
	sibling_ids: Array, cadet_kin_ids: Array
) -> void:
	var eff_name := nm if knob_name_style == "culture" else generate_notable_name("hearthfolk", nid)
	var eff_attrs := attrs.duplicate() if is_equal_approx(knob_talent_spread, 1.0) else apply_talent_spread(attrs, 55)
	var entry := {
		"id": nid,
		"name": eff_name,
		"role": role,
		"liege": liege,
		"residence": res_id,
		"age": age,
		"birth_tick": sim_tick - age * 518400,
		"office": office,
		"spouse": 0,
		"alive": true,
		"status": "free",
		"traits": traits.duplicate(),
		"attributes": eff_attrs,
		"fame": snappedf(fame, 0.000001),
		"infamy": 0.0,
		"wealth": snappedf(wealth, 0.000001),
		"parent_id": parent_id,
		"sibling_ids": sibling_ids.duplicate(),
		"cadet_kin_ids": cadet_kin_ids.duplicate(),
		"ambitions": [],
		"opinion_of": {},
		"policy_approval": 0.0,
		"origin_source": "synthetic",
	}
	if not is_equal_approx(knob_faith_diversity, 1.0):
		entry["faith_id"] = resolve_notable_faith(nid, "hearthfolk")
	if knob_quirk_min != 2 or knob_quirk_max != 3:
		entry["quirks"] = generate_notable_quirks(nid)
	notables[nid] = entry


# ==============================================================================
# 2. AMBITIONS
# ==============================================================================

func score_ambition_for_notable(notable_id: int, ambition_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not notables.has(notable_id):
		return {"ok": false, "score": 0.0, "error": "unknown notable_id: %d" % notable_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd score_ambition_for_notable:1595")
	if not AMBITION_CATALOG.has(ambition_id):
		return {"ok": false, "score": 0.0, "error": "unknown ambition_id: %s" % ambition_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd score_ambition_for_notable:1597")
	var n: Dictionary = notables[notable_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd score_ambition_for_notable:1598")
	var spec: Dictionary = AMBITION_CATALOG[ambition_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd score_ambition_for_notable:1599")
	var weights: Dictionary = spec["trait_weights"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd score_ambition_for_notable:1600")
	var raw := 0.25
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd score_ambition_for_notable:1601")
	for t_name: String in weights.keys():
		var tv := _trait_val(n, t_name)
		raw += (float(tv) / 100.0) * float(weights[t_name])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd score_ambition_for_notable:1604")
	var noise := RealmRng.draw_bell(world_seed, notable_id, RealmRng.STREAM_GEN_AMBITION, RealmRng.hash_string(ambition_id), 0.08, 0)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd score_ambition_for_notable:1605")
	return {"ok": true, "score": snappedf(raw + noise, 0.000001), "error": ""}


func assign_ambition(notable_id: int, ambition_id: String, target_id: int = 0, blocker_id: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not notables.has(notable_id):
		return {"ok": false, "error": "unknown notable_id: %d" % notable_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1611")
	if not AMBITION_CATALOG.has(ambition_id):
		return {"ok": false, "error": "unknown ambition_id: %s" % ambition_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1613")
	var n: Dictionary = notables[notable_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1614")
	if not bool(n["alive"]) or String(n["status"]) != "free":
		return {"ok": false, "error": "cannot assign ambition to dead or incapacitated notable"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1616")
	if blocker_id != 0:
		if not notables.has(blocker_id) or blocker_id == notable_id or not bool(notables[blocker_id]["alive"]) or String(notables[blocker_id]["status"]) != "free":
			return {"ok": false, "error": "invalid or inactive blocker_id: %d" % blocker_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1619")
	var ambs: Array = n["ambitions"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1620")
	for existing_v in ambs:
		var ex: Dictionary = existing_v
		if String(ex["id"]) == ambition_id and String(ex["state"]) in ["active", "blocked"]:
			return {"ok": false, "error": "ambition already active on notable"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1624")
	if ambs.size() >= 2:
		return {"ok": false, "error": "notable already holds max 2 ambitions (SIM_CONTRACT §6.2)"}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1627")
	var tk := String((AMBITION_CATALOG[ambition_id] as Dictionary)["target_kind"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1628")
	var resolved_target := target_id
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1629")
	if resolved_target == 0:
		if tk == "realm":
			resolved_target = int(n["liege"])
		elif tk == "settlement":
			resolved_target = int(n["residence"])
		elif tk == "person":
			resolved_target = _pick_rival_for(notable_id)
	else:
		if tk == "realm":
			if not realms.has(resolved_target) or not bool(realms[resolved_target]["alive"]):
				return {"ok": false, "error": "invalid target realm_id: %d" % resolved_target}
		elif tk == "settlement":
			if not settlements.has(resolved_target):
				return {"ok": false, "error": "invalid target settlement_id: %d" % resolved_target}
		elif tk == "person":
			if not notables.has(resolved_target) or resolved_target == notable_id or not bool(notables[resolved_target]["alive"]):
				return {"ok": false, "error": "invalid target person_id: %d" % resolved_target}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1647")
	var score_res := score_ambition_for_notable(notable_id, ambition_id)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1648")
	var amb := {
		"id": ambition_id,
		"label": String((AMBITION_CATALOG[ambition_id] as Dictionary)["label"]),
		"target_id": resolved_target,
		"blocker_id": blocker_id,
		"blocker_reason": "Rival obstruction" if blocker_id != 0 else "",
		"progress": 0.0,
		"frustration": 0.0,
		"stalled_days": 0,
		"state": "active",
		"situation_id": 0,
		"started_day": sim_day,
		"resolved_day": -1,
		"trait_fit": float(score_res["score"]),
		"backing_bonus": 0.0,
		"consequence": "",
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1665")
	ambs.append(amb)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_ambition:1666")
	return {"ok": true, "ambition": amb.duplicate(true), "error": ""}


func assign_trait_ambitions(limit: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var assigned := 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_trait_ambitions:1671")
	var amb_ids: Array[String] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_trait_ambitions:1672")
	for k: String in AMBITION_CATALOG.keys():
		amb_ids.append(k)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_trait_ambitions:1674")
	amb_ids.sort()

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_trait_ambitions:1676")
	for nid: int in _sorted_int_keys(notables):
		if limit > 0 and assigned >= limit:
			break
		var n: Dictionary = notables[nid]
		if not bool(n["alive"]) or int(n["age"]) < 16:
			continue
		if not (n["ambitions"] as Array).is_empty():
			continue
		var best_id := amb_ids[0]
		var best_sc := -999.0
		for aid: String in amb_ids:
			var sr := score_ambition_for_notable(nid, aid)
			var sc := float(sr["score"])
			if sc > best_sc:
				best_sc = sc
				best_id = aid
		var res := assign_ambition(nid, best_id)
		if bool(res["ok"]):
			assigned += 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd assign_trait_ambitions:1695")
	return {"ok": true, "assigned": assigned}


func block_ambition(notable_id: int, ambition_id: String, blocker_id: int, reason: String = "Rival blocks progress") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not notables.has(notable_id):
		return {"ok": false, "error": "unknown notable_id"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd block_ambition:1701")
	var n: Dictionary = notables[notable_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd block_ambition:1702")
	if not bool(n["alive"]) or String(n["status"]) != "free":
		return {"ok": false, "error": "cannot block ambition on dead or incapacitated notable"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd block_ambition:1704")
	if blocker_id != 0:
		if not notables.has(blocker_id) or blocker_id == notable_id or not bool(notables[blocker_id]["alive"]) or String(notables[blocker_id]["status"]) != "free":
			return {"ok": false, "error": "invalid or inactive blocker_id"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd block_ambition:1707")
	for amb_v in (n["ambitions"] as Array):
		var amb: Dictionary = amb_v
		if String(amb["id"]) == ambition_id and String(amb["state"]) in ["active", "blocked"]:
			amb["blocker_id"] = blocker_id
			amb["blocker_reason"] = reason
			return {"ok": true, "ambition": amb.duplicate(true)}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd block_ambition:1713")
	return {"ok": false, "error": "active ambition not found on notable"}


func boost_ambition(notable_id: int, ambition_id: String, progress_delta: float, clear_blocker: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not notables.has(notable_id):
		return {"ok": false, "error": "unknown notable_id"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd boost_ambition:1719")
	if not _is_finite_number(progress_delta) or progress_delta < 0.0 or progress_delta > 10.0:
		return {"ok": false, "error": "progress_delta must be finite in [0.0, 10.0]"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd boost_ambition:1721")
	var n: Dictionary = notables[notable_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd boost_ambition:1722")
	if not bool(n["alive"]) or String(n["status"]) != "free":
		return {"ok": false, "error": "notable is dead or incapacitated"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd boost_ambition:1724")
	for amb_v in (n["ambitions"] as Array):
		var amb: Dictionary = amb_v
		if String(amb["id"]) == ambition_id and String(amb["state"]) in ["active", "blocked"]:
			amb["backing_bonus"] = snappedf(clampf(float(amb.get("backing_bonus", 0.0)) + progress_delta, 0.0, 100.0), 0.000001)
			amb["progress"] = snappedf(clampf(float(amb["progress"]) + progress_delta, 0.0, 1.0), 0.000001)
			if clear_blocker:
				amb["blocker_id"] = 0
				amb["blocker_reason"] = ""
				amb["stalled_days"] = 0
				if String(amb["state"]) == "blocked":
					amb["state"] = "active"
			if float(amb["progress"]) >= 1.0:
				_fulfill_ambition(n, amb)
			return {"ok": true, "ambition": amb.duplicate(true)}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd boost_ambition:1738")
	return {"ok": false, "error": "active ambition not found on notable"}


func _step_ambitions() -> void:
	var zzt := Time.get_ticks_usec()
	for nid: int in _sorted_int_keys(notables):
		var n: Dictionary = notables[nid]
		if not bool(n["alive"]) or String(n["status"]) != "free":
			continue
		for amb_v in (n["ambitions"] as Array):
			var amb: Dictionary = amb_v
			var st := String(amb["state"])
			if st != "active" and st != "blocked":
				continue
			var aid := String(amb["id"])
			var spec: Dictionary = AMBITION_CATALOG[aid]
			var blocker_id := int(amb["blocker_id"])
			var blocker_active := false
			if blocker_id != 0 and notables.has(blocker_id):
				var b: Dictionary = notables[blocker_id]
				if bool(b["alive"]) and String(b["status"]) == "free":
					blocker_active = true
				else:
					amb["blocker_id"] = 0
					amb["blocker_reason"] = ""

			var drive := float(spec["base_daily_gain"]) + maxf(-0.02, float(amb["trait_fit"]) * 0.03)
			var roll := RealmRng.draw_float01(world_seed, nid, RealmRng.STREAM_PPL_DECISION, sim_day * 31 + RealmRng.hash_string(aid), 0)
			var daily_gain := drive * (0.75 + 0.50 * roll)

			if blocker_active:
				amb["stalled_days"] = int(amb["stalled_days"]) + 1
				var hot_factor := 1.0 + maxf(0.0, float(_trait_val(n, "hot")) / 120.0)
				amb["frustration"] = snappedf(clampf(float(amb["frustration"]) + 0.065 * hot_factor, 0.0, 1.0), 0.000001)
				amb["progress"] = snappedf(minf(0.45, float(amb["progress"]) + daily_gain * 0.08), 0.000001)
				if int(amb["stalled_days"]) >= ambition_stall_days and int(amb["situation_id"]) == 0:
					amb["state"] = "blocked"
					var stakes := snappedf(clampf(0.30 + float(_trait_val(n, "ambitious")) / 200.0, 0.15, 1.0), 0.000001)
					var sit := _open_situation(
						SIT_AMBITION_BLOCKED,
						"ambition_blocked",
						[nid],
						[blocker_id, int(amb["target_id"])],
						int(n["residence"]),
						stakes,
						{"ambition_id": aid, "reason": String(amb["blocker_reason"])}
					)
					amb["situation_id"] = int(sit["id"])
				if float(amb["frustration"]) >= 1.0:
					_frustrate_ambition(n, amb)
			else:
				amb["stalled_days"] = 0
				amb["state"] = "active"
				amb["progress"] = snappedf(clampf(float(amb["progress"]) + daily_gain, 0.0, 1.0), 0.000001)
				if float(amb["progress"]) >= 1.0:
					_fulfill_ambition(n, amb)


func _fulfill_ambition(n: Dictionary, amb: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var nid := int(n["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _fulfill_ambition:1797")
	var aid := String(amb["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _fulfill_ambition:1798")
	var spec: Dictionary = AMBITION_CATALOG[aid]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _fulfill_ambition:1799")
	amb["state"] = "fulfilled"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _fulfill_ambition:1800")
	amb["progress"] = 1.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _fulfill_ambition:1801")
	amb["resolved_day"] = sim_day
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _fulfill_ambition:1802")
	amb["consequence"] = String(spec["fulfill_summary"])

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _fulfill_ambition:1804")
	n["fame"] = snappedf(clampf(float(n["fame"]) + 0.14, 0.0, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _fulfill_ambition:1805")
	var rid := int(n["liege"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _fulfill_ambition:1806")
	var sid := int(n["residence"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _fulfill_ambition:1807")
	match aid:
		"claim_seat":
			if int(n["office"]) == 0:
				n["office"] = maxi(1, sid)
			n["fame"] = snappedf(clampf(float(n["fame"]) + 0.08, 0.0, 1.0), 0.000001)
		"monopolize_trade":
			n["wealth"] = snappedf(float(n["wealth"]) + 160.0, 0.000001)
		"crush_rival":
			var rival_id := int(amb["target_id"])
			if notables.has(rival_id) and rival_id != nid:
				notables[rival_id]["fame"] = snappedf(clampf(float(notables[rival_id]["fame"]) - 0.18, 0.0, 1.0), 0.000001)
			n["infamy"] = snappedf(clampf(float(n["infamy"]) + 0.10, 0.0, 1.0), 0.000001)
		"build_sanctuary":
			if settlements.has(sid):
				settlements[sid]["unrest"] = snappedf(clampf(float(settlements[sid]["unrest"]) - 0.06, 0.0, 1.0), 0.000001)
		"reform_law":
			if realms.has(rid):
				realms[rid]["legitimacy"] = snappedf(clampf(float(realms[rid]["legitimacy"]) + 0.07, 0.0, 1.0), 0.000001)
				realms[rid]["cohesion"] = snappedf(clampf(float(realms[rid]["cohesion"]) + 0.06, 0.0, 1.0), 0.000001)
		"raise_warband":
			n["fame"] = snappedf(clampf(float(n["fame"]) + 0.10, 0.0, 1.0), 0.000001)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _fulfill_ambition:1829")
	var ev := _emit_event(EV_AMBITION_FULFILLED, "AmbitionFulfilled", sid, nid, int(amb["target_id"]),
		"%s fulfilled ambition '%s': %s" % [String(n["name"]), String(amb["label"]), String(amb["consequence"])],
		{"ambition_id": aid})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _fulfill_ambition:1832")
	if int(amb["situation_id"]) != 0:
		_close_situation(int(amb["situation_id"]), "resolved", int(ev["id"]))


func _frustrate_ambition(n: Dictionary, amb: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var nid := int(n["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _frustrate_ambition:1838")
	var aid := String(amb["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _frustrate_ambition:1839")
	var blocker_id := int(amb["blocker_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _frustrate_ambition:1840")
	var spec: Dictionary = AMBITION_CATALOG[aid]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _frustrate_ambition:1841")
	amb["state"] = "thwarted"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _frustrate_ambition:1842")
	amb["resolved_day"] = sim_day
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _frustrate_ambition:1843")
	amb["consequence"] = String(spec["frustrate_summary"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _frustrate_ambition:1844")
	if blocker_id != 0 and notables.has(blocker_id):
		var cur_op := int((n["opinion_of"] as Dictionary).get(str(blocker_id), 0))
		(n["opinion_of"] as Dictionary)[str(blocker_id)] = clampi(cur_op - 35, -100, 100)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _frustrate_ambition:1847")
	var ev := _emit_event(EV_AMBITION_THWARTED, "AmbitionThwarted", int(n["residence"]), nid, blocker_id,
		"%s was thwarted in '%s' by blocker %d." % [String(n["name"]), String(amb["label"]), blocker_id],
		{"ambition_id": aid, "blocker_id": blocker_id})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _frustrate_ambition:1850")
	if int(amb["situation_id"]) != 0:
		_close_situation(int(amb["situation_id"]), "expired", int(ev["id"]))


# ==============================================================================
# 3. 2 SUCCESSION LAWS (`primogeniture` vs `elective`)
# ==============================================================================

func set_succession_law(realm_id: int, law: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not realms.has(realm_id):
		return {"ok": false, "error": "unknown realm_id: %d" % realm_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd set_succession_law:1861")
	if not (law in SUCCESSION_LAWS):
		return {"ok": false, "error": "unsupported succession law: %s (expected primogeniture or elective)" % law}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd set_succession_law:1863")
	realms[realm_id]["succession_law"] = law
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd set_succession_law:1864")
	return {"ok": true, "realm_id": realm_id, "succession_law": law}


func get_eligible_candidates(realm_id: int, exclude_id: int = 0) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd get_eligible_candidates:1869")
	if not realms.has(realm_id):
		return out
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd get_eligible_candidates:1871")
	for nid: int in _sorted_int_keys(notables):
		if nid == exclude_id:
			continue
		var n: Dictionary = notables[nid]
		if not bool(n["alive"]) or String(n["status"]) != "free":
			continue
		if int(n["liege"]) != realm_id:
			continue
		if int(n["age"]) < 16 and String(n["role"]) != "heir":
			continue
		out.append(nid)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd get_eligible_candidates:1882")
	return out


func get_realm_electors(realm_id: int, exclude_id: int = 0) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd get_realm_electors:1887")
	if not realms.has(realm_id):
		return out
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd get_realm_electors:1889")
	for nid: int in _sorted_int_keys(notables):
		if nid == exclude_id:
			continue
		var n: Dictionary = notables[nid]
		if not bool(n["alive"]) or String(n["status"]) != "free":
			continue
		if int(n["liege"]) != realm_id or int(n["age"]) < 16:
			continue
		if int(n["office"]) != 0 or float(n["fame"]) >= 0.45 or String(n["role"]) in ["noble", "councilor", "steward", "marshal", "priest", "merchant", "guard", "elder"]:
			out.append(nid)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd get_realm_electors:1899")
	return out


func register_slot_endorsement(slot: int, realm_id: int, candidate_id: int, influence_weight: float, bribe_coin: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0:
		return {"ok": false, "error": "slot must be >= 0"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1905")
	if not realms.has(realm_id):
		return {"ok": false, "error": "unknown realm_id"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1907")
	var r: Dictionary = realms[realm_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1908")
	if not bool(r["alive"]):
		return {"ok": false, "error": "realm is not alive"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1910")
	if not notables.has(candidate_id):
		return {"ok": false, "error": "unknown candidate_id"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1912")
	var cand: Dictionary = notables[candidate_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1913")
	if not bool(cand["alive"]) or String(cand["status"]) != "free":
		return {"ok": false, "error": "candidate is dead or ineligible"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1915")
	if int(cand["liege"]) != realm_id:
		return {"ok": false, "error": "candidate does not belong to realm"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1917")
	if candidate_id == int(r["leader"]):
		return {"ok": false, "error": "cannot endorse or bribe for the sitting ruler"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1919")
	if int(cand["age"]) < 16 and String(cand["role"]) != "heir":
		return {"ok": false, "error": "candidate is underage and ineligible"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1921")
	if not _is_finite_number(influence_weight) or influence_weight < 0.0 or influence_weight > 10000.0:
		return {"ok": false, "error": "invalid influence_weight"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1923")
	if bribe_coin < 0:
		return {"ok": false, "error": "bribe_coin must be >= 0"}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1926")
	if not endorsements_by_realm.has(realm_id):
		endorsements_by_realm[realm_id] = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1928")
	var rmap: Dictionary = endorsements_by_realm[realm_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1929")
	rmap[slot] = {
		"slot": slot,
		"candidate_id": candidate_id,
		"influence_weight": snappedf(influence_weight, 0.000001),
		"bribe_coin": bribe_coin,
		"day": sim_day,
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd register_slot_endorsement:1936")
	return {"ok": true, "realm_id": realm_id, "slot": slot, "candidate_id": candidate_id}


## Alias preserved for compatibility with PoliticalActions callers.
func register_player_endorsement(slot: int, realm_id: int, candidate_id: int, influence_weight: float, bribe_coin: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return register_slot_endorsement(slot, realm_id, candidate_id, influence_weight, bribe_coin)


func trigger_ruler_death(realm_id: int, cause: String = "natural", cause_event_id: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not realms.has(realm_id):
		return {"ok": false, "error": "unknown realm_id: %d" % realm_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1947")
	var r: Dictionary = realms[realm_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1948")
	if not bool(r["alive"]):
		return {"ok": false, "error": "realm is not alive"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1950")
	var late_id := int(r["leader"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1951")
	if late_id == 0 or not notables.has(late_id) or not bool(notables[late_id]["alive"]):
		return {"ok": false, "error": "realm has no living ruler"}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1954")
	var late: Dictionary = notables[late_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1955")
	var cap_id := int(r["capital"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1956")
	late["alive"] = false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1957")
	late["status"] = "dead"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1958")
	stagnation_years = 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1959")
	last_political_change_day = sim_day
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1960")
	var death_ev := _emit_event(EV_DEATH, "Death", cap_id, late_id, 0,
		"%s, ruler of %s, died (%s)." % [String(late["name"]), String(r["name"]), cause],
		{"cause": cause, "cause_event_id": cause_event_id})

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1964")
	var law := String(r["succession_law"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1965")
	if law == "primogeniture":
		return _resolve_primogeniture(r, late, int(death_ev["id"]))
	elif law == "elective":
		return _resolve_elective(r, late, int(death_ev["id"]))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd trigger_ruler_death:1969")
	return {"ok": false, "error": "invalid succession_law on realm: %s" % law}


func _resolve_primogeniture(r: Dictionary, late: Dictionary, death_ev_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rid := int(r["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:1974")
	var late_id := int(late["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:1975")
	var cap_id := int(r["capital"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:1976")
	var leg_before := float(r["legitimacy"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:1977")
	var coh_before := float(r["cohesion"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:1978")
	var unr_before := float(settlements[cap_id]["unrest"]) if settlements.has(cap_id) else 0.0

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:1980")
	var chosen_id := 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:1981")
	var line_tier := "none"

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:1983")
	var children: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:1984")
	for nid: int in _sorted_int_keys(notables):
		if nid == late_id:
			continue
		var p: Dictionary = notables[nid]
		if bool(p["alive"]) and String(p["status"]) == "free" and int(p["liege"]) == rid and int(p["parent_id"]) == late_id:
			children.append(nid)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:1990")
	children.sort_custom(func(a: int, b: int) -> bool:
		var ba := int(notables[a]["birth_tick"])
		var bb := int(notables[b]["birth_tick"])
		return ba < bb if ba != bb else a < b
	)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:1995")
	if not children.is_empty():
		chosen_id = children[0]
		line_tier = "eldest_child"
	else:
		var sibs: Array[int] = []
		for sid_v in (late["sibling_ids"] as Array):
			var sid := int(sid_v)
			if notables.has(sid) and bool(notables[sid]["alive"]) and String(notables[sid]["status"]) == "free" and int(notables[sid]["liege"]) == rid:
				sibs.append(sid)
		sibs.sort_custom(func(a: int, b: int) -> bool:
			var ba := int(notables[a]["birth_tick"])
			var bb := int(notables[b]["birth_tick"])
			return ba < bb if ba != bb else a < b
		)
		if not sibs.is_empty():
			chosen_id = sibs[0]
			line_tier = "sibling"
		else:
			var cadets: Array[int] = []
			for cid_v in (late["cadet_kin_ids"] as Array):
				var cid := int(cid_v)
				if notables.has(cid) and bool(notables[cid]["alive"]) and String(notables[cid]["status"]) == "free" and int(notables[cid]["liege"]) == rid:
					cadets.append(cid)
			cadets.sort_custom(func(a: int, b: int) -> bool:
				var ba := int(notables[a]["birth_tick"])
				var bb := int(notables[b]["birth_tick"])
				return ba < bb if ba != bb else a < b
			)
			if not cadets.is_empty():
				chosen_id = cadets[0]
				line_tier = "cadet_kin"

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2027")
	if chosen_id == 0:
		return _resolve_interregnum_crisis(r, late, "primogeniture", "heirless", death_ev_id)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2030")
	var succ: Dictionary = notables[chosen_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2031")
	var underage := int(succ["age"]) < 16
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2032")
	var timid_or_content := _trait_val(succ, "bold") < -20 or _trait_val(succ, "ambitious") < -20
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2033")
	var low_fame := float(succ["fame"]) < 0.35
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2034")
	var weak_heir := underage or timid_or_content or low_fame
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2035")
	var rivals := _top_rival_claimants(rid, late_id, chosen_id, 2)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2036")
	var contested := weak_heir and not rivals.is_empty()

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2038")
	var d_leg := -0.04
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2039")
	var d_coh := -0.02
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2040")
	var d_unr := 0.02
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2041")
	if weak_heir:
		d_leg = -0.24 if underage else -0.18
		d_coh = -0.13
		d_unr = 0.11
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2045")
	if line_tier == "cadet_kin":
		d_leg -= 0.06
		d_coh -= 0.04
		d_unr += 0.04

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2050")
	r["leader"] = chosen_id
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2051")
	r["heir"] = _find_next_hereditary_heir(rid, chosen_id)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2052")
	r["interregnum"] = false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2053")
	r["legitimacy"] = snappedf(clampf(leg_before + d_leg, 0.0, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2054")
	r["cohesion"] = snappedf(clampf(coh_before + d_coh, 0.0, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2055")
	if settlements.has(cap_id):
		settlements[cap_id]["unrest"] = snappedf(clampf(unr_before + d_unr, 0.0, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2057")
	r["succession_count"] = int(r["succession_count"]) + 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2058")
	succ["role"] = "ruler"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2059")
	endorsements_by_realm.erase(rid)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2061")
	var sit_id := 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2062")
	if contested and systems_succession_crises:
		var sit := _open_situation(SIT_SUCCESSION, "succession", [chosen_id, rivals[0]], [rid], cap_id, 0.72,
			{"law": "primogeniture", "contested": true, "weak_heir": true, "rival_id": rivals[0]})
		sit_id = int(sit["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2066")
	_emit_event(EV_SUCCESSION, "Succession", cap_id, chosen_id, rid,
		"%s inherited %s by Primogeniture (%s%s)." % [
			String(succ["name"]), String(r["name"]), line_tier,
			", contested weak heir" if contested else ""
		],
		{"law": "primogeniture", "line_tier": line_tier, "weak_heir": weak_heir, "death_event": death_ev_id})

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2073")
	var rec := {
		"ok": true,
		"law": "primogeniture",
		"realm_id": rid,
		"late_ruler_id": late_id,
		"late_ruler_name": String(late["name"]),
		"successor_id": chosen_id,
		"successor_name": String(succ["name"]),
		"line_tier": line_tier,
		"weak_heir": weak_heir,
		"contested": contested,
		"heirless_crisis": false,
		"claimants": rivals,
		"situation_id": sit_id,
		"legitimacy_before": leg_before,
		"legitimacy_after": float(r["legitimacy"]),
		"legitimacy_delta": snappedf(float(r["legitimacy"]) - leg_before, 0.000001),
		"cohesion_delta": snappedf(float(r["cohesion"]) - coh_before, 0.000001),
		"unrest_delta": snappedf((float(settlements[cap_id]["unrest"]) if settlements.has(cap_id) else 0.0) - unr_before, 0.000001),
		"elector_ballots": [],
		"vote_tally": {},
		"day": sim_day,
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2096")
	succession_records.append(rec)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_primogeniture:2097")
	return rec


func _resolve_elective(r: Dictionary, late: Dictionary, death_ev_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rid := int(r["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2102")
	var late_id := int(late["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2103")
	var cap_id := int(r["capital"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2104")
	var leg_before := float(r["legitimacy"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2105")
	var coh_before := float(r["cohesion"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2106")
	var unr_before := float(settlements[cap_id]["unrest"]) if settlements.has(cap_id) else 0.0

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2108")
	var candidates := get_eligible_candidates(rid, late_id)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2109")
	var electors := get_realm_electors(rid, late_id)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2110")
	if candidates.is_empty():
		return _resolve_interregnum_crisis(r, late, "elective", "no_candidates", death_ev_id)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2113")
	var r_endorse: Dictionary = endorsements_by_realm.get(rid, {})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2114")
	var vote_tally: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2115")
	var score_totals: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2116")
	for cid: int in candidates:
		vote_tally[str(cid)] = 0
		score_totals[str(cid)] = 0.0

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2120")
	var ballots: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2121")
	var swayed_elector_count := 0

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2123")
	for eid: int in electors:
		var elec: Dictionary = notables[eid]
		var best_cid := candidates[0]
		var best_score := -999999.0
		var best_base_cid := candidates[0]
		var best_base_score := -999999.0
		var best_reason := ""

		for cid: int in candidates:
			var cand: Dictionary = notables[cid]
			var compat := float(_compute_trait_compat(elec, cand)) * 0.28
			var fame_pts := float(cand["fame"]) * 48.0
			var wealth_pts := clampf(float(cand["wealth"]) / 11.0, 0.0, 34.0)
			var attrs: Array = cand["attributes"]
			var stat_pts := (float(attrs[2]) + float(attrs[3])) * 0.24
			var amb_pts := maxf(0.0, float(_trait_val(cand, "ambitious"))) * 0.18
			var op_pts := float(int((elec["opinion_of"] as Dictionary).get(str(cid), 0))) * 0.35
			var self_pen := -15.0 if eid == cid and _trait_val(elec, "ambitious") < 50 else 0.0
			var underage_pen := -35.0 if int(cand["age"]) < 16 else 0.0
			var noise := RealmRng.draw_bell(world_seed, eid, RealmRng.STREAM_POL_SUCCESSION, cid + sim_day * 17, 4.5 * election_volatility, 0)
			var base_sc := compat + fame_pts + wealth_pts + stat_pts + amb_pts + op_pts + self_pen + underage_pen + noise

			var p_bonus := 0.0
			for slot_key in _sorted_int_keys(r_endorse):
				var end: Dictionary = r_endorse[slot_key]
				if int(end["candidate_id"]) != cid:
					continue
				var inf_w := float(end["influence_weight"])
				var bribe := int(end["bribe_coin"])
				p_bonus += inf_w * (1.0 + clampf(float(_trait_val(elec, "loyal")) / 250.0, -0.25, 0.35))
				if bribe > 0:
					var greed_f := clampf((float(_trait_val(elec, "greedy")) + 100.0) / 100.0, 0.15, 2.0)
					var honesty_v := _trait_val(elec, "honest")
					if honesty_v >= 65:
						p_bonus -= minf(12.0, float(bribe) * 0.12)
					else:
						var deceit_f := clampf((100.0 - float(honesty_v)) / 100.0, 0.4, 1.8)
						p_bonus += float(bribe) * 0.42 * greed_f * deceit_f

			var total_sc := base_sc + p_bonus
			score_totals[str(cid)] = snappedf(float(score_totals[str(cid)]) + total_sc, 0.000001)
			if base_sc > best_base_score:
				best_base_score = base_sc
				best_base_cid = cid
			if total_sc > best_score:
				best_score = total_sc
				best_cid = cid
				if p_bonus >= 15.0:
					best_reason = "swayed by envoy backing/favor"
				elif fame_pts >= wealth_pts and fame_pts >= op_pts:
					best_reason = "high fame & court prestige"
				elif wealth_pts >= op_pts:
					best_reason = "wealth & patronage"
				else:
					best_reason = "trait affinity & trust"

		var swayed := best_cid != best_base_cid
		if swayed:
			swayed_elector_count += 1
		vote_tally[str(best_cid)] = int(vote_tally[str(best_cid)]) + 1
		ballots.append({
			"elector_id": eid,
			"elector_name": String(elec["name"]),
			"elector_role": String(elec["role"]),
			"chosen_id": best_cid,
			"chosen_name": String(notables[best_cid]["name"]),
			"score": snappedf(best_score, 0.000001),
			"reason": best_reason,
			"swayed": swayed,
			"is_slot_ballot": false,
		})

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2195")
	for slot_key in _sorted_int_keys(r_endorse):
		var end: Dictionary = r_endorse[slot_key]
		var cid := int(end["candidate_id"])
		if cid in candidates and float(end["influence_weight"]) >= 10.0:
			vote_tally[str(cid)] = int(vote_tally[str(cid)]) + 1
			ballots.append({
				"elector_id": -1000 - slot_key,
				"elector_name": "Envoy Slot %d" % slot_key,
				"elector_role": "slot_elector",
				"chosen_id": cid,
				"chosen_name": String(notables[cid]["name"]),
				"score": snappedf(float(end["influence_weight"]), 0.000001),
				"reason": "direct slot endorsement",
				"swayed": true,
				"is_slot_ballot": true,
			})

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2212")
	if ballots.is_empty():
		return _resolve_interregnum_crisis(r, late, "elective", "no_electors", death_ev_id)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2215")
	var ranked := candidates.duplicate()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2216")
	ranked.sort_custom(func(a: int, b: int) -> bool:
		var va := int(vote_tally[str(a)])
		var vb := int(vote_tally[str(b)])
		if va != vb:
			return va > vb
		var sa := float(score_totals[str(a)])
		var sb := float(score_totals[str(b)])
		if absf(sa - sb) > 0.0001:
			return sa > sb
		var fa := float(notables[a]["fame"])
		var fb := float(notables[b]["fame"])
		if absf(fa - fb) > 0.0001:
			return fa > fb
		return a < b
	)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2232")
	var winner_id: int = ranked[0]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2233")
	var runner_up_id: int = ranked[1] if ranked.size() > 1 else 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2234")
	var winner_votes := int(vote_tally[str(winner_id)])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2235")
	var runner_votes := int(vote_tally[str(runner_up_id)]) if runner_up_id != 0 else 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2236")
	var total_votes := ballots.size()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2237")
	var margin := winner_votes - runner_votes
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2238")
	var vote_share := float(winner_votes) / float(maxi(1, total_votes))

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2240")
	var d_leg := 0.10 if vote_share >= 0.50 else 0.02
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2241")
	var d_coh := 0.05 if margin >= 2 else -0.04
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2242")
	var d_unr := -0.04 if margin >= 2 else 0.04

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2244")
	var winner: Dictionary = notables[winner_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2245")
	r["leader"] = winner_id
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2246")
	r["heir"] = runner_up_id
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2247")
	r["interregnum"] = false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2248")
	r["legitimacy"] = snappedf(clampf(leg_before + d_leg, 0.0, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2249")
	r["cohesion"] = snappedf(clampf(coh_before + d_coh, 0.0, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2250")
	if settlements.has(cap_id):
		settlements[cap_id]["unrest"] = snappedf(clampf(unr_before + d_unr, 0.0, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2252")
	r["succession_count"] = int(r["succession_count"]) + 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2253")
	winner["role"] = "ruler"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2254")
	endorsements_by_realm.erase(rid)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2256")
	var contested := margin <= 1 and runner_up_id != 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2257")
	var sit_id := 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2258")
	if contested and systems_succession_crises:
		var sit := _open_situation(SIT_SUCCESSION, "succession", [winner_id, runner_up_id], [rid], cap_id, 0.58,
			{"law": "elective", "narrow_margin": margin, "runner_up": runner_up_id})
		sit_id = int(sit["id"])

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2263")
	_emit_event(EV_ELECTION, "Election", cap_id, winner_id, rid,
		"%s won the Elective council of %s (%d/%d votes, margin %d)." % [
			String(winner["name"]), String(r["name"]), winner_votes, total_votes, margin
		],
		{"winner_votes": winner_votes, "total_votes": total_votes, "runner_up_id": runner_up_id})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2268")
	_emit_event(EV_SUCCESSION, "Succession", cap_id, winner_id, rid,
		"%s ascended as elected sovereign of %s." % [String(winner["name"]), String(r["name"])],
		{"law": "elective", "death_event": death_ev_id})

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2272")
	var named_tally: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2273")
	for cid: int in ranked:
		var vc := int(vote_tally[str(cid)])
		if vc > 0 or cid == winner_id or cid == runner_up_id:
			named_tally.append({
				"candidate_id": cid,
				"candidate_name": String(notables[cid]["name"]),
				"votes": vc,
				"score_total": float(score_totals[str(cid)]),
			})

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2283")
	var rec := {
		"ok": true,
		"law": "elective",
		"realm_id": rid,
		"late_ruler_id": late_id,
		"late_ruler_name": String(late["name"]),
		"successor_id": winner_id,
		"successor_name": String(winner["name"]),
		"runner_up_id": runner_up_id,
		"runner_up_name": String(notables[runner_up_id]["name"]) if runner_up_id != 0 else "",
		"winner_votes": winner_votes,
		"runner_up_votes": runner_votes,
		"total_votes": total_votes,
		"margin": margin,
		"vote_share": snappedf(vote_share, 0.000001),
		"swayed_electors": swayed_elector_count,
		"weak_heir": false,
		"contested": contested,
		"heirless_crisis": false,
		"situation_id": sit_id,
		"legitimacy_before": leg_before,
		"legitimacy_after": float(r["legitimacy"]),
		"legitimacy_delta": snappedf(float(r["legitimacy"]) - leg_before, 0.000001),
		"cohesion_delta": snappedf(float(r["cohesion"]) - coh_before, 0.000001),
		"unrest_delta": snappedf((float(settlements[cap_id]["unrest"]) if settlements.has(cap_id) else 0.0) - unr_before, 0.000001),
		"elector_ballots": ballots,
		"vote_tally": vote_tally,
		"named_tally": named_tally,
		"day": sim_day,
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2313")
	succession_records.append(rec)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_elective:2314")
	return rec


func _resolve_interregnum_crisis(r: Dictionary, late: Dictionary, law: String, reason_tag: String, death_ev_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rid := int(r["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2319")
	var late_id := int(late["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2320")
	var cap_id := int(r["capital"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2321")
	var leg_before := float(r["legitimacy"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2322")
	var coh_before := float(r["cohesion"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2323")
	var unr_before := float(settlements[cap_id]["unrest"]) if settlements.has(cap_id) else 0.0

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2325")
	r["leader"] = 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2326")
	r["heir"] = 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2327")
	r["interregnum"] = true
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2328")
	r["legitimacy"] = snappedf(clampf(leg_before - 0.35, 0.0, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2329")
	r["cohesion"] = snappedf(clampf(coh_before - 0.25, 0.0, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2330")
	if settlements.has(cap_id):
		settlements[cap_id]["unrest"] = snappedf(clampf(unr_before + 0.22, 0.0, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2332")
	r["succession_count"] = int(r["succession_count"]) + 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2333")
	endorsements_by_realm.erase(rid)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2335")
	var claimants: Array[int] = _top_rival_claimants(rid, late_id, 0, 2)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2336")
	var ev_crisis := _emit_event(EV_SUCCESSION_CRISIS, "SuccessionCrisis", cap_id, late_id, rid,
		"%s fell into a Succession Crisis (%s) after the death of %s." % [String(r["name"]), reason_tag, String(late["name"])],
		{"law": law, "heirless": true, "reason": reason_tag, "claimants": claimants, "death_event": death_ev_id})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2339")
	var sit_id := 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2340")
	if systems_succession_crises:
		var sit := _open_situation(SIT_SUCCESSION, "succession", claimants, [rid], cap_id, 0.90,
			{"law": law, "crisis": true, "heirless": true, "reason": reason_tag, "cause_event": int(ev_crisis["id"])})
		sit_id = int(sit["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2344")
	var rec := {
		"ok": true,
		"law": law,
		"realm_id": rid,
		"late_ruler_id": late_id,
		"late_ruler_name": String(late["name"]),
		"successor_id": 0,
		"successor_name": "Vacant Seat (Interregnum)",
		"line_tier": reason_tag,
		"weak_heir": false,
		"contested": true,
		"heirless_crisis": true,
		"claimants": claimants,
		"situation_id": sit_id,
		"legitimacy_before": leg_before,
		"legitimacy_after": float(r["legitimacy"]),
		"legitimacy_delta": snappedf(float(r["legitimacy"]) - leg_before, 0.000001),
		"cohesion_delta": snappedf(float(r["cohesion"]) - coh_before, 0.000001),
		"unrest_delta": snappedf((float(settlements[cap_id]["unrest"]) if settlements.has(cap_id) else 0.0) - unr_before, 0.000001),
		"winner_votes": 0,
		"total_votes": 0,
		"elector_ballots": [],
		"vote_tally": {},
		"day": sim_day,
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2369")
	succession_records.append(rec)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _resolve_interregnum_crisis:2370")
	return rec


# ==============================================================================
# 4. PLOTS (CONSPIRACIES: SECRECY, LEAKS, INTERVENTIONS, EXECUTION)
# ==============================================================================

func create_plot(
	kind: String, leader_id: int, target_id: int, realm_id: int,
	settlement_id: int = 0, conspirator_ids: Array = []
) -> Dictionary:
	if not systems_plots:
		return {"ok": false, "error": "systems.plots is disabled"}
	if not PLOT_CATALOG.has(kind):
		return {"ok": false, "error": "unknown plot kind: %s" % kind}
	if not realms.has(realm_id):
		return {"ok": false, "error": "unknown realm_id: %d" % realm_id}
	var r: Dictionary = realms[realm_id]
	if not bool(r["alive"]):
		return {"ok": false, "error": "realm is not alive"}
	if not notables.has(leader_id) or not bool(notables[leader_id]["alive"]) or String(notables[leader_id]["status"]) != "free":
		return {"ok": false, "error": "leader must be a living free notable"}

	var spec: Dictionary = PLOT_CATALOG[kind]
	var resolved_setl := settlement_id
	if resolved_setl == 0:
		resolved_setl = int(r["capital"])
	if not settlements.has(resolved_setl):
		return {"ok": false, "error": "unknown settlement_id: %d" % resolved_setl}
	if int(settlements[resolved_setl]["owner"]) != realm_id:
		return {"ok": false, "error": "settlement %d does not belong to realm %d" % [resolved_setl, realm_id]}

	var resolved_target := target_id
	if kind in ["assassinate_ruler", "usurp_seat"]:
		var ruler_id := int(r["leader"])
		if resolved_target == 0:
			resolved_target = ruler_id
		if ruler_id == 0 or resolved_target != ruler_id:
			return {"ok": false, "error": "target for %s must be the realm's living ruler" % kind}
		if not notables.has(resolved_target) or not bool(notables[resolved_target]["alive"]) or resolved_target == leader_id:
			return {"ok": false, "error": "target must be a distinct living ruler"}
	elif kind == "frame_rival":
		if not notables.has(resolved_target) or not bool(notables[resolved_target]["alive"]) or String(notables[resolved_target]["status"]) != "free" or resolved_target == leader_id:
			return {"ok": false, "error": "target must be a distinct living free notable"}

	var conspirators: Array[int] = [leader_id]
	for cid_v in conspirator_ids:
		if not (cid_v is int) or (cid_v is bool):
			return {"ok": false, "error": "conspirator_id must be int"}
		var cid := int(cid_v)
		if cid == resolved_target and resolved_target != 0:
			return {"ok": false, "error": "target cannot be recruited as conspirator"}
		if cid == leader_id or cid in conspirators:
			continue
		if not notables.has(cid) or not bool(notables[cid]["alive"]) or String(notables[cid]["status"]) != "free":
			return {"ok": false, "error": "invalid conspirator_id: %d" % cid}
		conspirators.append(cid)

	var pid := next_plot_id
	next_plot_id += 1
	var init_secrecy := snappedf(clampf(float(spec["base_secrecy"]) - 0.04 * float(conspirators.size() - 1), 0.25, 0.95), 0.000001)
	var sit := _open_situation(SIT_PLOT_FORMING, "plot_forming", [leader_id], [resolved_target, realm_id], resolved_setl, 0.68,
		{"plot_id": pid, "kind": kind})

	var plot := {
		"id": pid,
		"kind": kind,
		"label": String(spec["label"]),
		"realm_id": realm_id,
		"settlement_id": resolved_setl,
		"leader_id": leader_id,
		"target_id": resolved_target,
		"conspirators": conspirators,
		"state": "forming",
		"progress": 0.12,
		"secrecy": init_secrecy,
		"target_warned": false,
		"warned_slots": [],
		"blackmailed_slots": [],
		"joined_slots": [],
		"exposed_by_slot": -1,
		"leak_events": [],
		"situation_id": int(sit["id"]),
		"created_day": sim_day,
		"resolved_day": -1,
		"outcome_summary": "",
		"arrested_ids": [],
		"wanted_ids": [],
	}
	plots[pid] = plot
	_emit_event(EV_PLOT_FORMED, "PlotFormed", resolved_setl, leader_id, resolved_target,
		"%s began plotting '%s' in %s." % [String(notables[leader_id]["name"]), String(spec["label"]), String(realms[realm_id]["name"])],
		{"plot_id": pid, "kind": kind})
	return {"ok": true, "plot": plot.duplicate(true)}


func recruit_conspirator(plot_id: int, candidate_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not plots.has(plot_id):
		return {"ok": false, "error": "unknown plot_id: %d" % plot_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd recruit_conspirator:2469")
	var plot: Dictionary = plots[plot_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd recruit_conspirator:2470")
	if String(plot["state"]) != "forming":
		return {"ok": false, "error": "plot is not forming"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd recruit_conspirator:2472")
	if not notables.has(candidate_id) or not bool(notables[candidate_id]["alive"]) or String(notables[candidate_id]["status"]) != "free":
		return {"ok": false, "error": "invalid candidate_id"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd recruit_conspirator:2474")
	if candidate_id == int(plot["target_id"]) or candidate_id in (plot["conspirators"] as Array):
		return {"ok": false, "error": "candidate cannot join this plot"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd recruit_conspirator:2476")
	(plot["conspirators"] as Array).append(candidate_id)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd recruit_conspirator:2477")
	plot["secrecy"] = snappedf(clampf(float(plot["secrecy"]) - 0.05, 0.05, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd recruit_conspirator:2478")
	_emit_event(EV_PLOT_JOINED, "PlotJoined", int(plot["settlement_id"]), candidate_id, int(plot["leader_id"]),
		"%s joined the conspiracy '%s'." % [String(notables[candidate_id]["name"]), String(plot["label"])],
		{"plot_id": plot_id})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd recruit_conspirator:2481")
	return {"ok": true, "plot": plot.duplicate(true)}


func apply_plot_join(plot_id: int, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0:
		return {"ok": false, "error": "slot must be >= 0"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_join:2487")
	if not plots.has(plot_id):
		return {"ok": false, "error": "unknown plot_id"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_join:2489")
	var plot: Dictionary = plots[plot_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_join:2490")
	if String(plot["state"]) != "forming":
		return {"ok": false, "error": "plot is already closed (%s)" % String(plot["state"])}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_join:2492")
	if not _is_plot_viable(plot):
		return {"ok": false, "error": "plot is no longer viable (leader or target incapacitated)"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_join:2494")
	var js: Array = plot["joined_slots"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_join:2495")
	if slot in js:
		return {"ok": false, "error": "slot already joined plot"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_join:2497")
	js.append(slot)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_join:2498")
	plot["progress"] = snappedf(clampf(float(plot["progress"]) + 0.20, 0.0, 0.99), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_join:2499")
	plot["secrecy"] = snappedf(clampf(float(plot["secrecy"]) - 0.04, 0.05, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_join:2500")
	return {"ok": true, "plot": plot.duplicate(true)}


func resolve_plot_exposed(plot_id: int, exposer_actor_id: int, exposer_slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if exposer_slot < -1:
		return {"ok": false, "error": "exposer_slot must be >= -1"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2506")
	if not plots.has(plot_id):
		return {"ok": false, "error": "unknown plot_id: %d" % plot_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2508")
	var plot: Dictionary = plots[plot_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2509")
	if String(plot["state"]) != "forming":
		return {"ok": false, "error": "plot is already resolved (%s)" % String(plot["state"])}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2512")
	var rid := int(plot["realm_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2513")
	var sid := int(plot["settlement_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2514")
	var target_id := int(plot["target_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2515")
	var arrested: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2516")
	var wanted: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2517")
	var conspirators: Array = plot["conspirators"]

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2519")
	for idx in conspirators.size():
		var cid := int(conspirators[idx])
		if not notables.has(cid) or not bool(notables[cid]["alive"]):
			continue
		var c: Dictionary = notables[cid]
		var roll := RealmRng.draw_float01(world_seed, cid, RealmRng.STREAM_POL_VERDICT, plot_id * 13 + idx, 0)
		var jail_p := clampf(0.42 + 0.20 * law_harshness - float(_trait_val(c, "bold")) / 220.0, 0.20, 0.90)
		if cid == int(plot["leader_id"]) or roll < jail_p:
			c["status"] = "jailed"
			c["office"] = 0
			arrested.append(cid)
		else:
			c["status"] = "wanted"
			wanted.append(cid)
		c["infamy"] = snappedf(clampf(float(c["infamy"]) + 0.25, 0.0, 1.0), 0.000001)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2535")
	plot["state"] = "exposed"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2536")
	plot["secrecy"] = 0.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2537")
	plot["resolved_day"] = sim_day
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2538")
	plot["exposed_by_slot"] = exposer_slot
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2539")
	plot["arrested_ids"] = arrested
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2540")
	plot["wanted_ids"] = wanted
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2541")
	var who := ("Slot %d" % exposer_slot) if exposer_slot >= 0 else "the watch"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2542")
	plot["outcome_summary"] = "Exposed by %s: %d jailed, %d marked wanted; target saved." % [who, arrested.size(), wanted.size()]

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2544")
	if realms.has(rid):
		realms[rid]["cohesion"] = snappedf(clampf(float(realms[rid]["cohesion"]) + 0.05, 0.0, 1.0), 0.000001)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2547")
	var ev := _emit_event(EV_PLOT_REVEALED, "PlotRevealed", sid, int(plot["leader_id"]), target_id,
		"Plot '%s' exposed by %s; %d conspirators jailed, %d wanted." % [String(plot["label"]), who, arrested.size(), wanted.size()],
		{"plot_id": plot_id, "exposed_by_slot": exposer_slot, "arrested": arrested, "wanted": wanted, "exposer_actor_id": exposer_actor_id})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2550")
	_emit_event(EV_VERDICT, "Verdict", sid, int(plot["leader_id"]), target_id,
		"Warrants & sentences issued against %s plotters." % String(plot["label"]),
		{"plot_id": plot_id, "arrested_count": arrested.size(), "wanted_count": wanted.size()})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2553")
	_close_situation(int(plot["situation_id"]), "resolved", int(ev["id"]))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd resolve_plot_exposed:2554")
	return {"ok": true, "plot": plot.duplicate(true), "arrested": arrested, "wanted": wanted, "target_saved": true}


func apply_plot_warning(plot_id: int, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0:
		return {"ok": false, "error": "slot must be >= 0"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_warning:2560")
	if not plots.has(plot_id):
		return {"ok": false, "error": "unknown plot_id"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_warning:2562")
	var plot: Dictionary = plots[plot_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_warning:2563")
	if String(plot["state"]) != "forming":
		return {"ok": false, "error": "plot is already closed"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_warning:2565")
	if not _is_plot_viable(plot):
		return {"ok": false, "error": "plot is no longer viable (leader or target incapacitated)"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_warning:2567")
	var wslots: Array = plot["warned_slots"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_warning:2568")
	if slot in wslots:
		return {"ok": false, "error": "slot already warned target about this plot"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_warning:2570")
	wslots.append(slot)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_warning:2571")
	plot["target_warned"] = true
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_warning:2572")
	plot["secrecy"] = snappedf(clampf(float(plot["secrecy"]) - 0.36, 0.05, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_warning:2573")
	plot["progress"] = snappedf(clampf(float(plot["progress"]) - 0.25, 0.0, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_warning:2574")
	(plot["leak_events"] as Array).append({
		"day": sim_day,
		"source": "slot_%d_warning" % slot,
		"secrecy_after": float(plot["secrecy"]),
	})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_warning:2579")
	return {"ok": true, "plot": plot.duplicate(true)}


func apply_plot_blackmail(plot_id: int, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0:
		return {"ok": false, "error": "slot must be >= 0"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2585")
	if not plots.has(plot_id):
		return {"ok": false, "error": "unknown plot_id"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2587")
	var plot: Dictionary = plots[plot_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2588")
	if String(plot["state"]) != "forming":
		return {"ok": false, "error": "plot is already closed"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2590")
	var bslots: Array = plot["blackmailed_slots"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2591")
	if slot in bslots:
		return {"ok": false, "error": "slot already blackmailed this plot"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2593")
	var leader_id := int(plot["leader_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2594")
	if not notables.has(leader_id) or not bool(notables[leader_id]["alive"]) or String(notables[leader_id]["status"]) != "free":
		return {"ok": false, "error": "plot leader is dead or incapacitated"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2596")
	var leader: Dictionary = notables[leader_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2597")
	var payout := mini(65, maxi(15, int(float(leader["wealth"]) * 0.22)))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2598")
	leader["wealth"] = snappedf(maxf(0.0, float(leader["wealth"]) - float(payout)), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2599")
	bslots.append(slot)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2600")
	plot["secrecy"] = snappedf(clampf(float(plot["secrecy"]) - 0.12, 0.05, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd apply_plot_blackmail:2601")
	return {"ok": true, "payout": payout, "plot": plot.duplicate(true)}


func _is_plot_viable(plot: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var leader_id := int(plot["leader_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _is_plot_viable:2606")
	if not notables.has(leader_id) or not bool(notables[leader_id]["alive"]) or String(notables[leader_id]["status"]) != "free":
		return false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _is_plot_viable:2608")
	var rid := int(plot["realm_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _is_plot_viable:2609")
	if not realms.has(rid) or not bool(realms[rid]["alive"]):
		return false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _is_plot_viable:2611")
	var kind := String(plot["kind"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _is_plot_viable:2612")
	var target_id := int(plot["target_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _is_plot_viable:2613")
	if kind in ["assassinate_ruler", "usurp_seat"]:
		var cur_leader := int(realms[rid]["leader"])
		if cur_leader == 0 or cur_leader != target_id or cur_leader == leader_id:
			return false
		if not notables.has(target_id) or not bool(notables[target_id]["alive"]):
			return false
	elif kind == "frame_rival":
		if not notables.has(target_id) or not bool(notables[target_id]["alive"]) or String(notables[target_id]["status"]) != "free":
			return false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _is_plot_viable:2622")
	return true


func _abandon_plot(plot: Dictionary, reason: String) -> void:
	var zzt := Time.get_ticks_usec()
	var pid := int(plot["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _abandon_plot:2627")
	plot["state"] = "abandoned"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _abandon_plot:2628")
	plot["resolved_day"] = sim_day
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _abandon_plot:2629")
	plot["outcome_summary"] = reason
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _abandon_plot:2630")
	var ev := _emit_event(EV_PLOT_ABANDONED, "PlotAbandoned", int(plot["settlement_id"]), int(plot["leader_id"]), int(plot["target_id"]),
		"Conspiracy '%s' abandoned: %s" % [String(plot["label"]), reason],
		{"plot_id": pid, "kind": String(plot["kind"])})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _abandon_plot:2633")
	_close_situation(int(plot["situation_id"]), "moot", int(ev["id"]))


func _step_plots() -> void:
	var zzt := Time.get_ticks_usec()
	if not systems_plots:
		return
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _step_plots:2639")
	for pid: int in _sorted_int_keys(plots):
		var plot: Dictionary = plots[pid]
		if String(plot["state"]) != "forming":
			continue
		var leader_id := int(plot["leader_id"])
		if not notables.has(leader_id) or not bool(notables[leader_id]["alive"]) or String(notables[leader_id]["status"]) != "free":
			_abandon_plot(plot, "Plot collapsed after its leader became incapacitated.")
			continue
		if not _is_plot_viable(plot):
			_abandon_plot(plot, "Plot became moot after its target or realm seat changed.")
			continue

		var kind := String(plot["kind"])
		var spec: Dictionary = PLOT_CATALOG[kind]
		var leader: Dictionary = notables[leader_id]
		var conspirators: Array = plot["conspirators"]
		var active_conspirators := 0
		for cid_v in conspirators:
			var cid := int(cid_v)
			if notables.has(cid) and bool(notables[cid]["alive"]) and String(notables[cid]["status"]) == "free":
				active_conspirators += 1

		var deceit_bonus := maxf(0.0, float(-_trait_val(leader, "honest")) / 1500.0)
		var bold_bonus := maxf(0.0, float(_trait_val(leader, "bold")) / 1800.0)
		var slot_bonus := 0.04 * float((plot["joined_slots"] as Array).size())
		var stag_mult := 1.0 + compute_stagnation_dynamism_boost()
		var prog_gain := (float(spec["base_daily_progress"]) + 0.015 * float(active_conspirators) + deceit_bonus + bold_bonus + slot_bonus) * plot_rate_scale * stag_mult
		var warned_damp := 0.45 if bool(plot["target_warned"]) else 1.0
		plot["progress"] = snappedf(clampf(float(plot["progress"]) + prog_gain * warned_damp, 0.0, 1.0), 0.000001)

		var policy_drain := _realm_plot_secrecy_drain(int(plot["realm_id"]))
		var leak_base := float(spec["base_leak_rate"]) + 0.015 * float(maxi(0, active_conspirators - 1)) + policy_drain
		if bool(plot["target_warned"]):
			leak_base *= 2.1
		leak_base = maxf(0.01, leak_base - deceit_bonus * 0.4)
		var leak_roll := RealmRng.draw_float01(world_seed, pid, RealmRng.STREAM_POL_JUSTICE, sim_day * 19 + active_conspirators, 0)
		if leak_roll < leak_base:
			var drop := 0.14 + 0.08 * RealmRng.draw_float01(world_seed, pid, RealmRng.STREAM_PPL_WITNESS, sim_day * 23, 0)
			plot["secrecy"] = snappedf(clampf(float(plot["secrecy"]) - drop, 0.0, 1.0), 0.000001)
			(plot["leak_events"] as Array).append({
				"day": sim_day,
				"source": "whisper_leak",
				"secrecy_after": float(plot["secrecy"]),
			})
		else:
			plot["secrecy"] = snappedf(clampf(float(plot["secrecy"]) - maxf(0.0, policy_drain * 0.6), 0.0, 1.0), 0.000001)

		if float(plot["secrecy"]) <= 0.0:
			resolve_plot_exposed(pid, 0, -1)
			continue

		if float(plot["progress"]) >= 1.0:
			_execute_plot(plot)


func _execute_plot(plot: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if String(plot["state"]) != "forming":
		return
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2697")
	if not _is_plot_viable(plot):
		_abandon_plot(plot, "Plot became moot immediately prior to execution.")
		return
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2700")
	var pid := int(plot["id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2701")
	var kind := String(plot["kind"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2702")
	var rid := int(plot["realm_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2703")
	var sid := int(plot["settlement_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2704")
	var leader_id := int(plot["leader_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2705")
	var target_id := int(plot["target_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2706")
	var leader: Dictionary = notables[leader_id]

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2708")
	plot["state"] = "executed"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2709")
	plot["resolved_day"] = sim_day
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2710")
	var rev_ev := _emit_event(EV_PLOT_REVEALED, "PlotRevealed", sid, leader_id, target_id,
		"Conspiracy '%s' led by %s struck!" % [String(plot["label"]), String(leader["name"])],
		{"plot_id": pid, "kind": kind, "executed": true})

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2714")
	match kind:
		"assassinate_ruler":
			var succ := trigger_ruler_death(rid, "assassination", int(rev_ev["id"]))
			plot["outcome_summary"] = "Executed: ruler assassinated -> %s succeeded under %s." % [
				String(succ.get("successor_name", "interregnum")),
				String(succ.get("law", "")),
			]
		"usurp_seat":
			var r: Dictionary = realms[rid]
			var old_leader := int(r["leader"])
			if old_leader != leader_id and notables.has(old_leader):
				notables[old_leader]["status"] = "exiled"
				notables[old_leader]["office"] = 0
			r["leader"] = leader_id
			r["interregnum"] = false
			stagnation_years = 0
			last_political_change_day = sim_day
			r["legitimacy"] = snappedf(clampf(float(r["legitimacy"]) - 0.25, 0.0, 1.0), 0.000001)
			r["cohesion"] = snappedf(clampf(float(r["cohesion"]) - 0.18, 0.0, 1.0), 0.000001)
			endorsements_by_realm.erase(rid)
			if settlements.has(sid):
				settlements[sid]["unrest"] = snappedf(clampf(float(settlements[sid]["unrest"]) + 0.18, 0.0, 1.0), 0.000001)
			leader["role"] = "ruler"
			_emit_event(EV_EXILE, "Exile", sid, leader_id, old_leader,
				"%s deposed and exiled the ruler to seize %s." % [String(leader["name"]), String(r["name"])],
				{"plot_id": pid})
			_emit_event(EV_REVOLT, "Revolt", sid, leader_id, rid,
				"%s usurped the seat of %s." % [String(leader["name"]), String(r["name"])],
				{"plot_id": pid})
			plot["outcome_summary"] = "Executed: %s usurped %s; former ruler exiled." % [String(leader["name"]), String(r["name"])]
		"embezzle_tithe":
			var r: Dictionary = realms[rid]
			var stolen := snappedf(float(r["treasury"]) * 0.25, 0.000001)
			r["treasury"] = snappedf(maxf(0.0, float(r["treasury"]) - stolen), 0.000001)
			var consp: Array = plot["conspirators"]
			var share := snappedf(stolen / float(maxi(1, consp.size())), 0.000001)
			for cid_v in consp:
				var cid := int(cid_v)
				if notables.has(cid):
					notables[cid]["wealth"] = snappedf(float(notables[cid]["wealth"]) + share, 0.000001)
			if settlements.has(sid):
				settlements[sid]["unrest"] = snappedf(clampf(float(settlements[sid]["unrest"]) + 0.12, 0.0, 1.0), 0.000001)
			_emit_event(EV_SEIZURE, "Seizure", sid, leader_id, rid,
				"%.1f coin embezzled from %s treasury." % [stolen, String(r["name"])],
				{"plot_id": pid, "amount": stolen})
			plot["outcome_summary"] = "Executed: %.1f coin drained from treasury." % stolen
		"frame_rival":
			var target_name := "target %d" % target_id
			if notables.has(target_id):
				target_name = String(notables[target_id]["name"])
				notables[target_id]["status"] = "jailed"
				notables[target_id]["office"] = 0
				notables[target_id]["fame"] = snappedf(clampf(float(notables[target_id]["fame"]) - 0.30, 0.0, 1.0), 0.000001)
			_emit_event(EV_VERDICT, "Verdict", sid, leader_id, target_id,
				"%s was framed and jailed on fabricated treason." % target_name,
				{"plot_id": pid})
			plot["outcome_summary"] = "Executed: %s framed, jailed, and stripped of office." % target_name
		"sabotage_granary":
			var setl_name := "settlement %d" % sid
			if settlements.has(sid):
				var s: Dictionary = settlements[sid]
				setl_name = String(s["name"])
				var sb: Dictionary = s["sabotage_price_bonus"]
				sb["grain"] = snappedf(float(sb.get("grain", 0.0)) + 0.45, 0.000001)
				s["sabotage_unrest_bonus"] = snappedf(float(s["sabotage_unrest_bonus"]) + 0.20, 0.000001)
			_emit_event(EV_PRICE_SHOCK, "PriceShock", sid, leader_id, sid,
				"Sabotaged granary at %s sent grain prices soaring." % setl_name,
				{"plot_id": pid, "good": "grain", "delta": 0.45})
			plot["outcome_summary"] = "Executed: granary sabotaged (+45%% grain price, +20%% unrest)."

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _execute_plot:2784")
	_close_situation(int(plot["situation_id"]), "resolved", int(rev_ev["id"]))


# ==============================================================================
# 5. POLICIES WITH VISIBLE WORLD SURFACES
# ==============================================================================

func enact_policy(realm_id: int, policy_id: String, actor_id: int, via_council_vote: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not realms.has(realm_id):
		return {"ok": false, "error": "unknown realm_id: %d" % realm_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2794")
	if not POLICY_CATALOG.has(policy_id):
		return {"ok": false, "error": "unknown policy_id: %s" % policy_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2796")
	var r: Dictionary = realms[realm_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2797")
	if not bool(r["alive"]):
		return {"ok": false, "error": "realm is not alive"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2799")
	if not via_council_vote:
		if actor_id == 0 or actor_id != int(r["leader"]) or not notables.has(actor_id) or not bool(notables[actor_id]["alive"]) or String(notables[actor_id]["status"]) != "free":
			return {"ok": false, "error": "unauthorized_actor: only living free ruler or council vote may enact policy"}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2803")
	var active: Array = r["active_policies"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2804")
	if policy_id in active:
		return {"ok": false, "error": "policy already active: %s" % policy_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2806")
	for existing_v in active:
		var existing_id := String(existing_v)
		if policies_conflict(policy_id, existing_id):
			return {"ok": false, "error": "conflicting_policy: %s conflicts with active %s" % [policy_id, existing_id]}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2811")
	active.append(policy_id)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2812")
	var spec: Dictionary = POLICY_CATALOG[policy_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2813")
	r["legitimacy"] = snappedf(clampf(float(r["legitimacy"]) + float(spec["legitimacy_delta"]), 0.0, 1.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2814")
	r["treasury"] = snappedf(maxf(0.0, float(r["treasury"]) + float(spec["treasury_bonus"])), 0.000001)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2816")
	var shifts := _recompute_realm_policy_approvals(realm_id, true)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2817")
	var procl := _render_proclamation(realm_id, policy_id, true)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2818")
	proclamations.append(procl)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2819")
	_emit_event(EV_POLICY_ENACTED, "PolicyEnacted", int(r["capital"]), actor_id, realm_id,
		"%s enacted '%s' (%s)." % [String(r["name"]), String(spec["label"]), String(spec["policy_tag"])],
		{"policy_id": policy_id, "policy_tag": String(spec["policy_tag"]), "proclamation_id": int(procl["id"])})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd enact_policy:2822")
	return {
		"ok": true,
		"realm_id": realm_id,
		"policy_id": policy_id,
		"proclamation": procl,
		"approval_summary": shifts,
	}


func repeal_policy(realm_id: int, policy_id: String, actor_id: int, via_council_vote: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not realms.has(realm_id):
		return {"ok": false, "error": "unknown realm_id: %d" % realm_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd repeal_policy:2834")
	if not POLICY_CATALOG.has(policy_id):
		return {"ok": false, "error": "unknown policy_id: %s" % policy_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd repeal_policy:2836")
	var r: Dictionary = realms[realm_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd repeal_policy:2837")
	if not bool(r["alive"]):
		return {"ok": false, "error": "realm is not alive"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd repeal_policy:2839")
	var active: Array = r["active_policies"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd repeal_policy:2840")
	if not (policy_id in active):
		return {"ok": false, "error": "policy is not active: %s" % policy_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd repeal_policy:2842")
	if not via_council_vote:
		if actor_id == 0 or actor_id != int(r["leader"]) or not notables.has(actor_id) or not bool(notables[actor_id]["alive"]) or String(notables[actor_id]["status"]) != "free":
			return {"ok": false, "error": "unauthorized_actor: only living free ruler or council vote may repeal policy"}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd repeal_policy:2846")
	active.erase(policy_id)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd repeal_policy:2847")
	var shifts := _recompute_realm_policy_approvals(realm_id, true)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd repeal_policy:2848")
	var procl := _render_proclamation(realm_id, policy_id, false)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd repeal_policy:2849")
	proclamations.append(procl)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd repeal_policy:2850")
	_emit_event(EV_POLICY_REPEALED, "PolicyRepealed", int(r["capital"]), actor_id, realm_id,
		"%s repealed '%s'." % [String(r["name"]), String((POLICY_CATALOG[policy_id] as Dictionary)["label"])],
		{"policy_id": policy_id, "proclamation_id": int(procl["id"])})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd repeal_policy:2853")
	return {
		"ok": true,
		"realm_id": realm_id,
		"policy_id": policy_id,
		"proclamation": procl,
		"approval_summary": shifts,
	}


func compute_world_surfaces(settlement_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2865")
	var s: Dictionary = settlements[settlement_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2866")
	var rid := int(s["owner"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2867")
	var active_pols: Array = realms[rid]["active_policies"].duplicate() if realms.has(rid) else []

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2869")
	var price_mults: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2870")
	var base_prices: Dictionary = s["base_prices"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2871")
	var sab_bonus: Dictionary = s["sabotage_price_bonus"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2872")
	for g: String in BASIC8_GOODS:
		price_mults[g] = 1.0 + float(sab_bonus.get(g, 0.0))

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2875")
	var tax_rate := 0.10
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2876")
	var guard_patrol_mult := 1.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2877")
	var fine_mult := 1.0 * clampf(0.6 + 0.4 * law_harshness, 0.4, 2.0)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2878")
	var curfew_active := false
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2879")
	var unrest_delta := float(s["sabotage_unrest_bonus"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2880")
	var policy_tags: Array[String] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2881")
	var visible_props: Array[String] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2882")
	var rumour_set: Dictionary = {}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2884")
	for pid_v in active_pols:
		var pid := String(pid_v)
		if not POLICY_CATALOG.has(pid):
			continue
		var spec: Dictionary = POLICY_CATALOG[pid]
		var pd: Dictionary = spec["price_deltas"]
		for g: String in pd.keys():
			price_mults[g] = float(price_mults.get(g, 1.0)) + float(pd[g])
		tax_rate += float(spec["tax_delta"])
		guard_patrol_mult += float(spec["guard_patrol_delta"])
		fine_mult += float(spec["fine_mult_delta"])
		if bool(spec["curfew_active"]):
			curfew_active = true
		unrest_delta += float(spec["unrest_delta"])
		policy_tags.append(String(spec["policy_tag"]))
		visible_props.append(String(spec["surface_prop"]))
		for rt_v in (spec["rumour_tags"] as Array):
			rumour_set[String(rt_v)] = true

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2903")
	var effective_prices: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2904")
	for g: String in BASIC8_GOODS:
		var mult := snappedf(clampf(float(price_mults[g]), 0.25, 4.0), 0.000001)
		price_mults[g] = mult
		effective_prices[g] = snappedf(float(base_prices.get(g, 1.0)) * mult, 0.000001)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2909")
	var rumour_tags: Array[String] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2910")
	for k: String in rumour_set.keys():
		rumour_tags.append(k)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2912")
	rumour_tags.sort()

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2914")
	var realm_procls: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2915")
	for p_d: Dictionary in proclamations:
		if int(p_d["realm_id"]) == rid:
			realm_procls.append(p_d)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2919")
	var approval_summary := _recompute_realm_policy_approvals(rid, false)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2920")
	var base_unrest := float(s["unrest"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2921")
	var eff_unrest := snappedf(clampf(base_unrest + unrest_delta, 0.0, 1.0), 0.000001)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd compute_world_surfaces:2923")
	return {
		"ok": true,
		"settlement_id": settlement_id,
		"settlement_name": String(s["name"]),
		"realm_id": rid,
		"realm_name": String(realms[rid]["name"]) if realms.has(rid) else "Independent",
		"active_policies": active_pols,
		"policy_tags": policy_tags,
		"base_prices": base_prices.duplicate(true),
		"price_multipliers": price_mults,
		"effective_prices": effective_prices,
		"tax_rate": snappedf(clampf(tax_rate, 0.0, 0.65), 0.000001),
		"tax_delta": snappedf(tax_rate - 0.10, 0.000001),
		"guard_patrol_mult": snappedf(maxf(0.25, guard_patrol_mult), 0.000001),
		"curfew_active": curfew_active,
		"fine_mult": snappedf(maxf(0.25, fine_mult), 0.000001),
		"law_harshness": law_harshness,
		"base_unrest": base_unrest,
		"unrest_delta": snappedf(unrest_delta, 0.000001),
		"effective_unrest": eff_unrest,
		"visible_props": visible_props,
		"rumour_tags": rumour_tags,
		"proclamations": realm_procls,
		"approval_summary": approval_summary,
	}


func _recompute_realm_policy_approvals(realm_id: int, write_back: bool = true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rows: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _recompute_realm_policy_approvals:2952")
	if not realms.has(realm_id):
		return {"supporters": 0, "opponents": 0, "neutral": 0, "mean_delta": 0.0, "notables": rows}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _recompute_realm_policy_approvals:2954")
	var active: Array = realms[realm_id]["active_policies"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _recompute_realm_policy_approvals:2955")
	var supporters := 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _recompute_realm_policy_approvals:2956")
	var opponents := 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _recompute_realm_policy_approvals:2957")
	var neutral := 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _recompute_realm_policy_approvals:2958")
	var total_delta := 0.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _recompute_realm_policy_approvals:2959")
	for nid: int in _sorted_int_keys(notables):
		var n: Dictionary = notables[nid]
		if not bool(n["alive"]) or int(n["liege"]) != realm_id:
			continue
		var delta := 0.0
		for pid_v in active:
			var spec: Dictionary = POLICY_CATALOG[String(pid_v)]
			delta += float(spec.get("base_approval", 0.0))
			var aff: Dictionary = spec["trait_affinity"]
			for tn: String in aff.keys():
				delta += (float(_trait_val(n, tn)) / 100.0) * float(aff[tn]) * 28.0
		delta = snappedf(clampf(delta, -100.0, 100.0), 0.000001)
		if write_back:
			n["policy_approval"] = delta
		total_delta += delta
		var stance := "neutral"
		if delta >= 6.0:
			stance = "supports"
			supporters += 1
		elif delta <= -6.0:
			stance = "opposes"
			opponents += 1
		else:
			neutral += 1
		rows.append({
			"notable_id": nid,
			"name": String(n["name"]),
			"role": String(n["role"]),
			"approval_delta": delta,
			"stance": stance,
		})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _recompute_realm_policy_approvals:2990")
	var mean_d := snappedf(total_delta / float(maxi(1, rows.size())), 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _recompute_realm_policy_approvals:2991")
	return {
		"supporters": supporters,
		"opponents": opponents,
		"neutral": neutral,
		"mean_delta": mean_d,
		"notables": rows,
	}


func _render_proclamation(realm_id: int, policy_id: String, is_enact: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = realms[realm_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3002")
	var spec: Dictionary = POLICY_CATALOG[policy_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3003")
	var ruler_id := int(r["leader"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3004")
	var ruler_name := String(notables[ruler_id]["name"]) if notables.has(ruler_id) else "the High Council"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3005")
	var realm_name := String(r["name"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3006")
	var gov := String(r["government"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3007")
	var pid_serial := next_proclamation_id
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3008")
	next_proclamation_id += 1

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3010")
	var heading_sym := "procl.heading." + (gov if _doc_symbols.has("procl.heading." + gov) else "monarchy")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3011")
	var heading := _pick_doc_line(heading_sym, pid_serial, 1, "BY ORDER OF THE CROWN")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3012")
	var preamble := _pick_doc_line("procl.preamble", pid_serial, 2, "Let all persons within these lands take notice:")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3013")
	var decree := ""
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3014")
	if is_enact:
		var pkey := String(spec["procl_key"])
		decree = _pick_policy_decree(pkey, String(spec["label"]), pid_serial)
	else:
		decree = _pick_doc_line("procl.decree.policy_repealed", pid_serial, 3, "the law of {procl.policy|noun} is ended.")

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3020")
	var penalty := ""
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3021")
	if is_enact:
		if law_harshness < 0.7:
			penalty = "Those who disobey shall be fined."
		elif law_harshness < 1.4:
			penalty = "Those who disobey shall be fined and set in the stocks."
		else:
			penalty = "Those who disobey shall answer to the gallows."
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3028")
	var signoff := _pick_doc_line("procl.signoff", pid_serial, 4, "Given under our seal.")

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3030")
	var subs := {
		"{procl.ruler}": ruler_name,
		"{procl.realm}": realm_name,
		"{procl.amount}": String(spec["amount_text"]),
		"{procl.policy|noun}": String(spec["label"]),
		"{procl.policy|noun.cap}": String(spec["label"]),
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3037")
	for k: String in subs.keys():
		heading = heading.replace(k, String(subs[k]))
		preamble = preamble.replace(k, String(subs[k]))
		decree = decree.replace(k, String(subs[k]))
		signoff = signoff.replace(k, String(subs[k]))

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3043")
	var body := "%s — %s %s %s %s" % [heading, preamble, decree, penalty, signoff]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3044")
	body = body.replace("  ", " ").strip_edges()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _render_proclamation:3045")
	return {
		"id": pid_serial,
		"realm_id": realm_id,
		"policy_id": policy_id,
		"policy_label": String(spec["label"]),
		"action": "enacted" if is_enact else "repealed",
		"heading": heading,
		"text": body,
		"surface_prop": String(spec["surface_prop"]),
		"day": sim_day,
	}


func _pick_doc_line(sym: String, owner_id: int, n: int, fallback: String) -> String:
	var zzt := Time.get_ticks_usec()
	if not _doc_symbols.has(sym):
		return fallback
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_doc_line:3061")
	var arr: Array = _doc_symbols[sym]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_doc_line:3062")
	var candidates: Array[String] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_doc_line:3063")
	for item in arr:
		if item is String:
			candidates.append(String(item))
		elif item is Dictionary and (item as Dictionary).has("t") and not (item as Dictionary).has("when"):
			candidates.append(String((item as Dictionary)["t"]))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_doc_line:3068")
	if candidates.is_empty():
		return fallback
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_doc_line:3070")
	var idx := RealmRng.draw_int_range(world_seed, owner_id, RealmRng.STREAM_CNT_TEXT, sim_day, n, 0, candidates.size() - 1)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_doc_line:3071")
	return candidates[idx]


func _pick_policy_decree(procl_key: String, label: String, _owner_id: int) -> String:
	var zzt := Time.get_ticks_usec()
	if _doc_symbols.has("procl.decree.policy_enacted"):
		for item in (_doc_symbols["procl.decree.policy_enacted"] as Array):
			if item is Dictionary and (item as Dictionary).has("when"):
				var conds: Array = (item as Dictionary)["when"]
				for c_v in conds:
					if String(c_v) == ("procl.policy == " + procl_key):
						return String((item as Dictionary)["t"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_policy_decree:3082")
	if procl_key == "open_market":
		return "gates and stalls stand open to all merchants without bridge toll."
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_policy_decree:3084")
	if procl_key == "fire_watch":
		return "every roof shall keep water buckets ready and heed the fire wardens."
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_policy_decree:3086")
	return "a new law is proclaimed: %s." % label


# ==============================================================================
# 6. SIMULATION STEPPING
# ==============================================================================

func step_day() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	sim_day += 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd step_day:3095")
	sim_tick = sim_day * 1440
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd step_day:3096")
	_step_ambitions()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd step_day:3097")
	_step_plots()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd step_day:3098")
	_step_policy_churn()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd step_day:3099")
	return {
		"ok": true,
		"sim_day": sim_day,
		"sim_tick": sim_tick,
		"state_hash": state_hash(),
	}


func step_days(n_days: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if n_days < 0 or n_days > 3650:
		return {"ok": false, "error": "n_days out of range [0, 3650]"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd step_days:3110")
	for _i in n_days:
		step_day()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd step_days:3112")
	return {"ok": true, "sim_day": sim_day, "state_hash": state_hash()}


# ==============================================================================
# 7. INTERNAL HELPERS, EVENTS, SITUATIONS, NOTICEFEED BRIDGE & SERIALIZATION
# ==============================================================================

func _realm_plot_secrecy_drain(realm_id: int) -> float:
	var zzt := Time.get_ticks_usec()
	if not realms.has(realm_id):
		return 0.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _realm_plot_secrecy_drain:3122")
	var total := 0.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _realm_plot_secrecy_drain:3123")
	for pid_v in (realms[realm_id]["active_policies"] as Array):
		var pid := String(pid_v)
		if POLICY_CATALOG.has(pid):
			total += float((POLICY_CATALOG[pid] as Dictionary)["plot_secrecy_drain"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _realm_plot_secrecy_drain:3127")
	return total


func _emit_event(kind: int, kind_token: String, place: int, agent: int, target: int, summary: String, meta: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var eid := next_event_id
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _emit_event:3132")
	next_event_id += 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _emit_event:3133")
	var ev := {
		"id": eid,
		"day": sim_day,
		"tick": sim_tick,
		"kind": kind,
		"kind_token": kind_token,
		"place": place,
		"agent": agent,
		"target": target,
		"summary": summary,
		"meta": meta.duplicate(true),
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _emit_event:3145")
	events.append(ev)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _emit_event:3146")
	_forward_event_to_notice_feed(ev)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _emit_event:3147")
	return ev


func _forward_event_to_notice_feed(ev: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if notice_feed == null:
		return
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _forward_event_to_notice_feed:3153")
	var token := String(ev["kind_token"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _forward_event_to_notice_feed:3154")
	if notice_feed.entry_for_event(token).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _forward_event_to_notice_feed:3156")
	var place := int(ev["place"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _forward_event_to_notice_feed:3157")
	var ctx := {
		"settlement_id": place,
		"event_id": int(ev["id"]),
		"tick": int(ev["tick"]),
		"text": String(ev["summary"]),
		"now_ms": int(ev["tick"]) * 1000,
		"in_settlement": true,
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _forward_event_to_notice_feed:3165")
	for slot: int in notice_feed.slot_ids():
		notice_feed.push_event(slot, token, ctx)


func _open_situation(kind: int, kind_token: String, wanting: Array, subjects: Array, place: int, stakes: float, meta: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := next_situation_id
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _open_situation:3171")
	next_situation_id += 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _open_situation:3172")
	var w_ints: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _open_situation:3173")
	for x in wanting:
		w_ints.append(int(x))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _open_situation:3175")
	var s_ints: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _open_situation:3176")
	for x in subjects:
		s_ints.append(int(x))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _open_situation:3178")
	var sit := {
		"id": sid,
		"kind": kind,
		"kind_token": kind_token,
		"wanting": w_ints,
		"subjects": s_ints,
		"place": place,
		"stakes": snappedf(clampf(stakes, 0.0, 1.0), 0.000001),
		"state": "open",
		"opened_day": sim_day,
		"closed_day": -1,
		"close_event_id": 0,
		"meta": meta.duplicate(true),
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _open_situation:3192")
	situations[sid] = sit
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _open_situation:3193")
	var ev := _emit_event(EV_SITUATION_OPENED, "SituationOpened", place, w_ints[0] if not w_ints.is_empty() else 0, s_ints[0] if not s_ints.is_empty() else 0,
		"Situation '%s' opened at place %d." % [kind_token, place], {"situation_id": sid, "kind_token": kind_token})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _open_situation:3195")
	if notice_feed != null:
		var stage := "crisis" if stakes >= 0.70 else "boil"
		if not notice_feed.entry_for_situation(kind_token, stage).is_empty():
			var sctx := {
				"settlement_id": place,
				"event_id": int(ev["id"]),
				"tick": sim_tick,
				"text": "Political situation: %s" % kind_token.replace("_", " "),
				"now_ms": sim_tick * 1000,
				"in_settlement": true,
			}
			for slot: int in notice_feed.slot_ids():
				notice_feed.push_situation(slot, kind_token, stage, sctx)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _open_situation:3208")
	return sit


func _close_situation(situation_id: int, new_state: String, cause_event_id: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not situations.has(situation_id):
		return
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _close_situation:3214")
	var sit: Dictionary = situations[situation_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _close_situation:3215")
	if String(sit["state"]) != "open":
		return
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _close_situation:3217")
	sit["state"] = new_state
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _close_situation:3218")
	sit["closed_day"] = sim_day
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _close_situation:3219")
	sit["close_event_id"] = cause_event_id
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _close_situation:3220")
	_emit_event(EV_SITUATION_CLOSED, "SituationClosed", int(sit["place"]), 0, situation_id,
		"Situation '%s' closed (%s)." % [String(sit["kind_token"]), new_state],
		{"situation_id": situation_id, "state": new_state, "cause_event_id": cause_event_id})
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _close_situation:3223")
	if notice_feed != null:
		var token := String(sit["kind_token"])
		if not notice_feed.entry_for_situation(token, "closed").is_empty():
			var sctx := {
				"settlement_id": int(sit["place"]),
				"event_id": cause_event_id,
				"tick": sim_tick,
				"text": "Situation '%s' closed (%s)." % [token.replace("_", " "), new_state],
				"now_ms": sim_tick * 1000,
			}
			for slot: int in notice_feed.slot_ids():
				notice_feed.push_situation(slot, token, "closed", sctx)


func _trait_val(n: Dictionary, trait_name: String) -> int:
	var zzt := Time.get_ticks_usec()
	var idx := TRAIT_NAMES.find(trait_name)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _trait_val:3239")
	if idx < 0:
		return 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _trait_val:3241")
	var arr: Array = n["traits"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _trait_val:3242")
	return int(arr[idx]) if idx < arr.size() else 0


func _compute_trait_compat(a: Dictionary, b: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var ta: Array = a["traits"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _compute_trait_compat:3247")
	var tb: Array = b["traits"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _compute_trait_compat:3248")
	var acc := 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _compute_trait_compat:3249")
	for i in 8:
		acc += int(TRAIT_COMPAT_WEIGHTS[i]) * int(ta[i]) * int(tb[i])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _compute_trait_compat:3251")
	return int(acc / 400)


func _pick_rival_for(notable_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var n: Dictionary = notables[notable_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_rival_for:3256")
	var rid := int(n["liege"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_rival_for:3257")
	var worst_id := 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_rival_for:3258")
	var worst_op := 999
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_rival_for:3259")
	for other_id: int in _sorted_int_keys(notables):
		if other_id == notable_id:
			continue
		var o: Dictionary = notables[other_id]
		if not bool(o["alive"]) or int(o["liege"]) != rid:
			continue
		var op := int((n["opinion_of"] as Dictionary).get(str(other_id), 0))
		if op < worst_op:
			worst_op = op
			worst_id = other_id
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _pick_rival_for:3269")
	return worst_id


func _top_rival_claimants(realm_id: int, exclude_a: int, exclude_b: int, max_n: int) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var cands: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _top_rival_claimants:3274")
	for nid: int in _sorted_int_keys(notables):
		if nid == exclude_a or nid == exclude_b:
			continue
		var p: Dictionary = notables[nid]
		if not bool(p["alive"]) or String(p["status"]) != "free" or int(p["liege"]) != realm_id or int(p["age"]) < 16:
			continue
		if _trait_val(p, "ambitious") >= 20 or float(p["fame"]) >= 0.50:
			cands.append(nid)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _top_rival_claimants:3282")
	cands.sort_custom(func(a: int, b: int) -> bool:
		var sa := float(notables[a]["fame"]) * 100.0 + float(_trait_val(notables[a], "ambitious"))
		var sb := float(notables[b]["fame"]) * 100.0 + float(_trait_val(notables[b], "ambitious"))
		return sa > sb if absf(sa - sb) > 0.0001 else a < b
	)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _top_rival_claimants:3287")
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _top_rival_claimants:3288")
	for i in mini(max_n, cands.size()):
		out.append(cands[i])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _top_rival_claimants:3290")
	return out


func _find_next_hereditary_heir(realm_id: int, ruler_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	if not notables.has(ruler_id):
		return 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _find_next_hereditary_heir:3296")
	var ruler: Dictionary = notables[ruler_id]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _find_next_hereditary_heir:3297")
	var children: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _find_next_hereditary_heir:3298")
	for nid: int in _sorted_int_keys(notables):
		if nid == ruler_id:
			continue
		var p: Dictionary = notables[nid]
		if bool(p["alive"]) and String(p["status"]) == "free" and int(p["liege"]) == realm_id and int(p["parent_id"]) == ruler_id:
			children.append(nid)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _find_next_hereditary_heir:3304")
	if not children.is_empty():
		children.sort_custom(func(a: int, b: int) -> bool:
			var ba := int(notables[a]["birth_tick"])
			var bb := int(notables[b]["birth_tick"])
			return ba < bb if ba != bb else a < b
		)
		return children[0]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _find_next_hereditary_heir:3311")
	var sibs: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _find_next_hereditary_heir:3312")
	for sid_v in (ruler["sibling_ids"] as Array):
		var sid := int(sid_v)
		if sid != ruler_id and notables.has(sid) and bool(notables[sid]["alive"]) and String(notables[sid]["status"]) == "free" and int(notables[sid]["liege"]) == realm_id:
			sibs.append(sid)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _find_next_hereditary_heir:3316")
	if not sibs.is_empty():
		sibs.sort_custom(func(a: int, b: int) -> bool:
			var ba := int(notables[a]["birth_tick"])
			var bb := int(notables[b]["birth_tick"])
			return ba < bb if ba != bb else a < b
		)
		return sibs[0]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _find_next_hereditary_heir:3323")
	var cadets: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _find_next_hereditary_heir:3324")
	for cid_v in (ruler["cadet_kin_ids"] as Array):
		var cid := int(cid_v)
		if cid != ruler_id and notables.has(cid) and bool(notables[cid]["alive"]) and String(notables[cid]["status"]) == "free" and int(notables[cid]["liege"]) == realm_id:
			cadets.append(cid)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _find_next_hereditary_heir:3328")
	if not cadets.is_empty():
		cadets.sort_custom(func(a: int, b: int) -> bool:
			var ba := int(notables[a]["birth_tick"])
			var bb := int(notables[b]["birth_tick"])
			return ba < bb if ba != bb else a < b
		)
		return cadets[0]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _find_next_hereditary_heir:3335")
	return 0


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var ks: Array[int] = []
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _sorted_int_keys:3340")
	for k in d.keys():
		ks.append(int(k))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _sorted_int_keys:3342")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _sorted_int_keys:3343")
	return ks


## Canonical raw state dictionary (exact int64s in memory).
func to_raw_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var realms_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3349")
	for k: int in _sorted_int_keys(realms):
		realms_out[RealmRng.to_hex64(k)] = (realms[k] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3351")
	var setts_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3352")
	for k: int in _sorted_int_keys(settlements):
		setts_out[RealmRng.to_hex64(k)] = (settlements[k] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3354")
	var nots_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3355")
	for k: int in _sorted_int_keys(notables):
		nots_out[RealmRng.to_hex64(k)] = (notables[k] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3357")
	var plots_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3358")
	for k: int in _sorted_int_keys(plots):
		plots_out[RealmRng.to_hex64(k)] = (plots[k] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3360")
	var sits_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3361")
	for k: int in _sorted_int_keys(situations):
		sits_out[RealmRng.to_hex64(k)] = (situations[k] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3363")
	var end_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3364")
	for rk: int in _sorted_int_keys(endorsements_by_realm):
		var rmap: Dictionary = endorsements_by_realm[rk]
		var slot_map: Dictionary = {}
		for sk: int in _sorted_int_keys(rmap):
			slot_map[RealmRng.to_hex64(sk)] = (rmap[sk] as Dictionary).duplicate(true)
		end_out[RealmRng.to_hex64(rk)] = slot_map

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3371")
	var kb_out := {
		"law_harshness": snappedf(law_harshness, 0.000001),
		"election_volatility": snappedf(election_volatility, 0.000001),
		"plot_rate_scale": snappedf(plot_rate_scale, 0.000001),
		"succession_crisis_rate": snappedf(succession_crisis_rate, 0.000001),
		"ambition_stall_days": ambition_stall_days,
		"systems_plots": systems_plots,
		"systems_succession_crises": systems_succession_crises,
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3380")
	if not is_equal_approx(knob_talent_spread, 1.0):
		kb_out["talent_spread"] = snappedf(knob_talent_spread, 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3382")
	if not is_equal_approx(knob_faith_diversity, 1.0):
		kb_out["faith_diversity"] = snappedf(knob_faith_diversity, 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3384")
	if knob_quirk_min != 2 or knob_quirk_max != 3:
		kb_out["quirk_count"] = [knob_quirk_min, knob_quirk_max]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3386")
	if knob_memory_cap != 32:
		kb_out["memory_cap"] = knob_memory_cap
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3388")
	if knob_name_style != "culture":
		kb_out["name_style"] = knob_name_style
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3390")
	if not is_equal_approx(knob_policy_churn, 1.0):
		kb_out["policy_churn"] = snappedf(knob_policy_churn, 0.000001)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3392")
	if knob_independents != ["free_holds"]:
		kb_out["independents"] = knob_independents.duplicate()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3394")
	if not knob_stagnation_guard:
		kb_out["stagnation_guard"] = knob_stagnation_guard
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3396")
	if not is_equal_approx(knob_border_blend, 0.25):
		kb_out["border_blend"] = snappedf(knob_border_blend, 0.000001)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3399")
	var raw_out := {
		"format": FORMAT_ID,
		"version": FORMAT_VERSION,
		"world_seed": world_seed,
		"sim_day": sim_day,
		"sim_tick": sim_tick,
		"source_label": source_label,
		"live_chronicle_hash": live_chronicle_hash,
		"knobs": kb_out,
		"counters": {
			"next_event_id": next_event_id,
			"next_plot_id": next_plot_id,
			"next_situation_id": next_situation_id,
			"next_proclamation_id": next_proclamation_id,
		},
		"realms": realms_out,
		"settlements": setts_out,
		"notables": nots_out,
		"plots": plots_out,
		"situations": sits_out,
		"events": events.duplicate(true),
		"proclamations": proclamations.duplicate(true),
		"succession_records": succession_records.duplicate(true),
		"endorsements": end_out,
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3424")
	if stagnation_years != 0:
		raw_out["stagnation_years"] = stagnation_years
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3426")
	if last_political_change_day != 1:
		raw_out["last_political_change_day"] = last_political_change_day
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3428")
	if not _realm_last_policy_day.is_empty():
		var lp_out: Dictionary = {}
		for rk: int in _sorted_int_keys(_realm_last_policy_day):
			lp_out[RealmRng.to_hex64(rk)] = int(_realm_last_policy_day[rk])
		raw_out["realm_last_policy_day"] = lp_out
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_raw_dict:3433")
	return raw_out


## Deterministic SHA-256 hex digest (64 lowercase hex chars) via canonical RealmRng.hash_variant.
func state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(to_raw_dict())


## Lossless `$i64`-safe save Dictionary (suitable for SaveGame `NOTB` section 255 or standalone JSON).
func to_save_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var raw := to_raw_dict()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_save_dict:3444")
	if RealmRng.holding():
		return RealmRng.sealed(raw, "state_hash_hex")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_save_dict:3446")
	var h := RealmRng.hash_variant(raw)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_save_dict:3447")
	var enc: Dictionary = RealmRng.encode_json_safe(raw, false)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_save_dict:3448")
	enc["state_hash_hex"] = h
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd to_save_dict:3449")
	return enc


func to_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return to_save_dict()


func save_json() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.canonical_json(to_save_dict(), false)


## Atomic validated restore from `to_save_dict()` or SaveGame `NOTB` decoded section 255.
func from_save_dict(d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary):
		return {"ok": false, "error": "snapshot root must be Dictionary"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3464")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3465")
	if String(dd.get("format", "")) != FORMAT_ID:
		return {"ok": false, "error": "unsupported format: %s" % String(dd.get("format", ""))}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3467")
	if not dd.has("state_hash_hex") or not (dd["state_hash_hex"] is String):
		return {"ok": false, "error": "missing state_hash_hex checksum"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3469")
	var claimed_hash := String(dd["state_hash_hex"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3470")
	if not _is_valid_digest_hex(claimed_hash):
		return {"ok": false, "error": "malformed state_hash_hex checksum"}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3473")
	var body := dd.duplicate(true)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3474")
	body.erase("state_hash_hex")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3475")
	var dec := decode_i64_tree(body)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3476")
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": "decode failed: %s" % String(dec.get("error", "not dict"))}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3478")
	var raw: Dictionary = dec["value"]

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3480")
	if not (raw.get("version") is int) or int(raw["version"]) != FORMAT_VERSION:
		return {"ok": false, "error": "unsupported version"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3482")
	for req_key: String in ["world_seed", "sim_day", "sim_tick", "knobs", "counters", "realms", "settlements", "notables", "plots", "situations", "events", "proclamations", "succession_records", "endorsements"]:
		if not raw.has(req_key):
			return {"ok": false, "error": "missing required field: %s" % req_key}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3485")
	if not (raw["world_seed"] is int) or not (raw["sim_day"] is int) or int(raw["sim_day"]) < 1 or not (raw["sim_tick"] is int) or int(raw["sim_tick"]) < 0:
		return {"ok": false, "error": "invalid seed/time header"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3487")
	if raw.has("source_label") and not (raw["source_label"] is String):
		return {"ok": false, "error": "source_label must be String"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3489")
	if raw.has("live_chronicle_hash") and not (raw["live_chronicle_hash"] is String):
		return {"ok": false, "error": "live_chronicle_hash must be String"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3491")
	if not (raw["knobs"] is Dictionary) or not (raw["counters"] is Dictionary):
		return {"ok": false, "error": "knobs and counters must be Dictionaries"}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3494")
	var kb: Dictionary = raw["knobs"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3495")
	var knob_bounds := {
		"law_harshness": 2.0,
		"election_volatility": 2.0,
		"plot_rate_scale": 3.0,
		"succession_crisis_rate": 3.0,
	}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3501")
	for fn: String in knob_bounds.keys():
		if not _is_finite_number(kb.get(fn, NAN)):
			return {"ok": false, "error": "invalid knob: %s" % fn}
		var fv := float(kb[fn])
		if fv < 0.0 or fv > float(knob_bounds[fn]):
			return {"ok": false, "error": "knob out of range: %s" % fn}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3507")
	if not (kb.get("ambition_stall_days") is int) or int(kb["ambition_stall_days"]) < 1 or int(kb["ambition_stall_days"]) > 60:
		return {"ok": false, "error": "invalid ambition_stall_days"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3509")
	if not (kb.get("systems_plots") is bool) or not (kb.get("systems_succession_crises") is bool):
		return {"ok": false, "error": "invalid boolean system knobs"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3511")
	var next_tspread := 1.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3512")
	if kb.has("talent_spread"):
		if not _is_finite_number(kb["talent_spread"]) or float(kb["talent_spread"]) < 0.0 or float(kb["talent_spread"]) > 3.0:
			return {"ok": false, "error": "invalid talent_spread in snapshot"}
		next_tspread = float(kb["talent_spread"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3516")
	var next_fdiv := 1.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3517")
	if kb.has("faith_diversity"):
		if not _is_finite_number(kb["faith_diversity"]) or float(kb["faith_diversity"]) < 0.0 or float(kb["faith_diversity"]) > 3.0:
			return {"ok": false, "error": "invalid faith_diversity in snapshot"}
		next_fdiv = float(kb["faith_diversity"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3521")
	var next_qmin := 2
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3522")
	var next_qmax := 3
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3523")
	if kb.has("quirk_count"):
		var qp := _parse_quirk_count(kb["quirk_count"])
		if not bool(qp["ok"]):
			return qp
		next_qmin = int(qp["min"])
		next_qmax = int(qp["max"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3529")
	var next_mcap := 32
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3530")
	if kb.has("memory_cap"):
		if not (kb["memory_cap"] is int) or int(kb["memory_cap"]) < 8 or int(kb["memory_cap"]) > 64:
			return {"ok": false, "error": "invalid memory_cap in snapshot"}
		next_mcap = int(kb["memory_cap"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3534")
	var next_nstyle := "culture"
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3535")
	if kb.has("name_style"):
		if not (kb["name_style"] is String) or not (String(kb["name_style"]) in NAME_STYLE_OPTIONS):
			return {"ok": false, "error": "invalid name_style in snapshot"}
		next_nstyle = String(kb["name_style"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3539")
	var next_pchurn := 1.0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3540")
	if kb.has("policy_churn"):
		if not _is_finite_number(kb["policy_churn"]) or float(kb["policy_churn"]) < 0.0 or float(kb["policy_churn"]) > 3.0:
			return {"ok": false, "error": "invalid policy_churn in snapshot"}
		next_pchurn = float(kb["policy_churn"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3544")
	var next_indep: Array[String] = ["free_holds"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3545")
	if kb.has("independents"):
		var ip := _parse_independents(kb["independents"])
		if not bool(ip["ok"]):
			return ip
		next_indep = ip["values"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3550")
	var next_stag := true
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3551")
	if kb.has("stagnation_guard"):
		if not (kb["stagnation_guard"] is bool):
			return {"ok": false, "error": "invalid stagnation_guard in snapshot"}
		next_stag = bool(kb["stagnation_guard"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3555")
	var next_bblend := 0.25
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3556")
	if kb.has("border_blend"):
		if not _is_finite_number(kb["border_blend"]) or float(kb["border_blend"]) < 0.0 or float(kb["border_blend"]) > 1.0:
			return {"ok": false, "error": "invalid border_blend in snapshot"}
		next_bblend = float(kb["border_blend"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3560")
	var next_stag_years := 0
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3561")
	if raw.has("stagnation_years"):
		if not (raw["stagnation_years"] is int) or int(raw["stagnation_years"]) < 0:
			return {"ok": false, "error": "invalid stagnation_years in snapshot"}
		next_stag_years = int(raw["stagnation_years"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3565")
	var next_last_pol_chg := 1
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3566")
	if raw.has("last_political_change_day"):
		if not (raw["last_political_change_day"] is int) or int(raw["last_political_change_day"]) < 1:
			return {"ok": false, "error": "invalid last_political_change_day in snapshot"}
		next_last_pol_chg = int(raw["last_political_change_day"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3570")
	var next_rlpd: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3571")
	if raw.has("realm_last_policy_day"):
		if not (raw["realm_last_policy_day"] is Dictionary):
			return {"ok": false, "error": "realm_last_policy_day must be Dictionary"}
		for rlk_s in (raw["realm_last_policy_day"] as Dictionary).keys():
			var rlp := RealmRng.from_hex64(String(rlk_s), true)
			var rlv: Variant = (raw["realm_last_policy_day"] as Dictionary)[rlk_s]
			if not bool(rlp["ok"]) or not (rlv is int) or int(rlv) < 1:
				return {"ok": false, "error": "invalid realm_last_policy_day entry"}
			next_rlpd[int(rlp["value"])] = int(rlv)

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3581")
	var ct: Dictionary = raw["counters"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3582")
	for ck: String in ["next_event_id", "next_plot_id", "next_situation_id", "next_proclamation_id"]:
		if not ct.has(ck) or not (ct[ck] is int):
			return {"ok": false, "error": "missing or invalid counter: %s" % ck}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3586")
	var new_realms := _decode_entity_map(raw["realms"], "realms")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3587")
	if not bool(new_realms["ok"]):
		return new_realms
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3589")
	var new_setts := _decode_entity_map(raw["settlements"], "settlements")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3590")
	if not bool(new_setts["ok"]):
		return new_setts
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3592")
	var new_nots := _decode_entity_map(raw["notables"], "notables")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3593")
	if not bool(new_nots["ok"]):
		return new_nots
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3595")
	var new_plots := _decode_entity_map(raw["plots"], "plots")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3596")
	if not bool(new_plots["ok"]):
		return new_plots
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3598")
	var new_sits := _decode_entity_map(raw["situations"], "situations")
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3599")
	if not bool(new_sits["ok"]):
		return new_sits

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3602")
	var chk_r := _validate_realm_rows(new_realms["map"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3603")
	if not bool(chk_r["ok"]):
		return chk_r
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3605")
	var chk_s := _validate_settlement_rows(new_setts["map"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3606")
	if not bool(chk_s["ok"]):
		return chk_s
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3608")
	var chk_n := _validate_notable_rows(new_nots["map"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3609")
	if not bool(chk_n["ok"]):
		return chk_n
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3611")
	var chk_p := _validate_plot_rows(new_plots["map"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3612")
	if not bool(chk_p["ok"]):
		return chk_p
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3614")
	var chk_sit := _validate_situation_rows(new_sits["map"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3615")
	if not bool(chk_sit["ok"]):
		return chk_sit

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3618")
	if not (raw["endorsements"] is Dictionary):
		return {"ok": false, "error": "endorsements must be Dictionary"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3620")
	var new_end: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3621")
	for rk_str in (raw["endorsements"] as Dictionary).keys():
		var rk_p := RealmRng.from_hex64(String(rk_str), true)
		if not bool(rk_p["ok"]):
			return {"ok": false, "error": "bad endorsement realm hex64 key"}
		var rmap_v: Variant = (raw["endorsements"] as Dictionary)[rk_str]
		if not (rmap_v is Dictionary):
			return {"ok": false, "error": "endorsement realm entry must be Dictionary"}
		var smap: Dictionary = {}
		for sk_str in (rmap_v as Dictionary).keys():
			var sk_p := RealmRng.from_hex64(String(sk_str), true)
			if not bool(sk_p["ok"]) or int(sk_p["value"]) < 0:
				return {"ok": false, "error": "invalid or negative endorsement slot"}
			var ev_v: Variant = (rmap_v as Dictionary)[sk_str]
			if not (ev_v is Dictionary):
				return {"ok": false, "error": "endorsement row must be Dictionary"}
			var erow: Dictionary = ev_v
			var slot_i := int(sk_p["value"])
			if not (erow.get("slot") is int) or int(erow["slot"]) != slot_i:
				return {"ok": false, "error": "endorsement slot mismatch"}
			if not (erow.get("candidate_id") is int) or not (erow.get("bribe_coin") is int) or int(erow["bribe_coin"]) < 0 or not (erow.get("day") is int):
				return {"ok": false, "error": "invalid endorsement fields"}
			if not _is_finite_number(erow.get("influence_weight", NAN)) or float(erow["influence_weight"]) < 0.0 or float(erow["influence_weight"]) > 10000.0:
				return {"ok": false, "error": "invalid endorsement influence_weight"}
			smap[slot_i] = erow.duplicate(true)
		new_end[int(rk_p["value"])] = smap

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3647")
	if not (raw["events"] is Array) or not (raw["proclamations"] is Array) or not (raw["succession_records"] is Array):
		return {"ok": false, "error": "events/proclamations/succession_records must be Arrays"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3649")
	for arr_name: String in ["events", "proclamations", "succession_records"]:
		for item_v in (raw[arr_name] as Array):
			if not (item_v is Dictionary):
				return {"ok": false, "error": "non-Dictionary element in %s" % arr_name}

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3654")
	var computed_hash := RealmRng.hash_variant(raw)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3655")
	if computed_hash != claimed_hash:
		return {"ok": false, "error": "checksum mismatch: expected %s got %s" % [claimed_hash, computed_hash]}

	# Commit atomically
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3659")
	world_seed = int(raw["world_seed"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3660")
	sim_day = int(raw["sim_day"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3661")
	sim_tick = int(raw["sim_tick"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3662")
	source_label = String(raw.get("source_label", ""))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3663")
	live_chronicle_hash = String(raw.get("live_chronicle_hash", ""))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3664")
	law_harshness = float(kb["law_harshness"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3665")
	election_volatility = float(kb["election_volatility"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3666")
	plot_rate_scale = float(kb["plot_rate_scale"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3667")
	succession_crisis_rate = float(kb["succession_crisis_rate"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3668")
	ambition_stall_days = int(kb["ambition_stall_days"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3669")
	systems_plots = bool(kb["systems_plots"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3670")
	systems_succession_crises = bool(kb["systems_succession_crises"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3671")
	knob_talent_spread = next_tspread
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3672")
	knob_faith_diversity = next_fdiv
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3673")
	knob_quirk_min = next_qmin
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3674")
	knob_quirk_max = next_qmax
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3675")
	knob_memory_cap = next_mcap
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3676")
	knob_name_style = next_nstyle
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3677")
	knob_policy_churn = next_pchurn
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3678")
	knob_independents = next_indep
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3679")
	knob_stagnation_guard = next_stag
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3680")
	knob_border_blend = next_bblend
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3681")
	stagnation_years = next_stag_years
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3682")
	last_political_change_day = next_last_pol_chg
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3683")
	_realm_last_policy_day = next_rlpd
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3684")
	next_event_id = int(ct["next_event_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3685")
	next_plot_id = int(ct["next_plot_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3686")
	next_situation_id = int(ct["next_situation_id"])
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3687")
	next_proclamation_id = int(ct["next_proclamation_id"])

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3689")
	realms = new_realms["map"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3690")
	settlements = new_setts["map"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3691")
	notables = new_nots["map"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3692")
	plots = new_plots["map"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3693")
	situations = new_sits["map"]
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3694")
	endorsements_by_realm = new_end

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3696")
	events.clear()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3697")
	for e_v in (raw["events"] as Array):
		events.append((e_v as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3699")
	proclamations.clear()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3700")
	for p_v in (raw["proclamations"] as Array):
		proclamations.append((p_v as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3702")
	succession_records.clear()
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3703")
	for sr_v in (raw["succession_records"] as Array):
		succession_records.append((sr_v as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd from_save_dict:3706")
	return {"ok": true, "state_hash": state_hash()}


func from_dict(d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return from_save_dict(d)


func load_json(json_text: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if json_text.strip_edges().is_empty():
		return {"ok": false, "error": "empty json"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd load_json:3716")
	var parsed := RealmRng.parse_json_safe(json_text)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd load_json:3717")
	if not bool(parsed["ok"]):
		return {"ok": false, "error": "malformed json: %s" % String(parsed["error"])}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd load_json:3719")
	if not (parsed["value"] is Dictionary):
		return {"ok": false, "error": "malformed json: root must be object"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd load_json:3721")
	return from_save_dict(parsed["value"])


static func _validate_realm_rows(rmap: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for rk: int in rmap.keys():
		var rr: Dictionary = rmap[rk]
		if not (rr.get("id") is int) or int(rr["id"]) != rk:
			return {"ok": false, "error": "realm row id mismatch"}
		if not (rr.get("name") is String) or not (rr.get("alive") is bool) or not (rr.get("interregnum") is bool) or not (rr.get("government") is String):
			return {"ok": false, "error": "invalid realm core fields"}
		for ik: String in ["leader", "heir", "capital", "succession_count"]:
			if not (rr.get(ik) is int):
				return {"ok": false, "error": "invalid realm int field: %s" % ik}
		if int(rr["succession_count"]) < 0:
			return {"ok": false, "error": "negative succession_count in realm"}
		if not (String(rr.get("succession_law", "")) in SUCCESSION_LAWS):
			return {"ok": false, "error": "invalid succession_law in realm row"}
		for fk: String in ["legitimacy", "cohesion"]:
			if not _is_finite_number(rr.get(fk, NAN)) or float(rr[fk]) < 0.0 or float(rr[fk]) > 1.0:
				return {"ok": false, "error": "realm %s out of [0,1]" % fk}
		if not _is_finite_number(rr.get("treasury", NAN)) or float(rr["treasury"]) < 0.0:
			return {"ok": false, "error": "invalid realm treasury"}
		if not (rr.get("settlement_ids") is Array):
			return {"ok": false, "error": "realm settlement_ids must be Array"}
		for sid_v in (rr["settlement_ids"] as Array):
			if not (sid_v is int):
				return {"ok": false, "error": "realm settlement_ids must contain ints"}
		if not (rr.get("active_policies") is Array):
			return {"ok": false, "error": "active_policies must be Array"}
		var seen_pols: Dictionary = {}
		for pol_v in (rr["active_policies"] as Array):
			if not (pol_v is String):
				return {"ok": false, "error": "policy id must be String"}
			var pid := String(pol_v)
			if not POLICY_CATALOG.has(pid):
				return {"ok": false, "error": "unknown policy in realm active_policies"}
			if seen_pols.has(pid):
				return {"ok": false, "error": "duplicate policy in realm active_policies: %s" % pid}
			for prev_pid: String in seen_pols.keys():
				if policies_conflict(pid, prev_pid):
					return {"ok": false, "error": "conflicting policies in realm snapshot: %s vs %s" % [pid, prev_pid]}
			seen_pols[pid] = true
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _validate_realm_rows:3763")
	return {"ok": true}


static func _validate_settlement_rows(smap: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for sk: int in smap.keys():
		var sr: Dictionary = smap[sk]
		if not (sr.get("id") is int) or int(sr["id"]) != sk:
			return {"ok": false, "error": "settlement row id mismatch"}
		if not (sr.get("name") is String):
			return {"ok": false, "error": "settlement name must be String"}
		for ik: String in ["owner", "province", "population", "tier"]:
			if not (sr.get(ik) is int):
				return {"ok": false, "error": "invalid settlement int field: %s" % ik}
		if int(sr["population"]) < 0 or int(sr["tier"]) < 0:
			return {"ok": false, "error": "negative settlement population/tier"}
		for fk: String in ["unrest", "prosperity", "food_security"]:
			if not _is_finite_number(sr.get(fk, NAN)) or float(sr[fk]) < 0.0 or float(sr[fk]) > 1.0:
				return {"ok": false, "error": "settlement %s out of [0,1]" % fk}
		if not _is_finite_number(sr.get("sabotage_unrest_bonus", NAN)):
			return {"ok": false, "error": "invalid sabotage_unrest_bonus"}
		if not (sr.get("base_prices") is Dictionary) or not (sr.get("sabotage_price_bonus") is Dictionary):
			return {"ok": false, "error": "settlement price maps must be Dictionaries"}
		for pv in (sr["base_prices"] as Dictionary).values():
			if not _is_finite_number(pv) or float(pv) <= 0.0:
				return {"ok": false, "error": "invalid settlement base price"}
		for sv in (sr["sabotage_price_bonus"] as Dictionary).values():
			if not _is_finite_number(sv):
				return {"ok": false, "error": "invalid sabotage price bonus"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _validate_settlement_rows:3791")
	return {"ok": true}


static func _validate_notable_rows(nmap: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for nk: int in nmap.keys():
		var nr: Dictionary = nmap[nk]
		if not (nr.get("id") is int) or int(nr["id"]) != nk:
			return {"ok": false, "error": "notable row id mismatch"}
		if not (nr.get("name") is String) or not (nr.get("role") is String) or not (nr.get("alive") is bool):
			return {"ok": false, "error": "invalid notable core fields"}
		if not (nr.get("status") is String) or not (String(nr["status"]) in NOTABLE_STATUSES):
			return {"ok": false, "error": "invalid notable status"}
		for ik: String in ["liege", "residence", "age", "birth_tick", "office", "spouse", "parent_id"]:
			if not (nr.get(ik) is int):
				return {"ok": false, "error": "invalid notable int field: %s" % ik}
		if int(nr["age"]) < 0:
			return {"ok": false, "error": "negative notable age"}
		if not (nr.get("traits") is Array) or (nr["traits"] as Array).size() != 8:
			return {"ok": false, "error": "notable traits must be Array of length 8"}
		for tv in (nr["traits"] as Array):
			if not (tv is int) or int(tv) < -100 or int(tv) > 100:
				return {"ok": false, "error": "notable trait must be int in [-100, 100]"}
		if not (nr.get("attributes") is Array) or (nr["attributes"] as Array).size() != 5:
			return {"ok": false, "error": "notable attributes must be Array of length 5"}
		for av in (nr["attributes"] as Array):
			if not (av is int):
				return {"ok": false, "error": "notable attribute must be int"}
		for fk: String in ["fame", "infamy"]:
			if not _is_finite_number(nr.get(fk, NAN)) or float(nr[fk]) < 0.0 or float(nr[fk]) > 1.0:
				return {"ok": false, "error": "notable %s out of [0,1]" % fk}
		if not _is_finite_number(nr.get("wealth", NAN)) or float(nr["wealth"]) < 0.0:
			return {"ok": false, "error": "invalid notable wealth"}
		if not _is_finite_number(nr.get("policy_approval", NAN)):
			return {"ok": false, "error": "invalid notable policy_approval"}
		for ak: String in ["sibling_ids", "cadet_kin_ids"]:
			if not (nr.get(ak) is Array):
				return {"ok": false, "error": "notable %s must be Array" % ak}
			for id_v in (nr[ak] as Array):
				if not (id_v is int):
					return {"ok": false, "error": "notable %s must contain ints" % ak}
		if not (nr.get("opinion_of") is Dictionary):
			return {"ok": false, "error": "notable opinion_of must be Dictionary"}
		for ov in (nr["opinion_of"] as Dictionary).values():
			if not (ov is int):
				return {"ok": false, "error": "notable opinion_of values must be int"}
		if nr.has("faith_id") and not (nr["faith_id"] is String):
			return {"ok": false, "error": "notable faith_id must be String"}
		if nr.has("quirks"):
			if not (nr["quirks"] is Array):
				return {"ok": false, "error": "notable quirks must be Array"}
			for qv in (nr["quirks"] as Array):
				if not (qv is String):
					return {"ok": false, "error": "notable quirks must contain Strings"}
		if nr.has("memories"):
			if not (nr["memories"] is Array):
				return {"ok": false, "error": "notable memories must be Array"}
			for mv in (nr["memories"] as Array):
				if not (mv is Dictionary):
					return {"ok": false, "error": "notable memories must contain Dictionaries"}
		if not (nr.get("ambitions") is Array):
			return {"ok": false, "error": "notable ambitions must be Array"}
		for amb_v in (nr["ambitions"] as Array):
			if not (amb_v is Dictionary):
				return {"ok": false, "error": "notable ambition entry must be Dictionary"}
			var amb: Dictionary = amb_v
			if not (amb.get("id") is String) or not AMBITION_CATALOG.has(String(amb["id"])):
				return {"ok": false, "error": "unknown ambition id in notable row"}
			if not (amb.get("state") is String) or not (String(amb["state"]) in AMBITION_STATES):
				return {"ok": false, "error": "invalid ambition state in notable row"}
			for aik: String in ["target_id", "blocker_id", "stalled_days", "situation_id", "started_day", "resolved_day"]:
				if not (amb.get(aik) is int):
					return {"ok": false, "error": "invalid ambition int field: %s" % aik}
			if int(amb["stalled_days"]) < 0:
				return {"ok": false, "error": "negative ambition stalled_days"}
			for afk: String in ["progress", "frustration"]:
				if not _is_finite_number(amb.get(afk, NAN)) or float(amb[afk]) < 0.0 or float(amb[afk]) > 1.0:
					return {"ok": false, "error": "ambition %s out of [0,1]" % afk}
			if not _is_finite_number(amb.get("trait_fit", NAN)) or not _is_finite_number(amb.get("backing_bonus", NAN)):
				return {"ok": false, "error": "non-finite ambition float field"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _validate_notable_rows:3870")
	return {"ok": true}


static func _validate_plot_rows(pmap: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for pk: int in pmap.keys():
		var pr: Dictionary = pmap[pk]
		if not (pr.get("id") is int) or int(pr["id"]) != pk:
			return {"ok": false, "error": "plot row id mismatch"}
		if not (pr.get("kind") is String) or not PLOT_CATALOG.has(String(pr["kind"])):
			return {"ok": false, "error": "unknown plot kind in snapshot"}
		if not (pr.get("label") is String) or not (pr.get("target_warned") is bool):
			return {"ok": false, "error": "invalid plot core fields"}
		if not (pr.get("state") is String) or not (String(pr["state"]) in PLOT_STATES):
			return {"ok": false, "error": "invalid plot state in snapshot"}
		for ik: String in ["realm_id", "settlement_id", "leader_id", "target_id", "exposed_by_slot", "situation_id", "created_day", "resolved_day"]:
			if not (pr.get(ik) is int):
				return {"ok": false, "error": "invalid plot int field: %s" % ik}
		if int(pr["exposed_by_slot"]) < -1:
			return {"ok": false, "error": "invalid plot exposed_by_slot"}
		for fk: String in ["progress", "secrecy"]:
			if not _is_finite_number(pr.get(fk, NAN)) or float(pr[fk]) < 0.0 or float(pr[fk]) > 1.0:
				return {"ok": false, "error": "plot %s out of [0,1]" % fk}
		for ak: String in ["conspirators", "arrested_ids", "wanted_ids"]:
			if not (pr.get(ak) is Array):
				return {"ok": false, "error": "plot %s must be Array" % ak}
			for id_v in (pr[ak] as Array):
				if not (id_v is int):
					return {"ok": false, "error": "plot %s must contain ints" % ak}
		for sak: String in ["warned_slots", "blackmailed_slots", "joined_slots"]:
			if not (pr.get(sak) is Array):
				return {"ok": false, "error": "plot %s must be Array" % sak}
			for sv in (pr[sak] as Array):
				if not (sv is int) or int(sv) < 0:
					return {"ok": false, "error": "plot %s must contain non-negative slot ints" % sak}
		if not (pr.get("leak_events") is Array):
			return {"ok": false, "error": "plot leak_events must be Array"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _validate_plot_rows:3906")
	return {"ok": true}


static func _validate_situation_rows(sitmap: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for sitk: int in sitmap.keys():
		var sr: Dictionary = sitmap[sitk]
		if not (sr.get("id") is int) or int(sr["id"]) != sitk:
			return {"ok": false, "error": "situation row id mismatch"}
		if not (sr.get("kind_token") is String) or not (sr.get("state") is String) or not (String(sr["state"]) in SITUATION_STATES):
			return {"ok": false, "error": "invalid situation state/token"}
		for ik: String in ["kind", "place", "opened_day", "closed_day", "close_event_id"]:
			if not (sr.get(ik) is int):
				return {"ok": false, "error": "invalid situation int field: %s" % ik}
		if not _is_finite_number(sr.get("stakes", NAN)) or float(sr["stakes"]) < 0.0 or float(sr["stakes"]) > 1.0:
			return {"ok": false, "error": "situation stakes out of [0,1]"}
		if not (sr.get("wanting") is Array) or not (sr.get("subjects") is Array) or not (sr.get("meta") is Dictionary):
			return {"ok": false, "error": "invalid situation container fields"}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _validate_situation_rows:3923")
	return {"ok": true}


static func _decode_entity_map(raw_v: Variant, label: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (raw_v is Dictionary):
		return {"ok": false, "error": "%s must be Dictionary" % label}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _decode_entity_map:3929")
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _decode_entity_map:3930")
	var d: Dictionary = raw_v
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _decode_entity_map:3931")
	for k_v in d.keys():
		var kp := RealmRng.from_hex64(String(k_v), true)
		if not bool(kp["ok"]):
			return {"ok": false, "error": "invalid hex64 key in %s: %s" % [label, String(k_v)]}
		var row_v: Variant = d[k_v]
		if not (row_v is Dictionary):
			return {"ok": false, "error": "non-Dictionary row in %s" % label}
		out[int(kp["value"])] = (row_v as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "notables_v2_sim.gd _decode_entity_map:3939")
	return {"ok": true, "map": out}
