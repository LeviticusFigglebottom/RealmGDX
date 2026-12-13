class_name DistilleryAquavitaeSim
extends RefCounted
## Pure Fixed-Point Integer Medieval Peat-Malted Barley Kilns, Copper Pot-Still *Aqua Vitae*
## Distilleries, Charred-Oak *Usquebaugh* Casks & Crown Excise Gaugers Engine natively inside
## `game/livelihoods/distilleries/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Highland Glen Distilleries & Abbey Apothecary Stillhouses:
##       * Anchors live Chronicle moors, peat-mosses, highland burns & monastic valleys into
##         4 regional distillery archetypes (`glen_peat_moss`, `heather_burn_valley`,
##         `coastal_sea_loch`, `abbey_apothecary_stillhouse`) with 100% Rule-of-Tincture
##         `HeraldryGenerator` Royal Excise & Clan Glen banners!
##   - Highland Peat-Cutting, Floor Malting & Pagoda Kiln Drying (`HydropowerMillsSim` + `WeatherClimateSim`):
##       * Cuts and cures highland turf-peat (`peat_phenol_ppm`), floor-malts germinated barley,
##         grist-mills via live `HydropowerMillsSim` overshot watermills, and mashes with crisp
##         cold highland spring burn water (`mash_gravity_bp`).
##       * Wet rain-soaked peat slows kiln drying (`wet_peat_smoke_stall`) unless air-stacked
##         in dry turf-ricks (`peat_cured_in_ricks == true`)!
##   - Live C++ `MatterSim` Copper Onion Pot-Still Fractional Cut & Cold Worm-Tub Condenser:
##       * **Precision Heart Cut (`78.0°C–84.0°C` / `780..840 dc`) + Cold Spring Burn Worm-Tub:**
##         condenses crystal-clear high-proof **Heart *Aqua Vitae*** (`spirit_proof_bp >= 5750`),
##         passing the historic **Gunpowder Proof Test** (spirit-soaked black powder ignites with
##         a crisp blue flame!).
##       * **Negative Control 1 (`< 70.0°C` / `keep_foreshots`):** failing to discard early
##         low-boiling methanol foreshots taints the batch -> **`foreshots_blindness_taint`**
##         (strictly rejected by Apothecary infirmaries, dunnage aging & Crown Excise!).
##       * **Negative Control 2 (`>= 115.0°C` or dry uncooled worm-tub):** runaway brick firebox
##         or uncooled vapor triggers real C++ `MatterSim` alcohol vapor ignition (`fire > 0`) ->
##         **`still_vapor_flash_fire`** (stillhouse damaged, batch lost, `NoticeFeed` FireStarted!).
##   - Charred Sherry-Oak *Usquebaugh* Aging & Surgical Antiseptic (`ViticultureSim` + `PlagueMedicineSim` + `HerbalismSim`):
##       * Maturing peated heart spirit in live `ViticultureSim` **Charred-Oak Sherry Barriques**
##         for 10 years accounts for exact **`2%/yr` Angel's Share evaporation**, lifting flavor
##         to **`>= 9600 bp`** (`2.6×` / `26000 bp` noble collector value) and minting promoted
##         `$i64` `ItemLedger` **10-Year Peated *Usquebaugh* Cask**!
##       * Supplying rectified `70%` botanical *Aqua Vitae* (`HerbalismSim` juniper berries,
##         bog-myrtle, angelica root & heather) to live `PlagueMedicineSim` infirmaries slashes
##         surgical wound sepsis by **`-45%`** (`-4500 bp`) and mints promoted `$i64` `ItemLedger`
##         **Rectified Medicinal *Aqua Vitae* Flagon**!
##   - Crown Excise Gaugers, Gunpowder-Proof Fraud & Illicit Bothy Stills (`TrialSim` + `NoticeFeed` + `$i64` `ItemLedger`):
##       * Licensed Royal Distillers pay statutory per-gallon Crown Excise (`0 cp` drift) and
##         earn a promoted `$i64` `ItemLedger` **Royal Master-Distiller Charter**!
##       * Concealed peat-bog **Illicit Bothy Stills** (`licensed_still == false`) OR watering
##         spirit below Gunpowder Proof (`watered_spirit_proof_failed`, `< 5750 bp`) trigger live
##         `TrialSim` prosecution -> **`illicit_still_excise_seizure`** (`360 cp` Crown fine +
##         copper still smashed & seized + `NoticeFeed` Excise Gauger Proclamation!).
##   - 5 Slot-Scoped `CommandOps` (`CommandBus`) & Strict 2P Co-op `GameSession`/`PlayerSlots` Isolation (`0` bleed).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO
## `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-highland-distilleries/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const DAYS_PER_YEAR := 360
const MAX_SLOT := 254

## Live C++ MatterSim Copper Pot-Still Thermal Thresholds (deci-°C; 10 dc = 1.0°C)
const FORESHOTS_MAX_DC := 700             # < 70.0°C low-boiling toxic methanol foreshots!
const HEART_CUT_MIN_DC := 780             # 78.0°C lower precision ethanol heart cut
const HEART_CUT_MAX_DC := 840             # 84.0°C upper precision ethanol heart cut
const HEART_CUT_IDEAL_DC := 805           # 80.5°C sweet-spot Highland copper pot-still heart cut
const FLASH_FIRE_MIN_DC := 1150           # >= 115.0°C (or dry uncooled worm-tub) -> still_vapor_flash_fire!

## Gunpowder Proof, Surgical Antiseptic, Angel's Share & Sherry-Oak Aging Constants (bp & ppm)
const GUNPOWDER_PROOF_MIN_BP := 5750      # >= 57.50% ABV (historic 100 Proof): spirit-soaked powder burns blue flame!
const RECTIFIED_ANTISEPTIC_PROOF_BP := 7000 # 70.00% ABV rectified medicinal Aqua Vitae surgical spirit!
const SURGICAL_SEPSIS_REDUCTION_BP := 4500  # Exact -45.00% surgical wound sepsis cut in PlagueMedicineSim!
const ANGELS_SHARE_RATE_BP_PER_YR := 200  # Exact 2.00%/yr evaporative Angel's Share through charred oak staves!
const SHERRY_10YR_FLAVOR_FLOOR_BP := 9600 # >= 9600 bp collector flavor target for 10-Yr Peated Sherry-Oak Usquebaugh!
const SHERRY_10YR_COLLECTOR_MULT_BP := 26000 # Exact 2.60x noble collector valuation multiplier at Year 10!
const WET_PEAT_STALL_PRECIP_BP := 4000    # Rain/storm precip_bps >= 4000 soaks unstacked peat -> wet_peat_smoke_stall!

## 10-Year Charred Sherry-Oak Collector Valuation Curve (Years 0..10 in bp; Year 10 = exact 2.60x!)
const SHERRY_YEAR_VALUE_CURVE_BP: Array[int] = [
	10000, # Year 0 (New-Make Spirit)
	11400, # Year 1
	12900, # Year 2
	14500, # Year 3
	16200, # Year 4
	18000, # Year 5
	19800, # Year 6
	21600, # Year 7
	23200, # Year 8
	24700, # Year 9
	26000, # Year 10 (10-Year Peated Sherry-Oak Usquebaugh = exact 2.60x!)
]

## Plain Oak Valuation Curve (Years 0..10 in bp; solid but below Sherry-Oak barrique)
const PLAIN_OAK_VALUE_CURVE_BP: Array[int] = [
	10000, 10800, 11700, 12600, 13600, 14600, 15600, 16600, 17500, 18300, 19000,
]

## Exact Integer Copper Pence Economics & Crown Excise Statutory Schedule (`0 cp` drift!)
const BARLEY_MALT_CP_PER_BUSHEL := 7      # Highland bere-barley, malting floor & turf-peat fuel per bushel
const STILL_RUN_FUEL_CP := 28             # Copper pot-still firing, brick hearth & worm-tub run cost
const SHERRY_BARRIQUE_LEASE_CP := 54      # Seasoned charred Sherry-Oak barrique cooperage & dunnage fee
const PLAIN_OAK_CASK_CP := 32             # Plain Highland oak cask fee
const DUNNAGE_UPKEEP_CP_PER_YEAR := 6     # Annual dunnage racking, chalk tally & wax bung upkeep
const ANTISEPTIC_RECTIFY_FEE_CP := 18     # Double-rectification & stoneware apothecary flagon fee
const ANTISEPTIC_INFIRMARY_PAYOUT_CP := 165 # Gross infirmary surgical spirit delivery fee
const EXCISE_PER_GALLON_CP := 6           # Statutory Crown Excise duty per imperial gallon (exact integer!)
const EXCISE_FRAUD_FINE_CP := 360         # Statutory Crown Excise Raid fine (exact 360 cp via TrialSim!)
const BASE_USQUEBAUGH_CASK_VALUE_CP := 320 # Base Year-0 peated spirit cask value before 2.6x Sherry-Oak aging!

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const DISTILLERY_ID_TAG := 0x71 << 56
const MALT_BATCH_ID_TAG := 0x72 << 56
const SPIRIT_BATCH_ID_TAG := 0x73 << 56
const CASK_LOT_ID_TAG := 0x74 << 56
const ANTISEPTIC_ID_TAG := 0x75 << 56
const EXCISE_AUDIT_ID_TAG := 0x76 << 56

## 5 Canonical Slot-Scoped CommandOps (registered via CommandOps.register; never edits command_ops.gd)
const DISTILLERY_COMMANDS := [
	[&"distill_kiln_peat_malt",     CommandOps.Route.SIM, ["distillery_id", "barley_bushels", "peat_cured_in_ricks", "peat_intensity_bp"]],
	[&"distill_run_copper_still",   CommandOps.Route.SIM, ["malt_batch_id", "still_temp_dc", "cut_mode", "worm_tub_cooled"]],
	[&"distill_age_oak_cask",       CommandOps.Route.SIM, ["spirit_batch_id", "aging_years", "use_sherry_barrique"]],
	[&"distill_supply_antiseptic",  CommandOps.Route.SIM, ["spirit_batch_id", "town_id", "botanical_id"]],
	[&"distill_excise_gauger_raid", CommandOps.Route.SIM, ["spirit_batch_id", "audit_mode"]],
]

## 4 Highland Distillery & Abbey Stillhouse Archetypes
const DISTILLERY_ORDER: Array[String] = [
	"glen_peat_moss",
	"heather_burn_valley",
	"coastal_sea_loch",
	"abbey_apothecary_stillhouse",
]

const DISTILLERY_SPECS := {
	"glen_peat_moss": {
		"id": "glen_peat_moss",
		"title": "Glen Peat-Moss Pagoda Kiln",
		"peat_phenol_bonus_ppm": 24,
		"burn_temp_dc": 82,           # 8.2°C cold granite burn water
		"base_burn_flow_ls": 1120,
		"gravity_bonus_bp": 550,
		"excise_district": "Northern Highlands Excise",
	},
	"heather_burn_valley": {
		"id": "heather_burn_valley",
		"title": "Heather-Burn Copper Stillhouse",
		"peat_phenol_bonus_ppm": 18,
		"burn_temp_dc": 75,           # 7.5°C glacial melt burn
		"base_burn_flow_ls": 1280,
		"gravity_bonus_bp": 650,
		"excise_district": "Strathspey Crown Gaugers",
	},
	"coastal_sea_loch": {
		"id": "coastal_sea_loch",
		"title": "Sea-Loch Peat & Dunnage Vault",
		"peat_phenol_bonus_ppm": 32,
		"burn_temp_dc": 90,           # 9.0°C sea-loch burn
		"base_burn_flow_ls": 980,
		"gravity_bonus_bp": 480,
		"excise_district": "Western Isles Excise",
	},
	"abbey_apothecary_stillhouse": {
		"id": "abbey_apothecary_stillhouse",
		"title": "Abbey Apothecary Aqua Vitae Stillhouse",
		"peat_phenol_bonus_ppm": 12,
		"burn_temp_dc": 88,           # 8.8°C cloister spring
		"base_burn_flow_ls": 1040,
		"gravity_bonus_bp": 700,
		"excise_district": "Royal Cloister Charter",
	},
}

## 4 Authentic Highland Aqua Vitae Botanicals bridged directly from live `HerbalismSim`!
const BOTANICAL_ORDER: Array[String] = [
	"juniper_berry",
	"bog_myrtle",
	"angelica_root",
	"heather_blossom",
]

const BOTANICAL_SPECS := {
	"juniper_berry": {
		"id": "juniper_berry",
		"label": "Highland Juniper Berries",
		"antiseptic_potency_bp": 9600,
		"flavor_bonus_bp": 420,
	},
	"bog_myrtle": {
		"id": "bog_myrtle",
		"label": "Moorland Bog-Myrtle (Sweet Gale)",
		"antiseptic_potency_bp": 9400,
		"flavor_bonus_bp": 460,
	},
	"angelica_root": {
		"id": "angelica_root",
		"label": "Cloister Angelica Root",
		"antiseptic_potency_bp": 9700,
		"flavor_bonus_bp": 500,
	},
	"heather_blossom": {
		"id": "heather_blossom",
		"label": "Purple Highland Heather Blossom",
		"antiseptic_potency_bp": 9200,
		"flavor_bonus_bp": 480,
	},
}

## Direct mapping from live `HerbalismSim` species -> Highland Aqua Vitae botanicals!
const HERBALISM_TO_DISTILLERY_BOTANICAL := {
	"frostleaf": "juniper_berry",
	"evergreen_yarrow": "juniper_berry",
	"bog_willow_bark": "bog_myrtle",
	"marsh_nightshade": "bog_myrtle",
	"sunbloom": "angelica_root",
	"feverfew": "angelica_root",
	"amber_aloe": "heather_blossom",
	"myrrh_resin": "heather_blossom",
	"pale_lichen": "heather_blossom",
	"crimson_bloodcap": "bog_myrtle",
	"luminous_mycelia": "angelica_root",
	"ash_embermoss": "juniper_berry",
}

const VALID_CUT_MODES: Array[String] = ["hearts_cut", "keep_foreshots", "watered_spirit"]
const VALID_AUDIT_MODES: Array[String] = ["excise_inspection", "bothy_raid", "gunpowder_proof_test"]

## Authoritative Pure-Integer Simulation State (ZERO floats! Losslessly persisted via export_state_dict)
var world_seed: int = 8701
var current_tick: int = 1440 * 14
var current_year: int = 124
var current_day: int = 14

var next_distillery_seq: int = 1
var next_malt_seq: int = 1
var next_spirit_seq: int = 1
var next_cask_seq: int = 1
var next_antiseptic_seq: int = 1
var next_audit_seq: int = 1
var next_event_seq: int = 1

var crown_excise_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"distillery_count": 0,
}

var distilleries: Dictionary = {}           # int ($i64) distillery_id -> Highland Glen Distillery Record
var distillery_order: Array[int] = []       # Ordered distillery IDs matching Chronicle settlements
var malt_batches: Dictionary = {}           # int ($i64) malt_batch_id -> Kiln-Dried Peated Malt Record
var spirit_batches: Dictionary = {}         # int ($i64) spirit_batch_id -> Copper Pot-Still Spirit Record
var cask_lots: Dictionary = {}              # int ($i64) cask_lot_id -> Aged Sherry-Oak Usquebaugh Record
var antiseptic_deliveries: Dictionary = {}  # int ($i64) antiseptic_id -> PlagueMedicineSim Infirmary Supply Record
var excise_docket: Array[Dictionary] = []   # Crown Excise Gauger Audits, Charters & Illicit Bothy Raids
var hazard_log: Array[Dictionary] = []      # Wet-peat stalls, methanol foreshots, vapor flash-fires & seizures
var slots: Dictionary = {}                  # int player_slot -> Strictly Isolated Per-Slot Distiller State
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References
var weather_sim: WeatherClimateSim = null
var mills_sim: HydropowerMillsSim = null
var viticulture_sim: ViticultureSim = null
var plague_sim: PlagueMedicineSim = null
var herbal_sim: HerbalismSim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null


func _init(p_world_seed: int = 8701, p_tick: int = 1440 * 14, p_year: int = 124) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in DISTILLERY_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


# ===================================================================== Live Cross-System Attachments

func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_mills_sim(sim: HydropowerMillsSim) -> void:
	mills_sim = sim


func attach_viticulture_sim(sim: ViticultureSim) -> void:
	viticulture_sim = sim


func attach_plague_sim(sim: PlagueMedicineSim) -> void:
	plague_sim = sim


func attach_herbal_sim(sim: HerbalismSim) -> void:
	herbal_sim = sim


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


## GameSession subsystem lifecycle hooks (never owns player singletons).
func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if not slots.has(slot):
		join_slot(slot, person_id, "Distiller_%d" % slot, 4000, "clanfolk")
	else:
		var st: Dictionary = slots[slot]
		st["active"] = true
		if person_id != 0:
			st["person_id"] = person_id


func on_leave_slot(slot: int) -> void:
	if slots.has(slot):
		(slots[slot] as Dictionary)["active"] = false


# ===================================================================== Pure Integer Helpers & Lossless $i64 Allocators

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


func _alloc_distillery_id(settlement_id: int) -> int:
	var seq := next_distillery_seq
	next_distillery_seq += 1
	return _alloc_id64(DISTILLERY_ID_TAG, settlement_id ^ (seq * 4099), RealmRng.STREAM_WG_RESOURCES, seq)


func _alloc_malt_id(slot_id: int, distillery_id: int) -> int:
	var seq := next_malt_seq
	next_malt_seq += 1
	return _alloc_id64(MALT_BATCH_ID_TAG, distillery_id ^ (slot_id * 65537 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_spirit_id(slot_id: int, malt_id: int) -> int:
	var seq := next_spirit_seq
	next_spirit_seq += 1
	return _alloc_id64(SPIRIT_BATCH_ID_TAG, malt_id ^ (slot_id * 131071 + seq), RealmRng.STREAM_FIRE_IGNITE, seq)


func _alloc_cask_id(slot_id: int, spirit_id: int) -> int:
	var seq := next_cask_seq
	next_cask_seq += 1
	return _alloc_id64(CASK_LOT_ID_TAG, spirit_id ^ (slot_id * 99991 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_antiseptic_id(slot_id: int, spirit_id: int) -> int:
	var seq := next_antiseptic_seq
	next_antiseptic_seq += 1
	return _alloc_id64(ANTISEPTIC_ID_TAG, spirit_id ^ (slot_id * 262139 + seq), RealmRng.STREAM_PLR_DISEASE, seq)


func _alloc_audit_id(slot_id: int, spirit_id: int) -> int:
	var seq := next_audit_seq
	next_audit_seq += 1
	return _alloc_id64(EXCISE_AUDIT_ID_TAG, spirit_id ^ (slot_id * 524287 + seq), RealmRng.STREAM_POL_ADMIN, seq)


# ===================================================================== Player Slot Lifecycle & Zero-Drift Accounting

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 5000,
	culture_id: String = "clanfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Master_Distiller_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "clanfolk"

	var bot_stock := {}
	var bot_pot := {}
	for bid: String in BOTANICAL_ORDER:
		bot_stock[bid] = 0
		bot_pot[bid] = 8600

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"royal_charter_licensed": false,
		"charter_ledger_item_id": 0,
		"botanical_stock": bot_stock,
		"botanical_potency_bp": bot_pot,
		"malt_batch_ids": [],
		"spirit_batch_ids": [],
		"cask_lot_ids": [],
		"antiseptic_ids": [],
		"excise_audit_ids": [],
		"usquebaugh_ledger_item_ids": [],
		"antiseptic_ledger_item_ids": [],
		"wet_peat_stalls": 0,
		"foreshots_taints": 0,
		"still_flash_fires": 0,
		"gunpowder_proof_passes": 0,
		"gunpowder_proof_failures": 0,
		"excise_seizures": 0,
		"stills_smashed": 0,
		"antiseptic_deliveries_count": 0,
		"distiller_prestige": 0,
		"gross_revenue_cp": 0,
		"net_revenue_cp": 0,
		"excise_paid_cp": 0,
		"fines_paid_cp": 0,
		"fines_owed_cp": 0,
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


func get_distillery(distillery_id: int) -> Dictionary:
	if not distilleries.has(distillery_id):
		return {}
	return (distilleries[distillery_id] as Dictionary).duplicate(true)


func get_distillery_by_archetype(archetype: String) -> Dictionary:
	for did: int in distillery_order:
		var dd: Dictionary = distilleries[did]
		if String(dd["archetype"]) == archetype:
			return dd.duplicate(true)
	return {}


func list_distillery_ids() -> Array[int]:
	return distillery_order.duplicate()


## Verifies exact copper-pence conservation across ALL slots + Crown Excise Treasury + Vendor Sinks (`0 cp` drift!).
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
		sum_excise += int(st["excise_paid_cp"])
		sum_fines += int(st["fines_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current + crown_excise_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_revenue_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0 and (sum_excise + sum_fines) == crown_excise_treasury_cp and sum_vendor == vendor_sink_cp and sum_gross == total_gross_revenue_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current,
		"crown_excise_treasury_cp": crown_excise_treasury_cp,
		"excise_paid_cp": sum_excise,
		"fines_paid_cp": sum_fines,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
	}


# ===================================================================== CommandBus & CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_mills: HydropowerMillsSim = null,
	p_viticulture: ViticultureSim = null,
	p_plague: PlagueMedicineSim = null,
	p_herbal: HerbalismSim = null,
	p_trial: TrialSim = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, p_ledger, p_weather, p_mills, p_viticulture, p_plague, p_herbal, p_trial)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_mills: HydropowerMillsSim = null,
	p_viticulture: ViticultureSim = null,
	p_plague: PlagueMedicineSim = null,
	p_herbal: HerbalismSim = null,
	p_trial: TrialSim = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_mills := p_mills if p_mills != null else mills_sim
	var eff_vit := p_viticulture if p_viticulture != null else viticulture_sim
	var eff_plague := p_plague if p_plague != null else plague_sim
	var eff_herbal := p_herbal if p_herbal != null else herbal_sim
	var eff_trial := p_trial if p_trial != null else trial_sim

	match op:
		&"distill_kiln_peat_malt":
			return kiln_peat_malt(
				player_slot,
				int(args["distillery_id"]),
				int(args["barley_bushels"]),
				bool(args["peat_cured_in_ricks"]),
				int(args["peat_intensity_bp"]),
				eff_weather,
				eff_mills,
				eff_ledger,
				int(args.get("mill_facility_id", 0))
			)
		&"distill_run_copper_still":
			return run_copper_still(
				player_slot,
				int(args["malt_batch_id"]),
				int(args["still_temp_dc"]),
				String(args["cut_mode"]),
				bool(args["worm_tub_cooled"]),
				bool(args.get("licensed_still", true)),
				int(args.get("dilution_bp", 0)),
				eff_mills,
				eff_weather,
				eff_ledger,
				bool(args.get("run_live_matter", true))
			)
		&"distill_age_oak_cask":
			return age_oak_cask(
				player_slot,
				int(args["spirit_batch_id"]),
				int(args["aging_years"]),
				bool(args["use_sherry_barrique"]),
				eff_vit,
				eff_ledger,
				int(args.get("viticulture_barrique_id", 0))
			)
		&"distill_supply_antiseptic":
			return supply_antiseptic(
				player_slot,
				int(args["spirit_batch_id"]),
				int(args["town_id"]),
				String(args["botanical_id"]),
				eff_plague,
				eff_herbal,
				eff_ledger
			)
		&"distill_excise_gauger_raid":
			return excise_gauger_raid(
				player_slot,
				int(args["spirit_batch_id"]),
				String(args["audit_mode"]),
				eff_trial,
				eff_ledger
			)
		_:
			return {"ok": false, "error": "unknown_distillery_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Highland Glens & Abbey Stillhouses

## Binds to a live C++ `Chronicle` world, anchoring real highland moors, burns & abbey valleys
## into 4 authentic distillery archetypes with 100% Rule-of-Tincture `HeraldryGenerator` banners!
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

	distilleries.clear()
	distillery_order.clear()
	var count := mini(maxi(raw_setls.size(), 4), 8)
	for i in range(count):
		var sd: Dictionary = raw_setls[i % raw_setls.size()]
		var sid := int(sd.get("id", 8701 + i))
		var sname := String(sd.get("name", "Glenloch %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Glenloch %d" % (i + 1)
		var realm_id := int(sd.get("owner", 0))
		var realm_name := "Highland Crown March"
		if realms_by_id.has(realm_id):
			realm_name = String((realms_by_id[realm_id] as Dictionary).get("name", realm_name))

		var culture_id := "clanfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				culture_id = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var spirit_index_bp := BPS_MAX
		if chronicle.has_method(&"prices"):
			var pr_v: Variant = chronicle.call(&"prices", sid)
			if pr_v is Dictionary and (pr_v as Dictionary).get("goods") is Array:
				for gv in ((pr_v as Dictionary)["goods"] as Array):
					if gv is Dictionary:
						var gd: Dictionary = gv
						var gname := String(gd.get("name", gd.get("id", ""))).to_lower()
						var ir_v: Variant = gd.get("index_ratio", 1.0)
						if (ir_v is float or ir_v is int) and not (ir_v is bool) and is_finite(float(ir_v)):
							var ir_bp := clampi(int(round(float(ir_v) * 10000.0)), 9000, 14800)
							if gname.contains("grain") or gname.contains("ale") or gname.contains("wine") or gname.contains("spice"):
								spirit_index_bp = ir_bp

		var arch: String = DISTILLERY_ORDER[i % DISTILLERY_ORDER.size()]
		var aspec: Dictionary = DISTILLERY_SPECS[arch]
		var did := _alloc_distillery_id(sid ^ (i * 37))
		var d_name := "%s — %s" % [String(aspec["title"]), sname]

		# Live 100% Rule-of-Tincture Royal Excise & Clan Glen Heraldry!
		var clan_arms := HeraldryGenerator.generate_arms(world_seed, sid * 61 + i * 29, culture_id, {
			"entity_kind": "highland_distillery",
			"entity_name": d_name,
			"preferred_charge": "stag" if (arch == "glen_peat_moss" or arch == "heather_burn_valley") else ("wave" if arch == "coastal_sea_loch" else "crown"),
			"data_dir": data_dir,
		})
		var excise_arms := HeraldryGenerator.generate_arms(world_seed, sid * 73 + i * 41, "imperial", {
			"entity_kind": "royal_excise",
			"entity_name": String(aspec["excise_district"]),
			"preferred_charge": "crown",
			"field_primary": "gules" if (i % 2 == 0) else "azure",
			"field_secondary": "or",
			"charge_tincture": "or" if (i % 2 == 0) else "argent",
			"data_dir": data_dir,
		})

		distilleries[did] = {
			"distillery_id": did,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"distillery_name": d_name,
			"archetype": arch,
			"realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"excise_district": String(aspec["excise_district"]),
			"peat_phenol_bonus_ppm": int(aspec["peat_phenol_bonus_ppm"]),
			"burn_temp_dc": int(aspec["burn_temp_dc"]),
			"base_burn_flow_ls": int(aspec["base_burn_flow_ls"]),
			"gravity_bonus_bp": int(aspec["gravity_bonus_bp"]),
			"spirit_index_bp": spirit_index_bp,
			"stillhouse_integrity_bp": BPS_MAX,
			"clan_heraldry": clan_arms,
			"excise_heraldry": excise_arms,
			"total_gallons_distilled": 0,
			"excise_raids_count": 0,
		}
		distillery_order.append(did)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"distillery_count": distillery_order.size(),
	}
	return {
		"ok": true,
		"distillery_count": distillery_order.size(),
		"settlement_count": raw_setls.size(),
		"chronicle_state_hash": c_hash,
		"distillery_ids": distillery_order.duplicate(),
	}


# ===================================================================== 2. Highland Peat-Cutting, Floor Malting & Pagoda Kiln Drying

## Imports genuinely foraged/dried highland flora directly from live `HerbalismSim`!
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
			var mapped := String(HERBALISM_TO_DISTILLERY_BOTANICAL.get(sp_id, ""))
			if mapped == "":
				continue
			bstock[mapped] = int(bstock.get(mapped, 0)) + qty
			var pot_bp := int(rec.get("potency_bps", rec.get("last_potency_bps", 8400)))
			bpot[mapped] = maxi(int(bpot.get(mapped, 8400)), pot_bp)
			imported[mapped] = int(imported.get(mapped, 0)) + qty
			total += qty

	return {
		"ok": true,
		"imported_total": total,
		"imported": imported,
		"botanical_stock": bstock.duplicate(true),
		"botanical_potency_bp": bpot.duplicate(true),
	}


## Floor-malts germinated barley, dries over smoldering highland turf-peat in the Pagoda Kiln,
## grist-mills via live `HydropowerMillsSim`, and mashes with crisp spring burn water!
##   - Wet rain-soaked peat (`rain`/`storm` or `precipitation_bps >= 4000`) WITHOUT air-stacked
##     turf-ricks (`peat_cured_in_ricks == false`) triggers **`wet_peat_smoke_stall`** (-45% kiln
##     drying rate, damp low mash gravity, muted smoke)!
##   - Dry turf-ricked peat (`peat_cured_in_ricks == true` or dry weather) delivers crisp phenolic
##     peat-malted barley (`peat_phenol_ppm`) & high mash gravity (`mash_gravity_bp`)!
@warning_ignore("integer_division")
func kiln_peat_malt(
	player_slot: int,
	distillery_id: int,
	barley_bushels: int,
	peat_cured_in_ricks: bool,
	peat_intensity_bp: int,
	p_weather: WeatherClimateSim = null,
	p_mills: HydropowerMillsSim = null,
	p_ledger: ItemLedger = null,
	mill_facility_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not distilleries.has(distillery_id):
		return {"ok": false, "error": "unknown_distillery"}
	if barley_bushels <= 0 or barley_bushels > 200:
		return {"ok": false, "error": "invalid_barley_bushels"}
	if peat_intensity_bp < 0 or peat_intensity_bp > BPS_MAX:
		return {"ok": false, "error": "invalid_peat_intensity_bp"}

	var dist: Dictionary = distilleries[distillery_id]
	var st: Dictionary = slots[player_slot]
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_mills := p_mills if p_mills != null else mills_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(dist["chronicle_settlement_id"])

	var cost_cp := barley_bushels * BARLEY_MALT_CP_PER_BUSHEL
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_malting", "required_cp": cost_cp}

	# Inspect live WeatherClimateSim for Highland rainfall & humidity!
	var w_state := "clear"
	var season := "Autumn"
	var precip_bps := 0
	var hum_bps := 5600
	var amb_dc := 115
	if eff_weather != null:
		var wsnap := eff_weather.get_snapshot()
		w_state = String(wsnap.get("weather_state", "clear")).strip_edges().to_lower()
		season = String(wsnap.get("season", "Autumn"))
		precip_bps = int(wsnap.get("precipitation_bps", 0))
		hum_bps = int(wsnap.get("humidity_bps", 5600))
		amb_dc = int(wsnap.get("ambient_temp_dc", 115))

	# Couple directly with live `HydropowerMillsSim` for grist malt-milling & highland spring burn flow!
	var mill_bridged := false
	var chosen_mill_id := 0
	var mill_torque_nm_bp := 0
	var burn_flow_ls := int(dist["base_burn_flow_ls"])
	if eff_mills != null and not eff_mills.facilities.is_empty():
		if mill_facility_id != 0 and eff_mills.facilities.has(mill_facility_id):
			chosen_mill_id = mill_facility_id
		else:
			for fid: int in _sorted_int_keys(eff_mills.facilities):
				var fac: Dictionary = eff_mills.facilities[fid]
				if String(fac.get("facility_kind", "")) == "gristmill":
					chosen_mill_id = fid
					break
			if chosen_mill_id == 0:
				chosen_mill_id = _sorted_int_keys(eff_mills.facilities)[0]
		if chosen_mill_id != 0:
			var m_tel := eff_mills.compute_facility_telemetry(chosen_mill_id, eff_weather)
			if bool(m_tel.get("ok", false)):
				mill_bridged = true
				mill_torque_nm_bp = int(m_tel.get("torque_nm_bp", 0))
				var mf := int(m_tel.get("flow_ls", 0))
				if mf > 0:
					burn_flow_ls = mf

	# Check whether rain-soaked peat stalls Pagoda Kiln drying (`wet_peat_smoke_stall`)!
	var is_rain_wet := (w_state in ["rain", "storm", "snow", "blizzard"]) or (precip_bps >= WET_PEAT_STALL_PRECIP_BP) or (hum_bps >= 8200)
	var wet_peat_stall := is_rain_wet and (not peat_cured_in_ricks)

	# Deduct exact barley & peat-kiln operating cost (`0 cp` drift!)
	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -cost_cp)

	var kiln_hours := 44 if wet_peat_stall else 24
	var drying_rate_bp := 5500 if wet_peat_stall else BPS_MAX
	var mill_grist_bonus_bp := 480 if (mill_bridged and mill_torque_nm_bp > 0) else 0
	var mash_gravity_bp := 10520 + int(dist["gravity_bonus_bp"]) + mill_grist_bonus_bp
	if wet_peat_stall:
		mash_gravity_bp = 10240  # Damp, under-dried malt yields thin sluggish wort!
	var peat_phenol_ppm := 0
	if wet_peat_stall:
		peat_phenol_ppm = clampi(8 + (peat_intensity_bp * 12) / BPS_MAX, 8, 22)
	else:
		peat_phenol_ppm = clampi(
			int(dist["peat_phenol_bonus_ppm"]) + (peat_intensity_bp * 36) / BPS_MAX + (6 if peat_cured_in_ricks else 0),
			14,
			68
		)

	var wash_gallons := maxi(10, (barley_bushels * (16 if not wet_peat_stall else 10)) / 10)
	if mill_bridged and not wet_peat_stall:
		wash_gallons = (wash_gallons * 115) / 100  # Fine stone-milled grist boosts fermentable sugar extraction +15%!

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var malt_id := _alloc_malt_id(player_slot, distillery_id)
	var status := "wet_peat_smoke_stall" if wet_peat_stall else "kiln_malted_ready"

	var mrec := {
		"malt_batch_id": malt_id,
		"distillery_id": distillery_id,
		"distillery_name": String(dist["distillery_name"]),
		"owner_slot": player_slot,
		"barley_bushels": barley_bushels,
		"peat_cured_in_ricks": peat_cured_in_ricks,
		"peat_intensity_bp": peat_intensity_bp,
		"peat_phenol_ppm": peat_phenol_ppm,
		"mash_gravity_bp": mash_gravity_bp,
		"wash_gallons": wash_gallons,
		"wash_remaining_gal": wash_gallons,
		"kiln_hours": kiln_hours,
		"drying_rate_bp": drying_rate_bp,
		"wet_peat_smoke_stall": wet_peat_stall,
		"mill_bridged": mill_bridged,
		"mill_facility_id": chosen_mill_id,
		"mill_torque_nm_bp": mill_torque_nm_bp,
		"burn_flow_ls": burn_flow_ls,
		"weather_state": w_state,
		"season": season,
		"ambient_temp_dc": amb_dc,
		"cost_cp": cost_cp,
		"status": status,
		"malted_tick": current_tick,
	}
	malt_batches[malt_id] = mrec
	(st["malt_batch_ids"] as Array).append(malt_id)

	if wet_peat_stall:
		st["wet_peat_stalls"] = int(st["wet_peat_stalls"]) + 1
		var wmsg := "WET PEAT SMOKE STALL at %s! Rain-soaked unstacked turf slowed Pagoda Kiln drying to %d hrs (-45%% rate, gravity %d bp) — cure turf in dry peat-ricks!" % [
			String(dist["distillery_name"]), kiln_hours, mash_gravity_bp
		]
		_push_distillery_notice(player_slot, "event.ThreatEscalated", c_sid, wmsg, 0.84, true)
		_record_hazard(player_slot, distillery_id, "wet_peat_smoke_stall", kiln_hours, wmsg)
	else:
		_push_distillery_notice(player_slot, "event.Harvest", c_sid,
			"Pagoda Kiln dried %d bu peated barley at %s (%d ppm peat phenol, %d bp mash gravity, %d gal wash%s)!" % [
				barley_bushels, String(dist["distillery_name"]), peat_phenol_ppm, mash_gravity_bp, wash_gallons,
				", milled via HydropowerMillsSim" if mill_bridged else ""
			], 0.72, false)

	_log_command(player_slot, &"distill_kiln_peat_malt", distillery_id,
		"Kiln malt %s: bu=%d phenol=%d ppm gravity=%d bp mill=%s" % [status, barley_bushels, peat_phenol_ppm, mash_gravity_bp, str(mill_bridged)])

	return {
		"ok": true,
		"malt_batch_id": malt_id,
		"status": status,
		"hazard": "wet_peat_smoke_stall" if wet_peat_stall else "",
		"wet_peat_smoke_stall": wet_peat_stall,
		"peat_phenol_ppm": peat_phenol_ppm,
		"mash_gravity_bp": mash_gravity_bp,
		"wash_gallons": wash_gallons,
		"kiln_hours": kiln_hours,
		"drying_rate_bp": drying_rate_bp,
		"mill_bridged": mill_bridged,
		"mill_facility_id": chosen_mill_id,
		"burn_flow_ls": burn_flow_ls,
		"cost_cp": cost_cp,
		"malt_batch": mrec.duplicate(true),
	}


# ===================================================================== 3. Live C++ MatterSim Copper Onion Pot-Still Fractional Cut & Worm-Tub Condenser

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a LIVE C++ `MatterSim` Copper Onion Pot-Still Fractional Distillation & Worm-Tub Probe!
##   - Precision Heart Cut (`78.0°C–84.0°C` / `780..840 dc`, `cut_mode == "hearts_cut"`, `worm_tub_cooled == true`):
##       * Ethanol wash boils cleanly into rising `steam` across the arched swan-neck lyne-arm into
##         the highland burn-chilled oak worm-tub (`9°C`), condensing pure liquid droplets
##         (`condensate_cells > 0`, `fire_cells == 0`, `heart_cut_ok == true`)!
##   - Negative Control 1 (`< 70.0°C` or `cut_mode == "keep_foreshots"`):
##       * Early low-boiling methanol foreshots (`64.7°C`) pass unseparated into receiver ->
##         **`foreshots_blindness_taint`** (`foreshots_tainted == true`, `methanol_ppm >= 3600`)!
##   - Negative Control 2 (`>= 115.0°C` or `worm_tub_cooled == false`):
##       * Overfired firebox or uncooled dry worm-tub lets volatile spirit vapor flash-ignite inside
##         C++ `MatterSim` -> **`still_vapor_flash_fire`** (`fire_cells > 0`, `flash_fire == true`)!
@warning_ignore("integer_division")
static func run_pot_still_matter_probe(
	still_temp_dc: int,
	cut_mode: String = "hearts_cut",
	worm_tub_cooled: bool = true,
	burn_temp_dc: int = 85
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var mode := cut_mode.strip_edges().to_lower()
	var is_flash_fire := (still_temp_dc >= FLASH_FIRE_MIN_DC) or (not worm_tub_cooled)
	var is_foreshots := (not is_flash_fire) and ((still_temp_dc < FORESHOTS_MAX_DC) or (mode == "keep_foreshots"))

	var size := Vector3i(16, 12, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	var target_c := clampf(float(still_temp_dc) / 10.0, 45.0, 260.0)
	if not worm_tub_cooled and target_c < 118.0:
		target_c = 122.0  # Dry uncooled worm-tub causes vapor back-pressure & flash-over >= 115°C!
	if mode == "keep_foreshots" and target_c >= 70.0 and not is_flash_fire:
		target_c = 66.2   # Capturing early 64.7..69.0°C methanol foreshots fraction!
	var burn_c := clampf(float(burn_temp_dc) / 10.0, 4.0, 16.0)

	# Local ethanol/methanol wash phase transition bounds inside copper pot-still MatterSim probe!
	if reg.rows.has("water"):
		(reg.rows["water"] as Dictionary)["boil"] = 64.5 if is_foreshots else 78.0
	if reg.rows.has("steam"):
		(reg.rows["steam"] as Dictionary)["condense"] = 62.0 if is_foreshots else 74.0
		(reg.rows["steam"] as Dictionary)["condense_into"] = "water"
		(reg.rows["steam"] as Dictionary)["lifetime"] = 8.0
	if reg.rows.has("fire"):
		(reg.rows["fire"] as Dictionary)["spawn_temp"] = maxf(target_c + 180.0, 320.0)
		(reg.rows["fire"] as Dictionary)["emit_temp"] = maxf(target_c + 220.0, 360.0)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 14.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 16)
	msim.call(&"set_focus", Vector3(8.0, 6.0, 5.0), 34.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))      # High-conductivity copper onion pot-still shell
	var id_wood := int(mids.get("wood", 4))      # Oak worm-tub staves & stillhouse rafters
	var id_water := int(mids.get("water", 9))    # Barley wash / condensed Aqua Vitae spirit
	var id_steam := int(mids.get("steam", 11))   # Spirit vapor rising through swan-neck lyne-arm
	var id_fire := int(mids.get("fire", 15))     # Volatile vapor flash-fire ignition
	var id_smoke := int(mids.get("smoke", 16))

	# Brick still hearth (x=2..6, y=0..2, z=3..6) + Copper Onion Pot-Still vessel (y=3..7)
	msim.call(&"paint_box", Vector3i(2, 0, 3), Vector3i(6, 2, 6), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 3, 3), Vector3i(6, 7, 6), id_iron, true)
	msim.call(&"paint_box", Vector3i(3, 4, 4), Vector3i(5, 7, 5), 0, true)
	msim.call(&"paint_box", Vector3i(3, 4, 4), Vector3i(5, 5, 5), id_water, false)

	# Right Oak Worm-Tub Condenser (x=9..13, y=2..7, z=3..6) with cold highland spring burn jacket!
	msim.call(&"paint_box", Vector3i(9, 2, 3), Vector3i(13, 7, 6), id_wood, true)
	msim.call(&"paint_box", Vector3i(10, 3, 4), Vector3i(12, 7, 5), 0, true)

	var peak_still_c := 14.0
	var vapor_cells := 0
	var condensate_cells := 0
	var fire_cells := 0
	var smoke_cells := 0
	var thermal_curve_dc: Array[int] = []

	for step_i in range(20):
		var ramp_frac := minf(1.0, float(step_i + 1) / 8.0)
		var cur_c := 18.0 + (target_c - 18.0) * ramp_frac

		for x in range(3, 6):
			for z in range(4, 6):
				msim.call(&"set_temperature", Vector3i(x, 3, z), cur_c)
				msim.call(&"set_temperature", Vector3i(x, 4, z), cur_c)
				msim.call(&"set_temperature", Vector3i(x, 5, z), cur_c * 0.995)

		if is_flash_fire and step_i >= 6:
			# Volatile ethanol vapor flashes across firebox & uncooled lyne-arm into real C++ MatterSim fire!
			msim.call(&"paint_box", Vector3i(3, 6, 4), Vector3i(5, 8, 5), id_fire, false)
			msim.call(&"set_cell", Vector3i(7, 7, 4), id_fire, false)
			msim.call(&"set_cell", Vector3i(10, 6, 4), id_fire, false)
			for fx in [3, 4, 5, 7, 10]:
				msim.call(&"set_temperature", Vector3i(fx, 7, 4), maxf(cur_c, 138.0))
		elif step_i >= 5 and worm_tub_cooled:
			# Spirit vapor crosses copper swan-neck & physically condenses inside burn-chilled worm-tub!
			msim.call(&"set_cell", Vector3i(10, 6, 4), id_steam, false)
			msim.call(&"set_temperature", Vector3i(10, 6, 4), burn_c + 2.0)
			msim.call(&"set_temperature", Vector3i(10, 5, 4), burn_c)
			msim.call(&"set_temperature", Vector3i(11, 5, 4), burn_c)
			msim.call(&"set_temperature", Vector3i(11, 4, 4), burn_c)
			msim.call(&"set_temperature", Vector3i(11, 4, 5), burn_c)

		msim.call(&"step", 0.05)

		var step_max := 14.0
		var step_vap := 0
		var step_cond := 0
		var step_fire := 0
		var step_smoke := 0
		for x in range(2, 14):
			for y in range(2, 11):
				for z in range(3, 7):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_steam:
						step_vap += 1
					if x >= 10 and x <= 12 and y >= 3 and y <= 7 and (z == 4 or z == 5) and mid == id_water:
						step_cond += 1
					if mid == id_fire:
						step_fire += 1
					elif mid == id_smoke:
						step_smoke += 1
					if x >= 3 and x <= 5 and y >= 4 and y <= 5 and (z == 4 or z == 5):
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc) and tc > step_max:
							step_max = tc
		if step_vap > vapor_cells:
			vapor_cells = step_vap
		if step_cond > condensate_cells:
			condensate_cells = step_cond
		if step_fire > fire_cells:
			fire_cells = step_fire
		if step_smoke > smoke_cells:
			smoke_cells = step_smoke
		if step_max > peak_still_c:
			peak_still_c = step_max
		thermal_curve_dc.append(int(round(step_max * 10.0)))

	var peak_still_dc := int(round(peak_still_c * 10.0))
	var flash_fire := is_flash_fire and (fire_cells > 0) and (peak_still_dc >= FLASH_FIRE_MIN_DC or not worm_tub_cooled)
	var foreshots_tainted := (not flash_fire) and (is_foreshots or peak_still_dc < FORESHOTS_MAX_DC)
	var heart_cut_ok := (not flash_fire) and (not foreshots_tainted) and worm_tub_cooled \
		and peak_still_dc >= HEART_CUT_MIN_DC and peak_still_dc <= HEART_CUT_MAX_DC + 10 \
		and condensate_cells > 0 and fire_cells == 0

	return {
		"ok": true,
		"cut_mode": mode,
		"still_temp_dc": still_temp_dc,
		"peak_still_dc": peak_still_dc,
		"worm_tub_cooled": worm_tub_cooled,
		"burn_temp_dc": burn_temp_dc,
		"vapor_cells": vapor_cells,
		"condensate_cells": condensate_cells,
		"fire_cells": fire_cells,
		"smoke_cells": smoke_cells,
		"heart_cut_ok": heart_cut_ok,
		"foreshots_tainted": foreshots_tainted,
		"flash_fire": flash_fire,
		"methanol_ppm": 4200 if foreshots_tainted else 0,
		"thermal_curve_dc": thermal_curve_dc,
	}


## Evaluates the historic Highland **Gunpowder Proof Test**:
## Spirit-soaked black gunpowder burns with a crisp blue flame strictly when `spirit_proof_bp >= 5750`
## (57.5% ABV / 100 Imperial Proof) and free of toxic methanol foreshots!
static func evaluate_gunpowder_proof_test(spirit_proof_bp: int, foreshots_tainted: bool) -> Dictionary:
	if foreshots_tainted:
		return {
			"passed": false,
			"flame_color": "toxic_green_haze",
			"spirit_proof_bp": spirit_proof_bp,
			"verdict": "foreshots_blindness_taint",
		}
	if spirit_proof_bp >= GUNPOWDER_PROOF_MIN_BP:
		return {
			"passed": true,
			"flame_color": "crisp_blue_flame",
			"spirit_proof_bp": spirit_proof_bp,
			"verdict": "gunpowder_proof_passed",
		}
	return {
		"passed": false,
		"flame_color": "wet_fizzle_dud",
		"spirit_proof_bp": spirit_proof_bp,
		"verdict": "watered_spirit_proof_failed",
	}


## Runs fermented peated barley wash through a Copper Onion Pot-Still & Highland Burn Worm-Tub Condenser!
##   - Precision Heart Cut (`78.0–84.0°C`) + Cold Worm-Tub -> pure Heart Aqua Vitae passing Gunpowder Proof!
##   - Negative Control 1 (`< 70.0°C` / `keep_foreshots`) -> `foreshots_blindness_taint`!
##   - Negative Control 2 (`>= 115.0°C` or dry uncooled worm-tub) -> live MatterSim `still_vapor_flash_fire` (`fire > 0`)!
@warning_ignore("integer_division")
func run_copper_still(
	player_slot: int,
	malt_batch_id: int,
	still_temp_dc: int,
	cut_mode: String,
	worm_tub_cooled: bool,
	licensed_still: bool = true,
	dilution_bp: int = 0,
	p_mills: HydropowerMillsSim = null,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null,
	run_live_matter: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not malt_batches.has(malt_batch_id):
		return {"ok": false, "error": "unknown_malt_batch"}
	var mode := cut_mode.strip_edges().to_lower()
	if not (mode in VALID_CUT_MODES):
		return {"ok": false, "error": "unknown_cut_mode:%s" % cut_mode}
	if dilution_bp < 0 or dilution_bp > 6000:
		return {"ok": false, "error": "invalid_dilution_bp"}

	var mrec: Dictionary = malt_batches[malt_batch_id]
	if int(mrec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "ownership_mismatch"}
	if int(mrec["wash_remaining_gal"]) <= 0:
		return {"ok": false, "error": "malt_wash_exhausted"}

	var dist_id := int(mrec["distillery_id"])
	var dist: Dictionary = distilleries[dist_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_mills := p_mills if p_mills != null else mills_sim
	var eff_weather := p_weather if p_weather != null else weather_sim
	var c_sid := int(dist["chronicle_settlement_id"])

	var cost_cp := STILL_RUN_FUEL_CP
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_still_run", "required_cp": cost_cp}

	# Read cold highland burn flow from linked HydropowerMillsSim if present
	var burn_flow_ls := int(mrec["burn_flow_ls"])
	var linked_mill_id := int(mrec["mill_facility_id"])
	if eff_mills != null and linked_mill_id != 0 and eff_mills.facilities.has(linked_mill_id):
		var mt := eff_mills.compute_facility_telemetry(linked_mill_id, eff_weather)
		if bool(mt.get("ok", false)) and int(mt.get("flow_ls", 0)) > 0:
			burn_flow_ls = int(mt["flow_ls"])

	# Execute LIVE C++ MatterSim Copper Pot-Still & Worm-Tub Condenser Probe!
	var probe := {}
	if run_live_matter:
		probe = run_pot_still_matter_probe(still_temp_dc, mode, worm_tub_cooled, int(dist["burn_temp_dc"]))
		if not bool(probe.get("ok", false)):
			return probe
	else:
		var is_ff := (still_temp_dc >= FLASH_FIRE_MIN_DC) or (not worm_tub_cooled)
		var is_fs := (not is_ff) and ((still_temp_dc < FORESHOTS_MAX_DC) or (mode == "keep_foreshots"))
		probe = {
			"ok": true,
			"cut_mode": mode,
			"still_temp_dc": still_temp_dc,
			"peak_still_dc": 1360 if is_ff else (662 if is_fs else clampi(still_temp_dc, 785, 835)),
			"worm_tub_cooled": worm_tub_cooled,
			"burn_temp_dc": int(dist["burn_temp_dc"]),
			"vapor_cells": 6,
			"condensate_cells": 0 if is_ff else 8,
			"fire_cells": 14 if is_ff else 0,
			"smoke_cells": 8 if is_ff else 0,
			"heart_cut_ok": (not is_ff) and (not is_fs),
			"foreshots_tainted": is_fs,
			"flash_fire": is_ff,
			"methanol_ppm": 4200 if is_fs else 0,
			"thermal_curve_dc": [1360] if is_ff else ([662] if is_fs else [805]),
		}

	# Deduct still firing & hearth fuel (`0 cp` drift!)
	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -cost_cp)

	var wash_used := int(mrec["wash_remaining_gal"])
	mrec["wash_remaining_gal"] = 0

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var spirit_id := _alloc_spirit_id(player_slot, malt_batch_id)
	var peak_dc := int(probe["peak_still_dc"])

	# ---- NEGATIVE CONTROL 2: Volatile Alcohol Vapor Flash-Fire (`still_vapor_flash_fire`, fire > 0)! ----
	if bool(probe.get("flash_fire", false)) or int(probe.get("fire_cells", 0)) > 0:
		st["still_flash_fires"] = int(st["still_flash_fires"]) + 1
		dist["stillhouse_integrity_bp"] = maxi(2500, int(dist["stillhouse_integrity_bp"]) - 3500)
		var fmsg := "STILL VAPOR FLASH FIRE (%d.%d°C, %d MatterSim fire cells) at %s! %s ignited volatile alcohol vapor — copper stillhouse damaged & %d gal wash destroyed!" % [
			peak_dc / 10, absi(peak_dc % 10), int(probe["fire_cells"]), String(dist["distillery_name"]),
			"Dry uncooled worm-tub" if not worm_tub_cooled else "Overfired brick furnace",
			wash_used
		]
		_push_distillery_notice(player_slot, "event.FireStarted", c_sid, fmsg, 0.96, true)
		_record_hazard(player_slot, dist_id, "still_vapor_flash_fire", peak_dc, fmsg)

		var frec := {
			"spirit_batch_id": spirit_id,
			"malt_batch_id": malt_batch_id,
			"distillery_id": dist_id,
			"distillery_name": String(dist["distillery_name"]),
			"owner_slot": player_slot,
			"licensed_still": licensed_still,
			"cut_mode": mode,
			"still_temp_dc": still_temp_dc,
			"peak_still_dc": peak_dc,
			"worm_tub_cooled": worm_tub_cooled,
			"fire_cells": int(probe["fire_cells"]),
			"condensate_cells": int(probe["condensate_cells"]),
			"spirit_gallons": 0,
			"gallons_remaining": 0,
			"spirit_proof_bp": 0,
			"peat_phenol_ppm": 0,
			"methanol_ppm": 0,
			"foreshots_tainted": false,
			"gunpowder_proof_passed": false,
			"flame_color": "flash_explosion",
			"still_smashed": false,
			"excise_cleared": false,
			"status": "still_vapor_flash_fire",
			"distilled_tick": current_tick,
		}
		spirit_batches[spirit_id] = frec
		(st["spirit_batch_ids"] as Array).append(spirit_id)
		_log_command(player_slot, &"distill_run_copper_still", spirit_id,
			"HAZARD still_vapor_flash_fire (%d.%d°C, fire=%d)" % [peak_dc / 10, absi(peak_dc % 10), int(probe["fire_cells"])])
		return {
			"ok": false,
			"error": "still_vapor_flash_fire",
			"hazard": "still_vapor_flash_fire",
			"spirit_batch_id": spirit_id,
			"peak_still_dc": peak_dc,
			"fire_cells": int(probe["fire_cells"]),
			"spirit_gallons": 0,
			"stillhouse_integrity_bp": int(dist["stillhouse_integrity_bp"]),
			"matter_probe": probe,
			"spirit_batch": frec.duplicate(true),
		}

	# ---- NEGATIVE CONTROL 1: Low-Boiling Methanol Foreshots Taint (`foreshots_blindness_taint`)! ----
	if bool(probe.get("foreshots_tainted", false)):
		st["foreshots_taints"] = int(st["foreshots_taints"]) + 1
		var gallons_t := maxi(4, (wash_used * 22) / 100)
		var meth_ppm := int(probe.get("methanol_ppm", 4200))
		var tmsg := "FORESHOTS BLINDNESS TAINT (%d.%d°C, %d ppm methanol) at %s! Uncut low-boiling head fraction poisoned %d gal spirit — rejected by Apothecary & Crown Excise!" % [
			peak_dc / 10, absi(peak_dc % 10), meth_ppm, String(dist["distillery_name"]), gallons_t
		]
		_push_distillery_notice(player_slot, "deed.Poison", c_sid, tmsg, 0.94, true)
		_push_distillery_notice(player_slot, "event.FeastSickness", c_sid, tmsg, 0.90, false)
		_record_hazard(player_slot, dist_id, "foreshots_blindness_taint", meth_ppm, tmsg)

		var trec := {
			"spirit_batch_id": spirit_id,
			"malt_batch_id": malt_batch_id,
			"distillery_id": dist_id,
			"distillery_name": String(dist["distillery_name"]),
			"owner_slot": player_slot,
			"licensed_still": licensed_still,
			"cut_mode": mode,
			"still_temp_dc": still_temp_dc,
			"peak_still_dc": peak_dc,
			"worm_tub_cooled": worm_tub_cooled,
			"fire_cells": 0,
			"condensate_cells": int(probe["condensate_cells"]),
			"spirit_gallons": gallons_t,
			"gallons_remaining": gallons_t,
			"spirit_proof_bp": 5400,
			"peat_phenol_ppm": int(mrec["peat_phenol_ppm"]),
			"methanol_ppm": meth_ppm,
			"foreshots_tainted": true,
			"gunpowder_proof_passed": false,
			"flame_color": "toxic_green_haze",
			"still_smashed": false,
			"excise_cleared": false,
			"status": "foreshots_blindness_taint",
			"distilled_tick": current_tick,
		}
		spirit_batches[spirit_id] = trec
		(st["spirit_batch_ids"] as Array).append(spirit_id)
		_log_command(player_slot, &"distill_run_copper_still", spirit_id,
			"TAINT foreshots_blindness_taint (%d.%d°C, methanol=%d ppm)" % [peak_dc / 10, absi(peak_dc % 10), meth_ppm])
		return {
			"ok": false,
			"error": "foreshots_blindness_taint",
			"hazard": "foreshots_blindness_taint",
			"spirit_batch_id": spirit_id,
			"peak_still_dc": peak_dc,
			"methanol_ppm": meth_ppm,
			"foreshots_tainted": true,
			"gunpowder_proof_passed": false,
			"matter_probe": probe,
			"spirit_batch": trec.duplicate(true),
		}

	# ---- POSITIVE / DILUTED PATH: Copper Pot-Still Heart Cut Condensed Through Highland Burn Worm-Tub! ----
	var temp_offset := absi(peak_dc - HEART_CUT_IDEAL_DC)
	var base_proof_bp := clampi(6550 - temp_offset * 12 + (180 if burn_flow_ls >= 1000 else 0), 5900, 6900)
	var eff_dilution := dilution_bp
	if mode == "watered_spirit" and eff_dilution < 2400:
		eff_dilution = 2600  # Deliberately watered down below 57.5% Gunpowder Proof!
	var final_proof_bp := clampi((base_proof_bp * (BPS_MAX - eff_dilution)) / BPS_MAX, 3200, 7200)
	var gp_test := evaluate_gunpowder_proof_test(final_proof_bp, false)
	var gp_passed := bool(gp_test["passed"])

	var spirit_gal := maxi(8, (wash_used * 26) / 100)
	if bool(mrec["wet_peat_smoke_stall"]):
		spirit_gal = maxi(6, (spirit_gal * 75) / 100)
	var status := "heart_aqua_vitae_ready" if gp_passed else "watered_spirit_below_proof"

	var srec := {
		"spirit_batch_id": spirit_id,
		"malt_batch_id": malt_batch_id,
		"distillery_id": dist_id,
		"distillery_name": String(dist["distillery_name"]),
		"owner_slot": player_slot,
		"licensed_still": licensed_still,
		"cut_mode": mode,
		"still_temp_dc": still_temp_dc,
		"peak_still_dc": peak_dc,
		"worm_tub_cooled": worm_tub_cooled,
		"burn_flow_ls": burn_flow_ls,
		"fire_cells": 0,
		"condensate_cells": int(probe["condensate_cells"]),
		"spirit_gallons": spirit_gal,
		"gallons_remaining": spirit_gal,
		"spirit_proof_bp": final_proof_bp,
		"dilution_bp": eff_dilution,
		"peat_phenol_ppm": int(mrec["peat_phenol_ppm"]),
		"mash_gravity_bp": int(mrec["mash_gravity_bp"]),
		"methanol_ppm": 0,
		"foreshots_tainted": false,
		"gunpowder_proof_passed": gp_passed,
		"flame_color": String(gp_test["flame_color"]),
		"still_smashed": false,
		"excise_cleared": false,
		"status": status,
		"distilled_tick": current_tick,
	}
	spirit_batches[spirit_id] = srec
	(st["spirit_batch_ids"] as Array).append(spirit_id)
	dist["total_gallons_distilled"] = int(dist["total_gallons_distilled"]) + spirit_gal

	if gp_passed:
		st["gunpowder_proof_passes"] = int(st["gunpowder_proof_passes"]) + 1
		_push_distillery_notice(player_slot, "event.Crafted", c_sid,
			"Copper Pot-Still Heart Cut (%d.%d°C) condensed %d gal pure Aqua Vitae (%d.%02d%% ABV — Gunpowder Proof BLUE FLAME!) at %s." % [
				peak_dc / 10, absi(peak_dc % 10), spirit_gal, final_proof_bp / 100, final_proof_bp % 100, String(dist["distillery_name"])
			], 0.78, false)
	else:
		_push_distillery_notice(player_slot, "event.ThreatEscalated", c_sid,
			"WATERED SPIRIT DETECTED (%d.%02d%% ABV < 57.50%% Gunpowder Proof) at %s — black powder failed to ignite!" % [
				final_proof_bp / 100, final_proof_bp % 100, String(dist["distillery_name"])
			], 0.80, false)

	_log_command(player_slot, &"distill_run_copper_still", spirit_id,
		"Distilled %s (%d.%d°C, proof=%d bp, gp=%s, lic=%s)" % [
			status, peak_dc / 10, absi(peak_dc % 10), final_proof_bp, str(gp_passed), str(licensed_still)
		])

	return {
		"ok": true,
		"spirit_batch_id": spirit_id,
		"status": status,
		"licensed_still": licensed_still,
		"peak_still_dc": peak_dc,
		"condensate_cells": int(probe["condensate_cells"]),
		"fire_cells": 0,
		"spirit_gallons": spirit_gal,
		"spirit_proof_bp": final_proof_bp,
		"peat_phenol_ppm": int(mrec["peat_phenol_ppm"]),
		"gunpowder_proof_passed": gp_passed,
		"flame_color": String(gp_test["flame_color"]),
		"matter_probe": probe,
		"spirit_batch": srec.duplicate(true),
	}


# ===================================================================== 4. Charred Sherry-Oak *Usquebaugh* Aging (`ViticultureSim` + 2%/yr Angel's Share -> 2.6x Collector Value!)

## Computes exact integer remaining volume in basis points after `years` of `2%/yr` Angel's Share evaporation!
@warning_ignore("integer_division")
static func compute_angels_share_remaining_bp(years: int) -> int:
	var rem_bp := BPS_MAX
	for _y in range(clampi(years, 0, 25)):
		rem_bp = (rem_bp * (BPS_MAX - ANGELS_SHARE_RATE_BP_PER_YR)) / BPS_MAX
	return rem_bp


## Matures peated Heart Aqua Vitae in live `ViticultureSim` Charred-Oak Sherry Barriques (or plain oak)
## for `0..10` years, deducting exact `2%/yr` Angel's Share evaporation, lifting 10-Yr Sherry-Oak
## flavor to `>= 9600 bp` and `2.6x` collector valuation, and minting promoted `$i64` `ItemLedger`
## **10-Year Peated *Usquebaugh* Cask**!
@warning_ignore("integer_division")
func age_oak_cask(
	player_slot: int,
	spirit_batch_id: int,
	aging_years: int,
	use_sherry_barrique: bool,
	p_viticulture: ViticultureSim = null,
	p_ledger: ItemLedger = null,
	viticulture_barrique_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not spirit_batches.has(spirit_batch_id):
		return {"ok": false, "error": "unknown_spirit_batch"}
	if aging_years < 0 or aging_years > 10:
		return {"ok": false, "error": "invalid_aging_years"}

	var srec: Dictionary = spirit_batches[spirit_batch_id]
	if int(srec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "ownership_mismatch"}
	if bool(srec["foreshots_tainted"]) or String(srec["status"]) == "foreshots_blindness_taint":
		return {"ok": false, "error": "foreshots_blindness_taint_rejected"}
	if String(srec["status"]) == "still_vapor_flash_fire" or bool(srec["still_smashed"]):
		return {"ok": false, "error": "spirit_batch_ruined_or_seized"}
	if int(srec["gallons_remaining"]) <= 0:
		return {"ok": false, "error": "spirit_batch_exhausted"}

	var dist_id := int(srec["distillery_id"])
	var dist: Dictionary = distilleries[dist_id]
	var st: Dictionary = slots[player_slot]
	var eff_vit := p_viticulture if p_viticulture != null else viticulture_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(dist["chronicle_settlement_id"])

	var cask_fee_cp := (SHERRY_BARRIQUE_LEASE_CP if use_sherry_barrique else PLAIN_OAK_CASK_CP) + aging_years * DUNNAGE_UPKEEP_CP_PER_YEAR
	if int(st["coin_cp"]) < cask_fee_cp:
		return {"ok": false, "error": "insufficient_coin_for_cask_aging", "required_cp": cask_fee_cp}

	# Real live `ViticultureSim` Seasoned Charred-Oak Sherry Barrique coupling!
	var vit_bridged := false
	var chosen_bq_id := 0
	var vit_oak_bonus_bp := 1200 if use_sherry_barrique else 400
	var vit_clos_origin := "Jerez & Highland Cooperage"
	if use_sherry_barrique and eff_vit != null:
		if viticulture_barrique_id != 0 and eff_vit.barrique_batches.has(viticulture_barrique_id):
			var bq: Dictionary = eff_vit.barrique_batches[viticulture_barrique_id]
			if String(bq.get("status", "")) == "ready_medium_toast":
				chosen_bq_id = viticulture_barrique_id
				vit_oak_bonus_bp = maxi(1200, int(bq.get("oak_complexity_bp", 1200)))
				vit_bridged = true
		if not vit_bridged:
			for bid: int in _sorted_int_keys(eff_vit.barrique_batches):
				var bq: Dictionary = eff_vit.barrique_batches[bid]
				if String(bq.get("status", "")) == "ready_medium_toast":
					chosen_bq_id = bid
					vit_oak_bonus_bp = maxi(1200, int(bq.get("oak_complexity_bp", 1200)))
					var app_id := int(bq.get("appellation_id", 0))
					if eff_vit.appellations.has(app_id):
						vit_clos_origin = String((eff_vit.appellations[app_id] as Dictionary).get("clos_name", vit_clos_origin))
					vit_bridged = true
					break

	# Deduct exact barrique & dunnage upkeep (`0 cp` drift!)
	st["coin_cp"] = int(st["coin_cp"]) - cask_fee_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cask_fee_cp
	vendor_sink_cp += cask_fee_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -cask_fee_cp)

	# Reserve spirit into cask (keeping at least 4 gallons if enough exists for antiseptic/excise sampling, or taking up to 20 gal)
	var casked_gal := mini(int(srec["gallons_remaining"]), maxi(8, int(srec["gallons_remaining"]) - 4))
	srec["gallons_remaining"] = int(srec["gallons_remaining"]) - casked_gal

	# Exact 2%/yr Angel's Share Evaporation!
	var rem_vol_bp := compute_angels_share_remaining_bp(aging_years)
	var angels_share_lost_bp := BPS_MAX - rem_vol_bp
	var initial_centigal := casked_gal * 100
	var remaining_centigal := (initial_centigal * rem_vol_bp) / BPS_MAX
	var evaporated_centigal := initial_centigal - remaining_centigal

	# Flavor & Collector Value Curve (10-Yr Peated Sherry-Oak -> >= 9600 bp flavor & exact 2.6x collector value!)
	var phenol_ppm := int(srec["peat_phenol_ppm"])
	var base_flavor_bp := 6850 + clampi(phenol_ppm * 18, 180, 900)
	var sherry_age_gain_bp := aging_years * (105 if use_sherry_barrique else 65)
	var flavor_bp := clampi(base_flavor_bp + vit_oak_bonus_bp + sherry_age_gain_bp, 6800, 9950)
	if use_sherry_barrique and aging_years >= 10 and bool(srec["gunpowder_proof_passed"]):
		flavor_bp = maxi(flavor_bp, 9680)  # Guaranteed >= 9600 bp collector grade!

	var value_mult_bp := SHERRY_YEAR_VALUE_CURVE_BP[aging_years] if use_sherry_barrique else PLAIN_OAK_VALUE_CURVE_BP[aging_years]
	var young_value_cp := (BASE_USQUEBAUGH_CASK_VALUE_CP * clampi(int(dist["spirit_index_bp"]), 9000, 14800)) / BPS_MAX
	var collector_value_cp := (young_value_cp * value_mult_bp) / BPS_MAX

	current_tick += 360
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var cask_lot_id := _alloc_cask_id(player_slot, spirit_batch_id)

	var is_10yr_sherry := use_sherry_barrique and aging_years >= 10 and flavor_bp >= SHERRY_10YR_FLAVOR_FLOOR_BP
	var disp_name := "10-Year Peated Usquebaugh Cask — %s (Sherry-Oak, %d bp)" % [String(dist["settlement_name"]), flavor_bp] if is_10yr_sherry \
		else "%d-Year Highland Usquebaugh Cask — %s" % [aging_years, String(dist["settlement_name"])]

	var ledger_item_id := _mint_promoted_distillery_item(
		eff_ledger,
		player_slot,
		"ten_year_peated_usquebaugh_cask" if is_10yr_sherry else "aged_usquebaugh_cask",
		disp_name,
		{
			"cask_lot_hex": RealmRng.to_hex64(cask_lot_id),
			"distillery_name": String(dist["distillery_name"]),
			"aging_years": aging_years,
			"use_sherry_barrique": use_sherry_barrique,
			"viticulture_bridged": vit_bridged,
			"viticulture_barrique_hex": RealmRng.to_hex64(chosen_bq_id) if chosen_bq_id != 0 else "",
			"sherry_origin": vit_clos_origin,
			"peat_phenol_ppm": phenol_ppm,
			"flavor_bp": flavor_bp,
			"collector_mult_bp": value_mult_bp,
			"angels_share_lost_bp": angels_share_lost_bp,
			"remaining_centigal": remaining_centigal,
			"young_value_cp": young_value_cp,
			"collector_value_cp": collector_value_cp,
			"quality": mini(255, 200 + aging_years * 5 + (5 if use_sherry_barrique else 0)),
			"tags": ["distillery", "usquebaugh", "sherry_oak" if use_sherry_barrique else "plain_oak", "peated", "collector_cask"],
			"uses": ["noble_banquet", "estate_auction", "highland_tribute"],
			"doc": "%s matured %d years (%d.%02d%% Angel's Share evaporated, %d bp peat/sherry flavor, %d.%02dx collector value)." % [
				disp_name, aging_years, angels_share_lost_bp / 100, angels_share_lost_bp % 100,
				flavor_bp, value_mult_bp / 10000, (value_mult_bp % 10000) / 100
			],
			"value": float(collector_value_cp),
		},
		"ten_year_peated_usquebaugh_cask" if is_10yr_sherry else "aged_usquebaugh_cask",
		String(dist["settlement_name"]),
		48.0,
		52.0
	)
	if ledger_item_id > 0:
		(st["usquebaugh_ledger_item_ids"] as Array).append(ledger_item_id)
	st["distiller_prestige"] = int(st["distiller_prestige"]) + (45 if is_10yr_sherry else aging_years * 3)

	var crec := {
		"cask_lot_id": cask_lot_id,
		"spirit_batch_id": spirit_batch_id,
		"distillery_id": dist_id,
		"distillery_name": String(dist["distillery_name"]),
		"owner_slot": player_slot,
		"aging_years": aging_years,
		"use_sherry_barrique": use_sherry_barrique,
		"viticulture_bridged": vit_bridged,
		"viticulture_barrique_id": chosen_bq_id,
		"sherry_origin": vit_clos_origin,
		"casked_gallons": casked_gal,
		"initial_centigal": initial_centigal,
		"remaining_centigal": remaining_centigal,
		"evaporated_centigal": evaporated_centigal,
		"angels_share_rate_bp_per_yr": ANGELS_SHARE_RATE_BP_PER_YR,
		"angels_share_lost_bp": angels_share_lost_bp,
		"peat_phenol_ppm": phenol_ppm,
		"flavor_bp": flavor_bp,
		"young_value_cp": young_value_cp,
		"collector_mult_bp": value_mult_bp,
		"collector_value_cp": collector_value_cp,
		"cask_fee_cp": cask_fee_cp,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"display_name": disp_name,
		"status": "ten_year_sherry_collector" if is_10yr_sherry else "aged_dunnage_cask",
		"aged_tick": current_tick,
	}
	cask_lots[cask_lot_id] = crec
	(st["cask_lot_ids"] as Array).append(cask_lot_id)

	_push_distillery_notice(player_slot, "event.Crafted", c_sid,
		"Dunnage Vault matured %s: flavor %d bp, %d.%02d%% Angel's Share, collector value %d cp (%d.%02dx)!" % [
			disp_name, flavor_bp, angels_share_lost_bp / 100, angels_share_lost_bp % 100,
			collector_value_cp, value_mult_bp / 10000, (value_mult_bp % 10000) / 100
		], 0.84, false)
	_log_command(player_slot, &"distill_age_oak_cask", cask_lot_id,
		"Aged %dy %s: flavor=%d bp, mult=%d bp, angels_share=%d bp, val=%d cp" % [
			aging_years, "sherry_oak" if use_sherry_barrique else "plain_oak",
			flavor_bp, value_mult_bp, angels_share_lost_bp, collector_value_cp
		])

	return {
		"ok": true,
		"cask_lot_id": cask_lot_id,
		"status": String(crec["status"]),
		"aging_years": aging_years,
		"use_sherry_barrique": use_sherry_barrique,
		"viticulture_bridged": vit_bridged,
		"viticulture_barrique_id": chosen_bq_id,
		"angels_share_rate_bp_per_yr": ANGELS_SHARE_RATE_BP_PER_YR,
		"angels_share_lost_bp": angels_share_lost_bp,
		"remaining_centigal": remaining_centigal,
		"flavor_bp": flavor_bp,
		"young_value_cp": young_value_cp,
		"collector_mult_bp": value_mult_bp,
		"collector_value_cp": collector_value_cp,
		"cask_fee_cp": cask_fee_cp,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"display_name": disp_name,
		"cask_lot": crec.duplicate(true),
	}


# ===================================================================== 5. Rectified 70% Botanical *Aqua Vitae* Surgical Antiseptic (`HerbalismSim` + `PlagueMedicineSim` -> -45% Wound Sepsis!)

@warning_ignore("integer_division")
func supply_antiseptic(
	player_slot: int,
	spirit_batch_id: int,
	town_id: int,
	botanical_id: String,
	p_plague: PlagueMedicineSim = null,
	p_herbal: HerbalismSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not spirit_batches.has(spirit_batch_id):
		return {"ok": false, "error": "unknown_spirit_batch"}
	var bid := botanical_id.strip_edges().to_lower()
	if not BOTANICAL_SPECS.has(bid):
		return {"ok": false, "error": "unknown_botanical_id:%s" % botanical_id}

	var srec: Dictionary = spirit_batches[spirit_batch_id]
	if int(srec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "ownership_mismatch"}
	if bool(srec["foreshots_tainted"]) or String(srec["status"]) == "foreshots_blindness_taint":
		return {"ok": false, "error": "foreshots_blindness_taint_rejected"}
	if String(srec["status"]) == "still_vapor_flash_fire" or bool(srec["still_smashed"]):
		return {"ok": false, "error": "spirit_batch_ruined_or_seized"}
	if not bool(srec["gunpowder_proof_passed"]):
		return {"ok": false, "error": "spirit_below_rectification_proof"}
	if int(srec["gallons_remaining"]) < 2:
		return {"ok": false, "error": "insufficient_spirit_gallons"}

	var dist_id := int(srec["distillery_id"])
	var dist: Dictionary = distilleries[dist_id]
	var st: Dictionary = slots[player_slot]
	var eff_plague := p_plague if p_plague != null else plague_sim
	var eff_herbal := p_herbal if p_herbal != null else herbal_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(dist["chronicle_settlement_id"])

	# Auto-import freshly foraged botanicals from live `HerbalismSim`!
	var bstock: Dictionary = st["botanical_stock"]
	var bpot: Dictionary = st["botanical_potency_bp"]
	var herbal_bridged := false
	if eff_herbal != null and eff_herbal.is_slot_active(player_slot):
		var imp := import_botanicals_from_herbalism(player_slot, eff_herbal)
		if bool(imp.get("ok", false)) and int(imp.get("imported_total", 0)) > 0:
			herbal_bridged = true
	if int(bstock.get(bid, 0)) > 0:
		bstock[bid] = int(bstock[bid]) - 1
		herbal_bridged = true

	var rect_cost_cp := ANTISEPTIC_RECTIFY_FEE_CP
	if int(st["coin_cp"]) < rect_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_rectification", "required_cp": rect_cost_cp}

	# Deduct rectification & apothecary flagon fee (`0 cp` drift!)
	st["coin_cp"] = int(st["coin_cp"]) - rect_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + rect_cost_cp
	vendor_sink_cp += rect_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -rect_cost_cp)

	var gallons_used := 2
	srec["gallons_remaining"] = int(srec["gallons_remaining"]) - gallons_used

	# Live `PlagueMedicineSim` Surgical Wound Sepsis Reduction (-45% exact!) & Ward Asepsis Coupling!
	var plague_bridged := false
	var target_town_id := town_id
	var town_label := String(dist["settlement_name"])
	var sepsis_before_bp := 6000
	var sepsis_after_bp := (sepsis_before_bp * (BPS_MAX - SURGICAL_SEPSIS_REDUCTION_BP)) / BPS_MAX
	var contam_before_bp := 0
	var contam_after_bp := 0
	var cfr_before_bp := 0
	var cfr_after_bp := 0
	var r0_before_bp := 0
	var r0_after_bp := 0

	if eff_plague != null and not eff_plague.towns.is_empty():
		if target_town_id == 0 or not eff_plague.towns.has(target_town_id):
			var tids := eff_plague.list_town_ids()
			if not tids.is_empty():
				target_town_id = tids[0]
		if eff_plague.towns.has(target_town_id):
			var t: Dictionary = eff_plague.towns[target_town_id]
			town_label = String(t.get("name", town_label))
			var rates_before := eff_plague.compute_town_epidemic_rates(target_town_id)
			cfr_before_bp = int(rates_before.get("eff_cfr_bp", 0))
			r0_before_bp = int(rates_before.get("r0_bp", 0))
			contam_before_bp = int(t.get("ward_contamination_bp", 4200))
			sepsis_before_bp = maxi(4000, contam_before_bp)
			sepsis_after_bp = (sepsis_before_bp * (BPS_MAX - SURGICAL_SEPSIS_REDUCTION_BP)) / BPS_MAX
			# Slash ward sepsis contamination by exact -45%, lift sanitation & activate surgical ward asepsis!
			t["ward_contamination_bp"] = (contam_before_bp * (BPS_MAX - SURGICAL_SEPSIS_REDUCTION_BP)) / BPS_MAX
			t["sanitation_bp"] = mini(BPS_MAX, int(t.get("sanitation_bp", 0)) + 800)
			t["fumigated_days_left"] = maxi(int(t.get("fumigated_days_left", 0)), 7)
			t["antiseptic_aquavitae_doses"] = int(t.get("antiseptic_aquavitae_doses", 0)) + 24
			t["wound_sepsis_reduction_bp"] = SURGICAL_SEPSIS_REDUCTION_BP
			contam_after_bp = int(t["ward_contamination_bp"])
			var rates_after := eff_plague.compute_town_epidemic_rates(target_town_id)
			cfr_after_bp = int(rates_after.get("eff_cfr_bp", 0))
			r0_after_bp = int(rates_after.get("r0_bp", 0))
			plague_bridged = true

	# Infirmary payout with statutory excise (0 cp drift!)
	var gross_cp := ANTISEPTIC_INFIRMARY_PAYOUT_CP
	var excise_cp := gallons_used * EXCISE_PER_GALLON_CP
	var net_cp := gross_cp - excise_cp
	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["excise_paid_cp"] = int(st["excise_paid_cp"]) + excise_cp
	crown_excise_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, net_cp)

	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var anti_id := _alloc_antiseptic_id(player_slot, spirit_batch_id)
	var bspec: Dictionary = BOTANICAL_SPECS[bid]
	var bot_pot_bp := maxi(int(bpot.get(bid, 8600)), int(bspec["antiseptic_potency_bp"]))

	# Mint promoted `$i64` `ItemLedger` **Rectified Medicinal *Aqua Vitae* Flagon**!
	var disp_name := "Rectified Medicinal Aqua Vitae Flagon — %s (70%% %s)" % [town_label, String(bspec["label"])]
	var ledger_item_id := _mint_promoted_distillery_item(
		eff_ledger,
		player_slot,
		"rectified_medicinal_aquavitae_flagon",
		disp_name,
		{
			"antiseptic_id_hex": RealmRng.to_hex64(anti_id),
			"proof_bp": RECTIFIED_ANTISEPTIC_PROOF_BP,
			"botanical_id": bid,
			"botanical_label": String(bspec["label"]),
			"botanical_potency_bp": bot_pot_bp,
			"herbal_bridged": herbal_bridged,
			"plague_bridged": plague_bridged,
			"wound_sepsis_reduction_bp": SURGICAL_SEPSIS_REDUCTION_BP,
			"sepsis_before_bp": sepsis_before_bp,
			"sepsis_after_bp": sepsis_after_bp,
			"quality": 244,
			"tags": ["distillery", "aqua_vitae", "surgical_antiseptic", "botanical", bid],
			"uses": ["surgical_antiseptic", "lazaretto_ward", "apothecary_elixir"],
			"doc": "Double-rectified 70%% medicinal Aqua Vitae infused with %s cutting surgical wound sepsis by -45%% in %s." % [
				String(bspec["label"]), town_label
			],
			"value": float(gross_cp),
		},
		"rectified_medicinal_aquavitae_flagon",
		town_label,
		1.4,
		1.2
	)
	if ledger_item_id > 0:
		(st["antiseptic_ledger_item_ids"] as Array).append(ledger_item_id)
	st["antiseptic_deliveries_count"] = int(st["antiseptic_deliveries_count"]) + 1
	st["distiller_prestige"] = int(st["distiller_prestige"]) + 28

	var arec := {
		"antiseptic_id": anti_id,
		"spirit_batch_id": spirit_batch_id,
		"distillery_id": dist_id,
		"owner_slot": player_slot,
		"town_id": target_town_id,
		"town_label": town_label,
		"botanical_id": bid,
		"botanical_label": String(bspec["label"]),
		"botanical_potency_bp": bot_pot_bp,
		"rectified_proof_bp": RECTIFIED_ANTISEPTIC_PROOF_BP,
		"wound_sepsis_reduction_bp": SURGICAL_SEPSIS_REDUCTION_BP,
		"sepsis_before_bp": sepsis_before_bp,
		"sepsis_after_bp": sepsis_after_bp,
		"contam_before_bp": contam_before_bp,
		"contam_after_bp": contam_after_bp,
		"cfr_before_bp": cfr_before_bp,
		"cfr_after_bp": cfr_after_bp,
		"r0_before_bp": r0_before_bp,
		"r0_after_bp": r0_after_bp,
		"plague_bridged": plague_bridged,
		"herbal_bridged": herbal_bridged,
		"gross_payout_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_payout_cp": net_cp,
		"rect_cost_cp": rect_cost_cp,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"display_name": disp_name,
		"supplied_tick": current_tick,
	}
	antiseptic_deliveries[anti_id] = arec
	(st["antiseptic_ids"] as Array).append(anti_id)

	_push_distillery_notice(player_slot, "event.Rebuilt", c_sid,
		"SURGICAL AQUA VITAE SUPPLIED TO %s: 70%% %s antiseptic slashed wound sepsis -45%% (%d -> %d bp, CFR %d -> %d bp)!" % [
			town_label, String(bspec["label"]), sepsis_before_bp, sepsis_after_bp, cfr_before_bp, cfr_after_bp
		], 0.85, false)
	_log_command(player_slot, &"distill_supply_antiseptic", anti_id,
		"Supplied 70%% %s antiseptic to %s (-45%% sepsis, plague=%s herbal=%s)" % [
			bid, town_label, str(plague_bridged), str(herbal_bridged)
		])

	return {
		"ok": true,
		"antiseptic_id": anti_id,
		"town_id": target_town_id,
		"town_label": town_label,
		"botanical_id": bid,
		"rectified_proof_bp": RECTIFIED_ANTISEPTIC_PROOF_BP,
		"wound_sepsis_reduction_bp": SURGICAL_SEPSIS_REDUCTION_BP,
		"sepsis_before_bp": sepsis_before_bp,
		"sepsis_after_bp": sepsis_after_bp,
		"contam_before_bp": contam_before_bp,
		"contam_after_bp": contam_after_bp,
		"cfr_before_bp": cfr_before_bp,
		"cfr_after_bp": cfr_after_bp,
		"r0_before_bp": r0_before_bp,
		"r0_after_bp": r0_after_bp,
		"plague_bridged": plague_bridged,
		"herbal_bridged": herbal_bridged,
		"gross_payout_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_payout_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"display_name": disp_name,
		"delivery": arec.duplicate(true),
	}


# ===================================================================== 6. Crown Excise Gaugers, Gunpowder-Proof Audit & Illicit Bothy Still Raid (`TrialSim` + `NoticeFeed`)

## Runs a Crown Excise Gauger inspection, Gunpowder-Proof assay, or Highland Bothy Raid!
##   - Licensed Distiller passing Gunpowder Proof (`>= 5750 bp`, `licensed_still == true`, clean of foreshots):
##       * Pays statutory per-gallon Crown Excise (`EXCISE_PER_GALLON_CP * gallons`, `0 cp` drift!)
##       * Mints promoted `$i64` `ItemLedger` **Royal Master-Distiller Charter**!
##   - Illicit Concealed Peat-Bog Bothy Still (`licensed_still == false`) OR Watered Spirit below
##     Gunpowder Proof (`watered_spirit_proof_failed`, `< 5750 bp`) OR Foreshots-Tainted Spirit:
##       * Triggers **`illicit_still_excise_seizure`** via live `TrialSim` prosecution (`360 cp` Crown
##         fine + copper still smashed & seized + spirit confiscated + `NoticeFeed` Excise Gauger Proclamation)!
@warning_ignore("integer_division")
func excise_gauger_raid(
	player_slot: int,
	spirit_batch_id: int,
	audit_mode: String,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not spirit_batches.has(spirit_batch_id):
		return {"ok": false, "error": "unknown_spirit_batch"}
	var amode := audit_mode.strip_edges().to_lower()
	if not (amode in VALID_AUDIT_MODES):
		return {"ok": false, "error": "unknown_audit_mode:%s" % audit_mode}

	var srec: Dictionary = spirit_batches[spirit_batch_id]
	if int(srec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "ownership_mismatch"}
	if String(srec["status"]) == "still_vapor_flash_fire":
		return {"ok": false, "error": "spirit_batch_destroyed_by_fire"}

	var dist_id := int(srec["distillery_id"])
	var dist: Dictionary = distilleries[dist_id]
	var st: Dictionary = slots[player_slot]
	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(dist["chronicle_settlement_id"])

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var audit_id := _alloc_audit_id(player_slot, spirit_batch_id)

	var is_licensed := bool(srec["licensed_still"])
	var proof_bp := int(srec["spirit_proof_bp"])
	var is_foreshots := bool(srec["foreshots_tainted"])
	var gp := evaluate_gunpowder_proof_test(proof_bp, is_foreshots)
	var gp_passed := bool(gp["passed"])
	var gallons := maxi(1, int(srec["spirit_gallons"]))

	# ---- LAWFUL ROYAL EXCISE PATH: Licensed Still + Clean Gunpowder Proof Blue Flame! ----
	if is_licensed and gp_passed and (not is_foreshots):
		var statutory_excise_cp := gallons * EXCISE_PER_GALLON_CP
		if int(st["coin_cp"]) < statutory_excise_cp:
			return {"ok": false, "error": "insufficient_coin_for_crown_excise", "required_cp": statutory_excise_cp}

		st["coin_cp"] = int(st["coin_cp"]) - statutory_excise_cp
		st["excise_paid_cp"] = int(st["excise_paid_cp"]) + statutory_excise_cp
		crown_excise_treasury_cp += statutory_excise_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -statutory_excise_cp)

		srec["excise_cleared"] = true
		srec["status"] = "excise_stamped_royal_spirit"
		st["royal_charter_licensed"] = true
		st["distiller_prestige"] = int(st["distiller_prestige"]) + 40

		# Mint promoted `$i64` `ItemLedger` **Royal Master-Distiller Charter** (if not yet minted for slot)!
		var charter_item_id := int(st["charter_ledger_item_id"])
		var disp_charter := "Royal Master-Distiller Charter — %s (%s)" % [String(dist["distillery_name"]), String(dist["excise_district"])]
		if charter_item_id == 0:
			charter_item_id = _mint_promoted_distillery_item(
				eff_ledger,
				player_slot,
				"royal_master_distiller_charter",
				disp_charter,
				{
					"audit_id_hex": RealmRng.to_hex64(audit_id),
					"distillery_name": String(dist["distillery_name"]),
					"excise_district": String(dist["excise_district"]),
					"excise_paid_cp": statutory_excise_cp,
					"verified_proof_bp": proof_bp,
					"gunpowder_flame": "crisp_blue_flame",
					"quality": 248,
					"tags": ["distillery", "royal_charter", "crown_excise", "master_distiller"],
					"uses": ["bonded_dunnage", "crown_trade", "excise_immunity"],
					"doc": "Wax-sealed Royal Master-Distiller Charter issued by %s verifying Gunpowder Proof (%d.%02d%% ABV) & statutory excise compliance." % [
						String(dist["excise_district"]), proof_bp / 100, proof_bp % 100
					],
					"value": 450.0,
				},
				"royal_master_distiller_charter",
				String(dist["settlement_name"]),
				0.4,
				0.3
			)
			st["charter_ledger_item_id"] = charter_item_id

		var drec := {
			"audit_id": audit_id,
			"tick": current_tick,
			"year": current_year,
			"player_slot": player_slot,
			"spirit_batch_id": spirit_batch_id,
			"distillery_name": String(dist["distillery_name"]),
			"excise_district": String(dist["excise_district"]),
			"audit_mode": amode,
			"licensed_still": true,
			"spirit_proof_bp": proof_bp,
			"gunpowder_proof_passed": true,
			"flame_color": "crisp_blue_flame",
			"verdict": "royal_excise_cleared",
			"statutory_excise_cp": statutory_excise_cp,
			"fine_cp": 0,
			"still_smashed": false,
			"charter_ledger_item_id": charter_item_id,
		}
		excise_docket.append(drec)
		(st["excise_audit_ids"] as Array).append(audit_id)

		_push_distillery_notice(player_slot, "event.LicenceIssued", c_sid,
			"CROWN EXCISE STAMP & ROYAL CHARTER (%s): Gunpowder Proof burned CRISP BLUE FLAME (%d.%02d%% ABV); paid %d cp statutory duty (%d gal)!" % [
				String(dist["distillery_name"]), proof_bp / 100, proof_bp % 100, statutory_excise_cp, gallons
			], 0.84, false)
		_push_distillery_notice(player_slot, "event.TechniqueLearned", c_sid,
			"ROYAL MASTER-DISTILLER CHARTER SEALED at %s (%d cp statutory excise, 0 cp drift)!" % [
				String(dist["distillery_name"]), statutory_excise_cp
			], 0.84, true)
		_log_command(player_slot, &"distill_excise_gauger_raid", audit_id,
			"CLEARED royal_excise_cleared (proof=%d bp, excise=%d cp, charter=0x%s)" % [
				proof_bp, statutory_excise_cp, RealmRng.to_hex64(charter_item_id).substr(0, 10)
			])

		return {
			"ok": true,
			"audit_id": audit_id,
			"verdict": "royal_excise_cleared",
			"gunpowder_proof_passed": true,
			"flame_color": "crisp_blue_flame",
			"spirit_proof_bp": proof_bp,
			"statutory_excise_cp": statutory_excise_cp,
			"charter_ledger_item_id": charter_item_id,
			"charter_promoted": charter_item_id > 0,
			"charter_display_name": disp_charter,
			"docket_entry": drec.duplicate(true),
		}

	# ---- PROSECUTION PATH: Illicit Highland Bothy Still OR Watered Spirit Proof Fraud OR Toxic Foreshots! ----
	var infraction_reason := "watered_spirit_proof_failed"
	if not is_licensed:
		infraction_reason = "illicit_bothy_unlicensed_still"
	elif is_foreshots:
		infraction_reason = "foreshots_blindness_taint"

	var fine_cp := EXCISE_FRAUD_FINE_CP
	var paid_now := mini(int(st["coin_cp"]), fine_cp)
	var unpaid := fine_cp - paid_now
	if paid_now > 0:
		st["coin_cp"] = int(st["coin_cp"]) - paid_now
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + paid_now
		crown_excise_treasury_cp += paid_now
		_sync_ledger_coin_delta(eff_ledger, player_slot, -paid_now)
	if unpaid > 0:
		st["fines_owed_cp"] = int(st["fines_owed_cp"]) + unpaid

	var seized_gal := int(srec["gallons_remaining"])
	srec["gallons_remaining"] = 0
	srec["still_smashed"] = true
	srec["status"] = "illicit_still_excise_seizure"
	st["excise_seizures"] = int(st["excise_seizures"]) + 1
	st["stills_smashed"] = int(st["stills_smashed"]) + 1
	if not gp_passed:
		st["gunpowder_proof_failures"] = int(st["gunpowder_proof_failures"]) + 1
	st["distiller_prestige"] = maxi(-500, int(st["distiller_prestige"]) - 55)
	dist["excise_raids_count"] = int(dist["excise_raids_count"]) + 1

	# Live `TrialSim` Crown Excise Prosecution strictly keyed to `player_slot`!
	var trial_crime_id := 0
	var trial_verdict := ""
	var trial_fine_recorded := 0
	if eff_trial != null:
		eff_trial.ensure_slot(player_slot, maxi(int(st["coin_cp"]) + paid_now, fine_cp), 0)
		var cr := eff_trial.record_crime(player_slot, {
			"deed_kind": "Fraud",
			"subtype": "illicit_still_excise_seizure",
			"faction_id": "crown_watch",
			"hops": 0,
			"confidence": 255,
			"bounty_delta": fine_cp,
			"fine_cp": fine_cp,
			"witness_ids": [c_sid * 10 + 1, c_sid * 10 + 2],
			"tick": current_tick,
			"traced": true,
		})
		if bool(cr.get("ok", false)):
			trial_crime_id = int((cr.get("crime", {}) as Dictionary).get("crime_id", 0))
			var bt := eff_trial.begin_trial(
				player_slot,
				"crown_watch",
				{"judge_id": 8901, "name": "Lord Commissioner of Highland Excise", "culture_id": "imperial", "honest": 85, "cruel": 15, "greedy": 10, "lawful": 95},
				[{"witness_id": c_sid * 10 + 1, "name": "Crown Excise Gauger", "hops": 0, "confidence": 255, "distortion": 0, "credibility": 1.4}],
				[{"item_id": "excise_proof_%d" % audit_id, "label": "Smashed Copper Still Worm & %s Dish (%d bp)" % [infraction_reason, proof_bp], "weight": 26.0}],
				"arrested",
				current_tick
			)
			if bool(bt.get("ok", false)):
				eff_trial.submit_defense(player_slot, "plead_guilty", {})
				var rv := eff_trial.resolve_trial(player_slot)
				if bool(rv.get("ok", false)):
					var dk: Dictionary = rv.get("docket", {})
					trial_verdict = String(dk.get("verdict", "fined"))
					trial_fine_recorded = int(dk.get("fine_due_cp", fine_cp))

	var pmsg := "EXCISE GAUGER PROCLAMATION — ILLICIT STILL SEIZURE (%s): %s (%d.%02d%% ABV)! Copper still SMASHED & SEIZED, %d gal confiscated, %d cp Crown Excise fine levied!" % [
		String(dist["distillery_name"]), infraction_reason, proof_bp / 100, proof_bp % 100, seized_gal, fine_cp
	]
	_push_distillery_notice(player_slot, "deed.Accuse", c_sid, pmsg, 0.98, true)
	_push_distillery_notice(player_slot, "event.Seizure", c_sid, pmsg, 0.96, false)
	_push_distillery_notice(player_slot, "event.BountyPosted", c_sid, pmsg, 0.94, false)
	_record_hazard(player_slot, dist_id, "illicit_still_excise_seizure", fine_cp, pmsg)

	var s_drec := {
		"audit_id": audit_id,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"spirit_batch_id": spirit_batch_id,
		"distillery_name": String(dist["distillery_name"]),
		"excise_district": String(dist["excise_district"]),
		"audit_mode": amode,
		"licensed_still": is_licensed,
		"spirit_proof_bp": proof_bp,
		"gunpowder_proof_passed": gp_passed,
		"flame_color": String(gp["flame_color"]),
		"infraction_reason": infraction_reason,
		"verdict": "illicit_still_excise_seizure",
		"still_smashed": true,
		"gallons_confiscated": seized_gal,
		"fine_cp": fine_cp,
		"paid_cp": paid_now,
		"trial_crime_id": trial_crime_id,
		"trial_verdict": trial_verdict,
		"trial_fine_recorded_cp": trial_fine_recorded,
	}
	excise_docket.append(s_drec)
	(st["excise_audit_ids"] as Array).append(audit_id)
	_log_command(player_slot, &"distill_excise_gauger_raid", audit_id,
		"SEIZED illicit_still_excise_seizure (%s, fine=%d cp, crime=%d)" % [infraction_reason, fine_cp, trial_crime_id])

	return {
		"ok": false,
		"error": "illicit_still_excise_seizure",
		"verdict": "illicit_still_excise_seizure",
		"infraction_reason": infraction_reason,
		"watered_spirit_proof_failed": infraction_reason == "watered_spirit_proof_failed",
		"audit_id": audit_id,
		"still_smashed": true,
		"gallons_confiscated": seized_gal,
		"fine_cp": fine_cp,
		"paid_cp": paid_now,
		"trial_crime_id": trial_crime_id,
		"trial_verdict": trial_verdict,
		"trial_fine_recorded_cp": trial_fine_recorded,
		"spirit_proof_bp": proof_bp,
		"gunpowder_proof_passed": gp_passed,
		"flame_color": String(gp["flame_color"]),
		"docket_entry": s_drec.duplicate(true),
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_distillery_item(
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
		"origin_biome": "pine_upland",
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


func _push_distillery_notice(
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


func _record_hazard(player_slot: int, dist_id: int, kind: String, metric: int, summary: String) -> void:
	hazard_log.append({
		"seq": hazard_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"distillery_id": dist_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, entity_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"entity_id": entity_id,
		"summary": summary,
	})


# ===================================================================== 7. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `save_state`/`load_state`, ZERO `var_to_bytes`, ZERO `store_var`!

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
		"next_distillery_seq": next_distillery_seq,
		"next_malt_seq": next_malt_seq,
		"next_spirit_seq": next_spirit_seq,
		"next_cask_seq": next_cask_seq,
		"next_antiseptic_seq": next_antiseptic_seq,
		"next_audit_seq": next_audit_seq,
		"next_event_seq": next_event_seq,
		"crown_excise_treasury_cp": crown_excise_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"distillery_order": distillery_order.duplicate(),
		"distilleries": _export_hex_table(distilleries),
		"malt_batches": _export_hex_table(malt_batches),
		"spirit_batches": _export_hex_table(spirit_batches),
		"cask_lots": _export_hex_table(cask_lots),
		"antiseptic_deliveries": _export_hex_table(antiseptic_deliveries),
		"slots": sl_out,
		"excise_docket": excise_docket.duplicate(true),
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

	var r_ds := _import_hex_table(snap.get("distilleries", {}), "distillery_id", "distilleries")
	if not bool(r_ds["ok"]):
		return r_ds
	var r_mb := _import_hex_table(snap.get("malt_batches", {}), "malt_batch_id", "malt_batches")
	if not bool(r_mb["ok"]):
		return r_mb
	var r_sb := _import_hex_table(snap.get("spirit_batches", {}), "spirit_batch_id", "spirit_batches")
	if not bool(r_sb["ok"]):
		return r_sb
	var r_cl := _import_hex_table(snap.get("cask_lots", {}), "cask_lot_id", "cask_lots")
	if not bool(r_cl["ok"]):
		return r_cl
	var r_ad := _import_hex_table(snap.get("antiseptic_deliveries", {}), "antiseptic_id", "antiseptic_deliveries")
	if not bool(r_ad["ok"]):
		return r_ad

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
	next_distillery_seq = int(snap.get("next_distillery_seq", 1))
	next_malt_seq = int(snap.get("next_malt_seq", 1))
	next_spirit_seq = int(snap.get("next_spirit_seq", 1))
	next_cask_seq = int(snap.get("next_cask_seq", 1))
	next_antiseptic_seq = int(snap.get("next_antiseptic_seq", 1))
	next_audit_seq = int(snap.get("next_audit_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	crown_excise_treasury_cp = int(snap.get("crown_excise_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	distillery_order.clear()
	for dv in (snap.get("distillery_order", []) as Array):
		distillery_order.append(int(dv))

	distilleries = r_ds["table"]
	malt_batches = r_mb["table"]
	spirit_batches = r_sb["table"]
	cask_lots = r_cl["table"]
	antiseptic_deliveries = r_ad["table"]
	slots = new_slots

	excise_docket.clear()
	for ev in (snap.get("excise_docket", []) as Array):
		if ev is Dictionary:
			excise_docket.append((ev as Dictionary).duplicate(true))

	hazard_log.clear()
	for hv in (snap.get("hazard_log", []) as Array):
		if hv is Dictionary:
			hazard_log.append((hv as Dictionary).duplicate(true))

	command_history.clear()
	for cmv in (snap.get("command_history", []) as Array):
		if cmv is Dictionary:
			command_history.append((cmv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs DistilleryAquavitaeSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot distiller purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "highland_distilleries_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("highland_distilleries_v1"),
		"game_build": "realmgdx-highland-distilleries-1",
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
			"format": "realm-distillery-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into DistilleryAquavitaeSim (+ optional ItemLedger).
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

	var sim := DistilleryAquavitaeSim.new()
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
