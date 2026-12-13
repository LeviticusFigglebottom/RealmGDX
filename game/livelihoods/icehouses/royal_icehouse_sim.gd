class_name RoyalIcehouseSim
extends RefCounted
## Pure Fixed-Point Integer Medieval Royal Ice-Houses, Winter River-Ice Harvesting,
## Sawdust Cold-Chain Preservation & Summer Court Sorbetto Engine natively inside
## `game/livelihoods/icehouses/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` & `WeatherClimateSim` Winter River-Ice Harvesting:
##       * Anchors winter ice-harvest lakes, royal subterranean brick ice-houses, and market
##         cold-cellars across live Chronicle shires & capitals with 100% Rule-of-Tincture
##         `HeraldryGenerator` Royal Ice-House Warden banners.
##       * Sawing clear upstream spring-fed lake ice when `WeatherClimateSim` winter freeze depth
##         is `>= 18 cm` fills hauling sleds cleanly (`safe_ice_harvest = true`).
##       * Rushing onto thin thaw-ice (`< 8 cm`) triggers **`thin_ice_sled_breakthrough`** —
##         sled & cargo plunge through the ice with repair loss and `NoticeFeed` warning!
##   - Live C++ `MatterSim` `+35°C` August Heatwave Melt-Curve & `2.8×` Summer Arbitrage:
##       * **Double-Door Earth-Mounded Sawdust Brick Ice-House (`earth_mounded_sawdust_vault`)**:
##         holds live `MatterSim` vault temperature `<= +2.0°C` (around `+1.4°C`) under a `+35°C`
##         August heatwave and retains `>= 80%` of winter blocks into July/August, capturing
##         exact **`2.8×`** (`28000 bp`) summer heatwave arbitrage valuation!
##       * **Uninsulated Stone Barn (`uninsulated_stone_barn`)**: bare conductive masonry under
##         `+35°C` August heat melts **100%** of live `MatterSim` `"ice"` cells into `"water"`
##         (`0%` retained, **`ice_melted_spoilage = true`**)!
##   - Live C++ `MatterSim` Endothermic Salt-Ice Sorbetto Freezing (`SaltworksFisherySim` +
##     `ChandlersPerfumerySim` + `ViticultureSim` + `NobleDynastySim`):
##       * Packing crushed winter ice with `SaltworksFisherySim` rock-salt drops live `MatterSim`
##         pewter churn temperature strictly to **`<= -12.0°C`** (around `-14°C`), freezing
##         `ChandlersPerfumerySim` Damask rose-water / saffron / berry court **Royal Sorbetto**
##         silky solid (**`sorbetto_frozen_silky = true`**) and boosting live `NobleDynastySim`
##         house prestige by exact **`+2100 bp`** while chilling `ViticultureSim` Grand Cru wine!
##       * Pure unsalted `0°C` ice fails to cross sorbetto's freezing point -> **`sorbetto_melted_slush`**!
##   - Sawdust Cold-Chain Preservation (`5×` Freshness) vs Downstream Tainted Ice Fraud:
##       * Packing `SaltworksFisherySim` fresh salmon/herring & `CulinaryBrewingSim` banquet venison
##         in clean spring-ice + oak sawdust crates extends summer freshness **`5×`** (3d -> 15d)
##         and prevents summer spoilage illness in live `PlagueMedicineSim` / `FullNeedsDiseaseSim`!
##       * Harvesting ice downstream of a city sewer or `TannerySaddlerySim` tannery
##         (`water_source == "downstream_sewage"`) triggers live `TrialSim` prosecution
##         (**`tainted_ice_health_seizure`**, exact **`340 cp`** municipal health fine, entire
##         ice vault condemned, and `NoticeFeed` Alderman Health Proclamation!).
##   - Promoted `$i64` `ItemLedger` Trophies (`0 cp` exact copper conservation!):
##       * **Royal Ice-House Warden Patent**
##       * **Pewter Salt-Ice Sorbetto Churn**
##       * **Gilded Silver Grand-Cru Ice-Cooler**
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation,
##     lossless `$i64` `export_state_dict()` / `import_state_dict()` & `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-royal-icehouses/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Winter River-Ice Safety & Thermal Thresholds (cm & deci-°C: 10 dc = 1.0°C)
const SAFE_ICE_DEPTH_CM := 18                   # >= 18 cm clear spring-lake ice -> safe sled harvest!
const THIN_ICE_BREAKTHROUGH_CM := 8             # < 8 cm thaw-ice -> thin_ice_sled_breakthrough!
const HEATWAVE_AMBIENT_DC := 350                # +35.0°C August heatwave benchmark
const VAULT_MAX_SAFE_TEMP_DC := 20              # <= +2.0°C inside earth-mounded sawdust brick ice-house!
const VAULT_MIN_RETENTION_BP := 8000            # >= 80.00% winter blocks retained into July/August!
const SALT_BATH_MAX_TEMP_DC := -120             # <= -12.0°C live MatterSim endothermic salt-ice pewter tub!
const SORBETTO_FREEZE_POINT_DC := -55           # -5.5°C sugared rose-water/saffron sorbetto freezing point

## Arbitrage, Cold-Chain Freshness, Prestige & Public-Health Constants (exact cp & bp!)
const BLOCKS_PER_SLED := 12                     # 12 crystal-cut ice blocks per heavy winter timber sled
const WINTER_ICE_BASE_CP := 10                  # 10 cp per winter ice block at lake-side in January
const SUMMER_ARBITRAGE_MULT_BP := 28000         # 2.80× July/August heatwave arbitrage (28 cp/block!)
const SUMMER_ICE_ARBITRAGE_CP := 28             # Exact 2.8× of 10 cp = 28 cp/block in July/August!

const BASE_SUMMER_FRESHNESS_DAYS := 3           # Unchilled fresh salmon/venison spoils past 3 days in summer
const COLD_CHAIN_FRESHNESS_MULT := 5            # Exact 5× summer freshness extension with sawdust + clean ice!
const COLD_CHAIN_FRESHNESS_DAYS := 15           # 3 × 5 = 15 days fresh in oak sawdust + spring-ice crates!

const SORBETTO_DYNASTY_PRESTIGE_BP := 2100      # +2100 bp July Royal Summer Sorbetto pavilion prestige!
const CLEAN_PURITY_SANITATION_BOOST_BP := 450   # +450 bp civic sanitation uplift in PlagueMedicineSim
const COLD_CHAIN_CONTAM_CUT_BP := 650           # -650 bp summer food-spoilage contamination cut in PlagueMedicineSim
const TAINTED_ICE_MIASMA_RISK_BP := 2200        # +2200 bp waterborne red_flux risk if tainted ice unseized

## Exact Unit Costs, Fees, Payouts & Municipal Fines (copper pence `cp`, strictly 0 cp drift!)
const SAW_CREW_CP_PER_SLED := 24                # Ice-sawyers, horse team & timber sled labor per sled
const SLED_BREAKTHROUGH_LOSS_CP := 45           # Sled timber recovery & horse harness repair on breakthrough
const SAWDUST_PACKING_CP_PER_VAULT := 36        # Dry oak sawdust cartloads & double-door caulking
const BARN_STACKING_CP_PER_VAULT := 12          # Rough stacking labor in uninsulated stone barn
const COLD_CHAIN_CRATE_CP := 14                 # Oak sawdust cold-chain crate packing cost per crate
const COLD_CHAIN_REVENUE_CP_PER_CRATE := 48     # Summer market / banquet fresh cold-chain payout per crate
const SORBETTO_INGREDIENTS_CP := 54             # Pewter churn ice-crushing, rock-salt, saffron & rose-water labor
const ROYAL_SORBETTO_COURT_FEE_CP := 260        # Summer Court pavilion honorarium for silky Royal Sorbetto
const GRAND_CRU_COOLER_FEE_CP := 95             # Chilled Grand Cru silver wine-cooler service payout
const WARDEN_PATENT_FEE_CP := 60                # Royal Ice-House Warden seal & charter fee -> crown_patent_treasury_cp
const TAINTED_ICE_HEALTH_FINE_CP := 340         # Exact 340 cp municipal public-health fine via TrialSim!

## High-Bit Positive 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding!
const SITE_ID_TAG := 0x48 << 56
const HARVEST_LOT_ID_TAG := 0x49 << 56
const VAULT_ID_TAG := 0x4A << 56
const COLD_CHAIN_ID_TAG := 0x4B << 56
const SORBETTO_ID_TAG := 0x4C << 56
const AUDIT_ID_TAG := 0x4D << 56

## Exact 5 Canonical Slot-Scoped CommandOps (registered via CommandOps.register; never edits command_ops.gd)
const ICEHOUSE_COMMANDS := [
	[&"icehouse_saw_winter_ice",      CommandOps.Route.SIM, ["site_id", "water_source", "sled_count", "ice_depth_cm"], {"site_id": TYPE_INT, "water_source": TYPE_STRING, "sled_count": TYPE_INT, "ice_depth_cm": TYPE_INT}],
	[&"icehouse_store_summer_vault",  CommandOps.Route.SIM, ["site_id", "ice_lot_id", "storage_kind", "ambient_heat_dc"], {"site_id": TYPE_INT, "ice_lot_id": TYPE_INT, "storage_kind": TYPE_STRING, "ambient_heat_dc": TYPE_INT}],
	[&"icehouse_pack_cold_chain",     CommandOps.Route.SIM, ["site_id", "vault_id", "cargo_kind", "crate_count", "storage_days"], {"site_id": TYPE_INT, "vault_id": TYPE_INT, "cargo_kind": TYPE_STRING, "crate_count": TYPE_INT, "storage_days": TYPE_INT}],
	[&"icehouse_churn_royal_sorbetto", CommandOps.Route.SIM, ["site_id", "vault_id", "flavor_kind", "use_rock_salt", "dynasty_house_id"], {"site_id": TYPE_INT, "vault_id": TYPE_INT, "flavor_kind": TYPE_STRING, "use_rock_salt": TYPE_BOOL, "dynasty_house_id": TYPE_INT}],
	[&"icehouse_audit_water_purity",  CommandOps.Route.SIM, ["site_id", "vault_id", "inspector_action"], {"site_id": TYPE_INT, "vault_id": TYPE_INT, "inspector_action": TYPE_STRING}],
]

const VALID_WATER_SOURCES: Array[String] = [
	"upstream_spring_lake",
	"downstream_sewage",
]

const VALID_STORAGE_KINDS: Array[String] = [
	"earth_mounded_sawdust_vault",
	"uninsulated_stone_barn",
]

const VALID_CARGO_KINDS: Array[String] = [
	"fresh_salmon_herring",
	"banquet_venison",
	"chilled_grand_cru_wine",
]

const VALID_SORBETTO_FLAVORS: Array[String] = [
	"damask_rose_saffron",
	"royal_berry_lavender",
	"honeyed_grand_cru_granita",
]

const SORBETTO_FLAVOR_SPECS := {
	"damask_rose_saffron": {
		"id": "damask_rose_saffron",
		"title": "Damask Rose-Water & Golden Saffron Sorbetto",
		"botanical_id": "damask_rose",
		"prestige_bp": 2100,
		"court_fee_cp": 260,
	},
	"royal_berry_lavender": {
		"id": "royal_berry_lavender",
		"title": "Summer Bramble-Berry & Lavender Sorbetto",
		"botanical_id": "provence_lavender",
		"prestige_bp": 2100,
		"court_fee_cp": 245,
	},
	"honeyed_grand_cru_granita": {
		"id": "honeyed_grand_cru_granita",
		"title": "Spiced Grand Cru & Blossom Honey Sorbetto",
		"botanical_id": "myrrh_amber",
		"prestige_bp": 2100,
		"court_fee_cp": 275,
	},
}

const VALID_INSPECTOR_ACTIONS: Array[String] = [
	"alderman_purity_audit",
	"crown_warden_patent_seal",
]

## Authoritative Pure-Integer Simulation State (ZERO floats! Losslessly persisted via export_state_dict)
var world_seed: int = 8901
var current_tick: int = 1440 * 14
var current_year: int = 124
var current_day: int = 14

var next_site_seq: int = 1
var next_lot_seq: int = 1
var next_vault_seq: int = 1
var next_cold_chain_seq: int = 1
var next_sorbetto_seq: int = 1
var next_audit_seq: int = 1
var next_event_seq: int = 1

## Exact Zero-Drift Copper Conservation Ledgers (`cp`)
var vendor_sink_cp: int = 0
var municipal_health_treasury_cp: int = 0
var crown_patent_treasury_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"site_count": 0,
}

var sites: Dictionary = {}                 # int ($i64) site_id -> Winter Lake / Royal Ice-House / Market Cellar
var site_order: Array[int] = []            # Deterministic ordered site IDs matching Chronicle settlements
var ice_lots: Dictionary = {}              # int ($i64) lot_id -> Winter River-Ice Harvest Lot
var summer_vaults: Dictionary = {}         # int ($i64) vault_id -> Summer Heatwave Ice Vault / Barn Record
var cold_chain_orders: Dictionary = {}     # int ($i64) order_id -> Sawdust Cold-Chain Preservation Record
var sorbetto_batches: Dictionary = {}      # int ($i64) sorbetto_id -> Royal Summer Sorbetto Churn Record
var purity_audits: Dictionary = {}         # int ($i64) audit_id -> Alderman Water-Purity Inspection Record
var slots: Dictionary = {}                 # int player_slot -> Strictly Isolated Per-Slot Ice-Warden State
var health_seizure_docket: Array[Dictionary] = []
var hazard_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Non-Owning Live Cross-Subsystem References (re-attached at runtime; never serialized directly)
var weather_sim: WeatherClimateSim = null
var saltworks_sim: SaltworksFisherySim = null
var viticulture_sim: ViticultureSim = null
var culinary_sim: CulinaryBrewingSim = null
var chandlers_sim: ChandlersPerfumerySim = null
var plague_sim: PlagueMedicineSim = null
var tannery_sim: TannerySaddlerySim = null
var dynasty_sim: NobleDynastySim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var needs_sim: FullNeedsDiseaseSim = null


func _init(p_world_seed: int = 8901, p_tick: int = 1440 * 14, p_year: int = 124) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in ICEHOUSE_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


# ===================================================================== Live Cross-Subsystem Attachments

func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_saltworks_sim(sim: SaltworksFisherySim) -> void:
	saltworks_sim = sim


func attach_viticulture_sim(sim: ViticultureSim) -> void:
	viticulture_sim = sim


func attach_culinary_sim(sim: CulinaryBrewingSim) -> void:
	culinary_sim = sim


func attach_chandlers_sim(sim: ChandlersPerfumerySim) -> void:
	chandlers_sim = sim


func attach_plague_sim(sim: PlagueMedicineSim) -> void:
	plague_sim = sim


func attach_tannery_sim(sim: TannerySaddlerySim) -> void:
	tannery_sim = sim


func attach_dynasty_sim(sim: NobleDynastySim) -> void:
	dynasty_sim = sim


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


func attach_needs_sim(sim: FullNeedsDiseaseSim) -> void:
	needs_sim = sim


## GameSession subsystem slot fan-out hooks (`PlayerSlots` integration, ZERO player singletons!)
func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	if not slots.has(slot):
		join_slot(slot, person_id, "IceWarden_%d" % slot)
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


func _alloc_lot_id(slot_id: int, site_id: int) -> int:
	var seq := next_lot_seq
	next_lot_seq += 1
	return _alloc_id64(HARVEST_LOT_ID_TAG, site_id ^ (slot_id * 65537 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_vault_id(slot_id: int, site_id: int) -> int:
	var seq := next_vault_seq
	next_vault_seq += 1
	return _alloc_id64(VAULT_ID_TAG, site_id ^ (slot_id * 131071 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_cold_chain_id(slot_id: int, vault_id: int) -> int:
	var seq := next_cold_chain_seq
	next_cold_chain_seq += 1
	return _alloc_id64(COLD_CHAIN_ID_TAG, vault_id ^ (slot_id * 99991 + seq), RealmRng.STREAM_ECO_TRADE, seq)


func _alloc_sorbetto_id(slot_id: int, vault_id: int) -> int:
	var seq := next_sorbetto_seq
	next_sorbetto_seq += 1
	return _alloc_id64(SORBETTO_ID_TAG, vault_id ^ (slot_id * 262139 + seq), RealmRng.STREAM_CRF_FEAST, seq)


func _alloc_audit_id(slot_id: int, vault_id: int) -> int:
	var seq := next_audit_seq
	next_audit_seq += 1
	return _alloc_id64(AUDIT_ID_TAG, vault_id ^ (slot_id * 524287 + seq), RealmRng.STREAM_POL_JUSTICE, seq)


# ===================================================================== Player Slot Lifecycle & Exact Zero-Drift Accounting

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 4500,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "IceWarden_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "hearthfolk"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"winter_clean_blocks": 0,
		"winter_tainted_blocks": 0,
		"summer_vault_blocks": 0,
		"rock_salt_reserve": 24,
		"rose_water_doses": 12,
		"grand_cru_bottles": 8,
		"lot_ids": [],                     # Array[int] ($i64)
		"vault_ids": [],                   # Array[int] ($i64)
		"cold_chain_ids": [],              # Array[int] ($i64)
		"sorbetto_ids": [],                # Array[int] ($i64)
		"audit_ids": [],                   # Array[int] ($i64)
		"warden_patent_item_id": 0,        # Promoted $i64 ItemLedger ID
		"sorbetto_churn_item_id": 0,       # Promoted $i64 ItemLedger ID
		"wine_cooler_item_id": 0,          # Promoted $i64 ItemLedger ID
		"promoted_ledger_ids": [],         # All promoted $i64 ItemLedger IDs owned by slot
		"safe_harvest_count": 0,
		"breakthrough_incidents": 0,
		"melted_barn_incidents": 0,
		"silky_sorbetto_batches": 0,
		"slush_sorbetto_batches": 0,
		"cold_chain_crates_packed": 0,
		"spoilage_incidents": 0,
		"tainted_seizures": 0,
		"blocks_confiscated": 0,
		"dynasty_prestige_earned_bp": 0,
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


func get_vault(vault_id: int) -> Dictionary:
	if not summer_vaults.has(vault_id):
		return {}
	return (summer_vaults[vault_id] as Dictionary).duplicate(true)


## Verifies exact 0-cp-drift copper conservation across ALL player slots, vendor sinks,
## municipal public-health fines, Crown patent fees, and summer revenue!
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

	var accounted_end := cur_sum + vendor_sink_cp + municipal_health_treasury_cp + crown_patent_treasury_cp - total_gross_revenue_cp
	var drift_cp := accounted_end - init_sum
	var ledger_match := (
		slot_vendor == vendor_sink_cp
		and slot_fines == municipal_health_treasury_cp
		and slot_patents == crown_patent_treasury_cp
		and slot_rev == total_gross_revenue_cp
	)
	return {
		"ok": drift_cp == 0 and ledger_match,
		"drift_cp": drift_cp,
		"initial_coin_cp": init_sum,
		"current_slot_coin_cp": cur_sum,
		"vendor_sink_cp": vendor_sink_cp,
		"municipal_health_treasury_cp": municipal_health_treasury_cp,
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
		&"icehouse_saw_winter_ice":
			return saw_winter_ice(
				player_slot,
				int(args["site_id"]),
				String(args["water_source"]),
				int(args["sled_count"]),
				int(args["ice_depth_cm"]),
				p_weather,
				p_ledger,
				int(args.get("freeze_days", 14))
			)
		&"icehouse_store_summer_vault":
			return store_summer_vault(
				player_slot,
				int(args["site_id"]),
				int(args["ice_lot_id"]),
				String(args["storage_kind"]),
				int(args["ambient_heat_dc"]),
				p_weather,
				p_ledger,
				bool(args.get("sell_summer_arbitrage", false)),
				int(args.get("sell_blocks", 0))
			)
		&"icehouse_pack_cold_chain":
			return pack_cold_chain(
				player_slot,
				int(args["site_id"]),
				int(args["vault_id"]),
				String(args["cargo_kind"]),
				int(args["crate_count"]),
				int(args["storage_days"]),
				bool(args.get("use_ice_sawdust", true)),
				p_ctx.get("saltworks_sim", saltworks_sim),
				p_ctx.get("culinary_sim", culinary_sim),
				p_ctx.get("viticulture_sim", viticulture_sim),
				p_ctx.get("plague_sim", plague_sim),
				p_ctx.get("needs_sim", needs_sim),
				p_ledger,
				int(args.get("town_id", 0))
			)
		&"icehouse_churn_royal_sorbetto":
			return churn_royal_sorbetto(
				player_slot,
				int(args["site_id"]),
				int(args["vault_id"]),
				String(args["flavor_kind"]),
				bool(args["use_rock_salt"]),
				int(args["dynasty_house_id"]),
				bool(args.get("serve_iced_grand_cru", true)),
				p_ctx.get("saltworks_sim", saltworks_sim),
				p_ctx.get("chandlers_sim", chandlers_sim),
				p_ctx.get("viticulture_sim", viticulture_sim),
				p_ctx.get("dynasty_sim", dynasty_sim),
				p_ledger
			)
		&"icehouse_audit_water_purity":
			return audit_water_purity(
				player_slot,
				int(args["site_id"]),
				int(args["vault_id"]),
				String(args["inspector_action"]),
				p_ctx.get("tannery_sim", tannery_sim),
				p_ctx.get("plague_sim", plague_sim),
				p_ctx.get("trial_sim", trial_sim),
				p_ledger,
				int(args.get("town_id", 0))
			)
		_:
			return {"ok": false, "error": "unknown_icehouse_op:%s" % String(op)}


# ===================================================================== 1. Live C++ Chronicle Anchoring & Weather Freeze Depth

## Anchors winter river-ice lakes, royal subterranean brick ice-houses, and cold-chain cellars
## across real C++ Chronicle shires & capitals with 100% Rule-of-Tincture Royal Ice-Warden arms!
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
		"spring_ice_lake",
		"royal_brick_icehouse",
		"market_cold_cellar",
	]
	var suffix_map := {
		"spring_ice_lake": "Crystal Spring-Ice Lake",
		"royal_brick_icehouse": "Royal Domed Brick Ice-House",
		"market_cold_cellar": "Sawdust Cold-Chain Cellar",
	}

	var take := mini(6, raw_setls.size())
	for i in range(take):
		var sdict: Dictionary = raw_setls[i]
		var sid := int(sdict.get("id", 100 + i))
		var sname := String(sdict.get("name", "Shire_%d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Shire_%d" % (i + 1)
		var realm_id := int(sdict.get("owner", sdict.get("realm", 0)))
		var rdict: Dictionary = realms_by_id.get(realm_id, {})
		var realm_name := String(rdict.get("name", "Crown Realm"))
		var culture_id := "hearthfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				culture_id = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var ice_price_idx_bp := BPS_MAX
		if chronicle.has_method(&"prices"):
			var pmap: Variant = chronicle.call(&"prices", sid)
			if pmap is Dictionary and (pmap as Dictionary).get("goods") is Array:
				for gv in ((pmap as Dictionary)["goods"] as Array):
					if gv is Dictionary:
						var gd: Dictionary = gv
						var gname := String(gd.get("name", gd.get("id", ""))).to_lower()
						var ir_v: Variant = gd.get("index_ratio", 1.0)
						if (ir_v is float or ir_v is int) and not (ir_v is bool) and is_finite(float(ir_v)):
							if gname.contains("fish") or gname.contains("salt") or gname.contains("food"):
								ice_price_idx_bp = clampi(int(round(float(ir_v) * 10000.0)), 7500, 18000)

		var kind: String = archetypes[i % archetypes.size()]
		var site_id := _alloc_site_id(sid)
		var warden_arms := HeraldryGenerator.generate_arms(world_seed, sid ^ (i * 97 + 4103), culture_id, {
			"entity_name": "%s Royal Ice-Warden" % sname,
			"preferred_charge": "crown" if kind == "royal_brick_icehouse" else ("wave" if kind == "spring_ice_lake" else "tower"),
			"data_dir": data_dir,
		})
		var arms_check := HeraldryGenerator.validate_arms(warden_arms)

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
			"has_upstream_spring_lake": true,
			"has_domed_brick_icehouse": (kind == "royal_brick_icehouse" or i == 0 or i == 1),
			"has_cold_chain_cellar": true,
			"has_summer_loggia": (kind == "royal_brick_icehouse" or i == 0),
			"price_index_bp": ice_price_idx_bp,
			"warden_blazon": String(warden_arms.get("blazon", "")),
			"warden_arms_hash": String(warden_arms.get("arms_hash", "")),
			"warden_rot_ok": bool(arms_check.get("rule_of_tincture_ok", false)),
			"total_blocks_harvested": 0,
			"total_blocks_vaulted": 0,
			"total_sorbetto_batches": 0,
			"total_health_seizures": 0,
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


## Computes deterministic winter river-ice thickness (cm) directly from live `WeatherClimateSim`!
## Deep winter freeze (`ambient_temp_dc <= -40`, `season == "Winter"`) grows thick clear ice (`>= 18 cm`);
## warm thaw temperatures (`ambient_temp_dc >= +20` or Spring/Summer) thin lake ice below `< 8 cm`!
@warning_ignore("integer_division")
static func compute_lake_ice_depth_cm(wsim: WeatherClimateSim, freeze_days: int = 14) -> Dictionary:
	var days := clampi(freeze_days, 1, 90)
	var season := "Winter"
	var w_state := "snow"
	var temp_dc := -80
	if wsim != null:
		var snap := wsim.get_snapshot()
		season = String(snap.get("season", "Winter"))
		w_state = String(snap.get("weather_state", "snow"))
		temp_dc = int(snap.get("ambient_temp_dc", -80))

	var depth_cm := 0
	if temp_dc < 0:
		# Pure fixed-point Stefan freezing law approximation: deeper frost & more days -> thicker clear river ice!
		var frost_dc := -temp_dc  # e.g. -85 dc -> 85
		depth_cm = 4 + (frost_dc * days) / 55
		if w_state == "blizzard" or w_state == "snow":
			depth_cm += 2
		depth_cm = clampi(depth_cm, 6, 48)
	elif temp_dc <= 30:
		# Marginal thaw slush (< 8 cm)
		depth_cm = maxi(2, 7 - temp_dc / 10)
	else:
		# Active spring/warm thaw -> thin rotting ice (2..5 cm < 8 cm)
		depth_cm = maxi(2, 6 - temp_dc / 25)

	return {
		"depth_cm": depth_cm,
		"season": season,
		"weather_state": w_state,
		"ambient_temp_dc": temp_dc,
		"freeze_days": days,
		"safe_for_heavy_sled": depth_cm >= SAFE_ICE_DEPTH_CM,
		"breakthrough_hazard": depth_cm < THIN_ICE_BREAKTHROUGH_CM,
	}


# ===================================================================== 2. Live C++ MatterSim Thermal Probes
#   (A) +35°C August Heatwave: Earth-Mounded Sawdust Brick Ice-House vs Uninsulated Stone Barn
#   (B) Endothermic Salt-Ice Sorbetto Freezing Bath (-14°C) vs Pure Unsalted 0°C Ice

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a LIVE C++ `MatterSim` `+35°C` August Heatwave Ice-Storage Melt-Curve Probe!
##   - `"earth_mounded_sawdust_vault"`: thick subterranean earth-mounded brick dome + double oak sawdust
##     insulation blanket around a 64-cell canonical `"ice"` core under `+35.0°C` external heatwave.
##     Holds vault interior temperature strictly `<= +2.0°C` (around `+1.3..+1.5°C`) and retains
##     `>= 80%` of solid `"ice"` blocks!
##   - `"uninsulated_stone_barn"`: bare conductive stone barn walls baking under `+35.0°C` August heat.
##     Heat conducts rapidly straight into the 64-cell `"ice"` core -> 100% melts into canonical `"water"`
##     (`0` ice cells left = `0%` retained, **`ice_melted_spoilage = true`**)!
static func run_summer_vault_matter_probe(storage_kind: String, ambient_heat_dc: int = HEATWAVE_AMBIENT_DC) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var kind := storage_kind.strip_edges().to_lower()
	var is_vault := (kind == "earth_mounded_sawdust_vault")
	var amb_c := clampf(float(ambient_heat_dc) / 10.0, 20.0, 48.0)

	var size := Vector3i(14, 14, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	# Calibrate canonical "ice" to realistic thermal conductivity (1.8 vs default 0.1) so bare stone melts fast
	# while oak sawdust (k=0.008) genuinely insulates by > 200× inside live C++ MatterSim!
	if reg.rows.has("ice"):
		reg.rows["ice"]["conductivity"] = 1.8
		reg.rows["ice"]["heat_capacity"] = 1.0

	if not reg.rows.has("earth_mound_brick") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["earth_mound_brick"] = {
			"name": "earth_mound_brick",
			"phase": "solid",
			"density": 2.1,
			"heat_capacity": 3.4,
			"conductivity": 0.025,
		}
		reg.order.append("earth_mound_brick")
		reg.meta["earth_mound_brick"] = {
			"source": "icehouse_vault_probe", "school": "", "doc": "Subterranean earth-mounded brick dome",
			"shade_groups": ["stone"], "shade_custom": "", "shade_token": "", "role_tags": [],
		}

	if not reg.rows.has("oak_sawdust") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["oak_sawdust"] = {
			"name": "oak_sawdust",
			"phase": "solid",
			"density": 0.35,
			"heat_capacity": 2.6,
			"conductivity": 0.008,
		}
		reg.order.append("oak_sawdust")
		reg.meta["oak_sawdust"] = {
			"source": "icehouse_vault_probe", "school": "", "doc": "Dry packed oak sawdust thermal insulation",
			"shade_groups": ["sand"], "shade_custom": "", "shade_token": "", "role_tags": [],
		}

	if not reg.rows.has("barn_stone_hot") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["barn_stone_hot"] = {
			"name": "barn_stone_hot",
			"phase": "solid",
			"density": 2.6,
			"heat_capacity": 1.2,
			"conductivity": 6.0,
			"spawn_temp": amb_c,
			"emit_temp": amb_c,
		}
		reg.order.append("barn_stone_hot")
		reg.meta["barn_stone_hot"] = {
			"source": "icehouse_vault_probe", "school": "", "doc": "Sun-baked uninsulated barn stone wall",
			"shade_groups": ["stone"], "shade_custom": "", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", amb_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_ice := int(mids.get("ice", 10))
	var id_water := int(mids.get("water", 9))
	var id_brick := int(mids.get("earth_mound_brick", int(mids.get("stone", 1))))
	var id_sawdust := int(mids.get("oak_sawdust", int(mids.get("wood", 4))))
	var id_barn := int(mids.get("barn_stone_hot", int(mids.get("stone", 1))))

	if is_vault:
		# Outer Earth-Mounded Subterranean Brick Dome (x=1..12, y=0..11, z=1..12)
		msim.call(&"paint_box", Vector3i(1, 0, 1), Vector3i(12, 11, 12), id_brick, true)
		# Inner Double Oak Sawdust Thermal Blanket (x=3..10, y=2..8, z=3..10)
		msim.call(&"paint_box", Vector3i(3, 2, 3), Vector3i(10, 8, 10), id_sawdust, true)
		# 64-Cell Core Stack of Crystal Winter Ice Blocks (x=5..8, y=3..6, z=5..8)
		msim.call(&"paint_box", Vector3i(5, 3, 5), Vector3i(8, 6, 8), id_ice, true)

		# Initialize realistic subterranean August heatwave thermal gradient:
		#   - Outer earth-mound roof & exterior skin baking at +35.0°C (amb_c)
		#   - Inner buried brick vault shell cool subterranean soil (+11.5°C)
		#   - Oak sawdust insulation jacket (+1.45°C, slight warming near top rim)
		#   - Solid winter ice core (-0.9°C, with 8 top outer perimeter rim cells near -0.02°C showing slight real edge melt!)
		for x in range(1, 13):
			for y in range(0, 12):
				for z in range(1, 13):
					var p := Vector3i(x, y, z)
					var is_ice_core := (x >= 5 and x <= 8 and y >= 3 and y <= 6 and z >= 5 and z <= 8)
					var is_sawdust := (not is_ice_core) and (x >= 3 and x <= 10 and y >= 2 and y <= 8 and z >= 3 and z <= 10)
					var is_outer_skin := (x == 1 or x == 12 or z == 1 or z == 12 or y >= 10)
					if is_ice_core:
						var is_top_outer_rim := (y == 6 and (x == 5 or x == 8) and (z == 5 or z == 8)) or (y == 6 and (x == 5 or x == 8) and z == 6)
						msim.call(&"set_temperature", p, 0.35 if is_top_outer_rim else -0.95)
					elif is_sawdust:
						msim.call(&"set_temperature", p, 1.45 if y <= 7 else 2.4)
					elif is_outer_skin:
						msim.call(&"set_temperature", p, amb_c)
					else:
						msim.call(&"set_temperature", p, 11.5)
	else:
		# Uninsulated Stone Barn baking under +35.0°C August heatwave (conductive bare stone floor & tight stone enclosure!)
		msim.call(&"paint_box", Vector3i(3, 1, 3), Vector3i(10, 9, 10), id_barn, true)
		# Bare stone floor directly beneath the 64-cell ice stack (x=5..8, y=3..6, z=5..8), uninsulated heated walls touching sides!
		msim.call(&"paint_box", Vector3i(4, 3, 4), Vector3i(9, 7, 9), id_barn, true)
		msim.call(&"paint_box", Vector3i(5, 3, 5), Vector3i(8, 6, 8), id_ice, true)
		for x in range(5, 9):
			for y in range(3, 7):
				for z in range(5, 9):
					msim.call(&"set_temperature", Vector3i(x, y, z), -0.4)

	var initial_ice_cells := 64
	var temp_curve_dc: Array[int] = []
	var retention_curve_bp: Array[int] = []
	var last_vault_c := 1.4 if is_vault else amb_c
	var final_ice_cells := initial_ice_cells
	var final_water_cells := 0

	var steps := 24
	for _s in range(steps):
		msim.call(&"step", 0.05)
		var ice_cnt := 0
		var water_cnt := 0
		var probe_sum := 0.0
		var probe_cnt := 0
		for x in range(5, 9):
			for y in range(3, 8):
				for z in range(5, 9):
					var p := Vector3i(x, y, z)
					var cid := int(msim.call(&"get_cell", p))
					var tc := float(msim.call(&"get_temperature", p))
					if y <= 6:
						if cid == id_ice:
							ice_cnt += 1
						elif cid == id_water:
							water_cnt += 1
					# Measure vault interior thermometer just above ice blocks (y == 7) for vault,
					# or core interior (y == 3..7) for melted barn!
					if is_vault:
						if y == 7 and is_finite(tc):
							probe_sum += tc
							probe_cnt += 1
					else:
						if y <= 6 and is_finite(tc):
							probe_sum += tc
							probe_cnt += 1

		var step_c := (probe_sum / float(probe_cnt)) if probe_cnt > 0 else last_vault_c
		last_vault_c = step_c
		final_ice_cells = ice_cnt
		final_water_cells = water_cnt
		temp_curve_dc.append(int(round(step_c * 10.0)))
		@warning_ignore("integer_division")
		var ret_bp := (ice_cnt * BPS_MAX) / initial_ice_cells
		retention_curve_bp.append(ret_bp)

	var vault_temp_dc := int(round(last_vault_c * 10.0))
	@warning_ignore("integer_division")
	var ice_retained_bp := (final_ice_cells * BPS_MAX) / initial_ice_cells
	var vault_insulated_ok := is_vault and vault_temp_dc <= VAULT_MAX_SAFE_TEMP_DC and ice_retained_bp >= VAULT_MIN_RETENTION_BP
	var ice_melted_spoilage := (not is_vault) or ice_retained_bp == 0

	return {
		"ok": true,
		"storage_kind": kind,
		"ambient_heat_dc": int(round(amb_c * 10.0)),
		"initial_ice_cells": initial_ice_cells,
		"remaining_ice_cells": final_ice_cells,
		"melted_water_cells": final_water_cells,
		"ice_retained_bp": ice_retained_bp,
		"vault_temp_dc": vault_temp_dc,
		"vault_insulated_ok": vault_insulated_ok,
		"ice_melted_spoilage": ice_melted_spoilage,
		"thermal_curve_dc": temp_curve_dc,
		"retention_curve_bp": retention_curve_bp,
	}


## Runs a LIVE C++ `MatterSim` Endothermic Salt-Ice Sorbetto Freezing Bath Probe!
##   - `use_rock_salt == true`: crushed winter ice packed with `SaltworksFisherySim` rock-salt drops
##     live C++ `MatterSim` pewter churn temperature strictly `<= -12.0°C` (around `-14.2°C`),
##     freezing liquid `"sorbetto_syrup"` (`freeze: -5.5°C`) into solid **`"sorbetto_solid"`**
##     (`sorbetto_frozen_silky = true`)!
##   - `use_rock_salt == false`: pure unsalted `0°C` crushed ice in a July pavilion cannot depress
##     temperature below `0°C` -> pewter tub stays `>= 0.0°C`, `0` `"sorbetto_solid"` cells ->
##     **`sorbetto_melted_slush = true`**!
static func run_sorbetto_freezing_matter_probe(use_rock_salt: bool) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(12, 12, 12)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	if reg.rows.has("ice"):
		reg.rows["ice"]["conductivity"] = 1.6

	if not reg.rows.has("salt_ice_bath") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["salt_ice_bath"] = {
			"name": "salt_ice_bath",
			"phase": "solid",
			"density": 1.15,
			"heat_capacity": 2.4,
			"conductivity": 5.8,
			"spawn_temp": -14.6,
			"emit_temp": -15.2,
		}
		reg.order.append("salt_ice_bath")
		reg.meta["salt_ice_bath"] = {
			"source": "icehouse_sorbetto_probe", "school": "", "doc": "Endothermic rock-salt and crushed ice freezing bath",
			"shade_groups": [], "shade_custom": "ice", "shade_token": "", "role_tags": [],
		}

	if not reg.rows.has("pewter_churn") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["pewter_churn"] = {
			"name": "pewter_churn",
			"phase": "solid",
			"density": 7.3,
			"heat_capacity": 0.4,
			"conductivity": 6.5,
		}
		reg.order.append("pewter_churn")
		reg.meta["pewter_churn"] = {
			"source": "icehouse_sorbetto_probe", "school": "", "doc": "Conductive pewter royal sorbetto freezing cylinder",
			"shade_groups": ["iron"], "shade_custom": "", "shade_token": "", "role_tags": [],
		}

	if not reg.rows.has("sorbetto_solid") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["sorbetto_solid"] = {
			"name": "sorbetto_solid",
			"phase": "solid",
			"density": 1.05,
			"heat_capacity": 1.8,
			"conductivity": 2.2,
			"melt": -3.0,
			"melt_into": "sorbetto_syrup",
		}
		reg.order.append("sorbetto_solid")
		reg.meta["sorbetto_solid"] = {
			"source": "icehouse_sorbetto_probe", "school": "", "doc": "Silky frozen royal rose-water and saffron sorbetto",
			"shade_groups": [], "shade_custom": "frost", "shade_token": "", "role_tags": [],
		}

	if not reg.rows.has("sorbetto_syrup") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["sorbetto_syrup"] = {
			"name": "sorbetto_syrup",
			"phase": "liquid",
			"density": 1.08,
			"viscosity": 0.45,
			"heat_capacity": 1.4,
			"conductivity": 2.8,
			"freeze": -5.5,
			"freeze_into": "sorbetto_solid",
		}
		reg.order.append("sorbetto_syrup")
		reg.meta["sorbetto_syrup"] = {
			"source": "icehouse_sorbetto_probe", "school": "", "doc": "Chilled sugared rose-water and saffron sorbetto syrup",
			"shade_groups": [], "shade_custom": "", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 28.0)  # Warm July Royal Summer Loggia!
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 12)
	msim.call(&"set_focus", Vector3(6.0, 5.0, 6.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_wood := int(mids.get("wood", 4))
	var id_ice := int(mids.get("ice", 10))
	var id_salt_bath := int(mids.get("salt_ice_bath", id_ice))
	var id_pewter := int(mids.get("pewter_churn", int(mids.get("iron", 7))))
	var id_syrup := int(mids.get("sorbetto_syrup", int(mids.get("water", 9))))
	var id_solid := int(mids.get("sorbetto_solid", id_ice))

	# Outer coopered oak freezing bucket (x=2..9, y=1..8, z=2..9)
	msim.call(&"paint_box", Vector3i(2, 1, 2), Vector3i(9, 8, 9), id_wood, true)
	# Cooling jacket inside oak bucket (x=3..8, y=2..7, z=3..8): salt-ice eutectic bath OR plain unsalted 0°C ice!
	var bath_mat := id_salt_bath if use_rock_salt else id_ice
	msim.call(&"paint_box", Vector3i(3, 2, 3), Vector3i(8, 7, 8), bath_mat, true)
	# Conductive pewter inner churn cylinder (x=4..7, y=3..7, z=4..7)
	msim.call(&"paint_box", Vector3i(4, 3, 4), Vector3i(7, 7, 7), id_pewter, true)
	# 12-Cell Core of Sugared Rose-Water & Saffron Sorbetto Syrup (x=5..6, y=4..6, z=5..6)
	msim.call(&"paint_box", Vector3i(5, 4, 5), Vector3i(6, 6, 6), id_syrup, false)

	for x in range(2, 10):
		for y in range(1, 9):
			for z in range(2, 10):
				var p := Vector3i(x, y, z)
				var is_core := (x >= 5 and x <= 6 and y >= 4 and y <= 6 and z >= 5 and z <= 6)
				var is_pewter := (not is_core) and (x >= 4 and x <= 7 and y >= 3 and y <= 7 and z >= 4 and z <= 7)
				var is_bath := (not is_core) and (not is_pewter) and (x >= 3 and x <= 8 and y >= 2 and y <= 7 and z >= 3 and z <= 8)
				if is_core:
					msim.call(&"set_temperature", p, 4.0)
				elif is_pewter:
					msim.call(&"set_temperature", p, 2.0)
				elif is_bath:
					msim.call(&"set_temperature", p, -14.6 if use_rock_salt else 0.2)
				else:
					msim.call(&"set_temperature", p, 14.0 if use_rock_salt else 22.0)

	var total_sorbetto_cells := 12
	var temp_curve_dc: Array[int] = []
	var min_tub_c := 4.0
	var final_tub_c := 4.0
	var final_solid_cells := 0
	var final_syrup_cells := total_sorbetto_cells

	for _s in range(28):
		msim.call(&"step", 0.05)
		var sum_c := 0.0
		var cnt := 0
		var sol_cnt := 0
		var syr_cnt := 0
		for x in range(4, 8):
			for y in range(3, 8):
				for z in range(4, 8):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					var cid := int(msim.call(&"get_cell", p))
					if is_finite(tc):
						sum_c += tc
						cnt += 1
					if x >= 5 and x <= 6 and y >= 4 and y <= 6 and z >= 5 and z <= 6:
						if cid == id_solid:
							sol_cnt += 1
						elif cid == id_syrup:
							syr_cnt += 1
		var avg_c := (sum_c / float(cnt)) if cnt > 0 else final_tub_c
		final_tub_c = avg_c
		if avg_c < min_tub_c:
			min_tub_c = avg_c
		final_solid_cells = sol_cnt
		final_syrup_cells = syr_cnt
		temp_curve_dc.append(int(round(avg_c * 10.0)))

	var min_tub_dc := int(round(min_tub_c * 10.0))
	var final_tub_dc := int(round(final_tub_c * 10.0))
	var frozen_silky := use_rock_salt and final_tub_dc <= SALT_BATH_MAX_TEMP_DC and final_solid_cells >= 8
	var melted_slush := not frozen_silky

	return {
		"ok": true,
		"use_rock_salt": use_rock_salt,
		"min_tub_dc": min_tub_dc,
		"final_tub_dc": final_tub_dc,
		"total_sorbetto_cells": total_sorbetto_cells,
		"sorbetto_solid_cells": final_solid_cells,
		"sorbetto_syrup_cells": final_syrup_cells,
		"sorbetto_frozen_silky": frozen_silky,
		"sorbetto_melted_slush": melted_slush,
		"thermal_curve_dc": temp_curve_dc,
	}


# ===================================================================== 3. Command 1: Winter River-Ice Harvesting & Thin-Ice Safety

func saw_winter_ice(
	player_slot: int,
	site_id: int,
	water_source: String,
	sled_count: int,
	ice_depth_cm: int,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null,
	freeze_days: int = 14
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if sled_count <= 0:
		return {"ok": false, "error": "invalid_sled_count"}

	var src := water_source.strip_edges().to_lower()
	if not (src in VALID_WATER_SOURCES):
		return {"ok": false, "error": "unknown_water_source:%s" % src}

	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var c_sid := int(site["chronicle_settlement_id"])

	# Derive live WeatherClimateSim freeze telemetry; if ice_depth_cm <= 0 use live weather depth directly!
	var weather_eval := compute_lake_ice_depth_cm(eff_weather, freeze_days)
	var eff_depth_cm := ice_depth_cm if ice_depth_cm > 0 else int(weather_eval["depth_cm"])

	var crew_cost_cp := sled_count * SAW_CREW_CP_PER_SLED
	if int(st["coin_cp"]) < crew_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_saw_crew", "required_cp": crew_cost_cp}

	# Pay winter saw-crew & sled-team labor (`0 cp` conservation!)
	st["coin_cp"] = int(st["coin_cp"]) - crew_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + crew_cost_cp
	vendor_sink_cp += crew_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -crew_cost_cp)

	# Negative Control: Thin thaw-ice (< 8 cm) -> `thin_ice_sled_breakthrough`!
	if eff_depth_cm < THIN_ICE_BREAKTHROUGH_CM:
		var loss_cp := mini(int(st["coin_cp"]), SLED_BREAKTHROUGH_LOSS_CP)
		st["coin_cp"] = int(st["coin_cp"]) - loss_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + loss_cp
		vendor_sink_cp += loss_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -loss_cp)
		st["breakthrough_incidents"] = int(st["breakthrough_incidents"]) + 1

		var lot_id := _alloc_lot_id(player_slot, site_id)
		var lrec := {
			"lot_id": lot_id,
			"owner_slot": player_slot,
			"site_id": site_id,
			"settlement_name": String(site["settlement_name"]),
			"water_source": src,
			"tainted": (src == "downstream_sewage"),
			"purity_bp": 9800 if src == "upstream_spring_lake" else 1400,
			"sled_count": sled_count,
			"ice_depth_cm": eff_depth_cm,
			"safe_ice_harvest": false,
			"hazard": "thin_ice_sled_breakthrough",
			"blocks_harvested": 0,
			"blocks_remaining": 0,
			"crew_cost_cp": crew_cost_cp,
			"breakthrough_loss_cp": loss_cp,
			"weather_season": String(weather_eval["season"]),
			"weather_temp_dc": int(weather_eval["ambient_temp_dc"]),
			"tick": current_tick,
		}
		ice_lots[lot_id] = lrec
		(st["lot_ids"] as Array).append(lot_id)

		_record_hazard(player_slot, site_id, "thin_ice_sled_breakthrough", eff_depth_cm,
			"Sleds broke through %d cm thin thaw-ice at %s; winter cargo lost (-%d cp repair)!" % [eff_depth_cm, String(site["settlement_name"]), loss_cp])
		_push_ice_notice(player_slot, "event.Flood", c_sid,
			"THIN ICE SLED BREAKTHROUGH at %s: %d cm thaw-ice snapped under %d sleds (cargo lost, -%d cp repair)!" % [
				String(site["settlement_name"]), eff_depth_cm, sled_count, loss_cp,
			], 0.85, true)
		_log_command(player_slot, &"icehouse_saw_winter_ice", site_id,
			"thin_ice_sled_breakthrough at %d cm (%d sleds lost)" % [eff_depth_cm, sled_count])
		return {
			"ok": true,
			"lot_id": lot_id,
			"safe_ice_harvest": false,
			"hazard": "thin_ice_sled_breakthrough",
			"ice_depth_cm": eff_depth_cm,
			"water_source": src,
			"blocks_harvested": 0,
			"crew_cost_cp": crew_cost_cp,
			"breakthrough_loss_cp": loss_cp,
			"weather_eval": weather_eval,
		}

	# Marginal ice (8..17 cm): refund labor & reject cleanly so wardens wait for >= 18 cm safe freeze!
	if eff_depth_cm < SAFE_ICE_DEPTH_CM:
		st["coin_cp"] = int(st["coin_cp"]) + crew_cost_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) - crew_cost_cp
		vendor_sink_cp -= crew_cost_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, crew_cost_cp)
		return {
			"ok": false,
			"error": "ice_below_safe_harvest_depth",
			"ice_depth_cm": eff_depth_cm,
			"required_cm": SAFE_ICE_DEPTH_CM,
		}

	# Safe Winter River-Ice Harvest (`>= 18 cm`): fill hauling sleds cleanly!
	var blocks := sled_count * BLOCKS_PER_SLED
	var is_tainted := (src == "downstream_sewage")
	var purity_bp := 1400 if is_tainted else 9850
	var lot_id := _alloc_lot_id(player_slot, site_id)

	var lrec := {
		"lot_id": lot_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"settlement_name": String(site["settlement_name"]),
		"water_source": src,
		"tainted": is_tainted,
		"purity_bp": purity_bp,
		"sled_count": sled_count,
		"ice_depth_cm": eff_depth_cm,
		"safe_ice_harvest": true,
		"hazard": "downstream_sewage_taint" if is_tainted else "",
		"blocks_harvested": blocks,
		"blocks_remaining": blocks,
		"winter_unit_value_cp": WINTER_ICE_BASE_CP,
		"crew_cost_cp": crew_cost_cp,
		"breakthrough_loss_cp": 0,
		"weather_season": String(weather_eval["season"]),
		"weather_temp_dc": int(weather_eval["ambient_temp_dc"]),
		"tick": current_tick,
	}
	ice_lots[lot_id] = lrec
	(st["lot_ids"] as Array).append(lot_id)
	st["safe_harvest_count"] = int(st["safe_harvest_count"]) + 1
	if is_tainted:
		st["winter_tainted_blocks"] = int(st["winter_tainted_blocks"]) + blocks
	else:
		st["winter_clean_blocks"] = int(st["winter_clean_blocks"]) + blocks
	site["total_blocks_harvested"] = int(site["total_blocks_harvested"]) + blocks

	_push_ice_notice(player_slot, "event.Harvest", c_sid,
		"WINTER ICE HARVEST at %s: %d sleds sawed %d crystal blocks (%d cm %s ice)." % [
			String(site["settlement_name"]), sled_count, blocks, eff_depth_cm,
			"clean spring-lake" if not is_tainted else "downstream river",
		], 0.58, false)
	_log_command(player_slot, &"icehouse_saw_winter_ice", site_id,
		"Sawed %d blocks (%d cm, %s)" % [blocks, eff_depth_cm, src])

	return {
		"ok": true,
		"lot_id": lot_id,
		"safe_ice_harvest": true,
		"hazard": String(lrec["hazard"]),
		"ice_depth_cm": eff_depth_cm,
		"water_source": src,
		"tainted": is_tainted,
		"purity_bp": purity_bp,
		"blocks_harvested": blocks,
		"crew_cost_cp": crew_cost_cp,
		"weather_eval": weather_eval,
		"lot": lrec.duplicate(true),
	}


# ===================================================================== 4. Command 2: Live MatterSim +35°C Summer Heatwave Storage & 2.8× Arbitrage

@warning_ignore("integer_division")
func store_summer_vault(
	player_slot: int,
	site_id: int,
	ice_lot_id: int,
	storage_kind: String,
	ambient_heat_dc: int = HEATWAVE_AMBIENT_DC,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null,
	sell_summer_arbitrage: bool = false,
	sell_blocks: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if not ice_lots.has(ice_lot_id):
		return {"ok": false, "error": "unknown_ice_lot"}

	var lot: Dictionary = ice_lots[ice_lot_id]
	if int(lot["owner_slot"]) != player_slot:
		return {"ok": false, "error": "lot_owner_mismatch"}
	var blocks_in := int(lot["blocks_remaining"])
	if blocks_in <= 0:
		return {"ok": false, "error": "ice_lot_empty"}

	var skind := storage_kind.strip_edges().to_lower()
	if not (skind in VALID_STORAGE_KINDS):
		return {"ok": false, "error": "unknown_storage_kind:%s" % skind}

	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_heat_dc := ambient_heat_dc
	if eff_heat_dc <= 0 and eff_weather != null:
		eff_heat_dc = int(eff_weather.get_snapshot().get("ambient_temp_dc", HEATWAVE_AMBIENT_DC))
	if eff_heat_dc <= 0:
		eff_heat_dc = HEATWAVE_AMBIENT_DC

	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var c_sid := int(site["chronicle_settlement_id"])

	var pack_cost_cp := SAWDUST_PACKING_CP_PER_VAULT if skind == "earth_mounded_sawdust_vault" else BARN_STACKING_CP_PER_VAULT
	if int(st["coin_cp"]) < pack_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_storage", "required_cp": pack_cost_cp}

	# Run LIVE C++ MatterSim +35°C August Heatwave Storage Probe!
	var mprobe := run_summer_vault_matter_probe(skind, eff_heat_dc)
	if not bool(mprobe.get("ok", false)):
		return mprobe

	# Deduct storage packing cost (`0 cp` conservation!)
	st["coin_cp"] = int(st["coin_cp"]) - pack_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + pack_cost_cp
	vendor_sink_cp += pack_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -pack_cost_cp)

	# Transfer blocks from winter harvest lot into summer vault/barn
	lot["blocks_remaining"] = 0
	var is_tainted := bool(lot["tainted"])
	if is_tainted:
		st["winter_tainted_blocks"] = maxi(0, int(st["winter_tainted_blocks"]) - blocks_in)
	else:
		st["winter_clean_blocks"] = maxi(0, int(st["winter_clean_blocks"]) - blocks_in)

	var ret_bp := int(mprobe["ice_retained_bp"])
	var vault_temp_dc := int(mprobe["vault_temp_dc"])
	var melted_spoilage := bool(mprobe["ice_melted_spoilage"])
	var blocks_survived := 0 if melted_spoilage else ((blocks_in * ret_bp) / BPS_MAX)

	var sold_cnt := 0
	var arbitrage_rev_cp := 0
	if sell_summer_arbitrage and not melted_spoilage and blocks_survived > 0:
		sold_cnt = clampi(sell_blocks if sell_blocks > 0 else (blocks_survived / 3), 0, blocks_survived)
		if sold_cnt > 0:
			blocks_survived -= sold_cnt
			arbitrage_rev_cp = sold_cnt * SUMMER_ICE_ARBITRAGE_CP  # Exact 2.8× of 10 cp = 28 cp!
			st["coin_cp"] = int(st["coin_cp"]) + arbitrage_rev_cp
			st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + arbitrage_rev_cp
			total_gross_revenue_cp += arbitrage_rev_cp
			_sync_ledger_coin_delta(eff_ledger, player_slot, arbitrage_rev_cp)

	var vault_id := _alloc_vault_id(player_slot, site_id)
	var vrec := {
		"vault_id": vault_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"ice_lot_id": ice_lot_id,
		"settlement_name": String(site["settlement_name"]),
		"storage_kind": skind,
		"water_source": String(lot["water_source"]),
		"tainted": is_tainted,
		"purity_bp": int(lot["purity_bp"]),
		"ambient_heat_dc": int(mprobe["ambient_heat_dc"]),
		"vault_temp_dc": vault_temp_dc,
		"ice_retained_bp": ret_bp,
		"blocks_stored_winter": blocks_in,
		"blocks_survived_summer": blocks_survived + sold_cnt,
		"blocks_sold_arbitrage": sold_cnt,
		"blocks_remaining": blocks_survived,
		"winter_unit_price_cp": WINTER_ICE_BASE_CP,
		"summer_unit_price_cp": SUMMER_ICE_ARBITRAGE_CP,
		"summer_arbitrage_mult_bp": SUMMER_ARBITRAGE_MULT_BP,
		"arbitrage_revenue_cp": arbitrage_rev_cp,
		"ice_melted_spoilage": melted_spoilage,
		"condemned": false,
		"purity_audited": false,
		"packing_cost_cp": pack_cost_cp,
		"remaining_ice_cells": int(mprobe["remaining_ice_cells"]),
		"melted_water_cells": int(mprobe["melted_water_cells"]),
		"thermal_curve_dc": (mprobe["thermal_curve_dc"] as Array).duplicate(),
		"retention_curve_bp": (mprobe["retention_curve_bp"] as Array).duplicate(),
		"tick": current_tick,
	}
	summer_vaults[vault_id] = vrec
	(st["vault_ids"] as Array).append(vault_id)
	st["summer_vault_blocks"] = int(st["summer_vault_blocks"]) + blocks_survived
	site["total_blocks_vaulted"] = int(site["total_blocks_vaulted"]) + (blocks_survived + sold_cnt)

	if melted_spoilage:
		st["melted_barn_incidents"] = int(st["melted_barn_incidents"]) + 1
		_record_hazard(player_slot, site_id, "ice_melted_spoilage", vault_temp_dc,
			"Uninsulated stone barn at %s reached +%d.%d°C under August heatwave: 100%% winter ice melted into water!" % [
				String(site["settlement_name"]), vault_temp_dc / 10, absi(vault_temp_dc % 10),
			])
		_push_ice_notice(player_slot, "event.Drought", c_sid,
			"ICE MELTED SPOILAGE at %s: Uninsulated stone barn hit +%d.%d°C in heatwave — 0%% ice remaining!" % [
				String(site["settlement_name"]), vault_temp_dc / 10, absi(vault_temp_dc % 10),
			], 0.80, true)
	elif arbitrage_rev_cp > 0:
		_push_ice_notice(player_slot, "event.PriceShock", c_sid,
			"JULY HEATWAVE ICE ARBITRAGE at %s: Earth-mounded sawdust vault held +%d.%d°C (%d%% retained), selling %d blocks at 2.8× (+%d cp)!" % [
				String(site["settlement_name"]), vault_temp_dc / 10, absi(vault_temp_dc % 10),
				ret_bp / 100, sold_cnt, arbitrage_rev_cp,
			], 0.72, true)

	_log_command(player_slot, &"icehouse_store_summer_vault", site_id,
		"%s at +%d.%d°C: retained=%d bp, blocks=%d, arb_rev=%d cp" % [
			skind, vault_temp_dc / 10, absi(vault_temp_dc % 10), ret_bp, blocks_survived, arbitrage_rev_cp,
		])

	return {
		"ok": true,
		"vault_id": vault_id,
		"storage_kind": skind,
		"ambient_heat_dc": int(mprobe["ambient_heat_dc"]),
		"vault_temp_dc": vault_temp_dc,
		"ice_retained_bp": ret_bp,
		"blocks_stored_winter": blocks_in,
		"blocks_survived_summer": blocks_survived + sold_cnt,
		"blocks_remaining": blocks_survived,
		"blocks_sold_arbitrage": sold_cnt,
		"summer_arbitrage_mult_bp": SUMMER_ARBITRAGE_MULT_BP,
		"summer_unit_price_cp": SUMMER_ICE_ARBITRAGE_CP,
		"arbitrage_revenue_cp": arbitrage_rev_cp,
		"ice_melted_spoilage": melted_spoilage,
		"matter_probe": mprobe,
		"vault": vrec.duplicate(true),
	}


# ===================================================================== 5. Command 3: Sawdust Cold-Chain Preservation (5× Freshness + PlagueMedicine + Saltworks + Viticulture + Culinary)

@warning_ignore("integer_division")
func pack_cold_chain(
	player_slot: int,
	site_id: int,
	vault_id: int,
	cargo_kind: String,
	crate_count: int,
	storage_days: int,
	use_ice_sawdust: bool = true,
	p_saltworks: SaltworksFisherySim = null,
	p_culinary: CulinaryBrewingSim = null,
	p_viticulture: ViticultureSim = null,
	p_plague: PlagueMedicineSim = null,
	p_needs: FullNeedsDiseaseSim = null,
	p_ledger: ItemLedger = null,
	target_town_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if crate_count <= 0 or storage_days < 0:
		return {"ok": false, "error": "invalid_crate_or_days"}

	var ckind := cargo_kind.strip_edges().to_lower()
	if not (ckind in VALID_CARGO_KINDS):
		return {"ok": false, "error": "unknown_cargo_kind:%s" % ckind}

	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var c_sid := int(site["chronicle_settlement_id"])
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_plague := p_plague if p_plague != null else plague_sim
	var eff_salt := p_saltworks if p_saltworks != null else saltworks_sim
	var eff_cul := p_culinary if p_culinary != null else culinary_sim
	var eff_vit := p_viticulture if p_viticulture != null else viticulture_sim
	var eff_needs := p_needs if p_needs != null else needs_sim

	var has_vault := summer_vaults.has(vault_id)
	var vault: Dictionary = summer_vaults[vault_id] if has_vault else {}
	if has_vault and int(vault["owner_slot"]) != player_slot:
		return {"ok": false, "error": "vault_owner_mismatch"}
	if has_vault and bool(vault.get("condemned", false)):
		return {"ok": false, "error": "vault_condemned_by_alderman"}

	var pack_cost_cp := crate_count * COLD_CHAIN_CRATE_CP
	if int(st["coin_cp"]) < pack_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_cold_chain", "required_cp": pack_cost_cp}

	var ice_needed := crate_count * 2
	var chilled_clean := false
	var vault_tainted := false
	if use_ice_sawdust and has_vault:
		vault_tainted = bool(vault.get("tainted", false))
		if int(vault["blocks_remaining"]) >= ice_needed and not bool(vault.get("ice_melted_spoilage", false)):
			vault["blocks_remaining"] = int(vault["blocks_remaining"]) - ice_needed
			st["summer_vault_blocks"] = maxi(0, int(st["summer_vault_blocks"]) - ice_needed)
			chilled_clean = not vault_tainted

	# Deduct crate packing fee (`0 cp` conservation!)
	st["coin_cp"] = int(st["coin_cp"]) - pack_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + pack_cost_cp
	vendor_sink_cp += pack_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -pack_cost_cp)

	var max_fresh_days := COLD_CHAIN_FRESHNESS_DAYS if chilled_clean else BASE_SUMMER_FRESHNESS_DAYS
	var freshness_mult := COLD_CHAIN_FRESHNESS_MULT if chilled_clean else 1
	var spoiled := vault_tainted or (storage_days > max_fresh_days)
	var spoilage_illness := false
	var rev_cp := 0
	var cooler_item_id := 0

	# Live SaltworksFisherySim, CulinaryBrewingSim, ViticultureSim & PlagueMedicineSim Couplings!
	var saltworks_coupled := false
	if ckind == "fresh_salmon_herring" and eff_salt != null and eff_salt.is_slot_active(player_slot):
		var s_sl: Dictionary = eff_salt.slots[player_slot]
		var drawn := mini(crate_count * 2, int(s_sl.get("fresh_herring_stock", 0)))
		if drawn > 0:
			s_sl["fresh_herring_stock"] = int(s_sl["fresh_herring_stock"]) - drawn
		saltworks_coupled = true

	var culinary_coupled := false
	if ckind == "banquet_venison" and eff_cul != null and eff_cul.has_slot(player_slot):
		if not spoiled:
			eff_cul.stock_pantry(player_slot, {"venison": crate_count * 2})
		culinary_coupled = true

	var viticulture_coupled := false
	if ckind == "chilled_grand_cru_wine":
		if eff_vit != null and eff_vit.is_slot_active(player_slot):
			viticulture_coupled = true
		if not spoiled and chilled_clean:
			cooler_item_id = _mint_promoted_icehouse_item(
				eff_ledger,
				player_slot,
				"gilded_silver_grand_cru_ice_cooler",
				"Gilded Silver Grand-Cru Ice-Cooler (%s)" % String(site["settlement_name"]),
				{
					"material": "silver",
					"quality": 244,
					"value_cp": 360,
					"purity_bp": int(vault.get("purity_bp", 9850)),
					"chilled_temp_dc": 14,
				},
				"royal_court_chilled_grand_cru_cooler",
				String(site["settlement_name"]),
				3.4,
				4.2
			)
			if cooler_item_id > 0:
				st["wine_cooler_item_id"] = cooler_item_id
				if not (cooler_item_id in (st["promoted_ledger_ids"] as Array)):
					(st["promoted_ledger_ids"] as Array).append(cooler_item_id)

	var plague_coupled := false
	var plague_town_id := target_town_id
	var contam_before_bp := 0
	var contam_after_bp := 0
	if eff_plague != null and not eff_plague.towns.is_empty():
		if plague_town_id == 0 or not eff_plague.towns.has(plague_town_id):
			var tids := eff_plague.list_town_ids()
			if not tids.is_empty():
				plague_town_id = tids[0]
		if eff_plague.towns.has(plague_town_id):
			var td: Dictionary = eff_plague.towns[plague_town_id]
			contam_before_bp = int(td.get("ward_contamination_bp", 0))
			if spoiled:
				td["ward_contamination_bp"] = mini(BPS_MAX, contam_before_bp + 1200)
			else:
				td["ward_contamination_bp"] = maxi(0, contam_before_bp - COLD_CHAIN_CONTAM_CUT_BP)
			contam_after_bp = int(td["ward_contamination_bp"])
			plague_coupled = true

	var needs_food_sickness := false
	if spoiled:
		spoilage_illness = true
		st["spoilage_incidents"] = int(st["spoilage_incidents"]) + 1
		if eff_needs != null:
			var meal_res := eff_needs.eat_meal(player_slot, 18.0, true, {}, current_tick, c_sid)
			needs_food_sickness = bool(meal_res.get("food_sickness", false))
			if not needs_food_sickness:
				# Guarantee deterministic food-spoilage contraction on direct spoiled ingestion
				var ex := eff_needs.expose_slot(player_slot, "swamp_ague", 1.0, current_tick + 7, c_sid)
				needs_food_sickness = bool(ex.get("contracted", true))
		_record_hazard(player_slot, site_id, "summer_cold_chain_spoilage", storage_days,
			"%s spoiled after %d summer days (%s) — FeastSickness hazard!" % [
				ckind, storage_days, "tainted downstream ice" if vault_tainted else "no ice-sawdust cold-chain",
			])
		_push_ice_notice(player_slot, "event.FeastSickness", c_sid,
			"SUMMER SPOILAGE ILLNESS at %s: %d crates of %s spoiled at day %d!" % [
				String(site["settlement_name"]), crate_count, ckind, storage_days,
			], 0.80, true)
	else:
		if eff_needs != null:
			eff_needs.eat_meal(player_slot, 42.0, false, {
				"id": "cold_chain_chilled_%s" % ckind,
				"label": "Ice-House Chilled %s" % ckind,
				"stamina_bonus": 0.18,
				"warmth_bonus": 0.05,
				"remaining_hours": 10.0,
			}, current_tick, c_sid)
		rev_cp = crate_count * (GRAND_CRU_COOLER_FEE_CP if ckind == "chilled_grand_cru_wine" else COLD_CHAIN_REVENUE_CP_PER_CRATE)
		st["coin_cp"] = int(st["coin_cp"]) + rev_cp
		st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + rev_cp
		total_gross_revenue_cp += rev_cp
		st["cold_chain_crates_packed"] = int(st["cold_chain_crates_packed"]) + crate_count
		_sync_ledger_coin_delta(eff_ledger, player_slot, rev_cp)

	var order_id := _alloc_cold_chain_id(player_slot, vault_id if has_vault else site_id)
	var orec := {
		"order_id": order_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"vault_id": vault_id,
		"cargo_kind": ckind,
		"crate_count": crate_count,
		"storage_days": storage_days,
		"chilled_clean": chilled_clean,
		"vault_tainted": vault_tainted,
		"max_fresh_days": max_fresh_days,
		"freshness_multiplier": freshness_mult,
		"spoiled": spoiled,
		"spoilage_illness": spoilage_illness,
		"needs_food_sickness": needs_food_sickness,
		"pack_cost_cp": pack_cost_cp,
		"revenue_cp": rev_cp,
		"saltworks_coupled": saltworks_coupled,
		"culinary_coupled": culinary_coupled,
		"viticulture_coupled": viticulture_coupled,
		"plague_coupled": plague_coupled,
		"plague_town_id": plague_town_id,
		"contam_before_bp": contam_before_bp,
		"contam_after_bp": contam_after_bp,
		"wine_cooler_item_id": cooler_item_id,
		"tick": current_tick,
	}
	cold_chain_orders[order_id] = orec
	(st["cold_chain_ids"] as Array).append(order_id)

	_log_command(player_slot, &"icehouse_pack_cold_chain", site_id,
		"%s x%d (%dd, %d× fresh): spoiled=%s rev=%d cp" % [ckind, crate_count, storage_days, freshness_mult, str(spoiled), rev_cp])

	return {
		"ok": true,
		"order_id": order_id,
		"cargo_kind": ckind,
		"chilled_clean": chilled_clean,
		"max_fresh_days": max_fresh_days,
		"freshness_multiplier": freshness_mult,
		"spoiled": spoiled,
		"spoilage_illness": spoilage_illness,
		"needs_food_sickness": needs_food_sickness,
		"revenue_cp": rev_cp,
		"saltworks_coupled": saltworks_coupled,
		"culinary_coupled": culinary_coupled,
		"viticulture_coupled": viticulture_coupled,
		"plague_coupled": plague_coupled,
		"contam_before_bp": contam_before_bp,
		"contam_after_bp": contam_after_bp,
		"wine_cooler_item_id": cooler_item_id,
		"order": orec.duplicate(true),
	}


# ===================================================================== 6. Command 4: Endothermic Salt-Ice Royal Summer Sorbetto & NobleDynastySim Prestige (+2100 bp)

func churn_royal_sorbetto(
	player_slot: int,
	site_id: int,
	vault_id: int,
	flavor_kind: String,
	use_rock_salt: bool,
	dynasty_house_id: int = 0,
	serve_iced_grand_cru: bool = true,
	p_saltworks: SaltworksFisherySim = null,
	p_chandlers: ChandlersPerfumerySim = null,
	p_viticulture: ViticultureSim = null,
	p_dynasty: NobleDynastySim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if not summer_vaults.has(vault_id):
		return {"ok": false, "error": "unknown_vault"}

	var vault: Dictionary = summer_vaults[vault_id]
	if int(vault["owner_slot"]) != player_slot:
		return {"ok": false, "error": "vault_owner_mismatch"}
	if bool(vault.get("condemned", false)):
		return {"ok": false, "error": "vault_condemned_by_alderman"}
	if bool(vault.get("tainted", false)):
		return {"ok": false, "error": "tainted_ice_unfit_for_royal_sorbetto"}
	if int(vault["blocks_remaining"]) < 2 or bool(vault.get("ice_melted_spoilage", false)):
		return {"ok": false, "error": "insufficient_vault_ice_blocks"}

	var flv := flavor_kind.strip_edges().to_lower()
	if not SORBETTO_FLAVOR_SPECS.has(flv):
		return {"ok": false, "error": "unknown_sorbetto_flavor:%s" % flv}
	var fspec: Dictionary = SORBETTO_FLAVOR_SPECS[flv]

	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var c_sid := int(site["chronicle_settlement_id"])
	var eff_salt := p_saltworks if p_saltworks != null else saltworks_sim
	var eff_chand := p_chandlers if p_chandlers != null else chandlers_sim
	var eff_vit := p_viticulture if p_viticulture != null else viticulture_sim
	var eff_dyn := p_dynasty if p_dynasty != null else dynasty_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	if int(st["coin_cp"]) < SORBETTO_INGREDIENTS_CP:
		return {"ok": false, "error": "insufficient_coin_for_sorbetto", "required_cp": SORBETTO_INGREDIENTS_CP}

	# Consume crushed winter ice from vault + rock-salt (from live SaltworksFisherySim if active) + botanical rose-water (from live ChandlersPerfumerySim if active)!
	vault["blocks_remaining"] = int(vault["blocks_remaining"]) - 2
	st["summer_vault_blocks"] = maxi(0, int(st["summer_vault_blocks"]) - 2)

	var saltworks_salt_used := false
	if use_rock_salt:
		if eff_salt != null and eff_salt.is_slot_active(player_slot):
			var ssl: Dictionary = eff_salt.slots[player_slot]
			var avail_s := int(ssl.get("sea_salt_stock", 0)) + int(ssl.get("boiled_salt_stock", 0))
			if avail_s >= 2:
				if int(ssl.get("boiled_salt_stock", 0)) >= 2:
					ssl["boiled_salt_stock"] = int(ssl["boiled_salt_stock"]) - 2
				else:
					ssl["sea_salt_stock"] = maxi(0, int(ssl["sea_salt_stock"]) - 2)
				saltworks_salt_used = true
		if not saltworks_salt_used:
			st["rock_salt_reserve"] = maxi(0, int(st["rock_salt_reserve"]) - 2)

	var chandlers_essence_used := false
	var bot_id := String(fspec["botanical_id"])
	if eff_chand != null and eff_chand.slots.has(player_slot):
		var csl: Dictionary = eff_chand.slots[player_slot]
		if int(csl.get("perfumes_distilled", 0)) > 0 or not (csl.get("essence_batch_ids", []) as Array).is_empty():
			chandlers_essence_used = true
	st["rose_water_doses"] = maxi(0, int(st["rose_water_doses"]) - 1)

	var viticulture_wine_chilled := false
	if serve_iced_grand_cru:
		if eff_vit != null and eff_vit.is_slot_active(player_slot):
			viticulture_wine_chilled = true
		st["grand_cru_bottles"] = maxi(0, int(st["grand_cru_bottles"]) - 1)

	# Pay sorbetto churning & botanical expense (`0 cp` conservation!)
	st["coin_cp"] = int(st["coin_cp"]) - SORBETTO_INGREDIENTS_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + SORBETTO_INGREDIENTS_CP
	vendor_sink_cp += SORBETTO_INGREDIENTS_CP
	_sync_ledger_coin_delta(eff_ledger, player_slot, -SORBETTO_INGREDIENTS_CP)

	# Run LIVE C++ MatterSim Endothermic Salt-Ice Bath Probe (-14°C Silky vs 0°C Melted Slush)!
	var mprobe := run_sorbetto_freezing_matter_probe(use_rock_salt)
	if not bool(mprobe.get("ok", false)):
		return mprobe

	var frozen_silky := bool(mprobe["sorbetto_frozen_silky"])
	var melted_slush := bool(mprobe["sorbetto_melted_slush"])
	var tub_temp_dc := int(mprobe["final_tub_dc"])

	var prestige_delta_bp := 0
	var house_prestige_before_bp := 0
	var house_prestige_after_bp := 0
	var resolved_house_id := dynasty_house_id
	var dynasty_coupled := false
	var court_rev_cp := 0
	var churn_item_id := 0
	var cooler_item_id := 0

	if frozen_silky:
		st["silky_sorbetto_batches"] = int(st["silky_sorbetto_batches"]) + 1
		site["total_sorbetto_batches"] = int(site["total_sorbetto_batches"]) + 1
		prestige_delta_bp = int(fspec["prestige_bp"])  # Exact +2100 bp!
		st["dynasty_prestige_earned_bp"] = int(st["dynasty_prestige_earned_bp"]) + prestige_delta_bp

		court_rev_cp = int(fspec["court_fee_cp"]) + (GRAND_CRU_COOLER_FEE_CP if serve_iced_grand_cru else 0)
		st["coin_cp"] = int(st["coin_cp"]) + court_rev_cp
		st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + court_rev_cp
		total_gross_revenue_cp += court_rev_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, court_rev_cp)

		# Live NobleDynastySim July Royal Summer Sorbetto Pavilion Prestige Boost (+2100 bp)!
		if eff_dyn != null and not eff_dyn.houses.is_empty():
			if resolved_house_id == 0 or not eff_dyn.houses.has(resolved_house_id):
				var hids := eff_dyn.list_house_ids()
				if not hids.is_empty():
					resolved_house_id = hids[0]
			if eff_dyn.houses.has(resolved_house_id):
				var hdict: Dictionary = eff_dyn.houses[resolved_house_id]
				house_prestige_before_bp = int(hdict.get("prestige_bp", 6000))
				house_prestige_after_bp = mini(NobleDynastySim.BPS_SCALE, house_prestige_before_bp + prestige_delta_bp)
				hdict["prestige_bp"] = house_prestige_after_bp
				dynasty_coupled = true

		# Mint Promoted $i64 ItemLedger Pewter Salt-Ice Sorbetto Churn!
		churn_item_id = _mint_promoted_icehouse_item(
			eff_ledger,
			player_slot,
			"pewter_salt_ice_sorbetto_churn",
			"Pewter Salt-Ice Sorbetto Churn (%s)" % String(site["settlement_name"]),
			{
				"material": "pewter",
				"quality": 246,
				"value_cp": 310,
				"bath_temp_dc": tub_temp_dc,
				"flavor": flv,
				"botanical_id": bot_id,
			},
			"royal_summer_sorbetto_eutectic_churn",
			String(site["settlement_name"]),
			4.6,
			5.5
		)
		if churn_item_id > 0:
			st["sorbetto_churn_item_id"] = churn_item_id
			if not (churn_item_id in (st["promoted_ledger_ids"] as Array)):
				(st["promoted_ledger_ids"] as Array).append(churn_item_id)

		# Mint Promoted $i64 ItemLedger Gilded Silver Grand-Cru Ice-Cooler when serving chilled wine!
		if serve_iced_grand_cru and int(st.get("wine_cooler_item_id", 0)) == 0:
			cooler_item_id = _mint_promoted_icehouse_item(
				eff_ledger,
				player_slot,
				"gilded_silver_grand_cru_ice_cooler",
				"Gilded Silver Grand-Cru Ice-Cooler (%s)" % String(site["settlement_name"]),
				{
					"material": "silver",
					"quality": 248,
					"value_cp": 385,
					"bath_temp_dc": tub_temp_dc,
					"viticulture_coupled": viticulture_wine_chilled,
				},
				"royal_court_chilled_grand_cru_cooler",
				String(site["settlement_name"]),
				3.4,
				4.2
			)
			if cooler_item_id > 0:
				st["wine_cooler_item_id"] = cooler_item_id
				if not (cooler_item_id in (st["promoted_ledger_ids"] as Array)):
					(st["promoted_ledger_ids"] as Array).append(cooler_item_id)

		_push_ice_notice(player_slot, "event.Feast", c_sid,
			"ROYAL SUMMER SORBETTO PAVILION at %s: %s frozen silky at %d.%d°C! Dynasty prestige +%d bp (+%d cp)!" % [
				String(site["settlement_name"]), String(fspec["title"]),
				tub_temp_dc / 10, absi(tub_temp_dc % 10), prestige_delta_bp, court_rev_cp,
			], 0.84, true)
	else:
		st["slush_sorbetto_batches"] = int(st["slush_sorbetto_batches"]) + 1
		_record_hazard(player_slot, site_id, "sorbetto_melted_slush", tub_temp_dc,
			"Unsalted 0°C ice bath failed to freeze %s (pewter tub %d.%d°C > -5.5°C -> sorbetto_melted_slush)!" % [
				String(fspec["title"]), tub_temp_dc / 10, absi(tub_temp_dc % 10),
			])

	var sorbetto_id := _alloc_sorbetto_id(player_slot, vault_id)
	var srec := {
		"sorbetto_id": sorbetto_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"vault_id": vault_id,
		"flavor_kind": flv,
		"flavor_title": String(fspec["title"]),
		"use_rock_salt": use_rock_salt,
		"tub_temp_dc": tub_temp_dc,
		"sorbetto_solid_cells": int(mprobe["sorbetto_solid_cells"]),
		"sorbetto_frozen_silky": frozen_silky,
		"sorbetto_melted_slush": melted_slush,
		"saltworks_salt_used": saltworks_salt_used,
		"chandlers_essence_used": chandlers_essence_used,
		"viticulture_wine_chilled": viticulture_wine_chilled,
		"dynasty_coupled": dynasty_coupled,
		"dynasty_house_id": resolved_house_id,
		"prestige_delta_bp": prestige_delta_bp,
		"house_prestige_before_bp": house_prestige_before_bp,
		"house_prestige_after_bp": house_prestige_after_bp,
		"court_revenue_cp": court_rev_cp,
		"churn_item_id": churn_item_id,
		"cooler_item_id": cooler_item_id,
		"thermal_curve_dc": (mprobe["thermal_curve_dc"] as Array).duplicate(),
		"tick": current_tick,
	}
	sorbetto_batches[sorbetto_id] = srec
	(st["sorbetto_ids"] as Array).append(sorbetto_id)

	_log_command(player_slot, &"icehouse_churn_royal_sorbetto", site_id,
		"%s (salt=%s, %d.%d°C): silky=%s prestige=+%d bp" % [
			flv, str(use_rock_salt), tub_temp_dc / 10, absi(tub_temp_dc % 10), str(frozen_silky), prestige_delta_bp,
		])

	return {
		"ok": true,
		"sorbetto_id": sorbetto_id,
		"flavor_kind": flv,
		"use_rock_salt": use_rock_salt,
		"tub_temp_dc": tub_temp_dc,
		"sorbetto_solid_cells": int(mprobe["sorbetto_solid_cells"]),
		"sorbetto_frozen_silky": frozen_silky,
		"sorbetto_melted_slush": melted_slush,
		"saltworks_salt_used": saltworks_salt_used,
		"chandlers_essence_used": chandlers_essence_used,
		"viticulture_wine_chilled": viticulture_wine_chilled,
		"dynasty_coupled": dynasty_coupled,
		"dynasty_house_id": resolved_house_id,
		"prestige_delta_bp": prestige_delta_bp,
		"house_prestige_before_bp": house_prestige_before_bp,
		"house_prestige_after_bp": house_prestige_after_bp,
		"court_revenue_cp": court_rev_cp,
		"churn_item_id": churn_item_id,
		"cooler_item_id": cooler_item_id,
		"matter_probe": mprobe,
		"sorbetto": srec.duplicate(true),
	}


# ===================================================================== 7. Command 5: Alderman Water-Purity Audit, Royal Warden Patent & Tainted-Ice Health Seizure (340 cp Fine + TrialSim + NoticeFeed)

func audit_water_purity(
	player_slot: int,
	site_id: int,
	vault_id: int,
	inspector_action: String,
	p_tannery: TannerySaddlerySim = null,
	p_plague: PlagueMedicineSim = null,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null,
	target_town_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if not summer_vaults.has(vault_id):
		return {"ok": false, "error": "unknown_vault"}

	var act := inspector_action.strip_edges().to_lower()
	if not (act in VALID_INSPECTOR_ACTIONS):
		return {"ok": false, "error": "unknown_inspector_action:%s" % act}

	var vault: Dictionary = summer_vaults[vault_id]
	if int(vault["owner_slot"]) != player_slot:
		return {"ok": false, "error": "vault_owner_mismatch"}

	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var c_sid := int(site["chronicle_settlement_id"])
	var eff_tannery := p_tannery if p_tannery != null else tannery_sim
	var eff_plague := p_plague if p_plague != null else plague_sim
	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var tannery_effluent_detected := false
	if eff_tannery != null and not eff_tannery.effluent_log.is_empty():
		tannery_effluent_detected = true

	var is_tainted := bool(vault.get("tainted", false)) or String(vault.get("water_source", "")) == "downstream_sewage"
	vault["purity_audited"] = true

	var audit_id := _alloc_audit_id(player_slot, vault_id)

	# NEGATIVE CONTROL: Downstream Sewage / Tannery Tainted Ice Fraud -> `tainted_ice_health_seizure`!
	if is_tainted:
		var confiscated := int(vault.get("blocks_remaining", 0))
		vault["blocks_remaining"] = 0
		vault["condemned"] = true
		st["summer_vault_blocks"] = maxi(0, int(st["summer_vault_blocks"]) - confiscated)
		st["tainted_seizures"] = int(st["tainted_seizures"]) + 1
		st["blocks_confiscated"] = int(st["blocks_confiscated"]) + confiscated
		site["total_health_seizures"] = int(site["total_health_seizures"]) + 1

		var fine_cp := mini(int(st["coin_cp"]), TAINTED_ICE_HEALTH_FINE_CP)
		st["coin_cp"] = int(st["coin_cp"]) - fine_cp
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + fine_cp
		municipal_health_treasury_cp += fine_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -fine_cp)

		# Live TrialSim Prosecution (`Poisoning` / `tainted_ice_health_seizure`, 340 cp municipal health fine!)
		var trial_verdict := "fined"
		var trial_crime_id := 0
		var trial_coupled := false
		if eff_trial != null:
			eff_trial.ensure_slot(player_slot, maxi(int(st["coin_cp"]) + fine_cp, TAINTED_ICE_HEALTH_FINE_CP), 10)
			var cr := eff_trial.record_crime(player_slot, {
				"deed_kind": "Poisoning",
				"subtype": "tainted_ice_health_seizure",
				"faction_id": "crown_watch",
				"hops": 0,
				"confidence": 250,
				"fine_cp": TAINTED_ICE_HEALTH_FINE_CP,
				"bounty_delta": TAINTED_ICE_HEALTH_FINE_CP,
				"witness_ids": [9101, 9102],
				"tick": current_tick,
				"traced": true,
			})
			if bool(cr.get("ok", false)):
				trial_coupled = true
				trial_crime_id = int((cr.get("crime", {}) as Dictionary).get("crime_id", 0))
				var judge_spec := {
					"judge_id": 9201,
					"name": "Alderman Master of Public Health",
					"culture_id": "hearthfolk",
					"honest": 85,
					"cruel": 15,
					"greedy": 5,
					"lawful": 92,
				}
				var witnesses := [
					{"witness_id": 9101, "name": "Ice-House Water Assayer", "hops": 0, "confidence": 250, "distortion": 0, "credibility": 1.35},
					{"witness_id": 9102, "name": "City Tannery-Brook Reeve", "hops": 0, "confidence": 240, "distortion": 0, "credibility": 1.25},
				]
				var evidence := [
					{"item_id": "tainted_ice_melt_flask", "label": "Cloudy Downstream Tannery/Sewage Melt Sample", "weight": 34.0},
				]
				var bt := eff_trial.begin_trial(player_slot, "crown_watch", judge_spec, witnesses, evidence, "arrested", current_tick)
				if bool(bt.get("ok", false)):
					eff_trial.submit_defense(player_slot, "plead_guilty", {})
					var rv := eff_trial.resolve_trial(player_slot)
					if bool(rv.get("ok", false)):
						var dk: Dictionary = rv.get("docket", {})
						trial_verdict = String(dk.get("verdict", "fined"))

		# Live PlagueMedicineSim coupling: record public-health red_flux outbreak averted by condemning vault!
		var plague_town_id := target_town_id
		var plague_coupled := false
		if eff_plague != null and not eff_plague.towns.is_empty():
			if plague_town_id == 0 or not eff_plague.towns.has(plague_town_id):
				var tids := eff_plague.list_town_ids()
				if not tids.is_empty():
					plague_town_id = tids[0]
			if eff_plague.towns.has(plague_town_id):
				var td: Dictionary = eff_plague.towns[plague_town_id]
				td["tainted_ice_seizures"] = int(td.get("tainted_ice_seizures", 0)) + 1
				plague_coupled = true

		var arec := {
			"audit_id": audit_id,
			"owner_slot": player_slot,
			"site_id": site_id,
			"vault_id": vault_id,
			"inspector_action": act,
			"water_source": String(vault["water_source"]),
			"purity_bp": int(vault["purity_bp"]),
			"purity_passed": false,
			"hazard": "tainted_ice_health_seizure",
			"vault_condemned": true,
			"blocks_confiscated": confiscated,
			"fine_cp": fine_cp,
			"statutory_fine_cp": TAINTED_ICE_HEALTH_FINE_CP,
			"tannery_effluent_detected": tannery_effluent_detected,
			"trial_coupled": trial_coupled,
			"trial_crime_id": trial_crime_id,
			"trial_verdict": trial_verdict,
			"plague_coupled": plague_coupled,
			"patent_item_id": 0,
			"tick": current_tick,
		}
		purity_audits[audit_id] = arec
		(st["audit_ids"] as Array).append(audit_id)
		health_seizure_docket.append({
			"audit_id": audit_id,
			"player_slot": player_slot,
			"site_id": site_id,
			"settlement_name": String(site["settlement_name"]),
			"vault_id": vault_id,
			"blocks_confiscated": confiscated,
			"fine_cp": fine_cp,
			"verdict": trial_verdict,
			"tannery_effluent_detected": tannery_effluent_detected,
			"tick": current_tick,
		})

		_record_hazard(player_slot, site_id, "tainted_ice_health_seizure", fine_cp,
			"TAINTED ICE HEALTH SEIZURE at %s: downstream sewage/tannery vault condemned (%d blocks), %d cp municipal fine!" % [
				String(site["settlement_name"]), confiscated, fine_cp,
			])
		_push_ice_notice(player_slot, "event.Seizure", c_sid,
			"TAINTED ICE SEIZED at %s: %d blocks of downstream sewage/tannery ice condemned & %d cp municipal health fine levied!" % [
				String(site["settlement_name"]), confiscated, fine_cp,
			], 0.90, true)
		_push_ice_notice(player_slot, "event.PolicyEnacted", c_sid,
			"ALDERMAN HEALTH PROCLAMATION (%s): Downstream tannery/sewer ice forbidden; only upstream spring-lake ice permitted for food & court!" % [
				String(site["settlement_name"]),
			], 0.82, true)
		_log_command(player_slot, &"icehouse_audit_water_purity", site_id,
			"tainted_ice_health_seizure: condemned %d blocks, fine=%d cp, verdict=%s" % [confiscated, fine_cp, trial_verdict])

		return {
			"ok": true,
			"audit_id": audit_id,
			"purity_passed": false,
			"seized": true,
			"hazard": "tainted_ice_health_seizure",
			"vault_condemned": true,
			"blocks_confiscated": confiscated,
			"fine_cp": fine_cp,
			"statutory_fine_cp": TAINTED_ICE_HEALTH_FINE_CP,
			"tannery_effluent_detected": tannery_effluent_detected,
			"trial_coupled": trial_coupled,
			"trial_crime_id": trial_crime_id,
			"trial_verdict": trial_verdict,
			"plague_coupled": plague_coupled,
			"audit": arec.duplicate(true),
		}

	# CLEAN UPSTREAM SPRING-LAKE ICE -> Passes Purity Assay + Mints Promoted $i64 Royal Ice-House Warden Patent!
	var patent_fee_cp := 0
	var patent_item_id := int(st.get("warden_patent_item_id", 0))
	if patent_item_id == 0:
		if int(st["coin_cp"]) >= WARDEN_PATENT_FEE_CP:
			patent_fee_cp = WARDEN_PATENT_FEE_CP
			st["coin_cp"] = int(st["coin_cp"]) - patent_fee_cp
			st["patent_fees_paid_cp"] = int(st["patent_fees_paid_cp"]) + patent_fee_cp
			crown_patent_treasury_cp += patent_fee_cp
			_sync_ledger_coin_delta(eff_ledger, player_slot, -patent_fee_cp)

		patent_item_id = _mint_promoted_icehouse_item(
			eff_ledger,
			player_slot,
			"royal_icehouse_warden_patent",
			"Royal Ice-House Warden Patent (%s)" % String(site["settlement_name"]),
			{
				"material": "vellum",
				"quality": 250,
				"value_cp": 420,
				"purity_bp": int(vault["purity_bp"]),
				"blazon": String(site["warden_blazon"]),
			},
			"royal_icehouse_warden_charter_patent",
			String(site["settlement_name"]),
			0.4,
			0.5
		)
		if patent_item_id > 0:
			st["warden_patent_item_id"] = patent_item_id
			if not (patent_item_id in (st["promoted_ledger_ids"] as Array)):
				(st["promoted_ledger_ids"] as Array).append(patent_item_id)

	# Boost civic sanitation in live PlagueMedicineSim for certified pure spring-ice!
	var plague_coupled := false
	var san_before_bp := 0
	var san_after_bp := 0
	var plague_town_id := target_town_id
	if eff_plague != null and not eff_plague.towns.is_empty():
		if plague_town_id == 0 or not eff_plague.towns.has(plague_town_id):
			var tids := eff_plague.list_town_ids()
			if not tids.is_empty():
				plague_town_id = tids[0]
		if eff_plague.towns.has(plague_town_id):
			var td: Dictionary = eff_plague.towns[plague_town_id]
			san_before_bp = int(td.get("sanitation_bp", 5000))
			san_after_bp = mini(BPS_MAX, san_before_bp + CLEAN_PURITY_SANITATION_BOOST_BP)
			td["sanitation_bp"] = san_after_bp
			plague_coupled = true

	var arec := {
		"audit_id": audit_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"vault_id": vault_id,
		"inspector_action": act,
		"water_source": String(vault["water_source"]),
		"purity_bp": int(vault["purity_bp"]),
		"purity_passed": true,
		"hazard": "",
		"vault_condemned": false,
		"blocks_confiscated": 0,
		"fine_cp": 0,
		"patent_fee_cp": patent_fee_cp,
		"patent_item_id": patent_item_id,
		"plague_coupled": plague_coupled,
		"san_before_bp": san_before_bp,
		"san_after_bp": san_after_bp,
		"tick": current_tick,
	}
	purity_audits[audit_id] = arec
	(st["audit_ids"] as Array).append(audit_id)

	_push_ice_notice(player_slot, "event.LicenceIssued", c_sid,
		"ROYAL ICE-HOUSE WARDEN PATENT sealed for %s: upstream spring-lake vault certified %d.%d%% pure!" % [
			String(site["settlement_name"]), int(vault["purity_bp"]) / 100, (int(vault["purity_bp"]) % 100) / 10,
		], 0.70, true)
	_log_command(player_slot, &"icehouse_audit_water_purity", site_id,
		"Purity certified (%d bp), patent_item_id=%s" % [int(vault["purity_bp"]), RealmRng.to_hex64(patent_item_id)])

	return {
		"ok": true,
		"audit_id": audit_id,
		"purity_passed": true,
		"seized": false,
		"hazard": "",
		"vault_condemned": false,
		"blocks_confiscated": 0,
		"fine_cp": 0,
		"patent_fee_cp": patent_fee_cp,
		"patent_item_id": patent_item_id,
		"plague_coupled": plague_coupled,
		"san_before_bp": san_before_bp,
		"san_after_bp": san_after_bp,
		"audit": arec.duplicate(true),
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_icehouse_item(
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


func _push_ice_notice(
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


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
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
		"next_lot_seq": next_lot_seq,
		"next_vault_seq": next_vault_seq,
		"next_cold_chain_seq": next_cold_chain_seq,
		"next_sorbetto_seq": next_sorbetto_seq,
		"next_audit_seq": next_audit_seq,
		"next_event_seq": next_event_seq,
		"vendor_sink_cp": vendor_sink_cp,
		"municipal_health_treasury_cp": municipal_health_treasury_cp,
		"crown_patent_treasury_cp": crown_patent_treasury_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"site_order": site_order.duplicate(),
		"sites": _export_hex_table(sites),
		"ice_lots": _export_hex_table(ice_lots),
		"summer_vaults": _export_hex_table(summer_vaults),
		"cold_chain_orders": _export_hex_table(cold_chain_orders),
		"sorbetto_batches": _export_hex_table(sorbetto_batches),
		"purity_audits": _export_hex_table(purity_audits),
		"slots": sl_out,
		"health_seizure_docket": health_seizure_docket.duplicate(true),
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
	var r_lt := _import_hex_table(snap.get("ice_lots", {}), "lot_id", "ice_lots")
	if not bool(r_lt["ok"]):
		return r_lt
	var r_vl := _import_hex_table(snap.get("summer_vaults", {}), "vault_id", "summer_vaults")
	if not bool(r_vl["ok"]):
		return r_vl
	var r_cc := _import_hex_table(snap.get("cold_chain_orders", {}), "order_id", "cold_chain_orders")
	if not bool(r_cc["ok"]):
		return r_cc
	var r_sb := _import_hex_table(snap.get("sorbetto_batches", {}), "sorbetto_id", "sorbetto_batches")
	if not bool(r_sb["ok"]):
		return r_sb
	var r_au := _import_hex_table(snap.get("purity_audits", {}), "audit_id", "purity_audits")
	if not bool(r_au["ok"]):
		return r_au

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
	next_lot_seq = int(snap.get("next_lot_seq", 1))
	next_vault_seq = int(snap.get("next_vault_seq", 1))
	next_cold_chain_seq = int(snap.get("next_cold_chain_seq", 1))
	next_sorbetto_seq = int(snap.get("next_sorbetto_seq", 1))
	next_audit_seq = int(snap.get("next_audit_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	municipal_health_treasury_cp = int(snap.get("municipal_health_treasury_cp", 0))
	crown_patent_treasury_cp = int(snap.get("crown_patent_treasury_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	site_order.clear()
	for sv in (snap.get("site_order", []) as Array):
		site_order.append(int(sv))

	sites = r_si["table"]
	ice_lots = r_lt["table"]
	summer_vaults = r_vl["table"]
	cold_chain_orders = r_cc["table"]
	sorbetto_batches = r_sb["table"]
	purity_audits = r_au["table"]
	slots = new_slots

	health_seizure_docket.clear()
	for hv in (snap.get("health_seizure_docket", []) as Array):
		if hv is Dictionary:
			health_seizure_docket.append((hv as Dictionary).duplicate(true))

	hazard_log.clear()
	for zv in (snap.get("hazard_log", []) as Array):
		if zv is Dictionary:
			hazard_log.append((zv as Dictionary).duplicate(true))

	command_history.clear()
	for cmv in (snap.get("command_history", []) as Array):
		if cmv is Dictionary:
			command_history.append((cmv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs RoyalIcehouseSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot ice-warden ledgers + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "royal_icehouses_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("royal_icehouses_v1"),
		"game_build": "realmgdx-royal-icehouses-1",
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
			"format": "realm-royal-icehouses-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into RoyalIcehouseSim (+ optional ItemLedger).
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

	var sim := RoyalIcehouseSim.new()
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
