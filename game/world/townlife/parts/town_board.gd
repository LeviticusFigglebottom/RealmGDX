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
## Nothing is saved, nothing drawn by lot. Words and rules: the theme's towns/board.json.

const _ThemeData = preload("res://themes/theme_data.gd")
const ChartSource := preload("res://ui/map/chart_source.gd")
const DATA_SUB := "towns/board.json"
const PART := "board"
const PIECE := "notice_board"

var _boards: Array = []
var _boards_of := 0



static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _ThemeData.int_table(DATA_SUB)


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), args)


# ------------------------------------------------------------------ the interact key

## The boards of the country's squares: [{sid, pos (Vector2)}].
static func boards(design: RegionDesign) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_board.gd boards:37")
	if design != null:
		for r: Dictionary in design.settlement_recs:
			for p: Dictionary in (r.get("centre_pieces", []) as Array):
				if String(p.get("type", "")) == PIECE:
					out.append({"sid": "s%d" % int(r.get("settlement_id", 0)), "pos": p["pos"]})
	zzt = LoadTrace.zz(zzt, "town_board.gd boards:42")
	return out


func part_candidates(_tl: Object, lv: Node, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var d := SettlementServices.design_of(lv)
	zzt = LoadTrace.zz(zzt, "town_board.gd part_candidates:47")
	if d == null:
		return []
	zzt = LoadTrace.zz(zzt, "town_board.gd part_candidates:49")
	if _boards_of != d.get_instance_id():
		_boards_of = d.get_instance_id()
		_boards = boards(d)
	zzt = LoadTrace.zz(zzt, "town_board.gd part_candidates:52")
	var reach := float(doc().get("reach_m", 2.6))
	zzt = LoadTrace.zz(zzt, "town_board.gd part_candidates:53")
	var at := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "town_board.gd part_candidates:54")
	return _boards.filter(func(b: Dictionary) -> bool: return (b["pos"] as Vector2).distance_to(at) <= reach) \
		.map(func(b: Dictionary) -> Dictionary: return {"id": b["sid"], "pos": Vector3(b["pos"].x, pos.y, b["pos"].y), "reach": reach, "bias_deg": 0.0})


func part_prompt(_tl: Object, _lv: Node, _id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return word("prompt")


func part_open(tl: Object, lv: Node, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	_read(tl as TownLife, lv, {"bid": PART + ":" + id, "sid": id, "kind": "", "name": "", "keeper": ""})


# ------------------------------------------------------------------ what it says

static func _choice(id: String, text: String, hint := "", on := true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": id, "text": text, "enabled": on, "hint": hint}


static func hours_words(h: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var o := float(h.get("open", 0))
	zzt = LoadTrace.zz(zzt, "town_board.gd hours_words:74")
	var c := float(h.get("close", 24))
	zzt = LoadTrace.zz(zzt, "town_board.gd hours_words:75")
	if fposmod(o, 24.0) == fposmod(c, 24.0):
		return word("always")
	zzt = LoadTrace.zz(zzt, "town_board.gd hours_words:77")
	return word("hours", {"open": "%02d:00" % (int(o) % 24), "close": "%02d:00" % (int(c) % 24)})


## Days until the town's next market, 0 today; -1 where none is held.
static func market_in(seed: int, town: Dictionary, day: int) -> int:
	var zzt := Time.get_ticks_usec()
	var mk: Dictionary = TownRhythm.doc().get("market", {})
	zzt = LoadTrace.zz(zzt, "town_board.gd market_in:83")
	if TownCatalog.tier_index(String(town.get("tier", "village"))) < TownCatalog.tier_index(String(mk.get("tier_min", "village"))):
		return -1
	zzt = LoadTrace.zz(zzt, "town_board.gd market_in:85")
	return posmod(TownRhythm.market_offset(seed, town) - day, maxi(1, int(mk.get("every_days", 7))))


static func _houses(tl: TownLife, lv: Node, sid: String) -> Array:
	var zzt := Time.get_ticks_usec()
	for e: Dictionary in tl.towns(lv):
		if String((e["town"] as Dictionary)["sid"]) == sid:
			return e["businesses"]
	zzt = LoadTrace.zz(zzt, "town_board.gd _houses:92")
	return []


static func _row(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in (doc().get("find", []) as Array):
		if String(r["id"]) == id:
			return r
	zzt = LoadTrace.zz(zzt, "town_board.gd _row:99")
	return {}


## The house of `houses` that has what the row `r` looks for: by TownDuties' own order, or the first kind of the row's; {} for none.
static func house_for(houses: Array, r: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if r.has("duty"):
		return TownDuties.house_in(houses, String(r["duty"]))
	zzt = LoadTrace.zz(zzt, "town_board.gd house_for:106")
	for k: Variant in (r.get("kinds", []) as Array):
		for b: Dictionary in houses:
			if String(b.get("kind", "")) == String(k):
				return b
	zzt = LoadTrace.zz(zzt, "town_board.gd house_for:110")
	return {}


## The nearest other town that has it, "" for none.
static func nearest_with(all: Array, town: Dictionary, r: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	for nb: Dictionary in TownIdentity.neighbours(town, all, 8):
		for e: Dictionary in all:
			if String((e["town"] as Dictionary)["sid"]) == String(nb["sid"]) and not house_for(e["businesses"] as Array, r).is_empty():
				return String(nb.get("name", ""))
	zzt = LoadTrace.zz(zzt, "town_board.gd nearest_with:119")
	return ""


func _read(tl: TownLife, lv: Node, who: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var sid := String(who["sid"])
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:124")
	var town := tl.town_of(lv, sid)
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:125")
	if town.is_empty():
		tl.put_down()
		return
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:128")
	var rh := tl.rhythm_at(lv, sid)
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:129")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:130")
	var left := market_in(TownLife._seed(lv.get(&"session")), town, TownLife.today(lv))
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:131")
	facts.append({"k": word("fact_market"), "v": word("market_none") if left < 0 else (word("market_today") if left == 0 else (word("market_tomorrow") if left == 1 else word("market_in", {"days": left})))})
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:132")
	if String(rh.get("feast_name", "")) != "":
		facts.append({"k": word("fact_feast"), "v": String(rh["feast_name"])})
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:134")
	if bool(rh.get("curfew", false)):
		facts.append({"k": word("fact_curfew"), "v": word("curfew", {"from": "%02d:00" % int(rh.get("curfew_from", 21))})})
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:136")
	var law := house_for(_houses(tl, lv, sid), _row("law"))
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:137")
	var other := nearest_with(tl.towns(lv), town, _row("law")) if law.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:138")
	facts.append({"k": word("fact_law"), "v": word("law", {"house": law["name"], "hours": hours_words(_hours(tl, lv, law))}) if not law.is_empty() else word("law_none" if other != "" else "law_nowhere", {"other": other})})
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:139")
	var said := PackedStringArray([word("body")])
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:140")
	for c: Variant in tl.crises_at(lv, sid):
		var cw := String((doc().get("crises", {}) as Dictionary).get(String(c), ""))
		if cw != "":
			said.append(cw)
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:144")
	for hn: String in tl.handlers.keys():
		if hn != PART and (tl.handlers[hn] as Object).has_method(&"about_more"):
			for l: Variant in (tl.handlers[hn] as Object).call(&"about_more", tl, lv, sid) as Array:
				said.append(String(l))
	zzt = LoadTrace.zz(zzt, "town_board.gd _read:148")
	tl.open_part_page(lv, who, PART, {"title": word("title", {"town": town["name"]}), "subtitle": word("sub", {"town": town["name"]}), "body": "\n\n".join(said), "facts": facts,
		"choices": [_choice(PART + ":find", word("find"), word("find_hint", {"town": town["name"]})), _choice(PART + ":trade", word("trade"), word("trade_hint")),
			_choice("leave", word("leave"))], "show_hints": true})


static func _hours(tl: TownLife, lv: Node, b: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return TownModel.hours_of(b, tl.crises_at(lv, String(b["sid"])), tl.rhythm_at(lv, String(b["sid"])))


## The way back from a page: to the board itself, or to the keeper who was asked.
static func _back(who: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _choice(PART + ":read", word("back")) if String(who.get("bid", "")).begins_with(PART + ":") else _choice("back", TownCatalog.word("back"))


func _find(tl: TownLife, lv: Node, who: Dictionary, said: String) -> void:
	var zzt := Time.get_ticks_usec()
	var sid := String(who["sid"])
	zzt = LoadTrace.zz(zzt, "town_board.gd _find:164")
	var town := tl.town_of(lv, sid)
	zzt = LoadTrace.zz(zzt, "town_board.gd _find:165")
	var houses := _houses(tl, lv, sid)
	zzt = LoadTrace.zz(zzt, "town_board.gd _find:166")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_board.gd _find:167")
	for r: Dictionary in (doc().get("find", []) as Array):
		var b := house_for(houses, r)
		if b.is_empty():
			var other := nearest_with(tl.towns(lv), town, r)
			choices.append(_choice(PART + ":go:" + String(r["id"]), word("find_none", {"label": r["label"]}), word("find_other" if other != "" else "find_nowhere", {"other": other}), false))
		else:
			choices.append(_choice(PART + ":go:" + String(r["id"]), word("find_row", {"label": r["label"], "house": b["name"]}),
				word("find_open" if tl.is_open_now(lv, b) else "find_shut", {"keeper": b["keeper"], "hours": hours_words(_hours(tl, lv, b))})))
	zzt = LoadTrace.zz(zzt, "town_board.gd _find:175")
	choices.append(_back(who))
	zzt = LoadTrace.zz(zzt, "town_board.gd _find:176")
	tl.show_page(lv, PART, {"title": word("find_title", {"town": town.get("name", "")}), "subtitle": String(who.get("keeper", "")), "body": said if said != "" else word("find_body"),
		"facts": [], "choices": choices, "show_hints": true})


# ------------------------------------------------------------------ trade

## [what `slot` pays for the first of `good` in the town `sid`, what he gets for it, how many lie there], at its stalls now. The home town's own board is
## read where he stands in it; from elsewhere it is told as the waystone tells it (ValleyRoadTravel.price_word): its Chronicle's
## prices, the season, and the glut he left there himself.
static func prices(tl: TownLife, lv: Node, sid: String, good: StringName) -> Array:
	var zzt := Time.get_ticks_usec()
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "town_board.gd prices:187")
	var sf := s.surfaces
	zzt = LoadTrace.zz(zzt, "town_board.gd prices:188")
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_board.gd prices:189")
	var home := AwayTown.home_of(lv)
	zzt = LoadTrace.zz(zzt, "town_board.gd prices:190")
	if sid != TownLife.VALLEY_SID or s.active_settlement_id == home:
		var m := tl.market_of(lv, {"sid": sid})
		return [sf.buy_price_for(slot, good, m), sf.sell_price_for(slot, good, m), int((sf.market_of(m).get("stock", {}) as Dictionary).get(good, 0))]
	zzt = LoadTrace.zz(zzt, "town_board.gd prices:193")
	var land := ValleyLand.of(lv)
	zzt = LoadTrace.zz(zzt, "town_board.gd prices:194")
	for r: Dictionary in (s.price_board(home).get("goods", []) as Array):
		if String(r["theme_id"]) == String(good):
			var bp := clampi(roundi(float(r["index_ratio"]) * float(ValleySurfaces.BP)), ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
			if land != null:
				bp = land.town_mult_bp(home, good, bp)
			return [sf.buy_price_at(slot, good, bp), sf.sell_price_at(slot, good, bp), int(sf.market.stock.get(good, 0))]
	zzt = LoadTrace.zz(zzt, "town_board.gd prices:200")
	return [sf.buy_price_for(slot, good), sf.sell_price_for(slot, good), int(sf.market.stock.get(good, 0))]


## {cheap [labels], dear [labels], carry {}, bring {}}: `carry` and `bring` are {good, other, cost, fetch}, the load on which a small
## purse earns most, at the prices the stalls ask and give the slot now; {} when none pays.
static func trade_of(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_of:207")
	if s == null or s.surfaces == null:
		return {}
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_of:209")
	var c: Dictionary = doc().get("trade", {})
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_of:210")
	var here := {}
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_of:211")
	var cheap: Array = []
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_of:212")
	var dear: Array = []
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_of:213")
	for g: StringName in ValleySurfaces.BASE_PRICES:
		here[g] = prices(tl, lv, sid, g)
		var r := float(here[g][0]) / float(ValleySurfaces.BASE_PRICES[g])
		if LandWorth.band(r) in ["glut", "cheap"]:
			cheap.append([r, g])
		elif LandWorth.band(r) in ["dear", "scarce"]:
			dear.append([-r, g])
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_of:220")
	cheap.sort()
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_of:221")
	dear.sort()
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_of:222")
	var out := {"cheap": cheap.slice(0, 3).map(_label), "dear": dear.slice(0, 3).map(_label), "carry": {}, "bring": {}}
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_of:223")
	var most := {"carry": int(c.get("least", 12)) - 1, "bring": int(c.get("least", 12)) - 1}
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_of:224")
	for e: Dictionary in tl.towns(lv):
		var t: Dictionary = e["town"]
		if String(t["sid"]) == sid:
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
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_of:238")
	return out


static func _label(row: Array) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleySurfaces.display_name(row[1]).to_lower()


static func trade_lines(t: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_lines:247")
	for k: String in ["cheap", "dear"]:
		if not (t.get(k, []) as Array).is_empty():
			out.append(word(k, {"goods": ", ".join(PackedStringArray(t[k] as Array))}))
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_lines:250")
	if out.is_empty():
		out.append(word("plain"))
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_lines:252")
	if (t.get("carry", {}) as Dictionary).is_empty():
		out.append(word("carry_none"))
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_lines:254")
	for w: String in ["carry", "bring"]:
		if not (t.get(w, {}) as Dictionary).is_empty():
			out.append(word(w, t[w]))
	zzt = LoadTrace.zz(zzt, "town_board.gd trade_lines:257")
	return out


func _trade(tl: TownLife, lv: Node, who: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var lines := trade_lines(trade_of(tl, lv, String(who["sid"])))
	zzt = LoadTrace.zz(zzt, "town_board.gd _trade:262")
	tl.show_page(lv, PART, {"title": word("trade_title"), "subtitle": String(who.get("keeper", "")), "body": "\n\n".join(PackedStringArray(lines)), "facts": [],
		"choices": [_back(who)], "show_hints": false})
	zzt = LoadTrace.zz(zzt, "town_board.gd _trade:264")
	return lines


# ------------------------------------------------------------------ the answers

## Belorgard's shopkeeper is asked about trade too (the country's keepers by "Ask about", TownAbout).
func extra_choices(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	if String(biz.get("sid", "")) != TownLife.VALLEY_SID or String(biz.get("kind", "")) != "general_shop" or (tl as TownLife).towns(lv).size() < 2:
		return []
	zzt = LoadTrace.zz(zzt, "town_board.gd extra_choices:273")
	return [_choice(PART + ":trade", word("trade"), word("trade_hint"))]


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_board.gd choose:278")
	var a := id.split(":")
	zzt = LoadTrace.zz(zzt, "town_board.gd choose:279")
	match a[1]:
		"read":
			_read(t, lv, biz)
		"find":
			_find(t, lv, biz, "")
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
	zzt = LoadTrace.zz(zzt, "town_board.gd choose:294")
	return {"ok": true, "text": ""}
