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
var _world_names: Dictionary = {}    # WildWorldRead's words: realm, enemy, place, home


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q91(lv, pos, _fwd)
	ValleyLife.QE("road_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q91(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	var reach := float(_talk_doc().get("reach_m", 4.0))
	# A road encounter waiting right here (cloud Y) keeps the interact key: the travellers step back from it.
	var vl := ValleyLife.of(lv)
	var wild: Object = vl.provider("wild") if vl != null else null
	if wild != null and wild.has_method(&"live_of"):
		var e: Dictionary = wild.call(&"live_of", _slot(lv))
		if not e.is_empty() and String(e.get("state", "")) == "waiting" and Vector2((e["pos"] as Vector3).x - pos.x, (e["pos"] as Vector3).z - pos.z).length() < 8.0:
			return out
	for p: Dictionary in _near:
		if String(p.get("state", "")) == "flee":
			continue
		var bp := _body_pos(p)
		if Vector2(bp.x - pos.x, bp.z - pos.z).length() <= reach + 0.5:
			out.append({"id": ID_PREFIX + String(p["sid"]), "pos": bp, "reach": reach, "fixed": false})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q91(lv, t)
	ValleyLife.QE("road_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q91(lv: Node, t: Dictionary) -> String:
	var p := _party_by_target(t)
	if p.is_empty():
		return ""
	var td := _talk_doc()
	var key := "prompt"
	match String(p.get("state", "")):
		"camp": key = "prompt_camp"
		"shelter": key = "prompt_shelter"
	return fill(String(td.get(key, "")), vars_of(p))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q91(lv, t)
	ValleyLife.QE("road_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q91(lv: Node, t: Dictionary) -> bool:
	var p := _party_by_target(t)
	if p.is_empty() or String(p.get("state", "")) == "flee":
		return false
	open_card(lv, p)
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q91(lv, dt)
	ValleyLife.QE("road_life.on_valley_tick", _qt)


func on_valley_tick_q91(lv: Node, dt: float) -> void:
	var s: Object = lv.get(&"session")
	var pa: Variant = lv.get(&"player_actor")
	if s == null or not (pa is Node3D) or not is_instance_valid(pa):
		return
	_real_t += dt
	var pos: Vector3 = (pa as Node3D).global_position
	var T := now_min(lv)
	var ai: Variant = lv.get(&"ai_director")
	if ai is AiDirector and is_instance_valid(ai) and (ai as AiDirector).clock != null:
		RoadLifeMix.set_time_scale((ai as AiDirector).clock.time_scale)      # a walk is a walk at every day length
	# Between full ticks the parties walk on by their own speed (the model is worked out four times a second).
	for p: Dictionary in _near:
		var vel: Vector3 = p.get("vel", Vector3.ZERO)
		if vel != Vector3.ZERO:
			p["pos"] = (p["pos"] as Vector3) + vel * dt
	# A party stopped by the player (on the card, or the player standing in its way) loses those minutes.
	var mins := dt * RoadLifeMix.time_scale() / 60.0
	var halt_m := float(_talk_doc().get("halt_m", 3.0))
	for p: Dictionary in _near:
		var sid := String(p["sid"])
		var talking := (not _talk.is_empty() and String(_talk.get("sid", "")) == sid and _card_open()) or (held_sid != "" and sid == held_sid)
		var bp := _body_pos(p)
		var blocked := Vector2(bp.x - pos.x, bp.z - pos.z).length() < halt_m and String(p.get("state", "")) == "moving"
		if talking or blocked:
			_halts[sid] = float(_halts.get(sid, 0.0)) + mins
			_halts[sid + ":now"] = true
		else:
			_halts.erase(sid + ":now")
	_t_acc += dt
	if _t_acc >= TICK_S:
		_t_acc = 0.0
		if _real_t - _facts_t >= FACTS_S:
			_facts_t = _real_t
			_read_world(lv, pos, T)
		_near = parties_near(lv, pos, float(_view_doc().get("drop_ring_m", 190.0)) + 10.0)
		_dangers(lv, pos, T)
	_ensure_view(lv)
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
	var _qt := ValleyLife.QB()
	var _qr: Array = parties_near_q91(lv, pos, radius_m, at)
	ValleyLife.QE("road_life.parties_near", _qt)
	return _qr


func parties_near_q91(lv: Node, pos: Vector3, radius_m: float, at := -INF) -> Array:
	_ensure_roads(lv)
	var out: Array = []
	var d := RoadLifeMix.doc()
	var p2 := Vector2(pos.x, pos.z)
	var ids: Array = _roads.keys()
	ids.sort()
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
	return out


## Danger on the road nearest `pos` (0..1) from what travellers fled there lately.
func danger_on_road(lv: Node, pos: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = danger_on_road_q91(lv, pos)
	ValleyLife.QE("road_life.danger_on_road", _qt)
	return _qr


func danger_on_road_q91(lv: Node, pos: Vector3) -> float:
	_ensure_roads(lv)
	var best := ""
	var bd := 25.0
	for id: String in _roads.keys():
		var dd := _dist_to_road(_roads[id], Vector2(pos.x, pos.z))
		if dd < bd:
			bd = dd
			best = id
	if best == "":
		return 0.0
	var s: Object = lv.get(&"session")
	return RoadParties.danger_at(RoadLifeMix.doc(), RoadLifeLog.of(s).danger_reports(_slot(lv), best), now_min(lv))


## The model's inputs for one road now.
func ctx_for(lv: Node, r: Dictionary, at := -INF) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = ctx_for_q91(lv, r, at)
	ValleyLife.QE("road_life.ctx_for", _qt)
	return _qr


func ctx_for_q91(lv: Node, r: Dictionary, at := -INF) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var log := RoadLifeLog.of(s)
	var T := at if at > -INF else now_min(lv)
	var fled: Dictionary = {}
	var fl: Dictionary = log.slot(slot)["fled"]
	for sid: String in fl.keys():
		if String((fl[sid] as Dictionary).get("road", "")) == String(r["id"]):
			fled[sid] = fl[sid]
	var pauses := _pauses.duplicate()
	if _rain_open >= 0.0:
		pauses.append([_rain_open, INF, _hard_now])
	var clk := _clock(lv)
	return {"seed": _seed(s), "T": T, "knob": knob_of(s), "facts": _facts, "market_every": clk.market_day_every if clk != null else 7,
		"market_offset": clk.market_day_offset if clk != null else 6, "danger": log.danger_reports(slot, String(r["id"])),
		"pauses": pauses, "rain_now": _rain_now, "hard_now": _hard_now, "halts": _halts, "fled": fled, "chronicle": _chron.get(String(r["id"]), [])}


func roads(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = roads_q91(lv)
	ValleyLife.QE("road_life.roads", _qt)
	return _qr


func roads_q91(lv: Node) -> Dictionary:
	_ensure_roads(lv)
	return _roads


func near() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = near_q91()
	ValleyLife.QE("road_life.near", _qt)
	return _qr


func near_q91() -> Array:
	return _near


func party(sid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = party_q91(sid)
	ValleyLife.QE("road_life.party", _qt)
	return _qr


func party_q91(sid: String) -> Dictionary:
	for p: Dictionary in _near:
		if String(p["sid"]) == sid:
			return p
	return {}


## Sets the world's facts directly (tests): skips the next reads for `hold_s` real seconds.
func set_facts(f: Dictionary, hold_s := 3600.0) -> void:
	var _qt := ValleyLife.QB()
	set_facts_q91(f, hold_s)
	ValleyLife.QE("road_life.set_facts", _qt)


func set_facts_q91(f: Dictionary, hold_s := 3600.0) -> void:
	_facts = f.duplicate()
	_facts_t = _real_t + hold_s - FACTS_S


## Cloud WE: what the weather asks of whoever is on the road (WeatherActs.shelter: &"", &"wet", &"hard") from valley
## minute `t`. In the wet those kinds that shelter stand at the verge; in hard weather all but the watch and the couriers.
func set_sky(asks: StringName, t: float) -> void:
	var _qt := ValleyLife.QB()
	set_sky_q91(asks, t)
	ValleyLife.QE("road_life.set_sky", _qt)


func set_sky_q91(asks: StringName, t: float) -> void:
	if (asks == &"hard") != _hard_now:
		set_rain(false, t)                 # a spell of its own: who waited in it is not who waits in the other
	_hard_now = asks == &"hard"
	set_rain(asks != &"", t)


## Rain starts or stops at valley minute `t` (set_sky does this; tests may too).
func set_rain(on: bool, t: float) -> void:
	var _qt := ValleyLife.QB()
	set_rain_q91(on, t)
	ValleyLife.QE("road_life.set_rain", _qt)


func set_rain_q91(on: bool, t: float) -> void:
	if on and _rain_open < 0.0:
		_rain_open = t
	elif not on and _rain_open >= 0.0:
		_pauses.append([_rain_open, t, _hard_now])
		if _pauses.size() > 8:
			_pauses = _pauses.slice(_pauses.size() - 8)
		_rain_open = -1.0
	_rain_now = on


# ------------------------------------------------------------------ the world

func _read_world(lv: Node, pos: Vector3, T: float) -> void:
	var _qt := ValleyLife.QB()
	_read_world_q91(lv, pos, T)
	ValleyLife.QE("road_life._read_world", _qt)


func _read_world_q91(lv: Node, pos: Vector3, T: float) -> void:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var read := WildWorldRead.read(s, slot, {"on_road": true, "klass": "arterial"}, {"hour": hour_of(lv), "now_min": T}, {}, WildEncounterDirector.doc())
	_facts = (read.get("facts", {}) as Dictionary).duplicate()
	_world_names = ((read.get("ctx", {}) as Dictionary).get("names", {}) as Dictionary).duplicate()
	set_sky(WeatherActs.shelter(s), T)
	_read_chronicle(lv, T)


func _read_chronicle(lv: Node, T: float) -> void:
	var _qt := ValleyLife.QB()
	_read_chronicle_q91(lv, T)
	ValleyLife.QE("road_life._read_chronicle", _qt)


func _read_chronicle_q91(lv: Node, T: float) -> void:
	_chron.clear()
	var s: Object = lv.get(&"session")
	var ch: Object = s.get(&"chronicle") if s != null else null
	if ch == null or not ch.has_method(&"get_settlements"):
		return
	_home_sid = _town_sid(lv)
	var names: Dictionary = {0: String(_places_doc().get("fallback_settlement_words", ""))}
	for st_v: Variant in ch.call(&"get_settlements"):
		if st_v is Dictionary:
			var st: Dictionary = st_v
			names[int(st["id"])] = String(st.get("name", ""))
			if int(st["id"]) == _home_sid:
				_home_vox = Vector2(float(st.get("x", 0)), float(st.get("z", 0)))
	if s.has_method(&"settlement_name"):
		names[_home_sid] = String(s.call(&"settlement_name", _home_sid))
	_names_by_sid = names
	var cps: Array = []
	var view_v: Variant = ch.call(&"view") if ch.has_method(&"view") else null
	if view_v is Object and (view_v as Object).has_method(&"get_active_caravans"):
		for c: Variant in (view_v as Object).call(&"get_active_caravans"):
			if c is Dictionary and (int((c as Dictionary).get("origin", 0)) == _home_sid or int((c as Dictionary).get("destination", 0)) == _home_sid):
				var cd: Dictionary = (c as Dictionary).duplicate()
				cd["kind"] = "caravan"
				cps.append(cd)
	if ch.has_method(&"get_parties"):
		for p_v: Variant in ch.call(&"get_parties"):
			if p_v is Dictionary and String((p_v as Dictionary).get("kind", "")) == "army":
				cps.append(p_v)
	var bound := _bound_caravans(lv)
	var d := RoadLifeMix.doc()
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


func _bound_caravans(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _bound_caravans_q91(lv)
	ValleyLife.QE("road_life._bound_caravans", _qt)
	return _qr


func _bound_caravans_q91(lv: Node) -> Dictionary:
	var out: Dictionary = {}
	var eco := ValleyEconomyBinding.of(lv) if lv is LivingValley else null
	var cv: Variant = eco.caravans if eco != null else null
	if cv is Object and cv != null and (cv as Object).has_method(&"parties"):
		for p_v: Variant in (cv as Object).call(&"parties"):
			out[int((p_v as Dictionary).get("caravan_id", 0))] = true
	out.erase(0)
	return out


## Travellers flee from danger near them: a road encounter of the outlaws, beasts or the dead (the "wild" provider's
## live encounter), and from a player who threatened them before.
func _dangers(lv: Node, pos: Vector3, T: float) -> void:
	var _qt := ValleyLife.QB()
	_dangers_q91(lv, pos, T)
	ValleyLife.QE("road_life._dangers", _qt)


func _dangers_q91(lv: Node, pos: Vector3, T: float) -> void:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var log := RoadLifeLog.of(s)
	var td := _talk_doc()
	log.prune(slot, T, 1440.0)
	var src: Array = []        # [pos, what, key]
	var vl := ValleyLife.of(lv)
	var wild: Object = vl.provider("wild") if vl != null else null
	if wild != null and wild.has_method(&"live_of"):
		var e: Dictionary = wild.call(&"live_of", slot)
		if not e.is_empty() and String(e.get("kind", "")) in (td.get("flee_from", []) as Array) and String(e.get("state", "")) in ["waiting", "fighting"]:
			src.append([e["pos"], String(e["kind"]), "wild:%d" % int(e.get("id", 0))])
	var we := WeWeatherLife.on(lv)
	var sight := we.eyes() if we != null else 1.0        # cloud WE: fog, rain and the dark: they see him, and the danger, later
	var radius := float(td.get("flee_radius_m", 70.0)) * sight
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
	var _qt := ValleyLife.QB()
	flee_q91(lv, p, T, what, key)
	ValleyLife.QE("road_life.flee", _qt)


func flee_q91(lv: Node, p: Dictionary, T: float, what: String, key: String) -> void:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var log := RoadLifeLog.of(s)
	var td := _talk_doc()
	log.set_fled(slot, String(p["sid"]), {"road": String(p["road"]), "t": T, "s": float(p["s"]), "heading": -float(p.get("heading", 1.0))})
	p["state"] = "flee"
	# `p` may be the record a card was opened on: the list is made anew four times a second, and the party in it flees too.
	for q: Dictionary in _near:
		if String(q["sid"]) == String(p["sid"]):
			q["state"] = "flee"
	if key == "" or _fled_enc.has(key):
		return
	_fled_enc[key] = true
	var pp: Vector3 = p["pos"]
	log.add_danger(slot, {"road": String(p["road"]), "s": float(p["s"]), "x": pp.x, "z": pp.z, "t": T, "level": float(td.get("danger_level", 1.0)),
		"what": what}, int(td.get("danger_cap", 24)))
	var v := vars_of(p)
	v["what"] = String((td.get("danger_words", {}) as Dictionary).get(what, "danger"))     # words, not the encounter's id
	ValleyFirstHour.tell(lv, fill(String(td.get("toast_fled", "")), v), "road")   # the road's talk: paced
	var vl := ValleyLife.of(lv)
	var rum: Object = vl.provider("rumours") if vl != null else null
	if rum != null and rum.has_method(&"hear_event"):
		rum.call(&"hear_event", lv, {"kind": "travellers_fled", "pos": pp, "what": what, "road": String(p["road"]), "road_words": v.get("road", ""),
			"source": PROVIDER, "t": T})


# ------------------------------------------------------------------ roads

func _ensure_roads(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_ensure_roads_q91(lv)
	ValleyLife.QE("road_life._ensure_roads", _qt)


func _ensure_roads_q91(lv: Node) -> void:
	var w: Object = lv.get(&"world")
	var wid := "%d:%d" % [w.get_instance_id(), _town_sid(lv)] if w != null else ""
	if wid == _roads_for and not _roads.is_empty():
		return
	_roads_for = wid
	_roads = build_roads(lv)
	_facts_t = -INF                                  # another town's roads: the Chronicle's parties are read anew


## The town this ground was built as (ValleyWorld.settlement_id): the end the valley's roads start from. With the
## region on that is always Belorgard, wherever in the country the player stands; the session's active settlement is not.
static func _town_sid(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _town_sid_q91(lv)
	ValleyLife.QE("road_life._town_sid", _qt)
	return _qr


static func _town_sid_q91(lv: Node) -> int:
	var w: Object = lv.get(&"world")
	var sid := int(w.get(&"settlement_id")) if w != null and w.get(&"settlement_id") != null else 0
	var s: Object = lv.get(&"session")
	return sid if sid != 0 or s == null else int(s.get(&"active_settlement_id"))


## Every road the walked world has: Belorgard's (the windows RoadTraffic walks, so its keep-outs hold) and, with the
## region on, the region plan's roads named from their nodes.
func build_roads(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = build_roads_q91(lv)
	ValleyLife.QE("road_life.build_roads", _qt)
	return _qr


func build_roads_q91(lv: Node) -> Dictionary:
	var out: Dictionary = {}
	var w: Object = lv.get(&"world")
	if w == null:
		return out
	var pd := _places_doc()
	var vr: Dictionary = pd.get("valley_roads", {}) as Dictionary
	var s: Object = lv.get(&"session")
	var home := String(s.call(&"settlement_name", _town_sid(lv))) if s != null and s.has_method(&"settlement_name") else String(pd.get("inner_words", ""))
	var tr_roads: Dictionary = {}
	var ad: Variant = lv.get(&"ai_director")
	if ad is Object and ad != null and is_instance_valid(ad):
		var tr: Variant = (ad as Object).get(&"traffic")
		if tr is Object and tr != null and is_instance_valid(tr):
			tr_roads = (tr as Object).get(&"roads")
	var ls: Object = w.get(&"landscape")
	var spl: Dictionary = (ls.get(&"road_splines") as Dictionary) if ls != null else {}
	var classes: Dictionary = {}
	for r_v: Variant in (AiData.load_doc("road_traffic").get("roads", []) as Array):
		classes[String((r_v as Dictionary)["id"])] = String((r_v as Dictionary)["class"])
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
	_region_roads(lv, w, out, home)
	return out


func _road_rec(id: String, pts: PackedVector2Array, klass: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _road_rec_q91(id, pts, klass)
	ValleyLife.QE("road_life._road_rec", _qt)
	return _qr


func _road_rec_q91(id: String, pts: PackedVector2Array, klass: String) -> Dictionary:
	var cum := PackedFloat32Array()
	cum.resize(pts.size())
	cum[0] = 0.0
	var bb := Rect2(pts[0], Vector2.ZERO)
	for i in range(1, pts.size()):
		cum[i] = cum[i - 1] + pts[i].distance_to(pts[i - 1])
		bb = bb.expand(pts[i])
	var total := cum[cum.size() - 1]
	var s0 := 30.0 if pts[0].length() < 1.0 else 6.0
	return {"id": id, "key": RoadParties.road_key(id), "klass": klass, "len": total, "s0": minf(s0, total * 0.2), "s1": total - 8.0,
		"pts": pts, "cum": cum, "bbox": bb, "bearing": (pts[pts.size() - 1] - pts[0]).normalized(), "region": false, "from_hub": pts[0].length() < 1.0}


## A valley road's places past its outer end: a valley-map hamlet at its real distance, a landmark, or the
## Chronicle settlement whose bearing matches the road's.
func _valley_outer(lv: Node, rec: Dictionary, spec: Array) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _valley_outer_q91(lv, rec, spec)
	ValleyLife.QE("road_life._valley_outer", _qt)
	return _qr


func _valley_outer_q91(lv: Node, rec: Dictionary, spec: Array) -> Array:
	var out: Array = []
	var s: Object = lv.get(&"session")
	var pts: PackedVector2Array = rec["pts"]
	var end := pts[pts.size() - 1]
	var L := float(rec["len"])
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
	return out


func _settlement_by_bearing(lv: Node, rec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _settlement_by_bearing_q91(lv, rec)
	ValleyLife.QE("road_life._settlement_by_bearing", _qt)
	return _qr


func _settlement_by_bearing_q91(lv: Node, rec: Dictionary) -> Dictionary:
	var s: Object = lv.get(&"session")
	var pd := _places_doc()
	var best := {"tag": "settlement", "words": String(pd.get("fallback_settlement_words", "")), "dist_m": 5000.0}
	var ch: Object = s.get(&"chronicle") if s != null else null
	if ch == null or not ch.has_method(&"get_settlements"):
		return best
	var home_sid := _town_sid(lv)
	var home := Vector2.INF
	var all: Array = ch.call(&"get_settlements")
	for st_v: Variant in all:
		if st_v is Dictionary and int((st_v as Dictionary)["id"]) == home_sid:
			home = Vector2(float((st_v as Dictionary).get("x", 0)), float((st_v as Dictionary).get("z", 0)))
	if home == Vector2.INF:
		return best
	var bearing: Vector2 = rec["bearing"]
	var score := 0.3
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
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
	return best


## Region roads (REALM_REGION=1): each plan road between two named nodes; "*" places (any kind may travel it).
func _region_roads(lv: Node, w: Object, out: Dictionary, home: String) -> void:
	var _qt := ValleyLife.QB()
	_region_roads_q91(lv, w, out, home)
	ValleyLife.QE("road_life._region_roads", _qt)


func _region_roads_q91(lv: Node, w: Object, out: Dictionary, home: String) -> void:
	var reg: Variant = w.get(&"region")
	if not (reg is Object) or reg == null or not is_instance_valid(reg):
		return
	var des: Variant = (reg as Object).get(&"design")
	if not (des is RegionDesign):
		return
	var dz := des as RegionDesign
	var pd := _places_doc()
	var cls: Dictionary = pd.get("region_classes", {}) as Dictionary
	var node_words: Dictionary = {}
	var places: Dictionary = {}                      # node id -> the name of the settlement standing there
	var passes: Dictionary = {}                      # node id -> the words for a pass out of the country or a wild site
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
	var hamlet_names: Dictionary = {}
	for rec: Dictionary in dz.settlement_recs:
		hamlet_names[String(rec.get("hamlet_id", ""))] = String(rec.get("name", ""))
	for h: Dictionary in dz.hamlets:
		if String(h.get("name", "")) != "":
			hamlet_names[String(h.get("id", ""))] = String(h["name"])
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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _place_past_q91(dz, node, road, places, passes)
	ValleyLife.QE("road_life._place_past", _qt)
	return _qr


static func _place_past_q91(dz: RegionDesign, node: String, road: String, places: Dictionary, passes: Dictionary) -> Dictionary:
	if passes.has(node):
		return {"words": String(passes[node]), "dist_m": 0.0}
	var out := {"words": "", "dist_m": 0.0}
	var dist: Dictionary = {node: 0.0}
	var done: Dictionary = {}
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
	return out


func road_point(r: Dictionary, s: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = road_point_q91(r, s)
	ValleyLife.QE("road_life.road_point", _qt)
	return _qr


func road_point_q91(r: Dictionary, s: float) -> Dictionary:
	var pts: PackedVector2Array = r["pts"]
	var cum: PackedFloat32Array = r["cum"]
	var lo := 0
	var hi := cum.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if cum[mid] <= s:
			lo = mid
		else:
			hi = mid
	var seg := maxf(cum[hi] - cum[lo], 0.0001)
	var f := clampf((s - cum[lo]) / seg, 0.0, 1.0)
	return {"p": pts[lo].lerp(pts[hi], f), "d": (pts[hi] - pts[lo]) / seg}


func _dist_to_road(r: Dictionary, p: Vector2) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _dist_to_road_q91(r, p)
	ValleyLife.QE("road_life._dist_to_road", _qt)
	return _qr


func _dist_to_road_q91(r: Dictionary, p: Vector2) -> float:
	var pts: PackedVector2Array = r["pts"]
	var best := INF
	for i in range(1, pts.size()):
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i]).distance_to(p))
	return best


## A party's place in the world: on the right of the road as it walks, at the verge when it camps or shelters.
func _world_place(lv: Node, r: Dictionary, p: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_world_place_q91(lv, r, p)
	ValleyLife.QE("road_life._world_place", _qt)


func _world_place_q91(lv: Node, r: Dictionary, p: Dictionary) -> void:
	var vd := _view_doc()
	var rp := road_point(r, float(p["s"]))
	var dir: Vector2 = (rp["d"] as Vector2) * float(p.get("heading", 1.0))
	var right := Vector2(-dir.y, dir.x)
	var off := float(vd.get("lane_offset_m", 1.0))
	match String(p.get("state", "")):
		"camp": off = float(vd.get("camp_m", 6.0))
		"shelter": off = float(vd.get("verge_m", 4.5))
	var q: Vector2 = (rp["p"] as Vector2) + right * off
	p["pos"] = Vector3(q.x, _ground(lv, q.x, q.y), q.y)
	p["yaw"] = atan2(dir.x, dir.y)
	var sp := 0.0
	match String(p.get("state", "")):
		"moving": sp = float(p.get("speed_mps", 1.0))     # valley metres per valley minute x valley minutes per real second
		"flee": sp = float(_talk_doc().get("flee_speed_mps", 2.6))
	p["vel"] = Vector3(dir.x, 0.0, dir.y) * sp


# ------------------------------------------------------------------ the card

func open_card(lv: Node, p: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_card_q91(lv, p)
	ValleyLife.QE("road_life.open_card", _qt)
	return _qr


func open_card_q91(lv: Node, p: Dictionary) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var log := RoadLifeLog.of(s)
	var prior := log.memory_of(slot, String(p["sid"])).duplicate(true)
	log.remember(slot, p, "", now_min(lv), int(_talk_doc().get("remember_cap", 64)))
	_talk = p
	_talk_mode = "talk"
	var sid := String(p["sid"])
	_halts[sid] = float(_halts.get(sid, 0.0)) + 0.01      # it stops where it stands while it is talked to
	_halts[sid + ":now"] = true
	if String(p.get("state", "")) == "moving":
		p["state"] = "halt"
	p["vel"] = Vector3.ZERO
	var td := _talk_doc()
	var v := vars_of(p)
	var body := String(td.get("body_first", ""))
	if bool(prior.get("harmed", false)):
		body = String(td.get("body_again_harmed", ""))
	elif bool(prior.get("helped", false)):
		body = String(td.get("body_again_helped", ""))
	elif not prior.is_empty():
		body = String(td.get("body_again_met", ""))
	return _present_talk(lv, fill(body, v))


## Lane N waking (docs/cloud/n/reach/waking.md): the party `p` answered on another system's card: "news", "help" or
## "threaten", with all that the choice does here (purse, standing, the law, memory, flight). Returns choose()'s record.
func answer(lv: Node, p: Dictionary, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = answer_q91(lv, p, choice_id)
	ValleyLife.QE("road_life.answer", _qt)
	return _qr


func answer_q91(lv: Node, p: Dictionary, choice_id: String) -> Dictionary:
	if not (choice_id in ["news", "help", "threaten"]) or _card_open():
		return {"ok": false, "error": "not here"}
	_talk = p
	_talk_mode = "talk"
	_no_card = true
	var out := choose(lv, choice_id)
	_no_card = false
	_talk = {}
	return out


## Lane N waking: the party `p` is no longer on the road (it stands on the field as fighters): its saved delta lies past
## the road's end.
func off_the_road(lv: Node, p: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	off_the_road_q91(lv, p)
	ValleyLife.QE("road_life.off_the_road", _qt)


func off_the_road_q91(lv: Node, p: Dictionary) -> void:
	RoadLifeLog.of(lv.get(&"session")).set_fled(_slot(lv), String(p["sid"]), {"road": String(p["road"]), "t": now_min(lv), "s": -1.0e6, "heading": -1.0})
	_near = _near.filter(func(q: Dictionary) -> bool: return String(q["sid"]) != String(p["sid"]))


## Lane N waking: the world's facts and the Chronicle's parties are read again now (after hours that passed at once).
func read_now(lv: Node, pos: Vector3) -> void:
	var _qt := ValleyLife.QB()
	read_now_q91(lv, pos)
	ValleyLife.QE("road_life.read_now", _qt)


func read_now_q91(lv: Node, pos: Vector3) -> void:
	_ensure_roads(lv)
	_facts_t = _real_t
	_read_world(lv, pos, now_min(lv))


func _present_talk(lv: Node, body: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_talk_q91(lv, body)
	ValleyLife.QE("road_life._present_talk", _qt)
	return _qr


func _present_talk_q91(lv: Node, body: String) -> Dictionary:
	if _no_card:
		return {}
	var slot := _slot(lv)
	var p := _talk
	var td := _talk_doc()
	var v := vars_of(p)
	var ch: Dictionary = td.get("choices", {}) as Dictionary
	var s: Object = lv.get(&"session")
	var harmed := bool(RoadLifeLog.of(s).memory_of(slot, String(p["sid"])).get("harmed", false))
	var choices: Array = []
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
	var sw: Dictionary = td.get("state_words", {}) as Dictionary
	var facts: Array = [
		{"k": String(td.get("fact_from", "")), "v": String(p.get("from", ""))},
		{"k": String(td.get("fact_to", "")), "v": String(p.get("to", ""))},
		{"k": String(td.get("fact_state", "")), "v": String(sw.get(String(p.get("state", "moving")), ""))},
		{"k": String(td.get("fact_count", "")), "v": str(int(p.get("people", 1)))},
	]
	_ensure_card(lv, slot)
	last_card = {"title": fill(String(td.get("title", "")), v), "subtitle": fill(String(td.get("subtitle", "")), v), "body": body,
		"facts": facts, "choices": choices, "show_hints": true, "realm_material": "manuscript"}
	return _card.present(last_card)


func _present_trade(lv: Node, body: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_trade_q91(lv, body)
	ValleyLife.QE("road_life._present_trade", _qt)
	return _qr


func _present_trade_q91(lv: Node, body: String) -> Dictionary:
	var slot := _slot(lv)
	var s: Object = lv.get(&"session")
	var p := _talk
	var td := _talk_doc()
	var v := vars_of(p)
	_talk_mode = "trade"
	var bought: Dictionary = RoadLifeLog.of(s).memory_of(slot, String(p["sid"])).get("bought", {}) as Dictionary
	var pack := RoadParties.pack_of(RoadLifeMix.doc(), _seed(s), absi(int(p.get("id", 0))), bought)
	var money := money_of(s, slot)
	var choices: Array = []
	for it: Dictionary in pack:
		var vv := v.duplicate()
		vv["good"] = String(it["words"])
		vv["price"] = "%d %s" % [int(it["price"]), String(RoadLifeMix.doc().get("money_word", ""))]
		choices.append({"id": "buy:" + String(it["id"]), "text": fill(String(td.get("trade_buy", "")), vv), "enabled": money >= int(it["price"]), "hint": ""})
	choices.append({"id": "back", "text": fill(String(((td.get("choices", {}) as Dictionary).get("leave", {}) as Dictionary).get("label", "")), v), "enabled": true, "hint": ""})
	if pack.is_empty():
		body = fill(String(td.get("trade_none", "")), v)
	_ensure_card(lv, slot)
	last_card = {"title": fill(String(td.get("trade_title", "")), v), "subtitle": fill(String(td.get("subtitle", "")), v), "body": body,
		"facts": [], "choices": choices, "show_hints": false, "realm_material": "manuscript"}
	return _card.present(last_card)


func _ensure_card(lv: Node, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_ensure_card_q91(lv, slot)
	ValleyLife.QE("road_life._ensure_card", _qt)


func _ensure_card_q91(lv: Node, slot: int) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "RoadLifeCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(lv, id))
	_card_slot = slot
	_card.bind(lv.get(&"hud_orchestrator"), slot)


func _card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _card_open_q91()
	ValleyLife.QE("road_life._card_open", _qt)
	return _qr


func _card_open_q91() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


## The player's answer on the card. Returns {ok, choice, text, money_delta, ...}.
func choose(lv: Node, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q91(lv, choice_id)
	ValleyLife.QE("road_life.choose", _qt)
	return _qr


func choose_q91(lv: Node, choice_id: String) -> Dictionary:
	if _talk.is_empty():
		return {"ok": false, "error": "nobody to talk to"}
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var log := RoadLifeLog.of(s)
	var d := RoadLifeMix.doc()
	var td := _talk_doc()
	var p := _talk
	var v := vars_of(p)
	var T := now_min(lv)
	var cap := int(td.get("remember_cap", 64))
	var out := {"ok": true, "choice": choice_id, "sid": String(p["sid"]), "kind": String(p.get("kind", "")), "money_delta": 0, "text": ""}
	var harmed := bool(log.memory_of(slot, String(p["sid"])).get("harmed", false))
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
	match choice_id:
		"greet":
			out["text"] = fill(String(td.get("reply_greet", "")) if not harmed else String(td.get("reply_harmed", "")), v)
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
			_present_talk(lv, fill(String(td.get("reply_greet", "")), v))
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
	log.remember(slot, p, choice_id, T, cap)
	_present_talk(lv, out["text"])
	last_outcome = out
	return out


func _news(lv: Node, p: Dictionary, v: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _news_q91(lv, p, v)
	ValleyLife.QE("road_life._news", _qt)
	return _qr


func _news_q91(lv: Node, p: Dictionary, v: Dictionary) -> String:
	var vl := ValleyLife.of(lv)
	var rum: Object = vl.provider("rumours") if vl != null else null
	if rum != null and rum.has_method(&"tell"):
		var teller := {"kind": String(p.get("teller", "traveller")), "id": PROVIDER + ":" + String(p["sid"]), "pos": p.get("pos", Vector3.ZERO),
			"name": String(v.get("name", "")), "from_place": String(p.get("from", "")), "to_place": String(p.get("to", ""))}
		var got: Variant = rum.call(&"tell", lv, teller)
		if got is Dictionary and String((got as Dictionary).get("line", "")) != "":
			return String((got as Dictionary)["line"])
	var td := _talk_doc()
	var f := _facts
	if danger_on_road(lv, p.get("pos", Vector3.ZERO)) > 0.0:
		return fill(String(td.get("news_danger", "")), v)
	if float(f.get("war", 0.0)) > 0.0:
		return fill(String(td.get("news_war", "")), v)
	if float(f.get("famine_near", 0.0)) > 0.0:
		return fill(String(td.get("news_famine", "")), v)
	if RoadLifeMix.is_fair(RoadLifeMix.doc(), int(floor(now_min(lv) / 1440.0))):
		return fill(String(td.get("news_fair", "")), v)
	return fill(String(td.get("news_peace", "")), v)


## Words for the texts: name, kind, from, to, road, dist, realm, enemy, place, home.
func vars_of(p: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = vars_of_q91(p)
	ValleyLife.QE("road_life.vars_of", _qt)
	return _qr


func vars_of_q91(p: Dictionary) -> Dictionary:
	var d := RoadLifeMix.doc()
	var td := _talk_doc()
	var spec: Dictionary = RoadLifeMix.kinds(d).get(String(p.get("kind", "")), (d.get("chronicle", {}) as Dictionary).get(String(p.get("kind", "")), {}))
	var names: Array = p.get("names", []) as Array
	var kw := String(spec.get("words", p.get("kind", "")))
	var r: Dictionary = _roads.get(String(p.get("road", "")), {})
	var rn: Dictionary = WildEncounterDirector.doc().get("road_names", {}) as Dictionary
	var left := absf(float(p.get("dist_m", 0.0)) - float(p.get("s", 0.0))) if float(p.get("heading", 1.0)) > 0.0 else float(p.get("s", 0.0)) + float(r.get("inner_dist_m", 0.0))
	var dw: Dictionary = td.get("distance_words", {}) as Dictionary
	var dist := String(dw.get("near", "")) if left < 500.0 else fill(String(dw.get("far", "")), {"km": "%.1f" % (left / 1000.0)})
	var greet := _greet_line(p)
	var out := {"name": String(names[0]) if not names.is_empty() else "", "kind": kw, "kind_cap": kw.capitalize() if kw != "" else "",
		"from": String(p.get("from", "")), "to": String(p.get("to", "")), "road": String(rn.get(String(p.get("road", "")), r.get("words", r.get("inner_words", "")))),
		"dist": dist, "help_cost": "%d %s" % [int(d.get("help_cost", 3)), String(d.get("money_word", ""))], "greet": greet,
		"realm": "", "enemy": "", "place": "", "home": String(r.get("inner_words", ""))}
	if String(out["road"]) == "":
		out["road"] = String(rn.get("", ""))
	for k: String in ["realm", "enemy", "place"]:
		out[k] = String(_world_names.get(k, ""))
	return out


func _greet_line(p: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _greet_line_q91(p)
	ValleyLife.QE("road_life._greet_line", _qt)
	return _qr


func _greet_line_q91(p: Dictionary) -> String:
	var td := _talk_doc()
	var key := "greet"
	match String(p.get("state", "")):
		"camp": key = "greet_night"
		"shelter": key = "greet_hard" if _hard_now else "greet_rain"
	if key == "greet" and float(_facts.get("war", 0.0)) > 0.0:
		key = "greet_war"
	elif key == "greet" and float(_facts.get("night", 0.0)) > 0.0:
		key = "greet_dark"                       # nobody says good morning at eight in the evening (cloud PR)
	var lines: Array = td.get(key, td.get("greet", [])) as Array
	if lines.is_empty():
		return ""
	return String(lines[posmod(absi(int(p.get("id", 0))), lines.size())])


static func fill(t: String, v: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = fill_q91(t, v)
	ValleyLife.QE("road_life.fill", _qt)
	return _qr


static func fill_q91(t: String, v: Dictionary) -> String:
	return WildEncounterDirector.fill(t, v)


# ------------------------------------------------------------------ money, standing, the law

func _pay(s: Object, slot: int, delta: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _pay_q91(s, slot, delta)
	ValleyLife.QE("road_life._pay", _qt)
	return _qr


func _pay_q91(s: Object, slot: int, delta: int) -> int:
	var sf: Object = s.get(&"surfaces") if s != null else null
	if sf == null or not bool(sf.call(&"has_player", slot)) or delta == 0:
		return 0
	var before := int(sf.call(&"coin_of", slot))  # theme-lint: ok (existing one-purse API name)
	var after := int(sf.call(&"credit_coin", slot, delta))  # theme-lint: ok (existing one-purse API name)
	var mirror: Variant = s.get(&"purse")  # theme-lint: ok (existing one-purse API name)
	if mirror is Object and mirror != null:
		(mirror as Object).call(&"reconcile", slot)
	var dl: Object = s.get(&"deeds")
	if dl != null and dl.get(&"store") != null:
		dl.call(&"adopt_purse", slot)  # theme-lint: ok (existing one-purse API name)
	return after - before


## The realm's standing (ProgressionWorld.dispatch_deed) and a deed in Belorgard's book (ValleyDeeds.record), as
## the road encounters do.
func _deed(lv: Node, slot: int, p: Dictionary, eff: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _deed_q91(lv, slot, p, eff)
	ValleyLife.QE("road_life._deed", _qt)
	return _qr


func _deed_q91(lv: Node, slot: int, p: Dictionary, eff: Dictionary) -> Dictionary:
	var s: Object = lv.get(&"session")
	var out: Dictionary = {}
	var sd := String(eff.get("standing", ""))
	var prog: Variant = s.get(&"progression") if s != null else null
	if sd != "" and prog is Object and prog != null and bool((prog as Object).call(&"has_slot", slot)):
		var fid := ValleyRankVerbs.of(s).home_faction(slot) if s is ValleySession else ""
		if fid != "":
			out["standing"] = (prog as Object).call(&"dispatch_deed", slot, fid, sd, 0, clampf(float(eff.get("standing_mag", 1.0)), 0.1, 10.0))
	var lk := String(eff.get("law", ""))
	var dl: Object = s.get(&"deeds") if s != null else null
	if lk != "" and dl != null:
		var opts := {"pos": p.get("pos", Vector3.ZERO), "observers": [], "magnitude": clampf(float(eff.get("law_mag", 1.0)), 0.1, 2.0),
			"subkind": "road_" + String(p.get("kind", "")), "flags": 0}
		if String(eff.get("law_report", "")) != "":
			opts["report_to"] = String(eff["law_report"])
		var rec: Dictionary = dl.call(&"record", slot, StringName(lk), opts)
		out["law"] = {"ok": bool(rec.get("ok", false)), "kind": lk, "event": int(rec.get("event", 0)), "report_to": String(eff.get("law_report", ""))}
	return out


# ------------------------------------------------------------------ helpers

func _ensure_view(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_ensure_view_q91(lv)
	ValleyLife.QE("road_life._ensure_view", _qt)


func _ensure_view_q91(lv: Node) -> void:
	if view != null and is_instance_valid(view):
		return
	view = null
	if not visuals:
		return
	var ad: Variant = lv.get(&"ai_director")
	if not (ad is AiDirector) or not is_instance_valid(ad):
		return
	var a := ad as AiDirector
	if not a.visuals or a.rigs == null:
		return
	var w: Object = lv.get(&"world")
	view = RoadLifeView.new()
	a.add_child(view)
	view.setup(a.rigs, {"world_seed": a.world_seed, "culture": String(w.get(&"culture_id")) if w != null else "hearthfolk",
		"npc_mat": w.get(&"_npc_mat") if w != null else null, "npc_glow": w.get(&"_npc_glow") if w != null else null,
		"ground": func(x: float, z: float) -> float: return _ground(lv, x, z)})


func _body_pos(p: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _body_pos_q91(p)
	ValleyLife.QE("road_life._body_pos", _qt)
	return _qr


func _body_pos_q91(p: Dictionary) -> Vector3:
	if view != null and is_instance_valid(view) and view.has_body(String(p["sid"])):
		return view.body_pos(String(p["sid"]))
	return p.get("pos", Vector3.INF)


func _party_by_target(t: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _party_by_target_q91(t)
	ValleyLife.QE("road_life._party_by_target", _qt)
	return _qr


func _party_by_target_q91(t: Dictionary) -> Dictionary:
	var id := String(t.get("id", ""))
	if not id.begins_with(ID_PREFIX):
		return {}
	return party(id.trim_prefix(ID_PREFIX))


func _look_fwd(lv: Node) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _look_fwd_q91(lv)
	ValleyLife.QE("road_life._look_fwd", _qt)
	return _qr


func _look_fwd_q91(lv: Node) -> Vector3:
	var cam: Variant = lv.get_viewport().get_camera_3d() if lv.is_inside_tree() else null
	if cam is Camera3D and is_instance_valid(cam):
		return -(cam as Camera3D).global_transform.basis.z
	var pa: Variant = lv.get(&"player_actor")
	if pa is Object and &"face_yaw" in (pa as Object):
		var y := float((pa as Object).get(&"face_yaw"))
		return Vector3(sin(y), 0.0, cos(y))
	return Vector3.FORWARD


static func knob_of(s: Object) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = knob_of_q91(s)
	ValleyLife.QE("road_life.knob_of", _qt)
	return _qr


static func knob_of_q91(s: Object) -> float:
	var ks := RoadLifeMix.knob_spec(RoadLifeMix.doc())
	var v := float(_JourneyKnobs.overrides_of(s).get(String(ks.get("override_key", "")), ks.get("default", 1.0))) if s != null else float(ks.get("default", 1.0))
	return RoadLifeMix.clamp_knob(RoadLifeMix.doc(), v)


static func money_of(s: Object, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = money_of_q91(s, slot)
	ValleyLife.QE("road_life.money_of", _qt)
	return _qr


static func money_of_q91(s: Object, slot: int) -> int:
	return WildEncounters.money_of(s, slot)


static func _seed(s: Object) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _seed_q91(s)
	ValleyLife.QE("road_life._seed", _qt)
	return _qr


static func _seed_q91(s: Object) -> int:
	return int(s.get(&"world_seed")) if s != null else 1


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q91(lv)
	ValleyLife.QE("road_life._slot", _qt)
	return _qr


static func _slot_q91(lv: Node) -> int:
	return int(lv.get(&"local_slot")) if lv != null else 0


static func _clock(lv: Node) -> ValleyClock:
	var _qt := ValleyLife.QB()
	var _qr: ValleyClock = _clock_q91(lv)
	ValleyLife.QE("road_life._clock", _qt)
	return _qr


static func _clock_q91(lv: Node) -> ValleyClock:
	var ad: Variant = lv.get(&"ai_director")
	if ad is Object and ad != null and is_instance_valid(ad):
		var clk: Variant = (ad as Object).get(&"clock")
		if clk is ValleyClock:
			return clk
	return null


static func now_min(lv: Node) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = now_min_q91(lv)
	ValleyLife.QE("road_life.now_min", _qt)
	return _qr


static func now_min_q91(lv: Node) -> float:
	return WildEncounters.now_min(lv)


static func hour_of(lv: Node) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = hour_of_q91(lv)
	ValleyLife.QE("road_life.hour_of", _qt)
	return _qr


static func hour_of_q91(lv: Node) -> float:
	return WildEncounters.hour_of(lv)


## The ground under (x, z) anywhere in the walked world: the valley's own landscape answers only for Belorgard's
## square; out in the country it is the world's (the region's page, or its design while the page is not built).
static func _ground(lv: Node, x: float, z: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _ground_q91(lv, x, z)
	ValleyLife.QE("road_life._ground", _qt)
	return _qr


static func _ground_q91(lv: Node, x: float, z: float) -> float:
	var w: Object = lv.get(&"world")
	if w != null and is_instance_valid(w) and w.has_method(&"ground_y_at"):
		return float(w.call(&"ground_y_at", x, z))
	return WildEncounters._ground(lv, x, z, 0.0)


static func _talk_doc() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _talk_doc_q91()
	ValleyLife.QE("road_life._talk_doc", _qt)
	return _qr


static func _talk_doc_q91() -> Dictionary:
	return RoadLifeMix.doc().get("talk", {}) as Dictionary


static func _view_doc() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _view_doc_q91()
	ValleyLife.QE("road_life._view_doc", _qt)
	return _qr


static func _view_doc_q91() -> Dictionary:
	return RoadLifeMix.doc().get("view", {}) as Dictionary


static func _places_doc() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _places_doc_q91()
	ValleyLife.QE("road_life._places_doc", _qt)
	return _qr


static func _places_doc_q91() -> Dictionary:
	return RoadLifeMix.doc().get("places", {}) as Dictionary


func _toast(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q91(lv, text)
	ValleyLife.QE("road_life._toast", _qt)


func _toast_q91(lv: Node, text: String) -> void:
	if _no_card:
		return
	if text == "":
		return
	var hud: Variant = lv.get(&"hud")
	if hud is Object and hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)
