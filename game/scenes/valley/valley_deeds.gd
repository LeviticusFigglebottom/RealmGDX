class_name ValleyDeeds
extends RefCounted
## Deeds in the valley (WS5; docs/slice/ws5-deeds/README.md): the inn's deed path (scenes/inn/inn_bubble.gd `_deed`)
## ported to Belorgard. One act of the player becomes
##   1. a Deed in Belorgard's PersonStore (ValleyPeople): witnesses by sight line (CrimeWitness), memories, the
##      canonical judgement (DeedJudge), rumours at the Flagon and the nightly mingling, the watch's arrest goal;
##   2. for the M4 signature deeds, the Chronicle deed (ValleySession.perform_deed with no time skip): prices, the
##      map, the granary's condition and the Situations behind the quests.
## Time is the Chronicle's: `sync()` brings the people up to the Chronicle tick (called from ValleySession.sync_all,
## so sleeping, travel and the live clock all carry it). Per player slot; no player singletons.
##
## The scene glue (interaction cards, combat hooks, observers from the drawn residents) is ValleyDeedsPresenter.

signal deed_recorded(rec: Dictionary)
signal caption(text: String, kind: String)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const People := preload("res://people/valley_people.gd")
const LandOf := preload("res://world/region/land_of.gd")
const _JourneyKnobs := preload("res://core/journey_knobs.gd")
const Witness := preload("res://people/crime_witness.gd")
const Judge := preload("res://people/deed_judge.gd")
const E := preload("res://people/people_enums.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const Barks := preload("res://dialogue/bark_director.gd")
const Story := preload("res://people/town_story.gd")
const Talk := preload("res://dialogue/town_talk.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")
const Damage := preload("res://world/structures/fire_damage_pass.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")

## The crag camp's leader (valley_combat_encounters.gd `bandit_cleaver`, "Ironhand Cleaver"): killing him is the M4
## "kill the bandit captain" deed.
const CAPTAIN_KEY := "bandit_cleaver"
const BANDIT_KEYS := ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman"]
const WATCH_CAPTAIN_KEY := "torwald_reed"
## world/grammar/valley_site_plan.gd: _structure("granary", "granary", Vector2(24.25, -19.75), 3, 13, ...)
const GRANARY_SEED := 13
const GRANARY_POS := Vector3(24.25, 0.0, -19.75)
const NOTICE_BOARD_POS := Vector3(6.5, 0.0, -22.5)
## How far back the people catch up when the Chronicle jumped far ahead (a long travel): older days are skipped.
const MAX_CATCHUP_DAYS := 10
const THEFT_COIN := 4
const THEFT_MAX_COIN := 20
const THEFT_SHARE := 8                  # a grab from the till takes 1/THEFT_SHARE of what the keeper holds
## The fantasy theme's money word, for a const context (the codex reads it). Text says a sum through
## VoiceWords.money(n), which reads the active theme's lexicon (docs/cloud/x/VOICE.md).
const COIN_WORD := "coppers"

## The ValleySession, held weakly (the session owns this object; a strong ref back would be a leaked cycle).
var session: Object:
	get:
		return _session_ref.get_ref() if _session_ref != null else null
	set(v):
		_session_ref = weakref(v) if v != null else null
var _session_ref: WeakRef = null
var store: Object = null                # PersonStore (ValleyPeople)
var dialogue: Object = null             # DialogueService on `store`
var barks: Object = null                # BarkDirector on `store`
var slots: Dictionary = {}              # player_slot -> Person id in `store`
var log: Array = []                     # every deed recorded here (tests, captions, the journal)
var store_seed := 0
var _granary_cache: Dictionary = {}     # damage state -> result
var _purse_base: Dictionary = {}        # player_slot -> the purse (cp) last written into the player's Person wealth
var _recent_barks: Dictionary = {}     # slot -> the last town barks said in its hearing (presentation, not saved)
var _purse_store := 0                   # instance id of the store `_purse_base` belongs to (a load or a rebuild resets it)


func _init(p_session: Object = null) -> void:
	var zzt := Time.get_ticks_usec()
	session = p_session


func chronicle_tick() -> int:
	var zzt := Time.get_ticks_usec()
	return _tick_now()


## The Chronicle applies a deed at its next open minute. That is one minute on, unless time was last passed to a minute between
## two hours (a wait, a trip, a shift): then it lies that far ahead, and a run to the next minute did nothing: the deed waited
## for the hour, its consequences were noted as none and the stalls kept their price (cloud W, 2026-12-23). So: minute by
## minute until the world moves, an hour at most. Returns the minutes it took.
func take_in_deed() -> int:
	var zzt := Time.get_ticks_usec()
	var t0 := _tick_now()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_in_deed:83")
	for m in range(1, 61):
		session.chronicle.call(&"run_to_tick", t0 + m)
		if _tick_now() != t0:
			return m
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_in_deed:87")
	return 0


func _tick_now() -> int:
	var zzt := Time.get_ticks_usec()
	if not is_instance_valid(session) or not is_instance_valid(session.get(&"chronicle")):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _tick_now:93")
	return int(session.chronicle.call(&"get_tick"))


## Builds the people on first use, at the Chronicle's tick.
func ensure() -> Object:
	var zzt := Time.get_ticks_usec()
	if is_instance_valid(store):
		return store
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:100")
	store_seed = int(session.get(&"world_seed")) if is_instance_valid(session) else 1
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:101")
	store = People.build(store_seed * 7919 + 0x7A11, chronicle_tick(), _JourneyKnobs.overrides_of(session))   # the journey's knobs (c-config)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:102")
	dialogue = Svc.new(store)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:103")
	dialogue.coin_word = VoiceWords.unit(2)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:104")
	dialogue.price_board_fn = Callable(self, &"dialogue_prices")   # lane M: the Prices topic reads the live board
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:105")
	dialogue.reasons_fn = Callable(self, &"dialogue_reasons")    # cloud U: why the carts have stopped
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:106")
	dialogue.feast_fn = func() -> Dictionary: return TownFeast.at(session)      # cloud PR: a feast kept or looked forward to
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:107")
	dialogue.fates_fn = func() -> Array: return TownFates.of(session) + TownFalls.of(session)           # cloud PR: thrones, realms and towns still remembered
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:108")
	dialogue.weather_fn = func() -> String:
		var ws: Variant = session.get(&"weather_sim") if session != null else null
		return String((ws as Object).call(&"get_snapshot").get("weather_state", "")) if ws is Object and ws != null else ""
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:111")
	dialogue.witness_fn = Callable(self, &"talk_witnesses")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:112")
	dialogue.stake_fn = Callable(self, &"talk_stake")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:113")
	dialogue.silence_fn = Callable(self, &"silence_answered")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:114")
	barks = Barks.new(store)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:115")
	barks.memory_of = func(pid: int) -> Object: return dialogue.memory(pid) if dialogue != null else null   # no bark twice a day
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:116")
	_tell_land()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:117")
	_news_cursor = int(session.chronicle.call(&"event_count")) if session != null and session.get(&"chronicle") != null else 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:118")
	update_town_pressure()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:119")
	store.town_mood = int(store.town_pressure) * 10   # a journey that starts mid-crisis opens on a town already feeling it
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd ensure:120")
	return store


## What the town's people call the land round them (LandOf).
func _tell_land() -> void:
	var zzt := Time.get_ticks_usec()
	store.land = LandOf.here(session) if session is ValleySession else ""


## The Prices topic's board: the active settlement's Chronicle prices and its neighbours (ValleyEconomyNews).
func dialogue_prices() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = session
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd dialogue_prices:131")
	if s == null or not (s is ValleySession) or s.get(&"chronicle") == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd dialogue_prices:133")
	return ValleyEconomyNews.new(s as ValleySession).dialogue_prices()


## What troubles the town the slot stands in, and why (TownReasons, from the Chronicle's own causes).
func dialogue_reasons(teller: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var s: Object = session
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd dialogue_reasons:139")
	if s == null or not is_instance_valid(s.get(&"chronicle")):
		return []
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd dialogue_reasons:141")
	var out := TownReasons.rows(s.get(&"chronicle"), int(s.get(&"active_settlement_id")), teller)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd dialogue_reasons:142")
	var war := ValleyService.war_word_of(s)          # the war at the door comes before the town's own troubles
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd dialogue_reasons:143")
	if war != "":
		out.push_front({"event": 0, "kind": "war_near", "cause": 0, "root": 0, "text": war})
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd dialogue_reasons:145")
	return out


## The player's Person in Belorgard's store for `slot` (joined on first use).
func join_slot(slot: int, display_name: String = "", look_phrase: String = "") -> int:
	var zzt := Time.get_ticks_usec()
	ensure()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd join_slot:151")
	if slots.has(slot):
		return int(slots[slot])
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd join_slot:153")
	var nm := display_name if display_name != "" else ScreenWords.w("valley.deeds.the_stranger")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd join_slot:154")
	var pid: int = store.player_join(slot, nm, {"location": store.venue, "look_phrase": look_phrase if look_phrase != "" else ScreenWords.w("valley.deeds.a_dusty_traveller")})
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd join_slot:155")
	store.advance_ticks(0)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd join_slot:156")
	slots[slot] = pid
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd join_slot:157")
	reconcile_purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd join_slot:158")
	return pid


func person_of(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(slots.get(slot, 0))


func person_by_key(key: String) -> int:
	var zzt := Time.get_ticks_usec()
	ensure()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd person_by_key:167")
	return int(store.person_by_key(StringName(key)))


## Brings the people up to the Chronicle tick (hourly passes, the 03:00 reports and mingling).
func sync() -> void:
	var zzt := Time.get_ticks_usec()
	if store == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd sync:174")
	var target := chronicle_tick()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd sync:175")
	if target + 60 < int(store.tick):
		# The Chronicle went back (a save was loaded): Belorgard's people start again from that day.
		store = null
		slots.clear()
		_granary_cache.clear()
		ensure()
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd sync:182")
	if target <= int(store.tick):
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd sync:184")
	_tell_land()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd sync:185")
	update_town_pressure()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd sync:186")
	live_on(target / 1440)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd sync:187")
	var floor_tick := target - MAX_CATCHUP_DAYS * 1440
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd sync:188")
	if int(store.tick) < floor_tick:
		store.advance_ticks(0)
		store.set_tick(floor_tick)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd sync:191")
	var from_tick := int(store.tick)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd sync:192")
	store.advance_to(target)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd sync:193")
	take_town_news(from_tick, target)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd sync:194")
	for sl: int in slots:
		reconcile_purse(sl)


# ------------------------------------------------------------------ births and deaths (TownLives, docs/cloud/x/lives.md)

## The town's own lives begin on the first day it is walked, with the people who have posts then (ResidentScheduleTable
## rows). A save from before them begins on the day it is loaded.
func begin_lives(table_people: Array) -> void:
	var zzt := Time.get_ticks_usec()
	ensure()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd begin_lives:204")
	if (store.lives as Dictionary).is_empty():
		store.lives = TownLives.begin(chronicle_tick() / 1440, store_seed, TownLives.rows_of(table_people))
		for key: String in store.lives["born"]:
			var id := int(store.person_by_key(StringName(key)))
			if id != 0:
				store.persons[id].birth_tick = int(store.lives["born"][key]) * 1440


## Lives the days up to `day`: who dies, who is born, whose post is taken (every sync: the clock, a night, a trip).
func live_on(day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = store.lives
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd live_on:215")
	if st.is_empty() or day <= int(st["day"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd live_on:217")
	var filled := TownLives.advance(st, store, lives_ctx(), day)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd live_on:218")
	var rw: Variant = session.get(&"realm_watch") if is_instance_valid(session) else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd live_on:219")
	for key: String in filled:
		if rw is RealmWatch and String((rw as RealmWatch).absent_keys.get(key, "")) == "fell":
			(rw as RealmWatch).absent_keys.erase(key)      # somebody else has the post now
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd live_on:222")
	name_councillors()


## What the Chronicle says of the town today, for TownLives: its head count, its food, its sickness; and who may not be
## taken now.
func lives_ctx() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ctx := {"seed": store_seed, "spared": Callable(self, &"spared_now"), "fell": {}}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd lives_ctx:229")
	var home := AwayTown.home_of(session)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd lives_ctx:230")
	if is_instance_valid(session) and session.get(&"chronicle") != null and (session.chronicle as Object).has_method(&"get_settlements"):
		for s_v: Variant in session.chronicle.call(&"get_settlements"):
			var row: Dictionary = s_v
			if home == 0 or int(row.get("id", 0)) == home:
				ctx["pop"] = int(row.get("population", 90))
				ctx["food_pm"] = int(float(row.get("food_security", 0.6)) * 1000.0)
				ctx["plague"] = bool(row.get("plague", false))
				break
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd lives_ctx:238")
	var rw: Variant = session.get(&"realm_watch") if is_instance_valid(session) else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd lives_ctx:239")
	if rw is RealmWatch:
		for key: Variant in (rw as RealmWatch).absent_keys:
			if String((rw as RealmWatch).absent_keys[key]) == "fell":
				ctx["fell"][String(key)] = "war"
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd lives_ctx:243")
	for key: String in (store.lives["base"] as Dictionary):       # and whoever died by a blade since
		var id := int(store.person_by_key(StringName(key)))
		if id != 0 and (int(store.persons[id].flags) & E.P_ALIVE) == 0 and not ctx["fell"].has(key):
			ctx["fell"][key] = "blade"
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd lives_ctx:247")
	return ctx


## Whom the town may not lose today: the captain while the crag stands, a guard with a warrant in hand, whoever marches
## with the levy, whoever a player's open work or promise names.
func spared_now() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd spared_now:254")
	if captain_alive():
		out[WATCH_CAPTAIN_KEY] = true
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd spared_now:256")
	for g: int in store.goals:
		out[String(store.extra[g].get("key", ""))] = true
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd spared_now:258")
	if not is_instance_valid(session):
		return out
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd spared_now:260")
	var rw: Variant = session.get(&"realm_watch")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd spared_now:261")
	if rw is RealmWatch:
		for key: Variant in (rw as RealmWatch).absent_keys:
			out[String(key)] = true
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd spared_now:264")
	var log_v: Variant = session.get(&"quest_log")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd spared_now:265")
	var dungeons := SiteDungeonSave.of(session)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd spared_now:266")
	var said := ""
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd spared_now:267")
	for sl: int in slots:
		if log_v is Object and log_v != null and bool((log_v as Object).call(&"has_slot", sl)):
			var accepted: Dictionary = ((log_v as Object).call(&"ensure_slot", sl) as Dictionary)["accepted"]
			for q: Dictionary in accepted.values():
				if String(q.get("status", "")) == "active":
					said += "%s %s %s " % [q.get("giver_name", ""), q.get("title", ""), q.get("objective", "")]
		if dungeons != null:
			for p: Dictionary in SiteLootBook.promises(dungeons, sl).values():
				if String(p.get("state", "")) == "open":
					out[String(p.get("owner", ""))] = true
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd spared_now:277")
	for key: String in store.lives.get("base", {}):
		var first := String(TownLives.holder(store.lives, key)["first"])
		if first != "" and first in said:
			out[key] = true
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd spared_now:281")
	return out


## The town's own guilds are kept by its people: a councillor's seat goes with the post.
func name_councillors() -> void:
	var zzt := Time.get_ticks_usec()
	var pr: Variant = session.get(&"progression") if is_instance_valid(session) else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd name_councillors:287")
	var fl: Variant = (pr as Object).get(&"faction_ledger") if pr is Object and pr != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd name_councillors:288")
	if fl == null or store == null or (store.lives as Dictionary).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd name_councillors:290")
	var posts: Dictionary = store.lives["posts"]
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd name_councillors:291")
	for key: String in posts:
		var h: Dictionary = posts[key]
		for f: Dictionary in ((fl as Object).get(&"factions") as Dictionary).values():
			for c: Dictionary in f.get("councillors", []):
				if String(c.get("name", "")) in (h["was"] as Array):
					c["name"] = String(h["name"])


## Town news (docs/WORLD_VITALITY.md section P2, the walked valley's soak): what the Chronicle records in Belorgard
## (any kind but deeds, secrets and the player's own comings and goings) and its realm's weightier news (importance
## NEWS_REALM_FLOOR or more) reaches the people as facts, heard second-hand (hops 1) by one or two residents, and the
## nightly mingling and the tables spread it. Without it a town nobody acts in heard nothing new after its first night:
## the soak's quiet Belorgard held one fact all year. At most NEWS_PER_DAY a day, the weightiest first; the facts are
## held lightly (NEWS_SALIENCE) so they never push a deed out of a full memory first. Living models only
## (politics.model or economy.model = living, what New Journey makes): classic journeys keep their old talk.
const NEWS_PER_DAY := 2
const NEWS_REALM_FLOOR := 0.3
const NEWS_SALIENCE := 100
const NEWS_CONFIDENCE := 190
const NEWS_SKIP: Array[StringName] = [&"Deed", &"PlayerJoined", &"PlayerLeft", &"DebugNudge", &"SituationOpened", &"SituationClosed"]   # a situation is told as one (rumour.situation), not as an event
## A shock that struck the world by itself says which (chronicle InjectorKind -> the talk's subkind).
const SHOCKS := {3: &"monster_migration", 4: &"prophet"}
var _news_cursor := 0          # the Chronicle's event count already read (runtime: a load starts from its own count)
var _news_day := -1
var _news_today := 0


## Whether this journey's Chronicle lives. It says so itself (New Journey hands the living models to the Chronicle alone,
## so the session's own rules never named them, and no news reached anybody); the rules speak for a library without the word.
func _living() -> bool:
	var zzt := Time.get_ticks_usec()
	var ch: Variant = session.get(&"chronicle") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _living:322")
	if ch is Object and is_instance_valid(ch) and (ch as Object).has_method(&"is_living"):
		return bool((ch as Object).call(&"is_living"))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _living:324")
	var ov := _JourneyKnobs.overrides_of(session)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _living:325")
	return String(ov.get("politics.model", "")) == "living" or String(ov.get("economy.model", "")) == "living"


## Takes the Chronicle's news with a tick in (from_tick, to_tick] into the people's store. Returns how many facts.
func take_town_news(from_tick: int, to_tick: int) -> int:
	var zzt := Time.get_ticks_usec()
	if store == null or session == null or session.get(&"chronicle") == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:332")
	var ch: Object = session.chronicle
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:333")
	var living := _living()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:334")
	if not living and not ValleyHamlet.any_founded(ch):       # lane DG: a place the player founded is talked of in every journey
		return 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:336")
	var total := int(ch.call(&"event_count"))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:337")
	if total <= _news_cursor:
		_news_cursor = mini(_news_cursor, total)
		return 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:340")
	var evs: Array = ch.call(&"events_since", _news_cursor, 0.0, false)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:341")
	_news_cursor = total
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:342")
	var sid := int(session.get(&"active_settlement_id"))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:343")
	var owner := 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:344")
	for s_v: Variant in ch.call(&"get_settlements"):
		if s_v is Dictionary and int((s_v as Dictionary).get("id", 0)) == sid:
			owner = int((s_v as Dictionary).get("owner", 0))
			break
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:348")
	var picked: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:349")
	for ev_v: Variant in evs:
		if not (ev_v is Dictionary):
			continue
		var ev: Dictionary = ev_v
		var t := int(ev.get("tick", 0))
		var k := int(ev.get("kind", 0))
		if t <= from_tick or t > to_tick or bool(ev.get("secret", false)) or k <= 0 or k >= E.EVENT_KINDS.size() or E.EVENT_KINDS[k] in NEWS_SKIP \
				or (E.EVENT_KINDS[k] == &"InjectorStarted" and not SHOCKS.has(int(ev.get("subkind", 0)))):   # a shock nobody has words for is not told
			continue
		if dialogue != null and dialogue.grammar != null and not bool(dialogue.grammar.names_kind("rumour.body", "event.%s" % E.EVENT_KINDS[k])) \
				and (PeopleTies.news_words(String(ev.get("text", ""))) == "" or E.EVENT_KINDS[k] == &"InjectorStarted"):
			continue                                  # nobody has words for it
		if E.EVENT_KINDS[k] == &"Feast" and TownWorld.is_hungry(TownWorld.JK.overrides_of(session)):
			continue                                  # kept behind barred doors there (TownFeast): nobody danced
		var here := int(ev.get("place", 0)) == sid or int(ev.get("home", 0)) == sid
		var founded := ValleyHamlet.founded_row(ch, int(ev.get("place", 0))) if k >= ValleyHamlet.EK_FOUNDED_PLACE else {}   # lane DG: the player's place next door is the town's talk
		if founded.is_empty() and not living:
			continue
		if founded.is_empty() and not here and (owner == 0 or not (owner in (ev.get("realms", []) as Array)) or float(ev.get("importance", 0.0)) < NEWS_REALM_FLOOR):
			continue
		picked.append({"ev": ev, "here": here, "founded": founded, "w": float(ev.get("importance", 0.0)) + (1.0 if here or not founded.is_empty() else 0.0)})
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:370")
	if picked.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:372")
	picked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if absf(float(a.w) - float(b.w)) > 1e-9:
			return float(a.w) > float(b.w)
		return int(a.ev.get("id", 0)) < int(b.ev.get("id", 0)))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:376")
	var hearers: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:377")
	var ids: Array = store.persons.keys()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:378")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:379")
	for id: int in ids:
		var f := int(store.persons[id].flags)
		if (f & E.P_ALIVE) != 0 and (f & (E.P_PLAYER | E.P_OUTLAW | E.P_CAPTIVE)) == 0 and not store.is_visitor(id):
			hearers.append(id)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:383")
	if hearers.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:385")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:386")
	for p: Dictionary in picked:
		var day := int(p.ev.get("tick", 0)) / 1440
		if day != _news_day:
			_news_day = day
			_news_today = 0
		if _news_today >= NEWS_PER_DAY:
			continue
		_news_today += 1
		var ev: Dictionary = p.ev
		var cid := int(ev.get("id", 0))
		var mag := clampi(int(float(ev.get("importance", 0.3)) * float(E.FX_ONE)), E.FX_ONE / 10, E.FX_ONE * 2)
		var at := int(store.settlement_id) if bool(p.here) else 0
		if not (p.founded as Dictionary).is_empty():
			at = ValleyHamlet.store_place(store, int(ev.get("place", 0)), String((p.founded as Dictionary)["name"]))
		var id: int = store.emit_event(E.EVENT_KINDS[int(ev.kind)], [], at, mag,
			SHOCKS.get(int(ev.get("subkind", 0)), &"chronicle") if E.EVENT_KINDS[int(ev.kind)] == &"InjectorStarted" else &"chronicle", [0, 0], [cid, 0], 0, E.O_CHRONICLE, 0, int(ev.get("tick", 0)))
		var told := PeopleTies.news_words(String(ev.get("text", "")))
		if told != "" and E.EVENT_KINDS[int(ev.kind)] != &"InjectorStarted":   # cloud MQ (G027): the town says what happened, with its names, not "something bad"
			store.names[id] = {"name": "someone", "first": "someone", "news": told}
		var who: Array = [hearers[posmod(cid, hearers.size())]]
		if bool(p.here) and hearers.size() > 1:
			who.append(hearers[posmod(cid / 7 + 1, hearers.size())])
		for h: int in who:
			store.add_info(h, id, 1, NEWS_CONFIDENCE, 0, 0, NEWS_SALIENCE)
		n += 1
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd take_town_news:411")
	return n


## Sets the people's town pressure from the Chronicle's own settlement (docs/VISION.md section 2.1): a siege, famine,
## fire, ruins, war or unrest there pulls every mood in Belorgard down, plenty lifts it a little (TownPressure).
## Returns the TownPressure result, or {} with no Chronicle.
static var planted_mute_fire := false          # tests only (test_w_watch_comes)
const GRANARY_FIRE_MIN := 180          # so long it burns; then TownStory goes on by itself: "The fire's out", later "Since the fire ..."


## Is the granary of `sid` on fire?
func granary_fire(sid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if planted_mute_fire or not is_instance_valid(session) or not (session as Object).has_method(&"get_structure_state"):
		return false
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_fire:425")
	var ss: Dictionary = session.get_structure_state(sid)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_fire:426")
	var at := int(ss.get("burn_tick", -1))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_fire:427")
	return bool(ss.get("granary_burned", false)) and at >= 0 and chronicle_tick() - at < GRANARY_FIRE_MIN


func update_town_pressure() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not is_instance_valid(store) or not is_instance_valid(session) or not is_instance_valid(session.get(&"chronicle")) \
			or not (session.chronicle as Object).has_method(&"get_settlements"):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:434")
	if not (session.chronicle as Object).has_method(&"get_settlements"):
		return {}   # a stand-in Chronicle (tests, tools) without the settlement view
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:436")
	var sid_v: Variant = session.get(&"active_settlement_id")   # null on a session without one (int(null) errors)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:437")
	var sid := int(sid_v) if sid_v != null else 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:438")
	var row := {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:439")
	for s_v: Variant in session.chronicle.call(&"get_settlements"):
		if s_v is Dictionary and (sid == 0 or int((s_v as Dictionary).get("id", 0)) == sid):
			row = s_v
			break
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:443")
	if row.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:445")
	TownWorld.refresh(store, session, row)   # cloud PR: the people speak of the realm, laws and dangers they really live under
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:446")
	row = ValleySiegeLook.row_for(session, row)   # lane N item 26: the walked town's siege (a forced one too) is felt
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:447")
	var at_war := false
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:448")
	var owner := int(row.get("owner", 0))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:449")
	if owner != 0:
		at_war = (session.chronicle as Object).has_method(&"get_realm_policy") and int((session.chronicle.call(&"get_realm_policy", owner) as Dictionary).get("wars", 0)) > 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:451")
	var vr := VillainRoll.of(session)   # cloud Y villains: a tyrant holding the town is felt in every mood
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:452")
	if vr != null and vr.fear_of(sid) > 0.0:
		row = row.duplicate()
		row["tyrant_fear"] = vr.fear_of(sid)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:455")
	var se := StoryEngine.of(session)   # cloud MQ stories: what the great stories' endings left in the town's mood
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:456")
	if se != null and se.mood != 0:
		row = row.duplicate()
		row["story_mood"] = se.mood
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:459")
	if granary_fire(sid):      # the Chronicle's own fires are flagged in its row; one set to the granary took its grain and was no word to anybody
		row = row.duplicate()
		row["fire"] = true
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:462")
	if bread_short(int(row.get("id", sid))):
		row = row.duplicate()
		row["bread_short"] = true
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:465")
	var tp := TownPressure.from_settlement(row, at_war)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:466")
	store.town_pressure = int(tp.value)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:467")
	store.season_shift = session.weather_sim.season_shift_days() if session.weather_sim != null else 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:468")
	store.season_fixed = session.weather_sim.season_fixed() if session.weather_sim != null else ""
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:469")
	store.town_reasons = ValleySiegeLook.reasons_for(session, (tp.reasons as Array).duplicate())   # + siege_shut: keepers in
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:470")
	_update_town_story(int(row.get("id", sid)), row, at_war, tp)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd update_town_pressure:471")
	return tp


## Is bread short here, or does the notice board say that people go hungry: a shortage or a famine open in the town, grain
## scarce or dear at its market, or a shortage among the board's notices (a neighbour's too)? Nobody praises the harvest then.
func bread_short(sid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var ch := session.chronicle as Object
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bread_short:478")
	if ch.has_method(&"get_active_situations"):
		for q: Dictionary in ch.call(&"get_active_situations", sid):
			if String(q.get("kind_token", str(q.get("kind", "")))) in ["shortage", "famine"]:
				return true
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bread_short:482")
	if ch.has_method(&"get_settlement_prices"):
		for g: Dictionary in (ch.call(&"get_settlement_prices", sid) as Dictionary).get("goods", []):
			if String(g.get("theme_id", "")) == "grain" and String(g.get("band", "")) in ["scarce", "dear"]:
				return true
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bread_short:486")
	var board := session.get(&"quest_board") as ValleyQuestBoard
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bread_short:487")
	return board != null and board.shows_hunger()


## What the talk and the songs of a town under realm `owner` name: {realm, ruler, enemy (while at war)}.
func realm_names(owner: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var names := {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd realm_names:493")
	if owner != 0 and session.chronicle.has_method(&"get_realms"):
		var by_id := {}
		for r_v: Variant in session.chronicle.call(&"get_realms"):
			if r_v is Dictionary:
				by_id[int((r_v as Dictionary).get("id", 0))] = r_v
		var realm: Dictionary = by_id.get(owner, {})
		if not realm.is_empty():
			names["realm"] = String(realm.get("name", ""))
			names["ruler"] = String(realm.get("leader_name", ""))
			for e_v: Variant in realm.get("at_war_with", []):
				var foe: Dictionary = by_id.get(int(e_v), {})
				if not foe.is_empty() and String(foe.get("name", "")) != "":
					names["enemy"] = String(foe.get("name", ""))
					break
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd realm_names:507")
	return names


## The town's story (TownStory: each matter's stage) and the Chronicle names its talk uses (TownTalk): the
## settlement, its realm and ruler, the realm it is at war with, the building a fire took. A player slot that is
## not in this settlement while a hard matter is here is remembered as having left (a town it leaves is noted too).
func _update_town_story(sid: int, row: Dictionary, at_war: bool, tp: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = store.town_story
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _update_town_story:515")
	var old := int(st.get("sid", 0))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _update_town_story:516")
	if old != 0 and old != sid:
		Story.note_left(st, old, _players_away_from(old))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _update_town_story:518")
	var began: Array = Story.step(st, sid, tp.reasons, TownPressure.looming(row, at_war), int(store.tick), _players_away_from(sid))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _update_town_story:519")
	var names := {"settlement": String(row.get("name", ""))}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _update_town_story:520")
	names.merge(realm_names(int(row.get("owner", 0))))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _update_town_story:521")
	var ss: Dictionary = session.get_structure_state(sid) if session.has_method(&"get_structure_state") else {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _update_town_story:522")
	if bool(ss.get("granary_burned", false)):
		var gp: Dictionary = store.places.get(int(store.place_by_key(&"granary")), {})
		if not gp.is_empty():
			names["building"] = String(gp.get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _update_town_story:526")
	store.town_names = names
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _update_town_story:527")
	for i in mini(began.size(), MAX_TOWN_NOTICES):
		_post_town_notice(String(began[i][0]), String(began[i][1]))


## The notice board posts a turn in the town's troubles (TownTalk town.notice.*), as the realm's heralds do.
const MAX_TOWN_NOTICES := 2
const REPOST_DAYS := 7


func _post_town_notice(reason: String, stage: String) -> void:
	var zzt := Time.get_ticks_usec()
	var bd: Variant = session.get(&"quest_board")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:538")
	if not (bd is Object) or bd == null or dialogue == null:
		return
	# a matter that flickers back (plenty around its line, unrest at its edge) is posted once a week at most
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:541")
	var now := int(store.tick)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:542")
	var posted: Dictionary = store.town_story.get("posted", {})
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:543")
	var pk := "%s:%s" % [reason, stage]
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:544")
	if posted.has(pk) and now - int(posted[pk]) < REPOST_DAYS * Story.DAY:
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:546")
	var n: Dictionary = Talk.notice(store, dialogue.grammar, reason, stage, now ^ reason.hash())
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:547")
	if n.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:549")
	posted[pk] = now
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:550")
	store.town_story["posted"] = posted
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:551")
	var procs: Array = (bd as Object).get(&"proclamations")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:552")
	procs.push_front({"quest_id": "town:%s:%s:%d" % [reason, stage, now], "kind": "town", "source": "town",
		"title": String(n.title), "text": String(n.text), "tick": now, "date": _ChronicleFormat.format_calendar_tick(now),
		"settlement_id": int(session.active_settlement_id), "reason": reason, "stage": stage})
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:555")
	var cap := int(ValleyQuestBoard.MAX_PROCLAMATIONS)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _post_town_notice:556")
	if procs.size() > cap:
		procs.resize(cap)


## Player Persons whose slot is not in settlement `sid` now.
func _players_away_from(sid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _players_away_from:563")
	var locs: Dictionary = session.get(&"slot_locations") if session.get(&"slot_locations") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _players_away_from:564")
	for sl: int in slots:
		if locs.has(sl) and int(locs[sl]) != sid:
			out.append(int(slots[sl]))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _players_away_from:567")
	return out


## How often a passer-by's bark is about the town rather than their work: a trouble here, one coming, easing or
## over, and a quiet town (its own small talk).
const TOWN_BARK_CHANCE := {"here": 0.6, "coming": 0.45, "easing": 0.4, "over": 0.25, "": 0.15}


## A passer-by's bark about the town (AmbientBarkGate captions; ValleyResidents.town_line_fn): "" when this one talks
## of their work instead (TOWN_BARK_CHANCE) or has no line short enough. `key` is the resident's key; a drawn resident
## with no Person in Belorgard's store says nothing here.
func town_bark(slot: int, key: String, max_chars: int = 40) -> String:
	var zzt := Time.get_ticks_usec()
	return String(town_bark_line(slot, key, max_chars).get("text", ""))


## town_bark with what was said: {text, symbol, reason, stage, deed} or {}.
## No bark is said to the slot's player twice in a game day (the session's LineMemory, pool "town"; without one, while
## it is among the slot's last RECENT_BARKS town barks). A passer-by with nothing new to say says nothing.
const RECENT_BARKS := 16


func town_bark_line(slot: int, key: String, max_chars: int = 40) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if store == null or max_chars < 8:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:591")
	var speaker := int(store.person_by_key(StringName(key)))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:592")
	if speaker == 0 or (int(store.persons[speaker].flags) & E.P_ALIVE) == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:594")
	var ms: Array = Story.live_matters(store.town_story, int(store.tick))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:595")
	var top := String((ms[0] as Dictionary).stage) if not ms.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:596")
	var roll := RealmRng.draw_f01(store_seed, speaker, RealmRng.STREAM_CNT_TEXT, int(store.tick), 0x70)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:597")
	if roll >= float(TOWN_BARK_CHANCE.get(top, 0.15)):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:599")
	var pid := person_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:600")
	var mem: Object = dialogue.memory(pid) if dialogue != null and pid != 0 else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:601")
	if mem != null:
		mem.set_day(int(store.day_of(store.tick)))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:603")
	var recent: Array = _recent_barks.get(slot, [])
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:604")
	var heard := LineMemory.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:605")
	for k in 4:
		var tl: Dictionary = Talk.line(store, dialogue.grammar, speaker, pid, "bark", int(store.tick) * 7919 + speaker + k * 104729, mem, {}, max_chars)
		var text := String(tl.get("text", ""))
		if text == "" or text in recent:
			continue
		if heard != null:
			var lkey := LineMemory.key_of("town", text)
			if heard.heard_today(slot, lkey):
				continue
			heard.hear(slot, lkey)
		recent.append(text)
		if recent.size() > RECENT_BARKS:
			recent.pop_front()
		_recent_barks[slot] = recent
		return tl
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_bark_line:620")
	return {}


## A line about the town's troubles from the Person `speaker` to `slot`'s player (TownTalk; purpose "bark",
## "greet", "talk", "prices" or "notice"). Uses the slot's DialogueMemory so a line is not said again soon.
## {} when there is nothing to say for that purpose.
func town_line(slot: int, speaker: int, purpose: String, salt: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if store == null or speaker == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_line:629")
	var pid := person_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_line:630")
	var mem: Object = dialogue.memory(pid) if dialogue != null and pid != 0 else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_line:631")
	if mem != null:
		mem.set_day(int(store.day_of(store.tick)))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_line:633")
	var seed := int(store.tick) * 7919 + speaker * 31 + salt + purpose.hash()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd town_line:634")
	return Talk.line(store, dialogue.grammar if dialogue != null else null, speaker, pid, purpose, seed, mem)


## Advances the Chronicle `days` days and syncs every surface (prices, quests, map, the people). The headless stand-in
## for sleeping until ws4's live clock drives Chronicle ticks.
func advance_days(days: int) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null or days <= 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd advance_days:642")
	session.chronicle.call(&"advance_days", days)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd advance_days:643")
	session.sync_all()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd advance_days:644")
	sync()


## Follows a clock that moves the Chronicle without sync_all (ws4's LivingClock): its `chronicle_advanced(from, to,
## days)` brings the people up to the tick, its `day_rolled(start, days)` settles the notice board. Duck-typed: any
## node with those signals.
func bind_clock(clock: Object) -> void:
	var zzt := Time.get_ticks_usec()
	if clock == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bind_clock:653")
	if clock.has_signal(&"chronicle_advanced") and not clock.is_connected(&"chronicle_advanced", _on_clock_advanced):
		clock.connect(&"chronicle_advanced", _on_clock_advanced)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bind_clock:655")
	if clock.has_signal(&"day_rolled") and not clock.is_connected(&"day_rolled", _on_clock_day):
		clock.connect(&"day_rolled", _on_clock_day)


func _on_clock_advanced(_from_tick: int, _to_tick: int, _days: int) -> void:
	var zzt := Time.get_ticks_usec()
	sync()


func _on_clock_day(_day_start: int, _days: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _on_clock_day:665")
	if s != null and s.get(&"quest_board") != null:
		s.quest_board.on_sync({})


## Runs the Chronicle forward `minutes` (to a time of day) and syncs every surface.
func advance_minutes(minutes: int) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null or minutes <= 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd advance_minutes:673")
	session.chronicle.call(&"run_to_tick", chronicle_tick() + minutes)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd advance_minutes:674")
	session.sync_all()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd advance_minutes:675")
	sync()


## Runs to the next `hour`:00 (today if it is still ahead, else tomorrow).
func advance_to_hour(hour: int) -> void:
	var zzt := Time.get_ticks_usec()
	var now := chronicle_tick()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd advance_to_hour:681")
	var target := (now / 1440) * 1440 + hour * 60
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd advance_to_hour:682")
	if target <= now:
		target += 1440
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd advance_to_hour:684")
	advance_minutes(target - now)


# ------------------------------------------------------------------ the deed path

## Records one deed of `slot`'s player. opts:
##   victim (Person id) or victim_key; pos (Vector3, where it happened); observers (CrimeWitness rows, see
##   ValleyPeople.observers_*); los (Callable, optional); mode (witness mode, default the knob); magnitude (float);
##   coin (payload[0]); flags (payload[1] deed flags); subkind; place_key (a valley_cast place); chronicle (one of
##   ValleySession.perform_deed's kinds: burn_granary | deliver_grain | kill_bandit_captain | ...); settlement_id;
##   report_to (a Person key told about it by the player at once: the watch hears of a slain outlaw).
## Returns {ok, deed, witnesses, event, chronicle}.
func record(slot: int, kind: StringName, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	ensure()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:698")
	sync()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:699")
	var agent := join_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:700")
	reconcile_purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:701")
	var victim := int(opts.get("victim", 0))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:702")
	if String(opts.get("victim_key", "")) != "":
		victim = int(store.person_by_key(StringName(String(opts["victim_key"]))))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:704")
	if victim != 0 and not store.persons.has(victim):
		victim = 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:706")
	var pos: Vector3 = opts.get("pos", Vector3.ZERO)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:707")
	var observers: Array = opts.get("observers", [])
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:708")
	var los: Callable = opts.get("los", Callable())
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:709")
	var wit: Array = Witness.witnesses(store, agent, victim, pos, observers, los, String(opts.get("mode", "")))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:710")
	var hid: Array = Witness.hidden_from(store, agent, victim, pos, observers, los, String(opts.get("mode", ""))).filter(func(h: int) -> bool: return h > 0)   # cloud WE: the weather hid it from these
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:711")
	wit = enter_guests(observers, wit, Judge.is_crime(kind))
	# Cloud X B2 law (ValleyLaw): a disguised agent is seen, but only someone close knows the face under the hood; a
	# deed nobody can put a name to is journaled with no agent (witnessed, not identified).
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:714")
	var law: ValleyLaw = ValleyLaw.of(session) if session != null else null
	# Cloud X stealth (`by_stealth`: a purse lifted, a chest emptied): its victim knows the thief only if he noticed him
	# (the witness rule asked of him alone, or `caught`: he felt the hand). Seen by nobody, it is journaled with no agent:
	# he misses his things later (ValleyThiefLife) and nobody has a name for the watch.
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:718")
	var stealth := bool(opts.get("by_stealth", false))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:719")
	var caught := bool(opts.get("caught", false))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:720")
	if stealth and victim != 0 and not caught:
		caught = not Witness.witnesses(store, agent, 0, pos, observers.filter(func(o: Dictionary) -> bool: return int(o.get("id", 0)) == victim), los, String(opts.get("mode", ""))).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:722")
	if stealth and caught and victim != 0:
		wit = ([victim] + wit).slice(0, 8)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:724")
	var ident: Dictionary = law.identify(slot, kind, pos, observers, wit, StringName(String(opts.get("subkind", "")))) if law != null else {"identified": true, "by": wit}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:725")
	if stealth and wit.is_empty():
		ident = {"identified": false, "by": [], "unseen": true}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:727")
	var named := agent if bool(ident.get("identified", true)) else 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:728")
	var place := law.place_here() if law != null else 0          # in a town of the country it was done in that town
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:729")
	if place == 0:
		place = int(store.place_by_key(StringName(String(opts.get("place_key", "")))))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:731")
	if place == 0:
		place = int(store.venue)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:733")
	var targets: Array = [victim] if victim != 0 else []
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:734")
	var flags := int(opts.get("flags", 0))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:735")
	if stealth and not caught:
		flags |= E.DF_UNSEEN_BY_VICTIM
	# A fire's victim is seldom there: one who does not see the act (the witness rule itself, asked of them alone) has
	# no name for the watch in the night. Where the walked town gives real sight lines only.
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:739")
	if kind == &"Arson" and victim != 0 and los.is_valid() \
			and Witness.witnesses(store, agent, 0, pos, observers.filter(func(o: Dictionary) -> bool: return int(o.get("id", 0)) == victim), los, String(opts.get("mode", ""))).is_empty():
		flags |= E.DF_UNSEEN_BY_VICTIM
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:742")
	var payload: Array = [int(opts.get("coin", 0)), flags]
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:743")
	var d: Dictionary = Witness.deed(String(kind), named, targets, place, float(opts.get("magnitude", 1.0)), wit,
		2 if not wit.is_empty() else 1, payload, slot, String(opts.get("subkind", "")), next_seq())
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:745")
	store.submit_deed(d)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:746")
	store.advance_ticks(0)                      # applied now, on the Chronicle's minute
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:747")
	reconcile_purse(slot)                       # coin the deed moved (a theft, a gift) lands in the one purse
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:748")
	var ev_id := _last_deed_event(named if named != 0 else victim, E.deed_kind(kind))   # (with no agent its victim is its first actor)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:749")
	barks.on_deed(d)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:750")
	_tell(String(opts.get("report_to", "")), ev_id, agent)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:751")
	var ch_kind := String(opts.get("chronicle", ""))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:752")
	var ch_res := _chronicle_deed(slot, ch_kind, opts, ev_id)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:753")
	var rec := {
		"ok": true, "slot": slot, "kind": String(kind), "subkind": String(opts.get("subkind", "")), "agent": agent,
		"victim": victim, "witnesses": wit.duplicate(), "event": ev_id, "place": place, "pos": pos,
		"tick": int(store.tick), "chronicle": ch_kind, "chronicle_ok": bool(ch_res.get("ok", ch_kind == "")),
		"chronicle_result": ch_res, "identified": bool(ident.get("identified", true)), "identified_by": ident.get("by", wit),
		"weather_hid": hid, "caught": stealth and caught,
	}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:760")
	if bool(opts.get("cries", false)):
		rec["cries"] = true                  # the victim caught them at it (ValleyLawTowns.business_deed)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:762")
	if law != null:
		law.on_deed(slot, rec, observers)    # a named crime posts its bounty and the hue and cry reaches the watch
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:764")
	remember(rec)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:765")
	deed_recorded.emit(rec)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd record:766")
	return rec


## Of the observer rows `observers`, whoever is not in the store yet (an id below 0: a town of the country's own people,
## ValleyLawTowns) and saw the deed (`wit`), or on a `crime` keeps that town's watch, is entered in it; their rows and the
## returned witnesses (8 at most) carry the id they have from then on.
static func enter_guests(observers: Array, wit: Array, crime: bool) -> Array:
	var zzt := Time.get_ticks_usec()
	if not observers.any(func(o: Dictionary) -> bool: return int(o.get("id", 0)) < 0):
		return wit
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd enter_guests:775")
	var out := wit.slice(0, 8)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd enter_guests:776")
	for o: Dictionary in observers:
		var id := int(o.get("id", 0))
		if id >= 0 or not o.has("enrol") or not (out.has(id) or crime and bool(o.get("watch", false))):
			continue
		o["id"] = int((o["enrol"] as Callable).call())
		if out.has(id):
			out[out.find(id)] = int(o["id"])
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd enter_guests:783")
	out.sort()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd enter_guests:784")
	return out


## What passes between two people talking (a purse, a threat) is seen by whoever stands this close and looks, not by
## the whole square.
const TALK_SEEN_M := 6.0
var eyes: Dictionary = {}               # slot -> Callable() -> {pos, observers, los}: the walked town's sight lines (scene)


func _look(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var f: Callable = eyes.get(slot, Callable())
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _look:795")
	return f.call() if f.is_valid() else {}


## DialogueService.witness_fn: who sees what the player does in a talk. Without a walked town: the people's own
## schedule, as before.
func talk_witnesses(agent: int, target: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var e := _look(int(store.slot_of(agent)))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd talk_witnesses:802")
	if e.is_empty():
		return dialogue.venue_witnesses(agent, target)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd talk_witnesses:804")
	var at: Vector3 = e.pos
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd talk_witnesses:805")
	var near := (e.observers as Array).filter(func(o: Dictionary) -> bool: return int(o.id) > 0 and Vector2(o.pos.x - at.x, o.pos.z - at.z).length() <= TALK_SEEN_M)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd talk_witnesses:806")
	return Witness.witnesses(store, agent, target, at, near, e.los)


## DialogueService.stake_fn: what `npc` could tell of the player's crimes (ValleyLaw.silence_stake).
func talk_stake(player: int, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var law: ValleyLaw = ValleyLaw.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd talk_stake:812")
	var slot := int(store.slot_of(player))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd talk_stake:813")
	if law == null or slot < 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd talk_stake:815")
	reconcile_purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd talk_stake:816")
	return law.silence_stake(slot, npc)


## DialogueService.silence_fn: the Bribe or Threaten just submitted lands now, the coin leaves the one purse, and a
## try that somebody told of or saw is charged like any crime. Returns what the player is told.
func silence_answered(player: int, npc: int, verb: String, ok: bool, told: bool, stake: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	store.advance_ticks(0)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:823")
	var slot := int(store.slot_of(player))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:824")
	reconcile_purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:825")
	if not ok and not told:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:827")
	var kind := &"Bribe" if verb == "bribe" else &"Threaten"
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:828")
	var ev_id := _last_deed_event(player, E.deed_kind(kind))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:829")
	var wit: Array = [npc] if told else []
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:830")
	var ids: Array = store.persons.keys()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:831")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:832")
	for id: int in ids:
		if id != npc and not store.is_player(id) and int(store.info_row(id, ev_id).get("hops", -1)) == 0:
			wit.append(id)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:835")
	var e := _look(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:836")
	var rec := {"ok": true, "slot": slot, "kind": String(kind), "subkind": "silence" if ok else "refused", "agent": player,
		"victim": npc, "witnesses": wit, "event": ev_id, "place": int(store.venue), "pos": e.get("pos", Vector3.ZERO),
		"tick": int(store.tick), "chronicle": "", "chronicle_ok": true, "chronicle_result": {}, "identified": true, "identified_by": wit}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:839")
	var law := ValleyLaw.of(session)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:840")
	law.on_deed(slot, rec, e.get("observers", []))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:841")
	remember(rec)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:842")
	deed_recorded.emit(rec)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd silence_answered:843")
	return law.silence_told(slot, rec, stake)


## The deed log keeps the newest LOG_KEEP records (the walked valley's soak, docs/WORLD_VITALITY.md section P2: it
## grew by 120 KB of save in a year of play, each record carrying its Chronicle consequences). Each record has its
## own `seq`, the deed's bubble_seq, so the numbering goes on past the trim.
const LOG_KEEP := 32


## The bubble_seq of the next deed recorded here.
func next_seq() -> int:
	var zzt := Time.get_ticks_usec()
	if log.is_empty():
		return 1
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd next_seq:856")
	return int((log.back() as Dictionary).get("seq", log.size())) + 1


## Appends `rec` to the deed log with its seq, dropping the oldest records past LOG_KEEP.
func remember(rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	rec["seq"] = next_seq()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd remember:862")
	log.append(rec)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd remember:863")
	if log.size() > LOG_KEEP:
		log = log.slice(log.size() - LOG_KEEP)


## `told_key` (a Person key) hears of event `ev_id` from `teller` at once: told openly, it is no secret any more.
func _tell(told_key: String, ev_id: int, teller: int) -> void:
	var zzt := Time.get_ticks_usec()
	if told_key == "" or ev_id == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _tell:871")
	var to_id := int(store.person_by_key(StringName(told_key)))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _tell:872")
	if to_id != 0 and store.info_row(to_id, ev_id).is_empty():
		store.learn_fact(to_id, ev_id, teller, 220, 0)
		store.advance_ticks(0)
		# Told openly to the watch, it is no secret any more: the town may talk of it.
		var ev: Dictionary = store.events[ev_id]
		ev.flags = (int(ev.flags) & ~E.E_SECRET) | E.E_WITNESSED
		store._touch("events", ev_id)


## The Chronicle half of a signature deed (`ch_kind`, one of ValleySession.perform_deed's kinds) for `slot`, with no
## time skip, and its consequence record. {} when `ch_kind` is "".
func _chronicle_deed(slot: int, ch_kind: String, opts: Dictionary, ev_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch_res := {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _chronicle_deed:885")
	if ch_kind != "" and session != null:
		var popts := {"advance_days": 0}
		# One wanted record (AUDIT_1 item 9): in the walked valley the law charges the deed from its own witnesses
		# (ValleyLaw.on_deed, record() above), so perform_deed's ripple must not post a second, witness-less crime.
		if ValleyLaw.of(session) != null:
			popts["witnessed"] = false
		if opts.has("settlement_id"):
			popts["settlement_id"] = int(opts["settlement_id"])
		if opts.has("amount"):
			popts["amount"] = int(opts["amount"])
		if opts.has("pct"):
			popts["pct"] = int(opts["pct"])
		for k: String in ["sit_id", "caravan_id", "target_id"]:   # the situation, the cart or the creature a deed is about
			if opts.has(k):
				popts[k] = int(opts[k])
		# ws4's QuestDirector.skip_settled_closed: quests closed on earlier syncs are not rebuilt on the deed's two syncs
		# (they cost 250-350 ms each otherwise). Transitions from active are still seen, so proclamations hold.
		var qd: Object = session.quest_director
		var prev_skip: bool = bool(qd.get(&"skip_settled_closed")) if qd != null and (&"skip_settled_closed" in qd) else false
		if qd != null and (&"skip_settled_closed" in qd):
			qd.set(&"skip_settled_closed", true)
		var csid := ValleyDeedConsequences.deed_settlement(session, slot, popts)
		var before := ValleyDeedConsequences.snapshot(session, csid)
		ch_res = session.perform_deed(slot, ch_kind, popts)
		if bool(ch_res.get("ok", false)):
			take_in_deed()
			session.sync_all()
			sync()
			# What it did, in the Chronicle's numbers (docs/cloud/m/DEEDS.md): the Worldline page and the town's talk.
			ch_res["consequences"] = ValleyDeedConsequences.note(session, slot, ch_kind, csid, before, ev_id)
		if qd != null and (&"skip_settled_closed" in qd):
			qd.set(&"skip_settled_closed", prev_skip)
		_granary_cache.clear()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _chronicle_deed:918")
	return ch_res


func _last_deed_event(agent: int, deed_kind: int) -> int:
	var zzt := Time.get_ticks_usec()
	var best := 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _last_deed_event:923")
	for id in store.events_since(0, {"kind": "Deed"}, 4096):  # l10n: ok (kinds of deeds, as the Chronicle files them)
		var ev: Dictionary = store.event(int(id))
		if int(ev.get("deed_kind", -1)) == deed_kind and not (ev.actors as Array).is_empty() and int(ev.actors[0][0]) == agent:
			best = maxi(best, int(id))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _last_deed_event:927")
	return best


## Cloud SK: the coin a stall theft of `coin` takes for `slot` (x roguery.lift_mult; the keeper's purse still caps it).
static func lift_coin(p_session: Object, slot: int, coin: int) -> int:
	var zzt := Time.get_ticks_usec()
	var bk := SkillBook.of(p_session) if p_session != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd lift_coin:933")
	return roundi(float(coin) * (bk.fx(slot, "roguery.lift_mult") if bk != null else 1.0))


## Lifting goods from a market stall: Theft from its keeper (the nearest stall-keeper in `observers`).
## `who` {keeper: Person id, flags}: a stall whose keeper the caller knows (a country town's, ValleyLawTowns).
func steal_from_stall(slot: int, pos: Vector3, observers: Array, los: Callable = Callable(), coin: int = -1, who: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	ensure()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:940")
	var keeper := int(who.get("keeper", 0))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:941")
	if keeper == 0:
		keeper = People.stall_keeper_near(store, observers, pos)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:943")
	if keeper == 0:
		return {"ok": false, "error": "no stall-keeper within reach"}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:945")
	var till := int(store.persons[keeper].wealth / E.FX_ONE)
	# What a grab takes is a share of what the stall holds (AUDIT_1 item 9: 4 coppers against a fine of 22 was no
	# risk worth taking), bounded THEFT_COIN..THEFT_MAX_COIN; a caller may name the coin.
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:948")
	if coin < 0:
		coin = clampi(till / THEFT_SHARE, THEFT_COIN, THEFT_MAX_COIN)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:950")
	var take := mini(lift_coin(session, slot, coin), till)   # cloud SK: roguery.lift_mult
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:951")
	if take <= 0:
		return {"ok": false, "error": "nothing worth lifting"}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:953")
	var rec := record(slot, &"Theft", {"victim": keeper, "pos": pos, "observers": observers, "los": los,
		"magnitude": 0.6, "coin": take, "subkind": "stall", "place_key": "market", "flags": int(who.get("flags", 0))})
	# The Theft deed moved the coin in Belorgard's ledger (keeper -> player); record() carried it into the purse. A
	# thief nobody could name (ValleyLaw: disguised, nobody close) took it from the keeper to no one: it is added here.
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:957")
	var named := bool(rec.get("identified", true))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:958")
	_pack_adjust(slot, 0 if named else take, 0, ScreenWords.w("valley.deeds.lifted_from_a_stall"), ScreenWords.w("valley.deeds.you_took_from_s_stall", {"money": VoiceWords.money(take), "store": store.first_name(keeper)}))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:959")
	rec["coin"] = take
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:960")
	var law: ValleyLaw = ValleyLaw.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:961")
	if law != null:
		rec["goods"] = law.lift_goods(slot, store.display_name(keeper))   # the wares go in the pack, marked stolen
	# cloud SK: unhooded and unnamed (roguery.name_range_mult): nobody who saw stood near enough to know you.
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:964")
	var unnamed_line := ScreenWords.w("valley.deeds.under_the_hood_nobody_knows") if law != null and law.disguised(slot) else ScreenWords.w("valley.deeds.nobody_who_saw_stood_near")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:965")
	caption.emit(ScreenWords.w("valley.deeds.you_lift_from_s_stall", {"money": VoiceWords.money(take), "store": store.first_name(keeper)}) + ("" if named else unnamed_line), "deed")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd steal_from_stall:966")
	return rec


## Cloud X stealth: what was taken unseen or felt (`rec` of a `by_stealth` record) reaches the purse: a named theft's coin
## moved with the deed, an unnamed one's went from its owner to nobody and is added here.
func pocket_coin(rec: Dictionary, coin: int, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	_pack_adjust(int(rec.get("slot", 0)), 0 if bool(rec.get("identified", true)) else coin, 0, title, body)


## Cloud X stealth: the night watchman walks the town with his lantern and was nobody in the people's store, so he saw
## and told nothing: every theft by night was free. He joins it the first time the town is drawn, by the name he goes by.
const NIGHT_WATCH_KEY := &"night_watch"
var _watch_store := 0


func know_night_watch(residents: Object) -> void:
	var zzt := Time.get_ticks_usec()
	if store == null or residents == null or not is_instance_valid(residents) or _watch_store == hash([store.get_instance_id(), store.extra.size()]):
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd know_night_watch:984")
	var a: Object = residents.call(&"agent", String(NIGHT_WATCH_KEY))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd know_night_watch:985")
	if a == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd know_night_watch:987")
	_watch_store = hash([store.get_instance_id(), store.extra.size()])      # (a load may have brought the people without him)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd know_night_watch:988")
	if int(store.person_by_key(NIGHT_WATCH_KEY)) != 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd know_night_watch:990")
	var nm := String(a.get(&"speaker"))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd know_night_watch:991")
	var home := int(store.place_by_key(&"jail"))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd know_night_watch:992")
	store.add_person({"key": NIGHT_WATCH_KEY, "name": nm, "first": nm.trim_prefix("Watchman ").get_slice(" ", 0), "sex": "m", "age_band": "adult",
		"role": "role.guard", "job": "guard", "traits": [55, 10, 50, -10, 10, 20, 70, 20], "attributes": [60, 50, 50, 50, 60],
		"wealth": 25, "home": home if home != 0 else int(store.venue), "location": int(store.venue)})

## What becomes of fire put to a wet thatch, by what wetted it (cloud WE).
const SMOULDER := {
	&"rain": "valley.deeds.rain_runs_off_the_thatch",
	&"soaked": "valley.deeds.the_thatch_is_still_soaked",
	&"snow": "valley.deeds.snow_slides_off_the_thatch",
}


## Setting the tithe granary alight: Arson against its keeper (Old Wendel, whose harvest fills it) + the Chronicle's
## DEED_BURN_BUILDING (prices, a shortage Situation, the granary's condition).
## Cloud WE: a thatch that is wet (WeatherActs.thatch_refuses; the card says so before he tries) only smokes and goes
## out. That is damage to property if it is seen, never an arson, and the Chronicle hears nothing. `gutted`: the fire
## has eaten into the building already (matter that burned), so it stands whatever the sky does.
func burn_granary(slot: int, pos: Vector3, observers: Array, los: Callable = Callable(), gutted := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = session.get_structure_state(0) if session != null else {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd burn_granary:1011")
	if bool(st.get("granary_burned", false)):
		return {"ok": false, "error": "the granary is already ash"}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd burn_granary:1013")
	var why := WeatherActs.thatch_refuses(session) if not gutted else &""
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd burn_granary:1014")
	if why != &"":
		var tried := record(slot, &"Vandalism", {"victim_key": "wendel_marsh", "pos": pos, "observers": observers, "los": los,
			"magnitude": 0.5, "subkind": "smoulder", "place_key": "granary"})
		tried["smoulder"] = true
		caption.emit(ThemeData.word("granary.smoulder_" + String(why), ScreenWords.w(SMOULDER[why])), "deed")
		return tried
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd burn_granary:1020")
	var rec := record(slot, &"Arson", {"victim_key": "wendel_marsh", "pos": pos, "observers": observers, "los": los,
		"magnitude": 1.6, "subkind": "granary", "place_key": "granary", "chronicle": "burn_granary", "pct": 90})
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd burn_granary:1022")
	var unseen := (rec.get("witnesses", []) as Array).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd burn_granary:1023")
	caption.emit(ScreenWords.w("valley.deeds.flame_takes_the_thatch_of_the") + (ScreenWords.w("valley.deeds.nobody_saw_you_set_it_its_light") if unseen else ""), "deed")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd burn_granary:1024")
	return rec


## Giving grain to the granary: a Gift to the town (Wendel keeps the tithe barn) + the Chronicle's DEED_DELIVER_GOODS.
## Needs grain in the player's pack (bought at the market) unless `free` (tools).
func deliver_grain(slot: int, pos: Vector3, observers: Array, measures: int = -1, free: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var have := pack_grain(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd deliver_grain:1031")
	var n := have if measures < 0 else mini(measures, have)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd deliver_grain:1032")
	if free:
		n = maxi(measures, 1)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd deliver_grain:1034")
	if n <= 0:
		return {"ok": false, "error": "you carry no grain"}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd deliver_grain:1036")
	if not free:
		_pack_adjust(slot, 0, -n, ScreenWords.w("valley.deeds.grain_given_to_the_granary"), ScreenWords.w("valley.deeds.you_gave_measures_of_grain_to", {"n": int(n)}))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd deliver_grain:1038")
	var rec := record(slot, &"Gift", {"victim_key": "wendel_marsh", "pos": pos, "observers": observers,
		"magnitude": 1.2, "subkind": "grain", "place_key": "granary", "chronicle": "deliver_grain", "amount": maxi(400, n * 400)})
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd deliver_grain:1040")
	rec["measures"] = n
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd deliver_grain:1041")
	caption.emit(ScreenWords.w("valley.deeds.you_stack_measures_of_grain", {"n": int(n)}), "deed")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd deliver_grain:1042")
	return rec


## A crag bandit falls to the player (valley_combat_encounters `combat_hit` with defeated): Kill of an outlaw. The
## captain's death is the M4 deed: the watch captain hears it from the player, and the Chronicle's
## DEED_KILL_BANDIT_CAPTAIN clears the road.
func bandit_slain(slot: int, combat_id: String, pos: Vector3, observers: Array = []) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (combat_id in BANDIT_KEYS):
		return {"ok": false, "error": "not one of the crag bandits"}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bandit_slain:1051")
	ensure()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bandit_slain:1052")
	var victim := int(store.person_by_key(StringName(combat_id)))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bandit_slain:1053")
	if victim != 0 and (int(store.persons[victim].flags) & E.P_ALIVE) == 0:
		return {"ok": false, "error": "already dead"}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bandit_slain:1055")
	var captain := combat_id == CAPTAIN_KEY
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bandit_slain:1056")
	var opts := {"victim": victim, "pos": pos, "observers": observers, "magnitude": 1.4 if captain else 0.8,
		"subkind": "bandit_captain" if captain else "bandit", "place_key": "crag", "flags": E.DF_SELF_DEFENCE}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bandit_slain:1058")
	if captain:
		opts["chronicle"] = "kill_bandit_captain"
		opts["report_to"] = WATCH_CAPTAIN_KEY
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bandit_slain:1061")
	var rec := record(slot, &"Kill", opts)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bandit_slain:1062")
	if victim != 0:
		store.persons[victim].flags = int(store.persons[victim].flags) & ~E.P_ALIVE
		store.persons[victim].death_tick = int(store.tick)
		store._touch("persons", victim)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bandit_slain:1066")
	if captain:
		caption.emit(ScreenWords.w("valley.deeds.gorm_ironhand_captain_of_the"), "deed")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd bandit_slain:1068")
	return rec


## `slot`'s player emptied the den whose beasts hunt round the town (ValleyPlaces.clear_nest): the Chronicle's den is
## empty too, and the notice that asks for help against its beasts is answered (cloud PR, chronicle/src/lairs.cpp).
func den_cleared(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	ensure()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd den_cleared:1075")
	return _chronicle_deed(slot, "clear_lair", {}, 0)


## Whether the crag captain still lives in Belorgard's store (his Person; true when he has none yet).
func captain_alive() -> bool:
	var zzt := Time.get_ticks_usec()
	ensure()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd captain_alive:1081")
	var cid := int(store.person_by_key(StringName(CAPTAIN_KEY)))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd captain_alive:1082")
	return cid == 0 or (int(store.persons[cid].flags) & E.P_ALIVE) != 0


## The crag captain killed by one of `slot`'s war band (ValleyWarBand._on_ally_hit): the band already journaled the
## Kill deed with the member's Person (`agent`) as agent; this is the rest of the M4 deed, for the band's leader's slot:
## the leader reports it to the watch captain, and the Chronicle's DEED_KILL_BANDIT_CAPTAIN (the captain quest, the
## cleared road, the consequence record) is done for `slot`. The deed_history entry names the member as agent.
## Call it only when the captain was alive before the blow (captain_alive()).
func band_slew_captain(slot: int, agent: int, pos: Vector3, member_id: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	ensure()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1092")
	sync()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1093")
	var leader := join_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1094")
	var victim := int(store.person_by_key(StringName(CAPTAIN_KEY)))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1095")
	if victim != 0 and store.persons.has(victim) and (int(store.persons[victim].flags) & E.P_ALIVE) != 0:
		store.persons[victim].flags = int(store.persons[victim].flags) & ~E.P_ALIVE
		store.persons[victim].death_tick = int(store.tick)
		store._touch("persons", victim)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1099")
	var ev_id := _last_deed_event(agent, E.deed_kind(&"Kill")) if agent != 0 else 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1100")
	_tell(WATCH_CAPTAIN_KEY, ev_id, leader)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1101")
	var ch_res := _chronicle_deed(slot, "kill_bandit_captain", {}, ev_id)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1102")
	if bool(ch_res.get("ok", false)) and session != null:
		for i in range(session.deed_history.size() - 1, -1, -1):
			var dh: Dictionary = session.deed_history[i]
			if int(dh.get("player_slot", -1)) == slot and String(dh.get("deed", "")) == "kill_bandit_captain":
				dh["agent_person"] = agent
				dh["by_band_member"] = member_id
				break
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1109")
	var place := int(store.place_by_key(&"crag"))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1110")
	var rec := {
		"ok": true, "slot": slot, "kind": "Kill", "subkind": "bandit_captain", "agent": agent, "leader": leader,  # l10n: ok (kinds of deeds, as the Chronicle files them)
		"by_band_member": member_id, "victim": victim, "witnesses": [], "event": ev_id,
		"place": place if place != 0 else int(store.venue), "pos": pos, "tick": int(store.tick),
		"chronicle": "kill_bandit_captain", "chronicle_ok": bool(ch_res.get("ok", false)), "chronicle_result": ch_res,
	}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1116")
	remember(rec)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1117")
	deed_recorded.emit(rec)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1118")
	caption.emit(ScreenWords.w("valley.deeds.gorm_ironhand_captain_of_the_2"), "deed")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd band_slew_captain:1119")
	return rec


# ------------------------------------------------------------------ what the town says and does

## What `speaker_key` says on opening a conversation with `slot`'s player: {lines, deed_line, hops, source,
## source_name}. A conversation is a real one (it marks the fact as mentioned), so call it once per check.
func opener(slot: int, speaker_key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	ensure()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd opener:1128")
	var pid := join_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd opener:1129")
	var npc := int(store.person_by_key(StringName(speaker_key)))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd opener:1130")
	if npc == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd opener:1132")
	var r: Dictionary = dialogue.choose(pid, npc, "open")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd opener:1133")
	dialogue.choose(pid, npc, "farewell")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd opener:1134")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd opener:1135")
	var deed_line := ""
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd opener:1136")
	for l: Dictionary in r.get("lines", []):
		lines.append(String(l.text))
		if String(l.kind) == "deed" and deed_line == "":
			deed_line = String(l.text)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd opener:1140")
	var fact := fact_about_player(slot, npc)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd opener:1141")
	return {"speaker": speaker_key, "speaker_name": store.display_name(npc), "lines": lines, "deed_line": deed_line,
		"hops": int(fact.get("hops", -1)), "source": int(fact.get("source", 0)),
		"source_name": store.display_name(int(fact.source)) if int(fact.get("source", 0)) != 0 else "",
		"menu": (r.get("menu", []) as Array).map(func(m): return String(m.id))}


## The newest memory `npc` holds of a deed by `slot`'s player: the Info row plus its event.
func fact_about_player(slot: int, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var pid := person_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd fact_about_player:1150")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd fact_about_player:1151")
	for row: Dictionary in store.info_of(npc):
		var ev: Dictionary = store.event(int(row.event))
		if ev.is_empty() or int(ev.kind) != E.event_kind(&"Deed"):
			continue
		if (ev.actors as Array).is_empty() or int(ev.actors[0][0]) != pid:
			continue
		if best.is_empty() or int(row.event) > int(best.event):
			best = row.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd fact_about_player:1159")
	return best


## Everyone who has heard of the player's deeds second-hand (hops >= 1, a named source), in id order.
func second_hand_holders(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd second_hand_holders:1165")
	var ids: Array = store.persons.keys()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd second_hand_holders:1166")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd second_hand_holders:1167")
	for id: int in ids:
		if store.is_player(id):
			continue
		var f := fact_about_player(slot, id)
		if not f.is_empty() and int(f.hops) >= 1 and int(f.source) != 0:
			out.append({"id": id, "key": String(store.extra[id].get("key", "")), "hops": int(f.hops),
				"source": int(f.source), "source_name": store.display_name(int(f.source)),
				"guard": store.token(int(store.persons[id].role)) == &"role.guard"})
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd second_hand_holders:1175")
	return out


## The watch member holding an arrest goal on `slot`'s player: {guard, guard_key, guard_name, cause, here} or {}. `here`: he
## keeps the watch where the player stands (one who does comes before any other).
func arrest_goal(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if store == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_goal:1183")
	var pid := person_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_goal:1184")
	var ids: Array = store.goals.keys()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_goal:1185")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_goal:1186")
	var law: ValleyLaw = ValleyLaw.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_goal:1187")
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_goal:1188")
	for g: int in ids:
		var gl: Dictionary = store.goals[g]
		if StringName(gl.get("goal", "")) == &"arrest" and int(gl.get("target", 0)) == pid:
			var local := law == null or law.is_local_guard(g)
			if local or out.is_empty():
				out = {"guard": g, "guard_key": String(store.extra[g].get("key", "")), "guard_name": store.display_name(g),
					"cause": int(gl.get("cause", 0)), "here": local}
			if local:
				break
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_goal:1197")
	return out


## The arrest conversation: "open" (the guard's challenge and menu), then "pay" | "jail" | "resist".
## The fine is paid from the one purse (ValleySurfaces, ws7): the player's Person wealth is set to the purse first, so
## the guard asks only what the purse can pay, and the coin the people's ledger hands to the watch is taken from the
## purse (and every mirror of it) after. Also returns {fine, purse, affordable, paid}.
func arrest_choice(slot: int, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var g := arrest_goal(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1206")
	if g.is_empty():
		return {"ok": false, "error": "nobody is after you"}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1208")
	var pid := person_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1209")
	var before := reconcile_purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1210")
	var fine: int = dialogue.arrest_fine(int(g.cause))
	# The one wanted record (ValleyLaw): the watch names every charge the town can put to you and asks their fine;
	# paying answers exactly those charges.
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1213")
	var law: ValleyLaw = ValleyLaw.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1214")
	var sheet: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1215")
	if law != null:
		law.sync_warrant(slot)
		law.charge_known(slot)
		sheet = law.charges_here(slot)
		if not sheet.is_empty():
			fine = maxi(1, law.fine_due(slot, sheet))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1221")
	var sheet_fine := fine
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1222")
	var words := law.charge_words(slot, sheet) if law != null and not sheet.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1223")
	if words == "":                              # no sheet: the warrant's own crime
		words = Judge.charge_word(store, store.event(int(g.cause)))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1225")
	dialogue.arrest_fine_fn = (func(_p: int, _c: int) -> int: return sheet_fine) if not sheet.is_empty() else Callable()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1226")
	dialogue.arrest_charge_fn = func(_p: int, _c: int) -> String: return words
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1227")
	var own: Dictionary = store.settlement_info
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1228")
	if law != null and law.here_sid() != 0:                      # "we don't draw steel in ...": the guard's own town, and its law
		store.settlement_info = own.merged({"name": law.here_name(), "ruler": ScreenWords.w("valley.deeds.the_law_of", {"town": law.here_name()})}, true)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1230")
	var r: Dictionary = dialogue.choose(pid, int(g.guard), "open" if choice == "open" else "arrest:" + choice)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1231")
	store.settlement_info = own
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1232")
	dialogue.arrest_fine_fn = Callable()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1233")
	dialogue.arrest_charge_fn = Callable()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1234")
	store.advance_ticks(0)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1235")
	var after := reconcile_purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1236")
	var paid := choice == "pay" and String(r.get("outcome", "")) == "fined"
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1237")
	if paid:
		_pack_adjust(slot, 0, 0, ScreenWords.w("valley.deeds.paid_the_watchs_fine"), ScreenWords.w("valley.deeds.you_paid_to_of_the_watch_and", {"money": VoiceWords.money(fine), "g": String(g.guard_name)}))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1239")
	var have := after if after >= 0 else int(store.persons[pid].wealth) / E.FX_ONE
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd arrest_choice:1240")
	return {"ok": true, "guard": g,
		# Told on a card and in a toast, with nobody's name before it: his words only, never what he does meanwhile.
		"lines": (r.get("lines", []) as Array).map(func(l): return BarkLabel.spoken(String(l.text))).filter(func(t: String) -> bool: return t != ""),
		"menu": (r.get("menu", []) as Array).map(func(m): return {"id": String(m.id), "label": String(m.get("label", m.id))}),
		"outcome": String(r.get("outcome", "")), "fine": fine, "purse_before": before, "purse": have,
		"affordable": have >= fine, "paid": paid, "charges": sheet,
		"charge_words": words}


# ------------------------------------------------------------------ the one purse (WS5c)

## The slot's purse in copper (ValleySurfaces, the valley's one purse), or -1 without a session.
func purse_coin(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd purse_coin:1254")
	if s == null or s.get(&"surfaces") == null or not s.surfaces.has_player(slot):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd purse_coin:1256")
	return int(s.surfaces.coin_of(slot))


## Makes the player's Person wealth the purse again without carrying anything: for writes to it that are not money
## changing hands (WS2's OPENING seeds it with the background's coin, which in the valley is the purse).
func adopt_purse(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	_purse_base.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd adopt_purse:1263")
	return reconcile_purse(slot)


## Keeps the player's Person wealth in Belorgard's store in step with the one purse. Coin the people's ledger moved
## since the last call (a theft, a gift, a bribe, a fine handed to the watch) is carried into the purse once, as a
## delta; then the Person's wealth is set to the purse again. Returns the purse (cp), or -1 without one.
func reconcile_purse(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	if store == null or not slots.has(slot):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd reconcile_purse:1272")
	var c := purse_coin(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd reconcile_purse:1273")
	var pid := int(slots[slot])
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd reconcile_purse:1274")
	if c < 0 or not store.persons.has(pid):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd reconcile_purse:1276")
	if _purse_store != store.get_instance_id():
		_purse_base.clear()
		_purse_store = store.get_instance_id()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd reconcile_purse:1279")
	var w := int(store.persons[pid].wealth)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd reconcile_purse:1280")
	if _purse_base.has(slot):
		var delta := (w - posmod(w, E.FX_ONE)) / E.FX_ONE - int(_purse_base[slot])
		if delta != 0:
			session.surfaces.credit_coin(slot, delta)
			if session.get(&"purse") != null:
				session.purse.reconcile(slot)
			c = purse_coin(slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd reconcile_purse:1287")
	if w != c * E.FX_ONE:
		store.persons[pid].wealth = c * E.FX_ONE
		store._touch("persons", pid)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd reconcile_purse:1290")
	_purse_base[slot] = c
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd reconcile_purse:1291")
	return c


# ------------------------------------------------------------------ the granary, as voxels

## The tithe granary's voxels in the condition the session's structure state gives (FireDamagePass over the same
## M4StructureBuilder granary the town draws): {state, hash, counts}. Cached per state.
func granary_voxels(settlement_id: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = session.get_structure_state(settlement_id) if session != null else {}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_voxels:1300")
	var state := Damage.state_for(bool(st.get("granary_burned", false)), int(st.get("granary_condition", 100)))
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_voxels:1301")
	if _granary_cache.has(state):
		return _granary_cache[state]
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_voxels:1303")
	var craft := Craft.new()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_voxels:1304")
	var grown: Dictionary = craft.grow_structure("granary", GRANARY_SEED, {"biome": "temperate_meadow", "culture": "hearthfolk"})
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_voxels:1305")
	var vol: VoxelVolume = grown["vol"]
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_voxels:1306")
	var pal: VoxelPalette = vol.get_meta(&"m4_palette") if vol.has_meta(&"m4_palette") else craft.pal
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_voxels:1307")
	var prof: Dictionary = M4BiomeData.profile(&"temperate_meadow", &"hearthfolk")
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_voxels:1308")
	var counts := Damage.apply(vol, pal, Damage.groups_for(prof.get("materials", {}), pal), state, GRANARY_SEED)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_voxels:1309")
	var out := {"state": String(state), "hash": Damage.voxel_hash(vol), "counts": counts, "condition": int(st.get("granary_condition", 100))}
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_voxels:1310")
	_granary_cache[state] = out
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd granary_voxels:1311")
	return out


# ------------------------------------------------------------------ the player's pack

func pack_grain(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	if session == null or not session.surfaces.has_player(slot):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd pack_grain:1319")
	return int((session.surfaces.player_state(slot).inventory as Dictionary).get(&"grain", 0))


## Coin and grain moved by a deed (no CommandOps op carries "give to the granary" or "lift from a stall" yet), and a
## journal line through the journaled `add_journal` op.
func _pack_adjust(slot: int, coin_delta: int, grain_delta: int, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null or not session.surfaces.has_player(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _pack_adjust:1327")
	var p: Dictionary = session.surfaces._players[slot]
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _pack_adjust:1328")
	p.coin = maxi(0, int(p.coin) + coin_delta)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _pack_adjust:1329")
	var inv: Dictionary = p.inventory
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _pack_adjust:1330")
	inv[&"grain"] = maxi(0, int(inv.get(&"grain", 0)) + grain_delta)
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _pack_adjust:1331")
	session.surfaces.submit(slot, &"add_journal", {kind = &"deed", title = title, body = body})
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _pack_adjust:1332")
	session.surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_deeds.gd _pack_adjust:1333")
	if session.get(&"purse") != null:
		session.purse.reconcile(slot)          # the ledger's coin and grain stacks follow the purse (ws7)
