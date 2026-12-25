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
	var zzt := Time.get_ticks_usec()
	var e: Dictionary = _live.get(_slot(lv), {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd interact_candidates:66")
	if e.is_empty() or String(e.get("state", "")) != "waiting":
		return []
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd interact_candidates:68")
	return [{"id": ID_PREFIX + str(int(e["id"])), "pos": e["pos"], "reach": float(_pacing().get("reach_m", 4.5)), "fixed": true}]


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var e: Dictionary = _live.get(_slot(lv), {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd interact_prompt:73")
	if e.is_empty() or ID_PREFIX + str(int(e["id"])) != String(t.get("id", "")):
		return ""
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd interact_prompt:75")
	return WildEncounterDirector.fill(String(_texts(String(e["kind"])).get("prompt", "")), e["vars"])


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var e: Dictionary = _live.get(_slot(lv), {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd use_interact_target:80")
	if e.is_empty() or ID_PREFIX + str(int(e["id"])) != String(t.get("id", "")) or String(e["state"]) != "waiting":
		return false
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd use_interact_target:82")
	e["seen"] = true      # met: only then is their leaving told (AUDIT_2 PLAY_1 B7: within 35 m was still "never met")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd use_interact_target:83")
	open_card(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd use_interact_target:84")
	return true


func on_valley_tick(lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:89")
	var pa: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:90")
	if s == null or not (pa is Node3D) or not is_instance_valid(pa):
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:92")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:93")
	var log := WildEncounterLog.of(s)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:94")
	var st := log.slot(slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:95")
	var pos: Vector3 = (pa as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:96")
	var now := now_min(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:97")
	now = _sync_live(lv, log, slot, now)             # a load brings its own encounter, or nobody
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:98")
	if float(st["last_min"]) < 0.0 or now < float(st["last_min"]):
		st["last_min"] = now                         # a new journey, or the valley clock went back (a load)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:100")
	WildEvening.seen(st, now)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:101")
	var p := _pacing()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:102")
	var prev: Vector3 = _last_pos.get(slot, Vector3.INF)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:103")
	_last_pos[slot] = pos
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:104")
	log.add_play(slot, _dt)                          # the slot's play clock (the no-repeat window runs on it)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:105")
	var town := town_at(lv, pos)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:106")
	var in_town := bool(town["in_town"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:107")
	if in_town and int(town["town_idx"]) > 0:         # an outlying town: the road out of it starts quiet
		log.hold(slot, WildEncounterDirector.hold_s(WildEncounterDirector.doc(), "town", rate_of(s)))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:109")
	if in_town and int(town["town_idx"]) >= 0 and not overdue(lv):        # and out of every town of the wide country, home's too
		log.hold(slot, WildEncounterDirector.calm(WildEncounterDirector.doc(), "hold_leave_s", rate_of(s)))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:111")
	var jumped := false
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:112")
	if prev.is_finite():
		var step := Vector2(pos.x - prev.x, pos.z - prev.z).length()
		jumped = step >= TELEPORT_M
		if not in_town and not jumped:
			st["walked_m"] = float(st["walked_m"]) + step
	# A trip, also when it sets the body down near where it stood (a hamlet's valley is built on the same ground):
	# the world was rebuilt, or the road's last trip changed.
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:119")
	var w_v: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:120")
	var wid := (w_v as Object).get_instance_id() if w_v is Object and is_instance_valid(w_v) else 0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:121")
	var rt := ValleyRoadTravel.find(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:122")
	var trip_key := int(rt.last_trip.get("tick_to", -1)) if rt != null else -1
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:123")
	var seen_k: Array = _trip_seen.get(slot, [wid, trip_key])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:124")
	if int(seen_k[0]) != wid or int(seen_k[1]) != trip_key:
		jumped = true
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:126")
	_trip_seen[slot] = [wid, trip_key]
	# One encounter at a time with the road (lane W, OWNERS.md): while the slot's road party from a trip stands,
	# it is the encounter. Nothing is drawn, and its time and place count as the last encounter, so the quiet
	# stretch runs from when it is resolved.
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:130")
	var party := road_party_of(lv, slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:131")
	if not party.is_empty():
		st["last_m"] = st["walked_m"]
		st["last_min"] = now
		st["last_play_s"] = float(st.get("play_s", 0.0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:135")
	if _live.has(slot):
		var e: Dictionary = _live[slot]
		if String(e["state"]) == "waiting" and (jumped or not party.is_empty()):
			_leave_behind(lv, slot, e)      # a trip carried the body away: they were left behind, untold
			return
		_tick_live(lv, slot, pos, now)
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:142")
	if in_town or not party.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:144")
	var walked := float(st["walked_m"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:145")
	var cm := float(p.get("check_m", 15.0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:146")
	if not _next_check.has(slot):
		_next_check[slot] = walked + cm
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:148")
	if walked < float(_next_check[slot]):
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:150")
	_next_check[slot] = walked + cm
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:151")
	var busy := road_busy(lv, rate_of(s))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:152")
	if busy != "":
		last_draw = {"kind": "", "reason": busy, "from": pos}
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:155")
	check(lv, pos, now)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd on_valley_tick:156")
	last_draw["from"] = pos                         # where the player stood for this check


## Nothing but the road's everyday life has had words for pacing.overdue_s (towns asleep, roads empty): then a town near by is
## no reason to wait any longer.
static func overdue(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return ValleyLife.of(lv).quiet.since_deed() >= float(_pacing().get("overdue_s", INF))


## Somebody's words were up a moment ago, or a town or a place by the road is just ahead (the wide country only): nobody is set down now.
static func road_busy(lv: Node, rate: float) -> String:
	var zzt := Time.get_ticks_usec()
	if not is_country(lv):
		return ""
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd road_busy:169")
	var q := ValleyLife.of(lv).quiet
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd road_busy:170")
	var d := WildEncounterDirector.doc()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd road_busy:171")
	var late := overdue(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd road_busy:172")
	if q.since_words() < (LATE_WORDS_S if late else WildEncounterDirector.calm(d, "hold_words_s", rate)):
		return "words"
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd road_busy:174")
	if late:
		return ""
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd road_busy:176")
	return "ahead" if q.near_ahead(WildEncounterDirector.calm(d, "hold_ahead_m", rate)) else ""


## Metres until the words of each place by a road can be heard, for the places looked at so far: one more is measured each call.
func place_edges_m(lv: Node, places: ValleyPlaces, pos: Vector3) -> PackedFloat32Array:
	var zzt := Time.get_ticks_usec()
	var out := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_edges_m:182")
	var measured := false
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_edges_m:183")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_edges_m:195")
	return out


## Metres to the edge of each town (Belorgard first), 0 inside; the same circles as town_at.
static func town_edges_m(lv: Node, pos: Vector3) -> PackedFloat32Array:
	var zzt := Time.get_ticks_usec()
	var clear := float(_pacing().get("town_clear_m", 85.0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_edges_m:201")
	var xz := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_edges_m:202")
	var out := PackedFloat32Array([maxf(0.0, xz.length() - clear)])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_edges_m:203")
	for t: Dictionary in towns(lv):
		var c: Vector2 = t["pos"]
		if c.length() >= 1.0:
			out.append(maxf(0.0, xz.distance_to(c) - float(t["radius_m"])))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_edges_m:207")
	return out


# ------------------------------------------------------------------ drawing and placing

## One check at `pos`: asks the director, places what it draws. Returns the director's answer.
func check(lv: Node, pos: Vector3, now: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:215")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:216")
	var log := WildEncounterLog.of(s)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:217")
	var st := log.slot(slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:218")
	var d := WildEncounterDirector.doc()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:219")
	var seed := _seed(s)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:220")
	var rate := rate_of(s) * scout_rate(s, slot)   # cloud SK: scouting.encounter_rate_mult
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:221")
	var view := {"walked_m": st["walked_m"], "now_min": now, "last_m": st["last_m"], "last_min": st["last_min"],
		"checks": st["checks"], "memory": st["memory"], "play_s": float(st.get("play_s", 0.0)), "last_play_s": float(st.get("last_play_s", 0.0)),
		"hold_until_s": float(st.get("hold_until_s", 0.0)), "eager": (INF if overdue(lv) else float(d["pacing"].get("country_eager", 1.0))) if is_country(lv) else 1.0}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:224")
	var place := place_info(lv, pos)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:225")
	_track_direction(slot, place)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:226")
	var asked := WildEncounterDirector.due(d, view, rate, seed, slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:227")
	var own := WildEvening.turn(st, asked, float(asked["p"]),
		_JourneyKnobs.overrides_of(s), seed, log.barred(slot, _pacing()))      # the world's own meeting, while it is owed
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:229")
	var du := own
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:230")
	st["checks"] = int(st["checks"]) + 1
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:231")
	if not bool(du["due"]):
		last_draw = {"kind": "", "reason": du["reason"]}
		return last_draw
	# Where they would stand, and the ground there: the facts are read at that spot (its biome, its nearest town),
	# on the road the player walks. In the country nothing is set down inside a town's pad.
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:236")
	var at := place_ahead(lv, place)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:237")
	var here := place
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:238")
	if is_country(lv):
		here = place_info(lv, at)
		if bool(here["in_town"]):
			last_draw = {"kind": "", "reason": "town_ahead"}
			return last_draw
		if bool(place.get("on_road", false)):          # set down along the road he walks: that road, not a nearer one
			for k: String in ["road", "klass", "road_kind", "on_road", "s", "s_dir", "dir"]:
				if place.has(k):
					here[k] = place[k]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:247")
	var read := read_world(lv, here)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:248")
	var hooks := collect_hooks(lv, pos)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:249")
	var barred := log.barred(slot, _pacing())
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:250")
	var wts := WildEncounterDirector.weights(d, read["facts"], hooks, barred)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:251")
	var ordinary := WildEncounterDirector.pick(wts, seed, slot, int(view["checks"]))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:252")
	var kind := String(own["kind"]) if String(own["kind"]) != "" else ordinary
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:253")
	last_draw = {"kind": kind, "reason": "drawn" if kind != "" else "nothing_fits", "weights": wts, "facts": read["facts"],
		"barred": barred, "ground": ground_of(here, at, pos)}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:255")
	if kind == "":
		return last_draw
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:257")
	var e := _make(lv, kind, read, place, WildEncounterDirector.hook_for(kind, hooks), int(view["checks"]), now, at)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:258")
	if e.is_empty():
		last_draw["reason"] = "nothing_to_cast"
		return last_draw
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:261")
	e["ground"] = last_draw["ground"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:262")
	WildEvening.placed(st, kind)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:263")
	if kind != ordinary:
		WildEvening.stands_for(st, ordinary)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:265")
	log.remember(slot, kind, _pacing())
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:266")
	st["last_m"] = st["walked_m"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:267")
	st["last_min"] = now
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:268")
	st["last_play_s"] = float(st.get("play_s", 0.0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:269")
	_live[slot] = e
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:270")
	_build_bodies(lv, e)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd check:271")
	return last_draw


## Lane N waking (docs/cloud/n/reach/waking.md): a party another system knows to be at `at` (the outlaw chief's men, the
## watch on its round) stands there as the slot's encounter, met already: `kind`, the `hook` whose source hears the
## outcome, `count` of them (0: as the kind casts). One at a time: {} while another stands.
func stand_at(lv: Node, kind: String, hook: Dictionary, at: Vector3, count := 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:279")
	var pa: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:280")
	if _live.has(slot) or not (pa is Node3D) or not road_party_of(lv, slot).is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:282")
	var log := WildEncounterLog.of(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:283")
	var st := log.slot(slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:284")
	var place := place_info(lv, (pa as Node3D).global_position)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:285")
	var n := int(st["checks"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:286")
	st["checks"] = n + 1
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:287")
	var e := _make(lv, kind, read_world(lv, place), place, hook, n, now_min(lv), at)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:288")
	if e.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:290")
	if count > 0:
		(e["cast"] as Dictionary)["count"] = count
		(e["vars"] as Dictionary)["count"] = count
		(e["vars"] as Dictionary)["count_word"] = _count_word(count)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:294")
	e["met"] = true
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:295")
	e["ground"] = ground_of(place, at, (pa as Node3D).global_position)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:296")
	log.remember(slot, kind, _pacing())
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:297")
	st["last_m"] = st["walked_m"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:298")
	st["last_min"] = now_min(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:299")
	st["last_play_s"] = float(st.get("play_s", 0.0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:300")
	_live[slot] = e
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:301")
	_build_bodies(lv, e)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd stand_at:302")
	return e


## Lane N waking: the party that stood here never saw him and goes on: traced as passed.
func pass_by(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd pass_by:308")
	var e: Dictionary = _live.get(slot, {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd pass_by:309")
	if not e.is_empty() and String(e["state"]) == "waiting":
		_leave_behind(lv, slot, e)


## The facts at `place` for the local slot.
func read_world(lv: Node, place: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd read_world:316")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd read_world:317")
	var p := _pacing()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd read_world:318")
	var clock := {"hour": hour_of(lv), "now_min": now_min(lv)}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd read_world:319")
	return WildWorldRead.read(s, slot, place, clock, WildEncounterLog.of(s).traces(slot, int(p.get("trace_window", 8))), WildEncounterDirector.doc())


## Hooks from every other provider that offers them (villains, places, ...).
func collect_hooks(lv: Node, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd collect_hooks:325")
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd collect_hooks:326")
	if vl == null:
		return out
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd collect_hooks:328")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd collect_hooks:340")
	out.append_array(JourneyWilds.road_hooks(JourneyWilds.rules_of(lv.get(&"session")), _dark(hour_of(lv))))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd collect_hooks:341")
	return out


static func _dark(hour: float) -> bool:
	var zzt := Time.get_ticks_usec()
	return hour >= WildWorldRead.NIGHT_FROM_H or hour < WildWorldRead.NIGHT_TO_H


## What the director would draw here and now if the stretch were over (tests, the dev overlay): {kind, weights}.
func peek(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd peek:351")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd peek:352")
	var pa: Node3D = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd peek:353")
	var place := place_info(lv, pa.global_position)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd peek:354")
	var read := read_world(lv, place)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd peek:355")
	var st := WildEncounterLog.of(s).slot(slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd peek:356")
	var wts := WildEncounterDirector.weights(WildEncounterDirector.doc(), read["facts"], collect_hooks(lv, pa.global_position),
		WildEncounterLog.of(s).barred(slot, _pacing()))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd peek:358")
	return {"kind": WildEncounterDirector.pick(wts, _seed(s), slot, int(st["checks"])), "weights": wts, "facts": read["facts"]}


func _make(lv: Node, kind: String, read: Dictionary, place: Dictionary, hook: Dictionary, n: int, now: float, at := Vector3.INF) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:363")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:364")
	var d := WildEncounterDirector.doc()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:365")
	var spec: Dictionary = (d.get("kinds", {}) as Dictionary).get(kind, {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:366")
	var ctx: Dictionary = read["ctx"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:367")
	var c := WildEncounterDirector.cast_hook(WildEncounterDirector.cast(d, kind, ctx, _seed(s), slot, n), hook)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:368")
	var cs: Dictionary = spec.get("cast", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:369")
	if (cs.has("monster") and String(c.get("monster", "")) == "") or (cs.has("quarry") and String(c.get("quarry", "")) == ""):
		return {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:371")
	var st := WildEncounterLog.of(s).slot(slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:372")
	var id := int(st["seq"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:373")
	st["seq"] = id + 1
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:374")
	var e := {"id": id, "kind": kind, "state": "waiting", "born_min": now, "road": String(place.get("road", "")),
		"pos": at if at.is_finite() else place_ahead(lv, place), "cast": c, "hook": hook, "facts": read["facts"], "fighters": [], "nodes": [],
		"met": false}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:377")
	e["vars"] = _vars(lv, kind, spec, c, read, hook)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _make:378")
	return e


func _vars(lv: Node, kind: String, spec: Dictionary, c: Dictionary, read: Dictionary, hook: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:383")
	var d := WildEncounterDirector.doc()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:384")
	var w: Dictionary = d.get("words", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:385")
	var facts: Dictionary = read["facts"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:386")
	var v: Dictionary = (read["ctx"] as Dictionary).get("names", {}).duplicate()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:387")
	var count := int(c.get("count", 1))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:388")
	v["count"] = count
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:389")
	v["count_word"] = _count_word(count)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:390")
	v["people"] = String(spec.get("who", kind))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:391")
	v["who"] = String(spec.get("who", kind))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:392")
	v["money"] = String(w.get("money_word", ""))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:393")
	var money := money_of(s, _slot(lv))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:394")
	for a: Variant in (spec.get("amounts", {}) as Dictionary).keys():
		v[String(a)] = WildEncounterDirector.amount((spec["amounts"] as Dictionary)[a], money)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:396")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:413")
	if not v.has("tell"):
		v["tell"] = ""
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:415")
	var tx: Dictionary = spec.get("texts", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:416")
	v["wanted"] = String(tx.get("wanted", "")) if float(facts.get("infamy", 0.0)) > 0.0 else String(tx.get("not_wanted", ""))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:417")
	v["news"] = _news(w, facts, v)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:418")
	var elog := WildEncounterLog.of(s)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:419")
	var told := WildEvening.echo_of(elog.slot(_slot(lv))) if elog != null else ""      # what came of the world's own meeting
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:420")
	if told != "" and not WildEvening.is_own(kind):
		v["news"] = told
		v["echo"] = told
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:423")
	for k: Variant in (hook.get("facts", {}) as Dictionary).keys():
		if String(k) == "species":                     # an id, not a word: cast_hook has cast it, its name is set above
			continue
		v[String(k)] = (hook["facts"] as Dictionary)[k]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _vars:427")
	return v


static func _news(w: Dictionary, facts: Dictionary, v: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var parts: Array = []
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _news:432")
	if float(facts.get("war", 0.0)) > 0.0:
		parts.append(WildEncounterDirector.fill(String(w.get("news_war", "")), v))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _news:434")
	if float(facts.get("famine_near", 0.0)) > 0.0:
		parts.append(WildEncounterDirector.fill(String(w.get("news_famine", "")), v))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _news:436")
	if parts.is_empty():
		var key := "news_none" if float(facts.get("war", 0.0)) > 0.0 else "news_peace"
		if float(facts.get("wild_world", 0.0)) >= 0.99:
			key = "news_wild"                      # peace is not the news where the wild is at its worst (cloud PR)
		elif key == "news_peace" and float(facts.get("war_elsewhere", 0.0)) > 0.0:
			key = "news_far_war"
		parts.append(String(w.get(key, "")))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _news:443")
	return " ".join(PackedStringArray(parts))


static func _count_word(n: int) -> String:
	var zzt := Time.get_ticks_usec()
	var words := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _count_word:448")
	return String(words[n]) if n >= 0 and n < words.size() else str(n)


# ------------------------------------------------------------------ the road under the player

## {road, klass, road_kind, dist, s, dir (Vector2 along the road), on_road, crossroads, in_town, pos}; in the country
## (REALM_REGION=1) also {country, biome, town_idx, town_sid, town_m}.
func place_info(lv: Node, pos: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_ensure_roads(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:457")
	var p := _pacing()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:458")
	var xz := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:459")
	var best := {"road": "", "dist": INF, "s": 0.0, "dir": Vector2.ZERO, "klass": ""}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:460")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:474")
	var on_road := float(best["dist"]) <= float(p.get("road_near_m", 16.0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:475")
	if not on_road:
		best["road"] = ""
		best["klass"] = ""
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:478")
	best["on_road"] = on_road
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:479")
	best["road_kind"] = String(_roads[best["road"]].get("kind", "")) if on_road else ""
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:480")
	var town := town_at(lv, pos)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:481")
	best["in_town"] = bool(town["in_town"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:482")
	if is_country(lv):
		# The ground under him in the country: its biome and the nearest town (the world's hamlet places).
		best["country"] = true
		best["biome"] = biome_at(lv, pos.x, pos.z)
		for k: String in ["town_idx", "town_sid", "town_m"]:
			best[k] = town[k]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:488")
	var cross := false
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:489")
	for j: Variant in _junctions:
		if xz.distance_to(j as Vector2) <= CROSSROADS_NEAR_M:
			cross = true
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:492")
	best["crossroads"] = cross
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:493")
	best["pos"] = pos
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_info:494")
	return best


## Where the encounter stands: place_ahead_m further along the road in the direction the player walks (away from
## town when he has not moved along it yet), or ahead of him in the wild.
func place_ahead(lv: Node, place: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var p := _pacing()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_ahead:501")
	var ahead := float(p.get("place_ahead_m", 26.0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_ahead:502")
	var pos: Vector3 = place["pos"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_ahead:503")
	var out := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_ahead:504")
	var road := String(place.get("road", ""))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_ahead:505")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd place_ahead:519")
	return Vector3(out.x, _ground(lv, out.x, out.y, pos.y), out.y)


## The way the player walks along his road (+1 away from the road's start, -1 back), from his last check there.
func _track_direction(slot: int, place: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var road := String(place.get("road", ""))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _track_direction:525")
	if road == "":
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _track_direction:527")
	var s := float(place["s"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _track_direction:528")
	var last: Array = _last_s.get(slot, [])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _track_direction:529")
	place["s_dir"] = 1.0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _track_direction:530")
	if last.size() == 3 and String(last[0]) == road:
		place["s_dir"] = float(last[2])
		if absf(s - float(last[1])) > 0.5:
			place["s_dir"] = signf(s - float(last[1]))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _track_direction:534")
	_last_s[slot] = [road, s, float(place["s_dir"])]


static func _road_xz(r: Dictionary, s: float) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var pts: PackedVector2Array = r["pts"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _road_xz:539")
	var cum: PackedFloat32Array = r["cum"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _road_xz:540")
	for i in range(1, pts.size()):
		if cum[i] >= s:
			var seg := maxf(cum[i] - cum[i - 1], 0.0001)
			return pts[i - 1].lerp(pts[i], clampf((s - cum[i - 1]) / seg, 0.0, 1.0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _road_xz:544")
	return pts[pts.size() - 1]


func _ensure_roads(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:549")
	var wid := w.get_instance_id() if w != null else 0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:550")
	if wid == _roads_for and not _roads.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:552")
	_roads_for = wid
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:553")
	_roads.clear()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:554")
	_by_road.clear()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:555")
	_junctions.clear()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:556")
	var tr: Object = null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:557")
	var ad: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:558")
	if ad is Object and ad != null and is_instance_valid(ad):
		tr = (ad as Object).get(&"traffic")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:560")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:580")
	_add_country_roads(lv)
	# Where two roads meet (away from the market cross, where every road begins).
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:582")
	var ids: Array = _roads.keys()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:583")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_roads:584")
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
	var zzt := Time.get_ticks_usec()
	var dz := design_of(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _add_country_roads:609")
	if dz == null:
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _add_country_roads:611")
	var plan: Variant = dz.get(&"plan")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _add_country_roads:612")
	if not (plan is Dictionary):
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _add_country_roads:614")
	var cfg: Dictionary = WildEncounterDirector.doc().get("country", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _add_country_roads:615")
	var classes: Dictionary = cfg.get("road_class", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _add_country_roads:616")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _add_country_roads:630")
	var jk: Array = cfg.get("junction_node_kinds", [])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _add_country_roads:631")
	for nd_v: Variant in ((plan as Dictionary).get("nodes", []) as Array):
		if nd_v is Dictionary and String((nd_v as Dictionary).get("kind", "")) in jk and (nd_v as Dictionary).get("pos") is Vector2:
			_junctions.append((nd_v as Dictionary)["pos"] as Vector2)


func junctions(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	_ensure_roads(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd junctions:638")
	return _junctions.duplicate()


func roads(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_ensure_roads(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd roads:643")
	return _roads


# ------------------------------------------------------------------ the live encounter

func live_of(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _live.get(slot, {})


## The save's side of the live encounter: the log reads it from here when a save is made, and what a load brought is
## taken up on the first tick after it. Keeps what the save needs and only the valley knows: the age, the fighters.
## Returns the minute it is: a load turns the sky at once but the valley clock reads the sky after this tick, so it is
## asked again here (an age worked out from the hour of the journey left behind would be hours off).
func _sync_live(lv: Node, log: WildEncounterLog, slot: int, now: float) -> float:
	var zzt := Time.get_ticks_usec()
	log.hold_live(_live)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _sync_live:658")
	if log.has_loaded(slot):
		var ad: Variant = lv.get(&"ai_director")
		if ad is Object and is_instance_valid(ad) and (ad as Object).get(&"clock") is ValleyClock:
			((ad as Object).get(&"clock") as ValleyClock).advance(0.0)
			now = now_min(lv)
		_take_up(lv, slot, log.take_loaded(slot), now)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _sync_live:664")
	var e: Dictionary = _live.get(slot, {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _sync_live:665")
	if e.is_empty():
		return now
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _sync_live:667")
	e["age_min"] = maxf(0.0, now - float(e["born_min"]))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _sync_live:668")
	if not e.has("sid"):
		e["sid"] = _sid(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _sync_live:670")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _sync_live:687")
	return now


## A load happened: whoever stood on the road of the journey left behind goes, unrecorded (that journey is not this
## one), and the saved encounter stands where it stood. A fight goes on with those who still stood, as hurt as they
## were and where they were: the dead stay dead and the choice is not paid or booked again.
func _take_up(lv: Node, slot: int, row: Dictionary, now: float) -> void:
	var zzt := Time.get_ticks_usec()
	var cur: Dictionary = _live.get(slot, {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _take_up:695")
	if _on_the_field(lv, cur) and RealmRng.canonical_json(WildEncounterLog.pack_live(cur)) == RealmRng.canonical_json(row):
		return                                          # a load that failed put the same journey back: its fight goes on
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _take_up:697")
	_clear(lv, slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _take_up:698")
	for d: Dictionary in [_last_pos, _trip_seen, _next_check, _last_s]:
		d.erase(slot)                                   # the walk starts from where the save puts him down
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _take_up:700")
	var e := WildEncounterLog.unpack_live(row)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _take_up:701")
	if e.is_empty() or _spec(String(e["kind"])).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _take_up:703")
	e["born_min"] = now - float(e["age_min"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _take_up:704")
	_live[slot] = e
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _take_up:705")
	if not is_country(lv) and int(e["sid"]) != _sid(lv):
		_leave_behind(lv, slot, e)                      # saved on arrival in another town's valley, on the same ground
	elif String(e["state"]) == "fighting":
		_resume_fight(lv, slot, e)
	else:
		_build_bodies(lv, e)


func _resume_fight(lv: Node, slot: int, e: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _resume_fight:715")
	for c_v: Variant in choices_of(_spec(String(e["kind"])), e):
		if String((c_v as Dictionary).get("id", "")) == ("fight" if String(e["fight_choice"]) == AMBUSH else String(e["fight_choice"])):      # cloud SK act
			c = c_v
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _resume_fight:718")
	var rows: Array = e["rows"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _resume_fight:719")
	e.erase("rows")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _resume_fight:720")
	e["fight_won"] = c.get("won", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _resume_fight:721")
	e["dead"] = {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _resume_fight:722")
	var want := 0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _resume_fight:723")
	for i in rows.size():
		var fid := _fighter_id(slot, e, i)
		(e["fighters"] as Array).append(fid)
		if bool((rows[i] as Dictionary).get("dead", false)):
			e["dead"][fid] = true
		elif not bool((rows[i] as Dictionary).get("gone", false)):
			want += 1
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _resume_fight:730")
	if want > 0 and _spawn_fighters(lv, slot, e, rows).is_empty():
		_leave_behind(lv, slot, e)                      # no field to stand them on: not a fight won


## Whether the encounter's fighters are on the field now, the fallen too.
static func _on_the_field(lv: Node, e: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var targets := _targets(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _on_the_field:737")
	for fid: Variant in e.get("fighters", []):
		if targets.has(String(fid)):
			return true
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _on_the_field:740")
	return false


static func _targets(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ce: Variant = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _targets:745")
	return (ce as Object).get(&"_targets_by_id") if ce is Object and is_instance_valid(ce) else {}


static func _sid(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _sid:750")
	return int(s.get(&"active_settlement_id")) if s != null else 0


func _tick_live(lv: Node, slot: int, pos: Vector3, now: float) -> void:
	var zzt := Time.get_ticks_usec()
	var e: Dictionary = _live[slot]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_live:755")
	var p := _pacing()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_live:756")
	var ep: Vector3 = e["pos"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_live:757")
	var dist := Vector2(pos.x - ep.x, pos.z - ep.z).length()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_live:758")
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
	var zzt := Time.get_ticks_usec()
	var tx := _texts(String(e["kind"]))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _wander_off:773")
	var rum := WildEncounterDirector.fill(String(tx.get("rumour_seen", "")), e["vars"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _wander_off:774")
	_trace(lv, slot, e, "passed", "passed", rum, 0, "")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _wander_off:775")
	if tell and bool(e.get("met", false)):         # QA audits 1 and 2: their leaving is told only to one who spoke with them
		ValleyFirstHour.tell(lv, WildEncounterDirector.fill(String((WildEncounterDirector.doc().get("words", {}) as Dictionary).get("toast_wandered", "")), e["vars"]), "road")   # the road's talk: paced
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _wander_off:777")
	_notify_hook(lv, e, "passed", {"outcome": "passed"})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _wander_off:778")
	_clear(lv, slot)


## Left behind by a trip (fast travel set the body down elsewhere): traced as passed, with no "moved on" toast
## on arrival somewhere else.
func _leave_behind(lv: Node, slot: int, e: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_trace(lv, slot, e, "passed", "passed", "", 0, "")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _leave_behind:785")
	_notify_hook(lv, e, "passed", {"outcome": "passed"})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _leave_behind:786")
	_clear(lv, slot)


## The road party lane W staged for the slot on arrival from a trip ({} when none stands).
static func road_party_of(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rt := ValleyRoadTravel.find(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd road_party_of:792")
	var party: Dictionary = rt.party_of(slot) if rt != null else {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd road_party_of:793")
	return party if String(party.get("stage", "")) in ["open", "fight"] else {}


func _clear(lv: Node, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var e: Dictionary = _live.get(slot, {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _clear:798")
	for n: Variant in e.get("nodes", []):
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _clear:801")
	var ce: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _clear:802")
	if ce != null and is_instance_valid(ce):
		for fid: Variant in e.get("fighters", []):
			ce.call(&"remove_battle_fighter", String(fid))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _clear:805")
	_live.erase(slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _clear:806")
	if _card != null and is_instance_valid(_card) and _card_slot == slot and _card.is_open():
		_card.dismiss()


# ------------------------------------------------------------------ the card

func open_card(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:814")
	var e: Dictionary = _live.get(slot, {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:815")
	if e.is_empty():
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:817")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:818")
	e["met"] = true
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:819")
	var kind := String(e["kind"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:820")
	var spec := _spec(kind)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:821")
	var tx: Dictionary = spec.get("texts", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:822")
	var w: Dictionary = WildEncounterDirector.doc().get("words", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:823")
	var v: Dictionary = e["vars"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:824")
	var money := money_of(s, slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:825")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:826")
	for c_v: Variant in choices_of(spec, e) + sk_choices(s, slot, kind):
		var c: Dictionary = c_v
		var ok := true
		var need: Dictionary = c.get("needs", {})
		if need.has("money") and money < int(v.get(String(need["money"]), 0)):
			ok = false
		choices.append({"id": String(c["id"]), "text": WildEncounterDirector.fill(String(c.get("label", c["id"])), v), "enabled": ok,
			"hint": WildEncounterDirector.fill(String(c.get("hint", "")), v), "harm": _harms(c)})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:834")
	var facts: Array = [
		{"k": String(w.get("fact_road", "Where")), "v": String(v.get("road", ""))},
		{"k": String(w.get("fact_number", "Their number")), "v": str(int(v.get("count", 1)))},
		{"k": String(w.get("fact_money", "")), "v": "%d %s" % [money, String(v.get("money", ""))]},
		{"k": String(w.get("fact_hour", "The hour")), "v": "%02d:%02d" % [int(hour_of(lv)), int(fmod(hour_of(lv), 1.0) * 60.0)]},
	]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:840")
	_ensure_card(lv, slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd open_card:841")
	return _card.present({"title": WildEncounterDirector.fill(String(tx.get("title", kind)), v), "subtitle": String(v.get("road", "")),
		"body": WildEncounterDirector.fill(String(tx.get("body", "")), v), "facts": facts, "choices": choices,
		"show_hints": true, "realm_material": "manuscript"})


## Whether a choice is a robbery, a bribe or a fight, read from what it already says it does.
static func _harms(c: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var law := String(c.get("law", (c.get("win", {}) as Dictionary).get("law", "")))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _harms:849")
	return bool(c.get("fight", false)) or String(c.get("standing", "")) == "steal" or DeedJudge.is_harmful(StringName(law))


func _ensure_card(lv: Node, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "WildEncounterCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(lv, id))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_card:858")
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ensure_card:859")
	_card.bind(lv.get(&"hud_orchestrator"), slot)


# ------------------------------------------------------------------ choosing

## The player's answer `choice_id` to the live encounter. Returns the outcome record.
func choose(lv: Node, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:867")
	var e: Dictionary = _live.get(slot, {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:868")
	if e.is_empty() or String(e["state"]) != "waiting":
		return {"ok": false, "error": "nothing to answer"}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:870")
	var spec := _spec(String(e["kind"]))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:871")
	var c: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:872")
	for c_v: Variant in choices_of(spec, e) + sk_choices(lv.get(&"session"), slot, String(e["kind"])):
		if String((c_v as Dictionary).get("id", "")) == choice_id:
			c = c_v
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:875")
	if c.is_empty():
		return {"ok": false, "error": "no such choice"}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:877")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:878")
	var v: Dictionary = e["vars"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:879")
	var need: Dictionary = c.get("needs", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:880")
	if need.has("money") and money_of(s, slot) < int(v.get(String(need["money"]), 0)):
		return {"ok": false, "error": "not enough money"}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:882")
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:884")
	var eff := _base_effects(c)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:885")
	var won := true
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:886")
	if c.has("odds"):
		var p := WildEncounterDirector.odds_of(c["odds"], e["facts"], int(v.get("count", 1)))
		p = minf(0.95, p + scout_odds(s, slot))   # cloud SK: scouting.odds_add (you saw them first)
		won = WildEncounterDirector.roll_odds(p, _seed(s), slot, int(e["id"]))
		eff.merge((c.get("win" if won else "lose", {}) as Dictionary), true)
		e["odds"] = p
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:892")
	var out := apply_effects(lv, slot, e, choice_id, eff)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:893")
	out["won"] = won
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:894")
	if String(eff.get("place", "")) != "":
		v["place"] = _tell_place(lv, e, String(eff["place"]))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:896")
	if bool(eff.get("news", false)) and String(v.get("echo", "")) != "":
		WildEvening.set_echo(WildEncounterLog.of(s).slot(slot), "")              # told: once is enough
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:898")
	if bool(eff.get("fight", false)) and _spec(String(e["kind"])).has("fighters"):
		if _start_fight(lv, slot, e, c):
			out["fight"] = true
			if choice_id == AMBUSH and won:
				_surprise(lv, e)
			last_outcome = out
			return out
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:905")
	_finish(lv, slot, e, choice_id, eff, out)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choose:906")
	return out


## The kind's choices as they stand now: by night where the wild is at its worst, a choice's `hungry` block replaces the
## easy answer (cloud PR: waiting beside a feeding pack cost nothing in a Dark Age either).
static func choices_of(spec: Dictionary, e: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var hungry := float((e.get("facts", {}) as Dictionary).get("wild_night", 0.0)) >= 0.99
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd choices_of:913")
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
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd sk_choices:933")
	var spec := _spec(kind)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd sk_choices:934")
	var fs: Dictionary = spec.get("fighters", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd sk_choices:935")
	if bool(fs.get("hostile", false)) and not bool(fs.get("lawful", false)) and SkActs.has_act(s, slot, "scouting.act_ambush"):
		for c_v: Variant in spec.get("choices", []):
			if String((c_v as Dictionary).get("id", "")) != "fight":
				continue
			var c := (c_v as Dictionary).duplicate(true)
			c.merge({"id": AMBUSH, "label": SkActs.words(s, "act.scouting.ambush"), "hint": SkActs.words(s, "act.scouting.ambush.hint"), "minutes": 60,
				"odds": {"base": 0.8, "count": -0.05}, "win": {"outcome": SkActs.words(s, "act.scouting.ambush.done")},
				"lose": {"outcome": SkActs.words(s, "act.scouting.ambush.heard")}}, true)
			out.append(c)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd sk_choices:944")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd sk_choices:959")
	return out


## They did not see him come: every one of them is on his heels when it starts.
func _surprise(lv: Node, e: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var ce := lv.get(&"combat_encounters") as ValleyCombatEncounters
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _surprise:965")
	for fid: Variant in e.get("fighters", []):
		if ce != null:
			ce._stagger_target(ce._targets_by_id.get(String(fid), {}), AMBUSH_REEL_S)


static func _base_effects(c: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var eff: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _base_effects:972")
	for k: Variant in c.keys():
		if not (String(k) in ["id", "label", "hint", "needs", "odds", "win", "lose", "won", "hungry"]):
			eff[k] = c[k]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _base_effects:975")
	return eff


## Money, wounds, goods, standing, the law, time. Returns {ok, money_delta, hp_delta, standing, law, minutes, text}.
func apply_effects(lv: Node, slot: int, e: Dictionary, choice_id: String, eff: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:981")
	var v: Dictionary = e["vars"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:982")
	var out := {"ok": true, "kind": String(e["kind"]), "choice": choice_id, "money_delta": 0, "hp_delta": 0, "standing": {}, "law": {}, "minutes": 0}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:983")
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:984")
	var has_p: bool = sf != null and bool(sf.call(&"has_player", slot))
	# Money.
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:986")
	var pd := _amount_of(eff.get("money", 0), v)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:987")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:998")
	var hd := int(eff.get("hp", 0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:999")
	if hd != 0 and has_p:
		var hp := int((sf.call(&"player_state", slot) as Dictionary).get("hp", 100))
		sf.call(&"set_hp", slot, maxi(1, hp + hd))     # the road wounds; it does not kill outside a fight
		var body := lv.get(&"player_actor") as RigActor   # ... and it is his body that bleeds (cloud PR: it was told and not dealt)
		if body != null and is_instance_valid(body) and body.vitals != null and not body.is_down():
			body.vitals.hp = clampf(body.vitals.hp + float(hd), minf(1.0, body.vitals.hp), body.vitals.max_hp)
		out["hp_delta"] = hd
	# Goods.
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:1007")
	for g: Variant in (eff.get("goods", {}) as Dictionary).keys():
		if has_p:
			sf.call(&"credit_goods", slot, StringName(String(g)), int((eff["goods"] as Dictionary)[g]))
	# Standing with the realm that holds the place.
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:1011")
	var sd := String(eff.get("standing", ""))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:1012")
	if sd != "":
		out["standing"] = _standing(s, slot, sd, float(eff.get("standing_mag", 1.0)))
	# The law and the town's talk (Belorgard's people).
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:1015")
	var lk := String(eff.get("law", ""))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:1016")
	if lk != "":
		out["law"] = _law(lv, slot, e, lk, String(eff.get("law_report", "")), float(eff.get("law_mag", 1.0)), 0)
	# Time on the road: the Chronicle runs on.
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:1019")
	var mins := int(eff.get("minutes", 0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:1020")
	if mins > 0:
		ValleyOrientation.pass_minutes(lv, mins)          # the sky with the Chronicle (lane N: it moved the Chronicle alone)
		out["minutes"] = mins
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd apply_effects:1023")
	return out


func _amount_of(raw: Variant, v: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	if raw is int or raw is float:
		return int(raw)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _amount_of:1029")
	var t := String(raw)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _amount_of:1030")
	if t == "":
		return 0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _amount_of:1032")
	var sign := -1 if t.begins_with("-") else 1
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _amount_of:1033")
	var name := t.trim_prefix("-").trim_prefix("+")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _amount_of:1034")
	return sign * int(v.get(name, 0)) if v.has(name) else (t.to_int() if t.is_valid_int() else 0)


func _standing(s: Object, slot: int, deed: String, mag: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = s.get(&"progression")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _standing:1039")
	if not (prog is Object) or prog == null or not bool((prog as Object).call(&"has_slot", slot)):
		return {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _standing:1041")
	var fid := ""
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _standing:1042")
	if s is ValleySession:
		fid = ValleyRankVerbs.of(s).home_faction(slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _standing:1044")
	if fid == "":
		var fl: Object = (prog as Object).get(&"faction_ledger")
		var keys: Array = (fl.get(&"factions") as Dictionary).keys()
		keys.sort()
		if keys.is_empty():
			return {}
		fid = String(keys[0])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _standing:1051")
	return (prog as Object).call(&"dispatch_deed", slot, fid, deed, 0, clampf(mag, 0.1, 10.0))


func _law(lv: Node, slot: int, e: Dictionary, kind: String, report_to: String, mag: float, flags: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _law:1056")
	var dl: Object = s.get(&"deeds") if s != null else null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _law:1057")
	if dl == null:
		return {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _law:1059")
	var opts := {"pos": e["pos"], "observers": [], "magnitude": clampf(mag, 0.1, 2.0), "subkind": "road_" + String(e["kind"]), "flags": flags}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _law:1060")
	if report_to != "":
		opts["report_to"] = report_to
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _law:1062")
	var rec: Dictionary = dl.call(&"record", slot, StringName(kind), opts)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _law:1063")
	return {"ok": bool(rec.get("ok", false)), "kind": kind, "event": int(rec.get("event", 0)), "report_to": report_to}


## A real place near, told as a teller of `kind` tells one (ValleyRumours: his map, his journal). The teller's line.
static func _tell_place(lv: Node, e: Dictionary, kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tell_place:1069")
	var p: Object = vl.provider("rumours") if vl != null else null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tell_place:1070")
	var r: Variant = p.call(&"tell", lv, {"kind": kind, "id": "road:%d" % int(e["id"]), "pos": e["pos"], "name": String(_spec(String(e["kind"])).get("who", ""))}) \
		if p != null and p.has_method(&"tell") else {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tell_place:1072")
	var line := String((r as Dictionary).get("line", "")) if r is Dictionary else ""
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tell_place:1073")
	return line if line != "" else String((WildEvening.doc().get("pacing", {}) as Dictionary).get("place_none", ""))


## The card closes on an outcome: the trace, the words, the hook's source told.
func _finish(lv: Node, slot: int, e: Dictionary, choice_id: String, eff: Dictionary, out: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var v: Dictionary = e["vars"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _finish:1079")
	var text := WildEncounterDirector.fill(String(eff.get("outcome", "")), v)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _finish:1080")
	var rum := WildEncounterDirector.fill(String(eff.get("rumour", "")), v)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _finish:1081")
	out["text"] = text
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _finish:1082")
	out["rumour"] = rum
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _finish:1083")
	if WildEvening.is_own(String(e["kind"])):
		WildEvening.set_echo(WildEncounterLog.of(lv.get(&"session")).slot(slot), WildEncounterDirector.fill(String(eff.get("echo", "")), v))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _finish:1085")
	_trace(lv, slot, e, choice_id, String(eff.get("trace", choice_id)), rum, int(out.get("money_delta", 0)), text)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _finish:1086")
	if not bool(eff.get("quiet", false)):
		_toast(lv, text)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _finish:1088")
	_notify_hook(lv, e, choice_id, out)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _finish:1089")
	e["state"] = "done"
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _finish:1090")
	e["done_min"] = now_min(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _finish:1091")
	last_outcome = out


func _trace(lv: Node, slot: int, e: Dictionary, choice_id: String, trace: String, rumour: String, money_delta: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _trace:1096")
	if trace == "passed":
		WildEvening.left(WildEncounterLog.of(s).slot(slot), e)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _trace:1098")
	var tick := _tick(s)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _trace:1099")
	var sid := int(s.get(&"active_settlement_id")) if s != null else 0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _trace:1100")
	var c: Dictionary = e.get("cast", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _trace:1101")
	WildEncounterLog.of(s).record(slot, {"id": int(e["id"]), "kind": String(e["kind"]), "tick": tick, "road": String(e.get("road", "")),
		"choice": choice_id, "trace": trace, "money_delta": money_delta, "text": text, "rumour": rumour,
		"species": String(c.get("species", "")), "count": int(c.get("count", 1)), "where": "road",
		"hook": String((e.get("hook", {}) as Dictionary).get("source", ""))}.merged(_ground_row(e)), _pacing())
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _trace:1105")
	if rumour != "":
		var ql: Object = s.get(&"quest_log")
		if ql != null and ql.has_method(&"record_rumor"):
			ql.call(&"record_rumor", slot, {"rumor_id": "wild_%d_%d" % [slot, int(e["id"])], "settlement_id": sid, "tick": tick, "text": rumour})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _trace:1109")
	if text != "":
		var sf: Object = s.get(&"surfaces")
		if sf != null and bool(sf.call(&"has_player", slot)):
			var title := WildEncounterDirector.fill(String((WildEncounterDirector.doc().get("words", {}) as Dictionary).get("journal_title", "")), e["vars"])
			sf.call(&"submit", slot, &"add_journal", {"kind": &"road", "title": title, "body": text})
			sf.call(&"flush")


## The country's ground in the log row (biome, nearest town's settlement and metres from it); {} in the valley.
static func _ground_row(e: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = e.get("ground", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ground_row:1120")
	if String(g.get("biome", "")) == "":
		return {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ground_row:1122")
	return {"biome": String(g["biome"]), "town": int(g.get("town_sid", 0)), "town_m": roundi(float(g.get("town_m", 0.0)))}


func _notify_hook(lv: Node, e: Dictionary, choice_id: String, out: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var hook: Dictionary = e.get("hook", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _notify_hook:1127")
	var src := String(hook.get("source", ""))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _notify_hook:1128")
	if src == "" or src == PROVIDER:
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _notify_hook:1130")
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _notify_hook:1131")
	var p: Object = vl.provider(src) if vl != null else null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _notify_hook:1132")
	if p != null and p.has_method(&"on_encounter_outcome"):
		p.call(&"on_encounter_outcome", lv, hook, choice_id, out)


# ------------------------------------------------------------------ fights with bodies

func _start_fight(lv: Node, slot: int, e: Dictionary, c: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var ids := _spawn_fighters(lv, slot, e)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _start_fight:1140")
	if ids.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _start_fight:1142")
	e["fighters"] = ids
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _start_fight:1143")
	e["fight_choice"] = String(c["id"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _start_fight:1144")
	e["fight_won"] = c.get("won", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _start_fight:1145")
	e["dead"] = {}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _start_fight:1146")
	e["state"] = "fighting"
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _start_fight:1147")
	_clear_bodies(e)                                # the placeholders give way to the fighters
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _start_fight:1148")
	_toast(lv, WildEncounterDirector.fill(String(c.get("outcome", "")), e["vars"]))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _start_fight:1149")
	return true


static func _fighter_id(slot: int, e: Dictionary, i: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "wild_%d_%d_%d" % [slot, int(e["id"]), i]


## The encounter's fighters set on the field, closing in; returns their ids. `rows` (a load: one per fighter, in
## order): {dead | gone} is not set down again, {hp_m, at} stands there with that health.
func _spawn_fighters(lv: Node, slot: int, e: Dictionary, rows: Array = []) -> Array:
	var zzt := Time.get_ticks_usec()
	var ce: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _spawn_fighters:1160")
	if ce == null or not is_instance_valid(ce) or not ce.has_method(&"spawn_battle_fighter"):
		return []
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _spawn_fighters:1162")
	var fs: Dictionary = _spec(String(e["kind"])).get("fighters", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _spawn_fighters:1163")
	var brains: Array = fs.get("brains", ["bandit_skirmisher"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _spawn_fighters:1164")
	var names: Array = fs.get("names", [])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _spawn_fighters:1165")
	var n := clampi(int((e["cast"] as Dictionary).get("count", 1)), 1, brains.size())
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _spawn_fighters:1166")
	var center: Vector3 = e["pos"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _spawn_fighters:1167")
	var ids: Array = []
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _spawn_fighters:1168")
	var knobs := _JourneyKnobs.of_node(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _spawn_fighters:1169")
	var cst := FoeCaster.on_road(fs, n, _fights_before(lv, slot), _seed(lv.get(&"session")), int(e["id"]), knobs)   # cloud SK magic
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _spawn_fighters:1170")
	var caster := FoeCaster.make(String(cst["brain"]), _fighter_seed(lv, e, int(cst["at"])), _seed(lv.get(&"session")), knobs) if not cst.is_empty() else null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _spawn_fighters:1171")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _spawn_fighters:1208")
	return ids


## How many fights this player has had on the road (cloud SK magic: the first is never against a caster).
func _fights_before(lv: Node, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return WildEncounterLog.of(lv.get(&"session")).entries(slot).filter(func(x: Dictionary) -> bool: return String(x.get("choice", "")) == "fight").size()


func _tick_fight(lv: Node, slot: int, e: Dictionary, pos: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var ce: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_fight:1218")
	if ce == null or not is_instance_valid(ce):
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_fight:1220")
	var targets: Dictionary = ce.get(&"_targets_by_id")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_fight:1221")
	var fs: Dictionary = _spec(String(e["kind"])).get("fighters", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_fight:1222")
	var lawful := bool(fs.get("lawful", false))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_fight:1223")
	var dead: Dictionary = e["dead"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_fight:1224")
	var standing := 0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_fight:1225")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_fight:1238")
	var ep: Vector3 = e["pos"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_fight:1239")
	var hero := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_fight:1240")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick_fight:1261")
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
	var zzt := Time.get_ticks_usec()
	return _seed(lv.get(&"session")) * 131 + int(e["id"]) * 17 + i


func _build_bodies(lv: Node, e: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1288")
	var ce: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1289")
	if ce != null and is_instance_valid(ce) and not bool(ce.get(&"visuals_built")):
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1291")
	var kind := String(e["kind"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1292")
	var c: Dictionary = e["cast"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1293")
	var n := maxi(1, int(c.get("count", 1)))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1294")
	var at: Vector3 = e["pos"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1295")
	var world: Object = lv.get(&"world") as Object
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1296")
	var pa: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1297")
	var face := float(e["face"]) if e.has("face") else StandIns.yaw_to(at, (pa as Node3D).global_position) if pa is Node3D else 0.0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1298")
	e["face"] = face                                # after a load they stand as they stood, wherever he comes from
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1299")
	var fwd := Vector3(sin(face), 0.0, cos(face))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1300")
	var side := Vector3(fwd.z, 0.0, -fwd.x)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1301")
	var si := StandIns.make(lv, "WildEncounter_%d" % int(e["id"]))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1302")
	(e["nodes"] as Array).append(si)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1303")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1316")
	var row: Dictionary = (WildEncounterDirector.doc().get("looks", {}) as Dictionary).get(kind, {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1317")
	var looks: Array = row.get("people", [[{}, ""]])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1318")
	var fs: Dictionary = _spec(kind).get("fighters", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1319")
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
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1330")
	if row.has("beside"):
		var parts: Array = []
		for r: Dictionary in (AiVoxelModels.doc().get("assemblies", {}) as Dictionary).get(String(row["beside"]), []):
			var o: Array = r["at"]
			parts.append([String(r["model"]), Vector3(float(o[0]), float(o[1]), float(o[2])) / 16.0, 0.0])
		var cp := at - fwd * 2.4 + side * 1.9
		si.prop(parts, StandIns.low_ground(world, cp), face + 1.15, true)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1337")
	for th: Array in row.get("things", []):
		si.prop(String(th[0]), StandIns.low_ground(world, at + fwd * float(th[1]) + side * float(th[2])), face + float(th[3]), true)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1339")
	if row.has("watcher"):
		var wt: Array = row["watcher"]
		si.beast(String(wt[0]), StandIns.low_ground(world, at - fwd * float(wt[4]) + side * 2.0), face, String(wt[3]), int(wt[1]), float(wt[2]))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _build_bodies:1342")
	if row.has("kill"):
		si.beast(String(row["kill"]), StandIns.low_ground(world, at + fwd * 0.9 + side * 1.6), face + 1.6, "dead")


func _clear_bodies(e: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	for n: Variant in e.get("nodes", []):
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _clear_bodies:1350")
	e["nodes"] = []


# ------------------------------------------------------------------ fast travel (ValleySession.travel_to_settlement)

## The director's pick for a fast-travel road encounter (the travel roll already said one happens): the kind,
## its cast, a short outcome text, logged and remembered for the slot. {kind ("" for none), text}.
static func travel_encounter(session: Object, slot: int, ent_id: int, tick: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := WildEncounterDirector.doc()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1359")
	if d.is_empty():
		return {"kind": "", "text": ""}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1361")
	var log := WildEncounterLog.of(session)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1362")
	var st := log.slot(slot)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1363")
	var p: Dictionary = d.get("pacing", {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1364")
	var hour := float(posmod(tick, WildWorldRead.TICKS_PER_DAY)) / 60.0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1365")
	var read := WildWorldRead.read(session, slot, {"on_road": true, "klass": "arterial"}, {"hour": hour, "now_min": float(tick)},
		log.traces(slot, int(p.get("trace_window", 8))), d)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1367")
	var seed := _seed(session)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1368")
	var wts := WildEncounterDirector.weights(d, read["facts"], JourneyWilds.road_hooks(JourneyWilds.rules_of(session), _dark(hour)), log.barred(slot, p))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1369")
	var keys: Array = wts.keys()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1370")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1371")
	var arr: Array = []
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1372")
	var total := 0.0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1373")
	for k: Variant in keys:
		arr.append(float(wts[k]))
		total += float(wts[k])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1376")
	if total <= 0.0:
		return {"kind": "", "text": ""}
	# The travel roll's own stream and key (STREAM_TRV_ENCOUNTER, the destination ^ slot entity, the arrival tick), draw 2.
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1379")
	var i := RealmRng.pick_weighted(arr, seed, ent_id, RealmRng.STREAM_TRV_ENCOUNTER, tick, 2)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1380")
	var kind := String(keys[i])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1381")
	var c := WildEncounterDirector.cast(d, kind, read["ctx"], seed, slot, int(st["checks"]))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1382")
	var spec: Dictionary = (d.get("kinds", {}) as Dictionary).get(kind, {})
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1383")
	var v: Dictionary = ((read["ctx"] as Dictionary).get("names", {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1384")
	v["count"] = int(c.get("count", 1))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1385")
	if String(c.get("monster", "")) != "":
		var sw := WildEncounterDirector.species_words(String(c["monster"]))
		v["species_pl"] = sw["plural"]
		v["species_pl_low"] = String(sw["plural"]).to_lower()
		v["species_a_low"] = "a " + String(sw["name"]).to_lower()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1390")
	if String(c.get("quarry", "")) != "":
		v["quarry_pl"] = String(WildEncounterDirector.species_words(String(c["quarry"]))["plural"]).to_lower()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1392")
	var text := WildEncounterDirector.fill(String((spec.get("texts", {}) as Dictionary).get("travel", "")), v)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1393")
	var id := int(st["seq"])
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1394")
	st["seq"] = id + 1
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1395")
	st["checks"] = int(st["checks"]) + 1
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1396")
	log.remember(slot, kind, p)
	# The trip's encounter counts as the last one: the walk-in's quiet stretch runs from the arrival (a negative
	# last_min is set to the valley clock on the next tick), so nobody waits a few steps past the one just met.
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1399")
	st["last_m"] = st["walked_m"]
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1400")
	st["last_min"] = -1.0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1401")
	st["last_play_s"] = float(st.get("play_s", 0.0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1402")
	log.record(slot, {"id": id, "kind": kind, "tick": tick, "road": "", "choice": "travel", "trace": "travelled", "money_delta": 0,
		"text": text, "rumour": "", "species": String(c.get("species", "")), "count": int(c.get("count", 1)), "where": "travel", "hook": ""}, p)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd travel_encounter:1404")
	return {"kind": kind, "text": text}


# ------------------------------------------------------------------ helpers

## Cloud SK: the slot's scouting on how often the road brings a meeting: self always, band when his war band has
## living members with him (scouting.encounter_rate_mult).
static func scout_rate(s: Object, slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	var bk := SkillBook.of(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd scout_rate:1413")
	if bk == null:
		return 1.0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd scout_rate:1415")
	var m := bk.fx(slot, "scouting.encounter_rate_mult")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd scout_rate:1416")
	var band: WarBand = WarBandSave.band_of(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd scout_rate:1417")
	if band != null and band.has_slot(slot) and not band.living(slot).is_empty():
		m *= bk.fx(slot, "scouting.encounter_rate_mult", "band")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd scout_rate:1419")
	return m


## Cloud SK: chance added to a road encounter's risky answer (scouting.odds_add).
static func scout_odds(s: Object, slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	var bk := SkillBook.of(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd scout_odds:1425")
	return bk.fx(slot, "scouting.odds_add") if bk != null else 0.0


static func rate_of(s: Object) -> float:
	var zzt := Time.get_ticks_usec()
	var ov: Dictionary = _JourneyKnobs.overrides_of(s)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd rate_of:1430")
	var wild := int(TownWorld.levels(ov)["wild"])                # a wilder world's roads are less quiet (cloud PR)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd rate_of:1431")
	var night := false
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd rate_of:1432")
	if wild >= 3 and s != null and s.get(&"chronicle") is Object and s.get(&"chronicle") != null:
		var h := (int((s.get(&"chronicle") as Object).call(&"get_tick")) % 1440) / 60
		night = h >= 20 or h < 5
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd rate_of:1435")
	return WildEncounterDirector.clamp_rate(float(ov.get("travel.encounter_rate", 1.0)) * (1.0 + 0.2 * float(maxi(0, wild - 1))) * (1.0 + 0.25 * float(wild - 1) if night else 1.0))


static func _seed(s: Object) -> int:
	var zzt := Time.get_ticks_usec()
	return int(s.get(&"world_seed")) if s != null else 1


static func _tick(s: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var ch: Object = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _tick:1444")
	return int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0


static func money_of(s: Object, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd money_of:1449")
	if sf == null or not bool(sf.call(&"has_player", slot)):
		return 0
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd money_of:1451")
	return int(sf.call(&"coin_of", slot))  # theme-lint: ok (existing one-purse API name)


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot")) if lv != null else 0


## Game minutes on the valley clock the player sees (day * 1440 + minute); the Chronicle's tick without one.
static func now_min(lv: Node) -> float:
	var zzt := Time.get_ticks_usec()
	var ad: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd now_min:1461")
	if ad is Object and ad != null and is_instance_valid(ad):
		var clk: Variant = (ad as Object).get(&"clock")
		if clk is ValleyClock:
			return float((clk as ValleyClock).day()) * 1440.0 + (clk as ValleyClock).minute_f()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd now_min:1465")
	return float(_tick(lv.get(&"session")))


static func hour_of(lv: Node) -> float:
	var zzt := Time.get_ticks_usec()
	var ad: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd hour_of:1470")
	if ad is Object and ad != null and is_instance_valid(ad):
		var clk: Variant = (ad as Object).get(&"clock")
		if clk is ValleyClock:
			return (clk as ValleyClock).hour_f()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd hour_of:1474")
	return float(posmod(_tick(lv.get(&"session")), 1440)) / 60.0


static func _ground(lv: Node, x: float, z: float, fallback: float) -> float:
	var zzt := Time.get_ticks_usec()
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ground:1479")
	if w != null and is_instance_valid(w) and w.has_method(&"ground_y_at"):
		return float(w.call(&"ground_y_at", x, z))       # the world's ground: the basin's, or the country's past it
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ground:1481")
	if w != null and is_instance_valid(w) and w.get(&"landscape") != null:
		return float((w.get(&"landscape") as Object).call(&"ground_y_at", x, z))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _ground:1483")
	return fallback


# ------------------------------------------------------------------ the country (REALM_REGION=1)

## The world's region design when the country round Belorgard is on (null with the region off: the valley as it was).
static func design_of(lv: Node) -> Object:
	var zzt := Time.get_ticks_usec()
	var w: Object = lv.get(&"world") if lv != null else null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd design_of:1491")
	if w == null or not is_instance_valid(w):
		return null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd design_of:1493")
	var rg: Variant = w.get(&"region")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd design_of:1494")
	if not (rg is Object) or rg == null or not is_instance_valid(rg):
		return null
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd design_of:1496")
	var dz: Variant = (rg as Object).get(&"design")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd design_of:1497")
	return dz as Object if dz is Object and dz != null else null


static func is_country(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return design_of(lv) != null


static func biome_at(lv: Node, x: float, z: float) -> String:
	var zzt := Time.get_ticks_usec()
	var dz := design_of(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd biome_at:1506")
	return String(dz.call(&"biome_at", x, z)) if dz != null else ""


## The towns of this world as places: the world's hamlet places ({idx, settlement_id, pos, radius_m}, Belorgard at the
## origin) in the country; [] with the region off.
static func towns(lv: Node) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd towns:1513")
	if not is_country(lv):
		return out
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd towns:1515")
	var hp: Variant = (lv.get(&"world") as Object).get(&"hamlet_places")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd towns:1516")
	if hp is Array:
		for h: Variant in hp:
			if h is Dictionary:
				out.append(h)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd towns:1520")
	return out


## Whether `pos` is in a town, and in the country which town is nearest: {in_town, town_idx, town_sid, town_m (metres
## from the edge of its pad, 0 inside)}. Region off: Belorgard's streets only (pacing.town_clear_m from the market cross),
## as before. Region on: inside any hamlet's pad (radius_m + country.town_pad_m), Belorgard's never less than
## town_clear_m round the origin.
static func town_at(lv: Node, pos: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := _pacing()
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_at:1529")
	var xz := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_at:1530")
	var clear := float(p.get("town_clear_m", 85.0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_at:1531")
	var ts := towns(lv)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_at:1532")
	if ts.is_empty():
		return {"in_town": xz.length() < clear, "town_idx": -1, "town_sid": 0, "town_m": -1.0}
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_at:1534")
	var pad := float((WildEncounterDirector.doc().get("country", {}) as Dictionary).get("town_pad_m", 20.0))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_at:1535")
	var near := RegionPlaces.nearest(ts, xz.x, xz.y)
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_at:1536")
	var inside := false
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_at:1537")
	for t: Dictionary in ts:
		var c: Vector2 = t["pos"]
		var r := float(t["radius_m"]) + pad
		if c.length() < 1.0:
			r = maxf(r, clear)                          # Belorgard's streets reach past its plan pad
		if xz.distance_to(c) < r:
			inside = true
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_at:1544")
	var edge := maxf(0.0, (near["pos"] as Vector2).distance_to(xz) - float(near["radius_m"]))
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd town_at:1545")
	return {"in_town": inside, "town_idx": int(near["idx"]), "town_sid": int(near["settlement_id"]), "town_m": edge}


## What an encounter records of the ground it was drawn on (tests and the dev overlay compare it with the world).
static func ground_of(place: Dictionary, at: Vector3, from := Vector3.INF) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"at": at, "from": from, "biome": String(place.get("biome", "")), "on_road": bool(place.get("on_road", false)),
		"road": String(place.get("road", "")), "klass": String(place.get("klass", "")), "road_kind": String(place.get("road_kind", "")),
		"town_idx": int(place.get("town_idx", -1)), "town_sid": int(place.get("town_sid", 0)), "town_m": float(place.get("town_m", -1.0))}


static func _pacing() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return WildEncounterDirector.pacing(WildEncounterDirector.doc())


static func _spec(kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (WildEncounterDirector.doc().get("kinds", {}) as Dictionary).get(kind, {})


static func _texts(kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _spec(kind).get("texts", {})


func _toast(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	_toast_to(lv, text)


static func _toast_to(lv: Node, text: String, duration := 3.5) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "":
		return
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _toast_to:1574")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "wild_encounters.gd _toast_to:1575")
	if hud is Object and hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text, duration)
