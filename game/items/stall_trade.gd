extends ItemTrade
## The counter of a stall: raw goods by the measure, bought and sold at the market's own prices (ValleySurfaces: buy_price_for, sell_price_for)
## and through the market's own purse (submit). The window shows them as it shows things; here each measure has a stand-in of its own, which
## never enters the ledger and is never saved. Only goods lie on this counter for now: goods against things are two purses (W's word first).

const PREFIX := "good."
const MOST := 60                      # so many measures of one good lie ready; he comes back for more

var lays: Array = []                  # the goods this stall lays out
var market_id: StringName = &""       # "" the home market, else a place's own
var notes := {}                       # good -> a word about it here today
var seller := ""
var called := ""                      # what stands over the window when it is nobody's stall
var says := ""                        # the keeper's own first word ("": the plain one)
var others: Array = []                # what else can be done here (also)
var papers: Callable = Callable()     # () -> [{id, name, price, about}]: a map, a book; one of each, at a price that stands
var why_none: Callable = Callable()   # (good) -> String: why none of it is to be had today
var _gone := {}                       # stand-in -> that sentence: the line stays, and says it
var buy_paper: Callable = Callable()  # (id) -> String: he has paid for it and has it; the seller's words
var most_of: Callable = Callable()    # (good) -> int: how many measures of it he lets go today, where food is short; unset: all he has
var sold: Callable = Callable()       # (good, n): told after each purchase
var traded: Callable = Callable()     # (op, good, n): told after each deal, buying and selling
var _mine := {}                       # stand-in id (below zero) -> ItemModel
var _next := -1


static func at(p_session: ValleySession, p_slot: int, goods: Array, p_seller := "", p_most_of := Callable(), p_sold := Callable(), p_market := &"") -> ItemTrade:
	var t: ItemTrade = new()
	t.session = p_session
	t.slot = p_slot
	t.keeper = "stall"
	t.place = p_session.active_settlement_id
	t.set(&"market_id", p_market)
	t.set(&"lays", goods.duplicate())
	t.set(&"seller", p_seller)
	t.set(&"most_of", p_most_of)
	t.set(&"sold", p_sold)
	t._lay_out()
	return t


static func good_of(it: ItemModel) -> StringName:
	return StringName(it.base_id.trim_prefix(PREFIX)) if it != null and it.base_id.begins_with(PREFIX) else &""


func _stand_in(good: StringName) -> ItemModel:
	var it := ItemModel.new()
	it.item_id = _next
	_next -= 1
	it.base_id = PREFIX + String(good)
	it.template_kind = "good"
	it.display_name = ValleySurfaces.display_name(good).replace(" & ", " and ")
	it.weight_kg = 0.0
	it.set_meta(&"about", ScreenWords.w("items.stall.use." + String(good)))
	return it


func _paper(row: Dictionary) -> ItemModel:
	var it := ItemModel.new()
	it.item_id = _next
	_next -= 1
	it.base_id = "paper." + String(row["id"])
	it.template_kind = "paper"
	it.display_name = String(row["name"])
	it.weight_kg = 0.0
	it.set_meta(&"about", String(row["about"]))
	it.set_meta(&"price", int(row["price"]))
	return it


static func paper_cp(it: ItemModel) -> int:
	return int(it.get_meta(&"price", 0))


func _lay_out() -> void:
	stock.clear()
	_tags.clear()
	_mine.clear()
	_gone.clear()
	var sf := session.surfaces
	for g: Variant in lays:
		if _ready_of(StringName(str(g))) <= 0:
			var none := _stand_in(StringName(str(g)))
			stock.append(none)
			_gone[none] = String(why_none.call(StringName(str(g)))) if why_none.is_valid() else ScreenWords.w("items.stall.gone")
		for i in _ready_of(StringName(str(g))):
			var it := _stand_in(StringName(str(g)))
			stock.append(it)
			_tags[it] = {"good": g}
	for row: Dictionary in (papers.call() if papers.is_valid() else []):
		stock.append(_paper(row))
	for g: StringName in ValleySurfaces.BASE_PRICES:
		for i in mini(MOST, sf.goods_of(slot, g)):
			var it := _stand_in(g)
			_mine[it.item_id] = it


func _market() -> Dictionary:
	return session.surfaces.market_of(market_id)


func _ready_of(good: StringName) -> int:
	var n := mini(MOST, int(_market().stock.get(good, 0)))
	return mini(n, int(most_of.call(good))) if most_of.is_valid() else n


func one_at_a_time() -> bool:
	return true


func kilos(_it: ItemModel) -> float:
	return 0.0                        # goods are carried by the measure and are no part of what the pack weighs


func heading() -> Dictionary:
	return {"title": called if called != "" else ScreenWords.w("items.stall.title", {"name": seller}) if seller != "" else ScreenWords.w("items.stall.title_bare"), "says": says if says != "" else ScreenWords.w("items.stall.says")}


func also() -> Array:
	return others


func thing(iid: int) -> ItemModel:
	return _mine.get(iid)


func my_piles() -> Array:
	var by := {}
	for it: ItemModel in _mine.values():
		(by.get_or_add(it.base_id, []) as Array).append(it)
	return by.values()


func pile_key(it: ItemModel) -> String:
	return it.base_id


## What the next measure costs when `laid` of it lie on the counter already: each one moves the price a little.
func ask_next(it: ItemModel, laid := 0) -> int:
	if good_of(it) == &"":
		return paper_cp(it)
	return session.surfaces.buy_price_for(slot, good_of(it), market_id, laid)


func ask(it: ItemModel) -> int:
	return ask_next(it)


func pays(it: ItemModel, more := 0) -> int:
	return session.surfaces.sell_price_for(slot, good_of(it), market_id, more)


func refuses(_it: ItemModel, _barter := false) -> String:
	return session.surfaces.closed_reason(market_id)


func withheld(it: ItemModel) -> String:
	return String(_gone.get(it, ""))


func refuses_short(it: ItemModel, barter := false) -> String:
	if _gone.has(it):
		return ScreenWords.w("items.stall.none_today")
	return ScreenWords.w("items.trade_window.no.shut") if refuses(it, barter) != "" else ""


func was_mine(_it: ItemModel) -> bool:
	return false


func left_today() -> int:
	return int(_market().get("merchant_coin", 0))


func past_purse(it: ItemModel) -> bool:
	return refuses(it, true) == "" and pays(it) > left_today()


func why(it: ItemModel, _is_mine: bool) -> String:
	if good_of(it) == &"":
		return ""
	var bp := int((_market().price_mult_bp as Dictionary).get(good_of(it), 10000))
	if notes.has(String(good_of(it))) and not _is_mine:
		return String(notes[String(good_of(it))])
	return ScreenWords.w("items.stall.dear" if bp >= 11500 else ("items.stall.cheap" if bp <= 8700 else "items.stall.fair"))


static func _count(things: Array) -> Dictionary:
	var n := {}
	for it: ItemModel in things:
		if good_of(it) != &"":
			n[good_of(it)] = int(n.get(good_of(it), 0)) + 1
	return n


func offer(give: Array[int], take: Array[ItemModel]) -> Dictionary:
	var sf := session.surfaces
	if give.any(func(i: int) -> bool: return thing(i) == null):
		return {"ok": false, "error": ScreenWords.w("items.stall.not_yours")}
	for it: ItemModel in take:
		if _gone.has(it):
			return {"ok": false, "error": String(_gone[it])}
	var out := _count(give.map(func(i: int) -> ItemModel: return thing(i)))
	var got_n := _count(take)
	var no := sf.closed_reason(market_id)
	var got := 0
	for g: StringName in out:
		got += sf.trade_total(slot, &"sell", g, int(out[g]), market_id)
		if sf.goods_of(slot, g) < int(out[g]):
			return {"ok": false, "error": ScreenWords.w("items.stall.not_yours")}
		if got_n.has(g) and no == "":
			no = ScreenWords.w("items.stall.both_ways", {"good": ValleySurfaces.display_name(g).to_lower()})
	var cost := 0
	for g: StringName in got_n:
		cost += sf.trade_total(slot, &"buy", g, int(got_n[g]), market_id)
		if _ready_of(g) < int(got_n[g]):
			return {"ok": false, "error": ScreenWords.w("items.stall.gone")}
	for it: ItemModel in take:
		if good_of(it) == &"":
			cost += paper_cp(it)
			if not it in stock:
				return {"ok": false, "error": ScreenWords.w("items.stall.gone")}
	var purse := session.purse.reconcile(slot)
	if no == "" and purse + got - cost < 0:
		no = ScreenWords.w("items.stall.short", {"money": VoiceWords.money(cost - got - purse)})
	if no == "" and got > left_today():
		no = ScreenWords.w("items.stall.thin", {"money": VoiceWords.money(left_today())})
	return {"ok": no == "" and not (give.is_empty() and take.is_empty()), "get_cp": got, "cost_cp": cost, "net_cp": got - cost, "out_cp": maxi(0, got - cost), "error": no}


## Everything on the counter changes hands in one turn of the command bus: what he sells first, so that its coin pays for what he takes.
func deal(give: Array[int], take: Array[ItemModel]) -> Dictionary:
	var r := offer(give, take)
	if not bool(r["ok"]):
		return r
	var sf := session.surfaces
	var c0 := sf.coin_of(slot)
	for row: Array in [[&"sell", _count(give.map(func(i: int) -> ItemModel: return thing(i)))], [&"buy", _count(take)]]:
		for g: StringName in row[1]:
			var order := {source = &"market", good = g, qty = int(row[1][g])}
			if market_id != &"":
				order["market"] = market_id
			sf.submit(slot, row[0], order)
	sf.flush()
	for it: ItemModel in take:
		if good_of(it) == &"" and buy_paper.is_valid():
			r["said"] = String(buy_paper.call(it.base_id.trim_prefix("paper.")))
	session.purse.reconcile(slot)
	r["net_cp"] = sf.coin_of(slot) - c0
	r["ok"] = int(r["net_cp"]) == int(r["get_cp"]) - int(r["cost_cp"])
	if not bool(r["ok"]):
		r["error"] = ScreenWords.w("items.stall.gone")
	elif sold.is_valid():
		for g: StringName in _count(take):
			sold.call(g, int(_count(take)[g]))
	if bool(r["ok"]) and traded.is_valid():
		for row: Array in [["sell", _count(give.map(func(i: int) -> ItemModel: return thing(i)))], ["buy", _count(take)]]:
			for g: StringName in row[1]:
				traded.call(String(row[0]), g, int(row[1][g]))
	_lay_out()
	return r
