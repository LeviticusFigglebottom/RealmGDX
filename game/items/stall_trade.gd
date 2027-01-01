extends ItemTrade
## The counter of a stall: raw goods by the measure, bought and sold at the market's own prices (ValleySurfaces: buy_price_for, sell_price_for)
## and through the market's own purse (submit). The window shows them as it shows things; here each measure has a stand-in of its own, which
## never enters the ledger and is never saved. With `boards` the same keeper's other wares lie there too (ItemTrade, a purse of its own), and his
## things may go against goods: one deal over both purses, all of it or none (CounterDeal).

const PREFIX := "good."
const MOST := 60                      # so many measures of one good lie ready; he comes back for more

var boards: ItemTrade = null          # his other wares, on the same counter (beside)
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
var traded: Callable = Callable()     # (op, good, n): told after each deal, buying and selling
var _mine := {}                       # stand-in id (below zero) -> ItemModel
var _next := -1


static func at(p_session: ValleySession, p_slot: int, goods: Array, p_seller := "", p_most_of := Callable(), p_market := &"") -> ItemTrade:
	var t: ItemTrade = new()
	t.session = p_session
	t.slot = p_slot
	t.keeper = "stall"
	t.place = p_session.active_settlement_id
	t.set(&"market_id", p_market)
	t.set(&"lays", goods.duplicate())
	t.set(&"seller", p_seller)
	t.set(&"most_of", p_most_of)
	t._lay_out()
	return t


## The same keeper's other wares come onto this counter.
func beside(p_boards: ItemTrade) -> void:
	boards = p_boards
	_lay_out()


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
	if boards != null:
		stock.append_array(boards.stock)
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


func kilos(it: ItemModel) -> float:
	if _is_thing(it):
		return boards.kilos(it)
	return 0.0                        # goods are carried by the measure and are no part of what the pack weighs


func heading() -> Dictionary:
	return {"title": called if called != "" else ScreenWords.w("items.stall.title", {"name": seller}) if seller != "" else ScreenWords.w("items.stall.title_bare"), "says": says if says != "" else ScreenWords.w("items.stall.says")}


func also() -> Array:
	return others


func thing(iid: int) -> ItemModel:
	return boards.thing(iid) if iid >= 0 and boards != null else _mine.get(iid)


## One of his other wares, or of the player's own things: not raw goods, not a paper.
func _is_thing(it: ItemModel) -> bool:
	return boards != null and it != null and good_of(it) == &"" and not it.base_id.begins_with("paper.")


func my_piles() -> Array:
	var by := {}
	for it: ItemModel in _mine.values():
		(by.get_or_add(it.base_id, []) as Array).append(it)
	return by.values() + (boards.my_piles() if boards != null else [])


func pile_key(it: ItemModel) -> String:
	if _is_thing(it):
		return boards.pile_key(it)
	return it.base_id


## What the next measure costs when `laid` of it lie on the counter already: each one moves the price a little.
func ask_next(it: ItemModel, laid := 0) -> int:
	if _is_thing(it):
		return boards.ask_next(it, laid)
	if good_of(it) == &"":
		return paper_cp(it)
	return session.surfaces.buy_price_for(slot, good_of(it), market_id, laid)


func ask(it: ItemModel) -> int:
	return ask_next(it)


func pays(it: ItemModel, more := 0) -> int:
	if _is_thing(it):
		return boards.pays(it, more)
	return session.surfaces.sell_price_for(slot, good_of(it), market_id, more)


func refuses(it: ItemModel, barter := false) -> String:
	if _is_thing(it):
		return boards.refuses(it, barter)
	return session.surfaces.closed_reason(market_id)


func withheld(it: ItemModel) -> String:
	return String(_gone.get(it, ""))


func refuses_short(it: ItemModel, barter := false) -> String:
	if _gone.has(it):
		return ScreenWords.w("items.stall.none_today")
	if _is_thing(it):
		return boards.refuses_short(it, barter)
	return ScreenWords.w("items.trade_window.no.shut") if refuses(it, barter) != "" else ""


func was_mine(it: ItemModel) -> bool:
	return _is_thing(it) and boards.was_mine(it)


## What he can still lay out for `it` today: goods come out of the market's purse, things out of his own.
func left_for(it: ItemModel) -> int:
	return boards.left_today() if _is_thing(it) else left_today()


## Nothing over the list: he speaks of his coin only when it does not reach for what lies on the counter (_says_short).
func purses() -> String:
	return ""


func _says_short(r: Dictionary) -> String:
	var of := String(r.get("short", ""))
	var has: int = boards.left_today() if of == "things" else left_today() + (r["rows"] as Array).reduce(func(n: int, row: Dictionary) -> int: return n + (int(row["cp"]) if bool(row["buying"]) else 0), 0)
	return ScreenWords.w("items.stall.short_%s%s" % [of, "" if has > 0 else "_none"], {"name": seller if seller != "" else ScreenWords.w("items.stall.keeper"), "money": VoiceWords.money(has)})


func left_today() -> int:
	return int(_market().get("merchant_coin", 0))


func past_purse(it: ItemModel) -> bool:
	if _is_thing(it):
		return boards.past_purse(it)
	return refuses(it, true) == "" and pays(it) > left_today()


func why(it: ItemModel, _is_mine: bool) -> String:
	if _is_thing(it):
		return boards.why(it, _is_mine)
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


## What lies on the counter, sorted for the two purses: {give, take: things; sell, buy: {good: n}; papers, papers_cp}.
func _sorted(give: Array[int], take: Array[ItemModel]) -> Dictionary:
	var g: Array[int] = []
	var t: Array[ItemModel] = []
	var out := {"papers": [], "papers_cp": 0}
	g.assign(give.filter(func(i: int) -> bool: return i >= 0))
	for it: ItemModel in take:
		if _is_thing(it):
			t.append(it)
		elif good_of(it) == &"":
			out["papers"].append(it)
			out["papers_cp"] += paper_cp(it)
	out.merge({"give": g, "take": t, "sell": _count(give.filter(func(i: int) -> bool: return i < 0).map(func(i: int) -> ItemModel: return _mine[i])), "buy": _count(take)})
	return out


func offer(give: Array[int], take: Array[ItemModel], _beside := 0) -> Dictionary:
	if give.any(func(i: int) -> bool: return thing(i) == null):
		return {"ok": false, "error": ScreenWords.w("items.stall.not_yours")}
	for it: ItemModel in take:
		if _gone.has(it):
			return {"ok": false, "error": String(_gone[it])}
		if not it in stock:
			return {"ok": false, "error": ScreenWords.w("items.stall.gone")}
	var on := _sorted(give, take)
	var r := CounterDeal.at(session, slot, boards, market_id).offer(on["give"], on["take"], on["sell"], on["buy"])
	if String(r.get("short", "")) != "":
		r["error"] = _says_short(r)
	var papers_cp := int(on["papers_cp"])
	if papers_cp > 0:
		var only: bool = (on["papers"] as Array).size() == give.size() + take.size()
		var short := papers_cp - int(r.get("net_cp", 0)) - session.purse.reconcile(slot)
		r["cost_cp"] = int(r.get("cost_cp", 0)) + papers_cp
		r["net_cp"] = int(r.get("net_cp", 0)) - papers_cp
		r["ok"] = only or bool(r["ok"])
		if short > 0 and String(r.get("error", "")) == "":
			r["ok"] = false
			r["error"] = ScreenWords.w("items.stall.short", {"money": VoiceWords.money(short)})
	return r


## Everything on the counter changes hands in one turn, or nothing does.
func deal(give: Array[int], take: Array[ItemModel]) -> Dictionary:
	var r := offer(give, take)
	if not bool(r["ok"]):
		return r
	var sf := session.surfaces
	var c0 := session.purse.reconcile(slot)
	var on := _sorted(give, take)
	if (on["papers"] as Array).size() < give.size() + take.size():
		var d := CounterDeal.at(session, slot, boards, market_id).strike(on["give"], on["take"], on["sell"], on["buy"])
		if not bool(d["ok"]):
			return d
	for it: ItemModel in on["papers"]:
		if buy_paper.is_valid():
			r["said"] = String(buy_paper.call(it.base_id.trim_prefix("paper.")))
	session.purse.reconcile(slot)
	r["net_cp"] = sf.coin_of(slot) - c0
	if traded.is_valid():
		for side: Array in [["sell", on["sell"]], ["buy", on["buy"]]]:
			for g: StringName in side[1]:
				traded.call(String(side[0]), g, int(side[1][g]))
	_lay_out()
	return r
