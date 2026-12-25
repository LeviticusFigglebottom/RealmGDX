class_name ValleyOrientation
extends Node
## The orientation questline "The Road In" in the living valley (lane prod-quest; docs/slice/prod-quest/README.md).
## One node under LivingValley (`ValleyOrientation.of(valley)`, built by the one-line hook in `_process`). It feeds the
## line (OrientationLine, the session's "orientation" subsystem) from real game events only:
##   arrival  the player at the Sunken Flagon's door (FlagonDoor's entry)
##   welcome  back out through the Flagon's door after going in (the door's arrival), or a talk with Marta under its
##            roof (ValleyTalk); a word with her in the street does not count
##   rest     a night's rest at the Flagon (`after_rest`, the hook in action_rest_tavern, or hours slept inside) and
##            the clock past first light
##   errand   a purchase on the one purse (ValleySurfaces journal "Bought") and the notice board read (its card, or
##            the hub's notice board)
##   yard     Ser Aldric's yard: combat_hit on a straw man or Aldric (light / heavy melee by the swing, arrows, spell
##            bolts), parry_triggered and enemy_attack_resolved "blocked" from Aldric's own blows
##   road     the three Watchtower Crag outlaws down (ValleyCombatEncounters' targets)
##   stable   prod-mount's `mount_acquired` (bought, or earned through `quest_offer_taken`)
##   barrow   mounted within BARROW_REACH_M of the archway of the Hollowbone Barrow, or gone down into it
## It also keeps the orientation card (OnboardingOverlay.set_quest_beat) on the current step, offers the skip in the
## journal (JournalScreen.quest_actions_provider), and speaks the step's lines through toasts and the talk panel.
## Per player slot (the scene's local slot); no singletons; no RNG.

const NODE_NAME := "ValleyOrientation"
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
const UiMetricsT := preload("res://ui/kit/ui_metrics.gd")
const UiKeycapT := preload("res://ui/kit/ui_keycap.gd")
const AT_FLAGON_M := 4.5
const BARROW_REACH_M := 12.0
const CRAG_OUTLAWS: Array[String] = ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman"]
const DUELIST_ID := "duelist_ser_aldric"
const YARD_KINDS: Array[String] = ["dummy", "duelist"]
const WAKE_HOUR := 7
## A rest counts as a night when it is slept through to first light; inside the Flagon, this many minutes.
const NIGHT_INSIDE_MIN := 360
const FIRST_LIGHT_MIN := 5 * 60

var host: Node = null
var slot := 0
var last_events: Array = []            # newest last, capped: [{tick, step, counter}] (tests and the README read it)
var _booted := false
var _session_ref: WeakRef = null
var _encounters_ref: WeakRef = null
var _talk_ref: WeakRef = null
var _mounts: Object = null
var _beat_sig := ""
var _objective_min := -1
var _journal_wired: WeakRef = null
var _overlay_wired: WeakRef = null
const QuestGoalT := preload("res://quests/quest_goal.gd")
const SIDE_BUTTON := "MOUSE_BUTTON_XBUTTON"
static var planted_old_words := false         # planted fault for the tests: the side buttons named and the hour not told, as before
const PRINTED_KEYS := {"BACKSLASH": "\\", "SEMICOLON": ";", "APOSTROPHE": "'", "COMMA": ",", "PERIOD": ".", "SLASH": "/", "MINUS": "-", "EQUAL": "="}
var _way_told := false                  # the arrival card of a chosen way to begin has been read (way_offer)
var _choice: RoadChoicePanel = null     # the start choice asked in the middle of the screen (ask_road_choice)
var _road_applied := false              # VISION P2: the journey's way to begin answered the start choice (once)


static func of(valley: Node) -> ValleyOrientation:
	var zzt := Time.get_ticks_usec()
	var n := valley.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd of:60")
	if n is ValleyOrientation:
		return n as ValleyOrientation
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd of:62")
	var o := ValleyOrientation.new()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd of:63")
	o.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd of:64")
	o.host = valley
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd of:65")
	valley.add_child(o)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd of:66")
	return o


# ------------------------------------------------------------------ hooks called from LivingValley

## The door-out hook (FlagonDoor.arrive_from_interior): runs on both a rebuilt valley and a parked valley
## (RealmLauncher.park_valley_at_door) so walking back out of the Sunken Flagon always counts Marta's welcome and any
## full night slept inside.
static func on_flagon_return(valley: Node, elapsed_min: int) -> void:
	var zzt := Time.get_ticks_usec()
	if valley == null or not is_instance_valid(valley):
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd on_flagon_return:77")
	var s: Object = valley.get(&"session") as Object
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd on_flagon_return:78")
	if s == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd on_flagon_return:80")
	var o := of(valley)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd on_flagon_return:81")
	if o._session_ref == null or o._session_ref.get_ref() != s:
		o._session_ref = weakref(s)
		o._booted = false
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd on_flagon_return:84")
	if not o._booted:
		o._boot()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd on_flagon_return:86")
	o._event("at_flagon")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd on_flagon_return:87")
	o._event("welcomed")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd on_flagon_return:88")
	if elapsed_min >= NIGHT_INSIDE_MIN:
		o._event("rested")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd on_flagon_return:90")
	o._poll_facts()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd on_flagon_return:91")
	o._sync_card()


## The rest hook (LivingValley.action_rest_tavern): when the rest went through (the surfaces' rest count grew), the
## living clock runs on to first light (WAKE_HOUR) through LivingClock.advance_minutes, the sky follows, and the
## orientation counts the night. `then` is called on the wake (needs, words, the save): at once, or when the hours have
## passed behind the card (`pass_then`). Returns the clock move. `at_flagon`: the bed was Marta's: he has reached her door
## and been taken in, so the night counts for the whole of the first evening (QA, 2026-12-22). A bed elsewhere is only a night.
static func after_rest(valley: Node, rest_count_before: int, then := Callable(), at_flagon := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = valley.get(&"session") as Object
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd after_rest:101")
	if s == null or s.get(&"chronicle") == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd after_rest:103")
	var sl := int(valley.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd after_rest:104")
	var ps: Dictionary = (s.get(&"surfaces") as Object).call(&"player_state", sl)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd after_rest:105")
	if int(ps.get("rest_count", 0)) <= rest_count_before:
		return {"ok": false, "reason": ScreenWords.w("valley.needs.no_rest")}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd after_rest:107")
	if at_flagon:
		var o := of(valley)
		o._event("at_flagon")
		o._event("welcomed")
		if o.line() != null:
			o.line().marta_learns(sl, LineT.MARTA_GUEST)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd after_rest:113")
	return sleep_until_morning(valley, _woken.bind(valley, then))


static func _woken(valley: Node, then: Callable) -> void:
	# Lane N (QA audit 1 round 2): a night in a bed mends the body, not only the purse's record of it (ValleySurfaces
	# set its hp to the maximum; the fighter woke at hp 31 of 100 after three paid nights).
	var zzt := Time.get_ticks_usec()
	var pa: Variant = valley.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _woken:120")
	if pa is Object and is_instance_valid(pa) and (pa as Object).get(&"vitals") is Object:
		var vit: Object = (pa as Object).get(&"vitals")
		vit.set(&"hp", float(vit.get(&"max_hp")))
		vit.set(&"stamina", float(vit.get(&"max_stamina")))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _woken:124")
	var o := of(valley)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _woken:125")
	o._event("rested")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _woken:126")
	o._poll_facts()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _woken:127")
	if then.is_valid():
		then.call()


## Marta opens a talk (`resp`, before it is shown; `store`: the people it is held in). To one who has slept in her house, or
## whom she has spoken with where these people do not remember it (a load builds the village's anew; the Flagon keeps its own), she
## does not speak as to a new face, nor find his face out a second time.
static func marta_opens(valley: Node, resp: Dictionary, store: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var o := of(valley)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:136")
	var l := o.line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:137")
	var lines: Array = resp.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:138")
	if l == null or not l.has_slot(o.slot) or store == null or o._marta_heard.has(store.get_instance_id()) or lines.is_empty():
		return resp
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:140")
	o._marta_heard[store.get_instance_id()] = true
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:141")
	var knows := l.marta_knows(o.slot)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:142")
	l.marta_learns(o.slot, LineT.MARTA_KNOWS)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:143")
	if knows == LineT.MARTA_NEW or not (String((lines[0] as Dictionary).get("kind", "")) in ["greet", "personal_tie"]):
		return resp
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:145")
	var tie: Dictionary = resp.get("personal_tie", {})
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:146")
	var words := LineT.marta_words(knows, "known" if KnownHere.taken_over(o._session().get(&"journey")) else String(tie.get("kind", "")), String(tie.get("item", "")))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:147")
	if words == "":
		return resp
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:149")
	var out := resp.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:150")
	((out["lines"] as Array)[0] as Dictionary)["text"] = words
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd marta_opens:151")
	return out


var _marta_heard: Dictionary = {}        # the people (a store's instance id) in which she has opened a talk with him


## Moves the valley's clock to the next WAKE_HOUR (at most 14 hours; else 8 hours of sleep), counted from the minute
## the player sees (`visible_minute`). Lane N (QA audit 1 item 8): it used to add the sky's minute to the Chronicle's
## day start; the Chronicle steps in whole hours and may already stand in the next day while the sky reads 23:54, so a
## sleep just before midnight woke a day late (+1866 min).
static func sleep_until_morning(valley: Node, then := Callable()) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return pass_then(valley, sleep_minutes(posmod(visible_minute(valley), 1440)), SLEEP_TITLE, ScreenWords.w(SLEEP_LINE), then)


## The card over a night's sleep, and over hours waited.
const SLEEP_TITLE := "valley.orientation.night"
const SLEEP_LINE := "valley.orientation.you_sleep_and_the_valley_goes"
const WAIT_TITLE := "valley.land.waiting"
const WORK_TITLE := "valley.orientation.work"
const WAIT_LINE := "valley.orientation.the_hours_go_by"


## Fewer minutes than this need no card, unless they cross midnight (a new day's board and prices).
const CARD_FROM_MIN := 120


static func behind_card(valley: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return valley != null and valley.get(&"hours_behind_card") == true and valley.is_inside_tree()


## `pass_minutes`, then `then`. In a window the hours pass a little a frame behind the loading card (ValleyPassage), and
## the answer says so ({passing: true}): what belongs after them goes into `then`, never after this call. A valley with
## `hours_behind_card` off (headless runs: their checks read the hour the moment the call returns) does both now.
static func pass_then(valley: Node, minutes: int, title: String, line: String, then := Callable()) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if behind_card(valley) and (minutes >= CARD_FROM_MIN or posmod(visible_minute(valley), 1440) + minutes >= 1440):
		var t0 := int(((valley.get(&"session") as Object).get(&"chronicle") as Object).call(&"get_tick"))
		var target := visible_minute(valley) + minutes
		ValleyPassage.go(valley, minutes, ScreenWords.w(title), ScreenWords.w(line), then)
		return {"ok": true, "passing": true, "from_tick": t0, "to_tick": target, "target_tick": target, "advanced_min": minutes}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_then:190")
	var res := pass_minutes(valley, minutes)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_then:191")
	if then.is_valid():
		then.call()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_then:193")
	return res


## How long a sleep begun at `minute` of the day lasts: to the next WAKE_HOUR when that is at most 14 hours off, else 8.
static func sleep_minutes(minute: int) -> int:
	var zzt := Time.get_ticks_usec()
	var to_wake := posmod(WAKE_HOUR * 60 - minute, 1440)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd sleep_minutes:199")
	return 8 * 60 if to_wake == 0 or to_wake > 14 * 60 else to_wake


## Lane N (QA audit 1 item 8): a bed is for the night. One is taken from SLEEP_FROM_HOUR until an hour before first
## light; a sleep runs to WAKE_HOUR, so a night holds one sleep and no day is slept away. The player's ways to sleep
## (the Flagon's room, a house, the homestead, a camp) ask this first; `rest_wait` passes the time in between.
const SLEEP_FROM_HOUR := 18
const SLEEP_UNTIL_HOUR := 6


static func may_sleep(valley: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return may_sleep_at(posmod(visible_minute(valley), 1440))


static func may_sleep_at(minute: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return minute >= SLEEP_FROM_HOUR * 60 or minute < SLEEP_UNTIL_HOUR * 60


## The absolute game minute the player sees: the Chronicle's tick (it moves in whole steps) set to the sky's minute of
## the day, the nearer way round (the sky runs up to a step ahead; something that moved the Chronicle alone, behind).
static func visible_minute(valley: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = valley.get(&"session") as Object if valley != null else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd visible_minute:221")
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd visible_minute:222")
	if ch == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd visible_minute:224")
	var t := int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd visible_minute:225")
	var rig: Variant = valley.get(&"atmosphere_rig")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd visible_minute:226")
	if rig is AtmosphereRig and is_instance_valid(rig):
		var sky := clampi(int(floor((rig as AtmosphereRig).get_hour() * 60.0 + 0.0001)), 0, 1439)
		var d := posmod(sky - posmod(t, 1440), 1440)
		if d > 720:
			d -= 1440
		return t + d
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd visible_minute:232")
	var clock: Variant = valley.get(&"living_clock")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd visible_minute:233")
	if clock is LivingClock and is_instance_valid(clock):
		return t + int(floor((clock as LivingClock).pending_minutes()))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd visible_minute:235")
	return t


## Lane N (QA audit 1 round 2): after a quick load the sky shows the loaded Chronicle's minute (it kept the hour of the
## moment F9 was pressed, so the sky and the Chronicle stood hours apart and the next sleep counted from the wrong
## hour); nothing is owed on the living clock any more.
static func sky_to_chronicle(valley: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = valley.get(&"session") as Object if valley != null else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd sky_to_chronicle:243")
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd sky_to_chronicle:244")
	if ch == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd sky_to_chronicle:246")
	var t := int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd sky_to_chronicle:247")
	var rig: Variant = valley.get(&"atmosphere_rig")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd sky_to_chronicle:248")
	if rig is AtmosphereRig and is_instance_valid(rig):
		var r := rig as AtmosphereRig
		r.set_hour(float(posmod(t, 1440)) / 60.0, r.is_clock_held())
		r.acknowledge_tick(t)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd sky_to_chronicle:252")
	var clock: Variant = valley.get(&"living_clock")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd sky_to_chronicle:253")
	if clock is LivingClock and is_instance_valid(clock):
		(clock as LivingClock).set(&"_pending_minutes", 0.0)


## Lane N (QA audit 1 item 8): the one way the valley's time is passed on purpose (sleep, waiting, a defeat's lost
## hours, work that takes hours): the visible minute moves exactly `minutes`; the Chronicle follows through the living
## clock (its refresh jobs and signals), the sky is set to the same minute, and what the Chronicle's whole steps do not
## take stays owed on the clock. Returns {ok, from_tick, to_tick, target_tick, advanced_min}.
static func pass_minutes(valley: Node, minutes: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = valley.get(&"session") as Object if valley != null else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:263")
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:264")
	if ch == null:
		return {"ok": false, "advanced_min": 0}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:266")
	ValleyPassage.finish(valley)          # hours still passing behind a card come first
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:267")
	var t0 := int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:268")
	var now := visible_minute(valley)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:269")
	if minutes <= 0:
		return {"ok": true, "from_tick": t0, "to_tick": t0, "target_tick": now, "advanced_min": 0}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:271")
	var target := now + minutes
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:272")
	var day := _sky_day_at(valley, now, target)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:273")
	var clock: Variant = valley.get(&"living_clock")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:274")
	var lc: LivingClock = clock as LivingClock if (clock is LivingClock and is_instance_valid(clock)) else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:275")
	if target > t0:
		if lc != null:
			lc.advance_minutes(target - t0)
			lc.flush_jobs()
		else:
			ch.call(&"run_to_tick", target)
			s.call(&"sync_all")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:282")
	var t1 := _set_sky(valley, target, day)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd pass_minutes:283")
	return {"ok": true, "from_tick": t0, "to_tick": t1, "target_tick": target, "advanced_min": minutes}


## pass_minutes in two halves, for ValleyPassage, which runs LivingClock.step_passage between them: the same target is
## read here, the same sky and carry are set by `end_minutes`. {} when there is nothing to step (no living clock).
static func begin_minutes(valley: Node, minutes: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var clock: Variant = valley.get(&"living_clock")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd begin_minutes:290")
	if minutes <= 0 or not (clock is LivingClock and is_instance_valid(clock)) or (clock as LivingClock).session == null \
			or (clock as LivingClock).session.chronicle == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd begin_minutes:293")
	var now := visible_minute(valley)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd begin_minutes:294")
	var target := now + minutes
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd begin_minutes:295")
	var day := _sky_day_at(valley, now, target)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd begin_minutes:296")
	(clock as LivingClock).begin_passage(target - int((clock as LivingClock).session.chronicle.call(&"get_tick")))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd begin_minutes:297")
	return {"clock": clock, "target_tick": target, "day": day}


static func end_minutes(valley: Node, move: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_set_sky(valley, int(move["target_tick"]), int(move.get("day", -1)))


static var planted_day_stands := false     # a planted fault for test_n_waking_e2e: the day stands, as it did


## The day the sky's clock counts at `target`, `now` being the minute it shows: one more for every midnight between. Setting
## the hour alone left it where it was (lane N waking): after a night slept the roads had yesterday's people on them again,
## each in yesterday's place, and no market day ever came to one who slept (ValleyClock follows this day). -1 without a sky.
static func _sky_day_at(valley: Node, now: int, target: int) -> int:
	var zzt := Time.get_ticks_usec()
	var rig: Variant = valley.get(&"atmosphere_rig")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _sky_day_at:312")
	if not (rig is AtmosphereRig and is_instance_valid(rig)) or planted_day_stands or planted_no_days:
		return -1
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _sky_day_at:314")
	return day_base(valley, now) + floori(float(target) / 1440.0)


## The sky's own count of days beside the game's (it counts from the journey's first): what it says now less the day of the
## absolute minute `now`. Read before time passes and kept to the end, for `set_day_for` (cloud U: the Flagon's door, whose
## hours pass in more than one piece).
static func day_base(valley: Node, now: int) -> int:
	var zzt := Time.get_ticks_usec()
	var rig: Variant = valley.get(&"atmosphere_rig") if valley != null else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd day_base:322")
	return (rig as AtmosphereRig).get_day() - floori(float(now) / 1440.0) if rig is AtmosphereRig and is_instance_valid(rig) else 0


## The sky stands at minute `target` with a count begun at `base`: its day goes with it.
static func set_day_for(r: AtmosphereRig, target: int, base: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not planted_no_days:
		r.set_day(base + floori(float(target) / 1440.0))


static var planted_no_days := false            # cloud U's planted fault (test_days_pass), the same as planted_day_stands


## The sky shows the minute `target` of its day `day`; what the Chronicle's whole steps did not take is owed on the clock. Returns the
## Chronicle's tick.
static func _set_sky(valley: Node, target: int, day := -1) -> int:
	var zzt := Time.get_ticks_usec()
	var t1 := int(((valley.get(&"session") as Object).get(&"chronicle") as Object).call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _set_sky:338")
	var clock: Variant = valley.get(&"living_clock")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _set_sky:339")
	var lc: LivingClock = clock as LivingClock if (clock is LivingClock and is_instance_valid(clock)) else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _set_sky:340")
	var rig: Variant = valley.get(&"atmosphere_rig")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _set_sky:341")
	if rig is AtmosphereRig and is_instance_valid(rig):
		var r := rig as AtmosphereRig
		r.set_hour(float(posmod(target, 1440)) / 60.0, r.is_clock_held())
		if day >= 0:
			r.set_day(day)
		r.acknowledge_tick(t1)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _set_sky:347")
	if lc != null:
		lc.settle(target - t1)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _set_sky:349")
	return t1


## The one-line hook in LivingValley._process.
func tick(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or not bool(host.get(&"_ready_done")):
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:356")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:357")
	if s == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:359")
	if _session_ref == null or _session_ref.get_ref() != s:
		_session_ref = weakref(s)
		_booted = false
		_road_applied = false
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:363")
	if not _booted:
		_boot()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:365")
	_wire_signals()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:366")
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:367")
	if l == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:369")
	_apply_journey_road(l)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:370")
	_poll_facts()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:371")
	var vm := visible_minute(host)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:372")
	var now := step_now()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:373")
	if vm != _objective_min or now != String(l.step_now.get(slot, "")):   # the goal's words follow the hour, in the journal too
		_objective_min = vm
		l.step_now[slot] = now
		l.sync_objective(slot, posmod(vm, 1440))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:377")
	_sync_card()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd tick:378")
	if _choice != null and not l.offer_pending(slot) and not _choice.is_told():
		_close_road_choice()      # answered elsewhere (the journal, the card)


## VISION P2: a journey begun with a way to begin (New Journey's "How you want to begin") has already answered the
## start choice: "guided" begins The Road In, "sandbox" sets it aside. Once per session; older journeys still ask.
func _apply_journey_road(l: OrientationLine) -> void:
	var zzt := Time.get_ticks_usec()
	if _road_applied or not l.offer_pending(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _apply_journey_road:387")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _apply_journey_road:388")
	var j: Variant = s.get(&"journey") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _apply_journey_road:389")
	var road := String(((j as Dictionary).get("experience", {}) as Dictionary).get("road", "")) if j is Dictionary and (j as Dictionary).get("experience") is Dictionary else ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _apply_journey_road:390")
	_road_applied = true
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _apply_journey_road:391")
	if road == "guided":
		choose("begin")
	elif road == "sandbox":
		choose("skip")
		var place := takeover_info()
		if not place.is_empty() and not ValleyArrival.is_arriving(host):    # the arrival's card says it instead (way_offer)
			var tk: Dictionary = (LineT.data().get("offer_takeover", {}) as Dictionary)
			_toast(String(tk.get("toast", "")).replace("{name}", String(place.name)).replace("{duty}", place_duty(place)))


## VISION P4(d): who the journey took over, when it took over someone who already lives here ({} otherwise):
## {person, name, role, group (experiences.json takeover_groups: rule | serve | trade | ""), summary}.
func takeover_info() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:405")
	var j: Variant = s.get(&"journey") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:406")
	if not (j is Dictionary):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:408")
	var pid := int((j as Dictionary).get("adopt_person", 0))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:409")
	var bg: Dictionary = (j as Dictionary).get("background", {}) if (j as Dictionary).get("background") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:410")
	if pid <= 0:
		pid = int(bg.get("adopt_person", 0))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:412")
	if pid <= 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:414")
	var role := ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:415")
	var nm := String(bg.get("character_name", ""))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:416")
	var ch: Variant = s.get(&"chronicle")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:417")
	if ch is Object and (ch as Object).has_method(&"get_notables"):
		for n_v: Variant in (ch as Object).call(&"get_notables", 0):
			if n_v is Dictionary and int((n_v as Dictionary).get("id", 0)) == pid:
				role = String((n_v as Dictionary).get("role", ""))
				if nm == "":
					nm = String((n_v as Dictionary).get("name", ""))
				break
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:424")
	var group := ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:425")
	var groups: Dictionary = JourneyExperiences.data().get("takeover_groups", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:426")
	for g: String in groups.keys():
		if role in (groups[g] as Array):
			group = g
			break
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd takeover_info:430")
	return {"person": pid, "name": nm, "role": role, "group": group, "summary": String(bg.get("summary", ""))}


## `t` with the start settlement's recorded (Chronicle) name replaced by the name the walked town goes by, so the
## player meets one name for the town (test_first_look FL14).
func _walked_names(t: String) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _walked_names:437")
	if s == null or not s.has_method(&"recorded_name") or not s.has_method(&"settlement_name"):
		return t
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _walked_names:439")
	var rec := String(s.call(&"recorded_name"))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _walked_names:440")
	var walked := String(s.call(&"settlement_name"))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _walked_names:441")
	return t.replace(rec, walked) if rec != "" and walked != "" and rec != walked else t


## True when this person has a horse from the first day (orientation.json `horse`): their place keeps one, or the life
## they were given taught them to ride. Everyone else earns or buys Bramble at Harrow's Stable.
func horse_is_theirs() -> bool:
	var zzt := Time.get_ticks_usec()
	var h: Dictionary = LineT.data().get("horse", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd horse_is_theirs:448")
	var place := takeover_info()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd horse_is_theirs:449")
	if not place.is_empty():
		return String(place.get("role", "")) in (h.get("roles", []) as Array)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd horse_is_theirs:451")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd horse_is_theirs:452")
	var j: Dictionary = s.get(&"journey") as Dictionary if s != null and s.get(&"journey") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd horse_is_theirs:453")
	var c: Dictionary = j.get("creator", {}) as Dictionary if j.get("creator") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd horse_is_theirs:454")
	var der: Dictionary = c.get("derived", {}) as Dictionary if c.get("derived") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd horse_is_theirs:455")
	var skills: Dictionary = der.get("skills", {}) as Dictionary if der.get("skills") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd horse_is_theirs:456")
	return int(skills.get("riding", 0)) >= int(h.get("riding", 10))


## What the player's place lets them do, in their words (orientation.json offer_takeover.skip_hint by group).
func place_duty(place: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var hints: Dictionary = (LineT.data().get("offer_takeover", {}) as Dictionary).get("skip_hint", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd place_duty:462")
	var vl := ValleyLife.of(host) if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd place_duty:463")
	var shop := TownOwn.start_shop(vl.provider("townlife"), host) if vl != null else {}      # a merchant's own (cloud PR)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd place_duty:464")
	var mine := TownModel.fill(String((LineT.data().get("offer_takeover", {}) as Dictionary).get("shop", "")), {"name": String(shop["name"]), "keeper": String(shop.get("keeper", ""))}) + " " if not shop.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd place_duty:465")
	var serves := TownDuty.place_words(host) if host != null else ""       # who gives him his day's work (cloud PR)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd place_duty:466")
	if serves != "":
		return _resolve_tokens(serves)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd place_duty:468")
	return mine + _resolve_tokens(String(hints.get(String(place.get("group", "")), hints.get("default", ""))))


## The card a journey opens with when New Journey chose its way to begin (orientation.json `offer_ways`): who you are,
## why you are here and where to go first, with one plaque ("told" answers nothing: the road is already chosen). {} when
## no way was chosen, or once it has been told.
func way_offer() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {} if _way_told else way_words()


## The same words, for as long as the journey lasts: the journal shows them while it has nothing else to say.
func way_words() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:481")
	if not ThemeTown.runs("road"):
		return ThemeLife.arrival(host)      # B5: the theme's own first words
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:483")
	var j: Dictionary = s.get(&"journey") as Dictionary if s != null and s.get(&"journey") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:484")
	var exp: Dictionary = j.get("experience", {}) as Dictionary if j.get("experience") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:485")
	if String(exp.get("id", "")) == "":
		return {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:487")
	var ways: Dictionary = LineT.data().get("offer_ways", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:488")
	var place := takeover_info()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:489")
	var id := String(exp["id"])
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:490")
	if not place.is_empty():
		id = "takeover_guided" if String(exp.get("road", "")) == "guided" else "takeover"
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:492")
	if not (ways.get(id) is Dictionary):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:494")
	var w: Dictionary = ways[id]
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:495")
	var bg: Dictionary = j.get("background", {}) as Dictionary if j.get("background") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:496")
	var hook := String((j.get("opening", {}) as Dictionary).get("hook", "")) if j.get("opening") is Dictionary else ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:497")
	var seen := world_seen()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:498")
	if place.is_empty() and seen != "":
		hook = (seen + " " + hook).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:500")
	var fill := func(t: String) -> String:
		return _resolve_tokens(_walked_names(t.replace("{summary}", String(place.get("summary", ""))).replace("{hook}", hook)
			.replace("{duty}", place_duty(place) if not place.is_empty() else "").replace("{name}", String(bg.get("character_name", "a traveller"))))).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd way_words:503")
	return {"title": String(w.get("title", "")), "body": _one_lord(fill.call(String(w.get("body", "")))), "told": String(w.get("act", "")),
		"told_hint": fill.call(String(w.get("hint", "")))}


## "You answer to Njal. Njal the ruler expects..." names one lord twice: "You answer to Njal, who expects...".
static func _one_lord(t: String) -> String:
	var zzt := Time.get_ticks_usec()
	return RegEx.create_from_string("You answer to ([^.]+)\\. \\1(?: the [a-z]+)? ").sub(t, ScreenWords.w("valley.orientation.you_answer_to_1_who"))


## One thing he saw on the way in, by the world he picked (cloud PR; "" where nothing marks it).
func world_seen() -> String:
	var zzt := Time.get_ticks_usec()
	var k := TownWorld.arrival_key(TownWorld.of_session(_session())) if _session() != null else ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd world_seen:515")
	return String((LineT.data().get("world_arrival", {}) as Dictionary).get(k, "")) if k != "" else ""


## The start choice's words: the stranger's road, or for a take-over, "Your Place" with who you are and what your
## place lets you do (VISION P4(d)).
func road_offer() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var base: Dictionary = (LineT.data().get("offer", {}) as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:522")
	base["skip_hint"] = _resolve_tokens(String(base.get("skip_hint", "")))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:523")
	var place := takeover_info()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:524")
	if place.is_empty():
		if world_seen() != "":
			var b := String(base.get("body", ""))
			var cut := b.rfind(" Would you")                      # before the question the card ends on
			base["body"] = b.insert(cut, " " + world_seen()) if cut > 0 else b + " " + world_seen()
		return base
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:530")
	var tk: Dictionary = LineT.data().get("offer_takeover", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:531")
	var body := String(place.summary).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:532")
	var j: Dictionary = _session().get(&"journey") as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:533")
	var hook := String((j.get("opening", {}) as Dictionary).get("hook", "")) if j.get("opening") is Dictionary else ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:534")
	for part: String in [hook, String(tk.get("question", ""))]:
		if part.strip_edges() != "":
			body = (body + " " if body != "" else "") + part.strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:537")
	base["title"] = String(tk.get("title", base.get("title", "")))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:538")
	base["body"] = _one_lord(_walked_names(body))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:539")
	for k: String in ["begin", "begin_hint", "skip"]:
		base[k] = String(tk.get(k, base.get(k, "")))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:541")
	base["skip_hint"] = place_duty(place)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:542")
	base["takeover"] = true
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd road_offer:543")
	return base


# ------------------------------------------------------------------ the line and its places

func _session() -> Object:
	var zzt := Time.get_ticks_usec()
	return host.get(&"session") as Object if host != null else null


func line() -> OrientationLine:
	var zzt := Time.get_ticks_usec()
	return LineT.of(_session()) if _session() != null else null


func current_step_id(p_slot: int = -1) -> String:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd current_step_id:558")
	return l.current_step_id(slot if p_slot < 0 else p_slot) if l != null else ""


## For prod-mount: whether this slot has earned Bramble (the crag cleared on the line) and Maud's reason.
func stable_terms(p_slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd stable_terms:564")
	var sl := slot if p_slot < 0 else p_slot
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd stable_terms:565")
	var earned := l != null and ("road" in (l.state(sl).get("done", []) as Array) or "road" in (l.state(sl).get("set_aside", []) as Array))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd stable_terms:566")
	return {"earned": earned, "reason": ScreenWords.w("valley.orientation.the_crag_rats_had_two_of_my") if earned else ""}


func _boot() -> void:
	var zzt := Time.get_ticks_usec()
	_booted = true
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:571")
	slot = int(host.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:572")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:573")
	var l := LineT.of(s)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:574")
	if l == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:576")
	l.places = _places()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:577")
	l.grant_horse = Callable(self, &"_grant_horse_for_line")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:578")
	if not l.step_started.is_connected(_on_step_started):
		l.step_started.connect(_on_step_started)
		l.step_completed.connect(_on_step_completed)
		l.line_finished.connect(_on_line_finished)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:582")
	var cfg: Dictionary = host.get(&"session_config") as Dictionary if host.get(&"session_config") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:583")
	if not l.has_slot(slot) and _should_offer(cfg):
		l.offer(slot, resolve_flavour(), resolve_drive(), _rest_count(), _bought_count())
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:585")
	if l.is_resident(slot):
		var mine := road_offer()                # the same words on the corner card and in the journal (cloud PR)
		l.resident_offer[slot] = {"title": String(mine.get("title", "")), "body": String(mine.get("body", ""))}
	# A horse the line has given is Bramble's (prod-mount saves ownership; this only repairs a save that lacks it).
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:589")
	var st := l.state(slot)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:590")
	if "stable" in (st.get("done", []) as Array) or ("stable" in (st.get("set_aside", []) as Array) and horse_is_theirs()):
		var m := mounts()
		if m != null and not bool(m.call(&"owns_horse", slot)):
			m.call(&"grant_horse", slot, "bramble", "earned")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:594")
	if l.current_step_id(slot) == "stable":
		_offer_stable(true)
	# Back out through the Flagon's door: the player went in (and Marta saw them), perhaps for the night.
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _boot:597")
	if String(cfg.get("arrive_at", "")) == FlagonDoor.ARRIVE_FLAGON:
		_event("at_flagon")
		_event("welcomed")
		if int(cfg.get("interior_elapsed_min", 0)) >= NIGHT_INSIDE_MIN:
			_event("rested")


func _should_offer(cfg: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var mode := String(cfg.get("orientation", "")).to_lower()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _should_offer:606")
	if mode == "off" or not ThemeTown.runs("road"):      # B5: the guided road is the default town's; a theme writes its own days
		return false
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _should_offer:608")
	if mode == "offer":
		return true
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _should_offer:610")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _should_offer:611")
	var j: Dictionary = s.get(&"journey") as Dictionary if s.get(&"journey") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _should_offer:612")
	return String(j.get("mode", "")) == "new_game"


## The creator's starter discipline (docs/slice/creator/SCHEMA.md v1.1 section 4, `creator.orientation_flavour`) from
## the journey's creator chunk (CreatorJourney.creator_from: the session's journey, else the launch config), else
## the OPENING preset, else blade.
func resolve_flavour() -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd resolve_flavour:620")
	var cfg: Dictionary = host.get(&"session_config") as Dictionary if host.get(&"session_config") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd resolve_flavour:621")
	var c := CreatorJourney.creator_from(cfg, s)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd resolve_flavour:622")
	for key: String in ["orientation_flavour", "discipline"]:
		var f := String(c.get(key, ""))
		if f in LineT.FLAVOURS:
			return f
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd resolve_flavour:626")
	var preset := String(s.call(&"opening_preset_id")) if s != null and s.has_method(&"opening_preset_id") else ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd resolve_flavour:627")
	return String({"sellsword": "blade", "smuggler": "bow", "nobody": "bow", "hedge_witch": "staff", "pilgrim": "staff"}.get(preset, "blade"))


## The creator's lifepath drive (why the character came), "" without a creator.
func resolve_drive() -> String:
	var zzt := Time.get_ticks_usec()
	if not takeover_info().is_empty():
		return "resident"
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd resolve_drive:634")
	var cfg: Dictionary = host.get(&"session_config") as Dictionary if host.get(&"session_config") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd resolve_drive:635")
	var c := CreatorJourney.creator_from(cfg, _session())
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd resolve_drive:636")
	var lp: Dictionary = c.get("lifepath", {}) if c.get("lifepath") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd resolve_drive:637")
	return String(lp.get("drive", ""))


func _places() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _places:642")
	var w: Variant = host.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _places:643")
	var door := FlagonDoor.of(host).entry()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _places:644")
	if door.get("outside") is Vector3:
		out["flagon"] = door["outside"]
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _places:646")
	var board := ValleyDeeds.NOTICE_BOARD_POS
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _places:647")
	out["market"] = Vector3(board.x, 0.0, board.z)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _places:648")
	var ce := _encounters()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _places:649")
	if ce != null:
		var al: Dictionary = ce.call(&"get_target_status", DUELIST_ID)
		if al.get("pos") is Vector3:
			out["yard"] = al["pos"]
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _places:653")
	if w != null and is_instance_valid(w):
		out["crag"] = (w as Object).get(&"watchtower_pos")
		out["barrow"] = (w as Object).get(&"barrow_pos")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _places:656")
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _places:657")
	var m := mounts() if l != null and l.has_slot(slot) else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _places:658")
	if m != null:
		out["stable"] = m.call(&"stable_anchor")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _places:660")
	return out


# ------------------------------------------------------------------ prod-mount

func mounts() -> Object:
	var zzt := Time.get_ticks_usec()
	if _mounts != null and is_instance_valid(_mounts):
		return _mounts
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd mounts:668")
	_mounts = null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd mounts:669")
	if host == null or host.get(&"world") == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd mounts:671")
	_mounts = ValleyMounts.of(host)   # prod-mount (docs/slice/prod-mount/QUEST_HOOKS.md)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd mounts:672")
	if _mounts == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd mounts:674")
	for pair: Array in [[&"mount_acquired", _on_mount_acquired], [&"quest_offer_taken", _on_quest_offer_taken], [&"mounted", _on_mounted]]:
		if _mounts.has_signal(pair[0]) and not _mounts.is_connected(pair[0], pair[1]):
			_mounts.connect(pair[0], pair[1])
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd mounts:677")
	return _mounts


func _grant_horse_for_line(p_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var m := mounts()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _grant_horse_for_line:682")
	if m == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _grant_horse_for_line:684")
	_offer_stable(false, p_slot)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _grant_horse_for_line:685")
	if not horse_is_theirs():
		return false                 # the road was set aside, not ridden: she stays Maud's to sell
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _grant_horse_for_line:687")
	var r: Variant = m.call(&"grant_horse", p_slot, "bramble", "earned")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _grant_horse_for_line:688")
	return r is Dictionary and bool((r as Dictionary).get("ok", false))


func _offer_stable(on: bool, p_slot: int = -1) -> void:
	var zzt := Time.get_ticks_usec()
	var m := mounts()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _offer_stable:693")
	if m != null and m.has_method(&"set_quest_offer"):
		m.call(&"set_quest_offer", slot if p_slot < 0 else p_slot, on, ScreenWords.w("valley.orientation.ask_maud_how_a_stranger_might"))


func _on_mount_acquired(p_slot: int, _horse_id: String, _how: String) -> void:
	var zzt := Time.get_ticks_usec()
	if p_slot == slot:
		_fact("horse", 1)


func _on_quest_offer_taken(p_slot: int, horse_id: String) -> void:
	# The crag came first in the line: whoever stands at Maud's door on this step has earned her.
	var zzt := Time.get_ticks_usec()
	if p_slot == slot and current_step_id() == "stable" and bool(stable_terms().get("earned", false)):
		mounts().call(&"grant_horse", p_slot, horse_id, "earned")


func _on_mounted(p_slot: int, _horse_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if p_slot == slot:
		_poll_facts()


# ------------------------------------------------------------------ events

func _event(counter: String, amount: int = 1) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _event:717")
	if l == null or not l.is_active(slot):
		return []
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _event:719")
	if not l.wants(slot, counter):
		return []
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _event:721")
	_log(l.current_step_id(slot), counter)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _event:722")
	return l.record(slot, counter, amount)


func _fact(counter: String, value: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _fact:727")
	if l == null or not l.wants(slot, counter):
		return []
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _fact:729")
	_log(l.current_step_id(slot), counter)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _fact:730")
	return l.set_fact(slot, counter, value)


func _log(step: String, counter: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _log:735")
	last_events.append({"tick": int(s.get(&"chronicle").call(&"get_tick")) if s != null and s.get(&"chronicle") != null else 0,
		"step": step, "counter": counter})
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _log:737")
	if last_events.size() > 64:
		last_events.remove_at(0)


func _poll_facts() -> void:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _poll_facts:743")
	if l == null or not l.is_active(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _poll_facts:745")
	_poll_step(l, l.current_step_id(slot))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _poll_facts:746")
	_poll_n += 1
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _poll_facts:747")
	if _poll_n % POLL_AHEAD_FRAMES == 0:                # what a later step will ask for counts now too, and the evening passes
		_poll_evening(l)
		for sid: String in ["errand", "road", "stable", "barrow"]:
			if l.is_open(slot, sid) and l.current_step_id(slot) != sid:
				_poll_step(l, sid)


const POLL_AHEAD_FRAMES := 20
const NIGHT_OVER_MIN := 4 * 60          # this long after first light the first evening is behind him, slept or not
var _poll_n := 0


## A night slept anywhere is a night slept, and the evening does not come back: read from what the save knows (nights slept,
## the calendar), so that a journey saved with its card stuck goes on after loading.
func _poll_evening(l: OrientationLine) -> void:
	var zzt := Time.get_ticks_usec()
	if not l.is_open(slot, "rest"):
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _poll_evening:764")
	var st := l.state(slot)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _poll_evening:765")
	if _rest_count() > int(st.get("rest_base", 0)):
		_event("rested")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _poll_evening:767")
	var came := int(st.get("arrival_tick", -1))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _poll_evening:768")
	if came < 0:
		came = int(st.get("offered_tick", 0))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _poll_evening:770")
	if int(_session().get(&"chronicle").call(&"get_tick")) >= came - posmod(came, 1440) + 1440 + FIRST_LIGHT_MIN + NIGHT_OVER_MIN:
		l.night_is_over(slot)


func _rest_count() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _rest_count:776")
	if s == null or s.get(&"surfaces") == null or not bool((s.get(&"surfaces") as Object).call(&"has_player", slot)):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _rest_count:778")
	return int(((s.get(&"surfaces") as Object).call(&"player_state", slot) as Dictionary).get("rest_count", 0))


func _poll_step(l: OrientationLine, step: String) -> void:
	var zzt := Time.get_ticks_usec()
	var pa: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _poll_step:783")
	var pos: Vector3 = (pa as Node3D).global_position if pa != null and is_instance_valid(pa) else Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _poll_step:784")
	match step:
		"arrival":
			var door := FlagonDoor.of(host)
			var e := door.entry()
			var near := false
			for k: String in ["outside", "door"]:
				if e.get(k) is Vector3 and Vector2(pos.x - (e[k] as Vector3).x, pos.z - (e[k] as Vector3).z).length() <= AT_FLAGON_M:
					near = true
			if near or not door.last_enter.is_empty():
				_event("at_flagon")
		"rest":
			var st := l.state(slot)
			var arrived := int(st.get("arrival_tick", -1))
			var s := _session()
			var now := int(s.get(&"chronicle").call(&"get_tick"))
			var first_light := arrived - posmod(arrived, 1440) + 1440 + FIRST_LIGHT_MIN
			if arrived >= 0 and now >= first_light:
				_fact("morning", 1)
		"errand":
			if _bought_count() > int(l.state(slot).get("bought_base", 0)):
				_event("bought")
			var dp: Variant = host.get(&"deeds_presenter")
			var board_open: bool = dp != null and is_instance_valid(dp) and (dp as Object).call(&"is_card_open") and String((dp as Object).get(&"_card_kind")) == "board"
			var orch: Variant = host.get(&"hud_orchestrator")
			if orch != null and is_instance_valid(orch) and (orch as Object).has_method(&"is_notice_board_open") and bool((orch as Object).call(&"is_notice_board_open")):
				board_open = true
			if board_open:
				_event("board_read")
		"road":
			var ce := _encounters()
			if ce != null:
				var down := 0
				for id: String in CRAG_OUTLAWS:
					var t: Dictionary = ce.call(&"get_target_status", id)
					if not t.is_empty() and not bool(t.get("alive", true)):
						down += 1
				if down == CRAG_OUTLAWS.size():
					_fact("crag_clear", 1)
		"stable":
			var m := mounts()
			if m != null and bool(m.call(&"owns_horse", slot)):
				_fact("horse", 1)
		"barrow":
			var m2 := mounts()
			var w: Variant = host.get(&"world")
			var in_barrow := bool(host.get(&"_in_dungeon"))
			var at_mouth := false
			if w != null and is_instance_valid(w) and pos != Vector3.INF:
				var bp: Vector3 = (w as Object).get(&"barrow_pos")
				at_mouth = Vector2(pos.x - bp.x, pos.z - bp.z).length() <= BARROW_REACH_M
			if in_barrow or (at_mouth and m2 != null and bool(m2.call(&"is_mounted", slot))):
				_event("barrow_reached")


func _bought_count() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bought_count:840")
	if s == null or s.get(&"surfaces") == null or not bool((s.get(&"surfaces") as Object).call(&"has_player", slot)):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bought_count:842")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bought_count:843")
	for e: Variant in ((s.get(&"surfaces") as Object).call(&"player_state", slot) as Dictionary).get("journal", []):
		if e is Dictionary and String((e as Dictionary).get("title", "")).begins_with("Bought"):
			n += 1
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bought_count:846")
	return n


# ------------------------------------------------------------------ combat (Ser Aldric's yard)

func _encounters() -> Object:
	var zzt := Time.get_ticks_usec()
	var ce: Variant = host.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _encounters:853")
	return ce as Object if ce != null and is_instance_valid(ce) else null


func _wire_signals() -> void:
	var zzt := Time.get_ticks_usec()
	var ce := _encounters()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _wire_signals:858")
	if ce != null and (_encounters_ref == null or _encounters_ref.get_ref() != ce):
		_encounters_ref = weakref(ce)
		for pair: Array in [[&"combat_hit", _on_combat_hit], [&"parry_triggered", _on_parry], [&"enemy_attack_resolved", _on_enemy_attack]]:
			if not ce.is_connected(pair[0], pair[1]):
				ce.connect(pair[0], pair[1])
		var l := line()
		if l != null:
			l.places = _places()
			if l.current_step_id(slot) == "yard" and l.needs(slot, "yard").has("throw"):
				_yard_arms(true)            # a save from the days when the forbidden spell was the lesson here
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _wire_signals:868")
	var talk := host.get_node_or_null("ValleyTalk")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _wire_signals:869")
	var lt := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _wire_signals:870")
	if talk == null and lt != null and lt.is_active(slot) and host.get(&"hud_orchestrator") != null:
		# WS3 mounts its talk on the first interact and talks in the same call: mount it first so the very first
		# conversation (Marta's welcome) is heard.
		talk = ValleyTalk.of(host)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _wire_signals:874")
	if talk != null and (_talk_ref == null or _talk_ref.get_ref() != talk) and talk.has_signal(&"responded"):
		_talk_ref = weakref(talk)
		talk.connect(&"responded", _on_talk_responded)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _wire_signals:877")
	_wire_ui()


func _on_combat_hit(h: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not _yard_open() or not (String(h.get("target_kind", "")) in YARD_KINDS) or not bool(h.get("hit", true)):
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_combat_hit:883")
	var src := String(h.get("source", "melee"))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_combat_hit:884")
	if src == "melee":
		var sw: Variant = host.get(&"last_melee_swing")
		var heavy := sw is Dictionary and bool((sw as Dictionary).get("heavy", false))
		_lesson("heavy" if heavy else "light")
	elif src == "spell_bolt":
		_lesson("spell")
	elif Throwing.ROWS.has(src) and line().wants(slot, "throw"):
		_lesson("throw")
	else:
		_lesson("bow")


func _on_parry(p: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if _yard_open() and String(p.get("attacker_id", "")) == DUELIST_ID and _for_me(p):
		_lesson("parry")


func _on_enemy_attack(ev: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if _yard_open() and String(ev.get("attacker_id", "")) == DUELIST_ID and String(ev.get("result", "")) == "blocked" and _for_me(ev):
		_lesson("guard")


## Ser Aldric's lessons count from the first day on, whatever the card is at.
func _yard_open() -> bool:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _yard_open:909")
	return l != null and l.is_open(slot, "yard")


func _for_me(ev: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var ts := int(ev.get("target_slot", -1))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _for_me:914")
	return ts < 0 or ts == slot


func _lesson(lesson: String) -> void:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _lesson:919")
	if l == null or not l.wants(slot, lesson):
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _lesson:921")
	var fl := l.flavour(slot)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _lesson:922")
	var need := int(l.needs(slot, "yard").get(lesson, 1))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _lesson:923")
	var had := l.count(slot, "yard", lesson)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _lesson:924")
	_event(lesson)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _lesson:925")
	if had + 1 >= need:
		_toast(LineT.lesson_text(lesson, "done", fl))


# ------------------------------------------------------------------ talk (WS3's ValleyTalk, when it is there)

## The orientation's lines for a conversation with `speaker_key` (a resident key), as dialogue lines
## [{who, text, kind: "orientation"}]; the dialogue lane may append them in ValleyTalk._decorate.
func talk_lines(speaker_key: String, npc: int = 0) -> Array:
	var zzt := Time.get_ticks_usec()
	if not ThemeTown.runs("road"):
		return []
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd talk_lines:936")
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd talk_lines:937")
	if l == null or not l.is_active(slot):
		return []
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd talk_lines:939")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd talk_lines:940")
	for t: Variant in LineT.talk_lines(speaker_key, l.current_step_id(slot), l.words_key(slot, l.current_step_id(slot))):
		out.append({"who": npc, "text": String(t), "kind": "orientation"})
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd talk_lines:942")
	return out


## The player stands under the Flagon's roof (the valley's own taproom; the inn scene counts as he walks back out).
func _in_the_flagon() -> bool:
	var zzt := Time.get_ticks_usec()
	var pa: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _in_the_flagon:948")
	var w: Variant = host.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _in_the_flagon:949")
	var ls: Variant = (w as Object).get(&"landscape") if w is Object and is_instance_valid(w) else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _in_the_flagon:950")
	return pa is Node3D and is_instance_valid(pa) and ls is Object and (ls as Object).has_method(&"in_tavern") \
		and bool((ls as Object).call(&"in_tavern", (pa as Node3D).global_position))


func _on_talk_responded(resp: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var talk: Object = _talk_ref.get_ref() if _talk_ref != null else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:956")
	if talk == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:958")
	var key := String(talk.get(&"talking_key"))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:959")
	if key == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:961")
	var extra := talk_lines(key, int(resp.get("npc", 0)))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:962")
	if key == "marta_quillfeather" and _in_the_flagon():     # "Go into the Flagon": a word in the street is not it
		_event("welcomed")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:964")
	if extra.is_empty() or bool(resp.get("orientation_lines", false)):
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:966")
	var out := resp.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:967")
	var lines: Array = out.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:968")
	lines.append_array(extra)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:969")
	out["lines"] = lines
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:970")
	out["orientation_lines"] = true
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:971")
	var panel: Variant = talk.get(&"panel")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:972")
	if panel != null and is_instance_valid(panel) and (panel as Object).has_method(&"show_response"):
		(panel as Object).call(&"show_response", out)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_talk_responded:974")
	talk.set(&"last_response", out)


# ------------------------------------------------------------------ the card, the journal, toasts

func _resolve_tokens(t: String) -> String:
	var zzt := Time.get_ticks_usec()
	var binder: Variant = host.get(&"input_binder")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _resolve_tokens:981")
	var map := {"{move}": InputPrompt.move_keys(slot), "{interact}": "interact", "{open_journal}": "open_journal", "{open_map}": "open_map",
		"{block}": "block", "{attack}": "attack", "{heavy_attack}": "heavy_attack", "{cast_bolt}": "cast_bolt", "{swap_weapon}": "swap_weapon",
		"{open_market}": "open_market", "{open_ledger}": "open_ledger", "{rest_wait}": "rest_wait"}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _resolve_tokens:984")
	var fallback := {"interact": "E", "open_journal": "J", "open_map": "M", "block": ScreenWords.w("valley.orientation.right_mouse"), "attack": ScreenWords.w("valley.orientation.left_mouse"),
		"heavy_attack": ScreenWords.w("valley.orientation.hold_left_mouse"), "cast_bolt": "G", "swap_weapon": "Q", "open_market": ScreenWords.w("valley.orientation.the_market_page"), "open_ledger": "\\", "rest_wait": "N"}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _resolve_tokens:986")
	var out := t.replace("{horse}", String((LineT.data().get("horse", {}) as Dictionary).get("theirs" if horse_is_theirs() else "not_theirs", "")))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _resolve_tokens:987")
	for tok: String in map.keys():
		if not out.contains(tok):
			continue
		var act := String(map[tok])
		var label := act if tok == "{move}" else String(fallback.get(act, act))
		if tok != "{move}" and binder is InputBinder and (binder as InputBinder).has_action(act):
			var disp := _bound_name(binder as InputBinder, act)
			if disp != "":
				label = disp
		out = out.replace(tok, label)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _resolve_tokens:997")
	return out


## What the player presses for `act` on the device in hand: the pad's button when a pad is connected, else the keys. A
## mouse's side buttons are named only when there is nothing else to press.
func _bound_name(binder: InputBinder, act: String) -> String:
	var zzt := Time.get_ticks_usec()
	var eff := binder.get_effective_binding(slot, act)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bound_name:1004")
	if eff.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bound_name:1006")
	if eff["gamepad"] != null and UiKeycapT.pad_connected():
		if act == "heavy_attack" and not InputBinder.pad_chord_parts(String(eff["gamepad"])).is_empty() and not planted_old_words:
			return "hold " + _bound_name(binder, "attack")        # one trigger held, not two buttons at once
		return InputBinder.human_label(eff["gamepad"])
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bound_name:1010")
	var keys: Array = (eff["keys"] as Array).filter(func(k: Variant) -> bool: return planted_old_words or not String(k).begins_with(SIDE_BUTTON))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bound_name:1011")
	if keys.is_empty():
		if act == "heavy_attack":                # only on a side button, which most mice do not have: the attack held does the same
			var by_attack := _bound_name(binder, "attack")
			if by_attack != "":
				return "hold " + by_attack
		keys = eff["keys"]
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bound_name:1017")
	var names := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bound_name:1018")
	for k: Variant in keys:
		names.append(InputBinder.human_label(k))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bound_name:1020")
	var out := " / ".join(names)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bound_name:1021")
	for k: String in PRINTED_KEYS:              # the key as it is printed on the board
		out = out.replace(k, String(PRINTED_KEYS[k]))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _bound_name:1023")
	return out


func card_beat() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd card_beat:1028")
	if l == null or not l.has_slot(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd card_beat:1030")
	if l.card_hidden(slot):
		return {"hidden": true}
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd card_beat:1032")
	return l.beat(slot, Callable(self, &"_resolve_tokens"))


## What stands in the open step's way now, as the ending of its `objective_` and `hint_` words (orientation.json), or "":
##   rest    "early" while no bed is let yet (from dusk: may_sleep)
##   errand  nothing bought yet and no stall is kept: "shut" before half past seven and after six, "away" by day; with
##           "_read" when the board has been read already
##   yard    "straw" while the lesson is one for the straw men
func step_now() -> String:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd step_now:1042")
	if l == null or not l.has_slot(slot) or not l.is_active(slot) or planted_old_words:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd step_now:1044")
	var sid := l.current_step_id(slot)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd step_now:1045")
	match sid:
		"rest":
			return "early" if l.count(slot, sid, "rested") < 1 and not may_sleep(host) else ""
		"errand":
			if l.count(slot, sid, "bought") > 0 or not QuestGoalT.kept_stalls(host).is_empty():
				return ""
			var held := "away" if ValleyDeedsPresenter.stalls_kept_at(visible_minute(host)) else "shut"
			return held + ("_read" if l.count(slot, sid, "board_read") > 0 else "")
		"yard":
			return "straw" if l.next_lesson(slot) in LineT.ON_STRAW else ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd step_now:1055")
	return ""


## Cloud Z first hour: the current step's objective, one line for the HUD's goal line (ValleyFirstHour); "" when the
## road is not being walked (set aside, finished, or the start choice not answered yet).
func goal_line() -> String:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd goal_line:1062")
	if l == null or not l.has_slot(slot) or not l.is_active(slot) or l.offer_pending(slot):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd goal_line:1064")
	var sid := l.current_step_id(slot)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd goal_line:1065")
	return _resolve_tokens(_walked_names(LineT.objective_at(sid, l.flavour(slot), posmod(visible_minute(host), 1440), step_now()))) if sid != "" else ""


func _overlay() -> Object:
	var zzt := Time.get_ticks_usec()
	var orch: Variant = host.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _overlay:1070")
	if orch == null or not is_instance_valid(orch):
		return null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _overlay:1072")
	var ov: Variant = (orch as Object).get(&"onboarding_overlay")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _overlay:1073")
	return ov as Object if ov != null and is_instance_valid(ov) else null


func _sync_card() -> void:
	var zzt := Time.get_ticks_usec()
	var ov := _overlay()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _sync_card:1078")
	if ov == null or not ov.has_method(&"set_quest_beat"):
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _sync_card:1080")
	if ov.has_method(&"set_in_fight") and host.has_method(&"is_in_fight"):
		ov.call(&"set_in_fight", bool(host.call(&"is_in_fight")))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _sync_card:1082")
	var b := card_beat()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _sync_card:1083")
	if ValleyArrival.is_arriving(host):
		b = {}                    # the first sight of the village is the village; the start choice has its own panel
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _sync_card:1085")
	var sig := JSON.stringify(b)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _sync_card:1086")
	if sig == _beat_sig:
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _sync_card:1088")
	_beat_sig = sig
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _sync_card:1089")
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _sync_card:1090")
	if l != null and l.has_slot(slot):
		ov.call(&"set_quest_beat", slot, {} if bool(b.get("hidden", false)) else b)
		# The valley starts with the arrival beats off the card (LivingValley._bind_hud_orchestrator); while the line
		# owns the card it is shown, and it goes quiet again when the line ends.
		ov.call(&"set_suppressed_reason", &"live_clean_start", not l.is_active(slot) or ValleyArrival.is_arriving(host))


func _wire_ui() -> void:
	var zzt := Time.get_ticks_usec()
	var ov := _overlay()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _wire_ui:1099")
	if ov != null and (_overlay_wired == null or _overlay_wired.get_ref() != ov) and ov.has_signal(&"quest_beat_action"):
		_overlay_wired = weakref(ov)
		ov.connect(&"quest_beat_action", _on_card_action)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _wire_ui:1102")
	var orch: Variant = host.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _wire_ui:1103")
	if orch == null or not is_instance_valid(orch):
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _wire_ui:1105")
	var sh: Variant = (orch as Object).get(&"screens_host")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _wire_ui:1106")
	var js: Variant = (sh as Object).get(&"journal_screen") if sh != null and is_instance_valid(sh) else null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _wire_ui:1107")
	if js != null and is_instance_valid(js) and (_journal_wired == null or _journal_wired.get_ref() != js) and (js as Object).has_signal(&"quest_action_requested"):
		_journal_wired = weakref(js)
		(js as Object).set(&"quest_actions_provider", Callable(self, &"journal_actions"))
		(js as Object).set(&"opening_words", Callable(self, &"way_words"))
		(js as Object).set(&"unlived", Callable(self, &"journal_unlived"))
		(js as Object).connect(&"quest_action_requested", _on_journal_action)


## True for a step of the guided road that was set aside and never walked: the journal does not call it settled.
func journal_unlived(entry: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(entry.get("quest_kind", "")) == LineT.QUEST_KIND and String(entry.get("outcome_note", "")) == String(LineT.data().get("skip_outcome", ""))


## JournalScreen.quest_actions_provider: the orientation's own entries offer the skip while the line runs.
func journal_actions(p_slot: int, entry: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd journal_actions:1123")
	if l == null or p_slot != slot or String(entry.get("quest_kind", "")) != LineT.QUEST_KIND or not l.is_active(slot):
		return []
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd journal_actions:1125")
	return [{"id": "orientation:skip", "label": String(LineT.data().get("journal_skip_action", ScreenWords.w("valley.orientation.set_the_guided_road_aside")))}]


func _on_journal_action(p_slot: int, _quest_id: String, action_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if p_slot == slot and action_id == "orientation:skip":
		choose("skip")


func _on_card_action(p_slot: int, action_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if p_slot == slot:
		choose(action_id)


## The player's choices on the card and in the journal: "begin" (Show me the valley), "skip" (I know these roads /
## Set the guided road aside), "hide" (the card steps aside until the next step), "journal" (opens it).
func choose(action_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd choose:1142")
	if l == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd choose:1144")
	match action_id:
		"begin":
			ValleyFirstHour.of(host).shown_round = true      # the first hour brings one new system at a time
			return l.begin(slot)
		"skip":
			return l.skip(slot)
		"hide":
			l.set_card_hidden(slot, true)
			_sync_card()
			return true
		"journal":
			if host.has_method(&"action_open_realm_hub"):
				return bool(host.call(&"action_open_realm_hub", &"journal"))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd choose:1157")
	return false


## Whether the arrival still has something to say: the start choice, or the card of a chosen way not read yet.
func has_question() -> bool:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd has_question:1163")
	return l != null and not is_asking(host) and (l.offer_pending(slot) or not way_offer().is_empty())


## Asks the start choice on its own panel (prod-first-look: it was two small buttons on the corner card, out of reach of
## a captured cursor). Nothing to ask once it is answered; the card and the journal keep it if the player puts it off.
func ask_road_choice() -> bool:
	var zzt := Time.get_ticks_usec()
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1170")
	if l != null:
		_apply_journey_road(l)   # a journey begun with a way to begin has answered it already
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1172")
	var orch: Variant = host.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1173")
	var offer := road_offer() if l != null and l.offer_pending(slot) else way_offer()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1174")
	if l == null or offer.is_empty() or is_asking(host) or not (orch is Node) or not is_instance_valid(orch) \
			or bool(host.call(&"_is_any_modal_open")):
		return false
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1177")
	_choice = RoadChoicePanel.new()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1178")
	_choice.configure(offer, float((orch as Object).get(&"text_scale")))
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1179")
	var layer := CanvasLayer.new()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1180")
	layer.name = "RoadChoiceLayer"
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1181")
	layer.layer = UiMetricsT.LAYER_WINDOW
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1182")
	add_child(layer)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1183")
	layer.add_child(_choice)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1184")
	_choice.chosen.connect(_on_road_choice)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1185")
	_choice.open()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1186")
	host.call(&"sync_modal_input_state", true)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd ask_road_choice:1187")
	return true


## True while the start choice is on the screen (a modal: LivingValley frees the cursor and holds the hero still).
static func is_asking(valley: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var o := valley.get_node_or_null(NODE_NAME) as ValleyOrientation
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd is_asking:1193")
	return o != null and o._choice != null and is_instance_valid(o._choice) and not o._choice.is_queued_for_deletion()


func _on_road_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	_close_road_choice()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_road_choice:1198")
	if id == "told":
		_way_told = true
	elif id != "later":
		choose(id)


func _close_road_choice() -> void:
	var zzt := Time.get_ticks_usec()
	if _choice == null or not is_instance_valid(_choice):
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _close_road_choice:1207")
	_choice.get_parent().queue_free()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _close_road_choice:1208")
	_choice = null
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _close_road_choice:1209")
	host.call(&"sync_modal_input_state", true)


func _toast(msg: String) -> void:
	var zzt := Time.get_ticks_usec()
	var hud: Variant = host.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _toast:1214")
	if msg.strip_edges() != "" and hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", msg, 5.0)


func _on_step_completed(p_slot: int, step_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if p_slot != slot:
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_step_completed:1221")
	var l := line()
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_step_completed:1222")
	if step_id == "stable":
		_offer_stable(false)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_step_completed:1224")
	if step_id == "yard":
		_yard_arms(false)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_step_completed:1226")
	_toast(l.done_words(slot, step_id) if l != null else LineT.step_text(step_id, "done", "blade"))


func _on_step_started(p_slot: int, step_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if p_slot != slot:
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_step_started:1232")
	_offer_stable(step_id == "stable")          # also off again when a step was passed over (OrientationLine._pass_step)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_step_started:1233")
	_yard_arms(step_id == "yard")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_step_started:1234")
	_beat_sig = ""


## Ser Aldric teaches with his own practice arms: a pupil who owns no blade, bow or staff is lent one for the lesson and
## hands it back when it is done (owner, 2026-12-21: nobody is given a weapon that is not theirs).
func _yard_arms(lend: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var vg: Variant = host.get(&"valley_gear")
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _yard_arms:1241")
	if vg is ValleyGear and is_instance_valid(vg):
		if lend:
			(vg as ValleyGear).lend_practice_arms(ScreenWords.w("valley.orientation.ser_aldric"),
				"throw" if line() != null and line().needs(slot, "yard").has("throw") else "staff")
		else:
			(vg as ValleyGear).return_loans()


func _on_line_finished(p_slot: int, how: String) -> void:
	var zzt := Time.get_ticks_usec()
	if p_slot != slot:
		return
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_line_finished:1252")
	_offer_stable(false)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_line_finished:1253")
	_yard_arms(false)
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_line_finished:1254")
	_toast((_resolve_tokens(String((LineT.data().get("finished_toast", {}) as Dictionary).get(how, ""))) + " " + ValleyHamlets.way_out(host)).strip_edges())      # cloud MQ: and somewhere to go
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_line_finished:1255")
	_beat_sig = ""
	zzt = LoadTrace.zz(zzt, "valley_orientation.gd _on_line_finished:1256")
	_sync_card()
