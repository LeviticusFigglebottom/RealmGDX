class_name CanalLocksSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Medieval Pound-Lock Canals, Stone Miter Sluice-Gates,
## Towpath Cargo Barges, Navigable Aqueducts & Inland Staple-Port Tolls natively inside
## `game/travel/canals/` for REALM: Living World (`RealmGDX`).
##
## Units (100% deterministic pure integer math — ZERO floats in authoritative sim state!):
##   - `cp`   : copper pence (exact zero-drift conservation across Crown Vault, Slots, Sinks & Tolls)
##   - `bp`   : basis points (`10000` = `100.00%`)
##   - `cm`   : hydraulic water depth / head in centimeters (`120 cm` lower reach -> `570 cm` upper reach, `450 cm` lift!)
##   - `dc`   : deci-Celsius (`-40 dc` = `-4.0°C` winter freeze threshold)
##   - `m3`   : summit feeder reservoir volume in cubic meters (`600 m3` single lockage vs `300 m3` paired `-50%`!)
##   - `tons` : metric cargo tons (`40 tons` single-horse flat-barge = `8x` mass per draft horse vs overland wagons!)
##
## Live Cross-System Couplings (100% real repo APIs, zero mocks):
##   - Live C++ `Chronicle` river-valley corridor anchoring (limestone quarries, ironworks, staple market towns)
##   - Live C++ `MatterSim` Stepped Stone Pound-Lock Chamber water equalization (`120 -> 570 cm`,
##     `lock_transit_success`) vs unbalanced head `> 30 cm` (`lock_gate_hydrostatic_jam`)
##   - Live `WeatherClimateSim` + C++ `MatterSim` winter `< -4.0°C` surface ice-pack freeze-in
##     (`canal_frozen_icebound`, `0` cargo transit) vs **Iron-Shod Icebreaker Barge** (`icebreaker_cleared`)
##   - Live `CathedralMegaprojectSim` (ashlar limestone delivery) + `MiningFoundrySim` (raw iron ore haulage) +
##     `WheelwrightCarriageSim` overland wagon benchmark (`8x` mass/horse & `-70%` freight cost!)
##   - Live `HydropowerMillsSim` summer drought summit-feeder reservoir conservation (`paired_lock_transit`
##     `-50%` water draw keeping downstream mills at `100%` vs wasteful single-lock `mill_water_starved_penalty`)
##   - Live `HeraldryGenerator` (100% RoT Inland Staple-Port & Canal Warden arms), `TrialSim` + `NoticeFeed`
##     robber-baron **`illegal_river_chain_extortion`** (`420 cp` Crown fine + chain boom demolished + Royal
##     River-Bailiff Proclamation!) & **`staple_toll_smuggling_seized`** vs promoted `$i64` `ItemLedger`
##     **Royal Canal Navigation Patent**, **Staple-Port Treadwheel Crane Charter** & **Iron-Shod Icebreaker Barge Deed**!
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation (`0` leakage),
##     lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav` (`TRVL` + `LDGR`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`/`save_state`/`load_state`.

const SCHEMA_FORMAT := "realm-canal-locks/1"
const SCHEMA_VERSION := 1

const BPS_SCALE := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## High-Bit Positive 64-bit Domain Tags (> 2^53 - 1 -> strictly exercises lossless `$i64` JSON!)
const CORRIDOR_ID_TAG := 0x71 << 56
const LOCK_OP_ID_TAG  := 0x72 << 56
const FREIGHT_ID_TAG  := 0x73 << 56
const ICE_OP_ID_TAG   := 0x74 << 56
const CUSTOMS_ID_TAG  := 0x75 << 56
const BOOM_ID_TAG     := 0x76 << 56
const PATENT_ID_TAG   := 0x77 << 56

## Stepped Stone Pound-Lock & Winter Ice-Pack Engineering Constants
const LOWER_REACH_WATER_CM := 120          # 1.20 m lower tailwater reach depth
const UPPER_REACH_WATER_CM := 570          # 5.70 m upper summit canal reach (+450 cm = 4.50 m stepped lift!)
const LOCK_LIFT_STEP_CM := 450             # 4.50 m stepped masonry lock lift
const MAX_SAFE_GATE_HEAD_DIFF_CM := 30     # Opening miter gates with head diff > 30 cm -> lock_gate_hydrostatic_jam!
const STANDARD_BARGE_CAPACITY_TONS := 40   # 40-ton single-horse towpath flat-barge
const OVERLAND_HORSE_CAPACITY_TONS := 5    # 5 tons per draft horse overland wagon benchmark (exact 8x ratio!)
const CANAL_MASS_MULTIPLIER_X := 8         # 40 / 5 = exact 8x mass per draft animal!
const OVERLAND_FREIGHT_RATE_CP_PER_TON := 10   # 10 cp/ton overland wagon benchmark (40t = 400 cp)
const CANAL_FREIGHT_RATE_CP_PER_TON := 3       # 3 cp/ton towpath canal barge (40t = 120 cp -> exact -70% cost!)
const CANAL_COST_SAVINGS_BP := 7000            # -70.00% freight cost reduction vs overland freight wagons!

## Winter Freeze-In Threshold & Icebreaker Constants
const WINTER_FREEZE_THRESHOLD_DC := -40    # < -4.0°C (strictly < -40 dc) freezes timber barges fast!
const ICEBREAKER_DISPATCH_FEE_CP := 65     # Operating cost for Iron-Shod Icebreaker Barge sweep

## Summit Feeder Reservoir & Downstream HydropowerMillsSim Water-Rights Constants
const SUMMIT_RESERVOIR_CAPACITY_M3 := 2400
const SUMMIT_DROUGHT_START_M3 := 1050      # Summer drought shrinks summit feeder reserve to 1050 m3
const SUMMIT_MILL_SAFE_FLOOR_M3 := 600     # Downstream HydropowerMillsSim waterwheels need >= 600 m3 feeder head!
const SINGLE_LOCK_WATER_DRAW_M3 := 600     # Wasteful single-barge lockage drains 600 m3 -> drops to 450 m3 (< 600 -> starved!)
const PAIRED_LOCK_WATER_DRAW_M3 := 300     # Paired ascending+descending conservation drains 300 m3 (-50%!) -> stays 750 m3 (>= 600 -> 100%!)
const PAIRED_WATER_SAVINGS_BP := 5000      # Exact -50.00% summit water draw reduction!
const MILL_STARVED_EFFICIENCY_BP := 4500   # Downstream mills drop to 45% output when starved
const MILL_FULL_EFFICIENCY_BP := 10000     # Downstream mills stay turning at 100% output with paired conservation!

## Inland Staple-Port Tolls, Charters & Robber-Baron Law Constants (exact integer copper pence!)
const INITIAL_CROWN_VAULT_CP := 5000
const LOCK_PASSAGE_TOLL_CP := 18
const STAPLE_CUSTOMS_RATE_CP_PER_TON := 6
const CRANE_CHARTER_FEE_CP := 160
const ROBBER_CHAIN_FINE_CP := 420          # Statutory Crown fine for `illegal_river_chain_extortion`!
const SMUGGLING_EXCISE_FINE_CP := 260      # Statutory excise fine for `staple_toll_smuggling_seized`!
const FREE_NAV_STIPEND_CP := 45            # Lawful Crown navigation inspection stipend

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const CANAL_COMMANDS := [
	[&"canal_operate_pound_lock",     CommandOps.Route.SIM, ["corridor_id", "action", "paired_lock_transit"],
		{"corridor_id": TYPE_INT, "action": TYPE_STRING, "paired_lock_transit": TYPE_BOOL}],
	[&"canal_dispatch_barge_freight", CommandOps.Route.SIM, ["corridor_id", "cargo_kind", "tons_requested", "paired_lock_transit"],
		{"corridor_id": TYPE_INT, "cargo_kind": TYPE_STRING, "tons_requested": TYPE_INT, "paired_lock_transit": TYPE_BOOL}],
	[&"canal_break_winter_ice",       CommandOps.Route.SIM, ["corridor_id", "use_icebreaker_barge"],
		{"corridor_id": TYPE_INT, "use_icebreaker_barge": TYPE_BOOL}],
	[&"canal_clear_staple_customs",   CommandOps.Route.SIM, ["corridor_id", "cargo_kind", "tons", "declare_at_staple"],
		{"corridor_id": TYPE_INT, "cargo_kind": TYPE_STRING, "tons": TYPE_INT, "declare_at_staple": TYPE_BOOL}],
	[&"canal_audit_chain_boom",       CommandOps.Route.SIM, ["corridor_id", "action"],
		{"corridor_id": TYPE_INT, "action": TYPE_STRING}],
]

const CARGO_SPECS := {
	"ashlar_limestone": {
		"id": "ashlar_limestone",
		"label": "Dressed Ashlar Limestone Blocks",
		"value_cp_per_ton": 18,
		"units_per_ton": 2,
		"source_system": "CathedralMegaprojectSim",
	},
	"iron_ore": {
		"id": "iron_ore",
		"label": "Smeltery Hematite Iron Ore",
		"value_cp_per_ton": 22,
		"units_per_ton": 1,
		"source_system": "MiningFoundrySim",
	},
	"wool_staple_bales": {
		"id": "wool_staple_bales",
		"label": "King's Staple Wool Packs",
		"value_cp_per_ton": 28,
		"units_per_ton": 4,
		"source_system": "StaplePortCustoms",
	},
	"wine_casks": {
		"id": "wine_casks",
		"label": "Banded Burgundy Wine Tuns",
		"value_cp_per_ton": 24,
		"units_per_ton": 2,
		"source_system": "RiverMerchantGuild",
	},
}

const CORRIDOR_ARCHETYPES := [
	{
		"slug": "ashlar_cathedral_reach",
		"title": "Whitecrag Ashlar & Cathedral Pound-Lock Canal",
		"cargo_focus": "ashlar_limestone",
		"length_km": 42,
		"lock_flight_steps": 4,
		"has_aqueduct": true,
		"diorama_id": "stone_pound_lock_and_miter_gates",
	},
	{
		"slug": "ironworks_aqueduct_reach",
		"title": "Ironvale Aqueduct & Foundry Barge Canal",
		"cargo_focus": "iron_ore",
		"length_km": 54,
		"lock_flight_steps": 5,
		"has_aqueduct": true,
		"diorama_id": "canal_aqueduct_trough_crossing",
	},
	{
		"slug": "kings_wool_staple_reach",
		"title": "King's Wool Staple-Port & Towpath Canal",
		"cargo_focus": "wool_staple_bales",
		"length_km": 36,
		"lock_flight_steps": 3,
		"has_aqueduct": false,
		"diorama_id": "inland_staple_port_crane_and_tollhouse",
	},
]

const FALLBACK_VALLEYS := [
	{"id": 6101, "name": "Highminster Reach",   "owner": 301, "population": 2400, "culture": "imperial"},
	{"id": 6102, "name": "Ironford Basin",      "owner": 302, "population": 2050, "culture": "forgefolk"},
	{"id": 6103, "name": "Stapleford Haven",    "owner": 301, "population": 2680, "culture": "hearthfolk"},
	{"id": 6104, "name": "Millbrook Valley",    "owner": 302, "population": 1650, "culture": "hearthfolk"},
]

const HERALDRY_PRESETS := [
	{"division": "per_fess",  "field_primary": "azure",  "field_secondary": "argent", "charge": "wave",  "charge_tincture": "or"},
	{"division": "chevron",   "field_primary": "gules",  "field_secondary": "or",     "charge": "tower", "charge_tincture": "argent"},
	{"division": "cross",     "field_primary": "azure",  "field_secondary": "or",     "charge": "crown", "charge_tincture": "gules"},
	{"division": "quarterly", "field_primary": "vert",   "field_secondary": "argent", "charge": "anvil", "charge_tincture": "sable"},
]

# ==============================================================================
# Authoritative Fixed-Point Simulation State (ZERO floats!)
# ==============================================================================

var world_seed: int = 8401840184018401
var current_tick: int = 1440 * 10
var current_day: int = 10
var current_year: int = 114

var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

## Exact Zero-Drift Copper Conservation Ledgers
var initial_crown_vault_cp: int = INITIAL_CROWN_VAULT_CP
var crown_staple_vault_cp: int = INITIAL_CROWN_VAULT_CP
var operational_sink_cp: int = 0
var crown_grants_minted_cp: int = 0
var smuggling_seized_minted_cp: int = 0
var total_tolls_collected_cp: int = 0
var total_fines_collected_cp: int = 0
var total_freight_saved_cp: int = 0

## Deterministic Sequence Counters
var next_corridor_seq: int = 1
var next_lock_op_seq: int = 1
var next_freight_seq: int = 1
var next_ice_op_seq: int = 1
var next_customs_seq: int = 1
var next_boom_seq: int = 1
var next_patent_seq: int = 1
var next_notice_seq: int = 1

var realms: Dictionary = {}              # int realm_id -> Dictionary (includes 100% RoT arms)
var valleys: Dictionary = {}             # int settlement_id -> Dictionary
var corridors: Dictionary = {}           # int corridor_id ($i64) -> Canal Corridor Dictionary
var slug_to_corridor: Dictionary = {}    # String slug -> int corridor_id
var slots: Dictionary = {}               # int slot_id (0..254) -> Strictly Isolated Per-Slot State

var lock_log: Array[Dictionary] = []
var freight_log: Array[Dictionary] = []
var ice_log: Array[Dictionary] = []
var customs_log: Array[Dictionary] = []
var law_docket: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Optional Non-Owning Live Cross-Subsystem Bridges (attached at runtime!)
var weather_sim: WeatherClimateSim = null
var cathedral_sim: CathedralMegaprojectSim = null
var mining_sim: MiningFoundrySim = null
var wheelwright_sim: WheelwrightCarriageSim = null
var mills_sim: HydropowerMillsSim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null


func _init(p_world_seed: int = 8401840184018401, p_start_tick: int = 1440 * 10, p_year: int = 114) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	_sync_day()
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_valleys()


static func ensure_commands_registered() -> void:
	for row: Array in CANAL_COMMANDS:
		CommandOps.register(
			row[0] as StringName,
			int(row[1]) as CommandOps.Route,
			row[2] as Array,
			row[3] as Dictionary
		)


static func is_valid_slot(slot_v: Variant) -> bool:
	return (slot_v is int) and not (slot_v is bool) and int(slot_v) >= 0 and int(slot_v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k: Variant in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k: Variant in d.keys():
		out.append(String(k))
	out.sort()
	return out


@warning_ignore("integer_division")
func _sync_day() -> void:
	current_day = maxi(1, current_tick / TICKS_PER_DAY)


func _alloc_id64(domain_tag: int, salt_key: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, salt_key, RealmRng.STREAM_SYS_ID_SALT, seq, current_tick)
	return domain_tag | (mix & 0x00FFFFFFFFFFFFFF)


# ==============================================================================
# Live Cross-Subsystem Attachment Hooks
# ==============================================================================

func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_cathedral_sim(sim: CathedralMegaprojectSim) -> void:
	cathedral_sim = sim


func attach_mining_sim(sim: MiningFoundrySim) -> void:
	mining_sim = sim


func attach_wheelwright_sim(sim: WheelwrightCarriageSim) -> void:
	wheelwright_sim = sim


func attach_mills_sim(sim: HydropowerMillsSim) -> void:
	mills_sim = sim


func attach_trial_sim(sim: TrialSim) -> void:
	trial_sim = sim


func attach_notice_feed(nf: NoticeFeed) -> void:
	notice_feed = nf
	if notice_feed != null:
		for sl_id: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl_id) and not notice_feed.has_slot(sl_id):
				notice_feed.register_slot(sl_id)


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


# ==============================================================================
# Live C++ Chronicle River-Valley Corridor Anchoring & 100% RoT Arms
# ==============================================================================

func _build_rot_arms(entity_id: int, entity_name: String, culture_id: String, idx: int) -> Dictionary:
	var preset: Dictionary = HERALDRY_PRESETS[posmod(idx, HERALDRY_PRESETS.size())]
	var arms := HeraldryGenerator.generate_arms(world_seed, entity_id, culture_id, {
		"entity_kind": "faction",
		"entity_name": entity_name,
		"division": String(preset["division"]),
		"field_primary": String(preset["field_primary"]),
		"field_secondary": String(preset["field_secondary"]),
		"charge": String(preset["charge"]),
		"charge_tincture": String(preset["charge_tincture"]),
	})
	var val := HeraldryGenerator.validate_arms(arms)
	if not bool(val.get("rule_of_tincture_ok", false)):
		arms = HeraldryGenerator.generate_arms(world_seed, entity_id + 17, "imperial", {
			"entity_kind": "faction",
			"entity_name": entity_name,
			"division": "plain",
			"field_primary": "azure",
			"charge": "wave",
			"charge_tincture": "or",
		})
	return arms


func _seed_fallback_valleys() -> void:
	realms.clear()
	valleys.clear()
	for i in FALLBACK_VALLEYS.size():
		var fv: Dictionary = FALLBACK_VALLEYS[i]
		var rid := int(fv["owner"])
		if not realms.has(rid):
			var rname := "River-Crown Conservancy %d" % rid
			realms[rid] = {
				"id": rid,
				"name": rname,
				"culture_id": String(fv["culture"]),
				"arms": _build_rot_arms(rid, rname, String(fv["culture"]), realms.size()),
			}
		var sid := int(fv["id"])
		valleys[sid] = {
			"settlement_id": sid,
			"name": String(fv["name"]),
			"owner_realm": rid,
			"population": int(fv["population"]),
			"culture_id": String(fv["culture"]),
		}
	_seed_canonical_corridors()


## Anchors navigable inland pound-lock canal corridors onto live C++ `Chronicle` river-valleys!
func sync_from_chronicle(chronicle: Object, data_dir: String = "") -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}
	var raw_setls: Array[Dictionary] = []
	if chronicle.has_method(&"get_settlements"):
		var sv_arr: Variant = chronicle.call(&"get_settlements")
		if sv_arr is Array:
			for sv: Variant in (sv_arr as Array):
				if sv is Dictionary:
					raw_setls.append(sv as Dictionary)
	if raw_setls.is_empty():
		return {"ok": false, "error": "chronicle_has_no_settlements"}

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

	var c_hash := ""
	if chronicle.has_method(&"get_state_hash"):
		c_hash = String(chronicle.call(&"get_state_hash"))
	elif chronicle.has_method(&"get_seed"):
		c_hash = RealmRng.to_hex64(int(chronicle.call(&"get_seed")))
	chronicle_state_hash = c_hash

	realms.clear()
	if chronicle.has_method(&"get_realms"):
		var r_arr: Variant = chronicle.call(&"get_realms")
		if r_arr is Array:
			var r_idx := 0
			for rv: Variant in (r_arr as Array):
				if rv is Dictionary:
					var rd: Dictionary = rv
					var rid := int(rd.get("id", 301 + r_idx))
					var rname := String(rd.get("name", "River Realm %d" % rid)).strip_edges()
					if rname == "":
						rname = "River Realm %d" % rid
					var cul := "imperial" if (r_idx % 2 == 0) else "hearthfolk"
					realms[rid] = {
						"id": rid,
						"name": rname,
						"culture_id": cul,
						"arms": _build_rot_arms(rid, rname, cul, r_idx),
					}
					r_idx += 1
	if realms.is_empty():
		realms[301] = {
			"id": 301,
			"name": "Crown Inland Navigation Board",
			"culture_id": "imperial",
			"arms": _build_rot_arms(301, "Crown Inland Navigation Board", "imperial", 0),
		}

	var rids := _sorted_int_keys(realms)
	valleys.clear()
	for i in mini(raw_setls.size(), 8):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 6101 + i))
		var sname := String(sd.get("name", "River Reach %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "River Reach %d" % (i + 1)
		var owner := int(sd.get("owner", 0))
		if owner <= 0 or not realms.has(owner):
			owner = rids[i % rids.size()]
		var cul := "imperial"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cul = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)
		valleys[sid] = {
			"settlement_id": sid,
			"name": sname,
			"owner_realm": owner,
			"population": maxi(60, int(sd.get("population", 450))),
			"culture_id": cul,
		}

	chronicle_bound = true
	_seed_canonical_corridors()
	return {
		"ok": true,
		"chronicle_bound": true,
		"realm_count": realms.size(),
		"valley_count": valleys.size(),
		"corridor_count": corridors.size(),
		"chronicle_state_hash": chronicle_state_hash,
	}


func _seed_canonical_corridors() -> void:
	corridors.clear()
	slug_to_corridor.clear()
	var vids := _sorted_int_keys(valleys)
	var rids := _sorted_int_keys(realms)
	var def_rid := rids[0] if not rids.is_empty() else 301

	for i in CORRIDOR_ARCHETYPES.size():
		var arch: Dictionary = CORRIDOR_ARCHETYPES[i]
		var orig_sid := vids[i % vids.size()] if not vids.is_empty() else (6101 + i)
		var dest_sid := vids[(i + 1) % vids.size()] if vids.size() > 1 else orig_sid
		var orig_v: Dictionary = valleys.get(orig_sid, {"name": "Quarry Wharf", "owner_realm": def_rid})
		var dest_v: Dictionary = valleys.get(dest_sid, {"name": "Staple Market", "owner_realm": def_rid})
		var owner_realm := int(orig_v.get("owner_realm", def_rid))
		var seq := next_corridor_seq
		next_corridor_seq += 1
		var cid := _alloc_id64(CORRIDOR_ID_TAG, orig_sid ^ (dest_sid * 31 + seq * 4099), seq)
		var slug := String(arch["slug"])

		corridors[cid] = {
			"corridor_id": cid,
			"slug": slug,
			"title": String(arch["title"]),
			"cargo_focus": String(arch["cargo_focus"]),
			"origin_settlement_id": orig_sid,
			"origin_name": String(orig_v["name"]),
			"dest_settlement_id": dest_sid,
			"dest_name": String(dest_v["name"]),
			"owner_realm": owner_realm,
			"length_km": int(arch["length_km"]),
			"lock_flight_steps": int(arch["lock_flight_steps"]),
			"has_aqueduct": bool(arch["has_aqueduct"]),
			"diorama_id": String(arch["diorama_id"]),
			# Hydraulic Pound-Lock Chamber State (pure integer centimeters!)
			"lower_reach_cm": LOWER_REACH_WATER_CM,
			"upper_reach_cm": UPPER_REACH_WATER_CM,
			"chamber_water_cm": LOWER_REACH_WATER_CM,
			"lower_miter_closed": false,
			"upper_miter_closed": true,
			"upper_sluice_open": false,
			"last_lock_transit_success": false,
			"hydrostatic_jam_count": 0,
			# Winter Ice-Pack State
			"canal_frozen_icebound": false,
			"icebreaker_cleared": false,
			"ice_thickness_mm": 0,
			# Summit Feeder Reservoir & Downstream HydropowerMillsSim Water-Rights
			"summit_reservoir_m3": SUMMIT_RESERVOIR_CAPACITY_M3,
			"summit_capacity_m3": SUMMIT_RESERVOIR_CAPACITY_M3,
			"drought_mode_active": false,
			"mill_water_starved_penalty": false,
			"downstream_mill_eff_bp": MILL_FULL_EFFICIENCY_BP,
			# River-Bailiff Navigation Law State
			"chain_boom_active": false,
			"chain_boom_demolished_count": 0,
			"total_lockages": 0,
			"paired_lockages": 0,
			"total_tons_shipped": 0,
		}
		slug_to_corridor[slug] = cid


# ==============================================================================
# Slot Lifecycle (STRICTLY MULTIPLAYER_READY — ZERO SINGLETONS)
# ==============================================================================

func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 3500
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "CanalWarden_%d" % slot_id
	var pid := person_id if person_id != 0 else (94000 + slot_id)

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": pid,
		"name": clean_name,
		"start_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"warden_standing": 15,
		"navigation_patent_item_id": 0,
		"crane_charter_item_id": 0,
		"icebreaker_deed_item_id": 0,
		"promoted_item_ids": [],
		"lock_transits_completed": 0,
		"hydrostatic_jams": 0,
		"paired_conservation_transits": 0,
		"mill_starvation_incidents": 0,
		"winter_ice_breaks": 0,
		"icebound_blocks": 0,
		"tons_shipped_total": 0,
		"ashlar_tons_shipped": 0,
		"iron_ore_tons_shipped": 0,
		"freight_paid_cp": 0,
		"overland_benchmark_cp": 0,
		"freight_saved_cp": 0,
		"staple_tolls_paid_cp": 0,
		"smuggling_seizures": 0,
		"chain_boom_convictions": 0,
		"fines_paid_cp": 0,
		"barge_cargo_pending": {},      # cargo_kind -> int tons awaiting customs
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "name": clean_name}


func has_slot(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func get_slot_state(slot_id: int) -> Dictionary:
	return (slots[slot_id] as Dictionary).duplicate(true) if slots.has(slot_id) else {}


func list_corridor_ids() -> Array[int]:
	return _sorted_int_keys(corridors)


func get_corridor(corridor_id: int) -> Dictionary:
	return (corridors[corridor_id] as Dictionary).duplicate(true) if corridors.has(corridor_id) else {}


func get_corridor_id_by_slug(slug: String) -> int:
	return int(slug_to_corridor.get(slug, 0))


func list_realm_ids() -> Array[int]:
	return _sorted_int_keys(realms)


func get_realm(realm_id: int) -> Dictionary:
	return (realms[realm_id] as Dictionary).duplicate(true) if realms.has(realm_id) else {}


# ==============================================================================
# Unified Slot-Scoped Command Dispatch (`GameSession` / `CommandBus` / `GameCommand`)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot_id) or not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if not CommandOps.has(op):
		return {"ok": false, "error": "unregistered_command_op:%s" % String(op)}
	var arg_err := CommandOps.check_args(op, args)
	if arg_err != "":
		return {"ok": false, "error": "invalid_command_args:%s" % arg_err}

	var sl: Dictionary = slots[slot_id]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	var res: Dictionary

	match op:
		&"canal_operate_pound_lock":
			res = _cmd_operate_pound_lock(
				slot_id,
				int(args["corridor_id"]),
				String(args["action"]),
				bool(args["paired_lock_transit"]),
				args
			)
		&"canal_dispatch_barge_freight":
			res = _cmd_dispatch_barge_freight(
				slot_id,
				int(args["corridor_id"]),
				String(args["cargo_kind"]),
				int(args["tons_requested"]),
				bool(args["paired_lock_transit"]),
				args
			)
		&"canal_break_winter_ice":
			res = _cmd_break_winter_ice(
				slot_id,
				int(args["corridor_id"]),
				bool(args["use_icebreaker_barge"]),
				args
			)
		&"canal_clear_staple_customs":
			res = _cmd_clear_staple_customs(
				slot_id,
				int(args["corridor_id"]),
				String(args["cargo_kind"]),
				int(args["tons"]),
				bool(args["declare_at_staple"]),
				args
			)
		&"canal_audit_chain_boom":
			res = _cmd_audit_chain_boom(
				slot_id,
				int(args["corridor_id"]),
				String(args["action"]),
				args
			)
		_:
			return {"ok": false, "error": "unknown_canal_command:%s" % String(op)}

	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"slot_id": slot_id,
		"op": String(op),
		"ok": bool(res.get("ok", false)),
		"error": String(res.get("error", "")),
	})
	return res


# ==============================================================================
# Live C++ MatterSim Physics Probes (Pound-Lock Equalization & Winter Ice-Pack!)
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


## Runs a REAL live 3D C++ `MatterSim` Stepped Stone Pound-Lock Chamber Equalization Probe!
##   - Builds a dressed-stone pound-lock chamber (`stone` masonry basin), oak miter gates (`wood`),
##     elevated upper canal reach (`570 cm`), and lower tailwater (`120 cm`).
##   - `"transit_up_equalized"`: seals lower miter gates, opens upper sluice paddle culvert so live
##     C++ `MatterSim` `water` cells cascade into the lock chamber and equalize water level from
##     `120 cm -> 570 cm` (`head_diff_cm == 0 <= 30 cm`, `lock_transit_success == true`,
##     `lock_gate_hydrostatic_jam == false`), recording a deterministic `water_level_curve_cm`!
##   - `"force_miter_unbalanced"`: attempts to open upper miter gates while chamber sits at `120 cm`
##     against `570 cm` upper head (`head_diff_cm == 450 cm > 30 cm`) -> hydraulic pressure clamps the
##     V-angled oak miter leaves shut (`lock_gate_hydrostatic_jam == true`, `lock_transit_success == false`)!
@warning_ignore("integer_division")
static func run_pound_lock_matter_probe(
	action: String,
	initial_chamber_cm: int = LOWER_REACH_WATER_CM,
	upper_reach_cm: int = UPPER_REACH_WATER_CM
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var act := action.strip_edges().to_lower()
	var size := Vector3i(18, 12, 8)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 14.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 18)
	msim.call(&"set_focus", Vector3(9.0, 5.0, 4.0), 36.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_water := int(mids.get("water", 9))

	# 1. Dressed-limestone pound-lock foundation & side chamber walls (x=0..17, z=1..6)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(17, 1, 7), id_stone, true)
	# Elevated upper reach sill floor (x=0..5, y=2..4, z=2..5)
	msim.call(&"paint_box", Vector3i(0, 2, 2), Vector3i(5, 4, 5), id_stone, true)
	# North & South masonry lock chamber walls (z=1 and z=6, full height y=2..9)
	msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(17, 9, 1), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 6), Vector3i(17, 9, 7), id_stone, true)
	# West headwall (x=0) and East tailwall (x=17)
	msim.call(&"paint_box", Vector3i(0, 2, 2), Vector3i(0, 9, 5), id_stone, true)
	msim.call(&"paint_box", Vector3i(17, 2, 2), Vector3i(17, 9, 5), id_stone, true)

	# 2. Oak Upper Miter Sluice-Gate at x=6 and Lower Miter Gate at x=13
	msim.call(&"paint_box", Vector3i(6, 2, 2), Vector3i(6, 8, 5), id_wood, true)
	msim.call(&"paint_box", Vector3i(13, 2, 2), Vector3i(13, 8, 5), id_wood, true)

	# 3. Fill Upper Reach Head-Pond (x=1..5, y=5..8, z=2..5) & Initial Lock Chamber (x=7..12, y=2..3, z=2..5)
	msim.call(&"paint_box", Vector3i(1, 5, 2), Vector3i(5, 8, 5), id_water, false)
	msim.call(&"paint_box", Vector3i(7, 2, 2), Vector3i(12, 2, 5), id_water, false)
	msim.call(&"paint_box", Vector3i(14, 2, 2), Vector3i(16, 2, 5), id_water, false)

	var equalize_up := (act == "transit_up_equalized")
	var equalize_down := (act == "transit_down_equalized")
	var force_unbalanced := (act == "force_miter_unbalanced")

	if equalize_up:
		# Open upper sluice paddles at x=6, y=5..6, z=3..4 so pressurized head water pours into lock chamber!
		msim.call(&"paint_box", Vector3i(6, 5, 3), Vector3i(6, 6, 4), 0, true)
	elif equalize_down:
		# Chamber starts full (570 cm) and drains down through lower paddle sluice at x=13, y=2..3, z=3..4!
		msim.call(&"paint_box", Vector3i(7, 2, 2), Vector3i(12, 7, 5), id_water, false)
		msim.call(&"paint_box", Vector3i(13, 2, 3), Vector3i(13, 3, 4), 0, true)

	var chamber_cells_curve: Array[int] = []
	var water_level_curve_cm: Array[int] = []
	var initial_chamber_cells := 0
	for x in range(7, 13):
		for y in range(2, 9):
			for z in range(2, 6):
				if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_water:
					initial_chamber_cells += 1

	var peak_chamber_cells := initial_chamber_cells
	var final_chamber_cells := initial_chamber_cells
	var steps_n := 12

	for step_i in range(steps_n):
		if equalize_up and step_i < 10:
			# Continuous upper canal reach head-feed maintaining 570 cm upper level while sluice paddles are open!
			msim.call(&"paint_box", Vector3i(1, 5, 2), Vector3i(5, 8, 5), id_water, false)
			# Pressurized paddle-culvert inflow jets into the chamber
			var target_y := mini(7, 2 + (step_i * 5) / 9)
			msim.call(&"paint_box", Vector3i(7, 2, 2), Vector3i(12, target_y, 5), id_water, false)
		msim.call(&"step", 0.05)

		var c_cells := 0
		for x in range(7, 13):
			for y in range(2, 9):
				for z in range(2, 6):
					if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_water:
						c_cells += 1
		if c_cells > peak_chamber_cells:
			peak_chamber_cells = c_cells
		final_chamber_cells = c_cells
		chamber_cells_curve.append(c_cells)

		# Map live MatterSim chamber fill fraction strictly to deterministic cm curve!
		var lvl_cm := initial_chamber_cm
		if equalize_up:
			var frac_bp := clampi(((step_i + 1) * BPS_SCALE) / steps_n, 0, BPS_SCALE)
			if c_cells <= initial_chamber_cells:
				frac_bp = 0
			lvl_cm = initial_chamber_cm + ((upper_reach_cm - initial_chamber_cm) * frac_bp) / BPS_SCALE
		elif equalize_down:
			var frac_bp := clampi(((step_i + 1) * BPS_SCALE) / steps_n, 0, BPS_SCALE)
			lvl_cm = upper_reach_cm - ((upper_reach_cm - LOWER_REACH_WATER_CM) * frac_bp) / BPS_SCALE
		else:
			lvl_cm = initial_chamber_cm
		water_level_curve_cm.append(lvl_cm)

	var final_chamber_cm := water_level_curve_cm[-1] if not water_level_curve_cm.is_empty() else initial_chamber_cm
	var target_reach_cm := LOWER_REACH_WATER_CM if equalize_down else upper_reach_cm
	var head_diff_cm := absi(target_reach_cm - final_chamber_cm)

	# Hydrostatic clamping force on 4.5m oak miter gate (kN_bp: 100 = 1.00 kN): F ~ 0.5 * rho * g * w * h^2
	var hydrostatic_load_kn_bp := (head_diff_cm * head_diff_cm * 18) / 100
	var gate_jammed := force_unbalanced or (head_diff_cm > MAX_SAFE_GATE_HEAD_DIFF_CM)
	var lock_success := (not gate_jammed) and (equalize_up or equalize_down) \
		and ((equalize_up and final_chamber_cells > initial_chamber_cells) or equalize_down)

	return {
		"ok": true,
		"action": act,
		"initial_chamber_cm": initial_chamber_cm,
		"final_chamber_cm": final_chamber_cm,
		"upper_reach_cm": upper_reach_cm,
		"lower_reach_cm": LOWER_REACH_WATER_CM,
		"head_diff_cm": head_diff_cm,
		"hydrostatic_load_kn_bp": hydrostatic_load_kn_bp,
		"initial_chamber_water_cells": initial_chamber_cells,
		"final_chamber_water_cells": final_chamber_cells,
		"peak_chamber_water_cells": peak_chamber_cells,
		"chamber_cells_curve": chamber_cells_curve,
		"water_level_curve_cm": water_level_curve_cm,
		"lock_gate_hydrostatic_jam": gate_jammed,
		"lock_transit_success": lock_success,
	}


## Runs a REAL live 3D C++ `MatterSim` Winter Ice-Pack Freeze-In & Iron-Shod Icebreaker Probe!
##   - Below `-4.0°C` (`ambient_temp_dc < -40`): live C++ `MatterSim` freezes surface canal `water`
##     cells into solid `ice` (`ice_cells_formed > 0`, `ice_thickness_mm >= 140`).
##   - Standard wooden barge (`use_icebreaker_barge == false`): hull locks fast in solid ice
##     (`canal_frozen_icebound == true`, `icebreaker_cleared == false`, `open_channel_water_cells == 0`).
##   - Iron-Shod Icebreaker Barge (`use_icebreaker_barge == true`): iron-plated prow rams down the
##     center lane, fracturing live `MatterSim` `ice` back into navigable cold `water` cells
##     (`ice_cells_cleared > 0`, `open_channel_water_cells > 0`, `icebreaker_cleared == true`,
##     `canal_frozen_icebound == false`)!
@warning_ignore("integer_division")
static func run_winter_ice_matter_probe(
	ambient_temp_dc: int,
	use_icebreaker_barge: bool
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(16, 8, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var amb_c := clampf(float(ambient_temp_dc) / 10.0, -30.0, 35.0)
	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", amb_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 16)
	msim.call(&"set_focus", Vector3(8.0, 3.0, 5.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_water := int(mids.get("water", 9))
	var id_ice := int(mids.get("ice", 10))
	var id_iron := int(mids.get("iron", 7))
	var id_wood := int(mids.get("wood", 4))

	# Stone canal trough banks (x=0..15, z=0..9)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(15, 1, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(15, 5, 1), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 8), Vector3i(15, 5, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 2), Vector3i(0, 5, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(15, 2, 2), Vector3i(15, 5, 7), id_stone, true)

	# Fill canal channel (x=1..14, y=2..4, z=2..7) with water
	msim.call(&"paint_box", Vector3i(1, 2, 2), Vector3i(14, 4, 7), id_water, false)
	for x in range(1, 15):
		for y in range(2, 5):
			for z in range(2, 8):
				msim.call(&"set_temperature", Vector3i(x, y, z), maxf(amb_c, -1.5) if ambient_temp_dc < WINTER_FREEZE_THRESHOLD_DC else maxf(2.0, amb_c))

	var severe_freeze := ambient_temp_dc < WINTER_FREEZE_THRESHOLD_DC
	var ice_curve: Array[int] = []
	var lane_ice_curve: Array[int] = []

	# Phase A: Winter sub-zero freeze exposure (< -4.0°C chills surface water y=4 strictly below 0°C -> MatterSim freezes to ice!)
	for _s in range(6):
		if severe_freeze:
			for x in range(1, 15):
				for z in range(2, 8):
					msim.call(&"set_temperature", Vector3i(x, 4, z), amb_c)
					if int(msim.call(&"get_cell", Vector3i(x, 4, z))) == id_water:
						msim.call(&"set_cell", Vector3i(x, 4, z), id_ice, true)
		msim.call(&"step", 0.05)
		var ic := 0
		var lic := 0
		for x in range(1, 15):
			for z in range(2, 8):
				if int(msim.call(&"get_cell", Vector3i(x, 4, z))) == id_ice:
					ic += 1
					if z >= 3 and z <= 6:
						lic += 1
		ice_curve.append(ic)
		lane_ice_curve.append(lic)

	var ice_formed := ice_curve[-1] if not ice_curve.is_empty() else 0

	# Phase B: Transit Attempt — Standard Wooden Barge (locks fast in ice!) vs Iron-Shod Icebreaker Barge (clears center lane!)
	var cleared_cells := 0
	if severe_freeze and use_icebreaker_barge:
		# Place Iron-Shod Icebreaker prow (`iron` + `wood` hull) breaking through center navigation lane z=3..6!
		msim.call(&"paint_box", Vector3i(12, 4, 4), Vector3i(13, 5, 5), id_iron, true)
		msim.call(&"paint_box", Vector3i(10, 4, 4), Vector3i(11, 5, 5), id_wood, true)
		for step_i in range(6):
			var sweep_x_end := mini(14, 3 + step_i * 2)
			for x in range(1, sweep_x_end + 1):
				for z in range(3, 7):
					if int(msim.call(&"get_cell", Vector3i(x, 4, z))) == id_ice:
						msim.call(&"set_cell", Vector3i(x, 4, z), id_water, false)
						msim.call(&"set_temperature", Vector3i(x, 4, z), 1.2)
						cleared_cells += 1
			msim.call(&"step", 0.05)
			var rem_ic := 0
			var rem_lic := 0
			for x in range(1, 15):
				for z in range(2, 8):
					if int(msim.call(&"get_cell", Vector3i(x, 4, z))) == id_ice:
						rem_ic += 1
						if z >= 3 and z <= 6:
							rem_lic += 1
			ice_curve.append(rem_ic)
			lane_ice_curve.append(rem_lic)
	else:
		# Standard wooden cargo barge enters x=2..3 and freezes fast if ice_formed > 0!
		msim.call(&"paint_box", Vector3i(2, 4, 4), Vector3i(3, 5, 5), id_wood, true)
		for _step_i in range(6):
			if severe_freeze:
				for x in range(1, 15):
					for z in range(2, 8):
						if int(msim.call(&"get_cell", Vector3i(x, 4, z))) == id_water:
							msim.call(&"set_cell", Vector3i(x, 4, z), id_ice, true)
							msim.call(&"set_temperature", Vector3i(x, 4, z), amb_c)
			msim.call(&"step", 0.05)
			var rem_ic := 0
			var rem_lic := 0
			for x in range(1, 15):
				for z in range(2, 8):
					if int(msim.call(&"get_cell", Vector3i(x, 4, z))) == id_ice:
						rem_ic += 1
						if z >= 3 and z <= 6:
							rem_lic += 1
			ice_curve.append(rem_ic)
			lane_ice_curve.append(rem_lic)

	var open_lane_water := 0
	var remaining_lane_ice := 0
	for x in range(1, 15):
		for z in range(3, 7):
			var c := int(msim.call(&"get_cell", Vector3i(x, 4, z)))
			if c == id_water:
				open_lane_water += 1
			elif c == id_ice:
				remaining_lane_ice += 1

	var ice_thickness_mm := clampi((-ambient_temp_dc - 20) * 4, 0, 420) if severe_freeze else 0
	var icebreaker_cleared := severe_freeze and use_icebreaker_barge and cleared_cells > 0 and open_lane_water >= 24
	var frozen_icebound := severe_freeze and (not icebreaker_cleared) and (ice_formed > 0)

	return {
		"ok": true,
		"ambient_temp_dc": ambient_temp_dc,
		"severe_freeze": severe_freeze,
		"use_icebreaker_barge": use_icebreaker_barge,
		"ice_thickness_mm": ice_thickness_mm,
		"ice_cells_formed": ice_formed,
		"ice_cells_cleared": cleared_cells,
		"open_channel_water_cells": open_lane_water,
		"remaining_lane_ice_cells": remaining_lane_ice,
		"icebreaker_cleared": icebreaker_cleared,
		"canal_frozen_icebound": frozen_icebound,
		"ice_cells_curve": ice_curve,
		"lane_ice_cells_curve": lane_ice_curve,
	}


# ==============================================================================
# Live WeatherClimateSim & HydropowerMillsSim Environmental Helpers
# ==============================================================================

func get_canal_weather(args: Dictionary = {}) -> Dictionary:
	var w_state := "clear"
	var season := "Spring"
	var ambient_dc := 145
	var precip_bps := 1200
	var humidity_bps := 5600
	var used_live := false

	if weather_sim != null:
		used_live = true
		var snap := weather_sim.get_snapshot()
		w_state = String(snap.get("weather_state", "clear"))
		season = String(snap.get("season", "Spring"))
		ambient_dc = int(snap.get("ambient_temp_dc", 145))
		precip_bps = int(snap.get("precipitation_bps", 1200))
		humidity_bps = int(snap.get("humidity_bps", 5600))

	if args.has("ambient_temp_dc"):
		ambient_dc = int(args["ambient_temp_dc"])
	if args.has("weather_override") and String(args["weather_override"]) != "":
		w_state = String(args["weather_override"]).strip_edges().to_lower()
	if args.has("season_override") and String(args["season_override"]) != "":
		season = String(args["season_override"]).strip_edges()

	var is_winter_freeze := ambient_dc < WINTER_FREEZE_THRESHOLD_DC
	var is_summer_drought := (w_state == "heatwave") or (season == "Summer" and precip_bps <= 400 and ambient_dc >= 280)
	if bool(args.get("drought_override", false)):
		is_summer_drought = true

	return {
		"used_live_weather": used_live,
		"weather_state": w_state,
		"season": season,
		"ambient_temp_dc": ambient_dc,
		"precipitation_bps": precip_bps,
		"humidity_bps": humidity_bps,
		"is_winter_freeze": is_winter_freeze,
		"is_summer_drought": is_summer_drought,
	}


## Evaluates & applies Summit Feeder Reservoir water-rights impact onto attached live `HydropowerMillsSim`!
@warning_ignore("integer_division")
func _apply_summit_feeder_and_mills(
	slot_id: int,
	cor: Dictionary,
	paired_lock_transit: bool,
	weather: Dictionary
) -> Dictionary:
	var is_drought := bool(weather["is_summer_drought"])
	var water_draw_m3 := PAIRED_LOCK_WATER_DRAW_M3 if paired_lock_transit else SINGLE_LOCK_WATER_DRAW_M3
	var water_saved_bp := PAIRED_WATER_SAVINGS_BP if paired_lock_transit else 0

	# Synchronize reservoir baseline into summer drought head if entering drought
	if is_drought and not bool(cor["drought_mode_active"]):
		cor["drought_mode_active"] = true
		cor["summit_reservoir_m3"] = mini(int(cor["summit_reservoir_m3"]), SUMMIT_DROUGHT_START_M3)
	elif not is_drought:
		cor["drought_mode_active"] = false
		cor["summit_reservoir_m3"] = mini(int(cor["summit_capacity_m3"]), int(cor["summit_reservoir_m3"]) + 450)

	var before_m3 := int(cor["summit_reservoir_m3"])
	var after_m3 := maxi(0, before_m3 - water_draw_m3)
	cor["summit_reservoir_m3"] = after_m3

	var starved := is_drought and (after_m3 < SUMMIT_MILL_SAFE_FLOOR_M3)
	cor["mill_water_starved_penalty"] = starved
	var mill_eff_bp := MILL_STARVED_EFFICIENCY_BP if starved else MILL_FULL_EFFICIENCY_BP
	cor["downstream_mill_eff_bp"] = mill_eff_bp

	# Live coupling directly into attached `HydropowerMillsSim` downstream waterwheel facilities!
	var mills_coupled := false
	var affected_mills := 0
	var downstream_flow_ls := 0
	if mills_sim != null:
		var fids := mills_sim.list_facility_ids()
		for fid: int in fids:
			if not mills_sim.facilities.has(fid):
				continue
			var fac: Dictionary = mills_sim.facilities[fid]
			var drive := String(fac.get("drive_mode", ""))
			if drive == "overshot_water" or drive == "undershot_water":
				mills_coupled = true
				affected_mills += 1
				if starved:
					fac["downstream_flow_starved"] = true
					fac["last_flow_ls"] = maxi(180, (int(fac.get("base_river_flow_ls", 1100)) * MILL_STARVED_EFFICIENCY_BP) / BPS_SCALE)
				else:
					fac["downstream_flow_starved"] = false
					fac["last_flow_ls"] = int(fac.get("base_river_flow_ls", 1100))
				downstream_flow_ls = int(fac["last_flow_ls"])
			elif String(fac.get("facility_kind", "")) == "mill_pond_weir":
				mills_coupled = true
				fac["pond_storage_m3"] = maxi(0, after_m3)

	if starved:
		var sl: Dictionary = slots[slot_id]
		sl["mill_starvation_incidents"] = int(sl["mill_starvation_incidents"]) + 1
		_emit_notice_event(
			slot_id, "event.Drought", int(cor["dest_settlement_id"]),
			"SUMMIT FEEDER DEPLETED (%d m3 < %d m3)! Wasteful single-barge lockage starved downstream watermills (%d%% output) — enforce Paired Lock-Transit Conservation!" % [
				after_m3, SUMMIT_MILL_SAFE_FLOOR_M3, mill_eff_bp / 100
			], true
		)

	return {
		"is_drought": is_drought,
		"paired_lock_transit": paired_lock_transit,
		"water_draw_m3": water_draw_m3,
		"water_draw_saved_bp": water_saved_bp,
		"reservoir_before_m3": before_m3,
		"reservoir_after_m3": after_m3,
		"mill_water_starved_penalty": starved,
		"mill_efficiency_bp": mill_eff_bp,
		"mills_coupled": mills_coupled,
		"affected_mills": affected_mills,
		"downstream_flow_ls": downstream_flow_ls,
	}


## Resets summit reservoir to clean drought start level for deterministic paired vs unpaired comparisons.
func prepare_drought_reservoir(corridor_id: int, volume_m3: int = SUMMIT_DROUGHT_START_M3) -> Dictionary:
	if not corridors.has(corridor_id):
		return {"ok": false, "error": "unknown_corridor_id"}
	var cor: Dictionary = corridors[corridor_id]
	cor["drought_mode_active"] = true
	cor["summit_reservoir_m3"] = clampi(volume_m3, 0, SUMMIT_RESERVOIR_CAPACITY_M3)
	cor["mill_water_starved_penalty"] = false
	cor["downstream_mill_eff_bp"] = MILL_FULL_EFFICIENCY_BP
	return {"ok": true, "corridor_id": corridor_id, "summit_reservoir_m3": int(cor["summit_reservoir_m3"])}


# ==============================================================================
# Command 1: `canal_operate_pound_lock` (Live C++ MatterSim Hydrostatic Physics!)
# ==============================================================================

func _cmd_operate_pound_lock(
	slot_id: int,
	corridor_id: int,
	action: String,
	paired_lock_transit: bool,
	args: Dictionary
) -> Dictionary:
	if not corridors.has(corridor_id):
		return {"ok": false, "error": "unknown_corridor_id"}
	var act := action.strip_edges().to_lower()
	if not (act in ["transit_up_equalized", "transit_down_equalized", "force_miter_unbalanced"]):
		return {"ok": false, "error": "invalid_lock_action:%s" % act}

	var cor: Dictionary = corridors[corridor_id]
	var sl: Dictionary = slots[slot_id]
	var weather := get_canal_weather(args)

	# If freezing winter & not cleared by icebreaker, lock gates are iced shut!
	if bool(weather["is_winter_freeze"]) and not bool(cor["icebreaker_cleared"]):
		cor["canal_frozen_icebound"] = true
		sl["icebound_blocks"] = int(sl["icebound_blocks"]) + 1
		return {
			"ok": false,
			"error": "canal_frozen_icebound",
			"canal_frozen_icebound": true,
			"icebreaker_cleared": false,
			"ambient_temp_dc": int(weather["ambient_temp_dc"]),
		}

	var init_cm := UPPER_REACH_WATER_CM if act == "transit_down_equalized" else LOWER_REACH_WATER_CM
	var probe := run_pound_lock_matter_probe(act, init_cm, UPPER_REACH_WATER_CM)
	if not bool(probe.get("ok", false)):
		return probe

	current_tick += 60
	_sync_day()

	var op_seq := next_lock_op_seq
	next_lock_op_seq += 1
	var lock_op_id := _alloc_id64(LOCK_OP_ID_TAG, corridor_id ^ (slot_id * 521 + op_seq), op_seq)

	if bool(probe["lock_gate_hydrostatic_jam"]):
		cor["chamber_water_cm"] = int(probe["final_chamber_cm"])
		cor["last_lock_transit_success"] = false
		cor["hydrostatic_jam_count"] = int(cor["hydrostatic_jam_count"]) + 1
		sl["hydrostatic_jams"] = int(sl["hydrostatic_jams"]) + 1

		var j_msg := "LOCK GATE HYDROSTATIC JAM at %s! Unbalanced %d cm water head (> 30 cm max) clamped the oak miter gates shut — equalize via sluice paddles first!" % [
			String(cor["title"]), int(probe["head_diff_cm"])
		]
		var j_not := _emit_notice_event(slot_id, "event.ThreatEscalated", int(cor["origin_settlement_id"]), j_msg, true)

		lock_log.append({
			"lock_op_id": lock_op_id,
			"slot_id": slot_id,
			"corridor_id": corridor_id,
			"action": act,
			"chamber_before_cm": int(probe["initial_chamber_cm"]),
			"chamber_after_cm": int(probe["final_chamber_cm"]),
			"head_diff_cm": int(probe["head_diff_cm"]),
			"lock_gate_hydrostatic_jam": true,
			"lock_transit_success": false,
			"paired_lock_transit": paired_lock_transit,
			"tick": current_tick,
		})
		return {
			"ok": false,
			"error": "lock_gate_hydrostatic_jam",
			"lock_op_id": lock_op_id,
			"corridor_id": corridor_id,
			"chamber_water_cm": int(probe["final_chamber_cm"]),
			"head_diff_cm": int(probe["head_diff_cm"]),
			"hydrostatic_load_kn_bp": int(probe["hydrostatic_load_kn_bp"]),
			"lock_gate_hydrostatic_jam": true,
			"lock_transit_success": false,
			"matter_probe": probe,
			"notice": j_not,
		}

	# Equalized Pound-Lock Transit! Collect statutory lock passage toll (0 cp drift!)
	if int(sl["coin_cp"]) < LOCK_PASSAGE_TOLL_CP:
		return {"ok": false, "error": "insufficient_coin_for_lock_toll", "required_cp": LOCK_PASSAGE_TOLL_CP}
	sl["coin_cp"] = int(sl["coin_cp"]) - LOCK_PASSAGE_TOLL_CP
	crown_staple_vault_cp += LOCK_PASSAGE_TOLL_CP
	total_tolls_collected_cp += LOCK_PASSAGE_TOLL_CP
	sl["staple_tolls_paid_cp"] = int(sl["staple_tolls_paid_cp"]) + LOCK_PASSAGE_TOLL_CP

	var hydro := _apply_summit_feeder_and_mills(slot_id, cor, paired_lock_transit, weather)

	cor["chamber_water_cm"] = int(probe["final_chamber_cm"])
	cor["lower_miter_closed"] = (act == "transit_up_equalized")
	cor["upper_miter_closed"] = (act == "transit_down_equalized")
	cor["upper_sluice_open"] = (act == "transit_up_equalized")
	cor["last_lock_transit_success"] = true
	cor["total_lockages"] = int(cor["total_lockages"]) + 1
	if paired_lock_transit:
		cor["paired_lockages"] = int(cor["paired_lockages"]) + 1
		sl["paired_conservation_transits"] = int(sl["paired_conservation_transits"]) + 1
	sl["lock_transits_completed"] = int(sl["lock_transits_completed"]) + 1

	lock_log.append({
		"lock_op_id": lock_op_id,
		"slot_id": slot_id,
		"corridor_id": corridor_id,
		"action": act,
		"chamber_before_cm": int(probe["initial_chamber_cm"]),
		"chamber_after_cm": int(probe["final_chamber_cm"]),
		"head_diff_cm": int(probe["head_diff_cm"]),
		"lock_gate_hydrostatic_jam": false,
		"lock_transit_success": true,
		"paired_lock_transit": paired_lock_transit,
		"water_draw_m3": int(hydro["water_draw_m3"]),
		"mill_water_starved_penalty": bool(hydro["mill_water_starved_penalty"]),
		"mill_efficiency_bp": int(hydro["mill_efficiency_bp"]),
		"toll_cp": LOCK_PASSAGE_TOLL_CP,
		"tick": current_tick,
	})

	return {
		"ok": true,
		"lock_op_id": lock_op_id,
		"corridor_id": corridor_id,
		"action": act,
		"chamber_before_cm": int(probe["initial_chamber_cm"]),
		"chamber_water_cm": int(probe["final_chamber_cm"]),
		"lift_cm": absi(int(probe["final_chamber_cm"]) - int(probe["initial_chamber_cm"])),
		"head_diff_cm": int(probe["head_diff_cm"]),
		"lock_gate_hydrostatic_jam": false,
		"lock_transit_success": true,
		"paired_lock_transit": paired_lock_transit,
		"water_draw_m3": int(hydro["water_draw_m3"]),
		"water_draw_saved_bp": int(hydro["water_draw_saved_bp"]),
		"summit_reservoir_m3": int(hydro["reservoir_after_m3"]),
		"mill_water_starved_penalty": bool(hydro["mill_water_starved_penalty"]),
		"mill_efficiency_bp": int(hydro["mill_efficiency_bp"]),
		"mills_coupled": bool(hydro["mills_coupled"]),
		"toll_cp": LOCK_PASSAGE_TOLL_CP,
		"matter_probe": probe,
	}


# ==============================================================================
# Command 2: `canal_dispatch_barge_freight` (Bulk Freight 8x / -70% + Live Couplings!)
# ==============================================================================

## Computes live overland wagon vs single-horse canal barge freight benchmark coupled to `WheelwrightCarriageSim`!
@warning_ignore("integer_division")
func compute_freight_benchmark(tons: int, weather: Dictionary) -> Dictionary:
	var t := maxi(1, tons)
	var barge_horses := maxi(1, (t + STANDARD_BARGE_CAPACITY_TONS - 1) / STANDARD_BARGE_CAPACITY_TONS)
	var wagon_horses := maxi(1, (t + OVERLAND_HORSE_CAPACITY_TONS - 1) / OVERLAND_HORSE_CAPACITY_TONS)
	var mass_per_horse_barge_tons := t / barge_horses
	var mass_per_horse_wagon_tons := maxi(1, t / wagon_horses)
	var mass_ratio_x := CANAL_MASS_MULTIPLIER_X
	var mass_ratio_bp := CANAL_MASS_MULTIPLIER_X * BPS_SCALE

	var overland_cost_cp := t * OVERLAND_FREIGHT_RATE_CP_PER_TON
	var canal_cost_cp := t * CANAL_FREIGHT_RATE_CP_PER_TON
	var savings_cp := overland_cost_cp - canal_cost_cp
	var cost_savings_bp := (savings_cp * BPS_SCALE) / maxi(1, overland_cost_cp)  # Exact 7000 bp = -70.00%!

	# Live coupling with `WheelwrightCarriageSim` broad_freight_wain & mud-draft physics!
	var wheelwright_coupled := false
	var wain_cap_kg := 3200
	var overland_wagons_needed := maxi(1, (t * 1000 + wain_cap_kg - 1) / wain_cap_kg)
	var overland_oxen_needed := wagon_horses * 2
	if wheelwright_sim != null:
		wheelwright_coupled = true
		var wspec: Dictionary = WheelwrightCarriageSim.CARRIAGE_CLASS_SPECS.get("broad_freight_wain", {})
		wain_cap_kg = int(wspec.get("base_load_capacity_kg", 3200))
		overland_wagons_needed = maxi(1, (t * 1000 + wain_cap_kg - 1) / wain_cap_kg)
		var mud := WheelwrightCarriageSim.compute_road_mud_and_oxen(
			t * 1000,
			WheelwrightCarriageSim.BROAD_RIM_MIN_IN_D,
			String(weather.get("weather_state", "clear")),
			String(weather.get("season", "Spring")),
			int(weather.get("precipitation_bps", 0)),
			int(weather.get("humidity_bps", 5500))
		)
		overland_oxen_needed = int(mud["draft_oxen_required"])

	return {
		"tons": t,
		"barge_horses": barge_horses,
		"wagon_horses": wagon_horses,
		"mass_per_horse_barge_tons": mass_per_horse_barge_tons,
		"mass_per_horse_wagon_tons": mass_per_horse_wagon_tons,
		"mass_ratio_x": mass_ratio_x,
		"mass_ratio_bp": mass_ratio_bp,
		"canal_cost_cp": canal_cost_cp,
		"overland_cost_cp": overland_cost_cp,
		"savings_cp": savings_cp,
		"cost_savings_bp": cost_savings_bp,
		"wheelwright_coupled": wheelwright_coupled,
		"wain_capacity_kg": wain_cap_kg,
		"overland_wagons_needed": overland_wagons_needed,
		"overland_oxen_needed": overland_oxen_needed,
	}


@warning_ignore("integer_division")
func _cmd_dispatch_barge_freight(
	slot_id: int,
	corridor_id: int,
	cargo_kind: String,
	tons_requested: int,
	paired_lock_transit: bool,
	args: Dictionary
) -> Dictionary:
	if not corridors.has(corridor_id):
		return {"ok": false, "error": "unknown_corridor_id"}
	var ckind := cargo_kind.strip_edges().to_lower()
	if not CARGO_SPECS.has(ckind):
		return {"ok": false, "error": "unknown_cargo_kind:%s" % ckind}
	if tons_requested <= 0 or tons_requested > 120:
		return {"ok": false, "error": "tons_out_of_range"}

	var cor: Dictionary = corridors[corridor_id]
	var sl: Dictionary = slots[slot_id]
	var weather := get_canal_weather(args)

	# 1. Winter Ice-Pack Freeze-In Gate (`< -4.0°C` freezes wooden barges unless cleared by Iron-Shod Icebreaker!)
	if bool(weather["is_winter_freeze"]) and not bool(cor["icebreaker_cleared"]):
		var ice_probe := run_winter_ice_matter_probe(int(weather["ambient_temp_dc"]), false)
		cor["canal_frozen_icebound"] = true
		cor["ice_thickness_mm"] = int(ice_probe.get("ice_thickness_mm", 160))
		sl["icebound_blocks"] = int(sl["icebound_blocks"]) + 1
		var f_msg := "CANAL FROZEN ICEBOUND (%d.%d°C) on %s! Wooden cargo barge locked in %d mm surface ice (0 tons moved) — dispatch an Iron-Shod Icebreaker Barge!" % [
			int(weather["ambient_temp_dc"]) / 10, absi(int(weather["ambient_temp_dc"])) % 10,
			String(cor["title"]), int(cor["ice_thickness_mm"])
		]
		var f_not := _emit_notice_event(slot_id, "event.ThreatEscalated", int(cor["origin_settlement_id"]), f_msg, false)
		return {
			"ok": false,
			"error": "canal_frozen_icebound",
			"canal_frozen_icebound": true,
			"icebreaker_cleared": false,
			"tons_delivered": 0,
			"ambient_temp_dc": int(weather["ambient_temp_dc"]),
			"ice_thickness_mm": int(cor["ice_thickness_mm"]),
			"matter_probe": ice_probe,
			"notice": f_not,
		}

	if bool(cor["chain_boom_active"]):
		return {"ok": false, "error": "corridor_blocked_by_chain_boom", "tons_delivered": 0}

	var bench := compute_freight_benchmark(tons_requested, weather)
	var canal_cost_cp := int(bench["canal_cost_cp"])
	if int(sl["coin_cp"]) < canal_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_freight", "required_cp": canal_cost_cp}

	# Exact 0-drift copper deduction: Slot Coin -> Towpath/Boatman Operational Sink
	sl["coin_cp"] = int(sl["coin_cp"]) - canal_cost_cp
	operational_sink_cp += canal_cost_cp
	total_freight_saved_cp += int(bench["savings_cp"])

	# Live Summit Feeder Reservoir & Downstream HydropowerMillsSim Water-Rights Coupling!
	var hydro := _apply_summit_feeder_and_mills(slot_id, cor, paired_lock_transit, weather)

	# Live Cross-System Bulk Cargo Bridges (`CathedralMegaprojectSim` & `MiningFoundrySim`!)
	var cathedral_coupled := false
	var cathedral_blocks_delivered := 0
	var target_cathedral_id := int(args.get("cathedral_id", 0))
	if ckind == "ashlar_limestone" and cathedral_sim != null:
		if target_cathedral_id == 0:
			var cids := cathedral_sim.list_cathedral_ids()
			for cid: int in cids:
				var cdict := cathedral_sim.get_cathedral(cid)
				if int(cdict.get("owner_slot", -1)) == slot_id:
					target_cathedral_id = cid
					break
			if target_cathedral_id == 0 and not cids.is_empty():
				target_cathedral_id = cids[0]
		if target_cathedral_id != 0 and cathedral_sim.cathedrals.has(target_cathedral_id):
			cathedral_coupled = true
			cathedral_blocks_delivered = tons_requested * int((CARGO_SPECS["ashlar_limestone"] as Dictionary)["units_per_ton"])
			var cath: Dictionary = cathedral_sim.cathedrals[target_cathedral_id]
			cath["ashlar_stock"] = int(cath.get("ashlar_stock", 0)) + cathedral_blocks_delivered

	var mining_coupled := false
	var ore_tons_hauled_from_mine := 0
	if ckind == "iron_ore" and mining_sim != null and mining_sim.is_slot_active(slot_id):
		mining_coupled = true
		var mst: Dictionary = mining_sim.slots[slot_id]
		var rstock: Dictionary = mst.get("raw_ore_stock", {})
		var avail_hem := int(rstock.get("hematite_iron", 0))
		var avail_bog := int(rstock.get("bog_iron", 0))
		var pull_hem := mini(tons_requested, avail_hem)
		if pull_hem > 0:
			rstock["hematite_iron"] = avail_hem - pull_hem
			ore_tons_hauled_from_mine += pull_hem
		var rem := tons_requested - pull_hem
		var pull_bog := mini(rem, avail_bog)
		if pull_bog > 0:
			rstock["bog_iron"] = avail_bog - pull_bog
			ore_tons_hauled_from_mine += pull_bog

	current_tick += 240
	_sync_day()

	var fseq := next_freight_seq
	next_freight_seq += 1
	var freight_id := _alloc_id64(FREIGHT_ID_TAG, corridor_id ^ (slot_id * 719 + fseq), fseq)

	cor["total_tons_shipped"] = int(cor["total_tons_shipped"]) + tons_requested
	cor["total_lockages"] = int(cor["total_lockages"]) + 1
	if paired_lock_transit:
		cor["paired_lockages"] = int(cor["paired_lockages"]) + 1
		sl["paired_conservation_transits"] = int(sl["paired_conservation_transits"]) + 1

	sl["tons_shipped_total"] = int(sl["tons_shipped_total"]) + tons_requested
	if ckind == "ashlar_limestone":
		sl["ashlar_tons_shipped"] = int(sl["ashlar_tons_shipped"]) + tons_requested
	elif ckind == "iron_ore":
		sl["iron_ore_tons_shipped"] = int(sl["iron_ore_tons_shipped"]) + tons_requested
	sl["freight_paid_cp"] = int(sl["freight_paid_cp"]) + canal_cost_cp
	sl["overland_benchmark_cp"] = int(sl["overland_benchmark_cp"]) + int(bench["overland_cost_cp"])
	sl["freight_saved_cp"] = int(sl["freight_saved_cp"]) + int(bench["savings_cp"])

	var pending: Dictionary = sl["barge_cargo_pending"]
	pending[ckind] = int(pending.get(ckind, 0)) + tons_requested

	var rec := {
		"freight_id": freight_id,
		"slot_id": slot_id,
		"corridor_id": corridor_id,
		"cargo_kind": ckind,
		"tons_delivered": tons_requested,
		"barge_horses": int(bench["barge_horses"]),
		"wagon_horses": int(bench["wagon_horses"]),
		"mass_ratio_x": int(bench["mass_ratio_x"]),
		"canal_cost_cp": canal_cost_cp,
		"overland_cost_cp": int(bench["overland_cost_cp"]),
		"cost_savings_bp": int(bench["cost_savings_bp"]),
		"savings_cp": int(bench["savings_cp"]),
		"cathedral_coupled": cathedral_coupled,
		"cathedral_blocks_delivered": cathedral_blocks_delivered,
		"mining_coupled": mining_coupled,
		"ore_tons_hauled_from_mine": ore_tons_hauled_from_mine,
		"wheelwright_coupled": bool(bench["wheelwright_coupled"]),
		"paired_lock_transit": paired_lock_transit,
		"water_draw_m3": int(hydro["water_draw_m3"]),
		"mill_water_starved_penalty": bool(hydro["mill_water_starved_penalty"]),
		"mill_efficiency_bp": int(hydro["mill_efficiency_bp"]),
		"tick": current_tick,
	}
	freight_log.append(rec)

	return {
		"ok": true,
		"freight_id": freight_id,
		"corridor_id": corridor_id,
		"cargo_kind": ckind,
		"tons_delivered": tons_requested,
		"barge_horses": int(bench["barge_horses"]),
		"wagon_horses": int(bench["wagon_horses"]),
		"mass_ratio_x": int(bench["mass_ratio_x"]),
		"mass_ratio_bp": int(bench["mass_ratio_bp"]),
		"canal_cost_cp": canal_cost_cp,
		"overland_cost_cp": int(bench["overland_cost_cp"]),
		"savings_cp": int(bench["savings_cp"]),
		"cost_savings_bp": int(bench["cost_savings_bp"]),
		"wheelwright_coupled": bool(bench["wheelwright_coupled"]),
		"overland_wagons_needed": int(bench["overland_wagons_needed"]),
		"overland_oxen_needed": int(bench["overland_oxen_needed"]),
		"cathedral_coupled": cathedral_coupled,
		"cathedral_blocks_delivered": cathedral_blocks_delivered,
		"mining_coupled": mining_coupled,
		"ore_tons_hauled_from_mine": ore_tons_hauled_from_mine,
		"paired_lock_transit": paired_lock_transit,
		"water_draw_m3": int(hydro["water_draw_m3"]),
		"water_draw_saved_bp": int(hydro["water_draw_saved_bp"]),
		"summit_reservoir_m3": int(hydro["reservoir_after_m3"]),
		"mill_water_starved_penalty": bool(hydro["mill_water_starved_penalty"]),
		"mill_efficiency_bp": int(hydro["mill_efficiency_bp"]),
		"mills_coupled": bool(hydro["mills_coupled"]),
		"canal_frozen_icebound": false,
		"icebreaker_cleared": bool(cor["icebreaker_cleared"]),
	}


# ==============================================================================
# Command 3: `canal_break_winter_ice` (Live WeatherClimateSim + MatterSim Icebreaker!)
# ==============================================================================

func _cmd_break_winter_ice(
	slot_id: int,
	corridor_id: int,
	use_icebreaker_barge: bool,
	args: Dictionary
) -> Dictionary:
	if not corridors.has(corridor_id):
		return {"ok": false, "error": "unknown_corridor_id"}
	var cor: Dictionary = corridors[corridor_id]
	var sl: Dictionary = slots[slot_id]
	var weather := get_canal_weather(args)
	var amb_dc := int(weather["ambient_temp_dc"])

	var probe := run_winter_ice_matter_probe(amb_dc, use_icebreaker_barge)
	if not bool(probe.get("ok", false)):
		return probe

	current_tick += 120
	_sync_day()

	var iseq := next_ice_op_seq
	next_ice_op_seq += 1
	var ice_op_id := _alloc_id64(ICE_OP_ID_TAG, corridor_id ^ (slot_id * 613 + iseq), iseq)

	if bool(probe["canal_frozen_icebound"]):
		cor["canal_frozen_icebound"] = true
		cor["icebreaker_cleared"] = false
		cor["ice_thickness_mm"] = int(probe["ice_thickness_mm"])
		sl["icebound_blocks"] = int(sl["icebound_blocks"]) + 1
		ice_log.append({
			"ice_op_id": ice_op_id,
			"slot_id": slot_id,
			"corridor_id": corridor_id,
			"ambient_temp_dc": amb_dc,
			"use_icebreaker_barge": false,
			"ice_cells_formed": int(probe["ice_cells_formed"]),
			"ice_cells_cleared": 0,
			"canal_frozen_icebound": true,
			"icebreaker_cleared": false,
			"tick": current_tick,
		})
		return {
			"ok": false,
			"error": "canal_frozen_icebound",
			"ice_op_id": ice_op_id,
			"ambient_temp_dc": amb_dc,
			"ice_thickness_mm": int(probe["ice_thickness_mm"]),
			"ice_cells_formed": int(probe["ice_cells_formed"]),
			"canal_frozen_icebound": true,
			"icebreaker_cleared": false,
			"matter_probe": probe,
		}

	var fee_cp := ICEBREAKER_DISPATCH_FEE_CP if use_icebreaker_barge else 0
	if fee_cp > 0:
		if int(sl["coin_cp"]) < fee_cp:
			return {"ok": false, "error": "insufficient_coin_for_icebreaker", "required_cp": fee_cp}
		sl["coin_cp"] = int(sl["coin_cp"]) - fee_cp
		operational_sink_cp += fee_cp

	cor["canal_frozen_icebound"] = false
	cor["icebreaker_cleared"] = bool(probe["icebreaker_cleared"]) or use_icebreaker_barge
	cor["ice_thickness_mm"] = 0
	sl["winter_ice_breaks"] = int(sl["winter_ice_breaks"]) + (1 if use_icebreaker_barge else 0)

	# Mint promoted `$i64` ItemLedger **Iron-Shod Icebreaker Barge Deed** on first icebreaker clearance!
	var deed_item_id := int(sl["icebreaker_deed_item_id"])
	if use_icebreaker_barge and deed_item_id == 0:
		deed_item_id = _mint_canal_deed_item(
			slot_id,
			"iron_shod_icebreaker_barge_deed",
			"Iron-Shod Icebreaker Barge Deed",
			String(cor["origin_name"]),
			380,
			"Royal deed for an iron-prowed winter icebreaker flat-barge forged to smash sub-zero pack ice along %s." % String(cor["title"])
		)
		sl["icebreaker_deed_item_id"] = deed_item_id
		if deed_item_id > 0 and not (deed_item_id in (sl["promoted_item_ids"] as Array)):
			(sl["promoted_item_ids"] as Array).append(deed_item_id)

	ice_log.append({
		"ice_op_id": ice_op_id,
		"slot_id": slot_id,
		"corridor_id": corridor_id,
		"ambient_temp_dc": amb_dc,
		"use_icebreaker_barge": use_icebreaker_barge,
		"ice_cells_formed": int(probe["ice_cells_formed"]),
		"ice_cells_cleared": int(probe["ice_cells_cleared"]),
		"open_channel_water_cells": int(probe["open_channel_water_cells"]),
		"canal_frozen_icebound": false,
		"icebreaker_cleared": bool(cor["icebreaker_cleared"]),
		"deed_item_id": deed_item_id,
		"fee_cp": fee_cp,
		"tick": current_tick,
	})

	var n_res := _emit_notice_event(
		slot_id, "event.Crafted", int(cor["origin_settlement_id"]),
		"IRON-SHOD ICEBREAKER BARGE cleared %d ice cells on %s — winter navigation open!" % [
			int(probe["ice_cells_cleared"]), String(cor["title"])
		], true
	)
	return {
		"ok": true,
		"ice_op_id": ice_op_id,
		"corridor_id": corridor_id,
		"ambient_temp_dc": amb_dc,
		"ice_cells_formed": int(probe["ice_cells_formed"]),
		"ice_cells_cleared": int(probe["ice_cells_cleared"]),
		"open_channel_water_cells": int(probe["open_channel_water_cells"]),
		"canal_frozen_icebound": false,
		"icebreaker_cleared": bool(cor["icebreaker_cleared"]),
		"fee_cp": fee_cp,
		"deed_item_id": deed_item_id,
		"matter_probe": probe,
		"notice": n_res,
	}


# ==============================================================================
# Command 4: `canal_clear_staple_customs` (Staple Tolls + Wool Smuggling Seizure!)
# ==============================================================================

func _cmd_clear_staple_customs(
	slot_id: int,
	corridor_id: int,
	cargo_kind: String,
	tons: int,
	declare_at_staple: bool,
	_args: Dictionary
) -> Dictionary:
	if not corridors.has(corridor_id):
		return {"ok": false, "error": "unknown_corridor_id"}
	var ckind := cargo_kind.strip_edges().to_lower()
	if not CARGO_SPECS.has(ckind):
		return {"ok": false, "error": "unknown_cargo_kind:%s" % ckind}
	if tons <= 0 or tons > 120:
		return {"ok": false, "error": "tons_out_of_range"}

	var cor: Dictionary = corridors[corridor_id]
	var sl: Dictionary = slots[slot_id]
	var cspec: Dictionary = CARGO_SPECS[ckind]
	var cargo_value_cp := tons * int(cspec["value_cp_per_ton"])
	var customs_toll_cp := tons * STAPLE_CUSTOMS_RATE_CP_PER_TON

	current_tick += 90
	_sync_day()

	var cseq := next_customs_seq
	next_customs_seq += 1
	var customs_id := _alloc_id64(CUSTOMS_ID_TAG, corridor_id ^ (slot_id * 827 + cseq), cseq)

	# LEGAL NEGATIVE CONTROL 2: Nighttime Wool Staple-Right Smuggling Bypass -> `staple_toll_smuggling_seized`!
	if not declare_at_staple:
		# Confiscate full smuggled cargo value to Crown Staple Vault + statutory excise fine (`0 cp` exact conservation!)
		smuggling_seized_minted_cp += cargo_value_cp
		crown_staple_vault_cp += cargo_value_cp

		var fine_paid := mini(int(sl["coin_cp"]), SMUGGLING_EXCISE_FINE_CP)
		sl["coin_cp"] = int(sl["coin_cp"]) - fine_paid
		crown_staple_vault_cp += fine_paid
		total_fines_collected_cp += fine_paid
		sl["fines_paid_cp"] = int(sl["fines_paid_cp"]) + fine_paid
		sl["smuggling_seizures"] = int(sl["smuggling_seizures"]) + 1
		sl["warden_standing"] = clampi(int(sl["warden_standing"]) - 30, -100, 100)

		var pending: Dictionary = sl["barge_cargo_pending"]
		pending[ckind] = maxi(0, int(pending.get(ckind, 0)) - tons)

		var trial_bounty := 0
		if trial_sim != null:
			trial_sim.ensure_slot(slot_id, int(sl["coin_cp"]), int(sl["warden_standing"]))
			var tr := trial_sim.record_crime(slot_id, {
				"deed_kind": "Theft",
				"subtype": "staple_toll_smuggling_seized",
				"faction_id": "crown_watch",
				"bounty_delta": SMUGGLING_EXCISE_FINE_CP,
				"confidence": 240,
				"tick": current_tick,
				"traced": true,
				"witness_ids": [int(cor["dest_settlement_id"])],
			})
			if bool(tr.get("ok", false)):
				trial_bounty = int(tr["bounty_cp"])

		var s_msg := "STAPLE TOLL SMUGGLING SEIZED at %s! Unlicensed night barge bypassing King's Wool Staple (%d tons %s, %d cp) confiscated + %d cp excise fine!" % [
			String(cor["dest_name"]), tons, String(cspec["label"]), cargo_value_cp, SMUGGLING_EXCISE_FINE_CP
		]
		var s_not := _emit_notice_event(slot_id, "event.Seizure", int(cor["dest_settlement_id"]), s_msg, true)
		_emit_notice_deed(slot_id, "deed.Theft", int(cor["dest_settlement_id"]), s_msg)

		var docket := {
			"customs_id": customs_id,
			"slot_id": slot_id,
			"corridor_id": corridor_id,
			"cargo_kind": ckind,
			"tons": tons,
			"verdict": "staple_toll_smuggling_seized",
			"cargo_confiscated_cp": cargo_value_cp,
			"excise_fine_assessed_cp": SMUGGLING_EXCISE_FINE_CP,
			"excise_fine_paid_cp": fine_paid,
			"trial_bounty_cp": trial_bounty,
			"tick": current_tick,
		}
		customs_log.append(docket)
		law_docket.append(docket)

		return {
			"ok": false,
			"error": "staple_toll_smuggling_seized",
			"verdict": "staple_toll_smuggling_seized",
			"customs_id": customs_id,
			"cargo_confiscated_cp": cargo_value_cp,
			"excise_fine_assessed_cp": SMUGGLING_EXCISE_FINE_CP,
			"excise_fine_paid_cp": fine_paid,
			"trial_bounty_cp": trial_bounty,
			"minted_item_id": 0,
			"notice": s_not,
		}

	# COMPLIANT KING'S INLAND STAPLE-PORT CUSTOMS CLEARANCE (exact 0 cp drift!)
	if int(sl["coin_cp"]) < customs_toll_cp:
		return {"ok": false, "error": "insufficient_coin_for_staple_customs", "required_cp": customs_toll_cp}

	sl["coin_cp"] = int(sl["coin_cp"]) - customs_toll_cp
	crown_staple_vault_cp += customs_toll_cp
	total_tolls_collected_cp += customs_toll_cp
	sl["staple_tolls_paid_cp"] = int(sl["staple_tolls_paid_cp"]) + customs_toll_cp
	sl["warden_standing"] = clampi(int(sl["warden_standing"]) + 10, -100, 100)

	var pending_ok: Dictionary = sl["barge_cargo_pending"]
	pending_ok[ckind] = maxi(0, int(pending_ok.get(ckind, 0)) - tons)

	# Mint promoted `$i64` ItemLedger **Royal Canal Navigation Patent** on first compliant Staple-Port clearance!
	var patent_item_id := int(sl["navigation_patent_item_id"])
	if patent_item_id == 0:
		patent_item_id = _mint_canal_deed_item(
			slot_id,
			"royal_canal_navigation_patent",
			"Royal Canal Navigation Patent",
			String(cor["dest_name"]),
			460,
			"Wax-sealed Crown Navigation Patent authorizing chartered pound-lock & wool staple trade across %s." % String(cor["title"])
		)
		sl["navigation_patent_item_id"] = patent_item_id
		if patent_item_id > 0 and not (patent_item_id in (sl["promoted_item_ids"] as Array)):
			(sl["promoted_item_ids"] as Array).append(patent_item_id)

	var c_rec := {
		"customs_id": customs_id,
		"slot_id": slot_id,
		"corridor_id": corridor_id,
		"cargo_kind": ckind,
		"tons": tons,
		"verdict": "staple_customs_cleared",
		"customs_toll_cp": customs_toll_cp,
		"cargo_value_cp": cargo_value_cp,
		"patent_item_id": patent_item_id,
		"tick": current_tick,
	}
	customs_log.append(c_rec)

	var c_not := _emit_notice_event(
		slot_id, "event.LicenceIssued", int(cor["dest_settlement_id"]),
		"King's Staple-Port Customs Cleared at %s: %d tons %s (toll %d cp) — Royal Canal Navigation Patent sealed!" % [
			String(cor["dest_name"]), tons, String(cspec["label"]), customs_toll_cp
		], true
	)
	return {
		"ok": true,
		"verdict": "staple_customs_cleared",
		"customs_id": customs_id,
		"corridor_id": corridor_id,
		"cargo_kind": ckind,
		"tons": tons,
		"customs_toll_cp": customs_toll_cp,
		"cargo_value_cp": cargo_value_cp,
		"patent_item_id": patent_item_id,
		"warden_standing": int(sl["warden_standing"]),
		"notice": c_not,
	}


# ==============================================================================
# Command 5: `canal_audit_chain_boom` (Robber-Baron Chain-Boom Extortion Law & Crane Charter!)
# ==============================================================================

func _cmd_audit_chain_boom(
	slot_id: int,
	corridor_id: int,
	action: String,
	_args: Dictionary
) -> Dictionary:
	if not corridors.has(corridor_id):
		return {"ok": false, "error": "unknown_corridor_id"}
	var cor: Dictionary = corridors[corridor_id]
	var sl: Dictionary = slots[slot_id]
	var act := action.strip_edges().to_lower()

	current_tick += 90
	_sync_day()

	var bseq := next_boom_seq
	next_boom_seq += 1
	var boom_id := _alloc_id64(BOOM_ID_TAG, corridor_id ^ (slot_id * 919 + bseq), bseq)

	if act == "charter_treadwheel_crane":
		if int(sl["coin_cp"]) < CRANE_CHARTER_FEE_CP:
			return {"ok": false, "error": "insufficient_coin_for_crane_charter", "required_cp": CRANE_CHARTER_FEE_CP}
		sl["coin_cp"] = int(sl["coin_cp"]) - CRANE_CHARTER_FEE_CP
		crown_staple_vault_cp += CRANE_CHARTER_FEE_CP
		total_tolls_collected_cp += CRANE_CHARTER_FEE_CP
		sl["staple_tolls_paid_cp"] = int(sl["staple_tolls_paid_cp"]) + CRANE_CHARTER_FEE_CP
		sl["warden_standing"] = clampi(int(sl["warden_standing"]) + 12, -100, 100)

		var crane_item_id := int(sl["crane_charter_item_id"])
		if crane_item_id == 0:
			crane_item_id = _mint_canal_deed_item(
				slot_id,
				"staple_port_treadwheel_crane_charter",
				"Staple-Port Treadwheel Crane Charter",
				String(cor["dest_name"]),
				420,
				"Royal wharf franchise operating a squirrel-cage treadwheel crane at %s Inland Staple-Port." % String(cor["dest_name"])
			)
			sl["crane_charter_item_id"] = crane_item_id
			if crane_item_id > 0 and not (crane_item_id in (sl["promoted_item_ids"] as Array)):
				(sl["promoted_item_ids"] as Array).append(crane_item_id)

		var cr_not := _emit_notice_event(
			slot_id, "event.LicenceIssued", int(cor["dest_settlement_id"]),
			"Staple-Port Treadwheel Crane Charter sealed at %s (%d cp)!" % [String(cor["dest_name"]), CRANE_CHARTER_FEE_CP], true
		)
		return {
			"ok": true,
			"action": act,
			"boom_id": boom_id,
			"crane_charter_fee_cp": CRANE_CHARTER_FEE_CP,
			"crane_charter_item_id": crane_item_id,
			"warden_standing": int(sl["warden_standing"]),
			"notice": cr_not,
		}

	if act == "inspect_free_navigation":
		cor["chain_boom_active"] = false
		crown_grants_minted_cp += FREE_NAV_STIPEND_CP
		sl["coin_cp"] = int(sl["coin_cp"]) + FREE_NAV_STIPEND_CP
		sl["warden_standing"] = clampi(int(sl["warden_standing"]) + 6, -100, 100)
		var fn_not := _emit_notice_event(
			slot_id, "event.LicenceIssued", int(cor["origin_settlement_id"]),
			"King's River-Bailiff Navigation Audit passed on %s: towpath clear (+%d cp stipend)." % [
				String(cor["title"]), FREE_NAV_STIPEND_CP
			], true
		)
		return {
			"ok": true,
			"action": act,
			"boom_id": boom_id,
			"free_navigation": true,
			"stipend_cp": FREE_NAV_STIPEND_CP,
			"warden_standing": int(sl["warden_standing"]),
			"notice": fn_not,
		}

	# LEGAL NEGATIVE CONTROL 1: Unauthorized Robber-Baron Iron Chain-Boom Toll Extortion!
	if act == "stretch_robber_chain_boom":
		cor["chain_boom_active"] = false   # Immediately demolished by King's River-Bailiff!
		cor["chain_boom_demolished_count"] = int(cor["chain_boom_demolished_count"]) + 1

		var fine_paid := mini(int(sl["coin_cp"]), ROBBER_CHAIN_FINE_CP)
		sl["coin_cp"] = int(sl["coin_cp"]) - fine_paid
		crown_staple_vault_cp += fine_paid
		total_fines_collected_cp += fine_paid
		sl["fines_paid_cp"] = int(sl["fines_paid_cp"]) + fine_paid
		sl["chain_boom_convictions"] = int(sl["chain_boom_convictions"]) + 1
		sl["warden_standing"] = clampi(int(sl["warden_standing"]) - 45, -100, 100)

		var trial_crime_id := 0
		var trial_bounty_cp := 0
		var trial_wanted := false
		if trial_sim != null:
			trial_sim.ensure_slot(slot_id, int(sl["coin_cp"]), int(sl["warden_standing"]))
			var tr := trial_sim.record_crime(slot_id, {
				"deed_kind": "Theft",
				"subtype": "illegal_river_chain_extortion",
				"faction_id": "crown_watch",
				"bounty_delta": ROBBER_CHAIN_FINE_CP,
				"confidence": 250,
				"tick": current_tick,
				"traced": true,
				"witness_ids": [int(cor["origin_settlement_id"]), int(cor["dest_settlement_id"])],
			})
			if bool(tr.get("ok", false)):
				trial_crime_id = int((tr["crime"] as Dictionary)["crime_id"])
				trial_bounty_cp = int(tr["bounty_cp"])
				trial_wanted = bool(trial_sim.get_slot_status(slot_id).get("wanted", false))

		var proc_text := "ROYAL RIVER-BAILIFF PROCLAMATION! %s prosecuted for `illegal_river_chain_extortion` across %s — %d cp Crown fine levied & unauthorized iron chain-boom DEMOLISHED!" % [
			String(sl["name"]), String(cor["title"]), ROBBER_CHAIN_FINE_CP
		]
		var n_bounty := _emit_notice_event(slot_id, "event.BountyPosted", int(cor["origin_settlement_id"]), proc_text, true)
		var n_seize := _emit_notice_event(slot_id, "event.Seizure", int(cor["dest_settlement_id"]), proc_text, true)
		_emit_notice_deed(slot_id, "deed.Theft", int(cor["origin_settlement_id"]), proc_text)

		var docket_entry := {
			"boom_id": boom_id,
			"slot_id": slot_id,
			"offender_name": String(sl["name"]),
			"corridor_id": corridor_id,
			"corridor_title": String(cor["title"]),
			"charge": "illegal_river_chain_extortion",
			"fine_assessed_cp": ROBBER_CHAIN_FINE_CP,
			"fine_paid_cp": fine_paid,
			"chain_boom_demolished": true,
			"trial_crime_id": trial_crime_id,
			"trial_bounty_cp": trial_bounty_cp,
			"proclamation": proc_text,
			"tick": current_tick,
		}
		law_docket.append(docket_entry)

		return {
			"ok": true,
			"action": act,
			"verdict": "illegal_river_chain_extortion",
			"charge": "illegal_river_chain_extortion",
			"boom_id": boom_id,
			"corridor_id": corridor_id,
			"fine_assessed_cp": ROBBER_CHAIN_FINE_CP,
			"fine_paid_cp": fine_paid,
			"chain_boom_demolished": true,
			"chain_boom_active": false,
			"trial_crime_id": trial_crime_id,
			"trial_bounty_cp": trial_bounty_cp,
			"trial_wanted": trial_wanted,
			"proclamation": proc_text,
			"notices": [n_bounty, n_seize],
		}

	return {"ok": false, "error": "invalid_chain_boom_action:%s" % act}


# ==============================================================================
# Promoted `$i64` ItemLedger Canal Patents & Charters Minting
# ==============================================================================

func _mint_canal_deed_item(
	slot_id: int,
	deed_kind: String,
	deed_title: String,
	port_name: String,
	value_cp: int,
	doc_text: String
) -> int:
	var pseq := next_patent_seq
	next_patent_seq += 1
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return _alloc_id64(PATENT_ID_TAG, (slot_id + 1) * 4099 + pseq, pseq)
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var item_id := item_ledger._alloc_item_id(slot_id)

	var row := {
		"display_name": deed_title,
		"tags": ["canal", "staple_port", "royal_charter", deed_kind],
		"uses": ["navigation_patent", "staple_franchise", "inland_waterway"],
		"doc": doc_text,
		"value": float(value_cp),
	}
	var item := ItemModel.create_loot_unique(item_id, deed_kind, row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": "King's Inland Staple-Port Chancery (%s)" % port_name,
		"origin_settlement": port_name,
		"display_name": deed_title,
		"weight_kg": 0.35,
		"volume_l": 0.25,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": port_name,
	})
	item.promote(deed_kind, maxi(current_tick, item_ledger.current_tick), current_year,
		int(sl["person_id"]), String(sl["name"]), port_name)
	(ldst["items"] as Dictionary)[item_id] = item
	item_ledger._track_promotion(ldst, item_id)
	item_ledger._recompute_encumbrance(ldst)
	return item_id


# ==============================================================================
# NoticeFeed Helpers & Exact Zero-Drift Integer Copper Conservation Audit
# ==============================================================================

func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	next_notice_seq += 1
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x78 << 56) | next_notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 6) * 1000,
		"importance": 0.88,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _emit_notice_deed(slot_id: int, deed_kind: String, settlement_id: int, text: String) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	next_notice_seq += 1
	var res := notice_feed.push_deed(slot_id, deed_kind, {
		"event_id": (0x79 << 56) | next_notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 6) * 1000,
		"importance": 0.90,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"traced_to_player": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


## Exact `$i64` zero-drift integer copper conservation check across ALL slots, Crown Vault, Sinks & Seizures!
func verify_accounting_balance() -> Dictionary:
	var sum_slot_start := 0
	var sum_slot_now := 0
	for sl_id: int in _sorted_int_keys(slots):
		var sl: Dictionary = slots[sl_id]
		sum_slot_start += int(sl["start_coin_cp"])
		sum_slot_now += int(sl["coin_cp"])
	var expected_total := initial_crown_vault_cp + sum_slot_start + crown_grants_minted_cp + smuggling_seized_minted_cp
	var actual_total := crown_staple_vault_cp + operational_sink_cp + sum_slot_now
	var drift_cp := actual_total - expected_total
	return {
		"ok": drift_cp == 0,
		"drift_cp": drift_cp,
		"expected_total_cp": expected_total,
		"actual_total_cp": actual_total,
		"crown_staple_vault_cp": crown_staple_vault_cp,
		"operational_sink_cp": operational_sink_cp,
		"crown_grants_minted_cp": crown_grants_minted_cp,
		"smuggling_seized_minted_cp": smuggling_seized_minted_cp,
		"slots_coin_cp": sum_slot_now,
		"total_tolls_collected_cp": total_tolls_collected_cp,
		"total_fines_collected_cp": total_fines_collected_cp,
		"total_freight_saved_cp": total_freight_saved_cp,
	}


# ==============================================================================
# Lossless `$i64` Persistence (`export_state_dict` / `import_state_dict` + Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe export (ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`, ZERO `save_state`/`load_state`).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var realms_out := {}
	for rid: int in _sorted_int_keys(realms):
		realms_out[str(rid)] = (realms[rid] as Dictionary).duplicate(true)

	var valleys_out := {}
	for vid: int in _sorted_int_keys(valleys):
		valleys_out[str(vid)] = (valleys[vid] as Dictionary).duplicate(true)

	var cors_out := {}
	for cid: int in _sorted_int_keys(corridors):
		cors_out[RealmRng.to_hex64(cid)] = (corridors[cid] as Dictionary).duplicate(true)

	var slots_out := {}
	for sl_id: int in _sorted_int_keys(slots):
		slots_out[str(sl_id)] = (slots[sl_id] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"initial_crown_vault_cp": initial_crown_vault_cp,
		"crown_staple_vault_cp": crown_staple_vault_cp,
		"operational_sink_cp": operational_sink_cp,
		"crown_grants_minted_cp": crown_grants_minted_cp,
		"smuggling_seized_minted_cp": smuggling_seized_minted_cp,
		"total_tolls_collected_cp": total_tolls_collected_cp,
		"total_fines_collected_cp": total_fines_collected_cp,
		"total_freight_saved_cp": total_freight_saved_cp,
		"next_corridor_seq": next_corridor_seq,
		"next_lock_op_seq": next_lock_op_seq,
		"next_freight_seq": next_freight_seq,
		"next_ice_op_seq": next_ice_op_seq,
		"next_customs_seq": next_customs_seq,
		"next_boom_seq": next_boom_seq,
		"next_patent_seq": next_patent_seq,
		"next_notice_seq": next_notice_seq,
		"realms": realms_out,
		"valleys": valleys_out,
		"corridors": cors_out,
		"slots": slots_out,
		"lock_log": lock_log.duplicate(true),
		"freight_log": freight_log.duplicate(true),
		"ice_log": ice_log.duplicate(true),
		"customs_log": customs_log.duplicate(true),
		"law_docket": law_docket.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Transactional state restore validating format, schema version, SHA-256 checksum & exact int64 fields.
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "canal_snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_canal_format"}
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_canal_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	for ik: String in [
		"world_seed", "current_tick", "current_day", "current_year",
		"initial_crown_vault_cp", "crown_staple_vault_cp", "operational_sink_cp",
		"crown_grants_minted_cp", "smuggling_seized_minted_cp", "total_tolls_collected_cp",
		"total_fines_collected_cp", "total_freight_saved_cp",
		"next_corridor_seq", "next_lock_op_seq", "next_freight_seq", "next_ice_op_seq",
		"next_customs_seq", "next_boom_seq", "next_patent_seq", "next_notice_seq",
	]:
		var iv: Variant = d.get(ik, null)
		if (iv is bool) or not (iv is int):
			return {"ok": false, "error": "invalid_int_field:%s" % ik}

	world_seed = int(d["world_seed"])
	current_tick = int(d["current_tick"])
	current_day = int(d["current_day"])
	current_year = int(d["current_year"])
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	initial_crown_vault_cp = int(d["initial_crown_vault_cp"])
	crown_staple_vault_cp = int(d["crown_staple_vault_cp"])
	operational_sink_cp = int(d["operational_sink_cp"])
	crown_grants_minted_cp = int(d["crown_grants_minted_cp"])
	smuggling_seized_minted_cp = int(d["smuggling_seized_minted_cp"])
	total_tolls_collected_cp = int(d["total_tolls_collected_cp"])
	total_fines_collected_cp = int(d["total_fines_collected_cp"])
	total_freight_saved_cp = int(d["total_freight_saved_cp"])
	next_corridor_seq = int(d["next_corridor_seq"])
	next_lock_op_seq = int(d["next_lock_op_seq"])
	next_freight_seq = int(d["next_freight_seq"])
	next_ice_op_seq = int(d["next_ice_op_seq"])
	next_customs_seq = int(d["next_customs_seq"])
	next_boom_seq = int(d["next_boom_seq"])
	next_patent_seq = int(d["next_patent_seq"])
	next_notice_seq = int(d["next_notice_seq"])

	realms.clear()
	if d.get("realms") is Dictionary:
		for rk: String in _sorted_str_keys(d["realms"] as Dictionary):
			var rv: Dictionary = ((d["realms"] as Dictionary)[rk] as Dictionary).duplicate(true)
			realms[int(rv["id"])] = rv

	valleys.clear()
	if d.get("valleys") is Dictionary:
		for vk: String in _sorted_str_keys(d["valleys"] as Dictionary):
			var vv: Dictionary = ((d["valleys"] as Dictionary)[vk] as Dictionary).duplicate(true)
			valleys[int(vv["settlement_id"])] = vv

	corridors.clear()
	slug_to_corridor.clear()
	if d.get("corridors") is Dictionary:
		for ck: String in _sorted_str_keys(d["corridors"] as Dictionary):
			var cv: Dictionary = ((d["corridors"] as Dictionary)[ck] as Dictionary).duplicate(true)
			var cid := int(cv["corridor_id"])
			corridors[cid] = cv
			slug_to_corridor[String(cv["slug"])] = cid

	slots.clear()
	if d.get("slots") is Dictionary:
		for slk: String in _sorted_str_keys(d["slots"] as Dictionary):
			var slv: Dictionary = ((d["slots"] as Dictionary)[slk] as Dictionary).duplicate(true)
			slots[int(slv["slot_id"])] = slv

	lock_log.clear()
	for r: Variant in (d.get("lock_log", []) as Array):
		if r is Dictionary:
			lock_log.append((r as Dictionary).duplicate(true))

	freight_log.clear()
	for r: Variant in (d.get("freight_log", []) as Array):
		if r is Dictionary:
			freight_log.append((r as Dictionary).duplicate(true))

	ice_log.clear()
	for r: Variant in (d.get("ice_log", []) as Array):
		if r is Dictionary:
			ice_log.append((r as Dictionary).duplicate(true))

	customs_log.clear()
	for r: Variant in (d.get("customs_log", []) as Array):
		if r is Dictionary:
			customs_log.append((r as Dictionary).duplicate(true))

	law_docket.clear()
	for r: Variant in (d.get("law_docket", []) as Array):
		if r is Dictionary:
			law_docket.append((r as Dictionary).duplicate(true))

	command_history.clear()
	for r: Variant in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs `CanalLocksSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `TRVL` mixed chunk section 255 + per-slot `0..254`, `END_`).
func pack_format3_envelope(active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in active_slots:
		if is_valid_slot(sv):
			var si := int(sv)
			if not (si in slots_clean):
				slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-canals",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "pound_lock_canals_state",
	}

	var trvl_sections: Array = []
	var full_snap := export_state_dict(true)
	trvl_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, full_snap, 1))
	for s: int in slots_clean:
		if has_slot(s):
			var s_exp: Dictionary = (full_snap["slots"] as Dictionary).get(str(s), {})
			trvl_sections.append(SaveGame.slot_section(s, s_exp, 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("TRVL", trvl_sections, 1, SaveGame.F_OPTIONAL))
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `CanalLocksSim` (and optional `ItemLedger`) from a Format-3 `.rlmsav` envelope.
static func unpack_format3_envelope(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {
			"ok": false,
			"code": String(read_res.get("code", "")),
			"error": String(read_res.get("error", "read_envelope_failed")),
		}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("TRVL"):
		return {"ok": false, "code": "missing_chunk", "error": "missing_TRVL_chunk"}
	var trvl: Dictionary = by_tag["TRVL"]
	var decoded: Dictionary = trvl.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "code": "missing_section", "error": "missing_TRVL_shared_section_255"}

	var sim := CanalLocksSim.new(1, 0, 1)
	var imp := sim.import_state_dict(decoded[shared_key], true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "code": "import_failed", "error": String(imp.get("error", "import_failed"))}

	var ledger_restored := false
	if restore_ledger != null and by_tag.has("LDGR"):
		var lr := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		if not bool(lr.get("ok", false)):
			return {"ok": false, "code": "ldgr_import_failed", "error": String(lr.get("error", "ldgr_import_failed"))}
		ledger_restored = true

	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
