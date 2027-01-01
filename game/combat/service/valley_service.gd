class_name ValleyService
extends Node3D
## Cloud U enlist (docs/cloud/u/ENLIST.md): war for one who rules nothing. A recruiting serjeant stands by the training
## yard; the interact key there opens his card. What a slot does there and after:
##   ENLIST     the banners that take men here (the realm of the town, and realms at war in reach whose hosts are
##              out); the terms in numbers; a term of days for a bounty now and a wage a day (ServiceTerms).
##   ROLL       every few days at the post; the pay is handed over there. A realm that cannot feed its host for a day
##              (its treasury in the Chronicle) pays late. Unseen for too long: desertion.
##   CALL       when the realm's host and an enemy host are near each other the drum beats: a warning hours ahead, then
##              a card. Falling in is ValleyWarCampaign.begin_march (the hours on the road, the battle around the slot:
##              ValleyBattle, WarTip). When the host lies before an enemy town and no enemy host is out, the company is
##              called to its lines, where the garrison sallies (ValleyBattle.open_local). Not answering: a fine and a mark; the second time, desertion.
##   LINE       a battle stood, won, enemies counted by WarTip -> marks -> file-leader, serjeant: a higher wage, men of
##              the file beside him who take the band's four shouts (WarBand members, no wage), a voice when pay is late.
##   DESERT     by his own word, by absence, or by leaving the field while it fights: pay forfeit, a deed the town and
##              its watch hear of (ValleyDeeds, ValleyLaw), the realm's regard (FactionLedger). Made good here by a fine
##              (which reaches the treasury by the collectors' own command) or by serving on.
##   DISCHARGE  at the end of the term: what is owed, a sum on top, the realm's regard.
## The coin: a host's upkeep is already the Chronicle's own charge on the treasury, one coin a man a day; the wage of
## a footman is that coin. No operation takes a private soldier's pay out of a treasury a second time.
## One large event at a time: a card waits while another card, the pause or a battle is open; the campaign's come first.
## Ticked from ValleyWarBand.frame after ValleyWarCampaign. State: ServiceLog (PLYR, per slot). MULTIPLAYER_READY: per
## slot. Draws: none of its own (the serjeant's name is WarBandData's RealmRng pick).

const PlayerWords := preload("res://ui/kit/player_words.gd")
const NODE_NAME := "ValleyService"
const E := preload("res://people/people_enums.gd")
const TICKS_PER_DAY := 1440
const VOX_PER_M := 16.0
const DEED_SUBKIND := "desertion"
const SALLY := "service_sally"
const TAX_PAID := 0                  # RealmCollectors.TAX_PAID: coin that enters the realm's treasury

var host: Node = null
var auto_tick := true
var last_prompt := ""
var log_lines: Array = []            # {t, slot, kind, text}: every line told, newest last (tests read it)
var post: Node3D = null
var serjeant: EncounterActor = null
var _post_town := 0
var _coming := {}                    # the serjeant of `_post_town` while a worker works out who stands there: {task, out, at, face}
var _card: InteractionCardPresenter = null
var _card_slot := 0
var _card_kind := ""                 # post | call | notice
var _page := ""                      # the post card's page: "" | terms:<realm> | desert
var _prompt_owned := false
var _acc := 0.0
var _last_tick := -1
var _loads_seen := 0
const META := &"valley_service"        # on the session: this node (war_word_of)
var _post_ground := 0
var _post_rev := -1                   # EarthLedger.ground_rev when it was asked
var _post_at := Vector3.INF
var _watch: Dictionary = {}          # the battle being fought in the line: {seq, falls, far} (not saved: a battle is not)


static func of(p_host: Node) -> ValleyService:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyService:
		return n as ValleyService
	var v := ValleyService.new()
	v.name = NODE_NAME
	v.host = p_host
	p_host.add_child(v)
	return v


static func W(key: String) -> String:
	return ServiceTerms.words(key)


## The war nearest this town that calls for hands, in a sentence or two, for whoever is asked about it (the notice board, the map
## table, people who hear the news; QA V10: with two wars 1.5 km off none of them knew of one). "" where none is within reach.
func war_word() -> String:
	for b: Dictionary in banners():
		if calls_to(b) != "":
			return W("near.word") % [RealmWatch._sentence_case(String(b.name)), _war_line(b).left(1).to_lower() + _war_line(b).substr(1), serjeant_name()]
	return ""


## The same by the session alone (the board's and the talk's side have no valley at hand).
static func war_word_of(p_session: Object) -> String:
	var ref: Variant = p_session.get_meta(META, null) if p_session != null and is_instance_valid(p_session) else null
	var v: Object = (ref as WeakRef).get_ref() as Object if ref is WeakRef else null
	return (v as ValleyService).war_word() if v is ValleyService and (v as ValleyService).is_inside_tree() else ""


func _session() -> Object:
	var s: Variant = host.get(&"session") if host != null else null
	return s as Object if s != null and is_instance_valid(s) else null


func _ch() -> Object:
	var s := _session()
	return s.get(&"chronicle") as Object if s != null else null


func local_slot() -> int:
	var v: Variant = host.get(&"local_slot") if host != null else 0
	return int(v) if v != null else 0


func state(slot: int) -> Dictionary:
	var lg := ServiceLog.of(_session())
	return lg.slot(slot) if lg != null else ServiceLog.blank()


func _now() -> int:
	var ch := _ch()
	return int(ch.call(&"get_tick")) if ch != null else 0


func today() -> int:
	return _now() / TICKS_PER_DAY


func _mult() -> float:
	return ServiceTerms.pay_mult(_session())


func _wb() -> ValleyWarBand:
	return ValleyWarBand.of(host) if host != null else null


func _vb() -> ValleyBattle:
	return ValleyBattle.of(host) if host != null else null


func _in_dungeon() -> bool:
	return host != null and bool(host.get(&"_in_dungeon"))


# ------------------------------------------------------------------ the Chronicle's side

## The realms and hosts as the serjeant knows them: {here, here_pos, realms: id -> row, armies: id -> row}.
func _read() -> Dictionary:
	var ch := _ch()
	var s := _session()
	if ch == null or s == null:
		return {}
	var out := {"here": 0, "sid": int(s.get(&"active_settlement_id")), "town": {}, "towns": {}, "realms": {}, "armies": {}}
	for st: Dictionary in ch.call(&"get_settlements"):
		out.towns[int(st.id)] = st
		if int(st.id) == int(out.sid):
			out["town"] = st
			out["here"] = int(st.get("owner", 0))
	for r: Dictionary in ch.call(&"get_realms"):
		out.realms[int(r.id)] = r
	for p: Dictionary in ch.call(&"get_parties"):
		if String(p.get("kind", "")) == "army":
			out.armies[int(p.id)] = p
	return out


static func _km(a: Dictionary, b: Dictionary) -> float:
	return Vector2(float(int(a.get("x", 0)) - int(b.get("x", 0))), float(int(a.get("z", 0)) - int(b.get("z", 0)))).length() / VOX_PER_M / 1000.0


static func _enemies(realm: Dictionary) -> Array:
	return Array(realm.get("enemies", PackedInt64Array()))


## A realm's war as one enlisted in it meets it: {alive, name, realm, army, troops, enemy, enemy_name, enemy_army,
## enemy_troops, km, lines, lines_name, lines_km, garrison}: the enemy with the nearest host in the field, else the first
## enemy; `lines` is the enemy town the realm's host lies before (0: none).
func war_of(w: Dictionary, rid: int) -> Dictionary:
	var r: Dictionary = (w.get("realms", {}) as Dictionary).get(rid, {})
	var out := {"alive": not r.is_empty() and bool(r.get("alive", true)), "name": String(r.get("name", "")), "realm": rid, "army": 0,
		"troops": 0, "enemy": 0, "enemy_name": "", "enemy_army": 0, "enemy_troops": 0, "km": INF,
		"lines": 0, "lines_name": "", "lines_km": 0.0, "garrison": 0}
	if r.is_empty():
		return out
	var ours: Dictionary = (w.armies as Dictionary).get(int(r.get("army", 0)), {})
	if not ours.is_empty():
		out["army"] = int(ours.id)
		out["troops"] = int(ours.get("troops", 0))
		var goal: Dictionary = (w.towns as Dictionary).get(int(ours.get("goal", 0)), {})
		if bool(goal.get("besieged", false)) and _km(ours, goal) <= 0.06:      # the host sits down within 50 m of a town
			out["lines"] = int(goal.id)
			out["lines_name"] = String(goal.get("name", ""))
			out["lines_km"] = _km(goal, w.town)
			out["garrison"] = int(goal.get("garrison", 0))
	for e_v: Variant in _enemies(r):
		var e: Dictionary = (w.realms as Dictionary).get(int(e_v), {})
		if e.is_empty():
			continue
		if int(out.enemy) == 0:
			out["enemy"] = int(e_v)
			out["enemy_name"] = String(e.get("name", ""))
		var theirs: Dictionary = (w.armies as Dictionary).get(int(e.get("army", 0)), {})
		if theirs.is_empty() or ours.is_empty():
			continue
		var km := _km(ours, theirs)
		if km < float(out.km):
			out["km"] = km
			out["enemy"] = int(e_v)
			out["enemy_name"] = String(e.get("name", ""))
			out["enemy_army"] = int(theirs.id)
			out["enemy_troops"] = int(theirs.get("troops", 0))
	return out


## The banners that take men at this post: the realm of the town first, then realms at war whose host is within
## reach_km, nearest first, never one at war with the town's own.
func banners() -> Array:
	return banners_of(_read())


## The same at any town of a world already read (`w`: _read's, its here, sid and town set to the place).
func banners_of(w: Dictionary) -> Array:
	var out: Array = []
	if w.is_empty() or int(w.here) == 0:
		return out
	var home: Dictionary = (w.realms as Dictionary).get(int(w.here), {})
	out.append(war_of(w, int(w.here)))
	var far: Array = []
	for rid: int in (w.realms as Dictionary):
		if rid == int(w.here) or rid in _enemies(home).map(func(x: Variant) -> int: return int(x)):
			continue
		var row := war_of(w, rid)
		if not bool(row.alive) or int(row.army) == 0 or (int(row.enemy_army) == 0 and int(row.lines) == 0) or int(row.enemy) == int(w.here):
			continue
		row["post_km"] = _km((w.armies as Dictionary)[int(row.army)], w.town)
		if float(row.post_km) <= float(ServiceTerms.doc().get("reach_km", 12.0)):
			far.append(row)
	far.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.post_km) < float(b.post_km) or (float(a.post_km) == float(b.post_km) and int(a.realm) < int(b.realm)))
	return out + far.slice(0, maxi(0, int(ServiceTerms.doc().get("banners_max", 3)) - 1))


## Whether the realm's treasury can feed its host for a day (the Chronicle's upkeep: one coin a man).
func realm_can_pay(rid: int) -> bool:
	var ch := _ch()
	if ch == null or rid == 0:
		return false
	var w := _read()
	var pol: Dictionary = ch.call(&"get_realm_policy", rid)
	return float(pol.get("treasury", 0.0)) >= float(maxi(1, int(war_of(w, rid).troops)))


func rules_here(slot: int) -> bool:
	var ch := _ch()
	var me := _person(slot)
	if ch == null or me == 0:
		return false
	for r: Dictionary in ch.call(&"get_realms"):
		if int(r.get("leader", 0)) == me and bool(r.get("alive", true)):
			return true
	return false


func _person(slot: int) -> int:
	var vb := _vb()
	var rb := vb.realm_battle() if vb != null else null
	return rb.person_of(slot) if rb != null else 0


func _war_line(row: Dictionary) -> String:
	if int(row.enemy) == 0:
		return W("war.peace")
	if int(row.army) == 0:
		return W("war.no_host") % String(row.enemy_name)
	if int(row.enemy_army) == 0 and int(row.lines) != 0:
		return W("war.lines") % [String(row.enemy_name), int(row.troops), String(row.lines_name), float(row.lines_km)]
	if int(row.enemy_army) == 0:
		return W("war.out") % [String(row.enemy_name), int(row.troops)]
	return W("war.near") % [String(row.enemy_name), int(row.troops), int(row.enemy_troops), float(row.km)]


# ------------------------------------------------------------------ the frame

func frame(dt: float) -> void:
	if auto_tick:
		tick(dt)


func tick(dt: float) -> void:
	if _ch() == null:
		return
	if not _session().has_meta(META):
		_session().set_meta(META, weakref(self))
	_after_load()
	var in_dungeon := _in_dungeon()
	if post != null:
		post.visible = not in_dungeon
	if serjeant != null and is_instance_valid(serjeant) and not in_dungeon:
		serjeant.stand_tick(dt)
	_acc += dt
	if _acc >= 0.2:
		_acc = 0.0
		_sync_post()
	_sync_prompt()              # every frame: the words never lag the key (ValleyKeyGate.put_words)
	_watch_line()
	var now := _now()
	if now != _last_tick:
		_last_tick = now
		poll()
		_to_tasks(local_slot())
	_show_next()


## A load brought another hour's service: what this node held from before it goes.
func _after_load() -> void:
	var lg := ServiceLog.of(_session())
	if lg == null or lg.loads == _loads_seen:
		return
	_loads_seen = lg.loads
	_watch = {}
	_last_tick = -1
	_page = ""
	if is_card_open():
		_card.dismiss()
	_card_kind = ""


## One look at the service of the local slot (once a Chronicle step).
func poll() -> void:
	var slot := local_slot()
	var st := state(slot)
	if String(st.status) != ServiceTerms.SERVING:
		return
	var w := _read()
	if w.is_empty():
		return
	var war := war_of(w, int(st.realm))
	if not _still_bound(slot, st, w, war):
		return
	_accrue(st)
	_late_news(slot, st)
	if not (st.march as Dictionary).is_empty():
		return
	if not (st.call as Dictionary).is_empty():
		_call_step(slot, st, war)
		return
	var day := today()
	if day >= int(st.end):
		_tell_once(slot, st, "over|%d" % int(st.end), "term_over", W("term_over") % String(st.realm_name))
	else:
		var unseen := day - int(st.roll)
		var lim := int(ServiceTerms.doc().get("absent_after_days", 6))
		if unseen > lim:
			desert(slot, "absent")
			return
		if unseen > int(ServiceTerms.doc().get("roll_every_days", 3)):
			_tell_once(slot, st, "roll|%d" % int(st.roll), "roll_warn", W("roll_warn") % PlayerWords.day_words(int(st.roll) + lim))
	_maybe_call(slot, st, war)


## The service ends without the slot's doing: the realm fell, the slot rules, or the realm fights the town's own.
func _still_bound(slot: int, st: Dictionary, w: Dictionary, war: Dictionary) -> bool:
	var how := ""
	var text := ""
	if not bool(war.alive):
		how = "realm"
		text = W("ended_realm") % String(st.realm_name)
	elif rules_here(slot):
		how = "ruler"
		text = W("ended_ruler")
	elif int(w.here) in _enemies((w.realms as Dictionary)[int(st.realm)]).map(func(x: Variant) -> int: return int(x)):
		how = "enemy"
		_accrue(st)
		var cp := maxi(0, int(st.owed))
		_purse(slot, cp)
		text = W("ended_enemy") % [_cap(String(st.realm_name)), cp]
	if how == "":
		return true
	_leave_line(slot, st)
	_close_term(st, how)
	_tell(slot, "ended", text, true)
	return false


func _accrue(st: Dictionary) -> void:
	var day := today()
	var n := ServiceTerms.days_due(int(st.accrued), day, int(st.end))
	if n > 0:
		st["owed"] = int(st.owed) + n * ServiceTerms.wage(int(st.rank), _mult())
	st["accrued"] = maxi(int(st.accrued), day)


func _late_news(slot: int, st: Dictionary) -> void:
	if bool(st.late) and realm_can_pay(int(st.realm)):
		st["late"] = false
		st["spoke"] = false
		_tell(slot, "late_over", W("late_over") % String(st.realm_name))


# ------------------------------------------------------------------ the drum

## What a banner's company would be called to now: "field" (an enemy host is near its own), "lines" (its host lies before an
## enemy town in reach), or "" (nothing).
static func calls_to(war: Dictionary) -> String:
	if int(war.army) == 0:
		return ""
	if int(war.enemy_army) != 0 and float(war.km) <= float(ServiceTerms.sub("call").get("reach_km", 8.0)):
		return "field"
	return "lines" if int(war.lines) != 0 and float(war.lines_km) <= float(ServiceTerms.doc().get("reach_km", 12.0)) else ""


func _maybe_call(slot: int, st: Dictionary, war: Dictionary) -> void:
	var c := ServiceTerms.sub("call")
	var field := calls_to(war) == "field"
	var lines := calls_to(war) == "lines"
	if not (field or lines) or _in_dungeon():
		return
	var vb := _vb()
	if vb == null or vb.is_active():
		return
	var key := "%d|%d" % [int(war.army), int(war.enemy_army) if field else int(war.lines)]
	var called: Dictionary = st.called
	if called.has(key) and _now() - int(called[key]) < int(c.get("again_h" if field else "lines_again_h", 24)) * 60:
		return
	called[key] = _now()
	ServiceLog.trim(called, ServiceLog.CALLED_CAP)
	if lines:
		var at := _now() + int(c.get("notice_h", 3)) * 60
		st["call"] = {"army": int(war.army), "enemy": 0, "town": int(war.lines), "due": at}
		_tell(slot, "call_warn", W("call_warn_lines") % [String(st.realm_name), String(war.lines_name), float(war.lines_km), _hour_text(at)], true)
		return
	var due := _now() + ServiceTerms.notice_hours(float(war.km)) * 60
	st["call"] = {"army": int(war.army), "enemy": int(war.enemy_army), "due": due}
	_tell(slot, "call_warn", W("call_warn") % [String(st.realm_name), String(war.enemy_name), float(war.km), int(war.enemy_troops), _hour_text(due)], true)


static func _hour_text(tick: int) -> String:
	return "%02d:%02d" % [posmod(tick, TICKS_PER_DAY) / 60, posmod(tick, 60)]


## The call stands until it is answered: silent again when the hosts are no longer both there, missed when the slot
## is not found for grace_h hours after the hour.
func _call_step(slot: int, st: Dictionary, war: Dictionary) -> void:
	var call: Dictionary = st.call
	var there := int(war.army) == int(call.army) and (int(war.enemy_army) != 0 if int(call.get("town", 0)) == 0 else int(war.lines) == int(call.town))
	var late_by := _now() - int(call.due)
	if not there:
		if late_by > 0:
			_miss(slot, st)                       # the hour came, the host marched and fought without him
		else:
			st["call"] = {}
			_tell(slot, "call_off", W("call_off"))
	elif late_by > int(ServiceTerms.sub("call").get("grace_h", 3)) * 60:
		_miss(slot, st)


func call_due(slot: int) -> bool:
	var st := state(slot)
	return String(st.status) == ServiceTerms.SERVING and not (st.call as Dictionary).is_empty() and _now() >= int((st.call as Dictionary).due)


func _miss(slot: int, st: Dictionary) -> void:
	st["call"] = {}
	st["missed"] = int(st.missed) + 1
	if int(st.missed) >= int(ServiceTerms.doc().get("miss_limit", 2)):
		desert(slot, "missed")
		return
	var cp := int(ServiceTerms.doc().get("miss_fine_days", 2)) * ServiceTerms.wage(int(st.rank), _mult())      # out of the pay to come, if none is owed
	st["owed"] = int(st.owed) - cp
	_ledger(slot, int(st.realm), String(ServiceTerms.sub("desert").get("ledger_deed", "betray_ally")), 0.25)
	_tell(slot, "missed", W("missed") % cp)


## Falls in: the men of his file beside him, then the campaign's own march with the realm's host.
func fall_in(slot: int) -> Dictionary:
	var st := state(slot)
	var call: Dictionary = st.call
	if call.is_empty():
		return {"ok": false, "error": "no call"}
	var r := ValleyWarCampaign.of(host).begin_march(slot, int(st.realm))
	if not bool(r.get("ok", false)):
		st["call"] = {}
		_tell(slot, "call_off", W("call_off"))
		return r
	st["call"] = {}
	st["march"] = {"army": int(call.army), "enemy": int(call.enemy)}
	if int(call.get("town", 0)) != 0:
		var war := war_of(_read(), int(st.realm))
		st.march["town"] = int(call.town)
		st.march["need_h"] = maxi(1, ceili(float(war.lines_km) / maxf(0.5, float(ServiceTerms.sub("call").get("walk_km_h", 0.6)))))
	_tell(slot, "called", W("called") % String(st.realm_name))
	var n := _men_join(slot, int(ServiceTerms.rank_row(int(st.rank)).get("men", 0)))
	if n > 0:
		_tell(slot, "men", W("men_join") % n)
	return {"ok": true, "men": n}


func _men_join(slot: int, want: int) -> int:
	var wb := _wb()
	var b := wb.band() if wb != null else null
	if b == null or want <= 0:
		return 0
	var room := b.cap_for(slot) - b.living(slot).size()
	var at := wb.leader(slot).global_position if wb.leader(slot) != null else Vector3.ZERO
	var kit: Dictionary = ServiceTerms.sub("men_kit")
	var n := 0
	for i in mini(want, room):
		var num := int(b.ensure_slot(slot)["next_num"])
		var m := b._make_member(slot, "retainer", kit, {"id": "file_%d_%d" % [slot, num], "name": WarBandData.retainer_name(b.world_seed, slot, num), "kind": ServiceTerms.MEN_KIND})
		m["wage_cp"] = 0                       # the realm feeds him, not the slot's purse
		m["owed_cp"] = 0
		m["unpaid_days"] = 0
		(b.state(slot)["members"] as Array).append(m)
		b.member_joined.emit(slot, m)
		wb._spawn_body(slot, m, at + Vector3(float(i) * 1.4 - 2.1, 0.0, 1.6), 0.0)
		n += 1
	return n


func men_beside(slot: int) -> Array:
	var wb := _wb()
	var b := wb.band() if wb != null else null
	return b.living(slot).filter(func(m: Dictionary) -> bool: return String(m.get("kind", "")) == ServiceTerms.MEN_KIND) if b != null else []


func _men_home(slot: int) -> int:
	var men := men_beside(slot)
	for m: Dictionary in men:
		_wb().band()._dismiss(slot, String(m["id"]), "dismissed")
	return men.size()


## Out of the line: no longer marching with the host, the file goes back to the serjeants.
func _leave_line(slot: int, st: Dictionary) -> void:
	st["march"] = {}
	st["call"] = {}
	_watch = {}
	ValleyWarCampaign.of(host).leave_march(slot)
	var vb := _vb()
	if vb != null:
		vb.march_with(slot, 0)
	var wb := _wb()
	if wb != null and wb.band() != null and wb.band().has_slot(slot):
		wb.band().state(slot)["march_army"] = 0
	_men_home(slot)


## Each frame while the slot is in the line: the battle he stands in, whether he fell in it or walked off it, its end.
func _watch_line() -> void:
	var slot := local_slot()
	var st := state(slot)
	if String(st.status) != ServiceTerms.SERVING:
		return
	var vb := _vb()
	if vb == null:
		return
	var in_it := vb.is_active() and int(vb.battle.get("slot", -1)) == slot and int(vb.battle.get("our_realm", 0)) == int(st.realm) \
		and (not bool(vb.battle.get("local", false)) or String(vb.battle.get("why", "")) == SALLY)
	if in_it:
		if int(_watch.get("seq", 0)) != int(vb.battle.seq):
			_watch = {"seq": int(vb.battle.seq), "falls": _falls(), "men": men_beside(slot).size(), "far": 0.0, "n": int(vb.battle.n[1])}
			st["call"] = {}                       # the hosts met: whoever stands here has answered
			if (st.march as Dictionary).is_empty():
				st["march"] = {"army": int(vb.battle.ours), "enemy": int(vb.battle.theirs)}
		var a: Node3D = host.get(&"player_actor") as Node3D
		if a != null:
			_watch["far"] = ValleyBattle._flat(a.global_position, vb.battle.center as Vector3)
		return
	if not _watch.is_empty():
		var row: Dictionary = {}
		for h: Dictionary in vb.history:
			if int(h.get("seq", 0)) == int(_watch.seq):
				row = h
		if row.is_empty():
			return
		var seen := _watch
		_watch = {}
		_after_battle(slot, st, row, seen)
		return
	if int((st.march as Dictionary).get("town", 0)) != 0 and not vb.is_active():
		var road: Dictionary = ValleyWarCampaign.of(host).slot_state(slot)["march"]
		if not road.is_empty() and int(road.get("h", 0)) >= int(st.march.get("need_h", 1)) and _sally(slot, st):
			return
	if not (st.march as Dictionary).is_empty() and (ValleyWarCampaign.of(host).slot_state(slot)["march"] as Dictionary).is_empty():
		_leave_line(slot, st)                         # the campaign ended the march with no battle
		st["roll"] = today()
		_tell(slot, "march_back", W("march_back"))


## At the siege lines: the garrison comes out at the company's trench (ValleyBattle.open_local: a slice of the host and
## of the garrison, the same soldiers, rout and Kill deeds). The Chronicle's siege goes on by its own rule.
func _sally(slot: int, st: Dictionary) -> bool:
	var war := war_of(_read(), int(st.realm))
	ValleyWarCampaign.of(host).leave_march(slot)
	if int(war.lines) != int(st.march.town):
		return false                                  # the siege is over: the march ends as one that met nobody
	var vb := _vb()
	var c := ServiceTerms.sub("call")
	var n := vb.realm_battle().slice_sizes(int(war.troops), maxi(int(war.garrison), int(c.get("sally_min", 20))))
	var r := vb.open_local(slot, {"why": SALLY, "names": [String(st.realm_name), W("garrison") % String(war.lines_name)], "n": n,
		"realms": [int(st.realm), int(war.enemy)], "open_text": W("sally_open") % String(war.lines_name), "on_battle_over": _sally_closed.bind(slot, int(war.army), int(war.lines))})
	return bool(r.get("ok", false))


## The sally's end moves the Chronicle's own siege, a third as far as a ruler's fight would (RealmBattle.siege_day).
func _sally_closed(outcome: int, lost: Array, b: Dictionary, slot: int, army: int, town: int) -> String:
	if int(ValleySiege.town_row(_session(), town).get("besieger", 0)) == army:
		ValleyBattle.of(host).realm_battle().siege_day(slot, army, town, SiegeCommand.ACT_SALLY, outcome, false,
			RealmBattle.pack_counts(int(b.n[0]), int(lost[0]), int(b.n[1]), int(lost[1])))
	return W("sally_won" if outcome == RealmBattle.OUT_OURS else ("sally_lost" if outcome == RealmBattle.OUT_THEIRS else "sally_even"))


func _falls() -> int:
	var v: Variant = host.get(&"_defeat_seq")
	return int(v) if v is int else 0


func _after_battle(slot: int, st: Dictionary, row: Dictionary, seen: Dictionary) -> void:
	if String(row.get("outcome", "")) == "abandoned_by_load":
		_leave_line(slot, st)
		return
	var tip: Dictionary = row.get("tip", {})
	if bool(row.get("local", false)):                  # a sally: the same bound on what one man may claim
		tip = WarTip.bound(_session(), _person(slot), int(seen.n), int((row.get("lost", [0, 0]) as Array)[1]),
			int(row.get("player_kills", 0)) + int(row.get("band_kills", 0)), maxi(0, RealmBattle.OUTCOME_NAMES.find(String(row.get("outcome", "")))), ValleyBattle.ROUT_LOSS)
	var fell := _falls() > int(seen.falls)
	var left := int(tip.get("raw_outcome", -1)) == RealmBattle.OUT_UNDECIDED and not fell \
		and float(seen.far) > RealmKnobs.f(_session(), RealmKnobs.BATTLE_LEAVE_M) - 1.0
	var men_lost := maxi(0, int(seen.men) - men_beside(slot).size())
	_leave_line(slot, st)
	if left:
		desert(slot, "field")
		return
	var won := String(row.get("outcome", "")) == RealmBattle.OUTCOME_NAMES[RealmBattle.OUT_OURS]
	var lost := String(row.get("outcome", "")) == RealmBattle.OUTCOME_NAMES[RealmBattle.OUT_THEIRS]
	var mk := ServiceTerms.battle_marks(tip, won)
	st["battles"] = int(st.battles) + 1
	st["kills"] = int(st.kills) + int(mk.kills)
	st["marks"] = int(st.marks) + int(mk.marks)
	_accrue(st)
	st["owed"] = int(st.owed) + int(ServiceTerms.doc().get("battle_pay_days", 1)) * ServiceTerms.wage(int(st.rank), _mult())
	st["roll"] = today()
	_ledger(slot, int(st.realm), String(ServiceTerms.sub("battle_deed").get("ledger_deed", "defend_town")), float(ServiceTerms.sub("battle_deed").get("ledger_magnitude", 0.4)))
	var lines: Array = [W("after_fell" if fell else "after_body") % [W("after.won" if won else ("after.lost" if lost else "after.even")),
		(W("after_kills") % int(mk.kills)) if int(mk.kills) > 0 else W("after_no_kills")]]
	if men_lost > 0:
		lines.append(W("after_men") % men_lost)
	var up := ServiceTerms.risen(int(st.rank), int(st.marks), int(st.battles))
	if up > int(st.rank):
		st["rank"] = up
		var rr := ServiceTerms.rank_row(up)
		lines.append(W("after_up") % [ServiceTerms.rank_word(up), ServiceTerms.wage(up, _mult()),
			((W("after_up_men") % int(rr.get("men", 0))) if int(rr.get("men", 0)) > 0 else "") + (W("after_up_voice") if bool(rr.get("voice", false)) else "")])
		_ledger(slot, int(st.realm), String(ServiceTerms.sub("discharge").get("ledger_deed", "civic_service")), 0.5)
	if int(st.owed) > 0:
		if realm_can_pay(int(st.realm)):
			lines.append(W("after_pay") % _pay_out(slot, st))
		else:
			st["late"] = true
			lines.append(W("after_late") % int(st.owed))
	var body := " ".join(PackedStringArray(lines))
	st["notice"] = {"title": W("after_title"), "body": body}
	_tell(slot, "after", body)
	_journal(slot, W("journal") % String(st.realm_name), body)


# ------------------------------------------------------------------ pay

func _purse(slot: int, cp: int) -> bool:
	var wb := _wb()
	return cp == 0 or (wb != null and wb._purse_debit(slot, -cp))     # a negative debit is a credit to the one purse


func _coin(slot: int) -> int:
	var wb := _wb()
	return maxi(0, wb._purse_coin(slot)) if wb != null else 0


## Hands over all that is owed; the coin handed over (0 when the purse would not take it).
func _pay_out(slot: int, st: Dictionary) -> int:
	var cp := int(st.owed)
	if cp <= 0 or not _purse(slot, cp):
		return 0
	st["owed"] = 0
	st["late"] = false
	st["spoke"] = false
	return cp


static func _battles(n: int) -> String:
	return "%d %s" % [n, W("battle" if n == 1 else "battles")]


func answer_roll(slot: int) -> Dictionary:
	var st := state(slot)
	_accrue(st)
	st["roll"] = today()
	if int(st.owed) <= 0:
		return {"ok": true, "line": W("present") % serjeant_name(), "paid": 0}
	if not realm_can_pay(int(st.realm)):
		if not bool(st.late):
			st["late"] = true
			_tell(slot, "late", W("late_news") % [String(st.realm_name), int(st.owed)])
		return {"ok": true, "line": W("late") % [serjeant_name(), String(st.realm_name), int(st.owed)], "paid": 0}
	var cp := _pay_out(slot, st)
	var line := W("paid") % [serjeant_name(), cp]
	_tell(slot, "paid", line)
	_journal(slot, W("journal") % String(st.realm_name), line)
	return {"ok": true, "line": line, "paid": cp}


## A serjeant's voice: while the pay is late, half of it now out of the company's own chest.
func speak(slot: int) -> Dictionary:
	var st := state(slot)
	var cp := int(st.owed) / 2
	if not bool(st.late) or bool(st.spoke) or not bool(ServiceTerms.rank_row(int(st.rank)).get("voice", false)) or cp <= 0 or not _purse(slot, cp):
		return {"ok": false}
	st["spoke"] = true
	st["owed"] = int(st.owed) - cp
	var line := W("spoke") % [serjeant_name(), cp, int(st.owed)]
	_tell(slot, "spoke", line)
	return {"ok": true, "line": line, "paid": cp}


# ------------------------------------------------------------------ joining, leaving, making good

## Cloud U laws: a realm that fills its line by law pays more at signing and asks more of whoever runs.
func _levy_bp(rid: int, key: String) -> int:
	var book := RealmLawBook.of(_session())
	return book.n_of("conscription", key, rid) if book != null and book.stands("conscription", rid) else 10000


func _bounty(rid: int, days: int, mult: float) -> int:
	return ServiceTerms.bounty(days, mult) * _levy_bp(rid, "bounty_bp") / 10000


func _desert_fine(rid: int, bounty_cp: int, mult: float) -> int:
	return bounty_cp + (ServiceTerms.desert_fine(bounty_cp, mult) - bounty_cp) * _levy_bp(rid, "fine_days_bp") / 10000


func _levy_line(rid: int) -> String:
	var book := RealmLawBook.of(_session())
	return " " + book.line("service", "conscription", {}, rid) if book != null and book.stands("conscription", rid) else ""


func enlist(slot: int, rid: int, days: int) -> Dictionary:
	var row: Dictionary = {}
	for b: Dictionary in banners():
		if int(b.realm) == rid:
			row = b
	var mult := _mult()
	if row.is_empty() or mult <= 0.0 or String(state(slot).status) != ServiceTerms.NONE or rules_here(slot) \
			or not ServiceTerms.terms_offered().any(func(t: Dictionary) -> bool: return int(t.get("days", 0)) == days):
		return {"ok": false, "error": "not offered"}
	var st := state(slot)
	var cp := _bounty(rid, days, mult)
	if not _purse(slot, cp):
		return {"ok": false, "error": "no purse"}
	var rec: Array = st.record
	var day := today()
	for k: String in ServiceLog.INTS:
		st[k] = 0
	st.merge({"status": ServiceTerms.SERVING, "realm": rid, "realm_name": String(row.name), "start": day, "end": day + days, "bounty": cp,
		"accrued": day, "roll": day, "late": false, "spoke": false, "call": {}, "called": {}, "march": {}, "notice": {}, "told": {}, "record": rec}, true)
	var line := W("signed") % [String(row.name), days, cp, ServiceTerms.wage(0, mult), PlayerWords.day_words(day + int(ServiceTerms.doc().get("roll_every_days", 3)))]
	_tell(slot, "signed", line)
	_journal(slot, W("journal") % String(row.name), line)
	_last_tick = -1                                  # the drum may already be due
	return {"ok": true, "line": line, "bounty": cp}


## Closes the term in the slot's record; the state is blank again but for it.
func _close_term(st: Dictionary, how: String) -> void:
	var rec: Array = st.record
	rec.append({"realm_name": String(st.realm_name), "day": today(), "how": how, "rank": int(st.rank), "battles": int(st.battles)})
	while rec.size() > ServiceLog.RECORD_CAP:
		rec.pop_front()
	var keep: Dictionary = st.notice
	var b := ServiceLog.blank()
	b["record"] = rec
	b["notice"] = keep
	st.merge(b, true)


func discharge_sum(slot: int) -> int:
	var st := state(slot)
	return ServiceTerms.discharge_sum(int(st.end) - int(st.start), int(st.battles), _mult())


func muster_out(slot: int) -> Dictionary:
	var st := state(slot)
	if String(st.status) != ServiceTerms.SERVING or today() < int(st.end):
		return {"ok": false}
	_accrue(st)
	var sum := maxi(0, discharge_sum(slot) + int(st.owed))
	var paid := sum if realm_can_pay(int(st.realm)) else sum / 2
	_purse(slot, paid)
	var line := W("discharged") % [String(st.realm_name), ServiceTerms.rank_word(int(st.rank)), _battles(int(st.battles)), serjeant_name(), paid]
	if paid < sum:
		line += W("discharged_late") % (sum - paid)
	var d := ServiceTerms.sub("discharge")
	_ledger(slot, int(st.realm), String(d.get("ledger_deed", "civic_service")), float(d.get("ledger_magnitude", 1.0)) + 0.5 * float(mini(4, int(st.battles))))
	_journal(slot, W("journal") % String(st.realm_name), line)
	_leave_line(slot, st)
	_close_term(st, "discharged")
	_tell(slot, "discharged", line, true)
	return {"ok": true, "line": line, "paid": paid}


## Desertion (`how`: walk | absent | missed | field): the pay owed is forfeit, a fine stands, the town's watch is told
## (a deed against the serjeant whose coin he took; ValleyLaw charges it), the realm thinks the less of him.
func desert(slot: int, how: String) -> Dictionary:
	var st := state(slot)
	if String(st.status) != ServiceTerms.SERVING:
		return {"ok": false}
	_accrue(st)
	var lost := maxi(0, int(st.owed))
	var fine := _desert_fine(int(st.realm), int(st.bounty), _mult())
	_leave_line(slot, st)
	st["status"] = ServiceTerms.DESERTER
	st["owed"] = 0
	st["late"] = false
	st["fine"] = fine
	st["days_left"] = ServiceTerms.days_left(int(st.end), today())
	st["since"] = today()
	var d := ServiceTerms.sub("desert")
	_ledger(slot, int(st.realm), String(d.get("ledger_deed", "betray_ally")), float(d.get("ledger_magnitude", 1.0)))
	st["ev"] = _desertion_deed(slot)
	var line := W("deserted." + how) + W("deserted_tail") % [lost, fine]
	_journal(slot, W("journal") % String(st.realm_name), line)
	_tell(slot, "deserted", line)
	_board(slot, "deserted", W("deserted_board") % String(st.realm_name))
	if how != "walk":                                  # his own word at the post is answered there; the rest he reads on a card
		st["notice"] = {"title": W("deserted_title"), "body": line}
	return {"ok": true, "line": line, "fine": fine}


## The deed in the town's store and on the watch's sheet; the event's id (0 without a store).
func _desertion_deed(slot: int) -> int:
	var s := _session()
	var dl: Variant = s.get(&"deeds") if s != null else null
	if dl == null:
		return 0
	var pres: Variant = host.call(&"_deeds_presenter") if host.has_method(&"_deeds_presenter") else null
	var obs: Array = (pres as Object).call(&"observers") if pres != null else []
	var rec: Dictionary = (dl as Object).call(&"record", slot, &"Theft", {"victim": serjeant_person(), "pos": post_pos(), "observers": obs,
		"magnitude": 1.0, "coin": 0, "subkind": DEED_SUBKIND, "report_to": String(ServiceTerms.sub("desert").get("victim_report_to", ""))})
	var ev := int(rec.get("event", 0))
	var law := ValleyLaw.of(s)
	if law != null and ev != 0:
		law.post_bounty(slot, ev)                     # the serjeant names him: no other witness is needed
	return ev


## The watch's own charge for this desertion, {} once it has been answered (a fine to the guard, a cell, worn off).
func charge(slot: int) -> Dictionary:
	var law := ValleyLaw.of(_session())
	var ev := int(state(slot).ev)
	if law != null and ev != 0:
		for c: Dictionary in law.open_charges(slot):
			if int(c.get("ev", 0)) == ev:
				return c
	return {}


## What the serjeant asks: the whole fine while the watch still has him on its sheet; only the bounty taken back
## once he has answered to the watch.
func fine_due(slot: int) -> int:
	var st := state(slot)
	return int(st.fine) if int(st.ev) == 0 or not charge(slot).is_empty() else int(st.bounty)


func _square_with_watch(slot: int) -> void:
	var c := charge(slot)
	var law := ValleyLaw.of(_session())
	if law != null and not c.is_empty():
		law.answer_charges(slot, [c])


func pay_fine(slot: int) -> Dictionary:
	var st := state(slot)
	var cp := fine_due(slot)
	if String(st.status) != ServiceTerms.DESERTER or _coin(slot) < cp or not _purse(slot, -cp):
		return {"ok": false, "line": W("fine_short") % _coin(slot)}
	_square_with_watch(slot)
	var coin := _to_treasury(slot, int(st.realm), cp)
	_ledger(slot, int(st.realm), String(ServiceTerms.sub("discharge").get("ledger_deed", "civic_service")), float(ServiceTerms.sub("desert").get("amend_magnitude", 0.5)))
	var line := W("fined") % [cp, serjeant_name()]
	_journal(slot, W("journal") % String(st.realm_name), line)
	_close_term(st, "fined")
	_tell(slot, "fined", line)
	return {"ok": true, "line": line, "paid": cp, "treasury_delta": coin}


## The fine enters the realm's treasury by the collectors' own command (OP_P_TAX), when the town is that realm's.
func _to_treasury(slot: int, rid: int, cp: int) -> float:
	var rc := RealmCollectors.of(_session())
	var w := _read()
	if rc == null or cp <= 0 or int(w.get("here", 0)) != rid:
		return 0.0
	var keep: Dictionary = rc.visit
	rc.visit = {"realm": rid, "settlement": int(w.sid)}      # submit_tax reads the realm and town of a visit
	var r := rc.submit_tax(slot, TAX_PAID, cp)
	rc.visit = keep
	return float(r.get("treasury_delta", 0.0))


func serve_on(slot: int) -> Dictionary:
	var st := state(slot)
	if String(st.status) != ServiceTerms.DESERTER:
		return {"ok": false}
	_square_with_watch(slot)
	var day := today()
	st.merge({"status": ServiceTerms.SERVING, "rank": 0, "marks": 0, "missed": 0, "start": day, "end": day + int(st.days_left), "accrued": day, "roll": day,
		"fine": 0, "ev": 0, "since": 0, "call": {}, "called": {}, "march": {}, "told": {}, "owed": 0, "late": false, "spoke": false}, true)
	var line := W("served_on") % int(st.days_left)
	st["days_left"] = 0
	_journal(slot, W("journal") % String(st.realm_name), line)
	_tell(slot, "served_on", line)
	return {"ok": true, "line": line}


# ------------------------------------------------------------------ who hears of it

func _ledger(slot: int, rid: int, kind: String, magnitude: float) -> Dictionary:
	var s := _session()
	var prog: Variant = s.get(&"progression") if s != null else null
	if not (prog is ProgressionWorld):
		return {}
	var fid := faction_key(rid)
	var led := (prog as ProgressionWorld).faction_ledger
	if fid == "" or not led.factions.has(fid):
		return {}
	var sid := int(s.get(&"active_settlement_id"))
	return (prog as ProgressionWorld).dispatch_deed(slot, fid, kind, sid if led.settlements.has(sid) else 0, magnitude, {"note": "war_service"})


## The ledger's key of a Chronicle realm (FactionLedger.bind_chronicle).
func faction_key(rid: int) -> String:
	var ch := _ch()
	for r: Dictionary in (ch.call(&"get_realms") if ch != null else []):
		if int(r.id) == rid:
			return "chron_realm_%d" % int(r.get("serial", rid & 0xFFFF))
	return ""


func serjeant_name() -> String:
	var s := _session()
	var sid := int(s.get(&"active_settlement_id")) if s != null else 0
	var sd: Variant = s.get(&"world_seed") if s != null else 1
	return "%s %s" % [_cap(ServiceTerms.rank_word(2)), WarBandData.retainer_name(int(sd) if sd != null else 1, 900 + (sid & 0xFFFF) % 1000, 1)]


func serjeant_person() -> int:
	var s := _session()
	var dl: Variant = s.get(&"deeds") if s != null else null
	var store: Object = (dl as Object).call(&"ensure") if dl != null else null
	if store == null:
		return 0
	var key := StringName("service_post:%d" % (int(s.get(&"active_settlement_id")) & 0xFFFFFF))
	var pid := int(store.call(&"person_by_key", key))
	if pid == 0:
		var nm := serjeant_name()
		pid = int(store.call(&"add_person", {"name": nm, "first": nm.split(" ")[1], "sex": "x", "role": "role.guard",
			"traits": [0, 0, 0, 0, 0, 0, 0, 0], "wealth": 20, "key": key, "location": int(store.get(&"venue")), "flags": E.P_ALIVE | E.P_PERMANENT}))
	return pid


static func _cap(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


func _tell_once(slot: int, st: Dictionary, key: String, kind: String, text: String) -> void:
	var told: Dictionary = st.told
	if told.has(key):
		return
	told[key] = today()
	ServiceLog.trim(told, ServiceLog.TOLD_CAP)
	_tell(slot, kind, text)


## A line to the slot: the notice feed and the caption strip; `cried` puts it on the notice board too.
func _tell(slot: int, kind: String, said: String, cried := false) -> void:
	var text := _cap(said)
	log_lines.append({"t": _now(), "slot": slot, "kind": kind, "text": text})
	if log_lines.size() > 200:
		log_lines.pop_front()
	var s := _session()
	var rw: RealmWatch = s.get(&"realm_watch") as RealmWatch if s != null else null
	if rw != null:
		rw._notify(slot, "event.War", text, int(s.get(&"active_settlement_id")), _now(), 0.85)
	if cried:
		_board(slot, kind, text)
	var cs: Variant = host.get(&"caption_strip")
	if cs != null and is_instance_valid(cs) and (cs as Object).has_method(&"push_caption"):
		(cs as Object).call(&"push_caption", &"war", text, SoundBank.BUS_VOICE, "", false)


func _board(slot: int, kind: String, text: String) -> void:
	var s := _session()
	var rw: RealmWatch = s.get(&"realm_watch") as RealmWatch if s != null else null
	if rw != null:
		rw._post_board("service|%s|%d|%d" % [kind, slot, _now()], "war", W("title"), _cap(text), _now())
		if kind in ["deserted", "discharged"]:
			rw._rumour(slot, "service_%s_%d" % [kind, _now()], _cap(text), int(s.get(&"active_settlement_id")), _now())


func _journal(slot: int, title: String, body: String) -> void:
	var s := _session()
	var sf: Variant = s.get(&"surfaces") if s != null else null
	if sf == null or not (sf as Object).call(&"has_player", slot):
		return
	(sf as Object).call(&"submit", slot, &"add_journal", {"kind": &"warband", "title": title, "body": body})
	(sf as Object).call(&"flush")


# ------------------------------------------------------------------ his service as a task (PlayerQuestLog.TASK)

const TASK := "service:"
static var planted_no_day := false      # op_lint: static ok, tests only (test_enlist_serve TASK): the record has no day, as until 1 January


## The service stands in the journal while it lasts: what is asked of him next, by when, and what it costs to stay away.
func _to_tasks(slot: int) -> void:
	var ql := _session().get(&"quest_log") as PlayerQuestLog
	if ql == null:
		return
	var st := state(slot)
	var serving := String(st.status) == ServiceTerms.SERVING
	var mine := "%s%d:%d:%d" % [TASK, int(st.realm), int(st.start), int(st.end)] if serving else ""
	for e: Dictionary in ql.get_entries(slot, "active"):
		var qid := String(e["quest_id"])
		if qid.begins_with(TASK) and qid != mine:
			if String(st.status) == ServiceTerms.DESERTER:
				ql.fail_quest(slot, qid, _now(), W("task.struck"))
			else:
				ql.complete_quest(slot, qid, _now(), W("task.over"))
	if not serving:
		return
	var t := task_of(st)
	if ql.accepted_entry(slot, mine).is_empty():
		ql.accept_quest(slot, {"quest_id": mine, "state": "active", "state_token": "open", "quest_kind": "muster", "settlement_id": int(_session().get(&"active_settlement_id")), "giver_name": serjeant_name(),
			"player_linked": true, "surfaces": {"title": W("journal") % String(st.realm_name), "objective": String(t["aim"]), "journal_full": String(t["why"])}}, _now())
	ql.set_objective(slot, mine, String(t["aim"]))
	ql.set_task(slot, mine, t)


## What is asked of him now: in the line, at the drum's hour, his discharge, or the roll.
func task_of(st: Dictionary) -> Dictionary:
	var mult := _mult()
	var t := {"who": W("task.who") % [serjeant_name(), String(st.realm_name)], "why": W("task.why") % PlayerWords.day_words(int(st.end)), "scale": PlayerQuestLog.SCALE_REALM,
		"gain": W("task.gain") % ServiceTerms.wage(int(st.rank), mult), "loss": W("task.loss") % _desert_fine(int(st.realm), int(st.bounty), mult), "due": -1, "due_hour": -1, "due_what": "", "if_late": ""}
	var call: Dictionary = st.call
	if not (st.march as Dictionary).is_empty():
		t["aim"] = W("task.line")
		t["if_late"] = W("task.line_late")
	elif not call.is_empty():
		t["aim"] = W("task.drum") % _hour_text(int(call.due))
		t.merge({"due": int(call.due) / TICKS_PER_DAY, "due_hour": posmod(int(call.due), TICKS_PER_DAY) / 60, "due_what": W("task.drum_what"),
			"if_late": W("task.drum_late_again" if int(st.missed) + 1 >= int(ServiceTerms.doc().get("miss_limit", 2)) else "task.drum_late")}, true)
	elif today() >= int(st.end):
		t["aim"] = W("task.discharge")
	else:
		t["aim"] = W("task.roll")
		t.merge({"due": int(st.roll) + int(ServiceTerms.doc().get("absent_after_days", 6)), "due_what": W("task.roll_what"), "if_late": W("task.roll_late")}, true)
	if planted_no_day:
		t["due"] = -1
	return t


# ------------------------------------------------------------------ the post

func post_pos() -> Vector3:
	var w: Variant = host.get(&"world") if host != null else null
	var ls: Variant = (w as Object).get(&"landscape") if w != null and is_instance_valid(w) else null
	var lid := (ls as Object).get_instance_id() if ls is Object else 0
	if lid != 0 and lid == _post_ground and _post_rev == EarthLedger.ground_rev and _post_at != Vector3.INF:
		return _post_at
	var wb := _wb()
	var yard := (wb._yard_pos() - ValleyWarBand.MUSTER_OFFSET) if wb != null else ValleyWarBand.YARD_FALLBACK
	var off: Array = ServiceTerms.sub("post").get("offset_from_yard", [17.0, 0.0, 9.5])
	var p := yard + Vector3(float(off[0]), float(off[1]), float(off[2]))
	p.y = _ground(p.x, p.z, yard.y)
	if lid != 0 and wb != null:
		_post_ground = lid
		_post_rev = EarthLedger.ground_rev
		_post_at = p
	return p


func _ground(x: float, z: float, fallback: float) -> float:
	var w: Variant = host.get(&"world") if host != null else null
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"ground_y_at", x, z))
	return fallback


func _sync_post() -> void:
	var s := _session()
	var sid := int(s.get(&"active_settlement_id")) if s != null else 0
	if sid == _post_town and post != null:
		_serjeant_step()
		return
	_no_serjeant_coming()
	if post != null:
		post.queue_free()
	_post_town = sid
	post = Node3D.new()
	post.name = "RecruitingPost"
	add_child(post)
	var at := post_pos()
	var yard := at + Vector3(-1.0, 0.0, 0.0)
	var wb := _wb()
	if wb != null:
		yard = wb._yard_pos() - ValleyWarBand.MUSTER_OFFSET
	var face := atan2(yard.x - at.x, yard.z - at.z)
	var pd := ServiceTerms.sub("post")
	var rgb: Array = pd.get("banner_rgb", [0.2, 0.3, 0.6])
	var bp := at - Vector3(sin(face), 0.0, cos(face)) * 1.3 + Vector3(cos(face), 0.0, -sin(face)) * 1.0
	bp.y = _ground(bp.x, bp.z, at.y)
	ValleySiegeProps.camp_banner(post, bp, face, Color(float(rgb[0]), float(rgb[1]), float(rgb[2])), "PostBanner")
	var kit: Dictionary = pd.get("kit", {})
	# Banner, look and body came in one frame at the edge of every town he rode into (24 to 36 ms). He is hundreds of metres off:
	# who stands there is worked out on a worker, and he is set down at a later look, a frame of his own.
	serjeant = null
	var out: Array = [{}]
	var who := (sid & 0xFFFF) * 31 + 7
	var gear := String(kit.get("gear_kit", "sergeant"))
	_coming = {"out": out, "at": at, "face": face, "who": who, "gear": gear, "task": WorkerThreadPool.add_task(func() -> void:
		out[0] = ValleySiegeProps.figure_desc(who, gear), false, "serjeant")}
	_serjeant_step(not CrowdRigFactory.primed)


## So near nobody may be seen to appear (a journey that begins by the post): then he is set down at once.
const AT_ONCE_M := 60.0


func _serjeant_step(now := false) -> void:
	if _coming.is_empty():
		return
	var a: Node3D = host.get(&"player_actor") as Node3D if host != null else null
	now = now or (is_instance_valid(a) and ValleyBattle._flat(a.global_position, _coming["at"]) < AT_ONCE_M)
	if not (now or WorkerThreadPool.is_task_completed(int(_coming["task"]))):
		return
	WorkerThreadPool.wait_for_task_completion(int(_coming["task"]))
	var c := _coming
	_coming = {}
	var kit: Dictionary = ServiceTerms.sub("post").get("kit", {})
	serjeant = ValleySiegeProps.figure(post, "RecruitingSerjeant", int(c["who"]), String(c["gear"]), String(kit.get("archetype", "arming_sword")),
		String(kit.get("tier", "iron")), String(kit.get("shield", "")), c["at"], float(c["face"]), (c["out"] as Array)[0])


func _no_serjeant_coming() -> void:
	if not _coming.is_empty():
		WorkerThreadPool.wait_for_task_completion(int(_coming["task"]))
	_coming = {}


func _exit_tree() -> void:
	if not _coming.is_empty():
		_no_serjeant_coming()
		_post_town = 0                          # hung up again, it asks anew


func near_post() -> bool:
	var a: Node3D = host.get(&"player_actor") as Node3D if host != null else null
	if a == null or not is_instance_valid(a) or _in_dungeon():
		return false
	var d := ValleyBattle._flat(a.global_position, post_pos())
	return d <= float(ServiceTerms.sub("post").get("reach_m", 2.4)) and not ValleyKeyGate.yields(host, d, "", false, ValleyKeyGate.looks_at(host, post_pos()))


func _sync_prompt() -> void:
	var txt := ("[@interact] %s" % W("prompt")) if near_post() and not is_card_open() else ""
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	last_prompt = txt


func _unhandled_input(event: InputEvent) -> void:
	if host == null or not is_inside_tree():
		return
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	if InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true) and near_post():
		_page = ""
		open_post(local_slot())
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ the cards

func is_card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func card_kind() -> String:
	return _card_kind if is_card_open() else ""


func _present(slot: int, kind: String, spec: Dictionary) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "ServiceCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get(&"hud_orchestrator"), slot)
	_card_slot = slot
	_card_kind = kind
	spec["realm_material"] = W("card_material")
	spec["show_hints"] = true
	_card.present(spec)
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


static func _row(id: String, text: String, hint := "", on := true) -> Dictionary:
	return {"id": id, "text": text, "hint": hint, "enabled": on}


static func _fact(key: String, value: String) -> Dictionary:
	return {"k": W("fact." + key), "v": value}


## The post card for `slot` as it stands now: {title, subtitle, body, facts, choices}.
func post_spec(slot: int) -> Dictionary:
	var st := state(slot)
	var name := serjeant_name()
	if String(st.status) == ServiceTerms.SERVING:
		return _spec_serving(slot, st, name)
	if String(st.status) == ServiceTerms.DESERTER:
		return _spec_deserter(slot, st, name)
	var bs := banners()
	var mult := _mult()
	if _page.begins_with("terms:"):
		for b: Dictionary in bs:
			if str(int(b.realm)) == _page.substr(6):
				return _spec_terms(b, name, mult)
	var battles := 0
	for r: Dictionary in st.record:
		battles += int(r.battles)
	var body := W("body_ruler") % name if rules_here(slot) else ((W("body_off") % name) if mult <= 0.0 or bs.is_empty() else W("body") % name)
	var choices: Array = []
	if not rules_here(slot) and mult > 0.0:
		if battles > 0:
			body += W("body_vet") % _battles(battles)
		for b: Dictionary in bs:
			choices.append(_row("terms:%d" % int(b.realm), W("terms") % String(b.name), _war_line(b)))
	choices.append(_row("stands", ValleyWarCampaign.words("stands.choice")))
	choices.append(_row("leave", W("leave")))
	return {"title": W("title"), "subtitle": W("subtitle") % [name, String(bs[0].name) if not bs.is_empty() else ""], "body": body, "facts": [], "choices": choices}


func _spec_terms(b: Dictionary, name: String, mult: float) -> Dictionary:
	var d := ServiceTerms.doc()
	var ts := ServiceTerms.terms_offered()
	var w0 := ServiceTerms.wage(0, mult)
	var a: Dictionary = ts[0]
	var z: Dictionary = ts[ts.size() - 1]
	var facts: Array = [_fact("wage", W("fact.wage_line") % [w0, int(d.get("battle_pay_days", 1)) * w0]),
		_fact("bed", W("fact.bed_v") % String(b.name) if int(b.realm) == int(_read().get("here", 0)) else W("fact.bed_far")),
		_fact("up", W("fact.up_v") % [ServiceTerms.wage(1, mult), ServiceTerms.wage(2, mult)]),
		_fact("roll", W("fact.roll_v") % [int(d.get("roll_every_days", 3)), int(d.get("absent_after_days", 6)) + 1]),
		_fact("miss", W("fact.miss_v") % (int(d.get("miss_fine_days", 2)) * w0)),
		_fact("desert", W("fact.desert_v") % [_desert_fine(int(b.realm), _bounty(int(b.realm), int(a.days), mult), mult), _desert_fine(int(b.realm), _bounty(int(b.realm), int(z.days), mult), mult)]),
		_fact("end", W("fact.end_v") % [roundi(float(ServiceTerms.sub("discharge").get("cp_per_day", 2)) * mult), roundi(float(ServiceTerms.sub("discharge").get("cp_per_battle", 10)) * mult)])]
	var choices: Array = []
	for t: Dictionary in ts:
		var days := int(t.days)
		var cp := _bounty(int(b.realm), days, mult)
		choices.append(_row("sign:%d:%d" % [int(b.realm), days], W("sign") % [days, cp],
			W("sign_hint") % [w0, cp + days * w0 + ServiceTerms.discharge_sum(days, 0, mult)]))
	choices.append(_row("back", W("back")))
	choices.append(_row("leave", W("leave")))
	return {"title": W("terms_title") % String(b.name), "subtitle": W("subtitle") % [name, String(b.name)],
		"body": W("terms_body") % [int(a.days), int(z.days), int(d.get("roll_every_days", 3)), _war_line(b)] + _levy_line(int(b.realm)), "facts": facts, "choices": choices}


func _spec_serving(slot: int, st: Dictionary, name: String) -> Dictionary:
	_accrue(st)
	var mult := _mult()
	if _page == "desert":
		return {"title": W("desert_title"), "subtitle": String(st.realm_name),
			"body": W("desert_body") % [PlayerWords.day_words(int(st.end)), maxi(0, int(st.owed)), _desert_fine(int(st.realm), int(st.bounty), mult), String(st.realm_name)], "facts": [],
			"choices": [_row("desert_no", W("desert_no")), _row("desert_yes", W("desert_yes"), W("desert_hint") % [maxi(0, int(st.owed)), _desert_fine(int(st.realm), int(st.bounty), mult)])]}
	var day := today()
	var rank := int(st.rank)
	var war := war_of(_read(), int(st.realm))
	var nxt := ""
	if rank + 1 < ServiceTerms.ranks().size():
		var nr := ServiceTerms.rank_row(rank + 1)
		nxt = W("fact.marks_next") % [ServiceTerms.rank_word(rank + 1), int(nr.get("marks", 0)), _battles(int(nr.get("battles", 0)))]
	var every := int(ServiceTerms.doc().get("roll_every_days", 3))
	var facts: Array = [_fact("rank", _cap(ServiceTerms.rank_word(rank))), _fact("wage", W("fact.wage_v") % ServiceTerms.wage(rank, mult)),
		_fact("owed", W("fact.owed_v") % int(st.owed)), _fact("next", W("fact.next_v") % [PlayerWords.day_words(int(st.roll) + every), PlayerWords.day_words(day)]),
		_fact("marks", W("fact.marks_v") % [int(st.battles), int(st.marks), nxt])]
	if int(st.missed) > 0:
		facts.append(_fact("missed", W("fact.missed_v") % int(st.missed)))
	var choices: Array = []
	if day >= int(st.end):
		choices.append(_row("discharge", W("discharge") % [int(st.owed), discharge_sum(slot)], W("discharge_hint") % String(st.realm_name)))
	else:
		if int(st.owed) > 0:
			choices.append(_row("roll", W("roll") % int(st.owed), W("roll_hint") % PlayerWords.day_words(day + every)))
		else:
			choices.append(_row("roll", W("roll_off"), W("roll_off_hint")))
		if bool(st.late) and not bool(st.spoke) and bool(ServiceTerms.rank_row(rank).get("voice", false)) and int(st.owed) > 1:
			choices.append(_row("speak", W("speak"), W("speak_hint") % (int(st.owed) / 2)))
		choices.append(_row("desert", W("desert"), W("desert_hint") % [maxi(0, int(st.owed)), _desert_fine(int(st.realm), int(st.bounty), mult)]))
	choices.append(_row("stands", ValleyWarCampaign.words("stands.choice")))
	choices.append(_row("leave", W("leave")))
	return {"title": W("title"), "subtitle": W("subtitle") % [name, String(st.realm_name)],
		"body": W("serving_body") % [_cap(ServiceTerms.rank_word(rank)), String(st.realm_name), PlayerWords.day_words(int(st.end)), name] + W("serving_war") % _war_line(war),
		"facts": facts, "choices": choices}


func _spec_deserter(slot: int, st: Dictionary, name: String) -> Dictionary:
	var cp := fine_due(slot)
	return {"title": W("title"), "subtitle": W("subtitle") % [name, String(st.realm_name)], "body": W("deserter_body") % [name, String(st.realm_name)],
		"facts": [_fact("fine", W("fact.owed_v") % cp), _fact("days_left", W("fact.days_v") % int(st.days_left))],
		"choices": [_row("fine", W("fine") % cp, W("fine_hint") if _coin(slot) >= cp else W("fine_short") % _coin(slot), _coin(slot) >= cp),
			_row("serve_on", W("serve_on") % int(st.days_left), W("serve_on_hint") % ServiceTerms.wage(0, _mult())), _row("leave", W("leave"))]}


func open_post(slot: int, line := "") -> void:
	var spec := post_spec(slot)
	if line != "":
		spec["notice"] = {"title": serjeant_name(), "text": line}
	_present(slot, "post", spec)


func _call_spec(slot: int) -> Dictionary:
	var st := state(slot)
	var war := war_of(_read(), int(st.realm))
	var men := int(ServiceTerms.rank_row(int(st.rank)).get("men", 0))
	var facts: Array = [_fact("ours", W("fact.men_v") % int(war.troops)), _fact("theirs", W("fact.men_v") % int(war.enemy_troops))]
	if men > 0:
		facts.append(_fact("beside", W("fact.beside_v") % men))
	var town := int((st.call as Dictionary).get("town", 0)) != 0
	if town:
		facts[1] = _fact("lines", W("fact.lines_v") % [String(war.lines_name), float(war.lines_km)])
	var last := int(st.missed) + 1 >= int(ServiceTerms.doc().get("miss_limit", 2))
	return {"title": W("call_title"), "subtitle": W("call_sub") % [String(st.realm_name), String(war.enemy_name)], "body": W("call_body_lines" if town else "call_body"), "facts": facts,
		"choices": [_row("call_go", W("call_go"), W("call_go_hint_lines" if town else "call_go_hint")),
			_row("call_stay", W("call_stay"), W("call_stay_last") if last else W("call_stay_hint") % (int(ServiceTerms.doc().get("miss_fine_days", 2)) * ServiceTerms.wage(int(st.rank), _mult())))]}


func _busy() -> bool:
	if host == null or is_card_open() or _in_dungeon():
		return true
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return true
	var vb := _vb()
	var a := host.get(&"player_actor") as RigActor
	return (vb != null and vb.is_active()) or (a != null and a.is_down())


## The one card due now, if nothing else holds the screen: the reckoning after a battle, then the drum. Both stay in
## the saved state until they are answered, so a load asks again.
func _show_next() -> void:
	var slot := local_slot()
	var st := state(slot)
	var due := call_due(slot) and int((st.call as Dictionary).get("shut", -1)) < _now()
	if ((st.notice as Dictionary).is_empty() and not due) or _busy():
		return
	if not (st.notice as Dictionary).is_empty():
		_present(slot, "notice", {"title": String(st.notice.title), "subtitle": String(st.realm_name), "body": String(st.notice.body), "facts": [],
			"choices": [_row("go_on", W("after_go"))]})
	else:
		_present(slot, "call", _call_spec(slot))


func _on_card_choice(id: String) -> void:
	var slot := _card_slot
	var kind := _card_kind
	if kind != "post":
		_card.dismiss()
	choose(slot, kind, id)


## A choice of the card `kind` for `slot`; only what the card offers now is acted on.
func choose(slot: int, kind: String, id: String) -> Dictionary:
	var st := state(slot)
	if kind == "notice":
		st["notice"] = {}
		return {"ok": true}
	if kind == "call":
		if not call_due(slot):
			return {"ok": false}
		if id == "call_go":
			return fall_in(slot)
		if id == "call_stay":
			_miss(slot, st)
			return {"ok": true}
		return {"ok": false}
	if not (post_spec(slot).choices as Array).any(func(c: Dictionary) -> bool: return String(c.id) == id and bool(c.enabled)):
		return {"ok": false, "error": "not offered"}
	var r := {"ok": true, "line": ""}
	match id.get_slice(":", 0):
		"stands":
			_page = ""
			if is_card_open():
				_card.dismiss()
			ValleyWarCampaign.of(host).show_stands(slot)
			return r
		"leave":
			_page = ""
			if is_card_open():
				_card.dismiss()
			return r
		"terms":
			_page = id
		"back", "desert_no":
			_page = ""
		"desert":
			_page = "desert"
		"sign":
			r = enlist(slot, int(id.get_slice(":", 1)), int(id.get_slice(":", 2)))
			_page = ""
		"roll":
			r = answer_roll(slot)
		"speak":
			r = speak(slot)
		"discharge":
			r = muster_out(slot)
		"desert_yes":
			r = desert(slot, "walk")
			_page = ""
		"fine":
			r = pay_fine(slot)
		"serve_on":
			r = serve_on(slot)
	if is_card_open():
		open_post(slot, String(r.get("line", "")))
	return r


## Closed without a choice: the reckoning is read; the drum is asked again half an hour on, until the grace is out.
func _on_card_dismissed() -> void:
	if _card_kind == "notice":
		state(_card_slot)["notice"] = {}
	elif _card_kind == "call" and not (state(_card_slot).call as Dictionary).is_empty():
		(state(_card_slot).call as Dictionary)["shut"] = _now() + 30
	_card_kind = ""
	_page = ""
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
