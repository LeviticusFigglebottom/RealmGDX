class_name PapermillVellumSim
extends RefCounted
## Pure Fixed-Point Integer Water-Powered Rag-Paper Mills, Calfskin Vellum Makers,
## Oak-Gall Ink Alchemy, Gilded Bookbinding & Royal Watermark Forgery Audit Engine
## natively inside `game/crafting/papermills/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Clean-Water Paper-Mill River & University/Press Town Anchoring:
##       * Indexes real Chronicle settlements & realms into river-fed Rag-Paper Mill & Bindery
##         Guild Centres with clear-stream hydrology, university/press supply demand indices,
##         and 100% Rule-of-Tincture `HeraldryGenerator` Royal Wire-Sieve Watermark crests.
##   - Water-Powered Rag-Stamping (`HydropowerMillsSim`) & Louvered Drying Loft (`WeatherClimateSim`):
##       * Clear-water overshot rag stampers pulp linen rags into silky ivory **Watermarked Crown
##         Rag-Paper Reams** (`36 cp` vs `180 cp` vellum = exact `5x` cheaper!), slashing live
##         `LibraryPressSim` & `UniversityScholasticSim` book print costs by exact **`-45%`**!
##       * Real Environmental Guards:
##           - Flood runoff / unfiltered muddy river intake -> **`muddy_water_stained`**
##             (brown wrapping paper rejected for Royal books & Chancery!).
##           - Humid storm weather in an unventilated drying loft (charcoal brazier unlit) ->
##             **`paper_mildew_foxing`** (spoiling `75%` of hanging sheets with mold!).
##   - Calfskin Royal Vellum Stretching (`lunellum` + Lime-Pit + Herse Frames):
##       * 24h+ lime-soak, lunar-knife scraping & pumice polishing yield museum-grade 500-year
##         **Calfskin Royal Vellum** required for Royal Treaties & Gilded Royal Vellum Codices.
##   - Oak-Gall Ink Alchemy (`HerbalismSim` + `MiningFoundrySim`) & Gilded Bookbinding (`$i64` `ItemLedger`):
##       * Steeps crushed Oak-Galls + Gum Arabic (`HerbalismSim`) with Iron Vitriol (`MiningFoundrySim`)
##         to brew permanent jet-black **Archival Iron-Gall Ink** (`350-year` archival permanence!).
##       * Cheap washable soot-water ink washes away under Royal Chancery water-drop assay ->
##         **`ink_smudged_rejected`**!
##       * Binds promoted `$i64` `ItemLedger` **Watermarked Crown Paper Ream**, **Gilded Royal
##         Vellum Codex** & **Brass-Clasp Chancery Ledger** with exact `0 cp` accounting drift!
##   - Wire-Stitched Royal Watermark Authentication vs Forgery Bust (`HeraldryGenerator` + `TrialSim` + `NoticeFeed`):
##       * Holding paper to backlit daylight verifies the authentic wire-sieve Crown Watermark crest.
##       * Forging a counterfeit Crown Watermark triggers Chancery audit -> **`watermark_forgery_seized`**
##         (`TrialSim` felony charge + `420 cp` Chancery fine + press mould seizure + `NoticeFeed` proclamation!).
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op isolation (`PlayerSlots` keyed, ZERO bleed!),
##     lossless `$i64` `export_state_dict()` / `import_state_dict()` & `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-papermill-vellum/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Exact 5x Rag-Paper vs Calfskin Vellum Economics & -45% Press/University Print Cost Cut!
const RAG_PAPER_REAM_COST_CP := 36             # 36 cp per Watermarked Crown Rag-Paper Ream
const VELLUM_PACK_COST_CP := 180               # 180 cp per Calfskin Royal Vellum Pack (exact 5x costlier!)
const RAG_VS_VELLUM_RATIO := 5                 # Exact 5:1 cost advantage of water-stamped rag-paper!
const PRINT_COST_DISCOUNT_BP := 4500           # Exact -45.00% live LibraryPressSim & UniversityScholasticSim cut!

## Hydraulic, Water Clarity & Louvered Drying Loft Humidity Thresholds (basis points)
const MIN_STAMPER_TORQUE_BP := 5500            # Minimum live HydropowerMillsSim torque to drive stamper camshaft
const STORM_FLOOD_PRECIP_BP := 8000            # >= 80.0% storm precipitation muddies unfiltered river intake!
const MILDEW_HUMIDITY_BP := 7500               # >= 75.0% unventilated loft humidity triggers paper_mildew_foxing!
const MILDEW_SPOILED_BP := 7500                # 75.00% sheets ruined by mildew foxing in unventilated storms!
const MUDDY_VALUE_DROP_BP := 7000              # -70.00% value collapse when stained brown by floodwater!
const LOFT_BRAZIER_FUEL_CP := 18               # Charcoal brazier ventilation fuel keeping drying loft dry!

## Vellum Lime-Pit & Ink Chemistry Archival Constants
const MIN_VELLUM_LIME_HOURS := 24              # >= 24h lime-pit soak for smooth de-haired Royal Vellum
const ARCHIVAL_INK_MIN_YEARS := 300            # >= 300 years permanence required by Royal Chancery
const IRON_GALL_LIFESPAN_YEARS := 350          # 350-year permanent jet-black Oak-Gall + Iron-Vitriol Ink!
const SOOT_WATER_LIFESPAN_YEARS := 12          # 12-year washable soot-water (fails Chancery smudge test!)
const IRON_GALL_WATERPROOF_BP := 9850          # 98.50% water-fast permanence
const SOOT_WATER_WATERPROOF_BP := 1200         # 12.00% washes straight off vellum/paper!

## Fixed-Point Reagent, Bindery & Chancery Forgery Fine Fees (copper pence, exact 0 cp drift!)
const ARCHIVAL_INK_BATCH_CP := 28              # Base oak-gall + vitriol + gum arabic cost (discounted by Botany/Mining!)
const SOOT_INK_BATCH_CP := 8                   # Cheap soot-water ink
const BOTANY_GALL_DISCOUNT_CP := 8             # Savings when pulling live dried/fresh botanicals from HerbalismSim
const MINING_VITRIOL_DISCOUNT_CP := 8          # Savings when pulling live iron copperas from MiningFoundrySim
const COUNTERFEIT_MOULD_FEE_CP := 45           # Clandestine counterfeit brass wire-sieve mould fee
const CODEX_GILDING_FEE_CP := 95               # Crimson morocco leather, raised cords, gold leaf & brass clasps
const LEDGER_BINDING_FEE_CP := 55              # Azure calfskin & brass-clasp Chancery ledger bindery cost
const FORGERY_FELONY_FINE_CP := 420            # TrialSim Royal Chancery felony fine for counterfeit Crown Watermark!

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const MILL_ID_TAG      := 0x61 << 56
const SUBSTRATE_ID_TAG := 0x62 << 56
const INK_ID_TAG       := 0x63 << 56
const CODEX_ID_TAG     := 0x64 << 56
const SUPPLY_ID_TAG    := 0x65 << 56
const AUDIT_ID_TAG     := 0x66 << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const PAPERMILL_COMMANDS := [
	[&"papermill_stamp_rag_paper",   CommandOps.Route.SIM, ["mill_id", "rag_bundles", "water_mode", "ventilate_loft", "watermark_mode"]],
	[&"papermill_stretch_vellum",    CommandOps.Route.SIM, ["mill_id", "calfskins", "lime_soak_hours", "pumice_polish"]],
	[&"papermill_brew_ink",          CommandOps.Route.SIM, ["mill_id", "ink_kind", "batches"]],
	[&"papermill_bind_and_supply",   CommandOps.Route.SIM, ["mill_id", "product_kind", "substrate_batch_id", "ink_batch_id", "target_kind", "target_id"]],
	[&"papermill_inspect_watermark", CommandOps.Route.SIM, ["mill_id", "substrate_batch_id", "inspector_slot"]],
]

const VALID_WATER_MODES: Array[String] = [
	"clear_stream",
	"filtered_clear",
	"flood_intake",
]

const VALID_WATERMARK_MODES: Array[String] = [
	"crown_licensed",
	"guild_standard",
	"counterfeit_crown",
]

const VALID_INK_KINDS: Array[String] = [
	"archival_iron_gall",
	"washable_soot_water",
]

const VALID_PRODUCT_KINDS: Array[String] = [
	"supply_press_reams",
	"gilded_royal_vellum_codex",
	"brass_clasp_chancery_ledger",
]

const INK_SPECS := {
	"archival_iron_gall": {
		"id": "archival_iron_gall",
		"label": "Archival Oak-Gall & Iron-Vitriol Ink",
		"base_cost_cp": ARCHIVAL_INK_BATCH_CP,
		"archival_years": IRON_GALL_LIFESPAN_YEARS,
		"waterproof_bp": IRON_GALL_WATERPROOF_BP,
		"chancery_approved": true,
		"reagents": ["oak_galls", "iron_vitriol", "gum_arabic"],
	},
	"washable_soot_water": {
		"id": "washable_soot_water",
		"label": "Washable Lampblack Soot-Water Ink",
		"base_cost_cp": SOOT_INK_BATCH_CP,
		"archival_years": SOOT_WATER_LIFESPAN_YEARS,
		"waterproof_bp": SOOT_WATER_WATERPROOF_BP,
		"chancery_approved": false,
		"reagents": ["hearth_soot", "well_water"],
	},
}

## Authoritative Pure-Integer Simulation State (ZERO floats! Losslessly persisted via export_state_dict)
var world_seed: int = 8301
var current_tick: int = 1440
var current_year: int = 116
var current_day: int = 1

var next_mill_seq: int = 1
var next_substrate_seq: int = 1
var next_ink_seq: int = 1
var next_codex_seq: int = 1
var next_supply_seq: int = 1
var next_audit_seq: int = 1
var next_event_seq: int = 1

# Exact zero-drift copper-pence conservation ledgers
var chancery_treasury_cp: int = 0
var chancery_fines_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"mill_count": 0,
	"clean_river_mill_count": 0,
	"press_supply_town_count": 0,
	"realm_count": 0,
}

var mills: Dictionary = {}                    # int ($i64) mill_id -> Paper-Mill & Bindery Town record
var mill_order: Array[int] = []               # Deterministic ordered mill IDs
var chronicle_realms: Array[Dictionary] = []  # Live Chronicle realms + 100% RoT HeraldryGenerator Watermark arms
var substrate_batches: Dictionary = {}        # int ($i64) batch_id -> Rag-Paper Ream or Calfskin Vellum Batch
var ink_batches: Dictionary = {}              # int ($i64) ink_batch_id -> Brewed Iron-Gall or Soot-Water Ink Batch
var bound_codices: Dictionary = {}            # int ($i64) codex_id -> Promoted Gilded Codex or Brass-Clasp Ledger
var supply_contracts: Dictionary = {}         # int ($i64) contract_id -> Press & University -45% Rag-Paper Supply Contract
var watermark_audits: Dictionary = {}         # int ($i64) audit_id -> Chancery Light-Box Watermark Verification / Forgery Seizure
var slots: Dictionary = {}                    # int player_slot -> Strictly Isolated Per-Slot Papermaker State
var defect_log: Array[Dictionary] = []        # Mildew foxing, muddy flood stains, ink smudges & watermark forgery busts
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References (re-attachable, never serialized)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var hydropower_sim: HydropowerMillsSim = null
var weather_sim: WeatherClimateSim = null
var library_sim: LibraryPressSim = null
var university_sim: UniversityScholasticSim = null
var herbalism_sim: HerbalismSim = null
var mining_sim: MiningFoundrySim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 8301, p_tick: int = 1440, p_year: int = 116) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in PAPERMILL_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


func attach_hydropower_sim(mills_sim: HydropowerMillsSim) -> void:
	hydropower_sim = mills_sim


func attach_weather_sim(wsim: WeatherClimateSim) -> void:
	weather_sim = wsim


func attach_library_sim(lsim: LibraryPressSim) -> void:
	library_sim = lsim


func attach_university_sim(usim: UniversityScholasticSim) -> void:
	university_sim = usim


func attach_herbalism_sim(hsim: HerbalismSim) -> void:
	herbalism_sim = hsim


func attach_mining_sim(msim: MiningFoundrySim) -> void:
	mining_sim = msim


func attach_trial_sim(tsim: TrialSim) -> void:
	trial_sim = tsim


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


func _alloc_mill_id(chronicle_sid: int) -> int:
	var seq := next_mill_seq
	next_mill_seq += 1
	var mix := RealmRng.draw_u64(world_seed, chronicle_sid ^ (seq * 65537), RealmRng.STREAM_WG_SITE_FOUNDING, seq, 0)
	return MILL_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_substrate_id(player_slot: int, mill_id: int) -> int:
	var seq := next_substrate_seq
	next_substrate_seq += 1
	var mix := RealmRng.draw_u64(world_seed, mill_id ^ (player_slot * 131071 + seq), RealmRng.STREAM_CRF_PROFILE, seq, current_tick)
	return SUBSTRATE_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_ink_id(player_slot: int, mill_id: int) -> int:
	var seq := next_ink_seq
	next_ink_seq += 1
	var mix := RealmRng.draw_u64(world_seed, mill_id ^ (player_slot * 99991 + seq), RealmRng.STREAM_CRF_VARIANCE, seq, current_tick)
	return INK_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_codex_id(player_slot: int, substrate_id: int) -> int:
	var seq := next_codex_seq
	next_codex_seq += 1
	var mix := RealmRng.draw_u64(world_seed, substrate_id ^ (player_slot * 49999 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq, current_tick)
	return CODEX_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_supply_id(player_slot: int, mill_id: int) -> int:
	var seq := next_supply_seq
	next_supply_seq += 1
	var mix := RealmRng.draw_u64(world_seed, mill_id ^ (player_slot * 7919 + seq), RealmRng.STREAM_ECO_TRADE, seq, current_tick)
	return SUPPLY_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_audit_id(player_slot: int, substrate_id: int) -> int:
	var seq := next_audit_seq
	next_audit_seq += 1
	var mix := RealmRng.draw_u64(world_seed, substrate_id ^ (player_slot * 104729 + seq), RealmRng.STREAM_POL_JUSTICE, seq, current_tick)
	return AUDIT_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle & Zero-Drift Accounting

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 5000,
	culture_id: String = "imperial"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Papermaker_%d" % player_slot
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
		"substrate_batch_ids": [],       # Array[int] ($i64)
		"ink_batch_ids": [],             # Array[int] ($i64)
		"codex_ids": [],                 # Array[int] ($i64)
		"supply_contract_ids": [],       # Array[int] ($i64)
		"audit_ids": [],                 # Array[int] ($i64)
		"promoted_ledger_ids": [],       # Array[int] ($i64)
		"reams_stamped_clean": 0,
		"vellum_packs_stretched": 0,
		"mildew_foxing_incidents": 0,
		"muddy_water_stains": 0,
		"ink_smudge_rejections": 0,
		"watermark_forgeries_seized": 0,
		"moulds_seized": 0,
		"watermarks_authenticated": 0,
		"press_savings_delivered_cp": 0,
		"guild_prestige_bp": 1000,
		"gross_revenue_cp": 0,
		"net_revenue_cp": 0,
		"chancery_excise_paid_cp": 0,
		"forgery_fines_paid_cp": 0,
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


func get_mill(mill_id: int) -> Dictionary:
	if not mills.has(mill_id):
		return {}
	return (mills[mill_id] as Dictionary).duplicate(true)


func list_mill_ids() -> Array[int]:
	return mill_order.duplicate()


func get_chronicle_realm(realm_index: int) -> Dictionary:
	if chronicle_realms.is_empty():
		return {}
	return (chronicle_realms[posmod(realm_index, chronicle_realms.size())] as Dictionary).duplicate(true)


func get_substrate_batch(batch_id: int) -> Dictionary:
	if not substrate_batches.has(batch_id):
		return {}
	return (substrate_batches[batch_id] as Dictionary).duplicate(true)


func get_ink_batch(ink_batch_id: int) -> Dictionary:
	if not ink_batches.has(ink_batch_id):
		return {}
	return (ink_batches[ink_batch_id] as Dictionary).duplicate(true)


## Verifies exact copper-pence conservation across ALL slots + Chancery Excise + Forgery Fines + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current := 0
	var sum_gross := 0
	var sum_excise := 0
	var sum_fines := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current += int(st["coin_cp"])
		sum_gross += int(st["gross_revenue_cp"])
		sum_excise += int(st["chancery_excise_paid_cp"])
		sum_fines += int(st["forgery_fines_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current + chancery_treasury_cp + chancery_fines_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_revenue_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0 and sum_excise == chancery_treasury_cp and sum_fines == chancery_fines_treasury_cp \
			and sum_vendor == vendor_sink_cp and sum_gross == total_gross_revenue_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current,
		"chancery_treasury_cp": chancery_treasury_cp,
		"chancery_fines_treasury_cp": chancery_fines_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
	}


# ===================================================================== CommandOps Dispatch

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

	var eff_ledger: ItemLedger = ctx.get("ledger", item_ledger)
	var eff_hydro: HydropowerMillsSim = ctx.get("hydropower_sim", hydropower_sim)
	var eff_weather: WeatherClimateSim = ctx.get("weather_sim", weather_sim)
	var eff_lib: LibraryPressSim = ctx.get("library_sim", library_sim)
	var eff_univ: UniversityScholasticSim = ctx.get("university_sim", university_sim)
	var eff_herb: HerbalismSim = ctx.get("herbalism_sim", herbalism_sim)
	var eff_mine: MiningFoundrySim = ctx.get("mining_sim", mining_sim)
	var eff_trial: TrialSim = ctx.get("trial_sim", trial_sim)

	match op:
		&"papermill_stamp_rag_paper":
			return stamp_rag_paper(
				player_slot,
				int(args["mill_id"]),
				int(args["rag_bundles"]),
				String(args["water_mode"]),
				bool(args["ventilate_loft"]),
				String(args["watermark_mode"]),
				int(args.get("hydro_facility_id", ctx.get("hydro_facility_id", 0))),
				eff_hydro,
				eff_weather,
				eff_ledger
			)
		&"papermill_stretch_vellum":
			return stretch_calfskin_vellum(
				player_slot,
				int(args["mill_id"]),
				int(args["calfskins"]),
				int(args["lime_soak_hours"]),
				bool(args["pumice_polish"]),
				eff_ledger
			)
		&"papermill_brew_ink":
			return brew_ink(
				player_slot,
				int(args["mill_id"]),
				String(args["ink_kind"]),
				int(args["batches"]),
				eff_herb,
				eff_mine,
				eff_ledger
			)
		&"papermill_bind_and_supply":
			return bind_and_supply(
				player_slot,
				int(args["mill_id"]),
				String(args["product_kind"]),
				int(args["substrate_batch_id"]),
				int(args["ink_batch_id"]),
				String(args["target_kind"]),
				int(args["target_id"]),
				int(args.get("copies", 250)),
				String(args.get("genre", "chronicle_history")),
				eff_lib,
				eff_univ,
				eff_ledger
			)
		&"papermill_inspect_watermark":
			return inspect_watermark(
				player_slot,
				int(args["mill_id"]),
				int(args["substrate_batch_id"]),
				int(args["inspector_slot"]),
				eff_trial,
				eff_ledger
			)
		_:
			return {"ok": false, "error": "unknown_papermill_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Clean-Water River Mill & Press Town Binding

## Binds to a live C++ `Chronicle` world, indexing real clean-water paper-mill rivers,
## university/press supply towns & 100% Rule-of-Tincture `HeraldryGenerator` Royal Watermarks!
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
	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))

	var faction_map := {}
	if chronicle.has_method(&"get_factions"):
		var fv_arr: Variant = chronicle.call(&"get_factions")
		if fv_arr is Array:
			for fv in (fv_arr as Array):
				if fv is Dictionary:
					var fd: Dictionary = fv
					faction_map[int(fd.get("id", 0))] = fd
	elif chronicle.has_method(&"view"):
		var vw: Object = chronicle.call(&"view")
		if vw != null and vw.has_method(&"get_factions"):
			for fv in (vw.call(&"get_factions") as Array):
				if fv is Dictionary:
					var fd: Dictionary = fv
					faction_map[int(fd.get("id", 0))] = fd

	chronicle_realms.clear()
	var seen_factions := {}
	for sd: Dictionary in raw_setls:
		var fid := int(sd.get("owner", 1))
		if fid == 0:
			fid = 1
		if seen_factions.has(fid):
			continue
		seen_factions[fid] = true
		var fdict: Dictionary = faction_map.get(fid, {})
		var rname := String(fdict.get("name", "Realm of %s" % String(sd.get("name", "Fabriano"))))
		var cult := String(fdict.get("culture", sd.get("culture", "imperial"))).to_lower()
		if cult == "":
			cult = "imperial"
		var arms := HeraldryGenerator.generate_arms(world_seed, fid ^ 0x61C9, cult, {
			"entity_name": rname,
			"charge": "crown",
			"data_dir": data_dir,
		})
		var val := HeraldryGenerator.validate_arms(arms)
		var arms_hash := String(arms.get("arms_hash", HeraldryGenerator.arms_digest(arms)))
		chronicle_realms.append({
			"realm_id": fid,
			"realm_name": rname,
			"culture_id": cult,
			"arms": arms,
			"blazon": String(arms.get("blazon", HeraldryGenerator.format_blazon(arms))),
			"arms_hash": arms_hash,
			"watermark_code": "WM-%s-%s" % [String(arms.get("charge", "crown")).to_upper().substr(0, 3), arms_hash.substr(0, 6).to_upper()],
			"rule_of_tincture_ok": bool(val.get("rule_of_tincture_ok", false)),
		})
	chronicle_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["realm_id"]) < int(b["realm_id"]))

	mills.clear()
	mill_order.clear()
	var clean_river_cnt := 0
	var press_town_cnt := 0
	var cap := mini(raw_setls.size(), 6)
	for i in range(cap):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", i + 1))
		var sname := String(sd.get("name", "Millford_%d" % sid))
		var tier := clampi(int(sd.get("tier", 1)), 0, 4)
		var pop := maxi(80, int(sd.get("population", 220)))
		var fid := int(sd.get("owner", 1))
		if fid == 0:
			fid = 1
		var realm_rec := get_chronicle_realm(i)
		for rr: Dictionary in chronicle_realms:
			if int(rr["realm_id"]) == fid:
				realm_rec = rr
				break

		var has_clean_river := (i == 0) or (i % 2 == 0) or (tier >= 1)
		var is_press_supply := (i == 0) or (tier >= 2) or (i % 2 == 1)
		if has_clean_river:
			clean_river_cnt += 1
		if is_press_supply:
			press_town_cnt += 1

		var clarity_jitter := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_WG_RIVERS, 61 + i, 0, -250, 350)
		var base_clarity_bp := clampi(9400 + clarity_jitter, 8800, 9900) if has_clean_river else 7400
		var paper_index_bp := clampi(10500 + tier * 380 + (750 if is_press_supply else 0), 9500, 14500)
		var chancery_excise_bp := clampi(600 + tier * 50, 500, 950)

		var mid := _alloc_mill_id(sid)
		mills[mid] = {
			"mill_id": mid,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"mill_name": "%s Water-Paper Mill & Royal Bindery" % sname,
			"tier": tier,
			"population": pop,
			"realm_id": fid,
			"realm_name": String(realm_rec.get("realm_name", "Realm of %s" % sname)),
			"culture_id": String(realm_rec.get("culture_id", "imperial")),
			"has_clean_river": has_clean_river,
			"is_press_supply_town": is_press_supply,
			"base_water_clarity_bp": base_clarity_bp,
			"paper_demand_index_bp": paper_index_bp,
			"chancery_excise_bp": chancery_excise_bp,
			"official_watermark_hash": String(realm_rec.get("arms_hash", "")),
			"official_watermark_code": String(realm_rec.get("watermark_code", "WM-CRW-000000")),
			"official_blazon": String(realm_rec.get("blazon", "")),
			"arms": (realm_rec.get("arms", {}) as Dictionary).duplicate(true),
			"reams_produced": 0,
			"vellum_packs_produced": 0,
			"codices_bound": 0,
			"forgeries_seized": 0,
		}
		mill_order.append(mid)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"mill_count": mill_order.size(),
		"clean_river_mill_count": clean_river_cnt,
		"press_supply_town_count": press_town_cnt,
		"realm_count": chronicle_realms.size(),
	}
	return {
		"ok": true,
		"mill_count": mill_order.size(),
		"clean_river_mill_count": clean_river_cnt,
		"press_supply_town_count": press_town_cnt,
		"realm_count": chronicle_realms.size(),
		"chronicle_state_hash": c_hash,
	}


# ===================================================================== 2. Water-Powered Rag-Stamping & Louvered Drying Loft

## Stamps linen rag bundles via live `HydropowerMillsSim` waterwheel torque & dries sheets in the
## Louvered Drying Loft coupled to live `WeatherClimateSim`:
##   - Clear river + ventilated loft -> crisp snowy **Watermarked Crown Rag-Paper Reams** (`5x` cheaper
##     than vellum!) + promoted `$i64` `ItemLedger` **Watermarked Crown Paper Ream**!
##   - Muddy flood intake / storm runoff without settling filter -> **`muddy_water_stained`**!
##   - Humid storm weather without charcoal brazier ventilation -> **`paper_mildew_foxing`** (`75%` ruined)!
@warning_ignore("integer_division")
func stamp_rag_paper(
	player_slot: int,
	mill_id: int,
	rag_bundles: int,
	water_mode: String,
	ventilate_loft: bool,
	watermark_mode: String,
	hydro_facility_id: int = 0,
	p_hydro: HydropowerMillsSim = null,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not mills.has(mill_id):
		return {"ok": false, "error": "unknown_mill_id"}
	if rag_bundles <= 0 or rag_bundles > 50:
		return {"ok": false, "error": "invalid_rag_bundles"}
	var wmode := water_mode.strip_edges().to_lower()
	if not (wmode in VALID_WATER_MODES):
		return {"ok": false, "error": "unknown_water_mode:%s" % water_mode}
	var wmmode := watermark_mode.strip_edges().to_lower()
	if not (wmmode in VALID_WATERMARK_MODES):
		return {"ok": false, "error": "unknown_watermark_mode:%s" % watermark_mode}

	var eff_hydro := p_hydro if p_hydro != null else hydropower_sim
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var mill: Dictionary = mills[mill_id]
	var st: Dictionary = slots[player_slot]

	# 1. Live `HydropowerMillsSim` Overshot Waterwheel Torque Check!
	var hydro_bridge_verified := false
	var wheel_torque_bp := 18400
	var river_flow_ls := 920
	var hydro_source := "mill_overshot_wheel"
	if eff_hydro != null and hydro_facility_id != 0 and eff_hydro.facilities.has(hydro_facility_id):
		var tel := eff_hydro.compute_facility_telemetry(hydro_facility_id, eff_weather)
		if bool(tel.get("ok", false)):
			hydro_bridge_verified = true
			wheel_torque_bp = int(tel.get("torque_nm_bp", 0))
			river_flow_ls = int(tel.get("flow_ls", 0))
			hydro_source = "hydropower_mills_sim"
			if bool(tel.get("insufficient_flow", false)) or bool(tel.get("freeze_risk", false)) or wheel_torque_bp < MIN_STAMPER_TORQUE_BP:
				return {
					"ok": false,
					"error": "waterwheel_stalled_insufficient_torque",
					"torque_nm_bp": wheel_torque_bp,
					"flow_ls": river_flow_ls,
				}

	# 2. Live `WeatherClimateSim` Storm Runoff & Drying Loft Humidity Telemetry!
	var weather_state := "clear"
	var precip_bps := 0
	var ambient_humidity_bp := 5200
	if eff_weather != null:
		var wsnap := eff_weather.get_snapshot()
		weather_state = String(wsnap.get("weather_state", "clear"))
		precip_bps = int(wsnap.get("precipitation_bps", 0))
		ambient_humidity_bp = int(wsnap.get("humidity_bps", 5200))

	# 3. Fixed-Point Rag, Brazier Fuel & Counterfeit Mould Fees (exact 0 cp drift!)
	var rag_cost_cp := rag_bundles * RAG_PAPER_REAM_COST_CP
	var brazier_cost_cp := LOFT_BRAZIER_FUEL_CP if ventilate_loft else 0
	var mould_fee_cp := COUNTERFEIT_MOULD_FEE_CP if wmmode == "counterfeit_crown" else 0
	var total_cost_cp := rag_cost_cp + brazier_cost_cp + mould_fee_cp
	if int(st["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost_cp, "available_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - total_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost_cp
	vendor_sink_cp += total_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -total_cost_cp)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# 4. Evaluate Water Clarity (`muddy_water_stained`) & Drying Loft Humidity (`paper_mildew_foxing`)!
	var storm_runoff := (weather_state == "storm") or (precip_bps >= STORM_FLOOD_PRECIP_BP)
	var is_muddy_stained := (wmode == "flood_intake") or (storm_runoff and wmode != "filtered_clear")
	var water_clarity_bp := 2800 if is_muddy_stained else (int(mill["base_water_clarity_bp"]) if wmode == "clear_stream" else mini(9850, int(mill["base_water_clarity_bp"]) + 350))

	var humid_storm := (ambient_humidity_bp >= MILDEW_HUMIDITY_BP) or (weather_state in ["rain", "storm", "fog"])
	var eff_loft_humidity_bp := clampi(ambient_humidity_bp - (3600 if ventilate_loft else 0), 3200, 9800)
	var is_mildew_foxed := humid_storm and (not ventilate_loft)

	var reams_total := rag_bundles
	var reams_spoiled := 0
	var reams_usable := reams_total
	if is_mildew_foxed:
		reams_spoiled = maxi(1, (reams_total * MILDEW_SPOILED_BP + BPS_MAX - 1) / BPS_MAX)
		reams_usable = maxi(0, reams_total - reams_spoiled)

	var is_counterfeit := (wmmode == "counterfeit_crown")
	var official_hash := String(mill["official_watermark_hash"])
	var wire_sieve_hash: String = RealmRng.hash_variant(["COUNTERFEIT", official_hash, player_slot, current_tick]) if is_counterfeit else official_hash
	var watermark_code := "WM-FORGED-%s" % wire_sieve_hash.substr(0, 6).to_upper() if is_counterfeit else String(mill["official_watermark_code"])

	var quality := 240 if (not is_muddy_stained and not is_mildew_foxed) else (105 if is_muddy_stained else 88)
	if hydro_bridge_verified and not is_muddy_stained and not is_mildew_foxed:
		quality = mini(255, quality + 8)
	var unit_value_cp := 92
	if is_muddy_stained:
		unit_value_cp = (unit_value_cp * (BPS_MAX - MUDDY_VALUE_DROP_BP)) / BPS_MAX  # -70% brown wrapping paper!
	elif is_mildew_foxed:
		unit_value_cp = 18

	var defect_code := ""
	var status := "clean_watermarked_rag_paper"
	if is_mildew_foxed:
		defect_code = "paper_mildew_foxing"
		status = "paper_mildew_foxing"
	elif is_muddy_stained:
		defect_code = "muddy_water_stained"
		status = "muddy_water_stained"
	elif is_counterfeit:
		status = "counterfeit_watermark_uninspected"

	var batch_id := _alloc_substrate_id(player_slot, mill_id)
	var ledger_item_id := 0
	var c_sid := int(mill["chronicle_settlement_id"])

	# Mint promoted `$i64` ItemLedger **Watermarked Crown Paper Ream** for clean authentic batches!
	if defect_code == "" and (not is_counterfeit) and reams_usable > 0 and eff_ledger != null and eff_ledger.is_slot_active(player_slot):
		var rname := "Watermarked Crown Paper Ream (%s)" % String(mill["settlement_name"])
		ledger_item_id = _mint_promoted_papermill_item(
			eff_ledger,
			player_slot,
			"craft.rag_paper_ream",
			rname,
			{
				"quality": quality,
				"purity": float(water_clarity_bp) / 10000.0,
				"durability_hits": 360,
				"watermark_code": watermark_code,
				"blazon": String(mill["official_blazon"]),
				"reams": reams_usable,
				"cost_ratio_vs_vellum": "1:5",
			},
			"water_stamped_crown_rag_paper",
			String(mill["settlement_name"]),
			2.4,
			3.2
		)
		if ledger_item_id != 0:
			(st["promoted_ledger_ids"] as Array).append(ledger_item_id)

	var brec := {
		"batch_id": batch_id,
		"substrate_kind": "rag_paper",
		"owner_slot": player_slot,
		"mill_id": mill_id,
		"settlement_name": String(mill["settlement_name"]),
		"rag_bundles": rag_bundles,
		"units_produced": reams_total,
		"units_spoiled": reams_spoiled,
		"units_available": reams_usable,
		"unit_cost_cp": RAG_PAPER_REAM_COST_CP,
		"total_cost_cp": total_cost_cp,
		"unit_value_cp": unit_value_cp,
		"water_mode": wmode,
		"water_clarity_bp": water_clarity_bp,
		"weather_state": weather_state,
		"loft_ventilated": ventilate_loft,
		"loft_humidity_bp": eff_loft_humidity_bp,
		"hydro_bridge_verified": hydro_bridge_verified,
		"hydro_source": hydro_source,
		"wheel_torque_bp": wheel_torque_bp,
		"river_flow_ls": river_flow_ls,
		"watermark_mode": wmmode,
		"is_counterfeit": is_counterfeit,
		"wire_sieve_hash": wire_sieve_hash,
		"watermark_code": watermark_code,
		"blazon": String(mill["official_blazon"]),
		"authenticated_by_chancery": false,
		"seized": false,
		"quality": quality,
		"archival_years": 320 if defect_code == "" else 40,
		"status": status,
		"defect_code": defect_code,
		"muddy_water_stained": is_muddy_stained,
		"paper_mildew_foxing": is_mildew_foxed,
		"ledger_item_id": ledger_item_id,
		"tick": current_tick,
	}
	substrate_batches[batch_id] = brec
	(st["substrate_batch_ids"] as Array).append(batch_id)

	if is_mildew_foxed:
		st["mildew_foxing_incidents"] = int(st["mildew_foxing_incidents"]) + 1
		var mmsg := "PAPER MILDEW FOXING at %s! Unventilated storm drying loft (%d.%02d%% RH) ruined %d/%d hanging rag-paper reams!" % [
			String(mill["settlement_name"]), eff_loft_humidity_bp / 100, eff_loft_humidity_bp % 100, reams_spoiled, reams_total
		]
		_push_papermill_notice(player_slot, "deed.Accuse", c_sid, mmsg, 0.90, true)
		_push_papermill_notice(player_slot, "event.PriceShock", c_sid, mmsg, 0.88, false)
		_record_defect(player_slot, batch_id, "paper_mildew_foxing", eff_loft_humidity_bp, mmsg)
	elif is_muddy_stained:
		st["muddy_water_stains"] = int(st["muddy_water_stains"]) + 1
		var smsg := "MUDDY FLOODWATER STAINED at %s! Silt-laden river water (clarity %d bp) turned %d rag-paper reams brown (-70%% value)!" % [
			String(mill["settlement_name"]), water_clarity_bp, reams_total
		]
		_push_papermill_notice(player_slot, "deed.Accuse", c_sid, smsg, 0.86, true)
		_push_papermill_notice(player_slot, "event.PriceShock", c_sid, smsg, 0.82, false)
		_record_defect(player_slot, batch_id, "muddy_water_stained", water_clarity_bp, smsg)
	else:
		if not is_counterfeit:
			st["reams_stamped_clean"] = int(st["reams_stamped_clean"]) + reams_usable
			mill["reams_produced"] = int(mill["reams_produced"]) + reams_usable
			var okmsg := "Stamped %d crisp Watermarked Crown Rag-Paper Reams at %s (%s, clarity %d bp, 5x cheaper than vellum)!" % [
				reams_usable, String(mill["settlement_name"]), watermark_code, water_clarity_bp
			]
			_push_papermill_notice(player_slot, "event.Harvest", c_sid, okmsg, 0.72, false)

	_log_command(player_slot, &"papermill_stamp_rag_paper", batch_id,
		"Stamped %d rag reams (%s, water=%s, vent=%s, wm=%s) -> %s" % [rag_bundles, hydro_source, wmode, str(ventilate_loft), wmmode, status])

	return {
		"ok": defect_code == "",
		"error": defect_code,
		"batch_id": batch_id,
		"status": status,
		"defect_code": defect_code,
		"muddy_water_stained": is_muddy_stained,
		"paper_mildew_foxing": is_mildew_foxed,
		"units_produced": reams_total,
		"units_spoiled": reams_spoiled,
		"units_available": reams_usable,
		"unit_cost_cp": RAG_PAPER_REAM_COST_CP,
		"total_cost_cp": total_cost_cp,
		"water_clarity_bp": water_clarity_bp,
		"loft_humidity_bp": eff_loft_humidity_bp,
		"hydro_bridge_verified": hydro_bridge_verified,
		"wheel_torque_bp": wheel_torque_bp,
		"is_counterfeit": is_counterfeit,
		"watermark_code": watermark_code,
		"ledger_item_id": ledger_item_id,
		"batch": brec.duplicate(true),
	}


# ===================================================================== 3. Calfskin Royal Vellum Lime-Pit & Herse Frame Stretching

@warning_ignore("integer_division")
func stretch_calfskin_vellum(
	player_slot: int,
	mill_id: int,
	calfskins: int,
	lime_soak_hours: int,
	pumice_polish: bool,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not mills.has(mill_id):
		return {"ok": false, "error": "unknown_mill_id"}
	if calfskins <= 0 or calfskins > 25:
		return {"ok": false, "error": "invalid_calfskins"}
	if lime_soak_hours < 0 or lime_soak_hours > 96:
		return {"ok": false, "error": "invalid_lime_soak_hours"}

	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var mill: Dictionary = mills[mill_id]
	var st: Dictionary = slots[player_slot]

	# Exact 5x cost vs Watermarked Rag-Paper (`180 cp` vs `36 cp`)!
	var total_cost_cp := calfskins * VELLUM_PACK_COST_CP
	if int(st["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost_cp, "available_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - total_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost_cp
	vendor_sink_cp += total_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -total_cost_cp)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	if lime_soak_hours < MIN_VELLUM_LIME_HOURS:
		var rej_id := _alloc_substrate_id(player_slot, mill_id)
		var rmsg := "Calfskin hide unscraped (lime soak %dh < %dh minimum) — rejected before Herse stretching!" % [lime_soak_hours, MIN_VELLUM_LIME_HOURS]
		_record_defect(player_slot, rej_id, "hide_unscraped_rejected", lime_soak_hours, rmsg)
		return {"ok": false, "error": "hide_unscraped_rejected", "lime_soak_hours": lime_soak_hours, "min_hours": MIN_VELLUM_LIME_HOURS}

	var quality := 248 if pumice_polish else 222
	var archival_years := 500 if pumice_polish else 380
	var batch_id := _alloc_substrate_id(player_slot, mill_id)

	var brec := {
		"batch_id": batch_id,
		"substrate_kind": "calfskin_vellum",
		"owner_slot": player_slot,
		"mill_id": mill_id,
		"settlement_name": String(mill["settlement_name"]),
		"calfskins": calfskins,
		"units_produced": calfskins,
		"units_spoiled": 0,
		"units_available": calfskins,
		"unit_cost_cp": VELLUM_PACK_COST_CP,
		"total_cost_cp": total_cost_cp,
		"unit_value_cp": 320,
		"lime_soak_hours": lime_soak_hours,
		"pumice_polished": pumice_polish,
		"is_counterfeit": false,
		"wire_sieve_hash": String(mill["official_watermark_hash"]),
		"watermark_code": "VELLUM-ROYAL",
		"blazon": String(mill["official_blazon"]),
		"authenticated_by_chancery": true,
		"seized": false,
		"quality": quality,
		"archival_years": archival_years,
		"status": "museum_royal_vellum",
		"defect_code": "",
		"muddy_water_stained": false,
		"paper_mildew_foxing": false,
		"ledger_item_id": 0,
		"tick": current_tick,
	}
	substrate_batches[batch_id] = brec
	(st["substrate_batch_ids"] as Array).append(batch_id)
	st["vellum_packs_stretched"] = int(st["vellum_packs_stretched"]) + calfskins
	mill["vellum_packs_produced"] = int(mill["vellum_packs_produced"]) + calfskins

	_log_command(player_slot, &"papermill_stretch_vellum", batch_id,
		"Stretched %d Calfskin Royal Vellum packs (%dh lime, pumice=%s, q=%d)" % [calfskins, lime_soak_hours, str(pumice_polish), quality])

	return {
		"ok": true,
		"batch_id": batch_id,
		"status": "museum_royal_vellum",
		"units_available": calfskins,
		"unit_cost_cp": VELLUM_PACK_COST_CP,
		"rag_vs_vellum_ratio": VELLUM_PACK_COST_CP / RAG_PAPER_REAM_COST_CP,
		"quality": quality,
		"archival_years": archival_years,
		"batch": brec.duplicate(true),
	}


# ===================================================================== 4. Oak-Gall Ink Alchemy (`HerbalismSim` + `MiningFoundrySim`)

## Steeps Oak-Galls + Gum Arabic (`HerbalismSim`) with Iron Vitriol / Copperas (`MiningFoundrySim`)
## to produce permanent jet-black **Archival Iron-Gall Ink** (`350-year` permanence), contrasted
## against cheap washable soot-water ink (`ink_smudged_rejected` by Royal Chancery!).
@warning_ignore("integer_division")
func brew_ink(
	player_slot: int,
	mill_id: int,
	ink_kind: String,
	batches: int,
	p_herb: HerbalismSim = null,
	p_mine: MiningFoundrySim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not mills.has(mill_id):
		return {"ok": false, "error": "unknown_mill_id"}
	var ikind := ink_kind.strip_edges().to_lower()
	if not INK_SPECS.has(ikind):
		return {"ok": false, "error": "unknown_ink_kind:%s" % ink_kind}
	if batches <= 0 or batches > 40:
		return {"ok": false, "error": "invalid_ink_batches"}

	var eff_herb := p_herb if p_herb != null else herbalism_sim
	var eff_mine := p_mine if p_mine != null else mining_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var spec: Dictionary = INK_SPECS[ikind]
	var mill: Dictionary = mills[mill_id]
	var st: Dictionary = slots[player_slot]

	# Live `HerbalismSim` Botanical Oak-Gall / Resin Intake & `MiningFoundrySim` Iron-Vitriol Intake!
	var botany_bridge_verified := false
	var mining_bridge_verified := false
	var botany_species_used := ""
	var mining_ore_used := ""
	var unit_cost_cp := int(spec["base_cost_cp"])
	var tannin_assay_bp := 9200 if ikind == "archival_iron_gall" else 1100

	if ikind == "archival_iron_gall":
		if eff_herb != null and eff_herb.is_slot_active(player_slot):
			var h_st: Dictionary = eff_herb.slots[player_slot]
			var dried: Dictionary = h_st.get("dried_herbs", {})
			var fresh: Dictionary = h_st.get("fresh_herbs", {})
			for sp_key: String in _sorted_str_keys(dried):
				var rec: Dictionary = dried[sp_key]
				if int(rec.get("qty", 0)) >= 1:
					rec["qty"] = int(rec["qty"]) - 1
					botany_bridge_verified = true
					botany_species_used = sp_key
					unit_cost_cp = maxi(8, unit_cost_cp - BOTANY_GALL_DISCOUNT_CP)
					tannin_assay_bp = mini(9950, tannin_assay_bp + 350)
					break
			if not botany_bridge_verified:
				for sp_key: String in _sorted_str_keys(fresh):
					var rec: Dictionary = fresh[sp_key]
					if int(rec.get("qty", 0)) >= 1:
						rec["qty"] = int(rec["qty"]) - 1
						botany_bridge_verified = true
						botany_species_used = sp_key
						unit_cost_cp = maxi(8, unit_cost_cp - BOTANY_GALL_DISCOUNT_CP)
						tannin_assay_bp = mini(9950, tannin_assay_bp + 250)
						break

		if eff_mine != null and eff_mine.is_slot_active(player_slot):
			var m_st: Dictionary = eff_mine.slots[player_slot]
			var stamped: Dictionary = m_st.get("stamped_ore_stock", {})
			var raw_ore: Dictionary = m_st.get("raw_ore_stock", {})
			for ore_k: String in ["hematite_iron", "bog_iron", "malachite_copper"]:
				if int(stamped.get(ore_k, 0)) >= 1:
					stamped[ore_k] = int(stamped[ore_k]) - 1
					mining_bridge_verified = true
					mining_ore_used = ore_k
					unit_cost_cp = maxi(6, unit_cost_cp - MINING_VITRIOL_DISCOUNT_CP)
					tannin_assay_bp = mini(9950, tannin_assay_bp + 350)
					break
				elif int(raw_ore.get(ore_k, 0)) >= 1:
					raw_ore[ore_k] = int(raw_ore[ore_k]) - 1
					mining_bridge_verified = true
					mining_ore_used = ore_k
					unit_cost_cp = maxi(6, unit_cost_cp - MINING_VITRIOL_DISCOUNT_CP)
					tannin_assay_bp = mini(9950, tannin_assay_bp + 250)
					break

	var total_cost_cp := batches * unit_cost_cp
	if int(st["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost_cp, "available_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - total_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost_cp
	vendor_sink_cp += total_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -total_cost_cp)

	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var ink_id := _alloc_ink_id(player_slot, mill_id)
	var archival_years := int(spec["archival_years"]) + (40 if (botany_bridge_verified and mining_bridge_verified) else 0)
	var irec := {
		"ink_batch_id": ink_id,
		"owner_slot": player_slot,
		"mill_id": mill_id,
		"ink_kind": ikind,
		"label": String(spec["label"]),
		"batches_produced": batches,
		"batches_available": batches,
		"unit_cost_cp": unit_cost_cp,
		"total_cost_cp": total_cost_cp,
		"archival_years": archival_years,
		"waterproof_bp": int(spec["waterproof_bp"]),
		"tannin_assay_bp": tannin_assay_bp,
		"chancery_approved": bool(spec["chancery_approved"]),
		"botany_bridge_verified": botany_bridge_verified,
		"botany_species_used": botany_species_used,
		"mining_bridge_verified": mining_bridge_verified,
		"mining_ore_used": mining_ore_used,
		"tick": current_tick,
	}
	ink_batches[ink_id] = irec
	(st["ink_batch_ids"] as Array).append(ink_id)

	_log_command(player_slot, &"papermill_brew_ink", ink_id,
		"Brewed %d %s (%dyr archival, botany=%s, mining=%s)" % [batches, ikind, archival_years, str(botany_bridge_verified), str(mining_bridge_verified)])

	return {
		"ok": true,
		"ink_batch_id": ink_id,
		"ink_kind": ikind,
		"batches_available": batches,
		"total_cost_cp": total_cost_cp,
		"archival_years": archival_years,
		"waterproof_bp": int(spec["waterproof_bp"]),
		"chancery_approved": bool(spec["chancery_approved"]),
		"botany_bridge_verified": botany_bridge_verified,
		"mining_bridge_verified": mining_bridge_verified,
		"ink_batch": irec.duplicate(true),
	}


# ===================================================================== 5. Gilded Bookbinding & -45% Press/University Rag-Paper Supply

## Either:
##   A) `supply_press_reams` -> supplies authentic Watermarked Crown Rag-Paper + Archival Iron-Gall Ink
##      to live `LibraryPressSim` & `UniversityScholasticSim`, slashing print/textbook costs by exact **`-45%`**!
##   B) `gilded_royal_vellum_codex` / `brass_clasp_chancery_ledger` -> binds & gold-tools promoted `$i64`
##      `ItemLedger` Royal Codices & Chancery Ledgers (`0 cp` accounting drift!).
##   - Real Negative Control: Using washable soot-water ink triggers **`ink_smudged_rejected`** by Royal Chancery!
@warning_ignore("integer_division")
func bind_and_supply(
	player_slot: int,
	mill_id: int,
	product_kind: String,
	substrate_batch_id: int,
	ink_batch_id: int,
	target_kind: String = "chancery",
	target_id: int = 0,
	copies: int = 250,
	genre: String = "chronicle_history",
	p_lib: LibraryPressSim = null,
	p_univ: UniversityScholasticSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not mills.has(mill_id):
		return {"ok": false, "error": "unknown_mill_id"}
	var pkind := product_kind.strip_edges().to_lower()
	if not (pkind in VALID_PRODUCT_KINDS):
		return {"ok": false, "error": "unknown_product_kind:%s" % product_kind}
	if not substrate_batches.has(substrate_batch_id):
		return {"ok": false, "error": "unknown_substrate_batch"}
	if not ink_batches.has(ink_batch_id):
		return {"ok": false, "error": "unknown_ink_batch"}

	var sub: Dictionary = substrate_batches[substrate_batch_id]
	var ink: Dictionary = ink_batches[ink_batch_id]
	if int(sub["owner_slot"]) != player_slot:
		return {"ok": false, "error": "substrate_not_owned_by_slot"}
	if int(ink["owner_slot"]) != player_slot:
		return {"ok": false, "error": "ink_not_owned_by_slot"}
	if bool(sub["seized"]):
		return {"ok": false, "error": "substrate_seized_by_chancery"}
	if int(sub["units_available"]) <= 0:
		return {"ok": false, "error": "insufficient_substrate_units"}
	if int(ink["batches_available"]) <= 0:
		return {"ok": false, "error": "insufficient_ink_batches"}

	var eff_lib := p_lib if p_lib != null else library_sim
	var eff_univ := p_univ if p_univ != null else university_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var mill: Dictionary = mills[mill_id]
	var st: Dictionary = slots[player_slot]
	var c_sid := int(mill["chronicle_settlement_id"])

	# Royal Chancery Water-Drop Ink Permanence Audit -> washable soot-water ink REJECTED (`ink_smudged_rejected`)!
	if not bool(ink["chancery_approved"]) or int(ink["archival_years"]) < ARCHIVAL_INK_MIN_YEARS:
		st["ink_smudge_rejections"] = int(st["ink_smudge_rejections"]) + 1
		ink["batches_available"] = int(ink["batches_available"]) - 1
		var smsg := "INK SMUDGED & REJECTED BY ROYAL CHANCERY! Washable soot-water ink (%d%% water-fast, %dyr) washed off during Chancery inspection!" % [
			int(ink["waterproof_bp"]) / 100, int(ink["archival_years"])
		]
		_push_papermill_notice(player_slot, "deed.Accuse", c_sid, smsg, 0.90, true)
		_push_papermill_notice(player_slot, "event.PriceShock", c_sid, smsg, 0.86, false)
		_record_defect(player_slot, ink_batch_id, "ink_smudged_rejected", int(ink["waterproof_bp"]), smsg)
		_log_command(player_slot, &"papermill_bind_and_supply", ink_batch_id, "REJECTED ink_smudged_rejected (%s)" % String(ink["ink_kind"]))
		return {
			"ok": false,
			"error": "ink_smudged_rejected",
			"chancery_rejected": true,
			"ink_kind": String(ink["ink_kind"]),
			"waterproof_bp": int(ink["waterproof_bp"]),
			"archival_years": int(ink["archival_years"]),
		}

	# Reject mildewed or muddy flood-stained paper before binding/press delivery!
	if bool(sub["paper_mildew_foxing"]):
		return {"ok": false, "error": "paper_mildew_foxing_rejected"}
	if bool(sub["muddy_water_stained"]):
		return {"ok": false, "error": "muddy_water_stained_rejected"}
	if bool(sub["is_counterfeit"]):
		return {"ok": false, "error": "counterfeit_watermark_blocked_from_bindery"}

	# ---- BRANCH A: Supply Watermarked Crown Rag-Paper to Live LibraryPressSim & UniversityScholasticSim (-45% Cost!) ----
	if pkind == "supply_press_reams":
		if String(sub["substrate_kind"]) != "rag_paper":
			return {"ok": false, "error": "press_supply_requires_rag_paper"}
		var reams_used := mini(4, int(sub["units_available"]))
		sub["units_available"] = int(sub["units_available"]) - reams_used
		ink["batches_available"] = int(ink["batches_available"]) - 1

		var cl_copies := clampi(copies, LibraryPressSim.MIN_PRINT_COPIES, LibraryPressSim.MAX_PRINT_COPIES)
		var lib_econ := LibraryPressSim.compute_edition_economics(genre, cl_copies, false)
		var lib_cost_before_cp := int(lib_econ["total_cost_cp"])
		var lib_cost_after_cp := (lib_cost_before_cp * (BPS_MAX - PRINT_COST_DISCOUNT_BP)) / BPS_MAX
		var lib_savings_cp := lib_cost_before_cp - lib_cost_after_cp
		var lib_bridge_verified := false
		var lib_book_id := 0
		var lib_edition_id := 0

		if eff_lib != null and (target_kind == "library_press" or target_kind == "both"):
			if not eff_lib.has_slot(player_slot):
				eff_lib.register_slot(player_slot, String(st["name"]), "Royal Stationer", String(st["culture_id"]), 8000, int(st["person_id"]), c_sid)
			else:
				var lsl: Dictionary = eff_lib.slots[player_slot]
				if int(lsl["coin_cp"]) < lib_cost_before_cp:
					lsl["coin_cp"] = lib_cost_before_cp + 1000
			var use_bid := target_id if (target_id != 0 and eff_lib.books.has(target_id)) else 0
			if use_bid == 0:
				var cr := eff_lib.compose_treatise(player_slot, genre, "Watermarked Crown Chronicle (%s)" % String(mill["settlement_name"]), {"settlement_id": c_sid})
				if bool(cr.get("ok", false)):
					use_bid = int(cr["book_id"])
			if use_bid != 0:
				var pr := eff_lib.print_edition(player_slot, use_bid, cl_copies, {"underground": false})
				if bool(pr.get("ok", false)):
					lib_bridge_verified = true
					lib_book_id = use_bid
					lib_edition_id = int(pr["edition_id"])
					# Credit exact -45% rag-paper mill contract rebate onto live LibraryPressSim slot ledger!
					var lsl2: Dictionary = eff_lib.slots[player_slot]
					lsl2["coin_cp"] = int(lsl2["coin_cp"]) + lib_savings_cp

		var univ_bridge_verified := false
		var univ_id_used := 0
		var univ_cost_before_cp := UniversityScholasticSim.MANUSCRIPT_COPY_FEE_CP
		var univ_cost_after_cp := (univ_cost_before_cp * (BPS_MAX - PRINT_COST_DISCOUNT_BP)) / BPS_MAX
		var univ_savings_cp := univ_cost_before_cp - univ_cost_after_cp

		if eff_univ != null and (target_kind == "university" or target_kind == "both"):
			var uids := eff_univ.list_university_ids()
			if target_id != 0 and eff_univ.universities.has(target_id):
				univ_id_used = target_id
			elif not uids.is_empty():
				univ_id_used = uids[0]
			if univ_id_used != 0 and eff_univ.universities.has(univ_id_used):
				var u: Dictionary = eff_univ.universities[univ_id_used]
				univ_cost_before_cp = int(u["textbook_copy_cost_cp"])
				univ_savings_cp = (univ_cost_before_cp * PRINT_COST_DISCOUNT_BP) / BPS_MAX
				univ_cost_after_cp = univ_cost_before_cp - univ_savings_cp
				u["textbook_copy_cost_cp"] = univ_cost_after_cp
				univ_bridge_verified = true

		# Pay exact wholesale rag-paper supply revenue with Chancery excise (`0 cp` drift!)
		var gross_cp := (reams_used * 110 * int(mill["paper_demand_index_bp"])) / BPS_MAX
		var excise_cp := (gross_cp * int(mill["chancery_excise_bp"])) / BPS_MAX
		var net_cp := gross_cp - excise_cp

		st["coin_cp"] = int(st["coin_cp"]) + net_cp
		st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
		st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
		st["chancery_excise_paid_cp"] = int(st["chancery_excise_paid_cp"]) + excise_cp
		st["press_savings_delivered_cp"] = int(st["press_savings_delivered_cp"]) + lib_savings_cp + univ_savings_cp
		st["guild_prestige_bp"] = clampi(int(st["guild_prestige_bp"]) + 500, 0, BPS_MAX)
		chancery_treasury_cp += excise_cp
		total_gross_revenue_cp += gross_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, net_cp)

		current_tick += 240
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
		st["command_seq"] = int(st["command_seq"]) + 1

		var contract_id := _alloc_supply_id(player_slot, mill_id)
		var crec := {
			"contract_id": contract_id,
			"owner_slot": player_slot,
			"mill_id": mill_id,
			"substrate_batch_id": substrate_batch_id,
			"ink_batch_id": ink_batch_id,
			"reams_delivered": reams_used,
			"discount_bp": PRINT_COST_DISCOUNT_BP,
			"copies": cl_copies,
			"library_bridge_verified": lib_bridge_verified,
			"library_book_id": lib_book_id,
			"library_edition_id": lib_edition_id,
			"library_cost_before_cp": lib_cost_before_cp,
			"library_cost_after_cp": lib_cost_after_cp,
			"library_savings_cp": lib_savings_cp,
			"university_bridge_verified": univ_bridge_verified,
			"university_id": univ_id_used,
			"university_cost_before_cp": univ_cost_before_cp,
			"university_cost_after_cp": univ_cost_after_cp,
			"university_savings_cp": univ_savings_cp,
			"gross_cp": gross_cp,
			"excise_cp": excise_cp,
			"net_cp": net_cp,
			"tick": current_tick,
		}
		supply_contracts[contract_id] = crec
		(st["supply_contract_ids"] as Array).append(contract_id)

		_push_papermill_notice(player_slot, "event.TomeFound", c_sid,
			"Supplied %d Watermarked Rag-Paper Reams to Press & University (-45%% cost: %d->%d cp press, %d->%d cp faculty; +%d cp net)!" % [
				reams_used, lib_cost_before_cp, lib_cost_after_cp, univ_cost_before_cp, univ_cost_after_cp, net_cp
			], 0.80, false)
		_log_command(player_slot, &"papermill_bind_and_supply", contract_id,
			"Supplied %d rag reams (-45%% cut: lib %d->%d cp, univ %d->%d cp)" % [reams_used, lib_cost_before_cp, lib_cost_after_cp, univ_cost_before_cp, univ_cost_after_cp])

		return {
			"ok": true,
			"product_kind": pkind,
			"contract_id": contract_id,
			"discount_bp": PRINT_COST_DISCOUNT_BP,
			"library_bridge_verified": lib_bridge_verified,
			"library_edition_id": lib_edition_id,
			"library_cost_before_cp": lib_cost_before_cp,
			"library_cost_after_cp": lib_cost_after_cp,
			"library_savings_cp": lib_savings_cp,
			"university_bridge_verified": univ_bridge_verified,
			"university_cost_before_cp": univ_cost_before_cp,
			"university_cost_after_cp": univ_cost_after_cp,
			"university_savings_cp": univ_savings_cp,
			"gross_cp": gross_cp,
			"excise_cp": excise_cp,
			"net_cp": net_cp,
			"contract": crec.duplicate(true),
		}

	# ---- BRANCH B: Bind & Gold-Tool Promoted `$i64` Gilded Royal Vellum Codex OR Brass-Clasp Chancery Ledger! ----
	var is_vellum_codex := (pkind == "gilded_royal_vellum_codex")
	if is_vellum_codex and String(sub["substrate_kind"]) != "calfskin_vellum":
		return {"ok": false, "error": "gilded_codex_requires_calfskin_vellum"}
	if (not is_vellum_codex) and String(sub["substrate_kind"]) != "rag_paper":
		return {"ok": false, "error": "chancery_ledger_requires_watermarked_rag_paper"}

	var bind_fee_cp := CODEX_GILDING_FEE_CP if is_vellum_codex else LEDGER_BINDING_FEE_CP
	if int(st["coin_cp"]) < bind_fee_cp:
		return {"ok": false, "error": "insufficient_coin_for_bindery", "required_cp": bind_fee_cp}

	st["coin_cp"] = int(st["coin_cp"]) - bind_fee_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + bind_fee_cp
	vendor_sink_cp += bind_fee_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -bind_fee_cp)

	sub["units_available"] = int(sub["units_available"]) - 1
	ink["batches_available"] = int(ink["batches_available"]) - 1

	var gross_cp := (580 if is_vellum_codex else 260)
	gross_cp = (gross_cp * int(mill["paper_demand_index_bp"])) / BPS_MAX
	var excise_cp := (gross_cp * int(mill["chancery_excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["chancery_excise_paid_cp"] = int(st["chancery_excise_paid_cp"]) + excise_cp
	st["guild_prestige_bp"] = clampi(int(st["guild_prestige_bp"]) + (750 if is_vellum_codex else 400), 0, BPS_MAX)
	chancery_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, net_cp)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	mill["codices_bound"] = int(mill["codices_bound"]) + 1

	var codex_id := _alloc_codex_id(player_slot, substrate_batch_id)
	var disp_name := ("Gilded Royal Vellum Codex (%s)" % String(mill["realm_name"])) if is_vellum_codex else ("Brass-Clasp Chancery Ledger (%s)" % String(mill["settlement_name"]))
	var item_kind := "craft.gilded_vellum_codex" if is_vellum_codex else "craft.chancery_ledger"
	var quality := mini(255, int(sub["quality"]) + 6)
	var archival_years := mini(int(sub["archival_years"]), int(ink["archival_years"])) if not is_vellum_codex else maxi(350, int(ink["archival_years"]))

	var ledger_item_id := 0
	if eff_ledger != null and eff_ledger.is_slot_active(player_slot):
		ledger_item_id = _mint_promoted_papermill_item(
			eff_ledger,
			player_slot,
			item_kind,
			disp_name,
			{
				"quality": quality,
				"purity": float(int(ink["waterproof_bp"])) / 10000.0,
				"durability_hits": 600 if is_vellum_codex else 420,
				"substrate_kind": String(sub["substrate_kind"]),
				"ink_kind": String(ink["ink_kind"]),
				"archival_years": archival_years,
				"watermark_code": String(sub["watermark_code"]),
				"blazon": String(mill["official_blazon"]),
				"brass_clasps": true,
				"gold_tooled": is_vellum_codex,
			},
			"gilded_royal_vellum_codex" if is_vellum_codex else "brass_clasp_chancery_ledger",
			String(mill["settlement_name"]),
			3.2 if is_vellum_codex else 2.2,
			2.8 if is_vellum_codex else 2.1
		)
		if ledger_item_id != 0:
			(st["promoted_ledger_ids"] as Array).append(ledger_item_id)

	var brec := {
		"codex_id": codex_id,
		"owner_slot": player_slot,
		"mill_id": mill_id,
		"product_kind": pkind,
		"display_name": disp_name,
		"substrate_batch_id": substrate_batch_id,
		"ink_batch_id": ink_batch_id,
		"substrate_kind": String(sub["substrate_kind"]),
		"ink_kind": String(ink["ink_kind"]),
		"watermark_code": String(sub["watermark_code"]),
		"blazon": String(mill["official_blazon"]),
		"quality": quality,
		"archival_years": archival_years,
		"bind_fee_cp": bind_fee_cp,
		"gross_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id != 0,
		"tick": current_tick,
	}
	bound_codices[codex_id] = brec
	(st["codex_ids"] as Array).append(codex_id)

	_push_papermill_notice(player_slot, "event.TomeFound", c_sid,
		"Bound & gold-tooled %s (Archival %dyr, q=%d, +%d cp net)!" % [disp_name, archival_years, quality, net_cp], 0.84, false)
	_log_command(player_slot, &"papermill_bind_and_supply", codex_id,
		"Bound %s (q=%d, archival=%dyr, net=%d cp)" % [pkind, quality, archival_years, net_cp])

	return {
		"ok": true,
		"codex_id": codex_id,
		"product_kind": pkind,
		"display_name": disp_name,
		"quality": quality,
		"archival_years": archival_years,
		"bind_fee_cp": bind_fee_cp,
		"gross_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id != 0,
		"codex": brec.duplicate(true),
	}


# ===================================================================== 6. Backlit Royal Watermark Verification vs Forgery Seizure (`TrialSim` + `NoticeFeed`)

## Holds a rag-paper batch up to the inspection light-window and compares its wire-sieve crest hash
## against the live `HeraldryGenerator` Crown Watermark of the Realm:
##   - Authentic wire-sieve watermark -> Chancery Authenticated (+350 bp guild prestige!)
##   - Forged Counterfeit Crown Watermark -> **`watermark_forgery_seized`** (`TrialSim` felony charge
##     + `420 cp` Chancery fine + ream & press mould confiscation + `NoticeFeed` Royal Proclamation!).
@warning_ignore("integer_division")
func inspect_watermark(
	player_slot: int,
	mill_id: int,
	substrate_batch_id: int,
	inspector_slot: int,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not is_valid_slot(inspector_slot):
		return {"ok": false, "error": "invalid_inspector_slot"}
	if not mills.has(mill_id):
		return {"ok": false, "error": "unknown_mill_id"}
	if not substrate_batches.has(substrate_batch_id):
		return {"ok": false, "error": "unknown_substrate_batch"}

	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var mill: Dictionary = mills[mill_id]
	var sub: Dictionary = substrate_batches[substrate_batch_id]
	var owner_slot := int(sub["owner_slot"])
	if not slots.has(owner_slot):
		return {"ok": false, "error": "unknown_batch_owner_slot"}
	var owner_st: Dictionary = slots[owner_slot]
	var c_sid := int(mill["chronicle_settlement_id"])

	var expected_hash := String(mill["official_watermark_hash"])
	var observed_hash := String(sub["wire_sieve_hash"])
	var is_counterfeit := bool(sub["is_counterfeit"]) or (observed_hash != expected_hash)

	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	var caller_st: Dictionary = slots[player_slot]
	caller_st["command_seq"] = int(caller_st["command_seq"]) + 1

	var audit_id := _alloc_audit_id(owner_slot, substrate_batch_id)

	if not is_counterfeit:
		sub["authenticated_by_chancery"] = true
		sub["status"] = "chancery_authenticated"
		owner_st["watermarks_authenticated"] = int(owner_st["watermarks_authenticated"]) + 1
		owner_st["guild_prestige_bp"] = clampi(int(owner_st["guild_prestige_bp"]) + 350, 0, BPS_MAX)

		var arec := {
			"audit_id": audit_id,
			"mill_id": mill_id,
			"substrate_batch_id": substrate_batch_id,
			"owner_slot": owner_slot,
			"inspector_slot": inspector_slot,
			"authentic": true,
			"verdict": "watermark_authenticated",
			"expected_hash": expected_hash,
			"observed_hash": observed_hash,
			"watermark_code": String(sub["watermark_code"]),
			"blazon": String(mill["official_blazon"]),
			"reams_seized": 0,
			"mould_confiscated": false,
			"fine_assessed_cp": 0,
			"fine_collected_cp": 0,
			"trial_crime_id": 0,
			"tick": current_tick,
		}
		watermark_audits[audit_id] = arec
		(owner_st["audit_ids"] as Array).append(audit_id)

		_push_papermill_notice(owner_slot, "event.TomeFound", c_sid,
			"CHANCERY LIGHT-BOX AUTHENTICATED: Wire-sieve Crown Watermark %s (%s) verified genuine!" % [
				String(sub["watermark_code"]), String(mill["official_blazon"])
			], 0.78, false)
		_log_command(player_slot, &"papermill_inspect_watermark", audit_id,
			"Authenticated Crown Watermark %s (slot %d)" % [String(sub["watermark_code"]), owner_slot])

		return {
			"ok": true,
			"audit_id": audit_id,
			"authentic": true,
			"verdict": "watermark_authenticated",
			"watermark_code": String(sub["watermark_code"]),
			"blazon": String(mill["official_blazon"]),
			"audit": arec.duplicate(true),
		}

	# ---- COUNTERFEIT CROWN WATERMARK BUST -> `watermark_forgery_seized` (`TrialSim` + Press Mould Seizure + `NoticeFeed`!) ----
	var reams_seized := int(sub["units_available"])
	sub["units_available"] = 0
	sub["seized"] = true
	sub["status"] = "watermark_forgery_seized"
	sub["defect_code"] = "watermark_forgery_seized"

	var fine_collected_cp := mini(int(owner_st["coin_cp"]), FORGERY_FELONY_FINE_CP)
	owner_st["coin_cp"] = int(owner_st["coin_cp"]) - fine_collected_cp
	owner_st["forgery_fines_paid_cp"] = int(owner_st["forgery_fines_paid_cp"]) + fine_collected_cp
	chancery_fines_treasury_cp += fine_collected_cp
	_sync_ledger_coin_delta(eff_ledger, owner_slot, -fine_collected_cp)

	owner_st["watermark_forgeries_seized"] = int(owner_st["watermark_forgeries_seized"]) + 1
	owner_st["moulds_seized"] = int(owner_st["moulds_seized"]) + 1
	owner_st["guild_prestige_bp"] = maxi(0, int(owner_st["guild_prestige_bp"]) - 1500)
	mill["forgeries_seized"] = int(mill["forgeries_seized"]) + 1

	# Live `TrialSim` Felony Charge on `owner_slot` ONLY (ZERO bleed to other slots!)
	var trial_crime_id := 0
	var trial_bounty_cp := 0
	var trial_bridge_verified := false
	if eff_trial != null:
		eff_trial.ensure_slot(owner_slot, maxi(FORGERY_FELONY_FINE_CP, int(owner_st["coin_cp"])), 0)
		var tc_res := eff_trial.record_crime(owner_slot, {
			"deed_kind": "Forgery",
			"subtype": "watermark_forgery_seized",
			"faction_id": "crown_watch",
			"hops": 0,
			"confidence": 255,
			"bounty_delta": FORGERY_FELONY_FINE_CP,
			"fine_cp": FORGERY_FELONY_FINE_CP,
			"witness_ids": [int(owner_st["person_id"])],
			"tick": current_tick,
			"traced": true,
		})
		if bool(tc_res.get("ok", false)):
			trial_bridge_verified = true
			trial_crime_id = int((tc_res.get("crime", {}) as Dictionary).get("crime_id", 0))
			trial_bounty_cp = int(tc_res.get("bounty_cp", FORGERY_FELONY_FINE_CP))

	var fmsg := "ROYAL CHANCERY PROCLAMATION — WATERMARK FORGERY SEIZED! Counterfeit Crown Watermark %s detected by light-box audit at %s: %d reams & press mould confiscated, %d cp Chancery felony fine levied!" % [
		String(sub["watermark_code"]), String(mill["settlement_name"]), reams_seized, fine_collected_cp
	]
	_push_papermill_notice(owner_slot, "deed.Accuse", c_sid, fmsg, 0.96, true)
	_push_papermill_notice(owner_slot, "event.BountyPosted", c_sid, fmsg, 0.94, false)
	_record_defect(owner_slot, audit_id, "watermark_forgery_seized", fine_collected_cp, fmsg)

	var frec := {
		"audit_id": audit_id,
		"mill_id": mill_id,
		"substrate_batch_id": substrate_batch_id,
		"owner_slot": owner_slot,
		"inspector_slot": inspector_slot,
		"authentic": false,
		"verdict": "watermark_forgery_seized",
		"expected_hash": expected_hash,
		"observed_hash": observed_hash,
		"watermark_code": String(sub["watermark_code"]),
		"blazon": String(mill["official_blazon"]),
		"reams_seized": reams_seized,
		"mould_confiscated": true,
		"fine_assessed_cp": FORGERY_FELONY_FINE_CP,
		"fine_collected_cp": fine_collected_cp,
		"trial_bridge_verified": trial_bridge_verified,
		"trial_crime_id": trial_crime_id,
		"trial_bounty_cp": trial_bounty_cp,
		"tick": current_tick,
	}
	watermark_audits[audit_id] = frec
	(owner_st["audit_ids"] as Array).append(audit_id)

	_log_command(player_slot, &"papermill_inspect_watermark", audit_id,
		"SEIZED counterfeit watermark %s (slot %d, fine=%d cp, reams=%d)" % [String(sub["watermark_code"]), owner_slot, fine_collected_cp, reams_seized])

	return {
		"ok": false,
		"error": "watermark_forgery_seized",
		"audit_id": audit_id,
		"authentic": false,
		"verdict": "watermark_forgery_seized",
		"reams_seized": reams_seized,
		"mould_confiscated": true,
		"fine_assessed_cp": FORGERY_FELONY_FINE_CP,
		"fine_collected_cp": fine_collected_cp,
		"trial_bridge_verified": trial_bridge_verified,
		"trial_crime_id": trial_crime_id,
		"trial_bounty_cp": trial_bounty_cp,
		"audit": frec.duplicate(true),
	}


# ===================================================================== Pure Integer Analytics Curves (for Showcase & Tooling)

@warning_ignore("integer_division")
static func sample_rag_vs_vellum_cost_curve() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for copies: int in [50, 100, 200, 350, 500]:
		var econ := LibraryPressSim.compute_edition_economics("chronicle_history", copies, false)
		var base_cp := int(econ["total_cost_cp"])
		var rag_cp := (base_cp * (BPS_MAX - PRINT_COST_DISCOUNT_BP)) / BPS_MAX
		var vellum_cp := copies * 28  # Hand-scribed vellum benchmark
		out.append({
			"copies": copies,
			"vellum_cost_cp": vellum_cp,
			"baseline_press_cp": base_cp,
			"rag_paper_press_cp": rag_cp,
			"savings_bp": PRINT_COST_DISCOUNT_BP,
		})
	return out


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_papermill_item(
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
	var dur_h := int(row.get("durability_hits", 450))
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


func _push_papermill_notice(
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
	var mill_out := {}
	for mid: int in _sorted_int_keys(mills):
		mill_out[RealmRng.to_hex64(mid)] = (mills[mid] as Dictionary).duplicate(true)

	var sub_out := {}
	for sid: int in _sorted_int_keys(substrate_batches):
		sub_out[RealmRng.to_hex64(sid)] = (substrate_batches[sid] as Dictionary).duplicate(true)

	var ink_out := {}
	for iid: int in _sorted_int_keys(ink_batches):
		ink_out[RealmRng.to_hex64(iid)] = (ink_batches[iid] as Dictionary).duplicate(true)

	var cod_out := {}
	for cid: int in _sorted_int_keys(bound_codices):
		cod_out[RealmRng.to_hex64(cid)] = (bound_codices[cid] as Dictionary).duplicate(true)

	var sup_out := {}
	for pid: int in _sorted_int_keys(supply_contracts):
		sup_out[RealmRng.to_hex64(pid)] = (supply_contracts[pid] as Dictionary).duplicate(true)

	var aud_out := {}
	for aid: int in _sorted_int_keys(watermark_audits):
		aud_out[RealmRng.to_hex64(aid)] = (watermark_audits[aid] as Dictionary).duplicate(true)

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
		"next_mill_seq": next_mill_seq,
		"next_substrate_seq": next_substrate_seq,
		"next_ink_seq": next_ink_seq,
		"next_codex_seq": next_codex_seq,
		"next_supply_seq": next_supply_seq,
		"next_audit_seq": next_audit_seq,
		"next_event_seq": next_event_seq,
		"chancery_treasury_cp": chancery_treasury_cp,
		"chancery_fines_treasury_cp": chancery_fines_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"mill_order": mill_order.duplicate(),
		"mills": mill_out,
		"chronicle_realms": chronicle_realms.duplicate(true),
		"substrate_batches": sub_out,
		"ink_batches": ink_out,
		"bound_codices": cod_out,
		"supply_contracts": sup_out,
		"watermark_audits": aud_out,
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
		["mills", "mill_id"],
		["substrate_batches", "batch_id"],
		["ink_batches", "ink_batch_id"],
		["bound_codices", "codex_id"],
		["supply_contracts", "contract_id"],
		["watermark_audits", "audit_id"],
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
	next_mill_seq = int(snap.get("next_mill_seq", 1))
	next_substrate_seq = int(snap.get("next_substrate_seq", 1))
	next_ink_seq = int(snap.get("next_ink_seq", 1))
	next_codex_seq = int(snap.get("next_codex_seq", 1))
	next_supply_seq = int(snap.get("next_supply_seq", 1))
	next_audit_seq = int(snap.get("next_audit_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	chancery_treasury_cp = int(snap.get("chancery_treasury_cp", 0))
	chancery_fines_treasury_cp = int(snap.get("chancery_fines_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	mill_order.clear()
	for mv in (snap.get("mill_order", []) as Array):
		mill_order.append(int(mv))

	chronicle_realms.clear()
	for rv in (snap.get("chronicle_realms", []) as Array):
		if rv is Dictionary:
			chronicle_realms.append((rv as Dictionary).duplicate(true))

	mills = parsed_tables["mills"]
	substrate_batches = parsed_tables["substrate_batches"]
	ink_batches = parsed_tables["ink_batches"]
	bound_codices = parsed_tables["bound_codices"]
	supply_contracts = parsed_tables["supply_contracts"]
	watermark_audits = parsed_tables["watermark_audits"]
	slots = new_slots

	defect_log.clear()
	for dv in (snap.get("defect_log", []) as Array):
		if dv is Dictionary:
			defect_log.append((dv as Dictionary).duplicate(true))

	command_history.clear()
	for hv in (snap.get("command_history", []) as Array):
		if hv is Dictionary:
			command_history.append((hv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs PapermillVellumSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (per-slot stationer ledgers + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "papermill_vellum_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("papermill_vellum_v1"),
		"game_build": "realmgdx-papermill-vellum-1",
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
			"format": "realm-papermill-vellum-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into PapermillVellumSim (+ optional ItemLedger).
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

	var sim := PapermillVellumSim.new()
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
