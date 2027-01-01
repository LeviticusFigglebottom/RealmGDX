class_name TownBoard
extends RefCounted
## Cloud CT part "board" (docs/cloud/ct/NEAR_PLACES.md): the notice board on a country town's square answers the key (it was a
## front with nothing behind it), and any keeper there can be asked the same two things: where a house is, and what sells where.
##   the board    the next market, today's feast, the curfew, who sits for the law, the town's trouble, what goes on there (the
##                other parts' `about_more`)
##   find         eight things a traveller looks for, each with the house that has it, its keeper and hours; one pressed is marked
##                on the map and the compass (the player's own pin); one the town lacks names the nearest town that has it
##   trade        what is cheap and dear here (LandWorth through the stalls' own boards), the load worth carrying off and the one
##                worth bringing, at the very prices the stalls ask and give him now. Belorgard's shop says it too.
##   work         paid work (cloud MQ, Z's REACH.md): what the town itself asks for and pays (ValleyErrands' town rows, drawn for the town he stands
##                in), taken and handed in here; its want of grain from the Chronicle; and the houses where somebody has work or a word for him
## Nothing is saved, nothing drawn by lot. Words and rules: the theme's towns/board.json.

const _ThemeData = preload("res://themes/theme_data.gd")
const ChartSource := preload("res://ui/map/chart_source.gd")
const DATA_SUB := "towns/board.json"
const PART := "board"
const PIECE := "notice_board"

var _boards: Array = []
var _boards_of := 0



static func doc() -> Dictionary:
	return _ThemeData.int_table(DATA_SUB)


static func word(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), args)


# ------------------------------------------------------------------ the interact key

## The boards of the country's squares: [{sid, pos (Vector2)}].
static func boards(design: RegionDesign) -> Array:
	var out: Array = []
	if design != null:
		for r: Dictionary in design.settlement_recs:
			for p: Dictionary in (r.get("centre_pieces", []) as Array):
				if String(p.get("type", "")) == PIECE:
					out.append({"sid": "s%d" % int(r.get("settlement_id", 0)), "pos": p["pos"]})
	return out


func part_candidates(_tl: Object, lv: Node, pos: Vector3) -> Array:
	var d := SettlementServices.design_of(lv)
	if d == null:
		return []
	if _boards_of != d.get_instance_id():
		_boards_of = d.get_instance_id()
		_boards = boards(d)
	var reach := float(doc().get("reach_m", 2.6))
	var r2 := reach * reach
	var px := pos.x
	var py := pos.y
	var pz := pos.z
	var out: Array = []
	for b: Dictionary in _boards:
		var bp: Vector2 = b["pos"]
		var dx := bp.x - px
		var dz := bp.y - pz
		if dx * dx + dz * dz <= r2:
			out.append({"id": b["sid"], "pos": Vector3(bp.x, py, bp.y), "reach": reach, "bias_deg": 0.0})
	return out


func part_prompt(_tl: Object, _lv: Node, _id: String) -> String:
	return word("prompt")


func part_open(tl: Object, lv: Node, id: String) -> void:
	_read(tl as TownLife, lv, {"bid": PART + ":" + id, "sid": id, "kind": "", "name": "", "keeper": ""})


# ------------------------------------------------------------------ what it says

static func _choice(id: String, text: String, hint := "", on := true) -> Dictionary:
	return {"id": id, "text": text, "enabled": on, "hint": hint}


static func hours_words(h: Dictionary) -> String:
	if bool(h.get("shut", false)):                 # the day of rest: its hours are another day's
		return word("rest_day")
	var o := float(h.get("open", 0))
	var c := float(h.get("close", 24))
	if fposmod(o, 24.0) == fposmod(c, 24.0):
		return word("always")
	return word("hours", {"open": "%02d:00" % (int(o) % 24), "close": "%02d:00" % (int(c) % 24)})


## Days until the town's next market, 0 today; -1 where none is held.
static func market_in(seed: int, town: Dictionary, day: int) -> int:
	var mk: Dictionary = TownRhythm.doc().get("market", {})
	if TownCatalog.tier_index(String(town.get("tier", "village"))) < TownCatalog.tier_index(String(mk.get("tier_min", "village"))):
		return -1
	return posmod(TownRhythm.market_offset(seed, town) - day, maxi(1, int(mk.get("every_days", 7))))


static func _houses(tl: TownLife, lv: Node, sid: String) -> Array:
	for e: Dictionary in tl.towns(lv):
		if String((e["town"] as Dictionary)["sid"]) == sid:
			return e["businesses"]
	return []


static func _row(id: String) -> Dictionary:
	for r: Dictionary in (doc().get("find", []) as Array):
		if String(r["id"]) == id:
			return r
	return {}


## The house of `houses` that has what the row `r` looks for: by TownDuties' own order, or the first kind of the row's; {} for none.
static func house_for(houses: Array, r: Dictionary) -> Dictionary:
	if r.has("duty"):
		return TownDuties.house_in(houses, String(r["duty"]))
	for k: Variant in (r.get("kinds", []) as Array):
		for b: Dictionary in houses:
			if String(b.get("kind", "")) == String(k):
				return b
	return {}


## The nearest other town that has it, "" for none.
static func nearest_with(all: Array, town: Dictionary, r: Dictionary) -> String:
	for nb: Dictionary in TownIdentity.neighbours(town, all, 8):
		for e: Dictionary in all:
			if String((e["town"] as Dictionary)["sid"]) == String(nb["sid"]) and not house_for(e["businesses"] as Array, r).is_empty():
				return String(nb.get("name", ""))
	return ""


func _read(tl: TownLife, lv: Node, who: Dictionary) -> void:
	var sid := String(who["sid"])
	var town := tl.town_of(lv, sid)
	if town.is_empty():
		tl.put_down()
		return
	var rh := tl.rhythm_at(lv, sid)
	var facts: Array = []
	var left := market_in(TownLife._seed(lv.get(&"session")), town, TownLife.today(lv))
	facts.append({"k": word("fact_market"), "v": word("market_none") if left < 0 else (word("market_today") if left == 0 else (word("market_tomorrow") if left == 1 else word("market_in", {"days": left})))})
	if String(rh.get("feast_name", "")) != "":
		facts.append({"k": word("fact_feast"), "v": String(rh["feast_name"])})
	if bool(rh.get("curfew", false)):
		facts.append({"k": word("fact_curfew"), "v": word("curfew", {"from": "%02d:00" % int(rh.get("curfew_from", 21))})})
	var law := house_for(_houses(tl, lv, sid), _row("law"))
	var other := nearest_with(tl.towns(lv), town, _row("law")) if law.is_empty() else ""
	facts.append({"k": word("fact_law"), "v": word("law", {"house": law["name"], "hours": hours_words(_hours(tl, lv, law))}) if not law.is_empty() else word("law_none" if other != "" else "law_nowhere", {"other": other})})
	facts.append_array(SeatWays.board_facts(lv, sid))
	var said := PackedStringArray([word("body")])
	for c: Variant in tl.crises_at(lv, sid):
		var cw := String((doc().get("crises", {}) as Dictionary).get(String(c), ""))
		if cw != "":
			said.append(cw)
	for hn: String in tl.handlers.keys():
		if hn != PART and (tl.handlers[hn] as Object).has_method(&"about_more"):
			for l: Variant in (tl.handlers[hn] as Object).call(&"about_more", tl, lv, sid) as Array:
				said.append(String(l))
	tl.open_part_page(lv, who, PART, {"title": word("title", {"town": town["name"]}), "subtitle": word("sub", {"town": town["name"]}), "body": "\n\n".join(said), "facts": facts,
		"choices": _work_row(tl, lv, sid) + [_choice(PART + ":find", word("find"), word("find_hint", {"town": town["name"]})), _choice(PART + ":trade", word("trade"), word("trade_hint")),
			_choice("leave", word("leave"))], "show_hints": true})


static var planted_no_work := false      # tests: as it was, a board without work


## The paid work on the board of `sid`: [{id (quest id), title, offer, state: "" | "held" | "ready", days}]. Empty where he does not stand in the town.
static func jobs(lv: Node, sid: String) -> Array:
	var s := lv.get(&"session") as ValleySession
	var town := int(sid.trim_prefix("s"))
	if planted_no_work or s == null or s.quest_board == null or sid == TownLife.VALLEY_SID or int(s.active_settlement_id) != town:
		return []
	var slot := TownLife._slot(lv)
	var out: Array = []
	for q: Dictionary in s.quest_director.get_quests_by_state("active"):      # the Chronicle's own want of grain here
		if int(q.get("settlement_id", 0)) != town or not ValleyQuestBoard.wants_grain(q) or not bool(ValleyDeedConsequences.shortage(s, town).get("open", false)):
			continue
		var e := s.quest_log.get_entry(slot, String(q["quest_id"]))
		if e.is_empty() or String(e.get("status", "")) == "active":
			out.append({"id": String(q["quest_id"]), "title": String((q["surfaces"] as Dictionary).get("title", "")), "offer": word("grain_wanted", {"town": s.settlement_name(town)}),
				"state": "" if e.is_empty() else "held", "days": int((q.get("clock", {}) as Dictionary).get("days_remaining", 0))})
	for q2: Dictionary in s.quest_board.errand_book().open_for(slot, out.size()):
		if String(q2["quest_id"]).begins_with(ValleyErrands.ERRAND_PREFIX + ValleyErrands.TOWN_PREFIX):
			out.append({"id": String(q2["quest_id"]), "title": String(q2["surfaces"]["title"]), "offer": String(q2["surfaces"]["notice"]),
				"state": "ready" if bool(q2["ready"]) else ("held" if bool(q2["accepted"]) else ""), "days": int(q2["clock"]["days_remaining"])})
	return out


## The houses that have something for a stranger's hands: the neighbours' orders, and the keeper who has a matter to tell. [{bid, text, hint}]
static func _asking(tl: TownLife, lv: Node, sid: String) -> Array:
	var out: Array = []
	var orders := house_for(_houses(tl, lv, sid), {"duty": "buyer"})
	if not orders.is_empty():
		out.append({"bid": orders["bid"], "text": word("orders", {"house": orders["name"]}), "hint": word("find_open" if tl.is_open_now(lv, orders) else "find_shut", {"keeper": orders["keeper"], "hours": hours_words(_hours(tl, lv, orders))})})
	var tm: Object = tl.handlers.get(TownMatter.PART)
	var on: Dictionary = (tm as TownMatter).state(tl, lv, sid) if tm is TownMatter else {}
	var b := tl.business(lv, String(on.get("teller", ""))) if String(on.get("stage", "")) == "offer" else {}
	if not b.is_empty():
		out.append({"bid": b["bid"], "text": word("matter", {"who": b["keeper"]}), "hint": word("matter_hint", {"house": b["name"], "hours": hours_words(_hours(tl, lv, b))})})
	return out


static func _work_row(tl: TownLife, lv: Node, sid: String) -> Array:
	var j := jobs(lv, sid)
	if j.is_empty() and (planted_no_work or _asking(tl, lv, sid).is_empty()):
		return []
	return [_choice(PART + ":work", word("work"), String((j[0] as Dictionary)["title"]) + "." if j.size() == 1 else (word("work_many", {"n": j.size()}) if not j.is_empty() else word("work_ask")))]


func _work(tl: TownLife, lv: Node, who: Dictionary, said: String) -> void:
	var sid := String(who["sid"])
	var choices: Array = []
	for j: Dictionary in jobs(lv, sid):
		var due := word("due", {"days": j["days"]})
		match String(j["state"]):
			"ready":
				choices.append(_choice(PART + ":hand:" + String(j["id"]), word("hand", {"title": j["title"]}), word("hand_hint")))
			"held":
				choices.append(_choice(PART + ":take:" + String(j["id"]), word("held", {"title": j["title"]}), due + " " + String(j["offer"]), false))
			_:
				choices.append(_choice(PART + ":take:" + String(j["id"]), word("take", {"title": j["title"]}), due + " " + String(j["offer"])))
	for a: Dictionary in _asking(tl, lv, sid):
		choices.append(_choice(PART + ":at:" + String(a["bid"]), String(a["text"]), String(a["hint"])))
	choices.append(_back(who))
	tl.show_page(lv, PART, {"title": word("work_title", {"town": tl.town_of(lv, sid).get("name", "")}), "subtitle": "", "body": said if said != "" else word("work_body"), "facts": [],
		"choices": choices, "show_hints": true})


## A keeper asked about the town knows where the realm sits and where the nearest city is (TownAbout); the board has it among its facts.
func about_more(_tl: Object, lv: Node, sid: String) -> Array:
	return SeatWays.keeper_lines(lv, sid)


static func _hours(tl: TownLife, lv: Node, b: Dictionary) -> Dictionary:
	return TownModel.hours_of(b, tl.crises_at(lv, String(b["sid"])), tl.rhythm_at(lv, String(b["sid"])))


## The way back from a page: to the board itself, or to the keeper who was asked.
static func _back(who: Dictionary) -> Dictionary:
	return _choice(PART + ":read", word("back")) if String(who.get("bid", "")).begins_with(PART + ":") else _choice("back", TownCatalog.word("back"))


func _find(tl: TownLife, lv: Node, who: Dictionary, said: String) -> void:
	var sid := String(who["sid"])
	var town := tl.town_of(lv, sid)
	var houses := _houses(tl, lv, sid)
	var choices: Array = []
	for r: Dictionary in (doc().get("find", []) as Array):
		var b := house_for(houses, r)
		if b.is_empty():
			var other := nearest_with(tl.towns(lv), town, r)
			choices.append(_choice(PART + ":go:" + String(r["id"]), word("find_none", {"label": r["label"]}), word("find_other" if other != "" else "find_nowhere", {"other": other}), false))
		else:
			choices.append(_choice(PART + ":go:" + String(r["id"]), word("find_row", {"label": r["label"], "house": b["name"]}),
				word("find_open" if tl.is_open_now(lv, b) else "find_shut", {"keeper": b["keeper"], "hours": hours_words(_hours(tl, lv, b))})))
	choices.append(_back(who))
	tl.show_page(lv, PART, {"title": word("find_title", {"town": town.get("name", "")}), "subtitle": String(who.get("keeper", "")), "body": said if said != "" else word("find_body"),
		"facts": [], "choices": choices, "show_hints": true})


# ------------------------------------------------------------------ trade

## [what `slot` pays for the first of `good` in the town `sid`, what he gets for it, how many lie there], at its stalls now. The home town's own board is
## read where he stands in it; from elsewhere it is told as the waystone tells it (ValleyRoadTravel.price_word): its Chronicle's
## prices, the season, and the glut he left there himself.
static func prices(tl: TownLife, lv: Node, sid: String, good: StringName) -> Array:
	var s := lv.get(&"session") as ValleySession
	var sf := s.surfaces
	var slot := TownLife._slot(lv)
	var home := AwayTown.home_of(lv)
	if sid != TownLife.VALLEY_SID or s.active_settlement_id == home:
		var m := tl.market_of(lv, {"sid": sid})
		return [sf.buy_price_for(slot, good, m), sf.sell_price_for(slot, good, m), int((sf.market_of(m).get("stock", {}) as Dictionary).get(good, 0))]
	var land := ValleyLand.of(lv)
	for r: Dictionary in (s.price_board(home).get("goods", []) as Array):
		if String(r["theme_id"]) == String(good):
			var bp := clampi(roundi(float(r["index_ratio"]) * float(ValleySurfaces.BP)), ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
			if land != null:
				bp = land.town_mult_bp(home, good, bp)
			return [sf.buy_price_at(slot, good, bp), sf.sell_price_at(slot, good, bp), int(sf.market.stock.get(good, 0))]
	return [sf.buy_price_for(slot, good), sf.sell_price_for(slot, good), int(sf.market.stock.get(good, 0))]


## {cheap [labels], dear [labels], wants [labels] (LandWorth.wants), carry {}, bring {}}: `carry` and `bring` are {good, other, cost, fetch}, the load on which a small
## purse earns most, at the prices the stalls ask and give the slot now; {} when none pays.
static func trade_of(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var s := lv.get(&"session") as ValleySession
	if s == null or s.surfaces == null:
		return {}
	var c: Dictionary = doc().get("trade", {})
	var here := {}
	var cheap: Array = []
	var dear: Array = []
	for g: StringName in ValleySurfaces.BASE_PRICES:
		here[g] = prices(tl, lv, sid, g)
		var r := float(here[g][0]) / float(ValleySurfaces.BASE_PRICES[g])
		if LandWorth.band(r) in ["glut", "cheap"]:
			cheap.append([r, g])
		elif LandWorth.band(r) in ["dear", "scarce"]:
			dear.append([-r, g])
	cheap.sort()
	dear.sort()
	var out := {"cheap": cheap.slice(0, 3).map(_label), "dear": dear.slice(0, 3).map(_label), "wants": [], "carry": {}, "bring": {}}
	if sid != TownLife.VALLEY_SID:
		out["wants"] = LandWorth.wants(int(sid.trim_prefix("s"))).map(func(g3: String) -> String: return ValleySurfaces.display_name(StringName(g3)).to_lower())
	var most := {"carry": int(c.get("least", 12)) - 1, "bring": int(c.get("least", 12)) - 1}
	for e: Dictionary in tl.towns(lv):
		var t: Dictionary = e["town"]
		if String(t["sid"]) == sid or s.besieged(int(String(t["sid"]).trim_prefix("s"))):      # nor to a town under siege, whose market may be shut
			continue
		for g2: StringName in ValleySurfaces.BASE_PRICES:
			var there := prices(tl, lv, String(t["sid"]), g2)
			for way: String in ["carry", "bring"]:
				var cost: int = here[g2][0] if way == "carry" else there[0]
				var fetch: int = there[1] if way == "carry" else here[g2][1]
				var lie: int = here[g2][2] if way == "carry" else there[2]
				var gain := (fetch - cost) * mini(mini(int(c.get("units", 12)), lie), int(c.get("outlay", 120)) / maxi(1, cost))
				if gain > int(most[way]):
					most[way] = gain
					out[way] = {"good": ValleySurfaces.display_name(g2).to_lower(), "id": String(g2), "other": String(t["name"]), "sid": String(t["sid"]), "cost": cost, "fetch": fetch}
	return out


static func _label(row: Array) -> String:
	return ValleySurfaces.display_name(row[1]).to_lower()


static func trade_lines(t: Dictionary) -> Array:
	var out: Array = []
	for k: String in ["cheap", "dear", "wants"]:
		if not (t.get(k, []) as Array).is_empty():
			out.append(word(k, {"goods": ", ".join(PackedStringArray(t[k] as Array))}))
	if out.is_empty():
		out.append(word("plain"))
	if (t.get("carry", {}) as Dictionary).is_empty():
		out.append(word("carry_none"))
	for w: String in ["carry", "bring"]:
		if not (t.get(w, {}) as Dictionary).is_empty():
			out.append(word(w, t[w]))
	return out


func _trade(tl: TownLife, lv: Node, who: Dictionary) -> Array:
	var lines := trade_lines(trade_of(tl, lv, String(who["sid"])))
	var carts := TownRoad.word_of(lv, String(who["sid"]))      # cloud W: where the long carts stand next
	if carts != "":
		lines.append(carts)
	tl.show_page(lv, PART, {"title": word("trade_title"), "subtitle": String(who.get("keeper", "")), "body": "\n\n".join(PackedStringArray(lines)), "facts": [],
		"choices": [_back(who)], "show_hints": false})
	return lines


# ------------------------------------------------------------------ the answers

## Belorgard's shopkeeper is asked about trade too (the country's keepers by "Ask about", TownAbout).
func extra_choices(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> Array:
	if String(biz.get("sid", "")) != TownLife.VALLEY_SID or String(biz.get("kind", "")) != "general_shop" or (tl as TownLife).towns(lv).size() < 2:
		return []
	return [_choice(PART + ":trade", word("trade"), word("trade_hint"))]


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var t := tl as TownLife
	var a := id.split(":")
	match a[1]:
		"read":
			_read(t, lv, biz)
		"find":
			_find(t, lv, biz, "")
		"work":
			_work(t, lv, biz, "")
		"take", "hand":
			var s := lv.get(&"session") as ValleySession
			var qid := id.get_slice(":", 2)
			var slot := TownLife._slot(lv)
			var r: Dictionary = s.quest_board.accept(slot, qid) if a[1] == "take" else s.quest_board.turn_in(slot, qid)
			var line := word("taken") if a[1] == "take" else String(r.get("line", ""))
			if a[1] == "hand" and int(r.get("pay", 0)) > 0:
				line += " " + word("paid", {"pay": int(r["pay"])})
			if not bool(r.get("ok", false)):
				line = word("gone")
			_work(t, lv, biz, line)
			return {"ok": bool(r.get("ok", false)), "text": line}
		"at":
			var h := t.business(lv, id.trim_prefix(PART + ":at:"))
			if h.is_empty():
				return {"ok": false, "text": ""}
			ChartSource.set_pin(lv, TownLife._slot(lv), Vector2(h["pos"].x, h["pos"].z), String(h["name"]))
			var marked := word("found", {"house": h["name"], "keeper": h["keeper"], "hours": hours_words(_hours(t, lv, h))})
			_work(t, lv, biz, marked)
			return {"ok": true, "text": marked, "bid": h["bid"]}
		"trade":
			return {"ok": true, "text": "", "lines": _trade(t, lv, biz)}
		"go":
			var b := house_for(_houses(t, lv, String(biz["sid"])), _row(a[2]))
			if b.is_empty():
				return {"ok": false, "text": ""}
			ChartSource.set_pin(lv, TownLife._slot(lv), Vector2(b["pos"].x, b["pos"].z), String(b["name"]))
			var said := word("found", {"house": b["name"], "keeper": b["keeper"], "hours": hours_words(_hours(t, lv, b))})
			_find(t, lv, biz, said)
			return {"ok": true, "text": said, "bid": b["bid"]}
	return {"ok": true, "text": ""}
