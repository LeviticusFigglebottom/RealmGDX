class_name ValleySurfaces
extends RefCounted
## M4 Player Gameplay Surfaces (GAME_PLAN §6 M4, GAPS G-6/G-18/G-20/G-26/G-29/G-31/G-55).
## Strictly multiplayer-ready (MULTIPLAYER_READY.md) and integrated onto canonical Step 0 core:
##   - ZERO player singletons; every piece of state is keyed by `player_slot: int` (and `person_id: int`).
##   - Every player action enters via a validated GameCommand routed through PlayerSlots + CommandOps + CommandBus
##     and sorted by (arrival, player_slot, client_seq).
##   - Canonical CommandOps folding (INTEGRATION_PLAN §5 Decision #3, zero duplicate near-alias ops):
##       * market_buy  -> canonical &"buy"  ({source = &"market", good = ..., qty = ...})
##       * market_sell -> canonical &"sell" ({source = &"market", good = ..., qty = ...})
##       * pay_fine    -> canonical &"pay"  ({kind = &"fine", fine_id = ...})
##       * sleep_rest  -> canonical &"rest" ({kind = &"sleep", hours = ..., inn_id = ...})
##   - Genuinely distinct new SIM verbs registered via CommandOps.register():
##       rent_room, day_labour, discover_tile, add_map_pin, add_journal, issue_fine,
##       resist_fine, agree_compression, set_price_mult, toggle_needs_mode, tick_needs.
##   - World time compression (rest / day_labour clock skip) respects MULTIPLAYER_READY.md Rule 8:
##     single-player auto-agrees; 2+ active players require unanimous agreement via rest / agree_compression.
##   - Full $i64-safe persistence via RealmRng.canonical_json() / parse_json_safe() (docs/SAVES.md §2.3).

signal command_applied(record: Dictionary)
signal command_rejected(player_slot: int, op: StringName, reason: String)
signal deed_emitted(deed: Dictionary)

const SAVE_VERSION := 1
const BP := 10000
const MIN_PRICE_MULT_BP := 2500      # 0.25x floor (GAME_PLAN §4.4)
const MAX_PRICE_MULT_BP := 40000     # 4.00x ceiling (GAME_PLAN §4.4)
const SELL_RATIO_BP := 7500          # merchants buy at 75% of current local price
## economy.trade_terms (the journey's rule): what a stall pays, in basis points of its own price.
const TRADE_TERMS := {"generous": 8500, "usual": SELL_RATIO_BP, "hard": 5000}
var sell_ratio_bp: int = SELL_RATIO_BP
const INN_ROOM_RATE := 12            # copper coins per night
const MAX_NIGHTS := 365
const MAX_QTY := 10000
const MAX_FINE := 1000000
const MAX_BOUNTY := 10000000
const MAX_COIN := 1000000000
## Cloud Z (test_z_long_play, P soak band S8): the player's journal here and the deed log kept only their newest
## rows; both grew by every rest, shift and trade for as long as the game ran (the save with them).
const JOURNAL_KEEP := 200
const DEEDS_LOG_KEEP := 256
const COMMAND_LOG_KEEP := 4096

const NEEDS_MODE_OFF := &"off"
const NEEDS_MODE_WET_COLD := &"wet_cold"

## Canonical 8 basic goods from GAME_PLAN §4.4 (base prices divisible by 4 for exact 75% integer payouts).
const BASE_PRICES := {
	&"grain":         12,
	&"meat_fish":     16,
	&"timber":        12,
	&"stone":         16,
	&"iron":          28,
	&"tools_weapons": 48,
	&"cloth":         24,
	&"luxury":        80,
}

## Day labour workplaces (M4 lite structures: smithy, sawmill, farmstead).
const WORKPLACES := {
	&"smithy":    {wage = 24, hours = 6, output = &"tools_weapons", out_qty = 1, sfx = &"anvil_hit",    bark = "Good hammer work—here's your copper."},
	&"sawmill":   {wage = 18, hours = 6, output = &"timber",        out_qty = 2, sfx = &"saw_cut",      bark = "Clean planks stacked. Take your pay."},
	&"farmstead": {wage = 14, hours = 6, output = &"grain",         out_qty = 2, sfx = &"wheat_scythe", bark = "Fair day in the furrow. Earned every coin."},
}

const DISPLAY_NAMES := {
	&"sunken_flagon": "The Sunken Flagon",
	&"harrow_ford": "Harrow Ford",
	&"smithy": "Smithy",
	&"sawmill": "Sawmill",
	&"farmstead": "Farmstead",
	&"grain": "Grain",
	&"meat_fish": "Meat & Fish",
	&"timber": "Timber",
	&"stone": "Stone",
	&"iron": "Iron",
	&"tools_weapons": "Tools & Weapons",
	&"cloth": "Cloth",
	&"luxury": "Luxury Goods",
	&"trespass": "trespass",
	&"brawl": "brawl",
	&"famine": "famine",
}

var seed := 1
var slots: PlayerSlots
var bus: CommandBus
var needs: RefCounted                # NeedsSim when res://surfaces/needs_sim.gd is present, else _LocalNeedsState
var audio: MaterialAudio
var world_hour := 8                  # authoritative world sim clock (hours since day 0 00:00)
var tick := 0
var _players: Dictionary = {}        # player_slot (int) -> PlayerState Dictionary
var _next_fine_id := 1
var _next_comp_id := 1
var pending_compression: Dictionary = {active = false, id = 0, kind = &"", hours = 0, sleepers = {}, votes = {}}
var command_log: Array[Dictionary] = []
var deeds_log: Array[Dictionary] = []

## Settlement market state (shared world state observed & mutated cleanly via commands).
## B2 (cloud X factions): the home market's buy-price relief from an enacted council tariff motion, in basis points
## (0 = none, capped at MAX_POLICY_RELIEF_BP). Derived state: ValleyCouncil sets it from its saved policy effects on
## every day and frame, so it is not saved here.
const MAX_POLICY_RELIEF_BP := 2500
var policy_buy_relief_bp := 0
## Cloud SK: the skill book whose trade perks price a slot's own trades at the stall (set by the walked valley's
## presence hooks; derived, not saved; null: every slot pays the board's price). `last_trade_cp`: the copper the
## newest applied buy or sell moved (learning by doing reads it after command_applied).
var skill_book: SkillBook = null
var last_trade_cp := 0
## A shut market (the walked town under siege, ValleySiege.apply_market): buy and sell are refused with this reason.
## Not saved: re-derived from the siege at every Chronicle price sync.
var market_closed_reason := ""
## Cloud U: what a siege does to the country's own markets, {settlement id: {food, other (price factors), keep (the share of the
## stock), grain_in, shut (the reason, "" while they trade)}} (ValleySiege.apply_market; not saved, as market_closed_reason).
var siege_press: Dictionary = {}
var market: Dictionary = {
	settlement_id = &"harrow_ford",
	merchant_coin = 1000,          # as data/ai/land.json market.purse_mean_cp, to which it comes back
	stock = {},
	price_mult_bp = {},
}

## Cloud W, one price and one writer (docs/cloud/w/ONE_PRICE.md): `market.price_mult_bp` of the home market is written by settle_prices
## alone. What moves a price is asked, never read back out of the price:
##   board_bp     good -> what the town's board asks: the Chronicle's price under the law, a siege, quarrels, stories, villains and a
##                dragon, as ValleySession's price sync leaves it (set_board). Saved.
##   price_terms  who -> (good) -> basis points on top of the board while a cause lasts: refugees' mouths (RealmCollectors), a decree's
##                tax (ValleyLordWorks). Asked at every settling, so nothing is laid on twice or left behind.
##   own_trade    (good, bp) -> bp: the season, then the glut of the players' own trade (ValleyLand).
## Whoever sets a price by hand (the set_price_mult command, a test) sets the board: settle_prices takes any number it did not write for one.
var board_bp: Dictionary = {}
var price_terms: Dictionary = {}
var own_trade: Callable = Callable()
## () -> void: writes the town's board anew without touching its stock (ValleySession): for a save of before board_bp was kept.
var ask_board: Callable = Callable()
var _settled_bp: Dictionary = {}
var _asking := false
var _board_lost := false

## cloud F (docs/slice/b1/SETTLEMENTS.md 13): the outlying settlements' own markets and inns, region on only (empty
## otherwise, and then neither is saved, so Belorgard's digests are unchanged). Opened by SettlementServices from the
## settlement's data and prices; a buy or sell with args.market = id trades there, a rent_room at a registered inn
## costs that inn's rate.
##   markets: id -> {name, merchant_coin, stock {good: int}, price_mult_bp {good: int}, day (last looked at, refill_market)}
##   inns:    inn id -> {name, rate}
var markets: Dictionary = {}
var inns: Dictionary = {}
## Cloud U laws: the town's own inn under the realm's guest right (basis points of INN_ROOM_RATE; RealmLawBook.apply
## sets it from the law in force, so it is not saved).
var inn_rate_bp := BP
## The exchange rule of the active theme (B5), or null for coin. When set (ValleySession.set_theme_id, from the theme's
## `economy/exchange.json` mode "barter"), a market buy is paid and a market sale is paid out in goods through it
## (`can_pay(slot, cp)`, `settle_buy(slot, cp)`, `settle_sell(slot, cp)`; ThemeSitesLedger) and no coin moves on either
## side. Null: the coin rules below, unchanged.
var exchange: Object = null
## The last barter settlement of a market trade ({} after a coin trade): {ok, id, qty, name}.
var last_exchange: Dictionary = {}


func _init(p_seed := 1, p_needs: RefCounted = null, p_audio: MaterialAudio = null,
		p_slots: PlayerSlots = null, p_bus: CommandBus = null) -> void:
	seed = p_seed
	slots = p_slots if p_slots != null else PlayerSlots.new()
	bus = p_bus if p_bus != null else CommandBus.new(slots)
	if bus.sim_sink.is_null():
		bus.sim_sink = _on_bus_sim_command
	needs = p_needs if p_needs != null else _make_default_needs()
	audio = p_audio if p_audio != null else MaterialAudio.new()
	_register_ops()
	_init_market()


static func _make_default_needs(p_mode: StringName = NEEDS_MODE_WET_COLD) -> RefCounted:
	if ResourceLoader.exists("res://surfaces/needs_sim.gd"):
		var ns := load("res://surfaces/needs_sim.gd")
		if ns != null:
			return ns.new(p_mode)
	return _LocalNeedsState.new(p_mode)


static func display_name(id: StringName) -> String:
	if DISPLAY_NAMES.has(id):
		return String(DISPLAY_NAMES[id])
	var parts := String(id).split("_")
	for i in parts.size():
		if parts[i].length() > 0:
			parts[i] = parts[i].substr(0, 1).to_upper() + parts[i].substr(1)
	return " ".join(parts)


## Registers ONLY genuinely distinct new SIM ops (NEVER registers duplicate near-aliases of
## built-in buy / sell / pay / rest, and NEVER registers Step 1b's swim op).
static func register_ops() -> void:
	_register_ops()


static func _register_ops() -> void:
	for op_spec: Array in [
		[&"rent_room",          ["inn_id"],                          {}],
		[&"day_labour",         ["workplace"],                       {}],
		[&"discover_tile",      ["tile", "kind"],                    {"tile": TYPE_VECTOR2I}],
		[&"add_map_pin",        ["pos", "label"],                    {"pos": TYPE_VECTOR2I, "label": TYPE_STRING}],
		[&"add_journal",        ["kind", "title", "body"],           {"title": TYPE_STRING, "body": TYPE_STRING}],
		[&"issue_fine",         ["jurisdiction", "amount", "reason"], {"amount": TYPE_INT}],
		[&"resist_fine",        ["fine_id"],                         {"fine_id": TYPE_INT}],
		[&"agree_compression",  [],                                  {}],
		[&"set_price_mult",     ["good", "mult_bp"],                 {"mult_bp": TYPE_INT}],
		[&"toggle_needs_mode",  ["mode"],                            {}],
		[&"tick_needs",         ["dt"],                              {}],
	]:
		CommandOps.register(op_spec[0], CommandOps.Route.SIM, op_spec[1], op_spec[2])


func _init_market() -> void:
	market.stock = {}
	market.price_mult_bp = {}
	for g: StringName in BASE_PRICES:
		market.stock[g] = 40
		market.price_mult_bp[g] = BP


## The price sync has written the whole board into market.price_mult_bp: that is the board now, and the prices are settled on it.
func set_board() -> void:
	board_bp = {}
	_board_lost = false
	_settled_bp = {}
	settle_prices()


## Takes the market of a save as it stands: its prices are ours, its board is what was kept beside them ({}: a save of before).
func load_board(d: Dictionary) -> void:
	board_bp = {}
	for g: Variant in d:
		board_bp[StringName(str(g))] = int(d[g])
	_board_lost = d.is_empty()
	_settled_bp = (market.price_mult_bp as Dictionary).duplicate()


## The board's price of `good` with every cause on it but the season and the players' own trade; `without`: one cause left out.
func mean_bp(good: StringName, without: StringName = &"") -> int:
	var bp := int(board_bp.get(good, int((market.price_mult_bp as Dictionary).get(good, BP))))
	var who := price_terms.keys()
	who.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for w: StringName in who:
		var f: Callable = price_terms[w]
		if w != without and f.is_valid():
			bp = clampi(bp * (BP + int(f.call(good))) / BP, MIN_PRICE_MULT_BP, MAX_PRICE_MULT_BP)
	return bp


## What `good` costs at the home market, from its board: mean_bp, then the season and the players' own trade.
func price_bp(good: StringName, without: StringName = &"") -> int:
	var bp := mean_bp(good, without)
	return int(own_trade.call(good, bp)) if own_trade.is_valid() else bp


## The one place that writes the home market's prices. As often as one likes: the same causes give the same price.
func settle_prices() -> void:
	if _asking:
		return
	var mult: Dictionary = market.price_mult_bp
	if _board_lost and ask_board.is_valid():
		_asking = true          # an old save: its prices are ours, but nobody knows any more on what board
		ask_board.call()
		_asking = false
		board_bp = {}
		_settled_bp = {}
	_board_lost = false
	for g: Variant in mult.keys():
		var good := StringName(str(g))
		if not board_bp.has(good) or int(mult[g]) != int(_settled_bp.get(good, -1)):
			board_bp[good] = int(mult[g])
		mult[g] = price_bp(good)
		_settled_bp[good] = int(mult[g])


## Is `bp` the price of `good` as settle_prices left it?
func is_settled(good: StringName, bp: int) -> bool:
	return int(_settled_bp.get(good, -1)) == bp


## Registers a player slot (isolated per-slot wallet, vitals, leases, fines, inventory, map, journal).
func join_player(player_slot: int, person_id: int, starting_coin := 100) -> int:
	var assigned := slots.join(person_id, tick, player_slot)
	var inv := {}
	for g: StringName in BASE_PRICES:
		inv[g] = 0
	_players[assigned] = {
		player_slot = assigned,
		person_id = person_id,
		coin = clampi(starting_coin, 0, MAX_COIN),
		hp = 100,
		max_hp = 100,
		inventory = inv,
		leases = {},            # inn_id (StringName) -> nights_left
		rented_room = {active = false, inn_id = &"", nights_left = 0},
		fines = [],
		wanted = false,
		bounty = 0,
		shifts_worked = 0,
		rest_count = 0,
		map_discovered = {},    # Vector2i -> StringName tile kind
		map_pins = [],          # [{pos: Vector2i, label: String, confidence: int}]
		journal = [],           # [{tick: int, hour: int, kind: StringName, title: String, body: String}]
	}
	needs.call(&"ensure_slot", assigned)
	return assigned


func has_player(player_slot: int) -> bool:
	return _players.has(player_slot)


## The one wanted record (AUDIT_1 item 9): when the valley's law is bound (ValleyLaw.bind_surfaces), `wanted` and
## `bounty` in player_state are read from it (law_record: slot -> {wanted, bounty}), and the fines below are mirrored
## into it as they are issued, paid or resisted (law_fine: slot, op, fine, extra). `fines_due` keeps this list's own
## sum. Unbound (a bare surfaces bus in a headless test), the fields are this bus's own as before.
var law_record: Callable = Callable()
var law_fine: Callable = Callable()


func player_state(player_slot: int) -> Dictionary:
	var out: Dictionary = (_players[player_slot] as Dictionary).duplicate(true)
	if law_record.is_valid():
		var r: Dictionary = law_record.call(player_slot)
		out["fines_due"] = int(out.get("bounty", 0))
		out["wanted"] = bool(r.get("wanted", false))
		out["bounty"] = int(r.get("bounty", 0))
	return out


func _law_fine(player_slot: int, op: StringName, f: Dictionary, extra: int = 0) -> void:
	if law_fine.is_valid():
		law_fine.call(player_slot, op, f.duplicate(), extra)


func set_hp(player_slot: int, value: int) -> void:
	if _players.has(player_slot):
		_players[player_slot].hp = clampi(value, 0, int(_players[player_slot].max_hp))


static func _qty_words(q: float) -> String:
	return str(int(round(q))) if absf(q - round(q)) < 0.05 else "%.1f" % q


## "12 each", or "about 12 each" when the units of one trade did not all cost the same.
static func _each_words(total: int, qty: int) -> String:
	return "%d each" % (total / qty) if total % qty == 0 else "about %d each" % roundi(float(total) / float(qty))


## True when the slot can pay `total_cp` at the market: its purse, or under a barter exchange its goods.
func can_pay(player_slot: int, total_cp: int) -> bool:
	if exchange != null:
		return bool(exchange.call(&"can_pay", player_slot, total_cp))
	return coin_of(player_slot) >= total_cp


## The slot's purse in copper (-1 for an unknown slot). The valley's one purse (ValleyPurse mirrors it).
func coin_of(player_slot: int) -> int:
	if exchange != null and _players.has(player_slot):
		return 0                     # B5: where goods are bartered there is no coin to hold, find or be paid
	return int(_players[player_slot].coin) if _players.has(player_slot) else -1


## Credits (or with a negative delta, debits) the slot's purse by a change that happened in another ledger the
## purse mirrors (loot, a caravan fee, a crafted sale). Clamped to 0..MAX_COIN. Returns the new purse.
func credit_coin(player_slot: int, delta_cp: int) -> int:
	if not _players.has(player_slot):
		return -1
	if exchange != null:
		return 0
	var p: Dictionary = _players[player_slot]
	p.coin = clampi(int(p.coin) + delta_cp, 0, MAX_COIN)
	return int(p.coin)


## Count of one market good the slot carries (0 for unknown goods or slots).
func goods_of(player_slot: int, good: StringName) -> int:
	if not _players.has(player_slot):
		return 0
	return int((_players[player_slot].inventory as Dictionary).get(good, 0))


## Adds (or removes) market goods mirrored from the item ledger. Clamped at 0. Returns the new count.
func credit_goods(player_slot: int, good: StringName, delta: int) -> int:
	if not _players.has(player_slot) or not BASE_PRICES.has(good):
		return 0
	var inv: Dictionary = _players[player_slot].inventory
	inv[good] = clampi(int(inv.get(good, 0)) + delta, 0, MAX_QTY)
	return int(inv[good])


## Cloud W (no money loops): the board's multiplier once `k` units of one trade are done (0: as it stands), with what the
## player's own buying and selling did to that market: (op, good, market_id, mult_bp, k) -> bp. ValleyLand sets it; unset, no
## trade moves a price.
var unit_mult: Callable = Callable()
## A good sold in this town elsewhere than at the stalls (a shop of the town took it): it gluts there all the same.
## `market_id`: a country town's own stalls; "": those of the town the board stands for.
signal sold_aside(player_slot: int, good: StringName, qty: int, market_id: StringName)


func _mult(op: StringName, good: StringName, market_id: StringName, k: int) -> int:
	var bp := int(market_of(market_id).get("price_mult_bp", {}).get(good, BP))
	return int(unit_mult.call(op, good, market_id, bp, k)) if unit_mult.is_valid() else bp


func buy_price(good: StringName, market_id: StringName = &"", k := 0) -> int:
	var base: int = int(BASE_PRICES.get(good, 10))
	return _board_cp(base, _mult(&"buy", good, market_id, k), market_id)


func _board_cp(base: int, mult: int, market_id: StringName) -> int:
	if market_id == &"" and policy_buy_relief_bp > 0:   # B2: a council's tariff relief at the home market
		return maxi(1, (base * mult * (BP - clampi(policy_buy_relief_bp, 0, MAX_POLICY_RELIEF_BP))) / (BP * BP))
	return maxi(1, (base * mult) / BP)


func sell_price(good: StringName, market_id: StringName = &"", k := 0) -> int:
	return _stall_pays(good, _mult(&"sell", good, market_id, k + 1), sell_ratio_bp)


# One rule for both sides of a trade (lane N, docs/cloud/n/reach/copper_ahead.md; the units of a lot, cloud W). A trade moves
# the price of the next unit: a buyer pays the price before his unit is gone, a seller gets the one it leaves. A bid held
# only against the price BEFORE a purchase let one unit bought and sold again come out ahead (stacked trade perks, a
# council's relief, a thin market bought out of its glut), so each side also looks at the board as this very unit leaves it:
#   what a slot pays (_ask) is over what any stall pays without perks for the unit once he has it;
#   what a slot is paid by a perk or a deal (_bid) stays under what he would pay to have the unit back, and at nine tenths
#   of what he would pay for it now.

## The journey's rules (economy.trade_terms). An unknown word keeps the usual terms.
func apply_knobs(overrides: Dictionary) -> void:
	sell_ratio_bp = int(TRADE_TERMS.get(String(overrides.get("economy.trade_terms", "usual")), SELL_RATIO_BP))


## Generous terms and a buyer's perk together must not make a loop: over the usual terms a stall pays at most nine
## tenths of what the same slot would pay for the ware.
func _no_loop(unit: int, own_price: int) -> int:
	return unit if sell_ratio_bp <= SELL_RATIO_BP else maxi(1, mini(unit, (own_price * 9) / 10))


## Cloud X (SP S26): what a keeper adds for selling to a wanted man ({slot: basis points}), while his card is open. Not saved.
var risk_bp: Dictionary = {}


## What a stall whose board stands at `mult_bp` pays for a unit, before any perk; `ratio_bp` is the journey's terms.
static func _stall_pays(good: StringName, mult_bp: int, ratio_bp := SELL_RATIO_BP) -> int:
	return maxi(1, (int(BASE_PRICES.get(good, 10)) * mult_bp * ratio_bp) / (BP * BP))


## The board's price at `mult_bp` (less the council's relief) x the slot's buying perk.
func _perk_price(player_slot: int, good: StringName, mult_bp: int, relief_bp: int) -> int:
	return _my_buy(player_slot, good, maxi(1, (int(BASE_PRICES.get(good, 10)) * mult_bp * (BP - relief_bp)) / (BP * BP)))


## `unit` with the slot's buying perk: never under the board's floor (MIN_PRICE_MULT_BP of the base) nor over the board's price.
func _my_buy(player_slot: int, good: StringName, unit: int) -> int:
	if skill_book == null or not skill_book.has_slot(player_slot):
		return unit
	var least := maxi(1, (int(BASE_PRICES.get(good, 10)) * MIN_PRICE_MULT_BP) / BP)
	return mini(unit, maxi(least, roundi(float(unit) * skill_book.fx(player_slot, "trade.buy_mult"))))


func _ask(player_slot: int, good: StringName, now_bp: int, after_bp: int, relief_bp: int) -> int:
	var back := _stall_pays(good, after_bp, sell_ratio_bp)
	return maxi(_perk_price(player_slot, good, now_bp, relief_bp), back + 1 if back > 1 else 1)


func _bid(player_slot: int, good: StringName, now_bp: int, after_bp: int, relief_bp: int, deal_bp := BP) -> int:
	var unit := _no_loop(_stall_pays(good, after_bp, sell_ratio_bp), _perk_price(player_slot, good, after_bp, relief_bp))
	if deal_bp > BP and not planted_two_keepers:      # talked up: never over where the talks meet, nor under what his skill alone fetches
		var plain := _bid(player_slot, good, now_bp, after_bp, relief_bp)
		return maxi(plain, mini(_perk_price(player_slot, good, now_bp, relief_bp) * DEAL_MID_BP / BP, struck_cp(plain, deal_bp)))
	var m := skill_book.fx(player_slot, "trade.sell_mult") if skill_book != null and skill_book.has_slot(player_slot) else 1.0
	m *= float(deal_bp) / BP      # what he struck with this keeper (ValleyHaggle)
	if m == 1.0:
		return unit
	if m < 1.0:
		return maxi(1, roundi(float(unit) * m))
	var again := _perk_price(player_slot, good, after_bp, relief_bp)
	return maxi(unit, mini(maxi(roundi(float(unit) * m), unit + int(deal_bp > BP)), mini((_perk_price(player_slot, good, now_bp, relief_bp) * 9) / 10, again - 1)))


func _relief(market_id: StringName) -> int:
	return clampi(policy_buy_relief_bp, 0, MAX_POLICY_RELIEF_BP) if market_id == &"" else 0


## Cloud SK: what `player_slot` pays for the `k`-th unit (0 the first) of a trade, his trade perk and his deal in it.
## What a keeper adds for the risk of a wanted man (risk_bp) comes on top of all of it.
func buy_price_for(player_slot: int, good: StringName, market_id: StringName = &"", k := 0) -> int:
	return (_own_price(player_slot, good, market_id, k) * int(risk_bp.get(player_slot, BP)) + BP - 1) / BP


func _own_price(player_slot: int, good: StringName, market_id: StringName, k: int) -> int:
	var unit := _ask(player_slot, good, _mult(&"buy", good, market_id, k), _mult(&"buy", good, market_id, k + 1), _relief(market_id))
	var bp := deal_at_counter(player_slot, "buy", market_id)
	if bp == BP:
		return unit
	return _struck_buy(player_slot, good, market_id, k, unit, bp)


## What he pays for the first of `good` once he and this keeper have settled on `bp` of the price: what the talk may promise.
func settled_buy(player_slot: int, good: StringName, market_id: StringName, bp: int) -> int:
	var unit := _ask(player_slot, good, _mult(&"buy", good, market_id, 0), _mult(&"buy", good, market_id, 1), _relief(market_id))
	return (_struck_buy(player_slot, good, market_id, 0, unit, bp) * int(risk_bp.get(player_slot, BP)) + BP - 1) / BP


## The same for what the keeper pays him.
func settled_sell(player_slot: int, good: StringName, market_id: StringName, bp: int) -> int:
	return _bid(player_slot, good, _mult(&"sell", good, market_id, 0), _mult(&"sell", good, market_id, 1), _relief(market_id), bp)


## Talk makes no coin by itself (cloud W: one keeper talked down and the next talked up paid 82 coppers a round, as often as he liked;
## test_w_no_money_loop NL13). The two talks meet at DEAL_MID_BP of what he pays undealt: no keeper is talked up over it (_bid), and none
## down to it, nor to what his own skill alone would fetch for the unit once he has it.
const DEAL_MID_BP := 8700


func _struck_buy(player_slot: int, good: StringName, market_id: StringName, k: int, unit: int, bp: int) -> int:
	var after := _mult(&"buy", good, market_id, k + 1)
	var relief := _relief(market_id)
	var least := maxi(_bid(player_slot, good, after, after, relief), _perk_price(player_slot, good, after, relief) * DEAL_MID_BP / BP) + 1
	if planted_two_keepers:
		least = (_bid(player_slot, good, _mult(&"sell", good, market_id, k), _mult(&"sell", good, market_id, k + 1), relief) * 11 + 9) / 10
	return maxi(1, maxi(mini(unit, least), struck_cp(unit, bp)))


static var planted_two_keepers := false      # tests: the bound as it was, against a keeper nobody has talked with


## Cloud SK: what the stall pays `player_slot` for the `k`-th unit of a trade, his trade perk and his deal in it.
func sell_price_for(player_slot: int, good: StringName, market_id: StringName = &"", k := 0) -> int:
	return _bid(player_slot, good, _mult(&"sell", good, market_id, k), _mult(&"sell", good, market_id, k + 1), _relief(market_id),
		deal_at_counter(player_slot, "sell", market_id))


## Cloud W, the handful: the `k`-th unit of a good bought of somebody who does not trade in it but has it (the baker his grain, the smith
## his iron). It comes out of the town's one stock, so the market's board prices it, with `over_bp` of it on top (never less than
## HANDFUL_LEAST_BP) and no deal struck at any counter: what a stall of the same town pays at its best stays under it.
const HANDFUL_LEAST_BP := 12500


func handful_price_for(player_slot: int, good: StringName, market_id: StringName = &"", k := 0, over_bp := HANDFUL_LEAST_BP) -> int:
	var unit := _ask(player_slot, good, _mult(&"buy", good, market_id, k), _mult(&"buy", good, market_id, k + 1), _relief(market_id))
	unit = (unit * maxi(over_bp, HANDFUL_LEAST_BP) + BP - 1) / BP
	return (unit * int(risk_bp.get(player_slot, BP)) + BP - 1) / BP


func handful_total(player_slot: int, good: StringName, qty: int, market_id: StringName = &"", over_bp := HANDFUL_LEAST_BP) -> int:
	var total := 0
	for k in maxi(qty, 0):
		total += handful_price_for(player_slot, good, market_id, k, over_bp)
	return total


## A price after a deal at `bp` of it: a deal moves it by a copper at least (a tenth off 11 rounded back to 11, and he had
## talked for nothing).
static func struck_cp(unit: int, bp: int) -> int:
	var cp := roundi(float(unit) * bp / BP)
	return maxi(1, mini(cp, unit - 1) if bp < BP else (maxi(cp, unit + 1) if bp > BP else unit))


## Cloud W (ValleyHaggle): the counter each slot stands at, {slot: [keeper, day, market id]}; not saved (the stall's card sets it).
var counters: Dictionary = {}


func stand_at_counter(player_slot: int, keeper: int, day: int, market_id: StringName = &"") -> void:
	counters[player_slot] = [keeper, day, market_id]


## What slot and keeper struck today: {day, side ("buy" | "sell"), bp}; {} when nothing, or on another day.
func deal_with(player_slot: int, keeper: int, day: int) -> Dictionary:
	if not _players.has(player_slot):
		return {}
	var d: Dictionary = (_players[player_slot].get("deals", {}) as Dictionary).get(str(keeper), {})
	return d if int(d.get("day", -1)) == day else {}


func strike_deal(player_slot: int, keeper: int, day: int, side: String, bp: int) -> void:
	if not _players.has(player_slot):
		return
	var all: Dictionary = _players[player_slot].get("deals", {})
	for k: Variant in all.keys():      # a deal is for its day
		if int((all[k] as Dictionary).get("day", -1)) != day:
			all.erase(k)
	all[str(keeper)] = {"day": day, "side": side, "bp": bp}
	_players[player_slot]["deals"] = all


func deal_at_counter(player_slot: int, side: String, market_id: StringName = &"") -> int:
	var c: Array = counters.get(player_slot, [])
	if c.is_empty() or StringName(c[2]) != market_id:
		return BP
	var d := deal_with(player_slot, int(c[0]), int(c[1]))
	return int(d.get("bp", BP)) if String(d.get("side", "")) == side else BP


## What `qty` units of `good` come to in one trade by `player_slot` (op &"buy" or &"sell"): each unit at the price the ones
## before it left.
func trade_total(player_slot: int, op: StringName, good: StringName, qty: int, market_id: StringName = &"") -> int:
	var total := 0
	for k in maxi(qty, 0):
		total += buy_price_for(player_slot, good, market_id, k) if op == &"buy" else sell_price_for(player_slot, good, market_id, k)
	return total


## The most of `qty` units that `coin` copper covers in one trade (the buyer's purse, or the merchant's).
func units_for(player_slot: int, op: StringName, good: StringName, qty: int, coin: int, market_id: StringName = &"") -> int:
	var left := coin
	for k in maxi(qty, 0):
		left -= buy_price_for(player_slot, good, market_id, k) if op == &"buy" else sell_price_for(player_slot, good, market_id, k)
		if left < 0:
			return k
	return maxi(qty, 0)


## A lot's price in words: the same for each, or the first unit's.
static func lot_words(unit: int, sum: int, qty: int, buying: bool = false) -> String:
	if sum == unit * qty:
		return "%d each" % unit
	return ("%d for the first, more for each after" if buying else "%d for the first, less for each after") % unit


## What a stall whose board stands at `mult_bp` for `good` would pay `player_slot`: sell_price_for's rule for a market that
## is not open yet (the waystone's word from another town).
func sell_price_at(player_slot: int, good: StringName, mult_bp: int) -> int:
	return _bid(player_slot, good, mult_bp, mult_bp, 0)


## What a stall whose board stands at `mult_bp` for `good` would ask of `player_slot` for the first (sell_price_at's other side).
func buy_price_at(player_slot: int, good: StringName, mult_bp: int) -> int:
	return _ask(player_slot, good, mult_bp, mult_bp, 0)


## cloud F: the market a trade goes to: Belorgard's own (`market`) for "", else an opened settlement market ({} if none).
func market_of(market_id: StringName = &"") -> Dictionary:
	if market_id == &"":
		return market
	return markets.get(market_id, {})


## Why nobody trades at a market now, "" while it is open: the home market's own reason, or the siege of the town the market belongs to.
func closed_reason(market_id: StringName = &"") -> String:
	if market_id == &"":
		return market_closed_reason
	return String((siege_press.get(int(market_of(market_id).get("settlement", 0)), {}) as Dictionary).get("shut", ""))


## cloud F: opens (or re-prices) an outlying settlement's market. Stock and purse are set only the first time, so what
## players bought and sold stays; the price multipliers follow the place's prices every time.
func open_market(market_id: StringName, p_name: String, mult_bp: Dictionary, stock: Dictionary, merchant_coin: int) -> Dictionary:
	if market_id == &"":
		return market
	var m: Dictionary = markets.get(market_id, {})
	if m.is_empty():
		m = {name = p_name, merchant_coin = clampi(merchant_coin, 0, MAX_COIN), stock = {}, price_mult_bp = {}}
		for g: Variant in stock:
			if BASE_PRICES.has(StringName(str(g))):
				m.stock[StringName(str(g))] = clampi(int(stock[g]), 0, MAX_QTY)
		markets[market_id] = m
	m.name = p_name
	for g2: Variant in mult_bp:
		if BASE_PRICES.has(StringName(str(g2))):
			m.price_mult_bp[StringName(str(g2))] = clampi(int(mult_bp[g2]), MIN_PRICE_MULT_BP, MAX_PRICE_MULT_BP)
	return m


## Lane N: the days that passed since an outlying market was last looked at. Its purse goes back toward `coin_mean` by
## `coin_bp` of it a day and each stock toward `stock_mean` by `stock_bp` of it (at least one), from above or from below,
## as Belorgard's purse does (ValleyLand.purse_after_day). A market first looked at (or from an old save) only takes the
## day. Before, a purse once emptied and a stock once bought out stayed so for good.
func refill_market(market_id: StringName, day: int, coin_mean: int, stock_mean: Dictionary, coin_bp: int, stock_bp: int) -> void:
	if market_id == &"" or not markets.has(market_id):
		return
	var m: Dictionary = markets[market_id]
	var last := int(m.get("day", day))
	m["day"] = day
	var days := mini(day - last, 400)
	if days <= 0:
		return
	var c_step := maxi(1, (coin_mean * coin_bp) / BP) * days
	m.merchant_coin = clampi(int(m.merchant_coin) + clampi(coin_mean - int(m.merchant_coin), -c_step, c_step), 0, MAX_COIN)
	for gv: Variant in stock_mean:
		var g := StringName(str(gv))
		if not BASE_PRICES.has(g):
			continue
		var mean := int(stock_mean[gv])
		var have := int(m.stock.get(g, 0))
		var s_step := maxi(1, (mean * stock_bp) / BP) * days
		m.stock[g] = clampi(have + clampi(mean - have, -s_step, s_step), 0, MAX_QTY)


## The outlying markets and inns of a save (`to_dict`'s "markets" and "inns"); what was open before goes. One reader for
## `from_dict` and the valley's journey: that one wrote them and never read them, so each Continue filled every purse.
func load_places(d: Dictionary) -> void:
	markets.clear()
	inns.clear()
	if d.get("markets") is Dictionary:
		for mk: Variant in d["markets"]:
			if not (d["markets"][mk] is Dictionary):
				continue
			var md: Dictionary = d["markets"][mk]
			var m := open_market(StringName(str(mk)), String(md.get("name", "")), md.get("price_mult_bp", {}), md.get("stock", {}), int(md.get("merchant_coin", 0)))
			if md.has("day"):
				m["day"] = int(md["day"])
			if md.has("visit_day"):
				m["visit_day"] = int(md["visit_day"])
			if String(md.get("settlement", "")).is_valid_int():
				m["settlement"] = int(String(md["settlement"]))
	if d.get("inns") is Dictionary:
		for ik: Variant in d["inns"]:
			if d["inns"][ik] is Dictionary:
				var idd: Dictionary = d["inns"][ik]
				open_inn(StringName(str(ik)), String(idd.get("name", "")), int(idd.get("rate", INN_ROOM_RATE)))


## cloud F: registers an outlying settlement's inn and its rate per night.
func open_inn(inn_id: StringName, p_name: String, rate_cp: int) -> void:
	if inn_id != &"":
		inns[inn_id] = {name = p_name, rate = clampi(rate_cp, 1, MAX_COIN)}


## Cloud X rank: (player_slot, inn_id, rate) -> the rate that slot pays (ValleyRegard.room_terms; set by ValleyCouncil).
var room_terms: Callable = Callable()


## A night's price at `inn_id`; with a slot, what that slot pays.
func room_rate(inn_id: StringName, player_slot := -1) -> int:
	var rate := int((inns[inn_id] as Dictionary).get("rate", INN_ROOM_RATE)) if inns.has(inn_id) else maxi(1, INN_ROOM_RATE * inn_rate_bp / BP)      # guest right (cloud U)
	return maxi(0, int(room_terms.call(player_slot, inn_id, rate))) if player_slot >= 0 and room_terms.is_valid() else rate


func _place_name(id: StringName) -> String:
	if inns.has(id):
		return String(inns[id].name)
	if markets.has(id):
		return String(markets[id].name)
	return display_name(id)


# ---------- deterministic command queue (routed through CommandBus + PlayerSlots) ----------

## Queues one command for `player_slot` via CommandBus. Validates op, arg types, active slot, and client_seq.
## Canonical CommandOps shapes accepted:
##   &"buy"  : {source = &"market", good = &"<good>", qty = <int>}  (or {item = &"<good>", qty = <int>})
##   &"sell" : {source = &"market", good = &"<good>", qty = <int>}  (or {item = &"<good>", qty = <int>})
##   &"pay"  : {kind = &"fine", fine_id = <int>}                    (or {to = &"<jur>", amount = <int>, kind = &"fine", fine_id = <int>})
##   &"rest" : {kind = &"sleep", hours = <int>, inn_id = &"<inn>"}
func submit(player_slot: int, op: StringName, args: Dictionary = {}) -> String:
	if not _players.has(player_slot):
		var err := "unknown player_slot %d" % player_slot
		command_rejected.emit(player_slot, op, err)
		return err
	if not slots.is_active(player_slot):
		var err := "slot %d not active" % player_slot
		command_rejected.emit(player_slot, op, err)
		return err
	var norm := _normalize_args(player_slot, op, args)
	var pre_err := _validate_arg_types(op, norm)
	if pre_err != "":
		command_rejected.emit(player_slot, op, pre_err)
		return pre_err
	var next_seq: int = int(slots.row(player_slot).get("last_client_seq", 0)) + 1
	var cmd := GameCommand.make(int(_players[player_slot].person_id), op, norm, player_slot, next_seq)
	bus.arrival = tick
	var why := bus.submit(cmd)
	if why != "":
		command_rejected.emit(player_slot, op, why)
		return why
	return ""


## Convenience wrapper routing a wet_cold needs step through the deterministic command log for exact replay.
func tick_needs(player_slot: int, dt: float, env: Dictionary = {}) -> String:
	return submit(player_slot, &"tick_needs", {dt = dt, env = env.duplicate(true)})


## Normalizes folded canonical CommandOps arg payloads so built-in CommandOps.check_args()
## required fields ("item" for buy/sell; "to"/"amount" for pay) are satisfied cleanly without
## masking caller-supplied invalid values for negative controls.
func _normalize_args(player_slot: int, op: StringName, args: Dictionary) -> Dictionary:
	var norm := args.duplicate(true)
	match op:
		&"buy", &"sell":
			if norm.has("good") and not norm.has("item"):
				norm["item"] = norm["good"]
			elif norm.has("item") and not norm.has("good"):
				norm["good"] = norm["item"]
			if not norm.has("source"):
				norm["source"] = &"market"
			if not norm.has("qty"):
				norm["qty"] = 1
		&"pay":
			var is_fine: bool = StringName(str(norm.get("kind", ""))) == &"fine" or norm.has("fine_id")
			if is_fine:
				norm["kind"] = &"fine"
				var found: Dictionary = {}
				if norm.has("fine_id") and typeof(norm["fine_id"]) == TYPE_INT and _players.has(player_slot):
					found = _find_fine(_players[player_slot], int(norm["fine_id"]))
				if not norm.has("to"):
					norm["to"] = found.get("jurisdiction", &"bailiff") if not found.is_empty() else &"bailiff"
				if not norm.has("amount"):
					norm["amount"] = int(found.get("amount", 0)) if not found.is_empty() else 0
		&"rest":
			if not norm.has("kind"):
				norm["kind"] = &"sleep"
	return norm


## Validates optional & required argument types strictly so flush() never encounters a runtime type error.
static func _validate_arg_types(op: StringName, args: Dictionary) -> String:
	match op:
		&"buy", &"sell":
			if args.has("qty") and typeof(args["qty"]) != TYPE_INT:
				return "%s: arg qty must be int" % op
			if args.has("market") and not (typeof(args["market"]) in [TYPE_STRING, TYPE_STRING_NAME]):
				return "%s: arg market must be String or StringName" % op
			if args.has("over_bp") and (op != &"buy" or typeof(args["over_bp"]) != TYPE_INT):
				return "%s: arg over_bp must be int, and only for buy" % op
		&"pay":
			var is_fine: bool = StringName(str(args.get("kind", ""))) == &"fine" or args.has("fine_id")
			if is_fine:
				if not args.has("fine_id") or typeof(args["fine_id"]) != TYPE_INT:
					return "pay(fine): arg fine_id must be int"
			if args.has("amount") and typeof(args["amount"]) != TYPE_INT:
				return "pay: arg amount must be int"
		&"rest":
			if args.has("hours") and typeof(args["hours"]) != TYPE_INT:
				return "rest: arg hours must be int"
		&"rent_room":
			if args.has("nights") and typeof(args["nights"]) != TYPE_INT:
				return "rent_room: arg nights must be int"
		&"agree_compression":
			if args.has("agree") and typeof(args["agree"]) != TYPE_BOOL:
				return "agree_compression: arg agree must be bool"
		&"add_map_pin":
			if args.has("confidence") and typeof(args["confidence"]) != TYPE_INT:
				return "add_map_pin: arg confidence must be int"
		&"toggle_needs_mode":
			if not args.has("mode") or not (typeof(args["mode"]) in [TYPE_STRING, TYPE_STRING_NAME]):
				return "toggle_needs_mode: arg mode must be String or StringName"
		&"tick_needs":
			if args.has("dt") and not (typeof(args["dt"]) in [TYPE_FLOAT, TYPE_INT]):
				return "tick_needs: arg dt must be float or int"
			if args.has("env") and typeof(args["env"]) != TYPE_DICTIONARY:
				return "tick_needs: arg env must be Dictionary"
	return ""


## Sorts queued commands via CommandBus (arrival, slot, client_seq) and applies them serially.
func flush() -> int:
	return bus.flush()


var _as_one := false
var _told_after: Array[Dictionary] = []


## Several trades as one (cloud W, CounterDeal): what `trades` submits passes against the market as it stood when it was called; who
## listens (the glut, the Chronicle, the skills) hears of each of them afterwards, in their order. One by one, the market was laid out
## anew after every sale, and the next good of the same deal met another stock and another price than he had been told.
func as_one(trades: Callable) -> void:
	_as_one = true
	trades.call()
	flush()
	_as_one = false
	var told := _told_after
	_told_after = []
	for rec: Dictionary in told:
		command_applied.emit(rec)


## Direct SIM-command entrypoint for external routers (e.g., GameSession) sharing a CommandBus.
func handle_sim_command(cmd: GameCommand) -> Dictionary:
	tick += 1
	var res := _apply(cmd)
	var rec := {
		arrival = cmd.arrival,
		player_slot = cmd.slot,
		person_id = cmd.actor_id,
		seq = cmd.client_seq,
		op = cmd.op,
		args = cmd.args.duplicate(true),
		ok = bool(res.ok),
		reason = String(res.get("reason", "")),
	}
	command_log.append(rec)
	if command_log.size() > COMMAND_LOG_KEEP:       # cloud Z: in memory for replay tests; the newest only in a long game
		command_log = command_log.slice(command_log.size() - (COMMAND_LOG_KEEP >> 1))
	if bool(res.ok):
		if _as_one:
			_told_after.append(rec)
		else:
			command_applied.emit(rec)
	else:
		command_rejected.emit(cmd.slot, cmd.op, rec.reason)
	return res


func _on_bus_sim_command(cmd: GameCommand) -> void:
	handle_sim_command(cmd)


func _apply(cmd: GameCommand) -> Dictionary:
	var s: int = cmd.slot
	if not _players.has(s):
		return {ok = false, reason = "unknown player_slot %d" % s}
	var p: Dictionary = _players[s]
	var a: Dictionary = cmd.args
	match cmd.op:
		&"rent_room":
			var inn_id := StringName(str(a.get("inn_id", "sunken_flagon")))
			if inn_id == &"":
				return {ok = false, reason = "inn_id cannot be empty"}
			var nights := int(a.get("nights", 1))
			if nights <= 0 or nights > MAX_NIGHTS:
				return {ok = false, reason = "invalid nights %d (must be 1..%d)" % [nights, MAX_NIGHTS]}
			var cost := room_rate(inn_id, s) * nights
			if cost < 0 or int(p.coin) < cost:
				return {ok = false, reason = "insufficient coin for room (%d < %d)" % [int(p.coin), cost]}
			p.coin = int(p.coin) - cost
			var leases: Dictionary = p.leases
			var cur_nights: int = int(leases.get(inn_id, 0))
			if cur_nights + nights > MAX_NIGHTS:
				p.coin = int(p.coin) + cost
				return {ok = false, reason = "lease cap exceeded for %s" % inn_id}
			leases[inn_id] = cur_nights + nights
			p.rented_room = {active = true, inn_id = inn_id, nights_left = int(leases[inn_id])}
			_add_journal_entry(p, &"lodging", "Rented room at %s" % _place_name(inn_id), WilkinLine.words("room_free") if cost == 0 else "Paid %s for %s." % [VoiceWords.money(cost), VoiceWords.count(nights, "night")])
			if cost > 0:
				audio.play_sfx(s, &"coin_clink")
			if not bool(a.get("quiet", false)):      # (he lies down the same moment: the words would come in the morning)
				audio.voice_bark(s, &"innkeeper", &"hearthfolk", "Key's on the peg—warm hearth upstairs.")
			return {ok = true}

		&"rest":
			var rest_kind := StringName(str(a.get("kind", "sleep")))
			if rest_kind != &"sleep" and rest_kind != &"":
				return {ok = false, reason = "unsupported rest kind %s" % rest_kind}
			var hours := int(a.get("hours", 8))
			if hours <= 0 or hours > 24:
				return {ok = false, reason = "invalid sleep hours %d (must be 1..24)" % hours}
			var target_inn := StringName(str(a.get("inn_id", p.rented_room.inn_id)))
			var leases: Dictionary = p.leases
			var avail_nights: int = int(leases.get(target_inn, 0))
			if target_inn == &"" or avail_nights <= 0:
				_emit_deed(&"Trespass", s, {reason = "slept_without_lease"})
				return {ok = false, reason = "no active room lease for slot %d" % s}
			# MULTIPLAYER_READY.md Rule 8: single-player auto-agrees; 2+ active players require unanimous agreement.
			if slots.count() <= 1:
				_complete_sleep(s, target_inn, hours)
				world_hour += hours
				return {ok = true}
			if not bool(pending_compression.active):
				pending_compression = {
					active = true,
					id = _next_comp_id,
					kind = &"rest",
					hours = hours,
					sleepers = {},
					votes = {},
				}
				_next_comp_id += 1
			(pending_compression.sleepers as Dictionary)[s] = target_inn
			(pending_compression.votes as Dictionary)[s] = true
			if _all_active_slots_agreed():
				_resolve_pending_compression()
			return {ok = true}

		&"agree_compression":
			if not bool(pending_compression.active):
				return {ok = false, reason = "no pending time compression request"}
			var agree := bool(a.get("agree", true))
			if not agree:
				pending_compression = {active = false, id = 0, kind = &"", hours = 0, sleepers = {}, votes = {}}
				return {ok = true}
			(pending_compression.votes as Dictionary)[s] = true
			if _all_active_slots_agreed():
				_resolve_pending_compression()
			return {ok = true}

		&"day_labour":
			var wp := StringName(str(a.get("workplace", "")))
			if not WORKPLACES.has(wp):
				return {ok = false, reason = "unknown workplace %s" % wp}
			var spec: Dictionary = WORKPLACES[wp]
			var wage: int = int(spec.wage)
			var hrs: int = int(spec.hours)
			p.coin = mini(MAX_COIN, int(p.coin) + wage)
			p.shifts_worked = int(p.shifts_worked) + 1
			# Rule 8: only single-player unilaterally advances the shared world clock.
			if slots.count() <= 1:
				world_hour += hrs
			var out_good: StringName = spec.output
			market.stock[out_good] = int(market.stock.get(out_good, 0)) + int(spec.out_qty)
			_add_journal_entry(p, &"labour", "Day labour at %s" % display_name(wp), "Worked %dh shift, earned %d copper." % [hrs, wage])
			audio.play_sfx(s, spec.sfx)
			audio.voice_bark(s, wp, &"artisan", String(spec.bark))
			_emit_deed(&"DayLabour", s, {workplace = String(wp), wage = wage})
			return {ok = true}

		&"issue_fine":
			var amt := int(a.get("amount", 0))
			if amt <= 0 or amt > MAX_FINE:
				return {ok = false, reason = "invalid fine amount %d (must be 1..%d)" % [amt, MAX_FINE]}
			var fid := _next_fine_id
			_next_fine_id += 1
			var jur := StringName(str(a.get("jurisdiction", "harrow_ford")))
			var reason := String(a.get("reason", "disturbance"))
			var f := {id = fid, jurisdiction = jur, amount = amt, reason = reason, paid = false, resisted = false}
			(p.fines as Array).append(f)
			p.bounty = mini(MAX_BOUNTY, int(p.bounty) + amt)
			_law_fine(s, &"issued", f)
			_add_journal_entry(p, &"law", "Fine issued (%s)" % display_name(jur), "Owe %d copper for %s (fine #%d)." % [amt, reason, fid])
			audio.play_sfx(s, &"fine_horn")
			audio.voice_bark(s, &"guard", &"guard", "Halt! Answer the bailiff's fine.")
			return {ok = true}

		&"pay":
			var pay_kind := StringName(str(a.get("kind", "")))
			if pay_kind == &"fine" or a.has("fine_id"):
				if a.has("amount") and int(a["amount"]) < 0:
					return {ok = false, reason = "invalid negative pay amount %d" % int(a["amount"])}
				var fid := int(a.get("fine_id", -1))
				var found: Dictionary = _find_fine(p, fid)
				if found.is_empty():
					return {ok = false, reason = "fine %d not found for slot %d" % [fid, s]}
				if bool(found.paid):
					return {ok = false, reason = "fine %d already paid" % fid}
				var amt: int = int(found.amount)
				if amt <= 0 or amt > MAX_FINE:
					return {ok = false, reason = "corrupt fine amount %d" % amt}
				if int(p.coin) < amt:
					return {ok = false, reason = "insufficient coin for fine (%d < %d)" % [int(p.coin), amt]}
				p.coin = int(p.coin) - amt
				found.paid = true
				p.bounty = maxi(0, int(p.bounty) - amt)
				if int(p.bounty) == 0:
					p.wanted = false
				_law_fine(s, &"paid", found)
				_add_journal_entry(p, &"law", "Paid fine #%d" % fid, "Settled %d copper with %s." % [amt, display_name(found.jurisdiction)])
				audio.play_sfx(s, &"coin_clink")
				audio.voice_bark(s, &"guard", &"guard", "Debt squared. Keep the peace.")
				_emit_deed(&"FinePaid", s, {fine_id = fid, amount = amt})
				return {ok = true}
			var to_id := StringName(str(a.get("to", "")))
			var pay_amt := int(a.get("amount", 0))
			if to_id == &"":
				return {ok = false, reason = "pay: recipient cannot be empty"}
			if pay_amt <= 0 or pay_amt > MAX_COIN:
				return {ok = false, reason = "pay: invalid amount %d" % pay_amt}
			if int(p.coin) < pay_amt:
				return {ok = false, reason = "insufficient coin (%d < %d)" % [int(p.coin), pay_amt]}
			p.coin = int(p.coin) - pay_amt
			_add_journal_entry(p, &"trade", "Paid %s" % display_name(to_id), "Paid %d copper." % pay_amt)
			audio.play_sfx(s, &"coin_clink")
			return {ok = true}

		&"resist_fine":
			var fid := int(a.get("fine_id", -1))
			var found: Dictionary = _find_fine(p, fid)
			if found.is_empty() or bool(found.paid):
				return {ok = false, reason = "active fine %d not found for slot %d" % [fid, s]}
			var cur_amt: int = int(found.amount)
			var raw_surcharge: int = maxi(5, cur_amt / 2)
			var surcharge: int = mini(MAX_FINE - cur_amt, raw_surcharge)
			found.resisted = true
			found.amount = cur_amt + surcharge
			p.bounty = mini(MAX_BOUNTY, int(p.bounty) + surcharge)
			p.wanted = true
			_law_fine(s, &"resisted", found, surcharge)
			_add_journal_entry(p, &"law", "Resisted arrest (fine #%d)" % fid, "Bounty increased by %d to %d copper; wanted!" % [surcharge, int(p.bounty)])
			audio.voice_bark(s, &"guard", &"guard", "Resisting the watch! Seize them!")
			_emit_deed(&"ResistArrest", s, {fine_id = fid, bounty = int(p.bounty)})
			return {ok = true}

		&"set_price_mult":
			var good := StringName(str(a.get("good", "")))
			if not BASE_PRICES.has(good):
				return {ok = false, reason = "unknown good %s" % good}
			var raw_mbp := int(a.get("mult_bp", 0))
			if raw_mbp <= 0:
				return {ok = false, reason = "invalid mult_bp %d (must be > 0)" % raw_mbp}
			var mbp := clampi(raw_mbp, MIN_PRICE_MULT_BP, MAX_PRICE_MULT_BP)
			board_bp[good] = mbp
			market.price_mult_bp[good] = mbp
			_settled_bp[good] = mbp
			settle_prices()
			var reason := String(a.get("reason", "market shift"))
			_add_journal_entry(p, &"prices", "Price board: %s" % display_name(good), "%s now trades at %d/%d copper (%s)." % [display_name(good), buy_price(good), sell_price(good), reason])
			return {ok = true}

		&"buy":
			var shut_for := closed_reason(StringName(str(a.get("market", ""))))
			if shut_for != "":
				return {ok = false, reason = shut_for}
			var good := StringName(str(a.get("good", a.get("item", ""))))
			var qty := int(a.get("qty", 1))
			if qty <= 0 or qty > MAX_QTY:
				return {ok = false, reason = "invalid qty %d (must be 1..%d)" % [qty, MAX_QTY]}
			if not BASE_PRICES.has(good):
				return {ok = false, reason = "unknown good %s" % good}
			var mid := StringName(str(a.get("market", "")))
			var mk := market_of(mid)
			if mk.is_empty():
				return {ok = false, reason = "unknown market %s" % mid}
			var avail: int = int(mk.stock.get(good, 0))
			if avail < qty:
				return {ok = false, reason = "market short on %s (%d < %d)" % [good, avail, qty]}
			var total := trade_total(s, &"buy", good, qty, mid) if not a.has("over_bp") else handful_total(s, good, qty, mid, int(a["over_bp"]))   # cloud SK: the slot's trade perk
			last_trade_cp = total
			last_exchange = {}
			if exchange != null:
				# Barter: goods worth `total` leave the slot's pack; neither purse moves.
				var paid: Dictionary = exchange.call(&"settle_buy", s, total)
				if not bool(paid.get("ok", false)):
					return {ok = false, reason = String(paid.get("reason", "nothing to trade"))}
				last_exchange = paid
			else:
				if total <= 0 or int(p.coin) < total:
					return {ok = false, reason = "insufficient coin (%d < %d)" % [int(p.coin), total]}
				p.coin = int(p.coin) - total
				mk.merchant_coin = mini(MAX_COIN, int(mk.merchant_coin) + total)
			mk.stock[good] = avail - qty
			p.inventory[good] = int(p.inventory.get(good, 0)) + qty
			var at_b := display_name(market.settlement_id) if mid == &"" else _place_name(mid)
			_add_trade_entry(p, "Bought", good, qty, total, at_b, ("Gave %s %s at %s." % [_qty_words(float(last_exchange.qty)), String(last_exchange.name), at_b]) if not last_exchange.is_empty() else "Paid %d copper (%s) at %s." % [total, _each_words(total, qty), at_b])
			audio.play_sfx(s, &"coin_clink")
			audio.voice_bark(s, &"merchant", &"merchant", "Fine goods, fair weight.")
			return {ok = true}

		&"sell":
			var shut_for := closed_reason(StringName(str(a.get("market", ""))))
			if shut_for != "":
				return {ok = false, reason = shut_for}
			var good := StringName(str(a.get("good", a.get("item", ""))))
			var qty := int(a.get("qty", 1))
			if qty <= 0 or qty > MAX_QTY:
				return {ok = false, reason = "invalid qty %d (must be 1..%d)" % [qty, MAX_QTY]}
			if not BASE_PRICES.has(good):
				return {ok = false, reason = "unknown good %s" % good}
			var have: int = int(p.inventory.get(good, 0))
			if have < qty:
				return {ok = false, reason = "slot %d short on %s (%d < %d)" % [s, good, have, qty]}
			var smid := StringName(str(a.get("market", "")))
			var smk := market_of(smid)
			if smk.is_empty():
				return {ok = false, reason = "unknown market %s" % smid}
			var unit := sell_price_for(s, good, smid)   # cloud SK: the slot's trade perk
			var payout := trade_total(s, &"sell", good, qty, smid)
			last_trade_cp = payout
			last_exchange = {}
			if exchange != null:
				# Barter: the merchant pays in goods worth `payout`; neither purse moves.
				var got: Dictionary = exchange.call(&"settle_sell", s, payout)
				if not bool(got.get("ok", false)):
					return {ok = false, reason = String(got.get("reason", "nothing offered"))}
				last_exchange = got
			else:
				if payout <= 0 or int(smk.merchant_coin) < payout:
					return {ok = false, reason = "merchant purse too low (%d < %d)" % [int(smk.merchant_coin), payout]}
				p.coin = mini(MAX_COIN, int(p.coin) + payout)
				smk.merchant_coin = int(smk.merchant_coin) - payout
			p.inventory[good] = have - qty
			smk.stock[good] = int(smk.stock.get(good, 0)) + qty
			var at_s := display_name(market.settlement_id) if smid == &"" else _place_name(smid)
			_add_trade_entry(p, "Sold", good, qty, payout, at_s, ("Received %s %s at %s." % [_qty_words(float(last_exchange.qty)), String(last_exchange.name), at_s]) if not last_exchange.is_empty() else "Received %d copper (%s) at %s." % [payout, lot_words(unit, payout, qty), at_s])
			audio.play_sfx(s, &"coin_clink")
			audio.voice_bark(s, &"merchant", &"merchant", "Always buying—here's your coin.")
			return {ok = true}

		&"discover_tile":
			var tile_v: Variant = a.get("tile", null)
			if typeof(tile_v) != TYPE_VECTOR2I:
				return {ok = false, reason = "discover_tile: tile must be Vector2i"}
			var tile: Vector2i = tile_v
			var kind := StringName(str(a.get("kind", "temperate_meadow")))
			(p.map_discovered as Dictionary)[tile] = kind
			return {ok = true}

		&"add_map_pin":
			var pos_v: Variant = a.get("pos", null)
			if typeof(pos_v) != TYPE_VECTOR2I:
				return {ok = false, reason = "add_map_pin: pos must be Vector2i"}
			var pos: Vector2i = pos_v
			var label := String(a.get("label", ""))
			var conf := clampi(int(a.get("confidence", 100)), 0, 100)
			(p.map_pins as Array).append({pos = pos, label = label, confidence = conf})
			return {ok = true}

		&"add_journal":
			var kind := StringName(str(a.get("kind", "note")))
			var title := String(a.get("title", ""))
			var body := String(a.get("body", ""))
			_add_journal_entry(p, kind, title, body)
			return {ok = true}

		&"toggle_needs_mode":
			var raw_m := StringName(str(a.get("mode", "")).strip_edges().to_lower())
			if raw_m != NEEDS_MODE_OFF and raw_m != NEEDS_MODE_WET_COLD:
				return {ok = false, reason = "invalid needs mode %s (want off or wet_cold)" % raw_m}
			needs.call(&"set_mode", raw_m)
			return {ok = true}

		&"tick_needs":
			var dt := float(a.get("dt", 0.0))
			if dt <= 0.0 or dt > 60.0:
				return {ok = false, reason = "invalid tick_needs dt %.3f" % dt}
			var env: Dictionary = a.get("env", {})
			needs.call(&"tick_slot", s, dt, env)
			return {ok = true}

		_:
			return {ok = false, reason = "unhandled surface op %s" % cmd.op}


func _all_active_slots_agreed() -> bool:
	var votes: Dictionary = pending_compression.get("votes", {})
	var active := slots.players()
	if active.is_empty():
		return false
	for row: Dictionary in active:
		if not bool(votes.get(int(row["slot"]), false)):
			return false
	return true


func _resolve_pending_compression() -> void:
	var hours: int = int(pending_compression.hours)
	var sleepers: Dictionary = pending_compression.sleepers
	world_hour += hours
	var skeys := sleepers.keys()
	skeys.sort()
	for sl: int in skeys:
		_complete_sleep(sl, StringName(sleepers[sl]), hours)
	pending_compression = {active = false, id = 0, kind = &"", hours = 0, sleepers = {}, votes = {}}


func _complete_sleep(s: int, inn_id: StringName, hours: int) -> void:
	var p: Dictionary = _players[s]
	var leases: Dictionary = p.leases
	var left: int = maxi(0, int(leases.get(inn_id, 0)) - 1)
	if left <= 0:
		leases.erase(inn_id)
	else:
		leases[inn_id] = left
	if p.rented_room.inn_id == inn_id:
		p.rented_room.nights_left = left
		p.rented_room.active = left > 0
	p.hp = int(p.max_hp)
	p.rest_count = int(p.rest_count) + 1
	needs.call(&"warm_and_dry", s)
	_add_journal_entry(p, &"rest", "Rested at %s" % _place_name(inn_id), "You slept %d hours and woke rested, warm and dry." % hours)
	audio.play_sfx(s, &"sleep_chime")


func _find_fine(p: Dictionary, fid: int) -> Dictionary:
	for f: Dictionary in p.fines:
		if int(f.id) == fid:
			return f
	return {}


func _add_journal_entry(p: Dictionary, kind: StringName, title: String, body: String) -> void:
	(p.journal as Array).append({
		tick = tick,
		hour = world_hour,
		kind = kind,
		title = title,
		body = body,
	})
	if (p.journal as Array).size() > JOURNAL_KEEP:
		p.journal = (p.journal as Array).slice((p.journal as Array).size() - JOURNAL_KEEP)


## A trade's line. Bought or sold on without anything between, at one place within the hour, it is one line that grows
## (QA: sixty measures of grain were sixty lines). What it adds up is not saved: after a load the next trade begins a new line.
func _add_trade_entry(p: Dictionary, verb: String, good: StringName, qty: int, coin: int, at: String, body: String) -> void:
	var j: Array = p.journal
	var key := "%s|%s|%s|%d" % [verb, good, at, world_hour]
	var last: Dictionary = j.back() if not j.is_empty() else {}
	if exchange == null and String(last.get("trade", "")) == key:
		last["qty"] = int(last["qty"]) + qty
		last["coin"] = int(last["coin"]) + coin
		last["title"] = "%s %dx %s" % [verb, int(last["qty"]), display_name(good)]
		last["body"] = "%s %d copper in all at %s." % ["Paid" if verb == "Bought" else "Received", int(last["coin"]), at]
		return
	_add_journal_entry(p, &"trade", "%s %dx %s" % [verb, qty, display_name(good)], body)
	last = (p.journal as Array).back()
	last["trade"] = key
	last["qty"] = qty
	last["coin"] = coin


func _emit_deed(kind: StringName, player_slot: int, payload: Dictionary) -> void:
	var d := {
		tick = tick,
		hour = world_hour,
		kind = kind,
		player_slot = player_slot,
		person_id = int(_players[player_slot].person_id),
		payload = payload.duplicate(true),
	}
	deeds_log.append(d)
	if deeds_log.size() > DEEDS_LOG_KEEP:
		deeds_log = deeds_log.slice(deeds_log.size() - DEEDS_LOG_KEEP)
	deed_emitted.emit(d)


# ---------- $i64-safe, slot-keyed persistence (docs/SAVES.md §2.3, MULTIPLAYER_READY.md) ----------

func slot_to_dict(player_slot: int) -> Dictionary:
	var p: Dictionary = _players[player_slot]
	var inv_out := {}
	var inv_keys := (p.inventory as Dictionary).keys()
	inv_keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for g: StringName in inv_keys:
		inv_out[String(g)] = int(p.inventory[g])

	var leases_out := {}
	var lease_keys := (p.leases as Dictionary).keys()
	lease_keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for lk: StringName in lease_keys:
		leases_out[String(lk)] = int(p.leases[lk])

	var fines_out: Array = []
	for f: Dictionary in p.fines:
		fines_out.append({
			"id": int(f.id),
			"jurisdiction": String(f.jurisdiction),
			"amount": int(f.amount),
			"reason": String(f.reason),
			"paid": bool(f.paid),
			"resisted": bool(f.resisted),
		})

	var tile_keys := (p.map_discovered as Dictionary).keys()
	tile_keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	var disc_out: Array = []
	for t: Vector2i in tile_keys:
		disc_out.append([t.x, t.y, String(p.map_discovered[t])])

	var pins_out: Array = []
	for pin: Dictionary in p.map_pins:
		var pv: Vector2i = pin.pos
		pins_out.append({
			"pos": [pv.x, pv.y],
			"label": String(pin.label),
			"confidence": int(pin.confidence),
		})

	var journal_out: Array = []
	for je: Dictionary in p.journal:
		journal_out.append({
			"tick": int(je.tick),
			"hour": int(je.hour),
			"kind": String(je.kind),
			"title": String(je.title),
			"body": String(je.body),
		})

	var row := slots.row(player_slot)
	var nst: Dictionary = needs.call(&"state_of", player_slot)
	return {
		"player_slot": int(p.player_slot),
		"person_id": int(p.person_id),
		"coin": int(p.coin),
		"hp": int(p.hp),
		"max_hp": int(p.max_hp),
		"inventory": inv_out,
		"leases": leases_out,
		"rented_room": {
			"active": bool(p.rented_room.active),
			"inn_id": String(p.rented_room.inn_id),
			"nights_left": int(p.rented_room.nights_left),
		},
		"fines": fines_out,
		"wanted": bool(p.wanted),
		"bounty": int(p.bounty),
		"shifts_worked": int(p.shifts_worked),
		"rest_count": int(p.rest_count),
		"map_discovered": disc_out,
		"map_pins": pins_out,
		"journal": journal_out,
		"deals": (p.get("deals", {}) as Dictionary).duplicate(true),
		"slot_meta": {
			"joined": int(row.get("joined", 0)),
			"focus_province": int(row.get("focus_province", 0)),
			"last_client_seq": int(row.get("last_client_seq", 0)),
			"flags": int(row.get("flags", PlayerSlots.ACTIVE)),
		},
		"needs": _with_heat({
			"wetness": float(nst.get("wetness", 0.0)),
			"cold": float(nst.get("cold", 0.0)),
			"body_temp_c": float(nst.get("body_temp_c", 37.0)),
			"stamina_regen_mult": float(nst.get("stamina_regen_mult", 1.0)),
			"shivering": bool(nst.get("shivering", false)),
			"hypothermia_downed": bool(nst.get("hypothermia_downed", false)),
			"shiver_cooldown": float(nst.get("shiver_cooldown", 0.0)),
			"shiver_count": int(nst.get("shiver_count", 0)),
			"last_bark": String(nst.get("last_bark", "")),
		}, nst),
	}


## Cloud WE: the needs row carries `heat` only while there is some (an older save, and most, have none).
static func _with_heat(row: Dictionary, nst: Dictionary) -> Dictionary:
	if float(nst.get("heat", 0.0)) > 0.0:
		row["heat"] = float(nst["heat"])
	return row


func to_dict() -> Dictionary:
	var stock_out := {}
	var mult_out := {}
	var gkeys := BASE_PRICES.keys()
	gkeys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for g: StringName in gkeys:
		stock_out[String(g)] = int(market.stock.get(g, 0))
		mult_out[String(g)] = int(market.price_mult_bp.get(g, BP))

	var players_out := {}
	var pkeys := _players.keys()
	pkeys.sort()
	for s: int in pkeys:
		players_out[str(s)] = slot_to_dict(s)

	var sleepers_out := {}
	var sl_keys := (pending_compression.sleepers as Dictionary).keys()
	sl_keys.sort()
	for sl in sl_keys:
		sleepers_out[str(sl)] = String(pending_compression.sleepers[sl])

	var votes_out := {}
	var v_keys := (pending_compression.votes as Dictionary).keys()
	v_keys.sort()
	for vk in v_keys:
		votes_out[str(vk)] = bool(pending_compression.votes[vk])

	var deeds_out: Array = []
	for d: Dictionary in deeds_log:
		var pl_out := {}
		for pk in d.payload:
			var pv: Variant = d.payload[pk]
			pl_out[String(pk)] = String(pv) if pv is StringName else pv
		deeds_out.append({
			"tick": int(d.tick),
			"hour": int(d.hour),
			"kind": String(d.kind),
			"player_slot": int(d.player_slot),
			"person_id": int(d.person_id),
			"payload": pl_out,
		})

	var out := {
		"version": SAVE_VERSION,
		"seed": seed,
		"world_hour": world_hour,
		"tick": tick,
		"next_fine_id": _next_fine_id,
		"next_comp_id": _next_comp_id,
		"needs_mode": String(needs.get("mode")),
		"market": {
			"settlement_id": String(market.settlement_id),
			"merchant_coin": int(market.merchant_coin),
			"stock": stock_out,
			"price_mult_bp": mult_out,
		},
		"pending_compression": {
			"active": bool(pending_compression.active),
			"id": int(pending_compression.id),
			"kind": String(pending_compression.kind),
			"hours": int(pending_compression.hours),
			"sleepers": sleepers_out,
			"votes": votes_out,
		},
		"players": players_out,
		"deeds_log": deeds_out,
	}
	# Cloud W: the board under the prices, so that whoever loads it need not guess it back out of them.
	var board_out := {}
	for bg: StringName in gkeys:
		if board_bp.has(bg):
			board_out[String(bg)] = int(board_bp[bg])
	if not board_out.is_empty():
		(out["market"] as Dictionary)["board_bp"] = board_out
	# cloud F: the settlements' markets and inns ride along only when there are any (region on).
	if not markets.is_empty():
		var mk_out := {}
		for mid: Variant in markets:
			var m: Dictionary = markets[mid]
			var st_o := {}
			var mu_o := {}
			for g: Variant in m.stock:
				st_o[String(g)] = int(m.stock[g])
			for g2: Variant in m.price_mult_bp:
				mu_o[String(g2)] = int(m.price_mult_bp[g2])
			mk_out[String(mid)] = {"name": String(m.name), "merchant_coin": int(m.merchant_coin), "stock": st_o, "price_mult_bp": mu_o}
			if m.has("day"):
				(mk_out[String(mid)] as Dictionary)["day"] = int(m["day"])
			if m.has("visit_day"):                        # cloud W: the day the long carts last unloaded there (RoadDays), so that a load does not fill the stalls again
				(mk_out[String(mid)] as Dictionary)["visit_day"] = int(m["visit_day"])
			if int(m.get("settlement", 0)) != 0:      # whose stock and whose glut: as words, for an id is longer than JSON's numbers
				(mk_out[String(mid)] as Dictionary)["settlement"] = str(int(m["settlement"]))
		out["markets"] = mk_out
	if not inns.is_empty():
		var inn_out := {}
		for iid: Variant in inns:
			inn_out[String(iid)] = {"name": String(inns[iid].name), "rate": int(inns[iid].rate)}
		out["inns"] = inn_out
	return out


func encode_json() -> String:
	return RealmRng.canonical_json(to_dict())


static func decode_json(text: String, p_needs: RefCounted = null, p_audio: MaterialAudio = null) -> ValleySurfaces:
	var parsed := RealmRng.parse_json_safe(text)
	if not bool(parsed.get("ok", false)) or not (parsed.get("value") is Dictionary):
		return null
	return ValleySurfaces.from_dict(parsed["value"], p_needs, p_audio)


static func from_dict(d: Dictionary, p_needs: RefCounted = null, p_audio: MaterialAudio = null) -> ValleySurfaces:
	var sim := ValleySurfaces.new(int(d.get("seed", 1)), p_needs, p_audio)
	sim.world_hour = int(d.get("world_hour", 8))
	sim.tick = int(d.get("tick", 0))
	sim._next_fine_id = int(d.get("next_fine_id", 1))
	sim._next_comp_id = int(d.get("next_comp_id", 1))
	if d.has("needs_mode"):
		sim.needs.call(&"set_mode", StringName(str(d["needs_mode"])))

	if d.has("market") and d["market"] is Dictionary:
		var md: Dictionary = d["market"]
		sim.market.settlement_id = StringName(str(md.get("settlement_id", "harrow_ford")))
		sim.market.merchant_coin = int(md.get("merchant_coin", 2000))
		var raw_stock: Dictionary = md.get("stock", {})
		for gk in raw_stock:
			sim.market.stock[StringName(str(gk))] = int(raw_stock[gk])
		var raw_mult: Dictionary = md.get("price_mult_bp", {})
		for mk in raw_mult:
			sim.market.price_mult_bp[StringName(str(mk))] = int(raw_mult[mk])
		sim.load_board(md.get("board_bp", {}))

	sim.load_places(d)

	if d.has("pending_compression") and d["pending_compression"] is Dictionary:
		var pc: Dictionary = d["pending_compression"]
		var sleepers := {}
		for sk in pc.get("sleepers", {}):
			sleepers[int(str(sk))] = StringName(str(pc["sleepers"][sk]))
		var votes := {}
		for vk in pc.get("votes", {}):
			votes[int(str(vk))] = bool(pc["votes"][vk])
		sim.pending_compression = {
			active = bool(pc.get("active", false)),
			id = int(pc.get("id", 0)),
			kind = StringName(str(pc.get("kind", ""))),
			hours = int(pc.get("hours", 0)),
			sleepers = sleepers,
			votes = votes,
		}

	if d.has("players") and d["players"] is Dictionary:
		var raw_players: Dictionary = d["players"]
		var pkeys: Array[int] = []
		for pk in raw_players:
			pkeys.append(int(str(pk)))
		pkeys.sort()
		for slot_i: int in pkeys:
			var pd: Dictionary = raw_players[str(slot_i)] if raw_players.has(str(slot_i)) else raw_players[slot_i]
			sim.restore_slot_from_dict(slot_i, pd)

	sim.deeds_log.clear()
	for dd: Dictionary in d.get("deeds_log", []):
		sim.deeds_log.append({
			tick = int(dd.get("tick", 0)),
			hour = int(dd.get("hour", 0)),
			kind = StringName(str(dd.get("kind", ""))),
			player_slot = int(dd.get("player_slot", 0)),
			person_id = int(dd.get("person_id", 0)),
			payload = (dd.get("payload", {}) as Dictionary).duplicate(true),
		})
	return sim


func restore_slot_from_dict(slot_i: int, pd: Dictionary) -> void:
	var pid := int(pd.get("person_id", 0))
	var sm: Dictionary = pd.get("slot_meta", {})
	slots.join(pid, int(sm.get("joined", 0)), slot_i)
	slots.set_focus(slot_i, int(sm.get("focus_province", 0)))
	var r := slots.row(slot_i)
	r["last_client_seq"] = int(sm.get("last_client_seq", 0))
	var flags := int(sm.get("flags", PlayerSlots.ACTIVE))
	if (flags & PlayerSlots.ACTIVE) == 0:
		slots.leave(slot_i)

	var inv := {}
	for g: StringName in BASE_PRICES:
		inv[g] = 0
	for ik in pd.get("inventory", {}):
		inv[StringName(str(ik))] = int(pd["inventory"][ik])

	var leases := {}
	for lk in pd.get("leases", {}):
		leases[StringName(str(lk))] = int(pd["leases"][lk])

	var rr_in: Dictionary = pd.get("rented_room", {})
	var rr := {
		active = bool(rr_in.get("active", false)),
		inn_id = StringName(str(rr_in.get("inn_id", ""))),
		nights_left = int(rr_in.get("nights_left", 0)),
	}

	var fines: Array = []
	for fd: Dictionary in pd.get("fines", []):
		fines.append({
			id = int(fd.get("id", 0)),
			jurisdiction = StringName(str(fd.get("jurisdiction", ""))),
			amount = int(fd.get("amount", 0)),
			reason = String(fd.get("reason", "")),
			paid = bool(fd.get("paid", false)),
			resisted = bool(fd.get("resisted", false)),
		})

	var disc := {}
	for ent in pd.get("map_discovered", []):
		if ent is Array and (ent as Array).size() >= 3:
			disc[Vector2i(int(ent[0]), int(ent[1]))] = StringName(str(ent[2]))

	var pins: Array = []
	for pnd: Dictionary in pd.get("map_pins", []):
		var pv_raw: Variant = pnd.get("pos", [0, 0])
		var pv := Vector2i(int(pv_raw[0]), int(pv_raw[1])) if pv_raw is Array else (pv_raw as Vector2i)
		pins.append({
			pos = pv,
			label = String(pnd.get("label", "")),
			confidence = int(pnd.get("confidence", 100)),
		})

	var journal: Array = []
	for je: Dictionary in pd.get("journal", []):
		journal.append({
			tick = int(je.get("tick", 0)),
			hour = int(je.get("hour", 0)),
			kind = StringName(str(je.get("kind", "note"))),
			title = String(je.get("title", "")),
			body = String(je.get("body", "")),
		})

	_players[slot_i] = {
		player_slot = slot_i,
		person_id = pid,
		coin = int(pd.get("coin", 0)),
		hp = int(pd.get("hp", 100)),
		max_hp = int(pd.get("max_hp", 100)),
		inventory = inv,
		leases = leases,
		rented_room = rr,
		fines = fines,
		wanted = bool(pd.get("wanted", false)),
		bounty = int(pd.get("bounty", 0)),
		shifts_worked = int(pd.get("shifts_worked", 0)),
		rest_count = int(pd.get("rest_count", 0)),
		map_discovered = disc,
		map_pins = pins,
		journal = journal,
		deals = _read_deals(pd.get("deals", {})),
	}

	var nst: Dictionary = needs.call(&"ensure_slot", slot_i)
	if pd.has("needs") and pd["needs"] is Dictionary:
		var nd: Dictionary = pd["needs"]
		nst["wetness"] = float(nd.get("wetness", 0.0))
		nst["cold"] = float(nd.get("cold", 0.0))
		nst["heat"] = clampf(float(nd.get("heat", 0.0)), 0.0, 100.0)
		nst["body_temp_c"] = float(nd.get("body_temp_c", 37.0))
		nst["stamina_regen_mult"] = float(nd.get("stamina_regen_mult", 1.0))
		nst["shivering"] = bool(nd.get("shivering", false))
		nst["hypothermia_downed"] = bool(nd.get("hypothermia_downed", false))
		nst["shiver_cooldown"] = float(nd.get("shiver_cooldown", 0.0))
		nst["shiver_count"] = int(nd.get("shiver_count", 0))
		nst["last_bark"] = String(nd.get("last_bark", ""))


static func _read_deals(raw: Variant) -> Dictionary:
	var out := {}
	for k: Variant in (raw as Dictionary if raw is Dictionary else {}):
		var d: Variant = (raw as Dictionary)[k]
		if d is Dictionary and String((d as Dictionary).get("side", "")) in ["buy", "sell"]:
			out[str(k)] = {"day": int((d as Dictionary).get("day", -1)), "side": String((d as Dictionary)["side"]),
				"bp": clampi(int((d as Dictionary).get("bp", BP)), 5000, 15000)}
	return out


# ---------- deterministic hashing & replay ----------

func slot_hash(player_slot: int) -> int:
	return RealmRng.hash_string(RealmRng.canonical_json(slot_to_dict(player_slot)))


func state_hash() -> int:
	return RealmRng.hash_string(encode_json())


func state_digest() -> String:
	return RealmRng.hash_variant(to_dict())


## Replays a recorded command_log from scratch on a fresh ValleySurfaces instance.
static func replay(p_seed: int, player_inits: Array, log_cmds: Array) -> ValleySurfaces:
	var sim := ValleySurfaces.new(p_seed)
	for init_d: Dictionary in player_inits:
		sim.join_player(int(init_d.player_slot), int(init_d.person_id), int(init_d.coin))
		if init_d.has("hp"):
			sim.set_hp(int(init_d.player_slot), int(init_d.hp))
	for rec: Dictionary in log_cmds:
		sim.submit(int(rec.player_slot), rec.op, rec.args)
		sim.flush()
	return sim


# ---------- fallback needs state when Step 1b NeedsSim is not yet merged on branch ----------

class _LocalNeedsState extends RefCounted:
	signal bark_emitted(player_slot: int, kind: StringName, text: String)

	const SHIVER_BARKS: Array[String] = [
		"B-brrr... soaked to the bone.",
		"Need a hearth before my fingers stiffen.",
		"Cold water chills straight through wool.",
		"Teeth chattering—better find dry firelight.",
	]

	var mode: StringName = NEEDS_MODE_WET_COLD
	var _slots: Dictionary = {}

	func _init(p_mode: StringName = NEEDS_MODE_WET_COLD) -> void:
		set_mode(p_mode)

	func set_mode(p_mode: StringName) -> void:
		mode = NEEDS_MODE_OFF if p_mode == NEEDS_MODE_OFF else NEEDS_MODE_WET_COLD
		if mode == NEEDS_MODE_OFF:
			for s: int in _slots:
				_reset_slot(_slots[s])

	func ensure_slot(player_slot: int) -> Dictionary:
		if not _slots.has(player_slot):
			_slots[player_slot] = {
				player_slot = player_slot,
				wetness = 0.0,
				cold = 0.0,
				body_temp_c = 37.0,
				stamina_regen_mult = 1.0,
				shivering = false,
				hypothermia_downed = false,
				shiver_cooldown = 0.0,
				shiver_count = 0,
				last_bark = "",
			}
		return _slots[player_slot]

	func _reset_slot(st: Dictionary) -> void:
		st.wetness = 0.0
		st.cold = 0.0
		st.body_temp_c = 37.0
		st.stamina_regen_mult = 1.0
		st.shivering = false
		st.hypothermia_downed = false
		st.shiver_cooldown = 0.0
		st.shiver_count = 0
		st.last_bark = ""

	func state_of(player_slot: int) -> Dictionary:
		return ensure_slot(player_slot).duplicate(true)

	func tick_slot(player_slot: int, dt: float, env: Dictionary = {}) -> Dictionary:
		var st := ensure_slot(player_slot)
		if mode == NEEDS_MODE_OFF:
			_reset_slot(st)
			return st
		var in_water: bool = bool(env.get("in_water", false))
		var submersion: float = clampf(float(env.get("submersion", 1.0 if in_water else 0.0)), 0.0, 1.5)
		var rain: float = clampf(float(env.get("rain", 0.0)), 0.0, 1.0)
		var tide_wet: float = maxf(0.0, float(env.get("tide_wet", 0.0)))
		var ambient_temp_c: float = float(env.get("ambient_temp_c", 12.0))
		var near_hearth: bool = bool(env.get("near_hearth", false))
		var hearth_strength: float = clampf(float(env.get("hearth_strength", 1.0 if near_hearth else 0.0)), 0.0, 2.0)
		var wind_chill: float = maxf(0.0, float(env.get("wind_chill", 0.0)))
		var insulation: float = clampf(float(env.get("insulation", 0.15)), 0.0, 0.70)

		var wet: float = float(st.wetness)
		var hearth_active := near_hearth and hearth_strength > 0.01 and not in_water
		if tide_wet > 0.0:
			wet += tide_wet
		if in_water:
			wet += 42.0 * maxf(submersion, 0.35) * dt
		elif rain > 0.01 and not hearth_active:
			wet += 14.0 * rain * dt
		else:
			var dry_rate := (26.0 * hearth_strength) if hearth_active else 2.5
			wet -= dry_rate * dt
		wet = clampf(wet, 0.0, 100.0)
		st.wetness = wet

		var cold: float = float(st.cold)
		var cool_factor := clampf((22.0 - ambient_temp_c) / 14.0, 0.0, 1.5)
		var wet_chill := (wet / 100.0) * 18.0 * cool_factor
		var amb_chill := maxf(0.0, 15.0 - ambient_temp_c) * 1.15
		var total_chill := (wet_chill + amb_chill + wind_chill * 4.0 * maxf(cool_factor, 0.25)) * (1.0 - insulation)
		if hearth_active:
			cold -= (28.0 * hearth_strength - total_chill * 0.35) * dt
		elif ambient_temp_c >= 22.0 and not in_water:
			cold -= (4.0 + (ambient_temp_c - 22.0) * 0.4) * dt
		elif wet < 8.0 and ambient_temp_c >= 17.0:
			cold -= 5.0 * dt
		else:
			cold += total_chill * dt
		cold = clampf(cold, 0.0, 100.0)
		st.cold = cold

		st.body_temp_c = 37.0 - (cold / 100.0) * 5.0
		st.stamina_regen_mult = clampf(1.0 - (cold / 100.0) * 0.55, 0.45, 1.0)
		st.shivering = cold >= 35.0
		st.hypothermia_downed = cold >= 99.5

		var cd: float = maxf(0.0, float(st.shiver_cooldown) - dt)
		st.shiver_cooldown = cd
		if bool(st.shivering) and cd <= 0.0:
			var idx: int = int(st.shiver_count) % SHIVER_BARKS.size()
			var line := SHIVER_BARKS[idx]
			st.shiver_count = int(st.shiver_count) + 1
			st.shiver_cooldown = 4.0
			st.last_bark = line
			bark_emitted.emit(player_slot, &"shiver", line)
		return st

	func warm_and_dry(player_slot: int) -> void:
		var st := ensure_slot(player_slot)
		st.wetness = 0.0
		st.cold = 0.0
		st.body_temp_c = 37.0
		st.stamina_regen_mult = 1.0
		st.shivering = false
		st.hypothermia_downed = false

	func slot_hash(player_slot: int) -> int:
		var st := ensure_slot(player_slot)
		return RealmRng.hash_string(RealmRng.canonical_json({
			"mode": String(mode),
			"slot": player_slot,
			"wet": int(round(float(st.wetness) * 100.0)),
			"cold": int(round(float(st.cold) * 100.0)),
			"stam": int(round(float(st.stamina_regen_mult) * 1000.0)),
			"shiv": bool(st.shivering),
			"cnt": int(st.shiver_count),
			"hypo": bool(st.hypothermia_downed),
		}))

	func state_hash() -> int:
		var keys := _slots.keys()
		keys.sort()
		var out := {"mode": String(mode), "slots": []}
		for s: int in keys:
			(out["slots"] as Array).append(slot_hash(s))
		return RealmRng.hash_string(RealmRng.canonical_json(out))


## lane N home (ValleyHomestead): a night in the slot's own bed, in a homestead it built: the &"rest" outcome (hp,
## warm and dry, rest_count, journal, chime) without an inn's lease. The world hour moves only in single player (Rule
## 8); the living clock is run to morning by the caller (ValleyOrientation.after_rest), as after the Flagon's rest.
func rest_at_home(player_slot: int, home_id: StringName, hours := 8) -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, reason = "unknown player_slot %d" % player_slot}
	if hours <= 0 or hours > 24:
		return {ok = false, reason = "invalid sleep hours %d (must be 1..24)" % hours}
	_complete_sleep(player_slot, home_id, hours)
	if slots.count() <= 1:
		world_hour += hours
	return {ok = true}
