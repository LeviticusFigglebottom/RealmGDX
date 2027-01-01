class_name CounterDeal
extends RefCounted
## Cloud W (the lead, 1 January; INTERFACE's one trade window): things and raw goods over one counter in one deal. Underneath they
## stay two trades with two purses: things by ItemTrade (the keeper's stock and his purse of the day), goods by ValleySurfaces (the
## market's stock, its merchant's purse, glut, season, council: the one writer of its prices stays the one). Only the player's coin is
## one. So no purse pays the other's bill, and nothing is gained by swapping what the two value differently (test_w_no_money_loop NL13).
##
##   offer(...)  what the deal comes to, or why it cannot be; moves nothing
##   deal(...)   the same, done: both trades have passed, or neither. It runs in one piece: no frame, so no save, falls into it.
##               What can refuse a trade is asked before anything moves, the things first (ItemTrade.deal is all or nothing itself).
## A country stall's market must stand open (SettlementServices.open_market). What a theme's hungry nights hold back
## (ValleyDeedsPresenter.spoken_for) is the page's to ask, as at the stall. Per player slot: the trade's.

static var planted_half := false        # op_lint: static ok, a test's planted fault: the goods are not asked before the things go
static var planted_apart := false       # op_lint: static ok, a test's planted fault: each good is told to the world before the next one passes
static var planted_fond := false        # op_lint: static ok, a test's planted fault: a keeper pays four times what a thing is worth to him

var trade: ItemTrade = null
var market: StringName = &""


func _init(p_trade: ItemTrade, p_market: StringName = &"") -> void:
	trade = p_trade
	market = p_market


## `give` ledger ids, `take` things of the keeper's stock; `goods_give`, `goods_take` {good: units}. Returns {ok, error, net_cp (> 0: he
## is paid), things_cp, goods_cp (the two parts of it), rows: {good: coppers of the lot}}.
func offer(give: Array[int], take: Array[ItemModel], goods_give: Dictionary = {}, goods_take: Dictionary = {}) -> Dictionary:
	var out := {"ok": false, "error": "", "net_cp": 0, "things_cp": 0, "goods_cp": 0, "rows": {}}
	var any_things := not (give.is_empty() and take.is_empty())
	var g := _goods(goods_give, goods_take)
	out["rows"] = g["rows"]
	out["goods_cp"] = g["cp"]
	out["error"] = g["error"]
	if any_things:
		var t := trade.offer(give, take)
		out["things_cp"] = int(t.get("net_cp", 0))
		if planted_fond:
			for iid: int in give:
				out["things_cp"] += 3 * trade.pays(trade.ledger().get_item(trade.slot, iid))
		# "You are short" is said of the whole deal below, not of the things alone: what he gives in goods may pay for them.
		if not bool(t["ok"]) and not _only_short(t):
			out["error"] = String(t["error"]) if out["error"] == "" else out["error"]
	out["net_cp"] = int(out["things_cp"]) + int(out["goods_cp"])
	var left := trade.session.purse.reconcile(trade.slot) + int(out["net_cp"])
	if out["error"] == "" and left < 0:
		out["error"] = "You are %s short." % VoiceWords.money(-left)
	out["ok"] = out["error"] == "" and (any_things or not (g["rows"] as Dictionary).is_empty())
	return out


func deal(give: Array[int], take: Array[ItemModel], goods_give: Dictionary = {}, goods_take: Dictionary = {}) -> Dictionary:
	var r := offer(give, take, goods_give, goods_take)
	if not bool(r["ok"]) and not (planted_half and not (give.is_empty() and take.is_empty())):
		return r
	var s := trade.session
	var slot := trade.slot
	# The coin for one half may come out of the other: lent for the length of this call.
	var need := maxi(0, -int(r["things_cp"])) + maxi(0, -int(r["goods_cp"]))
	s.surfaces.credit_coin(slot, need)
	s.purse.adopt(slot)
	if not (give.is_empty() and take.is_empty()):
		var t := trade.deal(give, take)
		if not bool(t["ok"]):
			_repay(need)
			r["ok"] = false
			r["error"] = String(t["error"])
			return r
		if planted_fond:
			s.surfaces.credit_coin(slot, int(r["things_cp"]) - int(t["net_cp"]))
	var goods := func() -> void:
		for op: StringName in [&"sell", &"buy"]:
			var side := goods_give if op == &"sell" else goods_take
			for good: StringName in _sorted(side):
				s.surfaces.submit(slot, op, {"source": &"market", "good": good, "qty": _n(side, good), "market": market})
	if planted_apart:
		goods.call()
		s.surfaces.flush()
	else:
		s.surfaces.as_one(goods)
	_repay(need)
	return r


func _repay(lent: int) -> void:
	var s := trade.session
	s.surfaces.credit_coin(trade.slot, -lent)
	s.purse.adopt(trade.slot)
	if s.deeds != null:
		s.deeds.reconcile_purse(trade.slot)


static func _only_short(t: Dictionary) -> bool:
	return String(t["error"]).begins_with("You are ") and String(t["error"]).ends_with(" short.")


static func _sorted(side: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for k: Variant in side:
		if int(side[k]) > 0:
			out.append(StringName(str(k)))
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out


static func _n(side: Dictionary, good: StringName) -> int:
	return int(side.get(good, side.get(String(good), 0)))


## Every reason ValleySurfaces has to refuse one of these trades, asked of all of them together: {cp, rows, error}.
func _goods(give: Dictionary, take: Dictionary) -> Dictionary:
	var sf := trade.session.surfaces
	var out := {"cp": 0, "rows": {}, "error": ""}
	var gives := _sorted(give)
	var takes := _sorted(take)
	if gives.is_empty() and takes.is_empty():
		return out
	var mk := sf.market_of(market)
	var shut := sf.closed_reason(market)
	if sf.exchange != null or mk.is_empty() or not sf.has_player(trade.slot) or not sf.slots.is_active(trade.slot):
		out["error"] = "Nobody trades in that here."
		return out
	if shut != "":
		out["error"] = shut
		return out
	var paid_out := 0
	for good: StringName in gives + takes:
		var selling := gives.has(good)
		var n := _n(give if selling else take, good)
		var nm := ValleySurfaces.display_name(good).to_lower() if ValleySurfaces.BASE_PRICES.has(good) else String(good)
		if not ValleySurfaces.BASE_PRICES.has(good) or n > ValleySurfaces.MAX_QTY:
			out["error"] = "Nobody trades in that here."
			return out
		if gives.has(good) and takes.has(good):
			out["error"] = "Either you sell me %s or you buy it." % nm
			return out
		if selling and sf.goods_of(trade.slot, good) < n:
			out["error"] = "You have not so much %s." % nm
			return out
		if not selling and int((mk["stock"] as Dictionary).get(good, 0)) < n:
			out["error"] = "I have not so much %s today." % nm
			return out
		var cp := sf.trade_total(trade.slot, &"sell" if selling else &"buy", good, n, market)
		if cp <= 0:
			out["error"] = "I give nothing for %s today." % nm
			return out
		paid_out += cp if selling else 0
		out["rows"][String(good)] = cp if selling else -cp
		out["cp"] += cp if selling else -cp
	if paid_out > int(mk["merchant_coin"]):
		out["error"] = "There are only %s left for goods today." % VoiceWords.money(int(mk["merchant_coin"]))
	return out
