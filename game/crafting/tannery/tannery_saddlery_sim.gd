class_name TannerySaddlerySim
extends RefCounted
## Pure Fixed-Point Integer Medieval Bark-Tanning Pits, Royal Saddlers, Master Cordwainers,
## Cuir-Bouilli Wax-Boiled Armour & River-Pollution Law Engine natively inside
## `game/crafting/tannery/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Multi-Stage Bark-Tanning & Currying Pipeline (`FaunaEcologySim` + `ForestryGlassworksSim` + `WeatherClimateSim`):
##       * Raw hide intake (`ox_butt`, `red_stag_buckskin`, `calf_cordovan`, `boar_heavy_hide`) ->
##         Lime Unhairing Vat -> Bating/Puering Tub -> 12-Month Ground Oak-Tanbark Layaway Pits ->
##         Currier's Tallow-Stuffing & Sleeking Beam -> Finished Leather grades (`oak_sole_bend`,
##         `gilded_cordovan`, `alumed_tawing_kid`, `cuir_bouilli_plate`).
##       * Winter sub-zero frost (`WeatherClimateSim`) slows uncovered outdoor oak-bark pits by
##         exact `-40%` (`-4000 bp`) unless insulated with thatched pit-hurdles!
##       * Rushed short-tanning (`< 6` effective months) produces brittle `under_tanned_crack`
##         leather that fails Guild Hall-Mark inspection and splits on campaign!
##   - Live C++ `MatterSim` Cuir-Bouilli Wax-Boiling & `M9ArmourMaterials` Coupling:
##       * Controlled `85.0°C–110.0°C` (`850..1100 dc`) beeswax-and-pine-resin immersion hardens
##         shaped oak-tanned leather over wooden forms into rigid Cuir-Bouilli Brigandine /
##         Vambrace / Horse Chanfron (live `M9ArmourMaterials` cut/pierce mitigation at half
##         steel plate mass!).
##       * Overheating cauldron to `>= 160.0°C` (`>= 1600 dc`) triggers live C++ `MatterSim`
##         scorch/char (`char` cells > 0 -> `cuir_scorched_brittle = true`, zero armour utility!).
##   - Royal Saddlers & Master Cordwainers (`StablesFalconrySim` + `WildernessExpeditionSim` + `$i64` `ItemLedger`):
##       * High-Cantle War-Saddle & Embossed Barding -> live `StablesFalconrySim` destrier bonus
##         (`+22%` / `+2200 bp` lance-seat shock retention & `-30%` / `-3000 bp` horse galling fatigue).
##       * Greased Welted Expedition March-Boots -> live `WildernessExpeditionSim` bonus
##         (`-35%` / `-3500 bp` foot-blister & mire-damp attrition, `+18%` / `+1800 bp` daily pace).
##       * Gilded Cordovan Court Slippers & Alumed Kidskin Falconry Gauntlets -> promoted `$i64`
##         `ItemLedger` masterworks with Guild Seal & exact copper conservation (`0 cp` drift!).
##   - Downstream River-Pollution Ordinances & Guild Separation Law (`HydropowerMillsSim` +
##     `PlagueMedicineSim` + `TrialSim` + `NoticeFeed`):
##       * Dumping spent lime-and-puering liquor UPSTREAM of drinking wells/mills spikes live
##         `PlagueMedicineSim` waterborne filth/miasma (`red_flux` R0 surge), fouls live
##         `HydropowerMillsSim` millpond water-rights, posts an Alderman `NoticeFeed` proclamation,
##         and prosecutes via `TrialSim` (`upstream_effluent_nuisance_fine` + forced downstream
##         relocation order!).
##       * Compliant DOWNSTREAM settling-lagoon operations incur `0` fines, `0` miasma penalty,
##         and `0` millpond water-rights damage!
##       * Tanner vs Currier vs Cordwainer Guild Boundary Statute forbids monopolizing raw tanning
##         and finished bootmaking under one shop without a Royal Patent!
##   - 5 Slot-Scoped `CommandBus`/`CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation,
##     lossless `$i64` `export_state_dict()` / `import_state_dict()` & `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-tannery-saddlery/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TEMP_DC_SCALE := 10          # 950 dc == 95.0°C
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const TICKS_PER_MONTH := 43200     # 30 days
const MAX_SLOT := 254

## High-Bit Positive 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding!
const BATCH_ID_TAG    := 0x41 << 56
const CUIR_ID_TAG     := 0x42 << 56
const PRODUCT_ID_TAG  := 0x43 << 56
const EFFLUENT_ID_TAG := 0x44 << 56
const SEAL_ID_TAG     := 0x45 << 56
const PATENT_ID_TAG   := 0x46 << 56

## Bark-Tanning, Frost Slowdown & Cuir-Bouilli Thermal Thresholds (pure fixed-point integers!)
const FULL_BARK_TANNING_MONTHS := 12       # 12-month oak-tanbark layaway standard
const MIN_SAFE_TANNING_MONTHS := 6         # < 6 effective months -> brittle `under_tanned_crack`!
const WINTER_FROST_SLOWDOWN_BP := 4000     # -40.00% pit cure rate in sub-zero frost without thatched hurdles!
const WINTER_FROST_TEMP_DC := 0            # < 0.0°C triggers frost pit slowdown

const CUIR_WAX_MIN_DC := 850               # 85.0°C lower controlled beeswax-resin bath window
const CUIR_WAX_MAX_DC := 1100              # 110.0°C upper controlled beeswax-resin bath window
const CUIR_WAX_IDEAL_DC := 950             # 95.0°C ideal Cuir-Bouilli immersion point
const CUIR_SCORCH_MIN_DC := 1600           # >= 160.0°C -> live C++ MatterSim `char` scorch -> `cuir_scorched_brittle`!
const CUIR_WEIGHT_VS_PLATE_BP := 4800      # 48.00% of steel plate mass (less than half plate weight!)

## Royal Saddlers & Master Cordwainers Live Cross-System Bonuses (exact basis points!)
const SADDLE_SHOCK_RETENTION_BONUS_BP := 2200   # +22.00% destrier lance-seat shock retention (`StablesFalconrySim`)!
const SADDLE_GALLING_REDUCTION_BP := 3000       # -30.00% long-ride horse galling fatigue (`StablesFalconrySim`)!
const BOOTS_FOOT_ATTRITION_CUT_BP := 3500       # -35.00% overland foot-blister & mire-damp attrition (`WildernessExpeditionSim`)!
const BOOTS_DAILY_PACE_BONUS_BP := 1800         # +18.00% daily league pace across bog/snow biomes (`WildernessExpeditionSim`)!

## River-Pollution Law, Guild Monopoly Statute & Exact Copper Economy (`0 cp` drift!)
const UPSTREAM_EFFLUENT_FINE_CP := 185          # Municipal Alderman nuisance fine (`TrialSim`) -> `municipal_treasury_cp`
const UPSTREAM_MIASMA_SPIKE_BP := 2800          # +28.00% ward miasma contamination & -28.00% sanitation in `PlagueMedicineSim`!
const UPSTREAM_MILL_DAMAGE_BP := 2400           # -24.00% millpond water-rights integrity in `HydropowerMillsSim`!
const GUILD_MONOPOLY_FINE_CP := 140             # Tanner/Cordwainer Guild Boundary Statute fine without Royal Patent
const GUILD_REJECT_CENSURE_CP := 45             # Censure fee for presenting `under_tanned_crack` or `cuir_scorched_brittle` for hallmark
const ROYAL_PATENT_FEE_CP := 160                # Crown Royal Patent uniting Tanning & Cordwaining legally -> `municipal_treasury_cp`
const HALLMARK_ASSAY_BONUS_CP := 125            # Guild Hall-Mark valuation bonus on certified masterwork
const PIT_HURDLE_COST_CP := 18                  # Thatched pit-hurdle insulation cover cost
const LAGOON_LIME_NEUTRALIZE_CP := 14           # Reed settling-lagoon lime-neutralizer cost
const CUIR_BOIL_FUEL_WAX_CP := 48               # Beeswax, pine-resin & hearth fuel cost
const GILDED_EMBOSS_COST_CP := 65               # Gold-leaf tooling & crimson cordovan dye surcharge
const SCRAP_RECOVERY_CP := 22                   # Salvage trimmings recovery (`0 cp` drift!)

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const TANNERY_COMMANDS := [
	[&"tannery_lay_bark_pit",            CommandOps.Route.SIM, ["yard_index", "hide_kind", "tanning_months", "pit_hurdles_covered", "use_oak_tanbark"]],
	[&"tannery_boil_cuir_bouilli",       CommandOps.Route.SIM, ["batch_id", "cauldron_temp_dc", "immersion_minutes", "armour_form"]],
	[&"tannery_craft_saddlery_or_boots", CommandOps.Route.SIM, ["batch_id", "craft_product", "gilded_emboss", "target_ref_id"]],
	[&"tannery_discharge_vat_effluent",  CommandOps.Route.SIM, ["yard_index", "river_siting", "use_settling_lagoon", "effluent_barrels"]],
	[&"tannery_inspect_guild_mark",      CommandOps.Route.SIM, ["target_kind", "target_id", "request_royal_patent", "guild_id"]],
]

const VALID_HIDE_KINDS: Array[String] = [
	"ox_butt",
	"red_stag_buckskin",
	"calf_cordovan",
	"boar_heavy_hide",
]

const HIDE_SPECS := {
	"ox_butt": {
		"hide_kind": "ox_butt",
		"label": "Heavy Ox-Butt Hide",
		"fauna_species": "",
		"raw_cost_cp": 55,
		"bark_cost_cp": 32,
		"lime_cost_cp": 14,
		"oak_grade": "oak_sole_bend",
		"cuir_grade": "cuir_bouilli_plate",
		"thickness_mm_d": 58,          # 5.8 mm thick bend
		"base_rigidity_bp": 8800,
	},
	"red_stag_buckskin": {
		"hide_kind": "red_stag_buckskin",
		"label": "Forest Red-Stag Buckskin",
		"fauna_species": "red_stag",
		"raw_cost_cp": 48,
		"bark_cost_cp": 28,
		"lime_cost_cp": 12,
		"oak_grade": "oak_sole_bend",
		"cuir_grade": "cuir_bouilli_plate",
		"thickness_mm_d": 44,          # 4.4 mm supple rugged stag hide
		"base_rigidity_bp": 8200,
	},
	"calf_cordovan": {
		"hide_kind": "calf_cordovan",
		"label": "Prime Calf & Cordovan Kip",
		"fauna_species": "",
		"raw_cost_cp": 64,
		"bark_cost_cp": 30,
		"lime_cost_cp": 14,
		"oak_grade": "gilded_cordovan",
		"alum_grade": "alumed_tawing_kid",
		"cuir_grade": "cuir_bouilli_plate",
		"thickness_mm_d": 32,          # 3.2 mm fine dress/glove grain
		"base_rigidity_bp": 7400,
	},
	"boar_heavy_hide": {
		"hide_kind": "boar_heavy_hide",
		"label": "Wild Boar Heavy Shield-Hide",
		"fauna_species": "wild_boar",
		"raw_cost_cp": 52,
		"bark_cost_cp": 34,
		"lime_cost_cp": 14,
		"oak_grade": "cuir_bouilli_plate",
		"cuir_grade": "cuir_bouilli_plate",
		"thickness_mm_d": 62,          # 6.2 mm dense fibrous boar armour-hide
		"base_rigidity_bp": 9200,
	},
}

const VALID_ARMOUR_FORMS: Array[String] = [
	"cuir_brigandine",
	"cuir_vambrace",
	"horse_chanfron",
]

const ARMOUR_FORM_SPECS := {
	"cuir_brigandine": {
		"form": "cuir_brigandine",
		"label": "Cuir-Bouilli Brigandine Breastplate",
		"ledger_base": "arm.brigandine",
		"m9_construction": "con.brigandine",
		"m9_body_slot": "torso",
		"base_value_cp": 340,
		"weight_vs_plate_bp": 4800,    # 48% of full steel plate mass!
		"promotion_reason": "cuir_bouilli_wax_boiled_brigandine",
	},
	"cuir_vambrace": {
		"form": "cuir_vambrace",
		"label": "Cuir-Bouilli Molded Vambraces",
		"ledger_base": "arm.vambraces",
		"m9_construction": "con.hardened",
		"m9_body_slot": "arms",
		"base_value_cp": 220,
		"weight_vs_plate_bp": 4400,    # 44% of steel vambrace mass!
		"promotion_reason": "cuir_bouilli_molded_vambraces",
	},
	"horse_chanfron": {
		"form": "horse_chanfron",
		"label": "Cuir-Bouilli Tournament Horse Chanfron",
		"ledger_base": "arm.open_helm",
		"m9_construction": "con.hardened",
		"m9_body_slot": "head",
		"base_value_cp": 290,
		"weight_vs_plate_bp": 4600,    # 46% of steel chanfron mass!
		"promotion_reason": "cuir_bouilli_warhorse_chanfron",
	},
}

const VALID_CRAFT_PRODUCTS: Array[String] = [
	"war_saddle_barding",
	"expedition_march_boots",
	"cordovan_court_slippers",
	"falconry_gauntlets",
]

const PRODUCT_SPECS := {
	"war_saddle_barding": {
		"product": "war_saddle_barding",
		"label": "High-Cantle War-Saddle & Embossed Barding",
		"guild_trade": "saddler",
		"assembly_id": "royal_saddlers_harness_atelier",
		"ledger_base": "arm.jerkin",
		"craft_cost_cp": 115,
		"sale_value_cp": 380,
		"prestige": 65,
		"promotion_reason": "royal_saddler_high_cantle_war_saddle",
	},
	"expedition_march_boots": {
		"product": "expedition_march_boots",
		"label": "Greased Welted Expedition March-Boots",
		"guild_trade": "cordwainer",
		"assembly_id": "master_cordwainers_boot_shop",
		"ledger_base": "arm.boots",
		"craft_cost_cp": 78,
		"sale_value_cp": 265,
		"prestige": 45,
		"promotion_reason": "cordwainer_greased_expedition_boots",
	},
	"cordovan_court_slippers": {
		"product": "cordovan_court_slippers",
		"label": "Gilded Cordovan Court Slippers",
		"guild_trade": "cordwainer",
		"assembly_id": "master_cordwainers_boot_shop",
		"ledger_base": "arm.boots",
		"craft_cost_cp": 92,
		"sale_value_cp": 345,
		"prestige": 70,
		"promotion_reason": "master_cordwainer_gilded_cordovan_slippers",
	},
	"falconry_gauntlets": {
		"product": "falconry_gauntlets",
		"label": "Alumed Kidskin Royal Falconry Gauntlets",
		"guild_trade": "saddler",
		"assembly_id": "royal_saddlers_harness_atelier",
		"ledger_base": "arm.gauntlets",
		"craft_cost_cp": 74,
		"sale_value_cp": 280,
		"prestige": 55,
		"promotion_reason": "royal_saddler_falconry_gauntlets",
	},
}

const FALLBACK_YARDS := [
	{"id": 9101, "name": "Harrow Ford",  "realm_id": 201, "realm_name": "Kingdom of Valenmere", "pop": 1420, "culture_id": "hearthfolk", "basin_id": 1, "town_well_mile": 3, "downstream_mile": 5, "upstream_mile": 1},
	{"id": 9102, "name": "Alderbridge",  "realm_id": 201, "realm_name": "Kingdom of Valenmere", "pop": 1080, "culture_id": "forgefolk",  "basin_id": 2, "town_well_mile": 4, "downstream_mile": 6, "upstream_mile": 2},
	{"id": 9103, "name": "Oakhaven",     "realm_id": 202, "realm_name": "High March of Oakhaven", "pop": 1190, "culture_id": "imperial", "basin_id": 3, "town_well_mile": 3, "downstream_mile": 6, "upstream_mile": 1},
]

# ===================================================================== Authoritative Pure-Integer State (ZERO floats!)

var world_seed: int = 8601
var current_tick: int = 1440
var current_year: int = 118
var current_day: int = 1

var next_batch_seq: int = 1
var next_cuir_seq: int = 1
var next_product_seq: int = 1
var next_effluent_seq: int = 1
var next_seal_seq: int = 1
var next_patent_seq: int = 1
var next_event_seq: int = 1

## Exact Zero-Drift Copper Accounting Pools (`0 cp` drift!)
var guild_treasury_cp: int = 0
var municipal_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_sales_cp: int = 0
var total_scrap_recovery_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"yard_count": 0,
}

var yards: Array[Dictionary] = []           # Anchored Chronicle river-town tannery yards & guild halls
var slots: Dictionary = {}                  # int player_slot (0..254) -> strictly isolated slot state
var batches: Dictionary = {}                # int batch_id ($i64) -> Bark-Tanning Pit Batch
var cuir_pieces: Dictionary = {}            # int cuir_id ($i64) -> Wax-Boiled Cuir-Bouilli Armour Piece
var products: Dictionary = {}               # int product_id ($i64) -> Saddlery / Cordwainer Masterwork
var effluent_log: Array[Dictionary] = []    # River-pollution inspections, settling lagoons & Alderman prosecutions
var hallmark_log: Array[Dictionary] = []    # Guild Hall-Mark certifications, rejections & Royal Patents
var incident_log: Array[Dictionary] = []    # Under-tanned cracks, scorched cuir, monopoly fines, effluent writs
var command_history: Array[Dictionary] = []

## Optional Non-Owning Live Cross-Subsystem References (re-attachable, never serialized directly)
var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 8601, p_tick: int = 1440, p_year: int = 118) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()
	_seed_fallback_yards()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in TANNERY_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


## GameSession subsystem lifecycle hooks (`PlayerSlots` fan-out).
func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	if not is_slot_active(slot):
		join_slot(slot, person_id, "Master_Tanner_%d" % slot)


func on_leave_slot(slot: int) -> void:
	if slots.has(slot):
		(slots[slot] as Dictionary)["active"] = false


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


func _alloc_id64(tag: int, ent: int, stream: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, ent, stream, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_batch_id(owner_slot: int, yard_sid: int) -> int:
	var seq := next_batch_seq
	next_batch_seq += 1
	return _alloc_id64(BATCH_ID_TAG, yard_sid ^ (owner_slot * 65537 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_cuir_id(owner_slot: int, batch_id: int) -> int:
	var seq := next_cuir_seq
	next_cuir_seq += 1
	return _alloc_id64(CUIR_ID_TAG, (batch_id & 0xFFFFFFFF) ^ (owner_slot * 131071 + seq), RealmRng.STREAM_CRF_PROFILE, seq)


func _alloc_product_id(owner_slot: int, batch_id: int) -> int:
	var seq := next_product_seq
	next_product_seq += 1
	return _alloc_id64(PRODUCT_ID_TAG, (batch_id & 0xFFFFFFFF) ^ (owner_slot * 99991 + seq), RealmRng.STREAM_CRF_VARIANCE, seq)


func _alloc_effluent_id(owner_slot: int, yard_sid: int) -> int:
	var seq := next_effluent_seq
	next_effluent_seq += 1
	return _alloc_id64(EFFLUENT_ID_TAG, yard_sid ^ (owner_slot * 79999 + seq), RealmRng.STREAM_POL_VERDICT, seq)


func _alloc_seal_id(owner_slot: int, ref_id: int) -> int:
	var seq := next_seal_seq
	next_seal_seq += 1
	return _alloc_id64(SEAL_ID_TAG, (ref_id & 0xFFFFFFFF) ^ (owner_slot * 524287 + seq), RealmRng.STREAM_POL_ADMIN, seq)


func _alloc_patent_id(owner_slot: int, yard_sid: int) -> int:
	var seq := next_patent_seq
	next_patent_seq += 1
	return _alloc_id64(PATENT_ID_TAG, yard_sid ^ (owner_slot * 262139 + seq), RealmRng.STREAM_POL_ADMIN, seq + 91)


# ===================================================================== Player Slot Lifecycle (Strict 2P Co-op Isolation)

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 4000,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Tanner_%d" % player_slot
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
		"owned_batch_ids": [],             # Array[int] ($i64)
		"owned_cuir_ids": [],              # Array[int] ($i64)
		"owned_product_ids": [],           # Array[int] ($i64)
		"hallmarked_ids": [],              # Array[int] ($i64)
		"practiced_trades": [],            # Array[String]: "tanner", "currier", "saddler", "cordwainer"
		"has_royal_patent": false,
		"royal_patent_id": 0,
		"forced_downstream_relocation": false,
		"effluent_violations_count": 0,
		"clean_lagoon_discharges": 0,
		"monopoly_breaches_count": 0,
		"under_tanned_cracks_count": 0,
		"scorched_cuir_count": 0,
		"hallmark_passed_count": 0,
		"hallmark_rejected_count": 0,
		"guild_prestige": 0,
		"gross_sales_cp": 0,
		"scrap_recovery_cp": 0,
		"guild_tax_paid_cp": 0,
		"municipal_fines_paid_cp": 0,
		"guild_fines_paid_cp": 0,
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


func get_batch(batch_id: int) -> Dictionary:
	if not batches.has(batch_id):
		return {}
	return (batches[batch_id] as Dictionary).duplicate(true)


func get_cuir_piece(cuir_id: int) -> Dictionary:
	if not cuir_pieces.has(cuir_id):
		return {}
	return (cuir_pieces[cuir_id] as Dictionary).duplicate(true)


func get_product(product_id: int) -> Dictionary:
	if not products.has(product_id):
		return {}
	return (products[product_id] as Dictionary).duplicate(true)


## Verifies exact `$i64` integer copper conservation across ALL slots + Treasuries + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current := 0
	var sum_gross := 0
	var sum_scrap := 0
	var sum_gtax := 0
	var sum_gfines := 0
	var sum_mfines := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current += int(st["coin_cp"])
		sum_gross += int(st["gross_sales_cp"])
		sum_scrap += int(st["scrap_recovery_cp"])
		sum_gtax += int(st["guild_tax_paid_cp"])
		sum_gfines += int(st["guild_fines_paid_cp"])
		sum_mfines += int(st["municipal_fines_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current + guild_treasury_cp + municipal_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_sales_cp + total_scrap_recovery_cp
	var drift_cp := lhs - rhs
	var ok := drift_cp == 0 \
		and (sum_gtax + sum_gfines) == guild_treasury_cp \
		and sum_mfines == municipal_treasury_cp \
		and sum_vendor == vendor_sink_cp \
		and sum_gross == total_gross_sales_cp \
		and sum_scrap == total_scrap_recovery_cp
	return {
		"ok": ok,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current,
		"guild_treasury_cp": guild_treasury_cp,
		"municipal_treasury_cp": municipal_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_sales_cp": total_gross_sales_cp,
		"total_scrap_recovery_cp": total_scrap_recovery_cp,
	}


# ===================================================================== CommandBus / CommandOps Dispatch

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
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var ledger: ItemLedger = ctx.get("ledger", null)
	var fauna_sim: FaunaEcologySim = ctx.get("fauna_sim", null)
	var forestry_sim: ForestryGlassworksSim = ctx.get("forestry_sim", null)
	var weather_sim: WeatherClimateSim = ctx.get("weather_sim", null)
	var armour_sys: M9ArmourMaterials = ctx.get("armour_sys", null)
	var stables_sim: StablesFalconrySim = ctx.get("stables_sim", null)
	var exped_sim: WildernessExpeditionSim = ctx.get("exped_sim", null)
	var mills_sim: HydropowerMillsSim = ctx.get("mills_sim", null)
	var med_sim: PlagueMedicineSim = ctx.get("med_sim", null)
	var trial_sim: TrialSim = ctx.get("trial_sim", null)
	var guild_sim: CraftGuildSim = ctx.get("guild_sim", null)

	match op:
		&"tannery_lay_bark_pit":
			return lay_bark_pit(
				player_slot,
				int(args["yard_index"]),
				String(args["hide_kind"]),
				int(args["tanning_months"]),
				bool(args["pit_hurdles_covered"]),
				bool(args["use_oak_tanbark"]),
				fauna_sim,
				forestry_sim,
				weather_sim,
				ledger
			)
		&"tannery_boil_cuir_bouilli":
			return boil_cuir_bouilli(
				player_slot,
				int(args["batch_id"]),
				int(args["cauldron_temp_dc"]),
				int(args["immersion_minutes"]),
				String(args["armour_form"]),
				armour_sys,
				ledger,
				bool(args.get("run_live_matter", true))
			)
		&"tannery_craft_saddlery_or_boots":
			return craft_saddlery_or_boots(
				player_slot,
				int(args["batch_id"]),
				String(args["craft_product"]),
				bool(args["gilded_emboss"]),
				int(args["target_ref_id"]),
				stables_sim,
				exped_sim,
				trial_sim,
				ledger
			)
		&"tannery_discharge_vat_effluent":
			return discharge_vat_effluent(
				player_slot,
				int(args["yard_index"]),
				String(args["river_siting"]),
				bool(args["use_settling_lagoon"]),
				int(args["effluent_barrels"]),
				mills_sim,
				med_sim,
				trial_sim,
				ledger,
				int(args.get("target_town_id", ctx.get("target_town_id", 0))),
				int(args.get("target_mill_id", ctx.get("target_mill_id", 0)))
			)
		&"tannery_inspect_guild_mark":
			return inspect_guild_mark(
				player_slot,
				String(args["target_kind"]),
				int(args["target_id"]),
				bool(args["request_royal_patent"]),
				int(args["guild_id"]),
				guild_sim,
				ledger
			)
		_:
			return {"ok": false, "error": "unknown_tannery_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle River-Town Tannery Yards & Guild Heraldry

func _seed_fallback_yards() -> void:
	yards.clear()
	const GUILD_CHARGES := [
		["Tanners & Bark-Pits Guild of %s", "oak", "per_pale"],
		["Royal Saddlers & Curriers of %s", "crown", "chevron"],
		["Worshipful Cordwainers of %s",    "lion", "quarterly"],
	]
	for i in FALLBACK_YARDS.size():
		var fy: Dictionary = FALLBACK_YARDS[i]
		var sid := int(fy["id"])
		var sname := String(fy["name"])
		var cult := String(fy["culture_id"])
		var gc: Array = GUILD_CHARGES[i % GUILD_CHARGES.size()]
		var arms := HeraldryGenerator.generate_arms(world_seed, sid * 29 + i + 1, cult, {
			"charge": String(gc[1]),
			"division": String(gc[2]),
		})
		yards.append({
			"yard_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"yard_name": String(gc[0]) % sname,
			"population": int(fy["pop"]),
			"chronicle_realm_id": int(fy["realm_id"]),
			"realm_name": String(fy["realm_name"]),
			"culture_id": cult,
			"basin_id": int(fy["basin_id"]),
			"town_well_mile": int(fy["town_well_mile"]),
			"upstream_mile": int(fy["upstream_mile"]),
			"downstream_mile": int(fy["downstream_mile"]),
			"guild_tax_bp": 650 + (i * 50),
			"guild_arms": arms,
			"guild_blazon": String(arms.get("blazon", "")),
			"guild_arms_digest": HeraldryGenerator.arms_digest(arms),
			"river_taint_bp": 0,
		})
	chronicle_meta["yard_count"] = yards.size()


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

	var realms_by_id: Dictionary = {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					realms_by_id[int((rv as Dictionary).get("id", 0))] = rv as Dictionary

	const GUILDS := [
		["Riverside Bark-Tannery of %s",    "oak",   "per_pale"],
		["Royal Saddlers' Guildhall of %s", "crown", "chevron"],
		["Master Cordwainers' Row of %s",   "lion",  "quarterly"],
		["Curriers' Wax-House of %s",       "anvil", "bend"],
	]

	yards.clear()
	for i in raw_setls.size():
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 9201 + i))
		var sname := String(sd.get("name", "Riverford %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Riverford %d" % (i + 1)
		var pop := maxi(80, int(sd.get("population", 320)))
		var realm_id := int(sd.get("owner", 0))
		var realm_name := "Crown Realm"
		if realms_by_id.has(realm_id):
			realm_name = String((realms_by_id[realm_id] as Dictionary).get("name", realm_name))

		var culture_id := "hearthfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				culture_id = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var gd: Array = GUILDS[i % GUILDS.size()]
		var arms := HeraldryGenerator.generate_arms(
			world_seed,
			sid ^ (realm_id * 37 + i + 1),
			culture_id,
			{"charge": String(gd[1]), "division": String(gd[2])}
		)
		var tax_var := RealmRng.draw_int_range(world_seed, sid ^ realm_id, RealmRng.STREAM_POL_ADMIN, 861, i, 0, 250)
		yards.append({
			"yard_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"yard_name": String(gd[0]) % sname,
			"population": pop,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"basin_id": (i % 3) + 1,
			"town_well_mile": 3,
			"upstream_mile": 1,
			"downstream_mile": 5,
			"guild_tax_bp": 600 + tax_var,
			"guild_arms": arms,
			"guild_blazon": String(arms.get("blazon", "")),
			"guild_arms_digest": HeraldryGenerator.arms_digest(arms),
			"river_taint_bp": 0,
		})

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"yard_count": yards.size(),
	}
	return {
		"ok": true,
		"yard_count": yards.size(),
		"chronicle_state_hash": c_hash,
		"yards": yards.duplicate(true),
	}


# ===================================================================== 2. Multi-Stage Bark-Tanning & Currying Pipeline

## Consumes 1 raw hide from `player_slot`'s `ItemLedger` commodities (credited by live `FaunaEcologySim`).
func _consume_ledger_raw_hide(ledger: ItemLedger, player_slot: int) -> Dictionary:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return {"consumed": false, "quality_band": "common"}
	var ldst := ledger.slot_state(player_slot)
	var comms: Dictionary = ldst.get("commodities", {})
	var keys := _sorted_str_keys(comms)
	for sk: String in keys:
		var rec: Dictionary = comms[sk]
		if String(rec.get("id", "")) == "hide.raw" and int(rec.get("count", 0)) > 0:
			var qband := String(rec.get("quality_band", "common"))
			rec["count"] = int(rec["count"]) - 1
			if int(rec["count"]) <= 0:
				comms.erase(sk)
			ledger._recompute_encumbrance(ldst)
			return {"consumed": true, "quality_band": qband, "stack_key": sk}
	return {"consumed": false, "quality_band": "common"}


## Command 1: `tannery_lay_bark_pit`
## Multi-Stage Pipeline: Raw Hide Intake (`FaunaEcologySim`) -> Lime Unhairing Vat -> Bating/Puering Tub ->
## Oak-Tanbark Layaway Pits (`ForestryGlassworksSim` oak bark & potash!) -> Currier's Tallow-Stuffing & Sleeking!
## Winter frost (`WeatherClimateSim` < 0°C) slows uncovered pits by exact `-40%` (`-4000 bp`) unless thatched
## pit-hurdles cover them! Short-tanning (< 6 effective months) yields brittle `under_tanned_crack` leather!
@warning_ignore("integer_division")
func lay_bark_pit(
	player_slot: int,
	yard_index: int,
	hide_kind: String,
	tanning_months: int,
	pit_hurdles_covered: bool,
	use_oak_tanbark: bool,
	fauna_sim: FaunaEcologySim = null,
	forestry_sim: ForestryGlassworksSim = null,
	weather_sim: WeatherClimateSim = null,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if yards.is_empty() or yard_index < 0 or yard_index >= yards.size():
		return {"ok": false, "error": "invalid_yard_index"}
	var hkind := hide_kind.strip_edges().to_lower()
	if not HIDE_SPECS.has(hkind):
		return {"ok": false, "error": "unknown_hide_kind"}
	if tanning_months < 1 or tanning_months > 24:
		return {"ok": false, "error": "invalid_tanning_months"}

	var hspec: Dictionary = HIDE_SPECS[hkind]
	var st: Dictionary = slots[player_slot]
	var yd: Dictionary = yards[yard_index]
	var y_sid := int(yd["chronicle_settlement_id"])

	# 1. Live `FaunaEcologySim` + `ItemLedger` Raw Hide Intake!
	var hide_source := "butcher_market"
	var hide_cost := int(hspec["raw_cost_cp"])
	var hide_quality_bonus_bp := 0
	var fauna_species_match := String(hspec["fauna_species"])
	var consumed_hide := _consume_ledger_raw_hide(ledger, player_slot)
	if bool(consumed_hide["consumed"]):
		hide_source = "fauna_ecology_sim"
		hide_cost = 0   # Own hunted hide from FaunaEcologySim saves raw hide vendor fee!
		hide_quality_bonus_bp = 450 if String(consumed_hide["quality_band"]) == "prime" else 200
	elif fauna_sim != null and fauna_sim.is_slot_active(player_slot) and fauna_species_match != "":
		var fst := fauna_sim.get_slot_state(player_slot)
		if int(fst.get("total_materials_harvested", 0)) > 0:
			hide_source = "fauna_ecology_sim"
			hide_cost = 0
			hide_quality_bonus_bp = 300

	# 2. Live `ForestryGlassworksSim` Oak Tanbark & Alkali Potash/Lime Intake!
	var bark_source := "market_tanbark"
	var bark_cost := int(hspec["bark_cost_cp"]) if use_oak_tanbark else 20
	var lime_source := "market_quicklime"
	var lime_cost := int(hspec["lime_cost_cp"])
	var forestry_bark_tons_used := 0
	var forestry_potash_used := 0
	if forestry_sim != null and forestry_sim.is_slot_active(player_slot):
		var for_st: Dictionary = forestry_sim.slots[player_slot]
		if use_oak_tanbark and int(for_st.get("oak_timber_tons", 0)) >= 1:
			for_st["oak_timber_tons"] = int(for_st["oak_timber_tons"]) - 1
			forestry_bark_tons_used = 1
			bark_source = "forestry_glassworks_sim"
			bark_cost = 0   # Stripped oak tanbark directly from own ForestryGlassworksSim coppice!
		if int(for_st.get("potash_stock", 0)) >= 1:
			for_st["potash_stock"] = int(for_st["potash_stock"]) - 1
			forestry_potash_used = 1
			lime_source = "forestry_glassworks_potash"
			lime_cost = 0   # Wood-ash potash/alkali unhairing liquor from ForestryGlassworksSim clamp!

	var hurdle_cost := PIT_HURDLE_COST_CP if pit_hurdles_covered else 0
	var total_cost_cp := hide_cost + bark_cost + lime_cost + hurdle_cost
	if int(st["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost_cp, "available_cp": int(st["coin_cp"])}

	# 3. Live `WeatherClimateSim` Winter Frost Pit-Freezing Check (`-40%` slowdown if uncovered < 0°C!)
	var ambient_temp_dc := 140
	var weather_state := "clear"
	var weather_season := "Spring"
	if weather_sim != null:
		var wsnap := weather_sim.get_snapshot()
		ambient_temp_dc = int(wsnap.get("ambient_temp_dc", 140))
		weather_state = String(wsnap.get("weather_state", "clear"))
		weather_season = String(wsnap.get("season", "Spring"))

	var sub_zero_frost := (ambient_temp_dc < WINTER_FROST_TEMP_DC) or (weather_state == "blizzard")
	var frost_slowed := sub_zero_frost and (not pit_hurdles_covered)
	var pit_cure_rate_bp := (BPS_MAX - WINTER_FROST_SLOWDOWN_BP) if frost_slowed else BPS_MAX
	var effective_months := (tanning_months * pit_cure_rate_bp) / BPS_MAX

	# 4. Evaluate Multi-Stage Tannin Penetration & Rushed Short-Tanning Crack Defect!
	var finished_grade := String(hspec["oak_grade"])
	if (not use_oak_tanbark) and hspec.has("alum_grade"):
		finished_grade = String(hspec["alum_grade"])

	var under_tanned_crack := false
	var tannin_penetration_bp := 0
	var suppleness_bp := 0
	var leather_status := "guild_cured_sound"

	if use_oak_tanbark:
		# Oak-tanbark requires >= 6 effective months minimum and reaches peak at 12 months!
		tannin_penetration_bp = clampi((effective_months * BPS_MAX) / FULL_BARK_TANNING_MONTHS + hide_quality_bonus_bp, 1200, 9950)
		if effective_months < MIN_SAFE_TANNING_MONTHS:
			under_tanned_crack = true
			leather_status = "under_tanned_crack"
			suppleness_bp = clampi(2400 + effective_months * 400, 1800, 4400)
		else:
			suppleness_bp = clampi(7600 + (effective_months - MIN_SAFE_TANNING_MONTHS) * 320 + hide_quality_bonus_bp, 7600, 9900)
			if effective_months >= FULL_BARK_TANNING_MONTHS:
				tannin_penetration_bp = clampi(9500 + hide_quality_bonus_bp, 9500, 9950)
	else:
		# Alumed tawing (for supple white kidskin falconry gauntlets): faster mineral cure (`>= 3` months)
		tannin_penetration_bp = clampi((effective_months * BPS_MAX) / 6 + hide_quality_bonus_bp, 2500, 9600)
		if effective_months < 3:
			under_tanned_crack = true
			leather_status = "under_tanned_crack"
			suppleness_bp = 3200
		else:
			suppleness_bp = clampi(8600 + hide_quality_bonus_bp, 8600, 9800)

	# Pay vendor costs -> vendor_sink_cp (`0 cp` drift!)
	st["coin_cp"] = int(st["coin_cp"]) - total_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost_cp
	vendor_sink_cp += total_cost_cp
	_sync_ledger_coin_delta(ledger, player_slot, -total_cost_cp)

	_mark_practiced_trade(st, "tanner")
	if not under_tanned_crack:
		_mark_practiced_trade(st, "currier")
	else:
		st["under_tanned_cracks_count"] = int(st["under_tanned_cracks_count"]) + 1

	current_tick += tanning_months * TICKS_PER_MONTH
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var bid := _alloc_batch_id(player_slot, y_sid)
	var stages: Array[String] = [
		"raw_hide_intake",
		"lime_unhairing_vat",
		"bating_puering_tub",
		"oak_tanbark_layaway_pit" if use_oak_tanbark else "alum_salt_egg_tawing_tub",
		"currier_tallow_stuffing_sleeking",
	]
	var rec := {
		"batch_id": bid,
		"owner_slot": player_slot,
		"owner_name": String(st["name"]),
		"yard_index": yard_index,
		"chronicle_settlement_id": y_sid,
		"settlement_name": String(yd["settlement_name"]),
		"yard_name": String(yd["yard_name"]),
		"hide_kind": hkind,
		"hide_label": String(hspec["label"]),
		"hide_source": hide_source,
		"bark_source": bark_source,
		"lime_source": lime_source,
		"forestry_bark_tons_used": forestry_bark_tons_used,
		"forestry_potash_used": forestry_potash_used,
		"use_oak_tanbark": use_oak_tanbark,
		"pipeline_stages": stages,
		"finished_grade": finished_grade,
		"tanning_months_nominal": tanning_months,
		"effective_months": effective_months,
		"ambient_temp_dc": ambient_temp_dc,
		"weather_state": weather_state,
		"weather_season": weather_season,
		"sub_zero_frost": sub_zero_frost,
		"pit_hurdles_covered": pit_hurdles_covered,
		"frost_slowed": frost_slowed,
		"pit_cure_rate_bp": pit_cure_rate_bp,
		"tannin_penetration_bp": tannin_penetration_bp,
		"suppleness_bp": suppleness_bp,
		"thickness_mm_d": int(hspec["thickness_mm_d"]),
		"base_rigidity_bp": int(hspec["base_rigidity_bp"]),
		"under_tanned_crack": under_tanned_crack,
		"leather_status": leather_status,
		"hallmark_inspected": false,
		"hallmark_passed": false,
		"hallmark_code": "",
		"consumed_by_id": 0,
		"cost_cp": total_cost_cp,
		"completed_tick": current_tick,
		"completed_year": current_year,
	}
	batches[bid] = rec
	(st["owned_batch_ids"] as Array).append(bid)

	if under_tanned_crack:
		var umsg := "UNDER-TANNED CRACK! %s pulled after only %d effective mo (rate %d%%, frost=%s) — raw white core will split on campaign!" % [
			String(hspec["label"]), effective_months, pit_cure_rate_bp / 100, str(frost_slowed)
		]
		_push_tannery_notice(player_slot, "deed.Accuse", y_sid, umsg, 0.78, true)
		_record_incident(player_slot, bid, "under_tanned_crack", effective_months, umsg)
	else:
		var ok_msg := "Curried %s -> %s (%d eff mo, tannin %d.%02d%%, hide=%s, bark=%s, hurdles=%s)." % [
			String(hspec["label"]), finished_grade, effective_months,
			tannin_penetration_bp / 100, tannin_penetration_bp % 100,
			hide_source, bark_source, str(pit_hurdles_covered)
		]
		_push_tannery_notice(player_slot, "deed.Build", y_sid, ok_msg, 0.65, false)

	_log_command(player_slot, &"tannery_lay_bark_pit", bid,
		"Laid %s -> %s (nom=%dmo eff=%dmo rate=%dbp status=%s)" % [
			hkind, finished_grade, tanning_months, effective_months, pit_cure_rate_bp, leather_status
		])

	return {
		"ok": true,
		"batch_id": bid,
		"hide_kind": hkind,
		"finished_grade": finished_grade,
		"hide_source": hide_source,
		"bark_source": bark_source,
		"lime_source": lime_source,
		"cost_cp": total_cost_cp,
		"tanning_months_nominal": tanning_months,
		"effective_months": effective_months,
		"sub_zero_frost": sub_zero_frost,
		"pit_hurdles_covered": pit_hurdles_covered,
		"frost_slowed": frost_slowed,
		"pit_cure_rate_bp": pit_cure_rate_bp,
		"tannin_penetration_bp": tannin_penetration_bp,
		"suppleness_bp": suppleness_bp,
		"under_tanned_crack": under_tanned_crack,
		"leather_status": leather_status,
		"batch": rec.duplicate(true),
	}


# ===================================================================== 3. Live C++ MatterSim Cuir-Bouilli Wax-Boiling & M9ArmourMaterials

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Pure fixed-point Cuir-Bouilli Wax-Bath Thermal Curve Sampler (`50°C .. 200°C`) for Panel 4 Ledger Chart!
## Highlights controlled `85°C–110°C` hardened armour rigidity peak (`95%` @ `95°C`) vs `>= 160°C`
## live C++ `MatterSim` scorched-brittle char collapse (`0%` armour utility)!
@warning_ignore("integer_division")
static func sample_cuir_bouilli_thermal_curve() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t_c in range(50, 201, 10):
		var t_dc := t_c * 10
		var rigidity_bp := 0
		var utility_bp := 0
		var scorch_risk_bp := 0
		var zone := "underheated_soft"
		if t_c < 85:
			rigidity_bp = clampi(2800 + (t_c - 50) * 110, 2800, 6800)
			utility_bp = clampi(3200 + (t_c - 50) * 115, 3200, 7200)
			scorch_risk_bp = 100
			zone = "underheated_soft"
		elif t_c <= 110:
			var dev := absi(t_c - 95)
			rigidity_bp = clampi(9600 - dev * 30, 9100, 9600)
			utility_bp = clampi(9500 - dev * 35, 8950, 9500)
			scorch_risk_bp = 200
			zone = "cuir_bouilli_optimal"
		elif t_c < 160:
			var over := t_c - 110
			rigidity_bp = clampi(9100 - over * 95, 4200, 9100)
			utility_bp = clampi(8900 - over * 130, 2200, 8900)
			scorch_risk_bp = clampi(500 + over * 170, 500, 9000)
			zone = "overheated_degrading"
		else:
			rigidity_bp = 800
			utility_bp = 0
			scorch_risk_bp = 10000
			zone = "cuir_scorched_brittle"
		out.append({
			"temp_c": t_c,
			"temp_dc": t_dc,
			"rigidity_bp": rigidity_bp,
			"armour_utility_bp": utility_bp,
			"scorch_risk_bp": scorch_risk_bp,
			"zone": zone,
		})
	return out


## Runs a LIVE C++ `MatterSim` Beeswax-and-Pine-Resin Cuir-Bouilli Cauldron Thermal Probe!
##   - Builds stone hearth + copper cauldron holding `tallow` wax-resin bath (melts at `45°C` into
##     molten `lamp_oil` bath) + submerged oak-tanned `leather` armour plate.
##   - Local probe calibration sets leather collagen scorch/char threshold at `160.0°C` (`burn_into = "char"`).
##   - At `85.0°C–110.0°C`: tallow melts into molten wax bath, impregnating leather with `0` `char` cells ->
##     high-rigidity hardened Cuir-Bouilli!
##   - At `>= 160.0°C`: live C++ `MatterSim` physically scorches leather into `char` (`char_cells > 0`) +
##     `smoke` -> `cuir_scorched_brittle = true`, zero armour utility!
@warning_ignore("integer_division")
static func run_cuir_bouilli_matter_probe(cauldron_temp_dc: int, immersion_minutes: int = 18) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 10, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	# Local cuir-bouilli cauldron physics calibration (never touches repo data files):
	if reg.rows.has("leather"):
		var lr: Dictionary = reg.rows["leather"]
		lr["ignite"] = 158.0
		lr["fuel"] = 0.20
		lr["burn_temp"] = 360.0
		lr["burn_into"] = "char"
		lr["flame"] = "fire"
		lr["smoke"] = "smoke"
		lr["smoke_rate"] = 0.75
		lr["heat_capacity"] = 1.4
		lr["conductivity"] = 0.40
	if reg.rows.has("tallow"):
		var tr: Dictionary = reg.rows["tallow"]
		tr["melt"] = 45.0
		tr["melt_into"] = "lamp_oil"
		tr["ignite"] = 210.0
	if reg.rows.has("lamp_oil"):
		var lo: Dictionary = reg.rows["lamp_oil"]
		lo["ignite"] = 215.0
		lo["boil"] = 320.0
		lo["heat_capacity"] = 2.0
		lo["conductivity"] = 0.40

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 20.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 5.0), 30.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_copper := int(mids.get("copper", mids.get("iron", 7)))
	var id_tallow := int(mids.get("tallow", 0))
	var id_oil := int(mids.get("lamp_oil", 0))
	var id_leather := int(mids.get("leather", mids.get("wood", 4)))
	var id_char := int(mids.get("char", 17))
	var id_smoke := int(mids.get("smoke", 16))
	var id_fire := int(mids.get("fire", 15))

	# Stone hearth floor (y = 0..1) + Copper beeswax cauldron walls (x = 2..11, y = 2..6, z = 2..7)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(13, 1, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 2), Vector3i(11, 6, 2), id_copper, true)
	msim.call(&"paint_box", Vector3i(2, 2, 7), Vector3i(11, 6, 7), id_copper, true)
	msim.call(&"paint_box", Vector3i(2, 2, 3), Vector3i(2, 6, 6), id_copper, true)
	msim.call(&"paint_box", Vector3i(11, 2, 3), Vector3i(11, 6, 6), id_copper, true)
	msim.call(&"paint_box", Vector3i(3, 2, 3), Vector3i(10, 2, 6), id_copper, true)

	var target_c := clampf(float(cauldron_temp_dc) / 10.0, 30.0, 260.0)

	# Fill cauldron bath with solid beeswax/tallow (`id_tallow`, melts >= 45°C into molten `lamp_oil`!)
	# and submerge oak-tanned leather cuirass blank (`x = 5..8, y = 4..5, z = 4..5`)!
	var wax_seed_id := id_tallow if id_tallow > 0 else id_oil
	for x in range(3, 11):
		for y in range(3, 6):
			for z in range(3, 7):
				var is_leather := (x >= 5 and x <= 8 and y >= 4 and y <= 5 and z >= 4 and z <= 5)
				if is_leather:
					msim.call(&"set_cell", Vector3i(x, y, z), id_leather, true)
					msim.call(&"set_temperature", Vector3i(x, y, z), target_c)
				else:
					if wax_seed_id > 0:
						msim.call(&"set_cell", Vector3i(x, y, z), wax_seed_id, false)
					msim.call(&"set_temperature", Vector3i(x, y, z), target_c)

	# Overheated cauldron (>= 160°C) places roaring hearth flare directly beneath/around overheated leather!
	if cauldron_temp_dc >= CUIR_SCORCH_MIN_DC and id_fire > 0:
		msim.call(&"paint_box", Vector3i(5, 6, 4), Vector3i(8, 6, 5), id_fire, false)

	var steps := clampi(8 + (immersion_minutes / 3), 10, 18)
	var peak_c := 0.0
	var molten_wax_cells := 0
	var intact_leather_cells := 0
	var char_cells := 0
	var smoke_cells := 0
	var fire_cells := 0

	for _s in range(steps):
		# Hold cauldron floor & molten bath at controlled hearth temperature
		for x in range(3, 11):
			for z in range(3, 7):
				msim.call(&"set_temperature", Vector3i(x, 2, z), target_c)
				msim.call(&"set_temperature", Vector3i(x, 3, z), target_c)
		if cauldron_temp_dc >= CUIR_SCORCH_MIN_DC:
			for x in range(5, 9):
				for z in range(4, 6):
					msim.call(&"set_temperature", Vector3i(x, 4, z), maxf(target_c, 195.0))
					msim.call(&"set_temperature", Vector3i(x, 5, z), maxf(target_c, 195.0))
		msim.call(&"step", 0.05)

		var step_molten := 0
		var step_leather := 0
		var step_char := 0
		var step_smoke := 0
		var step_fire := 0
		for x in range(3, 11):
			for y in range(3, 9):
				for z in range(3, 7):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_oil:
						step_molten += 1
					elif mid == id_leather:
						step_leather += 1
					elif mid == id_char:
						step_char += 1
					elif mid == id_smoke:
						step_smoke += 1
					elif mid == id_fire:
						step_fire += 1
					if x >= 5 and x <= 8 and y >= 4 and y <= 5 and (z == 4 or z == 5):
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc) and tc > peak_c:
							peak_c = tc
		molten_wax_cells = maxi(molten_wax_cells, step_molten)
		intact_leather_cells = step_leather
		char_cells = maxi(char_cells, step_char)
		smoke_cells = maxi(smoke_cells, step_smoke)
		fire_cells = maxi(fire_cells, step_fire)

	var peak_dc := int(round(peak_c * 10.0))
	var scorched_in_matter := (cauldron_temp_dc >= CUIR_SCORCH_MIN_DC) and (char_cells > 0 or fire_cells > 0 or smoke_cells > 0 or intact_leather_cells < 16)
	var optimal_hardened := (not scorched_in_matter) \
		and (cauldron_temp_dc >= CUIR_WAX_MIN_DC and cauldron_temp_dc <= CUIR_WAX_MAX_DC) \
		and (molten_wax_cells > 0) \
		and (char_cells == 0) \
		and (intact_leather_cells == 16)

	return {
		"ok": true,
		"cauldron_temp_dc": cauldron_temp_dc,
		"immersion_minutes": immersion_minutes,
		"peak_temp_dc": peak_dc,
		"molten_wax_cells": molten_wax_cells,
		"intact_leather_cells": intact_leather_cells,
		"char_cells": char_cells,
		"smoke_cells": smoke_cells,
		"fire_cells": fire_cells,
		"is_cuir_scorched_brittle": scorched_in_matter,
		"is_optimal_cuir_bouilli": optimal_hardened,
	}


## Command 2: `tannery_boil_cuir_bouilli`
## Wax-boils shaped oak-tanned leather in a live C++ `MatterSim` beeswax-and-pine-resin cauldron,
## then evaluates real cut/pierce protection & mass comparison directly against `M9ArmourMaterials`!
@warning_ignore("integer_division")
func boil_cuir_bouilli(
	player_slot: int,
	batch_id: int,
	cauldron_temp_dc: int,
	immersion_minutes: int,
	armour_form: String,
	armour_sys: M9ArmourMaterials = null,
	ledger: ItemLedger = null,
	run_live_matter: bool = true
) -> Dictionary:
	var auth := _require_batch_owner(player_slot, batch_id)
	if not bool(auth["ok"]):
		return auth
	var form := armour_form.strip_edges().to_lower()
	if not ARMOUR_FORM_SPECS.has(form):
		return {"ok": false, "error": "unknown_armour_form"}
	if cauldron_temp_dc < 300 or cauldron_temp_dc > 2600:
		return {"ok": false, "error": "invalid_cauldron_temp"}
	if immersion_minutes < 3 or immersion_minutes > 60:
		return {"ok": false, "error": "invalid_immersion_minutes"}

	var b: Dictionary = batches[batch_id]
	if bool(b["under_tanned_crack"]):
		return {"ok": false, "error": "cannot_boil_under_tanned_crack", "batch_id": batch_id}
	if int(b["consumed_by_id"]) != 0:
		return {"ok": false, "error": "batch_already_consumed"}

	var st: Dictionary = slots[player_slot]
	if int(st["coin_cp"]) < CUIR_BOIL_FUEL_WAX_CP:
		return {"ok": false, "error": "insufficient_coin", "required_cp": CUIR_BOIL_FUEL_WAX_CP}

	# Pay beeswax, pine-resin & hearth fuel cost -> vendor_sink_cp (`0 cp` drift!)
	st["coin_cp"] = int(st["coin_cp"]) - CUIR_BOIL_FUEL_WAX_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + CUIR_BOIL_FUEL_WAX_CP
	vendor_sink_cp += CUIR_BOIL_FUEL_WAX_CP
	_sync_ledger_coin_delta(ledger, player_slot, -CUIR_BOIL_FUEL_WAX_CP)
	_mark_practiced_trade(st, "currier")

	var probe := {}
	if run_live_matter:
		probe = run_cuir_bouilli_matter_probe(cauldron_temp_dc, immersion_minutes)
		if not bool(probe.get("ok", false)):
			return probe
	else:
		var syn_scorch := cauldron_temp_dc >= CUIR_SCORCH_MIN_DC
		probe = {
			"ok": true,
			"cauldron_temp_dc": cauldron_temp_dc,
			"immersion_minutes": immersion_minutes,
			"peak_temp_dc": cauldron_temp_dc,
			"molten_wax_cells": 24,
			"intact_leather_cells": 0 if syn_scorch else 16,
			"char_cells": 12 if syn_scorch else 0,
			"smoke_cells": 6 if syn_scorch else 0,
			"fire_cells": 4 if syn_scorch else 0,
			"is_cuir_scorched_brittle": syn_scorch,
			"is_optimal_cuir_bouilli": (not syn_scorch) and cauldron_temp_dc >= CUIR_WAX_MIN_DC and cauldron_temp_dc <= CUIR_WAX_MAX_DC,
		}

	var fspec: Dictionary = ARMOUR_FORM_SPECS[form]
	var y_sid := int(b["chronicle_settlement_id"])
	var cid := _alloc_cuir_id(player_slot, batch_id)
	b["consumed_by_id"] = cid
	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var scorched := bool(probe.get("is_cuir_scorched_brittle", false)) or (cauldron_temp_dc >= CUIR_SCORCH_MIN_DC)

	# Case A: Overheated >= 160°C -> Live C++ MatterSim Scorch/Char (`cuir_scorched_brittle = true`, ZERO armour utility!)
	if scorched:
		st["scorched_cuir_count"] = int(st["scorched_cuir_count"]) + 1
		st["coin_cp"] = int(st["coin_cp"]) + SCRAP_RECOVERY_CP
		st["scrap_recovery_cp"] = int(st["scrap_recovery_cp"]) + SCRAP_RECOVERY_CP
		total_scrap_recovery_cp += SCRAP_RECOVERY_CP
		_sync_ledger_coin_delta(ledger, player_slot, SCRAP_RECOVERY_CP)

		var s_rec := {
			"cuir_id": cid,
			"batch_id": batch_id,
			"owner_slot": player_slot,
			"owner_name": String(st["name"]),
			"yard_index": int(b["yard_index"]),
			"chronicle_settlement_id": y_sid,
			"settlement_name": String(b["settlement_name"]),
			"armour_form": form,
			"form_label": String(fspec["label"]),
			"cauldron_temp_dc": cauldron_temp_dc,
			"immersion_minutes": immersion_minutes,
			"cuir_status": "cuir_scorched_brittle",
			"cuir_scorched_brittle": true,
			"rigidity_bp": 600,
			"armour_utility_bp": 0,
			"m9_cut_red_bp": 0,
			"m9_pierce_red_bp": 0,
			"m9_raw_leather_cut_bp": 0,
			"m9_plate_cut_bp": 0,
			"weight_vs_plate_bp": int(fspec["weight_vs_plate_bp"]),
			"matter_char_cells": int(probe.get("char_cells", 0)),
			"matter_molten_wax_cells": int(probe.get("molten_wax_cells", 0)),
			"matter_peak_temp_dc": int(probe.get("peak_temp_dc", cauldron_temp_dc)),
			"ledger_item_id": 0,
			"promoted": false,
			"hallmark_passed": false,
			"hallmark_code": "",
			"boiled_tick": current_tick,
		}
		cuir_pieces[cid] = s_rec
		(st["owned_cuir_ids"] as Array).append(cid)

		var smsg := "CUIR SCORCHED BRITTLE! Overheated %d.%d°C cauldron charred %s (%d MatterSim char cells, 0%% armour utility, +%d cp trimmings)." % [
			cauldron_temp_dc / 10, absi(cauldron_temp_dc % 10), String(fspec["label"]),
			int(probe.get("char_cells", 0)), SCRAP_RECOVERY_CP
		]
		_push_tannery_notice(player_slot, "deed.Accuse", y_sid, smsg, 0.88, true)
		_record_incident(player_slot, cid, "cuir_scorched_brittle", int(probe.get("char_cells", 0)), smsg)
		_log_command(player_slot, &"tannery_boil_cuir_bouilli", cid,
			"SCORCHED_BRITTLE %d.%d°C char=%d utility=0" % [cauldron_temp_dc / 10, absi(cauldron_temp_dc % 10), int(probe.get("char_cells", 0))])

		return {
			"ok": false,
			"error": "cuir_scorched_brittle",
			"cuir_id": cid,
			"cuir_status": "cuir_scorched_brittle",
			"cuir_scorched_brittle": true,
			"armour_utility_bp": 0,
			"rigidity_bp": 600,
			"scrap_recovered_cp": SCRAP_RECOVERY_CP,
			"matter_probe": probe,
			"cuir": s_rec.duplicate(true),
		}

	# Case B: Controlled 85–110°C Cuir-Bouilli Wax-Hardening vs Underheated/Over-Warm!
	var optimal := (cauldron_temp_dc >= CUIR_WAX_MIN_DC and cauldron_temp_dc <= CUIR_WAX_MAX_DC)
	var cuir_status := "cuir_bouilli_hardened" if optimal else ("underheated_soft_wax" if cauldron_temp_dc < CUIR_WAX_MIN_DC else "overwarm_weakened")
	var dev_c := absi(cauldron_temp_dc - CUIR_WAX_IDEAL_DC) / 10
	var rigidity_bp := clampi(9500 - dev_c * 35, 9000, 9650) if optimal else clampi(5200 - dev_c * 25, 3400, 6600)
	var utility_bp := clampi(9400 - dev_c * 40, 8800, 9600) if optimal else clampi(4800, 3000, 6200)

	# Live `M9ArmourMaterials` Cut/Pierce Mitigation & Mass Comparison against Raw Leather & Steel Plate!
	var am: M9ArmourMaterials = armour_sys if armour_sys != null else M9ArmourMaterials.new()
	var s_cuir := clampi(180 + (player_slot % 20), 0, MAX_SLOT)
	var s_raw := clampi(200 + (player_slot % 20), 0, MAX_SLOT)
	var s_plate := clampi(220 + (player_slot % 20), 0, MAX_SLOT)
	for sl_t: int in [s_cuir, s_raw, s_plate]:
		if not am.has_slot(sl_t):
			am.register_slot(sl_t)

	var body_slot := String(fspec["m9_body_slot"])
	var m9_con := String(fspec["m9_construction"])
	var m9_cond := 1.0 if optimal else 0.62
	var eq_cuir := am.equip_piece(s_cuir, body_slot, m9_con, "boiled_leather", {
		"coverage": 0.94, "condition": m9_cond, "treatments": ["treat.waxed"],
	})
	am.equip_piece(s_raw, body_slot, "con.leather", "leather", {"coverage": 0.94, "condition": 1.0})
	am.equip_piece(s_plate, body_slot, "con.plate", "steel", {"coverage": 0.94, "condition": 1.0})

	var hit_cuir := am.mitigate_physical(s_cuir, body_slot, {"cut": 36.0, "pierce": 30.0, "crush": 14.0}, 0.15, false)
	var hit_raw := am.mitigate_physical(s_raw, body_slot, {"cut": 36.0, "pierce": 30.0, "crush": 14.0}, 0.15, false)
	var hit_plate := am.mitigate_physical(s_plate, body_slot, {"cut": 36.0, "pierce": 30.0, "crush": 14.0}, 0.15, false)

	var m9_cuir_cut_bp := int(round(float(((hit_cuir.get("by_type", {}) as Dictionary).get("cut", {}) as Dictionary).get("reduction", 0.0)) * 10000.0))
	var m9_cuir_pierce_bp := int(round(float(((hit_cuir.get("by_type", {}) as Dictionary).get("pierce", {}) as Dictionary).get("reduction", 0.0)) * 10000.0))
	var m9_raw_cut_bp := int(round(float(((hit_raw.get("by_type", {}) as Dictionary).get("cut", {}) as Dictionary).get("reduction", 0.0)) * 10000.0))
	var m9_raw_pierce_bp := int(round(float(((hit_raw.get("by_type", {}) as Dictionary).get("pierce", {}) as Dictionary).get("reduction", 0.0)) * 10000.0))
	var m9_plate_cut_bp := int(round(float(((hit_plate.get("by_type", {}) as Dictionary).get("cut", {}) as Dictionary).get("reduction", 0.0)) * 10000.0))
	var m9_plate_pierce_bp := int(round(float(((hit_plate.get("by_type", {}) as Dictionary).get("pierce", {}) as Dictionary).get("reduction", 0.0)) * 10000.0))
	var cuir_mat_res := am.resolve_material("boiled_leather")
	var frost_insul_bp := int(round(float((cuir_mat_res.get("matter_props", {}) as Dictionary).get("frost_insulation", 0.50)) * 10000.0))

	# Mint promoted `$i64` Cuir-Bouilli armour piece directly into `ItemLedger` if optimal!
	var ledger_item_id := 0
	var item_promoted := false
	var setl_name := String(b["settlement_name"])
	if optimal and ledger != null and ledger.is_slot_active(player_slot):
		var m_res := _mint_tannery_item_into_ledger(
			ledger, player_slot, st, setl_name,
			String(fspec["ledger_base"]),
			m9_con,
			"%s of %s" % [String(fspec["label"]), setl_name],
			String(fspec["promotion_reason"]),
			[{"material": "hide.tanned", "share": 1.0}],
			{
				"cuir_id": cid,
				"batch_id": batch_id,
				"armour_form": form,
				"cauldron_temp_dc": cauldron_temp_dc,
				"rigidity_bp": rigidity_bp,
				"weight_vs_plate_bp": int(fspec["weight_vs_plate_bp"]),
				"m9_cut_red_bp": m9_cuir_cut_bp,
				"m9_pierce_red_bp": m9_cuir_pierce_bp,
			}
		)
		if bool(m_res.get("ok", false)):
			ledger_item_id = int(m_res["item_id"])
			item_promoted = bool(m_res["promoted"])

	var rec := {
		"cuir_id": cid,
		"batch_id": batch_id,
		"owner_slot": player_slot,
		"owner_name": String(st["name"]),
		"yard_index": int(b["yard_index"]),
		"chronicle_settlement_id": y_sid,
		"settlement_name": setl_name,
		"armour_form": form,
		"form_label": String(fspec["label"]),
		"cauldron_temp_dc": cauldron_temp_dc,
		"immersion_minutes": immersion_minutes,
		"cuir_status": cuir_status,
		"cuir_scorched_brittle": false,
		"rigidity_bp": rigidity_bp,
		"armour_utility_bp": utility_bp,
		"m9_equip_ok": bool(eq_cuir.get("ok", false)),
		"m9_cut_red_bp": m9_cuir_cut_bp,
		"m9_pierce_red_bp": m9_cuir_pierce_bp,
		"m9_raw_leather_cut_bp": m9_raw_cut_bp,
		"m9_raw_leather_pierce_bp": m9_raw_pierce_bp,
		"m9_plate_cut_bp": m9_plate_cut_bp,
		"m9_plate_pierce_bp": m9_plate_pierce_bp,
		"frost_insulation_bp": frost_insul_bp,
		"weight_vs_plate_bp": int(fspec["weight_vs_plate_bp"]),
		"matter_char_cells": int(probe.get("char_cells", 0)),
		"matter_molten_wax_cells": int(probe.get("molten_wax_cells", 0)),
		"matter_peak_temp_dc": int(probe.get("peak_temp_dc", cauldron_temp_dc)),
		"ledger_item_id": ledger_item_id,
		"promoted": item_promoted,
		"hallmark_passed": false,
		"hallmark_code": "",
		"boiled_tick": current_tick,
	}
	cuir_pieces[cid] = rec
	(st["owned_cuir_ids"] as Array).append(cid)
	if optimal:
		st["guild_prestige"] = int(st["guild_prestige"]) + 50

	_push_tannery_notice(player_slot, "deed.Build", y_sid,
		"Wax-boiled %s at %d.%d°C -> %s (cut %d.%02d%%, pierce %d.%02d%% @ %d%% plate weight, 0 char)." % [
			String(fspec["label"]), cauldron_temp_dc / 10, absi(cauldron_temp_dc % 10),
			cuir_status, m9_cuir_cut_bp / 100, m9_cuir_cut_bp % 100,
			m9_cuir_pierce_bp / 100, m9_cuir_pierce_bp % 100,
			int(fspec["weight_vs_plate_bp"]) / 100
		], 0.78, optimal)
	_log_command(player_slot, &"tannery_boil_cuir_bouilli", cid,
		"Boiled %s @ %d.%d°C -> %s (cut=%dbp pierce=%dbp char=%d)" % [
			form, cauldron_temp_dc / 10, absi(cauldron_temp_dc % 10), cuir_status,
			m9_cuir_cut_bp, m9_cuir_pierce_bp, int(probe.get("char_cells", 0))
		])

	return {
		"ok": true,
		"cuir_id": cid,
		"cuir_status": cuir_status,
		"cuir_scorched_brittle": false,
		"rigidity_bp": rigidity_bp,
		"armour_utility_bp": utility_bp,
		"m9_equip_ok": bool(eq_cuir.get("ok", false)),
		"m9_cut_red_bp": m9_cuir_cut_bp,
		"m9_pierce_red_bp": m9_cuir_pierce_bp,
		"m9_raw_leather_cut_bp": m9_raw_cut_bp,
		"m9_raw_leather_pierce_bp": m9_raw_pierce_bp,
		"m9_plate_cut_bp": m9_plate_cut_bp,
		"m9_plate_pierce_bp": m9_plate_pierce_bp,
		"frost_insulation_bp": frost_insul_bp,
		"weight_vs_plate_bp": int(fspec["weight_vs_plate_bp"]),
		"ledger_item_id": ledger_item_id,
		"promoted": item_promoted,
		"matter_probe": probe,
		"cuir": rec.duplicate(true),
	}


# ===================================================================== 4. Royal Saddlers & Master Cordwainers (+ Guild Boundary Statute)

## Command 3: `tannery_craft_saddlery_or_boots`
## Crafts Royal Saddlers' High-Cantle War-Saddle (`StablesFalconrySim`: +22% shock retention, -30% galling)
## OR Master Cordwainers' Greased Expedition March-Boots (`WildernessExpeditionSim`: -35% foot attrition, +18% pace)
## OR Gilded Cordovan Court Slippers / Falconry Gauntlets (`$i64` `ItemLedger` promoted masterworks!).
## Enforces medieval Tanner vs Cordwainer Guild Boundary Statute (fining monopoly without Royal Patent!).
@warning_ignore("integer_division")
func craft_saddlery_or_boots(
	player_slot: int,
	batch_id: int,
	craft_product: String,
	gilded_emboss: bool,
	target_ref_id: int,
	stables_sim: StablesFalconrySim = null,
	exped_sim: WildernessExpeditionSim = null,
	trial_sim: TrialSim = null,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_batch_owner(player_slot, batch_id)
	if not bool(auth["ok"]):
		return auth
	var prod := craft_product.strip_edges().to_lower()
	if not PRODUCT_SPECS.has(prod):
		return {"ok": false, "error": "unknown_craft_product"}

	var b: Dictionary = batches[batch_id]
	if int(b["consumed_by_id"]) != 0:
		return {"ok": false, "error": "batch_already_consumed"}

	var pspec: Dictionary = PRODUCT_SPECS[prod]
	var st: Dictionary = slots[player_slot]
	var y_sid := int(b["chronicle_settlement_id"])
	var yd: Dictionary = yards[int(b["yard_index"])]

	# Reject / split rushed `under_tanned_crack` leather on campaign!
	if bool(b["under_tanned_crack"]):
		var smsg := "SPLIT ON CAMPAIGN! Attempted to craft %s from rushed under-tanned leather — seams tore open!" % String(pspec["label"])
		_push_tannery_notice(player_slot, "deed.Accuse", y_sid, smsg, 0.80, true)
		_record_incident(player_slot, batch_id, "under_tanned_crack_split", int(b["effective_months"]), smsg)
		return {
			"ok": false,
			"error": "under_tanned_crack_split",
			"splits_on_campaign": true,
			"batch_id": batch_id,
			"effective_months": int(b["effective_months"]),
		}

	var craft_cost := int(pspec["craft_cost_cp"]) + (GILDED_EMBOSS_COST_CP if gilded_emboss else 0)
	if int(st["coin_cp"]) < craft_cost:
		return {"ok": false, "error": "insufficient_coin", "required_cp": craft_cost, "available_cp": int(st["coin_cp"])}

	# Pay leatherworking/gilding materials -> vendor_sink_cp (`0 cp` drift!)
	st["coin_cp"] = int(st["coin_cp"]) - craft_cost
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + craft_cost
	vendor_sink_cp += craft_cost
	_sync_ledger_coin_delta(ledger, player_slot, -craft_cost)

	var trade := String(pspec["guild_trade"])
	var practiced: Array = st["practiced_trades"]
	var had_tanned := ("tanner" in practiced)
	_mark_practiced_trade(st, trade)

	# Medieval Tanner vs Currier vs Cordwainer Guild Boundary Statute Check!
	var monopoly_breached := false
	var monopoly_exempt_by_patent := false
	var monopoly_fine_cp := 0
	var monopoly_trial_verdict := ""
	if had_tanned and trade == "cordwainer":
		if bool(st["has_royal_patent"]):
			monopoly_exempt_by_patent = true
		else:
			monopoly_breached = true
			st["monopoly_breaches_count"] = int(st["monopoly_breaches_count"]) + 1
			monopoly_fine_cp = mini(GUILD_MONOPOLY_FINE_CP, int(st["coin_cp"]))
			st["coin_cp"] = int(st["coin_cp"]) - monopoly_fine_cp
			st["guild_fines_paid_cp"] = int(st["guild_fines_paid_cp"]) + monopoly_fine_cp
			guild_treasury_cp += monopoly_fine_cp
			_sync_ledger_coin_delta(ledger, player_slot, -monopoly_fine_cp)

			if trial_sim != null:
				trial_sim.ensure_slot(player_slot, maxi(0, int(st["coin_cp"])), 5)
				trial_sim.record_crime(player_slot, {
					"deed_kind": "Fraud",
					"subtype": "tanner_cordwainer_monopoly_statute",
					"faction_id": "merchant_guild",
					"hops": 0,
					"confidence": 244,
					"bounty_delta": GUILD_MONOPOLY_FINE_CP,
					"tick": current_tick,
					"traced": true,
					"witness_ids": [y_sid * 10 + 3],
				})
				var j_spec := {"judge_id": 702, "name": "Guild Warden of Cordwainers", "culture_id": String(yd["culture_id"]), "honest": 75, "cruel": 10, "greedy": 20, "lawful": 92}
				var wits := [{"witness_id": 7101, "name": "Cordwainers' Beadle", "hops": 0, "confidence": 245, "distortion": 0, "credibility": 1.35}]
				var evs := [{"item_id": "dual_trade_ledger", "label": "Unpatented Tannery-and-Bootmaking Ledger", "weight": 24.0}]
				var bt := trial_sim.begin_trial(player_slot, "merchant_guild", j_spec, wits, evs, "arrested", current_tick)
				if bool(bt.get("ok", false)):
					var rv := trial_sim.resolve_trial(player_slot)
					if bool(rv.get("ok", false)):
						monopoly_trial_verdict = String((rv["docket"] as Dictionary).get("verdict", "fined"))

			var mmsg := "GUILD BOUNDARY STATUTE BREACH! %s practiced BOTH raw tanning and Cordwainer bootmaking without Royal Patent (-%d cp guild fine)." % [
				String(st["name"]), monopoly_fine_cp
			]
			_push_tannery_notice(player_slot, "deed.Accuse", y_sid, mmsg, 0.86, true)
			_record_incident(player_slot, batch_id, "guild_monopoly_overlap", monopoly_fine_cp, mmsg)

	var pid := _alloc_product_id(player_slot, batch_id)
	b["consumed_by_id"] = pid
	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Live Cross-System Coupling Hooks!
	var stables_coupled := false
	var saddle_shock_bonus_bp := 0
	var saddle_galling_cut_bp := 0
	var coupled_companion_name := ""

	var exped_coupled := false
	var boot_attrition_cut_bp := 0
	var boot_pace_bonus_bp := 0
	var coupled_expedition_name := ""

	if prod == "war_saddle_barding":
		saddle_shock_bonus_bp = SADDLE_SHOCK_RETENTION_BONUS_BP
		saddle_galling_cut_bp = SADDLE_GALLING_REDUCTION_BP
		if stables_sim != null and target_ref_id != 0 and stables_sim.companions.has(target_ref_id):
			var comp: Dictionary = stables_sim.companions[target_ref_id]
			if int(comp["owner_slot"]) == player_slot and String(comp["category"]) == "equine":
				stables_coupled = true
				coupled_companion_name = String(comp["name"])
				# Directly upgrade live StablesFalconrySim warhorse tack & stamina/courage shock retention!
				comp["saddlery_tack_id"] = pid
				comp["saddlery_tack_label"] = String(pspec["label"])
				comp["lance_shock_retention_bonus_bp"] = saddle_shock_bonus_bp
				comp["horse_galling_fatigue_reduction_bp"] = saddle_galling_cut_bp
				var tr: Dictionary = comp["traits"]
				tr["stamina_bp"] = mini(BPS_MAX, int(tr["stamina_bp"]) + 450)
				tr["courage_bp"] = mini(BPS_MAX, int(tr["courage_bp"]) + 350)
				comp["bond_bp"] = mini(BPS_MAX, int(comp["bond_bp"]) + 600)
	elif prod == "falconry_gauntlets":
		if stables_sim != null and target_ref_id != 0 and stables_sim.companions.has(target_ref_id):
			var comp: Dictionary = stables_sim.companions[target_ref_id]
			if int(comp["owner_slot"]) == player_slot and String(comp["category"]) == "raptor":
				stables_coupled = true
				coupled_companion_name = String(comp["name"])
				comp["falconry_gauntlet_id"] = pid
				comp["bond_bp"] = mini(BPS_MAX, int(comp["bond_bp"]) + 750)
	elif prod == "expedition_march_boots":
		boot_attrition_cut_bp = BOOTS_FOOT_ATTRITION_CUT_BP
		boot_pace_bonus_bp = BOOTS_DAILY_PACE_BONUS_BP
		if exped_sim != null and target_ref_id != 0 and exped_sim.expeditions.has(target_ref_id):
			var ex: Dictionary = exped_sim.expeditions[target_ref_id]
			if int(ex["owner_slot"]) == player_slot:
				exped_coupled = true
				coupled_expedition_name = String(ex["expedition_name"])
				# Directly outfit live WildernessExpeditionSim party with Greased Welted March-Boots!
				ex["cordwainer_boots_id"] = pid
				ex["cordwainer_boots_label"] = String(pspec["label"])
				ex["foot_attrition_reduction_bp"] = boot_attrition_cut_bp
				ex["daily_pace_bonus_bp"] = boot_pace_bonus_bp
				# Real physical relief on wet/frozen foot thermal strain & crew morale!
				ex["thermal_strain_bp"] = maxi(0, (int(ex["thermal_strain_bp"]) * (BPS_MAX - boot_attrition_cut_bp)) / BPS_MAX)
				ex["crew_health_bp"] = mini(BPS_MAX, int(ex["crew_health_bp"]) + 600)
				ex["morale_bp"] = mini(BPS_MAX, int(ex["morale_bp"]) + 500)

	# Mint promoted `$i64` Masterwork inside live `ItemLedger`!
	var setl_name := String(b["settlement_name"])
	var display_name := "%s of %s" % [String(pspec["label"]), setl_name]
	var ledger_item_id := 0
	var item_promoted := false
	if ledger != null and ledger.is_slot_active(player_slot):
		var inputs := [{"material": "hide.tanned", "share": 0.875 if gilded_emboss else 1.0}]
		if gilded_emboss:
			inputs.append({"material": "noble.gold", "share": 0.125})
		var m_res := _mint_tannery_item_into_ledger(
			ledger, player_slot, st, setl_name,
			String(pspec["ledger_base"]),
			"con.hardened" if prod == "war_saddle_barding" else "con.leather",
			display_name,
			String(pspec["promotion_reason"]),
			inputs,
			{
				"tannery_product_id": pid,
				"batch_id": batch_id,
				"craft_product": prod,
				"guild_trade": trade,
				"gilded_emboss": gilded_emboss,
				"finished_grade": String(b["finished_grade"]),
				"lance_shock_retention_bonus_bp": saddle_shock_bonus_bp,
				"horse_galling_fatigue_reduction_bp": saddle_galling_cut_bp,
				"foot_attrition_reduction_bp": boot_attrition_cut_bp,
				"daily_pace_bonus_bp": boot_pace_bonus_bp,
				"guild_blazon": String(yd["guild_blazon"]),
			}
		)
		if bool(m_res.get("ok", false)):
			ledger_item_id = int(m_res["item_id"])
			item_promoted = bool(m_res["promoted"])

	# Commission sale & Guild Tax accounting (`0 cp` drift!)
	var gross_cp := int(pspec["sale_value_cp"]) + (110 if gilded_emboss else 0)
	var guild_tax_cp := (gross_cp * int(yd["guild_tax_bp"])) / BPS_MAX
	var net_cp := gross_cp - guild_tax_cp
	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_sales_cp"] = int(st["gross_sales_cp"]) + gross_cp
	st["guild_tax_paid_cp"] = int(st["guild_tax_paid_cp"]) + guild_tax_cp
	guild_treasury_cp += guild_tax_cp
	total_gross_sales_cp += gross_cp
	_sync_ledger_coin_delta(ledger, player_slot, net_cp)
	st["guild_prestige"] = int(st["guild_prestige"]) + int(pspec["prestige"])

	var rec := {
		"product_id": pid,
		"batch_id": batch_id,
		"owner_slot": player_slot,
		"owner_name": String(st["name"]),
		"yard_index": int(b["yard_index"]),
		"chronicle_settlement_id": y_sid,
		"settlement_name": setl_name,
		"craft_product": prod,
		"display_name": display_name,
		"guild_trade": trade,
		"assembly_id": String(pspec["assembly_id"]),
		"gilded_emboss": gilded_emboss,
		"craft_cost_cp": craft_cost,
		"gross_sale_cp": gross_cp,
		"guild_tax_cp": guild_tax_cp,
		"net_sale_cp": net_cp,
		"stables_coupled": stables_coupled,
		"coupled_companion_id": target_ref_id if stables_coupled else 0,
		"coupled_companion_name": coupled_companion_name,
		"lance_shock_retention_bonus_bp": saddle_shock_bonus_bp,
		"horse_galling_fatigue_reduction_bp": saddle_galling_cut_bp,
		"exped_coupled": exped_coupled,
		"coupled_expedition_id": target_ref_id if exped_coupled else 0,
		"coupled_expedition_name": coupled_expedition_name,
		"foot_attrition_reduction_bp": boot_attrition_cut_bp,
		"daily_pace_bonus_bp": boot_pace_bonus_bp,
		"monopoly_statute_breached": monopoly_breached,
		"monopoly_exempt_by_patent": monopoly_exempt_by_patent,
		"monopoly_fine_cp": monopoly_fine_cp,
		"monopoly_trial_verdict": monopoly_trial_verdict,
		"ledger_item_id": ledger_item_id,
		"promoted": item_promoted,
		"hallmark_passed": false,
		"hallmark_code": "",
		"crafted_tick": current_tick,
	}
	products[pid] = rec
	(st["owned_product_ids"] as Array).append(pid)

	_push_tannery_notice(player_slot, "deed.Build", y_sid,
		"Crafted %s (+%d cp net, promoted=%s, stables=%s, exped=%s)." % [
			display_name, net_cp, str(item_promoted), str(stables_coupled), str(exped_coupled)
		], 0.75, false)
	_log_command(player_slot, &"tannery_craft_saddlery_or_boots", pid,
		"Crafted %s (net=%dcp stables=%s exped=%s monopoly_breach=%s)" % [
			prod, net_cp, str(stables_coupled), str(exped_coupled), str(monopoly_breached)
		])

	return {
		"ok": true,
		"product_id": pid,
		"craft_product": prod,
		"display_name": display_name,
		"craft_cost_cp": craft_cost,
		"gross_sale_cp": gross_cp,
		"guild_tax_cp": guild_tax_cp,
		"net_sale_cp": net_cp,
		"stables_coupled": stables_coupled,
		"lance_shock_retention_bonus_bp": saddle_shock_bonus_bp,
		"horse_galling_fatigue_reduction_bp": saddle_galling_cut_bp,
		"exped_coupled": exped_coupled,
		"foot_attrition_reduction_bp": boot_attrition_cut_bp,
		"daily_pace_bonus_bp": boot_pace_bonus_bp,
		"monopoly_statute_breached": monopoly_breached,
		"monopoly_exempt_by_patent": monopoly_exempt_by_patent,
		"monopoly_fine_cp": monopoly_fine_cp,
		"monopoly_trial_verdict": monopoly_trial_verdict,
		"ledger_item_id": ledger_item_id,
		"promoted": item_promoted,
		"product": rec.duplicate(true),
	}


# ===================================================================== 5. Downstream River-Pollution Ordinances (Hydropower + Medicine + TrialSim)

## Command 4: `tannery_discharge_vat_effluent`
## Enforces medieval river zoning:
##   - UPSTREAM effluent dumping (above town drinking wells/bakeries/dye-mills): spikes live
##     `PlagueMedicineSim` waterborne filth/miasma (`red_flux` R0 surge!), damages live
##     `HydropowerMillsSim` millpond water-rights, triggers Alderman `NoticeFeed` proclamation,
##     and prosecutes via `TrialSim` (`upstream_effluent_nuisance_fine` + forced downstream relocation!).
##   - DOWNSTREAM settling-lagoon operation: `0` fines, `0` miasma penalty, `0` millpond damage!
@warning_ignore("integer_division")
func discharge_vat_effluent(
	player_slot: int,
	yard_index: int,
	river_siting: String,
	use_settling_lagoon: bool,
	effluent_barrels: int,
	mills_sim: HydropowerMillsSim = null,
	med_sim: PlagueMedicineSim = null,
	trial_sim: TrialSim = null,
	ledger: ItemLedger = null,
	target_town_id: int = 0,
	target_mill_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if yards.is_empty() or yard_index < 0 or yard_index >= yards.size():
		return {"ok": false, "error": "invalid_yard_index"}
	var siting := river_siting.strip_edges().to_lower()
	if siting != "upstream" and siting != "downstream":
		return {"ok": false, "error": "invalid_river_siting"}
	if effluent_barrels < 1 or effluent_barrels > 40:
		return {"ok": false, "error": "invalid_effluent_barrels"}

	var st: Dictionary = slots[player_slot]
	var yd: Dictionary = yards[yard_index]
	var y_sid := int(yd["chronicle_settlement_id"])
	var eid := _alloc_effluent_id(player_slot, y_sid)

	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Compliant Downstream Settling-Lagoon Operation (`0` fines, `0` miasma, `0` millpond damage!)
	if siting == "downstream" and use_settling_lagoon:
		var lag_cost := mini(LAGOON_LIME_NEUTRALIZE_CP, int(st["coin_cp"]))
		st["coin_cp"] = int(st["coin_cp"]) - lag_cost
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + lag_cost
		vendor_sink_cp += lag_cost
		_sync_ledger_coin_delta(ledger, player_slot, -lag_cost)

		st["clean_lagoon_discharges"] = int(st["clean_lagoon_discharges"]) + 1
		st["guild_prestige"] = int(st["guild_prestige"]) + 20
		if bool(st["forced_downstream_relocation"]):
			st["forced_downstream_relocation"] = false

		var clean_rec := {
			"effluent_id": eid,
			"player_slot": player_slot,
			"yard_index": yard_index,
			"settlement_name": String(yd["settlement_name"]),
			"river_siting": "downstream",
			"use_settling_lagoon": true,
			"effluent_barrels": effluent_barrels,
			"compliant": true,
			"miasma_delta_bp": 0,
			"sanitation_delta_bp": 0,
			"mill_damage_bp": 0,
			"nuisance_fine_cp": 0,
			"forced_downstream_relocation_order": false,
			"trial_verdict": "",
			"tick": current_tick,
		}
		effluent_log.append(clean_rec)
		_push_tannery_notice(player_slot, "deed.Build", y_sid,
			"Downstream settling-lagoon neutralized %d bbl spent lime-and-puering liquor at %s (0 miasma, 0 fine)." % [
				effluent_barrels, String(yd["settlement_name"])
			], 0.62, false)
		_log_command(player_slot, &"tannery_discharge_vat_effluent", eid,
			"COMPLIANT downstream lagoon (%d bbl, 0 fine, 0 miasma)" % effluent_barrels)

		return {
			"ok": true,
			"effluent_id": eid,
			"compliant": true,
			"river_siting": "downstream",
			"use_settling_lagoon": true,
			"lagoon_cost_cp": lag_cost,
			"miasma_delta_bp": 0,
			"sanitation_delta_bp": 0,
			"mill_damage_bp": 0,
			"nuisance_fine_cp": 0,
			"forced_downstream_relocation_order": false,
			"trial_verdict": "",
		}

	# VIOLATION: Upstream Effluent Dumping (or unneutralized raw discharge above wells & dye-mills!)
	var severity_scale_bp := 10000 if siting == "upstream" else 5500
	var miasma_delta_bp := (UPSTREAM_MIASMA_SPIKE_BP * severity_scale_bp) / BPS_MAX
	var mill_damage_bp := (UPSTREAM_MILL_DAMAGE_BP * severity_scale_bp) / BPS_MAX
	yd["river_taint_bp"] = mini(BPS_MAX, int(yd["river_taint_bp"]) + miasma_delta_bp)

	# 1. Spike live `PlagueMedicineSim` waterborne filth/miasma & `red_flux` transmission!
	var med_town_id := target_town_id
	var med_r0_before_bp := 0
	var med_r0_after_bp := 0
	var med_san_before_bp := 0
	var med_san_after_bp := 0
	var med_coupled := false
	if med_sim != null and not med_sim.towns.is_empty():
		if med_town_id == 0 or not med_sim.towns.has(med_town_id):
			med_town_id = y_sid if med_sim.towns.has(y_sid) else med_sim.list_town_ids()[0]
		var t: Dictionary = med_sim.towns[med_town_id]
		var r_before := med_sim.compute_town_epidemic_rates(med_town_id, "red_flux")
		med_r0_before_bp = int(r_before.get("r0_bp", 0))
		med_san_before_bp = int(t["sanitation_bp"])
		t["sanitation_bp"] = maxi(0, med_san_before_bp - miasma_delta_bp)
		t["ward_contamination_bp"] = mini(BPS_MAX, int(t["ward_contamination_bp"]) + miasma_delta_bp)
		t["tannery_effluent_taint_bp"] = mini(BPS_MAX, int(t.get("tannery_effluent_taint_bp", 0)) + miasma_delta_bp)
		med_san_after_bp = int(t["sanitation_bp"])
		var r_after := med_sim.compute_town_epidemic_rates(med_town_id, "red_flux")
		med_r0_after_bp = int(r_after.get("r0_bp", 0))
		med_coupled = true

	# 2. Damage live `HydropowerMillsSim` downstream millpond water-rights!
	var mill_id := target_mill_id
	var mill_integrity_before := 0
	var mill_integrity_after := 0
	var mills_coupled := false
	if mills_sim != null and not mills_sim.facilities.is_empty():
		if mill_id == 0 or not mills_sim.facilities.has(mill_id):
			mill_id = mills_sim.list_facility_ids()[0]
		var fac: Dictionary = mills_sim.facilities[mill_id]
		mill_integrity_before = int(fac["integrity_bp"])
		fac["integrity_bp"] = maxi(2500, mill_integrity_before - mill_damage_bp)
		fac["effluent_fouled"] = true
		fac["effluent_taint_bp"] = mini(BPS_MAX, int(fac.get("effluent_taint_bp", 0)) + mill_damage_bp)
		mill_integrity_after = int(fac["integrity_bp"])
		mills_coupled = true

	# 3. Prosecute via live `TrialSim` (`upstream_effluent_nuisance_fine` + Forced Downstream Relocation Order!)
	var fine_target := UPSTREAM_EFFLUENT_FINE_CP if siting == "upstream" else 95
	var fine_paid_cp := mini(fine_target, int(st["coin_cp"]))
	st["coin_cp"] = int(st["coin_cp"]) - fine_paid_cp
	st["municipal_fines_paid_cp"] = int(st["municipal_fines_paid_cp"]) + fine_paid_cp
	municipal_treasury_cp += fine_paid_cp
	_sync_ledger_coin_delta(ledger, player_slot, -fine_paid_cp)

	st["effluent_violations_count"] = int(st["effluent_violations_count"]) + 1
	var forced_relocate := (siting == "upstream")
	if forced_relocate:
		st["forced_downstream_relocation"] = true

	var trial_crime_id := 0
	var trial_verdict := "fined"
	if trial_sim != null:
		trial_sim.ensure_slot(player_slot, maxi(0, int(st["coin_cp"])), 0)
		var cr := trial_sim.record_crime(player_slot, {
			"deed_kind": "Trespass",
			"subtype": "upstream_effluent_nuisance",
			"faction_id": "crown_watch",
			"hops": 0,
			"confidence": 250,
			"bounty_delta": fine_target,
			"tick": current_tick,
			"traced": true,
			"witness_ids": [y_sid * 10 + 1, y_sid * 10 + 2],
		})
		if bool(cr.get("ok", false)):
			trial_crime_id = int((cr["crime"] as Dictionary).get("crime_id", 0))
		var j_spec := {"judge_id": 701, "name": "Alderman of the River Ward", "culture_id": String(yd["culture_id"]), "honest": 82, "cruel": 15, "greedy": 10, "lawful": 95}
		var wits := [
			{"witness_id": 7001, "name": "Master Miller of the Dye-Mill", "hops": 0, "confidence": 248, "distortion": 0, "credibility": 1.4},
			{"witness_id": 7002, "name": "Well-Reeve Inspector", "hops": 0, "confidence": 244, "distortion": 0, "credibility": 1.3},
		]
		var evs := [
			{"item_id": "lime_puering_effluent_sample", "label": "Foul Spent Lime-and-Puering River Sample", "weight": 28.0},
		]
		var bt := trial_sim.begin_trial(player_slot, "crown_watch", j_spec, wits, evs, "arrested", current_tick)
		if bool(bt.get("ok", false)):
			var rv := trial_sim.resolve_trial(player_slot)
			if bool(rv.get("ok", false)):
				trial_verdict = String((rv["docket"] as Dictionary).get("verdict", "fined"))

	var pmsg := "ALDERMAN RIVER NUISANCE WRIT (%s): Upstream dumping of %d bbl lime-and-puering effluent fouled drinking wells (+%d%% miasma) & dye-mills (-%d%% water-rights)! Fined %d cp (%s) — FORCED DOWNSTREAM RELOCATION ORDERED!" % [
		String(yd["settlement_name"]), effluent_barrels, miasma_delta_bp / 100, mill_damage_bp / 100, fine_paid_cp, trial_verdict
	]
	_push_tannery_notice(player_slot, "deed.Accuse", y_sid, pmsg, 0.95, true)
	_push_tannery_notice(player_slot, "event.BountyPosted", y_sid, pmsg, 0.93, true)
	_record_incident(player_slot, eid, "upstream_effluent_nuisance_fine", fine_paid_cp, pmsg)

	var v_rec := {
		"effluent_id": eid,
		"player_slot": player_slot,
		"yard_index": yard_index,
		"settlement_name": String(yd["settlement_name"]),
		"river_siting": siting,
		"use_settling_lagoon": use_settling_lagoon,
		"effluent_barrels": effluent_barrels,
		"compliant": false,
		"miasma_delta_bp": miasma_delta_bp,
		"sanitation_delta_bp": -miasma_delta_bp,
		"mill_damage_bp": mill_damage_bp,
		"nuisance_fine_cp": fine_paid_cp,
		"forced_downstream_relocation_order": forced_relocate,
		"trial_crime_id": trial_crime_id,
		"trial_verdict": trial_verdict,
		"med_coupled": med_coupled,
		"med_r0_before_bp": med_r0_before_bp,
		"med_r0_after_bp": med_r0_after_bp,
		"mills_coupled": mills_coupled,
		"mill_integrity_before": mill_integrity_before,
		"mill_integrity_after": mill_integrity_after,
		"tick": current_tick,
	}
	effluent_log.append(v_rec)
	_log_command(player_slot, &"tannery_discharge_vat_effluent", eid,
		"VIOLATION %s (%d bbl, fine=%dcp, miasma=+%dbp, relocate=%s)" % [
			siting, effluent_barrels, fine_paid_cp, miasma_delta_bp, str(forced_relocate)
		])

	return {
		"ok": false,
		"error": "upstream_effluent_nuisance_fine",
		"effluent_id": eid,
		"compliant": false,
		"river_siting": siting,
		"miasma_delta_bp": miasma_delta_bp,
		"sanitation_delta_bp": -miasma_delta_bp,
		"mill_damage_bp": mill_damage_bp,
		"nuisance_fine_cp": fine_paid_cp,
		"forced_downstream_relocation_order": forced_relocate,
		"trial_crime_id": trial_crime_id,
		"trial_verdict": trial_verdict,
		"med_coupled": med_coupled,
		"med_san_before_bp": med_san_before_bp,
		"med_san_after_bp": med_san_after_bp,
		"med_r0_before_bp": med_r0_before_bp,
		"med_r0_after_bp": med_r0_after_bp,
		"mills_coupled": mills_coupled,
		"mill_integrity_before": mill_integrity_before,
		"mill_integrity_after": mill_integrity_after,
	}


# ===================================================================== 6. Guild Hall-Mark Inspection, CraftGuildSim Seal & Royal Patent

## Command 5: `tannery_inspect_guild_mark`
## Inspects tanned leather batches, Cuir-Bouilli armour, or Saddlery/Cordwainer masterworks:
##   - Rejects `under_tanned_crack` & `cuir_scorched_brittle` with Guild Assay censure!
##   - Certifies sound goods with `$i64` Guild Seal (`TGL-SEAL-...`), optional `CraftGuildSim`
##     hallmark, and Guild Assay valuation bonus (`0 cp` drift!).
##   - Grants a Crown Royal Patent (`request_royal_patent = true`) permitting legal dual-trade
##     Tanning + Cordwaining without Guild Boundary Statute fines!
@warning_ignore("integer_division")
func inspect_guild_mark(
	player_slot: int,
	target_kind: String,
	target_id: int,
	request_royal_patent: bool,
	guild_id: int,
	guild_sim: CraftGuildSim = null,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var tk := target_kind.strip_edges().to_lower()
	if not (tk in ["batch", "cuir_bouilli", "product", "patent"]):
		return {"ok": false, "error": "invalid_target_kind"}

	var st: Dictionary = slots[player_slot]
	var yd: Dictionary = yards[0] if not yards.is_empty() else {"chronicle_settlement_id": 9101, "settlement_name": "Harrow Ford", "guild_tax_bp": 650}
	var y_sid := int(yd["chronicle_settlement_id"])

	# Optional Royal Patent Grant (legally exempts combined Tanning + Cordwaining shop!)
	var patent_id := int(st["royal_patent_id"])
	var patent_granted_now := false
	if request_royal_patent or tk == "patent":
		if not bool(st["has_royal_patent"]):
			if int(st["coin_cp"]) < ROYAL_PATENT_FEE_CP:
				return {"ok": false, "error": "insufficient_coin", "required_cp": ROYAL_PATENT_FEE_CP}
			st["coin_cp"] = int(st["coin_cp"]) - ROYAL_PATENT_FEE_CP
			st["municipal_fines_paid_cp"] = int(st["municipal_fines_paid_cp"]) + ROYAL_PATENT_FEE_CP
			municipal_treasury_cp += ROYAL_PATENT_FEE_CP
			_sync_ledger_coin_delta(ledger, player_slot, -ROYAL_PATENT_FEE_CP)
			patent_id = _alloc_patent_id(player_slot, y_sid)
			st["has_royal_patent"] = true
			st["royal_patent_id"] = patent_id
			patent_granted_now = true
			_push_tannery_notice(player_slot, "deed.Build", y_sid,
				"CROWN ROYAL PATENT SEALED (0x%s)! %s legally permitted combined Bark-Tanning & Cordwainer Bootmaking." % [
					RealmRng.to_hex64(patent_id).substr(0, 10), String(st["name"])
				], 0.85, true)
		if tk == "patent":
			st["command_seq"] = int(st["command_seq"]) + 1
			hallmark_log.append({
				"seq": hallmark_log.size() + 1,
				"player_slot": player_slot,
				"target_kind": "patent",
				"target_id": patent_id,
				"passed": true,
				"seal_code": "PATENT-%04X" % (patent_id & 0xFFFF),
				"tick": current_tick,
			})
			_log_command(player_slot, &"tannery_inspect_guild_mark", patent_id, "Granted Royal Patent")
			return {
				"ok": true,
				"target_kind": "patent",
				"royal_patent_id": patent_id,
				"has_royal_patent": true,
				"patent_granted_now": patent_granted_now,
			}

	var rejected_reason := ""
	var item_lid := 0
	var item_label := ""
	if tk == "batch":
		var auth := _require_batch_owner(player_slot, target_id)
		if not bool(auth["ok"]):
			return auth
		var b: Dictionary = batches[target_id]
		item_label = String(b["hide_label"])
		if bool(b["under_tanned_crack"]):
			rejected_reason = "hallmark_rejected_under_tanned"
	elif tk == "cuir_bouilli":
		var auth := _require_cuir_owner(player_slot, target_id)
		if not bool(auth["ok"]):
			return auth
		var c: Dictionary = cuir_pieces[target_id]
		item_label = String(c["form_label"])
		item_lid = int(c["ledger_item_id"])
		if bool(c["cuir_scorched_brittle"]) or String(c["cuir_status"]) != "cuir_bouilli_hardened":
			rejected_reason = "hallmark_rejected_scorched_brittle"
	else:
		var auth := _require_product_owner(player_slot, target_id)
		if not bool(auth["ok"]):
			return auth
		var pr: Dictionary = products[target_id]
		item_label = String(pr["display_name"])
		item_lid = int(pr["ledger_item_id"])

	current_tick += 60
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# REJECTED INSPECTION (`under_tanned_crack` or `cuir_scorched_brittle`)!
	if rejected_reason != "":
		st["hallmark_rejected_count"] = int(st["hallmark_rejected_count"]) + 1
		var fine_cp := mini(GUILD_REJECT_CENSURE_CP, int(st["coin_cp"]))
		st["coin_cp"] = int(st["coin_cp"]) - fine_cp
		st["guild_fines_paid_cp"] = int(st["guild_fines_paid_cp"]) + fine_cp
		guild_treasury_cp += fine_cp
		_sync_ledger_coin_delta(ledger, player_slot, -fine_cp)
		if tk == "batch":
			(batches[target_id] as Dictionary)["hallmark_inspected"] = true
			(batches[target_id] as Dictionary)["hallmark_passed"] = false
		elif tk == "cuir_bouilli":
			(cuir_pieces[target_id] as Dictionary)["hallmark_passed"] = false

		var rmsg := "GUILD HALL-MARK REJECTED (%s): %s failed inspection (-%d cp assay censure)." % [rejected_reason, item_label, fine_cp]
		_push_tannery_notice(player_slot, "deed.Accuse", y_sid, rmsg, 0.84, true)
		_record_incident(player_slot, target_id, rejected_reason, fine_cp, rmsg)
		hallmark_log.append({
			"seq": hallmark_log.size() + 1,
			"player_slot": player_slot,
			"target_kind": tk,
			"target_id": target_id,
			"passed": false,
			"reason": rejected_reason,
			"fine_cp": fine_cp,
			"tick": current_tick,
		})
		_log_command(player_slot, &"tannery_inspect_guild_mark", target_id, "REJECTED %s (%s)" % [tk, rejected_reason])
		return {
			"ok": false,
			"error": rejected_reason,
			"hallmark_passed": false,
			"censure_fine_cp": fine_cp,
			"target_kind": tk,
			"target_id": target_id,
			"has_royal_patent": bool(st["has_royal_patent"]),
		}

	# CERTIFIED GUILD HALL-MARK SEAL!
	var seal_id := _alloc_seal_id(player_slot, target_id)
	var seal_code := "TGL-SEAL-%04X" % (seal_id & 0xFFFF)
	st["hallmark_passed_count"] = int(st["hallmark_passed_count"]) + 1
	st["guild_prestige"] = int(st["guild_prestige"]) + 35
	(st["hallmarked_ids"] as Array).append(seal_id)

	if tk == "batch":
		(batches[target_id] as Dictionary)["hallmark_inspected"] = true
		(batches[target_id] as Dictionary)["hallmark_passed"] = true
		(batches[target_id] as Dictionary)["hallmark_code"] = seal_code
	elif tk == "cuir_bouilli":
		(cuir_pieces[target_id] as Dictionary)["hallmark_passed"] = true
		(cuir_pieces[target_id] as Dictionary)["hallmark_code"] = seal_code
	else:
		(products[target_id] as Dictionary)["hallmark_passed"] = true
		(products[target_id] as Dictionary)["hallmark_code"] = seal_code

	# Optional live `CraftGuildSim` Masterwork Hallmarking + ItemModel quirk stamp!
	var craft_guild_res := {}
	if guild_sim != null and ledger != null and item_lid != 0:
		var target_gid := guild_id
		if target_gid == 0:
			target_gid = guild_sim.get_guild_id_by_slug("weavers")
			if target_gid == 0:
				target_gid = guild_sim.get_guild_id_by_slug("smiths")
		if target_gid != 0:
			craft_guild_res = guild_sim.submit_command(player_slot, &"guild_submit_masterwork", {
				"guild_id": target_gid,
				"item_id": item_lid,
			}, ledger)
	if ledger != null and item_lid != 0:
		var it: ItemModel = ledger.get_item(player_slot, item_lid)
		if it != null and not ("tannery_guild_sealed" in it.quirks):
			it.quirks.append("tannery_guild_sealed")

	# Pay Guild Assay Bonus (`0 cp` drift!)
	var gross_b := HALLMARK_ASSAY_BONUS_CP
	var gtax_b := (gross_b * int(yd["guild_tax_bp"])) / BPS_MAX
	var net_b := gross_b - gtax_b
	st["coin_cp"] = int(st["coin_cp"]) + net_b
	st["gross_sales_cp"] = int(st["gross_sales_cp"]) + gross_b
	st["guild_tax_paid_cp"] = int(st["guild_tax_paid_cp"]) + gtax_b
	guild_treasury_cp += gtax_b
	total_gross_sales_cp += gross_b
	_sync_ledger_coin_delta(ledger, player_slot, net_b)

	hallmark_log.append({
		"seq": hallmark_log.size() + 1,
		"player_slot": player_slot,
		"target_kind": tk,
		"target_id": target_id,
		"seal_id": seal_id,
		"seal_code": seal_code,
		"passed": true,
		"bonus_net_cp": net_b,
		"tick": current_tick,
	})
	_push_tannery_notice(player_slot, "deed.Build", y_sid,
		"GUILD HALL-MARK SEALED (%s): %s certified by Assay Wardens (+%d cp net)." % [seal_code, item_label, net_b], 0.80, false)
	_log_command(player_slot, &"tannery_inspect_guild_mark", seal_id, "SEALED %s (%s)" % [tk, seal_code])

	return {
		"ok": true,
		"hallmark_passed": true,
		"seal_id": seal_id,
		"seal_code": seal_code,
		"target_kind": tk,
		"target_id": target_id,
		"assay_bonus_net_cp": net_b,
		"craft_guild_result": craft_guild_res,
		"has_royal_patent": bool(st["has_royal_patent"]),
		"royal_patent_id": patent_id,
		"patent_granted_now": patent_granted_now,
	}


# ===================================================================== Internal Helpers

func _mark_practiced_trade(st: Dictionary, trade: String) -> void:
	var arr: Array = st["practiced_trades"]
	if not (trade in arr):
		arr.append(trade)
		arr.sort()


func _require_batch_owner(player_slot: int, batch_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not batches.has(batch_id):
		return {"ok": false, "error": "unknown_batch_id"}
	var b: Dictionary = batches[batch_id]
	if int(b["owner_slot"]) != player_slot:
		return {"ok": false, "error": "batch_not_owned", "owner_slot": int(b["owner_slot"])}
	return {"ok": true}


func _require_cuir_owner(player_slot: int, cuir_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not cuir_pieces.has(cuir_id):
		return {"ok": false, "error": "unknown_cuir_id"}
	var c: Dictionary = cuir_pieces[cuir_id]
	if int(c["owner_slot"]) != player_slot:
		return {"ok": false, "error": "cuir_not_owned", "owner_slot": int(c["owner_slot"])}
	return {"ok": true}


func _require_product_owner(player_slot: int, product_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not products.has(product_id):
		return {"ok": false, "error": "unknown_product_id"}
	var p: Dictionary = products[product_id]
	if int(p["owner_slot"]) != player_slot:
		return {"ok": false, "error": "product_not_owned", "owner_slot": int(p["owner_slot"])}
	return {"ok": true}


func _mint_tannery_item_into_ledger(
	ledger: ItemLedger,
	player_slot: int,
	st: Dictionary,
	settlement_name: String,
	base_item: String,
	construction_id: String,
	display_name: String,
	promo_reason: String,
	inputs: Array,
	tannery_meta: Dictionary
) -> Dictionary:
	var cult := String(st["culture_id"])
	if ledger.data != null and not ledger.data.cuisines.has(cult):
		cult = "hearthfolk"
	var lres := ledger.submit_command(player_slot, "forge_item", {
		"base": base_item,
		"construction": construction_id,
		"inputs": inputs,
		"process": {
			"hs": "hs.wood_fire",
			"quench": "q.air",
			"temper": "t.none",
			"folds": 0,
			"skill": 96,
			"tool_q": 0.99,
			"station": "st.tannery",
		},
		"culture": cult,
	})
	if not bool(lres.get("ok", false)):
		return {"ok": false, "error": String(lres.get("error", "ledger_mint_failed"))}

	var iid := int(lres["item_id"])
	var item_obj: ItemModel = ledger.get_item(player_slot, iid)
	var qual := 224
	var promoted := false
	if item_obj != null:
		var stats: Dictionary = item_obj.craft_profile.get("stats", {})
		qual = int(stats.get("quality", 224))
		item_obj.craft_profile["tannery_meta"] = tannery_meta.duplicate(true)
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


func _push_tannery_notice(player_slot: int, kind: String, settlement_id: int, text: String, importance: float, immediate_toast: bool) -> Dictionary:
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


func _record_incident(player_slot: int, ref_id: int, kind: String, metric: int, summary: String) -> void:
	incident_log.append({
		"seq": incident_log.size() + 1,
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
# ZERO `to_dict`/`from_dict`, ZERO `save`/`load`, ZERO `var_to_bytes`, ZERO `store_var`!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Exports complete pure-integer lossless `$i64` state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var b_out: Dictionary = {}
	for bid: int in _sorted_int_keys(batches):
		b_out[RealmRng.to_hex64(bid)] = (batches[bid] as Dictionary).duplicate(true)

	var c_out: Dictionary = {}
	for cid: int in _sorted_int_keys(cuir_pieces):
		c_out[RealmRng.to_hex64(cid)] = (cuir_pieces[cid] as Dictionary).duplicate(true)

	var p_out: Dictionary = {}
	for pid: int in _sorted_int_keys(products):
		p_out[RealmRng.to_hex64(pid)] = (products[pid] as Dictionary).duplicate(true)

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
		"next_batch_seq": next_batch_seq,
		"next_cuir_seq": next_cuir_seq,
		"next_product_seq": next_product_seq,
		"next_effluent_seq": next_effluent_seq,
		"next_seal_seq": next_seal_seq,
		"next_patent_seq": next_patent_seq,
		"next_event_seq": next_event_seq,
		"guild_treasury_cp": guild_treasury_cp,
		"municipal_treasury_cp": municipal_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_sales_cp": total_gross_sales_cp,
		"total_scrap_recovery_cp": total_scrap_recovery_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"yards": yards.duplicate(true),
		"slots": sl_out,
		"batches": b_out,
		"cuir_pieces": c_out,
		"products": p_out,
		"effluent_log": effluent_log.duplicate(true),
		"hallmark_log": hallmark_log.duplicate(true),
		"incident_log": incident_log.duplicate(true),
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

	var new_batches: Dictionary = {}
	var b_in: Variant = snap.get("batches", {})
	if not (b_in is Dictionary):
		return {"ok": false, "error": "corrupt_batches_table"}
	for bk: String in _sorted_str_keys(b_in as Dictionary):
		var bd_v: Variant = (b_in as Dictionary)[bk]
		if not (bd_v is Dictionary):
			return {"ok": false, "error": "corrupt_batch_entry:%s" % bk}
		var bd: Dictionary = (bd_v as Dictionary).duplicate(true)
		var bid := int(bd.get("batch_id", 0))
		if RealmRng.to_hex64(bid) != bk:
			return {"ok": false, "error": "batch_id_key_mismatch:%s" % bk}
		new_batches[bid] = bd

	var new_cuir: Dictionary = {}
	var c_in: Variant = snap.get("cuir_pieces", {})
	if not (c_in is Dictionary):
		return {"ok": false, "error": "corrupt_cuir_table"}
	for ck: String in _sorted_str_keys(c_in as Dictionary):
		var cd_v: Variant = (c_in as Dictionary)[ck]
		if not (cd_v is Dictionary):
			return {"ok": false, "error": "corrupt_cuir_entry:%s" % ck}
		var cd: Dictionary = (cd_v as Dictionary).duplicate(true)
		var cid := int(cd.get("cuir_id", 0))
		if RealmRng.to_hex64(cid) != ck:
			return {"ok": false, "error": "cuir_id_key_mismatch:%s" % ck}
		new_cuir[cid] = cd

	var new_products: Dictionary = {}
	var p_in: Variant = snap.get("products", {})
	if not (p_in is Dictionary):
		return {"ok": false, "error": "corrupt_products_table"}
	for pk: String in _sorted_str_keys(p_in as Dictionary):
		var pd_v: Variant = (p_in as Dictionary)[pk]
		if not (pd_v is Dictionary):
			return {"ok": false, "error": "corrupt_product_entry:%s" % pk}
		var pd: Dictionary = (pd_v as Dictionary).duplicate(true)
		var pid := int(pd.get("product_id", 0))
		if RealmRng.to_hex64(pid) != pk:
			return {"ok": false, "error": "product_id_key_mismatch:%s" % pk}
		new_products[pid] = pd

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
	next_batch_seq = int(snap.get("next_batch_seq", 1))
	next_cuir_seq = int(snap.get("next_cuir_seq", 1))
	next_product_seq = int(snap.get("next_product_seq", 1))
	next_effluent_seq = int(snap.get("next_effluent_seq", 1))
	next_seal_seq = int(snap.get("next_seal_seq", 1))
	next_patent_seq = int(snap.get("next_patent_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	guild_treasury_cp = int(snap.get("guild_treasury_cp", 0))
	municipal_treasury_cp = int(snap.get("municipal_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_sales_cp = int(snap.get("total_gross_sales_cp", 0))
	total_scrap_recovery_cp = int(snap.get("total_scrap_recovery_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	yards.clear()
	for yv in (snap.get("yards", []) as Array):
		if yv is Dictionary:
			yards.append((yv as Dictionary).duplicate(true))

	slots = new_slots
	batches = new_batches
	cuir_pieces = new_cuir
	products = new_products

	effluent_log.clear()
	for ev in (snap.get("effluent_log", []) as Array):
		if ev is Dictionary:
			effluent_log.append((ev as Dictionary).duplicate(true))

	hallmark_log.clear()
	for hv in (snap.get("hallmark_log", []) as Array):
		if hv is Dictionary:
			hallmark_log.append((hv as Dictionary).duplicate(true))

	incident_log.clear()
	for iv in (snap.get("incident_log", []) as Array):
		if iv is Dictionary:
			incident_log.append((iv as Dictionary).duplicate(true))

	command_history.clear()
	for cv in (snap.get("command_history", []) as Array):
		if cv is Dictionary:
			command_history.append((cv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs TannerySaddlerySim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "tannery_saddlery_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("tannery_saddlery_v1"),
		"game_build": "realmgdx-tannery-saddlery-1",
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
			"format": "realm-tannery-saddlery-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into TannerySaddlerySim (+ optional ItemLedger).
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

	var sim := TannerySaddlerySim.new()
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
