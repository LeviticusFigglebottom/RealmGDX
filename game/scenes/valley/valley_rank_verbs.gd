class_name ValleyRankVerbs
extends RefCounted
## P5 "your place in the world at personal scale" (GAME_PLAN 1, 4.9): the FactionLedger rank a slot holds in the
## realm that owns the valley UNLOCKS VERBS in the live valley (data/progression/rank_privileges.json):
##   outsider  stand a night watch unpaid at the road watch's checkpoint (a civic deed: standing, trust)
##   initiate  a paid guard shift there, with the watch's notices (hostile hosts near, unrest; pay doubles at war)
##   sworn     requisition a weapon from the realm's stores at the drill ring; hold a lord's manor (exchequer)
##   warden    lead a war band of max_band_size(slot); call the levy to garrison your estate (exchequer)
##   elder     a council seat (the Council page's PoliticalActions); realm decrees (DirectiveDesk, another lane)
## Each verb refuses with a reason naming the rank (and the standing that rank asks) it needs.
## Standing follows the realm: on every Chronicle day (LivingClock.day_rolled) the ledger is re-bound to the live
## Chronicle (councils, rulers, wars, which realm holds which town) and the changes reach every slot (a new ruler's
## court trusts you less; a conquered valley answers to a new realm). The cost of that refresh is measured
## (last_refresh_usec / max_refresh_usec).
## A GameSession subsystem ("rank_verbs", PLYR chunk, per slot): cooldown days, shift and requisition counts.
## Strictly per player slot; no singletons; no RNG (the requisitioned weapon is LootRoller's deterministic roll).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SUB_NAME := "rank_verbs"
const SCHEMA_VERSION := 1
const CHOICE_PREFIX := "rank_"
const TICKS_PER_DAY := 1440
## QA audit 4 item 5: a watch takes its hours. The night watch goes out from dusk (WATCH_FROM_HOUR) until two in the
## morning at the latest and walks until dawn; it can be stood once a night (a night runs from noon to noon, so one
## begun after midnight is still last evening's). A paid shift is six hours, as the forge's is. The clock is owed the
## hours through ValleySkillLessons (owe_minutes), which the valley pays on the next frame as it does a forge shift's.
const WATCH_FROM_HOUR := 18
const WATCH_LAST_HOUR := 2
const WATCH_UNTIL_HOUR := 6
const SHIFT_MINUTES := 6 * 60
## What one watch weighs as a civic deed (ProgressionWorld.dispatch_deed's magnitude): a whole night unpaid is worth two
## paid shifts. It was 1.0 and 0.5: one click made a stranger a man of 60 standing.
const NIGHT_MAGNITUDE := 0.4
const SHIFT_MAGNITUDE := 0.2

var session: Object = null              # ValleySession (duck-typed)
var _slots: Dictionary = {}              # slot -> {last_day: {verb: day}, shifts, shift_pay_cp, requisitions}
var last_refresh_usec := 0
var max_refresh_usec := 0
var refresh_count := 0
var last_changes: Dictionary = {}


# ------------------------------------------------------------------ registry

static func register(p_session: Object) -> ValleyRankVerbs:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd register:48")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd register:50")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd register:51")
	if cur is ValleyRankVerbs:
		(cur as ValleyRankVerbs).session = p_session
		return cur as ValleyRankVerbs
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd register:54")
	var v := ValleyRankVerbs.new()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd register:55")
	v.session = p_session
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd register:56")
	gs.register_subsystem(SUB_NAME, v)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd register:57")
	return v


static func of(p_session: Object) -> ValleyRankVerbs:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd of:62")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd of:64")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd of:65")
	if cur is ValleyRankVerbs:
		return cur as ValleyRankVerbs
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd of:67")
	return register(p_session)


# ------------------------------------------------------------------ who the slot is to the realm

func _ledger() -> FactionLedger:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = session.get(&"progression") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _ledger:74")
	var fl: FactionLedger = (prog as ProgressionWorld).faction_ledger if prog is ProgressionWorld else null
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _ledger:75")
	if fl != null and not fl.page_lines_provider.is_valid():
		fl.page_lines_provider = Callable(self, &"page_lines_for")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _ledger:77")
	if fl != null and not fl.hall_fn.is_valid():      # cloud X rank: page K and the ledger send you to the hall
		fl.hall_fn = Callable(self, &"hall_word")
		fl.rations_fn = Callable(self, &"rations_for")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _ledger:80")
	return fl


## The standing page's lines for `faction_id` (the home realm gets the live band size).
func page_lines_for(slot: int, faction_id: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var fl := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd page_lines_for:86")
	if fl == null or not fl.has_slot(slot) or not fl.factions.has(faction_id):
		return [] as Array[String]
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd page_lines_for:88")
	var r := fl.get_faction_rep(slot, faction_id)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd page_lines_for:89")
	var scale := float(RankPrivileges.knob(session, "player.war_band_scale", 1.0))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd page_lines_for:90")
	var home := faction_id == home_faction(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd page_lines_for:91")
	var lines := RankPrivileges.page_lines(r, realm_name(faction_id), RankPrivileges.band_size_for_rank(int(r.get("rank_index", 0)), scale), home)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd page_lines_for:92")
	if not home:
		lines.append(ScreenWords.w("valley.rank_verbs.rank_verbs_in_follow", {"place_name": _place_name(place_of(slot)), "realm_name": realm_name(home_faction(slot))}))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd page_lines_for:94")
	return lines


func _chronicle() -> Object:
	var zzt := Time.get_ticks_usec()
	return session.get(&"chronicle") as Object if session != null else null


func now_tick() -> int:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd now_tick:103")
	return int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0


func today() -> int:
	var zzt := Time.get_ticks_usec()
	return now_tick() / TICKS_PER_DAY


## The settlement the slot stands in.
func place_of(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var locs: Variant = session.get(&"slot_locations") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd place_of:113")
	if locs is Dictionary and (locs as Dictionary).has(slot):
		return int((locs as Dictionary)[slot])
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd place_of:115")
	return int(session.get(&"active_settlement_id")) if session != null else 0


## The ledger faction of the realm that holds the slot's place ("" when none is bound).
func home_faction(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var fl := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd home_faction:121")
	if fl == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd home_faction:123")
	var sid := place_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd home_faction:124")
	if fl.settlements.has(sid):
		var fid := String((fl.settlements[sid] as Dictionary).get("controlling_faction", ""))
		if fl.factions.has(fid):
			return fid
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd home_faction:128")
	return ""


func realm_name(fid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var fl := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd realm_name:133")
	if fl == null or not fl.factions.has(fid):
		return ScreenWords.w("valley.activity_stations.the_realm_2")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd realm_name:135")
	return String((fl.factions[fid] as Dictionary).get("name", fid))


## The slot's rep row in its home realm ({} when the slot or realm is unknown).
func rep(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fl := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd rep:141")
	var fid := home_faction(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd rep:142")
	if fl == null or fid == "" or not fl.has_slot(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd rep:144")
	return fl.get_faction_rep(slot, fid)


## The war band the slot may lead now (rank in the home realm x player.war_band_scale). Read by the war-band lane.
func max_band_size(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var r := rep(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd max_band_size:150")
	if r.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd max_band_size:152")
	var scale := float(RankPrivileges.knob(session, "player.war_band_scale", 1.0))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd max_band_size:153")
	return RankPrivileges.band_size_for_rank(int(r.get("rank_index", 0)), scale)


## Whether the slot may use `verb_id` now: {ok, reason, reason_text, need_rank, faction}.
func gate(slot: int, verb_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vd := RankPrivileges.verb(verb_id)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd gate:159")
	if vd.is_empty():
		return {"ok": false, "reason": "unknown_verb", "reason_text": ScreenWords.w("valley.rank_verbs.there_is_no_such_privilege")}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd gate:161")
	var fid := home_faction(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd gate:162")
	var r := rep(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd gate:163")
	if fid == "" or r.is_empty():
		return {"ok": false, "reason": "no_realm", "reason_text": RankPrivileges.word("no_realm")}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd gate:165")
	var c := RankPrivileges.check(r, vd)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd gate:166")
	c["faction"] = fid
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd gate:167")
	c["verb"] = verb_id
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd gate:168")
	var need := int(vd.get("min_rank", 0))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd gate:169")
	match String(c["reason"]):
		"rank":
			c["reason_text"] = RankPrivileges.word("refused", {"rank": RankPrivileges.rank_label(need), "realm": realm_name(fid),
				"have": RankPrivileges.rank_label(int(r.get("rank_index", 0)))})
		"standing":
			c["reason_text"] = RankPrivileges.word("refused_standing", {"rank": RankPrivileges.rank_label(need), "realm": realm_name(fid),
				"need": int(c["need_standing"]), "have": int(c["have_standing"])})
		_:
			c["reason_text"] = ""
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd gate:178")
	return c


## The standing page's P5 lines for the slot (rank, next rank's requirement, every verb open or shut).
func page_lines(slot: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var r := rep(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd page_lines:184")
	if r.is_empty():
		return [] as Array[String]
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd page_lines:186")
	return RankPrivileges.page_lines(r, realm_name(home_faction(slot)), max_band_size(slot))


# ------------------------------------------------------------------ the cards (road watch, drill ring)

## Card choices for the rank verbs used at `host` ("encounter:road_patrol", "station:sparring_ring").
## A verb that would be refused now is a shut button with that refusal under it (S12). `minute` as in perform.
func choices_for(host: String, slot: int, minute: int = -1) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd choices_for:195")
	for vd: Dictionary in RankPrivileges.verbs_at(host):
		var need := RankPrivileges.rank_label(int(vd.get("min_rank", 0)))
		var hint := String(vd.get("hint", ""))
		if int(vd.get("min_rank", 0)) > 0:
			hint = "%s (%s)" % [hint, need] if hint != "" else need
		var no := refusal(slot, String(vd["id"]), minute)
		if not no.is_empty():
			hint = String(no["reason_text"])
		out.append({"id": CHOICE_PREFIX + String(vd["id"]), "text": String(vd.get("label", vd["id"])), "hint": hint,
			"enabled": no.is_empty()})
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd choices_for:205")
	return out


static func is_rank_choice(choice_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return choice_id.begins_with(CHOICE_PREFIX)


## Runs a rank verb chosen on a card. Card result shape: {ok, badge, detail, notice_line, audio_cue, sim_result}
## or {ok: false, error, reason_text}. `minute` is the absolute game minute the player sees (ValleyOrientation
## .visible_minute, up to an hour ahead of the Chronicle's whole steps); without it the Chronicle's tick is the hour.
func perform(choice_or_verb: String, slot: int, minute: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var now := minute if minute >= 0 else now_tick()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd perform:217")
	var verb_id := choice_or_verb.substr(CHOICE_PREFIX.length()) if is_rank_choice(choice_or_verb) else choice_or_verb
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd perform:218")
	var no := refusal(slot, verb_id, now)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd perform:219")
	if not no.is_empty():
		return no
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd perform:221")
	var g := gate(slot, verb_id)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd perform:222")
	match verb_id:
		"volunteer_watch":
			return _volunteer_watch(slot, g, now)
		"watch_shift":
			return _watch_shift(slot, g)
		"requisition_gear":
			return _requisition_gear(slot, g)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd perform:229")
	return _draw_rations(slot, g)


## Why `slot` may not do `verb_id` now: {ok false, error, reason_text}; {} when it may. The one rule for the deed
## (perform) and for the button that offers it (choices_for, the hall's bread). `minute` as in perform.
func refusal(slot: int, verb_id: String, minute: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var now := minute if minute >= 0 else now_tick()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd refusal:236")
	var g := gate(slot, verb_id)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd refusal:237")
	if not bool(g.get("ok", false)):
		return {"ok": false, "error": String(g.get("reason", "refused")), "reason_text": String(g.get("reason_text", "")), "gate": g}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd refusal:239")
	match verb_id:
		"volunteer_watch":
			var tonight := night_of(now)
			if tonight <= int((_st(slot)["last_day"] as Dictionary).get("volunteer_watch", tonight - 1)):
				return {"ok": false, "error": "cooldown", "reason_text": RankPrivileges.word("refused_night")}
			if watch_minutes(now) <= 0:
				return {"ok": false, "error": "not_night", "reason_text": RankPrivileges.word("refused_by_day", {"from": "%02d:00" % WATCH_FROM_HOUR})}
		"watch_shift":
			var left := cooldown_left(slot, verb_id, int(RankPrivileges.verb(verb_id).get("cooldown_days", 1)))
			if left > 0:
				return _cooldown_refusal(left)
		"requisition_gear":
			var wait := cooldown_left(slot, verb_id, _requisition_every())
			if wait > 0:
				return _cooldown_refusal(wait)
			return _no_pack(slot)
		"draw_rations":
			if cooldown_left(slot, verb_id, int(RankPrivileges.verb(verb_id).get("cooldown_days", 1))) > 0:
				return {"ok": false, "error": "cooldown", "reason_text": RankPrivileges.word("rations_had")}
			var law := ValleyLaw.of(session)
			if law != null and bool(law.record(slot).get("wanted", false)):
				return {"ok": false, "error": "wanted", "reason_text": RankPrivileges.word("rations_wanted")}
			return _no_pack(slot)
		_:
			return {"ok": false, "error": "not_a_card_verb", "reason_text": ScreenWords.w("valley.rank_verbs.that_is_done_elsewhere")}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd refusal:264")
	return {}


func _pack() -> ItemLedger:
	var zzt := Time.get_ticks_usec()
	var m9: Variant = session.get(&"m9_world")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _pack:269")
	return (m9 as M9WorldState).item_ledger if m9 is M9WorldState else null


func _no_pack(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var led := _pack()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _no_pack:274")
	return {} if led != null and led.is_slot_active(slot) else {"ok": false, "error": "no_ledger", "reason_text": ScreenWords.w("valley.rank_verbs.you_have_no_pack_to_carry_it_in")}


func _requisition_every() -> int:
	var zzt := Time.get_ticks_usec()
	return int(RankPrivileges.knob(session, "player.requisition_days", 7))


func _st(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		_slots[slot] = {"last_day": {}, "shifts": 0, "shift_pay_cp": 0, "volunteer": 0, "requisitions": 0}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _st:284")
	return _slots[slot]


func slot_state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_slots.get(slot, {}) as Dictionary).duplicate(true)


## Days until `verb_id` may be used again (0 = now).
func cooldown_left(slot: int, verb_id: String, every_days: int) -> int:
	var zzt := Time.get_ticks_usec()
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd cooldown_left:294")
	var ld: Dictionary = st["last_day"]
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd cooldown_left:295")
	if not ld.has(verb_id):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd cooldown_left:297")
	return maxi(0, int(ld[verb_id]) + every_days - (night_of(now_tick()) if verb_id == "volunteer_watch" else today()))


## The number of the night the minute `t` belongs to: noon to noon.
static func night_of(t: int) -> int:
	var zzt := Time.get_ticks_usec()
	return (t - TICKS_PER_DAY / 2) / TICKS_PER_DAY


## Minutes a night watch begun at the absolute minute `t` lasts (until dawn), or 0 when the watch does not go out now.
static func watch_minutes(t: int) -> int:
	var zzt := Time.get_ticks_usec()
	var m := posmod(t, TICKS_PER_DAY)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd watch_minutes:308")
	if m < WATCH_FROM_HOUR * 60 and m >= WATCH_LAST_HOUR * 60:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd watch_minutes:310")
	return posmod(WATCH_UNTIL_HOUR * 60 - m, TICKS_PER_DAY)


## The clock is owed the hours of work taken (the valley pays them on the next frame).
func _owe(slot: int, minutes: int) -> void:
	var zzt := Time.get_ticks_usec()
	var bl := ValleySkillLessons.of(session)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _owe:316")
	if bl != null:
		bl.owe_minutes(slot, minutes)


func _cooldown_refusal(days: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"ok": false, "error": "cooldown", "reason_text": RankPrivileges.word("refused_cooldown", {"days": days})}


## The one way a card here pays or takes money: the real purse, every mirror in step. Returns the purse after, -1 when
## the slot has none.
func settle(slot: int, cp: int) -> int:
	var zzt := Time.get_ticks_usec()
	var surf: Variant = session.get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd settle:328")
	if not (surf is ValleySurfaces) or not (surf as ValleySurfaces).has_player(slot):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd settle:330")
	var purse: Variant = session.get(&"purse")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd settle:331")
	if purse is ValleyPurse:
		(purse as ValleyPurse).reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd settle:333")
	(surf as ValleySurfaces).credit_coin(slot, cp)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd settle:334")
	if purse is ValleyPurse:
		(purse as ValleyPurse).reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd settle:336")
	var deeds: Variant = session.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd settle:337")
	if deeds is Object and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd settle:339")
	return (surf as ValleySurfaces).coin_of(slot)


## Routine duty earns standing only up to here, and less the nearer the slot stands to it (VISION 2.1 rule 4, the
## walked valley's soak, docs/WORLD_VITALITY.md section P2): a watch a day made a newcomer the realm's Councillor
## within two months and pinned standing and trust at their 1000 clamp for the rest of the year. The watch can carry
## you as far as Warden (450); past that a realm raises you for deeds that matter, not for shifts.
const ROUTINE_STANDING_CEILING := 450


func _civic_deed(slot: int, fid: String, magnitude: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = session.get(&"progression")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _civic_deed:351")
	if not (prog is ProgressionWorld):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _civic_deed:353")
	var sid := place_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _civic_deed:354")
	var fl := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _civic_deed:355")
	var have := int(fl.get_faction_rep(slot, fid).get("standing", 0)) if fl.has_slot(slot) else 0
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _civic_deed:356")
	var room := clampf(float(ROUTINE_STANDING_CEILING - have) / float(ROUTINE_STANDING_CEILING), 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _civic_deed:357")
	if room <= 0.0:
		return {"ok": true, "routine_capped": true, "standing_delta": 0}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _civic_deed:359")
	magnitude *= room
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _civic_deed:360")
	if not fl.settlements.has(sid):
		sid = 0
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _civic_deed:362")
	return (prog as ProgressionWorld).dispatch_deed(slot, fid, "civic_service", sid, magnitude, {"note": "rank_verbs"})


func _realm_wars(fid: String) -> int:
	var zzt := Time.get_ticks_usec()
	var fl := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _realm_wars:367")
	return int((fl.factions.get(fid, {}) as Dictionary).get("chronicle_wars", 0)) if fl != null else 0


func _volunteer_watch(slot: int, g: Dictionary, now: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _volunteer_watch:372")
	var tonight := night_of(now)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _volunteer_watch:373")
	var minutes := watch_minutes(now)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _volunteer_watch:374")
	var fid := String(g["faction"])
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _volunteer_watch:375")
	var deed := _civic_deed(slot, fid, NIGHT_MAGNITUDE)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _volunteer_watch:376")
	(st["last_day"] as Dictionary)["volunteer_watch"] = tonight
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _volunteer_watch:377")
	st["volunteer"] = int(st["volunteer"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _volunteer_watch:378")
	_owe(slot, minutes)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _volunteer_watch:379")
	var r := rep(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _volunteer_watch:380")
	var detail := RankPrivileges.word("night_done", {"until": "%02d:00" % WATCH_UNTIL_HOUR}) + " " + standing_words(slot, fid)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _volunteer_watch:381")
	return {"ok": true, "audio_cue": "step_stone_1", "badge": RankPrivileges.word("night_badge"), "detail": detail,
		"notice_line": RankPrivileges.word("night_notice", {"realm": realm_name(fid)}), "minutes": minutes,
		"sim_result": {"deed": deed, "rep": r, "minutes": minutes}}


## The two standings a watch moves, each by its name. The hall's book reads the realm's (FactionLedger.get_faction_rep);
## a house in town asks the town's (get_settlement_rep, which PropertyDeeds is given). They are two numbers on purpose:
## the realm's follows the crown's quarrels and moves with every deed on the road, the town's only with what was done
## for the town, and a conquered town keeps its own memory under a new realm. QA audit 4 read one as the other because
## both were called "standing"; so every card names whose it is.
func standing_words(slot: int, fid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var fl := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd standing_words:393")
	if fl == null or not fl.has_slot(slot):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd standing_words:395")
	return RankPrivileges.word("standing_both", {"realm": realm_name(fid), "place": _place_name(place_of(slot)),
		"realm_n": int(rep(slot).get("standing", 0)), "town_n": int(fl.get_settlement_rep(slot, place_of(slot)).get("standing", 0))})


## The watch's notices: hostile hosts within reach of the place, its unrest, the realm's wars (Chronicle numbers).
func watch_notices(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd watch_notices:402")
	var sid := place_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd watch_notices:403")
	var out := {"hostile_parties": 0, "hostile_troops": 0, "unrest": 0.0, "besieged": false, "owner": 0}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd watch_notices:404")
	if ch == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd watch_notices:406")
	var sx := 0
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd watch_notices:407")
	var sz := 0
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd watch_notices:408")
	for s_v: Variant in ch.call(&"get_settlements"):
		var s: Dictionary = s_v
		if int(s.get("id", 0)) == sid:
			sx = int(s.get("x", 0))
			sz = int(s.get("z", 0))
			out["unrest"] = float(s.get("unrest", 0.0))
			out["besieged"] = bool(s.get("besieged", false))
			out["owner"] = int(s.get("owner", 0))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd watch_notices:416")
	var radius := int(ValleyManor.live_cfg().get("hostile_radius_vox", 2400))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd watch_notices:417")
	for p_v: Variant in ch.call(&"get_parties"):
		var p: Dictionary = p_v
		if String(p.get("kind", "")) == "caravan" or int(p.get("owner", 0)) == int(out["owner"]):
			continue
		var dx := int(p.get("x", 0)) - sx
		var dz := int(p.get("z", 0)) - sz
		if dx * dx + dz * dz <= radius * radius:
			out["hostile_parties"] = int(out["hostile_parties"]) + 1
			out["hostile_troops"] = int(out["hostile_troops"]) + int(p.get("troops", 0))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd watch_notices:426")
	return out


func _watch_shift(slot: int, g: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fid := String(g["faction"])
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:431")
	var wars := _realm_wars(fid)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:432")
	var pay := int(RankPrivileges.knob(session, "player.watch_shift_pay", 18)) * (2 if wars > 0 else 1)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:433")
	var council := ValleyCouncil.of(session)   # B2 factions: a funded watch (council motion fund_watch) pays more
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:434")
	if council != null:
		pay = council.watch_pay(pay, fid)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:436")
	var purse_after := settle(slot, pay)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:437")
	var deed := _civic_deed(slot, fid, SHIFT_MAGNITUDE)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:438")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:439")
	(st["last_day"] as Dictionary)["watch_shift"] = today()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:440")
	st["shifts"] = int(st["shifts"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:441")
	st["shift_pay_cp"] = int(st["shift_pay_cp"]) + pay
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:442")
	_keep_promise(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:443")
	_owe(slot, SHIFT_MINUTES)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:444")
	var wn := watch_notices(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:445")
	var detail := ScreenWords.w("valley.rank_verbs.for_on_the_road_the_watch", {"money": VoiceWords.money(pay), "count": VoiceWords.count(SHIFT_MINUTES / 60, "hour"), "wars": ScreenWords.w("valley.rank_verbs.at_war_pay") if wars > 0 else "", "hostile_parties": VoiceWords.count(int(wn["hostile_parties"]), ScreenWords.w("valley.rank_verbs.hostile_band")), "hostile_troops": int(wn["hostile_troops"]), "unrest": int(round(float(wn["unrest"]) * 100.0)), "standing_words": standing_words(slot, fid), "money2": VoiceWords.money(purse_after)})
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _watch_shift:446")
	return {"ok": true, "audio_cue": "ui_coin_clink", "badge": ScreenWords.w("valley.rank_verbs.shift_paid", {"money": VoiceWords.money(pay)}), "detail": detail,
		"notice_line": ScreenWords.w("valley.rank_verbs.the_watch_of_paid_you_for_a", {"realm_name": realm_name(fid), "money": VoiceWords.money(pay)}),
		"sim_result": {"pay_cp": pay, "wars": wars, "notices": wn, "deed": deed, "purse": purse_after, "minutes": SHIFT_MINUTES}}


func _requisition_gear(slot: int, g: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vd := RankPrivileges.verb("requisition_gear")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:453")
	var every := _requisition_every()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:454")
	var led := _pack()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:455")
	var biome := String(session.call(&"active_hamlet_biome")) if session.has_method(&"active_hamlet_biome") else ""
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:456")
	if not led.data.biome_profiles.has(biome):
		var keys := led.data.biome_profiles.keys()
		keys.sort()
		biome = String(keys[0]) if not keys.is_empty() else biome
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:460")
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:461")
	var year := int(ch.call(&"get_year")) if ch != null and ch.has_method(&"get_year") else 100
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:462")
	var fid := String(g["faction"])
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:463")
	var sid := place_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:464")
	var place := String(session.call(&"recorded_name", sid)) if session.has_method(&"recorded_name") else ScreenWords.w("valley.rank_verbs.the_yard")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:465")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:466")
	var quartermaster := 0x51000000 + slot * 4096 + int(st["requisitions"])
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:467")
	var seed_v := int(session.get(&"world_seed"))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:468")
	var rolled := LootRoller.roll_npc_weapon(led.data, biome, place, quartermaster, ScreenWords.w("valley.rank_verbs.quartermaster"),
		String(vd.get("quality", "middling")), seed_v, year, now_tick(), String(vd.get("weapon_base", "wpn.blade.arming")))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:470")
	if not bool(rolled.get("ok", false)):
		return {"ok": false, "error": "stores_empty", "reason_text": ScreenWords.w("valley.rank_verbs.the_stores_have_nothing_to_give")}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:472")
	var it: ItemModel = rolled["item"]
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:473")
	var gs: GameSession = session.get(&"game_session") as GameSession
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:474")
	var pid := int(gs.slots.person_of(slot)) if gs != null and gs.slots.is_active(slot) else 0
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:475")
	it.holder_id = pid
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:476")
	it.owner_of_record = pid
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:477")
	var added := led.add_item(slot, it, "")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:478")
	if not bool(added.get("ok", false)):
		return {"ok": false, "error": "pack_full", "reason_text": String(added.get("error", ScreenWords.w("valley.rank_verbs.your_pack_will_not_take_it")))}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:480")
	(st["last_day"] as Dictionary)["requisition_gear"] = today()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:481")
	st["requisitions"] = int(st["requisitions"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:482")
	var purse: Variant = session.get(&"purse")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:483")
	if purse is ValleyPurse:
		(purse as ValleyPurse).reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:485")
	var nm := it.display_name if it.display_name != "" else String(vd.get("weapon_base", "a weapon"))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _requisition_gear:486")
	return {"ok": true, "audio_cue": "clang_metal", "badge": ScreenWords.w("valley.rank_verbs.requisitioned"),
		"detail": ScreenWords.w("valley.rank_verbs.from_the_stores_of_you_may_draw", {"nm": nm, "realm_name": realm_name(fid), "every": "tomorrow" if every == 1 else "in %s" % VoiceWords.count(every, "day")}),
		"notice_line": ScreenWords.w("valley.rank_verbs.the_realms_stores_gave_you", {"nm": nm}),
		"sim_result": {"item_id": int(added.get("item_id", 0)), "name": nm, "every_days": every}}


# ------------------------------------------------------------------ cloud X rank (docs/cloud/x/rank.md)

## The ruler of `fid`'s realm (Chronicle person id), 0 when unknown.
func leader_of(fid: String) -> int:
	var zzt := Time.get_ticks_usec()
	var fl := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd leader_of:497")
	return int((fl.factions[fid] as Dictionary).get("chronicle_leader_id", 0)) if fl != null and fl.factions.has(fid) else 0


## What page K and the realm ledger say to one who asks there for a higher rank: rank is given at the hall, with its
## oath and dues, so where the hall is and what it asks. {ok: false, error: "at_the_hall", text}.
func hall_word(slot: int, faction_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"ok": false, "error": "at_the_hall", "text": RankPrivileges.word("hall_elsewhere", {"realm": realm_name(faction_id)})}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd hall_word:504")
	var c := ValleyCouncil.of(session)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd hall_word:505")
	if c == null or faction_id != home_faction(slot):
		return out
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd hall_word:507")
	var chk := c.rank_check(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd hall_word:508")
	if String(chk.get("reason", "")) in ["max", "no_realm"]:
		out["text"] = String(chk.get("text", ""))
		return out
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd hall_word:511")
	var nx: Dictionary = FactionLedger.RANK_LADDER[int(chk["next_index"])]
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd hall_word:512")
	out["ready"] = bool(chk.get("ok", false))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd hall_word:513")
	out["text"] = RankPrivileges.word("hall_ready" if out["ready"] else "hall_not_yet", {"realm": realm_name(faction_id), "rank": String(nx["label"]),
		"standing": int(nx["min_standing"]), "trust": int(nx["min_trust"]), "deeds": int(nx["min_deeds"]), "dues": int(chk.get("dues", 0))})
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd hall_word:515")
	return out


## The ledger's "requisition_supplies" in the walked valley: the realm's real bread (perform "draw_rations"), whoever
## asks for it. Another realm's stores are not here.
func rations_for(slot: int, faction_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if faction_id != home_faction(slot):
		return {"ok": false, "error": "elsewhere", "outcome": RankPrivileges.word("hall_elsewhere", {"realm": realm_name(faction_id)})}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd rations_for:523")
	var r := perform("draw_rations", slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd rations_for:524")
	r["outcome"] = String(r.get("detail", r.get("reason_text", "")))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd rations_for:525")
	return r


## The realm's bread for a member in good standing: rules.rations of regard.json, once a day, into the pack.
func _draw_rations(slot: int, g: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var led := _pack()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _draw_rations:531")
	var pg := PlayerGear.of(session, slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _draw_rations:532")
	if pg == null:
		return {"ok": false, "error": "no_ledger", "reason_text": ScreenWords.w("valley.rank_verbs.you_have_no_pack_to_carry_it_in")}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _draw_rations:534")
	var ration: Dictionary = ValleyRegard.rule("rations", {})
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _draw_rations:535")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _draw_rations:536")
	var nm := ""
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _draw_rations:537")
	for i in maxi(1, int(ration.get("per_day", 1))):
		var it := GearMaker.make(led.data, "kit." + String(ration.get("thing", "bread")),
			GearMaker.context(session, int(led.slot_state(slot).get("person_id", 0)), "middling", today() * 8 + i))
		if it != null and bool(pg.take_new(it, false).get("ok", false)):
			n += 1
			nm = it.display_name
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _draw_rations:543")
	if n == 0:
		return {"ok": false, "error": "pack_full", "reason_text": ScreenWords.w("valley.rank_verbs.your_pack_will_not_take_it")}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _draw_rations:545")
	(_st(slot)["last_day"] as Dictionary)["draw_rations"] = today()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _draw_rations:546")
	var line := RankPrivileges.word("rations_drawn", {"what": nm, "realm": realm_name(String(g["faction"]))})
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _draw_rations:547")
	return {"ok": true, "badge": ScreenWords.w("valley.rank_verbs.rations_drawn"), "detail": line, "notice_line": line, "sim_result": {"count": n}}


## The slot's row of what the town has already spoken of: {fid, rank, fallen (news), told (notice), day, told_day,
## news, news_day, ask_day, asks, asked_by (Person ids as text), promise}. Begun with the rank he has now: the town knows that already.
func regard_row(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd regard_row:554")
	var fid := home_faction(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd regard_row:555")
	if not (st.get("regard") is Dictionary):
		st["regard"] = {"fid": fid, "rank": int(rep(slot).get("rank_index", 0)), "fallen": false, "told": false, "day": -1000, "told_day": -1000,
			"news": "", "news_day": -1000, "ask_day": -1000, "asks": 0, "asked_by": [], "promise": {}}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd regard_row:558")
	var row: Dictionary = st["regard"]
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd regard_row:559")
	if fid != "" and String(row["fid"]) != fid:          # another realm holds the place: its notice has said so
		row.merge({"fid": fid, "rank": int(rep(slot).get("rank_index", 0)), "fallen": false, "told": false, "news": ""}, true)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd regard_row:561")
	return row


## Looks at the slot's rank and standing against what the town has spoken of, and keeps the news of a rise, a fall or a
## recovery until somebody says it (take_news).
func _observe(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var row := regard_row(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _observe:568")
	var r := rep(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _observe:569")
	if r.is_empty():
		return row
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _observe:571")
	var idx := int(r.get("rank_index", 0))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _observe:572")
	var now_fallen := ValleyRegard.is_fallen(r)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _observe:573")
	if idx > int(row["rank"]):
		row["news"] = String(ValleyRegard.BY_RANK[clampi(idx, 0, 5)])
		row["news_day"] = today()
		row["fallen"] = now_fallen
	elif now_fallen != bool(row["fallen"]) and today() - int(row["day"]) >= int(ValleyRegard.rule("flip_days", 3)):
		row["news"] = "fall" if now_fallen else "recovery"
		row["news_day"] = today()
		row["day"] = today()
		row["fallen"] = now_fallen
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _observe:582")
	row["rank"] = idx
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _observe:583")
	return row


## The news the town has of the slot, once: a rank's word ("warden"), "fall", "recovery" or "". What is older than
## rules.news_days is no news.
func take_news(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var row := _observe(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd take_news:590")
	var n := String(row["news"])
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd take_news:591")
	row["news"] = ""
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd take_news:592")
	if n == "" or today() - int(row["news_day"]) > int(ValleyRegard.rule("news_days", 10)) or (n == "fall") != ValleyRegard.is_fallen(rep(slot)):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd take_news:594")
	return n


## A fall below what the rank asks, and the way back, told once each (a notice), on the day's turn.
func _tell_fall(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var r := rep(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _tell_fall:600")
	var row := _observe(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _tell_fall:601")
	var now_fallen := ValleyRegard.is_fallen(r)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _tell_fall:602")
	if r.is_empty() or now_fallen == bool(row["told"]) or today() - int(row["told_day"]) < int(ValleyRegard.rule("flip_days", 3)):
		return
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _tell_fall:604")
	row["told"] = now_fallen
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _tell_fall:605")
	row["told_day"] = today()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _tell_fall:606")
	var idx := int(r.get("rank_index", 0))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _tell_fall:607")
	_tell(slot, RankPrivileges.word("fall_told" if now_fallen else "recovery_told", {"realm": realm_name(home_faction(slot)),
		"rank": RankPrivileges.rank_label(idx), "need": RankPrivileges.rank_min_standing(idx), "have": int(r.get("standing", 0))}))


## A notice of the slot's own standing: on the screen now and in the journal (_notice waits for his next arrival).
func _tell(slot: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var nf: Variant = session.get(&"notice_feed")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _tell:614")
	if nf is NoticeFeed and (nf as NoticeFeed).has_slot(slot):
		(nf as NoticeFeed).push_event(slot, "event.OfficeGranted", {"settlement_id": place_of(slot), "tick": now_tick(), "importance": 0.95,
			"player_caused": true, "force_now": true, "toast_when_override": true, "text": text})


func asks_today(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var row := regard_row(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd asks_today:621")
	return int(row["asks"]) if int(row["ask_day"]) == today() else 0


func note_ask(slot: int, npc: int) -> void:
	var zzt := Time.get_ticks_usec()
	var row := regard_row(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd note_ask:626")
	var by: Array = row["asked_by"] if asks_today(slot) > 0 else []
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd note_ask:627")
	by.append(str(npc))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd note_ask:628")
	row["asked_by"] = by
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd note_ask:629")
	row["asks"] = asks_today(slot) + 1
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd note_ask:630")
	row["ask_day"] = today()


## Whether `npc` has asked the slot for something today already.
func has_asked(slot: int, npc: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return asks_today(slot) > 0 and (regard_row(slot)["asked_by"] as Array).has(str(npc))


## The shift the slot has promised the watch: {quest, npc (a Person id, as text), name, due} ({} when none).
func promise(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return regard_row(slot)["promise"]


## Promises a guard a shift at the checkpoint by tomorrow night: an entry in the journal, kept by a paid shift there
## (the "watch_shift" verb), broken when the day after tomorrow comes without one.
func make_promise(slot: int, npc: int, npc_name: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not promise(slot).is_empty():
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd make_promise:648")
	var cfg := ValleyRegard.ask_cfg("watch")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd make_promise:649")
	var qid := "watch_promise_%d_%d" % [slot, today()]
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd make_promise:650")
	var ql: Variant = session.get(&"quest_log")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd make_promise:651")
	if not (ql is PlayerQuestLog) or not (ql as PlayerQuestLog).accept_quest(slot, {"quest_id": qid, "state": "active", "state_token": "open",
			"quest_kind": "errand", "settlement_id": place_of(slot), "giver_name": npc_name, "player_linked": true,
			"surfaces": {"title": String(cfg.get("title", "")), "objective": String(cfg.get("objective", "")), "journal_full": String(cfg.get("journal", "")).format({"name": npc_name})},
			"clock": {"days_remaining": 1, "clock_kind": "standard"}}, now_tick()):
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd make_promise:656")
	regard_row(slot)["promise"] = {"quest": qid, "npc": str(npc), "name": npc_name, "due": today() + 1}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd make_promise:657")
	return {"ok": true, "quest_id": qid, "title": String(cfg.get("title", ""))}


func _keep_promise(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_close_promise(slot, true)


func _close_promise(slot: int, kept: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var p := promise(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _close_promise:666")
	if p.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _close_promise:668")
	regard_row(slot)["promise"] = {}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _close_promise:669")
	var cfg := ValleyRegard.ask_cfg("watch")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _close_promise:670")
	var ql: Variant = session.get(&"quest_log")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _close_promise:671")
	if ql is PlayerQuestLog:
		if kept:
			(ql as PlayerQuestLog).complete_quest(slot, String(p["quest"]), now_tick(), String(cfg.get("kept_note", "")))
		else:
			(ql as PlayerQuestLog).fail_quest(slot, String(p["quest"]), now_tick(), String(cfg.get("broken_note", "")))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _close_promise:676")
	opinion_moves(slot, int(p["npc"]), int(ValleyRegard.rule("kept_opinion_pm" if kept else "broken_opinion_pm", 0)))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _close_promise:677")
	_tell(slot, String(cfg.get("kept" if kept else "broken", "")).format({"name": String(p["name"])}))


## A resident thinks better or worse of the slot's player (thousandths), as a talk's charm does (DialogueService).
func opinion_moves(slot: int, npc: int, pm: int) -> void:
	var zzt := Time.get_ticks_usec()
	var d: Variant = session.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd opinion_moves:683")
	if not (d is ValleyDeeds) or npc == 0 or pm == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd opinion_moves:685")
	(d as ValleyDeeds).ensure()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd opinion_moves:686")
	var pid := (d as ValleyDeeds).person_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd opinion_moves:687")
	if pid != 0 and (d as ValleyDeeds).dialogue != null:
		(d as ValleyDeeds).dialogue.call(&"_converse", pid, npc, 0, pm)
		(d as ValleyDeeds).store.call(&"advance_ticks", 0)          # felt at once, not at the town's next hour


func _regard_day(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_tell_fall(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _regard_day:694")
	var p := promise(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _regard_day:695")
	if not p.is_empty() and today() > int(p["due"]):
		_close_promise(slot, false)


# ------------------------------------------------------------------ the daily refresh

## LivingClock.day_rolled: re-binds the ledger to the live Chronicle and carries the realm's changes to every slot.
## One-shot form of the resumable refresh (day_begin + day_step until done): the same result. `usec` is the work's
## time; the live valley slices it across frames instead (ValleySession.pump_p5_day).
func on_day(day_start: int = 0, days: int = 1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var job := day_begin(day_start, days)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd on_day:706")
	while not day_step(job):
		pass
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd on_day:708")
	return job["result"]


## A resumable daily refresh: run day_step(job) until it returns true; job["result"] is then on_day's result.
## Steps: the slots' homes and the realms' rulers and wars before; the ledger's bind (FactionLedger.bind_chronicle_step,
## a few realms or settlements a step); the changes (new ruler, war, peace, conquest) and their notices.
func day_begin(_day_start: int = 0, _days: int = 1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"phase": "start", "usec": 0, "max_step_usec": 0, "steps": 0, "result": {}}


## One slice of a day_begin job. True when done (job["result"] set). Each slice's time is added to job["usec"].
func day_step(job: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var t0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd day_step:721")
	var done := _day_slice(job)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd day_step:722")
	var dt := Time.get_ticks_usec() - t0
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd day_step:723")
	job["usec"] = int(job["usec"]) + dt
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd day_step:724")
	job["max_step_usec"] = maxi(int(job["max_step_usec"]), dt)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd day_step:725")
	job["steps"] = int(job["steps"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd day_step:726")
	if done and bool((job["result"] as Dictionary).get("ok", false)):
		last_refresh_usec = int(job["usec"])
		max_refresh_usec = maxi(max_refresh_usec, last_refresh_usec)
		refresh_count += 1
		last_changes = (job["result"] as Dictionary)["changes"]
		(job["result"] as Dictionary)["usec"] = last_refresh_usec
		(job["result"] as Dictionary)["max_step_usec"] = int(job["max_step_usec"])
		(job["result"] as Dictionary)["steps"] = int(job["steps"])
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd day_step:734")
	return done


func _day_slice(job: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	match String(job["phase"]):
		"done":
			return true
		"start":
			var fl := _ledger()
			var ch := _chronicle()
			if fl == null or ch == null:
				job["result"] = {"ok": false}
				job["phase"] = "done"
				return true
			var prev: Dictionary = {}
			for fid: Variant in fl.factions.keys():
				var f: Dictionary = fl.factions[fid]
				prev[fid] = {"leader": int(f.get("chronicle_leader_id", 0)), "wars": int(f.get("chronicle_wars", 0)),
					"bound": int(f.get("chronicle_faction_id", 0)) != 0}
			var prev_home: Dictionary = {}
			for s: int in fl.active_slots():
				prev_home[s] = home_faction(s)
			job["prev"] = prev
			job["prev_home"] = prev_home
			job["bind"] = fl.bind_chronicle_begin(ch)
			job["phase"] = "bind"
		"bind":
			var fl2 := _ledger()
			if fl2 == null or fl2.bind_chronicle_step(job["bind"]):
				job["phase"] = "changes"
		"changes":
			job["result"] = {"ok": true, "changes": _day_changes(job["prev"], job["prev_home"])}
			job.erase("bind")
			job["phase"] = "done"
			return true
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _day_slice:769")
	return false


func _day_changes(prev: Dictionary, prev_home: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fl := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _day_changes:774")
	var changes := {"new_ruler": [], "war": [], "peace": [], "conquest": []}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _day_changes:775")
	if fl == null:
		return changes
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _day_changes:777")
	var keys := fl.factions.keys()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _day_changes:778")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _day_changes:779")
	for fid_v: Variant in keys:
		var fid := String(fid_v)
		if not prev.has(fid) or not bool((prev[fid] as Dictionary)["bound"]):
			continue
		var f: Dictionary = fl.factions[fid]
		var p: Dictionary = prev[fid]
		if int(f.get("chronicle_leader_id", 0)) != int(p["leader"]) and int(p["leader"]) != 0:
			(changes["new_ruler"] as Array).append(fid)
			_apply_new_ruler(fid)
		var w := int(f.get("chronicle_wars", 0))
		if w > 0 and int(p["wars"]) == 0:
			(changes["war"] as Array).append(fid)
			_notify_home(fid, String(RankPrivileges.realm_change("war_text")).format({"realm": realm_name(fid), "wars": w}))
		elif w == 0 and int(p["wars"]) > 0:
			(changes["peace"] as Array).append(fid)
			_notify_home(fid, String(RankPrivileges.realm_change("peace_text")).format({"realm": realm_name(fid)}))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _day_changes:795")
	for s: int in fl.active_slots():
		var now_home := home_faction(s)
		if prev_home.has(s) and String(prev_home[s]) != "" and now_home != "" and now_home != String(prev_home[s]):
			(changes["conquest"] as Array).append({"slot": s, "from": prev_home[s], "to": now_home})
			_notice(s, String(RankPrivileges.realm_change("conquest_text")).format({"place": _place_name(place_of(s)),
				"realm": realm_name(now_home)}))
		_regard_day(s)          # cloud X rank: a fall and a recovery are told; a broken promise to the watch
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _day_changes:802")
	return changes


func _apply_new_ruler(fid: String) -> void:
	var zzt := Time.get_ticks_usec()
	var fl := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _apply_new_ruler:807")
	var loss_v: Variant = RankPrivileges.realm_change("new_ruler_trust_bp")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _apply_new_ruler:808")
	var loss_bp := int(loss_v) if loss_v != null else 2500
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _apply_new_ruler:809")
	for s: int in fl.active_slots():
		var r: Dictionary = (fl._slots[s]["factions"] as Dictionary).get(fid, {})
		if r.is_empty() or int(r.get("trust", 0)) <= 0:
			continue
		var before := int(r["trust"])
		r["trust"] = before - before * loss_bp / 10000
		if home_faction(s) == fid:
			_notice(s, String(RankPrivileges.realm_change("new_ruler_text")).format({"realm": realm_name(fid), "before": before,
				"after": int(r["trust"])}))


func _notify_home(fid: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var fl := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _notify_home:822")
	for s: int in fl.active_slots():
		if home_faction(s) == fid:
			_notice(s, text)


func _place_name(sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String(session.call(&"settlement_name", sid)) if session != null and session.has_method(&"settlement_name") else ScreenWords.w("valley.rank_verbs.this_place")


func _notice(slot: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var nf: Variant = session.get(&"notice_feed")
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _notice:833")
	if not (nf is NoticeFeed) or not (nf as NoticeFeed).has_slot(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _notice:835")
	(nf as NoticeFeed).push_event(slot, "event.OfficeGranted", {"settlement_id": place_of(slot), "tick": now_tick(),
		"importance": 0.7, "player_caused": false, "text": text})


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "PLYR"  # l10n: ok (a tag of the save file)


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_slots.erase(slot)


func to_dict(slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0 or not _slots.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd to_dict:860")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd to_dict:861")
	var ld: Dictionary = st["last_day"]
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd to_dict:862")
	var ldo: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd to_dict:863")
	var ks := ld.keys()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd to_dict:864")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd to_dict:865")
	for k: Variant in ks:
		ldo[String(k)] = int(ld[k])
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd to_dict:867")
	var out := {"schema_version": SCHEMA_VERSION, "last_day": ldo, "shifts": int(st["shifts"]), "shift_pay_cp": int(st["shift_pay_cp"]),
		"volunteer": int(st["volunteer"]), "requisitions": int(st["requisitions"])}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd to_dict:869")
	if st.get("regard") is Dictionary:
		out["regard"] = (st["regard"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd to_dict:871")
	return out


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (slot is int):
		return {"ok": false, "error": "PLYR.rank_verbs needs a slot"}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd from_dict:877")
	var s := int(slot)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd from_dict:878")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].rank_verbs is not a Dictionary" % s}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd from_dict:880")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd from_dict:881")
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd from_dict:884")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("last_day") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].rank_verbs: bad schema" % s}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd from_dict:886")
	var ld: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd from_dict:887")
	for k: Variant in (dd["last_day"] as Dictionary).keys():
		ld[String(k)] = int((dd["last_day"] as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd from_dict:889")
	_slots[s] = {"last_day": ld, "shifts": int(dd.get("shifts", 0)), "shift_pay_cp": int(dd.get("shift_pay_cp", 0)),
		"volunteer": int(dd.get("volunteer", 0)), "requisitions": int(dd.get("requisitions", 0))}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd from_dict:891")
	if dd.get("regard") is Dictionary:          # an older save has none: the town knows the rank he comes with
		_slots[s]["regard"] = _regard_from(dd["regard"])
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd from_dict:893")
	return {"ok": true, "error": ""}


static func _regard_from(d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"fid": String(d.get("fid", "")), "news": String(d.get("news", "")), "fallen": bool(d.get("fallen", false)), "told": bool(d.get("told", false)), "promise": {}}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _regard_from:898")
	for k: String in ["day", "told_day", "news_day", "ask_day"]:
		out[k] = int(d.get(k, -1000))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _regard_from:900")
	out["rank"] = clampi(int(d.get("rank", 0)), 0, FactionLedger.RANK_LADDER.size() - 1)
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _regard_from:901")
	out["asks"] = maxi(0, int(d.get("asks", 0)))
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _regard_from:902")
	out["asked_by"] = ((d["asked_by"] as Array).map(func(x: Variant) -> String: return str(x)) if d.get("asked_by") is Array else [])
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _regard_from:903")
	var p: Variant = d.get("promise", {})
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _regard_from:904")
	if p is Dictionary and String((p as Dictionary).get("quest", "")) != "":
		out["promise"] = {"quest": String(p["quest"]), "npc": str(p.get("npc", "0")), "name": String(p.get("name", "")), "due": int(p.get("due", 0))}
	zzt = LoadTrace.zz(zzt, "valley_rank_verbs.gd _regard_from:906")
	return out
