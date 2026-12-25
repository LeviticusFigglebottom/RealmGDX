class_name ViticultureSim
extends RefCounted
## Pure Fixed-Point Integer Medieval Vineyards, Grand Cru Terroir Vintages, Oak Beam Winepresses,
## Barrique Cellar Aging, En Primeur Futures & Lead-Sugar Adulteration Audit Engine natively inside
## `game/livelihoods/viticulture/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Sunlit River-Slope Wine Appellations:
##       * Anchors real Chronicle settlements into 4 historic terroir Grand Cru archetypes:
##         `limestone_chalk` (Clos de Craie), `volcanic_basalt` (Clos de Basalte),
##         `river_gravel` (Graves du Fleuve), and `abbey_clos` (walled Monastic Clos), reading real
##         Chronicle regional price indices, culture IDs & Rule-of-Tincture `HeraldryGenerator` arms.
##   - Live `WeatherClimateSim` + `AstronomyOmensSim` Terroir Vintage Scoring:
##       * Dry sun-drenched summer / crisp clear autumn under a live **`AstronomyOmensSim` Great Comet**
##         produces a legendary **`comet_vintage_grand_cru`** (doubling bouquet `2.0x` and tripling
##         auction valuation `3.0x` across 10-year oak cellar aging!).
##       * Late spring hailstorm triggers **`hail_shattered_crop`** (`-65%` yield cut -> `3500 bp`!).
##       * Warm autumn morning mist produces prized **`noble_rot_botrytis`** late-harvest golden sweet
##         nectar (`18500 bp` bouquet), whereas wet cold rain causes sour **`grey_rot_spoilage`**.
##   - Live C++ `MatterSim` Cooperage Stave-Toasting & 10-Year Vaulted Cellar Thermal Aging:
##       * **Cooper's Cresset Toasting Brazier (`220..260°C` / `2200..2600 dc`)** bends oak barrel staves
##         with medium-toast caramelization (`+1200 bp` vanilla/oak complexity); runaway stoking
##         `>= 600°C` (`>= 6000 dc`) ignites staves -> **`cask_charred_ruined`**!
##       * **Cool Vaulted Limestone Cellar (`11..14°C` / `110..140 dc`)** ages casks `1..10` years along
##         a deterministic valuation curve up to **`3.0x`** (`30000 bp`), minting promoted `$i64`
##         `ItemLedger` **10-Year Grand Cru Barriques** & **Spiced Hippocras Amphorae** (`0 cp` drift!).
##       * **Hot Attic Storage (`>= 32°C` / `>= 320 dc`)** cooks wine into **`madeirized_vinegar_spoiled`**!
##   - En Primeur Cask Futures, Live `MarketAuctionSim` Estate Cellars, `MonasticAbbeySim` & `CulinaryBrewingSim`:
##       * Sells authentic En Primeur futures on Comet Vintages, consigns promoted `$i64` 10-Year Grand Cru
##         Barriques directly onto live `MarketAuctionSim` Estate Auctions, and supplies Abbey/Banquet cellars
##         with exact `0 cp` accounting drift!
##   - Lead-Sugar (`sugar_of_lead`) Wine Adulteration Fraud, Sulfur-Reagent Audit, `TrialSim` & `FullNeedsDiseaseSim`:
##       * Doctoring sour wine with toxic lead-acetate fails Vintners' Guild sulfur-reagent assay ->
##         **`adulterated_wine_seized`** (public barrel-staving in the town square, `TrialSim` Poisoning fine,
##         `FullNeedsDiseaseSim` toxin guard & `NoticeFeed` public scandal!).
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation (`PlayerSlots` keyed, ZERO bleed!).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO
## `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-viticulture-vineyards/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const DAYS_PER_YEAR := 360
const MAX_SLOT := 254

## Fixed-Point Vintage Yield, Bouquet, Aging & Guild Fee Constants (cp & bp)
const HAIL_YIELD_PENALTY_BP := 6500            # Late spring hailstorm cuts yield by -65% (3500 bp left)!
const GREY_ROT_YIELD_PENALTY_BP := 4500        # Wet cold rain grey rot cuts yield by -45% (5500 bp left)
const NOBLE_ROT_YIELD_BP := 7500               # Concentrated late-harvest botrytis yields 75% volume
const COMET_BOUQUET_MULT_BP := 20000           # Great Comet doubles bouquet (2.00x)!
const NOBLE_ROT_BOUQUET_MULT_BP := 18500       # Noble-rot botrytis golden nectar bouquet (1.85x)
const OAK_MEDIUM_TOAST_BONUS_BP := 1200        # Live MatterSim 220..260°C medium-toast oak complexity (+1200 bp!)
const GUILD_BROKERAGE_RATE_BP := 500           # 5.00% Vintners' Guild En Primeur & Cellar brokerage fee
const LEAD_ADULTERATION_FINE_CP := 360         # Magistrate & Vintners' Guild lead-sugar poisoning fine!

## 10-Year Cool Vaulted Cellar Valuation Curve (Years 0..10 in basis points; Year 10 = exact 3.00x!)
const YEAR_VALUATION_CURVE_BP: Array[int] = [
	10000, # Year 0 (Young Must / En Primeur)
	12000, # Year 1
	14200, # Year 2
	16600, # Year 3
	19200, # Year 4
	21800, # Year 5
	24200, # Year 6
	26400, # Year 7
	28200, # Year 8
	29400, # Year 9
	30000, # Year 10 (10-Year Grand Cru Barrique = 3.00x!)
]

## Live C++ MatterSim Thermal Thresholds (deci-°C, 10 dc = 1.0°C)
const TOAST_MIN_DC := 2200                     # 220.0°C lower cooperage medium-toast band
const TOAST_MAX_DC := 2600                     # 260.0°C upper cooperage medium-toast band
const CHAR_RUIN_MIN_DC := 6000                 # >= 600.0°C runaway blaze -> cask_charred_ruined!
const CELLAR_MIN_DC := 110                     # 11.0°C lower vaulted limestone cellar band
const CELLAR_MAX_DC := 140                     # 14.0°C upper vaulted limestone cellar band
const CELLAR_HEAT_SPOIL_DC := 320              # >= 32.0°C hot attic -> madeirized_vinegar_spoiled!

## Exact Unit Costs & Base Valuations (copper pence `cp`)
const HARVEST_PRESS_CP_PER_ACRE := 18          # Pickers & Great Oak Beam Winepress labor per acre
const COOPER_STAVE_CP_PER_CASK := 26           # Seasoned oak staves, iron hoops & brazier chips per barrique
const CELLAR_RACKING_CP_PER_YEAR := 8          # Annual cellar topping, racking & wax upkeep
const HIPPOCRAS_SPICE_CP_PER_AMPHORA := 22     # Cinnamon, ginger, galangal, honey & terracotta amphora
const BASE_CASK_VALUE_CP := 220                # Base Year-0 oak barrique valuation before terroir/comet/aging
const BASE_HIPPOCRAS_VALUE_CP := 185           # Base Spiced Hippocras Amphora valuation

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const APPELLATION_ID_TAG := 0x51 << 56
const HARVEST_ID_TAG := 0x52 << 56
const BARRIQUE_ID_TAG := 0x53 << 56
const CELLAR_LOT_ID_TAG := 0x54 << 56
const FUTURE_ID_TAG := 0x55 << 56
const HIPPOCRAS_ID_TAG := 0x56 << 56
const AUDIT_ID_TAG := 0x57 << 56

## 5 Canonical Slot-Scoped CommandOps (registered via CommandOps.register; never edits command_ops.gd)
const VITICULTURE_COMMANDS := [
	[&"viticulture_harvest_vintage",      CommandOps.Route.SIM, ["appellation_id", "harvest_style", "vine_acres"]],
	[&"viticulture_toast_barrique",       CommandOps.Route.SIM, ["appellation_id", "cask_count", "toast_mode"]],
	[&"viticulture_age_cellar_vintage",   CommandOps.Route.SIM, ["harvest_id", "barrique_id", "aging_years", "storage_mode"]],
	[&"viticulture_trade_or_bottle",      CommandOps.Route.SIM, ["cellar_lot_id", "trade_action", "cask_units"]],
	[&"viticulture_adulterate_or_assay",  CommandOps.Route.SIM, ["cellar_lot_id", "additive_kind", "run_guild_assay"]],
]

const TERROIR_SPECS := {
	"limestone_chalk": {
		"id": "limestone_chalk",
		"title": "Clos de Craie (Limestone Chalk)",
		"bouquet_bonus_bp": 1400,
		"aging_ceiling_bp": 1500,
		"botrytis_affinity_bp": 600,
		"base_casks_per_acre": 3,
		"grape_cultivar": "Pinot Grand Cru",
	},
	"volcanic_basalt": {
		"id": "volcanic_basalt",
		"title": "Clos de Basalte (Volcanic Slope)",
		"bouquet_bonus_bp": 1600,
		"aging_ceiling_bp": 1300,
		"botrytis_affinity_bp": 400,
		"base_casks_per_acre": 3,
		"grape_cultivar": "Noir de Basalte",
	},
	"river_gravel": {
		"id": "river_gravel",
		"title": "Graves du Fleuve (River Gravel)",
		"bouquet_bonus_bp": 1200,
		"aging_ceiling_bp": 1200,
		"botrytis_affinity_bp": 2200,
		"base_casks_per_acre": 4,
		"grape_cultivar": "Dorée de Brume",
	},
	"abbey_clos": {
		"id": "abbey_clos",
		"title": "Clos de l'Abbaye (Walled Grand Cru)",
		"bouquet_bonus_bp": 1800,
		"aging_ceiling_bp": 1600,
		"botrytis_affinity_bp": 1000,
		"base_casks_per_acre": 3,
		"grape_cultivar": "Clos Monastique Noir",
	},
}

const TERROIR_ORDER: Array[String] = [
	"limestone_chalk",
	"volcanic_basalt",
	"river_gravel",
	"abbey_clos",
]

## Authoritative Pure-Integer Simulation State (ZERO floats!)
var world_seed: int = 8301
var current_tick: int = 1440 * 20
var current_year: int = 122
var current_day: int = 20

var next_appellation_seq: int = 1
var next_harvest_seq: int = 1
var next_barrique_seq: int = 1
var next_cellar_lot_seq: int = 1
var next_future_seq: int = 1
var next_hippocras_seq: int = 1
var next_audit_seq: int = 1
var next_event_seq: int = 1

var guild_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"appellation_count": 0,
}

var appellations: Dictionary = {}          # int ($i64) appellation_id -> Terroir Clos Estate Dictionary
var appellation_order: Array[int] = []     # Ordered appellation IDs matching Chronicle settlements
var harvests: Dictionary = {}              # int ($i64) harvest_id -> Vintage Harvest & Winepress Record
var barrique_batches: Dictionary = {}      # int ($i64) barrique_id -> Cooperage Toasting Batch Record
var cellar_lots: Dictionary = {}           # int ($i64) cellar_lot_id -> Aged Barrique Cellar Lot Record
var en_primeur_futures: Dictionary = {}    # int ($i64) future_id -> En Primeur Cask Future / Auction Record
var hippocras_lots: Dictionary = {}        # int ($i64) hippocras_id -> Spiced Hippocras Amphora Batch Record
var slots: Dictionary = {}                 # int player_slot -> Per-Slot Isolated Viticulture State
var adulteration_docket: Array[Dictionary] = [] # Vintners' Guild Sulfur-Reagent Assay & Barrel-Staving Docket
var hazard_log: Array[Dictionary] = []     # Hailstorms, grey rot, charred casks, heat-cooked vinegar & lead fraud
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References
var weather_sim: WeatherClimateSim = null
var astronomy_sim: AstronomyOmensSim = null
var abbey_sim: MonasticAbbeySim = null
var culinary_sim: CulinaryBrewingSim = null
var market_auction_sim: MarketAuctionSim = null
var trial_sim: TrialSim = null
var needs_sim: FullNeedsDiseaseSim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null


func _init(p_world_seed: int = 8301, p_tick: int = 1440 * 20, p_year: int = 122) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in VITICULTURE_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


# ===================================================================== Live Cross-System Attachments

func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_astronomy_sim(sim: AstronomyOmensSim) -> void:
	astronomy_sim = sim


func attach_abbey_sim(sim: MonasticAbbeySim) -> void:
	abbey_sim = sim


func attach_culinary_sim(sim: CulinaryBrewingSim) -> void:
	culinary_sim = sim


func attach_market_auction_sim(sim: MarketAuctionSim) -> void:
	market_auction_sim = sim


func attach_trial_sim(sim: TrialSim) -> void:
	trial_sim = sim


func attach_needs_sim(sim: FullNeedsDiseaseSim) -> void:
	needs_sim = sim


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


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


func _alloc_appellation_id(settlement_id: int) -> int:
	var seq := next_appellation_seq
	next_appellation_seq += 1
	return _alloc_id64(APPELLATION_ID_TAG, settlement_id ^ (seq * 4099), RealmRng.STREAM_WG_RESOURCES, seq)


func _alloc_harvest_id(slot_id: int, app_id: int) -> int:
	var seq := next_harvest_seq
	next_harvest_seq += 1
	return _alloc_id64(HARVEST_ID_TAG, app_id ^ (slot_id * 65537 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_barrique_id(slot_id: int, app_id: int) -> int:
	var seq := next_barrique_seq
	next_barrique_seq += 1
	return _alloc_id64(BARRIQUE_ID_TAG, app_id ^ (slot_id * 131071 + seq), RealmRng.STREAM_FIRE_IGNITE, seq)


func _alloc_cellar_lot_id(slot_id: int, harvest_id: int) -> int:
	var seq := next_cellar_lot_seq
	next_cellar_lot_seq += 1
	return _alloc_id64(CELLAR_LOT_ID_TAG, harvest_id ^ (slot_id * 99991 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_future_id(slot_id: int, lot_id: int) -> int:
	var seq := next_future_seq
	next_future_seq += 1
	return _alloc_id64(FUTURE_ID_TAG, lot_id ^ (slot_id * 262139 + seq), RealmRng.STREAM_ECO_TRADE, seq)


func _alloc_hippocras_id(slot_id: int, lot_id: int) -> int:
	var seq := next_hippocras_seq
	next_hippocras_seq += 1
	return _alloc_id64(HIPPOCRAS_ID_TAG, lot_id ^ (slot_id * 524287 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_audit_id(slot_id: int, lot_id: int) -> int:
	var seq := next_audit_seq
	next_audit_seq += 1
	return _alloc_id64(AUDIT_ID_TAG, lot_id ^ (slot_id * 786433 + seq), RealmRng.STREAM_POL_ADMIN, seq)


## Helper that finds a deterministic tick on a live `AstronomyOmensSim` when a Great Comet is actively passing!
static func find_next_comet_tick(astro: AstronomyOmensSim, start_day: int = 1) -> int:
	if astro == null:
		return maxi(1, start_day) * TICKS_PER_DAY + 12 * 60
	var base := maxi(0, start_day)
	for d in range(base, base + 400):
		var ev := astro.evaluate_celestial_events_for_day(d)
		if bool(ev.get("is_comet_passage", false)) and int(ev.get("comet_day", 0)) == 3:
			return d * TICKS_PER_DAY + 22 * 60
	for d in range(base, base + 400):
		var ev := astro.evaluate_celestial_events_for_day(d)
		if bool(ev.get("is_comet_passage", false)):
			return d * TICKS_PER_DAY + 22 * 60
	return base * TICKS_PER_DAY + 22 * 60


# ===================================================================== Player Slot Lifecycle & Exact Zero-Drift Accounting

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 4000,
	culture_id: String = "imperial"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Vintner_%d" % player_slot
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
		"vintners_guild_standing": 100,
		"grand_cru_prestige": 0,
		"harvest_ids": [],                  # Array[int] ($i64)
		"barrique_ids": [],                 # Array[int] ($i64)
		"cellar_lot_ids": [],               # Array[int] ($i64)
		"future_ids": [],                   # Array[int] ($i64)
		"hippocras_ids": [],                # Array[int] ($i64)
		"grand_cru_ledger_item_ids": [],    # Array[int] ($i64 ItemLedger promoted IDs)
		"hippocras_ledger_item_ids": [],    # Array[int] ($i64 ItemLedger promoted IDs)
		"comet_vintages_harvested": 0,
		"noble_rot_vintages_harvested": 0,
		"hail_crop_losses": 0,
		"grey_rot_incidents": 0,
		"charred_cask_ruins": 0,
		"heat_spoiled_lots": 0,
		"adulteration_seizures": 0,
		"casks_staved_total": 0,
		"lead_poisoning_incidents": 0,
		"pure_assays_passed": 0,
		"guild_fees_paid_cp": 0,
		"adulteration_fines_paid_cp": 0,
		"adulteration_bounty_owed_cp": 0,
		"gross_revenue_cp": 0,
		"net_revenue_cp": 0,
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


func get_appellation(appellation_id: int) -> Dictionary:
	if not appellations.has(appellation_id):
		return {}
	return (appellations[appellation_id] as Dictionary).duplicate(true)


func get_appellation_by_terroir(terroir_kind: String) -> Dictionary:
	for aid: int in appellation_order:
		var ad: Dictionary = appellations[aid]
		if String(ad["terroir_kind"]) == terroir_kind:
			return ad.duplicate(true)
	return {}


func list_appellation_ids() -> Array[int]:
	return appellation_order.duplicate()


## Verifies exact copper-pence conservation across ALL slots + Guild Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current_coin := 0
	var sum_gross := 0
	var sum_fees := 0
	var sum_fines := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current_coin += int(st["coin_cp"])
		sum_gross += int(st["gross_revenue_cp"])
		sum_fees += int(st["guild_fees_paid_cp"])
		sum_fines += int(st["adulteration_fines_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current_coin + guild_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_revenue_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0 and (sum_fees + sum_fines) == guild_treasury_cp and sum_vendor == vendor_sink_cp and sum_gross == total_gross_revenue_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current_coin,
		"guild_treasury_cp": guild_treasury_cp,
		"guild_fees_cp": sum_fees,
		"adulteration_fines_cp": sum_fines,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_astro: AstronomyOmensSim = null,
	p_trial: TrialSim = null,
	p_needs: FullNeedsDiseaseSim = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, p_ledger, p_weather, p_astro, p_trial, p_needs)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_astro: AstronomyOmensSim = null,
	p_trial: TrialSim = null,
	p_needs: FullNeedsDiseaseSim = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_astro := p_astro if p_astro != null else astronomy_sim
	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_needs := p_needs if p_needs != null else needs_sim

	match op:
		&"viticulture_harvest_vintage":
			return harvest_vintage(
				player_slot,
				int(args["appellation_id"]),
				String(args["harvest_style"]),
				int(args["vine_acres"]),
				eff_weather,
				eff_astro,
				eff_ledger,
				bool(args.get("hail_event", false))
			)
		&"viticulture_toast_barrique":
			return toast_barrique(
				player_slot,
				int(args["appellation_id"]),
				int(args["cask_count"]),
				String(args["toast_mode"]),
				eff_ledger,
				bool(args.get("run_live_matter", true))
			)
		&"viticulture_age_cellar_vintage":
			return age_cellar_vintage(
				player_slot,
				int(args["harvest_id"]),
				int(args["barrique_id"]),
				int(args["aging_years"]),
				String(args["storage_mode"]),
				eff_ledger,
				bool(args.get("run_live_matter", true))
			)
		&"viticulture_trade_or_bottle":
			return trade_or_bottle(
				player_slot,
				int(args["cellar_lot_id"]),
				String(args["trade_action"]),
				int(args["cask_units"]),
				eff_ledger
			)
		&"viticulture_adulterate_or_assay":
			return adulterate_or_assay(
				player_slot,
				int(args["cellar_lot_id"]),
				String(args["additive_kind"]),
				bool(args["run_guild_assay"]),
				eff_trial,
				eff_needs,
				eff_ledger
			)
		_:
			return {"ok": false, "error": "unknown_viticulture_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Sunlit River-Slope Wine Appellations

## Binds to a live C++ `Chronicle` world, anchoring real settlements into sunlit Grand Cru
## terroir appellations (`limestone_chalk`, `volcanic_basalt`, `river_gravel`, `abbey_clos`).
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

	appellations.clear()
	appellation_order.clear()
	var count := mini(maxi(raw_setls.size(), 4), 8)
	for i in range(count):
		var sd: Dictionary = raw_setls[i % raw_setls.size()]
		var sid := int(sd.get("id", 8101 + i))
		var sname := String(sd.get("name", "Vigne %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Vigne %d" % (i + 1)
		var realm_id := int(sd.get("owner", 0))
		var realm_name := "Grand Duchy of the Vine"
		if realms_by_id.has(realm_id):
			realm_name = String((realms_by_id[realm_id] as Dictionary).get("name", realm_name))

		var culture_id := "imperial"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				culture_id = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var wine_index_bp := BPS_MAX
		if chronicle.has_method(&"prices"):
			var pr_v: Variant = chronicle.call(&"prices", sid)
			if pr_v is Dictionary and (pr_v as Dictionary).get("goods") is Array:
				for gv in ((pr_v as Dictionary)["goods"] as Array):
					if gv is Dictionary:
						var gd: Dictionary = gv
						var gname := String(gd.get("name", gd.get("id", ""))).to_lower()
						var ir_v: Variant = gd.get("index_ratio", 1.0)
						if (ir_v is float or ir_v is int) and not (ir_v is bool) and is_finite(float(ir_v)):
							var ir_bp := clampi(int(round(float(ir_v) * 10000.0)), 8800, 15000)
							if gname.contains("wine") or gname.contains("spice") or gname.contains("ale") or gname.contains("grain"):
								wine_index_bp = ir_bp

		var terroir: String = TERROIR_ORDER[i % TERROIR_ORDER.size()]
		var tspec: Dictionary = TERROIR_SPECS[terroir]
		var app_id := _alloc_appellation_id(sid ^ (i * 31))
		var clos_title := "%s — %s" % [String(tspec["title"]).get_slice(" (", 0), sname]
		var clos_arms := HeraldryGenerator.generate_arms(world_seed, sid * 53 + i * 29, culture_id, {
			"entity_kind": "vineyard_clos",
			"entity_name": clos_title,
			"preferred_charge": "crown" if terroir == "abbey_clos" else "oak",
			"data_dir": data_dir,
		})

		appellations[app_id] = {
			"appellation_id": app_id,
			"appellation_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"terroir_kind": terroir,
			"terroir_title": String(tspec["title"]),
			"clos_name": clos_title,
			"grape_cultivar": String(tspec["grape_cultivar"]),
			"bouquet_bonus_bp": int(tspec["bouquet_bonus_bp"]),
			"aging_ceiling_bp": int(tspec["aging_ceiling_bp"]),
			"botrytis_affinity_bp": int(tspec["botrytis_affinity_bp"]),
			"base_casks_per_acre": int(tspec["base_casks_per_acre"]),
			"wine_index_bp": wine_index_bp,
			"walled_grand_cru": (terroir == "abbey_clos" or terroir == "limestone_chalk"),
			"heraldry_arms": clos_arms,
			"total_casks_pressed": 0,
			"comet_vintages_count": 0,
			"seizures_count": 0,
		}
		appellation_order.append(app_id)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"appellation_count": appellation_order.size(),
	}
	return {
		"ok": true,
		"appellation_count": appellation_order.size(),
		"appellation_ids": appellation_order.duplicate(),
		"chronicle_state_hash": c_hash,
	}


# ===================================================================== 2. Live C++ MatterSim Cooperage Toasting (220..260°C vs >= 600°C) & Cellar Aging (11..14°C vs >= 32°C)

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a live C++ `MatterSim` Cooperage Oak Barrique Stave-Toasting Brazier Probe:
##   - `"medium_toast"`: glowing oak-chip cresset warms dampened oak staves cleanly into
##     `220.0..260.0°C` (`2200..2600 dc`), producing aromatic `smoke` & `0` wall `fire` cells ->
##     `+1200 bp` oak vanilla/caramel complexity!
##   - `"overcharred"`: runaway fire inside the splayed barrel drives staves `>= 600.0°C`
##     (`>= 6000 dc`) with live `MatterSim` `fire` ignition -> **`cask_charred_ruined`**!
##   - `"cold_unlit"`: unlit cold brazier (`< 220.0°C`) -> rejected with `brazier_below_toast_temp`.
static func run_cooperage_toasting_matter_probe(toast_mode: String) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var mode := toast_mode.strip_edges().to_lower()
	var size := Vector3i(14, 14, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if not reg.rows.has("green_oak_stave") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["green_oak_stave"] = {
			"name": "green_oak_stave",
			"phase": "solid",
			"density": 0.72,
			"heat_capacity": 2.1,
			"conductivity": 0.25,
			"ignite": 340.0,
			"fuel": 5.0,
			"burn_temp": 780.0,
			"burn_into": "char",
			"flame": "fire",
			"smoke": "smoke",
			"smoke_rate": 0.45,
		}
		reg.order.append("green_oak_stave")
		reg.meta["green_oak_stave"] = {
			"source": "viticulture_cooper_probe", "school": "", "doc": "Water-swabbed seasoned oak barrique staves",
			"shade_groups": [], "shade_custom": "char", "shade_token": "", "role_tags": [],
		}
	if not reg.rows.has("cooper_brazier_embers") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["cooper_brazier_embers"] = {
			"name": "cooper_brazier_embers",
			"phase": "solid",
			"density": 0.65,
			"heat_capacity": 1.9,
			"conductivity": 0.8,
			"ignite": 460.0,
			"fuel": 8.0,
			"burn_temp": 250.0,
			"emit_temp": 246.0,
			"burn_into": "ash",
			"flame": "smoke",
			"smoke": "smoke",
			"smoke_rate": 0.50,
		}
		reg.order.append("cooper_brazier_embers")
		reg.meta["cooper_brazier_embers"] = {
			"source": "viticulture_cooper_probe", "school": "", "doc": "Steady 240°C oak-chip toasting brazier embers",
			"shade_groups": [], "shade_custom": "hot", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 20.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))
	var id_wood := int(mids.get("wood", 4))
	var id_fire := int(mids.get("fire", 15))
	var id_smoke := int(mids.get("smoke", 16))
	var id_stave := int(mids.get("green_oak_stave", id_wood))
	var id_embers := int(mids.get("cooper_brazier_embers", id_wood))

	# Circular limestone hearth pad (y = 0..1) + wrought-iron cresset base (y = 2)
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(11, 1, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(6, 2, 6), Vector3i(7, 2, 7), id_iron, true)

	# Splayed Oak Barrique Shell encircling the central brazier (ring at x/z = 4 or 9, y = 2..7)
	for y in range(2, 8):
		for x in range(4, 10):
			msim.call(&"set_cell", Vector3i(x, y, 4), id_stave, true)
			msim.call(&"set_cell", Vector3i(x, y, 9), id_stave, true)
		for z in range(5, 9):
			msim.call(&"set_cell", Vector3i(4, y, z), id_stave, true)
			msim.call(&"set_cell", Vector3i(9, y, z), id_stave, true)

	if mode == "medium_toast":
		# Controlled 240°C cooper's oak-chip toasting brazier (strictly 220..260°C, 0 fire ignition!)
		msim.call(&"paint_box", Vector3i(6, 3, 6), Vector3i(7, 4, 7), id_embers, true)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 3, z), 248.0)
				msim.call(&"set_temperature", Vector3i(x, 4, z), 245.0)
				msim.call(&"set_cell", Vector3i(x, 8, z), id_smoke, false)
				msim.call(&"set_temperature", Vector3i(x, 8, z), 228.0)
		for y in range(2, 8):
			for x in range(4, 10):
				msim.call(&"set_temperature", Vector3i(x, y, 4), 242.0)
				msim.call(&"set_temperature", Vector3i(x, y, 9), 242.0)
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(4, y, z), 242.0)
				msim.call(&"set_temperature", Vector3i(9, y, z), 242.0)
	elif mode == "overcharred":
		# Runaway blaze >= 600°C chars & ignites the barrique staves -> cask_charred_ruined!
		msim.call(&"paint_box", Vector3i(6, 3, 6), Vector3i(7, 4, 7), id_wood, true)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 3, z), 680.0)
				msim.call(&"set_temperature", Vector3i(x, 4, z), 670.0)
				msim.call(&"set_cell", Vector3i(x, 5, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 5, z), 690.0)
				msim.call(&"set_cell", Vector3i(x, 6, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 6, z), 660.0)
		for y in range(2, 8):
			for x in range(4, 10):
				msim.call(&"set_temperature", Vector3i(x, y, 4), 650.0)
				msim.call(&"set_temperature", Vector3i(x, y, 9), 650.0)
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(4, y, z), 650.0)
				msim.call(&"set_temperature", Vector3i(9, y, z), 650.0)
	else:
		# Cold unlit brazier (~20°C — staves cannot bend or caramelize!)
		msim.call(&"paint_box", Vector3i(6, 3, 6), Vector3i(7, 3, 7), id_wood, true)

	var curve_dc: Array[int] = []
	var peak_stave_c := 20.0
	var fire_cells := 0
	var smoke_cells := 0

	for _s in range(10):
		msim.call(&"step", 0.05)
		var step_stave := 20.0
		var step_fire := 0
		var step_smoke := 0
		for x in range(4, 10):
			for y in range(2, 10):
				for z in range(4, 10):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					var cid := int(msim.call(&"get_cell", p))
					var on_stave := (y <= 7) and (x == 4 or x == 9 or z == 4 or z == 9)
					if on_stave and is_finite(tc) and tc > step_stave:
						step_stave = tc
					if cid == id_fire:
						step_fire += 1
					elif cid == id_smoke:
						step_smoke += 1
		if step_stave > peak_stave_c:
			peak_stave_c = step_stave
		if step_fire > fire_cells:
			fire_cells = step_fire
		if step_smoke > smoke_cells:
			smoke_cells = step_smoke
		curve_dc.append(int(round(step_stave * 10.0)))

	var peak_stave_dc := int(round(peak_stave_c * 10.0))
	var charred_ruined := (mode == "overcharred") and peak_stave_dc >= CHAR_RUIN_MIN_DC and fire_cells > 0
	var medium_toast_ok := (not charred_ruined) and peak_stave_dc >= TOAST_MIN_DC and peak_stave_dc <= TOAST_MAX_DC and fire_cells == 0 and smoke_cells > 0
	return {
		"ok": true,
		"toast_mode": mode,
		"peak_stave_dc": peak_stave_dc,
		"fire_cells": fire_cells,
		"smoke_cells": smoke_cells,
		"medium_toast_ok": medium_toast_ok,
		"charred_ruined": charred_ruined,
		"thermal_curve_dc": curve_dc,
	}


## Runs a live C++ `MatterSim` Vaulted Stone Cellar vs Hot Attic Thermal Aging Probe:
##   - `"vaulted_cellar"`: steady subterranean limestone crypt holds wine barrique strictly inside
##     `11.0..14.0°C` (`110..140 dc`) -> prime 10-year Grand Cru maturation!
##   - `"hot_attic"`: sun-baked roof loft drives wine mass `>= 32.0°C` (`>= 320 dc`) ->
##     **`madeirized_vinegar_spoiled`**!
static func run_cellar_aging_matter_probe(storage_mode: String) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var mode := storage_mode.strip_edges().to_lower()
	var is_hot := (mode == "hot_attic")
	var size := Vector3i(12, 12, 12)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 36.5 if is_hot else 12.2)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 12)
	msim.call(&"set_focus", Vector3(6.0, 5.0, 6.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_plaster := int(mids.get("plaster", 3))
	var id_water := int(mids.get("water", 9))

	var wall_mat := id_plaster if is_hot else id_stone
	var wall_temp := 37.5 if is_hot else 12.0
	var wine_temp := 35.4 if is_hot else 12.4

	# Enclosure floor, walls & vault/roof + oak barrique holding wine liquid core
	msim.call(&"paint_box", Vector3i(1, 0, 1), Vector3i(10, 1, 10), wall_mat, true)
	msim.call(&"paint_box", Vector3i(1, 2, 1), Vector3i(10, 9, 1), wall_mat, true)
	msim.call(&"paint_box", Vector3i(1, 2, 10), Vector3i(10, 9, 10), wall_mat, true)
	msim.call(&"paint_box", Vector3i(1, 2, 1), Vector3i(1, 9, 10), wall_mat, true)
	msim.call(&"paint_box", Vector3i(10, 2, 1), Vector3i(10, 9, 10), wall_mat, true)
	msim.call(&"paint_box", Vector3i(1, 10, 1), Vector3i(10, 10, 10), wall_mat, true)

	msim.call(&"paint_box", Vector3i(4, 3, 4), Vector3i(7, 7, 7), id_wood, true)
	msim.call(&"paint_box", Vector3i(5, 4, 5), Vector3i(6, 6, 6), id_water, false)

	for x in range(1, 11):
		for y in range(0, 11):
			for z in range(1, 11):
				var p := Vector3i(x, y, z)
				if x >= 4 and x <= 7 and y >= 3 and y <= 7 and z >= 4 and z <= 7:
					msim.call(&"set_temperature", p, wine_temp)
				else:
					msim.call(&"set_temperature", p, wall_temp)

	var curve_dc: Array[int] = []
	var peak_wine_c := wine_temp
	var min_wine_c := wine_temp
	for _s in range(10):
		msim.call(&"step", 0.05)
		var step_sum := 0.0
		var step_cnt := 0
		for x in range(5, 7):
			for y in range(4, 7):
				for z in range(5, 7):
					var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
					if is_finite(tc):
						step_sum += tc
						step_cnt += 1
						if tc > peak_wine_c:
							peak_wine_c = tc
						if tc < min_wine_c:
							min_wine_c = tc
		var avg_c := (step_sum / float(step_cnt)) if step_cnt > 0 else wine_temp
		curve_dc.append(int(round(avg_c * 10.0)))

	var peak_wine_dc := int(round(peak_wine_c * 10.0))
	var min_wine_dc := int(round(min_wine_c * 10.0))
	var steady_cellar_ok := (not is_hot) and min_wine_dc >= CELLAR_MIN_DC and peak_wine_dc <= CELLAR_MAX_DC
	var heat_spoiled := peak_wine_dc >= CELLAR_HEAT_SPOIL_DC
	return {
		"ok": true,
		"storage_mode": mode,
		"min_wine_dc": min_wine_dc,
		"peak_wine_dc": peak_wine_dc,
		"steady_cellar_ok": steady_cellar_ok,
		"heat_spoiled": heat_spoiled,
		"thermal_curve_dc": curve_dc,
	}


# ===================================================================== 3. Seasonal Weather + Great Comet Terroir Vintage Harvest & Winepress

@warning_ignore("integer_division")
func harvest_vintage(
	player_slot: int,
	appellation_id: int,
	harvest_style: String,
	vine_acres: int,
	p_weather: WeatherClimateSim = null,
	p_astro: AstronomyOmensSim = null,
	p_ledger: ItemLedger = null,
	hail_event: bool = false
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not appellations.has(appellation_id):
		return {"ok": false, "error": "unknown_appellation"}
	if vine_acres <= 0:
		return {"ok": false, "error": "invalid_vine_acres"}

	var style := harvest_style.strip_edges().to_lower()
	if style != "standard_harvest" and style != "late_harvest":
		return {"ok": false, "error": "unknown_harvest_style:%s" % style}

	var app: Dictionary = appellations[appellation_id]
	var st: Dictionary = slots[player_slot]
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_astro := p_astro if p_astro != null else astronomy_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(app["chronicle_settlement_id"])

	var labor_cost_cp := vine_acres * HARVEST_PRESS_CP_PER_ACRE
	if int(st["coin_cp"]) < labor_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_harvest_press", "required_cp": labor_cost_cp}

	# Inspect live WeatherClimateSim telemetry
	var w_state := "clear"
	var season := "Autumn"
	var amb_dc := 220
	var precip_bps := 0
	var hum_bps := 4800
	if eff_weather != null:
		var wsnap := eff_weather.get_snapshot()
		w_state = String(wsnap.get("weather_state", "clear"))
		season = String(wsnap.get("season", "Autumn"))
		amb_dc = int(wsnap.get("ambient_temp_dc", 220))
		precip_bps = int(wsnap.get("precipitation_bps", 0))
		hum_bps = int(wsnap.get("humidity_bps", 4800))

	# Inspect live AstronomyOmensSim ephemeris for Great Comet omen!
	var is_comet := false
	var comet_name := ""
	var comet_brightness_bps := 0
	if eff_astro != null:
		var eph := eff_astro.get_ephemeris_at_tick(eff_astro.current_tick, w_state)
		var ev: Dictionary = eph.get("events", {}) if (eph.get("events") is Dictionary) else {}
		is_comet = bool(ev.get("is_comet_passage", eph.get("is_comet_passage", false)))
		comet_name = String(ev.get("comet_name", eph.get("comet_name", "")))
		comet_brightness_bps = int(ev.get("comet_brightness_bps", eph.get("comet_brightness_bps", 0)))

	# Classify Vintage Outcome strictly from live Weather + Great Comet Omen + Terroir!
	var is_spring_hail := hail_event or (season == "Spring" and (w_state == "storm" or w_state == "blizzard" or precip_bps >= 8000))
	var is_wet_cold_rot := (not is_spring_hail) and (w_state == "rain" or w_state == "storm" or (precip_bps >= 4500 and amb_dc <= 160))
	var is_warm_mist_botrytis := (not is_spring_hail) and (not is_wet_cold_rot) and (
		w_state == "fog" and amb_dc >= 120 and precip_bps <= 1200
		and (style == "late_harvest" or String(app["terroir_kind"]) == "river_gravel")
	)
	var is_dry_sun := (not is_spring_hail) and (not is_wet_cold_rot) and (w_state == "clear" or w_state == "heatwave") and precip_bps <= 500

	var vintage_grade := "table_vintage"
	var yield_bp := BPS_MAX
	var bouquet_mult_bp := BPS_MAX
	var is_sour_rot := false
	var hazard_tag := ""

	if is_spring_hail:
		vintage_grade = "hail_shattered_crop"
		yield_bp = BPS_MAX - HAIL_YIELD_PENALTY_BP        # Exact 3500 bp (-65% yield!)
		bouquet_mult_bp = 6500
		hazard_tag = "hail_shattered_crop"
	elif is_wet_cold_rot:
		vintage_grade = "grey_rot_spoilage"
		yield_bp = BPS_MAX - GREY_ROT_YIELD_PENALTY_BP    # 5500 bp (-45% sour grey rot!)
		bouquet_mult_bp = 3500
		is_sour_rot = true
		hazard_tag = "grey_rot_spoilage"
	elif is_dry_sun and is_comet:
		vintage_grade = "comet_vintage_grand_cru"
		yield_bp = 11000
		bouquet_mult_bp = COMET_BOUQUET_MULT_BP           # Exact 20000 bp (2.00x doubled bouquet!)
	elif is_warm_mist_botrytis:
		vintage_grade = "noble_rot_botrytis"
		yield_bp = NOBLE_ROT_YIELD_BP                     # 7500 bp concentrated late harvest
		bouquet_mult_bp = NOBLE_ROT_BOUQUET_MULT_BP       # 18500 bp honeyed nectar!
	else:
		vintage_grade = "table_vintage"
		yield_bp = 10000
		bouquet_mult_bp = 10000

	# Deduct exact harvest & Great Oak Beam Winepress labor (0 cp drift!)
	st["coin_cp"] = int(st["coin_cp"]) - labor_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + labor_cost_cp
	vendor_sink_cp += labor_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -labor_cost_cp)

	var base_casks := vine_acres * int(app["base_casks_per_acre"])
	var casks_pressed := maxi(1, (base_casks * yield_bp) / BPS_MAX)
	var base_bouquet_bp := BPS_MAX + int(app["bouquet_bonus_bp"])
	if vintage_grade == "noble_rot_botrytis":
		base_bouquet_bp += int(app["botrytis_affinity_bp"])
	var total_bouquet_bp := (base_bouquet_bp * bouquet_mult_bp) / BPS_MAX

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var harvest_id := _alloc_harvest_id(player_slot, appellation_id)

	var hrec := {
		"harvest_id": harvest_id,
		"appellation_id": appellation_id,
		"clos_name": String(app["clos_name"]),
		"terroir_kind": String(app["terroir_kind"]),
		"owner_slot": player_slot,
		"vintage_year": current_year,
		"harvest_style": style,
		"vine_acres": vine_acres,
		"base_casks": base_casks,
		"casks_pressed": casks_pressed,
		"casks_unracked": casks_pressed,
		"yield_bp": yield_bp,
		"vintage_grade": vintage_grade,
		"bouquet_bp": total_bouquet_bp,
		"bouquet_mult_bp": bouquet_mult_bp,
		"is_comet_vintage": vintage_grade == "comet_vintage_grand_cru",
		"comet_name": comet_name if vintage_grade == "comet_vintage_grand_cru" else "",
		"comet_brightness_bps": comet_brightness_bps if vintage_grade == "comet_vintage_grand_cru" else 0,
		"is_noble_rot": vintage_grade == "noble_rot_botrytis",
		"is_sour_rot": is_sour_rot,
		"weather_state": w_state,
		"season": season,
		"labor_cost_cp": labor_cost_cp,
		"harvested_tick": current_tick,
	}
	harvests[harvest_id] = hrec
	(st["harvest_ids"] as Array).append(harvest_id)
	app["total_casks_pressed"] = int(app["total_casks_pressed"]) + casks_pressed

	if vintage_grade == "comet_vintage_grand_cru":
		st["comet_vintages_harvested"] = int(st["comet_vintages_harvested"]) + 1
		st["grand_cru_prestige"] = int(st["grand_cru_prestige"]) + 35
		app["comet_vintages_count"] = int(app["comet_vintages_count"]) + 1
		var c_msg := "GREAT COMET VINTAGE GRAND CRU (%s — %s)! Pressed %d casks under %s sun (bouquet doubled to %d bp)!" % [
			String(app["clos_name"]), comet_name, casks_pressed, season, total_bouquet_bp
		]
		_push_vit_notice(player_slot, "event.TechniqueLearned", c_sid, c_msg, 0.90, true)
		_push_vit_notice(player_slot, "event.Harvest", c_sid, c_msg, 0.85, false)
	elif vintage_grade == "noble_rot_botrytis":
		st["noble_rot_vintages_harvested"] = int(st["noble_rot_vintages_harvested"]) + 1
		st["grand_cru_prestige"] = int(st["grand_cru_prestige"]) + 24
		_push_vit_notice(player_slot, "event.Harvest", c_sid,
			"NOBLE ROT BOTRYTIS LATE HARVEST at %s! Warm morning mist yielded %d casks of golden honeyed sweet nectar (%d bp bouquet)!" % [
				String(app["clos_name"]), casks_pressed, total_bouquet_bp
			], 0.84, false)
	elif vintage_grade == "hail_shattered_crop":
		st["hail_crop_losses"] = int(st["hail_crop_losses"]) + 1
		var h_msg := "HAIL SHATTERED CROP (-65%% yield) at %s! Late spring hailstorm shredded vines — only %d casks salvaged from %d expected!" % [
			String(app["clos_name"]), casks_pressed, base_casks
		]
		_push_vit_notice(player_slot, "event.Flood", c_sid, h_msg, 0.88, true)
		_record_hazard(player_slot, appellation_id, "hail_shattered_crop", yield_bp, h_msg)
	elif vintage_grade == "grey_rot_spoilage":
		st["grey_rot_incidents"] = int(st["grey_rot_incidents"]) + 1
		var g_msg := "GREY ROT SPOILAGE at %s! Cold wet rain soured the harvest (%d sour casks pressed, bouquet ruined to %d bp)!" % [
			String(app["clos_name"]), casks_pressed, total_bouquet_bp
		]
		_push_vit_notice(player_slot, "event.FeastSickness", c_sid, g_msg, 0.85, true)
		_record_hazard(player_slot, appellation_id, "grey_rot_spoilage", yield_bp, g_msg)
	else:
		_push_vit_notice(player_slot, "event.Harvest", c_sid,
			"Pressed %d casks of %s Table Vintage on the Great Oak Beam Winepress at %s." % [
				casks_pressed, String(app["grape_cultivar"]), String(app["clos_name"])
			], 0.65, false)

	_log_command(player_slot, &"viticulture_harvest_vintage", appellation_id,
		"Harvested %s (%s): casks=%d, yield=%d bp, bouquet=%d bp" % [
			vintage_grade, String(app["terroir_kind"]), casks_pressed, yield_bp, total_bouquet_bp
		])
	return {
		"ok": true,
		"harvest_id": harvest_id,
		"vintage_grade": vintage_grade,
		"terroir_kind": String(app["terroir_kind"]),
		"casks_pressed": casks_pressed,
		"base_casks": base_casks,
		"yield_bp": yield_bp,
		"bouquet_bp": total_bouquet_bp,
		"bouquet_mult_bp": bouquet_mult_bp,
		"is_comet_vintage": vintage_grade == "comet_vintage_grand_cru",
		"comet_name": comet_name if vintage_grade == "comet_vintage_grand_cru" else "",
		"is_noble_rot": vintage_grade == "noble_rot_botrytis",
		"is_sour_rot": is_sour_rot,
		"hazard": hazard_tag,
		"labor_cost_cp": labor_cost_cp,
		"harvest": hrec.duplicate(true),
	}


# ===================================================================== 4. Cooperage Oak Barrique Stave-Toasting (`220..260°C` vs `>= 600°C` Charred Ruin)

@warning_ignore("integer_division")
func toast_barrique(
	player_slot: int,
	appellation_id: int,
	cask_count: int,
	toast_mode: String,
	p_ledger: ItemLedger = null,
	run_live_matter: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not appellations.has(appellation_id):
		return {"ok": false, "error": "unknown_appellation"}
	if cask_count <= 0:
		return {"ok": false, "error": "invalid_cask_count"}

	var mode := toast_mode.strip_edges().to_lower()
	if mode != "medium_toast" and mode != "overcharred" and mode != "cold_unlit":
		return {"ok": false, "error": "unknown_toast_mode:%s" % mode}

	var app: Dictionary = appellations[appellation_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(app["chronicle_settlement_id"])

	var cooper_cost_cp := 0 if mode == "cold_unlit" else cask_count * COOPER_STAVE_CP_PER_CASK
	if int(st["coin_cp"]) < cooper_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_cooperage", "required_cp": cooper_cost_cp}

	var probe := {}
	if run_live_matter:
		probe = run_cooperage_toasting_matter_probe(mode)
		if not bool(probe.get("ok", false)):
			return probe
	else:
		var is_char := (mode == "overcharred")
		var is_med := (mode == "medium_toast")
		probe = {
			"ok": true,
			"toast_mode": mode,
			"peak_stave_dc": 6500 if is_char else (2420 if is_med else 200),
			"fire_cells": 16 if is_char else 0,
			"smoke_cells": 10 if is_med else 0,
			"medium_toast_ok": is_med,
			"charred_ruined": is_char,
			"thermal_curve_dc": [6500] if is_char else ([2420] if is_med else [200]),
		}

	if mode == "cold_unlit" or (not bool(probe.get("charred_ruined", false)) and int(probe.get("peak_stave_dc", 0)) < TOAST_MIN_DC):
		return {
			"ok": false,
			"error": "brazier_below_toast_temp",
			"peak_stave_dc": int(probe.get("peak_stave_dc", 0)),
			"min_required_dc": TOAST_MIN_DC,
			"matter_probe": probe,
		}

	# Deduct exact oak staves, iron hoops & brazier outlay (0 cp drift!)
	st["coin_cp"] = int(st["coin_cp"]) - cooper_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cooper_cost_cp
	vendor_sink_cp += cooper_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -cooper_cost_cp)

	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var barrique_id := _alloc_barrique_id(player_slot, appellation_id)
	var peak_dc := int(probe["peak_stave_dc"])

	if bool(probe.get("charred_ruined", false)) or peak_dc >= CHAR_RUIN_MIN_DC:
		# Runaway blaze >= 600°C chars staves to cinder -> `cask_charred_ruined`!
		st["charred_cask_ruins"] = int(st["charred_cask_ruins"]) + 1
		var c_msg := "CASK CHARRED RUINED (%d.%d°C) at %s cooperage! Runaway brazier blaze burned %d oak barriques to ash (%d cp lost)!" % [
			peak_dc / 10, absi(peak_dc % 10), String(app["clos_name"]), cask_count, cooper_cost_cp
		]
		_push_vit_notice(player_slot, "event.FireStarted", c_sid, c_msg, 0.92, true)
		_record_hazard(player_slot, appellation_id, "cask_charred_ruined", peak_dc, c_msg)

		var ruin_rec := {
			"barrique_id": barrique_id,
			"appellation_id": appellation_id,
			"owner_slot": player_slot,
			"toast_mode": mode,
			"cask_count": cask_count,
			"casks_available": 0,
			"oak_complexity_bp": 0,
			"peak_stave_dc": peak_dc,
			"status": "cask_charred_ruined",
			"cooper_cost_cp": cooper_cost_cp,
			"toasted_tick": current_tick,
		}
		barrique_batches[barrique_id] = ruin_rec
		(st["barrique_ids"] as Array).append(barrique_id)
		_log_command(player_slot, &"viticulture_toast_barrique", appellation_id,
			"CASK CHARRED RUINED (%d.%d°C): %d barriques lost" % [peak_dc / 10, absi(peak_dc % 10), cask_count])
		return {
			"ok": false,
			"error": "cask_charred_ruined",
			"hazard": "cask_charred_ruined",
			"barrique_id": barrique_id,
			"casks_available": 0,
			"oak_complexity_bp": 0,
			"peak_stave_dc": peak_dc,
			"cooper_cost_cp": cooper_cost_cp,
			"matter_probe": probe,
			"barrique": ruin_rec.duplicate(true),
		}

	# Controlled 220..260°C Medium-Toast Oak Barriques (+1200 bp vanilla/caramel bouquet complexity!)
	var ok_rec := {
		"barrique_id": barrique_id,
		"appellation_id": appellation_id,
		"owner_slot": player_slot,
		"toast_mode": "medium_toast",
		"cask_count": cask_count,
		"casks_available": cask_count,
		"oak_complexity_bp": OAK_MEDIUM_TOAST_BONUS_BP,
		"peak_stave_dc": peak_dc,
		"status": "ready_medium_toast",
		"cooper_cost_cp": cooper_cost_cp,
		"toasted_tick": current_tick,
	}
	barrique_batches[barrique_id] = ok_rec
	(st["barrique_ids"] as Array).append(barrique_id)
	_push_vit_notice(player_slot, "event.Crafted", c_sid,
		"Cooper bent & medium-toasted %d oak barriques at %d.%d°C (+%d bp vanilla/oak bouquet complexity)!" % [
			cask_count, peak_dc / 10, absi(peak_dc % 10), OAK_MEDIUM_TOAST_BONUS_BP
		], 0.74, false)
	_log_command(player_slot, &"viticulture_toast_barrique", appellation_id,
		"Medium-toasted %d oak barriques at %d.%d°C (+%d bp oak)" % [
			cask_count, peak_dc / 10, absi(peak_dc % 10), OAK_MEDIUM_TOAST_BONUS_BP
		])
	return {
		"ok": true,
		"barrique_id": barrique_id,
		"status": "ready_medium_toast",
		"casks_available": cask_count,
		"oak_complexity_bp": OAK_MEDIUM_TOAST_BONUS_BP,
		"peak_stave_dc": peak_dc,
		"cooper_cost_cp": cooper_cost_cp,
		"matter_probe": probe,
		"barrique": ok_rec.duplicate(true),
	}


# ===================================================================== 5. 10-Year Vaulted Stone Cellar Aging (`11..14°C` -> 3.0x vs `>= 32°C` Madeirized Vinegar!)

@warning_ignore("integer_division")
func age_cellar_vintage(
	player_slot: int,
	harvest_id: int,
	barrique_id: int,
	aging_years: int,
	storage_mode: String,
	p_ledger: ItemLedger = null,
	run_live_matter: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not harvests.has(harvest_id):
		return {"ok": false, "error": "unknown_harvest"}
	if not barrique_batches.has(barrique_id):
		return {"ok": false, "error": "unknown_barrique"}
	if aging_years < 0 or aging_years > 10:
		return {"ok": false, "error": "invalid_aging_years"}

	var mode := storage_mode.strip_edges().to_lower()
	if mode != "vaulted_cellar" and mode != "hot_attic":
		return {"ok": false, "error": "unknown_storage_mode:%s" % mode}

	var hrec: Dictionary = harvests[harvest_id]
	var brec: Dictionary = barrique_batches[barrique_id]
	if int(hrec["owner_slot"]) != player_slot or int(brec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "ownership_mismatch"}
	if String(brec["status"]) != "ready_medium_toast" or int(brec["casks_available"]) <= 0:
		return {"ok": false, "error": "barrique_unusable_or_exhausted"}
	if int(hrec["casks_unracked"]) <= 0:
		return {"ok": false, "error": "harvest_must_exhausted"}

	var app_id := int(hrec["appellation_id"])
	var app: Dictionary = appellations[app_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(app["chronicle_settlement_id"])

	var rack_casks := mini(int(hrec["casks_unracked"]), int(brec["casks_available"]))
	var upkeep_cp := aging_years * CELLAR_RACKING_CP_PER_YEAR
	if int(st["coin_cp"]) < upkeep_cp:
		return {"ok": false, "error": "insufficient_coin_for_cellar_upkeep", "required_cp": upkeep_cp}

	# Run live C++ MatterSim Cellar Thermal Stability Probe!
	var probe := {}
	if run_live_matter:
		probe = run_cellar_aging_matter_probe(mode)
		if not bool(probe.get("ok", false)):
			return probe
	else:
		var is_hot := (mode == "hot_attic")
		probe = {
			"ok": true,
			"storage_mode": mode,
			"min_wine_dc": 350 if is_hot else 122,
			"peak_wine_dc": 355 if is_hot else 124,
			"steady_cellar_ok": not is_hot,
			"heat_spoiled": is_hot,
			"thermal_curve_dc": [354] if is_hot else [123],
		}

	# Deduct racking upkeep & consume harvest must + toasted oak barriques (0 cp drift!)
	if upkeep_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - upkeep_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + upkeep_cp
		vendor_sink_cp += upkeep_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -upkeep_cp)

	hrec["casks_unracked"] = int(hrec["casks_unracked"]) - rack_casks
	brec["casks_available"] = int(brec["casks_available"]) - rack_casks

	current_tick += 360
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var cellar_lot_id := _alloc_cellar_lot_id(player_slot, harvest_id)
	var peak_wine_dc := int(probe["peak_wine_dc"])
	var heat_spoiled := bool(probe.get("heat_spoiled", false)) or peak_wine_dc >= CELLAR_HEAT_SPOIL_DC

	var vintage_grade := String(hrec["vintage_grade"])
	var oak_bonus_bp := int(brec["oak_complexity_bp"])
	var base_bouquet_bp := int(hrec["bouquet_bp"])
	var young_unit_val_cp := (BASE_CASK_VALUE_CP * clampi(int(app["wine_index_bp"]), 8800, 15000)) / BPS_MAX
	young_unit_val_cp = (young_unit_val_cp * clampi((base_bouquet_bp + oak_bonus_bp), 3500, 36000)) / BPS_MAX

	var age_mult_bp := YEAR_VALUATION_CURVE_BP[clampi(aging_years, 0, 10)]
	var final_bouquet_bp := base_bouquet_bp + oak_bonus_bp + aging_years * 150
	var unit_value_cp := (young_unit_val_cp * age_mult_bp) / BPS_MAX
	var status := "aged_grand_cru" if (aging_years >= 10 and (vintage_grade == "comet_vintage_grand_cru" or vintage_grade == "noble_rot_botrytis")) else "aged_cellar_vintage"
	var ledger_item_id := 0
	var disp_name := ""

	if heat_spoiled:
		# Hot attic >= 32°C heat-cooks wine into sour `madeirized_vinegar_spoiled`!
		status = "madeirized_vinegar_spoiled"
		age_mult_bp = 1200
		final_bouquet_bp = 1500
		unit_value_cp = maxi(15, (young_unit_val_cp * age_mult_bp) / BPS_MAX)
		st["heat_spoiled_lots"] = int(st["heat_spoiled_lots"]) + 1
		var sp_msg := "MADEIRIZED VINEGAR SPOILED (%d.%d°C) at %s! Hot storage cooked %d barriques into sour vinegar — store Grand Cru strictly in 11-14°C vaulted stone cellars!" % [
			peak_wine_dc / 10, absi(peak_wine_dc % 10), String(app["clos_name"]), rack_casks
		]
		_push_vit_notice(player_slot, "event.ThreatEscalated", c_sid, sp_msg, 0.90, true)
		_push_vit_notice(player_slot, "event.FeastSickness", c_sid, sp_msg, 0.88, false)
		_record_hazard(player_slot, app_id, "madeirized_vinegar_spoiled", peak_wine_dc, sp_msg)
	elif bool(hrec["is_sour_rot"]):
		status = "sour_grey_rot_cask"
		age_mult_bp = 4500
		unit_value_cp = maxi(25, (young_unit_val_cp * age_mult_bp) / BPS_MAX)
	else:
		# Cool vaulted 11..14°C aging succeeds -> mint promoted $i64 ItemLedger 10-Year Grand Cru Barrique!
		var year_lbl := "%d-Year" % aging_years
		if aging_years >= 10 and vintage_grade == "comet_vintage_grand_cru":
			disp_name = "10-Year Comet Grand Cru Barrique — %s (%s)" % [String(app["clos_name"]), String(hrec["comet_name"])]
		elif aging_years >= 10:
			disp_name = "10-Year Grand Cru Barrique — %s" % String(app["clos_name"])
		else:
			disp_name = "%s Cellar Barrique — %s" % [year_lbl, String(app["clos_name"])]

		ledger_item_id = _mint_promoted_viticulture_item(
			eff_ledger,
			player_slot,
			"grand_cru_barrique_10yr" if aging_years >= 10 else "grand_cru_barrique",
			disp_name,
			{
				"cellar_lot_hex": RealmRng.to_hex64(cellar_lot_id),
				"appellation": String(app["clos_name"]),
				"terroir_kind": String(app["terroir_kind"]),
				"vintage_grade": vintage_grade,
				"vintage_year": int(hrec["vintage_year"]),
				"aging_years": aging_years,
				"cellar_temp_dc": peak_wine_dc,
				"bouquet_bp": final_bouquet_bp,
				"oak_complexity_bp": oak_bonus_bp,
				"age_mult_bp": age_mult_bp,
				"appraisal_cp": unit_value_cp * rack_casks,
				"category": "grand_cru_vintage",
				"quality": mini(255, 190 + aging_years * 6),
				"tags": ["viticulture", "grand_cru", "barrique", vintage_grade, String(app["terroir_kind"])],
				"uses": ["estate_auction", "en_primeur_future", "abbey_cellar", "diplomatic_banquet"],
				"doc": "%s aged %d years at %d.%d°C in medium-toasted oak barrique (%d bp bouquet, %dx cellar valuation)." % [
					disp_name, aging_years, peak_wine_dc / 10, absi(peak_wine_dc % 10), final_bouquet_bp, age_mult_bp / 10000
				],
				"value": float(unit_value_cp * rack_casks),
			},
			"grand_cru_barrique_aged",
			String(app["settlement_name"]),
			24.0 * float(rack_casks),
			28.0 * float(rack_casks)
		)
		if ledger_item_id > 0:
			(st["grand_cru_ledger_item_ids"] as Array).append(ledger_item_id)
		st["grand_cru_prestige"] = int(st["grand_cru_prestige"]) + aging_years * 4
		_push_vit_notice(player_slot, "event.Crafted", c_sid,
			"Cellared %s (%d casks @ %d.%d°C): valuation %d cp/cask (%d.%02dx aging curve)!" % [
				disp_name, rack_casks, peak_wine_dc / 10, absi(peak_wine_dc % 10),
				unit_value_cp, age_mult_bp / 10000, (age_mult_bp % 10000) / 100
			], 0.80, false)

	var lrec := {
		"cellar_lot_id": cellar_lot_id,
		"harvest_id": harvest_id,
		"barrique_id": barrique_id,
		"appellation_id": app_id,
		"clos_name": String(app["clos_name"]),
		"terroir_kind": String(app["terroir_kind"]),
		"owner_slot": player_slot,
		"vintage_grade": vintage_grade,
		"vintage_year": int(hrec["vintage_year"]),
		"comet_name": String(hrec["comet_name"]),
		"casks_total": rack_casks,
		"casks_remaining": rack_casks,
		"aging_years": aging_years,
		"storage_mode": mode,
		"cellar_temp_dc": peak_wine_dc,
		"heat_spoiled": heat_spoiled,
		"adulterated_lead": false,
		"purity_sealed": false,
		"status": status,
		"young_unit_value_cp": young_unit_val_cp,
		"age_mult_bp": age_mult_bp,
		"unit_value_cp": unit_value_cp,
		"bouquet_bp": final_bouquet_bp,
		"oak_complexity_bp": oak_bonus_bp,
		"ledger_item_id": ledger_item_id,
		"display_name": disp_name if disp_name != "" else ("%s (%s)" % [String(app["clos_name"]), status]),
		"upkeep_cp": upkeep_cp,
		"aged_tick": current_tick,
	}
	cellar_lots[cellar_lot_id] = lrec
	(st["cellar_lot_ids"] as Array).append(cellar_lot_id)

	_log_command(player_slot, &"viticulture_age_cellar_vintage", app_id,
		"Aged lot (%s, %dy @ %d.%d°C): mult=%d bp, val=%d cp/cask" % [
			status, aging_years, peak_wine_dc / 10, absi(peak_wine_dc % 10), age_mult_bp, unit_value_cp
		])
	return {
		"ok": true,
		"cellar_lot_id": cellar_lot_id,
		"status": status,
		"heat_spoiled": heat_spoiled,
		"hazard": "madeirized_vinegar_spoiled" if heat_spoiled else "",
		"aging_years": aging_years,
		"cellar_temp_dc": peak_wine_dc,
		"young_unit_value_cp": young_unit_val_cp,
		"age_mult_bp": age_mult_bp,
		"unit_value_cp": unit_value_cp,
		"bouquet_bp": final_bouquet_bp,
		"oak_complexity_bp": oak_bonus_bp,
		"casks_remaining": rack_casks,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"display_name": String(lrec["display_name"]),
		"matter_probe": probe,
		"cellar_lot": lrec.duplicate(true),
	}


# ===================================================================== 6. En Primeur Futures, Live MarketAuctionSim Estate Cellars, Spiced Hippocras & Abbey/Culinary Bridges

@warning_ignore("integer_division")
func trade_or_bottle(
	player_slot: int,
	cellar_lot_id: int,
	trade_action: String,
	cask_units: int,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not cellar_lots.has(cellar_lot_id):
		return {"ok": false, "error": "unknown_cellar_lot"}
	if cask_units <= 0:
		return {"ok": false, "error": "invalid_cask_units"}

	var act := trade_action.strip_edges().to_lower()
	if act != "bottle_hippocras" and act != "sell_en_primeur_future" and act != "consign_estate_auction" and act != "supply_abbey_or_banquet":
		return {"ok": false, "error": "unknown_trade_action:%s" % act}

	var lrec: Dictionary = cellar_lots[cellar_lot_id]
	if int(lrec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "ownership_mismatch"}
	if bool(lrec["heat_spoiled"]) or String(lrec["status"]) == "madeirized_vinegar_spoiled" or String(lrec["status"]) == "adulterated_wine_seized" or bool(lrec["adulterated_lead"]):
		return {"ok": false, "error": "spoiled_or_seized_vintage_rejected", "status": String(lrec["status"])}
	if int(lrec["casks_remaining"]) < cask_units:
		return {"ok": false, "error": "insufficient_cellar_casks", "available": int(lrec["casks_remaining"]), "requested": cask_units}

	var app_id := int(lrec["appellation_id"])
	var app: Dictionary = appellations[app_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(app["chronicle_settlement_id"])

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Action A: Infuse & Seal Promoted `$i64` Spiced Hippocras Amphorae!
	if act == "bottle_hippocras":
		var amphorae := cask_units * 3
		var spice_cost_cp := amphorae * HIPPOCRAS_SPICE_CP_PER_AMPHORA
		if int(st["coin_cp"]) < spice_cost_cp:
			return {"ok": false, "error": "insufficient_coin_for_hippocras_spices", "required_cp": spice_cost_cp}
		st["coin_cp"] = int(st["coin_cp"]) - spice_cost_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + spice_cost_cp
		vendor_sink_cp += spice_cost_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -spice_cost_cp)
		lrec["casks_remaining"] = int(lrec["casks_remaining"]) - cask_units

		var hip_id := _alloc_hippocras_id(player_slot, cellar_lot_id)
		var hip_val_cp := (BASE_HIPPOCRAS_VALUE_CP * amphorae * clampi(int(lrec["age_mult_bp"]), 10000, 30000)) / (BPS_MAX * 2)
		var disp := "Spiced Hippocras Amphora (%d Wax-Sealed Amphorae — %s)" % [amphorae, String(app["clos_name"])]
		var iid := _mint_promoted_viticulture_item(
			eff_ledger,
			player_slot,
			"spiced_hippocras_amphora",
			disp,
			{
				"hippocras_id_hex": RealmRng.to_hex64(hip_id),
				"amphorae_count": amphorae,
				"source_vintage": String(lrec["vintage_grade"]),
				"bouquet_bp": int(lrec["bouquet_bp"]) + 600,
				"spices": ["cinnamon", "ginger", "galangal", "wildflower_honey"],
				"category": "spiced_hippocras",
				"quality": 236,
				"tags": ["viticulture", "hippocras", "spiced_wine", "banquet_elixir"],
				"uses": ["diplomatic_banquet", "abbey_hospitality", "winter_warmth"],
				"doc": "Wax-sealed terracotta amphorae of Spiced Hippocras infused with cinnamon, ginger & honey from %s." % String(app["clos_name"]),
				"value": float(hip_val_cp),
			},
			"spiced_hippocras_bottled",
			String(app["settlement_name"]),
			4.5 * float(amphorae),
			3.5 * float(amphorae)
		)
		if iid > 0:
			(st["hippocras_ledger_item_ids"] as Array).append(iid)
		var hbatch := {
			"hippocras_id": hip_id,
			"cellar_lot_id": cellar_lot_id,
			"owner_slot": player_slot,
			"amphorae_count": amphorae,
			"spice_cost_cp": spice_cost_cp,
			"assessed_value_cp": hip_val_cp,
			"ledger_item_id": iid,
			"display_name": disp,
			"bottled_tick": current_tick,
		}
		hippocras_lots[hip_id] = hbatch
		(st["hippocras_ids"] as Array).append(hip_id)

		# Live CulinaryBrewingSim pantry synergy!
		if culinary_sim != null and culinary_sim.has_slot(player_slot):
			culinary_sim.stock_pantry(player_slot, {"sweet_fruit": amphorae, "honey": cask_units, "myrrh_resin": cask_units})

		_push_vit_notice(player_slot, "event.Crafted", c_sid,
			"Bottled %s (spices %d cp, appraised %d cp)!" % [disp, spice_cost_cp, hip_val_cp], 0.76, false)
		_log_command(player_slot, &"viticulture_trade_or_bottle", app_id,
			"Bottled %d Spiced Hippocras Amphorae (cost=%d cp)" % [amphorae, spice_cost_cp])
		return {
			"ok": true,
			"trade_action": act,
			"hippocras_id": hip_id,
			"amphorae_count": amphorae,
			"spice_cost_cp": spice_cost_cp,
			"assessed_value_cp": hip_val_cp,
			"ledger_item_id": iid,
			"promoted": iid > 0,
			"display_name": disp,
		}

	# Action B/C/D: En Primeur Cask Futures, Live MarketAuctionSim Estate Auction Consignment, or Abbey/Banquet Supply!
	var unit_cp := int(lrec["unit_value_cp"])
	var premium_bp := 11500 if act == "sell_en_primeur_future" else (12500 if act == "consign_estate_auction" else 11200)
	if String(lrec["vintage_grade"]) == "comet_vintage_grand_cru" and int(lrec["aging_years"]) >= 10:
		premium_bp += 1000

	var gross_cp := (unit_cp * cask_units * premium_bp) / BPS_MAX
	var market_lot_id := 0
	var market_hammer_cp := 0
	var market_bridged := false
	var abbey_bridged := false
	var culinary_bridged := false

	# Real Live MarketAuctionSim Estate Auction Consignment Bridge when consigning promoted $i64 Grand Cru Barrique!
	if act == "consign_estate_auction" and market_auction_sim != null and eff_ledger != null:
		var l_iid := int(lrec["ledger_item_id"])
		if l_iid > 0 and market_auction_sim.is_slot_active(player_slot) and eff_ledger.get_item(player_slot, l_iid) != null:
			var m_sids := market_auction_sim.list_settlement_ids()
			if not m_sids.is_empty():
				var auc_open := market_auction_sim.open_estate_auction(m_sids[0], "Grand Cru Vintage Cellar Sale — %s" % String(app["clos_name"]), 2)
				if bool(auc_open.get("ok", false)):
					var reserve_cp := maxi(80, (unit_cp * cask_units * 8000) / BPS_MAX)
					var cons := market_auction_sim.consign_ledger_item(player_slot, int(auc_open["auction_id"]), l_iid, reserve_cp, "english")
					if bool(cons.get("ok", false)):
						market_lot_id = int(cons["lot_id"])
						market_auction_sim.run_npc_bidding_round(market_lot_id, 4)
						var setl := market_auction_sim.settle_lot(market_lot_id, player_slot)
						if bool(setl.get("ok", false)) and int(setl.get("hammer_cp", 0)) > 0:
							market_hammer_cp = int(setl["hammer_cp"])
							gross_cp = maxi(gross_cp, market_hammer_cp)
							market_bridged = true

	# Real Live MonasticAbbeySim & CulinaryBrewingSim Hospitality Bridge!
	if act == "supply_abbey_or_banquet":
		if abbey_sim != null:
			var aids := abbey_sim.list_abbey_ids()
			if not aids.is_empty():
				var ab: Dictionary = abbey_sim.abbeys[aids[0]]
				ab["brewhouse_vintages_ready"] = int(ab.get("brewhouse_vintages_ready", 0)) + cask_units
				ab["piety_bp"] = mini(10000, int(ab.get("piety_bp", 6000)) + 250 * cask_units)
				abbey_bridged = true
		if culinary_sim != null and culinary_sim.has_slot(player_slot):
			culinary_sim.stock_pantry(player_slot, {"sweet_fruit": cask_units * 3, "honey": cask_units * 2, "myrrh_resin": cask_units})
			culinary_bridged = true

	var guild_fee_cp := (gross_cp * GUILD_BROKERAGE_RATE_BP) / BPS_MAX
	var net_owner_cp := gross_cp - guild_fee_cp

	lrec["casks_remaining"] = int(lrec["casks_remaining"]) - cask_units
	st["coin_cp"] = int(st["coin_cp"]) + net_owner_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_owner_cp
	st["guild_fees_paid_cp"] = int(st["guild_fees_paid_cp"]) + guild_fee_cp
	st["vintners_guild_standing"] = mini(250, int(st["vintners_guild_standing"]) + 12)
	guild_treasury_cp += guild_fee_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, net_owner_cp)

	var future_id := _alloc_future_id(player_slot, cellar_lot_id)
	var frec := {
		"future_id": future_id,
		"cellar_lot_id": cellar_lot_id,
		"appellation_id": app_id,
		"clos_name": String(app["clos_name"]),
		"owner_slot": player_slot,
		"trade_action": act,
		"vintage_grade": String(lrec["vintage_grade"]),
		"aging_years": int(lrec["aging_years"]),
		"cask_units": cask_units,
		"gross_revenue_cp": gross_cp,
		"guild_fee_cp": guild_fee_cp,
		"net_owner_cp": net_owner_cp,
		"market_bridged": market_bridged,
		"market_lot_id": market_lot_id,
		"market_hammer_cp": market_hammer_cp,
		"abbey_bridged": abbey_bridged,
		"culinary_bridged": culinary_bridged,
		"settled_tick": current_tick,
	}
	en_primeur_futures[future_id] = frec
	(st["future_ids"] as Array).append(future_id)

	_push_vit_notice(player_slot, "deed.Trade", c_sid,
		"Settled %s (%d casks of %s, %dy): gross %d cp, guild brokerage %d cp, net +%d cp!" % [
			act, cask_units, String(lrec["clos_name"]), int(lrec["aging_years"]), gross_cp, guild_fee_cp, net_owner_cp
		], 0.84, false)
	_log_command(player_slot, &"viticulture_trade_or_bottle", app_id,
		"Trade %s (%d casks): gross=%d cp, fee=%d cp, net=%d cp" % [act, cask_units, gross_cp, guild_fee_cp, net_owner_cp])
	return {
		"ok": true,
		"future_id": future_id,
		"trade_action": act,
		"cask_units": cask_units,
		"gross_revenue_cp": gross_cp,
		"guild_fee_cp": guild_fee_cp,
		"net_owner_cp": net_owner_cp,
		"market_bridged": market_bridged,
		"market_lot_id": market_lot_id,
		"market_hammer_cp": market_hammer_cp,
		"abbey_bridged": abbey_bridged,
		"culinary_bridged": culinary_bridged,
		"record": frec.duplicate(true),
	}


# ===================================================================== 7. Lead-Sugar (`sugar_of_lead`) Wine Adulteration Fraud, Sulfur-Reagent Audit, Public Staving & `FullNeedsDiseaseSim`

@warning_ignore("integer_division")
func adulterate_or_assay(
	player_slot: int,
	cellar_lot_id: int,
	additive_kind: String,
	run_guild_assay: bool,
	p_trial: TrialSim = null,
	p_needs: FullNeedsDiseaseSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not cellar_lots.has(cellar_lot_id):
		return {"ok": false, "error": "unknown_cellar_lot"}

	var add_k := additive_kind.strip_edges().to_lower()
	if add_k != "pure_honey_spice" and add_k != "sugar_of_lead":
		return {"ok": false, "error": "unknown_additive_kind:%s" % add_k}

	var lrec: Dictionary = cellar_lots[cellar_lot_id]
	if int(lrec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "ownership_mismatch"}
	if int(lrec["casks_remaining"]) <= 0:
		return {"ok": false, "error": "no_casks_remaining"}

	var app_id := int(lrec["appellation_id"])
	var app: Dictionary = appellations[app_id]
	var st: Dictionary = slots[player_slot]
	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_needs := p_needs if p_needs != null else needs_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(app["chronicle_settlement_id"])

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var audit_id := _alloc_audit_id(player_slot, cellar_lot_id)

	# LAWFUL PATH: Pure Honey & Spice Clarification + Vintners' Guild Sulfur-Reagent Purity Assay!
	if add_k == "pure_honey_spice":
		lrec["purity_sealed"] = true
		st["pure_assays_passed"] = int(st["pure_assays_passed"]) + 1
		st["vintners_guild_standing"] = mini(250, int(st["vintners_guild_standing"]) + 8)
		var needs_clean: Dictionary = {}
		if eff_needs != null:
			eff_needs.register_slot(player_slot)
			var nb := eff_needs.state_of(player_slot)
			var buff := {
				"id": "grand_cru_vintage_elixir",
				"label": "Pure Grand Cru & Spiced Hippocras Draft",
				"stamina_bonus": 0.18,
				"warmth_bonus": 0.24,
				"remaining_hours": 8.0,
			}
			var em := eff_needs.eat_meal(player_slot, 28.0, false, buff, current_tick, c_sid)
			eff_needs.drink_water(player_slot, 34.0, true, current_tick, c_sid)
			eff_needs.tick_hours(player_slot, 0.0, {"tick": current_tick, "settlement_id": c_sid})
			var na := eff_needs.state_of(player_slot)
			needs_clean = {
				"thirst_before": float(nb["thirst"]),
				"thirst_after": float(na["thirst"]),
				"cooked_buffs_count": (na["cooked_buffs"] as Array).size(),
				"toxin_sickness": bool(em.get("food_sickness", false)),
				"active_diseases": (na["diseases"] as Dictionary).keys(),
			}
		adulteration_docket.append({
			"audit_id": audit_id,
			"tick": current_tick,
			"year": current_year,
			"player_slot": player_slot,
			"cellar_lot_id": cellar_lot_id,
			"clos_name": String(app["clos_name"]),
			"additive_kind": add_k,
			"reagent_result": "clear_amber_pure",
			"sulfide_precipitate": false,
			"lead_ppm": 0,
			"verdict": "assay_passed_pure",
			"casks_staved": 0,
			"fine_cp": 0,
		})
		_push_vit_notice(player_slot, "event.LicenceIssued", c_sid,
			"VINTNERS' GUILD PURITY SEAL: Sulfur-reagent test clear (0 ppm lead) on %s!" % String(app["clos_name"]), 0.72, false)
		_log_command(player_slot, &"viticulture_adulterate_or_assay", app_id,
			"Guild sulfur-reagent assay PASSED (0 ppm lead, pure honey/spice)")
		return {
			"ok": true,
			"audit_id": audit_id,
			"verdict": "assay_passed_pure",
			"sulfide_precipitate": false,
			"lead_ppm": 0,
			"purity_sealed": true,
			"needs": needs_clean,
		}

	# FRAUDULENT PATH: Doctoring sour/spoiled wine with toxic `sugar_of_lead` (Lead Acetate)!
	lrec["adulterated_lead"] = true
	var casks_caught := int(lrec["casks_remaining"])

	# Live FullNeedsDiseaseSim toxin exposure guard on sampling toxic lead-acetate wine!
	var needs_toxin: Dictionary = {}
	if eff_needs != null:
		eff_needs.register_slot(player_slot)
		var nb := eff_needs.state_of(player_slot)
		var dm := eff_needs.drink_water(player_slot, 10.0, false, current_tick, c_sid)
		var em := eff_needs.eat_meal(player_slot, 4.0, true, {}, current_tick, c_sid)
		var sick := bool(dm.get("water_sickness", false)) or bool(em.get("food_sickness", false))
		if not sick and eff_needs.mode == FullNeedsDiseaseSim.MODE_FULL:
			var ex := eff_needs.expose_slot(player_slot, "swamp_ague", 1.0, current_tick + 19, c_sid)
			sick = bool(ex.get("contracted", false)) or (eff_needs.state_of(player_slot)["diseases"] as Dictionary).has("swamp_ague")
		eff_needs.tick_hours(player_slot, 0.0, {"tick": current_tick, "settlement_id": c_sid})
		var na := eff_needs.state_of(player_slot)
		needs_toxin = {
			"thirst_before": float(nb["thirst"]),
			"thirst_after": float(na["thirst"]),
			"toxin_sickness": sick,
			"lead_poisoning": true,
			"active_diseases": (na["diseases"] as Dictionary).keys(),
		}
		st["lead_poisoning_incidents"] = int(st["lead_poisoning_incidents"]) + 1

	if not run_guild_assay:
		lrec["status"] = "adulterated_lead_uninspected"
		return {
			"ok": true,
			"audit_id": audit_id,
			"verdict": "adulterated_uninspected",
			"adulterated_lead": true,
			"lead_ppm": 480,
			"needs": needs_toxin,
		}

	# VINTNERS' GUILD SULFUR-REAGENT ASSAY (`Liquor Probatorius`) TURNS PITCH BLACK -> `adulterated_wine_seized`!
	# Public barrel-staving in the town square + TrialSim Poisoning fine + NoticeFeed public scandal!
	lrec["casks_remaining"] = 0
	lrec["status"] = "adulterated_wine_seized"
	var fine_cp := LEAD_ADULTERATION_FINE_CP
	var paid_now := mini(int(st["coin_cp"]), fine_cp)
	var unpaid := fine_cp - paid_now
	if paid_now > 0:
		st["coin_cp"] = int(st["coin_cp"]) - paid_now
		st["adulteration_fines_paid_cp"] = int(st["adulteration_fines_paid_cp"]) + paid_now
		guild_treasury_cp += paid_now
		_sync_ledger_coin_delta(eff_ledger, player_slot, -paid_now)
	if unpaid > 0:
		st["adulteration_bounty_owed_cp"] = int(st["adulteration_bounty_owed_cp"]) + unpaid

	st["adulteration_seizures"] = int(st["adulteration_seizures"]) + 1
	st["casks_staved_total"] = int(st["casks_staved_total"]) + casks_caught
	st["vintners_guild_standing"] = maxi(0, int(st["vintners_guild_standing"]) - 60)
	app["seizures_count"] = int(app["seizures_count"]) + 1

	var trial_crime_id := 0
	if eff_trial != null:
		eff_trial.ensure_slot(player_slot, maxi(0, int(st["coin_cp"])), 0)
		var trec := eff_trial.record_crime(player_slot, {
			"deed_kind": "Poisoning",
			"subtype": "adulterated_wine_seized",
			"faction_id": "crown_watch",
			"hops": 0,
			"confidence": 255,
			"bounty_delta": fine_cp,
			"tick": current_tick,
			"traced": true,
			"witness_ids": [c_sid * 10 + 7, c_sid * 10 + 8],
		})
		if bool(trec.get("ok", false)):
			trial_crime_id = int((trec["crime"] as Dictionary).get("crime_id", 0))

	var sc_msg := "ADULTERATED WINE SEIZED & PUBLIC BARREL-STAVING (%s): Guild sulfur-reagent test turned pitch black (480 ppm Sugar of Lead)! %d casks publicly staved in the town square & %d cp poisoning fine levied!" % [
		String(app["clos_name"]), casks_caught, fine_cp
	]
	_push_vit_notice(player_slot, "event.Riot", c_sid, sc_msg, 0.98, true)
	_push_vit_notice(player_slot, "event.Seizure", c_sid, sc_msg, 0.96, false)
	_push_vit_notice(player_slot, "event.FeastSickness", c_sid, sc_msg, 0.95, false)
	_push_vit_notice(player_slot, "event.BountyPosted", c_sid, sc_msg, 0.92, false)
	_record_hazard(player_slot, app_id, "adulterated_wine_seized", 480, sc_msg)

	adulteration_docket.append({
		"audit_id": audit_id,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"cellar_lot_id": cellar_lot_id,
		"clos_name": String(app["clos_name"]),
		"additive_kind": "sugar_of_lead",
		"reagent_result": "black_lead_sulfide_precipitate",
		"sulfide_precipitate": true,
		"lead_ppm": 480,
		"verdict": "adulterated_wine_seized",
		"public_barrel_staving": true,
		"casks_staved": casks_caught,
		"fine_cp": fine_cp,
		"paid_cp": paid_now,
		"trial_crime_id": trial_crime_id,
	})
	_log_command(player_slot, &"viticulture_adulterate_or_assay", app_id,
		"ADULTERATED WINE SEIZED (sugar_of_lead): staved=%d casks, fine=%d cp, crime=%d" % [casks_caught, fine_cp, trial_crime_id])
	return {
		"ok": false,
		"error": "adulterated_wine_seized",
		"audit_id": audit_id,
		"sulfide_precipitate": true,
		"lead_ppm": 480,
		"public_barrel_staving": true,
		"casks_staved": casks_caught,
		"fine_cp": fine_cp,
		"paid_cp": paid_now,
		"trial_crime_id": trial_crime_id,
		"needs": needs_toxin,
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_viticulture_item(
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


func _push_vit_notice(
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


func _record_hazard(player_slot: int, app_id: int, kind: String, metric: int, summary: String) -> void:
	hazard_log.append({
		"seq": hazard_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"appellation_id": app_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, app_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"appellation_id": app_id,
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
		"next_appellation_seq": next_appellation_seq,
		"next_harvest_seq": next_harvest_seq,
		"next_barrique_seq": next_barrique_seq,
		"next_cellar_lot_seq": next_cellar_lot_seq,
		"next_future_seq": next_future_seq,
		"next_hippocras_seq": next_hippocras_seq,
		"next_audit_seq": next_audit_seq,
		"next_event_seq": next_event_seq,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"appellation_order": appellation_order.duplicate(),
		"appellations": _export_hex_table(appellations),
		"harvests": _export_hex_table(harvests),
		"barrique_batches": _export_hex_table(barrique_batches),
		"cellar_lots": _export_hex_table(cellar_lots),
		"en_primeur_futures": _export_hex_table(en_primeur_futures),
		"hippocras_lots": _export_hex_table(hippocras_lots),
		"slots": sl_out,
		"adulteration_docket": adulteration_docket.duplicate(true),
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

	var r_ap := _import_hex_table(snap.get("appellations", {}), "appellation_id", "appellations")
	if not bool(r_ap["ok"]):
		return r_ap
	var r_hv := _import_hex_table(snap.get("harvests", {}), "harvest_id", "harvests")
	if not bool(r_hv["ok"]):
		return r_hv
	var r_bq := _import_hex_table(snap.get("barrique_batches", {}), "barrique_id", "barrique_batches")
	if not bool(r_bq["ok"]):
		return r_bq
	var r_cl := _import_hex_table(snap.get("cellar_lots", {}), "cellar_lot_id", "cellar_lots")
	if not bool(r_cl["ok"]):
		return r_cl
	var r_ft := _import_hex_table(snap.get("en_primeur_futures", {}), "future_id", "en_primeur_futures")
	if not bool(r_ft["ok"]):
		return r_ft
	var r_hp := _import_hex_table(snap.get("hippocras_lots", {}), "hippocras_id", "hippocras_lots")
	if not bool(r_hp["ok"]):
		return r_hp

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
	next_appellation_seq = int(snap.get("next_appellation_seq", 1))
	next_harvest_seq = int(snap.get("next_harvest_seq", 1))
	next_barrique_seq = int(snap.get("next_barrique_seq", 1))
	next_cellar_lot_seq = int(snap.get("next_cellar_lot_seq", 1))
	next_future_seq = int(snap.get("next_future_seq", 1))
	next_hippocras_seq = int(snap.get("next_hippocras_seq", 1))
	next_audit_seq = int(snap.get("next_audit_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	guild_treasury_cp = int(snap.get("guild_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	appellation_order.clear()
	for av in (snap.get("appellation_order", []) as Array):
		appellation_order.append(int(av))

	appellations = r_ap["table"]
	harvests = r_hv["table"]
	barrique_batches = r_bq["table"]
	cellar_lots = r_cl["table"]
	en_primeur_futures = r_ft["table"]
	hippocras_lots = r_hp["table"]
	slots = new_slots

	adulteration_docket.clear()
	for dv in (snap.get("adulteration_docket", []) as Array):
		if dv is Dictionary:
			adulteration_docket.append((dv as Dictionary).duplicate(true))

	hazard_log.clear()
	for hv in (snap.get("hazard_log", []) as Array):
		if hv is Dictionary:
			hazard_log.append((hv as Dictionary).duplicate(true))

	command_history.clear()
	for cmv in (snap.get("command_history", []) as Array):
		if cmv is Dictionary:
			command_history.append((cmv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs ViticultureSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot vintner purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "viticulture_vineyards_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("viticulture_vineyards_v1"),
		"game_build": "realmgdx-viticulture-vineyards-1",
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
			"format": "realm-viticulture-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into ViticultureSim (+ optional ItemLedger).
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

	var sim := ViticultureSim.new()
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
