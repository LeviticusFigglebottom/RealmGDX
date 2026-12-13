class_name MarketAuctionSim
extends RefCounted
## Authoritative Pure Fixed-Point Integer Engine for Grand Estate Auctions, Merchant Cartels,
## Commodity Futures, Pawnshops & Debtor's Gaol natively inside `game/travel/auctions/`.
##
## Built strictly on canonical Step 0 `RealmRng`, `CommandOps`, `GameCommand`, `NoticeFeed`,
## `SaveGame` Format-3 (`ECON` mixed + `LDGR` slot chunks), live C++ `Chronicle` GDExtension,
## `ItemLedger` / `ItemModel` promoted `$i64` heirlooms, `HeraldryGenerator` noble/merchant house
## crests, `CaravanRouteSim` & `M8EconomySiege` & `WeatherClimateSim` commodity spot coupling,
## and `TrialSim` debtor/cartel magistrate writs.
##
## Core Pillars (100% pure fixed-point integer arithmetic — `cp` copper pence, `bp` basis points):
##   1. English & Sealed-Bid Estate Auctions:
##      - Multi-lot catalogues anchored to Chronicle settlements + real promoted `$i64` `ItemLedger`
##        heirlooms, archaeological relics, boss trophies & guild masterworks with appraisal certificates.
##      - Competitive rival NPC bidders (`NotablesV2` traits + wealth profiles + `HeraldryGenerator`
##        paddles + grudge/rivalry tracking when outbid), shill/cartel ring collusion detection &
##        fine/void remediation, escrow holds, instant outbid refunds, 500 bp buyer's premium &
##        live `ItemLedger` provenance transfer.
##   2. Merchant Cartels & Price-Fixing Rings:
##      - Named medieval syndicates (`Salt & Brine Syndicate`, `Ironmongers' Combine`,
##        `Baltic Amber & Spice Ring`, `Golden Sheaf Grain Factorate`) cornering commodities
##        (`markup_bp`), posting `NoticeFeed` scarcity notices, joinable, undercuttable via rival
##        caravan imports, or bustable via Magistrate Writ (`TrialSim` + fine + price relief).
##   3. Commodity Futures & Caravan/Weather Hedging:
##      - Long & Short forward contracts (`grain`, `iron`, `salt`, `wool`, `timber`, `spice`)
##        maturing in `N` days; settles contracted strike vs live spot driven by `CaravanRouteSim`
##        caravan arrival/ambush, `M8EconomySiege` siege/famine, `WeatherClimateSim` storms/harvests
##        & cartel cornering — real clearinghouse profit payout vs margin call!
##   4. Pawnshops, Collateralized Loans & Debtor's Gaol:
##      - Pawn any `$i64` `ItemLedger` heirloom at `6000 bp` LTV + `400 bp`/week interest; redeem
##        cleanly before grace expiry OR default -> heirloom forfeits automatically straight onto
##        the next Estate Auction block! Unpaid unsecured bond/margin debt triggers Debtor's Gaol
##        custody with pay-bail, work-off, or co-op friend Slot 1 bailout releasing Slot 0!
##   5. Exact Zero-Sum Coin Conservation + Strict 2P Isolation + Lossless `$i64` Format-3 `.rlmsav`:
##      - ZERO raw keys, ZERO player singletons, ZERO raw RNG, ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-market-auctions/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const MAX_SLOT := 254

const BUYERS_PREMIUM_BPS := 500         # 5.00% auction house buyer's premium
const MIN_BID_INCREMENT_BPS := 500      # 5.00% minimum English bid step
const PAWN_LTV_BPS := 6000              # 60.00% loan-to-value collateral advance
const PAWN_WEEKLY_INTEREST_BPS := 400   # 4.00% weekly pawn interest
const PAWN_DEFAULT_GRACE_DAYS := 14     # 2-week redemption grace window
const FUTURES_MARGIN_BPS := 2500        # 25.00% initial margin posted to clearinghouse
const WORK_OFF_CP_PER_DAY := 35         # Debtor's Gaol labor credit per day served
const CARTEL_JOIN_DUES_CP := 180
const CARTEL_UNDERCUT_COST_CP := 160
const CARTEL_BUST_REWARD_CP := 140
const COLLUSION_FINE_CP := 240

## Trait indices matching `NotablesV2Sim` / SIM_CONTRACT §7.1:
## ["bold", "kind", "honest", "greedy", "pious", "ambitious", "loyal", "hot"]
const T_BOLD := 0
const T_KIND := 1
const T_HONEST := 2
const T_GREEDY := 3
const T_PIOUS := 4
const T_AMBITIOUS := 5
const T_LOYAL := 6
const T_HOT := 7

const COMMODITY_ORDER: Array[String] = [
	"grain",
	"iron",
	"salt",
	"wool",
	"timber",
	"spice",
]

const COMMODITY_SPECS := {
	"grain":  {"id": "grain",  "label": "Malted Barley & Wheat",  "base_cp": 20, "caravan_key": "grain",  "weather_sens_bps": 12000},
	"iron":   {"id": "iron",   "label": "Stamped Iron Ingots",    "base_cp": 48, "caravan_key": "iron",   "weather_sens_bps": 6500},
	"salt":   {"id": "salt",   "label": "Cured Mine-Salt Casks",  "base_cp": 36, "caravan_key": "salt",   "weather_sens_bps": 8500},
	"wool":   {"id": "wool",   "label": "Fleece & Loomed Wool",   "base_cp": 32, "caravan_key": "cloth",  "weather_sens_bps": 9500},
	"timber": {"id": "timber", "label": "Seasoned Oak Beams",     "base_cp": 28, "caravan_key": "timber", "weather_sens_bps": 8000},
	"spice":  {"id": "spice",  "label": "Saffron & Baltic Amber", "base_cp": 68, "caravan_key": "spices", "weather_sens_bps": 11000},
}

const DEFAULT_CARTEL_SPECS: Array[Dictionary] = [
	{
		"key": "salt_brine_syndicate",
		"name": "Salt & Brine Syndicate",
		"commodity": "salt",
		"motto": "No Curing Without Our Seal",
		"init_treasury_cp": 2400,
		"default_markup_bp": 3500,
	},
	{
		"key": "ironmongers_combine",
		"name": "Ironmongers' Combine",
		"commodity": "iron",
		"motto": "Every Anvil Pays Its Tithe",
		"init_treasury_cp": 2800,
		"default_markup_bp": 3000,
	},
	{
		"key": "baltic_amber_ring",
		"name": "Baltic Amber & Spice Ring",
		"commodity": "spice",
		"motto": "Gold Follows the Scent",
		"init_treasury_cp": 3200,
		"default_markup_bp": 4000,
	},
	{
		"key": "golden_sheaf_factorate",
		"name": "Golden Sheaf Grain Factorate",
		"commodity": "grain",
		"motto": "Who Holds the Granary Holds the Crown",
		"init_treasury_cp": 2200,
		"default_markup_bp": 2800,
	},
]

const VALID_AUCTION_MODES: Array[String] = ["english", "sealed_bid"]
const VALID_FUTURES_SIDES: Array[String] = ["long", "short"]
const VALID_CARTEL_ACTIONS: Array[String] = ["join", "undercut", "magistrate_bust"]
const VALID_GAOL_METHODS: Array[String] = ["pay_bail", "work_off", "friend_bailout"]

## Exact 9 Slot-Scoped CommandOps (Route.SIM)
const AUCTION_COMMANDS := [
	[&"auction_place_bid",        ["lot_id", "bid_cp"],                                          {"lot_id": TYPE_INT, "bid_cp": TYPE_INT}],
	[&"auction_submit_sealed_bid",["lot_id", "bid_cp"],                                          {"lot_id": TYPE_INT, "bid_cp": TYPE_INT}],
	[&"auction_settle_lot",       ["lot_id"],                                                    {"lot_id": TYPE_INT}],
	[&"cartel_action",            ["cartel_id", "action"],                                       {"cartel_id": TYPE_INT, "action": TYPE_STRING}],
	[&"futures_open_contract",    ["settlement_id", "commodity", "side", "qty", "maturity_days"], {"settlement_id": TYPE_INT, "commodity": TYPE_STRING, "side": TYPE_STRING, "qty": TYPE_INT, "maturity_days": TYPE_INT}],
	[&"futures_settle_contract",  ["contract_id"],                                               {"contract_id": TYPE_INT}],
	[&"pawn_pledge_heirloom",     ["settlement_id", "item_id"],                                  {"settlement_id": TYPE_INT, "item_id": TYPE_INT}],
	[&"pawn_redeem_ticket",       ["ticket_id"],                                                 {"ticket_id": TYPE_INT}],
	[&"gaol_resolve_custody",     ["target_slot", "method"],                                     {"target_slot": TYPE_INT, "method": TYPE_STRING}],
]

# ==============================================================================
# SIMULATION STATE (100% PURE FIXED-POINT INTEGER — ZERO FLOAT NONDETERMINISM)
# ==============================================================================

var world_seed: int = 8686868686868686
var current_tick: int = 1440
var current_day: int = 1
var current_year: int = 314
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

# External live subsystem hooks (optional at runtime; wired directly in live gameplay & tests)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var caravan_sim: CaravanRouteSim = null
var m8_economy: M8EconomySiege = null
var weather_sim: WeatherClimateSim = null
var trial_sim: TrialSim = null

# Zero-sum institutional coin vaults (copper pence `cp`)
var escrow_vault_cp: int = 0
var auction_house_treasury_cp: int = 5000
var magistrate_treasury_cp: int = 3000
var pawn_vault_cp: int = 12000
var futures_clearinghouse_cp: int = 25000
var total_minted_cp: int = 45000  # Exact sum of all initial vaults + joined purses!

# Anchored Chronicle world tables
var realms: Dictionary = {}              # int realm_id -> Dictionary
var settlements: Dictionary = {}         # int settlement_id -> Dictionary
var npc_bidders: Dictionary = {}         # int bidder_id ($i64) -> Dictionary
var house_crests: Dictionary = {}        # int key_id -> HeraldryGenerator arms Dictionary

# Active Domain Registries (keyed by $i64 int IDs)
var auctions: Dictionary = {}            # int auction_id -> Dictionary
var lots: Dictionary = {}                # int lot_id -> Dictionary
var cartels: Dictionary = {}             # int cartel_id -> Dictionary
var futures_contracts: Dictionary = {}   # int contract_id -> Dictionary
var pawn_tickets: Dictionary = {}        # int ticket_id -> Dictionary
var unsecured_bonds: Dictionary = {}     # int bond_id -> Dictionary
var gaol_writs: Dictionary = {}          # int writ_id -> Dictionary

# Losslessly serialized ItemModel escrows (item_id: int -> ItemModel.to_save_dict())
var auction_item_escrow: Dictionary = {} # int item_id -> Dictionary (ItemModel serialized)
var pawn_item_escrow: Dictionary = {}    # int item_id -> Dictionary (ItemModel serialized)
var npc_acquired_items: Dictionary = {}  # int item_id -> Dictionary (ItemModel serialized)

# Strictly isolated per-slot ledgers (int slot 0..254 -> Dictionary)
var slots: Dictionary = {}

# Append-only chronological audit & history logs
var hammer_log: Array[Dictionary] = []
var collusion_audit_log: Array[Dictionary] = []
var cartel_log: Array[Dictionary] = []
var futures_log: Array[Dictionary] = []
var gaol_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# Deterministic monotonic sequence counters
var next_auction_seq: int = 1
var next_lot_seq: int = 1
var next_bid_seq: int = 1
var next_cartel_seq: int = 1
var next_contract_seq: int = 1
var next_ticket_seq: int = 1
var next_bond_seq: int = 1
var next_writ_seq: int = 1
var next_bidder_seq: int = 1
var next_event_seq: int = 1


func _init(p_world_seed: int = 8686868686868686, p_start_tick: int = 1440, p_start_year: int = 314) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	current_day = maxi(1, current_tick / 1440)
	current_year = maxi(1, p_start_year)
	total_minted_cp = auction_house_treasury_cp + magistrate_treasury_cp + pawn_vault_cp + futures_clearinghouse_cp
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in AUCTION_COMMANDS:
		if not CommandOps.register(row[0] as StringName, CommandOps.Route.SIM, row[1] as Array, row[2] as Dictionary):
			all_ok = false
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	return (v is int) and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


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


static func _mul_bps(amount: int, bps: int) -> int:
	return (amount * bps + (BPS_SCALE / 2)) / BPS_SCALE


func _alloc_i64_id(domain_bit: int, stream_id: int, seq: int, salt: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, salt ^ (seq * 104729), stream_id, seq, current_tick)
	# Strictly positive 64-bit integer > 2^53-1 so every save exercises lossless `$i64`!
	return (1 << domain_bit) | (mix & 0x01FFFFFFFFFFFFFF)


# ==============================================================================
# LIVE SUBSYSTEM HOOK ATTACHMENT
# ==============================================================================

func attach_notice_feed(nf: NoticeFeed) -> void:
	notice_feed = nf
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


func attach_caravan_sim(csim: CaravanRouteSim) -> void:
	caravan_sim = csim


func attach_m8_economy(econ: M8EconomySiege) -> void:
	m8_economy = econ


func attach_weather_sim(wsim: WeatherClimateSim) -> void:
	weather_sim = wsim


func attach_trial_sim(tsim: TrialSim) -> void:
	trial_sim = tsim


# ==============================================================================
# ZERO-SUM COIN CONSERVATION AUDIT & PLAYER SLOT LIFECYCLE (2P ISOLATED)
# ==============================================================================

func verify_coin_conservation() -> Dictionary:
	var slots_sum := 0
	for sl: int in _sorted_int_keys(slots):
		slots_sum += int((slots[sl] as Dictionary)["coin_cp"])
	var npc_sum := 0
	for bid: int in _sorted_int_keys(npc_bidders):
		npc_sum += int((npc_bidders[bid] as Dictionary)["purse_cp"])
	var cartel_sum := 0
	for cid: int in _sorted_int_keys(cartels):
		cartel_sum += int((cartels[cid] as Dictionary)["treasury_cp"])
	var current_total := slots_sum + npc_sum + cartel_sum + escrow_vault_cp \
		+ auction_house_treasury_cp + magistrate_treasury_cp + pawn_vault_cp + futures_clearinghouse_cp
	var drift := current_total - total_minted_cp
	return {
		"ok": drift == 0,
		"drift_cp": drift,
		"total_minted_cp": total_minted_cp,
		"current_total_cp": current_total,
		"slots_cp": slots_sum,
		"npcs_cp": npc_sum,
		"cartels_cp": cartel_sum,
		"escrow_vault_cp": escrow_vault_cp,
		"auction_house_treasury_cp": auction_house_treasury_cp,
		"magistrate_treasury_cp": magistrate_treasury_cp,
		"pawn_vault_cp": pawn_vault_cp,
		"futures_clearinghouse_cp": futures_clearinghouse_cp,
	}


func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	home_settlement_id: int = 0,
	start_coin_cp: int = 1200,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot_id"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	if slots.has(slot_id):
		return {"ok": false, "error": "slot_already_joined"}

	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Merchant_%d" % slot_id
	var sid := home_settlement_id
	if sid == 0 and not settlements.is_empty():
		sid = _sorted_int_keys(settlements)[0]
	var house_arms := HeraldryGenerator.generate_arms(world_seed, person_id ^ (slot_id * 7919 + 17), culture_id, {
		"entity_kind": "dynasty",
		"entity_name": "House %s" % clean_name.split(" ", false)[-1],
	})
	house_crests[person_id] = house_arms

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": culture_id,
		"home_settlement_id": sid,
		"paddle_no": 100 + slot_id,
		"house_arms": house_arms,
		"coin_cp": start_coin_cp,
		"escrow_locked_cp": 0,
		"lots_won": 0,
		"lots_consigned": 0,
		"premiums_paid_cp": 0,
		"cartel_memberships": [],       # Array[int] ($i64 cartel_ids)
		"cartels_busted": 0,
		"cartels_undercut": 0,
		"futures_realized_pnl_cp": 0,
		"margin_calls_suffered": 0,
		"pawn_tickets_redeemed": 0,
		"pawn_tickets_defaulted": 0,
		"unpaid_debt_cp": 0,
		"in_debtors_gaol": false,
		"gaol_settlement_id": 0,
		"gaol_debt_cp": 0,
		"gaol_days_served": 0,
		"gaol_writ_id": 0,
		"bailouts_funded": 0,
		"command_seq": 0,
	}
	total_minted_cp += start_coin_cp

	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "name": clean_name, "paddle_no": 100 + slot_id}


func has_slot(slot_id: int) -> bool:
	return slots.has(slot_id)


func is_slot_active(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for sl: int in _sorted_int_keys(slots):
		if is_slot_active(sl):
			out.append(sl)
	return out


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func slot_hash(slot_id: int) -> String:
	if not slots.has(slot_id):
		return ""
	return RealmRng.hash_variant(slots[slot_id])


# ==============================================================================
# 1. LIVE C++ CHRONICLE, HERALDRY & RIVAL NPC BIDDER ANCHORING
# ==============================================================================

## Anchors settlements, realms, guild seats, merchant cartels & competitive NPC bidders directly
## from a live C++ `Chronicle` GDExtension instance + `HeraldryGenerator` noble house crests!
func sync_from_chronicle(chronicle: Object, opts: Dictionary = {}) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}
	for req_m: String in ["get_realms", "get_settlements", "get_notables"]:
		if not chronicle.has_method(req_m):
			return {"ok": false, "error": "invalid_chronicle_missing:%s" % req_m}

	var not_limit := clampi(int(opts.get("notable_limit", 28)), 4, 96)
	var data_dir := String(opts.get("data_dir", ""))

	var ch_seed := int(chronicle.call(&"get_seed")) if chronicle.has_method(&"get_seed") else world_seed
	var ch_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""
	var ch_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	var ch_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if ch_tick > 0:
		current_tick = maxi(current_tick, ch_tick)
		current_day = maxi(1, current_tick / 1440)
	if ch_year > 0:
		current_year = maxi(current_year, ch_year)

	var raw_realms: Variant = chronicle.call(&"get_realms")
	var raw_setts: Variant = chronicle.call(&"get_settlements")
	var raw_nots: Variant = chronicle.call(&"get_notables", not_limit)
	if not (raw_realms is Array) or not (raw_setts is Array) or not (raw_nots is Array):
		return {"ok": false, "error": "chronicle_non_array_tables"}
	if (raw_setts as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	# Reclaim prior NPC & cartel minted capital cleanly before resyncing
	for bid: int in _sorted_int_keys(npc_bidders):
		total_minted_cp -= int((npc_bidders[bid] as Dictionary)["purse_cp"])
	for cid: int in _sorted_int_keys(cartels):
		total_minted_cp -= int((cartels[cid] as Dictionary)["treasury_cp"])

	realms.clear()
	settlements.clear()
	npc_bidders.clear()
	cartels.clear()
	house_crests.clear()
	chronicle_bound = true
	chronicle_state_hash = ch_hash

	# 1. Load Chronicle realms & faction heraldry
	var sorted_realms: Array[Dictionary] = []
	for rv in (raw_realms as Array):
		if rv is Dictionary and (rv as Dictionary).has("id"):
			sorted_realms.append(rv as Dictionary)
	sorted_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	for rd: Dictionary in sorted_realms:
		var rid := int(rd["id"])
		var cid := "imperial"
		var cap_id := int(rd.get("capital", 0))
		if cap_id != 0 and chronicle.has_method(&"get_site_descriptor"):
			var sd_v: Variant = chronicle.call(&"get_site_descriptor", cap_id)
			if sd_v is Dictionary and (sd_v as Dictionary).has("culture"):
				cid = HeraldryGenerator.culture_id_from_index(int((sd_v as Dictionary)["culture"]), data_dir)
		var r_arms := HeraldryGenerator.generate_for_faction(rd, ch_seed, cid, {"data_dir": data_dir})
		house_crests[rid] = r_arms
		realms[rid] = {
			"id": rid,
			"name": String(rd.get("name", "Realm %d" % rid)),
			"alive": bool(rd.get("alive", true)),
			"capital_id": cap_id,
			"culture_id": cid,
			"arms_hash": String(r_arms.get("arms_hash", "")),
		}

	# 2. Load Chronicle settlements & initialize commodity base spot tables + guild seats
	var sorted_setts: Array[Dictionary] = []
	for sv in (raw_setts as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			sorted_setts.append(sv as Dictionary)
	sorted_setts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	for si in sorted_setts.size():
		var sd: Dictionary = sorted_setts[si]
		var sid := int(sd["id"])
		var owner_rid := int(sd.get("owner", 0))
		var cid := String((realms.get(owner_rid, {}) as Dictionary).get("culture_id", "hearthfolk"))
		if chronicle.has_method(&"get_site_descriptor"):
			var sdesc: Variant = chronicle.call(&"get_site_descriptor", sid)
			if sdesc is Dictionary and (sdesc as Dictionary).has("culture"):
				cid = HeraldryGenerator.culture_id_from_index(int((sdesc as Dictionary)["culture"]), data_dir)
		var base_bps := {}
		for ci in COMMODITY_ORDER.size():
			var gid: String = COMMODITY_ORDER[ci]
			var jit := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_ECO_PRICE, 200 + ci, 0, -450, 450)
			base_bps[gid] = BPS_SCALE + jit
		settlements[sid] = {
			"id": sid,
			"name": String(sd.get("name", "Market %d" % sid)),
			"owner_realm_id": owner_rid,
			"culture_id": cid,
			"population": maxi(80, int(sd.get("population", 280))),
			"tier": maxi(1, int(sd.get("tier", 2))),
			"guild_seat": (si < 4),
			"base_price_bps": base_bps,
			"harvest_shock_bps": 0,
			"local_shock_by_good_bps": {},
			"chronicle_bound": true,
		}

	var sids := _sorted_int_keys(settlements)
	var primary_sid := sids[0]

	# 3. Anchor rival NPC bidders from real Chronicle notables with distinct wealth profiles & Heraldry paddles!
	var sorted_nots: Array[Dictionary] = []
	for nv in (raw_nots as Array):
		if nv is Dictionary and (nv as Dictionary).has("id"):
			sorted_nots.append(nv as Dictionary)
	sorted_nots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var bidder_cap := mini(8, sorted_nots.size())
	for bi in bidder_cap:
		var nd: Dictionary = sorted_nots[bi]
		var raw_nid := int(nd["id"])
		var nname := String(nd.get("name", "Patron #%d" % (bi + 1))).strip_edges()
		if nname == "":
			nname = "Patron #%d" % (bi + 1)
		var home_sid := int(nd.get("residence", primary_sid))
		if not settlements.has(home_sid):
			home_sid = sids[bi % sids.size()]
		var traits := _extract_traits(nd.get("traits", []))
		var cult := String((settlements[home_sid] as Dictionary)["culture_id"])
		var parts := nname.split(" ", false)
		var house_label := "House %s" % (parts[-1] if parts.size() >= 2 else nname)
		var wealth_tier := 1 + (bi % 3)  # 1=bourgeois factor, 2=guild magnate, 3=grand noble collector
		var purse := 1800 + wealth_tier * 1400 + RealmRng.draw_int_range(world_seed, raw_nid, RealmRng.STREAM_ECO_TRADE, 55, bi, 0, 900)
		var max_val_bps := 11500 + wealth_tier * 1200 + maxi(0, traits[T_GREEDY]) * 18 + maxi(0, traits[T_AMBITIOUS]) * 16
		var bidder_id := _alloc_i64_id(58, RealmRng.STREAM_SYS_ID_SALT, next_bidder_seq, raw_nid)
		next_bidder_seq += 1
		var arms := HeraldryGenerator.generate_arms(ch_seed, raw_nid, cult, {
			"data_dir": data_dir,
			"entity_kind": "dynasty",
			"entity_name": house_label,
		})
		house_crests[bidder_id] = arms
		npc_bidders[bidder_id] = {
			"bidder_id": bidder_id,
			"chronicle_notable_id": raw_nid,
			"name": nname,
			"house_name": house_label,
			"role": String(nd.get("role", "merchant_noble")),
			"settlement_id": home_sid,
			"culture_id": cult,
			"paddle_no": 10 + bi,
			"wealth_tier": wealth_tier,
			"purse_cp": purse,
			"escrow_locked_cp": 0,
			"max_valuation_bps": clampi(max_val_bps, 10500, 19500),
			"aggression_bps": clampi(5500 + traits[T_BOLD] * 25 + traits[T_AMBITIOUS] * 20, 2500, 9500),
			"honest": traits[T_HONEST],
			"greedy": traits[T_GREEDY],
			"traits": traits,
			"house_arms": arms,
			"grudge_by_slot": {},      # str(slot_id) -> int grudge_pts (0..100)
			"lots_won": 0,
			"cartel_id": 0,
			"is_shill_suspect": false,
		}
		total_minted_cp += purse

	# 4. Seed the 4 named Medieval Merchant Cartels anchored to Chronicle settlements!
	var bidder_ids := _sorted_int_keys(npc_bidders)
	for ci in DEFAULT_CARTEL_SPECS.size():
		var cspec: Dictionary = DEFAULT_CARTEL_SPECS[ci]
		var anchor_sid := sids[ci % sids.size()]
		var cartel_id := _alloc_i64_id(59, RealmRng.STREAM_ECO_TRADE, next_cartel_seq, anchor_sid ^ (ci + 19))
		next_cartel_seq += 1
		var init_treas := int(cspec["init_treasury_cp"])
		var member_npcs: Array[int] = []
		if bidder_ids.size() >= 2:
			var m1 := bidder_ids[(ci * 2) % bidder_ids.size()]
			var m2 := bidder_ids[(ci * 2 + 1) % bidder_ids.size()]
			member_npcs.append(m1)
			if m2 != m1:
				member_npcs.append(m2)
			(npc_bidders[m1] as Dictionary)["cartel_id"] = cartel_id
			if m2 != m1:
				(npc_bidders[m2] as Dictionary)["cartel_id"] = cartel_id
		cartels[cartel_id] = {
			"cartel_id": cartel_id,
			"key": String(cspec["key"]),
			"name": String(cspec["name"]),
			"motto": String(cspec["motto"]),
			"commodity": String(cspec["commodity"]),
			"settlement_id": anchor_sid,
			"settlement_name": String((settlements[anchor_sid] as Dictionary)["name"]),
			"treasury_cp": init_treas,
			"markup_bp": 0,
			"corner_active": false,
			"busted": false,
			"bust_count": 0,
			"undercut_count": 0,
			"member_npc_ids": member_npcs,
			"member_slots": [],
			"fines_paid_cp": 0,
		}
		total_minted_cp += init_treas

	return {
		"ok": true,
		"realms_loaded": realms.size(),
		"settlements_loaded": settlements.size(),
		"npc_bidders_loaded": npc_bidders.size(),
		"cartels_seeded": cartels.size(),
		"chronicle_state_hash": chronicle_state_hash,
	}


static func _extract_traits(t_src: Variant) -> Array[int]:
	var out: Array[int] = []
	if t_src is PackedInt32Array or t_src is Array:
		for tv in t_src:
			out.append(clampi(int(tv), -100, 100))
	while out.size() < 8:
		out.append(0)
	return out


func list_settlement_ids() -> Array[int]:
	return _sorted_int_keys(settlements)


func get_settlement(settlement_id: int) -> Dictionary:
	if not settlements.has(settlement_id):
		return {}
	return (settlements[settlement_id] as Dictionary).duplicate(true)


func list_npc_bidder_ids() -> Array[int]:
	return _sorted_int_keys(npc_bidders)


func get_npc_bidder(bidder_id: int) -> Dictionary:
	if not npc_bidders.has(bidder_id):
		return {}
	return (npc_bidders[bidder_id] as Dictionary).duplicate(true)


func list_cartel_ids() -> Array[int]:
	return _sorted_int_keys(cartels)


func get_cartel(cartel_id: int) -> Dictionary:
	if not cartels.has(cartel_id):
		return {}
	return (cartels[cartel_id] as Dictionary).duplicate(true)


func find_cartel_by_key(key: String) -> int:
	for cid: int in _sorted_int_keys(cartels):
		if String((cartels[cid] as Dictionary)["key"]) == key:
			return cid
	return 0


# ==============================================================================
# AUTHORITATIVE SLOT-SCOPED COMMAND DISPATCHER (`CommandBus` / `GameCommand`)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot_id) or not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_or_invalid_slot"}
	var schema_err := CommandOps.check_args(op, args)
	if schema_err != "":
		return {"ok": false, "error": "schema_error:%s" % schema_err}

	var res: Dictionary
	match op:
		&"auction_place_bid":
			res = place_english_bid(slot_id, int(args["lot_id"]), int(args["bid_cp"]))
		&"auction_submit_sealed_bid":
			res = submit_sealed_bid(slot_id, int(args["lot_id"]), int(args["bid_cp"]))
		&"auction_settle_lot":
			res = settle_lot(int(args["lot_id"]), slot_id)
		&"cartel_action":
			res = execute_cartel_action(slot_id, int(args["cartel_id"]), String(args["action"]))
		&"futures_open_contract":
			res = open_futures_contract(
				slot_id,
				int(args["settlement_id"]),
				String(args["commodity"]),
				String(args["side"]),
				int(args["qty"]),
				int(args["maturity_days"])
			)
		&"futures_settle_contract":
			res = settle_futures_contract(int(args["contract_id"]), bool(args.get("force_early", false)))
		&"pawn_pledge_heirloom":
			res = pledge_pawn_heirloom(slot_id, int(args["settlement_id"]), int(args["item_id"]), int(args.get("grace_days", PAWN_DEFAULT_GRACE_DAYS)))
		&"pawn_redeem_ticket":
			res = redeem_pawn_ticket(slot_id, int(args["ticket_id"]))
		&"gaol_resolve_custody":
			res = resolve_gaol_custody(slot_id, int(args["target_slot"]), String(args["method"]), int(args.get("days", 1)))
		_:
			return {"ok": false, "error": "unknown_auction_op:%s" % String(op)}

	if bool(res.get("ok", false)):
		var st: Dictionary = slots[slot_id]
		st["command_seq"] = int(st["command_seq"]) + 1
		current_tick += 1
		command_history.append({
			"slot_id": slot_id,
			"seq": int(st["command_seq"]),
			"tick": current_tick,
			"day": current_day,
			"op": String(op),
		})
	return res


# ==============================================================================
# 2. REAL ITEMLEDGER PROMOTED $i64 HEIRLOOM MINTING & ESTATE AUCTIONS
# ==============================================================================

## Mints a real promoted `$i64` `ItemModel` heirloom/relic directly into `item_ledger` for `slot_id`.
func mint_heirloom_to_slot(slot_id: int, spec: Dictionary) -> Dictionary:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return {"ok": false, "error": "item_ledger_slot_inactive"}
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var iid: int = item_ledger._alloc_item_id(slot_id)
	var title := String(spec.get("display_name", "Gilded Sovereign Chalice")).strip_edges()
	var loot_id := String(spec.get("loot_id", "estate_relic_chalice"))
	var appraisal_cp := maxi(100, int(spec.get("appraisal_cp", 600)))
	var origin_setl := String(spec.get("origin_settlement", String(ldst.get("settlement", "Highgate"))))
	var provenance_cert := RealmRng.hash_variant([world_seed, iid, loot_id, title, appraisal_cp, origin_setl]).substr(0, 16)
	var loot_row := {
		"display_name": title,
		"appraisal_cp": appraisal_cp,
		"provenance_cert": provenance_cert,
		"category": String(spec.get("category", "heirloom_relic")),
		"tags": ["estate_auction", "promoted_heirloom", String(spec.get("category", "relic"))],
		"uses": ["display", "collateral", "auction_lot"],
		"doc": "Appraised %s from %s (cert %s, est. %d cp)." % [title, origin_setl, provenance_cert, appraisal_cp],
		"value": float(appraisal_cp),
	}
	var item := ItemModel.create_loot_unique(iid, loot_id, loot_row, {
		"world_seed": world_seed,
		"maker_id": int(spec.get("maker_id", int(ldst["person_id"]))),
		"maker_name": String(spec.get("maker_name", String(ldst["name"]))),
		"origin_settlement": origin_setl,
		"display_name": title,
		"weight_kg": float(spec.get("weight_kg", 1.2)),
		"volume_l": float(spec.get("volume_l", 1.0)),
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(ldst["person_id"]),
		"holder_id": int(ldst["person_id"]),
		"looter_name": String(ldst["name"]),
		"found_place": origin_setl,
	})
	item.promote(
		"estate_heirloom:%s" % String(spec.get("category", "relic")),
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(ldst["person_id"]),
		String(ldst["name"]),
		origin_setl
	)
	(ldst["items"] as Dictionary)[iid] = item
	item_ledger._track_promotion(ldst, iid)
	item_ledger._recompute_encumbrance(ldst)
	return {
		"ok": true,
		"item_id": iid,
		"display_name": item.display_name,
		"appraisal_cp": appraisal_cp,
		"provenance_cert": provenance_cert,
		"promoted": item.promoted,
	}


## Opens a Grand Estate Auction catalogue anchored to a Chronicle settlement.
func open_estate_auction(settlement_id: int, title: String = "", duration_days: int = 3) -> Dictionary:
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown_settlement"}
	var s: Dictionary = settlements[settlement_id]
	var aid := _alloc_i64_id(60, RealmRng.STREAM_ECO_TRADE, next_auction_seq, settlement_id)
	next_auction_seq += 1
	var clean_title := title.strip_edges()
	if clean_title == "":
		clean_title = "Grand Estate Sale of %s" % String(s["name"])
	var rec := {
		"auction_id": aid,
		"settlement_id": settlement_id,
		"settlement_name": String(s["name"]),
		"title": clean_title,
		"opened_day": current_day,
		"closing_day": current_day + maxi(1, duration_days),
		"status": "open",
		"lot_ids": [],  # Array[int] ($i64)
	}
	auctions[aid] = rec
	return {"ok": true, "auction_id": aid, "auction": rec.duplicate(true)}


func _get_or_open_settlement_auction(settlement_id: int) -> int:
	for aid: int in _sorted_int_keys(auctions):
		var a: Dictionary = auctions[aid]
		if int(a["settlement_id"]) == settlement_id and String(a["status"]) == "open":
			return aid
	var opened := open_estate_auction(settlement_id)
	return int(opened.get("auction_id", 0))


## Consigns a real promoted `$i64` `ItemLedger` item from `slot_id` onto an open Estate Auction!
func consign_ledger_item(
	slot_id: int,
	auction_id: int,
	item_id: int,
	reserve_cp: int,
	auction_mode: String = "english"
) -> Dictionary:
	if not is_valid_slot(slot_id) or not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not auctions.has(auction_id) or String((auctions[auction_id] as Dictionary)["status"]) != "open":
		return {"ok": false, "error": "auction_not_open"}
	if not (auction_mode in VALID_AUCTION_MODES):
		return {"ok": false, "error": "invalid_auction_mode"}
	if reserve_cp < 20:
		return {"ok": false, "error": "reserve_too_low"}
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return {"ok": false, "error": "item_ledger_required"}

	var item: ItemModel = item_ledger.get_item(slot_id, item_id)
	if item == null:
		return {"ok": false, "error": "item_not_in_slot_ledger"}

	# Pull real ItemModel cleanly out of player slot's ItemLedger into Auction House escrow!
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	item_ledger._remove_item_from_all_containers(ldst, item_id)
	var eq: Dictionary = ldst["equipment"]
	for ek: String in eq:
		if int(eq[ek]) == item_id:
			eq[ek] = 0
	(ldst["items"] as Dictionary).erase(item_id)
	(ldst["promoted_item_ids"] as Array).erase(item_id)
	item_ledger._recompute_encumbrance(ldst)

	var appraisal_cp := _appraise_item_model_cp(item, reserve_cp)
	var cert_hash := RealmRng.hash_variant([world_seed, item_id, item.display_name, appraisal_cp, current_tick]).substr(0, 16)
	auction_item_escrow[item_id] = item.to_save_dict()

	var sl: Dictionary = slots[slot_id]
	sl["lots_consigned"] = int(sl["lots_consigned"]) + 1
	return _register_lot(auction_id, {
		"item_id": item_id,
		"item_name": item.display_name,
		"item_category": String(item.craft_profile.get("category", item.template_kind)),
		"promoted": item.promoted,
		"appraisal_cp": appraisal_cp,
		"provenance_cert": cert_hash,
		"reserve_cp": reserve_cp,
		"auction_mode": auction_mode,
		"consignor_kind": "slot",
		"consignor_slot": slot_id,
		"consignor_name": String(sl["name"]),
		"origin_kind": "player_consignment",
	})


## Lists a House-curated estate heirloom lot (also backed by a real `$i64` `ItemModel` in escrow!).
func list_estate_curated_lot(auction_id: int, spec: Dictionary) -> Dictionary:
	if not auctions.has(auction_id) or String((auctions[auction_id] as Dictionary)["status"]) != "open":
		return {"ok": false, "error": "auction_not_open"}
	var mode := String(spec.get("auction_mode", "english"))
	if not (mode in VALID_AUCTION_MODES):
		return {"ok": false, "error": "invalid_auction_mode"}
	var auc: Dictionary = auctions[auction_id]
	var iid := _alloc_i64_id(62, RealmRng.STREAM_CNT_LOOT, next_lot_seq, auction_id)
	var title := String(spec.get("display_name", "Crown Reliquary Chalice of Old Valen"))
	var appraisal_cp := maxi(120, int(spec.get("appraisal_cp", 650)))
	var reserve_cp := maxi(50, int(spec.get("reserve_cp", (appraisal_cp * 6500) / BPS_SCALE)))
	var cert_hash := RealmRng.hash_variant([world_seed, iid, title, appraisal_cp]).substr(0, 16)
	var loot_row := {
		"display_name": title,
		"appraisal_cp": appraisal_cp,
		"provenance_cert": cert_hash,
		"category": String(spec.get("category", "archaeological_relic")),
		"tags": ["estate_auction", "promoted_heirloom", String(spec.get("category", "relic"))],
		"uses": ["display", "prestige", "collateral"],
		"doc": "Verified Estate Lot: %s (cert %s, appraised %d cp)." % [title, cert_hash, appraisal_cp],
		"value": float(appraisal_cp),
	}
	var item := ItemModel.create_loot_unique(iid, String(spec.get("loot_id", "estate_masterwork")), loot_row, {
		"world_seed": world_seed,
		"maker_id": int(spec.get("maker_id", 7001)),
		"maker_name": String(spec.get("maker_name", "Old Imperial Guild")),
		"origin_settlement": String(auc["settlement_name"]),
		"display_name": title,
		"weight_kg": 1.4,
		"volume_l": 1.1,
		"year": current_year - 42,
		"tick": current_tick,
		"owner_of_record": 0,
		"holder_id": 0,
		"looter_name": "Estate Executor",
		"found_place": String(auc["settlement_name"]),
	})
	item.promote("estate_catalogue_lot", current_tick, current_year, 0, "Grand Auction House", String(auc["settlement_name"]))
	auction_item_escrow[iid] = item.to_save_dict()

	return _register_lot(auction_id, {
		"item_id": iid,
		"item_name": title,
		"item_category": String(spec.get("category", "archaeological_relic")),
		"promoted": true,
		"appraisal_cp": appraisal_cp,
		"provenance_cert": cert_hash,
		"reserve_cp": reserve_cp,
		"auction_mode": mode,
		"consignor_kind": "estate_house",
		"consignor_slot": -1,
		"consignor_name": "Estate Executor of %s" % String(auc["settlement_name"]),
		"origin_kind": String(spec.get("origin_kind", "estate_curated")),
	})


func _register_lot(auction_id: int, spec: Dictionary) -> Dictionary:
	var auc: Dictionary = auctions[auction_id]
	var lot_id := _alloc_i64_id(60, RealmRng.STREAM_ECO_TRADE, next_lot_seq, auction_id ^ int(spec["item_id"]))
	var lot_no := next_lot_seq
	next_lot_seq += 1
	var lot := {
		"lot_id": lot_id,
		"lot_no": lot_no,
		"auction_id": auction_id,
		"settlement_id": int(auc["settlement_id"]),
		"settlement_name": String(auc["settlement_name"]),
		"item_id": int(spec["item_id"]),
		"item_name": String(spec["item_name"]),
		"item_category": String(spec["item_category"]),
		"promoted": bool(spec["promoted"]),
		"appraisal_cp": int(spec["appraisal_cp"]),
		"provenance_cert": String(spec["provenance_cert"]),
		"reserve_cp": int(spec["reserve_cp"]),
		"auction_mode": String(spec["auction_mode"]),
		"consignor_kind": String(spec["consignor_kind"]),
		"consignor_slot": int(spec["consignor_slot"]),
		"consignor_name": String(spec["consignor_name"]),
		"origin_kind": String(spec["origin_kind"]),
		"source_ticket_id": int(spec.get("source_ticket_id", 0)),
		"status": "open",
		"high_bid_cp": 0,
		"high_bidder_kind": "",        # "slot" | "npc"
		"high_bidder_slot": -1,
		"high_bidder_npc_id": 0,
		"high_bidder_name": "",
		"escrow_held_cp": 0,
		"bid_history": [],             # Array[Dictionary]
		"sealed_envelopes": [],        # Array[Dictionary] (hidden until settle!)
		"collusion_detected": false,
		"collusion_cartel_id": 0,
		"collusion_fine_cp": 0,
		"hammer_cp": 0,
		"buyers_premium_cp": 0,
		"total_settled_cp": 0,
		"winner_kind": "",
		"winner_slot": -1,
		"winner_npc_id": 0,
		"winner_name": "",
		"settled_day": 0,
	}
	lots[lot_id] = lot
	(auc["lot_ids"] as Array).append(lot_id)
	return {"ok": true, "lot_id": lot_id, "lot": lot.duplicate(true)}


static func _appraise_item_model_cp(item: ItemModel, fallback_cp: int = 400) -> int:
	if item == null:
		return maxi(100, fallback_cp)
	var cp_val := int(item.craft_profile.get("appraisal_cp", 0))
	if cp_val > 0:
		return cp_val
	var raw_v := int(round(float(item.craft_profile.get("value", 0.0))))
	if raw_v >= 50:
		return raw_v
	var stats: Dictionary = item.craft_profile.get("stats", {})
	var qual := int(stats.get("quality", 140))
	return maxi(120, qual * 3 + (200 if item.promoted else 0))


func get_lot(lot_id: int) -> Dictionary:
	if not lots.has(lot_id):
		return {}
	return (lots[lot_id] as Dictionary).duplicate(true)


func list_lot_ids() -> Array[int]:
	return _sorted_int_keys(lots)


func min_next_bid_cp(lot_id: int) -> int:
	if not lots.has(lot_id):
		return 0
	var lot: Dictionary = lots[lot_id]
	var cur := int(lot["high_bid_cp"])
	if cur <= 0:
		return int(lot["reserve_cp"])
	var step := maxi(10, _mul_bps(cur, MIN_BID_INCREMENT_BPS))
	return cur + step


## Places an open ascending English bid for a player slot (strict escrow lock + instant outbid refund!).
func place_english_bid(slot_id: int, lot_id: int, bid_cp: int) -> Dictionary:
	if not is_valid_slot(slot_id) or not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	var sl: Dictionary = slots[slot_id]
	if bool(sl["in_debtors_gaol"]):
		return {"ok": false, "error": "blocked_in_debtors_gaol"}
	if not lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot"}
	var lot: Dictionary = lots[lot_id]
	if String(lot["status"]) != "open":
		return {"ok": false, "error": "lot_not_open"}
	if String(lot["auction_mode"]) != "english":
		return {"ok": false, "error": "lot_is_sealed_bid"}
	if String(lot["consignor_kind"]) == "slot" and int(lot["consignor_slot"]) == slot_id:
		return {"ok": false, "error": "consignor_cannot_self_bid"}
	var min_req := min_next_bid_cp(lot_id)
	if bid_cp < min_req:
		return {"ok": false, "error": "bid_below_minimum", "min_bid_cp": min_req}

	# Escrow required includes bid + 500 bp buyer's premium so winner can ALWAYS settle!
	var req_escrow := bid_cp + _mul_bps(bid_cp, BUYERS_PREMIUM_BPS)
	var already_mine := (String(lot["high_bidder_kind"]) == "slot" and int(lot["high_bidder_slot"]) == slot_id)
	var prev_escrow := int(lot["escrow_held_cp"]) if already_mine else 0
	var additional_needed := req_escrow - prev_escrow
	if int(sl["coin_cp"]) < additional_needed:
		return {"ok": false, "error": "insufficient_coin_for_escrow", "required_cp": req_escrow, "available_cp": int(sl["coin_cp"]) + prev_escrow}

	# Record outbid NPC grudge if we just outbid an NPC notable!
	var outbid_npc_id := 0
	if String(lot["high_bidder_kind"]) == "npc" and int(lot["high_bidder_npc_id"]) != 0:
		outbid_npc_id = int(lot["high_bidder_npc_id"])
		_add_npc_grudge(outbid_npc_id, slot_id, 18)

	# Refund prior high bidder's escrow cleanly (zero-sum conservation!)
	if not already_mine and int(lot["escrow_held_cp"]) > 0:
		_refund_high_bidder_escrow(lot)

	# Lock new high bidder's escrow
	sl["coin_cp"] = int(sl["coin_cp"]) - additional_needed
	sl["escrow_locked_cp"] = int(sl["escrow_locked_cp"]) + additional_needed
	escrow_vault_cp += additional_needed

	var bseq := next_bid_seq
	next_bid_seq += 1
	lot["high_bid_cp"] = bid_cp
	lot["high_bidder_kind"] = "slot"
	lot["high_bidder_slot"] = slot_id
	lot["high_bidder_npc_id"] = 0
	lot["high_bidder_name"] = String(sl["name"])
	lot["escrow_held_cp"] = req_escrow
	(lot["bid_history"] as Array).append({
		"bid_seq": bseq,
		"tick": current_tick,
		"bidder_kind": "slot",
		"slot_id": slot_id,
		"npc_id": 0,
		"bidder_name": String(sl["name"]),
		"paddle_no": int(sl["paddle_no"]),
		"bid_cp": bid_cp,
		"escrow_cp": req_escrow,
		"cartel_id": 0,
		"is_shill": false,
		"voided": false,
	})
	return {
		"ok": true,
		"lot_id": lot_id,
		"bid_cp": bid_cp,
		"escrow_locked_cp": req_escrow,
		"outbid_npc_id": outbid_npc_id,
		"next_min_bid_cp": min_next_bid_cp(lot_id),
	}


## Places a competitive English bid for an NPC rival bidder (honest OR shill/cartel ring!).
func place_npc_english_bid(bidder_id: int, lot_id: int, bid_cp: int, is_shill: bool = false) -> Dictionary:
	if not npc_bidders.has(bidder_id):
		return {"ok": false, "error": "unknown_npc_bidder"}
	if not lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot"}
	var lot: Dictionary = lots[lot_id]
	if String(lot["status"]) != "open" or String(lot["auction_mode"]) != "english":
		return {"ok": false, "error": "lot_not_open_english"}
	var min_req := min_next_bid_cp(lot_id)
	if bid_cp < min_req:
		return {"ok": false, "error": "bid_below_minimum", "min_bid_cp": min_req}

	var npc: Dictionary = npc_bidders[bidder_id]
	var req_escrow := bid_cp + _mul_bps(bid_cp, BUYERS_PREMIUM_BPS)
	var already_me := (String(lot["high_bidder_kind"]) == "npc" and int(lot["high_bidder_npc_id"]) == bidder_id)
	var prev_escrow := int(lot["escrow_held_cp"]) if already_me else 0
	var additional := req_escrow - prev_escrow
	if int(npc["purse_cp"]) < additional:
		return {"ok": false, "error": "npc_insufficient_purse"}

	if not already_me and int(lot["escrow_held_cp"]) > 0:
		_refund_high_bidder_escrow(lot)

	npc["purse_cp"] = int(npc["purse_cp"]) - additional
	npc["escrow_locked_cp"] = int(npc["escrow_locked_cp"]) + additional
	escrow_vault_cp += additional

	var bseq := next_bid_seq
	next_bid_seq += 1
	lot["high_bid_cp"] = bid_cp
	lot["high_bidder_kind"] = "npc"
	lot["high_bidder_slot"] = -1
	lot["high_bidder_npc_id"] = bidder_id
	lot["high_bidder_name"] = String(npc["name"])
	lot["escrow_held_cp"] = req_escrow
	(lot["bid_history"] as Array).append({
		"bid_seq": bseq,
		"tick": current_tick,
		"bidder_kind": "npc",
		"slot_id": -1,
		"npc_id": bidder_id,
		"bidder_name": String(npc["name"]),
		"paddle_no": int(npc["paddle_no"]),
		"bid_cp": bid_cp,
		"escrow_cp": req_escrow,
		"cartel_id": int(npc["cartel_id"]),
		"is_shill": is_shill,
		"voided": false,
	})
	return {"ok": true, "lot_id": lot_id, "bidder_id": bidder_id, "bid_cp": bid_cp, "escrow_cp": req_escrow}


## Runs a deterministic competitive NPC bidding round on an open English lot (respects ceilings & purses!).
func run_npc_bidding_round(lot_id: int, max_raises: int = 2) -> Dictionary:
	if not lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot"}
	var lot: Dictionary = lots[lot_id]
	if String(lot["status"]) != "open" or String(lot["auction_mode"]) != "english":
		return {"ok": false, "error": "lot_not_open_english"}
	var raises: Array[Dictionary] = []
	var appraisal := int(lot["appraisal_cp"])
	var bids_done := 0
	var ids := _sorted_int_keys(npc_bidders)
	for _r in range(clampi(max_raises, 1, 6)):
		var next_min := min_next_bid_cp(lot_id)
		var best_npc := 0
		var best_score := -1
		for nid: int in ids:
			if String(lot["high_bidder_kind"]) == "npc" and int(lot["high_bidder_npc_id"]) == nid:
				continue
			var npc: Dictionary = npc_bidders[nid]
			var ceiling := _mul_bps(appraisal, int(npc["max_valuation_bps"]))
			var req_esc := next_min + _mul_bps(next_min, BUYERS_PREMIUM_BPS)
			if next_min <= ceiling and int(npc["purse_cp"]) >= req_esc:
				# Rivalry grudge boosts willingness to outbid the current leading player slot!
				var grudge_boost := 0
				if String(lot["high_bidder_kind"]) == "slot":
					grudge_boost = int((npc["grudge_by_slot"] as Dictionary).get(str(int(lot["high_bidder_slot"])), 0)) * 20
				var score := ceiling - next_min + int(npc["aggression_bps"]) / 10 + grudge_boost
				if score > best_score:
					best_score = score
					best_npc = nid
		if best_npc == 0:
			break
		var pr := place_npc_english_bid(best_npc, lot_id, next_min, false)
		if bool(pr["ok"]):
			raises.append(pr)
			bids_done += 1
		else:
			break
	return {"ok": true, "lot_id": lot_id, "raises_count": bids_done, "raises": raises, "high_bid_cp": int(lot["high_bid_cp"])}


## Submits a secret Sealed-Bid envelope for a player slot (escrow locked upfront, revealed only at settle!).
func submit_sealed_bid(slot_id: int, lot_id: int, bid_cp: int) -> Dictionary:
	if not is_valid_slot(slot_id) or not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	var sl: Dictionary = slots[slot_id]
	if bool(sl["in_debtors_gaol"]):
		return {"ok": false, "error": "blocked_in_debtors_gaol"}
	if not lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot"}
	var lot: Dictionary = lots[lot_id]
	if String(lot["status"]) != "open" or String(lot["auction_mode"]) != "sealed_bid":
		return {"ok": false, "error": "lot_not_open_sealed"}
	if bid_cp < int(lot["reserve_cp"]):
		return {"ok": false, "error": "sealed_bid_below_reserve", "reserve_cp": int(lot["reserve_cp"])}
	for env: Dictionary in lot["sealed_envelopes"]:
		if String(env["bidder_kind"]) == "slot" and int(env["slot_id"]) == slot_id:
			return {"ok": false, "error": "duplicate_sealed_envelope"}
	var req_escrow := bid_cp + _mul_bps(bid_cp, BUYERS_PREMIUM_BPS)
	if int(sl["coin_cp"]) < req_escrow:
		return {"ok": false, "error": "insufficient_coin_for_sealed_escrow"}

	sl["coin_cp"] = int(sl["coin_cp"]) - req_escrow
	sl["escrow_locked_cp"] = int(sl["escrow_locked_cp"]) + req_escrow
	escrow_vault_cp += req_escrow

	var bseq := next_bid_seq
	next_bid_seq += 1
	(lot["sealed_envelopes"] as Array).append({
		"bid_seq": bseq,
		"tick": current_tick,
		"bidder_kind": "slot",
		"slot_id": slot_id,
		"npc_id": 0,
		"bidder_name": String(sl["name"]),
		"bid_cp": bid_cp,
		"escrow_cp": req_escrow,
	})
	return {"ok": true, "lot_id": lot_id, "envelope_count": (lot["sealed_envelopes"] as Array).size(), "escrow_locked_cp": req_escrow}


## Submits an NPC sealed bid envelope (escrow locked upfront, refunded if outbid at hammer fall!).
func submit_npc_sealed_bid(bidder_id: int, lot_id: int, bid_cp: int) -> Dictionary:
	if not npc_bidders.has(bidder_id) or not lots.has(lot_id):
		return {"ok": false, "error": "invalid_npc_or_lot"}
	var lot: Dictionary = lots[lot_id]
	if String(lot["status"]) != "open" or String(lot["auction_mode"]) != "sealed_bid":
		return {"ok": false, "error": "lot_not_open_sealed"}
	if bid_cp < int(lot["reserve_cp"]):
		return {"ok": false, "error": "sealed_bid_below_reserve"}
	var npc: Dictionary = npc_bidders[bidder_id]
	var req_escrow := bid_cp + _mul_bps(bid_cp, BUYERS_PREMIUM_BPS)
	if int(npc["purse_cp"]) < req_escrow:
		return {"ok": false, "error": "npc_insufficient_purse"}
	npc["purse_cp"] = int(npc["purse_cp"]) - req_escrow
	npc["escrow_locked_cp"] = int(npc["escrow_locked_cp"]) + req_escrow
	escrow_vault_cp += req_escrow
	var bseq := next_bid_seq
	next_bid_seq += 1
	(lot["sealed_envelopes"] as Array).append({
		"bid_seq": bseq,
		"tick": current_tick,
		"bidder_kind": "npc",
		"slot_id": -1,
		"npc_id": bidder_id,
		"bidder_name": String(npc["name"]),
		"bid_cp": bid_cp,
		"escrow_cp": req_escrow,
	})
	return {"ok": true, "lot_id": lot_id, "envelope_count": (lot["sealed_envelopes"] as Array).size()}


## Anti-Ring Shill & Cartel Collusion Audit:
## Detects alternating same-cartel pumping rings (>= 2 consecutive raises by members of the same cartel,
## or explicit shill-flagged ring bids). Voids tainted bids back to the last honest bid, fines the
## colluding cartel from its treasury into `magistrate_treasury_cp`, and broadcasts a `NoticeFeed` notice!
func audit_lot_collusion(lot_id: int) -> Dictionary:
	if not lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot"}
	var lot: Dictionary = lots[lot_id]
	var hist: Array = lot["bid_history"]
	if hist.size() < 2:
		return {"ok": true, "collusion_detected": false, "voided_bids": 0}

	var cartel_counts := {}
	var shill_indices: Array[int] = []
	var offending_cartel := 0
	for i in hist.size():
		var b: Dictionary = hist[i]
		if bool(b.get("voided", false)):
			continue
		var cid := int(b.get("cartel_id", 0))
		if cid != 0:
			cartel_counts[cid] = int(cartel_counts.get(cid, 0)) + 1
		if bool(b.get("is_shill", false)):
			shill_indices.append(i)
			if cid != 0:
				offending_cartel = cid
		elif i > 0 and cid != 0:
			var prev: Dictionary = hist[i - 1]
			if int(prev.get("cartel_id", 0)) == cid and int(prev.get("npc_id", 0)) != int(b.get("npc_id", 0)):
				# Two distinct members of the SAME cartel ratcheting bids back-to-back = bidding ring!
				if not ((i - 1) in shill_indices):
					shill_indices.append(i - 1)
				if not (i in shill_indices):
					shill_indices.append(i)
				offending_cartel = cid

	if shill_indices.is_empty():
		return {"ok": true, "collusion_detected": false, "voided_bids": 0}

	# Refund current tainted high bidder escrow before rolling back to the last honest bid
	if int(lot["escrow_held_cp"]) > 0:
		_refund_high_bidder_escrow(lot)

	for idx: int in shill_indices:
		(hist[idx] as Dictionary)["voided"] = true

	# Find the last honest unvoided bid and re-lock its escrow cleanly
	var restored_bid: Dictionary = {}
	for i in range(hist.size() - 1, -1, -1):
		var b: Dictionary = hist[i]
		if not bool(b.get("voided", false)):
			restored_bid = b
			break

	if not restored_bid.is_empty():
		var r_esc := int(restored_bid["escrow_cp"])
		var r_kind := String(restored_bid["bidder_kind"])
		if r_kind == "slot":
			var rsl := int(restored_bid["slot_id"])
			var sl: Dictionary = slots[rsl]
			if int(sl["coin_cp"]) >= r_esc:
				sl["coin_cp"] = int(sl["coin_cp"]) - r_esc
				sl["escrow_locked_cp"] = int(sl["escrow_locked_cp"]) + r_esc
				escrow_vault_cp += r_esc
				lot["high_bid_cp"] = int(restored_bid["bid_cp"])
				lot["high_bidder_kind"] = "slot"
				lot["high_bidder_slot"] = rsl
				lot["high_bidder_npc_id"] = 0
				lot["high_bidder_name"] = String(restored_bid["bidder_name"])
				lot["escrow_held_cp"] = r_esc
		elif r_kind == "npc":
			var rnid := int(restored_bid["npc_id"])
			var npc: Dictionary = npc_bidders[rnid]
			if int(npc["purse_cp"]) >= r_esc:
				npc["purse_cp"] = int(npc["purse_cp"]) - r_esc
				npc["escrow_locked_cp"] = int(npc["escrow_locked_cp"]) + r_esc
				escrow_vault_cp += r_esc
				lot["high_bid_cp"] = int(restored_bid["bid_cp"])
				lot["high_bidder_kind"] = "npc"
				lot["high_bidder_slot"] = -1
				lot["high_bidder_npc_id"] = rnid
				lot["high_bidder_name"] = String(restored_bid["bidder_name"])
				lot["escrow_held_cp"] = r_esc

	# Levy magistrate fine from the offending cartel's treasury (exact zero-sum conservation!)
	var fine_paid := 0
	var cname := "Unnamed Shill Ring"
	if offending_cartel != 0 and cartels.has(offending_cartel):
		var c: Dictionary = cartels[offending_cartel]
		cname = String(c["name"])
		fine_paid = mini(COLLUSION_FINE_CP, int(c["treasury_cp"]))
		c["treasury_cp"] = int(c["treasury_cp"]) - fine_paid
		c["fines_paid_cp"] = int(c["fines_paid_cp"]) + fine_paid
		magistrate_treasury_cp += fine_paid

	lot["collusion_detected"] = true
	lot["collusion_cartel_id"] = offending_cartel
	lot["collusion_fine_cp"] = fine_paid

	var audit_rec := {
		"lot_id": lot_id,
		"cartel_id": offending_cartel,
		"cartel_name": cname,
		"voided_bids": shill_indices.size(),
		"fine_cp": fine_paid,
		"restored_high_bid_cp": int(lot["high_bid_cp"]),
		"day": current_day,
	}
	collusion_audit_log.append(audit_rec)

	_broadcast_notice("event.Judgement", int(lot["settlement_id"]), 0.85,
		"Auction ring busted on '%s': %s fined %d cp and %d shill bids voided." % [
			String(lot["item_name"]), cname, fine_paid, shill_indices.size()
		], true)

	return {
		"ok": true,
		"collusion_detected": true,
		"cartel_id": offending_cartel,
		"cartel_name": cname,
		"voided_bids": shill_indices.size(),
		"fine_cp": fine_paid,
		"restored_high_bid_cp": int(lot["high_bid_cp"]),
	}


## Hammer-Fall Settlement: settles English or Sealed-Bid lot, distributes hammer price + 500 bp buyer's
## premium with exact zero-sum conservation, and transfers real `$i64` `ItemModel` provenance in `ItemLedger`!
func settle_lot(lot_id: int, caller_slot: int = -1) -> Dictionary:
	if not lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot"}
	var lot: Dictionary = lots[lot_id]
	if String(lot["status"]) != "open":
		return {"ok": false, "error": "lot_already_settled"}

	# For English auctions, automatically run anti-ring collusion check before hammer falls!
	if String(lot["auction_mode"]) == "english" and not bool(lot["collusion_detected"]):
		audit_lot_collusion(lot_id)

	# For Sealed-Bid auctions, open envelopes deterministically: highest bid wins, tie -> earliest bid_seq!
	if String(lot["auction_mode"]) == "sealed_bid":
		var envs: Array = lot["sealed_envelopes"]
		if envs.is_empty():
			lot["status"] = "unsold"
			lot["settled_day"] = current_day
			return {"ok": true, "lot_id": lot_id, "status": "unsold", "hammer_cp": 0}
		var best_idx := 0
		for i in range(1, envs.size()):
			var a: Dictionary = envs[i]
			var b: Dictionary = envs[best_idx]
			if int(a["bid_cp"]) > int(b["bid_cp"]) or (int(a["bid_cp"]) == int(b["bid_cp"]) and int(a["bid_seq"]) < int(b["bid_seq"])):
				best_idx = i
		var win_env: Dictionary = envs[best_idx]
		# Refund all losing sealed envelopes cleanly!
		for i in envs.size():
			if i == best_idx:
				continue
			var le: Dictionary = envs[i]
			var lesc := int(le["escrow_cp"])
			escrow_vault_cp -= lesc
			if String(le["bidder_kind"]) == "slot":
				var lsl: Dictionary = slots[int(le["slot_id"])]
				lsl["escrow_locked_cp"] = int(lsl["escrow_locked_cp"]) - lesc
				lsl["coin_cp"] = int(lsl["coin_cp"]) + lesc
			else:
				var lnpc: Dictionary = npc_bidders[int(le["npc_id"])]
				lnpc["escrow_locked_cp"] = int(lnpc["escrow_locked_cp"]) - lesc
				lnpc["purse_cp"] = int(lnpc["purse_cp"]) + lesc
		lot["high_bid_cp"] = int(win_env["bid_cp"])
		lot["high_bidder_kind"] = String(win_env["bidder_kind"])
		lot["high_bidder_slot"] = int(win_env["slot_id"])
		lot["high_bidder_npc_id"] = int(win_env["npc_id"])
		lot["high_bidder_name"] = String(win_env["bidder_name"])
		lot["escrow_held_cp"] = int(win_env["escrow_cp"])

	if int(lot["high_bid_cp"]) < int(lot["reserve_cp"]) or String(lot["high_bidder_kind"]) == "":
		if int(lot["escrow_held_cp"]) > 0:
			_refund_high_bidder_escrow(lot)
		lot["status"] = "unsold"
		lot["settled_day"] = current_day
		return {"ok": true, "lot_id": lot_id, "status": "unsold", "hammer_cp": 0}

	var hammer_cp := int(lot["high_bid_cp"])
	var premium_cp := _mul_bps(hammer_cp, BUYERS_PREMIUM_BPS)
	var total_cp := hammer_cp + premium_cp
	var held_escrow := int(lot["escrow_held_cp"])

	# Release winner's escrow: hammer_cp -> consignor, premium_cp -> auction_house_treasury_cp!
	escrow_vault_cp -= held_escrow
	var surplus_escrow := held_escrow - total_cp
	var win_kind := String(lot["high_bidder_kind"])
	var win_slot := int(lot["high_bidder_slot"])
	var win_npc_id := int(lot["high_bidder_npc_id"])
	var win_name := String(lot["high_bidder_name"])
	var win_person_id := 0

	if win_kind == "slot":
		var wsl: Dictionary = slots[win_slot]
		wsl["escrow_locked_cp"] = int(wsl["escrow_locked_cp"]) - held_escrow
		if surplus_escrow > 0:
			wsl["coin_cp"] = int(wsl["coin_cp"]) + surplus_escrow
		wsl["lots_won"] = int(wsl["lots_won"]) + 1
		wsl["premiums_paid_cp"] = int(wsl["premiums_paid_cp"]) + premium_cp
		win_person_id = int(wsl["person_id"])
	else:
		var wnpc: Dictionary = npc_bidders[win_npc_id]
		wnpc["escrow_locked_cp"] = int(wnpc["escrow_locked_cp"]) - held_escrow
		if surplus_escrow > 0:
			wnpc["purse_cp"] = int(wnpc["purse_cp"]) + surplus_escrow
		wnpc["lots_won"] = int(wnpc["lots_won"]) + 1
		win_person_id = int(wnpc["chronicle_notable_id"])

	# Credit consignor & auction house treasury (exact zero-sum conservation!)
	auction_house_treasury_cp += premium_cp
	var ckind := String(lot["consignor_kind"])
	if ckind == "slot" and slots.has(int(lot["consignor_slot"])):
		var csl: Dictionary = slots[int(lot["consignor_slot"])]
		csl["coin_cp"] = int(csl["coin_cp"]) + hammer_cp
	elif ckind == "pawnshop":
		pawn_vault_cp += hammer_cp
	else:
		auction_house_treasury_cp += hammer_cp

	# Transfer REAL promoted `$i64` ItemModel + provenance into winning slot's `ItemLedger`!
	var iid := int(lot["item_id"])
	var ledger_transferred := false
	if auction_item_escrow.has(iid):
		var parsed := ItemModel.from_dict(auction_item_escrow[iid])
		auction_item_escrow.erase(iid)
		if bool(parsed.get("ok", false)):
			var it: ItemModel = parsed["item"]
			it.owner_of_record = win_person_id
			it.holder_id = win_person_id
			it.record_event(
				"traded",
				current_tick,
				current_year,
				win_person_id,
				win_name,
				String(lot["settlement_name"]),
				"Won at %s for %d cp (+%d cp premium, cert %s)" % [
					String((auctions[int(lot["auction_id"])] as Dictionary)["title"]),
					hammer_cp, premium_cp, String(lot["provenance_cert"])
				]
			)
			if win_kind == "slot" and item_ledger != null and item_ledger.is_slot_active(win_slot):
				var wldst: Dictionary = item_ledger.slot_state(win_slot)
				(wldst["items"] as Dictionary)[iid] = it
				if it.promoted:
					item_ledger._track_promotion(wldst, iid)
				item_ledger._recompute_encumbrance(wldst)
				ledger_transferred = true
			else:
				npc_acquired_items[iid] = it.to_save_dict()

	lot["status"] = "sold"
	lot["escrow_held_cp"] = 0
	lot["hammer_cp"] = hammer_cp
	lot["buyers_premium_cp"] = premium_cp
	lot["total_settled_cp"] = total_cp
	lot["winner_kind"] = win_kind
	lot["winner_slot"] = win_slot
	lot["winner_npc_id"] = win_npc_id
	lot["winner_name"] = win_name
	lot["settled_day"] = current_day

	var hrec := {
		"lot_id": lot_id,
		"item_id": iid,
		"item_name": String(lot["item_name"]),
		"auction_mode": String(lot["auction_mode"]),
		"winner_kind": win_kind,
		"winner_slot": win_slot,
		"winner_npc_id": win_npc_id,
		"winner_name": win_name,
		"hammer_cp": hammer_cp,
		"buyers_premium_cp": premium_cp,
		"total_settled_cp": total_cp,
		"ledger_transferred": ledger_transferred,
		"caller_slot": caller_slot,
		"day": current_day,
	}
	hammer_log.append(hrec)
	return {"ok": true, "lot_id": lot_id, "status": "sold", "hammer_cp": hammer_cp, "buyers_premium_cp": premium_cp,
		"total_settled_cp": total_cp, "winner_kind": win_kind, "winner_slot": win_slot, "winner_name": win_name,
		"item_id": iid, "ledger_transferred": ledger_transferred}


func _refund_high_bidder_escrow(lot: Dictionary) -> void:
	var held := int(lot["escrow_held_cp"])
	if held <= 0:
		return
	escrow_vault_cp -= held
	if String(lot["high_bidder_kind"]) == "slot" and slots.has(int(lot["high_bidder_slot"])):
		var sl: Dictionary = slots[int(lot["high_bidder_slot"])]
		sl["escrow_locked_cp"] = int(sl["escrow_locked_cp"]) - held
		sl["coin_cp"] = int(sl["coin_cp"]) + held
	elif String(lot["high_bidder_kind"]) == "npc" and npc_bidders.has(int(lot["high_bidder_npc_id"])):
		var npc: Dictionary = npc_bidders[int(lot["high_bidder_npc_id"])]
		npc["escrow_locked_cp"] = int(npc["escrow_locked_cp"]) - held
		npc["purse_cp"] = int(npc["purse_cp"]) + held
	lot["escrow_held_cp"] = 0
	lot["high_bid_cp"] = 0
	lot["high_bidder_kind"] = ""
	lot["high_bidder_slot"] = -1
	lot["high_bidder_npc_id"] = 0
	lot["high_bidder_name"] = ""


func _add_npc_grudge(bidder_id: int, slot_id: int, delta: int) -> void:
	if not npc_bidders.has(bidder_id):
		return
	var npc: Dictionary = npc_bidders[bidder_id]
	var gmap: Dictionary = npc["grudge_by_slot"]
	var k := str(slot_id)
	gmap[k] = clampi(int(gmap.get(k, 0)) + delta, 0, 100)


# ==============================================================================
# 3. MERCHANT CARTELS & PRICE-FIXING RINGS
# ==============================================================================

## Corners a commodity in the cartel's anchored Chronicle settlement, raising live spot prices & emitting NoticeFeed!
func cartel_corner_commodity(cartel_id: int, markup_bp: int = -1) -> Dictionary:
	if not cartels.has(cartel_id):
		return {"ok": false, "error": "unknown_cartel"}
	var c: Dictionary = cartels[cartel_id]
	if bool(c["busted"]):
		return {"ok": false, "error": "cartel_already_busted"}
	var mk := clampi(markup_bp if markup_bp > 0 else 3500, 500, 8000)
	c["markup_bp"] = mk
	c["corner_active"] = true
	var sid := int(c["settlement_id"])
	var comm := String(c["commodity"])
	var spot_after := get_spot_price_cp(sid, comm)

	cartel_log.append({
		"action": "corner",
		"cartel_id": cartel_id,
		"cartel_name": String(c["name"]),
		"commodity": comm,
		"markup_bp": mk,
		"spot_cp": spot_after,
		"day": current_day,
	})
	_broadcast_notice("event.PriceShock", sid, 0.82,
		"%s has cornered %s in %s (+%d.%02d%% markup; spot now %d cp)." % [
			String(c["name"]), comm.capitalize(), String(c["settlement_name"]), mk / 100, mk % 100, spot_after
		], false)
	return {"ok": true, "cartel_id": cartel_id, "commodity": comm, "markup_bp": mk, "spot_cp": spot_after}


## Executes a slot-scoped Merchant Cartel action: `join`, `undercut`, or `magistrate_bust`!
func execute_cartel_action(slot_id: int, cartel_id: int, action: String) -> Dictionary:
	if not is_valid_slot(slot_id) or not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not cartels.has(cartel_id):
		return {"ok": false, "error": "unknown_cartel"}
	if not (action in VALID_CARTEL_ACTIONS):
		return {"ok": false, "error": "invalid_cartel_action"}

	var sl: Dictionary = slots[slot_id]
	var c: Dictionary = cartels[cartel_id]
	var sid := int(c["settlement_id"])
	var comm := String(c["commodity"])

	if action == "join":
		if bool(c["busted"]):
			return {"ok": false, "error": "cannot_join_busted_cartel"}
		var ms: Array = c["member_slots"]
		if slot_id in ms:
			return {"ok": false, "error": "already_cartel_member"}
		if int(sl["coin_cp"]) < CARTEL_JOIN_DUES_CP:
			return {"ok": false, "error": "insufficient_coin_for_dues"}
		sl["coin_cp"] = int(sl["coin_cp"]) - CARTEL_JOIN_DUES_CP
		c["treasury_cp"] = int(c["treasury_cp"]) + CARTEL_JOIN_DUES_CP
		ms.append(slot_id)
		(sl["cartel_memberships"] as Array).append(cartel_id)
		cartel_log.append({"action": "join", "slot_id": slot_id, "cartel_id": cartel_id, "dues_cp": CARTEL_JOIN_DUES_CP, "day": current_day})
		return {"ok": true, "action": "join", "cartel_id": cartel_id, "dues_cp": CARTEL_JOIN_DUES_CP}

	if action == "undercut":
		if not bool(c["corner_active"]) or int(c["markup_bp"]) <= 0:
			return {"ok": false, "error": "no_active_corner_to_undercut"}
		if int(sl["coin_cp"]) < CARTEL_UNDERCUT_COST_CP:
			return {"ok": false, "error": "insufficient_coin_to_finance_import"}
		var prev_mk := int(c["markup_bp"])
		var slash := mini(prev_mk, maxi(1200, prev_mk / 2))
		c["markup_bp"] = prev_mk - slash
		if int(c["markup_bp"]) <= 0:
			c["corner_active"] = false
		c["undercut_count"] = int(c["undercut_count"]) + 1
		# Rival import captures arbitrage margin out of the cartel's squeezed treasury (exact zero-sum!)
		var gross_profit := mini(int(c["treasury_cp"]), CARTEL_UNDERCUT_COST_CP + (slash / 25))
		# Import charter outlay goes to auction_house_treasury_cp (harbor/caravan factors), arbitrage payout comes from cartel!
		sl["coin_cp"] = int(sl["coin_cp"]) - CARTEL_UNDERCUT_COST_CP
		auction_house_treasury_cp += CARTEL_UNDERCUT_COST_CP
		c["treasury_cp"] = int(c["treasury_cp"]) - gross_profit
		sl["coin_cp"] = int(sl["coin_cp"]) + gross_profit
		sl["cartels_undercut"] = int(sl["cartels_undercut"]) + 1
		var spot_after := get_spot_price_cp(sid, comm)
		cartel_log.append({
			"action": "undercut", "slot_id": slot_id, "cartel_id": cartel_id,
			"markup_before_bp": prev_mk, "markup_after_bp": int(c["markup_bp"]),
			"net_profit_cp": gross_profit - CARTEL_UNDERCUT_COST_CP, "spot_cp": spot_after, "day": current_day,
		})
		return {
			"ok": true, "action": "undercut", "cartel_id": cartel_id,
			"markup_before_bp": prev_mk, "markup_after_bp": int(c["markup_bp"]),
			"net_profit_cp": gross_profit - CARTEL_UNDERCUT_COST_CP, "spot_cp": spot_after,
		}

	# `magistrate_bust`: Magistrate writ busts the cornering cartel, levies fine, restores spot price & rewards reporter!
	if not bool(c["corner_active"]) and int(c["markup_bp"]) <= 0:
		return {"ok": false, "error": "no_active_price_fixing"}
	var prev_markup := int(c["markup_bp"])
	var fine_cp := mini(int(c["treasury_cp"]), 500 + (prev_markup / 10))
	c["treasury_cp"] = int(c["treasury_cp"]) - fine_cp
	c["fines_paid_cp"] = int(c["fines_paid_cp"]) + fine_cp
	magistrate_treasury_cp += fine_cp
	c["markup_bp"] = 0
	c["corner_active"] = false
	c["busted"] = true
	c["bust_count"] = int(c["bust_count"]) + 1

	var reward := mini(CARTEL_BUST_REWARD_CP, magistrate_treasury_cp)
	magistrate_treasury_cp -= reward
	sl["coin_cp"] = int(sl["coin_cp"]) + reward
	sl["cartels_busted"] = int(sl["cartels_busted"]) + 1

	var spot_relieved := get_spot_price_cp(sid, comm)
	cartel_log.append({
		"action": "magistrate_bust", "slot_id": slot_id, "cartel_id": cartel_id,
		"fine_cp": fine_cp, "reward_cp": reward, "spot_cp": spot_relieved, "day": current_day,
	})
	_broadcast_notice("event.PolicyRepealed", sid, 0.88,
		"Magistrate Writ busted %s! Fine %d cp levied; %s spot eased to %d cp." % [
			String(c["name"]), fine_cp, comm.capitalize(), spot_relieved
		], true)
	return {
		"ok": true,
		"action": "magistrate_bust",
		"cartel_id": cartel_id,
		"fine_cp": fine_cp,
		"reward_cp": reward,
		"markup_after_bp": 0,
		"spot_cp": spot_relieved,
	}


# ==============================================================================
# 4. LIVE SPOT PRICING & COMMODITY FUTURES / CARAVAN HEDGING
# ==============================================================================

## Computes live deterministic spot price (`bps` & `cp`) combining:
##   1. Settlement base price_bps + explicit harvest/supply shocks
##   2. Live `CaravanRouteSim` destination settlement price_bps (caravan arrival vs ambush/raid!)
##   3. Live `M8EconomySiege` siege / wall-breach / famine shocks
##   4. Live `WeatherClimateSim` severe weather vs bumper harvest shocks
##   5. Active Merchant Cartel `markup_bp` cornering!
func get_spot_quote(settlement_id: int, commodity: String) -> Dictionary:
	var comm := commodity.strip_edges().to_lower()
	if not COMMODITY_SPECS.has(comm):
		return {"ok": false, "error": "unknown_commodity"}
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown_settlement"}
	var s: Dictionary = settlements[settlement_id]
	var spec: Dictionary = COMMODITY_SPECS[comm]
	var base_cp := int(spec["base_cp"])
	var sens_bps := int(spec["weather_sens_bps"])

	var base_bps := int((s["base_price_bps"] as Dictionary).get(comm, BPS_SCALE))
	var caravan_delta_bps := 0
	if caravan_sim != null and caravan_sim.settlements.has(settlement_id):
		var ckey := String(spec["caravan_key"])
		var cbps := caravan_sim.get_good_price_bps(settlement_id, ckey)
		caravan_delta_bps = cbps - BPS_SCALE

	var siege_delta_bps := 0
	if m8_economy != null:
		var fort: Dictionary = m8_economy.fortifications.get(settlement_id, {})
		if bool(fort.get("under_siege", false)):
			siege_delta_bps += 2800 if (comm in ["grain", "salt", "iron"]) else 1600
		if bool(fort.get("wall_breached", false)):
			siege_delta_bps += 1200
		var pshift: Dictionary = m8_economy.price_shifts.get(settlement_id, {})
		if bool(pshift.get("famine", false)) and comm == "grain":
			siege_delta_bps += 2400

	var weather_delta_bps := 0
	if weather_sim != null:
		var ws := String(weather_sim.weather_state)
		var raw_w := 0
		if ws == "storm":
			raw_w = 1800
		elif ws == "blizzard" or ws == "sandstorm":
			raw_w = 2400
		elif ws == "heatwave":
			raw_w = 2000
		elif ws == "clear" and String(weather_sim.season) == "Autumn" and comm in ["grain", "wool"]:
			raw_w = -1600
		weather_delta_bps = _mul_bps(raw_w, sens_bps)

	var harvest_shock := int(s.get("harvest_shock_bps", 0))
	var local_shock := int((s["local_shock_by_good_bps"] as Dictionary).get(comm, 0))
	var cartel_markup_bps := 0
	for cid: int in _sorted_int_keys(cartels):
		var c: Dictionary = cartels[cid]
		if int(c["settlement_id"]) == settlement_id and String(c["commodity"]) == comm and bool(c["corner_active"]):
			cartel_markup_bps += int(c["markup_bp"])

	var total_bps := clampi(
		base_bps + caravan_delta_bps + siege_delta_bps + weather_delta_bps + harvest_shock + local_shock + cartel_markup_bps,
		4500,
		32000
	)
	var spot_cp := maxi(4, (base_cp * total_bps + (BPS_SCALE / 2)) / BPS_SCALE)
	return {
		"ok": true,
		"settlement_id": settlement_id,
		"commodity": comm,
		"base_cp": base_cp,
		"spot_bps": total_bps,
		"spot_cp": spot_cp,
		"caravan_delta_bps": caravan_delta_bps,
		"siege_delta_bps": siege_delta_bps,
		"weather_delta_bps": weather_delta_bps,
		"harvest_shock_bps": harvest_shock,
		"local_shock_bps": local_shock,
		"cartel_markup_bps": cartel_markup_bps,
	}


func get_spot_price_cp(settlement_id: int, commodity: String) -> int:
	var q := get_spot_quote(settlement_id, commodity)
	return int(q.get("spot_cp", 20))


func apply_harvest_or_supply_shock(settlement_id: int, delta_bps: int, commodity: String = "") -> Dictionary:
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown_settlement"}
	var s: Dictionary = settlements[settlement_id]
	if commodity == "":
		s["harvest_shock_bps"] = clampi(int(s.get("harvest_shock_bps", 0)) + delta_bps, -5000, 12000)
	else:
		var comm := commodity.strip_edges().to_lower()
		if not COMMODITY_SPECS.has(comm):
			return {"ok": false, "error": "unknown_commodity"}
		var lm: Dictionary = s["local_shock_by_good_bps"]
		lm[comm] = clampi(int(lm.get(comm, 0)) + delta_bps, -5000, 12000)
	if delta_bps < -1000:
		_broadcast_notice("event.Harvest", settlement_id, 0.72,
			"Bumper harvest & surplus arrivals in %s drive commodity spot prices down." % String(s["name"]), false)
	elif delta_bps > 1000:
		_broadcast_notice("event.PriceShock", settlement_id, 0.80,
			"Supply disruption hits %s — spot prices surge on the exchange!" % String(s["name"]), false)
	return {"ok": true, "settlement_id": settlement_id, "harvest_shock_bps": int(s["harvest_shock_bps"])}


## Opens a Commodity Futures Contract (`long` or `short`) maturing in `maturity_days` days!
func open_futures_contract(
	slot_id: int,
	settlement_id: int,
	commodity: String,
	side: String,
	qty: int,
	maturity_days: int
) -> Dictionary:
	if not is_valid_slot(slot_id) or not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	var sl: Dictionary = slots[slot_id]
	if bool(sl["in_debtors_gaol"]):
		return {"ok": false, "error": "blocked_in_debtors_gaol"}
	var comm := commodity.strip_edges().to_lower()
	var s_low := side.strip_edges().to_lower()
	if not COMMODITY_SPECS.has(comm):
		return {"ok": false, "error": "unknown_commodity"}
	if not (s_low in VALID_FUTURES_SIDES):
		return {"ok": false, "error": "invalid_futures_side"}
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown_settlement"}
	if qty < 1 or qty > 500 or maturity_days < 1 or maturity_days > 90:
		return {"ok": false, "error": "invalid_qty_or_maturity"}

	var quote := get_spot_quote(settlement_id, comm)
	var strike_cp := int(quote["spot_cp"])
	var notional_cp := strike_cp * qty
	var margin_cp := maxi(10, _mul_bps(notional_cp, FUTURES_MARGIN_BPS))
	if int(sl["coin_cp"]) < margin_cp:
		return {"ok": false, "error": "insufficient_coin_for_margin", "margin_cp": margin_cp}

	sl["coin_cp"] = int(sl["coin_cp"]) - margin_cp
	futures_clearinghouse_cp += margin_cp

	var cid := _alloc_i64_id(59, RealmRng.STREAM_ECO_PRICE, next_contract_seq, settlement_id ^ (slot_id * 313))
	next_contract_seq += 1
	var rec := {
		"contract_id": cid,
		"slot_id": slot_id,
		"holder_name": String(sl["name"]),
		"settlement_id": settlement_id,
		"settlement_name": String((settlements[settlement_id] as Dictionary)["name"]),
		"commodity": comm,
		"side": s_low,
		"qty": qty,
		"strike_cp": strike_cp,
		"strike_bps": int(quote["spot_bps"]),
		"notional_cp": notional_cp,
		"margin_posted_cp": margin_cp,
		"opened_day": current_day,
		"maturity_day": current_day + maturity_days,
		"status": "open",
		"settlement_spot_cp": 0,
		"pnl_cp": 0,
		"payout_cp": 0,
		"margin_call_triggered": false,
		"margin_call_paid_cp": 0,
		"margin_call_debt_cp": 0,
	}
	futures_contracts[cid] = rec
	return {"ok": true, "contract_id": cid, "contract": rec.duplicate(true)}


## Settles a matured Commodity Futures Contract against live spot price — real profit payout vs margin call!
func settle_futures_contract(contract_id: int, force_early: bool = false) -> Dictionary:
	if not futures_contracts.has(contract_id):
		return {"ok": false, "error": "unknown_contract"}
	var c: Dictionary = futures_contracts[contract_id]
	if String(c["status"]) != "open":
		return {"ok": false, "error": "contract_already_settled"}
	if not force_early and current_day < int(c["maturity_day"]):
		return {"ok": false, "error": "contract_not_yet_matured", "maturity_day": int(c["maturity_day"]), "current_day": current_day}

	var sid := int(c["settlement_id"])
	var comm := String(c["commodity"])
	var slot_id := int(c["slot_id"])
	var sl: Dictionary = slots[slot_id]
	var spot_cp := get_spot_price_cp(sid, comm)
	var strike_cp := int(c["strike_cp"])
	var qty := int(c["qty"])
	var margin_cp := int(c["margin_posted_cp"])

	var pnl_cp := (spot_cp - strike_cp) * qty if String(c["side"]) == "long" else (strike_cp - spot_cp) * qty
	var payout_cp := 0
	var mc_triggered := false
	var mc_paid := 0
	var mc_debt := 0

	if pnl_cp >= 0:
		# Profitable hedge: return margin + profit from futures_clearinghouse_cp (capped by liquidity)
		var total_due := margin_cp + pnl_cp
		payout_cp = mini(total_due, futures_clearinghouse_cp)
		futures_clearinghouse_cp -= payout_cp
		sl["coin_cp"] = int(sl["coin_cp"]) + payout_cp
	else:
		var loss_cp := -pnl_cp
		if loss_cp <= margin_cp:
			# Loss absorbed within posted margin; remainder returned to trader
			payout_cp = margin_cp - loss_cp
			futures_clearinghouse_cp -= payout_cp
			sl["coin_cp"] = int(sl["coin_cp"]) + payout_cp
		else:
			# MARGIN CALL! Entire posted margin forfeited + excess deficit collected from purse or booked as debt!
			mc_triggered = true
			var deficit := loss_cp - margin_cp
			mc_paid = mini(deficit, int(sl["coin_cp"]))
			sl["coin_cp"] = int(sl["coin_cp"]) - mc_paid
			futures_clearinghouse_cp += mc_paid
			mc_debt = deficit - mc_paid
			sl["margin_calls_suffered"] = int(sl["margin_calls_suffered"]) + 1
			if mc_debt > 0:
				sl["unpaid_debt_cp"] = int(sl["unpaid_debt_cp"]) + mc_debt

	sl["futures_realized_pnl_cp"] = int(sl["futures_realized_pnl_cp"]) + pnl_cp
	c["status"] = "settled"
	c["settlement_spot_cp"] = spot_cp
	c["pnl_cp"] = pnl_cp
	c["payout_cp"] = payout_cp
	c["margin_call_triggered"] = mc_triggered
	c["margin_call_paid_cp"] = mc_paid
	c["margin_call_debt_cp"] = mc_debt

	futures_log.append({
		"contract_id": contract_id,
		"slot_id": slot_id,
		"commodity": comm,
		"side": String(c["side"]),
		"qty": qty,
		"strike_cp": strike_cp,
		"spot_cp": spot_cp,
		"pnl_cp": pnl_cp,
		"margin_call": mc_triggered,
		"day": current_day,
	})

	if mc_triggered:
		_push_slot_notice(slot_id, "event.PriceShock", sid, 0.85,
			"MARGIN CALL on %s %s future! Loss %d cp exceeded margin (%d cp collected, %d cp debt)." % [
				String(c["side"]).to_upper(), comm.capitalize(), -pnl_cp, mc_paid, mc_debt
			], true)

	return {
		"ok": true,
		"contract_id": contract_id,
		"spot_cp": spot_cp,
		"strike_cp": strike_cp,
		"pnl_cp": pnl_cp,
		"payout_cp": payout_cp,
		"margin_call_triggered": mc_triggered,
		"margin_call_paid_cp": mc_paid,
		"margin_call_debt_cp": mc_debt,
	}


func get_futures_contract(contract_id: int) -> Dictionary:
	if not futures_contracts.has(contract_id):
		return {}
	return (futures_contracts[contract_id] as Dictionary).duplicate(true)


# ==============================================================================
# 5. PAWNSHOPS, COLLATERALIZED LOANS, FORFEITURE-TO-AUCTION & DEBTOR'S GAOL
# ==============================================================================

## Pawns a real `$i64` `ItemLedger` heirloom at `6000 bp` LTV cash advance + `400 bp`/week interest!
func pledge_pawn_heirloom(slot_id: int, settlement_id: int, item_id: int, grace_days: int = PAWN_DEFAULT_GRACE_DAYS) -> Dictionary:
	if not is_valid_slot(slot_id) or not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown_settlement"}
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return {"ok": false, "error": "item_ledger_required"}

	var item: ItemModel = item_ledger.get_item(slot_id, item_id)
	if item == null:
		return {"ok": false, "error": "item_not_in_slot_ledger"}

	var appraisal_cp := _appraise_item_model_cp(item, 400)
	var advance_cp := maxi(25, _mul_bps(appraisal_cp, PAWN_LTV_BPS))
	if pawn_vault_cp < advance_cp:
		return {"ok": false, "error": "pawnshop_vault_insufficient"}

	# Remove real ItemModel from slot's ItemLedger into Pawnshop Curio Cage vault!
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	item_ledger._remove_item_from_all_containers(ldst, item_id)
	var eq: Dictionary = ldst["equipment"]
	for ek: String in eq:
		if int(eq[ek]) == item_id:
			eq[ek] = 0
	(ldst["items"] as Dictionary).erase(item_id)
	(ldst["promoted_item_ids"] as Array).erase(item_id)
	item_ledger._recompute_encumbrance(ldst)

	item.record_event("traded", current_tick, current_year, int((slots[slot_id] as Dictionary)["person_id"]),
		String((slots[slot_id] as Dictionary)["name"]), String((settlements[settlement_id] as Dictionary)["name"]),
		"Pawned at Curio Cage for %d cp (60%% LTV of %d cp)" % [advance_cp, appraisal_cp])
	pawn_item_escrow[item_id] = item.to_save_dict()

	pawn_vault_cp -= advance_cp
	var sl: Dictionary = slots[slot_id]
	sl["coin_cp"] = int(sl["coin_cp"]) + advance_cp

	var tid := _alloc_i64_id(58, RealmRng.STREAM_ECO_TRADE, next_ticket_seq, item_id ^ slot_id)
	next_ticket_seq += 1
	var gdays := clampi(grace_days, 7, 42)
	var ticket := {
		"ticket_id": tid,
		"slot_id": slot_id,
		"borrower_name": String(sl["name"]),
		"settlement_id": settlement_id,
		"settlement_name": String((settlements[settlement_id] as Dictionary)["name"]),
		"item_id": item_id,
		"item_name": item.display_name,
		"appraisal_cp": appraisal_cp,
		"principal_cp": advance_cp,
		"weekly_interest_bps": PAWN_WEEKLY_INTEREST_BPS,
		"issued_day": current_day,
		"grace_expiry_day": current_day + gdays,
		"status": "active",
		"interest_paid_cp": 0,
		"forfeited_lot_id": 0,
	}
	pawn_tickets[tid] = ticket
	return {"ok": true, "ticket_id": tid, "advance_cp": advance_cp, "appraisal_cp": appraisal_cp, "ticket": ticket.duplicate(true)}


func compute_pawn_redemption_due(ticket_id: int) -> Dictionary:
	if not pawn_tickets.has(ticket_id):
		return {"ok": false, "error": "unknown_ticket"}
	var t: Dictionary = pawn_tickets[ticket_id]
	var elapsed_days := maxi(1, current_day - int(t["issued_day"]))
	var weeks_started := (elapsed_days + 6) / 7  # ceiling weeks (at least 1 week interest)
	var principal := int(t["principal_cp"])
	var interest := maxi(1, _mul_bps(principal, int(t["weekly_interest_bps"]) * weeks_started))
	return {
		"ok": true,
		"ticket_id": ticket_id,
		"principal_cp": principal,
		"weeks_billed": weeks_started,
		"interest_cp": interest,
		"total_due_cp": principal + interest,
	}


## Redeems a pledged `$i64` heirloom before grace expiry -> exact ItemModel returns to slot's `ItemLedger`!
func redeem_pawn_ticket(slot_id: int, ticket_id: int) -> Dictionary:
	if not is_valid_slot(slot_id) or not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not pawn_tickets.has(ticket_id):
		return {"ok": false, "error": "unknown_ticket"}
	var t: Dictionary = pawn_tickets[ticket_id]
	if int(t["slot_id"]) != slot_id:
		return {"ok": false, "error": "ticket_owned_by_other_slot"}
	if String(t["status"]) != "active":
		return {"ok": false, "error": "ticket_not_active"}
	if current_day > int(t["grace_expiry_day"]):
		return {"ok": false, "error": "grace_period_expired"}

	var due := compute_pawn_redemption_due(ticket_id)
	var total_due := int(due["total_due_cp"])
	var interest_cp := int(due["interest_cp"])
	var sl: Dictionary = slots[slot_id]
	if int(sl["coin_cp"]) < total_due:
		return {"ok": false, "error": "insufficient_coin_to_redeem", "total_due_cp": total_due}

	sl["coin_cp"] = int(sl["coin_cp"]) - total_due
	pawn_vault_cp += total_due

	var iid := int(t["item_id"])
	var returned_to_ledger := false
	if pawn_item_escrow.has(iid):
		var parsed := ItemModel.from_dict(pawn_item_escrow[iid])
		pawn_item_escrow.erase(iid)
		if bool(parsed.get("ok", false)) and item_ledger != null and item_ledger.is_slot_active(slot_id):
			var it: ItemModel = parsed["item"]
			it.owner_of_record = int(sl["person_id"])
			it.holder_id = int(sl["person_id"])
			it.record_event("traded", current_tick, current_year, int(sl["person_id"]), String(sl["name"]),
				String(t["settlement_name"]), "Redeemed from Pawnshop Curio Cage for %d cp (+%d cp interest)" % [total_due, interest_cp])
			var ldst: Dictionary = item_ledger.slot_state(slot_id)
			(ldst["items"] as Dictionary)[iid] = it
			if it.promoted:
				item_ledger._track_promotion(ldst, iid)
			item_ledger._recompute_encumbrance(ldst)
			returned_to_ledger = true

	t["status"] = "redeemed"
	t["interest_paid_cp"] = interest_cp
	sl["pawn_tickets_redeemed"] = int(sl["pawn_tickets_redeemed"]) + 1
	return {
		"ok": true,
		"ticket_id": ticket_id,
		"item_id": iid,
		"total_paid_cp": total_due,
		"interest_cp": interest_cp,
		"returned_to_ledger": returned_to_ledger,
	}


func get_pawn_ticket(ticket_id: int) -> Dictionary:
	if not pawn_tickets.has(ticket_id):
		return {}
	return (pawn_tickets[ticket_id] as Dictionary).duplicate(true)


## Issues an unsecured Merchant Promissory Bond (cash from pawn_vault_cp; defaulting triggers Debtor's Gaol!).
func issue_unsecured_bond(slot_id: int, settlement_id: int, principal_cp: int, term_days: int = 7) -> Dictionary:
	if not is_valid_slot(slot_id) or not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_slot"}
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown_settlement"}
	if principal_cp < 50 or term_days < 1 or pawn_vault_cp < principal_cp:
		return {"ok": false, "error": "invalid_bond_terms"}

	pawn_vault_cp -= principal_cp
	var sl: Dictionary = slots[slot_id]
	sl["coin_cp"] = int(sl["coin_cp"]) + principal_cp
	var interest_cp := maxi(15, _mul_bps(principal_cp, 1000))  # 10% bond coupon
	var bid := _alloc_i64_id(58, RealmRng.STREAM_POL_JUSTICE, next_bond_seq, settlement_id ^ slot_id)
	next_bond_seq += 1
	var bond := {
		"bond_id": bid,
		"slot_id": slot_id,
		"settlement_id": settlement_id,
		"settlement_name": String((settlements[settlement_id] as Dictionary)["name"]),
		"principal_cp": principal_cp,
		"amount_due_cp": principal_cp + interest_cp,
		"issued_day": current_day,
		"due_day": current_day + term_days,
		"status": "active",
		"writ_id": 0,
	}
	unsecured_bonds[bid] = bond
	return {"ok": true, "bond_id": bid, "bond": bond.duplicate(true)}


## Advances simulation days: forfeits overdue pawn tickets straight onto the Estate Auction block,
## triggers Debtor's Gaol writs on defaulted unsecured bonds, and tracks automatic work-off!
func advance_days(days: int) -> Dictionary:
	if days <= 0:
		return {"ok": false, "error": "days_must_be_positive"}
	current_day += days
	current_tick += days * 1440

	var forfeited_tickets: Array[int] = []
	var created_auction_lots: Array[int] = []
	var new_gaol_writs: Array[int] = []

	# 1. Check overdue Pawn Tickets -> AUTOMATICALLY FORFEIT HEIRLOOM ONTO NEXT ESTATE AUCTION!
	for tid: int in _sorted_int_keys(pawn_tickets):
		var t: Dictionary = pawn_tickets[tid]
		if String(t["status"]) != "active":
			continue
		if current_day > int(t["grace_expiry_day"]):
			var forf := _forfeit_pawn_ticket_to_auction(tid)
			if bool(forf.get("ok", false)):
				forfeited_tickets.append(tid)
				created_auction_lots.append(int(forf["lot_id"]))

	# 2. Check overdue Unsecured Bonds -> Trigger DEBTOR'S GAOL WRIT + TrialSim + NoticeFeed!
	for bid: int in _sorted_int_keys(unsecured_bonds):
		var b: Dictionary = unsecured_bonds[bid]
		if String(b["status"]) != "active":
			continue
		if current_day > int(b["due_day"]):
			var wres := _commit_debtor_to_gaol(int(b["slot_id"]), int(b["settlement_id"]), int(b["amount_due_cp"]), "unsecured_bond_default", bid)
			b["status"] = "defaulted"
			if bool(wres.get("ok", false)):
				b["writ_id"] = int(wres["writ_id"])
				new_gaol_writs.append(int(wres["writ_id"]))

	return {
		"ok": true,
		"current_day": current_day,
		"current_tick": current_tick,
		"forfeited_tickets": forfeited_tickets,
		"created_auction_lots": created_auction_lots,
		"new_gaol_writs": new_gaol_writs,
	}


func _forfeit_pawn_ticket_to_auction(ticket_id: int) -> Dictionary:
	var t: Dictionary = pawn_tickets[ticket_id]
	var sid := int(t["settlement_id"])
	var iid := int(t["item_id"])
	var slot_id := int(t["slot_id"])
	var due := compute_pawn_redemption_due(ticket_id)
	var reserve := maxi(int(t["principal_cp"]), int(due["total_due_cp"]))
	var auc_id := _get_or_open_settlement_auction(sid)

	# Transfer the exact `$i64` ItemModel from Pawnshop Curio Cage straight onto the Estate Auction block!
	var item_dict: Dictionary = pawn_item_escrow.get(iid, {})
	if not item_dict.is_empty():
		pawn_item_escrow.erase(iid)
		var parsed := ItemModel.from_dict(item_dict)
		if bool(parsed.get("ok", false)):
			var it: ItemModel = parsed["item"]
			it.record_event("traded", current_tick, current_year, 0, "Curio Cage Pawnbroker",
				String(t["settlement_name"]), "Forfeited pawn collateral moved to Estate Auction block")
			auction_item_escrow[iid] = it.to_save_dict()
		else:
			auction_item_escrow[iid] = item_dict

	var cert_hash := RealmRng.hash_variant([world_seed, iid, ticket_id, "forfeited_pawn"]).substr(0, 16)
	var lot_res := _register_lot(auc_id, {
		"item_id": iid,
		"item_name": String(t["item_name"]),
		"item_category": "forfeited_heirloom",
		"promoted": true,
		"appraisal_cp": int(t["appraisal_cp"]),
		"provenance_cert": cert_hash,
		"reserve_cp": reserve,
		"auction_mode": "english",
		"consignor_kind": "pawnshop",
		"consignor_slot": -1,
		"consignor_name": "Curio Cage Pawnshop of %s" % String(t["settlement_name"]),
		"origin_kind": "forfeited_pawn",
		"source_ticket_id": ticket_id,
	})
	t["status"] = "forfeited"
	t["forfeited_lot_id"] = int(lot_res.get("lot_id", 0))
	if slots.has(slot_id):
		var sl: Dictionary = slots[slot_id]
		sl["pawn_tickets_defaulted"] = int(sl["pawn_tickets_defaulted"]) + 1

	_push_slot_notice(slot_id, "event.Seizure", sid, 0.90,
		"Pawn ticket defaulted! '%s' seized & listed as Lot #%d at %s Estate Auction." % [
			String(t["item_name"]), int((lot_res["lot"] as Dictionary)["lot_no"]), String(t["settlement_name"])
		], true)
	return lot_res


func _commit_debtor_to_gaol(slot_id: int, settlement_id: int, debt_cp: int, reason: String, ref_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var sl: Dictionary = slots[slot_id]
	var wid := _alloc_i64_id(57, RealmRng.STREAM_POL_JUSTICE, next_writ_seq, settlement_id ^ slot_id ^ ref_id)
	next_writ_seq += 1

	sl["in_debtors_gaol"] = true
	sl["gaol_settlement_id"] = settlement_id
	sl["gaol_debt_cp"] = int(sl["gaol_debt_cp"]) + debt_cp
	sl["gaol_writ_id"] = wid

	var trial_crime_id := 0
	if trial_sim != null:
		trial_sim.ensure_slot(slot_id, int(sl["coin_cp"]), 0)
		var cr := trial_sim.record_crime(slot_id, {
			"deed_kind": "Theft",
			"subtype": "debt_default",
			"faction_id": "merchant_guild",
			"hops": 0,
			"confidence": 255,
			"bounty_delta": debt_cp,
			"tick": current_tick,
			"traced": true,
			"witness_ids": [],
		})
		if bool(cr.get("ok", false)):
			trial_crime_id = int((cr["crime"] as Dictionary)["crime_id"])

	var sname := String((settlements.get(settlement_id, {}) as Dictionary).get("name", "Magistrate Court"))
	var writ := {
		"writ_id": wid,
		"slot_id": slot_id,
		"debtor_name": String(sl["name"]),
		"settlement_id": settlement_id,
		"settlement_name": sname,
		"debt_cp": int(sl["gaol_debt_cp"]),
		"reason": reason,
		"ref_id": ref_id,
		"trial_crime_id": trial_crime_id,
		"issued_day": current_day,
		"status": "in_custody",
		"resolved_by_slot": -1,
		"resolution_method": "",
	}
	gaol_writs[wid] = writ
	gaol_log.append({
		"action": "committed", "writ_id": wid, "slot_id": slot_id,
		"debt_cp": int(sl["gaol_debt_cp"]), "reason": reason, "day": current_day,
	})
	_push_slot_notice(slot_id, "event.Verdict", settlement_id, 0.94,
		"Debtor's Gaol Writ #%d: Committed in %s for %d cp unpaid debt (%s)." % [
			next_writ_seq - 1, sname, int(sl["gaol_debt_cp"]), reason
		], true)
	return {"ok": true, "writ_id": wid, "trial_crime_id": trial_crime_id, "writ": writ.duplicate(true)}


## Releases a slot from Debtor's Gaol via `pay_bail` (self), `work_off` (labor days), or
## `friend_bailout` (Co-op Slot 1 paying Slot 0's bail!).
func resolve_gaol_custody(actor_slot: int, target_slot: int, method: String, work_days: int = 1) -> Dictionary:
	if not is_valid_slot(actor_slot) or not is_slot_active(actor_slot):
		return {"ok": false, "error": "inactive_actor_slot"}
	if not is_valid_slot(target_slot) or not is_slot_active(target_slot):
		return {"ok": false, "error": "inactive_target_slot"}
	if not (method in VALID_GAOL_METHODS):
		return {"ok": false, "error": "invalid_gaol_method"}

	var debtor: Dictionary = slots[target_slot]
	if not bool(debtor["in_debtors_gaol"]):
		return {"ok": false, "error": "target_not_in_debtors_gaol"}
	var debt := int(debtor["gaol_debt_cp"])
	var gsid := int(debtor["gaol_settlement_id"])
	var wid := int(debtor["gaol_writ_id"])

	if method == "pay_bail":
		if actor_slot != target_slot:
			return {"ok": false, "error": "use_friend_bailout_for_other_slot"}
		if int(debtor["coin_cp"]) < debt:
			return {"ok": false, "error": "insufficient_coin_for_bail", "debt_cp": debt}
		debtor["coin_cp"] = int(debtor["coin_cp"]) - debt
		pawn_vault_cp += debt
		return _finish_gaol_release(target_slot, actor_slot, wid, gsid, "pay_bail", debt)

	if method == "friend_bailout":
		if actor_slot == target_slot:
			return {"ok": false, "error": "friend_bailout_requires_different_slot"}
		var friend: Dictionary = slots[actor_slot]
		if bool(friend["in_debtors_gaol"]):
			return {"ok": false, "error": "bailout_payer_in_gaol"}
		if int(friend["coin_cp"]) < debt:
			return {"ok": false, "error": "friend_insufficient_coin_for_bailout", "debt_cp": debt}
		friend["coin_cp"] = int(friend["coin_cp"]) - debt
		friend["bailouts_funded"] = int(friend["bailouts_funded"]) + 1
		pawn_vault_cp += debt
		return _finish_gaol_release(target_slot, actor_slot, wid, gsid, "friend_bailout", debt)

	# `work_off`: Debtor works off debt inside gaol at WORK_OFF_CP_PER_DAY
	if actor_slot != target_slot:
		return {"ok": false, "error": "only_debtor_can_work_off"}
	var d_cnt := clampi(work_days, 1, 60)
	var credit := d_cnt * WORK_OFF_CP_PER_DAY
	debtor["gaol_days_served"] = int(debtor["gaol_days_served"]) + d_cnt
	current_day += d_cnt
	current_tick += d_cnt * 1440
	var rem := maxi(0, debt - credit)
	debtor["gaol_debt_cp"] = rem
	if rem == 0:
		return _finish_gaol_release(target_slot, actor_slot, wid, gsid, "work_off", 0)
	return {"ok": true, "released": false, "method": "work_off", "remaining_debt_cp": rem, "days_served": int(debtor["gaol_days_served"])}


func _finish_gaol_release(target_slot: int, payer_slot: int, wid: int, gsid: int, method: String, paid_cp: int) -> Dictionary:
	var debtor: Dictionary = slots[target_slot]
	debtor["in_debtors_gaol"] = false
	debtor["gaol_debt_cp"] = 0
	debtor["gaol_writ_id"] = 0
	if gaol_writs.has(wid):
		var w: Dictionary = gaol_writs[wid]
		w["status"] = "released"
		w["resolved_by_slot"] = payer_slot
		w["resolution_method"] = method

	var payer_name := String((slots[payer_slot] as Dictionary)["name"])
	var debtor_name := String(debtor["name"])
	gaol_log.append({
		"action": "released", "writ_id": wid, "target_slot": target_slot,
		"payer_slot": payer_slot, "method": method, "paid_cp": paid_cp, "day": current_day,
	})
	var msg := "%s freed from Debtor's Gaol (%s, %d cp paid by %s)." % [debtor_name, method, paid_cp, payer_name]
	_push_slot_notice(target_slot, "event.Pardon", gsid, 0.86, msg, true)
	if payer_slot != target_slot:
		_push_slot_notice(payer_slot, "event.Pardon", gsid, 0.80, msg, true)
	return {
		"ok": true,
		"released": true,
		"target_slot": target_slot,
		"payer_slot": payer_slot,
		"method": method,
		"paid_cp": paid_cp,
		"writ_id": wid,
	}


# ==============================================================================
# NOTICEFEED HELPERS
# ==============================================================================

func _push_slot_notice(slot_id: int, event_kind: String, settlement_id: int, importance: float, text: String, player_caused: bool) -> void:
	if notice_feed == null or not NoticeFeed.is_valid_slot(slot_id):
		return
	if not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	var eid := _alloc_i64_id(56, RealmRng.STREAM_SYS_DIAG, next_event_seq, settlement_id ^ slot_id)
	next_event_seq += 1
	notice_feed.push_event(slot_id, event_kind, {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"toast_when_override": true,
		"is_actor": player_caused,
		"witnessed": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_event_seq * 4) * 1000,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
	})


func _broadcast_notice(event_kind: String, settlement_id: int, importance: float, text: String, player_caused: bool) -> void:
	if notice_feed == null:
		return
	for sl: int in _sorted_int_keys(slots):
		_push_slot_notice(sl, event_kind, settlement_id, importance, text, player_caused)


# ==============================================================================
# DETERMINISTIC HASHING & LOSSLESS `$i64` FORMAT-3 `.RLMSAV` (`ECON` + `LDGR`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"escrow_vault_cp": escrow_vault_cp,
		"auction_house_treasury_cp": auction_house_treasury_cp,
		"magistrate_treasury_cp": magistrate_treasury_cp,
		"pawn_vault_cp": pawn_vault_cp,
		"futures_clearinghouse_cp": futures_clearinghouse_cp,
		"total_minted_cp": total_minted_cp,
		"next_auction_seq": next_auction_seq,
		"next_lot_seq": next_lot_seq,
		"next_bid_seq": next_bid_seq,
		"next_cartel_seq": next_cartel_seq,
		"next_contract_seq": next_contract_seq,
		"next_ticket_seq": next_ticket_seq,
		"next_bond_seq": next_bond_seq,
		"next_writ_seq": next_writ_seq,
		"next_bidder_seq": next_bidder_seq,
		"next_event_seq": next_event_seq,
		"realms": _export_int_map(realms),
		"settlements": _export_int_map(settlements),
		"npc_bidders": _export_int_map(npc_bidders),
		"house_crests": _export_int_map(house_crests),
		"auctions": _export_int_map(auctions),
		"lots": _export_int_map(lots),
		"cartels": _export_int_map(cartels),
		"futures_contracts": _export_int_map(futures_contracts),
		"pawn_tickets": _export_int_map(pawn_tickets),
		"unsecured_bonds": _export_int_map(unsecured_bonds),
		"gaol_writs": _export_int_map(gaol_writs),
		"auction_item_escrow": _export_int_map(auction_item_escrow),
		"pawn_item_escrow": _export_int_map(pawn_item_escrow),
		"npc_acquired_items": _export_int_map(npc_acquired_items),
		"slots": _export_int_map(slots),
		"hammer_log": hammer_log.duplicate(true),
		"collusion_audit_log": collusion_audit_log.duplicate(true),
		"cartel_log": cartel_log.duplicate(true),
		"futures_log": futures_log.duplicate(true),
		"gaol_log": gaol_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


static func _export_int_map(m: Dictionary) -> Dictionary:
	var out := {}
	for k: int in _sorted_int_keys(m):
		out[str(k)] = (m[k] as Dictionary).duplicate(true)
	return out


static func _import_int_map(src_v: Variant, key_field: String = "") -> Dictionary:
	var out := {}
	if not (src_v is Dictionary):
		return out
	var src: Dictionary = src_v
	for sk: String in _sorted_str_keys(src):
		var v: Dictionary = (src[sk] as Dictionary).duplicate(true)
		var ik := int(v[key_field]) if (key_field != "" and v.has(key_field)) else sk.to_int()
		out[ik] = v
	return out


## Transactional state restore validating format, schema version, SHA-256 checksum & integer fields.
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_format"}
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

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
		"escrow_vault_cp", "auction_house_treasury_cp", "magistrate_treasury_cp",
		"pawn_vault_cp", "futures_clearinghouse_cp", "total_minted_cp",
		"next_auction_seq", "next_lot_seq", "next_bid_seq", "next_cartel_seq",
		"next_contract_seq", "next_ticket_seq", "next_bond_seq", "next_writ_seq",
		"next_bidder_seq", "next_event_seq",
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
	escrow_vault_cp = int(d["escrow_vault_cp"])
	auction_house_treasury_cp = int(d["auction_house_treasury_cp"])
	magistrate_treasury_cp = int(d["magistrate_treasury_cp"])
	pawn_vault_cp = int(d["pawn_vault_cp"])
	futures_clearinghouse_cp = int(d["futures_clearinghouse_cp"])
	total_minted_cp = int(d["total_minted_cp"])
	next_auction_seq = int(d["next_auction_seq"])
	next_lot_seq = int(d["next_lot_seq"])
	next_bid_seq = int(d["next_bid_seq"])
	next_cartel_seq = int(d["next_cartel_seq"])
	next_contract_seq = int(d["next_contract_seq"])
	next_ticket_seq = int(d["next_ticket_seq"])
	next_bond_seq = int(d["next_bond_seq"])
	next_writ_seq = int(d["next_writ_seq"])
	next_bidder_seq = int(d["next_bidder_seq"])
	next_event_seq = int(d["next_event_seq"])

	realms = _import_int_map(d.get("realms"), "id")
	settlements = _import_int_map(d.get("settlements"), "id")
	npc_bidders = _import_int_map(d.get("npc_bidders"), "bidder_id")
	house_crests = _import_int_map(d.get("house_crests"))
	auctions = _import_int_map(d.get("auctions"), "auction_id")
	lots = _import_int_map(d.get("lots"), "lot_id")
	cartels = _import_int_map(d.get("cartels"), "cartel_id")
	futures_contracts = _import_int_map(d.get("futures_contracts"), "contract_id")
	pawn_tickets = _import_int_map(d.get("pawn_tickets"), "ticket_id")
	unsecured_bonds = _import_int_map(d.get("unsecured_bonds"), "bond_id")
	gaol_writs = _import_int_map(d.get("gaol_writs"), "writ_id")
	auction_item_escrow = _import_int_map(d.get("auction_item_escrow"), "item_id")
	pawn_item_escrow = _import_int_map(d.get("pawn_item_escrow"), "item_id")
	npc_acquired_items = _import_int_map(d.get("npc_acquired_items"), "item_id")
	slots = _import_int_map(d.get("slots"), "slot_id")

	hammer_log = _copy_dict_array(d.get("hammer_log"))
	collusion_audit_log = _copy_dict_array(d.get("collusion_audit_log"))
	cartel_log = _copy_dict_array(d.get("cartel_log"))
	futures_log = _copy_dict_array(d.get("futures_log"))
	gaol_log = _copy_dict_array(d.get("gaol_log"))
	command_history = _copy_dict_array(d.get("command_history"))

	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(src_v: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if src_v is Array:
		for r: Variant in (src_v as Array):
			if r is Dictionary:
				out.append((r as Dictionary).duplicate(true))
	return out


## Packs `MarketAuctionSim` (ECON mixed chunk) + optional `ItemLedger` (LDGR slot chunk) into a
## canonical `SaveGame` Format-3 `.rlmsav` binary envelope (`KNOB`, `PSLT`, `LDGR`, `ECON`, `END_`).
func pack_format3_envelope(slot_list: Array = [], ledger: ItemLedger = null) -> Dictionary:
	var slots_clean: Array[int] = []
	var src: Array = slot_list if not slot_list.is_empty() else active_slots()
	for sv: Variant in src:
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
		"game_build": "realmgdx-market-auctions",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "market_auctions_econ_ldgr_state",
	}

	var full_snap := export_state_dict(true)
	var econ_sections: Array = [SaveGame.slot_section(SaveGame.SHARED_SECTION, full_snap, 1)]
	for s: int in slots_clean:
		if has_slot(s):
			econ_sections.append(SaveGame.slot_section(s, (full_snap["slots"] as Dictionary).get(str(s), {}), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	var use_ledger := ledger if ledger != null else item_ledger
	if use_ledger != null:
		var ldgr_sections: Array = use_ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections, 1, SaveGame.F_OPTIONAL))
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores `MarketAuctionSim` (`ECON`) + optional `ItemLedger` (`LDGR`) from Format-3 `.rlmsav`.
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

	var sim := MarketAuctionSim.new(1, 0, 1)
	var imp := sim.import_state_dict(decoded[shared_key], true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "code": "import_failed", "error": String(imp.get("error", "import_failed"))}

	var ledger_restored := false
	if restore_ledger != null and by_tag.has("LDGR"):
		var lres := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		if not bool(lres.get("ok", false)):
			return {"ok": false, "code": "ldgr_restore_failed", "error": String(lres.get("error", "ldgr_restore_failed"))}
		ledger_restored = true

	return {
		"ok": true,
		"sim": sim,
		"ledger_restored": ledger_restored,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
