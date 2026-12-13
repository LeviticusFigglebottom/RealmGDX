class_name SculptorFoundrySim
extends RefCounted
## Pure Fixed-Point Integer Medieval Master Sculptors, Carrara Marble Quarries,
## Lost-Wax (`Cire Perdue`) Equestrian Bronze Foundries & Triumphal Civic Monuments Engine
## natively inside `game/crafting/sculptors/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` & `WeatherClimateSim` Carrara Marble Quarrying & Pointing-Machine Carving:
##       * Anchors mountain marble quarries (`carrara_statuary_white`, `verde_antico_serpentine`,
##         `porphyry_imperial_purple`), master ateliers, and capital triumphal plazas across live
##         Chronicle realms with 100% Rule-of-Tincture `HeraldryGenerator` Sculptors' Guild banners.
##       * Splits monoliths with iron plug-and-feather wedges (coupled to live `MiningFoundrySim`!)
##         and mints promoted `$i64` `ItemLedger` **Carrara Quarry Monolith Deed**.
##       * Quarrying water-saturated marble during sub-zero winter freeze (`WeatherClimateSim` `< 0°C`)
##         triggers **`marble_frost_fissure_split`**, cracking the monolith with recovery loss & `NoticeFeed` alert!
##       * Carves statues using a calibrated brass **Pointing-Machine Plumb Frame** (`statue_precision_bp >= 9600`).
##       * Delivering carved marble portal jamb-statues to live `CathedralMegaprojectSim` directly lifts
##         Cathedral Wonder prestige by exact **`+1500 bp`**!
##   - Live C++ `MatterSim` Lost-Wax (`Cire Perdue`) Bronze Foundry (`MiningFoundrySim` + `ChandlersPerfumerySim` + `MatterSim`):
##       * Models fireclay core -> coats with live `ChandlersPerfumerySim` virgin beeswax -> encases in
##         iron-banded terracotta investment mould -> kiln-bakes wax burnout -> pours live `MatterSim`
##         **`1085°C` 88/12 Cu-Sn Statuary Bronze** sourced from live `MiningFoundrySim`!
##       * **Dry Kiln-Baked Mould:** molten `1085°C` bronze fills cleanly (`bronze_cast_flawless = true`,
##         `steam_cells == 0`, `blowout_cells == 0`, `casting_grade_bp >= 9600`).
##       * **Negative Control (`mould_steam_blowout_ruin`):** pouring `1085°C` bronze into a damp unbaked
##         terracotta mould flash-vaporizes trapped water in live `MatterSim` (`steam_cells > 0`,
##         `blowout_cells > 0`), exploding the investment mould & ruining the bronze statue!
##   - Civic Triumphal Equestrian Monuments & Fraud Audits (`NobleDynastySim` + `ChivalricOrderSim` + `TrialSim` + `NoticeFeed` + `$i64` `ItemLedger`):
##       * Unveiling a flawless **Gilded-Bronze Equestrian Monument** in the capital plaza lifts live
##         `NobleDynastySim` prestige by exact **`+2200 bp`** & live `ChivalricOrderSim` renown (`honor_bp`)
##         by exact **`+1200 bp`**, minting promoted `$i64` `ItemLedger` **Lost-Wax Equestrian Monument Charter**
##         & **Royal Master-Sculptor Patent** (`0 cp` exact copper conservation!).
##       * **Negative Control — Hollow Plaster-Core Bronze Fraud (`plaster_core_statue_fraud`):** disguising
##         a cheap painted plaster-and-lead cast as solid 88/12 statuary bronze fails the Guild Acoustic Ring
##         & Drill-Core Assay -> statue broken up, prosecuted via live `TrialSim` (**`440 cp`** Guild fraud fine!),
##         and `NoticeFeed` Civic Guild Proclamation!
##       * **Negative Control — Stolen Quarry-Monolith Fraud (`stolen_quarry_monolith_fraud`):** carving or
##         presenting an unchartered stolen quarry block triggers live `TrialSim` prosecution & confiscation!
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation (`0` leakage),
##     lossless `$i64` `export_state_dict()` / `import_state_dict()` & `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`/`save`/`load`.

const SCHEMA_FORMAT := "realm-sculptors-foundry/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Thermal, Precision, Alloy & Prestige Fixed-Point Constants (deci-°C `dc`, basis points `bp`, copper pence `cp`)
const FREEZE_FISSURE_MAX_DC := 0                  # < 0.0°C winter freeze cracks water-saturated marble!
const POINTING_MIN_PRECISION_BP := 9600           # >= 96.00% calibrated brass Pointing-Machine precision!
const BRONZE_POUR_TARGET_DC := 10850              # 1085.0°C 88/12 Cu-Sn Statuary Bronze melt & pour heat!
const BRONZE_POUR_MIN_DC := 10200                 # 1020.0°C lower liquidus casting limit for thin bronze drapery
const BRONZE_FLAWLESS_MIN_GRADE_BP := 9600        # >= 96.00% casting surface fidelity on dry baked mould!
const STATUARY_BRONZE_CU_BP := 8800               # 88.00% Copper (Cu)
const STATUARY_BRONZE_SN_BP := 1200               # 12.00% Tin (Sn)
const ACOUSTIC_BRONZE_MIN_HZ := 420               # Crisp bell-like bronze acoustic ring >= 420 Hz
const ACOUSTIC_PLASTER_MAX_HZ := 95               # Dull plaster-core thud <= 95 Hz

const CATHEDRAL_PORTAL_PRESTIGE_BP := 1500        # +1500 bp Cathedral Wonder prestige for marble portal jamb-statues!
const DYNASTY_MONUMENT_PRESTIGE_BP := 2200        # +2200 bp NobleDynastySim prestige for Gilded-Bronze Equestrian Monument!
const CHIVALRY_MONUMENT_RENOWN_BP := 1200         # +1200 bp ChivalricOrderSim renown (`honor_bp`) for Equestrian Monument!

## Exact Integer Copper Economy Constants (`0 cp` conservation drift!)
const QUARRY_WEDGE_LABOR_CP := 48                 # Quarrymen & iron plug-and-feather wedge splitting per monolith
const FROST_FISSURE_LOSS_CP := 35                 # Shattered block clearing & broken wedge recovery cost
const CARVING_STUDIO_COST_CP := 65                # Pointing-frame calibration, chisels & studio labor
const FOUNDRY_CAST_COST_CP := 115                 # Clay core, virgin beeswax, terracotta investment, charcoal & bronze pour
const PLASTER_FAKE_COST_CP := 32                  # Cheap gypsum plaster, lead ballast & bronze paint (fraudulent cast!)
const MONUMENT_UNVEIL_RIGGING_CP := 90            # Triumphal plinth crane, gilding leaf & crimson ceremonial drapes
const CATHEDRAL_PORTAL_FEE_CP := 420              # Cathedral Fabric commission payout for carved marble portal jamb-statues
const EQUESTRIAN_COMMISSION_FEE_CP := 680         # Crown & Dynasty civic commission payout for Gilded-Bronze Equestrian Monument
const MASTER_PATENT_SEAL_FEE_CP := 75             # Royal Master-Sculptor Patent seal & assay stamp fee
const CERTIFIED_ASSAY_BONUS_CP := 180             # Civic Guild hallmark honorarium for verified solid 88/12 bronze
const PLASTER_FRAUD_FINE_CP := 440                # Exact 440 cp TrialSim Guild fraud fine for hollow plaster-core bronze fraud!
const STOLEN_MONOLITH_FINE_CP := 320              # Exact 320 cp TrialSim quarry theft fine for stolen monoliths!

## High-Bit Positive 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding!
const SITE_ID_TAG := 0x58 << 56
const MONOLITH_ID_TAG := 0x59 << 56
const STATUE_ID_TAG := 0x5A << 56
const CASTING_ID_TAG := 0x5B << 56
const MONUMENT_ID_TAG := 0x5C << 56
const ASSAY_ID_TAG := 0x5D << 56

## Exact 5 Canonical Slot-Scoped CommandOps (registered via CommandOps.register; never edits command_ops.gd)
const SCULPTOR_COMMANDS := [
	[&"sculptor_quarry_marble",        CommandOps.Route.SIM,
		["site_id", "marble_variety", "monolith_count", "use_iron_wedges"],
		{"site_id": TYPE_INT, "marble_variety": TYPE_STRING, "monolith_count": TYPE_INT, "use_iron_wedges": TYPE_BOOL}],
	[&"sculptor_carve_pointing_statue", CommandOps.Route.SIM,
		["site_id", "monolith_id", "statue_kind", "use_pointing_frame", "cathedral_id"],
		{"site_id": TYPE_INT, "monolith_id": TYPE_INT, "statue_kind": TYPE_STRING, "use_pointing_frame": TYPE_BOOL, "cathedral_id": TYPE_INT}],
	[&"sculptor_pour_lost_wax_bronze", CommandOps.Route.SIM,
		["site_id", "alloy_kind", "mould_baked_dry", "pour_temp_dc", "use_virgin_beeswax"],
		{"site_id": TYPE_INT, "alloy_kind": TYPE_STRING, "mould_baked_dry": TYPE_BOOL, "pour_temp_dc": TYPE_INT, "use_virgin_beeswax": TYPE_BOOL}],
	[&"sculptor_unveil_civic_monument", CommandOps.Route.SIM,
		["site_id", "casting_id", "plaza_name", "dynasty_house_id", "chivalric_slot"],
		{"site_id": TYPE_INT, "casting_id": TYPE_INT, "plaza_name": TYPE_STRING, "dynasty_house_id": TYPE_INT, "chivalric_slot": TYPE_INT}],
	[&"sculptor_assay_bronze_core",    CommandOps.Route.SIM,
		["site_id", "casting_id", "inspector_action"],
		{"site_id": TYPE_INT, "casting_id": TYPE_INT, "inspector_action": TYPE_STRING}],
]

## Canonical Medieval Monumental Marble Varieties anchored across Chronicle Mountain Quarries
const MARBLE_VARIETIES: Array[String] = [
	"carrara_statuary_white",
	"verde_antico_serpentine",
	"porphyry_imperial_purple",
]

const MARBLE_SPECS := {
	"carrara_statuary_white": {
		"id": "carrara_statuary_white",
		"title": "Carrara Statuary White Marble",
		"grain_bp": 9850,
		"hardness_bp": 7400,
		"base_value_cp": 290,
		"precision_bonus_bp": 180,
		"porosity_bp": 4200,
	},
	"verde_antico_serpentine": {
		"id": "verde_antico_serpentine",
		"title": "Verde Antico Serpentine Marble",
		"grain_bp": 9450,
		"hardness_bp": 8200,
		"base_value_cp": 340,
		"precision_bonus_bp": 110,
		"porosity_bp": 3400,
	},
	"porphyry_imperial_purple": {
		"id": "porphyry_imperial_purple",
		"title": "Imperial Purple Porphyry",
		"grain_bp": 9700,
		"hardness_bp": 9500,
		"base_value_cp": 460,
		"precision_bonus_bp": 140,
		"porosity_bp": 2900,
	},
}

const VALID_STATUE_KINDS: Array[String] = [
	"cathedral_portal_jamb_statues",
	"heroic_knight_marble_effigy",
	"triumphal_plinth_relief",
]

const STATUE_SPECS := {
	"cathedral_portal_jamb_statues": {
		"id": "cathedral_portal_jamb_statues",
		"title": "Cathedral West-Portal Marble Jamb-Statues",
		"cathedral_prestige_bp": CATHEDRAL_PORTAL_PRESTIGE_BP,
		"commission_fee_cp": CATHEDRAL_PORTAL_FEE_CP,
	},
	"heroic_knight_marble_effigy": {
		"id": "heroic_knight_marble_effigy",
		"title": "Heroic Armored Knight Marble Effigy",
		"cathedral_prestige_bp": 900,
		"commission_fee_cp": 340,
	},
	"triumphal_plinth_relief": {
		"id": "triumphal_plinth_relief",
		"title": "Imperial Porphyry Triumphal Plinth Relief",
		"cathedral_prestige_bp": 750,
		"commission_fee_cp": 310,
	},
}

const VALID_ALLOY_KINDS: Array[String] = [
	"statuary_bronze_88_12",
	"hollow_plaster_lead",
]

const VALID_INSPECTOR_ACTIONS: Array[String] = [
	"guild_acoustic_drill_assay",
	"crown_master_patent_seal",
	"quarry_monolith_theft_audit",
]

## Authoritative Pure-Integer Simulation State (ZERO floats! Losslessly persisted via export_state_dict)
var world_seed: int = 9401
var current_tick: int = 1440 * 42
var current_year: int = 126
var current_day: int = 42

var next_site_seq: int = 1
var next_monolith_seq: int = 1
var next_statue_seq: int = 1
var next_casting_seq: int = 1
var next_monument_seq: int = 1
var next_assay_seq: int = 1
var next_event_seq: int = 1

## Exact Zero-Drift Copper Conservation Ledgers (`cp`)
var vendor_sink_cp: int = 0
var guild_fraud_treasury_cp: int = 0
var crown_patent_treasury_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"site_count": 0,
}

var sites: Dictionary = {}                    # int ($i64) site_id -> Quarry / Atelier / Foundry / Triumphal Plaza
var site_order: Array[int] = []               # Deterministic ordered site IDs bound to Chronicle settlements
var monoliths: Dictionary = {}                # int ($i64) monolith_id -> Quarried Marble Monolith Record
var carved_statues: Dictionary = {}           # int ($i64) statue_id -> Pointing-Machine Marble Statue Record
var bronze_castings: Dictionary = {}          # int ($i64) casting_id -> Lost-Wax Bronze / Plaster Fraud Casting Record
var civic_monuments: Dictionary = {}          # int ($i64) monument_id -> Unveiled Civic Gilded-Bronze Monument Record
var assay_records: Dictionary = {}            # int ($i64) assay_id -> Guild Acoustic Ring & Drill-Core Assay Record
var slots: Dictionary = {}                    # int player_slot -> Strictly Isolated Per-Slot Master Sculptor State
var fraud_docket: Array[Dictionary] = []
var hazard_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Non-Owning Live Cross-Subsystem References (re-attached at runtime; never serialized directly)
var weather_sim: WeatherClimateSim = null
var mining_sim: MiningFoundrySim = null
var chandlers_sim: ChandlersPerfumerySim = null
var cathedral_sim: CathedralMegaprojectSim = null
var dynasty_sim: NobleDynastySim = null
var chivalry_sim: ChivalricOrderSim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null


func _init(p_world_seed: int = 9401, p_tick: int = 1440 * 42, p_year: int = 126) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in SCULPTOR_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


# ===================================================================== Live Cross-Subsystem Attachments

func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_mining_sim(sim: MiningFoundrySim) -> void:
	mining_sim = sim


func attach_chandlers_sim(sim: ChandlersPerfumerySim) -> void:
	chandlers_sim = sim


func attach_cathedral_sim(sim: CathedralMegaprojectSim) -> void:
	cathedral_sim = sim


func attach_dynasty_sim(sim: NobleDynastySim) -> void:
	dynasty_sim = sim


func attach_chivalry_sim(sim: ChivalricOrderSim) -> void:
	chivalry_sim = sim


func attach_trial_sim(sim: TrialSim) -> void:
	trial_sim = sim
	if notice_feed != null and trial_sim != null and trial_sim.notice_feed == null:
		trial_sim.notice_feed = notice_feed


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
		if trial_sim != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


## GameSession subsystem slot fan-out hooks (`PlayerSlots` integration, ZERO player singletons!)
func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	if not slots.has(slot):
		join_slot(slot, person_id, "MasterSculptor_%d" % slot)
	else:
		(slots[slot] as Dictionary)["active"] = true
		if person_id != 0:
			(slots[slot] as Dictionary)["person_id"] = person_id


func on_leave_slot(slot: int) -> void:
	if slots.has(slot):
		(slots[slot] as Dictionary)["active"] = false


# ===================================================================== Pure Integer Helpers & Lossless $i64 Allocators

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


func _alloc_id64(tag: int, ent: int, stream: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, ent, stream, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_site_id(settlement_id: int) -> int:
	var seq := next_site_seq
	next_site_seq += 1
	return _alloc_id64(SITE_ID_TAG, settlement_id ^ (seq * 4099), RealmRng.STREAM_WG_RESOURCES, seq)


func _alloc_monolith_id(slot_id: int, site_id: int) -> int:
	var seq := next_monolith_seq
	next_monolith_seq += 1
	return _alloc_id64(MONOLITH_ID_TAG, site_id ^ (slot_id * 65537 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_statue_id(slot_id: int, monolith_id: int) -> int:
	var seq := next_statue_seq
	next_statue_seq += 1
	return _alloc_id64(STATUE_ID_TAG, monolith_id ^ (slot_id * 131071 + seq), RealmRng.STREAM_CRF_PROFILE, seq)


func _alloc_casting_id(slot_id: int, site_id: int) -> int:
	var seq := next_casting_seq
	next_casting_seq += 1
	return _alloc_id64(CASTING_ID_TAG, site_id ^ (slot_id * 99991 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_monument_id(slot_id: int, casting_id: int) -> int:
	var seq := next_monument_seq
	next_monument_seq += 1
	return _alloc_id64(MONUMENT_ID_TAG, casting_id ^ (slot_id * 262139 + seq), RealmRng.STREAM_POL_ADMIN, seq)


func _alloc_assay_id(slot_id: int, ref_id: int) -> int:
	var seq := next_assay_seq
	next_assay_seq += 1
	return _alloc_id64(ASSAY_ID_TAG, ref_id ^ (slot_id * 524287 + seq), RealmRng.STREAM_POL_JUSTICE, seq)


# ===================================================================== Player Slot Lifecycle & Exact Zero-Drift Accounting

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 5200,
	culture_id: String = "imperial"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "MasterSculptor_%d" % player_slot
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
		"iron_wedges_stock": 18,
		"bronze_ingot_stock": 14,
		"virgin_beeswax_lbs": 16,
		"monolith_ids": [],                     # Array[int] ($i64)
		"statue_ids": [],                       # Array[int] ($i64)
		"casting_ids": [],                      # Array[int] ($i64)
		"monument_ids": [],                     # Array[int] ($i64)
		"assay_ids": [],                        # Array[int] ($i64)
		"quarry_deed_item_id": 0,               # Promoted $i64 ItemLedger: Carrara Quarry Monolith Deed
		"monument_charter_item_id": 0,          # Promoted $i64 ItemLedger: Lost-Wax Equestrian Monument Charter
		"master_patent_item_id": 0,             # Promoted $i64 ItemLedger: Royal Master-Sculptor Patent
		"promoted_ledger_ids": [],              # All promoted $i64 ItemLedger IDs owned by slot
		"monoliths_extracted": 0,
		"frost_fissure_splits": 0,
		"statues_carved": 0,
		"cathedral_prestige_earned_bp": 0,
		"flawless_bronze_casts": 0,
		"steam_blowout_ruins": 0,
		"monuments_unveiled": 0,
		"dynasty_prestige_earned_bp": 0,
		"chivalry_renown_earned_bp": 0,
		"fraud_convictions": 0,
		"statues_broken_up": 0,
		"fines_paid_cp": 0,
		"patent_fees_paid_cp": 0,
		"vendor_spent_cp": 0,
		"gross_revenue_cp": 0,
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


func slot_hash(player_slot: int) -> String:
	if not slots.has(player_slot):
		return ""
	return RealmRng.hash_variant(slots[player_slot])


func get_site(site_id: int) -> Dictionary:
	if not sites.has(site_id):
		return {}
	return (sites[site_id] as Dictionary).duplicate(true)


func list_site_ids() -> Array[int]:
	return site_order.duplicate()


func get_monolith(monolith_id: int) -> Dictionary:
	if not monoliths.has(monolith_id):
		return {}
	return (monoliths[monolith_id] as Dictionary).duplicate(true)


func get_casting(casting_id: int) -> Dictionary:
	if not bronze_castings.has(casting_id):
		return {}
	return (bronze_castings[casting_id] as Dictionary).duplicate(true)


func get_monument(monument_id: int) -> Dictionary:
	if not civic_monuments.has(monument_id):
		return {}
	return (civic_monuments[monument_id] as Dictionary).duplicate(true)


## Verifies exact 0-cp-drift copper conservation across ALL player slots, vendor sinks,
## Guild fraud fines, Crown patent fees, and commission revenues!
func verify_accounting_balance() -> Dictionary:
	var init_sum := 0
	var cur_sum := 0
	var slot_vendor := 0
	var slot_fines := 0
	var slot_patents := 0
	var slot_rev := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		init_sum += int(st.get("initial_coin_cp", 0))
		cur_sum += int(st.get("coin_cp", 0))
		slot_vendor += int(st.get("vendor_spent_cp", 0))
		slot_fines += int(st.get("fines_paid_cp", 0))
		slot_patents += int(st.get("patent_fees_paid_cp", 0))
		slot_rev += int(st.get("gross_revenue_cp", 0))

	var accounted_end := cur_sum + vendor_sink_cp + guild_fraud_treasury_cp + crown_patent_treasury_cp - total_gross_revenue_cp
	var drift_cp := accounted_end - init_sum
	var ledger_match := (
		slot_vendor == vendor_sink_cp
		and slot_fines == guild_fraud_treasury_cp
		and slot_patents == crown_patent_treasury_cp
		and slot_rev == total_gross_revenue_cp
	)
	return {
		"ok": drift_cp == 0 and ledger_match,
		"drift_cp": drift_cp,
		"initial_coin_cp": init_sum,
		"current_slot_coin_cp": cur_sum,
		"vendor_sink_cp": vendor_sink_cp,
		"guild_fraud_treasury_cp": guild_fraud_treasury_cp,
		"crown_patent_treasury_cp": crown_patent_treasury_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"ledger_match": ledger_match,
	}


# ===================================================================== CommandBus / GameCommand Dispatch

func execute_command(
	cmd: GameCommand,
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_ctx: Dictionary = {}
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var why := CommandOps.check_args(cmd.op, cmd.args)
	if why != "":
		return {"ok": false, "error": why}
	return submit_command(cmd.slot, cmd.op, cmd.args, p_ledger, p_weather, p_ctx)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary,
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_ctx: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var why := CommandOps.check_args(op, args)
	if why != "":
		return {"ok": false, "error": why}

	var st: Dictionary = slots[player_slot]
	st["command_seq"] = int(st.get("command_seq", 0)) + 1

	match op:
		&"sculptor_quarry_marble":
			return quarry_marble(
				player_slot,
				int(args["site_id"]),
				String(args["marble_variety"]),
				int(args["monolith_count"]),
				bool(args["use_iron_wedges"]),
				p_weather,
				p_ctx.get("mining_sim", mining_sim),
				p_ledger,
				bool(args.get("water_saturated", false)),
				bool(args.get("stolen_monolith", false))
			)
		&"sculptor_carve_pointing_statue":
			return carve_pointing_statue(
				player_slot,
				int(args["site_id"]),
				int(args["monolith_id"]),
				String(args["statue_kind"]),
				bool(args["use_pointing_frame"]),
				int(args["cathedral_id"]),
				p_ctx.get("cathedral_sim", cathedral_sim),
				p_ledger
			)
		&"sculptor_pour_lost_wax_bronze":
			return pour_lost_wax_bronze(
				player_slot,
				int(args["site_id"]),
				String(args["alloy_kind"]),
				bool(args["mould_baked_dry"]),
				int(args["pour_temp_dc"]),
				bool(args["use_virgin_beeswax"]),
				p_ctx.get("mining_sim", mining_sim),
				p_ctx.get("chandlers_sim", chandlers_sim),
				p_ledger
			)
		&"sculptor_unveil_civic_monument":
			return unveil_civic_monument(
				player_slot,
				int(args["site_id"]),
				int(args["casting_id"]),
				String(args["plaza_name"]),
				int(args["dynasty_house_id"]),
				int(args["chivalric_slot"]),
				p_ctx.get("dynasty_sim", dynasty_sim),
				p_ctx.get("chivalry_sim", chivalry_sim),
				p_ledger
			)
		&"sculptor_assay_bronze_core":
			return assay_bronze_core(
				player_slot,
				int(args["site_id"]),
				int(args["casting_id"]),
				String(args["inspector_action"]),
				p_ctx.get("trial_sim", trial_sim),
				p_ledger,
				int(args.get("monolith_id", 0))
			)
		_:
			return {"ok": false, "error": "unknown_sculptor_op:%s" % String(op)}


# ===================================================================== 1. Live C++ Chronicle Anchoring & Marble Variety Binding

## Anchors mountain marble quarries (`carrara_statuary_white`, `verde_antico_serpentine`,
## `porphyry_imperial_purple`), master pointing studios, bronze foundries & capital triumphal
## plazas across real C++ Chronicle realms with 100% Rule-of-Tincture Sculptors' Guild banners!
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

	var raw_setls: Array[Dictionary] = []
	if chronicle.has_method(&"get_settlements"):
		var sv_arr: Variant = chronicle.call(&"get_settlements")
		if sv_arr is Array:
			for sv in (sv_arr as Array):
				if sv is Dictionary:
					raw_setls.append(sv as Dictionary)
	if raw_setls.is_empty():
		return {"ok": false, "error": "chronicle_no_settlements"}

	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := 0 if int(a.get("ruined", 0)) > 0 else 1
		var rb := 0 if int(b.get("ruined", 0)) > 0 else 1
		if ra != rb:
			return ra > rb
		var pa := int(a.get("population", 0))
		var pb := int(b.get("population", 0))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	var realms_by_id := {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					realms_by_id[int((rv as Dictionary).get("id", 0))] = rv

	var c_hash := ""
	if chronicle.has_method(&"state_hash"):
		c_hash = str(chronicle.call(&"state_hash"))

	sites.clear()
	site_order.clear()

	var archetypes: Array[String] = [
		"mountain_marble_quarry",
		"sculptor_pointing_atelier",
		"lost_wax_bronze_foundry",
		"capital_triumphal_plaza",
	]
	var suffix_map := {
		"mountain_marble_quarry": "High Mountain Marble Quarry",
		"sculptor_pointing_atelier": "Master Sculptors' Pointing Atelier",
		"lost_wax_bronze_foundry": "Lost-Wax Bronze Casting Foundry",
		"capital_triumphal_plaza": "Royal Triumphal Civic Plaza",
	}

	var take := mini(6, raw_setls.size())
	for i in range(take):
		var sdict: Dictionary = raw_setls[i]
		var sid := int(sdict.get("id", 200 + i))
		var sname := String(sdict.get("name", "Carrara_%d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Carrara_%d" % (i + 1)
		var realm_id := int(sdict.get("owner", sdict.get("realm", 0)))
		var rdict: Dictionary = realms_by_id.get(realm_id, {})
		var realm_name := String(rdict.get("name", "Imperial Crown Realm"))
		var culture_id := "imperial"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				culture_id = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var stone_price_idx_bp := BPS_MAX
		if chronicle.has_method(&"prices"):
			var pmap: Variant = chronicle.call(&"prices", sid)
			if pmap is Dictionary and (pmap as Dictionary).get("goods") is Array:
				for gv in ((pmap as Dictionary)["goods"] as Array):
					if gv is Dictionary:
						var gd: Dictionary = gv
						var gname := String(gd.get("name", gd.get("id", ""))).to_lower()
						var ir_v: Variant = gd.get("index_ratio", 1.0)
						if (ir_v is float or ir_v is int) and not (ir_v is bool) and is_finite(float(ir_v)):
							if gname.contains("stone") or gname.contains("copper") or gname.contains("iron") or gname.contains("metal"):
								stone_price_idx_bp = clampi(int(round(float(ir_v) * 10000.0)), 7800, 18500)

		var kind: String = archetypes[i % archetypes.size()]
		var marble_vein: String = MARBLE_VARIETIES[i % MARBLE_VARIETIES.size()]
		var site_id := _alloc_site_id(sid)
		var guild_arms := HeraldryGenerator.generate_arms(world_seed, sid ^ (i * 113 + 9419), culture_id, {
			"entity_name": "%s Master Sculptors' Guild" % sname,
			"preferred_charge": "tower" if kind == "mountain_marble_quarry" else ("anvil" if kind == "lost_wax_bronze_foundry" else ("lion" if kind == "capital_triumphal_plaza" else "crown")),
			"data_dir": data_dir,
		})
		var arms_check := HeraldryGenerator.validate_arms(guild_arms)

		sites[site_id] = {
			"site_id": site_id,
			"site_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"site_kind": kind,
			"site_title": "%s %s" % [sname, String(suffix_map[kind])],
			"primary_marble_variety": marble_vein,
			"available_varieties": MARBLE_VARIETIES.duplicate(),
			"has_marble_quarry": true,
			"has_pointing_studio": true,
			"has_lost_wax_foundry": true,
			"has_civic_plaza": true,
			"price_index_bp": stone_price_idx_bp,
			"guild_arms": guild_arms,
			"guild_blazon": String(guild_arms.get("blazon", "")),
			"guild_arms_hash": String(guild_arms.get("arms_hash", "")),
			"guild_rot_ok": bool(arms_check.get("rule_of_tincture_ok", false)),
			"total_monoliths_quarried": 0,
			"total_statues_carved": 0,
			"total_bronze_casts": 0,
			"total_monuments_unveiled": 0,
			"total_fraud_convictions": 0,
		}
		site_order.append(site_id)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"site_count": site_order.size(),
	}
	return {
		"ok": true,
		"site_count": site_order.size(),
		"site_ids": site_order.duplicate(),
		"chronicle_state_hash": c_hash,
	}


# ===================================================================== 2. Live C++ MatterSim Lost-Wax 1085°C Bronze Casting Probe

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a LIVE C++ `MatterSim` `1085°C` 88/12 Cu-Sn Statuary Bronze Lost-Wax Pour Probe!
##   - `mould_baked_dry == true`: kiln-baked terracotta investment mould (`0` trapped water) accepts
##     live `1085°C` `molten_statuary_bronze` cleanly -> `steam_cells == 0`, `blowout_cells == 0`,
##     `bronze_cast_flawless = true`, `casting_grade_bp >= 9600`!
##   - `mould_baked_dry == false`: damp unbaked terracotta mould holds trapped pockets of canonical
##     `water` (`boil: 100°C -> steam`) along the inner investment wall! Pouring `1085°C` bronze
##     flash-vaporizes trapped water in live `MatterSim` (`peak_steam_cells > 0`, `cumulative_steam_cells > 0`)
##     and blows out brittle `damp_terracotta` cells into `rubble` (`blowout_cells > 0`) ->
##     **`mould_steam_blowout_ruin = true`**!
static func run_lost_wax_bronze_matter_probe(
	mould_baked_dry: bool,
	pour_temp_dc: int = BRONZE_POUR_TARGET_DC
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var pour_c := clampf(float(pour_temp_dc) / 10.0, 650.0, 1280.0)
	var size := Vector3i(14, 14, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	# Calibrate canonical water & steam so steam-blowout physics runs briskly and visibly inside 20 steps
	if reg.rows.has("water"):
		(reg.rows["water"] as Dictionary)["heat_capacity"] = 0.9
		(reg.rows["water"] as Dictionary)["conductivity"] = 5.5
		(reg.rows["water"] as Dictionary)["boil"] = 100.0
		(reg.rows["water"] as Dictionary)["boil_into"] = "steam"
	if reg.rows.has("steam"):
		(reg.rows["steam"] as Dictionary)["lifetime"] = 8.0
		(reg.rows["steam"] as Dictionary)["condense"] = 40.0

	if not reg.rows.has("baked_terracotta") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["baked_terracotta"] = {
			"name": "baked_terracotta",
			"phase": "solid",
			"density": 2.0,
			"heat_capacity": 1.6,
			"conductivity": 0.45,
			"hardness": 0.9,
			"resist": 0.95,
		}
		reg.order.append("baked_terracotta")
		reg.meta["baked_terracotta"] = {
			"source": "sculptor_foundry_probe", "school": "", "doc": "Kiln-baked dry terracotta investment mould",
			"shade_groups": ["stone"], "shade_custom": "", "shade_token": "", "role_tags": [],
		}

	if not reg.rows.has("damp_terracotta") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["damp_terracotta"] = {
			"name": "damp_terracotta",
			"phase": "solid",
			"density": 2.1,
			"heat_capacity": 0.85,
			"conductivity": 3.8,
			"brittle": 0.95,
			"melt": 165.0,
			"melt_into": "rubble",
			"shatter_into": "rubble",
		}
		reg.order.append("damp_terracotta")
		reg.meta["damp_terracotta"] = {
			"source": "sculptor_foundry_probe", "school": "", "doc": "Damp unbaked terracotta investment mould prone to steam blowout",
			"shade_groups": ["dirt"], "shade_custom": "", "shade_token": "", "role_tags": [],
		}

	if not reg.rows.has("cast_statuary_bronze") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["cast_statuary_bronze"] = {
			"name": "cast_statuary_bronze",
			"phase": "solid",
			"density": 8.8,
			"heat_capacity": 0.45,
			"conductivity": 6.4,
			"melt": 1005.0,
			"melt_into": "molten_statuary_bronze",
			"glow_temp": 550.0,
		}
		reg.order.append("cast_statuary_bronze")
		reg.meta["cast_statuary_bronze"] = {
			"source": "sculptor_foundry_probe", "school": "", "doc": "Solidified 88/12 Cu-Sn statuary bronze casting",
			"shade_groups": ["iron"], "shade_custom": "", "shade_token": "", "role_tags": [],
		}

	if not reg.rows.has("molten_statuary_bronze") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["molten_statuary_bronze"] = {
			"name": "molten_statuary_bronze",
			"phase": "liquid",
			"density": 8.8,
			"viscosity": 0.25,
			"heat_capacity": 0.75,
			"conductivity": 6.8,
			"spawn_temp": pour_c,
			"emit_temp": pour_c,
			"freeze": 910.0,
			"freeze_into": "cast_statuary_bronze",
			"glow_temp": 580.0,
			"emission": 2.4,
		}
		reg.order.append("molten_statuary_bronze")
		reg.meta["molten_statuary_bronze"] = {
			"source": "sculptor_foundry_probe", "school": "", "doc": "1085°C molten 88/12 Cu-Sn statuary bronze pour",
			"shade_groups": [], "shade_custom": "hot", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 24.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_water := int(mids.get("water", 9))
	var id_steam := int(mids.get("steam", 11))
	var id_rubble := int(mids.get("rubble", 19))
	var id_baked_tc := int(mids.get("baked_terracotta", id_stone))
	var id_damp_tc := int(mids.get("damp_terracotta", id_stone))
	var id_molten_bz := int(mids.get("molten_statuary_bronze", int(mids.get("lava", 12))))
	var id_cast_bz := int(mids.get("cast_statuary_bronze", int(mids.get("iron", 7))))

	# 1. Subterranean stone casting pit bed & outer retaining walls (x=1..12, y=0..8, z=1..12)
	msim.call(&"paint_box", Vector3i(1, 0, 1), Vector3i(12, 1, 12), id_stone, true)
	# 2. Terracotta investment mould casing (x=3..10, y=2..8, z=3..10)
	var wall_mat := id_baked_tc if mould_baked_dry else id_damp_tc
	msim.call(&"paint_box", Vector3i(3, 2, 3), Vector3i(10, 8, 10), wall_mat, true)
	# Open top pouring riser / vent chimney above mould (x=5..8, y=8..12, z=5..8)
	msim.call(&"paint_box", Vector3i(5, 8, 5), Vector3i(8, 12, 8), 0, true)

	# 3. Pouring cavity filled with 1085°C molten 88/12 statuary bronze (x=5..8, y=3..7, z=5..8)
	#    wrapped around an inner kiln-baked fireclay core (x=6..7, y=4..6, z=6..7) — genuine hollow lost-wax cast!
	msim.call(&"paint_box", Vector3i(5, 3, 5), Vector3i(8, 7, 8), id_molten_bz, false)
	msim.call(&"paint_box", Vector3i(6, 4, 6), Vector3i(7, 6, 7), id_baked_tc, true)

	var bronze_cavity_coords: Array[Vector3i] = []
	for x in range(5, 9):
		for y in range(3, 8):
			for z in range(5, 9):
				var is_core := (x >= 6 and x <= 7 and y >= 4 and y <= 6 and z >= 6 and z <= 7)
				if is_core:
					msim.call(&"set_temperature", Vector3i(x, y, z), 260.0 if mould_baked_dry else 30.0)
				else:
					bronze_cavity_coords.append(Vector3i(x, y, z))
					msim.call(&"set_temperature", Vector3i(x, y, z), pour_c)

	# 4. In a DRY kiln-baked mould: warm pre-baked terracotta (~240°C), ZERO water pockets!
	#    In a DAMP unbaked mould: cold damp clay (22°C) containing trapped canonical `water` pockets
	#    right along the inner mould faces touching the 1085°C molten bronze!
	var initial_water_pockets := 0
	var damp_wall_coords: Array[Vector3i] = []
	for x in range(3, 11):
		for y in range(2, 9):
			for z in range(3, 11):
				var in_cav := (x >= 5 and x <= 8 and y >= 3 and y <= 7 and z >= 5 and z <= 8)
				var in_top := (x >= 5 and x <= 8 and y >= 8 and z >= 5 and z <= 8)
				if in_cav or in_top:
					continue
				var p := Vector3i(x, y, z)
				if mould_baked_dry:
					msim.call(&"set_temperature", p, 240.0)
				else:
					var is_inner_seam := (
						(y >= 3 and y <= 7) and (
							((x == 4 or x == 9) and z >= 5 and z <= 8)
							or ((z == 4 or z == 9) and x >= 5 and x <= 8)
						)
					)
					if is_inner_seam:
						msim.call(&"set_cell", p, id_water, false)
						msim.call(&"set_temperature", p, 24.0)
						initial_water_pockets += 1
					else:
						msim.call(&"set_temperature", p, 22.0)
						damp_wall_coords.append(p)

	var thermal_curve_dc: Array[int] = []
	var steam_curve: Array[int] = []
	var blowout_curve: Array[int] = []
	var peak_temp_c := pour_c
	var final_temp_c := pour_c
	var peak_steam_cells := 0
	var cumulative_steam_cells := 0
	var final_blowout_cells := 0

	var steps := 20
	for _s in range(steps):
		msim.call(&"step", 0.05)
		var cav_sum := 0.0
		var cav_n := 0
		var step_peak := 24.0
		for p: Vector3i in bronze_cavity_coords:
			var tc := float(msim.call(&"get_temperature", p))
			if is_finite(tc):
				cav_sum += tc
				cav_n += 1
				if tc > step_peak:
					step_peak = tc
		var avg_c := (cav_sum / float(cav_n)) if cav_n > 0 else final_temp_c
		final_temp_c = avg_c
		if step_peak > peak_temp_c:
			peak_temp_c = step_peak

		var step_steam := 0
		var step_rubble := 0
		for x in range(2, 12):
			for y in range(2, 13):
				for z in range(2, 12):
					var cid := int(msim.call(&"get_cell", Vector3i(x, y, z)))
					if cid == id_steam:
						step_steam += 1
					elif cid == id_rubble:
						step_rubble += 1

		if step_steam > peak_steam_cells:
			peak_steam_cells = step_steam
		cumulative_steam_cells += step_steam
		final_blowout_cells = maxi(final_blowout_cells, step_rubble)
		thermal_curve_dc.append(int(round(avg_c * 10.0)))
		steam_curve.append(step_steam)
		blowout_curve.append(step_rubble)

	var bronze_filled := 0
	for p: Vector3i in bronze_cavity_coords:
		var cid := int(msim.call(&"get_cell", p))
		if cid == id_molten_bz or cid == id_cast_bz:
			bronze_filled += 1

	var peak_dc := int(round(peak_temp_c * 10.0))
	var final_dc := int(round(final_temp_c * 10.0))
	@warning_ignore("integer_division")
	var fill_ratio_bp := (bronze_filled * BPS_MAX) / maxi(1, bronze_cavity_coords.size())

	var steam_blowout := (not mould_baked_dry) and (peak_steam_cells > 0 or final_blowout_cells > 0)
	var pour_hot_enough := peak_dc >= BRONZE_POUR_MIN_DC
	var flawless := mould_baked_dry and pour_hot_enough and (peak_steam_cells == 0) and (final_blowout_cells == 0) and (fill_ratio_bp >= 9000)

	var grade_bp := 0
	if flawless:
		grade_bp = clampi(9650 + mini(280, (peak_dc - BRONZE_POUR_MIN_DC) / 4), BRONZE_FLAWLESS_MIN_GRADE_BP, 9940)
	elif not steam_blowout and pour_hot_enough:
		grade_bp = clampi(fill_ratio_bp - 1200, 3000, 8200)

	return {
		"ok": true,
		"live_matter": true,
		"mould_baked_dry": mould_baked_dry,
		"pour_target_dc": pour_temp_dc,
		"peak_temp_dc": peak_dc,
		"final_temp_dc": final_dc,
		"initial_water_pockets": initial_water_pockets,
		"steam_cells": peak_steam_cells,
		"cumulative_steam_cells": cumulative_steam_cells,
		"blowout_cells": final_blowout_cells,
		"bronze_cavity_total": bronze_cavity_coords.size(),
		"bronze_filled_cells": bronze_filled,
		"fill_ratio_bp": fill_ratio_bp,
		"bronze_cast_flawless": flawless,
		"mould_steam_blowout_ruin": steam_blowout,
		"casting_grade_bp": grade_bp,
		"thermal_curve_dc": thermal_curve_dc,
		"steam_curve": steam_curve,
		"blowout_curve": blowout_curve,
	}


# ===================================================================== 3. Command 1: Carrara Marble Quarrying & Winter Frost-Fissure Guard

func quarry_marble(
	player_slot: int,
	site_id: int,
	marble_variety: String,
	monolith_count: int,
	use_iron_wedges: bool,
	p_weather: WeatherClimateSim = null,
	p_mining: MiningFoundrySim = null,
	p_ledger: ItemLedger = null,
	water_saturated: bool = false,
	stolen_monolith: bool = false
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if monolith_count <= 0 or monolith_count > 12:
		return {"ok": false, "error": "invalid_monolith_count"}

	var var_id := marble_variety.strip_edges().to_lower()
	if not MARBLE_SPECS.has(var_id):
		return {"ok": false, "error": "unknown_marble_variety:%s" % var_id}
	var mspec: Dictionary = MARBLE_SPECS[var_id]

	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_mining := p_mining if p_mining != null else mining_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var c_sid := int(site["chronicle_settlement_id"])

	# Inspect live WeatherClimateSim telemetry for sub-zero winter freeze & water saturation!
	var w_temp_dc := 145
	var w_season := "Spring"
	var w_state := "clear"
	var w_precip_bp := 0
	if eff_weather != null:
		var snap := eff_weather.get_snapshot()
		w_temp_dc = int(snap.get("ambient_temp_dc", 145))
		w_season = String(snap.get("season", "Spring"))
		w_state = String(snap.get("weather_state", "clear"))
		w_precip_bp = int(snap.get("precipitation_bps", 0))

	# Couple iron plug-and-feather quarry wedges to live MiningFoundrySim when attached!
	var mining_wedges_coupled := false
	var wedge_cost_discount_cp := 0
	if use_iron_wedges:
		if eff_mining != null and eff_mining.is_slot_active(player_slot):
			var msl := eff_mining.get_slot_state(player_slot)
			var raw_ore: Dictionary = msl.get("raw_ore_stock", {})
			var minted: Array = msl.get("minted_bullion_ids", [])
			if not minted.is_empty() or int(raw_ore.get("hematite_iron", 0)) > 0 or int(raw_ore.get("bog_iron", 0)) > 0:
				mining_wedges_coupled = true
				wedge_cost_discount_cp = 8 * monolith_count
		st["iron_wedges_stock"] = maxi(0, int(st.get("iron_wedges_stock", 0)) - monolith_count)

	var labor_cost_cp := 0 if stolen_monolith else maxi(12, monolith_count * QUARRY_WEDGE_LABOR_CP - wedge_cost_discount_cp)
	if int(st["coin_cp"]) < labor_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_quarry", "required_cp": labor_cost_cp}

	if labor_cost_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - labor_cost_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + labor_cost_cp
		vendor_sink_cp += labor_cost_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -labor_cost_cp)

	# NEGATIVE CONTROL: Quarrying water-saturated marble during sub-zero winter freeze -> `marble_frost_fissure_split`!
	var is_subzero := w_temp_dc < FREEZE_FISSURE_MAX_DC
	var seam_saturated := water_saturated or (w_precip_bp >= 4500 and is_subzero)
	if is_subzero and seam_saturated:
		var loss_cp := mini(int(st["coin_cp"]), FROST_FISSURE_LOSS_CP)
		st["coin_cp"] = int(st["coin_cp"]) - loss_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + loss_cp
		vendor_sink_cp += loss_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -loss_cp)
		st["frost_fissure_splits"] = int(st["frost_fissure_splits"]) + 1

		var mono_id := _alloc_monolith_id(player_slot, site_id)
		var mrec := {
			"monolith_id": mono_id,
			"owner_slot": player_slot,
			"site_id": site_id,
			"settlement_name": String(site["settlement_name"]),
			"marble_variety": var_id,
			"marble_title": String(mspec["title"]),
			"monolith_count": 0,
			"remaining_blocks": 0,
			"use_iron_wedges": use_iron_wedges,
			"mining_wedges_coupled": mining_wedges_coupled,
			"stolen_monolith": stolen_monolith,
			"water_saturated": true,
			"weather_temp_dc": w_temp_dc,
			"weather_season": w_season,
			"weather_state": w_state,
			"marble_frost_fissure_split": true,
			"hazard": "marble_frost_fissure_split",
			"grain_bp": 0,
			"labor_cost_cp": labor_cost_cp,
			"fissure_loss_cp": loss_cp,
			"deed_item_id": 0,
			"tick": current_tick,
		}
		monoliths[mono_id] = mrec
		(st["monolith_ids"] as Array).append(mono_id)

		_record_hazard(player_slot, site_id, "marble_frost_fissure_split", w_temp_dc,
			"Water-saturated %s monolith cracked at %d.%d°C winter freeze at %s (-%d cp recovery)!" % [
				String(mspec["title"]), w_temp_dc / 10, absi(w_temp_dc % 10), String(site["settlement_name"]), loss_cp,
			])
		_push_sculptor_notice(player_slot, "event.Flood", c_sid,
			"MARBLE FROST-FISSURE SPLIT at %s: Water-saturated %s cracked at %d.%d°C winter freeze — monolith ruined!" % [
				String(site["settlement_name"]), String(mspec["title"]), w_temp_dc / 10, absi(w_temp_dc % 10),
			], 0.85, true)
		_log_command(player_slot, &"sculptor_quarry_marble", site_id,
			"marble_frost_fissure_split (%s at %d.%d°C)" % [var_id, w_temp_dc / 10, absi(w_temp_dc % 10)])
		return {
			"ok": true,
			"monolith_id": mono_id,
			"marble_variety": var_id,
			"monoliths_extracted": 0,
			"marble_frost_fissure_split": true,
			"hazard": "marble_frost_fissure_split",
			"weather_temp_dc": w_temp_dc,
			"mining_wedges_coupled": mining_wedges_coupled,
			"labor_cost_cp": labor_cost_cp,
			"fissure_loss_cp": loss_cp,
			"deed_item_id": 0,
		}

	# Clean Quarry Extraction with Iron Plug-and-Feather Wedges!
	var grain_bp := int(mspec["grain_bp"]) + (120 if use_iron_wedges else -450)
	if mining_wedges_coupled:
		grain_bp += 50
	grain_bp = clampi(grain_bp, 7800, 9960)

	var deed_item_id := int(st.get("quarry_deed_item_id", 0))
	if not stolen_monolith and deed_item_id == 0:
		deed_item_id = _mint_promoted_sculptor_item(
			eff_ledger,
			player_slot,
			"carrara_quarry_monolith_deed",
			"Carrara Quarry Monolith Deed (%s)" % String(site["settlement_name"]),
			{
				"material": "vellum",
				"marble_variety": var_id,
				"grain_bp": grain_bp,
				"quality": 244,
				"value_cp": 380,
				"mining_wedges_coupled": mining_wedges_coupled,
				"blazon": String(site["guild_blazon"]),
			},
			"carrara_marble_quarry_monolith_deed",
			String(site["settlement_name"]),
			0.4,
			0.5
		)
		if deed_item_id > 0:
			st["quarry_deed_item_id"] = deed_item_id
			if not (deed_item_id in (st["promoted_ledger_ids"] as Array)):
				(st["promoted_ledger_ids"] as Array).append(deed_item_id)

	var mono_id := _alloc_monolith_id(player_slot, site_id)
	var mrec := {
		"monolith_id": mono_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"settlement_name": String(site["settlement_name"]),
		"marble_variety": var_id,
		"marble_title": String(mspec["title"]),
		"monolith_count": monolith_count,
		"remaining_blocks": monolith_count,
		"use_iron_wedges": use_iron_wedges,
		"mining_wedges_coupled": mining_wedges_coupled,
		"stolen_monolith": stolen_monolith,
		"confiscated": false,
		"water_saturated": water_saturated,
		"weather_temp_dc": w_temp_dc,
		"weather_season": w_season,
		"weather_state": w_state,
		"marble_frost_fissure_split": false,
		"hazard": "stolen_quarry_monolith" if stolen_monolith else "",
		"grain_bp": grain_bp,
		"labor_cost_cp": labor_cost_cp,
		"fissure_loss_cp": 0,
		"deed_item_id": deed_item_id,
		"tick": current_tick,
	}
	monoliths[mono_id] = mrec
	(st["monolith_ids"] as Array).append(mono_id)
	st["monoliths_extracted"] = int(st["monoliths_extracted"]) + monolith_count
	site["total_monoliths_quarried"] = int(site["total_monoliths_quarried"]) + monolith_count

	_push_sculptor_notice(player_slot, "event.Harvest", c_sid,
		"MARBLE QUARRY MONOLITHS split at %s: %d× %s (%d.%d%% grain) extracted%s." % [
			String(site["settlement_name"]), monolith_count, String(mspec["title"]),
			grain_bp / 100, (grain_bp % 100) / 10,
			" with iron plug-and-feather wedges" if use_iron_wedges else "",
		], 0.62, false)
	_log_command(player_slot, &"sculptor_quarry_marble", site_id,
		"Quarried %d× %s (grain=%d bp, wedges=%s, stolen=%s)" % [monolith_count, var_id, grain_bp, str(use_iron_wedges), str(stolen_monolith)])

	return {
		"ok": true,
		"monolith_id": mono_id,
		"marble_variety": var_id,
		"marble_title": String(mspec["title"]),
		"monoliths_extracted": monolith_count,
		"marble_frost_fissure_split": false,
		"hazard": String(mrec["hazard"]),
		"grain_bp": grain_bp,
		"weather_temp_dc": w_temp_dc,
		"mining_wedges_coupled": mining_wedges_coupled,
		"stolen_monolith": stolen_monolith,
		"labor_cost_cp": labor_cost_cp,
		"deed_item_id": deed_item_id,
		"monolith": mrec.duplicate(true),
	}


# ===================================================================== 4. Command 2: Brass Pointing-Machine Carving & Cathedral Portal Jamb-Statues (+1500 bp!)

@warning_ignore("integer_division")
func carve_pointing_statue(
	player_slot: int,
	site_id: int,
	monolith_id: int,
	statue_kind: String,
	use_pointing_frame: bool,
	cathedral_id: int = 0,
	p_cathedral: CathedralMegaprojectSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if not monoliths.has(monolith_id):
		return {"ok": false, "error": "unknown_monolith"}

	var skind := statue_kind.strip_edges().to_lower()
	if not STATUE_SPECS.has(skind):
		return {"ok": false, "error": "unknown_statue_kind:%s" % skind}
	var sspec: Dictionary = STATUE_SPECS[skind]

	var mono: Dictionary = monoliths[monolith_id]
	if int(mono["owner_slot"]) != player_slot:
		return {"ok": false, "error": "monolith_owner_mismatch"}
	if bool(mono.get("marble_frost_fissure_split", false)):
		return {"ok": false, "error": "monolith_cracked_by_frost"}
	if bool(mono.get("confiscated", false)):
		return {"ok": false, "error": "monolith_confiscated"}
	if int(mono.get("remaining_blocks", 0)) <= 0:
		return {"ok": false, "error": "monolith_exhausted"}

	var eff_cath := p_cathedral if p_cathedral != null else cathedral_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var c_sid := int(site["chronicle_settlement_id"])

	if int(st["coin_cp"]) < CARVING_STUDIO_COST_CP:
		return {"ok": false, "error": "insufficient_coin_for_carving", "required_cp": CARVING_STUDIO_COST_CP}

	# Deduct atelier carving & pointing-frame calibration cost (`0 cp` conservation!)
	st["coin_cp"] = int(st["coin_cp"]) - CARVING_STUDIO_COST_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + CARVING_STUDIO_COST_CP
	vendor_sink_cp += CARVING_STUDIO_COST_CP
	_sync_ledger_coin_delta(eff_ledger, player_slot, -CARVING_STUDIO_COST_CP)

	mono["remaining_blocks"] = int(mono["remaining_blocks"]) - 1

	var mspec: Dictionary = MARBLE_SPECS[String(mono["marble_variety"])]
	var grain_bp := int(mono["grain_bp"])
	var precision_bp := 0
	if use_pointing_frame:
		# Calibrated brass Pointing-Machine Plumb Frame guarantees masterwork precision >= 9600 bp!
		var jitter := RealmRng.draw_int_range(world_seed, monolith_id, RealmRng.STREAM_CRF_VARIANCE, int(st["command_seq"]), 0, 0, 95)
		precision_bp = clampi(9610 + int(mspec["precision_bonus_bp"]) + ((grain_bp - 9000) / 12) + jitter, POINTING_MIN_PRECISION_BP, 9950)
	else:
		# Freehand eye-carving without brass pointing frame -> lower anatomical fidelity (< 8400 bp)
		var jitter := RealmRng.draw_int_range(world_seed, monolith_id, RealmRng.STREAM_CRF_VARIANCE, int(st["command_seq"]), 1, 0, 220)
		precision_bp = clampi(7750 + jitter, 7400, 8350)

	var masterwork_precision := precision_bp >= POINTING_MIN_PRECISION_BP

	# Live CathedralMegaprojectSim coupling: delivering Cathedral Portal Jamb-Statues lifts Wonder Prestige +1500 bp!
	var cathedral_coupled := false
	var resolved_cath_id := cathedral_id
	var cath_prestige_delta_bp := 0
	var cath_prestige_before_bp := 0
	var cath_prestige_after_bp := 0
	var commission_rev_cp := 0

	if masterwork_precision:
		commission_rev_cp = int(sspec["commission_fee_cp"])
		st["coin_cp"] = int(st["coin_cp"]) + commission_rev_cp
		st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + commission_rev_cp
		total_gross_revenue_cp += commission_rev_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, commission_rev_cp)

		if skind == "cathedral_portal_jamb_statues":
			cath_prestige_delta_bp = CATHEDRAL_PORTAL_PRESTIGE_BP  # Exact +1500 bp!
			st["cathedral_prestige_earned_bp"] = int(st["cathedral_prestige_earned_bp"]) + cath_prestige_delta_bp
			if eff_cath != null and not eff_cath.cathedrals.is_empty():
				if resolved_cath_id == 0 or not eff_cath.cathedrals.has(resolved_cath_id):
					var cids := eff_cath.list_cathedral_ids()
					if not cids.is_empty():
						resolved_cath_id = cids[0]
				if eff_cath.cathedrals.has(resolved_cath_id):
					var cath: Dictionary = eff_cath.cathedrals[resolved_cath_id]
					cath_prestige_before_bp = int(cath.get("wonder_prestige_bp", 0))
					cath_prestige_after_bp = cath_prestige_before_bp + cath_prestige_delta_bp
					cath["wonder_prestige_bp"] = cath_prestige_after_bp
					cath["craftwork_prestige_bp"] = int(cath.get("craftwork_prestige_bp", 0)) + cath_prestige_delta_bp
					cath["marble_portal_statues_installed"] = true
					var c_owner := int(cath.get("owner_slot", -1))
					if c_owner >= 0 and eff_cath.slots.has(c_owner):
						var csl: Dictionary = eff_cath.slots[c_owner]
						csl["wonder_prestige_bp"] = int(csl.get("wonder_prestige_bp", 0)) + cath_prestige_delta_bp
					cathedral_coupled = true

	var statue_id := _alloc_statue_id(player_slot, monolith_id)
	var srec := {
		"statue_id": statue_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"monolith_id": monolith_id,
		"marble_variety": String(mono["marble_variety"]),
		"statue_kind": skind,
		"statue_title": String(sspec["title"]),
		"use_pointing_frame": use_pointing_frame,
		"statue_precision_bp": precision_bp,
		"masterwork_precision": masterwork_precision,
		"cathedral_coupled": cathedral_coupled,
		"cathedral_id": resolved_cath_id,
		"cathedral_prestige_delta_bp": cath_prestige_delta_bp,
		"cathedral_prestige_before_bp": cath_prestige_before_bp,
		"cathedral_prestige_after_bp": cath_prestige_after_bp,
		"carving_cost_cp": CARVING_STUDIO_COST_CP,
		"commission_revenue_cp": commission_rev_cp,
		"tick": current_tick,
	}
	carved_statues[statue_id] = srec
	(st["statue_ids"] as Array).append(statue_id)
	st["statues_carved"] = int(st["statues_carved"]) + 1
	site["total_statues_carved"] = int(site["total_statues_carved"]) + 1

	if cathedral_coupled:
		_push_sculptor_notice(player_slot, "event.TechniqueLearned", c_sid,
			"CATHEDRAL PORTAL JAMB-STATUES installed at %s: %s (%d.%d%% Pointing-Frame precision) lifted Wonder prestige +%d bp!" % [
				String(site["settlement_name"]), String(mspec["title"]),
				precision_bp / 100, (precision_bp % 100) / 10, cath_prestige_delta_bp,
			], 0.80, true)

	_log_command(player_slot, &"sculptor_carve_pointing_statue", site_id,
		"%s (pointing=%s, precision=%d bp, cath_prestige=+%d bp)" % [skind, str(use_pointing_frame), precision_bp, cath_prestige_delta_bp])

	return {
		"ok": true,
		"statue_id": statue_id,
		"statue_kind": skind,
		"marble_variety": String(mono["marble_variety"]),
		"use_pointing_frame": use_pointing_frame,
		"statue_precision_bp": precision_bp,
		"masterwork_precision": masterwork_precision,
		"cathedral_coupled": cathedral_coupled,
		"cathedral_id": resolved_cath_id,
		"cathedral_prestige_delta_bp": cath_prestige_delta_bp,
		"cathedral_prestige_before_bp": cath_prestige_before_bp,
		"cathedral_prestige_after_bp": cath_prestige_after_bp,
		"commission_revenue_cp": commission_rev_cp,
		"statue": srec.duplicate(true),
	}


# ===================================================================== 5. Command 3: Live MatterSim 1085°C Lost-Wax Bronze Pour (Dry Baked vs Damp Steam Blowout!)

func pour_lost_wax_bronze(
	player_slot: int,
	site_id: int,
	alloy_kind: String,
	mould_baked_dry: bool,
	pour_temp_dc: int = BRONZE_POUR_TARGET_DC,
	use_virgin_beeswax: bool = true,
	p_mining: MiningFoundrySim = null,
	p_chandlers: ChandlersPerfumerySim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}

	var akind := alloy_kind.strip_edges().to_lower()
	if not (akind in VALID_ALLOY_KINDS):
		return {"ok": false, "error": "unknown_alloy_kind:%s" % akind}

	var eff_mining := p_mining if p_mining != null else mining_sim
	var eff_chand := p_chandlers if p_chandlers != null else chandlers_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var c_sid := int(site["chronicle_settlement_id"])

	var is_plaster_fraud := (akind == "hollow_plaster_lead")
	var cast_cost_cp := PLASTER_FAKE_COST_CP if is_plaster_fraud else FOUNDRY_CAST_COST_CP
	if int(st["coin_cp"]) < cast_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_casting", "required_cp": cast_cost_cp}

	# Deduct foundry / plaster material & fuel cost (`0 cp` conservation!)
	st["coin_cp"] = int(st["coin_cp"]) - cast_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cast_cost_cp
	vendor_sink_cp += cast_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -cast_cost_cp)

	# 1. Live MiningFoundrySim coupling: source genuine 88/12 Cu-Sn statuary bronze bullion!
	var mining_bronze_coupled := false
	if not is_plaster_fraud:
		if eff_mining != null and eff_mining.is_slot_active(player_slot):
			var msl := eff_mining.get_slot_state(player_slot)
			for bid_v in (msl.get("minted_bullion_ids", []) as Array):
				var bdict := eff_mining.get_bullion(int(bid_v))
				if String(bdict.get("product_kind", "")) == "bronze_ingot":
					mining_bronze_coupled = true
					break
			if not mining_bronze_coupled:
				var raw_o: Dictionary = msl.get("raw_ore_stock", {})
				var st_o: Dictionary = msl.get("stamped_ore_stock", {})
				if int(raw_o.get("malachite_copper", 0)) > 0 or int(st_o.get("malachite_copper", 0)) > 0 \
						or int(raw_o.get("cassiterite_tin", 0)) > 0 or int(st_o.get("cassiterite_tin", 0)) > 0:
					mining_bronze_coupled = true
		st["bronze_ingot_stock"] = maxi(0, int(st.get("bronze_ingot_stock", 0)) - 2)

	# 2. Live ChandlersPerfumerySim coupling: consume pure virgin beeswax for lost-wax investment coating!
	var chandlers_wax_coupled := false
	var wax_whiteness_bp := 8800 if use_virgin_beeswax else 3200
	if use_virgin_beeswax and not is_plaster_fraud:
		if eff_chand != null and eff_chand.slots.has(player_slot):
			var csl: Dictionary = eff_chand.slots[player_slot]
			for wbid_v in (csl.get("wax_batch_ids", []) as Array):
				var wbid := int(wbid_v)
				if eff_chand.wax_batches.has(wbid):
					var wb: Dictionary = eff_chand.wax_batches[wbid]
					var avail := int(wb.get("available_lbs", 0))
					if avail >= 4:
						wb["available_lbs"] = avail - 4
						wax_whiteness_bp = int(wb.get("whiteness_bp", 9200))
						chandlers_wax_coupled = true
						break
		st["virgin_beeswax_lbs"] = maxi(0, int(st.get("virgin_beeswax_lbs", 0)) - 4)

	var casting_id := _alloc_casting_id(player_slot, site_id)

	# Hollow Plaster-Core Fraud path (painted plaster-and-lead imitation, NOT solid 88/12 bronze!)
	if is_plaster_fraud:
		var frec := {
			"casting_id": casting_id,
			"owner_slot": player_slot,
			"site_id": site_id,
			"settlement_name": String(site["settlement_name"]),
			"alloy_kind": akind,
			"alloy_cu_bp": 0,
			"alloy_sn_bp": 0,
			"hollow_plaster_core": true,
			"mould_baked_dry": true,
			"pour_temp_dc": 260,
			"peak_temp_dc": 260,
			"steam_cells": 0,
			"blowout_cells": 0,
			"bronze_cast_flawless": false,
			"mould_steam_blowout_ruin": false,
			"casting_grade_bp": 1800,
			"acoustic_resonance_hz": 74,
			"mining_bronze_coupled": false,
			"chandlers_wax_coupled": false,
			"wax_whiteness_bp": 0,
			"assayed": false,
			"assay_passed": false,
			"broken_up": false,
			"unveiled": false,
			"cast_cost_cp": cast_cost_cp,
			"thermal_curve_dc": [],
			"steam_curve": [],
			"blowout_curve": [],
			"tick": current_tick,
		}
		bronze_castings[casting_id] = frec
		(st["casting_ids"] as Array).append(casting_id)
		_log_command(player_slot, &"sculptor_pour_lost_wax_bronze", site_id,
			"Cast counterfeit hollow_plaster_lead equestrian shell (cost=%d cp)" % cast_cost_cp)
		return {
			"ok": true,
			"casting_id": casting_id,
			"alloy_kind": akind,
			"hollow_plaster_core": true,
			"bronze_cast_flawless": false,
			"mould_steam_blowout_ruin": false,
			"casting_grade_bp": 1800,
			"acoustic_resonance_hz": 74,
			"steam_cells": 0,
			"blowout_cells": 0,
			"cast_cost_cp": cast_cost_cp,
			"casting": frec.duplicate(true),
		}

	# 3. Run LIVE C++ `MatterSim` `1085°C` Lost-Wax Bronze Casting Probe!
	var eff_temp_dc := pour_temp_dc if pour_temp_dc > 0 else BRONZE_POUR_TARGET_DC
	var mprobe := run_lost_wax_bronze_matter_probe(mould_baked_dry, eff_temp_dc)
	if not bool(mprobe.get("ok", false)):
		return mprobe

	var flawless := bool(mprobe["bronze_cast_flawless"])
	var blowout := bool(mprobe["mould_steam_blowout_ruin"])
	var grade_bp := int(mprobe["casting_grade_bp"])
	if flawless and use_virgin_beeswax:
		grade_bp = clampi(grade_bp + (140 if chandlers_wax_coupled else 80), BRONZE_FLAWLESS_MIN_GRADE_BP, 9980)
	elif flawless and not use_virgin_beeswax:
		grade_bp = clampi(grade_bp - 420, 8800, 9450)

	var acoustic_hz := 488 if flawless else (180 if not blowout else 0)
	var crec := {
		"casting_id": casting_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"settlement_name": String(site["settlement_name"]),
		"alloy_kind": akind,
		"alloy_cu_bp": STATUARY_BRONZE_CU_BP,
		"alloy_sn_bp": STATUARY_BRONZE_SN_BP,
		"hollow_plaster_core": false,
		"mould_baked_dry": mould_baked_dry,
		"pour_temp_dc": eff_temp_dc,
		"peak_temp_dc": int(mprobe["peak_temp_dc"]),
		"final_temp_dc": int(mprobe["final_temp_dc"]),
		"steam_cells": int(mprobe["steam_cells"]),
		"cumulative_steam_cells": int(mprobe["cumulative_steam_cells"]),
		"blowout_cells": int(mprobe["blowout_cells"]),
		"fill_ratio_bp": int(mprobe["fill_ratio_bp"]),
		"bronze_cast_flawless": flawless,
		"mould_steam_blowout_ruin": blowout,
		"hazard": "mould_steam_blowout_ruin" if blowout else "",
		"casting_grade_bp": grade_bp,
		"acoustic_resonance_hz": acoustic_hz,
		"mining_bronze_coupled": mining_bronze_coupled,
		"chandlers_wax_coupled": chandlers_wax_coupled,
		"use_virgin_beeswax": use_virgin_beeswax,
		"wax_whiteness_bp": wax_whiteness_bp,
		"assayed": false,
		"assay_passed": false,
		"broken_up": blowout,
		"unveiled": false,
		"cast_cost_cp": cast_cost_cp,
		"thermal_curve_dc": (mprobe["thermal_curve_dc"] as Array).duplicate(),
		"steam_curve": (mprobe["steam_curve"] as Array).duplicate(),
		"blowout_curve": (mprobe["blowout_curve"] as Array).duplicate(),
		"tick": current_tick,
	}
	bronze_castings[casting_id] = crec
	(st["casting_ids"] as Array).append(casting_id)
	site["total_bronze_casts"] = int(site["total_bronze_casts"]) + 1

	if blowout:
		st["steam_blowout_ruins"] = int(st["steam_blowout_ruins"]) + 1
		_record_hazard(player_slot, site_id, "mould_steam_blowout_ruin", int(mprobe["steam_cells"]),
			"Damp unbaked terracotta mould exploded at %s under %d.%d°C molten bronze pour (steam=%d, blowout=%d cells)!" % [
				String(site["settlement_name"]), eff_temp_dc / 10, absi(eff_temp_dc % 10),
				int(mprobe["steam_cells"]), int(mprobe["blowout_cells"]),
			])
		_push_sculptor_notice(player_slot, "event.FireStarted", c_sid,
			"MOULD STEAM BLOWOUT RUIN at %s: Damp unbaked terracotta exploded under 1085°C bronze (%d steam / %d blowout cells)!" % [
				String(site["settlement_name"]), int(mprobe["steam_cells"]), int(mprobe["blowout_cells"]),
			], 0.90, true)
	elif flawless:
		st["flawless_bronze_casts"] = int(st["flawless_bronze_casts"]) + 1
		_push_sculptor_notice(player_slot, "event.TechniqueLearned", c_sid,
			"LOST-WAX BRONZE CASTING FLAWLESS at %s: 1085°C 88/12 Cu-Sn pour into dry baked mould achieved %d.%d%% fidelity (0 steam blowout)!" % [
				String(site["settlement_name"]), grade_bp / 100, (grade_bp % 100) / 10,
			], 0.76, false)

	_log_command(player_slot, &"sculptor_pour_lost_wax_bronze", site_id,
		"baked=%s temp=%d.%d°C flawless=%s blowout=%s steam=%d rubble=%d grade=%d bp" % [
			str(mould_baked_dry), eff_temp_dc / 10, absi(eff_temp_dc % 10), str(flawless), str(blowout),
			int(mprobe["steam_cells"]), int(mprobe["blowout_cells"]), grade_bp,
		])

	return {
		"ok": true,
		"casting_id": casting_id,
		"alloy_kind": akind,
		"mould_baked_dry": mould_baked_dry,
		"pour_temp_dc": eff_temp_dc,
		"peak_temp_dc": int(mprobe["peak_temp_dc"]),
		"steam_cells": int(mprobe["steam_cells"]),
		"cumulative_steam_cells": int(mprobe["cumulative_steam_cells"]),
		"blowout_cells": int(mprobe["blowout_cells"]),
		"bronze_cast_flawless": flawless,
		"mould_steam_blowout_ruin": blowout,
		"hazard": String(crec["hazard"]),
		"casting_grade_bp": grade_bp,
		"acoustic_resonance_hz": acoustic_hz,
		"mining_bronze_coupled": mining_bronze_coupled,
		"chandlers_wax_coupled": chandlers_wax_coupled,
		"cast_cost_cp": cast_cost_cp,
		"matter_probe": mprobe,
		"casting": crec.duplicate(true),
	}


# ===================================================================== 6. Command 4: Civic Gilded-Bronze Equestrian Monument Unveiling (+2200 bp Dynasty & +1200 bp Chivalry!)

func unveil_civic_monument(
	player_slot: int,
	site_id: int,
	casting_id: int,
	plaza_name: String,
	dynasty_house_id: int = 0,
	chivalric_slot: int = 0,
	p_dynasty: NobleDynastySim = null,
	p_chivalry: ChivalricOrderSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if not bronze_castings.has(casting_id):
		return {"ok": false, "error": "unknown_casting"}

	var cast: Dictionary = bronze_castings[casting_id]
	if int(cast["owner_slot"]) != player_slot:
		return {"ok": false, "error": "casting_owner_mismatch"}
	if bool(cast.get("unveiled", false)):
		return {"ok": false, "error": "casting_already_unveiled"}
	if bool(cast.get("broken_up", false)) or bool(cast.get("mould_steam_blowout_ruin", false)):
		return {"ok": false, "error": "casting_ruined_cannot_unveil"}
	if bool(cast.get("hollow_plaster_core", false)):
		return {"ok": false, "error": "plaster_core_fraud_must_be_assayed"}
	if not bool(cast.get("bronze_cast_flawless", false)):
		return {"ok": false, "error": "casting_below_monument_grade"}

	var eff_dyn := p_dynasty if p_dynasty != null else dynasty_sim
	var eff_chiv := p_chivalry if p_chivalry != null else chivalry_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var c_sid := int(site["chronicle_settlement_id"])

	if int(st["coin_cp"]) < MONUMENT_UNVEIL_RIGGING_CP:
		return {"ok": false, "error": "insufficient_coin_for_unveiling", "required_cp": MONUMENT_UNVEIL_RIGGING_CP}

	var clean_plaza := plaza_name.strip_edges()
	if clean_plaza == "":
		clean_plaza = "%s Triumphal Square" % String(site["settlement_name"])

	# Deduct unveiling plinth crane & gilding cost, credit Royal Equestrian Monument commission (`0 cp` conservation!)
	st["coin_cp"] = int(st["coin_cp"]) - MONUMENT_UNVEIL_RIGGING_CP + EQUESTRIAN_COMMISSION_FEE_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + MONUMENT_UNVEIL_RIGGING_CP
	vendor_sink_cp += MONUMENT_UNVEIL_RIGGING_CP
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + EQUESTRIAN_COMMISSION_FEE_CP
	total_gross_revenue_cp += EQUESTRIAN_COMMISSION_FEE_CP
	_sync_ledger_coin_delta(eff_ledger, player_slot, EQUESTRIAN_COMMISSION_FEE_CP - MONUMENT_UNVEIL_RIGGING_CP)

	cast["unveiled"] = true

	# 1. Live NobleDynastySim Monumental Immortality Prestige Boost (+2200 bp)!
	var dynasty_coupled := false
	var resolved_house_id := dynasty_house_id
	var dyn_before_bp := 0
	var dyn_after_bp := 0
	var dyn_delta_bp := DYNASTY_MONUMENT_PRESTIGE_BP
	if eff_dyn != null and not eff_dyn.houses.is_empty():
		if resolved_house_id == 0 or not eff_dyn.houses.has(resolved_house_id):
			var hids := eff_dyn.list_house_ids()
			if not hids.is_empty():
				resolved_house_id = hids[0]
		if eff_dyn.houses.has(resolved_house_id):
			var hdict: Dictionary = eff_dyn.houses[resolved_house_id]
			dyn_before_bp = int(hdict.get("prestige_bp", 6000))
			dyn_after_bp = mini(NobleDynastySim.BPS_SCALE, dyn_before_bp + dyn_delta_bp)
			hdict["prestige_bp"] = dyn_after_bp
			hdict["equestrian_monuments_erected"] = int(hdict.get("equestrian_monuments_erected", 0)) + 1
			dynasty_coupled = true

	# 2. Live ChivalricOrderSim Knightly Renown Boost (+1200 bp honor_bp)!
	var chivalry_coupled := false
	var target_chiv_slot := chivalric_slot if chivalric_slot >= 0 else player_slot
	var chiv_before_bp := 0
	var chiv_after_bp := 0
	var chiv_delta_bp := CHIVALRY_MONUMENT_RENOWN_BP
	if eff_chiv != null and eff_chiv.has_slot(target_chiv_slot):
		var csl: Dictionary = eff_chiv.slots[target_chiv_slot]
		chiv_before_bp = int(csl.get("honor_bp", ChivalricOrderSim.INITIAL_HONOR_BP))
		chiv_after_bp = mini(ChivalricOrderSim.MAX_HONOR_BP, chiv_before_bp + chiv_delta_bp)
		csl["honor_bp"] = chiv_after_bp
		csl["monument_renown_awarded_bp"] = int(csl.get("monument_renown_awarded_bp", 0)) + chiv_delta_bp
		chivalry_coupled = true

	st["monuments_unveiled"] = int(st["monuments_unveiled"]) + 1
	st["dynasty_prestige_earned_bp"] = int(st["dynasty_prestige_earned_bp"]) + dyn_delta_bp
	st["chivalry_renown_earned_bp"] = int(st["chivalry_renown_earned_bp"]) + chiv_delta_bp
	site["total_monuments_unveiled"] = int(site["total_monuments_unveiled"]) + 1

	# 3. Mint Promoted $i64 ItemLedger: Lost-Wax Equestrian Monument Charter!
	var charter_item_id := _mint_promoted_sculptor_item(
		eff_ledger,
		player_slot,
		"lost_wax_equestrian_monument_charter",
		"Lost-Wax Equestrian Monument Charter (%s)" % clean_plaza,
		{
			"material": "bronze",
			"alloy": "statuary_bronze_88_12",
			"plaza_name": clean_plaza,
			"casting_grade_bp": int(cast["casting_grade_bp"]),
			"quality": 250,
			"value_cp": 680,
			"blazon": String(site["guild_blazon"]),
		},
		"civic_gilded_bronze_equestrian_monument_charter",
		String(site["settlement_name"]),
		0.8,
		0.9
	)
	if charter_item_id > 0:
		st["monument_charter_item_id"] = charter_item_id
		if not (charter_item_id in (st["promoted_ledger_ids"] as Array)):
			(st["promoted_ledger_ids"] as Array).append(charter_item_id)

	var monument_id := _alloc_monument_id(player_slot, casting_id)
	var mrec := {
		"monument_id": monument_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"casting_id": casting_id,
		"settlement_name": String(site["settlement_name"]),
		"plaza_name": clean_plaza,
		"casting_grade_bp": int(cast["casting_grade_bp"]),
		"dynasty_coupled": dynasty_coupled,
		"dynasty_house_id": resolved_house_id,
		"dynasty_prestige_delta_bp": dyn_delta_bp,
		"dynasty_prestige_before_bp": dyn_before_bp,
		"dynasty_prestige_after_bp": dyn_after_bp,
		"chivalry_coupled": chivalry_coupled,
		"chivalric_slot": target_chiv_slot,
		"chivalry_renown_delta_bp": chiv_delta_bp,
		"chivalry_renown_before_bp": chiv_before_bp,
		"chivalry_renown_after_bp": chiv_after_bp,
		"rigging_cost_cp": MONUMENT_UNVEIL_RIGGING_CP,
		"commission_revenue_cp": EQUESTRIAN_COMMISSION_FEE_CP,
		"charter_item_id": charter_item_id,
		"tick": current_tick,
	}
	civic_monuments[monument_id] = mrec
	(st["monument_ids"] as Array).append(monument_id)

	_push_sculptor_notice(player_slot, "event.TechniqueLearned", c_sid,
		"TRIUMPHAL EQUESTRIAN MONUMENT UNVEILED in %s: Gilded 88/12 Bronze cast lifted Dynasty +%d bp & Chivalric Renown +%d bp!" % [
			clean_plaza, dyn_delta_bp, chiv_delta_bp,
		], 0.88, true)
	_log_command(player_slot, &"sculptor_unveil_civic_monument", site_id,
		"Unveiled at %s (Dynasty +%d bp, Chivalry +%d bp, charter=%s)" % [
			clean_plaza, dyn_delta_bp, chiv_delta_bp, RealmRng.to_hex64(charter_item_id),
		])

	return {
		"ok": true,
		"monument_id": monument_id,
		"plaza_name": clean_plaza,
		"dynasty_coupled": dynasty_coupled,
		"dynasty_house_id": resolved_house_id,
		"dynasty_prestige_delta_bp": dyn_delta_bp,
		"dynasty_prestige_before_bp": dyn_before_bp,
		"dynasty_prestige_after_bp": dyn_after_bp,
		"chivalry_coupled": chivalry_coupled,
		"chivalric_slot": target_chiv_slot,
		"chivalry_renown_delta_bp": chiv_delta_bp,
		"chivalry_renown_before_bp": chiv_before_bp,
		"chivalry_renown_after_bp": chiv_after_bp,
		"commission_revenue_cp": EQUESTRIAN_COMMISSION_FEE_CP,
		"charter_item_id": charter_item_id,
		"monument": mrec.duplicate(true),
	}


# ===================================================================== 7. Command 5: Guild Acoustic Ring & Drill-Core Assay, Royal Master-Sculptor Patent & Plaster-Core Fraud TrialSim Prosecution

func assay_bronze_core(
	player_slot: int,
	site_id: int,
	casting_id: int,
	inspector_action: String,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null,
	monolith_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}

	var act := inspector_action.strip_edges().to_lower()
	if not (act in VALID_INSPECTOR_ACTIONS):
		return {"ok": false, "error": "unknown_inspector_action:%s" % act}

	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var c_sid := int(site["chronicle_settlement_id"])

	# Optional Stolen Quarry-Monolith Audit Path (`quarry_monolith_theft_audit`)
	if act == "quarry_monolith_theft_audit":
		var target_mid := monolith_id if monolith_id != 0 else casting_id
		if not monoliths.has(target_mid):
			return {"ok": false, "error": "unknown_monolith_for_audit"}
		var mrec: Dictionary = monoliths[target_mid]
		if int(mrec["owner_slot"]) != player_slot:
			return {"ok": false, "error": "monolith_owner_mismatch"}
		var is_stolen := bool(mrec.get("stolen_monolith", false))
		var assay_id := _alloc_assay_id(player_slot, target_mid)
		if is_stolen:
			mrec["confiscated"] = true
			mrec["remaining_blocks"] = 0
			st["fraud_convictions"] = int(st["fraud_convictions"]) + 1
			site["total_fraud_convictions"] = int(site["total_fraud_convictions"]) + 1
			var fine_cp := mini(int(st["coin_cp"]), STOLEN_MONOLITH_FINE_CP)
			st["coin_cp"] = int(st["coin_cp"]) - fine_cp
			st["fines_paid_cp"] = int(st["fines_paid_cp"]) + fine_cp
			guild_fraud_treasury_cp += fine_cp
			_sync_ledger_coin_delta(eff_ledger, player_slot, -fine_cp)

			var tres := _prosecute_sculptor_fraud(eff_trial, player_slot, int(st["coin_cp"]) + fine_cp,
				"Theft", "stolen_quarry_monolith_fraud", STOLEN_MONOLITH_FINE_CP,
				"Quarry Warden Seal-Marker", "Unmarked Crown Carrara Marble Monolith")

			var arec := {
				"assay_id": assay_id,
				"owner_slot": player_slot,
				"site_id": site_id,
				"monolith_id": target_mid,
				"casting_id": 0,
				"inspector_action": act,
				"assay_passed": false,
				"fraud_detected": true,
				"hazard": "stolen_quarry_monolith_fraud",
				"statue_broken_up": false,
				"monolith_confiscated": true,
				"fine_cp": fine_cp,
				"statutory_fine_cp": STOLEN_MONOLITH_FINE_CP,
				"trial_coupled": bool(tres["coupled"]),
				"trial_crime_id": int(tres["crime_id"]),
				"trial_verdict": String(tres["verdict"]),
				"patent_item_id": 0,
				"tick": current_tick,
			}
			assay_records[assay_id] = arec
			(st["assay_ids"] as Array).append(assay_id)
			fraud_docket.append({
				"assay_id": assay_id,
				"player_slot": player_slot,
				"site_id": site_id,
				"settlement_name": String(site["settlement_name"]),
				"offense": "stolen_quarry_monolith_fraud",
				"fine_cp": fine_cp,
				"verdict": String(tres["verdict"]),
				"tick": current_tick,
			})
			_push_sculptor_notice(player_slot, "event.PolicyEnacted", c_sid,
				"CIVIC GUILD PROCLAMATION (%s): Stolen Carrara Quarry Monolith confiscated & %d cp Crown fine levied!" % [
					String(site["settlement_name"]), fine_cp,
				], 0.86, true)
			return {
				"ok": true,
				"assay_id": assay_id,
				"assay_passed": false,
				"fraud_detected": true,
				"hazard": "stolen_quarry_monolith_fraud",
				"monolith_confiscated": true,
				"fine_cp": fine_cp,
				"trial_coupled": bool(tres["coupled"]),
				"trial_crime_id": int(tres["crime_id"]),
				"trial_verdict": String(tres["verdict"]),
				"assay": arec.duplicate(true),
			}
		return {"ok": true, "assay_id": assay_id, "assay_passed": true, "fraud_detected": false, "monolith_confiscated": false}

	# Bronze Casting Acoustic Ring & Drill-Core Assay Path
	if not bronze_castings.has(casting_id):
		return {"ok": false, "error": "unknown_casting"}
	var cast: Dictionary = bronze_castings[casting_id]
	if int(cast["owner_slot"]) != player_slot:
		return {"ok": false, "error": "casting_owner_mismatch"}

	var assay_id := _alloc_assay_id(player_slot, casting_id)
	cast["assayed"] = true

	var is_plaster_fake := bool(cast.get("hollow_plaster_core", false)) or String(cast.get("alloy_kind", "")) == "hollow_plaster_lead"
	var acoustic_hz := int(cast.get("acoustic_resonance_hz", 74 if is_plaster_fake else 488))
	var drill_cu_bp := int(cast.get("alloy_cu_bp", 0))
	var drill_sn_bp := int(cast.get("alloy_sn_bp", 0))

	# NEGATIVE CONTROL: Hollow Painted Plaster-Core Bronze Fraud (`plaster_core_statue_fraud`, 440 cp Fine + Broken Up + TrialSim + NoticeFeed!)
	if is_plaster_fake or acoustic_hz <= ACOUSTIC_PLASTER_MAX_HZ or drill_cu_bp < 8000:
		cast["assay_passed"] = false
		cast["broken_up"] = true
		st["fraud_convictions"] = int(st["fraud_convictions"]) + 1
		st["statues_broken_up"] = int(st["statues_broken_up"]) + 1
		site["total_fraud_convictions"] = int(site["total_fraud_convictions"]) + 1

		var fine_cp := mini(int(st["coin_cp"]), PLASTER_FRAUD_FINE_CP)
		st["coin_cp"] = int(st["coin_cp"]) - fine_cp
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + fine_cp
		guild_fraud_treasury_cp += fine_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -fine_cp)

		var tres := _prosecute_sculptor_fraud(eff_trial, player_slot, int(st["coin_cp"]) + fine_cp,
			"Forgery", "plaster_core_statue_fraud", PLASTER_FRAUD_FINE_CP,
			"Master Sculptors' Guild Bronze Assayer", "Chalky Gypsum Plaster & Lead Drill-Core Shaving")

		var arec := {
			"assay_id": assay_id,
			"owner_slot": player_slot,
			"site_id": site_id,
			"casting_id": casting_id,
			"inspector_action": act,
			"acoustic_resonance_hz": acoustic_hz,
			"drill_cu_bp": drill_cu_bp,
			"drill_sn_bp": drill_sn_bp,
			"assay_passed": false,
			"fraud_detected": true,
			"hazard": "plaster_core_statue_fraud",
			"statue_broken_up": true,
			"fine_cp": fine_cp,
			"statutory_fine_cp": PLASTER_FRAUD_FINE_CP,
			"trial_coupled": bool(tres["coupled"]),
			"trial_crime_id": int(tres["crime_id"]),
			"trial_verdict": String(tres["verdict"]),
			"patent_item_id": 0,
			"tick": current_tick,
		}
		assay_records[assay_id] = arec
		(st["assay_ids"] as Array).append(assay_id)
		fraud_docket.append({
			"assay_id": assay_id,
			"player_slot": player_slot,
			"site_id": site_id,
			"settlement_name": String(site["settlement_name"]),
			"casting_id": casting_id,
			"offense": "plaster_core_statue_fraud",
			"acoustic_resonance_hz": acoustic_hz,
			"fine_cp": fine_cp,
			"statue_broken_up": true,
			"verdict": String(tres["verdict"]),
			"tick": current_tick,
		})

		_record_hazard(player_slot, site_id, "plaster_core_statue_fraud", fine_cp,
			"HOLLOW PLASTER-CORE BRONZE FRAUD at %s: acoustic ring %d Hz + gypsum drill dust -> statue broken up, %d cp fine!" % [
				String(site["settlement_name"]), acoustic_hz, fine_cp,
			])
		_push_sculptor_notice(player_slot, "event.PlotRevealed", c_sid,
			"CIVIC GUILD PROCLAMATION (%s): Hollow plaster-core bronze fraud exposed (%d Hz) — statue broken up & %d cp TrialSim fine!" % [
				String(site["settlement_name"]), acoustic_hz, fine_cp,
			], 0.92, true)
		_push_sculptor_notice(player_slot, "event.PolicyEnacted", c_sid,
			"CIVIC GUILD PROCLAMATION (%s): Hollow plaster-core bronze fraud condemned; only solid 88/12 Cu-Sn lost-wax statues may grace royal plazas!" % [
				String(site["settlement_name"]),
			], 0.85, true)
		_log_command(player_slot, &"sculptor_assay_bronze_core", site_id,
			"plaster_core_statue_fraud: hz=%d broken_up=true fine=%d cp verdict=%s" % [acoustic_hz, fine_cp, String(tres["verdict"])])

		return {
			"ok": true,
			"assay_id": assay_id,
			"assay_passed": false,
			"fraud_detected": true,
			"hazard": "plaster_core_statue_fraud",
			"acoustic_resonance_hz": acoustic_hz,
			"drill_cu_bp": drill_cu_bp,
			"drill_sn_bp": drill_sn_bp,
			"statue_broken_up": true,
			"fine_cp": fine_cp,
			"statutory_fine_cp": PLASTER_FRAUD_FINE_CP,
			"trial_coupled": bool(tres["coupled"]),
			"trial_crime_id": int(tres["crime_id"]),
			"trial_verdict": String(tres["verdict"]),
			"patent_item_id": 0,
			"assay": arec.duplicate(true),
		}

	# GENUINE SOLID 88/12 STATUARY BRONZE -> Passes Acoustic Ring & Drill-Core Assay + Mints Promoted $i64 Royal Master-Sculptor Patent!
	cast["assay_passed"] = true
	var patent_fee_cp := 0
	var assay_bonus_cp := 0
	var patent_item_id := int(st.get("master_patent_item_id", 0))
	if patent_item_id == 0:
		if int(st["coin_cp"]) >= MASTER_PATENT_SEAL_FEE_CP:
			patent_fee_cp = MASTER_PATENT_SEAL_FEE_CP
			st["coin_cp"] = int(st["coin_cp"]) - patent_fee_cp
			st["patent_fees_paid_cp"] = int(st["patent_fees_paid_cp"]) + patent_fee_cp
			crown_patent_treasury_cp += patent_fee_cp
			_sync_ledger_coin_delta(eff_ledger, player_slot, -patent_fee_cp)

		assay_bonus_cp = CERTIFIED_ASSAY_BONUS_CP
		st["coin_cp"] = int(st["coin_cp"]) + assay_bonus_cp
		st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + assay_bonus_cp
		total_gross_revenue_cp += assay_bonus_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, assay_bonus_cp)

		patent_item_id = _mint_promoted_sculptor_item(
			eff_ledger,
			player_slot,
			"royal_master_sculptor_patent",
			"Royal Master-Sculptor Patent (%s)" % String(site["settlement_name"]),
			{
				"material": "vellum",
				"quality": 252,
				"value_cp": 540,
				"alloy_cu_bp": drill_cu_bp,
				"alloy_sn_bp": drill_sn_bp,
				"acoustic_resonance_hz": acoustic_hz,
				"blazon": String(site["guild_blazon"]),
			},
			"royal_master_sculptor_guild_patent",
			String(site["settlement_name"]),
			0.4,
			0.5
		)
		if patent_item_id > 0:
			st["master_patent_item_id"] = patent_item_id
			if not (patent_item_id in (st["promoted_ledger_ids"] as Array)):
				(st["promoted_ledger_ids"] as Array).append(patent_item_id)

	var arec := {
		"assay_id": assay_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"casting_id": casting_id,
		"inspector_action": act,
		"acoustic_resonance_hz": acoustic_hz,
		"drill_cu_bp": drill_cu_bp,
		"drill_sn_bp": drill_sn_bp,
		"assay_passed": true,
		"fraud_detected": false,
		"hazard": "",
		"statue_broken_up": false,
		"fine_cp": 0,
		"patent_fee_cp": patent_fee_cp,
		"assay_bonus_cp": assay_bonus_cp,
		"patent_item_id": patent_item_id,
		"tick": current_tick,
	}
	assay_records[assay_id] = arec
	(st["assay_ids"] as Array).append(assay_id)

	_push_sculptor_notice(player_slot, "event.TechniqueLearned", c_sid,
		"ROYAL MASTER-SCULPTOR PATENT sealed at %s: Solid 88/12 Cu-Sn bronze ring verified (%d Hz)!" % [
			String(site["settlement_name"]), acoustic_hz,
		], 0.74, true)
	_log_command(player_slot, &"sculptor_assay_bronze_core", site_id,
		"Assay PASSED (%d Hz, 88/12 Cu-Sn), patent=%s" % [acoustic_hz, RealmRng.to_hex64(patent_item_id)])

	return {
		"ok": true,
		"assay_id": assay_id,
		"assay_passed": true,
		"fraud_detected": false,
		"hazard": "",
		"acoustic_resonance_hz": acoustic_hz,
		"drill_cu_bp": drill_cu_bp,
		"drill_sn_bp": drill_sn_bp,
		"statue_broken_up": false,
		"fine_cp": 0,
		"patent_fee_cp": patent_fee_cp,
		"assay_bonus_cp": assay_bonus_cp,
		"patent_item_id": patent_item_id,
		"assay": arec.duplicate(true),
	}


# ===================================================================== Internal TrialSim, ItemLedger, NoticeFeed & Logging Helpers

func _prosecute_sculptor_fraud(
	eff_trial: TrialSim,
	player_slot: int,
	pre_fine_coin_cp: int,
	deed_kind: String,
	subtype: String,
	statutory_fine_cp: int,
	witness_role: String,
	evidence_label: String
) -> Dictionary:
	var verdict := "fined"
	var crime_id := 0
	var coupled := false
	if eff_trial != null:
		eff_trial.ensure_slot(player_slot, maxi(pre_fine_coin_cp, statutory_fine_cp), 10)
		var cr := eff_trial.record_crime(player_slot, {
			"deed_kind": deed_kind,
			"subtype": subtype,
			"faction_id": "crown_watch",
			"hops": 0,
			"confidence": 250,
			"fine_cp": statutory_fine_cp,
			"bounty_delta": statutory_fine_cp,
			"witness_ids": [9401, 9402],
			"tick": current_tick,
			"traced": true,
		})
		if bool(cr.get("ok", false)):
			coupled = true
			crime_id = int((cr.get("crime", {}) as Dictionary).get("crime_id", 0))
			var judge_spec := {
				"judge_id": 9450,
				"name": "Warden Magistrate of the Master Sculptors' Guild",
				"culture_id": "imperial",
				"honest": 88,
				"cruel": 16,
				"greedy": 5,
				"lawful": 94,
			}
			var witnesses := [
				{"witness_id": 9401, "name": witness_role, "hops": 0, "confidence": 250, "distortion": 0, "credibility": 1.35},
				{"witness_id": 9402, "name": "Royal Foundry Bell-Tuner", "hops": 0, "confidence": 240, "distortion": 0, "credibility": 1.25},
			]
			var evidence := [
				{"item_id": subtype + "_sample", "label": evidence_label, "weight": 36.0},
			]
			var bt := eff_trial.begin_trial(player_slot, "crown_watch", judge_spec, witnesses, evidence, "arrested", current_tick)
			if bool(bt.get("ok", false)):
				eff_trial.submit_defense(player_slot, "plead_guilty", {})
				var rv := eff_trial.resolve_trial(player_slot)
				if bool(rv.get("ok", false)):
					var dk: Dictionary = rv.get("docket", {})
					verdict = String(dk.get("verdict", "fined"))
	return {"coupled": coupled, "crime_id": crime_id, "verdict": verdict}


func _mint_promoted_sculptor_item(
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


func _push_sculptor_notice(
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


func _record_hazard(player_slot: int, site_id: int, kind: String, metric: int, summary: String) -> void:
	hazard_log.append({
		"seq": hazard_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"site_id": site_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, site_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"site_id": site_id,
		"summary": summary,
	})


# ===================================================================== 8. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


static func _export_hex_table(tbl: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: int in _sorted_int_keys(tbl):
		out[RealmRng.to_hex64(k)] = (tbl[k] as Dictionary).duplicate(true)
	return out


static func _import_hex_table(raw_v: Variant, id_field: String, label: String) -> Dictionary:
	if not (raw_v is Dictionary):
		return {"ok": false, "error": "corrupt_%s_table" % label}
	var out: Dictionary = {}
	for hk: String in _sorted_str_keys(raw_v as Dictionary):
		var ev: Variant = (raw_v as Dictionary)[hk]
		if not (ev is Dictionary):
			return {"ok": false, "error": "corrupt_%s_entry:%s" % [label, hk]}
		var ed: Dictionary = (ev as Dictionary).duplicate(true)
		var eid := int(ed.get(id_field, 0))
		if RealmRng.to_hex64(eid) != hk:
			return {"ok": false, "error": "%s_key_mismatch:%s" % [label, hk]}
		out[eid] = ed
	return {"ok": true, "table": out}


## Exports complete pure-integer lossless `$i64` state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var sl_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"next_site_seq": next_site_seq,
		"next_monolith_seq": next_monolith_seq,
		"next_statue_seq": next_statue_seq,
		"next_casting_seq": next_casting_seq,
		"next_monument_seq": next_monument_seq,
		"next_assay_seq": next_assay_seq,
		"next_event_seq": next_event_seq,
		"vendor_sink_cp": vendor_sink_cp,
		"guild_fraud_treasury_cp": guild_fraud_treasury_cp,
		"crown_patent_treasury_cp": crown_patent_treasury_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"site_order": site_order.duplicate(),
		"sites": _export_hex_table(sites),
		"monoliths": _export_hex_table(monoliths),
		"carved_statues": _export_hex_table(carved_statues),
		"bronze_castings": _export_hex_table(bronze_castings),
		"civic_monuments": _export_hex_table(civic_monuments),
		"assay_records": _export_hex_table(assay_records),
		"slots": sl_out,
		"fraud_docket": fraud_docket.duplicate(true),
		"hazard_log": hazard_log.duplicate(true),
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

	var r_si := _import_hex_table(snap.get("sites", {}), "site_id", "sites")
	if not bool(r_si["ok"]):
		return r_si
	var r_mn := _import_hex_table(snap.get("monoliths", {}), "monolith_id", "monoliths")
	if not bool(r_mn["ok"]):
		return r_mn
	var r_st := _import_hex_table(snap.get("carved_statues", {}), "statue_id", "carved_statues")
	if not bool(r_st["ok"]):
		return r_st
	var r_bc := _import_hex_table(snap.get("bronze_castings", {}), "casting_id", "bronze_castings")
	if not bool(r_bc["ok"]):
		return r_bc
	var r_cm := _import_hex_table(snap.get("civic_monuments", {}), "monument_id", "civic_monuments")
	if not bool(r_cm["ok"]):
		return r_cm
	var r_ar := _import_hex_table(snap.get("assay_records", {}), "assay_id", "assay_records")
	if not bool(r_ar["ok"]):
		return r_ar

	var new_slots: Dictionary = {}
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
	next_site_seq = int(snap.get("next_site_seq", 1))
	next_monolith_seq = int(snap.get("next_monolith_seq", 1))
	next_statue_seq = int(snap.get("next_statue_seq", 1))
	next_casting_seq = int(snap.get("next_casting_seq", 1))
	next_monument_seq = int(snap.get("next_monument_seq", 1))
	next_assay_seq = int(snap.get("next_assay_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	guild_fraud_treasury_cp = int(snap.get("guild_fraud_treasury_cp", 0))
	crown_patent_treasury_cp = int(snap.get("crown_patent_treasury_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	site_order.clear()
	for sv in (snap.get("site_order", []) as Array):
		site_order.append(int(sv))

	sites = r_si["table"]
	monoliths = r_mn["table"]
	carved_statues = r_st["table"]
	bronze_castings = r_bc["table"]
	civic_monuments = r_cm["table"]
	assay_records = r_ar["table"]
	slots = new_slots

	fraud_docket.clear()
	for fv in (snap.get("fraud_docket", []) as Array):
		if fv is Dictionary:
			fraud_docket.append((fv as Dictionary).duplicate(true))

	hazard_log.clear()
	for zv in (snap.get("hazard_log", []) as Array):
		if zv is Dictionary:
			hazard_log.append((zv as Dictionary).duplicate(true))

	command_history.clear()
	for cmv in (snap.get("command_history", []) as Array):
		if cmv is Dictionary:
			command_history.append((cmv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs SculptorFoundrySim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot sculptor ledgers + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "sculptors_foundry_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("sculptors_foundry_v1"),
		"game_build": "realmgdx-sculptors-foundry-1",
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
			"format": "realm-sculptors-foundry-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into SculptorFoundrySim (+ optional ItemLedger).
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

	var sim := SculptorFoundrySim.new()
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
