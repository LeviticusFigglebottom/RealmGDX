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
	if reload or _doc.is_empty():
		var v: Variant = _ThemeData.load_json(SUB)
		_doc = v if v is Dictionary else {}
	return _doc


static func cfg(section: String) -> Dictionary:
	return doc().get(section, {}) as Dictionary


static func word(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func _money_word() -> String:
	return String(TownCatalog.top().get("money_word", ""))


static func _arr_i(a: Variant, i: int, dflt: int) -> int:
	if a is Array and not (a as Array).is_empty():
		return int((a as Array)[clampi(i, 0, (a as Array).size() - 1)])
	return dflt


# ------------------------------------------------------------------ the record

static func blank_record() -> Dictionary:
	return {"v": VERSION, "serial": 0, "owned": {}}


## Brings a record read from a save (JSON numbers come back as floats) to its working shape, in place.
static func normalize(rec: Dictionary) -> Dictionary:
	if not rec.has("owned") or not (rec["owned"] is Dictionary):
		rec["owned"] = {}
	var news: Variant = rec.get("news")
	rec["news"] = news if news is Dictionary else {}
	rec["v"] = VERSION
	rec["serial"] = int(rec.get("serial", 0))
	var owned: Dictionary = rec["owned"]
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
	return rec


static func owns(rec: Dictionary, bid: String) -> bool:
	return (rec.get("owned", {}) as Dictionary).has(bid)


static func entry(rec: Dictionary, bid: String) -> Dictionary:
	return (rec.get("owned", {}) as Dictionary).get(bid, {}) as Dictionary


static func week_of(day: int) -> int:
	return int(floor(float(day) / float(maxi(1, int(cfg("week").get("days", 7))))))


static func _ent(slot: int, bid: String) -> int:
	return absi(("own:%d:%s" % [slot, bid]).hash())


# ------------------------------------------------------------------ buying and founding

## Seeded: the keeper of `biz` has been talking of selling up (world-shared: by the business, not the slot).
static func for_sale(seed: int, biz: Dictionary) -> bool:
	var p := float(cfg("buy").get("for_sale_p", 0.15))
	return RealmRng.draw_f01(seed, absi(String(biz.get("bid", "")).hash()), RealmRng.STREAM_TWN_ACT, K_FOR_SALE, 0) < p


## Why the keeper would sell to this slot: "friend", "crisis", "sale", or "" (they would not).
static func willing(seed: int, biz: Dictionary, st: Dictionary, crises: Array) -> String:
	if int(st.get("friend", 0)) >= int(cfg("buy").get("willing_friend", 30)):
		return "friend"
	if not crises.is_empty():
		return "crisis"
	if for_sale(seed, biz):
		return "sale"
	return ""


## What the keeper asks: the kind's till at the town's wealth x price_till_mult + price_wealth_add, cheaper in a
## crisis or when seeded for sale, inside price_min..price_max.
static func sale_price(biz: Dictionary, crises: Array = [], seeded_sale := false) -> int:
	var b := cfg("buy")
	var w := clampi(int(biz.get("wealth", 1)), 0, 3)
	var p := TownModel.till_mean(biz) * int(b.get("price_till_mult", 4)) + _arr_i(b.get("price_wealth_add", []), w, 200)
	if not crises.is_empty():
		p = (p * int(b.get("crisis_bp", BP))) / BP
	if seeded_sale:
		p = (p * int(b.get("for_sale_bp", BP))) / BP
	return clampi(p, int(b.get("price_min", 100)), int(b.get("price_max", 10000)))


## A fresh entry for `biz` (bought or founded). The keeper of a bought business stays on as manager; a rival of the
## same kind is the town's other business of that kind (`rival_biz`) or seeded.
static func new_entry(seed: int, slot: int, biz: Dictionary, paid: int, day: int, founded: bool, rival_biz: Dictionary = {}) -> Dictionary:
	var bid := String(biz.get("bid", ""))
	var ent := _ent(slot, bid)
	var traits := cfg("staff").get("traits", {}) as Dictionary
	var staff: Array = []
	if not founded and String(biz.get("keeper", "")) != "":
		var kt := String(RealmRng.pick_from(cfg("staff").get("keeper_traits", ["honest"]) as Array, seed, ent, RealmRng.STREAM_TWN_ACT, K_KEEPER, 0))
		staff.append({"name": String(biz["keeper"]), "trait": kt, "wage": int((traits.get(kt, {}) as Dictionary).get("wage", 20))})
	var rv := cfg("rival")
	var rival: Dictionary = {}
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
	var p: Variant = biz.get("pos", Vector3.ZERO)
	var pv: Vector3 = p if p is Vector3 else Vector3.ZERO
	return {"bid": bid, "sid": String(biz.get("sid", "")), "kind": String(biz.get("kind", "")), "name": String(biz.get("name", "")),
		"wealth": clampi(int(biz.get("wealth", 1)), 0, 3), "founded": founded, "building_id": String(biz.get("building_id", "")),
		"pos": [pv.x, pv.y, pv.z], "paid": paid, "since": day, "week": week_of(day), "markup": "fair", "till": 0, "staff": staff,
		"rival": rival, "ledger": [], "bad_run": 0, "offer": 0, "sab_week": -1, "serial": 0,
		"town_id": 0, "pop0": 0, "dear0": 0, "rent": 0, "rent_from": 0, "late": 0, "owed": 0, "seen": week_of(day), "stall": []}


## Buying `biz` at `price` with `money` in the purse: refused when short or already owned; else the entry is recorded
## and {ok, paid} says what the caller takes from the purse.
static func buy(rec: Dictionary, seed: int, slot: int, biz: Dictionary, money: int, price: int, day: int, rival_biz: Dictionary = {}) -> Dictionary:
	var bid := String(biz.get("bid", ""))
	if bid == "" or owns(rec, bid):
		return {"ok": false, "paid": 0, "why": "owned"}
	if price <= 0 or money < price:
		return {"ok": false, "paid": 0, "why": "short"}
	(rec["owned"] as Dictionary)[bid] = new_entry(seed, slot, biz, price, day, false, rival_biz)
	return {"ok": true, "paid": price}


## What founding a business of `kind_id` costs in a town of `wealth`: first stock (the kind's till x price_till_mult)
## and the frontage's rent.
static func found_cost(kind_id: String, wealth: int) -> int:
	var f := cfg("found")
	var w := clampi(wealth, 0, 3)
	return TownModel.till_mean({"kind": kind_id, "wealth": w}) * int(f.get("price_till_mult", 2)) + _arr_i(f.get("rent_by_wealth", []), w, 100)


## The kinds a slot could open in `town`: listed in found.kinds, with a file, allowed by the town's tier and wealth.
static func found_kinds(town: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var ti := TownCatalog.tier_index(String(town.get("tier", "village")))
	for k_v: Variant in (cfg("found").get("kinds", []) as Array):
		var k := TownCatalog.kind(String(k_v))
		if k.is_empty():
			continue
		if ti < TownCatalog.tier_index(String(k.get("tier_min", "hamlet"))):
			continue
		if int(town.get("wealth", 1)) < int((k.get("needs", {}) as Dictionary).get("wealth_min", 0)):
			continue
		out.append(String(k_v))
	return out


## The business record of a founded shop of `kind_id` in `town` at `pos` / `building_id`.
static func founded_biz(town: Dictionary, kind_id: String, building_id: String, pos: Vector3, index: int) -> Dictionary:
	var noun := String((TownCatalog.kind(kind_id).get("words", {}) as Dictionary).get("noun", ""))
	var sid := String(town.get("sid", ""))
	return {"bid": "%s:%s:%s" % [sid, PART, kind_id], "kind": kind_id, "sid": sid, "index": index,
		"name": TownModel.fill(word("founded_name"), {"noun": noun, "town": String(town.get("name", ""))}), "keeper": word("owner_keeper"),
		"staff": [], "wealth": clampi(int(town.get("wealth", 1)), 0, 3), "culture": String(town.get("culture", "")),
		"family": String(town.get("family", "")), "building_id": building_id, "pos": pos, "why": "", "town": String(town.get("name", ""))}


## Founding a business (`fbiz`, from founded_biz) at `cost`: refused when short, when the slot already has it, or when
## the kind is not one the town allows.
static func found(rec: Dictionary, seed: int, slot: int, town: Dictionary, fbiz: Dictionary, money: int, cost: int, day: int, rival_biz: Dictionary = {}) -> Dictionary:
	var bid := String(fbiz.get("bid", ""))
	if owns(rec, bid):
		return {"ok": false, "paid": 0, "why": "owned"}
	if not (String(fbiz.get("kind", "")) in found_kinds(town)):
		return {"ok": false, "paid": 0, "why": "kind"}
	if money < cost:
		return {"ok": false, "paid": 0, "why": "short"}
	(rec["owned"] as Dictionary)[bid] = new_entry(seed, slot, fbiz, cost, day, true, rival_biz)
	return {"ok": true, "paid": cost}


# ------------------------------------------------------------------ the week

## The kind's shelf value at a wealth: each row's price x its mean qty (a week's custom at one turn).
static func shelf_value(kind_id: String, wealth: int, crises: Array = []) -> int:
	var v := 0
	for r: Dictionary in TownModel.rows_of({"kind": kind_id, "wealth": wealth}, crises):
		var q: Array = r.get("qty", [1, 1]) as Array
		v += int(r.get("price", 1)) * (int(q[0]) + int(q[1])) / 2
	return v


static func staff_bp(staff: Array) -> int:
	var sc := cfg("staff")
	if staff.is_empty():
		return int(sc.get("none_bp", 4000))
	var traits := sc.get("traits", {}) as Dictionary
	var sum := 0
	for s: Dictionary in staff:
		sum += int((traits.get(String(s.get("trait", "honest")), {}) as Dictionary).get("bp", BP))
	return sum / staff.size() + int(sc.get("extra_bp", 0)) * (staff.size() - 1)


## The rival's share of your custom this week, in bp (0 with none or when shut).
static func rival_share_bp(e: Dictionary) -> int:
	var r: Dictionary = e.get("rival", {}) as Dictionary
	if r.is_empty() or bool(r.get("gone", false)):
		return 0
	var rv := cfg("rival")
	var mean := maxi(1, int(rv.get("mean", 50)))
	var s := int(rv.get("base_bp", 1200)) * int(r.get("strength", mean)) / mean
	var order: Array = cfg("markup").get("order", ["low", "fair", "high"]) as Array
	if String(e.get("markup", "fair")) == "high" and order.find(String(r.get("markup", "fair"))) < order.find("high"):
		s += int(rv.get("undercut_bp", 2500))
	return clampi(s, 0, 7000)


## One week of `e` (pure, does not change `e`): {week, takings, wages, tax, theft, net, rival_bp, goods, sold, rent}.
## `ctx`: {seed, slot, crises [..], lord (bool)} and what TownOwnTrade.fill_ctx adds; without that, a plain town.
static func week_result(e: Dictionary, week: int, ctx: Dictionary) -> Dictionary:
	var seed := int(ctx.get("seed", 1))
	var slot := int(ctx.get("slot", 0))
	var crises: Array = ctx.get("crises", []) as Array
	var wk := cfg("week")
	var mk := cfg("markup")
	var w := clampi(int(e.get("wealth", 1)), 0, 3)
	var m := String(e.get("markup", "fair"))
	var ent := _ent(slot, String(e.get("bid", "")))
	var f := float(shelf_value(String(e.get("kind", "")), w, crises)) * float(wk.get("turns_per_week", 1.5))
	f *= float(_arr_i(wk.get("wealth_bp", []), w, BP)) / BP
	f *= float(int((mk.get("custom_bp", {}) as Dictionary).get(m, BP))) / BP
	f *= float(int((mk.get("margin_bp", {}) as Dictionary).get(m, 2800))) / BP
	f *= float(staff_bp(e.get("staff", []) as Array)) / BP
	var cb := cfg("crisis_bp")
	var hard: Array = []             # what kept custom away, for the week's line
	for c: Variant in crises:
		f *= float(int(cb.get(String(c), BP))) / BP
		if int(cb.get(String(c), BP)) < BP and not hard.has(String(c)):
			hard.append(String(c))
	f *= float(TownOwnTrade.custom_bp(ctx)) / BP * float(TownOwnTrade.slack_bp(e, week, ctx)) / BP
	if TownOwnTrade.is_pitch(e):
		f *= float(int(cfg("pitch").get("custom_bp", BP))) / BP
	var part := TownOwnTrade.part_of_week(e, week)
	f *= part
	var rbp := rival_share_bp(e)
	f *= float(BP - rbp) / BP
	f *= 1.0 + RealmRng.draw_bell(seed, ent, RealmRng.STREAM_TWN_ACT, K_NOISE, float(wk.get("noise", 0.12)) * 0.5, week)
	var left := TownOwnTrade.room(e, week, ctx)
	var takings := clampi(roundi(f), 0, mini(left, _arr_i(wk.get("takings_cap", []), w, 200)))
	# What the shelves turn over beyond the owner's margin he would have bought in: his own goods sell in its place.
	var margin := maxi(1, int((mk.get("margin_bp", {}) as Dictionary).get(m, 2800)))
	var own := TownOwnTrade.from_store(ctx, roundi(float(takings) * float(BP - margin) / float(margin)), left - takings)
	var goods := int(own["cp"])
	var traits := cfg("staff").get("traits", {}) as Dictionary
	var wages := 0
	var theft := 0
	var i := 0
	for s: Dictionary in (e.get("staff", []) as Array):
		wages += roundi(float(int(s.get("wage", 0))) * part)
		var sp := float((traits.get(String(s.get("trait", "honest")), {}) as Dictionary).get("steal_p", 0.0))
		if sp > 0.0 and RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_ACT, K_THEFT + i, week) < sp:
			theft += (takings * int(cfg("staff").get("steal_bp", 3000))) / BP
		i += 1
	theft = mini(theft, takings)
	var tx := cfg("tax")
	var tax := 0
	if not bool(ctx.get("lord", false)):
		tax = ((takings + goods) * int(tx.get("war_bp" if "war" in crises else "bp", 1000))) / BP
	var rent := TownOwnTrade.rent_due(e, week)
	return {"week": week, "takings": takings, "wages": wages, "tax": tax, "theft": theft, "net": takings + goods - theft - wages - tax - rent,
		"rival_bp": rbp, "goods": goods, "sold": own["sold"], "rent": rent, "hard": hard}


## Moves the rival one week on: back toward its mean, knocked by your low prices, fed by your high ones; it reacts to
## your high prices by undercutting; below closes_below it shuts, and a new one opens after returns_after weeks.
static func rival_step(e: Dictionary, week: int) -> void:
	var r: Dictionary = e.get("rival", {}) as Dictionary
	if r.is_empty() or bool(r.get("bought", false)):
		return
	var rv := cfg("rival")
	if bool(r.get("gone", false)):
		if week - int(r.get("gone_week", week)) >= int(rv.get("returns_after", 10)):
			r["gone"] = false
			r["strength"] = int(rv.get("returns_at", 30))
			r["markup"] = "fair"
		return
	var s := float(int(r.get("strength", 50)))
	s += (float(int(rv.get("mean", 50))) - s) * float(rv.get("pull", 0.25))
	var m := String(e.get("markup", "fair"))
	if m == "low":
		s -= float(int(rv.get("low_hit", 9)))
	elif m == "high":
		s += float(int(rv.get("high_gain", 6)))
	r["strength"] = clampi(roundi(s), 0, 100)
	r["markup"] = "low" if m == "high" else "fair"
	if int(r["strength"]) < int(rv.get("closes_below", 6)):
		r["gone"] = true
		r["gone_week"] = week


## Settles every whole week of `e` from e.week up to (not including) `now_week`, at most week.settle_max of them:
## the result goes to the till (wages unpaid: the last hire quits), the ledger keeps the last few, the rival moves, a
## run of losses brings a buyer. A week that ends his hold on the shop (TownOwnTrade.lost) is the last: e.lost says why.
## ctx.goods and ctx.spent are counted on as the weeks go; ctx.sold gathers what left the storeroom. Returns the weeks.
static func settle(e: Dictionary, now_week: int, ctx: Dictionary) -> Array:
	var out: Array = []
	var wk := cfg("week")
	var from := maxi(int(e.get("week", now_week)), now_week - int(wk.get("settle_max", 12)))
	for wn in range(from, now_week):
		var r := week_result(e, wn, ctx)
		var till := int(e.get("till", 0)) + int(r["net"])
		if ctx.get("spent") is Dictionary:
			ctx["spent"][wn] = int((ctx["spent"] as Dictionary).get(wn, 0)) + int(r["takings"]) + int(r["goods"])
		for g: String in (r["sold"] as Dictionary):
			ctx["goods"][g] = int(ctx["goods"][g]) - int(r["sold"][g])
			ctx["sold"] = ctx.get("sold", {})
			ctx["sold"][g] = int((ctx["sold"] as Dictionary).get(g, 0)) + int(r["sold"][g])
		TownOwnTrade.count_late(e, till, int(r["rent"]))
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
	e["week"] = maxi(int(e.get("week", now_week)), now_week)
	return out


# ------------------------------------------------------------------ managing (pure; each refuses a business not owned)

static func set_markup(rec: Dictionary, bid: String, m: String) -> Dictionary:
	if not owns(rec, bid):
		return {"ok": false, "why": "not_yours"}
	if not (m in (cfg("markup").get("order", ["low", "fair", "high"]) as Array)):
		return {"ok": false, "why": "bad"}
	entry(rec, bid)["markup"] = m
	return {"ok": true}


## Empties the till: {ok, amount} (the caller pays it into the purse).
static func collect(rec: Dictionary, bid: String) -> Dictionary:
	if not owns(rec, bid):
		return {"ok": false, "amount": 0, "why": "not_yours"}
	var e := entry(rec, bid)
	var n := int(e.get("till", 0))
	e["till"] = 0
	return {"ok": n > 0, "amount": n}


## This week's applicants: [{name, trait, wage}], seeded by the slot, the business and the week; those already hired
## are left out.
static func applicants(seed: int, slot: int, e: Dictionary, week: int) -> Array:
	var sc := cfg("staff")
	var traits := sc.get("traits", {}) as Dictionary
	var ids: Array = traits.keys()
	var weights: Array = []
	for t: Variant in ids:
		weights.append(float((traits[t] as Dictionary).get("weight", 1)))
	var pool := TownModel._names_pool()
	var ent := _ent(slot, String(e.get("bid", "")))
	var hired: Array = []
	for s: Dictionary in (e.get("staff", []) as Array):
		hired.append(String(s.get("name", "")))
	var out: Array = []
	for i in int(sc.get("applicants", 3)):
		var nm := "%s %s" % [String(RealmRng.pick_from(pool[0] as Array, seed, ent, RealmRng.STREAM_TWN_ACT, K_APP + i, week * 4)),
			String(RealmRng.pick_from(pool[1] as Array, seed, ent, RealmRng.STREAM_TWN_ACT, K_APP + i, week * 4 + 1))]
		if nm in hired:
			continue
		var t := String(ids[RealmRng.pick_weighted(weights, seed, ent, RealmRng.STREAM_TWN_ACT, K_APP + i, week * 4 + 2)])
		out.append({"name": nm, "trait": t, "wage": int((traits[t] as Dictionary).get("wage", 20))})
	return out


static func hire(rec: Dictionary, bid: String, who: Dictionary) -> Dictionary:
	if not owns(rec, bid):
		return {"ok": false, "why": "not_yours"}
	var e := entry(rec, bid)
	var staff: Array = e.get("staff", []) as Array
	if staff.size() >= int(cfg("staff").get("max", 3)):
		return {"ok": false, "why": "full"}
	staff.append({"name": String(who.get("name", "")), "trait": String(who.get("trait", "honest")), "wage": int(who.get("wage", 0))})
	e["staff"] = staff
	return {"ok": true}


static func fire(rec: Dictionary, bid: String, i: int) -> Dictionary:
	if not owns(rec, bid):
		return {"ok": false, "why": "not_yours"}
	var staff: Array = entry(rec, bid).get("staff", []) as Array
	if i < 0 or i >= staff.size():
		return {"ok": false, "why": "bad"}
	var who := String((staff[i] as Dictionary).get("name", ""))
	staff.remove_at(i)
	return {"ok": true, "who": who}


static func buyout_price(e: Dictionary) -> int:
	var rv := cfg("rival")
	return int(rv.get("buyout_base", 150)) + int((e.get("rival", {}) as Dictionary).get("strength", 0)) * int(rv.get("buyout_per_strength", 12))


static func can_deal_rival(e: Dictionary) -> bool:
	var r: Dictionary = e.get("rival", {}) as Dictionary
	return not r.is_empty() and not bool(r.get("gone", false)) and not bool(r.get("bought", false))


## Buying the rival out: {ok, paid} (the caller takes `paid` from the purse).
static func buyout(rec: Dictionary, bid: String, money: int) -> Dictionary:
	if not owns(rec, bid):
		return {"ok": false, "paid": 0, "why": "not_yours"}
	var e := entry(rec, bid)
	if not can_deal_rival(e):
		return {"ok": false, "paid": 0, "why": "no_rival"}
	var p := buyout_price(e)
	if money < p:
		return {"ok": false, "paid": 0, "why": "short"}
	var r: Dictionary = e["rival"]
	r["gone"] = true
	r["bought"] = true
	r["strength"] = 0
	return {"ok": true, "paid": p}


## Spoiling the rival's stock by night, once a week: {ok, won}; a win knocks their strength, a loss is for the
## caller to put in the town's book.
static func sabotage(rec: Dictionary, seed: int, slot: int, bid: String, week: int) -> Dictionary:
	if not owns(rec, bid):
		return {"ok": false, "why": "not_yours"}
	var e := entry(rec, bid)
	if not can_deal_rival(e):
		return {"ok": false, "why": "no_rival"}
	if int(e.get("sab_week", -1)) == week:
		return {"ok": false, "why": "done"}
	e["sab_week"] = week
	var sb := cfg("rival").get("sabotage", {}) as Dictionary
	var roll := RealmRng.draw_f01(seed, _ent(slot, bid), RealmRng.STREAM_TWN_ACT, K_SAB, int(e.get("serial", 0)))
	e["serial"] = int(e.get("serial", 0)) + 1
	var won := roll < float(sb.get("p", 0.5))
	if won:
		var r: Dictionary = e["rival"]
		r["strength"] = maxi(0, int(r.get("strength", 0)) - int(sb.get("hit", 30)))
		if int(r["strength"]) < int(cfg("rival").get("closes_below", 6)):
			r["gone"] = true
			r["gone_week"] = week
	return {"ok": true, "won": won}


## Selling to the buyer a bad run brought: {ok, amount}; the entry is gone.
static func accept_offer(rec: Dictionary, bid: String) -> Dictionary:
	if not owns(rec, bid):
		return {"ok": false, "amount": 0, "why": "not_yours"}
	var n := int(entry(rec, bid).get("offer", 0))
	if n <= 0:
		return {"ok": false, "amount": 0, "why": "no_offer"}
	(rec["owned"] as Dictionary).erase(bid)
	return {"ok": true, "amount": n}


static func manager_of(e: Dictionary) -> String:
	var staff: Array = e.get("staff", []) as Array
	return String((staff[0] as Dictionary).get("name", "")) if not staff.is_empty() else word("owner_keeper")


# ------------------------------------------------------------------ in the world (TownLife handler)

static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot")) if lv != null else 0


static func _seed(lv: Node) -> int:
	var s: Object = lv.get(&"session") if lv != null else null
	return int(s.get(&"world_seed")) if s != null else 1


func _has_rec(lv: Node) -> bool:
	var s: Object = lv.get(&"session") if lv != null else null
	if s == null:
		return false
	return ((TownLifeLog.of(s).slot(_slot(lv))["parts"]) as Dictionary).has(PART)


func record(lv: Node) -> Dictionary:
	var rec := TownLifeLog.of(lv.get(&"session")).part(_slot(lv), PART)
	return normalize(rec)


func _ctx(tl: Object, lv: Node, e: Dictionary) -> Dictionary:
	var lord := int(tl.call(&"rank_of", lv)) >= int(cfg("tax").get("lord_rank", 3))
	return {"seed": _seed(lv), "slot": _slot(lv), "crises": tl.call(&"crises_at", lv, String(e.get("sid", ""))) as Array, "lord": lord}


## Settles every owned business up to this week.
func sync(tl: Object, lv: Node, rec: Dictionary) -> void:
	var now_week := week_of(TownLife.today(lv))
	var slot := _slot(lv)
	var spent: Dictionary = {}       # town sid -> {week: copper}: what each town has spent with this owner
	for bid: String in (rec.get("owned", {}) as Dictionary).keys():
		var e := entry(rec, bid)
		TownOwnTrade.bind(lv, e)
		TownGuild.rerate_pitch(tl, lv, e)
		if int(e.get("week", now_week)) >= now_week:
			continue
		var ctx := _ctx(tl, lv, e)
		TownOwnTrade.fill_ctx(lv, slot, e, ctx)
		var sid := String(e.get("sid", ""))
		spent[sid] = spent.get(sid, {})
		ctx["spent"] = spent[sid]
		for wn in range(int(e.get("week", now_week)), now_week):      # what he took there with his own hands counts too
			if not (spent[sid] as Dictionary).has(wn):
				spent[sid][wn] = TownStand.week_gain(lv.get(&"session"), slot, sid, wn)
		var weeks := settle(e, now_week, ctx)
		TownOwnTrade.take_sold(lv, slot, bid, ctx.get("sold", {}) as Dictionary)
		_tell(tl, lv, e, weeks, now_week)
		if String(e.get("lost", "")) != "":
			_part_with(tl, lv, rec, bid, false)


## One line about the weeks just settled: the worst of what happened, else what lies in the till.
func _tell(tl: Object, lv: Node, e: Dictionary, weeks: Array, now_week: int) -> void:
	var robbed := 0
	for w: Dictionary in weeks:
		robbed += int(w.get("robbed", 0))
	var v := {"name": String(e.get("name", "")), "till": int(e.get("till", 0)), "money": _money_word(), "robbed": robbed, "owed": int(e.get("owed", 0))}
	var key := "tell_week"
	if String(e.get("lost", "")) != "":
		key = "tell_lost_" + String(e["lost"])
	elif robbed > 0:
		key = "tell_robbed"
	elif int(e.get("owed", 0)) > 0:
		key = "tell_owed"
	elif TownOwnTrade.away_weeks(e, now_week) > int(cfg("neglect").get("slack_after", 3)):
		key = "tell_slack"
	var line := TownModel.fill(word(key), v)
	if key.begins_with("tell_lost"):
		(record(lv)["news"] as Dictionary)[String(e.get("sid", ""))] = line      # said again at the next door he opens there
	tl.call(&"_toast", lv, line)


func news_at(lv: Node, sid: String) -> String:
	if not _has_rec(lv):
		return ""
	var news: Dictionary = record(lv)["news"]
	var line := String(news.get(sid, ""))
	news.erase(sid)
	return line


## The shop is no longer his: what lies in the storeroom goes home with him (`keep`) or is gone with it.
func _part_with(tl: Object, lv: Node, rec: Dictionary, bid: String, keep: bool) -> void:
	var founded := bool(entry(rec, bid).get("founded", false))
	TownOwnTrade.empty_store(lv, _slot(lv), bid, keep)
	(rec["owned"] as Dictionary).erase(bid)
	if founded:
		_uninject(tl, lv, bid)
	TownOwnTrade.show_stall(lv, rec["owned"] as Dictionary)


## Founded businesses stand in the world: each is put in its town's business list (TownLife.towns) when missing, so
## its door is walked to like any other.
func inject(tl: Object, lv: Node, rec: Dictionary) -> void:
	var owned: Dictionary = rec.get("owned", {}) as Dictionary
	TownOwnTrade.show_stall(lv, owned)
	var any := false
	for bid: String in owned.keys():
		if bool((owned[bid] as Dictionary).get("founded", false)):
			any = true
	if not any:
		return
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
				var fb := founded_biz(town, String(e["kind"]), String(e["building_id"]), Vector3(float(p[0]), float(p[1]), float(p[2])), 90 + bs.size())
				if TownOwnTrade.is_pitch(e):
					fb["name"] = String(e["name"])
				bs.append(fb)


func _uninject(tl: Object, lv: Node, bid: String) -> void:
	for t_v: Variant in (tl.call(&"towns", lv) as Array):
		var bs: Array = (t_v as Dictionary)["businesses"]
		for i in range(bs.size() - 1, -1, -1):
			if String((bs[i] as Dictionary)["bid"]) == bid:
				bs.remove_at(i)


## The shop a merchant's journey starts with (experiences.json `own_business`; cloud PR): the first business of the
## first kind named that the walked town has. {} when this journey brings none.
static func start_shop(tl: Object, lv: Node) -> Dictionary:
	var s: Object = lv.get(&"session") if lv != null else null
	var j: Variant = s.get(&"journey") if s != null else null
	if tl == null or not (j is Dictionary) or not (j as Dictionary).has("experience_business"):
		return {}
	var had := String((j as Dictionary)["experience_business"])
	var ts: Array = tl.call(&"towns", lv) as Array
	if ts.is_empty():
		return {}
	var bs: Array = (ts[0] as Dictionary)["businesses"]
	var home := ValleyOwnLife.home_sid(lv)                 # cloud X: a life lived in another town has its shop there, once that town is known
	if home != 0:
		bs = []
		for t: Dictionary in ts:
			if String((t["town"] as Dictionary)["sid"]) == "s%d" % home:
				bs = t["businesses"]
	# cloud X: a life taken over brings its own trade (`journey.own_shop`, ValleyOwnLife); else the way to begin names the kinds.
	var kinds: Array = (j as Dictionary).get("own_shop", JourneyExperiences.find(String(((j as Dictionary).get("experience", {}) as Dictionary).get("id", ""))).get("own_business", []))
	for kind: Variant in kinds:
		for b: Dictionary in bs:
			if (had == "" and String(b["kind"]) == String(kind)) or (had != "" and String(b["bid"]) == had):
				return b
	return {}


## Hands it over once: the entry a purchase makes, the keeper staying on, nothing taken from the purse.
func _hand_over(tl: Object, lv: Node) -> void:
	var j: Variant = lv.get(&"session").get(&"journey")
	if not (j is Dictionary) or String((j as Dictionary).get("experience_business", "-")) != "":
		return
	var b := start_shop(tl, lv)
	if b.is_empty():
		return
	(j as Dictionary)["experience_business"] = String(b["bid"])
	var rec := record(lv)
	if not owns(rec, String(b["bid"])):
		(rec["owned"] as Dictionary)[String(b["bid"])] = new_entry(_seed(lv), _slot(lv), b, sale_price(b), TownLife.today(lv), false,
			_rival_biz(tl, lv, String(b["sid"]), String(b["kind"]), String(b["bid"])))


func tick(tl: Object, lv: Node, dt: float) -> void:
	if lv != null and lv.get(&"session") != null:
		_hand_over(tl, lv)
	if lv == null or lv.get(&"session") == null or not _has_rec(lv):
		return
	_inj_t -= dt
	var day := TownLife.today(lv)
	if _inj_t > 0.0 and day == _last_day:
		return
	_inj_t = 3.0
	var rec := record(lv)
	if day != _last_day:
		_last_day = day
		sync(tl, lv, rec)
	inject(tl, lv, rec)
	_stand(lv, rec)


## A business founded where no house was free is a stall of its own: its table and goods, and whoever is hired behind it
## from opening to closing. With nobody hired the table stands alone.
func _stand(lv: Node, rec: Dictionary) -> void:
	var here: Array = []
	var hour := TownLife.hour_of(lv)
	var hero := lv.get(&"player_actor") as Node3D
	for e: Dictionary in (rec.get("owned", {}) as Dictionary).values():
		var st: Array = e.get("stall", []) as Array
		var far := TownOwnTrade.is_pitch(e) and String(e.get("sid", "")) != TownLife.VALLEY_SID and st.size() == 3      # on the square of a country's place
		if far and (hero == null or Vector2(hero.global_position.x - float(st[0]), hero.global_position.z - float(st[1])).length() > float(cfg("pitch").get("draw_m", 220.0))):
			continue
		if bool(e.get("founded", false)) and (far or String(e.get("building_id", "")) == valley_front_id()):
			var minded := not (e.get("staff", []) as Array).is_empty() and TownModel.is_open(e, hour) \
				and not TownStand.busy(lv.get(&"session"), _slot(lv), String(e.get("sid", "")))      # today he stands there himself
			here.append([e, minded])
	var key := "%d;" % lv.get_instance_id() + ",".join(PackedStringArray(here.map(func(r: Array) -> String: return "%s:%s:%s" % [(r[0] as Dictionary)["bid"], (r[0] as Dictionary)["pos"], r[1]])))
	if key == _drawn:
		return
	_drawn = key
	look = {}
	var old := lv.get_node_or_null(NODE)
	if old != null:
		old.name = NODE + "Gone"
		old.queue_free()
	if here.is_empty():
		return
	var f := cfg("found")
	var stand := f.get("stand", {}) as Dictionary
	var si := StandIns.make(lv, NODE)
	var w: Object = lv.get(&"world")
	for r: Array in here:
		var e: Dictionary = r[0]
		var yaw := deg_to_rad(float((f.get("valley_frontage", {}) as Dictionary).get("yaw_deg", 0.0)))
		if String(e.get("sid", "")) != TownLife.VALLEY_SID:
			yaw = float((e["stall"] as Array)[2])
		var out := Vector3(sin(yaw), 0.0, cos(yaw))      # the side the customers stand on
		var side := Vector3(out.z, 0.0, -out.x)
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
	return "%s:%s:frontage" % [TownLife.VALLEY_SID, PART]


## Where a stall founded in the walked town stands: kept free by others who set up there (TownVisitors). [] without a world.
static func valley_front(lv: Node) -> Array:
	var vf := cfg("found").get("valley_frontage", {}) as Dictionary
	var w: Object = lv.get(&"world")
	if w == null or not w.has_method(&"get_landmarks"):
		return []
	var at: Variant = (w.call(&"get_landmarks") as Dictionary).get(String(vf.get("landmark", "")), null)
	var off: Array = vf.get("off", [0.0, 0.0]) as Array
	return [(at as Vector3) + Vector3(float(off[0]), 0.0, float(off[1]))] if at is Vector3 else []


## The town's host for founding: the first of found.host_kinds the town has.
func _host_kind(tl: Object, lv: Node, sid: String) -> String:
	var have: Dictionary = {}
	for b_v: Variant in (tl.call(&"businesses", lv) as Array):
		if String((b_v as Dictionary)["sid"]) == sid:
			have[String((b_v as Dictionary)["kind"])] = true
	for k_v: Variant in (cfg("found").get("host_kinds", []) as Array):
		if have.has(String(k_v)) and not TownCatalog.kind(String(k_v)).is_empty():
			return String(k_v)
	return ""


func _rival_biz(tl: Object, lv: Node, sid: String, kind: String, not_bid: String) -> Dictionary:
	for b_v: Variant in (tl.call(&"businesses", lv) as Array):
		var b: Dictionary = b_v
		if String(b["sid"]) == sid and String(b["kind"]) == kind and String(b["bid"]) != not_bid:
			return b
	return {}


func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var out: Array = []
	if lv == null or lv.get(&"session") == null:
		return out
	var bid := String(biz.get("bid", ""))
	var mw := _money_word()
	var rec := record(lv) if _has_rec(lv) else blank_record()
	if _has_rec(lv):
		sync(tl, lv, rec)
		inject(tl, lv, rec)
	if bool(biz.get("visiting", false)):       # gone tomorrow: nobody buys a stall that leaves
		return out
	if owns(rec, bid):
		out.append(_manage_choice(rec, bid, word("manage")))
	elif not biz.has("house"):                 # a house the town knows by its keeper is not for sale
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
	var sid := String(biz.get("sid", ""))
	if String(biz.get("kind", "")) == _host_kind(tl, lv, sid):
		for obid: String in (rec.get("owned", {}) as Dictionary).keys():
			var e := entry(rec, obid)
			if bool(e.get("founded", false)) and String(e["sid"]) == sid and obid != bid:
				out.append(_manage_choice(rec, obid, TownModel.fill(word("manage_other"), {"name": String(e.get("name", ""))})))
		out.append({"id": "%s:found:%s" % [PART, sid], "text": word("found"), "enabled": true, "hint": word("found_hint")})
	return out


func _manage_choice(rec: Dictionary, bid: String, text: String) -> Dictionary:
	var e := entry(rec, bid)
	var led: Array = e.get("ledger", []) as Array
	var hint := word("manage_hint_new")
	if not led.is_empty():
		hint = TownModel.fill(word("manage_hint"), {"net": int((led.back() as Dictionary)["net"]), "till": int(e.get("till", 0)), "money": _money_word()})
	return {"id": "%s:manage:%s" % [PART, bid], "text": text, "enabled": true, "hint": hint}


## Card choices "own:<verb>:<arg>": buy, manage, collect, rent (pay what is owed), markup, staff, hire, fire, rival, buyout, sabotage, sell,
## found, open, pitch (a stall by the week); lease, store, put, take, leave (sell up or give back), leave_yes.
func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var rest := id.substr(PART.length() + 1)
	var c := rest.find(":")
	var verb := rest.substr(0, c) if c >= 0 else rest
	var arg := rest.substr(c + 1) if c >= 0 else ""
	var rec := record(lv)
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var seed := _seed(lv)
	var money := TownLife.money_of(s, slot)
	var mw := _money_word()
	var day := TownLife.today(lv)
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
			var pitch := TownOwnTrade.is_pitch(e)
			if got <= 0 and not leased:
				return leave_page(tl, lv, arg, {"ok": false})
			var till := int(collect(rec, arg)["amount"])
			_part_with(tl, lv, rec, arg, true)
			tl.call(&"pay", lv, got + till)
			return _main(tl, lv, {"ok": true, "amount": got + till, "text": TownModel.fill(word("gave_back_pitch" if pitch else ("gave_back" if leased else "sold_up")),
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
		"rent":
			var r := TownOwnTrade.pay_rent(rec, arg, money)
			if bool(r["ok"]):
				tl.call(&"pay", lv, -int(r["paid"]))
			return _after(tl, lv, arg, r, TownModel.fill(word("rent_paid" if bool(r["ok"]) else "short"), {"owed": int(r["paid"]), "price": int(r.get("owed", 0)), "money": mw})
				if bool(r["ok"]) or String(r["why"]) == "short" else "")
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
		"pitch":
			var i := arg.find(":")
			return open_pitch(tl, lv, arg.substr(0, i), arg.substr(i + 1))
		"open":
			var i := arg.find(":")
			return open_business(tl, lv, arg.substr(0, i), arg.substr(i + 1))
	return {"ok": false, "text": ""}


func _main(tl: Object, lv: Node, out: Dictionary) -> Dictionary:
	tl.call(&"present_main", lv, String(out.get("text", "")))
	return out


## After a manage action: refused when not owned, else the manage page again with `text`.
func _after(tl: Object, lv: Node, bid: String, r: Dictionary, text: String) -> Dictionary:
	if String(r.get("why", "")) == "not_yours":
		return {"ok": false, "text": word("not_yours")}
	return page(tl, lv, bid, text, r)


func _caught(tl: Object, lv: Node, biz: Dictionary) -> void:
	var sb := cfg("rival").get("sabotage", {}) as Dictionary
	var st: Dictionary = tl.call(&"state_of", lv, biz) as Dictionary
	var effs: Array = [{"law": String(sb.get("law", ""))}, {"fame": int(sb.get("fame", 0))}]
	tl.call(&"apply_effects", lv, biz, st, effs)
	TownLifeLog.of(lv.get(&"session")).set_biz(_slot(lv), String(biz["bid"]), st)


static func _markup_word(m: String) -> String:
	return _trait("markup_words", m)


static func _trait(key: String, t: String) -> String:
	return String(((doc().get("words", {}) as Dictionary).get(key, {}) as Dictionary).get(t, t))


static func _noun(kind_id: String) -> String:
	return String((TownCatalog.kind(kind_id).get("words", {}) as Dictionary).get("noun", ""))


## What the house did yesterday, one line a day (QA ROWS_3 V109: the page said the same sentence for six days). Built
## from the entry as it stands: who works there, its prices, its rival. The lines are walked through day by day, so none
## comes twice in a week. "" on the day it became his, and in a theme without the words.
static func day_line(e: Dictionary, day: int) -> String:
	var since := int(e.get("since", 0))
	if day <= since:
		return ""
	var own: Dictionary = doc().get("words", {}) as Dictionary
	var src: Dictionary = own.get("day_lines", {}) as Dictionary
	var pool: Array = []
	pool.append_array(src.get("any", []) as Array)
	pool.append_array(src.get(String(e.get("markup", "fair")), []) as Array)
	var staff: Array = e.get("staff", []) as Array
	if staff.is_empty():
		pool.append_array(src.get("alone", []) as Array)
	for w_v: Variant in staff:
		var w := w_v as Dictionary
		for t: String in (src.get(String(w.get("trait", "")), []) as Array):
			pool.append(t.replace("{who}", String(w.get("name", ""))))
	var rv: Dictionary = e.get("rival", {}) as Dictionary
	if not rv.is_empty() and not bool(rv.get("gone", false)):
		for t2: String in (src.get("rival_" + String(rv.get("markup", "fair")), []) as Array):
			pool.append(t2.replace("{rival}", String(rv.get("name", ""))))
	if pool.is_empty():
		return ""
	# Three steps at a time through a list whose length three does not divide: what is his own comes in among the rest.
	var n := pool.size()
	var stride := 3 if n % 3 != 0 else (1 if n % 2 == 0 else 2)
	return String(pool[posmod(_ent(0, String(e.get("bid", ""))) + (day - since) * stride, n)])


## The few lines of how the weeks went (newest first), the week that runs or (`day`) what yesterday brought, the rival, a buyer's offer.
static func summary(e: Dictionary, town_name: String, running := "", day := -1) -> String:
	var mw := _money_word()
	var lines: Array[String] = []
	if running != "":
		lines.append(running)
	var led: Array = (e.get("ledger", []) as Array).duplicate()
	led.reverse()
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
	if led.is_empty():
		lines.append(word("page_body_new"))
	var yesterday := day_line(e, day) if running == "" else ""          # the running week tells of yesterday itself (day_note)
	if yesterday != "":
		lines.append(yesterday)
	var r: Dictionary = e.get("rival", {}) as Dictionary
	if r.is_empty():
		lines.append(TownModel.fill(word("no_rival"), {"town": town_name}))
	else:
		var rs := word("rival_gone") if bool(r.get("gone", false)) else word("rival_" + String(r.get("markup", "fair")))
		lines.append(TownModel.fill(word("rival_line"), {"rival": String(r.get("name", "")), "rival_state": rs}))
	if int(e.get("offer", 0)) > 0:
		lines.append(TownModel.fill(word("offer_line"), {"offer": int(e["offer"]), "money": mw}))
	return "\n".join(lines)


## The week that runs, from its second day on: about how much has come in, and something of yesterday (`days`). "" on the
## first day, when nothing has happened yet.
static func running_line(e: Dictionary, today: int, ctx: Dictionary) -> String:
	var week := week_of(today)
	var from := maxi(int(e.get("since", 0)), week * int(cfg("week").get("days", 7)))
	var of := (week + 1) * int(cfg("week").get("days", 7)) - from
	var gone := today - from
	if gone <= 0:
		return ""
	var taken := int(week_result(e, week, ctx)["takings"]) * gone / maxi(1, of)
	return (TownModel.fill(word("running_line"), {"day": gone + 1, "of": of, "taken": taken}) + " " + day_note(e, today, ctx)).strip_edges()


## What the book says of the day before `today`: the lines that fit the business as it stands, in this business's own
## order, one after the other day by day, so that no two days running say the same.
static func day_note(e: Dictionary, today: int, ctx: Dictionary) -> String:
	var fit: Array = []
	var rows: Array = doc().get("days", []) as Array
	var ent := _ent(int(ctx.get("slot", 0)), String(e.get("bid", "")))
	for i in rows.size():
		var who := _fits((rows[i] as Dictionary).get("if", {}) as Dictionary, e, ctx.get("crises", []) as Array)
		if who != "no":
			fit.append([RealmRng.draw_f01(int(ctx.get("seed", 1)), ent, RealmRng.STREAM_TWN_ACT, K_DAY + i, 0), String((rows[i] as Dictionary)["text"]), who])
	if fit.is_empty():
		return ""
	fit.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var r: Array = fit[posmod(today, fit.size())]
	return TownModel.fill(String(r[1]), {"who": String(r[2]), "rival": String((e.get("rival", {}) as Dictionary).get("name", ""))})


## The hand a day's line is about ("" for none), or "no" when the line does not fit.
static func _fits(cond: Dictionary, e: Dictionary, crises: Array) -> String:
	var staff: Array = e.get("staff", []) as Array
	var rival: Dictionary = e.get("rival", {}) as Dictionary
	var there := not rival.is_empty() and not bool(rival.get("gone", false))
	if cond.has("nobody") and not staff.is_empty() or cond.has("markup") and String(cond["markup"]) != String(e.get("markup", "fair")) \
			or cond.has("rival") and not there or cond.has("rival_markup") and (not there or String(rival.get("markup", "fair")) != String(cond["rival_markup"])) \
			or cond.has("crisis") and not crises.has(String(cond["crisis"])):
		return "no"
	if not cond.has("trait"):
		return ""
	for s: Dictionary in staff:
		if String(s.get("trait", "")) == String(cond["trait"]):
			return String(s.get("name", ""))
	return "no"


## The business's page: how the weeks went, the till, prices, staff, the rival.
func page(tl: Object, lv: Node, bid: String, extra: String, out: Dictionary) -> Dictionary:
	var rec := record(lv)
	if not owns(rec, bid):
		return {"ok": false, "text": word("not_yours")}
	var e := entry(rec, bid)
	e["seen"] = week_of(TownLife.today(lv))      # he looked at the books
	TownOwnTrade.bind(lv, e)
	var mw := _money_word()
	var town: Dictionary = tl.call(&"town_of", lv, String(e["sid"])) as Dictionary
	var body := summary(e, String(town.get("name", "")), running_line(e, TownLife.today(lv), _ctx(tl, lv, e)), TownLife.today(lv))
	if extra != "":
		body = extra + "\n\n" + body
	var choices: Array = []
	var till := int(e.get("till", 0))
	choices.append({"id": "%s:collect:%s" % [PART, bid], "text": TownModel.fill(word("collect"), {"till": till, "money": mw}), "enabled": till > 0, "hint": word("collect_hint")})
	if int(e.get("owed", 0)) > 0:
		choices.push_front({"id": "%s:rent:%s" % [PART, bid], "text": TownModel.fill(word("pay_rent"), {"owed": int(e["owed"]), "money": mw}),
			"enabled": TownLife.money_of(lv.get(&"session"), _slot(lv)) >= int(e["owed"]), "hint": word("pay_rent_hint")})
	for m_v: Variant in (cfg("markup").get("order", []) as Array):
		var m := String(m_v)
		choices.append({"id": "%s:markup:%s:%s" % [PART, m, bid], "text": TownModel.fill(word("set_markup"), {"markup": _markup_word(m)}),
			"enabled": m != String(e.get("markup", "fair")), "hint": word("set_markup_hint_" + m)})
	choices.append({"id": "%s:staff:%s" % [PART, bid], "text": word("staff_page"), "enabled": true,
		"hint": TownModel.fill(word("staff_page_hint"), {"n": (e.get("staff", []) as Array).size()})})
	if TownOwnTrade.ledger_of(lv, _slot(lv)) != null and not TownOwnTrade.buys(e).is_empty():
		choices.append({"id": "%s:store:%s" % [PART, bid], "text": word("store"), "enabled": true,
			"hint": TownModel.fill(word("store_hint"), {"n": TownOwnTrade.store_total(lv, _slot(lv), bid)})})
	if can_deal_rival(e):
		choices.append({"id": "%s:rival:%s" % [PART, bid], "text": TownModel.fill(word("rival_page"), {"rival": String((e["rival"] as Dictionary)["name"])}),
			"enabled": true, "hint": TownModel.fill(word("rival_page_hint"), {"share": rival_share_bp(e) / 100})})
	if int(e.get("offer", 0)) > 0:
		choices.append({"id": "%s:sell:%s" % [PART, bid], "text": TownModel.fill(word("sell_offer"), {"offer": int(e["offer"]), "money": mw}),
			"enabled": true, "hint": word("sell_offer_hint")})
	else:
		choices.append({"id": "%s:leave:%s" % [PART, bid], "text": word("leave_pitch" if TownOwnTrade.is_pitch(e) else ("leave_lease" if int(e.get("rent", 0)) > 0 else "leave")), "enabled": true, "hint": ""})
	choices.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	var r: Dictionary = e.get("rival", {}) as Dictionary
	var facts: Array = [
		{"k": word("fact_till"), "v": "%d %s" % [till, mw]},
		{"k": word("fact_markup"), "v": _markup_word(String(e.get("markup", "fair")))},
		{"k": word("fact_staff"), "v": str((e.get("staff", []) as Array).size())},
		{"k": word("fact_hold"), "v": "%d %s" % [TownLife.money_of(lv.get(&"session"), _slot(lv)), mw]},
	]
	if int(e.get("rent", 0)) > 0:
		facts.append({"k": word("fact_rent"), "v": "%d %s" % [int(e["rent"]), mw]})
	if not r.is_empty():
		facts.append({"k": word("fact_rival"), "v": String(r.get("name", ""))})
	var v := {"name": String(e.get("name", "")), "noun": _noun(String(e["kind"])), "manager": manager_of(e)}
	tl.call(&"show_page", lv, PART, {"title": TownModel.fill(word("page_title"), v), "subtitle": TownModel.fill(word("page_sub"), v), "body": body,
		"facts": facts, "choices": choices, "show_hints": true})
	out["text"] = extra
	return out


func staff_page(tl: Object, lv: Node, bid: String, extra: String, out: Dictionary) -> Dictionary:
	var rec := record(lv)
	if not owns(rec, bid):
		return {"ok": false, "text": word("not_yours")}
	var e := entry(rec, bid)
	var choices: Array = []
	var i := 0
	for s: Dictionary in (e.get("staff", []) as Array):
		var t := String(s.get("trait", "honest"))
		var v := {"who": String(s.get("name", "")), "trait_word": _trait("trait_words", t), "wage": int(s.get("wage", 0)), "trait_hint": _trait("trait_hints", t)}
		choices.append({"id": "%s:fire:%d:%s" % [PART, i, bid], "text": TownModel.fill(word("staff_row"), v), "enabled": true, "hint": TownModel.fill(word("staff_row_hint"), v)})
		i += 1
	var full := (e.get("staff", []) as Array).size() >= int(cfg("staff").get("max", 3))
	var j := 0
	for a: Dictionary in applicants(_seed(lv), _slot(lv), e, week_of(TownLife.today(lv))):
		var t := String(a["trait"])
		var v := {"who": String(a["name"]), "trait_word": _trait("trait_words", t), "wage": int(a["wage"]), "trait_hint": _trait("trait_hints", t)}
		choices.append({"id": "%s:hire:%d:%s" % [PART, j, bid], "text": TownModel.fill(word("hire_row"), v), "enabled": not full,
			"hint": word("staff_full") if full else TownModel.fill(word("hire_row_hint"), v)})
		j += 1
	choices.append({"id": "%s:manage:%s" % [PART, bid], "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	var vv := {"name": String(e.get("name", ""))}
	tl.call(&"show_page", lv, PART, {"title": TownModel.fill(word("staff_title"), vv), "subtitle": manager_of(e),
		"body": (extra + "\n\n" if extra != "" else "") + word("staff_body"), "facts": [], "choices": choices, "show_hints": true})
	out["text"] = extra
	return out


## The storeroom: what lies there, what the pack could add (the goods the kind trades in), a lot at a time.
func store_page(tl: Object, lv: Node, bid: String, extra: String, out: Dictionary) -> Dictionary:
	var rec := record(lv)
	if not owns(rec, bid):
		return {"ok": false, "text": word("not_yours")}
	var e := entry(rec, bid)
	var slot := _slot(lv)
	var sf: Object = (lv.get(&"session") as Object).get(&"surfaces")
	var have := TownOwnTrade.store_view(lv, slot, bid)
	var prices := TownOwnTrade.town_prices(lv.get(&"session"), e, TownOwnTrade.buys(e))
	var lot := int(cfg("trade").get("lot", 5))
	var space := int(cfg("trade").get("store_max", 40)) - TownOwnTrade.store_total(lv, slot, bid)
	var choices: Array = []
	var facts: Array = []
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
	var body := word("store_body") if not choices.is_empty() else word("store_none")
	choices.append({"id": "%s:manage:%s" % [PART, bid], "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	tl.call(&"show_page", lv, PART, {"title": TownModel.fill(word("store_title"), {"name": String(e.get("name", ""))}), "subtitle": manager_of(e),
		"body": (extra + "\n\n" if extra != "" else "") + body, "facts": facts, "choices": choices, "show_hints": true})
	out["text"] = extra
	return out


## What a buyer would give for `e` today (0: leased, or nobody asks yet).
func resale_of(tl: Object, lv: Node, e: Dictionary) -> int:
	var b: Dictionary = {} if bool(e.get("founded", false)) else tl.call(&"business", lv, String(e.get("bid", ""))) as Dictionary
	var now := sale_price(b, tl.call(&"crises_at", lv, String(e.get("sid", ""))) as Array) if not b.is_empty() else 0
	return TownOwnTrade.resale(e, now, week_of(TownLife.today(lv)))


## Selling up, or giving a leased shop back: the terms, and a yes.
func leave_page(tl: Object, lv: Node, bid: String, out: Dictionary) -> Dictionary:
	var rec := record(lv)
	if not owns(rec, bid):
		return {"ok": false, "text": word("not_yours")}
	var e := entry(rec, bid)
	var leased := int(e.get("rent", 0)) > 0
	var v := {"offer": resale_of(tl, lv, e), "till": int(e.get("till", 0)), "money": _money_word(), "name": String(e.get("name", ""))}
	var pitch := TownOwnTrade.is_pitch(e)
	var body := word("leave_body_pitch" if pitch else "leave_body_lease" if leased else ("leave_body" if int(v["offer"]) > 0 else "leave_early"))
	var choices: Array = []
	if leased or int(v["offer"]) > 0:
		choices.append({"id": "%s:leave_yes:%s" % [PART, bid], "text": TownModel.fill(word("leave_yes_pitch" if pitch else ("leave_yes_lease" if leased else "leave_yes")), v), "enabled": true, "hint": word("leave_yes_hint")})
	choices.append({"id": "%s:manage:%s" % [PART, bid], "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	tl.call(&"show_page", lv, PART, {"title": String(v["name"]), "subtitle": manager_of(e), "body": TownModel.fill(body, v), "facts": [], "choices": choices, "show_hints": true})
	out["text"] = ""
	return out


func rival_page(tl: Object, lv: Node, bid: String, extra: String, out: Dictionary) -> Dictionary:
	var rec := record(lv)
	if not owns(rec, bid):
		return {"ok": false, "text": word("not_yours")}
	var e := entry(rec, bid)
	var r: Dictionary = e.get("rival", {}) as Dictionary
	var mw := _money_word()
	var choices: Array = []
	var v := {"rival": String(r.get("name", "")), "strength": int(r.get("strength", 0)), "price": buyout_price(e), "money": mw}
	if can_deal_rival(e):
		choices.append({"id": "%s:markup:low:%s" % [PART, bid], "text": TownModel.fill(word("set_markup"), {"markup": _markup_word("low")}),
			"enabled": String(e.get("markup", "")) != "low", "hint": word("undercut_hint")})
		choices.append({"id": "%s:buyout:%s" % [PART, bid], "text": TownModel.fill(word("buyout"), v),
			"enabled": TownLife.money_of(lv.get(&"session"), _slot(lv)) >= buyout_price(e), "hint": word("buyout_hint")})
		choices.append({"id": "%s:sabotage:%s" % [PART, bid], "text": word("sabotage"),
			"enabled": int(e.get("sab_week", -1)) != week_of(TownLife.today(lv)), "hint": word("sabotage_hint"), "harm": true})
	choices.append({"id": "%s:manage:%s" % [PART, bid], "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	tl.call(&"show_page", lv, PART, {"title": TownModel.fill(word("rival_title"), v), "subtitle": String(e.get("name", "")),
		"body": (extra + "\n\n" if extra != "" else "") + TownModel.fill(word("rival_body"), v), "facts": [], "choices": choices, "show_hints": true})
	out["text"] = extra
	return out


func found_page(tl: Object, lv: Node, sid: String, extra: String) -> Dictionary:
	var town: Dictionary = tl.call(&"town_of", lv, sid) as Dictionary
	if town.is_empty():
		return {"ok": false, "text": ""}
	var rec := record(lv)
	var mw := _money_word()
	var money := TownLife.money_of(lv.get(&"session"), _slot(lv))
	var choices: Array = []
	if TownOwnTrade.pitch_in(rec, sid) == "":
		for pk: String in TownOwnTrade.pitch_kinds(town):
			if not owns(rec, "%s:%s:%s" % [sid, PART, pk]):
				var terms := TownOwnTrade.pitch_terms(int(town.get("wealth", 1)), TownGuild.pitch_bp(tl, lv, sid, pk))
				var guild := TownGuild.pitch_note(tl, lv, sid, pk, int(town.get("wealth", 1)))
				choices.append({"id": "%s:pitch:%s:%s" % [PART, sid, pk], "text": TownModel.fill(word("pitch_row"), {"noun": _noun(pk), "down": terms["down"], "money": mw}),
					"enabled": money >= int(terms["down"]), "hint": (TownModel.fill(word("pitch_row_hint"), terms) + " " + guild).strip_edges()})
	var room := not frontage(tl, lv, town).is_empty()       # (lane N: no house empty for a trade: said at once, not after he has chosen one)
	for k: String in (found_kinds(town) if room else ([] as Array[String])):
		var fbid := "%s:%s:%s" % [sid, PART, k]
		if owns(rec, fbid):
			continue
		var cost := found_cost(k, int(town.get("wealth", 1)))
		if cost > money:
			continue
		choices.append({"id": "%s:open:%s:%s" % [PART, sid, k], "text": TownModel.fill(word("found_row"), {"noun": _noun(k), "price": cost, "money": mw}),
			"enabled": true, "hint": word("found_row_hint")})
	# (without an empty house a stall by the week may still be had: the page says first that there is none)
	var body := TownModel.fill(word("no_frontage"), {"town": String(town.get("name", ""))}) if not room else word("found_none") if choices.is_empty() else word("found_body")
	choices.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	tl.call(&"show_page", lv, PART, {"title": TownModel.fill(word("found_title"), {"town": String(town.get("name", ""))}), "subtitle": "",
		"body": (extra + "\n\n" if extra != "" else "") + body, "facts": [{"k": word("fact_hold"), "v": "%d %s" % [money, mw]}],
		"choices": choices, "show_hints": true})
	return {"ok": true, "text": extra}


## A free frontage in `town` for a founded business: a building of a frontage type no business stands in (region
## towns), or Belorgard's found.valley_frontage at its landmark. {} when none is free.
func frontage(tl: Object, lv: Node, town: Dictionary) -> Dictionary:
	var used: Dictionary = {}
	for b_v: Variant in (tl.call(&"businesses", lv) as Array):
		used[String((b_v as Dictionary).get("building_id", ""))] = true
	for e_v: Variant in (record(lv).get("owned", {}) as Dictionary).values():
		used[String((e_v as Dictionary).get("building_id", ""))] = true
	for t_v: Variant in (TownCatalog.top().get("frontage_types", []) as Array):
		for b_v: Variant in (town.get("buildings", []) as Array):
			var b: Dictionary = b_v
			if String(b.get("type", "")) == String(t_v) and not used.has(String(b.get("id", ""))):
				return {"building_id": String(b.get("id", "")), "pos": b.get("pos", Vector3.ZERO)}
	if String(town.get("sid", "")) == TownLife.VALLEY_SID:
		var at := valley_front(lv)
		if not used.has(valley_front_id()) and not at.is_empty():
			return {"building_id": valley_front_id(), "pos": at[0]}
	return {}


## A stall by the week: in Belorgard at the market cross, in the country's places on a free spot of the square.
func open_pitch(tl: Object, lv: Node, sid: String, kind_id: String) -> Dictionary:
	var town: Dictionary = tl.call(&"town_of", lv, sid) as Dictionary
	if town.is_empty():
		return {"ok": false, "text": ""}
	var at := pitch_place(lv, sid)
	if at.is_empty():
		return found_page(tl, lv, sid, TownModel.fill(word("pitch_none"), {"town": String(town.get("name", ""))}))
	var rec := record(lv)
	var fbiz := founded_biz(town, kind_id, String(at["building_id"]), at["pos"] as Vector3, 90)
	fbiz["name"] = TownModel.fill(word("pitch_name"), {"noun": String((TownCatalog.kind(kind_id).get("words", {}) as Dictionary).get("noun", "")), "town": String(town.get("name", ""))})
	var r := TownOwnTrade.take_pitch(rec, _seed(lv), _slot(lv), town, fbiz, TownLife.money_of(lv.get(&"session"), _slot(lv)), TownLife.today(lv),
		_rival_biz(tl, lv, sid, kind_id, String(fbiz["bid"])), TownGuild.pitch_bp(tl, lv, sid, kind_id))
	if not bool(r["ok"]):
		var down := int(TownOwnTrade.pitch_terms(int(town.get("wealth", 1)), TownGuild.pitch_bp(tl, lv, sid, kind_id))["down"])
		return found_page(tl, lv, sid, TownModel.fill(word("short"), {"price": down, "money": _money_word()}) if String(r.get("why", "")) == "short" else "")
	tl.call(&"pay", lv, -int(r["paid"]))
	entry(rec, String(fbiz["bid"]))["stall"] = at["stall"]
	inject(tl, lv, rec)
	_drawn = ""
	return page(tl, lv, String(fbiz["bid"]), TownModel.fill(word("pitched"), {"name": String(fbiz["name"]), "down": int(r["paid"]), "money": _money_word()}), r)


## {building_id, pos (where one stands before it), stall [x, z, yaw]} of a free place on the square of `sid`, {} without one.
func pitch_place(lv: Node, sid: String) -> Dictionary:
	if sid == TownLife.VALLEY_SID:
		for e_v: Variant in (record(lv).get("owned", {}) as Dictionary).values():
			if String((e_v as Dictionary).get("building_id", "")) == valley_front_id():
				return {}
		var front := valley_front(lv)
		if front.is_empty():
			return {}
		var site := TownOwnTrade.stall_site(lv, front[0] as Vector3)
		return {"building_id": valley_front_id(), "pos": site.get("use", front[0]), "stall": site.get("stall", [])}
	var d := SettlementServices.design_of(lv)
	for srec: Dictionary in (d.settlement_recs if d != null else []):
		if "s%d" % int(srec.get("settlement_id", 0)) == sid:
			var st := TownOwnTrade.pitch_spot(srec)
			if st.is_empty():
				return {}
			return {"building_id": "%s:%s:pitch" % [sid, PART], "pos": Vector3(float(st[0]), float(srec.get("ground_y", 0.0)), float(st[1])), "stall": st}
	return {}


func open_business(tl: Object, lv: Node, sid: String, kind_id: String) -> Dictionary:
	var town: Dictionary = tl.call(&"town_of", lv, sid) as Dictionary
	if town.is_empty():
		return {"ok": false, "text": ""}
	var fr := frontage(tl, lv, town)
	if fr.is_empty():
		return found_page(tl, lv, sid, "")                 # (the page says it itself)
	var rec := record(lv)
	var site := TownOwnTrade.stall_site(lv, fr["pos"] as Vector3) if sid == TownLife.VALLEY_SID else {}
	var fbiz := founded_biz(town, kind_id, String(fr["building_id"]), site.get("use", fr["pos"]) as Vector3, 90)
	var cost := found_cost(kind_id, int(town.get("wealth", 1)))
	var r := found(rec, _seed(lv), _slot(lv), town, fbiz, TownLife.money_of(lv.get(&"session"), _slot(lv)), cost, TownLife.today(lv),
		_rival_biz(tl, lv, sid, kind_id, String(fbiz["bid"])))
	if not bool(r["ok"]):
		return found_page(tl, lv, sid, TownModel.fill(word("short"), {"price": cost, "money": _money_word()}) if String(r.get("why", "")) == "short" else "")
	tl.call(&"pay", lv, -int(r["paid"]))
	entry(rec, String(fbiz["bid"]))["stall"] = site.get("stall", [])
	inject(tl, lv, rec)
	return page(tl, lv, String(fbiz["bid"]), TownModel.fill(word("founded"), {"name": String(fbiz["name"])}), r)
