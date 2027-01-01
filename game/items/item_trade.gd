class_name ItemTrade
extends RefCounted
## Items lane: buying and selling things at a keeper's boards. Prices are GearCatalog.price_cp times the place's own price
## for worked metal (the Chronicle's market index); coin moves in the one purse (ValleySurfaces, then every mirror). What
## was sold off a board this week stays sold, and what the player sold stands there to be bought back: both live in the
## journey record, so they are saved with it.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SHOP_ASKS := 1.2
const SHOP_PAYS := 0.55
const MARK_KEY := "mark"      # craft_spec: whose mark a thing bears; sold cheap to be used, and nobody buys it on (lane N)
const FENCE_PAYS := 0.35
const PAYS_INDEX_MAX := 1.3        # dear as metal may be here, he pays no more than another town's smith asks (0.6 x SHOP_ASKS)
const KEEP_BOUGHT := 10
## Cloud W (COIN_FINDINGS 3): what a keeper of the boards has to spend in a day, by the size of the place. He bought without end what the dead
## had carried. The first thing of a day he takes whatever it costs, so a great find always sells, and curios and relics, of which there is one
## each, are no part of it; and each piece of one make lowers his
## price for the next that week (SAME_OFF, down to SAME_LEAST): his rack is full of daggers.
const DAY_PURSE := {"hamlet": 125, "town": 250, "city": 500}
const SAME_OFF := 0.1
const SAME_LEAST := 0.4

var session: ValleySession
var slot := 0
var keeper := "smith"
var place := 0
var stock: Array[ItemModel] = []          # what stands on the boards now
var _tags := {}                           # item instance -> {"n": plan index} | {"back": index}
var _key := ""
var who := ""
var owner_name := ""
var lies_here := Callable()
var _back_cp := {}                        # item id -> what he gave for it while this window stood open: he lets it go again for that


## `p_who`: one of several stalls of this market, by its keeper: the market's wares lie shared out among them (`p_lies_here`: (kind, index)
## -> bool), and each has a purse, a memory and a shelf of the player's things of his own. "": all of the market on one counter.
static func open(p_session: ValleySession, p_slot: int, p_keeper: String, p_place := 0, p_who := "", p_lies_here := Callable(), p_name := "") -> ItemTrade:
	var t := ItemTrade.new()
	t.session = p_session
	t.slot = p_slot
	t.keeper = p_keeper
	t.who = p_who
	t.lies_here = p_lies_here
	t.owner_name = p_name
	t.place = p_place if p_place != 0 else p_session.active_settlement_id
	t._lay_out()
	return t


func _week() -> int:
	return p_day() / ItemSources.DAYS


func p_day() -> int:
	return int(session.chronicle.call(&"get_tick")) / 1440 if session.chronicle != null else 0


func population() -> int:
	for s: Variant in session.chronicle.call(&"get_settlements"):
		if s is Dictionary and int((s as Dictionary).get("id", 0)) == place:
			return int((s as Dictionary).get("population", 100))
	return 100


## Worked metal's price here against its common price (1 = fair).
func index() -> float:
	for g: Dictionary in (session.price_board(place).get("goods", []) as Array):
		if String(g["theme_id"]) == ("tools_weapons" if keeper == "smith" else "cloth"):
			return clampf(float(g["index_ratio"]), 0.6, 2.0)
	return 1.0


## A relic is worth its silver and its name: what cloth fetches this week does not move it.
func _index_for(it: ItemModel, he_buys := false) -> float:
	if GearCatalog.kind(it) == &"curio":
		return 1.0
	return index() * (ValleyWeSeasons.paid_for(session, it, SHOP_ASKS, SHOP_PAYS) if he_buys else ValleyWeSeasons.worth_of(session, it))      # cloud WE: a cloak in winter


func _record() -> Dictionary:
	var shops: Dictionary = session.journey.get("shops", {}) if session.journey.get("shops") is Dictionary else {}
	session.journey["shops"] = shops
	for k: Variant in shops.keys():                # last week's boards are gone
		if int((shops[k] as Dictionary).get("week", -1)) != _week():
			shops.erase(k)
	if not shops.get(_key) is Dictionary:
		shops[_key] = {"week": _week(), "sold": [], "bought": []}
	return shops[_key]


## What this one keeper has bought and paid out. (A journey from when the market was one shop: what lay there is the first stall's he comes to.)
func _his() -> Dictionary:
	var rec := _record()
	if who == "":
		return rec
	var stalls: Dictionary = rec.get_or_add("stalls", {})
	if not stalls.get(who) is Dictionary:
		var old := stalls.is_empty()
		stalls[who] = {"bought": rec["bought"] if old else []}
		for k: String in ["paid", "makes"]:
			if old and rec.has(k):
				stalls[who][k] = rec[k]
				rec.erase(k)
		if old:
			rec["bought"] = []
	return stalls[who]


## By what goods a thing lies at a stall ("" none in particular).
static func shelf_of(it: ItemModel) -> String:
	if ItemSources.teaches(it.base_id):
		return "luxury"
	return String({&"weapon": "tools_weapons", &"shield": "tools_weapons", &"clothing": "cloth", &"armour": "cloth", &"food": "meat_fish"}.get(GearCatalog.kind(it), "timber"))


func _lay_out() -> void:
	_key = "%s|%s" % [RealmRng.to_hex64(place), keeper]
	stock.clear()
	_tags.clear()
	var ctx := GearMaker.context(session, place & 0x7FFFFFFF, {"hamlet": "middling", "town": "middling", "city": "rich"}[ItemSources.size_of(population())], _week())
	ctx["place"] = session.recorded_name(place)
	ctx["person"] = place & 0x7FFFFFFF
	var plan := ItemSources.shop_plan(keeper, place & 0x7FFFFFFF, _week(), session.world_seed, population(), String(ctx["biome"]), String(ctx["culture"]), float(ctx["lore"]))
	if keeper == "market":
		var hungry := not HungryNight.kinds_for(HungryNight.JK.overrides_of(session)).is_empty()
		for l: Array in [["torch", 3 if hungry else 2], ["lantern", 1]]:      # where the night is hungry no market is without them; a torch drowns in rain (cloud PR)
			if not plan.any(func(e: Dictionary) -> bool: return String(e["base"]) == String(l[0])):
				for i in int(l[1]):
					plan.append({"base": String(l[0]), "opts": {}, "salt": 900})
	var rec := _record()
	var gone := {}
	for n: Variant in rec["sold"]:
		gone[int(n)] = true
	for i in plan.size():
		if gone.has(i):
			continue
		var made := ItemSources.make_all([plan[i]], ledger().data, ctx)
		if not made.is_empty():
			if lies_here.is_valid() and not bool(lies_here.call(shelf_of(made[0]), i)):
				continue
			stock.append(made[0])
			_tags[made[0]] = {"n": i}
	var back: Array = _his()["bought"]
	for i in back.size():
		var r := ItemModel.from_dict(back[i])
		if bool(r["ok"]):
			stock.append(r["item"])
			_tags[r["item"]] = {"back": i}


func ledger() -> ItemLedger:
	return session.m9_world.item_ledger.keep_time(session.chronicle)


func ask(it: ItemModel) -> int:
	if _back_cp.has(it.item_id) and (_tags.get(it, {}) as Dictionary).has("back"):
		return int(_back_cp[it.item_id])
	return maxi(1, ceili(float(GearCatalog.price_cp(it)) * SHOP_ASKS * _index_for(it)))


## `more`: how many of its make lie on the counter before it.
func pays(it: ItemModel, more := 0) -> int:
	var st := _own_work(it)
	if st != "":
		return int(StationCraft.of(session).quote(session, slot, st, it).get("price", 1))
	var had := bought_alike(it) + more
	return maxi(1, floori(float(GearCatalog.price_cp(it)) * SHOP_PAYS * minf(_index_for(it, true), PAYS_INDEX_MAX) * maxf(SAME_LEAST, 1.0 - SAME_OFF * float(had))))


## Pieces of this make he has bought of the player this week.
func bought_alike(it: ItemModel) -> int:
	return int((_his().get("makes", {}) as Dictionary).get(it.base_id, 0))


## The craft station whose buyer takes `it`, for a piece the player made at one ("" for anything else): at the boards it
## fetches what that buyer pays, out of the same day's purse and count (they paid without end for what the forge took three
## of a day: test_w_no_money_loop NL5).
func _own_work(it: ItemModel) -> String:
	var w: Variant = it.craft_profile.get("w_station") if it.craft_profile is Dictionary else null
	return StationCraft.station_for_kind(String(it.template_kind)) if w is Dictionary else ""


## "" when this keeper would take it, else why not, in his words. `barter`: it lies on the counter with other things, and
## what he can lay out is reckoned for all of it together (offer).
## Why he will not have `it`, in a word or two for a line of a list ("" = he takes it); the whole sentence is refuses().
func refuses_short(it: ItemModel, barter := false) -> String:
	if refuses(it, barter) == "":
		return ""
	var why := "paid_out"
	if it.craft_spec.has(ValleyGear.LOAN_KEY):
		why = "lent"
	elif it.craft_spec.has(MARK_KEY):
		why = "marked"
	elif it.is_stolen():
		why = "stolen"
	elif keeper == "smith" and not GearCatalog.kind(it) in [&"weapon", &"shield", &"armour"]:
		why = "not_his_trade"
	elif TableRules.spoilt(ledger(), it, int(session.chronicle.call(&"get_tick"))):
		why = "spoilt"
	elif GearCatalog.kind(it) == &"curio" and _own_work(it) == "":
		why = "unknown"
	return ScreenWords.w("items.trade_window.no." + why)


func refuses(it: ItemModel, barter := false) -> String:
	if it.craft_spec.has(ValleyGear.LOAN_KEY):
		return "That is %s's. Give it back to him." % String(it.craft_spec[ValleyGear.LOAN_KEY])
	if it.craft_spec.has(MARK_KEY):
		return "That bears %s's mark. It was let go cheap to be used, not sold." % String(it.craft_spec[MARK_KEY])
	if it.is_stolen():
		return "That has another's mark on it. Take it away."
	var k := GearCatalog.kind(it)
	if keeper == "smith" and not k in [&"weapon", &"shield", &"armour"]:
		return "I deal in iron. Try the market."
	var st := _own_work(it)
	if TableRules.spoilt(ledger(), it, int(session.chronicle.call(&"get_tick"))):
		return TableRules.word("spoilt_sale")
	if st != "":
		var q := StationCraft.of(session).quote(session, slot, st, it)
		if int(q["sold_today"]) >= int(q["sales_cap"]) or int(q["price"]) > int(q["purse_left"]):
			return "I have paid out all I can for your work today. Bring it another morning."
	if k == &"curio" and GearCatalog.thing_row(it.base_id).is_empty():
		return "I would not know what to give you for it."
	if not barter and st == "" and k != &"curio" and _had_today() and paid_today() + pays(it) > day_purse():
		return "I have laid out all I can today. Bring it another morning."
	return ""


## Cloud W: of several stalls each has a third of it, and together they lay out no more than the one shop did. Else the day's purse of a
## town would have grown with its stalls, and what the dead had carried would sell without end again (COIN_FINDINGS 3).
const STALL_SHARE := 3
static var planted_full_purse := false      # tests: every stall with the whole market's purse


func day_purse() -> int:
	var whole := int(DAY_PURSE[ItemSources.size_of(population())])
	if who == "" or planted_full_purse:
		return whole
	return mini(ceili(float(whole) / STALL_SHARE), maxi(0, whole - _paid_by_others()))


## What the other stalls of this market have paid the player for finds today.
func _paid_by_others() -> int:
	var sum := 0
	var stalls: Dictionary = _record().get("stalls", {})
	for w: String in stalls:
		var p: Array = (stalls[w] as Dictionary).get("paid", [])
		if w != who and p.size() == 2 and int(p[0]) == _day():
			sum += int(p[1])
	return sum


## The first thing of a day sells whatever it costs (DAY_PURSE), once for the whole market and not at each of its stalls.
func _had_today() -> bool:
	return paid_today() > 0 or (who != "" and not planted_full_purse and _paid_by_others() > 0)


## What this keeper has paid the player for finds today.
func paid_today() -> int:
	var p: Array = _his().get("paid", [])
	return int(p[1]) if p.size() == 2 and int(p[0]) == _day() else 0


## What is left in this keeper's purse for the player's finds today.
func left_today() -> int:
	return maxi(0, day_purse() - paid_today())


## He would take `it`, but what he has left today does not reach for it: only against wares of his. (The first thing of a day he takes
## whatever it costs; work of his own hand and curios are paid out of another purse.)
func past_purse(it: ItemModel) -> bool:
	return _had_today() and _own_work(it) == "" and GearCatalog.kind(it) != &"curio" and refuses(it, true) == "" and pays(it) > left_today()


# what a window needs to know of a counter, so that a stall with raw goods can answer for itself (StallTrade)

## The player's own thing with this number on it.
func thing(iid: int) -> ItemModel:
	return PlayerGear.of(session, slot).item(iid)


## His pack, each heap of alike things as one list.
func my_piles() -> Array:
	var gear := PlayerGear.of(session, slot)
	return gear.stacks().map(func(st: Dictionary) -> Array: return (st["ids"] as Array).map(func(i: int) -> ItemModel: return gear.item(i)))


func pile_key(it: ItemModel) -> String:
	return PlayerGear.stack_key(it)


## What the next of a heap costs when `laid` of it lie on the counter already (things: the same for each).
func ask_next(it: ItemModel, _laid := 0) -> int:
	return ask(it)


## Why a thing of the keeper's that lies there cannot be had today ("": it can).
func withheld(_it: ItemModel) -> String:
	return ""


## What he can still lay out today for a thing like `it`, and what stands over the list about his coin.
func left_for(_it: ItemModel) -> int:
	return left_today()


func purses() -> String:
	return ScreenWords.w("items.trade_window.his_purse", {"money": VoiceWords.money(left_today())})


## What one of it weighs in his pack.
func kilos(it: ItemModel) -> float:
	return it.effective_weight_kg()


## With a bare counter the button buys or sells one of what he looks at.
func one_at_a_time() -> bool:
	return false


## {title, says}: what stands over the window, and what the keeper says first.
func heading() -> Dictionary:
	var row: Dictionary = ItemSources.doc()["keepers"][keeper]
	return row if owner_name == "" else row.merged({"title": ScreenWords.w("items.stall.title", {"name": owner_name})}, true)


## What else can be done at this counter: [{id, text, deal}], a button each; `deal`: it belongs beside the deal's own button.
func also() -> Array:
	return []


func _day() -> int:
	return int(session.chronicle.call(&"get_tick")) / 1440


func buy(it: ItemModel) -> Dictionary:
	if not _tags.has(it):
		return {"ok": false, "error": "It is no longer for sale."}
	var cost := ask(it)
	if session.purse.reconcile(slot) < cost:
		return {"ok": false, "error": "You have not the coin for it.", "why": "coin"}
	session.surfaces.credit_coin(slot, -cost)
	session.purse.adopt(slot)
	var tag: Dictionary = _tags[it]
	var rec := _his()
	var me := int(ledger().slot_state(slot).get("person_id", 0))
	it.owner_of_record = me
	it.holder_id = me
	it.record_event("traded", ledger().current_tick, ledger().current_year, me, "you", session.recorded_name(place), "Bought for %s" % VoiceWords.money(cost))
	var r := PlayerGear.of(session, slot).take_new(it)
	if tag.has("n"):
		(_record()["sold"] as Array).append(int(tag["n"]))
	else:
		(rec["bought"] as Array).remove_at(int(tag["back"]))
	_lay_out()
	return {"ok": true, "paid_cp": cost, "item_id": int(r.get("item_id", 0)), "in_hand": bool(r.get("in_hand", false))}


func sell(iid: int) -> Dictionary:
	var it := ledger().get_item(slot, iid)
	if it == null or ledger().is_away(slot, iid):
		return {"ok": false, "error": "You do not have it on you."}
	var no := refuses(it)
	if no != "":
		return {"ok": false, "error": no}
	var st := _own_work(it)
	if st != "":                 # sold on at once: it does not hang here to be bought back
		var r := StationCraft.of(session).sell_item(session, slot, st, iid)
		return {"ok": true, "got_cp": int(r["price_cp"])} if bool(r.get("ok", false)) else {"ok": false, "error": "I cannot take that today."}
	var got := pays(it)
	session.purse.reconcile(slot)
	ledger().remove_item(slot, iid)
	session.surfaces.credit_coin(slot, got)
	session.purse.adopt(slot)
	var rec := _his()
	if GearCatalog.kind(it) != &"curio":
		rec["paid"] = [_day(), paid_today() + got]
	var makes: Dictionary = rec.get("makes", {})
	makes[it.base_id] = int(makes.get(it.base_id, 0)) + 1
	rec["makes"] = makes
	it.owner_of_record = 0
	it.holder_id = 0
	(rec["bought"] as Array).append(it.to_save_dict())
	while (rec["bought"] as Array).size() > KEEP_BOUGHT:
		(rec["bought"] as Array).remove_at(0)
	_lay_out()
	return {"ok": true, "got_cp": got}


# ------------------------------------------------------------------------------------------ the counter: goods against goods

## What stands between the two piles: the player gives `give` (ledger ids), takes `take` (things of `stock`).
## {ok, get_cp, cost_cp, net_cp (> 0: he pays the player), out_cp (coin out of his day's purse), error}
## `beside`: what the raw goods of the same deal leave the player (CounterDeal). It helps him pay; the keeper's purse knows nothing of it.
func offer(give: Array[int], take: Array[ItemModel], beside := 0) -> Dictionary:
	var got := 0
	var own := 0                         # sold on at once by another purse (StationCraft)
	var curio := 0                       # no part of the day's purse
	var alike := {}
	var own_n := {}
	var loose := 0
	var no := ""
	for iid: int in give:
		var it := ledger().get_item(slot, iid)
		if it == null or ledger().is_away(slot, iid):
			return {"ok": false, "error": "You do not have it on you."}
		no = refuses(it, true) if no == "" else no
		var cp := pays(it, int(alike.get(it.base_id, 0)))
		alike[it.base_id] = int(alike.get(it.base_id, 0)) + 1
		got += cp
		var st := _own_work(it)
		if st != "":
			own += cp
			var row: Array = own_n.get_or_add(st, [0, 0])
			row[0] = int(row[0]) + 1
			row[1] = int(row[1]) + cp
			var q := StationCraft.of(session).quote(session, slot, st, it)
			if no == "" and (int(q["sold_today"]) + int(row[0]) > int(q["sales_cap"]) or int(row[1]) > int(q["purse_left"])):
				no = "I have paid out all I can for your work today. Bring it another morning."
		elif GearCatalog.kind(it) == &"curio":
			curio += cp
		else:
			loose += 1
	var cost := 0
	for it: ItemModel in take:
		if not _tags.has(it):
			return {"ok": false, "error": "It is no longer for sale."}
		cost += ask(it)
	var net := got - cost
	var out := maxi(0, net - own - curio)
	var purse := session.purse.reconcile(slot)
	var short := ""
	if no == "" and purse + net + beside < 0:
		no = "You are %s short." % VoiceWords.money(-(purse + net + beside))
	# (as over the counter one by one: the first thing of a day he takes whatever it costs)
	if no == "" and out > 0 and paid_today() + out > day_purse() and (_had_today() or loose > 1):
		no = "I can lay out %s more today. Take something of mine for the rest." % VoiceWords.money(left_today()) if left_today() > 0 else "I have laid out all I can today. Take something of mine for it."
		short = "things"
	return {"ok": no == "" and not (give.is_empty() and take.is_empty()), "get_cp": got, "cost_cp": cost, "net_cp": net, "out_cp": out, "error": no, "short": short}


## Hands over both piles and what coin is left between them, all of it or nothing.
func deal(give: Array[int], take: Array[ItemModel]) -> Dictionary:
	var r := offer(give, take)
	if not bool(r["ok"]):
		return r
	var led := ledger()
	var rec := _his()
	var coin := -int(r["cost_cp"])
	var sold: Array[ItemModel] = []
	var gave: Array[int] = []
	for iid: int in give:
		var it := led.get_item(slot, iid)
		var st := _own_work(it)
		if st != "":
			StationCraft.of(session).sell_item(session, slot, st, iid)
			continue
		gave.append(pays(it))
		coin += gave[-1]
		var makes: Dictionary = rec.get("makes", {})
		makes[it.base_id] = int(makes.get(it.base_id, 0)) + 1
		rec["makes"] = makes
		sold.append(it)
	session.purse.reconcile(slot)
	var me := int(led.slot_state(slot).get("person_id", 0))
	var back: Array[int] = []
	var back_sum := 0
	for it: ItemModel in take:
		var cost := ask(it)
		var tag: Dictionary = _tags[it]
		if tag.has("n"):
			(_record()["sold"] as Array).append(int(tag["n"]))
		else:
			back.append(int(tag["back"]))
			if _back_cp.has(it.item_id):          # taken back before he left: as if it had never been sold
				back_sum += cost if GearCatalog.kind(it) != &"curio" else 0
				_back_cp.erase(it.item_id)
				(rec["makes"] as Dictionary)[it.base_id] = maxi(0, int((rec["makes"] as Dictionary).get(it.base_id, 0)) - 1)
		it.owner_of_record = me
		it.holder_id = me
		it.record_event("traded", led.current_tick, led.current_year, me, "you", session.recorded_name(place), "Bought for %s" % VoiceWords.money(cost))
	back.sort()
	back.reverse()
	for i: int in back:
		(rec["bought"] as Array).remove_at(i)
	session.surfaces.credit_coin(slot, coin)
	session.purse.adopt(slot)
	rec["paid"] = [_day(), maxi(0, paid_today() + int(r["out_cp"]) - mini(back_sum, maxi(0, -int(r["net_cp"]))))]
	for i in sold.size():
		var it := sold[i]
		led.remove_item(slot, it.item_id)
		it.owner_of_record = 0
		it.holder_id = 0
		_back_cp[it.item_id] = gave[i]
		(rec["bought"] as Array).append(it.to_save_dict())
	while (rec["bought"] as Array).size() > maxi(KEEP_BOUGHT, _back_cp.size()):
		(rec["bought"] as Array).remove_at(0)
	var gear := PlayerGear.of(session, slot)
	for it: ItemModel in take:
		gear.take_new(it)
	_lay_out()
	return r


## Did the player sell him this one?
func was_mine(it: ItemModel) -> bool:
	return (_tags.get(it, {}) as Dictionary).has("back")


## In one line, why it costs what it costs. `mine`: the player offers it.
func why(it: ItemModel, mine: bool) -> String:
	if mine and _own_work(it) != "":
		return "Your own work. It goes for what such work fetches here."
	if not mine and _back_cp.has(it.item_id):
		return "You sold him this just now. He lets it go again for the same coin."
	var had := bought_alike(it)
	if mine and had > 0:
		return "You have sold %s like it here this week, so each brings less now." % VoiceWords.count(had, "piece")
	var st := String(it.condition.get("state", "sound"))
	if st in ["damaged", "broken"]:
		return "It is %s, and that takes most of its worth away." % ("broken" if st == "broken" else "badly worn")
	var dear := _index_for(it, mine)
	if dear >= 1.12:
		return "Such things are dear here this week."
	if dear <= 0.88:
		return "Such things are cheap here this week."
	return "He has to sell it on, so he gives about half its worth." if mine else "Its fair worth, and a fifth for the keeper."
