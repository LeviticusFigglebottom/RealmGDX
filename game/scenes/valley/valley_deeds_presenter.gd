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

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const OldDeeds := preload("res://people/old_deeds.gd")
const People := preload("res://people/valley_people.gd")
const DialogueCtx := preload("res://dialogue/dialogue_context.gd")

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
const RESIST_GRACE_S := 4.0              # after "Resist" the guard comes at you again this many seconds later

var player_slot := 0
var valley: Node = null                  # LivingValley (session, hud, ai_director, world, player_actor)
var _card: InteractionCardPresenter = null
var _card_kind := ""                     # granary | board | stall | arrest
var _card_ctx: Dictionary = {}
var _tick_acc := 0.0
var _announced_arrest := 0
var _resist_grace := 0.0
var _court_s := 0.0                      # how long the player has stood at the assize
var _proclaimed_seen := 0
var _last_proclaim_head := ""
var _board_day := -1
var _pages_due := false
## WS5b: the guard holding this slot's warrant walks to the player (valley_watch_pursuit.gd).
var pursuit := ValleyWatchPursuit.new()


func bind(p_valley: Node, slot: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	valley = p_valley
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd bind:53")
	player_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd bind:54")
	pursuit.player_slot = slot


func _session() -> Object:
	var zzt := Time.get_ticks_usec()
	return valley.get(&"session") if valley != null and is_instance_valid(valley) else null


func _deeds() -> Object:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _deeds:63")
	return s.get(&"deeds") if s != null else null


func _board() -> Object:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _board:68")
	return s.get(&"quest_board") if s != null else null


func _player_pos() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var a: Variant = valley.get(&"player_actor") if valley != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _player_pos:73")
	return (a as Node3D).global_position if a is Node3D and is_instance_valid(a) else Vector3.INF


func _residents() -> Object:
	var zzt := Time.get_ticks_usec()
	var d: Variant = valley.get(&"ai_director") if valley != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _residents:78")
	if d == null or not is_instance_valid(d):
		return null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _residents:80")
	return d.get(&"residents")


## The drawn residents as witnesses, each with the share of their sight the weather and the dark leave them (cloud WE:
## WeWeatherLife.eyes). `by_fire`: the deed lights itself (a thatch set alight), so the dark hides nothing.
## Cloud X stealth: his own body counts in the same share (ValleyStealth.mark_rows: crouched, creeping, running).
## `upright`: what is done now is done standing, whatever he did a moment ago (a chest broken open).
func observers(by_fire := false, upright := false) -> Array:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd observers:89")
	if dl == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd observers:91")
	dl.know_night_watch(_residents())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd observers:92")
	var out: Array = People.observers_from_residents(dl.ensure(), _residents())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd observers:93")
	var life := ValleyLawLife.of(valley)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd observers:94")
	if life != null:
		out.append_array(life.towns_of(valley).observers(dl.ensure()))        # in a town of the country: its own people
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd observers:96")
	return ValleyStealth.mark_rows(valley, out, by_fire, upright)


## The body of resident `key`, Belorgard's or a country town's (null when nowhere about).
func _body_of(key: String) -> Object:
	var zzt := Time.get_ticks_usec()
	pursuit.crowd = SettlementTalk.crowd_of(valley)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _body_of:102")
	return pursuit.agent(_residents(), key)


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
	var zzt := Time.get_ticks_usec()
	if _clear(from, to):
		return true
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _los:120")
	if planted_feet_only:
		return false
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _los:122")
	var a: Variant = valley.get(&"player_actor") if valley != null and is_instance_valid(valley) else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _los:123")
	if a is RigActor and is_instance_valid(a):
		var feet := (a as RigActor).global_position
		if Vector2(to.x - feet.x, to.z - feet.z).length() <= ON_BODY_M and absf(to.y - feet.y - RigActor.HEIGHT * 0.5) <= RigActor.HEIGHT:
			var tall := RigActor.CROUCH_HEIGHT if (a as RigActor).crouched else RigActor.HEIGHT
			return _clear(from, feet + Vector3(0.0, tall * 0.7, 0.0)) or _clear(from, feet + Vector3(0.0, tall * 0.92, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _los:128")
	return _clear(from, to + Vector3(0.0, BODY_M, 0.0))


func _clear(from: Vector3, to: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	if not is_inside_tree():
		return true
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _clear:134")
	var w := get_viewport().find_world_3d() if get_viewport() != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _clear:135")
	if w == null:
		return true
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _clear:137")
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _clear:138")
	var hit := w.direct_space_state.intersect_ray(q)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _clear:139")
	return hit.is_empty() or (hit.position as Vector3).distance_to(to) < 0.4


## ValleyDeeds.eyes: where this slot's player stands and who is about ({} before there is a body).
func _look_round() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var at := _player_pos()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _look_round:145")
	return {} if at == Vector3.INF else {"pos": at, "observers": observers(), "los": _los}


func _toast(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var hud: Variant = valley.get(&"hud") if valley != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _toast:150")
	if hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", text)


func _orchestrator() -> Object:
	var zzt := Time.get_ticks_usec()
	var o: Variant = valley.get(&"hud_orchestrator") if valley != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _orchestrator:156")
	return o if o != null and is_instance_valid(o) else null


func _ensure_card() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.bind(_orchestrator(), player_slot)
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _ensure_card:163")
	_card = InteractionCardPresenter.new()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _ensure_card:164")
	_card.name = "DeedsCardPresenter"
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _ensure_card:165")
	add_child(_card)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _ensure_card:166")
	_card.bind(_orchestrator(), player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _ensure_card:167")
	_card.choice_selected.connect(_on_choice)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _ensure_card:168")
	_card.dismissed.connect(func() -> void:
		_card_kind = ""
		var s := _session()
		if s != null and s.surfaces != null:
			s.surfaces.risk_bp.erase(player_slot)
			s.surfaces.counters.erase(player_slot))      # a struck deal is good at that counter only


func close_card() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd close_card:179")
	_card_kind = ""
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd close_card:180")
	if _session() != null and _session().surfaces != null:
		_session().surfaces.counters.erase(player_slot)


func is_card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


## A card that offers a wrong is open (a kept stall, the granary): {victim: the Person robbed, who is no witness of it, 0
## for none}, else {}. For the awareness eye.
func wrong_card() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not is_card_open() or not (_card_kind in ["stall", "granary"]):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd wrong_card:193")
	return {"victim": int(_card_ctx.get("keeper", 0)) if _card_kind == "stall" else 0}


# ------------------------------------------------------------------ interact

## The interact key near the granary, the notice board or a working stall. True when it opened a card.
func try_interact(pos: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	if _deeds() == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd try_interact:202")
	var flat := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd try_interact:203")
	if flat.distance_to(Vector2(ValleyDeeds.NOTICE_BOARD_POS.x, ValleyDeeds.NOTICE_BOARD_POS.z)) <= BOARD_REACH_M:
		open_board()
		return true
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd try_interact:206")
	if flat.distance_to(Vector2(ValleyDeeds.GRANARY_POS.x, ValleyDeeds.GRANARY_POS.z)) <= GRANARY_REACH_M:
		open_granary()
		return true
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd try_interact:209")
	var keeper := _stall_keeper_near(pos) if not ValleySiegeLook.stalls_shut(_session()) else 0
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd try_interact:210")
	if keeper != 0:
		open_stall(keeper)
		return true
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd try_interact:213")
	if shut_stall_near(pos) >= 0:
		_toast(closed_stall_line())
		return true
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd try_interact:216")
	return false


## The market stall (its index in the market's stall anchors) whose front `pos` stands at, -1 when none. Asked only
## when nobody keeps a stall there (round ten: the card opens only at a manned stall).
func shut_stall_near(pos: Vector3) -> int:
	var zzt := Time.get_ticks_usec()
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd shut_stall_near:223")
	var places: Variant = r.get(&"places") if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd shut_stall_near:224")
	if places == null or not (places as Object).call(&"has_anchor", "market", "stall_front"):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd shut_stall_near:226")
	var flat := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd shut_stall_near:227")
	for i in int((places as Object).call(&"anchor_count", "market", "stall_front")):
		var front: Vector2 = (places as Object).call(&"anchor", "market", "stall_front", i)
		if flat.distance_to(front) <= STALL_REACH_M:
			return i
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd shut_stall_near:231")
	return -1


## The front of stall `i` (world, at `y`), for the interact pick.
func stall_front_at(i: int, y: float) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_front_at:237")
	var places: Variant = r.get(&"places") if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_front_at:238")
	if places == null:
		return Vector3(0.0, y, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_front_at:240")
	var f: Vector2 = (places as Object).call(&"anchor", "market", "stall_front", i)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_front_at:241")
	return Vector3(f.x, y, f.y)


## What a shut stall says, by the hour: its keeper sleeps at night, drinks at the Flagon in the evening, opens at half
## past seven, and is about the square at midday.
func closed_stall_line() -> String:
	var zzt := Time.get_ticks_usec()
	if ValleySiegeLook.stalls_shut(_session()):
		return ValleySiegeLook.word("stall_shut")       # lane N item 26: packed away for the siege
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd closed_stall_line:249")
	var by := shut_stall_near(_player_pos())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd closed_stall_line:250")
	if by >= 0 and ValleySiegeLook.bare_at(valley, stall_front_at(by, 0.0)):
		return HungryNight._w("stall_bare")             # cloud PR: a small town in a dark age has more stalls than trade
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd closed_stall_line:252")
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd closed_stall_line:253")
	var clock: Variant = r.get(&"clock") if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd closed_stall_line:254")
	return stall_line_now(int((clock as Object).call(&"minute_of_day")) if clock != null else 12 * 60)


## The shut stall's line at minute `m`: by day, the keepers who march with the levy are named.
func stall_line_now(m: int) -> String:
	var zzt := Time.get_ticks_usec()
	var rw: Variant = _session().get(&"realm_watch")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_line_now:260")
	if stalls_kept_at(m) and rw is RealmWatch:
		var gone := (rw as RealmWatch).levied_keepers()      # AUDIT_2 R3-L8: a levied keeper's stall says so
		if not gone.is_empty():
			return ScreenWords.w("valley.deeds_presenter.nobody_minds_the_stall_with_the", {"join": " and ".join(PackedStringArray(gone)), "gone": "marches" if gone.size() == 1 else "march"})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_line_now:264")
	var we := WeWeatherLife.on(valley)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_line_now:265")
	if stalls_kept_at(m) and we != null and we.shut_stall_line() != "":
		return we.shut_stall_line()                          # cloud WE: covered and tied down against the storm
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_line_now:267")
	return stall_line_at(m)


## Whether the market's stalls are kept at this minute of the day (a keeper may still step away at midday).
static func stalls_kept_at(minute: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var h := posmod(minute, 1440) / 60.0
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stalls_kept_at:273")
	return h >= 7.5 and h < 18.0


static func stall_line_at(minute: int) -> String:
	var zzt := Time.get_ticks_usec()
	var h := posmod(minute, 1440) / 60.0
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_line_at:278")
	if h >= 22.0 or h < 6.0:
		return ScreenWords.w("valley.deeds_presenter.the_stall_is_shuttered_and_its")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_line_at:280")
	if h < 7.5:
		return ScreenWords.w("valley.deeds_presenter.the_stall_is_still_shuttered")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_line_at:282")
	if h >= 18.0:
		return ScreenWords.w("valley.deeds_presenter.the_stall_is_shut_for_the_day")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_line_at:284")
	return ScreenWords.w("valley.deeds_presenter.nobody_minds_the_stall_just_now")


## Whose goods are sold here besides, on the card of a stall that is kept while others march. "" in peace.
func _minds_line() -> String:
	var zzt := Time.get_ticks_usec()
	var gone := _levied_keepers()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _minds_line:290")
	return "\n" + String(stall_cfg().get("minds", "")) % " and ".join(PackedStringArray(gone)) if not gone.is_empty() and stall_cfg().has("minds") else ""


func _stall_keeper_near(pos: Vector3) -> int:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _stall_keeper_near:295")
	var obs := observers()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _stall_keeper_near:296")
	var id: int = People.stall_keeper_near(dl.ensure(), obs, pos, KEEPER_REACH_M)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _stall_keeper_near:297")
	return id


func open_granary() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:302")
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:303")
	var st: Dictionary = s.get_structure_state(0)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:304")
	var burned := bool(st.get("granary_burned", false))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:305")
	var grain: int = dl.pack_grain(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:306")
	var body := ThemeData.word("granary.body", ScreenWords.w("valley.deeds_presenter.sheaves_of_the_valleys_tithe"))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:307")
	body = TownLives.renamed(dl.store.lives if dl.store != null else {}, "wendel_marsh", body)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:308")
	if AwayTown.is_away(valley):   # cloud Y: another town's granary has its own keeper
		body = ScreenWords.w("valley.deeds_presenter.sheaves_of_the_tithe_of_lie", {"s": s.settlement_name()})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:310")
	if burned:
		body = ThemeData.word("granary.burned", ScreenWords.w("valley.deeds_presenter.blackened_posts_stand_over_a"))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:312")
	var mark := OldDeeds.granary(s.chronicle, s.active_settlement_id, player_slot)   # cloud PR: what somebody did here years ago
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:313")
	if not mark.is_empty():
		body += "\n" + String(mark.line)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:315")
	var facts: Array = [{"k": ScreenWords.w("valley.deeds_presenter.condition"), "v": ScreenWords.w("valley.deeds_presenter.burnt_out") if burned else (ScreenWords.w("valley.deeds_presenter.restocked") if bool(st.get("granary_resupplied", false)) else ScreenWords.w("valley.deeds_presenter.sound"))}]
	# Cloud M part 4: an open shortage, in the Chronicle's numbers, and what giving grain would do.
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:317")
	var sh := ValleyDeedConsequences.shortage(s, s.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:318")
	var need_txt := ""
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:319")
	if bool(sh.get("open", false)):
		facts.append({"k": ScreenWords.w("valley.deeds_presenter.shortage"), "v": ScreenWords.w("valley.deeds_presenter.grain_for_days_days_lift_it", {"days": ValleyDeedConsequences._days(float(sh.days_of_grain)), "sh": int(sh.lift_days)})})
		facts.append({"k": ScreenWords.w("valley.deeds_presenter.grain_at_market"), "v": ScreenWords.w("valley.deeds_presenter.a_measure", {"money": VoiceWords.money(int(sh.grain_cp))})})
		need_txt = ScreenWords.w("valley.deeds_presenter.would_lift_the_shortage", {"count": VoiceWords.count(int(sh.measures), "measure")})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:323")
	var choices: Array = [
		{"id": "deliver", "text": ThemeData.word("granary.deliver", ScreenWords.w("valley.deeds_presenter.give_your_grain_to_the_granary")), "enabled": grain > 0,
			"hint": (ScreenWords.w("valley.deeds_presenter.you_carry_of_grain", {"count": VoiceWords.count(grain, "measure")}) if grain > 0 else ScreenWords.w("valley.deeds_presenter.you_carry_no_grain_the_market")) + need_txt},
	]
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:327")
	choices.append_array(ValleyCarters.choices(valley, player_slot))          # grain another town wants: the carters take it
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:328")
	choices.append_array([
		{"id": "burn", "text": ThemeData.word("granary.burn", ScreenWords.w("valley.deeds_presenter.set_the_thatch_alight")), "enabled": not burned, "harm": true,
			"hint": burn_hint() + WeWeatherLife.cover_hint(valley, true)},
	])
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:332")
	_card_kind = "granary"
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:333")
	_ensure_card()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_granary:334")
	return _card.present({"title": String(mark.get("title", ThemeData.word("granary.title", ScreenWords.w("valley.deeds_presenter.the_tithe_granary")))), "subtitle": s.settlement_name(),
		"body": body, "facts": facts,
		"choices": choices, "show_hints": true, "realm_material": "forge_iron"})


## What he can see of a fire before he sets it (cloud WE): a wet thatch will not take, and in a wind the sparks fly on.
func burn_hint() -> String:
	var zzt := Time.get_ticks_usec()
	match WeatherActs.thatch_refuses(_session()):
		&"rain":
			return ThemeData.word("granary.wet_rain", ScreenWords.w("valley.deeds_presenter.the_thatch_runs_with_rain"))
		&"soaked":
			return ThemeData.word("granary.wet_soaked", ScreenWords.w("valley.deeds_presenter.the_thatch_is_still_soaked"))
		&"snow":
			return ThemeData.word("granary.wet_snow", ScreenWords.w("valley.deeds_presenter.the_thatch_lies_under_snow"))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd burn_hint:348")
	var line := ThemeData.word("granary.burn_hint", ScreenWords.w("valley.deeds_presenter.fire_is_a_deed"))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd burn_hint:349")
	if ValleyWeatherFire.of(valley).lee_roofs("granary") > 0:
		line += " " + ThemeData.word("granary.wind", ScreenWords.w("valley.deeds_presenter.the_wind_blows_toward_the_next"))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd burn_hint:351")
	return line


func open_board() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:356")
	var bd := _board()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:357")
	var rows: Array = bd.notices(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:358")
	ValleyPleas.saw(s, player_slot, rows.slice(0, 5))    # cloud MQ: what he read here and leaves, somebody tells him the end of
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:359")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:360")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:361")
	for n: Dictionary in rows.slice(0, 5):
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
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:372")
	var notice := {}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:373")
	if not bd.proclamations.is_empty():
		var p: Dictionary = bd.proclamations[0]
		notice = {"title": ScreenWords.w("valley.deeds_presenter.proclamation", {"p": String(p.date)}), "text": String(p.text)}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:376")
	var war := ValleyService.war_word_of(s)          # cloud U: a war within reach, and who calls for hands
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:377")
	if war != "":
		facts.append({"k": ValleyService.W("near.fact"), "v": war})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:379")
	for p2: Dictionary in bd.proclamations.slice(1, 3):
		facts.append({"k": String(p2.date), "v": String(p2.title) + (ScreenWords.w("valley.deeds_presenter.settled_by_others") if String(p2.kind) == "moot" else "")})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:381")
	var law_book := RealmLawBook.of(s)               # cloud U laws: what holds here, in plain words
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:382")
	if law_book != null and not law_book.board_choice().is_empty():
		choices.append(law_book.board_choice())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:384")
	var feast := TownFeast.notice(s)                                                              # cloud PR: a feast today or near
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:385")
	if not feast.is_empty():
		facts.push_front(feast)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:387")
	var fair := TownFair.notice(valley)                                                             # cloud CT: the season's fair, days before
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:388")
	if not fair.is_empty():
		facts.push_front(fair)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:390")
	for k: Dictionary in OldDeeds.customs(s.chronicle, s.active_settlement_id, player_slot):      # cloud PR: the days this town keeps
		facts.append({"k": String(k.name), "v": ScreenWords.w("valley.deeds_presenter.kept_since", {"when": String(k.when), "why": String(k.why), "years": String(k.years),
			"today": ScreenWords.w("valley.deeds_presenter.it_is_today") if int(k.days_to) == 0 else ""})})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:393")
	var body := ThemeData.word("board.body", ScreenWords.w("valley.deeds_presenter.notices_are_nailed_one_over")) if not rows.is_empty() else ThemeData.word("board.empty", ScreenWords.w("valley.deeds_presenter.old_nail_holes_and_a_torn"))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:394")
	_card_kind = "board"
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:395")
	_ensure_card()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_board:396")
	return _card.present({"title": ThemeData.word("board.title", ScreenWords.w("valley.deeds_presenter.the_notice_board")), "subtitle": s.settlement_name(), "body": body, "facts": facts,
		"notice": notice, "choices": choices, "show_hints": true, "realm_material": "manuscript"})


func open_stall(keeper: int, notice: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:402")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:403")
	var nm: String = dl.store.display_name(keeper)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:404")
	_card_kind = "stall"
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:405")
	_card_ctx = {"keeper": keeper}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:406")
	_ensure_card()
	# Audit 1 item 5 (cloud W): the stall trades. Every stall sells the staple (a measure of grain, the theme's own words)
	# and its own line of goods (data/travel/road_travel_live.json "stalls"), and buys any good in the pack at the
	# market's sell price, in cloud F's card shape (`buy:<good>`, `sell:<good>`). A sale gluts the good on Belorgard's
	# board (ValleyLand's glut, every good), so what a merchant sells moves the price the next buyer gets.
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:411")
	var line := stall_goods(keeper)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:412")
	var sf: ValleySurfaces = s.surfaces
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:413")
	var manner := ValleyRegard.keeper_manner(s, player_slot, dl.store, keeper)      # a warrant shuts doors (SP S26)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:414")
	sf.risk_bp.erase(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:415")
	if manner == "dear":
		sf.risk_bp[player_slot] = int((ValleyRegard.data().get("keepers", {}) as Dictionary).get("dear_bp", 15000))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:417")
	sf.stand_at_counter(player_slot, keeper, _haggle_day())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:418")
	var choices: Array = [
		{"id": "buy_grain", "text": ThemeData.word("stall.buy", ScreenWords.w("valley.deeds_presenter.buy_a_measure_of_grain")), "enabled": true, "hint": grain_offer()},
	]
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:421")
	var barter := sf.exchange != null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:422")
	if not barter:      # what a measure costs now, and how many the stall has yet today (ValleyLand.day_stock_left)
		var grain_left := int(sf.market.stock.get(&"grain", 0))
		choices[0]["enabled"] = grain_left > 0
		choices[0]["hint"] = ScreenWords.put(String(stall_cfg().get("grain_hint", ScreenWords.w("valley.deeds_presenter.d_copper_a_measure_d_left_today"))), [sf.buy_price_for(player_slot, &"grain"), grain_left]) \
			if grain_left > 0 else String(stall_cfg().get("grain_out", ScreenWords.w("valley.deeds_presenter.sold_out_more_comes_at_dawn")))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:427")
	if spoken_for(&"grain"):
		choices[0]["enabled"] = false
		choices[0]["hint"] = HungryNight._w("spoken_for")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:430")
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
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:442")
	var keys := ValleySurfaces.BASE_PRICES.keys()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:443")
	keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:444")
	var sells := 0
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:445")
	for gk: StringName in keys:
		if sf.goods_of(player_slot, gk) <= 0 or sells >= int(stall_cfg().get("sells_max", 5)):
			continue
		sells += 1
		var sp := sf.sell_price_for(player_slot, gk)
		choices.append({"id": "sell:" + String(gk), "text": SettlementServices.word("sell") % [ValleySurfaces.display_name(gk), sp],
			"enabled": barter or int(sf.market.merchant_coin) >= sp, "hint": SettlementServices.word("sell_hint") % sf.goods_of(player_slot, gk)})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:452")
	var word_row := ValleyMatters.stall_row(valley, String((dl.store.extra.get(keeper, {}) as Dictionary).get("key", "")))   # cloud MQ: a side of the town's quarrel can be spoken to
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:453")
	if not word_row.is_empty():
		choices.push_front(word_row)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:455")
	if not barter:
		choices.append(_haggle_row(keeper))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:457")
	choices.append({"id": "steal", "text": ScreenWords.w("valley.deeds_presenter.lift_something_while_looks_away", {"dl": dl.store.first_name(keeper)}), "enabled": true, "harm": true,
		"hint": ScreenWords.w("valley.deeds_presenter.theft_is_a_deed_eyes_in_the") + WeWeatherLife.cover_hint(valley)})
	# Silencing a witness (law.md): the one you robbed works behind this counter, so the word with them starts here.
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:460")
	var hush: Dictionary = ValleyLaw.of(s).silence_stake(player_slot, keeper) if ValleyLaw.of(s) != null else {}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:461")
	if not hush.is_empty():
		choices.append({"id": "word", "text": ScreenWords.w("valley.deeds_presenter.have_a_quiet_word_with_about", {"name": dl.store.first_name(keeper), "what": String((hush.values()[0] as Dictionary).what)}),
			"enabled": true, "hint": ScreenWords.w("valley.deeds_presenter.coin_or_fear_may_keep_a_mouth")})
	# Cloud CT penance (A48): who still owes this one a word can say it here; behind a counter the key only trades.
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:465")
	var owes := TownPenance.owed(valley)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:466")
	if hush.is_empty() and not owes.is_empty() and int(dl.person_by_key(String(owes["who"]))) == keeper:
		choices.append({"id": "word", "text": TownPenance.word("say"), "enabled": true, "hint": TownPenance.word("say_hint", {"name": String(owes["name"])})})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:468")
	choices.append({"id": "wares", "text": ScreenWords.w("valley.deeds_presenter.look_over_the_wares"), "enabled": true, "hint": ScreenWords.w("valley.deeds_presenter.clothes_food_a_knife_or_a_bow")})
	# Cloud X B2 law: goods in the pack can be offered; an honest stall will not buy what is marked stolen.
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:470")
	var law: ValleyLaw = ValleyLaw.of(_session())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:471")
	if law != null and not law.pack_goods(player_slot).is_empty():
		choices.append({"id": "offer_goods", "text": ScreenWords.w("valley.deeds_presenter.offer_the_goods_in_your_pack", {"dl": dl.store.first_name(keeper)}), "enabled": true,
			"hint": ScreenWords.w("valley.deeds_presenter.an_honest_stall_buys_clean")})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:474")
	choices.append_array(ValleyHuntingLaw.of(valley).stall_rows(valley, player_slot, keeper))   # cloud WE: game, and whether he will be asked for a licence
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:475")
	choices.append_array(ValleyRumours.stall_choices(valley))   # cloud U: the valley's map, as the innkeeper sells it
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:476")
	if manner == "refuse":      # nothing is sold or bought over this counter; a hand or a word may still cross it
		choices = choices.filter(func(c: Dictionary) -> bool: return String(c["id"]) in ["steal", "word"])
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:478")
	var deals: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:479")
	for g2: String in line:
		deals.append(ValleySurfaces.display_name(StringName(g2)).to_lower())
	# A dearth is spoken of where it is paid for (a world may open in one).
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:482")
	var dearth := ""
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:483")
	if not barter and int((sf.market.price_mult_bp as Dictionary).get(&"grain", 0)) >= int(stall_cfg().get("grain_dear_at_bp", 25000)):
		dearth = "\n" + String(stall_cfg().get("grain_dear", "")) % dl.store.first_name(keeper)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:485")
	if not barter and ValleyEconomyNews.easing((s.chronicle.call(&"prices", s.active_settlement_id) as Dictionary).get("goods", []), "grain", int(stall_cfg().get("easing_bp", 400))):
		dearth = "\n" + String(stall_cfg().get("grain_easing", "")) % dl.store.first_name(keeper)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:487")
	var carts := _relief_said(keeper) if not barter else ""
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:488")
	if carts != "":
		dearth = "\n" + carts
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:490")
	if dearth == "" and not barter:
		dearth = _want_said(keeper, line)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:492")
	var facts: Array = [{"k": SettlementServices.word("fact_purse"), "v": SettlementServices.word("money") % sf.coin_of(player_slot)},
		{"k": SettlementServices.word("fact_stall_purse"), "v": SettlementServices.word("money") % int(sf.market.merchant_coin)}]
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:494")
	var spec := {"title": ScreenWords.put(ThemeData.word("stall.title", ScreenWords.w("valley.deeds_presenter.ss_stall")), [dl.store.first_name(keeper)]), "subtitle": ThemeData.word("stall.place", ScreenWords.w("valley.deeds_presenter.the_market_square")),
		"body": ScreenWords.put(ThemeData.word("stall.body", ScreenWords.w("valley.deeds_presenter.s_is_busy_with_another_customer")), [nm])
			+ "\n" + ScreenWords.put(String(stall_cfg().get("deals_in", ScreenWords.w("valley.deeds_presenter.deals_in_s"))), [", ".join(deals)]) + _minds_line() + dearth
			if manner == "" else ValleyRegard.keeper_line(manner, dl.store.first_name(keeper)) + ("" if manner == "refuse" else dearth),
		"facts": facts, "choices": choices, "show_hints": true, "realm_material": "forge_iron"}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:499")
	var law_book := RealmLawBook.of(s)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:500")
	if law_book != null and not law_book.market_fact().is_empty():
		facts.append(law_book.market_fact())     # cloud U laws: the law the prices stand under
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:502")
	if not notice.is_empty():
		spec["notice"] = notice
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_stall:504")
	return _card.present(spec)


## The keeper on the grain a ruler has sent while bread is dear: on its way, lost on the road, or just come ("" none).
func _relief_said(keeper: int) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _relief_said:510")
	var sid: int = s.active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _relief_said:511")
	var at := float(stall_cfg().get("dear_at", 1.5))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _relief_said:512")
	var goods: Array = (s.chronicle.call(&"prices", sid) as Dictionary).get("goods", [])
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _relief_said:513")
	if not goods.any(func(g: Dictionary) -> bool: return String(g.get("theme_id", "")) == "grain" and float(g.get("index_ratio", 1.0)) >= at):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _relief_said:515")
	var back := maxi(0, int(s.chronicle.call(&"event_count")) - int(stall_cfg().get("events_back", 600)))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _relief_said:516")
	var r := ValleyEconomyNews.relief(s.chronicle.call(&"view").call(&"get_active_caravans"), s.chronicle.call(&"events_since", back, 0.0, false), sid, int(s.chronicle.call(&"get_tick")))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _relief_said:517")
	var w: Dictionary = stall_cfg().get("relief", {})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _relief_said:518")
	if String(r["what"]) == "":
		return ""
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _relief_said:520")
	var n := int(r["days"])
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _relief_said:521")
	var when := String(w["today"]) if n <= 0 else (String(w["tomorrow"]) if n == 1 else String(w["days"]).format({"n": n}))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _relief_said:522")
	return String(w[r["what"]]).format({"name": _deeds().store.first_name(keeper), "from": s.settlement_name(int(r["from"])), "when": when})


## The keeper on the dear ware of the stall's own line that lacks something to be made of ("" when none does).
func _want_said(keeper: int, line: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _want_said:528")
	var goods: Array = (s.chronicle.call(&"prices", s.active_settlement_id) as Dictionary).get("goods", [])
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _want_said:529")
	for g: String in line:
		var want := ValleyEconomyNews.want_behind(goods, g)
		if want != "" and want != g:
			var good := ValleySurfaces.display_name(StringName(g)).to_lower()
			return "\n" + String(stall_cfg().get("want_said", "")).replace("{good|cap}", good.left(1).to_upper() + good.substr(1)).format(
				{"name": _deeds().store.first_name(keeper), "input": ValleySurfaces.display_name(StringName(want)).to_lower()})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _want_said:535")
	return ""


static func stall_cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyRoadTravel.cfg("stalls")


## The goods `keeper`'s stall deals in: the line of the stall they stand at (by the market's stall anchors), or by
## their id when they stand at none. Grain, the staple, is sold at every stall besides.
func stall_goods(keeper: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var lines: Array = stall_cfg().get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_goods:546")
	if lines.is_empty():
		return ["grain"]
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_goods:548")
	var i := shut_stall_near(_player_pos())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_goods:549")
	if i < 0:
		i = posmod(keeper, lines.size())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_goods:551")
	var deals: Array = (lines[i % lines.size()] as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_goods:552")
	deals.append_array(minded_goods(i, _kept_stalls(), lines) if not _levied_keepers().is_empty() else [])
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_goods:553")
	var out: Array = ["grain"]
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_goods:554")
	for g: Variant in deals:
		if ValleySurfaces.BASE_PRICES.has(StringName(str(g))) and not (String(g) in out):
			out.append(String(g))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd stall_goods:557")
	return out


## Cloud CT: while keepers march with the levy, the stalls still kept sell the goods of those that stand empty, shared out
## in turn, so that a war of months takes no good off the market altogether. `kept`: the indices of the stalls with somebody
## behind them.
static func minded_goods(i: int, kept: Array, lines: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd minded_goods:565")
	var at := kept.find(i)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd minded_goods:566")
	if at < 0:
		return out
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd minded_goods:568")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd minded_goods:569")
	for k in lines.size():
		if not kept.has(k):
			if n % kept.size() == at:
				out.append_array(lines[k] as Array)
			n += 1
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd minded_goods:574")
	return out


func _levied_keepers() -> Array:
	var zzt := Time.get_ticks_usec()
	var rw: Variant = _session().get(&"realm_watch")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _levied_keepers:579")
	return (rw as RealmWatch).levied_keepers() if rw is RealmWatch else []


## The market's stalls with a keeper behind them now, by index.
func _kept_stalls() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _kept_stalls:585")
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _kept_stalls:586")
	var places: Variant = r.get(&"places") if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _kept_stalls:587")
	if places == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _kept_stalls:589")
	for i in int((places as Object).call(&"anchor_count", "market", "stall_vendor")):
		var at: Vector2 = (places as Object).call(&"anchor", "market", "stall_vendor", i)
		if _stall_keeper_near(Vector3(at.x, _player_pos().y, at.y)) != 0:
			out.append(i)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _kept_stalls:593")
	return out


func open_arrest() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:598")
	var r: Dictionary = dl.arrest_choice(player_slot, "open")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:599")
	if not bool(r.get("ok", false)):
		return r
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:601")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:602")
	for m: Dictionary in r.menu:
		if String(m.id).begins_with("arrest:"):
			choices.append(_arrest_row(String(m.id), String(m.label), r))
			PrisonBars.on_arrest_row(_session(), player_slot, choices[-1])   # cloud SK magic: who broke out does not pay his way
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:606")
	var law: ValleyLaw = ValleyLaw.of(_session())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:607")
	if law != null and law.may_give_word(player_slot, r.get("charges", [])):       # cloud SK act: charm.act_word
		choices.append({"id": "arrest:word", "text": SkActs.words(_session(), "act.charm.word"), "enabled": true, "hint": SkActs.words(_session(), "act.charm.word.hint")})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:609")
	_card_kind = "arrest"
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:610")
	_ensure_card()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:611")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:612")
	if String(r.get("charge_words", "")) != "":
		# The one wanted record's charge sheet: every crime the town can put to you, named, and what it costs.
		facts.append({"k": ScreenWords.w("valley.deeds_presenter.charged_with"), "v": String(r.charge_words)})
		facts.append({"k": "Fine", "v": VoiceWords.money(int(r.get("fine", 0)))})  # l10n: ok (kinds of deeds, as the Chronicle files them)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:616")
	facts.append_array(RealmLawLife.sheet_facts(_session(), r.get("charges", [])))   # cloud U laws: which law asks it
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:617")
	facts.append({"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": VoiceWords.money(int(r.get("purse", 0)))})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_arrest:618")
	return _card.present({"title": String(r.guard.guard_name), "subtitle": ScreenWords.w("valley.deeds_presenter.the_watch_of", {"session": ValleyLaw.of(_session()).here_name()}),
		"body": "\n".join(r.lines), "facts": facts,
		"choices": choices, "show_hints": true, "realm_material": "forge_iron"})


## One choice of the arrest card. "Pay the fine" is offered only when the one purse holds the fine (WS5c).
static func _arrest_row(id: String, label: String, r: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fine := int(r.get("fine", 0))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _arrest_row:626")
	var purse := int(r.get("purse", 0))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _arrest_row:627")
	match id:
		"arrest:pay":
			if bool(r.get("affordable", true)):
				return {"id": id, "text": label, "enabled": true, "hint": ScreenWords.w("valley.deeds_presenter.the_watch_takes_from_your_purse", {"money": VoiceWords.money(fine)})}
			return {"id": id, "text": label, "enabled": false,
				"hint": ScreenWords.w("valley.deeds_presenter.your_purse_holds_short_of_the", {"money": VoiceWords.money(purse), "fine": int(fine - purse)})}
		"arrest:jail":
			return {"id": id, "text": label, "enabled": true, "hint": ScreenWords.w("valley.deeds_presenter.a_night_in_the_cells_and_the")}
		_:
			return {"id": id, "text": label, "enabled": true, "harm": true, "hint": ScreenWords.w("valley.deeds_presenter.steel_against_the_watch_the")}


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _on_choice:641")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _on_choice:642")
	var pos := _player_pos()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _on_choice:643")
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
			elif id == "steal":
				close_card()
				_done(dl.steal_from_stall(player_slot, pos, observers(), _los))
			elif id == "word":
				var who := int(_card_ctx.get("keeper", 0))
				close_card()
				ValleyTalk.of(valley).talk_to(who)
			elif id == "wares":
				close_card()
				if valley.get("valley_gear") is ValleyGear:
					(valley.get("valley_gear") as ValleyGear).open_shop("market")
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
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd grain_offer:731")
	return ScreenWords.put(ThemeData.word("stall.buy_offer", ScreenWords.w("valley.deeds_presenter.s_at_todays_price_your_purse")), [VoiceWords.money(s.surfaces.buy_price_for(player_slot, &"grain")), int(s.surfaces.coin_of(player_slot))])


## The answer to an arrest and all that follows from it, whether he gave it on the card or in the talk (ValleyTalk): a fine
## answers the bounty, going quietly is a cell and time, resisting a charge of its own.
func arrest_act(choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = _deeds().arrest_choice(player_slot, choice)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd arrest_act:738")
	var law: ValleyLaw = ValleyLaw.of(_session())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd arrest_act:739")
	if law == null or not bool(r.get("ok", false)):
		return r
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd arrest_act:741")
	law.on_arrest(player_slot, r)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd arrest_act:742")
	if String(r.get("outcome", "")) == "combat":
		# Resisting costs (AUDIT_1 item 9): a charge of its own and a higher bounty, the guard's blow, and he
		# keeps after you (the card comes back once you have had RESIST_GRACE_S to run).
		var rs := law.resist(player_slot, int((r.get("guard", {}) as Dictionary).get("guard", 0)), _player_pos(), observers())
		r["resisted"] = String(rs.get("line", ""))
		_resist_grace = RESIST_GRACE_S
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd arrest_act:748")
	return r


## A measure of grain from the stall, paid from the one purse (the bus's canonical buy), with the purse's mirrors
## brought in step. Returns what the player is told.
func buy_grain() -> String:
	var zzt := Time.get_ticks_usec()
	return buy_good(&"grain")


## Cloud PR: where the roads are walked by night and food is dear, a stranger gets so much of it a day and no more; the
## rest is the town's (HungryNight's data, `food`). What he had today is kept with the journey.
func spoken_for(good: StringName) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd spoken_for:761")
	var f: Dictionary = HungryNight.doc().get("food", {})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd spoken_for:762")
	if s == null or not String(good) in (f.get("goods", []) as Array) or HungryNight.kinds_for(HungryNight.JK.overrides_of(s)).is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd spoken_for:764")
	if int((s.surfaces.market.price_mult_bp as Dictionary).get(good, 0)) < int(f.get("dear_at_bp", 15000)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd spoken_for:766")
	var had: Dictionary = s.journey.get("food_had", {}) if s.journey.get("food_had") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd spoken_for:767")
	return int(had.get("day", -1)) == _today() and int(had.get(String(good), 0)) >= int(f.get("a_day", 2))


func _count_food(good: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _count_food:772")
	if HungryNight.kinds_for(HungryNight.JK.overrides_of(s)).is_empty() or not String(good) in ((HungryNight.doc().get("food", {}) as Dictionary).get("goods", []) as Array):
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _count_food:774")
	var had: Dictionary = s.journey.get("food_had", {}) if s.journey.get("food_had") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _count_food:775")
	if int(had.get("day", -1)) != _today():
		had = {"day": _today()}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _count_food:777")
	had[String(good)] = int(had.get(String(good), 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _count_food:778")
	s.journey["food_had"] = had


func _today() -> int:
	var zzt := Time.get_ticks_usec()
	return int(_session().chronicle.call(&"get_tick")) / 1440


## One unit of `good` from the stall (the bus's canonical buy at Belorgard's market), the purse's mirrors brought in
## step. Returns what the player is told.
func buy_good(good: StringName) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:789")
	if spoken_for(good):
		return HungryNight._w("spoken_for")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:791")
	var price: int = s.surfaces.buy_price_for(player_slot, good)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:792")
	var c0: int = s.surfaces.coin_of(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:793")
	var g0: int = s.surfaces.goods_of(player_slot, good)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:794")
	var gname := ValleySurfaces.display_name(good).to_lower()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:795")
	var barter: bool = s.surfaces.exchange != null   # B5: the theme's exchange rule pays the stall in goods
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:796")
	if not s.surfaces.can_pay(player_slot, price):
		if barter:
			return ThemeSitesLedger.word("stall_cannot_pay", ScreenWords.w("valley.deeds_presenter.you_carry_nothing_the_stall"))
		if good == &"grain":
			return ScreenWords.w("valley.deeds_presenter.a_measure_of_grain_costs_today", {"money": VoiceWords.money(price), "c0": c0})
		return ScreenWords.w("valley.deeds_presenter.costs_today_and_your_purse", {"display_name": ValleySurfaces.display_name(good), "money": VoiceWords.money(price), "c0": c0})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:802")
	s.surfaces.submit(player_slot, &"buy", {source = &"market", good = good, qty = 1})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:803")
	s.surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:804")
	if barter:
		var ex: Dictionary = s.surfaces.last_exchange
		if ex.is_empty():
			return ScreenWords.w("valley.deeds_presenter.the_stall_has_no_to_spare_today", {"gname": gname})
		return ThemeSitesLedger.word("stall_bought", "You trade {give_qty} {give} for a measure.").replace("{give_qty}", ValleySurfaces._qty_words(float(ex.qty))).replace("{give}", String(ex.name))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:809")
	if s.get(&"purse") != null:
		s.purse.reconcile(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:811")
	_deeds().reconcile_purse(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:812")
	if s.surfaces.goods_of(player_slot, good) == g0:
		if s.surfaces.market_closed_reason != "":
			return SettlementServices.word("no_trade_why") % s.surfaces.market_closed_reason
		return ScreenWords.w("valley.deeds_presenter.the_stall_has_no_to_spare_today", {"gname": gname})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:816")
	_count_food(good)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:817")
	if good == &"grain":
		return ScreenWords.w("valley.deeds_presenter.you_buy_a_measure_of_grain_for", {"money": VoiceWords.money(c0 - s.surfaces.coin_of(player_slot))})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd buy_good:819")
	return SettlementServices.word("bought") % [gname, c0 - s.surfaces.coin_of(player_slot)]


## One unit of `good` from the pack sold to the stall (the bus's canonical sell at Belorgard's market: the stall's
## purse pays, the board gluts). Returns what the player is told.
func sell_good(good: StringName) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd sell_good:826")
	var c0: int = s.surfaces.coin_of(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd sell_good:827")
	var g0: int = s.surfaces.goods_of(player_slot, good)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd sell_good:828")
	if g0 <= 0:
		return ScreenWords.w("valley.deeds_presenter.you_carry_no", {"display_name": ValleySurfaces.display_name(good).to_lower()})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd sell_good:830")
	s.surfaces.submit(player_slot, &"sell", {source = &"market", good = good, qty = 1})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd sell_good:831")
	s.surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd sell_good:832")
	if s.get(&"purse") != null:
		s.purse.reconcile(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd sell_good:834")
	_deeds().reconcile_purse(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd sell_good:835")
	if s.surfaces.goods_of(player_slot, good) == g0:
		return SettlementServices.word("no_trade_why") % (s.surfaces.market_closed_reason if s.surfaces.market_closed_reason != "" else ScreenWords.w("valley.deeds_presenter.the_stalls_purse_is_too_thin"))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd sell_good:837")
	if s.surfaces.exchange != null and not s.surfaces.last_exchange.is_empty():
		return ScreenWords.w("valley.deeds_presenter.you_sell_for", {"display_name": ValleySurfaces.display_name(good).to_lower(), "qty_words": ValleySurfaces._qty_words(float(s.surfaces.last_exchange.qty)), "s": String(s.surfaces.last_exchange.name)})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd sell_good:839")
	return SettlementServices.word("sold") % [ValleySurfaces.display_name(good).to_lower(), s.surfaces.coin_of(player_slot) - c0]


# ------------------------------------------------------------------ haggling (cloud W; the rules: ValleyHaggle)

func _haggle_day() -> int:
	var zzt := Time.get_ticks_usec()
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _haggle_day:846")
	return int(_session().chronicle.call(&"get_tick")) / 1440


func _haggle_row(keeper: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyHaggle.row(_session().surfaces, player_slot, keeper, _haggle_day(), _deeds().store.first_name(keeper))


## The talk itself: his mood in words, what he asks now, and what the player may say.
func open_haggle(keeper: int, said := "haggle.open") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_haggle:856")
	var sf: ValleySurfaces = _session().surfaces
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_haggle:857")
	var t: Dictionary = _card_ctx.get("talk", {})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_haggle:858")
	if t.is_empty():
		var lv: int = sf.skill_book.level(player_slot, "trade") if sf.skill_book != null and sf.skill_book.has_slot(player_slot) else 0
		t = ValleyHaggle.opening(dl.store.persons[keeper].traits, dl.store.opinion(keeper, dl.person_of(player_slot)), lv, keeper ^ (_haggle_day() * 7919))
		t["side"] = "buy"
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_haggle:862")
	_card_kind = "haggle"
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_haggle:863")
	_card_ctx = {"keeper": keeper, "talk": t}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_haggle:864")
	_ensure_card()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_haggle:865")
	var nm: String = dl.store.first_name(keeper)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_haggle:866")
	var buying := String(t.side) == "buy"
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_haggle:867")
	var ask := ValleyHaggle.sum_of(sf, player_slot, ValleyHaggle.good_of(sf, player_slot, stall_goods(keeper), buying), int(t.ask), buying)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_haggle:868")
	var talk := ValleyHaggle.talk_card(sf, player_slot, t, nm, stall_goods(keeper), _haggle_words(keeper, said, ask))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd open_haggle:869")
	return _card.present({"title": String(ValleyHaggle.cfg().get("title", "%s")) % nm, "subtitle": ThemeData.word("stall.place", ScreenWords.w("valley.deeds_presenter.the_market_square")),
		"body": talk["body"], "facts": [{"k": SettlementServices.word("fact_purse"), "v": SettlementServices.word("money") % sf.coin_of(player_slot)}],
		"choices": talk["choices"], "show_hints": true, "realm_material": "forge_iron"})


func _haggle_words(keeper: int, symbol: String, ask: int) -> String:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _haggle_words:876")
	var gr: Object = dl.dialogue.grammar if dl.dialogue != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _haggle_words:877")
	if gr != null and gr.has_symbol(symbol):
		var ctx: Dictionary = DialogueCtx.bark_ctx(dl.store, keeper, dl.person_of(player_slot))
		ctx["offer"] = {"price": VoiceWords.money(ask)}
		var text: String = gr.realise(symbol, ctx, keeper ^ int(dl.store.tick) ^ symbol.hash(), {"address": false, "quirk_tics": false, "transforms": false})
		if text != "":
			return "\"%s\"" % text
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _haggle_words:883")
	return ValleyHaggle.plain(symbol)


func _on_haggle(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var keeper := int(_card_ctx.get("keeper", 0))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _on_haggle:888")
	var t: Dictionary = _card_ctx.get("talk", {})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _on_haggle:889")
	if id == "leave" or t.is_empty():
		if int(t.get("ask", ValleyHaggle.BP)) < ValleyHaggle.BP:
			_strike(keeper, t, int(t.ask), "haggle.accept")      # he had come down already: that stands
			return
		_reopen_stall()
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _on_haggle:895")
	if id == "turn":
		t["side"] = "sell" if String(t.side) == "buy" else "buy"
		open_haggle(keeper)
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _on_haggle:899")
	var r := ValleyHaggle.offer(t, int(t.ask) if id == "take" else int(id.trim_prefix("offer:")))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _on_haggle:900")
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _on_haggle:901")
	if int(r.opinion) != 0:
		dl.store.nudge_rel(keeper, dl.person_of(player_slot), int(r.opinion))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _on_haggle:903")
	if String(r.end) == "":
		open_haggle(keeper, String(r.symbol))
	else:
		_strike(keeper, t, int(t.ask), String(r.symbol))


## What was settled holds at this keeper's stall until the day is out.
func _strike(keeper: int, t: Dictionary, ask: int, symbol: String) -> void:
	var zzt := Time.get_ticks_usec()
	t["ask"] = ask
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _strike:912")
	var deal := ValleyHaggle.strike(_session().surfaces, player_slot, keeper, _haggle_day(), t)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _strike:913")
	var line := (_haggle_words(keeper, symbol, 0) + " " + deal).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _strike:914")
	_toast(line)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _strike:915")
	_card_ctx = {"keeper": keeper}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _strike:916")
	open_stall(keeper)


## The stall card again after a trade, with the new prices and the pack (the trade stays at the counter).
func _reopen_stall() -> void:
	var zzt := Time.get_ticks_usec()
	var k := int(_card_ctx.get("keeper", 0))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _reopen_stall:922")
	if k != 0 and _card != null:
		open_stall(k)


func _done(rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not bool(rec.get("ok", false)):
		var why := String(rec.get("error", ScreenWords.w("valley.deeds_presenter.nothing_happens")))
		_toast(why.left(1).to_upper() + why.substr(1) + ".")
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _done:931")
	var w: Array = rec.get("witnesses", [])
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _done:932")
	var stand := where_you_stand(rec)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _done:933")
	if stand != "":
		_toast(stand)
	elif not w.is_empty():
		_toast(ScreenWords.w("valley.deeds_presenter.saw_you", {"deeds": _deeds().store.first_name(int(w[0]))}) + (ScreenWords.w("valley.deeds_presenter.so_did", {"count": VoiceWords.count(w.size() - 1, "other")}) if w.size() > 1 else ""))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _done:937")
	var world: Variant = valley.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _done:938")
	var ck := String(rec.get("chronicle", ""))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _done:939")
	if ck != "" and world != null and is_instance_valid(world) and world.has_method(&"apply_deed_voxel_update"):
		world.call(&"apply_deed_voxel_update", ck)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _done:941")
	if ck != "" and bool(rec.get("chronicle_ok", false)):
		_after_chronicle_deed(ck)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _done:943")
	deed_done.emit(rec)


## Play review item 18: after a crime the player is told where they stand, in the witness rule's own terms: nobody
## saw (no bystander in sight; a robbed keeper still knows the face across the stall and his word reaches the watch
## through the town's talk, ValleyLaw.charge_known), seen but not known (the hood), or who
## saw you and what the watch does about it: a guard within the cry's reach (ValleyLaw.HUE_M) takes the warrant and
## comes for you; with none near, the witness's word reaches the watch only through the town's talk. "" for a deed
## that is no crime.
var last_stand := ""


func where_you_stand(rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if not ValleyLaw.Judge.is_crime(StringName(String(rec.get("kind", "")))):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:958")
	var st: Object = _deeds().store
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:959")
	var w: Array = rec.get("witnesses", [])
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:960")
	var vic := int(rec.get("victim", 0))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:961")
	var vname: String = st.first_name(vic) if vic != 0 and st.persons.has(vic) else ""
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:962")
	var out := ""
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:963")
	var ev := int(rec.get("event", 0))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:964")
	if ev != 0 and st.events.has(ev) and not PeopleSim._is_crime_event(st.events[ev], st):
		last_stand = ""                    # an outlaw's fall, a blow in self-defence: the watch wants nobody for it
		return ""
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:967")
	var dead := StringName(String(rec.get("kind", ""))) == &"Kill"      # the dead name nobody
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:968")
	var victim_knows := not dead and vname != "" and ev != 0 and bool(rec.get("identified", true)) and not (st.info_row(vic, ev) as Dictionary).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:969")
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
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:981")
	var law_book := RealmLawBook.of(_session())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:982")
	var by_law := law_book.crime_line(String(rec.get("kind", ""))) if law_book != null and not w.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:983")
	if by_law != "":
		out = by_law + " " + out                 # cloud U laws: the law is named when it touches the player
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:985")
	var we := WeWeatherLife.on(valley)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:986")
	if we != null:
		out += we.hid_line(rec.get("weather_hid", []), st, String(rec.get("kind", "")) == "Arson")   # cloud WE: whom the weather kept from seeing it
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:988")
	last_stand = out
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd where_you_stand:989")
	return out


## Whom the cry over `rec` reached.
func _cry_words(rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var st: Object = _deeds().store
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _cry_words:995")
	var guard := String(rec.get("hue_and_cry", ""))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _cry_words:996")
	var gid := int(st.person_by_key(StringName(guard))) if guard != "" else 0
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _cry_words:997")
	if gid != 0:
		return ScreenWords.w("valley.deeds_presenter.the_cry_reaches_of_the_watch", {"st": st.display_name(gid)})
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _cry_words:999")
	return ScreenWords.w("valley.deeds_presenter.no_guard_was_near_enough_to")


## A deed of the local player's war band (ValleyWarBand: the captain cut down by a member): the world's side of
## `_done` (voxels, atlas, autosave), without the "saw you" toast (the witnesses saw the member).
func on_band_deed(rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not bool(rec.get("ok", false)):
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_band_deed:1007")
	var world: Variant = valley.get(&"world") if valley != null and is_instance_valid(valley) else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_band_deed:1008")
	var ck := String(rec.get("chronicle", ""))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_band_deed:1009")
	if ck != "" and world != null and is_instance_valid(world) and world.has_method(&"apply_deed_voxel_update"):
		world.call(&"apply_deed_voxel_update", ck)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_band_deed:1011")
	if ck != "" and bool(rec.get("chronicle_ok", false)):
		_after_chronicle_deed(ck)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_band_deed:1013")
	deed_done.emit(rec)


## Cloud M part 4 (docs/cloud/m/DEEDS.md): what LivingValley.action_perform_deed (the dev keys) does after a deed, for
## the live deeds too: the atlas's sites and the hub pages are rebuilt from the changed world, the notice bar shows
## the deed's notice now, the arson is heard, and a major deed is autosaved. Duck-typed calls into the valley.
func _after_chronicle_deed(ck: String) -> void:
	var zzt := Time.get_ticks_usec()
	if valley == null or not is_instance_valid(valley):
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _after_chronicle_deed:1022")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _after_chronicle_deed:1023")
	if ck == "burn_granary":
		var ab: Variant = valley.get(&"audio_bridge")
		var world: Variant = valley.get(&"world")
		if ab != null and is_instance_valid(ab) and world != null and is_instance_valid(world) and ab.has_method(&"on_fire_event"):
			var g := Vector3(ValleyDeeds.GRANARY_POS.x, (_player_pos().y if _player_pos() != Vector3.INF else 0.0), ValleyDeeds.GRANARY_POS.z)
			ab.call(&"on_fire_event", &"ignite", g, player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _after_chronicle_deed:1029")
	if s != null and valley.has_method(&"_poll_active_notice_bar"):
		valley.call(&"_poll_active_notice_bar", int(s.chronicle.call(&"get_tick")) * 1000)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _after_chronicle_deed:1031")
	if valley.has_method(&"_refresh_orchestrator_context"):
		valley.call(&"_refresh_orchestrator_context")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _after_chronicle_deed:1033")
	if s != null and valley.has_method(&"request_valley_autosave"):
		valley.call(&"request_valley_autosave", AutosaveManager.TRIGGER_DEED_MAJOR, ScreenWords.w("valley.deeds_presenter.deed", {"ck": ck, "s": s.settlement_name()}), false)


## Whether the watch leaves the player be now (ValleyLaw.holds_watch): serving a sentence, standing trial, or wearing
## a disguise the warrant's guard has not seen through (he sees through it within ValleyLaw.IDENTIFY_M).
func _law_holds(dl: Object, pos: Vector3, dt: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var law: ValleyLaw = ValleyLaw.of(_session())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _law_holds:1041")
	if law == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _law_holds:1043")
	var gpos := Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _law_holds:1044")
	var g: Dictionary = dl.arrest_goal(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _law_holds:1045")
	if not g.is_empty():
		var a: Object = _body_of(String(g.guard_key))
		if a != null and not (StringName(a.get(&"phase")) in [&"indoors", &"away"]):
			gpos = a.get(&"pos") as Vector3        # a guard indoors does not see through walls
	# Giving yourself up: at the assize the court has you, and the watch gives you COURT_GRACE_S to go before it (ValleyLawLife).
	# A wanted player who only stands there is no safer than in the square (QA audit 2: nobody came from 04:00 to 05:00).
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _law_holds:1051")
	var life := ValleyLawLife.of(valley)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _law_holds:1052")
	if life != null and pos != Vector3.INF:
		var pl: Dictionary = life.places(valley)
		if pl.has("court") and Vector2(pos.x - (pl.court as Vector3).x, pos.z - (pl.court as Vector3).z).length() <= ValleyLawLife.COURT_HOLD_M:
			_court_s = _court_s + dt if not g.is_empty() else 0.0
			if _court_s <= COURT_GRACE_S:
				return true
		else:
			_court_s = 0.0
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _law_holds:1060")
	return law.holds_watch(player_slot, pos, gpos)


# ------------------------------------------------------------------ combat

## LivingValley._on_combat_hit: a crag bandit defeated by this slot is a Kill deed.
func on_combat_hit(hit: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not bool(hit.get("defeated", false)) or String(hit.get("target_kind", "")) != "bandit":
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_combat_hit:1069")
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_combat_hit:1070")
	if dl == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_combat_hit:1072")
	var at: Vector3 = hit.get("spark_pos", _player_pos())
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_combat_hit:1073")
	_done(dl.bandit_slain(player_slot, String(hit.get("target_id", "")), at, observers()))


## Cut after cut at Ser Aldric outside a bout (ValleyCombatEncounters.duelist_said): Assault, and he tells the watch himself.
func struck_aldric() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd struck_aldric:1079")
	if dl == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd struck_aldric:1081")
	return dl.record(player_slot, &"Assault", {"victim_key": "ser_aldric", "pos": _player_pos(), "observers": observers(), "los": _los,
		"magnitude": 0.8, "subkind": "yard", "report_to": ValleyDeeds.WATCH_CAPTAIN_KEY})


# ------------------------------------------------------------------ matter and magic (WS6's deeds, downstream)

## A MatterDeeds record (SIM_CONTRACT 10.1 shape: kind int, agent, targets, place: Vector3, magnitude, slot) from
## the valley's MatterSim or spells. WS6 binds `matter_deeds.sink = deeds_presenter.on_matter_deed`. Witnesses are
## re-resolved here by sight line, as the inn does. Fire at the tithe granary is the granary's arson deed.
func on_matter_deed(d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_matter_deed:1092")
	if dl == null or int(d.get("slot", player_slot)) != player_slot or int(d.get("agent", 0)) == 0:
		return {"ok": false, "error": "not this player's deed"}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_matter_deed:1094")
	var kind_name := String(d.get("kind_name", ""))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_matter_deed:1095")
	if kind_name == "" and int(d.get("kind", 0)) < ValleyDeeds.E.DEED_KINDS.size():
		kind_name = String(ValleyDeeds.E.DEED_KINDS[int(d.get("kind", 0))])
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_matter_deed:1097")
	var at: Vector3 = d.get("place", _player_pos()) if d.get("place") is Vector3 else _player_pos()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_matter_deed:1098")
	var near_granary := Vector2(at.x, at.z).distance_to(Vector2(ValleyDeeds.GRANARY_POS.x, ValleyDeeds.GRANARY_POS.z)) <= GRANARY_REACH_M
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_matter_deed:1099")
	var rec: Dictionary
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_matter_deed:1100")
	if kind_name == "Arson" and near_granary:
		rec = dl.burn_granary(player_slot, at, observers(true), _los, String(d.get("from_kind", "")) == "BuildingDamaged")
	elif kind_name in ["Arson", "Vandalism", "Extinguish", "Assault", "Wound", "IllegalCasting"]:  # l10n: ok (kinds of deeds, as the Chronicle files them)
		rec = dl.record(player_slot, StringName(kind_name), {"pos": at, "observers": observers(kind_name == "Arson"), "los": _los,
			"magnitude": clampf(float(d.get("magnitude", 1.0)), 0.1, 2.0), "subkind": String(d.get("subkind", "")),
			"victim_key": "wendel_marsh" if near_granary else "", "place_key": "granary" if near_granary else "market"})
	else:
		return {"ok": false, "error": "no valley deed for %s" % kind_name}
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_matter_deed:1108")
	_done(rec)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd on_matter_deed:1109")
	return rec


# ------------------------------------------------------------------ every frame

## Play review item 28: a shout is heard where it is shouted, while it is news. A crime bark reaches the toast only
## when its speaker stands within the barks' hearing of the player (BarkDirector.hearing) and no law card (the
## court, its verdict, the cell) is open: a "Thief! Stop, thief!" queued at the stall does not bury the verdict at
## the assize. Counted in `shouts_dropped` (tests).
var shouts_dropped := 0
## Tests only (test_n_rv_words_e2e ASSIZE, the planted fault): true hears every shout anywhere, as before.
var planted_hear_all := false


func crime_shout_heard(l: Dictionary, speakers: Dictionary, pos: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd crime_shout_heard:1125")
	var hear := float(dl.barks.get(&"hearing")) if dl != null and dl.barks != null else 14.0
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd crime_shout_heard:1126")
	var sp: Variant = speakers.get(int(l.get("speaker", 0)))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd crime_shout_heard:1127")
	var life := ValleyLawLife.of(valley)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd crime_shout_heard:1128")
	var ok := planted_hear_all or sp is Vector3 and pos != Vector3.INF and (sp as Vector3).distance_to(pos) <= hear \
		and (life == null or life.card_kind() == "")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd crime_shout_heard:1130")
	if not ok:
		shouts_dropped += 1
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd crime_shout_heard:1132")
	return ok


## Lane N: the watch does not step in with its words while blades are out round the player (the arrest card opened among
## the outlaws at their camp, over the fight); it waits till the fight is done.
func _in_a_fight() -> bool:
	var zzt := Time.get_ticks_usec()
	var ce: Variant = valley.get(&"combat_encounters") if valley != null else null
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd _in_a_fight:1139")
	return ce is Object and is_instance_valid(ce) and (ce as Object).has_method(&"is_player_in_combat") and bool((ce as Object).call(&"is_player_in_combat", player_slot))


func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1144")
	if dl == null or dl.store == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1146")
	var work := _board() as ValleyQuestBoard
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1147")
	if work != null:
		work.roads_shut = ValleyRoadTravel.of(valley).roads_shut() != ""
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1149")
	var pos := _player_pos()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1150")
	dl.eyes[player_slot] = _look_round
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1151")
	var pid: int = dl.person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1152")
	if pos != Vector3.INF and pid != 0 and dl.barks != null:
		var speakers := {}
		for o: Dictionary in observers():
			if int(o.id) > 0:
				speakers[int(o.id)] = o.pos
		dl.barks.update(dt, [{"id": pid, "pos": pos}], speakers)
		while not dl.barks.log.is_empty():
			var l: Dictionary = dl.barks.log.pop_front()
			if String(l.get("kind", "")) == "crime" and crime_shout_heard(l, speakers, pos):
				_toast("%s: %s" % [dl.store.first_name(int(l.speaker)), String(l.text)])
	# Cloud X B2 law: in a cell, before the court, or under a disguise the watch has not seen through, nobody comes.
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1163")
	var law_hold := _law_holds(dl, pos, dt)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1164")
	if law_hold:
		pursuit.release(_residents())
	else:
		pursuit.crowd = SettlementTalk.crowd_of(valley)
		var we := WeWeatherLife.on(valley)
		if bool(pursuit.tick(dt, dl, _residents(), pos, (we.eyes() if we != null else 1.0) * ValleyStealth.share(valley)).get("lost", false)):
			var in_what := we.air() if we != null else ""
			_toast(we.word("watch_lost").format([in_what]) if in_what != "" else ValleyStealth.word("watch_lost"))        # cloud WE: fog, rain or the dark took you out of his sight
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1172")
	_resist_grace = maxf(0.0, _resist_grace - dt)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1173")
	_tick_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1174")
	if _tick_acc < 0.5:
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1176")
	_tick_acc = 0.0
	# The Chronicle may have been moved by something that does not call sync_all (ws4's living clock steps it hourly):
	# the people follow it, and on a new day the board settles its proclamations and the M5 director its day.
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1179")
	var now: int = dl.chronicle_tick()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1180")
	if now > int(dl.store.tick):
		dl.sync()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1182")
	var bd := _board()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1183")
	if bd != null and now / 1440 != _board_day:
		var first := _board_day < 0
		_board_day = now / 1440
		bd.on_sync({})
		_pages_due = not first
	elif _pages_due and valley.has_method(&"_refresh_orchestrator_context"):
		# Cloud M part 4: a new day's famine, badges and prices reach the atlas sites and hub pages. On the tick after
		# the board's (each some 50 ms: together they were a frame of over 0.1 s at every midnight).
		_pages_due = false
		valley.call(&"_refresh_orchestrator_context")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1193")
	if bd != null and not bd.proclamations.is_empty():
		var head := String((bd.proclamations[0] as Dictionary).get("quest_id", ""))
		if head != _last_proclaim_head:
			_last_proclaim_head = head
			# Cloud Z first hour: news, not the player's act: through the pacing gate (held to the first morning).
			ValleyFirstHour.tell(valley, ScreenWords.w("valley.deeds_presenter.a_proclamation_is_nailed_to_the", {"bd": String((bd.proclamations[0] as Dictionary).title)}), "proclamation")
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1199")
	var g: Dictionary = dl.arrest_goal(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1200")
	var agent: Object = _body_of(String(g.guard_key)) if not g.is_empty() else null
	# The arrest card is a word with the guard at your side: with no warrant left, or once you have walked off from
	# him, it is put away (he comes after you again).
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1203")
	if _card_kind == "arrest" and is_card_open() and pos != Vector3.INF \
			and (g.is_empty() or (agent != null and (agent.get(&"pos") as Vector3).distance_to(pos) > ARREST_CARD_LEAVE_M)):
		close_card()
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1206")
	if g.is_empty() or not ThemeTown.offers("card:arrest"):      # B5: a theme's own town rights a wrong in its own way
		_announced_arrest = 0
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1209")
	if _announced_arrest != int(g.cause) and bool(g.get("here", true)):
		_announced_arrest = int(g.cause)
		_toast(ScreenWords.w("valley.deeds_presenter.of_the_watch_is_asking_after", {"g": String(g.guard_name)}))
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1212")
	var bench := ValleyLawLife.of(valley)
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1213")
	if bench != null and bench.card_kind() == "court":
		return                      # he stands before the bench: the watch waits for what it says
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1215")
	if is_card_open() or pos == Vector3.INF or law_hold or _resist_grace > 0.0 or _in_a_fight():
		return
	zzt = LoadTrace.zz(zzt, "valley_deeds_presenter.gd tick:1217")
	if agent != null and (agent.get(&"pos") as Vector3).distance_to(pos) <= GUARD_REACH_M:
		if PlotLife.stopped(valley, String(g.guard_name)):      # cloud U plot: a banished man is put out of the town, not fined
			return
		open_arrest()
