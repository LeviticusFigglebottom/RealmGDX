class_name PlagueMedicineSim
extends RefCounted
## Pure Fixed-Point Integer Plague Epidemics, Quarantine Lazarettos, Barber-Surgeons,
## Herbal Antidotes & Civic Sanitation Engine natively inside `game/people/medicine/`
## for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live Chronicle + `CaravanRouteSim` + `MaritimeShippingSim` Trade-Graph Epidemics:
##       * Fixed-point integer `SIR` compartment model (`Susceptible`, `Infected`, `Recovered`, `Dead`)
##         across connected overland caravan towns & coastal sea-ports!
##       * Strict population conservation invariant (`S + I + R + D == initial_pop`) verified EVERY day
##         with 0 drift across all towns!
##       * Models 4 distinct medieval maladies: `red_flux`, `marsh_ague`, `sweating_sickness`,
##         `crimson_plague`.
##   - Live `WeatherClimateSim` Vector Scaling:
##       * Warm damp summers accelerate `marsh_ague` (+65%) & `sweating_sickness` (+55%) transmission,
##         while winter frost suppresses mosquito/flea vectors (-65%..-75%)!
##   - City Sanitation Conduits & Quarantine Cordon Sanitaire:
##       * Civic water conduit & sewer upgrades (`sanitation_bp`, 0..10000 bp) slash base `R0`
##         transmission by up to `-55%` (`-5500 bp`)!
##       * Port/Gate Quarantine Cordon blocks incoming/outgoing caravan & maritime contagion (`0`
##         spillover into quarantined town!) at a measurable daily trade tariff cost (`cp`) and raises
##         Yellow Quarantine Flag proclamations via `NoticeFeed` (`event.Plague` / `event.PolicyEnacted`)
##         plus all-clear bells (`event.PlagueEnded`) when extinguished!
##   - Authentic Herbal Compounding (`HerbalismSim` + `FullNeedsDiseaseSim` + `$i64` `ItemLedger`)
##     vs Quack Charlatan Fraud (`TrialSim` + `NoticeFeed`):
##       * Genuine herbal Theriac compounded from regional botanicals (`silverleaf`, `feverfew`,
##         `wormwood`, `marsh_mallow`) mints a promoted `$i64` Masterwork Theriac Antidote in
##         `ItemLedger`, cures active illness in `FullNeedsDiseaseSim`, cuts case fatality by `-60%`,
##         and accelerates recovery by `+65%`!
##       * Peddling fake **Quack Nostrums** yields `0` clinical benefit (`0` cure in `FullNeedsDiseaseSim`)
##         and triggers **Guild Apothecary Fraud Arrest** (`charlatan_exposed` -> live `TrialSim` pillory
##         & fine + `NoticeFeed` warning + surgeon license revocation)!
##   - Live C++ `MatterSim` Juniper/Sulfur Fumigation Braziers (`>= 450.0°C` / `>= 4500 dc`):
##       * Burning juniper & sulfur in lazaretto braziers verifies real thermal disinfection heat in C++
##         `MatterSim`, purging contaminated bedding (`-7000 bp` ward contamination) & cutting reinfection!
##   - Licensed Guild Barber-Surgeon Triage (`$i64` Guild Surgeon License in `ItemLedger`):
##       * Strictly rejects unlicensed surgery (`unlicensed_surgeon_rejected`)!
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation (`PlayerSlots` keyed, ZERO bleed!).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`
##     (`KNOB -> PSLT -> LDGR -> ECON -> END_`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`,
## ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-plague-medicine/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Fixed-point epidemiological, sanitation, quarantine, fumigation & clinical constants
const SANITATION_MAX_R0_REDUCTION_BP := 5500   # -55.00% base transmission R0 at max civic sanitation!
const SANITATION_TIER_STEP_BP := 2500          # +25.00% sanitation per civic conduit/sewer tier (4 tiers -> 100%)
const SANITATION_UPGRADE_COST_CP := 95         # Copper pence cost per civic conduit/sewer upgrade tier
const QUARANTINE_ENACT_FEE_CP := 40            # Proclamation & cordon barrier setup fee
const QUARANTINE_DAILY_TARIFF_CP := 25         # Measurable daily trade tariff cost while cordon is closed
const THERIAC_CFR_REDUCTION_BP := 6000         # -60.00% case fatality rate from genuine herbal Theriac!
const THERIAC_RECOVERY_BOOST_BP := 6500        # +65.00% faster recovery from genuine herbal Theriac!
const THERIAC_COMPOUND_FEE_CP := 35            # Copper pence alembic fuel & phial compounding cost
const THERIAC_BATCH_DOSES := 30                # Town lazaretto doses supplied per Masterwork Theriac batch
const SURGEON_LICENSE_FEE_CP := 80             # Guild Barber-Surgeon charter & seal fee
const SURGEON_TRIAGE_CFR_CUT_BP := 3500        # -35.00% additional CFR cut under licensed surgical triage
const SURGEON_TRIAGE_REC_BOOST_BP := 2500      # +25.00% faster recovery under licensed surgical triage
const FUMIGATION_MIN_TEMP_DC := 4500           # >= 450.0°C live C++ MatterSim juniper/sulfur disinfection heat!
const FUMIGATION_CONTAM_PURGE_BP := 7000       # -70.00% lazaretto bedding contamination purged on fumigation
const FUMIGATION_CFR_CUT_BP := 2000            # -20.00% secondary sepsis CFR cut while wards are fumigated
const FUMIGATION_DURATION_DAYS := 7            # Disinfected ward protection window
const FUMIGATION_FUEL_FEE_CP := 20             # Juniper & sulfur brazier charge fee
const CHARLATAN_QUACK_PRICE_CP := 18           # Illicit fee pocketed per fake nostrum before arrest
const CHARLATAN_FINE_CP := 120                 # Guild Apothecary fraud & pillory fine levied via TrialSim
const QUARANTINE_BREACH_FINE_CP := 90          # Cordon-breaking magistrate fine levied via TrialSim

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const MEDICINE_COMMANDS := [
	[&"medicine_upgrade_sanitation", CommandOps.Route.SIM, ["town_id", "tier_delta"]],
	[&"medicine_set_quarantine",     CommandOps.Route.SIM, ["town_id", "active"]],
	[&"medicine_compound_theriac",   CommandOps.Route.SIM, ["town_id", "malady_id", "use_genuine_herbs"]],
	[&"medicine_fumigate_lazaretto", CommandOps.Route.SIM, ["town_id", "juniper_units", "sulfur_units"]],
	[&"medicine_surgeon_triage",     CommandOps.Route.SIM, ["town_id", "patient_count"]],
]

## 4 Canonical Medieval Maladies (pure fixed-point epidemiological parameters)
const MALADY_ORDER: Array[String] = [
	"red_flux",
	"marsh_ague",
	"sweating_sickness",
	"crimson_plague",
]

const MALADY_SPECS := {
	"red_flux": {
		"id": "red_flux",
		"name": "Red Flux",
		"vector_borne": false,
		"waterborne": true,
		"base_beta_bp": 3400,
		"base_gamma_bp": 1400,
		"base_cfr_bp": 1500,
		"summer_vector_boost_bp": 1000,
		"winter_frost_suppress_bp": 1000,
		"maritime_boost_bp": 1200,
		"preferred_herbs": ["marsh_mallow", "wormwood"],
		"needs_disease_id": "swamp_ague",
		"needs_remedy_id": "willow_bark_tonic",
	},
	"marsh_ague": {
		"id": "marsh_ague",
		"name": "Marsh Ague",
		"vector_borne": true,
		"waterborne": false,
		"base_beta_bp": 2900,
		"base_gamma_bp": 1300,
		"base_cfr_bp": 1200,
		"summer_vector_boost_bp": 6500,    # +65% in warm damp summer!
		"winter_frost_suppress_bp": 7500,  # -75% in winter frost!
		"maritime_boost_bp": 1500,
		"preferred_herbs": ["feverfew", "wormwood"],
		"needs_disease_id": "swamp_ague",
		"needs_remedy_id": "willow_bark_tonic",
	},
	"sweating_sickness": {
		"id": "sweating_sickness",
		"name": "Sweating Sickness",
		"vector_borne": true,
		"waterborne": false,
		"base_beta_bp": 4100,
		"base_gamma_bp": 1800,
		"base_cfr_bp": 2100,
		"summer_vector_boost_bp": 5500,    # +55% in warm damp summer!
		"winter_frost_suppress_bp": 6500,  # -65% in winter frost!
		"maritime_boost_bp": 1800,
		"preferred_herbs": ["feverfew", "silverleaf"],
		"needs_disease_id": "chill_fever",
		"needs_remedy_id": "hearth_broth_tincture",
	},
	"crimson_plague": {
		"id": "crimson_plague",
		"name": "Crimson Plague",
		"vector_borne": true,
		"waterborne": false,
		"base_beta_bp": 4500,
		"base_gamma_bp": 1150,
		"base_cfr_bp": 3400,               # ~34% untreated CFR -> ~28% city mortality vs <8% treated!
		"summer_vector_boost_bp": 4500,
		"winter_frost_suppress_bp": 5500,
		"maritime_boost_bp": 3500,         # Sea-port ships spread plague rats/fleas aggressively!
		"preferred_herbs": ["silverleaf", "feverfew", "wormwood", "marsh_mallow"],
		"needs_disease_id": "camp_pox",
		"needs_remedy_id": "silverleaf_draught",
	},
}

## Canonical Apothecary Botanicals mapped directly to live `HerbalismSim` species!
const APOTHECARY_HERBS: Array[String] = [
	"silverleaf",
	"feverfew",
	"wormwood",
	"marsh_mallow",
]

const BOTANY_TO_APOTHECARY := {
	"frostleaf": "silverleaf",
	"evergreen_yarrow": "silverleaf",
	"feverfew": "feverfew",
	"marsh_nightshade": "wormwood",
	"bog_willow_bark": "wormwood",
	"sunbloom": "marsh_mallow",
	"amber_aloe": "marsh_mallow",
	"luminous_mycelia": "silverleaf",
	"crimson_bloodcap": "wormwood",
	"myrrh_resin": "marsh_mallow",
	"pale_lichen": "silverleaf",
	"ash_embermoss": "feverfew",
}

# ---- Authoritative Fixed-Point Integer Simulation State ----
var world_seed: int = 1
var current_tick: int = 1440
var current_day: int = 1
var current_year: int = 104

var weather_season: String = "Spring"
var weather_state: String = "clear"
var weather_temp_dc: int = 150          # deci-°C (150 = 15.0°C)
var weather_humidity_bps: int = 5500    # 0..10000 bps
var weather_precip_bps: int = 0         # 0..10000 bps

var next_theriac_seq: int = 1
var next_license_seq: int = 1
var next_fraud_seq: int = 1
var next_event_seq: int = 1

# Exact zero-drift copper accounting ledgers
var initial_total_coin_cp: int = 0
var sanitation_sink_cp: int = 0
var quarantine_tariff_sink_cp: int = 0
var reagent_fee_sink_cp: int = 0
var license_fee_sink_cp: int = 0
var guild_fine_treasury_cp: int = 0
var quack_illicit_minted_cp: int = 0

var network_meta: Dictionary = {
	"chronicle_bound": false,
	"caravan_bound": false,
	"maritime_bound": false,
	"chronicle_state_hash": "",
	"town_count": 0,
	"link_count": 0,
}

var towns: Dictionary = {}              # int town_id -> Dictionary
var trade_links: Dictionary = {}        # String link_key -> Dictionary
var adjacency: Dictionary = {}          # int town_id -> Array[String link_key]
var slots: Dictionary = {}              # int player_slot -> Dictionary
var theriac_registry: Dictionary = {}   # int theriac_id ($i64) -> Dictionary
var license_registry: Dictionary = {}   # int license_id ($i64) -> Dictionary

var spillover_log: Array[Dictionary] = []
var charlatan_log: Array[Dictionary] = []
var fumigation_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 1, p_tick: int = 1440, p_year: int = 104) -> void:
	var zzt := Time.get_ticks_usec()
	world_seed = p_world_seed
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _init:230")
	current_tick = maxi(0, p_tick)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _init:231")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _init:232")
	current_year = maxi(1, p_year)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _init:233")
	ensure_commands_registered()


static func ensure_commands_registered() -> void:
	var zzt := Time.get_ticks_usec()
	for row: Array in MEDICINE_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


static func is_valid_slot(slot: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	return (slot is int) and not (slot is bool) and int(slot) >= 0 and int(slot) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _sorted_int_keys:247")
	for k in d.keys():
		out.append(int(k))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _sorted_int_keys:249")
	out.sort()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _sorted_int_keys:250")
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _sorted_str_keys:255")
	for k in d.keys():
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _sorted_str_keys:257")
	out.sort()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _sorted_str_keys:258")
	return out


static func link_key_for(a: int, b: int, link_kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "%d:%d:%s" % [mini(a, b), maxi(a, b), link_kind]


static func _isqrt(n: int) -> int:
	var zzt := Time.get_ticks_usec()
	if n <= 0:
		return 0
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _isqrt:268")
	var x := n
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _isqrt:269")
	var y := (x + 1) / 2
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _isqrt:270")
	while y < x:
		x = y
		y = (x + n / x) / 2
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _isqrt:273")
	return x


func attach_notice_feed(feed: NoticeFeed) -> void:
	var zzt := Time.get_ticks_usec()
	notice_feed = feed
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd attach_notice_feed:278")
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ---- Deterministic `$i64` ID Allocators (strictly > 2^53 to exercise lossless $i64 JSON!) ----

func _alloc_theriac_id(player_slot: int, town_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var seq := next_theriac_seq
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _alloc_theriac_id:288")
	next_theriac_seq += 1
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _alloc_theriac_id:289")
	var mix := RealmRng.draw_u64(world_seed, town_id ^ (player_slot * 65537), RealmRng.STREAM_PLR_DISEASE, seq, current_tick)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _alloc_theriac_id:290")
	return (1 << 59) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_license_id(player_slot: int, town_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var seq := next_license_seq
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _alloc_license_id:295")
	next_license_seq += 1
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _alloc_license_id:296")
	var mix := RealmRng.draw_u64(world_seed, town_id ^ (player_slot * 131071), RealmRng.STREAM_POL_ADMIN, seq, current_tick)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _alloc_license_id:297")
	return (1 << 58) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_fraud_id(player_slot: int, town_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var seq := next_fraud_seq
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _alloc_fraud_id:302")
	next_fraud_seq += 1
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _alloc_fraud_id:303")
	var mix := RealmRng.draw_u64(world_seed, town_id ^ (player_slot * 104729), RealmRng.STREAM_POL_JUSTICE, seq, current_tick)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _alloc_fraud_id:304")
	return (1 << 57) | (mix & 0x01FFFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle (2+ Players Strictly Isolated)

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 1200,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	if slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false)):
		return {"ok": false, "error": "slot_already_active"}

	var clean := display_name.strip_edges()
	if clean == "":
		clean = "Physician_%d" % player_slot
	var herb_pantry := {}
	for h: String in APOTHECARY_HERBS:
		herb_pantry[h] = 0

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean,
		"culture_id": culture_id.strip_edges().to_lower(),
		"coin_cp": start_coin_cp,
		"initial_coin_cp": start_coin_cp,
		"governed_town_ids": [],
		"herb_pantry": herb_pantry,
		"surgeon_licensed": false,
		"surgeon_license_id": 0,
		"surgeon_license_item_id": 0,
		"charlatan_exposed": false,
		"fraud_arrest_count": 0,
		"quarantine_breach_count": 0,
		"fines_paid_cp": 0,
		"tariffs_paid_cp": 0,
		"sanitation_spent_cp": 0,
		"genuine_theriac_batches": 0,
		"quack_nostrum_sales": 0,
		"fumigations_completed": 0,
		"triage_sessions": 0,
		"minted_theriac_ids": [],
		"minted_ledger_item_ids": [],
		"command_seq": 0,
	}
	initial_total_coin_cp += start_coin_cp
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot}


func is_slot_active(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return is_valid_slot(player_slot) and slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(player_slot):
		return {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd get_slot_state:370")
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_town(town_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not towns.has(town_id):
		return {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd get_town:376")
	return (towns[town_id] as Dictionary).duplicate(true)


func list_town_ids() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	return _sorted_int_keys(towns)


func assign_town_slot(town_id: int, player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not towns.has(town_id):
		return {"ok": false, "error": "unknown_town"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd assign_town_slot:386")
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd assign_town_slot:388")
	var t: Dictionary = towns[town_id]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd assign_town_slot:389")
	var prev_owner := int(t["owner_slot"])
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd assign_town_slot:390")
	if prev_owner >= 0 and slots.has(prev_owner):
		var old_list: Array = (slots[prev_owner] as Dictionary)["governed_town_ids"]
		old_list.erase(town_id)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd assign_town_slot:393")
	t["owner_slot"] = player_slot
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd assign_town_slot:394")
	var g_list: Array = (slots[player_slot] as Dictionary)["governed_town_ids"]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd assign_town_slot:395")
	if not (town_id in g_list):
		g_list.append(town_id)
		g_list.sort()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd assign_town_slot:398")
	return {"ok": true, "town_id": town_id, "owner_slot": player_slot}


# ===================================================================== CommandBus / CommandOps Entry Point

func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null,
	herbal_sim: HerbalismSim = null,
	disease_sim: FullNeedsDiseaseSim = null,
	trial_sim: TrialSim = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"medicine_upgrade_sanitation":
			return upgrade_sanitation(
				player_slot,
				int(args["town_id"]),
				int(args["tier_delta"]),
				ledger
			)
		&"medicine_set_quarantine":
			return set_quarantine_cordon(
				player_slot,
				int(args["town_id"]),
				bool(args["active"]),
				ledger
			)
		&"medicine_compound_theriac":
			return compound_theriac(
				player_slot,
				int(args["town_id"]),
				String(args["malady_id"]),
				bool(args["use_genuine_herbs"]),
				ledger,
				herbal_sim,
				disease_sim,
				trial_sim,
				int(args.get("target_slot", player_slot))
			)
		&"medicine_fumigate_lazaretto":
			return fumigate_lazaretto(
				player_slot,
				int(args["town_id"]),
				int(args["juniper_units"]),
				int(args["sulfur_units"]),
				bool(args.get("brazier_lit", true)),
				ledger
			)
		&"medicine_surgeon_triage":
			return surgeon_triage(
				player_slot,
				int(args["town_id"]),
				int(args["patient_count"]),
				disease_sim,
				int(args.get("target_slot", player_slot))
			)
		_:
			return {"ok": false, "error": "unknown_medicine_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle + Caravan + Maritime Trade Graph

## Anchors towns and overland caravan / maritime sea-port contagion corridors from live
## C++ `Chronicle`, `CaravanRouteSim`, and `MaritimeShippingSim` instances!
@warning_ignore("integer_division")
func bind_trade_network(
	chronicle: Object,
	caravan_sim: CaravanRouteSim = null,
	maritime_sim: MaritimeShippingSim = null
) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "chronicle_unavailable"}
	var raw_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_v is Array) or (raw_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	towns.clear()
	trade_links.clear()
	adjacency.clear()

	if chronicle.has_method(&"get_year"):
		current_year = maxi(current_year, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	var raw_setls: Array[Dictionary] = []
	for sv: Variant in (raw_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			raw_setls.append(sv as Dictionary)
	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var maritime_port_ids := {}
	if maritime_sim != null:
		for pid: int in _sorted_int_keys(maritime_sim.ports):
			maritime_port_ids[pid] = true

	for idx in raw_setls.size():
		var sd: Dictionary = raw_setls[idx]
		var tid := int(sd["id"])
		var tname := String(sd.get("name", "Town_%d" % tid)).strip_edges()
		if tname == "":
			tname = "Town_%d" % tid
		var pop := maxi(360, int(sd.get("population", 420)))
		var xm := int(sd.get("x", idx * 8000)) / 16
		var zm := int(sd.get("z", idx * 4800)) / 16
		var tier := clampi(int(sd.get("tier", 1)), 0, 4)
		var is_port := maritime_port_ids.has(tid) or (idx % 2 == 0)
		var base_san := 1200 + tier * 350

		towns[tid] = {
			"town_id": tid,
			"name": tname,
			"tier": tier,
			"is_seaport": is_port,
			"x_m": xm,
			"z_m": zm,
			"owner_slot": -1,
			"initial_pop": pop,
			"susceptible": pop,
			"infected": 0,
			"recovered": 0,
			"dead": 0,
			"inf_rem_bp": 0,
			"exit_rem_bp": 0,
			"death_rem_bp": 0,
			"sanitation_bp": base_san,
			"sanitation_tier": 0,
			"quarantine_active": false,
			"quarantine_days": 0,
			"quarantine_tariff_paid_cp": 0,
			"blocked_spillover_count": 0,
			"imported_cases_total": 0,
			"ward_contamination_bp": 1500,
			"fumigated_days_left": 0,
			"last_fumigation_temp_dc": 180,
			"theriac_doses": 0,
			"quack_doses_sold": 0,
			"surgeon_triage_days_left": 0,
			"active_malady": "",
			"outbreak_active": false,
			"outbreak_all_clear": false,
			"peak_infected": 0,
			"outbreak_days": 0,
			"sir_history": [],
		}
		adjacency[tid] = []

	var caravan_edges_added := 0
	if caravan_sim != null and not caravan_sim.road_edges.is_empty():
		for ek: String in _sorted_str_keys(caravan_sim.road_edges):
			var e: Dictionary = caravan_sim.road_edges[ek]
			var a := int(e["from_id"])
			var b := int(e["to_id"])
			if towns.has(a) and towns.has(b) and a != b:
				_add_trade_link(a, b, "caravan_road", int(e.get("distance_m", 600)), 7200)
				caravan_edges_added += 1
	else:
		# Read roads directly from Chronicle site descriptors + nearest-neighbor backbone
		var tids := _sorted_int_keys(towns)
		for tid: int in tids:
			if chronicle.has_method(&"get_site_descriptor"):
				var desc_v: Variant = chronicle.call(&"get_site_descriptor", tid)
				if desc_v is Dictionary and (desc_v as Dictionary).get("roads") is Array:
					for rv: Variant in ((desc_v as Dictionary)["roads"] as Array):
						if rv is Dictionary:
							var nb := int((rv as Dictionary).get("to", 0))
							if towns.has(nb) and nb != tid:
								_add_trade_link(tid, nb, "caravan_road", _town_dist_m(tid, nb), 7200)
								caravan_edges_added += 1
		for i in range(tids.size() - 1):
			_add_trade_link(tids[i], tids[i + 1], "caravan_road", _town_dist_m(tids[i], tids[i + 1]), 7200)
			caravan_edges_added += 1

	var maritime_lanes_added := 0
	if maritime_sim != null and not maritime_sim.sea_lanes.is_empty():
		for lk: String in _sorted_str_keys(maritime_sim.sea_lanes):
			var lane: Dictionary = maritime_sim.sea_lanes[lk]
			var a := int(lane["from_id"])
			var b := int(lane["to_id"])
			if towns.has(a) and towns.has(b) and a != b:
				(towns[a] as Dictionary)["is_seaport"] = true
				(towns[b] as Dictionary)["is_seaport"] = true
				_add_trade_link(a, b, "maritime_lane", int(lane.get("distance_m", 800)), 8800)
				maritime_lanes_added += 1
	else:
		var port_ids: Array[int] = []
		for tid: int in _sorted_int_keys(towns):
			if bool((towns[tid] as Dictionary)["is_seaport"]):
				port_ids.append(tid)
		for i in range(port_ids.size() - 1):
			_add_trade_link(port_ids[i], port_ids[i + 1], "maritime_lane", _town_dist_m(port_ids[i], port_ids[i + 1]), 8800)
			maritime_lanes_added += 1

	network_meta = {
		"chronicle_bound": true,
		"caravan_bound": caravan_sim != null and caravan_edges_added > 0,
		"maritime_bound": maritime_sim != null and maritime_lanes_added > 0,
		"chronicle_state_hash": c_hash,
		"town_count": towns.size(),
		"link_count": trade_links.size(),
		"caravan_links": caravan_edges_added,
		"maritime_links": maritime_lanes_added,
	}
	return {
		"ok": true,
		"town_count": towns.size(),
		"link_count": trade_links.size(),
		"caravan_links": caravan_edges_added,
		"maritime_links": maritime_lanes_added,
		"town_ids": _sorted_int_keys(towns),
	}


func _town_dist_m(a: int, b: int) -> int:
	var zzt := Time.get_ticks_usec()
	var ta: Dictionary = towns[a]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _town_dist_m:623")
	var tb: Dictionary = towns[b]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _town_dist_m:624")
	var dx := int(ta["x_m"]) - int(tb["x_m"])
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _town_dist_m:625")
	var dz := int(ta["z_m"]) - int(tb["z_m"])
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _town_dist_m:626")
	return maxi(240, _isqrt(dx * dx + dz * dz))


func _add_trade_link(a: int, b: int, link_kind: String, distance_m: int, traffic_bp: int) -> String:
	var zzt := Time.get_ticks_usec()
	var lo := mini(a, b)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _add_trade_link:631")
	var hi := maxi(a, b)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _add_trade_link:632")
	var lk := link_key_for(lo, hi, link_kind)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _add_trade_link:633")
	if trade_links.has(lk):
		return lk
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _add_trade_link:635")
	trade_links[lk] = {
		"link_key": lk,
		"from_id": lo,
		"to_id": hi,
		"link_kind": link_kind,
		"distance_m": maxi(200, distance_m),
		"traffic_weight_bp": clampi(traffic_bp, 2000, BPS_MAX),
		"spillover_events": 0,
		"blocked_events": 0,
	}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _add_trade_link:645")
	(adjacency[lo] as Array).append(lk)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _add_trade_link:646")
	(adjacency[hi] as Array).append(lk)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _add_trade_link:647")
	(adjacency[lo] as Array).sort()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _add_trade_link:648")
	(adjacency[hi] as Array).sort()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _add_trade_link:649")
	return lk


# ===================================================================== 2. WeatherClimateSim Vector Scaling

## Syncs live season, ambient temperature (deci-°C), humidity & weather from `WeatherClimateSim`.
func sync_weather(weather_sim: WeatherClimateSim) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if weather_sim == null:
		return {"ok": false, "error": "null_weather_sim"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd sync_weather:658")
	var snap := weather_sim.get_snapshot()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd sync_weather:659")
	weather_season = String(snap.get("season", "Spring"))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd sync_weather:660")
	weather_state = String(snap.get("weather_state", "clear")).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd sync_weather:661")
	weather_temp_dc = int(snap.get("ambient_temp_dc", 150))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd sync_weather:662")
	weather_humidity_bps = int(snap.get("humidity_bps", 5500))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd sync_weather:663")
	weather_precip_bps = int(snap.get("precipitation_bps", 0))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd sync_weather:664")
	return {
		"ok": true,
		"season": weather_season,
		"weather_state": weather_state,
		"ambient_temp_dc": weather_temp_dc,
		"humidity_bps": weather_humidity_bps,
		"marsh_ague_mult_bp": compute_weather_vector_mult_bp("marsh_ague"),
		"sweating_sickness_mult_bp": compute_weather_vector_mult_bp("sweating_sickness"),
		"crimson_plague_mult_bp": compute_weather_vector_mult_bp("crimson_plague"),
	}


## Pure fixed-point vector scaling multiplier (10000 = 1.00x).
## Warm damp summers accelerate mosquito/flea vector maladies; winter frost sharply suppresses them!
func compute_weather_vector_mult_bp(malady_id: String) -> int:
	var zzt := Time.get_ticks_usec()
	if not MALADY_SPECS.has(malady_id):
		return BPS_MAX
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_weather_vector_mult_bp:681")
	var mdef: Dictionary = MALADY_SPECS[malady_id]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_weather_vector_mult_bp:682")
	if not bool(mdef["vector_borne"]):
		# Waterborne red_flux slightly worse in wet/warm weather, modest change in frost
		if weather_precip_bps >= 5000 and weather_temp_dc >= 160:
			return BPS_MAX + int(mdef["summer_vector_boost_bp"])
		if weather_season == "Winter" or weather_temp_dc <= 30:
			return BPS_MAX - int(mdef["winter_frost_suppress_bp"])
		return BPS_MAX

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_weather_vector_mult_bp:690")
	var is_winter_frost := (weather_season == "Winter") or (weather_temp_dc <= 30) or (weather_state in ["snow", "blizzard"])
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_weather_vector_mult_bp:691")
	if is_winter_frost:
		return maxi(1500, BPS_MAX - int(mdef["winter_frost_suppress_bp"]))

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_weather_vector_mult_bp:694")
	var is_warm_damp_summer := (weather_season == "Summer") or (weather_temp_dc >= 220 and (weather_humidity_bps >= 5800 or weather_precip_bps >= 3000))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_weather_vector_mult_bp:695")
	if is_warm_damp_summer:
		return BPS_MAX + int(mdef["summer_vector_boost_bp"])

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_weather_vector_mult_bp:698")
	return BPS_MAX


## Computes effective transmission `eff_beta_bp`, recovery `eff_gamma_bp`, fatality `eff_cfr_bp` and `r_eff_bp` (10000 = R_eff 1.00).
@warning_ignore("integer_division")
func compute_town_epidemic_rates(town_id: int, override_malady_id: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not towns.has(town_id):
		return {"ok": false, "error": "unknown_town"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:706")
	var t: Dictionary = towns[town_id]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:707")
	var mid := override_malady_id if override_malady_id != "" else String(t["active_malady"])
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:708")
	if mid == "" or not MALADY_SPECS.has(mid):
		mid = "crimson_plague"
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:710")
	var mdef: Dictionary = MALADY_SPECS[mid]

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:712")
	var san_bp := clampi(int(t["sanitation_bp"]), 0, BPS_MAX)
	# At max sanitation (10000 bp), slashes base R0 transmission by -55% (-5500 bp)!
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:714")
	var san_mult_bp := BPS_MAX - (san_bp * SANITATION_MAX_R0_REDUCTION_BP) / BPS_MAX
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:715")
	var weather_mult_bp := compute_weather_vector_mult_bp(mid)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:717")
	var contam_bp := clampi(int(t["ward_contamination_bp"]), 0, BPS_MAX)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:718")
	var contam_boost_bp := 0
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:719")
	if int(t["fumigated_days_left"]) <= 0 and contam_bp > 2000:
		contam_boost_bp = ((contam_bp - 2000) * 2500) / 8000

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:722")
	var eff_beta_bp := (int(mdef["base_beta_bp"]) * san_mult_bp) / BPS_MAX
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:723")
	eff_beta_bp = (eff_beta_bp * weather_mult_bp) / BPS_MAX
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:724")
	eff_beta_bp = (eff_beta_bp * (BPS_MAX + contam_boost_bp)) / BPS_MAX

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:726")
	var eff_gamma_bp := int(mdef["base_gamma_bp"])
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:727")
	var eff_cfr_bp := int(mdef["base_cfr_bp"])

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:729")
	var has_theriac := int(t["theriac_doses"]) > 0
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:730")
	var has_triage := int(t["surgeon_triage_days_left"]) > 0
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:731")
	var has_fumigation := int(t["fumigated_days_left"]) > 0

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:733")
	if has_theriac:
		eff_cfr_bp = (eff_cfr_bp * (BPS_MAX - THERIAC_CFR_REDUCTION_BP)) / BPS_MAX
		eff_gamma_bp = (eff_gamma_bp * (BPS_MAX + THERIAC_RECOVERY_BOOST_BP)) / BPS_MAX
		eff_beta_bp = (eff_beta_bp * 8500) / BPS_MAX
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:737")
	if has_triage:
		eff_cfr_bp = (eff_cfr_bp * (BPS_MAX - SURGEON_TRIAGE_CFR_CUT_BP)) / BPS_MAX
		eff_gamma_bp = (eff_gamma_bp * (BPS_MAX + SURGEON_TRIAGE_REC_BOOST_BP)) / BPS_MAX
		eff_beta_bp = (eff_beta_bp * 8500) / BPS_MAX
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:741")
	if has_fumigation:
		eff_cfr_bp = (eff_cfr_bp * (BPS_MAX - FUMIGATION_CFR_CUT_BP)) / BPS_MAX
		eff_beta_bp = (eff_beta_bp * 8200) / BPS_MAX

	# NOTE: Quack nostrums (`quack_doses_sold`) intentionally provide ZERO CFR cut & ZERO recovery boost!
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:746")
	var r0_bp := (eff_beta_bp * BPS_MAX) / maxi(1, eff_gamma_bp)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd compute_town_epidemic_rates:747")
	return {
		"ok": true,
		"town_id": town_id,
		"malady_id": mid,
		"sanitation_bp": san_bp,
		"sanitation_mult_bp": san_mult_bp,
		"weather_mult_bp": weather_mult_bp,
		"eff_beta_bp": eff_beta_bp,
		"eff_gamma_bp": eff_gamma_bp,
		"eff_cfr_bp": eff_cfr_bp,
		"r0_bp": r0_bp,
		"has_theriac": has_theriac,
		"has_triage": has_triage,
		"has_fumigation": has_fumigation,
	}


# ===================================================================== 3. Seeding & Stepping Fixed-Point Multi-Town SIR Epidemics

## Seeds an initial outbreak inside `town_id`, strictly preserving `S + I + R + D == initial_pop`!
func seed_outbreak(town_id: int, malady_id: String, initial_cases: int = 24) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not towns.has(town_id):
		return {"ok": false, "error": "unknown_town"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:770")
	var mid := malady_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:771")
	if not MALADY_SPECS.has(mid):
		return {"ok": false, "error": "unknown_malady"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:773")
	if initial_cases <= 0:
		return {"ok": false, "error": "invalid_initial_cases"}

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:776")
	var t: Dictionary = towns[town_id]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:777")
	var move := mini(initial_cases, int(t["susceptible"]))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:778")
	if move <= 0:
		return {"ok": false, "error": "no_susceptible_citizens"}

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:781")
	t["susceptible"] = int(t["susceptible"]) - move
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:782")
	t["infected"] = int(t["infected"]) + move
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:783")
	t["active_malady"] = mid
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:784")
	t["outbreak_active"] = true
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:785")
	t["outbreak_all_clear"] = false
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:786")
	t["peak_infected"] = maxi(int(t["peak_infected"]), int(t["infected"]))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:787")
	t["ward_contamination_bp"] = maxi(int(t["ward_contamination_bp"]), 4200)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:789")
	var rates := compute_town_epidemic_rates(town_id, mid)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:790")
	(t["sir_history"] as Array).append({
		"day": current_day,
		"S": int(t["susceptible"]),
		"I": int(t["infected"]),
		"R": int(t["recovered"]),
		"D": int(t["dead"]),
		"r0_bp": int(rates["r0_bp"]),
	})

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:799")
	var owner := int(t["owner_slot"])
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:800")
	var msg := "OUTBREAK IN %s: %s confirmed (%d initial cases; R0=%d.%02d)!" % [
		String(t["name"]), String(MALADY_SPECS[mid]["name"]), move,
		int(rates["r0_bp"]) / 10000, (int(rates["r0_bp"]) % 10000) / 100,
	]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:804")
	if owner >= 0 and is_slot_active(owner):
		_push_medicine_notice(owner, "event.Plague", town_id, msg, 0.92, true)
	else:
		for sl: int in _sorted_int_keys(slots):
			if is_slot_active(sl):
				_push_medicine_notice(sl, "event.Plague", town_id, msg, 0.85, false)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd seed_outbreak:811")
	return {
		"ok": true,
		"town_id": town_id,
		"malady_id": mid,
		"seeded_cases": move,
		"town": t.duplicate(true),
	}


## Advances ALL Chronicle towns by `days` days of pure fixed-point SIR + inter-town trade contagion!
## Verifies strict `S + I + R + D == initial_pop` at EVERY SINGLE DAY for EVERY town!
@warning_ignore("integer_division")
func step_epidemic_days(days: int = 1, weather_sim: WeatherClimateSim = null, ledger: ItemLedger = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if days <= 0:
		return {"ok": false, "error": "invalid_days"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd step_epidemic_days:826")
	if weather_sim != null:
		sync_weather(weather_sim)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd step_epidemic_days:829")
	var total_new_infections := 0
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd step_epidemic_days:830")
	var total_new_recoveries := 0
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd step_epidemic_days:831")
	var total_new_deaths := 0
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd step_epidemic_days:832")
	var total_spillovers := 0
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd step_epidemic_days:833")
	var total_blocked := 0
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd step_epidemic_days:834")
	var conservation_ok := true

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd step_epidemic_days:836")
	var tids := _sorted_int_keys(towns)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd step_epidemic_days:837")
	for _d in range(days):
		current_day += 1
		current_tick += TICKS_PER_DAY

		# Phase A: Internal SIR transition + daily quarantine tariff & contamination updates per town
		for tid: int in tids:
			var t: Dictionary = towns[tid]

			# Daily quarantine trade tariff accounting (`0 cp` drift!)
			if bool(t["quarantine_active"]):
				t["quarantine_days"] = int(t["quarantine_days"]) + 1
				var owner := int(t["owner_slot"])
				if owner >= 0 and is_slot_active(owner):
					var st: Dictionary = slots[owner]
					var charge := mini(QUARANTINE_DAILY_TARIFF_CP, int(st["coin_cp"]))
					if charge > 0:
						st["coin_cp"] = int(st["coin_cp"]) - charge
						st["tariffs_paid_cp"] = int(st["tariffs_paid_cp"]) + charge
						quarantine_tariff_sink_cp += charge
						t["quarantine_tariff_paid_cp"] = int(t["quarantine_tariff_paid_cp"]) + charge
						_sync_ledger_coin_delta(ledger, owner, -charge)

			var n_pop := int(t["initial_pop"])
			var s_cur := int(t["susceptible"])
			var i_cur := int(t["infected"])
			var r_cur := int(t["recovered"])
			var d_cur := int(t["dead"])

			if i_cur > 0 and String(t["active_malady"]) != "":
				t["outbreak_days"] = int(t["outbreak_days"]) + 1
				var rates := compute_town_epidemic_rates(tid)
				var eff_beta_bp := int(rates["eff_beta_bp"])
				var eff_gamma_bp := int(rates["eff_gamma_bp"])
				var eff_cfr_bp := int(rates["eff_cfr_bp"])

				# Consume genuine Theriac doses proportional to active caseload
				if int(t["theriac_doses"]) > 0:
					var consume := mini(int(t["theriac_doses"]), maxi(1, i_cur / 6))
					t["theriac_doses"] = int(t["theriac_doses"]) - consume

				# Exact fractional-accumulator fixed-point integer SIR transitions (zero rounding trap!)
				var inf_rate_bp := (eff_beta_bp * s_cur * i_cur) / maxi(1, n_pop)
				var inf_acc := inf_rate_bp + int(t.get("inf_rem_bp", 0))
				var new_inf := mini(s_cur, inf_acc / BPS_MAX)
				t["inf_rem_bp"] = inf_acc - new_inf * BPS_MAX

				var exit_acc := eff_gamma_bp * i_cur + int(t.get("exit_rem_bp", 0))
				var total_exits := mini(i_cur, exit_acc / BPS_MAX)
				t["exit_rem_bp"] = exit_acc - total_exits * BPS_MAX
				if total_exits == 0 and i_cur > 0 and i_cur <= 4 and eff_beta_bp < eff_gamma_bp:
					total_exits = 1
					t["exit_rem_bp"] = 0

				# Exact fractional-accumulator CFR split so small daily counts stay unbiased!
				var death_acc := total_exits * eff_cfr_bp + int(t["death_rem_bp"])
				var new_deaths := mini(total_exits, death_acc / BPS_MAX)
				t["death_rem_bp"] = death_acc - new_deaths * BPS_MAX
				var new_rec := total_exits - new_deaths

				s_cur -= new_inf
				i_cur = i_cur + new_inf - new_rec - new_deaths
				r_cur += new_rec
				d_cur += new_deaths

				t["susceptible"] = s_cur
				t["infected"] = i_cur
				t["recovered"] = r_cur
				t["dead"] = d_cur
				t["peak_infected"] = maxi(int(t["peak_infected"]), i_cur)

				total_new_infections += new_inf
				total_new_recoveries += new_rec
				total_new_deaths += new_deaths

				# Ward contamination rises if not fumigated
				if int(t["fumigated_days_left"]) > 0:
					t["fumigated_days_left"] = int(t["fumigated_days_left"]) - 1
				else:
					t["ward_contamination_bp"] = mini(9600, int(t["ward_contamination_bp"]) + 550)

				if int(t["surgeon_triage_days_left"]) > 0:
					t["surgeon_triage_days_left"] = int(t["surgeon_triage_days_left"]) - 1

				# Outbreak extinguished -> ring All-Clear bells via NoticeFeed!
				if i_cur == 0 and bool(t["outbreak_active"]):
					t["outbreak_active"] = false
					t["outbreak_all_clear"] = true
					var cleared_malady := String(t["active_malady"])
					t["active_malady"] = ""
					var owner := int(t["owner_slot"])
					var clr_msg := "ALL-CLEAR BELLS IN %s: %s extinguished (%d recovered, %d dead)." % [
						String(t["name"]), String(MALADY_SPECS[cleared_malady]["name"]), r_cur, d_cur
					]
					if owner >= 0 and is_slot_active(owner):
						_push_medicine_notice(owner, "event.PlagueEnded", tid, clr_msg, 0.88, true)
			else:
				if int(t["fumigated_days_left"]) > 0:
					t["fumigated_days_left"] = int(t["fumigated_days_left"]) - 1
				if int(t["surgeon_triage_days_left"]) > 0:
					t["surgeon_triage_days_left"] = int(t["surgeon_triage_days_left"]) - 1

		# Phase B: Inter-Town Contagion Spread along live Caravan Roads & Maritime Sea-Port Lanes!
		#          Quarantine Cordons strictly block spillover (`0` new cases across sealed border!)
		var pending_imports: Dictionary = {}  # dest_tid -> {malady_id, cases, from_id, link_kind}
		for lk: String in _sorted_str_keys(trade_links):
			var link: Dictionary = trade_links[lk]
			var a := int(link["from_id"])
			var b := int(link["to_id"])
			for dir_pair: Array in [[a, b], [b, a]]:
				var src_id := int(dir_pair[0])
				var dst_id := int(dir_pair[1])
				var src: Dictionary = towns[src_id]
				var dst: Dictionary = towns[dst_id]
				var src_inf := int(src["infected"])
				var src_mal := String(src["active_malady"])
				if src_inf < 8 or src_mal == "":
					continue
				if int(dst["susceptible"]) <= 0:
					continue
				# Strictly block contagion across ANY active Quarantine Cordon Sanitaire!
				if bool(src["quarantine_active"]) or bool(dst["quarantine_active"]):
					link["blocked_events"] = int(link["blocked_events"]) + 1
					if bool(dst["quarantine_active"]):
						dst["blocked_spillover_count"] = int(dst["blocked_spillover_count"]) + 1
					if bool(src["quarantine_active"]):
						src["blocked_spillover_count"] = int(src["blocked_spillover_count"]) + 1
					total_blocked += 1
					continue
				# Skip if destination already actively infected
				if int(dst["infected"]) > 0:
					continue

				var mdef: Dictionary = MALADY_SPECS[src_mal]
				var prev_bp := (src_inf * BPS_MAX) / maxi(1, int(src["initial_pop"]))
				var lkind := String(link["link_kind"])
				var traffic_bp := int(link["traffic_weight_bp"])
				var port_bonus := int(mdef["maritime_boost_bp"]) if lkind == "maritime_lane" else 0
				var dst_san_mult := BPS_MAX - (int(dst["sanitation_bp"]) * 3500) / BPS_MAX
				var w_mult := compute_weather_vector_mult_bp(src_mal)
				var raw_prob_bp := (prev_bp * (traffic_bp + port_bonus)) / BPS_MAX
				raw_prob_bp = (raw_prob_bp * dst_san_mult) / BPS_MAX
				raw_prob_bp = (raw_prob_bp * w_mult) / BPS_MAX
				var clamped_prob := clampi(raw_prob_bp * 4, 0, 9200)

				var roll := RealmRng.draw_int_range(
					world_seed,
					src_id ^ (dst_id * 31),
					RealmRng.STREAM_INJ_PLAGUE,
					current_day,
					1 if lkind == "maritime_lane" else 0,
					0,
					BPS_MAX - 1
				)
				if roll < clamped_prob:
					var imported := mini(int(dst["susceptible"]), maxi(2, mini(6, src_inf / 15)))
					if not pending_imports.has(dst_id) or imported > int((pending_imports[dst_id] as Dictionary)["cases"]):
						pending_imports[dst_id] = {
							"from_id": src_id,
							"from_name": String(src["name"]),
							"link_key": lk,
							"link_kind": lkind,
							"malady_id": src_mal,
							"cases": imported,
						}

		for dst_id: int in _sorted_int_keys(pending_imports):
			var imp: Dictionary = pending_imports[dst_id]
			var dst: Dictionary = towns[dst_id]
			var mv := mini(int(imp["cases"]), int(dst["susceptible"]))
			if mv <= 0:
				continue
			dst["susceptible"] = int(dst["susceptible"]) - mv
			dst["infected"] = int(dst["infected"]) + mv
			dst["imported_cases_total"] = int(dst["imported_cases_total"]) + mv
			dst["active_malady"] = String(imp["malady_id"])
			dst["outbreak_active"] = true
			dst["outbreak_all_clear"] = false
			dst["peak_infected"] = maxi(int(dst["peak_infected"]), int(dst["infected"]))
			var lk_s := String(imp["link_key"])
			if trade_links.has(lk_s):
				(trade_links[lk_s] as Dictionary)["spillover_events"] = int((trade_links[lk_s] as Dictionary)["spillover_events"]) + 1
			total_spillovers += 1
			spillover_log.append({
				"day": current_day,
				"from_id": int(imp["from_id"]),
				"from_name": String(imp["from_name"]),
				"to_id": dst_id,
				"to_name": String(dst["name"]),
				"link_kind": String(imp["link_kind"]),
				"malady_id": String(imp["malady_id"]),
				"cases": mv,
			})
			var owner := int(dst["owner_slot"])
			var sp_msg := "CONTAGION ARRIVED AT %s via %s from %s (%s, %d cases)!" % [
				String(dst["name"]),
				"maritime ship" if String(imp["link_kind"]) == "maritime_lane" else "overland caravan",
				String(imp["from_name"]),
				String(MALADY_SPECS[String(imp["malady_id"])]["name"]),
				mv,
			]
			if owner >= 0 and is_slot_active(owner):
				_push_medicine_notice(owner, "event.Plague", dst_id, sp_msg, 0.94, true)

		# Phase C: Record daily SIR history & assert strict population conservation!
		for tid: int in tids:
			var t: Dictionary = towns[tid]
			var sum_pop := int(t["susceptible"]) + int(t["infected"]) + int(t["recovered"]) + int(t["dead"])
			if sum_pop != int(t["initial_pop"]):
				conservation_ok = false
			var cur_rates := compute_town_epidemic_rates(tid)
			(t["sir_history"] as Array).append({
				"day": current_day,
				"S": int(t["susceptible"]),
				"I": int(t["infected"]),
				"R": int(t["recovered"]),
				"D": int(t["dead"]),
				"r0_bp": int(cur_rates["r0_bp"]),
			})

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd step_epidemic_days:1056")
	return {
		"ok": conservation_ok,
		"current_day": current_day,
		"days_stepped": days,
		"total_new_infections": total_new_infections,
		"total_new_recoveries": total_new_recoveries,
		"total_new_deaths": total_new_deaths,
		"total_spillovers": total_spillovers,
		"total_blocked_by_quarantine": total_blocked,
		"population_conserved": conservation_ok,
	}


## Audits strict population conservation (`S + I + R + D == initial_pop`) across EVERY town & EVERY historical day!
func audit_population_conservation() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var violations: Array[String] = []
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd audit_population_conservation:1072")
	var checked_snapshots := 0
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd audit_population_conservation:1073")
	for tid: int in _sorted_int_keys(towns):
		var t: Dictionary = towns[tid]
		var init_p := int(t["initial_pop"])
		var cur_s := int(t["susceptible"]) + int(t["infected"]) + int(t["recovered"]) + int(t["dead"])
		if cur_s != init_p or int(t["susceptible"]) < 0 or int(t["infected"]) < 0 or int(t["recovered"]) < 0 or int(t["dead"]) < 0:
			violations.append("town_%d_current:%d!=%d" % [tid, cur_s, init_p])
		for row_v in (t["sir_history"] as Array):
			var row: Dictionary = row_v
			checked_snapshots += 1
			var rs := int(row["S"]) + int(row["I"]) + int(row["R"]) + int(row["D"])
			if rs != init_p:
				violations.append("town_%d_day_%d:%d!=%d" % [tid, int(row["day"]), rs, init_p])
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd audit_population_conservation:1085")
	return {
		"ok": violations.is_empty(),
		"towns_checked": towns.size(),
		"snapshots_checked": checked_snapshots,
		"violations": violations,
	}


# ===================================================================== 4. City Sanitation & Quarantine Cordon Commands

## 1. `medicine_upgrade_sanitation` — Upgrades civic water conduits, lime-scrubbed flagstones & sewer culverts!
func upgrade_sanitation(
	player_slot: int,
	town_id: int,
	tier_delta: int = 1,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_town_access(player_slot, town_id)
	if not bool(auth["ok"]):
		return auth
	if tier_delta <= 0 or tier_delta > 4:
		return {"ok": false, "error": "invalid_tier_delta"}

	var t: Dictionary = towns[town_id]
	var st: Dictionary = slots[player_slot]
	var cur_tier := int(t["sanitation_tier"])
	var add_tiers := mini(tier_delta, 4 - cur_tier)
	if add_tiers <= 0:
		return {"ok": false, "error": "sanitation_already_max"}

	var cost_cp := add_tiers * SANITATION_UPGRADE_COST_CP
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp}

	var r0_before := int(compute_town_epidemic_rates(town_id)["r0_bp"])
	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["sanitation_spent_cp"] = int(st["sanitation_spent_cp"]) + cost_cp
	sanitation_sink_cp += cost_cp
	_sync_ledger_coin_delta(ledger, player_slot, -cost_cp)

	t["sanitation_tier"] = cur_tier + add_tiers
	t["sanitation_bp"] = mini(BPS_MAX, int(t["sanitation_bp"]) + add_tiers * SANITATION_TIER_STEP_BP)
	if int(t["sanitation_tier"]) >= 4:
		t["sanitation_bp"] = BPS_MAX
	t["ward_contamination_bp"] = maxi(200, int(t["ward_contamination_bp"]) - add_tiers * 600)

	var r0_after := int(compute_town_epidemic_rates(town_id)["r0_bp"])
	st["command_seq"] = int(st["command_seq"]) + 1

	_push_medicine_notice(player_slot, "event.Rebuilt", town_id,
		"Civic Conduit & Sewer Upgrade in %s (Tier %d, sanitation %d%% -> R0 cut %d -> %d bp)." % [
			String(t["name"]), int(t["sanitation_tier"]), int(t["sanitation_bp"]) / 100, r0_before, r0_after
		], 0.72, false)
	_log_command(player_slot, &"medicine_upgrade_sanitation", town_id,
		"Sanitation tier %d (%d bp), cost %d cp" % [int(t["sanitation_tier"]), int(t["sanitation_bp"]), cost_cp])

	return {
		"ok": true,
		"town_id": town_id,
		"sanitation_tier": int(t["sanitation_tier"]),
		"sanitation_bp": int(t["sanitation_bp"]),
		"cost_cp": cost_cp,
		"r0_before_bp": r0_before,
		"r0_after_bp": r0_after,
	}


## 2. `medicine_set_quarantine` — Enacts or lifts a Port/Gate Quarantine Cordon Sanitaire!
func set_quarantine_cordon(
	player_slot: int,
	town_id: int,
	active: bool,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_town_access(player_slot, town_id)
	if not bool(auth["ok"]):
		return auth

	var t: Dictionary = towns[town_id]
	var st: Dictionary = slots[player_slot]
	if bool(t["quarantine_active"]) == active:
		return {"ok": true, "town_id": town_id, "quarantine_active": active, "unchanged": true}

	var fee_cp := 0
	if active:
		fee_cp = QUARANTINE_ENACT_FEE_CP
		if int(st["coin_cp"]) < fee_cp:
			return {"ok": false, "error": "insufficient_coin", "required_cp": fee_cp}
		st["coin_cp"] = int(st["coin_cp"]) - fee_cp
		st["tariffs_paid_cp"] = int(st["tariffs_paid_cp"]) + fee_cp
		quarantine_tariff_sink_cp += fee_cp
		t["quarantine_tariff_paid_cp"] = int(t["quarantine_tariff_paid_cp"]) + fee_cp
		_sync_ledger_coin_delta(ledger, player_slot, -fee_cp)

	t["quarantine_active"] = active
	st["command_seq"] = int(st["command_seq"]) + 1

	var port_tag := "PORT & GATE" if bool(t["is_seaport"]) else "CITY GATE"
	if active:
		var msg := "YELLOW QUARANTINE FLAG RAISED (%s CORDON SANITAIRE) at %s — all caravan & sea traffic sealed (%d cp/day tariff)!" % [
			port_tag, String(t["name"]), QUARANTINE_DAILY_TARIFF_CP
		]
		_push_medicine_notice(player_slot, "event.PolicyEnacted", town_id, msg, 0.90, true)
		_push_medicine_notice(player_slot, "event.Plague", town_id, msg, 0.88, true)
	else:
		var lift_msg := "QUARANTINE CORDON LIFTED at %s — yellow flags struck, gates & harbour reopened!" % String(t["name"])
		_push_medicine_notice(player_slot, "event.PolicyRepealed", town_id, lift_msg, 0.78, true)

	_log_command(player_slot, &"medicine_set_quarantine", town_id,
		"Quarantine %s (fee %d cp)" % ["ENACTED" if active else "LIFTED", fee_cp])

	return {
		"ok": true,
		"town_id": town_id,
		"quarantine_active": active,
		"enact_fee_cp": fee_cp,
		"daily_tariff_cp": QUARANTINE_DAILY_TARIFF_CP if active else 0,
	}


# ===================================================================== 5. Live MatterSim Juniper/Sulfur Fumigation Braziers

## Runs a live C++ `MatterSim` Juniper & Sulfur Lazaretto Fumigation Brazier Thermal Probe!
##   - Lit brazier with >= 2 juniper & >= 1 sulfur burns cleanly at `>= 450.0°C` (`>= 4500 dc`) -> purges ward bedding!
##   - Unlit or under-fuelled brazier stays `< 450.0°C` (`disinfected == false`).
static func run_fumigation_matter_probe(
	juniper_units: int,
	sulfur_units: int,
	brazier_lit: bool = true
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 14, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0

	if not reg.rows.has("juniper_brazier") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["juniper_brazier"] = {
			"name": "juniper_brazier",
			"phase": "solid",
			"density": 0.9,
			"heat_capacity": 1.1,
			"conductivity": 1.8,
			"ignite": 220.0,
			"fuel": 12.0,
			"burn_temp": 580.0,
			"burn_into": "ash",
			"flame": "fire",
			"smoke": "smoke",
			"glow_temp": 380.0,
		}
		reg.order.append("juniper_brazier")
		reg.meta["juniper_brazier"] = {
			"source": "medicine_probe",
			"school": "",
			"doc": "Aromatic juniper & sulfur fumigation brazier charge",
			"shade_groups": [],
			"shade_custom": "char",
			"shade_token": "",
			"role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 18.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))
	var id_fire := int(mids.get("fire", 15))
	var id_char := int(mids.get("char", 17))
	var id_jun := int(mids.get("juniper_brazier", id_char))

	# Stone lazaretto floor & iron fumigation brazier bowl (x=5..8, y=2..4, z=5..8)
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(11, 1, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(9, 2, 9), id_iron, true)

	var sufficient_fuel := (juniper_units >= 2 and sulfur_units >= 1)
	if brazier_lit and sufficient_fuel:
		var target_c := clampf(510.0 + float(mini(juniper_units, 8)) * 16.0 + float(mini(sulfur_units, 6)) * 22.0, 490.0, 680.0)
		msim.call(&"paint_box", Vector3i(5, 3, 5), Vector3i(8, 4, 8), id_jun, true)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 3, z), target_c)
				msim.call(&"set_temperature", Vector3i(x, 4, z), target_c)
				msim.call(&"set_cell", Vector3i(x, 5, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 5, z), target_c - 20.0)
	elif brazier_lit and (juniper_units > 0 or sulfur_units > 0):
		# Weak smouldering embers (< 450°C — insufficient disinfection heat!)
		msim.call(&"paint_box", Vector3i(6, 3, 6), Vector3i(7, 3, 7), id_char, true)
		for x in range(6, 8):
			for z in range(6, 8):
				msim.call(&"set_temperature", Vector3i(x, 3, z), 290.0)
	else:
		# Unlit cold brazier (ambient 18°C)
		msim.call(&"paint_box", Vector3i(5, 3, 5), Vector3i(8, 3, 8), id_jun, true)

	var curve_dc: Array[int] = []
	var peak_c := 18.0
	var fire_cells := 0
	for _s in range(10):
		msim.call(&"step", 0.05)
		var step_peak := 18.0
		var step_fires := 0
		for x in range(4, 10):
			for y in range(2, 7):
				for z in range(4, 10):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					if is_finite(tc) and tc > step_peak:
						step_peak = tc
					if int(msim.call(&"get_cell", p)) == id_fire:
						step_fires += 1
		if step_peak > peak_c:
			peak_c = step_peak
		if step_fires > fire_cells:
			fire_cells = step_fires
		curve_dc.append(int(round(step_peak * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var disinfected := brazier_lit and sufficient_fuel and peak_dc >= FUMIGATION_MIN_TEMP_DC
	return {
		"ok": true,
		"juniper_units": juniper_units,
		"sulfur_units": sulfur_units,
		"brazier_lit": brazier_lit,
		"peak_temp_dc": peak_dc,
		"min_required_dc": FUMIGATION_MIN_TEMP_DC,
		"fire_cells": fire_cells,
		"disinfected": disinfected,
		"thermal_curve_dc": curve_dc,
	}


## 3. `medicine_fumigate_lazaretto` — Runs live C++ `MatterSim` juniper/sulfur brazier disinfection!
@warning_ignore("integer_division")
func fumigate_lazaretto(
	player_slot: int,
	town_id: int,
	juniper_units: int,
	sulfur_units: int,
	brazier_lit: bool = true,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_town_access(player_slot, town_id)
	if not bool(auth["ok"]):
		return auth
	if juniper_units < 0 or sulfur_units < 0:
		return {"ok": false, "error": "invalid_fuel_units"}

	var probe := run_fumigation_matter_probe(juniper_units, sulfur_units, brazier_lit)
	if not bool(probe.get("ok", false)):
		return probe

	var t: Dictionary = towns[town_id]
	var st: Dictionary = slots[player_slot]
	t["last_fumigation_temp_dc"] = int(probe["peak_temp_dc"])

	if not bool(probe.get("disinfected", false)):
		return {
			"ok": false,
			"error": "fumigation_temp_too_low",
			"peak_temp_dc": int(probe["peak_temp_dc"]),
			"min_required_dc": FUMIGATION_MIN_TEMP_DC,
			"matter_probe": probe,
		}

	if int(st["coin_cp"]) < FUMIGATION_FUEL_FEE_CP:
		return {"ok": false, "error": "insufficient_coin", "required_cp": FUMIGATION_FUEL_FEE_CP}

	st["coin_cp"] = int(st["coin_cp"]) - FUMIGATION_FUEL_FEE_CP
	reagent_fee_sink_cp += FUMIGATION_FUEL_FEE_CP
	_sync_ledger_coin_delta(ledger, player_slot, -FUMIGATION_FUEL_FEE_CP)

	var contam_before := int(t["ward_contamination_bp"])
	t["ward_contamination_bp"] = maxi(200, contam_before - FUMIGATION_CONTAM_PURGE_BP)
	t["fumigated_days_left"] = maxi(int(t["fumigated_days_left"]), FUMIGATION_DURATION_DAYS)
	st["fumigations_completed"] = int(st["fumigations_completed"]) + 1
	st["command_seq"] = int(st["command_seq"]) + 1

	var f_rec := {
		"day": current_day,
		"player_slot": player_slot,
		"town_id": town_id,
		"town_name": String(t["name"]),
		"peak_temp_dc": int(probe["peak_temp_dc"]),
		"contam_before_bp": contam_before,
		"contam_after_bp": int(t["ward_contamination_bp"]),
	}
	fumigation_log.append(f_rec)

	_push_medicine_notice(player_slot, "event.Rite", town_id,
		"Lazaretto fumigated in %s (%d.%d°C juniper/sulfur braziers; ward contamination %d%% -> %d%%)." % [
			String(t["name"]),
			int(probe["peak_temp_dc"]) / 10, absi(int(probe["peak_temp_dc"]) % 10),
			contam_before / 100, int(t["ward_contamination_bp"]) / 100,
		], 0.74, false)
	_log_command(player_slot, &"medicine_fumigate_lazaretto", town_id,
		"Fumigated at %d.%d°C (contam %d->%d bp)" % [
			int(probe["peak_temp_dc"]) / 10, absi(int(probe["peak_temp_dc"]) % 10),
			contam_before, int(t["ward_contamination_bp"])
		])

	return {
		"ok": true,
		"town_id": town_id,
		"peak_temp_dc": int(probe["peak_temp_dc"]),
		"contam_before_bp": contam_before,
		"contam_after_bp": int(t["ward_contamination_bp"]),
		"fumigated_days_left": int(t["fumigated_days_left"]),
		"matter_probe": probe,
	}


# ===================================================================== 6. Authentic Herbal Compounding vs Quack Charlatan Fraud

## Imports genuinely foraged/dried regional herbs directly from live `HerbalismSim` into `player_slot`'s pantry!
func import_herbs_from_botany(player_slot: int, herbal_sim: HerbalismSim) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_herbs_from_botany:1422")
	if herbal_sim == null or not herbal_sim.is_slot_active(player_slot):
		return {"ok": false, "error": "herbal_slot_unavailable"}

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_herbs_from_botany:1425")
	var hst := herbal_sim.get_slot_state(player_slot)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_herbs_from_botany:1426")
	var st: Dictionary = slots[player_slot]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_herbs_from_botany:1427")
	var pantry: Dictionary = st["herb_pantry"]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_herbs_from_botany:1428")
	var imported := {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_herbs_from_botany:1429")
	var total := 0

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_herbs_from_botany:1431")
	for src_key: String in ["dried_herbs", "fresh_herbs"]:
		var bag: Dictionary = hst.get(src_key, {})
		for sp_id: String in _sorted_str_keys(bag):
			var rec: Dictionary = bag[sp_id]
			var qty := int(rec.get("qty", 0))
			if qty <= 0:
				continue
			var ap_herb := String(BOTANY_TO_APOTHECARY.get(sp_id, ""))
			if ap_herb == "":
				continue
			pantry[ap_herb] = int(pantry.get(ap_herb, 0)) + qty
			imported[ap_herb] = int(imported.get(ap_herb, 0)) + qty
			total += qty

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_herbs_from_botany:1445")
	return {"ok": true, "imported_total": total, "imported": imported, "pantry": pantry.duplicate(true)}


## Directly stocks regional herbs into `player_slot`'s apothecary pantry (validated strictly against canonical 4 herbs).
func stock_slot_herbs(player_slot: int, herbs: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd stock_slot_herbs:1452")
	var pantry: Dictionary = (slots[player_slot] as Dictionary)["herb_pantry"]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd stock_slot_herbs:1453")
	for hk: String in _sorted_str_keys(herbs):
		var clean := hk.strip_edges().to_lower()
		var mapped := clean if (clean in APOTHECARY_HERBS) else String(BOTANY_TO_APOTHECARY.get(clean, ""))
		if mapped == "":
			return {"ok": false, "error": "unknown_herb:%s" % hk}
		var qty := int(herbs[hk])
		if qty < 0:
			return {"ok": false, "error": "negative_herb_qty"}
		pantry[mapped] = int(pantry.get(mapped, 0)) + qty
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd stock_slot_herbs:1462")
	return {"ok": true, "pantry": pantry.duplicate(true)}


## 4. `medicine_compound_theriac` — Genuine Herbal Compounding (`$i64` Masterwork Theriac Antidote + `FullNeedsDiseaseSim` cure)
##    vs Fake Quack Nostrum (`0` cure -> `charlatan_exposed` Guild Fraud Arrest + live `TrialSim` pillory fine + `NoticeFeed`!).
@warning_ignore("integer_division")
func compound_theriac(
	player_slot: int,
	town_id: int,
	malady_id: String,
	use_genuine_herbs: bool,
	ledger: ItemLedger = null,
	herbal_sim: HerbalismSim = null,
	disease_sim: FullNeedsDiseaseSim = null,
	trial_sim: TrialSim = null,
	target_slot: int = -1
) -> Dictionary:
	var auth := _require_town_access(player_slot, town_id)
	if not bool(auth["ok"]):
		return auth
	var mid := malady_id.strip_edges().to_lower()
	if not MALADY_SPECS.has(mid):
		return {"ok": false, "error": "unknown_malady"}

	var t: Dictionary = towns[town_id]
	var st: Dictionary = slots[player_slot]
	var mdef: Dictionary = MALADY_SPECS[mid]
	var tgt := target_slot if target_slot >= 0 else player_slot

	# ---- BRANCH A: FAKE QUACK NOSTRUM -> ZERO CLINICAL BENEFIT + GUILD APOTHECARY FRAUD ARREST! ----
	if not use_genuine_herbs:
		st["quack_nostrum_sales"] = int(st["quack_nostrum_sales"]) + 1
		st["charlatan_exposed"] = true
		st["fraud_arrest_count"] = int(st["fraud_arrest_count"]) + 1
		# Revoke any medical license held by the exposed charlatan!
		st["surgeon_licensed"] = false
		t["quack_doses_sold"] = int(t["quack_doses_sold"]) + 12

		# Illicit nostrum revenue credited, then Guild fraud fine levied cleanly (exact 0-drift accounting!)
		st["coin_cp"] = int(st["coin_cp"]) + CHARLATAN_QUACK_PRICE_CP
		quack_illicit_minted_cp += CHARLATAN_QUACK_PRICE_CP
		_sync_ledger_coin_delta(ledger, player_slot, CHARLATAN_QUACK_PRICE_CP)

		var fine_paid := mini(CHARLATAN_FINE_CP, int(st["coin_cp"]))
		st["coin_cp"] = int(st["coin_cp"]) - fine_paid
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + fine_paid
		guild_fine_treasury_cp += fine_paid
		_sync_ledger_coin_delta(ledger, player_slot, -fine_paid)
		st["command_seq"] = int(st["command_seq"]) + 1

		var fraud_id := _alloc_fraud_id(player_slot, town_id)
		var trial_verdict := "stocks_pillory"
		var trial_fine_cp := fine_paid
		var trial_docket: Dictionary = {}

		# Live TrialSim Guild Apothecary Fraud Prosecution & Pillory Verdict!
		if trial_sim != null:
			trial_sim.ensure_slot(player_slot, maxi(300, int(st["coin_cp"]) + fine_paid), 0)
			trial_sim.record_crime(player_slot, {
				"deed_kind": "Lie",
				"subtype": "charlatan_quack_nostrum",
				"faction_id": "merchant_guild",
				"hops": 0,
				"confidence": 250,
				"bounty_delta": CHARLATAN_FINE_CP,
				"tick": current_tick,
				"traced": true,
				"witness_ids": [9001, 9002],
			})
			var j_spec := {
				"judge_id": 701,
				"name": "Warden Aldous of the Apothecaries' Guild",
				"culture_id": "hearthfolk",
				"honest": 80,
				"cruel": 25,
				"greedy": 10,
				"lawful": 90,
			}
			var wits := [
				{"witness_id": 9001, "name": "Guild Assay Inspector", "hops": 0, "confidence": 250, "distortion": 0, "credibility": 1.4},
				{"witness_id": 9002, "name": "Lazaretto Nurse", "hops": 0, "confidence": 240, "distortion": 0, "credibility": 1.3},
			]
			var evs := [
				{"item_id": "quack_nostrum_vial", "label": "Chalk-and-Vinegar Counterfeit Nostrum", "weight": 26.0},
			]
			var bt := trial_sim.begin_trial(player_slot, "merchant_guild", j_spec, wits, evs, "arrested", current_tick)
			if bool(bt.get("ok", false)):
				var rv := trial_sim.resolve_trial(player_slot)
				if bool(rv.get("ok", false)):
					trial_docket = rv["docket"]
					trial_verdict = String(trial_docket.get("verdict", "stocks_pillory"))
					trial_fine_cp = maxi(fine_paid, int(trial_docket.get("fine_due_cp", fine_paid)))

		var fraud_rec := {
			"fraud_id": fraud_id,
			"day": current_day,
			"player_slot": player_slot,
			"offender_name": String(st["name"]),
			"town_id": town_id,
			"town_name": String(t["name"]),
			"malady_id": mid,
			"verdict": trial_verdict,
			"fine_cp": fine_paid,
			"trial_fine_cp": trial_fine_cp,
			"clinical_benefit_bp": 0,
		}
		charlatan_log.append(fraud_rec)

		var warn_msg := "CHARLATAN EXPOSED in %s: %s arrested for selling fake Quack Nostrums (0 cure) — %s, fined %d cp!" % [
			String(t["name"]), String(st["name"]), trial_verdict, fine_paid
		]
		_push_medicine_notice(player_slot, "event.BountyPosted", town_id, warn_msg, 0.94, true)
		_push_medicine_notice(player_slot, "event.Verdict", town_id, warn_msg, 0.92, true)
		_log_command(player_slot, &"medicine_compound_theriac", town_id,
			"QUACK FRAUD EXPOSED (%s, fine %d cp, 0 clinical benefit)" % [trial_verdict, fine_paid])

		return {
			"ok": true,
			"genuine": false,
			"charlatan_exposed": true,
			"fraud_id": fraud_id,
			"clinical_benefit_bp": 0,
			"cfr_reduction_bp": 0,
			"disease_cured": false,
			"fine_paid_cp": fine_paid,
			"trial_verdict": trial_verdict,
			"trial_docket": trial_docket,
			"town_id": town_id,
		}

	# ---- BRANCH B: GENUINE REGIONAL BOTANICAL COMPOUNDING -> MASTERWORK `$i64` THERIAC ANTIDOTE! ----
	# Pull freshly foraged herbs from live `HerbalismSim` if pantry needs replenishment!
	var req_herbs: Array = mdef["preferred_herbs"]
	var pantry: Dictionary = st["herb_pantry"]
	if herbal_sim != null and herbal_sim.is_slot_active(player_slot):
		var need_import := false
		for h_req: String in req_herbs:
			if int(pantry.get(h_req, 0)) < 1:
				need_import = true
				break
		if need_import:
			import_herbs_from_botany(player_slot, herbal_sim)

	var missing: Array[String] = []
	for h_req: String in req_herbs:
		if int(pantry.get(h_req, 0)) < 1:
			missing.append(h_req)
	if not missing.is_empty():
		return {
			"ok": false,
			"error": "missing_genuine_herbs",
			"missing_herbs": missing,
			"required_herbs": req_herbs,
		}

	if int(st["coin_cp"]) < THERIAC_COMPOUND_FEE_CP:
		return {"ok": false, "error": "insufficient_coin", "required_cp": THERIAC_COMPOUND_FEE_CP}

	# Consume genuine botanicals & reagent fee cleanly
	for h_req: String in req_herbs:
		pantry[h_req] = int(pantry[h_req]) - 1
	st["coin_cp"] = int(st["coin_cp"]) - THERIAC_COMPOUND_FEE_CP
	reagent_fee_sink_cp += THERIAC_COMPOUND_FEE_CP
	_sync_ledger_coin_delta(ledger, player_slot, -THERIAC_COMPOUND_FEE_CP)

	# Stock genuine Masterwork Theriac doses in town lazaretto (-60% CFR, +65% recovery speed!)
	t["theriac_doses"] = int(t["theriac_doses"]) + THERIAC_BATCH_DOSES
	st["genuine_theriac_batches"] = int(st["genuine_theriac_batches"]) + 1
	st["command_seq"] = int(st["command_seq"]) + 1

	var theriac_id := _alloc_theriac_id(player_slot, town_id)
	var item_name := "Masterwork %s Theriac Antidote" % String(mdef["name"])
	var ledger_item_id := 0
	var item_promoted := false

	# Mint promoted `$i64` Masterwork Theriac Antidote inside live `ItemLedger`!
	if ledger != null and ledger.is_slot_active(player_slot):
		var brew_spec := {
			"base": "base.water",
			"process": "alch.decoct",
			"delivery": "drink",
			"archetype": "decoction",
			"inputs": [
				{"ingredient": "herb.bitter", "share": 0.5},
				{"ingredient": "herb.cooling", "share": 0.5},
			],
			"mode": "standard",
			"timing_score": 0.94,
		}
		var bres := ledger.submit_command(player_slot, "brew_potion", brew_spec)
		if bool(bres.get("ok", false)):
			ledger_item_id = int(bres["item_id"])
			var it_obj: ItemModel = ledger.get_item(player_slot, ledger_item_id)
			if it_obj != null:
				ledger.submit_command(player_slot, "name_item", {"item_id": ledger_item_id, "name": item_name})
				it_obj.promote(
					"masterwork_theriac_antidote",
					current_tick,
					current_year,
					int(st["person_id"]),
					String(st["name"]),
					String(t["name"])
				)
				var lst := ledger.slot_state(player_slot)
				if not lst.is_empty():
					var pids: Array = lst["promoted_item_ids"]
					if not (ledger_item_id in pids):
						pids.append(ledger_item_id)
				item_promoted = it_obj.promoted
				(st["minted_ledger_item_ids"] as Array).append(ledger_item_id)

	# Apply live cure directly into `FullNeedsDiseaseSim`!
	var disease_cured := false
	var cured_list: Array[String] = []
	if disease_sim != null and disease_sim.has_slot(tgt):
		var rem_id := String(mdef["needs_remedy_id"])
		var cres := disease_sim.apply_remedy(tgt, rem_id, "", current_tick, town_id)
		if not bool(cres.get("ok", false)):
			cres = disease_sim.apply_remedy(tgt, "apothecary_purge", "", current_tick, town_id)
		if bool(cres.get("ok", false)):
			disease_cured = true
			for cd_v in (cres.get("cured", []) as Array):
				cured_list.append(String(cd_v))

	var trec := {
		"theriac_id": theriac_id,
		"ledger_item_id": ledger_item_id,
		"promoted": item_promoted,
		"display_name": item_name,
		"owner_slot": player_slot,
		"town_id": town_id,
		"town_name": String(t["name"]),
		"malady_id": mid,
		"herbs_used": req_herbs.duplicate(),
		"doses_supplied": THERIAC_BATCH_DOSES,
		"cfr_reduction_bp": THERIAC_CFR_REDUCTION_BP,
		"recovery_boost_bp": THERIAC_RECOVERY_BOOST_BP,
		"disease_cured": disease_cured,
		"compounded_day": current_day,
	}
	theriac_registry[theriac_id] = trec
	(st["minted_theriac_ids"] as Array).append(theriac_id)

	_push_medicine_notice(player_slot, "event.Crafted", town_id,
		"Compounded %s (%d doses, -60%% fatality) from genuine herbs for %s!" % [
			item_name, THERIAC_BATCH_DOSES, String(t["name"])
		], 0.80, false)
	_log_command(player_slot, &"medicine_compound_theriac", town_id,
		"Compounded genuine %s (%d doses, promoted=%s)" % [mid, THERIAC_BATCH_DOSES, str(item_promoted)])

	return {
		"ok": true,
		"genuine": true,
		"charlatan_exposed": false,
		"theriac_id": theriac_id,
		"ledger_item_id": ledger_item_id,
		"promoted": item_promoted,
		"clinical_benefit_bp": THERIAC_CFR_REDUCTION_BP,
		"cfr_reduction_bp": THERIAC_CFR_REDUCTION_BP,
		"recovery_boost_bp": THERIAC_RECOVERY_BOOST_BP,
		"doses_supplied": THERIAC_BATCH_DOSES,
		"disease_cured": disease_cured,
		"cured_diseases": cured_list,
		"theriac": trec.duplicate(true),
	}


# ===================================================================== 7. Guild Barber-Surgeon Licenses, Triage & Quarantine Breach

## Grants a Guild Barber-Surgeon License & mints a promoted `$i64` Guild License Charter in `ItemLedger`!
## Strictly rejects exposed charlatans (`charlatan_barred_from_license`).
func issue_surgeon_license(
	player_slot: int,
	town_id: int,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not towns.has(town_id):
		return {"ok": false, "error": "unknown_town"}
	var st: Dictionary = slots[player_slot]
	if bool(st["charlatan_exposed"]):
		return {"ok": false, "error": "charlatan_barred_from_license"}
	if int(st["coin_cp"]) < SURGEON_LICENSE_FEE_CP:
		return {"ok": false, "error": "insufficient_coin", "required_cp": SURGEON_LICENSE_FEE_CP}

	var t: Dictionary = towns[town_id]
	st["coin_cp"] = int(st["coin_cp"]) - SURGEON_LICENSE_FEE_CP
	license_fee_sink_cp += SURGEON_LICENSE_FEE_CP
	_sync_ledger_coin_delta(ledger, player_slot, -SURGEON_LICENSE_FEE_CP)

	var lic_id := _alloc_license_id(player_slot, town_id)
	var lic_name := "Guild Surgeon License — %s (%s)" % [String(st["name"]), String(t["name"])]
	var ledger_item_id := 0
	var item_promoted := false

	if ledger != null and ledger.is_slot_active(player_slot):
		var forge_spec := {
			"base": "wpn.short.dagger",
			"inputs": [
				{"material": "noble.silver", "share": 0.875},
				{"material": "add.lime", "share": 0.125},
			],
			"process": {
				"hs": "hs.charcoal",
				"bellows": true,
				"quench": "q.air",
				"temper": "t.none",
				"folds": 0,
				"skill": 86,
				"tool_q": 0.94,
				"station": "st.guild_forge",
			},
			"culture": String(st["culture_id"]),
		}
		var fres := ledger.submit_command(player_slot, "forge_item", forge_spec)
		if bool(fres.get("ok", false)):
			ledger_item_id = int(fres["item_id"])
			var it_obj: ItemModel = ledger.get_item(player_slot, ledger_item_id)
			if it_obj != null:
				ledger.submit_command(player_slot, "name_item", {"item_id": ledger_item_id, "name": lic_name})
				it_obj.promote(
					"guild_surgeon_license",
					current_tick,
					current_year,
					int(st["person_id"]),
					String(st["name"]),
					String(t["name"])
				)
				var lst := ledger.slot_state(player_slot)
				if not lst.is_empty():
					var pids: Array = lst["promoted_item_ids"]
					if not (ledger_item_id in pids):
						pids.append(ledger_item_id)
				item_promoted = it_obj.promoted
				(st["minted_ledger_item_ids"] as Array).append(ledger_item_id)

	st["surgeon_licensed"] = true
	st["surgeon_license_id"] = lic_id
	st["surgeon_license_item_id"] = ledger_item_id
	license_registry[lic_id] = {
		"license_id": lic_id,
		"ledger_item_id": ledger_item_id,
		"promoted": item_promoted,
		"holder_slot": player_slot,
		"holder_name": String(st["name"]),
		"town_id": town_id,
		"town_name": String(t["name"]),
		"issued_day": current_day,
		"active": true,
	}

	_push_medicine_notice(player_slot, "event.LicenceIssued", town_id,
		"%s granted a Guild Barber-Surgeon License in %s." % [String(st["name"]), String(t["name"])], 0.76, false)

	return {
		"ok": true,
		"license_id": lic_id,
		"ledger_item_id": ledger_item_id,
		"promoted": item_promoted,
		"display_name": lic_name,
	}


## 5. `medicine_surgeon_triage` — Licensed Barber-Surgeon ward triage & surgical care!
##    Strictly rejects unlicensed practitioners (`unlicensed_surgeon_rejected`)!
func surgeon_triage(
	player_slot: int,
	town_id: int,
	patient_count: int,
	disease_sim: FullNeedsDiseaseSim = null,
	target_slot: int = -1
) -> Dictionary:
	var auth := _require_town_access(player_slot, town_id)
	if not bool(auth["ok"]):
		return auth
	if patient_count <= 0:
		return {"ok": false, "error": "invalid_patient_count"}

	var st: Dictionary = slots[player_slot]
	# Strict Negative Control: Unlicensed practitioners MUST be rejected!
	if not bool(st["surgeon_licensed"]) or bool(st["charlatan_exposed"]):
		return {
			"ok": false,
			"error": "unlicensed_surgeon_rejected",
			"player_slot": player_slot,
			"charlatan_exposed": bool(st["charlatan_exposed"]),
		}

	var t: Dictionary = towns[town_id]
	t["surgeon_triage_days_left"] = maxi(int(t["surgeon_triage_days_left"]), 5)
	st["triage_sessions"] = int(st["triage_sessions"]) + 1
	st["command_seq"] = int(st["command_seq"]) + 1

	var treated := mini(patient_count, maxi(1, int(t["infected"])))
	var tgt := target_slot if target_slot >= 0 else player_slot
	var wound_healed := false
	if disease_sim != null and disease_sim.has_slot(tgt):
		var cr := disease_sim.apply_remedy(tgt, "yarrow_poultice", "", current_tick, town_id)
		if not bool(cr.get("ok", false)):
			cr = disease_sim.apply_remedy(tgt, "apothecary_purge", "", current_tick, town_id)
		wound_healed = bool(cr.get("ok", false))
		disease_sim.wash_clean(tgt, 50.0)

	_log_command(player_slot, &"medicine_surgeon_triage", town_id,
		"Licensed triage for %d patients (5d active)" % treated)

	return {
		"ok": true,
		"town_id": town_id,
		"patients_triaged": treated,
		"surgeon_triage_days_left": int(t["surgeon_triage_days_left"]),
		"wound_healed": wound_healed,
	}


## Simulates a reckless player breaking a Quarantine Cordon in their own town -> TrialSim fine & outbreak surge!
## Strictly isolated to `player_slot` and `town_id` (ZERO bleed into other slots' quarantined cities!).
func breach_quarantine_cordon(
	player_slot: int,
	town_id: int,
	trial_sim: TrialSim = null,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_town_access(player_slot, town_id)
	if not bool(auth["ok"]):
		return auth

	var t: Dictionary = towns[town_id]
	var st: Dictionary = slots[player_slot]
	t["quarantine_active"] = false
	st["quarantine_breach_count"] = int(st["quarantine_breach_count"]) + 1

	# Breaking quarantine brings uninspected contraband & infected stowaways into THIS town only!
	var surge := mini(18, int(t["susceptible"]))
	if surge > 0:
		t["susceptible"] = int(t["susceptible"]) - surge
		t["infected"] = int(t["infected"]) + surge
		t["imported_cases_total"] = int(t["imported_cases_total"]) + surge
		if String(t["active_malady"]) == "":
			t["active_malady"] = "crimson_plague"
		t["outbreak_active"] = true
		t["outbreak_all_clear"] = false
		t["peak_infected"] = maxi(int(t["peak_infected"]), int(t["infected"]))
		t["ward_contamination_bp"] = mini(9600, int(t["ward_contamination_bp"]) + 2800)

	var fine_paid := mini(QUARANTINE_BREACH_FINE_CP, int(st["coin_cp"]))
	st["coin_cp"] = int(st["coin_cp"]) - fine_paid
	st["fines_paid_cp"] = int(st["fines_paid_cp"]) + fine_paid
	guild_fine_treasury_cp += fine_paid
	_sync_ledger_coin_delta(ledger, player_slot, -fine_paid)

	if trial_sim != null:
		trial_sim.ensure_slot(player_slot, maxi(300, int(st["coin_cp"]) + fine_paid), 0)
		trial_sim.record_crime(player_slot, {
			"deed_kind": "Trespass",
			"subtype": "quarantine_cordon_breach",
			"faction_id": "crown_watch",
			"hops": 0,
			"confidence": 245,
			"bounty_delta": QUARANTINE_BREACH_FINE_CP,
			"tick": current_tick,
			"traced": true,
			"witness_ids": [9101],
		})

	_push_medicine_notice(player_slot, "event.Plague", town_id,
		"QUARANTINE BREACHED in %s by %s (+%d surge cases, fined %d cp)!" % [
			String(t["name"]), String(st["name"]), surge, fine_paid
		], 0.95, true)

	return {
		"ok": true,
		"town_id": town_id,
		"surge_cases": surge,
		"fine_paid_cp": fine_paid,
		"infected_now": int(t["infected"]),
	}


# ===================================================================== Internal Auth, Accounting & NoticeFeed Helpers

func _require_town_access(player_slot: int, town_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _require_town_access:1947")
	if not towns.has(town_id):
		return {"ok": false, "error": "unknown_town"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _require_town_access:1949")
	var t: Dictionary = towns[town_id]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _require_town_access:1950")
	var owner := int(t["owner_slot"])
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _require_town_access:1951")
	if owner >= 0 and owner != player_slot:
		return {"ok": false, "error": "town_not_owned", "owner_slot": owner}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _require_town_access:1953")
	return {"ok": true}


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	var zzt := Time.get_ticks_usec()
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _sync_ledger_coin_delta:1959")
	var lst := ledger.slot_state(player_slot)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _sync_ledger_coin_delta:1960")
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_medicine_notice(player_slot: int, kind: String, town_id: int, text: String, importance: float, immediate_toast: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if notice_feed == null or not notice_feed.has_slot(player_slot):
		return {"ok": false, "routed": "none"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _push_medicine_notice:1967")
	var eid := next_event_seq
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _push_medicine_notice:1968")
	next_event_seq += 1
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _push_medicine_notice:1969")
	var ctx := {
		"event_id": eid,
		"settlement_id": town_id,
		"player_settlement_id": town_id,
		"tick": current_tick,
		"now_ms": current_tick * 1000 + eid * 4000,
		"importance": importance,
		"player_caused": false,
		"in_settlement": true,
		"witnessed": true,
		"toast_when_override": immediate_toast,
		"text": text,
	}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _push_medicine_notice:1982")
	if kind.begins_with("deed."):
		return notice_feed.push_deed(player_slot, kind, ctx)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd _push_medicine_notice:1984")
	return notice_feed.push_event(player_slot, kind, ctx)


func _log_command(player_slot: int, op: StringName, town_id: int, summary: String) -> void:
	var zzt := Time.get_ticks_usec()
	command_history.append({
		"seq": command_history.size() + 1,
		"day": current_day,
		"tick": current_tick,
		"player_slot": player_slot,
		"op": String(op),
		"town_id": town_id,
		"summary": summary,
	})


## Audits strict zero-drift integer copper accounting across all player slots & municipal/guild sinks!
func audit_accounting() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot_sum := 0
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd audit_accounting:2002")
	for sl: int in _sorted_int_keys(slots):
		slot_sum += int((slots[sl] as Dictionary)["coin_cp"])
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd audit_accounting:2004")
	var total_sinks := sanitation_sink_cp + quarantine_tariff_sink_cp + reagent_fee_sink_cp + license_fee_sink_cp + guild_fine_treasury_cp
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd audit_accounting:2005")
	var expected := initial_total_coin_cp + quack_illicit_minted_cp
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd audit_accounting:2006")
	var actual := slot_sum + total_sinks
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd audit_accounting:2007")
	return {
		"ok": actual == expected,
		"drift_cp": actual - expected,
		"slot_coin_sum_cp": slot_sum,
		"total_sinks_cp": total_sinks,
		"expected_total_cp": expected,
	}


# ===================================================================== 8. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(export_state_dict())


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var towns_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd export_state_dict:2026")
	for tid: int in _sorted_int_keys(towns):
		towns_out[str(tid)] = (towns[tid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd export_state_dict:2029")
	var links_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd export_state_dict:2030")
	for lk: String in _sorted_str_keys(trade_links):
		links_out[lk] = (trade_links[lk] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd export_state_dict:2033")
	var adj_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd export_state_dict:2034")
	for tid: int in _sorted_int_keys(adjacency):
		adj_out[str(tid)] = (adjacency[tid] as Array).duplicate()

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd export_state_dict:2037")
	var sl_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd export_state_dict:2038")
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd export_state_dict:2041")
	var th_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd export_state_dict:2042")
	for th_id: int in _sorted_int_keys(theriac_registry):
		th_out[RealmRng.to_hex64(th_id)] = (theriac_registry[th_id] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd export_state_dict:2045")
	var lic_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd export_state_dict:2046")
	for lic_id: int in _sorted_int_keys(license_registry):
		lic_out[RealmRng.to_hex64(lic_id)] = (license_registry[lic_id] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd export_state_dict:2049")
	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"weather_season": weather_season,
		"weather_state": weather_state,
		"weather_temp_dc": weather_temp_dc,
		"weather_humidity_bps": weather_humidity_bps,
		"weather_precip_bps": weather_precip_bps,
		"next_theriac_seq": next_theriac_seq,
		"next_license_seq": next_license_seq,
		"next_fraud_seq": next_fraud_seq,
		"next_event_seq": next_event_seq,
		"initial_total_coin_cp": initial_total_coin_cp,
		"sanitation_sink_cp": sanitation_sink_cp,
		"quarantine_tariff_sink_cp": quarantine_tariff_sink_cp,
		"reagent_fee_sink_cp": reagent_fee_sink_cp,
		"license_fee_sink_cp": license_fee_sink_cp,
		"guild_fine_treasury_cp": guild_fine_treasury_cp,
		"quack_illicit_minted_cp": quack_illicit_minted_cp,
		"network_meta": network_meta.duplicate(true),
		"towns": towns_out,
		"trade_links": links_out,
		"adjacency": adj_out,
		"slots": sl_out,
		"theriac_registry": th_out,
		"license_registry": lic_out,
		"spillover_log": spillover_log.duplicate(true),
		"charlatan_log": charlatan_log.duplicate(true),
		"fumigation_log": fumigation_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}


## Strictly validates & restores lossless `$i64` state from an exported dictionary.
func import_state_dict(snap_v: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dictionary"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2090")
	var snap: Dictionary = snap_v
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2091")
	if String(snap.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2093")
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2096")
	var new_towns: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2097")
	var t_in: Variant = snap.get("towns", {})
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2098")
	if not (t_in is Dictionary):
		return {"ok": false, "error": "corrupt_towns_table"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2100")
	for tk: String in _sorted_str_keys(t_in as Dictionary):
		if not tk.is_valid_int():
			return {"ok": false, "error": "invalid_town_key:%s" % tk}
		var td_v: Variant = (t_in as Dictionary)[tk]
		if not (td_v is Dictionary):
			return {"ok": false, "error": "corrupt_town_entry:%s" % tk}
		new_towns[tk.to_int()] = (td_v as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2108")
	var new_links: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2109")
	var l_in: Variant = snap.get("trade_links", {})
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2110")
	if not (l_in is Dictionary):
		return {"ok": false, "error": "corrupt_trade_links"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2112")
	for lk: String in _sorted_str_keys(l_in as Dictionary):
		if not ((l_in as Dictionary)[lk] is Dictionary):
			return {"ok": false, "error": "corrupt_link_entry:%s" % lk}
		new_links[lk] = ((l_in as Dictionary)[lk] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2117")
	var new_adj: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2118")
	var a_in: Variant = snap.get("adjacency", {})
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2119")
	if not (a_in is Dictionary):
		return {"ok": false, "error": "corrupt_adjacency"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2121")
	for ak: String in _sorted_str_keys(a_in as Dictionary):
		if not ak.is_valid_int() or not ((a_in as Dictionary)[ak] is Array):
			return {"ok": false, "error": "corrupt_adjacency_entry:%s" % ak}
		new_adj[ak.to_int()] = ((a_in as Dictionary)[ak] as Array).duplicate()

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2126")
	var new_slots: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2127")
	var s_in: Variant = snap.get("slots", {})
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2128")
	if not (s_in is Dictionary):
		return {"ok": false, "error": "corrupt_slots"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2130")
	for sk: String in _sorted_str_keys(s_in as Dictionary):
		if not sk.is_valid_int() or not ((s_in as Dictionary)[sk] is Dictionary):
			return {"ok": false, "error": "corrupt_slot_entry:%s" % sk}
		new_slots[sk.to_int()] = ((s_in as Dictionary)[sk] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2135")
	var new_theriac: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2136")
	var th_in: Variant = snap.get("theriac_registry", {})
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2137")
	if not (th_in is Dictionary):
		return {"ok": false, "error": "corrupt_theriac_registry"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2139")
	for thk: String in _sorted_str_keys(th_in as Dictionary):
		var thv: Variant = (th_in as Dictionary)[thk]
		if not (thv is Dictionary):
			return {"ok": false, "error": "corrupt_theriac_entry:%s" % thk}
		var thd: Dictionary = (thv as Dictionary).duplicate(true)
		var th_id := int(thd.get("theriac_id", 0))
		if RealmRng.to_hex64(th_id) != thk:
			return {"ok": false, "error": "theriac_id_key_mismatch:%s" % thk}
		new_theriac[th_id] = thd

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2149")
	var new_lic: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2150")
	var lic_in: Variant = snap.get("license_registry", {})
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2151")
	if not (lic_in is Dictionary):
		return {"ok": false, "error": "corrupt_license_registry"}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2153")
	for lick: String in _sorted_str_keys(lic_in as Dictionary):
		var licv: Variant = (lic_in as Dictionary)[lick]
		if not (licv is Dictionary):
			return {"ok": false, "error": "corrupt_license_entry:%s" % lick}
		var licd: Dictionary = (licv as Dictionary).duplicate(true)
		var lic_id := int(licd.get("license_id", 0))
		if RealmRng.to_hex64(lic_id) != lick:
			return {"ok": false, "error": "license_id_key_mismatch:%s" % lick}
		new_lic[lic_id] = licd

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2163")
	world_seed = int(snap.get("world_seed", world_seed))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2164")
	current_tick = int(snap.get("current_tick", 0))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2165")
	current_day = int(snap.get("current_day", 1))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2166")
	current_year = int(snap.get("current_year", 1))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2167")
	weather_season = String(snap.get("weather_season", "Spring"))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2168")
	weather_state = String(snap.get("weather_state", "clear"))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2169")
	weather_temp_dc = int(snap.get("weather_temp_dc", 150))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2170")
	weather_humidity_bps = int(snap.get("weather_humidity_bps", 5500))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2171")
	weather_precip_bps = int(snap.get("weather_precip_bps", 0))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2172")
	next_theriac_seq = int(snap.get("next_theriac_seq", 1))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2173")
	next_license_seq = int(snap.get("next_license_seq", 1))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2174")
	next_fraud_seq = int(snap.get("next_fraud_seq", 1))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2175")
	next_event_seq = int(snap.get("next_event_seq", 1))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2176")
	initial_total_coin_cp = int(snap.get("initial_total_coin_cp", 0))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2177")
	sanitation_sink_cp = int(snap.get("sanitation_sink_cp", 0))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2178")
	quarantine_tariff_sink_cp = int(snap.get("quarantine_tariff_sink_cp", 0))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2179")
	reagent_fee_sink_cp = int(snap.get("reagent_fee_sink_cp", 0))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2180")
	license_fee_sink_cp = int(snap.get("license_fee_sink_cp", 0))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2181")
	guild_fine_treasury_cp = int(snap.get("guild_fine_treasury_cp", 0))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2182")
	quack_illicit_minted_cp = int(snap.get("quack_illicit_minted_cp", 0))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2183")
	network_meta = (snap.get("network_meta", {}) as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2185")
	towns = new_towns
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2186")
	trade_links = new_links
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2187")
	adjacency = new_adj
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2188")
	slots = new_slots
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2189")
	theriac_registry = new_theriac
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2190")
	license_registry = new_lic

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2192")
	spillover_log.clear()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2193")
	for v in (snap.get("spillover_log", []) as Array):
		if v is Dictionary:
			spillover_log.append((v as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2196")
	charlatan_log.clear()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2197")
	for v in (snap.get("charlatan_log", []) as Array):
		if v is Dictionary:
			charlatan_log.append((v as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2200")
	fumigation_log.clear()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2201")
	for v in (snap.get("fumigation_log", []) as Array):
		if v is Dictionary:
			fumigation_log.append((v as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2204")
	command_history.clear()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2205")
	for v in (snap.get("command_history", []) as Array):
		if v is Dictionary:
			command_history.append((v as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd import_state_dict:2209")
	return {"ok": true, "state_hash": state_hash()}


## Packs PlagueMedicineSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (per-slot medicine purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "plague_medicine_save") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot_list: Array[int] = _sorted_int_keys(slots)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2216")
	if ledger != null:
		for lsl: int in ledger.active_slots():
			if not (lsl in slot_list):
				slot_list.append(lsl)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2220")
	slot_list.sort()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2221")
	var slot_count := maxi(1, (slot_list[slot_list.size() - 1] + 1) if not slot_list.is_empty() else 1)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2223")
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string("plague_medicine_v1"),
		"game_build": "realmgdx-plague-medicine-1",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": slot_count,
		"label": label,
	}

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2236")
	var chunks: Array = []
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2237")
	chunks.append(SaveGame.make_chunk("KNOB", PackedByteArray([1, 0, 0, 0])))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2238")
	chunks.append(SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_list)))

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2240")
	if ledger != null:
		var l_secs := ledger.to_ldgr_sections()
		if not l_secs.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", l_secs))

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2245")
	var econ_sections: Array = []
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2246")
	for sl: int in _sorted_int_keys(slots):
		econ_sections.append(SaveGame.slot_section(sl, {
			"format": "realm-plague-medicine-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2251")
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2252")
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd pack_format3_envelope:2254")
	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into PlagueMedicineSim (+ optional ItemLedger).
static func unpack_format3_envelope(data: PackedByteArray, target_ledger: ItemLedger = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var env_res := SaveGame.read_envelope(data)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2260")
	if not bool(env_res["ok"]):
		return {
			"ok": false,
			"code": String(env_res.get("code", "envelope_error")),
			"error": String(env_res.get("error", "envelope_read_failed")),
			"sim": null,
		}
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2267")
	var env: Dictionary = env_res["envelope"]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2268")
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2269")
	if not chunks_by_tag.has("ECON"):
		return {"ok": false, "code": "missing_econ", "error": "ECON chunk missing", "sim": null}

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2272")
	var econ_chunk: Dictionary = chunks_by_tag["ECON"]
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2273")
	var dsecs: Dictionary = econ_chunk.get("decoded_sections", {})
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2274")
	var shared_key := str(SaveGame.SHARED_SECTION)
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2275")
	if not dsecs.has(shared_key):
		return {"ok": false, "code": "missing_shared", "error": "ECON missing shared section 255", "sim": null}

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2278")
	var sim := PlagueMedicineSim.new()
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2279")
	var imp := sim.import_state_dict(dsecs[shared_key])
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2280")
	if not bool(imp["ok"]):
		return {"ok": false, "code": "import_failed", "error": String(imp["error"]), "sim": null}

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2283")
	for sl: int in _sorted_int_keys(sim.slots):
		var sk := str(sl)
		if dsecs.has(sk):
			var ssec: Dictionary = dsecs[sk]
			if ssec.has("slot_state") and ssec["slot_state"] is Dictionary:
				sim.slots[sl] = (ssec["slot_state"] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2290")
	var ledger_restored := false
	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2291")
	if target_ledger != null and chunks_by_tag.has("LDGR"):
		var l_res := target_ledger.load_ldgr_chunk(chunks_by_tag["LDGR"])
		if not bool(l_res["ok"]):
			return {"ok": false, "code": "ldgr_failed", "error": String(l_res["error"]), "sim": null}
		ledger_restored = true

	zzt = LoadTrace.zz(zzt, "plague_medicine_sim.gd unpack_format3_envelope:2297")
	return {
		"ok": true,
		"code": "",
		"error": "",
		"sim": sim,
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
	}
