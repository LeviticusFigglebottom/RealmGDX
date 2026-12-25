class_name TownMatter
extends RefCounted
## Cloud CT part "matter" (docs/cloud/ct/TOWNS.md section 7): what is going on in a generated town, so that its third
## day has things in it that its first had not. One matter at a time per town and slot, chosen from the world's facts
## (`pick`), in three beats over days: a keeper tells it and the player takes a side; from the next day another keeper
## (some in the nearest neighbour town) has a choice that costs something; from the day after a third says how it came
## out, and a mark stays on the town for some days (prices, shelves, friendships, a line in what keepers say). Left
## alone it is settled without the player; when the crisis it is about ends before the second beat, that keeper says so and
## it ends there (`over`). Then a rest, and another matter, never the last one again.
## Also the regular's growth: a keeper visited on some different days says so, and keeps the usual back at a lower price.
##
## Every word and number is the theme's `towns/matters.json`. The rules are static and pure; the instance reads the
## world and applies effects through TownLife. No toasts, no ticking: a town's record is brought up to today when the
## player is there to see it. Per slot in TownLifeLog.part(slot, "matter"):
##   towns  sid -> {id, stage ("" none, "taken", "stepped"), side, choice, day (of the last beat), teller, stepper, ender (business
##          ids), n (matters begun), last (id), rest_until (day), mark {prices, about}, mark_until (day), seen (day)}
##   heard  sid -> the id of the matter somebody there has told him of (a keeper asked about the town, or the teller's own card)
##   seen   bid -> {n (different days), last (day), usual (day it was last taken)}
## Everything in it is a string or an int (`norm` after a load).

const _ThemeData = preload("res://themes/theme_data.gd")
const DATA_SUB := "towns/matters.json"
const PART := "matter"
const BP := 10000
const LOT_PICK := 0x7400      # STREAM_TWN_LIFE keys (this file's namespace)
const LOT_END := 0x7401       # STREAM_TWN_ACT
const N_LOT := 3.0            # the lot's weight beside a matter's particularity

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(DATA_SUB)
		_doc = v if v is Dictionary else {}
	return _doc


static func setting(key: String, dflt: int) -> int:
	return int((doc().get("settings", {}) as Dictionary).get(key, dflt))


static func word(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func matter(id: String) -> Dictionary:
	for m_v: Variant in (doc().get("matters", []) as Array):
		if String((m_v as Dictionary).get("id", "")) == id:
			return m_v
	return {}


## A loaded value with its whole numbers as ints again (a save's JSON numbers come back as floats).
static func norm(v: Variant) -> Variant:
	if v is float:
		return int(v)
	if v is Dictionary:
		var out: Dictionary = {}
		for k: Variant in (v as Dictionary).keys():
			out[String(k)] = norm((v as Dictionary)[k])
		return out
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return norm(x))
	return v


# ------------------------------------------------------------------ choosing a matter (pure)

## How particular `m` is to this town, -1 when the town does not meet its needs. `near` is the nearest neighbour's
## town record ({} for none), `have` the kinds the town keeps.
static func score(m: Dictionary, town: Dictionary, near: Dictionary, have: Dictionary, crises: Array) -> int:
	var nd: Dictionary = m.get("needs", {}) as Dictionary
	var sc := 0
	if nd.has("crises_any"):
		if not _meets(nd["crises_any"] as Array, crises):
			return -1
		sc += 10
	if nd.has("trades_any"):
		if not _meets(nd["trades_any"] as Array, town.get("trades", []) as Array):
			return -1
		sc += 1
	if nd.has("cultures"):
		if not (String(town.get("culture", "")) in (nd["cultures"] as Array)):
			return -1
		sc += 3
	if nd.has("families"):
		if not (String(town.get("family", "")) in (nd["families"] as Array)):
			return -1
		sc += 2
	for f: Variant in (nd.get("facts", []) as Array):
		if not bool((town.get("facts", {}) as Dictionary).get(String(f), false)):
			return -1
		sc += 1
	var w := int(town.get("wealth", 1))
	if w < int(nd.get("wealth_min", 0)) or w > int(nd.get("wealth_max", 3)):
		return -1
	if nd.has("lacks_any"):
		if lacking(nd["lacks_any"] as Array, have) == "":
			return -1
		sc += 1
	if bool(nd.get("neighbour", false)):
		if near.is_empty():
			return -1
		sc += 1
	if bool(nd.get("rival", false)):
		if not _meets(near.get("trades", []) as Array, town.get("trades", []) as Array):
			return -1
		sc += 1
	return sc


static func _meets(want: Array, got: Array) -> bool:
	for w: Variant in want:
		if String(w) in got:
			return true
	return false


static func lacking(kinds: Array, have: Dictionary) -> String:
	for k: Variant in kinds:
		if not have.has(String(k)):
			return String(k)
	return ""


## Whether the crisis that `m` is about has ended: it needs one of some, and the town has none of them now.
static func over(m: Dictionary, crises: Array) -> bool:
	var want: Array = (m.get("needs", {}) as Dictionary).get("crises_any", []) as Array
	return not want.is_empty() and not _meets(want, crises)


## The matter's three people as business ids {teller, stepper, ender}, each the first of the beat's `at` kinds not taken
## by another beat; the stepper of a step `abroad` keeps a business of the neighbour. {} when one is missing.
static func hosts(m: Dictionary, bs: Array, near_bs: Array) -> Dictionary:
	var out: Dictionary = {}
	var taken: Dictionary = {}
	for beat: Array in [["tell", "teller"], ["step", "stepper"], ["end", "ender"]]:
		var b: Dictionary = m.get(beat[0], {}) as Dictionary
		var pool: Array = near_bs if bool(b.get("abroad", false)) else bs
		var got := ""
		for k: Variant in (b.get("at", []) as Array):
			for biz: Dictionary in pool:
				if got == "" and String(biz.get("kind", "")) == String(k) and not taken.has(String(biz["bid"])):
					got = String(biz["bid"])
		if got == "":
			return {}
		taken[got] = true
		out[beat[1]] = got
	return out


## The matter now on in `town` for its `n`-th: {id, teller, stepper, ender}, {} when none fits. The most particular first,
## with a lot between those close to it; never `last`, and not one of `avoid` (the slot's matters in other towns) while
## there is another.
static func pick(seed: int, town: Dictionary, bs: Array, near: Dictionary, near_bs: Array, crises: Array, n: int, last: String, avoid: Array = []) -> Dictionary:
	var have: Dictionary = {}
	for b: Dictionary in bs:
		have[String(b.get("kind", ""))] = true
	for pass_i in 2:
		var best: Dictionary = {}
		var best_s := -1.0
		var i := 0
		for m_v: Variant in (doc().get("matters", []) as Array):
			var m: Dictionary = m_v
			i += 1
			var id := String(m.get("id", ""))
			if id == last or (pass_i == 0 and id in avoid):
				continue
			var sc := score(m, town, near, have, crises)
			if sc < 0:
				continue
			var h := hosts(m, bs, near_bs)
			if h.is_empty():
				continue
			var s := float(sc) + N_LOT * RealmRng.draw_f01(seed, absi(("%s:%s" % [String(town.get("sid", "")), id]).hash()), RealmRng.STREAM_TWN_LIFE, LOT_PICK, n)
			if s > best_s:
				best_s = s
				best = h
				best["id"] = id
		if not best.is_empty():
			return best
	return {}


# ------------------------------------------------------------------ a town's record (pure)

static func blank() -> Dictionary:
	return {"id": "", "stage": "", "side": "", "choice": "", "day": 0, "teller": "", "stepper": "", "ender": "", "n": 0, "last": "", "rest_until": 0,
		"mark": {}, "mark_until": 0, "seen": 0}


static func take(rec: Dictionary, got: Dictionary, side: String, day: int) -> void:
	for k: String in ["id", "teller", "stepper", "ender"]:
		rec[k] = String(got.get(k, ""))
	rec["stage"] = "taken"
	rec["side"] = side
	rec["choice"] = ""
	rec["day"] = day
	rec["n"] = int(rec.get("n", 0)) + 1


static func stepped(rec: Dictionary, choice: String, day: int) -> void:
	rec["stage"] = "stepped"
	rec["choice"] = choice
	rec["day"] = day


## The matter is over on `day`: the rest begins, and `mark` ({}: none, an older one stays) on the town for its days.
static func close(rec: Dictionary, mark: Dictionary, day: int) -> void:
	rec["last"] = String(rec.get("id", ""))
	for k: String in ["id", "stage", "side", "choice", "teller", "stepper", "ender"]:
		rec[k] = ""
	rec["day"] = day
	rec["rest_until"] = day + setting("rest_days", 3)
	if mark.is_empty():      # the last matter's mark, if it is still on, stays
		return
	rec["mark"] = {"prices": norm(mark.get("prices", {})), "about": String(mark.get("about", ""))}
	rec["mark_until"] = day + setting("mark_days", 6)


## Whether the record's next beat may be had on `day`: the day after the last one, or later.
static func ripe(rec: Dictionary, day: int) -> bool:
	return String(rec.get("stage", "")) != "" and day > int(rec.get("day", 0))


## Whether nobody came for the next beat in time (settled without the player).
static func stale(rec: Dictionary, day: int) -> bool:
	return String(rec.get("stage", "")) != "" and day > int(rec.get("day", 0)) + setting("wait_days", 7)


static func mark_on(rec: Dictionary, day: int) -> Dictionary:
	return rec.get("mark", {}) as Dictionary if day < int(rec.get("mark_until", 0)) else {}


## The mark's basis points on the prices of a business of `kind` on `day`, inside +-price_bp_cap.
static func mark_price(rec: Dictionary, kind: String, day: int) -> int:
	var p: Dictionary = mark_on(rec, day).get("prices", {}) as Dictionary
	var cap := setting("price_bp_cap", 2000)
	return clampi(int(p.get(kind, p.get("*", 0))), -cap, cap)


## How a stepped matter comes out (pure, seeded by town, slot and the matter's number: a reload tells it the same):
## {won, text, effects, mark}.
static func outcome(seed: int, slot: int, sid: String, rec: Dictionary) -> Dictionary:
	var m := matter(String(rec.get("id", "")))
	var o: Dictionary = ((m.get("end", {}) as Dictionary).get("outcomes", {}) as Dictionary).get(String(rec.get("choice", "")), {}) as Dictionary
	if o.is_empty():
		return {}
	var p := clampf(float(o.get("p", 0.5)) + float((o.get("p_side", {}) as Dictionary).get(String(rec.get("side", "")), 0.0)), 0.05, 0.95)
	var ent := absi(("%d:%s:%s" % [slot, sid, String(rec["id"])]).hash())
	var won := RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_ACT, LOT_END, int(rec.get("n", 0))) < p
	var r: Dictionary = o["win" if won else "lose"]
	return {"won": won, "text": String(r.get("text", "")), "effects": (r.get("effects", []) as Array).duplicate(true), "mark": (r.get("mark", {}) as Dictionary).duplicate(true)}


## Notes a visit at a business on `day`; the number of different days there (long away begins again).
static func note_visit(seen: Dictionary, bid: String, day: int) -> int:
	var rg: Dictionary = (doc().get("settings", {}) as Dictionary).get("regular", {}) as Dictionary
	var r: Dictionary = seen.get(bid, {"n": 0, "last": -1, "usual": -1}) as Dictionary
	if int(r["n"]) == 0 or day - int(r["last"]) > int(rg.get("forget_days", 14)):
		r = {"n": 1, "last": day, "usual": -1}
	elif day > int(r["last"]):
		r["n"] = mini(int(r["n"]) + 1, 999)
		r["last"] = day
	seen[bid] = r
	_cap(seen, int(rg.get("cap", 80)), "last", bid)
	return int(r["n"])


## Drops the entries with the smallest `key` until `d` holds at most `cap`, never `keep`.
static func _cap(d: Dictionary, cap: int, key: String, keep: String) -> void:
	while d.size() > maxi(1, cap):
		var old := ""
		for k: String in d.keys():
			if k != keep and (old == "" or int((d[k] as Dictionary).get(key, 0)) < int((d[old] as Dictionary).get(key, 0))):
				old = k
		if old == "":
			return
		d.erase(old)


# ------------------------------------------------------------------ in the world

var _heard_day: Array = []       # sid -> the offer `heard` found: it holds for the day
var _heard_on: Dictionary = {}


func _part(tl: TownLife, lv: Node) -> Dictionary:
	var p := TownLifeLog.of(lv.get(&"session")).part(tl._slot(lv), PART)
	for k: String in ["towns", "seen", "heard"]:
		if not (p.get(k, null) is Dictionary):
			p[k] = {}
	return p


## The slot's record of a town, {} when it has none and `make` is false.
func record(tl: TownLife, lv: Node, sid: String, make := false) -> Dictionary:
	var ts: Dictionary = _part(tl, lv)["towns"]
	if not ts.has(sid):
		if not make:
			return {}
		ts[sid] = blank()
	return ts[sid]


## What is on in the town now, brought up to today: {stage ("offer", "taken", "stepped", "" for nothing), id, teller, stepper,
## ender}. An offer is not kept: it follows from the world until the player answers it.
func state(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var town := tl.town_of(lv, sid)
	if not bool(town.get("own_people", false)):
		return {"stage": ""}
	var rec := record(tl, lv, sid)
	var day := tl.today(lv)
	if not rec.is_empty() and String(rec["stage"]) != "":
		if tl.business(lv, String(rec["stepper"])).is_empty() or tl.business(lv, String(rec["ender"])).is_empty():
			close(rec, {}, day)      # the town was planned anew and one of its people is gone
		elif stale(rec, day):
			_settle_without(tl, lv, sid, rec)
		else:
			return rec
	if not rec.is_empty() and day < int(rec["rest_until"]):
		return {"stage": ""}
	return _offer(tl, lv, sid)


## The offer that is on in the town now, if the player has been told of it; else {}. For what must not know more than he does
## (the goal line, free_goal.gd). Changes nothing.
func heard(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var id := String((_part(tl, lv)["heard"] as Dictionary).get(sid, ""))
	if id == "" or tl.today(lv) < int(record(tl, lv, sid).get("rest_until", 0)):
		return {}
	var day := [tl.today(lv), tl._slot(lv)]
	if _heard_day != day:
		_heard_day = day
		_heard_on.clear()
	if not _heard_on.has(sid):
		_heard_on[sid] = _offer(tl, lv, sid)
	return _heard_on[sid] if String((_heard_on[sid] as Dictionary).get("id", "")) == id else {}


## The matter a keeper of `sid` would tell of now. The country's towns are gone through in their order, each leaving out
## what the slot has met elsewhere and what the towns before it have on, so neighbours do not tell the same tale.
func _offer(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var ts: Dictionary = _part(tl, lv)["towns"]
	var day := tl.today(lv)
	var on: Array = []
	for e: Dictionary in tl.towns(lv):
		var town: Dictionary = e["town"]
		var o := String(town["sid"])
		if not bool(town.get("own_people", false)):
			continue
		var rec: Dictionary = ts.get(o, {}) as Dictionary
		var free := rec.is_empty() or (String(rec["stage"]) == "" and day >= int(rec["rest_until"]))
		if not free and o != sid:
			continue
		var avoid := on.duplicate()
		for k: String in ts.keys():
			if k != o:
				avoid.append_array([String((ts[k] as Dictionary).get("id", "")), String((ts[k] as Dictionary).get("last", ""))])
		var near := _near(tl, lv, town)
		var got := pick(tl._seed(lv.get(&"session")), town, e["businesses"], near, _bs(tl, lv, String(near.get("sid", ""))), tl.crises_at(lv, o),
			int(rec.get("n", 0)), String(rec.get("last", "")), avoid)
		if o == sid:
			if not got.is_empty():
				got["stage"] = "offer"
				return got
			break
		on.append(String(got.get("id", "")))
	return {"stage": ""}


func _bs(tl: TownLife, lv: Node, sid: String) -> Array:
	for e: Dictionary in tl.towns(lv):
		if String((e["town"] as Dictionary)["sid"]) == sid:
			return e["businesses"]
	return []


func _near(tl: TownLife, lv: Node, town: Dictionary) -> Dictionary:
	for t: Dictionary in TownIdentity.neighbours(town, tl.towns(lv), 8):
		if bool(t.get("own_people", false)):
			return t
	return {}


## Nobody came: what was begun and not carried on is told of in the town for a while; what was carried on comes out as it
## would have, without the player's share of it.
func _settle_without(tl: TownLife, lv: Node, sid: String, rec: Dictionary) -> void:
	var on := int(rec["day"]) + setting("wait_days", 7)
	var v := vars(tl, lv, sid, rec)
	if String(rec["stage"]) == "stepped":
		var o := outcome(tl._seed(lv.get(&"session")), tl._slot(lv), sid, rec)
		_leave_mark(tl, lv, sid, o.get("mark", {}) as Dictionary)
		close(rec, _filled(o.get("mark", {}) as Dictionary, v), on)
	else:
		close(rec, {"about": word("about_lapsed")}, on)


static func _filled(mark: Dictionary, v: Dictionary) -> Dictionary:
	var out := mark.duplicate(true)
	out["about"] = TownModel.fill(String(mark.get("about", "")), v)
	return out


## The mark's friendships and shelves, once: the shelves refill and the friendships move by the usual rules after it.
func _leave_mark(tl: TownLife, lv: Node, sid: String, mark: Dictionary) -> void:
	var fr: Dictionary = mark.get("friends", {}) as Dictionary
	var sh: Dictionary = mark.get("shelves", {}) as Dictionary
	for b: Dictionary in _bs(tl, lv, sid):
		var k := String(b["kind"])
		if not fr.has(k) and not sh.has(k):
			continue
		var st := tl.state_of(lv, b)
		if fr.has(k):
			tl._friend(st, int(fr[k]))
		if sh.has(k):
			for r: String in (st["stock"] as Dictionary).keys():
				(st["stock"] as Dictionary)[r] = floori(float(int(st["stock"][r])) * clampf(float(sh[k]), 0.0, 1.0))
		TownLifeLog.of(lv.get(&"session")).set_biz(tl._slot(lv), String(b["bid"]), st)


## The words a matter's texts fill in.
func vars(tl: TownLife, lv: Node, sid: String, on: Dictionary) -> Dictionary:
	var town := tl.town_of(lv, sid)
	var m := matter(String(on.get("id", "")))
	var have: Dictionary = {}
	for b: Dictionary in _bs(tl, lv, sid):
		have[String(b["kind"])] = true
	var lack := lacking((m.get("needs", {}) as Dictionary).get("lacks_any", []) as Array, have)
	var v := {"town": String(town.get("name", "")), "neighbour": String(_near(tl, lv, town).get("name", "")), "name": String(m.get("name", "")),
		"lack": String((TownCatalog.kind(lack).get("words", {}) as Dictionary).get("noun", lack)) if lack != "" else ""}
	for r: String in ["teller", "stepper", "ender"]:
		var b2 := tl.business(lv, String(on.get(r, "")))
		v[r + "_shop"] = String(b2.get("name", ""))
		v[r] = String(b2.get("keeper", ""))
	return v


## The towns whose matter has a beat at business `biz`: its own, and one that sends the player here from abroad:
## [{sid, on, beat}] with beat tell | step | end, only beats that may be had today.
func beats_at(tl: TownLife, lv: Node, biz: Dictionary) -> Array:
	var out: Array = []
	var day := tl.today(lv)
	var bid := String(biz["bid"])
	var sids: Array = [String(biz["sid"])]
	for o: String in (_part(tl, lv)["towns"] as Dictionary).keys():
		if not (o in sids):
			sids.append(o)
	for sid: String in sids:
		var on := state(tl, lv, sid)
		match String(on["stage"]):
			"offer":
				if String(on["teller"]) == bid:
					out.append({"sid": sid, "on": on, "beat": "tell"})
			"taken":
				if String(on["stepper"]) == bid and ripe(on, day):
					out.append({"sid": sid, "on": on, "beat": "step"})
			"stepped":
				if String(on["ender"]) == bid and ripe(on, day):
					out.append({"sid": sid, "on": on, "beat": "end"})
	return out


## One row at most for a matter, and one for the usual.
func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var t := tl as TownLife
	if String(biz["sid"]) == TownLife.VALLEY_SID or t.banned(st):
		return []
	var out: Array = []
	var open := t.is_open_now(lv, biz)
	var bt := beats_at(t, lv, biz)
	if not bt.is_empty() and open:
		var b: Dictionary = bt[0]
		if String(b["beat"]) == "tell":
			_part(t, lv)["heard"][String(b["sid"])] = String((b["on"] as Dictionary)["id"])
		var v := vars(t, lv, String(b["sid"]), b["on"] as Dictionary)
		out.append({"id": "%s:%s:%s" % [PART, String(b["beat"]), String(b["sid"])], "text": TownModel.fill(word(String(b["beat"]) + "_label"), v),
			"enabled": true, "hint": TownModel.fill(word(String(b["beat"]) + "_hint"), v)})
	var u := usual(t, lv, biz, st)
	if not u.is_empty() and open:
		var mw := String(TownCatalog.top().get("money_word", ""))
		out.append({"id": PART + ":usual", "text": TownModel.fill(word("usual_label"), {"item": String((u["row"] as Dictionary)["words"]), "price": int(u["price"]), "money": mw}),
			"enabled": t.money_of(lv.get(&"session"), t._slot(lv)) >= int(u["price"]), "hint": word("usual_hint")})
	return out


## Words above the greeting on the main card: the day the keeper first counts the player a regular. Also notes the visit.
func extra_body(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> String:
	var t := tl as TownLife
	if String(biz["sid"]) == TownLife.VALLEY_SID or t.banned(st) or not t.is_open_now(lv, biz):
		return ""
	var rg: Dictionary = (doc().get("settings", {}) as Dictionary).get("regular", {}) as Dictionary
	var n := note_visit(_part(t, lv)["seen"] as Dictionary, String(biz["bid"]), t.today(lv))
	return word("regular_line") if n == int(rg.get("days", 3)) else ""


## The usual at `biz` today {row, price}: the first thing on its shelves, for a regular who has not had it today.
func usual(tl: TownLife, lv: Node, biz: Dictionary, st: Dictionary) -> Dictionary:
	var rg: Dictionary = (doc().get("settings", {}) as Dictionary).get("regular", {}) as Dictionary
	var r: Dictionary = (_part(tl, lv)["seen"] as Dictionary).get(String(biz["bid"]), {}) as Dictionary
	if int(r.get("n", 0)) < int(rg.get("days", 3)) or int(r.get("usual", -1)) == tl.today(lv):
		return {}
	var crises := tl.crises_at(lv, String(biz["sid"]))
	for row: Dictionary in TownModel.rows_of(biz, crises):
		if int((st["stock"] as Dictionary).get(String(row["id"]), 0)) > 0 and not (row.get("use", {}) as Dictionary).has("sleep"):
			var full := TownModel.price_of(biz, row, crises, int(st.get("friend", 0)), [], price_bp(tl, lv, biz))
			return {"row": row, "price": maxi(1, (full * int(rg.get("off_bp", 5000))) / BP)}
	return {}


## The town's mark on this business's prices (TownLife asks every part), in basis points added.
func price_bp(tl: Object, lv: Node, biz: Dictionary) -> int:
	var t := tl as TownLife
	return mark_price(record(t, lv, String(biz["sid"])), String(biz["kind"]), t.today(lv))


## What keepers add when asked about their town: where the matter stands, and the last one's mark.
func about_more(tl: Object, lv: Node, sid: String) -> Array:
	var t := tl as TownLife
	var out: Array = []
	var on := state(t, lv, sid)
	var key := String({"offer": "about_offer", "taken": "about_step", "stepped": "about_end"}.get(String(on["stage"]), ""))
	if key != "" and (key == "about_offer" or ripe(on, t.today(lv))):
		if key == "about_offer":
			_part(t, lv)["heard"][sid] = String(on["id"])
		var abroad := key == "about_step" and bool((matter(String(on["id"])).get("step", {}) as Dictionary).get("abroad", false))
		out.append(TownModel.fill(word("taken_abroad" if abroad else key), vars(t, lv, sid, on)))
	var said := String(mark_on(record(t, lv, sid), t.today(lv)).get("about", ""))
	if said != "":
		out.append(TownModel.fill(said, {"town": String(t.town_of(lv, sid).get("name", ""))}))
	return out


# ------------------------------------------------------------------ the player's answers

func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var t := tl as TownLife
	var a := id.split(":")
	var st := t.state_of(lv, biz)
	if t.banned(st) or not t.is_open_now(lv, biz) or a.size() < 2:
		return {"ok": false, "text": ""}
	if a[1] == "usual":
		return _take_usual(t, lv, biz, st)
	var beat := {}
	for b: Dictionary in beats_at(t, lv, biz):
		if a.size() >= 3 and String(b["beat"]) == a[1] and String(b["sid"]) == a[2]:
			beat = b
	if beat.is_empty():
		return {"ok": false, "text": ""}
	var ans := String(a[3]) if a.size() >= 4 else ""
	match String(beat["beat"]):
		"tell":
			return _tell(t, lv, biz, beat, ans)
		"step":
			return _step(t, lv, biz, st, beat, ans)
	return _end(t, lv, biz, st, beat)


func _page(t: TownLife, lv: Node, biz: Dictionary, name: String, body: String, rows: Array) -> void:
	var ch := rows.duplicate()
	ch.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	ch.append({"id": "leave", "text": TownCatalog.word("leave"), "enabled": true, "hint": ""})
	t.show_page(lv, PART, {"title": name.left(1).to_upper() + name.substr(1), "subtitle": String(biz.get("keeper", "")), "body": body, "facts": [],
		"choices": ch, "show_hints": true})


func _tell(t: TownLife, lv: Node, biz: Dictionary, beat: Dictionary, ans: String) -> Dictionary:
	var sid := String(beat["sid"])
	var on: Dictionary = beat["on"]
	var m := matter(String(on["id"]))
	var td: Dictionary = m["tell"]
	var v := vars(t, lv, sid, on)
	var base := "%s:tell:%s" % [PART, sid]
	if ans == "":
		var rows: Array = []
		for s_v: Variant in (td["sides"] as Array):
			var s: Dictionary = s_v
			rows.append({"id": base + ":" + String(s["id"]), "text": TownModel.fill(String(s["label"]), v), "enabled": true, "hint": TownModel.fill(String(s.get("hint", "")), v)})
		rows.append({"id": base + ":aside", "text": word("set_aside"), "enabled": true, "hint": word("set_aside_hint")})
		var body := TownModel.fill(String(td["text"]), v)
		_page(t, lv, biz, String(m["name"]), body, rows)
		return {"ok": true, "text": body, "matter": String(on["id"]), "beat": "tell"}
	var day := t.today(lv)
	var rec := record(t, lv, sid, true)
	_cap(_part(t, lv)["towns"] as Dictionary, setting("towns_cap", 24), "day", sid)
	if ans == "aside":
		take(rec, on, "", day)
		close(rec, {}, day)
		_page(t, lv, biz, String(m["name"]), word("set_aside_text"), [])
		return {"ok": true, "text": word("set_aside_text"), "matter": String(on["id"]), "beat": "aside"}
	var known := false
	for s_v2: Variant in (td["sides"] as Array):
		known = known or String((s_v2 as Dictionary)["id"]) == ans
	if not known:
		return {"ok": false, "text": ""}
	take(rec, on, ans, day)
	var go := TownModel.fill(word("taken_abroad" if bool((m["step"] as Dictionary).get("abroad", false)) else "taken"), v)
	_page(t, lv, biz, String(m["name"]), go, [])
	_journal(t, lv, TownModel.fill(word("journal_taken"), v), go)
	return {"ok": true, "text": go, "matter": String(on["id"]), "beat": "taken"}


func _step(t: TownLife, lv: Node, biz: Dictionary, st: Dictionary, beat: Dictionary, ans: String) -> Dictionary:
	var sid := String(beat["sid"])
	var rec: Dictionary = beat["on"]
	var m := matter(String(rec["id"]))
	var sd: Dictionary = m["step"]
	var v := vars(t, lv, sid, rec)
	var mw := String(TownCatalog.top().get("money_word", ""))
	var money := t.money_of(lv.get(&"session"), t._slot(lv))
	if over(m, t.crises_at(lv, sid)):      # the siege is lifted, the row is built again: there is nothing left to choose
		var od: Dictionary = m.get("over", {}) as Dictionary
		var gone := TownModel.fill(String(od.get("text", "")), v)
		var left := TownModel.fill(String(od.get("about", "")), v)
		close(rec, {"about": left}, t.today(lv))
		_page(t, lv, biz, String(m["name"]), gone, [])
		_journal(t, lv, TownModel.fill(word("journal_done"), v), left)
		return {"ok": true, "text": gone, "matter": String(m["id"]), "beat": "over"}
	var rows: Array = []
	for c_v: Variant in (sd["choices"] as Array):
		var c: Dictionary = c_v
		var cost := int(c.get("cost", 0))
		var can := money >= cost and _carries(t, lv, c)
		if String(c["id"]) == ans:
			if not can:
				return {"ok": false, "text": TownModel.fill(TownCatalog.word("short"), {"price": cost, "money": mw}) if money < cost else ""}
			var effs: Array = []
			if cost > 0:
				effs.append({"coin": -cost})  # theme-lint: ok (the effect schema key)
			if c.get("good", null) is Array:
				effs.append({"good": [String((c["good"] as Array)[0]), -int((c["good"] as Array)[1])]})
			effs.append_array((c.get("effects", []) as Array).duplicate(true))
			var applied := t.apply_effects(lv, biz, st, effs)
			TownLifeLog.of(lv.get(&"session")).set_biz(t._slot(lv), String(biz["bid"]), st)
			stepped(rec, ans, t.today(lv))
			var said := TownModel.fill(word("stepped"), v)
			_page(t, lv, biz, String(m["name"]), said, [])
			return {"ok": true, "text": said, "matter": String(rec["id"]), "beat": "stepped", "applied": applied}
		rows.append({"id": "%s:step:%s:%s" % [PART, sid, String(c["id"])], "text": TownModel.fill(String(c["label"]), v) + (" (%d %s)" % [cost, mw] if cost > 0 else ""),
			"enabled": can, "hint": TownModel.fill(String(c.get("hint", "")), v)})
	if ans != "":
		return {"ok": false, "text": ""}
	var body := TownModel.fill(String((sd["text"] as Dictionary).get(String(rec["side"]), "")), v)
	_page(t, lv, biz, String(m["name"]), body, rows)
	return {"ok": true, "text": body, "matter": String(rec["id"]), "beat": "step"}


func _carries(t: TownLife, lv: Node, c: Dictionary) -> bool:
	if not (c.get("good", null) is Array):
		return true
	var g: Array = c["good"]
	var sf: Object = (lv.get(&"session") as Object).get(&"surfaces")
	return sf != null and int(sf.call(&"goods_of", t._slot(lv), StringName(String(g[0])))) >= int(g[1])


func _end(t: TownLife, lv: Node, biz: Dictionary, st: Dictionary, beat: Dictionary) -> Dictionary:
	var sid := String(beat["sid"])
	var rec: Dictionary = beat["on"]
	var id := String(rec["id"])
	var m := matter(id)
	var v := vars(t, lv, sid, rec)
	var o := outcome(t._seed(lv.get(&"session")), t._slot(lv), sid, rec)
	if o.is_empty():
		close(rec, {}, t.today(lv))
		return {"ok": false, "text": ""}
	var applied := t.apply_effects(lv, biz, st, o["effects"] as Array)
	TownLifeLog.of(lv.get(&"session")).set_biz(t._slot(lv), String(biz["bid"]), st)
	var mark := _filled(o["mark"] as Dictionary, v)
	_leave_mark(t, lv, sid, mark)
	close(rec, mark, t.today(lv))
	var text := TownModel.fill(String(o["text"]), v)
	if over(m, t.crises_at(lv, sid)):
		text = word("end_over") + "\n\n" + text
	for a: Dictionary in applied:
		if String(a["key"]) == "rumour" and String(a["value"]) != "":
			text += " " + String(a["value"])
	_page(t, lv, biz, String(m["name"]), text, [])
	_journal(t, lv, TownModel.fill(word("journal_done"), v), String(mark["about"]))
	if bool(o["won"]):
		TownMemory.note(lv.get(&"session"), TownLife._slot(lv), int(t.town_of(lv, String(biz["sid"])).get("settlement_id", 0)), TownMemory.ALL, "helped")
	return {"ok": true, "text": text, "matter": id, "beat": "end", "won": bool(o["won"]), "applied": applied}


func _take_usual(t: TownLife, lv: Node, biz: Dictionary, st: Dictionary) -> Dictionary:
	var u := usual(t, lv, biz, st)
	var s: Object = lv.get(&"session")
	if u.is_empty() or t.money_of(s, t._slot(lv)) < int(u["price"]):
		return {"ok": false, "text": ""}
	var row: Dictionary = u["row"]
	t.pay(lv, -int(u["price"]))
	(st["stock"] as Dictionary)[String(row["id"])] = int(st["stock"][String(row["id"])]) - 1
	st["till"] = int(st.get("till", 0)) + int(u["price"])
	t._friend(st, int(((doc().get("settings", {}) as Dictionary).get("regular", {}) as Dictionary).get("friend", 1)))
	var applied := t.apply_effects(lv, biz, st, t._use_effects(row.get("use", {})))
	TownLifeLog.of(s).set_biz(t._slot(lv), String(biz["bid"]), st)
	((_part(t, lv)["seen"] as Dictionary)[String(biz["bid"])] as Dictionary)["usual"] = t.today(lv)
	t.present_main(lv, word("usual_text"))
	return {"ok": true, "text": word("usual_text"), "price": int(u["price"]), "row": String(row["id"]), "applied": applied}


func _journal(t: TownLife, lv: Node, title: String, body: String) -> void:
	var sf: Object = (lv.get(&"session") as Object).get(&"surfaces")
	if sf != null and title != "" and body != "":
		sf.call(&"submit", t._slot(lv), &"add_journal", {"kind": &"rumour", "title": title, "body": body})
		sf.call(&"flush")      # else the entry waits for the next command and is not in the journal when he looks
