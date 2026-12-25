class_name RoadLife
extends RefCounted
## Cloud U part 1: the ValleyLife provider "roadlife". Everyday traffic on every road the walked world has
## (Belorgard's valley roads; with REALM_REGION=1 the region plan's roads too), drawn from the simulated world and
## met with the interact key.
##
##   the parties     RoadParties (pure: valley time + world state + saved deltas) on the roads near the player,
##                   with the mix from RoadLifeMix (WildWorldRead's facts: war, armies, famine, season, weather,
##                   wealth; the fair and market day; danger travellers reported here) and the Chronicle's own
##                   caravans and armies at their true distance from the market cross (RoadParties.chronicle_on_road).
##   bodies          RoadLifeView: crowd rigs and animals only near the player, never popping in or out in view.
##   interact        "[E] Talk to <name>, <kind> bound for <place>": the card (greet, ask for news, ask the way, see
##                   the wares of a pedlar or a caravan, share food, threaten, farewell). News comes from the
##                   "rumours" provider's tell(lv, teller) when it is there (cloud U part 4), else from this lane's
##                   own lines. Trade goes through the one purse (ValleySurfaces credit_coin / credit_goods, as the
##                   road encounters do). A party stops while it is talked to, steps aside, camps at night, shelters
##                   in rain, and flees from danger near it (a road encounter of the outlaws, the beasts or the dead):
##                   the flight is a saved delta, the danger thins that road until it fades, and the "rumours"
##                   provider hears of it (hear_event).
##   memory          RoadLifeLog (GameSession subsystem `road_life`, PLYR, per slot): who the slot met, what it did
##                   (helped, threatened, bought), where travellers fled.
## Offers parties_near(lv, pos, radius_m) and danger_on_road(lv, pos) to the other parts (docs/cloud/u/PLAN.md).
## Per player slot (lv.local_slot). Randomness only through RealmRng (in RoadParties).

const _JourneyKnobs := preload("res://core/journey_knobs.gd")

const PROVIDER := "roadlife"
const ID_PREFIX := "roadlife:"
## How often the parties near the player are worked out again (real seconds); between, they walk on by their speed.
const TICK_S := 0.25
## How often the world's facts and the Chronicle's parties are read again (real seconds).
const FACTS_S := 8.0
## Roads further than this beyond the draw ring are not worked out at all.
const ROAD_MARGIN_M := 40.0
## A party that was threatened by the player runs from him on sight within this many metres.
const SHY_M := 14.0

var last_outcome: Dictionary = {}
var last_card: Dictionary = {}       # what the card last showed (title, body, choices)
var view: RoadLifeView = null
var visuals := true

var _aside: Dictionary = {}          # sid -> the real second until which it walks further to its right
var _place_plan: Array = []       # ValleyPlaces.plan_list the grounds below were worked out from
var _place_grounds: Array = []
var _roads: Dictionary = {}          # id -> road record (RoadParties fields + pts, cum, bearing)
var _roads_for := ""                 # the world and town the roads were built for
var _near: Array = []                # the parties near the player: RoadParties records + pos, yaw, vel
var _t_acc := TICK_S
var _real_t := 0.0
var _facts: Dictionary = {}
var _facts_t := -INF
var _chron: Dictionary = {}          # road id -> [chronicle party records]
var _pauses: Array = []              # rain spells [[t0, t1]] seen this run (valley minutes)
var _rain_open := -1.0
var _rain_now := false
var _hard_now := false               # cloud WE: weather nobody walks in who need not (WeatherActs.shelter)
var _halts: Dictionary = {}          # sid -> minutes stopped; sid + ":now" -> true while stopped
var _fled_enc: Dictionary = {}       # encounter id -> true (one flight per encounter)
var _card: InteractionCardPresenter = null
var _card_slot := -1
var _talk: Dictionary = {}           # the party on the card
var _talk_mode := ""
var held_sid := ""                    # lane N waking: the party standing over a sleeper stops while he answers it
var _no_card := false                # answer(): the words come back, this lane's own card stays shut
var _home_vox := Vector2.ZERO
var _home_sid := 0
var _names_by_sid: Dictionary = {}
var _net: Dictionary = {}            # the country's roads as a net (RoadRoutes.graph); {} without the open country
var _under_way: Dictionary = {}      # chronicle id -> its record on each road of its way
var _world_names: Dictionary = {}    # WildWorldRead's words: realm, enemy, place, home


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "road_life.gd interact_candidates:78")
	var reach := float(_talk_doc().get("reach_m", 4.0))
	# A road encounter waiting right here (cloud Y) keeps the interact key: the travellers step back from it.
	zzt = LoadTrace.zz(zzt, "road_life.gd interact_candidates:80")
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd interact_candidates:81")
	var wild: Object = vl.provider("wild") if vl != null else null
	zzt = LoadTrace.zz(zzt, "road_life.gd interact_candidates:82")
	if wild != null and wild.has_method(&"live_of"):
		var e: Dictionary = wild.call(&"live_of", _slot(lv))
		if not e.is_empty() and String(e.get("state", "")) == "waiting" and Vector2((e["pos"] as Vector3).x - pos.x, (e["pos"] as Vector3).z - pos.z).length() < 8.0:
			return out
	zzt = LoadTrace.zz(zzt, "road_life.gd interact_candidates:86")
	for p: Dictionary in _near:
		if String(p.get("state", "")) == "flee":
			continue
		var bp := _body_pos(p)
		if Vector2(bp.x - pos.x, bp.z - pos.z).length() <= reach + 0.5:
			out.append({"id": ID_PREFIX + String(p["sid"]), "pos": bp, "reach": reach, "fixed": false})
	zzt = LoadTrace.zz(zzt, "road_life.gd interact_candidates:92")
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var p := _party_by_target(t)
	zzt = LoadTrace.zz(zzt, "road_life.gd interact_prompt:97")
	if p.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "road_life.gd interact_prompt:99")
	var td := _talk_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd interact_prompt:100")
	var key := "prompt"
	zzt = LoadTrace.zz(zzt, "road_life.gd interact_prompt:101")
	match String(p.get("state", "")):
		"camp": key = "prompt_camp"
		"shelter": key = "prompt_shelter"
	zzt = LoadTrace.zz(zzt, "road_life.gd interact_prompt:104")
	return fill(String(td.get(key, "")), vars_of(p))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var p := _party_by_target(t)
	zzt = LoadTrace.zz(zzt, "road_life.gd use_interact_target:109")
	if p.is_empty() or String(p.get("state", "")) == "flee":
		return false
	zzt = LoadTrace.zz(zzt, "road_life.gd use_interact_target:111")
	open_card(lv, p)
	zzt = LoadTrace.zz(zzt, "road_life.gd use_interact_target:112")
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:117")
	var pa: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:118")
	if s == null or not (pa is Node3D) or not is_instance_valid(pa):
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:120")
	_real_t += dt
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:121")
	var pos: Vector3 = (pa as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:122")
	var T := now_min(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:123")
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:124")
	if ai is AiDirector and is_instance_valid(ai) and (ai as AiDirector).clock != null:
		RoadLifeMix.set_time_scale((ai as AiDirector).clock.time_scale)      # a walk is a walk at every day length
	# Between full ticks the parties walk on by their own speed (the model is worked out four times a second).
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:127")
	for p: Dictionary in _near:
		var vel: Vector3 = p.get("vel", Vector3.ZERO)
		if vel != Vector3.ZERO:
			p["pos"] = (p["pos"] as Vector3) + vel * dt
	# A party stopped by the player (on the card, or the player standing in its way) loses those minutes.
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:132")
	var mins := dt * RoadLifeMix.time_scale() / 60.0
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:133")
	var halt_m := float(_talk_doc().get("halt_m", 3.0))
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:134")
	for p: Dictionary in _near:
		var sid := String(p["sid"])
		var talking := (not _talk.is_empty() and String(_talk.get("sid", "")) == sid and _card_open()) or (held_sid != "" and sid == held_sid)
		var bp := _body_pos(p)
		var way := _in_its_way(p, bp, pos) if String(p.get("state", "")) == "moving" else Vector2(-1.0, 0.0)
		var blocked := way.x >= 0.0 and way.x < halt_m and absf(way.y) < float(_talk_doc().get("halt_side_m", 1.2))
		if way.x >= 0.0 and way.x < float(_talk_doc().get("aside_from_m", 14.0)) and absf(way.y) < 2.5:
			_aside[sid] = _real_t + 2.0                # somebody comes towards it: it keeps to its right until he is by
		if talking or blocked:
			_halts[sid] = float(_halts.get(sid, 0.0)) + mins
			_halts[sid + ":now"] = true
		else:
			_halts.erase(sid + ":now")
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:147")
	_t_acc += dt
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:148")
	if _t_acc >= TICK_S:
		_t_acc = 0.0
		if _real_t - _facts_t >= FACTS_S:
			_facts_t = _real_t
			_read_world(lv, pos, T)
		_near = parties_near(lv, pos, float(_view_doc().get("drop_ring_m", 190.0)) + 10.0)
		_dangers(lv, pos, T)
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:155")
	_ensure_view(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd on_valley_tick:156")
	if view != null:
		var fwd := _look_fwd(lv)
		var dark := WildWorldRead.NIGHT_FROM_H <= hour_of(lv) or hour_of(lv) < WildWorldRead.NIGHT_TO_H
		for p: Dictionary in _near:
			p["night"] = dark
		view.update(dt, _near, pos, fwd)


# ------------------------------------------------------------------ the parties (contract for the other parts)

## The parties within `radius_m` of `pos`: [{id, sid, kind, pos, from, to, state, road, s, heading, people, names,
## ...}] (RoadParties records with their place in the world).
## `at`: the valley minute asked for (now by default): the model answers for later tonight as it does for now (lane N waking).
func parties_near(lv: Node, pos: Vector3, radius_m: float, at := -INF) -> Array:
	var zzt := Time.get_ticks_usec()
	_ensure_roads(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd parties_near:171")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "road_life.gd parties_near:172")
	var d := RoadLifeMix.doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd parties_near:173")
	var p2 := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "road_life.gd parties_near:174")
	var ids: Array = _roads.keys()
	zzt = LoadTrace.zz(zzt, "road_life.gd parties_near:175")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "road_life.gd parties_near:176")
	for id: String in ids:
		var r: Dictionary = _roads[id]
		var bb: Rect2 = r["bbox"]
		if not bb.grow(radius_m).has_point(p2):
			continue
		for p_v: Variant in RoadParties.parties_on(d, r, ctx_for(lv, r, at)):
			var p: Dictionary = p_v
			_world_place(lv, r, p)
			var pp: Vector3 = p["pos"]
			if Vector2(pp.x - pos.x, pp.z - pos.z).length() <= radius_m:
				out.append(p)
	zzt = LoadTrace.zz(zzt, "road_life.gd parties_near:187")
	return out


## Danger on the road nearest `pos` (0..1) from what travellers fled there lately.
func danger_on_road(lv: Node, pos: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	_ensure_roads(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd danger_on_road:193")
	var best := ""
	zzt = LoadTrace.zz(zzt, "road_life.gd danger_on_road:194")
	var bd := 25.0
	zzt = LoadTrace.zz(zzt, "road_life.gd danger_on_road:195")
	for id: String in _roads.keys():
		var dd := _dist_to_road(_roads[id], Vector2(pos.x, pos.z))
		if dd < bd:
			bd = dd
			best = id
	zzt = LoadTrace.zz(zzt, "road_life.gd danger_on_road:200")
	if best == "":
		return 0.0
	zzt = LoadTrace.zz(zzt, "road_life.gd danger_on_road:202")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd danger_on_road:203")
	return RoadParties.danger_at(RoadLifeMix.doc(), RoadLifeLog.of(s).danger_reports(_slot(lv), best), now_min(lv))


## The model's inputs for one road now.
func ctx_for(lv: Node, r: Dictionary, at := -INF) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd ctx_for:209")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd ctx_for:210")
	var log := RoadLifeLog.of(s)
	zzt = LoadTrace.zz(zzt, "road_life.gd ctx_for:211")
	var T := at if at > -INF else now_min(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd ctx_for:212")
	var fled: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life.gd ctx_for:213")
	var fl: Dictionary = log.slot(slot)["fled"]
	zzt = LoadTrace.zz(zzt, "road_life.gd ctx_for:214")
	for sid: String in fl.keys():
		if String((fl[sid] as Dictionary).get("road", "")) == String(r["id"]):
			fled[sid] = fl[sid]
	zzt = LoadTrace.zz(zzt, "road_life.gd ctx_for:217")
	var pauses := _pauses.duplicate()
	zzt = LoadTrace.zz(zzt, "road_life.gd ctx_for:218")
	if _rain_open >= 0.0:
		pauses.append([_rain_open, INF, _hard_now])
	zzt = LoadTrace.zz(zzt, "road_life.gd ctx_for:220")
	var clk := _clock(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd ctx_for:221")
	return {"seed": _seed(s), "T": T, "knob": knob_of(s), "facts": _facts, "market_every": clk.market_day_every if clk != null else 7,
		"market_offset": clk.market_day_offset if clk != null else 6, "danger": log.danger_reports(slot, String(r["id"])),
		"pauses": pauses, "rain_now": _rain_now, "hard_now": _hard_now, "halts": _halts, "fled": fled, "chronicle": _chron.get(String(r["id"]), [])}


func roads(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_ensure_roads(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd roads:228")
	return _roads


func near() -> Array:
	var zzt := Time.get_ticks_usec()
	return _near


func party(sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for p: Dictionary in _near:
		if String(p["sid"]) == sid:
			return p
	zzt = LoadTrace.zz(zzt, "road_life.gd party:239")
	return {}


## Sets the world's facts directly (tests): skips the next reads for `hold_s` real seconds.
func set_facts(f: Dictionary, hold_s := 3600.0) -> void:
	var zzt := Time.get_ticks_usec()
	_facts = f.duplicate()
	zzt = LoadTrace.zz(zzt, "road_life.gd set_facts:245")
	_facts_t = _real_t + hold_s - FACTS_S


## Cloud WE: what the weather asks of whoever is on the road (WeatherActs.shelter: &"", &"wet", &"hard") from valley
## minute `t`. In the wet those kinds that shelter stand at the verge; in hard weather all but the watch and the couriers.
func set_sky(asks: StringName, t: float) -> void:
	var zzt := Time.get_ticks_usec()
	if (asks == &"hard") != _hard_now:
		set_rain(false, t)                 # a spell of its own: who waited in it is not who waits in the other
	zzt = LoadTrace.zz(zzt, "road_life.gd set_sky:253")
	_hard_now = asks == &"hard"
	zzt = LoadTrace.zz(zzt, "road_life.gd set_sky:254")
	set_rain(asks != &"", t)


## Rain starts or stops at valley minute `t` (set_sky does this; tests may too).
func set_rain(on: bool, t: float) -> void:
	var zzt := Time.get_ticks_usec()
	if on and _rain_open < 0.0:
		_rain_open = t
	elif not on and _rain_open >= 0.0:
		_pauses.append([_rain_open, t, _hard_now])
		if _pauses.size() > 8:
			_pauses = _pauses.slice(_pauses.size() - 8)
		_rain_open = -1.0
	zzt = LoadTrace.zz(zzt, "road_life.gd set_rain:266")
	_rain_now = on


# ------------------------------------------------------------------ the world

func _read_world(lv: Node, pos: Vector3, T: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_world:273")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_world:274")
	var read := WildWorldRead.read(s, slot, {"on_road": true, "klass": "arterial"}, {"hour": hour_of(lv), "now_min": T}, {}, WildEncounterDirector.doc())
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_world:275")
	_facts = (read.get("facts", {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_world:276")
	_world_names = ((read.get("ctx", {}) as Dictionary).get("names", {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_world:277")
	set_sky(WeatherActs.shelter(s), T)
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_world:278")
	_read_chronicle(lv, T)


func _read_chronicle(lv: Node, T: float) -> void:
	var zzt := Time.get_ticks_usec()
	_chron.clear()
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:283")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:284")
	var ch: Object = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:285")
	if ch == null or not ch.has_method(&"get_settlements"):
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:287")
	_home_sid = _town_sid(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:288")
	var names: Dictionary = {0: String(_places_doc().get("fallback_settlement_words", ""))}
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:289")
	for st_v: Variant in ch.call(&"get_settlements"):
		if st_v is Dictionary:
			var st: Dictionary = st_v
			names[int(st["id"])] = String(st.get("name", ""))
			if int(st["id"]) == _home_sid:
				_home_vox = Vector2(float(st.get("x", 0)), float(st.get("z", 0)))
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:295")
	if s.has_method(&"settlement_name"):
		names[_home_sid] = String(s.call(&"settlement_name", _home_sid))
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:297")
	_names_by_sid = names
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:298")
	var cps: Array = []
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:299")
	var view_v: Variant = ch.call(&"view") if ch.has_method(&"view") else null
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:300")
	if view_v is Object and (view_v as Object).has_method(&"get_active_caravans"):
		for c: Variant in (view_v as Object).call(&"get_active_caravans"):
			if c is Dictionary and (int((c as Dictionary).get("origin", 0)) == _home_sid or int((c as Dictionary).get("destination", 0)) == _home_sid):
				var cd: Dictionary = (c as Dictionary).duplicate()
				cd["kind"] = "caravan"
				cps.append(cd)
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:306")
	if ch.has_method(&"get_parties"):
		for p_v: Variant in ch.call(&"get_parties"):
			if p_v is Dictionary and String((p_v as Dictionary).get("kind", "")) == "army":
				cps.append(p_v)
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:310")
	var bound := _bound_caravans(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:311")
	var d := RoadLifeMix.doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:312")
	if not _net.is_empty():
		_country_parties(ch, view_v as Object, bound, names, T)
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd _read_chronicle:315")
	for id: String in _roads.keys():
		var r: Dictionary = _roads[id]
		if bool(r.get("region", false)) and not bool(r.get("from_hub", false)):
			continue                                 # only roads that leave the market cross measure from it
		var list: Array = []
		for cp: Dictionary in cps:
			if bound.has(int(cp.get("id", 0))):
				continue                             # already the cart RoadTraffic draws (ValleyCaravanParties)
			var rec := RoadParties.chronicle_on_road(d, r, cp, _home_vox, _home_sid, T, names)
			if not rec.is_empty():
				list.append(rec)
		if not list.is_empty():
			_chron[id] = list


## With the country open: every caravan and host of the Chronicle that travels this country's roads, on its own way (RoadRoutes).
## One within sight of the player walks on by its own legs from where it was seen, whatever the Chronicle says of its place
## since, to the end of its way; it is set right again once he has lost sight of it.
func _country_parties(ch: Object, vw: Object, bound: Dictionary, names: Dictionary, T: float) -> void:
	var zzt := Time.get_ticks_usec()
	var d := RoadLifeMix.doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:335")
	var seen := {}
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:336")
	for p: Dictionary in _near:
		if bool(p.get("chronicle", false)):
			seen[int(p.get("chronicle_id", 0))] = true
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:339")
	var vox := {}
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:340")
	for st_v: Variant in ch.call(&"get_settlements"):
		if st_v is Dictionary:
			vox[int((st_v as Dictionary)["id"])] = Vector2(float((st_v as Dictionary).get("x", 0)), float((st_v as Dictionary).get("z", 0)))
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:343")
	var cps: Array = []
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:344")
	if vw != null and vw.has_method(&"get_active_caravans"):
		for c: Variant in vw.call(&"get_active_caravans"):
			if c is Dictionary:
				var cd: Dictionary = (c as Dictionary).duplicate()
				cd["kind"] = "caravan"
				cps.append(cd)
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:350")
	if ch.has_method(&"get_parties"):
		for p_v: Variant in ch.call(&"get_parties"):
			if p_v is Dictionary and String((p_v as Dictionary).get("kind", "")) == "army":
				cps.append(p_v)
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:354")
	var kept := {}
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:355")
	for id: int in seen:
		if _under_way.has(id):
			kept[id] = _under_way[id]
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:358")
	for cp: Dictionary in cps:
		var id := int(cp.get("id", 0))
		if kept.has(id) or bound.has(id):
			continue
		var rt := RoadRoutes.route(_net, cp, vox)
		if rt.is_empty():
			continue
		var rec := RoadParties.chronicle_rec(d, cp, T, names)
		if not rec.is_empty():
			_halts.erase(rec["sid"])                 # set down anew: what it was held up by before is in the Chronicle's place for it
			rec["load"] = load_words(cp.get("cargo_manifest", {}))
			kept[id] = RoadRoutes.on_roads(rt, rec)
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:370")
	_under_way = kept
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:371")
	var ids: Array = kept.keys()
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:372")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "road_life.gd _country_parties:373")
	for id: int in ids:
		for rec: Dictionary in kept[id]:
			if not _chron.has(rec["road"]):
				_chron[rec["road"]] = []
			(_chron[rec["road"]] as Array).append(rec)


## What a caravan carries, the most of it first: "grain, cloth and salt"; "" when it goes empty.
static func load_words(man: Variant) -> String:
	var zzt := Time.get_ticks_usec()
	if not (man is Dictionary):
		return ""
	zzt = LoadTrace.zz(zzt, "road_life.gd load_words:384")
	var ks: Array = (man as Dictionary).keys().filter(func(k: Variant) -> bool: return float(man[k]) > 0.0)
	zzt = LoadTrace.zz(zzt, "road_life.gd load_words:385")
	ks.sort_custom(func(a: Variant, b: Variant) -> bool: return float(man[a]) > float(man[b]) or (float(man[a]) == float(man[b]) and String(a) < String(b)))
	zzt = LoadTrace.zz(zzt, "road_life.gd load_words:386")
	var gw: Dictionary = RoadLifeMix.doc().get("load_words", {})
	zzt = LoadTrace.zz(zzt, "road_life.gd load_words:387")
	var w: Array = ks.slice(0, 3).map(func(k: Variant) -> String: return String(gw.get(String(k), String(k).replace("_", " "))))
	zzt = LoadTrace.zz(zzt, "road_life.gd load_words:388")
	return "" if w.is_empty() else (String(w[0]) if w.size() == 1 else ", ".join(w.slice(0, -1)) + " and " + String(w[-1]))


## The country's roads as a net (RoadRoutes.graph), {} without the open country; and its plan.
func net() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _net


static func plan_of(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "road_life.gd plan_of:398")
	var reg: Variant = (w as Object).get(&"region") if w is Object and w != null else null
	zzt = LoadTrace.zz(zzt, "road_life.gd plan_of:399")
	if reg is Object and is_instance_valid(reg) and (reg as Object).get(&"design") is RegionDesign:
		return ((reg as Object).get(&"design") as RegionDesign).plan
	zzt = LoadTrace.zz(zzt, "road_life.gd plan_of:401")
	return {}


## Every Chronicle party on this country's ways now: {chronicle id: [its record on each road]} (tests, the map).
func under_way() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _under_way


func _bound_caravans(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life.gd _bound_caravans:411")
	var eco := ValleyEconomyBinding.of(lv) if lv is LivingValley else null
	zzt = LoadTrace.zz(zzt, "road_life.gd _bound_caravans:412")
	var cv: Variant = eco.caravans if eco != null else null
	zzt = LoadTrace.zz(zzt, "road_life.gd _bound_caravans:413")
	if cv is Object and cv != null and (cv as Object).has_method(&"parties"):
		for p_v: Variant in (cv as Object).call(&"parties"):
			out[int((p_v as Dictionary).get("caravan_id", 0))] = true
	zzt = LoadTrace.zz(zzt, "road_life.gd _bound_caravans:416")
	out.erase(0)
	zzt = LoadTrace.zz(zzt, "road_life.gd _bound_caravans:417")
	return out


## Travellers flee from danger near them: a road encounter of the outlaws, beasts or the dead (the "wild" provider's
## live encounter), and from a player who threatened them before.
func _dangers(lv: Node, pos: Vector3, T: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd _dangers:424")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _dangers:425")
	var log := RoadLifeLog.of(s)
	zzt = LoadTrace.zz(zzt, "road_life.gd _dangers:426")
	var td := _talk_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd _dangers:427")
	log.prune(slot, T, 1440.0)
	zzt = LoadTrace.zz(zzt, "road_life.gd _dangers:428")
	var src: Array = []        # [pos, what, key]
	zzt = LoadTrace.zz(zzt, "road_life.gd _dangers:429")
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _dangers:430")
	var wild: Object = vl.provider("wild") if vl != null else null
	zzt = LoadTrace.zz(zzt, "road_life.gd _dangers:431")
	if wild != null and wild.has_method(&"live_of"):
		var e: Dictionary = wild.call(&"live_of", slot)
		if not e.is_empty() and String(e.get("kind", "")) in (td.get("flee_from", []) as Array) and String(e.get("state", "")) in ["waiting", "fighting"]:
			src.append([e["pos"], String(e["kind"]), "wild:%d" % int(e.get("id", 0))])
	zzt = LoadTrace.zz(zzt, "road_life.gd _dangers:435")
	var we := WeWeatherLife.on(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _dangers:436")
	var sight := we.eyes() if we != null else 1.0        # cloud WE: fog, rain and the dark: they see him, and the danger, later
	zzt = LoadTrace.zz(zzt, "road_life.gd _dangers:437")
	var radius := float(td.get("flee_radius_m", 70.0)) * sight
	zzt = LoadTrace.zz(zzt, "road_life.gd _dangers:438")
	for p: Dictionary in _near:
		if String(p.get("state", "")) == "flee":
			continue
		var pp: Vector3 = p["pos"]
		var mem := log.memory_of(slot, String(p["sid"]))
		if bool(mem.get("harmed", false)) and Vector2(pp.x - pos.x, pp.z - pos.z).length() < SHY_M * sight:
			flee(lv, p, T, "player", "")
			continue
		for sv: Array in src:
			var dp: Vector3 = sv[0]
			if Vector2(pp.x - dp.x, pp.z - dp.z).length() <= radius:
				flee(lv, p, T, String(sv[1]), String(sv[2]))
				break


## Party `p` runs back the way it came. `what` is the danger; `key` (once per danger) reports it: the road thins,
## a toast, and the rumours hear of it.
func flee(lv: Node, p: Dictionary, T: float, what: String, key: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:457")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:458")
	var log := RoadLifeLog.of(s)
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:459")
	var td := _talk_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:460")
	log.set_fled(slot, String(p["sid"]), {"road": String(p["road"]), "t": T, "s": float(p["s"]), "heading": -float(p.get("heading", 1.0))})
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:461")
	p["state"] = "flee"
	# `p` may be the record a card was opened on: the list is made anew four times a second, and the party in it flees too.
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:463")
	for q: Dictionary in _near:
		if String(q["sid"]) == String(p["sid"]):
			q["state"] = "flee"
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:466")
	if key == "" or _fled_enc.has(key):
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:468")
	_fled_enc[key] = true
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:469")
	var pp: Vector3 = p["pos"]
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:470")
	log.add_danger(slot, {"road": String(p["road"]), "s": float(p["s"]), "x": pp.x, "z": pp.z, "t": T, "level": float(td.get("danger_level", 1.0)),
		"what": what}, int(td.get("danger_cap", 24)))
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:472")
	var v := vars_of(p)
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:473")
	v["what"] = String((td.get("danger_words", {}) as Dictionary).get(what, "danger"))     # words, not the encounter's id
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:474")
	ValleyFirstHour.tell(lv, fill(String(td.get("toast_fled", "")), v), "road")   # the road's talk: paced
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:475")
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:476")
	var rum: Object = vl.provider("rumours") if vl != null else null
	zzt = LoadTrace.zz(zzt, "road_life.gd flee:477")
	if rum != null and rum.has_method(&"hear_event"):
		rum.call(&"hear_event", lv, {"kind": "travellers_fled", "pos": pp, "what": what, "road": String(p["road"]), "road_words": v.get("road", ""),
			"source": PROVIDER, "t": T})


# ------------------------------------------------------------------ roads

func _ensure_roads(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_roads:486")
	var wid := "%d:%d" % [w.get_instance_id(), _town_sid(lv)] if w != null else ""
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_roads:487")
	if wid == _roads_for and not _roads.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_roads:489")
	RoadParties.forget()                             # another world, a load, a new journey: who set out is drawn anew
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_roads:490")
	_roads_for = wid
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_roads:491")
	_roads = build_roads(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_roads:492")
	_net = {}
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_roads:493")
	_under_way = {}
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_roads:494")
	var plan := plan_of(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_roads:495")
	if not plan.is_empty():
		_net = RoadRoutes.graph(_roads, plan)
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_roads:497")
	_facts_t = -INF                                  # another town's roads: the Chronicle's parties are read anew


## The town this ground was built as (ValleyWorld.settlement_id): the end the valley's roads start from. With the
## region on that is always Belorgard, wherever in the country the player stands; the session's active settlement is not.
static func _town_sid(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "road_life.gd _town_sid:504")
	var sid := int(w.get(&"settlement_id")) if w != null and w.get(&"settlement_id") != null else 0
	zzt = LoadTrace.zz(zzt, "road_life.gd _town_sid:505")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd _town_sid:506")
	return sid if sid != 0 or s == null else int(s.get(&"active_settlement_id"))


## Every road the walked world has: Belorgard's (the windows RoadTraffic walks, so its keep-outs hold) and, with the
## region on, the region plan's roads named from their nodes.
func build_roads(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:513")
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:514")
	if w == null:
		return out
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:516")
	var pd := _places_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:517")
	var vr: Dictionary = pd.get("valley_roads", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:518")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:519")
	var home := String(s.call(&"settlement_name", _town_sid(lv))) if s != null and s.has_method(&"settlement_name") else String(pd.get("inner_words", ""))
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:520")
	var tr_roads: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:521")
	var ad: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:522")
	if ad is Object and ad != null and is_instance_valid(ad):
		var tr: Variant = (ad as Object).get(&"traffic")
		if tr is Object and tr != null and is_instance_valid(tr):
			tr_roads = (tr as Object).get(&"roads")
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:526")
	var ls: Object = w.get(&"landscape")
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:527")
	var spl: Dictionary = (ls.get(&"road_splines") as Dictionary) if ls != null else {}
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:528")
	var classes: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:529")
	for r_v: Variant in (AiData.load_doc("road_traffic").get("roads", []) as Array):
		classes[String((r_v as Dictionary)["id"])] = String((r_v as Dictionary)["class"])
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:531")
	for id: String in vr.keys():
		var pts: PackedVector2Array = spl.get(id, PackedVector2Array())
		if tr_roads.has(id):
			pts = (tr_roads[id] as Dictionary)["pts"]
		if pts.size() < 2:
			continue
		var rec := _road_rec(id, pts, String(classes.get(id, "lane")))
		if tr_roads.has(id):
			rec["s0"] = float((tr_roads[id] as Dictionary).get("s0", rec["s0"]))
			rec["s1"] = float((tr_roads[id] as Dictionary).get("s1", rec["s1"]))
		rec["inner_words"] = home if (pts[0] as Vector2).length() < 1.0 else String(pd.get("junction_words", ""))
		rec["outer"] = _valley_outer(lv, rec, (vr[id] as Dictionary).get("outer", []) as Array)
		var tags: Array = []
		for o: Dictionary in rec["outer"]:
			tags.append(String(o["tag"]))
		rec["tags"] = tags
		out[id] = rec
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:548")
	_region_roads(lv, w, out, home)
	zzt = LoadTrace.zz(zzt, "road_life.gd build_roads:549")
	return out


func _road_rec(id: String, pts: PackedVector2Array, klass: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cum := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "road_life.gd _road_rec:554")
	cum.resize(pts.size())
	zzt = LoadTrace.zz(zzt, "road_life.gd _road_rec:555")
	cum[0] = 0.0
	zzt = LoadTrace.zz(zzt, "road_life.gd _road_rec:556")
	var bb := Rect2(pts[0], Vector2.ZERO)
	zzt = LoadTrace.zz(zzt, "road_life.gd _road_rec:557")
	for i in range(1, pts.size()):
		cum[i] = cum[i - 1] + pts[i].distance_to(pts[i - 1])
		bb = bb.expand(pts[i])
	zzt = LoadTrace.zz(zzt, "road_life.gd _road_rec:560")
	var total := cum[cum.size() - 1]
	zzt = LoadTrace.zz(zzt, "road_life.gd _road_rec:561")
	var s0 := 30.0 if pts[0].length() < 1.0 else 6.0
	zzt = LoadTrace.zz(zzt, "road_life.gd _road_rec:562")
	return {"id": id, "key": RoadParties.road_key(id), "klass": klass, "len": total, "s0": minf(s0, total * 0.2), "s1": total - 8.0,
		"pts": pts, "cum": cum, "bbox": bb, "bearing": (pts[pts.size() - 1] - pts[0]).normalized(), "region": false, "from_hub": pts[0].length() < 1.0}


## A valley road's places past its outer end: a valley-map hamlet at its real distance, a landmark, or the
## Chronicle settlement whose bearing matches the road's.
func _valley_outer(lv: Node, rec: Dictionary, spec: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "road_life.gd _valley_outer:570")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd _valley_outer:571")
	var pts: PackedVector2Array = rec["pts"]
	zzt = LoadTrace.zz(zzt, "road_life.gd _valley_outer:572")
	var end := pts[pts.size() - 1]
	zzt = LoadTrace.zz(zzt, "road_life.gd _valley_outer:573")
	var L := float(rec["len"])
	zzt = LoadTrace.zz(zzt, "road_life.gd _valley_outer:574")
	for o_v: Variant in spec:
		var o: Dictionary = o_v
		var tag := String(o.get("tag", ""))
		match tag:
			"hamlet":
				var vm: Variant = s.get(&"valley_map") if s != null else null
				if vm is Object and vm != null:
					var hams: Array = (vm as Object).get(&"hamlets") as Array
					for hr: Dictionary in hams:
						if String(hr.get("key", "")) == String(o.get("hamlet", "")):
							# Walked as that hamlet itself (after a trip), the same road leads back to Belorgard.
							var h: Dictionary = hams[0] if int(hr.get("settlement_id", 0)) == _town_sid(lv) else hr
							var hp: Vector2 = hr.get("pos_m", end)
							out.append({"tag": "hamlet", "words": String(h.get("name", "")), "dist_m": L + end.distance_to(hp)})
			"settlement":
				out.append(_settlement_by_bearing(lv, rec))
			_:
				out.append({"tag": tag, "words": String(o.get("words", "")), "dist_m": L + float(o.get("beyond_m", 0.0)) if not o.has("at_m") else float(o["at_m"])})
	zzt = LoadTrace.zz(zzt, "road_life.gd _valley_outer:592")
	return out


func _settlement_by_bearing(lv: Node, rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:597")
	var pd := _places_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:598")
	var best := {"tag": "settlement", "words": String(pd.get("fallback_settlement_words", "")), "dist_m": 5000.0}
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:599")
	var ch: Object = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:600")
	if ch == null or not ch.has_method(&"get_settlements"):
		return best
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:602")
	var home_sid := _town_sid(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:603")
	var home := Vector2.INF
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:604")
	var all: Array = ch.call(&"get_settlements")
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:605")
	for st_v: Variant in all:
		if st_v is Dictionary and int((st_v as Dictionary)["id"]) == home_sid:
			home = Vector2(float((st_v as Dictionary).get("x", 0)), float((st_v as Dictionary).get("z", 0)))
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:608")
	if home == Vector2.INF:
		return best
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:610")
	var bearing: Vector2 = rec["bearing"]
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:611")
	var score := 0.3
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:612")
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:613")
	for st_v: Variant in all:
		var st: Dictionary = st_v
		if int(st["id"]) == home_sid:
			continue
		var rel := (Vector2(float(st.get("x", 0)), float(st.get("z", 0))) - home) / 16.0
		if rel.length() < 1.0:
			continue
		var dot := rel.normalized().dot(bearing)
		if dot > score:
			score = dot
			best = {"tag": "settlement", "words": String(st.get("name", "")), "dist_m": maxf(rel.length(), float(rec["len"]))}
	zzt = LoadTrace.zz(zzt, "road_life.gd _settlement_by_bearing:624")
	return best


## Region roads (REALM_REGION=1): each plan road between two named nodes; "*" places (any kind may travel it).
func _region_roads(lv: Node, w: Object, out: Dictionary, home: String) -> void:
	var zzt := Time.get_ticks_usec()
	var reg: Variant = w.get(&"region")
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:630")
	if not (reg is Object) or reg == null or not is_instance_valid(reg):
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:632")
	var des: Variant = (reg as Object).get(&"design")
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:633")
	if not (des is RegionDesign):
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:635")
	var dz := des as RegionDesign
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:636")
	var pd := _places_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:637")
	var cls: Dictionary = pd.get("region_classes", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:638")
	var node_words: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:639")
	var places: Dictionary = {}                      # node id -> the name of the settlement standing there
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:640")
	var passes: Dictionary = {}                      # node id -> the words for a pass out of the country or a wild site
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:641")
	for st: Dictionary in (dz.plan.get("sites", []) as Array):
		if String(st.get("node", "")) == "":
			continue
		var slot := 0                             # a site with a dungeon goes by the dungeon's name, as its mouth and the map say it
		for en: Dictionary in dz.entrances:
			if String(en.get("plan_site", "")) == String(st.get("id", "-")):
				slot = int(en.get("slot", 0))
		var sn := SettlementEntrances.said_name(lv, slot, SettlementEntrances.site_name(st).to_lower())
		if sn != "":
			passes[String(st["node"])] = sn
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:651")
	var hamlet_names: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:652")
	for rec: Dictionary in dz.settlement_recs:
		hamlet_names[String(rec.get("hamlet_id", ""))] = String(rec.get("name", ""))
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:654")
	for h: Dictionary in dz.hamlets:
		if String(h.get("name", "")) != "":
			hamlet_names[String(h.get("id", ""))] = String(h["name"])
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:657")
	for nd: Dictionary in (dz.plan.get("nodes", []) as Array):
		var nid := String(nd.get("id", ""))
		var ref := String(nd.get("ref", ""))
		var words := String(pd.get("junction_words", ""))
		if nid == "hub" or ref == "hub":
			words = home
		elif hamlet_names.has(ref):
			words = String(hamlet_names[ref])
		elif hamlet_names.has(nid):
			words = String(hamlet_names[nid])
		elif nid.begins_with("edge_") or String(nd.get("kind", "")) == "gate":
			words = String(pd.get("gate_words", ""))
		node_words[nid] = words
		if nid.begins_with("edge_"):
			passes[nid] = words
		elif words != String(pd.get("junction_words", "")) and String(nd.get("kind", "")) != "gate":
			places[nid] = words
	zzt = LoadTrace.zz(zzt, "road_life.gd _region_roads:674")
	for rd: Dictionary in (dz.plan.get("roads", []) as Array):
		if bool(rd.get("basin", false)):
			continue
		var id := String(rd.get("id", ""))
		if out.has(id) or not dz.road_splines.has(id):
			continue
		var pts: PackedVector2Array = dz.road_splines[id]
		if pts.size() < 2:
			continue
		var rec := _road_rec(id, pts, String(cls.get(str(int(dz.road_kinds.get(id, 2))), "lane")))
		rec["region"] = true
		rec["s0"] = 4.0
		rec["s1"] = float(rec["len"]) - 4.0
		var a := _place_past(dz, String(rd.get("from", "")), id, places, passes)
		var b := _place_past(dz, String(rd.get("to", "")), id, places, passes)
		rec["inner_words"] = String(a["words"]) if String(a["words"]) != "" else String(node_words.get(String(rd.get("from", "")), pd.get("junction_words", "")))
		if String(b["words"]) == "" or String(b["words"]) == String(rec["inner_words"]):      # a loop: say the road's own end
			b = {"words": String(node_words.get(String(rd.get("to", "")), pd.get("junction_words", ""))), "dist_m": 0.0}
		rec["outer"] = [{"tag": "*", "words": String(b["words"]), "dist_m": float(rec["len"]) + float(b["dist_m"])}]
		rec["tags"] = ["*"]
		rec["inner_dist_m"] = float(a["dist_m"])
		rec["words"] = String(pd.get("region_road_words", "")).replace("{to}", String(b["words"]))
		rec["from_hub"] = String(rd.get("from", "")) == "hub"
		out[id] = rec


## The place a walker reaches past `node` without going back along `road`: {words, dist_m} by the plan's roads,
## Belorgard's own among them. The pass or the wild site itself when the road ends at one, else the nearest settlement,
## else the nearest of those ({words: ""} when that way leads to none). A road between two crossroads is thus
## said by the places it joins, not "from the crossroads to the crossroads".
static func _place_past(dz: RegionDesign, node: String, road: String, places: Dictionary, passes: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if passes.has(node):
		return {"words": String(passes[node]), "dist_m": 0.0}
	zzt = LoadTrace.zz(zzt, "road_life.gd _place_past:707")
	var out := {"words": "", "dist_m": 0.0}
	zzt = LoadTrace.zz(zzt, "road_life.gd _place_past:708")
	var dist: Dictionary = {node: 0.0}
	zzt = LoadTrace.zz(zzt, "road_life.gd _place_past:709")
	var done: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life.gd _place_past:710")
	while true:
		var at := ""
		var ids: Array = dist.keys()
		ids.sort()
		for id: String in ids:
			if not done.has(id) and (at == "" or float(dist[id]) < float(dist[at])):
				at = id
		if at == "":
			break
		if places.has(at):
			return {"words": String(places[at]), "dist_m": float(dist[at])}
		if passes.has(at) and String(out["words"]) == "":
			out = {"words": String(passes[at]), "dist_m": float(dist[at])}
		done[at] = true
		for rd: Dictionary in (dz.plan.get("roads", []) as Array):
			if String(rd.get("id", "")) == road:
				continue
			var to := String(rd["to"]) if String(rd["from"]) == at else (String(rd["from"]) if String(rd["to"]) == at else "")
			if to == "" or done.has(to):
				continue
			var nd := float(dist[at]) + float(rd.get("length_m", 0.0))
			if nd < float(dist.get(to, INF)):
				dist[to] = nd
	zzt = LoadTrace.zz(zzt, "road_life.gd _place_past:733")
	return out


func road_point(r: Dictionary, s: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var pts: PackedVector2Array = r["pts"]
	zzt = LoadTrace.zz(zzt, "road_life.gd road_point:738")
	var cum: PackedFloat32Array = r["cum"]
	zzt = LoadTrace.zz(zzt, "road_life.gd road_point:739")
	var lo := 0
	zzt = LoadTrace.zz(zzt, "road_life.gd road_point:740")
	var hi := cum.size() - 1
	zzt = LoadTrace.zz(zzt, "road_life.gd road_point:741")
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if cum[mid] <= s:
			lo = mid
		else:
			hi = mid
	zzt = LoadTrace.zz(zzt, "road_life.gd road_point:747")
	var seg := maxf(cum[hi] - cum[lo], 0.0001)
	zzt = LoadTrace.zz(zzt, "road_life.gd road_point:748")
	var f := clampf((s - cum[lo]) / seg, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "road_life.gd road_point:749")
	return {"p": pts[lo].lerp(pts[hi], f), "d": (pts[hi] - pts[lo]) / seg}


func _dist_to_road(r: Dictionary, p: Vector2) -> float:
	var zzt := Time.get_ticks_usec()
	var pts: PackedVector2Array = r["pts"]
	zzt = LoadTrace.zz(zzt, "road_life.gd _dist_to_road:754")
	var best := INF
	zzt = LoadTrace.zz(zzt, "road_life.gd _dist_to_road:755")
	for i in range(1, pts.size()):
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i]).distance_to(p))
	zzt = LoadTrace.zz(zzt, "road_life.gd _dist_to_road:757")
	return best


## A party's place in the world: on the right of the road as it walks, at the verge when it camps or shelters.
func _world_place(lv: Node, r: Dictionary, p: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var vd := _view_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd _world_place:763")
	var rp := road_point(r, float(p["s"]))
	zzt = LoadTrace.zz(zzt, "road_life.gd _world_place:764")
	var dir: Vector2 = (rp["d"] as Vector2) * float(p.get("heading", 1.0))
	zzt = LoadTrace.zz(zzt, "road_life.gd _world_place:765")
	var right := Vector2(-dir.y, dir.x)
	zzt = LoadTrace.zz(zzt, "road_life.gd _world_place:766")
	var off := float(vd.get("lane_offset_m", 1.0))
	zzt = LoadTrace.zz(zzt, "road_life.gd _world_place:767")
	match String(p.get("state", "")):
		"camp": off = float(vd.get("camp_m", 6.0))
		"shelter": off = float(vd.get("verge_m", 4.5))
		"moving", "halt":
			if float(_aside.get(String(p.get("sid", "")), -INF)) > _real_t:
				off += float(_talk_doc().get("aside_m", 1.0))
	zzt = LoadTrace.zz(zzt, "road_life.gd _world_place:773")
	var q: Vector2 = (rp["p"] as Vector2) + right * off
	zzt = LoadTrace.zz(zzt, "road_life.gd _world_place:774")
	if String(p.get("state", "")) in ["camp", "shelter"]:      # not on a wild place's own ground, where the road's other side is free
		var other := (rp["p"] as Vector2) - right * off
		if _on_a_place(lv, q) and not _on_a_place(lv, other):
			q = other
	zzt = LoadTrace.zz(zzt, "road_life.gd _world_place:778")
	p["pos"] = Vector3(q.x, _ground(lv, q.x, q.y), q.y)
	zzt = LoadTrace.zz(zzt, "road_life.gd _world_place:779")
	p["yaw"] = atan2(dir.x, dir.y)
	zzt = LoadTrace.zz(zzt, "road_life.gd _world_place:780")
	var sp := 0.0
	zzt = LoadTrace.zz(zzt, "road_life.gd _world_place:781")
	match String(p.get("state", "")):
		"moving": sp = float(p.get("speed_mps", 1.0))     # valley metres per valley minute x valley minutes per real second
		"flee": sp = float(_talk_doc().get("flee_speed_mps", 2.6))
	zzt = LoadTrace.zz(zzt, "road_life.gd _world_place:784")
	p["vel"] = Vector3(dir.x, 0.0, dir.y) * sp


## Where the player stands as party `p` sees him: (metres before it, metres to its right).
static func _in_its_way(p: Dictionary, bp: Vector3, pos: Vector3) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var to := Vector2(pos.x - bp.x, pos.z - bp.z)
	zzt = LoadTrace.zz(zzt, "road_life.gd _in_its_way:790")
	var dir := Vector2(sin(float(p.get("yaw", 0.0))), cos(float(p.get("yaw", 0.0))))
	zzt = LoadTrace.zz(zzt, "road_life.gd _in_its_way:791")
	return Vector2(to.dot(dir), to.dot(Vector2(-dir.y, dir.x)))


## Whether `q` lies on a wild place's own ground (WaysideLife.ground_of), worked out once for each day's plan of the places.
func _on_a_place(lv: Node, q: Vector2) -> bool:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _on_a_place:797")
	var pl := vl.provider("places") as ValleyPlaces if vl != null else null
	zzt = LoadTrace.zz(zzt, "road_life.gd _on_a_place:798")
	if pl == null:
		return false
	zzt = LoadTrace.zz(zzt, "road_life.gd _on_a_place:800")
	if not is_same(pl.plan_list, _place_plan):
		_place_plan = pl.plan_list
		_place_grounds = WaysideLife.grounds_of(pl)
	zzt = LoadTrace.zz(zzt, "road_life.gd _on_a_place:803")
	return WaysideModel.in_other_town(q, _place_grounds)


# ------------------------------------------------------------------ the card

func open_card(lv: Node, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:810")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:811")
	var log := RoadLifeLog.of(s)
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:812")
	var prior := log.memory_of(slot, String(p["sid"])).duplicate(true)
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:813")
	log.remember(slot, p, "", now_min(lv), int(_talk_doc().get("remember_cap", 64)))
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:814")
	_talk = p
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:815")
	_talk_mode = "talk"
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:816")
	var sid := String(p["sid"])
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:817")
	_halts[sid] = float(_halts.get(sid, 0.0)) + 0.01      # it stops where it stands while it is talked to
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:818")
	_halts[sid + ":now"] = true
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:819")
	if String(p.get("state", "")) == "moving":
		p["state"] = "halt"
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:821")
	p["vel"] = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:822")
	var td := _talk_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:823")
	var v := vars_of(p)
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:824")
	var body := String(td.get("body_first", ""))
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:825")
	if bool(prior.get("harmed", false)):
		body = String(td.get("body_again_harmed", ""))
	elif bool(prior.get("helped", false)):
		body = String(td.get("body_again_helped", ""))
	elif not prior.is_empty():
		body = String(td.get("body_again_met", ""))
	zzt = LoadTrace.zz(zzt, "road_life.gd open_card:831")
	return _present_talk(lv, fill(body, v))


## Lane N waking (docs/cloud/n/reach/waking.md): the party `p` answered on another system's card: "news", "help" or
## "threaten", with all that the choice does here (purse, standing, the law, memory, flight). Returns choose()'s record.
func answer(lv: Node, p: Dictionary, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (choice_id in ["news", "help", "threaten"]) or _card_open():
		return {"ok": false, "error": "not here"}
	zzt = LoadTrace.zz(zzt, "road_life.gd answer:839")
	_talk = p
	zzt = LoadTrace.zz(zzt, "road_life.gd answer:840")
	_talk_mode = "talk"
	zzt = LoadTrace.zz(zzt, "road_life.gd answer:841")
	_no_card = true
	zzt = LoadTrace.zz(zzt, "road_life.gd answer:842")
	var out := choose(lv, choice_id)
	zzt = LoadTrace.zz(zzt, "road_life.gd answer:843")
	_no_card = false
	zzt = LoadTrace.zz(zzt, "road_life.gd answer:844")
	_talk = {}
	zzt = LoadTrace.zz(zzt, "road_life.gd answer:845")
	return out


## Lane N waking: the party `p` is no longer on the road (it stands on the field as fighters): its saved delta lies past
## the road's end.
func off_the_road(lv: Node, p: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	RoadLifeLog.of(lv.get(&"session")).set_fled(_slot(lv), String(p["sid"]), {"road": String(p["road"]), "t": now_min(lv), "s": -1.0e6, "heading": -1.0})
	zzt = LoadTrace.zz(zzt, "road_life.gd off_the_road:852")
	_near = _near.filter(func(q: Dictionary) -> bool: return String(q["sid"]) != String(p["sid"]))


## Lane N waking: the world's facts and the Chronicle's parties are read again now (after hours that passed at once).
func read_now(lv: Node, pos: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	_ensure_roads(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd read_now:858")
	_facts_t = _real_t
	zzt = LoadTrace.zz(zzt, "road_life.gd read_now:859")
	_read_world(lv, pos, now_min(lv))


func _present_talk(lv: Node, body: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _no_card:
		return {}
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:865")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:866")
	var p := _talk
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:867")
	var td := _talk_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:868")
	var v := vars_of(p)
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:869")
	var ch: Dictionary = td.get("choices", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:870")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:871")
	var harmed := bool(RoadLifeLog.of(s).memory_of(slot, String(p["sid"])).get("harmed", false))
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:872")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:873")
	for id: String in ["greet", "news", "way", "sky", "trade", "help", "threaten", "leave"]:
		if id == "trade" and not bool(p.get("trades", false)):
			continue
		if harmed and id in ["news", "sky", "trade", "help"]:
			continue
		if id == "sky" and (WeWeatherLife.on(lv) == null or WeatherActs.sim_of(lv) == null):
			continue
		var c: Dictionary = ch.get(id, {}) as Dictionary
		var ok := true
		if id == "help" and money_of(s, slot) < int(RoadLifeMix.doc().get("help_cost", 3)):
			ok = false
		choices.append({"id": id, "text": fill(String(c.get("label", id)), v), "enabled": ok, "hint": fill(String(c.get("hint", "")), v),
			"harm": id == "threaten"})
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:886")
	var sw: Dictionary = td.get("state_words", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:887")
	var facts: Array = [
		{"k": String(td.get("fact_from", "")), "v": String(p.get("from", ""))},
		{"k": String(td.get("fact_to", "")), "v": String(p.get("to", ""))},
		{"k": String(td.get("fact_state", "")), "v": String(sw.get(String(p.get("state", "moving")), ""))},
		{"k": String(td.get("fact_count", "")), "v": str(int(p.get("troops", p.get("people", 1))))},
	]
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:893")
	if String(p.get("load", "")) != "":
		facts.append({"k": String(td.get("fact_load", "")), "v": String(p["load"])})
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:895")
	_ensure_card(lv, slot)
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:896")
	last_card = {"title": fill(String(td.get("title", "")), v), "subtitle": fill(String(td.get("subtitle", "")), v), "body": body,
		"facts": facts, "choices": choices, "show_hints": true, "realm_material": "manuscript"}
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_talk:898")
	return _card.present(last_card)


func _present_trade(lv: Node, body: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:903")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:904")
	var p := _talk
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:905")
	var td := _talk_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:906")
	var v := vars_of(p)
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:907")
	_talk_mode = "trade"
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:908")
	var bought: Dictionary = RoadLifeLog.of(s).memory_of(slot, String(p["sid"])).get("bought", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:909")
	var pack := RoadParties.pack_of(RoadLifeMix.doc(), _seed(s), absi(int(p.get("id", 0))), bought)
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:910")
	var money := money_of(s, slot)
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:911")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:912")
	for it: Dictionary in pack:
		var vv := v.duplicate()
		vv["good"] = String(it["words"])
		vv["price"] = "%d %s" % [int(it["price"]), String(RoadLifeMix.doc().get("money_word", ""))]
		choices.append({"id": "buy:" + String(it["id"]), "text": fill(String(td.get("trade_buy", "")), vv), "enabled": money >= int(it["price"]), "hint": ""})
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:917")
	choices.append({"id": "back", "text": fill(String(((td.get("choices", {}) as Dictionary).get("leave", {}) as Dictionary).get("label", "")), v), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:918")
	if pack.is_empty():
		body = fill(String(td.get("trade_none", "")), v)
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:920")
	_ensure_card(lv, slot)
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:921")
	last_card = {"title": fill(String(td.get("trade_title", "")), v), "subtitle": fill(String(td.get("subtitle", "")), v), "body": body,
		"facts": [], "choices": choices, "show_hints": false, "realm_material": "manuscript"}
	zzt = LoadTrace.zz(zzt, "road_life.gd _present_trade:923")
	return _card.present(last_card)


func _ensure_card(lv: Node, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "RoadLifeCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(lv, id))
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_card:932")
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_card:933")
	_card.bind(lv.get(&"hud_orchestrator"), slot)


func _card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


## The player's answer on the card. Returns {ok, choice, text, money_delta, ...}.
func choose(lv: Node, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _talk.is_empty():
		return {"ok": false, "error": "nobody to talk to"}
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:944")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:945")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:946")
	var log := RoadLifeLog.of(s)
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:947")
	var d := RoadLifeMix.doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:948")
	var td := _talk_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:949")
	var p := _talk
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:950")
	var v := vars_of(p)
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:951")
	var T := now_min(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:952")
	var cap := int(td.get("remember_cap", 64))
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:953")
	var out := {"ok": true, "choice": choice_id, "sid": String(p["sid"]), "kind": String(p.get("kind", "")), "money_delta": 0, "text": ""}
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:954")
	var harmed := bool(log.memory_of(slot, String(p["sid"])).get("harmed", false))
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:955")
	if choice_id.begins_with("buy:"):
		if _talk_mode != "trade":
			return {"ok": false, "error": "not trading"}
		var good := choice_id.trim_prefix("buy:")
		var bought: Dictionary = log.memory_of(slot, String(p["sid"])).get("bought", {}) as Dictionary
		var item: Dictionary = {}
		for it: Dictionary in RoadParties.pack_of(d, _seed(s), absi(int(p.get("id", 0))), bought):
			if String(it["id"]) == good:
				item = it
		if item.is_empty():
			return {"ok": false, "error": "not in the pack"}
		if money_of(s, slot) < int(item["price"]):
			out["ok"] = false
			out["text"] = fill(String(td.get("trade_poor", "")), v)
			_present_trade(lv, out["text"])
			last_outcome = out
			return out
		out["money_delta"] = _pay(s, slot, -int(item["price"]))
		var sf: Object = s.get(&"surfaces")
		var got := int(sf.call(&"credit_goods", slot, StringName(good), 1)) if sf != null else 0
		out["goods"] = {good: got}
		log.note_bought(slot, String(p["sid"]), good)
		log.remember(slot, p, "trade", T, cap)
		var vv := v.duplicate()
		vv["good"] = String(item["words"])
		out["text"] = fill(String(td.get("trade_bought", "")), vv)
		_present_trade(lv, out["text"])
		last_outcome = out
		return out
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:984")
	match choice_id:
		"greet":
			out["text"] = fill(_greeting(td, p) if not harmed else String(td.get("reply_harmed", "")), v)
		"news":
			if harmed:
				return {"ok": false, "error": "they will not talk to you"}
			out["text"] = _news(lv, p, v)
		"way":
			out["text"] = fill(String(td.get("reply_way", "")), v)
		"sky":                                               # cloud WE: what truly comes, and over the land ahead
			if harmed:
				return {"ok": false, "error": "they will not talk to you"}
			out["text"] = "\"%s\"" % ValleyOpenSky.traveller_says(lv, absi(int(p.get("id", 0))))
		"trade":
			if not bool(p.get("trades", false)) or harmed:
				return {"ok": false, "error": "nothing to trade"}
			log.remember(slot, p, "", T, cap)
			out["text"] = fill(String(td.get("trade_body", "")), v)
			_present_trade(lv, out["text"])
			last_outcome = out
			return out
		"back":
			_talk_mode = "talk"
			_present_talk(lv, fill(_greeting(td, p), v))
			last_outcome = out
			return out
		"help":
			if harmed:
				return {"ok": false, "error": "they will not take it"}
			var cost := int(d.get("help_cost", 3))
			if money_of(s, slot) < cost:
				return {"ok": false, "error": "not enough money"}
			out["money_delta"] = _pay(s, slot, -cost)
			out["deed"] = _deed(lv, slot, p, d.get("help_effect", {}) as Dictionary)
			out["text"] = fill(String(td.get("reply_help", "")), v)
		"threaten":
			var r: Array = d.get("threaten_take", [2, 6]) as Array
			var take := RealmRng.draw_int_range(_seed(s), absi(int(p.get("id", 0))), RealmRng.STREAM_TRV_ENCOUNTER, 0x54485254, slot, int(r[0]), int(r[1]))
			out["money_delta"] = _pay(s, slot, take)
			out["deed"] = _deed(lv, slot, p, d.get("threaten_effect", {}) as Dictionary)
			out["text"] = fill(String(td.get("reply_threaten", "")), v)
			log.remember(slot, p, "threaten", T, cap)
			flee(lv, p, T, "player", "threat:" + String(p["sid"]))
			if _card_open():
				_card.dismiss()
			_toast(lv, out["text"])
			_talk = {}
			last_outcome = out
			return out
		"leave":
			if _card_open():
				_card.dismiss()
			_talk = {}
			last_outcome = out
			return out
		_:
			return {"ok": false, "error": "no such choice"}
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:1041")
	log.remember(slot, p, choice_id, T, cap)
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:1042")
	_present_talk(lv, out["text"])
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:1043")
	last_outcome = out
	zzt = LoadTrace.zz(zzt, "road_life.gd choose:1044")
	return out


func _news(lv: Node, p: Dictionary, v: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "road_life.gd _news:1049")
	var hm := ValleyHamlets.road_line(lv, String(p["sid"]))      # cloud MQ: what came of a hamlet's matter
	zzt = LoadTrace.zz(zzt, "road_life.gd _news:1050")
	if hm != "":
		return hm
	zzt = LoadTrace.zz(zzt, "road_life.gd _news:1052")
	var rum: Object = vl.provider("rumours") if vl != null else null
	zzt = LoadTrace.zz(zzt, "road_life.gd _news:1053")
	if rum != null and rum.has_method(&"tell"):
		var teller := {"kind": String(p.get("teller", "traveller")), "id": PROVIDER + ":" + String(p["sid"]), "pos": p.get("pos", Vector3.ZERO),
			"name": String(v.get("name", "")), "from_place": String(p.get("from", "")), "to_place": String(p.get("to", ""))}
		var got: Variant = rum.call(&"tell", lv, teller)
		if got is Dictionary and String((got as Dictionary).get("line", "")) != "":
			return String((got as Dictionary)["line"])
	zzt = LoadTrace.zz(zzt, "road_life.gd _news:1059")
	var td := _talk_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd _news:1060")
	var f := _facts
	zzt = LoadTrace.zz(zzt, "road_life.gd _news:1061")
	if danger_on_road(lv, p.get("pos", Vector3.ZERO)) > 0.0:
		return fill(String(td.get("news_danger", "")), v)
	zzt = LoadTrace.zz(zzt, "road_life.gd _news:1063")
	if float(f.get("war", 0.0)) > 0.0:
		return fill(String(td.get("news_war", "")), v)
	zzt = LoadTrace.zz(zzt, "road_life.gd _news:1065")
	if float(f.get("famine_near", 0.0)) > 0.0:
		return fill(String(td.get("news_famine", "")), v)
	zzt = LoadTrace.zz(zzt, "road_life.gd _news:1067")
	if RoadLifeMix.is_fair(RoadLifeMix.doc(), int(floor(now_min(lv) / 1440.0))):
		return fill(String(td.get("news_fair", "")), v)
	zzt = LoadTrace.zz(zzt, "road_life.gd _news:1069")
	return fill(String(td.get("news_peace", "")), v)


## Words for the texts: name, kind, from, to, road, dist, realm, enemy, place, home.
func vars_of(p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := RoadLifeMix.doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1075")
	var td := _talk_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1076")
	var spec: Dictionary = RoadLifeMix.kinds(d).get(String(p.get("kind", "")), (d.get("chronicle", {}) as Dictionary).get(String(p.get("kind", "")), {}))
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1077")
	var names: Array = p.get("names", []) as Array
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1078")
	var kw := String(spec.get("words", p.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1079")
	var r: Dictionary = _roads.get(String(p.get("road", "")), {})
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1080")
	var rn: Dictionary = WildEncounterDirector.doc().get("road_names", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1081")
	var left := absf(float(p.get("dist_m", 0.0)) - float(p.get("s", 0.0))) if float(p.get("heading", 1.0)) > 0.0 else float(p.get("s", 0.0)) + float(r.get("inner_dist_m", 0.0))
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1082")
	if p.has("ends_m"):                              # on a way over several roads: to the end of the way
		var on_road := float(p.get("s", 0.0)) if float(p.get("heading", 1.0)) > 0.0 else float(r.get("len", 0.0)) - float(p.get("s", 0.0))
		left = maxf(0.0, float((p["ends_m"] as Array)[1]) - float((p["ends_m"] as Array)[0]) - on_road)
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1085")
	var dw: Dictionary = td.get("distance_words", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1086")
	var dist := String(dw.get("near", "")) if left < 500.0 else fill(String(dw.get("far", "")), {"km": "%.1f" % (left / 1000.0)})
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1087")
	var greet := _greet_line(p)
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1088")
	var out := {"name": String(names[0]) if not names.is_empty() else "", "kind": kw, "kind_cap": kw.capitalize() if kw != "" else "",
		"from": String(p.get("from", "")), "to": String(p.get("to", "")), "road": String(rn.get(String(p.get("road", "")), r.get("words", r.get("inner_words", "")))),
		"dist": dist, "help_cost": "%d %s" % [int(d.get("help_cost", 3)), String(d.get("money_word", ""))], "greet": greet,
		"realm": "", "enemy": "", "place": "", "home": String(r.get("inner_words", ""))}
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1092")
	if String(out["road"]) == "":
		out["road"] = String(rn.get("", ""))
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1094")
	for k: String in ["realm", "enemy", "place"]:
		out[k] = String(_world_names.get(k, ""))
	zzt = LoadTrace.zz(zzt, "road_life.gd vars_of:1096")
	return out


func _greet_line(p: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var td := _talk_doc()
	zzt = LoadTrace.zz(zzt, "road_life.gd _greet_line:1101")
	var key := "greet"
	zzt = LoadTrace.zz(zzt, "road_life.gd _greet_line:1102")
	match String(p.get("state", "")):
		"camp": key = "greet_night"
		"shelter": key = "greet_hard" if _hard_now else "greet_rain"
	zzt = LoadTrace.zz(zzt, "road_life.gd _greet_line:1105")
	if key == "greet" and float(_facts.get("war", 0.0)) > 0.0:
		key = "greet_war"
	elif key == "greet" and float(_facts.get("night", 0.0)) > 0.0:
		key = "greet_dark"                       # nobody says good morning at eight in the evening (cloud PR)
	zzt = LoadTrace.zz(zzt, "road_life.gd _greet_line:1109")
	var lines: Array = td.get(key, td.get("greet", [])) as Array
	zzt = LoadTrace.zz(zzt, "road_life.gd _greet_line:1110")
	if lines.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "road_life.gd _greet_line:1112")
	return String(lines[posmod(absi(int(p.get("id", 0))), lines.size())])


## What this party answers to a greeting: its own words, the same each time, not those of the last one he met (QA AUDIT_1).
static func _greeting(td: Dictionary, p: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var said: Array = td.get("reply_greet", [])
	zzt = LoadTrace.zz(zzt, "road_life.gd _greeting:1118")
	return String(said[absi(hash(String(p.get("sid", "")))) % said.size()]) if not said.is_empty() else ""


static func fill(t: String, v: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return WildEncounterDirector.fill(t, v)


# ------------------------------------------------------------------ money, standing, the law

func _pay(s: Object, slot: int, delta: int) -> int:
	var zzt := Time.get_ticks_usec()
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "road_life.gd _pay:1129")
	if sf == null or not bool(sf.call(&"has_player", slot)) or delta == 0:
		return 0
	zzt = LoadTrace.zz(zzt, "road_life.gd _pay:1131")
	var before := int(sf.call(&"coin_of", slot))  # theme-lint: ok (existing one-purse API name)
	zzt = LoadTrace.zz(zzt, "road_life.gd _pay:1132")
	var after := int(sf.call(&"credit_coin", slot, delta))  # theme-lint: ok (existing one-purse API name)
	zzt = LoadTrace.zz(zzt, "road_life.gd _pay:1133")
	var mirror: Variant = s.get(&"purse")  # theme-lint: ok (existing one-purse API name)
	zzt = LoadTrace.zz(zzt, "road_life.gd _pay:1134")
	if mirror is Object and mirror != null:
		(mirror as Object).call(&"reconcile", slot)
	zzt = LoadTrace.zz(zzt, "road_life.gd _pay:1136")
	var dl: Object = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "road_life.gd _pay:1137")
	if dl != null and dl.get(&"store") != null:
		dl.call(&"adopt_purse", slot)  # theme-lint: ok (existing one-purse API name)
	zzt = LoadTrace.zz(zzt, "road_life.gd _pay:1139")
	return after - before


## The realm's standing (ProgressionWorld.dispatch_deed) and a deed in Belorgard's book (ValleyDeeds.record), as
## the road encounters do.
func _deed(lv: Node, slot: int, p: Dictionary, eff: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "road_life.gd _deed:1146")
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life.gd _deed:1147")
	var sd := String(eff.get("standing", ""))
	zzt = LoadTrace.zz(zzt, "road_life.gd _deed:1148")
	var prog: Variant = s.get(&"progression") if s != null else null
	zzt = LoadTrace.zz(zzt, "road_life.gd _deed:1149")
	if sd != "" and prog is Object and prog != null and bool((prog as Object).call(&"has_slot", slot)):
		var fid := ValleyRankVerbs.of(s).home_faction(slot) if s is ValleySession else ""
		if fid != "":
			out["standing"] = (prog as Object).call(&"dispatch_deed", slot, fid, sd, 0, clampf(float(eff.get("standing_mag", 1.0)), 0.1, 10.0))
	zzt = LoadTrace.zz(zzt, "road_life.gd _deed:1153")
	var lk := String(eff.get("law", ""))
	zzt = LoadTrace.zz(zzt, "road_life.gd _deed:1154")
	var dl: Object = s.get(&"deeds") if s != null else null
	zzt = LoadTrace.zz(zzt, "road_life.gd _deed:1155")
	if lk != "" and dl != null:
		var opts := {"pos": p.get("pos", Vector3.ZERO), "observers": [], "magnitude": clampf(float(eff.get("law_mag", 1.0)), 0.1, 2.0),
			"subkind": "road_" + String(p.get("kind", "")), "flags": 0}
		if String(eff.get("law_report", "")) != "":
			opts["report_to"] = String(eff["law_report"])
		var rec: Dictionary = dl.call(&"record", slot, StringName(lk), opts)
		out["law"] = {"ok": bool(rec.get("ok", false)), "kind": lk, "event": int(rec.get("event", 0)), "report_to": String(eff.get("law_report", ""))}
	zzt = LoadTrace.zz(zzt, "road_life.gd _deed:1162")
	return out


# ------------------------------------------------------------------ helpers

func _ensure_view(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if view != null and is_instance_valid(view):
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_view:1170")
	view = null
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_view:1171")
	if not visuals:
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_view:1173")
	var ad: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_view:1174")
	if not (ad is AiDirector) or not is_instance_valid(ad):
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_view:1176")
	var a := ad as AiDirector
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_view:1177")
	if not a.visuals or a.rigs == null:
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_view:1179")
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_view:1180")
	view = RoadLifeView.new()
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_view:1181")
	a.add_child(view)
	zzt = LoadTrace.zz(zzt, "road_life.gd _ensure_view:1182")
	view.setup(a.rigs, {"world_seed": a.world_seed, "culture": String(w.get(&"culture_id")) if w != null else "hearthfolk",
		"npc_mat": w.get(&"_npc_mat") if w != null else null, "npc_glow": w.get(&"_npc_glow") if w != null else null,
		"ground": func(x: float, z: float) -> float: return _ground(lv, x, z)})


func _body_pos(p: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if view != null and is_instance_valid(view) and view.has_body(String(p["sid"])):
		return view.body_pos(String(p["sid"]))
	zzt = LoadTrace.zz(zzt, "road_life.gd _body_pos:1190")
	return p.get("pos", Vector3.INF)


func _party_by_target(t: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var id := String(t.get("id", ""))
	zzt = LoadTrace.zz(zzt, "road_life.gd _party_by_target:1195")
	if not id.begins_with(ID_PREFIX):
		return {}
	zzt = LoadTrace.zz(zzt, "road_life.gd _party_by_target:1197")
	return party(id.trim_prefix(ID_PREFIX))


func _look_fwd(lv: Node) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var cam: Variant = lv.get_viewport().get_camera_3d() if lv.is_inside_tree() else null
	zzt = LoadTrace.zz(zzt, "road_life.gd _look_fwd:1202")
	if cam is Camera3D and is_instance_valid(cam):
		return -(cam as Camera3D).global_transform.basis.z
	zzt = LoadTrace.zz(zzt, "road_life.gd _look_fwd:1204")
	var pa: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "road_life.gd _look_fwd:1205")
	if pa is Object and &"face_yaw" in (pa as Object):
		var y := float((pa as Object).get(&"face_yaw"))
		return Vector3(sin(y), 0.0, cos(y))
	zzt = LoadTrace.zz(zzt, "road_life.gd _look_fwd:1208")
	return Vector3.FORWARD


static func knob_of(s: Object) -> float:
	var zzt := Time.get_ticks_usec()
	var ks := RoadLifeMix.knob_spec(RoadLifeMix.doc())
	zzt = LoadTrace.zz(zzt, "road_life.gd knob_of:1213")
	var v := float(_JourneyKnobs.overrides_of(s).get(String(ks.get("override_key", "")), ks.get("default", 1.0))) if s != null else float(ks.get("default", 1.0))
	zzt = LoadTrace.zz(zzt, "road_life.gd knob_of:1214")
	return RoadLifeMix.clamp_knob(RoadLifeMix.doc(), v)


static func money_of(s: Object, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return WildEncounters.money_of(s, slot)


static func _seed(s: Object) -> int:
	var zzt := Time.get_ticks_usec()
	return int(s.get(&"world_seed")) if s != null else 1


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot")) if lv != null else 0


static func _clock(lv: Node) -> ValleyClock:
	var zzt := Time.get_ticks_usec()
	var ad: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "road_life.gd _clock:1231")
	if ad is Object and ad != null and is_instance_valid(ad):
		var clk: Variant = (ad as Object).get(&"clock")
		if clk is ValleyClock:
			return clk
	zzt = LoadTrace.zz(zzt, "road_life.gd _clock:1235")
	return null


static func now_min(lv: Node) -> float:
	var zzt := Time.get_ticks_usec()
	return WildEncounters.now_min(lv)


static func hour_of(lv: Node) -> float:
	var zzt := Time.get_ticks_usec()
	return WildEncounters.hour_of(lv)


## The ground under (x, z) anywhere in the walked world: the valley's own landscape answers only for Belorgard's
## square; out in the country it is the world's (the region's page, or its design while the page is not built).
static func _ground(lv: Node, x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "road_life.gd _ground:1250")
	if w != null and is_instance_valid(w) and w.has_method(&"ground_y_at"):
		return float(w.call(&"ground_y_at", x, z))
	zzt = LoadTrace.zz(zzt, "road_life.gd _ground:1252")
	return WildEncounters._ground(lv, x, z, 0.0)


static func _talk_doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return RoadLifeMix.doc().get("talk", {}) as Dictionary


static func _view_doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return RoadLifeMix.doc().get("view", {}) as Dictionary


static func _places_doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return RoadLifeMix.doc().get("places", {}) as Dictionary


func _toast(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if _no_card:
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd _toast:1270")
	if text == "":
		return
	zzt = LoadTrace.zz(zzt, "road_life.gd _toast:1272")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "road_life.gd _toast:1273")
	if hud is Object and hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)
