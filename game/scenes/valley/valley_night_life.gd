class_name ValleyNightLife
extends RefCounted
## Cloud X, the night (docs/cloud/x/night.md): the walked town after dark, the ValleyLife provider "night". The rules and
## numbers are ValleyNight's (data/progression/night_live.json); here is who walks, who sees and what the cards ask.
##   - the curfew: proclaimed on the notice board and said aloud, with its hours and its last morning; a watchman who sees
##     the player out in its hours (CrimeWitness, the law's own eyes) walks up (ValleyWatchPursuit, as with a warrant) and
##     asks: a word, coin, the lock-up, or the player's heels. Once a night. Without a curfew the watch says a word;
##   - the affair: some nights one of the town's people is at a keeper's shutters or carries a parcel from the alley to the
##     well. E stops, reports, follows or lets go; what is told goes to the bench of justice (ValleyNight.report).
## Nothing begins while the player sleeps or waits behind a card, serves, is sought by the watch, fights or is below ground.
## Per player slot (lv.local_slot); bodies are the residents' own, held as the watch's pursuit holds them, never saved.

const E := preload("res://people/people_enums.gd")
const TICK_S := 0.5
const TOWN_M := 130.0
const STASH_REACH_M := 2.4
const LED_BEHIND_M := 1.3

## Tests only (test_life_curfew, the planted fault): true makes the watch look past the curfew, as before.
static var planted_stale_door := false      # tests: the watchman's body is taken to be where he was last seen
static var planted_blind_watch := false
static var planted_anywhere := false      # tests: the night's affair begins in any town, with Belorgard's sleepers, as until 1 January

## What the watch's pursuit asks for: the guard who is after the slot (ValleyDeeds.arrest_goal's shape).
class Errand extends RefCounted:
	var guard_key := ""

	func arrest_goal(_slot: int) -> Dictionary:
		return {} if guard_key == "" else {"guard_key": guard_key}


var _acc := 0.0
var _card: InteractionCardPresenter = null
var _card_kind := ""
var last_line := ""                    # tests: what was said last
var last_stop := ""                    # tests: how the last stop ended

var mode := ""                         # the watchman: "" | come | card | wait | chase
var _errand := Errand.new()
var _pursuit := ValleyWatchPursuit.new()
var _guard := 0
var _t := 0.0
var _gone: Dictionary = {}             # answers already used at this stop
var _dear := 1                         # the fine's factor
var _far := 0.0                        # how far off he may be while a country town's watchman comes to him (0: the rule's own lost_m)

var _st: Dictionary = {}               # the state last seen (a load puts another one there)
var _held: Dictionary = {}             # person -> {a, walk, pace, done}
var _at := 0.0                         # seconds in the affair's step
var _near_s := 0.0
var _caller := 0                       # the guard who comes for the thief


static func of(lv: Node) -> ValleyNightLife:
	return ValleyLife.of(lv).provider("night") as ValleyNightLife if lv != null else null


# ------------------------------------------------------------------ the world

static func _session(lv: Node) -> Object:
	return lv.get(&"session")


static func residents_of(lv: Node) -> ValleyResidents:
	var d: Variant = lv.get(&"ai_director") if lv != null and is_instance_valid(lv) else null
	if d == null or not is_instance_valid(d):
		return null
	var r: Variant = (d as Object).get(&"residents")
	return r as ValleyResidents if r != null and is_instance_valid(r) else null


static func law_of(lv: Node) -> ValleyLaw:
	return ValleyLaw.of(lv.get(&"session")) if lv != null and is_instance_valid(lv) else null


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func _dp(lv: Node) -> ValleyDeedsPresenter:
	return lv.call(&"_deeds_presenter") as ValleyDeedsPresenter if lv.has_method(&"_deeds_presenter") else null


static func _pos(lv: Node) -> Vector3:
	var a: Variant = lv.get(&"player_actor")
	return (a as Node3D).global_position if a is Node3D and is_instance_valid(a) else Vector3.INF


static func now(lv: Node) -> int:
	return ValleyOrientation.visible_minute(lv)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _store(lv: Node) -> Object:
	return ValleyNight.store_of(_session(lv))


func _agent(lv: Node, person: int) -> ValleyResidents.Agent:
	var r := residents_of(lv)
	var s := _store(lv)
	return r.agent(String((s.extra.get(person, {}) as Dictionary).get("key", ""))) if r != null and s != null else null


func _name(lv: Node, person: int) -> String:
	return String(_store(lv).display_name(person)) if person != 0 else ""


func _say(lv: Node, line: String) -> void:
	if line == "":
		return
	last_line = line
	var hud: Variant = lv.get(&"hud")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line)


## Whether anything of the night may begin with the player now: out of doors in the town, awake, free, unhunted, no fight.
func _abroad(lv: Node) -> bool:
	var law := law_of(lv)
	var p := _pos(lv)
	if law == null or p == Vector3.INF or bool(lv.get(&"_in_dungeon")) or bool(lv.get(&"on_the_road")) or law.serving(_slot(lv)) or ValleyPassage.is_running(lv):
		return false
	var sid := law.here_sid()
	if (sid == 0 and p.length() > TOWN_M) or ValleyRest.fight_refusal(lv, _slot(lv)) != "" or _dp(lv) == null:
		return false
	var pc: Variant = lv.get(&"player_ctrl")
	var nav: TownNav = residents_of(lv).nav if residents_of(lv) != null else null
	if (pc is PlayerController and (pc as PlayerController).interior != null) or (nav != null and nav.box_index_at(Vector2(p.x, p.z), 0.0) >= 0):
		return false                    # under a roof: nobody is asked what he does at home
	if sid != 0 and (ValleyLife.of(lv).room_of(lv, p) != "" or _under_roof(lv, sid, Vector2(p.x, p.z))):
		return false
	return ((_session(lv).get(&"deeds") as ValleyDeeds).arrest_goal(_slot(lv)) as Dictionary).is_empty()


## A watchman at his work, not on the bench at the Flagon.
static func on_duty(a: ValleyResidents.Agent) -> bool:
	return String(a.person.get("role", "")) == "guard" and (bool(a.act.get("patrol", false)) or String(a.act.get("anchor", "")) == "watch_post")


static func _towns(lv: Node) -> ValleyLawTowns:
	return ValleyLawLife.of(lv).towns_of(lv) as ValleyLawTowns


static func _under_roof(lv: Node, sid: int, p: Vector2) -> bool:
	var tw := _towns(lv).town(sid)
	for b: Dictionary in (tw.rec["buildings"] if tw != null else []):
		var half := SettlementPlanner.own_half(b)
		var to := p - Vector2(b["pos"])
		if to.length() < half.length() and absf(to.dot(SettlementPlanner.in_world(b, Vector2(1, 0)))) < half.x and absf(to.dot(SettlementPlanner.in_world(b, Vector2(0, 1)))) < half.y:
			return true
	return false


## The same in a town of the country: of its own watch, those out of doors. (Cloud X, the lead's thief's day: the curfew was proclaimed for
## Keluthas and kept in Belorgard's streets.)
func _seen_in_town(lv: Node, sid: int, within: float) -> Dictionary:
	var dp := _dp(lv)
	var towns := _towns(lv)
	var tw := towns.town(sid)
	if tw == null:
		return {}
	var p := _pos(lv)
	var watch := dp.observers().filter(func(o: Dictionary) -> bool:
		var a: SettlementCrowd.Agent = tw.by_key.get(String(o.key), null)
		return a != null and not a.held and a.phase != SettlementCrowd.PH_INDOORS and towns.is_watch(tw, a.r) and _flat(o.pos, p) <= within)
	if watch.is_empty():
		return {}
	var saw := CrimeWitness.witnesses(_store(lv), (_session(lv).get(&"deeds") as ValleyDeeds).join_slot(_slot(lv)), 0, p, watch, dp._los)
	var best := {}
	for o: Dictionary in watch:
		if int(o.id) in saw and dp._los(o.pos, p) and (best.is_empty() or _flat(o.pos, p) < _flat(best.pos, p)):
			best = o
	return {} if best.is_empty() else {"id": towns.enrol(_store(lv), tw, (tw.by_key[String(best.key)] as SettlementCrowd.Agent).r), "key": String(best.key), "pos": best.pos}


## Nobody of the watch is in the street of a town with a curfew: the nearest of them gets up and comes out, once he has been abroad OUT_S
## seconds. {} while nobody does.
const OUT_S := 25.0
const OUT_M := 110.0
var _abroad_s := 0.0


func _comes_out(lv: Node, sid: int) -> Dictionary:
	_abroad_s += TICK_S
	if _abroad_s < OUT_S:
		return {}
	var towns := _towns(lv)
	var tw := towns.town(sid)
	var key := towns.watch_key(sid)
	var a: SettlementCrowd.Agent = tw.by_key.get(key, null) if tw != null else null
	if a == null or a.held or a.pos2.distance_to(Vector2(_pos(lv).x, _pos(lv).z)) > OUT_M:
		return {}
	if not planted_stale_door:
		SettlementTalk.crowd_of(lv).stand(a)      # his body is where he was last seen: measured from there, the way to him was "too far" at once
	return {"id": towns.enrol(_store(lv), tw, a.r), "key": key, "pos": a.pos}


## The watchman nearest the player of those who see him now (CrimeWitness: sight line, cone, the weather's and the dark's
## share, the notice die), of those on their round or at their post, and with nothing between them (a step heard through a
## wall is no man in the street): {id, key, pos} or {}.
func _seen_by_watch(lv: Node, within: float) -> Dictionary:
	if law_of(lv).here_sid() != 0:
		return _seen_in_town(lv, law_of(lv).here_sid(), within)
	var dp := _dp(lv)
	var s := _store(lv)
	var p := _pos(lv)
	var pid := (_session(lv).get(&"deeds") as ValleyDeeds).join_slot(_slot(lv))
	var res := residents_of(lv)
	var watch := dp.observers().filter(func(o: Dictionary) -> bool:
		var a := res.agent(String(o.key))
		return a != null and on_duty(a) and not a.summoned and not res.external_hold.has(a.eid) and _flat(o.pos, p) <= within)
	var saw := CrimeWitness.witnesses(s, pid, 0, p, watch, dp._los)
	var best := {}
	for o: Dictionary in watch:
		if int(o.id) in saw and dp._los(o.pos, p) and (best.is_empty() or _flat(o.pos, p) < _flat(best.pos, p)):
			best = o
	return best


# ------------------------------------------------------------------ every frame

func on_valley_tick(lv: Node, dt: float) -> void:
	var s := _session(lv)
	if s == null or ValleyNight.store_of(s) == null:
		return
	var st := ValleyNight.state(s)
	if not is_same(st, _st):
		_loaded(lv, st)
	_tick_watch(lv, dt)
	_tick_affair(lv, dt)
	_acc += dt
	if _acc < TICK_S:
		return
	_acc = 0.0
	_tick_curfew(lv)
	_tick_bench(lv)
	if not _abroad(lv):
		_abroad_s = 0.0
	elif mode == "" and not bool(lv.call(&"_is_any_modal_open")):
		_look_out(lv)


## Another state is there (a load, a new journey): whoever was walked goes home, what was under way is over.
func _loaded(lv: Node, st: Dictionary) -> void:
	if not _st.is_empty():
		_end_stop(lv, "")
		_release(lv)
		close_card()
	_st = st
	var af: Dictionary = st["affair"]
	if not af.is_empty() and String(af["step"]) != "end":
		af["step"] = "end"
		af["end"] = "lost"


# ------------------------------------------------------------------ the curfew: proclaimed, told, lifted

func _tick_curfew(lv: Node) -> void:
	var s := _session(lv)
	var t := now(lv)
	var home := int(s.get(&"active_settlement_id"))
	var ev := ValleyNight.step_curfew(s, _store(lv).get(&"town_reasons") as Array, t, home if _towns(lv).town(home) != null else 0)
	if not ev.is_empty():
		_post(lv, ev, t)
		ValleyFirstHour.tell(lv, String(ev.text), "proclamation", 9.0)
		last_line = String(ev.text)
		_journal(lv, ValleyNight.word("journal"), String(ev.text))
	var me := ValleyNight.slot_of(s, _slot(lv))
	if ValleyNight.stands(s, t) and ValleyNight.town_of(s) == law_of(lv).here_sid() and posmod(t, ValleyNight.DAY) / 60 == ValleyNight.from_hour() - 1 and int(me["bell"]) != ValleyNight.night_of(t):
		me["bell"] = ValleyNight.night_of(t)
		ValleyFirstHour.tell(lv, ValleyNight.word("reminder", {"from": ValleyNight.clock(ValleyNight.from_hour())}), "proclamation", 5.0)


## Nailed to the town's notice board, where the heralds' news hangs.
func _post(lv: Node, ev: Dictionary, t: int) -> void:
	var bd: Variant = _session(lv).get(&"quest_board")
	if not (bd is Object) or bd == null:
		return
	var procs: Array = (bd as Object).get(&"proclamations")
	procs.push_front({"quest_id": "curfew:%s:%d" % [String(ev.event), t], "kind": "town", "source": "town", "title": String(ev.title), "text": String(ev.text),
		"tick": t, "date": ValleyNight._ChronicleFormat.format_calendar_tick(t), "settlement_id": int(_session(lv).get(&"active_settlement_id")), "reason": "curfew", "stage": String(ev.event)})
	if procs.size() > ValleyQuestBoard.MAX_PROCLAMATIONS:
		procs.resize(ValleyQuestBoard.MAX_PROCLAMATIONS)


func _journal(lv: Node, title: String, body: String) -> void:
	law_of(lv)._journal(_slot(lv), title, body)


# ------------------------------------------------------------------ the watchman

func _look_out(lv: Node) -> void:
	var s := _session(lv)
	var t := now(lv)
	var me := ValleyNight.slot_of(s, _slot(lv))
	var here := law_of(lv).here_sid()
	if ValleyNight.in_hours(s, t) and ValleyNight.town_of(s) == here:
		if planted_blind_watch or ValleyNight.stopped(s, _slot(lv), t):
			return
		var g := _seen_by_watch(lv, INF)
		var out_of_bed := false
		if g.is_empty() and here != 0:
			g = _comes_out(lv, here)
			out_of_bed = not g.is_empty()
		if not g.is_empty():
			_abroad_s = 0.0
			_far = _flat(g.pos, _pos(lv)) + 12.0 if here != 0 else 0.0
			_pursuit.crowd = SettlementTalk.crowd_of(lv) if here != 0 else null
			_guard = int(g.id)
			_errand.guard_key = String(g.key)
			_pursuit.player_slot = _slot(lv)
			_gone.clear()
			_dear = 1
			mode = "come"
			_t = 0.0
			last_stop = ""
			_say(lv, ValleyNight.word("comes_out" if out_of_bed else "hail", {"name": _name(lv, _guard)}))
			return
	var h := posmod(t, ValleyNight.DAY) / 60
	if int(me["word"]) != ValleyNight.night_of(t) and (h >= int(ValleyNight.cfg("curfew", "word_from_hour", 22)) or h < int(ValleyNight.cfg("curfew", "word_until_hour", 5))):
		var o := _seen_by_watch(lv, ValleyNight.num("curfew", "word_m", 7.0))
		if not o.is_empty():
			me["word"] = ValleyNight.night_of(t)
			var title := ValleyRegard.title(s, _slot(lv))
			var pool: Array = (ValleyNight.data()["words"] as Dictionary).get("word_rank" if title != "" else "word_calm" if here == 0 else "word_town", [])
			var i := int(ValleyNight.throw(s, ValleyNight.night_of(t), int(o.id), _slot(lv), "word") * float(pool.size()))
			_say(lv, VoiceWords.fill(String(pool[mini(i, pool.size() - 1)]), {"name": _name(lv, int(o.id)), "title": title}))


func _tick_watch(lv: Node, dt: float) -> void:
	if mode == "":
		return
	_t += minf(dt, 0.25)                # a hitch of the machine is no head start gone
	if not _abroad(lv):
		_end_stop(lv, "off")
		return
	var p := _pos(lv)
	var r := _pursuit.tick(dt, _errand, residents_of(lv), p)
	if not bool(r.get("pursuing", false)):
		_end_stop(lv, "lost")
		return
	var d := float(r.get("distance", INF))
	match mode:
		"come":
			if d <= ValleyNight.num("curfew", "speak_m", 2.6) and not bool(lv.call(&"_is_any_modal_open")):
				_open_stop(lv, "")
			elif d > maxf(ValleyNight.num("curfew", "lost_m", 32.0), _far) or _t > ValleyNight.num("curfew", "come_s", 50.0) * (2.0 if _far > 0.0 else 1.0):
				_say(lv, ValleyNight.word("lost"))
				_end_stop(lv, "lost")
		"wait":              # the card was put away without an answer: he asks again, and walking off is running
			if d > ValleyNight.num("curfew", "run_from_m", 6.0):
				_run(lv)
			elif _t > 2.5 and d <= ValleyNight.num("curfew", "speak_m", 2.6) and not bool(lv.call(&"_is_any_modal_open")):
				_open_stop(lv, "", true)
		"chase":
			if _t > ValleyNight.num("curfew", "head_start_s", 2.5) and d <= ValleyNight.num("curfew", "caught_m", 1.9):
				_caught(lv)
			elif d >= ValleyNight.num("curfew", "away_m", 12.0) or _t > ValleyNight.num("curfew", "chase_s", 45.0):
				_got_away(lv)


func _fine() -> int:
	return int(ValleyNight.cfg("curfew", "fine_cp", 15)) * _dear


func _open_stop(lv: Node, notice: String, again := false) -> void:
	var s := _session(lv)
	var law := law_of(lv)
	var slot := _slot(lv)
	var purse := law.purse(slot)
	var a := {"name": _name(lv, _guard), "from": ValleyNight.clock(ValleyNight.from_hour()), "until": ValleyNight.clock(ValleyNight.until_hour()), "fine": _fine(), "purse": purse,
		"bribe": int(ValleyNight.cfg("curfew", "bribe_cp", 9)), "last": ValleyNight.date(int((ValleyNight.state(s)["curfew"] as Dictionary).get("until", now(lv))))}
	var ch: Array = []
	if not _gone.has("who"):
		ch.append({"id": "who", "text": ValleyNight.word("c_who"), "enabled": true, "hint": ValleyNight.word("h_who")})
	if ValleyNight.worked_today(s, slot, now(lv)):
		ch.append({"id": "work", "text": ValleyNight.word("c_work"), "enabled": true, "hint": ValleyNight.word("h_work")})
	elif not _gone.has("reason"):
		ch.append({"id": "reason", "text": ValleyNight.word("c_reason"), "enabled": true, "hint": ValleyNight.word("h_reason")})
	ch.append({"id": "fine", "text": ValleyNight.word("c_fine", a), "enabled": purse >= _fine(), "hint": ValleyNight.word("h_fine" if purse >= _fine() else "h_fine_short", a)})
	if not _gone.has("bribe"):
		ch.append({"id": "bribe", "text": ValleyNight.word("c_bribe", a), "enabled": purse >= int(a.bribe), "hint": ValleyNight.word("h_bribe" if purse >= int(a.bribe) else "h_fine_short", a)})
	ch.append({"id": "go", "text": ValleyNight.word("c_go"), "enabled": true, "hint": ValleyNight.word("h_go", a)})
	ch.append({"id": "run", "text": ValleyNight.word("c_run"), "enabled": true, "hint": ValleyNight.word("h_run")})
	var spec := {"title": ValleyNight.word("title", a), "subtitle": ValleyNight.word("subtitle"), "body": ValleyNight.word("body_again" if again else "body", a),
		"facts": [{"k": ValleyNight.word("k_curfew"), "v": ValleyNight.word("v_curfew", a)}, {"k": ValleyNight.word("k_fine"), "v": VoiceWords.money(_fine())},
			{"k": ValleyNight.word("k_purse"), "v": VoiceWords.money(purse)}], "choices": ch}
	if notice != "":
		spec["notice"] = {"title": ValleyNight.word("title", a), "text": notice}
	mode = "card"
	_present(lv, "stop", spec)


func _answer(lv: Node, id: String) -> void:
	var s := _session(lv)
	var law := law_of(lv)
	var slot := _slot(lv)
	var night := ValleyNight.night_of(now(lv))
	var a := {"fine": _fine(), "bribe": int(ValleyNight.cfg("curfew", "bribe_cp", 9)), "title": ValleyRegard.title(s, slot)}
	match id:
		"who":
			_gone["who"] = true
			var rg := ValleyRegard.of(s, slot)
			if rg in (ValleyNight.cfg("curfew", "pass_regards", []) as Array):
				_done(lv, "who", ValleyNight.word("who_pass", a))
			elif rg in (ValleyNight.cfg("curfew", "known_regards", []) as Array):
				_done(lv, "known", ValleyNight.word("who_known"))
			else:
				_open_stop(lv, ValleyNight.word("who_nobody"))
		"work":
			_done(lv, "work", ValleyNight.word("work_ok"))
		"reason":
			_gone["reason"] = true
			if ValleyNight.throw(s, night, _guard, slot, "reason") < ValleyNight.reason_p(s, slot, _guard):
				_done(lv, "reason", ValleyNight.word("reason_ok"))
			else:
				_open_stop(lv, ValleyNight.word("reason_no"))
		"fine":
			if law.purse(slot) >= _fine():
				law.pay(slot, -_fine())
				_done(lv, "fine", ValleyNight.word("fine_paid", a))
		"bribe":
			_gone["bribe"] = true
			if ValleyNight.throw(s, night, _guard, slot, "bribe") < ValleyNight.bribe_p(s, _guard):
				law.pay(slot, -int(a.bribe))
				ValleyNight.move_coin(s, 0, _guard, int(a.bribe))
				_done(lv, "bribe", ValleyNight.word("bribe_ok", a))
			else:
				_dear = int(ValleyNight.cfg("curfew", "caught_mult", 2))
				_gone["reason"] = true
				a["fine"] = _fine()
				_open_stop(lv, ValleyNight.word("bribe_no", a))
		"go":
			_cell(lv, "cell", ValleyNight.word("went", {"until": ValleyNight.clock(ValleyNight.until_hour())}))
		"run":
			_run(lv)
		_:
			mode = "wait"
			_t = 0.0


## The stop is over: it was the night's one.
func _done(lv: Node, how: String, line: String) -> void:
	ValleyNight.mark_stopped(_session(lv), _slot(lv), now(lv))
	_end_stop(lv, how)
	_say(lv, line)


func _end_stop(lv: Node, how: String) -> void:
	_pursuit.release(residents_of(lv))
	_errand.guard_key = ""
	if mode == "card":
		close_card()
	mode = ""
	if how != "":
		last_stop = how


func _run(lv: Node) -> void:
	mode = "chase"
	_t = 0.0
	_say(lv, ValleyNight.word("run_start"))


func _caught(lv: Node) -> void:
	var law := law_of(lv)
	var slot := _slot(lv)
	_dear = int(ValleyNight.cfg("curfew", "caught_mult", 2))
	var a := {"fine": _fine(), "until": ValleyNight.clock(ValleyNight.until_hour())}
	if law.purse(slot) >= _fine():
		law.pay(slot, -_fine())
		_done(lv, "caught", ValleyNight.word("run_caught", a))
	else:
		_cell(lv, "caught_cell", ValleyNight.word("run_caught_cell", a))


func _got_away(lv: Node) -> void:
	var s := _session(lv)
	var slot := _slot(lv)
	if law_of(lv).disguised(slot):
		_done(lv, "away_hood", ValleyNight.word("run_away_hood"))
		return
	var fine := int(ValleyNight.cfg("curfew", "ran_fine_cp", 20))
	var sf: ValleySurfaces = s.get(&"surfaces")
	sf.submit(slot, &"issue_fine", {"jurisdiction": ValleyLaw.JURISDICTION, "amount": fine, "reason": ValleyNight.word("ran_reason")})
	sf.flush()
	ValleyNight.feel(s, _guard, slot, int(ValleyNight.cfg("curfew", "ran_opinion_pm", -60)))
	_done(lv, "away", ValleyNight.word("run_away_face", {"fine": fine}))


func _cell(lv: Node, how: String, line: String) -> void:
	var left := posmod(ValleyNight.until_hour() * 60 - now(lv), ValleyNight.DAY)
	_done(lv, how, "")
	law_of(lv).start_sentence(_slot(lv), ceili(float(left) / 60.0), ValleyNight.word("go_reason"))
	ValleyLawLife.of(lv)._place_in_cell(lv)
	_say(lv, line)


# ------------------------------------------------------------------ the affair: who walks

func affair(lv: Node) -> Dictionary:
	return ValleyNight.state(_session(lv))["affair"]


## Where the affair's places are: work, stash (Vector3 on the ground).
func _spots(lv: Node, af: Dictionary) -> Dictionary:
	var pl := ValleyLawLife.of(lv).places(lv)
	if pl.is_empty():
		return {}
	if String(af["kind"]) == "parcel":
		return {"work": pl.fence, "stash": pl.drop}
	return {"work": _dp(lv).stall_front_at(int(af.get("stall", 0)), (pl.fence as Vector3).y), "stash": pl.fence}


const LEAP_MIN := 30
var _seen_t := 0                       # the minute the running affair was last looked after

func _tick_affair(lv: Node, dt: float) -> void:
	var af := affair(lv)
	if af.is_empty() or String(af["step"]) == "end":
		if not _held.is_empty():
			_release(lv)
		if _acc == 0.0:                    # (twice a second)
			_maybe_begin(lv)
		return
	var res := residents_of(lv)
	var a := _agent(lv, int(af["who"]))
	if res == null or a == null:
		_end_affair(lv, "lost")
		return
	_at += dt
	var t := now(lv)
	var leapt := t - _seen_t > LEAP_MIN      # a sleep, a wait, a defeat, passed in one call: this very frame knows only the clock
	_seen_t = t
	for id: int in _held:
		_step(res, _held[id], dt)
	var sp := _spots(lv, af)
	var p := _pos(lv)
	var d := _flat(a.pos, p) if p != Vector3.INF else INF
	var near := d <= ValleyNight.num("affair", "see_m", 45.0)
	if bool(lv.get(&"_in_dungeon")) or ValleyPassage.is_running(lv) or leapt or _hour_over(lv):
		_end_affair(lv, "lost")            # the player is elsewhere, or hours went by: they are home
		return
	match String(af["step"]):
		"go":
			if _arrived(af):
				_to(lv, af, "work")
				a.pose_kind = &"idle_look" if String(af["kind"]) == "parcel" else &"kneel"
				if near:
					_sees(lv, af, "word")
					_say(lv, ValleyNight.word("hear_" + String(af["kind"])))
		"work":
			_face(a, sp["work"], dt)
			if _at >= ValleyNight.num("affair", "work_s", 14.0):
				if String(af["kind"]) == "theft" and int(af["ev"]) == 0:
					ValleyNight.do_theft(_session(lv), af, [])
				a.pose_kind = &""
				a.prop = &"sack"
				_send(lv, int(af["who"]), sp["stash"], ValleyNight.num("affair", "sneak_mps", 1.9))
				_to(lv, af, "carry")
		"carry":
			_near_s = _near_s + dt if d < ValleyNight.num("affair", "shy_m", 4.0) and _card_kind == "" else 0.0
			if _near_s > ValleyNight.num("affair", "shy_s", 4.0):
				_flee(lv, af, ValleyNight.word("shied", {"name": _name(lv, int(af["who"]))}))
			elif _arrived(af):
				a.pose_kind = &"kneel"
				_to(lv, af, "hide")
		"hide":
			if _at >= ValleyNight.num("affair", "hide_s", 5.0):
				af["hidden"] = true
				a.pose_kind = &""
				a.prop = &""
				if String(af["kind"]) == "parcel":
					ValleyNight.move_coin(_session(lv), 0, int(af["who"]), int(ValleyNight.cfg("affair", "parcel_pay_cp", 10)))
				if d <= ValleyNight.num("affair", "beside_m", 14.0) or near and bool(_dp(lv)._los(a.pos + Vector3(0.0, 1.5, 0.0), p)):
					_sees(lv, af, "shown")
					_say(lv, ValleyNight.word("hidden_" + String(af["kind"]), {"name": _name(lv, int(af["who"]))}))
				_go_home(lv, af, ValleyNight.num("affair", "walk_mps", 1.6))
				_to(lv, af, "home")
		"stand":
			a.speed_now = 0.0
			_face(a, p, dt)
		"called":
			_face(a, p, dt)
			var g := _agent(lv, _caller)
			if g == null or _flat(g.pos, a.pos) < 1.9 or _at > ValleyNight.num("affair", "guard_most_s", 30.0):
				_take_in(lv, af)
		"led":
			var gg := _agent(lv, _caller)
			if gg != null and _held.has(_caller) and _flat(gg.pos, a.pos) > LED_BEHIND_M + 1.0 and bool((_held[_caller] as Dictionary)["done"]):
				_send(lv, _caller, a.pos, ValleyNight.num("affair", "lead_mps", 1.5) * 1.2)
			if _arrived(af) or _at > ValleyNight.num("affair", "lead_most_s", 120.0) or d > 90.0:
				_end_affair(lv, "caught")
		"home", "flee":
			if _arrived(af):
				_end_affair(lv, String(af["end"]) if String(af["end"]) != "" else "home")


func _hour_over(lv: Node) -> bool:
	var h := posmod(now(lv), ValleyNight.DAY) / 60
	return h >= int(ValleyNight.cfg("affair", "until_hour", 4)) + 2 and h < 20


func _to(_lv: Node, af: Dictionary, step: String) -> void:
	af["step"] = step
	_at = 0.0
	_near_s = 0.0


func _maybe_begin(lv: Node) -> void:
	var s := _session(lv)
	var t := now(lv)
	var h := posmod(t, ValleyNight.DAY) / 60
	if mode != "" or not (h >= int(ValleyNight.cfg("affair", "from_hour", 22)) or h < int(ValleyNight.cfg("affair", "until_hour", 4))) or not _abroad(lv) \
			or bool(lv.call(&"_is_any_modal_open")) or not ValleyNight.affair_tonight(s, t):
		return
	if law_of(lv).here_sid() != 0 and not planted_anywhere:
		return                             # the sleepers are the basin's: in another town they set out for a fence they never saw, and the night's affair was spent
	var dp := _dp(lv)
	var p := _pos(lv)
	var pl := ValleyLawLife.of(lv).places(lv)
	if pl.is_empty() or minf(_flat(dp.stall_front_at(0, p.y), p), _flat(pl.fence, p)) > ValleyNight.num("affair", "near_m", 60.0):
		return
	var pool := _at_home(lv)
	var who := ValleyNight.who_goes(s, pool, t)
	if who == 0:
		return
	var night := ValleyNight.night_of(t)
	var kind := "theft" if ValleyNight.throw(s, night, 0, 0, "kind") < 0.65 else "parcel"
	var victim := _keeper_for(lv, who, night) if kind == "theft" else 0
	if victim == 0:
		kind = "parcel"
	begin(lv, kind, who, victim)


## The night's affair begins: `who` leaves their door.
func begin(lv: Node, kind: String, who: int, victim: int) -> Dictionary:
	var s := _session(lv)
	var af := ValleyNight.open_affair(s, kind, who, victim, now(lv))
	var a := _agent(lv, who)
	var res := residents_of(lv)
	if kind == "theft":
		var n := maxi(1, res.places.anchor_count("market", "stall_front"))
		af["stall"] = posmod(victim + int(af["night"]), n)
	a.pos = res.places.ground(res.places.home(String(a.person.get("home", "")))["door"] as Vector2)
	_send(lv, who, _spots(lv, af)["work"], ValleyNight.num("affair", "walk_mps", 1.6))
	_to(lv, af, "go")
	_seen_t = now(lv)
	return af


## Who is in bed at home and could get up: grown, of the town's own people, no kin, sweetheart or companion of the player.
func _at_home(lv: Node) -> Array:
	var out: Array = []
	var res := residents_of(lv)
	var s := _store(lv)
	var law := law_of(lv)
	var pid := (_session(lv).get(&"deeds") as ValleyDeeds).join_slot(_slot(lv))
	for a: ValleyResidents.Agent in res.agents:
		if a.phase != ValleyResidents.PH_INDOORS or a.summoned or a.age == "child" or res.external_hold.has(a.eid) or res.table.absent.has(a.key):
			continue
		var id := int(s.person_by_key(StringName(a.key)))
		if id == 0 or ValleyFriends.on_road(s, id) or not law.sentence_of(id).is_empty() or ((int(s.bonds(id, pid)) | int(s.bonds(pid, id))) & (E.B_KIN | E.B_SPOUSE | E.B_LOVER | E.B_COMPANION)) != 0:
			continue
		out.append(id)
	return out


func _keeper_for(lv: Node, thief: int, night: int) -> int:
	var s := _store(lv)
	var best := 0
	var bs := -1.0
	for id: int in s.persons:
		if id == thief or s.is_visitor(id) or not String((s.extra.get(id, {}) as Dictionary).get("job", "")) in ["merchant", "weaver", "broker", "caravaner"] or (int(s.persons[id].flags) & E.P_ALIVE) == 0 \
				or int(s.persons[id].wealth) / E.FX_ONE < 12:
			continue
		var r := ValleyNight.throw(_session(lv), night, id, 0, "victim")
		if r > bs:
			bs = r
			best = id
	return best


# ---- walking them

func _take(lv: Node, person: int) -> Dictionary:
	if _held.has(person):
		return _held[person]
	var res := residents_of(lv)
	var a := _agent(lv, person)
	if a == null:
		return {}
	res.places.release_seat(a.key)
	res._slot_release(a)
	res.external_hold[a.eid] = true
	a.seat_id = ""
	a.summoned = true
	a.seated = false
	a.act = {}
	a.pose_kind = &""
	a.prop = &"spear" if String(a.person.get("role", "")) == "guard" else &""
	a.prop_l = &""
	a.glide_to = Vector3.INF
	a.phase = ValleyResidents.PH_WALK
	_held[person] = {"a": a, "walk": PathWalk.new(), "pace": 1.5, "done": true}
	return _held[person]


func _send(lv: Node, person: int, to: Vector3, pace: float) -> void:
	var h := _take(lv, person)
	if h.is_empty():
		return
	var a := h["a"] as ValleyResidents.Agent
	var here := Vector2(a.pos.x, a.pos.z)
	var goal := Vector2(to.x, to.z)
	var nav: TownNav = residents_of(lv).nav
	var path := nav.find_path(here, goal) if nav != null else PackedVector2Array([goal])
	(h["walk"] as PathWalk).start(path if not path.is_empty() else PackedVector2Array([goal]), here)
	h["pace"] = pace
	h["done"] = false
	a.phase = ValleyResidents.PH_WALK


func _step(res: ValleyResidents, h: Dictionary, dt: float) -> void:
	var a := h["a"] as ValleyResidents.Agent
	if bool(h["done"]) or bool(h.get("still", false)):
		a.speed_now = 0.0
		if a.pose_kind != &"":
			a.phase = ValleyResidents.PH_AT        # at something, not under way: the pose is worn
		return
	var w: PathWalk = h["walk"]
	var on := w.step(dt, float(h["pace"]))
	a.phase = ValleyResidents.PH_WALK
	a.pos = res.places.ground(w.pos)
	a.speed_now = w.speed if on else 0.0
	if w.dir != Vector2.ZERO:
		a.yaw = PathWalk.turn(a.yaw, atan2(w.dir.x, w.dir.y), dt)
	h["done"] = not on


func _arrived(af: Dictionary) -> bool:
	return not _held.has(int(af["who"])) or bool((_held[int(af["who"])] as Dictionary)["done"])


static func _face(a: ValleyResidents.Agent, at: Vector3, dt: float) -> void:
	if at != Vector3.INF and _flat(at, a.pos) > 0.2:
		a.yaw = PathWalk.turn(a.yaw, atan2(at.x - a.pos.x, at.z - a.pos.z), dt)


func _still(lv: Node, person: int, on: bool) -> void:
	if _held.has(person):
		_held[person]["still"] = on
	elif on:
		_take(lv, person)


func _go_home(lv: Node, af: Dictionary, pace: float) -> void:
	var a := _agent(lv, int(af["who"]))
	var door: Vector2 = residents_of(lv).places.home(String(a.person.get("home", "")))["door"]
	_still(lv, int(af["who"]), false)
	_send(lv, int(af["who"]), Vector3(door.x, a.pos.y, door.y), pace)


func _flee(lv: Node, af: Dictionary, line: String) -> void:
	_go_home(lv, af, ValleyNight.num("affair", "flee_mps", 4.2))
	_to(lv, af, "flee")
	af["end"] = "fled"
	_say(lv, line)


func _end_affair(lv: Node, how: String) -> void:
	var af := affair(lv)
	af["step"] = "end"
	af["end"] = how
	if how == "caught":
		_lock_in(lv, int(af["who"]))
	if _card_kind == "affair":
		close_card()
	_release(lv)


## In at the lock-up's door, and out of sight as long as the law's record holds them (ResidentScheduleTable._kept_plan).
func _lock_in(lv: Node, who: int) -> void:
	var a := _agent(lv, who)
	var law := law_of(lv)
	if a == null or not _held.has(who) or law == null or not ValleyLaw.is_kept(String(law.sentence_of(who).get("what", ""))):
		return
	_held.erase(who)
	a.summoned = false
	a.speed_now = 0.0
	a.prop = &""
	residents_of(lv).external_hold.erase(a.eid)
	residents_of(lv).kept_inside(a)


## Back to their own day, from where they stand.
static func _free(res: ValleyResidents, a: ValleyResidents.Agent) -> void:
	a.summoned = false
	a.speed_now = 0.0
	a.pose_kind = &""
	a.zone = ""                        # the schedule plans them again on its next pass
	a.activity = ""
	res.external_hold.erase(a.eid)
	if not res._torn_down:
		a.phase = ValleyResidents.PH_WALK
		a.final_phase = ValleyResidents.PH_AT      # "indoors" was left from their bed: they vanished where they stood and were at home
		res._route(a, Vector2(a.pos.x, a.pos.z))


func _release(lv: Node) -> void:
	var res := residents_of(lv)
	for id: int in _held:
		if res != null:
			_free(res, (_held[id] as Dictionary)["a"] as ValleyResidents.Agent)
	_held.clear()


# ------------------------------------------------------------------ the affair: what the player does

## The slot saw them: he can tell of it for `report_days`. `how` "word", or "shown" when he knows where it went.
func _sees(lv: Node, af: Dictionary, how: String) -> void:
	ValleyNight.slot_of(_session(lv), _slot(lv))["knows"] = {"who": int(af["who"]), "victim": int(af["victim"]), "kind": String(af["kind"]), "how": how,
		"until": now(lv) + int(ValleyNight.cfg("affair", "report_days", 2)) * ValleyNight.DAY}


func knows(lv: Node) -> Dictionary:
	var k: Dictionary = ValleyNight.slot_of(_session(lv), _slot(lv))["knows"]
	return k if not k.is_empty() and now(lv) < int(k["until"]) else {}


func _forget(lv: Node) -> void:
	ValleyNight.slot_of(_session(lv), _slot(lv))["knows"] = {}


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	if _session(lv) == null or mode != "":
		return out
	var af := affair(lv)
	if af.is_empty():
		return out
	if String(af["step"]) in ["work", "carry", "hide", "flee"]:
		var a := _agent(lv, int(af["who"]))
		if a != null and _held.has(int(af["who"])) and _flat(a.pos, pos) <= ValleyNight.num("affair", "reach_m", 3.0) + 1.0:
			out.append({"id": "night:who", "pos": a.pos, "reach": ValleyNight.num("affair", "reach_m", 3.0), "fixed": false, "bias_deg": InteractPick.PRIORITY_DEG, "what": "p_" + String(af["kind"])})
	if bool(af["hidden"]) and String(knows(lv).get("how", "")) == "shown" and now(lv) < (int(af["night"]) + 1) * ValleyNight.DAY + ValleyNight.DAY / 2:
		var sp := _spots(lv, af)
		if not sp.is_empty() and _flat(sp["stash"], pos) <= STASH_REACH_M + 1.0:
			out.append({"id": "night:stash", "pos": Vector3((sp["stash"] as Vector3).x, pos.y, (sp["stash"] as Vector3).z), "reach": STASH_REACH_M, "fixed": true,
				"bias_deg": InteractPick.PRIORITY_DEG, "what": "p_stash_" + String(af["kind"])})
	return out


func interact_prompt(_lv: Node, t: Dictionary) -> String:
	return "[@interact] " + ValleyNight.word(String(t.get("what", "")))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	if String(t.get("id", "")) == "night:stash":
		_open_stash(lv)
	else:
		_open_affair(lv)
	return true


func _words(lv: Node, af: Dictionary) -> Dictionary:
	return {"name": _name(lv, int(af["who"])), "victim": _name(lv, int(af["victim"])), "coin": int(af["coin"]), "share": _share(af)}


static func _share(af: Dictionary) -> int:
	return int(af["coin"]) * int(ValleyNight.cfg("affair", "share_bp", 3333)) / 10000


func _guard_near(lv: Node, at: Vector3, who: int) -> int:
	var law := law_of(lv)
	var res := residents_of(lv)
	var free := _dp(lv).observers().filter(func(o: Dictionary) -> bool:
		var a := res.agent(String(o.key))
		return a != null and not a.summoned and not res.external_hold.has(a.eid))
	var key := law._nearest_guard(free, at, who, ValleyNight.num("affair", "guard_call_m", 70.0))
	return int(_store(lv).person_by_key(StringName(key))) if key != "" else 0


func _open_affair(lv: Node) -> void:
	var af := affair(lv)
	var kind := String(af["kind"])
	var w := _words(lv, af)
	var before := kind == "theft" and int(af["ev"]) == 0
	if not af.has("from_step"):
		af["from_step"] = String(af["step"])
	_still(lv, int(af["who"]), true)
	_agent(lv, int(af["who"])).pose_kind = &""
	_sees(lv, af, "word")
	_to(lv, af, "stand")
	var g := _guard_near(lv, _agent(lv, int(af["who"])).pos, int(af["who"]))
	w["guard"] = _name(lv, g)
	var ch: Array = []
	if not af.has("asked"):
		ch.append({"id": "stop", "text": ValleyNight.word("c_stop_" + kind), "enabled": true, "hint": ValleyNight.word("h_stop")})
	ch.append({"id": "watch", "text": ValleyNight.word("c_watch"), "enabled": true, "hint": ValleyNight.word("h_watch" if g != 0 else "h_watch_far", w)})
	ch.append({"id": "follow", "text": ValleyNight.word("c_follow"), "enabled": true, "hint": ValleyNight.word("h_follow")})
	ch.append({"id": "away", "text": ValleyNight.word("c_away"), "enabled": true, "hint": ValleyNight.word("h_away")})
	if int(w.share) > 0:
		ch.append({"id": "share", "text": ValleyNight.word("c_share", w), "enabled": true, "hint": ValleyNight.word("h_share")})
	_present(lv, "affair", {"title": ValleyNight.word("t_" + kind, w), "subtitle": ValleyNight.word("s_" + kind, w),
		"body": ValleyNight.word("b_" + kind + ("_before" if before else ""), w), "facts": [], "choices": ch})


func _choose(lv: Node, id: String) -> void:
	var s := _session(lv)
	var slot := _slot(lv)
	var af := affair(lv)
	var kind := String(af["kind"])
	var who := int(af["who"])
	var w := _words(lv, af)
	if String(af["step"]) != "stand":
		return
	match id:
		"stop":
			af["asked"] = true
			if ValleyNight.throw(s, int(af["night"]), who, slot, "stop") >= ValleyNight.stop_p(s, slot, who):
				_flee(lv, af, ValleyNight.word("ran", w))
				return
			if kind == "parcel":
				ValleyNight.parcel_to(s, slot, af)
				ValleyNight.syndicate(s, slot, -int(ValleyNight.cfg("affair", "parcel_standing", 5)), 0.0)
			elif int(af["ev"]) != 0:
				ValleyNight.move_coin(s, who, int(af["victim"]), int(af["coin"]))
			if int(af["victim"]) != 0:
				ValleyNight.feel(s, int(af["victim"]), slot, int(ValleyNight.cfg("affair", "thanks_pm", 120)))
			var line := ValleyNight.word("stopped_" + kind + ("_before" if kind == "theft" and int(af["ev"]) == 0 else ""), w)
			_settled(lv, af, "stopped", line)
			_forget(lv)
		"watch":
			_caller = _guard_near(lv, _agent(lv, who).pos, who)
			if _caller == 0:
				_flee(lv, af, ValleyNight.word("called_far", w))
				return
			w["guard"] = _name(lv, _caller)
			_send(lv, _caller, _agent(lv, who).pos, ValleyNight.num("affair", "guard_mps", 3.6))
			_to(lv, af, "called")
			_say(lv, ValleyNight.word("called", w))
		"away", "share":
			if kind == "theft" and int(af["ev"]) == 0:
				ValleyNight.do_theft(s, af, [])
				w = _words(lv, af)
			ValleyNight.feel(s, who, slot, int(ValleyNight.cfg("affair", "nod_pm", 150)))
			if kind == "parcel":
				ValleyNight.syndicate(s, slot, int(ValleyNight.cfg("affair", "parcel_standing", 5)), ValleyNight.num("affair", "parcel_heat", 0.05))
				ValleyNight.move_coin(s, 0, who, int(ValleyNight.cfg("affair", "parcel_pay_cp", 10)))
			if id == "share":
				law_of(lv).pay(slot, ValleyNight.move_coin(s, who, 0, int(w.share)))
				_forget(lv)                        # he is in it now
			_settled(lv, af, id, ValleyNight.word("share" if id == "share" else "away_" + kind, w))
		_:                                          # step back: they go on with it
			_still(lv, who, false)
			var back := String(af.get("from_step", "carry"))
			af.erase("from_step")
			if back == "work" and int(af["ev"]) == 0:
				_agent(lv, who).pose_kind = &"kneel"
				_held[who]["done"] = true
				_to(lv, af, "work")
			else:
				_send(lv, who, _spots(lv, af)["stash"], ValleyNight.num("affair", "sneak_mps", 1.9))
				_to(lv, af, "carry")
				_near_s = -4.0
			_say(lv, ValleyNight.word("follow", w))


## Over between the two of them: they go home, and it is written down.
func _settled(lv: Node, af: Dictionary, how: String, line: String) -> void:
	_go_home(lv, af, ValleyNight.num("affair", "sneak_mps", 1.9))
	_to(lv, af, "home")
	af["end"] = how
	_say(lv, line)
	_journal(lv, ValleyNight.word("journal_title"), line)


## The watchman has them by the arm: told, held for the bench, led off.
func _take_in(lv: Node, af: Dictionary) -> void:
	var s := _session(lv)
	var who := int(af["who"])
	var w := _words(lv, af)
	w["guard"] = _name(lv, _caller)
	var r := ValleyNight.report(s, ValleyCourt.of(lv), _slot(lv), af, "caught")
	if String(af["kind"]) == "parcel":
		af["goods"] = 0                             # the watch has the wares
		ValleyNight.syndicate(s, _slot(lv), -int(ValleyNight.cfg("affair", "parcel_standing", 5)), ValleyNight.num("affair", "parcel_heat", 0.05))
	_forget(lv)
	af["end"] = "caught"
	_still(lv, who, false)
	var door: Vector3 = ValleyLawLife.of(lv).places(lv)["cell_door"]
	_send(lv, who, door, ValleyNight.num("affair", "lead_mps", 1.5))
	_send(lv, _caller, door, ValleyNight.num("affair", "lead_mps", 1.5))
	_to(lv, af, "led")
	var line := ValleyNight.word("taken", w)
	if bool(r.get("ok", false)):
		w["hour"] = ValleyNight.when(int(r.until))
		line += " " + ValleyNight.word("held_bench" if bool(r.bench) else "held_town", w)
	_say(lv, line)
	_journal(lv, ValleyNight.word("journal_title"), line)


# ---- what was hidden

func _open_stash(lv: Node) -> void:
	var af := affair(lv)
	var kind := String(af["kind"])
	var w := _words(lv, af)
	var ch: Array = []
	if kind == "theft":
		ch.append({"id": "return", "text": ValleyNight.word("c_return", w), "enabled": true, "hint": ValleyNight.word("h_return", w)})
	ch.append({"id": "keep", "text": ValleyNight.word("c_keep"), "enabled": true, "hint": ValleyNight.word("h_keep_" + kind, w)})
	ch.append({"id": "leave", "text": ValleyNight.word("c_leave"), "enabled": true})
	_present(lv, "stash", {"title": ValleyNight.word("t_stash_" + kind), "subtitle": "", "body": ValleyNight.word("b_stash_" + kind, w), "facts": [], "choices": ch})


func _stash(lv: Node, id: String) -> void:
	var s := _session(lv)
	var slot := _slot(lv)
	var af := affair(lv)
	var who := int(af["who"])
	var w := _words(lv, af)
	if not id in ["return", "keep"] or not bool(af["hidden"]):
		return
	af["hidden"] = false
	var line := ""
	if id == "return":
		ValleyNight.move_coin(s, who, int(af["victim"]), int(af["coin"]))
		ValleyNight.feel(s, int(af["victim"]), slot, int(ValleyNight.cfg("affair", "thanks_pm", 120)))
		line = ValleyNight.word("returned", w)
	elif String(af["kind"]) == "theft":
		law_of(lv).pay(slot, ValleyNight.move_coin(s, who, 0, int(af["coin"])))
		line = ValleyNight.word("kept_theft", w)
	else:
		ValleyNight.parcel_to(s, slot, af)
		ValleyNight.syndicate(s, slot, -int(ValleyNight.cfg("affair", "parcel_standing", 5)), 0.0)
		line = ValleyNight.word("kept_parcel", w)
	af["coin"] = 0
	_say(lv, line)
	_journal(lv, ValleyNight.word("journal_title"), line)


# ------------------------------------------------------------------ told at the assize; the bench in the morning

## The assize card's row for a player who saw something in the night (ValleyLawLife.open_court).
func court_choices(lv: Node) -> Array:
	var k := knows(lv)
	if k.is_empty() or not law_of(lv).sentence_of(int(k["who"])).is_empty():
		return []
	return [{"id": "report_night", "text": ValleyNight.word("c_report", {"name": _name(lv, int(k["who"]))}), "enabled": true, "hint": ValleyNight.word("h_report")}]


func report_at_court(lv: Node) -> String:
	var k := knows(lv)
	var af := affair(lv)
	if k.is_empty() or af.is_empty() or int(af["who"]) != int(k["who"]):
		return ""
	var r := ValleyNight.report(_session(lv), ValleyCourt.of(lv), _slot(lv), af, String(k["how"]))
	_forget(lv)
	if not bool(r.get("ok", false)):
		return ""
	var line := ValleyNight.word("reported_bench" if bool(r.bench) else "reported", {"name": _name(lv, int(af["who"])), "charge": String(r.charge)})
	_journal(lv, ValleyNight.word("journal_title"), line)
	_say(lv, line)
	return line


## The bench has judged somebody he told of (ValleyNight.on_verdict): what became of it is said to him.
func _tick_bench(lv: Node) -> void:
	for line: String in ValleyNight.take_news(_session(lv), _slot(lv)):
		_say(lv, line)
		_journal(lv, ValleyNight.word("journal_title"), line)


# ------------------------------------------------------------------ the card

func _present(lv: Node, kind: String, spec: Dictionary) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "NightCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(_on_dismissed.bind(weakref(lv)))
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	_card_kind = kind
	spec["show_hints"] = true
	spec["realm_material"] = "forge_iron"
	_card.present(spec)


func card_kind() -> String:
	return _card_kind if _card != null and is_instance_valid(_card) and _card.is_open() else ""


func close_card() -> void:
	_card_kind = ""
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var lv := lv_ref.get_ref() as Node
	if lv == null or not is_instance_valid(lv):
		return
	var kind := _card_kind
	close_card()
	match kind:
		"stop":
			_answer(lv, id)
		"affair":
			_choose(lv, id)
		"stash":
			_stash(lv, id)


## Put away without an answer: the watchman asks again, the one at the shutters takes it for a yes.
func _on_dismissed(lv_ref: WeakRef) -> void:
	var lv := lv_ref.get_ref() as Node
	var kind := _card_kind
	_card_kind = ""
	if lv == null or not is_instance_valid(lv):
		return
	if kind == "stop":
		_answer(lv, "")
	elif kind == "affair":
		_choose(lv, "follow")
