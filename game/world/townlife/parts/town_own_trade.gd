class_name TownOwnTrade
extends RefCounted
## Cloud W: what makes an owned business (TownOwn) part of the town's one economy. The rules are pure; the few world
## readers at the end take the valley.
##   Custom    the week's custom follows the town: fewer people buy less (Chronicle population against the day it was
##             bought), dear goods on the town's board thin it (people hold their coin),
##             dear against the day he came: some goods stand high in any year.
##   Shelves   goods from the owner's pack lie in a storeroom that is an ItemLedger AWAY container (a move, not a
##             copy). Each week the counter sells from it what it would else have bought in, at the price the town's
##             stalls pay a seller; never more than the custom takes.
##   Bound     everything a slot owns in one town takes at most trade.town_cap[wealth] a week, whatever it owns.
##   Lease     a keeper lets the shop to somebody they hardly know: some weeks' rent down, then rent out of the till;
##             rent missed lease.late_max weeks running and they take it back.
##   Neglect   nobody looks at the books: the hands slacken, thieves find a full till, at last the frontage is let to
##             somebody else, with what lies in it.
##   Selling   to a buyer, after resale.min_weeks, for less than was paid.
## Tunables: the theme's towns/own.json (trade, lease, resale, neglect). Entry fields, all optional in an old save:
##   town_id, pop0, dear0 (the board's mean multiplier when he came; 0 = not read yet), rent, rent_from, late (weeks), seen (week the owner last looked), stall [x, z, yaw]

const BP := 10000
const K_ROB := 0x0A50
const STORE_PREFIX := "own_shop:"
const STALL_PROP := "wise_bench"
const STALL_NODE := "OwnStall"


static func _c(section: String, key: String, dflt: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	return TownOwn.cfg(section).get(key, dflt)


# ------------------------------------------------------------------ the record

static func normalize(e: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	for k: String in ["town_id", "pop0", "rent", "rent_from", "late", "dear0"]:
		e[k] = int(e.get(k, 0))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd normalize:36")
	e["seen"] = int(e.get("seen", e.get("week", 0)))      # an older save starts its count now
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd normalize:37")
	var st: Array = []
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd normalize:38")
	for x: Variant in (e.get("stall", []) as Array):
		st.append(float(x))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd normalize:40")
	e["stall"] = st


## The part of week `wn` the owner had the shop: the first week runs from the day it was bought.
static func part_of_week(e: Dictionary, wn: int) -> float:
	var zzt := Time.get_ticks_usec()
	var days := maxi(1, int(TownOwn.cfg("week").get("days", 7)))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd part_of_week:46")
	var since := int(e.get("since", 0))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd part_of_week:47")
	return float(days - posmod(since, days)) / float(days) if TownOwn.week_of(since) == wn else 1.0


# ------------------------------------------------------------------ the week

## The town's own say in a week's custom (bp). ctx: people_bp (people now against then), dear_bp (the goods the
## kind buys, on the town's board: now against then). A ctx without them is a plain week.
static func custom_bp(ctx: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var pb: Array = _c("trade", "people_band", [4000, 12000]) as Array
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd custom_bp:56")
	var db: Array = _c("trade", "dear_band", [5500, 11000]) as Array
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd custom_bp:57")
	var people := clampi(int(ctx.get("people_bp", BP)), int(pb[0]), int(pb[1]))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd custom_bp:58")
	var dear := clampi(BP - ((int(ctx.get("dear_bp", BP)) - BP) * int(_c("trade", "dear_share_bp", 2500))) / BP, int(db[0]), int(db[1]))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd custom_bp:59")
	return (people * dear) / BP


static func away_weeks(e: Dictionary, week: int) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(0, week - int(e.get("seen", week)))


## Hands nobody looks after sell less (bp); only where neglect counts (ctx.hazards, the walked world).
static func slack_bp(e: Dictionary, week: int, ctx: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	if not bool(ctx.get("hazards", false)) or away_weeks(e, week) <= int(_c("neglect", "slack_after", 3)):
		return BP
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd slack_bp:70")
	return int(_c("neglect", "slack_bp", 7000))


## What the town still has to spend with this owner in `week`, of trade.town_cap[wealth].
static func room(e: Dictionary, week: int, ctx: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	if not (ctx.get("spent") is Dictionary):
		return 1 << 30
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd room:77")
	var cap := TownOwn._arr_i(_c("trade", "town_cap", []), int(e.get("wealth", 1)), 240)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd room:78")
	return maxi(0, cap - int((ctx["spent"] as Dictionary).get(week, 0)))


## What the counter sells out of the storeroom in a week that buys in goods for `cost` copper, at most `left` copper:
## {sold {good: n}, cp}. ctx.goods {good: n}, ctx.prices {good: what the town pays a seller}. The dearest first.
static func from_store(ctx: Dictionary, cost: int, left: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var goods: Dictionary = ctx.get("goods", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd from_store:85")
	var prices: Dictionary = ctx.get("prices", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd from_store:86")
	var ids: Array = goods.keys().filter(func(g: Variant) -> bool: return int(goods[g]) > 0 and int(prices.get(g, 0)) > 0)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd from_store:87")
	ids.sort_custom(func(a: Variant, b: Variant) -> bool:
		return String(a) < String(b) if int(prices[a]) == int(prices[b]) else int(prices[a]) > int(prices[b]))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd from_store:89")
	var budget := mini(cost, left)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd from_store:90")
	var sold: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd from_store:91")
	var cp := 0
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd from_store:92")
	for g: Variant in ids:
		var n := mini(int(goods[g]), (budget - cp) / int(prices[g]))
		if n > 0:
			sold[String(g)] = n
			cp += n * int(prices[g])
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd from_store:97")
	return {"sold": sold, "cp": cp}


static func rent_due(e: Dictionary, week: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(e.get("rent", 0)) if week >= int(e.get("rent_from", 0)) else 0


## What a thief takes out of `till` this week: the fuller it is, and the longer since the owner came by, the likelier.
static func robbed(e: Dictionary, till: int, week: int, ctx: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var nc := TownOwn.cfg("neglect")
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd robbed:107")
	if not bool(ctx.get("hazards", false)) or till < int(nc.get("rob_min_till", 150)):
		return 0
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd robbed:109")
	var p := float(nc.get("rob_p_per_100", 0.02)) * float(till) / 100.0
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd robbed:110")
	if away_weeks(e, week) > int(nc.get("slack_after", 3)):
		p *= float(nc.get("rob_away_mult", 2.0))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd robbed:112")
	for c: Variant in (ctx.get("crises", []) as Array):
		if String(c) in (nc.get("rob_crises", []) as Array):
			p *= float(nc.get("rob_crisis_mult", 1.5))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd robbed:115")
	p = minf(p, float(nc.get("rob_p_max", 0.35)))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd robbed:116")
	var ent := TownOwn._ent(int(ctx.get("slot", 0)), String(e.get("bid", "")))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd robbed:117")
	if RealmRng.draw_f01(int(ctx.get("seed", 1)), ent, RealmRng.STREAM_TWN_ACT, K_ROB, week) >= p:
		return 0
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd robbed:119")
	return (till * int(nc.get("rob_bp", 5000))) / BP


## After week `week` was settled: "" or why the shop is no longer his: "rent" | "neglect".
static func lost(e: Dictionary, week: int, ctx: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if int(e.get("rent", 0)) > 0 and int(e.get("late", 0)) >= int(_c("lease", "late_max", 3)):
		return "rent"
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd lost:126")
	if bool(ctx.get("hazards", false)) and away_weeks(e, week) >= int(_c("neglect", "lost_after", 12)):
		return "neglect"
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd lost:128")
	return ""


# ------------------------------------------------------------------ leasing and selling

static func lease_ok(st: Dictionary, why: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return why != "" or int(st.get("friend", 0)) >= int(_c("lease", "friend", 8))


static func rent_of(price: int) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, (price * int(_c("lease", "rent_bp", 220))) / BP)


static func down_of(price: int) -> int:
	var zzt := Time.get_ticks_usec()
	return rent_of(price) * maxi(1, int(_c("lease", "down_weeks", 4)))


## Taking `biz` on lease (its price is `price`): {ok, paid}. The keeper stays on, as after a sale.
static func lease(rec: Dictionary, seed: int, slot: int, biz: Dictionary, money: int, price: int, day: int, rival_biz: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := TownOwn.buy(rec, seed, slot, biz, money, down_of(price), day, rival_biz)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd lease:148")
	if bool(r["ok"]):
		var e := TownOwn.entry(rec, String(biz["bid"]))
		e["rent"] = rent_of(price)
		e["rent_from"] = int(e["week"]) + maxi(1, int(_c("lease", "down_weeks", 4)))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd lease:152")
	return r


## What a buyer gives now: a share of the lesser of what was paid and what such a business costs today, less when its
## last week lost money. 0: a leased shop, or nobody asks yet (resale.min_weeks). `now_price`: 0 when there is none.
static func resale(e: Dictionary, now_price: int, week: int) -> int:
	var zzt := Time.get_ticks_usec()
	if int(e.get("rent", 0)) > 0 or week - TownOwn.week_of(int(e.get("since", 0))) < int(_c("resale", "min_weeks", 4)):
		return 0
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd resale:160")
	var base := int(e.get("paid", 0))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd resale:161")
	if now_price > 0:
		base = mini(base, now_price)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd resale:163")
	var led: Array = e.get("ledger", []) as Array
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd resale:164")
	var bad := not led.is_empty() and int((led.back() as Dictionary).get("net", 0)) < 0
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd resale:165")
	return maxi(int(e.get("offer", 0)), (base * int(_c("resale", "bad_bp" if bad else "bp", 7500))) / BP)


# ------------------------------------------------------------------ in the world

static func _int_of(o: Object, key: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	var v: Variant = o.get(key) if o != null else null
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd _int_of:172")
	return int(v) if v is int or v is float else 0


## The Chronicle settlement `e` stands in. The walked town is the one he stood in when he bought: the valley's board
## follows him when he travels, the shop does not.
static func town_id(s: Object, e: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	if int(e.get("town_id", 0)) == 0:
		var sid := String(e.get("sid", ""))
		e["town_id"] = _int_of(s, &"active_settlement_id") if sid == TownLife.VALLEY_SID else maxi(0, int(sid.trim_prefix("s")))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd town_id:181")
	return int(e["town_id"])


static func people_of(s: Object, sid: int) -> int:
	var zzt := Time.get_ticks_usec()
	if s == null or sid == 0 or not s.has_method(&"_settlement_record_by_id"):
		return 0
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd people_of:187")
	return int((s.call(&"_settlement_record_by_id", sid) as Dictionary).get("population", 0))


## Notes the town `e` stands in and its people on the day he came to it, once.
static func bind(lv: Node, e: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd bind:193")
	if int(e.get("town_id", 0)) <= 0 or int(e.get("pop0", 0)) <= 0:
		e["pop0"] = people_of(s, town_id(s, e))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd bind:195")
	if int(e.get("dear0", 0)) <= 0:
		e["dear0"] = dear_of(town_prices(s, e, buys(e)))


## {good: {pay (what the town's stalls pay a seller), bp (its board multiplier)}} for `goods` in `e`'s town. Where the
## player stands it is the market itself, with its glut and its siege; elsewhere the Chronicle's board.
static func town_prices(s: Object, e: Dictionary, goods: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd town_prices:203")
	var sf: Object = s.get(&"surfaces") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd town_prices:204")
	var sid := town_id(s, e)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd town_prices:205")
	if sf != null and sf.has_method(&"sell_price") and sid == _int_of(s, &"active_settlement_id"):
		var mk: Variant = sf.get(&"market")
		var mult: Dictionary = (mk as Dictionary).get("price_mult_bp", {}) if mk is Dictionary else {}
		for g: Variant in goods:
			out[String(g)] = {"pay": int(sf.call(&"sell_price", StringName(String(g)))), "bp": int(mult.get(StringName(String(g)), BP))}
	elif s != null and sid != 0 and s.has_method(&"price_board"):
		for r_v: Variant in ((s.call(&"price_board", sid) as Dictionary).get("goods", []) as Array):
			var r: Dictionary = r_v
			if String(r.get("theme_id", "")) in goods:
				out[String(r["theme_id"])] = {"pay": int(r.get("shop_sell_cp", 0)), "bp": roundi(float(r.get("index_ratio", 1.0)) * BP)}
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd town_prices:215")
	return out


## The mean board multiplier (bp) over `tp`; 0 when the town has no board.
static func dear_of(tp: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var sum := 0
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd dear_of:221")
	for g: String in tp:
		sum += int((tp[g] as Dictionary)["bp"])
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd dear_of:223")
	return maxi(1, sum / tp.size()) if not tp.is_empty() else 0


## Fills `ctx` with the town as it stands: its people, its prices, the storeroom.
static func fill_ctx(lv: Node, slot: int, e: Dictionary, ctx: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd fill_ctx:229")
	ctx["hazards"] = true
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd fill_ctx:230")
	bind(lv, e)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd fill_ctx:231")
	var pop := people_of(s, town_id(s, e))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd fill_ctx:232")
	if pop > 0 and int(e["pop0"]) > 0:
		ctx["people_bp"] = (pop * BP) / int(e["pop0"])
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd fill_ctx:234")
	var goods := buys(e)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd fill_ctx:235")
	var tp := town_prices(s, e, goods)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd fill_ctx:236")
	var prices: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd fill_ctx:237")
	for g: String in tp:
		prices[g] = int((tp[g] as Dictionary)["pay"])
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd fill_ctx:239")
	if int(e.get("dear0", 0)) > 0 and not tp.is_empty():
		ctx["dear_bp"] = (dear_of(tp) * BP) / int(e["dear0"])
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd fill_ctx:241")
	ctx["prices"] = prices
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd fill_ctx:242")
	ctx["goods"] = store_view(lv, slot, String(e.get("bid", "")))


static func buys(e: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	return TownCatalog.kind(String(e.get("kind", ""))).get("buys", []) as Array


static func ledger_of(lv: Node, slot: int) -> ItemLedger:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd ledger_of:251")
	var m9: Variant = s.get(&"m9_world") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd ledger_of:252")
	var led: Variant = (m9 as Object).get(&"item_ledger") if m9 is Object else null
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd ledger_of:253")
	return led as ItemLedger if led is ItemLedger and (led as ItemLedger).is_slot_active(slot) else null


static func store_view(lv: Node, slot: int, bid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var led := ledger_of(lv, slot)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd store_view:258")
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd store_view:259")
	if led != null:
		for r: Dictionary in led.goods_rows(slot, STORE_PREFIX + bid):
			out[String(r["id"])] = int(out.get(String(r["id"]), 0)) + int(r["count"])
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd store_view:262")
	return out


static func store_total(lv: Node, slot: int, bid: String) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd store_total:267")
	for v: Variant in store_view(lv, slot, bid).values():
		n += int(v)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd store_total:269")
	return n


static func _purse(lv: Node, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var p: Variant = (lv.get(&"session") as Object).get(&"purse")  # theme-lint: ok (the one purse's field name)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd _purse:274")
	if p is Object and p != null:
		(p as Object).call(&"reconcile", slot)


## Moves up to `n` honest `good` from the pack onto the shelves (`put`) or back. Returns how many moved.
static func move(lv: Node, slot: int, bid: String, good: String, n: int, put: bool) -> int:
	var zzt := Time.get_ticks_usec()
	var led := ledger_of(lv, slot)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd move:281")
	if led == null or n <= 0:
		return 0
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd move:283")
	var cid := STORE_PREFIX + bid
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd move:284")
	led.ensure_away(slot, cid, {"kind": "own_shop", "bid": bid})
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd move:285")
	if put:
		n = mini(n, int(_c("trade", "store_max", 40)) - store_total(lv, slot, bid))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd move:287")
	_purse(lv, slot)      # the pack as the purse knows it first, then the move, then the purse follows
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd move:288")
	var moved := led.put_goods_rows(slot, led.take_goods(slot, good, n, "" if put else cid, 0 if put else -1), cid if put else "")
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd move:289")
	_purse(lv, slot)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd move:290")
	return moved


## `sold` leaves the storeroom for good: customers carried it out.
static func take_sold(lv: Node, slot: int, bid: String, sold: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var led := ledger_of(lv, slot)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd take_sold:296")
	if led != null:
		for g: Variant in sold:
			led.take_goods(slot, String(g), int(sold[g]), STORE_PREFIX + bid)


## Everything in the storeroom: into the pack (`keep`), or gone with the shop.
static func empty_store(lv: Node, slot: int, bid: String, keep: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var have := store_view(lv, slot, bid)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd empty_store:304")
	if keep:
		for g: String in have:
			move(lv, slot, bid, g, int(have[g]), false)
	else:
		take_sold(lv, slot, bid, have)


# ------------------------------------------------------------------ the stall that can be seen

## Where a founded shop's stall may stand near `want` in the walked town (off the roads, the seats, the watch's rounds):
## {use, stall [x, z, yaw]}, {} when the world has no such ground (or no world).
static func stall_site(lv: Node, want: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var gp := lv.get_node_or_null(NodePath(ValleyGroundedProps.NODE_NAME)) as ValleyGroundedProps
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd stall_site:317")
	if gp == null or gp.world == null:
		return {}
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd stall_site:319")
	var r := gp._place({"id": STALL_PROP, "kind": "own", "mech": "own", "prop": "", "want": Vector2(want.x, want.z),
		"search": float(TownOwn.cfg("found").get("stall_search_m", 14.0)), "face": "road", "road_min": 0.4})
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd stall_site:321")
	if r.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd stall_site:323")
	var p: Vector3 = r["pos"]
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd stall_site:324")
	return {"use": r["use"], "stall": [p.x, p.z, float(r["yaw"])]}


## Stands (or takes down) the walked town's own stall, so it is there after a load, a journey or a rebuilt ground.
static func show_stall(lv: Node, owned: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var gp := lv.get_node_or_null(NodePath(ValleyGroundedProps.NODE_NAME)) as ValleyGroundedProps
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd show_stall:330")
	if gp == null or gp.world == null:
		return
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd show_stall:332")
	var at: Array = []
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd show_stall:333")
	for e: Dictionary in owned.values():
		if String(e.get("sid", "")) == TownLife.VALLEY_SID and (e.get("stall", []) as Array).size() == 3:
			at = e["stall"]
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd show_stall:336")
	var body := gp.get_node_or_null(NodePath(STALL_NODE + "Body"))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd show_stall:337")
	if at.is_empty() == (body == null):
		return
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd show_stall:339")
	if body != null:
		for nm: String in [STALL_NODE + "Body", STALL_NODE]:
			var n := gp.get_node_or_null(NodePath(nm))
			if n != null:
				gp.remove_child(n)
				n.queue_free()
		return
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd show_stall:346")
	var xf := Transform3D(Basis(Vector3.UP, float(at[2])), Vector3(float(at[0]), gp.world.terrain_y_at(float(at[0]), float(at[1])), float(at[1])))
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd show_stall:347")
	gp._make_body(STALL_NODE + "Body", STALL_PROP, xf)
	zzt = LoadTrace.zz(zzt, "town_own_trade.gd show_stall:348")
	if gp.visuals:
		gp._make_node(STALL_NODE, STALL_PROP, xf)
