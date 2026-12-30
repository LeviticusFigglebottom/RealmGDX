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
##   Pitch     a stall on the square let by the week (own.json `pitch`): little down, a part of a shop's custom, a hired hand behind it;
##             its rent is a lease's, and goes to another sooner.
##   Neglect   nobody looks at the books: the hands slacken, thieves find a full till, at last the frontage is let to
##             somebody else, with what lies in it.
##   Selling   to a buyer, after resale.min_weeks, for less than was paid.
## Tunables: the theme's towns/own.json (trade, lease, resale, neglect). Entry fields, all optional in an old save:
##   town_id, pop0, dear0 (the board's mean multiplier when he came; 0 = not read yet), rent, rent_from, late (weeks), seen (week the owner last looked), stall [x, z, yaw], pitch (a stall by the week)

const BP := 10000
const K_ROB := 0x0A50
const STORE_PREFIX := "own_shop:"
const STALL_PROP := "wise_bench"
const STALL_NODE := "OwnStall"
const SAY := "guild"                   # theme-lint: ok (an entry's key in the save: what the halls of the town make of a stall's rent)


static func _c(section: String, key: String, dflt: Variant) -> Variant:
	return TownOwn.cfg(section).get(key, dflt)


# ------------------------------------------------------------------ the record

static func normalize(e: Dictionary) -> void:
	for k: String in ["town_id", "pop0", "rent", "rent_from", "late", "dear0"]:
		e[k] = int(e.get(k, 0))
	e["seen"] = int(e.get("seen", e.get("week", 0)))      # an older save starts its count now
	if bool(e.get("pitch", false)):
		e["pitch"] = true
		e[SAY] = int(e.get(SAY, 0))
	var st: Array = []
	for x: Variant in (e.get("stall", []) as Array):
		st.append(float(x))
	e["stall"] = st


## The part of week `wn` the owner had the shop: the first week runs from the day it was bought.
static func part_of_week(e: Dictionary, wn: int) -> float:
	var days := maxi(1, int(TownOwn.cfg("week").get("days", 7)))
	var since := int(e.get("since", 0))
	return float(days - posmod(since, days)) / float(days) if TownOwn.week_of(since) == wn else 1.0


# ------------------------------------------------------------------ the week

## The town's own say in a week's custom (bp). ctx: people_bp (people now against then), dear_bp (the goods the
## kind buys, on the town's board: now against then). A ctx without them is a plain week.
static func custom_bp(ctx: Dictionary) -> int:
	var pb: Array = _c("trade", "people_band", [4000, 12000]) as Array
	var db: Array = _c("trade", "dear_band", [5500, 11000]) as Array
	var people := clampi(int(ctx.get("people_bp", BP)), int(pb[0]), int(pb[1]))
	var dear := clampi(BP - ((int(ctx.get("dear_bp", BP)) - BP) * int(_c("trade", "dear_share_bp", 2500))) / BP, int(db[0]), int(db[1]))
	return (people * dear) / BP


static func away_weeks(e: Dictionary, week: int) -> int:
	return maxi(0, week - int(e.get("seen", week)))


## Hands nobody looks after sell less (bp); only where neglect counts (ctx.hazards, the walked world).
static func slack_bp(e: Dictionary, week: int, ctx: Dictionary) -> int:
	if not bool(ctx.get("hazards", false)) or away_weeks(e, week) <= int(_c("neglect", "slack_after", 3)):
		return BP
	return int(_c("neglect", "slack_bp", 7000))


## What the town still has to spend with this owner in `week`, of trade.town_cap[wealth].
static func room(e: Dictionary, week: int, ctx: Dictionary) -> int:
	if not (ctx.get("spent") is Dictionary):
		return 1 << 30
	var cap := TownOwn._arr_i(_c("trade", "town_cap", []), int(e.get("wealth", 1)), 240)
	return maxi(0, cap - int((ctx["spent"] as Dictionary).get(week, 0)))


## What the counter sells out of the storeroom in a week that buys in goods for `cost` copper, at most `left` copper:
## {sold {good: n}, cp}. ctx.goods {good: n}, ctx.prices {good: what the town pays a seller}. The dearest first.
static func from_store(ctx: Dictionary, cost: int, left: int) -> Dictionary:
	var goods: Dictionary = ctx.get("goods", {}) as Dictionary
	var prices: Dictionary = ctx.get("prices", {}) as Dictionary
	var ids: Array = goods.keys().filter(func(g: Variant) -> bool: return int(goods[g]) > 0 and int(prices.get(g, 0)) > 0)
	ids.sort_custom(func(a: Variant, b: Variant) -> bool:
		return String(a) < String(b) if int(prices[a]) == int(prices[b]) else int(prices[a]) > int(prices[b]))
	var budget := mini(cost, left)
	var sold: Dictionary = {}
	var cp := 0
	for g: Variant in ids:
		var n := mini(int(goods[g]), (budget - cp) / int(prices[g]))
		if n > 0:
			sold[String(g)] = n
			cp += n * int(prices[g])
	return {"sold": sold, "cp": cp}


static func rent_due(e: Dictionary, week: int) -> int:
	return int(e.get("rent", 0)) if week >= int(e.get("rent_from", 0)) else 0


## What a thief takes out of `till` this week: the fuller it is, and the longer since the owner came by, the likelier.
static func robbed(e: Dictionary, till: int, week: int, ctx: Dictionary) -> int:
	var nc := TownOwn.cfg("neglect")
	if not bool(ctx.get("hazards", false)) or till < int(nc.get("rob_min_till", 150)):
		return 0
	var p := float(nc.get("rob_p_per_100", 0.02)) * float(till) / 100.0
	if away_weeks(e, week) > int(nc.get("slack_after", 3)):
		p *= float(nc.get("rob_away_mult", 2.0))
	for c: Variant in (ctx.get("crises", []) as Array):
		if String(c) in (nc.get("rob_crises", []) as Array):
			p *= float(nc.get("rob_crisis_mult", 1.5))
	p = minf(p, float(nc.get("rob_p_max", 0.35)))
	var ent := TownOwn._ent(int(ctx.get("slot", 0)), String(e.get("bid", "")))
	if RealmRng.draw_f01(int(ctx.get("seed", 1)), ent, RealmRng.STREAM_TWN_ACT, K_ROB, week) >= p:
		return 0
	return (till * int(nc.get("rob_bp", 5000))) / BP


## After week `week` was settled: "" or why the shop is no longer his: "rent" | "neglect".
static func lost(e: Dictionary, week: int, ctx: Dictionary) -> String:
	if int(e.get("rent", 0)) > 0 and int(e.get("late", 0)) >= int(_c("pitch" if is_pitch(e) else "lease", "late_max", 3)):
		return "pitch" if is_pitch(e) else "rent"
	if bool(ctx.get("hazards", false)) and away_weeks(e, week) >= int(_c("neglect", "lost_after", 12)):
		return "neglect"
	return ""


# ------------------------------------------------------------------ a stall by the week

static func is_pitch(e: Dictionary) -> bool:
	return bool(e.get("pitch", false))


## What a week on the square costs in a town of `wealth`: {rent, weeks, down}. `guild_bp`: what the guild of its trade makes of it
## (TownGuild.pitch_bp).
static func pitch_terms(wealth: int, guild_bp := 0) -> Dictionary:
	var rent := maxi(1, roundi(float(TownOwn._arr_i(_c("pitch", "rent_by_wealth", []), clampi(wealth, 0, 3), 20)) * float(BP + guild_bp) / float(BP)))
	var weeks := maxi(1, int(_c("pitch", "down_weeks", 2)))
	return {"rent": rent, "weeks": weeks, "down": rent * weeks}


static func pitch_kinds(town: Dictionary) -> Array[String]:
	var may := TownOwn.found_kinds(town)
	var out: Array[String] = []
	for k: Variant in (_c("pitch", "kinds", []) as Array):
		if String(k) in may:
			out.append(String(k))
	return out


## The slot's stall by the week in the town `sid`, "" when it has none.
static func pitch_in(rec: Dictionary, sid: String) -> String:
	for bid: String in (rec.get("owned", {}) as Dictionary):
		var e: Dictionary = rec["owned"][bid]
		if is_pitch(e) and String(e.get("sid", "")) == sid:
			return bid
	return ""


## Takes the place `fbiz` (TownOwn.founded_biz) for `terms`: {ok, paid, why}.
static func take_pitch(rec: Dictionary, seed: int, slot: int, town: Dictionary, fbiz: Dictionary, money: int, day: int, rival_biz: Dictionary = {}, guild_bp := 0) -> Dictionary:
	if not (String(fbiz.get("kind", "")) in pitch_kinds(town)):
		return {"ok": false, "paid": 0, "why": "kind"}
	if pitch_in(rec, String(fbiz.get("sid", ""))) != "":
		return {"ok": false, "paid": 0, "why": "owned"}
	var terms := pitch_terms(int(fbiz.get("wealth", 1)), guild_bp)
	var r := TownOwn.found(rec, seed, slot, town, fbiz, money, int(terms["down"]), day, rival_biz)
	if bool(r["ok"]):
		var e := TownOwn.entry(rec, String(fbiz["bid"]))
		e["pitch"] = true
		e["rent"] = int(terms["rent"])
		e["rent_from"] = int(e["week"]) + int(terms["weeks"])
		e[SAY] = guild_bp
	return r


## The guild thinks otherwise of him than when the rent was last set: {was, now} after the change, {} when nothing moves. A stall
## from before the guilds asked has no `guild`: it was let at the plain rent.
static func rerate(e: Dictionary, guild_bp: int) -> Dictionary:
	if not is_pitch(e) or int(e.get(SAY, 0)) == guild_bp:
		return {}
	var was := int(e.get("rent", 0))
	e[SAY] = guild_bp
	e["rent"] = int(pitch_terms(int(e.get("wealth", 1)), guild_bp)["rent"])
	return {"was": was, "now": int(e["rent"])}


## Where it stands on the square of the country's place `rec`: [x, z, yaw] (the customers' side looks to the middle), [] without room.
static func pitch_spot(rec: Dictionary) -> Array:
	var carts := int(RoadDays.doc().get("stands", 2))
	var free := RoadDays.spots(rec, carts + 1)
	if free.size() <= carts:
		return []
	var at: Vector2 = free[carts]
	var to: Vector2 = (rec["pos"] as Vector2) - at
	return [at.x, at.y, atan2(to.x, to.y)]


# ------------------------------------------------------------------ leasing and selling

static func lease_ok(st: Dictionary, why: String) -> bool:
	return why != "" or int(st.get("friend", 0)) >= int(_c("lease", "friend", 8))


static func rent_of(price: int) -> int:
	return maxi(1, (price * int(_c("lease", "rent_bp", 220))) / BP)


static func down_of(price: int) -> int:
	return rent_of(price) * maxi(1, int(_c("lease", "down_weeks", 4)))


## Taking `biz` on lease (its price is `price`): {ok, paid}. The keeper stays on, as after a sale.
static func lease(rec: Dictionary, seed: int, slot: int, biz: Dictionary, money: int, price: int, day: int, rival_biz: Dictionary = {}) -> Dictionary:
	var r := TownOwn.buy(rec, seed, slot, biz, money, down_of(price), day, rival_biz)
	if bool(r["ok"]):
		var e := TownOwn.entry(rec, String(biz["bid"]))
		e["rent"] = rent_of(price)
		e["rent_from"] = int(e["week"]) + maxi(1, int(_c("lease", "down_weeks", 4)))
	return r


## What a buyer gives now: a share of the lesser of what was paid and what such a business costs today, less when its
## last week lost money. 0: a leased shop, or nobody asks yet (resale.min_weeks). `now_price`: 0 when there is none.
static func resale(e: Dictionary, now_price: int, week: int) -> int:
	if int(e.get("rent", 0)) > 0 or week - TownOwn.week_of(int(e.get("since", 0))) < int(_c("resale", "min_weeks", 4)):
		return 0
	var base := int(e.get("paid", 0))
	if now_price > 0:
		base = mini(base, now_price)
	var led: Array = e.get("ledger", []) as Array
	var bad := not led.is_empty() and int((led.back() as Dictionary).get("net", 0)) < 0
	return maxi(int(e.get("offer", 0)), (base * int(_c("resale", "bad_bp" if bad else "bp", 7500))) / BP)


# ------------------------------------------------------------------ in the world

static func _int_of(o: Object, key: StringName) -> int:
	var v: Variant = o.get(key) if o != null else null
	return int(v) if v is int or v is float else 0


## The Chronicle settlement `e` stands in. The walked town is the one he stood in when he bought: the valley's board
## follows him when he travels, the shop does not.
static func town_id(s: Object, e: Dictionary) -> int:
	if int(e.get("town_id", 0)) == 0:
		var sid := String(e.get("sid", ""))
		e["town_id"] = _int_of(s, &"active_settlement_id") if sid == TownLife.VALLEY_SID else maxi(0, int(sid.trim_prefix("s")))
	return int(e["town_id"])


static func people_of(s: Object, sid: int) -> int:
	if s == null or sid == 0 or not s.has_method(&"_settlement_record_by_id"):
		return 0
	return int((s.call(&"_settlement_record_by_id", sid) as Dictionary).get("population", 0))


## Notes the town `e` stands in and its people on the day he came to it, once.
static func bind(lv: Node, e: Dictionary) -> void:
	var s: Object = lv.get(&"session")
	if int(e.get("town_id", 0)) <= 0 or int(e.get("pop0", 0)) <= 0:
		e["pop0"] = people_of(s, town_id(s, e))
	if int(e.get("dear0", 0)) <= 0:
		e["dear0"] = dear_of(town_prices(s, e, buys(e)))


## {good: {pay (what the town's stalls pay a seller), bp (its board multiplier)}} for `goods` in `e`'s town. Where the
## player stands it is the market itself, with its glut and its siege; elsewhere the Chronicle's board.
static func town_prices(s: Object, e: Dictionary, goods: Array) -> Dictionary:
	var out: Dictionary = {}
	var sf: Object = s.get(&"surfaces") as Object if s != null else null
	var sid := town_id(s, e)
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
	return out


## The mean board multiplier (bp) over `tp`; 0 when the town has no board.
static func dear_of(tp: Dictionary) -> int:
	var sum := 0
	for g: String in tp:
		sum += int((tp[g] as Dictionary)["bp"])
	return maxi(1, sum / tp.size()) if not tp.is_empty() else 0


## Fills `ctx` with the town as it stands: its people, its prices, the storeroom.
static func fill_ctx(lv: Node, slot: int, e: Dictionary, ctx: Dictionary) -> void:
	var s: Object = lv.get(&"session")
	ctx["hazards"] = true
	bind(lv, e)
	var pop := people_of(s, town_id(s, e))
	if pop > 0 and int(e["pop0"]) > 0:
		ctx["people_bp"] = (pop * BP) / int(e["pop0"])
	var goods := buys(e)
	var tp := town_prices(s, e, goods)
	var prices: Dictionary = {}
	for g: String in tp:
		prices[g] = int((tp[g] as Dictionary)["pay"])
	if int(e.get("dear0", 0)) > 0 and not tp.is_empty():
		ctx["dear_bp"] = (dear_of(tp) * BP) / int(e["dear0"])
	ctx["prices"] = prices
	ctx["goods"] = store_view(lv, slot, String(e.get("bid", "")))


static func buys(e: Dictionary) -> Array:
	return TownCatalog.kind(String(e.get("kind", ""))).get("buys", []) as Array


static func ledger_of(lv: Node, slot: int) -> ItemLedger:
	var s: Object = lv.get(&"session") if lv != null else null
	var m9: Variant = s.get(&"m9_world") if s != null else null
	var led: Variant = (m9 as Object).get(&"item_ledger") if m9 is Object else null
	return led as ItemLedger if led is ItemLedger and (led as ItemLedger).is_slot_active(slot) else null


static func store_view(lv: Node, slot: int, bid: String) -> Dictionary:
	var led := ledger_of(lv, slot)
	var out: Dictionary = {}
	if led != null:
		for r: Dictionary in led.goods_rows(slot, STORE_PREFIX + bid):
			out[String(r["id"])] = int(out.get(String(r["id"]), 0)) + int(r["count"])
	return out


static func store_total(lv: Node, slot: int, bid: String) -> int:
	var n := 0
	for v: Variant in store_view(lv, slot, bid).values():
		n += int(v)
	return n


static func _purse(lv: Node, slot: int) -> void:
	var p: Variant = (lv.get(&"session") as Object).get(&"purse")  # theme-lint: ok (the one purse's field name)
	if p is Object and p != null:
		(p as Object).call(&"reconcile", slot)


## Moves up to `n` honest `good` from the pack onto the shelves (`put`) or back. Returns how many moved.
static func move(lv: Node, slot: int, bid: String, good: String, n: int, put: bool) -> int:
	var led := ledger_of(lv, slot)
	if led == null or n <= 0:
		return 0
	var cid := STORE_PREFIX + bid
	led.ensure_away(slot, cid, {"kind": "own_shop", "bid": bid})
	if put:
		n = mini(n, int(_c("trade", "store_max", 40)) - store_total(lv, slot, bid))
	_purse(lv, slot)      # the pack as the purse knows it first, then the move, then the purse follows
	var moved := led.put_goods_rows(slot, led.take_goods(slot, good, n, "" if put else cid, 0 if put else -1), cid if put else "")
	_purse(lv, slot)
	return moved


## `sold` leaves the storeroom for good: customers carried it out.
static func take_sold(lv: Node, slot: int, bid: String, sold: Dictionary) -> void:
	var led := ledger_of(lv, slot)
	if led != null:
		for g: Variant in sold:
			led.take_goods(slot, String(g), int(sold[g]), STORE_PREFIX + bid)


## Everything in the storeroom: into the pack (`keep`), or gone with the shop.
static func empty_store(lv: Node, slot: int, bid: String, keep: bool) -> void:
	var have := store_view(lv, slot, bid)
	if keep:
		for g: String in have:
			move(lv, slot, bid, g, int(have[g]), false)
	else:
		take_sold(lv, slot, bid, have)


# ------------------------------------------------------------------ the stall that can be seen

## Where a founded shop's stall may stand near `want` in the walked town (off the roads, the seats, the watch's rounds):
## {use, stall [x, z, yaw]}, {} when the world has no such ground (or no world).
static func stall_site(lv: Node, want: Vector3) -> Dictionary:
	var gp := lv.get_node_or_null(NodePath(ValleyGroundedProps.NODE_NAME)) as ValleyGroundedProps
	if gp == null or gp.world == null:
		return {}
	var r := gp._place({"id": STALL_PROP, "kind": "own", "mech": "own", "prop": "", "want": Vector2(want.x, want.z),
		"search": float(TownOwn.cfg("found").get("stall_search_m", 14.0)), "face": "road", "road_min": 0.4})
	if r.is_empty():
		return {}
	var p: Vector3 = r["pos"]
	return {"use": r["use"], "stall": [p.x, p.z, float(r["yaw"])]}


## Stands (or takes down) the walked town's own stall, so it is there after a load, a journey or a rebuilt ground.
static func show_stall(lv: Node, owned: Dictionary) -> void:
	var gp := lv.get_node_or_null(NodePath(ValleyGroundedProps.NODE_NAME)) as ValleyGroundedProps
	if gp == null or gp.world == null:
		return
	var at: Array = []
	for e: Dictionary in owned.values():
		if String(e.get("sid", "")) == TownLife.VALLEY_SID and (e.get("stall", []) as Array).size() == 3:
			at = e["stall"]
	var body := gp.get_node_or_null(NodePath(STALL_NODE + "Body"))
	if at.is_empty() == (body == null):
		return
	if body != null:
		for nm: String in [STALL_NODE + "Body", STALL_NODE]:
			var n := gp.get_node_or_null(NodePath(nm))
			if n != null:
				gp.remove_child(n)
				n.queue_free()
		return
	var xf := Transform3D(Basis(Vector3.UP, float(at[2])), Vector3(float(at[0]), gp.world.terrain_y_at(float(at[0]), float(at[1])), float(at[1])))
	gp._make_body(STALL_NODE + "Body", STALL_PROP, xf)
	if gp.visuals:
		gp._make_node(STALL_NODE, STALL_PROP, xf)
