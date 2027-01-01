class_name ValleyOrientation
extends Node
## The first line, "Wilkin's Wagon" (OrientationLine, WilkinLine), in the living valley: one node under LivingValley
## (`ValleyOrientation.of(valley)`, built by the one-line hook in `_process`). It tells the line what is so, from real events only:
##   at_flagon         the player at the Sunken Flagon's door (FlagonDoor's entry), or back out of it
##   gorm, crag        the Watchtower Crag's outlaws down (ValleyCombatEncounters' targets)
##   the boy's week    the clock; it waits while he is on the crag or in Hollowbone
##   what is said      the talks' own acts
## and it shows what the line says: the aim (ValleyFirstHour's goal line, `goal_line`), the mark (QuestGoal), and each new
## paragraph of the journal as a pop-up (`_pop`): one at a time, never in a fight, in a talk, over a page or on the way in.
## Beside it: Ser Aldric's yard, a course for whoever asks (combat_hit, parry_triggered, enemy_attack_resolved), and the hours
## that pass on purpose (sleep, waiting). Per player slot (the scene's local slot); no singletons; no RNG.

const NODE_NAME := "ValleyOrientation"
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
const UiMetricsT := preload("res://ui/kit/ui_metrics.gd")
const UiKeycapT := preload("res://ui/kit/ui_keycap.gd")
const AT_FLAGON_M := 4.5
const CRAG_OUTLAWS: Array[String] = ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman"]
const GORM := "bandit_cleaver"
const DUELIST_ID := "duelist_ser_aldric"
const NIGHT_INSIDE_MIN := 360
const YARD_KINDS: Array[String] = ["dummy", "duelist"]
const WAKE_HOUR := 7
## A rest counts as a night when it is slept through to first light; inside the Flagon, this many minutes.

var host: Node = null
var slot := 0
var last_events: Array = []            # newest last, capped: [{tick, step, counter}] (tests read it)
var _booted := false
var _session_ref: WeakRef = null
var _encounters_ref: WeakRef = null
var _mounts: Object = null
var _pops: Array[Dictionary] = []       # what is still to be said: [{title, body, aim}]
var _pop_s := 0.0                       # how long the pop-up on the screen has stood
var _card_quiet := false
var _objective_min := -1
var _journal_wired: WeakRef = null
const SIDE_BUTTON := "MOUSE_BUTTON_XBUTTON"
static var planted_old_words := false         # planted fault for the tests: the side buttons named and the hour not told, as before
const PRINTED_KEYS := {"BACKSLASH": "\\", "SEMICOLON": ";", "APOSTROPHE": "'", "COMMA": ",", "PERIOD": ".", "SLASH": "/", "MINUS": "-", "EQUAL": "="}
var _way_told := false                  # the arrival card of a chosen way to begin has been read (way_offer)
var _choice: RoadChoicePanel = null     # the start choice asked in the middle of the screen (ask_road_choice)
var _road_applied := false              # VISION P2: the journey's way to begin answered the start choice (once)


static func of(valley: Node) -> ValleyOrientation:
	var n := valley.get_node_or_null(NODE_NAME)
	if n is ValleyOrientation:
		return n as ValleyOrientation
	var o := ValleyOrientation.new()
	o.name = NODE_NAME
	o.host = valley
	valley.add_child(o)
	return o


# ------------------------------------------------------------------ hooks called from LivingValley

## The door-out hook (FlagonDoor.arrive_from_interior): runs on both a rebuilt valley and a parked valley
## (RealmLauncher.park_valley_at_door), so walking back out of the Sunken Flagon counts as having been there.
static func on_flagon_return(valley: Node, elapsed_min: int) -> void:
	if valley == null or not is_instance_valid(valley):
		return
	var s: Object = valley.get(&"session") as Object
	if s == null:
		return
	var o := of(valley)
	if o._session_ref == null or o._session_ref.get_ref() != s:
		o._session_ref = weakref(s)
		o._booted = false
	if not o._booted:
		o._boot()
	o._fact("at_flagon")
	if elapsed_min >= NIGHT_INSIDE_MIN:
		o._saw_her_watch()
	o._poll_facts()


## The rest hook (LivingValley.action_rest_tavern): when the rest went through (the surfaces' rest count grew), the
## living clock runs on to first light (WAKE_HOUR) through LivingClock.advance_minutes, the sky follows, and the
## orientation counts the night. `then` is called on the wake (needs, words, the save): at once, or when the hours have
## passed behind the card (`pass_then`). Returns the clock move. `at_flagon`: the bed was Marta's: he has reached her door
## and been taken in, so the night counts for the whole of the first evening (QA, 2026-12-22). A bed elsewhere is only a night.
static func after_rest(valley: Node, rest_count_before: int, then := Callable(), at_flagon := false) -> Dictionary:
	var s: Object = valley.get(&"session") as Object
	if s == null or s.get(&"chronicle") == null:
		return {}
	var sl := int(valley.get(&"local_slot"))
	var ps: Dictionary = (s.get(&"surfaces") as Object).call(&"player_state", sl)
	if int(ps.get("rest_count", 0)) <= rest_count_before:
		return {"ok": false, "reason": ScreenWords.w("valley.needs.no_rest")}
	if at_flagon:
		var o := of(valley)
		o._fact("at_flagon")
		if o.line() != null:
			o._saw_her_watch()
			o.line().marta_learns(sl, LineT.MARTA_GUEST)
	return sleep_until_morning(valley, _woken.bind(valley, then), "valley.hall.night" if at_flagon and FlagonHall.of(valley).has_rooms() else SLEEP_LINE)


static func _woken(valley: Node, then: Callable) -> void:
	# Lane N (QA audit 1 round 2): a night in a bed mends the body, not only the purse's record of it (ValleySurfaces
	# set its hp to the maximum; the fighter woke at hp 31 of 100 after three paid nights).
	var pa: Variant = valley.get(&"player_actor")
	if pa is Object and is_instance_valid(pa) and (pa as Object).get(&"vitals") is Object:
		var vit: Object = (pa as Object).get(&"vitals")
		vit.set(&"hp", float(vit.get(&"max_hp")))
		vit.set(&"stamina", float(vit.get(&"max_stamina")))
	var o := of(valley)
	o._poll_facts()
	if then.is_valid():
		then.call()


## Marta opens a talk (`resp`, before it is shown; `store`: the people it is held in). To one who has slept in her house, or
## whom she has spoken with where these people do not remember it (a load builds the village's anew; the Flagon keeps its own), she
## does not speak as to a new face, nor find his face out a second time.
static func marta_opens(valley: Node, resp: Dictionary, store: Object) -> Dictionary:
	var o := of(valley)
	var l := o.line()
	var lines: Array = resp.get("lines", [])
	if l == null or not l.has_slot(o.slot) or store == null or o._marta_heard.has(store.get_instance_id()) or lines.is_empty():
		return resp
	o._marta_heard[store.get_instance_id()] = true
	var knows := l.marta_knows(o.slot)
	l.marta_learns(o.slot, LineT.MARTA_KNOWS)
	if knows == LineT.MARTA_NEW or not (String((lines[0] as Dictionary).get("kind", "")) in ["greet", "personal_tie"]):
		return resp
	var tie: Dictionary = resp.get("personal_tie", {})
	var words := LineT.marta_words(knows, "known" if KnownHere.taken_over(o._session().get(&"journey")) else String(tie.get("kind", "")), String(tie.get("item", "")))
	if words == "":
		return resp
	var out := resp.duplicate(true)
	((out["lines"] as Array)[0] as Dictionary)["text"] = words
	return out


var _marta_heard: Dictionary = {}        # the people (a store's instance id) in which she has opened a talk with him


## Moves the valley's clock to the next WAKE_HOUR (at most 14 hours; else 8 hours of sleep), counted from the minute
## the player sees (`visible_minute`). Lane N (QA audit 1 item 8): it used to add the sky's minute to the Chronicle's
## day start; the Chronicle steps in whole hours and may already stand in the next day while the sky reads 23:54, so a
## sleep just before midnight woke a day late (+1866 min).
static func sleep_until_morning(valley: Node, then := Callable(), line := SLEEP_LINE) -> Dictionary:
	return pass_then(valley, sleep_minutes(posmod(visible_minute(valley), 1440)), SLEEP_TITLE, ScreenWords.w(line), then)


## The card over a night's sleep, and over hours waited.
const SLEEP_TITLE := "valley.orientation.night"
const SLEEP_LINE := "valley.orientation.you_sleep_and_the_valley_goes"
const WAIT_TITLE := "valley.land.waiting"
const WORK_TITLE := "valley.orientation.work"
const WAIT_LINE := "valley.orientation.the_hours_go_by"


## Fewer minutes than this need no card, unless they cross midnight (a new day's board and prices).
const CARD_FROM_MIN := 120


static func behind_card(valley: Node) -> bool:
	return valley != null and valley.get(&"hours_behind_card") == true and valley.is_inside_tree()


## `pass_minutes`, then `then`. In a window the hours pass a little a frame behind the loading card (ValleyPassage), and
## the answer says so ({passing: true}): what belongs after them goes into `then`, never after this call. A valley with
## `hours_behind_card` off (headless runs: their checks read the hour the moment the call returns) does both now.
static func pass_then(valley: Node, minutes: int, title: String, line: String, then := Callable()) -> Dictionary:
	if behind_card(valley) and (minutes >= CARD_FROM_MIN or posmod(visible_minute(valley), 1440) + minutes >= 1440):
		var t0 := int(((valley.get(&"session") as Object).get(&"chronicle") as Object).call(&"get_tick"))
		var target := visible_minute(valley) + minutes
		ValleyPassage.go(valley, minutes, ScreenWords.w(title), ScreenWords.w(line), then)
		return {"ok": true, "passing": true, "from_tick": t0, "to_tick": target, "target_tick": target, "advanced_min": minutes}
	var res := pass_minutes(valley, minutes)
	if then.is_valid():
		then.call()
	return res


## How long a sleep begun at `minute` of the day lasts: to the next WAKE_HOUR when that is at most 14 hours off, else 8.
static func sleep_minutes(minute: int) -> int:
	var to_wake := posmod(WAKE_HOUR * 60 - minute, 1440)
	return 8 * 60 if to_wake == 0 or to_wake > 14 * 60 else to_wake


## Lane N (QA audit 1 item 8): a bed is for the night. One is taken from SLEEP_FROM_HOUR until an hour before first
## light; a sleep runs to WAKE_HOUR, so a night holds one sleep and no day is slept away. The player's ways to sleep
## (the Flagon's room, a house, the homestead, a camp) ask this first; `rest_wait` passes the time in between.
const SLEEP_FROM_HOUR := 18
const SLEEP_UNTIL_HOUR := 6


static func may_sleep(valley: Node) -> bool:
	return may_sleep_at(posmod(visible_minute(valley), 1440))


static func may_sleep_at(minute: int) -> bool:
	return minute >= SLEEP_FROM_HOUR * 60 or minute < SLEEP_UNTIL_HOUR * 60


## The absolute game minute the player sees: the Chronicle's tick (it moves in whole steps) set to the sky's minute of
## the day, the nearer way round (the sky runs up to a step ahead; something that moved the Chronicle alone, behind).
static func visible_minute(valley: Node) -> int:
	var s: Object = valley.get(&"session") as Object if valley != null else null
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	if ch == null:
		return 0
	var t := int(ch.call(&"get_tick"))
	var rig: Variant = valley.get(&"atmosphere_rig")
	if rig is AtmosphereRig and is_instance_valid(rig):
		var sky := clampi(int(floor((rig as AtmosphereRig).get_hour() * 60.0 + 0.0001)), 0, 1439)
		var d := posmod(sky - posmod(t, 1440), 1440)
		if d > 720:
			d -= 1440
		return t + d
	var clock: Variant = valley.get(&"living_clock")
	if clock is LivingClock and is_instance_valid(clock):
		return t + int(floor((clock as LivingClock).pending_minutes()))
	return t


## Lane N (QA audit 1 round 2): after a quick load the sky shows the loaded Chronicle's minute (it kept the hour of the
## moment F9 was pressed, so the sky and the Chronicle stood hours apart and the next sleep counted from the wrong
## hour); nothing is owed on the living clock any more.
static func sky_to_chronicle(valley: Node) -> void:
	var s: Object = valley.get(&"session") as Object if valley != null else null
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	if ch == null:
		return
	var t := int(ch.call(&"get_tick"))
	var rig: Variant = valley.get(&"atmosphere_rig")
	if rig is AtmosphereRig and is_instance_valid(rig):
		var r := rig as AtmosphereRig
		r.set_hour(float(posmod(t, 1440)) / 60.0, r.is_clock_held())
		r.acknowledge_tick(t)
	var clock: Variant = valley.get(&"living_clock")
	if clock is LivingClock and is_instance_valid(clock):
		(clock as LivingClock).set(&"_pending_minutes", 0.0)


## Lane N (QA audit 1 item 8): the one way the valley's time is passed on purpose (sleep, waiting, a defeat's lost
## hours, work that takes hours): the visible minute moves exactly `minutes`; the Chronicle follows through the living
## clock (its refresh jobs and signals), the sky is set to the same minute, and what the Chronicle's whole steps do not
## take stays owed on the clock. Returns {ok, from_tick, to_tick, target_tick, advanced_min}.
static func pass_minutes(valley: Node, minutes: int) -> Dictionary:
	var s: Object = valley.get(&"session") as Object if valley != null else null
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	if ch == null:
		return {"ok": false, "advanced_min": 0}
	ValleyPassage.finish(valley)          # hours still passing behind a card come first
	var t0 := int(ch.call(&"get_tick"))
	var now := visible_minute(valley)
	if minutes <= 0:
		return {"ok": true, "from_tick": t0, "to_tick": t0, "target_tick": now, "advanced_min": 0}
	_before_hours(valley)
	var target := now + minutes
	var day := _sky_day_at(valley, now, target)
	var clock: Variant = valley.get(&"living_clock")
	var lc: LivingClock = clock as LivingClock if (clock is LivingClock and is_instance_valid(clock)) else null
	if target > t0:
		if lc != null:
			lc.advance_minutes(target - t0)
			lc.flush_jobs()
		else:
			ch.call(&"run_to_tick", target)
			s.call(&"sync_all")
	var t1 := _set_sky(valley, target, day)
	return {"ok": true, "from_tick": t0, "to_tick": t1, "target_tick": target, "advanced_min": minutes}


## What the Chronicle and the town are told by timers of play, told as the hours begin: a wait begun sooner after the last was
## lived in what had been told before it, and another world came of it.
static func _before_hours(valley: Node) -> void:
	if not planted_tells_late:
		ValleyWeRoads.tell_before_hours(valley)
		ValleyLivesLife.tell_before_hours(valley)


static var planted_tells_late := false      # test_sleep_frame SF11, SF12


## pass_minutes in two halves, for ValleyPassage, which runs LivingClock.step_passage between them: the same target is
## read here, the same sky and carry are set by `end_minutes`. {} when there is nothing to step (no living clock).
static func begin_minutes(valley: Node, minutes: int) -> Dictionary:
	var clock: Variant = valley.get(&"living_clock")
	if minutes <= 0 or not (clock is LivingClock and is_instance_valid(clock)) or (clock as LivingClock).session == null \
			or (clock as LivingClock).session.chronicle == null:
		return {}
	var now := visible_minute(valley)
	_before_hours(valley)
	var target := now + minutes
	var day := _sky_day_at(valley, now, target)
	(clock as LivingClock).begin_passage(target - int((clock as LivingClock).session.chronicle.call(&"get_tick")))
	return {"clock": clock, "target_tick": target, "day": day}


static func end_minutes(valley: Node, move: Dictionary) -> void:
	_set_sky(valley, int(move["target_tick"]), int(move.get("day", -1)))


static var planted_day_stands := false     # a planted fault for test_n_waking_e2e: the day stands, as it did


## The day the sky's clock counts at `target`, `now` being the minute it shows: one more for every midnight between. Setting
## the hour alone left it where it was (lane N waking): after a night slept the roads had yesterday's people on them again,
## each in yesterday's place, and no market day ever came to one who slept (ValleyClock follows this day). -1 without a sky.
static func _sky_day_at(valley: Node, now: int, target: int) -> int:
	var rig: Variant = valley.get(&"atmosphere_rig")
	if not (rig is AtmosphereRig and is_instance_valid(rig)) or planted_day_stands or planted_no_days:
		return -1
	return day_base(valley, now) + floori(float(target) / 1440.0)


## The sky's own count of days beside the game's (it counts from the journey's first): what it says now less the day of the
## absolute minute `now`. Read before time passes and kept to the end, for `set_day_for` (cloud U: the Flagon's door, whose
## hours pass in more than one piece).
static func day_base(valley: Node, now: int) -> int:
	var rig: Variant = valley.get(&"atmosphere_rig") if valley != null else null
	return (rig as AtmosphereRig).get_day() - floori(float(now) / 1440.0) if rig is AtmosphereRig and is_instance_valid(rig) else 0


## The sky stands at minute `target` with a count begun at `base`: its day goes with it.
static func set_day_for(r: AtmosphereRig, target: int, base: int) -> void:
	if not planted_no_days:
		r.set_day(base + floori(float(target) / 1440.0))


static var planted_no_days := false            # cloud U's planted fault (test_days_pass), the same as planted_day_stands


## The sky shows the minute `target` of its day `day`; what the Chronicle's whole steps did not take is owed on the clock. Returns the
## Chronicle's tick.
static func _set_sky(valley: Node, target: int, day := -1) -> int:
	var t1 := int(((valley.get(&"session") as Object).get(&"chronicle") as Object).call(&"get_tick"))
	var clock: Variant = valley.get(&"living_clock")
	var lc: LivingClock = clock as LivingClock if (clock is LivingClock and is_instance_valid(clock)) else null
	var rig: Variant = valley.get(&"atmosphere_rig")
	if rig is AtmosphereRig and is_instance_valid(rig):
		var r := rig as AtmosphereRig
		r.set_hour(float(posmod(target, 1440)) / 60.0, r.is_clock_held())
		if day >= 0:
			r.set_day(day)
		r.acknowledge_tick(t1)
	if lc != null:
		lc.settle(target - t1)
	return t1


## The one-line hook in LivingValley._process.
func tick(dt: float) -> void:
	if host == null or not bool(host.get(&"_ready_done")):
		return
	var s := _session()
	if s == null:
		return
	if _session_ref == null or _session_ref.get_ref() != s:
		_session_ref = weakref(s)
		_booted = false
		_road_applied = false
	if not _booted:
		_boot()
	_wire_signals()
	var l := line()
	if l == null:
		return
	if l.read_anew.erase(slot):      # asked at every reading and not in _boot: a quick load reads it into the session that runs
		_pops.clear()
		story().fresh()
		_wire_line(l)
		l.settle_old(slot)
	_apply_journey_road(l)
	_word_for_the_barrow()
	if _well_s > 0.0 and not bool(host.call(&"_is_any_modal_open")):
		_well_s -= dt
	_poll_facts()
	var vm := visible_minute(host)
	if vm != _objective_min:              # the aim's words follow the hour, in the journal too
		_objective_min = vm
		l.aldric_seen_in[slot] = aldric_in() and _in_the_hall()
		l.sync_objective(slot, posmod(vm, 1440))
		if l.see_the_week(slot, vm, on_the_way(l)):
			_log("week", "sergeant")
	_quiet_card()
	_behind_talk()
	_tick_loan(l)
	_tick_teach(dt)
	_tick_talks(l)
	if _card_due and not bool(host.call(&"_is_any_modal_open")):
		_card_due = false
		mounts().call(&"open_stable_card", slot)
	_tick_pop(dt)


## A journey begun with a way to begin (New Journey's "How you want to begin"): "sandbox" asks nothing of him. Every other way,
## and a journey that names none, wants a bed for the night. Once per session. There is no question in the valley.
func _apply_journey_road(l: OrientationLine) -> void:
	if _road_applied or not l.offer_pending(slot):
		return
	var s := _session()
	var j: Variant = s.get(&"journey") if s != null else null
	var road := String(((j as Dictionary).get("experience", {}) as Dictionary).get("road", "")) if j is Dictionary and (j as Dictionary).get("experience") is Dictionary else ""
	_road_applied = true
	# Who begins in another settlement is no guest of the Flagon's: the guided road lies in Belorgard alone, and while it runs it holds back
	# that town's own matters, errands and news (docs/cloud/z/REACH.md). It waits for him there, as in the open world.
	if road != "sandbox" and ValleyArrival.elsewhere(host).is_empty() and takeover_info().is_empty():      # whoever takes over a life has a bed, and begins in that life: the guided road is a stranger's
		ValleyFirstHour.of(host).shown_round = true      # the first hour brings one new system at a time
		l.begin(slot)
		return
	l.wait_for_him(slot)
	var place := takeover_info()
	if not place.is_empty() and not ValleyArrival.is_arriving(host):    # the arrival's card says it instead (way_offer)
		var tk: Dictionary = (LineT.data().get("offer_takeover", {}) as Dictionary)
		_toast(String(tk.get("toast", "")).replace("{name}", String(place.name)).replace("{duty}", place_duty(place)))


## Is he on the crag, or in Hollowbone? Then he is looking for the boy, whatever the calendar says: nobody is told that he came
## too late while he is coming.
func on_the_way(l: OrientationLine) -> bool:
	var pa: Variant = host.get(&"player_actor")
	if not (pa is Node3D) or not is_instance_valid(pa):
		return false
	var p := (pa as Node3D).global_position
	if ValleyWorld.dungeon_slot_at(p) >= 0:
		return true
	for id: String in ["crag", "barrow"]:
		var at := l.place_pos(id)
		if Vector2(p.x - at.x, p.z - at.z).length() <= ON_THE_WAY_M:
			return true
	return false


const ON_THE_WAY_M := 60.0


## VISION P4(d): who the journey took over, when it took over someone who already lives here ({} otherwise):
## {person, name, role, group (experiences.json takeover_groups: rule | serve | trade | ""), summary}.
func takeover_info() -> Dictionary:
	var s := _session()
	var j: Variant = s.get(&"journey") if s != null else null
	if not (j is Dictionary):
		return {}
	var pid := int((j as Dictionary).get("adopt_person", 0))
	var bg: Dictionary = (j as Dictionary).get("background", {}) if (j as Dictionary).get("background") is Dictionary else {}
	if pid <= 0:
		pid = int(bg.get("adopt_person", 0))
	if pid <= 0:
		return {}
	var role := ""
	var nm := String(bg.get("character_name", ""))
	var ch: Variant = s.get(&"chronicle")
	if ch is Object and (ch as Object).has_method(&"get_notables"):
		for n_v: Variant in (ch as Object).call(&"get_notables", 0):
			if n_v is Dictionary and int((n_v as Dictionary).get("id", 0)) == pid:
				role = String((n_v as Dictionary).get("role", ""))
				if nm == "":
					nm = String((n_v as Dictionary).get("name", ""))
				break
	var group := ""
	var groups: Dictionary = JourneyExperiences.data().get("takeover_groups", {}) as Dictionary
	for g: String in groups.keys():
		if role in (groups[g] as Array):
			group = g
			break
	return {"person": pid, "name": nm, "role": role, "group": group, "summary": String(bg.get("summary", ""))}


## `t` with the start settlement's recorded (Chronicle) name replaced by the name the walked town goes by, so the
## player meets one name for the town (test_first_look FL14).
func _walked_names(t: String) -> String:
	var s := _session()
	if s == null or not s.has_method(&"recorded_name") or not s.has_method(&"settlement_name"):
		return t
	var rec := String(s.call(&"recorded_name"))
	var walked := String(s.call(&"settlement_name"))
	return t.replace(rec, walked) if rec != "" and walked != "" and rec != walked else t


## True when this person has a horse from the first day (orientation.json `horse`): their place keeps one, or the life
## they were given taught them to ride. Everyone else earns or buys Bramble at Harrow's Stable.
func horse_is_theirs() -> bool:
	var h: Dictionary = LineT.data().get("horse", {}) as Dictionary
	var place := takeover_info()
	if not place.is_empty():
		return String(place.get("role", "")) in (h.get("roles", []) as Array)
	var s := _session()
	var j: Dictionary = s.get(&"journey") as Dictionary if s != null and s.get(&"journey") is Dictionary else {}
	var c: Dictionary = j.get("creator", {}) as Dictionary if j.get("creator") is Dictionary else {}
	var der: Dictionary = c.get("derived", {}) as Dictionary if c.get("derived") is Dictionary else {}
	var skills: Dictionary = der.get("skills", {}) as Dictionary if der.get("skills") is Dictionary else {}
	return int(skills.get("riding", 0)) >= int(h.get("riding", 10))


## What the player's place lets them do, in their words (orientation.json offer_takeover.skip_hint by group).
func place_duty(place: Dictionary) -> String:
	var hints: Dictionary = (LineT.data().get("offer_takeover", {}) as Dictionary).get("skip_hint", {}) as Dictionary
	var vl := ValleyLife.of(host) if host != null else null
	var shop := TownOwn.start_shop(vl.provider("townlife"), host) if vl != null else {}      # a merchant's own (cloud PR)
	var mine := TownModel.fill(String((LineT.data().get("offer_takeover", {}) as Dictionary).get("shop", "")), {"name": String(shop["name"]), "keeper": String(shop.get("keeper", ""))}) + " " if not shop.is_empty() else ""
	var serves := TownDuty.place_words(host) if host != null else ""       # who gives him his day's work (cloud PR)
	if serves != "":
		return _resolve_tokens(serves)
	return mine + _resolve_tokens(String(hints.get(String(place.get("group", "")), hints.get("default", ""))))


## The card a journey opens with when New Journey chose its way to begin (orientation.json `offer_ways`): who you are,
## why you are here and where to go first, with one plaque ("told" answers nothing: the road is already chosen). {} when
## no way was chosen, or once it has been told.
## (Not for a life taken over that begins in its own morning: somebody of it says all this, ValleyOwnLife. The journal keeps the words.)
func way_offer() -> Dictionary:
	return {} if _way_told or ValleyOwnLife.begins(host) else way_words()


## The same words, for as long as the journey lasts: the journal shows them while it has nothing else to say.
func way_words() -> Dictionary:
	var s := _session()
	if not ThemeTown.runs("road"):
		return ThemeLife.arrival(host)      # B5: the theme's own first words
	var j: Dictionary = s.get(&"journey") as Dictionary if s != null and s.get(&"journey") is Dictionary else {}
	var exp: Dictionary = j.get("experience", {}) as Dictionary if j.get("experience") is Dictionary else {}
	if j.is_empty():
		return {}
	var ways: Dictionary = LineT.data().get("offer_ways", {}) as Dictionary
	var place := takeover_info()
	var id := String(exp.get("id", "guided"))         # nothing chosen: a newcomer's beginning, told like any other
	if not place.is_empty():
		id = "takeover_guided" if String(exp.get("road", "")) == "guided" else "takeover"
	var there := ValleyArrival.elsewhere(host)
	# (a journey from before 1 January that had pressed another place was begun in Belorgard all the same, and is guided there)
	if place.is_empty() and not there.is_empty() and (line().offer_pending(slot) or line().status(slot) == LineT.ST_WAITING):
		id = "elsewhere"                               # no word of Belorgard's square, inn or serjeant to one who never was there
	if not (ways.get(id) is Dictionary):
		return {}
	var w: Dictionary = ways[id]
	var bg: Dictionary = j.get("background", {}) as Dictionary if j.get("background") is Dictionary else {}
	var hook := String((j.get("opening", {}) as Dictionary).get("hook", "")) if j.get("opening") is Dictionary else ""
	var seen := world_seen()
	if place.is_empty() and seen != "":
		hook = (seen + " " + hook).strip_edges()
	var fill := func(t: String) -> String:
		if t.begins_with("quest."):
			return ScreenWords.w(t)
		return _resolve_tokens(_walked_names(t.replace("{summary}", String(place.get("summary", ""))).replace("{hook}", hook)
			.replace("{town}", String(there.get("name", ""))).replace("{aim}", goal_line()).replace("{duty}", place_duty(place) if not place.is_empty() else "").replace("{name}", String(bg.get("character_name", "a traveller"))))).strip_edges()
	return {"title": fill.call(String(w.get("title", ""))), "body": (_one_lord(fill.call(String(w.get("body", "")))) + "\n\n" + _own_morning()).strip_edges(), "told": fill.call(String(w.get("act", ""))),
		"told_hint": fill.call(String(w.get("hint", "")))}


## A life taken over: who spoke to him on his first morning, and of what ("" in every other journey, and while nobody lives who would).
func _own_morning() -> String:
	var r := ValleyOwnLife.record(host)
	if String(r.get("caller", "")) == "":
		return ""
	var key: String = "waits" if String(r["state"]) == "due" else ("told" if String(r["title"]) == "" else {"yes": "yes", "no": "no"}.get(String(r["answer"]), "open"))
	return ScreenWords.w("valley.own_life." + key, {"who": String(r["caller"]), "what": String(r["title"])})


## "You answer to Njal. Njal the ruler expects..." names one lord twice: "You answer to Njal, who expects...".
static func _one_lord(t: String) -> String:
	return RegEx.create_from_string("You answer to ([^.]+)\\. \\1(?: the [a-z]+)? ").sub(t, ScreenWords.w("valley.orientation.you_answer_to_1_who"))


## One thing he saw on the way in, by the world he picked (cloud PR; "" where nothing marks it).
func world_seen() -> String:
	var k := TownWorld.arrival_key(TownWorld.of_session(_session())) if _session() != null else ""
	return String((LineT.data().get("world_arrival", {}) as Dictionary).get(k, "")) if k != "" else ""


# ------------------------------------------------------------------ the line and its places

func _session() -> Object:
	return host.get(&"session") as Object if host != null else null


func line() -> OrientationLine:
	return LineT.of(_session()) if _session() != null else null


func current_step_id(p_slot: int = -1) -> String:
	var l := line()
	return l.current_step_id(slot if p_slot < 0 else p_slot) if l != null else ""


func _boot() -> void:
	_booted = true
	slot = int(host.get(&"local_slot"))
	var s := _session()
	var l := LineT.of(s)
	if l == null:
		return
	l.places = _places()
	_wire_line(l)
	var cfg: Dictionary = host.get(&"session_config") as Dictionary if host.get(&"session_config") is Dictionary else {}
	if not l.has_slot(slot) and _should_offer(cfg):
		l.offer(slot, resolve_flavour(), resolve_drive(), _rest_count(), _bought_count())
	# A horse the older road gave is his (prod-mount saves ownership; this only repairs a save that lacks it).
	var st := l.state(slot)
	if "stable" in (st.get("done", []) as Array) or ("stable" in (st.get("set_aside", []) as Array) and horse_is_theirs()):
		var m := mounts()
		if m != null and not bool(m.call(&"owns_horse", slot)):
			m.call(&"grant_horse", slot, "bramble", "earned")
	if String(cfg.get("arrive_at", "")) == FlagonDoor.ARRIVE_FLAGON:      # back out through the Flagon's door
		_fact("at_flagon")


func _wire_line(l: OrientationLine) -> void:
	l.names["town"] = market_town()
	if not l.told_him.is_connected(_on_told):
		l.told_him.connect(_on_told)
		l.fact_set.connect(func(_s: int, _n: String) -> void: _look_now.call_deferred())
		l.line_finished.connect(_on_line_finished)


## Where the Flagon buys its oil: the nearest place in the country with a market of its own.
func market_town() -> String:
	var t := ValleyHamlets.nearest_market(host)
	return t if t != "" else WilkinLine.words("some_town")


func _should_offer(cfg: Dictionary) -> bool:
	var mode := String(cfg.get("orientation", "")).to_lower()
	if mode == "off" or not ThemeTown.runs("road"):      # B5: the guided road is the default town's; a theme writes its own days
		return false
	if mode == "offer":
		return true
	var s := _session()
	var j: Dictionary = s.get(&"journey") as Dictionary if s.get(&"journey") is Dictionary else {}
	return String(j.get("mode", "")) == "new_game"


## The creator's starter discipline (docs/slice/creator/SCHEMA.md v1.1 section 4, `creator.orientation_flavour`) from
## the journey's creator chunk (CreatorJourney.creator_from: the session's journey, else the launch config), else
## the OPENING preset, else blade.
func resolve_flavour() -> String:
	var s := _session()
	var cfg: Dictionary = host.get(&"session_config") as Dictionary if host.get(&"session_config") is Dictionary else {}
	var c := CreatorJourney.creator_from(cfg, s)
	for key: String in ["orientation_flavour", "discipline"]:
		var f := String(c.get(key, ""))
		if f in LineT.FLAVOURS:
			return f
	var preset := String(s.call(&"opening_preset_id")) if s != null and s.has_method(&"opening_preset_id") else ""
	return String({"sellsword": "blade", "smuggler": "bow", "nobody": "bow", "hedge_witch": "staff", "pilgrim": "staff"}.get(preset, "blade"))


## The creator's lifepath drive (why the character came), "" without a creator.
func resolve_drive() -> String:
	if not takeover_info().is_empty():
		return "resident"
	var cfg: Dictionary = host.get(&"session_config") as Dictionary if host.get(&"session_config") is Dictionary else {}
	var c := CreatorJourney.creator_from(cfg, _session())
	var lp: Dictionary = c.get("lifepath", {}) if c.get("lifepath") is Dictionary else {}
	return String(lp.get("drive", ""))


func _places() -> Dictionary:
	var out := {}
	var w: Variant = host.get(&"world")
	var door := FlagonDoor.of(host).entry()
	if door.get("outside") is Vector3:
		out["flagon"] = door["outside"]
	var board := ValleyDeeds.NOTICE_BOARD_POS
	out["market"] = Vector3(board.x, 0.0, board.z)
	var ce := _encounters()
	if ce != null:
		var al: Dictionary = ce.call(&"get_target_status", DUELIST_ID)
		if al.get("pos") is Vector3:
			out["yard"] = al["pos"]
	if w != null and is_instance_valid(w):
		out["crag"] = (w as Object).get(&"watchtower_pos")
		out["barrow"] = (w as Object).get(&"barrow_pos")
	var l := line()
	var m := mounts() if l != null and l.has_slot(slot) else null
	if m != null:
		out["stable"] = m.call(&"stable_anchor")
	return out


# ------------------------------------------------------------------ prod-mount

func mounts() -> Object:
	if _mounts != null and is_instance_valid(_mounts):
		return _mounts
	_mounts = null
	if host == null or host.get(&"world") == null:
		return null
	_mounts = ValleyMounts.of(host)   # prod-mount (docs/slice/prod-mount/QUEST_HOOKS.md)
	if _mounts == null:
		return null
	for pair: Array in [[&"quest_offer_taken", _on_quest_offer_taken]]:
		if _mounts.has_signal(pair[0]) and not _mounts.is_connected(pair[0], pair[1]):
			_mounts.connect(pair[0], pair[1])
	return _mounts


## He asks Maud how a stranger might earn the mare (her talk; the stable's card has no such row). Who looks for the boy gets her on loan
## until he is home, as she offered; who has rid her of the crag's men without that has earned her. Else she says what it takes.
func _on_quest_offer_taken(p_slot: int, horse_id: String) -> void:
	var l := line()
	if p_slot != slot or l == null or not l.has_slot(slot):
		return
	if l.is_open(slot) and WilkinLine.taken_up(l.facts(slot)) and not WilkinLine.is_up(l.facts(slot)):
		_fact("maud")
		talk_act(slot, &"lend", ValleyMounts.MASTER_KEY)
	elif l.fact(slot, "crag") > 0 or _crag_down() == CRAG_OUTLAWS.size():
		mounts().call(&"grant_horse", p_slot, horse_id, "earned")


## The card at the king of Hollowbone's fall asks where he goes from there: the line's own aim, while the line has one for him.
func _word_for_the_barrow() -> void:
	var w: Variant = host.get(&"world")
	var b: Variant = (w as Object).get(&"barrow") if w is Object else null
	if b is Object and &"next_word" in (b as Object) and not ((b as Object).get(&"next_word") as Callable).is_valid():
		(b as Object).set(&"next_word", next_word)


func next_word(p_slot: int) -> String:
	var l := line()
	if l == null or not l.is_open(p_slot) or not (WilkinLine.taken_up(l.facts(p_slot)) or l.fact(p_slot, "sent") > 0):
		return ""
	return l.aim(p_slot, posmod(visible_minute(host), 1440))


## How many of the crag's three are dead.
func _crag_down() -> int:
	var ce := _encounters()
	return 0 if ce == null else CRAG_OUTLAWS.filter(func(id: String) -> bool:
		var t: Dictionary = ce.call(&"get_target_status", id)
		return not t.is_empty() and not bool(t.get("alive", true))).size()


# ------------------------------------------------------------------ badly hurt

const HURT_BELOW := 0.35               # the character page says "badly hurt" from here ...
const HURT_UNTIL := 0.6                # ... and he is sent on again from here
const HURT_SCENES: Array[String] = ["wilkin_hurt_maud", "wilkin_hurt_torwald"]
const TORWALD := "torwald_reed"
const WELL_S := 8.0                    # so long the aim's place says that he is well again, once nothing covers it
var _hurt := false
var _well_s := 0.0


## Is he too badly hurt to be sent on to the crag or into the barrow? Not in a fight, and not below the ground: there he sees to himself.
func badly_hurt() -> bool:
	return _hurt


func _see_hurt(l: OrientationLine) -> void:
	var pa := host.get(&"player_actor") as RigActor
	if pa == null or not pa.is_inside_tree():
		_hurt = false
		return
	var share := pa.hp / maxf(1.0, pa.max_hp)
	var was := _hurt
	_hurt = _teach <= 0 and l.is_open(slot) and l.current_step_id(slot) in ["crag", "barrow", "clear"] and share < (HURT_UNTIL if _hurt else HURT_BELOW) \
		and ValleyWorld.dungeon_slot_at(pa.global_position) < 0 and (_hurt or not bool(host.call(&"is_in_fight")))   # theme-lint: ok (ids of the line's steps)
	_well_s = 0.0 if _hurt else WELL_S if was and share >= HURT_UNTIL else _well_s


## Who binds wounds in this town: "Matron Edyth", or whoever has come after her; "" when nobody has.
func healer() -> String:
	var n := ValleyNeeds.of(host)
	return "" if n == null or n.healer_gone() else String(n.home_names()["healer"])


# ------------------------------------------------------------------ events

## A night under her roof, and he has not answered her yet: the bed is found, and he has seen her look up at the door.
func _saw_her_watch() -> void:
	if line() != null and line().current_step_id(slot) in WilkinLine.EVENING:
		_fact("watch")


func _fact(name: String, value: int = 1) -> bool:
	var l := line()
	if l == null or not l.set_fact(slot, name, value):
		return false
	_log(l.current_step_id(slot), name)
	return true


func _log(step: String, counter: String) -> void:
	var s := _session()
	last_events.append({"tick": int(s.get(&"chronicle").call(&"get_tick")) if s != null and s.get(&"chronicle") != null else 0,
		"step": step, "counter": counter})
	if last_events.size() > 64:
		last_events.remove_at(0)


const POLL_FRAMES := 20
var _poll_n := 0


## What the valley shows of itself: is he at the door, who lies dead on the crag.
func _poll_facts() -> void:
	var l := line()
	_poll_n += 1
	if l == null or not l.is_open(slot) or (_poll_n % POLL_FRAMES != 0 and _poll_n > 1):
		return
	if l.fact(slot, "at_flagon") <= 0 and _at_the_flagon():
		_fact("at_flagon")
	if l.fact(slot, "marta_gone") <= 0 and l.is_gone(LineT.MARTA):
		_fact("marta_gone", 1 if _killed_her() else 2)
	if l.current_step_id(slot) == "aldric" and _at_the_crag():
		_fact("near")                              # what Marta told him was enough for him: the aim goes with him
	var ce := _encounters()
	if ce != null and l.fact(slot, "crag") <= 0:
		var down := 0
		for id: String in CRAG_OUTLAWS:
			var t: Dictionary = ce.call(&"get_target_status", id)
			if not t.is_empty() and not bool(t.get("alive", true)):
				down += 1
				if id == GORM:
					_fact("gorm")
		if down == CRAG_OUTLAWS.size():
			_fact("crag")
	_see_hurt(l)


## Did the hero kill Marta, and did anybody know him?
func _killed_her() -> bool:
	var dl := (_session() as ValleySession).deeds as ValleyDeeds
	var her := dl.person_by_key(LineT.MARTA)
	return dl.log.any(func(r: Dictionary) -> bool:
		return String(r.get("kind", "")) == "Kill" and int(r.get("slot", -1)) == slot and int(r.get("victim", 0)) == her and bool(r.get("identified", false)))


func _at_the_crag() -> bool:
	var a := host.get(&"player_actor") as Node3D
	var c := line().place_pos("crag")
	return a != null and is_instance_valid(a) and Vector2(a.global_position.x - c.x, a.global_position.z - c.z).length() <= ON_THE_WAY_M


func _at_the_flagon() -> bool:
	var pa: Variant = host.get(&"player_actor")
	if not (pa is Node3D) or not is_instance_valid(pa):
		return false
	var pos := (pa as Node3D).global_position
	var door := FlagonDoor.of(host)
	var e := door.entry()
	for k: String in ["outside", "door"]:
		if e.get(k) is Vector3 and Vector2(pos.x - (e[k] as Vector3).x, pos.z - (e[k] as Vector3).z).length() <= AT_FLAGON_M:
			return true
	return not door.last_enter.is_empty()


func _rest_count() -> int:
	var s := _session()
	if s == null or s.get(&"surfaces") == null or not bool((s.get(&"surfaces") as Object).call(&"has_player", slot)):
		return 0
	return int(((s.get(&"surfaces") as Object).call(&"player_state", slot) as Dictionary).get("rest_count", 0))


func _bought_count() -> int:
	var s := _session()
	if s == null or s.get(&"surfaces") == null or not bool((s.get(&"surfaces") as Object).call(&"has_player", slot)):
		return 0
	var n := 0
	for e: Variant in ((s.get(&"surfaces") as Object).call(&"player_state", slot) as Dictionary).get("journal", []):
		if e is Dictionary and String((e as Dictionary).get("title", "")).begins_with("Bought"):
			n += 1
	return n


# ------------------------------------------------------------------ combat (Ser Aldric's yard)

func _encounters() -> Object:
	var ce: Variant = host.get(&"combat_encounters")
	return ce as Object if ce != null and is_instance_valid(ce) else null


func _wire_signals() -> void:
	var ce := _encounters()
	if ce != null and (_encounters_ref == null or _encounters_ref.get_ref() != ce):
		_encounters_ref = weakref(ce)
		for pair: Array in [[&"combat_hit", _on_combat_hit], [&"parry_triggered", _on_parry], [&"enemy_attack_resolved", _on_enemy_attack]]:
			if not ce.is_connected(pair[0], pair[1]):
				ce.connect(pair[0], pair[1])
		var l := line()
		if l != null:
			l.places = _places()
			if l.in_course(slot):
				_yard_arms(true)            # a pupil read from a save: his master's practice arms are in his hands again
	_wire_ui()


func _on_combat_hit(h: Dictionary) -> void:
	if _teach == 3 and String(h.get("target_kind", "")) == "duelist" and bool(h.get("hit", true)):
		_taught()
	if not _yard_open() or not (String(h.get("target_kind", "")) in YARD_KINDS) or not bool(h.get("hit", true)):
		return
	var src := String(h.get("source", "melee"))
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
	if _teach == 1 and String(p.get("attacker_id", "")) == DUELIST_ID and _for_me(p):
		_taught()
	if _yard_open() and _teaches(String(p.get("attacker_id", ""))) and _for_me(p):
		_lesson("parry")


func _on_enemy_attack(ev: Dictionary) -> void:
	if _teach > 0 and String(ev.get("attacker_id", "")) == DUELIST_ID and _for_me(ev):
		var res := String(ev.get("result", ""))
		if _teach == 1 and res == "blocked":
			_taught()
		elif _teach == 1 and res == "hit":
			_unmet_blow()
		elif _teach == 2 and res != "dodged":
			_rolled = false
			_unmet_blow()
	if _yard_open() and _teaches(String(ev.get("attacker_id", ""))) and String(ev.get("result", "")) == "blocked" and _for_me(ev):
		_lesson("guard")


## Guard and parry are Ser Aldric's to teach; with him dead they are learnt from whoever strikes at him.
func _teaches(attacker: String) -> bool:
	return attacker == DUELIST_ID or line().giver_gone("yard")


## Ser Aldric's lessons count whenever they are done, asked for or not.
func _yard_open() -> bool:
	var l := line()
	return l != null and l.yard_open(slot)


func _for_me(ev: Dictionary) -> bool:
	var ts := int(ev.get("target_slot", -1))
	return ts < 0 or ts == slot


func _lesson(lesson: String) -> void:
	var l := line()
	if l == null or not l.wants(slot, lesson):
		return
	var need := int(l.needs(slot, "yard").get(lesson, 1))
	var had := l.count(slot, "yard", lesson)
	var last := l.record(slot, lesson)
	_log("yard", lesson)
	if had + 1 >= need and (l.in_course(slot) or last):       # who only fights him is not told what he has learnt
		_toast(LineT.lesson_text(lesson, "done", "gone" if l.giver_gone("yard") else l.flavour(slot)))
	if last:
		_yard_arms(false)
	elif had + 1 >= need and l.in_course(slot):
		_say_lesson(l)


## He asks to be taught the whole of it, or has had enough.
func take_course(on: bool) -> void:
	var l := line()
	if l != null:
		l.take_course(slot, on)
		_yard_arms(on)
		if l.in_course(slot):
			_say_lesson(l)


## What the pupil is to do next, in his teacher's words, with the keys as they are bound.
func _say_lesson(l: OrientationLine) -> void:
	_toast(_resolve_tokens(LineT.lesson_text(l.next_lesson(slot), "teach", l.flavour(slot))))


## The player stands under the Flagon's roof (the valley's own hall).
static func in_the_flagon(valley: Node) -> bool:
	var pa: Variant = valley.get(&"player_actor")
	var w: Variant = valley.get(&"world")
	var ls: Variant = (w as Object).get(&"landscape") if w is Object and is_instance_valid(w) else null
	return pa is Node3D and is_instance_valid(pa) and ls is Object and (ls as Object).has_method(&"in_tavern") \
		and bool((ls as Object).call(&"in_tavern", (pa as Node3D).global_position))


# ------------------------------------------------------------------ the lesson against the axe (two minutes, for the asking)

# Three things, one at a time, and the next only when he has done the one before: a blow on the guard, out from under the one no
# guard holds, and a blow of his own while the other finds his feet. The aim's line names the key as it is bound on the device in
# his hand ("quest.wilkin.lesson.do_<n>"), Ser Aldric says the rest.
var _teach := 0                         # 0 none, 1 block, 2 out from under, 3 strike back
var _card_due := false
var _bout_due := false                  # asked for: it begins when the talk is shut
var _teach_due := false                 # asked for: it begins when the talk is shut
var _rolled := false
var _swung := false
# A lesson is a lesson: two blows he did nothing about, and Ser Aldric stops, says what to do and waits for it; the third, and he shows it,
# once. Who still does nothing, or walks away, is told so in one sentence, and asks again when he likes.
const SHOWS_AFTER_S := 12.0             # told, and he still stands there: it is shown him
const WAITS_S := 30.0                   # shown, and still nothing: enough for now
const STAGE_S := 90.0                   # no one thing is taught longer than this
const MOVES_ON_S := 6.0                 # for the wide cut he need only face him: it can only be stepped out of when it comes
static var planted_no_patience := false # tests: he strikes on whatever the pupil does
var _unmet := 0                         # blows of this stage he did nothing about
var _waits := ""                        # "" he strikes, "told" he has stopped and said it, "shown" he shows it
var _shown := false
var _wait_s := 0.0
var _stage_s := 0.0
var _ready_s := 0.0

func _aldric_says(key: String) -> void:
	var hud := host.get(&"hud") as ValleyHUD
	if hud != null:
		hud.show_lesson(WilkinLine.words("lesson.aldric", {"words": WilkinLine.words(key)}))


func _teach_stage(n: int) -> void:
	_teach = n
	_rolled = false
	_swung = false
	_unmet = 0
	_waits = ""
	_shown = false
	_stage_s = 0.0
	(_encounters() as ValleyCombatEncounters).teach(["over", "block", "roll", "open"][n])
	_aldric_says("lesson.say_%d" % n if n > 0 else "lesson.done")


## He has done the thing he was shown.
func _taught() -> void:
	_fact("lesson", _teach)
	if _teach < 3:
		_teach_stage(_teach + 1)
		return
	_teach_stage(0)
	line().keepsake(slot)
	_yard_arms(false)


func _unmet_blow() -> void:
	if planted_no_patience:
		return
	_unmet += 1
	if _unmet == 1:
		_aldric_says("lesson.again" if _teach == 2 else "lesson.first")
	elif _unmet == 3 and not _shown:
		_stop("shown")
	elif _unmet >= 5:
		_enough()
	else:
		_stop("told")


## He strikes no more until it is done: he says it, or shows it.
func _stop(how: String) -> void:
	_waits = how
	_wait_s = 0.0
	_ready_s = 0.0
	_shown = _shown or how == "shown"
	(_encounters() as ValleyCombatEncounters).lesson_waits(true, "" if how == "told" else ("guard" if _teach == 1 else "roll"))
	_aldric_says("lesson.%s_%d" % [how, _teach])


## That is all for now, and nothing is lost by it.
func _enough() -> void:
	_teach = 0
	(_encounters() as ValleyCombatEncounters).teach("over")
	_aldric_says("lesson.enough")
	_yard_arms(false)


## Has he done what Ser Aldric waits for? His face to him and his guard up; for the wide cut his face alone, or the step tried once.
func _does_it(dt: float) -> bool:
	var pa := host.get(&"player_actor") as RigActor
	var two: Array = (_encounters() as ValleyCombatEncounters).lesson_line()
	if pa == null or two.is_empty():
		return false
	if _teach == 2 and pa.fsm.state == ActionFSM.State.DODGE:
		_ready_s = MOVES_ON_S
	var to := ((two[0] as Vector3) - pa.global_position) * Vector3(1, 0, 1)
	var faces := to.length() < 0.1 or pa.global_basis.z.dot(to.normalized()) > 0.5
	var does := faces and (_teach == 2 or pa.fsm.state == ActionFSM.State.BLOCK)
	_ready_s = _ready_s + dt if does else 0.0 if _teach == 1 else _ready_s
	return _ready_s >= (0.4 if _teach == 1 else MOVES_ON_S)


func _tick_patience(dt: float) -> void:
	if planted_no_patience or bool(host.call(&"_is_any_modal_open")):
		return
	_stage_s += dt
	if _teach == 3:
		if _waits == "" and _stage_s > SHOWS_AFTER_S:
			_waits = "told"
			_aldric_says("lesson.told_3")
		elif _stage_s > WAITS_S:
			_enough()
		return
	if _stage_s > STAGE_S:
		_enough()
		return
	if _waits == "":
		return
	_wait_s += dt
	if _wait_s > 1.0 and _does_it(dt):
		_waits = ""
		(_encounters() as ValleyCombatEncounters).lesson_waits(false)
	elif _waits == "told" and _wait_s > SHOWS_AFTER_S and not _shown:
		_stop("shown")
	elif _wait_s > WAITS_S:
		_enough()


## The pupil's eyes and his body go to his master, who stands before him: a lesson does not begin behind his back.
func _turn_to_master() -> void:
	var pa := host.get(&"player_actor") as RigActor
	var pc := host.get(&"player_ctrl") as PlayerController
	var f: Variant = (_encounters() as ValleyCombatEncounters).duelist_at().get("pos")
	if pa == null or pc == null or not (f is Vector3):
		return
	var to := (f as Vector3) - pa.global_position
	pa.face_yaw = atan2(to.x, to.z)
	pc.swing_view(pa.face_yaw, true)


func _tick_teach(dt: float) -> void:
	var ce := _encounters() as ValleyCombatEncounters
	if ce == null:
		return
	if _teach_due and not bool(host.call(&"_is_any_modal_open")):
		_teach_due = false
		_yard_arms(true)
		if bool(ce.start_sparring_duel().get("ok", false)):
			_teach_stage(1)
			_turn_to_master()
		else:
			_yard_arms(false)
	if _bout_due and not bool(host.call(&"_is_any_modal_open")):
		_bout_due = false
		_toast(String(ce.start_sparring_duel().get("notice", "")))
	if _teach <= 0:
		return
	var at := ce.duelist_at()
	if not bool(at["spar"]):                # he walked away, or lies on the ground: the row stands with Ser Aldric still
		_teach = 0
		_yard_arms(false)
		_aldric_says("lesson.enough")
		return
	_tick_patience(dt)
	if _teach <= 0:
		return
	if _teach == 3 and String(at["state"]) != "staggered":
		ce.teach("open")
	if _teach == 2:
		# A roll out of its reach is never touched by the blade, so the blow's own report says nothing of it: seen here.
		var pa: Variant = host.get(&"player_actor")
		var swings: bool = String(at["attack"]) == "sweep" and String(at["state"]) in ["windup", "active"]
		if swings:
			_swung = true
			_rolled = _rolled or (pa is Object and is_instance_valid(pa) and ((pa as Object).get(&"fsm") as ActionFSM).state == ActionFSM.State.DODGE)
		elif _swung:
			_swung = false
			if _rolled:
				_taught()


# ------------------------------------------------------------------ the mare on loan

## Bramble goes with him until the boy is home. Then she is his; or the line has ended another way, and she goes back to Maud
## (once he has got down).
func _tick_loan(l: OrientationLine) -> void:
	if l.fact(slot, "lent") != 1 or _poll_n % POLL_FRAMES != 0:
		return
	var m := mounts() as ValleyMounts
	if m == null or not m.is_lent(slot):
		return
	if l.fact(slot, "home") > 0:
		m.grant_horse(slot, "bramble", "earned")
	elif not WilkinLine.taken_up(l.facts(slot)):
		m.take_back(slot)


# ------------------------------------------------------------------ the talks (data/quests/talks/wilkin_*.json; TalkScenes)

## The journey's talks that a story owns (PEOPLE's TalkScenes, a GameSession subsystem); null where the session has none.
func scenes() -> Object:
	var gs: Variant = (_session() as Object).get(&"game_session") if _session() != null else null
	return (gs as GameSession).get_subsystem("talk_scenes") if gs is GameSession else null


const MARTA_SCENES := ["wilkin_marta", "wilkin_marta_neighbour", "wilkin_marta_watching"]      # while the men sit on the crag
const ASKS := "wilkin_marta_asks"
const AFTER_ALL := "wilkin_marta_yes_after_all"

## Who has begun to speak has spoken: the talks tell the line, and the line ends the talks that its own steps have overtaken.
func _tick_talks(l: OrientationLine) -> void:
	var ts := scenes()
	if ts == null or _poll_n % POLL_FRAMES != 0:
		return
	_kept_rows(l)
	l.see_the_howe(slot)
	if not l.is_open(slot):
		return
	story().tick([LineT.MARTA, ValleyWilkin.KEY, LineT.ALDRIC, ValleyMounts.MASTER_KEY, TORWALD])
	if String(ts.call(&"running", slot, LineT.ALDRIC)) == "wilkin_aldric" and (is_asking(host) or not bool(host.call(&"_is_any_modal_open"))):
		story().overtaken(["wilkin_aldric"])        # his first words are the whole of it, however the talk ends
	var f := l.facts(slot)
	var found: bool = WilkinLine.has(f, "tally") or WilkinLine.has(f, "met")
	if WilkinLine.has(f, "crag") or found:
		story().overtaken(MARTA_SCENES)
	if found:
		story().overtaken(["wilkin_marta_crag", "wilkin_aldric", "wilkin_aldric_again"])
	if WilkinLine.has(f, "sent"):
		story().overtaken([ASKS, "wilkin_marta_found", AFTER_ALL, "wilkin_maud"])
	if bool(talk_fact(slot, &"asks_today", LineT.MARTA)) and String(ts.call(&"running", slot, LineT.MARTA)) == "" and not bool(host.call(&"_is_any_modal_open")):
		ts.call(&"begin", slot, ASKS)


## The rows of the line that stand with people beside their scenes, as its facts have them now.
func _kept_rows(l: OrientationLine) -> void:
	var ts := scenes()
	if ts == null:
		return
	_keep(ts, "wilkin_course", l.yard_open(slot) and not l.in_course(slot) and not l.is_gone(LineT.ALDRIC) and not _axe_row(l) and not aldric_in(), LineT.ALDRIC, "wilkin_aldric_course")
	_keep(ts, "aldric_bout", _bout_row(), LineT.ALDRIC, "aldric_bout")
	_keep(ts, "wilkin_buyer", WilkinLine.is_up(l.facts(slot)) and l.fact(slot, "pours") <= 0 and l.buyer_known(), ValleyWilkin.KEY, "wilkin_buyer")
	if not l.is_open(slot):
		return
	var f := l.facts(slot)
	# The guided line is the guided beginning's. Anybody else, neighbour or newcomer, is asked for nothing: he may ask her what ails her.
	var may_ask: bool = not guided(l) and not l.is_gone(LineT.MARTA) and not ["yes", "no", "crag", "tally", "met", "sent"].any(func(k: String) -> bool: return WilkinLine.has(f, k))
	_keep(ts, "wilkin_neighbour", may_ask and l.is_resident(slot), LineT.MARTA, "wilkin_marta_neighbour")
	_keep(ts, "wilkin_asked", may_ask and not l.is_resident(slot), LineT.MARTA, "wilkin_marta_watching")
	_keep(ts, "wilkin_after_all", WilkinLine.has(f, "no"), LineT.MARTA, AFTER_ALL)
	_keep(ts, "wilkin_axe", _axe_row(l), LineT.ALDRIC, "wilkin_aldric_again")


func guided(l: OrientationLine) -> bool:
	return l.is_active(slot) and not l.is_resident(slot)


## Does Ser Aldric still offer to show him what to do about the axe?
func _axe_row(l: OrientationLine) -> bool:
	return l.fact(slot, "aldric") > 0 and WilkinLine.taken_up(l.facts(slot)) and l.current_step_id(slot) == "crag" and l.fact(slot, "lesson") < 3 and not l.is_gone(LineT.ALDRIC) \
		and not aldric_in()


## He stands in his yard and may be asked for a bout: a row of his talk, and not what the key does beside him.
func _bout_row() -> bool:
	var ce := _encounters() as ValleyCombatEncounters
	return ce != null and bool(ce.duelist_at().get("here", false)) and _teach <= 0 and not aldric_in()


## Of an evening Ser Aldric sits in the Flagon. There one can speak with him, and nobody swings an axe.
func aldric_in() -> bool:
	var ai := host.get(&"ai_director") as Node
	var rs: Object = ai.get(&"residents") if ai != null else null
	var a: Object = rs.call(&"agent", LineT.ALDRIC) if rs != null else null
	return a != null and FlagonDoor.of(host).hall_box().has_point(a.get(&"pos"))


var _story: StoryScene = null

func story() -> StoryScene:
	if _story == null:
		_story = StoryScene.new(host, "wilkin", self, slot)
		_story.heard.connect(_heard_from)
	return _story


func _keep(_ts: Object, id: String, on: bool, who: String, scene: String) -> void:
	story().keep(id, on, who, WilkinLine.words("keep." + id), scene)


## `answered`: he has said something in it. Who opens a talk and leaves by Escape has met Marta, found the boy, or heard Ser Aldric; he
## has not come home to her with him.
func _heard_from(scene: String, answered := false) -> void:
	if scene.begins_with("wilkin_marta") and scene != ASKS:
		line().marta_learns(slot, LineT.MARTA_KNOWS)
		_fact("spoke")
	elif scene == ValleyWilkin.SCENE:
		_fact("met")
	elif scene == "wilkin_aldric":
		_fact("aldric")
	elif scene in HURT_SCENES:
		_fact("hurt_told")                                # one of them says it, once
	elif not answered:
		return
	elif scene == "wilkin_home_marta" or scene == "wilkin_fire" and line().is_gone(LineT.MARTA) and line().fact(slot, "sent") > 0:
		_fact("home")                                     # told, by her or, where she is dead, by himself
	elif scene == "wilkin_maud":
		_fact("maud")


## What a talk asks before it shows a row, and the names in its sentences.
func talk_fact(p_slot: int, name: StringName, _person_key: String) -> Variant:
	var l := line()
	var f := l.facts(p_slot) if l != null and l.has_slot(p_slot) else {}
	var closed := l == null or not (l.is_open(p_slot) or WilkinLine.is_up(f))      # a line that is closed asks for nobody
	if closed:
		f = {}
	match String(name):
		"found": return WilkinLine.has(f, "tally") or WilkinLine.has(f, "met")
		"leads": return not closed                                 # TalkScenes: the line goes before every other matter and never waits
		"over": return closed or WilkinLine.over(f)
		"howe_here": return l != null and l.howe_site() != ""
		"marta_dead": return l != null and l.is_gone(LineT.MARTA)
		"by_his_hand": return int(f.get("marta_gone", 0)) == 1
		"by_fire": return WilkinLine.is_up(f)
		"behind_door": return ValleyWilkin.behind_door(host)
		"guard_dead": return ValleyWilkin.of(host) != null and ValleyWilkin.of(host).guard_dead(host)
		"way_clear": return ValleyWilkin.of(host) != null and ValleyWilkin.of(host).way_clear(host)
		"late": return WilkinLine.is_late(visible_minute(host))
		"badly_hurt": return _hurt and not closed
		"healer": return healer() if healer() != "" else WilkinLine.words("name_healer")
		"guided": return l != null and guided(l)
		"aldric_in": return aldric_in()
		"aldric_dead": return l != null and l.is_gone(LineT.ALDRIC)
		"maud_dead": return mounts() == null or (mounts() as ValleyMounts).master_dead()
		"own_horse": return mounts() != null and bool(mounts().call(&"owns_horse", p_slot))
		"roomed":                # he has her key and has not slept yet; where there is no room to walk up to, the bed can be asked for any night
			var hall := FlagonHall.of(host)
			return hall != null and hall.has_rooms() and hall.has_key()
		"asks_today": return WilkinLine.taken_up(f) and not WilkinLine.has(f, "sent") and WilkinLine.has(f, "yes") \
			and l.term_day(p_slot) - WilkinLine.DAYS + ASKS_FROM_DAY <= visible_minute(host) / 1440 and int(f.get("last_seen_day", 0)) < visible_minute(host) / 1440
		"town": return market_town()
		"term": return term_words(l, p_slot)
		"rate": return VoiceWords.money(((_session() as ValleySession).surfaces).room_rate(FlagonRoom.INN_ID, p_slot))
		"name": return String(takeover_info().get("name", "")).get_slice(" ", 0)
	return WilkinLine.has(f, String(name))


const ASKS_FROM_DAY := 3


## "the 24th of Ciderfall": the day the sergeant goes himself. Before the week has begun: a week from now.
func term_words(l: OrientationLine, p_slot: int) -> String:
	var d := l.term_day(p_slot)
	var at := CalendarHud.decompose_tick((d if d >= 0 else visible_minute(host) / 1440 + WilkinLine.DAYS) * 1440)
	return WilkinLine.words("term", {"day": ChronicleFormat.ordinal(int(at["day"])), "month": String(at["month_name"])})


## What a row does.
func talk_act(p_slot: int, name: StringName, _person_key: String) -> Dictionary:
	var l := line()
	if l == null or p_slot != slot:
		return {"ok": false}
	match String(name):
		"asked":
			_fact("last_seen_day", visible_minute(host) / 1440)
		"yes":
			_fact("heard")
			_fact("yes")
		"no":
			_fact("no")
		"lesson":
			_teach_due = true
		"bout":
			_bout_due = true
		"course":
			take_course(true)
		"lend":
			_fact("lent", 1)
			(mounts() as ValleyMounts).grant_horse(slot, "bramble", ValleyMounts.LENT)
			(mounts() as ValleyMounts).saddle_horse(slot)
		"send":
			_fact("sent")
			ValleyWilkin.of(host).send(host)
		"howe", "pour":
			_fact("howe" if name == &"howe" else "pours", 1)
		"howe_no", "pour_no":
			_fact("howe" if name == &"howe_no" else "pours", 2)
		"walk":
			_fact("lent", 2)
		"price":
			_fact("lent", 2)
			_card_due = true                # Maud's card, when the talk is shut
		_:
			_fact(String(name))
	_kept_rows(l)                               # her next rows come with this very answer: none he has just settled
	return {"ok": true, "to": "", "says": []}


# ------------------------------------------------------------------ what he is told

func _resolve_tokens(t: String) -> String:
	var binder: Variant = host.get(&"input_binder")
	var map := {"{move}": InputPrompt.move_keys(slot), "{interact}": "interact", "{open_journal}": "open_journal", "{open_map}": "open_map",
		"{block}": "block", "{dodge}": "dodge", "{attack}": "attack", "{heavy_attack}": "heavy_attack", "{cast_bolt}": "cast_bolt", "{swap_weapon}": "swap_weapon",
		"{open_market}": "open_market", "{open_ledger}": "open_ledger", "{rest_wait}": "rest_wait"}
	var fallback := {"interact": "E", "open_journal": "J", "open_map": "M", "block": ScreenWords.w("valley.orientation.right_mouse"), "attack": ScreenWords.w("valley.orientation.left_mouse"),
		"heavy_attack": ScreenWords.w("valley.orientation.hold_left_mouse"), "cast_bolt": "G", "swap_weapon": "Q", "open_market": ScreenWords.w("valley.orientation.the_market_page"), "open_ledger": "\\", "rest_wait": "N", "dodge": "Alt"}   # l10n: ok (the names of keys)
	var out := t.replace("{horse}", String((LineT.data().get("horse", {}) as Dictionary).get("theirs" if horse_is_theirs() else "not_theirs", "")))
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
	return out


## What the player presses for `act` on the device in hand: the pad's button when a pad is connected, else the keys. A
## mouse's side buttons are named only when there is nothing else to press.
func _bound_name(binder: InputBinder, act: String) -> String:
	var eff := binder.get_effective_binding(slot, act)
	if eff.is_empty():
		return ""
	if eff["gamepad"] != null and UiKeycapT.pad_connected():
		if act == "heavy_attack" and not InputBinder.pad_chord_parts(String(eff["gamepad"])).is_empty() and not planted_old_words:
			return "hold " + _bound_name(binder, "attack")        # one trigger held, not two buttons at once
		return InputBinder.human_label(eff["gamepad"])
	var keys: Array = (eff["keys"] as Array).filter(func(k: Variant) -> bool: return planted_old_words or not String(k).begins_with(SIDE_BUTTON))
	if keys.is_empty():
		if act == "heavy_attack":                # only on a side button, which most mice do not have: the attack held does the same
			var by_attack := _bound_name(binder, "attack")
			if by_attack != "":
				return "hold " + by_attack
		keys = eff["keys"]
	var names := PackedStringArray()
	for k: Variant in keys:
		names.append(InputBinder.human_label(k))
	var out := " / ".join(names)
	for k: String in PRINTED_KEYS:              # the key as it is printed on the board
		out = out.replace(k, String(PRINTED_KEYS[k]))
	return out


## Is a lesson on the straw men the next one of a pupil's course? (LivingValley, CombatEncounters.pupil_fn)
func at_the_straw() -> bool:
	var l := line()
	return l != null and l.in_course(slot) and not l.giver_gone("yard") and l.next_lesson(slot) in LineT.ON_STRAW


## The aim, one line for the HUD's goal line (ValleyFirstHour): the lesson a pupil is at, else the line's; "" when nothing is
## asked of him.
func goal_line() -> String:
	var l := line()
	if l == null or not l.has_slot(slot):
		return ""
	if _teach > 0:
		return _resolve_tokens(WilkinLine.words("lesson.wait_1" if _teach == 1 and _waits != "" else "lesson.do_%d" % _teach))
	if l.in_course(slot) and _in_the_yard(l):
		return LineT.lesson_text(l.next_lesson(slot), "label", l.flavour(slot))
	if _hurt:
		var h := healer()
		return WilkinLine.words("aim.hurt", {"healer": h}) if h != "" else WilkinLine.words("aim.hurt_bed")
	if l.current_step_id(slot) in WilkinLine.EVENING and _before_the_door():
		return WilkinLine.words("aim.flagon_door")
	var aim := _walked_names(l.aim(slot, posmod(visible_minute(host), 1440)))
	return WilkinLine.words("aim.well", {"aim": aim}) if _well_s > 0.0 and aim != "" else aim


const DOOR_M := 7.0

## He stands before the Flagon's open door: the mark is at it, and nothing else would tell him to walk in.
func _before_the_door() -> bool:
	var fd := FlagonDoor.of(host)
	var pa := host.get(&"player_actor") as Node3D
	var d: Variant = fd.entry().get("door")
	return pa != null and d is Vector3 and fd.own_hall() and not _in_the_hall() and pa.global_position.distance_to(d) <= DOOR_M


func _in_the_hall() -> bool:
	var pa := host.get(&"player_actor") as Node3D
	return pa != null and FlagonDoor.of(host).hall_box().has_point(pa.global_position)


const YARD_M := 14.0

func _in_the_yard(l: OrientationLine) -> bool:
	var pa: Variant = host.get(&"player_actor")
	if not (pa is Node3D) or not is_instance_valid(pa):
		return false
	var d := (pa as Node3D).global_position - l.place_pos("yard")
	return Vector2(d.x, d.z).length() <= YARD_M


func _overlay() -> Object:
	var orch: Variant = host.get(&"hud_orchestrator")
	if orch == null or not is_instance_valid(orch):
		return null
	var ov: Variant = (orch as Object).get(&"onboarding_overlay")
	return ov as Object if ov != null and is_instance_valid(ov) else null


## The guided day's card in the corner is gone: the aim, the mark and the journal say it. The overlay's own first beats stay off
## in the valley (LivingValley._bind_hud_orchestrator).
func _quiet_card() -> void:
	if _card_quiet:
		return
	var ov := _overlay()
	if ov != null and ov.has_method(&"set_quest_beat"):
		_card_quiet = true
		ov.call(&"set_quest_beat", slot, {})
		ov.call(&"set_suppressed_reason", &"live_clean_start", true)


const POP_S := 12.0                      # a pop-up nobody answers goes by itself; the journal keeps it
const POP_AFTER_S := 0.6                 # and none comes in the same breath as what it speaks of

## Paragraphs that somebody has just said to his face, or that he has said himself: the aim and the journal keep them, and no card
## says it a second time. A card is for what nobody tells him: a leader dead, a letter read, a term run out, a night slept.
const SAID_TO_HIM: Array[String] = ["yes", "no", "let_go", "aldric", "met_first", "sent", "home", "howe"]

func _on_told(p_slot: int, para: String) -> void:
	var l := line()
	if p_slot == slot and l != null and not para in SAID_TO_HIM:
		var first := para == "howe" or (l.state(slot).get("told", []) as Array).size() == 1
		tell_card({"kind": &"begun" if first else (&"done" if para == "home" else (&"lost" if para == "sergeant" else &"moved")), "title": l.say("howe.title" if para == "howe" else "wilkin.title"), "body": _walked_names(l.say("para." + para)), "aim": l.howe_aim() if para == "howe" else _walked_names(l.aim(slot, posmod(visible_minute(host), 1440)))})


func _look_now() -> void:
	var fh := ValleyFirstHour.of(host) if is_instance_valid(host) and host.is_inside_tree() else null
	if fh != null and fh.host != null:
		fh.look_now()


## Is a card with this aim on its way to the screen?
func will_tell(aim: String) -> bool:
	return _pops.any(func(c: Dictionary) -> bool: return String(c.get("aim", "")) == aim)


## A card for whoever has something to tell (StoryScene.tell): {kind, title, body, aim}. They come one after another.
func tell_card(card: Dictionary) -> void:
	_pops.append(card)
	_pop_s = 0.0


## What the pop-up on the screen says, "" while none is up.
func told_text() -> String:
	var tc := _task_card()
	if tc != null and not (tc.call(&"current") as Dictionary).is_empty():
		return String(tc.call(&"current")["paragraph"])
	return String(_choice.get_meta(&"pop")) if _choice != null and _choice.has_meta(&"pop") else ""


## The journal's own card for a task begun, moved on or ended (WorldHudOrchestrator.tell_task); null in a build without it.
func _task_card() -> Object:
	var orch: Object = host.get(&"hud_orchestrator")
	return orch.get(&"task_card") if orch != null and orch.has_method(&"tell_task") else null


## The next one, when nothing else has his eyes or his hands.
func _tick_pop(dt: float) -> void:
	_pop_s += dt
	if _task_card() != null:                                 # it knows by itself when he is free to read
		for t: Dictionary in _pops:
			(host.get(&"hud_orchestrator") as Object).call(&"tell_task", t["title"], t["body"], "" if t["kind"] in [&"done", &"lost"] else t["aim"], t["kind"])
		_pops.clear()
	if _choice != null:
		if _choice.is_told() and _choice.has_meta(&"pop") and _pop_s >= POP_S:
			_close_road_choice()
		return
	if _pops.is_empty() or _pop_s < POP_AFTER_S or ValleyArrival.is_arriving(host) or bool(host.call(&"_is_any_modal_open")) \
			or (host.has_method(&"is_in_fight") and bool(host.call(&"is_in_fight"))) or not (host.get(&"hud_orchestrator") is Node):
		return
	var p: Dictionary = _pops.pop_front()
	_show_card({"title": p["title"], "body": p["body"], "told": WilkinLine.words("go_on"), "told_hint": p["aim"]})
	_choice.set_meta(&"pop", String(p["body"]))
	_pop_s = 0.0
	var orch: Object = host.get(&"hud_orchestrator")
	if orch.has_method(&"play_ui_foley"):
		orch.call(&"play_ui_foley", &"parchment_turn")


func _wire_ui() -> void:
	var orch: Variant = host.get(&"hud_orchestrator")
	if orch == null or not is_instance_valid(orch):
		return
	var sh: Variant = (orch as Object).get(&"screens_host")
	var js: Variant = (sh as Object).get(&"journal_screen") if sh != null and is_instance_valid(sh) else null
	if js != null and is_instance_valid(js) and (_journal_wired == null or _journal_wired.get_ref() != js) and (js as Object).has_signal(&"quest_action_requested"):
		_journal_wired = weakref(js)
		(js as Object).set(&"quest_actions_provider", Callable(self, &"journal_actions"))
		(js as Object).set(&"opening_words", Callable(self, &"way_words"))
		(js as Object).set(&"goal_words", func() -> String:
			var hud: Variant = host.get(&"hud") if is_instance_valid(host) else null
			return String((hud as Object).call(&"goal_text")) if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"goal_text") else "")
		(js as Object).set(&"unlived", Callable(self, &"journal_unlived"))
		(js as Object).set(&"came_on", func() -> int:
			var first := ValleyFirstHour.of(host).start_min if host is LivingValley else -1
			return first / 1440 if first >= 0 else -1)
		(js as Object).set(&"place_known", _journal_knows)
		(js as Object).set(&"places_read", func(slot: int) -> Array[Dictionary]: return SiteReadings.places(host.get(&"session"), slot))
		(js as Object).connect(&"quest_action_requested", _on_journal_action)


## The place where he is, or one whose ground he has seen.
func _journal_knows(sid: int) -> bool:
	var s: Variant = host.get(&"session") if is_instance_valid(host) else null
	var w: Variant = host.get(&"world") if is_instance_valid(host) else null
	if not (s is Object) or sid == int((s as Object).get(&"active_settlement_id")) or not (w is ValleyWorld):
		return true
	for h: Dictionary in (w as ValleyWorld).hamlet_places:
		if int(h["settlement_id"]) == sid:
			return MapKnowledge.of(s).is_revealed(int(host.get(&"local_slot")), (h["pos"] as Vector2).x, (h["pos"] as Vector2).y)
	return false


## True for a step of the guided road that was set aside and never walked: the journal does not call it settled.
func journal_unlived(entry: Dictionary) -> bool:
	return String(entry.get("quest_kind", "")) == LineT.QUEST_KIND and String(entry.get("outcome_note", "")) == String(LineT.data().get("skip_outcome", ""))


## JournalScreen.quest_actions_provider: he may let the boy go while he is still to be found. It pays nothing.
func journal_actions(p_slot: int, entry: Dictionary) -> Array:
	var l := line()
	if l == null or p_slot != slot or not l.is_active(slot) or String(entry.get("quest_id", "")) != LineT.QUEST_PREFIX + WilkinLine.ENTRY \
			or not WilkinLine.taken_up(l.facts(slot)) or l.fact(slot, "sent") > 0:
		return []
	return [{"id": LET_GO, "label": WilkinLine.words("let_it_go")}]


const LET_GO := "orientation:let_go"

func _on_journal_action(p_slot: int, _quest_id: String, action_id: String) -> void:
	if p_slot == slot and action_id == LET_GO and line() != null:
		line().let_go(slot)


## For tools that walk the valley and want nothing said to them: the arrival's card is read, and nothing is asked of him.
func choose(action_id: String) -> bool:
	if action_id == "begin" and line() != null:            # his way to begin is read on the first frames; at once, for a tool
		_road_applied = true
		ValleyFirstHour.of(host).shown_round = true
		return line().begin(slot)
	if action_id != "skip" or line() == null:
		return false
	_way_told = true
	_road_applied = true
	line().wait_for_him(slot)
	_pops.clear()
	_close_road_choice()
	return true


## Has the arrival something to say still: the card of the chosen way to begin.
func has_question() -> bool:
	return line() != null and not is_asking(host) and not way_offer().is_empty()


## The card a journey opens with (ValleyArrival, once he stands before the town). It asks nothing.
func ask_road_choice() -> bool:
	var l := line()
	if l != null:
		_apply_journey_road(l)
	var orch: Variant = host.get(&"hud_orchestrator")
	var offer := way_offer()
	if l == null or offer.is_empty() or is_asking(host) or not (orch is Node) or not is_instance_valid(orch) \
			or bool(host.call(&"_is_any_modal_open")):
		return false
	_show_card(offer)
	return true


## One card to read in the middle of play, with one plaque: the arrival's, and the line's pop-ups.
func _show_card(offer: Dictionary) -> void:
	_choice = RoadChoicePanel.new()
	_choice.configure(offer, float((host.get(&"hud_orchestrator") as Object).get(&"text_scale")))
	var layer := CanvasLayer.new()
	layer.name = "RoadChoiceLayer"
	layer.layer = UiMetricsT.LAYER_WINDOW
	add_child(layer)
	layer.add_child(_choice)
	_choice.chosen.connect(_on_road_choice)
	_choice.open()
	host.call(&"sync_modal_input_state", true)


## True while such a card is on the screen (a modal: LivingValley frees the cursor and holds the hero still).
static func is_asking(valley: Node) -> bool:
	var o := valley.get_node_or_null(NODE_NAME) as ValleyOrientation
	return o != null and o._choice != null and is_instance_valid(o._choice) and not o._choice.is_queued_for_deletion()


## A card to read or a question of the road's stands aside while somebody speaks with him, and comes back after.
func _behind_talk() -> void:
	if not is_asking(host):
		return
	var out_there := host.get_node_or_null(SettlementTalk.NODE_NAME) as SettlementTalk      # (the villages' people too, not only the town's)
	var talk := ValleyTalk.of(host).is_open() or (out_there != null and out_there.is_open())
	if talk:
		_pop_s = 0.0                    # (a pop-up nobody can see does not run down meanwhile)
	var layer := _choice.get_parent() as CanvasLayer
	if layer.visible == talk:
		layer.visible = not talk
		_choice.set_process_input(not talk)


func _on_road_choice(_id: String) -> void:
	if not _choice.has_meta(&"pop"):
		_way_told = true
	_close_road_choice()


func _close_road_choice() -> void:
	if _choice == null or not is_instance_valid(_choice):
		return
	_choice.get_parent().queue_free()
	_choice = null
	host.call(&"sync_modal_input_state", true)


func _toast(msg: String) -> void:
	var hud: Variant = host.get(&"hud")
	if msg.strip_edges() != "" and hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", msg, 5.0)


## Ser Aldric teaches with his own practice arms: a pupil who owns no blade, bow or staff is lent one for the lesson and
## hands it back when it is done (owner, 2026-12-21: nobody is given a weapon that is not theirs).
func _yard_arms(lend: bool) -> void:
	var vg: Variant = host.get(&"valley_gear")
	if vg is ValleyGear and is_instance_valid(vg):
		if lend:
			(vg as ValleyGear).lend_practice_arms(ScreenWords.w("valley.orientation.ser_aldric"),
				"throw" if line() != null and line().needs(slot, "yard").has("throw") else "staff")
		else:
			(vg as ValleyGear).return_loans()


func _on_line_finished(p_slot: int, _how: String) -> void:
	if p_slot == slot:
		_hurt = false
