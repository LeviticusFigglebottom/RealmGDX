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
const WALKERS_SUB := "towns/walkers.json"
const LOOK_S := 0.5
const SEASONS := ["spring", "summer", "autumn", "winter"]
const NEAR_M := 150.0            # beyond the crowd's own LIVE_M: a town has its day before anybody in it is drawn

static var _doc: Dictionary = {}
static var _walk_words: Dictionary = {}

var _wait := 0.0
var _given: Dictionary = {}      # town index -> the key of the day it was given
var _ctx: Dictionary = {}        # town index -> CityDay.context
var _ctx_key := ""
var _asked: Dictionary = {}      # town index -> the hour its news was read
var fire: CityFire = null        # the house in flames, when he is near one
var _fire_town := -1
var _fires: Dictionary = {}      # town index -> the building that burns there
var _news: Dictionary = {}       # town index -> what its crier has (news)
var _law: Dictionary = {}        # town index -> [from, until]: the curfew of the realm that holds it (law_bell)
var _dead: Dictionary = {}       # town index -> whom a village has buried (dead_of)
var _lost: Dictionary = {}       # town index -> [hour, whom nobody can meet] (lost_of)
var _crowd_id := 0
var _walk_day: Dictionary = {}   # town index -> the day its walkers were last asked for while it was far off
var _held: Dictionary = {}       # "town|day|crises" -> whether its market is held (_give_village)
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
		_asked.clear()
		_lost.clear()
		_walk_day.clear()
		_ctx_key = ""
	var at := _where(lv)
	if not at.is_finite():
		return
	if fire != null and is_instance_valid(fire) and (_fire_town >= crowd.towns.size() or not (crowd.towns[_fire_town] as SettlementCrowd.Town).live):
		fire.queue_free()                    # he has ridden away from it
		fire = null
	var day := day_index(TownLife.now_min(lv))
	var ready := crowd.errands_ready()
	var far_given := false                   # one far place a look: a day of the calendar and its context cost a few milliseconds
	for tw: SettlementCrowd.Town in crowd.towns:
		if not tw.live and at.distance_to(tw.rec["pos"]) - float(tw.rec.get("radius", 0.0)) > SettlementCrowd.LIVE_M + NEAR_M:
			if ready and not far_given and int(_walk_day.get(tw.idx, -1)) != day and VillageDay.has_day(tw.rec):      # far off: but who of it is on the road today is to be met there
				_walk_day[tw.idx] = day
				far_given = true
				_give_village(tl, lv, crowd, tw, day)
			continue
		if CityDay.has_day(tw.rec):
			_give(tl, lv, crowd, tw, day)
		else:
			_give_village(tl, lv, crowd, tw, day)
	_bell(tl, lv, crowd, at)
	_curfew(tl, lv, crowd, at)


static func _where(lv: Node) -> Vector2:
	var a: Variant = lv.get(&"player_actor")
	return Vector2((a as Node3D).global_position.x, (a as Node3D).global_position.z) if a is Node3D and is_instance_valid(a) and (a as Node3D).is_inside_tree() else Vector2.INF


## The town's day in which valley minute `m` lies: it turns at turn_h, not at midnight.
static func day_index(m: float) -> int:
	return floori((m - float(CityDay.rules().get("turn_h", 3)) * 60.0) / 1440.0)


## The people of the house `bid` with the hours they keep today, as a cast to ask a door of (SettlementDoors.open_for): on a market day
## a house may stand empty that is not on others. `plain` as it is where the town has no day of its own.
static func household_today(lv: Node, rec: Dictionary, bid: String, plain: Dictionary) -> Dictionary:
	var crowd := SettlementTalk.crowd_of(lv)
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
	return plain


static func sid_of(tw: SettlementCrowd.Town) -> String:
	return "s%d" % int(tw.rec.get("settlement_id", 0))


func _give(tl: TownLife, lv: Node, crowd: SettlementCrowd, tw: SettlementCrowd.Town, day: int) -> void:
	var sid := sid_of(tw)
	var crises := dared(lv, tw, tl.crises_at(lv, sid))
	var plan_key := tl._towns_key_of(lv)
	if plan_key != _ctx_key:
		_ctx_key = plan_key
		_ctx.clear()
		_given.clear()
	var hour := floori(TownLife.now_min(lv) / 60.0)
	if int(_asked.get(tw.idx, -1)) != hour:
		_asked[tw.idx] = hour
		_news[tw.idx] = news(lv, int(tw.rec.get("settlement_id", 0)))
		_law[tw.idx] = law_bell(lv, int(tw.rec.get("settlement_id", 0)))
	var cries: Array = _news[tw.idx]
	var burning := burning_house(lv, tw, crises)
	_see_fire(lv, crowd, tw, burning)
	var lost := lost_of(lv, tw)
	var bell: Array = _law.get(tw.idx, [-1, -1])
	var key := "%d|%s|%s|%s|%s|%s" % [day, ",".join(PackedStringArray(crises)), "cry" if not cries.is_empty() else "", String(burning.get("id", "")), str(lost.keys()), str(bell)]
	if _given.get(tw.idx, "") == key:
		return
	var ctx := {}
	if not _ctx.has(tw.idx):
		_ctx[tw.idx] = CityDay.context(tw.rec, tw.cast, shops_of(tl, lv, sid), crowd.seed_val)
		_ctx[tw.idx]["fronts"] = fronts_of(tl, lv, sid, tw.rec)
		ctx = _ctx[tw.idx]
	_given[tw.idx] = key
	crowd.day_of_town(tw.idx, state(tl, lv, sid, day, crises).merged({"crier": not cries.is_empty(), "fire_at": String(burning.get("id", "")), "lost": lost, "lot": day,
		"law_from": int(bell[0]), "law_until": int(bell[1])}), ctx)


## The crises the people lay their day by: under a truce somebody bought at the siege lines they come out and the stalls are kept, as at home
## (ValleySiegeLook), for the days it holds.
static func dared(lv: Node, tw: SettlementCrowd.Town, crises: Array) -> Array:
	if not crises.has("siege") or not ValleySiege.under_truce(lv.get(&"session"), int(tw.rec.get("settlement_id", 0))):
		return crises
	return crises.filter(func(c: Variant) -> bool: return String(c) != "siege")


## The hours of the curfew that the realm of settlement `sid` keeps by law (RealmLawBook), [-1, -1] for none. RealmLawLife stops the player by it in
## every town with a watch: the town's own people keep it as well.
static func law_bell(lv: Node, sid: int) -> Array:
	var s: Object = lv.get(&"session")
	var b := RealmLawBook.of(s)
	var ch: Variant = s.get(&"chronicle") if s != null else null
	if b == null or sid == 0 or not (ch is Object) or ch == null:
		return [-1, -1]
	for t: Dictionary in (ch as Object).call(&"get_settlements"):
		if int(t.get("id", 0)) == sid and int(t.get("owner", 0)) != 0 and b.stands("curfew", int(t["owner"])):
			return [b.n_of("curfew", "from_hour", int(t["owner"])), b.n_of("curfew", "until_hour", int(t["owner"]))]
	return [-1, -1]


## building id -> kind of business in it, as the town's cards have it.
static func shops_of(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var out := {}
	for t: Dictionary in tl.towns(lv):
		if String((t["town"] as Dictionary)["sid"]) == sid:
			for b: Dictionary in t["businesses"]:
				out[String(b["building_id"])] = String(b["kind"])
	return out


## building id -> {pos, yaw} of the counter, the bench or the anvil that stands before it (TownFronts): who works there works at it.
static func fronts_of(tl: TownLife, lv: Node, sid: String, rec: Dictionary) -> Dictionary:
	var out := {}
	var d := SettlementServices.design_of(lv)
	var t := tl.town_of(lv, sid)
	var bs := TownBoard._houses(tl, lv, sid) if d != null and not t.is_empty() else []
	var house := {}
	for b: Dictionary in bs:
		house[b["bid"]] = String(b["building_id"])
	for x: Dictionary in TownFronts.of_place(d, t, rec, bs) if not bs.is_empty() else []:
		if bool(x["counter"]):
			out[house[x["bid"]]] = {"pos": x["pos"], "yaw": x["yaw"]}
	return out


## The state CityDay lays a town's day by, on day `day` under `crises`.
static func state(tl: TownLife, lv: Node, sid: String, day: int, crises: Array) -> Dictionary:
	var rh := rhythm_on(tl, lv, sid, day, crises)
	return {"market": bool(rh.get("market_day", false)), "rest": bool(rh.get("rest_day", false)), "feast": String(rh.get("feast", "")) != "",
		"curfew_from": int(rh.get("curfew_from", -1)), "curfew_until": int((TownRhythm.doc().get("curfew", {}) as Dictionary).get("until", 6)),
		"crises": crises.duplicate(), "rhythm": {"hours": rh.get("hours", {})}, "season": maxi(0, SEASONS.find(String(rh.get("season", "summer"))))}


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
	if not VillageDay.has_day(tw.rec):
		var lost0 := lost_of(lv, tw)
		var key0 := "%d|%d|%s" % [day, absent.size(), str(lost0.keys())]
		if _given.get(tw.idx, "") != key0:
			_given[tw.idx] = key0
			crowd.day_of_town(tw.idx, {"absent": absent, "light": [] if is_nan(DayLight.today) else [DayLight.rise_h(), DayLight.set_h()], "lost": lost0})
		return
	var sid := sid_of(tw)
	var crises := dared(lv, tw, tl.crises_at(lv, sid))
	var hour := floori(TownLife.now_min(lv) / 60.0)
	if int(_asked.get(tw.idx, -1)) != hour:
		_asked[tw.idx] = hour
		_news[tw.idx] = []
		_dead[tw.idx] = dead_of(lv, int(tw.rec.get("settlement_id", 0)))
	var dead: Array = _dead.get(tw.idx, [])
	var lost := lost_of(lv, tw)
	var ready := crowd.errands_ready()
	var key := "%d|%s|%d|%s|%s|%s" % [day, ready, absent.size(), ",".join(PackedStringArray(crises)), str(dead), str(lost.keys())]
	if _given.get(tw.idx, "") == key:
		return
	_given[tw.idx] = key
	var rh := rhythm_on(tl, lv, sid, day, crises)
	var ctx := {}
	if tw.ctx.is_empty():
		ctx = VillageDay.context(tw.rec, tw.cast, crowd.seed_val, crowd.day_opts(tw))
	crowd.day_of_town(tw.idx, {"absent": absent, "season": maxi(0, SEASONS.find(String(rh.get("season", "summer")))), "feast": String(rh.get("feast", "")) != "",
		"feast_name": String(rh.get("feast_name", "")), "sorrow": not dead.is_empty(), "dead": dead, "lot": day,
		"walkers": crowd.walkers_of(tw.idx, day) if ready else {}, "rest": bool(rh.get("rest_day", false)), "market": bool(rh.get("market_day", false)), "crises": crises.duplicate(), "lost": lost}, ctx)


## Cloud U: somebody was killed, or has a dead one's place (LandDead): everything read once an hour is read again now.
func people_changed() -> void:
	_lost.clear()
	_asked.clear()


## Whom of its people nobody can meet now (LostPeople), read once an hour, and at once when his own family has lost somebody: whoever had died at
## eight stood on the green until nine.
func lost_of(lv: Node, tw: SettlementCrowd.Town) -> Dictionary:
	var hour := floori(TownLife.now_min(lv) / 60.0) * 1000 + ValleyHousehold.deaths % 1000
	if int((_lost.get(tw.idx, [-1]) as Array)[0]) != hour:
		var s: Object = lv.get(&"session")
		var gone := LostPeople.of_cast(s.get(&"chronicle") if s != null else null, tw.cast["residents"])
		var book := LandDead.of(s)                        # cloud U: whoever was killed, until somebody has their place
		if book != null:
			@warning_ignore("integer_division")
			gone.merge(book.gone_of(tw.cast["residents"], TownMemory.tick_of(s) / 1440))
		gone.merge(ValleyHousehold.gone_of(lv, int(tw.rec.get("settlement_id", 0))))      # lane N: his own family's dead
		_lost[tw.idx] = [hour, gone]
	return _lost[tw.idx][1]


## Who of settlement `sid` has died of late (VillageDay "sorrow"), as the Chronicle tells it, the newest first: [{event, text}].
static func dead_of(lv: Node, sid: int) -> Array:
	var out: Array = []
	var s: Object = lv.get(&"session")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	if sid == 0 or not (ch is Object) or ch == null or not (ch as Object).has_method(&"events_since"):
		return out
	var so := VillageDay._r("sorrow")
	var book := LandDead.of(s)
	if book != null:                                  # cloud U: and whom the Chronicle knows nothing of
		out.append_array(book.mourned(sid, int((ch as Object).call(&"get_tick"))).slice(0, 2))
	var now := int((ch as Object).call(&"get_tick"))
	var evs: Array = (ch as Object).call(&"events_since", maxi(0, int((ch as Object).call(&"event_count")) - int(so.get("back", 400))), 0.0, false)
	for i in range(evs.size() - 1, -1, -1):
		var ev: Dictionary = evs[i]
		if now - int(ev.get("tick", 0)) > int(so.get("days", 1)) * 1440 or out.size() >= 2:
			break
		if int(ev.get("place", 0)) == sid and String(DirectiveDesk._event_kind_name(int(ev.get("kind", 0)))) in (so.get("events", []) as Array):
			out.append({"event": int(ev.get("id", 0)), "text": DirectiveDesk._body(String(ev.get("text", "")), int(ev.get("tick", 0)))})
	return ValleyHousehold.mourned_in(lv, sid) + out      # lane N: husband or wife of the player's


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


# ------------------------------------------------------------------ the watch under a curfew

## He is in the street of a town under curfew and one of its watch is close: told to go in, and an hour later fined, once a night.
func _curfew(tl: TownLife, lv: Node, crowd: SettlementCrowd, at: Vector2) -> void:
	var h := TownLife.hour_of(lv)
	var c := CityDay._r("stopped")
	for tw: SettlementCrowd.Town in crowd.towns:
		var from := int(tw.day.get("curfew_from", -1)) if tw.live else -1
		if from < 0 or not CityDay._in(int(h), from, int(tw.day.get("curfew_until", 6))) or at.distance_to(tw.rec["pos"]) > float(tw.rec.get("radius", 0.0)) + 10.0:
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
	if not CityDay._any({"crises": crises}, CityDay._r("fire").get("crises", []) as Array):
		_fires.erase(tw.idx)
		return {}
	if not _fires.has(tw.idx):
		var ch: Object = (lv.get(&"session") as Object).get(&"chronicle")
		var ev := 0
		var evs: Array = ch.call(&"events_since", maxi(0, int(ch.call(&"event_count")) - 2000), 0.0, false) if ch != null and ch.has_method(&"events_since") else []
		for e: Dictionary in evs:
			if int(e.get("place", 0)) == int(tw.rec.get("settlement_id", 0)) and String(DirectiveDesk._event_kind_name(int(e.get("kind", 0)))) == "FireStarted":
				ev = int(e.get("id", 0))
		_fires[tw.idx] = CityFire.house_of(tw.rec, ev)
	return _fires[tw.idx]


## The sight of it, while the town lives.
func _see_fire(lv: Node, crowd: SettlementCrowd, tw: SettlementCrowd.Town, b: Dictionary) -> void:
	if fire != null and not is_instance_valid(fire):
		fire = null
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
	var out: Array = []
	var s: Object = lv.get(&"session")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	if sid == 0 or not (ch is Object) or ch == null or not (ch as Object).has_method(&"events_since"):
		return out
	var c := CityDay._r("crier")
	var now := int((ch as Object).call(&"get_tick"))
	var realm := 0
	for t: Dictionary in (ch as Object).call(&"get_settlements"):
		if int(t.get("id", 0)) == sid:
			realm = int(t.get("owner", 0))
	var evs: Array = (ch as Object).call(&"events_since", maxi(0, int((ch as Object).call(&"event_count")) - int(c.get("back", 600))), 0.0, false)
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
	return out


## The crier of the town he stands in, while he cries: {agent, town index}, {} else.
func _crier(lv: Node) -> Dictionary:
	if _news.is_empty():
		return {}
	var crowd := SettlementTalk.crowd_of(lv)
	if crowd == null:
		return {}
	for ti: int in _news.keys():
		if (_news[ti] as Array).is_empty() or ti >= crowd.towns.size() or not (crowd.towns[ti] as SettlementCrowd.Town).live:
			continue
		var tw: SettlementCrowd.Town = crowd.towns[ti]
		for a: SettlementCrowd.Agent in tw.agents:
			if CityDay.is_crier(a.r, tw.rec) and a.phase == SettlementCrowd.PH_AT and a.place_kind in ["post", "centre"]:
				return {"agent": a, "town": ti}
	return {}


func part_candidates(_tl: Object, lv: Node, pos: Vector3) -> Array:
	if fire != null and is_instance_valid(fire) and _fires.has(_fire_town):
		var d: Vector2 = (_fires[_fire_town] as Dictionary)["door"]
		var reach := float(CityDay._r("fire").get("reach_m", 7.0))
		if d.distance_to(Vector2(pos.x, pos.z)) <= reach:
			return [{"id": "fire", "pos": Vector3(d.x, pos.y, d.y), "reach": reach, "bias_deg": 40.0}]
	var c := _crier(lv)
	if c.is_empty():
		return []
	var at: Vector2 = (c["agent"] as SettlementCrowd.Agent).pos2
	return [{"id": "crier", "pos": Vector3(at.x, pos.y, at.y), "reach": 3.0, "bias_deg": 25.0}] if at.distance_to(Vector2(pos.x, pos.z)) <= 3.0 else []


func part_prompt(_tl: Object, _lv: Node, id: String) -> String:
	return String((doc()["fire" if id == "fire" else "crier"] as Dictionary)["prompt"])


func part_open(tl: Object, lv: Node, id: String) -> void:
	if id == "fire":
		_buckets(tl as TownLife, lv, "")
		return
	_cry(tl as TownLife, lv, false)


## The card at the burning house; `said`: what has come of his hour.
func _buckets(tl: TownLife, lv: Node, said: String) -> void:
	var crowd := SettlementTalk.crowd_of(lv)
	if fire == null or crowd == null or _fire_town < 0:
		tl.put_down()
		return
	var w: Dictionary = doc()["fire"]
	var c: Dictionary = w["carry"]
	var done := int(TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART).get("fire", -1)) == TownLife.today(lv)
	tl.open_part_page(lv, {"bid": "city:fire", "sid": sid_of(crowd.towns[_fire_town]), "kind": "", "name": "", "keeper": ""}, PART,
		{"title": String(w["title"]), "subtitle": String((crowd.towns[_fire_town] as SettlementCrowd.Town).rec.get("name", "")), "body": said if said != "" else String(w["body"]), "facts": [], "show_hints": true,
		"choices": [{"id": PART + ":carry", "text": String(c["label"]), "enabled": not done, "hint": String(w["done"]) if done else String(c["hint"])},
			{"id": "leave", "text": String(w["leave"]), "enabled": true, "hint": ""}]})


func _carry(tl: TownLife, lv: Node, biz: Dictionary) -> Dictionary:
	var c: Dictionary = (doc()["fire"] as Dictionary)["carry"]
	var rec := TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART)
	if fire == null or int(rec.get("fire", -1)) == TownLife.today(lv):
		return {"ok": false, "text": ""}
	rec["fire"] = TownLife.today(lv)
	tl._pass_time(lv, int(c["minutes"]))
	var applied := tl.apply_effects(lv, biz, {}, [{"tire": int(c["tire"])}, {"fame": int(c["fame"])}])
	_buckets(tl, lv, String(c["text"]))
	return {"ok": true, "text": String(c["text"]), "applied": applied, "what": "carry"}


func _cry(tl: TownLife, lv: Node, why: bool) -> void:
	var c := _crier(lv)
	if c.is_empty():
		tl.put_down()
		return
	var w: Dictionary = doc()["crier"]
	var crowd := SettlementTalk.crowd_of(lv)
	var v := {"town": String((crowd.towns[int(c["town"])] as SettlementCrowd.Town).rec.get("name", ""))}
	var said := PackedStringArray()
	for n: Dictionary in _news[int(c["town"])]:
		if why:
			var ch: Object = (lv.get(&"session") as Object).get(&"chronicle")
			var chain: Array = ch.call(&"why_events", int(n["event"])) if ch.has_method(&"why_events") else []
			for e: Dictionary in chain.slice(1, 3):
				said.append(ValleyWarCampaign._sentence(DirectiveDesk._body(String(e.get("text", "")), int(e.get("tick", 0)))))
		else:
			said.append(String(n["text"]))
	if why and said.is_empty():
		said.append(String(w["unknown"]))
	var choices: Array = [] if why else [{"id": PART + ":why", "text": String(w["why"]), "enabled": true, "hint": String(w["why_hint"])}]
	choices.append({"id": "leave", "text": String(w["leave"]), "enabled": true, "hint": ""})
	tl.open_part_page(lv, {"bid": "city:crier", "sid": sid_of(crowd.towns[int(c["town"])]), "kind": "", "name": "", "keeper": ""}, PART,
		{"title": TownModel.fill(String(w["title"]), v), "subtitle": (c["agent"] as SettlementCrowd.Agent).name,
		"body": ("" if why else TownModel.fill(String(w["body"]), v) + "\n\n") + "\n".join(said), "facts": [], "choices": choices, "show_hints": true})


# ------------------------------------------------------------------ a villager on market day

## What one who walks to the next place says of it: where he is met, and why he goes (towns/walkers.json); "" while he is at home.
static func walker_line(lv: Node, crowd: SettlementCrowd, a: SettlementCrowd.Agent) -> String:
	var row: Dictionary = a.town.walks[a.key]
	var there := a.place_kind == "abroad" and a.phase == SettlementCrowd.PH_AT
	if not there and a.phase != SettlementCrowd.PH_WALK:
		return ""
	if _walk_words.is_empty():
		var v: Variant = _ThemeData.load_json(WALKERS_SUB)
		_walk_words = v if v is Dictionary else {}
	var coming := a.place_kind == "home"
	if coming and a.pos2.distance_to(a.town.rec["pos"]) < 60.0:      # among his own houses again
		return ""
	var s: Object = lv.get(&"session") if lv != null else null
	var sf: Object = s.get(&"surfaces") if s != null else null
	var thing := String(sf.call(&"display_name", StringName(String(row["thing"])))).to_lower() if sf != null and String(row["thing"]) != "" else String(doc()["guest_plain"])
	var to := int(row["to"])
	var vm: Variant = s.get(&"valley_map") if s != null else null
	var home_name := String(s.call(&"settlement_name", int((vm as ValleyMap).hub_settlement_id()))) if vm is ValleyMap else ""
	var fill := {"from": String(a.town.rec.get("name", "")), "to": home_name if to < 0 else String((crowd.towns[to] as SettlementCrowd.Town).rec.get("name", "")), "thing": thing}
	var pick := func(l: Array) -> String: return TownModel.fill(String(l[posmod(a.eid, l.size())]), fill)
	return "\"%s %s\"" % [pick.call(_walk_words["moments"]["there" if there else "home" if coming else "out"]), pick.call(_walk_words["why"][String(row["why"])])]


## What `a`, in from a village, says first when he is spoken to; "" for a townsman.
static func guest_line(lv: Node, crowd: SettlementCrowd, a: SettlementCrowd.Agent) -> String:
	if a != null and a.town.walks.has(a.key):
		return walker_line(lv, crowd, a)
	if a == null or not a.r.has("visitor"):
		return ""
	var goods := ""
	var s: Object = lv.get(&"session") if lv != null else null
	var sf: Object = s.get(&"surfaces") if s != null else null
	for tw: SettlementCrowd.Town in crowd.towns:
		if sf != null and String(tw.rec["id"]) == String(a.r.get("village", "")):
			goods = ", ".join(PackedStringArray((tw.rec.get("goods", []) as Array).slice(0, 2).map(func(g: Variant) -> String: return String(sf.call(&"display_name", StringName(String(g)))).to_lower())))
	var lines: Array = doc()["guest"]
	return TownModel.fill(String(lines[posmod(a.eid, lines.size())]), {"village": String(a.r["visitor"]), "goods": goods if goods != "" else String(doc()["guest_plain"])})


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
		if at.distance_to(tw.rec["pos"]) <= maxf(float(tw.rec.get("radius", 0.0)), 40.0) + 20.0 and CityDay.has_day(tw.rec):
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
	if ring.is_empty() or now - float(ring["_m"]) > TownRhythm.BELL_LATE_MIN:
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
	return String(biz["kind"]) == String((q["kinds"] as Array)[0]) and not String(biz["bid"]).get_slice(":", 2).is_valid_int()


## What is to be had in the line: the plain loaf, or what this people bakes in its stead (the cheapest thing to eat).
func _loaf(tl: TownLife, lv: Node, biz: Dictionary, st: Dictionary) -> Dictionary:
	var crises := tl.crises_at(lv, String(biz["sid"]))
	var r := TownModel.row_of(biz, String((doc()["line"] as Dictionary)["row"]), crises)
	if r.is_empty():
		for o: Dictionary in TownModel.rows_of(biz, crises):
			if (o.get("use", {}) as Dictionary).has("eat") and (r.is_empty() or int(o["price"]) < int(r["price"])):
				r = o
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
	if what == "carry":
		return _carry(t, lv, biz)
	if what == "why":
		_cry(t, lv, true)
		return {"ok": true, "text": "", "what": what}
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
