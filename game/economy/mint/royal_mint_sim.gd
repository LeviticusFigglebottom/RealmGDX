class_name RoyalMintSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Royal Mint, Coinage Debasement, Trial of the Pyx,
## Counterfeiters & Gresham's Law Currency Exchange natively inside `game/economy/mint/`
## for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Multi-Realm Sovereign Currencies:
##       * Anchors distinct named sovereign currencies (`Imperial Silver Crown`, `Sovereign Gold Florin`,
##         `Marcher Silver Groat`, `Hanseatic Trade Thaler`, `Duchy Silver Penny`) directly to live
##         Chronicle realms & capital settlements with real metallic fineness (`fineness_bp` in 0..10000),
##         statutory coin weight (`mg`), circulation split (`good_coin_supply` vs `bad_coin_supply`),
##         Crown seigniorage rate (`seigniorage_bp`), credit rating & live FX rates (`fx_rate_bp`)!
##   - Live `MiningFoundrySim` Crown Silver Bullion Pipeline:
##       * Consumes raw `crown_silver_ingot` bullion from `MiningFoundrySim` (or market bullion bars)
##         into the Royal Mint dies, striking sovereign coinage with exact Crown seigniorage (`0 cp`
##         conservation drift!), sealing Pyx sample coins & engraving promoted `$i64` **Royal Coining Dies**.
##   - Coinage Debasement, Gresham's Law & Live Inflation Coupling (`M8EconomySiege` & `MarketAuctionSim`):
##       * Debasing a realm's coinage (`9250 -> 5500 bp`) yields a one-time Crown Treasury seigniorage
##         windfall, THEN triggers **Gresham's Law**: pure sterling coins vanish into private hoards
##         (`good_coin_hoarded_bp >= 7500 bp`) while bad debased coin floods markets (`bad_coin_circulation_bp`),
##         driving a sharp domestic inflation surge (`price_index_bp >= +55%`, pushed live into
##         `M8EconomySiege` & `MarketAuctionSim`!) and crashing that realm's foreign FX rate (`<= -38%`)!
##       * Cleanly reversible ONLY via a costly **Great Recoinage Reform** recalling bad coin and
##         restoring statutory fineness, domestic price stability & foreign FX parity!
##   - Live C++ `MatterSim` Annual Trial of the Pyx Cupellation Fire-Assay (`>= 980°C`):
##       * Pulls sealed sample coins from the locked Pyx chest and cupellates them in a live 3D C++
##         `MatterSim` bone-ash cupel muffle furnace (`>= 980.0°C` / `>= 9800 dc`; cold furnaces `< 900°C`
##         cleanly rejected with `cupel_furnace_too_cold`!).
##       * Within `<= 40 bp` Royal Remedy -> `pyx_passed` (AAA Sovereign Credit + promotes `$i64`
##         `ItemLedger` **Pyx-Assayed Sovereign Bullion Bar**!).
##       * Short fineness -> `pyx_failed_debased` (`pyx_failed_master_indicted` + live `TrialSim`
##         Exchequer indictment + `NoticeFeed` scandal!).
##   - Cellar Coin-Clipping & Lead-Core Counterfeiting vs Cambist's Touchstone & Hydrostatic Balance:
##       * Shearing silver edges (`clip_edges`) or casting silver-washed lead planchets (`lead_core_counterfeit`)
##         gets caught immediately at the Cambist's Booth via Lydian touchstone streak & Archimedes
##         hydrostatic balance (`counterfeit_detected` -> coin confiscation + `TrialSim` High-Treason
##         Coining Warrant + `NoticeFeed` Hue-and-Cry!).
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation (`PlayerSlots` keyed, ZERO bleed!).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`
##     (`KNOB -> PSLT -> LDGR -> ECON -> END_`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`,
## ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-royal-mint/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Metallic Fineness, Mass & Remedy Fixed-Point Constants (`bp`, `mg`, `dc`, `cp`)
const STERLING_FINENESS_BP := 9250             # 92.50% Royal Sterling Silver standard
const FLORIN_FINENESS_BP := 9600               # 96.00% Sovereign Gold Florin standard
const GROAT_FINENESS_BP := 9000                # 90.00% Marcher Silver Groat standard
const PYX_REMEDY_TOLERANCE_BP := 40            # ±0.40% Royal Remedy of the Mint tolerance
const CROWN_WEIGHT_MG := 28000                 # 28.000 g statutory Imperial Silver Crown
const FLORIN_WEIGHT_MG := 3500                 # 3.500 g statutory Sovereign Gold Florin
const GROAT_WEIGHT_MG := 4200                  # 4.200 g statutory Marcher Silver Groat
const SILVER_SG_X100 := 1038                   # 10.38 g/cm³ sterling silver specific gravity (x100)
const LEAD_CORE_SG_X100 := 1124                # 11.24 g/cm³ lead-core counterfeit specific gravity (x100)
const CLIP_MASS_LOSS_BP := 1200                # 12.00% silver shaved off edges per clipped coin

## Live C++ MatterSim Cupellation Furnace Thresholds (deci-°C, 10 dc = 1.0°C)
const CUPEL_MIN_TEMP_DC := 9800                # >= 980.0°C required to oxidize Cu/Pb into bone-ash cupel!
const CUPEL_COLD_CEILING_DC := 9000            # < 900.0°C cold furnace cleanly rejected!

## Monetary Accounting & Penalty Constants (copper pence `cp`)
const BULLION_BAR_PRICE_CP := 180              # Market cost of one 100g raw Crown Silver bullion bar
const BASE_MINT_VALUE_PER_BAR_CP := 240        # Gross coinage value struck from one sterling bullion bar
const DEFAULT_SEIGNIORAGE_BP := 500            # 5.00% canonical Crown Mint seigniorage fee
const DIE_ENGRAVE_FEE_CP := 45                 # Master engraver fee for promoted $i64 Royal Coining Die
const RECOINAGE_SPONSOR_FEE_CP := 320          # Sponsor silver-recoinage fee
const RECOINAGE_CROWN_OUTLAY_CP := 280         # Crown treasury silver-buyback outlay during Great Recoinage
const PYX_INDICTMENT_FINE_CP := 360            # Exchequer fine & TrialSim bounty on failed Trial of the Pyx
const TREASON_COINING_FINE_CP := 420           # High-Treason fine & TrialSim bounty on counterfeit catch
const CAMBIST_BASE_SPREAD_BP := 200            # 2.00% standard moneychanger spread
const CAMBIST_AAA_SPREAD_BP := 80              # 0.80% tight spread for AAA Pyx-certified coinage
const CAMBIST_DEBASED_SURCHARGE_BP := 320      # +3.20% risk spread penalty on debased currencies

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const CURRENCY_ID_TAG := 0x61 << 56
const MINT_BATCH_ID_TAG := 0x62 << 56
const PYX_TRIAL_ID_TAG := 0x63 << 56
const BULLION_BAR_ID_TAG := 0x64 << 56
const COINING_DIE_ID_TAG := 0x65 << 56
const FX_TRADE_ID_TAG := 0x66 << 56
const COUNTERFEIT_CASE_ID_TAG := 0x67 << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const MINT_COMMANDS := [
	[&"mint_strike_coinage",  CommandOps.Route.SIM, ["currency_id", "bullion_bars", "target_fineness_bp", "mint_die_heirloom"]],
	[&"mint_debase_or_recoin",CommandOps.Route.SIM, ["currency_id", "action", "new_fineness_bp"]],
	[&"mint_trial_of_the_pyx",CommandOps.Route.SIM, ["currency_id", "furnace_stoked", "charcoal_units", "mint_bullion_bar"]],
	[&"cambist_exchange",     CommandOps.Route.SIM, ["from_currency_id", "to_currency_id", "amount_cp", "use_counterfeit"]],
	[&"mint_illicit_coining", CommandOps.Route.SIM, ["currency_id", "method", "coin_count"]],
]

const SOVEREIGN_CURRENCY_TEMPLATES: Array[Dictionary] = [
	{
		"code": "ISC",
		"coin_name": "Imperial Silver Crown",
		"metal": "silver",
		"statutory_fineness_bp": STERLING_FINENESS_BP,
		"coin_weight_mg": CROWN_WEIGHT_MG,
		"seigniorage_bp": 500,
		"base_supply": 4200,
	},
	{
		"code": "SGF",
		"coin_name": "Sovereign Gold Florin",
		"metal": "gold",
		"statutory_fineness_bp": FLORIN_FINENESS_BP,
		"coin_weight_mg": FLORIN_WEIGHT_MG,
		"seigniorage_bp": 450,
		"base_supply": 3600,
	},
	{
		"code": "MSG",
		"coin_name": "Marcher Silver Groat",
		"metal": "silver",
		"statutory_fineness_bp": GROAT_FINENESS_BP,
		"coin_weight_mg": GROAT_WEIGHT_MG,
		"seigniorage_bp": 550,
		"base_supply": 3400,
	},
	{
		"code": "HTT",
		"coin_name": "Hanseatic Trade Thaler",
		"metal": "silver",
		"statutory_fineness_bp": 9350,
		"coin_weight_mg": 29200,
		"seigniorage_bp": 400,
		"base_supply": 3100,
	},
	{
		"code": "DSP",
		"coin_name": "Duchy Silver Penny",
		"metal": "silver",
		"statutory_fineness_bp": 8800,
		"coin_weight_mg": 1450,
		"seigniorage_bp": 600,
		"base_supply": 2800,
	},
]

## Authoritative Pure-Integer Simulation State (ZERO floats!)
var world_seed: int = 8301
var current_tick: int = 1440
var current_year: int = 116
var current_day: int = 1

var next_currency_seq: int = 1
var next_batch_seq: int = 1
var next_pyx_seq: int = 1
var next_bar_seq: int = 1
var next_die_seq: int = 1
var next_fx_seq: int = 1
var next_case_seq: int = 1
var next_event_seq: int = 1

# Exact Zero-Drift Monetary Vaults & Conservation Counters (`cp`)
var initial_vaults_cp: int = 0
var crown_treasury_cp: int = 15000
var cambist_vault_cp: int = 40000
var bullion_market_vault_cp: int = 30000
var escrow_confiscated_cp: int = 0
var total_seigniorage_minted_cp: int = 0
var total_recoinage_retired_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"realm_count": 0,
	"currency_count": 0,
}

var currencies: Dictionary = {}              # int ($i64) currency_id -> Sovereign Currency Dictionary
var currency_order: Array[int] = []          # Ordered anchored currency IDs
var mint_batches: Dictionary = {}            # int ($i64) batch_id -> Coinage Strike Record
var pyx_trials: Dictionary = {}              # int ($i64) pyx_id -> Trial of the Pyx Assay Verdict Record
var assayed_bullion_bars: Dictionary = {}    # int ($i64) bar_id -> Promoted Pyx-Assayed Bullion Bar Record
var coining_dies: Dictionary = {}            # int ($i64) die_id -> Promoted Royal Coining Die Record
var fx_trades: Dictionary = {}               # int ($i64) fx_id -> Cambist Exchange Trade Record
var counterfeit_docket: Array[Dictionary] = []
var pyx_indictment_docket: Array[Dictionary] = []
var gresham_history: Array[Dictionary] = []  # Pure-int time-series of debasement, Gresham hoarding, inflation & recoinage!
var imported_mining_bullion_ids: Dictionary = {} # hex64 mining bullion_id -> true (prevents double import!)
var slots: Dictionary = {}                   # int player_slot -> Per-Slot Isolated Royal Mint & Cambist State
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References
var mining_sim: MiningFoundrySim = null
var m8_economy: M8EconomySiege = null
var market_auction: MarketAuctionSim = null
var trial_sim: TrialSim = null
var item_ledger: ItemLedger = null
var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 8301, p_tick: int = 1440, p_year: int = 116) -> void:
	var zzt := Time.get_ticks_usec()
	world_seed = p_world_seed
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _init:204")
	current_tick = maxi(0, p_tick)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _init:205")
	current_year = maxi(1, p_year)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _init:206")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _init:207")
	initial_vaults_cp = crown_treasury_cp + cambist_vault_cp + bullion_market_vault_cp + escrow_confiscated_cp
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _init:208")
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var zzt := Time.get_ticks_usec()
	var all_ok := true
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd ensure_commands_registered:213")
	for row: Array in MINT_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd ensure_commands_registered:216")
	return all_ok


# ===================================================================== Live Cross-System Attachments

func attach_mining_sim(sim: MiningFoundrySim) -> void:
	var zzt := Time.get_ticks_usec()
	mining_sim = sim


func attach_m8_economy(econ: M8EconomySiege) -> void:
	var zzt := Time.get_ticks_usec()
	m8_economy = econ


func attach_market_auction(auc: MarketAuctionSim) -> void:
	var zzt := Time.get_ticks_usec()
	market_auction = auc


func attach_trial_sim(sim: TrialSim) -> void:
	var zzt := Time.get_ticks_usec()
	trial_sim = sim


func attach_item_ledger(ledger: ItemLedger) -> void:
	var zzt := Time.get_ticks_usec()
	item_ledger = ledger


func attach_notice_feed(feed: NoticeFeed) -> void:
	var zzt := Time.get_ticks_usec()
	notice_feed = feed
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd attach_notice_feed:243")
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ===================================================================== Integer Helpers & Lossless $i64 Allocators

static func is_valid_slot(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return player_slot >= 0 and player_slot <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _sorted_int_keys:257")
	for k in d.keys():
		out.append(int(k))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _sorted_int_keys:259")
	out.sort()
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _sorted_int_keys:260")
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _sorted_str_keys:265")
	for k in d.keys():
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _sorted_str_keys:267")
	out.sort()
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _sorted_str_keys:268")
	return out


@warning_ignore("integer_division")
static func _mul_bp(amount: int, bp: int) -> int:
	var zzt := Time.get_ticks_usec()
	return (amount * bp) / BPS_MAX


func _alloc_id64(tag: int, ent: int, stream: int, seq: int) -> int:
	var zzt := Time.get_ticks_usec()
	var mix := RealmRng.draw_u64(world_seed, ent, stream, seq, current_tick)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_id64:278")
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_currency_id(realm_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var seq := next_currency_seq
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_currency_id:283")
	next_currency_seq += 1
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_currency_id:284")
	return _alloc_id64(CURRENCY_ID_TAG, realm_id ^ (seq * 4099), RealmRng.STREAM_ECO_PRICE, seq)


func _alloc_batch_id(slot_id: int, currency_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var seq := next_batch_seq
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_batch_id:289")
	next_batch_seq += 1
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_batch_id:290")
	return _alloc_id64(MINT_BATCH_ID_TAG, currency_id ^ (slot_id * 65537 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_pyx_id(slot_id: int, currency_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var seq := next_pyx_seq
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_pyx_id:295")
	next_pyx_seq += 1
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_pyx_id:296")
	return _alloc_id64(PYX_TRIAL_ID_TAG, currency_id ^ (slot_id * 131071 + seq), RealmRng.STREAM_POL_ADMIN, seq)


func _alloc_bar_id(slot_id: int, currency_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var seq := next_bar_seq
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_bar_id:301")
	next_bar_seq += 1
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_bar_id:302")
	return _alloc_id64(BULLION_BAR_ID_TAG, currency_id ^ (slot_id * 99991 + seq), RealmRng.STREAM_ECO_TRADE, seq)


func _alloc_die_id(slot_id: int, currency_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var seq := next_die_seq
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_die_id:307")
	next_die_seq += 1
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_die_id:308")
	return _alloc_id64(COINING_DIE_ID_TAG, currency_id ^ (slot_id * 262139 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_fx_id(slot_id: int, from_cid: int, to_cid: int) -> int:
	var zzt := Time.get_ticks_usec()
	var seq := next_fx_seq
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_fx_id:313")
	next_fx_seq += 1
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_fx_id:314")
	return _alloc_id64(FX_TRADE_ID_TAG, (from_cid ^ to_cid) ^ (slot_id * 524287 + seq), RealmRng.STREAM_ECO_TRADE, seq)


func _alloc_case_id(slot_id: int, currency_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var seq := next_case_seq
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_case_id:319")
	next_case_seq += 1
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _alloc_case_id:320")
	return _alloc_id64(COUNTERFEIT_CASE_ID_TAG, currency_id ^ (slot_id * 77713 + seq), RealmRng.STREAM_POL_JUSTICE, seq)


# ===================================================================== Player Slot Lifecycle & Zero-Drift Audit

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 3000,
	culture_id: String = "imperial"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Moneyer_%d" % player_slot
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
		"bullion_bars_stock": 2,
		"bullion_avg_fineness_bp": STERLING_FINENESS_BP,
		"charcoal_stock": 12,
		"foreign_holdings": {},            # hex64 currency_id -> int nominal face units
		"foreign_cost_basis_cp": {},       # hex64 currency_id -> int cp cost paid
		"fx_arbitrage_profit_cp": 0,
		"fx_trades_count": 0,
		"coins_struck_total": 0,
		"seigniorage_paid_cp": 0,
		"recoinage_paid_cp": 0,
		"pyx_passed_count": 0,
		"pyx_failed_count": 0,
		"pyx_indictments": 0,
		"clipped_coin_stock": 0,
		"clipped_silver_mg": 0,
		"counterfeit_coin_stock": 0,
		"counterfeit_busted_count": 0,
		"confiscated_coins_total": 0,
		"treason_fines_paid_cp": 0,
		"treason_bounty_owed_cp": 0,
		"wanted_for_coining": false,
		"bullion_bar_ids": [],             # Array[int] ($i64)
		"coining_die_ids": [],             # Array[int] ($i64)
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "name": clean_name}


func is_slot_active(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(player_slot):
		return {}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd get_slot_state:388")
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_currency(currency_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not currencies.has(currency_id):
		return {}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd get_currency:394")
	return (currencies[currency_id] as Dictionary).duplicate(true)


func get_currency_by_index(index: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if index < 0 or index >= currency_order.size():
		return {}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd get_currency_by_index:400")
	return get_currency(currency_order[index])


func list_currency_ids() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	return currency_order.duplicate()


## Verifies exact copper-pence conservation across ALL player slots + Crown Treasury + Cambist Vault
## + Bullion Market + Confiscated Escrow (`0 cp` accounting drift!).
func verify_accounting_balance() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sum_initial_slots := 0
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd verify_accounting_balance:411")
	var sum_current_slots := 0
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd verify_accounting_balance:412")
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial_slots += int(st["initial_coin_cp"])
		sum_current_slots += int(st["coin_cp"])
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd verify_accounting_balance:416")
	var current_total := sum_current_slots + crown_treasury_cp + cambist_vault_cp + bullion_market_vault_cp + escrow_confiscated_cp
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd verify_accounting_balance:417")
	var expected_total := initial_vaults_cp + sum_initial_slots + total_seigniorage_minted_cp - total_recoinage_retired_cp
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd verify_accounting_balance:418")
	var drift_cp := current_total - expected_total
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd verify_accounting_balance:419")
	return {
		"ok": drift_cp == 0,
		"drift_cp": drift_cp,
		"current_total_cp": current_total,
		"expected_total_cp": expected_total,
		"slot_coin_cp": sum_current_slots,
		"crown_treasury_cp": crown_treasury_cp,
		"cambist_vault_cp": cambist_vault_cp,
		"bullion_market_vault_cp": bullion_market_vault_cp,
		"escrow_confiscated_cp": escrow_confiscated_cp,
		"total_seigniorage_minted_cp": total_seigniorage_minted_cp,
		"total_recoinage_retired_cp": total_recoinage_retired_cp,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	p_ledger: ItemLedger = null,
	p_trial: TrialSim = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, p_ledger, p_trial)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	p_ledger: ItemLedger = null,
	p_trial: TrialSim = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_trial := p_trial if p_trial != null else trial_sim

	match op:
		&"mint_strike_coinage":
			return strike_coinage(
				player_slot,
				int(args["currency_id"]),
				int(args["bullion_bars"]),
				int(args["target_fineness_bp"]),
				bool(args["mint_die_heirloom"]),
				eff_ledger
			)
		&"mint_debase_or_recoin":
			return debase_or_recoin(
				player_slot,
				int(args["currency_id"]),
				String(args["action"]),
				int(args["new_fineness_bp"]),
				eff_ledger
			)
		&"mint_trial_of_the_pyx":
			return run_trial_of_the_pyx(
				player_slot,
				int(args["currency_id"]),
				bool(args["furnace_stoked"]),
				int(args["charcoal_units"]),
				bool(args["mint_bullion_bar"]),
				eff_ledger,
				eff_trial,
				bool(args.get("run_live_matter", true))
			)
		&"cambist_exchange":
			return cambist_exchange(
				player_slot,
				int(args["from_currency_id"]),
				int(args["to_currency_id"]),
				int(args["amount_cp"]),
				bool(args["use_counterfeit"]),
				eff_ledger,
				eff_trial
			)
		&"mint_illicit_coining":
			return perform_illicit_coining(
				player_slot,
				int(args["currency_id"]),
				String(args["method"]),
				int(args["coin_count"])
			)
		_:
			return {"ok": false, "error": "unknown_mint_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Sovereign Currency Binding

## Binds to a live C++ `Chronicle` world, anchoring distinct named sovereign currencies to real
## Chronicle realms & capital settlements with real metallic fineness, weight (mg), supplies & FX!
@warning_ignore("integer_division")
func bind_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:521")
	var c_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:522")
	if c_year > 0:
		current_year = maxi(current_year, c_year)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:524")
	var c_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:525")
	if c_tick > 0:
		current_tick = maxi(current_tick, c_tick)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:527")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:528")
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:530")
	var raw_realms: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:531")
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					raw_realms.append(rv as Dictionary)

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:538")
	var raw_setls: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:539")
	if chronicle.has_method(&"get_settlements"):
		var sv_arr: Variant = chronicle.call(&"get_settlements")
		if sv_arr is Array:
			for sv in (sv_arr as Array):
				if sv is Dictionary:
					raw_setls.append(sv as Dictionary)

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:546")
	if raw_realms.is_empty() and raw_setls.is_empty():
		return {"ok": false, "error": "chronicle_has_no_realms_or_settlements"}

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:549")
	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a.get("population", 0))
		var pb := int(b.get("population", 0))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:557")
	var setls_by_realm: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:558")
	for sd: Dictionary in raw_setls:
		var owner := int(sd.get("owner", 0))
		if not setls_by_realm.has(owner):
			setls_by_realm[owner] = []
		(setls_by_realm[owner] as Array).append(sd)

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:564")
	raw_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca := (setls_by_realm.get(int(a.get("id", 0)), []) as Array).size()
		var cb := (setls_by_realm.get(int(b.get("id", 0)), []) as Array).size()
		if ca != cb:
			return ca > cb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	# Anchor up to 5 distinct Chronicle realms (falling back to top settlements if Chronicle has < 3 realms)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:573")
	var anchors_list: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:574")
	for rd: Dictionary in raw_realms:
		if anchors_list.size() >= SOVEREIGN_CURRENCY_TEMPLATES.size():
			break
		var rid := int(rd.get("id", 0))
		var rname := String(rd.get("name", "Sovereign Crown %d" % (anchors_list.size() + 1))).strip_edges()
		if rname == "":
			rname = "Sovereign Crown %d" % (anchors_list.size() + 1)
		var r_setls: Array = setls_by_realm.get(rid, [])
		var cap_sid := int((r_setls[0] as Dictionary).get("id", 1001 + anchors_list.size())) if not r_setls.is_empty() else (
			int((raw_setls[anchors_list.size() % raw_setls.size()] as Dictionary).get("id", 1001 + anchors_list.size())) if not raw_setls.is_empty() else (1001 + anchors_list.size())
		)
		var cap_name := String((r_setls[0] as Dictionary).get("name", rname + " Capital")) if not r_setls.is_empty() else (
			String((raw_setls[anchors_list.size() % raw_setls.size()] as Dictionary).get("name", rname)) if not raw_setls.is_empty() else rname
		)
		var sids: Array[int] = []
		for rsd in r_setls:
			sids.append(int((rsd as Dictionary).get("id", 0)))
		if sids.is_empty():
			sids.append(cap_sid)
		anchors_list.append({
			"realm_id": rid,
			"realm_name": rname,
			"capital_settlement_id": cap_sid,
			"capital_name": cap_name,
			"settlement_ids": sids,
		})

	# Ensure at least 3 distinct currencies even on very tiny worlds
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:602")
	var fallback_idx := 0
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:603")
	while anchors_list.size() < 3 and fallback_idx < raw_setls.size():
		var sd: Dictionary = raw_setls[fallback_idx]
		fallback_idx += 1
		var sid := int(sd.get("id", 2001 + fallback_idx))
		var sname := String(sd.get("name", "Free Mint %d" % fallback_idx)).strip_edges()
		var dup := false
		for ex: Dictionary in anchors_list:
			if int(ex["capital_settlement_id"]) == sid:
				dup = true
				break
		if dup:
			continue
		anchors_list.append({
			"realm_id": sid,
			"realm_name": "%s Free Mint" % sname,
			"capital_settlement_id": sid,
			"capital_name": sname,
			"settlement_ids": [sid],
		})

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:623")
	currencies.clear()
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:624")
	currency_order.clear()
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:625")
	gresham_history.clear()

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:627")
	for i in range(anchors_list.size()):
		var anc: Dictionary = anchors_list[i]
		var tmpl: Dictionary = SOVEREIGN_CURRENCY_TEMPLATES[i % SOVEREIGN_CURRENCY_TEMPLATES.size()]
		var rid := int(anc["realm_id"])
		var cap_sid := int(anc["capital_settlement_id"])
		var cult := "imperial"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", cap_sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cult = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var cid := _alloc_currency_id(rid)
		var stat_fine := int(tmpl["statutory_fineness_bp"])
		var base_sup := int(tmpl["base_supply"]) + RealmRng.draw_int_range(world_seed, rid ^ cap_sid, RealmRng.STREAM_ECO_PRICE, 701, i, 0, 600)
		var coin_title := "%s (%s)" % [String(tmpl["coin_name"]), String(anc["realm_name"])]

		currencies[cid] = {
			"currency_id": cid,
			"currency_index": i,
			"code": String(tmpl["code"]),
			"coin_name": String(tmpl["coin_name"]),
			"display_name": coin_title,
			"metal": String(tmpl["metal"]),
			"chronicle_realm_id": rid,
			"realm_name": String(anc["realm_name"]),
			"capital_settlement_id": cap_sid,
			"capital_name": String(anc["capital_name"]),
			"settlement_ids": (anc["settlement_ids"] as Array).duplicate(),
			"culture_id": cult,
			"statutory_fineness_bp": stat_fine,
			"fineness_bp": stat_fine,
			"coin_weight_mg": int(tmpl["coin_weight_mg"]),
			"seigniorage_bp": int(tmpl["seigniorage_bp"]),
			"good_coin_supply": base_sup,
			"hoarded_good_supply": (base_sup * 500) / BPS_MAX,
			"bad_coin_supply": 0,
			"good_coin_hoarded_bp": 500,          # 5.00% healthy baseline hoarding
			"bad_coin_circulation_bp": 0,         # 0.00% bad coin at par
			"price_index_bp": BPS_MAX,            # 10000 bp = 100.00% domestic commodity price baseline
			"fx_rate_bp": BPS_MAX,                # 10000 bp = par exchange vs Crown sterling
			"fx_credit_bonus_bp": 0,              # +300 bp when AAA Pyx certified, -450 bp when debased
			"credit_rating": "AA",                # "AAA" | "AA" | "C_DEBASED"
			"debased": false,
			"debasement_count": 0,
			"recoinage_count": 0,
			"last_debaser_slot": -1,
			"last_market_shock_bps": 0,           # tracks exact shock pushed to MarketAuctionSim for clean reversal
			"last_m8_ratio_bp": BPS_MAX,          # tracks exact ratio pushed to M8EconomySiege for clean reversal
			"pyx_chest": [],                      # Array[Dictionary] sealed sample coins awaiting Trial of the Pyx
			"pyx_passes": 0,
			"pyx_failures": 0,
			"last_pyx_verdict": "pending",
		}
		currency_order.append(cid)

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:682")
	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"realm_count": raw_realms.size(),
		"currency_count": currency_order.size(),
	}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd bind_chronicle:688")
	return {
		"ok": true,
		"currency_count": currency_order.size(),
		"currency_ids": currency_order.duplicate(),
		"chronicle_state_hash": c_hash,
	}


# ===================================================================== 2. Live MiningFoundrySim Bullion Import & Royal Mint Striking

## Consumes a real smelted `crown_silver_ingot` from a live `MiningFoundrySim` directly into
## the slot's Royal Mint bullion stock ready to strike sovereign coinage!
func import_mining_bullion(
	player_slot: int,
	p_mining: MiningFoundrySim,
	bullion_id: int
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var eff_mining := p_mining if p_mining != null else mining_sim
	if eff_mining == null:
		return {"ok": false, "error": "null_mining_sim"}
	if not eff_mining.bullion_ledger.has(bullion_id):
		return {"ok": false, "error": "unknown_mining_bullion"}
	var bhex := RealmRng.to_hex64(bullion_id)
	if imported_mining_bullion_ids.has(bhex):
		return {"ok": false, "error": "bullion_already_imported_to_mint"}

	var brec: Dictionary = eff_mining.bullion_ledger[bullion_id]
	if int(brec.get("owner_slot", -1)) != player_slot:
		return {"ok": false, "error": "mining_bullion_belongs_to_another_slot"}
	if String(brec.get("product_kind", "")) != "crown_silver_ingot":
		return {"ok": false, "error": "only_crown_silver_ingot_accepted_by_mint"}

	var assay_bp := clampi(int(brec.get("assay_purity_bp", STERLING_FINENESS_BP)), 7000, 9950)
	var bars_added := 3
	var st: Dictionary = slots[player_slot]
	var prev_bars := int(st["bullion_bars_stock"])
	var prev_fine := int(st["bullion_avg_fineness_bp"])
	var new_bars := prev_bars + bars_added
	@warning_ignore("integer_division")
	var blended_fine := (prev_bars * prev_fine + bars_added * assay_bp) / maxi(1, new_bars)
	st["bullion_bars_stock"] = new_bars
	st["bullion_avg_fineness_bp"] = blended_fine
	imported_mining_bullion_ids[bhex] = true

	return {
		"ok": true,
		"bullion_id": bullion_id,
		"bars_added": bars_added,
		"bullion_bars_stock": new_bars,
		"assay_purity_bp": assay_bp,
		"source_settlement": String(brec.get("settlement_name", "")),
	}


## Strikes sovereign coinage from Crown Silver bullion bars (`0 cp` seigniorage conservation drift!),
## seals sample coins into the locked Pyx Chest, and optionally mints a promoted `$i64` Royal Coining Die.
@warning_ignore("integer_division")
func strike_coinage(
	player_slot: int,
	currency_id: int,
	bullion_bars: int,
	target_fineness_bp: int,
	mint_die_heirloom: bool = false,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not currencies.has(currency_id):
		return {"ok": false, "error": "unknown_currency"}
	if bullion_bars < 1 or bullion_bars > 50:
		return {"ok": false, "error": "invalid_bullion_bars"}
	if target_fineness_bp < 2500 or target_fineness_bp > 9950:
		return {"ok": false, "error": "invalid_target_fineness_bp"}

	var cur: Dictionary = currencies[currency_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	# Supply bullion bars from slot stock, buying shortfall cleanly from bullion_market_vault_cp (0 cp drift!)
	var avail_bars := int(st["bullion_bars_stock"])
	var buy_bars := maxi(0, bullion_bars - avail_bars)
	var bullion_cost_cp := buy_bars * BULLION_BAR_PRICE_CP
	var die_fee_cp := DIE_ENGRAVE_FEE_CP if mint_die_heirloom else 0
	var upfront_cp := bullion_cost_cp + die_fee_cp
	if int(st["coin_cp"]) < upfront_cp:
		return {"ok": false, "error": "insufficient_coin_for_bullion_or_die", "required_cp": upfront_cp}

	if bullion_cost_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - bullion_cost_cp
		bullion_market_vault_cp += bullion_cost_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -bullion_cost_cp)
		st["bullion_bars_stock"] = avail_bars + buy_bars

	if die_fee_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - die_fee_cp
		crown_treasury_cp += die_fee_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -die_fee_cp)

	st["bullion_bars_stock"] = int(st["bullion_bars_stock"]) - bullion_bars

	# Pure fixed-point coinage strike & Crown seigniorage (exact 0 cp drift!)
	var stat_fine := int(cur["statutory_fineness_bp"])
	var coins_struck := (bullion_bars * 100 * stat_fine) / maxi(2500, target_fineness_bp)
	var gross_minted_cp := bullion_bars * BASE_MINT_VALUE_PER_BAR_CP
	if target_fineness_bp < stat_fine - PYX_REMEDY_TOLERANCE_BP:
		# Secretly short-fineness strike inflates nominal coins struck per bar!
		gross_minted_cp += ((stat_fine - target_fineness_bp) * bullion_bars * 16) / BPS_MAX

	var seign_bp := int(cur["seigniorage_bp"])
	var seigniorage_cp := _mul_bp(gross_minted_cp, seign_bp)
	var net_slot_cp := gross_minted_cp - seigniorage_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_slot_cp
	st["coins_struck_total"] = int(st["coins_struck_total"]) + coins_struck
	st["seigniorage_paid_cp"] = int(st["seigniorage_paid_cp"]) + seigniorage_cp
	crown_treasury_cp += seigniorage_cp
	total_seigniorage_minted_cp += gross_minted_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, net_slot_cp)

	# Update realm circulation supply & seal Pyx sample coins into the iron-bound Pyx Chest!
	var is_good := absi(target_fineness_bp - stat_fine) <= PYX_REMEDY_TOLERANCE_BP
	if is_good:
		cur["good_coin_supply"] = int(cur["good_coin_supply"]) + coins_struck
	else:
		cur["bad_coin_supply"] = int(cur["bad_coin_supply"]) + coins_struck

	var sample_count := maxi(2, bullion_bars)
	(cur["pyx_chest"] as Array).append({
		"batch_seq": next_batch_seq,
		"responsible_slot": player_slot,
		"sample_coins": sample_count,
		"actual_fineness_bp": target_fineness_bp,
		"coin_weight_mg": int(cur["coin_weight_mg"]),
		"sealed_tick": current_tick,
	})

	# Optional: Mint promoted `$i64` ItemLedger Royal Coining Die!
	var die_id := 0
	var die_ledger_item_id := 0
	var die_promoted := false
	if mint_die_heirloom:
		die_id = _alloc_die_id(player_slot, currency_id)
		var die_name := "Royal Coining Die — %s (%d.%02d%%)" % [
			String(cur["coin_name"]), target_fineness_bp / 100, target_fineness_bp % 100
		]
		die_ledger_item_id = _mint_promoted_mint_item(
			eff_ledger,
			player_slot,
			"royal_coining_die",
			die_name,
			{
				"die_id_hex": RealmRng.to_hex64(die_id),
				"currency_code": String(cur["code"]),
				"realm_name": String(cur["realm_name"]),
				"fineness_bp": target_fineness_bp,
				"coin_weight_mg": int(cur["coin_weight_mg"]),
				"quality": 228 if is_good else 165,
				"tags": ["royal_mint", "coining_die", "heirloom", "steel"],
				"uses": ["mint_strike_coinage"],
				"doc": "Engraved hardened steel obverse/reverse Royal Coining Die for %s (%s)." % [
					String(cur["coin_name"]), String(cur["realm_name"])
				],
				"value": float(280 + die_fee_cp),
			},
			"royal_coining_die",
			String(cur["capital_name"]),
			4.2,
			2.0
		)
		die_promoted = die_ledger_item_id > 0
		coining_dies[die_id] = {
			"die_id": die_id,
			"ledger_item_id": die_ledger_item_id,
			"owner_slot": player_slot,
			"currency_id": currency_id,
			"display_name": die_name,
			"fineness_bp": target_fineness_bp,
			"promoted": die_promoted,
			"engraved_tick": current_tick,
		}
		(st["coining_die_ids"] as Array).append(die_id)

	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var batch_id := _alloc_batch_id(player_slot, currency_id)
	var brec := {
		"batch_id": batch_id,
		"owner_slot": player_slot,
		"currency_id": currency_id,
		"currency_code": String(cur["code"]),
		"bullion_bars": bullion_bars,
		"target_fineness_bp": target_fineness_bp,
		"statutory_fineness_bp": stat_fine,
		"coins_struck": coins_struck,
		"pyx_samples_sealed": sample_count,
		"gross_minted_cp": gross_minted_cp,
		"seigniorage_cp": seigniorage_cp,
		"net_slot_cp": net_slot_cp,
		"die_id": die_id,
		"die_ledger_item_id": die_ledger_item_id,
		"tick": current_tick,
	}
	mint_batches[batch_id] = brec

	_push_mint_notice(
		player_slot,
		"event.Crafted",
		int(cur["capital_settlement_id"]),
		"Royal Mint struck %d %s (%d.%02d%%) — net +%d cp, Crown seigniorage %d cp, %d Pyx samples sealed." % [
			coins_struck, String(cur["coin_name"]), target_fineness_bp / 100, target_fineness_bp % 100,
			net_slot_cp, seigniorage_cp, sample_count
		],
		0.72,
		false
	)
	_log_command(player_slot, &"mint_strike_coinage", currency_id,
		"Struck %d %s at %d bp (seign=%d cp, die=%s)" % [
			coins_struck, String(cur["code"]), target_fineness_bp, seigniorage_cp, str(die_promoted)
		])
	return {
		"ok": true,
		"batch_id": batch_id,
		"coins_struck": coins_struck,
		"gross_minted_cp": gross_minted_cp,
		"seigniorage_cp": seigniorage_cp,
		"net_slot_cp": net_slot_cp,
		"pyx_samples_sealed": sample_count,
		"die_id": die_id,
		"die_ledger_item_id": die_ledger_item_id,
		"die_promoted": die_promoted,
		"batch": brec.duplicate(true),
	}


# ===================================================================== 3. Coinage Debasement, Gresham's Law, Inflation & Great Recoinage

## Debases a realm's coinage (one-time Crown seigniorage windfall -> Gresham's Law hoarding of pure
## silver + bad coin flood + domestic inflation spike + FX crash!) OR executes a costly Great Recoinage
## Reform restoring statutory fineness, unhoarding sterling, calming inflation & rebounding FX parity!
@warning_ignore("integer_division")
func debase_or_recoin(
	player_slot: int,
	currency_id: int,
	action: String,
	new_fineness_bp: int,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not currencies.has(currency_id):
		return {"ok": false, "error": "unknown_currency"}
	var act := action.strip_edges().to_lower()
	if act != "debase" and act != "great_recoinage":
		return {"ok": false, "error": "invalid_mint_monetary_action:%s" % act}

	var cur: Dictionary = currencies[currency_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var stat_fine := int(cur["statutory_fineness_bp"])
	var prev_fine := int(cur["fineness_bp"])
	var cap_sid := int(cur["capital_settlement_id"])

	if act == "debase":
		if new_fineness_bp < 2500 or new_fineness_bp >= prev_fine - 200:
			return {"ok": false, "error": "debase_fineness_must_drop_below_current"}

		# Record pre-debasement par baseline on Gresham time-series if empty for this currency
		_append_gresham_point(currency_id, "Par Standard", prev_fine, int(cur["good_coin_hoarded_bp"]),
			int(cur["bad_coin_circulation_bp"]), int(cur["price_index_bp"]), int(cur["fx_rate_bp"]))

		var drop_bp := prev_fine - new_fineness_bp
		var good_before := int(cur["good_coin_supply"])
		# 1. Immediate one-time Crown Treasury seigniorage windfall (exact 0 cp conservation!)
		var windfall_cp := maxi(250, (drop_bp * good_before) / 14000)
		crown_treasury_cp += windfall_cp
		total_seigniorage_minted_cp += windfall_cp

		# 2. Gresham's Law Dynamics ("Bad Money Drives Out Good!"):
		# Pure silver coins vanish into hoards & melting pots; debased copper-heavy coins flood markets!
		var deficit_bp := maxi(0, stat_fine - new_fineness_bp)
		var hoard_bp := clampi(500 + (deficit_bp * 21) / 10, 2500, 9200)
		var bad_circ_bp := clampi((deficit_bp * 23) / 10, 3000, 9400)
		var newly_hoarded := _mul_bp(good_before, hoard_bp - int(cur["good_coin_hoarded_bp"]))
		newly_hoarded = clampi(newly_hoarded, 0, good_before)
		cur["good_coin_supply"] = good_before - newly_hoarded
		cur["hoarded_good_supply"] = int(cur["hoarded_good_supply"]) + newly_hoarded
		var flooded_bad := maxi(800, (good_before * bad_circ_bp) / BPS_MAX)
		cur["bad_coin_supply"] = int(cur["bad_coin_supply"]) + flooded_bad
		cur["good_coin_hoarded_bp"] = hoard_bp
		cur["bad_coin_circulation_bp"] = bad_circ_bp

		# 3. Domestic Commodity Price Inflation (`price_index_bp` surges +55%+ on 9250->5500 bp!)
		var intrinsic_price_bp := (stat_fine * BPS_MAX) / maxi(2500, new_fineness_bp)
		var velocity_panic_bp := (deficit_bp * 12) / 100
		var new_price_bp := clampi(intrinsic_price_bp + velocity_panic_bp, 10800, 34000)
		cur["price_index_bp"] = new_price_bp

		# 4. Foreign Exchange Crash at the Cambist's Booth (-38%+ on 9250->5500 bp!)
		var raw_fx_bp := (new_fineness_bp * BPS_MAX) / maxi(1, stat_fine)
		var trust_discount_bp := clampi((deficit_bp * 12) / 100, 200, 1200)
		var new_fx_bp := clampi(raw_fx_bp - trust_discount_bp, 2200, 9500)
		cur["fineness_bp"] = new_fineness_bp
		cur["fx_rate_bp"] = new_fx_bp
		cur["fx_credit_bonus_bp"] = -450
		cur["credit_rating"] = "C_DEBASED"
		cur["debased"] = true
		cur["debasement_count"] = int(cur["debasement_count"]) + 1
		cur["last_debaser_slot"] = player_slot

		# Seal debased sample coins into the Pyx Chest so the Exchequer catches the fraud!
		(cur["pyx_chest"] as Array).append({
			"batch_seq": next_batch_seq,
			"responsible_slot": player_slot,
			"sample_coins": 6,
			"actual_fineness_bp": new_fineness_bp,
			"coin_weight_mg": int(cur["coin_weight_mg"]),
			"sealed_tick": current_tick,
		})

		# Record realistic 3-stage Gresham's Law cascade curve (Decree -> Hoard Wave -> Inflation Peak!)
		_append_gresham_point(currency_id, "Debase Decree", new_fineness_bp,
			(500 + hoard_bp) / 2, bad_circ_bp / 2, (BPS_MAX + new_price_bp) / 2, (BPS_MAX + new_fx_bp) / 2)
		_append_gresham_point(currency_id, "Gresham Hoard", new_fineness_bp,
			(hoard_bp * 9) / 10, (bad_circ_bp * 9) / 10, (BPS_MAX + new_price_bp * 3) / 4, (BPS_MAX + new_fx_bp * 3) / 4)
		_append_gresham_point(currency_id, "Inflation Peak", new_fineness_bp,
			hoard_bp, bad_circ_bp, new_price_bp, new_fx_bp)

		# 5. Live Inflation Push into attached M8EconomySiege & MarketAuctionSim!
		var shock_delta_bp := new_price_bp - BPS_MAX
		_push_inflation_to_markets(cur, shock_delta_bp, new_price_bp)

		current_tick += TICKS_PER_DAY
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
		st["command_seq"] = int(st["command_seq"]) + 1

		var d_msg := "DEBASEMENT EDICT (%s): Fineness slashed %d.%02d%% -> %d.%02d%% (+%d cp Crown windfall)! Gresham's Law: %d%% good silver hoarded, prices +%d%%, FX crashed to %d.%02d%%!" % [
			String(cur["display_name"]), prev_fine / 100, prev_fine % 100, new_fineness_bp / 100, new_fineness_bp % 100,
			windfall_cp, hoard_bp / 100, (new_price_bp - BPS_MAX) / 100, new_fx_bp / 100, new_fx_bp % 100
		]
		_push_mint_notice(player_slot, "event.PolicyEnacted", cap_sid, d_msg, 0.92, true)
		_push_mint_notice(player_slot, "event.PriceShock", cap_sid, d_msg, 0.90, true)
		_log_command(player_slot, &"mint_debase_or_recoin", currency_id,
			"DEBASED %s %d->%d bp: windfall=+%d cp, hoard=%d bp, price=%d bp, fx=%d bp" % [
				String(cur["code"]), prev_fine, new_fineness_bp, windfall_cp, hoard_bp, new_price_bp, new_fx_bp
			])
		return {
			"ok": true,
			"action": "debase",
			"currency_id": currency_id,
			"fineness_before_bp": prev_fine,
			"fineness_after_bp": new_fineness_bp,
			"crown_windfall_cp": windfall_cp,
			"good_coin_hoarded_bp": hoard_bp,
			"bad_coin_circulation_bp": bad_circ_bp,
			"price_index_bp": new_price_bp,
			"fx_rate_bp": new_fx_bp,
			"currency": cur.duplicate(true),
		}

	# ---- GREAT RECOINAGE REFORM (Costly Restoration of Statutory Fineness & Parity!) ----
	var target_fine := maxi(stat_fine, new_fineness_bp)
	if target_fine > 9950:
		target_fine = stat_fine
	if not bool(cur["debased"]) and prev_fine >= stat_fine:
		return {"ok": false, "error": "currency_already_at_statutory_standard"}
	if int(st["coin_cp"]) < RECOINAGE_SPONSOR_FEE_CP:
		return {"ok": false, "error": "insufficient_coin_for_great_recoinage", "required_cp": RECOINAGE_SPONSOR_FEE_CP}

	var crown_outlay := mini(crown_treasury_cp, RECOINAGE_CROWN_OUTLAY_CP)
	st["coin_cp"] = int(st["coin_cp"]) - RECOINAGE_SPONSOR_FEE_CP
	st["recoinage_paid_cp"] = int(st["recoinage_paid_cp"]) + RECOINAGE_SPONSOR_FEE_CP
	crown_treasury_cp -= crown_outlay
	bullion_market_vault_cp += RECOINAGE_SPONSOR_FEE_CP + crown_outlay
	_sync_ledger_coin_delta(eff_ledger, player_slot, -RECOINAGE_SPONSOR_FEE_CP)

	var bad_melted := int(cur["bad_coin_supply"])
	var unhoarded := int(cur["hoarded_good_supply"])
	var prev_price_bp := int(cur["price_index_bp"])
	var prev_fx_bp := int(cur["fx_rate_bp"])

	cur["fineness_bp"] = target_fine
	cur["good_coin_supply"] = int(cur["good_coin_supply"]) + unhoarded + (bad_melted / 2)
	cur["hoarded_good_supply"] = (int(cur["good_coin_supply"]) * 600) / BPS_MAX
	cur["bad_coin_supply"] = 0
	cur["good_coin_hoarded_bp"] = 600
	cur["bad_coin_circulation_bp"] = 0
	cur["price_index_bp"] = BPS_MAX
	cur["fx_rate_bp"] = BPS_MAX
	cur["fx_credit_bonus_bp"] = 100
	cur["credit_rating"] = "AA"
	cur["debased"] = false
	cur["recoinage_count"] = int(cur["recoinage_count"]) + 1
	# Recall old debased Pyx samples and seal fresh statutory sterling Pyx samples!
	cur["pyx_chest"] = [{
		"batch_seq": next_batch_seq,
		"responsible_slot": player_slot,
		"sample_coins": 6,
		"actual_fineness_bp": target_fine,
		"coin_weight_mg": int(cur["coin_weight_mg"]),
		"sealed_tick": current_tick,
	}]

	# Append Great Recoinage Recovery Curve steps!
	_append_gresham_point(currency_id, "Recoin Recall", target_fine,
		3400, 2600, (prev_price_bp + BPS_MAX) / 2, (prev_fx_bp + BPS_MAX) / 2)
	_append_gresham_point(currency_id, "Parity Restored", target_fine,
		600, 0, BPS_MAX, BPS_MAX)

	# Relieve inflation shocks previously pushed to MarketAuctionSim & M8EconomySiege!
	_relieve_inflation_in_markets(cur)

	current_tick += TICKS_PER_DAY * 2
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var r_msg := "GREAT RECOINAGE PROCLAIMED (%s): Bad coin melted (%d recalled), fineness restored to %d.%02d%%, domestic prices & FX back to 100%% parity!" % [
		String(cur["display_name"]), bad_melted, target_fine / 100, target_fine % 100
	]
	_push_mint_notice(player_slot, "event.PolicyRepealed", cap_sid, r_msg, 0.88, true)
	_log_command(player_slot, &"mint_debase_or_recoin", currency_id,
		"GREAT RECOINAGE %s -> %d bp (cost=%d cp, melted=%d bad coins, fx=10000 bp)" % [
			String(cur["code"]), target_fine, RECOINAGE_SPONSOR_FEE_CP + crown_outlay, bad_melted
		])
	return {
		"ok": true,
		"action": "great_recoinage",
		"currency_id": currency_id,
		"fineness_before_bp": prev_fine,
		"fineness_after_bp": target_fine,
		"recoinage_cost_cp": RECOINAGE_SPONSOR_FEE_CP + crown_outlay,
		"bad_coins_melted": bad_melted,
		"good_coin_hoarded_bp": int(cur["good_coin_hoarded_bp"]),
		"bad_coin_circulation_bp": 0,
		"price_index_bp": BPS_MAX,
		"fx_rate_bp": BPS_MAX,
		"currency": cur.duplicate(true),
	}


func _append_gresham_point(
	currency_id: int,
	stage_label: String,
	fine_bp: int,
	hoard_bp: int,
	bad_circ_bp: int,
	price_bp: int,
	fx_bp: int
) -> void:
	gresham_history.append({
		"seq": gresham_history.size() + 1,
		"tick": current_tick,
		"day": current_day,
		"currency_id": currency_id,
		"stage": stage_label,
		"fineness_bp": fine_bp,
		"good_coin_hoarded_bp": hoard_bp,
		"bad_coin_circulation_bp": bad_circ_bp,
		"price_index_bp": price_bp,
		"fx_rate_bp": fx_bp,
	})


func _push_inflation_to_markets(cur: Dictionary, shock_delta_bp: int, price_index_bp: int) -> void:
	var zzt := Time.get_ticks_usec()
	var prev_pushed := int(cur.get("last_market_shock_bps", 0))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _push_inflation_to_markets:1156")
	var net_delta := shock_delta_bp - prev_pushed
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _push_inflation_to_markets:1157")
	cur["last_market_shock_bps"] = shock_delta_bp

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _push_inflation_to_markets:1159")
	if market_auction != null and net_delta != 0:
		var applied := false
		for sid_v in (cur.get("settlement_ids", []) as Array):
			var sid := int(sid_v)
			if market_auction.settlements.has(sid):
				market_auction.apply_harvest_or_supply_shock(sid, net_delta)
				applied = true
		if not applied and not market_auction.settlements.is_empty():
			var sids := _sorted_int_keys(market_auction.settlements)
			var idx := int(cur["currency_index"]) % sids.size()
			market_auction.apply_harvest_or_supply_shock(sids[idx], net_delta)

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _push_inflation_to_markets:1171")
	if m8_economy != null and m8_economy.world != null:
		var prev_ratio_bp := maxi(1000, int(cur.get("last_m8_ratio_bp", BPS_MAX)))
		var step_ratio := float(price_index_bp) / float(prev_ratio_bp)
		if absf(step_ratio - 1.0) > 0.02:
			var applied_m8 := false
			for sid_v in (cur.get("settlement_ids", []) as Array):
				var sid := int(sid_v)
				if m8_economy.world.is_valid_settlement(sid):
					m8_economy.record_price_shift(sid, "grain", step_ratio, false, -1)
					m8_economy.record_price_shift(sid, "luxury", step_ratio, false, -1)
					applied_m8 = true
			if not applied_m8 and not m8_economy.world.settlements.is_empty():
				var w_sids := _sorted_int_keys(m8_economy.world.settlements)
				var w_idx := int(cur["currency_index"]) % w_sids.size()
				m8_economy.record_price_shift(w_sids[w_idx], "grain", step_ratio, false, -1)
				m8_economy.record_price_shift(w_sids[w_idx], "luxury", step_ratio, false, -1)
			cur["last_m8_ratio_bp"] = price_index_bp


func _relieve_inflation_in_markets(cur: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var prev_pushed := int(cur.get("last_market_shock_bps", 0))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _relieve_inflation_in_markets:1192")
	if market_auction != null and prev_pushed != 0:
		var applied := false
		for sid_v in (cur.get("settlement_ids", []) as Array):
			var sid := int(sid_v)
			if market_auction.settlements.has(sid):
				market_auction.apply_harvest_or_supply_shock(sid, -prev_pushed)
				applied = true
		if not applied and not market_auction.settlements.is_empty():
			var sids := _sorted_int_keys(market_auction.settlements)
			var idx := int(cur["currency_index"]) % sids.size()
			market_auction.apply_harvest_or_supply_shock(sids[idx], -prev_pushed)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _relieve_inflation_in_markets:1203")
	cur["last_market_shock_bps"] = 0

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _relieve_inflation_in_markets:1205")
	var prev_ratio_bp := int(cur.get("last_m8_ratio_bp", BPS_MAX))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _relieve_inflation_in_markets:1206")
	if m8_economy != null and m8_economy.world != null and prev_ratio_bp > BPS_MAX:
		var inv_ratio := float(BPS_MAX) / float(prev_ratio_bp)
		var applied_m8 := false
		for sid_v in (cur.get("settlement_ids", []) as Array):
			var sid := int(sid_v)
			if m8_economy.world.is_valid_settlement(sid):
				m8_economy.record_price_shift(sid, "grain", inv_ratio, false, -1)
				m8_economy.record_price_shift(sid, "luxury", inv_ratio, false, -1)
				applied_m8 = true
		if not applied_m8 and not m8_economy.world.settlements.is_empty():
			var w_sids := _sorted_int_keys(m8_economy.world.settlements)
			var w_idx := int(cur["currency_index"]) % w_sids.size()
			m8_economy.record_price_shift(w_sids[w_idx], "grain", inv_ratio, false, -1)
			m8_economy.record_price_shift(w_sids[w_idx], "luxury", inv_ratio, false, -1)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _relieve_inflation_in_markets:1220")
	cur["last_m8_ratio_bp"] = BPS_MAX


# ===================================================================== 4. Live C++ MatterSim Trial of the Pyx Cupellation Fire-Assay

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	var zzt := Time.get_ticks_usec()
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a live C++ `MatterSim` Bone-Ash Cupellation Fire-Assay Furnace Probe:
##   - Stoked charcoal muffle (`furnace_stoked == true` and `charcoal_units >= 4`) reaches `>= 980.0°C`
##     (`>= 9800 dc`, ~1045..1075°C), burning base copper & lead into the bone-ash cupel and isolating
##     the exact pure silver bead for the Exchequer's Trial of the Pyx!
##   - Unstoked / cold furnace (`furnace_stoked == false` or `charcoal_units < 4`) stays `< 900.0°C`
##     (`cupel_ready == false`), cleanly rejecting premature cold-furnace assays!
static func run_cupellation_matter_probe(
	furnace_stoked: bool,
	charcoal_units: int,
	sample_fineness_bp: int = STERLING_FINENESS_BP
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 14, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if not reg.rows.has("cupel_charcoal") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["cupel_charcoal"] = {
			"name": "cupel_charcoal",
			"phase": "solid",
			"density": 0.9,
			"heat_capacity": 1.1,
			"conductivity": 2.0,
			"ignite": 310.0,
			"fuel": 16.0,
			"burn_temp": 1095.0,
			"emit_temp": 1065.0,
			"burn_into": "ash",
			"flame": "fire",
			"smoke": "smoke",
			"glow_temp": 600.0,
		}
		reg.order.append("cupel_charcoal")
		reg.meta["cupel_charcoal"] = {
			"source": "royal_mint_cupel_probe", "school": "", "doc": "Assay cupellation beech charcoal",
			"shade_groups": [], "shade_custom": "char", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 22.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_ash := int(mids.get("ash", 18))
	var id_fire := int(mids.get("fire", 15))
	var id_char := int(mids.get("char", 17))
	var id_fuel := int(mids.get("cupel_charcoal", id_char))
	var id_metal := int(mids.get("iron", id_stone))

	# Thick vaulted brick cupellation muffle housing (walls 2..11)
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(11, 1, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 2), Vector3i(11, 10, 3), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 10), Vector3i(11, 10, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 2), Vector3i(3, 10, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(10, 2, 2), Vector3i(11, 10, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 10, 2), Vector3i(11, 11, 11), id_stone, true)

	# Porous bone-ash cupel dish (6..7, 4, 6..7) holding sample Pyx alloy coin (6..7, 5, 6..7)
	msim.call(&"paint_box", Vector3i(6, 4, 6), Vector3i(7, 4, 7), id_ash, true)
	msim.call(&"paint_box", Vector3i(6, 5, 6), Vector3i(7, 5, 7), id_metal, true)

	var can_cupellate := furnace_stoked and charcoal_units >= 4
	if can_cupellate:
		var target_c := clampf(1025.0 + float(mini(charcoal_units, 10)) * 9.0, 1015.0, 1110.0)
		msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(8, 3, 8), id_fuel, true)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 2, z), target_c)
				msim.call(&"set_temperature", Vector3i(x, 3, z), target_c)
				msim.call(&"set_cell", Vector3i(x, 6, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 6, z), target_c - 20.0)
		for x in range(6, 8):
			for z in range(6, 8):
				msim.call(&"set_temperature", Vector3i(x, 4, z), target_c - 15.0)
				msim.call(&"set_temperature", Vector3i(x, 5, z), target_c - 18.0)
	else:
		# Cold / under-stoked hearth (< 900°C: base lead/copper fails to litharge-oxidize!)
		var cold_c := 640.0 if charcoal_units > 0 else 280.0
		msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(8, 2, 8), id_ash, true)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 2, z), cold_c)
				msim.call(&"set_temperature", Vector3i(x, 4, z), cold_c - 80.0)
				msim.call(&"set_temperature", Vector3i(x, 5, z), cold_c - 95.0)

	var curve_dc: Array[int] = []
	var peak_c := 22.0
	var cupel_c := 22.0
	for _s in range(12):
		msim.call(&"step", 0.05)
		var step_peak := 22.0
		var cup_sum := 0.0
		var cup_n := 0
		for x in range(5, 9):
			for y in range(2, 7):
				for z in range(5, 9):
					var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
					if is_finite(tc) and tc > step_peak:
						step_peak = tc
					if x >= 6 and x <= 7 and z >= 6 and z <= 7 and (y == 4 or y == 5):
						if is_finite(tc):
							cup_sum += tc
							cup_n += 1
		if step_peak > peak_c:
			peak_c = step_peak
		if cup_n > 0:
			cupel_c = maxf(cupel_c, cup_sum / float(cup_n))
		curve_dc.append(int(round(step_peak * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var cupel_dc := int(round(cupel_c * 10.0))
	var cupel_ready := peak_dc >= CUPEL_MIN_TEMP_DC and cupel_dc >= CUPEL_MIN_TEMP_DC
	var base_metal_oxidized_bp := (BPS_MAX - sample_fineness_bp) if cupel_ready else 0
	return {
		"ok": true,
		"furnace_stoked": furnace_stoked,
		"charcoal_units": charcoal_units,
		"peak_temp_dc": peak_dc,
		"cupel_temp_dc": cupel_dc,
		"cupel_ready": cupel_ready,
		"base_metal_oxidized_bp": base_metal_oxidized_bp,
		"thermal_curve_dc": curve_dc,
	}


## Executes the Annual Trial of the Pyx on sealed Pyx sample coins using live C++ `MatterSim`
## cupellation (`>= 980°C` required!). Passes mint `$i64` Assayed Bullion Bar + AAA credit;
## short-fineness fraud indicts the offending Mintmaster in `TrialSim` + `NoticeFeed`!
@warning_ignore("integer_division")
func run_trial_of_the_pyx(
	player_slot: int,
	currency_id: int,
	furnace_stoked: bool,
	charcoal_units: int,
	mint_bullion_bar: bool = true,
	p_ledger: ItemLedger = null,
	p_trial: TrialSim = null,
	run_live_matter: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not currencies.has(currency_id):
		return {"ok": false, "error": "unknown_currency"}
	if charcoal_units < 0:
		return {"ok": false, "error": "invalid_charcoal_units"}

	var cur: Dictionary = currencies[currency_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_trial := p_trial if p_trial != null else trial_sim
	var cap_sid := int(cur["capital_settlement_id"])

	var pyx_list: Array = cur["pyx_chest"]
	if pyx_list.is_empty():
		return {"ok": false, "error": "pyx_chest_empty"}

	# Inspect latest sealed sample lot inside the Pyx chest
	var sample_rec: Dictionary = pyx_list[pyx_list.size() - 1]
	var actual_fine := int(sample_rec["actual_fineness_bp"])
	var stat_fine := int(cur["statutory_fineness_bp"])
	var resp_slot := int(sample_rec.get("responsible_slot", player_slot))

	# Run live C++ MatterSim Cupellation Furnace thermal verification!
	var probe := {}
	if run_live_matter:
		probe = run_cupellation_matter_probe(furnace_stoked, charcoal_units, actual_fine)
		if not bool(probe.get("ok", false)):
			return probe
	else:
		var hot := furnace_stoked and charcoal_units >= 4
		probe = {
			"ok": true,
			"peak_temp_dc": 10620 if hot else 6550,
			"cupel_temp_dc": 10440 if hot else 5500,
			"cupel_ready": hot,
			"base_metal_oxidized_bp": (BPS_MAX - actual_fine) if hot else 0,
			"thermal_curve_dc": [10620] if hot else [6550],
		}

	if not bool(probe.get("cupel_ready", false)):
		return {
			"ok": false,
			"error": "cupel_furnace_too_cold",
			"peak_temp_dc": int(probe["peak_temp_dc"]),
			"cupel_temp_dc": int(probe["cupel_temp_dc"]),
			"min_required_dc": CUPEL_MIN_TEMP_DC,
			"matter_probe": probe,
		}

	# Consume charcoal fuel cleanly (buy tiny shortfall at 4 cp/unit if needed, exact 0 cp drift)
	if int(st["charcoal_stock"]) < charcoal_units:
		var need_c := charcoal_units - int(st["charcoal_stock"])
		var fuel_cp := need_c * 4
		if int(st["coin_cp"]) < fuel_cp:
			return {"ok": false, "error": "insufficient_coin_for_cupel_charcoal", "required_cp": fuel_cp}
		st["coin_cp"] = int(st["coin_cp"]) - fuel_cp
		bullion_market_vault_cp += fuel_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -fuel_cp)
		st["charcoal_stock"] = charcoal_units
	st["charcoal_stock"] = int(st["charcoal_stock"]) - charcoal_units

	# Empty assayed Pyx chest & determine exact cupelled silver fineness (±5 bp deterministic assay precision)
	var samples_assayed := int(sample_rec.get("sample_coins", 2))
	cur["pyx_chest"] = []
	var assay_err := RealmRng.draw_int_range(world_seed, currency_id ^ next_pyx_seq, RealmRng.STREAM_POL_ADMIN, 751, current_tick, -5, 5)
	var measured_fine := clampi(actual_fine + assay_err, 1000, 9980)
	var deviation_bp := absi(measured_fine - stat_fine)
	var pyx_passed := deviation_bp <= PYX_REMEDY_TOLERANCE_BP

	current_tick += 360
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var pyx_id := _alloc_pyx_id(player_slot, currency_id)

	var bar_id := 0
	var bar_ledger_item_id := 0
	var bar_promoted := false
	var verdict := "pyx_passed" if pyx_passed else "pyx_failed_debased"
	var trial_crime_id := 0
	var indicted_slot := -1

	if pyx_passed:
		cur["credit_rating"] = "AAA"
		cur["fx_credit_bonus_bp"] = 300
		cur["fx_rate_bp"] = maxi(int(cur["fx_rate_bp"]), BPS_MAX + 250)
		cur["pyx_passes"] = int(cur["pyx_passes"]) + 1
		cur["last_pyx_verdict"] = "pyx_passed"
		st["pyx_passed_count"] = int(st["pyx_passed_count"]) + 1

		if mint_bullion_bar:
			bar_id = _alloc_bar_id(player_slot, currency_id)
			var bar_name := "Pyx-Assayed Sovereign Bullion Bar — %s (%d.%02d%% AAA)" % [
				String(cur["code"]), measured_fine / 100, measured_fine % 100
			]
			bar_ledger_item_id = _mint_promoted_mint_item(
				eff_ledger,
				player_slot,
				"pyx_assayed_sovereign_bullion_bar",
				bar_name,
				{
					"bar_id_hex": RealmRng.to_hex64(bar_id),
					"pyx_id_hex": RealmRng.to_hex64(pyx_id),
					"currency_code": String(cur["code"]),
					"realm_name": String(cur["realm_name"]),
					"measured_fineness_bp": measured_fine,
					"statutory_fineness_bp": stat_fine,
					"cupel_temp_dc": int(probe["cupel_temp_dc"]),
					"credit_rating": "AAA",
					"quality": 244,
					"tags": ["royal_mint", "pyx_assayed", "bullion", "silver", "AAA"],
					"uses": ["crown_reserve", "cambist_collateral", "auction_lot"],
					"doc": "Exchequer Trial of the Pyx cupellation-certified Sovereign Bullion Bar (%d.%02d%% pure, cupelled at %d.%d°C)." % [
						measured_fine / 100, measured_fine % 100,
						int(probe["cupel_temp_dc"]) / 10, absi(int(probe["cupel_temp_dc"]) % 10)
					],
					"value": 640.0,
				},
				"pyx_assayed_sovereign_bullion_bar",
				String(cur["capital_name"]),
				2.5,
				0.8
			)
			bar_promoted = bar_ledger_item_id > 0
			assayed_bullion_bars[bar_id] = {
				"bar_id": bar_id,
				"ledger_item_id": bar_ledger_item_id,
				"pyx_id": pyx_id,
				"owner_slot": player_slot,
				"currency_id": currency_id,
				"display_name": bar_name,
				"measured_fineness_bp": measured_fine,
				"cupel_temp_dc": int(probe["cupel_temp_dc"]),
				"promoted": bar_promoted,
				"assayed_tick": current_tick,
			}
			(st["bullion_bar_ids"] as Array).append(bar_id)

		_push_mint_notice(
			player_slot,
			"event.LicenceIssued",
			cap_sid,
			"TRIAL OF THE PYX PASSED (%s): Cupelled at %d.%d°C -> %d.%02d%% (within ±0.40%% Remedy)! AAA Sovereign Credit sealed!" % [
				String(cur["display_name"]), int(probe["cupel_temp_dc"]) / 10, absi(int(probe["cupel_temp_dc"]) % 10),
				measured_fine / 100, measured_fine % 100
			],
			0.86,
			true
		)
	else:
		# SHORT-FINENESS FRAUD CAUGHT BY LIVE CUPELLATION! Indict the responsible Mintmaster strictly!
		cur["credit_rating"] = "C_DEBASED"
		cur["fx_credit_bonus_bp"] = -500
		cur["fx_rate_bp"] = mini(int(cur["fx_rate_bp"]), maxi(2400, (measured_fine * BPS_MAX) / maxi(1, stat_fine) - 450))
		cur["pyx_failures"] = int(cur["pyx_failures"]) + 1
		cur["last_pyx_verdict"] = "pyx_failed_master_indicted"

		indicted_slot = resp_slot if is_slot_active(resp_slot) else player_slot
		var ind_st: Dictionary = slots[indicted_slot]
		ind_st["pyx_failed_count"] = int(ind_st["pyx_failed_count"]) + 1
		ind_st["pyx_indictments"] = int(ind_st["pyx_indictments"]) + 1
		ind_st["wanted_for_coining"] = true

		var paid_fine := mini(int(ind_st["coin_cp"]), PYX_INDICTMENT_FINE_CP)
		var unpaid_bounty := PYX_INDICTMENT_FINE_CP - paid_fine
		if paid_fine > 0:
			ind_st["coin_cp"] = int(ind_st["coin_cp"]) - paid_fine
			ind_st["treason_fines_paid_cp"] = int(ind_st["treason_fines_paid_cp"]) + paid_fine
			escrow_confiscated_cp += paid_fine
			_sync_ledger_coin_delta(eff_ledger, indicted_slot, -paid_fine)
		if unpaid_bounty > 0:
			ind_st["treason_bounty_owed_cp"] = int(ind_st["treason_bounty_owed_cp"]) + unpaid_bounty

		if eff_trial != null:
			eff_trial.ensure_slot(indicted_slot, maxi(0, int(ind_st["coin_cp"])), 0)
			var trec := eff_trial.record_crime(indicted_slot, {
				"deed_kind": "Theft",
				"subtype": "pyx_assay_fraud",
				"faction_id": "crown_watch",
				"hops": 0,
				"confidence": 252,
				"bounty_delta": PYX_INDICTMENT_FINE_CP,
				"tick": current_tick,
				"traced": true,
				"witness_ids": [cap_sid * 10 + 3],
			})
			if bool(trec.get("ok", false)):
				trial_crime_id = int((trec["crime"] as Dictionary).get("crime_id", 0))

		var f_msg := "EXCHEQUER PYX SCANDAL (%s): Cupellation (%d.%d°C) exposed %d.%02d%% vs statutory %d.%02d%%! Mintmaster indicted (%d cp fine)!" % [
			String(cur["display_name"]), int(probe["cupel_temp_dc"]) / 10, absi(int(probe["cupel_temp_dc"]) % 10),
			measured_fine / 100, measured_fine % 100, stat_fine / 100, stat_fine % 100, PYX_INDICTMENT_FINE_CP
		]
		_push_mint_notice(indicted_slot, "deed.Accuse", cap_sid, f_msg, 0.96, true)
		_push_mint_notice(indicted_slot, "event.Trial", cap_sid, f_msg, 0.96, true)
		_push_mint_notice(indicted_slot, "event.BountyPosted", cap_sid, f_msg, 0.94, true)
		pyx_indictment_docket.append({
			"seq": pyx_indictment_docket.size() + 1,
			"pyx_id": pyx_id,
			"tick": current_tick,
			"year": current_year,
			"indicted_slot": indicted_slot,
			"currency_id": currency_id,
			"currency_code": String(cur["code"]),
			"measured_fineness_bp": measured_fine,
			"statutory_fineness_bp": stat_fine,
			"deviation_bp": deviation_bp,
			"cupel_temp_dc": int(probe["cupel_temp_dc"]),
			"fine_cp": PYX_INDICTMENT_FINE_CP,
			"trial_crime_id": trial_crime_id,
		})

	var prec := {
		"pyx_id": pyx_id,
		"auditor_slot": player_slot,
		"indicted_slot": indicted_slot,
		"currency_id": currency_id,
		"currency_code": String(cur["code"]),
		"samples_assayed": samples_assayed,
		"measured_fineness_bp": measured_fine,
		"statutory_fineness_bp": stat_fine,
		"deviation_bp": deviation_bp,
		"cupel_temp_dc": int(probe["cupel_temp_dc"]),
		"peak_temp_dc": int(probe["peak_temp_dc"]),
		"pyx_passed": pyx_passed,
		"verdict": verdict,
		"pyx_failed_master_indicted": not pyx_passed,
		"credit_rating_after": String(cur["credit_rating"]),
		"bar_id": bar_id,
		"bar_ledger_item_id": bar_ledger_item_id,
		"trial_crime_id": trial_crime_id,
		"tick": current_tick,
	}
	pyx_trials[pyx_id] = prec

	_log_command(player_slot, &"mint_trial_of_the_pyx", currency_id,
		"%s (%d.%d°C): measured=%d bp vs stat=%d bp -> credit=%s" % [
			verdict.to_upper(), int(probe["cupel_temp_dc"]) / 10, absi(int(probe["cupel_temp_dc"]) % 10),
			measured_fine, stat_fine, String(cur["credit_rating"])
		])
	return {
		"ok": true,
		"pyx_id": pyx_id,
		"verdict": verdict,
		"pyx_passed": pyx_passed,
		"pyx_failed_master_indicted": not pyx_passed,
		"indicted_slot": indicted_slot,
		"measured_fineness_bp": measured_fine,
		"statutory_fineness_bp": stat_fine,
		"deviation_bp": deviation_bp,
		"credit_rating": String(cur["credit_rating"]),
		"bar_id": bar_id,
		"bar_ledger_item_id": bar_ledger_item_id,
		"bar_promoted": bar_promoted,
		"trial_crime_id": trial_crime_id,
		"matter_probe": probe,
		"pyx_record": prec.duplicate(true),
	}


# ===================================================================== 5. Secret Cellar Coin-Clipping & Lead-Core Counterfeiting

@warning_ignore("integer_division")
func perform_illicit_coining(
	player_slot: int,
	currency_id: int,
	method: String,
	coin_count: int
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not currencies.has(currency_id):
		return {"ok": false, "error": "unknown_currency"}
	if coin_count < 1 or coin_count > 200:
		return {"ok": false, "error": "invalid_coin_count"}
	var m := method.strip_edges().to_lower()
	if m != "clip_edges" and m != "lead_core_counterfeit":
		return {"ok": false, "error": "invalid_illicit_method:%s" % m}

	var cur: Dictionary = currencies[currency_id]
	var st: Dictionary = slots[player_slot]
	var stat_mg := int(cur["coin_weight_mg"])

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	if m == "clip_edges":
		var shaved_per_coin_mg := _mul_bp(stat_mg, CLIP_MASS_LOSS_BP)
		var total_shaved_mg := shaved_per_coin_mg * coin_count
		st["clipped_coin_stock"] = int(st["clipped_coin_stock"]) + coin_count
		st["clipped_silver_mg"] = int(st["clipped_silver_mg"]) + total_shaved_mg
		_log_command(player_slot, &"mint_illicit_coining", currency_id,
			"Clipped %d %s coins (-%d mg silver shavings -> %d mg weight each)" % [
				coin_count, String(cur["code"]), total_shaved_mg, stat_mg - shaved_per_coin_mg
			])
		return {
			"ok": true,
			"method": m,
			"currency_id": currency_id,
			"coins_altered": coin_count,
			"shaved_silver_mg": total_shaved_mg,
			"resulting_coin_weight_mg": stat_mg - shaved_per_coin_mg,
			"clipped_coin_stock": int(st["clipped_coin_stock"]),
		}

	# `lead_core_counterfeit`: cast lead-core planchets with thin deceptive 1400 bp silver wash!
	var lead_cost_cp := maxi(4, coin_count / 2)
	if int(st["coin_cp"]) < lead_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_lead_and_dies", "required_cp": lead_cost_cp}
	st["coin_cp"] = int(st["coin_cp"]) - lead_cost_cp
	bullion_market_vault_cp += lead_cost_cp
	st["counterfeit_coin_stock"] = int(st["counterfeit_coin_stock"]) + coin_count
	_log_command(player_slot, &"mint_illicit_coining", currency_id,
		"Struck %d lead-core counterfeit %s (1400 bp silver wash, SG=11.24)" % [coin_count, String(cur["code"])])
	return {
		"ok": true,
		"method": m,
		"currency_id": currency_id,
		"counterfeits_struck": coin_count,
		"lead_cost_cp": lead_cost_cp,
		"fake_fineness_bp": 1400,
		"fake_sg_x100": LEAD_CORE_SG_X100,
		"counterfeit_coin_stock": int(st["counterfeit_coin_stock"]),
	}


# ===================================================================== 6. Cambist's Booth Multi-Realm FX Exchange & Touchstone Counterfeit Catch

## Quotes exact integer FX exchange rate & Cambist spread (`bp`) between two anchored currencies.
@warning_ignore("integer_division")
func quote_fx(from_currency_id: int, to_currency_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not currencies.has(from_currency_id) or not currencies.has(to_currency_id):
		return {"ok": false, "error": "unknown_currency"}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd quote_fx:1720")
	var cf: Dictionary = currencies[from_currency_id]
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd quote_fx:1721")
	var ct: Dictionary = currencies[to_currency_id]
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd quote_fx:1722")
	var f_fx := maxi(1000, int(cf["fx_rate_bp"]))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd quote_fx:1723")
	var t_fx := maxi(1000, int(ct["fx_rate_bp"]))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd quote_fx:1724")
	var cross_rate_bp := (f_fx * BPS_MAX) / t_fx
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd quote_fx:1725")
	var spread_bp := CAMBIST_BASE_SPREAD_BP
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd quote_fx:1726")
	if String(cf["credit_rating"]) == "AAA" and String(ct["credit_rating"]) == "AAA":
		spread_bp = CAMBIST_AAA_SPREAD_BP
	elif String(cf["credit_rating"]) == "AAA" or String(ct["credit_rating"]) == "AAA":
		spread_bp = 120
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd quote_fx:1730")
	if bool(cf["debased"]) or bool(ct["debased"]):
		spread_bp += CAMBIST_DEBASED_SURCHARGE_BP
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd quote_fx:1732")
	return {
		"ok": true,
		"from_code": String(cf["code"]),
		"to_code": String(ct["code"]),
		"from_fx_bp": f_fx,
		"to_fx_bp": t_fx,
		"cross_rate_bp": cross_rate_bp,
		"spread_bp": spread_bp,
	}


## Executes live Cambist Currency Exchange (`0 cp` conservation drift!) OR catches clipped / lead-core
## counterfeits on the Cambist's Lydian Touchstone & Archimedes Hydrostatic Balance (`counterfeit_detected`
## -> High-Treason Coining Warrant in `TrialSim`, coin confiscation & `NoticeFeed` Hue-and-Cry!).
@warning_ignore("integer_division")
func cambist_exchange(
	player_slot: int,
	from_currency_id: int,
	to_currency_id: int,
	amount_cp: int,
	use_counterfeit: bool = false,
	p_ledger: ItemLedger = null,
	p_trial: TrialSim = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not currencies.has(from_currency_id) or not currencies.has(to_currency_id):
		return {"ok": false, "error": "unknown_currency"}
	if from_currency_id == to_currency_id and not use_counterfeit:
		return {"ok": false, "error": "same_currency_exchange"}
	if amount_cp <= 0:
		return {"ok": false, "error": "invalid_exchange_amount"}

	var cf: Dictionary = currencies[from_currency_id]
	var ct: Dictionary = currencies[to_currency_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_trial := p_trial if p_trial != null else trial_sim
	var cap_sid := int(cf["capital_settlement_id"])

	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# ---- A. COUNTERFEIT / CLIPPED COIN TENDER -> TOUCHSTONE & HYDROSTATIC BALANCE CATCH! ----
	if use_counterfeit:
		var fakes := int(st["counterfeit_coin_stock"])
		var clips := int(st["clipped_coin_stock"])
		if fakes <= 0 and clips <= 0:
			return {"ok": false, "error": "no_counterfeit_or_clipped_coins_to_pass"}

		var is_lead := fakes > 0
		var stat_fine := int(cf["statutory_fineness_bp"])
		var stat_mg := int(cf["coin_weight_mg"])
		var measured_streak_bp := 1400 if is_lead else stat_fine
		var measured_sg_x100 := LEAD_CORE_SG_X100 if is_lead else SILVER_SG_X100
		var measured_weight_mg := stat_mg if is_lead else (stat_mg - _mul_bp(stat_mg, CLIP_MASS_LOSS_BP))
		var fail_reason := "touchstone_streak_and_hydrostatic_lead_core" if is_lead else "brass_balance_short_weight_clipped"

		# Confiscate ALL counterfeit coins, clipped coins & illicit silver shavings!
		var seized_coins := fakes + clips
		var seized_shavings_mg := int(st["clipped_silver_mg"])
		st["counterfeit_coin_stock"] = 0
		st["clipped_coin_stock"] = 0
		st["clipped_silver_mg"] = 0
		st["counterfeit_busted_count"] = int(st["counterfeit_busted_count"]) + 1
		st["confiscated_coins_total"] = int(st["confiscated_coins_total"]) + seized_coins
		st["wanted_for_coining"] = true

		var fine_cp := TREASON_COINING_FINE_CP
		var paid_now := mini(int(st["coin_cp"]), fine_cp)
		var unpaid_bounty := fine_cp - paid_now
		if paid_now > 0:
			st["coin_cp"] = int(st["coin_cp"]) - paid_now
			st["treason_fines_paid_cp"] = int(st["treason_fines_paid_cp"]) + paid_now
			escrow_confiscated_cp += paid_now
			_sync_ledger_coin_delta(eff_ledger, player_slot, -paid_now)
		if unpaid_bounty > 0:
			st["treason_bounty_owed_cp"] = int(st["treason_bounty_owed_cp"]) + unpaid_bounty

		var trial_crime_id := 0
		if eff_trial != null:
			eff_trial.ensure_slot(player_slot, maxi(0, int(st["coin_cp"])), 0)
			var trec := eff_trial.record_crime(player_slot, {
				"deed_kind": "Theft",
				"subtype": "high_treason_counterfeiting",
				"faction_id": "crown_watch",
				"hops": 0,
				"confidence": 254,
				"bounty_delta": fine_cp,
				"tick": current_tick,
				"traced": true,
				"witness_ids": [cap_sid * 10 + 9],
			})
			if bool(trec.get("ok", false)):
				trial_crime_id = int((trec["crime"] as Dictionary).get("crime_id", 0))

		var case_id := _alloc_case_id(player_slot, from_currency_id)
		var w_msg := "HIGH-TREASON COINING WARRANT (%s): Cambist's touchstone & hydrostatic balance caught %s (%d coins & %d mg silver confiscated; %d cp treason fine)!" % [
			String(cf["capital_name"]), fail_reason, seized_coins, seized_shavings_mg, fine_cp
		]
		_push_mint_notice(player_slot, "event.Seizure", cap_sid, w_msg, 0.96, true)
		_push_mint_notice(player_slot, "deed.Theft", cap_sid, w_msg, 0.96, true)
		_push_mint_notice(player_slot, "event.BountyPosted", cap_sid, w_msg, 0.94, true)

		var crec := {
			"case_id": case_id,
			"seq": counterfeit_docket.size() + 1,
			"tick": current_tick,
			"year": current_year,
			"player_slot": player_slot,
			"offender_name": String(st["name"]),
			"currency_id": from_currency_id,
			"currency_code": String(cf["code"]),
			"fail_reason": fail_reason,
			"measured_streak_bp": measured_streak_bp,
			"measured_sg_x100": measured_sg_x100,
			"measured_weight_mg": measured_weight_mg,
			"statutory_weight_mg": stat_mg,
			"seized_coins": seized_coins,
			"seized_shavings_mg": seized_shavings_mg,
			"fine_cp": fine_cp,
			"trial_crime_id": trial_crime_id,
		}
		counterfeit_docket.append(crec)
		_log_command(player_slot, &"cambist_exchange", from_currency_id,
			"COUNTERFEIT DETECTED (%s): seized=%d coins, fine=%d cp, crime_id=%d" % [
				fail_reason, seized_coins, fine_cp, trial_crime_id
			])
		return {
			"ok": false,
			"error": "counterfeit_detected",
			"case_id": case_id,
			"fail_reason": fail_reason,
			"measured_streak_bp": measured_streak_bp,
			"measured_sg_x100": measured_sg_x100,
			"measured_weight_mg": measured_weight_mg,
			"statutory_weight_mg": stat_mg,
			"seized_coins": seized_coins,
			"seized_shavings_mg": seized_shavings_mg,
			"fine_cp": fine_cp,
			"trial_crime_id": trial_crime_id,
		}

	# ---- B. LEGITIMATE MULTI-REALM FX EXCHANGE & CROSS-REALM ARBITRAGE (0 cp CONSERVATION!) ----
	var q := quote_fx(from_currency_id, to_currency_id)
	var from_fx := int(q["from_fx_bp"])
	var to_fx := int(q["to_fx_bp"])
	var spread_bp := int(q["spread_bp"])

	var f_hex := RealmRng.to_hex64(from_currency_id)
	var t_hex := RealmRng.to_hex64(to_currency_id)
	var holdings: Dictionary = st["foreign_holdings"]
	var cost_basis: Dictionary = st["foreign_cost_basis_cp"]
	var held_from := int(holdings.get(f_hex, 0))

	var mode := "buy_foreign"
	var foreign_units_delta := 0
	var cp_in := 0
	var cp_out := 0
	var spread_cp := 0
	var realized_profit_cp := 0

	if held_from >= amount_cp:
		# Repatriate / Sell held foreign currency (`from_currency_id`) back into domestic `coin_cp` (exact 0 cp drift!)
		mode = "sell_foreign_to_cp"
		var gross_cp := (amount_cp * from_fx) / BPS_MAX
		spread_cp = maxi(1, _mul_bp(gross_cp, spread_bp))
		cp_out = maxi(1, gross_cp - spread_cp)
		if cambist_vault_cp < cp_out:
			return {"ok": false, "error": "cambist_insufficient_liquidity"}

		var basis_total := int(cost_basis.get(f_hex, 0))
		var basis_sold := (basis_total * amount_cp) / maxi(1, held_from)
		holdings[f_hex] = held_from - amount_cp
		cost_basis[f_hex] = maxi(0, basis_total - basis_sold)
		cambist_vault_cp -= cp_out
		st["coin_cp"] = int(st["coin_cp"]) + cp_out
		_sync_ledger_coin_delta(eff_ledger, player_slot, cp_out)

		realized_profit_cp = cp_out - basis_sold
		st["fx_arbitrage_profit_cp"] = int(st["fx_arbitrage_profit_cp"]) + realized_profit_cp
		foreign_units_delta = -amount_cp
	else:
		# Buy foreign currency (`to_currency_id`) using domestic `coin_cp` at live Cambist FX rate!
		mode = "buy_foreign_from_cp"
		if int(st["coin_cp"]) < amount_cp:
			return {"ok": false, "error": "insufficient_coin_for_fx_exchange", "required_cp": amount_cp}
		spread_cp = maxi(1, _mul_bp(amount_cp, spread_bp))
		var net_cp := maxi(1, amount_cp - spread_cp)
		var units_bought := maxi(1, (net_cp * BPS_MAX) / to_fx)

		st["coin_cp"] = int(st["coin_cp"]) - amount_cp
		cambist_vault_cp += amount_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -amount_cp)

		holdings[t_hex] = int(holdings.get(t_hex, 0)) + units_bought
		cost_basis[t_hex] = int(cost_basis.get(t_hex, 0)) + amount_cp
		cp_in = amount_cp
		foreign_units_delta = units_bought

	st["fx_trades_count"] = int(st["fx_trades_count"]) + 1
	var fx_id := _alloc_fx_id(player_slot, from_currency_id, to_currency_id)
	var trec := {
		"fx_id": fx_id,
		"player_slot": player_slot,
		"mode": mode,
		"from_currency_id": from_currency_id,
		"to_currency_id": to_currency_id,
		"from_code": String(cf["code"]),
		"to_code": String(ct["code"]),
		"amount_requested": amount_cp,
		"from_fx_bp": from_fx,
		"to_fx_bp": to_fx,
		"spread_bp": spread_bp,
		"spread_cp": spread_cp,
		"cp_in": cp_in,
		"cp_out": cp_out,
		"foreign_units_delta": foreign_units_delta,
		"realized_profit_cp": realized_profit_cp,
		"tick": current_tick,
	}
	fx_trades[fx_id] = trec

	_log_command(player_slot, &"cambist_exchange", to_currency_id,
		"%s %s->%s: units=%d spread=%d bp cp_in=%d cp_out=%d pnl=%+d cp" % [
			mode, String(cf["code"]), String(ct["code"]), foreign_units_delta, spread_bp, cp_in, cp_out, realized_profit_cp
		])
	return {
		"ok": true,
		"fx_id": fx_id,
		"mode": mode,
		"from_code": String(cf["code"]),
		"to_code": String(ct["code"]),
		"spread_bp": spread_bp,
		"spread_cp": spread_cp,
		"cp_in": cp_in,
		"cp_out": cp_out,
		"foreign_units_delta": foreign_units_delta,
		"realized_profit_cp": realized_profit_cp,
		"trade": trec.duplicate(true),
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_mint_item(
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
	var zzt := Time.get_ticks_usec()
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _sync_ledger_coin_delta:2022")
	var lst := ledger.slot_state(player_slot)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _sync_ledger_coin_delta:2023")
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_mint_notice(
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
		"now_ms": current_tick * 1000 + eid * 12000,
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


func _log_command(player_slot: int, op: StringName, currency_id: int, summary: String) -> void:
	var zzt := Time.get_ticks_usec()
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"currency_id": currency_id,
		"summary": summary,
	})


# ===================================================================== 7. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(export_state_dict())


static func _export_hex_table(tbl: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _export_hex_table:2078")
	for k: int in _sorted_int_keys(tbl):
		out[RealmRng.to_hex64(k)] = (tbl[k] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _export_hex_table:2080")
	return out


static func _import_hex_table(raw_v: Variant, id_field: String, label: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (raw_v is Dictionary):
		return {"ok": false, "error": "corrupt_%s_table" % label}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _import_hex_table:2086")
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _import_hex_table:2087")
	for hk: String in _sorted_str_keys(raw_v as Dictionary):
		var ev: Variant = (raw_v as Dictionary)[hk]
		if not (ev is Dictionary):
			return {"ok": false, "error": "corrupt_%s_entry:%s" % [label, hk]}
		var ed: Dictionary = (ev as Dictionary).duplicate(true)
		var eid := int(ed.get(id_field, 0))
		if RealmRng.to_hex64(eid) != hk:
			return {"ok": false, "error": "%s_key_mismatch:%s" % [label, hk]}
		out[eid] = ed
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd _import_hex_table:2096")
	return {"ok": true, "table": out}


## Exports complete pure-integer lossless `$i64` state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sl_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd export_state_dict:2102")
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd export_state_dict:2105")
	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"next_currency_seq": next_currency_seq,
		"next_batch_seq": next_batch_seq,
		"next_pyx_seq": next_pyx_seq,
		"next_bar_seq": next_bar_seq,
		"next_die_seq": next_die_seq,
		"next_fx_seq": next_fx_seq,
		"next_case_seq": next_case_seq,
		"next_event_seq": next_event_seq,
		"initial_vaults_cp": initial_vaults_cp,
		"crown_treasury_cp": crown_treasury_cp,
		"cambist_vault_cp": cambist_vault_cp,
		"bullion_market_vault_cp": bullion_market_vault_cp,
		"escrow_confiscated_cp": escrow_confiscated_cp,
		"total_seigniorage_minted_cp": total_seigniorage_minted_cp,
		"total_recoinage_retired_cp": total_recoinage_retired_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"currency_order": currency_order.duplicate(),
		"currencies": _export_hex_table(currencies),
		"mint_batches": _export_hex_table(mint_batches),
		"pyx_trials": _export_hex_table(pyx_trials),
		"assayed_bullion_bars": _export_hex_table(assayed_bullion_bars),
		"coining_dies": _export_hex_table(coining_dies),
		"fx_trades": _export_hex_table(fx_trades),
		"imported_mining_bullion_ids": imported_mining_bullion_ids.duplicate(true),
		"slots": sl_out,
		"counterfeit_docket": counterfeit_docket.duplicate(true),
		"pyx_indictment_docket": pyx_indictment_docket.duplicate(true),
		"gresham_history": gresham_history.duplicate(true),
		"command_history": command_history.duplicate(true),
	}


## Strictly validates & restores lossless `$i64` state from an exported dictionary.
func import_state_dict(snap_v: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dictionary"}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2148")
	var snap: Dictionary = snap_v
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2149")
	if String(snap.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2151")
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2154")
	var r_cur := _import_hex_table(snap.get("currencies", {}), "currency_id", "currencies")
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2155")
	if not bool(r_cur["ok"]):
		return r_cur
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2157")
	var r_bat := _import_hex_table(snap.get("mint_batches", {}), "batch_id", "mint_batches")
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2158")
	if not bool(r_bat["ok"]):
		return r_bat
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2160")
	var r_pyx := _import_hex_table(snap.get("pyx_trials", {}), "pyx_id", "pyx_trials")
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2161")
	if not bool(r_pyx["ok"]):
		return r_pyx
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2163")
	var r_bar := _import_hex_table(snap.get("assayed_bullion_bars", {}), "bar_id", "assayed_bullion_bars")
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2164")
	if not bool(r_bar["ok"]):
		return r_bar
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2166")
	var r_die := _import_hex_table(snap.get("coining_dies", {}), "die_id", "coining_dies")
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2167")
	if not bool(r_die["ok"]):
		return r_die
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2169")
	var r_fx := _import_hex_table(snap.get("fx_trades", {}), "fx_id", "fx_trades")
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2170")
	if not bool(r_fx["ok"]):
		return r_fx

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2173")
	var new_slots: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2174")
	var sl_in: Variant = snap.get("slots", {})
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2175")
	if not (sl_in is Dictionary):
		return {"ok": false, "error": "corrupt_slots_table"}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2177")
	for sk: String in _sorted_str_keys(sl_in as Dictionary):
		if not sk.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sk}
		var sl := sk.to_int()
		var sd_v: Variant = (sl_in as Dictionary)[sk]
		if not (sd_v is Dictionary):
			return {"ok": false, "error": "corrupt_slot_entry:%s" % sk}
		new_slots[sl] = (sd_v as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2186")
	world_seed = int(snap.get("world_seed", world_seed))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2187")
	current_tick = int(snap.get("current_tick", 0))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2188")
	current_year = int(snap.get("current_year", 1))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2189")
	current_day = int(snap.get("current_day", 1))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2190")
	next_currency_seq = int(snap.get("next_currency_seq", 1))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2191")
	next_batch_seq = int(snap.get("next_batch_seq", 1))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2192")
	next_pyx_seq = int(snap.get("next_pyx_seq", 1))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2193")
	next_bar_seq = int(snap.get("next_bar_seq", 1))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2194")
	next_die_seq = int(snap.get("next_die_seq", 1))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2195")
	next_fx_seq = int(snap.get("next_fx_seq", 1))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2196")
	next_case_seq = int(snap.get("next_case_seq", 1))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2197")
	next_event_seq = int(snap.get("next_event_seq", 1))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2198")
	initial_vaults_cp = int(snap.get("initial_vaults_cp", 0))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2199")
	crown_treasury_cp = int(snap.get("crown_treasury_cp", 0))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2200")
	cambist_vault_cp = int(snap.get("cambist_vault_cp", 0))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2201")
	bullion_market_vault_cp = int(snap.get("bullion_market_vault_cp", 0))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2202")
	escrow_confiscated_cp = int(snap.get("escrow_confiscated_cp", 0))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2203")
	total_seigniorage_minted_cp = int(snap.get("total_seigniorage_minted_cp", 0))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2204")
	total_recoinage_retired_cp = int(snap.get("total_recoinage_retired_cp", 0))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2205")
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2206")
	imported_mining_bullion_ids = (snap.get("imported_mining_bullion_ids", {}) as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2208")
	currency_order.clear()
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2209")
	for cv in (snap.get("currency_order", []) as Array):
		currency_order.append(int(cv))

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2212")
	currencies = r_cur["table"]
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2213")
	mint_batches = r_bat["table"]
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2214")
	pyx_trials = r_pyx["table"]
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2215")
	assayed_bullion_bars = r_bar["table"]
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2216")
	coining_dies = r_die["table"]
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2217")
	fx_trades = r_fx["table"]
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2218")
	slots = new_slots

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2220")
	counterfeit_docket.clear()
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2221")
	for cv in (snap.get("counterfeit_docket", []) as Array):
		if cv is Dictionary:
			counterfeit_docket.append((cv as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2225")
	pyx_indictment_docket.clear()
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2226")
	for pv in (snap.get("pyx_indictment_docket", []) as Array):
		if pv is Dictionary:
			pyx_indictment_docket.append((pv as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2230")
	gresham_history.clear()
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2231")
	for gv in (snap.get("gresham_history", []) as Array):
		if gv is Dictionary:
			gresham_history.append((gv as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2235")
	command_history.clear()
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2236")
	for cmv in (snap.get("command_history", []) as Array):
		if cmv is Dictionary:
			command_history.append((cmv as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd import_state_dict:2240")
	return {"ok": true, "state_hash": state_hash()}


## Packs RoyalMintSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (per-slot mint purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "royal_mint_save") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot_list: Array[int] = _sorted_int_keys(slots)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2247")
	if ledger != null:
		for lsl: int in ledger.active_slots():
			if not (lsl in slot_list):
				slot_list.append(lsl)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2251")
	slot_list.sort()
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2252")
	var slot_count := maxi(1, (slot_list[slot_list.size() - 1] + 1) if not slot_list.is_empty() else 1)

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2254")
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string("royal_mint_v1"),
		"game_build": "realmgdx-royal-mint-1",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": slot_count,
		"label": label,
	}

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2267")
	var chunks: Array = []
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2268")
	chunks.append(SaveGame.make_chunk("KNOB", PackedByteArray([1, 0, 0, 0])))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2269")
	chunks.append(SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_list)))

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2271")
	if ledger != null:
		var l_secs := ledger.to_ldgr_sections()
		if not l_secs.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", l_secs))

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2276")
	var econ_sections: Array = []
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2277")
	for sl: int in _sorted_int_keys(slots):
		econ_sections.append(SaveGame.slot_section(sl, {
			"format": "realm-royal-mint-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2282")
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2283")
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd pack_format3_envelope:2285")
	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into RoyalMintSim (+ optional ItemLedger).
static func unpack_format3_envelope(data: PackedByteArray, target_ledger: ItemLedger = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var env_res := SaveGame.read_envelope(data)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2291")
	if not bool(env_res["ok"]):
		return {
			"ok": false,
			"code": String(env_res.get("code", "envelope_error")),
			"error": String(env_res.get("error", "envelope_read_failed")),
			"sim": null,
		}
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2298")
	var env: Dictionary = env_res["envelope"]
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2299")
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2300")
	if not chunks_by_tag.has("ECON"):
		return {"ok": false, "code": "missing_econ", "error": "ECON chunk missing", "sim": null}

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2303")
	var econ_chunk: Dictionary = chunks_by_tag["ECON"]
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2304")
	var dsecs: Dictionary = econ_chunk.get("decoded_sections", {})
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2305")
	var shared_key := str(SaveGame.SHARED_SECTION)
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2306")
	if not dsecs.has(shared_key):
		return {"ok": false, "code": "missing_shared", "error": "ECON missing shared section 255", "sim": null}

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2309")
	var sim := RoyalMintSim.new()
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2310")
	var imp := sim.import_state_dict(dsecs[shared_key])
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2311")
	if not bool(imp["ok"]):
		return {"ok": false, "code": "import_failed", "error": String(imp["error"]), "sim": null}

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2314")
	for sl: int in _sorted_int_keys(sim.slots):
		var sk := str(sl)
		if dsecs.has(sk):
			var ssec: Dictionary = dsecs[sk]
			if ssec.has("slot_state") and ssec["slot_state"] is Dictionary:
				sim.slots[sl] = (ssec["slot_state"] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2321")
	var ledger_restored := false
	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2322")
	if target_ledger != null and chunks_by_tag.has("LDGR"):
		var l_res := target_ledger.load_ldgr_chunk(chunks_by_tag["LDGR"])
		if not bool(l_res["ok"]):
			return {"ok": false, "code": "ldgr_failed", "error": String(l_res["error"]), "sim": null}
		ledger_restored = true

	zzt = LoadTrace.zz(zzt, "royal_mint_sim.gd unpack_format3_envelope:2328")
	return {
		"ok": true,
		"code": "",
		"error": "",
		"sim": sim,
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
	}
