class_name TownCity
extends RefCounted
## Lane N, a town's part "city" (docs/cloud/n/CITY_LIFE.md): the towns of the country live by the hour. It gives the crowd
## (SettlementCrowd.day_of_town) the day of every town the player is near: the kinds of its houses as their cards have them,
## the calendar (TownRhythm: market, rest, feast, curfew) and the Chronicle's crises, asked again each hour; the villages
## about it are told who has gone to market. On the cards: what the quarter does to prices and manners, and the line before
## the baker's door in a dearth. In the town he stands in its bells are told in words (the sound is PeopleVoice's).
##
## The day turns at CityDay's turn_h, when nearly everybody is asleep. Nothing here is saved but that a slot has stood in a
## line today (TownLifeLog part "city": {line: {bid: day}}, bounded by the houses that bake). No draws.

const PART := "city"
const _ThemeData = preload("res://themes/theme_data.gd")
const _JourneyKnobs := preload("res://core/journey_knobs.gd")
const DATA_SUB := "towns/city.json"
const LOOK_S := 0.5
const NEAR_M := 150.0            # beyond the crowd's own LIVE_M: a town has its day before anybody in it is drawn

static var _doc: Dictionary = {}

var _wait := 0.0
var _given: Dictionary = {}      # town index -> the key of the day it was given
var _ctx: Dictionary = {}        # town index -> CityDay.context
var _ctx_key := ""
var _crowd_id := 0
var _last_min := -1.0
var _rung: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(DATA_SUB)
		_doc = v if v is Dictionary else {}
	return _doc


# ------------------------------------------------------------------ the day of the towns near him

func tick(tl: Object, lv: Node, dt: float) -> void:
	_wait -= dt
	if _wait > 0.0 or tl == null or lv == null:
		return
	_wait = LOOK_S
	look(tl as TownLife, lv)


## One look at the towns near the player: whoever's day has changed is given the new one.
func look(tl: TownLife, lv: Node) -> void:
	var crowd := SettlementTalk.crowd_of(lv)
	if crowd == null or crowd.towns.is_empty():
		return
	if crowd.get_instance_id() != _crowd_id:
		_crowd_id = crowd.get_instance_id()
		_given.clear()
		_ctx.clear()
		_ctx_key = ""
	var at := _where(lv)
	if not at.is_finite():
		return
	var day := day_index(TownLife.now_min(lv))
	for tw: SettlementCrowd.Town in crowd.towns:
		if not tw.live and at.distance_to(tw.rec["pos"]) - float(tw.rec.get("reach_m", 0.0)) > SettlementCrowd.LIVE_M + NEAR_M:
			continue
		if CityDay.has_day(tw.rec):
			_give(tl, lv, crowd, tw, day)
		else:
			_give_village(tl, lv, crowd, tw, day)
	_bell(tl, lv, crowd, at)


static func _where(lv: Node) -> Vector2:
	var a: Variant = lv.get(&"player_actor")
	return Vector2((a as Node3D).global_position.x, (a as Node3D).global_position.z) if a is Node3D and is_instance_valid(a) and (a as Node3D).is_inside_tree() else Vector2.INF


## The town's day in which valley minute `m` lies: it turns at turn_h, not at midnight.
static func day_index(m: float) -> int:
	return floori((m - float(CityDay.rules().get("turn_h", 3)) * 60.0) / 1440.0)


static func sid_of(tw: SettlementCrowd.Town) -> String:
	return "s%d" % int(tw.rec.get("settlement_id", 0))


func _give(tl: TownLife, lv: Node, crowd: SettlementCrowd, tw: SettlementCrowd.Town, day: int) -> void:
	var sid := sid_of(tw)
	var crises := tl.crises_at(lv, sid)
	var plan_key := tl._towns_key_of(lv)
	if plan_key != _ctx_key:
		_ctx_key = plan_key
		_ctx.clear()
		_given.clear()
	var key := "%d|%s" % [day, ",".join(PackedStringArray(crises))]
	if _given.get(tw.idx, "") == key:
		return
	var ctx := {}
	if not _ctx.has(tw.idx):
		_ctx[tw.idx] = CityDay.context(tw.rec, tw.cast, shops_of(tl, lv, sid), crowd.seed_val)
		ctx = _ctx[tw.idx]
	_given[tw.idx] = key
	crowd.day_of_town(tw.idx, state(tl, lv, sid, day, crises), ctx)


## building id -> kind of business in it, as the town's cards have it.
static func shops_of(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var out := {}
	for t: Dictionary in tl.towns(lv):
		if String((t["town"] as Dictionary)["sid"]) == sid:
			for b: Dictionary in t["businesses"]:
				out[String(b["building_id"])] = String(b["kind"])
	return out


## The state CityDay lays a town's day by, on day `day` under `crises`.
static func state(tl: TownLife, lv: Node, sid: String, day: int, crises: Array) -> Dictionary:
	var rh := rhythm_on(tl, lv, sid, day, crises)
	return {"market": bool(rh.get("market_day", false)), "rest": bool(rh.get("rest_day", false)), "feast": String(rh.get("feast", "")) != "",
		"curfew_from": int(rh.get("curfew_from", -1)), "curfew_until": int((TownRhythm.doc().get("curfew", {}) as Dictionary).get("until", 6)),
		"crises": crises.duplicate(), "rhythm": {"hours": rh.get("hours", {})}}


## TownRhythm's day of the town on any day (its rhythm_at has today's only).
static func rhythm_on(tl: TownLife, lv: Node, sid: String, day: int, crises: Array) -> Dictionary:
	var town := tl.town_of(lv, sid)
	var s: Object = lv.get(&"session")
	if town.is_empty() or s == null:
		return {}
	return TownRhythm.day_of(TownLife._seed(s), TownRhythm.with_feast_rules(town, _JourneyKnobs.overrides_of(s)), day, 12.0, crises, TownRhythm.year_shift(s))


## A village: who of it has gone to a town's market today.
func _give_village(tl: TownLife, lv: Node, crowd: SettlementCrowd, tw: SettlementCrowd.Town, day: int) -> void:
	var absent := {}
	var vid := String(tw.rec["id"])
	for ti: int in crowd.guests.keys():
		var of: Dictionary = (crowd.guests[ti] as Dictionary).get(vid, {})
		if not of.is_empty() and market_held(tl, lv, sid_of(crowd.towns[ti]), day):
			absent.merge(of)
	var key := "%d|%d" % [day, absent.size()]
	if _given.get(tw.idx, "") == key:
		return
	_given[tw.idx] = key
	crowd.day_of_town(tw.idx, {"absent": absent})


## Market day in the town, and nothing that keeps the villagers away.
static func market_held(tl: TownLife, lv: Node, sid: String, day: int) -> bool:
	var crises := tl.crises_at(lv, sid)
	return bool(rhythm_on(tl, lv, sid, day, crises).get("market_day", false)) and not CityDay._any({"crises": crises}, CityDay._r("market").get("stay_away", []) as Array)


## The villages whose people come to the market of `sid`, by name: "A, B and C", "" for none.
static func villages_words(crowd: SettlementCrowd, sid: String) -> String:
	var names: Array = []
	for tw: SettlementCrowd.Town in crowd.towns if crowd != null else []:
		if sid_of(tw) == sid:
			for r: Dictionary in tw.cast["residents"]:
				if r.has("visitor") and String(r["visitor"]) != "" and not (r["visitor"] in names):
					names.append(String(r["visitor"]))
	if names.size() < 2:
		return "" if names.is_empty() else String(names[0])
	var last := String(names.pop_back())
	return TownModel.fill(String((doc()["market"] as Dictionary)["and"]), {"list": ", ".join(PackedStringArray(names)), "last": last})


# ------------------------------------------------------------------ the bells

## The town's bell in words, where he stands within its walls: as the home valley's (TownRhythm.tick), and like it silent until he
## has used one of the world's houses. The dusk bell speaks of tomorrow's market.
func _bell(tl: TownLife, lv: Node, crowd: SettlementCrowd, at: Vector2) -> void:
	var now := TownLife.now_min(lv)
	var was := _last_min
	_last_min = now
	if was < 0.0 or now < was or floori(now / 60.0) == floori(was / 60.0):
		return
	var here: SettlementCrowd.Town = null
	for tw: SettlementCrowd.Town in crowd.towns:
		if at.distance_to(tw.rec["pos"]) <= maxf(float(tw.rec.get("reach_m", 0.0)), 40.0) + 20.0 and CityDay.has_day(tw.rec):
			here = tw
	var s: Object = lv.get(&"session")
	if here == null or s == null or (TownLifeLog.of(s).slot(TownLife._slot(lv))["biz"] as Dictionary).is_empty():
		return
	var sid := sid_of(here)
	var crises := tl.crises_at(lv, sid)
	var town := TownRhythm.with_feast_rules(tl.town_of(lv, sid), _JourneyKnobs.overrides_of(s))
	if town.size() < 3:
		return
	if _rung.size() > 32:
		_rung.clear()
	var ring := TownRhythm.bells_crossed(TownLife._seed(s), town, was, now, crises, _rung)
	if ring.is_empty():
		return
	var line := String(ring.get("words", ""))
	if String(ring["id"]) == "dusk" and market_held(tl, lv, sid, floori(now / 1440.0) + 1):
		var from := villages_words(crowd, sid)
		if from != "":
			line = TownModel.fill(String((doc()["market"] as Dictionary)["eve"]), {"town": String(town.get("name", "")), "villages": from})
	if line != "":
		tl._toast(lv, line)


# ------------------------------------------------------------------ on the cards

static func district_of(lv: Node, tl: TownLife, biz: Dictionary) -> String:
	for b: Dictionary in tl.town_of(lv, String(biz.get("sid", ""))).get("buildings", []):
		if String(b.get("id", "")) == String(biz.get("building_id", "")):
			return String(b.get("district", ""))
	return ""


static func _quarter(lv: Node, tl: TownLife, biz: Dictionary) -> Dictionary:
	if not (String(tl.town_of(lv, String(biz.get("sid", ""))).get("tier", "")) in (CityDay.rules().get("tiers", []) as Array)) or bool(biz.get("visiting", false)):
		return {}
	return (doc().get("quarters", {}) as Dictionary).get(district_of(lv, tl, biz), {}) as Dictionary


func price_bp(tl: Object, lv: Node, biz: Dictionary) -> int:
	return int(_quarter(lv, tl as TownLife, biz).get("bp", 0)) if String(biz.get("sid", "")) != TownLife.VALLEY_SID else 0


func extra_body(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> String:
	var t := tl as TownLife
	if String(biz.get("sid", "")) == TownLife.VALLEY_SID or t.banned(st) or not t.is_open_now(lv, biz):
		return ""
	if in_line(t, lv, biz):
		return String((doc()["line"] as Dictionary)["body"])
	var q := _quarter(lv, t, biz)
	var said: Array = q.get("high" if t.rank_of(lv) >= int(doc().get("rank_high", 3)) else "low", [])
	return String(said[posmod(TownLife.today(lv) + int(biz.get("index", 0)), said.size())]) if not said.is_empty() else ""


## Whether people stand in line before this house now.
static func in_line(tl: TownLife, lv: Node, biz: Dictionary) -> bool:
	var q := CityDay._r("queue")
	var h := TownLife.hour_of(lv)
	var town := tl.town_of(lv, String(biz.get("sid", "")))
	if not (String(town.get("tier", "")) in (CityDay.rules().get("tiers", []) as Array)) or h < float(q.get("from", 6)) or h >= float(q.get("until", 10)):
		return false
	if not CityDay._any({"crises": tl.crises_at(lv, String(biz["sid"]))}, q.get("crises", []) as Array):
		return false
	return String(biz["kind"]) == String((q.get("kinds", ["bakery"]) as Array)[0]) and not String(biz["bid"]).get_slice(":", 2).is_valid_int()


func _loaf(tl: TownLife, lv: Node, biz: Dictionary, st: Dictionary) -> Dictionary:
	var crises := tl.crises_at(lv, String(biz["sid"]))
	var r := TownModel.row_of(biz, String((doc()["line"] as Dictionary)["row"]), crises)
	return {} if r.is_empty() else {"row": r, "price": tl.row_price(lv, biz, r, crises, int(st.get("friend", 0)), [])}


func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var t := tl as TownLife
	if String(biz.get("sid", "")) == TownLife.VALLEY_SID or t.banned(st) or not t.is_open_now(lv, biz) or not in_line(t, lv, biz):
		return []
	var ln: Dictionary = doc()["line"]
	var loaf := _loaf(t, lv, biz, st)
	if loaf.is_empty():
		return []
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var purse := TownLife.money_of(s, slot)
	var done := int((TownLifeLog.of(s).part(slot, PART).get("line", {}) as Dictionary).get(String(biz["bid"]), -1)) == TownLife.today(lv)
	var out: Array = []
	for what: String in ["wait", "treat", "push"]:
		var c: Dictionary = ln[what]
		var cost := int(loaf["price"]) * (int(ln["round"]) if what == "treat" else 1)
		out.append({"id": "%s:%s" % [PART, what], "text": TownModel.fill(String(c["label"]), {"cost": cost, "money": String(TownCatalog.top().get("money_word", ""))}),
			"enabled": not done and purse >= cost, "hint": String(ln["done"]) if done else (String(c["hint"]) if purse >= cost else TownModel.fill(TownCatalog.word("short"), {"price": cost, "money": String(TownCatalog.top().get("money_word", ""))})),
			"harm": what == "push"})
	return out


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var t := tl as TownLife
	var what := id.get_slice(":", 1)
	var st := t.state_of(lv, biz)
	if not extra_choices(t, lv, biz, st).any(func(c: Dictionary) -> bool: return String(c["id"]) == id and bool(c["enabled"])):
		return {"ok": false, "text": ""}
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var ln: Dictionary = doc()["line"]
	var c2: Dictionary = ln[what]
	var loaf := _loaf(t, lv, biz, st)
	t.pay(lv, -int(loaf["price"]) * (int(ln["round"]) if what == "treat" else 1))
	var effs: Array = TownLife._use_effects((loaf["row"] as Dictionary).get("use", {})) if what != "treat" else []
	for k: String in ["friend", "fame"]:
		if c2.has(k):
			effs.append({k: int(c2[k])})
	if what == "wait":
		t._pass_time(lv, int(ln["minutes"]))
	var applied := t.apply_effects(lv, biz, st, effs)
	TownLifeLog.of(s).set_biz(slot, String(biz["bid"]), st)
	var rec := TownLifeLog.of(s).part(slot, PART)
	if not (rec.get("line", null) is Dictionary):
		rec["line"] = {}
	(rec["line"] as Dictionary)[String(biz["bid"])] = TownLife.today(lv)
	var said: Array = c2["text"]
	var text := String(said[posmod(TownLife.today(lv), said.size())])
	t.present_main(lv, text)
	return {"ok": true, "text": text, "applied": applied, "what": what}


## What a keeper says of the market when he is asked about his town.
func about_more(tl: Object, lv: Node, sid: String) -> Array:
	var t := tl as TownLife
	var from := villages_words(SettlementTalk.crowd_of(lv), sid)
	if from == "":
		return []
	var m: Dictionary = doc()["market"]
	var today := TownLife.today(lv)
	for n in 7:
		if bool(rhythm_on(t, lv, sid, today + n, []).get("market_day", false)):
			var wh: Dictionary = m["when"]
			return [TownModel.fill(String(m["about"]), {"when": TownModel.fill(String(wh.get(str(n), wh["n"])), {"n": n}), "villages": from})]
	return []
