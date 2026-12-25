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
	session = p_session


func chronicle_tick() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = chronicle_tick_q71()
	ValleyLife.QE("valley_deeds.chronicle_tick", _qt)
	return _qr


func chronicle_tick_q71() -> int:
	return _tick_now()


## The Chronicle applies a deed at its next open minute. That is one minute on, unless time was last passed to a minute between
## two hours (a wait, a trip, a shift): then it lies that far ahead, and a run to the next minute did nothing: the deed waited
## for the hour, its consequences were noted as none and the stalls kept their price (cloud W, 2026-12-23). So: minute by
## minute until the world moves, an hour at most. Returns the minutes it took.
func take_in_deed() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = take_in_deed_q71()
	ValleyLife.QE("valley_deeds.take_in_deed", _qt)
	return _qr


func take_in_deed_q71() -> int:
	var t0 := _tick_now()
	for m in range(1, 61):
		session.chronicle.call(&"run_to_tick", t0 + m)
		if _tick_now() != t0:
			return m
	return 0


func _tick_now() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_now_q71()
	ValleyLife.QE("valley_deeds._tick_now", _qt)
	return _qr


func _tick_now_q71() -> int:
	if not is_instance_valid(session) or not is_instance_valid(session.get(&"chronicle")):
		return 0
	return int(session.chronicle.call(&"get_tick"))


## Builds the people on first use, at the Chronicle's tick.
func ensure() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = ensure_q71()
	ValleyLife.QE("valley_deeds.ensure", _qt)
	return _qr


func ensure_q71() -> Object:
	if is_instance_valid(store):
		return store
	store_seed = int(session.get(&"world_seed")) if is_instance_valid(session) else 1
	store = People.build(store_seed * 7919 + 0x7A11, chronicle_tick(), _JourneyKnobs.overrides_of(session))   # the journey's knobs (c-config)
	dialogue = Svc.new(store)
	dialogue.coin_word = VoiceWords.unit(2)
	dialogue.price_board_fn = Callable(self, &"dialogue_prices")   # lane M: the Prices topic reads the live board
	dialogue.reasons_fn = Callable(self, &"dialogue_reasons")    # cloud U: why the carts have stopped
	dialogue.feast_fn = func() -> Dictionary: return TownFeast.at(session)      # cloud PR: a feast kept or looked forward to
	dialogue.fates_fn = func() -> Array: return TownFates.of(session) + TownFalls.of(session)           # cloud PR: thrones, realms and towns still remembered
	dialogue.weather_fn = func() -> String:
		var ws: Variant = session.get(&"weather_sim") if session != null else null
		return String((ws as Object).call(&"get_snapshot").get("weather_state", "")) if ws is Object and ws != null else ""
	dialogue.witness_fn = Callable(self, &"talk_witnesses")
	dialogue.stake_fn = Callable(self, &"talk_stake")
	dialogue.silence_fn = Callable(self, &"silence_answered")
	barks = Barks.new(store)
	barks.memory_of = func(pid: int) -> Object: return dialogue.memory(pid) if dialogue != null else null   # no bark twice a day
	_tell_land()
	_news_cursor = int(session.chronicle.call(&"event_count")) if session != null and session.get(&"chronicle") != null else 0
	update_town_pressure()
	store.town_mood = int(store.town_pressure) * 10   # a journey that starts mid-crisis opens on a town already feeling it
	return store


## What the town's people call the land round them (LandOf).
func _tell_land() -> void:
	var _qt := ValleyLife.QB()
	_tell_land_q71()
	ValleyLife.QE("valley_deeds._tell_land", _qt)


func _tell_land_q71() -> void:
	store.land = LandOf.here(session) if session is ValleySession else ""


## The Prices topic's board: the active settlement's Chronicle prices and its neighbours (ValleyEconomyNews).
func dialogue_prices() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = dialogue_prices_q71()
	ValleyLife.QE("valley_deeds.dialogue_prices", _qt)
	return _qr


func dialogue_prices_q71() -> Dictionary:
	var s: Object = session
	if s == null or not (s is ValleySession) or s.get(&"chronicle") == null:
		return {}
	return ValleyEconomyNews.new(s as ValleySession).dialogue_prices()


## What troubles the town the slot stands in, and why (TownReasons, from the Chronicle's own causes).
func dialogue_reasons(teller: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = dialogue_reasons_q71(teller)
	ValleyLife.QE("valley_deeds.dialogue_reasons", _qt)
	return _qr


func dialogue_reasons_q71(teller: int) -> Array:
	var s: Object = session
	if s == null or not is_instance_valid(s.get(&"chronicle")):
		return []
	var out := TownReasons.rows(s.get(&"chronicle"), int(s.get(&"active_settlement_id")), teller)
	var war := ValleyService.war_word_of(s)          # the war at the door comes before the town's own troubles
	if war != "":
		out.push_front({"event": 0, "kind": "war_near", "cause": 0, "root": 0, "text": war})
	return out


## The player's Person in Belorgard's store for `slot` (joined on first use).
func join_slot(slot: int, display_name: String = "", look_phrase: String = "") -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = join_slot_q71(slot, display_name, look_phrase)
	ValleyLife.QE("valley_deeds.join_slot", _qt)
	return _qr


func join_slot_q71(slot: int, display_name: String = "", look_phrase: String = "") -> int:
	ensure()
	if slots.has(slot):
		return int(slots[slot])
	var nm := display_name if display_name != "" else ScreenWords.w("valley.deeds.the_stranger")
	var pid: int = store.player_join(slot, nm, {"location": store.venue, "look_phrase": look_phrase if look_phrase != "" else ScreenWords.w("valley.deeds.a_dusty_traveller")})
	store.advance_ticks(0)
	slots[slot] = pid
	reconcile_purse(slot)
	return pid


func person_of(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = person_of_q71(slot)
	ValleyLife.QE("valley_deeds.person_of", _qt)
	return _qr


func person_of_q71(slot: int) -> int:
	return int(slots.get(slot, 0))


func person_by_key(key: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = person_by_key_q71(key)
	ValleyLife.QE("valley_deeds.person_by_key", _qt)
	return _qr


func person_by_key_q71(key: String) -> int:
	ensure()
	return int(store.person_by_key(StringName(key)))


## Brings the people up to the Chronicle tick (hourly passes, the 03:00 reports and mingling).
func sync() -> void:
	var _qt := ValleyLife.QB()
	sync_q71()
	ValleyLife.QE("valley_deeds.sync", _qt)


func sync_q71() -> void:
	if store == null:
		return
	var target := chronicle_tick()
	if target + 60 < int(store.tick):
		# The Chronicle went back (a save was loaded): Belorgard's people start again from that day.
		store = null
		slots.clear()
		_granary_cache.clear()
		ensure()
		return
	if target <= int(store.tick):
		return
	_tell_land()
	update_town_pressure()
	live_on(target / 1440)
	var floor_tick := target - MAX_CATCHUP_DAYS * 1440
	if int(store.tick) < floor_tick:
		store.advance_ticks(0)
		store.set_tick(floor_tick)
	var from_tick := int(store.tick)
	store.advance_to(target)
	take_town_news(from_tick, target)
	for sl: int in slots:
		reconcile_purse(sl)


# ------------------------------------------------------------------ births and deaths (TownLives, docs/cloud/x/lives.md)

## The town's own lives begin on the first day it is walked, with the people who have posts then (ResidentScheduleTable
## rows). A save from before them begins on the day it is loaded.
func begin_lives(table_people: Array) -> void:
	var _qt := ValleyLife.QB()
	begin_lives_q71(table_people)
	ValleyLife.QE("valley_deeds.begin_lives", _qt)


func begin_lives_q71(table_people: Array) -> void:
	ensure()
	if (store.lives as Dictionary).is_empty():
		store.lives = TownLives.begin(chronicle_tick() / 1440, store_seed, TownLives.rows_of(table_people))
		for key: String in store.lives["born"]:
			var id := int(store.person_by_key(StringName(key)))
			if id != 0:
				store.persons[id].birth_tick = int(store.lives["born"][key]) * 1440


## Lives the days up to `day`: who dies, who is born, whose post is taken (every sync: the clock, a night, a trip).
func live_on(day: int) -> void:
	var _qt := ValleyLife.QB()
	live_on_q71(day)
	ValleyLife.QE("valley_deeds.live_on", _qt)


func live_on_q71(day: int) -> void:
	var st: Dictionary = store.lives
	if st.is_empty() or day <= int(st["day"]):
		return
	var filled := TownLives.advance(st, store, lives_ctx(), day)
	var rw: Variant = session.get(&"realm_watch") if is_instance_valid(session) else null
	for key: String in filled:
		if rw is RealmWatch and String((rw as RealmWatch).absent_keys.get(key, "")) == "fell":
			(rw as RealmWatch).absent_keys.erase(key)      # somebody else has the post now
	name_councillors()


## What the Chronicle says of the town today, for TownLives: its head count, its food, its sickness; and who may not be
## taken now.
func lives_ctx() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = lives_ctx_q71()
	ValleyLife.QE("valley_deeds.lives_ctx", _qt)
	return _qr


func lives_ctx_q71() -> Dictionary:
	var ctx := {"seed": store_seed, "spared": Callable(self, &"spared_now"), "fell": {}}
	var home := AwayTown.home_of(session)
	if is_instance_valid(session) and session.get(&"chronicle") != null and (session.chronicle as Object).has_method(&"get_settlements"):
		for s_v: Variant in session.chronicle.call(&"get_settlements"):
			var row: Dictionary = s_v
			if home == 0 or int(row.get("id", 0)) == home:
				ctx["pop"] = int(row.get("population", 90))
				ctx["food_pm"] = int(float(row.get("food_security", 0.6)) * 1000.0)
				ctx["plague"] = bool(row.get("plague", false))
				break
	var rw: Variant = session.get(&"realm_watch") if is_instance_valid(session) else null
	if rw is RealmWatch:
		for key: Variant in (rw as RealmWatch).absent_keys:
			if String((rw as RealmWatch).absent_keys[key]) == "fell":
				ctx["fell"][String(key)] = "war"
	for key: String in (store.lives["base"] as Dictionary):       # and whoever died by a blade since
		var id := int(store.person_by_key(StringName(key)))
		if id != 0 and (int(store.persons[id].flags) & E.P_ALIVE) == 0 and not ctx["fell"].has(key):
			ctx["fell"][key] = "blade"
	return ctx


## Whom the town may not lose today: the captain while the crag stands, a guard with a warrant in hand, whoever marches
## with the levy, whoever a player's open work or promise names.
func spared_now() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = spared_now_q71()
	ValleyLife.QE("valley_deeds.spared_now", _qt)
	return _qr


func spared_now_q71() -> Dictionary:
	var out := {}
	if captain_alive():
		out[WATCH_CAPTAIN_KEY] = true
	for g: int in store.goals:
		out[String(store.extra[g].get("key", ""))] = true
	if not is_instance_valid(session):
		return out
	var rw: Variant = session.get(&"realm_watch")
	if rw is RealmWatch:
		for key: Variant in (rw as RealmWatch).absent_keys:
			out[String(key)] = true
	var log_v: Variant = session.get(&"quest_log")
	var dungeons := SiteDungeonSave.of(session)
	var said := ""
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
	for key: String in store.lives.get("base", {}):
		var first := String(TownLives.holder(store.lives, key)["first"])
		if first != "" and first in said:
			out[key] = true
	return out


## The town's own guilds are kept by its people: a councillor's seat goes with the post.
func name_councillors() -> void:
	var _qt := ValleyLife.QB()
	name_councillors_q71()
	ValleyLife.QE("valley_deeds.name_councillors", _qt)


func name_councillors_q71() -> void:
	var pr: Variant = session.get(&"progression") if is_instance_valid(session) else null
	var fl: Variant = (pr as Object).get(&"faction_ledger") if pr is Object and pr != null else null
	if fl == null or store == null or (store.lives as Dictionary).is_empty():
		return
	var posts: Dictionary = store.lives["posts"]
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
	var _qt := ValleyLife.QB()
	var _qr: bool = _living_q71()
	ValleyLife.QE("valley_deeds._living", _qt)
	return _qr


func _living_q71() -> bool:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	if ch is Object and is_instance_valid(ch) and (ch as Object).has_method(&"is_living"):
		return bool((ch as Object).call(&"is_living"))
	var ov := _JourneyKnobs.overrides_of(session)
	return String(ov.get("politics.model", "")) == "living" or String(ov.get("economy.model", "")) == "living"


## Takes the Chronicle's news with a tick in (from_tick, to_tick] into the people's store. Returns how many facts.
func take_town_news(from_tick: int, to_tick: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = take_town_news_q71(from_tick, to_tick)
	ValleyLife.QE("valley_deeds.take_town_news", _qt)
	return _qr


func take_town_news_q71(from_tick: int, to_tick: int) -> int:
	if store == null or session == null or session.get(&"chronicle") == null:
		return 0
	var ch: Object = session.chronicle
	var living := _living()
	if not living and not ValleyHamlet.any_founded(ch):       # lane DG: a place the player founded is talked of in every journey
		return 0
	var total := int(ch.call(&"event_count"))
	if total <= _news_cursor:
		_news_cursor = mini(_news_cursor, total)
		return 0
	var evs: Array = ch.call(&"events_since", _news_cursor, 0.0, false)
	_news_cursor = total
	var sid := int(session.get(&"active_settlement_id"))
	var owner := 0
	for s_v: Variant in ch.call(&"get_settlements"):
		if s_v is Dictionary and int((s_v as Dictionary).get("id", 0)) == sid:
			owner = int((s_v as Dictionary).get("owner", 0))
			break
	var picked: Array = []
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
	if picked.is_empty():
		return 0
	picked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if absf(float(a.w) - float(b.w)) > 1e-9:
			return float(a.w) > float(b.w)
		return int(a.ev.get("id", 0)) < int(b.ev.get("id", 0)))
	var hearers: Array = []
	var ids: Array = store.persons.keys()
	ids.sort()
	for id: int in ids:
		var f := int(store.persons[id].flags)
		if (f & E.P_ALIVE) != 0 and (f & (E.P_PLAYER | E.P_OUTLAW | E.P_CAPTIVE)) == 0 and not store.is_visitor(id):
			hearers.append(id)
	if hearers.is_empty():
		return 0
	var n := 0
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
	return n


## Sets the people's town pressure from the Chronicle's own settlement (docs/VISION.md section 2.1): a siege, famine,
## fire, ruins, war or unrest there pulls every mood in Belorgard down, plenty lifts it a little (TownPressure).
## Returns the TownPressure result, or {} with no Chronicle.
static var planted_mute_fire := false          # tests only (test_w_watch_comes)
const GRANARY_FIRE_MIN := 180          # so long it burns; then TownStory goes on by itself: "The fire's out", later "Since the fire ..."


## Is the granary of `sid` on fire?
func granary_fire(sid: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = granary_fire_q71(sid)
	ValleyLife.QE("valley_deeds.granary_fire", _qt)
	return _qr


func granary_fire_q71(sid: int) -> bool:
	if planted_mute_fire or not is_instance_valid(session) or not (session as Object).has_method(&"get_structure_state"):
		return false
	var ss: Dictionary = session.get_structure_state(sid)
	var at := int(ss.get("burn_tick", -1))
	return bool(ss.get("granary_burned", false)) and at >= 0 and chronicle_tick() - at < GRANARY_FIRE_MIN


func update_town_pressure() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = update_town_pressure_q71()
	ValleyLife.QE("valley_deeds.update_town_pressure", _qt)
	return _qr


func update_town_pressure_q71() -> Dictionary:
	if not is_instance_valid(store) or not is_instance_valid(session) or not is_instance_valid(session.get(&"chronicle")) \
			or not (session.chronicle as Object).has_method(&"get_settlements"):
		return {}
	if not (session.chronicle as Object).has_method(&"get_settlements"):
		return {}   # a stand-in Chronicle (tests, tools) without the settlement view
	var sid_v: Variant = session.get(&"active_settlement_id")   # null on a session without one (int(null) errors)
	var sid := int(sid_v) if sid_v != null else 0
	var row := {}
	for s_v: Variant in session.chronicle.call(&"get_settlements"):
		if s_v is Dictionary and (sid == 0 or int((s_v as Dictionary).get("id", 0)) == sid):
			row = s_v
			break
	if row.is_empty():
		return {}
	TownWorld.refresh(store, session, row)   # cloud PR: the people speak of the realm, laws and dangers they really live under
	row = ValleySiegeLook.row_for(session, row)   # lane N item 26: the walked town's siege (a forced one too) is felt
	var at_war := false
	var owner := int(row.get("owner", 0))
	if owner != 0:
		at_war = (session.chronicle as Object).has_method(&"get_realm_policy") and int((session.chronicle.call(&"get_realm_policy", owner) as Dictionary).get("wars", 0)) > 0
	var vr := VillainRoll.of(session)   # cloud Y villains: a tyrant holding the town is felt in every mood
	if vr != null and vr.fear_of(sid) > 0.0:
		row = row.duplicate()
		row["tyrant_fear"] = vr.fear_of(sid)
	var se := StoryEngine.of(session)   # cloud MQ stories: what the great stories' endings left in the town's mood
	if se != null and se.mood != 0:
		row = row.duplicate()
		row["story_mood"] = se.mood
	if granary_fire(sid):      # the Chronicle's own fires are flagged in its row; one set to the granary took its grain and was no word to anybody
		row = row.duplicate()
		row["fire"] = true
	if bread_short(int(row.get("id", sid))):
		row = row.duplicate()
		row["bread_short"] = true
	var tp := TownPressure.from_settlement(row, at_war)
	store.town_pressure = int(tp.value)
	store.season_shift = session.weather_sim.season_shift_days() if session.weather_sim != null else 0
	store.season_fixed = session.weather_sim.season_fixed() if session.weather_sim != null else ""
	store.town_reasons = ValleySiegeLook.reasons_for(session, (tp.reasons as Array).duplicate())   # + siege_shut: keepers in
	_update_town_story(int(row.get("id", sid)), row, at_war, tp)
	return tp


## Is bread short here, or does the notice board say that people go hungry: a shortage or a famine open in the town, grain
## scarce or dear at its market, or a shortage among the board's notices (a neighbour's too)? Nobody praises the harvest then.
func bread_short(sid: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = bread_short_q71(sid)
	ValleyLife.QE("valley_deeds.bread_short", _qt)
	return _qr


func bread_short_q71(sid: int) -> bool:
	var ch := session.chronicle as Object
	if ch.has_method(&"get_active_situations"):
		for q: Dictionary in ch.call(&"get_active_situations", sid):
			if String(q.get("kind_token", str(q.get("kind", "")))) in ["shortage", "famine"]:
				return true
	if ch.has_method(&"get_settlement_prices"):
		for g: Dictionary in (ch.call(&"get_settlement_prices", sid) as Dictionary).get("goods", []):
			if String(g.get("theme_id", "")) == "grain" and String(g.get("band", "")) in ["scarce", "dear"]:
				return true
	var board := session.get(&"quest_board") as ValleyQuestBoard
	return board != null and board.shows_hunger()


## What the talk and the songs of a town under realm `owner` name: {realm, ruler, enemy (while at war)}.
func realm_names(owner: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = realm_names_q71(owner)
	ValleyLife.QE("valley_deeds.realm_names", _qt)
	return _qr


func realm_names_q71(owner: int) -> Dictionary:
	var names := {}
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
	return names


## The town's story (TownStory: each matter's stage) and the Chronicle names its talk uses (TownTalk): the
## settlement, its realm and ruler, the realm it is at war with, the building a fire took. A player slot that is
## not in this settlement while a hard matter is here is remembered as having left (a town it leaves is noted too).
func _update_town_story(sid: int, row: Dictionary, at_war: bool, tp: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_update_town_story_q71(sid, row, at_war, tp)
	ValleyLife.QE("valley_deeds._update_town_story", _qt)


func _update_town_story_q71(sid: int, row: Dictionary, at_war: bool, tp: Dictionary) -> void:
	var st: Dictionary = store.town_story
	var old := int(st.get("sid", 0))
	if old != 0 and old != sid:
		Story.note_left(st, old, _players_away_from(old))
	var began: Array = Story.step(st, sid, tp.reasons, TownPressure.looming(row, at_war), int(store.tick), _players_away_from(sid))
	var names := {"settlement": String(row.get("name", ""))}
	names.merge(realm_names(int(row.get("owner", 0))))
	var ss: Dictionary = session.get_structure_state(sid) if session.has_method(&"get_structure_state") else {}
	if bool(ss.get("granary_burned", false)):
		var gp: Dictionary = store.places.get(int(store.place_by_key(&"granary")), {})
		if not gp.is_empty():
			names["building"] = String(gp.get("name", ""))
	store.town_names = names
	for i in mini(began.size(), MAX_TOWN_NOTICES):
		_post_town_notice(String(began[i][0]), String(began[i][1]))


## The notice board posts a turn in the town's troubles (TownTalk town.notice.*), as the realm's heralds do.
const MAX_TOWN_NOTICES := 2
const REPOST_DAYS := 7


func _post_town_notice(reason: String, stage: String) -> void:
	var _qt := ValleyLife.QB()
	_post_town_notice_q71(reason, stage)
	ValleyLife.QE("valley_deeds._post_town_notice", _qt)


func _post_town_notice_q71(reason: String, stage: String) -> void:
	var bd: Variant = session.get(&"quest_board")
	if not (bd is Object) or bd == null or dialogue == null:
		return
	# a matter that flickers back (plenty around its line, unrest at its edge) is posted once a week at most
	var now := int(store.tick)
	var posted: Dictionary = store.town_story.get("posted", {})
	var pk := "%s:%s" % [reason, stage]
	if posted.has(pk) and now - int(posted[pk]) < REPOST_DAYS * Story.DAY:
		return
	var n: Dictionary = Talk.notice(store, dialogue.grammar, reason, stage, now ^ reason.hash())
	if n.is_empty():
		return
	posted[pk] = now
	store.town_story["posted"] = posted
	var procs: Array = (bd as Object).get(&"proclamations")
	procs.push_front({"quest_id": "town:%s:%s:%d" % [reason, stage, now], "kind": "town", "source": "town",
		"title": String(n.title), "text": String(n.text), "tick": now, "date": _ChronicleFormat.format_calendar_tick(now),
		"settlement_id": int(session.active_settlement_id), "reason": reason, "stage": stage})
	var cap := int(ValleyQuestBoard.MAX_PROCLAMATIONS)
	if procs.size() > cap:
		procs.resize(cap)


## Player Persons whose slot is not in settlement `sid` now.
func _players_away_from(sid: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _players_away_from_q71(sid)
	ValleyLife.QE("valley_deeds._players_away_from", _qt)
	return _qr


func _players_away_from_q71(sid: int) -> Array:
	var out: Array = []
	var locs: Dictionary = session.get(&"slot_locations") if session.get(&"slot_locations") is Dictionary else {}
	for sl: int in slots:
		if locs.has(sl) and int(locs[sl]) != sid:
			out.append(int(slots[sl]))
	return out


## How often a passer-by's bark is about the town rather than their work: a trouble here, one coming, easing or
## over, and a quiet town (its own small talk).
const TOWN_BARK_CHANCE := {"here": 0.6, "coming": 0.45, "easing": 0.4, "over": 0.25, "": 0.15}


## A passer-by's bark about the town (AmbientBarkGate captions; ValleyResidents.town_line_fn): "" when this one talks
## of their work instead (TOWN_BARK_CHANCE) or has no line short enough. `key` is the resident's key; a drawn resident
## with no Person in Belorgard's store says nothing here.
func town_bark(slot: int, key: String, max_chars: int = 40) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = town_bark_q71(slot, key, max_chars)
	ValleyLife.QE("valley_deeds.town_bark", _qt)
	return _qr


func town_bark_q71(slot: int, key: String, max_chars: int = 40) -> String:
	return String(town_bark_line(slot, key, max_chars).get("text", ""))


## town_bark with what was said: {text, symbol, reason, stage, deed} or {}.
## No bark is said to the slot's player twice in a game day (the session's LineMemory, pool "town"; without one, while
## it is among the slot's last RECENT_BARKS town barks). A passer-by with nothing new to say says nothing.
const RECENT_BARKS := 16


func town_bark_line(slot: int, key: String, max_chars: int = 40) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = town_bark_line_q71(slot, key, max_chars)
	ValleyLife.QE("valley_deeds.town_bark_line", _qt)
	return _qr


func town_bark_line_q71(slot: int, key: String, max_chars: int = 40) -> Dictionary:
	if store == null or max_chars < 8:
		return {}
	var speaker := int(store.person_by_key(StringName(key)))
	if speaker == 0 or (int(store.persons[speaker].flags) & E.P_ALIVE) == 0:
		return {}
	var ms: Array = Story.live_matters(store.town_story, int(store.tick))
	var top := String((ms[0] as Dictionary).stage) if not ms.is_empty() else ""
	var roll := RealmRng.draw_f01(store_seed, speaker, RealmRng.STREAM_CNT_TEXT, int(store.tick), 0x70)
	if roll >= float(TOWN_BARK_CHANCE.get(top, 0.15)):
		return {}
	var pid := person_of(slot)
	var mem: Object = dialogue.memory(pid) if dialogue != null and pid != 0 else null
	if mem != null:
		mem.set_day(int(store.day_of(store.tick)))
	var recent: Array = _recent_barks.get(slot, [])
	var heard := LineMemory.of(session) if session != null else null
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
	return {}


## A line about the town's troubles from the Person `speaker` to `slot`'s player (TownTalk; purpose "bark",
## "greet", "talk", "prices" or "notice"). Uses the slot's DialogueMemory so a line is not said again soon.
## {} when there is nothing to say for that purpose.
func town_line(slot: int, speaker: int, purpose: String, salt: int = 0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = town_line_q71(slot, speaker, purpose, salt)
	ValleyLife.QE("valley_deeds.town_line", _qt)
	return _qr


func town_line_q71(slot: int, speaker: int, purpose: String, salt: int = 0) -> Dictionary:
	if store == null or speaker == 0:
		return {}
	var pid := person_of(slot)
	var mem: Object = dialogue.memory(pid) if dialogue != null and pid != 0 else null
	if mem != null:
		mem.set_day(int(store.day_of(store.tick)))
	var seed := int(store.tick) * 7919 + speaker * 31 + salt + purpose.hash()
	return Talk.line(store, dialogue.grammar if dialogue != null else null, speaker, pid, purpose, seed, mem)


## Advances the Chronicle `days` days and syncs every surface (prices, quests, map, the people). The headless stand-in
## for sleeping until ws4's live clock drives Chronicle ticks.
func advance_days(days: int) -> void:
	var _qt := ValleyLife.QB()
	advance_days_q71(days)
	ValleyLife.QE("valley_deeds.advance_days", _qt)


func advance_days_q71(days: int) -> void:
	if session == null or days <= 0:
		return
	session.chronicle.call(&"advance_days", days)
	session.sync_all()
	sync()


## Follows a clock that moves the Chronicle without sync_all (ws4's LivingClock): its `chronicle_advanced(from, to,
## days)` brings the people up to the tick, its `day_rolled(start, days)` settles the notice board. Duck-typed: any
## node with those signals.
func bind_clock(clock: Object) -> void:
	var _qt := ValleyLife.QB()
	bind_clock_q71(clock)
	ValleyLife.QE("valley_deeds.bind_clock", _qt)


func bind_clock_q71(clock: Object) -> void:
	if clock == null:
		return
	if clock.has_signal(&"chronicle_advanced") and not clock.is_connected(&"chronicle_advanced", _on_clock_advanced):
		clock.connect(&"chronicle_advanced", _on_clock_advanced)
	if clock.has_signal(&"day_rolled") and not clock.is_connected(&"day_rolled", _on_clock_day):
		clock.connect(&"day_rolled", _on_clock_day)


func _on_clock_advanced(_from_tick: int, _to_tick: int, _days: int) -> void:
	var _qt := ValleyLife.QB()
	_on_clock_advanced_q71(_from_tick, _to_tick, _days)
	ValleyLife.QE("valley_deeds._on_clock_advanced", _qt)


func _on_clock_advanced_q71(_from_tick: int, _to_tick: int, _days: int) -> void:
	sync()


func _on_clock_day(_day_start: int, _days: int) -> void:
	var _qt := ValleyLife.QB()
	_on_clock_day_q71(_day_start, _days)
	ValleyLife.QE("valley_deeds._on_clock_day", _qt)


func _on_clock_day_q71(_day_start: int, _days: int) -> void:
	var s := session
	if s != null and s.get(&"quest_board") != null:
		s.quest_board.on_sync({})


## Runs the Chronicle forward `minutes` (to a time of day) and syncs every surface.
func advance_minutes(minutes: int) -> void:
	var _qt := ValleyLife.QB()
	advance_minutes_q71(minutes)
	ValleyLife.QE("valley_deeds.advance_minutes", _qt)


func advance_minutes_q71(minutes: int) -> void:
	if session == null or minutes <= 0:
		return
	session.chronicle.call(&"run_to_tick", chronicle_tick() + minutes)
	session.sync_all()
	sync()


## Runs to the next `hour`:00 (today if it is still ahead, else tomorrow).
func advance_to_hour(hour: int) -> void:
	var _qt := ValleyLife.QB()
	advance_to_hour_q71(hour)
	ValleyLife.QE("valley_deeds.advance_to_hour", _qt)


func advance_to_hour_q71(hour: int) -> void:
	var now := chronicle_tick()
	var target := (now / 1440) * 1440 + hour * 60
	if target <= now:
		target += 1440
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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = record_q71(slot, kind, opts)
	ValleyLife.QE("valley_deeds.record", _qt)
	return _qr


func record_q71(slot: int, kind: StringName, opts: Dictionary = {}) -> Dictionary:
	ensure()
	sync()
	var agent := join_slot(slot)
	reconcile_purse(slot)
	var victim := int(opts.get("victim", 0))
	if String(opts.get("victim_key", "")) != "":
		victim = int(store.person_by_key(StringName(String(opts["victim_key"]))))
	if victim != 0 and not store.persons.has(victim):
		victim = 0
	var pos: Vector3 = opts.get("pos", Vector3.ZERO)
	var observers: Array = opts.get("observers", [])
	var los: Callable = opts.get("los", Callable())
	var wit: Array = Witness.witnesses(store, agent, victim, pos, observers, los, String(opts.get("mode", "")))
	var hid: Array = Witness.hidden_from(store, agent, victim, pos, observers, los, String(opts.get("mode", ""))).filter(func(h: int) -> bool: return h > 0)   # cloud WE: the weather hid it from these
	wit = enter_guests(observers, wit, Judge.is_crime(kind))
	# Cloud X B2 law (ValleyLaw): a disguised agent is seen, but only someone close knows the face under the hood; a
	# deed nobody can put a name to is journaled with no agent (witnessed, not identified).
	var law: ValleyLaw = ValleyLaw.of(session) if session != null else null
	# Cloud X stealth (`by_stealth`: a purse lifted, a chest emptied): its victim knows the thief only if he noticed him
	# (the witness rule asked of him alone, or `caught`: he felt the hand). Seen by nobody, it is journaled with no agent:
	# he misses his things later (ValleyThiefLife) and nobody has a name for the watch.
	var stealth := bool(opts.get("by_stealth", false))
	var caught := bool(opts.get("caught", false))
	if stealth and victim != 0 and not caught:
		caught = not Witness.witnesses(store, agent, 0, pos, observers.filter(func(o: Dictionary) -> bool: return int(o.get("id", 0)) == victim), los, String(opts.get("mode", ""))).is_empty()
	if stealth and caught and victim != 0:
		wit = ([victim] + wit).slice(0, 8)
	var ident: Dictionary = law.identify(slot, kind, pos, observers, wit, StringName(String(opts.get("subkind", "")))) if law != null else {"identified": true, "by": wit}
	if stealth and wit.is_empty():
		ident = {"identified": false, "by": [], "unseen": true}
	var named := agent if bool(ident.get("identified", true)) else 0
	var place := law.place_here() if law != null else 0          # in a town of the country it was done in that town
	if place == 0:
		place = int(store.place_by_key(StringName(String(opts.get("place_key", "")))))
	if place == 0:
		place = int(store.venue)
	var targets: Array = [victim] if victim != 0 else []
	var flags := int(opts.get("flags", 0))
	if stealth and not caught:
		flags |= E.DF_UNSEEN_BY_VICTIM
	# A fire's victim is seldom there: one who does not see the act (the witness rule itself, asked of them alone) has
	# no name for the watch in the night. Where the walked town gives real sight lines only.
	if kind == &"Arson" and victim != 0 and los.is_valid() \
			and Witness.witnesses(store, agent, 0, pos, observers.filter(func(o: Dictionary) -> bool: return int(o.get("id", 0)) == victim), los, String(opts.get("mode", ""))).is_empty():
		flags |= E.DF_UNSEEN_BY_VICTIM
	var payload: Array = [int(opts.get("coin", 0)), flags]
	var d: Dictionary = Witness.deed(String(kind), named, targets, place, float(opts.get("magnitude", 1.0)), wit,
		2 if not wit.is_empty() else 1, payload, slot, String(opts.get("subkind", "")), next_seq())
	store.submit_deed(d)
	store.advance_ticks(0)                      # applied now, on the Chronicle's minute
	reconcile_purse(slot)                       # coin the deed moved (a theft, a gift) lands in the one purse
	var ev_id := _last_deed_event(named if named != 0 else victim, E.deed_kind(kind))   # (with no agent its victim is its first actor)
	barks.on_deed(d)
	_tell(String(opts.get("report_to", "")), ev_id, agent)
	var ch_kind := String(opts.get("chronicle", ""))
	var ch_res := _chronicle_deed(slot, ch_kind, opts, ev_id)
	var rec := {
		"ok": true, "slot": slot, "kind": String(kind), "subkind": String(opts.get("subkind", "")), "agent": agent,
		"victim": victim, "witnesses": wit.duplicate(), "event": ev_id, "place": place, "pos": pos,
		"tick": int(store.tick), "chronicle": ch_kind, "chronicle_ok": bool(ch_res.get("ok", ch_kind == "")),
		"chronicle_result": ch_res, "identified": bool(ident.get("identified", true)), "identified_by": ident.get("by", wit),
		"weather_hid": hid, "caught": stealth and caught,
	}
	if bool(opts.get("cries", false)):
		rec["cries"] = true                  # the victim caught them at it (ValleyLawTowns.business_deed)
	if law != null:
		law.on_deed(slot, rec, observers)    # a named crime posts its bounty and the hue and cry reaches the watch
	remember(rec)
	deed_recorded.emit(rec)
	return rec


## Of the observer rows `observers`, whoever is not in the store yet (an id below 0: a town of the country's own people,
## ValleyLawTowns) and saw the deed (`wit`), or on a `crime` keeps that town's watch, is entered in it; their rows and the
## returned witnesses (8 at most) carry the id they have from then on.
static func enter_guests(observers: Array, wit: Array, crime: bool) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = enter_guests_q71(observers, wit, crime)
	ValleyLife.QE("valley_deeds.enter_guests", _qt)
	return _qr


static func enter_guests_q71(observers: Array, wit: Array, crime: bool) -> Array:
	if not observers.any(func(o: Dictionary) -> bool: return int(o.get("id", 0)) < 0):
		return wit
	var out := wit.slice(0, 8)
	for o: Dictionary in observers:
		var id := int(o.get("id", 0))
		if id >= 0 or not o.has("enrol") or not (out.has(id) or crime and bool(o.get("watch", false))):
			continue
		o["id"] = int((o["enrol"] as Callable).call())
		if out.has(id):
			out[out.find(id)] = int(o["id"])
	out.sort()
	return out


## What passes between two people talking (a purse, a threat) is seen by whoever stands this close and looks, not by
## the whole square.
const TALK_SEEN_M := 6.0
var eyes: Dictionary = {}               # slot -> Callable() -> {pos, observers, los}: the walked town's sight lines (scene)


func _look(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _look_q71(slot)
	ValleyLife.QE("valley_deeds._look", _qt)
	return _qr


func _look_q71(slot: int) -> Dictionary:
	var f: Callable = eyes.get(slot, Callable())
	return f.call() if f.is_valid() else {}


## DialogueService.witness_fn: who sees what the player does in a talk. Without a walked town: the people's own
## schedule, as before.
func talk_witnesses(agent: int, target: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = talk_witnesses_q71(agent, target)
	ValleyLife.QE("valley_deeds.talk_witnesses", _qt)
	return _qr


func talk_witnesses_q71(agent: int, target: int) -> Array:
	var e := _look(int(store.slot_of(agent)))
	if e.is_empty():
		return dialogue.venue_witnesses(agent, target)
	var at: Vector3 = e.pos
	var near := (e.observers as Array).filter(func(o: Dictionary) -> bool: return int(o.id) > 0 and Vector2(o.pos.x - at.x, o.pos.z - at.z).length() <= TALK_SEEN_M)
	return Witness.witnesses(store, agent, target, at, near, e.los)


## DialogueService.stake_fn: what `npc` could tell of the player's crimes (ValleyLaw.silence_stake).
func talk_stake(player: int, npc: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_stake_q71(player, npc)
	ValleyLife.QE("valley_deeds.talk_stake", _qt)
	return _qr


func talk_stake_q71(player: int, npc: int) -> Dictionary:
	var law: ValleyLaw = ValleyLaw.of(session) if session != null else null
	var slot := int(store.slot_of(player))
	if law == null or slot < 0:
		return {}
	reconcile_purse(slot)
	return law.silence_stake(slot, npc)


## DialogueService.silence_fn: the Bribe or Threaten just submitted lands now, the coin leaves the one purse, and a
## try that somebody told of or saw is charged like any crime. Returns what the player is told.
func silence_answered(player: int, npc: int, verb: String, ok: bool, told: bool, stake: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = silence_answered_q71(player, npc, verb, ok, told, stake)
	ValleyLife.QE("valley_deeds.silence_answered", _qt)
	return _qr


func silence_answered_q71(player: int, npc: int, verb: String, ok: bool, told: bool, stake: Dictionary) -> String:
	store.advance_ticks(0)
	var slot := int(store.slot_of(player))
	reconcile_purse(slot)
	if not ok and not told:
		return ""
	var kind := &"Bribe" if verb == "bribe" else &"Threaten"
	var ev_id := _last_deed_event(player, E.deed_kind(kind))
	var wit: Array = [npc] if told else []
	var ids: Array = store.persons.keys()
	ids.sort()
	for id: int in ids:
		if id != npc and not store.is_player(id) and int(store.info_row(id, ev_id).get("hops", -1)) == 0:
			wit.append(id)
	var e := _look(slot)
	var rec := {"ok": true, "slot": slot, "kind": String(kind), "subkind": "silence" if ok else "refused", "agent": player,
		"victim": npc, "witnesses": wit, "event": ev_id, "place": int(store.venue), "pos": e.get("pos", Vector3.ZERO),
		"tick": int(store.tick), "chronicle": "", "chronicle_ok": true, "chronicle_result": {}, "identified": true, "identified_by": wit}
	var law := ValleyLaw.of(session)
	law.on_deed(slot, rec, e.get("observers", []))
	remember(rec)
	deed_recorded.emit(rec)
	return law.silence_told(slot, rec, stake)


## The deed log keeps the newest LOG_KEEP records (the walked valley's soak, docs/WORLD_VITALITY.md section P2: it
## grew by 120 KB of save in a year of play, each record carrying its Chronicle consequences). Each record has its
## own `seq`, the deed's bubble_seq, so the numbering goes on past the trim.
const LOG_KEEP := 32


## The bubble_seq of the next deed recorded here.
func next_seq() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = next_seq_q71()
	ValleyLife.QE("valley_deeds.next_seq", _qt)
	return _qr


func next_seq_q71() -> int:
	if log.is_empty():
		return 1
	return int((log.back() as Dictionary).get("seq", log.size())) + 1


## Appends `rec` to the deed log with its seq, dropping the oldest records past LOG_KEEP.
func remember(rec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	remember_q71(rec)
	ValleyLife.QE("valley_deeds.remember", _qt)


func remember_q71(rec: Dictionary) -> void:
	rec["seq"] = next_seq()
	log.append(rec)
	if log.size() > LOG_KEEP:
		log = log.slice(log.size() - LOG_KEEP)


## `told_key` (a Person key) hears of event `ev_id` from `teller` at once: told openly, it is no secret any more.
func _tell(told_key: String, ev_id: int, teller: int) -> void:
	var _qt := ValleyLife.QB()
	_tell_q71(told_key, ev_id, teller)
	ValleyLife.QE("valley_deeds._tell", _qt)


func _tell_q71(told_key: String, ev_id: int, teller: int) -> void:
	if told_key == "" or ev_id == 0:
		return
	var to_id := int(store.person_by_key(StringName(told_key)))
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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _chronicle_deed_q71(slot, ch_kind, opts, ev_id)
	ValleyLife.QE("valley_deeds._chronicle_deed", _qt)
	return _qr


func _chronicle_deed_q71(slot: int, ch_kind: String, opts: Dictionary, ev_id: int) -> Dictionary:
	var ch_res := {}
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
	return ch_res


func _last_deed_event(agent: int, deed_kind: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _last_deed_event_q71(agent, deed_kind)
	ValleyLife.QE("valley_deeds._last_deed_event", _qt)
	return _qr


func _last_deed_event_q71(agent: int, deed_kind: int) -> int:
	var best := 0
	for id in store.events_since(0, {"kind": "Deed"}, 4096):  # l10n: ok (kinds of deeds, as the Chronicle files them)
		var ev: Dictionary = store.event(int(id))
		if int(ev.get("deed_kind", -1)) == deed_kind and not (ev.actors as Array).is_empty() and int(ev.actors[0][0]) == agent:
			best = maxi(best, int(id))
	return best


## Cloud SK: the coin a stall theft of `coin` takes for `slot` (x roguery.lift_mult; the keeper's purse still caps it).
static func lift_coin(p_session: Object, slot: int, coin: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = lift_coin_q71(p_session, slot, coin)
	ValleyLife.QE("valley_deeds.lift_coin", _qt)
	return _qr


static func lift_coin_q71(p_session: Object, slot: int, coin: int) -> int:
	var bk := SkillBook.of(p_session) if p_session != null else null
	return roundi(float(coin) * (bk.fx(slot, "roguery.lift_mult") if bk != null else 1.0))


## Lifting goods from a market stall: Theft from its keeper (the nearest stall-keeper in `observers`).
## `who` {keeper: Person id, flags}: a stall whose keeper the caller knows (a country town's, ValleyLawTowns).
func steal_from_stall(slot: int, pos: Vector3, observers: Array, los: Callable = Callable(), coin: int = -1, who: Dictionary = {}) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = steal_from_stall_q71(slot, pos, observers, los, coin, who)
	ValleyLife.QE("valley_deeds.steal_from_stall", _qt)
	return _qr


func steal_from_stall_q71(slot: int, pos: Vector3, observers: Array, los: Callable = Callable(), coin: int = -1, who: Dictionary = {}) -> Dictionary:
	ensure()
	var keeper := int(who.get("keeper", 0))
	if keeper == 0:
		keeper = People.stall_keeper_near(store, observers, pos)
	if keeper == 0:
		return {"ok": false, "error": "no stall-keeper within reach"}
	var till := int(store.persons[keeper].wealth / E.FX_ONE)
	# What a grab takes is a share of what the stall holds (AUDIT_1 item 9: 4 coppers against a fine of 22 was no
	# risk worth taking), bounded THEFT_COIN..THEFT_MAX_COIN; a caller may name the coin.
	if coin < 0:
		coin = clampi(till / THEFT_SHARE, THEFT_COIN, THEFT_MAX_COIN)
	var take := mini(lift_coin(session, slot, coin), till)   # cloud SK: roguery.lift_mult
	if take <= 0:
		return {"ok": false, "error": "nothing worth lifting"}
	var rec := record(slot, &"Theft", {"victim": keeper, "pos": pos, "observers": observers, "los": los,
		"magnitude": 0.6, "coin": take, "subkind": "stall", "place_key": "market", "flags": int(who.get("flags", 0))})
	# The Theft deed moved the coin in Belorgard's ledger (keeper -> player); record() carried it into the purse. A
	# thief nobody could name (ValleyLaw: disguised, nobody close) took it from the keeper to no one: it is added here.
	var named := bool(rec.get("identified", true))
	_pack_adjust(slot, 0 if named else take, 0, ScreenWords.w("valley.deeds.lifted_from_a_stall"), ScreenWords.w("valley.deeds.you_took_from_s_stall", {"money": VoiceWords.money(take), "store": store.first_name(keeper)}))
	rec["coin"] = take
	var law: ValleyLaw = ValleyLaw.of(session) if session != null else null
	if law != null:
		rec["goods"] = law.lift_goods(slot, store.display_name(keeper))   # the wares go in the pack, marked stolen
	# cloud SK: unhooded and unnamed (roguery.name_range_mult): nobody who saw stood near enough to know you.
	var unnamed_line := ScreenWords.w("valley.deeds.under_the_hood_nobody_knows") if law != null and law.disguised(slot) else ScreenWords.w("valley.deeds.nobody_who_saw_stood_near")
	caption.emit(ScreenWords.w("valley.deeds.you_lift_from_s_stall", {"money": VoiceWords.money(take), "store": store.first_name(keeper)}) + ("" if named else unnamed_line), "deed")
	return rec


## Cloud X stealth: what was taken unseen or felt (`rec` of a `by_stealth` record) reaches the purse: a named theft's coin
## moved with the deed, an unnamed one's went from its owner to nobody and is added here.
func pocket_coin(rec: Dictionary, coin: int, title: String, body: String) -> void:
	var _qt := ValleyLife.QB()
	pocket_coin_q71(rec, coin, title, body)
	ValleyLife.QE("valley_deeds.pocket_coin", _qt)


func pocket_coin_q71(rec: Dictionary, coin: int, title: String, body: String) -> void:
	_pack_adjust(int(rec.get("slot", 0)), 0 if bool(rec.get("identified", true)) else coin, 0, title, body)


## Cloud X stealth: the night watchman walks the town with his lantern and was nobody in the people's store, so he saw
## and told nothing: every theft by night was free. He joins it the first time the town is drawn, by the name he goes by.
const NIGHT_WATCH_KEY := &"night_watch"
var _watch_store := 0


func know_night_watch(residents: Object) -> void:
	var _qt := ValleyLife.QB()
	know_night_watch_q71(residents)
	ValleyLife.QE("valley_deeds.know_night_watch", _qt)


func know_night_watch_q71(residents: Object) -> void:
	if store == null or residents == null or not is_instance_valid(residents) or _watch_store == hash([store.get_instance_id(), store.extra.size()]):
		return
	var a: Object = residents.call(&"agent", String(NIGHT_WATCH_KEY))
	if a == null:
		return
	_watch_store = hash([store.get_instance_id(), store.extra.size()])      # (a load may have brought the people without him)
	if int(store.person_by_key(NIGHT_WATCH_KEY)) != 0:
		return
	var nm := String(a.get(&"speaker"))
	var home := int(store.place_by_key(&"jail"))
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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = burn_granary_q71(slot, pos, observers, los, gutted)
	ValleyLife.QE("valley_deeds.burn_granary", _qt)
	return _qr


func burn_granary_q71(slot: int, pos: Vector3, observers: Array, los: Callable = Callable(), gutted := false) -> Dictionary:
	var st: Dictionary = session.get_structure_state(0) if session != null else {}
	if bool(st.get("granary_burned", false)):
		return {"ok": false, "error": "the granary is already ash"}
	var why := WeatherActs.thatch_refuses(session) if not gutted else &""
	if why != &"":
		var tried := record(slot, &"Vandalism", {"victim_key": "wendel_marsh", "pos": pos, "observers": observers, "los": los,
			"magnitude": 0.5, "subkind": "smoulder", "place_key": "granary"})
		tried["smoulder"] = true
		caption.emit(ThemeData.word("granary.smoulder_" + String(why), ScreenWords.w(SMOULDER[why])), "deed")
		return tried
	var rec := record(slot, &"Arson", {"victim_key": "wendel_marsh", "pos": pos, "observers": observers, "los": los,
		"magnitude": 1.6, "subkind": "granary", "place_key": "granary", "chronicle": "burn_granary", "pct": 90})
	var unseen := (rec.get("witnesses", []) as Array).is_empty()
	caption.emit(ScreenWords.w("valley.deeds.flame_takes_the_thatch_of_the") + (ScreenWords.w("valley.deeds.nobody_saw_you_set_it_its_light") if unseen else ""), "deed")
	return rec


## Giving grain to the granary: a Gift to the town (Wendel keeps the tithe barn) + the Chronicle's DEED_DELIVER_GOODS.
## Needs grain in the player's pack (bought at the market) unless `free` (tools).
func deliver_grain(slot: int, pos: Vector3, observers: Array, measures: int = -1, free: bool = false) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = deliver_grain_q71(slot, pos, observers, measures, free)
	ValleyLife.QE("valley_deeds.deliver_grain", _qt)
	return _qr


func deliver_grain_q71(slot: int, pos: Vector3, observers: Array, measures: int = -1, free: bool = false) -> Dictionary:
	var have := pack_grain(slot)
	var n := have if measures < 0 else mini(measures, have)
	if free:
		n = maxi(measures, 1)
	if n <= 0:
		return {"ok": false, "error": "you carry no grain"}
	if not free:
		_pack_adjust(slot, 0, -n, ScreenWords.w("valley.deeds.grain_given_to_the_granary"), ScreenWords.w("valley.deeds.you_gave_measures_of_grain_to", {"n": int(n)}))
	var rec := record(slot, &"Gift", {"victim_key": "wendel_marsh", "pos": pos, "observers": observers,
		"magnitude": 1.2, "subkind": "grain", "place_key": "granary", "chronicle": "deliver_grain", "amount": maxi(400, n * 400)})
	rec["measures"] = n
	caption.emit(ScreenWords.w("valley.deeds.you_stack_measures_of_grain", {"n": int(n)}), "deed")
	return rec


## A crag bandit falls to the player (valley_combat_encounters `combat_hit` with defeated): Kill of an outlaw. The
## captain's death is the M4 deed: the watch captain hears it from the player, and the Chronicle's
## DEED_KILL_BANDIT_CAPTAIN clears the road.
func bandit_slain(slot: int, combat_id: String, pos: Vector3, observers: Array = []) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = bandit_slain_q71(slot, combat_id, pos, observers)
	ValleyLife.QE("valley_deeds.bandit_slain", _qt)
	return _qr


func bandit_slain_q71(slot: int, combat_id: String, pos: Vector3, observers: Array = []) -> Dictionary:
	if not (combat_id in BANDIT_KEYS):
		return {"ok": false, "error": "not one of the crag bandits"}
	ensure()
	var victim := int(store.person_by_key(StringName(combat_id)))
	if victim != 0 and (int(store.persons[victim].flags) & E.P_ALIVE) == 0:
		return {"ok": false, "error": "already dead"}
	var captain := combat_id == CAPTAIN_KEY
	var opts := {"victim": victim, "pos": pos, "observers": observers, "magnitude": 1.4 if captain else 0.8,
		"subkind": "bandit_captain" if captain else "bandit", "place_key": "crag", "flags": E.DF_SELF_DEFENCE}
	if captain:
		opts["chronicle"] = "kill_bandit_captain"
		opts["report_to"] = WATCH_CAPTAIN_KEY
	var rec := record(slot, &"Kill", opts)
	if victim != 0:
		store.persons[victim].flags = int(store.persons[victim].flags) & ~E.P_ALIVE
		store.persons[victim].death_tick = int(store.tick)
		store._touch("persons", victim)
	if captain:
		caption.emit(ScreenWords.w("valley.deeds.gorm_ironhand_captain_of_the"), "deed")
	return rec


## `slot`'s player emptied the den whose beasts hunt round the town (ValleyPlaces.clear_nest): the Chronicle's den is
## empty too, and the notice that asks for help against its beasts is answered (cloud PR, chronicle/src/lairs.cpp).
func den_cleared(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = den_cleared_q71(slot)
	ValleyLife.QE("valley_deeds.den_cleared", _qt)
	return _qr


func den_cleared_q71(slot: int) -> Dictionary:
	ensure()
	return _chronicle_deed(slot, "clear_lair", {}, 0)


## Whether the crag captain still lives in Belorgard's store (his Person; true when he has none yet).
func captain_alive() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = captain_alive_q71()
	ValleyLife.QE("valley_deeds.captain_alive", _qt)
	return _qr


func captain_alive_q71() -> bool:
	ensure()
	var cid := int(store.person_by_key(StringName(CAPTAIN_KEY)))
	return cid == 0 or (int(store.persons[cid].flags) & E.P_ALIVE) != 0


## The crag captain killed by one of `slot`'s war band (ValleyWarBand._on_ally_hit): the band already journaled the
## Kill deed with the member's Person (`agent`) as agent; this is the rest of the M4 deed, for the band's leader's slot:
## the leader reports it to the watch captain, and the Chronicle's DEED_KILL_BANDIT_CAPTAIN (the captain quest, the
## cleared road, the consequence record) is done for `slot`. The deed_history entry names the member as agent.
## Call it only when the captain was alive before the blow (captain_alive()).
func band_slew_captain(slot: int, agent: int, pos: Vector3, member_id: String = "") -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = band_slew_captain_q71(slot, agent, pos, member_id)
	ValleyLife.QE("valley_deeds.band_slew_captain", _qt)
	return _qr


func band_slew_captain_q71(slot: int, agent: int, pos: Vector3, member_id: String = "") -> Dictionary:
	ensure()
	sync()
	var leader := join_slot(slot)
	var victim := int(store.person_by_key(StringName(CAPTAIN_KEY)))
	if victim != 0 and store.persons.has(victim) and (int(store.persons[victim].flags) & E.P_ALIVE) != 0:
		store.persons[victim].flags = int(store.persons[victim].flags) & ~E.P_ALIVE
		store.persons[victim].death_tick = int(store.tick)
		store._touch("persons", victim)
	var ev_id := _last_deed_event(agent, E.deed_kind(&"Kill")) if agent != 0 else 0
	_tell(WATCH_CAPTAIN_KEY, ev_id, leader)
	var ch_res := _chronicle_deed(slot, "kill_bandit_captain", {}, ev_id)
	if bool(ch_res.get("ok", false)) and session != null:
		for i in range(session.deed_history.size() - 1, -1, -1):
			var dh: Dictionary = session.deed_history[i]
			if int(dh.get("player_slot", -1)) == slot and String(dh.get("deed", "")) == "kill_bandit_captain":
				dh["agent_person"] = agent
				dh["by_band_member"] = member_id
				break
	var place := int(store.place_by_key(&"crag"))
	var rec := {
		"ok": true, "slot": slot, "kind": "Kill", "subkind": "bandit_captain", "agent": agent, "leader": leader,  # l10n: ok (kinds of deeds, as the Chronicle files them)
		"by_band_member": member_id, "victim": victim, "witnesses": [], "event": ev_id,
		"place": place if place != 0 else int(store.venue), "pos": pos, "tick": int(store.tick),
		"chronicle": "kill_bandit_captain", "chronicle_ok": bool(ch_res.get("ok", false)), "chronicle_result": ch_res,
	}
	remember(rec)
	deed_recorded.emit(rec)
	caption.emit(ScreenWords.w("valley.deeds.gorm_ironhand_captain_of_the_2"), "deed")
	return rec


# ------------------------------------------------------------------ what the town says and does

## What `speaker_key` says on opening a conversation with `slot`'s player: {lines, deed_line, hops, source,
## source_name}. A conversation is a real one (it marks the fact as mentioned), so call it once per check.
func opener(slot: int, speaker_key: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = opener_q71(slot, speaker_key)
	ValleyLife.QE("valley_deeds.opener", _qt)
	return _qr


func opener_q71(slot: int, speaker_key: String) -> Dictionary:
	ensure()
	var pid := join_slot(slot)
	var npc := int(store.person_by_key(StringName(speaker_key)))
	if npc == 0:
		return {}
	var r: Dictionary = dialogue.choose(pid, npc, "open")
	dialogue.choose(pid, npc, "farewell")
	var lines: Array = []
	var deed_line := ""
	for l: Dictionary in r.get("lines", []):
		lines.append(String(l.text))
		if String(l.kind) == "deed" and deed_line == "":
			deed_line = String(l.text)
	var fact := fact_about_player(slot, npc)
	return {"speaker": speaker_key, "speaker_name": store.display_name(npc), "lines": lines, "deed_line": deed_line,
		"hops": int(fact.get("hops", -1)), "source": int(fact.get("source", 0)),
		"source_name": store.display_name(int(fact.source)) if int(fact.get("source", 0)) != 0 else "",
		"menu": (r.get("menu", []) as Array).map(func(m): return String(m.id))}


## The newest memory `npc` holds of a deed by `slot`'s player: the Info row plus its event.
func fact_about_player(slot: int, npc: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = fact_about_player_q71(slot, npc)
	ValleyLife.QE("valley_deeds.fact_about_player", _qt)
	return _qr


func fact_about_player_q71(slot: int, npc: int) -> Dictionary:
	var pid := person_of(slot)
	var best := {}
	for row: Dictionary in store.info_of(npc):
		var ev: Dictionary = store.event(int(row.event))
		if ev.is_empty() or int(ev.kind) != E.event_kind(&"Deed"):
			continue
		if (ev.actors as Array).is_empty() or int(ev.actors[0][0]) != pid:
			continue
		if best.is_empty() or int(row.event) > int(best.event):
			best = row.duplicate()
	return best


## Everyone who has heard of the player's deeds second-hand (hops >= 1, a named source), in id order.
func second_hand_holders(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = second_hand_holders_q71(slot)
	ValleyLife.QE("valley_deeds.second_hand_holders", _qt)
	return _qr


func second_hand_holders_q71(slot: int) -> Array:
	var out: Array = []
	var ids: Array = store.persons.keys()
	ids.sort()
	for id: int in ids:
		if store.is_player(id):
			continue
		var f := fact_about_player(slot, id)
		if not f.is_empty() and int(f.hops) >= 1 and int(f.source) != 0:
			out.append({"id": id, "key": String(store.extra[id].get("key", "")), "hops": int(f.hops),
				"source": int(f.source), "source_name": store.display_name(int(f.source)),
				"guard": store.token(int(store.persons[id].role)) == &"role.guard"})
	return out


## The watch member holding an arrest goal on `slot`'s player: {guard, guard_key, guard_name, cause, here} or {}. `here`: he
## keeps the watch where the player stands (one who does comes before any other).
func arrest_goal(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = arrest_goal_q71(slot)
	ValleyLife.QE("valley_deeds.arrest_goal", _qt)
	return _qr


func arrest_goal_q71(slot: int) -> Dictionary:
	if store == null:
		return {}
	var pid := person_of(slot)
	var ids: Array = store.goals.keys()
	ids.sort()
	var law: ValleyLaw = ValleyLaw.of(session) if session != null else null
	var out := {}
	for g: int in ids:
		var gl: Dictionary = store.goals[g]
		if StringName(gl.get("goal", "")) == &"arrest" and int(gl.get("target", 0)) == pid:
			var local := law == null or law.is_local_guard(g)
			if local or out.is_empty():
				out = {"guard": g, "guard_key": String(store.extra[g].get("key", "")), "guard_name": store.display_name(g),
					"cause": int(gl.get("cause", 0)), "here": local}
			if local:
				break
	return out


## The arrest conversation: "open" (the guard's challenge and menu), then "pay" | "jail" | "resist".
## The fine is paid from the one purse (ValleySurfaces, ws7): the player's Person wealth is set to the purse first, so
## the guard asks only what the purse can pay, and the coin the people's ledger hands to the watch is taken from the
## purse (and every mirror of it) after. Also returns {fine, purse, affordable, paid}.
func arrest_choice(slot: int, choice: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = arrest_choice_q71(slot, choice)
	ValleyLife.QE("valley_deeds.arrest_choice", _qt)
	return _qr


func arrest_choice_q71(slot: int, choice: String) -> Dictionary:
	var g := arrest_goal(slot)
	if g.is_empty():
		return {"ok": false, "error": "nobody is after you"}
	var pid := person_of(slot)
	var before := reconcile_purse(slot)
	var fine: int = dialogue.arrest_fine(int(g.cause))
	# The one wanted record (ValleyLaw): the watch names every charge the town can put to you and asks their fine;
	# paying answers exactly those charges.
	var law: ValleyLaw = ValleyLaw.of(session) if session != null else null
	var sheet: Array = []
	if law != null:
		law.sync_warrant(slot)
		law.charge_known(slot)
		sheet = law.charges_here(slot)
		if not sheet.is_empty():
			fine = maxi(1, law.fine_due(slot, sheet))
	var sheet_fine := fine
	var words := law.charge_words(slot, sheet) if law != null and not sheet.is_empty() else ""
	if words == "":                              # no sheet: the warrant's own crime
		words = Judge.charge_word(store, store.event(int(g.cause)))
	dialogue.arrest_fine_fn = (func(_p: int, _c: int) -> int: return sheet_fine) if not sheet.is_empty() else Callable()
	dialogue.arrest_charge_fn = func(_p: int, _c: int) -> String: return words
	var own: Dictionary = store.settlement_info
	if law != null and law.here_sid() != 0:                      # "we don't draw steel in ...": the guard's own town, and its law
		store.settlement_info = own.merged({"name": law.here_name(), "ruler": ScreenWords.w("valley.deeds.the_law_of", {"town": law.here_name()})}, true)
	var r: Dictionary = dialogue.choose(pid, int(g.guard), "open" if choice == "open" else "arrest:" + choice)
	store.settlement_info = own
	dialogue.arrest_fine_fn = Callable()
	dialogue.arrest_charge_fn = Callable()
	store.advance_ticks(0)
	var after := reconcile_purse(slot)
	var paid := choice == "pay" and String(r.get("outcome", "")) == "fined"
	if paid:
		_pack_adjust(slot, 0, 0, ScreenWords.w("valley.deeds.paid_the_watchs_fine"), ScreenWords.w("valley.deeds.you_paid_to_of_the_watch_and", {"money": VoiceWords.money(fine), "g": String(g.guard_name)}))
	var have := after if after >= 0 else int(store.persons[pid].wealth) / E.FX_ONE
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
	var _qt := ValleyLife.QB()
	var _qr: int = purse_coin_q71(slot)
	ValleyLife.QE("valley_deeds.purse_coin", _qt)
	return _qr


func purse_coin_q71(slot: int) -> int:
	var s := session
	if s == null or s.get(&"surfaces") == null or not s.surfaces.has_player(slot):
		return -1
	return int(s.surfaces.coin_of(slot))


## Makes the player's Person wealth the purse again without carrying anything: for writes to it that are not money
## changing hands (WS2's OPENING seeds it with the background's coin, which in the valley is the purse).
func adopt_purse(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = adopt_purse_q71(slot)
	ValleyLife.QE("valley_deeds.adopt_purse", _qt)
	return _qr


func adopt_purse_q71(slot: int) -> int:
	_purse_base.erase(slot)
	return reconcile_purse(slot)


## Keeps the player's Person wealth in Belorgard's store in step with the one purse. Coin the people's ledger moved
## since the last call (a theft, a gift, a bribe, a fine handed to the watch) is carried into the purse once, as a
## delta; then the Person's wealth is set to the purse again. Returns the purse (cp), or -1 without one.
func reconcile_purse(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = reconcile_purse_q71(slot)
	ValleyLife.QE("valley_deeds.reconcile_purse", _qt)
	return _qr


func reconcile_purse_q71(slot: int) -> int:
	if store == null or not slots.has(slot):
		return -1
	var c := purse_coin(slot)
	var pid := int(slots[slot])
	if c < 0 or not store.persons.has(pid):
		return -1
	if _purse_store != store.get_instance_id():
		_purse_base.clear()
		_purse_store = store.get_instance_id()
	var w := int(store.persons[pid].wealth)
	if _purse_base.has(slot):
		var delta := (w - posmod(w, E.FX_ONE)) / E.FX_ONE - int(_purse_base[slot])
		if delta != 0:
			session.surfaces.credit_coin(slot, delta)
			if session.get(&"purse") != null:
				session.purse.reconcile(slot)
			c = purse_coin(slot)
	if w != c * E.FX_ONE:
		store.persons[pid].wealth = c * E.FX_ONE
		store._touch("persons", pid)
	_purse_base[slot] = c
	return c


# ------------------------------------------------------------------ the granary, as voxels

## The tithe granary's voxels in the condition the session's structure state gives (FireDamagePass over the same
## M4StructureBuilder granary the town draws): {state, hash, counts}. Cached per state.
func granary_voxels(settlement_id: int = 0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = granary_voxels_q71(settlement_id)
	ValleyLife.QE("valley_deeds.granary_voxels", _qt)
	return _qr


func granary_voxels_q71(settlement_id: int = 0) -> Dictionary:
	var st: Dictionary = session.get_structure_state(settlement_id) if session != null else {}
	var state := Damage.state_for(bool(st.get("granary_burned", false)), int(st.get("granary_condition", 100)))
	if _granary_cache.has(state):
		return _granary_cache[state]
	var craft := Craft.new()
	var grown: Dictionary = craft.grow_structure("granary", GRANARY_SEED, {"biome": "temperate_meadow", "culture": "hearthfolk"})
	var vol: VoxelVolume = grown["vol"]
	var pal: VoxelPalette = vol.get_meta(&"m4_palette") if vol.has_meta(&"m4_palette") else craft.pal
	var prof: Dictionary = M4BiomeData.profile(&"temperate_meadow", &"hearthfolk")
	var counts := Damage.apply(vol, pal, Damage.groups_for(prof.get("materials", {}), pal), state, GRANARY_SEED)
	var out := {"state": String(state), "hash": Damage.voxel_hash(vol), "counts": counts, "condition": int(st.get("granary_condition", 100))}
	_granary_cache[state] = out
	return out


# ------------------------------------------------------------------ the player's pack

func pack_grain(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = pack_grain_q71(slot)
	ValleyLife.QE("valley_deeds.pack_grain", _qt)
	return _qr


func pack_grain_q71(slot: int) -> int:
	if session == null or not session.surfaces.has_player(slot):
		return 0
	return int((session.surfaces.player_state(slot).inventory as Dictionary).get(&"grain", 0))


## Coin and grain moved by a deed (no CommandOps op carries "give to the granary" or "lift from a stall" yet), and a
## journal line through the journaled `add_journal` op.
func _pack_adjust(slot: int, coin_delta: int, grain_delta: int, title: String, body: String) -> void:
	var _qt := ValleyLife.QB()
	_pack_adjust_q71(slot, coin_delta, grain_delta, title, body)
	ValleyLife.QE("valley_deeds._pack_adjust", _qt)


func _pack_adjust_q71(slot: int, coin_delta: int, grain_delta: int, title: String, body: String) -> void:
	if session == null or not session.surfaces.has_player(slot):
		return
	var p: Dictionary = session.surfaces._players[slot]
	p.coin = maxi(0, int(p.coin) + coin_delta)
	var inv: Dictionary = p.inventory
	inv[&"grain"] = maxi(0, int(inv.get(&"grain", 0)) + grain_delta)
	session.surfaces.submit(slot, &"add_journal", {kind = &"deed", title = title, body = body})
	session.surfaces.flush()
	if session.get(&"purse") != null:
		session.purse.reconcile(slot)          # the ledger's coin and grain stacks follow the purse (ws7)
