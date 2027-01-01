class_name RealmWatch
extends RefCounted
## Lane M part 2 (docs/cloud/m/REACH.md §3): "the world moves while you play" for politics and war. Once a day (a
## LivingClock day job) and once when a journey starts, the watch reads the Chronicle's realms, settlements and
## armies and turns what concerns the valley into live surfaces, per player slot:
##   a. HERALDS   war (new, and a war already running at journey start), peace, a new ruler (or one crowned in the
##                last `politics.recent_succession_days`), a succession crisis, a siege or a marching host within
##                reach: a proclamation on Belorgard's notice board (ValleyQuestBoard.proclamations, which the deeds
##                presenter already announces) and an on-screen notice (NoticeFeed.push_notice) with the Chronicle's
##                names and numbers.
##   b. LEVY      while the valley's realm has an army in the field, a deterministic number of NAMED able residents
##                of Belorgard's PersonStore march with it (absent: `absent_keys` -> ResidentScheduleTable sends them
##                down the road; the store's `extra[id].away`); when the army is gone or peace comes some come back,
##                some hurt, some not at all (people_rng from the army id and raise tick; `politics.levy_*` rates),
##                with names, and a grief rumour for the fallen.
##   c. REFUGEES  a settlement within reach captured, sacked, besieged or starving: a notice and a rumour that its
##                people are on the road to the valley; RealmCollectors.refugees_arrive puts named refugees on the
##                road (RealmArrivalsView draws them walking to the green).
##   d. REFRESH   the boot-time snapshots of realm state are brought up to date in place (FactionLedger rulers,
##                capitals and owners; the M5 density director's famine/siege stress; the mercenary board's wars,
##                owners and sieges), never rebuilt (rebuilding would drop motions, contracts and quests).
## Shared state (the board, the store, the levy roll) is one per session; notices go to every slot whose current
## settlement belongs to the realm concerned (or lies within reach). No player singleton, no raw RNG.
## Saved as GameSession subsystem `valley_realm_watch` (NOTB, mixed, shared section): see `SaveAdapter`.

const _PeopleRng = preload("res://people/people_rng.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")
const _People = preload("res://people/valley_people.gd")

const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const VOX_PER_M := 16.0
const WALK_M_PER_MIN := 80.0
## One named, familiar face per this many of the town's levied (the rest are "and N others").
const LEVY_PER_FAMILIAR := 8
## Belorgard's residents who can be called up: their store `job` and an able age band. Not the clerk: who keeps the roll stays
## with it, and the guild's work, the hunting licence and the granary's count hang on that one person.
const LEVY_JOBS := ["smith", "weaver", "broker", "caravaner", "carter", "merchant", "farmer"]
const LEVY_AGES := ["adult", "youth"]
## Who keeps the market's stalls, by job, and how many of them no levy may take: a town that must eat keeps its market. Whose
## lot is drawn beyond that stays and is named (`stayed`); the town's levy as the Chronicle counts it is as large as before.
const STALL_JOBS := ["merchant", "weaver", "broker", "caravaner", "carter"]
const LEVY_KEEPERS_LEFT := 3
const SALT_LEVY := 0x4C455659       # "LEVY"
const SALT_RETURN := 0x5254524E     # "RTRN"
const MAX_LOG := 64
const NEWS_DAYS := 3                 # cloud PR: for so long a thing of state is news to cry (RealmNews)
const NEWS_ENTRY := {"lord_slain": "event.Death", "lord_hanged": "event.Execution", "lord_fell": "event.FellInBattle", "wed": "event.Married", "pact": "event.MarriagePact",
	"heard": "event.Relief", "unheard": "event.Riot", "blood": "event.Inheritance"}
## A theme's own herald words, else the default (data/surfacing: outside data/themes, whose bytes key the shipped
## caches, game/core/shipped_cache.gd).
const HERALDS_REL := "themes/%s/realm/heralds.json"
const HERALDS_DEFAULT := "surfacing/realm_heralds.json"

## The ValleySession, held weakly (the session owns this object).
var session: Object:
	get:
		return _session_ref.get_ref() if _session_ref != null else null
	set(v):
		_session_ref = weakref(v) if v != null else null
var _session_ref: WeakRef = null
## Called (now_ms) after notices were pushed: the valley's toast bar poll (ValleyClockHooks sets it).
var notice_poll: Callable = Callable()
## Returns the MercenaryCompanySim of the scene's road encounters, or null (ValleyClockHooks sets it).
var mercenary_getter: Callable = Callable()

## Residents away with the levy: store key (String) -> "levy" | "fell". The SAME Dictionary is handed to the
## ResidentScheduleTable (AiDirector.setup), so it is only ever changed in place.
var absent_keys: Dictionary = {}

# Shared state (saved).
var proclaimed: Dictionary = {}     # herald id -> tick
var wars_seen: Dictionary = {}      # "R|E" -> {realm, enemy, since}
var leaders: Dictionary = {}        # realm id -> [leader id, leader name]
var levies: Dictionary = {}         # army id -> {realm, raised, troops0, troops_last, town_levy, share_pm, marched, fates, closed, closed_tick}
var owners_seen: Dictionary = {}    # settlement id -> owner (settlements within reach)
var realms_seen: Dictionary = {}    # realm id -> true: whoever is new among them has risen against another
var famine_seen: Dictionary = {}    # settlement id -> true while starving
var log: Array = []                 # newest last: {id, kind, title, text, tick, realm}
var last_day: int = -1
var started: bool = false
var keepers_left: int = LEVY_KEEPERS_LEFT      # not saved, not a setting: a test sets it to see the market emptied
var knob_systems_migration: bool = true
var _migration_knob_explicit: bool = false

# Telemetry (not saved).
var last_usec: int = 0
var max_usec: int = 0
var last_refresh_usec: int = 0
var max_refresh_usec: int = 0
var _text: Dictionary = {}
static var planted_two_names := false  # op_lint: static ok, a test's planted fault
var _adapter: SaveAdapter = null
var _ms_bump: Dictionary = {}       # slot -> notices pushed in this update (spacing of their toasts)


func _init(p_session: Object = null) -> void:
	session = p_session


## Applies live config overrides (e.g. `systems.migration`).
func apply_knobs(knobs: Dictionary) -> Dictionary:
	if knobs.has("systems.migration"):
		var mv: Variant = knobs["systems.migration"]
		if not (mv is bool):
			return {"ok": false, "error": "systems.migration must be bool"}
		knob_systems_migration = bool(mv)
		_migration_knob_explicit = true
	return {"ok": true, "systems_migration": is_migration_enabled()}


## True when population migration & refugee arrival surfacing are enabled.
func is_migration_enabled() -> bool:
	if not knob_systems_migration:
		return false
	if not _migration_knob_explicit and session != null:
		var gs: Variant = session.get(&"game_session")
		if gs is Object and gs != null:
			var ov: Variant = (gs as Object).get(&"config_overrides")
			if ov is Dictionary and (ov as Dictionary).has("systems.migration"):
				var mv: Variant = (ov as Dictionary)["systems.migration"]
				if mv is bool:
					return bool(mv)
	return knob_systems_migration


## Evaluates deterministic population drift between two settlements under `systems.migration`.
func evaluate_migration_shift(from_pop: int, to_pop: int, pressure: float) -> Dictionary:
	var src := maxi(0, from_pop)
	var dst := maxi(0, to_pop)
	if not is_migration_enabled():
		return {"enabled": false, "moved": 0, "from_pop": src, "to_pop": dst}
	var p := clampf(pressure, 0.0, 1.0)
	var moved := clampi(int(round(float(src) * p * 0.15)), 0, maxi(0, src - 1))
	return {"enabled": true, "moved": moved, "from_pop": src - moved, "to_pop": dst + moved}


# ------------------------------------------------------------------ wiring

## Registers the save adapter on the session's GameSession (ValleySession._register_session_subsystems) and makes
## sure the session holds a watch. Safe to call again after GameSession is rebuilt.
static func register(p_session: Object) -> RealmWatch:
	var rw: Variant = p_session.get(&"realm_watch")
	if not (rw is RealmWatch):
		rw = RealmWatch.new(p_session)
		p_session.set(&"realm_watch", rw)
	var w: RealmWatch = rw
	if w._adapter == null:
		w._adapter = SaveAdapter.new(w)
	var gs: Variant = p_session.get(&"game_session")
	if gs is Object and gs != null:
		(gs as Object).call(&"register_subsystem", "valley_realm_watch", w._adapter)
	return w


## Hooks the watch to a LivingClock: the daily watch and the snapshot refresh as two day jobs (each in its own
## frame), and a staged load is applied as soon as the Chronicle moves.
func bind_clock(clock: Object) -> void:
	if clock == null:
		return
	if clock.has_method(&"add_day_job"):
		clock.call(&"add_day_job", &"realm_watch", Callable(self, &"update").bind(false))
		clock.call(&"add_day_job", &"realm_refresh", Callable(self, &"refresh_snapshots"))
	if clock.has_signal(&"chronicle_advanced") and not clock.is_connected(&"chronicle_advanced", _on_advanced):
		clock.connect(&"chronicle_advanced", _on_advanced)


func _on_advanced(_from: int, _to: int, _days: int) -> void:
	if _adapter != null and _adapter.has_staged:
		_apply_staged()


## A fresh world (ValleySession.boot): forget everything.
func reset() -> void:
	proclaimed.clear()
	wars_seen.clear()
	leaders.clear()
	levies.clear()
	owners_seen.clear()
	realms_seen.clear()
	famine_seen.clear()
	log.clear()
	absent_keys.clear()
	last_day = -1
	started = false


# ------------------------------------------------------------------ the daily watch

## Reads the Chronicle and surfaces what changed (see the class notes). `journey_start`: also proclaims what is
## already going on (a running war, a host in the field, a recent crowning). Returns a summary for tests.
func update(journey_start: bool = false) -> Dictionary:
	var us0 := Time.get_ticks_usec()
	var s := session
	if s == null or s.get(&"chronicle") == null:
		return {"ok": false}
	if _adapter != null and _adapter.has_staged:
		_apply_staged()
	var ch: Object = s.chronicle
	var now := int(ch.call(&"get_tick"))
	if last_day >= 0 and now / TICKS_PER_DAY < last_day:
		reset()                                    # the Chronicle went back (an older save) and brought no watch
	var first := not started
	started = true
	_ms_bump.clear()
	last_day = now / TICKS_PER_DAY
	var w := _read_world(ch)
	var out := {"ok": true, "heralds": 0, "levied": 0, "returned": 0, "refugees": 0, "tick": now}
	var valley_sid := int(s.active_settlement_id)
	var vrealm := int((w.setl.get(valley_sid, {}) as Dictionary).get("owner", 0))
	var watched := _watched_realms(w)
	var ongoing := journey_start or first
	for rid: int in watched:
		out.heralds += _watch_realm(w, rid, now, ongoing)
		out.heralds += _watch_news(w, rid, now, ongoing)
	out.heralds += _watch_breaks(w, watched, now, ongoing)
	out.heralds += _watch_reach(w, valley_sid, vrealm, now, ongoing, out)
	if journey_start and int(out.refugees) == 0:
		out.refugees = int(out.refugees) + _first_day_refugees(w, valley_sid, now)
	# The levy is the home town's: the people it names are (Z, 1 January: read in another town it named Belorgard's folk as that town's own).
	var home := valley_sid if planted_levy_anywhere else AwayTown.home_of(s)
	var lv := _watch_levy(w, home, int((w.setl.get(home, {}) as Dictionary).get("owner", 0)), now)
	out.levied = int(lv.levied)
	out.returned = int(lv.returned)
	_apply_absence()
	if notice_poll.is_valid() and (int(out.heralds) + int(out.levied) + int(out.returned) + int(out.refugees)) > 0:
		notice_poll.call(now * 1000)
	last_usec = Time.get_ticks_usec() - us0
	max_usec = maxi(max_usec, last_usec)
	out["usec"] = last_usec
	return out


class _World extends RefCounted:
	var realms: Dictionary = {}    # id -> dict
	var setl: Dictionary = {}      # id -> dict
	var armies: Array = []         # army party dicts, by id


## The towns of `setl` that lie in this country go by the name the player knows them by: the town he lives in had two, the Chronicle's
## in every word of a war and its own everywhere else (docs/cloud/w/WAR_PLAYED.md).
static func name_towns(p_session: Object, setl: Dictionary) -> void:
	var vm: Variant = p_session.get(&"valley_map") if p_session != null else null
	if planted_two_names or not (vm is Object) or vm == null:
		return
	for h: Dictionary in (vm as Object).get(&"hamlets"):
		var st: Dictionary = setl.get(int(h.get("settlement_id", 0)), {})
		if not st.is_empty() and String(h.get("name", "")) != "":
			st["name"] = String(h["name"])


func _read_world(ch: Object) -> _World:
	var w := _World.new()
	for r_v: Variant in ch.call(&"get_realms"):
		if r_v is Dictionary:
			w.realms[int(r_v["id"])] = r_v
	for s_v: Variant in ch.call(&"get_settlements"):
		if s_v is Dictionary:
			w.setl[int(s_v["id"])] = s_v
	name_towns(session, w.setl)
	for p_v: Variant in ch.call(&"get_parties"):
		if p_v is Dictionary and String((p_v as Dictionary).get("kind", "")) == "army":
			w.armies.append(p_v)
	w.armies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.id) < int(b.id))
	return w


## The realms of the settlements the joined players stand in (sorted).
func _watched_realms(w: _World) -> Array[int]:
	var out: Array[int] = []
	for slot: int in _slots():
		var rid := _slot_realm(w, slot)
		if rid != 0 and not (rid in out):
			out.append(rid)
	out.sort()
	return out


func _slots() -> Array[int]:
	var s := session
	var nf: Object = s.get(&"notice_feed") if s != null else null
	if nf == null:
		return []
	return nf.call(&"slot_ids")


func _slot_here(slot: int) -> int:
	var s := session
	return int((s.slot_locations as Dictionary).get(slot, s.active_settlement_id))


func _slot_realm(w: _World, slot: int) -> int:
	return int((w.setl.get(_slot_here(slot), {}) as Dictionary).get("owner", 0))


# ------------------------------------------------------------------ a. heralds of the realm

func _watch_realm(w: _World, rid: int, now: int, ongoing: bool) -> int:
	var r: Dictionary = w.realms.get(rid, {})
	if r.is_empty() or not bool(r.get("alive", true)):
		return 0
	var n := 0
	var rname := String(r.get("name", "the realm"))
	var enemies: Array = Array(r.get("enemies", PackedInt64Array()))
	var since: Array = Array(r.get("war_since", PackedInt64Array()))
	var now_keys := {}
	for i in enemies.size():
		var eid := int(enemies[i])
		var e: Dictionary = w.realms.get(eid, {})
		var st := int(since[i]) if i < since.size() else now
		var key := "%d|%d" % [rid, eid]
		now_keys[key] = true
		if not wars_seen.has(key):
			wars_seen[key] = {"realm": rid, "enemy": eid, "since": st}
		var hid := "war|%d|%d|%d" % [rid, eid, st]
		if proclaimed.has(hid):
			continue
		var days := maxi(0, (now - st) / TICKS_PER_DAY)
		var fresh := days <= 1 and not ongoing
		var tpl := "war_new" if (fresh or days <= 1) else "war_ongoing"
		var vars := {"realm": rname, "enemy": String(e.get("name", "the enemy")), "date": _date(st), "days": _days(days), "why": _why(r, eid),
			"enemy_settlements": int(e.get("settlements", 0)), "enemy_pop": _num(int(e.get("population", 0))),
			"realm_settlements": int(r.get("settlements", 0)), "realm_pop": _num(int(r.get("population", 0)))}
		n += _herald(hid, tpl, vars, rid, now, 0.9, "event.WarDeclared")
	for key: String in wars_seen.keys():
		var rec: Dictionary = wars_seen[key]
		if int(rec.realm) != rid or now_keys.has(key):
			continue
		wars_seen.erase(key)
		var eid2 := int(rec.enemy)
		var e2: Dictionary = w.realms.get(eid2, {})
		if e2.is_empty() or not bool(e2.get("alive", true)):
			continue                                   # the enemy fell: RealmFell is the clock's news
		var hid2 := "peace|%d|%d|%d" % [rid, eid2, int(rec.since)]
		n += _herald(hid2, "peace", {"realm": rname, "enemy": String(e2.get("name", "the enemy")),
			"days": _days(maxi(0, (now - int(rec.since)) / TICKS_PER_DAY))}, rid, now, 0.7, "event.Peace")
	# The ruler.
	var leader := int(r.get("leader", 0))
	var lname := String(r.get("leader_name", ""))
	var cap := String((w.setl.get(int(r.get("capital", 0)), {}) as Dictionary).get("name", "the capital"))
	var was: Array = leaders.get(rid, [0, ""])
	var known := int(was[0])
	leaders[rid] = [leader, lname]
	if known != 0 and known != leader and leader != 0:
		var how := ""                                  # he is not "no more" who was voted out (cloud PR, 1 January)
		for row: Dictionary in RealmNews.of_realm(session.chronicle, rid, w.setl, NEWS_DAYS):
			if RealmNews.THRONE.has(String(row["what"])) and String((row["vars"] as Dictionary)["ruler"]) == lname:
				how = String(row["what"])
		var tv := {"realm": rname, "ruler": lname, "capital": cap, "old": String(was[1]) if String(was[1]) != "" else "The old ruler"}
		if how != "":
			n += _herald_news("ruler|%d|%d" % [rid, leader], {"what": how, "vars": tv}, rid, now, 0.75, "event.Succession")
		else:
			n += _herald("ruler|%d|%d" % [rid, leader], "new_ruler", tv, rid, now, 0.75, "event.Succession")
	elif known == 0 and ongoing and leader != 0:
		var ls := int(r.get("last_succession_tick", -1))
		var recent := RealmKnobs.i(session, RealmKnobs.RECENT_SUCCESSION_DAYS)
		if ls >= 0 and (now - ls) <= recent * TICKS_PER_DAY:
			n += _herald("ruler|%d|%d" % [rid, leader], "ruler_recent", {"realm": rname, "ruler": lname, "capital": cap,
				"date": _date(ls), "days": _days(maxi(0, (now - ls) / TICKS_PER_DAY))}, rid, now, 0.6, "event.Succession")
	# A succession crisis (public: a rival claimant's plot).
	var claimant := int(r.get("crisis_claimant", 0))
	if claimant != 0:
		n += _herald("crisis|%d|%d" % [rid, claimant], "crisis", {"realm": rname, "ruler": lname,
			"claimant": String(r.get("crisis_claimant_name", "a rival")), "date": _date(int(r.get("crisis_since", now)))},
			rid, now, 0.8, "event.SuccessionCrisis")
	return n


## Cloud PR: a lord killed, an heir married, a town's petition answered, a claim by blood, cried the day after (RealmNews), the gravest first and not more
## than `most_a_day`. A throne and a rival at a succession have heralds of their own above.
func _watch_news(w: _World, rid: int, now: int, ongoing: bool) -> int:
	var n := 0
	var most := int((RealmNews.doc(session).get("rule", {}) as Dictionary).get("most_a_day", 2))
	for row: Dictionary in RealmNews.of_realm(session.chronicle, rid, w.setl, NEWS_DAYS):
		var what := String(row["what"])
		var hid := "news|%d" % int(row["event"])
		if RealmNews.THRONE.has(what) or what == "crisis" or proclaimed.has(hid):
			continue
		if ongoing:
			proclaimed[hid] = now                      # what was over before he came is no news to cry
		elif n < most:
			n += _herald_news(hid, row, rid, now, 0.7, String(NEWS_ENTRY[what]))
	return n


func _herald_news(hid: String, row: Dictionary, rid: int, now: int, importance: float, entry_key: String) -> int:
	var what := String(row["what"])
	return _tell(hid, what, _fill(String((RealmNews.doc(session).get("titles", {}) as Dictionary).get(what, "")), row["vars"]),
		RealmNews.line(session, "cried", {"what": what, "vars": row["vars"], "by_player": 0}), rid, now, importance, entry_key)


## A realm that was not there yesterday and came out of another: cried where the old one rules, and where the new one does. A worker of the Old Empire
## was told the price of timber on the day fourteen of his realm's towns went their own way, and had it three days later from a watchman's talk.
func _watch_breaks(w: _World, watched: Array[int], now: int, ongoing: bool) -> int:
	var quiet := ongoing or realms_seen.is_empty()             # a journey's first day, or a save from before this was kept
	var ids: Array = w.realms.keys()
	ids.sort()
	var n := 0
	for id: int in ids:
		if realms_seen.has(id):
			continue
		realms_seen[id] = true
		var r: Dictionary = w.realms[id]
		var old: Dictionary = w.realms.get(int(r.get("origin", 0)), {})
		if quiet or old.is_empty() or not bool(r.get("alive", true)) or int(r.get("settlements", 0)) < 1:
			continue
		var k := int(r["settlements"])
		var v := {"new": String(r.get("name", "")), "realm": String(old.get("name", "")), "leader": String(r.get("leader_name", "")), "n": k, "all": int(old.get("settlements", 0)) + k,
			"capital": String((w.setl.get(int(r.get("capital", 0)), {}) as Dictionary).get("name", "")), "more": k - 1}
		if int(old["id"]) in watched:
			n += _herald("broke|%d" % id, "broke_away" if k > 1 else "broke_away_one", v, int(old["id"]), now, 0.95, "event.Revolt")
		if id in watched:
			n += _herald("broke_ours|%d" % id, "broke_ours" if k > 2 else ("broke_ours_two" if k == 2 else "broke_ours_one"), v, id, now, 0.95, "event.Revolt")
	return n


# ------------------------------------------------------------------ a/c. what is within reach

## Settlements within reach of the valley: its hamlets' settlements and any within `politics.watch_reach_km`.
func reach_settlements(w: _World, valley_sid: int) -> Dictionary:
	var out := {}
	var v: Dictionary = w.setl.get(valley_sid, {})
	if v.is_empty():
		return out
	var reach_vox := RealmKnobs.f(session, RealmKnobs.WATCH_REACH_KM) * 1000.0 * VOX_PER_M
	var vm: Variant = session.get(&"valley_map")
	if vm is Object and vm != null:
		for h: Dictionary in (vm as Object).get(&"hamlets"):
			var hs := int(h.get("settlement_id", 0))
			if w.setl.has(hs):
				out[hs] = _dist_vox(v, w.setl[hs])
	for sid: int in w.setl.keys():
		var d := _dist_vox(v, w.setl[sid])
		if d <= reach_vox:
			out[sid] = d
	return out


static func _dist_vox(a: Dictionary, b: Dictionary) -> float:
	return Vector2(float(int(a.get("x", 0)) - int(b.get("x", 0))), float(int(a.get("z", 0)) - int(b.get("z", 0)))).length()


## A way as people on foot count it (QA AUDIT_9: "They come to Elorthas, 730 m away"), eight hours of it to a day.
func _dist_text(vox: float) -> String:
	var minutes := vox / VOX_PER_M / WALK_M_PER_MIN
	var hours := roundi(minutes / 60.0)
	var key := "few" if minutes < 8.0 else "quarter" if minutes < 22.0 else "half" if minutes < 45.0 else "hour" if hours <= 1 else "hours" if hours < 7 else "day" if hours < 13 else "days"
	var words: Dictionary = _texts().get("dist", {})
	return String(words.get(key, "")).format({"n": hours if key == "hours" else roundi(hours / 8.0)})


func _watch_reach(w: _World, valley_sid: int, vrealm: int, now: int, ongoing: bool, out: Dictionary) -> int:
	var n := 0
	var reach := reach_settlements(w, valley_sid)
	var valley := _valley_name(valley_sid)
	var v: Dictionary = w.setl.get(valley_sid, {})
	var reach_vox := RealmKnobs.f(session, RealmKnobs.WATCH_REACH_KM) * 1000.0 * VOX_PER_M
	var sids: Array = reach.keys()
	sids.sort()
	# Hosts on the march: an army within reach, or whose goal is within reach.
	for a: Dictionary in w.armies:
		var goal := int(a.get("goal", 0))
		var d_here := _dist_vox(v, a)
		if not reach.has(goal) and d_here > reach_vox:
			continue
		var gs: Dictionary = w.setl.get(goal, {})
		var owner: Dictionary = w.realms.get(int(a.get("owner", 0)), {})
		var besieging := not gs.is_empty() and bool(gs.get("besieged", false)) and int(gs.get("owner", 0)) != int(a.get("owner", 0))
		var vars := {"troops": _num(int(a.get("troops", 0))), "owner": String(owner.get("name", "a realm")),
			"enemy": String(owner.get("name", "a realm")), "leader": _leader_name(a),
			"goal": String(gs.get("name", "the open country")), "place": String(gs.get("name", "")), "valley": valley,
			"dist": _dist_text(_dist_vox(v, gs) if not gs.is_empty() else d_here)}
		var concerned: Array[int] = [int(a.get("owner", 0)), int(gs.get("owner", 0))]
		if besieging:
			n += _herald("siege|%d|%d" % [goal, int(a.id)], "siege", vars, 0, now, 0.75, "event.Siege", concerned, reach, _ringed(goal))
		elif goal != 0 and _comes_as_foe(w, a, gs):
			n += _herald("army|%d|%d" % [int(a.id), goal], "army_near", vars, 0, now, 0.6, "event.ArmyNear", concerned, reach)
	# Refugees: captured, sacked, besieged, starving.
	var migration_on := is_migration_enabled()
	for sid: int in sids:
		if sid == valley_sid:
			continue
		var st: Dictionary = w.setl[sid]
		var owner_now := int(st.get("owner", 0))
		var vars2 := {"place": String(st.get("name", "")), "valley": valley, "dist": _dist_text(float(reach[sid])),
			"owner": String((w.realms.get(owner_now, {}) as Dictionary).get("name", "a new lord"))}
		var had := owners_seen.has(sid)
		var was := int(owners_seen.get(sid, owner_now))
		owners_seen[sid] = owner_now
		if migration_on and had and was != owner_now:
			var kind := "refugees_sacked" if bool(st.get("fire", false)) else "refugees_captured"
			out.refugees += _refugees("ref|%d|owner|%d" % [sid, owner_now], kind, vars2, sid, now)
		if migration_on and bool(st.get("besieged", false)):
			out.refugees += _refugees("ref|%d|siege|%d" % [sid, _besieger(w, sid)], "refugees_besieged", vars2, sid, now)
		var fam := bool(st.get("famine", false))
		if fam and not famine_seen.has(sid):
			famine_seen[sid] = true
			if migration_on:
				out.refugees += _refugees("ref|%d|famine|%d" % [sid, now / TICKS_PER_DAY], "refugees_famine", vars2, sid, now)
		elif not fam:
			famine_seen.erase(sid)
	return n


## A host marches "on" a town that is not its own realm's and not at peace with it. After a peace it stands about there for days and
## goes home: that is no news to frighten a town with that has just paid for its peace.
func _comes_as_foe(w: _World, army: Dictionary, goal: Dictionary) -> bool:
	var a := int(army.get("owner", 0))
	var b := int(goal.get("owner", 0))
	if goal.is_empty() or b == 0 or a == b:
		return goal.is_empty() or b == 0
	return b in Array((w.realms.get(a, {}) as Dictionary).get("enemies", PackedInt64Array()))


func _besieger(w: _World, sid: int) -> int:
	for a: Dictionary in w.armies:
		if int(a.get("goal", 0)) == sid:
			return int(a.id)
	return 0


## A troubled world is seen before the Flagon's door (cloud PR; QA WORLDS_1): on a new journey's first day people come in
## from the nearest town, driven by the war that is on or by what the wild has become. Once, never on a loaded journey.
func _first_day_refugees(w: _World, valley_sid: int, now: int) -> int:
	var st: Variant = (session.journey.get("start", {}) as Dictionary).get("tick") if session.get(&"journey") is Dictionary and session.journey.get("start") is Dictionary else null
	if st == null or absi(now - int(st)) >= TICKS_PER_DAY:
		return 0
	var f := TownWorld.of_session(session)
	var tpl := ""
	if int(f.get("wars", 0)) > 0 or f.has("far_a"):
		tpl = "refugees_fighting"
	elif int(f.get("wild", 1)) >= 4:
		tpl = "refugees_wild"
	if tpl == "":
		return 0
	var home: Dictionary = w.setl.get(valley_sid, {})
	var from := 0
	for sid: int in w.setl.keys():
		if sid != valley_sid and not home.is_empty() and (from == 0 or _dist_vox(home, w.setl[sid]) < _dist_vox(home, w.setl[from])):
			from = sid
	if from == 0:
		return 0
	return _refugees("ref|first|%d" % from, tpl, {"place": String((w.setl[from] as Dictionary).get("name", "")), "valley": String(home.get("name", "")),
		"dist": _dist_text(_dist_vox(home, w.setl[from])), "owner": String(f.get("far_a", ""))}, from, now)


func _refugees(hid: String, tpl: String, vars: Dictionary, from_sid: int, now: int) -> int:
	if not is_migration_enabled():
		return 0
	if proclaimed.has(hid):
		return 0
	proclaimed[hid] = now
	var text := _fill(_line(tpl), vars)
	var title := _fill(_title("refugees"), vars)
	_post_board(hid, "refugees", title, text, now)
	var valley_sid := int(session.active_settlement_id)
	for slot: int in _slots():
		if _slot_here(slot) != valley_sid:
			continue
		_notify(slot, "event.Refugees", text, valley_sid, now, 0.55)
		_rumour(slot, "realm_" + hid, text, valley_sid, now)
	_log(hid, "refugees", title, text, now, 0, {"from": from_sid})
	# Part 3: the refugees walk in, named (RealmCollectors; the bodies are RealmArrivalsView's).
	var rc := RealmCollectors.of(session)
	if rc != null:
		rc.refugees_arrive(hid, tpl, from_sid, vars, now)
	return 1


# ------------------------------------------------------------------ b. the levy

## Whether the resident `key` marches with the levy now (AUDIT_2 lord R3-L8: what stands empty while they are gone).
## One who fell is not "away": the town has filled the place by then.
static func on_levy(p_session: Object, key: String) -> bool:
	var rw: Variant = p_session.get(&"realm_watch") if p_session != null else null
	return rw is RealmWatch and String((rw as RealmWatch).absent_keys.get(key, "")) == "levy"


static var planted_levy_anywhere := false      # tests: the town he happens to stand in has the home town's people, as before


## The names of the stall-keepers who march with the levy now, sorted by key.
func levied_keepers() -> Array[String]:
	var out: Array[String] = []
	var st := _store()
	if st == null:
		return out
	var by_key := {}
	for id: int in (st.get(&"extra") as Dictionary):
		var ex: Dictionary = st.extra[id]
		if String(ex.get("job", "")) in STALL_JOBS and String(absent_keys.get(String(ex.get("key", "")), "")) == "levy":
			by_key[String(ex["key"])] = String(st.call(&"display_name", id))
	var ks := by_key.keys()
	ks.sort()
	for k: String in ks:
		out.append(by_key[k])
	return out


## The stall-keepers who are in town: alive, free, and neither with a levy nor fallen in one.
func keepers_home() -> int:
	var st := _store()
	var n := 0
	if st == null:
		return n
	for id: int in (st.get(&"extra") as Dictionary):
		var ex: Dictionary = st.extra[id]
		var fl := int((st.persons.get(id, {}) as Dictionary).get("flags", 0))
		if String(ex.get("job", "")) in STALL_JOBS and not absent_keys.has(String(ex.get("key", ""))) and (fl & 1) != 0 and (fl & (8 | 64 | 128 | 256)) == 0:
			n += 1
	return n


## Eligible residents of Belorgard's store, sorted by key: {id, key, name, keeper}.
func levy_pool() -> Array:
	var out: Array = []
	var st := _store()
	if st == null:
		return out
	var ids: Array = (st.get(&"extra") as Dictionary).keys()
	ids.sort()
	for id: int in ids:
		var ex: Dictionary = st.extra[id]
		var key := String(ex.get("key", ""))
		if key == "" or absent_keys.has(key):
			continue
		if not (String(ex.get("job", "")) in LEVY_JOBS) or not (String(ex.get("age_band", "adult")) in LEVY_AGES):
			continue
		var p: Dictionary = st.persons.get(id, {})
		var fl := int(p.get("flags", 0))
		if (fl & 1) == 0 or (fl & (8 | 64 | 128 | 256)) != 0:   # alive; not a player, captive, outlaw or companion
			continue
		out.append({"id": id, "key": key, "name": String(st.call(&"display_name", id)),
			"keeper": String(ex.get("job", "")) in STALL_JOBS})
	return out


func _watch_levy(w: _World, valley_sid: int, vrealm: int, now: int) -> Dictionary:
	var res := {"levied": 0, "returned": 0}
	if vrealm == 0:
		return res
	var r: Dictionary = w.realms.get(vrealm, {})
	var at_war := int(r.get("wars", 0)) > 0
	var army_id := int(r.get("army", 0))
	var army: Dictionary = {}
	for a: Dictionary in w.armies:
		if int(a.id) == army_id:
			army = a
	var v: Dictionary = w.setl.get(valley_sid, {})
	# A host in the field (raised at war, the Chronicle's own rule) that the valley has not answered yet.
	if not army.is_empty() and not levies.has(army_id):
		var troops := int(army.get("troops", 0))
		var rpop := maxi(1, int(r.get("population", 1)))
		var share := float(troops) / float(rpop)
		var town := maxi(1, int(roundf(float(int(v.get("population", 0))) * share)))
		var pool := levy_pool()
		var named := mini(mini(RealmKnobs.i(session, RealmKnobs.LEVY_NAMED_MAX), pool.size()),
			maxi(1, int(ceil(float(town) / float(LEVY_PER_FAMILIAR)))))
		var raised := int(army.get("created", now))
		var picks: Array = []
		var cur := _PeopleRng.Cursor.new(_seed(), army_id, _PeopleRng.PPL_DECISION, raised ^ SALT_LEVY)
		var spare := keepers_home() - keepers_left      # the stall-keepers this levy may take
		var stayed: Array = []
		while picks.size() < named and not pool.is_empty():
			var drawn: Dictionary = pool.pop_at(cur.below(pool.size()))
			if bool(drawn.keeper):
				if spare <= 0:
					stayed.append(String(drawn.name))
					continue
				spare -= 1
			picks.append(drawn)
		var marched: Array = []
		var names: Array = []
		for p: Dictionary in picks:
			marched.append(String(p.key))
			names.append(String(p.name))
			absent_keys[String(p.key)] = "levy"
		levies[army_id] = {"realm": vrealm, "raised": raised, "levied_tick": now, "troops0": troops, "troops_last": troops,
			"town_levy": town, "share_pm": int(roundf(share * 1000.0)), "marched": marched, "names": names, "stayed": stayed, "fates": {},
			"closed": false, "closed_tick": -1}
		var others := town - names.size()
		var who := _join(names + (["%d others" % others] if others > 0 else [])) if not names.is_empty() else _line("levy_nobody_known")
		var vars := {"count": town, "valley": _valley_name(valley_sid), "realm": String(r.get("name", "the realm")),
			"troops": _num(troops), "realm_pop": _num(rpop), "share": "%.1f%%" % (share * 100.0), "names": who}
		var tpl := "levy" if (now - raised) <= TICKS_PER_DAY else "levy_ongoing"
		var hid := "levy|%d" % army_id
		if not proclaimed.has(hid):
			proclaimed[hid] = now
			var title := _fill(_title("levy"), vars)
			var text := _fill(_line(tpl), vars)
			if not stayed.is_empty():
				text += " " + _fill(_line("levy_stayed" if stayed.size() > 1 else "levy_stayed_one"), {"names": _join(stayed), "valley": vars.valley})
			_post_board(hid, "levy", title, text, now)
			for slot: int in _slots():
				_notify(slot, "event.Levy", text, valley_sid, now, 0.8, _slot_here(slot))
				if _slot_here(slot) == valley_sid:
					for i in names.size():
						_rumour(slot, "levy_%d_%s" % [army_id, marched[i]], _fill(_rumour_line("levy_marched"),
							{"name": names[i], "realm": vars.realm}), valley_sid, now)
					for i2 in stayed.size():
						_rumour(slot, "levy_%d_stayed_%d" % [army_id, i2], _fill(_rumour_line("levy_stayed"),
							{"name": stayed[i2], "realm": vars.realm, "valley": vars.valley}), valley_sid, now)
			_log(hid, "levy", title, text, now, vrealm, {"marched": marched.duplicate(), "stayed": stayed.duplicate(), "town_levy": town, "troops": troops,
				"realm_pop": rpop})
		res.levied = names.size()
	# Hosts in the field: their losses; a host gone (disbanded, destroyed) or peace brings the levy home.
	var ids: Array = levies.keys()
	ids.sort()
	for aid: int in ids:
		var lv: Dictionary = levies[aid]
		if bool(lv.closed):
			continue
		var alive: Dictionary = {}
		for a2: Dictionary in w.armies:
			if int(a2.id) == aid:
				alive = a2
		if not alive.is_empty():
			lv["troops_last"] = int(alive.get("troops", 0))
		var lr: Dictionary = w.realms.get(int(lv.realm), {})
		if not alive.is_empty() and int(lr.get("wars", 0)) > 0:
			continue
		res.returned += _levy_home(aid, lv, lr, valley_sid, now)
	return res


func _levy_home(aid: int, lv: Dictionary, lr: Dictionary, valley_sid: int, now: int) -> int:
	lv["closed"] = true
	lv["closed_tick"] = now
	var loss := clampf(1.0 - float(int(lv.troops_last)) / float(maxi(1, int(lv.troops0))), 0.0, 1.0)
	var fell_p := clampf(RealmKnobs.f(session, RealmKnobs.LEVY_FELL_RATE) * (0.5 + loss), 0.0, 0.9)
	var hurt_p := clampf(RealmKnobs.f(session, RealmKnobs.LEVY_WOUNDED_RATE) * (0.5 + loss), 0.0, 0.9)
	var cur := _PeopleRng.Cursor.new(_seed(), aid, _PeopleRng.PPL_DECISION, int(lv.raised) ^ SALT_RETURN)
	var whole: Array = []
	var hurt: Array = []
	var fell: Array = []
	var fates: Dictionary = lv.fates
	var st := _store()
	for i in (lv.marched as Array).size():
		var key := String(lv.marched[i])
		var nm := String(lv.names[i])
		var u := cur.below(1000)
		var fate := "fell" if u < int(fell_p * 1000.0) else ("hurt" if u < int((fell_p + hurt_p) * 1000.0) else "whole")
		if String(fates.get(key, "")) == "fell":
			fate = "fell"                              # fell on an instanced battle's field (ValleyBattle): no draw changes it
		fates[key] = fate
		if fate == "fell":
			fell.append(nm)
			absent_keys[key] = "fell"
		else:
			absent_keys.erase(key)
			(hurt if fate == "hurt" else whole).append(nm)
			if st != null and fate == "hurt":
				var pid: int = st.call(&"person_by_key", StringName(key))
				if pid != 0:
					(st.extra[pid] as Dictionary)["levy_wounded"] = true
	var rname := String(lr.get("name", "the realm"))
	var parts: Array = []
	if not whole.is_empty():
		parts.append(_fill(_line("levy_return_whole"), {"names": _join(whole)}))
	if not hurt.is_empty():
		parts.append(_fill(_line("levy_return_hurt"), {"names": _join(hurt)}))
	if not fell.is_empty():
		parts.append(_fill(_line("levy_return_fell"), {"names": _join(fell)}))
	var vars := {"realm": rname, "days": _days(maxi(0, (now - int(lv.levied_tick)) / TICKS_PER_DAY)), "returned": " ".join(parts)}
	var hid := "levy_return|%d" % aid
	if proclaimed.has(hid):
		return 0
	proclaimed[hid] = now
	var title := _fill(_title("levy_return"), vars)
	var text := _fill(_line("levy_return"), vars).strip_edges()
	_post_board(hid, "levy_return", title, text, now)
	for slot: int in _slots():
		_notify(slot, "event.Levy", text, valley_sid, now, 0.8, _slot_here(slot))
		if _slot_here(slot) != valley_sid:
			continue
		for nm2: String in fell:
			_rumour(slot, "levy_fell_%d_%s" % [aid, nm2.to_lower().replace(" ", "_")],
				_fill(_rumour_line("levy_fell"), {"name": nm2, "realm": rname}), valley_sid, now)
		for nm3: String in hurt:
			_rumour(slot, "levy_hurt_%d_%s" % [aid, nm3.to_lower().replace(" ", "_")],
				_fill(_rumour_line("levy_hurt"), {"name": nm3, "realm": rname}), valley_sid, now)
	_log(hid, "levy_return", title, text, now, int(lv.realm), {"whole": whole, "hurt": hurt, "fell": fell, "loss": loss})
	return whole.size() + hurt.size()


## Writes `absent_keys` into Belorgard's store (`extra[id].away`), so a store rebuilt or loaded follows the roll.
func _apply_absence() -> void:
	var st := _store()
	if st == null:
		return
	for id: int in (st.extra as Dictionary).keys():
		var ex: Dictionary = st.extra[id]
		var key := String(ex.get("key", ""))
		if absent_keys.has(key):
			ex["away"] = String(absent_keys[key])
		elif ex.has("away"):
			ex.erase("away")


# ------------------------------------------------------------------ d. stale boot snapshots

## Brings the boot-time snapshots of realm state up to date IN PLACE (see the class notes). Returns what it touched.
func refresh_snapshots() -> Dictionary:
	var us0 := Time.get_ticks_usec()
	var s := session
	var out := {"factions": 0, "settlements": 0, "density": 0, "mercenary": 0}
	if s == null or s.get(&"chronicle") == null:
		return out
	var w := _read_world(s.chronicle)
	# FactionLedger (ProgressionWorld, bound once at join): rulers, capitals, names, owners. Motions are kept.
	var prog: Variant = s.get(&"progression")
	var fl: Variant = (prog as Object).get(&"faction_ledger") if prog is Object and prog != null else null
	if fl is Object and fl != null:
		var facs: Dictionary = (fl as Object).get(&"factions")
		var key_by_rid := {}
		for fid: String in facs.keys():
			var f: Dictionary = facs[fid]
			var rid := int(f.get("chronicle_faction_id", 0))
			if rid == 0 or not w.realms.has(rid):
				continue
			key_by_rid[rid] = fid
			var r: Dictionary = w.realms[rid]
			f["name"] = String(r.get("name", f.get("name", fid)))
			f["chronicle_leader_id"] = int(r.get("leader", 0))
			f["chronicle_capital_id"] = int(r.get("capital", 0))
			out.factions += 1
		var fsetl: Dictionary = (fl as Object).get(&"settlements")
		for sid: int in fsetl.keys():
			if w.setl.has(sid) and key_by_rid.has(int(w.setl[sid].get("owner", 0))):
				(fsetl[sid] as Dictionary)["controlling_faction"] = String(key_by_rid[int(w.setl[sid].owner)])
				out.settlements += 1
	# M5 density director (quest board): famine / siege stress of its settlements.
	var bd: Variant = s.get(&"quest_board")
	var dd: Variant = (bd as Object).get(&"density") if bd is Object and bd != null else null
	if dd is Object and dd != null:
		var ds: Dictionary = (dd as Object).get(&"_settlements")
		for sid2: int in ds.keys():
			if not w.setl.has(sid2):
				continue
			var live: Dictionary = w.setl[sid2]
			var rec: Dictionary = ds[sid2]
			var fam := bool(live.get("famine", false))
			var bsg := bool(live.get("besieged", false))
			rec["famine"] = fam
			rec["besieged"] = bsg
			rec["stress"] = clampf(clampf(float(live.get("unrest", 0.0)), 0.0, 1.0) + (0.45 if fam else 0.0) + (0.5 if bsg else 0.0), 0.0, 1.0)
			out.density += 1
	# The mercenary board (road encounters): wars, rulers, owners, sieges. Contracts are kept.
	var ms: Variant = mercenary_getter.call() if mercenary_getter.is_valid() else null
	if ms is Object and ms != null and bool((ms as Object).get(&"chronicle_bound")):
		var mr: Dictionary = (ms as Object).get(&"realms")
		for rid2: int in mr.keys():
			if w.realms.has(rid2):
				var r2: Dictionary = w.realms[rid2]
				var m: Dictionary = mr[rid2]
				m["wars"] = int(r2.get("wars", 0))
				m["alive"] = bool(r2.get("alive", true))
				m["leader_name"] = String(r2.get("leader_name", m.get("leader_name", "")))
				m["population"] = maxi(100, int(r2.get("population", 400)))
				out.mercenary += 1
		var msetl: Dictionary = (ms as Object).get(&"settlements")
		for sid3: int in msetl.keys():
			if w.setl.has(sid3):
				(msetl[sid3] as Dictionary)["owner_realm"] = int(w.setl[sid3].get("owner", 0))
				(msetl[sid3] as Dictionary)["besieged"] = bool(w.setl[sid3].get("besieged", false))
				out.mercenary += 1
	last_refresh_usec = Time.get_ticks_usec() - us0
	max_refresh_usec = maxi(max_refresh_usec, last_refresh_usec)
	out["usec"] = last_refresh_usec
	return out


# ------------------------------------------------------------------ the instanced battle (ValleyBattle)

## A battle's news: the board, an on-screen notice for every slot in `sid` (or within reach of it), the log. Returns
## the text. `tpl`/`title` are keys of the herald words (data/surfacing/realm_heralds.json).
func battle_notice(hid: String, title: String, tpl: String, vars: Dictionary, realm: int, sid: int, importance: float,
		extra: Dictionary = {}) -> String:
	var text := _fill(_line(tpl), vars)
	var ttl := _fill(_title(title), vars)
	if proclaimed.has(hid):
		return text
	var now := int(session.chronicle.call(&"get_tick"))
	proclaimed[hid] = now
	_post_board(hid, "battle", ttl, text, now)
	for slot: int in _slots():
		if _slot_here(slot) == sid:
			_notify(slot, "event.Battle", text, sid, now, importance)
	_log(hid, tpl, ttl, text, now, realm, extra)
	if notice_poll.is_valid():
		notice_poll.call(now * 1000)
	return text


## The levy resident `key` fell on a battle's field: away for good, a grief rumour in every slot in the valley.
func levy_fell_in_battle(army_id: int, key: String, name: String, vars: Dictionary) -> void:
	absent_keys[key] = "fell"
	var lv: Dictionary = levies.get(army_id, {})
	if not lv.is_empty():
		(lv["fates"] as Dictionary)[key] = "fell"
	var now := int(session.chronicle.call(&"get_tick"))
	var sid := int(session.active_settlement_id)
	var v := vars.duplicate()
	v["name"] = name
	for slot: int in _slots():
		if _slot_here(slot) == sid:
			_rumour(slot, "battle_fell_%d_%s" % [army_id, key], _fill(_rumour_line("battle_fell"), v), sid, now)
	_apply_absence()


func words(kind: String, key: String) -> String:
	match kind:
		"title":
			return _title(key)
		"rumour":
			return _rumour_line(key)
	return _line(key)


static func fill(tpl: String, vars: Dictionary) -> String:
	return _fill(tpl, vars)


# ------------------------------------------------------------------ surfaces

## A herald: once per `hid`, a proclamation on the board and a notice to every slot whose settlement belongs to
## `realm` (realm != 0), or to one of `concerned` realms, or lies within `reach`.
func _herald(hid: String, tpl: String, vars: Dictionary, realm: int, now: int, importance: float, entry_key: String,
		concerned: Array[int] = [], reach: Dictionary = {}, seen_by: Array[int] = []) -> int:
	return _tell(hid, tpl, _fill(_title(tpl), vars), _fill(_line(tpl), vars), realm, now, importance, entry_key, concerned, reach, seen_by)


func _tell(hid: String, tpl: String, title: String, text: String, realm: int, now: int, importance: float, entry_key: String,
		concerned: Array[int] = [], reach: Dictionary = {}, seen_by: Array[int] = []) -> int:
	if proclaimed.has(hid):
		return 0
	proclaimed[hid] = now
	_post_board(hid, "herald", title, text, now)
	var w_owner := {}
	for st: Dictionary in session.chronicle.call(&"get_settlements"):
		w_owner[int(st.id)] = int(st.owner)
	for slot: int in _slots():
		var here := _slot_here(slot)
		var prid := int(w_owner.get(here, 0))
		var tell := (realm != 0 and prid == realm) or (prid != 0 and prid in concerned) or reach.has(here)
		if tell and not slot in seen_by:
			_notify(slot, entry_key, text, here, now, importance)
	_log(hid, tpl, title, text, now, realm, {})
	return 1


## The slots that stand in town `sid` while the host lies before it: ValleySiege told them when it came.
func _ringed(sid: int) -> Array[int]:
	var out: Array[int] = []
	var st := ValleySiege.state_of(session)
	if st != null and not ValleySiege.planted_told_twice and not st.siege.is_empty() and int(st.siege.sid) == sid:
		for slot: int in _slots():
			if _slot_here(slot) == sid:
				out.append(slot)
	return out


func _post_board(hid: String, kind: String, title: String, text: String, now: int) -> void:
	var bd: Variant = session.get(&"quest_board")
	if not (bd is Object) or bd == null:
		return
	var procs: Array = (bd as Object).get(&"proclamations")
	procs.push_front({"quest_id": "realm:" + hid, "kind": kind, "source": "realm", "title": title, "text": text,
		"tick": now, "date": _ChronicleFormat.format_calendar_tick(now), "settlement_id": int(session.active_settlement_id)})
	var cap := int(ValleyQuestBoard.MAX_PROCLAMATIONS)
	if procs.size() > cap:
		procs.resize(cap)


## `here`: where the slot stands when that is not where it is told (0: told on the spot).
func _notify(slot: int, entry_key: String, text: String, sid: int, now: int, importance: float, here := 0) -> void:
	var nf: Object = session.get(&"notice_feed")
	if nf == null:
		return
	# Several heralds of one day are spaced by the feed's toast interval, so each is shown, not merged or held back.
	var bump := int(_ms_bump.get(slot, 0))
	_ms_bump[slot] = bump + 1
	nf.call(&"push_notice", slot, entry_key, {"text": text, "settlement_id": sid, "player_settlement_id": here if here != 0 else sid,
		"in_settlement": here == 0 or here == sid, "tick": now, "now_ms": now * 1000 + bump * int(nf.get(&"toast_min_interval_ms")),
		"importance": importance})


func _rumour(slot: int, rid: String, text: String, sid: int, now: int) -> void:
	var ql: Object = session.get(&"quest_log")
	if ql != null and text != "":
		ql.call(&"record_rumor", slot, {"rumor_id": rid, "settlement_id": sid, "tick": now, "text": text})


func _log(hid: String, kind: String, title: String, text: String, now: int, realm: int, extra: Dictionary) -> void:
	var rec := {"id": hid, "kind": kind, "title": title, "text": text, "tick": now, "realm": realm}
	rec.merge(extra)
	log.append(rec)
	if log.size() > MAX_LOG:
		log = log.slice(log.size() - MAX_LOG)


# ------------------------------------------------------------------ text (theme data)

func _texts() -> Dictionary:
	if not _text.is_empty():
		return _text
	var theme := String(session.get(&"theme_id")) if session != null else "fantasy"
	var d: Variant = DataRoot.load_json(HERALDS_REL % theme)
	if not (d is Dictionary):
		d = DataRoot.load_json(HERALDS_DEFAULT)
	_text = d if d is Dictionary else {"titles": {}, "lines": {}, "rumours": {}}
	return _text


## "1 day", "3 days", in the theme's words.
func _days(n: int) -> String:
	return String((_texts().get("spans", {}) as Dictionary).get("day" if n == 1 else "days", "{n} days")).replace("{n}", str(n))


## Why the enemy `eid` made war on realm `r`, as its herald gave it out (ValleyWarCampaign.why_war); "" where our own realm declared it.
func _why(r: Dictionary, eid: int) -> String:
	var ch: Object = session.chronicle
	if not ch.has_method(&"war_terms"):
		return ""
	for row: Dictionary in ch.call(&"war_terms", int(r.get("leader", 0))):
		if int(row.get("realm", 0)) == eid and int(row.get("declared_by", 0)) == eid:
			return ValleyWarCampaign._after(ValleyWarCampaign.why_war(row))
	return ""


func _title(k: String) -> String:
	return String((_texts().get("titles", {}) as Dictionary).get(k, k))


func _line(k: String) -> String:
	return String((_texts().get("lines", {}) as Dictionary).get(k, k))


func _rumour_line(k: String) -> String:
	return String((_texts().get("rumours", {}) as Dictionary).get(k, k))


static func _fill(tpl: String, vars: Dictionary) -> String:
	var out := tpl
	for k: String in vars.keys():
		out = out.replace("{%s}" % k, str(vars[k]))
	return _sentence_case(out)


## Capitalises the first letter of the text and of each sentence ("Hear ye! the Empire" -> "Hear ye! The Empire").
static func _sentence_case(t: String) -> String:
	var out := ""
	var start := true
	for i in t.length():
		var c := t[i]
		if start and c != " " and c != "\"" and c != "(":
			c = c.to_upper()
			start = false
		elif c in [".", "!", "?"]:
			start = true
		elif start and c != " ":
			start = false
		out += c
	return out


static func _join(names: Array) -> String:
	if names.is_empty():
		return ""
	if names.size() == 1:
		return String(names[0])
	return "%s and %s" % [", ".join(PackedStringArray(names.slice(0, names.size() - 1))), String(names[-1])]


static func _num(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _date(tick: int) -> String:
	return _ChronicleFormat.format_calendar_tick(tick)


func _valley_name(sid: int) -> String:
	return String(session.call(&"settlement_name", sid))


static func _leader_name(army: Dictionary) -> String:
	var n := String(army.get("leader_name", ""))
	return n if n != "" else "their captain"


func _store() -> Object:
	var dl: Variant = session.get(&"deeds") if session != null else null
	if not (dl is Object) or dl == null:
		return null
	return (dl as Object).call(&"ensure")


func _seed() -> int:
	return int(session.get(&"world_seed")) if session != null else 1


# ------------------------------------------------------------------ save

func to_save_dict() -> Dictionary:
	var out := {"schema_version": SCHEMA_VERSION, "proclaimed": proclaimed.duplicate(true), "wars_seen": wars_seen.duplicate(true),
		"leaders": leaders.duplicate(true), "levies": levies.duplicate(true), "owners_seen": owners_seen.duplicate(true), "realms_seen": realms_seen.duplicate(true),
		"famine_seen": famine_seen.duplicate(true), "absent_keys": absent_keys.duplicate(true), "log": log.duplicate(true),
		"last_day": last_day, "started": started}
	if not knob_systems_migration:
		out["systems_migration"] = knob_systems_migration
	return out


func from_save_dict(d: Dictionary) -> String:
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported realm watch schema_version"
	for f: String in ["proclaimed", "wars_seen", "leaders", "levies", "owners_seen", "realms_seen", "famine_seen"]:
		if not (d.get(f, {}) is Dictionary):
			return "realm watch %s is not a Dictionary" % f
	if not (d.get("absent_keys", {}) is Dictionary) or not (d.get("log", []) is Array):
		return "realm watch absent_keys/log malformed"
	proclaimed = (d.get("proclaimed", {}) as Dictionary).duplicate(true)
	wars_seen = (d.get("wars_seen", {}) as Dictionary).duplicate(true)
	leaders = (d.get("leaders", {}) as Dictionary).duplicate(true)
	levies = (d.get("levies", {}) as Dictionary).duplicate(true)
	owners_seen = (d.get("owners_seen", {}) as Dictionary).duplicate(true)
	realms_seen = (d.get("realms_seen", {}) as Dictionary).duplicate(true)
	famine_seen = (d.get("famine_seen", {}) as Dictionary).duplicate(true)
	absent_keys.clear()                              # in place: the schedule table holds this Dictionary
	absent_keys.merge(d.get("absent_keys", {}) as Dictionary)
	log = (d.get("log", []) as Array).duplicate(true)
	last_day = int(d.get("last_day", -1))
	started = bool(d.get("started", false))
	if d.has("systems_migration"):
		knob_systems_migration = bool(d["systems_migration"])
		_migration_knob_explicit = true
	else:
		knob_systems_migration = true
		_migration_knob_explicit = false
	return ""


func _apply_staged() -> void:
	var st: Dictionary = _adapter.staged
	_adapter.has_staged = false
	_adapter.staged = {}
	if st.is_empty():
		reset()
		return
	var err := from_save_dict(ValleyPeopleSave.decode(st) as Dictionary)
	if err != "":
		push_warning("RealmWatch: %s" % err)
		reset()
	_apply_absence()


## GameSession subsystem `valley_realm_watch` (NOTB, mixed: shared section only). Values go through
## ValleyPeopleSave.encode so int keys and 64-bit ids come back as they were. A load stages what it read; the watch
## applies it when the Chronicle next moves or on its next update (a save without the section resets the watch).
class SaveAdapter extends RefCounted:
	var _watch_ref: WeakRef
	var staged: Dictionary = {}
	var has_staged := false

	func _init(w: RealmWatch) -> void:
		_watch_ref = weakref(w)

	func save_chunk_tag() -> String:
		return "NOTB"

	func save_chunk_scope() -> String:
		return "mixed"

	func begin_staged_load() -> void:
		staged = {}
		has_staged = false         # a save without our section: the watch resets when it sees the Chronicle go back

	func save_shared_dict() -> Dictionary:
		var w: RealmWatch = _watch_ref.get_ref()
		if w == null:
			return {"schema_version": SCHEMA_VERSION}
		if has_staged and not staged.is_empty():
			return {"schema_version": SCHEMA_VERSION, "watch": staged.duplicate(true)}
		var e := ValleyPeopleSave.encode(w.to_save_dict())
		if not bool(e.ok):
			push_warning("RealmWatch: cannot save: %s" % String(e.error))
			return {"schema_version": SCHEMA_VERSION}
		return {"schema_version": SCHEMA_VERSION, "watch": e.v}

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_realm_watch shared section is not a Dictionary"}
		if int((d as Dictionary).get("schema_version", -1)) != SCHEMA_VERSION:
			return {"ok": false, "error": "valley_realm_watch: unsupported schema_version"}
		staged = ((d as Dictionary).get("watch", {}) as Dictionary).duplicate(true) if (d as Dictionary).get("watch") is Dictionary else {}
		has_staged = true
		return {"ok": true, "error": ""}
