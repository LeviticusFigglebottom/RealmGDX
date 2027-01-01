class_name CounterDeal
extends RefCounted
## Cloud W: one deal over two purses. On one counter lie things (ItemTrade: the keeper's own purse, a day's worth) and raw goods
## (ValleySurfaces: the market's purse), and one button hands all of it over, or nothing.
##
##   var c := CounterDeal.at(session, slot, shop, market_id, handful)
##   c.offer(give, take, sell, buy)     what it comes to; reads only, moves nothing, may be asked every time the counter changes
##   c.strike(give, take, sell, buy)    the same words when it is refused; else all of it has passed when it returns
##
##   give, take   things, as ItemTrade.offer has them (`shop` may be null: a counter of goods alone)
##   sell, buy    raw goods, {good: units}
##   market_id    the market's id ("" the home market), as in ValleySurfaces.submit
##   handful      {good: over_bp}: goods he only has by him (the baker's grain): dearer, out of the same stock (handful_price_for)
##
## Both or neither: offer() asks everything that could refuse any part, and strike() moves nothing before all of it is granted. What
## follows is one call without a pause, so no frame, no save (F5) and no other player's command falls between the halves; what merely
## lies on the counter has not moved and is in no save.
##   - the player's purse is asked ONCE, for the balance: what his things bring pays for his grain, and the other way round;
##   - each of the two other purses is asked for its own half: a keeper who has laid out his day's coin cannot pay with the market's
##     grain. Otherwise a dagger he could not buy would leave the town as a sack of grain, and his purse would bound nothing;
##   - the price said is the price paid, though a sale may teach the player his trade in the middle of the deal.

const ScreenWords := preload("res://ui/kit/screen_words.gd")

static var planted_apart := false     # tests: each good is told to the world before the next one passes
static var planted_half := false      # tests: the goods are not asked before the things pass, as two trades behind one button would

var session: ValleySession
var slot := 0
var shop: ItemTrade = null
var market_id: StringName = &""
var handful: Dictionary = {}


static func at(p_session: ValleySession, p_slot: int, p_shop: ItemTrade = null, p_market: StringName = &"", p_handful := {}) -> CounterDeal:
	var c := CounterDeal.new()
	c.session = p_session
	c.slot = p_slot
	c.shop = p_shop
	c.market_id = p_market
	c.handful = p_handful
	return c


## What `n` units of `good` come to, bought of him or sold to him.
func goods_cp(good: StringName, n: int, buying: bool) -> int:
	var sf := session.surfaces
	if buying and handful.has(good):
		return sf.handful_total(slot, good, n, market_id, int(handful[good]))
	return sf.trade_total(slot, &"buy" if buying else &"sell", good, n, market_id)


## {ok, error, get_cp, cost_cp, net_cp (> 0: the player is paid), things_cp, goods_cp (the two halves of net_cp), out_cp (of the keeper's
## day purse), rows: [{good, n, buying, cp}]}
func offer(give: Array[int], take: Array[ItemModel], sell := {}, buy := {}) -> Dictionary:
	var g := _goods(sell, buy)
	var t := {"ok": true, "get_cp": 0, "cost_cp": 0, "net_cp": 0, "out_cp": 0, "error": ""}
	var bare := give.is_empty() and take.is_empty()
	var no := String(g["error"])
	if not bare:
		t = shop.offer(give, take, int(g["net_cp"])) if shop != null else {"ok": false, "error": ScreenWords.w("items.trade_window.nothing_of_that_kind")}
		no = no if no != "" else String(t.get("error", ""))
		if no == "" and session.surfaces.exchange != null and not (g["rows"] as Array).is_empty():
			no = ScreenWords.w("items.counter.one_by_one")
	elif no == "" and session.surfaces.exchange == null and session.purse.reconcile(slot) + int(g["net_cp"]) < 0:
		no = ScreenWords.w("items.counter.short", {"money": VoiceWords.money(-(session.purse.reconcile(slot) + int(g["net_cp"])))})
	return {"ok": no == "" and bool(t["ok"]) and not (bare and (g["rows"] as Array).is_empty()), "error": no,
		"get_cp": int(t.get("get_cp", 0)) + int(g["get_cp"]), "cost_cp": int(t.get("cost_cp", 0)) + int(g["cost_cp"]),
		"net_cp": int(t.get("net_cp", 0)) + int(g["net_cp"]), "things_cp": int(t.get("net_cp", 0)), "goods_cp": int(g["net_cp"]),
		"out_cp": int(t.get("out_cp", 0)), "rows": g["rows"]}


func strike(give: Array[int], take: Array[ItemModel], sell := {}, buy := {}) -> Dictionary:
	var sf := session.surfaces
	sf.flush()                             # another's command that waits comes before the prices are asked
	var r := offer(give, take, sell, buy)
	if planted_half and not bool(r["ok"]) and shop != null and bool(shop.offer(give, take)["ok"]):
		shop.deal(give, take)
	if not bool(r["ok"]):
		return r
	if sf.exchange != null:                # no coin: one row, or things alone (offer)
		if (r["rows"] as Array).is_empty():
			return shop.deal(give, take)
		var e := _pass((r["rows"] as Array)[0])
		session.purse.reconcile(slot)
		return r if e == "" else r.merged({"ok": false, "error": e}, true)
	if planted_apart:
		_hand_over(r, give, take)
	else:
		sf.as_one(_hand_over.bind(r, give, take))      # the valley lays its market out anew after every trade it hears of: it hears after the last
	return r


## Everything refused is refused by now (strike).
func _hand_over(r: Dictionary, give: Array[int], take: Array[ItemModel]) -> void:
	var sf := session.surfaces
	var c0 := session.purse.reconcile(slot)
	# He buys first, so that the market can pay out what he has just paid in; what he lacks meanwhile is lent and taken back below.
	sf.credit_coin(slot, maxi(0, int(r["cost_cp"]) - c0))
	for row: Dictionary in r["rows"]:
		var no := _pass(row)
		if no != "":
			push_error("CounterDeal: %s was granted and then refused: %s" % [row, no])
	session.purse.reconcile(slot)
	if not (give.is_empty() and take.is_empty()):
		var d := shop.deal(give, take)        # (the goods' coin is in his purse by now)
		if not bool(d["ok"]):
			push_error("CounterDeal: the things were granted and then refused: %s" % d.get("error", ""))
	sf.credit_coin(slot, c0 + int(r["net_cp"]) - sf.coin_of(slot))
	session.purse.adopt(slot)


func _pass(row: Dictionary) -> String:
	var sf := session.surfaces
	var good: StringName = row["good"]
	var a := {"source": &"market", "good": good, "qty": int(row["n"])}
	if market_id != &"":
		a["market"] = market_id
	if bool(row["buying"]) and handful.has(good):
		a["over_bp"] = int(handful[good])
	var had := sf.goods_of(slot, good)
	var no := sf.submit(slot, &"buy" if bool(row["buying"]) else &"sell", a)
	sf.flush()
	if no == "" and sf.goods_of(slot, good) == had:
		no = "nothing moved"
	if no == "" and bool(row["buying"]) and market_id == &"":
		HungryNight.food_taken(session, good, int(row["n"]))
	return no


## The raw goods' half: {error, get_cp, cost_cp, net_cp, rows} (what he buys stands first).
func _goods(sell: Dictionary, buy: Dictionary) -> Dictionary:
	var sf := session.surfaces
	var out := {"error": "", "get_cp": 0, "cost_cp": 0, "net_cp": 0, "rows": []}
	var rows: Array = out["rows"]
	for side: Array in [[buy, true], [sell, false]]:
		for gv: Variant in side[0]:
			if int(side[0][gv]) > 0:
				var gn := StringName(str(gv))
				rows.append({"good": gn, "n": int(side[0][gv]), "buying": bool(side[1]), "cp": goods_cp(gn, int(side[0][gv]), bool(side[1]))})
	if rows.is_empty():
		return out
	var mk := sf.market_of(market_id)
	var no := sf.closed_reason(market_id) if not mk.is_empty() else ScreenWords.w("items.trade_window.nothing_of_that_kind")
	if no == "" and not sf.slots.is_active(slot):
		no = ScreenWords.w("items.trade_window.nothing_of_that_kind")
	for row: Dictionary in rows:
		var good: StringName = row["good"]
		var n := int(row["n"])
		var said := {"good": ValleySurfaces.display_name(good).to_lower(), "n": n}
		out["cost_cp" if bool(row["buying"]) else "get_cp"] += int(row["cp"])
		if no != "":
			continue
		if not ValleySurfaces.BASE_PRICES.has(good) or n > ValleySurfaces.MAX_QTY:
			no = ScreenWords.w("items.trade_window.nothing_of_that_kind")
		elif bool(row["buying"]):
			said["n"] = int(mk.stock.get(good, 0))
			var fed := HungryNight.food_left(session, good) if market_id == &"" else -1
			if int(said["n"]) < n:
				no = ScreenWords.w("items.counter.none_left" if int(said["n"]) > 0 else "items.counter.sold_out", said)
			elif fed >= 0 and fed < n:
				no = ScreenWords.w("items.counter.food_today", said)
			elif int(sell.get(good, sell.get(String(good), 0))) > 0:
				no = ScreenWords.w("items.counter.one_way", {"good": ValleySurfaces.display_name(good)})
		elif sf.goods_of(slot, good) < n:
			no = ScreenWords.w("items.counter.not_on_you", said)
	out["net_cp"] = int(out["get_cp"]) - int(out["cost_cp"])
	if no == "" and sf.exchange != null:
		if rows.size() > 1:
			no = ScreenWords.w("items.counter.one_by_one")
		elif bool(rows[0]["buying"]) and not sf.can_pay(slot, int(rows[0]["cp"])):
			no = ThemeSitesLedger.word("stall_cannot_pay", ScreenWords.w("valley.deeds_presenter.you_carry_nothing_the_stall"))
	elif no == "" and int(mk.merchant_coin) + int(out["cost_cp"]) < int(out["get_cp"]):
		no = ScreenWords.w("items.counter.market_purse", {"money": VoiceWords.money(int(mk.merchant_coin) + int(out["cost_cp"]))})
	out["error"] = no
	return out
