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
const ARRIVES_M := 40.0
const ARRIVES_MIN := 10.0
## How often the world's facts and the Chronicle's parties are read again (real seconds).
const FACTS_S := 8.0
## Who set out hangs on the world's facts: when one turns (dusk, a storm, a war), every road near him draws its people anew. The facts are
## looked at this much ahead of that, and the drawing done road by road in the frames between; so are the roads he comes near.
const AHEAD_S := 1.0
const AHEAD_M := 60.0
const AHEAD_US := 1000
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
var _road_ids: Array[String] = []    # sorted keys of _roads (rebuilt in _ensure_roads)
var _roads_for := ""                 # the world and town the roads were built for
var guests: Dictionary = {}               # sid -> a party somebody else moves (RoadCompany): drawn with the others, never met as one of them
var _near: Array = []                # the parties near the player: RoadParties records + pos, yaw, vel
var _t_acc := TICK_S
var _list_at := Vector3.INF          # where and when `_near` was last read
var _list_min := 0.0
var _real_t := 0.0
var _facts: Dictionary = {}
var _state_told: Dictionary = {}          # cloud PR: a matter of state (its event) -> how many on the road have told him of it (RealmNews)
var _facts_t := -INF
var _facts_ahead: Dictionary = {}    # the facts as they were AHEAD_S before the next reading ({}: not looked at yet)
var _to_draw: Array = []             # [road id, direction, facts] still to be drawn ahead
var _drawn: Dictionary = {}          # "road|direction|facts" drawn already
var draws_ahead := true              # false: a test's plant
var _doc_of: Dictionary = {}         # the document whose hash is `_doc_hash`
var _doc_hash := 0
var _chron: Dictionary = {}          # road id -> [chronicle party records]
var _pauses: Array = []              # rain spells [[t0, t1]] seen this run (valley minutes)
var _rain_open := -1.0
var _rain_now := false
var _hard_now := false               # cloud WE: weather nobody walks in who need not (WeatherActs.shelter)
var _halts: Dictionary = {}          # sid -> minutes stopped; sid + ":now" -> true while stopped
var _fright: Dictionary = {}            # sid -> {since, beast, calm, at}: who has seen a beast of the wild and does not run (yet)
var _calm: Dictionary = {}              # sid -> seconds nothing has been near one who ran
var _fled_enc: Dictionary = {}       # encounter id -> true (one flight per encounter)
var _card: InteractionCardPresenter = null
var _card_slot := -1
var _talk: Dictionary = {}           # the party on the card
var _talk_mode := ""
var stopped: Dictionary = {}          # sid -> true: somebody has hold of one of them (RoadFighters), the party stands
var broken: Dictionary = {}           # sid -> its record: struck down and scattered, no party any more, but its people and beasts are still in sight
var held_sid := ""                    # lane N waking: the party standing over a sleeper stops while he answers it
var _no_card := false                # answer(): the words come back, this lane's own card stays shut
var _home_vox := Vector2.ZERO
var _home_sid := 0
var _names_by_sid: Dictionary = {}
var _net: Dictionary = {}            # the country's roads as a net (RoadRoutes.graph); {} without the open country
var _country_t := -INF               # the valley minute the country's parties were read for last
const WATCHED_MIN := 30.0            # longer between two readings than this, and the hours went by unseen
var _under_way: Dictionary = {}      # chronicle id -> its record on each road of its way
var _errands: Dictionary = {}        # WorldErrands' id -> its record on each road of its way
var _hear_t := 0.0
var _errand_seed := 0
var _errand_days: Dictionary = {}    # what WorldErrands.under_way keeps of the days
var _lv: WeakRef = null              # the living valley the Chronicle was read for last
var _trade_pairs: Array = []         # cloud U trade: TradeRuns.pairs of this country (who brings what to whom)
var _trades: Dictionary = {}         # TradeRuns' id -> its record on each road of its way
var _trade_kept: Dictionary = {}     # what TradeRuns.on_the_road keeps of the legs under way
var _trade_said: Array = [-1, []]    # [the hour it was read in, trade_rows]
var _places_by_name: Dictionary = {} # a town of this country by its name -> its settlement record
var _way_told: Dictionary = {}       # sid -> how many he had asked the way before this one (SeatWays)
var _world_names: Dictionary = {}    # WildWorldRead's words: realm, enemy, place, home


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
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
		if String(p.get("state", "")) in ["flee", "broken", "startled", "stand"] or stopped.has(String(p["sid"])) or view != null and is_instance_valid(view) and view.waits(String(p["sid"])):
			continue
		var bp := _body_pos(p)
		if Vector2(bp.x - pos.x, bp.z - pos.z).length() <= reach + 0.5:
			out.append({"id": ID_PREFIX + String(p["sid"]), "pos": bp, "reach": reach, "fixed": false})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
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
	var p := _party_by_target(t)
	if p.is_empty() or String(p.get("state", "")) in ["flee", "broken", "startled", "stand"]:
		return false
	open_card(lv, p)
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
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
	if not _near.is_empty():
		var mins := dt * RoadLifeMix.time_scale() / 60.0
		var td := _talk_doc()
		var halt_m := float(td.get("halt_m", 3.0))
		var halt_side_m := float(td.get("halt_side_m", 1.2))
		var aside_from_m := float(td.get("aside_from_m", 14.0))
		var talk_sid := String(_talk.get("sid", "")) if not _talk.is_empty() and _card_open() else ""
		for p: Dictionary in _near:
			var sid := String(p["sid"])
			var talking := (talk_sid != "" and talk_sid == sid) or (held_sid != "" and sid == held_sid) or stopped.has(sid)
			var bp := _body_pos(p)
			var way := _in_its_way(p, bp, pos) if String(p.get("state", "")) == "moving" else Vector2(-1.0, 0.0)
			var blocked := way.x >= 0.0 and way.x < halt_m and absf(way.y) < halt_side_m
			if way.x >= 0.0 and way.x < aside_from_m and absf(way.y) < 2.5:
				_aside[sid] = _real_t + 2.0                # somebody comes towards it: it keeps to its right until he is by
			if talking or blocked or _fright.has(sid):       # (who stands for fright loses those minutes as well)
				_halts[sid] = float(_halts.get(sid, 0.0)) + mins
				_halts[sid + ":now"] = true
			else:
				_halts.erase(sid + ":now")
	_t_acc += dt
	var came := false
	if _t_acc < TICK_S:
		_draw_ahead(lv, dt)
	else:
		_t_acc = 0.0
		if _real_t - _facts_t >= FACTS_S:
			_facts_t = _real_t
			_read_world(lv, pos, T)
			_facts_ahead = {}
			_drawn.clear()
		_hear_t -= TICK_S
		if _hear_t <= 0.0:
			_hear_t = 1.0
			_hear(lv, pos, T)
		var reach := float(_view_doc().get("drop_ring_m", 190.0)) + 10.0
		_near = parties_near(lv, pos, reach)
		# Between two lists he has not walked or ridden so far, nor has it grown so late: he was carried, loaded or slept.
		came = _list_at == Vector3.INF or pos.distance_to(_list_at) > ARRIVES_M or absf(T - _list_min) > ARRIVES_MIN
		_list_at = pos
		_list_min = T
		_beasts(lv, pos, T)
		_near.append_array(broken.values())
		_look_ahead(lv, pos, T, reach)
		if dt >= TICK_S:                               # frames so long that each of them is a tick: between them there is none to draw in
			_draw_ahead(lv, dt)
		_dangers(lv, pos, T)
	_ensure_view(lv)
	if view != null:
		var fwd := _look_fwd(lv)
		var dark := WildWorldRead.is_night(hour_of(lv))
		for p: Dictionary in _near:
			p["night"] = dark
		if came:
			view.arrive()
		view.update(dt, _near + guests.values(), pos, fwd)      # and who walks with him (cloud MQ: RoadCompany)


# ------------------------------------------------------------------ the parties (contract for the other parts)

## The parties within `radius_m` of `pos`: [{id, sid, kind, pos, from, to, state, road, s, heading, people, names,
## ...}] (RoadParties records with their place in the world).
## `at`: the valley minute asked for (now by default): the model answers for later tonight as it does for now (lane N waking).
func parties_near(lv: Node, pos: Vector3, radius_m: float, at := -INF) -> Array:
	_ensure_roads(lv)
	var out: Array = []
	var d := RoadLifeMix.doc()
	var px := pos.x
	var pz := pos.z
	var p2 := Vector2(px, pz)
	var r2 := radius_m * radius_m
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var log := RoadLifeLog.of(s)
	var T := at if at > -INF else now_min(lv)
	var seed_v := _seed(s)
	var knob := knob_of(s)
	var doc_h := _hash_of_doc()
	var clk := _clock(lv)
	var m_every := clk.market_day_every if clk != null else 7
	var m_off := clk.market_day_offset if clk != null else 6
	var fl: Dictionary = log.slot(slot)["fled"]
	var has_fled := not fl.is_empty()
	var gone := LandDead.of(s).road if s != null else RoadDead.new()      # who was struck down walks no more, nor do those who were with them
	var pauses := _pauses.duplicate() if _rain_open >= 0.0 else _pauses
	if _rain_open >= 0.0:
		pauses.append([_rain_open, INF, _hard_now])
	if _road_ids.size() != _roads.size():
		_sync_road_ids()
	for id: String in _road_ids:
		var r: Dictionary = _roads[id]
		var bb: Rect2 = r["bbox"]
		if not bb.grow(radius_m).has_point(p2):
			continue
		var fled: Dictionary = {}
		if has_fled:
			for fsid: String in fl.keys():
				if String((fl[fsid] as Dictionary).get("road", "")) == id:
					fled[fsid] = fl[fsid]
		var ctx := {"doc_hash": doc_h, "seed": seed_v, "T": T, "knob": knob, "facts": _facts,
			"market_every": m_every, "market_offset": m_off, "danger": log.danger_reports(slot, id),
			"pauses": pauses, "rain_now": _rain_now, "hard_now": _hard_now, "halts": _halts,
			"fled": fled, "chronicle": _chron.get(id, [])}
		for p_v: Variant in RoadParties.parties_on(d, r, ctx):
			var p: Dictionary = p_v
			if gone.has(String(p["sid"])):
				continue
			_world_place(lv, r, p)
			var pp: Vector3 = p["pos"]
			var dx := pp.x - px
			var dz := pp.z - pz
			if dx * dx + dz * dz <= r2 and not bool(p.get("inside", false)):
				if String(p["kind"]) == "carter":
					_load_carter(p)
				out.append(p)
	return out


func _sync_road_ids() -> void:
	_road_ids.clear()
	var ks: Array = _roads.keys()
	ks.sort()
	for k: Variant in ks:
		_road_ids.append(String(k))


## What the next looks will ask for the first time: the roads he comes near, and near him all of them when the facts have turned.
func _look_ahead(lv: Node, pos: Vector3, T: float, radius_m: float) -> void:
	_to_draw.clear()
	if not draws_ahead:
		return
	if _real_t - _facts_t < FACTS_S - AHEAD_S:
		_facts_ahead = {}
	elif _facts_ahead.is_empty():
		_facts_ahead = _world_read(lv, T)["facts"]
	var key := RoadParties.facts_key(RoadLifeMix.doc(), _hash_of_doc(), _facts)
	var turned := RoadParties.facts_key(RoadLifeMix.doc(), _hash_of_doc(), _facts_ahead) if not _facts_ahead.is_empty() else key
	var p2 := Vector2(pos.x, pos.z)
	for id: String in _roads:
		var bb: Rect2 = (_roads[id] as Dictionary)["bbox"]
		if not bb.grow(radius_m + AHEAD_M).has_point(p2):
			continue
		var is_near := bb.grow(radius_m).has_point(p2)
		for dir in 2:
			if not is_near:
				_ask_ahead(id, dir, key, _facts)
			if turned != key:
				_ask_ahead(id, dir, turned, _facts_ahead)


func _ask_ahead(id: String, dir: int, key: int, facts: Dictionary) -> void:
	var k := "%s|%d|%d" % [id, dir, key]
	if not _drawn.has(k):
		_to_draw.append([id, dir, facts, k])


## AHEAD_US a frame; and when the facts are about to turn, never fewer than each frame left must take to be done by then: a machine
## whose seconds hold few frames has the same share in each, not all of it in the one that turns.
func _draw_ahead(lv: Node, dt: float) -> void:
	var least := 0
	if not _facts_ahead.is_empty():
		least = ceili(_to_draw.size() * dt / maxf(FACTS_S - (_real_t - _facts_t), dt))
	var until := Time.get_ticks_usec() + AHEAD_US
	while not _to_draw.is_empty() and (least > 0 or Time.get_ticks_usec() < until):
		least -= 1
		var e: Array = _to_draw.pop_back()
		if not _roads.has(e[0]):
			continue
		_drawn[e[3]] = true
		var r: Dictionary = _roads[e[0]]
		var ctx := ctx_for(lv, r)
		ctx["facts"] = e[2]
		RoadParties.came_on(RoadLifeMix.doc(), r, ctx, int(e[1]))


## The mix's document is read once a run; its hash goes into every road's key at every look.
func _hash_of_doc() -> int:
	var d := RoadLifeMix.doc()
	if not is_same(d, _doc_of):
		_doc_of = d
		_doc_hash = d.hash()
	return _doc_hash


## Danger on the road nearest `pos` (0..1) from what travellers fled there lately.
func danger_on_road(lv: Node, pos: Vector3) -> float:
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
	return {"doc_hash": _hash_of_doc(), "seed": _seed(s), "T": T, "knob": knob_of(s), "facts": _facts, "market_every": clk.market_day_every if clk != null else 7,
		"market_offset": clk.market_day_offset if clk != null else 6, "danger": log.danger_reports(slot, String(r["id"])),
		"pauses": pauses, "rain_now": _rain_now, "hard_now": _hard_now, "halts": _halts, "fled": fled, "chronicle": _chron.get(String(r["id"]), [])}


func roads(lv: Node) -> Dictionary:
	_ensure_roads(lv)
	return _roads


func near() -> Array:
	return _near


func party(sid: String) -> Dictionary:
	for p: Dictionary in _near:
		if String(p["sid"]) == sid:
			return p
	return {}


## Sets the world's facts directly (tests): skips the next reads for `hold_s` real seconds.
func set_facts(f: Dictionary, hold_s := 3600.0) -> void:
	_facts = f.duplicate()
	_facts_t = _real_t + hold_s - FACTS_S


## Cloud WE: what the weather asks of whoever is on the road (WeatherActs.shelter: &"", &"wet", &"hard") from valley
## minute `t`. In the wet those kinds that shelter stand at the verge; in hard weather all but the watch and the couriers.
func set_sky(asks: StringName, t: float) -> void:
	if (asks == &"hard") != _hard_now:
		set_rain(false, t)                 # a spell of its own: who waited in it is not who waits in the other
	_hard_now = asks == &"hard"
	set_rain(asks != &"", t)


## Rain starts or stops at valley minute `t` (set_sky does this; tests may too).
func set_rain(on: bool, t: float) -> void:
	if on and _rain_open < 0.0:
		_rain_open = t
	elif not on and _rain_open >= 0.0:
		_pauses.append([_rain_open, t, _hard_now])
		if _pauses.size() > 8:
			_pauses = _pauses.slice(_pauses.size() - 8)
		_rain_open = -1.0
	_rain_now = on


# ------------------------------------------------------------------ the world

func _world_read(lv: Node, T: float) -> Dictionary:
	return WildWorldRead.read(lv.get(&"session"), _slot(lv), {"on_road": true, "klass": "arterial"}, {"hour": hour_of(lv), "now_min": T}, {}, WildEncounterDirector.doc())


func _read_world(lv: Node, pos: Vector3, T: float) -> void:
	var s: Object = lv.get(&"session")
	var read := _world_read(lv, T)
	_facts = (read.get("facts", {}) as Dictionary).duplicate()
	_world_names = ((read.get("ctx", {}) as Dictionary).get("names", {}) as Dictionary).duplicate()
	set_sky(WeatherActs.shelter(s), T)
	_read_chronicle(lv, T)


func _read_chronicle(lv: Node, T: float) -> void:
	_lv = weakref(lv)
	_chron.clear()
	var s: Object = lv.get(&"session")
	var ch: Object = s.get(&"chronicle") if s != null else null
	if ch == null or not ch.has_method(&"get_settlements"):
		return
	_home_sid = _town_sid(lv)
	_errand_seed = _seed(s)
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
	if not _net.is_empty():
		_country_parties(ch, view_v as Object, bound, names, T)
		return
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
	var d := RoadLifeMix.doc()
	var seen := {}
	if absf(T - _country_t) < WATCHED_MIN:         # hours that passed at once (a night, a wait) he watched nobody through
		for p: Dictionary in _near:
			if bool(p.get("chronicle", false)):
				seen[int(p.get("chronicle_id", 0))] = true
	_country_t = T
	var vox := {}
	for st_v: Variant in ch.call(&"get_settlements"):
		if st_v is Dictionary:
			vox[int((st_v as Dictionary)["id"])] = Vector2(float((st_v as Dictionary).get("x", 0)), float((st_v as Dictionary).get("z", 0)))
	var cps: Array = []
	if vw != null and vw.has_method(&"get_active_caravans"):
		for c: Variant in vw.call(&"get_active_caravans"):
			if c is Dictionary:
				var cd: Dictionary = (c as Dictionary).duplicate()
				cd["kind"] = "caravan"
				cps.append(cd)
	if ch.has_method(&"get_parties"):
		for p_v: Variant in ch.call(&"get_parties"):
			if p_v is Dictionary and String((p_v as Dictionary).get("kind", "")) == "army":
				cps.append(p_v)
	var kept := {}
	for id: int in seen:
		if _under_way.has(id):
			kept[id] = _under_way[id]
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
	_under_way = kept
	_errands = _read_errands(ch, vox, names, T)
	_trades = TradeRuns.on_the_road(_trade_pairs, d, _net, _errand_seed, T, names, func(pr: Dictionary) -> String: return String(_stopped(pr)["why"]), _trade_kept)
	for id: int in _trades:
		for rec: Dictionary in _trades[id]:
			(_chron.get_or_add(rec["road"], []) as Array).append(rec)
	for id: int in _errands:
		for rec: Dictionary in _errands[id]:
			(_chron.get_or_add(rec["road"], []) as Array).append(rec)
	var ids: Array = kept.keys()
	ids.sort()
	for id: int in ids:
		for rec: Dictionary in kept[id]:
			if not _chron.has(rec["road"]):
				_chron[rec["road"]] = []
			(_chron[rec["road"]] as Array).append(rec)


## Cloud U: those whom a matter of the wider world brings over this country's roads (WorldErrands).
func _read_errands(ch: Object, vox: Dictionary, names: Dictionary, T: float) -> Dictionary:
	var by := {}
	var who := func(pid: int) -> String:
		if by.is_empty() and pid != 0:
			for n: Dictionary in ch.call(&"get_notables", 0):
				by[int(n["id"])] = String(n["name"])
		return String(by.get(pid, ""))
	return WorldErrands.under_way(ch, RoadLifeMix.doc(), _net, vox, _home_vox, names, _errand_seed, T, who, _errand_days)


## All of them on the roads now: {id: [its record on each road]}.
func errands() -> Dictionary:
	return _errands


static var planted_hear_at_once := false      # test plant: no first evening's quiet, and no one a day

## Whoever he passes in a town tells him once of those on the roads, so that he knows somebody is there to be met: one
## such notice a day, and none before ValleyFirstHour.road_news_open.
func _hear(lv: Node, pos: Vector3, T: float) -> void:
	var r: Dictionary = WorldErrands.doc().get("hear", {})
	var h := fposmod(T, 1440.0) / 60.0
	if (_errands.is_empty() and _trades.is_empty()) or h < float(r.get("from_h", 8)) or h >= float(r.get("to_h", 19)) or not _somebody_by(lv, pos, float(r.get("reach_m", 9.0))):
		return
	var fh := ValleyFirstHour.of(lv)
	var log := RoadLifeLog.of(lv.get(&"session"))
	var today := "trade:heard:%d" % floori(T / 1440.0)
	if not planted_hear_at_once and (fh != null and not fh.road_news_open() or not log.memory_of(_slot(lv), today).is_empty()):
		return
	var gone := LandDead.of(lv.get(&"session")).road
	for id: int in _errands:
		var recs: Array = _errands[id]
		var told := (recs[0] as Dictionary).duplicate()
		told["sid"] = String(told["sid"]) + ":heard"
		var on := errand_on(id, T)
		if on.is_empty() or gone.has(String((recs[0] as Dictionary)["sid"])) or not log.memory_of(_slot(lv), String(told["sid"])).is_empty() or not log.memory_of(_slot(lv), String((recs[0] as Dictionary)["sid"])).is_empty():
			continue
		log.remember(_slot(lv), told, "", T, int(_talk_doc().get("remember_cap", 64)))
		told["sid"] = today
		log.remember(_slot(lv), told, "", T, int(_talk_doc().get("remember_cap", 64)))
		ValleyFirstHour.tell(lv, _errand_word(on, "hear"), "story")
		return
	# A day without strangers: who brings what to this very town, or takes what it makes (one a day, each carter once).
	var hr: Dictionary = TradeRuns.doc().get("hear", {})
	if h < float(hr.get("from_h", 9)) or h >= float(hr.get("to_h", 17)) or not log.memory_of(_slot(lv), today).is_empty():
		return
	for id: int in _trades:
		var tr: Dictionary = (_trades[id] as Array)[0]
		var t: Dictionary = tr["trade"]
		if bool(t["back"]) or gone.has(String(tr["sid"])) or not _town_sid(lv) in [int(t["maker"]), int(t["buyer"])] or not log.memory_of(_slot(lv), String(tr["sid"])).is_empty():
			continue
		var note := tr.duplicate()
		note["sid"] = today
		log.remember(_slot(lv), note, "", T, int(_talk_doc().get("remember_cap", 64)))
		ValleyFirstHour.tell(lv, trade_word(tr, "hear"), "story")
		return


## Its record on the road it walks at `T`, with "s"; {} when it is on none.
func errand_on(id: int, T: float) -> Dictionary:
	for rec: Dictionary in _errands.get(id, []):
		var on := RoadParties.moving_min(RoadLifeMix.doc(), float(rec["t_at"]), T, true, false, [], float(_halts.get(String(rec["sid"]), 0.0)))
		var s := float(rec["s_at"]) + float(rec["heading"]) * RoadLifeMix.m_per_game_min(float(rec["speed_mps"])) * on
		if s >= 0.0 and s <= float((_roads.get(String(rec["road"]), {}) as Dictionary).get("len", 0.0)):
			var out := rec.duplicate()
			out["s"] = s
			return out
	return {}


func _errand_word(p: Dictionary, key: String) -> String:
	var d := WorldErrands.doc()
	var pw: Dictionary = d.get("people_words", {})
	var v := vars_of(p)
	v["people"] = String(pw.get("few" if int(p.get("people", 2)) <= 2 else "more", ""))
	if key == "hear" and bool(p.get("over", false)):
		return fill(String(d.get("hear_over", "")), v)
	var said: Dictionary = (d["kinds"] as Dictionary)[String(p["errand"])]
	return fill(String(said.get(key + "_none" if String(v.get("who", "")) == "" and said.has(key + "_none") else key, "")), v)


## One of the townsfolk who is about within `reach` metres.
static func _somebody_by(lv: Node, pos: Vector3, reach: float) -> bool:
	var ai: Variant = lv.get(&"ai_director")
	var res := (ai as Object).get(&"residents") as ValleyResidents if ai is Object and is_instance_valid(ai) else null
	for a: ValleyResidents.Agent in res.agents if res != null else []:
		if a.speaker != "" and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and a.pos.distance_to(pos) <= reach:
			return true
	var crowd := SettlementTalk.crowd_of(lv)
	for tw: SettlementCrowd.Town in crowd.towns if crowd != null else []:
		for c: SettlementCrowd.Agent in tw.agents if tw.live else []:
			if c.phase != SettlementCrowd.PH_INDOORS and c.age != "child" and c.pos2.distance_to(Vector2(pos.x, pos.z)) <= reach:
				return true
	return false


# ------------------------------------------------------------------ places that need each other (TradeRuns, docs/cloud/u/TRADE_ROADS.md)

func _plan_trade(lv: Node) -> void:
	var w: Object = lv.get(&"world")
	var reg: Variant = w.get(&"region") if w != null else null
	var dz: RegionDesign = (reg as Object).get(&"design") as RegionDesign if reg is Object and is_instance_valid(reg) else null
	if dz == null:
		return
	var s: Object = lv.get(&"session")
	var home := _town_sid(lv)
	for r: Dictionary in dz.settlement_recs + TradeRuns.parishes(dz.settlement_recs):      # the village last, as its whole parish: not a hamlet that bears its name
		_places_by_name[String(r.get("name", ""))] = r
	_trade_pairs = TradeRuns.pairs(dz.settlement_recs, {"settlement_id": home, "name": String(s.call(&"settlement_name", home)), "pos": Vector2.ZERO} if s != null and s.has_method(&"settlement_name") else {})
	for p: Dictionary in _trade_pairs:
		var bridge := false
		for leg: Dictionary in RoadRoutes.way(_net, String((_net["sids"] as Dictionary).get(int(p["from"]), "")), String((_net["sids"] as Dictionary).get(int(p["to"]), ""))):
			for b: Dictionary in dz.bridges:
				var bp: Variant = b["pos"]
				bridge = bridge or _dist_to_road(_roads[leg["road"]], Vector2(bp.x, bp.z) if bp is Vector3 else bp as Vector2) < 15.0
		p["bridge"] = bridge


## Why nobody sets out with this pair's load now, and where: {why: "" | a trouble of TownLife.crises_at | "flood", place}.
func _stopped(p: Dictionary) -> Dictionary:
	var lv: Node = _lv.get_ref() as Node if _lv != null else null
	if lv == null:
		return {"why": "", "place": ""}
	if bool(p.get("bridge", false)) and WeatherActs.river_state(lv.get(&"session")) == &"flood":
		return {"why": "flood", "place": ""}
	var vl := ValleyLife.of(lv)
	var tl := vl.provider("townlife") as TownLife if vl != null else null
	if tl != null:
		for side: Array in [["maker", "from"], ["buyer", "to"]]:
			var sid := int(p[side[1]])
			var here := tl.crises_at(lv, TownLife.VALLEY_SID if sid == _town_sid(lv) else "s%d" % sid)
			for c: String in ((TradeRuns.doc().get("stops", {}) as Dictionary).get(side[0], []) as Array):
				if c in here:
					return {"why": c, "place": String(p[side[1] + "_name"])}
	return {"why": "", "place": ""}


## What there is to say of this country's trade now, read once an hour: [{pair, why, place, level}]: a load that does not come (why), or one
## that is dear where it is lacked (level 1 to 3, by the very board the stalls sell from).
func trade_rows(lv: Node) -> Array:
	_ensure_roads(lv)
	_lv = weakref(lv)
	var s: Object = lv.get(&"session")
	if s == null or _trade_pairs.is_empty() or not s.has_method(&"price_board"):
		return []
	var hour := floori(now_min(lv) / 60.0)
	if int(_trade_said[0]) != hour:
		var rows: Array = []
		var boards := {}
		for p: Dictionary in _trade_pairs:
			var st := _stopped(p)
			var to := int(p["to"])
			if not boards.has(to):
				boards[to] = {}
				for g: Dictionary in (s.call(&"price_board", to) as Dictionary).get("goods", []):
					boards[to][String(g["theme_id"])] = float(g["index_ratio"])
			var lvl := TradeRuns.dear_level(float((boards[to] as Dictionary).get(p["good"], 1.0)))
			if String(st["why"]) != "" or lvl > 0:
				rows.append({"pair": p, "why": String(st["why"]), "place": String(st["place"]), "level": lvl})
		_trade_said = [hour, rows]
	return _trade_said[1]


## A town of this country by its name: its settlement record, {} for none (the journey's home is none).
func place_named(town: String) -> Dictionary:
	return _places_by_name.get(town, {})


## All carters of the country's trade who are on the roads now: {id: [its record on each road]}.
func trades() -> Dictionary:
	return _trades


## The road's everyday carter between two places of this country has the one's goods on his mules, and he says so where the other lacks them.
func _load_carter(p: Dictionary) -> void:
	var a: Dictionary = _places_by_name.get(String(p.get("from", "")), {})
	var goods: Array = a.get("makes", [])
	if goods.is_empty():
		return
	p["load"] = TradeRuns.ware_of(a, String(goods[0]))
	for q: Dictionary in _trade_pairs:
		if int(q["from"]) == int(a["settlement_id"]) and String(q["to_name"]) == String(p.get("to", "")):
			p["load"] = String(q["ware"])
			p["trade"] = {"i": int(q["i"]), "n": 0, "back": false, "good": String(q["good"]), "ware": String(q["ware"]), "maker": int(q["from"]), "buyer": int(q["to"]),
				"maker_name": String(q["from_name"]), "buyer_name": String(q["to_name"])}


## What a carter with a load says of it: `key` "body", or "hear" for whoever tells of him in town.
func trade_word(p: Dictionary, key: String) -> String:
	var d := TradeRuns.doc()
	var t: Dictionary = p["trade"]
	var v := TradeRuns.with_cap(vars_of(p).merged({"ware": String(t["ware"]), "load": String(p.get("load", "")), "from": String(t["maker_name"]), "to": String(t["buyer_name"])}, true))
	if key == "hear":
		return fill(String(d.get("hear_line", "")), v)
	var how := "out" if not bool(t["back"]) else ("back" if String(p.get("load", "")) != "" else "back_empty")
	return fill(TradeRuns.pick((d["body"] as Dictionary)[how], absi(int(p.get("id", 0))), int(t["n"])), v)


## The first time he asks a carter for news it is of his trade: why a load does not come, or where it is dear. "" when all is as it should be.
func _trade_news(lv: Node, p: Dictionary) -> String:
	if not p.has("trade") or "news" in (RoadLifeLog.of(lv.get(&"session")).memory_of(_slot(lv), String(p["sid"])).get("did", []) as Array):
		return ""
	var t: Dictionary = p["trade"]
	var best: Dictionary = {}
	for r: Dictionary in trade_rows(lv):
		var own := int(r["pair"]["i"]) == int(t["i"])
		if best.is_empty() or (own and int(best["pair"]["i"]) != int(t["i"])):
			best = r
	return trade_line(best, vars_of(p)) if not best.is_empty() else ""


static func trade_line(r: Dictionary, vars := {}) -> String:
	var n: Dictionary = TradeRuns.doc()["news"]
	var pr: Dictionary = r["pair"]
	var v := TradeRuns.with_cap(vars.merged({"ware": String(pr["ware"]), "from": String(pr["from_name"]), "to": String(pr["to_name"]), "place": String(r["place"])}, true))
	return fill(String((n["held"] as Dictionary).get(r["why"], "")) if String(r["why"]) != "" else TradeRuns.pick((n["dear"] as Array)[int(r["level"])], int(pr["i"]), 0), v)


## What a party sells: a trade carter his own load, at a price between the two towns' and never one that makes carrying it on for him pay.
func _pack(s: Object, p: Dictionary, bought: Dictionary) -> Array:
	if String(p.get("kind", "")) != "trade":
		return RoadParties.pack_of(RoadLifeMix.doc(), _seed(s), absi(int(p.get("id", 0))), bought)
	var t: Dictionary = p["trade"]
	var good := String(t["good"])
	var as_key := "%s@%d" % [good, int(t["n"])]          # his next trip is another load
	var left := int(TradeRuns.doc().get("stock", 3)) - int(bought.get(as_key, 0))
	if good == "" or left <= 0 or not s.has_method(&"price_board"):
		return []
	var cp: Array = []
	for sid: int in [int(t["maker"]), int(t["buyer"])]:
		for g: Dictionary in (s.call(&"price_board", sid) as Dictionary).get("goods", []):
			if String(g["theme_id"]) == good:
				cp.append(g)
	if cp.size() < 2:
		return []
	var price := maxi((int(cp[0]["shop_buy_cp"]) + int(cp[1]["shop_buy_cp"]) + 1) / 2, maxi(int(cp[0]["shop_sell_cp"]), int(cp[1]["shop_sell_cp"])) + 1)
	return [{"id": good, "words": String(p["load"]), "price": price, "stock": left, "bought_as": as_key}]


## What a caravan carries, the most of it first: "grain, cloth and salt"; "" when it goes empty.
static func load_words(man: Variant) -> String:
	if not (man is Dictionary):
		return ""
	var ks: Array = (man as Dictionary).keys().filter(func(k: Variant) -> bool: return float(man[k]) > 0.0)
	ks.sort_custom(func(a: Variant, b: Variant) -> bool: return float(man[a]) > float(man[b]) or (float(man[a]) == float(man[b]) and String(a) < String(b)))
	var gw: Dictionary = RoadLifeMix.doc().get("load_words", {})
	var w: Array = ks.slice(0, 3).map(func(k: Variant) -> String: return String(gw.get(String(k), String(k).replace("_", " "))))
	return "" if w.is_empty() else (String(w[0]) if w.size() == 1 else ", ".join(w.slice(0, -1)) + " and " + String(w[-1]))


## The country's roads as a net (RoadRoutes.graph), {} without the open country; and its plan.
func net() -> Dictionary:
	return _net


static func plan_of(lv: Node) -> Dictionary:
	var w: Variant = lv.get(&"world")
	var reg: Variant = (w as Object).get(&"region") if w is Object and w != null else null
	if reg is Object and is_instance_valid(reg) and (reg as Object).get(&"design") is RegionDesign:
		return ((reg as Object).get(&"design") as RegionDesign).plan
	return {}


## Every Chronicle party on this country's ways now: {chronicle id: [its record on each road]} (tests, the map).
func under_way() -> Dictionary:
	return _under_way


func _bound_caravans(lv: Node) -> Dictionary:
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
		if String(p.get("state", "")) in ["flee", "broken"]:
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


## Cloud WE (docs/cloud/we/fear.md): a beast of the wild near them. Who sees or hears it (BeastFear) is startled; then most run, to a door if one is
## near, else along the road away from it; who bears arms stands before it, and the Chronicle's own (a caravan has its guards) too. When it is over
## they go on from where they ran to. Called once a look, on the records as the model gives them.
func _beasts(lv: Node, pos: Vector3, T: float) -> void:
	var log := RoadLifeLog.of(lv.get(&"session"))
	var slot := _slot(lv)
	var fl: Dictionary = log.slot(slot)["fled"]
	var seen := {}
	for p: Dictionary in _near:
		var sid := String(p["sid"])
		var at: Vector3 = p["pos"]
		seen[sid] = true
		if stopped.has(sid):
			continue                                             # he has raised a hand to them: that is another fright (RoadFighters)
		if String(p["state"]) == "flee":
			p["beast"] = String((fl.get(sid, {}) as Dictionary).get("beast", ""))
			p["lamp_out"] = p["beast"] != "" and BeastFear.near(lv, at, BeastFear.num("lamp_m"), true).is_empty()
			continue
		var f: Dictionary = _fright.get(sid, {})
		if f.is_empty():
			var b := BeastFear.near(lv, at)
			if b.is_empty():
				continue
			f = {"since": _real_t, "beast": b, "calm": 0.0, "at": _real_t}
			_fright[sid] = f
		var still := BeastFear.near(lv, at, BeastFear.num("clear_m"), true)
		f["calm"] = float(f["calm"]) + _real_t - float(f["at"]) if still.is_empty() else 0.0
		f["at"] = _real_t
		if not still.is_empty():
			f["beast"] = still
		if float(f["calm"]) >= BeastFear.num("clear_s"):
			_fright.erase(sid)                                   # it has gone its way: they go theirs
			continue
		var stands := bool(p.get("chronicle", false)) or BeastFear.answer(String(p.get("role", ""))) == BeastFear.STAND
		if not stands and _real_t - float(f["since"]) >= BeastFear.num("startled_s"):
			_fright.erase(sid)
			_run_from(lv, p, T, f["beast"])
			continue
		var it: Vector3 = (f["beast"] as Dictionary)["pos"]
		p["state"] = "startled" if _real_t - float(f["since"]) < BeastFear.num("startled_s") else "stand"
		p["vel"] = Vector3.ZERO
		p["yaw"] = atan2(it.x - at.x, it.z - at.z)
	for sid: String in _fright.keys():
		if not seen.has(sid):
			_fright.erase(sid)
	# Whoever ran: when nothing is near them for a while they turn back to their way. Also those who are behind a door, and out of his sight.
	for sid: String in fl:
		var fd: Dictionary = fl[sid]
		if String(fd.get("beast", "")) == "" or fd.has("turn"):
			continue
		var where := _flown_to(lv, fd, T)
		if not where.is_finite() or Vector2(where.x - pos.x, where.z - pos.z).length() < 400.0 and not BeastFear.over(lv, where):
			_calm[sid] = 0.0
			continue
		_calm[sid] = float(_calm.get(sid, 0.0)) + TICK_S
		if float(_calm[sid]) >= BeastFear.num("clear_s"):
			_calm.erase(sid)
			_turn_back(lv, sid, fd, T, where)


## They run: the flight is a saved delta like any other, and is told like any other.
func _run_from(lv: Node, p: Dictionary, T: float, b: Dictionary) -> void:
	var log := RoadLifeLog.of(lv.get(&"session"))
	var slot := _slot(lv)
	var sid := String(p["sid"])
	var at: Vector3 = p["pos"]
	var h := float(p.get("heading", 1.0))
	var rp := road_point(_roads[String(p["road"])], float(p["s"]))
	var dir := (rp["d"] as Vector2) * h
	var on := BeastFear.away(at, Vector3(dir.x, 0.0, dir.y), b["pos"])
	var before: Dictionary = (log.slot(slot)["fled"] as Dictionary).get(sid, {})
	var fd := {"road": String(p["road"]), "t": T, "s": float(p["s"]), "heading": h * on, "mps": BeastFear.num("ride_mps" if bool(p.get("rides", false)) else "run_mps"),
		"beast": String(b["species"]), "lost": float(before.get("lost", 0.0))}
	var door := BeastFear.refuge(lv, at, b["pos"])
	if not door.is_empty():
		fd["door"] = [at.x, at.z, (door["pos"] as Vector3).x, (door["pos"] as Vector3).z]
	log.set_fled(slot, sid, fd)
	p["state"] = "flee"
	p["beast"] = fd["beast"]
	p["flee_mps"] = fd["mps"]
	_tell_flight(lv, p, T, String(b["species"]), "beast:%d" % int(b["id"]), BeastFear.word(String(b["species"])))


## Where one who ran is at `T` (INF: on no road this country has).
func _flown_to(lv: Node, fd: Dictionary, T: float) -> Vector3:
	var r: Dictionary = _roads.get(String(fd.get("road", "")), {})
	if r.is_empty():
		return Vector3.INF
	if fd.has("door"):
		var q := _to_door(fd, T)
		return Vector3(q.x, _ground(lv, q.x, q.y), q.y)
	var pt: Vector2 = road_point(r, _ran_to(r, fd, T))["p"]
	return Vector3(pt.x, _ground(lv, pt.x, pt.y), pt.y)


static func _ran_to(r: Dictionary, fd: Dictionary, T: float) -> float:
	return clampf(float(fd["s"]) + float(fd["heading"]) * RoadLifeMix.m_per_game_min(float(fd["mps"])) * maxf(0.0, T - float(fd["t"])), 0.0, float(r["len"]))


static func _to_door(fd: Dictionary, T: float) -> Vector2:
	var l: Array = fd["door"]
	var from := Vector2(float(l[0]), float(l[1]))
	return from.move_toward(Vector2(float(l[2]), float(l[3])), RoadLifeMix.m_per_game_min(float(fd["mps"])) * maxf(0.0, T - float(fd["t"])))


## It is over: from here its way goes on, and the minutes it lost are its own from now on.
func _turn_back(lv: Node, sid: String, fd: Dictionary, T: float, where: Vector3) -> void:
	var r: Dictionary = _roads[String(fd["road"])]
	var stood := float(fd["s"]) if fd.has("door") else _ran_to(r, fd, T)
	fd["turn"] = T
	BeastFear.got_away(lv, where, String(fd["beast"]))
	for p: Dictionary in parties_near(lv, where, 3000.0):
		if String(p["sid"]) == sid:
			fd["lost"] = float(fd["lost"]) + RoadParties.lost_min(p, stood)
			return


## Party `p` runs back the way it came. `what` is the danger; `key` (once per danger) reports it: the road thins,
## a toast, and the rumours hear of it.
func flee(lv: Node, p: Dictionary, T: float, what: String, key: String) -> void:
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
	_tell_flight(lv, p, T, what, key, String((td.get("danger_words", {}) as Dictionary).get(what, "danger")))     # words, not the encounter's id


func _tell_flight(lv: Node, p: Dictionary, T: float, what: String, key: String, words: String) -> void:
	if key == "" or _fled_enc.has(key):
		return
	_fled_enc[key] = true
	var log := RoadLifeLog.of(lv.get(&"session"))
	var slot := _slot(lv)
	var td := _talk_doc()
	var pp: Vector3 = p["pos"]
	log.add_danger(slot, {"road": String(p["road"]), "s": float(p["s"]), "x": pp.x, "z": pp.z, "t": T, "level": float(td.get("danger_level", 1.0)),
		"what": what}, int(td.get("danger_cap", 24)))
	var v := vars_of(p)
	v["what"] = words
	ValleyFirstHour.tell(lv, fill(String(td.get("toast_fled", "")), v), "road")   # the road's talk: paced
	var vl := ValleyLife.of(lv)
	var rum: Object = vl.provider("rumours") if vl != null else null
	if rum != null and rum.has_method(&"hear_event"):
		rum.call(&"hear_event", lv, {"kind": "travellers_fled", "pos": pp, "what": what, "road": String(p["road"]), "road_words": v.get("road", ""),
			"source": PROVIDER, "t": T})


# ------------------------------------------------------------------ roads

func _ensure_roads(lv: Node) -> void:
	var w: Object = lv.get(&"world")
	var wid := "%d:%d" % [w.get_instance_id(), _town_sid(lv)] if w != null else ""
	if wid == _roads_for and not _roads.is_empty():
		return
	RoadParties.forget()                             # another world, a load, a new journey: who set out is drawn anew
	_roads_for = wid
	_roads = build_roads(lv)
	_sync_road_ids()
	_net = {}
	_under_way = {}
	_errands = {}
	_errand_days = {}
	_trades = {}
	_trade_kept = {}
	_trade_said = [-1, []]
	_trade_pairs = []
	_places_by_name = {}
	var plan := plan_of(lv)
	if not plan.is_empty():
		_net = RoadRoutes.graph(_roads, plan)
		_plan_trade(lv)
	_facts_t = -INF                                  # another town's roads: the Chronicle's parties are read anew


## The town this ground was built as (ValleyWorld.settlement_id): the end the valley's roads start from. With the
## region on that is always Belorgard, wherever in the country the player stands; the session's active settlement is not.
static func _town_sid(lv: Node) -> int:
	var w: Object = lv.get(&"world")
	var sid := int(w.get(&"settlement_id")) if w != null and w.get(&"settlement_id") != null else 0
	var s: Object = lv.get(&"session")
	return sid if sid != 0 or s == null else int(s.get(&"active_settlement_id"))


## Every road the walked world has: Belorgard's (the windows RoadTraffic walks, so its keep-outs hold) and, with the
## region on, the region plan's roads named from their nodes.
func build_roads(lv: Node) -> Dictionary:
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
	var pts: PackedVector2Array = r["pts"]
	var best := INF
	for i in range(1, pts.size()):
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i]).distance_to(p))
	return best


## A party's place in the world: on the right of the road as it walks, at the verge when it camps or shelters.
func _world_place(lv: Node, r: Dictionary, p: Dictionary) -> void:
	var vd := _view_doc()
	var rp := road_point(r, float(p["s"]))
	var dir: Vector2 = (rp["d"] as Vector2) * float(p.get("heading", 1.0))
	var right := Vector2(-dir.y, dir.x)
	var off := float(vd.get("lane_offset_m", 1.0))
	match String(p.get("state", "")):
		"camp": off = float(vd.get("camp_m", 6.0))
		"shelter": off = float(vd.get("verge_m", 4.5))
		"moving", "halt":
			if float(_aside.get(String(p.get("sid", "")), -INF)) > _real_t:
				off += float(_talk_doc().get("aside_m", 1.0))
	var q: Vector2 = (rp["p"] as Vector2) + right * off
	if String(p.get("state", "")) in ["camp", "shelter"]:      # not on a wild place's own ground, where the road's other side is free
		var other := (rp["p"] as Vector2) - right * off
		if _on_a_place(lv, q) and not _on_a_place(lv, other):
			q = other
	var fd: Dictionary = (RoadLifeLog.of(lv.get(&"session")).slot(_slot(lv))["fled"] as Dictionary).get(String(p["sid"]), {}) if String(p.get("state", "")) == "flee" else {}
	if fd.has("door"):                                         # to a door, and in
		var l: Array = fd["door"]
		q = _to_door(fd, now_min(lv))
		dir = (Vector2(float(l[2]), float(l[3])) - Vector2(float(l[0]), float(l[1]))).normalized()
		p["inside"] = q.distance_to(Vector2(float(l[2]), float(l[3]))) < 0.3
	p["pos"] = Vector3(q.x, _ground(lv, q.x, q.y), q.y)
	p["yaw"] = atan2(dir.x, dir.y)
	var sp := 0.0
	match String(p.get("state", "")):
		"moving": sp = float(p.get("speed_mps", 1.0))     # valley metres per valley minute x valley minutes per real second
		"flee": sp = float(p.get("flee_mps", _talk_doc().get("flee_speed_mps", 2.6)))
	p["vel"] = Vector3(dir.x, 0.0, dir.y) * sp


## Where the player stands as party `p` sees him: (metres before it, metres to its right).
static func _in_its_way(p: Dictionary, bp: Vector3, pos: Vector3) -> Vector2:
	var to := Vector2(pos.x - bp.x, pos.z - bp.z)
	var dir := Vector2(sin(float(p.get("yaw", 0.0))), cos(float(p.get("yaw", 0.0))))
	return Vector2(to.dot(dir), to.dot(Vector2(-dir.y, dir.x)))


## Whether `q` lies on a wild place's own ground (WaysideLife.ground_of), worked out once for each day's plan of the places.
func _on_a_place(lv: Node, q: Vector2) -> bool:
	var vl := ValleyLife.of(lv)
	var pl := vl.provider("places") as ValleyPlaces if vl != null else null
	if pl == null:
		return false
	if not is_same(pl.plan_list, _place_plan):
		_place_plan = pl.plan_list
		_place_grounds = WaysideLife.grounds_of(pl)
	return WaysideModel.in_other_town(q, _place_grounds)


# ------------------------------------------------------------------ the card

func open_card(lv: Node, p: Dictionary) -> Dictionary:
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
	elif p.has("trade"):
		return _present_talk(lv, trade_word(p, "body"))
	elif not prior.is_empty():
		body = String(td.get("body_again_met", ""))
	elif p.has("errand"):
		return _present_talk(lv, _errand_word(p, "over" if bool(p.get("over", false)) else "body"))
	return _present_talk(lv, fill(body, v))


## Lane N waking (docs/cloud/n/reach/waking.md): the party `p` answered on another system's card: "news", "help" or
## "threaten", with all that the choice does here (purse, standing, the law, memory, flight). Returns choose()'s record.
func answer(lv: Node, p: Dictionary, choice_id: String) -> Dictionary:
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
	RoadLifeLog.of(lv.get(&"session")).set_fled(_slot(lv), String(p["sid"]), {"road": String(p["road"]), "t": now_min(lv), "s": -1.0e6, "heading": -1.0})
	_near = _near.filter(func(q: Dictionary) -> bool: return String(q["sid"]) != String(p["sid"]))


## Lane N waking: the world's facts and the Chronicle's parties are read again now (after hours that passed at once).
func read_now(lv: Node, pos: Vector3) -> void:
	_ensure_roads(lv)
	_facts_t = _real_t
	_read_world(lv, pos, now_min(lv))


func _present_talk(lv: Node, body: String) -> Dictionary:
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
		{"k": String(td.get("fact_count", "")), "v": str(int(p.get("troops", p.get("people", 1))))},
	]
	if String(p.get("load", "")) != "":
		facts.append({"k": String(td.get("fact_load", "")), "v": String(p["load"])})
	_ensure_card(lv, slot)
	last_card = {"title": fill(String(td.get("title", "")), v), "subtitle": fill(String(td.get("subtitle", "")), v), "body": body,
		"facts": facts, "choices": choices, "show_hints": true, "realm_material": "manuscript"}
	return _card.present(last_card)


func _present_trade(lv: Node, body: String) -> Dictionary:
	var slot := _slot(lv)
	var s: Object = lv.get(&"session")
	var p := _talk
	var td := _talk_doc()
	var v := vars_of(p)
	_talk_mode = "trade"
	var bought: Dictionary = RoadLifeLog.of(s).memory_of(slot, String(p["sid"])).get("bought", {}) as Dictionary
	var pack := _pack(s, p, bought)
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
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "RoadLifeCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(lv, id))
	_card_slot = slot
	_card.bind(lv.get(&"hud_orchestrator"), slot)


func _card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


## The player's answer on the card. Returns {ok, choice, text, money_delta, ...}.
func choose(lv: Node, choice_id: String) -> Dictionary:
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
		for it: Dictionary in _pack(s, p, bought):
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
		log.note_bought(slot, String(p["sid"]), String(item.get("bought_as", good)))
		log.remember(slot, p, "trade", T, cap)
		var vv := v.duplicate()
		vv["good"] = String(item["words"])
		out["text"] = fill(String(td.get("trade_bought", "")), vv)
		_present_trade(lv, out["text"])
		last_outcome = out
		return out
	match choice_id:
		"greet":
			out["text"] = fill(_greeting(td, p) if not harmed else String(td.get("reply_harmed", "")), v)
		"news":
			if harmed:
				return {"ok": false, "error": "they will not talk to you"}
			out["text"] = _news(lv, p, v)
		"way":
			var nth := int(_way_told.get_or_add(String(p["sid"]), _way_told.size()))      # who he asks next says it otherwise
			out["text"] = SeatWays.way_line(fill(String(td.get("reply_way", "")), v), lv, p.get("pos", Vector3.ZERO), nth)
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
	log.remember(slot, p, choice_id, T, cap)
	_present_talk(lv, out["text"])
	last_outcome = out
	return out


## Of one who was killed on the road (RoadDead): the first time he asks them for news. "" when there is nothing of that kind, or they have told it.
func _killing_news(lv: Node, p: Dictionary) -> String:
	var s: Object = lv.get(&"session")
	if s == null or "news" in (RoadLifeLog.of(s).memory_of(_slot(lv), String(p["sid"])).get("did", []) as Array):
		return ""
	return LandDead.of(s).road.told(String(p["sid"]), String(p.get("road", "")), TownMemory.tick_of(s))


func _news(lv: Node, p: Dictionary, v: Dictionary) -> String:
	if p.has("errand") and not bool(p.get("over", false)):
		return _errand_word(p, "news")
	var kd := _killing_news(lv, p)
	if kd != "":
		return kd
	var tn := _trade_news(lv, p)
	if tn != "":
		return tn
	var vl := ValleyLife.of(lv)
	var hm := ValleyHamlets.road_line(lv, String(p["sid"]))      # cloud MQ: what came of a hamlet's matter
	if hm != "":
		return hm
	var dl := RoadDen.road_line(lv, String(v.get("name", "")))      # cloud W: beasts have stopped a cart by the town, or he ended it
	if dl != "":
		return dl
	var th := TownMemory.of(lv.get(&"session")).on_the_road(_slot(lv), String(p["sid"]), TownMemory.tick_of(lv.get(&"session")))      # cloud X: a theft in a town he comes from
	if not th.is_empty() and SettlementVoice.road_line(th) != "":
		return SettlementVoice.road_line(th)
	var nr := RealmNews.road_line(lv.get(&"session"), int((lv.get(&"session") as Object).get(&"active_settlement_id")) if lv.get(&"session") != null else 0, String(p["sid"]), _state_told)      # cloud PR: who rules, who wed whom, who was heard
	if nr != "":
		return nr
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
	var d := RoadLifeMix.doc()
	var td := _talk_doc()
	var spec: Dictionary = RoadLifeMix.kinds(d).get(String(p.get("kind", "")), (d.get("chronicle", {}) as Dictionary).get(String(p.get("kind", "")), {}))
	if String(p.get("kind", "")) == "trade":
		spec = TradeRuns.doc()["party"]
	if p.has("errand"):
		spec = (WorldErrands.doc()["kinds"] as Dictionary)[String(p["errand"])]
	var names: Array = p.get("names", []) as Array
	var kw := String(spec.get("words", p.get("kind", "")))
	var r: Dictionary = _roads.get(String(p.get("road", "")), {})
	var rn: Dictionary = WildEncounterDirector.doc().get("road_names", {}) as Dictionary
	var left := absf(float(p.get("dist_m", 0.0)) - float(p.get("s", 0.0))) if float(p.get("heading", 1.0)) > 0.0 else float(p.get("s", 0.0)) + float(r.get("inner_dist_m", 0.0))
	if p.has("ends_m"):                              # on a way over several roads: to the end of the way
		var on_road := float(p.get("s", 0.0)) if float(p.get("heading", 1.0)) > 0.0 else float(r.get("len", 0.0)) - float(p.get("s", 0.0))
		left = maxf(0.0, float((p["ends_m"] as Array)[1]) - float((p["ends_m"] as Array)[0]) - on_road)
	var dw: Dictionary = td.get("distance_words", {}) as Dictionary
	var dist := String(dw.get("near", "")) if left < 500.0 else String(dw.get("far", "")).replace("{km}", "%.1f" % (left / 1000.0))      # in the middle of a sentence: no capital
	var greet := _greet_line(p)
	var out := {"name": String(names[0]) if not names.is_empty() else "", "kind": kw, "kind_cap": kw.capitalize() if kw != "" else "",
		"from": String(p.get("from", "")), "to": String(p.get("to", "")), "road": String(rn.get(String(p.get("road", "")), r.get("words", r.get("inner_words", "")))),
		"dist": dist, "help_cost": "%d %s" % [int(d.get("help_cost", 3)), String(d.get("money_word", ""))], "greet": greet,
		"realm": "", "enemy": "", "place": "", "home": String(r.get("inner_words", ""))}
	if String(out["road"]) == "":
		out["road"] = String(rn.get("", ""))
	for k: String in ["realm", "enemy", "place"]:
		out[k] = String(_world_names.get(k, ""))
	if p.has("errand"):
		out["place"] = String(p.get("from", ""))
		out["who"] = String(p.get("who", "")).trim_suffix(" of " + String(p.get("from", "")))
	return out


func _greet_line(p: Dictionary) -> String:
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


## What this party answers to a greeting: its own words, the same each time, not those of the last one he met (QA AUDIT_1).
static func _greeting(td: Dictionary, p: Dictionary) -> String:
	var said: Array = td.get("reply_greet", [])
	return String(said[absi(hash(String(p.get("sid", "")))) % said.size()]) if not said.is_empty() else ""


static func fill(t: String, v: Dictionary) -> String:
	return WildEncounterDirector.fill(t, v)


# ------------------------------------------------------------------ money, standing, the law

func _pay(s: Object, slot: int, delta: int) -> int:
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
	if view != null and is_instance_valid(view) and view.has_body(String(p["sid"])):
		return view.body_pos(String(p["sid"]))
	return p.get("pos", Vector3.INF)


func _party_by_target(t: Dictionary) -> Dictionary:
	var id := String(t.get("id", ""))
	if not id.begins_with(ID_PREFIX):
		return {}
	return party(id.trim_prefix(ID_PREFIX))


func _look_fwd(lv: Node) -> Vector3:
	var cam: Variant = lv.get_viewport().get_camera_3d() if lv.is_inside_tree() else null
	if cam is Camera3D and is_instance_valid(cam):
		return -(cam as Camera3D).global_transform.basis.z
	var pa: Variant = lv.get(&"player_actor")
	if pa is Object and &"face_yaw" in (pa as Object):
		var y := float((pa as Object).get(&"face_yaw"))
		return Vector3(sin(y), 0.0, cos(y))
	return Vector3.FORWARD


static func knob_of(s: Object) -> float:
	var ks := RoadLifeMix.knob_spec(RoadLifeMix.doc())
	var v := float(_JourneyKnobs.overrides_of(s).get(String(ks.get("override_key", "")), ks.get("default", 1.0))) if s != null else float(ks.get("default", 1.0))
	return RoadLifeMix.clamp_knob(RoadLifeMix.doc(), v)


static func money_of(s: Object, slot: int) -> int:
	return WildEncounters.money_of(s, slot)


static func _seed(s: Object) -> int:
	return int(s.get(&"world_seed")) if s != null else 1


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot")) if lv != null else 0


static func _clock(lv: Node) -> ValleyClock:
	var ad: Variant = lv.get(&"ai_director")
	if ad is Object and ad != null and is_instance_valid(ad):
		var clk: Variant = (ad as Object).get(&"clock")
		if clk is ValleyClock:
			return clk
	return null


static func now_min(lv: Node) -> float:
	return WildEncounters.now_min(lv)


static func hour_of(lv: Node) -> float:
	return WildEncounters.hour_of(lv)


## The ground under (x, z) anywhere in the walked world: the valley's own landscape answers only for Belorgard's
## square; out in the country it is the world's (the region's page, or its design while the page is not built).
static func _ground(lv: Node, x: float, z: float) -> float:
	var w: Object = lv.get(&"world")
	if w != null and is_instance_valid(w) and w.has_method(&"ground_y_at"):
		return float(w.call(&"ground_y_at", x, z))
	return WildEncounters._ground(lv, x, z, 0.0)


static func _talk_doc() -> Dictionary:
	return RoadLifeMix.doc().get("talk", {}) as Dictionary


static func _view_doc() -> Dictionary:
	return RoadLifeMix.doc().get("view", {}) as Dictionary


static func _places_doc() -> Dictionary:
	return RoadLifeMix.doc().get("places", {}) as Dictionary


func _toast(lv: Node, text: String) -> void:
	if _no_card:
		return
	if text == "":
		return
	var hud: Variant = lv.get(&"hud")
	if hud is Object and hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)
