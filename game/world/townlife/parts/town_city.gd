class_name TownCity
extends RefCounted
## Lane N, a town's part "city" (docs/cloud/n/CITY_LIFE.md): the towns of the country live by the hour. It gives the crowd
## (SettlementCrowd.day_of_town) the day of every town the player is near: the kinds of its houses as their cards have them,
## the calendar (TownRhythm: market, rest, feast, curfew) and the Chronicle's crises, asked again each hour; the villages
## about it are told who has gone to market. On the cards: what the quarter does to prices and manners, and the line before
## the baker's door in a dearth. In the town he stands in its bells are told in words (the sound is PeopleVoice's).
##
## The day turns at CityDay's turn_h, when nearly everybody is asleep. Nothing here is saved but that a slot has stood in a
## line, or among the buckets, today (TownLifeLog part "city": {line: {bid: day}, fire: day,
## curfew: {night, told, fined}}, bounded by the houses that bake). No draws.

const PART := "city"
const _ThemeData = preload("res://themes/theme_data.gd")
const _JourneyKnobs := preload("res://core/journey_knobs.gd")
const DATA_SUB := "towns/city.json"
const LOOK_S := 0.5
const SEASONS := ["spring", "summer", "autumn", "winter"]
const NEAR_M := 150.0            # beyond the crowd's own LIVE_M: a town has its day before anybody in it is drawn

static var _doc: Dictionary = {}

var _wait := 0.0
var _given: Dictionary = {}      # town index -> the key of the day it was given
var _ctx: Dictionary = {}        # town index -> CityDay.context
var _ctx_key := ""
var _asked: Dictionary = {}      # town index -> the hour its news was read
var fire: CityFire = null        # the house in flames, when he is near one
var _fire_town := -1
var _fires: Dictionary = {}      # town index -> the building that burns there
var _news: Dictionary = {}       # town index -> what its crier has (news)
var _dead: Dictionary = {}       # town index -> whom a village has buried (dead_of)
var _crowd_id := 0
var _held: Dictionary = {}       # "town|day|crises" -> whether its market is held (_give_village)
var _last_min := -1.0
var _rung: Dictionary = {}


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(DATA_SUB)
		_doc = v if v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_city.gd doc:43")
	return _doc


# ------------------------------------------------------------------ the day of the towns near him

func tick(tl: Object, lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_wait -= dt
	zzt = LoadTrace.zz(zzt, "town_city.gd tick:50")
	if _wait > 0.0 or tl == null or lv == null:
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd tick:52")
	_wait = LOOK_S
	zzt = LoadTrace.zz(zzt, "town_city.gd tick:53")
	look(tl as TownLife, lv)


## One look at the towns near the player: whoever's day has changed is given the new one.
func look(tl: TownLife, lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var crowd := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd look:59")
	if crowd == null or crowd.towns.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd look:61")
	if crowd.get_instance_id() != _crowd_id:
		_crowd_id = crowd.get_instance_id()
		_given.clear()
		_ctx.clear()
		_asked.clear()
		_ctx_key = ""
	zzt = LoadTrace.zz(zzt, "town_city.gd look:67")
	var at := _where(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd look:68")
	if not at.is_finite():
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd look:70")
	if fire != null and is_instance_valid(fire) and (_fire_town >= crowd.towns.size() or not (crowd.towns[_fire_town] as SettlementCrowd.Town).live):
		fire.queue_free()                    # he has ridden away from it
		fire = null
	zzt = LoadTrace.zz(zzt, "town_city.gd look:73")
	var day := day_index(TownLife.now_min(lv))
	zzt = LoadTrace.zz(zzt, "town_city.gd look:74")
	for tw: SettlementCrowd.Town in crowd.towns:
		if not tw.live and at.distance_to(tw.rec["pos"]) - float(tw.rec.get("reach_m", 0.0)) > SettlementCrowd.LIVE_M + NEAR_M:
			continue
		if CityDay.has_day(tw.rec):
			_give(tl, lv, crowd, tw, day)
		else:
			_give_village(tl, lv, crowd, tw, day)
	zzt = LoadTrace.zz(zzt, "town_city.gd look:81")
	_bell(tl, lv, crowd, at)
	zzt = LoadTrace.zz(zzt, "town_city.gd look:82")
	_curfew(tl, lv, crowd, at)


static func _where(lv: Node) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var a: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "town_city.gd _where:87")
	return Vector2((a as Node3D).global_position.x, (a as Node3D).global_position.z) if a is Node3D and is_instance_valid(a) and (a as Node3D).is_inside_tree() else Vector2.INF


## The town's day in which valley minute `m` lies: it turns at turn_h, not at midnight.
static func day_index(m: float) -> int:
	var zzt := Time.get_ticks_usec()
	return floori((m - float(CityDay.rules().get("turn_h", 3)) * 60.0) / 1440.0)


## The people of the house `bid` with the hours they keep today, as a cast to ask a door of (SettlementDoors.open_for): on a market day
## a house may stand empty that is not on others. `plain` as it is where the town has no day of its own.
static func household_today(lv: Node, rec: Dictionary, bid: String, plain: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var crowd := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd household_today:99")
	for tw: SettlementCrowd.Town in crowd.towns if crowd != null else []:
		if String(tw.rec["id"]) != String(rec.get("id", "?")) or tw.ctx.is_empty():
			continue
		var out: Array = []
		var folk: Array = tw.cast["residents"]
		for ri in folk.size():
			var r: Dictionary = folk[ri]
			if String(r.get("home", "")) != bid and String(r.get("work", "")) != bid:
				continue
			var mine := r.duplicate()
			var hours := CityDay.hours_of_day(r, ri, tw.ctx, tw.day)
			mine["schedule"] = range(24).map(func(h: int) -> Array: return [h, hours[h][0], hours[h][1]])
			out.append(mine)
		return {"residents": out}
	zzt = LoadTrace.zz(zzt, "town_city.gd household_today:113")
	return plain


static func sid_of(tw: SettlementCrowd.Town) -> String:
	var zzt := Time.get_ticks_usec()
	return "s%d" % int(tw.rec.get("settlement_id", 0))


func _give(tl: TownLife, lv: Node, crowd: SettlementCrowd, tw: SettlementCrowd.Town, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var sid := sid_of(tw)
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:122")
	var crises := tl.crises_at(lv, sid)
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:123")
	var plan_key := tl._towns_key_of(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:124")
	if plan_key != _ctx_key:
		_ctx_key = plan_key
		_ctx.clear()
		_given.clear()
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:128")
	var hour := floori(TownLife.now_min(lv) / 60.0)
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:129")
	if int(_asked.get(tw.idx, -1)) != hour:
		_asked[tw.idx] = hour
		_news[tw.idx] = news(lv, int(tw.rec.get("settlement_id", 0)))
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:132")
	var cries: Array = _news[tw.idx]
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:133")
	var burning := burning_house(lv, tw, crises)
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:134")
	_see_fire(lv, crowd, tw, burning)
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:135")
	var key := "%d|%s|%s|%s" % [day, ",".join(PackedStringArray(crises)), "cry" if not cries.is_empty() else "", String(burning.get("id", ""))]
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:136")
	if _given.get(tw.idx, "") == key:
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:138")
	var ctx := {}
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:139")
	if not _ctx.has(tw.idx):
		_ctx[tw.idx] = CityDay.context(tw.rec, tw.cast, shops_of(tl, lv, sid), crowd.seed_val)
		ctx = _ctx[tw.idx]
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:142")
	_given[tw.idx] = key
	zzt = LoadTrace.zz(zzt, "town_city.gd _give:143")
	crowd.day_of_town(tw.idx, state(tl, lv, sid, day, crises).merged({"crier": not cries.is_empty(), "fire_at": String(burning.get("id", ""))}), ctx)


## building id -> kind of business in it, as the town's cards have it.
static func shops_of(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "town_city.gd shops_of:149")
	for t: Dictionary in tl.towns(lv):
		if String((t["town"] as Dictionary)["sid"]) == sid:
			for b: Dictionary in t["businesses"]:
				out[String(b["building_id"])] = String(b["kind"])
	zzt = LoadTrace.zz(zzt, "town_city.gd shops_of:153")
	return out


## The state CityDay lays a town's day by, on day `day` under `crises`.
static func state(tl: TownLife, lv: Node, sid: String, day: int, crises: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rh := rhythm_on(tl, lv, sid, day, crises)
	zzt = LoadTrace.zz(zzt, "town_city.gd state:159")
	return {"market": bool(rh.get("market_day", false)), "rest": bool(rh.get("rest_day", false)), "feast": String(rh.get("feast", "")) != "",
		"curfew_from": int(rh.get("curfew_from", -1)), "curfew_until": int((TownRhythm.doc().get("curfew", {}) as Dictionary).get("until", 6)),
		"crises": crises.duplicate(), "rhythm": {"hours": rh.get("hours", {})}}


## TownRhythm's day of the town on any day (its rhythm_at has today's only).
static func rhythm_on(tl: TownLife, lv: Node, sid: String, day: int, crises: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var town := tl.town_of(lv, sid)
	zzt = LoadTrace.zz(zzt, "town_city.gd rhythm_on:167")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_city.gd rhythm_on:168")
	if town.is_empty() or s == null:
		return {}
	zzt = LoadTrace.zz(zzt, "town_city.gd rhythm_on:170")
	return TownRhythm.day_of(TownLife._seed(s), TownRhythm.with_feast_rules(town, _JourneyKnobs.overrides_of(s)), day, 12.0, crises, TownRhythm.year_shift(s))


## A village: who of it has gone to a town's market today.
func _give_village(tl: TownLife, lv: Node, crowd: SettlementCrowd, tw: SettlementCrowd.Town, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var absent := {}
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:176")
	var vid := String(tw.rec["id"])
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:177")
	for ti: int in crowd.guests.keys():
		var of: Dictionary = (crowd.guests[ti] as Dictionary).get(vid, {})
		if of.is_empty():
			continue
		var hk := "%d|%d|%s" % [ti, day, ",".join(PackedStringArray(tl.crises_at(lv, sid_of(crowd.towns[ti]))))]
		if not _held.has(hk):                       # a day of the calendar costs a millisecond: asked once
			if _held.size() > 64:
				_held.clear()
			_held[hk] = market_held(tl, lv, sid_of(crowd.towns[ti]), day)
		if bool(_held[hk]):
			absent.merge(of)
	# Lane N, the villages by the hour (VillageDay): its season, its feast, and whom it has buried.
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:189")
	if not VillageDay.has_day(tw.rec):
		var key0 := "%d|%d" % [day, absent.size()]
		if _given.get(tw.idx, "") != key0:
			_given[tw.idx] = key0
			crowd.day_of_town(tw.idx, {"absent": absent})
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:195")
	var sid := sid_of(tw)
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:196")
	var crises := tl.crises_at(lv, sid)
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:197")
	var hour := floori(TownLife.now_min(lv) / 60.0)
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:198")
	if int(_asked.get(tw.idx, -1)) != hour:
		_asked[tw.idx] = hour
		_news[tw.idx] = []
		_dead[tw.idx] = dead_of(lv, int(tw.rec.get("settlement_id", 0)))
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:202")
	var dead: Array = _dead.get(tw.idx, [])
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:203")
	var key := "%d|%d|%s|%s" % [day, absent.size(), ",".join(PackedStringArray(crises)), str(dead)]
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:204")
	if _given.get(tw.idx, "") == key:
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:206")
	_given[tw.idx] = key
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:207")
	var rh := rhythm_on(tl, lv, sid, day, crises)
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:208")
	var ctx := {}
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:209")
	if tw.ctx.is_empty():
		ctx = VillageDay.context(tw.rec, tw.cast, crowd.seed_val)
	zzt = LoadTrace.zz(zzt, "town_city.gd _give_village:211")
	crowd.day_of_town(tw.idx, {"absent": absent, "season": maxi(0, SEASONS.find(String(rh.get("season", "summer")))), "feast": String(rh.get("feast", "")) != "",
		"feast_name": String(rh.get("feast_name", "")), "sorrow": not dead.is_empty(), "dead": dead, "crises": crises.duplicate()}, ctx)


## Who of settlement `sid` has died of late (VillageDay "sorrow"), as the Chronicle tells it, the newest first: [{event, text}].
static func dead_of(lv: Node, sid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_city.gd dead_of:218")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_city.gd dead_of:219")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_city.gd dead_of:220")
	if sid == 0 or not (ch is Object) or ch == null or not (ch as Object).has_method(&"events_since"):
		return out
	zzt = LoadTrace.zz(zzt, "town_city.gd dead_of:222")
	var so := VillageDay._r("sorrow")
	zzt = LoadTrace.zz(zzt, "town_city.gd dead_of:223")
	var now := int((ch as Object).call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "town_city.gd dead_of:224")
	var evs: Array = (ch as Object).call(&"events_since", maxi(0, int((ch as Object).call(&"event_count")) - int(so.get("back", 400))), 0.0, false)
	zzt = LoadTrace.zz(zzt, "town_city.gd dead_of:225")
	for i in range(evs.size() - 1, -1, -1):
		var ev: Dictionary = evs[i]
		if now - int(ev.get("tick", 0)) > int(so.get("days", 1)) * 1440 or out.size() >= 2:
			break
		if int(ev.get("place", 0)) == sid and String(DirectiveDesk._event_kind_name(int(ev.get("kind", 0)))) in (so.get("events", []) as Array):
			out.append({"event": int(ev.get("id", 0)), "text": DirectiveDesk._body(String(ev.get("text", "")), int(ev.get("tick", 0)))})
	zzt = LoadTrace.zz(zzt, "town_city.gd dead_of:231")
	return out


## Market day in the town, and nothing that keeps the villagers away.
static func market_held(tl: TownLife, lv: Node, sid: String, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var crises := tl.crises_at(lv, sid)
	zzt = LoadTrace.zz(zzt, "town_city.gd market_held:237")
	return bool(rhythm_on(tl, lv, sid, day, crises).get("market_day", false)) and not CityDay._any({"crises": crises}, CityDay._r("market").get("stay_away", []) as Array)


## The villages whose people come to the market of `sid`, by name: "A, B and C", "" for none.
static func villages_words(crowd: SettlementCrowd, sid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var names: Array = []
	zzt = LoadTrace.zz(zzt, "town_city.gd villages_words:243")
	for tw: SettlementCrowd.Town in crowd.towns if crowd != null else []:
		if sid_of(tw) == sid:
			for r: Dictionary in tw.cast["residents"]:
				if r.has("visitor") and String(r["visitor"]) != "" and not (r["visitor"] in names):
					names.append(String(r["visitor"]))
	zzt = LoadTrace.zz(zzt, "town_city.gd villages_words:248")
	if names.size() < 2:
		return "" if names.is_empty() else String(names[0])
	zzt = LoadTrace.zz(zzt, "town_city.gd villages_words:250")
	var last := String(names.pop_back())
	zzt = LoadTrace.zz(zzt, "town_city.gd villages_words:251")
	return TownModel.fill(String((doc()["market"] as Dictionary)["and"]), {"list": ", ".join(PackedStringArray(names)), "last": last})


# ------------------------------------------------------------------ the watch under a curfew

## He is in the street of a town under curfew and one of its watch is close: told to go in, and an hour later fined, once a night.
func _curfew(tl: TownLife, lv: Node, crowd: SettlementCrowd, at: Vector2) -> void:
	var zzt := Time.get_ticks_usec()
	var h := TownLife.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd _curfew:259")
	var c := CityDay._r("stopped")
	zzt = LoadTrace.zz(zzt, "town_city.gd _curfew:260")
	for tw: SettlementCrowd.Town in crowd.towns:
		var from := int(tw.day.get("curfew_from", -1)) if tw.live else -1
		if from < 0 or not CityDay._in(int(h), from, int(tw.day.get("curfew_until", 6))) or at.distance_to(tw.rec["pos"]) > float(tw.rec.get("reach_m", 0.0)) + 10.0:
			continue
		var who: SettlementCrowd.Agent = null
		for a: SettlementCrowd.Agent in crowd.drawn_agents():
			if a.town == tw and a.r.has("watch") and a.pos2.distance_to(at) <= float(c.get("near_m", 7.0)):
				who = a
		var slot := TownLife._slot(lv)
		if who == null or ValleyRest.fight_refusal(lv, slot) != "":
			return
		var rec := TownLifeLog.of(lv.get(&"session")).part(slot, PART)
		var night := day_index(TownLife.now_min(lv) - 180.0)
		var cu: Dictionary = rec.get("curfew", {})
		if int(cu.get("night", -1)) != night:
			cu = {"night": night, "told": int(TownLife.now_min(lv)), "fined": 0}
			tl._toast(lv, TownModel.fill(String((doc()["curfew"] as Dictionary)["warned"]), {"who": who.name}))
		elif int(cu["fined"]) == 0 and TownLife.now_min(lv) - float(cu["told"]) >= float(c.get("grace_min", 60)):
			cu["fined"] = 1
			var fine := mini(int(c.get("fine", 6)), TownLife.money_of(lv.get(&"session"), slot))
			if fine > 0:
				tl.pay(lv, -fine)
			tl._toast(lv, TownModel.fill(String((doc()["curfew"] as Dictionary)["fined" if fine > 0 else "poor"]), {"who": who.name, "cost": fine, "money": String(TownCatalog.top().get("money_word", ""))}))
		else:
			return
		rec["curfew"] = cu
		return


# ------------------------------------------------------------------ a fire

## The house that burns in `tw` now ({}: the Chronicle has no fire there). The event asked for once a fire.
func burning_house(lv: Node, tw: SettlementCrowd.Town, crises: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not CityDay._any({"crises": crises}, CityDay._r("fire").get("crises", []) as Array):
		_fires.erase(tw.idx)
		return {}
	zzt = LoadTrace.zz(zzt, "town_city.gd burning_house:296")
	if not _fires.has(tw.idx):
		var ch: Object = (lv.get(&"session") as Object).get(&"chronicle")
		var ev := 0
		var evs: Array = ch.call(&"events_since", maxi(0, int(ch.call(&"event_count")) - 2000), 0.0, false) if ch != null and ch.has_method(&"events_since") else []
		for e: Dictionary in evs:
			if int(e.get("place", 0)) == int(tw.rec.get("settlement_id", 0)) and String(DirectiveDesk._event_kind_name(int(e.get("kind", 0)))) == "FireStarted":
				ev = int(e.get("id", 0))
		_fires[tw.idx] = CityFire.house_of(tw.rec, ev)
	zzt = LoadTrace.zz(zzt, "town_city.gd burning_house:304")
	return _fires[tw.idx]


## The sight of it, while the town lives.
func _see_fire(lv: Node, crowd: SettlementCrowd, tw: SettlementCrowd.Town, b: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if fire != null and not is_instance_valid(fire):
		fire = null
	zzt = LoadTrace.zz(zzt, "town_city.gd _see_fire:311")
	if b.is_empty() or not tw.live:
		if fire != null and _fire_town == tw.idx:
			fire.queue_free()
			fire = null
	elif fire == null:
		_fire_town = tw.idx
		var p: Vector2 = b["pos"]
		fire = CityFire.raise(lv, b, crowd.ground_y(p.x, p.y, float(tw.rec.get("ground_y", 0.0))))


# ------------------------------------------------------------------ the crier

## What the Chronicle has for the crier of settlement `sid`, the newest first: [{event, kind, text}]. A new crown, a war, a peace
## of its realm, or itself taken, within crier.days.
static func news(lv: Node, sid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_city.gd news:327")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_city.gd news:328")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_city.gd news:329")
	if sid == 0 or not (ch is Object) or ch == null or not (ch as Object).has_method(&"events_since"):
		return out
	zzt = LoadTrace.zz(zzt, "town_city.gd news:331")
	var c := CityDay._r("crier")
	zzt = LoadTrace.zz(zzt, "town_city.gd news:332")
	var now := int((ch as Object).call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "town_city.gd news:333")
	var realm := 0
	zzt = LoadTrace.zz(zzt, "town_city.gd news:334")
	for t: Dictionary in (ch as Object).call(&"get_settlements"):
		if int(t.get("id", 0)) == sid:
			realm = int(t.get("owner", 0))
	zzt = LoadTrace.zz(zzt, "town_city.gd news:337")
	var evs: Array = (ch as Object).call(&"events_since", maxi(0, int((ch as Object).call(&"event_count")) - int(c.get("back", 600))), 0.0, false)
	zzt = LoadTrace.zz(zzt, "town_city.gd news:338")
	for i in range(evs.size() - 1, -1, -1):
		var ev: Dictionary = evs[i]
		if now - int(ev.get("tick", 0)) > int(c.get("days", 3)) * 1440 or out.size() >= int(c.get("most", 2)):
			break
		var kind := String(DirectiveDesk._event_kind_name(int(ev.get("kind", 0))))
		if not (kind in (c.get("kinds", []) as Array)):
			continue
		var actors: Array = Array(ev.get("actors", [])).map(func(a: Variant) -> int: return ValleyWarCampaign._actor_id(a))
		if int(ev.get("place", 0)) == sid or (kind in (c.get("realm_wide", []) as Array) and realm != 0 and actors.slice(0, 3).has(realm)):
			out.append({"event": int(ev.get("id", 0)), "kind": kind, "text": ValleyWarCampaign._sentence(DirectiveDesk._body(String(ev.get("text", "")), int(ev.get("tick", 0))))})
	zzt = LoadTrace.zz(zzt, "town_city.gd news:348")
	return out


## The crier of the town he stands in, while he cries: {agent, town index}, {} else.
func _crier(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var crowd := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd _crier:354")
	for ti: int in _news.keys():
		if crowd == null or (_news[ti] as Array).is_empty() or ti >= crowd.towns.size() or not (crowd.towns[ti] as SettlementCrowd.Town).live:
			continue
		var tw: SettlementCrowd.Town = crowd.towns[ti]
		for a: SettlementCrowd.Agent in tw.agents:
			if CityDay.is_crier(a.r, tw.rec) and a.phase == SettlementCrowd.PH_AT and a.place_kind in ["post", "centre"]:
				return {"agent": a, "town": ti}
	zzt = LoadTrace.zz(zzt, "town_city.gd _crier:361")
	return {}


func part_candidates(_tl: Object, lv: Node, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	if fire != null and is_instance_valid(fire) and _fires.has(_fire_town):
		var d: Vector2 = (_fires[_fire_town] as Dictionary)["door"]
		var reach := float(CityDay._r("fire").get("reach_m", 7.0))
		if d.distance_to(Vector2(pos.x, pos.z)) <= reach:
			return [{"id": "fire", "pos": Vector3(d.x, pos.y, d.y), "reach": reach, "bias_deg": 40.0}]
	zzt = LoadTrace.zz(zzt, "town_city.gd part_candidates:370")
	var c := _crier(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd part_candidates:371")
	if c.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "town_city.gd part_candidates:373")
	var at: Vector2 = (c["agent"] as SettlementCrowd.Agent).pos2
	zzt = LoadTrace.zz(zzt, "town_city.gd part_candidates:374")
	return [{"id": "crier", "pos": Vector3(at.x, pos.y, at.y), "reach": 3.0, "bias_deg": 25.0}] if at.distance_to(Vector2(pos.x, pos.z)) <= 3.0 else []


func part_prompt(_tl: Object, _lv: Node, id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc()["fire" if id == "fire" else "crier"] as Dictionary)["prompt"])


func part_open(tl: Object, lv: Node, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if id == "fire":
		_buckets(tl as TownLife, lv, "")
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd part_open:385")
	_cry(tl as TownLife, lv, false)


## The card at the burning house; `said`: what has come of his hour.
func _buckets(tl: TownLife, lv: Node, said: String) -> void:
	var zzt := Time.get_ticks_usec()
	var crowd := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd _buckets:391")
	if fire == null or crowd == null or _fire_town < 0:
		tl.put_down()
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd _buckets:394")
	var w: Dictionary = doc()["fire"]
	zzt = LoadTrace.zz(zzt, "town_city.gd _buckets:395")
	var c: Dictionary = w["carry"]
	zzt = LoadTrace.zz(zzt, "town_city.gd _buckets:396")
	var done := int(TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART).get("fire", -1)) == TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd _buckets:397")
	tl.open_part_page(lv, {"bid": "city:fire", "sid": sid_of(crowd.towns[_fire_town]), "kind": "", "name": "", "keeper": ""}, PART,
		{"title": String(w["title"]), "subtitle": String((crowd.towns[_fire_town] as SettlementCrowd.Town).rec.get("name", "")), "body": said if said != "" else String(w["body"]), "facts": [], "show_hints": true,
		"choices": [{"id": PART + ":carry", "text": String(c["label"]), "enabled": not done, "hint": String(w["done"]) if done else String(c["hint"])},
			{"id": "leave", "text": String(w["leave"]), "enabled": true, "hint": ""}]})


func _carry(tl: TownLife, lv: Node, biz: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = (doc()["fire"] as Dictionary)["carry"]
	zzt = LoadTrace.zz(zzt, "town_city.gd _carry:405")
	var rec := TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART)
	zzt = LoadTrace.zz(zzt, "town_city.gd _carry:406")
	if fire == null or int(rec.get("fire", -1)) == TownLife.today(lv):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_city.gd _carry:408")
	rec["fire"] = TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd _carry:409")
	tl._pass_time(lv, int(c["minutes"]))
	zzt = LoadTrace.zz(zzt, "town_city.gd _carry:410")
	var applied := tl.apply_effects(lv, biz, {}, [{"tire": int(c["tire"])}, {"fame": int(c["fame"])}])
	zzt = LoadTrace.zz(zzt, "town_city.gd _carry:411")
	_buckets(tl, lv, String(c["text"]))
	zzt = LoadTrace.zz(zzt, "town_city.gd _carry:412")
	return {"ok": true, "text": String(c["text"]), "applied": applied, "what": "carry"}


func _cry(tl: TownLife, lv: Node, why: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var c := _crier(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd _cry:417")
	if c.is_empty():
		tl.put_down()
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd _cry:420")
	var w: Dictionary = doc()["crier"]
	zzt = LoadTrace.zz(zzt, "town_city.gd _cry:421")
	var crowd := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd _cry:422")
	var v := {"town": String((crowd.towns[int(c["town"])] as SettlementCrowd.Town).rec.get("name", ""))}
	zzt = LoadTrace.zz(zzt, "town_city.gd _cry:423")
	var said := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "town_city.gd _cry:424")
	for n: Dictionary in _news[int(c["town"])]:
		if why:
			var ch: Object = (lv.get(&"session") as Object).get(&"chronicle")
			var chain: Array = ch.call(&"why_events", int(n["event"])) if ch.has_method(&"why_events") else []
			for e: Dictionary in chain.slice(1, 3):
				said.append(ValleyWarCampaign._sentence(DirectiveDesk._body(String(e.get("text", "")), int(e.get("tick", 0)))))
		else:
			said.append(String(n["text"]))
	zzt = LoadTrace.zz(zzt, "town_city.gd _cry:432")
	if why and said.is_empty():
		said.append(String(w["unknown"]))
	zzt = LoadTrace.zz(zzt, "town_city.gd _cry:434")
	var choices: Array = [] if why else [{"id": PART + ":why", "text": String(w["why"]), "enabled": true, "hint": String(w["why_hint"])}]
	zzt = LoadTrace.zz(zzt, "town_city.gd _cry:435")
	choices.append({"id": "leave", "text": String(w["leave"]), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_city.gd _cry:436")
	tl.open_part_page(lv, {"bid": "city:crier", "sid": sid_of(crowd.towns[int(c["town"])]), "kind": "", "name": "", "keeper": ""}, PART,
		{"title": TownModel.fill(String(w["title"]), v), "subtitle": (c["agent"] as SettlementCrowd.Agent).name,
		"body": ("" if why else TownModel.fill(String(w["body"]), v) + "\n\n") + "\n".join(said), "facts": [], "choices": choices, "show_hints": true})


# ------------------------------------------------------------------ a villager on market day

## What `a`, in from a village, says first when he is spoken to; "" for a townsman.
static func guest_line(lv: Node, crowd: SettlementCrowd, a: SettlementCrowd.Agent) -> String:
	var zzt := Time.get_ticks_usec()
	if a == null or not a.r.has("visitor"):
		return ""
	zzt = LoadTrace.zz(zzt, "town_city.gd guest_line:447")
	var goods := ""
	zzt = LoadTrace.zz(zzt, "town_city.gd guest_line:448")
	var s: Object = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "town_city.gd guest_line:449")
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_city.gd guest_line:450")
	for tw: SettlementCrowd.Town in crowd.towns:
		if sf != null and String(tw.rec["id"]) == String(a.r.get("village", "")):
			goods = ", ".join(PackedStringArray((tw.rec.get("goods", []) as Array).slice(0, 2).map(func(g: Variant) -> String: return String(sf.call(&"display_name", StringName(String(g)))).to_lower())))
	zzt = LoadTrace.zz(zzt, "town_city.gd guest_line:453")
	var lines: Array = doc()["guest"]
	zzt = LoadTrace.zz(zzt, "town_city.gd guest_line:454")
	return TownModel.fill(String(lines[posmod(a.eid, lines.size())]), {"village": String(a.r["visitor"]), "goods": goods if goods != "" else String(doc()["guest_plain"])})


# ------------------------------------------------------------------ the bells

## The town's bell in words, where he stands within its walls: as the home valley's (TownRhythm.tick), and like it silent until he
## has used one of the world's houses. The dusk bell speaks of tomorrow's market.
func _bell(tl: TownLife, lv: Node, crowd: SettlementCrowd, at: Vector2) -> void:
	var zzt := Time.get_ticks_usec()
	var now := TownLife.now_min(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:463")
	var was := _last_min
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:464")
	_last_min = now
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:465")
	if was < 0.0 or now < was or floori(now / 60.0) == floori(was / 60.0):
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:467")
	var here: SettlementCrowd.Town = null
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:468")
	for tw: SettlementCrowd.Town in crowd.towns:
		if at.distance_to(tw.rec["pos"]) <= maxf(float(tw.rec.get("reach_m", 0.0)), 40.0) + 20.0 and CityDay.has_day(tw.rec):
			here = tw
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:471")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:472")
	if here == null or s == null or (TownLifeLog.of(s).slot(TownLife._slot(lv))["biz"] as Dictionary).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:474")
	var sid := sid_of(here)
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:475")
	var crises := tl.crises_at(lv, sid)
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:476")
	var town := TownRhythm.with_feast_rules(tl.town_of(lv, sid), _JourneyKnobs.overrides_of(s))
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:477")
	if town.size() < 3:
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:479")
	if _rung.size() > 32:
		_rung.clear()
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:481")
	var ring := TownRhythm.bells_crossed(TownLife._seed(s), town, was, now, crises, _rung)
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:482")
	if ring.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:484")
	var line := String(ring.get("words", ""))
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:485")
	if String(ring["id"]) == "dusk" and market_held(tl, lv, sid, floori(now / 1440.0) + 1):
		var from := villages_words(crowd, sid)
		if from != "":
			line = TownModel.fill(String((doc()["market"] as Dictionary)["eve"]), {"town": String(town.get("name", "")), "villages": from})
	zzt = LoadTrace.zz(zzt, "town_city.gd _bell:489")
	if line != "":
		tl._toast(lv, line)


# ------------------------------------------------------------------ on the cards

static func district_of(lv: Node, tl: TownLife, biz: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	for b: Dictionary in tl.town_of(lv, String(biz.get("sid", ""))).get("buildings", []):
		if String(b.get("id", "")) == String(biz.get("building_id", "")):
			return String(b.get("district", ""))
	zzt = LoadTrace.zz(zzt, "town_city.gd district_of:499")
	return ""


static func _quarter(lv: Node, tl: TownLife, biz: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (String(tl.town_of(lv, String(biz.get("sid", ""))).get("tier", "")) in (CityDay.rules().get("tiers", []) as Array)) or bool(biz.get("visiting", false)):
		return {}
	zzt = LoadTrace.zz(zzt, "town_city.gd _quarter:505")
	return (doc().get("quarters", {}) as Dictionary).get(district_of(lv, tl, biz), {}) as Dictionary


func price_bp(tl: Object, lv: Node, biz: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return int(_quarter(lv, tl as TownLife, biz).get("bp", 0)) if String(biz.get("sid", "")) != TownLife.VALLEY_SID else 0


func extra_body(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_body:514")
	if String(biz.get("sid", "")) == TownLife.VALLEY_SID or t.banned(st) or not t.is_open_now(lv, biz):
		return ""
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_body:516")
	if in_line(t, lv, biz):
		return String((doc()["line"] as Dictionary)["body"])
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_body:518")
	var q := _quarter(lv, t, biz)
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_body:519")
	var said: Array = q.get("high" if t.rank_of(lv) >= int(doc().get("rank_high", 3)) else "low", [])
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_body:520")
	return String(said[posmod(TownLife.today(lv) + int(biz.get("index", 0)), said.size())]) if not said.is_empty() else ""


## Whether people stand in line before this house now.
static func in_line(tl: TownLife, lv: Node, biz: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var q := CityDay._r("queue")
	zzt = LoadTrace.zz(zzt, "town_city.gd in_line:526")
	var h := TownLife.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd in_line:527")
	var town := tl.town_of(lv, String(biz.get("sid", "")))
	zzt = LoadTrace.zz(zzt, "town_city.gd in_line:528")
	if not (String(town.get("tier", "")) in (CityDay.rules().get("tiers", []) as Array)) or h < float(q.get("from", 6)) or h >= float(q.get("until", 10)):
		return false
	zzt = LoadTrace.zz(zzt, "town_city.gd in_line:530")
	if not CityDay._any({"crises": tl.crises_at(lv, String(biz["sid"]))}, q.get("crises", []) as Array):
		return false
	zzt = LoadTrace.zz(zzt, "town_city.gd in_line:532")
	return String(biz["kind"]) == String((q["kinds"] as Array)[0]) and not String(biz["bid"]).get_slice(":", 2).is_valid_int()


## What is to be had in the line: the plain loaf, or what this people bakes in its stead (the cheapest thing to eat).
func _loaf(tl: TownLife, lv: Node, biz: Dictionary, st: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var crises := tl.crises_at(lv, String(biz["sid"]))
	zzt = LoadTrace.zz(zzt, "town_city.gd _loaf:538")
	var r := TownModel.row_of(biz, String((doc()["line"] as Dictionary)["row"]), crises)
	zzt = LoadTrace.zz(zzt, "town_city.gd _loaf:539")
	if r.is_empty():
		for o: Dictionary in TownModel.rows_of(biz, crises):
			if (o.get("use", {}) as Dictionary).has("eat") and (r.is_empty() or int(o["price"]) < int(r["price"])):
				r = o
	zzt = LoadTrace.zz(zzt, "town_city.gd _loaf:543")
	return {} if r.is_empty() else {"row": r, "price": tl.row_price(lv, biz, r, crises, int(st.get("friend", 0)), [])}


func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_choices:548")
	if String(biz.get("sid", "")) == TownLife.VALLEY_SID or t.banned(st) or not t.is_open_now(lv, biz) or not in_line(t, lv, biz):
		return []
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_choices:550")
	var ln: Dictionary = doc()["line"]
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_choices:551")
	var loaf := _loaf(t, lv, biz, st)
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_choices:552")
	if loaf.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_choices:554")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_choices:555")
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_choices:556")
	var purse := TownLife.money_of(s, slot)
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_choices:557")
	var done := int((TownLifeLog.of(s).part(slot, PART).get("line", {}) as Dictionary).get(String(biz["bid"]), -1)) == TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_choices:558")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_choices:559")
	for what: String in ["wait", "treat", "push"]:
		var c: Dictionary = ln[what]
		var cost := int(loaf["price"]) * (int(ln["round"]) if what == "treat" else 1)
		out.append({"id": "%s:%s" % [PART, what], "text": TownModel.fill(String(c["label"]), {"cost": cost, "money": String(TownCatalog.top().get("money_word", ""))}),
			"enabled": not done and purse >= cost, "hint": String(ln["done"]) if done else (String(c["hint"]) if purse >= cost else TownModel.fill(TownCatalog.word("short"), {"price": cost, "money": String(TownCatalog.top().get("money_word", ""))})),
			"harm": what == "push"})
	zzt = LoadTrace.zz(zzt, "town_city.gd extra_choices:565")
	return out


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:570")
	var what := id.get_slice(":", 1)
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:571")
	if what == "carry":
		return _carry(t, lv, biz)
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:573")
	if what == "why":
		_cry(t, lv, true)
		return {"ok": true, "text": "", "what": what}
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:576")
	var st := t.state_of(lv, biz)
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:577")
	if not extra_choices(t, lv, biz, st).any(func(c: Dictionary) -> bool: return String(c["id"]) == id and bool(c["enabled"])):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:579")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:580")
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:581")
	var ln: Dictionary = doc()["line"]
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:582")
	var c2: Dictionary = ln[what]
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:583")
	var loaf := _loaf(t, lv, biz, st)
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:584")
	t.pay(lv, -int(loaf["price"]) * (int(ln["round"]) if what == "treat" else 1))
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:585")
	var effs: Array = TownLife._use_effects((loaf["row"] as Dictionary).get("use", {})) if what != "treat" else []
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:586")
	for k: String in ["friend", "fame"]:
		if c2.has(k):
			effs.append({k: int(c2[k])})
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:589")
	if what == "wait":
		t._pass_time(lv, int(ln["minutes"]))
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:591")
	var applied := t.apply_effects(lv, biz, st, effs)
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:592")
	TownLifeLog.of(s).set_biz(slot, String(biz["bid"]), st)
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:593")
	var rec := TownLifeLog.of(s).part(slot, PART)
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:594")
	if not (rec.get("line", null) is Dictionary):
		rec["line"] = {}
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:596")
	(rec["line"] as Dictionary)[String(biz["bid"])] = TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:597")
	var said: Array = c2["text"]
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:598")
	var text := String(said[posmod(TownLife.today(lv), said.size())])
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:599")
	t.present_main(lv, text)
	zzt = LoadTrace.zz(zzt, "town_city.gd choose:600")
	return {"ok": true, "text": text, "applied": applied, "what": what}


## What a keeper says of the market when he is asked about his town.
func about_more(tl: Object, lv: Node, sid: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_city.gd about_more:606")
	var from := villages_words(SettlementTalk.crowd_of(lv), sid)
	zzt = LoadTrace.zz(zzt, "town_city.gd about_more:607")
	if from == "":
		return []
	zzt = LoadTrace.zz(zzt, "town_city.gd about_more:609")
	var m: Dictionary = doc()["market"]
	zzt = LoadTrace.zz(zzt, "town_city.gd about_more:610")
	var today := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_city.gd about_more:611")
	for n in 7:
		if bool(rhythm_on(t, lv, sid, today + n, []).get("market_day", false)):
			var wh: Dictionary = m["when"]
			return [TownModel.fill(String(m["about"]), {"when": TownModel.fill(String(wh.get(str(n), wh["n"])), {"n": n}), "villages": from})]
	zzt = LoadTrace.zz(zzt, "town_city.gd about_more:615")
	return []
