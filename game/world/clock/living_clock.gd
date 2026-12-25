class_name LivingClock
extends Node
## WS4 "a living clock": the Chronicle follows the sky clock while you play (GAME_PLAN 4.2 game-time scale,
## VERTICAL_SLICE_PLAN R9 / WS4, lead decision Q4).
##
## WHAT IT DOES
##   - Reads `AtmosphereRig.get_run_minutes()` (game minutes the sky clock has RUN, never snapshot jumps) and moves
##     the Chronicle by the same number of ticks (1 tick = 1 game minute), in whole steps of `step_minutes`
##     (default 60: one Chronicle hour, the sim's own step, so the Chronicle and the sky stay on the same minute).
##   - Every step then queues refresh jobs that run ONE PER FRAME, so no frame carries the step and the refresh:
##       &"ingest"  new Chronicle events -> NoticeFeed (on-screen notices here, arrival digests elsewhere) and
##                  rumours in the player's quest log;
##       &"prices"  (day rollover) the market's buy/sell multipliers and stock from the Chronicle's price board;
##       &"quests"  (day rollover) QuestDirector.sync (situations -> quests, clocks, moot/resolved), with
##                  `skip_settled_closed` so quests closed on earlier days are not rebuilt (the 250 ms part);
##       &"map"     (day rollover) the local map from the Chronicle and the structure states;
##                  together these are ValleySession.sync_all(), split so each lands in its own frame;
##       &"scene"   (day rollover, or every `scene_refresh_minutes`) the scene's weather/sky/calendar refresh.
##   - A new journey starts at `DEFAULT_JOURNEY_START_HOUR` (15:00) of its start day:
##     `begin_journey()` moves a fresh Chronicle (minute 0 of a day) to that hour BEFORE the AtmosphereRig takes its
##     first snapshot, and the rig then starts its clock at the snapshot's own time of day.
##
## API FOR OTHER SYSTEMS (WS5 deeds and later lanes)
##   signal chronicle_advanced(from_tick, to_tick, days_crossed)
##       After every Chronicle move made by this clock (a step, or `advance_minutes()`), on the frame of the move.
##   signal day_rolled(day_start_tick, days_crossed)
##       Once per move that crossed at least one Chronicle midnight, after `chronicle_advanced`. The refresh jobs
##       (prices, quests, rumours, weather) are already queued; `flush_jobs()` runs them now when you need them done.
##   advance_minutes(minutes)  -> Dictionary
##       Moves the Chronicle through this clock (sleep, waiting, a deed's "days later") so the same refresh runs and
##       the same signals fire. Returns {from_tick, to_tick, days_crossed, usec}.
##   begin_passage(minutes), step_passage(), finish_passage(), cancel_passage()
##       The same move as advance_minutes + flush_jobs, one short step a call, for a caller that spreads it over
##       frames behind a loading card (ValleyPassage). The signals fire once, for the whole move, as in one go.
##   perf_report() -> Dictionary
##       Main-thread cost of the steps and jobs (max/last/total in microseconds), for route_perf and the gate test.
##
## Moves of the Chronicle made by anyone else (deeds' `advance_days`, the dev console) are noticed and left alone:
## the clock never runs the Chronicle backwards or catches up on them, and their events are not re-surfaced here
## (the code that moved the Chronicle surfaces its own news).
##
## Strictly MULTIPLAYER_READY: no player singletons (notices go to every slot registered in the NoticeFeed, keyed
## by `player_slot`), no raw RNG, no raw keys. Deterministic: the Chronicle is only ever stepped by whole ticks, so
## the same seed and the same tick give the same `state_hash` however the minutes were reached.

const _ChronicleFormat = preload("res://core/chronicle_format.gd")
const _PeopleEnums = preload("res://people/people_enums.gd")
const _SoundscapePrewarm = preload("res://world/clock/soundscape_prewarm.gd")

signal chronicle_advanced(from_tick: int, to_tick: int, days_crossed: int)
signal day_rolled(day_start_tick: int, days_crossed: int)

const TICKS_PER_DAY := 1440
const DEFAULT_STEP_MINUTES := 60
const PUMP_S := 0.25                 # seconds between reads of the sky clock (P1 perf, round six)
## When a new journey arrives: the journey's own number (JourneyStart).
const DEFAULT_JOURNEY_START_HOUR := float(preload("res://scenes/valley/journey_start.gd").START_HOUR)
## Weather and sky are refreshed at most this often (game minutes) between day rollovers.
const DEFAULT_SCENE_REFRESH_MINUTES := 180
## Chronicle events below this importance are left to the world (prices, books, talk): no notice item.
const DEFAULT_MIN_NOTICE_IMPORTANCE := 0.3
## At most this many events are turned into notices per step (the rest stay in the Chronicle and its book).
const MAX_EVENTS_PER_STEP := 24
## Rumours recorded per step for the place the player stands in.
const MAX_RUMOURS_PER_STEP := 2
## Settlement entity ids carry their type in the top byte (chronicle/src/ids.h: T_SETTLEMENT = 3).
const T_SETTLEMENT := 3
## Lane M (REACH §3.1): kinds about realms and their armies. When the realm of the place the player stands in is one
## of the event's realms (the binding's `realms`), these pass at the lower floor `politics.news_floor_realm` (an
## army raised is 0.2) instead of `min_notice_importance`, and a rumour of them is told where the player stands.
const REALM_KINDS := ["WarDeclared", "Peace", "RealmFell", "Succession", "SuccessionCrisis", "ArmyRaised",
	"ArmyDisbanded", "Battle", "FellInBattle", "SettlementCaptured", "Sacked", "Annexed", "Revolt", "AllianceCall"]
## Of those, the ones told on screen at once when the player's realm is involved (Peace and Succession are
## `next_visit` entries in channels.json: the capital's news; for one's own realm it is news now).
const REALM_TOAST_KINDS := ["WarDeclared", "Peace", "RealmFell", "Succession", "SuccessionCrisis"]

var session: ValleySession = null
var rig: AtmosphereRig = null
## False stops the clock moving the Chronicle (the sky keeps running).
var enabled: bool = true
var step_minutes: int = DEFAULT_STEP_MINUTES
var scene_refresh_minutes: int = DEFAULT_SCENE_REFRESH_MINUTES
var min_notice_importance: float = DEFAULT_MIN_NOTICE_IMPORTANCE
## Called (no arguments) by the &"scene" job: the owner's weather/sky/calendar refresh.
var scene_refresh: Callable = Callable()
## Called with `now_ms` after notices were ingested: the owner's toast bar poll.
var notice_poll: Callable = Callable()
## Returns the scene's SpatialAcousticsDirector (or null until it exists). When set, the clock builds the weather
## soundscape loops on worker threads once (soundscape_prewarm.gd), so the first rain it brings does not hitch.
var soundscape_director_getter: Callable = Callable()
var _prewarm: RefCounted = null

var _last_run_minutes: float = 0.0
var _pending_minutes: float = 0.0
var _known_tick: int = -1
var _event_cursor: int = 0
var _minutes_since_scene: int = 0
var _jobs: Array[StringName] = []
var _pump_wait := 0.0
## Lane M: refresh jobs other systems add (RealmWatch): name -> Callable (no arguments), queued on every day
## rollover after the built-in ones and run one per frame like them, with the same perf counters.
var _day_jobs: Dictionary = {}
var _day_job_order: Array[StringName] = []

# Perf (main thread, microseconds).
var _steps: int = 0
var _days: int = 0
var _external_jumps: int = 0
var _last_step_usec: int = 0
var _max_step_usec: int = 0
var _max_rollover_step_usec: int = 0
var _total_step_usec: int = 0
var _job_max_usec: Dictionary = {}
var _job_total_usec: Dictionary = {}
var _max_pump_usec: int = 0
var _notices_pushed: int = 0
var _rumours_recorded: int = 0
var _secret_skipped: int = 0
var _realm_routed: int = 0


func _init(p_session: ValleySession = null, p_rig: AtmosphereRig = null) -> void:
	var zzt := Time.get_ticks_usec()
	name = "LivingClock"
	zzt = LoadTrace.zz(zzt, "living_clock.gd _init:124")
	if p_session != null:
		bind_session(p_session)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _init:126")
	if p_rig != null:
		bind_rig(p_rig)


func _process(delta: float) -> void:
	# P1 perf (round six): the clock is read PUMP_S apart (4 Hz; the Chronicle moves in steps of an hour, 75 s of
	# play at the default day). Refresh jobs, and the soundscape prewarm while it runs, still take one a frame.
	var zzt := Time.get_ticks_usec()
	_pump_wait -= delta
	zzt = LoadTrace.zz(zzt, "living_clock.gd _process:134")
	if _pump_wait > 0.0 and _jobs.is_empty() and (_prewarm == null or bool(_prewarm.call(&"is_done"))) \
			and not _step_due():
		return
	zzt = LoadTrace.zz(zzt, "living_clock.gd _process:137")
	_pump_wait = PUMP_S
	zzt = LoadTrace.zz(zzt, "living_clock.gd _process:138")
	pump()


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	if _prewarm != null:
		_prewarm.call(&"finish")


func _poll_prewarm() -> void:
	var zzt := Time.get_ticks_usec()
	if _prewarm == null:
		if not soundscape_director_getter.is_valid():
			return
		var d: Variant = soundscape_director_getter.call()
		if d == null or not (d is Object) or not is_instance_valid(d):
			return
		_prewarm = _SoundscapePrewarm.new()
		_prewarm.call(&"start", d)
	elif not bool(_prewarm.call(&"is_done")):
		_prewarm.call(&"poll")


# ------------------------------------------------------------------------------ binding

func bind_session(p_session: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	session = p_session
	zzt = LoadTrace.zz(zzt, "living_clock.gd bind_session:163")
	if session != null:
		session.before_save = catch_up
	zzt = LoadTrace.zz(zzt, "living_clock.gd bind_session:165")
	_known_tick = _tick()
	zzt = LoadTrace.zz(zzt, "living_clock.gd bind_session:166")
	_event_cursor = _event_count()
	zzt = LoadTrace.zz(zzt, "living_clock.gd bind_session:167")
	_jobs.clear()
	zzt = LoadTrace.zz(zzt, "living_clock.gd bind_session:168")
	_quest_places.clear()


## Binds the sky clock. With `sync_hour` the rig's hour is set to the Chronicle's time of day (unless the rig holds
## an authored hour), so a loaded journey's sky shows the saved minute and the two clocks share one time.
func bind_rig(p_rig: AtmosphereRig, sync_hour: bool = true) -> void:
	var zzt := Time.get_ticks_usec()
	rig = p_rig
	zzt = LoadTrace.zz(zzt, "living_clock.gd bind_rig:175")
	if rig == null:
		return
	zzt = LoadTrace.zz(zzt, "living_clock.gd bind_rig:177")
	_last_run_minutes = rig.get_run_minutes()
	zzt = LoadTrace.zz(zzt, "living_clock.gd bind_rig:178")
	_pending_minutes = 0.0
	zzt = LoadTrace.zz(zzt, "living_clock.gd bind_rig:179")
	if sync_hour and _chronicle() != null and not rig.is_clock_held():
		var t := _tick()
		var rig_min := int(floor(rig.get_hour() * 60.0 + 0.0001))
		if rig_min != posmod(t, TICKS_PER_DAY):
			rig.set_hour(float(posmod(t, TICKS_PER_DAY)) / 60.0, false)
		rig.acknowledge_tick(t)


## Decision Q4: a fresh journey (Chronicle on minute 0 of a day) moves to `start_hour` of that same day. Call it
## after `ValleySession.boot()` and before the AtmosphereRig's first snapshot. A loaded save (or any Chronicle
## already past minute 0) is left alone. Returns {ok, moved, tick, from_tick, usec}.
func begin_journey(start_hour: float = DEFAULT_JOURNEY_START_HOUR) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_journey:192")
	if ch == null:
		return {"ok": false, "moved": false, "error": "no chronicle"}
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_journey:194")
	var t0 := _tick()
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_journey:195")
	var target_min := clampi(int(round(start_hour * 60.0)), 0, TICKS_PER_DAY - 1)
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_journey:196")
	if posmod(t0, TICKS_PER_DAY) != 0 or target_min == 0:
		_known_tick = t0
		return {"ok": true, "moved": false, "tick": t0, "from_tick": t0, "usec": 0}
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_journey:199")
	var us0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_journey:200")
	ch.call(&"run_to_tick", t0 + target_min)
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_journey:201")
	var usec := Time.get_ticks_usec() - us0
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_journey:202")
	_known_tick = _tick()
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_journey:203")
	_event_cursor = _event_count()
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_journey:204")
	if session != null:
		session.sync_all()
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_journey:206")
	if rig != null:
		rig.acknowledge_tick(_known_tick)
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_journey:208")
	return {"ok": true, "moved": true, "tick": _known_tick, "from_tick": t0, "usec": usec}


## The Chronicle is saved on its last whole step; the sky has run on since. Both go into the save (hundredths of a minute),
## so that a journey saved at 18:41 comes back at 18:41 (QA AUDIT_PLAYTEST_2), on the same day of the market's week. {} while an authored hour holds the sky.
func minutes_to_save() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if rig == null or not is_instance_valid(rig) or rig.is_clock_held():
		return {}
	zzt = LoadTrace.zz(zzt, "living_clock.gd minutes_to_save:216")
	return {"day": rig.get_day(), "sky_c": roundi(rig.get_hour() * 6000.0), "ahead_c": roundi((_pending_minutes + maxf(0.0, rig.get_run_minutes() - _last_run_minutes)) * 100.0)}


## Puts back what `minutes_to_save` gave, after the Chronicle was loaded. A save without it stands at the Chronicle's minute.
func restore_minutes(d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if rig == null or not is_instance_valid(rig) or rig.is_clock_held() or not (d.get("sky_c") is float or d.get("sky_c") is int):
		return
	zzt = LoadTrace.zz(zzt, "living_clock.gd restore_minutes:223")
	_known_tick = _tick()
	zzt = LoadTrace.zz(zzt, "living_clock.gd restore_minutes:224")
	_event_cursor = _event_count()
	zzt = LoadTrace.zz(zzt, "living_clock.gd restore_minutes:225")
	_last_run_minutes = rig.get_run_minutes()
	zzt = LoadTrace.zz(zzt, "living_clock.gd restore_minutes:226")
	_pending_minutes = clampf(float(d.get("ahead_c", 0)) / 100.0, -float(step_minutes), float(step_minutes))
	zzt = LoadTrace.zz(zzt, "living_clock.gd restore_minutes:227")
	rig.set_hour(clampf(float(d["sky_c"]) / 6000.0, 0.0, 23.9999), false)
	zzt = LoadTrace.zz(zzt, "living_clock.gd restore_minutes:228")
	if d.get("day") is float or d.get("day") is int:         # the sky's day too: the road, the wild and the market's week count by it
		rig.set_day(maxi(0, int(d["day"])))
	zzt = LoadTrace.zz(zzt, "living_clock.gd restore_minutes:230")
	rig.acknowledge_tick(_known_tick)


# ------------------------------------------------------------------------------ the clock

## Lives the whole hours the sky is ahead by, now. A save holds one hour of the difference at most (`ahead_c`): what was
## over it was lost, and the Chronicle stayed hours behind the sky from that load on (GT6, test_health_and_minute HM2).
func catch_up() -> void:
	var zzt := Time.get_ticks_usec()
	if rig == null or not is_instance_valid(rig) or rig.is_clock_held() or not enabled or passing():
		return
	zzt = LoadTrace.zz(zzt, "living_clock.gd catch_up:240")
	for _i in 48:
		if _pending_minutes + maxf(0.0, rig.get_run_minutes() - _last_run_minutes) < float(step_minutes):
			return
		flush_jobs()
		pump()


## One frame of the clock: at most ONE of (a queued refresh job, a Chronicle step). Returns what it did.
func pump() -> StringName:
	var zzt := Time.get_ticks_usec()
	if session == null or _chronicle() == null or passing():
		return &""
	zzt = LoadTrace.zz(zzt, "living_clock.gd pump:251")
	var us0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "living_clock.gd pump:252")
	var did: StringName = &""
	zzt = LoadTrace.zz(zzt, "living_clock.gd pump:253")
	_poll_prewarm()
	zzt = LoadTrace.zz(zzt, "living_clock.gd pump:254")
	if rig != null and is_instance_valid(rig):
		var m := rig.get_run_minutes()
		var d := m - _last_run_minutes
		_last_run_minutes = m
		if d > 0.0 and enabled:
			_pending_minutes += d
	zzt = LoadTrace.zz(zzt, "living_clock.gd pump:260")
	take_external()
	zzt = LoadTrace.zz(zzt, "living_clock.gd pump:261")
	if not _jobs.is_empty():
		did = _jobs.pop_front()
		_run_job(did)
	elif enabled and _pending_minutes >= float(step_minutes):
		# What it truly moved: the Chronicle tells the last minute it took a step at, and its steps lie on the hours. After an
		# order had left it at 09:06, the hour's step went to 10:00 and was booked as sixty minutes: six were lost for good.
		var r := _advance(step_minutes)
		_pending_minutes -= float(step_minutes if planted_whole_hours else maxi(1, int(r["to_tick"]) - int(r["from_tick"])))
		did = &"step"
	zzt = LoadTrace.zz(zzt, "living_clock.gd pump:270")
	var us := Time.get_ticks_usec() - us0
	zzt = LoadTrace.zz(zzt, "living_clock.gd pump:271")
	_max_pump_usec = maxi(_max_pump_usec, us)
	zzt = LoadTrace.zz(zzt, "living_clock.gd pump:272")
	return did


static var planted_whole_hours := false   # a planted fault for test_living_clock: every step is booked as the whole hour asked for
static var planted_sky_jumps := false     # a planted fault for test_living_clock: the sky also takes the minutes that are owed

## Someone else moved the Chronicle (an order, a deed's days, the console): counted once, here. Read before every weather
## snapshot too (LivingValley.apply_live_weather_to_scene): the rig moves its hour by any tick it was not told of, so an
## order followed by a change of weather moved the sky by the order's minutes and owed them as well (test_war_march, five
## minutes apart after the terms).
func take_external() -> void:
	var zzt := Time.get_ticks_usec()
	var now_t := _tick()
	zzt = LoadTrace.zz(zzt, "living_clock.gd take_external:284")
	if passing() or _known_tick < 0 or now_t == _known_tick:
		return
	# Their news is theirs to surface.
	zzt = LoadTrace.zz(zzt, "living_clock.gd take_external:287")
	_external_jumps += 1
	# An order or a deed runs the Chronicle on to the minute that takes it, an hour at most. The sky has still to live
	# those minutes: the next step waits for it. Without this every order set the two further apart (QA ROWS_1: 40
	# minutes after the terms). Whole days (a deed's own) are the caller's to show.
	zzt = LoadTrace.zz(zzt, "living_clock.gd take_external:291")
	if enabled and now_t > _known_tick and now_t - _known_tick <= step_minutes:
		_pending_minutes = maxf(_pending_minutes - float(now_t - _known_tick), -float(step_minutes))
		if rig != null and is_instance_valid(rig) and not planted_sky_jumps:
			rig.acknowledge_tick(now_t)
	zzt = LoadTrace.zz(zzt, "living_clock.gd take_external:295")
	_known_tick = now_t
	zzt = LoadTrace.zz(zzt, "living_clock.gd take_external:296")
	_event_cursor = _event_count()


## The sky was put to a minute `ahead` of the Chronicle's (below 0: behind it, an order ran the Chronicle on). What moved the
## Chronicle before this is counted in it.
func settle(ahead: int) -> void:
	var zzt := Time.get_ticks_usec()
	_known_tick = _tick()
	zzt = LoadTrace.zz(zzt, "living_clock.gd settle:303")
	_event_cursor = _event_count()
	zzt = LoadTrace.zz(zzt, "living_clock.gd settle:304")
	_pending_minutes = float(clampi(ahead, -step_minutes, maxi(step_minutes - 1, 0)))


## The sky has run far enough for a Chronicle step (then the clock pumps this frame, not at its next read).
func _step_due() -> bool:
	var zzt := Time.get_ticks_usec()
	if not enabled or rig == null or not is_instance_valid(rig):
		return false
	zzt = LoadTrace.zz(zzt, "living_clock.gd _step_due:311")
	return _pending_minutes + rig.get_run_minutes() - _last_run_minutes >= float(step_minutes)


## Moves the Chronicle `minutes` ticks through this clock (signals, refresh jobs). See the class notes.
func advance_minutes(minutes: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if minutes <= 0 or _chronicle() == null:
		return {"from_tick": _tick(), "to_tick": _tick(), "days_crossed": 0, "usec": 0}
	zzt = LoadTrace.zz(zzt, "living_clock.gd advance_minutes:318")
	finish_passage()
	zzt = LoadTrace.zz(zzt, "living_clock.gd advance_minutes:319")
	return _advance(minutes)


# A long move taken a step at a time (begin_passage): {from, target, at, usec, to (where it came), told (the listeners told, until all are)}.
var _passage := {}


## Starts moving the Chronicle `minutes` ticks in steps (see step_passage). While it runs the clock does not pump.
func begin_passage(minutes: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if minutes <= 0 or _chronicle() == null:
		return false
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_passage:330")
	finish_passage()
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_passage:331")
	var t := _tick()
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_passage:332")
	_passage = {"from": t, "target": t + minutes, "at": t, "to": t, "usec": 0, "told": []}
	zzt = LoadTrace.zz(zzt, "living_clock.gd begin_passage:333")
	return true


func passing() -> bool:
	var zzt := Time.get_ticks_usec()
	return not _passage.is_empty()


## One step of the passage: one Chronicle hour, then (the whole move made) one listener of its signals, then one refresh job. True when
## the passage is done. The Chronicle gives the same state_hash however the ticks are cut, and the listeners hear one
## move from the first tick to the last, so the end is the end of advance_minutes + flush_jobs.
func step_passage() -> bool:
	var zzt := Time.get_ticks_usec()
	if _passage.is_empty():
		return true
	zzt = LoadTrace.zz(zzt, "living_clock.gd step_passage:346")
	if int(_passage["at"]) < int(_passage["target"]):
		var to := mini(int(_passage["at"]) + DEFAULT_STEP_MINUTES, int(_passage["target"]))
		var us0 := Time.get_ticks_usec()
		_chronicle().call(&"run_to_tick", to)
		_passage["usec"] = int(_passage["usec"]) + Time.get_ticks_usec() - us0
		_passage["at"] = to
		if to >= int(_passage["target"]):
			_passage["to"] = _tick()
			_moved(int(_passage["from"]), to - int(_passage["from"]), int(_passage["usec"]))
		return false
	zzt = LoadTrace.zz(zzt, "living_clock.gd step_passage:356")
	if _passage.has("told"):
		_tell_next(int(_passage["from"]), int(_passage["to"]))
		return false
	zzt = LoadTrace.zz(zzt, "living_clock.gd step_passage:359")
	if not _jobs.is_empty():
		_run_job(_jobs.pop_front())
		return false
	zzt = LoadTrace.zz(zzt, "living_clock.gd step_passage:362")
	_passage = {}
	zzt = LoadTrace.zz(zzt, "living_clock.gd step_passage:363")
	return true


## The rest of a passage now (a save, a test).
func finish_passage() -> void:
	var zzt := Time.get_ticks_usec()
	while not step_passage():
		pass


## Lets a passage go where it stands (its journey is being left).
func cancel_passage() -> void:
	var zzt := Time.get_ticks_usec()
	if not _passage.is_empty():
		_passage = {}
		_jobs.clear()


## Runs every queued refresh job now (tests, saves, or a system that needs prices current this frame).
func flush_jobs() -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd flush_jobs:382")
	while not _jobs.is_empty():
		_run_job(_jobs.pop_front())
		n += 1
	zzt = LoadTrace.zz(zzt, "living_clock.gd flush_jobs:385")
	return n


func pending_jobs() -> Array[StringName]:
	var zzt := Time.get_ticks_usec()
	return _jobs.duplicate()


func pending_minutes() -> float:
	var zzt := Time.get_ticks_usec()
	return _pending_minutes


func _advance(minutes: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _advance:398")
	var from_t := _tick()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _advance:399")
	var us0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _advance:400")
	ch.call(&"run_to_tick", from_t + minutes)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _advance:401")
	var usec := Time.get_ticks_usec() - us0
	zzt = LoadTrace.zz(zzt, "living_clock.gd _advance:402")
	var to_t := _tick()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _advance:403")
	_moved(from_t, minutes, usec)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _advance:404")
	_tell(from_t, to_t, 1)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _advance:405")
	_tell(from_t, to_t, 2)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _advance:406")
	return {"from_tick": from_t, "to_tick": to_t, "days_crossed": _days_between(from_t, to_t), "usec": usec}


static func _days_between(from_t: int, to_t: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(floor(float(to_t) / TICKS_PER_DAY)) - int(floor(float(from_t) / TICKS_PER_DAY))


## The same signals, one listener a step, in the order they are called in.
func _tell_next(from_t: int, to_t: int) -> void:
	var zzt := Time.get_ticks_usec()
	var days := _days_between(from_t, to_t)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _tell_next:416")
	var rows: Array = chronicle_advanced.get_connections().map(func(c: Dictionary) -> Array: return [c["callable"], [from_t, to_t, days]])
	zzt = LoadTrace.zz(zzt, "living_clock.gd _tell_next:417")
	if days > 0:
		var day := int(floor(float(to_t) / TICKS_PER_DAY)) * TICKS_PER_DAY
		rows.append_array(day_rolled.get_connections().map(func(c: Dictionary) -> Array: return [c["callable"], [day, days]]))
	zzt = LoadTrace.zz(zzt, "living_clock.gd _tell_next:420")
	var told: Array = _passage["told"]
	zzt = LoadTrace.zz(zzt, "living_clock.gd _tell_next:421")
	for row: Array in rows:
		if row in told:
			continue
		told.append(row)
		(row[0] as Callable).callv(row[1])
		return
	zzt = LoadTrace.zz(zzt, "living_clock.gd _tell_next:427")
	_passage.erase("told")


## The move's signals: 1 chronicle_advanced, 2 day_rolled (when a midnight was crossed).
func _tell(from_t: int, to_t: int, which: int) -> void:
	var zzt := Time.get_ticks_usec()
	var days := _days_between(from_t, to_t)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _tell:433")
	if which == 1:
		chronicle_advanced.emit(from_t, to_t, days)
	elif days > 0:
		day_rolled.emit(int(floor(float(to_t) / TICKS_PER_DAY)) * TICKS_PER_DAY, days)


## The Chronicle has moved from `from_t` to now: the clock's books and the refresh jobs of the move.
func _moved(from_t: int, minutes: int, usec: int) -> void:
	var zzt := Time.get_ticks_usec()
	var to_t := _tick()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:442")
	_known_tick = to_t
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:443")
	var days := _days_between(from_t, to_t)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:444")
	_steps += 1
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:445")
	_last_step_usec = usec
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:446")
	_max_step_usec = maxi(_max_step_usec, usec)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:447")
	_total_step_usec += usec
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:448")
	if days > 0:
		_days += days
		_max_rollover_step_usec = maxi(_max_rollover_step_usec, usec)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:451")
	if rig != null and is_instance_valid(rig):
		rig.acknowledge_tick(to_t)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:453")
	_minutes_since_scene += minutes
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:454")
	_queue(&"ingest")
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:455")
	if days > 0:
		_queue(&"prices")
		_queue(&"quests")
		_queue(&"map")
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:459")
	if days > 0:
		for dj: StringName in _day_job_order:
			_queue(dj)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _moved:462")
	if days > 0 or _minutes_since_scene >= scene_refresh_minutes:
		_queue(&"scene")


## Lane M: a refresh job of another system, queued on every day rollover and run in its own frame (see `_day_jobs`).
## Keep one call under ~8 ms of main thread; split heavier work into several jobs.
func add_day_job(job: StringName, fn: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	if job == &"" or not fn.is_valid():
		return
	zzt = LoadTrace.zz(zzt, "living_clock.gd add_day_job:471")
	_day_jobs[job] = fn
	zzt = LoadTrace.zz(zzt, "living_clock.gd add_day_job:472")
	if not (job in _day_job_order):
		_day_job_order.append(job)


func remove_day_job(job: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	_day_jobs.erase(job)
	zzt = LoadTrace.zz(zzt, "living_clock.gd remove_day_job:478")
	_day_job_order.erase(job)
	zzt = LoadTrace.zz(zzt, "living_clock.gd remove_day_job:479")
	_jobs.erase(job)


func _queue(job: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	if not (job in _jobs):
		_jobs.append(job)


func _run_job(job: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	var us0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _run_job:489")
	match job:
		&"ingest":
			_ingest_events()
		&"prices":
			if session != null:
				session._sync_market_prices_from_chronicle(session.active_settlement_id)
		&"quests":
			if session != null and session.quest_director != null:
				_sync_quests()
		&"map":
			if session != null and session.valley_map != null:
				session.valley_map.sync_from_chronicle(session.chronicle, session.structure_states)
		&"scene":
			_minutes_since_scene = 0
			if scene_refresh.is_valid():
				scene_refresh.call()
		_:
			var fn: Callable = _day_jobs.get(job, Callable())
			if fn.is_valid():
				fn.call()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _run_job:509")
	var us := Time.get_ticks_usec() - us0
	zzt = LoadTrace.zz(zzt, "living_clock.gd _run_job:510")
	_job_max_usec[job] = maxi(int(_job_max_usec.get(job, 0)), us)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _run_job:511")
	_job_total_usec[job] = int(_job_total_usec.get(job, 0)) + us


var _quest_places: Array[int] = []      # places whose quests the day's job has still to word
var _quest_ctx := {}
const QUESTS_FRAME_USEC := 4000

## The quests of every place brought up to the present minute, in the day's small shares from the next frame on (a round
## already under way begins again).
func refresh_quests() -> void:
	var zzt := Time.get_ticks_usec()
	_quest_places.clear()
	zzt = LoadTrace.zz(zzt, "living_clock.gd refresh_quests:522")
	_queue(&"quests")


## The day's quests, a few places a frame: the realm's 700 worded at once were a frame of 2 s and more every morning.
func _sync_quests() -> void:
	var zzt := Time.get_ticks_usec()
	var qd := session.quest_director
	zzt = LoadTrace.zz(zzt, "living_clock.gd _sync_quests:528")
	var was := qd.skip_settled_closed
	zzt = LoadTrace.zz(zzt, "living_clock.gd _sync_quests:529")
	qd.skip_settled_closed = true
	zzt = LoadTrace.zz(zzt, "living_clock.gd _sync_quests:530")
	var us0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _sync_quests:531")
	if _quest_places.is_empty():
		_quest_places = qd.situation_places(session.chronicle)
		_quest_ctx = qd.world_context(session.chronicle)
		if _quest_places.is_empty():
			qd.sync(session.chronicle, session.quest_log, 0)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _sync_quests:536")
	while not _quest_places.is_empty():
		qd.sync(session.chronicle, session.quest_log, _quest_places.pop_front(), _quest_ctx)
		if Time.get_ticks_usec() - us0 > QUESTS_FRAME_USEC:
			break
	zzt = LoadTrace.zz(zzt, "living_clock.gd _sync_quests:540")
	qd.skip_settled_closed = was
	zzt = LoadTrace.zz(zzt, "living_clock.gd _sync_quests:541")
	if _quest_places.is_empty():
		_quest_ctx = {}
	else:
		_jobs.push_front(&"quests")              # the rest next frame, before anything that reads them


# ------------------------------------------------------------------------------ news

## New Chronicle events since the last step -> NoticeFeed for every registered slot (the place's arrival digest
## when the player is elsewhere, an on-screen notice when they stand in it) and a rumour or two where they stand.
## Lane M (REACH §3.1), realm-aware: each event carries its realms (the binding's `realms`: the realms acting, their
## armies' owners, the persons' lieges). Per slot the realm of the settlement the player stands in is passed as
## `player_realm_id`, so "your current settlement belongs to either realm" toasts a war of the player's own realm
## wherever it was declared; REALM_TOAST_KINDS of the player's realm are told now; REALM_KINDS of it pass at the
## lower `politics.news_floor_realm`; an event without a place (battle, fall in battle, disbanding) is placed at the
## binding's `home` (the army's home or the realm's capital). Secret events (a plot formed or joined) never surface.
func _ingest_events() -> void:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:559")
	var feed := session.notice_feed if session != null else null
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:560")
	var total := _event_count()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:561")
	if ch == null or total <= _event_cursor:
		_event_cursor = total
		return
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:564")
	var realm_floor := minf(min_notice_importance, RealmKnobs.f(session, RealmKnobs.NEWS_FLOOR_REALM))
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:565")
	var evs: Array = ch.call(&"events_since", _event_cursor, realm_floor, false)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:566")
	_event_cursor = total
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:567")
	if evs.is_empty() or feed == null:
		return
	# Most important first, then oldest, then id: a stable order whatever the Chronicle's insertion order.
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:570")
	evs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ia := float(a.get("importance", 0.0))
		var ib := float(b.get("importance", 0.0))
		if absf(ia - ib) > 1e-9:
			return ia > ib
		if int(a.get("tick", 0)) != int(b.get("tick", 0)):
			return int(a.get("tick", 0)) < int(b.get("tick", 0))
		return int(a.get("id", 0)) < int(b.get("id", 0)))
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:578")
	var slots: Array[int] = feed.slot_ids()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:579")
	var owners := _settlement_owners(ch)
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:580")
	var rumours := 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:581")
	var pushed := 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:582")
	for ev_v in evs:
		if pushed >= MAX_EVENTS_PER_STEP:
			break
		if not (ev_v is Dictionary):
			continue
		var ev: Dictionary = ev_v
		if bool(ev.get("secret", false)):
			_secret_skipped += 1
			continue  # a plot formed or joined is nobody's news (EF_SECRET)
		var kind_i := int(ev.get("kind", 0))
		if kind_i <= 0 or kind_i >= _PeopleEnums.EVENT_KINDS.size():
			continue
		var kind := String(_PeopleEnums.EVENT_KINDS[kind_i])
		if kind == "Deed":
			continue  # deeds surface through their own path (perform_deed / DeedJudge)
		var place := int(ev.get("place", 0))
		if not is_settlement_id(place):
			place = int(ev.get("home", 0))
			if not is_settlement_id(place):
				continue
		var realms := _event_realms(ev)
		var realm_kind := kind in REALM_KINDS
		var importance := float(ev.get("importance", 0.5))
		var tick := int(ev.get("tick", 0))
		var body := String(_ChronicleFormat.parse_event_line(String(ev.get("text", "")), tick).get("body", String(ev.get("text", ""))))
		if kind == "PolicyEnacted":
			body = RealmLawBook.with_motive(session, ev, body)     # cloud U laws: why, from the ruler's own temper
		var any_routed := false
		for slot in slots:
			var here := int(session.slot_locations.get(slot, session.active_settlement_id))
			var prid := int(owners.get(here, 0))
			var involved := realm_kind and prid != 0 and prid in realms
			if importance < min_notice_importance - 1e-9 and not involved:
				continue  # below the floor and not the player's realm
			var ctx := {
				"event_id": int(ev.get("id", 0)),
				"settlement_id": place,
				"player_settlement_id": here,
				"in_settlement": here == place,
				"tick": tick,
				"now_ms": tick * 1000,
				"importance": importance,
				"player_caused": false,
				"text": body,
				"realm_id": int(realms[0]) if realms.size() > 0 else 0,
				"other_realm_id": int(realms[1]) if realms.size() > 1 else 0,
				"player_realm_id": prid,
			}
			if involved and kind in REALM_TOAST_KINDS:
				ctx["toast_when_override"] = true
				ctx["force_now"] = true
				ctx["same_realm"] = true
			var res := feed.push_event(slot, kind, ctx)
			var routed := String(res.get("routed", ""))
			if routed != "" and routed != "unknown" and routed != "not_surfaced" and routed != "background":
				any_routed = true
				if involved:
					_realm_routed += 1
			if (here == place or involved) and rumours < MAX_RUMOURS_PER_STEP and session.quest_log != null and body != "":
				if session.quest_log.record_rumor(slot, {
					"rumor_id": "chron_%d" % int(ev.get("id", 0)),
					"settlement_id": place,
					"tick": tick,
					"text": body,
				}):
					rumours += 1
					_rumours_recorded += 1
		if any_routed:
			pushed += 1
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:651")
	_notices_pushed += pushed
	zzt = LoadTrace.zz(zzt, "living_clock.gd _ingest_events:652")
	if pushed > 0 and notice_poll.is_valid():
		notice_poll.call(_tick() * 1000)


## Settlement id -> owning realm id, read once per ingest that has news (the Chronicle's get_settlements).
static func _settlement_owners(ch: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "living_clock.gd _settlement_owners:659")
	if ch == null:
		return out
	zzt = LoadTrace.zz(zzt, "living_clock.gd _settlement_owners:661")
	for s_v: Variant in ch.call(&"get_settlements"):
		if s_v is Dictionary:
			out[int((s_v as Dictionary).get("id", 0))] = int((s_v as Dictionary).get("owner", 0))
	zzt = LoadTrace.zz(zzt, "living_clock.gd _settlement_owners:664")
	return out


## The realms an event names (binding `realms`, in actor order), as ints.
static func _event_realms(ev: Dictionary) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "living_clock.gd _event_realms:670")
	var r: Variant = ev.get("realms", [])
	zzt = LoadTrace.zz(zzt, "living_clock.gd _event_realms:671")
	if r is PackedInt64Array or r is Array:
		for x: Variant in r:
			if int(x) != 0 and not (int(x) in out):
				out.append(int(x))
	zzt = LoadTrace.zz(zzt, "living_clock.gd _event_realms:675")
	return out


static func is_settlement_id(entity_id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return entity_id != 0 and ((entity_id >> 56) & 0xFF) == T_SETTLEMENT


# ------------------------------------------------------------------------------ helpers & telemetry

func _chronicle() -> Object:
	var zzt := Time.get_ticks_usec()
	if session == null or session.chronicle == null:
		return null
	zzt = LoadTrace.zz(zzt, "living_clock.gd _chronicle:687")
	return session.chronicle


func _tick() -> int:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _tick:692")
	return int(ch.call(&"get_tick")) if ch != null else 0


func _event_count() -> int:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "living_clock.gd _event_count:697")
	return int(ch.call(&"event_count")) if ch != null else 0


## Main-thread cost of the clock. `max_frame_usec` is the worst single `pump()` (one step OR one job).
func perf_report() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {
		"steps": _steps,
		"days_crossed": _days,
		"external_jumps": _external_jumps,
		"step_minutes": step_minutes,
		"last_step_usec": _last_step_usec,
		"max_step_usec": _max_step_usec,
		"max_rollover_step_usec": _max_rollover_step_usec,
		"mean_step_usec": (_total_step_usec / _steps) if _steps > 0 else 0,
		"job_max_usec": _job_max_usec.duplicate(),
		"job_total_usec": _job_total_usec.duplicate(),
		"max_frame_usec": _max_pump_usec,
		"notices_pushed": _notices_pushed,
		"rumours_recorded": _rumours_recorded,
		"secret_skipped": _secret_skipped,
		"realm_routed": _realm_routed,
		"pending_jobs": _jobs.size(),
		"pending_minutes": snappedf(_pending_minutes, 0.001),
		"soundscape_prewarm": {} if _prewarm == null else {
			"layers": int(_prewarm.call(&"layer_count")), "installed": int(_prewarm.get("installed")),
			"done": bool(_prewarm.call(&"is_done")),
			"worker_ms": snappedf(float(int(_prewarm.get("finished_usec")) - int(_prewarm.get("started_usec"))) / 1000.0, 0.1)},
		"tick": _tick(),
	}


func reset_perf() -> void:
	var zzt := Time.get_ticks_usec()
	_steps = 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:730")
	_days = 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:731")
	_external_jumps = 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:732")
	_last_step_usec = 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:733")
	_max_step_usec = 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:734")
	_max_rollover_step_usec = 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:735")
	_total_step_usec = 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:736")
	_job_max_usec.clear()
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:737")
	_job_total_usec.clear()
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:738")
	_max_pump_usec = 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:739")
	_notices_pushed = 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:740")
	_rumours_recorded = 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:741")
	_secret_skipped = 0
	zzt = LoadTrace.zz(zzt, "living_clock.gd reset_perf:742")
	_realm_routed = 0
