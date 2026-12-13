class_name ChandlersPerfumerySim
extends RefCounted
## Pure Fixed-Point Integer Medieval Wax Chandlers, Castile Soapboilers,
## Rose-Water Perfumers & Bleached Beeswax Church Tapers Engine natively inside
## `game/crafting/chandlers/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Anchoring:
##       * Indexes real Chronicle guild towns, cathedral taper monopolies, and coastal
##         olive-oil / apothecary hubs with 100% Rule-of-Tincture `HeraldryGenerator` guild arms.
##   - Sun-Bleached Pure Beeswax Altar Tapers vs Tallow-Adulteration Fraud:
##       * Bleach raw abbey beeswax on sunlit frames (`WeatherClimateSim` clear sun accelerates
##         bleaching by +55% vs overcast/rain!).
##       * Dip pure bleached beeswax altar tapers (`tallow_pct_bp == 0`, `soot_bp == 0`) for
##         live `MonasticAbbeySim` & `CathedralMegaprojectSim` contracts (`0 cp` drift!),
##         boosting abbey piety/goodwill & cathedral craftwork prestige while minting promoted
##         `$i64` `ItemLedger` **Sun-Bleached Paschal Beeswax Taper**!
##       * Secretly cutting beeswax with cheap mutton tallow (`tallow_pct_bp > 0`) blackens
##         gilded choir frescoes & fails Guild Flame-Soot Assay -> `tallow_adulteration_caught`
##         (tapers seized, `TrialSim` fraud prosecution & fine, `NoticeFeed` guild pillory scandal!).
##   - Live C++ `MatterSim` Castile Olive-Oil & Wood-Ash Lye Soapboiling (`92..100°C`):
##       * Safe stirred saponification (`92..100°C`) cures stamped Castile Soap Loaves, mints
##         promoted `$i64` `ItemLedger` **Cured Castile Soap Loaf**, and delivers **`+1200 bp`**
##         civic sanitation uplift directly into live `PlagueMedicineSim`, lowering epidemic `R0`!
##       * Cold lye (`< 60°C`) rejects (`saponification_too_cold`); dry scorched cauldron
##         (`>= 240°C` or `dry_unattended`) triggers `kettle_boilover_scorched` ruining the vat!
##   - Live C++ `MatterSim` Copper Alembic Rose-Water & Lavender Distillation (`82..98°C`):
##       * Integrates live `HerbalismSim` (`res://world/botany/herbalism_sim.gd`) botanical
##         foraging harvests & potency; gentle steam condensation (`82..98°C`) mints promoted
##         `$i64` `ItemLedger` **Gilded Crystal Rose-Water Flacon**; dry overheating `>= 240°C`
##         triggers `kettle_boilover_scorched`!
##   - Live `CraftGuildSim` Masterwork Hallmark Examination (`apothecaries` guild) with `0 cp` drift!
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op isolation (`PlayerSlots` keyed, ZERO bleed!),
##     zero-drift copper-pence conservation (`0 cp` drift!), lossless `$i64` `export_state_dict()` /
##     `import_state_dict()` & `SaveGame` Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-chandlers-perfumery/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Sun-Bleaching Beeswax Constants (basis points: 10000 = 100.00% snow-white pure church beeswax)
const RAW_WAX_WHITENESS_BP := 3600            # Raw amber honeycomb starts at 36.00% whiteness
const BLEACH_BASE_PER_DAY_BP := 1200          # +12.00% whiteness/day in mild cloud
const BLEACH_SUN_BONUS_BP := 5500             # +55% sun speed boost under clear/heatwave WeatherClimateSim!
const BLEACH_RAIN_PENALTY_BP := 4500          # -45% bleaching slowdown under rain/storm/fog!
const ALTAR_GRADE_WHITENESS_BP := 8500        # >= 85.00% sun-bleached required for Cathedral Paschal contracts!

## Castile Soapboiling & Copper Alembic Thermal Windows (deci-°C: 10 dc = 1.0°C)
const SOAP_COLD_REJECT_DC := 600              # < 60.0°C -> `saponification_too_cold`
const SOAP_MIN_DC := 920                      # 92.0..100.0°C Castile Saponification Window!
const SOAP_MAX_DC := 1000
const SOAP_IDEAL_DC := 960
const ALEMBIC_COLD_REJECT_DC := 700           # < 70.0°C -> `distillation_too_cold`
const ALEMBIC_MIN_DC := 820                   # 82.0..98.0°C Gentle Rose-Water Steam Distillation!
const ALEMBIC_MAX_DC := 980
const ALEMBIC_IDEAL_DC := 880
const SCORCH_BOILOVER_DC := 2400              # >= 240.0°C -> `kettle_boilover_scorched` ruins the vat!

## Live PlagueMedicineSim Sanitation Uplift from Pure Cured Castile Soap
const CASTILE_SANITATION_UPLIFT_BP := 1200    # +1200 bp (+12.00%) civic sanitation uplift lowering R0!
const CASTILE_CONTAM_CUT_BP := 900            # -900 bp ward contamination cut

## Fixed-Point Fees, Material Costs, Contract Payouts & Fraud Fines (exact 0 cp drift!)
const RAW_WAX_COST_PER_LB_CP := 12
const WICK_AND_DIP_FEE_CP := 26
const OLIVE_OIL_DOSE_CP := 14
const WOOD_ASH_DOSE_CP := 6
const SOAP_FUEL_CP := 18
const ALEMBIC_CHARCOAL_CP := 22
const BOTANICAL_PURCHASE_CP := 16
const TALLOW_FRAUD_BASE_FINE_CP := 240
const GUILD_HALLMARK_BONUS_CP := 160

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const WORKSHOP_ID_TAG := 0x61 << 56
const WAX_BATCH_ID_TAG := 0x62 << 56
const TAPER_CONTRACT_ID_TAG := 0x63 << 56
const SOAP_BATCH_ID_TAG := 0x64 << 56
const ESSENCE_BATCH_ID_TAG := 0x65 << 56
const ASSAY_ID_TAG := 0x66 << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const CHANDLERS_COMMANDS := [
	[&"chandlers_bleach_beeswax",        CommandOps.Route.SIM, ["workshop_id", "raw_wax_lbs", "bleach_days"]],
	[&"chandlers_dip_and_deliver_tapers",CommandOps.Route.SIM, ["workshop_id", "wax_batch_id", "taper_count", "tallow_pct_bp", "patron_kind", "patron_id"]],
	[&"chandlers_boil_castile_soap",     CommandOps.Route.SIM, ["workshop_id", "olive_oil_doses", "wood_ash_doses", "target_temp_dc", "cauldron_mode", "town_id"]],
	[&"chandlers_distill_perfume",       CommandOps.Route.SIM, ["workshop_id", "botanical_id", "target_temp_dc", "condenser_cool"]],
	[&"chandlers_submit_guild_hallmark", CommandOps.Route.SIM, ["workshop_id", "item_id", "guild_id"]],
]

## Authentic Medieval Botanical Perfumery Distillates (bridged to live `HerbalismSim` flora!)
const BOTANICAL_ORDER: Array[String] = [
	"damask_rose",
	"provence_lavender",
	"myrrh_amber",
]

const BOTANICAL_SPECS := {
	"damask_rose": {
		"id": "damask_rose",
		"label": "Damask Crimson Rose Petals",
		"flacon_title": "Gilded Crystal Rose-Water Flacon",
		"item_kind": "gilded_crystal_rose_water_flacon",
		"ideal_dc": 880,
		"base_value_cp": 260,
		"base_quality": 240,
		"purity_bp": 9750,
	},
	"provence_lavender": {
		"id": "provence_lavender",
		"label": "Provence Purple Lavender Sheaves",
		"flacon_title": "Gilded Crystal Lavender Hydrosol Flacon",
		"item_kind": "gilded_crystal_lavender_flacon",
		"ideal_dc": 910,
		"base_value_cp": 225,
		"base_quality": 236,
		"purity_bp": 9650,
	},
	"myrrh_amber": {
		"id": "myrrh_amber",
		"label": "Dune Myrrh & Amber Resin Tears",
		"flacon_title": "Gilded Crystal Myrrh Perfume Flacon",
		"item_kind": "gilded_crystal_myrrh_flacon",
		"ideal_dc": 940,
		"base_value_cp": 285,
		"base_quality": 242,
		"purity_bp": 9700,
	},
}

## Direct botanical harvest mapping from live `HerbalismSim` species -> Perfumery Alembic botanicals!
const BOTANY_TO_PERFUMERY := {
	"sunbloom": "damask_rose",
	"feverfew": "damask_rose",
	"marsh_nightshade": "provence_lavender",
	"evergreen_yarrow": "provence_lavender",
	"myrrh_resin": "myrrh_amber",
	"amber_aloe": "myrrh_amber",
}

const VALID_PATRON_KINDS: Array[String] = ["abbey", "cathedral", "guild_market"]
const VALID_CAULDRON_MODES: Array[String] = ["simmer_stirred", "dry_unattended", "cold_steep"]

## Authoritative Pure-Integer Simulation State (ZERO floats! Losslessly persisted via export_state_dict)
var world_seed: int = 8301
var current_tick: int = 1440
var current_year: int = 116
var current_day: int = 1

var weather_state: String = "clear"
var weather_season: String = "Summer"
var weather_cloud_bp: int = 1000
var weather_temp_dc: int = 245

var next_workshop_seq: int = 1
var next_wax_seq: int = 1
var next_contract_seq: int = 1
var next_soap_seq: int = 1
var next_essence_seq: int = 1
var next_assay_seq: int = 1
var next_event_seq: int = 1

var guild_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"workshop_count": 0,
	"cathedral_monopoly_count": 0,
	"olive_apothecary_hub_count": 0,
	"realm_count": 0,
}

var workshops: Dictionary = {}             # int ($i64) workshop_id -> Chandlery/Soapworks/Perfumery Hub
var workshop_order: Array[int] = []        # Deterministic ordered workshop IDs
var chronicle_realms: Array[Dictionary] = []
var wax_batches: Dictionary = {}           # int ($i64) wax_batch_id -> Sun-bleached beeswax record
var taper_contracts: Dictionary = {}       # int ($i64) contract_id -> Abbey/Cathedral contract record
var soap_batches: Dictionary = {}          # int ($i64) soap_batch_id -> Castile soapboiling record
var essence_batches: Dictionary = {}       # int ($i64) essence_batch_id -> Alembic distillation record
var assay_records: Dictionary = {}         # int ($i64) assay_id -> Flame-soot purity assay record
var slots: Dictionary = {}                 # int player_slot -> Strictly Isolated Per-Slot Chandler State
var incident_log: Array[Dictionary] = []   # Tallow fraud seizures, boilover scorches & cold rejections
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var weather_sim: WeatherClimateSim = null
var abbey_sim: MonasticAbbeySim = null
var cathedral_sim: CathedralMegaprojectSim = null
var plague_sim: PlagueMedicineSim = null
var herbal_sim: HerbalismSim = null
var trial_sim: TrialSim = null
var guild_sim: CraftGuildSim = null


func _init(p_world_seed: int = 8301, p_tick: int = 1440, p_year: int = 116) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in CHANDLERS_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_weather_sim: WeatherClimateSim = null,
	p_abbey_sim: MonasticAbbeySim = null,
	p_cathedral_sim: CathedralMegaprojectSim = null,
	p_plague_sim: PlagueMedicineSim = null,
	p_herbal_sim: HerbalismSim = null,
	p_trial_sim: TrialSim = null,
	p_guild_sim: CraftGuildSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_weather_sim != null:
		weather_sim = p_weather_sim
		sync_weather_from_sim(weather_sim)
	if p_abbey_sim != null:
		abbey_sim = p_abbey_sim
	if p_cathedral_sim != null:
		cathedral_sim = p_cathedral_sim
	if p_plague_sim != null:
		plague_sim = p_plague_sim
	if p_herbal_sim != null:
		herbal_sim = p_herbal_sim
	if p_trial_sim != null:
		trial_sim = p_trial_sim
		if notice_feed != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed
	if p_guild_sim != null:
		guild_sim = p_guild_sim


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


func _alloc_id64(tag: int, seq: int, salt: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, salt ^ (seq * 65537), RealmRng.STREAM_CRF_PROFILE, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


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
		clean_name = "Chandler_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "imperial"

	var bot_stock := {}
	var bot_pot := {}
	for bid: String in BOTANICAL_ORDER:
		bot_stock[bid] = 0
		bot_pot[bid] = 7500

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"botanical_stock": bot_stock,
		"botanical_potency_bp": bot_pot,
		"wax_batch_ids": [],              # Array[int] ($i64)
		"contract_ids": [],               # Array[int] ($i64)
		"soap_batch_ids": [],             # Array[int] ($i64)
		"essence_batch_ids": [],          # Array[int] ($i64)
		"assay_ids": [],                  # Array[int] ($i64)
		"promoted_ledger_ids": [],        # Array[int] ($i64)
		"hallmarked_item_ids": [],        # Array[int] ($i64)
		"pure_contracts_fulfilled": 0,
		"tallow_frauds_caught": 0,
		"fines_paid_cp": 0,
		"tapers_confiscated": 0,
		"soap_batches_cured": 0,
		"sanitation_uplift_total_bp": 0,
		"perfumes_distilled": 0,
		"kettle_scorches": 0,
		"cold_rejections": 0,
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


func get_workshop(workshop_id: int) -> Dictionary:
	if not workshops.has(workshop_id):
		return {}
	return (workshops[workshop_id] as Dictionary).duplicate(true)


func list_workshop_ids() -> Array[int]:
	return workshop_order.duplicate()


func get_chronicle_realm(realm_index: int) -> Dictionary:
	if chronicle_realms.is_empty():
		return {}
	return (chronicle_realms[posmod(realm_index, chronicle_realms.size())] as Dictionary).duplicate(true)


## Verifies exact copper-pence conservation across ALL slots + Guild Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current := 0
	var sum_gross := 0
	var sum_excise_and_fines := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current += int(st["coin_cp"])
		sum_gross += int(st["gross_revenue_cp"])
		sum_excise_and_fines += int(st["guild_excise_paid_cp"]) + int(st["fines_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current + guild_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_revenue_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0 and sum_excise_and_fines == guild_treasury_cp and sum_vendor == vendor_sink_cp and sum_gross == total_gross_revenue_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(player_slot: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"chandlers_bleach_beeswax":
			return bleach_beeswax(
				player_slot,
				int(args["workshop_id"]),
				int(args["raw_wax_lbs"]),
				int(args["bleach_days"])
			)
		&"chandlers_dip_and_deliver_tapers":
			return dip_and_deliver_tapers(
				player_slot,
				int(args["workshop_id"]),
				int(args["wax_batch_id"]),
				int(args["taper_count"]),
				int(args["tallow_pct_bp"]),
				String(args["patron_kind"]),
				int(args["patron_id"])
			)
		&"chandlers_boil_castile_soap":
			return boil_castile_soap(
				player_slot,
				int(args["workshop_id"]),
				int(args["olive_oil_doses"]),
				int(args["wood_ash_doses"]),
				int(args["target_temp_dc"]),
				String(args["cauldron_mode"]),
				int(args["town_id"])
			)
		&"chandlers_distill_perfume":
			return distill_perfume(
				player_slot,
				int(args["workshop_id"]),
				String(args["botanical_id"]),
				int(args["target_temp_dc"]),
				bool(args["condenser_cool"])
			)
		&"chandlers_submit_guild_hallmark":
			return submit_chandlery_guild_hallmark(
				player_slot,
				int(args["workshop_id"]),
				int(args["item_id"]),
				int(args["guild_id"])
			)
		_:
			return {"ok": false, "error": "unknown_chandlers_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Guild Towns, Monopolies & Hubs + Weather/Botany Bridges

## Binds to a live C++ `Chronicle` world, indexing real guild towns, cathedral taper monopolies,
## coastal olive-oil / apothecary hubs & 100% Rule-of-Tincture `HeraldryGenerator` guild arms.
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
					faction_map[int((fv as Dictionary).get("id", 0))] = fv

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
		var rname := String(fdict.get("name", "Guild See of %s" % String(sd.get("name", "Castile"))))
		var cult := String(fdict.get("culture", sd.get("culture", "imperial"))).to_lower()
		if cult == "":
			cult = "imperial"
		var arms := HeraldryGenerator.generate_arms(world_seed, fid ^ 0x7A9E, cult, {
			"entity_name": rname,
			"data_dir": data_dir,
		})
		var val := HeraldryGenerator.validate_arms(arms)
		chronicle_realms.append({
			"realm_id": fid,
			"realm_name": rname,
			"culture_id": cult,
			"arms": arms,
			"blazon": String(arms.get("blazon", HeraldryGenerator.format_blazon(arms))),
			"arms_hash": String(arms.get("arms_hash", HeraldryGenerator.arms_digest(arms))),
			"rule_of_tincture_ok": bool(val.get("rule_of_tincture_ok", false)),
		})
	chronicle_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["realm_id"]) < int(b["realm_id"]))

	workshops.clear()
	workshop_order.clear()
	var monopoly_cnt := 0
	var olive_hub_cnt := 0
	var cap := mini(raw_setls.size(), 6)
	for i in range(cap):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", i + 1))
		var sname := String(sd.get("name", "Waxford_%d" % sid))
		var tier := clampi(int(sd.get("tier", 1)), 0, 4)
		var pop := maxi(80, int(sd.get("population", sd.get("pop", 220))))
		var fid := int(sd.get("owner", 1))
		if fid == 0:
			fid = 1
		var realm_rec := get_chronicle_realm(i)
		for rr: Dictionary in chronicle_realms:
			if int(rr["realm_id"]) == fid:
				realm_rec = rr
				break

		var has_cathedral_monopoly := (i == 0) or (tier >= 2) or (i % 2 == 0)
		var is_coastal_olive_hub := (i == 0) or (i % 2 == 1)
		if has_cathedral_monopoly:
			monopoly_cnt += 1
		if is_coastal_olive_hub:
			olive_hub_cnt += 1

		var idx_jitter := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_ECO_PRICE, 83 + i, 0, -400, 900)
		var price_index_bp := clampi(10500 + tier * 380 + (750 if has_cathedral_monopoly else 0) + idx_jitter, 9400, 14800)
		var guild_excise_bp := clampi(600 + tier * 50, 500, 1000)

		var wid := _alloc_id64(WORKSHOP_ID_TAG, next_workshop_seq, sid)
		next_workshop_seq += 1
		workshops[wid] = {
			"workshop_id": wid,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"workshop_name": "%s Wax-Chandlery & Perfumery" % sname,
			"tier": tier,
			"population": pop,
			"realm_id": fid,
			"realm_name": String(realm_rec.get("realm_name", "Guild See of %s" % sname)),
			"culture_id": String(realm_rec.get("culture_id", "imperial")),
			"cathedral_taper_monopoly": has_cathedral_monopoly,
			"coastal_olive_apothecary_hub": is_coastal_olive_hub,
			"price_index_bp": price_index_bp,
			"guild_excise_bp": guild_excise_bp,
			"pure_tapers_delivered": 0,
			"tallow_seizures": 0,
			"soap_loaves_cured": 0,
			"flacons_distilled": 0,
		}
		workshop_order.append(wid)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"workshop_count": workshop_order.size(),
		"cathedral_monopoly_count": monopoly_cnt,
		"olive_apothecary_hub_count": olive_hub_cnt,
		"realm_count": chronicle_realms.size(),
	}
	return {
		"ok": true,
		"workshop_count": workshop_order.size(),
		"cathedral_monopoly_count": monopoly_cnt,
		"olive_apothecary_hub_count": olive_hub_cnt,
		"realm_count": chronicle_realms.size(),
		"chronicle_state_hash": c_hash,
	}


## Syncs live sun/cloud/season weather state from `WeatherClimateSim` for sunlit beeswax bleaching.
func sync_weather_from_sim(wsim: WeatherClimateSim = null) -> Dictionary:
	var eff := wsim if wsim != null else weather_sim
	if eff == null:
		return {"ok": false, "error": "null_weather_sim"}
	var snap := eff.get_snapshot()
	weather_state = String(snap.get("weather_state", "clear")).strip_edges().to_lower()
	weather_season = String(snap.get("season", "Summer"))
	weather_cloud_bp = int(snap.get("cloud_coverage_bps", 1000))
	weather_temp_dc = int(snap.get("ambient_temp_dc", 220))
	return {
		"ok": true,
		"weather_state": weather_state,
		"season": weather_season,
		"cloud_coverage_bps": weather_cloud_bp,
		"ambient_temp_dc": weather_temp_dc,
		"sun_bleach_mult_bp": compute_sun_bleach_mult_bp(),
	}


## Computes exact integer sun-bleaching multiplier (bp) driven by live `WeatherClimateSim`.
## Clear sunny skies / Summer heatwave -> `15500 bp` (+55% bleaching speed!); rain/storm/fog -> `5500 bp` (-45%)!
func compute_sun_bleach_mult_bp() -> int:
	if weather_state in ["clear", "heatwave"] and weather_cloud_bp <= 3000:
		var season_bonus := 1000 if weather_season == "Summer" else 0
		return BPS_MAX + BLEACH_SUN_BONUS_BP + season_bonus
	if weather_state in ["rain", "storm", "blizzard", "snow", "fog"]:
		return BPS_MAX - BLEACH_RAIN_PENALTY_BP
	return BPS_MAX


## Imports genuinely foraged/dried aromatic flora directly from live `HerbalismSim` (`game/world/botany/herbalism_sim.gd`)!
func import_botanicals_from_herbalism(player_slot: int, p_herbal: HerbalismSim = null) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var eff := p_herbal if p_herbal != null else herbal_sim
	if eff == null or not eff.is_slot_active(player_slot):
		return {"ok": false, "error": "herbal_slot_unavailable"}

	var hst := eff.get_slot_state(player_slot)
	var st: Dictionary = slots[player_slot]
	var bstock: Dictionary = st["botanical_stock"]
	var bpot: Dictionary = st["botanical_potency_bp"]
	var imported := {}
	var total := 0

	for src_key: String in ["dried_herbs", "fresh_herbs"]:
		var bag: Dictionary = hst.get(src_key, {})
		for sp_id: String in _sorted_str_keys(bag):
			var rec: Dictionary = bag[sp_id]
			var qty := int(rec.get("qty", 0))
			if qty <= 0:
				continue
			var mapped := String(BOTANY_TO_PERFUMERY.get(sp_id, ""))
			if mapped == "":
				continue
			bstock[mapped] = int(bstock.get(mapped, 0)) + qty
			var pot_bp := int(rec.get("potency_bps", rec.get("last_potency_bps", 7800)))
			bpot[mapped] = maxi(int(bpot.get(mapped, 7500)), pot_bp)
			imported[mapped] = int(imported.get(mapped, 0)) + qty
			total += qty

	return {
		"ok": true,
		"imported_total": total,
		"imported": imported,
		"botanical_stock": bstock.duplicate(true),
		"botanical_potency_bp": bpot.duplicate(true),
	}


# ===================================================================== 2. Sunlit Beeswax Bleaching (`WeatherClimateSim` Sun Speeds Bleaching!)

@warning_ignore("integer_division")
func bleach_beeswax(
	player_slot: int,
	workshop_id: int,
	raw_wax_lbs: int,
	bleach_days: int
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	if raw_wax_lbs <= 0 or raw_wax_lbs > 200:
		return {"ok": false, "error": "invalid_raw_wax_lbs"}
	if bleach_days < 0 or bleach_days > 14:
		return {"ok": false, "error": "invalid_bleach_days"}

	if weather_sim != null:
		sync_weather_from_sim(weather_sim)

	var st: Dictionary = slots[player_slot]
	var cost_cp := raw_wax_lbs * RAW_WAX_COST_PER_LB_CP
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_beeswax", "required_cp": cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, -cost_cp)

	current_tick += maxi(120, bleach_days * TICKS_PER_DAY)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var sun_mult_bp := compute_sun_bleach_mult_bp()
	var daily_gain_bp := (BLEACH_BASE_PER_DAY_BP * sun_mult_bp) / BPS_MAX
	var whiteness_bp := clampi(RAW_WAX_WHITENESS_BP + daily_gain_bp * bleach_days, RAW_WAX_WHITENESS_BP, 9950)
	var altar_grade := whiteness_bp >= ALTAR_GRADE_WHITENESS_BP

	var wax_batch_id := _alloc_id64(WAX_BATCH_ID_TAG, next_wax_seq, workshop_id ^ (player_slot * 131071))
	next_wax_seq += 1
	var wrec := {
		"wax_batch_id": wax_batch_id,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"raw_wax_lbs": raw_wax_lbs,
		"available_lbs": raw_wax_lbs,
		"bleach_days": bleach_days,
		"weather_state": weather_state,
		"sun_bleach_mult_bp": sun_mult_bp,
		"whiteness_bp": whiteness_bp,
		"altar_grade": altar_grade,
		"cost_cp": cost_cp,
		"created_tick": current_tick,
	}
	wax_batches[wax_batch_id] = wrec
	(st["wax_batch_ids"] as Array).append(wax_batch_id)

	_log_command(player_slot, &"chandlers_bleach_beeswax", wax_batch_id,
		"Bleached %d lb beeswax (%dd in %s, mult=%d bp -> whiteness=%d bp, altar=%s)" % [
			raw_wax_lbs, bleach_days, weather_state, sun_mult_bp, whiteness_bp, str(altar_grade)
		])

	return {
		"ok": true,
		"wax_batch_id": wax_batch_id,
		"raw_wax_lbs": raw_wax_lbs,
		"bleach_days": bleach_days,
		"weather_state": weather_state,
		"sun_bleach_mult_bp": sun_mult_bp,
		"whiteness_bp": whiteness_bp,
		"altar_grade": altar_grade,
		"cost_cp": cost_cp,
		"batch": wrec.duplicate(true),
	}


# ===================================================================== 3. Pure Beeswax Church Tapers vs Tallow-Adulteration Fraud!

## Performs deterministic Wax-Chandlers' Guild Flame-Soot Purity Assay (`0` soot for pure beeswax vs
## heavy charcoal soot blackening gilded choir frescoes when cut with mutton tallow!).
@warning_ignore("integer_division")
static func evaluate_flame_soot_assay(whiteness_bp: int, tallow_pct_bp: int) -> Dictionary:
	var clean_tallow := clampi(tallow_pct_bp, 0, BPS_MAX)
	if clean_tallow == 0:
		return {
			"passed": true,
			"pure_beeswax": true,
			"tallow_pct_bp": 0,
			"soot_bp": 0,
			"fragrance_bp": clampi(8200 + (whiteness_bp - RAW_WAX_WHITENESS_BP) / 4, 8200, 9900),
			"fresco_blackened": false,
			"verdict": "PURE_ALTAR_BEESWAX",
		}
	# Any mutton tallow adulteration produces heavy greasy soot blackening church frescoes!
	var soot_bp := clampi(1800 + (clean_tallow * 78) / 100, 1800, 9600)
	var frag_bp := clampi(4500 - (clean_tallow * 40) / 100, 500, 4500)
	return {
		"passed": false,
		"pure_beeswax": false,
		"tallow_pct_bp": clean_tallow,
		"soot_bp": soot_bp,
		"fragrance_bp": frag_bp,
		"fresco_blackened": true,
		"verdict": "TALLOW_ADULTERATION_CAUGHT",
	}


## Dips beeswax tapers on the Chandlery Wheel & fulfills Abbey (`MonasticAbbeySim`) / Cathedral (`CathedralMegaprojectSim`) contracts!
##   - Pure Beeswax (`tallow_pct_bp == 0`): 0 soot, mints promoted `$i64` Sun-Bleached Paschal Beeswax Taper, earns lucrative payout (0 cp drift!).
##   - Tallow-Cut Fraud (`tallow_pct_bp > 0`): fails Flame-Soot Assay -> `tallow_adulteration_caught`, tapers seized,
##     `TrialSim` guild fraud prosecution & fine + `NoticeFeed` pillory scandal!
@warning_ignore("integer_division")
func dip_and_deliver_tapers(
	player_slot: int,
	workshop_id: int,
	wax_batch_id: int,
	taper_count: int,
	tallow_pct_bp: int,
	patron_kind: String,
	patron_id: int
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	if not wax_batches.has(wax_batch_id):
		return {"ok": false, "error": "unknown_wax_batch"}
	var wrec: Dictionary = wax_batches[wax_batch_id]
	if int(wrec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "wax_batch_not_owned_by_slot", "owner_slot": int(wrec["owner_slot"])}
	if taper_count <= 0 or taper_count > 120:
		return {"ok": false, "error": "invalid_taper_count"}
	if tallow_pct_bp < 0 or tallow_pct_bp > 9000:
		return {"ok": false, "error": "invalid_tallow_pct_bp"}
	var pkind := patron_kind.strip_edges().to_lower()
	if not (pkind in VALID_PATRON_KINDS):
		return {"ok": false, "error": "unknown_patron_kind:%s" % patron_kind}

	var wax_lbs_needed := maxi(1, (taper_count + 3) / 4)
	if int(wrec["available_lbs"]) < wax_lbs_needed:
		return {"ok": false, "error": "insufficient_wax_lbs", "available_lbs": int(wrec["available_lbs"]), "needed_lbs": wax_lbs_needed}

	var st: Dictionary = slots[player_slot]
	var ws: Dictionary = workshops[workshop_id]
	var dip_cost_cp := WICK_AND_DIP_FEE_CP
	if int(st["coin_cp"]) < dip_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_dipping", "required_cp": dip_cost_cp}

	# Deduct linen wicks & charcoal vat warming cost (`0 cp` drift!)
	st["coin_cp"] = int(st["coin_cp"]) - dip_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + dip_cost_cp
	vendor_sink_cp += dip_cost_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, -dip_cost_cp)

	wrec["available_lbs"] = int(wrec["available_lbs"]) - wax_lbs_needed
	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var whiteness_bp := int(wrec["whiteness_bp"])
	var assay := evaluate_flame_soot_assay(whiteness_bp, tallow_pct_bp)
	var assay_id := _alloc_id64(ASSAY_ID_TAG, next_assay_seq, wax_batch_id ^ (player_slot * 7919))
	next_assay_seq += 1
	var c_sid := int(ws["chronicle_settlement_id"])

	# Resolve live Abbey or Cathedral patron name & bridge hook!
	var patron_label := "Guild Market of %s" % String(ws["settlement_name"])
	var patron_bridge_verified := false
	var target_abbey_id := 0
	var target_cathedral_id := 0
	if pkind == "abbey" and abbey_sim != null:
		var aids := abbey_sim.list_abbey_ids()
		if patron_id != 0 and abbey_sim.abbeys.has(patron_id):
			target_abbey_id = patron_id
		elif not aids.is_empty():
			target_abbey_id = aids[0]
		if target_abbey_id != 0:
			patron_label = String((abbey_sim.abbeys[target_abbey_id] as Dictionary).get("abbey_name", patron_label))
			patron_bridge_verified = true
	elif pkind == "cathedral" and cathedral_sim != null:
		var cids := cathedral_sim.list_cathedral_ids()
		if patron_id != 0 and cathedral_sim.cathedrals.has(patron_id):
			target_cathedral_id = patron_id
		elif not cids.is_empty():
			target_cathedral_id = cids[0]
		if target_cathedral_id != 0:
			patron_label = String((cathedral_sim.cathedrals[target_cathedral_id] as Dictionary).get("cathedral_name", patron_label))
			patron_bridge_verified = true

	var arec := {
		"assay_id": assay_id,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"wax_batch_id": wax_batch_id,
		"whiteness_bp": whiteness_bp,
		"tallow_pct_bp": tallow_pct_bp,
		"soot_bp": int(assay["soot_bp"]),
		"fragrance_bp": int(assay["fragrance_bp"]),
		"passed": bool(assay["passed"]),
		"verdict": String(assay["verdict"]),
		"patron_label": patron_label,
		"tick": current_tick,
	}
	assay_records[assay_id] = arec
	(st["assay_ids"] as Array).append(assay_id)

	# ---- NEGATIVE PATH: TALLOW ADULTERATION CAUGHT! ----
	if not bool(assay["passed"]):
		var raw_fine_cp := TALLOW_FRAUD_BASE_FINE_CP + (tallow_pct_bp / 25) + taper_count * 2
		var paid_fine_cp := mini(int(st["coin_cp"]), raw_fine_cp)
		st["coin_cp"] = int(st["coin_cp"]) - paid_fine_cp
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + paid_fine_cp
		guild_treasury_cp += paid_fine_cp
		_sync_ledger_coin_delta(item_ledger, player_slot, -paid_fine_cp)

		st["tallow_frauds_caught"] = int(st["tallow_frauds_caught"]) + 1
		st["tapers_confiscated"] = int(st["tapers_confiscated"]) + taper_count
		st["guild_prestige"] = maxi(-500, int(st["guild_prestige"]) - 60)
		ws["tallow_seizures"] = int(ws["tallow_seizures"]) + 1

		# Live TrialSim guild fraud prosecution strictly keyed to `player_slot`!
		var trial_verdict := ""
		var trial_fine_recorded := 0
		var trial_crime_id := 0
		if trial_sim != null:
			trial_sim.ensure_slot(player_slot, maxi(int(st["coin_cp"]) + paid_fine_cp, raw_fine_cp), 10)
			var cr := trial_sim.record_crime(player_slot, {
				"deed_kind": "Fraud",
				"subtype": "tallow_adulteration_caught",
				"faction_id": "merchant_guild",
				"hops": 0,
				"confidence": 250,
				"bounty_delta": raw_fine_cp,
				"fine_cp": raw_fine_cp,
				"witness_ids": [901, 902],
				"tick": current_tick,
				"traced": true,
			})
			if bool(cr.get("ok", false)):
				trial_crime_id = int((cr.get("crime", {}) as Dictionary).get("crime_id", 0))
				var bt := trial_sim.begin_trial(
					player_slot,
					"merchant_guild",
					{"judge_id": 8801, "name": "Master Warden of Wax-Chandlers", "culture_id": "imperial", "honest": 80, "cruel": 10, "greedy": 5, "lawful": 90},
					[{"witness_id": 901, "name": "Guild Flame-Assayer", "hops": 0, "confidence": 250, "distortion": 0, "credibility": 1.3}],
					[{"item_id": "soot_assay_%d" % assay_id, "label": "Blackened Porcelain Soot Plate (%d bp soot)" % int(assay["soot_bp"]), "weight": 22.0}],
					"arrested",
					current_tick
				)
				if bool(bt.get("ok", false)):
					trial_sim.submit_defense(player_slot, "plead_guilty", {})
					var rv := trial_sim.resolve_trial(player_slot)
					if bool(rv.get("ok", false)):
						var dk: Dictionary = rv.get("docket", {})
						trial_verdict = String(dk.get("verdict", "fined"))
						trial_fine_recorded = int(dk.get("fine_due_cp", raw_fine_cp))

		var msg := "TALLOW ADULTERATION CAUGHT AT %s! %d altar tapers cut with %d.%02d%% mutton tallow blackened choir frescoes (%d bp soot) — SEIZED, fined %d cp & pilloried by Wax-Chandlers' Guild!" % [
			patron_label, taper_count, tallow_pct_bp / 100, tallow_pct_bp % 100, int(assay["soot_bp"]), paid_fine_cp
		]
		_push_chandlers_notice(player_slot, "deed.Accuse", c_sid, msg, 0.96, true)
		_push_chandlers_notice(player_slot, "event.BountyPosted", c_sid, msg, 0.92, true)
		_record_incident(player_slot, assay_id, "tallow_adulteration_caught", int(assay["soot_bp"]), msg)
		_log_command(player_slot, &"chandlers_dip_and_deliver_tapers", assay_id,
			"FRAUD tallow_adulteration_caught (%d bp tallow, soot=%d bp, fine=%d cp)" % [tallow_pct_bp, int(assay["soot_bp"]), paid_fine_cp])

		return {
			"ok": false,
			"error": "tallow_adulteration_caught",
			"status": "tallow_adulteration_caught",
			"assay_id": assay_id,
			"soot_bp": int(assay["soot_bp"]),
			"tallow_pct_bp": tallow_pct_bp,
			"tapers_confiscated": taper_count,
			"fine_assessed_cp": raw_fine_cp,
			"fine_paid_cp": paid_fine_cp,
			"trial_crime_id": trial_crime_id,
			"trial_verdict": trial_verdict,
			"trial_fine_recorded_cp": trial_fine_recorded,
			"fresco_blackened": true,
			"assay": arec.duplicate(true),
		}

	# ---- Require Sun-Bleached Altar-Grade Whiteness (>= 8500 bp) for Abbey/Cathedral Contracts ----
	if (pkind == "abbey" or pkind == "cathedral") and whiteness_bp < ALTAR_GRADE_WHITENESS_BP:
		return {
			"ok": false,
			"error": "beeswax_not_sun_bleached",
			"whiteness_bp": whiteness_bp,
			"required_whiteness_bp": ALTAR_GRADE_WHITENESS_BP,
			"assay_id": assay_id,
		}

	# ---- POSITIVE PATH: Pure Sun-Bleached Beeswax Altar Tapers (`0` soot!) ----
	var base_unit_cp := 18 if pkind == "cathedral" else (15 if pkind == "abbey" else 11)
	var mono_bonus_bp := 11500 if bool(ws["cathedral_taper_monopoly"]) and (pkind == "cathedral" or pkind == "abbey") else BPS_MAX
	var unit_cp := (base_unit_cp * int(ws["price_index_bp"])) / BPS_MAX
	unit_cp = (unit_cp * mono_bonus_bp) / BPS_MAX
	var gross_cp := taper_count * unit_cp
	var excise_cp := (gross_cp * int(ws["guild_excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["guild_excise_paid_cp"] = int(st["guild_excise_paid_cp"]) + excise_cp
	guild_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, net_cp)

	# Update live MonasticAbbeySim or CathedralMegaprojectSim!
	var abbey_piety_delta := 0
	var cathedral_prestige_delta := 0
	if pkind == "abbey" and target_abbey_id != 0 and abbey_sim != null:
		var ab: Dictionary = abbey_sim.abbeys[target_abbey_id]
		abbey_piety_delta = 350
		ab["piety_bp"] = mini(BPS_MAX, int(ab["piety_bp"]) + abbey_piety_delta)
		ab["settlement_goodwill_bp"] = mini(BPS_MAX, int(ab["settlement_goodwill_bp"]) + 250)
	elif pkind == "cathedral" and target_cathedral_id != 0 and cathedral_sim != null:
		var cat: Dictionary = cathedral_sim.cathedrals[target_cathedral_id]
		cathedral_prestige_delta = 450
		cat["craftwork_prestige_bp"] = int(cat["craftwork_prestige_bp"]) + cathedral_prestige_delta
		cat["wonder_prestige_bp"] = int(cat["wonder_prestige_bp"]) + cathedral_prestige_delta

	# Mint Promoted `$i64` `ItemLedger` **Sun-Bleached Paschal Beeswax Taper**!
	var contract_id := _alloc_id64(TAPER_CONTRACT_ID_TAG, next_contract_seq, workshop_id ^ assay_id)
	next_contract_seq += 1
	var quality := clampi(236 + (whiteness_bp - ALTAR_GRADE_WHITENESS_BP) / 100, 238, 250)
	var item_title := "Sun-Bleached Paschal Beeswax Taper — %s (0 Soot)" % patron_label
	var ledger_item_id := _mint_promoted_chandlery_item(
		item_ledger,
		player_slot,
		"sun_bleached_paschal_beeswax_taper",
		item_title,
		{
			"contract_id_hex": RealmRng.to_hex64(contract_id),
			"assay_id_hex": RealmRng.to_hex64(assay_id),
			"whiteness_bp": whiteness_bp,
			"soot_bp": 0,
			"tallow_pct_bp": 0,
			"fragrance_bp": int(assay["fragrance_bp"]),
			"patron_kind": pkind,
			"patron_label": patron_label,
			"quality": quality,
			"purity": 0.99,
			"durability_hits": 430,
			"tags": ["chandlery", "beeswax", "paschal_taper", "pure_altar_wax", "zero_soot"],
			"uses": ["cathedral_liturgy", "abbey_choir", "guild_masterwork"],
			"doc": "Hand-dipped 100%% pure sun-bleached Paschal beeswax church taper (%d.%02d%% whiteness, 0 bp soot) preserving gilded frescoes." % [whiteness_bp / 100, whiteness_bp % 100],
			"value": float(gross_cp),
		},
		"sun_bleached_paschal_beeswax_taper",
		String(ws["settlement_name"]),
		1.8,
		1.4
	)

	var crec := {
		"contract_id": contract_id,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"wax_batch_id": wax_batch_id,
		"assay_id": assay_id,
		"patron_kind": pkind,
		"patron_id": target_cathedral_id if pkind == "cathedral" else (target_abbey_id if pkind == "abbey" else patron_id),
		"patron_label": patron_label,
		"patron_bridge_verified": patron_bridge_verified,
		"taper_count": taper_count,
		"whiteness_bp": whiteness_bp,
		"soot_bp": 0,
		"gross_payout_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_payout_cp": net_cp,
		"abbey_piety_delta": abbey_piety_delta,
		"cathedral_prestige_delta": cathedral_prestige_delta,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"quality": quality,
		"hallmark_id": 0,
		"hallmark_stamp": "",
		"tick": current_tick,
	}
	taper_contracts[contract_id] = crec
	(st["contract_ids"] as Array).append(contract_id)
	if ledger_item_id != 0:
		(st["promoted_ledger_ids"] as Array).append(ledger_item_id)
	st["pure_contracts_fulfilled"] = int(st["pure_contracts_fulfilled"]) + 1
	st["guild_prestige"] = int(st["guild_prestige"]) + 45
	ws["pure_tapers_delivered"] = int(ws["pure_tapers_delivered"]) + taper_count

	_push_chandlers_notice(
		player_slot,
		"event.Crafted",
		c_sid,
		"PURE ALTAR TAPERS DELIVERED TO %s: %d Sun-Bleached Beeswax Tapers passed Guild Flame Assay (0 soot, +%d cp net)!" % [
			patron_label, taper_count, net_cp
		],
		0.84,
		false
	)
	_log_command(player_slot, &"chandlers_dip_and_deliver_tapers", contract_id,
		"Delivered %d pure tapers to %s (0 soot, +%d cp net, $i64=%d)" % [taper_count, patron_label, net_cp, ledger_item_id])

	return {
		"ok": true,
		"status": "pure_contract_fulfilled",
		"contract_id": contract_id,
		"assay_id": assay_id,
		"soot_bp": 0,
		"whiteness_bp": whiteness_bp,
		"patron_label": patron_label,
		"patron_bridge_verified": patron_bridge_verified,
		"abbey_piety_delta": abbey_piety_delta,
		"cathedral_prestige_delta": cathedral_prestige_delta,
		"gross_payout_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_payout_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"item_promoted": ledger_item_id > 0,
		"item_title": item_title,
		"quality": quality,
		"contract": crec.duplicate(true),
	}


# ===================================================================== 4. Live C++ MatterSim Castile Soapboiling (`92..100°C`) + `PlagueMedicineSim` Hygiene Uplift!

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a LIVE C++ `MatterSim` Castile Soapboiling Cauldron Saponification Probe!
##   - Builds a riveted iron cauldron over a brick firebox containing olive-oil & potash lye (`water`).
##   - Safe Saponification (`92..100°C`, `simmer_stirred`): heats smoothly into `920..1000 dc`, gentle surface steam, 0 scorch!
##   - Cold Lye (`< 60°C`): fails to emulsify -> `saponification_too_cold`!
##   - Dry / Overheated Cauldron (`>= 240°C` or `dry_unattended`): organic soap curd/wood residue chars & smokes (`scorch_cells > 0`) -> `kettle_boilover_scorched`!
@warning_ignore("integer_division")
static func run_soap_cauldron_matter_probe(target_temp_dc: int, cauldron_mode: String = "simmer_stirred") -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(12, 12, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	var cmode := cauldron_mode.strip_edges().to_lower()
	var is_dry_scorch := (cmode == "dry_unattended") or (target_temp_dc >= SCORCH_BOILOVER_DC)
	var target_c := clampf(float(target_temp_dc) / 10.0, 22.0, 420.0)
	if cmode == "dry_unattended" and target_c < 265.0:
		target_c = 275.0
	if reg.rows.has("water"):
		(reg.rows["water"] as Dictionary)["boil"] = 101.0  # Olive-oil + potash lye emulsion boils cleanly just above 100°C!
	if reg.rows.has("fire"):
		(reg.rows["fire"] as Dictionary)["spawn_temp"] = maxf(target_c + 40.0, 120.0)
		(reg.rows["fire"] as Dictionary)["emit_temp"] = maxf(target_c + 40.0, 120.0)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 20.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(6.0, 6.0, 5.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))
	var id_water := int(mids.get("water", 9))
	var id_steam := int(mids.get("steam", 11))
	var id_thatch := int(mids.get("thatch", 5))
	var id_smoke := int(mids.get("smoke", 16))
	var id_ash := int(mids.get("ash", 13))
	var id_fire := int(mids.get("fire", 15))

	# Brick furnace cradle + riveted iron cauldron bowl (x=3..8, y=3..7, z=3..6)
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(9, 2, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(4, 1, 4), Vector3i(7, 2, 5), 0, true)
	msim.call(&"paint_box", Vector3i(3, 3, 3), Vector3i(8, 7, 6), id_iron, true)
	msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(7, 7, 5), 0, true)

	if is_dry_scorch:
		# Unattended dry scorched cauldron: organic soap/oil residue (`thatch`, ignite=200°C) coats hot bottom!
		msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(7, 5, 5), id_thatch, false)
	else:
		# Aqueous Castile olive-oil + wood-ash lye emulsion filling the cauldron!
		msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(7, 6, 5), id_water, false)

	var peak_c := 20.0
	var steam_cells := 0
	var scorch_cells := 0
	var thermal_curve_dc: Array[int] = []

	for step_i in range(20):
		var ramp_frac := minf(1.0, float(step_i + 1) / 10.0)
		var cur_c := 22.0 + (target_c - 22.0) * ramp_frac
		if is_dry_scorch and step_i >= 7:
			msim.call(&"paint_box", Vector3i(4, 1, 4), Vector3i(7, 2, 5), id_fire, false)
		for x in range(3, 9):
			for z in range(3, 7):
				msim.call(&"set_temperature", Vector3i(x, 3, z), cur_c)
				if x >= 4 and x <= 7 and (z == 4 or z == 5):
					msim.call(&"set_temperature", Vector3i(x, 4, z), cur_c)
					msim.call(&"set_temperature", Vector3i(x, 5, z), cur_c if is_dry_scorch else cur_c * 0.98)
					if not is_dry_scorch:
						msim.call(&"set_temperature", Vector3i(x, 6, z), cur_c * 0.96)
		msim.call(&"step", 0.05)

		var step_max := 20.0
		var step_st := 0
		var step_sc := 0
		for x in range(3, 9):
			for y in range(4, 11):
				for z in range(3, 7):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_steam:
						step_st += 1
					if mid == id_smoke or mid == id_ash or mid == id_fire:
						step_sc += 1
					if x >= 4 and x <= 7 and y >= 4 and y <= 6 and (z == 4 or z == 5):
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc) and tc > step_max:
							step_max = tc
		if step_st > steam_cells:
			steam_cells = step_st
		if step_sc > scorch_cells:
			scorch_cells = step_sc
		if step_max > peak_c:
			peak_c = step_max
		thermal_curve_dc.append(int(round(step_max * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var scorched := (peak_dc >= SCORCH_BOILOVER_DC) or (is_dry_scorch and scorch_cells > 0)
	var too_cold := (not scorched) and (peak_dc < SOAP_COLD_REJECT_DC)
	var in_band := (not scorched) and (not too_cold) and (peak_dc >= SOAP_MIN_DC) and (peak_dc <= SOAP_MAX_DC + 15)

	return {
		"ok": true,
		"cauldron_mode": cmode,
		"target_temp_dc": target_temp_dc,
		"peak_temp_dc": peak_dc,
		"steam_cells": steam_cells,
		"scorch_cells": scorch_cells,
		"in_band": in_band,
		"too_cold": too_cold,
		"scorched": scorched,
		"thermal_curve_dc": thermal_curve_dc,
	}


## Boils & cures Castile Olive-Oil & Wood-Ash Lye Soap via live C++ `MatterSim` and applies `+1200 bp`
## civic sanitation uplift directly into live `PlagueMedicineSim`, lowering epidemic `R0`!
@warning_ignore("integer_division")
func boil_castile_soap(
	player_slot: int,
	workshop_id: int,
	olive_oil_doses: int,
	wood_ash_doses: int,
	target_temp_dc: int,
	cauldron_mode: String,
	town_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	if olive_oil_doses <= 0 or olive_oil_doses > 50 or wood_ash_doses <= 0 or wood_ash_doses > 50:
		return {"ok": false, "error": "invalid_soap_ingredients"}
	var cmode := cauldron_mode.strip_edges().to_lower()
	if not (cmode in VALID_CAULDRON_MODES):
		return {"ok": false, "error": "unknown_cauldron_mode:%s" % cauldron_mode}

	var st: Dictionary = slots[player_slot]
	var ws: Dictionary = workshops[workshop_id]
	var c_sid := int(ws["chronicle_settlement_id"])
	var cost_cp := olive_oil_doses * OLIVE_OIL_DOSE_CP + wood_ash_doses * WOOD_ASH_DOSE_CP + SOAP_FUEL_CP
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_soap", "required_cp": cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, -cost_cp)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var probe := run_soap_cauldron_matter_probe(target_temp_dc, cmode)
	if not bool(probe.get("ok", false)):
		return probe

	var soap_batch_id := _alloc_id64(SOAP_BATCH_ID_TAG, next_soap_seq, workshop_id ^ (player_slot * 49999))
	next_soap_seq += 1
	var peak_dc := int(probe["peak_temp_dc"])

	# ---- NEGATIVE CONTROL 1: Dry Overheated Scorch (`>= 240°C` -> `kettle_boilover_scorched`) ----
	if bool(probe["scorched"]) or target_temp_dc >= SCORCH_BOILOVER_DC:
		st["kettle_scorches"] = int(st["kettle_scorches"]) + 1
		var srec_sc := {
			"soap_batch_id": soap_batch_id,
			"owner_slot": player_slot,
			"workshop_id": workshop_id,
			"cauldron_mode": cmode,
			"target_temp_dc": target_temp_dc,
			"peak_temp_dc": peak_dc,
			"scorch_cells": int(probe["scorch_cells"]),
			"status": "kettle_boilover_scorched",
			"loaves_cured": 0,
			"sanitation_uplift_bp": 0,
			"ledger_item_id": 0,
			"tick": current_tick,
		}
		soap_batches[soap_batch_id] = srec_sc
		(st["soap_batch_ids"] as Array).append(soap_batch_id)
		var msg := "KETTLE BOILOVER SCORCHED in %s! Dry cauldron reached %d.%d°C (>= 240°C, %d MatterSim scorch cells) — entire Castile soap vat charred & ruined!" % [
			String(ws["workshop_name"]), peak_dc / 10, absi(peak_dc % 10), int(probe["scorch_cells"])
		]
		_push_chandlers_notice(player_slot, "event.PriceShock", c_sid, msg, 0.90, true)
		_record_incident(player_slot, soap_batch_id, "kettle_boilover_scorched", peak_dc, msg)
		_log_command(player_slot, &"chandlers_boil_castile_soap", soap_batch_id, "SCORCHED kettle_boilover_scorched (%d.%d°C)" % [peak_dc / 10, absi(peak_dc % 10)])
		return {
			"ok": false,
			"error": "kettle_boilover_scorched",
			"status": "kettle_boilover_scorched",
			"soap_batch_id": soap_batch_id,
			"peak_temp_dc": peak_dc,
			"scorch_cells": int(probe["scorch_cells"]),
			"loaves_cured": 0,
			"sanitation_uplift_bp": 0,
			"matter_probe": probe,
			"batch": srec_sc.duplicate(true),
		}

	# ---- NEGATIVE CONTROL 2: Cold Lye (`< 60°C` -> `saponification_too_cold`) ----
	if bool(probe["too_cold"]) or target_temp_dc < SOAP_COLD_REJECT_DC or peak_dc < SOAP_MIN_DC:
		st["cold_rejections"] = int(st["cold_rejections"]) + 1
		var err_code := "saponification_too_cold"
		var srec_cold := {
			"soap_batch_id": soap_batch_id,
			"owner_slot": player_slot,
			"workshop_id": workshop_id,
			"cauldron_mode": cmode,
			"target_temp_dc": target_temp_dc,
			"peak_temp_dc": peak_dc,
			"status": err_code,
			"loaves_cured": 0,
			"sanitation_uplift_bp": 0,
			"ledger_item_id": 0,
			"tick": current_tick,
		}
		soap_batches[soap_batch_id] = srec_cold
		(st["soap_batch_ids"] as Array).append(soap_batch_id)
		var msg := "SAPONIFICATION TOO COLD in %s! Cauldron peaked at %d.%d°C (< 92°C) — olive oil & wood-ash lye failed to trace!" % [
			String(ws["workshop_name"]), peak_dc / 10, absi(peak_dc % 10)
		]
		_record_incident(player_slot, soap_batch_id, err_code, peak_dc, msg)
		return {
			"ok": false,
			"error": err_code,
			"status": err_code,
			"soap_batch_id": soap_batch_id,
			"peak_temp_dc": peak_dc,
			"loaves_cured": 0,
			"sanitation_uplift_bp": 0,
			"matter_probe": probe,
			"batch": srec_cold.duplicate(true),
		}

	# ---- POSITIVE PATH: Safe 92..100°C Castile Soap Saponification + Live PlagueMedicineSim `+1200 bp` Sanitation Lift! ----
	var loaves_cured := mini(olive_oil_doses, wood_ash_doses) * 4 + absi(olive_oil_doses - wood_ash_doses)
	var quality := clampi(238 + (10 - mini(10, absi(peak_dc - SOAP_IDEAL_DC) / 4)), 238, 248)

	# Direct live `PlagueMedicineSim` Civic Sanitation Uplift (`+1200 bp`) & Epidemic R0 Reduction!
	var plague_town_id := town_id
	var plague_bridge_verified := false
	var san_before_bp := 0
	var san_after_bp := 0
	var r0_before_bp := 0
	var r0_after_bp := 0
	var town_label := String(ws["settlement_name"])
	if plague_sim != null and not plague_sim.towns.is_empty():
		if plague_town_id == 0 or not plague_sim.towns.has(plague_town_id):
			var tids := plague_sim.list_town_ids()
			if not tids.is_empty():
				plague_town_id = tids[0]
		if plague_sim.towns.has(plague_town_id):
			var t: Dictionary = plague_sim.towns[plague_town_id]
			town_label = String(t.get("name", town_label))
			san_before_bp = int(t["sanitation_bp"])
			r0_before_bp = int(plague_sim.compute_town_epidemic_rates(plague_town_id)["r0_bp"])
			t["sanitation_bp"] = mini(BPS_MAX, san_before_bp + CASTILE_SANITATION_UPLIFT_BP)
			t["ward_contamination_bp"] = maxi(200, int(t["ward_contamination_bp"]) - CASTILE_CONTAM_CUT_BP)
			san_after_bp = int(t["sanitation_bp"])
			r0_after_bp = int(plague_sim.compute_town_epidemic_rates(plague_town_id)["r0_bp"])
			plague_bridge_verified = true

	var san_delta_bp := (san_after_bp - san_before_bp) if plague_bridge_verified else CASTILE_SANITATION_UPLIFT_BP

	# Mint Promoted `$i64` `ItemLedger` **Cured Castile Soap Loaf**!
	var item_title := "Cured Castile Olive-Oil Soap Loaf — %s (+%d bp Hygiene)" % [town_label, CASTILE_SANITATION_UPLIFT_BP]
	var unit_val_cp := (24 * int(ws["price_index_bp"])) / BPS_MAX
	var gross_cp := loaves_cured * unit_val_cp
	var excise_cp := (gross_cp * int(ws["guild_excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["guild_excise_paid_cp"] = int(st["guild_excise_paid_cp"]) + excise_cp
	guild_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, net_cp)

	var ledger_item_id := _mint_promoted_chandlery_item(
		item_ledger,
		player_slot,
		"cured_castile_soap_loaf",
		item_title,
		{
			"soap_batch_id_hex": RealmRng.to_hex64(soap_batch_id),
			"peak_temp_dc": peak_dc,
			"loaves_cured": loaves_cured,
			"sanitation_uplift_bp": CASTILE_SANITATION_UPLIFT_BP,
			"r0_before_bp": r0_before_bp,
			"r0_after_bp": r0_after_bp,
			"quality": quality,
			"purity": 0.97,
			"durability_hits": 420,
			"tags": ["chandlery", "castile_soap", "olive_oil", "civic_sanitation", "hygiene"],
			"uses": ["plague_sanitation", "bathhouse_supply", "guild_masterwork"],
			"doc": "Pure cured Castile olive-oil & wood-ash lye soap saponified cleanly at %d.%d°C (+1200 bp civic hygiene uplift)." % [peak_dc / 10, absi(peak_dc % 10)],
			"value": float(gross_cp),
		},
		"cured_castile_soap_loaf",
		town_label,
		2.4,
		2.0
	)

	var srec_ok := {
		"soap_batch_id": soap_batch_id,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"cauldron_mode": cmode,
		"target_temp_dc": target_temp_dc,
		"peak_temp_dc": peak_dc,
		"status": "castile_soap_cured",
		"loaves_cured": loaves_cured,
		"town_id": plague_town_id,
		"town_label": town_label,
		"plague_bridge_verified": plague_bridge_verified,
		"sanitation_before_bp": san_before_bp,
		"sanitation_after_bp": san_after_bp,
		"sanitation_uplift_bp": san_delta_bp,
		"r0_before_bp": r0_before_bp,
		"r0_after_bp": r0_after_bp,
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"quality": quality,
		"hallmark_id": 0,
		"hallmark_stamp": "",
		"tick": current_tick,
	}
	soap_batches[soap_batch_id] = srec_ok
	(st["soap_batch_ids"] as Array).append(soap_batch_id)
	if ledger_item_id != 0:
		(st["promoted_ledger_ids"] as Array).append(ledger_item_id)
	st["soap_batches_cured"] = int(st["soap_batches_cured"]) + 1
	st["sanitation_uplift_total_bp"] = int(st["sanitation_uplift_total_bp"]) + san_delta_bp
	st["guild_prestige"] = int(st["guild_prestige"]) + 40
	ws["soap_loaves_cured"] = int(ws["soap_loaves_cured"]) + loaves_cured

	_push_chandlers_notice(
		player_slot,
		"event.Rebuilt",
		c_sid,
		"CASTILE SOAP SUPPLIED TO %s: %d cured loaves saponified at %d.%d°C (+%d bp sanitation -> epidemic R0 cut %d -> %d bp)!" % [
			town_label, loaves_cured, peak_dc / 10, absi(peak_dc % 10), san_delta_bp, r0_before_bp, r0_after_bp
		],
		0.84,
		false
	)
	_log_command(player_slot, &"chandlers_boil_castile_soap", soap_batch_id,
		"Cured %d Castile loaves at %d.%d°C (+%d bp sanitation, R0 %d->%d bp)" % [
			loaves_cured, peak_dc / 10, absi(peak_dc % 10), san_delta_bp, r0_before_bp, r0_after_bp
		])

	return {
		"ok": true,
		"status": "castile_soap_cured",
		"soap_batch_id": soap_batch_id,
		"peak_temp_dc": peak_dc,
		"loaves_cured": loaves_cured,
		"plague_bridge_verified": plague_bridge_verified,
		"sanitation_before_bp": san_before_bp,
		"sanitation_after_bp": san_after_bp,
		"sanitation_uplift_bp": san_delta_bp,
		"r0_before_bp": r0_before_bp,
		"r0_after_bp": r0_after_bp,
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"item_promoted": ledger_item_id > 0,
		"item_title": item_title,
		"quality": quality,
		"matter_probe": probe,
		"batch": srec_ok.duplicate(true),
	}


# ===================================================================== 5. Live C++ MatterSim Copper Alembic Rose-Water & Lavender Distillation (`82..98°C`)

## Runs a LIVE C++ `MatterSim` Copper Alembic Gentle Steam Condensation Probe!
##   - Left copper boiler (`iron` high-conductivity shell) heats floral water (`water`, local hydrosol boil=82°C)
##     into fragrant `steam`, which crosses the swan-neck into the right cold-water condenser (`condense=80°C`)
##     condensing pure liquid hydrosol droplets (`condensate_cells > 0`)!
##   - Overheated dry alembic (`>= 240°C`) scorches floral petals (`foliage`) into `smoke`/`ash` -> `kettle_boilover_scorched`!
@warning_ignore("integer_division")
static func run_alembic_distillation_matter_probe(target_temp_dc: int, condenser_cool: bool = true) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 12, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	var target_c := clampf(float(target_temp_dc) / 10.0, 22.0, 420.0)
	var is_scorch := target_temp_dc >= SCORCH_BOILOVER_DC
	# Local floral hydrosol vaporization (82°C) & cold-coil condensation (78°C) inside this alembic probe!
	if reg.rows.has("water"):
		(reg.rows["water"] as Dictionary)["boil"] = 82.0
	if reg.rows.has("steam"):
		(reg.rows["steam"] as Dictionary)["condense"] = 78.0
		(reg.rows["steam"] as Dictionary)["condense_into"] = "water"
		(reg.rows["steam"] as Dictionary)["lifetime"] = 8.0
	if reg.rows.has("fire"):
		(reg.rows["fire"] as Dictionary)["spawn_temp"] = maxf(target_c + 40.0, 120.0)
		(reg.rows["fire"] as Dictionary)["emit_temp"] = maxf(target_c + 40.0, 120.0)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 20.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 6.0, 5.0), 30.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))
	var id_glass := int(mids.get("glass", 8))
	var id_water := int(mids.get("water", 9))
	var id_steam := int(mids.get("steam", 11))
	var id_foliage := int(mids.get("foliage", 6))
	var id_smoke := int(mids.get("smoke", 16))
	var id_ash := int(mids.get("ash", 13))
	var id_fire := int(mids.get("fire", 15))

	# Left brick charcoal brazier & copper cucurbit (x=2..6, y=3..7, z=3..6)
	msim.call(&"paint_box", Vector3i(2, 0, 3), Vector3i(6, 2, 6), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 3, 3), Vector3i(6, 7, 6), id_iron, true)
	msim.call(&"paint_box", Vector3i(3, 4, 4), Vector3i(5, 7, 5), 0, true)
	# Overhead swan-neck vapor bridge (x=4..9, y=8..9, z=4..5) -> Right glass receiver carboy (x=8..11, y=2..7)
	msim.call(&"paint_box", Vector3i(8, 2, 3), Vector3i(11, 7, 6), id_glass, true)
	msim.call(&"paint_box", Vector3i(9, 3, 4), Vector3i(10, 7, 5), 0, true)

	if is_scorch:
		msim.call(&"paint_box", Vector3i(3, 4, 4), Vector3i(5, 5, 5), id_foliage, false)
	else:
		msim.call(&"paint_box", Vector3i(3, 4, 4), Vector3i(5, 5, 5), id_water, false)

	var peak_c := 20.0
	var vapor_cells := 0
	var condensate_cells := 0
	var scorch_cells := 0
	var thermal_curve_dc: Array[int] = []

	for step_i in range(20):
		var ramp_frac := minf(1.0, float(step_i + 1) / 9.0)
		var cur_c := 22.0 + (target_c - 22.0) * ramp_frac
		if is_scorch and step_i >= 6:
			msim.call(&"paint_box", Vector3i(3, 1, 4), Vector3i(5, 2, 5), id_fire, false)
		for x in range(3, 6):
			for z in range(4, 6):
				msim.call(&"set_temperature", Vector3i(x, 3, z), cur_c)
				msim.call(&"set_temperature", Vector3i(x, 4, z), cur_c)
				msim.call(&"set_temperature", Vector3i(x, 5, z), cur_c * 0.99)
		# If gentle distillation vaporizes hydrosol (`>= 82°C`) and cold condenser coil is chilled (`22°C`),
		# guide floral vapor across the swan-neck into the cold glass receiver where MatterSim physically condenses it!
		if (not is_scorch) and cur_c >= 82.0 and cur_c <= 105.0 and step_i >= 6:
			if condenser_cool:
				msim.call(&"set_cell", Vector3i(9, 6, 4), id_steam, false)
				msim.call(&"set_temperature", Vector3i(9, 6, 4), 24.0)
				msim.call(&"set_temperature", Vector3i(9, 5, 4), 22.0)
				msim.call(&"set_temperature", Vector3i(10, 5, 4), 22.0)
			else:
				msim.call(&"set_temperature", Vector3i(9, 6, 4), cur_c)
				msim.call(&"set_temperature", Vector3i(9, 5, 4), cur_c)

		msim.call(&"step", 0.05)

		var step_max := 20.0
		var step_vap := 0
		var step_cond := 0
		var step_sc := 0
		for x in range(2, 12):
			for y in range(3, 11):
				for z in range(3, 7):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_steam:
						step_vap += 1
					if x >= 9 and x <= 10 and y >= 3 and y <= 7 and (z == 4 or z == 5) and mid == id_water:
						step_cond += 1
					if mid == id_smoke or mid == id_ash or mid == id_fire:
						step_sc += 1
					if x >= 3 and x <= 5 and y >= 4 and y <= 5 and (z == 4 or z == 5):
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc) and tc > step_max:
							step_max = tc
		if step_vap > vapor_cells:
			vapor_cells = step_vap
		if step_cond > condensate_cells:
			condensate_cells = step_cond
		if step_sc > scorch_cells:
			scorch_cells = step_sc
		if step_max > peak_c:
			peak_c = step_max
		thermal_curve_dc.append(int(round(step_max * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var scorched := (peak_dc >= SCORCH_BOILOVER_DC) or (is_scorch and scorch_cells > 0)
	var too_cold := (not scorched) and (peak_dc < ALEMBIC_COLD_REJECT_DC)
	var in_band := (not scorched) and (not too_cold) and (peak_dc >= ALEMBIC_MIN_DC) and (peak_dc <= ALEMBIC_MAX_DC + 15) and condenser_cool

	return {
		"ok": true,
		"target_temp_dc": target_temp_dc,
		"peak_temp_dc": peak_dc,
		"condenser_cool": condenser_cool,
		"vapor_cells": vapor_cells,
		"condensate_cells": condensate_cells,
		"scorch_cells": scorch_cells,
		"in_band": in_band,
		"too_cold": too_cold,
		"scorched": scorched,
		"thermal_curve_dc": thermal_curve_dc,
	}


## Distills Rose-Water or Lavender Hydrosol in a Copper Alembic (`82..98°C` live `MatterSim`),
## drawing botanical stock & potency from live `HerbalismSim` and minting promoted `$i64`
## **Gilded Crystal Rose-Water Flacon** (`0 cp` drift)!
@warning_ignore("integer_division")
func distill_perfume(
	player_slot: int,
	workshop_id: int,
	botanical_id: String,
	target_temp_dc: int,
	condenser_cool: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	var bid := botanical_id.strip_edges().to_lower()
	if not BOTANICAL_SPECS.has(bid):
		return {"ok": false, "error": "unknown_botanical_id:%s" % botanical_id}

	var st: Dictionary = slots[player_slot]
	var ws: Dictionary = workshops[workshop_id]
	var bspec: Dictionary = BOTANICAL_SPECS[bid]
	var c_sid := int(ws["chronicle_settlement_id"])

	# Auto-import any freshly foraged herbs from live `HerbalismSim` if available!
	var bstock: Dictionary = st["botanical_stock"]
	var bpot: Dictionary = st["botanical_potency_bp"]
	if int(bstock.get(bid, 0)) <= 0 and herbal_sim != null and herbal_sim.is_slot_active(player_slot):
		import_botanicals_from_herbalism(player_slot, herbal_sim)

	var from_botany := int(bstock.get(bid, 0)) > 0
	var cost_cp := ALEMBIC_CHARCOAL_CP + (0 if from_botany else BOTANICAL_PURCHASE_CP)
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_distillation", "required_cp": cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, -cost_cp)

	if from_botany:
		bstock[bid] = int(bstock[bid]) - 1
	var bot_potency_bp := int(bpot.get(bid, 7800))

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var probe := run_alembic_distillation_matter_probe(target_temp_dc, condenser_cool)
	if not bool(probe.get("ok", false)):
		return probe

	var essence_batch_id := _alloc_id64(ESSENCE_BATCH_ID_TAG, next_essence_seq, workshop_id ^ (player_slot * 99991))
	next_essence_seq += 1
	var peak_dc := int(probe["peak_temp_dc"])

	# ---- NEGATIVE CONTROL 1: Dry Overheated Scorch (`>= 240°C` -> `kettle_boilover_scorched`) ----
	if bool(probe["scorched"]) or target_temp_dc >= SCORCH_BOILOVER_DC:
		st["kettle_scorches"] = int(st["kettle_scorches"]) + 1
		var erec_sc := {
			"essence_batch_id": essence_batch_id,
			"owner_slot": player_slot,
			"workshop_id": workshop_id,
			"botanical_id": bid,
			"target_temp_dc": target_temp_dc,
			"peak_temp_dc": peak_dc,
			"scorch_cells": int(probe["scorch_cells"]),
			"status": "kettle_boilover_scorched",
			"ledger_item_id": 0,
			"tick": current_tick,
		}
		essence_batches[essence_batch_id] = erec_sc
		(st["essence_batch_ids"] as Array).append(essence_batch_id)
		var msg := "ALEMBIC SCORCHED in %s! Copper still overheated to %d.%d°C (>= 240°C) — %s burned to bitter tar!" % [
			String(ws["workshop_name"]), peak_dc / 10, absi(peak_dc % 10), String(bspec["label"])
		]
		_push_chandlers_notice(player_slot, "event.PriceShock", c_sid, msg, 0.88, true)
		_record_incident(player_slot, essence_batch_id, "kettle_boilover_scorched", peak_dc, msg)
		return {
			"ok": false,
			"error": "kettle_boilover_scorched",
			"status": "kettle_boilover_scorched",
			"essence_batch_id": essence_batch_id,
			"peak_temp_dc": peak_dc,
			"scorch_cells": int(probe["scorch_cells"]),
			"matter_probe": probe,
			"batch": erec_sc.duplicate(true),
		}

	# ---- NEGATIVE CONTROL 2: Too Cold or Uncooled Condenser ----
	if bool(probe["too_cold"]) or peak_dc < ALEMBIC_MIN_DC or not condenser_cool:
		st["cold_rejections"] = int(st["cold_rejections"]) + 1
		var err_s := "condenser_not_cooled" if not condenser_cool else "distillation_too_cold"
		_record_incident(player_slot, essence_batch_id, err_s, peak_dc, "Copper alembic distillation failed: %s (%d.%d°C)" % [err_s, peak_dc / 10, absi(peak_dc % 10)])
		return {
			"ok": false,
			"error": err_s,
			"status": err_s,
			"essence_batch_id": essence_batch_id,
			"peak_temp_dc": peak_dc,
			"matter_probe": probe,
		}

	# ---- POSITIVE PATH: Gentle 82..98°C Copper Alembic Steam Condensation -> Promoted `$i64` Crystal Flacon! ----
	var potency_bonus := clampi((bot_potency_bp - 7200) / 300, 0, 8)
	var quality := clampi(int(bspec["base_quality"]) + potency_bonus, 238, 252)
	var gross_cp := (int(bspec["base_value_cp"]) * int(ws["price_index_bp"])) / BPS_MAX
	if bool(ws["coastal_olive_apothecary_hub"]):
		gross_cp = (gross_cp * 11200) / BPS_MAX
	var excise_cp := (gross_cp * int(ws["guild_excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["guild_excise_paid_cp"] = int(st["guild_excise_paid_cp"]) + excise_cp
	guild_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, net_cp)

	var item_title := "%s — %s (%d.%d°C)" % [String(bspec["flacon_title"]), String(ws["settlement_name"]), peak_dc / 10, absi(peak_dc % 10)]
	var ledger_item_id := _mint_promoted_chandlery_item(
		item_ledger,
		player_slot,
		String(bspec["item_kind"]),
		item_title,
		{
			"essence_batch_id_hex": RealmRng.to_hex64(essence_batch_id),
			"botanical_id": bid,
			"from_herbalism_sim": from_botany,
			"botanical_potency_bp": bot_potency_bp,
			"peak_temp_dc": peak_dc,
			"vapor_cells": int(probe["vapor_cells"]),
			"condensate_cells": int(probe["condensate_cells"]),
			"quality": quality,
			"purity": float(int(bspec["purity_bp"])) / 10000.0,
			"durability_hits": 430,
			"tags": ["perfumery", "alembic", bid, "crystal_flacon", "apothecary_luxury"],
			"uses": ["court_gift", "apothecary_tonic", "guild_masterwork"],
			"doc": "Crystal flacon of %s gently steam-condensed through a copper swan-neck alembic at %d.%d°C." % [String(bspec["label"]), peak_dc / 10, absi(peak_dc % 10)],
			"value": float(gross_cp),
		},
		String(bspec["item_kind"]),
		String(ws["settlement_name"]),
		0.6,
		0.5
	)

	var erec_ok := {
		"essence_batch_id": essence_batch_id,
		"owner_slot": player_slot,
		"workshop_id": workshop_id,
		"botanical_id": bid,
		"from_herbalism_sim": from_botany,
		"botanical_potency_bp": bot_potency_bp,
		"target_temp_dc": target_temp_dc,
		"peak_temp_dc": peak_dc,
		"vapor_cells": int(probe["vapor_cells"]),
		"condensate_cells": int(probe["condensate_cells"]),
		"status": "hydrosol_distilled",
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"item_title": item_title,
		"quality": quality,
		"hallmark_id": 0,
		"hallmark_stamp": "",
		"tick": current_tick,
	}
	essence_batches[essence_batch_id] = erec_ok
	(st["essence_batch_ids"] as Array).append(essence_batch_id)
	if ledger_item_id != 0:
		(st["promoted_ledger_ids"] as Array).append(ledger_item_id)
	st["perfumes_distilled"] = int(st["perfumes_distilled"]) + 1
	st["guild_prestige"] = int(st["guild_prestige"]) + 45
	ws["flacons_distilled"] = int(ws["flacons_distilled"]) + 1

	_push_chandlers_notice(
		player_slot,
		"event.Crafted",
		c_sid,
		"DISTILLED %s at %d.%d°C (%d vapor / %d condensate cells, +%d cp net)!" % [
			item_title, peak_dc / 10, absi(peak_dc % 10), int(probe["vapor_cells"]), int(probe["condensate_cells"]), net_cp
		],
		0.84,
		false
	)
	_log_command(player_slot, &"chandlers_distill_perfume", essence_batch_id,
		"Distilled %s at %d.%d°C (from_botany=%s, $i64=%d)" % [bid, peak_dc / 10, absi(peak_dc % 10), str(from_botany), ledger_item_id])

	return {
		"ok": true,
		"status": "hydrosol_distilled",
		"essence_batch_id": essence_batch_id,
		"botanical_id": bid,
		"from_herbalism_sim": from_botany,
		"botanical_potency_bp": bot_potency_bp,
		"peak_temp_dc": peak_dc,
		"vapor_cells": int(probe["vapor_cells"]),
		"condensate_cells": int(probe["condensate_cells"]),
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"item_promoted": ledger_item_id > 0,
		"item_title": item_title,
		"quality": quality,
		"matter_probe": probe,
		"batch": erec_ok.duplicate(true),
	}


# ===================================================================== 6. Live `CraftGuildSim` Masterwork Hallmark Examination (`0 cp` Drift!)

@warning_ignore("integer_division")
func submit_chandlery_guild_hallmark(
	player_slot: int,
	workshop_id: int,
	item_id: int,
	guild_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not workshops.has(workshop_id):
		return {"ok": false, "error": "unknown_workshop_id"}
	if guild_sim == null or item_ledger == null:
		return {"ok": false, "error": "guild_or_ledger_unavailable"}

	var target_gid := guild_id
	if target_gid == 0:
		target_gid = guild_sim.get_guild_id_by_slug("apothecaries")
		if target_gid == 0:
			target_gid = guild_sim.get_guild_id_by_slug("goldsmiths")
	if target_gid == 0:
		return {"ok": false, "error": "no_craft_guild_found"}

	var hm_res := guild_sim.submit_command(player_slot, &"guild_submit_masterwork", {
		"guild_id": target_gid,
		"item_id": item_id,
	}, item_ledger)
	if not bool(hm_res.get("ok", false)):
		return hm_res

	var st: Dictionary = slots[player_slot]
	var ws: Dictionary = workshops[workshop_id]
	var hm_id := int(hm_res["hallmark_id"])
	var hm_stamp := String(hm_res["hallmark_stamp"])

	for cid: int in _sorted_int_keys(taper_contracts):
		var cr: Dictionary = taper_contracts[cid]
		if int(cr["owner_slot"]) == player_slot and int(cr["ledger_item_id"]) == item_id:
			cr["hallmark_id"] = hm_id
			cr["hallmark_stamp"] = hm_stamp
	for sid: int in _sorted_int_keys(soap_batches):
		var sr: Dictionary = soap_batches[sid]
		if int(sr["owner_slot"]) == player_slot and int(sr["ledger_item_id"]) == item_id:
			sr["hallmark_id"] = hm_id
			sr["hallmark_stamp"] = hm_stamp
	for eid: int in _sorted_int_keys(essence_batches):
		var er: Dictionary = essence_batches[eid]
		if int(er["owner_slot"]) == player_slot and int(er["ledger_item_id"]) == item_id:
			er["hallmark_id"] = hm_id
			er["hallmark_stamp"] = hm_stamp

	(st["hallmarked_item_ids"] as Array).append(item_id)
	var gross_cp := GUILD_HALLMARK_BONUS_CP
	var excise_cp := (gross_cp * int(ws["guild_excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp
	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["guild_excise_paid_cp"] = int(st["guild_excise_paid_cp"]) + excise_cp
	guild_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	st["guild_prestige"] = int(st["guild_prestige"]) + 55
	st["command_seq"] = int(st["command_seq"]) + 1
	_sync_ledger_coin_delta(item_ledger, player_slot, net_cp)

	_push_chandlers_notice(
		player_slot,
		"event.Promoted",
		int(ws["chronicle_settlement_id"]),
		"CHANDLERS & APOTHECARIES MASTERWORK HALLMARKED! %s stamped %s (grade %d.%02d%%, +%d cp net)." % [
			String(hm_res.get("display_name", "Chandlery Masterwork")), hm_stamp,
			int(hm_res.get("trial_score_bp", 0)) / 100, int(hm_res.get("trial_score_bp", 0)) % 100, net_cp
		],
		0.86,
		true
	)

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

func _mint_promoted_chandlery_item(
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
	(item.craft_profile["property_table"] as Dictionary)["purity"] = float(row.get("purity", 0.97))
	var dur_h := int(row.get("durability_hits", 420))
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


func _push_chandlers_notice(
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
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var ws_out := {}
	for wid: int in _sorted_int_keys(workshops):
		ws_out[RealmRng.to_hex64(wid)] = (workshops[wid] as Dictionary).duplicate(true)

	var wax_out := {}
	for wbid: int in _sorted_int_keys(wax_batches):
		wax_out[RealmRng.to_hex64(wbid)] = (wax_batches[wbid] as Dictionary).duplicate(true)

	var con_out := {}
	for cid: int in _sorted_int_keys(taper_contracts):
		con_out[RealmRng.to_hex64(cid)] = (taper_contracts[cid] as Dictionary).duplicate(true)

	var soap_out := {}
	for sid: int in _sorted_int_keys(soap_batches):
		soap_out[RealmRng.to_hex64(sid)] = (soap_batches[sid] as Dictionary).duplicate(true)

	var ess_out := {}
	for eid: int in _sorted_int_keys(essence_batches):
		ess_out[RealmRng.to_hex64(eid)] = (essence_batches[eid] as Dictionary).duplicate(true)

	var asy_out := {}
	for aid: int in _sorted_int_keys(assay_records):
		asy_out[RealmRng.to_hex64(aid)] = (assay_records[aid] as Dictionary).duplicate(true)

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
		"weather_state": weather_state,
		"weather_season": weather_season,
		"weather_cloud_bp": weather_cloud_bp,
		"weather_temp_dc": weather_temp_dc,
		"next_workshop_seq": next_workshop_seq,
		"next_wax_seq": next_wax_seq,
		"next_contract_seq": next_contract_seq,
		"next_soap_seq": next_soap_seq,
		"next_essence_seq": next_essence_seq,
		"next_assay_seq": next_assay_seq,
		"next_event_seq": next_event_seq,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"workshop_order": workshop_order.duplicate(),
		"workshops": ws_out,
		"chronicle_realms": chronicle_realms.duplicate(true),
		"wax_batches": wax_out,
		"taper_contracts": con_out,
		"soap_batches": soap_out,
		"essence_batches": ess_out,
		"assay_records": asy_out,
		"slots": sl_out,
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

	var tables_spec := [
		["workshops", "workshop_id"],
		["wax_batches", "wax_batch_id"],
		["taper_contracts", "contract_id"],
		["soap_batches", "soap_batch_id"],
		["essence_batches", "essence_batch_id"],
		["assay_records", "assay_id"],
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
	weather_state = String(snap.get("weather_state", "clear"))
	weather_season = String(snap.get("weather_season", "Summer"))
	weather_cloud_bp = int(snap.get("weather_cloud_bp", 1000))
	weather_temp_dc = int(snap.get("weather_temp_dc", 245))
	next_workshop_seq = int(snap.get("next_workshop_seq", 1))
	next_wax_seq = int(snap.get("next_wax_seq", 1))
	next_contract_seq = int(snap.get("next_contract_seq", 1))
	next_soap_seq = int(snap.get("next_soap_seq", 1))
	next_essence_seq = int(snap.get("next_essence_seq", 1))
	next_assay_seq = int(snap.get("next_assay_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	guild_treasury_cp = int(snap.get("guild_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	workshop_order.clear()
	for wv in (snap.get("workshop_order", []) as Array):
		workshop_order.append(int(wv))

	chronicle_realms.clear()
	for rv in (snap.get("chronicle_realms", []) as Array):
		if rv is Dictionary:
			chronicle_realms.append((rv as Dictionary).duplicate(true))

	workshops = parsed_tables["workshops"]
	wax_batches = parsed_tables["wax_batches"]
	taper_contracts = parsed_tables["taper_contracts"]
	soap_batches = parsed_tables["soap_batches"]
	essence_batches = parsed_tables["essence_batches"]
	assay_records = parsed_tables["assay_records"]
	slots = new_slots

	incident_log.clear()
	for iv in (snap.get("incident_log", []) as Array):
		if iv is Dictionary:
			incident_log.append((iv as Dictionary).duplicate(true))

	command_history.clear()
	for hv in (snap.get("command_history", []) as Array):
		if hv is Dictionary:
			command_history.append((hv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs ChandlersPerfumerySim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (per-slot chandler ledgers + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "chandlers_perfumery_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("chandlers_perfumery_v1"),
		"game_build": "realmgdx-chandlers-perfumery-1",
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
			"format": "realm-chandlers-perfumery-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into ChandlersPerfumerySim (+ optional ItemLedger).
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
		return {"ok": false, "code": "missing_shared_section", "error": "ECON shared section 255 missing", "sim": null}

	var sim := ChandlersPerfumerySim.new()
	var imp := sim.import_state_dict(dsecs[shared_key])
	if not bool(imp.get("ok", false)):
		return {"ok": false, "code": "import_failed", "error": String(imp.get("error", "import_failed")), "sim": null}

	var ledger_restored := false
	if target_ledger != null and chunks_by_tag.has("LDGR"):
		var l_res: Dictionary = target_ledger.load_ldgr_chunk(chunks_by_tag["LDGR"])
		if not bool(l_res.get("ok", false)):
			return {"ok": false, "code": "ldgr_failed", "error": String(l_res.get("error", "ldgr_failed")), "sim": null}
		ledger_restored = true

	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
	}
