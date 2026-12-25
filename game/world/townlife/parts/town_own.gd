class_name TownOwn
extends RefCounted
## Cloud CT part `own` (docs/cloud/ct/TOWN_LIFE.md section 4): own a running business. Buy one from a keeper who
## would sell (a friend, hard times, or seeded "for sale"), or rent a free frontage and found one; then it runs itself
## week by week: takings from its kind's stock and the town's wealth, your prices (low, fair, high), the staff you
## hire (honest, skilled, lazy, light-fingered), a rival of the same kind, the town's levy. One card page shows how the
## weeks went; collect the till in person through the one purse, or leave it there. Light by default: nothing demands
## attention. Bounded (VISION 2.1): takings are capped by the town's wealth, the rival pulls back to a mean, a bad run of
## weeks brings a buyer. Businesses, not houses: X owns bought houses (valley_homes_life), N the homestead's shop.
##
## What ties it to the town (its people, its prices, goods from the pack, lease, neglect, selling up): TownOwnTrade.
## Tunables and words: the theme's `towns/own.json`. Per player slot: TownLifeLog.part(slot, "own"):
##   {v, serial, owned: {bid: entry}, news: {town sid: a loss he has not been told of at a door there}}
##   entry {bid, sid, kind, name, wealth, founded, building_id, pos [x, y, z], paid, since (day), week (first week not
##          yet settled), markup, till, staff [{name, trait, wage}], rival {name, markup, strength, gone, gone_week,
##          bought}, ledger [{week, takings, wages, tax, theft, net, quit}] (newest last, at most ledger_keep),
##          bad_run, offer, sab_week, serial, and TownOwnTrade's town_id, pop0, dear0, rent, rent_from, late, seen, stall};
##          a ledger row also has goods, rent, robbed (copper; TownOwnTrade)
##          and `hard`, the crises that thinned its custom (absent in older saves).
## Time is lazy: weeks are settled from TownLife.today(lv) when a card opens, or in tick at most once a day.
## Dice: RealmRng STREAM_TWN_ACT, keys 0x0A00.. (this part's namespace), entity from the slot and the business.

const _ThemeData = preload("res://themes/theme_data.gd")
const SUB := "towns/own.json"
const PART := "own"
const VERSION := 1
const BP := 10000
const K_FOR_SALE := 0x0A01
const K_RIVAL := 0x0A02
const K_RIVAL_NAME := 0x0A03
const K_KEEPER := 0x0A04
const K_NOISE := 0x0A10
const K_THEFT := 0x0A20
const K_APP := 0x0A30
const K_SAB := 0x0A40
const K_DAY := 0x0A50

static var _doc: Dictionary = {}

const NODE := "TownOwnStalls"

var _last_day := -1
var _inj_t := 0.0
var _drawn := ""
var look: Dictionary = {}       # the founded stalls that stand now, for tests and the PC's pictures: {bid: {pos, yaw, minded}}


# ------------------------------------------------------------------ data

static func doc(reload := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if reload or _doc.is_empty():
		var v: Variant = _ThemeData.load_json(SUB)
		_doc = v if v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_own.gd doc:54")
	return _doc


static func cfg(section: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return doc().get(section, {}) as Dictionary


static func word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func _money_word() -> String:
	var zzt := Time.get_ticks_usec()
	return String(TownCatalog.top().get("money_word", ""))


static func _arr_i(a: Variant, i: int, dflt: int) -> int:
	var zzt := Time.get_ticks_usec()
	if a is Array and not (a as Array).is_empty():
		return int((a as Array)[clampi(i, 0, (a as Array).size() - 1)])
	zzt = LoadTrace.zz(zzt, "town_own.gd _arr_i:72")
	return dflt


# ------------------------------------------------------------------ the record

static func blank_record() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"v": VERSION, "serial": 0, "owned": {}}


## Brings a record read from a save (JSON numbers come back as floats) to its working shape, in place.
static func normalize(rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not rec.has("owned") or not (rec["owned"] is Dictionary):
		rec["owned"] = {}
	zzt = LoadTrace.zz(zzt, "town_own.gd normalize:85")
	var news: Variant = rec.get("news")
	zzt = LoadTrace.zz(zzt, "town_own.gd normalize:86")
	rec["news"] = news if news is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_own.gd normalize:87")
	rec["v"] = VERSION
	zzt = LoadTrace.zz(zzt, "town_own.gd normalize:88")
	rec["serial"] = int(rec.get("serial", 0))
	zzt = LoadTrace.zz(zzt, "town_own.gd normalize:89")
	var owned: Dictionary = rec["owned"]
	zzt = LoadTrace.zz(zzt, "town_own.gd normalize:90")
	for bid_v: Variant in owned.keys():
		var e_v: Variant = owned[bid_v]
		if not (e_v is Dictionary):
			owned.erase(bid_v)
			continue
		var e: Dictionary = e_v
		for k: String in ["wealth", "paid", "since", "week", "till", "bad_run", "offer", "sab_week", "serial"]:
			e[k] = int(e.get(k, 0))
		for k: String in ["bid", "sid", "kind", "name", "building_id", "markup"]:
			e[k] = String(e.get(k, ""))
		if String(e["markup"]) == "":
			e["markup"] = "fair"
		e["founded"] = bool(e.get("founded", false))
		var pos: Array = []
		for x: Variant in (e.get("pos", [0.0, 0.0, 0.0]) as Array):
			pos.append(float(x))
		e["pos"] = pos
		TownOwnTrade.normalize(e)
		var staff: Array = []
		for s_v: Variant in (e.get("staff", []) as Array):
			if s_v is Dictionary:
				staff.append({"name": String((s_v as Dictionary).get("name", "")), "trait": String((s_v as Dictionary).get("trait", "honest")),
					"wage": int((s_v as Dictionary).get("wage", 0))})
		e["staff"] = staff
		var r: Dictionary = e.get("rival", {}) as Dictionary if e.get("rival", {}) is Dictionary else {}
		if not r.is_empty():
			e["rival"] = {"name": String(r.get("name", "")), "markup": String(r.get("markup", "fair")), "strength": int(r.get("strength", 0)),
				"gone": bool(r.get("gone", false)), "gone_week": int(r.get("gone_week", 0)), "bought": bool(r.get("bought", false))}
		else:
			e["rival"] = {}
		var led: Array = []
		for l_v: Variant in (e.get("ledger", []) as Array):
			if l_v is Dictionary:
				var l: Dictionary = l_v
				led.append({"week": int(l.get("week", 0)), "takings": int(l.get("takings", 0)), "wages": int(l.get("wages", 0)),
					"tax": int(l.get("tax", 0)), "theft": int(l.get("theft", 0)), "net": int(l.get("net", 0)), "quit": String(l.get("quit", "")),
					"goods": int(l.get("goods", 0)), "rent": int(l.get("rent", 0)), "robbed": int(l.get("robbed", 0)),
					"hard": (l.get("hard", []) as Array).map(func(c: Variant) -> String: return String(c)) if l.get("hard", []) is Array else []})
		e["ledger"] = led
		owned[String(bid_v)] = e
	zzt = LoadTrace.zz(zzt, "town_own.gd normalize:130")
	return rec


static func owns(rec: Dictionary, bid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return (rec.get("owned", {}) as Dictionary).has(bid)


static func entry(rec: Dictionary, bid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (rec.get("owned", {}) as Dictionary).get(bid, {}) as Dictionary


static func week_of(day: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(floor(float(day) / float(maxi(1, int(cfg("week").get("days", 7))))))


static func _ent(slot: int, bid: String) -> int:
	var zzt := Time.get_ticks_usec()
	return absi(("own:%d:%s" % [slot, bid]).hash())


# ------------------------------------------------------------------ buying and founding

## Seeded: the keeper of `biz` has been talking of selling up (world-shared: by the business, not the slot).
static func for_sale(seed: int, biz: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var p := float(cfg("buy").get("for_sale_p", 0.15))
	zzt = LoadTrace.zz(zzt, "town_own.gd for_sale:154")
	return RealmRng.draw_f01(seed, absi(String(biz.get("bid", "")).hash()), RealmRng.STREAM_TWN_ACT, K_FOR_SALE, 0) < p


## Why the keeper would sell to this slot: "friend", "crisis", "sale", or "" (they would not).
static func willing(seed: int, biz: Dictionary, st: Dictionary, crises: Array) -> String:
	var zzt := Time.get_ticks_usec()
	if int(st.get("friend", 0)) >= int(cfg("buy").get("willing_friend", 30)):
		return "friend"
	zzt = LoadTrace.zz(zzt, "town_own.gd willing:161")
	if not crises.is_empty():
		return "crisis"
	zzt = LoadTrace.zz(zzt, "town_own.gd willing:163")
	if for_sale(seed, biz):
		return "sale"
	zzt = LoadTrace.zz(zzt, "town_own.gd willing:165")
	return ""


## What the keeper asks: the kind's till at the town's wealth x price_till_mult + price_wealth_add, cheaper in a
## crisis or when seeded for sale, inside price_min..price_max.
static func sale_price(biz: Dictionary, crises: Array = [], seeded_sale := false) -> int:
	var zzt := Time.get_ticks_usec()
	var b := cfg("buy")
	zzt = LoadTrace.zz(zzt, "town_own.gd sale_price:172")
	var w := clampi(int(biz.get("wealth", 1)), 0, 3)
	zzt = LoadTrace.zz(zzt, "town_own.gd sale_price:173")
	var p := TownModel.till_mean(biz) * int(b.get("price_till_mult", 4)) + _arr_i(b.get("price_wealth_add", []), w, 200)
	zzt = LoadTrace.zz(zzt, "town_own.gd sale_price:174")
	if not crises.is_empty():
		p = (p * int(b.get("crisis_bp", BP))) / BP
	zzt = LoadTrace.zz(zzt, "town_own.gd sale_price:176")
	if seeded_sale:
		p = (p * int(b.get("for_sale_bp", BP))) / BP
	zzt = LoadTrace.zz(zzt, "town_own.gd sale_price:178")
	return clampi(p, int(b.get("price_min", 100)), int(b.get("price_max", 10000)))


## A fresh entry for `biz` (bought or founded). The keeper of a bought business stays on as manager; a rival of the
## same kind is the town's other business of that kind (`rival_biz`) or seeded.
static func new_entry(seed: int, slot: int, biz: Dictionary, paid: int, day: int, founded: bool, rival_biz: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var bid := String(biz.get("bid", ""))
	zzt = LoadTrace.zz(zzt, "town_own.gd new_entry:185")
	var ent := _ent(slot, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd new_entry:186")
	var traits := cfg("staff").get("traits", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd new_entry:187")
	var staff: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd new_entry:188")
	if not founded and String(biz.get("keeper", "")) != "":
		var kt := String(RealmRng.pick_from(cfg("staff").get("keeper_traits", ["honest"]) as Array, seed, ent, RealmRng.STREAM_TWN_ACT, K_KEEPER, 0))
		staff.append({"name": String(biz["keeper"]), "trait": kt, "wage": int((traits.get(kt, {}) as Dictionary).get("wage", 20))})
	zzt = LoadTrace.zz(zzt, "town_own.gd new_entry:191")
	var rv := cfg("rival")
	zzt = LoadTrace.zz(zzt, "town_own.gd new_entry:192")
	var rival: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_own.gd new_entry:193")
	if not rival_biz.is_empty():
		rival = {"name": String(rival_biz.get("name", "")), "markup": "fair", "strength": int(rv.get("mean", 50)), "gone": false, "gone_week": 0, "bought": false}
	elif RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_ACT, K_RIVAL, 0) < float(rv.get("p", 0.6)):
		var forms: Array = (TownCatalog.kind(String(biz.get("kind", ""))).get("words", {}) as Dictionary).get("names", ["{owner}"]) as Array
		var fam := String(RealmRng.pick_from(TownModel._names_pool()[1] as Array, seed, ent, RealmRng.STREAM_TWN_ACT, K_RIVAL_NAME, 0))
		var form := String(RealmRng.pick_from(forms, seed, ent, RealmRng.STREAM_TWN_ACT, K_RIVAL_NAME, 1))
		var nm := TownModel.fill(form, {"owner": fam, "town": String(biz.get("town", ""))})
		if nm == String(biz.get("name", "")):
			nm = TownModel.fill(String(forms[0]), {"owner": fam, "town": String(biz.get("town", ""))})
		rival = {"name": nm, "markup": "fair", "strength": int(rv.get("mean", 50)), "gone": false, "gone_week": 0, "bought": false}
	zzt = LoadTrace.zz(zzt, "town_own.gd new_entry:203")
	var p: Variant = biz.get("pos", Vector3.ZERO)
	zzt = LoadTrace.zz(zzt, "town_own.gd new_entry:204")
	var pv: Vector3 = p if p is Vector3 else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "town_own.gd new_entry:205")
	return {"bid": bid, "sid": String(biz.get("sid", "")), "kind": String(biz.get("kind", "")), "name": String(biz.get("name", "")),
		"wealth": clampi(int(biz.get("wealth", 1)), 0, 3), "founded": founded, "building_id": String(biz.get("building_id", "")),
		"pos": [pv.x, pv.y, pv.z], "paid": paid, "since": day, "week": week_of(day), "markup": "fair", "till": 0, "staff": staff,
		"rival": rival, "ledger": [], "bad_run": 0, "offer": 0, "sab_week": -1, "serial": 0,
		"town_id": 0, "pop0": 0, "dear0": 0, "rent": 0, "rent_from": 0, "late": 0, "seen": week_of(day), "stall": []}


## Buying `biz` at `price` with `money` in the purse: refused when short or already owned; else the entry is recorded
## and {ok, paid} says what the caller takes from the purse.
static func buy(rec: Dictionary, seed: int, slot: int, biz: Dictionary, money: int, price: int, day: int, rival_biz: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var bid := String(biz.get("bid", ""))
	zzt = LoadTrace.zz(zzt, "town_own.gd buy:216")
	if bid == "" or owns(rec, bid):
		return {"ok": false, "paid": 0, "why": "owned"}
	zzt = LoadTrace.zz(zzt, "town_own.gd buy:218")
	if price <= 0 or money < price:
		return {"ok": false, "paid": 0, "why": "short"}
	zzt = LoadTrace.zz(zzt, "town_own.gd buy:220")
	(rec["owned"] as Dictionary)[bid] = new_entry(seed, slot, biz, price, day, false, rival_biz)
	zzt = LoadTrace.zz(zzt, "town_own.gd buy:221")
	return {"ok": true, "paid": price}


## What founding a business of `kind_id` costs in a town of `wealth`: first stock (the kind's till x price_till_mult)
## and the frontage's rent.
static func found_cost(kind_id: String, wealth: int) -> int:
	var zzt := Time.get_ticks_usec()
	var f := cfg("found")
	zzt = LoadTrace.zz(zzt, "town_own.gd found_cost:228")
	var w := clampi(wealth, 0, 3)
	zzt = LoadTrace.zz(zzt, "town_own.gd found_cost:229")
	return TownModel.till_mean({"kind": kind_id, "wealth": w}) * int(f.get("price_till_mult", 2)) + _arr_i(f.get("rent_by_wealth", []), w, 100)


## The kinds a slot could open in `town`: listed in found.kinds, with a file, allowed by the town's tier and wealth.
static func found_kinds(town: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "town_own.gd found_kinds:235")
	var ti := TownCatalog.tier_index(String(town.get("tier", "village")))
	zzt = LoadTrace.zz(zzt, "town_own.gd found_kinds:236")
	for k_v: Variant in (cfg("found").get("kinds", []) as Array):
		var k := TownCatalog.kind(String(k_v))
		if k.is_empty():
			continue
		if ti < TownCatalog.tier_index(String(k.get("tier_min", "hamlet"))):
			continue
		if int(town.get("wealth", 1)) < int((k.get("needs", {}) as Dictionary).get("wealth_min", 0)):
			continue
		out.append(String(k_v))
	zzt = LoadTrace.zz(zzt, "town_own.gd found_kinds:245")
	return out


## The business record of a founded shop of `kind_id` in `town` at `pos` / `building_id`.
static func founded_biz(town: Dictionary, kind_id: String, building_id: String, pos: Vector3, index: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var noun := String((TownCatalog.kind(kind_id).get("words", {}) as Dictionary).get("noun", ""))
	zzt = LoadTrace.zz(zzt, "town_own.gd founded_biz:251")
	var sid := String(town.get("sid", ""))
	zzt = LoadTrace.zz(zzt, "town_own.gd founded_biz:252")
	return {"bid": "%s:%s:%s" % [sid, PART, kind_id], "kind": kind_id, "sid": sid, "index": index,
		"name": TownModel.fill(word("founded_name"), {"noun": noun, "town": String(town.get("name", ""))}), "keeper": word("owner_keeper"),
		"staff": [], "wealth": clampi(int(town.get("wealth", 1)), 0, 3), "culture": String(town.get("culture", "")),
		"family": String(town.get("family", "")), "building_id": building_id, "pos": pos, "why": "", "town": String(town.get("name", ""))}


## Founding a business (`fbiz`, from founded_biz) at `cost`: refused when short, when the slot already has it, or when
## the kind is not one the town allows.
static func found(rec: Dictionary, seed: int, slot: int, town: Dictionary, fbiz: Dictionary, money: int, cost: int, day: int, rival_biz: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var bid := String(fbiz.get("bid", ""))
	zzt = LoadTrace.zz(zzt, "town_own.gd found:262")
	if owns(rec, bid):
		return {"ok": false, "paid": 0, "why": "owned"}
	zzt = LoadTrace.zz(zzt, "town_own.gd found:264")
	if not (String(fbiz.get("kind", "")) in found_kinds(town)):
		return {"ok": false, "paid": 0, "why": "kind"}
	zzt = LoadTrace.zz(zzt, "town_own.gd found:266")
	if money < cost:
		return {"ok": false, "paid": 0, "why": "short"}
	zzt = LoadTrace.zz(zzt, "town_own.gd found:268")
	(rec["owned"] as Dictionary)[bid] = new_entry(seed, slot, fbiz, cost, day, true, rival_biz)
	zzt = LoadTrace.zz(zzt, "town_own.gd found:269")
	return {"ok": true, "paid": cost}


# ------------------------------------------------------------------ the week

## The kind's shelf value at a wealth: each row's price x its mean qty (a week's custom at one turn).
static func shelf_value(kind_id: String, wealth: int, crises: Array = []) -> int:
	var zzt := Time.get_ticks_usec()
	var v := 0
	zzt = LoadTrace.zz(zzt, "town_own.gd shelf_value:277")
	for r: Dictionary in TownModel.rows_of({"kind": kind_id, "wealth": wealth}, crises):
		var q: Array = r.get("qty", [1, 1]) as Array
		v += int(r.get("price", 1)) * (int(q[0]) + int(q[1])) / 2
	zzt = LoadTrace.zz(zzt, "town_own.gd shelf_value:280")
	return v


static func staff_bp(staff: Array) -> int:
	var zzt := Time.get_ticks_usec()
	var sc := cfg("staff")
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_bp:285")
	if staff.is_empty():
		return int(sc.get("none_bp", 4000))
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_bp:287")
	var traits := sc.get("traits", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_bp:288")
	var sum := 0
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_bp:289")
	for s: Dictionary in staff:
		sum += int((traits.get(String(s.get("trait", "honest")), {}) as Dictionary).get("bp", BP))
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_bp:291")
	return sum / staff.size() + int(sc.get("extra_bp", 0)) * (staff.size() - 1)


## The rival's share of your custom this week, in bp (0 with none or when shut).
static func rival_share_bp(e: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = e.get("rival", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_share_bp:297")
	if r.is_empty() or bool(r.get("gone", false)):
		return 0
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_share_bp:299")
	var rv := cfg("rival")
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_share_bp:300")
	var mean := maxi(1, int(rv.get("mean", 50)))
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_share_bp:301")
	var s := int(rv.get("base_bp", 1200)) * int(r.get("strength", mean)) / mean
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_share_bp:302")
	var order: Array = cfg("markup").get("order", ["low", "fair", "high"]) as Array
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_share_bp:303")
	if String(e.get("markup", "fair")) == "high" and order.find(String(r.get("markup", "fair"))) < order.find("high"):
		s += int(rv.get("undercut_bp", 2500))
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_share_bp:305")
	return clampi(s, 0, 7000)


## One week of `e` (pure, does not change `e`): {week, takings, wages, tax, theft, net, rival_bp, goods, sold, rent}.
## `ctx`: {seed, slot, crises [..], lord (bool)} and what TownOwnTrade.fill_ctx adds; without that, a plain town.
static func week_result(e: Dictionary, week: int, ctx: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var seed := int(ctx.get("seed", 1))
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:312")
	var slot := int(ctx.get("slot", 0))
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:313")
	var crises: Array = ctx.get("crises", []) as Array
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:314")
	var wk := cfg("week")
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:315")
	var mk := cfg("markup")
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:316")
	var w := clampi(int(e.get("wealth", 1)), 0, 3)
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:317")
	var m := String(e.get("markup", "fair"))
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:318")
	var ent := _ent(slot, String(e.get("bid", "")))
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:319")
	var f := float(shelf_value(String(e.get("kind", "")), w, crises)) * float(wk.get("turns_per_week", 1.5))
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:320")
	f *= float(_arr_i(wk.get("wealth_bp", []), w, BP)) / BP
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:321")
	f *= float(int((mk.get("custom_bp", {}) as Dictionary).get(m, BP))) / BP
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:322")
	f *= float(int((mk.get("margin_bp", {}) as Dictionary).get(m, 2800))) / BP
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:323")
	f *= float(staff_bp(e.get("staff", []) as Array)) / BP
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:324")
	var cb := cfg("crisis_bp")
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:325")
	var hard: Array = []             # what kept custom away, for the week's line
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:326")
	for c: Variant in crises:
		f *= float(int(cb.get(String(c), BP))) / BP
		if int(cb.get(String(c), BP)) < BP and not hard.has(String(c)):
			hard.append(String(c))
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:330")
	f *= float(TownOwnTrade.custom_bp(ctx)) / BP * float(TownOwnTrade.slack_bp(e, week, ctx)) / BP
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:331")
	var part := TownOwnTrade.part_of_week(e, week)
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:332")
	f *= part
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:333")
	var rbp := rival_share_bp(e)
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:334")
	f *= float(BP - rbp) / BP
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:335")
	f *= 1.0 + RealmRng.draw_bell(seed, ent, RealmRng.STREAM_TWN_ACT, K_NOISE, float(wk.get("noise", 0.12)) * 0.5, week)
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:336")
	var left := TownOwnTrade.room(e, week, ctx)
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:337")
	var takings := clampi(roundi(f), 0, mini(left, _arr_i(wk.get("takings_cap", []), w, 200)))
	# What the shelves turn over beyond the owner's margin he would have bought in: his own goods sell in its place.
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:339")
	var margin := maxi(1, int((mk.get("margin_bp", {}) as Dictionary).get(m, 2800)))
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:340")
	var own := TownOwnTrade.from_store(ctx, roundi(float(takings) * float(BP - margin) / float(margin)), left - takings)
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:341")
	var goods := int(own["cp"])
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:342")
	var traits := cfg("staff").get("traits", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:343")
	var wages := 0
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:344")
	var theft := 0
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:345")
	var i := 0
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:346")
	for s: Dictionary in (e.get("staff", []) as Array):
		wages += roundi(float(int(s.get("wage", 0))) * part)
		var sp := float((traits.get(String(s.get("trait", "honest")), {}) as Dictionary).get("steal_p", 0.0))
		if sp > 0.0 and RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_ACT, K_THEFT + i, week) < sp:
			theft += (takings * int(cfg("staff").get("steal_bp", 3000))) / BP
		i += 1
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:352")
	theft = mini(theft, takings)
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:353")
	var tx := cfg("tax")
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:354")
	var tax := 0
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:355")
	if not bool(ctx.get("lord", false)):
		tax = ((takings + goods) * int(tx.get("war_bp" if "war" in crises else "bp", 1000))) / BP
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:357")
	var rent := TownOwnTrade.rent_due(e, week)
	zzt = LoadTrace.zz(zzt, "town_own.gd week_result:358")
	return {"week": week, "takings": takings, "wages": wages, "tax": tax, "theft": theft, "net": takings + goods - theft - wages - tax - rent,
		"rival_bp": rbp, "goods": goods, "sold": own["sold"], "rent": rent, "hard": hard}


## Moves the rival one week on: back toward its mean, knocked by your low prices, fed by your high ones; it reacts to
## your high prices by undercutting; below closes_below it shuts, and a new one opens after returns_after weeks.
static func rival_step(e: Dictionary, week: int) -> void:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = e.get("rival", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_step:366")
	if r.is_empty() or bool(r.get("bought", false)):
		return
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_step:368")
	var rv := cfg("rival")
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_step:369")
	if bool(r.get("gone", false)):
		if week - int(r.get("gone_week", week)) >= int(rv.get("returns_after", 10)):
			r["gone"] = false
			r["strength"] = int(rv.get("returns_at", 30))
			r["markup"] = "fair"
		return
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_step:375")
	var s := float(int(r.get("strength", 50)))
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_step:376")
	s += (float(int(rv.get("mean", 50))) - s) * float(rv.get("pull", 0.25))
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_step:377")
	var m := String(e.get("markup", "fair"))
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_step:378")
	if m == "low":
		s -= float(int(rv.get("low_hit", 9)))
	elif m == "high":
		s += float(int(rv.get("high_gain", 6)))
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_step:382")
	r["strength"] = clampi(roundi(s), 0, 100)
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_step:383")
	r["markup"] = "low" if m == "high" else "fair"
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_step:384")
	if int(r["strength"]) < int(rv.get("closes_below", 6)):
		r["gone"] = true
		r["gone_week"] = week


## Settles every whole week of `e` from e.week up to (not including) `now_week`, at most week.settle_max of them:
## the result goes to the till (wages unpaid: the last hire quits), the ledger keeps the last few, the rival moves, a
## run of losses brings a buyer. A week that ends his hold on the shop (TownOwnTrade.lost) is the last: e.lost says why.
## ctx.goods and ctx.spent are counted on as the weeks go; ctx.sold gathers what left the storeroom. Returns the weeks.
static func settle(e: Dictionary, now_week: int, ctx: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd settle:395")
	var wk := cfg("week")
	zzt = LoadTrace.zz(zzt, "town_own.gd settle:396")
	var from := maxi(int(e.get("week", now_week)), now_week - int(wk.get("settle_max", 12)))
	zzt = LoadTrace.zz(zzt, "town_own.gd settle:397")
	for wn in range(from, now_week):
		var r := week_result(e, wn, ctx)
		var till := int(e.get("till", 0)) + int(r["net"])
		if ctx.get("spent") is Dictionary:
			ctx["spent"][wn] = int((ctx["spent"] as Dictionary).get(wn, 0)) + int(r["takings"]) + int(r["goods"])
		for g: String in (r["sold"] as Dictionary):
			ctx["goods"][g] = int(ctx["goods"][g]) - int(r["sold"][g])
			ctx["sold"] = ctx.get("sold", {})
			ctx["sold"][g] = int((ctx["sold"] as Dictionary).get(g, 0)) + int(r["sold"][g])
		e["late"] = int(e.get("late", 0)) + 1 if till < 0 and int(r["rent"]) > 0 else 0
		r["quit"] = ""
		if till < 0:
			var staff: Array = e.get("staff", []) as Array
			if not staff.is_empty():
				r["quit"] = String((staff.pop_back() as Dictionary).get("name", ""))
			till = 0
		r["robbed"] = TownOwnTrade.robbed(e, till, wn, ctx)
		till -= int(r["robbed"])
		var cap := _arr_i(wk.get("takings_cap", []), int(e.get("wealth", 1)), 200) * int(wk.get("till_cap_weeks", 26))
		e["till"] = mini(till, cap)
		var led: Array = e.get("ledger", []) as Array
		led.append({"week": wn, "takings": int(r["takings"]), "wages": int(r["wages"]), "tax": int(r["tax"]), "theft": int(r["theft"]),
			"net": int(r["net"]), "quit": String(r["quit"]), "goods": int(r["goods"]), "rent": int(r["rent"]), "robbed": int(r["robbed"]), "hard": (r["hard"] as Array).duplicate()})
		while led.size() > int(wk.get("ledger_keep", 4)):
			led.pop_front()
		e["ledger"] = led
		e["bad_run"] = int(e.get("bad_run", 0)) + 1 if int(r["net"]) < 0 else 0
		var fl := cfg("fail")
		if int(e["bad_run"]) >= int(fl.get("bad_weeks", 4)) and int(e.get("offer", 0)) <= 0:
			e["offer"] = maxi(50, (int(e.get("paid", 0)) * int(fl.get("offer_bp", 5000))) / BP)
		rival_step(e, wn)
		out.append(r)
		var why := TownOwnTrade.lost(e, wn + 1, ctx)
		if why != "":
			e["lost"] = why
			break
	zzt = LoadTrace.zz(zzt, "town_own.gd settle:433")
	e["week"] = maxi(int(e.get("week", now_week)), now_week)
	zzt = LoadTrace.zz(zzt, "town_own.gd settle:434")
	return out


# ------------------------------------------------------------------ managing (pure; each refuses a business not owned)

static func set_markup(rec: Dictionary, bid: String, m: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not owns(rec, bid):
		return {"ok": false, "why": "not_yours"}
	zzt = LoadTrace.zz(zzt, "town_own.gd set_markup:442")
	if not (m in (cfg("markup").get("order", ["low", "fair", "high"]) as Array)):
		return {"ok": false, "why": "bad"}
	zzt = LoadTrace.zz(zzt, "town_own.gd set_markup:444")
	entry(rec, bid)["markup"] = m
	zzt = LoadTrace.zz(zzt, "town_own.gd set_markup:445")
	return {"ok": true}


## Empties the till: {ok, amount} (the caller pays it into the purse).
static func collect(rec: Dictionary, bid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not owns(rec, bid):
		return {"ok": false, "amount": 0, "why": "not_yours"}
	zzt = LoadTrace.zz(zzt, "town_own.gd collect:452")
	var e := entry(rec, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd collect:453")
	var n := int(e.get("till", 0))
	zzt = LoadTrace.zz(zzt, "town_own.gd collect:454")
	e["till"] = 0
	zzt = LoadTrace.zz(zzt, "town_own.gd collect:455")
	return {"ok": n > 0, "amount": n}


## This week's applicants: [{name, trait, wage}], seeded by the slot, the business and the week; those already hired
## are left out.
static func applicants(seed: int, slot: int, e: Dictionary, week: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var sc := cfg("staff")
	zzt = LoadTrace.zz(zzt, "town_own.gd applicants:462")
	var traits := sc.get("traits", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd applicants:463")
	var ids: Array = traits.keys()
	zzt = LoadTrace.zz(zzt, "town_own.gd applicants:464")
	var weights: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd applicants:465")
	for t: Variant in ids:
		weights.append(float((traits[t] as Dictionary).get("weight", 1)))
	zzt = LoadTrace.zz(zzt, "town_own.gd applicants:467")
	var pool := TownModel._names_pool()
	zzt = LoadTrace.zz(zzt, "town_own.gd applicants:468")
	var ent := _ent(slot, String(e.get("bid", "")))
	zzt = LoadTrace.zz(zzt, "town_own.gd applicants:469")
	var hired: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd applicants:470")
	for s: Dictionary in (e.get("staff", []) as Array):
		hired.append(String(s.get("name", "")))
	zzt = LoadTrace.zz(zzt, "town_own.gd applicants:472")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd applicants:473")
	for i in int(sc.get("applicants", 3)):
		var nm := "%s %s" % [String(RealmRng.pick_from(pool[0] as Array, seed, ent, RealmRng.STREAM_TWN_ACT, K_APP + i, week * 4)),
			String(RealmRng.pick_from(pool[1] as Array, seed, ent, RealmRng.STREAM_TWN_ACT, K_APP + i, week * 4 + 1))]
		if nm in hired:
			continue
		var t := String(ids[RealmRng.pick_weighted(weights, seed, ent, RealmRng.STREAM_TWN_ACT, K_APP + i, week * 4 + 2)])
		out.append({"name": nm, "trait": t, "wage": int((traits[t] as Dictionary).get("wage", 20))})
	zzt = LoadTrace.zz(zzt, "town_own.gd applicants:480")
	return out


static func hire(rec: Dictionary, bid: String, who: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not owns(rec, bid):
		return {"ok": false, "why": "not_yours"}
	zzt = LoadTrace.zz(zzt, "town_own.gd hire:486")
	var e := entry(rec, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd hire:487")
	var staff: Array = e.get("staff", []) as Array
	zzt = LoadTrace.zz(zzt, "town_own.gd hire:488")
	if staff.size() >= int(cfg("staff").get("max", 3)):
		return {"ok": false, "why": "full"}
	zzt = LoadTrace.zz(zzt, "town_own.gd hire:490")
	staff.append({"name": String(who.get("name", "")), "trait": String(who.get("trait", "honest")), "wage": int(who.get("wage", 0))})
	zzt = LoadTrace.zz(zzt, "town_own.gd hire:491")
	e["staff"] = staff
	zzt = LoadTrace.zz(zzt, "town_own.gd hire:492")
	return {"ok": true}


static func fire(rec: Dictionary, bid: String, i: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not owns(rec, bid):
		return {"ok": false, "why": "not_yours"}
	zzt = LoadTrace.zz(zzt, "town_own.gd fire:498")
	var staff: Array = entry(rec, bid).get("staff", []) as Array
	zzt = LoadTrace.zz(zzt, "town_own.gd fire:499")
	if i < 0 or i >= staff.size():
		return {"ok": false, "why": "bad"}
	zzt = LoadTrace.zz(zzt, "town_own.gd fire:501")
	var who := String((staff[i] as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "town_own.gd fire:502")
	staff.remove_at(i)
	zzt = LoadTrace.zz(zzt, "town_own.gd fire:503")
	return {"ok": true, "who": who}


static func buyout_price(e: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var rv := cfg("rival")
	zzt = LoadTrace.zz(zzt, "town_own.gd buyout_price:508")
	return int(rv.get("buyout_base", 150)) + int((e.get("rival", {}) as Dictionary).get("strength", 0)) * int(rv.get("buyout_per_strength", 12))


static func can_deal_rival(e: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = e.get("rival", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd can_deal_rival:513")
	return not r.is_empty() and not bool(r.get("gone", false)) and not bool(r.get("bought", false))


## Buying the rival out: {ok, paid} (the caller takes `paid` from the purse).
static func buyout(rec: Dictionary, bid: String, money: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not owns(rec, bid):
		return {"ok": false, "paid": 0, "why": "not_yours"}
	zzt = LoadTrace.zz(zzt, "town_own.gd buyout:520")
	var e := entry(rec, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd buyout:521")
	if not can_deal_rival(e):
		return {"ok": false, "paid": 0, "why": "no_rival"}
	zzt = LoadTrace.zz(zzt, "town_own.gd buyout:523")
	var p := buyout_price(e)
	zzt = LoadTrace.zz(zzt, "town_own.gd buyout:524")
	if money < p:
		return {"ok": false, "paid": 0, "why": "short"}
	zzt = LoadTrace.zz(zzt, "town_own.gd buyout:526")
	var r: Dictionary = e["rival"]
	zzt = LoadTrace.zz(zzt, "town_own.gd buyout:527")
	r["gone"] = true
	zzt = LoadTrace.zz(zzt, "town_own.gd buyout:528")
	r["bought"] = true
	zzt = LoadTrace.zz(zzt, "town_own.gd buyout:529")
	r["strength"] = 0
	zzt = LoadTrace.zz(zzt, "town_own.gd buyout:530")
	return {"ok": true, "paid": p}


## Spoiling the rival's stock by night, once a week: {ok, won}; a win knocks their strength, a loss is for the
## caller to put in the town's book.
static func sabotage(rec: Dictionary, seed: int, slot: int, bid: String, week: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not owns(rec, bid):
		return {"ok": false, "why": "not_yours"}
	zzt = LoadTrace.zz(zzt, "town_own.gd sabotage:538")
	var e := entry(rec, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd sabotage:539")
	if not can_deal_rival(e):
		return {"ok": false, "why": "no_rival"}
	zzt = LoadTrace.zz(zzt, "town_own.gd sabotage:541")
	if int(e.get("sab_week", -1)) == week:
		return {"ok": false, "why": "done"}
	zzt = LoadTrace.zz(zzt, "town_own.gd sabotage:543")
	e["sab_week"] = week
	zzt = LoadTrace.zz(zzt, "town_own.gd sabotage:544")
	var sb := cfg("rival").get("sabotage", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd sabotage:545")
	var roll := RealmRng.draw_f01(seed, _ent(slot, bid), RealmRng.STREAM_TWN_ACT, K_SAB, int(e.get("serial", 0)))
	zzt = LoadTrace.zz(zzt, "town_own.gd sabotage:546")
	e["serial"] = int(e.get("serial", 0)) + 1
	zzt = LoadTrace.zz(zzt, "town_own.gd sabotage:547")
	var won := roll < float(sb.get("p", 0.5))
	zzt = LoadTrace.zz(zzt, "town_own.gd sabotage:548")
	if won:
		var r: Dictionary = e["rival"]
		r["strength"] = maxi(0, int(r.get("strength", 0)) - int(sb.get("hit", 30)))
		if int(r["strength"]) < int(cfg("rival").get("closes_below", 6)):
			r["gone"] = true
			r["gone_week"] = week
	zzt = LoadTrace.zz(zzt, "town_own.gd sabotage:554")
	return {"ok": true, "won": won}


## Selling to the buyer a bad run brought: {ok, amount}; the entry is gone.
static func accept_offer(rec: Dictionary, bid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not owns(rec, bid):
		return {"ok": false, "amount": 0, "why": "not_yours"}
	zzt = LoadTrace.zz(zzt, "town_own.gd accept_offer:561")
	var n := int(entry(rec, bid).get("offer", 0))
	zzt = LoadTrace.zz(zzt, "town_own.gd accept_offer:562")
	if n <= 0:
		return {"ok": false, "amount": 0, "why": "no_offer"}
	zzt = LoadTrace.zz(zzt, "town_own.gd accept_offer:564")
	(rec["owned"] as Dictionary).erase(bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd accept_offer:565")
	return {"ok": true, "amount": n}


static func manager_of(e: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var staff: Array = e.get("staff", []) as Array
	zzt = LoadTrace.zz(zzt, "town_own.gd manager_of:570")
	return String((staff[0] as Dictionary).get("name", "")) if not staff.is_empty() else word("owner_keeper")


# ------------------------------------------------------------------ in the world (TownLife handler)

static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot")) if lv != null else 0


static func _seed(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "town_own.gd _seed:581")
	return int(s.get(&"world_seed")) if s != null else 1


func _has_rec(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "town_own.gd _has_rec:586")
	if s == null:
		return false
	zzt = LoadTrace.zz(zzt, "town_own.gd _has_rec:588")
	return ((TownLifeLog.of(s).slot(_slot(lv))["parts"]) as Dictionary).has(PART)


func record(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec := TownLifeLog.of(lv.get(&"session")).part(_slot(lv), PART)
	zzt = LoadTrace.zz(zzt, "town_own.gd record:593")
	return normalize(rec)


func _ctx(tl: Object, lv: Node, e: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lord := int(tl.call(&"rank_of", lv)) >= int(cfg("tax").get("lord_rank", 3))
	zzt = LoadTrace.zz(zzt, "town_own.gd _ctx:598")
	return {"seed": _seed(lv), "slot": _slot(lv), "crises": tl.call(&"crises_at", lv, String(e.get("sid", ""))) as Array, "lord": lord}


## Settles every owned business up to this week.
func sync(tl: Object, lv: Node, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var now_week := week_of(TownLife.today(lv))
	zzt = LoadTrace.zz(zzt, "town_own.gd sync:604")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd sync:605")
	var spent: Dictionary = {}       # town sid -> {week: copper}: what each town has spent with this owner
	zzt = LoadTrace.zz(zzt, "town_own.gd sync:606")
	for bid: String in (rec.get("owned", {}) as Dictionary).keys():
		var e := entry(rec, bid)
		TownOwnTrade.bind(lv, e)
		if int(e.get("week", now_week)) >= now_week:
			continue
		var ctx := _ctx(tl, lv, e)
		TownOwnTrade.fill_ctx(lv, slot, e, ctx)
		var sid := String(e.get("sid", ""))
		spent[sid] = spent.get(sid, {})
		ctx["spent"] = spent[sid]
		var weeks := settle(e, now_week, ctx)
		TownOwnTrade.take_sold(lv, slot, bid, ctx.get("sold", {}) as Dictionary)
		_tell(tl, lv, e, weeks, now_week)
		if String(e.get("lost", "")) != "":
			_part_with(tl, lv, rec, bid, false)


## One line about the weeks just settled: the worst of what happened, else what lies in the till.
func _tell(tl: Object, lv: Node, e: Dictionary, weeks: Array, now_week: int) -> void:
	var zzt := Time.get_ticks_usec()
	var robbed := 0
	zzt = LoadTrace.zz(zzt, "town_own.gd _tell:626")
	for w: Dictionary in weeks:
		robbed += int(w.get("robbed", 0))
	zzt = LoadTrace.zz(zzt, "town_own.gd _tell:628")
	var v := {"name": String(e.get("name", "")), "till": int(e.get("till", 0)), "money": _money_word(), "robbed": robbed}
	zzt = LoadTrace.zz(zzt, "town_own.gd _tell:629")
	var key := "tell_week"
	zzt = LoadTrace.zz(zzt, "town_own.gd _tell:630")
	if String(e.get("lost", "")) != "":
		key = "tell_lost_" + String(e["lost"])
	elif robbed > 0:
		key = "tell_robbed"
	elif TownOwnTrade.away_weeks(e, now_week) > int(cfg("neglect").get("slack_after", 3)):
		key = "tell_slack"
	zzt = LoadTrace.zz(zzt, "town_own.gd _tell:636")
	var line := TownModel.fill(word(key), v)
	zzt = LoadTrace.zz(zzt, "town_own.gd _tell:637")
	if key.begins_with("tell_lost"):
		(record(lv)["news"] as Dictionary)[String(e.get("sid", ""))] = line      # said again at the next door he opens there
	zzt = LoadTrace.zz(zzt, "town_own.gd _tell:639")
	tl.call(&"_toast", lv, line)


func news_at(lv: Node, sid: String) -> String:
	var zzt := Time.get_ticks_usec()
	if not _has_rec(lv):
		return ""
	zzt = LoadTrace.zz(zzt, "town_own.gd news_at:645")
	var news: Dictionary = record(lv)["news"]
	zzt = LoadTrace.zz(zzt, "town_own.gd news_at:646")
	var line := String(news.get(sid, ""))
	zzt = LoadTrace.zz(zzt, "town_own.gd news_at:647")
	news.erase(sid)
	zzt = LoadTrace.zz(zzt, "town_own.gd news_at:648")
	return line


## The shop is no longer his: what lies in the storeroom goes home with him (`keep`) or is gone with it.
func _part_with(tl: Object, lv: Node, rec: Dictionary, bid: String, keep: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var founded := bool(entry(rec, bid).get("founded", false))
	zzt = LoadTrace.zz(zzt, "town_own.gd _part_with:654")
	TownOwnTrade.empty_store(lv, _slot(lv), bid, keep)
	zzt = LoadTrace.zz(zzt, "town_own.gd _part_with:655")
	(rec["owned"] as Dictionary).erase(bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd _part_with:656")
	if founded:
		_uninject(tl, lv, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd _part_with:658")
	TownOwnTrade.show_stall(lv, rec["owned"] as Dictionary)


## Founded businesses stand in the world: each is put in its town's business list (TownLife.towns) when missing, so
## its door is walked to like any other.
func inject(tl: Object, lv: Node, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var owned: Dictionary = rec.get("owned", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd inject:665")
	TownOwnTrade.show_stall(lv, owned)
	zzt = LoadTrace.zz(zzt, "town_own.gd inject:666")
	var any := false
	zzt = LoadTrace.zz(zzt, "town_own.gd inject:667")
	for bid: String in owned.keys():
		if bool((owned[bid] as Dictionary).get("founded", false)):
			any = true
	zzt = LoadTrace.zz(zzt, "town_own.gd inject:670")
	if not any:
		return
	zzt = LoadTrace.zz(zzt, "town_own.gd inject:672")
	for t_v: Variant in (tl.call(&"towns", lv) as Array):
		var t: Dictionary = t_v
		var town: Dictionary = t["town"]
		var bs: Array = t["businesses"]
		for bid: String in owned.keys():
			var e: Dictionary = owned[bid]
			if not bool(e.get("founded", false)) or String(e["sid"]) != String(town.get("sid", "")):
				continue
			var have := false
			for b: Dictionary in bs:
				if String(b["bid"]) == bid:
					have = true
					break
			if not have:
				var p: Array = e.get("pos", [0.0, 0.0, 0.0]) as Array
				bs.append(founded_biz(town, String(e["kind"]), String(e["building_id"]), Vector3(float(p[0]), float(p[1]), float(p[2])), 90 + bs.size()))


func _uninject(tl: Object, lv: Node, bid: String) -> void:
	var zzt := Time.get_ticks_usec()
	for t_v: Variant in (tl.call(&"towns", lv) as Array):
		var bs: Array = (t_v as Dictionary)["businesses"]
		for i in range(bs.size() - 1, -1, -1):
			if String((bs[i] as Dictionary)["bid"]) == bid:
				bs.remove_at(i)


## The shop a merchant's journey starts with (experiences.json `own_business`; cloud PR): the first business of the
## first kind named that the walked town has. {} when this journey brings none.
static func start_shop(tl: Object, lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "town_own.gd start_shop:702")
	var j: Variant = s.get(&"journey") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_own.gd start_shop:703")
	if tl == null or not (j is Dictionary) or not (j as Dictionary).has("experience_business"):
		return {}
	zzt = LoadTrace.zz(zzt, "town_own.gd start_shop:705")
	var had := String((j as Dictionary)["experience_business"])
	zzt = LoadTrace.zz(zzt, "town_own.gd start_shop:706")
	var ts: Array = tl.call(&"towns", lv) as Array
	zzt = LoadTrace.zz(zzt, "town_own.gd start_shop:707")
	if ts.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "town_own.gd start_shop:709")
	var bs: Array = (ts[0] as Dictionary)["businesses"]
	zzt = LoadTrace.zz(zzt, "town_own.gd start_shop:710")
	for kind: Variant in JourneyExperiences.find(String(((j as Dictionary).get("experience", {}) as Dictionary).get("id", ""))).get("own_business", []):
		for b: Dictionary in bs:
			if (had == "" and String(b["kind"]) == String(kind)) or (had != "" and String(b["bid"]) == had):
				return b
	zzt = LoadTrace.zz(zzt, "town_own.gd start_shop:714")
	return {}


## Hands it over once: the entry a purchase makes, the keeper staying on, nothing taken from the purse.
func _hand_over(tl: Object, lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var j: Variant = lv.get(&"session").get(&"journey")
	zzt = LoadTrace.zz(zzt, "town_own.gd _hand_over:720")
	if not (j is Dictionary) or String((j as Dictionary).get("experience_business", "-")) != "":
		return
	zzt = LoadTrace.zz(zzt, "town_own.gd _hand_over:722")
	var b := start_shop(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd _hand_over:723")
	if b.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_own.gd _hand_over:725")
	(j as Dictionary)["experience_business"] = String(b["bid"])
	zzt = LoadTrace.zz(zzt, "town_own.gd _hand_over:726")
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd _hand_over:727")
	if not owns(rec, String(b["bid"])):
		(rec["owned"] as Dictionary)[String(b["bid"])] = new_entry(_seed(lv), _slot(lv), b, sale_price(b), TownLife.today(lv), false,
			_rival_biz(tl, lv, String(b["sid"]), String(b["kind"]), String(b["bid"])))


func tick(tl: Object, lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if lv != null and lv.get(&"session") != null:
		_hand_over(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd tick:735")
	if lv == null or lv.get(&"session") == null or not _has_rec(lv):
		return
	zzt = LoadTrace.zz(zzt, "town_own.gd tick:737")
	_inj_t -= dt
	zzt = LoadTrace.zz(zzt, "town_own.gd tick:738")
	var day := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd tick:739")
	if _inj_t > 0.0 and day == _last_day:
		return
	zzt = LoadTrace.zz(zzt, "town_own.gd tick:741")
	_inj_t = 3.0
	zzt = LoadTrace.zz(zzt, "town_own.gd tick:742")
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd tick:743")
	if day != _last_day:
		_last_day = day
		sync(tl, lv, rec)
	zzt = LoadTrace.zz(zzt, "town_own.gd tick:746")
	inject(tl, lv, rec)
	zzt = LoadTrace.zz(zzt, "town_own.gd tick:747")
	_stand(lv, rec)


## A business founded where no house was free is a stall of its own: its table and goods, and whoever is hired behind it
## from opening to closing. With nobody hired the table stands alone.
func _stand(lv: Node, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var here: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:754")
	var hour := TownLife.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:755")
	for e: Dictionary in (rec.get("owned", {}) as Dictionary).values():
		if bool(e.get("founded", false)) and String(e.get("building_id", "")) == valley_front_id():
			var minded := not (e.get("staff", []) as Array).is_empty() and TownModel.is_open(e, hour)
			here.append([e, minded])
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:759")
	var key := "%d;" % lv.get_instance_id() + ",".join(PackedStringArray(here.map(func(r: Array) -> String: return "%s:%s:%s" % [(r[0] as Dictionary)["bid"], (r[0] as Dictionary)["pos"], r[1]])))
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:760")
	if key == _drawn:
		return
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:762")
	_drawn = key
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:763")
	look = {}
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:764")
	var old := lv.get_node_or_null(NODE)
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:765")
	if old != null:
		old.name = NODE + "Gone"
		old.queue_free()
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:768")
	if here.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:770")
	var f := cfg("found")
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:771")
	var stand := f.get("stand", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:772")
	var si := StandIns.make(lv, NODE)
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:773")
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:774")
	var yaw := deg_to_rad(float((f.get("valley_frontage", {}) as Dictionary).get("yaw_deg", 0.0)))
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:775")
	var out := Vector3(sin(yaw), 0.0, cos(yaw))      # the side the customers stand on
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:776")
	var side := Vector3(out.z, 0.0, -out.x)
	zzt = LoadTrace.zz(zzt, "town_own.gd _stand:777")
	for r: Array in here:
		var e: Dictionary = r[0]
		var p: Array = e["pos"] as Array
		var at := StandIns.low_ground(w, Vector3(float(p[0]), float(p[1]), float(p[2])), 0.6)
		look[String(e["bid"])] = {"pos": at, "yaw": yaw, "minded": bool(r[1])}
		if bool(r[1]):
			si.person("hand:" + String(e["bid"]), {"role": &"merchant", "wealth": &"common"}, StandIns.low_ground(w, at - out * 1.1), yaw, &"idle_look")
		var props: Array = stand.get(String(e["kind"]), stand.get("other", [])) as Array
		var where := [Vector3.ZERO, side * 1.5, -side * 1.4]
		for i in mini(props.size(), where.size()):
			si.prop(String(props[i]), StandIns.low_ground(w, at + (where[i] as Vector3)), yaw, i == 0)


static func valley_front_id() -> String:
	var zzt := Time.get_ticks_usec()
	return "%s:%s:frontage" % [TownLife.VALLEY_SID, PART]


## Where a stall founded in the walked town stands: kept free by others who set up there (TownVisitors). [] without a world.
static func valley_front(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var vf := cfg("found").get("valley_frontage", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd valley_front:797")
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "town_own.gd valley_front:798")
	if w == null or not w.has_method(&"get_landmarks"):
		return []
	zzt = LoadTrace.zz(zzt, "town_own.gd valley_front:800")
	var at: Variant = (w.call(&"get_landmarks") as Dictionary).get(String(vf.get("landmark", "")), null)
	zzt = LoadTrace.zz(zzt, "town_own.gd valley_front:801")
	var off: Array = vf.get("off", [0.0, 0.0]) as Array
	zzt = LoadTrace.zz(zzt, "town_own.gd valley_front:802")
	return [(at as Vector3) + Vector3(float(off[0]), 0.0, float(off[1]))] if at is Vector3 else []


## The town's host for founding: the first of found.host_kinds the town has.
func _host_kind(tl: Object, lv: Node, sid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var have: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_own.gd _host_kind:808")
	for b_v: Variant in (tl.call(&"businesses", lv) as Array):
		if String((b_v as Dictionary)["sid"]) == sid:
			have[String((b_v as Dictionary)["kind"])] = true
	zzt = LoadTrace.zz(zzt, "town_own.gd _host_kind:811")
	for k_v: Variant in (cfg("found").get("host_kinds", []) as Array):
		if have.has(String(k_v)) and not TownCatalog.kind(String(k_v)).is_empty():
			return String(k_v)
	zzt = LoadTrace.zz(zzt, "town_own.gd _host_kind:814")
	return ""


func _rival_biz(tl: Object, lv: Node, sid: String, kind: String, not_bid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for b_v: Variant in (tl.call(&"businesses", lv) as Array):
		var b: Dictionary = b_v
		if String(b["sid"]) == sid and String(b["kind"]) == kind and String(b["bid"]) != not_bid:
			return b
	zzt = LoadTrace.zz(zzt, "town_own.gd _rival_biz:822")
	return {}


func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd extra_choices:827")
	if lv == null or lv.get(&"session") == null:
		return out
	zzt = LoadTrace.zz(zzt, "town_own.gd extra_choices:829")
	var bid := String(biz.get("bid", ""))
	zzt = LoadTrace.zz(zzt, "town_own.gd extra_choices:830")
	var mw := _money_word()
	zzt = LoadTrace.zz(zzt, "town_own.gd extra_choices:831")
	var rec := record(lv) if _has_rec(lv) else blank_record()
	zzt = LoadTrace.zz(zzt, "town_own.gd extra_choices:832")
	if _has_rec(lv):
		sync(tl, lv, rec)
		inject(tl, lv, rec)
	zzt = LoadTrace.zz(zzt, "town_own.gd extra_choices:835")
	if bool(biz.get("visiting", false)):       # gone tomorrow: nobody buys a stall that leaves
		return out
	zzt = LoadTrace.zz(zzt, "town_own.gd extra_choices:837")
	if owns(rec, bid):
		out.append(_manage_choice(rec, bid, word("manage")))
	else:
		var crises: Array = tl.call(&"crises_at", lv, String(biz.get("sid", ""))) as Array
		var why := willing(_seed(lv), biz, st, crises)
		if why != "":
			var price := sale_price(biz, crises, why == "sale")
			var v := {"price": price, "money": mw, "keeper": String(biz.get("keeper", ""))}
			var hint_key := "ask_buy_hint" if why == "friend" else ("ask_buy_hint_crisis" if why == "crisis" else "ask_buy_hint_sale")
			out.append({"id": "%s:buy:%s" % [PART, bid], "text": TownModel.fill(word("ask_buy"), v),
				"enabled": TownLife.money_of(lv.get(&"session"), _slot(lv)) >= price, "hint": TownModel.fill(word(hint_key), v)})
		if TownOwnTrade.lease_ok(st, why):
			var full := sale_price(biz, crises, why == "sale")
			var terms := {"down": TownOwnTrade.down_of(full), "rent": TownOwnTrade.rent_of(full), "money": mw, "keeper": String(biz.get("keeper", "")),
				"weeks": int(cfg("lease").get("down_weeks", 4))}
			out.append({"id": "%s:lease:%s" % [PART, bid], "text": TownModel.fill(word("ask_lease"), terms),
				"enabled": TownLife.money_of(lv.get(&"session"), _slot(lv)) >= int(terms["down"]), "hint": TownModel.fill(word("ask_lease_hint"), terms)})
	zzt = LoadTrace.zz(zzt, "town_own.gd extra_choices:854")
	var sid := String(biz.get("sid", ""))
	zzt = LoadTrace.zz(zzt, "town_own.gd extra_choices:855")
	if String(biz.get("kind", "")) == _host_kind(tl, lv, sid):
		for obid: String in (rec.get("owned", {}) as Dictionary).keys():
			var e := entry(rec, obid)
			if bool(e.get("founded", false)) and String(e["sid"]) == sid and obid != bid:
				out.append(_manage_choice(rec, obid, TownModel.fill(word("manage_other"), {"name": String(e.get("name", ""))})))
		out.append({"id": "%s:found:%s" % [PART, sid], "text": word("found"), "enabled": true, "hint": word("found_hint")})
	zzt = LoadTrace.zz(zzt, "town_own.gd extra_choices:861")
	return out


func _manage_choice(rec: Dictionary, bid: String, text: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var e := entry(rec, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd _manage_choice:866")
	var led: Array = e.get("ledger", []) as Array
	zzt = LoadTrace.zz(zzt, "town_own.gd _manage_choice:867")
	var hint := word("manage_hint_new")
	zzt = LoadTrace.zz(zzt, "town_own.gd _manage_choice:868")
	if not led.is_empty():
		hint = TownModel.fill(word("manage_hint"), {"net": int((led.back() as Dictionary)["net"]), "till": int(e.get("till", 0)), "money": _money_word()})
	zzt = LoadTrace.zz(zzt, "town_own.gd _manage_choice:870")
	return {"id": "%s:manage:%s" % [PART, bid], "text": text, "enabled": true, "hint": hint}


## Card choices "own:<verb>:<arg>": buy, manage, collect, markup, staff, hire, fire, rival, buyout, sabotage, sell,
## found, open; lease, store, put, take, leave (sell up or give back), leave_yes.
func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rest := id.substr(PART.length() + 1)
	zzt = LoadTrace.zz(zzt, "town_own.gd choose:877")
	var c := rest.find(":")
	zzt = LoadTrace.zz(zzt, "town_own.gd choose:878")
	var verb := rest.substr(0, c) if c >= 0 else rest
	zzt = LoadTrace.zz(zzt, "town_own.gd choose:879")
	var arg := rest.substr(c + 1) if c >= 0 else ""
	zzt = LoadTrace.zz(zzt, "town_own.gd choose:880")
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd choose:881")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_own.gd choose:882")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd choose:883")
	var seed := _seed(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd choose:884")
	var money := TownLife.money_of(s, slot)
	zzt = LoadTrace.zz(zzt, "town_own.gd choose:885")
	var mw := _money_word()
	zzt = LoadTrace.zz(zzt, "town_own.gd choose:886")
	var day := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd choose:887")
	match verb:
		"buy":
			var b: Dictionary = tl.call(&"business", lv, arg) as Dictionary
			if b.is_empty():
				return {"ok": false, "text": ""}
			var st: Dictionary = tl.call(&"state_of", lv, b) as Dictionary
			var crises: Array = tl.call(&"crises_at", lv, String(b["sid"])) as Array
			var why := willing(seed, b, st, crises)
			if why == "":
				return _main(tl, lv, {"ok": false, "text": word("not_willing")})
			var price := sale_price(b, crises, why == "sale")
			var r := buy(rec, seed, slot, b, money, price, day, _rival_biz(tl, lv, String(b["sid"]), String(b["kind"]), arg))
			if not bool(r["ok"]):
				return _main(tl, lv, {"ok": false, "text": TownModel.fill(word("short"), {"price": price, "money": mw}) if String(r.get("why", "")) == "short" else ""})
			tl.call(&"pay", lv, -int(r["paid"]))
			return page(tl, lv, arg, TownModel.fill(word("bought"), {"price": price, "money": mw, "name": String(b["name"]), "keeper": String(b["keeper"])}), r)
		"lease":
			var b: Dictionary = tl.call(&"business", lv, arg) as Dictionary
			if b.is_empty():
				return {"ok": false, "text": ""}
			var crises: Array = tl.call(&"crises_at", lv, String(b["sid"])) as Array
			var st: Dictionary = tl.call(&"state_of", lv, b) as Dictionary
			var why := willing(seed, b, st, crises)
			if not TownOwnTrade.lease_ok(st, why):
				return _main(tl, lv, {"ok": false, "text": word("not_willing")})
			var price := sale_price(b, crises, why == "sale")
			var r := TownOwnTrade.lease(rec, seed, slot, b, money, price, day, _rival_biz(tl, lv, String(b["sid"]), String(b["kind"]), arg))
			if not bool(r["ok"]):
				return _main(tl, lv, {"ok": false, "text": TownModel.fill(word("short"), {"price": TownOwnTrade.down_of(price), "money": mw}) if String(r.get("why", "")) == "short" else ""})
			tl.call(&"pay", lv, -int(r["paid"]))
			return page(tl, lv, arg, TownModel.fill(word("leased"), {"down": int(r["paid"]), "money": mw, "name": String(b["name"]), "keeper": String(b["keeper"])}), r)
		"store":
			return store_page(tl, lv, arg, "", {"ok": owns(rec, arg)})
		"put", "take":
			var i := arg.find(":")
			var good := arg.substr(0, i)
			var sbid := arg.substr(i + 1)
			if not owns(rec, sbid) or not (good in TownOwnTrade.buys(entry(rec, sbid))):
				return {"ok": false, "text": word("not_yours")}
			var moved := TownOwnTrade.move(lv, slot, sbid, good, int(cfg("trade").get("lot", 5)), verb == "put")
			var gv := {"n": moved, "good": String(tl.call(&"_good_words", lv, good))}
			var txt := TownModel.fill(word("put_done" if verb == "put" else "take_done"), gv) if moved > 0 else word("store_full")
			return store_page(tl, lv, sbid, txt, {"ok": moved > 0, "moved": moved})
		"leave":
			return leave_page(tl, lv, arg, {"ok": owns(rec, arg)})
		"leave_yes":
			if not owns(rec, arg):
				return {"ok": false, "text": word("not_yours")}
			sync(tl, lv, rec)
			if not owns(rec, arg):
				return _main(tl, lv, {"ok": false, "text": word("not_yours")})
			var e := entry(rec, arg)
			var got := resale_of(tl, lv, e)
			var leased := int(e.get("rent", 0)) > 0
			if got <= 0 and not leased:
				return leave_page(tl, lv, arg, {"ok": false})
			var till := int(collect(rec, arg)["amount"])
			_part_with(tl, lv, rec, arg, true)
			tl.call(&"pay", lv, got + till)
			return _main(tl, lv, {"ok": true, "amount": got + till, "text": TownModel.fill(word("gave_back" if leased else "sold_up"),
				{"offer": got, "till": till, "money": mw, "name": String(e.get("name", ""))})})
		"manage":
			if not owns(rec, arg):
				return {"ok": false, "text": word("not_yours")}
			sync(tl, lv, rec)
			return page(tl, lv, arg, "", {"ok": true})
		"collect":
			var r := collect(rec, arg)
			if bool(r["ok"]):
				tl.call(&"pay", lv, int(r["amount"]))
			return _after(tl, lv, arg, r, TownModel.fill(word("collected"), {"till": int(r.get("amount", 0)), "money": mw}) if bool(r["ok"]) else word("till_empty"))
		"markup":
			var i := arg.find(":")
			var m := arg.substr(0, i)
			var mbid := arg.substr(i + 1)
			var r := set_markup(rec, mbid, m)
			return _after(tl, lv, mbid, r, TownModel.fill(word("markup_set"), {"markup": _markup_word(m)}))
		"staff":
			return staff_page(tl, lv, arg, "", {"ok": owns(rec, arg)})
		"hire":
			var i := arg.find(":")
			var n := int(arg.substr(0, i))
			var hbid := arg.substr(i + 1)
			if not owns(rec, hbid):
				return {"ok": false, "text": word("not_yours")}
			var apps := applicants(seed, slot, entry(rec, hbid), week_of(day))
			if n < 0 or n >= apps.size():
				return {"ok": false, "text": ""}
			var r := hire(rec, hbid, apps[n] as Dictionary)
			var txt := TownModel.fill(word("hired"), {"who": String((apps[n] as Dictionary)["name"])}) if bool(r["ok"]) else word("staff_full")
			return staff_page(tl, lv, hbid, txt, r)
		"fire":
			var i := arg.find(":")
			var fbid := arg.substr(i + 1)
			var r := fire(rec, fbid, int(arg.substr(0, i)))
			if not bool(r["ok"]) and String(r.get("why", "")) == "not_yours":
				return {"ok": false, "text": word("not_yours")}
			return staff_page(tl, lv, fbid, TownModel.fill(word("fired"), {"who": String(r.get("who", ""))}) if bool(r["ok"]) else "", r)
		"rival":
			return rival_page(tl, lv, arg, "", {"ok": owns(rec, arg)})
		"buyout":
			var r := buyout(rec, arg, money)
			if bool(r["ok"]):
				tl.call(&"pay", lv, -int(r["paid"]))
			var e := entry(rec, arg)
			var rn := String((e.get("rival", {}) as Dictionary).get("name", ""))
			var txt := TownModel.fill(word("bought_out"), {"rival": rn}) if bool(r["ok"]) \
				else (TownModel.fill(word("short"), {"price": buyout_price(e), "money": mw}) if String(r.get("why", "")) == "short" else "")
			return _after(tl, lv, arg, r, txt)
		"sabotage":
			var r := sabotage(rec, seed, slot, arg, week_of(day))
			var txt := ""
			if bool(r["ok"]):
				txt = word("sabotage_won") if bool(r["won"]) else word("sabotage_lost")
				if not bool(r["won"]):
					_caught(tl, lv, biz)
			elif String(r.get("why", "")) == "done":
				txt = word("sabotage_done")
			return _after(tl, lv, arg, r, txt) if String(r.get("why", "")) == "not_yours" else rival_page(tl, lv, arg, txt, r)
		"sell":
			var founded := bool(entry(rec, arg).get("founded", false))
			if int(entry(rec, arg).get("offer", 0)) > 0:
				TownOwnTrade.empty_store(lv, slot, arg, true)
			var r := accept_offer(rec, arg)
			if not bool(r["ok"]):
				return _after(tl, lv, arg, r, "")
			tl.call(&"pay", lv, int(r["amount"]))
			if founded:
				_uninject(tl, lv, arg)
				TownOwnTrade.show_stall(lv, rec["owned"] as Dictionary)
			return _main(tl, lv, {"ok": true, "text": TownModel.fill(word("sold"), {"offer": int(r["amount"]), "money": mw}), "amount": int(r["amount"])})
		"found":
			return found_page(tl, lv, arg, "")
		"open":
			var i := arg.find(":")
			return open_business(tl, lv, arg.substr(0, i), arg.substr(i + 1))
	zzt = LoadTrace.zz(zzt, "town_own.gd choose:1023")
	return {"ok": false, "text": ""}


func _main(tl: Object, lv: Node, out: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	tl.call(&"present_main", lv, String(out.get("text", "")))
	zzt = LoadTrace.zz(zzt, "town_own.gd _main:1028")
	return out


## After a manage action: refused when not owned, else the manage page again with `text`.
func _after(tl: Object, lv: Node, bid: String, r: Dictionary, text: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if String(r.get("why", "")) == "not_yours":
		return {"ok": false, "text": word("not_yours")}
	zzt = LoadTrace.zz(zzt, "town_own.gd _after:1035")
	return page(tl, lv, bid, text, r)


func _caught(tl: Object, lv: Node, biz: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var sb := cfg("rival").get("sabotage", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd _caught:1040")
	var st: Dictionary = tl.call(&"state_of", lv, biz) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd _caught:1041")
	var effs: Array = [{"law": String(sb.get("law", ""))}, {"fame": int(sb.get("fame", 0))}]
	zzt = LoadTrace.zz(zzt, "town_own.gd _caught:1042")
	tl.call(&"apply_effects", lv, biz, st, effs)
	zzt = LoadTrace.zz(zzt, "town_own.gd _caught:1043")
	TownLifeLog.of(lv.get(&"session")).set_biz(_slot(lv), String(biz["bid"]), st)


static func _markup_word(m: String) -> String:
	var zzt := Time.get_ticks_usec()
	return _trait("markup_words", m)


static func _trait(key: String, t: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(((doc().get("words", {}) as Dictionary).get(key, {}) as Dictionary).get(t, t))


static func _noun(kind_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((TownCatalog.kind(kind_id).get("words", {}) as Dictionary).get("noun", ""))


## What the house did yesterday, one line a day (QA ROWS_3 V109: the page said the same sentence for six days). Built
## from the entry as it stands: who works there, its prices, its rival. The lines are walked through day by day, so none
## comes twice in a week. "" on the day it became his, and in a theme without the words.
static func day_line(e: Dictionary, day: int) -> String:
	var zzt := Time.get_ticks_usec()
	var since := int(e.get("since", 0))
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1063")
	if day <= since:
		return ""
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1065")
	var own: Dictionary = doc().get("words", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1066")
	var src: Dictionary = own.get("day_lines", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1067")
	var pool: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1068")
	pool.append_array(src.get("any", []) as Array)
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1069")
	pool.append_array(src.get(String(e.get("markup", "fair")), []) as Array)
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1070")
	var staff: Array = e.get("staff", []) as Array
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1071")
	if staff.is_empty():
		pool.append_array(src.get("alone", []) as Array)
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1073")
	for w_v: Variant in staff:
		var w := w_v as Dictionary
		for t: String in (src.get(String(w.get("trait", "")), []) as Array):
			pool.append(t.replace("{who}", String(w.get("name", ""))))
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1077")
	var rv: Dictionary = e.get("rival", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1078")
	if not rv.is_empty() and not bool(rv.get("gone", false)):
		for t2: String in (src.get("rival_" + String(rv.get("markup", "fair")), []) as Array):
			pool.append(t2.replace("{rival}", String(rv.get("name", ""))))
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1081")
	if pool.is_empty():
		return ""
	# Three steps at a time through a list whose length three does not divide: what is his own comes in among the rest.
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1084")
	var n := pool.size()
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1085")
	var stride := 3 if n % 3 != 0 else (1 if n % 2 == 0 else 2)
	zzt = LoadTrace.zz(zzt, "town_own.gd day_line:1086")
	return String(pool[posmod(_ent(0, String(e.get("bid", ""))) + (day - since) * stride, n)])


## The few lines of how the weeks went (newest first), the week that runs or (`day`) what yesterday brought, the rival, a buyer's offer.
static func summary(e: Dictionary, town_name: String, running := "", day := -1) -> String:
	var zzt := Time.get_ticks_usec()
	var mw := _money_word()
	zzt = LoadTrace.zz(zzt, "town_own.gd summary:1092")
	var lines: Array[String] = []
	zzt = LoadTrace.zz(zzt, "town_own.gd summary:1093")
	if running != "":
		lines.append(running)
	zzt = LoadTrace.zz(zzt, "town_own.gd summary:1095")
	var led: Array = (e.get("ledger", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "town_own.gd summary:1096")
	led.reverse()
	zzt = LoadTrace.zz(zzt, "town_own.gd summary:1097")
	for l: Dictionary in led:
		var theft := TownModel.fill(word("theft_part"), {"theft": int(l["theft"])}) if int(l["theft"]) > 0 else ""
		var line := TownModel.fill(word("week_line"), {"week": int(l["week"]) - week_of(int(e.get("since", 0))) + 1, "takings": int(l["takings"]), "wages": int(l["wages"]), "tax": int(l["tax"]),
			"theft": theft, "net_word": word("net_gain") if int(l["net"]) >= 0 else word("net_loss"), "net": absi(int(l["net"])), "money": mw})
		for k: String in ["goods", "rent", "robbed"]:
			if int(l.get(k, 0)) > 0:
				line += " " + TownModel.fill(word("week_" + k), {"n": int(l[k]), "money": mw})
		var hard: Array = (l.get("hard", []) as Array).map(func(c: Variant) -> String: return _trait("hard", String(c)))
		if not hard.is_empty():
			var last := String(hard.pop_back())
			line += " " + TownModel.fill(word("hard_line"), {"what": last if hard.is_empty() else word("hard_and") % [", ".join(PackedStringArray(hard)), last]})
		if String(l.get("quit", "")) != "":
			line += " " + TownModel.fill(word("staff_quit"), {"who": String(l["quit"])})
		lines.append(line)
	zzt = LoadTrace.zz(zzt, "town_own.gd summary:1111")
	if led.is_empty():
		lines.append(word("page_body_new"))
	zzt = LoadTrace.zz(zzt, "town_own.gd summary:1113")
	var yesterday := day_line(e, day) if running == "" else ""          # the running week tells of yesterday itself (day_note)
	zzt = LoadTrace.zz(zzt, "town_own.gd summary:1114")
	if yesterday != "":
		lines.append(yesterday)
	zzt = LoadTrace.zz(zzt, "town_own.gd summary:1116")
	var r: Dictionary = e.get("rival", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd summary:1117")
	if r.is_empty():
		lines.append(TownModel.fill(word("no_rival"), {"town": town_name}))
	else:
		var rs := word("rival_gone") if bool(r.get("gone", false)) else word("rival_" + String(r.get("markup", "fair")))
		lines.append(TownModel.fill(word("rival_line"), {"rival": String(r.get("name", "")), "rival_state": rs}))
	zzt = LoadTrace.zz(zzt, "town_own.gd summary:1122")
	if int(e.get("offer", 0)) > 0:
		lines.append(TownModel.fill(word("offer_line"), {"offer": int(e["offer"]), "money": mw}))
	zzt = LoadTrace.zz(zzt, "town_own.gd summary:1124")
	return "\n".join(lines)


## The week that runs, from its second day on: about how much has come in, and something of yesterday (`days`). "" on the
## first day, when nothing has happened yet.
static func running_line(e: Dictionary, today: int, ctx: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var week := week_of(today)
	zzt = LoadTrace.zz(zzt, "town_own.gd running_line:1131")
	var from := maxi(int(e.get("since", 0)), week * int(cfg("week").get("days", 7)))
	zzt = LoadTrace.zz(zzt, "town_own.gd running_line:1132")
	var of := (week + 1) * int(cfg("week").get("days", 7)) - from
	zzt = LoadTrace.zz(zzt, "town_own.gd running_line:1133")
	var gone := today - from
	zzt = LoadTrace.zz(zzt, "town_own.gd running_line:1134")
	if gone <= 0:
		return ""
	zzt = LoadTrace.zz(zzt, "town_own.gd running_line:1136")
	var taken := int(week_result(e, week, ctx)["takings"]) * gone / maxi(1, of)
	zzt = LoadTrace.zz(zzt, "town_own.gd running_line:1137")
	return (TownModel.fill(word("running_line"), {"day": gone + 1, "of": of, "taken": taken}) + " " + day_note(e, today, ctx)).strip_edges()


## What the book says of the day before `today`: the lines that fit the business as it stands, in this business's own
## order, one after the other day by day, so that no two days running say the same.
static func day_note(e: Dictionary, today: int, ctx: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var fit: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd day_note:1144")
	var rows: Array = doc().get("days", []) as Array
	zzt = LoadTrace.zz(zzt, "town_own.gd day_note:1145")
	var ent := _ent(int(ctx.get("slot", 0)), String(e.get("bid", "")))
	zzt = LoadTrace.zz(zzt, "town_own.gd day_note:1146")
	for i in rows.size():
		var who := _fits((rows[i] as Dictionary).get("if", {}) as Dictionary, e, ctx.get("crises", []) as Array)
		if who != "no":
			fit.append([RealmRng.draw_f01(int(ctx.get("seed", 1)), ent, RealmRng.STREAM_TWN_ACT, K_DAY + i, 0), String((rows[i] as Dictionary)["text"]), who])
	zzt = LoadTrace.zz(zzt, "town_own.gd day_note:1150")
	if fit.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "town_own.gd day_note:1152")
	fit.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	zzt = LoadTrace.zz(zzt, "town_own.gd day_note:1153")
	var r: Array = fit[posmod(today, fit.size())]
	zzt = LoadTrace.zz(zzt, "town_own.gd day_note:1154")
	return TownModel.fill(String(r[1]), {"who": String(r[2]), "rival": String((e.get("rival", {}) as Dictionary).get("name", ""))})


## The hand a day's line is about ("" for none), or "no" when the line does not fit.
static func _fits(cond: Dictionary, e: Dictionary, crises: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var staff: Array = e.get("staff", []) as Array
	zzt = LoadTrace.zz(zzt, "town_own.gd _fits:1160")
	var rival: Dictionary = e.get("rival", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd _fits:1161")
	var there := not rival.is_empty() and not bool(rival.get("gone", false))
	zzt = LoadTrace.zz(zzt, "town_own.gd _fits:1162")
	if cond.has("nobody") and not staff.is_empty() or cond.has("markup") and String(cond["markup"]) != String(e.get("markup", "fair")) \
			or cond.has("rival") and not there or cond.has("rival_markup") and (not there or String(rival.get("markup", "fair")) != String(cond["rival_markup"])) \
			or cond.has("crisis") and not crises.has(String(cond["crisis"])):
		return "no"
	zzt = LoadTrace.zz(zzt, "town_own.gd _fits:1166")
	if not cond.has("trait"):
		return ""
	zzt = LoadTrace.zz(zzt, "town_own.gd _fits:1168")
	for s: Dictionary in staff:
		if String(s.get("trait", "")) == String(cond["trait"]):
			return String(s.get("name", ""))
	zzt = LoadTrace.zz(zzt, "town_own.gd _fits:1171")
	return "no"


## The business's page: how the weeks went, the till, prices, staff, the rival.
func page(tl: Object, lv: Node, bid: String, extra: String, out: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1177")
	if not owns(rec, bid):
		return {"ok": false, "text": word("not_yours")}
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1179")
	var e := entry(rec, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1180")
	e["seen"] = week_of(TownLife.today(lv))      # he looked at the books
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1181")
	TownOwnTrade.bind(lv, e)
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1182")
	var mw := _money_word()
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1183")
	var town: Dictionary = tl.call(&"town_of", lv, String(e["sid"])) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1184")
	var body := summary(e, String(town.get("name", "")), running_line(e, TownLife.today(lv), _ctx(tl, lv, e)), TownLife.today(lv))
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1185")
	if extra != "":
		body = extra + "\n\n" + body
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1187")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1188")
	var till := int(e.get("till", 0))
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1189")
	choices.append({"id": "%s:collect:%s" % [PART, bid], "text": TownModel.fill(word("collect"), {"till": till, "money": mw}), "enabled": till > 0, "hint": word("collect_hint")})
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1190")
	for m_v: Variant in (cfg("markup").get("order", []) as Array):
		var m := String(m_v)
		choices.append({"id": "%s:markup:%s:%s" % [PART, m, bid], "text": TownModel.fill(word("set_markup"), {"markup": _markup_word(m)}),
			"enabled": m != String(e.get("markup", "fair")), "hint": word("set_markup_hint_" + m)})
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1194")
	choices.append({"id": "%s:staff:%s" % [PART, bid], "text": word("staff_page"), "enabled": true,
		"hint": TownModel.fill(word("staff_page_hint"), {"n": (e.get("staff", []) as Array).size()})})
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1196")
	if TownOwnTrade.ledger_of(lv, _slot(lv)) != null and not TownOwnTrade.buys(e).is_empty():
		choices.append({"id": "%s:store:%s" % [PART, bid], "text": word("store"), "enabled": true,
			"hint": TownModel.fill(word("store_hint"), {"n": TownOwnTrade.store_total(lv, _slot(lv), bid)})})
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1199")
	if can_deal_rival(e):
		choices.append({"id": "%s:rival:%s" % [PART, bid], "text": TownModel.fill(word("rival_page"), {"rival": String((e["rival"] as Dictionary)["name"])}),
			"enabled": true, "hint": TownModel.fill(word("rival_page_hint"), {"share": rival_share_bp(e) / 100})})
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1202")
	if int(e.get("offer", 0)) > 0:
		choices.append({"id": "%s:sell:%s" % [PART, bid], "text": TownModel.fill(word("sell_offer"), {"offer": int(e["offer"]), "money": mw}),
			"enabled": true, "hint": word("sell_offer_hint")})
	else:
		choices.append({"id": "%s:leave:%s" % [PART, bid], "text": word("leave_lease" if int(e.get("rent", 0)) > 0 else "leave"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1207")
	choices.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1208")
	var r: Dictionary = e.get("rival", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1209")
	var facts: Array = [
		{"k": word("fact_till"), "v": "%d %s" % [till, mw]},
		{"k": word("fact_markup"), "v": _markup_word(String(e.get("markup", "fair")))},
		{"k": word("fact_staff"), "v": str((e.get("staff", []) as Array).size())},
		{"k": word("fact_hold"), "v": "%d %s" % [TownLife.money_of(lv.get(&"session"), _slot(lv)), mw]},
	]
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1215")
	if int(e.get("rent", 0)) > 0:
		facts.append({"k": word("fact_rent"), "v": "%d %s" % [int(e["rent"]), mw]})
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1217")
	if not r.is_empty():
		facts.append({"k": word("fact_rival"), "v": String(r.get("name", ""))})
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1219")
	var v := {"name": String(e.get("name", "")), "noun": _noun(String(e["kind"])), "manager": manager_of(e)}
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1220")
	tl.call(&"show_page", lv, PART, {"title": TownModel.fill(word("page_title"), v), "subtitle": TownModel.fill(word("page_sub"), v), "body": body,
		"facts": facts, "choices": choices, "show_hints": true})
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1222")
	out["text"] = extra
	zzt = LoadTrace.zz(zzt, "town_own.gd page:1223")
	return out


func staff_page(tl: Object, lv: Node, bid: String, extra: String, out: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1228")
	if not owns(rec, bid):
		return {"ok": false, "text": word("not_yours")}
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1230")
	var e := entry(rec, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1231")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1232")
	var i := 0
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1233")
	for s: Dictionary in (e.get("staff", []) as Array):
		var t := String(s.get("trait", "honest"))
		var v := {"who": String(s.get("name", "")), "trait_word": _trait("trait_words", t), "wage": int(s.get("wage", 0)), "trait_hint": _trait("trait_hints", t)}
		choices.append({"id": "%s:fire:%d:%s" % [PART, i, bid], "text": TownModel.fill(word("staff_row"), v), "enabled": true, "hint": TownModel.fill(word("staff_row_hint"), v)})
		i += 1
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1238")
	var full := (e.get("staff", []) as Array).size() >= int(cfg("staff").get("max", 3))
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1239")
	var j := 0
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1240")
	for a: Dictionary in applicants(_seed(lv), _slot(lv), e, week_of(TownLife.today(lv))):
		var t := String(a["trait"])
		var v := {"who": String(a["name"]), "trait_word": _trait("trait_words", t), "wage": int(a["wage"]), "trait_hint": _trait("trait_hints", t)}
		choices.append({"id": "%s:hire:%d:%s" % [PART, j, bid], "text": TownModel.fill(word("hire_row"), v), "enabled": not full,
			"hint": word("staff_full") if full else TownModel.fill(word("hire_row_hint"), v)})
		j += 1
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1246")
	choices.append({"id": "%s:manage:%s" % [PART, bid], "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1247")
	var vv := {"name": String(e.get("name", ""))}
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1248")
	tl.call(&"show_page", lv, PART, {"title": TownModel.fill(word("staff_title"), vv), "subtitle": manager_of(e),
		"body": (extra + "\n\n" if extra != "" else "") + word("staff_body"), "facts": [], "choices": choices, "show_hints": true})
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1250")
	out["text"] = extra
	zzt = LoadTrace.zz(zzt, "town_own.gd staff_page:1251")
	return out


## The storeroom: what lies there, what the pack could add (the goods the kind trades in), a lot at a time.
func store_page(tl: Object, lv: Node, bid: String, extra: String, out: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1257")
	if not owns(rec, bid):
		return {"ok": false, "text": word("not_yours")}
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1259")
	var e := entry(rec, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1260")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1261")
	var sf: Object = (lv.get(&"session") as Object).get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1262")
	var have := TownOwnTrade.store_view(lv, slot, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1263")
	var prices := TownOwnTrade.town_prices(lv.get(&"session"), e, TownOwnTrade.buys(e))
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1264")
	var lot := int(cfg("trade").get("lot", 5))
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1265")
	var space := int(cfg("trade").get("store_max", 40)) - TownOwnTrade.store_total(lv, slot, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1266")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1267")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1268")
	for g_v: Variant in TownOwnTrade.buys(e):
		var g := String(g_v)
		var carried := int(sf.call(&"goods_of", slot, StringName(g))) if sf != null else 0
		var there := int(have.get(g, 0))
		var v := {"good": String(tl.call(&"_good_words", lv, g)), "carry": carried, "there": there, "price": int((prices.get(g, {}) as Dictionary).get("pay", 0)),
			"money": _money_word()}
		if there > 0:
			facts.append({"k": v["good"], "v": str(there)})
		if carried > 0:
			v["n"] = clampi(mini(lot, space), 1, carried)
			choices.append({"id": "%s:put:%s:%s" % [PART, g, bid], "text": TownModel.fill(word("put"), v), "enabled": space > 0,
				"hint": TownModel.fill(word("put_hint"), v) if space > 0 else word("store_full")})
		if there > 0:
			v["n"] = mini(lot, there)
			choices.append({"id": "%s:take:%s:%s" % [PART, g, bid], "text": TownModel.fill(word("take"), v), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1283")
	var body := word("store_body") if not choices.is_empty() else word("store_none")
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1284")
	choices.append({"id": "%s:manage:%s" % [PART, bid], "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1285")
	tl.call(&"show_page", lv, PART, {"title": TownModel.fill(word("store_title"), {"name": String(e.get("name", ""))}), "subtitle": manager_of(e),
		"body": (extra + "\n\n" if extra != "" else "") + body, "facts": facts, "choices": choices, "show_hints": true})
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1287")
	out["text"] = extra
	zzt = LoadTrace.zz(zzt, "town_own.gd store_page:1288")
	return out


## What a buyer would give for `e` today (0: leased, or nobody asks yet).
func resale_of(tl: Object, lv: Node, e: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var b: Dictionary = {} if bool(e.get("founded", false)) else tl.call(&"business", lv, String(e.get("bid", ""))) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd resale_of:1294")
	var now := sale_price(b, tl.call(&"crises_at", lv, String(e.get("sid", ""))) as Array) if not b.is_empty() else 0
	zzt = LoadTrace.zz(zzt, "town_own.gd resale_of:1295")
	return TownOwnTrade.resale(e, now, week_of(TownLife.today(lv)))


## Selling up, or giving a leased shop back: the terms, and a yes.
func leave_page(tl: Object, lv: Node, bid: String, out: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd leave_page:1301")
	if not owns(rec, bid):
		return {"ok": false, "text": word("not_yours")}
	zzt = LoadTrace.zz(zzt, "town_own.gd leave_page:1303")
	var e := entry(rec, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd leave_page:1304")
	var leased := int(e.get("rent", 0)) > 0
	zzt = LoadTrace.zz(zzt, "town_own.gd leave_page:1305")
	var v := {"offer": resale_of(tl, lv, e), "till": int(e.get("till", 0)), "money": _money_word(), "name": String(e.get("name", ""))}
	zzt = LoadTrace.zz(zzt, "town_own.gd leave_page:1306")
	var body := word("leave_body_lease" if leased else ("leave_body" if int(v["offer"]) > 0 else "leave_early"))
	zzt = LoadTrace.zz(zzt, "town_own.gd leave_page:1307")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd leave_page:1308")
	if leased or int(v["offer"]) > 0:
		choices.append({"id": "%s:leave_yes:%s" % [PART, bid], "text": TownModel.fill(word("leave_yes_lease" if leased else "leave_yes"), v), "enabled": true, "hint": word("leave_yes_hint")})
	zzt = LoadTrace.zz(zzt, "town_own.gd leave_page:1310")
	choices.append({"id": "%s:manage:%s" % [PART, bid], "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_own.gd leave_page:1311")
	tl.call(&"show_page", lv, PART, {"title": String(v["name"]), "subtitle": manager_of(e), "body": TownModel.fill(body, v), "facts": [], "choices": choices, "show_hints": true})
	zzt = LoadTrace.zz(zzt, "town_own.gd leave_page:1312")
	out["text"] = ""
	zzt = LoadTrace.zz(zzt, "town_own.gd leave_page:1313")
	return out


func rival_page(tl: Object, lv: Node, bid: String, extra: String, out: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_page:1318")
	if not owns(rec, bid):
		return {"ok": false, "text": word("not_yours")}
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_page:1320")
	var e := entry(rec, bid)
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_page:1321")
	var r: Dictionary = e.get("rival", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_page:1322")
	var mw := _money_word()
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_page:1323")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_page:1324")
	var v := {"rival": String(r.get("name", "")), "strength": int(r.get("strength", 0)), "price": buyout_price(e), "money": mw}
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_page:1325")
	if can_deal_rival(e):
		choices.append({"id": "%s:markup:low:%s" % [PART, bid], "text": TownModel.fill(word("set_markup"), {"markup": _markup_word("low")}),
			"enabled": String(e.get("markup", "")) != "low", "hint": word("undercut_hint")})
		choices.append({"id": "%s:buyout:%s" % [PART, bid], "text": TownModel.fill(word("buyout"), v),
			"enabled": TownLife.money_of(lv.get(&"session"), _slot(lv)) >= buyout_price(e), "hint": word("buyout_hint")})
		choices.append({"id": "%s:sabotage:%s" % [PART, bid], "text": word("sabotage"),
			"enabled": int(e.get("sab_week", -1)) != week_of(TownLife.today(lv)), "hint": word("sabotage_hint"), "harm": true})
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_page:1332")
	choices.append({"id": "%s:manage:%s" % [PART, bid], "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_page:1333")
	tl.call(&"show_page", lv, PART, {"title": TownModel.fill(word("rival_title"), v), "subtitle": String(e.get("name", "")),
		"body": (extra + "\n\n" if extra != "" else "") + TownModel.fill(word("rival_body"), v), "facts": [], "choices": choices, "show_hints": true})
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_page:1335")
	out["text"] = extra
	zzt = LoadTrace.zz(zzt, "town_own.gd rival_page:1336")
	return out


func found_page(tl: Object, lv: Node, sid: String, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var town: Dictionary = tl.call(&"town_of", lv, sid) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd found_page:1341")
	if town.is_empty():
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_own.gd found_page:1343")
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd found_page:1344")
	var mw := _money_word()
	zzt = LoadTrace.zz(zzt, "town_own.gd found_page:1345")
	var money := TownLife.money_of(lv.get(&"session"), _slot(lv))
	zzt = LoadTrace.zz(zzt, "town_own.gd found_page:1346")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_own.gd found_page:1347")
	for k: String in found_kinds(town):
		var fbid := "%s:%s:%s" % [sid, PART, k]
		if owns(rec, fbid):
			continue
		var cost := found_cost(k, int(town.get("wealth", 1)))
		if cost > money:
			continue
		choices.append({"id": "%s:open:%s:%s" % [PART, sid, k], "text": TownModel.fill(word("found_row"), {"noun": _noun(k), "price": cost, "money": mw}),
			"enabled": true, "hint": word("found_row_hint")})
	zzt = LoadTrace.zz(zzt, "town_own.gd found_page:1356")
	var body := word("found_body") if not choices.is_empty() else word("found_none")
	zzt = LoadTrace.zz(zzt, "town_own.gd found_page:1357")
	choices.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_own.gd found_page:1358")
	tl.call(&"show_page", lv, PART, {"title": TownModel.fill(word("found_title"), {"town": String(town.get("name", ""))}), "subtitle": "",
		"body": (extra + "\n\n" if extra != "" else "") + body, "facts": [{"k": word("fact_hold"), "v": "%d %s" % [money, mw]}],
		"choices": choices, "show_hints": true})
	zzt = LoadTrace.zz(zzt, "town_own.gd found_page:1361")
	return {"ok": true, "text": extra}


## A free frontage in `town` for a founded business: a building of a frontage type no business stands in (region
## towns), or Belorgard's found.valley_frontage at its landmark. {} when none is free.
func frontage(tl: Object, lv: Node, town: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var used: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_own.gd frontage:1368")
	for b_v: Variant in (tl.call(&"businesses", lv) as Array):
		used[String((b_v as Dictionary).get("building_id", ""))] = true
	zzt = LoadTrace.zz(zzt, "town_own.gd frontage:1370")
	for e_v: Variant in (record(lv).get("owned", {}) as Dictionary).values():
		used[String((e_v as Dictionary).get("building_id", ""))] = true
	zzt = LoadTrace.zz(zzt, "town_own.gd frontage:1372")
	for t_v: Variant in (TownCatalog.top().get("frontage_types", []) as Array):
		for b_v: Variant in (town.get("buildings", []) as Array):
			var b: Dictionary = b_v
			if String(b.get("type", "")) == String(t_v) and not used.has(String(b.get("id", ""))):
				return {"building_id": String(b.get("id", "")), "pos": b.get("pos", Vector3.ZERO)}
	zzt = LoadTrace.zz(zzt, "town_own.gd frontage:1377")
	if String(town.get("sid", "")) == TownLife.VALLEY_SID:
		var at := valley_front(lv)
		if not used.has(valley_front_id()) and not at.is_empty():
			return {"building_id": valley_front_id(), "pos": at[0]}
	zzt = LoadTrace.zz(zzt, "town_own.gd frontage:1381")
	return {}


func open_business(tl: Object, lv: Node, sid: String, kind_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var town: Dictionary = tl.call(&"town_of", lv, sid) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1386")
	if town.is_empty():
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1388")
	var fr := frontage(tl, lv, town)
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1389")
	if fr.is_empty():
		return found_page(tl, lv, sid, TownModel.fill(word("no_frontage"), {"town": String(town.get("name", ""))}))
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1391")
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1392")
	var site := TownOwnTrade.stall_site(lv, fr["pos"] as Vector3) if sid == TownLife.VALLEY_SID else {}
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1393")
	var fbiz := founded_biz(town, kind_id, String(fr["building_id"]), site.get("use", fr["pos"]) as Vector3, 90)
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1394")
	var cost := found_cost(kind_id, int(town.get("wealth", 1)))
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1395")
	var r := found(rec, _seed(lv), _slot(lv), town, fbiz, TownLife.money_of(lv.get(&"session"), _slot(lv)), cost, TownLife.today(lv),
		_rival_biz(tl, lv, sid, kind_id, String(fbiz["bid"])))
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1397")
	if not bool(r["ok"]):
		return found_page(tl, lv, sid, TownModel.fill(word("short"), {"price": cost, "money": _money_word()}) if String(r.get("why", "")) == "short" else "")
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1399")
	tl.call(&"pay", lv, -int(r["paid"]))
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1400")
	entry(rec, String(fbiz["bid"]))["stall"] = site.get("stall", [])
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1401")
	inject(tl, lv, rec)
	zzt = LoadTrace.zz(zzt, "town_own.gd open_business:1402")
	return page(tl, lv, String(fbiz["bid"]), TownModel.fill(word("founded"), {"name": String(fbiz["name"])}), r)
