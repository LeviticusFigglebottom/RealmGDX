class_name TownStand
extends RefCounted
## Cloud W part "stand" (the lead, 30 December; docs/cloud/w/reach/own_trade.md 7): he keeps a stall himself for a day. Whoever lets the
## frontages lets the place for the day (TownOwn's host); on it he lays out goods from his pack, names a price, and answers whoever comes by.
## The rules of the day are StallDay's, the numbers and words the theme's towns/stand.json. No goods leave the pack until they are sold, so
## a load, a fight or a fire in the middle of the day costs nothing but the day.
##
## Per player slot: TownLifeLog.part(slot, "stand"):
##   {t (StallDay's day, {} for none), sid, stage ("lay" | "day"), rent, at [x, z, yaw], said (what the card says over the next one),
##    last {town sid: day he last stood there}, asked {town sid: [goods they asked for in vain]}, weeks {town sid: {week: copper over the stalls}}}

const PART := "stand"
const SUB := "TownStandStall"
const REACH := 3.2

var look: Dictionary = {}                # what stands now, for tests and the PC's pictures: {pos, yaw}
var comers: StallComers = null
var _drawn := ""
var _away_s := 0.0


static func word(key: String) -> String:
	return StallDay.word(key)


static func _place(key: String, dflt: int) -> int:
	return int(StallDay.cfg("place").get(key, dflt))


static func _choice(id: String, text: String, hint := "", on := true) -> Dictionary:
	return {"id": PART + ":" + id if id != "leave" else id, "text": text, "enabled": on, "hint": hint}


# ------------------------------------------------------------------ the record

static func _raw(s: Object, slot: int) -> Dictionary:
	var parts: Dictionary = TownLifeLog.of(s).slot(slot)["parts"]
	return parts.get(PART, {}) as Dictionary


static func record(s: Object, slot: int) -> Dictionary:
	var r := TownLifeLog.of(s).part(slot, PART)
	if r.has("weeks") and r["rent"] is int:                  # a save read back has its numbers as fractions
		return r
	r["t"] = StallDay.normalize(r.get("t"))
	r["sid"] = String(r.get("sid", ""))
	r["stage"] = String(r.get("stage", ""))
	r["rent"] = int(r.get("rent", 0))
	r["said"] = String(r.get("said", ""))
	for k: String in ["last", "asked", "weeks"]:
		var d: Variant = StallDay._whole(r.get(k, {}))
		r[k] = d if d is Dictionary else {}
	var at: Array = []
	for x: Variant in (r.get("at", []) as Array):
		at.append(float(x))
	r["at"] = at
	return r


## Whether the slot stands behind a stall now, in the town `sid` ("" for any).
static func busy(s: Object, slot: int, sid := "") -> bool:
	var r := _raw(s, slot)
	return r.get("t") is Dictionary and not (r["t"] as Dictionary).is_empty() and (sid == "" or String(r.get("sid", "")) == sid)


## What the slot's own days behind a stall took out of the town `sid` in `week`, over what its stalls would have paid: it counts against what
## the town spends with him (TownOwn.sync).
static func week_gain(s: Object, slot: int, sid: String, week: int) -> int:
	var w: Variant = (_raw(s, slot).get("weeks", {}) as Dictionary).get(sid, {})
	return int((w as Dictionary).get(str(week), 0)) if w is Dictionary else 0


# ------------------------------------------------------------------ the town

func _own(tl: Object) -> TownOwn:
	return (tl.get(&"handlers") as Dictionary)["own"] as TownOwn


func _town(tl: Object, lv: Node, sid: String) -> Dictionary:
	return tl.call(&"town_of", lv, sid) as Dictionary


## The market whose stalls stand on the same square.
static func _market(tl: Object, lv: Node, sid: String) -> StringName:
	return tl.call(&"market_of", lv, {"sid": sid}) as StringName


static func _surfaces(lv: Node) -> ValleySurfaces:
	return (lv.get(&"session") as Object).get(&"surfaces") as ValleySurfaces


## {good: its price against the usual (bp)} of all the stalls there deal in.
static func board(sf: ValleySurfaces, market: StringName) -> Dictionary:
	var out: Dictionary = {}
	var mult: Dictionary = sf.market_of(market).get("price_mult_bp", {})
	for g: StringName in ValleySurfaces.BASE_PRICES:
		if mult.has(g):
			out[String(g)] = int(mult[g])
	return out


## The goods he could lay out, as StallDay's rows: what the stalls ask for each now, and what they would pay him for one after another.
static func wares(lv: Node, slot: int, market: StringName) -> Array:
	var sf := _surfaces(lv)
	var out: Array = []
	var b := board(sf, market)
	for g: String in b:
		var n := mini(sf.goods_of(slot, StringName(g)), _place("lay_most", 12))
		if n > 0:
			var sp: Array = []
			for k in n:
				sp.append(sf.sell_price_for(slot, StringName(g), market, k))
			out.append({"good": g, "n": n, "p": sf.buy_price(StringName(g), market), "m": b[g], "sp": sp})
	return out


## His place on the square: [x, z, yaw], the customers on the side `yaw` looks to. The place let by the week when he has it.
func place_of(tl: Object, lv: Node, sid: String, own_bid: String) -> Array:
	if own_bid != "":
		var e := TownOwn.entry(_own(tl).record(lv), own_bid)
		var st: Array = e.get("stall", []) as Array
		if sid != TownLife.VALLEY_SID and st.size() == 3:
			return st
		var ep: Array = e["pos"]
		return [float(ep[0]), float(ep[2]), _yaw_at(sid, st)]
	var at := _own(tl).pitch_place(lv, sid)
	if at.is_empty():
		return []
	var p: Vector3 = at["pos"]
	return [p.x, p.z, _yaw_at(sid, at["stall"] as Array)]


static func _yaw_at(sid: String, stall: Array) -> float:
	if sid != TownLife.VALLEY_SID and stall.size() == 3:
		return float(stall[2])
	return deg_to_rad(float((TownOwn.cfg("found").get("valley_frontage", {}) as Dictionary).get("yaw_deg", 0.0)))


static func _own_bid(tl: Object, lv: Node, sid: String) -> String:
	var o := (tl.get(&"handlers") as Dictionary)["own"] as TownOwn
	return TownOwnTrade.pitch_in(o.record(lv), sid) if o._has_rec(lv) else ""


func _market_day(tl: Object, lv: Node, sid: String) -> bool:
	return bool((tl.call(&"rhythm_at", lv, sid) as Dictionary).get("market_day", false))


func _hours_left(lv: Node) -> float:
	return maxf(0.0, float(_place("until", 18)) - maxf(TownLife.hour_of(lv), float(_place("from", 7))))


static func _ago(r: Dictionary, sid: String, day: int) -> int:
	return day - int((r["last"] as Dictionary)[sid]) if (r["last"] as Dictionary).has(sid) else 0


# ------------------------------------------------------------------ where the place is let

func extra_choices(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> Array:
	var sid := String(biz.get("sid", ""))
	if lv == null or lv.get(&"session") == null or bool(biz.get("visiting", false)):
		return []
	var mine := _own_bid(tl, lv, sid)
	if String(biz.get("bid", "")) != mine and String(biz.get("kind", "")) != _own(tl)._host_kind(tl, lv, sid):
		return []
	var slot := TownLife._slot(lv)
	var s: Object = lv.get(&"session")
	if busy(s, slot):                                        # should the key open his own stall's card meanwhile: it leads back to the day
		return [_choice("on", word("prompt"))] if String(biz.get("bid", "")) == mine and busy(s, slot, sid) else []
	var market := _market_day(tl, lv, sid)
	var rent := 0 if mine != "" else StallDay.rent(int(_town(tl, lv, sid).get("wealth", 1)), market)
	var r := record(s, slot)
	var day := TownLife.today(lv)
	var hour := TownLife.hour_of(lv)
	var mk := _market(tl, lv, sid)
	var n := StallDay.comers(_hours_left(lv), market, _ago(r, sid, day))
	var why := ""
	if _surfaces(lv).closed_reason(mk) != "":
		why = word("row_siege")
	elif int((r["last"] as Dictionary).get(sid, -1)) == day:
		why = word("row_done")
	elif hour >= float(_place("latest", 16)) or hour < float(_place("from", 7)):
		why = TownModel.fill(word("row_late"), {"from": "%02d:00" % _place("from", 7), "latest": "%02d:00" % _place("latest", 16)})
	elif wares(lv, slot, mk).is_empty():
		why = word("row_none")
	elif TownLife.money_of(s, slot) < rent:
		why = TownModel.fill(word("short"), {"rent": rent, "money": TownOwn._money_word()})
	return [_choice("take:" + sid, TownModel.fill(word("row_free" if mine != "" else "row"), {"rent": rent, "money": TownOwn._money_word()}),
		why if why != "" else TownModel.fill(word("row_hint"), {"n": n}), why == "")]


# ------------------------------------------------------------------ his answers

func choose(tl: Object, lv: Node, _biz: Dictionary, id: String) -> Dictionary:
	var bits := id.substr(PART.length() + 1).split(":")
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	if bits[0] == "take":
		return _take(tl, lv, bits[1])
	var r := record(s, slot)
	if bits[0] == "close":
		tl.call(&"choose", lv, "leave")
		return {"ok": true, "text": ""}
	if not busy(s, slot):
		return {"ok": false, "text": ""}
	var t: Dictionary = r["t"]
	match bits[0]:
		"add":
			for w: Dictionary in wares(lv, slot, _market(tl, lv, r["sid"])):
				if w["good"] == bits[1] and StallDay.row(t, bits[1]).is_empty() and (t["rows"] as Array).size() < _place("goods_max", 4):
					w["ask"] = "fair"
					w["laid"] = w["n"]
					w["firm"] = false
					(t["rows"] as Array).append(w)
			return _lay_page(tl, lv, "")
		"ask":
			var order: Array = StallDay.cfg("price").get("order", [])
			var q := StallDay.row(t, bits[1])
			if not q.is_empty():
				StallDay.set_ask(t, bits[1], String(order[(order.find(q["ask"]) + 1) % order.size()]))
			return _lay_page(tl, lv, "")
		"off":
			(t["rows"] as Array).erase(StallDay.row(t, bits[1]))
			return _lay_page(tl, lv, "")
		"begin":
			if (t["rows"] as Array).is_empty():
				return _lay_page(tl, lv, word("begin_none"))
			return _begin(tl, lv)
		"on":
			part_open(tl, lv, "")
			return {"ok": true, "text": ""}
		"pack":
			return _finish(tl, lv, "packed")
		"say":
			return _answer(tl, lv, bits[1])
	return {"ok": false, "text": ""}


func _take(tl: Object, lv: Node, sid: String) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var town := _town(tl, lv, sid)
	var mine := _own_bid(tl, lv, sid)
	var rent := 0 if mine != "" else StallDay.rent(int(town.get("wealth", 1)), _market_day(tl, lv, sid))
	var r := record(s, slot)
	if busy(s, slot) or int((r["last"] as Dictionary).get(sid, -1)) == TownLife.today(lv) or TownLife.money_of(s, slot) < rent:
		return {"ok": false, "text": ""}
	var at := place_of(tl, lv, sid, mine)
	if at.is_empty():
		tl.call(&"present_main", lv, TownModel.fill(word("no_room"), {"town": String(town.get("name", ""))}))
		return {"ok": false, "text": ""}
	tl.call(&"pay", lv, -rent)
	r["sid"] = sid
	r["rent"] = rent
	r["at"] = at
	r["stage"] = "lay"
	r["t"] = {"v": StallDay.VERSION, "rows": [], "day": TownLife.today(lv)}
	r["said"] = ""
	_step_behind(lv, r)
	var said := TownModel.fill(word("let_free" if mine != "" else "let"), {"rent": rent, "money": TownOwn._money_word()})
	return _lay_page(tl, lv, said)


## He walks round his table: from the door where the place was let to the side that is his, if the ground there bears him.
func _step_behind(lv: Node, r: Dictionary) -> void:
	var w: Object = lv.get(&"world")
	var a: Variant = lv.get(&"player_actor")
	if w == null or not (a is Node3D) or not w.has_method(&"teleport_player"):
		return
	var at := _ground(lv, r)
	var out := Vector3(sin(float(r["at"][2])), 0.0, cos(float(r["at"][2])))
	for p: Vector3 in [at - out * 1.2, at - out * 1.6, at + Vector3(out.z, 0.0, -out.x) * 1.4]:
		var q := StandIns.low_ground(w, p)
		if not w.has_method(&"is_walkable") or bool(w.call(&"is_walkable", q)):
			w.call(&"teleport_player", a, q + Vector3(0.0, 0.1, 0.0))
			(a as Node3D).rotation.y = float(r["at"][2])
			return


static func _ground(lv: Node, r: Dictionary) -> Vector3:
	return StandIns.low_ground(lv.get(&"world"), Vector3(float(r["at"][0]), 0.0, float(r["at"][1])), 0.6)


## The first comes: the day is laid from what stands on the table now.
func _begin(tl: Object, lv: Node) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var r := record(s, slot)
	var sid := String(r["sid"])
	var town := _town(tl, lv, sid)
	var laid: Array = r["t"]["rows"]
	var day := TownLife.today(lv)
	var week := TownOwn.week_of(day)
	var wealth := clampi(int(town.get("wealth", 1)), 0, 3)
	var cap := TownOwn._arr_i(TownOwn.cfg("trade").get("town_cap", []), wealth, 240) * int(StallDay.cfg("day").get("week_bp", 10000)) / 10000
	var hard: Array = tl.call(&"crises_at", lv, sid) as Array
	var wc := StallDay.cfg("warden")
	var led := TownOwnTrade.ledger_of(lv, slot)
	var stolen: Dictionary = {}
	for w: Dictionary in laid:
		var n := led.goods_count(slot, w["good"], "", 1) if led != null else 0
		if n > 0:
			stolen[w["good"]] = n
	var t := StallDay.open(TownLife._seed(s), absi(("stand:%d:%s" % [slot, sid]).hash()), day, laid, {"wealth": wealth, "hours": _hours_left(lv),
		"market_day": _market_day(tl, lv, sid), "ago": _ago(r, sid, day), "week_left": maxi(0, cap - week_gain(s, slot, sid, week)),
		"dear": wc.get("dear_goods", []) if hard.any(func(c: Variant) -> bool: return c in (wc.get("dear_in", []) as Array)) else [], "stolen": stolen})
	for w: Dictionary in laid:
		StallDay.set_ask(t, w["good"], w["ask"])
	r["t"] = t
	r["stage"] = "day"
	r["last"][sid] = day
	return _call_next(tl, lv, "")


## What is no longer in the pack is no longer on the table (he sold, ate or lost it meanwhile).
static func _trim(lv: Node, slot: int, t: Dictionary) -> void:
	for q: Dictionary in t["rows"]:
		var have := _surfaces(lv).goods_of(slot, StringName(String(q["good"])))
		if int(q["n"]) > have:
			q["n"] = have
			t["who"] = {}


func _call_next(tl: Object, lv: Node, said: String) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var r := record(s, slot)
	var t: Dictionary = r["t"]
	_trim(lv, slot, t)
	if int(t["day"]) != TownLife.today(lv) or TownLife.hour_of(lv) >= float(_place("until", 18)):
		return _finish(tl, lv, "evening", said)
	var notes := StallDay.next(t, board(_surfaces(lv), _market(tl, lv, r["sid"])), WeatherActs.rain01(lv) > 0.0)
	var lines: Array = [said] if said != "" else []
	var names := maxi(1, (TownModel._names_pool()[0] as Array).size())
	var before := posmod(int((t["who"] as Dictionary).get("name", -1)), names)
	for m: Dictionary in notes.slice(-2):
		var pool: Array = StallDay.doc()["words"]["missed"]
		var name := posmod(hash(int(m["i"]) * 7919 + int(t["day"])), names)
		name = (name + 1) % names if name == before else name          # two in a row are two people
		before = name
		lines.append(_fill(tl, lv, String(pool[int(m["i"]) % pool.size()]), {"good": m["missed"], "name": name}))
	r["said"] = "\n".join(PackedStringArray(lines))
	if bool(t["over"]):
		return _finish(tl, lv, String(t["why"]), r["said"])
	return _day_page(tl, lv)


func _answer(tl: Object, lv: Node, a: String) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var r := record(s, slot)
	var t: Dictionary = r["t"]
	if r["stage"] != "day":
		return {"ok": false, "text": ""}
	_trim(lv, slot, t)
	var w: Dictionary = (t["who"] as Dictionary).duplicate()
	if w.is_empty():                                         # what they looked at is not there any more
		return _call_next(tl, lv, "")
	if a == "pay" and TownLife.money_of(s, slot) < int(w.get("fine", 0)):
		return {"ok": false, "text": ""}
	var o := StallDay.answer(t, a)
	var sf := _surfaces(lv)
	var mk := _market(tl, lv, r["sid"])
	var sold: Dictionary = o["sold"]
	var gone: Dictionary = o["lost"]
	var led := TownOwnTrade.ledger_of(lv, slot)
	if not gone.is_empty() and String(w.get("event", "")) == "stolen" and led != null:
		TownOwnTrade._purse(lv, slot)                         # just those pieces, not whichever of the kind lie on top
		var took := led.take_goods(slot, gone["good"], int(gone["n"]), "", 1)
		TownOwnTrade._purse(lv, slot)
		gone = {} if not took.is_empty() else gone
	for x: Dictionary in [sold, gone]:
		if not x.is_empty():
			sf.credit_goods(slot, StringName(String(x["good"])), -int(x["n"]))
	if not sold.is_empty():
		tl.call(&"pay", lv, int(sold["cp"]))
		# The town has that much more of it: the next fetches less at the stalls too.
		sf.emit_signal(&"sold_aside", slot, StringName(String(sold["good"])), int(sold["n"]), mk)
	elif not gone.is_empty():
		TownOwnTrade._purse(lv, slot)
	if int(o["fine"]) > 0:
		tl.call(&"pay", lv, -int(o["fine"]))
	if int(o["fame"]) != 0:
		TownLifeLog.of(s).add_fame(slot, r["sid"], int(o["fame"]))
	if bool(o.get("deed", false)):
		_write_down(lv, slot, _ground(lv, r))
	var said := _said(tl, lv, w, o)
	if bool(o["stay"]):
		r["said"] = said
		return _day_page(tl, lv).merged({"text": said, "sold": sold}, true)
	if comers != null and is_instance_valid(comers):
		comers.serve()
	tl.call(&"_pass_time", lv, int(o["minutes"]))
	if not busy(s, slot):                                    # the hour that passed took him from his stall
		return {"ok": true, "text": said, "sold": sold}
	return _call_next(tl, lv, said).merged({"text": said, "sold": sold}, true)


## The warden has it written: whoever stands nearest the stall has seen it lifted out of his goods, and says so.
func _write_down(lv: Node, slot: int, at: Vector3) -> void:
	var pr: Variant = lv.call(&"_deeds_presenter") if lv.has_method(&"_deeds_presenter") else null
	var dl: Variant = (lv.get(&"session") as Object).get(&"deeds")
	if not (pr is ValleyDeedsPresenter) or not (dl is ValleyDeeds):
		return
	var saw: Array = (pr as ValleyDeedsPresenter).observers().filter(func(o: Dictionary) -> bool: return bool(o.get("awake", true)))
	saw.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector3).distance_squared_to(at) < (b["pos"] as Vector3).distance_squared_to(at))
	(dl as ValleyDeeds).record(slot, StringName(String(StallDay.cfg("warden").get("law", ""))), {"pos": at, "observers": saw.slice(0, 3), "mode": "omniscient",
		"magnitude": 0.6, "subkind": "stall", "place_key": "market", "flags": 0})


func _finish(tl: Object, lv: Node, why: String, said := "") -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var r := record(s, slot)
	var t: Dictionary = r["t"]
	var sid := String(r["sid"])
	var lines: Array[String] = []
	if said != "":
		lines.append(said)
	lines.append(word("count_" + why))
	var c: Dictionary = {}
	if r["stage"] == "day":
		c = StallDay.count(t, int(r["rent"]))
		var v := {"n": c["n"], "took": c["took"], "stalls": c["stalls"], "rent": r["rent"], "fines": c["fines"], "gain": absi(int(c["gain"])), "money": TownOwn._money_word()}
		lines.append(TownModel.fill(word("count_took" if int(c["n"]) > 0 else "count_nothing"), v))
		if int(c["fines"]) > 0 or int(r["rent"]) > 0:
			lines.append(TownModel.fill(word("count_costs"), v))
		lines.append(TownModel.fill(word("count_gain" if int(c["gain"]) >= 0 else "count_loss"), v))
		if not (c["lost"] as Dictionary).is_empty():
			lines.append(TownModel.fill(word("count_lost"), {"lost": _list((c["lost"] as Dictionary).keys().map(func(g: String) -> String:
				return "%d %s" % [int(c["lost"][g]), _good(tl, lv, g)]))}))
		var missed: Array = (c["missed"] as Array).slice(0, 3)
		if not missed.is_empty():
			lines.append(TownModel.fill(word("count_missed"), {"missed": _list(missed.map(func(g: String) -> String: return _good(tl, lv, g)))}))
		r["asked"][sid] = missed
		var week := str(TownOwn.week_of(int(t["day"])))
		var weeks: Dictionary = r["weeks"].get(sid, {})
		weeks[week] = int(weeks.get(week, 0)) + maxi(0, int(t["gain"]))
		while weeks.size() > 3:
			var ks: Array = weeks.keys()
			ks.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
			weeks.erase(ks[0])
		r["weeks"][sid] = weeks
	var name := String(_town(tl, lv, sid).get("name", ""))
	r["t"] = {}
	r["stage"] = ""
	r["said"] = ""
	if comers != null and is_instance_valid(comers):
		comers.home()
	if why == "gone":
		tl.call(&"_toast", lv, " ".join(PackedStringArray(lines.slice(0, 2))))
		return {"ok": true, "text": "", "count": c}
	_page(tl, lv, sid, {"title": word("count_title"), "subtitle": TownModel.fill(word("title"), {"town": name}), "body": "\n".join(PackedStringArray(lines)), "facts": [],
		"choices": [_choice("close", word("close"))], "show_hints": false})
	return {"ok": true, "text": "\n".join(PackedStringArray(lines)), "count": c}


# ------------------------------------------------------------------ the cards

func _page(tl: Object, lv: Node, sid: String, spec: Dictionary) -> void:
	tl.call(&"open_part_page", lv, {"bid": PART + ":" + sid, "sid": sid, "kind": "", "name": "", "keeper": ""}, PART, spec)


## A good as one says it in the middle of a sentence.
static func _good(tl: Object, lv: Node, g: String) -> String:
	var own := String((StallDay.doc()["words"].get("goods", {}) as Dictionary).get(g, ""))
	return own if own != "" else String(tl.call(&"_good_words", lv, g)).to_lower()


static func _list(a: Array) -> String:
	if a.is_empty():
		return ""
	var last := String(a.back())
	return last if a.size() == 1 else word("and") % [", ".join(PackedStringArray(a.slice(0, -1))), last]


## A line with {who} (a name of the land, by `name`), {good} and {Good} in words.
func _fill(tl: Object, lv: Node, line: String, v: Dictionary) -> String:
	var pool := TownModel._names_pool()
	var k := absi(int(v.get("name", 0)))
	var g := _good(tl, lv, String(v.get("good", ""))) if String(v.get("good", "")) != "" else ""
	return TownModel.fill(line, v.merged({"good": g, "Good": g.left(1).to_upper() + g.substr(1), "who": String((pool[0] as Array)[k % (pool[0] as Array).size()])}, true))


func _said(tl: Object, lv: Node, w: Dictionary, o: Dictionary) -> String:
	var words: Dictionary = StallDay.doc()["words"]
	var key := String(o["say"])
	if w.has("event"):
		var v := {"good": String((o["lost"] as Dictionary).get("good", w.get("good", ""))), "fine": int(w.get("fine", 0)), "name": int(w.get("line", 0))}
		return _fill(tl, lv, String((words["done"] as Dictionary).get(key, "")), v)
	var pool: Array = words[key]
	var offer := int((record(lv.get(&"session"), TownLife._slot(lv))["t"]["who"] as Dictionary).get("offer", 0)) if bool(o["stay"]) else 0
	return _fill(tl, lv, String(pool[int(w["line"]) % pool.size()]), {"good": w["good"], "offer": offer, "name": w["name"]})


func _lay_page(tl: Object, lv: Node, said: String) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var r := record(s, slot)
	var sid := String(r["sid"])
	var rows: Array = r["t"]["rows"]
	var most := _place("goods_max", 4)
	var choices: Array = []
	var levels: Dictionary = StallDay.doc()["words"]["levels"]
	if not rows.is_empty():
		choices.append(_choice("begin", word("begin"), word("begin_hint")))
	for q: Dictionary in rows:
		choices.append(_choice("ask:" + String(q["good"]), TownModel.fill(word("lay_row"), {"good": _cap(_good(tl, lv, q["good"])), "n": q["n"], "price": StallDay.ask_cp(q), "level": levels[q["ask"]]}),
			TownModel.fill(word("lay_row_hint"), {"p": q["p"], "s": q["sp"][0]})))
	for w: Dictionary in wares(lv, slot, _market(tl, lv, sid)):
		if StallDay.row(r["t"], w["good"]).is_empty() and rows.size() < most:
			choices.append(_choice("add:" + String(w["good"]), TownModel.fill(word("lay_add"), {"good": _good(tl, lv, w["good"]), "n": w["n"]}),
				TownModel.fill(word("lay_add_hint"), {"p": w["p"], "s": w["sp"][0]})))
	for q: Dictionary in rows:
		choices.append(_choice("off:" + String(q["good"]), TownModel.fill(word("lay_off"), {"good": _good(tl, lv, q["good"])})))
	choices.append(_choice("pack", word("pack"), word("pack_hint")))
	var body: Array = [said] if said != "" else []
	body.append(TownModel.fill(word("lay_body"), {"max": most}))
	var asked: Array = (r["asked"] as Dictionary).get(sid, [])
	if not asked.is_empty():
		body.append(TownModel.fill(word("last"), {"missed": _list(asked.map(func(g: String) -> String: return _good(tl, lv, g)))}))
	_page(tl, lv, sid, {"title": TownModel.fill(word("title"), {"town": String(_town(tl, lv, sid).get("name", ""))}), "subtitle": word("sub_lay"),
		"body": "\n".join(PackedStringArray(body)), "facts": _facts(lv, r), "choices": choices, "show_hints": true})
	return {"ok": true, "text": said}


static func _cap(x: String) -> String:
	return x.left(1).to_upper() + x.substr(1)


func _facts(lv: Node, r: Dictionary) -> Array:
	var took := 0
	for x: Dictionary in (r["t"] as Dictionary).get("sold", []):
		took += int(x["cp"])
	var mw := TownOwn._money_word()
	var out: Array = [{"k": word("fact_hold"), "v": "%d %s" % [TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)), mw]}]
	if r["stage"] == "day":
		out.push_front({"k": word("fact_left"), "v": str(StallDay.left(r["t"]))})
		out.push_front({"k": word("fact_took"), "v": "%d %s" % [took, mw]})
	return out


func _day_page(tl: Object, lv: Node) -> Dictionary:
	var s: Object = lv.get(&"session")
	var r := record(s, TownLife._slot(lv))
	var t: Dictionary = r["t"]
	var w: Dictionary = t["who"]
	var words: Dictionary = StallDay.doc()["words"]
	var sid := String(r["sid"])
	var line := ""
	var choices: Array = []
	var mw := TownOwn._money_word()
	if w.has("event"):
		var ev := String(w["event"])
		var key := ev
		var v := {"good": String(w.get("good", "")), "fine": int(w.get("fine", 0)), "name": int(w.get("line", 0))}
		if ev == "thief" and bool(w["child"]):                # theme-lint: ok (an event's id)
			key = "thief_child"                                # theme-lint: ok (an event's id)
		elif ev == "mind":
			var want := _wanted(tl, lv, r)
			key = "mind" if want != "" else "mind_none"
			v["want"] = _good(tl, lv, want) if want != "" else ""
		line = _fill(tl, lv, String((words["ev"] as Dictionary)[key]), v)
		for a: Dictionary in StallDay.answers(t):
			var ak := "%s_%s" % [ev, a["id"]]
			choices.append(_choice("say:" + String(a["id"]), TownModel.fill(String((words["ans"] as Dictionary)[ak]), {"cp": a["cp"], "money": mw}),
				String((words["hint"] as Dictionary).get(ak, "")), int(a["cp"]) <= TownLife.money_of(s, TownLife._slot(lv))))
	else:
		var v := {"good": w["good"], "n": w["n"], "offer": w["offer"], "ask": w["ask"], "name": w["name"]}
		if int(w["said"]) == 0:
			var pool: Array = words["lines"][w["kind"]][w["tell"]]
			line = _fill(tl, lv, String(pool[int(w["line"]) % pool.size()]), v)
		line = (line + "\n" + _fill(tl, lv, word("wants"), {"n": w["n"], "good": w["good"]})).strip_edges()      # no square brackets: the card reads them as marks and shows nothing
		for a: Dictionary in StallDay.answers(t):
			choices.append(_choice("say:" + String(a["id"]), TownModel.fill(word(a["id"]), {"cp": a["cp"], "money": mw}), TownModel.fill(word(String(a["id"]) + "_hint"), v)))
	choices.append(_choice("pack", word("pack"), word("pack_hint")))
	var m := TownLife._minute(lv)
	_page(tl, lv, sid, {"title": TownModel.fill(word("title"), {"town": String(_town(tl, lv, sid).get("name", ""))}),
		"subtitle": TownModel.fill(word("sub_day"), {"hour": "%02d:%02d" % [m / 60, m % 60], "left": StallDay.left(t)}),
		"body": (String(r["said"]) + "\n\n" if String(r["said"]) != "" else "") + line, "facts": _facts(lv, r), "choices": choices, "show_hints": true})
	return {"ok": true, "text": ""}


## What the town asks for most and he has not on his table: the neighbour knows it. "" when nothing is dear.
func _wanted(tl: Object, lv: Node, r: Dictionary) -> String:
	var b := board(_surfaces(lv), _market(tl, lv, r["sid"]))
	var best := ""
	for g: String in b:
		if StallDay.row(r["t"], g).is_empty() and int(b[g]) >= int(StallDay.cfg("worth").get("lack_from_bp", 12000)) and (best == "" or int(b[g]) > int(b[best])):
			best = g
	return best


# ------------------------------------------------------------------ in the world

func part_candidates(_tl: Object, lv: Node, pos: Vector3) -> Array:
	var s: Object = lv.get(&"session")
	if s == null or not busy(s, TownLife._slot(lv)):
		return []
	var at := _ground(lv, record(s, TownLife._slot(lv)))
	return [{"id": "table", "pos": at, "reach": REACH, "bias_deg": 40.0}] if Vector2(at.x - pos.x, at.z - pos.z).length() <= REACH else []


func part_prompt(_tl: Object, _lv: Node, _id: String) -> String:
	return word("prompt")


func part_open(tl: Object, lv: Node, _id: String) -> void:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	if not busy(s, slot):
		return
	var r := record(s, slot)
	if r["stage"] == "lay" and int(r["t"]["day"]) == TownLife.today(lv):
		_lay_page(tl, lv, "")
		return
	if r["stage"] == "lay":
		_finish(tl, lv, "packed")
		return
	_trim(lv, slot, r["t"])
	if (r["t"]["who"] as Dictionary).is_empty() or int(r["t"]["day"]) != TownLife.today(lv) or TownLife.hour_of(lv) >= float(_place("until", 18)):
		_call_next(tl, lv, "")
	else:
		_day_page(tl, lv)


func tick(tl: Object, lv: Node, dt: float) -> void:
	var s: Object = lv.get(&"session") if lv != null else null
	if s == null:
		return
	var slot := TownLife._slot(lv)
	if not busy(s, slot):
		if _drawn != "":
			_draw(lv, {})
		_away_s = 0.0
		return
	var r := record(s, slot)
	var a: Variant = lv.get(&"player_actor")
	if a is Node3D and is_instance_valid(a):
		var at: Array = r["at"]
		var far := Vector2((a as Node3D).global_position.x - float(at[0]), (a as Node3D).global_position.z - float(at[1])).length() > float(StallDay.cfg("place").get("away_m", 12.0))
		_away_s = _away_s + dt if far else 0.0
		if _away_s > 1.5:                       # he has walked off: a load sets him down where he stood, so this is not one
			_away_s = 0.0
			_finish(tl, lv, "gone")
			return
	_draw(lv, r)


## The goods that lie under a cloth now: he has covered them, it still rains, and it would spoil them.
static func covered_now(t: Dictionary, raining: bool) -> Array:
	if not raining or not bool(t.get("covered", false)):
		return []
	return (t["rows"] as Array).filter(func(q: Dictionary) -> bool: return int(q["n"]) > 0 and q["good"] in (StallDay.cfg("rain").get("spoils", []) as Array)).map(func(q: Dictionary) -> String: return q["good"])


## The table with what lies on it, and the people on their way to it.
func _draw(lv: Node, r: Dictionary) -> void:
	var laid: Array = [] if r.is_empty() else (r["t"]["rows"] as Array).filter(func(q: Dictionary) -> bool: return int(q["n"]) > 0).map(func(q: Dictionary) -> String: return q["good"])
	var under: Array = [] if r.is_empty() else covered_now(r["t"], WeatherActs.rain01(lv) > 0.0)
	var key := "" if r.is_empty() else "%d:%s:%s:%s" % [lv.get_instance_id(), str(r["at"]), ",".join(PackedStringArray(laid)), ",".join(PackedStringArray(under))]
	if key != _drawn:
		_drawn = key
		look = {}
		var old := lv.get_node_or_null(SUB)
		if old != null:
			old.name = SUB + "Gone"
			old.queue_free()
		if key != "":
			var at := _ground(lv, r)
			var yaw := float(r["at"][2])
			var out := Vector3(sin(yaw), 0.0, cos(yaw))
			var side := Vector3(out.z, 0.0, -out.x)
			look = {"pos": at, "yaw": yaw}
			if _own_table(lv, r) == "":          # his place by the week has its table already (TownOwn)
				var si := StandIns.make(lv, SUB)
				var sc := StallDay.cfg("stand")
				si.prop(String(sc.get("table", "")), at, yaw, true)
				var where := [side * 1.5, -side * 1.5, side * 2.3 - out * 0.7, -side * 2.3 - out * 0.7]
				for i in mini(laid.size(), where.size()):
					look[laid[i]] = StandIns.low_ground(lv.get(&"world"), at + (where[i] as Vector3))
					si.prop(String((sc.get("goods", {}) as Dictionary).get(laid[i], sc.get("other", ""))), look[laid[i]], yaw)
					if laid[i] in under:
						si.prop(String(sc.get("cover", "")), look[laid[i]], yaw)
			if StandIns.shown():
				comers = StallComers.of(lv)
				comers.begin(at, out)
	if comers != null and is_instance_valid(comers) and key != "":
		comers.wanted = r["stage"] == "day" or (r["t"]["rows"] as Array).size() > 0


static func _own_table(lv: Node, r: Dictionary) -> String:
	var parts: Dictionary = TownLifeLog.of(lv.get(&"session")).slot(TownLife._slot(lv))["parts"]
	return TownOwnTrade.pitch_in(parts["own"] as Dictionary, String(r["sid"])) if parts.has("own") else ""
