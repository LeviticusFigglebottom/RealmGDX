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
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(DATA_SUB)
		_doc = v if v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_matter.gd doc:36")
	return _doc


static func setting(key: String, dflt: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int((doc().get("settings", {}) as Dictionary).get(key, dflt))


static func word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func matter(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for m_v: Variant in (doc().get("matters", []) as Array):
		if String((m_v as Dictionary).get("id", "")) == id:
			return m_v
	zzt = LoadTrace.zz(zzt, "town_matter.gd matter:51")
	return {}


## A loaded value with its whole numbers as ints again (a save's JSON numbers come back as floats).
static func norm(v: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	if v is float:
		return int(v)
	zzt = LoadTrace.zz(zzt, "town_matter.gd norm:58")
	if v is Dictionary:
		var out: Dictionary = {}
		for k: Variant in (v as Dictionary).keys():
			out[String(k)] = norm((v as Dictionary)[k])
		return out
	zzt = LoadTrace.zz(zzt, "town_matter.gd norm:63")
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return norm(x))
	zzt = LoadTrace.zz(zzt, "town_matter.gd norm:65")
	return v


# ------------------------------------------------------------------ choosing a matter (pure)

## How particular `m` is to this town, -1 when the town does not meet its needs. `near` is the nearest neighbour's
## town record ({} for none), `have` the kinds the town keeps.
static func score(m: Dictionary, town: Dictionary, near: Dictionary, have: Dictionary, crises: Array) -> int:
	var zzt := Time.get_ticks_usec()
	var nd: Dictionary = m.get("needs", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_matter.gd score:74")
	var sc := 0
	zzt = LoadTrace.zz(zzt, "town_matter.gd score:75")
	if nd.has("crises_any"):
		if not _meets(nd["crises_any"] as Array, crises):
			return -1
		sc += 10
	zzt = LoadTrace.zz(zzt, "town_matter.gd score:79")
	if nd.has("trades_any"):
		if not _meets(nd["trades_any"] as Array, town.get("trades", []) as Array):
			return -1
		sc += 1
	zzt = LoadTrace.zz(zzt, "town_matter.gd score:83")
	if nd.has("cultures"):
		if not (String(town.get("culture", "")) in (nd["cultures"] as Array)):
			return -1
		sc += 3
	zzt = LoadTrace.zz(zzt, "town_matter.gd score:87")
	if nd.has("families"):
		if not (String(town.get("family", "")) in (nd["families"] as Array)):
			return -1
		sc += 2
	zzt = LoadTrace.zz(zzt, "town_matter.gd score:91")
	for f: Variant in (nd.get("facts", []) as Array):
		if not bool((town.get("facts", {}) as Dictionary).get(String(f), false)):
			return -1
		sc += 1
	zzt = LoadTrace.zz(zzt, "town_matter.gd score:95")
	var w := int(town.get("wealth", 1))
	zzt = LoadTrace.zz(zzt, "town_matter.gd score:96")
	if w < int(nd.get("wealth_min", 0)) or w > int(nd.get("wealth_max", 3)):
		return -1
	zzt = LoadTrace.zz(zzt, "town_matter.gd score:98")
	if nd.has("lacks_any"):
		if lacking(nd["lacks_any"] as Array, have) == "":
			return -1
		sc += 1
	zzt = LoadTrace.zz(zzt, "town_matter.gd score:102")
	if bool(nd.get("neighbour", false)):
		if near.is_empty():
			return -1
		sc += 1
	zzt = LoadTrace.zz(zzt, "town_matter.gd score:106")
	if bool(nd.get("rival", false)):
		if not _meets(near.get("trades", []) as Array, town.get("trades", []) as Array):
			return -1
		sc += 1
	zzt = LoadTrace.zz(zzt, "town_matter.gd score:110")
	return sc


static func _meets(want: Array, got: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	for w: Variant in want:
		if String(w) in got:
			return true
	zzt = LoadTrace.zz(zzt, "town_matter.gd _meets:117")
	return false


static func lacking(kinds: Array, have: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	for k: Variant in kinds:
		if not have.has(String(k)):
			return String(k)
	zzt = LoadTrace.zz(zzt, "town_matter.gd lacking:124")
	return ""


## Whether the crisis that `m` is about has ended: it needs one of some, and the town has none of them now.
static func over(m: Dictionary, crises: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	var want: Array = (m.get("needs", {}) as Dictionary).get("crises_any", []) as Array
	zzt = LoadTrace.zz(zzt, "town_matter.gd over:130")
	return not want.is_empty() and not _meets(want, crises)


## The matter's three people as business ids {teller, stepper, ender}, each the first of the beat's `at` kinds not taken
## by another beat; the stepper of a step `abroad` keeps a business of the neighbour. {} when one is missing.
static func hosts(m: Dictionary, bs: Array, near_bs: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_matter.gd hosts:137")
	var taken: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_matter.gd hosts:138")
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
	zzt = LoadTrace.zz(zzt, "town_matter.gd hosts:150")
	return out


## The matter now on in `town` for its `n`-th: {id, teller, stepper, ender}, {} when none fits. The most particular first,
## with a lot between those close to it; never `last`, and not one of `avoid` (the slot's matters in other towns) while
## there is another.
static func pick(seed: int, town: Dictionary, bs: Array, near: Dictionary, near_bs: Array, crises: Array, n: int, last: String, avoid: Array = []) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var have: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_matter.gd pick:158")
	for b: Dictionary in bs:
		have[String(b.get("kind", ""))] = true
	zzt = LoadTrace.zz(zzt, "town_matter.gd pick:160")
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
	zzt = LoadTrace.zz(zzt, "town_matter.gd pick:183")
	return {}


# ------------------------------------------------------------------ a town's record (pure)

static func blank() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": "", "stage": "", "side": "", "choice": "", "day": 0, "teller": "", "stepper": "", "ender": "", "n": 0, "last": "", "rest_until": 0,
		"mark": {}, "mark_until": 0, "seen": 0}


static func take(rec: Dictionary, got: Dictionary, side: String, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	for k: String in ["id", "teller", "stepper", "ender"]:
		rec[k] = String(got.get(k, ""))
	zzt = LoadTrace.zz(zzt, "town_matter.gd take:196")
	rec["stage"] = "taken"
	zzt = LoadTrace.zz(zzt, "town_matter.gd take:197")
	rec["side"] = side
	zzt = LoadTrace.zz(zzt, "town_matter.gd take:198")
	rec["choice"] = ""
	zzt = LoadTrace.zz(zzt, "town_matter.gd take:199")
	rec["day"] = day
	zzt = LoadTrace.zz(zzt, "town_matter.gd take:200")
	rec["n"] = int(rec.get("n", 0)) + 1


static func stepped(rec: Dictionary, choice: String, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	rec["stage"] = "stepped"
	zzt = LoadTrace.zz(zzt, "town_matter.gd stepped:205")
	rec["choice"] = choice
	zzt = LoadTrace.zz(zzt, "town_matter.gd stepped:206")
	rec["day"] = day


## The matter is over on `day`: the rest begins, and `mark` ({}: none, an older one stays) on the town for its days.
static func close(rec: Dictionary, mark: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	rec["last"] = String(rec.get("id", ""))
	zzt = LoadTrace.zz(zzt, "town_matter.gd close:212")
	for k: String in ["id", "stage", "side", "choice", "teller", "stepper", "ender"]:
		rec[k] = ""
	zzt = LoadTrace.zz(zzt, "town_matter.gd close:214")
	rec["day"] = day
	zzt = LoadTrace.zz(zzt, "town_matter.gd close:215")
	rec["rest_until"] = day + setting("rest_days", 3)
	zzt = LoadTrace.zz(zzt, "town_matter.gd close:216")
	if mark.is_empty():      # the last matter's mark, if it is still on, stays
		return
	zzt = LoadTrace.zz(zzt, "town_matter.gd close:218")
	rec["mark"] = {"prices": norm(mark.get("prices", {})), "about": String(mark.get("about", ""))}
	zzt = LoadTrace.zz(zzt, "town_matter.gd close:219")
	rec["mark_until"] = day + setting("mark_days", 6)


## Whether the record's next beat may be had on `day`: the day after the last one, or later.
static func ripe(rec: Dictionary, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(rec.get("stage", "")) != "" and day > int(rec.get("day", 0))


## Whether nobody came for the next beat in time (settled without the player).
static func stale(rec: Dictionary, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(rec.get("stage", "")) != "" and day > int(rec.get("day", 0)) + setting("wait_days", 7)


static func mark_on(rec: Dictionary, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return rec.get("mark", {}) as Dictionary if day < int(rec.get("mark_until", 0)) else {}


## The mark's basis points on the prices of a business of `kind` on `day`, inside +-price_bp_cap.
static func mark_price(rec: Dictionary, kind: String, day: int) -> int:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = mark_on(rec, day).get("prices", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_matter.gd mark_price:239")
	var cap := setting("price_bp_cap", 2000)
	zzt = LoadTrace.zz(zzt, "town_matter.gd mark_price:240")
	return clampi(int(p.get(kind, p.get("*", 0))), -cap, cap)


## How a stepped matter comes out (pure, seeded by town, slot and the matter's number: a reload tells it the same):
## {won, text, effects, mark}.
static func outcome(seed: int, slot: int, sid: String, rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var m := matter(String(rec.get("id", "")))
	zzt = LoadTrace.zz(zzt, "town_matter.gd outcome:247")
	var o: Dictionary = ((m.get("end", {}) as Dictionary).get("outcomes", {}) as Dictionary).get(String(rec.get("choice", "")), {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_matter.gd outcome:248")
	if o.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "town_matter.gd outcome:250")
	var p := clampf(float(o.get("p", 0.5)) + float((o.get("p_side", {}) as Dictionary).get(String(rec.get("side", "")), 0.0)), 0.05, 0.95)
	zzt = LoadTrace.zz(zzt, "town_matter.gd outcome:251")
	var ent := absi(("%d:%s:%s" % [slot, sid, String(rec["id"])]).hash())
	zzt = LoadTrace.zz(zzt, "town_matter.gd outcome:252")
	var won := RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_ACT, LOT_END, int(rec.get("n", 0))) < p
	zzt = LoadTrace.zz(zzt, "town_matter.gd outcome:253")
	var r: Dictionary = o["win" if won else "lose"]
	zzt = LoadTrace.zz(zzt, "town_matter.gd outcome:254")
	return {"won": won, "text": String(r.get("text", "")), "effects": (r.get("effects", []) as Array).duplicate(true), "mark": (r.get("mark", {}) as Dictionary).duplicate(true)}


## Notes a visit at a business on `day`; the number of different days there (long away begins again).
static func note_visit(seen: Dictionary, bid: String, day: int) -> int:
	var zzt := Time.get_ticks_usec()
	var rg: Dictionary = (doc().get("settings", {}) as Dictionary).get("regular", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_matter.gd note_visit:260")
	var r: Dictionary = seen.get(bid, {"n": 0, "last": -1, "usual": -1}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_matter.gd note_visit:261")
	if int(r["n"]) == 0 or day - int(r["last"]) > int(rg.get("forget_days", 14)):
		r = {"n": 1, "last": day, "usual": -1}
	elif day > int(r["last"]):
		r["n"] = mini(int(r["n"]) + 1, 999)
		r["last"] = day
	zzt = LoadTrace.zz(zzt, "town_matter.gd note_visit:266")
	seen[bid] = r
	zzt = LoadTrace.zz(zzt, "town_matter.gd note_visit:267")
	_cap(seen, int(rg.get("cap", 80)), "last", bid)
	zzt = LoadTrace.zz(zzt, "town_matter.gd note_visit:268")
	return int(r["n"])


## Drops the entries with the smallest `key` until `d` holds at most `cap`, never `keep`.
static func _cap(d: Dictionary, cap: int, key: String, keep: String) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	var p := TownLifeLog.of(lv.get(&"session")).part(tl._slot(lv), PART)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _part:291")
	for k: String in ["towns", "seen", "heard"]:
		if not (p.get(k, null) is Dictionary):
			p[k] = {}
	zzt = LoadTrace.zz(zzt, "town_matter.gd _part:294")
	return p


## The slot's record of a town, {} when it has none and `make` is false.
func record(tl: TownLife, lv: Node, sid: String, make := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ts: Dictionary = _part(tl, lv)["towns"]
	zzt = LoadTrace.zz(zzt, "town_matter.gd record:300")
	if not ts.has(sid):
		if not make:
			return {}
		ts[sid] = blank()
	zzt = LoadTrace.zz(zzt, "town_matter.gd record:304")
	return ts[sid]


## What is on in the town now, brought up to today: {stage ("offer", "taken", "stepped", "" for nothing), id, teller, stepper,
## ender}. An offer is not kept: it follows from the world until the player answers it.
func state(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var town := tl.town_of(lv, sid)
	zzt = LoadTrace.zz(zzt, "town_matter.gd state:311")
	if not bool(town.get("own_people", false)):
		return {"stage": ""}
	zzt = LoadTrace.zz(zzt, "town_matter.gd state:313")
	var rec := record(tl, lv, sid)
	zzt = LoadTrace.zz(zzt, "town_matter.gd state:314")
	var day := tl.today(lv)
	zzt = LoadTrace.zz(zzt, "town_matter.gd state:315")
	if not rec.is_empty() and String(rec["stage"]) != "":
		if tl.business(lv, String(rec["stepper"])).is_empty() or tl.business(lv, String(rec["ender"])).is_empty():
			close(rec, {}, day)      # the town was planned anew and one of its people is gone
		elif stale(rec, day):
			_settle_without(tl, lv, sid, rec)
		else:
			return rec
	zzt = LoadTrace.zz(zzt, "town_matter.gd state:322")
	if not rec.is_empty() and day < int(rec["rest_until"]):
		return {"stage": ""}
	zzt = LoadTrace.zz(zzt, "town_matter.gd state:324")
	return _offer(tl, lv, sid)


## The offer that is on in the town now, if the player has been told of it; else {}. For what must not know more than he does
## (the goal line, free_goal.gd). Changes nothing.
func heard(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var id := String((_part(tl, lv)["heard"] as Dictionary).get(sid, ""))
	zzt = LoadTrace.zz(zzt, "town_matter.gd heard:331")
	if id == "" or tl.today(lv) < int(record(tl, lv, sid).get("rest_until", 0)):
		return {}
	zzt = LoadTrace.zz(zzt, "town_matter.gd heard:333")
	var day := [tl.today(lv), tl._slot(lv)]
	zzt = LoadTrace.zz(zzt, "town_matter.gd heard:334")
	if _heard_day != day:
		_heard_day = day
		_heard_on.clear()
	zzt = LoadTrace.zz(zzt, "town_matter.gd heard:337")
	if not _heard_on.has(sid):
		_heard_on[sid] = _offer(tl, lv, sid)
	zzt = LoadTrace.zz(zzt, "town_matter.gd heard:339")
	return _heard_on[sid] if String((_heard_on[sid] as Dictionary).get("id", "")) == id else {}


## The matter a keeper of `sid` would tell of now. The country's towns are gone through in their order, each leaving out
## what the slot has met elsewhere and what the towns before it have on, so neighbours do not tell the same tale.
func _offer(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ts: Dictionary = _part(tl, lv)["towns"]
	zzt = LoadTrace.zz(zzt, "town_matter.gd _offer:346")
	var day := tl.today(lv)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _offer:347")
	var on: Array = []
	zzt = LoadTrace.zz(zzt, "town_matter.gd _offer:348")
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
	zzt = LoadTrace.zz(zzt, "town_matter.gd _offer:370")
	return {"stage": ""}


func _bs(tl: TownLife, lv: Node, sid: String) -> Array:
	var zzt := Time.get_ticks_usec()
	for e: Dictionary in tl.towns(lv):
		if String((e["town"] as Dictionary)["sid"]) == sid:
			return e["businesses"]
	zzt = LoadTrace.zz(zzt, "town_matter.gd _bs:377")
	return []


func _near(tl: TownLife, lv: Node, town: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for t: Dictionary in TownIdentity.neighbours(town, tl.towns(lv), 8):
		if bool(t.get("own_people", false)):
			return t
	zzt = LoadTrace.zz(zzt, "town_matter.gd _near:384")
	return {}


## Nobody came: what was begun and not carried on is told of in the town for a while; what was carried on comes out as it
## would have, without the player's share of it.
func _settle_without(tl: TownLife, lv: Node, sid: String, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var on := int(rec["day"]) + setting("wait_days", 7)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _settle_without:391")
	var v := vars(tl, lv, sid, rec)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _settle_without:392")
	if String(rec["stage"]) == "stepped":
		var o := outcome(tl._seed(lv.get(&"session")), tl._slot(lv), sid, rec)
		_leave_mark(tl, lv, sid, o.get("mark", {}) as Dictionary)
		close(rec, _filled(o.get("mark", {}) as Dictionary, v), on)
	else:
		close(rec, {"about": word("about_lapsed")}, on)


static func _filled(mark: Dictionary, v: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := mark.duplicate(true)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _filled:402")
	out["about"] = TownModel.fill(String(mark.get("about", "")), v)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _filled:403")
	return out


## The mark's friendships and shelves, once: the shelves refill and the friendships move by the usual rules after it.
func _leave_mark(tl: TownLife, lv: Node, sid: String, mark: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var fr: Dictionary = mark.get("friends", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_matter.gd _leave_mark:409")
	var sh: Dictionary = mark.get("shelves", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_matter.gd _leave_mark:410")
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
	var zzt := Time.get_ticks_usec()
	var town := tl.town_of(lv, sid)
	zzt = LoadTrace.zz(zzt, "town_matter.gd vars:426")
	var m := matter(String(on.get("id", "")))
	zzt = LoadTrace.zz(zzt, "town_matter.gd vars:427")
	var have: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_matter.gd vars:428")
	for b: Dictionary in _bs(tl, lv, sid):
		have[String(b["kind"])] = true
	zzt = LoadTrace.zz(zzt, "town_matter.gd vars:430")
	var lack := lacking((m.get("needs", {}) as Dictionary).get("lacks_any", []) as Array, have)
	zzt = LoadTrace.zz(zzt, "town_matter.gd vars:431")
	var v := {"town": String(town.get("name", "")), "neighbour": String(_near(tl, lv, town).get("name", "")), "name": String(m.get("name", "")),
		"lack": String((TownCatalog.kind(lack).get("words", {}) as Dictionary).get("noun", lack)) if lack != "" else ""}
	zzt = LoadTrace.zz(zzt, "town_matter.gd vars:433")
	for r: String in ["teller", "stepper", "ender"]:
		var b2 := tl.business(lv, String(on.get(r, "")))
		v[r + "_shop"] = String(b2.get("name", ""))
		v[r] = String(b2.get("keeper", ""))
	zzt = LoadTrace.zz(zzt, "town_matter.gd vars:437")
	return v


## The towns whose matter has a beat at business `biz`: its own, and one that sends the player here from abroad:
## [{sid, on, beat}] with beat tell | step | end, only beats that may be had today.
func beats_at(tl: TownLife, lv: Node, biz: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_matter.gd beats_at:444")
	var day := tl.today(lv)
	zzt = LoadTrace.zz(zzt, "town_matter.gd beats_at:445")
	var bid := String(biz["bid"])
	zzt = LoadTrace.zz(zzt, "town_matter.gd beats_at:446")
	var sids: Array = [String(biz["sid"])]
	zzt = LoadTrace.zz(zzt, "town_matter.gd beats_at:447")
	for o: String in (_part(tl, lv)["towns"] as Dictionary).keys():
		if not (o in sids):
			sids.append(o)
	zzt = LoadTrace.zz(zzt, "town_matter.gd beats_at:450")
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
	zzt = LoadTrace.zz(zzt, "town_matter.gd beats_at:462")
	return out


## One row at most for a matter, and one for the usual.
func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_matter.gd extra_choices:468")
	if String(biz["sid"]) == TownLife.VALLEY_SID or t.banned(st):
		return []
	zzt = LoadTrace.zz(zzt, "town_matter.gd extra_choices:470")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_matter.gd extra_choices:471")
	var open := t.is_open_now(lv, biz)
	zzt = LoadTrace.zz(zzt, "town_matter.gd extra_choices:472")
	var bt := beats_at(t, lv, biz)
	zzt = LoadTrace.zz(zzt, "town_matter.gd extra_choices:473")
	if not bt.is_empty() and open:
		var b: Dictionary = bt[0]
		if String(b["beat"]) == "tell":
			_part(t, lv)["heard"][String(b["sid"])] = String((b["on"] as Dictionary)["id"])
		var v := vars(t, lv, String(b["sid"]), b["on"] as Dictionary)
		out.append({"id": "%s:%s:%s" % [PART, String(b["beat"]), String(b["sid"])], "text": TownModel.fill(word(String(b["beat"]) + "_label"), v),
			"enabled": true, "hint": TownModel.fill(word(String(b["beat"]) + "_hint"), v)})
	zzt = LoadTrace.zz(zzt, "town_matter.gd extra_choices:480")
	var u := usual(t, lv, biz, st)
	zzt = LoadTrace.zz(zzt, "town_matter.gd extra_choices:481")
	if not u.is_empty() and open:
		var mw := String(TownCatalog.top().get("money_word", ""))
		out.append({"id": PART + ":usual", "text": TownModel.fill(word("usual_label"), {"item": String((u["row"] as Dictionary)["words"]), "price": int(u["price"]), "money": mw}),
			"enabled": t.money_of(lv.get(&"session"), t._slot(lv)) >= int(u["price"]), "hint": word("usual_hint")})
	zzt = LoadTrace.zz(zzt, "town_matter.gd extra_choices:485")
	return out


## Words above the greeting on the main card: the day the keeper first counts the player a regular. Also notes the visit.
func extra_body(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_matter.gd extra_body:491")
	if String(biz["sid"]) == TownLife.VALLEY_SID or t.banned(st) or not t.is_open_now(lv, biz):
		return ""
	zzt = LoadTrace.zz(zzt, "town_matter.gd extra_body:493")
	var rg: Dictionary = (doc().get("settings", {}) as Dictionary).get("regular", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_matter.gd extra_body:494")
	var n := note_visit(_part(t, lv)["seen"] as Dictionary, String(biz["bid"]), t.today(lv))
	zzt = LoadTrace.zz(zzt, "town_matter.gd extra_body:495")
	return word("regular_line") if n == int(rg.get("days", 3)) else ""


## The usual at `biz` today {row, price}: the first thing on its shelves, for a regular who has not had it today.
func usual(tl: TownLife, lv: Node, biz: Dictionary, st: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rg: Dictionary = (doc().get("settings", {}) as Dictionary).get("regular", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_matter.gd usual:501")
	var r: Dictionary = (_part(tl, lv)["seen"] as Dictionary).get(String(biz["bid"]), {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_matter.gd usual:502")
	if int(r.get("n", 0)) < int(rg.get("days", 3)) or int(r.get("usual", -1)) == tl.today(lv):
		return {}
	zzt = LoadTrace.zz(zzt, "town_matter.gd usual:504")
	var crises := tl.crises_at(lv, String(biz["sid"]))
	zzt = LoadTrace.zz(zzt, "town_matter.gd usual:505")
	for row: Dictionary in TownModel.rows_of(biz, crises):
		if int((st["stock"] as Dictionary).get(String(row["id"]), 0)) > 0 and not (row.get("use", {}) as Dictionary).has("sleep"):
			var full := TownModel.price_of(biz, row, crises, int(st.get("friend", 0)), [], price_bp(tl, lv, biz))
			return {"row": row, "price": maxi(1, (full * int(rg.get("off_bp", 5000))) / BP)}
	zzt = LoadTrace.zz(zzt, "town_matter.gd usual:509")
	return {}


## The town's mark on this business's prices (TownLife asks every part), in basis points added.
func price_bp(tl: Object, lv: Node, biz: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_matter.gd price_bp:515")
	return mark_price(record(t, lv, String(biz["sid"])), String(biz["kind"]), t.today(lv))


## What keepers add when asked about their town: where the matter stands, and the last one's mark.
func about_more(tl: Object, lv: Node, sid: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_matter.gd about_more:521")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_matter.gd about_more:522")
	var on := state(t, lv, sid)
	zzt = LoadTrace.zz(zzt, "town_matter.gd about_more:523")
	var key := String({"offer": "about_offer", "taken": "about_step", "stepped": "about_end"}.get(String(on["stage"]), ""))
	zzt = LoadTrace.zz(zzt, "town_matter.gd about_more:524")
	if key != "" and (key == "about_offer" or ripe(on, t.today(lv))):
		if key == "about_offer":
			_part(t, lv)["heard"][sid] = String(on["id"])
		var abroad := key == "about_step" and bool((matter(String(on["id"])).get("step", {}) as Dictionary).get("abroad", false))
		out.append(TownModel.fill(word("taken_abroad" if abroad else key), vars(t, lv, sid, on)))
	zzt = LoadTrace.zz(zzt, "town_matter.gd about_more:529")
	var said := String(mark_on(record(t, lv, sid), t.today(lv)).get("about", ""))
	zzt = LoadTrace.zz(zzt, "town_matter.gd about_more:530")
	if said != "":
		out.append(TownModel.fill(said, {"town": String(t.town_of(lv, sid).get("name", ""))}))
	zzt = LoadTrace.zz(zzt, "town_matter.gd about_more:532")
	return out


# ------------------------------------------------------------------ the player's answers

func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_matter.gd choose:539")
	var a := id.split(":")
	zzt = LoadTrace.zz(zzt, "town_matter.gd choose:540")
	var st := t.state_of(lv, biz)
	zzt = LoadTrace.zz(zzt, "town_matter.gd choose:541")
	if t.banned(st) or not t.is_open_now(lv, biz) or a.size() < 2:
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_matter.gd choose:543")
	if a[1] == "usual":
		return _take_usual(t, lv, biz, st)
	zzt = LoadTrace.zz(zzt, "town_matter.gd choose:545")
	var beat := {}
	zzt = LoadTrace.zz(zzt, "town_matter.gd choose:546")
	for b: Dictionary in beats_at(t, lv, biz):
		if a.size() >= 3 and String(b["beat"]) == a[1] and String(b["sid"]) == a[2]:
			beat = b
	zzt = LoadTrace.zz(zzt, "town_matter.gd choose:549")
	if beat.is_empty():
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_matter.gd choose:551")
	var ans := String(a[3]) if a.size() >= 4 else ""
	zzt = LoadTrace.zz(zzt, "town_matter.gd choose:552")
	match String(beat["beat"]):
		"tell":
			return _tell(t, lv, biz, beat, ans)
		"step":
			return _step(t, lv, biz, st, beat, ans)
	zzt = LoadTrace.zz(zzt, "town_matter.gd choose:557")
	return _end(t, lv, biz, st, beat)


func _page(t: TownLife, lv: Node, biz: Dictionary, name: String, body: String, rows: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var ch := rows.duplicate()
	zzt = LoadTrace.zz(zzt, "town_matter.gd _page:562")
	ch.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_matter.gd _page:563")
	ch.append({"id": "leave", "text": TownCatalog.word("leave"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_matter.gd _page:564")
	t.show_page(lv, PART, {"title": name.left(1).to_upper() + name.substr(1), "subtitle": String(biz.get("keeper", "")), "body": body, "facts": [],
		"choices": ch, "show_hints": true})


func _tell(t: TownLife, lv: Node, biz: Dictionary, beat: Dictionary, ans: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := String(beat["sid"])
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:570")
	var on: Dictionary = beat["on"]
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:571")
	var m := matter(String(on["id"]))
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:572")
	var td: Dictionary = m["tell"]
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:573")
	var v := vars(t, lv, sid, on)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:574")
	var base := "%s:tell:%s" % [PART, sid]
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:575")
	if ans == "":
		var rows: Array = []
		for s_v: Variant in (td["sides"] as Array):
			var s: Dictionary = s_v
			rows.append({"id": base + ":" + String(s["id"]), "text": TownModel.fill(String(s["label"]), v), "enabled": true, "hint": TownModel.fill(String(s.get("hint", "")), v)})
		rows.append({"id": base + ":aside", "text": word("set_aside"), "enabled": true, "hint": word("set_aside_hint")})
		var body := TownModel.fill(String(td["text"]), v)
		_page(t, lv, biz, String(m["name"]), body, rows)
		return {"ok": true, "text": body, "matter": String(on["id"]), "beat": "tell"}
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:584")
	var day := t.today(lv)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:585")
	var rec := record(t, lv, sid, true)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:586")
	_cap(_part(t, lv)["towns"] as Dictionary, setting("towns_cap", 24), "day", sid)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:587")
	if ans == "aside":
		take(rec, on, "", day)
		close(rec, {}, day)
		_page(t, lv, biz, String(m["name"]), word("set_aside_text"), [])
		return {"ok": true, "text": word("set_aside_text"), "matter": String(on["id"]), "beat": "aside"}
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:592")
	var known := false
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:593")
	for s_v2: Variant in (td["sides"] as Array):
		known = known or String((s_v2 as Dictionary)["id"]) == ans
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:595")
	if not known:
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:597")
	take(rec, on, ans, day)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:598")
	var go := TownModel.fill(word("taken_abroad" if bool((m["step"] as Dictionary).get("abroad", false)) else "taken"), v)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:599")
	_page(t, lv, biz, String(m["name"]), go, [])
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:600")
	_journal(t, lv, TownModel.fill(word("journal_taken"), v), go)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _tell:601")
	return {"ok": true, "text": go, "matter": String(on["id"]), "beat": "taken"}


func _step(t: TownLife, lv: Node, biz: Dictionary, st: Dictionary, beat: Dictionary, ans: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := String(beat["sid"])
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:606")
	var rec: Dictionary = beat["on"]
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:607")
	var m := matter(String(rec["id"]))
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:608")
	var sd: Dictionary = m["step"]
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:609")
	var v := vars(t, lv, sid, rec)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:610")
	var mw := String(TownCatalog.top().get("money_word", ""))
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:611")
	var money := t.money_of(lv.get(&"session"), t._slot(lv))
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:612")
	if over(m, t.crises_at(lv, sid)):      # the siege is lifted, the row is built again: there is nothing left to choose
		var od: Dictionary = m.get("over", {}) as Dictionary
		var gone := TownModel.fill(String(od.get("text", "")), v)
		var left := TownModel.fill(String(od.get("about", "")), v)
		close(rec, {"about": left}, t.today(lv))
		_page(t, lv, biz, String(m["name"]), gone, [])
		_journal(t, lv, TownModel.fill(word("journal_done"), v), left)
		return {"ok": true, "text": gone, "matter": String(m["id"]), "beat": "over"}
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:620")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:621")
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
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:642")
	if ans != "":
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:644")
	var body := TownModel.fill(String((sd["text"] as Dictionary).get(String(rec["side"]), "")), v)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:645")
	_page(t, lv, biz, String(m["name"]), body, rows)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _step:646")
	return {"ok": true, "text": body, "matter": String(rec["id"]), "beat": "step"}


func _carries(t: TownLife, lv: Node, c: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if not (c.get("good", null) is Array):
		return true
	zzt = LoadTrace.zz(zzt, "town_matter.gd _carries:652")
	var g: Array = c["good"]
	zzt = LoadTrace.zz(zzt, "town_matter.gd _carries:653")
	var sf: Object = (lv.get(&"session") as Object).get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "town_matter.gd _carries:654")
	return sf != null and int(sf.call(&"goods_of", t._slot(lv), StringName(String(g[0])))) >= int(g[1])


func _end(t: TownLife, lv: Node, biz: Dictionary, st: Dictionary, beat: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := String(beat["sid"])
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:659")
	var rec: Dictionary = beat["on"]
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:660")
	var id := String(rec["id"])
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:661")
	var m := matter(id)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:662")
	var v := vars(t, lv, sid, rec)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:663")
	var o := outcome(t._seed(lv.get(&"session")), t._slot(lv), sid, rec)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:664")
	if o.is_empty():
		close(rec, {}, t.today(lv))
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:667")
	var applied := t.apply_effects(lv, biz, st, o["effects"] as Array)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:668")
	TownLifeLog.of(lv.get(&"session")).set_biz(t._slot(lv), String(biz["bid"]), st)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:669")
	var mark := _filled(o["mark"] as Dictionary, v)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:670")
	_leave_mark(t, lv, sid, mark)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:671")
	close(rec, mark, t.today(lv))
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:672")
	var text := TownModel.fill(String(o["text"]), v)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:673")
	if over(m, t.crises_at(lv, sid)):
		text = word("end_over") + "\n\n" + text
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:675")
	for a: Dictionary in applied:
		if String(a["key"]) == "rumour" and String(a["value"]) != "":
			text += " " + String(a["value"])
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:678")
	_page(t, lv, biz, String(m["name"]), text, [])
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:679")
	_journal(t, lv, TownModel.fill(word("journal_done"), v), String(mark["about"]))
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:680")
	if bool(o["won"]):
		TownMemory.note(lv.get(&"session"), TownLife._slot(lv), int(t.town_of(lv, String(biz["sid"])).get("settlement_id", 0)), TownMemory.ALL, "helped")
	zzt = LoadTrace.zz(zzt, "town_matter.gd _end:682")
	return {"ok": true, "text": text, "matter": id, "beat": "end", "won": bool(o["won"]), "applied": applied}


func _take_usual(t: TownLife, lv: Node, biz: Dictionary, st: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var u := usual(t, lv, biz, st)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _take_usual:687")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_matter.gd _take_usual:688")
	if u.is_empty() or t.money_of(s, t._slot(lv)) < int(u["price"]):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_matter.gd _take_usual:690")
	var row: Dictionary = u["row"]
	zzt = LoadTrace.zz(zzt, "town_matter.gd _take_usual:691")
	t.pay(lv, -int(u["price"]))
	zzt = LoadTrace.zz(zzt, "town_matter.gd _take_usual:692")
	(st["stock"] as Dictionary)[String(row["id"])] = int(st["stock"][String(row["id"])]) - 1
	zzt = LoadTrace.zz(zzt, "town_matter.gd _take_usual:693")
	st["till"] = int(st.get("till", 0)) + int(u["price"])
	zzt = LoadTrace.zz(zzt, "town_matter.gd _take_usual:694")
	t._friend(st, int(((doc().get("settings", {}) as Dictionary).get("regular", {}) as Dictionary).get("friend", 1)))
	zzt = LoadTrace.zz(zzt, "town_matter.gd _take_usual:695")
	var applied := t.apply_effects(lv, biz, st, t._use_effects(row.get("use", {})))
	zzt = LoadTrace.zz(zzt, "town_matter.gd _take_usual:696")
	TownLifeLog.of(s).set_biz(t._slot(lv), String(biz["bid"]), st)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _take_usual:697")
	((_part(t, lv)["seen"] as Dictionary)[String(biz["bid"])] as Dictionary)["usual"] = t.today(lv)
	zzt = LoadTrace.zz(zzt, "town_matter.gd _take_usual:698")
	t.present_main(lv, word("usual_text"))
	zzt = LoadTrace.zz(zzt, "town_matter.gd _take_usual:699")
	return {"ok": true, "text": word("usual_text"), "price": int(u["price"]), "row": String(row["id"]), "applied": applied}


func _journal(t: TownLife, lv: Node, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	var sf: Object = (lv.get(&"session") as Object).get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "town_matter.gd _journal:704")
	if sf != null and title != "" and body != "":
		sf.call(&"submit", t._slot(lv), &"add_journal", {"kind": &"rumour", "title": title, "body": body})
		sf.call(&"flush")      # else the entry waits for the next command and is not in the journal when he looks
