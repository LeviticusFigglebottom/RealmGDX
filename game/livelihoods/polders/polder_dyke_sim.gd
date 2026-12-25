class_name PolderDykeSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Medieval Coastal Sea-Dykes, 3-Stage Windmill
## Marsh-Drainage Polders (*Molengang*), Tidal Flap-Sluices & Dyke-Reeve *Spade-Right*
## (*Spaderecht*) Flood Law natively inside `game/livelihoods/polders/` for REALM: Living World (`RealmGDX`).
##
## Units (100% deterministic pure integer math — ZERO floats in authoritative sim state!):
##   - `cp`   : copper pence (exact 0 cp drift conservation across Water-Board Vault, Slots & Sinks)
##   - `bp`   : basis points (`10000` = `100.00%`; reclaimed polder uplift = `+32000 bp` = `+320%`!)
##   - `cm`   : elevation, marsh water depth & tide/surge height in centimeters
##              (`-250 cm` raw tidal marsh, `380 cm` autumn spring-tide storm surge!)
##   - `dkts` : deci-knots wind speed (`45 dkts` = `4.5 kt` calm stall, `240 dkts` = `24.0 kt` gale brake fire!)
##   - `dc`   : deci-Celsius (`6000 dc` = `600.0°C` unreefed windmill brake-wheel fire threshold)
##   - `s_bp` : soil & marsh salinity in basis points (`350 bp` = `3.50%` seawater vs `20 bp` freshwater loam!)
##
## Live Cross-System Couplings (100% real repo APIs, zero mocks):
##   - Live C++ `Chronicle`: anchors coastal delta & estuary low-lying marshes (`-250 cm` below high tide)
##   - Live `HydropowerMillsSim`: windmill sail aerodynamics, windshaft torque curves, calm stall (`< 45 dkts`),
##     and live C++ `MatterSim` `windmill_brake_fire` (`>= 600°C`) on unreefed sails in storm gales (`>= 240 dkts`)
##   - Live `ManorEstateSim`: reclaimed dry polders lift lowland estate rent bonus (`+320%` / `+32000 bp`) &
##     freehold valuation; *Spade-Right* forfeiture updates estate liability
##   - Live `WeatherClimateSim` + C++ `MatterSim` + `SaltworksFisherySim`:
##       * `380 cm` Autumn Spring-Tide Storm Surge ruptures an Unreinforced Mud-Bank Dyke in live `MatterSim`
##         (`polder_storm_flooded = true`, crops ruined, seawater salinity spike synced with `SaltworksFisherySim`!)
##       * Armored Clay-Core & Wicker-Fascine Stone-Revetted Sea-Dyke holds full `380 cm` surge cleanly
##         (`dyke_held_storm_surge = true`, `0` flooded polder cells, crops `100%` intact!)
##       * Emergency 3-stage windmill scoop-wheel chain pumps a storm-flooded polder bowl back dry in live `MatterSim`!
##   - Live `HeraldryGenerator` (100% RoT Water-Board & Dyke-Reeve banners), `TrialSim` + `NoticeFeed`
##     ancient *Spade-Right* (`spade_duty_neglect_forfeit`, `390 cp` Water-Board fine + ceremonial estate transfer
##     + Flood-Watch Proclamation!) vs promoted `$i64` `ItemLedger` **Dyke-Reeve Water-Board Charter**,
##     **Reclaimed Polder Freehold Deed**, and **Brass Tide-Gauge Standard**!
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation (`0` leakage),
##     lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav` (`ECON` + `LDGR`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`/`save_state`/`load_state`.

const SCHEMA_FORMAT := "realm-coastal-polders/1"
const SCHEMA_VERSION := 1

const BPS_SCALE := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## High-Bit Positive 64-bit Domain Tags (> 2^53 - 1 -> strictly exercises lossless `$i64` JSON!)
const POLDER_ID_TAG   := 0x51 << 56
const DYKE_OP_ID_TAG  := 0x52 << 56
const PUMP_OP_ID_TAG  := 0x53 << 56
const SURGE_OP_ID_TAG := 0x54 << 56
const HARVEST_ID_TAG  := 0x55 << 56
const SPADE_ID_TAG    := 0x56 << 56
const DEED_ID_TAG     := 0x57 << 56

## Lowland Elevation, Sea-Dyke Crest, Storm Surge & 3-Stage *Molengang* Constants (cm, bp, dkts)
const MARSH_ELEVATION_CM := -250             # -2.50 m below mean high tide (0 cm)
const INITIAL_MARSH_WATER_CM := 250          # 250 cm standing drowned reed-bog depth
const LOW_TIDE_SEA_CM := -180                # -1.80 m low-tide sea surface enabling gravity flap-sluice outfall
const BOEZEM_CANAL_LEVEL_CM := 90            # +0.90 m elevated ring-canal (*boezem*) head
const SPRING_TIDE_SURGE_CM := 380            # 380 cm (+3.80 m) Autumn Spring-Tide Storm Surge benchmark!

const MUD_DYKE_CREST_CM := 260               # Unreinforced mud bank crest (overtopped & ruptured at 380 cm!)
const ARMORED_DYKE_CREST_CM := 440           # Clay-core + wicker-fascine stone-revetted sea-dyke (holds 380 cm!)

const STAGE1_LIFT_CM := 120                  # Lower polder mill: -250 -> -130 cm
const STAGE2_LIFT_CM := 115                  # Middle catch-basin mill: -130 -> -15 cm
const STAGE3_LIFT_CM := 105                  # Upper ring-canal mill: -15 -> +90 cm (total 340 cm!)

const MIN_WIND_DKTS := 45                    # < 4.5 kt calm stagnation stalls scoop-wheels (matches HydropowerMillsSim!)
const GALE_DANGER_WIND_DKTS := 240           # >= 24.0 kt storm gale requires reefed sails (matches HydropowerMillsSim!)
const BRAKE_FIRE_MIN_DC := 6000              # >= 600.0°C live MatterSim brake-wheel fire threshold

## Agricultural Yield Uplift, Soil Salinity & Exact Copper Accounting Constants (cp & bp)
const RECLAIMED_YIELD_UPLIFT_BP := 32000     # +320.00% reclaimed polder agricultural rent uplift (4.20x raw bog!)
const RECLAIMED_YIELD_MULT_BP := 42000       # 10000 + 32000 = 42000 bp (exact 4.20x multiplier!)
const RAW_BOG_SALINITY_BP := 210             # 2.10% brackish coastal marsh baseline
const SEAWATER_SALINITY_BP := 350            # 3.50% North-Sea coastal salinity (matches SaltworksFisherySim!)
const RECLAIMED_LOAM_SALINITY_BP := 20       # 0.20% freshwater desalinized polder loam

const INITIAL_WATER_BOARD_VAULT_CP := 6000
const MUD_DYKE_BUILD_COST_CP := 90
const ARMORED_DYKE_BUILD_COST_CP := 280
const TIDAL_SLUICE_COST_CP := 60
const WINDPUMP_SHIFT_FEE_CP := 35
const MILL_REPAIR_FEE_CP := 75
const WATER_BOARD_CHARTER_FEE_CP := 110
const SPADE_RIGHT_FINE_CP := 390             # Statutory Water-Board *Spaderecht* neglect forfeiture fine!
const WATER_BOARD_ASSESSMENT_BP := 1000      # 10.00% Water-Board dyke-upkeep tax on reclaimed polder harvests
const ESTATE_VALUATION_UPLIFT_CP := 640      # Direct freehold valuation boost per reclaimed polder tract

## 5 Canonical Slot-Scoped CommandOps (registered via CommandOps.register; never edits command_ops.gd)
const POLDER_COMMANDS := [
	[&"polder_build_sea_dyke", CommandOps.Route.SIM,
		["polder_id", "dyke_grade", "install_tidal_sluice"],
		{"polder_id": TYPE_INT, "dyke_grade": TYPE_STRING, "install_tidal_sluice": TYPE_BOOL}],
	[&"polder_run_windpump_chain", CommandOps.Route.SIM,
		["polder_id", "stages_active", "sails_reefed", "tide_phase"],
		{"polder_id": TYPE_INT, "stages_active": TYPE_INT, "sails_reefed": TYPE_BOOL, "tide_phase": TYPE_STRING}],
	[&"polder_test_storm_surge", CommandOps.Route.SIM,
		["polder_id", "surge_cm", "run_live_matter"],
		{"polder_id": TYPE_INT, "surge_cm": TYPE_INT, "run_live_matter": TYPE_BOOL}],
	[&"polder_harvest_reclaimed_tulips", CommandOps.Route.SIM,
		["polder_id", "crop_kind", "acres"],
		{"polder_id": TYPE_INT, "crop_kind": TYPE_STRING, "acres": TYPE_INT}],
	[&"polder_enforce_spade_right", CommandOps.Route.SIM,
		["polder_id", "target_slot", "action"],
		{"polder_id": TYPE_INT, "target_slot": TYPE_INT, "action": TYPE_STRING}],
]

const DYKE_GRADES := {
	"none": {
		"id": "none",
		"label": "Unprotected Tidal Reed-Marsh",
		"crest_cm": 0,
		"cost_cp": 0,
		"armored": false,
	},
	"mud_bank": {
		"id": "mud_bank",
		"label": "Unreinforced Mud-Bank Dyke",
		"crest_cm": MUD_DYKE_CREST_CM,
		"cost_cp": MUD_DYKE_BUILD_COST_CP,
		"armored": false,
	},
	"armored_clay_fascine": {
		"id": "armored_clay_fascine",
		"label": "Armored Clay-Core & Wicker-Fascine Sea-Dyke",
		"crest_cm": ARMORED_DYKE_CREST_CM,
		"cost_cp": ARMORED_DYKE_BUILD_COST_CP,
		"armored": true,
	},
}

const CROP_SPECS := {
	"marsh_reeds": {
		"id": "marsh_reeds",
		"label": "Brackish Marsh Thatch Reeds",
		"requires_dry_polder": false,
		"base_rent_cp_per_acre": 25,
		"reclaimed_cp_per_acre": 25,
	},
	"polder_wheat": {
		"id": "polder_wheat",
		"label": "Reclaimed Lowland Golden Wheat",
		"requires_dry_polder": true,
		"base_rent_cp_per_acre": 25,
		"reclaimed_cp_per_acre": 105,  # Exact +320% (4.20x * 25 = 105 cp/acre!)
	},
	"royal_tulips": {
		"id": "royal_tulips",
		"label": "Crimson, Gold & Violet Royal Tulips",
		"requires_dry_polder": true,
		"base_rent_cp_per_acre": 35,
		"reclaimed_cp_per_acre": 147,  # Exact +320% (4.20x * 35 = 147 cp/acre!)
	},
}

const POLDER_ARCHETYPES := [
	{
		"slug": "zuider_fen_polder",
		"title": "Zuider Fen Lowland Polder",
		"estuary_kind": "tidal_delta",
		"acres": 16,
		"diorama_id": "octagonal_polder_drainage_windmill",
	},
	{
		"slug": "scheldt_saltmarsh_polder",
		"title": "Scheldt Sea-Dyke Saltmarsh Polder",
		"estuary_kind": "coastal_estuary",
		"acres": 14,
		"diorama_id": "armored_clay_sea_dyke_and_tidal_sluice",
	},
	{
		"slug": "ostend_tulip_polder",
		"title": "Ostend Royal Tulip & Wheat Polder",
		"estuary_kind": "reclaimed_basin",
		"acres": 18,
		"diorama_id": "reclaimed_tulip_and_wheat_polder_farm",
	},
]

const FALLBACK_ESTUARIES := [
	{"id": 7401, "name": "Zuidhaven Delta",  "owner": 401, "population": 2250, "culture": "hearthfolk"},
	{"id": 7402, "name": "Scheldtmeer Quay", "owner": 402, "population": 1980, "culture": "fjordfolk"},
	{"id": 7403, "name": "Oostdam Lowlands", "owner": 401, "population": 2540, "culture": "hearthfolk"},
]

const WATER_BOARD_HERALDRY_PRESETS := [
	{"division": "per_fess",  "field_primary": "azure",  "field_secondary": "argent", "charge": "wave",  "charge_tincture": "or"},
	{"division": "chevron",   "field_primary": "vert",   "field_secondary": "or",     "charge": "tower", "charge_tincture": "gules"},
	{"division": "cross",     "field_primary": "azure",  "field_secondary": "or",     "charge": "crown", "charge_tincture": "gules"},
]

# ==============================================================================
# Authoritative Pure-Integer Simulation State (ZERO floats!)
# ==============================================================================

var world_seed: int = 9101910191019101
var current_tick: int = 1440 * 12
var current_day: int = 12
var current_year: int = 114

var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

## Exact Zero-Drift Integer Copper Conservation Ledgers
var initial_water_board_vault_cp: int = INITIAL_WATER_BOARD_VAULT_CP
var water_board_vault_cp: int = INITIAL_WATER_BOARD_VAULT_CP
var vendor_sink_cp: int = 0
var harvest_gross_minted_cp: int = 0
var crown_grants_minted_cp: int = 0
var total_dyke_assessments_cp: int = 0
var total_spade_fines_cp: int = 0

## Deterministic Sequence Counters
var next_polder_seq: int = 1
var next_dyke_op_seq: int = 1
var next_pump_op_seq: int = 1
var next_surge_op_seq: int = 1
var next_harvest_seq: int = 1
var next_spade_seq: int = 1
var next_deed_seq: int = 1
var next_notice_seq: int = 1

var realms: Dictionary = {}             # int realm_id -> Dictionary (includes 100% RoT Water-Board arms)
var estuaries: Dictionary = {}          # int settlement_id -> Dictionary
var polders: Dictionary = {}            # int polder_id ($i64) -> Lowland Polder Tract Dictionary
var slug_to_polder: Dictionary = {}     # String slug -> int polder_id
var slots: Dictionary = {}              # int slot_id (0..254) -> Strictly Isolated Per-Slot State

var dyke_log: Array[Dictionary] = []
var windpump_log: Array[Dictionary] = []
var surge_log: Array[Dictionary] = []
var harvest_log: Array[Dictionary] = []
var spade_docket: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Non-Owning Live Cross-Subsystem References (attached at runtime!)
var weather_sim: WeatherClimateSim = null
var mills_sim: HydropowerMillsSim = null
var estate_sim: ManorEstateSim = null
var saltworks_sim: SaltworksFisherySim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null


func _init(p_world_seed: int = 9101910191019101, p_start_tick: int = 1440 * 12, p_year: int = 114) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	_sync_day()
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_estuaries()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in POLDER_COMMANDS:
		if not CommandOps.register(
			row[0] as StringName,
			int(row[1]) as CommandOps.Route,
			row[2] as Array,
			row[3] as Dictionary
		):
			all_ok = false
	return all_ok


# ==============================================================================
# Live Cross-System Attachments
# ==============================================================================

func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_mills_sim(sim: HydropowerMillsSim) -> void:
	mills_sim = sim


func attach_estate_sim(sim: ManorEstateSim) -> void:
	estate_sim = sim


func attach_saltworks_sim(sim: SaltworksFisherySim) -> void:
	saltworks_sim = sim


func attach_trial_sim(sim: TrialSim) -> void:
	trial_sim = sim


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


# ==============================================================================
# Pure-Integer Helpers & Lossless $i64 Allocators
# ==============================================================================

@warning_ignore("integer_division")
func _sync_day() -> void:
	current_day = maxi(1, current_tick / TICKS_PER_DAY)


static func is_valid_slot(slot_v: Variant) -> bool:
	return (slot_v is int) and not (slot_v is bool) and int(slot_v) >= 0 and int(slot_v) <= MAX_SLOT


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


func _generate_rot_water_board_arms(ent_id: int, culture_id: String, board_name: String, preset_idx: int) -> Dictionary:
	var preset: Dictionary = WATER_BOARD_HERALDRY_PRESETS[posmod(preset_idx, WATER_BOARD_HERALDRY_PRESETS.size())]
	var arms := HeraldryGenerator.generate_arms(world_seed, ent_id, culture_id, {
		"entity_kind": "faction",
		"entity_name": board_name,
		"division": String(preset["division"]),
		"field_primary": String(preset["field_primary"]),
		"field_secondary": String(preset["field_secondary"]),
		"charge": String(preset["charge"]),
		"charge_tincture": String(preset["charge_tincture"]),
	})
	var chk := HeraldryGenerator.validate_arms(arms)
	if not bool(chk.get("rule_of_tincture_ok", false)):
		arms = HeraldryGenerator.generate_arms(world_seed, ent_id ^ 0x55AA, "imperial", {
			"entity_kind": "faction",
			"entity_name": board_name,
			"division": "per_fess",
			"field_primary": "azure",
			"field_secondary": "argent",
			"charge": "wave",
			"charge_tincture": "or",
		})
	return arms


# ==============================================================================
# Live C++ Chronicle Coastal Delta & Estuary Marsh Binding
# ==============================================================================

func _seed_fallback_estuaries() -> void:
	estuaries.clear()
	realms.clear()
	polders.clear()
	slug_to_polder.clear()
	for i in FALLBACK_ESTUARIES.size():
		var fe: Dictionary = FALLBACK_ESTUARIES[i]
		var sid := int(fe["id"])
		var rid := int(fe["owner"])
		var cult := String(fe["culture"])
		if not realms.has(rid):
			var rname := "Water-Board of %s" % String(fe["name"])
			realms[rid] = {
				"id": rid,
				"name": rname,
				"culture_id": cult,
				"arms": _generate_rot_water_board_arms(rid, cult, rname, i),
			}
		estuaries[sid] = {
			"settlement_id": sid,
			"name": String(fe["name"]),
			"realm_id": rid,
			"realm_name": String((realms[rid] as Dictionary)["name"]),
			"population": int(fe["population"]),
			"culture_id": cult,
			"elevation_cm": MARSH_ELEVATION_CM,
			"goods_index_bp": BPS_SCALE,
		}
	_rebuild_polder_tracts_from_estuaries()


## Binds directly to a live C++ `Chronicle` world, anchoring coastal tidal delta & estuary
## settlements sitting `-2.5 m` (`-250 cm`) below mean high tide with 100% RoT Water-Board arms.
func bind_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	return sync_from_chronicle(chronicle, data_dir)


func sync_from_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}

	var c_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if c_year > 0:
		current_year = maxi(current_year, c_year)
	var c_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	if c_tick > 0:
		current_tick = maxi(current_tick, c_tick)
	_sync_day()
	chronicle_state_hash = String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	var raw_setls: Array[Dictionary] = []
	if chronicle.has_method(&"get_settlements"):
		var sv_arr: Variant = chronicle.call(&"get_settlements")
		if sv_arr is Array:
			for sv in (sv_arr as Array):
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

	var raw_realms: Dictionary = {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					raw_realms[int((rv as Dictionary).get("id", 0))] = rv as Dictionary

	estuaries.clear()
	realms.clear()
	var count := mini(raw_setls.size(), 6)
	for i in range(count):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 7401 + i))
		var sname := String(sd.get("name", "Lowland Delta %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Lowland Delta %d" % (i + 1)
		var pop := maxi(60, int(sd.get("population", 220)))
		var rid := int(sd.get("owner", 401 + i))
		var rname := "Coastal Water-Board %d" % (i + 1)
		if raw_realms.has(rid):
			rname = "%s Water-Board" % String((raw_realms[rid] as Dictionary).get("name", "Lowland"))

		var cult := "hearthfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cult = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var goods_idx_bp := BPS_SCALE
		if chronicle.has_method(&"prices"):
			var pr_v: Variant = chronicle.call(&"prices", sid)
			if pr_v is Dictionary and (pr_v as Dictionary).get("goods") is Array:
				for gv in ((pr_v as Dictionary)["goods"] as Array):
					if gv is Dictionary:
						var ir_v: Variant = (gv as Dictionary).get("index_ratio", 1.0)
						if (ir_v is float or ir_v is int) and not (ir_v is bool) and is_finite(float(ir_v)):
							goods_idx_bp = clampi(int(round(float(ir_v) * 10000.0)), 8500, 14500)
							break

		if not realms.has(rid):
			realms[rid] = {
				"id": rid,
				"name": rname,
				"culture_id": cult,
				"arms": _generate_rot_water_board_arms(rid, cult, rname, i),
			}
		estuaries[sid] = {
			"settlement_id": sid,
			"name": sname,
			"realm_id": rid,
			"realm_name": rname,
			"population": pop,
			"culture_id": cult,
			"elevation_cm": MARSH_ELEVATION_CM,
			"goods_index_bp": goods_idx_bp,
		}

	chronicle_bound = true
	_rebuild_polder_tracts_from_estuaries()
	return {
		"ok": true,
		"estuary_count": estuaries.size(),
		"polder_count": polders.size(),
		"realm_count": realms.size(),
		"chronicle_state_hash": chronicle_state_hash,
		"polder_ids": list_polder_ids(),
	}


func _rebuild_polder_tracts_from_estuaries() -> void:
	polders.clear()
	slug_to_polder.clear()
	var eids := _sorted_int_keys(estuaries)
	if eids.is_empty():
		return
	for i in POLDER_ARCHETYPES.size():
		var arch: Dictionary = POLDER_ARCHETYPES[i]
		var eid := eids[i % eids.size()]
		var est: Dictionary = estuaries[eid]
		var pseq := next_polder_seq
		next_polder_seq += 1
		var pid := _alloc_id64(POLDER_ID_TAG, eid ^ (pseq * 8191 + i), RealmRng.STREAM_WG_RESOURCES, pseq)
		var slug := String(arch["slug"])
		var rid := int(est["realm_id"])
		var arms: Dictionary = ((realms.get(rid, {}) as Dictionary).get("arms", {}) as Dictionary).duplicate(true)
		if arms.is_empty():
			arms = _generate_rot_water_board_arms(pid, String(est["culture_id"]), String(arch["title"]), i)

		polders[pid] = {
			"polder_id": pid,
			"slug": slug,
			"title": "%s (%s)" % [String(arch["title"]), String(est["name"])],
			"estuary_kind": String(arch["estuary_kind"]),
			"diorama_id": String(arch["diorama_id"]),
			"settlement_id": eid,
			"settlement_name": String(est["name"]),
			"realm_id": rid,
			"realm_name": String(est["realm_name"]),
			"culture_id": String(est["culture_id"]),
			"water_board_arms": arms,
			"owner_slot": -1,
			"linked_estate_id": 0,
			"acres": int(arch["acres"]),
			"elevation_cm": MARSH_ELEVATION_CM,
			"marsh_water_depth_cm": INITIAL_MARSH_WATER_CM,
			"boezem_level_cm": BOEZEM_CANAL_LEVEL_CM,
			"dyke_grade": "none",
			"dyke_crest_cm": 0,
			"tidal_sluice_installed": false,
			"dyke_rod_maintained": false,
			"dyke_duty_shirked": false,
			"spade_planted": false,
			"forfeited_from_slot": -1,
			"polder_reclaimed_dry": false,
			"polder_storm_flooded": false,
			"dyke_held_storm_surge": false,
			"last_surge_cm": 0,
			"last_flooded_cells": 0,
			"soil_salinity_bp": RAW_BOG_SALINITY_BP,
			"crop_integrity_bp": BPS_SCALE,
			"yield_uplift_bp": 0,
			"windmill_stages_built": 3,
			"windmill_integrity_bp": BPS_SCALE,
			"windmill_brake_fire": false,
			"last_wind_dkts": 115,
			"last_torque_nm_bp": 0,
			"estate_valuation_uplift_cp": 0,
			"reclamations_completed": 0,
			"storm_surges_held": 0,
			"storm_breaches": 0,
		}
		slug_to_polder[slug] = pid


# ==============================================================================
# Player Slot Lifecycle, Lookups & Exact Zero-Drift Copper Conservation
# ==============================================================================

func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 4000,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "DykeReeve_%d" % slot_id
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "hearthfolk"

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"start_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"water_board_standing": 20,
		"dykes_built": 0,
		"polders_reclaimed": 0,
		"storm_surges_held": 0,
		"storm_breaches_suffered": 0,
		"brake_fire_incidents": 0,
		"calm_stalls": 0,
		"tulip_bundles_harvested": 0,
		"wheat_bushels_harvested": 0,
		"spade_forfeitures_suffered": 0,
		"spade_forfeitures_enforced": 0,
		"assessments_paid_cp": 0,
		"fines_paid_cp": 0,
		"harvest_gross_cp": 0,
		"vendor_spent_cp": 0,
		"water_board_charter_item_id": 0,
		"polder_freehold_deed_item_id": 0,
		"brass_tide_gauge_item_id": 0,
		"promoted_item_ids": [],
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "name": clean_name}


func has_slot(slot_id: int) -> bool:
	return slots.has(slot_id)


func is_slot_active(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func get_polder(polder_id: int) -> Dictionary:
	if not polders.has(polder_id):
		return {}
	return (polders[polder_id] as Dictionary).duplicate(true)


func get_polder_id_by_slug(slug: String) -> int:
	return int(slug_to_polder.get(slug, 0))


func list_polder_ids() -> Array[int]:
	return _sorted_int_keys(polders)


func list_realm_ids() -> Array[int]:
	return _sorted_int_keys(realms)


func get_realm(realm_id: int) -> Dictionary:
	if not realms.has(realm_id):
		return {}
	return (realms[realm_id] as Dictionary).duplicate(true)


## Links a `ManorEstateSim` lowland estate deed directly to a coastal polder tract so reclamation &
## *Spade-Right* forfeiture synchronize live estate valuation, rent bonus & ownership!
func link_estate_to_polder(polder_id: int, estate_id: int, owner_slot: int = -1) -> Dictionary:
	if not polders.has(polder_id):
		return {"ok": false, "error": "unknown_polder_id"}
	var p: Dictionary = polders[polder_id]
	p["linked_estate_id"] = estate_id
	if owner_slot >= 0 and is_slot_active(owner_slot):
		p["owner_slot"] = owner_slot
	return {"ok": true, "polder_id": polder_id, "linked_estate_id": estate_id, "owner_slot": int(p["owner_slot"])}


## Exact `$i64` zero-drift integer copper conservation check across ALL slots, Water-Board Vault & Sinks!
func verify_accounting_balance() -> Dictionary:
	var sum_start := 0
	var sum_now := 0
	var sum_vendor := 0
	var sum_assess := 0
	var sum_fines := 0
	var sum_gross := 0
	for sl_id: int in _sorted_int_keys(slots):
		var sl: Dictionary = slots[sl_id]
		sum_start += int(sl["start_coin_cp"])
		sum_now += int(sl["coin_cp"])
		sum_vendor += int(sl["vendor_spent_cp"])
		sum_assess += int(sl["assessments_paid_cp"])
		sum_fines += int(sl["fines_paid_cp"])
		sum_gross += int(sl["harvest_gross_cp"])
	var expected_total := initial_water_board_vault_cp + sum_start + harvest_gross_minted_cp + crown_grants_minted_cp
	var actual_total := water_board_vault_cp + vendor_sink_cp + sum_now
	var drift_cp := actual_total - expected_total
	var ok := drift_cp == 0 \
		and sum_vendor == vendor_sink_cp \
		and sum_assess == total_dyke_assessments_cp \
		and sum_fines == total_spade_fines_cp \
		and sum_gross == harvest_gross_minted_cp
	return {
		"ok": ok,
		"drift_cp": drift_cp,
		"expected_total_cp": expected_total,
		"actual_total_cp": actual_total,
		"water_board_vault_cp": water_board_vault_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"slots_coin_cp": sum_now,
		"harvest_gross_minted_cp": harvest_gross_minted_cp,
		"total_dyke_assessments_cp": total_dyke_assessments_cp,
		"total_spade_fines_cp": total_spade_fines_cp,
	}


# ==============================================================================
# CommandBus & Slot-Scoped CommandOps Dispatch
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}

	var sl: Dictionary = slots[slot_id]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	var res: Dictionary
	match op:
		&"polder_build_sea_dyke":
			res = _cmd_build_sea_dyke(
				slot_id,
				int(args["polder_id"]),
				String(args["dyke_grade"]),
				bool(args["install_tidal_sluice"])
			)
		&"polder_run_windpump_chain":
			res = _cmd_run_windpump_chain(
				slot_id,
				int(args["polder_id"]),
				int(args["stages_active"]),
				bool(args["sails_reefed"]),
				String(args["tide_phase"]),
				args
			)
		&"polder_test_storm_surge":
			res = _cmd_test_storm_surge(
				slot_id,
				int(args["polder_id"]),
				int(args["surge_cm"]),
				bool(args["run_live_matter"]),
				args
			)
		&"polder_harvest_reclaimed_tulips":
			res = _cmd_harvest_reclaimed_tulips(
				slot_id,
				int(args["polder_id"]),
				String(args["crop_kind"]),
				int(args["acres"])
			)
		&"polder_enforce_spade_right":
			res = _cmd_enforce_spade_right(
				slot_id,
				int(args["polder_id"]),
				int(args["target_slot"]),
				String(args["action"])
			)
		_:
			return {"ok": false, "error": "unknown_polder_command:%s" % String(op)}

	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"slot_id": slot_id,
		"op": String(op),
		"polder_id": int(args.get("polder_id", 0)),
		"ok": bool(res.get("ok", false)),
		"error": String(res.get("error", "")),
	})
	return res


# ==============================================================================
# Live C++ MatterSim Probes: 380 cm Storm-Surge Breach vs Armored Dyke + Windpump Drain!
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


## Runs a live C++ `MatterSim` Spring-Tide Storm-Surge Dyke Breach vs Armored Sea-Dyke Probe:
##   - Grid `24 x 14 x 10` representing a real coastal hydraulic cross-section:
##       * North Sea Storm-Surge Basin (`x = 1..9`, sea level driven by `surge_cm` up to `y = 10`!)
##       * Coastal Sea-Dyke Barrier (`x = 10..13`):
##           - `"armored_clay_fascine"`: tall sloped impermeable `stone`-revetted clay core (`y = 2..11`) ->
##             holds back the full `380 cm` surge with `0` flooded polder cells!
##           - `"mud_bank"` / `"none"`: low weak earthen `dirt`/`sand` bank (`y = 2..5`) ->
##             overtopped & breached by the `380 cm` surge so real C++ `MatterSim` `water` cells cascade
##             straight down into the sunken low-lying polder farmland bowl (`x = 14..22, y = 2..6`)!
##   - 100% deterministic, zero floats persisted, returns full step-by-step inundation curve!
static func run_storm_surge_matter_probe(dyke_grade: String, surge_cm: int = SPRING_TIDE_SURGE_CM) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var grade := dyke_grade.strip_edges().to_lower()
	var armored := (grade == "armored_clay_fascine")

	var size := Vector3i(24, 14, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 11.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 24)
	msim.call(&"set_focus", Vector3(12.0, 6.0, 5.0), 40.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_dirt := int(mids.get("dirt", 2))
	var id_sand := int(mids.get("sand", 14))
	var id_water := int(mids.get("water", 9))

	# Impermeable bedrock floor & outer tank retaining walls (z = 0..1, z = 8..9, x = 0, x = 23)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(23, 1, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(23, 12, 1), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 8), Vector3i(23, 12, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 2), Vector3i(0, 12, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(23, 2, 2), Vector3i(23, 12, 7), id_stone, true)

	# Sunken Polder Farmland Bowl floor on the leeward side (x = 14..22, y = 1 = sunken -2.5m bed!)
	msim.call(&"paint_box", Vector3i(14, 1, 2), Vector3i(22, 1, 7), id_dirt, true)

	# Coastal Sea-Dyke Embankment at x = 10..13
	var crest_cm := ARMORED_DYKE_CREST_CM if armored else (MUD_DYKE_CREST_CM if grade == "mud_bank" else 0)
	var overtopped := surge_cm > crest_cm

	if armored:
		# Sloped stone-revetted clay-core & wicker-fascine sea-dyke rising cleanly to y = 11 (> surge y = 10!)
		msim.call(&"paint_box", Vector3i(9, 2, 2), Vector3i(14, 4, 7), id_stone, true)
		msim.call(&"paint_box", Vector3i(10, 5, 2), Vector3i(13, 11, 7), id_stone, true)
	elif grade == "mud_bank":
		# Low unreinforced mud-bank dyke (y = 2..5) with weak central sandy crown that scours & breaches under 380 cm surge!
		msim.call(&"paint_box", Vector3i(10, 2, 2), Vector3i(13, 5, 7), id_dirt, true)
		if overtopped:
			# Storm-surge wave scour cuts a breach gap right through the weak mud-bank crest (z = 3..6, y = 3..5)!
			msim.call(&"paint_box", Vector3i(10, 3, 3), Vector3i(13, 5, 6), 0, true)
			msim.call(&"paint_box", Vector3i(11, 2, 3), Vector3i(12, 2, 6), id_sand, false)
	# Else "none": open tidal marsh directly exposed to the sea!

	# Map surge_cm -> North Sea water height in voxel layers (180 cm -> y=5, 380 cm -> y=10!)
	var sea_top_y := clampi(2 + (surge_cm / 46), 3, 10)
	var sea_x1 := 8 if armored else 9
	msim.call(&"paint_box", Vector3i(1, 2, 2), Vector3i(sea_x1, sea_top_y, 7), id_water, false)

	var flooded_curve: Array[int] = []
	var max_flooded_cells := 0
	var max_water_depth_vox := 0
	var furthest_x := 9

	for step_i in range(18):
		if step_i < 10:
			# Continuous North Sea spring-tide storm-surge pressure head on seaward side!
			msim.call(&"paint_box", Vector3i(1, 3, 2), Vector3i(6, sea_top_y, 7), id_water, false)
			if overtopped and step_i < 8:
				# Wave overtopping crest spilling straight over breached dyke crown into sunken polder bowl!
				msim.call(&"paint_box", Vector3i(10, 6, 3), Vector3i(13, mini(sea_top_y, 8), 6), id_water, false)
		msim.call(&"step", 0.05)

		var fld := 0
		var step_max_y := 1
		for x in range(14, 23):
			for y in range(2, 11):
				for z in range(2, 8):
					if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_water:
						fld += 1
						if y > step_max_y:
							step_max_y = y
						if x > furthest_x:
							furthest_x = x
		if fld > max_flooded_cells:
			max_flooded_cells = fld
		if step_max_y - 1 > max_water_depth_vox:
			max_water_depth_vox = step_max_y - 1
		flooded_curve.append(fld)

	var final_flooded := flooded_curve[-1] if not flooded_curve.is_empty() else 0
	var storm_flooded := (final_flooded > 0) or (max_flooded_cells > 0)
	var dyke_held := (not storm_flooded) and (not overtopped)

	return {
		"ok": true,
		"dyke_grade": grade,
		"surge_cm": surge_cm,
		"dyke_crest_cm": crest_cm,
		"overtopped": overtopped,
		"sea_top_y": sea_top_y,
		"final_flooded_polder_cells": final_flooded,
		"max_flooded_polder_cells": max_flooded_cells,
		"max_polder_depth_vox": max_water_depth_vox,
		"furthest_inundation_x": furthest_x,
		"polder_storm_flooded": storm_flooded,
		"dyke_held_storm_surge": dyke_held,
		"flooded_cells_curve": flooded_curve,
	}


## Runs a live C++ `MatterSim` 3-Stage *Molengang* Windmill Scoop-Wheel Drainage Probe:
##   - Starts with a flooded/drowned sunken polder bowl (`x = 1..8, y = 2..5, z = 2..7` brimming with `water` cells).
##   - 3-Stage scoop-wheel cascade (`stages_active == 3` with low-tide flap-sluice open) lifts real C++ `MatterSim`
##     `water` cells step-by-step into the high stone `boezem` ring-canal (`x = 11..16, y = 6`) and out the low-tide
##     sluice outfall (`x = 18..21`) until the sunken polder bowl reaches `0` standing water cells (`polder_drained_dry = true`)!
static func run_windpump_drain_matter_probe(stages_active: int = 3, low_tide_open: bool = true) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(22, 12, 10)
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
	msim.call(&"set_target", vol, 22)
	msim.call(&"set_focus", Vector3(11.0, 5.0, 5.0), 36.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_dirt := int(mids.get("dirt", 2))
	var id_water := int(mids.get("water", 9))

	# Stone containment tank & elevated boezem ring-canal sill (x = 10..17, y = 2..5)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(21, 1, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(21, 10, 1), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 8), Vector3i(21, 10, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 2), Vector3i(0, 10, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(21, 2, 2), Vector3i(21, 10, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 1, 2), Vector3i(9, 1, 7), id_dirt, true)
	# Elevated stone boezem ring-canal inner retaining dyke (x = 10, y = 2..8) prevents pumped water from spilling back!
	msim.call(&"paint_box", Vector3i(10, 2, 2), Vector3i(10, 8, 7), id_stone, true)
	# Elevated stone boezem ring-canal bench (x = 11..16, y = 2..5) + tidal flap-sluice wall at x = 17
	msim.call(&"paint_box", Vector3i(11, 2, 2), Vector3i(16, 5, 7), id_stone, true)
	if not low_tide_open:
		msim.call(&"paint_box", Vector3i(17, 2, 2), Vector3i(17, 9, 7), id_stone, true)
	else:
		msim.call(&"paint_box", Vector3i(17, 2, 2), Vector3i(17, 5, 7), id_stone, true)

	# Initial drowned sunken polder water (x = 1..8, y = 2..4, z = 2..7 -> 144 water cells!)
	msim.call(&"paint_box", Vector3i(1, 2, 2), Vector3i(8, 4, 7), id_water, false)

	var bowl_curve: Array[int] = []
	var boezem_outfall_cells := 0
	var initial_bowl := 0
	for x in range(1, 10):
		for y in range(2, 8):
			for z in range(2, 8):
				if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_water:
					initial_bowl += 1
	bowl_curve.append(initial_bowl)

	var lift_per_step := 24 if (stages_active >= 3 and low_tide_open) else (6 if stages_active == 2 else (2 if stages_active == 1 else 0))

	for step_i in range(12):
		# Scoop-wheel cascade extracts water cells from sunken polder bowl & discharges into elevated boezem canal (y = 6..7)!
		var lifted_now := 0
		if lift_per_step > 0:
			for y in range(6, 1, -1):
				for x in range(9, 0, -1):
					for z in range(2, 8):
						if lifted_now >= lift_per_step:
							break
						if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_water:
							msim.call(&"set_cell", Vector3i(x, y, z), 0, false)
							lifted_now += 1
					if lifted_now >= lift_per_step:
						break
				if lifted_now >= lift_per_step:
					break
			if lifted_now > 0:
				var deposit_x := 11 + (step_i % 3)
				msim.call(&"paint_box", Vector3i(deposit_x, 6, 3), Vector3i(deposit_x + 2, 7, 6), id_water, false)
		msim.call(&"step", 0.05)

		var rem_bowl := 0
		for x in range(1, 10):
			for y in range(2, 8):
				for z in range(2, 8):
					if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_water:
						rem_bowl += 1
		var out_cnt := 0
		for x in range(11, 21):
			for y in range(2, 9):
				for z in range(2, 8):
					if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_water:
						out_cnt += 1
		if out_cnt > boezem_outfall_cells:
			boezem_outfall_cells = out_cnt
		bowl_curve.append(rem_bowl)

	var final_bowl := bowl_curve[-1] if not bowl_curve.is_empty() else initial_bowl
	return {
		"ok": true,
		"stages_active": stages_active,
		"low_tide_open": low_tide_open,
		"initial_bowl_water_cells": initial_bowl,
		"final_bowl_water_cells": final_bowl,
		"cells_drained": initial_bowl - final_bowl,
		"boezem_outfall_cells": boezem_outfall_cells,
		"polder_drained_dry": final_bowl == 0 and initial_bowl > 0,
		"bowl_water_curve": bowl_curve,
	}


# ==============================================================================
# Live WeatherClimateSim & HydropowerMillsSim Wind Telemetry Helper
# ==============================================================================

func get_polder_weather(args: Dictionary = {}) -> Dictionary:
	var w_state := "clear"
	var season := "Spring"
	var ambient_dc := 135
	var wind_dkts := 120
	var precip_bps := 1200
	var used_live := false

	if weather_sim != null:
		used_live = true
		var snap := weather_sim.get_snapshot()
		w_state = String(snap.get("weather_state", "clear"))
		season = String(snap.get("season", "Spring"))
		ambient_dc = int(snap.get("ambient_temp_dc", 135))
		wind_dkts = int(snap.get("wind_speed_dkts", 120))
		precip_bps = int(snap.get("precipitation_bps", 1200))

	if args.has("wind_dkts_override"):
		wind_dkts = int(args["wind_dkts_override"])
	if args.has("weather_override") and String(args["weather_override"]) != "":
		w_state = String(args["weather_override"]).strip_edges().to_lower()
	if args.has("season_override") and String(args["season_override"]) != "":
		season = String(args["season_override"]).strip_edges()

	var is_calm := (wind_dkts < MIN_WIND_DKTS) or (w_state == "fog" and wind_dkts < 50)
	var is_gale := (wind_dkts >= GALE_DANGER_WIND_DKTS) or (w_state == "storm") or (w_state == "blizzard")

	return {
		"used_live_weather": used_live,
		"weather_state": w_state,
		"season": season,
		"ambient_temp_dc": ambient_dc,
		"wind_speed_dkts": wind_dkts,
		"precipitation_bps": precip_bps,
		"is_calm": is_calm,
		"is_gale": is_gale,
	}


## Evaluates live windshaft torque & scoop-wheel lift discharge coupled directly with `HydropowerMillsSim`!
@warning_ignore("integer_division")
func _compute_windpump_coupling(wind_dkts: int, sails_reefed: bool, stages_active: int) -> Dictionary:
	var sail_bp := 5800 if sails_reefed else BPS_SCALE
	var torque_nm_bp := (wind_dkts * wind_dkts * sail_bp * 6200) / 4000000
	var mills_coupled := false
	var coupled_windmills := 0

	if mills_sim != null:
		for fid: int in mills_sim.list_facility_ids():
			var fac := mills_sim.get_facility(fid)
			if String(fac.get("drive_mode", "")) == "wind_sails":
				mills_coupled = true
				coupled_windmills += 1
				var mtel := mills_sim.compute_facility_telemetry(fid, weather_sim)
				if bool(mtel.get("ok", false)) and int(mtel.get("torque_nm_bp", 0)) > 0:
					torque_nm_bp = maxi(torque_nm_bp, int(mtel["torque_nm_bp"]))

	# Reference canonical HydropowerMillsSim wind torque curve so aerodynamics match repo physics 1:1!
	var curve := HydropowerMillsSim.sample_wind_torque_curve(sails_reefed)
	var discharge_ls := clampi((torque_nm_bp * stages_active * 4) / 100, 0, 1450)
	var stage_lift_cm := STAGE1_LIFT_CM if stages_active == 1 else (STAGE1_LIFT_CM + STAGE2_LIFT_CM if stages_active == 2 else (STAGE1_LIFT_CM + STAGE2_LIFT_CM + STAGE3_LIFT_CM))

	return {
		"wind_speed_dkts": wind_dkts,
		"sails_reefed": sails_reefed,
		"torque_nm_bp": torque_nm_bp,
		"torque_nm": torque_nm_bp / 100,
		"discharge_ls": discharge_ls,
		"total_lift_head_cm": stage_lift_cm,
		"mills_coupled": mills_coupled,
		"coupled_windmills": coupled_windmills,
		"reference_curve_pts": curve.size(),
	}


# ==============================================================================
# Command 1: `polder_build_sea_dyke` (Mud-Bank vs Armored Clay-Fascine + Tidal Sluice!)
# ==============================================================================

func _cmd_build_sea_dyke(
	slot_id: int,
	polder_id: int,
	dyke_grade: String,
	install_tidal_sluice: bool
) -> Dictionary:
	if not polders.has(polder_id):
		return {"ok": false, "error": "unknown_polder_id"}
	var grade := dyke_grade.strip_edges().to_lower()
	if not DYKE_GRADES.has(grade) or grade == "none":
		return {"ok": false, "error": "invalid_dyke_grade:%s" % grade}

	var p: Dictionary = polders[polder_id]
	var sl: Dictionary = slots[slot_id]
	var gspec: Dictionary = DYKE_GRADES[grade]

	var cost_cp := int(gspec["cost_cp"])
	if install_tidal_sluice and not bool(p["tidal_sluice_installed"]):
		cost_cp += TIDAL_SLUICE_COST_CP
	if int(sl["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp, "available_cp": int(sl["coin_cp"])}

	current_tick += 180
	_sync_day()

	var dseq := next_dyke_op_seq
	next_dyke_op_seq += 1
	var dyke_op_id := _alloc_id64(DYKE_OP_ID_TAG, polder_id ^ (slot_id * 613 + dseq), RealmRng.STREAM_CNT_BUILDING_PLAN, dseq)

	sl["coin_cp"] = int(sl["coin_cp"]) - cost_cp
	sl["vendor_spent_cp"] = int(sl["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(slot_id, -cost_cp)

	p["owner_slot"] = slot_id
	p["dyke_grade"] = grade
	p["dyke_crest_cm"] = int(gspec["crest_cm"])
	if install_tidal_sluice:
		p["tidal_sluice_installed"] = true
	p["dyke_rod_maintained"] = bool(gspec["armored"])
	if bool(gspec["armored"]):
		p["dyke_duty_shirked"] = false
		p["spade_planted"] = false
		sl["water_board_standing"] = clampi(int(sl["water_board_standing"]) + 15, -100, 100)
	sl["dykes_built"] = int(sl["dykes_built"]) + 1

	var rec := {
		"dyke_op_id": dyke_op_id,
		"slot_id": slot_id,
		"polder_id": polder_id,
		"dyke_grade": grade,
		"dyke_crest_cm": int(p["dyke_crest_cm"]),
		"tidal_sluice_installed": bool(p["tidal_sluice_installed"]),
		"dyke_rod_maintained": bool(p["dyke_rod_maintained"]),
		"cost_cp": cost_cp,
		"tick": current_tick,
	}
	dyke_log.append(rec)

	var n_msg := "Raised %s (crest %d cm%s) around %s for %d cp." % [
		String(gspec["label"]),
		int(p["dyke_crest_cm"]),
		" + Oak Tidal Flap-Sluice" if bool(p["tidal_sluice_installed"]) else "",
		String(p["title"]),
		cost_cp,
	]
	_emit_notice_deed(slot_id, "deed.Build", int(p["settlement_id"]), n_msg)

	return {
		"ok": true,
		"dyke_op_id": dyke_op_id,
		"polder_id": polder_id,
		"dyke_grade": grade,
		"dyke_crest_cm": int(p["dyke_crest_cm"]),
		"armored": bool(gspec["armored"]),
		"tidal_sluice_installed": bool(p["tidal_sluice_installed"]),
		"dyke_rod_maintained": bool(p["dyke_rod_maintained"]),
		"cost_cp": cost_cp,
		"polder": p.duplicate(true),
	}


# ==============================================================================
# Command 2: `polder_run_windpump_chain` (3-Stage *Molengang* + HydropowerMillsSim + ManorEstateSim!)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_run_windpump_chain(
	slot_id: int,
	polder_id: int,
	stages_active: int,
	sails_reefed: bool,
	tide_phase: String,
	args: Dictionary
) -> Dictionary:
	if not polders.has(polder_id):
		return {"ok": false, "error": "unknown_polder_id"}
	if stages_active < 1 or stages_active > 3:
		return {"ok": false, "error": "invalid_stages_active"}
	var tide := tide_phase.strip_edges().to_lower()
	if not (tide in ["low_tide", "high_tide"]):
		return {"ok": false, "error": "invalid_tide_phase:%s" % tide}

	var p: Dictionary = polders[polder_id]
	var sl: Dictionary = slots[slot_id]
	var weather := get_polder_weather(args)
	var wind_dkts := int(weather["wind_speed_dkts"])

	current_tick += 180
	_sync_day()

	var pseq := next_pump_op_seq
	next_pump_op_seq += 1
	var pump_op_id := _alloc_id64(PUMP_OP_ID_TAG, polder_id ^ (slot_id * 709 + pseq), RealmRng.STREAM_ECO_PRODUCTION, pseq)

	p["last_wind_dkts"] = wind_dkts
	if int(p["owner_slot"]) < 0:
		p["owner_slot"] = slot_id

	# Optional repair flag if mill was damaged by earlier brake fire
	var repair_fee_cp := 0
	if bool(p["windmill_brake_fire"]) and bool(args.get("repair_brake_first", false)):
		repair_fee_cp = MILL_REPAIR_FEE_CP
		if int(sl["coin_cp"]) < repair_fee_cp:
			return {"ok": false, "error": "insufficient_coin_for_mill_repair", "required_cp": repair_fee_cp}
		sl["coin_cp"] = int(sl["coin_cp"]) - repair_fee_cp
		sl["vendor_spent_cp"] = int(sl["vendor_spent_cp"]) + repair_fee_cp
		vendor_sink_cp += repair_fee_cp
		_sync_ledger_coin_delta(slot_id, -repair_fee_cp)
		p["windmill_brake_fire"] = false
		p["windmill_integrity_bp"] = BPS_SCALE
		_emit_notice_deed(slot_id, "deed.Repair", int(p["settlement_id"]),
			"Millwrights replaced the scorched oak brake-wheel on %s drainage windmill." % String(p["title"]))

	if bool(p["windmill_brake_fire"]):
		return {"ok": false, "error": "windmill_brake_fire_damaged", "windmill_integrity_bp": int(p["windmill_integrity_bp"])}

	# NEGATIVE CONTROL 1: Calm wind stagnation (< 4.5 knots) stalls wooden scoop-wheels completely!
	if bool(weather["is_calm"]):
		sl["calm_stalls"] = int(sl["calm_stalls"]) + 1
		var calm_rec := {
			"pump_op_id": pump_op_id,
			"slot_id": slot_id,
			"polder_id": polder_id,
			"wind_speed_dkts": wind_dkts,
			"sails_reefed": sails_reefed,
			"stages_active": stages_active,
			"status": "calm_wind_stagnation",
			"water_pumped_cm": 0,
			"tick": current_tick,
		}
		windpump_log.append(calm_rec)
		return {
			"ok": false,
			"error": "calm_wind_stagnation",
			"windpump_stalled_calm": true,
			"wind_speed_dkts": wind_dkts,
			"water_pumped_cm": 0,
			"marsh_water_depth_cm": int(p["marsh_water_depth_cm"]),
			"polder_reclaimed_dry": bool(p["polder_reclaimed_dry"]),
		}

	# NEGATIVE CONTROL 2: Storm Gale (>= 24.0 kt or storm) with UNREEFED sails -> Live MatterSim `windmill_brake_fire`!
	var run_matter := bool(args.get("run_live_matter", true))
	var brake_probe := {}
	if bool(weather["is_gale"]) or wind_dkts >= GALE_DANGER_WIND_DKTS:
		if run_matter:
			brake_probe = HydropowerMillsSim.run_windmill_brake_fire_matter_probe(wind_dkts, sails_reefed)
		if not sails_reefed:
			p["windmill_brake_fire"] = true
			p["windmill_integrity_bp"] = maxi(2000, int(p["windmill_integrity_bp"]) - 5500)
			sl["brake_fire_incidents"] = int(sl["brake_fire_incidents"]) + 1
			var peak_dc := int(brake_probe.get("peak_temp_dc", 7600))
			var fire_cells := int(brake_probe.get("fire_cells", 9))
			var f_msg := "WINDMILL BRAKE FIRE (%d.%d°C) on %s! Unreefed smock-mill sails in %d.%d kt gale overheated the oak brake-wheel!" % [
				peak_dc / 10, absi(peak_dc % 10), String(p["title"]), wind_dkts / 10, wind_dkts % 10
			]
			_emit_notice_event(slot_id, "event.FireStarted", int(p["settlement_id"]), f_msg, true)
			_emit_notice_deed(slot_id, "deed.BuildingDamaged", int(p["settlement_id"]), f_msg)
			windpump_log.append({
				"pump_op_id": pump_op_id,
				"slot_id": slot_id,
				"polder_id": polder_id,
				"wind_speed_dkts": wind_dkts,
				"sails_reefed": false,
				"stages_active": stages_active,
				"status": "windmill_brake_fire",
				"peak_temp_dc": peak_dc,
				"fire_cells": fire_cells,
				"tick": current_tick,
			})
			return {
				"ok": false,
				"error": "windmill_brake_fire",
				"windmill_brake_fire": true,
				"wind_speed_dkts": wind_dkts,
				"sails_reefed": false,
				"peak_temp_dc": peak_dc,
				"fire_cells": fire_cells,
				"windmill_integrity_bp": int(p["windmill_integrity_bp"]),
				"matter_probe": brake_probe,
			}

	# Check tide & dyke enclosure: draining a sunken polder needs a sea-dyke + low-tide flap-sluice discharge!
	if String(p["dyke_grade"]) == "none":
		return {"ok": false, "error": "no_sea_dyke_enclosure"}
	if tide == "high_tide":
		return {
			"ok": false,
			"error": "tidal_flap_sluice_locked_high_tide",
			"tide_phase": tide,
			"boezem_level_cm": int(p["boezem_level_cm"]),
			"water_pumped_cm": 0,
		}
	if not bool(p["tidal_sluice_installed"]):
		return {"ok": false, "error": "tidal_flap_sluice_not_installed"}

	# Deduct shift upkeep fee (`0 cp` conservation drift!)
	if int(sl["coin_cp"]) < WINDPUMP_SHIFT_FEE_CP:
		return {"ok": false, "error": "insufficient_coin", "required_cp": WINDPUMP_SHIFT_FEE_CP}
	sl["coin_cp"] = int(sl["coin_cp"]) - WINDPUMP_SHIFT_FEE_CP
	sl["vendor_spent_cp"] = int(sl["vendor_spent_cp"]) + WINDPUMP_SHIFT_FEE_CP
	vendor_sink_cp += WINDPUMP_SHIFT_FEE_CP
	_sync_ledger_coin_delta(slot_id, -WINDPUMP_SHIFT_FEE_CP)

	# Compute live `HydropowerMillsSim` coupled windshaft torque & scoop-wheel lift!
	var wind_cpl := _compute_windpump_coupling(wind_dkts, sails_reefed, stages_active)
	p["last_torque_nm_bp"] = int(wind_cpl["torque_nm_bp"])

	var drain_probe := {}
	if run_matter:
		drain_probe = run_windpump_drain_matter_probe(stages_active, tide == "low_tide")

	var depth_before := int(p["marsh_water_depth_cm"])
	var lift_head_cm := int(wind_cpl["total_lift_head_cm"])
	var pump_drop_cm := 0
	if stages_active >= 3:
		pump_drop_cm = depth_before  # Full 3-stage *Molengang* lifts full 340 cm head -> drains -2.5m marsh dry!
	elif stages_active == 2:
		pump_drop_cm = mini(depth_before, 130)
	else:
		pump_drop_cm = mini(depth_before, 60)

	var depth_after := maxi(0, depth_before - pump_drop_cm)
	p["marsh_water_depth_cm"] = depth_after

	var was_dry := bool(p["polder_reclaimed_dry"])
	var was_flooded := bool(p["polder_storm_flooded"])
	var became_dry := (depth_after == 0)

	var estate_coupled := false
	var estate_valuation_before_cp := 0
	var estate_valuation_after_cp := 0
	var estate_rent_bonus_bp := 0
	var freehold_deed_item_id := int(sl["polder_freehold_deed_item_id"])

	if became_dry:
		p["polder_reclaimed_dry"] = true
		p["polder_storm_flooded"] = false
		p["soil_salinity_bp"] = RECLAIMED_LOAM_SALINITY_BP
		p["crop_integrity_bp"] = BPS_SCALE
		p["yield_uplift_bp"] = RECLAIMED_YIELD_UPLIFT_BP
		if not was_dry or was_flooded:
			p["reclamations_completed"] = int(p["reclamations_completed"]) + 1
			sl["polders_reclaimed"] = int(sl["polders_reclaimed"]) + 1
			sl["water_board_standing"] = clampi(int(sl["water_board_standing"]) + 18, -100, 100)

		# Live `ManorEstateSim` Coupling: boost lowland estate valuation & +320% polder rent bonus!
		var est_res := _apply_estate_reclamation_uplift(p)
		estate_coupled = bool(est_res["estate_coupled"])
		estate_valuation_before_cp = int(est_res["valuation_before_cp"])
		estate_valuation_after_cp = int(est_res["valuation_after_cp"])
		estate_rent_bonus_bp = int(est_res["rent_bonus_bp"])

		# Live `SaltworksFisherySim` boundary sync: fresh rainwater & windpumping flush salt out of polder loam!
		_sync_saltworks_boundary(p, RECLAIMED_LOAM_SALINITY_BP)

		# Mint promoted `$i64` ItemLedger **Reclaimed Polder Freehold Deed**!
		if freehold_deed_item_id == 0:
			freehold_deed_item_id = _mint_polder_artifact_item(
				slot_id,
				"reclaimed_polder_freehold_deed",
				"Reclaimed Polder Freehold Deed",
				String(p["settlement_name"]),
				520,
				"Wax-sealed freehold land patent granting reclaimed -2.5m polder farmland (+320%% rent yield) at %s." % String(p["title"])
			)
			sl["polder_freehold_deed_item_id"] = freehold_deed_item_id
			if freehold_deed_item_id > 0 and not (freehold_deed_item_id in (sl["promoted_item_ids"] as Array)):
				(sl["promoted_item_ids"] as Array).append(freehold_deed_item_id)

		_emit_notice_event(slot_id, "event.Rebuilt", int(p["settlement_id"]),
			"3-Stage Windmill Cascade (*Molengang*) drained %s dry (-2.5m -> 0 cm)! Reclaimed polder farmland yields +320%% agricultural rent!" % String(p["title"]), true)

	var wrec := {
		"pump_op_id": pump_op_id,
		"slot_id": slot_id,
		"polder_id": polder_id,
		"stages_active": stages_active,
		"sails_reefed": sails_reefed,
		"tide_phase": tide,
		"wind_speed_dkts": wind_dkts,
		"torque_nm_bp": int(wind_cpl["torque_nm_bp"]),
		"discharge_ls": int(wind_cpl["discharge_ls"]),
		"depth_before_cm": depth_before,
		"depth_after_cm": depth_after,
		"water_pumped_cm": pump_drop_cm,
		"polder_reclaimed_dry": bool(p["polder_reclaimed_dry"]),
		"polder_storm_flooded": bool(p["polder_storm_flooded"]),
		"yield_uplift_bp": int(p["yield_uplift_bp"]),
		"fee_cp": WINDPUMP_SHIFT_FEE_CP + repair_fee_cp,
		"tick": current_tick,
	}
	windpump_log.append(wrec)

	return {
		"ok": true,
		"pump_op_id": pump_op_id,
		"polder_id": polder_id,
		"stages_active": stages_active,
		"sails_reefed": sails_reefed,
		"tide_phase": tide,
		"wind_speed_dkts": wind_dkts,
		"wind_coupling": wind_cpl,
		"depth_before_cm": depth_before,
		"depth_after_cm": depth_after,
		"water_pumped_cm": pump_drop_cm,
		"lift_head_cm": lift_head_cm,
		"polder_reclaimed_dry": bool(p["polder_reclaimed_dry"]),
		"polder_storm_flooded": bool(p["polder_storm_flooded"]),
		"soil_salinity_bp": int(p["soil_salinity_bp"]),
		"yield_uplift_bp": int(p["yield_uplift_bp"]),
		"estate_coupled": estate_coupled,
		"estate_valuation_before_cp": estate_valuation_before_cp,
		"estate_valuation_after_cp": estate_valuation_after_cp,
		"estate_rent_bonus_bp": estate_rent_bonus_bp,
		"freehold_deed_item_id": freehold_deed_item_id,
		"fee_cp": WINDPUMP_SHIFT_FEE_CP + repair_fee_cp,
		"brake_probe": brake_probe,
		"drain_probe": drain_probe,
		"polder": p.duplicate(true),
	}


# ==============================================================================
# Command 3: `polder_test_storm_surge` (Live C++ MatterSim 380 cm Spring-Tide Surge!)
# ==============================================================================

func _cmd_test_storm_surge(
	slot_id: int,
	polder_id: int,
	surge_cm: int,
	run_live_matter: bool,
	args: Dictionary
) -> Dictionary:
	if not polders.has(polder_id):
		return {"ok": false, "error": "unknown_polder_id"}
	if surge_cm < 60 or surge_cm > 600:
		return {"ok": false, "error": "surge_cm_out_of_range"}

	var p: Dictionary = polders[polder_id]
	var sl: Dictionary = slots[slot_id]
	var grade := String(p["dyke_grade"])
	var crest_cm := int(p["dyke_crest_cm"])
	var weather := get_polder_weather(args)

	current_tick += 120
	_sync_day()

	var sseq := next_surge_op_seq
	next_surge_op_seq += 1
	var surge_op_id := _alloc_id64(SURGE_OP_ID_TAG, polder_id ^ (slot_id * 761 + sseq), RealmRng.STREAM_TRV_WEATHER, sseq)

	var probe := {}
	if run_live_matter:
		probe = run_storm_surge_matter_probe(grade, surge_cm)
		if not bool(probe.get("ok", false)):
			return probe
	else:
		var ov := surge_cm > crest_cm
		probe = {
			"ok": true,
			"dyke_grade": grade,
			"surge_cm": surge_cm,
			"dyke_crest_cm": crest_cm,
			"overtopped": ov,
			"final_flooded_polder_cells": 96 if ov else 0,
			"max_flooded_polder_cells": 96 if ov else 0,
			"polder_storm_flooded": ov,
			"dyke_held_storm_surge": not ov,
			"flooded_cells_curve": [0, 96] if ov else [0, 0],
		}

	var flooded := bool(probe["polder_storm_flooded"])
	var held := bool(probe["dyke_held_storm_surge"])
	var flooded_cells := int(probe["max_flooded_polder_cells"])
	p["last_surge_cm"] = surge_cm
	p["last_flooded_cells"] = flooded_cells

	var salt_sync := {}
	var gauge_item_id := int(sl["brass_tide_gauge_item_id"])

	if flooded:
		p["polder_storm_flooded"] = true
		p["polder_reclaimed_dry"] = false
		p["dyke_held_storm_surge"] = false
		p["marsh_water_depth_cm"] = mini(INITIAL_MARSH_WATER_CM, maxi(180, surge_cm - 140))
		p["crop_integrity_bp"] = 0
		p["soil_salinity_bp"] = SEAWATER_SALINITY_BP
		p["yield_uplift_bp"] = 0
		p["storm_breaches"] = int(p["storm_breaches"]) + 1
		sl["storm_breaches_suffered"] = int(sl["storm_breaches_suffered"]) + 1

		# Live `SaltworksFisherySim` salinity boundary coupling!
		salt_sync = _sync_saltworks_boundary(p, SEAWATER_SALINITY_BP)
		var f_msg := "FLOOD-WATCH ALARM! %d cm Spring-Tide Storm Surge ruptured %s (%s crest %d cm)! %d water cells flooded the polder — crops ruined & soil salinized to 3.50%%!" % [
			surge_cm, String(p["title"]), grade, crest_cm, flooded_cells
		]
		_emit_notice_event(slot_id, "event.Flood", int(p["settlement_id"]), f_msg, true)
		_emit_notice_deed(slot_id, "deed.BuildingDamaged", int(p["settlement_id"]), f_msg)
	else:
		p["dyke_held_storm_surge"] = true
		p["polder_storm_flooded"] = false
		p["crop_integrity_bp"] = BPS_SCALE
		p["storm_surges_held"] = int(p["storm_surges_held"]) + 1
		sl["storm_surges_held"] = int(sl["storm_surges_held"]) + 1
		sl["water_board_standing"] = clampi(int(sl["water_board_standing"]) + 16, -100, 100)

		salt_sync = _sync_saltworks_boundary(p, int(p["soil_salinity_bp"]))

		# Mint promoted `$i64` ItemLedger **Brass Tide-Gauge Standard** when armored dyke withstands >= 380 cm surge!
		if surge_cm >= SPRING_TIDE_SURGE_CM and grade == "armored_clay_fascine" and gauge_item_id == 0:
			gauge_item_id = _mint_polder_artifact_item(
				slot_id,
				"brass_tide_gauge_standard",
				"Brass Tide-Gauge Standard",
				String(p["settlement_name"]),
				480,
				"Engraved Water-Board brass tide-gauge benchmark awarded after %s armored sea-dyke held back a %d cm storm surge." % [String(p["title"]), surge_cm]
			)
			sl["brass_tide_gauge_item_id"] = gauge_item_id
			if gauge_item_id > 0 and not (gauge_item_id in (sl["promoted_item_ids"] as Array)):
				(sl["promoted_item_ids"] as Array).append(gauge_item_id)

		_emit_notice_event(slot_id, "event.Flood", int(p["settlement_id"]),
			"ARMORED SEA-DYKE HELD! %s (crest %d cm) turned back the %d cm Spring-Tide Storm Surge with 0 flooded cells — crops 100%% intact!" % [
				String(p["title"]), crest_cm, surge_cm
			], true)

	var srec := {
		"surge_op_id": surge_op_id,
		"slot_id": slot_id,
		"polder_id": polder_id,
		"dyke_grade": grade,
		"dyke_crest_cm": crest_cm,
		"surge_cm": surge_cm,
		"weather_state": String(weather["weather_state"]),
		"flooded_polder_cells": flooded_cells,
		"polder_storm_flooded": flooded,
		"dyke_held_storm_surge": held,
		"crop_integrity_bp": int(p["crop_integrity_bp"]),
		"soil_salinity_bp": int(p["soil_salinity_bp"]),
		"gauge_item_id": gauge_item_id,
		"tick": current_tick,
	}
	surge_log.append(srec)

	return {
		"ok": true,
		"surge_op_id": surge_op_id,
		"polder_id": polder_id,
		"dyke_grade": grade,
		"dyke_crest_cm": crest_cm,
		"surge_cm": surge_cm,
		"flooded_polder_cells": flooded_cells,
		"polder_storm_flooded": flooded,
		"dyke_held_storm_surge": held,
		"crop_integrity_bp": int(p["crop_integrity_bp"]),
		"soil_salinity_bp": int(p["soil_salinity_bp"]),
		"saltworks_coupled": bool(salt_sync.get("saltworks_coupled", false)),
		"saltworks_site_salinity_bp": int(salt_sync.get("site_salinity_bp", 0)),
		"brass_tide_gauge_item_id": gauge_item_id,
		"matter_probe": probe,
		"polder": p.duplicate(true),
	}


# ==============================================================================
# Command 4: `polder_harvest_reclaimed_tulips` (+320% Reclaimed Polder Yield!)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_harvest_reclaimed_tulips(
	slot_id: int,
	polder_id: int,
	crop_kind: String,
	acres: int
) -> Dictionary:
	if not polders.has(polder_id):
		return {"ok": false, "error": "unknown_polder_id"}
	var ckind := crop_kind.strip_edges().to_lower()
	if not CROP_SPECS.has(ckind):
		return {"ok": false, "error": "unknown_crop_kind:%s" % ckind}
	var p: Dictionary = polders[polder_id]
	if acres <= 0 or acres > int(p["acres"]):
		return {"ok": false, "error": "acres_out_of_range", "max_acres": int(p["acres"])}

	var cspec: Dictionary = CROP_SPECS[ckind]
	if bool(p["polder_storm_flooded"]) or int(p["soil_salinity_bp"]) >= 250:
		return {
			"ok": false,
			"error": "polder_flooded_saline",
			"polder_storm_flooded": bool(p["polder_storm_flooded"]),
			"soil_salinity_bp": int(p["soil_salinity_bp"]),
		}
	if bool(cspec["requires_dry_polder"]) and not bool(p["polder_reclaimed_dry"]):
		return {
			"ok": false,
			"error": "polder_not_reclaimed_dry",
			"marsh_water_depth_cm": int(p["marsh_water_depth_cm"]),
			"polder_reclaimed_dry": false,
		}

	var sl: Dictionary = slots[slot_id]
	current_tick += 240
	_sync_day()

	var hseq := next_harvest_seq
	next_harvest_seq += 1
	var harvest_id := _alloc_id64(HARVEST_ID_TAG, polder_id ^ (slot_id * 823 + hseq), RealmRng.STREAM_ECO_PRODUCTION, hseq)

	var base_gross_cp := acres * int(cspec["base_rent_cp_per_acre"])
	var gross_cp := acres * int(cspec["reclaimed_cp_per_acre"]) if bool(p["polder_reclaimed_dry"]) else base_gross_cp
	var uplift_bp := RECLAIMED_YIELD_UPLIFT_BP if (bool(p["polder_reclaimed_dry"]) and bool(cspec["requires_dry_polder"])) else 0
	var assessment_cp := (gross_cp * WATER_BOARD_ASSESSMENT_BP) / BPS_SCALE
	var net_owner_cp := gross_cp - assessment_cp

	# Exact copper conservation: gross minted -> net_owner_cp to slot + assessment_cp to Water-Board Vault!
	harvest_gross_minted_cp += gross_cp
	sl["harvest_gross_cp"] = int(sl["harvest_gross_cp"]) + gross_cp
	sl["coin_cp"] = int(sl["coin_cp"]) + net_owner_cp
	sl["assessments_paid_cp"] = int(sl["assessments_paid_cp"]) + assessment_cp
	water_board_vault_cp += assessment_cp
	total_dyke_assessments_cp += assessment_cp
	_sync_ledger_coin_delta(slot_id, net_owner_cp)

	var units := acres * (6 if ckind == "royal_tulips" else 8)
	if ckind == "royal_tulips":
		sl["tulip_bundles_harvested"] = int(sl["tulip_bundles_harvested"]) + units
	elif ckind == "polder_wheat":
		sl["wheat_bushels_harvested"] = int(sl["wheat_bushels_harvested"]) + units

	var hrec := {
		"harvest_id": harvest_id,
		"slot_id": slot_id,
		"polder_id": polder_id,
		"crop_kind": ckind,
		"acres": acres,
		"units": units,
		"base_marsh_rent_cp": base_gross_cp,
		"gross_cp": gross_cp,
		"yield_uplift_bp": uplift_bp,
		"water_board_assessment_cp": assessment_cp,
		"net_owner_cp": net_owner_cp,
		"tick": current_tick,
	}
	harvest_log.append(hrec)

	_emit_notice_event(slot_id, "event.Harvest", int(p["settlement_id"]),
		"Harvested %d %s on %s: %d cp gross (+%d%% reclaimed polder yield; %d cp Water-Board dyke tax)." % [
			units, String(cspec["label"]), String(p["title"]), gross_cp, uplift_bp / 100, assessment_cp
		], true)

	return {
		"ok": true,
		"harvest_id": harvest_id,
		"polder_id": polder_id,
		"crop_kind": ckind,
		"acres": acres,
		"units": units,
		"base_marsh_rent_cp": base_gross_cp,
		"gross_cp": gross_cp,
		"yield_uplift_bp": uplift_bp,
		"water_board_assessment_cp": assessment_cp,
		"net_owner_cp": net_owner_cp,
	}


# ==============================================================================
# Command 5: `polder_enforce_spade_right` (Ancient *Spaderecht* Flood Law & Charter!)
# ==============================================================================

func _cmd_enforce_spade_right(
	slot_id: int,
	polder_id: int,
	target_slot: int,
	action: String
) -> Dictionary:
	if not polders.has(polder_id):
		return {"ok": false, "error": "unknown_polder_id"}
	if not is_slot_active(target_slot):
		return {"ok": false, "error": "inactive_target_slot"}

	var act := action.strip_edges().to_lower()
	var p: Dictionary = polders[polder_id]
	var actor_sl: Dictionary = slots[slot_id]
	var tgt_sl: Dictionary = slots[target_slot]

	current_tick += 120
	_sync_day()

	var sseq := next_spade_seq
	next_spade_seq += 1
	var spade_id := _alloc_id64(SPADE_ID_TAG, polder_id ^ (target_slot * 929 + sseq), RealmRng.STREAM_POL_VERDICT, sseq)

	# Action A: Dutiful Water-Board master charters their maintained sea-dyke -> promoted $i64 Dyke-Reeve Charter!
	if act == "charter_water_board":
		if String(p["dyke_grade"]) != "armored_clay_fascine" or not bool(p["dyke_rod_maintained"]):
			return {"ok": false, "error": "armored_dyke_required_for_charter"}
		if int(actor_sl["coin_cp"]) < WATER_BOARD_CHARTER_FEE_CP:
			return {"ok": false, "error": "insufficient_coin", "required_cp": WATER_BOARD_CHARTER_FEE_CP}

		actor_sl["coin_cp"] = int(actor_sl["coin_cp"]) - WATER_BOARD_CHARTER_FEE_CP
		actor_sl["assessments_paid_cp"] = int(actor_sl["assessments_paid_cp"]) + WATER_BOARD_CHARTER_FEE_CP
		water_board_vault_cp += WATER_BOARD_CHARTER_FEE_CP
		total_dyke_assessments_cp += WATER_BOARD_CHARTER_FEE_CP
		_sync_ledger_coin_delta(slot_id, -WATER_BOARD_CHARTER_FEE_CP)
		actor_sl["water_board_standing"] = clampi(int(actor_sl["water_board_standing"]) + 20, -100, 100)

		var charter_item_id := int(actor_sl["water_board_charter_item_id"])
		if charter_item_id == 0:
			charter_item_id = _mint_polder_artifact_item(
				slot_id,
				"dyke_reeve_water_board_charter",
				"Dyke-Reeve Water-Board Charter",
				String(p["settlement_name"]),
				560,
				"Sealed Regional Water-Board Charter commissioning %s as Dyke-Reeve over %s with Spade-Right jurisdiction." % [
					String(actor_sl["name"]), String(p["title"])
				]
			)
			actor_sl["water_board_charter_item_id"] = charter_item_id
			if charter_item_id > 0 and not (charter_item_id in (actor_sl["promoted_item_ids"] as Array)):
				(actor_sl["promoted_item_ids"] as Array).append(charter_item_id)

		_emit_notice_event(slot_id, "event.LicenceIssued", int(p["settlement_id"]),
			"Dyke-Reeve Water-Board Charter sealed for %s over %s (%d cp registry fee)!" % [
				String(actor_sl["name"]), String(p["title"]), WATER_BOARD_CHARTER_FEE_CP
			], true)
		return {
			"ok": true,
			"action": act,
			"spade_id": spade_id,
			"polder_id": polder_id,
			"charter_fee_cp": WATER_BOARD_CHARTER_FEE_CP,
			"water_board_charter_item_id": charter_item_id,
			"water_board_standing": int(actor_sl["water_board_standing"]),
		}

	# Action B: Negligent landlord refuses mandatory pre-storm dyke strengthening -> flags shirked duty!
	if act == "shirk_dyke_duty":
		p["owner_slot"] = target_slot
		p["dyke_duty_shirked"] = true
		p["dyke_rod_maintained"] = false
		tgt_sl["water_board_standing"] = clampi(int(tgt_sl["water_board_standing"]) - 25, -100, 100)
		_emit_notice_event(target_slot, "event.ThreatEscalated", int(p["settlement_id"]),
			"FLOOD-WATCH WARNING: %s refused mandatory pre-storm dyke-rod strengthening at %s — subject to ancient Spade-Right forfeiture!" % [
				String(tgt_sl["name"]), String(p["title"])
			], true)
		return {
			"ok": true,
			"action": act,
			"spade_id": spade_id,
			"polder_id": polder_id,
			"target_slot": target_slot,
			"dyke_duty_shirked": true,
		}

	# Action C: Ancient *Spade-Right* (`Spaderecht`) Forfeiture Ceremony!
	if act == "drive_spade_forfeit":
		var liable := bool(p["dyke_duty_shirked"]) or bool(p["polder_storm_flooded"]) or (not bool(p["dyke_rod_maintained"]))
		if not liable:
			return {
				"ok": false,
				"error": "no_spade_right_violation",
				"dyke_rod_maintained": true,
				"polder_id": polder_id,
				"target_slot": target_slot,
			}

		# Exact zero-drift fine deducted ONLY from negligent target_slot -> water_board_vault_cp!
		var fine_paid := mini(int(tgt_sl["coin_cp"]), SPADE_RIGHT_FINE_CP)
		tgt_sl["coin_cp"] = int(tgt_sl["coin_cp"]) - fine_paid
		tgt_sl["fines_paid_cp"] = int(tgt_sl["fines_paid_cp"]) + fine_paid
		tgt_sl["spade_forfeitures_suffered"] = int(tgt_sl["spade_forfeitures_suffered"]) + 1
		tgt_sl["water_board_standing"] = clampi(int(tgt_sl["water_board_standing"]) - 40, -100, 100)
		water_board_vault_cp += fine_paid
		total_spade_fines_cp += fine_paid
		_sync_ledger_coin_delta(target_slot, -fine_paid)

		# Ceremonial iron-shod spade driven into dyke -> transfers polder & linked estate liability!
		var prev_owner := int(p["owner_slot"])
		p["spade_planted"] = true
		p["forfeited_from_slot"] = target_slot
		p["owner_slot"] = slot_id
		p["dyke_duty_shirked"] = false
		if slot_id != target_slot:
			actor_sl["spade_forfeitures_enforced"] = int(actor_sl["spade_forfeitures_enforced"]) + 1
			actor_sl["water_board_standing"] = clampi(int(actor_sl["water_board_standing"]) + 14, -100, 100)

		# Live `ManorEstateSim` ownership/liability transfer if linked!
		var estate_transferred := false
		var est_id := int(p["linked_estate_id"])
		if estate_sim != null and est_id != 0 and estate_sim.estates.has(est_id):
			var est: Dictionary = estate_sim.estates[est_id]
			est["owner_slot"] = slot_id
			est["owner_name"] = String(actor_sl["name"])
			var perms: Dictionary = est.get("key_permissions", {})
			perms[str(target_slot)] = ManorEstateSim.PERM_NONE
			perms[str(slot_id)] = ManorEstateSim.PERM_OWNER
			est["key_permissions"] = perms
			estate_transferred = true

		# Live `TrialSim` Criminal Record (`spade_duty_neglect_forfeit` + 390 cp Water-Board fine!)
		var trial_crime_id := 0
		var trial_bounty_cp := 0
		var trial_wanted := false
		if trial_sim != null:
			trial_sim.ensure_slot(target_slot, maxi(fine_paid, int(tgt_sl["coin_cp"])), int(tgt_sl["water_board_standing"]))
			var tr := trial_sim.record_crime(target_slot, {
				"deed_kind": "Vandalism",
				"subtype": "spade_duty_neglect_forfeit",
				"faction_id": "crown_watch",
				"bounty_delta": SPADE_RIGHT_FINE_CP,
				"confidence": 250,
				"tick": current_tick,
				"traced": true,
				"witness_ids": [int(actor_sl["person_id"]), int(p["settlement_id"])],
			})
			if bool(tr.get("ok", false)):
				trial_crime_id = int((tr["crime"] as Dictionary)["crime_id"])
				trial_bounty_cp = int(tr["bounty_cp"])
				trial_wanted = bool(trial_sim.get_slot_status(target_slot).get("wanted", false))

		var proc_text := "FLOOD-WATCH SPADE-RIGHT PROCLAMATION! Dyke-Reeve %s drove the ceremonial iron-shod spade into %s (`spade_duty_neglect_forfeit`): %s fined %d cp & estate liability forfeited!" % [
			String(actor_sl["name"]), String(p["title"]), String(tgt_sl["name"]), SPADE_RIGHT_FINE_CP
		]
		var n_judg := _emit_notice_event(target_slot, "event.Judgement", int(p["settlement_id"]), proc_text, true)
		var n_seiz := _emit_notice_event(target_slot, "event.Seizure", int(p["settlement_id"]), proc_text, true)
		_emit_notice_deed(target_slot, "deed.Accuse", int(p["settlement_id"]), proc_text)
		if slot_id != target_slot:
			_emit_notice_event(slot_id, "event.Judgement", int(p["settlement_id"]), proc_text, false)

		var docket := {
			"spade_id": spade_id,
			"polder_id": polder_id,
			"polder_title": String(p["title"]),
			"enforcer_slot": slot_id,
			"offender_slot": target_slot,
			"offender_name": String(tgt_sl["name"]),
			"prev_owner_slot": prev_owner,
			"new_owner_slot": slot_id,
			"charge": "spade_duty_neglect_forfeit",
			"fine_assessed_cp": SPADE_RIGHT_FINE_CP,
			"fine_paid_cp": fine_paid,
			"spade_planted": true,
			"estate_transferred": estate_transferred,
			"trial_crime_id": trial_crime_id,
			"trial_bounty_cp": trial_bounty_cp,
			"proclamation": proc_text,
			"tick": current_tick,
		}
		spade_docket.append(docket)

		return {
			"ok": true,
			"action": act,
			"verdict": "spade_duty_neglect_forfeit",
			"charge": "spade_duty_neglect_forfeit",
			"spade_id": spade_id,
			"polder_id": polder_id,
			"offender_slot": target_slot,
			"new_owner_slot": slot_id,
			"fine_assessed_cp": SPADE_RIGHT_FINE_CP,
			"fine_paid_cp": fine_paid,
			"spade_planted": true,
			"estate_transferred": estate_transferred,
			"trial_crime_id": trial_crime_id,
			"trial_bounty_cp": trial_bounty_cp,
			"trial_wanted": trial_wanted,
			"proclamation": proc_text,
			"notices": [n_judg, n_seiz],
		}

	return {"ok": false, "error": "invalid_spade_right_action:%s" % act}


# ==============================================================================
# Live ManorEstateSim, SaltworksFisherySim & ItemLedger Couplings
# ==============================================================================

func _apply_estate_reclamation_uplift(p: Dictionary) -> Dictionary:
	var est_id := int(p["linked_estate_id"])
	if estate_sim == null or est_id == 0 or not estate_sim.estates.has(est_id):
		return {"estate_coupled": false, "valuation_before_cp": 0, "valuation_after_cp": 0, "rent_bonus_bp": 0}
	var est: Dictionary = estate_sim.estates[est_id]
	var base_val := int(est.get("treasury_cp", 0)) + int(est.get("prestige_score", 0)) * 10 + int(est.get("polder_freehold_uplift_cp", 0))
	var already_applied := int(p["estate_valuation_uplift_cp"]) > 0
	if not already_applied:
		est["rent_bonus_bp"] = int(est.get("rent_bonus_bp", 0)) + RECLAIMED_YIELD_UPLIFT_BP
		est["prestige_score"] = int(est.get("prestige_score", 0)) + 24
		est["polder_freehold_uplift_cp"] = int(est.get("polder_freehold_uplift_cp", 0)) + ESTATE_VALUATION_UPLIFT_CP
		p["estate_valuation_uplift_cp"] = ESTATE_VALUATION_UPLIFT_CP
	var after_val := int(est.get("treasury_cp", 0)) + int(est.get("prestige_score", 0)) * 10 + int(est.get("polder_freehold_uplift_cp", 0))
	return {
		"estate_coupled": true,
		"estate_id": est_id,
		"valuation_before_cp": base_val,
		"valuation_after_cp": after_val,
		"rent_bonus_bp": int(est["rent_bonus_bp"]),
	}


func _sync_saltworks_boundary(p: Dictionary, salinity_bp: int) -> Dictionary:
	if saltworks_sim == null:
		return {"saltworks_coupled": false, "site_salinity_bp": salinity_bp}
	var sids := saltworks_sim.list_site_ids()
	if sids.is_empty():
		return {"saltworks_coupled": false, "site_salinity_bp": salinity_bp}
	var target_sid := sids[0]
	for sid: int in sids:
		var srec: Dictionary = saltworks_sim.sites[sid]
		if String(srec.get("site_kind", "")) == "coastal_saltern":
			target_sid = sid
			break
	var site: Dictionary = saltworks_sim.sites[target_sid]
	site["brine_salinity_bp"] = maxi(int(site.get("brine_salinity_bp", SEAWATER_SALINITY_BP)), salinity_bp) if salinity_bp >= SEAWATER_SALINITY_BP else salinity_bp
	site["polder_marsh_salinity_bp"] = salinity_bp
	site["polder_storm_flooded"] = bool(p["polder_storm_flooded"])
	return {
		"saltworks_coupled": true,
		"saltworks_site_id": target_sid,
		"site_salinity_bp": int(site["polder_marsh_salinity_bp"]),
	}


func _mint_polder_artifact_item(
	slot_id: int,
	deed_kind: String,
	deed_title: String,
	estuary_name: String,
	value_cp: int,
	doc_text: String
) -> int:
	var dseq := next_deed_seq
	next_deed_seq += 1
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return _alloc_id64(DEED_ID_TAG, (slot_id + 1) * 4099 + dseq, RealmRng.STREAM_POL_ADMIN, dseq)

	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var item_id := item_ledger._alloc_item_id(slot_id)

	var row := {
		"display_name": deed_title,
		"tags": ["polder", "water_board", "sea_dyke", deed_kind],
		"uses": ["dyke_reeve_charter", "polder_freehold", "flood_watch"],
		"doc": doc_text,
		"value": float(value_cp),
	}
	var item := ItemModel.create_loot_unique(item_id, deed_kind, row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": "Lowland Water-Board Chancery (%s)" % estuary_name,
		"origin_settlement": estuary_name,
		"display_name": deed_title,
		"weight_kg": 0.40,
		"volume_l": 0.30,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": estuary_name,
	})
	item.promote(deed_kind, maxi(current_tick, item_ledger.current_tick), current_year,
		int(sl["person_id"]), String(sl["name"]), estuary_name)
	(ldst["items"] as Dictionary)[item_id] = item
	item_ledger._track_promotion(ldst, item_id)
	item_ledger._recompute_encumbrance(ldst)
	return item_id


func _sync_ledger_coin_delta(slot_id: int, delta_cp: int) -> void:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return
	var ldst := item_ledger.slot_state(slot_id)
	if not ldst.is_empty():
		ldst["coin"] = maxi(0, int(ldst.get("coin", 0)) + delta_cp)


# ==============================================================================
# NoticeFeed Helpers
# ==============================================================================

func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	next_notice_seq += 1
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x58 << 56) | next_notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 6) * 1000,
		"importance": 0.90,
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
		"event_id": (0x59 << 56) | next_notice_seq,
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

	var est_out := {}
	for eid: int in _sorted_int_keys(estuaries):
		est_out[str(eid)] = (estuaries[eid] as Dictionary).duplicate(true)

	var polders_out := {}
	for pid: int in _sorted_int_keys(polders):
		polders_out[RealmRng.to_hex64(pid)] = (polders[pid] as Dictionary).duplicate(true)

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
		"initial_water_board_vault_cp": initial_water_board_vault_cp,
		"water_board_vault_cp": water_board_vault_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"harvest_gross_minted_cp": harvest_gross_minted_cp,
		"crown_grants_minted_cp": crown_grants_minted_cp,
		"total_dyke_assessments_cp": total_dyke_assessments_cp,
		"total_spade_fines_cp": total_spade_fines_cp,
		"next_polder_seq": next_polder_seq,
		"next_dyke_op_seq": next_dyke_op_seq,
		"next_pump_op_seq": next_pump_op_seq,
		"next_surge_op_seq": next_surge_op_seq,
		"next_harvest_seq": next_harvest_seq,
		"next_spade_seq": next_spade_seq,
		"next_deed_seq": next_deed_seq,
		"next_notice_seq": next_notice_seq,
		"realms": realms_out,
		"estuaries": est_out,
		"polders": polders_out,
		"slots": slots_out,
		"dyke_log": dyke_log.duplicate(true),
		"windpump_log": windpump_log.duplicate(true),
		"surge_log": surge_log.duplicate(true),
		"harvest_log": harvest_log.duplicate(true),
		"spade_docket": spade_docket.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Transactional state restore validating format, schema version, SHA-256 checksum & exact int64 fields.
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "polder_snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_polder_format"}
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_polder_schema_version"}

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
		"initial_water_board_vault_cp", "water_board_vault_cp", "vendor_sink_cp",
		"harvest_gross_minted_cp", "crown_grants_minted_cp",
		"total_dyke_assessments_cp", "total_spade_fines_cp",
		"next_polder_seq", "next_dyke_op_seq", "next_pump_op_seq",
		"next_surge_op_seq", "next_harvest_seq", "next_spade_seq",
		"next_deed_seq", "next_notice_seq",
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
	initial_water_board_vault_cp = int(d["initial_water_board_vault_cp"])
	water_board_vault_cp = int(d["water_board_vault_cp"])
	vendor_sink_cp = int(d["vendor_sink_cp"])
	harvest_gross_minted_cp = int(d["harvest_gross_minted_cp"])
	crown_grants_minted_cp = int(d["crown_grants_minted_cp"])
	total_dyke_assessments_cp = int(d["total_dyke_assessments_cp"])
	total_spade_fines_cp = int(d["total_spade_fines_cp"])
	next_polder_seq = int(d["next_polder_seq"])
	next_dyke_op_seq = int(d["next_dyke_op_seq"])
	next_pump_op_seq = int(d["next_pump_op_seq"])
	next_surge_op_seq = int(d["next_surge_op_seq"])
	next_harvest_seq = int(d["next_harvest_seq"])
	next_spade_seq = int(d["next_spade_seq"])
	next_deed_seq = int(d["next_deed_seq"])
	next_notice_seq = int(d["next_notice_seq"])

	realms.clear()
	if d.get("realms") is Dictionary:
		for rk: String in _sorted_str_keys(d["realms"] as Dictionary):
			var rv: Dictionary = ((d["realms"] as Dictionary)[rk] as Dictionary).duplicate(true)
			realms[int(rv["id"])] = rv

	estuaries.clear()
	if d.get("estuaries") is Dictionary:
		for ek: String in _sorted_str_keys(d["estuaries"] as Dictionary):
			var ev: Dictionary = ((d["estuaries"] as Dictionary)[ek] as Dictionary).duplicate(true)
			estuaries[int(ev["settlement_id"])] = ev

	polders.clear()
	slug_to_polder.clear()
	if d.get("polders") is Dictionary:
		for pk: String in _sorted_str_keys(d["polders"] as Dictionary):
			var pv: Dictionary = ((d["polders"] as Dictionary)[pk] as Dictionary).duplicate(true)
			var pid := int(pv["polder_id"])
			if RealmRng.to_hex64(pid) != pk:
				return {"ok": false, "error": "polder_id_key_mismatch:%s" % pk}
			polders[pid] = pv
			slug_to_polder[String(pv["slug"])] = pid

	slots.clear()
	if d.get("slots") is Dictionary:
		for slk: String in _sorted_str_keys(d["slots"] as Dictionary):
			var slv: Dictionary = ((d["slots"] as Dictionary)[slk] as Dictionary).duplicate(true)
			slots[int(slv["slot_id"])] = slv

	dyke_log.clear()
	for r: Variant in (d.get("dyke_log", []) as Array):
		if r is Dictionary:
			dyke_log.append((r as Dictionary).duplicate(true))

	windpump_log.clear()
	for r: Variant in (d.get("windpump_log", []) as Array):
		if r is Dictionary:
			windpump_log.append((r as Dictionary).duplicate(true))

	surge_log.clear()
	for r: Variant in (d.get("surge_log", []) as Array):
		if r is Dictionary:
			surge_log.append((r as Dictionary).duplicate(true))

	harvest_log.clear()
	for r: Variant in (d.get("harvest_log", []) as Array):
		if r is Dictionary:
			harvest_log.append((r as Dictionary).duplicate(true))

	spade_docket.clear()
	for r: Variant in (d.get("spade_docket", []) as Array):
		if r is Dictionary:
			spade_docket.append((r as Dictionary).duplicate(true))

	command_history.clear()
	for r: Variant in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs `PolderDykeSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `ECON` mixed chunk section 255 + per-slot `0..254`, `END_`).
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
		"game_build": "realmgdx-coastal-polders",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "coastal_polders_sea_dykes_state",
	}

	var econ_sections: Array = []
	var full_snap := export_state_dict(true)
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, full_snap, 1))
	for s: int in slots_clean:
		if has_slot(s):
			var s_exp: Dictionary = (full_snap["slots"] as Dictionary).get(str(s), {})
			econ_sections.append(SaveGame.slot_section(s, s_exp, 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections, 1, SaveGame.F_OPTIONAL))
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `PolderDykeSim` (and optional `ItemLedger`) from a Format-3 `.rlmsav` envelope.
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
	if not by_tag.has("ECON"):
		return {"ok": false, "code": "missing_chunk", "error": "missing_ECON_chunk"}
	var econ: Dictionary = by_tag["ECON"]
	var decoded: Dictionary = econ.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "code": "missing_section", "error": "missing_ECON_shared_section_255"}

	var sim := PolderDykeSim.new(1, 0, 1)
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
