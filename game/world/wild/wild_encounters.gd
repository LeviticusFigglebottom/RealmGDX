class_name WildEncounters
extends RefCounted
## Cloud Y part 1: the ValleyLife provider "wild". Encounters on the valley's roads and in the wild, drawn from the
## live world (WildWorldRead -> WildEncounterDirector), met with the interact key, answered on the shared
## interaction card, and remembered (WildEncounterLog, the town's talk, the law, the realm's standing).
##
##   on_valley_tick   watches the local player. Outside Belorgard's streets (pacing.town_clear_m from the market
##                    cross) every pacing.check_m walked is one check; when the director says one is due, the
##                    encounter is placed pacing.place_ahead_m ahead along the road the player walks (or ahead of
##                    him in the wild), with placeholder bodies when the valley draws (never headless).
##   interact         "[E] Speak with the toll-takers" (the kind's prompt) opens the card: the scene, the facts
##                    (money carried, their number, the hour), 3-5 choices with their price and risk in the hint.
##   a choice         money (the one ledger of it), time (the clock runs on: ValleyOrientation.pass_minutes), wounds,
##                    goods, standing with the realm that holds the place (FactionLedger via
##                    ProgressionWorld.dispatch_deed), a deed in Belorgard's PersonStore (ValleyDeeds.record, told to
##                    the watch captain, the innkeeper or the priest, so the law and the town's talk answer), a
##                    rumour in the slot's rumour list, a journal line, and the slot's encounter log. "Fight" with
##                    people spawns real bodies through ValleyCombatEncounters.spawn_battle_fighter (the bandits'
##                    own spawn and CombatBrain); each one the player kills is a Kill deed (self-defence against
##                    outlaws, murder against the watch). Beasts and the dead are fought by odds (no beast bodies
##                    through that spawn yet: see docs/cloud/y/ENCOUNTERS.md).
##   left behind      an encounter not spoken to wanders off after pacing.lifetime_min game minutes or when the
##                    player is pacing.leave_behind_m away; that too is logged ("passed") and talked of.
##   save and load    the encounter waiting (or being fought) is saved with the slot's log and stands again after a load
##                    (_sync_live, _take_up); one already answered is not.
## Other providers may offer `encounter_hooks(lv, pos)`; the hook's source hears `on_encounter_outcome`.
## Per player slot (lv.local_slot); state lives in the session's WildEncounterLog. No raw RNG: RealmRng only.

const _E := preload("res://people/people_enums.gd")
const _JourneyKnobs := preload("res://core/journey_knobs.gd")
const _Defeat := preload("res://scenes/valley/valley_defeat.gd")

const PROVIDER := "wild"
const ID_PREFIX := "wild:"
## A frame step longer than this is a teleport or a load, not a walk.
const TELEPORT_M := 20.0
## Junctions of two roads closer than this are a crossroads; a player within CROSSROADS_NEAR_M of one is at it.
const JUNCTION_M := 6.0
const CROSSROADS_NEAR_M := 25.0
const LATE_WORDS_S := 30.0            # overdue: only words just gone keep a meeting away
## A placed encounter never lands closer to the player than this (it is ahead, not on top of him).
const MIN_AHEAD_M := 12.0
## Spacing of placeholder bodies around the encounter's centre.
const BODY_SPACING_M := 1.3

var _by_road := {}                   # place id -> [how far its words reach], or [] when they reach no road (place_edges_m)
var last_outcome: Dictionary = {}
var last_draw: Dictionary = {}

var _live: Dictionary = {}          # slot -> live encounter Dictionary
var _last_pos: Dictionary = {}      # slot -> Vector3
var _trip_seen: Dictionary = {}     # slot -> [world instance id, last trip's arrival tick]
var _next_check: Dictionary = {}    # slot -> walked_m at which the next check falls
var _last_s: Dictionary = {}        # slot -> [road, s]
var _roads: Dictionary = {}         # road id -> {pts, cum, klass, s0, s1}
var _junctions: Array = []          # Vector2
var _roads_for: int = 0             # instance id of the world the cache belongs to
var _card: InteractionCardPresenter = null
var _card_slot := -1


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, _pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q154(lv, _pos, _fwd)
	ValleyLife.QE("wild_encounters.interact_candidates", _qt)
	return _qr


func interact_candidates_q154(lv: Node, _pos: Vector3, _fwd: Vector3) -> Array:
	var e: Dictionary = _live.get(_slot(lv), {})
	if e.is_empty() or String(e.get("state", "")) != "waiting":
		return []
	return [{"id": ID_PREFIX + str(int(e["id"])), "pos": e["pos"], "reach": float(_pacing().get("reach_m", 4.5)), "fixed": true}]


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q154(lv, t)
	ValleyLife.QE("wild_encounters.interact_prompt", _qt)
	return _qr


func interact_prompt_q154(lv: Node, t: Dictionary) -> String:
	var e: Dictionary = _live.get(_slot(lv), {})
	if e.is_empty() or ID_PREFIX + str(int(e["id"])) != String(t.get("id", "")):
		return ""
	return WildEncounterDirector.fill(String(_texts(String(e["kind"])).get("prompt", "")), e["vars"])


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q154(lv, t)
	ValleyLife.QE("wild_encounters.use_interact_target", _qt)
	return _qr


func use_interact_target_q154(lv: Node, t: Dictionary) -> bool:
	var e: Dictionary = _live.get(_slot(lv), {})
	if e.is_empty() or ID_PREFIX + str(int(e["id"])) != String(t.get("id", "")) or String(e["state"]) != "waiting":
		return false
	e["seen"] = true      # met: only then is their leaving told (AUDIT_2 PLAY_1 B7: within 35 m was still "never met")
	open_card(lv)
	return true


func on_valley_tick(lv: Node, _dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q154(lv, _dt)
	ValleyLife.QE("wild_encounters.on_valley_tick", _qt)


func on_valley_tick_q154(lv: Node, _dt: float) -> void:
	var s: Object = lv.get(&"session")
	var pa: Variant = lv.get(&"player_actor")
	if s == null or not (pa is Node3D) or not is_instance_valid(pa):
		return
	var slot := _slot(lv)
	var log := WildEncounterLog.of(s)
	var st := log.slot(slot)
	var pos: Vector3 = (pa as Node3D).global_position
	var now := now_min(lv)
	now = _sync_live(lv, log, slot, now)             # a load brings its own encounter, or nobody
	if float(st["last_min"]) < 0.0 or now < float(st["last_min"]):
		st["last_min"] = now                         # a new journey, or the valley clock went back (a load)
	WildEvening.seen(st, now)
	var p := _pacing()
	var prev: Vector3 = _last_pos.get(slot, Vector3.INF)
	_last_pos[slot] = pos
	log.add_play(slot, _dt)                          # the slot's play clock (the no-repeat window runs on it)
	var town := town_at(lv, pos)
	var in_town := bool(town["in_town"])
	if in_town and int(town["town_idx"]) > 0:         # an outlying town: the road out of it starts quiet
		log.hold(slot, WildEncounterDirector.hold_s(WildEncounterDirector.doc(), "town", rate_of(s)))
	if in_town and int(town["town_idx"]) >= 0 and not overdue(lv):        # and out of every town of the wide country, home's too
		log.hold(slot, WildEncounterDirector.calm(WildEncounterDirector.doc(), "hold_leave_s", rate_of(s)))
	var jumped := false
	if prev.is_finite():
		var step := Vector2(pos.x - prev.x, pos.z - prev.z).length()
		jumped = step >= TELEPORT_M
		if not in_town and not jumped:
			st["walked_m"] = float(st["walked_m"]) + step
	# A trip, also when it sets the body down near where it stood (a hamlet's valley is built on the same ground):
	# the world was rebuilt, or the road's last trip changed.
	var w_v: Variant = lv.get(&"world")
	var wid := (w_v as Object).get_instance_id() if w_v is Object and is_instance_valid(w_v) else 0
	var rt := ValleyRoadTravel.find(lv)
	var trip_key := int(rt.last_trip.get("tick_to", -1)) if rt != null else -1
	var seen_k: Array = _trip_seen.get(slot, [wid, trip_key])
	if int(seen_k[0]) != wid or int(seen_k[1]) != trip_key:
		jumped = true
	_trip_seen[slot] = [wid, trip_key]
	# One encounter at a time with the road (lane W, OWNERS.md): while the slot's road party from a trip stands,
	# it is the encounter. Nothing is drawn, and its time and place count as the last encounter, so the quiet
	# stretch runs from when it is resolved.
	var party := road_party_of(lv, slot)
	if not party.is_empty():
		st["last_m"] = st["walked_m"]
		st["last_min"] = now
		st["last_play_s"] = float(st.get("play_s", 0.0))
	if _live.has(slot):
		var e: Dictionary = _live[slot]
		if String(e["state"]) == "waiting" and (jumped or not party.is_empty()):
			_leave_behind(lv, slot, e)      # a trip carried the body away: they were left behind, untold
			return
		_tick_live(lv, slot, pos, now)
		return
	if in_town or not party.is_empty():
		return
	var walked := float(st["walked_m"])
	var cm := float(p.get("check_m", 15.0))
	if not _next_check.has(slot):
		_next_check[slot] = walked + cm
	if walked < float(_next_check[slot]):
		return
	_next_check[slot] = walked + cm
	var busy := road_busy(lv, rate_of(s))
	if busy != "":
		last_draw = {"kind": "", "reason": busy, "from": pos}
		return
	check(lv, pos, now)
	last_draw["from"] = pos                         # where the player stood for this check


## Nothing but the road's everyday life has had words for pacing.overdue_s (towns asleep, roads empty): then a town near by is
## no reason to wait any longer.
static func overdue(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = overdue_q154(lv)
	ValleyLife.QE("wild_encounters.overdue", _qt)
	return _qr


static func overdue_q154(lv: Node) -> bool:
	return ValleyLife.of(lv).quiet.since_deed() >= float(_pacing().get("overdue_s", INF))


## Somebody's words were up a moment ago, or a town or a place by the road is just ahead (the wide country only): nobody is set down now.
static func road_busy(lv: Node, rate: float) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = road_busy_q154(lv, rate)
	ValleyLife.QE("wild_encounters.road_busy", _qt)
	return _qr


static func road_busy_q154(lv: Node, rate: float) -> String:
	if not is_country(lv):
		return ""
	var q := ValleyLife.of(lv).quiet
	var d := WildEncounterDirector.doc()
	var late := overdue(lv)
	if q.since_words() < (LATE_WORDS_S if late else WildEncounterDirector.calm(d, "hold_words_s", rate)):
		return "words"
	if late:
		return ""
	return "ahead" if q.near_ahead(WildEncounterDirector.calm(d, "hold_ahead_m", rate)) else ""


## Metres until the words of each place by a road can be heard, for the places looked at so far: one more is measured each call.
func place_edges_m(lv: Node, places: ValleyPlaces, pos: Vector3) -> PackedFloat32Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedFloat32Array = place_edges_m_q154(lv, places, pos)
	ValleyLife.QE("wild_encounters.place_edges_m", _qt)
	return _qr


func place_edges_m_q154(lv: Node, places: ValleyPlaces, pos: Vector3) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var measured := false
	for r: Dictionary in places.plan_list:
		var id := String(r["id"])
		var at: Vector3 = r["pos"]
		if not _by_road.has(id):
			if measured:
				continue
			measured = true
			var reach := places.reach_of(id)
			_by_road[id] = [reach] if String(r["poi"]) != "site:farmstead" and float(place_info(lv, at)["dist"]) <= reach else []
		var far: Array = _by_road[id]
		if not far.is_empty():
			out.append(maxf(0.0, Vector2(at.x - pos.x, at.z - pos.z).length() - float(far[0])))
	return out


## Metres to the edge of each town (Belorgard first), 0 inside; the same circles as town_at.
static func town_edges_m(lv: Node, pos: Vector3) -> PackedFloat32Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedFloat32Array = town_edges_m_q154(lv, pos)
	ValleyLife.QE("wild_encounters.town_edges_m", _qt)
	return _qr


static func town_edges_m_q154(lv: Node, pos: Vector3) -> PackedFloat32Array:
	var clear := float(_pacing().get("town_clear_m", 85.0))
	var xz := Vector2(pos.x, pos.z)
	var out := PackedFloat32Array([maxf(0.0, xz.length() - clear)])
	for t: Dictionary in towns(lv):
		var c: Vector2 = t["pos"]
		if c.length() >= 1.0:
			out.append(maxf(0.0, xz.distance_to(c) - float(t["radius_m"])))
	return out


# ------------------------------------------------------------------ drawing and placing

## One check at `pos`: asks the director, places what it draws. Returns the director's answer.
func check(lv: Node, pos: Vector3, now: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = check_q154(lv, pos, now)
	ValleyLife.QE("wild_encounters.check", _qt)
	return _qr


func check_q154(lv: Node, pos: Vector3, now: float) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var log := WildEncounterLog.of(s)
	var st := log.slot(slot)
	var d := WildEncounterDirector.doc()
	var seed := _seed(s)
	var rate := rate_of(s) * scout_rate(s, slot)   # cloud SK: scouting.encounter_rate_mult
	var view := {"walked_m": st["walked_m"], "now_min": now, "last_m": st["last_m"], "last_min": st["last_min"],
		"checks": st["checks"], "memory": st["memory"], "play_s": float(st.get("play_s", 0.0)), "last_play_s": float(st.get("last_play_s", 0.0)),
		"hold_until_s": float(st.get("hold_until_s", 0.0)), "eager": (INF if overdue(lv) else float(d["pacing"].get("country_eager", 1.0))) if is_country(lv) else 1.0}
	var place := place_info(lv, pos)
	_track_direction(slot, place)
	var asked := WildEncounterDirector.due(d, view, rate, seed, slot)
	var own := WildEvening.turn(st, asked, float(asked["p"]),
		_JourneyKnobs.overrides_of(s), seed, log.barred(slot, _pacing()))      # the world's own meeting, while it is owed
	var du := own
	st["checks"] = int(st["checks"]) + 1
	if not bool(du["due"]):
		last_draw = {"kind": "", "reason": du["reason"]}
		return last_draw
	# Where they would stand, and the ground there: the facts are read at that spot (its biome, its nearest town),
	# on the road the player walks. In the country nothing is set down inside a town's pad.
	var at := place_ahead(lv, place)
	var here := place
	if is_country(lv):
		here = place_info(lv, at)
		if bool(here["in_town"]):
			last_draw = {"kind": "", "reason": "town_ahead"}
			return last_draw
		if bool(place.get("on_road", false)):          # set down along the road he walks: that road, not a nearer one
			for k: String in ["road", "klass", "road_kind", "on_road", "s", "s_dir", "dir"]:
				if place.has(k):
					here[k] = place[k]
	var read := read_world(lv, here)
	var hooks := collect_hooks(lv, pos)
	var barred := log.barred(slot, _pacing())
	var wts := WildEncounterDirector.weights(d, read["facts"], hooks, barred)
	var ordinary := WildEncounterDirector.pick(wts, seed, slot, int(view["checks"]))
	var kind := String(own["kind"]) if String(own["kind"]) != "" else ordinary
	last_draw = {"kind": kind, "reason": "drawn" if kind != "" else "nothing_fits", "weights": wts, "facts": read["facts"],
		"barred": barred, "ground": ground_of(here, at, pos)}
	if kind == "":
		return last_draw
	var e := _make(lv, kind, read, place, WildEncounterDirector.hook_for(kind, hooks), int(view["checks"]), now, at)
	if e.is_empty():
		last_draw["reason"] = "nothing_to_cast"
		return last_draw
	e["ground"] = last_draw["ground"]
	WildEvening.placed(st, kind)
	if kind != ordinary:
		WildEvening.stands_for(st, ordinary)
	log.remember(slot, kind, _pacing())
	st["last_m"] = st["walked_m"]
	st["last_min"] = now
	st["last_play_s"] = float(st.get("play_s", 0.0))
	_live[slot] = e
	_build_bodies(lv, e)
	return last_draw


## Lane N waking (docs/cloud/n/reach/waking.md): a party another system knows to be at `at` (the outlaw chief's men, the
## watch on its round) stands there as the slot's encounter, met already: `kind`, the `hook` whose source hears the
## outcome, `count` of them (0: as the kind casts). One at a time: {} while another stands.
func stand_at(lv: Node, kind: String, hook: Dictionary, at: Vector3, count := 0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = stand_at_q154(lv, kind, hook, at, count)
	ValleyLife.QE("wild_encounters.stand_at", _qt)
	return _qr


func stand_at_q154(lv: Node, kind: String, hook: Dictionary, at: Vector3, count := 0) -> Dictionary:
	var slot := _slot(lv)
	var pa: Variant = lv.get(&"player_actor")
	if _live.has(slot) or not (pa is Node3D) or not road_party_of(lv, slot).is_empty():
		return {}
	var log := WildEncounterLog.of(lv.get(&"session"))
	var st := log.slot(slot)
	var place := place_info(lv, (pa as Node3D).global_position)
	var n := int(st["checks"])
	st["checks"] = n + 1
	var e := _make(lv, kind, read_world(lv, place), place, hook, n, now_min(lv), at)
	if e.is_empty():
		return {}
	if count > 0:
		(e["cast"] as Dictionary)["count"] = count
		(e["vars"] as Dictionary)["count"] = count
		(e["vars"] as Dictionary)["count_word"] = _count_word(count)
	e["met"] = true
	e["ground"] = ground_of(place, at, (pa as Node3D).global_position)
	log.remember(slot, kind, _pacing())
	st["last_m"] = st["walked_m"]
	st["last_min"] = now_min(lv)
	st["last_play_s"] = float(st.get("play_s", 0.0))
	_live[slot] = e
	_build_bodies(lv, e)
	return e


## Lane N waking: the party that stood here never saw him and goes on: traced as passed.
func pass_by(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	pass_by_q154(lv)
	ValleyLife.QE("wild_encounters.pass_by", _qt)


func pass_by_q154(lv: Node) -> void:
	var slot := _slot(lv)
	var e: Dictionary = _live.get(slot, {})
	if not e.is_empty() and String(e["state"]) == "waiting":
		_leave_behind(lv, slot, e)


## The facts at `place` for the local slot.
func read_world(lv: Node, place: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = read_world_q154(lv, place)
	ValleyLife.QE("wild_encounters.read_world", _qt)
	return _qr


func read_world_q154(lv: Node, place: Dictionary) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var p := _pacing()
	var clock := {"hour": hour_of(lv), "now_min": now_min(lv)}
	return WildWorldRead.read(s, slot, place, clock, WildEncounterLog.of(s).traces(slot, int(p.get("trace_window", 8))), WildEncounterDirector.doc())


## Hooks from every other provider that offers them (villains, places, ...).
func collect_hooks(lv: Node, pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = collect_hooks_q154(lv, pos)
	ValleyLife.QE("wild_encounters.collect_hooks", _qt)
	return _qr


func collect_hooks_q154(lv: Node, pos: Vector3) -> Array:
	var out: Array = []
	var vl := ValleyLife.of(lv)
	if vl == null:
		return out
	for n: String in vl.provider_names():
		var p: Object = vl.provider(n)
		if n == PROVIDER or p == null or not p.has_method(&"encounter_hooks"):
			continue
		var hs: Variant = p.call(&"encounter_hooks", lv, pos)
		if hs is Array:
			for h: Variant in hs:
				if h is Dictionary:
					var hd: Dictionary = (h as Dictionary).duplicate(true)
					if String(hd.get("source", "")) == "":
						hd["source"] = n
					out.append(hd)
	out.append_array(JourneyWilds.road_hooks(JourneyWilds.rules_of(lv.get(&"session")), _dark(hour_of(lv))))
	return out


static func _dark(hour: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _dark_q154(hour)
	ValleyLife.QE("wild_encounters._dark", _qt)
	return _qr


static func _dark_q154(hour: float) -> bool:
	return hour >= WildWorldRead.NIGHT_FROM_H or hour < WildWorldRead.NIGHT_TO_H


## What the director would draw here and now if the stretch were over (tests, the dev overlay): {kind, weights}.
func peek(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = peek_q154(lv)
	ValleyLife.QE("wild_encounters.peek", _qt)
	return _qr


func peek_q154(lv: Node) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var pa: Node3D = lv.get(&"player_actor")
	var place := place_info(lv, pa.global_position)
	var read := read_world(lv, place)
	var st := WildEncounterLog.of(s).slot(slot)
	var wts := WildEncounterDirector.weights(WildEncounterDirector.doc(), read["facts"], collect_hooks(lv, pa.global_position),
		WildEncounterLog.of(s).barred(slot, _pacing()))
	return {"kind": WildEncounterDirector.pick(wts, _seed(s), slot, int(st["checks"])), "weights": wts, "facts": read["facts"]}


func _make(lv: Node, kind: String, read: Dictionary, place: Dictionary, hook: Dictionary, n: int, now: float, at := Vector3.INF) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _make_q154(lv, kind, read, place, hook, n, now, at)
	ValleyLife.QE("wild_encounters._make", _qt)
	return _qr


func _make_q154(lv: Node, kind: String, read: Dictionary, place: Dictionary, hook: Dictionary, n: int, now: float, at := Vector3.INF) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var d := WildEncounterDirector.doc()
	var spec: Dictionary = (d.get("kinds", {}) as Dictionary).get(kind, {})
	var ctx: Dictionary = read["ctx"]
	var c := WildEncounterDirector.cast_hook(WildEncounterDirector.cast(d, kind, ctx, _seed(s), slot, n), hook)
	var cs: Dictionary = spec.get("cast", {})
	if (cs.has("monster") and String(c.get("monster", "")) == "") or (cs.has("quarry") and String(c.get("quarry", "")) == ""):
		return {}
	var st := WildEncounterLog.of(s).slot(slot)
	var id := int(st["seq"])
	st["seq"] = id + 1
	var e := {"id": id, "kind": kind, "state": "waiting", "born_min": now, "road": String(place.get("road", "")),
		"pos": at if at.is_finite() else place_ahead(lv, place), "cast": c, "hook": hook, "facts": read["facts"], "fighters": [], "nodes": [],
		"met": false}
	e["vars"] = _vars(lv, kind, spec, c, read, hook)
	return e


func _vars(lv: Node, kind: String, spec: Dictionary, c: Dictionary, read: Dictionary, hook: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _vars_q154(lv, kind, spec, c, read, hook)
	ValleyLife.QE("wild_encounters._vars", _qt)
	return _qr


func _vars_q154(lv: Node, kind: String, spec: Dictionary, c: Dictionary, read: Dictionary, hook: Dictionary) -> Dictionary:
	var s: Object = lv.get(&"session")
	var d := WildEncounterDirector.doc()
	var w: Dictionary = d.get("words", {})
	var facts: Dictionary = read["facts"]
	var v: Dictionary = (read["ctx"] as Dictionary).get("names", {}).duplicate()
	var count := int(c.get("count", 1))
	v["count"] = count
	v["count_word"] = _count_word(count)
	v["people"] = String(spec.get("who", kind))
	v["who"] = String(spec.get("who", kind))
	v["money"] = String(w.get("money_word", ""))
	var money := money_of(s, _slot(lv))
	for a: Variant in (spec.get("amounts", {}) as Dictionary).keys():
		v[String(a)] = WildEncounterDirector.amount((spec["amounts"] as Dictionary)[a], money)
	for key: String in ["species", "quarry"]:
		var sid := String(c.get(key if key == "quarry" else "monster", ""))
		if sid == "":
			continue
		var sw := WildEncounterDirector.species_words(sid)
		var pl := String(sw["plural"]) if count != 1 or key == "quarry" else String(sw["name"])
		if key == "species":
			v["species"] = sw["name"]
			v["species_pl"] = pl
			v["species_low"] = String(sw["name"]).to_lower()
			v["species_pl_low"] = pl.to_lower()
			var low := String(sw["name"]).to_lower()
			v["species_a_low"] = ("an " if low.substr(0, 1) in ["a", "e", "i", "o", "u"] else "a ") + low
		else:
			v["quarry"] = sw["name"]
			v["quarry_pl"] = pl
		v["tell"] = WildEncounterDirector.species_tell(sid)
	if not v.has("tell"):
		v["tell"] = ""
	var tx: Dictionary = spec.get("texts", {})
	v["wanted"] = String(tx.get("wanted", "")) if float(facts.get("infamy", 0.0)) > 0.0 else String(tx.get("not_wanted", ""))
	v["news"] = _news(w, facts, v)
	var elog := WildEncounterLog.of(s)
	var told := WildEvening.echo_of(elog.slot(_slot(lv))) if elog != null else ""      # what came of the world's own meeting
	if told != "" and not WildEvening.is_own(kind):
		v["news"] = told
		v["echo"] = told
	for k: Variant in (hook.get("facts", {}) as Dictionary).keys():
		if String(k) == "species":                     # an id, not a word: cast_hook has cast it, its name is set above
			continue
		v[String(k)] = (hook["facts"] as Dictionary)[k]
	return v


static func _news(w: Dictionary, facts: Dictionary, v: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _news_q154(w, facts, v)
	ValleyLife.QE("wild_encounters._news", _qt)
	return _qr


static func _news_q154(w: Dictionary, facts: Dictionary, v: Dictionary) -> String:
	var parts: Array = []
	if float(facts.get("war", 0.0)) > 0.0:
		parts.append(WildEncounterDirector.fill(String(w.get("news_war", "")), v))
	if float(facts.get("famine_near", 0.0)) > 0.0:
		parts.append(WildEncounterDirector.fill(String(w.get("news_famine", "")), v))
	if parts.is_empty():
		var key := "news_none" if float(facts.get("war", 0.0)) > 0.0 else "news_peace"
		if float(facts.get("wild_world", 0.0)) >= 0.99:
			key = "news_wild"                      # peace is not the news where the wild is at its worst (cloud PR)
		elif key == "news_peace" and float(facts.get("war_elsewhere", 0.0)) > 0.0:
			key = "news_far_war"
		parts.append(String(w.get(key, "")))
	return " ".join(PackedStringArray(parts))


static func _count_word(n: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _count_word_q154(n)
	ValleyLife.QE("wild_encounters._count_word", _qt)
	return _qr


static func _count_word_q154(n: int) -> String:
	var words := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight"]
	return String(words[n]) if n >= 0 and n < words.size() else str(n)


# ------------------------------------------------------------------ the road under the player

## {road, klass, road_kind, dist, s, dir (Vector2 along the road), on_road, crossroads, in_town, pos}; in the country
## (REALM_REGION=1) also {country, biome, town_idx, town_sid, town_m}.
func place_info(lv: Node, pos: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = place_info_q154(lv, pos)
	ValleyLife.QE("wild_encounters.place_info", _qt)
	return _qr


func place_info_q154(lv: Node, pos: Vector3) -> Dictionary:
	_ensure_roads(lv)
	var p := _pacing()
	var xz := Vector2(pos.x, pos.z)
	var best := {"road": "", "dist": INF, "s": 0.0, "dir": Vector2.ZERO, "klass": ""}
	for id: String in _roads.keys():
		var r: Dictionary = _roads[id]
		var pts: PackedVector2Array = r["pts"]
		var cum: PackedFloat32Array = r["cum"]
		for i in range(1, pts.size()):
			var a := pts[i - 1]
			var b := pts[i]
			var ab := b - a
			var l2 := maxf(ab.length_squared(), 0.0001)
			var t := clampf((xz - a).dot(ab) / l2, 0.0, 1.0)
			var q := a + ab * t
			var dd := xz.distance_to(q)
			if dd < float(best["dist"]):
				best = {"road": id, "dist": dd, "s": cum[i - 1] + ab.length() * t, "dir": ab.normalized(), "klass": String(r["klass"])}
	var on_road := float(best["dist"]) <= float(p.get("road_near_m", 16.0))
	if not on_road:
		best["road"] = ""
		best["klass"] = ""
	best["on_road"] = on_road
	best["road_kind"] = String(_roads[best["road"]].get("kind", "")) if on_road else ""
	var town := town_at(lv, pos)
	best["in_town"] = bool(town["in_town"])
	if is_country(lv):
		# The ground under him in the country: its biome and the nearest town (the world's hamlet places).
		best["country"] = true
		best["biome"] = biome_at(lv, pos.x, pos.z)
		for k: String in ["town_idx", "town_sid", "town_m"]:
			best[k] = town[k]
	var cross := false
	for j: Variant in _junctions:
		if xz.distance_to(j as Vector2) <= CROSSROADS_NEAR_M:
			cross = true
	best["crossroads"] = cross
	best["pos"] = pos
	return best


## Where the encounter stands: place_ahead_m further along the road in the direction the player walks (away from
## town when he has not moved along it yet), or ahead of him in the wild.
func place_ahead(lv: Node, place: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = place_ahead_q154(lv, place)
	ValleyLife.QE("wild_encounters.place_ahead", _qt)
	return _qr


func place_ahead_q154(lv: Node, place: Dictionary) -> Vector3:
	var p := _pacing()
	var ahead := float(p.get("place_ahead_m", 26.0))
	var pos: Vector3 = place["pos"]
	var out := Vector2(pos.x, pos.z)
	var road := String(place.get("road", ""))
	if road != "" and _roads.has(road):
		var r: Dictionary = _roads[road]
		var s := float(place["s"])
		var dir := float(place.get("s_dir", 1.0))
		var s0 := float(r["s0"]) + 2.0
		var s1 := float(r["s1"]) - 2.0
		var target := clampf(s + dir * ahead, s0, s1)
		if absf(target - s) < MIN_AHEAD_M:
			target = clampf(s - dir * ahead, s0, s1)
		out = _road_xz(r, target)
	else:
		var pa: Node3D = lv.get(&"player_actor")
		var yaw := float(pa.get(&"face_yaw")) if pa != null and (&"face_yaw" in pa) else 0.0
		out += Vector2(sin(yaw), cos(yaw)) * ahead
	return Vector3(out.x, _ground(lv, out.x, out.y, pos.y), out.y)


## The way the player walks along his road (+1 away from the road's start, -1 back), from his last check there.
func _track_direction(slot: int, place: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_track_direction_q154(slot, place)
	ValleyLife.QE("wild_encounters._track_direction", _qt)


func _track_direction_q154(slot: int, place: Dictionary) -> void:
	var road := String(place.get("road", ""))
	if road == "":
		return
	var s := float(place["s"])
	var last: Array = _last_s.get(slot, [])
	place["s_dir"] = 1.0
	if last.size() == 3 and String(last[0]) == road:
		place["s_dir"] = float(last[2])
		if absf(s - float(last[1])) > 0.5:
			place["s_dir"] = signf(s - float(last[1]))
	_last_s[slot] = [road, s, float(place["s_dir"])]


static func _road_xz(r: Dictionary, s: float) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _road_xz_q154(r, s)
	ValleyLife.QE("wild_encounters._road_xz", _qt)
	return _qr


static func _road_xz_q154(r: Dictionary, s: float) -> Vector2:
	var pts: PackedVector2Array = r["pts"]
	var cum: PackedFloat32Array = r["cum"]
	for i in range(1, pts.size()):
		if cum[i] >= s:
			var seg := maxf(cum[i] - cum[i - 1], 0.0001)
			return pts[i - 1].lerp(pts[i], clampf((s - cum[i - 1]) / seg, 0.0, 1.0))
	return pts[pts.size() - 1]


func _ensure_roads(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_ensure_roads_q154(lv)
	ValleyLife.QE("wild_encounters._ensure_roads", _qt)


func _ensure_roads_q154(lv: Node) -> void:
	var w: Object = lv.get(&"world")
	var wid := w.get_instance_id() if w != null else 0
	if wid == _roads_for and not _roads.is_empty():
		return
	_roads_for = wid
	_roads.clear()
	_by_road.clear()
	_junctions.clear()
	var tr: Object = null
	var ad: Variant = lv.get(&"ai_director")
	if ad is Object and ad != null and is_instance_valid(ad):
		tr = (ad as Object).get(&"traffic")
	if tr != null and is_instance_valid(tr):
		var rd: Dictionary = tr.get(&"roads")
		for id: String in rd.keys():
			var r: Dictionary = rd[id]
			_roads[id] = {"pts": r["pts"], "cum": r["cum"], "klass": String(r.get("klass", "")), "s0": float(r.get("s0", 0.0)), "s1": float(r.get("s1", r.get("len", 0.0)))}
		for stp: Variant in tr.call(&"stop_roster"):
			if String((stp as Dictionary).get("kind", "")) == "signpost":
				var sp: Vector3 = (stp as Dictionary)["pos"]
				_junctions.append(Vector2(sp.x, sp.z))
	elif w != null and w.get(&"landscape") != null:
		var spl: Dictionary = (w.get(&"landscape") as Object).get(&"road_splines")
		for id: String in spl.keys():
			var pts: PackedVector2Array = spl[id]
			if pts.size() < 2:
				continue
			var cum := PackedFloat32Array()
			cum.resize(pts.size())
			for i in range(1, pts.size()):
				cum[i] = cum[i - 1] + pts[i].distance_to(pts[i - 1])
			_roads[id] = {"pts": pts, "cum": cum, "klass": "", "s0": 0.0, "s1": cum[cum.size() - 1]}
	_add_country_roads(lv)
	# Where two roads meet (away from the market cross, where every road begins).
	var ids: Array = _roads.keys()
	ids.sort()
	for i in ids.size():
		for k in range(i + 1, ids.size()):
			var pa: PackedVector2Array = (_roads[ids[i]] as Dictionary)["pts"]
			var pb: PackedVector2Array = (_roads[ids[k]] as Dictionary)["pts"]
			for q: Vector2 in [pa[0], pa[pa.size() - 1]]:
				if q.length() < 1.0:
					continue
				for m in range(1, pb.size()):
					if Geometry2D.get_closest_point_to_segment(q, pb[m - 1], pb[m]).distance_to(q) <= JUNCTION_M:
						_junctions.append(q)
						break
			for q2: Vector2 in [pb[0], pb[pb.size() - 1]]:
				if q2.length() < 1.0:
					continue
				for m2 in range(1, pa.size()):
					if Geometry2D.get_closest_point_to_segment(q2, pa[m2 - 1], pa[m2]).distance_to(q2) <= JUNCTION_M:
						_junctions.append(q2)
						break


## The country's own roads (REALM_REGION=1): the region plan's roads outside the basin (the basin's are the traffic
## roads above), each with its plan kind and the class data/surfacing/wild_encounters.json gives that kind; the plan's
## junction nodes are crossroads.
func _add_country_roads(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_add_country_roads_q154(lv)
	ValleyLife.QE("wild_encounters._add_country_roads", _qt)


func _add_country_roads_q154(lv: Node) -> void:
	var dz := design_of(lv)
	if dz == null:
		return
	var plan: Variant = dz.get(&"plan")
	if not (plan is Dictionary):
		return
	var cfg: Dictionary = WildEncounterDirector.doc().get("country", {})
	var classes: Dictionary = cfg.get("road_class", {})
	for rd_v: Variant in ((plan as Dictionary).get("roads", []) as Array):
		if not (rd_v is Dictionary) or bool((rd_v as Dictionary).get("basin", false)):
			continue
		var rd: Dictionary = rd_v
		var pts := PackedVector2Array(rd.get("points", PackedVector2Array()))
		if pts.size() < 2:
			continue
		var cum := PackedFloat32Array()
		cum.resize(pts.size())
		for i in range(1, pts.size()):
			cum[i] = cum[i - 1] + pts[i].distance_to(pts[i - 1])
		var kind := String(rd.get("kind", ""))
		_roads[String(rd["id"])] = {"pts": pts, "cum": cum, "klass": String(classes.get(kind, kind)), "kind": kind, "s0": 0.0,
			"s1": cum[cum.size() - 1]}
	var jk: Array = cfg.get("junction_node_kinds", [])
	for nd_v: Variant in ((plan as Dictionary).get("nodes", []) as Array):
		if nd_v is Dictionary and String((nd_v as Dictionary).get("kind", "")) in jk and (nd_v as Dictionary).get("pos") is Vector2:
			_junctions.append((nd_v as Dictionary)["pos"] as Vector2)


func junctions(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = junctions_q154(lv)
	ValleyLife.QE("wild_encounters.junctions", _qt)
	return _qr


func junctions_q154(lv: Node) -> Array:
	_ensure_roads(lv)
	return _junctions.duplicate()


func roads(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = roads_q154(lv)
	ValleyLife.QE("wild_encounters.roads", _qt)
	return _qr


func roads_q154(lv: Node) -> Dictionary:
	_ensure_roads(lv)
	return _roads


# ------------------------------------------------------------------ the live encounter

func live_of(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = live_of_q154(slot)
	ValleyLife.QE("wild_encounters.live_of", _qt)
	return _qr


func live_of_q154(slot: int) -> Dictionary:
	return _live.get(slot, {})


## The save's side of the live encounter: the log reads it from here when a save is made, and what a load brought is
## taken up on the first tick after it. Keeps what the save needs and only the valley knows: the age, the fighters.
## Returns the minute it is: a load turns the sky at once but the valley clock reads the sky after this tick, so it is
## asked again here (an age worked out from the hour of the journey left behind would be hours off).
func _sync_live(lv: Node, log: WildEncounterLog, slot: int, now: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _sync_live_q154(lv, log, slot, now)
	ValleyLife.QE("wild_encounters._sync_live", _qt)
	return _qr


func _sync_live_q154(lv: Node, log: WildEncounterLog, slot: int, now: float) -> float:
	log.hold_live(_live)
	if log.has_loaded(slot):
		var ad: Variant = lv.get(&"ai_director")
		if ad is Object and is_instance_valid(ad) and (ad as Object).get(&"clock") is ValleyClock:
			((ad as Object).get(&"clock") as ValleyClock).advance(0.0)
			now = now_min(lv)
		_take_up(lv, slot, log.take_loaded(slot), now)
	var e: Dictionary = _live.get(slot, {})
	if e.is_empty():
		return now
	e["age_min"] = maxf(0.0, now - float(e["born_min"]))
	if not e.has("sid"):
		e["sid"] = _sid(lv)
	if String(e["state"]) == "fighting":
		var stand: Dictionary = {}
		var targets := _targets(lv)
		for fid: Variant in e["fighters"]:
			var f: Dictionary = targets.get(String(fid), {})
			if f.is_empty() or String(f.get("state", "")) == "flee":
				stand[fid] = {"gone": true}
			else:
				stand[fid] = {"hp_m": roundi(float(f.get("hp", 0.0)) * 1000.0), "at": f.get("pos", e["pos"])}
				var on := SpellField.pack(f)                # cloud SK magic: what spells left on him, and a caster's Will
				if not on.is_empty():
					stand[fid]["spells"] = on
				var fc := FoeCaster.of(f)
				if fc != null:
					stand[fid]["will_m"] = roundi(fc.will * 1000.0)
					stand[fid]["dry"] = fc.dry
		e["stand"] = stand
	return now


## A load happened: whoever stood on the road of the journey left behind goes, unrecorded (that journey is not this
## one), and the saved encounter stands where it stood. A fight goes on with those who still stood, as hurt as they
## were and where they were: the dead stay dead and the choice is not paid or booked again.
func _take_up(lv: Node, slot: int, row: Dictionary, now: float) -> void:
	var _qt := ValleyLife.QB()
	_take_up_q154(lv, slot, row, now)
	ValleyLife.QE("wild_encounters._take_up", _qt)


func _take_up_q154(lv: Node, slot: int, row: Dictionary, now: float) -> void:
	var cur: Dictionary = _live.get(slot, {})
	if _on_the_field(lv, cur) and RealmRng.canonical_json(WildEncounterLog.pack_live(cur)) == RealmRng.canonical_json(row):
		return                                          # a load that failed put the same journey back: its fight goes on
	_clear(lv, slot)
	for d: Dictionary in [_last_pos, _trip_seen, _next_check, _last_s]:
		d.erase(slot)                                   # the walk starts from where the save puts him down
	var e := WildEncounterLog.unpack_live(row)
	if e.is_empty() or _spec(String(e["kind"])).is_empty():
		return
	e["born_min"] = now - float(e["age_min"])
	_live[slot] = e
	if not is_country(lv) and int(e["sid"]) != _sid(lv):
		_leave_behind(lv, slot, e)                      # saved on arrival in another town's valley, on the same ground
	elif String(e["state"]) == "fighting":
		_resume_fight(lv, slot, e)
	else:
		_build_bodies(lv, e)


func _resume_fight(lv: Node, slot: int, e: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_resume_fight_q154(lv, slot, e)
	ValleyLife.QE("wild_encounters._resume_fight", _qt)


func _resume_fight_q154(lv: Node, slot: int, e: Dictionary) -> void:
	var c: Dictionary = {}
	for c_v: Variant in choices_of(_spec(String(e["kind"])), e):
		if String((c_v as Dictionary).get("id", "")) == ("fight" if String(e["fight_choice"]) == AMBUSH else String(e["fight_choice"])):      # cloud SK act
			c = c_v
	var rows: Array = e["rows"]
	e.erase("rows")
	e["fight_won"] = c.get("won", {})
	e["dead"] = {}
	var want := 0
	for i in rows.size():
		var fid := _fighter_id(slot, e, i)
		(e["fighters"] as Array).append(fid)
		if bool((rows[i] as Dictionary).get("dead", false)):
			e["dead"][fid] = true
		elif not bool((rows[i] as Dictionary).get("gone", false)):
			want += 1
	if want > 0 and _spawn_fighters(lv, slot, e, rows).is_empty():
		_leave_behind(lv, slot, e)                      # no field to stand them on: not a fight won


## Whether the encounter's fighters are on the field now, the fallen too.
static func _on_the_field(lv: Node, e: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _on_the_field_q154(lv, e)
	ValleyLife.QE("wild_encounters._on_the_field", _qt)
	return _qr


static func _on_the_field_q154(lv: Node, e: Dictionary) -> bool:
	var targets := _targets(lv)
	for fid: Variant in e.get("fighters", []):
		if targets.has(String(fid)):
			return true
	return false


static func _targets(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _targets_q154(lv)
	ValleyLife.QE("wild_encounters._targets", _qt)
	return _qr


static func _targets_q154(lv: Node) -> Dictionary:
	var ce: Variant = lv.get(&"combat_encounters")
	return (ce as Object).get(&"_targets_by_id") if ce is Object and is_instance_valid(ce) else {}


static func _sid(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _sid_q154(lv)
	ValleyLife.QE("wild_encounters._sid", _qt)
	return _qr


static func _sid_q154(lv: Node) -> int:
	var s: Object = lv.get(&"session")
	return int(s.get(&"active_settlement_id")) if s != null else 0


func _tick_live(lv: Node, slot: int, pos: Vector3, now: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_live_q154(lv, slot, pos, now)
	ValleyLife.QE("wild_encounters._tick_live", _qt)


func _tick_live_q154(lv: Node, slot: int, pos: Vector3, now: float) -> void:
	var e: Dictionary = _live[slot]
	var p := _pacing()
	var ep: Vector3 = e["pos"]
	var dist := Vector2(pos.x - ep.x, pos.z - ep.z).length()
	match String(e["state"]):
		"waiting":
			if now - float(e["born_min"]) > float(p.get("lifetime_min", 180.0)):
				_wander_off(lv, slot, e, true)      # they left on their own: told, if they were seen
			elif dist > float(p.get("leave_behind_m", 120.0)):
				_wander_off(lv, slot, e, false)     # he walked on past them: he knows, nothing to tell
		"fighting":
			_tick_fight(lv, slot, e, pos)
		_:
			if dist > float(p.get("done_clear_m", 40.0)) or now - float(e.get("done_min", now)) > float(p.get("corpse_min", 30.0)):
				_clear(lv, slot)


func _wander_off(lv: Node, slot: int, e: Dictionary, tell := true) -> void:
	var _qt := ValleyLife.QB()
	_wander_off_q154(lv, slot, e, tell)
	ValleyLife.QE("wild_encounters._wander_off", _qt)


func _wander_off_q154(lv: Node, slot: int, e: Dictionary, tell := true) -> void:
	var tx := _texts(String(e["kind"]))
	var rum := WildEncounterDirector.fill(String(tx.get("rumour_seen", "")), e["vars"])
	_trace(lv, slot, e, "passed", "passed", rum, 0, "")
	if tell and bool(e.get("met", false)):         # QA audits 1 and 2: their leaving is told only to one who spoke with them
		ValleyFirstHour.tell(lv, WildEncounterDirector.fill(String((WildEncounterDirector.doc().get("words", {}) as Dictionary).get("toast_wandered", "")), e["vars"]), "road")   # the road's talk: paced
	_notify_hook(lv, e, "passed", {"outcome": "passed"})
	_clear(lv, slot)


## Left behind by a trip (fast travel set the body down elsewhere): traced as passed, with no "moved on" toast
## on arrival somewhere else.
func _leave_behind(lv: Node, slot: int, e: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_leave_behind_q154(lv, slot, e)
	ValleyLife.QE("wild_encounters._leave_behind", _qt)


func _leave_behind_q154(lv: Node, slot: int, e: Dictionary) -> void:
	_trace(lv, slot, e, "passed", "passed", "", 0, "")
	_notify_hook(lv, e, "passed", {"outcome": "passed"})
	_clear(lv, slot)


## The road party lane W staged for the slot on arrival from a trip ({} when none stands).
static func road_party_of(lv: Node, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = road_party_of_q154(lv, slot)
	ValleyLife.QE("wild_encounters.road_party_of", _qt)
	return _qr


static func road_party_of_q154(lv: Node, slot: int) -> Dictionary:
	var rt := ValleyRoadTravel.find(lv)
	var party: Dictionary = rt.party_of(slot) if rt != null else {}
	return party if String(party.get("stage", "")) in ["open", "fight"] else {}


func _clear(lv: Node, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_clear_q154(lv, slot)
	ValleyLife.QE("wild_encounters._clear", _qt)


func _clear_q154(lv: Node, slot: int) -> void:
	var e: Dictionary = _live.get(slot, {})
	for n: Variant in e.get("nodes", []):
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	var ce: Object = lv.get(&"combat_encounters")
	if ce != null and is_instance_valid(ce):
		for fid: Variant in e.get("fighters", []):
			ce.call(&"remove_battle_fighter", String(fid))
	_live.erase(slot)
	if _card != null and is_instance_valid(_card) and _card_slot == slot and _card.is_open():
		_card.dismiss()


# ------------------------------------------------------------------ the card

func open_card(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_card_q154(lv)
	ValleyLife.QE("wild_encounters.open_card", _qt)
	return _qr


func open_card_q154(lv: Node) -> Dictionary:
	var slot := _slot(lv)
	var e: Dictionary = _live.get(slot, {})
	if e.is_empty():
		return {"ok": false}
	var s: Object = lv.get(&"session")
	e["met"] = true
	var kind := String(e["kind"])
	var spec := _spec(kind)
	var tx: Dictionary = spec.get("texts", {})
	var w: Dictionary = WildEncounterDirector.doc().get("words", {})
	var v: Dictionary = e["vars"]
	var money := money_of(s, slot)
	var choices: Array = []
	for c_v: Variant in choices_of(spec, e) + sk_choices(s, slot, kind):
		var c: Dictionary = c_v
		var ok := true
		var need: Dictionary = c.get("needs", {})
		if need.has("money") and money < int(v.get(String(need["money"]), 0)):
			ok = false
		choices.append({"id": String(c["id"]), "text": WildEncounterDirector.fill(String(c.get("label", c["id"])), v), "enabled": ok,
			"hint": WildEncounterDirector.fill(String(c.get("hint", "")), v), "harm": _harms(c)})
	var facts: Array = [
		{"k": String(w.get("fact_road", "Where")), "v": String(v.get("road", ""))},
		{"k": String(w.get("fact_number", "Their number")), "v": str(int(v.get("count", 1)))},
		{"k": String(w.get("fact_money", "")), "v": "%d %s" % [money, String(v.get("money", ""))]},
		{"k": String(w.get("fact_hour", "The hour")), "v": "%02d:%02d" % [int(hour_of(lv)), int(fmod(hour_of(lv), 1.0) * 60.0)]},
	]
	_ensure_card(lv, slot)
	return _card.present({"title": WildEncounterDirector.fill(String(tx.get("title", kind)), v), "subtitle": String(v.get("road", "")),
		"body": WildEncounterDirector.fill(String(tx.get("body", "")), v), "facts": facts, "choices": choices,
		"show_hints": true, "realm_material": "manuscript"})


## Whether a choice is a robbery, a bribe or a fight, read from what it already says it does.
static func _harms(c: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _harms_q154(c)
	ValleyLife.QE("wild_encounters._harms", _qt)
	return _qr


static func _harms_q154(c: Dictionary) -> bool:
	var law := String(c.get("law", (c.get("win", {}) as Dictionary).get("law", "")))
	return bool(c.get("fight", false)) or String(c.get("standing", "")) == "steal" or DeedJudge.is_harmful(StringName(law))


func _ensure_card(lv: Node, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_ensure_card_q154(lv, slot)
	ValleyLife.QE("wild_encounters._ensure_card", _qt)


func _ensure_card_q154(lv: Node, slot: int) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "WildEncounterCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(lv, id))
	_card_slot = slot
	_card.bind(lv.get(&"hud_orchestrator"), slot)


# ------------------------------------------------------------------ choosing

## The player's answer `choice_id` to the live encounter. Returns the outcome record.
func choose(lv: Node, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q154(lv, choice_id)
	ValleyLife.QE("wild_encounters.choose", _qt)
	return _qr


func choose_q154(lv: Node, choice_id: String) -> Dictionary:
	var slot := _slot(lv)
	var e: Dictionary = _live.get(slot, {})
	if e.is_empty() or String(e["state"]) != "waiting":
		return {"ok": false, "error": "nothing to answer"}
	var spec := _spec(String(e["kind"]))
	var c: Dictionary = {}
	for c_v: Variant in choices_of(spec, e) + sk_choices(lv.get(&"session"), slot, String(e["kind"])):
		if String((c_v as Dictionary).get("id", "")) == choice_id:
			c = c_v
	if c.is_empty():
		return {"ok": false, "error": "no such choice"}
	var s: Object = lv.get(&"session")
	var v: Dictionary = e["vars"]
	var need: Dictionary = c.get("needs", {})
	if need.has("money") and money_of(s, slot) < int(v.get(String(need["money"]), 0)):
		return {"ok": false, "error": "not enough money"}
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_card.dismiss()
	var eff := _base_effects(c)
	var won := true
	if c.has("odds"):
		var p := WildEncounterDirector.odds_of(c["odds"], e["facts"], int(v.get("count", 1)))
		p = minf(0.95, p + scout_odds(s, slot))   # cloud SK: scouting.odds_add (you saw them first)
		won = WildEncounterDirector.roll_odds(p, _seed(s), slot, int(e["id"]))
		eff.merge((c.get("win" if won else "lose", {}) as Dictionary), true)
		e["odds"] = p
	var out := apply_effects(lv, slot, e, choice_id, eff)
	out["won"] = won
	if String(eff.get("place", "")) != "":
		v["place"] = _tell_place(lv, e, String(eff["place"]))
	if bool(eff.get("news", false)) and String(v.get("echo", "")) != "":
		WildEvening.set_echo(WildEncounterLog.of(s).slot(slot), "")              # told: once is enough
	if bool(eff.get("fight", false)) and _spec(String(e["kind"])).has("fighters"):
		if _start_fight(lv, slot, e, c):
			out["fight"] = true
			if choice_id == AMBUSH and won:
				_surprise(lv, e)
			last_outcome = out
			return out
	_finish(lv, slot, e, choice_id, eff, out)
	return out


## The kind's choices as they stand now: by night where the wild is at its worst, a choice's `hungry` block replaces the
## easy answer (cloud PR: waiting beside a feeding pack cost nothing in a Dark Age either).
static func choices_of(spec: Dictionary, e: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = choices_of_q154(spec, e)
	ValleyLife.QE("wild_encounters.choices_of", _qt)
	return _qr


static func choices_of_q154(spec: Dictionary, e: Dictionary) -> Array:
	var hungry := float((e.get("facts", {}) as Dictionary).get("wild_night", 0.0)) >= 0.99
	return (spec.get("choices", []) as Array).map(func(c: Dictionary) -> Dictionary:
		if not hungry or not c.has("hungry"):
			return c
		var out := c.duplicate(true)
		out.merge(c["hungry"] as Dictionary, true)
		return out)


# ------------------------------------------------------------------ cloud SK acts: what a tracker and a trader can do here

const AMBUSH := "sk_ambush"
const PEDDLE := "sk_peddle"
const AMBUSH_REEL_S := 3.0
const PEDDLE_UNITS := 3

## The choices the slot's trees add to an encounter's own, in the data's own shape, so its own rules carry them:
## scouting.act_ambush (outlaws only: an hour in the thorn, then on them before they know; they may hear him) and
## trade.act_peddle (before those the data says would buy, a kind's `buys`: the good he has most of, PEDDLE_UNITS of it, at what the stall would give).
static func sk_choices(s: Object, slot: int, kind: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = sk_choices_q154(s, slot, kind)
	ValleyLife.QE("wild_encounters.sk_choices", _qt)
	return _qr


static func sk_choices_q154(s: Object, slot: int, kind: String) -> Array:
	var out: Array = []
	var spec := _spec(kind)
	var fs: Dictionary = spec.get("fighters", {})
	if bool(fs.get("hostile", false)) and not bool(fs.get("lawful", false)) and SkActs.has_act(s, slot, "scouting.act_ambush"):
		for c_v: Variant in spec.get("choices", []):
			if String((c_v as Dictionary).get("id", "")) != "fight":
				continue
			var c := (c_v as Dictionary).duplicate(true)
			c.merge({"id": AMBUSH, "label": SkActs.words(s, "act.scouting.ambush"), "hint": SkActs.words(s, "act.scouting.ambush.hint"), "minutes": 60,
				"odds": {"base": 0.8, "count": -0.05}, "win": {"outcome": SkActs.words(s, "act.scouting.ambush.done")},
				"lose": {"outcome": SkActs.words(s, "act.scouting.ambush.heard")}}, true)
			out.append(c)
	if bool(spec.get("buys", false)) and SkActs.has_act(s, slot, "trade.act_peddle"):
		var sf := s.get(&"surfaces") as ValleySurfaces
		var best := ""
		var inv: Dictionary = sf.player_state(slot).get("inventory", {}) if sf != null and sf.has_player(slot) else {}
		var goods: Array = inv.keys()
		goods.sort()
		for g: Variant in goods:
			if ValleySurfaces.BASE_PRICES.has(StringName(String(g))) and int(inv[g]) > int(inv.get(best, 0)):
				best = String(g)
		if best != "":
			var n := mini(PEDDLE_UNITS, int(inv[best]))
			var cp := n * sf.sell_price_for(slot, StringName(best))
			out.append({"id": PEDDLE, "label": SkActs.words(s, "act.trade.peddle", {"n": n, "good": ValleySurfaces.display_name(StringName(best)).to_lower(), "cp": cp}),
				"hint": SkActs.words(s, "act.trade.peddle.hint"), "money": cp, "goods": {best: -n}, "minutes": 15, "trace": "talked",
				"outcome": SkActs.words(s, "act.trade.peddle.done", {"good": ValleySurfaces.display_name(StringName(best)).to_lower(), "cp": cp})})
	return out


## They did not see him come: every one of them is on his heels when it starts.
func _surprise(lv: Node, e: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_surprise_q154(lv, e)
	ValleyLife.QE("wild_encounters._surprise", _qt)


func _surprise_q154(lv: Node, e: Dictionary) -> void:
	var ce := lv.get(&"combat_encounters") as ValleyCombatEncounters
	for fid: Variant in e.get("fighters", []):
		if ce != null:
			ce._stagger_target(ce._targets_by_id.get(String(fid), {}), AMBUSH_REEL_S)


static func _base_effects(c: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _base_effects_q154(c)
	ValleyLife.QE("wild_encounters._base_effects", _qt)
	return _qr


static func _base_effects_q154(c: Dictionary) -> Dictionary:
	var eff: Dictionary = {}
	for k: Variant in c.keys():
		if not (String(k) in ["id", "label", "hint", "needs", "odds", "win", "lose", "won", "hungry"]):
			eff[k] = c[k]
	return eff


## Money, wounds, goods, standing, the law, time. Returns {ok, money_delta, hp_delta, standing, law, minutes, text}.
func apply_effects(lv: Node, slot: int, e: Dictionary, choice_id: String, eff: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = apply_effects_q154(lv, slot, e, choice_id, eff)
	ValleyLife.QE("wild_encounters.apply_effects", _qt)
	return _qr


func apply_effects_q154(lv: Node, slot: int, e: Dictionary, choice_id: String, eff: Dictionary) -> Dictionary:
	var s: Object = lv.get(&"session")
	var v: Dictionary = e["vars"]
	var out := {"ok": true, "kind": String(e["kind"]), "choice": choice_id, "money_delta": 0, "hp_delta": 0, "standing": {}, "law": {}, "minutes": 0}
	var sf: Object = s.get(&"surfaces") if s != null else null
	var has_p: bool = sf != null and bool(sf.call(&"has_player", slot))
	# Money.
	var pd := _amount_of(eff.get("money", 0), v)
	if pd != 0 and has_p:
		var before := int(sf.call(&"coin_of", slot))  # theme-lint: ok (existing one-purse API name)
		var after := int(sf.call(&"credit_coin", slot, pd))  # theme-lint: ok (existing one-purse API name)
		out["money_delta"] = after - before
		var mirror: Variant = s.get(&"purse")  # theme-lint: ok (existing one-purse API name)
		if mirror is Object and mirror != null:
			(mirror as Object).call(&"reconcile", slot)
		var dl: Object = s.get(&"deeds")
		if dl != null and dl.get(&"store") != null:
			dl.call(&"adopt_purse", slot)  # theme-lint: ok (existing one-purse API name)
	# Wounds.
	var hd := int(eff.get("hp", 0))
	if hd != 0 and has_p:
		var hp := int((sf.call(&"player_state", slot) as Dictionary).get("hp", 100))
		sf.call(&"set_hp", slot, maxi(1, hp + hd))     # the road wounds; it does not kill outside a fight
		var body := lv.get(&"player_actor") as RigActor   # ... and it is his body that bleeds (cloud PR: it was told and not dealt)
		if body != null and is_instance_valid(body) and body.vitals != null and not body.is_down():
			body.vitals.hp = clampf(body.vitals.hp + float(hd), minf(1.0, body.vitals.hp), body.vitals.max_hp)
		out["hp_delta"] = hd
	# Goods.
	for g: Variant in (eff.get("goods", {}) as Dictionary).keys():
		if has_p:
			sf.call(&"credit_goods", slot, StringName(String(g)), int((eff["goods"] as Dictionary)[g]))
	# Standing with the realm that holds the place.
	var sd := String(eff.get("standing", ""))
	if sd != "":
		out["standing"] = _standing(s, slot, sd, float(eff.get("standing_mag", 1.0)))
	# The law and the town's talk (Belorgard's people).
	var lk := String(eff.get("law", ""))
	if lk != "":
		out["law"] = _law(lv, slot, e, lk, String(eff.get("law_report", "")), float(eff.get("law_mag", 1.0)), 0)
	# Time on the road: the Chronicle runs on.
	var mins := int(eff.get("minutes", 0))
	if mins > 0:
		ValleyOrientation.pass_minutes(lv, mins)          # the sky with the Chronicle (lane N: it moved the Chronicle alone)
		out["minutes"] = mins
	return out


func _amount_of(raw: Variant, v: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _amount_of_q154(raw, v)
	ValleyLife.QE("wild_encounters._amount_of", _qt)
	return _qr


func _amount_of_q154(raw: Variant, v: Dictionary) -> int:
	if raw is int or raw is float:
		return int(raw)
	var t := String(raw)
	if t == "":
		return 0
	var sign := -1 if t.begins_with("-") else 1
	var name := t.trim_prefix("-").trim_prefix("+")
	return sign * int(v.get(name, 0)) if v.has(name) else (t.to_int() if t.is_valid_int() else 0)


func _standing(s: Object, slot: int, deed: String, mag: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _standing_q154(s, slot, deed, mag)
	ValleyLife.QE("wild_encounters._standing", _qt)
	return _qr


func _standing_q154(s: Object, slot: int, deed: String, mag: float) -> Dictionary:
	var prog: Variant = s.get(&"progression")
	if not (prog is Object) or prog == null or not bool((prog as Object).call(&"has_slot", slot)):
		return {}
	var fid := ""
	if s is ValleySession:
		fid = ValleyRankVerbs.of(s).home_faction(slot)
	if fid == "":
		var fl: Object = (prog as Object).get(&"faction_ledger")
		var keys: Array = (fl.get(&"factions") as Dictionary).keys()
		keys.sort()
		if keys.is_empty():
			return {}
		fid = String(keys[0])
	return (prog as Object).call(&"dispatch_deed", slot, fid, deed, 0, clampf(mag, 0.1, 10.0))


func _law(lv: Node, slot: int, e: Dictionary, kind: String, report_to: String, mag: float, flags: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _law_q154(lv, slot, e, kind, report_to, mag, flags)
	ValleyLife.QE("wild_encounters._law", _qt)
	return _qr


func _law_q154(lv: Node, slot: int, e: Dictionary, kind: String, report_to: String, mag: float, flags: int) -> Dictionary:
	var s: Object = lv.get(&"session")
	var dl: Object = s.get(&"deeds") if s != null else null
	if dl == null:
		return {}
	var opts := {"pos": e["pos"], "observers": [], "magnitude": clampf(mag, 0.1, 2.0), "subkind": "road_" + String(e["kind"]), "flags": flags}
	if report_to != "":
		opts["report_to"] = report_to
	var rec: Dictionary = dl.call(&"record", slot, StringName(kind), opts)
	return {"ok": bool(rec.get("ok", false)), "kind": kind, "event": int(rec.get("event", 0)), "report_to": report_to}


## A real place near, told as a teller of `kind` tells one (ValleyRumours: his map, his journal). The teller's line.
static func _tell_place(lv: Node, e: Dictionary, kind: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _tell_place_q154(lv, e, kind)
	ValleyLife.QE("wild_encounters._tell_place", _qt)
	return _qr


static func _tell_place_q154(lv: Node, e: Dictionary, kind: String) -> String:
	var vl := ValleyLife.of(lv)
	var p: Object = vl.provider("rumours") if vl != null else null
	var r: Variant = p.call(&"tell", lv, {"kind": kind, "id": "road:%d" % int(e["id"]), "pos": e["pos"], "name": String(_spec(String(e["kind"])).get("who", ""))}) \
		if p != null and p.has_method(&"tell") else {}
	var line := String((r as Dictionary).get("line", "")) if r is Dictionary else ""
	return line if line != "" else String((WildEvening.doc().get("pacing", {}) as Dictionary).get("place_none", ""))


## The card closes on an outcome: the trace, the words, the hook's source told.
func _finish(lv: Node, slot: int, e: Dictionary, choice_id: String, eff: Dictionary, out: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_finish_q154(lv, slot, e, choice_id, eff, out)
	ValleyLife.QE("wild_encounters._finish", _qt)


func _finish_q154(lv: Node, slot: int, e: Dictionary, choice_id: String, eff: Dictionary, out: Dictionary) -> void:
	var v: Dictionary = e["vars"]
	var text := WildEncounterDirector.fill(String(eff.get("outcome", "")), v)
	var rum := WildEncounterDirector.fill(String(eff.get("rumour", "")), v)
	out["text"] = text
	out["rumour"] = rum
	if WildEvening.is_own(String(e["kind"])):
		WildEvening.set_echo(WildEncounterLog.of(lv.get(&"session")).slot(slot), WildEncounterDirector.fill(String(eff.get("echo", "")), v))
	_trace(lv, slot, e, choice_id, String(eff.get("trace", choice_id)), rum, int(out.get("money_delta", 0)), text)
	if not bool(eff.get("quiet", false)):
		_toast(lv, text)
	_notify_hook(lv, e, choice_id, out)
	e["state"] = "done"
	e["done_min"] = now_min(lv)
	last_outcome = out


func _trace(lv: Node, slot: int, e: Dictionary, choice_id: String, trace: String, rumour: String, money_delta: int, text: String) -> void:
	var _qt := ValleyLife.QB()
	_trace_q154(lv, slot, e, choice_id, trace, rumour, money_delta, text)
	ValleyLife.QE("wild_encounters._trace", _qt)


func _trace_q154(lv: Node, slot: int, e: Dictionary, choice_id: String, trace: String, rumour: String, money_delta: int, text: String) -> void:
	var s: Object = lv.get(&"session")
	if trace == "passed":
		WildEvening.left(WildEncounterLog.of(s).slot(slot), e)
	var tick := _tick(s)
	var sid := int(s.get(&"active_settlement_id")) if s != null else 0
	var c: Dictionary = e.get("cast", {})
	WildEncounterLog.of(s).record(slot, {"id": int(e["id"]), "kind": String(e["kind"]), "tick": tick, "road": String(e.get("road", "")),
		"choice": choice_id, "trace": trace, "money_delta": money_delta, "text": text, "rumour": rumour,
		"species": String(c.get("species", "")), "count": int(c.get("count", 1)), "where": "road",
		"hook": String((e.get("hook", {}) as Dictionary).get("source", ""))}.merged(_ground_row(e)), _pacing())
	if rumour != "":
		var ql: Object = s.get(&"quest_log")
		if ql != null and ql.has_method(&"record_rumor"):
			ql.call(&"record_rumor", slot, {"rumor_id": "wild_%d_%d" % [slot, int(e["id"])], "settlement_id": sid, "tick": tick, "text": rumour})
	if text != "":
		var sf: Object = s.get(&"surfaces")
		if sf != null and bool(sf.call(&"has_player", slot)):
			var title := WildEncounterDirector.fill(String((WildEncounterDirector.doc().get("words", {}) as Dictionary).get("journal_title", "")), e["vars"])
			sf.call(&"submit", slot, &"add_journal", {"kind": &"road", "title": title, "body": text})
			sf.call(&"flush")


## The country's ground in the log row (biome, nearest town's settlement and metres from it); {} in the valley.
static func _ground_row(e: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _ground_row_q154(e)
	ValleyLife.QE("wild_encounters._ground_row", _qt)
	return _qr


static func _ground_row_q154(e: Dictionary) -> Dictionary:
	var g: Dictionary = e.get("ground", {})
	if String(g.get("biome", "")) == "":
		return {}
	return {"biome": String(g["biome"]), "town": int(g.get("town_sid", 0)), "town_m": roundi(float(g.get("town_m", 0.0)))}


func _notify_hook(lv: Node, e: Dictionary, choice_id: String, out: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_notify_hook_q154(lv, e, choice_id, out)
	ValleyLife.QE("wild_encounters._notify_hook", _qt)


func _notify_hook_q154(lv: Node, e: Dictionary, choice_id: String, out: Dictionary) -> void:
	var hook: Dictionary = e.get("hook", {})
	var src := String(hook.get("source", ""))
	if src == "" or src == PROVIDER:
		return
	var vl := ValleyLife.of(lv)
	var p: Object = vl.provider(src) if vl != null else null
	if p != null and p.has_method(&"on_encounter_outcome"):
		p.call(&"on_encounter_outcome", lv, hook, choice_id, out)


# ------------------------------------------------------------------ fights with bodies

func _start_fight(lv: Node, slot: int, e: Dictionary, c: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _start_fight_q154(lv, slot, e, c)
	ValleyLife.QE("wild_encounters._start_fight", _qt)
	return _qr


func _start_fight_q154(lv: Node, slot: int, e: Dictionary, c: Dictionary) -> bool:
	var ids := _spawn_fighters(lv, slot, e)
	if ids.is_empty():
		return false
	e["fighters"] = ids
	e["fight_choice"] = String(c["id"])
	e["fight_won"] = c.get("won", {})
	e["dead"] = {}
	e["state"] = "fighting"
	_clear_bodies(e)                                # the placeholders give way to the fighters
	_toast(lv, WildEncounterDirector.fill(String(c.get("outcome", "")), e["vars"]))
	return true


static func _fighter_id(slot: int, e: Dictionary, i: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _fighter_id_q154(slot, e, i)
	ValleyLife.QE("wild_encounters._fighter_id", _qt)
	return _qr


static func _fighter_id_q154(slot: int, e: Dictionary, i: int) -> String:
	return "wild_%d_%d_%d" % [slot, int(e["id"]), i]


## The encounter's fighters set on the field, closing in; returns their ids. `rows` (a load: one per fighter, in
## order): {dead | gone} is not set down again, {hp_m, at} stands there with that health.
func _spawn_fighters(lv: Node, slot: int, e: Dictionary, rows: Array = []) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _spawn_fighters_q154(lv, slot, e, rows)
	ValleyLife.QE("wild_encounters._spawn_fighters", _qt)
	return _qr


func _spawn_fighters_q154(lv: Node, slot: int, e: Dictionary, rows: Array = []) -> Array:
	var ce: Object = lv.get(&"combat_encounters")
	if ce == null or not is_instance_valid(ce) or not ce.has_method(&"spawn_battle_fighter"):
		return []
	var fs: Dictionary = _spec(String(e["kind"])).get("fighters", {})
	var brains: Array = fs.get("brains", ["bandit_skirmisher"])
	var names: Array = fs.get("names", [])
	var n := clampi(int((e["cast"] as Dictionary).get("count", 1)), 1, brains.size())
	var center: Vector3 = e["pos"]
	var ids: Array = []
	var knobs := _JourneyKnobs.of_node(lv)
	var cst := FoeCaster.on_road(fs, n, _fights_before(lv, slot), _seed(lv.get(&"session")), int(e["id"]), knobs)   # cloud SK magic
	var caster := FoeCaster.make(String(cst["brain"]), _fighter_seed(lv, e, int(cst["at"])), _seed(lv.get(&"session")), knobs) if not cst.is_empty() else null
	for i in n:
		var ang := TAU * float(i) / float(n)
		var at := center + Vector3(cos(ang), 0.0, sin(ang)) * BODY_SPACING_M * 1.5
		var row: Dictionary = rows[i] if i < rows.size() else {}
		if bool(row.get("dead", false)) or bool(row.get("gone", false)) or (not rows.is_empty() and i >= rows.size()):
			continue
		if row.get("at") is Vector3:
			at = row["at"]
		at.y = _ground(lv, at.x, at.z, center.y)
		var fid := _fighter_id(slot, e, i)
		var casts := caster != null and i == int(cst["at"])
		var brain := String(cst["brain"]) if casts else String(brains[i])
		var kit: Dictionary = (WildEncounterDirector.doc().get("fighter_kits", {}) as Dictionary).get(brain, {})
		var spec := kit.duplicate()
		spec.merge({
			"id": fid, "display_name": String(cst["name"]) if casts else (String(names[i]) if i < names.size() else ""), "kind": "bandit",
			"faction": "wild_" + String(e["kind"]), "role": &"bandit" if String(fs.get("kit", "outlaw")) == "outlaw" else &"guard",
			"gear_kit": StringName(String(fs.get("kit", "outlaw"))),
			"hostile": true, "pos": at, "patrol_points": [at], "person_seed": _fighter_seed(lv, e, i), "sex": StringName(String(fs.get("sex", "m"))),
			"loot_index": 0, "with_trail": false, "side": "b", "friendly": false, "brain_id": brain,
		}, true)
		var f: Dictionary = ce.call(&"spawn_battle_fighter", spec)
		if f.is_empty():
			continue
		f["aggro"] = true
		f["state"] = "chase"
		if row.has("hp_m"):
			f["hp"] = clampf(float(row["hp_m"]) / 1000.0, 1.0, float(f["max_hp"]))
			(f["actor"] as EncounterActor).vitals.hp = f["hp"]
		if casts:
			f["caster"] = caster
			if row.has("will_m"):
				caster.will = clampf(float(row["will_m"]) / 1000.0, 0.0, caster.will_max)
				caster.dry = bool(row.get("dry", false))
		if row.get("spells") is Dictionary:
			SpellField.of(lv).adopt(ce, f, row["spells"])
		ids.append(fid)
	return ids


## How many fights this player has had on the road (cloud SK magic: the first is never against a caster).
func _fights_before(lv: Node, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _fights_before_q154(lv, slot)
	ValleyLife.QE("wild_encounters._fights_before", _qt)
	return _qr


func _fights_before_q154(lv: Node, slot: int) -> int:
	return WildEncounterLog.of(lv.get(&"session")).entries(slot).filter(func(x: Dictionary) -> bool: return String(x.get("choice", "")) == "fight").size()


func _tick_fight(lv: Node, slot: int, e: Dictionary, pos: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_tick_fight_q154(lv, slot, e, pos)
	ValleyLife.QE("wild_encounters._tick_fight", _qt)


func _tick_fight_q154(lv: Node, slot: int, e: Dictionary, pos: Vector3) -> void:
	var ce: Object = lv.get(&"combat_encounters")
	if ce == null or not is_instance_valid(ce):
		return
	var targets: Dictionary = ce.get(&"_targets_by_id")
	var fs: Dictionary = _spec(String(e["kind"])).get("fighters", {})
	var lawful := bool(fs.get("lawful", false))
	var dead: Dictionary = e["dead"]
	var standing := 0
	for fid: Variant in e["fighters"]:
		var f: Dictionary = targets.get(String(fid), {})
		if f.is_empty() or dead.has(fid):
			continue
		if not bool(f.get("alive", true)):
			dead[fid] = true
			if int(f.get("hurt_by_slot", slot)) == slot:
				# Each one the player kills is a Kill deed: self-defence against outlaws who drew first, murder of the watch.
				_law(lv, slot, e, "Kill", "", 1.4 if lawful else 0.8, 0 if lawful else _E.DF_SELF_DEFENCE)
			continue
		if String(f.get("state", "")) == "flee":
			continue
		standing += 1
	var ep: Vector3 = e["pos"]
	var hero := lv.get(&"player_actor") as RigActor
	if standing > 0 and hero != null and is_instance_valid(hero) and hero.is_down():
		# Beaten: they take what they came for and go, and nobody stands over the one who gets up. Play review 23 (lane
		# N fights): one story. ValleyDefeat's plan (robbed, captured, rescued...) is what happens; the road only says
		# who did it ("The toll-takers beat you down on ..."), in the plan's own words, told once when he wakes (the
		# valley's toast) and the same words in the journal. No toast of the road's own at the fall.
		for fid: Variant in e["fighters"]:
			if not dead.has(fid):
				ce.call(&"remove_battle_fighter", String(fid))
		var lead := WildEncounterDirector.fill(String((WildEncounterDirector.doc().get("words", {}) as Dictionary).get("fight_lost", "")), e["vars"])
		var plan_v: Variant = lv.get(&"defeat_plan")
		if (not (plan_v is Dictionary) or (plan_v as Dictionary).is_empty()) and lv.has_method(&"_plan_defeat"):
			lv.call(&"_plan_defeat")
			plan_v = lv.get(&"defeat_plan")
		var plan: Dictionary = plan_v if plan_v is Dictionary else {}
		var story := _Defeat.told_by(plan, lead)
		if not plan.is_empty():
			plan["text"] = story                # the wake's toast (LivingValley._wake_from_defeat) tells this
		var eff3 := {"outcome": story, "trace": "beaten", "quiet": true}
		_finish(lv, slot, e, String(e["fight_choice"]), eff3, {"ok": true, "kind": String(e["kind"]), "won": false, "killed": dead.size(),
			"money_delta": -int(plan.get("coin_taken", 0)), "defeat": String(plan.get("outcome", ""))})  # theme-lint: ok (ValleyDefeat plan key)
		return
	if standing == 0:
		var won: Dictionary = e.get("fight_won", {})
		var eff := {"outcome": String((WildEncounterDirector.doc().get("words", {}) as Dictionary).get("fight_won", ""))}
		eff.merge(won, true)
		var out := apply_effects(lv, slot, e, String(e["fight_choice"]), _base_effects(won))
		if String(won.get("law_report", "")) != "":
			# The one who walks into town tells it: the watch (or the inn) hears of the fight from the player.
			out["law"] = _law(lv, slot, e, "Kill" if not dead.is_empty() else "Defeat", String(won["law_report"]), 0.5, 0 if lawful else _E.DF_SELF_DEFENCE)
		out["won"] = true
		out["killed"] = dead.size()
		_finish(lv, slot, e, String(e["fight_choice"]), eff, out)
	elif Vector2(pos.x - ep.x, pos.z - ep.z).length() > float(_pacing().get("fight_leave_m", 70.0)):
		var eff2 := {"outcome": String((WildEncounterDirector.doc().get("words", {}) as Dictionary).get("fight_fled", "")), "trace": "fled"}
		_finish(lv, slot, e, String(e["fight_choice"]), eff2, {"ok": true, "kind": String(e["kind"]), "won": false, "killed": dead.size()})


# ------------------------------------------------------------------ bodies (only when the valley draws)

## Who and what stands on the road for each kind is data (wild_encounters.json "looks", "beast_looks"): people as
## NpcAssembler.look_for's own fields with what they hold, animals as CreatureLibrary species, the vehicle's assembly.
func _fighter_seed(lv: Node, e: Dictionary, i: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _fighter_seed_q154(lv, e, i)
	ValleyLife.QE("wild_encounters._fighter_seed", _qt)
	return _qr


func _fighter_seed_q154(lv: Node, e: Dictionary, i: int) -> int:
	return _seed(lv.get(&"session")) * 131 + int(e["id"]) * 17 + i


func _build_bodies(lv: Node, e: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_build_bodies_q154(lv, e)
	ValleyLife.QE("wild_encounters._build_bodies", _qt)


func _build_bodies_q154(lv: Node, e: Dictionary) -> void:
	if not StandIns.shown():
		return
	var ce: Object = lv.get(&"combat_encounters")
	if ce != null and is_instance_valid(ce) and not bool(ce.get(&"visuals_built")):
		return
	var kind := String(e["kind"])
	var c: Dictionary = e["cast"]
	var n := maxi(1, int(c.get("count", 1)))
	var at: Vector3 = e["pos"]
	var world: Object = lv.get(&"world") as Object
	var pa: Variant = lv.get(&"player_actor")
	var face := float(e["face"]) if e.has("face") else StandIns.yaw_to(at, (pa as Node3D).global_position) if pa is Node3D else 0.0
	e["face"] = face                                # after a load they stand as they stood, wherever he comes from
	var fwd := Vector3(sin(face), 0.0, cos(face))
	var side := Vector3(fwd.z, 0.0, -fwd.x)
	var si := StandIns.make(lv, "WildEncounter_%d" % int(e["id"]))
	(e["nodes"] as Array).append(si)
	if String(c.get("monster", "")) != "":
		var beasts: Dictionary = WildEncounterDirector.doc().get("beast_looks", {})
		var other: Array = beasts.get("other_dead" if kind == "ghost" else "other", ["fox", 0, 1.0])
		var b: Array = beasts.get(String(c["monster"]), other)
		if kind == "ghost":
			si.beast(String(b[0]), StandIns.low_ground(world, at), face, "stand", int(b[1]), float(b[2]))
			return
		si.beast("deer", StandIns.low_ground(world, at), face + 1.3, "dead")     # what they are on
		for i in n:
			var ang := face + PI + (float(i) - float(n - 1) * 0.5) * 1.1
			var p := at + Vector3(sin(ang), 0.0, cos(ang)) * 1.25
			si.beast(String(b[0]), StandIns.low_ground(world, p), StandIns.yaw_to(p, at) if i > 0 else face, "alert" if i == 0 else "crouch", int(b[1]) + i, float(b[2]))
		return
	var row: Dictionary = (WildEncounterDirector.doc().get("looks", {}) as Dictionary).get(kind, {})
	var looks: Array = row.get("people", [[{}, ""]])
	var fs: Dictionary = _spec(kind).get("fighters", {})
	for i in n:
		# A loose arc across the road, the speaker a step in front; nobody shoulder to shoulder.
		var k := float((i + 1) / 2) * (1.0 if i % 2 else -1.0)
		var p := at + side * (k * BODY_SPACING_M) - fwd * (0.0 if i == 0 else 0.55 + 0.35 * float(i % 3))
		var l: Array = looks[i % looks.size()]
		var who: Dictionary = (l[0] as Dictionary).duplicate()
		if not fs.is_empty() and not bool(row.get("robed", false)):      # the same man before and after he draws
			who.merge({"role": "bandit" if String(fs.get("kit", "outlaw")) == "outlaw" else "guard", "gear_kit": String(fs.get("kit", "outlaw")),
				"person_seed": _fighter_seed(lv, e, i), "lineage_seed": _fighter_seed(lv, e, i) / 3, "wealth": "common",
				"sex": String(fs.get("sex", "m")), "culture": &"hearthfolk"}, true)
		si.person("%d_%d" % [int(e["id"]), i], who, StandIns.low_ground(world, p), face + k * -0.16, &"idle_look", StringName(String(l[1])))
	if row.has("beside"):
		var parts: Array = []
		for r: Dictionary in (AiVoxelModels.doc().get("assemblies", {}) as Dictionary).get(String(row["beside"]), []):
			var o: Array = r["at"]
			parts.append([String(r["model"]), Vector3(float(o[0]), float(o[1]), float(o[2])) / 16.0, 0.0])
		var cp := at - fwd * 2.4 + side * 1.9
		si.prop(parts, StandIns.low_ground(world, cp), face + 1.15, true)
	for th: Array in row.get("things", []):
		si.prop(String(th[0]), StandIns.low_ground(world, at + fwd * float(th[1]) + side * float(th[2])), face + float(th[3]), true)
	if row.has("watcher"):
		var wt: Array = row["watcher"]
		si.beast(String(wt[0]), StandIns.low_ground(world, at - fwd * float(wt[4]) + side * 2.0), face, String(wt[3]), int(wt[1]), float(wt[2]))
	if row.has("kill"):
		si.beast(String(row["kill"]), StandIns.low_ground(world, at + fwd * 0.9 + side * 1.6), face + 1.6, "dead")


func _clear_bodies(e: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_clear_bodies_q154(e)
	ValleyLife.QE("wild_encounters._clear_bodies", _qt)


func _clear_bodies_q154(e: Dictionary) -> void:
	for n: Variant in e.get("nodes", []):
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	e["nodes"] = []


# ------------------------------------------------------------------ fast travel (ValleySession.travel_to_settlement)

## The director's pick for a fast-travel road encounter (the travel roll already said one happens): the kind,
## its cast, a short outcome text, logged and remembered for the slot. {kind ("" for none), text}.
static func travel_encounter(session: Object, slot: int, ent_id: int, tick: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = travel_encounter_q154(session, slot, ent_id, tick)
	ValleyLife.QE("wild_encounters.travel_encounter", _qt)
	return _qr


static func travel_encounter_q154(session: Object, slot: int, ent_id: int, tick: int) -> Dictionary:
	var d := WildEncounterDirector.doc()
	if d.is_empty():
		return {"kind": "", "text": ""}
	var log := WildEncounterLog.of(session)
	var st := log.slot(slot)
	var p: Dictionary = d.get("pacing", {})
	var hour := float(posmod(tick, WildWorldRead.TICKS_PER_DAY)) / 60.0
	var read := WildWorldRead.read(session, slot, {"on_road": true, "klass": "arterial"}, {"hour": hour, "now_min": float(tick)},
		log.traces(slot, int(p.get("trace_window", 8))), d)
	var seed := _seed(session)
	var wts := WildEncounterDirector.weights(d, read["facts"], JourneyWilds.road_hooks(JourneyWilds.rules_of(session), _dark(hour)), log.barred(slot, p))
	var keys: Array = wts.keys()
	keys.sort()
	var arr: Array = []
	var total := 0.0
	for k: Variant in keys:
		arr.append(float(wts[k]))
		total += float(wts[k])
	if total <= 0.0:
		return {"kind": "", "text": ""}
	# The travel roll's own stream and key (STREAM_TRV_ENCOUNTER, the destination ^ slot entity, the arrival tick), draw 2.
	var i := RealmRng.pick_weighted(arr, seed, ent_id, RealmRng.STREAM_TRV_ENCOUNTER, tick, 2)
	var kind := String(keys[i])
	var c := WildEncounterDirector.cast(d, kind, read["ctx"], seed, slot, int(st["checks"]))
	var spec: Dictionary = (d.get("kinds", {}) as Dictionary).get(kind, {})
	var v: Dictionary = ((read["ctx"] as Dictionary).get("names", {}) as Dictionary).duplicate()
	v["count"] = int(c.get("count", 1))
	if String(c.get("monster", "")) != "":
		var sw := WildEncounterDirector.species_words(String(c["monster"]))
		v["species_pl"] = sw["plural"]
		v["species_pl_low"] = String(sw["plural"]).to_lower()
		v["species_a_low"] = "a " + String(sw["name"]).to_lower()
	if String(c.get("quarry", "")) != "":
		v["quarry_pl"] = String(WildEncounterDirector.species_words(String(c["quarry"]))["plural"]).to_lower()
	var text := WildEncounterDirector.fill(String((spec.get("texts", {}) as Dictionary).get("travel", "")), v)
	var id := int(st["seq"])
	st["seq"] = id + 1
	st["checks"] = int(st["checks"]) + 1
	log.remember(slot, kind, p)
	# The trip's encounter counts as the last one: the walk-in's quiet stretch runs from the arrival (a negative
	# last_min is set to the valley clock on the next tick), so nobody waits a few steps past the one just met.
	st["last_m"] = st["walked_m"]
	st["last_min"] = -1.0
	st["last_play_s"] = float(st.get("play_s", 0.0))
	log.record(slot, {"id": id, "kind": kind, "tick": tick, "road": "", "choice": "travel", "trace": "travelled", "money_delta": 0,
		"text": text, "rumour": "", "species": String(c.get("species", "")), "count": int(c.get("count", 1)), "where": "travel", "hook": ""}, p)
	return {"kind": kind, "text": text}


# ------------------------------------------------------------------ helpers

## Cloud SK: the slot's scouting on how often the road brings a meeting: self always, band when his war band has
## living members with him (scouting.encounter_rate_mult).
static func scout_rate(s: Object, slot: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = scout_rate_q154(s, slot)
	ValleyLife.QE("wild_encounters.scout_rate", _qt)
	return _qr


static func scout_rate_q154(s: Object, slot: int) -> float:
	var bk := SkillBook.of(s) if s != null else null
	if bk == null:
		return 1.0
	var m := bk.fx(slot, "scouting.encounter_rate_mult")
	var band: WarBand = WarBandSave.band_of(s) if s != null else null
	if band != null and band.has_slot(slot) and not band.living(slot).is_empty():
		m *= bk.fx(slot, "scouting.encounter_rate_mult", "band")
	return m


## Cloud SK: chance added to a road encounter's risky answer (scouting.odds_add).
static func scout_odds(s: Object, slot: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = scout_odds_q154(s, slot)
	ValleyLife.QE("wild_encounters.scout_odds", _qt)
	return _qr


static func scout_odds_q154(s: Object, slot: int) -> float:
	var bk := SkillBook.of(s) if s != null else null
	return bk.fx(slot, "scouting.odds_add") if bk != null else 0.0


static func rate_of(s: Object) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = rate_of_q154(s)
	ValleyLife.QE("wild_encounters.rate_of", _qt)
	return _qr


static func rate_of_q154(s: Object) -> float:
	var ov: Dictionary = _JourneyKnobs.overrides_of(s)
	var wild := int(TownWorld.levels(ov)["wild"])                # a wilder world's roads are less quiet (cloud PR)
	var night := false
	if wild >= 3 and s != null and s.get(&"chronicle") is Object and s.get(&"chronicle") != null:
		var h := (int((s.get(&"chronicle") as Object).call(&"get_tick")) % 1440) / 60
		night = h >= 20 or h < 5
	return WildEncounterDirector.clamp_rate(float(ov.get("travel.encounter_rate", 1.0)) * (1.0 + 0.2 * float(maxi(0, wild - 1))) * (1.0 + 0.25 * float(wild - 1) if night else 1.0))


static func _seed(s: Object) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _seed_q154(s)
	ValleyLife.QE("wild_encounters._seed", _qt)
	return _qr


static func _seed_q154(s: Object) -> int:
	return int(s.get(&"world_seed")) if s != null else 1


static func _tick(s: Object) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_q154(s)
	ValleyLife.QE("wild_encounters._tick", _qt)
	return _qr


static func _tick_q154(s: Object) -> int:
	var ch: Object = s.get(&"chronicle") if s != null else null
	return int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0


static func money_of(s: Object, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = money_of_q154(s, slot)
	ValleyLife.QE("wild_encounters.money_of", _qt)
	return _qr


static func money_of_q154(s: Object, slot: int) -> int:
	var sf: Object = s.get(&"surfaces") if s != null else null
	if sf == null or not bool(sf.call(&"has_player", slot)):
		return 0
	return int(sf.call(&"coin_of", slot))  # theme-lint: ok (existing one-purse API name)


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q154(lv)
	ValleyLife.QE("wild_encounters._slot", _qt)
	return _qr


static func _slot_q154(lv: Node) -> int:
	return int(lv.get(&"local_slot")) if lv != null else 0


## Game minutes on the valley clock the player sees (day * 1440 + minute); the Chronicle's tick without one.
static func now_min(lv: Node) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = now_min_q154(lv)
	ValleyLife.QE("wild_encounters.now_min", _qt)
	return _qr


static func now_min_q154(lv: Node) -> float:
	var ad: Variant = lv.get(&"ai_director")
	if ad is Object and ad != null and is_instance_valid(ad):
		var clk: Variant = (ad as Object).get(&"clock")
		if clk is ValleyClock:
			return float((clk as ValleyClock).day()) * 1440.0 + (clk as ValleyClock).minute_f()
	return float(_tick(lv.get(&"session")))


static func hour_of(lv: Node) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = hour_of_q154(lv)
	ValleyLife.QE("wild_encounters.hour_of", _qt)
	return _qr


static func hour_of_q154(lv: Node) -> float:
	var ad: Variant = lv.get(&"ai_director")
	if ad is Object and ad != null and is_instance_valid(ad):
		var clk: Variant = (ad as Object).get(&"clock")
		if clk is ValleyClock:
			return (clk as ValleyClock).hour_f()
	return float(posmod(_tick(lv.get(&"session")), 1440)) / 60.0


static func _ground(lv: Node, x: float, z: float, fallback: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _ground_q154(lv, x, z, fallback)
	ValleyLife.QE("wild_encounters._ground", _qt)
	return _qr


static func _ground_q154(lv: Node, x: float, z: float, fallback: float) -> float:
	var w: Object = lv.get(&"world")
	if w != null and is_instance_valid(w) and w.has_method(&"ground_y_at"):
		return float(w.call(&"ground_y_at", x, z))       # the world's ground: the basin's, or the country's past it
	if w != null and is_instance_valid(w) and w.get(&"landscape") != null:
		return float((w.get(&"landscape") as Object).call(&"ground_y_at", x, z))
	return fallback


# ------------------------------------------------------------------ the country (REALM_REGION=1)

## The world's region design when the country round Belorgard is on (null with the region off: the valley as it was).
static func design_of(lv: Node) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = design_of_q154(lv)
	ValleyLife.QE("wild_encounters.design_of", _qt)
	return _qr


static func design_of_q154(lv: Node) -> Object:
	var w: Object = lv.get(&"world") if lv != null else null
	if w == null or not is_instance_valid(w):
		return null
	var rg: Variant = w.get(&"region")
	if not (rg is Object) or rg == null or not is_instance_valid(rg):
		return null
	var dz: Variant = (rg as Object).get(&"design")
	return dz as Object if dz is Object and dz != null else null


static func is_country(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_country_q154(lv)
	ValleyLife.QE("wild_encounters.is_country", _qt)
	return _qr


static func is_country_q154(lv: Node) -> bool:
	return design_of(lv) != null


static func biome_at(lv: Node, x: float, z: float) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = biome_at_q154(lv, x, z)
	ValleyLife.QE("wild_encounters.biome_at", _qt)
	return _qr


static func biome_at_q154(lv: Node, x: float, z: float) -> String:
	var dz := design_of(lv)
	return String(dz.call(&"biome_at", x, z)) if dz != null else ""


## The towns of this world as places: the world's hamlet places ({idx, settlement_id, pos, radius_m}, Belorgard at the
## origin) in the country; [] with the region off.
static func towns(lv: Node) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = towns_q154(lv)
	ValleyLife.QE("wild_encounters.towns", _qt)
	return _qr


static func towns_q154(lv: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_country(lv):
		return out
	var hp: Variant = (lv.get(&"world") as Object).get(&"hamlet_places")
	if hp is Array:
		for h: Variant in hp:
			if h is Dictionary:
				out.append(h)
	return out


## Whether `pos` is in a town, and in the country which town is nearest: {in_town, town_idx, town_sid, town_m (metres
## from the edge of its pad, 0 inside)}. Region off: Belorgard's streets only (pacing.town_clear_m from the market cross),
## as before. Region on: inside any hamlet's pad (radius_m + country.town_pad_m), Belorgard's never less than
## town_clear_m round the origin.
static func town_at(lv: Node, pos: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = town_at_q154(lv, pos)
	ValleyLife.QE("wild_encounters.town_at", _qt)
	return _qr


static func town_at_q154(lv: Node, pos: Vector3) -> Dictionary:
	var p := _pacing()
	var xz := Vector2(pos.x, pos.z)
	var clear := float(p.get("town_clear_m", 85.0))
	var ts := towns(lv)
	if ts.is_empty():
		return {"in_town": xz.length() < clear, "town_idx": -1, "town_sid": 0, "town_m": -1.0}
	var pad := float((WildEncounterDirector.doc().get("country", {}) as Dictionary).get("town_pad_m", 20.0))
	var near := RegionPlaces.nearest(ts, xz.x, xz.y)
	var inside := false
	for t: Dictionary in ts:
		var c: Vector2 = t["pos"]
		var r := float(t["radius_m"]) + pad
		if c.length() < 1.0:
			r = maxf(r, clear)                          # Belorgard's streets reach past its plan pad
		if xz.distance_to(c) < r:
			inside = true
	var edge := maxf(0.0, (near["pos"] as Vector2).distance_to(xz) - float(near["radius_m"]))
	return {"in_town": inside, "town_idx": int(near["idx"]), "town_sid": int(near["settlement_id"]), "town_m": edge}


## What an encounter records of the ground it was drawn on (tests and the dev overlay compare it with the world).
static func ground_of(place: Dictionary, at: Vector3, from := Vector3.INF) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = ground_of_q154(place, at, from)
	ValleyLife.QE("wild_encounters.ground_of", _qt)
	return _qr


static func ground_of_q154(place: Dictionary, at: Vector3, from := Vector3.INF) -> Dictionary:
	return {"at": at, "from": from, "biome": String(place.get("biome", "")), "on_road": bool(place.get("on_road", false)),
		"road": String(place.get("road", "")), "klass": String(place.get("klass", "")), "road_kind": String(place.get("road_kind", "")),
		"town_idx": int(place.get("town_idx", -1)), "town_sid": int(place.get("town_sid", 0)), "town_m": float(place.get("town_m", -1.0))}


static func _pacing() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _pacing_q154()
	ValleyLife.QE("wild_encounters._pacing", _qt)
	return _qr


static func _pacing_q154() -> Dictionary:
	return WildEncounterDirector.pacing(WildEncounterDirector.doc())


static func _spec(kind: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _spec_q154(kind)
	ValleyLife.QE("wild_encounters._spec", _qt)
	return _qr


static func _spec_q154(kind: String) -> Dictionary:
	return (WildEncounterDirector.doc().get("kinds", {}) as Dictionary).get(kind, {})


static func _texts(kind: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _texts_q154(kind)
	ValleyLife.QE("wild_encounters._texts", _qt)
	return _qr


static func _texts_q154(kind: String) -> Dictionary:
	return _spec(kind).get("texts", {})


func _toast(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q154(lv, text)
	ValleyLife.QE("wild_encounters._toast", _qt)


func _toast_q154(lv: Node, text: String) -> void:
	_toast_to(lv, text)


static func _toast_to(lv: Node, text: String, duration := 3.5) -> void:
	var _qt := ValleyLife.QB()
	_toast_to_q154(lv, text, duration)
	ValleyLife.QE("wild_encounters._toast_to", _qt)


static func _toast_to_q154(lv: Node, text: String, duration := 3.5) -> void:
	if text == "":
		return
	var hud: Variant = lv.get(&"hud")
	if hud is Object and hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text, duration)
