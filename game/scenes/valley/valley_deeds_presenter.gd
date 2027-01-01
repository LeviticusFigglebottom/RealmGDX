class_name ValleyDeedsPresenter
extends Node
## The valley's deed and quest surfaces for one player slot (WS5; docs/slice/ws5-deeds/README.md). Scene glue only:
## the logic is ValleyDeeds and ValleyQuestBoard on the session.
##   - `try_interact(pos)` (one line in LivingValley.action_context_interact): the tithe granary (set it alight, give
##     grain), Belorgard's notice board (posted work with its clock, accept, proclamations), a market stall (browse, or
##     lift something while the keeper looks away). Each is a question on the shared interaction card.
##   - `on_combat_hit(hit)` (one line in LivingValley._on_combat_hit): a crag bandit falling is a Kill deed; the
##     captain's is the M4 deed.
##   - `tick(dt)` : crime barks from the witnesses, the watch coming for a wanted player (the guard walks to them,
##     ValleyWatchPursuit, and the arrest card opens at 3 m), and new
##     proclamations announced as they are posted.
## Witnesses are the drawn residents (ValleyResidents agents) by facing cone, hearing and a physics ray.

signal deed_done(rec: Dictionary)

const QuestGoal := preload("res://quests/quest_goal.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const OldDeeds := preload("res://people/old_deeds.gd")
const People := preload("res://people/valley_people.gd")
const DialogueCtx := preload("res://dialogue/dialogue_context.gd")
const StallTrade := preload("res://items/stall_trade.gd")

const GRANARY_REACH_M := 6.5
const BOARD_REACH_M := 3.0
const STALL_REACH_M := 2.6
## How far from the player at a stall's front its keeper may stand and still keep it: the counter is 2.15 m deep
## (vendor 0.75 m behind it, the front 1.4 m before it) and a keeper turns and shifts behind it (audit 1 item 5: at
## noon Maelis stood 0.9 m aside her spot and her stall read as unkept).
const KEEPER_REACH_M := 3.4
const GUARD_REACH_M := 3.0
const ARREST_CARD_LEAVE_M := 8.0          # walked this far from the guard, his arrest card is put away
const COURT_GRACE_S := 30.0              # this long at the assize to give yourself up; then the watch takes you there too
const RESIST_GRACE_S := 45.0             # after "Resist", where no guard has a body to fight with (TownFighters.refused), this long until he asks again
const ESCAPED_S := 12.0                  # he broke off and got away: so long he has until he is spoken to again

var player_slot := 0
var valley: Node = null                  # LivingValley (session, hud, ai_director, world, player_actor)
var _card: InteractionCardPresenter = null
var planted_floored_arrest := false      # tests only: a guard asks for his fine lying down, as until 29 December
var _card_kind := ""                     # granary | board | stall | arrest
var _card_ctx: Dictionary = {}
var _tick_acc := 0.0
var _announced_arrest := 0
var _resist_grace := 0.0
var _refused := ""                       # the guard who fights him since he would not go quietly
var _court_s := 0.0                      # how long the player has stood at the assize
var _proclaimed_seen := 0
var _last_proclaim_head := ""
var _board_day := -1
var _pages_due := false
var _woken := false                # a dog's bark has somebody at the window, and the player was told
const BARK_M := 30.0              # a dog that barks this near is barking at him
const WOKEN_M := 34.0             # who sleeps this near it hears it
## WS5b: the guard holding this slot's warrant walks to the player (valley_watch_pursuit.gd).
var pursuit := ValleyWatchPursuit.new()


func bind(p_valley: Node, slot: int = 0) -> void:
	valley = p_valley
	player_slot = slot
	pursuit.player_slot = slot


func _session() -> Object:
	return valley.get(&"session") if valley != null and is_instance_valid(valley) else null


func _deeds() -> Object:
	var s := _session()
	return s.get(&"deeds") if s != null else null


func _board() -> Object:
	var s := _session()
	return s.get(&"quest_board") if s != null else null


func _player_pos() -> Vector3:
	var a: Variant = valley.get(&"player_actor") if valley != null else null
	return (a as Node3D).global_position if a is Node3D and is_instance_valid(a) else Vector3.INF


func _residents() -> Object:
	var d: Variant = valley.get(&"ai_director") if valley != null else null
	if d == null or not is_instance_valid(d):
		return null
	return d.get(&"residents")


## The drawn residents as witnesses, each with the share of their sight the weather and the dark leave them (cloud WE:
## WeWeatherLife.eyes). `by_fire`: the deed lights itself (a thatch set alight), so the dark hides nothing.
## Cloud X stealth: his own body counts in the same share (ValleyStealth.mark_rows: crouched, creeping, running).
## `upright`: what is done now is done standing, whatever he did a moment ago (a chest broken open).
func observers(by_fire := false, upright := false) -> Array:
	var dl := _deeds()
	if dl == null:
		return []
	dl.know_night_watch(_residents())
	var out: Array = People.observers_from_residents(dl.ensure(), _residents())
	var life := ValleyLawLife.of(valley)
	if life != null:
		out.append_array(life.towns_of(valley).observers(dl.ensure()))        # in a town of the country: its own people
	out.append_array(People.observers_woken(dl.ensure(), _residents(), _barking(), WOKEN_M, 2))
	var tf: TownFighters = valley.call(&"town_fighters") if valley != null and valley.has_method(&"town_fighters") else null
	if tf != null:                           # who lies on the floor sees, but is not sent for (ValleyLaw._charge_seen)
		for o: Dictionary in out:
			if tf.is_floored(String(o.get("key", ""))) or valley is LivingValley and (valley as LivingValley).land_fighters().is_floored(String(o.get("key", ""))):
				o["lies"] = true
	return ValleyStealth.mark_rows(valley, out, by_fire, upright)


## The body of resident `key`, Belorgard's or a country town's (null when nowhere about).
func _body_of(key: String) -> Object:
	pursuit.crowd = SettlementTalk.crowd_of(valley)
	return pursuit.agent(_residents(), key)


## Where a dog of the town barks at this player by night (YardAnimals), Vector2.INF when none does.
func _barking() -> Vector2:
	var d: Variant = valley.get(&"ai_director") if valley != null else null
	var p := _player_pos()
	if d == null or not is_instance_valid(d) or p == Vector3.INF:
		return Vector2.INF
	var y: Variant = (d as Object).get(&"yard")
	return (y as YardAnimals).barking_near(Vector2(p.x, p.z), BARK_M) if y is YardAnimals and is_instance_valid(y) else Vector2.INF


## Tells the player, once a bark, that somebody has got up for it: from now on what he does here has eyes on it.
func _tell_woken() -> void:
	var dog := _barking()
	if dog == Vector2.INF:
		_woken = false
		return
	if _woken:
		return
	_woken = true
	var dl := _deeds()
	if dl == null:
		return
	var up := People.observers_woken(dl.ensure(), _residents(), dog, WOKEN_M, 1)
	if not up.is_empty():
		_toast(ScreenWords.w("valley.deeds_presenter.the_dog_has_woken", {"who": dl.ensure().display_name(int((up[0] as Dictionary).id))}))


## How high above their feet the hands and chest of somebody at work are (m).
const BODY_M := 1.2
const ON_BODY_M := 1.0                    # an act this close to the player's middle is done with their body
## Tests only (test_crime_notice, the planted fault): true looks for the feet alone, as before.
var planted_feet_only := false


## Whether an eye at `from` sees somebody standing at `to` (their feet, as `_player_pos` gives them): their chest over
## a counter, or their feet. A ray to the feet alone stops at the counter the thief leans over, so the folk across the
## square, and the keeper himself, looked straight at him and saw nothing.
## Where the player's own body does it (`to` on them: the feet, the hand of a cast) it is that body which shows, chest or
## head, as low as it is drawn: whoever crouches behind a crate is hidden, and a hand is not looked for above the head.
func _los(from: Vector3, to: Vector3) -> bool:
	if _clear(from, to):
		return true
	if planted_feet_only:
		return false
	var a: Variant = valley.get(&"player_actor") if valley != null and is_instance_valid(valley) else null
	if a is RigActor and is_instance_valid(a):
		var feet := (a as RigActor).global_position
		if Vector2(to.x - feet.x, to.z - feet.z).length() <= ON_BODY_M and absf(to.y - feet.y - RigActor.HEIGHT * 0.5) <= RigActor.HEIGHT:
			var tall := RigActor.CROUCH_HEIGHT if (a as RigActor).crouched else RigActor.HEIGHT
			return _clear(from, feet + Vector3(0.0, tall * 0.7, 0.0)) or _clear(from, feet + Vector3(0.0, tall * 0.92, 0.0))
	return _clear(from, to + Vector3(0.0, BODY_M, 0.0))


func _clear(from: Vector3, to: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var w := get_viewport().find_world_3d() if get_viewport() != null else null
	if w == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := w.direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(to) < 0.4


## ValleyDeeds.eyes: where this slot's player stands and who is about ({} before there is a body).
func _look_round() -> Dictionary:
	var at := _player_pos()
	return {} if at == Vector3.INF else {"pos": at, "observers": observers(), "los": _los}


func _toast(text: String) -> void:
	var hud: Variant = valley.get(&"hud") if valley != null else null
	if hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", text)


## Said if it is still so when its turn comes (ValleyHud.show_toast_while).
func _toast_while(text: String, still: Callable) -> void:
	var hud: Variant = valley.get(&"hud") if valley != null else null
	if hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast_while"):
		hud.call(&"show_toast_while", text, still)
	else:
		_toast(text)


## Heard now or not at all (ValleyHud.show_shout).
func _shout(text: String) -> void:
	var hud: Variant = valley.get(&"hud") if valley != null else null
	if hud != null and is_instance_valid(hud) and hud.has_method(&"show_shout"):
		hud.call(&"show_shout", text)
	else:
		_toast(text)


## What one of the town cries out stands over his own head for as long as it takes to read, never among the notices.
var _heads := {}                             # who is about now: person -> where he stands
static var planted_cry_in_notice := false    # tests only: as it was


func _cry_over(speaker: int, who: String, text: String) -> void:
	var hud: Variant = valley.get(&"hud") if valley != null else null
	var cry := "%s: %s" % [who, text]
	_cries.append([speaker, cry])
	if hud != null and is_instance_valid(hud) and hud.has_method(&"say_over") and not planted_cry_in_notice:
		hud.call(&"say_over", func() -> Vector3: return _heads.get(speaker, Vector3.INF), who, text)
		return
	_shout(cry)


## Whether what was told of the deed `rec` is so yet: who cried out has not died since, nor the guard who was to come.
func _still_so(rec: Dictionary) -> bool:
	var st: Object = _deeds().store
	var hue := String(rec.get("hue_and_cry", ""))
	var whom: Array = [int(st.person_by_key(StringName(hue)))] if hue != "" else []
	if String(rec.get("kind", "")) != "Kill":
		whom.append(int(rec.get("victim", 0)))
	return whom.all(func(id: int) -> bool: return not st.persons.has(id) or (int(st.persons[id].flags) & PeopleEnums.P_ALIVE) != 0)


func _orchestrator() -> Object:
	var o: Variant = valley.get(&"hud_orchestrator") if valley != null else null
	return o if o != null and is_instance_valid(o) else null


func _ensure_card() -> void:
	if _card != null and is_instance_valid(_card):
		_card.bind(_orchestrator(), player_slot)
		return
	_card = InteractionCardPresenter.new()
	_card.name = "DeedsCardPresenter"
	add_child(_card)
	_card.bind(_orchestrator(), player_slot)
	_card.choice_selected.connect(_on_choice)
	_card.dismissed.connect(func() -> void:
		_card_kind = ""
		var s := _session()
		if s != null and s.surfaces != null:
			s.surfaces.risk_bp.erase(player_slot)
			s.surfaces.counters.erase(player_slot))      # a struck deal is good at that counter only


func close_card() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_card_kind = ""
	if _session() != null and _session().surfaces != null:
		_session().surfaces.counters.erase(player_slot)


func is_card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


## A card that offers a wrong is open (a kept stall, the granary): {victim: the Person robbed, who is no witness of it, 0
## for none}, else {}. For the awareness eye.
func wrong_card() -> Dictionary:
	if not is_card_open() or not (_card_kind in ["stall", "granary"]):
		return {}
	return {"victim": int(_card_ctx.get("keeper", 0)) if _card_kind == "stall" else 0}


# ------------------------------------------------------------------ interact

## The interact key near the granary, the notice board or a working stall. True when it opened a card.
func try_interact(pos: Vector3) -> bool:
	if _deeds() == null:
		return false
	var flat := Vector2(pos.x, pos.z)
	if flat.distance_to(Vector2(ValleyDeeds.NOTICE_BOARD_POS.x, ValleyDeeds.NOTICE_BOARD_POS.z)) <= BOARD_REACH_M:
		open_board()
		return true
	if flat.distance_to(Vector2(ValleyDeeds.GRANARY_POS.x, ValleyDeeds.GRANARY_POS.z)) <= GRANARY_REACH_M:
		open_granary()
		return true
	var keeper := _stall_keeper_near(pos) if not ValleySiegeLook.stalls_shut(_session()) else 0
	if keeper != 0:
		open_stall(keeper)
		return true
	if shut_stall_near(pos) >= 0:
		keeper = keeper_behind(shut_stall_near(pos))
		if keeper != 0:
			open_stall(keeper)
		else:
			_toast(closed_stall_line())
		return true
	return false


## Who stands behind the counter of stall `i`, 0 for nobody: from a step before it they are out of KEEPER_REACH_M of him, and he was
## told that nobody has traded here for years (S32).
func keeper_behind(i: int) -> int:
	return 0 if planted_deaf_counter or ValleySiegeLook.stalls_shut(_session()) else _stall_keeper_near(stall_front_at(i, _player_pos().y))


static var planted_deaf_counter := false         # tests: as it was


## The market stall (its index in the market's stall anchors) whose front `pos` stands at, -1 when none. Asked only
## when nobody keeps a stall there (round ten: the card opens only at a manned stall).
func shut_stall_near(pos: Vector3) -> int:
	var r := _residents()
	var places: Variant = r.get(&"places") if r != null else null
	if places == null or not (places as Object).call(&"has_anchor", "market", "stall_front"):
		return -1
	var flat := Vector2(pos.x, pos.z)
	for i in int((places as Object).call(&"anchor_count", "market", "stall_front")):
		var front: Vector2 = (places as Object).call(&"anchor", "market", "stall_front", i)
		if flat.distance_to(front) <= STALL_REACH_M:
			return i
	return -1


## The front of stall `i` (world, at `y`), for the interact pick.
func stall_front_at(i: int, y: float) -> Vector3:
	var r := _residents()
	var places: Variant = r.get(&"places") if r != null else null
	if places == null:
		return Vector3(0.0, y, 0.0)
	var f: Vector2 = (places as Object).call(&"anchor", "market", "stall_front", i)
	return Vector3(f.x, y, f.y)


## What a shut stall says, by the hour: its keeper sleeps at night, drinks at the Flagon in the evening, opens
## at eight, and is about the square at midday.
func closed_stall_line() -> String:
	if ValleySiegeLook.stalls_shut(_session()):
		return ValleySiegeLook.word("stall_shut")       # lane N item 26: packed away for the siege
	var by := shut_stall_near(_player_pos())
	if by >= 0 and ValleySiegeLook.bare_at(valley, stall_front_at(by, 0.0)):
		return HungryNight._w("stall_bare")             # cloud PR: a small town in a dark age has more stalls than trade
	var r := _residents()
	var clock: Variant = r.get(&"clock") if r != null else null
	return stall_line_now(int((clock as Object).call(&"minute_of_day")) if clock != null else 12 * 60)


## The shut stall's line at minute `m`: by day, the keepers who march with the levy are named.
func stall_line_now(m: int) -> String:
	var rw: Variant = _session().get(&"realm_watch")
	if stalls_kept_at(m) and rw is RealmWatch:
		var gone := (rw as RealmWatch).levied_keepers()      # AUDIT_2 R3-L8: a levied keeper's stall says so
		if not gone.is_empty():
			return ScreenWords.w("valley.deeds_presenter.nobody_minds_the_stall_with_the", {"join": " and ".join(PackedStringArray(gone)), "gone": "marches" if gone.size() == 1 else "march"})
	var we := WeWeatherLife.on(valley)
	if stalls_kept_at(m) and we != null and we.shut_stall_line() != "":
		return we.shut_stall_line()                          # cloud WE: covered and tied down against the storm
	return stall_line_at(m)


## Whether the market's stalls are kept at this minute of the day (a keeper may still step away at midday).
static func stalls_kept_at(minute: int) -> bool:
	var h := posmod(minute, 1440) / 60.0
	return h >= 7.5 and h < 18.0


static func stall_line_at(minute: int) -> String:
	var h := posmod(minute, 1440) / 60.0
	if h >= 22.0 or h < 6.0:
		return ScreenWords.w("valley.deeds_presenter.the_stall_is_shuttered_and_its")
	if h < 8.0:                               # they set out at half past seven, and have the square to cross
		return ScreenWords.w("valley.deeds_presenter.the_stall_is_still_shuttered")
	if h >= 18.0:
		return ScreenWords.w("valley.deeds_presenter.the_stall_is_shut_for_the_day")
	return ScreenWords.w("valley.deeds_presenter.nobody_minds_the_stall_just_now")


## Whose goods are sold here besides, on the card of a stall that is kept while others march. "" in peace.
func _minds_line() -> String:
	var gone := _levied_keepers()
	return "\n" + String(stall_cfg().get("minds", "")) % " and ".join(PackedStringArray(gone)) if not gone.is_empty() and stall_cfg().has("minds") else ""


func _stall_keeper_near(pos: Vector3) -> int:
	var dl := _deeds()
	var obs := observers()
	var id: int = People.stall_keeper_near(dl.ensure(), obs, pos, KEEPER_REACH_M)
	return id


func open_granary() -> Dictionary:
	var s := _session()
	var dl := _deeds()
	var st: Dictionary = s.get_structure_state(0)
	var burned := bool(st.get("granary_burned", false))
	var grain: int = dl.pack_grain(player_slot)
	var body := ThemeData.word("granary.body", ScreenWords.w("valley.deeds_presenter.sheaves_of_the_valleys_tithe"))
	body = TownLives.renamed(dl.store.lives if dl.store != null else {}, "wendel_marsh", body)
	if AwayTown.is_away(valley):   # cloud Y: another town's granary has its own keeper
		body = ScreenWords.w("valley.deeds_presenter.sheaves_of_the_tithe_of_lie", {"s": s.settlement_name()})
	if burned:
		body = ThemeData.word("granary.burned", ScreenWords.w("valley.deeds_presenter.blackened_posts_stand_over_a"))
	var mark := OldDeeds.granary(s.chronicle, s.active_settlement_id, player_slot)   # cloud PR: what somebody did here years ago
	if not mark.is_empty():
		body += "\n" + String(mark.line)
	var facts: Array = [{"k": ScreenWords.w("valley.deeds_presenter.condition"), "v": ScreenWords.w("valley.deeds_presenter.burnt_out") if burned else (ScreenWords.w("valley.deeds_presenter.restocked") if bool(st.get("granary_resupplied", false)) else ScreenWords.w("valley.deeds_presenter.sound"))}]
	# Cloud M part 4: an open shortage, in the Chronicle's numbers, and what giving grain would do.
	var sh := ValleyDeedConsequences.shortage(s, s.active_settlement_id)
	var need_txt := ""
	if bool(sh.get("open", false)):
		facts.append({"k": ScreenWords.w("valley.deeds_presenter.shortage"), "v": ScreenWords.w("valley.deeds_presenter.grain_for_days_days_lift_it", {"days": ValleyDeedConsequences._days(float(sh.days_of_grain)), "sh": int(sh.lift_days)})})
		facts.append({"k": ScreenWords.w("valley.deeds_presenter.grain_at_market"), "v": ScreenWords.w("valley.deeds_presenter.a_measure", {"money": VoiceWords.money(int(sh.grain_cp))})})
		need_txt = ScreenWords.w("valley.deeds_presenter.would_lift_the_shortage", {"count": VoiceWords.count(int(sh.measures), "measure")})
	var choices: Array = [
		{"id": "deliver", "text": ThemeData.word("granary.deliver", ScreenWords.w("valley.deeds_presenter.give_your_grain_to_the_granary")), "enabled": grain > 0,
			"hint": (ScreenWords.w("valley.deeds_presenter.you_carry_of_grain", {"count": VoiceWords.count(grain, "measure")}) if grain > 0 else ScreenWords.w("valley.deeds_presenter.you_carry_no_grain_the_market")) + need_txt},
	]
	choices.append_array(ValleyCarters.choices(valley, player_slot))          # grain another town wants: the carters take it
	choices.append_array([
		{"id": "burn", "text": ThemeData.word("granary.burn", ScreenWords.w("valley.deeds_presenter.set_the_thatch_alight")), "enabled": not burned, "harm": true,
			"hint": burn_hint() + WeWeatherLife.cover_hint(valley, true)},
	])
	_card_kind = "granary"
	_ensure_card()
	return _card.present({"title": String(mark.get("title", ThemeData.word("granary.title", ScreenWords.w("valley.deeds_presenter.the_tithe_granary")))), "subtitle": s.settlement_name(),
		"body": body, "facts": facts,
		"choices": choices, "show_hints": true, "realm_material": "forge_iron"})


## What he can see of a fire before he sets it (cloud WE): a wet thatch will not take, and in a wind the sparks fly on.
func burn_hint() -> String:
	match WeatherActs.thatch_refuses(_session()):
		&"rain":
			return ThemeData.word("granary.wet_rain", ScreenWords.w("valley.deeds_presenter.the_thatch_runs_with_rain"))
		&"soaked":
			return ThemeData.word("granary.wet_soaked", ScreenWords.w("valley.deeds_presenter.the_thatch_is_still_soaked"))
		&"snow":
			return ThemeData.word("granary.wet_snow", ScreenWords.w("valley.deeds_presenter.the_thatch_lies_under_snow"))
	var line := ThemeData.word("granary.burn_hint", ScreenWords.w("valley.deeds_presenter.fire_is_a_deed"))
	if ValleyWeatherFire.of(valley).lee_roofs("granary") > 0:
		line += " " + ThemeData.word("granary.wind", ScreenWords.w("valley.deeds_presenter.the_wind_blows_toward_the_next"))
	return line


func open_board() -> Dictionary:
	var s := _session()
	var bd := _board()
	var rows: Array = bd.notices(player_slot)
	var shown: Array = bd.on_card(player_slot, rows)
	ValleyPleas.saw(s, player_slot, shown)    # cloud MQ: what he read here and leaves, somebody tells him the end of
	var choices: Array = []
	var facts: Array = []
	for n: Dictionary in shown:
		var clock := String(n.clock)
		if clock != "":
			clock = clock.left(1).to_upper() + clock.substr(1) + ". "      # under the button with the offer: the button is the work's name
		if bool(n.get("ready", false)):
			# An errand whose goal the player carries is handed in here (ValleyErrands).
			choices.append({"id": "turn_in:" + String(n.quest_id), "text": ScreenWords.w("valley.deeds_presenter.hand_in") + String(n.title), "enabled": true,
				"hint": String(n.objective)})
			continue
		choices.append({"id": "accept:" + String(n.quest_id), "text": (ScreenWords.w("valley.deeds_presenter.accepted") if bool(n.accepted) else ScreenWords.w("valley.deeds_presenter.take_on")) + String(n.title),
			"enabled": not bool(n.accepted), "hint": clock + (String(n.offer) if String(n.offer) != "" else String(n.objective))})
	var notice := {}
	if not bd.proclamations.is_empty():
		var p: Dictionary = bd.proclamations[0]
		notice = {"title": ScreenWords.w("valley.deeds_presenter.proclamation", {"p": String(p.date)}), "text": String(p.text)}
	var war := ValleyService.war_word_of(s)          # cloud U: a war within reach, and who calls for hands
	if war != "":
		facts.append({"k": ValleyService.W("near.fact"), "v": war})
	for p2: Dictionary in bd.proclamations.slice(1, 3):
		facts.append({"k": String(p2.date), "v": String(p2.title) + (ScreenWords.w("valley.deeds_presenter.settled_by_others") if String(p2.kind) == "moot" else "")})
	var law_book := RealmLawBook.of(s)               # cloud U laws: what holds here, in plain words
	if law_book != null and not law_book.board_choice().is_empty():
		choices.append(law_book.board_choice())
	var feast := TownFeast.notice(s)                                                              # cloud PR: a feast today or near
	if not feast.is_empty():
		facts.push_front(feast)
	var fair := TownFair.notice(valley)                                                             # cloud CT: the season's fair, days before
	if not fair.is_empty():
		facts.push_front(fair)
	for k: Dictionary in OldDeeds.customs(s.chronicle, s.active_settlement_id, player_slot):      # cloud PR: the days this town keeps
		facts.append({"k": String(k.name), "v": ScreenWords.w("valley.deeds_presenter.kept_since", {"when": String(k.when), "why": String(k.why), "years": String(k.years),
			"today": ScreenWords.w("valley.deeds_presenter.it_is_today") if int(k.days_to) == 0 else ""})})
	facts.append_array(SeatWays.board_facts(valley, TownLife.VALLEY_SID))                            # cloud U: where the realm sits, and the nearest city
	var body := ThemeData.word("board.body", ScreenWords.w("valley.deeds_presenter.notices_are_nailed_one_over")) if not rows.is_empty() else ThemeData.word("board.empty", ScreenWords.w("valley.deeds_presenter.old_nail_holes_and_a_torn"))
	_card_kind = "board"
	_ensure_card()
	return _card.present({"title": ThemeData.word("board.title", ScreenWords.w("valley.deeds_presenter.the_notice_board")), "subtitle": s.settlement_name(), "body": body, "facts": facts,
		"notice": notice, "choices": choices, "show_hints": true, "realm_material": "manuscript"})


func open_stall(keeper: int, notice: Dictionary = {}, rest := false) -> Dictionary:
	var dl := _deeds()
	var s := _session()
	var nm: String = dl.store.display_name(keeper)
	_card_kind = "stall"
	_card_ctx = {"keeper": keeper}
	_ensure_card()
	# Audit 1 item 5 (cloud W): the stall trades. Every stall sells the staple (a measure of grain, the theme's own words)
	# and its own line of goods (data/travel/road_travel_live.json "stalls"), and buys any good in the pack at the
	# market's sell price, in cloud F's card shape (`buy:<good>`, `sell:<good>`). A sale gluts the good on Belorgard's
	# board (ValleyLand's glut, every good), so what a merchant sells moves the price the next buyer gets.
	var line := stall_goods(keeper)
	var sf: ValleySurfaces = s.surfaces
	var manner := ValleyRegard.keeper_manner(s, player_slot, dl.store, keeper)      # a warrant shuts doors (SP S26)
	sf.risk_bp.erase(player_slot)
	if manner == "dear":
		sf.risk_bp[player_slot] = int((ValleyRegard.data().get("keepers", {}) as Dictionary).get("dear_bp", 15000))
	sf.stand_at_counter(player_slot, keeper, _haggle_day())
	var choices: Array = [
		{"id": "buy_grain", "text": ThemeData.word("stall.buy", ScreenWords.w("valley.deeds_presenter.buy_a_measure_of_grain")), "enabled": true, "hint": grain_offer()},
	]
	var barter := sf.exchange != null
	if not barter:      # what a measure costs now, and how many the stall has yet today (ValleyLand.day_stock_left)
		var grain_left := int(sf.market.stock.get(&"grain", 0))
		choices[0]["enabled"] = grain_left > 0
		choices[0]["hint"] = ScreenWords.put(String(stall_cfg().get("grain_hint", ScreenWords.w("valley.deeds_presenter.d_copper_a_measure_d_left_today"))), [sf.buy_price_for(player_slot, &"grain"), grain_left]) \
			if grain_left > 0 else String(stall_cfg().get("grain_out", ScreenWords.w("valley.deeds_presenter.sold_out_more_comes_at_dawn")))
	if spoken_for(&"grain"):
		choices[0]["enabled"] = false
		choices[0]["hint"] = HungryNight._w("spoken_for")
	for g: String in line:
		if g == "grain":
			continue
		var gn := StringName(g)
		var price := sf.buy_price_for(player_slot, gn)      # what he pays, his trade perk in it: the card and the purse say one sum
		var left := int(sf.market.stock.get(gn, 0))
		choices.append({"id": "buy:" + g, "text": SettlementServices.word("buy") % [ValleySurfaces.display_name(gn), price],
			"enabled": left > 0 and (barter or sf.coin_of(player_slot) >= price),
			"hint": SettlementServices.word("buy_hint") % [left, sf.coin_of(player_slot)]})
		if spoken_for(gn):
			choices[-1]["enabled"] = false
			choices[-1]["hint"] = HungryNight._w("spoken_for")
	for c: Dictionary in choices:                         # cloud MQ (S32): how much of it he was asked for, and has
		var of_ := "grain" if String(c["id"]) == "buy_grain" else String(c["id"]).trim_prefix("buy:")
		var asked: int = _board().errand_book().asked_of(player_slot, of_)
		if asked > 0:
			c["hint"] = String(c["hint"]) + " " + ScreenWords.w("valley.deeds_presenter.asked_for", {"n": sf.goods_of(player_slot, StringName(of_)), "m": asked})
	var keys := ValleySurfaces.BASE_PRICES.keys()
	keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var sells := 0
	for gk: StringName in keys:
		if sf.goods_of(player_slot, gk) <= 0 or sells >= int(stall_cfg().get("sells_max", 5)):
			continue
		sells += 1
		var sp := sf.sell_price_for(player_slot, gk)
		choices.append({"id": "sell:" + String(gk), "text": SettlementServices.word("sell") % [ValleySurfaces.display_name(gk), sp],
			"enabled": barter or int(sf.market.merchant_coin) >= sp, "hint": SettlementServices.word("sell_hint") % sf.goods_of(player_slot, gk)})
	var word_row := ValleyMatters.stall_row(valley, String((dl.store.extra.get(keeper, {}) as Dictionary).get("key", "")))   # cloud MQ: a side of the town's quarrel can be spoken to
	if not word_row.is_empty():
		choices.push_front(word_row)
	if not barter:
		choices.append(_haggle_row(keeper))
	choices.append({"id": "steal", "text": ScreenWords.w("valley.deeds_presenter.lift_something_while_looks_away", {"dl": dl.store.first_name(keeper)}), "enabled": true, "harm": true,
		"hint": ScreenWords.w("valley.deeds_presenter.theft_is_a_deed_eyes_in_the") + WeWeatherLife.cover_hint(valley)})
	# Silencing a witness (law.md): the one you robbed works behind this counter, so the word with them starts here.
	var hush: Dictionary = ValleyLaw.of(s).silence_stake(player_slot, keeper) if ValleyLaw.of(s) != null else {}
	if not hush.is_empty():
		choices.append({"id": "word", "text": ScreenWords.w("valley.deeds_presenter.have_a_quiet_word_with_about", {"name": dl.store.first_name(keeper), "what": String((hush.values()[0] as Dictionary).what)}),
			"enabled": true, "hint": ScreenWords.w("valley.deeds_presenter.coin_or_fear_may_keep_a_mouth")})
	# Cloud CT penance (A48): who still owes this one a word can say it here; behind a counter the key only trades.
	var owes := TownPenance.owed(valley)
	if hush.is_empty() and not owes.is_empty() and int(dl.person_by_key(String(owes["who"]))) == keeper:
		choices.append({"id": "word", "text": TownPenance.word("say"), "enabled": true, "hint": TownPenance.word("say_hint", {"name": String(owes["name"])})})
	choices.append({"id": "wares", "text": ScreenWords.w("valley.deeds_presenter.look_over_the_wares"), "enabled": true, "hint": ScreenWords.w("valley.deeds_presenter.clothes_food_a_knife_or_a_bow")})
	# Cloud X B2 law: goods in the pack can be offered; an honest stall will not buy what is marked stolen.
	var law: ValleyLaw = ValleyLaw.of(_session())
	if law != null and not law.pack_goods(player_slot).is_empty():
		choices.append({"id": "offer_goods", "text": ScreenWords.w("valley.deeds_presenter.offer_the_goods_in_your_pack", {"dl": dl.store.first_name(keeper)}), "enabled": true,
			"hint": ScreenWords.w("valley.deeds_presenter.an_honest_stall_buys_clean")})
	choices.append_array(ValleyHuntingLaw.of(valley).stall_rows(valley, player_slot, keeper))   # cloud WE: game, and whether he will be asked for a licence
	choices.append_array(ValleyRumours.stall_choices(valley))   # cloud U: the valley's map, as the innkeeper sells it
	if manner == "refuse":      # nothing is sold or bought over this counter; a hand or a word may still cross it
		choices = choices.filter(func(c: Dictionary) -> bool: return String(c["id"]) in ["steal", "word"])
	var deals: Array = []
	for g2: String in line:
		deals.append(ValleySurfaces.display_name(StringName(g2)).to_lower())
	# A dearth is spoken of where it is paid for (a world may open in one).
	var dearth := ""
	if not barter and int((sf.market.price_mult_bp as Dictionary).get(&"grain", 0)) >= int(stall_cfg().get("grain_dear_at_bp", 25000)):
		dearth = "\n" + String(stall_cfg().get("grain_dear", "")) % dl.store.first_name(keeper)
	if not barter and ValleyEconomyNews.easing((s.chronicle.call(&"prices", s.active_settlement_id) as Dictionary).get("goods", []), "grain", int(stall_cfg().get("easing_bp", 400))):
		dearth = "\n" + String(stall_cfg().get("grain_easing", "")) % dl.store.first_name(keeper)
	var carts := _relief_said(keeper) if not barter else ""
	if carts != "":
		dearth = "\n" + carts
	if dearth == "" and not barter:
		dearth = _want_said(keeper, line)
	var facts: Array = [{"k": SettlementServices.word("fact_purse"), "v": SettlementServices.word("money") % sf.coin_of(player_slot)},
		{"k": SettlementServices.word("fact_stall_purse"), "v": SettlementServices.word("money") % int(sf.market.merchant_coin)}]
	var spec := {"title": ScreenWords.put(ThemeData.word("stall.title", ScreenWords.w("valley.deeds_presenter.ss_stall")), [dl.store.first_name(keeper)]), "subtitle": ThemeData.word("stall.place", ScreenWords.w("valley.deeds_presenter.the_market_square")),
		"body": ScreenWords.put(ThemeData.word("stall.body", ScreenWords.w("valley.deeds_presenter.s_is_busy_with_another_customer")), [nm])
			+ "\n" + ScreenWords.put(String(stall_cfg().get("deals_in", ScreenWords.w("valley.deeds_presenter.deals_in_s"))), [", ".join(deals)]) + _minds_line() + dearth
			if manner == "" else ValleyRegard.keeper_line(manner, dl.store.first_name(keeper)) + ("" if manner == "refuse" else dearth),
		"facts": facts, "choices": choices, "show_hints": true, "realm_material": "forge_iron"}
	var law_book := RealmLawBook.of(s)
	if law_book != null and not law_book.market_fact().is_empty():
		facts.append(law_book.market_fact())     # cloud U laws: the law the prices stand under
	if not notice.is_empty():
		spec["notice"] = notice
	# What the window does not do itself: three named buttons, and a word with the keeper for whatever else there is today.
	var words := choices.filter(func(c: Dictionary) -> bool:
		var id := String(c["id"])
		return not (id in ["buy_grain", "haggle", "steal", "wares"] or id.begins_with("buy:") or id.begins_with("sell:") or id.begins_with("rumours:")))
	if rest:
		spec["choices"] = words
	elif stall_straight and by_the_window() and manner != "refuse" and sf.closed_reason() == "":
		var bargain := ""
		var more: Array = []
		for c: Dictionary in choices:
			if String(c["id"]) in ["haggle", "steal"] and bool(c.get("enabled", true)):
				more.append({"id": c["id"], "text": ScreenWords.w("items.stall." + String(c["id"])), "deal": String(c["id"]) == "haggle"})
		if not words.is_empty():
			more.append({"id": "rest", "rows": words, "text": ScreenWords.w("items.stall.a_word", {"name": dl.store.first_name(keeper)})})
		for c: Dictionary in choices:            # they have settled their price for today: that is what he says
			if String(c["id"]) == "haggle" and not bool(c.get("enabled", true)):
				bargain = String(c.get("hint", ""))
		open_counter(keeper, &"grain", false, bargain if bargain != "" else first_word(keeper, dearth if dearth != "" else (ValleyRegard.keeper_line(manner, dl.store.first_name(keeper)) if manner != "" else "")), more)
		return spec
	return _card.present(spec)


## One short line in the keeper's own voice: of `said` only what stands between quotes, its first sentence; else his usual one.
static func first_word(keeper: int, said: String) -> String:
	var q := RegEx.create_from_string("[\"\u201c]([^\"\u201d]+)[\"\u201d]").search(said)
	if q != null:
		var t := q.get_string(1).strip_edges().trim_suffix(",")
		var at := t.find(". ")
		t = t.left(at) if at > 0 else t.trim_suffix(".")
		if t.length() <= 70:
			return "\u201c%s\u201d" % (t + ("" if t.right(1) in ["!", "?"] else "."))
	return "\u201c%s\u201d" % ScreenWords.w("items.stall.says%d" % posmod(keeper, 3))


## The keeper on the grain a ruler has sent while bread is dear: on its way, lost on the road, or just come ("" none).
func _relief_said(keeper: int) -> String:
	var s := _session()
	var sid: int = s.active_settlement_id
	var at := float(stall_cfg().get("dear_at", 1.5))
	var goods: Array = (s.chronicle.call(&"prices", sid) as Dictionary).get("goods", [])
	if not goods.any(func(g: Dictionary) -> bool: return String(g.get("theme_id", "")) == "grain" and float(g.get("index_ratio", 1.0)) >= at):
		return ""
	var back := maxi(0, int(s.chronicle.call(&"event_count")) - int(stall_cfg().get("events_back", 600)))
	var r := ValleyEconomyNews.relief(s.chronicle.call(&"view").call(&"get_active_caravans"), s.chronicle.call(&"events_since", back, 0.0, false), sid, int(s.chronicle.call(&"get_tick")))
	var w: Dictionary = stall_cfg().get("relief", {})
	if String(r["what"]) == "":
		return ""
	var n := int(r["days"])
	var when := String(w["today"]) if n <= 0 else (String(w["tomorrow"]) if n == 1 else String(w["days"]).format({"n": n}))
	return String(w[r["what"]]).format({"name": _deeds().store.first_name(keeper), "from": s.settlement_name(int(r["from"])), "when": when})


## The keeper on the dear ware of the stall's own line that lacks something to be made of ("" when none does).
func _want_said(keeper: int, line: Array) -> String:
	var s := _session()
	var goods: Array = s.price_board(s.active_settlement_id).get("goods", [])      # as dear as his own board says
	for g: String in line:
		var want := ValleyEconomyNews.want_behind(goods, g)
		if want != "" and want != g:
			var good := ValleySurfaces.display_name(StringName(g)).to_lower()
			return "\n" + String(stall_cfg().get("want_said", "")).replace("{good|cap}", good.left(1).to_upper() + good.substr(1)).format(
				{"name": _deeds().store.first_name(keeper), "input": ValleySurfaces.display_name(StringName(want)).to_lower()})
	return ""


static func stall_cfg() -> Dictionary:
	return ValleyRoadTravel.cfg("stalls")


## The goods `keeper`'s stall deals in: the line of the stall they stand at (by the market's stall anchors), or by
## their id when they stand at none. Grain, the staple, is sold at every stall besides.
func stall_goods(keeper: int) -> Array:
	var lines: Array = stall_cfg().get("lines", [])
	if lines.is_empty():
		return ["grain"]
	var i := shut_stall_near(_player_pos())
	return goods_at(i if i >= 0 else posmod(keeper, lines.size()))


## The goods sold at stall `i` while somebody keeps it.
func goods_at(i: int) -> Array:
	var lines: Array = stall_cfg().get("lines", [])
	if lines.is_empty():
		return ["grain"]
	var deals: Array = (lines[i % lines.size()] as Array).duplicate()
	deals.append_array(minded_goods(i, _kept_stalls(), lines) if not _levied_keepers().is_empty() else [])
	deals.append_array(_asked_for(i, lines))
	var out: Array = ["grain"]
	for g: Variant in deals:
		if ValleySurfaces.BASE_PRICES.has(StringName(str(g))) and not (String(g) in out):
			out.append(String(g))
	return out


## Cloud MQ (S32): what an errand in his hand wants can be bought whenever anybody keeps a stall: when none of the kept ones deals in
## it, the first of them has some behind the counter. (A keeper's stall changes by the day, and at noon there is often only one.)
func _asked_for(i: int, lines: Array) -> Array:
	var kept: Array = QuestGoal.kept_stalls(valley)
	var ql: Variant = _session().get(&"quest_log")
	if planted_no_errand_goods or kept.is_empty() or int(kept[0]) != i or not (ql is PlayerQuestLog):
		return []
	var out: Array = []
	for e: Dictionary in (ql as PlayerQuestLog).get_entries(player_slot, "active"):
		var good: String = _board().errand_book().still_wanted(player_slot, String(e.get("quest_id", "")))
		if good != "" and not kept.any(func(k: int) -> bool: return (lines[k % lines.size()] as Array).has(good)):
			out.append(good)
	return out


static var planted_no_errand_goods := false      # tests: as it was


## Cloud CT: while keepers march with the levy, the stalls still kept sell the goods of those that stand empty, shared out
## in turn, so that a war of months takes no good off the market altogether. `kept`: the indices of the stalls with somebody
## behind them.
static func minded_goods(i: int, kept: Array, lines: Array) -> Array:
	var out: Array = []
	var at := kept.find(i)
	if at < 0:
		return out
	var n := 0
	for k in lines.size():
		if not kept.has(k):
			if n % kept.size() == at:
				out.append_array(lines[k] as Array)
			n += 1
	return out


## The market's other wares lie each at the stall that deals in such things, of the stalls that are kept now: (shelf, index) -> bool.
func _lies_at(i: int) -> Callable:
	var kept := _kept_stalls()
	var lines: Array = stall_cfg().get("lines", [])
	return lies_at.bind(i, kept, lines) if i in kept and not lines.is_empty() else Callable()


const SHELF_BESIDE := {"timber": "tools_weapons", "luxury": "cloth", "tools_weapons": "iron", "cloth": "luxury"}      # where nobody deals in the one, it lies with the other


static func lies_at(shelf: String, n: int, i: int, kept: Array, lines: Array) -> bool:
	var of: Array = []
	for near: String in [shelf, String(SHELF_BESIDE.get(shelf, ""))]:
		of = kept.filter(func(k: int) -> bool: return near in (lines[k % lines.size()] as Array))
		if not of.is_empty():
			break
	if of.is_empty():                   # nobody here deals in it: a whole shelf goes to one of them
		return kept[posmod(shelf.hash(), kept.size())] == i
	return of[n % of.size()] == i


func _levied_keepers() -> Array:
	var rw: Variant = _session().get(&"realm_watch")
	return (rw as RealmWatch).levied_keepers() if rw is RealmWatch else []


## The market's stalls with a keeper behind them now, by index.
func _kept_stalls() -> Array:
	var out: Array = []
	var r := _residents()
	var places: Variant = r.get(&"places") if r != null else null
	if places == null:
		return out
	for i in int((places as Object).call(&"anchor_count", "market", "stall_vendor")):
		var at: Vector2 = (places as Object).call(&"anchor", "market", "stall_vendor", i)
		if _stall_keeper_near(Vector3(at.x, _player_pos().y, at.y)) != 0:
			out.append(i)
	return out


## A talk's ctx for the guard at the card: his word is asked here too (TalkStakes).
func _guard_ctx(npc: int) -> Dictionary:
	var dl := _deeds()
	return {"slot": player_slot, "npc": npc, "key": String((dl.store.extra.get(npc, {}) as Dictionary).get("key", "")), "store": dl.store, "svc": dl.dialogue, "pid": dl.person_of(player_slot),
		"session": _session(), "world": valley}


## `said`: what he has just answered, in place of his charge.
func open_arrest(said := "") -> Dictionary:
	var dl := _deeds()
	var r: Dictionary = dl.arrest_choice(player_slot, "open")
	if not bool(r.get("ok", false)):
		return r
	var choices: Array = []
	for m: Dictionary in r.menu:
		if String(m.id).begins_with("arrest:"):
			choices.append(_arrest_row(String(m.id), String(m.label), r))
			PrisonBars.on_arrest_row(_session(), player_slot, choices[-1])   # cloud SK magic: who broke out does not pay his way
	for m: Dictionary in TalkStakes.rows(TalkMenu.register(_session()), _guard_ctx(int(r.guard.guard)), r.menu):
		choices.insert(1, {"id": m["id"], "text": m["label"], "enabled": true, "hint": ""})
	var law: ValleyLaw = ValleyLaw.of(_session())
	if law != null and law.may_give_word(player_slot, r.get("charges", [])):       # cloud SK act: charm.act_word
		choices.append({"id": "arrest:word", "text": SkActs.words(_session(), "act.charm.word"), "enabled": true, "hint": SkActs.words(_session(), "act.charm.word.hint")})
	_card_kind = "arrest"
	_ensure_card()
	var facts: Array = []
	if String(r.get("charge_words", "")) != "":
		# The one wanted record's charge sheet: every crime the town can put to you, named, and what it costs.
		facts.append({"k": ScreenWords.w("valley.deeds_presenter.charged_with"), "v": String(r.charge_words)})
		facts.append({"k": "Fine", "v": VoiceWords.money(int(r.get("fine", 0)))})  # l10n: ok (kinds of deeds, as the Chronicle files them)
	facts.append_array(RealmLawLife.sheet_facts(_session(), r.get("charges", [])))   # cloud U laws: which law asks it
	facts.append({"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": VoiceWords.money(int(r.get("purse", 0)))})
	return _card.present({"title": String(r.guard.guard_name), "subtitle": ScreenWords.w("valley.deeds_presenter.the_watch_of", {"session": ValleyLaw.of(_session()).here_name()}),
		"body": "\n".join(r.lines) if said == "" else said, "facts": facts,
		"choices": choices, "show_hints": true, "realm_material": "forge_iron"})


## One choice of the arrest card. "Pay the fine" is offered only when the one purse holds the fine (WS5c).
static func _arrest_row(id: String, label: String, r: Dictionary) -> Dictionary:
	var fine := int(r.get("fine", 0))
	var purse := int(r.get("purse", 0))
	match id:
		"arrest:pay":
			if bool(r.get("life", false)):
				return {"id": id, "text": label, "enabled": false, "hint": ScreenWords.w("valley.deeds_presenter.a_life_is_not_paid_for")}
			if bool(r.get("affordable", true)):
				return {"id": id, "text": label, "enabled": true, "hint": ScreenWords.w("valley.deeds_presenter.the_watch_takes_from_your_purse", {"money": VoiceWords.money(fine)})}
			return {"id": id, "text": label, "enabled": false,
				"hint": ScreenWords.w("valley.deeds_presenter.your_purse_holds_short_of_the", {"money": VoiceWords.money(purse), "fine": int(fine - purse)})}
		"arrest:jail":
			return {"id": id, "text": label, "enabled": true, "hint": ScreenWords.w("valley.deeds_presenter.before_the_court" if bool(r.get("life", false)) else "valley.deeds_presenter.a_night_in_the_cells_and_the")}
		_:
			return {"id": id, "text": label, "enabled": true, "harm": true, "hint": ScreenWords.w("valley.deeds_presenter.steel_against_the_watch_the")}


func _on_choice(id: String) -> void:
	var dl := _deeds()
	var s := _session()
	var pos := _player_pos()
	match _card_kind:
		"granary":
			if id == "burn":
				close_card()
				var lit: Dictionary = dl.burn_granary(player_slot, pos, observers(true), _los)
				_done(lit)
				if bool(lit.get("ok", false)) and not bool(lit.get("smoulder", false)):
					ValleyWeatherFire.of(valley).building_burnt("granary")
			elif id == "deliver":
				close_card()
				_done(dl.deliver_grain(player_slot, pos, observers()))
			elif id.begins_with("send:"):
				close_card()
				var sent := ValleyCarters.send(valley, player_slot, int(id.trim_prefix("send:")))
				_toast(String(sent.get("text", sent.get("error", ""))))
		"board":
			if id == "laws":
				close_card()
				RealmLawLife.open_page(valley)
			elif id.begins_with("accept:"):
				var res: Dictionary = _board().accept(player_slot, id.trim_prefix("accept:"))
				if String(res.get("source", "")) == "story" and bool(res.get("ok", false)):
					(ValleyLife.of(valley).provider("stories") as ValleyStories).sync(valley)      # in his journal now, as he is told, not at the stories' next look
				_toast(ScreenWords.w("valley.deeds_presenter.the_notice_is_yours_it_is") if bool(res.get("ok", false)) else ScreenWords.w("valley.deeds_presenter.you_cannot_take_that_one"))
				open_board()
			elif id.begins_with("turn_in:"):
				var tr: Dictionary = _board().turn_in(player_slot, id.trim_prefix("turn_in:"))
				_toast(String(tr.get("line", "")) if bool(tr.get("ok", false)) and String(tr.get("line", "")) != "" else "Done." if bool(tr.get("ok", false)) else ScreenWords.w("valley.deeds_presenter.not_yet"))
				open_board()
		"stall":
			if id == "talk":
				var who := int(_card_ctx.get("keeper", 0))
				close_card()
				var talk := ValleyTalk.of(valley)
				talk.talking_key = String((dl.store.extra.get(who, {}) as Dictionary).get("key", ""))
				talk.talk_to(who)
			elif id == "let_be":
				_reopen_stall()
			elif id == "steal":
				close_card()
				_done(dl.steal_from_stall(player_slot, pos, observers(), _los))
			elif id == "word":
				var who := int(_card_ctx.get("keeper", 0))
				close_card()
				ValleyTalk.of(valley).talk_to(who)
			elif id == "wares":
				var seller := int(_card_ctx.get("keeper", 0))
				close_card()
				if valley.get("valley_gear") is ValleyGear:
					(valley.get("valley_gear") as ValleyGear).open_shop("market", 0, "" if seller == 0 else String((dl.store.extra.get(seller, {}) as Dictionary).get("key", str(seller))),
						_lies_at(shut_stall_near(pos)), "" if seller == 0 else dl.store.first_name(seller))
			elif (id == "buy_grain" or id.begins_with("buy:") or id.begins_with("sell:")) and by_the_window():
				open_counter(int(_card_ctx.get("keeper", 0)), &"grain" if id == "buy_grain" else StringName(id.get_slice(":", 1)), id.begins_with("sell:"))
			elif id == "buy_grain":
				_toast(buy_grain())
				_reopen_stall()      # (the card went on saying the price and the stock of before)
			elif id.begins_with("buy:"):
				_toast(buy_good(StringName(id.trim_prefix("buy:"))))
				_reopen_stall()
			elif id.begins_with("sell:"):
				_toast(sell_good(StringName(id.trim_prefix("sell:"))))
				_reopen_stall()
			elif id.begins_with("rumours:"):
				_toast(ValleyRumours.stall_buy(valley, id))
				dl.reconcile_purse(player_slot)
				_reopen_stall()
			elif id == "haggle":
				open_haggle(int(_card_ctx.get("keeper", 0)))
			elif id == "we_game":                     # cloud WE: game, with or without a licence
				_toast(String(ValleyHuntingLaw.of(valley).sell_game(valley, player_slot, int(_card_ctx.get("keeper", 0))).get("line", "")))
				_reopen_stall()
			elif id == "offer_goods":
				close_card()
				var law: ValleyLaw = ValleyLaw.of(s)
				if law != null:
					_toast(String(law.offer_to_stall(player_slot, dl.store.first_name(int(_card_ctx.get("keeper", 0)))).get("line", "")))
		"haggle":
			_on_haggle(id)
		"arrest" when id.begins_with(TalkStakes.PREFIX):
			var gd := int(dl.arrest_goal(player_slot).get("guard", 0))
			var plea := TalkStakes.take(TalkMenu.register(s), _guard_ctx(gd), id, [{"id": "arrest:pay", "label": ""}])
			open_arrest("\n".join((plea["lines"] as Array).map(func(l: Dictionary) -> String: return String(l["text"]))))
		"arrest" when id == "arrest:word":
			close_card()
			ValleyLaw.of(s).give_word(player_slot)
			_toast(SkActs.words(s, "act.charm.word.done"))
		"arrest":
			close_card()
			var r := arrest_act(id.trim_prefix("arrest:"))
			if bool(r.get("ok", false)) and not (r.lines as Array).is_empty():
				_toast(String(r.lines[0]))
			if String(r.get("resisted", "")) != "":
				_toast(String(r["resisted"]))
			if bool(r.get("paid", false)):
				_toast(ScreenWords.w("valley.deeds_presenter.you_count_into_the_guards_hand", {"money": VoiceWords.money(int(r.fine)), "r": int(r.purse)}))


## What the stall says beside the offer: today's price and the purse, before he pays, so that no coin leaves it unasked.
func grain_offer() -> String:
	var s := _session()
	return ScreenWords.put(ThemeData.word("stall.buy_offer", ScreenWords.w("valley.deeds_presenter.s_at_todays_price_your_purse")), [VoiceWords.money(s.surfaces.buy_price_for(player_slot, &"grain")), int(s.surfaces.coin_of(player_slot))])


## The answer to an arrest and all that follows from it, whether he gave it on the card or in the talk (ValleyTalk): a fine
## answers the bounty, going quietly is a cell and time, resisting a charge of its own.
func arrest_act(choice: String) -> Dictionary:
	var r: Dictionary = _deeds().arrest_choice(player_slot, choice)
	var law: ValleyLaw = ValleyLaw.of(_session())
	if law == null or not bool(r.get("ok", false)):
		return r
	law.on_arrest(player_slot, r)
	if String(r.get("outcome", "")) == "combat":
		# Resisting costs (AUDIT_1 item 9): a charge of its own and a higher bounty, the guard's blow, and he
		# fights. He has answered: nobody asks him again before that fight has stopped (the lead, 1 January; it was every four seconds).
		var rs := law.resist(player_slot, int((r.get("guard", {}) as Dictionary).get("guard", 0)), _player_pos(), observers())
		r["resisted"] = String(rs.get("line", ""))
		_resist_grace = RESIST_GRACE_S
		var key := String(_deeds().arrest_goal(player_slot).get("guard_key", ""))
		if valley is LivingValley and ((valley as LivingValley).town_fighters().refused(key) or (valley as LivingValley).land_fighters().refused(key)):
			_refused = key
	return r


## The fight over his refusal goes on (then nobody speaks of a fine), or has just stopped: who is down, kneels or has put up his weapon is asked
## at once, who has got away has ESCAPED_S.
func _still_fights() -> bool:
	if _refused == "":
		return false
	var lv := valley as LivingValley
	if lv.town_fighters().fights(_refused) or lv.land_fighters().fights(_refused):
		return true
	_refused = ""
	var me := lv.player_actor
	_resist_grace = 0.0 if me.is_down() or me.yielded or not TownFighters._weapon_out(me) else ESCAPED_S
	return false


## Coin is the trade window's; where goods go against goods the card's rows still do it.
func by_the_window() -> bool:
	return _session().surfaces.exchange == null and valley.get("valley_gear") is ValleyGear


## E at a kept stall opens the trade window at once, without the card between (false: tests of the card alone).
static var stall_straight := true


## Before he puts out his hand: who sees him now (the eye's own words, and the eye itself stands over this card) and what the law asks
## of a thief. The keys begin on leaving it.
func open_steal(keeper: int) -> Dictionary:
	_card_kind = "stall"
	_card_ctx = {"keeper": keeper}
	_ensure_card()
	return _card.present(steal_question(valley, self, _deeds().store.first_name(keeper), keeper))


## The same at every place's stall (SettlementServices).
static func steal_question(valley: LivingValley, eyes: ValleyDeedsPresenter, name: String, keeper: int, says := "") -> Dictionary:
	var seen := String(ValleyAwareness.of(valley)._people(valley.player_actor, eyes, keeper).get("line", ""))
	var book := RealmLawBook.of(valley.session)
	var least := book.fine(String(&"Theft"), ValleyLaw.FINE_MIN_CP) if book != null else ValleyLaw.FINE_MIN_CP
	return {"title": ScreenWords.w("items.stall.steal_title", {"name": name}), "subtitle": ThemeData.word("stall.place", ScreenWords.w("valley.deeds_presenter.the_market_square")),
		"body": "%s.\n%s %s" % [seen, ScreenWords.w("items.stall.steal_costs", {"money": VoiceWords.money(least)}), WeWeatherLife.cover_hint(valley).strip_edges()],
		"choices": [{"id": "let_be", "text": ScreenWords.w("items.stall.let_be"), "enabled": true},
			{"id": "steal", "text": says if says != "" else ScreenWords.w("valley.deeds_presenter.lift_something_while_looks_away", {"dl": name}), "enabled": true, "harm": true}], "realm_material": "forge_iron"}


## The stall's counter in the one trade window, the line he pressed framed; when it shuts, the card stands there again.
func open_counter(keeper: int, good: StringName, mine := false, word := "", others: Array = []) -> ExchangeWindow:
	var most := func(g: StringName) -> int:
		var fed := HungryNight.food_left(_session(), g)
		return fed if fed >= 0 else StallTrade.MOST
	var shop := StallTrade.at(_session(), player_slot, stall_goods(keeper), _deeds().store.first_name(keeper), most)
	shop.set(&"says", word)
	shop.set(&"why_none", func(g: StringName) -> String:
		return HungryNight._w("spoken_for") if int(_session().surfaces.market.stock.get(g, 0)) > 0 else String(stall_cfg().get("grain_out", "")))
	shop.call(&"_lay_out")
	shop.set(&"others", others)
	shop.call(&"beside", ItemTrade.open(_session(), player_slot, "market", 0, String((_deeds().store.extra.get(keeper, {}) as Dictionary).get("key", str(keeper))),
		_lies_at(shut_stall_near(_player_pos())), _deeds().store.first_name(keeper)))
	if stall_straight:                  # the map and the book lie with the goods
		shop.set(&"papers", ValleyRumours.stall_papers.bind(valley))
		shop.set(&"buy_paper", func(id: String) -> String: return ValleyRumours.stall_buy(valley, id))
		shop.call(&"_lay_out")
	var dear: int = int(_session().surfaces.risk_bp.get(player_slot, 0))      # what a wanted man pays more holds in the window too, and ends with it
	close_card()
	if (valley.get("valley_gear") as ValleyGear).is_exchange_open():      # one that is still up goes first: as it shuts it forgets what they struck
		(valley.get("valley_gear") as ValleyGear)._exchange.close()
	if dear > 0:
		_session().surfaces.risk_bp[player_slot] = dear
	_session().surfaces.stand_at_counter(player_slot, keeper, _haggle_day())      # (the card forgets it as it goes) what they struck holds in the window too
	var w := (valley.get("valley_gear") as ValleyGear).open_goods(shop, good, mine)
	w.changed.connect(func() -> void: _deeds().reconcile_purse(player_slot))
	w.connect(&"asked_else", func(id: String) -> void:      # the window makes way, and what he asked for goes on as from the card
		w.close()
		if id == "rest":
			open_stall(keeper, {}, true)
			return
		if id == "steal":                # a slip of the mouse makes no thief: first who sees him, and what it may cost
			open_steal(keeper)
			return
		_card_kind = "stall"
		_card_ctx = {"keeper": keeper}
		if dear > 0:
			_session().surfaces.risk_bp[player_slot] = dear
		_session().surfaces.stand_at_counter(player_slot, keeper, _haggle_day())
		_on_choice(id))
	w.closed.connect(func() -> void:
		_session().surfaces.counters.erase(player_slot)
		_session().surfaces.risk_bp.erase(player_slot)
		if not stall_straight and _player_pos().distance_to(stall_front_at(maxi(0, shut_stall_near(_player_pos())), _player_pos().y)) <= STALL_REACH_M:
			open_stall.call_deferred(keeper))
	return w


## A measure of grain from the stall, paid from the one purse (the bus's canonical buy), with the purse's mirrors
## brought in step. Returns what the player is told.
func buy_grain() -> String:
	return buy_good(&"grain")


## Cloud PR: where the roads are walked by night and food is dear, a stranger gets so much of it a day and no more; the
## rest is the town's (HungryNight's data, `food`). What he had today is kept with the journey.
func spoken_for(good: StringName) -> bool:
	return HungryNight.food_left(_session(), good) == 0


func _count_food(good: StringName) -> void:
	HungryNight.food_taken(_session(), good)


func _today() -> int:
	return int(_session().chronicle.call(&"get_tick")) / 1440


## One unit of `good` from the stall (the bus's canonical buy at Belorgard's market), the purse's mirrors brought in
## step. Returns what the player is told.
func buy_good(good: StringName) -> String:
	var s := _session()
	if spoken_for(good):
		return HungryNight._w("spoken_for")
	var price: int = s.surfaces.buy_price_for(player_slot, good)
	var c0: int = s.surfaces.coin_of(player_slot)
	var g0: int = s.surfaces.goods_of(player_slot, good)
	var gname := ValleySurfaces.display_name(good).to_lower()
	var barter: bool = s.surfaces.exchange != null   # B5: the theme's exchange rule pays the stall in goods
	if not s.surfaces.can_pay(player_slot, price):
		if barter:
			return ThemeSitesLedger.word("stall_cannot_pay", ScreenWords.w("valley.deeds_presenter.you_carry_nothing_the_stall"))
		if good == &"grain":
			return ScreenWords.w("valley.deeds_presenter.a_measure_of_grain_costs_today", {"money": VoiceWords.money(price), "c0": c0})
		return ScreenWords.w("valley.deeds_presenter.costs_today_and_your_purse", {"display_name": ValleySurfaces.display_name(good), "money": VoiceWords.money(price), "c0": c0})
	s.surfaces.submit(player_slot, &"buy", {source = &"market", good = good, qty = 1})
	s.surfaces.flush()
	if barter:
		var ex: Dictionary = s.surfaces.last_exchange
		if ex.is_empty():
			return ScreenWords.w("valley.deeds_presenter.the_stall_has_no_to_spare_today", {"gname": gname})
		return ThemeSitesLedger.word("stall_bought", "You trade {give_qty} {give} for a measure.").replace("{give_qty}", ValleySurfaces._qty_words(float(ex.qty))).replace("{give}", String(ex.name))
	if s.get(&"purse") != null:
		s.purse.reconcile(player_slot)
	_deeds().reconcile_purse(player_slot)
	if s.surfaces.goods_of(player_slot, good) == g0:
		if s.surfaces.market_closed_reason != "":
			return SettlementServices.word("no_trade_why") % s.surfaces.market_closed_reason
		return ScreenWords.w("valley.deeds_presenter.the_stall_has_no_to_spare_today", {"gname": gname})
	_count_food(good)
	if good == &"grain":
		return ScreenWords.w("valley.deeds_presenter.you_buy_a_measure_of_grain_for", {"money": VoiceWords.money(c0 - s.surfaces.coin_of(player_slot))})
	return SettlementServices.word("bought") % [gname, c0 - s.surfaces.coin_of(player_slot)]


## One unit of `good` from the pack sold to the stall (the bus's canonical sell at Belorgard's market: the stall's
## purse pays, the board gluts). Returns what the player is told.
func sell_good(good: StringName) -> String:
	var s := _session()
	var c0: int = s.surfaces.coin_of(player_slot)
	var g0: int = s.surfaces.goods_of(player_slot, good)
	if g0 <= 0:
		return ScreenWords.w("valley.deeds_presenter.you_carry_no", {"display_name": ValleySurfaces.display_name(good).to_lower()})
	s.surfaces.submit(player_slot, &"sell", {source = &"market", good = good, qty = 1})
	s.surfaces.flush()
	if s.get(&"purse") != null:
		s.purse.reconcile(player_slot)
	_deeds().reconcile_purse(player_slot)
	if s.surfaces.goods_of(player_slot, good) == g0:
		return SettlementServices.word("no_trade_why") % (s.surfaces.market_closed_reason if s.surfaces.market_closed_reason != "" else ScreenWords.w("valley.deeds_presenter.the_stalls_purse_is_too_thin"))
	if s.surfaces.exchange != null and not s.surfaces.last_exchange.is_empty():
		return ScreenWords.w("valley.deeds_presenter.you_sell_for", {"display_name": ValleySurfaces.display_name(good).to_lower(), "qty_words": ValleySurfaces._qty_words(float(s.surfaces.last_exchange.qty)), "s": String(s.surfaces.last_exchange.name)})
	return SettlementServices.word("sold") % [ValleySurfaces.display_name(good).to_lower(), s.surfaces.coin_of(player_slot) - c0]


# ------------------------------------------------------------------ haggling (cloud W; the rules: ValleyHaggle)

func _haggle_day() -> int:
	@warning_ignore("integer_division")
	return int(_session().chronicle.call(&"get_tick")) / 1440


func _haggle_row(keeper: int) -> Dictionary:
	return ValleyHaggle.row(_session().surfaces, player_slot, keeper, _haggle_day(), _deeds().store.first_name(keeper))


## The talk itself: his mood in words, what he asks now, and what the player may say.
func open_haggle(keeper: int, said := "haggle.open") -> Dictionary:
	var dl := _deeds()
	var sf: ValleySurfaces = _session().surfaces
	var t: Dictionary = _card_ctx.get("talk", {})
	if t.is_empty():
		var lv: int = sf.skill_book.level(player_slot, "trade") if sf.skill_book != null and sf.skill_book.has_slot(player_slot) else 0
		t = ValleyHaggle.opening(dl.store.persons[keeper].traits, dl.store.opinion(keeper, dl.person_of(player_slot)), lv, keeper ^ (_haggle_day() * 7919))
		t["side"] = "buy"
	_card_kind = "haggle"
	_card_ctx = {"keeper": keeper, "talk": t}
	_ensure_card()
	var nm: String = dl.store.first_name(keeper)
	var buying := String(t.side) == "buy"
	var ask := ValleyHaggle.sum_of(sf, player_slot, ValleyHaggle.good_of(sf, player_slot, stall_goods(keeper), buying), int(t.ask), buying)
	var talk := ValleyHaggle.talk_card(sf, player_slot, t, nm, stall_goods(keeper), _haggle_words(keeper, said, ask))
	return _card.present({"title": String(ValleyHaggle.cfg().get("title", "%s")) % nm, "subtitle": ThemeData.word("stall.place", ScreenWords.w("valley.deeds_presenter.the_market_square")),
		"body": talk["body"], "facts": [{"k": SettlementServices.word("fact_purse"), "v": SettlementServices.word("money") % sf.coin_of(player_slot)}],
		"choices": talk["choices"], "show_hints": true, "realm_material": "forge_iron"})


func _haggle_words(keeper: int, symbol: String, ask: int) -> String:
	var dl := _deeds()
	var gr: Object = dl.dialogue.grammar if dl.dialogue != null else null
	if gr != null and gr.has_symbol(symbol):
		var ctx: Dictionary = DialogueCtx.bark_ctx(dl.store, keeper, dl.person_of(player_slot))
		ctx["offer"] = {"price": VoiceWords.money(ask)}
		var text: String = gr.realise(symbol, ctx, keeper ^ int(dl.store.tick) ^ symbol.hash(), {"address": false, "quirk_tics": false, "transforms": false})
		if text != "":
			return "\"%s\"" % text
	return ValleyHaggle.plain(symbol)


func _on_haggle(id: String) -> void:
	var keeper := int(_card_ctx.get("keeper", 0))
	var t: Dictionary = _card_ctx.get("talk", {})
	if id == "leave" or t.is_empty():
		if int(t.get("ask", ValleyHaggle.BP)) < ValleyHaggle.BP:
			_strike(keeper, t, int(t.ask), "haggle.accept")      # he had come down already: that stands
			return
		_reopen_stall()
		return
	if id == "turn":
		t["side"] = "sell" if String(t.side) == "buy" else "buy"
		open_haggle(keeper)
		return
	var r := ValleyHaggle.offer(t, int(t.ask) if id == "take" else int(id.trim_prefix("offer:")))
	var dl := _deeds()
	if int(r.opinion) != 0:
		dl.store.nudge_rel(keeper, dl.person_of(player_slot), int(r.opinion))
	if String(r.end) == "":
		open_haggle(keeper, String(r.symbol))
	else:
		_strike(keeper, t, int(t.ask), String(r.symbol))


## What was settled holds at this keeper's stall until the day is out.
func _strike(keeper: int, t: Dictionary, ask: int, symbol: String) -> void:
	t["ask"] = ask
	var deal := ValleyHaggle.strike(_session().surfaces, player_slot, keeper, _haggle_day(), t)
	var line := (_haggle_words(keeper, symbol, 0) + " " + deal).strip_edges()
	_toast(line)
	_card_ctx = {"keeper": keeper}
	open_stall(keeper)


## The stall card again after a trade, with the new prices and the pack (the trade stays at the counter).
func _reopen_stall() -> void:
	var k := int(_card_ctx.get("keeper", 0))
	if k != 0 and _card != null:
		open_stall(k)


## `quiet`: it belongs to the deed told a moment ago.
func _done(rec: Dictionary, quiet := false) -> void:
	if not bool(rec.get("ok", false)):
		var why := String(rec.get("error", ScreenWords.w("valley.deeds_presenter.nothing_happens")))
		_toast(why.left(1).to_upper() + why.substr(1) + ".")
		return
	var w: Array = rec.get("witnesses", [])
	# B5: a theme's own town without a watch answers a wrong in its own way (ThemeLife.wrong)
	var stand := where_you_stand(rec) if ThemeTown.offers("card:arrest") else ThemeLife.wrong(_session(), player_slot, rec, _deeds().store)
	if quiet:
		pass
	elif stand != "":
		_toast_while(stand, _still_so.bind(rec))
	elif not w.is_empty():
		_toast(ScreenWords.w("valley.deeds_presenter.saw_you", {"deeds": _deeds().store.first_name(int(w[0]))}) + (ScreenWords.w("valley.deeds_presenter.so_did", {"count": VoiceWords.count(w.size() - 1, "other")}) if w.size() > 1 else ""))
	var world: Variant = valley.get(&"world")
	var ck := String(rec.get("chronicle", ""))
	if ck != "" and world != null and is_instance_valid(world) and world.has_method(&"apply_deed_voxel_update"):
		world.call(&"apply_deed_voxel_update", ck)
	if ck != "" and bool(rec.get("chronicle_ok", false)):
		_after_chronicle_deed(ck)
	deed_done.emit(rec)


## Play review item 18: after a crime the player is told where they stand, in the witness rule's own terms: nobody
## saw (no bystander in sight; a robbed keeper still knows the face across the stall and his word reaches the watch
## through the town's talk, ValleyLaw.charge_known), seen but not known (the hood), or who
## saw you and what the watch does about it: a guard within the cry's reach (ValleyLaw.HUE_M) takes the warrant and
## comes for you; with none near, the witness's word reaches the watch only through the town's talk. "" for a deed
## that is no crime.
var last_stand := ""
var last_notice := ""                        # the same as the notice says it
var _watch_told := -1                        # the hour in which a notice said that the watch is coming


## The same for the notice: one event, one notice, so in one short sentence who saw him and what comes of it. The long words
## (`last_stand`) name the guard and the law; the watch says both itself when it comes.
func where_you_stand(rec: Dictionary) -> String:
	last_notice = _in_short(rec)
	if last_notice != "":
		last_notice += _names_the_page()
	return last_notice


const CRIME_PAGE_KEY := "page:crime"


## The first time there is something for him on the book's page of crimes the notice says where it stands; once in a journey.
func _names_the_page() -> String:
	var sess := _session() as ValleySession
	var log: PlayerQuestLog = sess.quest_log if sess != null else null
	if log == null or log.was_hinted(player_slot, CRIME_PAGE_KEY):
		return ""
	log.note_hinted(player_slot, CRIME_PAGE_KEY)
	return " " + ScreenWords.w("valley.deeds_presenter.stands_in_the_book", {"section": ScreenWords.w("screen.hub.realm"), "page": ScreenWords.w("screen.hub.crime")})


func _in_short(rec: Dictionary) -> String:
	if stand_in_full(rec) == "" or planted_cry_in_notice:
		return last_stand
	var st: Object = _deeds().store
	var w: Array = rec.get("witnesses", [])
	var vic := int(rec.get("victim", 0))
	var vname: String = st.first_name(vic) if vic != 0 and st.persons.has(vic) else ""
	var ev := int(rec.get("event", 0))
	var known := bool(rec.get("identified", true))
	var victim_knows: bool = StringName(String(rec.get("kind", ""))) != &"Kill" and vname != "" and ev != 0 and known and not (st.info_row(vic, ev) as Dictionary).is_empty()
	var cries := victim_knows and bool(rec.get("cries", false))
	var guard := int(st.person_by_key(StringName(String(rec.get("hue_and_cry", ""))))) if String(rec.get("hue_and_cry", "")) != "" else 0
	var comes := "hears"
	if guard != 0:
		comes = "comes"
		_watch_told = _deeds().chronicle_tick() / 60
	if cries:
		return ScreenWords.w("valley.deeds_presenter.short_knows_" + comes, {"who": vname})
	if w.is_empty():
		var hid := last_stand.trim_prefix(ScreenWords.w("valley.deeds_presenter.nobody_saw_you_nobody_can_name")) if not victim_knows else ""
		return ScreenWords.w("valley.deeds_presenter.short_only_he" if victim_knows else "valley.deeds_presenter.short_nobody", {"who": vname}) + (hid if hid != last_stand else "")
	if not known:
		return ScreenWords.w("valley.deeds_presenter.short_hood", {"who": st.first_name(int(w[0]))})
	if guard != 0 and guard in w:
		return ScreenWords.w("valley.deeds_presenter.short_guard", {"who": st.display_name(guard)})
	var who: String = st.first_name(int(w[0])) + (ScreenWords.w("valley.deeds_presenter.short_and", {"count": VoiceWords.count(w.size() - 1, "other")}) if w.size() > 1 else "")
	return ScreenWords.w("valley.deeds_presenter.short_saw_" + comes, {"who": who})


func stand_in_full(rec: Dictionary) -> String:
	if not ValleyLaw.Judge.is_crime(StringName(String(rec.get("kind", "")))):
		return ""
	var st: Object = _deeds().store
	var w: Array = rec.get("witnesses", [])
	var vic := int(rec.get("victim", 0))
	var vname: String = st.first_name(vic) if vic != 0 and st.persons.has(vic) else ""
	var out := ""
	var ev := int(rec.get("event", 0))
	if ev != 0 and st.events.has(ev) and not PeopleSim._is_crime_event(st.events[ev], st):
		last_stand = ""                    # an outlaw's fall, a blow in self-defence: the watch wants nobody for it
		return ""
	var dead := StringName(String(rec.get("kind", ""))) == &"Kill"      # the dead name nobody
	var victim_knows := not dead and vname != "" and ev != 0 and bool(rec.get("identified", true)) and not (st.info_row(vic, ev) as Dictionary).is_empty()
	if victim_knows and bool(rec.get("cries", false)):
		out = ScreenWords.w("valley.deeds_presenter.cries_thief_and_knows_your_face" if String(rec.get("kind", "")) in ["Theft", "Pickpocket"] else "valley.deeds_presenter.cries_out_and_knows_your_face", {"vname": vname})
		out += _cry_words(rec)
	elif w.is_empty() and victim_knows:
		out = ScreenWords.w("valley.deeds_presenter.nobody_else_saw_you_but_knows", {"vname": vname})
	elif w.is_empty():
		out = ScreenWords.w("valley.deeds_presenter.nobody_saw_you_nobody_can_name")
	elif not bool(rec.get("identified", true)):
		out = ScreenWords.w("valley.deeds_presenter.saw_someone_but_under_the_hood", {"st": st.first_name(int(w[0]))})
	else:
		out = ScreenWords.w("valley.deeds_presenter.saw_you_2", {"st": st.first_name(int(w[0]))}) + (ScreenWords.w("valley.deeds_presenter.and", {"count": VoiceWords.count(w.size() - 1, "other")}) if w.size() > 1 else "") + "."
		out += _cry_words(rec)
	var law_book := RealmLawBook.of(_session())
	var by_law := law_book.crime_line(String(rec.get("kind", ""))) if law_book != null and not w.is_empty() else ""
	if by_law != "":
		out = by_law + " " + out                 # cloud U laws: the law is named when it touches the player
	var we := WeWeatherLife.on(valley)
	if we != null:
		out += we.hid_line(rec.get("weather_hid", []), st, String(rec.get("kind", "")) == "Arson")   # cloud WE: whom the weather kept from seeing it
	last_stand = out
	return out


## Whom the cry over `rec` reached.
func _cry_words(rec: Dictionary) -> String:
	var st: Object = _deeds().store
	var guard := String(rec.get("hue_and_cry", ""))
	var gid := int(st.person_by_key(StringName(guard))) if guard != "" else 0
	if gid != 0 and gid == int(rec.get("victim", 0)):
		return ""                            # it was done to him: he needs no cry
	if gid != 0 and gid in (rec.get("witnesses", []) as Array):
		return ScreenWords.w("valley.deeds_presenter.of_the_watch_saw_it", {"st": st.first_name(gid)})
	if gid != 0:
		return ScreenWords.w("valley.deeds_presenter.the_cry_reaches_of_the_watch", {"st": st.display_name(gid)})
	return ScreenWords.w("valley.deeds_presenter.no_guard_was_near_enough_to")


## A deed of the local player's war band (ValleyWarBand: the captain cut down by a member): the world's side of
## `_done` (voxels, atlas, autosave), without the "saw you" toast (the witnesses saw the member).
func on_band_deed(rec: Dictionary) -> void:
	if not bool(rec.get("ok", false)):
		return
	var world: Variant = valley.get(&"world") if valley != null and is_instance_valid(valley) else null
	var ck := String(rec.get("chronicle", ""))
	if ck != "" and world != null and is_instance_valid(world) and world.has_method(&"apply_deed_voxel_update"):
		world.call(&"apply_deed_voxel_update", ck)
	if ck != "" and bool(rec.get("chronicle_ok", false)):
		_after_chronicle_deed(ck)
	deed_done.emit(rec)


## Cloud M part 4 (docs/cloud/m/DEEDS.md): what LivingValley.action_perform_deed (the dev keys) does after a deed, for
## the live deeds too: the atlas's sites and the hub pages are rebuilt from the changed world, the notice bar shows
## the deed's notice now, the arson is heard, and a major deed is autosaved. Duck-typed calls into the valley.
func _after_chronicle_deed(ck: String) -> void:
	if valley == null or not is_instance_valid(valley):
		return
	var s := _session()
	if ck == "burn_granary":
		var ab: Variant = valley.get(&"audio_bridge")
		var world: Variant = valley.get(&"world")
		if ab != null and is_instance_valid(ab) and world != null and is_instance_valid(world) and ab.has_method(&"on_fire_event"):
			var g := Vector3(ValleyDeeds.GRANARY_POS.x, (_player_pos().y if _player_pos() != Vector3.INF else 0.0), ValleyDeeds.GRANARY_POS.z)
			ab.call(&"on_fire_event", &"ignite", g, player_slot)
	if s != null and valley.has_method(&"_poll_active_notice_bar"):
		valley.call(&"_poll_active_notice_bar", int(s.chronicle.call(&"get_tick")) * 1000)
	_pages_due = true      # the pages and the HUD take the news on a tick to come, as after midnight: 0.15 s of it lay on the last blow of a fight
	if s != null and valley.has_method(&"request_valley_autosave"):
		valley.call(&"request_valley_autosave", AutosaveManager.TRIGGER_DEED_MAJOR, ScreenWords.w("valley.deeds_presenter.deed", {"ck": ck, "s": s.settlement_name()}), false)


## Whether the watch leaves the player be now (ValleyLaw.holds_watch): serving a sentence, standing trial, or wearing
## a disguise the warrant's guard has not seen through (he sees through it within ValleyLaw.IDENTIFY_M).
func _law_holds(dl: Object, pos: Vector3, dt: float) -> bool:
	var law: ValleyLaw = ValleyLaw.of(_session())
	if law == null:
		return false
	var gpos := Vector3.INF
	var g: Dictionary = dl.arrest_goal(player_slot)
	if not g.is_empty():
		var a: Object = _body_of(String(g.guard_key))
		if a != null and not (StringName(a.get(&"phase")) in [&"indoors", &"away"]):
			gpos = a.get(&"pos") as Vector3        # a guard indoors does not see through walls
	# Giving yourself up: at the assize the court has you, and the watch gives you COURT_GRACE_S to go before it (ValleyLawLife).
	# A wanted player who only stands there is no safer than in the square (QA audit 2: nobody came from 04:00 to 05:00).
	var life := ValleyLawLife.of(valley)
	if life != null and pos != Vector3.INF:
		var pl: Dictionary = life.places(valley)
		if pl.has("court") and Vector2(pos.x - (pl.court as Vector3).x, pos.z - (pl.court as Vector3).z).length() <= ValleyLawLife.COURT_HOLD_M:
			_court_s = _court_s + dt if not g.is_empty() else 0.0
			if _court_s <= COURT_GRACE_S:
				return true
		else:
			_court_s = 0.0
	return law.holds_watch(player_slot, pos, gpos)


# ------------------------------------------------------------------ combat

## LivingValley._on_combat_hit: a crag bandit defeated by this slot is a Kill deed.
func on_combat_hit(hit: Dictionary) -> void:
	if String(hit.get("target_kind", "")) == ValleyCombatEncounters.TOWNSMAN and valley is LivingValley:
		(valley as LivingValley).town_fighters().on_hit(hit)
		(valley as LivingValley).land_fighters().on_hit(hit)
		(valley as LivingValley).road_fighters().on_hit(hit)
		return
	if not bool(hit.get("defeated", false)) or String(hit.get("target_kind", "")) != "bandit":
		return
	var dl := _deeds()
	if dl == null or not (String(hit.get("target_id", "")) in ValleyDeeds.BANDIT_KEYS):      # robbers elsewhere are no deed of the crag's
		return
	var at: Vector3 = hit.get("spark_pos", _player_pos())
	_done(dl.bandit_slain(player_slot, String(hit.get("target_id", "")), at, observers()))


## Cut after cut at Ser Aldric outside a bout (ValleyCombatEncounters.duelist_said): Assault, and he tells the watch himself.
func struck_aldric() -> Dictionary:
	var dl := _deeds()
	if dl == null:
		return {}
	return dl.record(player_slot, &"Assault", {"victim_key": "ser_aldric", "pos": _player_pos(), "observers": observers(), "los": _los,
		"magnitude": 0.8, "subkind": "yard", "report_to": ValleyDeeds.WATCH_CAPTAIN_KEY})


## One of the town struck, and meant (TownFighters, once a quarrel): Assault.
func struck_townsman(key: String) -> Dictionary:
	var dl := _deeds()
	if dl == null:
		return {}
	var rec: Dictionary = dl.record(player_slot, &"Assault", {"victim_key": key, "pos": _player_pos(), "observers": observers(), "los": _los,
		"magnitude": 0.6, "place_key": "market"})
	_done(rec)
	return rec


## One of the town killed (TownDead): Kill, whoever sees it.
func killed_townsman(key: String) -> Dictionary:
	if RoadFighters.of_the_road(key):
		return (valley as LivingValley).road_fighters().deed(&"Kill", key)
	var dl := _deeds()
	if dl == null:
		return {}
	var rec: Dictionary = dl.record(player_slot, &"Kill", {"victim_key": key, "pos": _player_pos(), "observers": observers(), "los": _los,
		"magnitude": 1.0, "place_key": "market"})
	_done(rec)
	return rec


## Somebody of the road struck, killed or robbed (RoadFighters.deed): `whom` is in nobody's book, and those who travelled with them are not
## asked here either: what they saw is known where one of them gets to (RoadDead). `place_key`: the town whose watch it is for.
func road_deed(kind: StringName, whom: String, at: Vector3, place_key: String, magnitude: float) -> Dictionary:
	var dl := _deeds()
	if dl == null:
		return {}
	var rec: Dictionary = dl.record(player_slot, kind, {"whom": whom, "pos": at, "observers": observers(), "los": _los, "magnitude": magnitude,
		"place_key": place_key, "subkind": "purse" if kind == &"Theft" else "", "by_stealth": kind == &"Theft"})
	_done(rec, (rec.get("witnesses", []) as Array).is_empty())
	return rec


## The purse of one who lies dead: a theft like any other to whoever sees it; the dead tell nobody.
func robbed_the_dead(key: String, coin: int) -> Dictionary:
	var dl := _deeds()
	if dl == null:
		return {}
	var rec: Dictionary = dl.record(player_slot, &"Theft", {"victim_key": key, "pos": _player_pos(), "observers": observers(), "los": _los,
		"magnitude": 0.6, "coin": coin, "subkind": "purse", "place_key": "market", "by_stealth": true})
	dl.pocket_coin(rec, coin, ScreenWords.w("valley.town_fighters.purse"), ScreenWords.w("valley.town_fighters.took", {"money": VoiceWords.money(coin), "name": dl.store.first_name(int(rec["victim"]))}))
	_done(rec)
	return rec


# ------------------------------------------------------------------ matter and magic (WS6's deeds, downstream)

## A MatterDeeds record (SIM_CONTRACT 10.1 shape: kind int, agent, targets, place: Vector3, magnitude, slot) from
## the valley's MatterSim or spells. WS6 binds `matter_deeds.sink = deeds_presenter.on_matter_deed`. Witnesses are
## re-resolved here by sight line, as the inn does. Fire at the tithe granary is the granary's arson deed.
func on_matter_deed(d: Dictionary) -> Dictionary:
	var dl := _deeds()
	if dl == null or int(d.get("slot", player_slot)) != player_slot or int(d.get("agent", 0)) == 0:
		return {"ok": false, "error": "not this player's deed"}
	var kind_name := String(d.get("kind_name", ""))
	if kind_name == "" and int(d.get("kind", 0)) < ValleyDeeds.E.DEED_KINDS.size():
		kind_name = String(ValleyDeeds.E.DEED_KINDS[int(d.get("kind", 0))])
	var at: Vector3 = d.get("place", _player_pos()) if d.get("place") is Vector3 else _player_pos()
	var near_granary := Vector2(at.x, at.z).distance_to(Vector2(ValleyDeeds.GRANARY_POS.x, ValleyDeeds.GRANARY_POS.z)) <= GRANARY_REACH_M
	var rec: Dictionary
	if kind_name == "Arson" and near_granary:
		rec = dl.burn_granary(player_slot, at, observers(true), _los, String(d.get("from_kind", "")) == "BuildingDamaged")
	elif kind_name in ["Arson", "Vandalism", "Extinguish", "Assault", "Wound", "IllegalCasting"]:  # l10n: ok (kinds of deeds, as the Chronicle files them)
		rec = dl.record(player_slot, StringName(kind_name), {"pos": at, "observers": observers(kind_name == "Arson"), "los": _los,
			"magnitude": clampf(float(d.get("magnitude", 1.0)), 0.1, 2.0), "subkind": String(d.get("subkind", "")),
			"victim_key": "wendel_marsh" if near_granary else "", "place_key": "granary" if near_granary else "market"})
	else:
		return {"ok": false, "error": "no valley deed for %s" % kind_name}
	_done(rec)
	return rec


# ------------------------------------------------------------------ every frame

## Play review item 28: a shout is heard where it is shouted, while it is news. A crime bark reaches the toast only
## when its speaker stands within the barks' hearing of the player (BarkDirector.hearing) and no law card (the
## court, its verdict, the cell) is open: a "Thief! Stop, thief!" queued at the stall does not bury the verdict at
## the assize. Counted in `shouts_dropped` (tests).
var shouts_dropped := 0
## Tests only (test_n_rv_words_e2e ASSIZE, the planted fault): true hears every shout anywhere, as before.
var planted_hear_all := false


## In a fight a notice waits its turn, and he who cried it may be dead by then: Orin called for the guards thirteen seconds after he
## fell (QA AUDIT_13, H1). What still waits of a dead man's cries is not said, and the word over his head goes with him.
## Returns the cries of the living, the newest few.
const CRIES_KEPT := 8
var _cries: Array = []                       # [who cried it, the line as it was given to the HUD]
static var planted_dead_wait := false        # tests only: it is said all the same, as it was


static func hush_the_dead(cries: Array, persons: Dictionary, hud: Object) -> Array:
	var left: Array = []
	for c: Array in cries.slice(-CRIES_KEPT):
		if planted_dead_wait or (int((persons.get(int(c[0]), {}) as Dictionary).get("flags", PeopleEnums.P_ALIVE)) & PeopleEnums.P_ALIVE) != 0:
			left.append(c)
		elif hud != null and is_instance_valid(hud) and hud.has_method(&"drop_toast"):
			hud.call(&"drop_toast", String(c[1]), true)
			if hud.has_method(&"hush_over"):
				hud.call(&"hush_over", String(c[1]))
	return left


func crime_shout_heard(l: Dictionary, speakers: Dictionary, pos: Vector3) -> bool:
	var dl := _deeds()
	var hear := float(dl.barks.get(&"hearing")) if dl != null and dl.barks != null else 14.0
	var sp: Variant = speakers.get(int(l.get("speaker", 0)))
	var life := ValleyLawLife.of(valley)
	var ok := planted_hear_all or sp is Vector3 and pos != Vector3.INF and (sp as Vector3).distance_to(pos) <= hear \
		and (life == null or life.card_kind() == "")
	if not ok:
		shouts_dropped += 1
	return ok


## Lane N: the watch does not step in with its words while blades are out round the player (the arrest card opened among
## the outlaws at their camp, over the fight); it waits till the fight is done.
func _in_a_fight() -> bool:
	var ce: Variant = valley.get(&"combat_encounters") if valley != null else null
	return ce is Object and is_instance_valid(ce) and (ce as Object).has_method(&"is_player_in_combat") and bool((ce as Object).call(&"is_player_in_combat", player_slot))


func tick(dt: float) -> void:
	var dl := _deeds()
	if dl == null or dl.store == null:
		return
	var work := _board() as ValleyQuestBoard
	if work != null:
		work.roads_shut = ValleyRoadTravel.of(valley).roads_shut() != ""
	var pos := _player_pos()
	dl.eyes[player_slot] = _look_round
	var pid: int = dl.person_of(player_slot)
	if pos != Vector3.INF and pid != 0 and dl.barks != null:
		var speakers := {}
		for o: Dictionary in observers():
			if int(o.id) > 0:
				speakers[int(o.id)] = o.pos
		_heads = speakers
		dl.barks.update(dt, [{"id": pid, "pos": pos}], speakers)
		while not dl.barks.log.is_empty():
			var l: Dictionary = dl.barks.log.pop_front()
			if String(l.get("kind", "")) == "crime" and crime_shout_heard(l, speakers, pos):
				_cry_over(int(l.speaker), dl.store.first_name(int(l.speaker)), String(l.text))
		_cries = hush_the_dead(_cries, dl.store.persons, valley.get(&"hud") if valley != null else null)
	# Cloud X B2 law: in a cell, before the court, or under a disguise the watch has not seen through, nobody comes.
	var law_hold := _law_holds(dl, pos, dt)
	if law_hold:
		pursuit.release(_residents())
	else:
		pursuit.crowd = SettlementTalk.crowd_of(valley)
		var we := WeWeatherLife.on(valley)
		if bool(pursuit.tick(dt, dl, _residents(), pos, (we.eyes() if we != null else 1.0) * ValleyStealth.share(valley), TownLife.now_min(valley)).get("lost", false)):
			var in_what := we.air() if we != null and WeWeatherLife.room_of(valley, pos) == "" else ""
			_toast_while(we.word("watch_lost").format([in_what]) if in_what != "" else ValleyStealth.word("watch_lost"), func() -> bool: return pursuit.guard_key == "")        # cloud WE: fog, rain or the dark took you out of his sight
	_resist_grace = maxf(0.0, _resist_grace - dt)
	_tick_acc += dt
	if _tick_acc < 0.5:
		return
	_tick_acc = 0.0
	_tell_woken()
	# The Chronicle may have been moved by something that does not call sync_all (ws4's living clock steps it hourly):
	# the people follow it, and on a new day the board settles its proclamations and the M5 director its day.
	var now: int = dl.chronicle_tick()
	if now > int(dl.store.tick):
		dl.sync()
	var bd := _board()
	if bd != null and now / 1440 != _board_day:
		var first := _board_day < 0
		_board_day = now / 1440
		bd.on_sync({})
		_pages_due = not first
	elif _pages_due and valley.has_method(&"_turn_orchestrator_day"):
		# Cloud M part 4: a new day's famine, badges and prices reach the atlas sites and hub pages. On the tick after
		# the board's (each some 50 ms: together they were a frame of over 0.1 s at every midnight).
		_pages_due = false
		valley.call(&"_turn_orchestrator_day")
	if bd != null and not bd.proclamations.is_empty():
		var head := String((bd.proclamations[0] as Dictionary).get("quest_id", ""))
		if head != _last_proclaim_head:
			_last_proclaim_head = head
			# Cloud Z first hour: news, not the player's act: through the pacing gate (held to the first morning).
			ValleyFirstHour.tell(valley, ScreenWords.w("valley.deeds_presenter.a_proclamation_is_nailed_to_the", {"bd": String((bd.proclamations[0] as Dictionary).title)}), "proclamation")
	var g: Dictionary = dl.arrest_goal(player_slot)
	var agent: Object = _body_of(String(g.guard_key)) if not g.is_empty() else null
	# The arrest card is a word with the guard at your side: with no warrant left, or once you have walked off from
	# him, it is put away (he comes after you again).
	if _card_kind == "arrest" and is_card_open() and pos != Vector3.INF \
			and (g.is_empty() or (agent != null and (agent.get(&"pos") as Vector3).distance_to(pos) > ARREST_CARD_LEAVE_M)):
		close_card()
	if g.is_empty() or not ThemeTown.offers("card:arrest"):      # B5: a theme's own town rights a wrong in its own way
		_announced_arrest = 0
		return
	if _announced_arrest != int(g.cause) and bool(g.get("here", true)) and _watch_told == dl.chronicle_tick() / 60 and not planted_cry_in_notice:
		_announced_arrest = int(g.cause)         # the deed's own notice has just said that the watch comes
	if _announced_arrest != int(g.cause) and bool(g.get("here", true)):
		_announced_arrest = int(g.cause)
		_toast_while(ScreenWords.w("valley.deeds_presenter.of_the_watch_is_asking_after", {"g": String(g.guard_name)}),
			func() -> bool: return String(_deeds().arrest_goal(player_slot).get("guard_key", "")) == String(g.guard_key))
	var bench := ValleyLawLife.of(valley)
	if bench != null and bench.card_kind() == "court":
		return                      # he stands before the bench: the watch waits for what it says
	if _still_fights() or is_card_open() or pos == Vector3.INF or law_hold or _resist_grace > 0.0 or _in_a_fight():
		return
	if valley is LivingValley and not planted_floored_arrest and ((valley as LivingValley).town_fighters().is_floored(String(g.guard_key)) or (valley as LivingValley).land_fighters().is_floored(String(g.guard_key))):
		return                      # who lies on the ground arrests nobody
	if agent != null and (agent.get(&"pos") as Vector3).distance_to(pos) <= GUARD_REACH_M:
		if PlotLife.stopped(valley, String(g.guard_name)):      # cloud U plot: a banished man is put out of the town, not fined
			return
		open_arrest()
